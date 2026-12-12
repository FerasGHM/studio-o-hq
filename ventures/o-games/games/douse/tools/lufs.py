# BS.1770-4 loudness of the captures written by tools/loudness.cjs (numpy only).
# python3 tools/lufs.py <dir>  -> per sound: integrated LUFS (gated), max momentary (400 ms) LUFS, true-ish peak dBFS
import sys, os, glob, numpy as np
d = sys.argv[1]; fs = float(open(os.path.join(d, 'sr.txt')).read())
def biquad(x, b, a):
    y = np.zeros_like(x); x1 = x2 = y1 = y2 = 0.0
    for i, v in enumerate(x):
        o = b[0] * v + b[1] * x1 + b[2] * x2 - a[1] * y1 - a[2] * y2; x2, x1, y2, y1 = x1, v, y1, o; y[i] = o
    return y
def kweight(x):
    # pyloudnorm's fs-independent derivation of the BS.1770 pre-filter (high shelf) and RLB high-pass
    G, Q, fc = 3.99984385397, 0.7071752369554193, 1681.9744509555319
    A = 10 ** (G / 40); w0 = 2 * np.pi * fc / fs; al = np.sin(w0) / (2 * Q)
    b = [A * ((A + 1) + (A - 1) * np.cos(w0) + 2 * np.sqrt(A) * al), -2 * A * ((A - 1) + (A + 1) * np.cos(w0)), A * ((A + 1) + (A - 1) * np.cos(w0) - 2 * np.sqrt(A) * al)]
    a = [(A + 1) - (A - 1) * np.cos(w0) + 2 * np.sqrt(A) * al, 2 * ((A - 1) - (A + 1) * np.cos(w0)), (A + 1) - (A - 1) * np.cos(w0) - 2 * np.sqrt(A) * al]
    b = [v / a[0] for v in b]; a = [1, a[1] / a[0], a[2] / a[0]]
    x = biquad(x, b, a)
    Q, fc = 0.5003270373253953, 38.13547087613982; w0 = 2 * np.pi * fc / fs; al = np.sin(w0) / (2 * Q)
    b = [(1 + np.cos(w0)) / 2, -(1 + np.cos(w0)), (1 + np.cos(w0)) / 2]; a = [1 + al, -2 * np.cos(w0), 1 - al]
    b = [v / a[0] for v in b]; a = [1, a[1] / a[0], a[2] / a[0]]
    return biquad(x, b, a)
def measure(x):
    y = kweight(x.astype(float)); n = int(0.4 * fs); h = int(0.1 * fs)
    if len(y) < n: return None
    ms = np.array([np.mean(y[i:i + n] ** 2) for i in range(0, len(y) - n + 1, h)])
    L = -0.691 + 10 * np.log10(ms + 1e-20)
    g = ms[L > -70]
    if not len(g): return None
    rel = -0.691 + 10 * np.log10(g.mean()) - 10; g2 = ms[(L > -70) & (L > rel)]
    return -0.691 + 10 * np.log10(g2.mean()), L.max(), 20 * np.log10(np.abs(x).max() + 1e-12)
rows = []
for f in sorted(glob.glob(os.path.join(d, '*.f32'))):
    x = np.fromfile(f, dtype=np.float32); m = measure(x)
    rows.append((os.path.basename(f)[:-4], m))
for n, m in rows: print(f"{n:18s} " + ("silent" if not m else f"I {m[0]:6.1f} LUFS  Mmax {m[1]:6.1f}  peak {m[2]:6.1f} dBFS"))
