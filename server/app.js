import http from 'node:http';
import { Server } from 'socket.io';
import { createAuthRoutes, readToken } from './auth.js';
import { attachRooms } from './rooms.js';
import { createStudyRoutes } from './study.js';

export async function createApp({ store, secret, clientId, getUser, now }) {
  const server = http.createServer(async (req, res) => {
    const url = new URL(req.url, 'http://localhost');
    const send = (status, body, headers = {}) => {
      const raw = typeof body === 'string' || Buffer.isBuffer(body);
      res.writeHead(status, { 'Content-Type': 'application/json; charset=utf-8', 'Cache-Control': 'no-store', ...headers });
      res.end(raw ? body : JSON.stringify(body));
    };
    const route = routes[`${req.method} ${url.pathname}`];
    try {
      if (route) await route(req, url, send);
      else send(404, { error: 'Not found' });
    } catch (err) {
      if (!(err instanceof SyntaxError)) console.error(`[http] ${url.pathname}:`, err.message);
      if (!res.headersSent) send(400, { error: 'Bad request' });
    }
  });

  const io = new Server(server, { pingInterval: 5000, pingTimeout: 6000, maxHttpBufferSize: 64 * 1024 });
  const read = (t) => readToken(t, secret);
  const study = await createStudyRoutes(store, { readToken: read, now });
  const rooms = await attachRooms(io, store, { readToken: read, publicIdOf: study.publicIdOf, now });
  const routes = {
    'GET /api/health': (_req, _url, send) => send(200, { ok: true, ...rooms.stats() }),
    // The lobby only needs this number. Never list room codes or players here.
    'GET /api/room-details': (_req, _url, send) => send(200, { GENERAL: { playerCount: rooms.playerCount('GENERAL') } }),
    ...createAuthRoutes({ clientId, secret, getUser }),
    ...study.routes,
  };
  return {
    server,
    close: async () => {
      await io.close();
      await rooms.flush();
      await store.close();
    },
  };
}
