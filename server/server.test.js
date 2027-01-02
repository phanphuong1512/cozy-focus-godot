import assert from 'node:assert/strict';
import { after, before, beforeEach, test } from 'node:test';
import { io as connect } from 'socket.io-client';
import { createApp } from './app.js';
import { makeToken, readToken } from './auth.js';
import { openMemory } from './store.js';
import { boardStart } from './study.js';
import { livePomodoro, newPomodoro, playerPatch } from './validate.js';

const SECRET = 'test-secret';
const sockets = [];
let app, base, clock, saved;

let store = {
  load: async () => [
    { code: 'ROOM_STOLEN01', layout: { roomCode: 'ROOM_STOLEN01', isPersonal: true, hostId: 'thief', ownerUid: 'owner', items: [], floorMap: ['WWWW'], allowGuestBuild: false } },
    { code: 'GENERAL', layout: { roomCode: 'GENERAL', hostId: 'old', items: [], floorMap: ['WWWW'], allowGuestBuild: true } },
  ],
  save: async (code, layout) => { saved[code] = structuredClone(layout); },
};
const wait = (ms) => new Promise((r) => setTimeout(r, ms));

before(async () => {
  saved = {};
  store = { ...(await openMemory()), ...store };
  clock = Date.now();
  const getUser = async (t) => { if (t !== 'good') throw new Error('bad token'); return { sub: '1234567890', name: 'An' }; };
  app = await createApp({ store, secret: SECRET, clientId: 'cid', getUser, now: () => clock });
  await new Promise((r) => app.server.listen(0, '127.0.0.1', r));
  base = `http://127.0.0.1:${app.server.address().port}`;
});
beforeEach(() => { while (sockets.length) sockets.pop().close(); return wait(30); });
after(async () => { while (sockets.length) sockets.pop().close(); await app.close(); });

async function client(roomCode, hostKey, extra = {}) {
  const s = connect(base, { transports: ['websocket'], reconnection: false });
  sockets.push(s);
  const log = [];
  s.onAny((event, data) => log.push([event, data]));
  s.last = (event) => log.findLast(([e]) => e === event)?.[1];
  s.count = (event) => log.filter(([e]) => e === event).length;
  await new Promise((r) => s.on('connect', r));
  s.emit('room:join', { roomCode, hostKey, player: { name: 'An' }, ...extra });
  await wait(30);
  return s;
}
const act = async (s, event, payload) => { s.emit(event, payload); await wait(30); };
const item = (over = {}) => ({ uid: 'x', catalogId: 'desk', gx: 1.5, gy: 2, layer: 'floor', elevationPx: 0, ...over });

test('secret host keys never reach other players', async () => {
  const host = await client('LEAK', 'host-secret');
  const guest = await client('LEAK', 'guest-secret');
  await act(host, 'room:place_item', { item: item() });
  assert.equal(host.last('room:init').isHost, true);
  assert.equal(host.last('room:layout_updated').hostId, 'host-secret');
  assert.equal(guest.last('room:init').isHost, false);
  assert.equal(guest.last('room:layout_updated').hostId, '');
  const personal = await client('P_LEAK', 'p-owner');
  const visitor = await client('P_LEAK', 'p-visitor');
  await act(personal, 'room:place_item', { item: item() });
  for (const s of [guest, visitor]) {
    assert.doesNotMatch(JSON.stringify([s.last('room:init'), s.last('room:layout_updated')]), /host-secret|p-owner|ownerUid/);
  }
});

test('personal room stays with its owner while they are away', async () => {
  const visitor = await client('ROOM_STOLEN01', 'thief');
  assert.equal(visitor.last('room:init').isHost, false);
  await act(visitor, 'room:place_item', { item: item() });
  assert.equal(visitor.count('room:layout_updated'), 0);
  const owner = await client('ROOM_STOLEN01', 'owner');
  assert.equal(owner.last('room:init').isHost, true);
});

