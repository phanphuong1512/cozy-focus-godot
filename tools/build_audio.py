# /// script
# requires-python = ">=3.10"
# dependencies = ["numpy", "scipy", "mido", "soundfile"]
# ///
"""Dựng toàn bộ sounds/ của game: nhạc theo từng đĩa, hiệu ứng, tiếng phím.

Cần: fluidsynth + fluid-soundfont-gm (apt), và hai gói npm đã giải nén vào một thư mục:
    npm pack @fastmotion/sfx@0.7.0 clacketier@0.1.0   (giải nén thành fastmotion/ và clacketier/)
Chạy: uv run tools/build_audio.py <thư mục chứa hai gói>
Chỉ dựng vài bài nhạc (không cần gói npm): uv run tools/build_audio.py --music rain_1 cloud_2
Thêm bài thì thêm cả vào ALBUMS trong scripts/game_data.gd.
"""
import random
import subprocess
import sys
import tempfile
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

import mido
import numpy as np
import soundfile as sf
from scipy.signal import butter, fftconvolve, sosfilt

SR = 44100
SF2 = "/usr/share/sounds/sf2/FluidR3_GM.sf2"
OUT = Path(__file__).resolve().parent.parent / "sounds"
PACKS = Path(sys.argv[1]) if len(sys.argv) > 1 else Path()
RHODES, VIBES, KALIMBA, CELESTA, NYLON, BASS, PAD, DRUMS = 4, 11, 108, 8, 24, 32, 89, -1
PIANO, MUSIC_BOX, FLUTE, STRINGS, SYNTH_BASS, CLEAN_GUITAR, WARM, STEEL = 0, 10, 73, 48, 38, 27, 89, 25


# ---------- âm thanh ----------
def filt(x, kind, hz, order=2):
    return sosfilt(butter(order, hz, kind, fs=SR, output="sos"), x, axis=0)


def render(notes, program, tail=3.0):
    """notes: (giây, độ dài, cao độ, lực). Trả về stereo float."""
    channel = 9 if program == DRUMS else 0
    mid = mido.MidiFile(ticks_per_beat=1000)
    track = mido.MidiTrack()
    mid.tracks.append(track)
    events = [(0, mido.Message("program_change", channel=channel, program=40 if program == DRUMS else program))]
    for start, length, pitch, vel in notes:
        vel = int(np.clip(vel, 1, 127))
        events.append((max(0, start), mido.Message("note_on", channel=channel, note=pitch, velocity=vel)))
        events.append((max(0, start) + length, mido.Message("note_off", channel=channel, note=pitch)))
    events.sort(key=lambda e: (e[0], e[1].type == "note_on"))
    now = 0
    for t, msg in events:  # nhịp mặc định 120 BPM nên 1 giây = 2000 tick
        tick = round(t * 2000)
        track.append(msg.copy(time=tick - now))
        now = tick
    with tempfile.TemporaryDirectory() as d:
        mid.save(f"{d}/a.mid")
        subprocess.run(["fluidsynth", "-ni", "-q", "-g", "0.5", "-R", "0", "-C", "0", "-r", str(SR),
                        "-F", f"{d}/a.wav", SF2, f"{d}/a.mid"], check=True, capture_output=True)
        x, _ = sf.read(f"{d}/a.wav", always_2d=True)
    n = int((max(s + l for s, l, _, _ in notes) + tail) * SR)
    x = np.pad(x, ((0, max(0, n - len(x))), (0, 0)))[:n]
    return x


def level(x, db):
    """Đưa RMS của phần có tiếng về mức db."""
    loud = x[np.abs(x).max(axis=-1) > 0.05 * np.abs(x).max()] if x.ndim > 1 else x[np.abs(x) > 0.05 * np.abs(x).max()]
    return x * 10 ** (db / 20) / np.sqrt(np.mean(loud**2))


def room(x, seconds, wet, rng):
    t = np.arange(int(seconds * SR)) / SR
    ir = rng.standard_normal((len(t), 2)) * np.exp(-6.9 * t / seconds)[:, None]
    ir = filt(filt(ir, "low", 3500), "high", 250)
    ir /= np.sqrt((ir**2).sum(axis=0))
    tail = np.stack([fftconvolve(x[:, c], ir[:, c])[: len(x)] for c in (0, 1)], axis=1)
    return x + wet * tail


