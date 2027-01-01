"""The sounds of Rolly Boy, made from nothing but math: a marble on wood, rails, stone, metal and glass. Usage: python3 tools/rolly_sounds.py"""
import numpy as np, wave
from pathlib import Path
R = 44100
out = Path(__file__).resolve().parents[1] / "sfx"
rng = np.random.default_rng(8)
def T(s): return np.arange(int(R * s)) / R
def ping(s, parts, drop=0.0):
    """A struck thing: [how high, how loud, how fast it fades]"""
    t = T(s); return sum(a * np.sin(2 * np.pi * f * (t - drop * t * t)) * np.exp(-t * d) for f, a, d in parts)
def hiss(s, lo, hi, fade):
    n = np.fft.rfft(rng.normal(size=int(R * s))); f = np.fft.rfftfreq(int(R * s), 1 / R)
    n[(f < lo) | (f > hi)] = 0; x = np.fft.irfft(n, int(R * s)); return x / np.abs(x).max() * np.exp(-T(s) * fade)
def add(*xs):
    n = max(len(x) for x in xs); y = np.zeros(n)
    for x in xs: y[:len(x)] += x
    return y
def late(x, s): return np.concatenate([np.zeros(int(R * s)), x])
def save(name, x, top=0.8):
    x = x / np.abs(x).max() * top
    k = int(R * .004); x[-k:] *= np.linspace(1, 0, k)
    with wave.open(str(out / f"rb_{name}.wav"), "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(R); w.writeframes((x * 32767).astype("<i2").tobytes())
save("wood", add(ping(.28, [(310, 1, 26), (742, .5, 38), (1290, .25, 60)]), .25 * hiss(.05, 800, 5000, 90)))
save("rail", add(ping(.5, [(880, .8, 12), (2210, .5, 15), (3470, .3, 20), (260, .7, 30)]), .2 * hiss(.04, 2000, 9000, 110)))
save("stone", add(ping(.22, [(205, 1, 30), (512, .5, 45)]), .6 * hiss(.1, 400, 3500, 60)))
save("thump", add(ping(.34, [(112, 1, 15), (170, .5, 22)], .8), .2 * hiss(.06, 150, 900, 60)))
save("metal", add(ping(.7, [(430, .7, 7), (1012, .6, 8), (1733, .45, 9), (2650, .2, 12)]), .2 * hiss(.18, 2500, 9000, 25)))
save("glass", add(ping(.45, [(2350, 1, 16), (3920, .6, 20), (6100, .3, 30)]), .15 * hiss(.02, 4000, 12000, 200)))
# Two notes that belong together: plunk is the first hole, plink the second
save("plunk", ping(.32, [(392, 1, 13), (784, .4, 18), (1176, .15, 26)], .35))
save("plink", ping(.5, [(784, 1, 9), (1568, .45, 13), (2352, .2, 20)]))
tap = add(ping(.16, [(523, 1, 28), (1046, .3, 40)]), .2 * hiss(.02, 1000, 5000, 150))
save("warn", add(tap, late(tap * 1.1, .17)), .55)
t = T(.42); f = 300 * np.exp(-t * 5.5) + 85
save("boop", np.sin(2 * np.pi * np.cumsum(f) / R) * np.exp(-t * 6) + .3 * np.sin(4 * np.pi * np.cumsum(f) / R) * np.exp(-t * 9))
save("smash", add(ping(.6, [(82, 1, 8), (131, .6, 11)], .6), 1.1 * hiss(.5, 200, 6000, 13), late(.35 * hiss(.25, 1500, 8000, 18), .07), late(.3 * hiss(.2, 800, 6000, 20), .16)), .9)
save("ring", ping(1.1, [(660, 1, 4.2), (1322, .5, 5), (1988, .35, 6.5), (2760, .2, 9), (3995, .1, 14)]))
t = T(.3); z = np.sign(np.sin(2 * np.pi * (1500 * t - 1900 * t * t))) * (rng.random(len(t)) > .25)
save("spark", add(z * np.exp(-t * 17) * .6, .7 * hiss(.16, 2500, 11000, 32)), .5)
save("ice", add(ping(.7, [(1975, .8, 8), (2637, .7, 9), (3951, .5, 11), (5274, .3, 14)]), late(ping(.5, [(3136, .5, 11), (4699, .3, 15)]), .06), .2 * hiss(.3, 5000, 13000, 14)), .6)
t = T(.3); f = 210 + 520 * (1 - np.exp(-t * 11))
save("bonk", add(np.sin(2 * np.pi * np.cumsum(f) / R) * np.exp(-t * 11), ping(.1, [(900, .6, 45), (1380, .4, 60)]), .35 * hiss(.03, 600, 5000, 120)))
# The roll goes round and round, so its end has to meet its start
n = R; f = np.fft.rfftfreq(n, 1 / R); s = np.fft.rfft(rng.normal(size=n))
s *= np.exp(-((np.log(np.maximum(f, 1) / 240)) ** 2) / .5) + .12 * np.exp(-((np.log(np.maximum(f, 1) / 1700)) ** 2) / .2)
x = np.fft.irfft(s, n); x *= 1 + .35 * np.sin(2 * np.pi * 7 * np.arange(n) / R); x = x / np.abs(x).max() * .7
with wave.open(str(out / "rb_roll.wav"), "wb") as w: w.setnchannels(1); w.setsampwidth(2); w.setframerate(R); w.writeframes((x * 32767).astype("<i2").tobytes())
print("16 sounds")