test('a signed-in owner claims their room from any machine; a host key no longer can', async () => {
  const squatter = await client('ROOM_34567890', 'squatter');
  assert.equal(squatter.last('room:init').isHost, true);
  const token = makeToken('1234567890', SECRET);
  const owner = await client('ROOM_34567890', 'new-laptop', { token });
  assert.equal(owner.last('room:init').isHost, true);
  assert.equal((await client('ROOM_34567890', 'squatter')).last('room:init').isHost, false);
  const other = await client('ROOM_34567890', 'x', { token: makeToken('9934567890', SECRET) });
  assert.equal(other.last('room:init').isHost, false);
  await act(owner, 'room:reset_default');
  assert.equal(owner.last('room:layout_updated').hostId, 'new-laptop');
  assert.doesNotMatch(JSON.stringify(owner.last('room:layout_updated')), /1234567890/);
  await wait(1100);
  assert.equal(saved.ROOM_34567890.ownerGoogleUid, '1234567890');
});

test('tokens cannot be forged', () => {
  assert.equal(readToken(makeToken('1', SECRET), SECRET), '1');
  for (const t of [makeToken('1', 'other'), '1.', '1', '', null, `2.${makeToken('1', SECRET).split('.')[1]}`]) assert.equal(readToken(t, SECRET), '');
});

test('shared room: host passes on when they leave', async () => {
  const a = await client('SHARE', 'a');
  const b = await client('SHARE', 'b');
  await act(a, 'room:leave');
  assert.equal(b.last('room:layout_updated').hostId, 'b');
});

test('kick: only the host, and the player cannot come straight back', async () => {
  const host = await client('KICK', 'host');
  const guest = await client('KICK', 'guest');
  await act(guest, 'room:kick_player', { playerId: host.id });
  assert.equal(host.count('room:kicked'), 0);
  await act(host, 'room:kick_player', { playerId: guest.id });
  assert.equal(guest.count('room:kicked'), 1);
  assert.equal(host.last('player:left').playerId, guest.id);
  const inits = guest.count('room:init');
  await act(guest, 'room:join', { roomCode: 'KICK', hostKey: 'guest' });
  assert.equal(guest.count('room:init'), inits);
  clock += 11 * 60_000;
  await act(guest, 'room:join', { roomCode: 'KICK', hostKey: 'guest' });
  assert.equal(guest.count('room:init'), inits + 1);
});

test('one account has one character: the newest place wins, a machine waking up does not', async () => {
  const token = makeToken('555000111', SECRET);
  const pc = await client('ONE', 'pc', { token });
  const friend = await client('ONE', 'friend');
  await act(pc, 'pomodoro:sync', { pomodoro: { mode: 'focus', isRunning: true, remainingSec: 1500, totalSec: 1500 } });
  const web = await client('ONE', 'web', { token });
  assert.equal(pc.count('room:kicked'), 1);
  assert.equal(friend.last('player:left').playerId, pc.id);
  assert.deepEqual(Object.keys(web.last('room:init').players).sort(), [friend.id, web.id].sort());
  assert.equal(web.last('room:init').isHost, true); // still the host
  await act(pc, 'player:chat', { text: 'ma' });
  assert.equal(friend.count('player:chatted'), 0);

  const inits = pc.count('room:init');
  await act(pc, 'room:join', { roomCode: 'ONE', hostKey: 'pc', token, rejoin: true });
  assert.deepEqual([pc.count('room:init'), pc.count('room:kicked'), web.count('room:kicked')], [inits, 2, 0]);
  await act(pc, 'room:join', { roomCode: 'OTHER1', hostKey: 'pc', token }); // chosen by hand, another room
  assert.deepEqual([pc.count('room:init'), web.count('room:kicked')], [inits + 1, 1]);
  assert.equal(friend.last('player:left').playerId, web.id);
});

