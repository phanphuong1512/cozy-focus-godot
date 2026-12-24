# /// script
# requires-python = ">=3.10"
# dependencies = ["numpy", "scipy", "mido", "soundfile"]
# ///
"""Dựng toàn bộ sounds/ của game: nhạc piano, hiệu ứng, tiếng phím.

Cần: fluidsynth + fluid-soundfont-gm (apt), và hai gói npm đã giải nén vào một thư mục:
    npm pack @fastmotion/sfx@0.7.0 clacketier@0.1.0   (giải nén thành fastmotion/ và clacketier/)
Chạy: uv run tools/build_audio.py <thư mục chứa hai gói>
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
PACKS = Path(sys.argv[1])
PIANO, CELESTA, PAD = 0, 8, 89


# ---------- âm thanh ----------
def filt(x, kind, hz, order=2):
    return sosfilt(butter(order, hz, kind, fs=SR, output="sos"), x, axis=0)


def render(notes, program, tail=3.0):
    """notes: (giây, độ dài, cao độ, lực). Trả về stereo float."""
    mid = mido.MidiFile(ticks_per_beat=1000)
    track = mido.MidiTrack()
    mid.tracks.append(track)
    events = [(0, mido.Message("program_change", program=program))]
    for start, length, pitch, vel in notes:
        vel = int(np.clip(vel, 1, 127))
        events.append((max(0, start), mido.Message("note_on", note=pitch, velocity=vel)))
        events.append((max(0, start) + length, mido.Message("note_off", note=pitch)))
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
# Piano thưa, vang dài, nhiều khoảng lặng. Mỗi câu dài 8 phách: (nốt trầm rải từ dưới lên, giai điệu).
# Giai điệu: (phách, cao độ, độ ngân tính bằng phách). Câu không có giai điệu là chỗ nghỉ.
SONGS = {
    "music_1": dict(bpm=58, seed=3, phrases=[  # Rê trưởng
        ([38, 57, 62], [(2, 78, 2), (4, 81, 4)]),
        ([43, 59, 62], [(1, 78, 1), (2, 74, 5)]),
        ([38, 57, 66], []),
        ([47, 57, 62], [(1, 76, 1), (2, 78, 2), (4, 73, 1), (5, 74, 3)]),
        ([43, 57, 62], [(1, 71, 1), (2, 74, 2), (4, 69, 4)]),
        ([45, 59, 64], [(2, 76, 1), (3, 74, 1), (4, 71, 4)]),
        ([38, 57, 62], [(2, 69, 5)]),
        ([40, 59, 66], []),
        ([43, 59, 66], [(0, 74, 1), (1, 78, 1), (2, 83, 3), (5, 81, 3)]),
        ([42, 57, 64], [(1, 81, 1), (2, 78, 2), (4, 76, 4)]),
        ([40, 59, 62], [(1, 74, 1), (2, 79, 2), (4, 78, 4)]),
        ([45, 57, 64], [(2, 73, 1), (3, 76, 5)]),
        ([38, 57, 62], [(2, 78, 2), (4, 81, 4)]),
        ([43, 59, 62], [(1, 78, 1), (2, 74, 2), (5, 69, 3)]),
        ([38, 57, 66], [(3, 74, 5)]),
    ]),
    "music_2": dict(bpm=52, seed=11, phrases=[  # Fa trưởng, trầm hơn
        ([41, 60, 64], [(2, 72, 1), (3, 76, 5)]),
        ([45, 60, 67], [(2, 74, 1), (3, 72, 1), (4, 67, 4)]),
        ([46, 58, 65], [(2, 69, 1), (3, 74, 1), (4, 72, 4)]),
        ([36, 58, 65], []),
        ([38, 57, 65], [(1, 77, 1), (2, 76, 1), (3, 72, 5)]),
        ([46, 57, 62], [(1, 70, 1), (2, 74, 2), (4, 69, 4)]),
        ([43, 58, 65], [(2, 70, 1), (3, 69, 1), (4, 65, 4)]),
        ([36, 55, 64], [(3, 67, 5)]),
        ([41, 60, 67], []),
        ([46, 62, 65], [(0, 77, 1), (1, 81, 1), (2, 84, 3), (5, 81, 3)]),
        ([45, 60, 64], [(1, 79, 1), (2, 76, 2), (4, 72, 4)]),
        ([41, 60, 64], [(2, 72, 1), (3, 76, 5)]),
        ([46, 58, 65], [(2, 74, 1), (3, 72, 5)]),
        ([41, 60, 69], [(3, 72, 5)]),
    ]),
    "music_3": dict(bpm=63, seed=23, phrases=[  # Son trưởng, trong hơn
        ([43, 62, 66], [(1, 83, 1), (2, 81, 1), (3, 78, 5)]),
        ([43, 62, 64], []),
        ([48, 60, 67], [(1, 79, 1), (2, 83, 1), (3, 76, 5)]),
        ([50, 62, 69], [(1, 78, 1), (2, 81, 2), (4, 74, 4)]),
        ([40, 59, 67], [(1, 71, 1), (2, 74, 1), (3, 79, 5)]),
        ([47, 62, 69], [(1, 78, 1), (2, 74, 1), (3, 71, 5)]),
        ([48, 60, 64], [(1, 72, 1), (2, 76, 1), (3, 79, 1), (4, 74, 4)]),
        ([50, 57, 66], [(3, 69, 5)]),
        ([43, 62, 66], []),
        ([40, 59, 67], [(0, 86, 1), (1, 83, 1), (2, 79, 2), (5, 78, 3)]),
        ([48, 60, 67], [(0, 84, 1), (1, 83, 1), (2, 79, 2), (5, 76, 3)]),
        ([43, 62, 69], [(1, 83, 1), (2, 81, 1), (3, 78, 5)]),
        ([45, 60, 67], [(1, 76, 1), (2, 79, 1), (3, 71, 5)]),
        ([50, 60, 69], [(1, 74, 1), (2, 78, 1), (3, 81, 5)]),
        ([48, 60, 64], [(2, 79, 1), (3, 74, 5)]),
        ([43, 62, 66], [(3, 71, 5)]),
    ]),
}


def check_melody(name, song):
    """Nốt ngân từ hai phách trở lên không được nằm ngay trên một nốt hợp âm nửa cung."""
    for low, tune in song["phrases"]:
        tones = {p % 12 for p in low}
        for beat, pitch_, length in tune:
            assert length < 2 or pitch_ % 12 in tones or (pitch_ - 1) % 12 not in tones, (name, low, beat, pitch_)


def make_song(name):
    song = SONGS[name]
    check_melody(name, song)
    rng, hum = np.random.default_rng(song["seed"]), random.Random(song["seed"])
    spb = 60 / song["bpm"]
    piano, pad = [], []
    for i, (low, tune) in enumerate(song["phrases"]):
        t0 = i * 8 * spb + 0.5
        for k, p in enumerate(low):  # tay trái rải chậm, mỗi câu một chút khác
            piano.append((t0 + k * spb * hum.choice([0.5, 1]) + hum.gauss(0, 0.015), 7 * spb, p, hum.gauss(44 - 3 * k, 3)))
        for beat, p, length in tune:
            piano.append((t0 + beat * spb + hum.gauss(0, 0.02), length * spb, p, hum.gauss(54, 5)))
        pad += [(t0, 8.4 * spb, p, 50) for p in low[1:]]
    with ThreadPoolExecutor() as pool:
        dry, soft = pool.map(lambda s: render(*s), [(piano, PIANO, 7), (pad, PAD, 7)])
    n = max(len(dry), len(soft))
    dry, soft = (np.pad(x, ((0, n - len(x)), (0, 0))) for x in (dry, soft))
    dry = filt(level(dry, -22), "low", 3200, 1)
    soft = filt(level(soft, -33), "low", 1400)
    # vang ngắn rồi vang rất dài, để từng nốt tan vào khoảng lặng
    mix = room(dry + soft, 5.5, 0.55, rng)
    mix = filt(tape(mix, rng), "high", 40)
    fade = int(5 * SR)
    mix[-fade:] *= np.linspace(1, 0, fade)[:, None] ** 2
    mix = np.tanh(level(mix, -20) * 1.1) / 1.1
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-f", "f32le", "-ar", str(SR), "-ac", "2", "-i", "-",
                    "-c:a", "libvorbis", "-q:a", "3", str(OUT / f"{name}.ogg")],
                   input=mix.astype("<f4").tobytes(), check=True)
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
    grit = pack("foley-paper-touch")
    for i, ratio in enumerate((0.9, 1.0, 1.08, 1.16)):  # bước chân: cục, hơi sạn
        step = layer((pitch(soft, ratio), 1, 0), (pitch(grit, ratio * 0.7), 0.5, 0.004), (pitch(grit, ratio * 0.8), 0.25, 0.045))
        save(f"step_{i + 1}", filt(step, "low", 1900))
    save("sit", filt(layer((cloth, 1, 0.05), (rustle, 0.5, 0), (body, 0.35, 0.07)), "low", 4000))
    save("stand", filt(layer((rustle, 1, 0), (cloth, 0.3, 0.12)), "low", 4500))
    block = layer((pitch(wood, 0.8), 1, 0), (body, 0.8, 0), (pitch(grit, 0.8), 0.35, 0.003))
    save("place", filt(block, "low", 3500))
    save("tile", filt(layer((pitch(wood, 0.95), 1, 0), (soft, 0.6, 0), (grit, 0.3, 0.003)), "low", 3500))
    crumble = [(pitch(x, q), g, d) for x, q, g, d in
               ((wood, 0.9, 1, 0), (grit, 0.7, 0.6, 0.012), (wood, 1.25, 0.6, 0.038), (grit, 0.9, 0.5, 0.055), (wood, 1.1, 0.35, 0.082))]
    save("remove", filt(layer(*crumble, (pack("pop-small-out"), 0.45, 0.13)), "low", 4500))
    save("switch", pack("click-rocker-soft"))
    save("tap", filt(pack("click-tap-soft"), "low", 5000))
    save("chat", filt(pack("pop-small-bubble"), "low", 6000))
    save("emote", filt(pack("pop-medium-bubble"), "low", 6000))
    save("tick", layer((pack("writing-pencil-tick"), 0.8, 0), (chime([(0, .4, 81, 60), (.09, .8, 88, 56)], CELESTA), 0.5, 0.12)))
    save("message", chime([(0, .3, 76, 56), (.09, .6, 81, 56)], PIANO, 1.5))
    save("join", chime([(0, .4, 67, 60), (.13, .8, 74, 60)], PIANO, 1.5))
    save("leave", chime([(0, .4, 74, 52), (.13, .8, 67, 48)], PIANO, 1.5))
    save("timer_start", chime([(0, .5, 62, 70), (.16, .5, 69, 70), (.32, 1.2, 74, 72)], PIANO))
    bell = [(0, .8, 74, 70), (.22, .8, 78, 70), (.44, .8, 81, 72), (.66, 1.8, 86, 74), (.66, 1.8, 62, 56), (.66, 1.8, 69, 52)]
    save("timer_end", layer((chime(bell, PIANO, 2), 1, 0), (chime(bell, CELESTA, 2), 0.6, 0)))
    for i in range(8):
        save(f"crackle_{i + 1}", crackle(rng))
        key, sr = sf.read(PACKS / f"clacketier/package/sounds/mx-brown/key-{i + 1}.wav")
        assert sr == SR
        save(f"key_{i + 1}", filt(layer((key, 1, 0), (soft, 0.25, 0)), "low", 4200))
    space, _ = sf.read(PACKS / "clacketier/package/sounds/mx-brown/space.wav")
    save("key_space", filt(layer((space, 1, 0), (soft, 0.35, 0)), "low", 3500))


if __name__ == "__main__":
    make_sfx()
    with ThreadPoolExecutor() as pool:
        for result in pool.map(make_song, SONGS):
            print(*result)