def tape(x, rng):
    """Cao độ trôi nhẹ như băng cát-xét (khoảng ±4 cent)."""
    t = np.arange(len(x)) / SR
    drift = 0.0009 * np.sin(2 * np.pi * 0.45 * t) + 0.00012 * np.sin(2 * np.pi * 5.3 * t)
    return np.stack([np.interp(t + drift, t, x[:, c]) for c in (0, 1)], axis=1)


# ---------- nhạc ----------
# Mỗi ô nhịp: danh sách (phách bắt đầu, bè bass, hợp âm). Giai điệu: (phách tính từ đầu đoạn, cao độ, độ dài).
SONGS = {
    "music_1": dict(
        bpm=74, lead=VIBES, seed=3,
        bars=[
            [(0, 41, [57, 60, 64, 67])],                                 # Fmaj9
            [(0, 40, [55, 58, 62, 64]), (2, 45, [55, 58, 61, 64])],      # Em7b5 A7b9
            [(0, 38, [53, 57, 60, 64])],                                 # Dm9
            [(0, 36, [51, 55, 58, 62]), (2, 41, [51, 55, 57, 62])],      # Cm9 F13
            [(0, 46, [50, 53, 57, 60])],                                 # Bbmaj9
            [(0, 45, [52, 55, 60, 64]), (2, 38, [54, 57, 60, 64])],      # Am7 D9
            [(0, 43, [53, 57, 58, 62])],                                 # Gm9
            [(0, 36, [52, 57, 58, 62])],                                 # C13
        ],
        a=[(0.5, 72, .5), (1, 76, 1.5), (3, 74, .5), (3.5, 72, .5), (4.5, 70, 1), (6, 73, 1.5),
           (8, 72, 1.5), (10, 69, .5), (10.5, 72, 1.5), (13, 70, 1), (14, 69, 1.5),
           (16.5, 69, .5), (17, 72, 1), (18, 77, 2), (20.5, 76, .5), (21, 72, 1), (22, 69, 1.5),
           (24, 70, 1.5), (26, 74, .5), (26.5, 72, .5), (27, 70, .75), (28, 69, 2.5)],
        b=[(1, 79, .5), (1.5, 76, .5), (2, 72, 1.5), (5, 74, .5), (5.5, 70, .5), (6, 69, 1.5),
           (9, 77, .5), (9.5, 76, .5), (10, 72, 1.5), (12.5, 74, .5), (13, 70, 1), (14, 74, 1.5),
           (16, 72, 2), (18.5, 74, .5), (19, 77, .75), (20, 76, 1.5), (22, 72, .5), (22.5, 69, 1),
           (24.5, 74, .5), (25, 77, 1), (26, 74, 1.5), (28, 74, 1), (29, 69, 2.5)],
        end=(41, [57, 60, 64, 67]),
    ),
    "music_2": dict(
        bpm=68, lead=NYLON, seed=11,
        bars=[
            [(0, 44, [55, 58, 60, 63])],                                 # Abmaj9
            [(0, 43, [53, 57, 58, 62]), (2, 36, [52, 56, 58, 61])],      # Gm7 C7b9
            [(0, 41, [51, 55, 56, 60])],                                 # Fm9
            [(0, 46, [50, 53, 56, 60])],                                 # Bb9
            [(0, 39, [55, 58, 62, 65])],                                 # Ebmaj9
            [(0, 36, [51, 55, 58, 62])],                                 # Cm9
            [(0, 41, [51, 55, 56, 60])],                                 # Fm9
            [(0, 46, [51, 53, 56, 60]), (2, 46, [50, 53, 56, 60])],      # Bb9sus Bb9
        ],
        a=[(0, 75, 1.5), (2, 72, .5), (2.5, 70, 1.5), (5, 70, .5), (5.5, 74, 1), (6.5, 73, 1),
           (8, 72, 2), (10.5, 68, .5), (11, 72, 1), (12.5, 74, .5), (13, 72, .5), (13.5, 68, 1.5),
           (16, 67, 1.5), (18, 70, .5), (18.5, 74, 1.5), (21, 75, .5), (21.5, 74, .5), (22, 70, 1.5),
           (24.5, 72, .5), (25, 68, .5), (25.5, 67, 1.5), (28, 65, 1.5), (30, 68, .5), (30.5, 70, 1)],
        b=[(1, 67, .5), (1.5, 72, .5), (2, 75, 1.5), (4.5, 77, .5), (5, 74, 1), (6, 70, 1.5),
           (9, 75, .5), (9.5, 72, .5), (10, 68, 1.5), (13, 77, .5), (13.5, 74, .5), (14, 72, 1.5),
           (16.5, 79, .5), (17, 77, .5), (17.5, 74, 2), (20, 75, 1), (21, 74, .5), (21.5, 72, 2),
           (25, 72, .5), (25.5, 75, .5), (26, 79, 1.5), (28.5, 77, .5), (29, 72, 1), (30, 74, 1.5)],
        end=(39, [55, 58, 62, 65]),
    ),
    "music_3": dict(
        bpm=80, lead=KALIMBA, seed=23,
        bars=[
            [(0, 43, [54, 57, 59, 62])],                                 # Gmaj9
            [(0, 42, [52, 57, 61, 64])],                                 # F#m7
            [(0, 40, [55, 59, 62, 66])],                                 # Em9
            [(0, 45, [55, 59, 61, 66])],                                 # A13
            [(0, 38, [54, 57, 61, 64])],                                 # Dmaj9
            [(0, 47, [54, 57, 61, 62])],                                 # Bm9
            [(0, 40, [55, 59, 62, 66])],                                 # Em9
            [(0, 45, [55, 57, 59, 62]), (2, 45, [55, 59, 61, 66])],      # A9sus A13
        ],
        a=[(0, 74, .5), (.5, 78, .5), (1, 81, 1), (2.5, 78, .5), (3, 74, .75), (4.5, 76, .5), (5, 73, 1), (6, 69, 1.5),
           (8, 71, .5), (8.5, 74, .5), (9, 78, 1), (10.5, 76, .5), (11, 74, .75), (12.5, 73, .5), (13, 71, 1), (14, 69, 1.5),
           (16, 69, .5), (16.5, 73, .5), (17, 76, 1), (18.5, 78, 1), (20.5, 74, .5), (21, 73, 1), (22, 69, 1.5),
           (24, 67, .5), (24.5, 71, .5), (25, 74, 1), (26.5, 78, 1), (28, 76, 1), (30, 73, 1.5)],
        b=[(1, 86, .5), (1.5, 83, .5), (2, 81, 1.5), (5, 81, .5), (5.5, 76, .5), (6, 73, 1.5),
           (9, 83, .5), (9.5, 78, .5), (10, 74, 1.5), (13, 78, .5), (13.5, 76, .5), (14, 73, 1.5),
           (16.5, 81, .5), (17, 78, .5), (17.5, 76, 2), (20.5, 78, .5), (21, 81, .5), (21.5, 74, 2),
           (24.5, 79, .5), (25, 78, .5), (25.5, 74, 2), (28, 71, 1), (29, 74, .5), (30, 73, 1.5)],
        end=(38, [54, 57, 61, 64]),
    ),
}


