"""The symbol of the whole app, cut from paper: a fire truck comes out of Siren City at night, with Liam and Ezra behind the window,
and its two friends, the police car and the ambulance, come along.
Usage: python3 tools/app_icon.py   writes art/icon*.png for the phone and the computer, and docs/fam-logo.png"""
import sys, math
from pathlib import Path
sys.path.insert(0, str(Path(__file__).parent))
from paper import *
from PIL import ImageDraw, ImageFilter, ImageChops
ROOT = Path(__file__).resolve().parents[1]; N = 1024; P = 256; W = N + P * 2     # phones trim the outside, so the picture goes on for 256 all around
INK, CREAM, RED, BLUE, ORANGE, YELLOW, GREEN, PLUM, TEAL = "2a2622", "fbf3e0", "c4472d", "2f5d8a", "e07a2f", "e9b23b", "4e7f4b", "7a3e5d", "2a7f7a"
DEEP = (7, 11, 9, .42); SOFT = (4, 6, 5, .34)
at = lambda pts: [(x + P, y + P) for x, y in pts]
def cut(s, pts, c, step=60, wob=2.0, sh=DEEP): s.cut(at(pts), c, step=step, wob=wob, shadow=sh)
def disc(s, x, y, r, c, sh=None, ry=None): cut(s, oval(x, y, r, ry, n=60), c, min(34, max(7, r * .42)), min(1.8, r * .04), sh)

