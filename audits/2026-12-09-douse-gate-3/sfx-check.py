# Auditor check (gate 3): hose.mp3 seam and spectral match to the CC0 source props-splash.flac (@fastmotion/sfx 0.6.0, npm pack).
# python3 -I sfx-check.py <hose.wav> <splash.wav>   (both decoded with ffmpeg -ac 1 -ar 44100)
import sys, wave, numpy as np
def load(p):
    w = wave.open(p); return np.frombuffer(w.readframes(w.getnframes()), dtype=np.int16).astype(float) / 32768
x = load(sys.argv[1]); sr = 44100; rms = lambda a: np.sqrt(np.mean(a ** 2))
print('hose: %.3f s; first/last 10 ms rms %.3f / %.3f; seam sample jump %.4f vs median step %.4f; 50 ms envelope min/max %.3f/%.3f' % (
    len(x) / sr, rms(x[:441]), rms(x[-441:]), abs(x[0] - x[-1]), np.median(np.abs(np.diff(x))),
    min(rms(x[i:i + 2205]) for i in range(0, len(x) - 2205, 2205)), max(rms(x[i:i + 2205]) for i in range(0, len(x) - 2205, 2205))))
f = np.fft.rfftfreq(4096, 1 / sr)
def spec(a):
    s = np.mean([np.abs(np.fft.rfft(a[i:i + 4096] * np.hanning(4096))) for i in range(0, len(a) - 4096, 2048)], 0); return s / s.sum()
edges = [50 * 2 ** (i / 3) for i in range(28)]
bands = lambda v: np.log(np.array([v[(f >= a) & (f < b)].sum() for a, b in zip(edges, edges[1:])]) + 1e-12)
h, s = spec(x), spec(load(sys.argv[2])); rng = np.random.default_rng(1); n = spec(rng.standard_normal(132300))
print('spectral centroid hose %.0f Hz, splash %.0f Hz; 1/3-octave log-band correlation hose~splash %.3f, hose~white noise %.3f' % (
    (f * h).sum(), (f * s).sum(), np.corrcoef(bands(h), bands(s))[0, 1], np.corrcoef(bands(h), bands(n))[0, 1]))