test('reconnecting before the old socket times out replaces it and keeps the room', async () => {
  const token = makeToken('555000222', SECRET);
  const a = await client('BLIP', 'k', { token });
  await act(a, 'pomodoro:sync', { pomodoro: { mode: 'focus', isRunning: true, remainingSec: 1500, totalSec: 1500 } });
  const b = await client('BLIP', 'k', { token, rejoin: true });
  assert.deepEqual([b.last('room:init').isHost, b.last('room:init').pomodoro.isRunning, Object.keys(b.last('room:init').players)], [true, true, [b.id]]);
  const guest = await client('BLIP', 'g1');
  const again = await client('BLIP', 'g1'); // second window on one machine
  assert.deepEqual([guest.count('room:kicked'), Object.keys(again.last('room:init').players).length], [1, 2]);
  const others = [await client('BLIP', 'g2'), await client('BLIP', 'x', { token: 'forged.sig' })];
  assert.deepEqual([b.count('room:kicked'), others[0].count('room:kicked'), Object.keys(others[1].last('room:init').players).length], [0, 0, 4]);
});

test('placing, moving and removing a table carries what is on it', async () => {
  const s = await client('ITEMS', 'h');
  await act(s, 'room:reset_default');
  await act(s, 'room:place_item', { item: item({ uid: 't' }) });
  await act(s, 'room:place_item', { item: item({ uid: 'cup', layer: 'surface', parentSurfaceUid: 't', gx: 1.75, gy: 2.25 }) });
  await act(s, 'room:place_item', { item: item({ uid: 't', gx: 3 }) });
  assert.equal(s.last('room:layout_updated').items.find((i) => i.uid === 'cup').gx, 3.25);
  await act(s, 'room:remove_item', { uid: 't' });
  assert.equal(s.last('room:layout_updated').items.some((i) => i.uid === 'cup' || i.uid === 't'), false);
});

test('the common room is always the mansion, cannot be edited and is never stored', async () => {
  const s = await client('GENERAL', 'h', { player: { name: 'An', gx: 0.5, gy: 31.5, seatedOnItemUid: 'gone' } });
  const { layout, players, isHost } = s.last('room:init');
  assert.equal(isHost, true);
  assert.ok(layout.locked && layout.zones.length > 5);
  assert.deepEqual([players[s.id].gx, players[s.id].gy], layout.spawn);
  assert.equal(players[s.id].seatedOnItemUid, undefined);
  for (const [event, p] of [['room:place_item', { item: item() }], ['room:remove_item', { uid: layout.items[0].uid }], ['room:update_floor', { floorMap: ['WWWW', 'WWWW', 'WWWW', 'WWWW'] }]]) {
    const before = s.count('room:layout_updated');
    await act(s, event, p);
    assert.equal(s.count('room:layout_updated'), before + 1);
    assert.deepEqual(s.last('room:layout_updated').items, layout.items);
    assert.deepEqual(s.last('room:layout_updated').floorMap, layout.floorMap);
  }
  await act(s, 'room:toggle_item', { uid: layout.items.find((i) => i.catalogId === 'fridge').uid });
  await wait(1100);
  assert.equal(saved.GENERAL, undefined);
  const seat = layout.items.find((i) => i.catalogId === 'loveseat');
  const back = await client('GENERAL', 'g', { player: { name: 'B', gx: 25.5, gy: 7.5, seatedOnItemUid: seat.uid } });
  assert.equal(back.last('room:init').players[back.id].gx, 25.5);
  const small = await client('SMALL', 'g', { player: { name: 'B', gx: 25.5, gy: 7.5 } });
  assert.equal(small.last('room:init').players[small.id].gx, 4.5); // not outside a small room
});

