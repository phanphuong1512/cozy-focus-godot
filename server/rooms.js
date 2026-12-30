import { readFileSync } from 'node:fs';
import * as v from './validate.js';

const TEMPLATES = JSON.parse(readFileSync(new URL('./layouts.json', import.meta.url), 'utf8'));
const MAX_ITEMS = 300;
const KICK_MS = 10 * 60_000;
const SAVE_MS = 1000;
const MAX_EVENTS_PER_SEC = 100; // walking plus dragging a preview sends about 35

/** Always their template: never edited, never stored. Must match SHARED_ROOMS in scripts/game_data.gd. */
export const SHARED_ROOMS = { GENERAL: 'mansion', 'STARTUP-OFFICE': 'office', 'BIG-CORP': 'corp' };

/** Same number as CATALOG_REV in scripts/game_data.gd: raise both when a template uses an item released apps do not have. */
const CATALOG_REV = 2;

/** Released apps draw nothing for an item they do not know, so they get older furniture filling the same tiles. */
export function forOldApp(layout) {
  const second = new Map(); // study table -> its other half
  const items = layout.items.flatMap((item) => {
    if (item.catalogId === 'laptop_back') return { ...item, catalogId: 'laptops' };
    if (item.catalogId !== 'study_table') return item;
    const near = { ...item, uid: `${item.uid}_b`, catalogId: 'reading_table', [item.flipped ? 'gy' : 'gx']: item[item.flipped ? 'gy' : 'gx'] + 1 };
    second.set(item.uid, near);
    return [{ ...item, catalogId: 'reading_table' }, near];
  });
  return { ...layout, items: items.map((item) => {
    const near = second.get(item.parentSurfaceUid);
    const axis = near?.flipped ? 'gy' : 'gx';
    return near && item[axis] >= near[axis] ? { ...item, parentSurfaceUid: near.uid } : item;
  }) };
}

const isPersonalCode = (code) => /^(ROOM|MY|P)_/.test(code);
/** Must match on_join_pers in scripts/ui_manager.gd. */
const personalCodeOf = (uid) => `ROOM_${uid.replace(/[^a-zA-Z0-9]/g, '').slice(-8).toUpperCase()}`;

function newLayout(code, key, personal, ownerName) {
  const layout = structuredClone(TEMPLATES[personal ? 'personal' : Object.hasOwn(SHARED_ROOMS, code) ? SHARED_ROOMS[code] : 'default']);
  layout.roomCode = code;
  layout.roomName = personal ? `Phòng của ${ownerName}` : layout.roomName ?? `Căn Hộ Lo-Fi #${code}`;
  layout.hostId = key;
  if (personal) layout.ownerUid = key;
  return layout;
}

/**
 * Room state and the Socket.IO protocol.
 *
 * `hostId`/`ownerUid` in a stored layout are players' secret host keys, and `ownerGoogleUid`
 * is an account id: they never leave the server except a host's own key, sent back to that host
 * because the game derives is_host from it.
 */
