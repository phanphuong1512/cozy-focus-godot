import pg from 'pg';

/** Same `rooms` table as the previous backend, so existing rooms carry over. */
export async function openPostgres(url) {
  const local = /railway\.internal|localhost|127\.0\.0\.1/.test(url);
  const pool = new pg.Pool({ connectionString: url, ssl: local ? false : { rejectUnauthorized: false } });
  pool.on('error', (err) => console.error('[db] idle client:', err.message));
  await pool.query(`CREATE TABLE IF NOT EXISTS rooms (
    code VARCHAR(32) PRIMARY KEY,
    layout JSONB NOT NULL,
    updated_at TIMESTAMPTZ DEFAULT NOW()
  )`);
  return {
    load: async () => (await pool.query('SELECT code, layout FROM rooms')).rows,
    save: (code, layout) => pool.query(
      `INSERT INTO rooms (code, layout, updated_at) VALUES ($1, $2, NOW())
       ON CONFLICT (code) DO UPDATE SET layout = $2, updated_at = NOW()`,
      [code, JSON.stringify(layout)]
    ),
    close: () => pool.end(),
  };
}

export const openMemory = () => ({ load: async () => [], save: async () => {}, close: async () => {} });
