"""Lays sound under a take by its REEL lines (tests/reel). Everything here may be used on TikTok and Instagram:
recorded sounds from "SFX Kit" by Wyzowl (npm @fastmotion/sfx, CC0 1.0), the rest and all drums are made in this file.
  track(events, seconds, sfx_dir, music=True) -> float32 stereo at 48 kHz
"""
import subprocess, functools, numpy as np
from scipy.signal import butter, sosfilt, fftconvolve
SR = 48000
rng = np.random.default_rng(7)
def filt(x, kind, f): return sosfilt(butter(2, f, kind, fs=SR, output='sos'), x)
def env(n, a, d): t = np.arange(n) / SR; return np.minimum(1, t / max(a, 1e-4)) * np.exp(-t / d)
def noise(s): return rng.standard_normal(int(s * SR)).astype(np.float32)

DIR = None
@functools.lru_cache(None)
def clip(name, speed=1.0):
    raw = subprocess.run(['ffmpeg', '-v', 'error', '-i', f'{DIR}/{name}.flac', '-af', f'asetrate={int(SR * speed)},aresample={SR}' if speed != 1 else 'anull', '-ac', '1', '-ar', str(SR), '-f', 'f32le', '-'], capture_output=True, check=True).stdout
    x = np.frombuffer(raw, np.float32).copy()
    x /= max(1e-6, np.abs(x).max())
    on = np.argmax(np.abs(x) > 0.05)
    return x[max(0, on - 200):]