export async function attachRooms(io, store, { readToken, publicIdOf = () => undefined, now = Date.now }) {
  const rooms = new Map(); // code -> { layout, players, pomodoro, kicked: Map<hostKey, until>, stored }
  const members = new Map(); // socket.id -> { code, key, uid }
  const dirty = new Set();

  const wrap = (layout, stored) => ({ stored, layout, players: {}, pomodoro: v.newPomodoro(now()), kicked: new Map() });
  for (const { code, layout } of await store.load()) if (!Object.hasOwn(SHARED_ROOMS, code)) rooms.set(code, wrap(layout, true));

  function touch(code) {
    if (rooms.get(code).layout.locked) return;
    dirty.add(code);
    rooms.get(code).stored = true;
  }
  async function flush() {
    for (const code of [...dirty]) {
      dirty.delete(code);
      try {
        await store.save(code, rooms.get(code).layout);
      } catch (err) {
        dirty.add(code);
        console.error(`[db] save ${code}:`, err.message);
      }
    }
  }
  const saver = setInterval(flush, SAVE_MS);
  saver.unref();

  function isHost(room, m) {
    const { layout } = room;
    if (!layout.isPersonal) return layout.hostId === m.key;
    if (layout.ownerGoogleUid) return layout.ownerGoogleUid === m.uid;
    return (layout.ownerUid ?? layout.hostId) === m.key;
  }
  const canBuild = (room, m) => !room.layout.locked && (isHost(room, m) || room.layout.allowGuestBuild === true);
  const membersOf = (code) => [...members].filter(([, m]) => m.code === code);

  function layoutFor(room, m) {
    const { ownerUid, ownerGoogleUid, ...layout } = room.layout;
    // Only where nobody can edit: an old app moving a stand-in would save it over the real item.
    return { ...(m.oldApp && layout.locked ? forOldApp(layout) : layout), hostId: isHost(room, m) ? m.key : '' };
  }
  function layoutChanged(code, room) {
    touch(code);
    for (const [id, m] of membersOf(code)) io.to(id).emit('room:layout_updated', layoutFor(room, m));
  }

  /** Installed clients edit optimistically, so one that may not edit a locked room gets the real layout back. */
  function refuses(room, m, socket) {
    if (canBuild(room, m)) return false;
    if (room.layout.locked) socket.emit('room:layout_updated', layoutFor(room, m));
    return true;
  }

  function leave(socket) {
    const m = members.get(socket.id);
    if (!m) return;
    const room = rooms.get(m.code);
    members.delete(socket.id);
    delete room.players[socket.id];
    socket.leave(m.code);
    io.to(m.code).emit('room:preview_updated', { playerId: socket.id, preview: null });
    io.to(m.code).emit('player:left', { playerId: socket.id });

    const rest = membersOf(m.code);
    if (!room.layout.isPersonal && room.layout.hostId === m.key && rest.length && !rest.some(([, r]) => r.key === m.key)) {
      room.layout.hostId = rest[0][1].key;
      layoutChanged(m.code, room);
    }
    // A shared room nobody edited is just the template: forget it instead of storing it.
    if (!rest.length && !room.stored) rooms.delete(m.code);
  }

  /** One character per account; guests count per machine. */
  const personOf = (m) => m.uid || m.key;

  function join(socket, p) {
    leave(socket);
    const code = v.roomCode(p.roomCode);
    const m = { code, key: v.hostKey(p.hostKey) || socket.id, uid: readToken(p.token), oldApp: !(p.catalogRev >= CATALOG_REV) };
    const player = {
      name: 'Khách', outfit: 'c7', tintColor: '#a78bfa', gx: 4.5, gy: 5.5, facing: 'se',
      activity: 'idle', statusText: 'Đang chill trong phòng',
      ...v.playerPatch(p.player), id: socket.id, isMoving: false, isRunning: false,
      profileId: publicIdOf(m.uid), // set only for players who joined the leaderboard
    };

    const [oldId, old] = [...members].find(([, o]) => personOf(o) === personOf(m)) ?? [];
    // A machine waking from sleep rejoins by itself: it must not throw out the one in use now.
    if (old && p.rejoin === true && old.key !== m.key) {
      socket.emit('room:kicked', { reason: 'Tài khoản của bạn đang ở trong phòng trên một máy khác.' });
      return;
    }

    let room = rooms.get(code);
    if (!room) {
      const personal = p.isPersonal === true || isPersonalCode(code);
      const fresh = newLayout(code, m.key, personal, player.name);
      room = wrap(m.oldApp && !fresh.locked ? forOldApp(fresh) : fresh);
      rooms.set(code, room);
      if (personal) touch(code); // remember who created it
    }
    const { layout } = room;
    // Older clients arrive with the seat and position they had in the previous room.
    if (player.seatedOnItemUid && !layout.items.some((i) => i.uid === player.seatedOnItemUid)) {
      Object.assign(player, { activity: 'idle', seatedOnItemUid: undefined, seatSlotId: undefined });
    }
    const tile = layout.floorMap[Math.floor(player.gy)]?.[Math.floor(player.gx)] ?? '.';
    if (tile === '.' || p.player?.gx === undefined) [player.gx, player.gy] = layout.spawn ?? [4.5, 5.5];
    if (layout.isPersonal) {
      // A signed-in owner claims their room for good, whichever machine or host key they use.
      if (m.uid && !layout.ownerGoogleUid && personalCodeOf(m.uid) === code) {
        layout.ownerGoogleUid = m.uid;
        touch(code);
      }
    } else if (old?.code === code && old.key === layout.hostId) {
      layout.hostId = m.key; // same host, other machine
    } else if (!membersOf(code).some(([, r]) => r.key === layout.hostId)) {
      layout.hostId = m.key;
    }

    if ((room.kicked.get(m.key) ?? 0) > now() && !isHost(room, m)) {
      socket.emit('room:kicked', { reason: 'Bạn đã được chủ phòng mời ra khỏi phòng. Hãy thử lại sau ít phút.' });
      return;
    }

    members.set(socket.id, m); // before the old one leaves, so an unsaved room and its clock survive
    if (old) {
      const oldSocket = io.sockets.sockets.get(oldId);
      leave(oldSocket);
      // Stay connected, as in room:kick_player. After a network drop this socket is dead and hears nothing.
      oldSocket.emit('room:kicked', { reason: 'Bạn vừa vào phòng ở nơi khác nên nhân vật ở đây đã rời phòng.' });
    }
    room.players[socket.id] = player;
    socket.join(code);
    room.pomodoro = v.livePomodoro(room.pomodoro, now());
    socket.emit('room:init', {
      roomCode: code, myId: socket.id, isHost: isHost(room, m),
      layout: layoutFor(room, m), players: room.players, pomodoro: room.pomodoro,
    });
    socket.to(code).emit('player:joined', { player });
  }

  /** Handlers below run only for a socket that is in a room: (payload, room, member, socket). */
  const handlers = {
    'player:update'(p, room, m, socket) {
      const player = Object.assign(room.players[socket.id], v.playerPatch(p));
      socket.to(m.code).emit('player:updated', { playerId: socket.id, patch: player });
    },
    'player:chat'(p, room, m, socket) {
      const text = v.chatText(p.text);
      if (!text) return;
      const timestamp = now();
      const player = room.players[socket.id];
      player.chatBubble = { text, expiresAt: timestamp + 5500 };
      io.to(m.code).emit('player:chatted', {
        id: `${socket.id}-${timestamp}`, playerId: socket.id, name: player.name, tintColor: player.tintColor, text, timestamp,
      });
    },
    'player:emote'(p, room, m, socket) {
      const icon = v.emoteIcon(p.icon);
      if (!icon) return;
      const emote = { icon, expiresAt: now() + 2600 };
      room.players[socket.id].emote = emote;
      io.to(m.code).emit('player:emoted', { playerId: socket.id, ...emote });
    },
    'room:update_floor'(p, room, m, socket) {
      if (refuses(room, m, socket)) return;
      const patch = v.layoutPatch(p);
      const max = room.layout.maxFloorTiles;
      if (patch.floorMap && max && patch.floorMap.join('').replaceAll('.', '').length > max) {
        socket.emit('room:toast', { message: `Đã đạt giới hạn tối đa ${max} ô sàn!` });
        delete patch.floorMap;
      }
      if (patch.walls) patch.walls = patch.walls.slice(0, room.layout.maxWallTiles || 200);
      Object.assign(room.layout, patch);
      layoutChanged(m.code, room); // also when refused, so the sender drops its optimistic edit
    },
    'room:set_guest_build'(p, room, m) {
      if (!isHost(room, m)) return;
      if (!room.layout.locked) room.layout.allowGuestBuild = p.allowGuestBuild === true;
      layoutChanged(m.code, room);
    },
    'room:place_item'(p, room, m, socket) {
      const item = v.placedItem(p.item);
      if (!item || refuses(room, m, socket)) return;
      const { items, maxItems } = room.layout;
      const idx = items.findIndex((i) => i.uid === item.uid);
      if (idx >= 0) {
        const dx = item.gx - items[idx].gx;
        const dy = item.gy - items[idx].gy;
        items[idx] = item;
        for (const child of items) {
          if (child.parentSurfaceUid !== item.uid) continue;
          child.gx = Number((child.gx + dx).toFixed(2));
          child.gy = Number((child.gy + dy).toFixed(2));
        }
      } else if (items.length >= (maxItems || MAX_ITEMS)) {
        socket.emit('room:toast', { message: `Đã đạt giới hạn tối đa ${maxItems || MAX_ITEMS} đồ vật trong phòng!` });
      } else {
        items.push(item);
      }
      layoutChanged(m.code, room);
    },
    'room:remove_item'(p, room, m, socket) {
      if (typeof p.uid !== 'string' || refuses(room, m, socket)) return;
      const gone = new Set(room.layout.items.filter((i) => i.uid === p.uid || i.parentSurfaceUid === p.uid).map((i) => i.uid));
      room.layout.items = room.layout.items.filter((i) => !gone.has(i.uid));
      for (const player of Object.values(room.players)) {
        if (!gone.has(player.seatedOnItemUid)) continue;
        Object.assign(player, { seatedOnItemUid: undefined, seatSlotId: undefined, activity: 'idle' });
        io.to(m.code).emit('player:updated', { playerId: player.id, patch: player });
      }
      layoutChanged(m.code, room);
    },
    'room:preview_item'(p, room, m, socket) {
      if (!canBuild(room, m)) return;
      const preview = v.preview(p.preview);
      socket.to(m.code).emit('room:preview_updated', { playerId: socket.id, preview: preview && { ...preview, playerId: socket.id } });
    },
    'room:toggle_item'(p, room, m) {
      const item = room.layout.items.find((i) => i.uid === p.uid);
      if (!item) return;
      item.toggled = !item.toggled;
      touch(m.code);
      io.to(m.code).emit('room:item_toggled', { uid: item.uid, toggled: item.toggled });
    },
    'room:reset_default'(_p, room, m, socket) {
      if (!isHost(room, m)) return;
      const { hostId, ownerUid, ownerGoogleUid, isPersonal } = room.layout;
      room.layout = { ...newLayout(m.code, hostId, isPersonal, room.players[socket.id].name), hostId, ownerUid, ownerGoogleUid };
      layoutChanged(m.code, room);
    },
    'room:kick_player'(p, room, m) {
      const target = members.get(p.playerId);
      if (!isHost(room, m) || target?.code !== m.code || target.key === m.key || isHost(room, target)) return;
      room.kicked.set(target.key, now() + KICK_MS);
      const socket = io.sockets.sockets.get(p.playerId);
      leave(socket);
      // Stay connected: a disconnect would make installed clients reconnect and rejoin in a loop.
      socket.emit('room:kicked', { reason: 'Bạn đã được chủ phòng mời ra khỏi phòng.' });
    },
    'pomodoro:sync'(p, room, m, socket) {
      const next = v.pomodoro(p.pomodoro, now());
      if (!next) return;
      room.pomodoro = next;
      socket.to(m.code).emit('pomodoro:updated', next);
    },
  };

  io.on('connection', (socket) => {
    let windowStart = 0;
    let count = 0;
    const flooding = () => {
      if (now() - windowStart >= 1000) [windowStart, count] = [now(), 0];
      return ++count > MAX_EVENTS_PER_SEC;
    };
    // A throw inside a Socket.IO handler would take the whole process down.
    const on = (event, fn) => socket.on(event, (payload) => {
      if (event !== 'disconnect' && flooding()) return;
      try {
        fn(payload && typeof payload === 'object' ? payload : {});
      } catch (err) {
        console.error(`[socket] ${event}:`, err);
      }
    });
    on('room:join', (p) => join(socket, p));
    on('room:leave', () => leave(socket));
    for (const [event, fn] of Object.entries(handlers)) {
      on(event, (p) => {
        const m = members.get(socket.id);
        if (m) fn(p, rooms.get(m.code), m, socket);
      });
    }
    on('disconnect', () => leave(socket));
  });

  return {
    flush,
    playerCount: (code) => Object.keys(rooms.get(code)?.players ?? {}).length,
    stats: () => ({ rooms: rooms.size, players: members.size }),
  };
}
