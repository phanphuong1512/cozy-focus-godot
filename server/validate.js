// Everything a client sends passes through here. Each function returns a clean value or null.

const str = (v, max) => (typeof v === 'string' ? v.trim().slice(0, max) : '');
const num = (v, min, max) => typeof v === 'number' && v >= min && v <= max;
const oneOf = (v, list) => list.includes(v);

const FACINGS = ['se', 'sw', 'nw', 'ne', 'front', 'back', 'left', 'right'];
const ACTIVITIES = ['idle', 'walking', 'focus_desk', 'chill_sofa', 'sit_floor', 'sleep', 'coffee'];
const DESK_ITEMS = ['laptop', 'tablet', 'book']; // same keys as DESK_THINGS in scripts/game_data.gd
const DURATIONS = { focus: 25 * 60, short_break: 5 * 60, long_break: 15 * 60 };

export const roomCode = (v) => str(v, 24).toUpperCase() || 'GENERAL';
export const hostKey = (v) => str(v, 128);
export const chatText = (v) => str(v, 140);
export const emoteIcon = (v) => str(v, 8);

/** null clears an optional field; unknown or malformed fields are dropped. */
export function playerPatch(raw) {
  const out = {};
  if (!raw || typeof raw !== 'object') return out;
  for (const k of ['gx', 'gy']) if (num(raw[k], -50, 50)) out[k] = raw[k];
  for (const k of ['isMoving', 'isRunning']) if (typeof raw[k] === 'boolean') out[k] = raw[k];
  if (str(raw.name, 24)) out.name = str(raw.name, 24);
  if (str(raw.outfit, 24)) out.outfit = str(raw.outfit, 24);
  if (/^#[0-9a-f]{6}$/i.test(raw.tintColor)) out.tintColor = raw.tintColor;
  if (oneOf(raw.facing, FACINGS)) out.facing = raw.facing;
  if (oneOf(raw.activity, ACTIVITIES)) out.activity = raw.activity;
  if (oneOf(raw.deskItem, DESK_ITEMS)) out.deskItem = raw.deskItem;
  if (typeof raw.statusText === 'string') out.statusText = str(raw.statusText, 60);
  for (const k of ['seatedOnItemUid', 'seatSlotId']) {
    if (raw[k] === null || raw[k] === '') out[k] = undefined;
    else if (str(raw[k], 64)) out[k] = str(raw[k], 64);
  }
  const avatar = raw.customAvatar;
  if (avatar && typeof avatar === 'object' && !Array.isArray(avatar)) {
    out.customAvatar = Object.fromEntries(
      Object.entries(avatar)
        .filter(([k, v]) => k.length <= 24 && (typeof v === 'boolean' || (typeof v === 'string' && v.length <= 24)))
        .slice(0, 20)
    );
  }
  return out;
}

// Date.parse accepts 2026-02-30, which Postgres refuses.
const isDay = (v) => typeof v === 'string' && /^20\d\d-\d\d-\d\d$/.test(v) && !Number.isNaN(Date.parse(v))
  && new Date(v).toISOString().startsWith(v);

/** A finished stretch of study. The day is the player's own, so it may differ from UTC by one. */
export function focusSession(raw, now) {
  if (!raw || typeof raw !== 'object') return null;
  const { id, day, hour, sec, endedAt } = raw;
  if (typeof id !== 'string' || !/^[\w-]{6,40}$/.test(id) || !isDay(day)) return null;
  if (!num(hour, 0, 23) || !num(sec, 1, 7200) || !num(endedAt, now - 30 * 86_400_000, now + 120_000)) return null;
  if (Math.abs(Date.parse(day) + 43_200_000 - endedAt) > 1.5 * 86_400_000) return null;
  return {
    id, day, hour: Math.floor(hour), sec: Math.ceil(sec), endedAt: Math.round(endedAt),
    done: raw.done === true, cam: raw.cam === true, subject: str(raw.subject, 24),
  };
}

export function studyProfile(raw) {
  const { name, outfit, tintColor, customAvatar } = playerPatch(raw);
  const data = { name, outfit, tintColor, customAvatar };
  if (typeof raw?.bio === 'string') data.bio = str(raw.bio.replace(/\s+/g, ' '), 120);
  if (num(raw?.goal, 25, 720)) data.goal = Math.round(raw.goal);
  return { data, isPublic: typeof raw?.public === 'boolean' ? raw.public : undefined };
}

export function placedItem(raw) {
  if (!raw || typeof raw !== 'object') return null;
  const uid = str(raw.uid, 64);
  const catalogId = str(raw.catalogId, 64);
  if (!uid || !catalogId || !num(raw.gx, -1, 20) || !num(raw.gy, -1, 20)) return null;
  if (!oneOf(raw.layer, ['floor', 'wall', 'surface'])) return null;
  const item = {
    uid,
    catalogId,
    gx: raw.gx,
    gy: raw.gy,
    rotation: num(raw.rotation, 0, 3) ? raw.rotation : 0,
    flipped: raw.flipped === true,
    layer: raw.layer,
    elevationPx: num(raw.elevationPx, 0, 400) ? raw.elevationPx : 0,
    toggled: raw.toggled === true,
  };
  const parent = str(raw.parentSurfaceUid, 64);
  if (parent && parent !== uid) item.parentSurfaceUid = parent;
  return item;
}

export function preview(raw) {
  const item = placedItem({ ...raw, uid: 'preview' });
  if (!item) return null;
  const { catalogId, gx, gy, flipped, elevationPx, layer } = item;
  return { catalogId, gx, gy, flipped, elevationPx, layer };
}

export function layoutPatch(raw) {
  const out = {};
  if (!raw || typeof raw !== 'object') return out;
  const { floorMap, walls } = raw;
  if (Array.isArray(floorMap) && floorMap.length >= 4 && floorMap.length <= 14
    && floorMap.every((r) => typeof r === 'string' && /^[WBC.]{1,14}$/.test(r))) out.floorMap = floorMap;
  if (Array.isArray(walls) && walls.length <= 1000
    && walls.every((w) => typeof w === 'string' && /^[LR]:\d{1,2},\d{1,2}$/.test(w))) out.walls = [...new Set(walls)];
  if (str(raw.wallTheme, 24)) out.wallTheme = str(raw.wallTheme, 24);
  if (oneOf(raw.lightingMode, ['day', 'sunset', 'night'])) out.lightingMode = raw.lightingMode;
  if (typeof raw.rainEnabled === 'boolean') out.rainEnabled = raw.rainEnabled;
  return out;
}

export function pomodoro(raw, now) {
  if (!raw || !Object.hasOwn(DURATIONS, raw.mode)) return null;
  if (!num(raw.totalSec, 1, 7200) || !num(raw.remainingSec, 0, raw.totalSec)) return null;
  return {
    isRunning: raw.isRunning === true,
    mode: raw.mode,
    remainingSec: Math.round(raw.remainingSec),
    totalSec: Math.round(raw.totalSec),
    syncedWithRoom: true,
    updatedAt: now,
  };
}

/** The timer as it stands now: clients only sync on start/pause, so a stored running timer is stale. */
export function livePomodoro(p, now) {
  if (!p.isRunning) return p;
  const remainingSec = p.remainingSec - Math.floor((now - p.updatedAt) / 1000);
  if (remainingSec > 0) return { ...p, remainingSec, updatedAt: now };
  const mode = p.mode === 'focus' ? 'short_break' : 'focus';
  return { ...p, isRunning: false, mode, remainingSec: DURATIONS[mode], totalSec: DURATIONS[mode], updatedAt: now };
}

export const newPomodoro = (now) => pomodoro({ mode: 'focus', remainingSec: 1500, totalSec: 1500 }, now);