test('apps that do not know the new furniture get older pieces on the same tiles', async () => {
  const unknown = (layout) => layout.items.filter((i) => ['study_table', 'laptop_back'].includes(i.catalogId)).length;
  for (const code of ['GENERAL', 'STARTUP-OFFICE', 'BIG-CORP', 'OLDMADE']) {
    const { layout } = (await client(code, `old-${code}`)).last('room:init');
    assert.equal(unknown(layout), 0, code);
    const uids = layout.items.map((i) => i.uid);
    assert.equal(new Set(uids).size, uids.length);
    assert.ok(layout.items.every((i) => !i.parentSurfaceUid || uids.includes(i.parentSurfaceUid)));
  }
  for (const code of ['GENERAL', 'NEWMADE']) {
    assert.ok(unknown((await client(code, `new-${code}`, { catalogRev: 2 })).last('room:init').layout) > 0, code);
  }
});

test('the startup office is a second shared room, locked and apart from the first', async () => {
  const s = await client('STARTUP-OFFICE', 'h');
  const { layout, players } = s.last('room:init');
  assert.ok(layout.locked && layout.style === 'office');
  assert.deepEqual(layout.zones.filter((z) => z.floor !== '.').map((z) => z.z), [0], 'the office is one flat room');
  assert.deepEqual([players[s.id].gx, players[s.id].gy], layout.spawn);
  const library = await client('GENERAL', 'h2');
  assert.equal(library.last('room:init').layout.style, undefined);
  assert.equal(library.last('room:init').players[s.id], undefined);
  await act(s, 'room:place_item', { item: item() });
  assert.deepEqual(s.last('room:layout_updated').items, layout.items);
  await wait(1100);
  assert.equal(saved['STARTUP-OFFICE'], undefined);
});

test('the corporate office is a third shared room, separate from the startup one', async () => {
  const s = await client('BIG-CORP', 'h');
  const { layout, players } = s.last('room:init');
  assert.ok(layout.locked && layout.style === 'corp' && layout.zones.length > 5);
  assert.deepEqual([players[s.id].gx, players[s.id].gy], layout.spawn);
  const startup = await client('STARTUP-OFFICE', 'h2');
  assert.equal(startup.last('room:init').layout.style, 'office');
  assert.equal(startup.last('room:init').players[s.id], undefined);
});

test('floor limit is enforced and the sender gets the real layout back', async () => {
  const s = await client('P_FLOOR', 'h');
  await act(s, 'room:update_floor', { floorMap: Array(14).fill('W'.repeat(14)) });
  assert.match(s.last('room:toast').message, /50 ô sàn/);
  assert.equal(s.last('room:layout_updated').floorMap[0], '..............');
});

test('garbage payloads neither crash the server nor change the room', async () => {
  const s = await client('JUNK', 'h');
  for (const event of ['room:join', 'player:update', 'player:chat', 'player:emote', 'room:place_item', 'room:update_floor',
    'room:remove_item', 'room:preview_item', 'room:toggle_item', 'room:kick_player', 'pomodoro:sync', 'room:set_guest_build']) {
    for (const bad of [null, 5, 'x', [], { item: { gx: 'a' }, floorMap: [1, 2, 3, 4], pomodoro: { mode: 'constructor' }, player: 7, text: {}, playerId: {} }]) s.emit(event, bad);
  }
  await wait(60);
  assert.equal((await fetch(`${base}/api/health`)).status, 200);
});

test('null clears a seat instead of being relayed', async () => {
  assert.deepEqual(playerPatch({ deskItem: 'tablet' }), { deskItem: 'tablet' });
  assert.deepEqual(playerPatch({ deskItem: 'sword' }), {});
  assert.deepEqual(playerPatch({ seatedOnItemUid: null, isAdmin: 1, gx: NaN }), { seatedOnItemUid: undefined });
  const a = await client('SEAT', 'a');
  const b = await client('SEAT', 'b');
  await act(a, 'player:update', { seatedOnItemUid: 'sofa', activity: 'chill_sofa' });
  assert.equal(b.last('player:updated').patch.seatedOnItemUid, 'sofa');
  await act(a, 'player:update', { deskItem: 'book' });
  assert.equal(b.last('player:updated').patch.deskItem, 'book');
  await act(a, 'player:update', { seatedOnItemUid: null, activity: 'idle' });
  assert.equal('seatedOnItemUid' in b.last('player:updated').patch, false);
});

