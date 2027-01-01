"""A small band of real instruments. Give it chords and melodies, get a tune that loops without a seam.
The notes come from the tonejs-instruments recordings (CC BY 3.0). The drums are made here."""
import numpy as np, subprocess, glob, os, re, wave
SR = 44100
HOME = os.environ.get("BAND", "/home/claude/inst/node_modules")
STEP = dict(c=0, d=2, e=4, f=5, g=7, a=9, b=11)
def midi(n):
    m = re.match(r"([a-gA-G])([#sb]?)(-?\d)", n)
    return 12 + 12 * int(m[3]) + STEP[m[1].lower()] + {"#": 1, "s": 1, "b": -1, "": 0}[m[2]]
_kept = {}
def cents(a, f):
    n = min(len(a), SR * 2)
    if n < 6000: return 0
    S = np.abs(np.fft.rfft(a[2000:n] * np.hanning(n - 2000), 1 << 19)); hz = SR / (1 << 19); c = np.arange(-130, 131, 2)
    return int(c[np.argmax([sum(S[int(f * 2 ** (q / 1200) * h / hz) - 1:int(f * 2 ** (q / 1200) * h / hz) + 2].max() / h ** .5 for h in range(1, 6) if f * h < 12000) for q in c])])
def samples(inst):
    if inst in _kept: return _kept[inst]
    out = {}
    for f in glob.glob(f"{HOME}/tonejs-instrument-{inst}-mp3/*.mp3"):
        n = os.path.basename(f)[:-4]
        if not re.fullmatch(r"[A-G]s?\d", n): continue
        a = np.frombuffer(subprocess.run(["ffmpeg", "-v", "error", "-i", f, "-ac", "1", "-ar", str(SR), "-t", "6", "-f", "f32le", "-"], capture_output=True).stdout, np.float32).astype(np.float64)
        if len(a) < 2000: continue
        loud = np.abs(a) > 0.03 * np.abs(a).max()
        a = a[max(0, np.argmax(loud) - 200):]
        body = np.sort(np.abs(a[:SR]))[-SR // 5:]
        out[midi(n)] = a / (np.sqrt((body ** 2).mean()) + 1e-9) * 0.2
    assert out, inst
    # Some recordings are a little off. A note that is nearly a half step off is left out
    off = {m: cents(a, 440 * 2 ** ((m - 69) / 12)) for m, a in out.items()}
    out = {m: np.interp(np.arange(int(len(a) * 2 ** (off[m] / 1200))) * 2 ** (-off[m] / 1200), np.arange(len(a)), a) for m, a in out.items() if abs(off[m]) < 60}
    _kept[inst] = out
    return out
# how long a note rings after it ends, and how quickly it starts
RING = dict(harp=1.3, piano=.35, xylophone=.8, guitar=.3)
SOFT = dict(cello=.05, violin=.06, organ=.02, contrabass=.02, clarinet=.02, flute=.03)
def note(inst, m, secs, vel=1.0):
    all_ = samples(inst)
    k = min(all_, key=lambda q: abs(q - m))
    ring = next((v for q, v in RING.items() if inst.startswith(q)), .16)
    n = int((secs + ring) * SR)
    x = np.arange(n) * 2 ** ((m - k) / 12)
    src = all_[k]
    a = np.interp(x, np.arange(len(src)), src, right=0.0)
    e = np.ones(n)
    s = max(40, int(SOFT.get(inst, .004) * SR)); e[:s] *= np.linspace(0, 1, s)
    r = int(ring * SR); e[-r:] *= np.linspace(1, 0, r) ** 1.6
    return a * e * vel
rng = np.random.default_rng(7)
def env(n, d): return np.exp(-np.arange(n) / (d * SR))
def hit(kind):
    n = int(SR * .7); t = np.arange(n) / SR; w = rng.standard_normal(n)
    hp = lambda q: np.diff(q, prepend=0)
    if kind == "kick": return np.sin(2 * np.pi * (48 * t + 9 * (1 - np.exp(-t * 28)))) * env(n, .13) * .9
    if kind == "drum": return np.sin(2 * np.pi * (72 * t + 5 * (1 - np.exp(-t * 18)))) * env(n, .2) * .8 + w * env(n, .012) * .1
    if kind == "low": return (np.sin(2 * np.pi * (55 * t + 2 * (1 - np.exp(-t * 9)))) + .4 * np.sin(2 * np.pi * 88 * t)) * env(n, .42) * .7
    if kind == "snare": return hp(w) * env(n, .075) * .24 + np.sin(2 * np.pi * 190 * t) * env(n, .05) * .3
    if kind == "brush": return hp(w) * np.minimum(1, t / .03) * env(n, .09) * .15
    if kind == "hat": return hp(hp(w)) * env(n, .022) * .1
    if kind == "open": return hp(hp(w)) * env(n, .11) * .08
    if kind == "shake": return hp(hp(w)) * np.minimum(1, t / .02) * env(n, .03) * .09
    if kind == "wood": return np.sin(2 * np.pi * 820 * t) * env(n, .022) * .4 + np.sin(2 * np.pi * 1240 * t) * env(n, .012) * .2
    if kind == "tick": return np.sin(2 * np.pi * 1900 * t) * env(n, .01) * .25
    if kind == "bell": return sum(np.sin(2 * np.pi * f * t) * g for f, g in ((1568, 1), (3140, .5), (4710, .25))) * env(n, .22) * .12
    if kind == "crash": return hp(w) * env(n, .28) * .2
    raise KeyError(kind)
CH = {"": (0, 4, 7), "m": (0, 3, 7), "7": (0, 4, 7, 10), "m7": (0, 3, 7, 10), "maj7": (0, 4, 7, 11), "6": (0, 4, 7, 9), "m6": (0, 3, 7, 9), "dim": (0, 3, 6), "sus": (0, 5, 7), "9": (0, 4, 10, 14), "m9": (0, 3, 10, 14)}
def chord(name):
    m = re.match(r"([A-G][#b]?)(.*)", name)
    return midi(m[1].lower() + "0") % 12, CH[m[2]]
class Tune:
    def __init__(s, bpm, chords, beats=4, swing=0.0):
        """chords: one name for every bar; 'A|B' splits a bar in two."""
        s.b = 60 / bpm; s.per = beats; s.swing = swing
        s.bars = []
        for c in chords.split(): s.bars.append(c.split("|"))
        s.n = len(s.bars); s.len = int(s.n * beats * s.b * SR)
        s.dry = np.zeros((s.len + SR * 8, 2)); s.wet = np.zeros(s.len + SR * 8); s.sour = []
    def at(s, beat):
        bar = s.bars[int(beat // s.per) % s.n]
        return chord(bar[min(len(bar) - 1, int((beat % s.per) / s.per * len(bar)))])
    def put(s, a, beat, pan=0.0, room=.25):
        f = beat % 1
        if s.swing and abs(f - .5) < .01: beat += s.swing * .5
        i = int(beat * s.b * SR + rng.integers(0, 220)); i = max(0, i)
        if i >= s.len: return
        a = a[:len(s.dry) - i]
        s.dry[i:i + len(a), 0] += a * np.cos((pan + 1) * np.pi / 4); s.dry[i:i + len(a), 1] += a * np.sin((pan + 1) * np.pi / 4)
        s.wet[i:i + len(a)] += a * room
    def sing(s, inst, line, vol=.5, pan=0.0, start=0, room=.3, up=0, legato=.96, check=True):
        """line: 'd5 1 f5 .5 r 1 ...' and (...)x2 repeats. start counts bars."""
        while "(" in line: line = re.sub(r"\(([^()]*)\)x(\d+)", lambda m: " ".join([m[1]] * int(m[2])), line)
        t = start * s.per; q = line.split()
        for n, d in zip(q[::2], q[1::2]):
            d = float(d)
            if n != "r":
                v = 1.0 if t % s.per == 0 else .9 if t % 1 == 0 else .8
                for one in n.split("+"):
                    m = midi(one) + up
                    s.put(note(inst, m, d * s.b * legato, vol * v), t, pan, room)
                    if check and t % 2 == 0 and d >= 1:
                        root, kind = s.at(t)
                        if (m - root) % 12 not in [k % 12 for k in kind]: s.sour.append((inst, one, t // s.per + 1, t % s.per))
            t += d
        assert abs(t / s.per - round(t / s.per)) < 1e-6, (inst, "bars", t / s.per)
        assert t / s.per <= s.n + 1e-6, (inst, "too long", t / s.per)
        return s
    def comp(s, inst, rhythm, vol=.3, pan=0.0, low=52, room=.3, hold=.5, bars=None, roll=0.0):
        """Chords on the beats in `rhythm`, close to each other."""
        for b in (bars or range(s.n)):
            for r in rhythm:
                t = b * s.per + r; root, kind = s.at(t)
                for i, k in enumerate(kind):
                    m = low + (root + k - low) % 12
                    s.put(note(inst, m, hold * s.b, vol), t + i * roll, pan, room)
        return s
    def arp(s, inst, order, step=.5, vol=.3, pan=0.0, low=52, room=.35, bars=None, hold=1.0):
        """Notes of the chord one after another. order counts up through the chord, over the octave."""
        for b in (bars or range(s.n)):
            for i in range(int(s.per / step)):
                o = order[i % len(order)]
                if o is None: continue
                t = b * s.per + i * step; root, kind = s.at(t); kind = kind[:4]
                base = low + (root - low) % 12
                s.put(note(inst, base + kind[o % len(kind)] + 12 * (o // len(kind)), step * s.b * hold, vol * (1 if i % 2 == 0 else .82)), t, pan, room)
        return s
    def bass(s, inst, beats, vol=.55, low=28, fifth=(), room=.08, hold=.9, bars=None):
        for b in (bars or range(s.n)):
            for r in beats:
                t = b * s.per + r; root, kind = s.at(t)
                m = low + (root - low) % 12
                if r in fifth: m += kind[2] if m + kind[2] < low + 16 else kind[2] - 12
                s.put(note(inst, m, hold * s.b, vol), t, 0.0, room)
        return s
    def walk(s, inst, vol=.55, low=28, room=.08, bars=None):
        """A walking bass: root, third, fifth, and a step to the next root."""
        for b in (bars or range(s.n)):
            root, kind = s.at(b * s.per); nxt, _ = s.at((b + 1) * s.per)
            base = low + (root - low) % 12; goal = low + (nxt - low) % 12
            for i in range(s.per):
                m = [base, base + kind[1], base + kind[2], goal + (1 if goal < base + kind[2] else -1)][min(i, 3) if s.per == 4 else i]
                s.put(note(inst, m, .92 * s.b, vol), b * s.per + i, 0.0, room)
        return s
    def beat(s, kind, where, vol=1.0, pan=0.0, room=.1, bars=None):
        kept = [hit(kind) for _ in range(3)]
        for b in (bars or range(s.n)):
            for r in where: s.put(kept[rng.integers(3)] * vol * (.9 + .2 * rng.random()), b * s.per + r, pan, room)
        return s
    def save(s, path, loop=True, loud=-17.0, q=4):
        n = int(SR * 1.9); k = rng.standard_normal((n, 2)) * np.exp(-np.arange(n) / (SR * .42))[:, None]
        k[:int(.012 * SR)] = 0; k = np.cumsum(k, 0) * .0 + k
        # a darker room: smooth the noise
        w = np.ones(14) / 14; k = np.stack([np.convolve(k[:, c], w, "same") for c in (0, 1)], 1); k /= np.sqrt((k ** 2).sum(0))
        L = len(s.wet) + n; F = np.fft.rfft(s.wet, L)
        out = np.zeros((L, 2)); out[:len(s.dry)] = s.dry
        for c in (0, 1): out[:, c] += np.fft.irfft(F * np.fft.rfft(k[:, c], L), L) * .9
        if loop:
            # what still rings at the end belongs to the beginning
            a = out[:s.len].copy(); tail = out[s.len:]
            for i in range(0, len(tail), s.len): p = tail[i:i + s.len]; a[:len(p)] += p
        else:
            a = out[:s.len + int(SR * 2.2)]; a[-SR:] *= np.linspace(1, 0, SR)[:, None]
        a = a - a.mean(0)
        rms = np.sqrt((a ** 2).mean()); a *= 10 ** (loud / 20) / rms
        a = np.tanh(a * 1.15) / 1.15; a *= min(1, .93 / np.abs(a).max())
        tmp = path + ".wav"
        with wave.open(tmp, "wb") as f:
            f.setnchannels(2); f.setsampwidth(2); f.setframerate(SR); f.writeframes((a * 32000).astype("<i2").tobytes())
        subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", tmp, "-c:a", "libvorbis", "-q:a", str(q), path], check=True); os.remove(tmp)
        print(f"{os.path.basename(path):22} {len(a) / SR:5.1f} s  {os.path.getsize(path) // 1024:5} KB  sour {len(s.sour)} {s.sour[:6]}")
