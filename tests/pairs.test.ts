// Phase 3 server changes: Live Photo parts stored together (SRV-01) and hidden items under Hidden\ (SRV-02).
import { readdir, readFile, rm } from 'node:fs/promises';
import path from 'node:path';
import { afterEach, describe, expect, it } from 'vitest';
import { API, UPLOAD_CONTENT_TYPE } from '../shared/schemas.ts';
import { sha256, startServer, type TestServer } from './helpers.ts';

const open: TestServer[] = [];
afterEach(async () => {
  for (const s of open.splice(0)) await s.app.close();
});

async function server(...args: Parameters<typeof startServer>): Promise<TestServer> {
  const s = await startServer(...args);
  open.push(s);
  return s;
}

/** One complete upload with optional pair and hidden fields. */
async function send(s: TestServer, sessionId: string, filename: string, data: Buffer, extra: Record<string, unknown> = {}) {
  const created = await s.phone({ method: 'POST', url: `${API}/uploads`, payload: { sessionId, filename, size: data.length, mimeType: '', ...extra } });
  const { uploadId } = created.json() as { uploadId: string };
  await s.phone({ method: 'PATCH', url: `${API}/uploads/${uploadId}`, payload: data, headers: { 'content-type': UPLOAD_CONTENT_TYPE, 'upload-offset': '0' } });
  const done = await s.phone({ method: 'POST', url: `${API}/uploads/${uploadId}/finish`, payload: { sha256: sha256(data) } });
  return { status: done.statusCode, body: done.json() as { status: string; path: string } };
}

describe('Live Photo pairs', () => {
  it('both parts land in one folder with the same stem, even across a month boundary', async () => {
    const s = await server({ organizeByDate: true });
    const session = await s.newSession(2);
    const photo = await send(s, session, 'IMG_1.HEIC', Buffer.from('photo'), {
      lastModified: new Date(2026, 0, 31, 23).getTime(), pairId: 'p1', pairName: 'IMG_1.MOV',
    });
    const video = await send(s, session, 'IMG_1.MOV', Buffer.from('video'), {
      lastModified: new Date(2026, 1, 1, 1).getTime(), pairId: 'p1', pairName: 'IMG_1.HEIC',
    });
    expect(photo.body.status).toBe('verified');
    expect(video.body.status).toBe('verified');
    expect(path.dirname(video.body.path)).toBe(path.dirname(photo.body.path));
    expect(path.basename(photo.body.path)).toBe('IMG_1.HEIC');
    expect(path.basename(video.body.path)).toBe('IMG_1.MOV');
  });

  it('a name clash moves both parts to the same new stem', async () => {
    const s = await server({ organizeByDate: true });
    const session = await s.newSession(3);
    const when = new Date(2026, 4, 5).getTime();
    await send(s, session, 'IMG_2.HEIC', Buffer.from('an unrelated photo'), { lastModified: when });
    const photo = await send(s, session, 'IMG_2.HEIC', Buffer.from('photo'), { lastModified: when, pairId: 'p2', pairName: 'IMG_2.MOV' });
    const video = await send(s, session, 'IMG_2.MOV', Buffer.from('video'), { lastModified: when, pairId: 'p2', pairName: 'IMG_2.HEIC' });
    expect(path.basename(photo.body.path)).toBe('IMG_2 (2).HEIC');
    expect(path.basename(video.body.path)).toBe('IMG_2 (2).MOV');
  });

  it('paired asset check returns true only when both main and companion files are intact on disk', async () => {
    const s = await server({ organizeByDate: true });
    const session = await s.newSession(2);
    const check = async (paired: boolean) => {
      const res = await s.phone({
        method: 'POST',
        url: `${API}/assets/check`,
        payload: { items: [{ assetId: 'live-1', paired }] },
      });
      return (res.json() as { known: boolean[] }).known[0];
    };

    // Only main part stored -> unpaired check is true, paired check is false
    const photo = await send(s, session, 'IMG_10.HEIC', Buffer.from('live-photo'), {
      assetId: 'live-1', pairId: 'live-1', pairName: 'IMG_10.MOV',
    });
    expect(await check(false)).toBe(true);
    expect(await check(true)).toBe(false);

    // Companion stored (without assetId, matching native app order) -> paired check is true
    const video = await send(s, session, 'IMG_10.MOV', Buffer.from('live-video'), {
      pairId: 'live-1', pairName: 'IMG_10.HEIC',
    });
    expect(await check(true)).toBe(true);

    // Delete companion on disk -> paired check flips back to false
    await rm(video.body.path);
    expect(await check(true)).toBe(false);
    // Main is still on disk so unpaired check remains true
    expect(await check(false)).toBe(true);
    await rm(photo.body.path);
    expect(await check(false)).toBe(false);
  });
});