test('late joiners see the time actually left', async () => {
  const a = await client('POMO', 'a');
  await act(a, 'pomodoro:sync', { pomodoro: { mode: 'focus', isRunning: true, remainingSec: 1500, totalSec: 1500 } });
  clock += 600_000;
  assert.equal((await client('POMO', 'b')).last('room:init').pomodoro.remainingSec, 900);
  const done = livePomodoro({ ...newPomodoro(0), isRunning: true }, 1500_000);
  assert.deepEqual([done.mode, done.isRunning, done.remainingSec], ['short_break', false, 300]);
});

test('public HTTP exposes no players and cannot kick', async () => {
  const s = await client('GENERAL', 'someone');
  assert.deepEqual(await (await fetch(`${base}/api/room-details`)).json(), { GENERAL: { playerCount: 1 }, 'STARTUP-OFFICE': { playerCount: 0 }, 'BIG-CORP': { playerCount: 0 } });
  assert.equal((await fetch(`${base}/api/kick-player?id=${s.id}`)).status, 404);
  assert.equal(s.connected, true);
});

test('Google login hands the polling game a usable token once', async () => {
  const complete = (body) => fetch(`${base}/api/auth/google/complete`, { method: 'POST', body: JSON.stringify(body) });
  const status = async (s) => (await fetch(`${base}/api/auth/google/status?state=${s}`)).json();
  assert.equal((await complete({ state: 'never-started', access_token: 'good' })).status, 400);
  const start = await fetch(`${base}/auth/google/start?state=state-123`, { redirect: 'manual' });
  assert.match(start.headers.get('location'), /^https:\/\/accounts\.google\.com\/.*state=state-123/);
  assert.equal((await status('state-123')).status, 'pending');
  assert.equal((await complete({ state: 'state-123', access_token: 'good' })).status, 200);
  assert.equal(readToken((await status('state-123')).user.token, SECRET), '1234567890');
  assert.equal((await status('state-123')).status, 'pending');
  await fetch(`${base}/auth/google/start?state=state-456`, { redirect: 'manual' });
  await complete({ state: 'state-456', access_token: 'stolen' });
  assert.equal((await status('state-456')).status, 'error');
});

test('the web build trades a Google token for a session directly', async () => {
  const trade = async (body) => {
    const res = await fetch(`${base}/api/auth/google/token`, { method: 'POST', body });
    return { status: res.status, ...(await res.json()) };
  };
  const ok = await trade(JSON.stringify({ access_token: 'good' }));
  assert.equal(readToken(ok.user.token, SECRET), '1234567890');
  for (const bad of ['{"access_token":"stolen"}', '{}', '{"access_token":5}', 'null', 'x']) {
    const r = await trade(bad);
    assert.deepEqual([r.status, r.user], [400, undefined], bad);
  }
});

const as = (uid) => ({ Authorization: `Bearer ${makeToken(uid, SECRET)}` });
async function api(path, { uid, body, method = body ? 'POST' : 'GET' } = {}) {
  const res = await fetch(base + path, { method, headers: uid ? as(uid) : {}, body: body && JSON.stringify(body) });
  return { status: res.status, ...(await res.json()) };
}
const vnDay = (ms) => new Date(ms + 7 * 3_600_000).toISOString().slice(0, 10);
const sess = (id, endedAt, min = 25, over = {}) => ({ id: `sess-${id}`, day: vnDay(endedAt), hour: 9, sec: min * 60, done: true, cam: false, subject: 'Toán', endedAt, ...over });
const send = (uid, ...sessions) => api('/api/me/sessions', { uid, body: { sessions } });

