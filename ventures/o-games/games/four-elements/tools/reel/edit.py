"""Joins pieces of recorded takes (tests/reel) into upright 1080 x 1920 videos with one sound track.
  python3 edit.py recordings_folder reel.txt sfx_folder out_folder plan.json [video ...]
plan.json: { "video": [["take", from, to], ...] }, seconds after the pink picture, the same clock as reel.txt.
The recordings' own sound is never used: it comes from Roblox's library and may only be played inside Roblox.
"""
import sys, os, json, subprocess, wave
from concurrent.futures import ThreadPoolExecutor
import numpy as np
import sound
rec, log, sfx, out, plan = sys.argv[1:6]
plan = json.load(open(plan)); only = sys.argv[6:]
takes = sound.read(log); os.makedirs(out, exist_ok=True)
FPS = 30  # what Studio's recorder gives
def pink(f):
    raw = subprocess.run(['ffmpeg', '-v', 'error', '-t', '2', '-i', f, '-an', '-vf', 'fps=60,scale=4:4:flags=area', '-f', 'rawvideo', '-pix_fmt', 'rgb24', '-'], capture_output=True, check=True).stdout
    c = np.frombuffer(raw, np.uint8).reshape(-1, 16, 3).mean(1)
    on = (c[:, 0] > 190) & (c[:, 1] < 90) & (c[:, 2] > 190)
    return next(i / 60 for i in range(1, len(on)) if on[i - 1] and not on[i])
def make(name):
    events, args, graph, at = [], [], [], 0.0
    for i, (take, a, b) in enumerate(plan[name]):
        b = a + round((b - a) * FPS) / FPS
        f = f'{rec}/{take}.mp4'
        args += ['-ss', f'{pink(f) + a:.3f}', '-t', f'{b - a + .2:.3f}', '-i', f]
        graph.append(f'[{i}:v]crop=1206:2144,fps={FPS},trim=end_frame={round((b - a) * FPS)},setpts=PTS-STARTPTS,scale=1080:1920:flags=lanczos,setsar=1[v{i}]')
        for e in takes[take]:
            if a - .3 <= e[0] < b and not (i and e[0] < a): events.append([e[0] - a + at, *e[1:]])
        at += b - a
    n = len(plan[name])
    graph.append(''.join(f'[v{i}]' for i in range(n)) + f'concat=n={n}:v=1:a=0,format=yuv420p[v]')
    x = sound.track(sorted(events, key=lambda e: e[0]), at, sfx, crowd='brawl' in plan[name][0][0])
    wav = f'{out}/{name}.wav'
    with wave.open(wav, 'wb') as f: f.setnchannels(2); f.setsampwidth(2); f.setframerate(sound.SR); f.writeframes((x.T * 32000).astype('<i2').tobytes())
    subprocess.run(['ffmpeg', '-v', 'error', '-y', *args, '-i', wav, '-filter_complex', ';'.join(graph), '-map', '[v]', '-map', f'{n}:a', '-t', f'{at:.3f}',
        '-af', 'loudnorm=I=-14:TP=-1.2:LRA=9,aresample=48000', '-c:v', 'libx264', '-preset', 'medium', '-crf', '18', '-c:a', 'aac', '-b:a', '256k', '-movflags', '+faststart', f'{out}/{name}.mp4'], check=True)
    os.remove(wav); print(name, f'{at:.1f} s', os.path.getsize(f'{out}/{name}.mp4') // 1000000, 'MB')
with ThreadPoolExecutor(2) as pool: list(pool.map(make, only or plan))