# Các đĩa còn lại: chỉ ghi vòng hợp âm, giai điệu do compose() đặt theo hạt giống rồi vẫn qua check_melody.
# style: rain (piano một mình), cloud (nền ngân dài, không trống), city (nhịp đều, bass điện tử).
def one(root, *voicing):
    return [(0, root, list(voicing))]


SONGS |= {
    "rain_1": dict(style="rain", bpm=66, lead=PIANO, seed=41, scale=(0, 2, 4, 5, 7, 9, 11), bars=[
        one(36, 52, 55, 59, 62), one(43, 50, 55, 59, 62), one(45, 52, 55, 60, 64), one(40, 52, 55, 59, 62),
        one(41, 53, 57, 60, 64), one(36, 52, 55, 60, 64), one(38, 53, 57, 60, 65), one(43, 53, 57, 59, 62)]),
    "rain_2": dict(style="rain", bpm=60, lead=PIANO, seed=52, scale=(0, 2, 3, 5, 7, 8, 10), bars=[
        one(36, 51, 55, 58, 62), one(44, 51, 55, 60, 63), one(39, 50, 55, 58, 63), one(46, 50, 53, 58, 65),
        one(41, 51, 56, 60, 63), one(36, 51, 55, 60, 62), one(44, 51, 55, 60, 63), one(43, 50, 53, 58, 62)]),
    "rain_3": dict(style="rain", bpm=72, lead=MUSIC_BOX, seed=63, scale=(2, 4, 6, 7, 9, 11, 1), bars=[
        one(38, 54, 57, 61, 64), one(47, 54, 57, 62, 66), one(43, 54, 59, 62, 66), one(45, 52, 57, 61, 64),
        one(42, 52, 57, 61, 66), one(47, 54, 57, 62, 66), one(40, 55, 59, 62, 66), one(45, 52, 57, 59, 64)]),
    "cloud_1": dict(style="cloud", bpm=56, lead=CELESTA, seed=74, scale=(5, 7, 9, 10, 0, 2, 4), bars=[
        one(41, 53, 57, 60, 64), one(41, 53, 57, 60, 64), one(46, 53, 57, 62, 65), one(46, 53, 58, 60, 65),
        one(38, 53, 57, 60, 65), one(38, 53, 57, 60, 64), one(43, 53, 58, 62, 65), one(36, 53, 58, 60, 64)]),
    "cloud_2": dict(style="cloud", bpm=52, lead=FLUTE, seed=85, scale=(7, 9, 11, 0, 2, 4, 6), bars=[
        one(43, 54, 59, 62, 66), one(43, 55, 59, 62, 66), one(40, 55, 59, 62, 66), one(40, 54, 59, 64, 67),
        one(36, 55, 59, 64, 67), one(36, 55, 59, 62, 64), one(38, 54, 57, 62, 64), one(38, 55, 57, 62, 64)]),
    "cloud_3": dict(style="cloud", bpm=58, lead=KALIMBA, seed=96, scale=(9, 11, 0, 2, 4, 5, 7), bars=[
        one(45, 52, 55, 60, 64), one(45, 52, 57, 60, 64), one(41, 52, 57, 60, 64), one(41, 53, 57, 60, 64),
        one(36, 52, 55, 60, 64), one(36, 52, 55, 59, 64), one(43, 50, 55, 59, 62), one(43, 52, 55, 59, 62)]),
    "city_1": dict(style="city", bpm=98, lead=CLEAN_GUITAR, seed=107, scale=(4, 6, 7, 9, 11, 0, 2), bars=[
        one(36, 55, 59, 62, 64), one(38, 54, 57, 60, 64), one(47, 54, 57, 62, 66), one(40, 55, 59, 62, 66),
        one(36, 55, 59, 62, 64), one(38, 54, 57, 60, 64), one(43, 54, 59, 62, 66), one(43, 55, 59, 62, 64)]),
    "city_2": dict(style="city", bpm=104, lead=VIBES, seed=118, scale=(0, 2, 3, 5, 7, 9, 10), bars=[
        one(43, 53, 58, 62, 65), one(36, 52, 58, 62, 64), one(41, 52, 57, 60, 67), one(46, 53, 57, 62, 65),
        one(43, 53, 58, 62, 65), one(36, 52, 58, 62, 64), one(41, 53, 57, 60, 64), one(41, 53, 57, 60, 62)]),
    "city_3": dict(style="city", bpm=92, lead=STEEL, seed=129, scale=(9, 11, 1, 2, 4, 6, 8), bars=[
        one(38, 54, 57, 61, 64), one(40, 56, 59, 62, 66), one(37, 52, 56, 59, 64), one(42, 52, 57, 61, 64),
        one(38, 54, 57, 61, 64), one(40, 56, 59, 62, 64), one(45, 52, 56, 61, 64), one(45, 52, 57, 59, 64)]),
}

