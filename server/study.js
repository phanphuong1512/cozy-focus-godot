import { randomBytes } from 'node:crypto';
import { readJson } from './auth.js';
import * as v from './validate.js';

const MAX_BATCH = 200;
const MAX_PER_MIN = 60;
const TOP = 50;
const CACHE_MS = 30_000;
const DAY_MS = 86_400_000;

/** Boards turn over at midnight in Vietnam, wherever the server runs. */
export function boardStart(board, now) {
  const today = new Date(now + 7 * 3_600_000).toISOString().slice(0, 10);
  if (board === 'week') {
    const monday = Date.parse(today) - ((new Date(today).getUTCDay() + 6) % 7) * DAY_MS;
    return { today, since: new Date(monday).toISOString().slice(0, 10) };
  }
  return { today, since: board === 'month' ? `${today.slice(0, 7)}-01` : '2000-01-01' };
}

/** What anyone may see of a player who joined the leaderboard. Never the uid, email, days or subjects. */
const publicCard = (r) => ({
  id: r.id, name: r.data.name ?? 'Người học', outfit: r.data.outfit, tintColor: r.data.tintColor, customAvatar: r.data.customAvatar,
  total: r.total, streak: r.streak,
});

/** Study history, profiles and leaderboards over HTTP. */
export async function createStudyRoutes(store, { readToken, now = Date.now }) {
  const publicIds = new Map((await store.publicIds()).map((r) => [r.uid, r.id]));
  const boards = new Map(); // board -> { until, today, rows: Promise }
  const hits = new Map(); // uid -> { minute, count }
  const queues = new Map(); // uid -> last write, so two devices cannot both pass the overlap check

  function serially(uid, fn) {
    const job = (queues.get(uid) ?? Promise.resolve()).then(fn);
    const settled = job.catch(() => {}).then(() => { if (queues.get(uid) === settled) queues.delete(uid); });
    queues.set(uid, settled);
    return job;
  }
  const uidOf = (req) => readToken(String(req.headers.authorization ?? '').replace(/^Bearer /, ''));

  /** Runs the handler for a signed-in player: (uid, req, url, send). */
  const mine = (fn) => async (req, url, send) => {
    const uid = uidOf(req);
    if (!uid) return send(401, { error: 'Cần đăng nhập' });
    const minute = Math.floor(now() / 60_000);
    if (hits.size > 5000) hits.clear();
    const h = hits.get(uid)?.minute === minute ? hits.get(uid) : { minute, count: 0 };
    hits.set(uid, h);
    if (++h.count > MAX_PER_MIN) return send(429, { error: 'Thử lại sau ít phút' });
    return fn(uid, req, url, send);
  };

  async function ranked(board) {
    const { today, since } = boardStart(board, now());
    const cached = boards.get(board);
    if (cached?.until > now() && cached.today === today) return cached.rows;
    // Cache the promise, so people who open the board together share one query.
    const entry = { until: now() + CACHE_MS, today, rows: rank(board, since, today) };
    boards.set(board, entry);
    entry.rows.catch(() => { if (boards.get(board) === entry) boards.delete(board); });
    return entry.rows;
  }
  async function rank(board, since, today) {
    const score = (r) => (board === 'streak' ? r.streak : r.sec);
    const rows = (await store.publicSummaries(since, today)).filter((r) => score(r) > 0)
      .sort((a, b) => score(b) - score(a) || b.total - a.total);
    rows.forEach((r, i) => { r.rank = i && score(rows[i - 1]) === score(r) ? rows[i - 1].rank : i + 1; });
    return rows;
  }
  const line = (r) => ({ ...publicCard(r), rank: r.rank, sec: r.sec, cam: r.cam > 0 && r.cam * 2 >= r.sec });

  const routes = {
    'GET /api/me': mine(async (uid, _req, _url, send) => {
      const profile = await store.profile(uid);
      send(200, { profile: profile ?? null, sessions: await store.sessions(uid) });
    }),
    'POST /api/me/sessions': mine(async (uid, req, _url, send) => {
      const { sessions } = await readJson(req, 100_000);
      if (!Array.isArray(sessions) || sessions.length > MAX_BATCH) return send(400, { error: 'Bad request' });
      const accepted = [];
      const rejected = [];
      await serially(uid, async () => {
        for (const raw of sessions) {
          const s = v.focusSession(raw, now());
          const id = typeof raw?.id === 'string' ? raw.id.slice(0, 40) : '';
          if (!s) rejected.push({ id, reason: 'invalid' });
          else if (await store.addSession(uid, s)) accepted.push(s.id);
          else rejected.push({ id, reason: 'overlap' });
        }
      });
      send(200, { accepted, rejected });
    }),
    'POST /api/me/profile': mine(async (uid, req, _url, send) => {
      const { data, isPublic } = v.studyProfile(await readJson(req));
      const saved = await serially(uid, () => store.saveProfile(uid, randomBytes(9).toString('base64url'), data, isPublic));
      if (saved.public) publicIds.set(uid, saved.id);
      else publicIds.delete(uid);
      if (isPublic !== undefined) boards.clear();
      send(200, { profile: saved });
    }),
    'DELETE /api/me': mine(async (uid, _req, _url, send) => {
      await serially(uid, () => store.removeStudent(uid));
      publicIds.delete(uid);
      boards.clear();
      send(200, { ok: true });
    }),
    'GET /api/leaderboard': async (req, url, send) => {
      const board = url.searchParams.get('board') ?? 'week';
      if (!['week', 'month', 'all', 'streak'].includes(board)) return send(400, { error: 'Bad request' });
      const rows = await ranked(board);
      const uid = uidOf(req);
      const me = uid && rows.find((r) => r.uid === uid);
      send(200, { board, top: rows.slice(0, TOP).map(line), me: me ? line(me) : null, count: rows.length });
    },
    'GET /api/profile': async (_req, url, send) => {
      const r = await store.publicSummary(url.searchParams.get('id') ?? '', boardStart('all', now()).today);
      if (!r) return send(404, { error: 'Not found' });
      send(200, { ...publicCard(r), bio: r.data.bio ?? '', done: r.done, best: r.best, bestDay: r.bestDay });
    },
  };
  return { routes, publicIdOf: (uid) => publicIds.get(uid) };
}
