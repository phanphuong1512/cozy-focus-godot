import { randomBytes } from 'node:crypto';
import { createApp } from './app.js';
import { openMemory, openPostgres } from './store.js';

const { DATABASE_URL, SESSION_SECRET, NODE_ENV, PORT = 3001 } = process.env;
if (NODE_ENV === 'production' && (!DATABASE_URL || !SESSION_SECRET || SESSION_SECRET.length < 32)) {
  console.error('DATABASE_URL and SESSION_SECRET (32+ characters) are required in production.');
  process.exit(1);
}
if (!DATABASE_URL) console.warn('No DATABASE_URL: rooms are kept in memory and lost on exit.');

// A failure here must stop startup: serving with no rooms loaded would overwrite the saved ones.
const app = await createApp({
  store: DATABASE_URL ? await openPostgres(DATABASE_URL) : await openMemory(),
  webOrigin: process.env.WEB_ORIGIN || undefined,
  secret: SESSION_SECRET || randomBytes(32).toString('hex'),
  clientId: process.env.GOOGLE_CLIENT_ID || '743759840913-cr689blpjcct1t6cb6e6cibjusdgavc7.apps.googleusercontent.com',
});
app.server.listen(PORT, '0.0.0.0', () => console.log(`Listening on :${PORT}`));

for (const signal of ['SIGTERM', 'SIGINT']) {
  process.once(signal, async () => {
    await app.close();
    process.exit(0);
  });
}
