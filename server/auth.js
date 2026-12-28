import { createHmac, timingSafeEqual } from 'node:crypto';
import { readFileSync } from 'node:fs';

const CALLBACK_PAGE = readFileSync(new URL('./callback.html', import.meta.url));

const sign = (uid, secret) => createHmac('sha256', secret).update(uid).digest('base64url');
export const makeToken = (uid, secret) => `${uid}.${sign(uid, secret)}`;

/** Returns the Google uid the token was issued for, or ''. */
export function readToken(token, secret) {
  if (typeof token !== 'string') return '';
  const [uid, sig = ''] = token.split('.');
  const expected = Buffer.from(sign(uid, secret));
  const given = Buffer.from(sig);
  return uid && given.length === expected.length && timingSafeEqual(given, expected) ? uid : '';
}

async function fetchGoogleUser(accessToken, clientId) {
  const info = await fetch(`https://oauth2.googleapis.com/tokeninfo?access_token=${encodeURIComponent(accessToken)}`);
  const token = info.ok ? await info.json() : {};
  // Without this check a token issued to any other Google app would log its user in here.
  if (token.aud !== clientId) throw new Error('Token không dành cho ứng dụng này');
  const res = await fetch('https://www.googleapis.com/oauth2/v3/userinfo', {
    headers: { Authorization: `Bearer ${accessToken}` },
  });
  const user = res.ok ? await res.json() : {};
  if (!user.sub || user.sub !== token.sub) throw new Error('Không xác thực được tài khoản Google');
  return user;
}

export async function readJson(req, max = 10_000) {
  let body = '';
  for await (const chunk of req) {
    body += chunk;
    if (body.length > max) throw new Error('Body too large');
  }
  return JSON.parse(body);
}

async function verify(getUser, accessToken, clientId, secret) {
  if (typeof accessToken !== 'string' || !accessToken) throw new Error('Đăng nhập bị hủy');
  const g = await getUser(accessToken, clientId);
  const uid = String(g.sub);
  return {
    uid,
    name: String(g.name || g.given_name || 'Người chơi'),
    email: String(g.email || ''),
    avatarUrl: String(g.picture || ''),
    token: makeToken(uid, secret),
  };
}

/** Browser login the game polls for: start -> Google -> callback -> complete; the game polls status. */
export function createAuthRoutes({ clientId, secret, getUser = fetchGoogleUser }) {
  const pending = new Map(); // state -> { status, user?, error?, expiresAt }
  const put = (state, entry) => pending.set(state, { ...entry, expiresAt: Date.now() + 5 * 60_000 });
  setInterval(() => {
    for (const [state, e] of pending) if (e.expiresAt < Date.now()) pending.delete(state);
  }, 60_000).unref();

  return {
    'GET /auth/google/start': (req, url, send) => {
      const state = url.searchParams.get('state')?.trim() ?? '';
      if (state.length < 8 || state.length > 128) return send(400, { error: 'Invalid state' });
      put(state, { status: 'pending' });
      const proto = String(req.headers['x-forwarded-proto'] ?? 'http').split(',')[0];
      const target = new URL('https://accounts.google.com/o/oauth2/v2/auth');
      target.search = new URLSearchParams({
        client_id: clientId,
        redirect_uri: `${proto}://${req.headers.host}/auth/google/callback`,
        response_type: 'token',
        scope: 'openid email profile',
        state,
        prompt: 'select_account',
      });
      send(302, '', { Location: target.href });
    },
    'GET /auth/google/callback': (_req, _url, send) =>
      send(200, CALLBACK_PAGE, { 'Content-Type': 'text/html; charset=utf-8', 'Referrer-Policy': 'no-referrer' }),
    'POST /api/auth/google/complete': async (req, _url, send) => {
      const { state, access_token: accessToken, error } = await readJson(req);
      if (pending.get(state)?.status !== 'pending') return send(400, { ok: false, error: 'Phiên đăng nhập đã hết hạn' });
      try {
        put(state, { status: 'success', user: await verify(getUser, error ? '' : accessToken, clientId, secret) });
        send(200, { ok: true });
      } catch (err) {
        put(state, { status: 'error', error: err.message });
        send(400, { ok: false, error: err.message });
      }
    },
    // Web build: Google's popup hands the token straight to the running game, so there is no session to poll.
    'POST /api/auth/google/token': async (req, _url, send) => {
      try {
        const { access_token: accessToken } = await readJson(req);
        send(200, { user: await verify(getUser, accessToken, clientId, secret) });
      } catch (err) {
        send(400, { error: err.message });
      }
    },
    'GET /api/auth/google/status': (_req, url, send) => {
      const state = url.searchParams.get('state')?.trim();
      const entry = pending.get(state);
      if (!entry || entry.status === 'pending') return send(200, { status: 'pending' });
      pending.delete(state);
      const { status, user, error } = entry;
      send(200, { status, user, error });
    },
  };
}
