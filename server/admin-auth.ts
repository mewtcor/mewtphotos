// Optional dashboard password for LAN access. Loopback needs no password; other home devices may use the
// dashboard only after the owner sets one (`npm run set-admin-password`) and logs in. Only a scrypt hash of
// the password and SHA-256 hashes of session tokens are stored.
import { randomBytes, scrypt, timingSafeEqual, type ScryptOptions } from 'node:crypto';
import { get, run, tx, type Db } from './db.ts';
import { hashToken, newToken } from './security.ts';

export const ADMIN_COOKIE = 'mewtphotos_admin';
export const SESSION_TTL_MS = 30 * 24 * 60 * 60 * 1000;
export const MIN_PASSWORD_LENGTH = 8;
const PASSWORD_KEY = 'adminPassword';
const SCRYPT = { N: 16384, r: 8, p: 1, keylen: 64 };

interface StoredPassword {
  algo: 'scrypt';
  N: number;
  r: number;
  p: number;
  salt: string;
  hash: string;
}

function derive(password: string, salt: Buffer, keylen: number, options: ScryptOptions): Promise<Buffer> {
  return new Promise((resolve, reject) => scrypt(password.normalize('NFC'), salt, keylen, options, (err, key) => (err ? reject(err) : resolve(key))));
}

function storedPassword(db: Db): StoredPassword | null {
  const row = get<{ value: string }>(db, `SELECT value FROM settings WHERE key = ?`, PASSWORD_KEY);
  return row ? (JSON.parse(row.value) as StoredPassword) : null;
}

/** LAN admin access is off until a password exists. Read from the database each time: the CLI may change it. */
export function hasAdminPassword(db: Db): boolean {
  return storedPassword(db) !== null;
}

/** Sets (or with null, clears) the password. Either way every existing session is signed out. */
export async function setAdminPassword(db: Db, password: string | null): Promise<void> {
  let value: string | null = null;
  if (password !== null) {
    const salt = randomBytes(16);
    const key = await derive(password, salt, SCRYPT.keylen, SCRYPT);
    const stored: StoredPassword = { algo: 'scrypt', N: SCRYPT.N, r: SCRYPT.r, p: SCRYPT.p, salt: salt.toString('base64'), hash: key.toString('base64') };
    value = JSON.stringify(stored);
  }
  tx(db, () => {
    if (value === null) run(db, 'DELETE FROM settings WHERE key = ?', PASSWORD_KEY);
    else run(db, 'INSERT INTO settings (key, value) VALUES (?, ?) ON CONFLICT(key) DO UPDATE SET value = excluded.value', PASSWORD_KEY, value);
    run(db, 'DELETE FROM admin_sessions');
  });
}

/** Constant-time check against the stored hash; false when no password is set. */
export async function checkAdminPassword(db: Db, password: string): Promise<boolean> {
  const stored = storedPassword(db);
  if (!stored) return false;
  const expected = Buffer.from(stored.hash, 'base64');
  const given = await derive(password, Buffer.from(stored.salt, 'base64'), expected.length, { N: stored.N, r: stored.r, p: stored.p });
  return given.length === expected.length && timingSafeEqual(given, expected);
}

/** Creates a session and returns its token (the browser cookie); only the token's SHA-256 is stored. */
export function createAdminSession(db: Db): { token: string; expiresAt: number } {
  const token = newToken();
  const now = Date.now();
  const expiresAt = now + SESSION_TTL_MS;
  run(db, 'DELETE FROM admin_sessions WHERE expires_at <= ?', now);
  run(db, 'INSERT INTO admin_sessions (token_hash, created_at, expires_at) VALUES (?, ?, ?)', hashToken(token), now, expiresAt);
  return { token, expiresAt };
}

export function validAdminSession(db: Db, token: string | undefined): boolean {
  return !!token && !!get(db, 'SELECT 1 FROM admin_sessions WHERE token_hash = ? AND expires_at > ?', hashToken(token), Date.now());
}

export function deleteAdminSession(db: Db, token: string | undefined): void {
  if (token) run(db, 'DELETE FROM admin_sessions WHERE token_hash = ?', hashToken(token));
}

/** The session token from a Cookie header, if any. */
export function sessionCookie(header: string | undefined): string | undefined {
  for (const part of (header ?? '').split(';')) {
    const eq = part.indexOf('=');
    if (eq > 0 && part.slice(0, eq).trim() === ADMIN_COOKIE) return part.slice(eq + 1).trim() || undefined;
  }
  return undefined;
}

/** Plain HTTP on the LAN, so no Secure flag; HttpOnly and SameSite=Strict keep scripts and other sites out. */
export function sessionCookieHeader(token: string | null): string {
  const maxAge = token ? Math.floor(SESSION_TTL_MS / 1000) : 0;
  return `${ADMIN_COOKIE}=${token ?? ''}; HttpOnly; SameSite=Strict; Path=/; Max-Age=${maxAge}`;
}