# ---------------------------------------------------------------- elements, made here
@functools.lru_cache(None)
def fire(s):
    n = int(s * SR); x = filt(noise(s), 'bandpass', [120, 1400]) * (1 + .7 * np.interp(np.arange(n), np.arange(n // 1200 + 2) * 1200, rng.random(n // 1200 + 2)))
    crack = np.zeros(n)
    for at in rng.integers(0, n - 400, int(s * 40)): crack[at:at + 300] += rng.standard_normal(300) * np.exp(-np.arange(300) / 50) * rng.random()
    return norm((x * 2 + filt(crack, 'highpass', 1500) * .8) * env(n, .04, s * .4))
@functools.lru_cache(None)
def water(s):
    n = int(s * SR); x = filt(noise(s), 'bandpass', [300, 5000]) * env(n, .03, s * .3) + filt(noise(s), 'lowpass', 400) * env(n, .02, s * .25) * 3
    for at in rng.integers(0, max(1, int(n * .7)), int(s * 30)):
        m = int(rng.uniform(.02, .06) * SR); f0 = rng.uniform(400, 1600); t = np.arange(m) / SR
        b = np.sin(2 * np.pi * (f0 * t + f0 * 6 * t * t)) * np.exp(-t * 60) * .5; e = min(n, at + m); x[at:e] += b[:e - at]
    return norm(x)
@functools.lru_cache(None)
def earth(s):
    n = int(s * SR); x = filt(noise(s), 'lowpass', 160) * env(n, .01, s * .45) * 6
    for at in (rng.random(int(s * 26)) ** 1.6 * n * .85).astype(int):
        m = int(rng.uniform(.02, .09) * SR); g = filt(rng.standard_normal(m), 'bandpass', [150, rng.uniform(500, 2200)]) * np.exp(-np.arange(m) / (m * .25)); e = min(n, at + m); x[at:e] += g[:e - at] * rng.uniform(.4, 1.6)
    return norm(x)
@functools.lru_cache(None)
def air(s):
    n = int(s * SR); out = np.zeros(n); w = noise(s); step = 1024
    for i in range(0, n, step):  # a band that sweeps up and down
        k = i / n; f = 350 + 1500 * np.sin(np.pi * k) ** 2
        seg = w[max(0, i - 2048):i + step]; out[i:i + step] = filt(seg, 'bandpass', [f * .6, f * 1.6])[-min(step, n - i):]
    return norm(out * np.sin(np.pi * np.clip(np.arange(n) / n, 0, 1)) ** .7)
EL = {'Fire': fire, 'Water': water, 'Earth': earth, 'Air': air}
def norm(x): return (x / max(1e-6, np.abs(x).max())).astype(np.float32)
@functools.lru_cache(None)
def sub(s, f0=85, f1=32):
    t = np.arange(int(s * SR)) / SR; f = f1 + (f0 - f1) * np.exp(-t * 7)
    return norm(np.tanh(1.8 * np.sin(2 * np.pi * np.cumsum(f) / SR)) * np.exp(-t / (s * .35)))

# ---------------------------------------------------------------- drums
@functools.lru_cache(None)
def taiko(f, hard):
    t = np.arange(int(1.1 * SR)) / SR
    x = sum(a * np.sin(2 * np.pi * np.cumsum(f * m * (1 + .5 * np.exp(-t * 32))) / SR) * np.exp(-t * d) for m, a, d in ((1, 1, 5.5), (1.59, .45, 9), (2.14, .25, 13), (2.65, .15, 17)))
    return norm(x + filt(noise(1.1), 'bandpass', [180, 2400]) * np.exp(-t * 70) * (1.5 * hard))
@functools.lru_cache(None)
def stick():
    t = np.arange(int(.12 * SR)) / SR
    return norm((np.sin(2 * np.pi * 1750 * t) + .6 * np.sin(2 * np.pi * 2630 * t)) * np.exp(-t * 90) + filt(noise(.12), 'highpass', 2500) * np.exp(-t * 160))
@functools.lru_cache(None)
def pluck(f, s=.7):  # a plucked string with a hard, buzzing attack
    n = int(s * SR); p = int(SR / f); buf = rng.uniform(-1, 1, p); out = np.empty(n)
    for i in range(0, n, p):
        m = min(p, n - i); out[i:i + m] = buf[:m]; buf = .497 * (buf + np.roll(buf, 1))
    return norm(np.tanh(out * 2.2) * np.exp(-np.arange(n) / SR / (s * .5)))
def beat(mix, seconds, big, quiet, bpm=150):
    """Drums that drive the fight: they grow in layers, fall silent before each great blow and return on it."""
    s16 = 60 / bpm / 4; bar = 16 * s16
    scale = [146.83, 155.56, 196.0, 220.0, 233.08, 293.66]  # an old Japanese scale (in) on D
    anchors = sorted([0.0] + [b for b in big if b < seconds - 1])
    for n, a in enumerate(anchors):
        end = anchors[n + 1] if n + 1 < len(anchors) else seconds
        riff = rng.integers(0, len(scale), 16)
        i = 0
        while a + i * s16 < end - .02:
            t = a + i * s16; k = i % 16; layer = min(3, i // 32 + (1 if n else 0)); fill = (i // 16) % 4 == 3 and k >= 10
            if not any(q0 <= t < q1 for q0, q1 in quiet):
                h = rng.uniform(.85, 1)
                if k in (0, 6, 10) or fill: put(mix, taiko(68 if k != 10 else 82, 1), t, .62 * h, -.1)
                if layer >= 1 and (k in (4, 12, 14) or k % 2 == 0 and layer == 3): put(mix, taiko(118, .8), t, .3 * h, .25)
                if layer >= 1 and k % 2 == 1 and rng.random() < .55: put(mix, stick(), t, .1 * h, .4)
                if layer >= 2 and k in (0, 3, 6, 8, 11, 14): put(mix, pluck(scale[riff[k]] * (2 if k in (3, 11) else 1)), t, .2 * h, -.3)
            i += 1

# ---------------------------------------------------------------- putting it together
def put(mix, x, t, gain=1.0, pan=0.0):
    i = int(t * SR)
    if i < 0: x = x[-i:]; i = 0
    n = min(len(x), mix.shape[1] - i)
    if n <= 0: return
    a = (pan + 1) * np.pi / 4
    mix[0, i:i + n] += x[:n] * gain * np.cos(a) * 1.414; mix[1, i:i + n] += x[:n] * gain * np.sin(a) * 1.414
def element_of(move, given):
    if given in EL: return given
    for e in EL:
        if move.startswith(e): return e
    return {'Firebird': 'Fire', 'Sunfall': 'Fire', 'Inferno': 'Fire', 'Leviathan': 'Water', 'GreatWave': 'Water', 'Abyss': 'Water', 'Colossus': 'Earth', 'Mountainfall': 'Earth', 'Upheaval': 'Earth'}.get(move, 'Air')
ULTS = {'Firebird', 'Sunfall', 'Inferno', 'Leviathan', 'GreatWave', 'Abyss', 'Colossus', 'Mountainfall', 'Upheaval', 'StormEye', 'Tempest', 'Skybreaker'}

def track(events, seconds, sfx, music=True, crowd=False):
    """events: [t, type, id, from, move, element, value, heavy]"""
    global DIR
    DIR = sfx
    fx = np.zeros((2, int((seconds + .01) * SR)), np.float32); dr = np.zeros_like(fx)
    big, quiet, last = [], [], {}
    def often(k, t, gap):
        if t - last.get(k, -9) < gap: return False
        last[k] = t; return True
    beats = {}
    for e in events:
        if e[1] == 'beat': beats.setdefault((e[2], e[3], e[4]), []).append(e[0])
    for e in events:
        t, kind, who, by, move = e[0], e[1], e[2], e[3], e[4]
        near = 1.0 if not crowd or '1' in (who, by) else .35
        pan = -.25 if who == '1' else .25
        el = element_of(move, e[5])
        v = float(e[6]) if e[6] else 0
        sp = round(float(rng.uniform(.92, 1.08)), 2)
        if kind == 'move' and move in ULTS:
            put(fx, clip('risers-and-fallers/riser-1s-strong'), t + v - 1.0, .45 * near); put(fx, EL[el](1.2), t, .4 * near, pan)
            if near == 1: quiet.append((t, t + v)); big.append(t + v)
        elif kind == 'move':
            strike = 'Strike' in move
            if often('swing' + who, t, .09): put(fx, clip('whooshes/whoosh-fast-' + ('soft' if strike else 'hard'), sp), t + v - .08, (.3 if strike else .5) * near, pan)
            put(fx, EL[el](.45 if strike else 1.0), t + v - .02, (.22 if strike else .55) * near, pan)
            if not strike and el == 'Earth': put(fx, sub(.7), t + v, .5 * near)
        elif kind == 'cine':
            put(fx, clip('cinematic-hits/cinematic-slam-massive'), t, .75 * near); put(fx, sub(1.4), t, .8 * near); put(fx, EL[el](max(1.0, v)), t, .5 * near)
            if el == 'Air': put(fx, clip('cinematic-hits/cinematic-thunder-massive'), t + .1, .45 * near)
        elif kind == 'beat':
            end = t == beats[(who, by, move)][-1] or e[0] + .6 < min([b for b in beats[(who, by, move)] if b > t] or [t + 9])
            put(fx, clip('impacts/impact-heavy-hard', sp), t, .6 * near, pan)
            if end:
                put(fx, clip('cinematic-hits/cinematic-drum-massive'), t, .8 * near); put(fx, sub(1.6, 110, 28), t, .9 * near); put(fx, EL[el](1.8), t, .7 * near)
                if near == 1: big.append(t)
        elif kind == 'hit':
            if often('hit' + who, t, .05):
                h = bool(e[7])
                put(fx, clip('impacts/impact-' + ('heavy-hard' if h else 'medium-hard'), sp), t, (.8 if h else .55) * near, pan)
                put(fx, sub(.5 if not h else .9, 140, 45), t, (.35 if not h else .75) * near)
        elif kind == 'slam' or kind == 'splat': put(fx, clip('cinematic-hits/cinematic-slam-big'), t, .7 * near); put(fx, earth(1.2), t, .55 * near); put(fx, sub(1.0), t, .7 * near)
        elif kind in ('dash', 'chase', 'escape'): put(fx, clip('whooshes/whoosh-medium-hard', sp), t - .05, .5 * near, pan)
        elif kind in ('blocked', 'defend', 'perfect'): put(fx, clip('cinematic-hits/cinematic-metal-big', 1.3), t, .35 * near, pan)
        elif kind in ('wall', 'wallbreak'): put(fx, earth(.9), t, .5 * near)
        elif kind == 'down' and often('down' + who, t, .3): put(fx, clip('impacts/impact-deep-firm'), t, .4 * near, pan)
        elif kind == 'ko' and near == 1: put(fx, clip('cinematic-hits/cinematic-thunder-big'), t, .6); put(fx, sub(2.2, 90, 24), t, .9); big.append(t); quiet.append((t + .1, t + 1.6))
    if music:
        clean = []
        for b in sorted(big):
            if not clean or b - clean[-1] > 1.2: clean.append(b)
        beat(dr, seconds, clean, quiet)
        # the drums give way whenever something loud happens
        level = np.abs(fx).max(0); hop = 480; m = level[:len(level) // hop * hop].reshape(-1, hop).max(1)
        for i in range(1, len(m)): m[i] = max(m[i], m[i - 1] * .93)
        duck = np.interp(np.arange(fx.shape[1]), np.arange(len(m)) * hop, 1 - .5 * np.clip(m, 0, 1))
        dr *= duck.astype(np.float32)
    room = (rng.standard_normal((2, int(1.3 * SR))) * np.exp(-np.arange(int(1.3 * SR)) / SR / .28)).astype(np.float32)
    out = .8 * fx + .85 * dr
    wet = np.stack([fftconvolve(filt(out[c], 'highpass', 180), room[c])[:out.shape[1]] for c in (0, 1)])
    out = out + wet * .1 * np.abs(out).max() / max(1e-6, np.abs(wet).max()) * 2
    out = np.tanh(out * 1.05)
    fade = int(.35 * SR); out[:, -fade:] *= np.linspace(1, 0, fade)
    return out.astype(np.float32)

def read(path):
    """REEL lines -> { take: [events] }"""
    takes = {}
    for line in open(path, encoding='utf8', errors='ignore'):
        if 'REEL|' not in line: continue
        p = line.rstrip('\n').split('REEL|', 1)[1].split('|')
        if len(p) < 3: continue
        p = (p + [''] * 9)[:9]
        takes.setdefault(p[0], []).append([float(p[1]), *p[2:9]])
    return takes