def back():
    s = Sheet(W, W, 71, bg="34508c", bgbrush=.55); cx, cy = 512, 640
    for i in range(16): a = math.tau * i / 16 + .1; cut(s, [(cx, cy), (cx + math.cos(a - .09) * 1500, cy + math.sin(a - .09) * 1500), (cx + math.cos(a + .09) * 1500, cy + math.sin(a + .09) * 1500)], "40609f", 90, 2.4, None)
    disc(s, 806, 196, 104, "f8e6b0", SOFT); [disc(s, 806 + x, 196 + y, r, "e8cf8c") for x, y, r in ((-36, -24, 21), (32, 20, 27), (-16, 48, 13))]
    # Houses, further away and nearer
    for x, y, w, c, roof in ((-250, 420, 190, PLUM, 0), (-50, 350, 170, TEAL, 0), (120, 270, 170, "35477a", 0), (720, 330, 180, "35477a", 0), (905, 390, 180, ORANGE, 0), (1090, 440, 200, PLUM, 0)):
        cut(s, box(x, y, w, 700), c, 80, 2.6)
        for i in range(2):
            for j in range(6): cut(s, box(x + 28 + i * (w - 98), y + 38 + j * 82, 44, 46), "f8dc8e" if (i + j + x // 10) % 4 else "2a3358", 40, 1.2, None)
    for x, y, w, c, r in ((30, 480, 190, GREEN, RED), (815, 500, 190, YELLOW, BLUE)):
        cut(s, box(x, y, w, 600), c, 80, 2.6); cut(s, [(x - 26, y + 8), (x + w / 2, y - 100), (x + w + 26, y + 8)], r, 70, 2.4)
        for i in range(2): cut(s, box(x + 30 + i * 80, y + 50, 48, 52), "fdf0c4", 40, 1.2, None)
    # The road comes right at us
    cut(s, [(-320, 800), (1340, 800), (1340, 1340), (-320, 1340)], "5d8a50", 90, 3, (0, -7, 11, .3)); cut(s, [(120, 790), (904, 790), (1300, 1340), (-276, 1340)], "4b4d5c", 90, 3, SOFT)
    for q in (-1, 1): cut(s, [(512 + q * 430, 870), (512 + q * 452, 870), (512 + q * 700, 1330), (512 + q * 650, 1330)], CREAM, 80, 2, None)
    return s

def beams(s, x, y):
    for q in (-1, 1):
        for a, l in ((-.52, 250), (-.04, 300), (.42, 235)):
            d = (math.cos(a) * q, math.sin(a)); n = (-d[1], d[0]); p = lambda t, w: (x + q * 120 + d[0] * t + n[0] * w, y + d[1] * t + n[1] * w); cut(s, [p(60, -11), p(l, -27), p(l, 27), p(60, 11)], "ffd25e", 60, 1.6, SOFT)

def truck():
    a = Sheet(W, W, 72); R = lambda s, x, y, w, h, r, c, sh=DEEP: cut(s, rbox(x, y, w, h, r), c, 70, 2.4, sh)
    beams(a, 512, 226)
    for x in (206, 690): R(a, x, 800, 128, 170, 34, INK)                    # wheels
    # The light on the roof
    R(a, 332, 252, 360, 46, 14, "3b3a48")
    for x, c, hi in ((352, "e23b2e", "ff9c86"), (532, "2f7fd0", "9cd0f5")): cut(a, curve([(x, 256), (x + 4, 196), (x + 34, 160), (x + 70, 154), (x + 106, 160), (x + 136, 196), (x + 140, 256)], 8), c, 26, 1.4, DEEP); cut(a, curve([(x + 24, 240), (x + 26, 204), (x + 46, 180), (x + 54, 186), (x + 42, 210), (x + 40, 240)], 6), hi, 16, .8, None)
    cut(a, curve([(212, 852), (206, 380), (226, 310), (290, 288), (734, 288), (798, 310), (818, 380), (812, 852)], 8), RED, 70, 2.6, (9, 14, 12, .5))
    R(a, 250, 352, 524, 262, 44, CREAM, SOFT)
    glass = Sheet(W, W, 73); R(glass, 270, 372, 484, 222, 32, "bfe3ec", None); g = glass.img(); hole = g.getchannel("A")
    # Liam and Ezra look out
    crew = Image.new("RGBA", (W, W))
    for f, h, x, y in (("av_1", 400, 392, 398), ("av_2", 372, 630, 392)):
        i = Image.open(ROOT / f"art/{f}.png").convert("RGBA")
        if f == "av_1": i = i.crop((62, 0, 240, i.height))
        i = i.resize((round(i.width * h / i.height), h), Image.LANCZOS); crew.alpha_composite(i, (x - i.width // 2 + P, y + P))
    crew.putalpha(ImageChops.multiply(crew.getchannel("A"), hole)); top = Sheet(W, W, 74)
    cut(top, [(300, 384), (372, 384), (318, 584), (284, 584)], "ffffff", 70, 1.4, None)
    shine = top.img(); shine.putalpha(shine.getchannel("A").point(lambda v: v * 70 // 255)); b = Sheet(W, W, 75)
    # The front is a friendly face: lamps for eyes and a grille that smiles
    cut(b, box(214, 640, 596, 34), CREAM, 70, 1.8, None)
    for q in (-1, 1): disc(b, 512 + q * 206, 752, 74, "3b3a48", SOFT); disc(b, 512 + q * 206, 752, 60, "fff0b8"); disc(b, 512 + q * 206 - 16, 734, 18, "ffffff")
    cut(b, curve([(398, 712), (512, 722), (626, 712), (616, 780), (572, 816), (512, 826), (452, 816), (408, 780)], 8), INK, 30, 1.4, SOFT)
    for x, y0, y1 in ((444, 734, 796), (478, 738, 808), (512, 740, 812), (546, 738, 808), (580, 734, 796)): b.crayon(at([(x, y0), (x, y1)]), 9, "c9c4b8", 1, 0)
    R(b, 176, 850, 672, 74, 26, "d9d3c4"); [disc(b, x, 887, 20, ORANGE, SOFT) for x in (222, 802)]; cut(b, star(512, 887, 28), RED, 30, .8, None)
    return [a.img(), g, crew, shine, b.img()]
def friend(x, body, trim, top, kind):
    """A smaller car with the same kind of face, driving next to the truck."""
    a = Sheet(W, W, 76 + int(x)); R = lambda x0, y, w, h, r, c, sh=DEEP: cut(a, rbox(x + x0, y, w, h, r), c, 50, 2.0, sh)
    for q in (-118, 42): R(q, 812, 76, 104, 24, INK)
    if kind == "police":
        cut(a, curve([(x - 126, 640), (x - 96, 506), (x - 62, 482), (x + 62, 482), (x + 96, 506), (x + 126, 640)], 8), top, 50, 2)
        cut(a, curve([(x - 98, 630), (x - 76, 526), (x - 52, 510), (x + 52, 510), (x + 76, 526), (x + 98, 630)], 8), "bfe3ec", 50, 1.6, None)
        cut(a, [(x - 66, 522), (x - 34, 522), (x - 60, 622), (x - 88, 622)], "e6f5f8", 50, 1, None); y = 482
    else:
        R(-142, 424, 284, 260, 34, top); R(-112, 528, 224, 104, 22, "bfe3ec", None); cut(a, [(x - 84, 534), (x - 50, 534), (x - 76, 626), (x - 104, 626)], "e6f5f8", 50, 1, None)
        cut(a, [(x + 66 + u, 477 + v) for u, v in ((-15, -44), (15, -44), (15, -15), (44, -15), (44, 15), (15, 15), (15, 44), (-15, 44), (-15, 15), (-44, 15), (-44, -15), (-15, -15))], RED, 60, .8, None); y = 424
    for q, c, hi in ((-1, "e23b2e", "ff9c86"), (1, "2f7fd0", "9cd0f5")): cut(a, curve([(x + q * 34 - 31, y + 4), (x + q * 34 - 27, y - 30), (x + q * 34, y - 44), (x + q * 34 + 27, y - 30), (x + q * 34 + 31, y + 4)], 8), c, 18, 1, SOFT); disc(a, x + q * 34 - 10, y - 24, 7, hi)
    R(-150, 626, 300, 226, 46, body); R(-144, 656, 288, 24, 8, trim, None)
    for q in (-1, 1): disc(a, x + q * 94, 738, 44, "3b3a48", SOFT); disc(a, x + q * 94, 738, 34, "fff0b8"); disc(a, x + q * 94 - 9, 728, 10, "ffffff")
    cut(a, curve([(x - 42, 728), (x, 734), (x + 42, 728), (x + 34, 766), (x, 780), (x - 34, 766)], 8), INK, 18, 1, None)
    R(-158, 808, 316, 46, 18, "d9d3c4")
    return a.img()
def crew_of_three():
    im = Image.new("RGBA", (W, W))
    for q in (friend(182, BLUE, CREAM, CREAM, "police"), friend(842, CREAM, RED, CREAM, "ambulance")): im.alpha_composite(q)
    t = Image.new("RGBA", (W, W)); [t.alpha_composite(q) for q in truck()]; k = .88
    t = t.resize((round(W * k),) * 2, Image.LANCZOS); im.alpha_composite(t, ((W - t.width) // 2, P + 950 - round((950 + P) * k)))
    return im
def star(x, y, r): return [(x + math.cos(-math.pi / 2 + i * math.pi / 5) * r * (1 if i % 2 == 0 else .48), y + math.sin(-math.pi / 2 + i * math.pi / 5) * r * (1 if i % 2 == 0 else .48)) for i in range(10)]

if __name__ == "__main__":
    bg = back().img().convert("RGBA"); fg = crew_of_three()
    full = bg.copy(); full.alpha_composite(fg); full = full.crop((P, P, P + N, P + N)); m = Image.new("L", (N * 2, N * 2), 0); ImageDraw.Draw(m).rounded_rectangle((0, 0, N * 2 - 1, N * 2 - 1), 440, fill=255); full.putalpha(m.resize((N, N), Image.LANCZOS))
    full.save(ROOT / "docs/fam-logo.png"); full.resize((512, 512), Image.LANCZOS).save(ROOT / "art/icon.png")
    # The middle two thirds show for sure, and the corners can be round: the truck gets a little smaller there
    k = .9; s = fg.resize((round(W * k),) * 2, Image.LANCZOS); f = Image.new("RGBA", (W, W)); f.alpha_composite(s, ((W - s.width) // 2, (W - s.height) // 2 - 6))
    f.resize((432, 432), Image.LANCZOS).save(ROOT / "art/icon_fg.png"); bg.convert("RGB").resize((432, 432), Image.LANCZOS).save(ROOT / "art/icon_bg.png")
    # One color: the light parts are open
    a = f.getchannel("A").point(lambda v: 255 if v > 200 else 0); l = f.convert("L").point(lambda v: 0 if v > 175 else 255).filter(ImageFilter.MedianFilter(9)); w = Image.new("RGBA", (W, W), (255, 255, 255, 0)); w.putalpha(ImageChops.multiply(a, l).filter(ImageFilter.GaussianBlur(1.5))); w.resize((432, 432), Image.LANCZOS).save(ROOT / "art/icon_mono.png")
