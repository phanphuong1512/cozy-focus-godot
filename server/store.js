import pg from 'pg';

/** Same `rooms` table as the previous backend, so existing rooms carry over. */
export async function openPostgres(url) {
  const local = /railway\.internal|localhost|127\.0\.0\.1/.test(url);
  const pool = new pg.Pool({
    // Neon URLs say sslmode=require; verify-full also checks the certificate.
    connectionString: url.replace('sslmode=require', 'sslmode=verify-full'),
    ssl: local ? false : { rejectUnauthorized: false }, // only used when the URL has no sslmode
    max: 5,
    connectionTimeoutMillis: 15000,
  });
  pool.on('error', (err) => console.error('[db] idle client:', err.message));
  return openStore((sql, params) => pool.query(sql, params), () => pool.end());
}

/** Local runs and tests: a real Postgres in memory (a dev dependency), so they use the SQL below too. */
export async function openMemory() {
  const { PGlite } = await import('@electric-sql/pglite');
  const db = new PGlite();
  return openStore((sql, params) => db.query(sql, params), () => db.close());
}

const TABLES = [
  `CREATE TABLE IF NOT EXISTS rooms (
    code VARCHAR(32) PRIMARY KEY,
    layout JSONB NOT NULL,
    updated_at TIMESTAMPTZ DEFAULT NOW()
  )`,
  // uid is a Google account id: only public_id may leave the server.
  `CREATE TABLE IF NOT EXISTS profiles (
    uid TEXT PRIMARY KEY,
    public_id TEXT UNIQUE NOT NULL,
    is_public BOOLEAN NOT NULL DEFAULT false,
    data JSONB NOT NULL DEFAULT '{}'
  )`,
  // day and hour are the player's local time; ended_at is in milliseconds.
  `CREATE TABLE IF NOT EXISTS focus_sessions (
    uid TEXT NOT NULL,
    id TEXT NOT NULL,
    day DATE NOT NULL,
    hour SMALLINT NOT NULL,
    sec INT NOT NULL,
    done BOOLEAN NOT NULL,
    cam BOOLEAN NOT NULL,
    subject TEXT NOT NULL,
    ended_at BIGINT NOT NULL,
    PRIMARY KEY (uid, id)
  )`,
  'CREATE INDEX IF NOT EXISTS focus_sessions_day ON focus_sessions (uid, day)',
];

/** A day counts towards the streak from 25 minutes. Must match STREAK_SEC in scripts/study_store.gd. */
const STREAK_SEC = 25 * 60;

// One row per matching profile. $1 = first day of the board, $2 = today (YYYY-MM-DD).
const summary = (where) => `
  WITH s AS (SELECT f.* FROM focus_sessions f JOIN profiles p USING (uid) WHERE ${where}),
  days AS (SELECT uid, day, SUM(sec) AS sec FROM s GROUP BY uid, day),
  runs AS (
    SELECT uid, COUNT(*)::int AS n, MAX(day) AS last FROM (
      SELECT uid, day, day - (ROW_NUMBER() OVER (PARTITION BY uid ORDER BY day))::int AS grp
      FROM days WHERE sec >= ${STREAK_SEC}
    ) d GROUP BY uid, grp
  ),
  streaks AS (
    SELECT uid, MAX(n) AS best, COALESCE(MAX(n) FILTER (WHERE last >= $2::date - 1), 0) AS now FROM runs GROUP BY uid
  ),
  totals AS (
    SELECT uid, SUM(sec)::float8 AS total, COUNT(*) FILTER (WHERE done)::int AS done,
      COALESCE(SUM(sec) FILTER (WHERE day >= $1::date), 0)::float8 AS sec,
      COALESCE(SUM(sec) FILTER (WHERE day >= $1::date AND cam), 0)::float8 AS cam
    FROM s GROUP BY uid
  )
  SELECT p.uid, p.public_id AS id, p.data, COALESCE(t.total, 0) AS total, COALESCE(t.done, 0) AS done,
    COALESCE(t.sec, 0) AS sec, COALESCE(t.cam, 0) AS cam, COALESCE(st.now, 0) AS streak, COALESCE(st.best, 0) AS best,
    COALESCE((SELECT MAX(sec) FROM days WHERE days.uid = p.uid), 0)::float8 AS "bestDay"
  FROM profiles p LEFT JOIN totals t USING (uid) LEFT JOIN streaks st USING (uid) WHERE ${where}`;

async function openStore(query, close) {
  for (const sql of TABLES) await query(sql);
  const rows = async (sql, params) => (await query(sql, params)).rows;
  return {
    load: () => rows('SELECT code, layout FROM rooms'),
    save: (code, layout) => query(
      `INSERT INTO rooms (code, layout, updated_at) VALUES ($1, $2, NOW())
       ON CONFLICT (code) DO UPDATE SET layout = $2, updated_at = NOW()`,
      [code, JSON.stringify(layout)]
    ),
    close,

    publicIds: () => rows('SELECT uid, public_id AS id FROM profiles WHERE is_public'),
    profile: async (uid) => (await rows('SELECT public_id AS id, is_public AS public, data FROM profiles WHERE uid = $1', [uid]))[0],
    /** `isPublic` undefined keeps the current choice. */
    saveProfile: async (uid, newId, patch, isPublic) => (await rows(
      `INSERT INTO profiles (uid, public_id, data, is_public) VALUES ($1, $2, $3, COALESCE($4::boolean, false))
       ON CONFLICT (uid) DO UPDATE SET data = profiles.data || $3, is_public = COALESCE($4::boolean, profiles.is_public)
       RETURNING public_id AS id, is_public AS public, data`,
      [uid, newId, JSON.stringify(patch), isPublic ?? null]
    ))[0],
    removeStudent: async (uid) => {
      await query('DELETE FROM focus_sessions WHERE uid = $1', [uid]);
      await query('DELETE FROM profiles WHERE uid = $1', [uid]);
    },
    sessions: (uid) => rows(
      `SELECT id, day::text AS day, hour, sec, done, cam, subject, ended_at::float8 AS "endedAt"
       FROM focus_sessions WHERE uid = $1 ORDER BY ended_at`, [uid]
    ),
    /** False when it runs at the same time as another session. Clocks get adjusted, so a small overlap is fine. */
    addSession: async (uid, s) => {
      const slack = Math.min(5000, s.sec * 100);
      const { rows: [r] } = await query(
        `WITH old AS (SELECT id, ended_at, ended_at - sec * 1000::bigint AS started_at FROM focus_sessions WHERE uid = $1),
         added AS (
           INSERT INTO focus_sessions (uid, id, day, hour, sec, done, cam, subject, ended_at)
           SELECT $1, $2, $3::date, $4, $5, $6, $7, $8, $9
           WHERE NOT EXISTS (SELECT 1 FROM old WHERE id = $2 OR (started_at < $9::bigint - $10::bigint AND ended_at > $11::bigint + $10::bigint))
           ON CONFLICT DO NOTHING RETURNING id
         )
         SELECT EXISTS (SELECT 1 FROM added) OR EXISTS (SELECT 1 FROM old WHERE id = $2) AS ok`,
        [uid, s.id, s.day, s.hour, s.sec, s.done, s.cam, s.subject, s.endedAt, slack, s.endedAt - s.sec * 1000]
      );
      return r.ok;
    },
    publicSummaries: (since, today) => rows(summary('p.is_public'), [since, today]),
    publicSummary: async (id, today) => (await rows(summary('p.is_public AND p.public_id = $3'), [today, today, id]))[0],
  };
}