describe('a second original missed by an earlier app version', () => {
  it('is stored when the photo is sent again as a pair, and the photo is not stored twice', async () => {
    const s = await server({ organizeByDate: true });
    const session = await s.newSession(1);
    const known = async () =>
      ((await s.phone({ method: 'POST', url: `${API}/assets/check`, payload: { items: [{ assetId: 'same-1', paired: true }] } })).json() as { known: boolean[] }).known[0];
    const first = await send(s, session, 'IMG_20.HEIC', Buffer.from('same-photo'), { assetId: 'same-1' });
    expect(await known()).toBe(false);

    // The next backup run is a new session.
    const next = await s.newSession(2);
    const video = await send(s, next, 'IMG_20.mov', Buffer.from('same-video'), { pairId: 'same-1', pairName: 'IMG_20.HEIC' });
    const again = await send(s, next, 'IMG_20.HEIC', Buffer.from('same-photo'), { assetId: 'same-1', pairId: 'same-1', pairName: 'IMG_20.mov' });
    expect(video.body.status).toBe('verified');
    // The photo already holds the plain name, so the late part takes the next free one and nothing is replaced.
    expect(path.basename(video.body.path)).toBe('IMG_20 (2).mov');
    expect(again.body.status).toBe('duplicate');
    expect(again.body.path).toBe(first.body.path);
    const stored = await readdir(path.dirname(first.body.path));
    expect(stored.filter((name) => name.endsWith('.HEIC'))).toEqual(['IMG_20.HEIC']);
    expect(await known()).toBe(true);
  });
});

describe('pairing again after a reinstall', () => {
  it('a new pairing finds photos backed up under an earlier one, only while they are intact on disk', async () => {
    const before = await server({ organizeByDate: true });
    const session = await before.newSession(2);
    const video = await send(before, session, 'IMG_11.MOV', Buffer.from('reinstall-video'), { pairId: 'live-2', pairName: 'IMG_11.HEIC' });
    const photo = await send(before, session, 'IMG_11.HEIC', Buffer.from('reinstall-photo'), {
      assetId: 'live-2', pairId: 'live-2', pairName: 'IMG_11.MOV',
    });

    // An empty token makes the helper pair again, as a reinstalled app does.
    const after = await server({}, {}, { root: before.root, db: before.db, token: '' });
    expect(after.token).not.toBe(before.token);
    const known = async (item: Record<string, unknown>) =>
      ((await after.phone({ method: 'POST', url: `${API}/assets/check`, payload: { items: [item] } })).json() as { known: boolean[] }).known[0];
    const held = async () => (await after.phone({ method: 'GET', url: `${API}/assets/held` })).json();
    const count = async () => (await after.phone({ method: 'GET', url: `${API}/assets/count` })).json();

    expect(await held()).toEqual({ assetIds: ['live-2'] });
    expect(await count()).toEqual({ stored: 1 });
    expect(await known({ assetId: 'live-2', paired: true })).toBe(true);
    expect(await known({ assetId: 'never-sent' })).toBe(false);

    await rm(video.body.path);
    expect(await known({ assetId: 'live-2', paired: true })).toBe(false);
    await rm(photo.body.path);
    expect(await known({ assetId: 'live-2' })).toBe(false);
    expect(await held()).toEqual({ assetIds: [] });
  });
});

