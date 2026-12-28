// Password-protected LAN access to the dashboard: off without a password, cookie sessions once one is set.
import { mkdir, writeFile } from 'node:fs/promises';
import http from 'node:http';
import path from 'node:path';
import type { LightMyRequestResponse } from 'fastify';
import { afterEach, describe, expect, it } from 'vitest';
import { API, type Overview } from '../shared/schemas.ts';
import { ADMIN_COOKIE, setAdminPassword } from '../server/admin-auth.ts';
import { all, get } from '../server/db.ts';
import { startServer, type TestServer } from './helpers.ts';

const LAN_IP = '192.168.4.31';
const LAN_HOST = '192.168.4.20:8788';
const PASSWORD = 'correct horse battery';

const open: TestServer[] = [];
afterEach(async () => {
  for (const s of open.splice(0)) await s.app.close();
});

async function server(...args: Parameters<typeof startServer>): Promise<TestServer> {
  const s = await startServer(...args);
  open.push(s);
  return s;
}

/** A browser on another home device, optionally carrying a session cookie. */
function lan(s: TestServer, method: string, url: string, opts: { cookie?: string; payload?: unknown; ip?: string } = {}) {
  return s.app.inject({
    method: method as 'GET',
    url,
    remoteAddress: opts.ip ?? LAN_IP,
    headers: { host: LAN_HOST, ...(opts.cookie ? { cookie: `${ADMIN_COOKIE}=${opts.cookie}` } : {}) },
    payload: opts.payload as object,
  });
}

function cookieFrom(res: LightMyRequestResponse): string {
  const header = String(res.headers['set-cookie']);
  return new RegExp(`${ADMIN_COOKIE}=([^;]*)`).exec(header)![1]!;
}

async function login(s: TestServer, password = PASSWORD, ip?: string) {
  return lan(s, 'POST', `${API}/admin/login`, { payload: { password }, ip });
}