test('study: a session counts once, and never twice for the same minutes', async () => {
  const t = clock - 3_600_000;
  assert.deepEqual((await send('u-once', sess(1, t))).accepted, ['sess-1']);
  assert.deepEqual((await send('u-once', sess(1, t))).accepted, ['sess-1']);
  assert.deepEqual((await send('u-once', sess(2, t + 600_000))).rejected, [{ id: 'sess-2', reason: 'overlap' }]);
  assert.deepEqual((await send('u-once', sess(3, t + 25 * 60_000))).accepted, ['sess-3']); // back to back
  const both = await Promise.all([send('u-once', sess(4, clock)), send('u-once', sess(5, clock))]); // two devices
  assert.equal(both.flatMap((r) => r.accepted).length, 1);
  const { sessions } = await api('/api/me', { uid: 'u-once' });
  assert.equal(sessions.reduce((n, s) => n + s.sec, 0), 75 * 60);
  assert.deepEqual(sessions[0], sess(1, t));
});

test('study: impossible sessions and junk are refused', async () => {
  const bad = [sess(1, clock + 600_000), sess(2, clock, 121), sess(3, clock - 31 * 86_400_000), sess(4, clock, 25, { day: '2026-02-30' }),
    sess(5, clock, 25, { day: '2020-01-01' }), sess(6, clock, 25, { id: "x'; DROP" }), sess(7, clock, -1), null, 5, {}];
  assert.equal((await send('u-junk', ...bad)).rejected.length, bad.length);
  for (const body of [{}, { sessions: 'x' }, [], { sessions: Array(201).fill(0) }]) assert.equal((await api('/api/me/sessions', { uid: 'u-junk', body })).status, 400);
  assert.equal((await api('/api/me', { uid: 'u-junk' })).sessions.length, 0);
  for (const [path, method] of [['/api/me', 'GET'], ['/api/me', 'DELETE'], ['/api/me/sessions', 'POST'], ['/api/me/profile', 'POST']]) {
    assert.equal((await api(path, { method })).status, 401);
    assert.equal((await fetch(base + path, { method, headers: { Authorization: 'Bearer u-junk.forged' } })).status, 401);
  }
});

test('study: requests are limited per player', async () => {
  const codes = [];
  for (let i = 0; i < 61; i++) codes.push((await api('/api/me', { uid: 'u-flood' })).status);
  assert.deepEqual([codes[59], codes[60]], [200, 429]);
  assert.equal((await api('/api/me', { uid: 'u-calm' })).status, 200);
});