# Nhịp của câu nhạc hai ô: (phách, độ dài). Một câu hỏi, một câu đáp, rồi nhắc lại với nốt khác.
RHYTHMS = {
    "rain": [[(0, 1.5), (2, .5), (2.5, 1.5), (4.5, .5), (5, 1), (6, 2)], [(1, 1), (2, .5), (2.5, 1), (4, 2.5)],
             [(0, 2), (2.5, .5), (3, 1), (4, 1), (5.5, .5), (6, 1.5)]],
    "cloud": [[(0, 3), (4, 2), (6, 2)], [(1, 2), (4.5, 3)], [(0, 2), (2.5, 1.5), (5, 3)]],
    "city": [[(0.5, .5), (1, .5), (1.5, 1), (3, .5), (3.5, 1.5), (5.5, .5), (6, 1.5)], [(0, .5), (.5, 1), (2, .5), (2.5, 1), (4.5, .5), (5, .5), (5.5, 2)],
             [(1, .5), (1.5, .5), (2, 1.5), (4, 1), (5.5, .5), (6, 1)]],
}


def compose(song, seed, center):
    """Giai điệu 8 ô: nốt dài và đầu câu rơi vào hợp âm, nốt ngắn đi liền bậc trong âm giai."""
    rng = random.Random(seed)
    ask, answer = rng.sample(RHYTHMS[song["style"]], 2)
    scale = sorted(p for p in range(center - 9, center + 10) if p % 12 in song["scale"])
    notes, last, drift = [], center, 1
    for phrase in range(4):
        rhythm = ask if phrase % 2 == 0 else answer
        for n, (beat, length) in enumerate(rhythm):
            at = phrase * 8 + beat
            _, bass, voicing = song["bars"][int(at // 4)][0]
            tones = [p for p in scale if p % 12 in {v % 12 for v in voicing}]
            if n == 0 or length >= 1:
                near = sorted(tones, key=lambda p: (abs(p - last - 2 * drift), p))
                pitch = near[0] if near[0] != last or rng.random() < 0.25 else near[1]
            else:
                i = min(range(len(scale)), key=lambda k: abs(scale[k] - last))
                pitch = scale[max(0, min(len(scale) - 1, i + drift))]
            if abs(pitch - center) > 5:
                drift = -1 if pitch > center else 1
            elif rng.random() < 0.35:
                drift = -drift
            notes.append((at, pitch, length))
            last = pitch
    return notes


for song in SONGS.values():
    if "style" in song:
        center = {FLUTE: 76, MUSIC_BOX: 78, KALIMBA: 76, CELESTA: 77}.get(song["lead"], 73)
        song["a"], song["b"] = compose(song, song["seed"], center), compose(song, song["seed"] + 1, center + 3)
        song["end"] = (song["bars"][0][0][1], song["bars"][0][0][2])


def check_melody(name, song):
    """Nốt ngân từ một phách trở lên không được cách nốt hợp âm một nửa cung về phía trên."""
    for part in "ab":
        for beat, pitch, length in song[part]:
            if length < 1:
                continue
            chords = song["bars"][int(beat // 4) % 8]
            _, bass, voicing = [c for c in chords if c[0] <= beat % 4][-1]
            tones = {p % 12 for p in voicing + [bass]}
            assert pitch % 12 in tones or (pitch - 1) % 12 not in tones, (name, part, beat, pitch)


def make_song(name):
    song = SONGS[name]
    check_melody(name, song)
    style = song.get("style", "lofi")
    rng, hum = np.random.default_rng(song["seed"]), random.Random(song["seed"])
    spb = 60 / song["bpm"]

    def at(beat):  # móc đơn phách yếu đánh trễ một chút
        whole, frac = divmod(beat, 1)
        swing = {"lofi": 0.58, "city": 0.54}.get(style, 0.5)
        return (whole + (swing if abs(frac - 0.5) < 0.01 else frac)) * spb + 0.3 + hum.gauss(0, 0.006)

    keys, bass, lead, drums, pad = [], [], [], [], []
    # mở đầu 4 ô, A, B, A, kết 4 ô
    sections = [("intro", 4), ("a", 8), ("b", 8), ("a2", 8), ("outro", 4)]
    bar = 0
    for section, length in sections:
        for i in range(length):
            chords = song["bars"][(i + 4) % 8 if section in ("intro", "outro") else i]
            for n, (beat, root, voicing) in enumerate(chords):
                span = (chords[n + 1][0] if n + 1 < len(chords) else 4) - beat
                b0 = bar * 4 + beat
                pad += [(b0 * spb + 0.3, span * spb, p + 12, 44) for p in voicing[1:3]]
                if style == "rain":  # tay trái rải từng nốt, tay phải là giai điệu
                    run = [root + 12 if root < 41 else root, *voicing, *voicing[-2:0:-1]]
                    for k in range(8 if section != "intro" else 4):
                        step = 0.5 if section != "intro" else 1
                        keys.append((at(b0 + k * step), 1.6 * spb, run[k % len(run)], hum.gauss(50 if k % 4 == 0 else 40, 4)))
                    bass.append((at(b0), 3.6 * spb, root, hum.gauss(56, 4)))
                    continue
                if style == "cloud":
                    for k, p in enumerate(voicing):
                        keys.append((at(b0) + k * 0.12, 3.9 * spb, p, hum.gauss(40, 4)))
                    pad += [(b0 * spb + 0.3, span * spb * 1.05, p, 50) for p in [root + 12, *voicing]]
                    continue
                if style == "city":
                    for beat8, vel in ((0, 60), (1.5, 50), (2.5, 54), (3.5, 44)):
                        for p in voicing:
                            keys.append((at(b0 + beat8), 0.45 * spb, p, hum.gauss(vel, 4)))
                    if section != "intro":
                        for beat8, p in ((0, root), (.75, root), (1.5, root + 12), (2.5, root), (3, root + 7 if root < 44 else root - 5), (3.5, root + 12)):
                            bass.append((at(b0 + beat8), 0.4 * spb, p, hum.gauss(72, 4)))
                    continue
                for k, p in enumerate(voicing):  # rải nhẹ từ dưới lên
                    keys.append((at(b0) + k * 0.014, span * spb * 0.93, p, hum.gauss(58, 4)))
                if span == 4 and section != "intro":
                    for p in voicing[1:]:
                        keys.append((at(b0 + 2.5), 1.1 * spb, p, hum.gauss(42, 4)))
                if section != "intro":
                    bass.append((at(b0), min(span, 2.3) * spb * 0.9, root, hum.gauss(74, 4)))
                    if span == 4:
                        fifth = root + 7 if root + 7 <= 50 else root - 5
                        bass.append((at(b0 + 2.5), 1.2 * spb, hum.choice([root, fifth]), hum.gauss(62, 4)))
            if style == "city" and section != "outro":
                b0 = bar * 4
                for b in range(4):
                    drums.append((at(b0 + b), 0.3, 36, hum.gauss(74, 3)))
                    drums.append((at(b0 + b + 0.5), 0.1, 42, hum.gauss(46, 4)))
                    if section != "intro":
                        drums += [(at(b0 + b + q), 0.1, 42, hum.gauss(26, 3)) for q in (0.25, 0.75)]
                        if b % 2:
                            drums.append((at(b0 + b), 0.3, 39 if i % 2 else 38, hum.gauss(52, 4)))
            if style == "lofi" and section in ("a", "b", "a2"):
                b0 = bar * 4
                fill = i == 7
                for b in ([0, 2.5] if i % 2 == 0 else [0, 1.5, 2.5]):
                    drums.append((at(b0 + b), 0.3, 36, hum.gauss(78 if b == 0 else 62, 4)))
                for b in (1, 3):
                    drums.append((at(b0 + b) + 0.012, 0.3, 38, hum.gauss(58, 4)))
                for h in range(8):
                    if not (fill and h > 5):
                        drums.append((at(b0 + h / 2), 0.1, 42, hum.gauss(44 if h % 2 == 0 else 32, 4)))
                if fill:
                    drums += [(at(b0 + 3.5), 0.3, 38, 40), (at(b0 + 3.75), 0.3, 38, 34)]
            bar += 1
    if style == "cloud":  # đệm bass chỉ là một nốt trầm rất nhẹ mỗi hai ô
        bass = [(b * 4 * spb + 0.3, 7 * spb, song["bars"][(b + 4) % 8 if b < 4 else (b - 4) % 8][0][1], 46) for b in range(0, bar, 2)]
    for start_bar, part in ((4, "a"), (12, "b"), (20, "a")):
        for beat, pitch, length in song[part]:
            if start_bar == 20 and beat >= 24 and hum.random() < 0.3:
                continue
            lead.append((at(start_bar * 4 + beat), length * spb, pitch, hum.gauss(66, 5)))
    root, voicing = song["end"]
    end = bar * 4
    keys += [(at(end) + k * 0.05, 5, p, 50) for k, p in enumerate(voicing)]
    bass.append((at(end), 4, root, 62))

    hats = [d for d in drums if d[2] == 42]
    drums = [d for d in drums if d[2] != 42]
    # tiếng đàn đệm, tiếng bass rồi mức của từng bè: đệm, bass, giai điệu, trống, nền, hi-hat
    sounds = {"lofi": (RHODES, BASS, -28, -28, -24, -25, -38, -37), "rain": (PIANO, PIANO, -28, -31, -24, 0, -42, 0),
              "cloud": (CELESTA, BASS, -36, -30, -27, 0, -26, 0), "city": (RHODES, SYNTH_BASS, -29, -28, -25, -25, -36, -37)}[style]
    stems = [(keys, sounds[0], sounds[2]), (bass, sounds[1], sounds[3]), (lead, song["lead"], sounds[4]), (drums, DRUMS, sounds[5]),
             (pad, STRINGS if style == "rain" else PAD, sounds[6]), (hats, DRUMS, sounds[7])]
    with ThreadPoolExecutor() as pool:
        audio = list(pool.map(lambda s: level(render(s[0], s[1]), s[2]) if s[0] else np.zeros((1, 2)), stems))
    n = max(map(len, audio))
    audio = [np.pad(a, ((0, n - len(a)), (0, 0))) for a in audio]
    audio[0] = filt(audio[0], "high", 170, 1)
    audio[0] += 0.8 * filt(audio[0], "high", 1200, 1)
    audio[1] = filt(audio[1], "low", 900)
    wide = {"rain": 0.45, "cloud": 0.9}.get(style, 0.18)  # độ vang chung
    audio[2] = room(audio[2], 1.8 if style != "cloud" else 3.5, 0.5, rng)
    audio[3] = filt(audio[3], "low", 6000)
    mix = tape(room(sum(audio), 1.2 if style in ("lofi", "city") else 2.6, wide, rng), rng)
    mix = filt(filt(mix, "low", 9000), "high", 35)
    hiss = filt(rng.standard_normal((n, 2)), "low", 5000)
    mix += level(hiss, -66)
    if style == "cloud":
        fade = np.minimum(1, np.arange(n) / SR / 4)
        mix *= fade[:, None]
    ticks = np.zeros((n, 2))
    where = rng.integers(0, n, int(n / SR * 2.5))
    ticks[where] = (rng.pareto(3, len(where)) * 0.02)[:, None]
    mix += np.clip(filt(ticks, "low", 4000), -0.02, 0.02)
    mix = np.tanh(level(mix, -17) * 1.1) / 1.1
    fade = int(2.5 * SR)
    mix[-fade:] *= np.linspace(1, 0, fade)[:, None] ** 2
    mix *= 0.8 / np.abs(mix).max()
    path = OUT / f"{name}.ogg"
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-f", "f32le", "-ar", str(SR), "-ac", "2", "-i", "-",
                    "-c:a", "libvorbis", "-q:a", "4" if style == "lofi" else "2", str(path)], input=mix.astype("<f4").tobytes(), check=True)
    return name, len(mix) / SR


# ---------- hiệu ứng ----------
def pack(name):
    x, sr = sf.read(next((PACKS / "fastmotion").rglob(f"{name}.flac")), always_2d=True)
    assert sr in (44100, 48000)
    x = x.mean(axis=1)
    if sr != SR:
        t = np.arange(int(len(x) * SR / sr)) / SR
        x = np.interp(t, np.arange(len(x)) / sr, x)
    return x


def layer(*parts):
    """parts: (mẫu, âm lượng, trễ giây)."""
    n = max(len(x) + int(d * SR) for x, _, d in parts)
    out = np.zeros(n)
    for x, gain, delay in parts:
        i = int(delay * SR)
        out[i : i + len(x)] += x * gain / np.abs(x).max()
    return out


def pitch(x, ratio):
    return np.interp(np.arange(0, len(x) - 1, ratio), np.arange(len(x)), x)


def chime(notes, program, tail=1.5):
    return filt(render(notes, program, tail).mean(axis=1), "low", 6000)


def crackle(rng):
    """Một tiếng củi nổ: vài xung nhiễu rất ngắn, dải tần và khoảng cách ngẫu nhiên."""
    x = np.zeros(int(0.16 * SR))
    at = 0.002
    for _ in range(rng.integers(1, 5)):
        n = int(rng.uniform(0.002, 0.012) * SR)
        i = int(at * SR)
        if i + n * 4 >= len(x):
            break
        burst = rng.standard_normal(n * 4) * np.exp(-np.arange(n * 4) / n * 1.8)
        lo = rng.uniform(500, 1800)
        x[i : i + n * 4] += filt(burst, "band", [lo, lo * 3], 1) * rng.uniform(0.3, 1)
        at += rng.exponential(0.03) + 0.004
    return x


def save(name, x, peak=0.7):
    x = filt(x, "high", 40)
    x = x * peak / np.abs(x).max()
    fade = min(len(x) // 4, int(0.012 * SR))
    x[-fade:] *= np.linspace(1, 0, fade)
    sf.write(OUT / f"{name}.wav", x, SR, subtype="PCM_16")


def make_sfx():
    rng = np.random.default_rng(5)
    wood, soft, body = pack("foley-wood-touch"), pack("impact-light-soft"), pack("impact-medium-soft")
    cloth, rustle = pack("foley-fabric-touch"), pack("foley-fabric-slide")
    for i, ratio in enumerate((0.94, 1.0, 1.07, 1.13)):  # gót rồi mũi dép trên sàn gỗ
        step = layer((pitch(soft, ratio), 1, 0), (pitch(wood, ratio * 1.2), 0.35, 0.03 + 0.004 * i), (cloth, 0.12, 0))
        save(f"step_{i + 1}", filt(step, "low", 1600))
    save("sit", filt(layer((cloth, 1, 0.05), (rustle, 0.5, 0), (body, 0.35, 0.07)), "low", 4000))
    save("stand", filt(layer((rustle, 1, 0), (cloth, 0.3, 0.12)), "low", 4500))
    save("place", filt(layer((body, 1, 0), (wood, 0.7, 0.004), (soft, 0.3, 0.07)), "low", 5000))
    save("remove", filt(layer((pack("foley-wood-slide"), 0.8, 0), (pack("pop-medium-out"), 0.5, 0.2)), "low", 5000))
    save("tile", filt(layer((wood, 1, 0), (soft, 0.5, 0)), "low", 5000))
    save("switch", pack("click-rocker-soft"))
    save("tap", filt(pack("click-tap-soft"), "low", 5000))
    save("chat", filt(pack("pop-small-bubble"), "low", 6000))
    save("emote", filt(pack("pop-medium-bubble"), "low", 6000))
    save("tick", layer((pack("writing-pencil-tick"), 0.8, 0), (chime([(0, .4, 81, 60), (.09, .8, 88, 56)], CELESTA), 0.5, 0.12)))
    save("message", chime([(0, .3, 76, 56), (.09, .6, 81, 56)], KALIMBA, 1.0))
    save("join", chime([(0, .4, 67, 60), (.13, .8, 74, 60)], VIBES, 1.0))
    save("leave", chime([(0, .4, 74, 52), (.13, .8, 67, 48)], VIBES, 1.0))
    save("timer_start", chime([(0, .5, 62, 70), (.16, .5, 69, 70), (.32, 1.2, 74, 72)], RHODES))
    bell = [(0, .8, 74, 70), (.22, .8, 78, 70), (.44, .8, 81, 72), (.66, 1.8, 86, 74), (.66, 1.8, 62, 56), (.66, 1.8, 69, 52)]
    save("timer_end", layer((chime(bell, CELESTA, 2), 1, 0), (chime(bell, VIBES, 2), 0.6, 0)))
    for i in range(8):
        save(f"crackle_{i + 1}", crackle(rng))
        key, sr = sf.read(PACKS / f"clacketier/package/sounds/mx-brown/key-{i + 1}.wav")
        assert sr == SR
        save(f"key_{i + 1}", filt(layer((key, 1, 0), (soft, 0.25, 0)), "low", 4200))
    space, _ = sf.read(PACKS / "clacketier/package/sounds/mx-brown/space.wav")
    save("key_space", filt(layer((space, 1, 0), (soft, 0.35, 0)), "low", 3500))


if __name__ == "__main__":
    names = list(SONGS)
    if sys.argv[1] == "--music":
        names = sys.argv[2:]
    else:
        make_sfx()
    with ThreadPoolExecutor(4) as pool:
        for result in pool.map(make_song, names):
            print(*result)