describe('two originals of one type', () => {
  type Item = { assetId: string; paired: boolean };
  const known = async (s: TestServer, item: Item) =>
    ((await s.phone({ method: 'POST', url: `${API}/assets/check`, payload: { items: [item] } })).json() as { known: boolean[] }).known[0];

  /** The app's order: the other part first and without the asset identifier, the main file last with it. */
  async function sendPair(s: TestServer, assetId: string, main: Buffer, other: Buffer) {
    const session = await s.newSession(1);
    const video = await send(s, session, 'IMG_30 (2).JPG', other, { pairId: assetId, pairName: 'IMG_30.JPG' });
    const photo = await send(s, session, 'IMG_30.JPG', main, { assetId, pairId: assetId, pairName: 'IMG_30.JPG' });
    return { other: video, main: photo };
  }

  it('keeps both files, replaces neither, and stores no extra copy on a second run', async () => {
    const s = await server();
    const first = await sendPair(s, 'two-1', Buffer.from('first original'), Buffer.from('second original'));
    expect(first.other.body.status).toBe('verified');
    expect(first.main.body.status).toBe('verified');
    expect(path.basename(first.main.body.path)).toBe('IMG_30.JPG');
    expect(path.basename(first.other.body.path)).toBe('IMG_30 (2).JPG');
    expect(await readFile(first.main.body.path, 'utf8')).toBe('first original');
    expect(await readFile(first.other.body.path, 'utf8')).toBe('second original');
    expect(await known(s, { assetId: 'two-1', paired: true })).toBe(true);

    const second = await sendPair(s, 'two-1', Buffer.from('first original'), Buffer.from('second original'));
    expect([second.other.body.status, second.main.body.status]).toEqual(['duplicate', 'duplicate']);
    expect((await readdir(s.dest)).filter((name) => name.endsWith('.JPG')).sort()).toEqual(['IMG_30 (2).JPG', 'IMG_30.JPG']);
  });

  it('never replaces unrelated files that already hold the names', async () => {
    const s = await server();
    const session = await s.newSession(2);
    await send(s, session, 'IMG_30.JPG', Buffer.from('unrelated A'));
    await send(s, session, 'IMG_30 (2).JPG', Buffer.from('unrelated B'));
    const pair = await sendPair(s, 'two-2', Buffer.from('main'), Buffer.from('other'));
    expect([pair.other.status, pair.main.status]).toEqual([200, 200]);
    expect(await readFile(path.join(s.dest, 'IMG_30.JPG'), 'utf8')).toBe('unrelated A');
    expect(await readFile(path.join(s.dest, 'IMG_30 (2).JPG'), 'utf8')).toBe('unrelated B');
    expect(await readFile(pair.main.body.path, 'utf8')).toBe('main');
    expect(await readFile(pair.other.body.path, 'utf8')).toBe('other');
    expect(await known(s, { assetId: 'two-2', paired: true })).toBe(true);
  });

  it('byte-identical originals are kept as one file that counts as the complete pair', async () => {
    const s = await server();
    const pair = await sendPair(s, 'two-3', Buffer.from('same bytes'), Buffer.from('same bytes'));
    expect([pair.other.body.status, pair.main.body.status]).toEqual(['verified', 'duplicate']);
    expect(pair.main.body.path).toBe(pair.other.body.path);
    expect((await readdir(s.dest)).filter((name) => name.endsWith('.JPG'))).toEqual(['IMG_30 (2).JPG']);
    expect(await known(s, { assetId: 'two-3', paired: true })).toBe(true);
    expect((await s.phone({ method: 'GET', url: `${API}/assets/count` })).json()).toEqual({ stored: 1 });
  });

  it('a type the server does not accept is refused', async () => {
    const s = await server();
    const res = await s.phone({ method: 'POST', url: `${API}/uploads`, payload: { sessionId: await s.newSession(1), filename: 'IMG_30 (2).xyz', size: 1, mimeType: '' } });
    expect(res.statusCode).toBe(415);
  });
});

describe('the server count', () => {
  const count = async (s: TestServer) => (await s.phone({ method: 'GET', url: `${API}/assets/count` })).json();
  const held = async (s: TestServer) => (await s.phone({ method: 'GET', url: `${API}/assets/held` })).json();

  it('counts a pair only while both parts are on disk, and a plain photo as before', async () => {
    const s = await server();
    const session = await s.newSession(2);
    await send(s, session, 'IMG_40.JPG', Buffer.from('plain'), { assetId: 'plain' });
    await send(s, session, 'IMG_41.HEIC', Buffer.from('live photo'), { assetId: 'live', pairId: 'live', pairName: 'IMG_41.MOV' });
    expect(await count(s)).toEqual({ stored: 1 });
    // The list keeps its meaning: the app removes incomplete pairs itself.
    expect(await held(s)).toEqual({ assetIds: expect.arrayContaining(['plain', 'live']) });

    const video = await send(s, session, 'IMG_41.MOV', Buffer.from('live video'), { pairId: 'live', pairName: 'IMG_41.HEIC' });
    expect(await count(s)).toEqual({ stored: 2 });

    // A re-paired device reads the same count.
    const again = await server({}, {}, { root: s.root, db: s.db, token: '' });
    expect(await count(again)).toEqual({ stored: 2 });

    await rm(video.body.path);
    expect(await count(s)).toEqual({ stored: 1 });
    expect(await count(again)).toEqual({ stored: 1 });
  });
});

describe('hidden items', () => {
  it('a hidden item is stored under Hidden, and an ordinary item is not', async () => {
    const s = await server({ organizeByDate: true });
    const session = await s.newSession(2);
    const when = new Date(2026, 6, 10).getTime();
    const hidden = await send(s, session, 'IMG_3.JPG', Buffer.from('private'), { lastModified: when, hidden: true });
    const ordinary = await send(s, session, 'IMG_4.JPG', Buffer.from('plain'), { lastModified: when });
    expect(path.dirname(hidden.body.path)).toBe(path.join(s.dest, 'Hidden', '2026', '07'));
    expect(path.dirname(ordinary.body.path)).toBe(path.join(s.dest, '2026', '07'));
  });
});