test('leaderboard: opt-in, ranks, streaks, and nothing private', async () => {
  const names = { 'secret-a': 'An', 'secret-b': 'Bình', 'secret-c': 'Chi', 'secret-d': 'Dũng' };
  const noon = Date.parse(`${vnDay(clock)}T05:00:00Z`) - 86_400_000; // yesterday, noon in Vietnam
  for (const [uid, days] of [['secret-a', [0, 1, 2]], ['secret-b', [0, 1, 2]], ['secret-c', [0, 2, 3, 4, 5]], ['secret-d', [0]]]) {
    await api('/api/me/profile', { uid, body: { name: names[uid], bio: ' chào \n bạn ', goal: 60, public: uid !== 'secret-d', email: 'x@y.z' } });
    assert.equal((await send(uid, ...days.map((d) => sess(d, noon - d * 86_400_000, 30, { cam: uid === 'secret-a' })))).rejected.length, 0);
  }
  // Opened by two people at once, before anything is cached.
  const [first, all] = await Promise.all([1, 2].map(() => api('/api/leaderboard?board=all', { uid: 'secret-b' })));
  assert.deepEqual(first, all);
  assert.deepEqual(all.top.map((r) => [r.name, r.rank]).sort((a, b) => a[1] - b[1] || a[0].localeCompare(b[0])), [['Chi', 1], ['An', 2], ['Bình', 2]]);
  assert.equal(all.me.name, 'Bình');
  assert.deepEqual(all.top.filter((r) => r.cam).map((r) => r.name), ['An']);
  const streak = await api('/api/leaderboard?board=streak');
  assert.deepEqual(streak.top.map((r) => [r.name, r.streak]).sort(), [['An', 3], ['Bình', 3], ['Chi', 1]]);
  assert.equal(streak.me, null);
  const card = await api(`/api/profile?id=${all.top[0].id}`);
  assert.deepEqual([card.name, card.best, card.total, card.done, card.bestDay, card.bio], ['Chi', 4, 9000, 5, 1800, 'chào bạn']);
  assert.doesNotMatch(JSON.stringify([all, streak, card]), /secret-|Toán|x@y|goal/);

  const s = await client('GENERAL', 'k', { token: makeToken('secret-a', SECRET), player: { name: 'An', profileId: 'fake' } });
  assert.equal(s.last('room:init').players[s.id].profileId, all.top.find((r) => r.name === 'An').id);
  const liar = await client('GENERAL', 'k2', { player: { name: 'X', profileId: 'fake' } });
  await act(liar, 'player:update', { profileId: 'fake' });
  assert.equal(s.last('player:updated').patch.profileId, undefined);

  await api('/api/me/profile', { uid: 'secret-c', body: { public: false } });
  assert.equal((await api('/api/leaderboard?board=all')).top.some((r) => r.name === 'Chi'), false);
  assert.equal((await api(`/api/profile?id=${card.id}`)).status, 404);
  assert.equal((await api('/api/me', { uid: 'secret-c' })).sessions.length, 5);
  await api('/api/me', { uid: 'secret-a', method: 'DELETE' });
  assert.deepEqual(await api('/api/me', { uid: 'secret-a' }), { status: 200, profile: null, sessions: [] });
  assert.deepEqual((await api('/api/leaderboard?board=all')).top.map((r) => r.name), ['Bình']);
});

test('leaderboard: my rank is there even outside the top 50', async () => {
  await Promise.all(Array.from({ length: 55 }, async (_, i) => {
    await api('/api/me/profile', { uid: `many-${i}`, body: { name: `N${i}`, public: true } });
    await send(`many-${i}`, sess(1, clock - 86_400_000, 119 - i));
  }));
  clock += 31_000; // past the cache
  const r = await api('/api/leaderboard?board=all', { uid: 'many-54' });
  assert.equal(r.top.length, 50);
  assert.ok(r.me.rank > 50);
});

test('leaderboard: weeks start on Monday, Vietnam time', () => {
  assert.deepEqual(boardStart('week', Date.parse('2026-12-27T16:59:00Z')), { today: '2026-12-27', since: '2026-12-21' });
  assert.deepEqual(boardStart('week', Date.parse('2026-12-27T17:00:00Z')), { today: '2026-12-28', since: '2026-12-28' });
  assert.equal(boardStart('month', Date.parse('2026-12-31T17:00:00Z')).since, '2027-01-01');
});

test('only the official web page may read the API from a browser', async () => {
  const ask = (origin, method = 'GET') => fetch(`${base}/api/leaderboard`, { method, headers: { Origin: origin } });
  const web = 'https://phanphuong1512.github.io';
  const ok = await ask(web);
  assert.deepEqual([ok.status, ok.headers.get('access-control-allow-origin')], [200, web]);
  const pre = await ask(web, 'OPTIONS');
  assert.equal(pre.status, 204);
  assert.match(pre.headers.get('access-control-allow-headers'), /Content-Type/);
  assert.equal((await ask('https://evil.example')).headers.get('access-control-allow-origin'), null);
  assert.equal((await ask('https://evil.example', 'OPTIONS')).status, 404);
});
