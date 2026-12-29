import http from 'node:http';
import { Server } from 'socket.io';
import { createAuthRoutes, readToken } from './auth.js';
import { attachRooms, SHARED_ROOMS } from './rooms.js';
import { createStudyRoutes } from './study.js';

/** The only web page whose scripts may read the API. Desktop apps send no Origin and are not affected. */
const WEB_ORIGIN = 'https://phanphuong1512.github.io';

export async function createApp({ store, secret, clientId, getUser, now, webOrigin = WEB_ORIGIN }) {
  const server = http.createServer(async (req, res) => {
    const url = new URL(req.url, 'http://localhost');
    const send = (status, body, headers = {}) => {
      const raw = typeof body === 'string' || Buffer.isBuffer(body);
      res.writeHead(status, { 'Content-Type': 'application/json; charset=utf-8', 'Cache-Control': 'no-store', ...headers });
      res.end(raw ? body : JSON.stringify(body));
    };
    if (req.headers.origin === webOrigin) {
      res.setHeader('Access-Control-Allow-Origin', webOrigin);
      res.setHeader('Vary', 'Origin');
      if (req.method === 'OPTIONS') {
        return send(204, '', { 'Access-Control-Allow-Headers': 'Authorization, Content-Type', 'Access-Control-Allow-Methods': 'GET, POST, DELETE', 'Access-Control-Max-Age': '86400' });
      }
    }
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
    'GET /api/room-details': (_req, _url, send) => send(200, Object.fromEntries(Object.keys(SHARED_ROOMS).map((code) => [code, { playerCount: rooms.playerCount(code) }]))),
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