describe('dashboard password for LAN access', () => {
  it('keeps loopback access with no password and no login', async () => {
    const s = await server();
    const res = await s.app.inject({ method: 'GET', url: `${API}/admin/overview` });
    expect(res.statusCode).toBe(200);
    expect((res.json() as Overview).server.adminAccess).toBe('loopback');
    // still no login needed once a password exists
    await setAdminPassword(s.db, PASSWORD);
    expect((await s.app.inject({ method: 'GET', url: `${API}/admin/overview` })).statusCode).toBe(200);
  });

  it('refuses LAN admin access with 403 while no password is set', async () => {
    const s = await server();
    for (const url of ['overview', 'pairing', 'events']) {
      const res = await lan(s, 'GET', `${API}/admin/${url}`);
      expect(res.statusCode, url).toBe(403);
      expect(res.json().error, url).toBe('admin_local_only');
    }
    const attempt = await login(s, 'anything at all');
    expect(attempt.statusCode).toBe(403);
    expect(attempt.json().error).toBe('admin_local_only');
  });

  it('asks LAN browsers to log in, then accepts the session cookie', async () => {
    const s = await server();
    await setAdminPassword(s.db, PASSWORD);
    const before = await lan(s, 'GET', `${API}/admin/overview`);
    expect(before.statusCode).toBe(401);
    expect(before.json().error).toBe('admin_login_required');

    const wrong = await login(s, 'not the password');
    expect(wrong.statusCode).toBe(401);
    expect(wrong.json().error).toBe('wrong_password');
    expect(wrong.headers['set-cookie']).toBeUndefined();

    const ok = await login(s);
    expect(ok.statusCode).toBe(200);
    const header = String(ok.headers['set-cookie']);
    expect(header).toMatch(/HttpOnly/);
    expect(header).toMatch(/SameSite=Strict/);
    expect(header).toMatch(/Path=\//);
    expect(header).toMatch(/Max-Age=2592000/);
    const cookie = cookieFrom(ok);
    expect(Buffer.from(cookie, 'base64url')).toHaveLength(32);
    // only the SHA-256 of the token is stored, never the token or the password
    const stored = all<{ token_hash: string }>(s.db, 'SELECT token_hash FROM admin_sessions');
    expect(stored).toHaveLength(1);
    expect(stored[0]!.token_hash).not.toBe(cookie);
    expect(get<{ value: string }>(s.db, `SELECT value FROM settings WHERE key = 'adminPassword'`)!.value).not.toContain(PASSWORD);
    expect(JSON.stringify(all(s.db, 'SELECT message FROM logs'))).not.toContain(cookie);

    const overview = await lan(s, 'GET', `${API}/admin/overview`, { cookie });
    expect(overview.statusCode).toBe(200);
    expect((overview.json() as Overview).server.adminAccess).toBe('session');
    expect((await lan(s, 'PUT', `${API}/admin/settings`, { cookie, payload: { organizeByDate: true } })).statusCode).toBe(200);
    expect((await lan(s, 'GET', `${API}/admin/overview`, { cookie: 'forged-token' })).statusCode).toBe(401);
  });

  it('throttles wrong passwords per address', async () => {
    const s = await server();
    await setAdminPassword(s.db, PASSWORD);
    for (let i = 0; i < 8; i++) expect((await login(s, `wrong guess ${i}`)).statusCode).toBe(401);
    const locked = await login(s);
    expect(locked.statusCode).toBe(429);
    expect(locked.json().error).toBe('too_many_attempts');
    // another address is not locked out
    expect((await login(s, PASSWORD, '192.168.4.32')).statusCode).toBe(200);
  });

  it('logs out, ending the session', async () => {
    const s = await server();
    await setAdminPassword(s.db, PASSWORD);
    const cookie = cookieFrom(await login(s));
    expect((await lan(s, 'GET', `${API}/admin/overview`, { cookie })).statusCode).toBe(200);
    const out = await lan(s, 'POST', `${API}/admin/logout`, { cookie });
    expect(out.statusCode).toBe(200);
    expect(String(out.headers['set-cookie'])).toMatch(/Max-Age=0/);
    expect((await lan(s, 'GET', `${API}/admin/overview`, { cookie })).statusCode).toBe(401);
  });

  it('signs every session out when the password is changed or cleared', async () => {
    const s = await server();
    await setAdminPassword(s.db, PASSWORD);
    const cookie = cookieFrom(await login(s));
    await setAdminPassword(s.db, 'a brand new password');
    expect((await lan(s, 'GET', `${API}/admin/overview`, { cookie })).statusCode).toBe(401);
    expect((await login(s)).statusCode).toBe(401);
    const fresh = cookieFrom(await login(s, 'a brand new password'));
    expect((await lan(s, 'GET', `${API}/admin/overview`, { cookie: fresh })).statusCode).toBe(200);

    await setAdminPassword(s.db, null);
    const cleared = await lan(s, 'GET', `${API}/admin/overview`, { cookie: fresh });
    expect(cleared.statusCode).toBe(403);
    expect(cleared.json().error).toBe('admin_local_only');
    expect(all(s.db, 'SELECT * FROM admin_sessions')).toHaveLength(0);
  });

  it('opens the live events stream with a session cookie only', async () => {
    const s = await server({}, { daemon: true });
    await setAdminPassword(s.db, PASSWORD);
    const cookie = cookieFrom(await login(s));
    const port = await s.listen();
    // a non-loopback Host header makes this socket count as a LAN browser rather than the server itself
    const status = (headers: Record<string, string>) => new Promise<number>((resolve, reject) => {
      const req = http.get({ host: '127.0.0.1', port, path: `${API}/admin/events`, headers: { host: LAN_HOST, ...headers } }, (res) => {
        resolve(res.statusCode ?? 0);
        res.destroy();
      });
      req.on('error', reject);
    });
    expect(await status({})).toBe(401);
    expect(await status({ cookie: `${ADMIN_COOKIE}=${cookie}` })).toBe(200);
  });

  it('serves the /dashboard page to LAN browsers', async () => {
    const s = await server();
    const webDir = path.join(s.root, 'web');
    await mkdir(webDir, { recursive: true });
    await writeFile(path.join(webDir, 'index.html'), '<!doctype html><div id="root"></div>');
    const withWeb = await server({}, { webDir }, { root: s.root, db: s.db, token: s.token });
    await setAdminPassword(s.db, PASSWORD);
    const page = await lan(withWeb, 'GET', '/dashboard');
    expect(page.statusCode).toBe(200);
    expect(page.body).toContain('id="root"');
  });
});
