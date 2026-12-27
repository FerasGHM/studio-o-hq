"""Makes finished takes, upright 1080 x 1920 with sound, from recordings of tests/reel:
a folder with one <take>.mp4 each, or one long recording.
  python3 cut.py recordings reel.txt sfx_folder out_folder [crop=w:h:x:y] [only=duel,ult-Firebird]
crop: the game's picture inside the recording. Without it the middle 9:16 part is used.
"""
import sys, os, json, subprocess, wave, numpy as np
from concurrent.futures import ThreadPoolExecutor
import sound
rec, log, sfx, out = sys.argv[1:5]
o = dict(a.split('=', 1) for a in sys.argv[5:])
os.makedirs(out, exist_ok=True)
def size(rec):
    i = json.loads(subprocess.run(['ffprobe', '-v', 'error', '-select_streams', 'v:0', '-show_entries', 'stream=width,height', '-of', 'json', rec], capture_output=True, check=True).stdout)['streams'][0]
    if 'crop' in o: return o['crop']
    W, H = i['width'], i['height']
    w = min(W, H * 9 // 16) // 2 * 2; h = min(H, w * 16 // 9) // 2 * 2
    return f'{w}:{h}:{(W - w) // 2}:{(H - h) // 2}'
def pinks(rec, crop, most):
    """Where each pink picture ends, seconds."""
    raw = subprocess.run(['ffmpeg', '-v', 'error', *most, '-i', rec, '-vf', f'fps=60,crop={crop},scale=4:4:flags=area', '-f', 'rawvideo', '-pix_fmt', 'rgb24', '-'], capture_output=True, check=True).stdout
    c = np.frombuffer(raw, np.uint8).reshape(-1, 16, 3).mean(1)
    on = (c[:, 0] > 190) & (c[:, 1] < 90) & (c[:, 2] > 190)
    return [i / 60 for i in range(1, len(on)) if on[i - 1] and not on[i]]
takes = sound.read(log)
sources = []
if os.path.isdir(rec):
    for name in takes:
        f = f'{rec}/{name}.mp4'
        if not os.path.exists(f): print('no recording of', name); continue
        crop = size(f); at = pinks(f, crop, ['-t', '6'])
        if not at: print('no pink picture in', name); continue
        sources.append((f, crop, at[0]))
    takes = {os.path.basename(f)[:-4]: takes[os.path.basename(f)[:-4]] for f, _, _ in sources}
else:
    crop = size(rec); starts = pinks(rec, crop, [])
    print(len(starts), 'pink pictures,', len(takes), 'takes in the log')
    assert len(starts) == len(takes), 'they do not match: ' + ', '.join(f'{s:.1f}' for s in starts)
    sources = [(rec, crop, s) for s in starts]
def one(job):
    (name, ev), (rec, crop, at) = job
    long = ev[-1][0] - .05
    a = sound.track(ev, long, sfx, crowd='brawl' in name)
    wav = f'{out}/{name}.wav'
    with wave.open(wav, 'wb') as f: f.setnchannels(2); f.setsampwidth(2); f.setframerate(sound.SR); f.writeframes((a.T * 32000).astype('<i2').tobytes())
    subprocess.run(['ffmpeg', '-v', 'error', '-y', '-ss', f'{at + .034:.3f}', '-i', rec, '-ss', '0.034', '-i', wav, '-t', f'{long - .04:.3f}', '-map', '0:v:0', '-map', '1:a:0',
        '-vf', f'crop={crop},scale=1080:1920:flags=lanczos,fps=60,format=yuv420p', '-af', 'loudnorm=I=-14:TP=-1.2:LRA=9,aresample=48000',
        '-c:v', 'libx264', '-preset', 'medium', '-crf', '17', '-c:a', 'aac', '-b:a', '256k', '-movflags', '+faststart', f'{out}/{name}.mp4'], check=True)
    os.remove(wav); print(name, f'{long:.1f} s')
jobs = [j for j in zip(takes.items(), sources) if 'only' not in o or any(j[0][0].startswith(k) for k in o['only'].split(','))]
with ThreadPoolExecutor(2) as pool: list(pool.map(one, jobs))
