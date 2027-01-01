"""The music of Alchemist Apprentice, for the band in band.py. One little theme (D F A, G F E) comes back in every tune.
python3 tools/alchemy_score.py out_folder [name]"""
import sys
from band import Tune
out = sys.argv[1]; only = sys.argv[2:] 
SONGS = {}
def song(f): SONGS[f.__name__] = f; return f

@song
def title():
    # A waltz under the moon
    t = Tune(108, "Dm Dm Gm Dm Bb F Gm A7 Dm Dm Gm Dm Bb C F A7 F C Dm Am Bb F Gm A7 Dm Gm C7 F Bb Gm A7 Dm", 3)
    t.arp("harp", [0, 1, 2, 3, 2, 1], .5, .30, -.35, 50).bass("contrabass", [0], .5, hold=2.2)
    t.sing("clarinet", "d5 1 f5 1 a5 1 g5 .5 f5 .5 e5 2 d5 1 bb4 1 g4 1 a4 3 d5 1 f5 1 bb5 1 a5 2 f5 1 g5 1 f5 .5 g5 .5 bb5 1 a5 3 "
      "d5 1 f5 1 a5 1 g5 .5 f5 .5 e5 2 d5 1 bb4 1 g4 1 a4 3 d5 1 f5 1 bb5 1 g5 2 e5 1 f5 3 e5 1 c#5 1 a4 1", .5, .2)
    t.sing("flute", "a5 2 c6 1 g5 2 e5 1 f5 2 a5 1 e5 3 d5 2 f5 1 c5 2 f5 1 bb5 1 a5 1 g5 1 e5 3 f5 1 a5 1 d6 1 bb5 2 g5 1 e5 1 g5 1 bb5 1 a5 3 d6 1 bb5 1 f5 1 g5 1 a5 1 bb5 1 a5 1 g5 1 c#5 1 d5 3", .42, .3, 16)
    t.sing("cello", "f3 3 c3 3 d3 3 a2 3 bb2 3 f3 3 g3 3 a3 3 d3 3 g3 3 c3 3 f3 3 bb2 3 g2 3 a2 3 d3 3", .33, -.1, 16)
    t.beat("bell", [0], .5, .5, .5, range(0, 32, 4)).beat("shake", [1, 2], .7, -.4, bars=range(16, 32))
    return t

@song
def night():
    # Two candles and a cauldron
    t = Tune(92, "Gm Gm Cm D7 Gm Eb Cm D7 Gm Gm Cm D7 Eb F Gm Gm Bb F Cm Gm Bb F D7 D7 Gm Eb Cm D7 Gm Cm|D7 Gm Gm", swing=.3)
    t.bass("bassoon", [0, 1, 2, 3], .42, 38, fifth=(1, 3), hold=.4).arp("harp", [0, None, 2, 1, None, 3, 2, None], .5, .26, -.4, 55)
    t.comp("guitar-nylon", [1, 3], .2, .4, 52, hold=.4)
    t.sing("xylophone", "r 1 g5 .5 bb5 .5 d6 1 bb5 1 r 1 a5 .5 bb5 .5 g5 1 r 1 r 1 c6 .5 bb5 .5 g5 1 eb5 1 f#5 1 a5 1 d5 2 "
      "r 1 g5 .5 bb5 .5 d6 1 bb5 1 r 1 bb5 .5 c6 .5 g5 1 r 1 eb5 1 g5 .5 f5 .5 eb5 1 c5 1 d5 2 f#5 1 a5 1 "
      "r 1 g5 .5 bb5 .5 d6 1 bb5 1 r 1 a5 .5 bb5 .5 g5 1 r 1 r 1 c6 .5 bb5 .5 g5 1 eb5 1 f#5 1 a5 1 d5 2 g5 1 bb5 .5 g5 .5 eb5 1 bb5 1 a5 1 f5 1 c5 1 a5 1 g5 2 d5 1 bb4 1 g4 2 r 2", .34, .25)
    t.sing("clarinet", "d5 1.5 c5 .5 bb4 1 d5 1 c5 1.5 bb4 .5 a4 2 g4 1 c5 1 eb5 1 c5 1 d5 3 r 1 f5 1.5 eb5 .5 d5 1 f5 1 a5 1 g5 .5 f5 .5 c5 2 d5 1 f#5 1 a5 1 c6 1 a5 2 f#5 2 "
      "g5 1.5 f5 .5 d5 1 bb4 1 eb5 1 g5 1 bb4 2 c5 1 eb5 1 g5 1 eb5 1 d5 3 r 1 d5 1 g5 1 bb5 1 a5 .5 g5 .5 eb5 1 c5 1 a4 1 f#4 1 g4 4 r 4", .42, -.15, 16)
    t.beat("wood", [0, 2.5], .6, .5).beat("shake", [1, 3], .9, -.5).beat("brush", [1, 3], .7, bars=range(16, 32)).beat("tick", [0, 1, 2, 3], .5, .1)
    return t

def march(t, drive, kit):
    if kit >= 1: t.beat("drum", [0, 2], .8).beat("shake", [.5, 1.5, 2.5, 3.5], .8, -.4).beat("wood", [1, 2.5, 3], .5, .4)
    if kit >= 2: t.beat("kick", [0, 2, 2.5], .7).beat("snare", [1, 3], .6, .1).beat("hat", [0, .5, 1, 1.5, 2, 2.5, 3, 3.5], .8, .3)
    if kit >= 3: t.beat("low", [0, 1.5, 3], .8).beat("crash", [0], .6, .2, bars=range(0, t.n, 8))
    return t

@song
def siege():
    # They come up the road, on small feet
    t = Tune(116, "Am Am F E7 Am Am F|G Am Am Am F E7 Dm Am E7 Am C G Dm Am F C E7 E7 Am Am F E7 Dm E7 Am Am")
    t.arp("cello", [0, 0, 2, 0, 1, 0, 2, 0], .5, .3, -.3, 45, hold=.55).bass("contrabass", [0, 2], .55, hold=.8)
    t.sing("bassoon", "(r 4)x8 a3 1 c4 1 e4 1 c4 1 d4 .5 c4 .5 b3 1 a3 2 f3 1 a3 1 c4 1 a3 1 g#3 1 b3 1 e3 2 d4 1 f4 1 a3 1 d4 1 c4 1 b3 .5 c4 .5 a3 2 b3 1 g#3 1 e3 1 b3 1 a3 2 r 2", .4, -.1)
    t.sing("xylophone", "a5 .5 r .5 c6 .5 r .5 e6 1 c6 1 d6 .5 c6 .5 b5 .5 c6 .5 a5 1 r 1 f5 .5 r .5 a5 .5 r .5 c6 1 a5 1 g#5 1 b5 1 e5 2 a5 .5 r .5 c6 .5 r .5 e6 1 c6 1 d6 .5 c6 .5 b5 .5 c6 .5 a5 1 e5 1 f5 1 a5 1 g5 1 b5 1 a5 2 r 2", .36, .3)
    t.sing("flute", "g5 1.5 e5 .5 c5 1 g5 1 b5 1.5 a5 .5 g5 1 d5 1 f5 1 a5 1 d5 1 f5 1 e5 2 c5 1 a4 1 a5 1.5 g5 .5 f5 1 c5 1 e5 1 g5 1 c6 1 g5 1 b5 2 g#5 1 e5 1 b5 1 a5 1 g#5 2 "
      "a5 1 c6 1 e6 1 c6 1 d6 .5 c6 .5 b5 1 a5 2 f5 1 a5 1 c6 1 a5 1 g#5 1 b5 1 e5 2 f5 1 a5 1 d6 1 f5 1 e5 1 g#5 1 b5 1 d6 1 c6 2 a5 2 a5 2 r 2", .42, .15, 16)
    return march(t, 1, 1)

@song
def storm():
    # Deeper into the run: quicker, with brass
    t = Tune(126, "Em Em C D Em Em Am B7 Em Em C D Am B7 Em Em G D Am Em C G B7 B7 Em G C D Am B7 Em Em")
    t.arp("cello", [0, 0, 2, 0, 1, 0, 2, 1], .5, .32, -.3, 40, hold=.5).bass("contrabass", [0, 1, 2, 3], .5, 28, hold=.6)
    t.comp("guitar-acoustic", [.5, 1.5, 2.5, 3.5], .17, .45, 52, hold=.3)
    t.sing("french-horn", "e4 1.5 g4 .5 b4 1 g4 1 a4 .5 g4 .5 f#4 1 e4 2 e4 1 g4 1 c5 1 g4 1 f#4 2 a4 1 d4 1 e4 1.5 g4 .5 b4 1 e5 1 d5 .5 c5 .5 b4 1 g4 2 a4 1 c5 1 e5 1 c5 1 b4 2 d#4 2 "
      "e4 1.5 g4 .5 b4 1 g4 1 a4 .5 g4 .5 f#4 1 e4 2 e4 1 g4 1 c5 1 g4 1 f#4 2 a4 1 d5 1 c5 1 b4 1 a4 1 c5 1 b4 1 a4 1 f#4 1 d#4 1 e4 4 r 4", .46, -.1)
    t.sing("trumpet", "b4 1.5 d5 .5 g5 1 d5 1 a5 1.5 g5 .5 f#5 1 d5 1 e5 1 c5 1 a4 1 e5 1 g5 2 e5 2 g5 1.5 f#5 .5 e5 1 c5 1 d5 1 b4 1 g4 1 d5 1 f#5 2 d#5 2 b4 1 d#5 1 f#5 1 a5 1 "
      "g5 1.5 f#5 .5 e5 1 b4 1 d5 1 g5 1 b5 1 g5 1 e5 1 g5 1 c5 1 e5 1 d5 1 f#5 1 a5 1 f#5 1 e5 1 c5 1 a4 1 c5 1 b4 1 d#5 1 f#5 1 b4 1 e5 4 r 4", .34, .2, 16)
    t.sing("xylophone", "(b5 .5 e6 .5 g5 .5 e6 .5)x4 (r 4)x6 (b5 .5 e6 .5 g5 .5 e6 .5)x4 (r 4)x4", .22, .5)
    return march(t, 2, 2)

@song
def eclipse():
    # The last nights
    t = Tune(134, "Cm Cm Ab G7 Cm Cm Fm G7 Ab Bb Cm Cm Fm G7 Cm G7 Eb Bb Fm Cm Ab Eb G7 G7 Cm Ab Fm G7 Ab Bb Cm Cm")
    t.arp("cello", [0, 2, 1, 2, 0, 2, 1, 2], .5, .34, -.35, 36, hold=.5).arp("violin", [0, 1, 2, 1], .5, .16, .4, 60, hold=.5)
    t.bass("contrabass", [0, .5, 1.5, 2, 3], .5, 28, hold=.45).bass("tuba", [0], .3, 28, hold=1.6)
    t.sing("trombone", "c3 1.5 eb3 .5 g3 1 eb3 1 f3 .5 eb3 .5 d3 1 c3 2 ab2 1 c3 1 eb3 1 c3 1 b2 2 g2 2 c3 1.5 eb3 .5 g3 1 c4 1 bb3 .5 ab3 .5 g3 1 eb3 2 f3 1 ab3 1 c4 1 ab3 1 g3 2 b2 2 "
      "ab3 2 eb3 1 c3 1 bb3 2 f3 1 d3 1 c3 1.5 eb3 .5 g3 1 eb3 1 f3 .5 eb3 .5 d3 1 c3 2 f3 1 ab3 1 c4 1 ab3 1 g3 1 f3 1 d3 1 b2 1 c3 4 g3 2 b2 2", .44, -.15)
    t.sing("trumpet", "g5 1.5 f5 .5 eb5 1 bb4 1 d5 1 f5 1 bb5 1 f5 1 ab5 1 g5 1 f5 1 c5 1 eb5 2 c5 2 c5 1 eb5 1 ab5 1 eb5 1 g5 1 bb5 1 g5 1 eb5 1 d5 2 f5 2 g5 1 b4 1 d5 1 f5 1 "
      "eb5 1.5 d5 .5 c5 1 g5 1 ab5 1 eb5 1 c5 1 eb5 1 f5 1 ab5 1 c6 1 ab5 1 g5 1 d5 1 b4 1 g5 1 ab5 2 c6 1 ab5 1 bb5 2 f5 1 bb5 1 c6 4 r 4", .4, .2, 16)
    return march(t, 3, 3)

@song
def rival():
    # An organ with bad manners
    t = Tune(138, "Dm Dm Gm A7 Dm Bb Gm A7 Dm C Bb A7 Gm Dm A7 Dm Bb F Gm Dm Bb F A7 A7 Dm C Bb A7 Gm A7 Dm Dm")
    t.arp("organ", [0, 2, 1, 2], .5, .17, .3, 50, hold=.6).bass("organ", [0], .3, 26, hold=3.4).bass("contrabass", [0, 1.5, 2, 3], .55, 28, hold=.5)
    t.sing("bassoon", "d4 .5 r .5 f4 .5 r .5 a4 1 g#4 .5 a4 .5 f4 1 d4 1 a3 2 bb3 1 d4 1 g4 1 f4 .5 d4 .5 c#4 1 e4 1 a3 2 d4 .5 r .5 f4 .5 r .5 a4 1 g#4 .5 a4 .5 bb4 1 f4 1 d4 2 g4 1 bb4 1 a4 .5 g4 .5 f4 .5 d4 .5 e4 1 c#4 1 a3 2 "
      "d4 1 f4 1 a4 1 f4 1 e4 1 g4 1 c5 1 g4 1 f4 1 d4 1 bb3 1 f4 1 e4 1 c#4 1 a3 1 e4 1 d4 1 bb3 1 g3 1 d4 1 f4 1 a3 1 d4 1 f4 1 e4 1 g4 1 c#4 1 a3 1 d4 2 r 2", .46, -.2)
    t.sing("clarinet", "d5 1 f5 1 bb5 1 f5 1 a5 1 c6 1 f5 1 c5 1 d5 1 g5 1 bb5 1 g5 1 f5 .5 g5 .5 a5 1 f5 1 d5 1 bb5 1 a5 .5 bb5 .5 f5 1 d5 1 c5 1 f5 1 a5 2 g5 1 e5 1 c#5 1 e5 1 a5 1 g5 1 e5 1 c#5 1 "
      "d5 .5 r .5 f5 .5 r .5 a5 1 f5 1 g5 1 e5 1 c5 1 e5 1 f5 1 d5 1 bb4 1 d5 1 e5 1 c#5 1 a4 1 c#5 1 d5 1 g5 1 bb5 1 g5 1 a5 1 g5 1 e5 1 c#5 1 d5 2 a4 1 f4 1 d4 2 r 2", .4, .2, 16)
    return march(t, 2, 2)

@song
def dawn():
    # The sun is up and the tower stands
    t = Tune(84, "D G D A Bm G A D D G D A Bm G A D", swing=0)
    t.arp("harp", [0, 1, 2, 3, 4, 3, 2, 1], .5, .32, -.3, 50).bass("cello", [0], .34, 36, hold=3.7)
    t.sing("flute", "a5 1.5 f#5 .5 d5 2 b5 1 a5 .5 g5 .5 d5 2 f#5 1 a5 1 d6 1 a5 1 c#6 2 a5 1 e5 1 d6 1.5 c#6 .5 b5 1 f#5 1 g5 1 b5 1 d6 1 b5 1 a5 1 g5 1 e5 1 c#5 1 d5 4", .42, .15)
    t.sing("french-horn", "f#4 2 d4 2 g4 2 b4 2 a4 2 f#4 2 e4 4 f#4 2 d4 2 g4 2 b4 2 a4 2 c#4 2 d4 4", .34, -.15, 8)
    t.sing("clarinet", "a5 1.5 f#5 .5 d5 2 b4 1 d5 .5 g5 .5 b5 2 a5 1 f#5 1 d5 1 f#5 1 e5 3 c#5 1 d5 1.5 c#5 .5 b4 1 f#5 1 g5 1 d5 1 b4 1 d5 1 c#5 1 e5 1 a4 1 e5 1 d5 4", .36, .2, 8)
    t.beat("bell", [0], .5, .4, .5, range(0, 16, 2))
    return t

@song
def lost():
    t = Tune(66, "Dm Gm A7 Dm Bb Gm A7 Dm")
    t.arp("harp", [0, 2, 3, 2], 1, .28, .3, 50).sing("cello", "d4 1.5 f4 .5 a3 2 g3 1 bb3 1 d4 2 c#4 1.5 a3 .5 e3 2 f3 2 d3 2 f3 1 bb3 1 d4 2 bb3 1 a3 1 g3 2 a3 2 c#4 2 d3 4", .5, -.1)
    return t

@song
def stone():
    # Thirty-two names
    t = Tune(76, "Am F C G Am F Dm E7 F G C Am Dm E7 Am Am")
    t.arp("harp", [0, 2, 4, 3, 5, 4, 3, 2], .5, .3, -.3, 45).bass("organ", [0], .15, 33, hold=3.9).bass("cello", [0], .25, 33, hold=3.8)
    t.sing("flute", "a5 2 c6 1 e5 1 f5 3 a5 1 g5 2 e5 1 c5 1 d5 3 r 1 a5 2 c6 1 e6 1 c6 2 a5 2 f5 1 a5 1 d6 2 b5 2 g#5 2 a5 1 c6 1 f5 2 g5 1 b5 1 d6 2 e6 2 c6 1 g5 1 a5 2 e5 2 f5 1 a5 1 d5 2 e5 2 g#5 2 a5 4 r 4", .38, .2)
    t.beat("bell", [0], .7, .5, .6)
    return t

@song
def ending():
    # Not an apprentice any more
    t = Tune(112, "C G Am F C G F|G C C G Am F C G F|G C F C G Am F C G G C G Am F C G F|G C")
    t.arp("guitar-acoustic", [0, 1, 2, 1, 3, 2, 1, 2], .5, .24, -.4, 48).bass("contrabass", [0, 2], .55, fifth=(2,), hold=1.2).comp("piano", [0, 1.5, 3], .17, .35, 55, hold=.8)
    t.sing("violin", "e5 1.5 d5 .5 c5 1 g5 1 b5 1.5 a5 .5 g5 2 a5 1 c6 1 e5 1 a5 1 f5 2 a5 2 g5 1.5 e5 .5 c5 1 e5 1 d5 1 g5 1 b4 2 a4 1 c5 1 d5 1 g5 1 c5 4 "
      "e5 1.5 d5 .5 c5 1 g5 1 b5 1.5 a5 .5 g5 2 a5 1 c6 1 e5 1 a5 1 f5 2 a5 2 g5 1.5 e5 .5 c6 1 g5 1 b5 1 d6 1 g5 2 a5 1 c6 1 b5 1 d6 1 c6 4", .34, .1)
    t.sing("trumpet", "a4 2 c5 1 f5 1 e5 2 c5 2 d5 2 b4 1 g4 1 e5 2 c5 2 a4 1 c5 1 f5 2 e5 1 g5 1 c5 2 d5 2 g5 2 b4 1 d5 1 g5 2 e5 1.5 d5 .5 c5 1 g5 1 b5 1.5 a5 .5 g5 2 a5 1 c6 1 e5 1 a5 1 f5 2 a5 2 g5 1.5 e5 .5 c5 1 g5 1 b5 1 g5 1 d5 2 a5 1 f5 1 b5 1 g5 1 c6 4", .36, .25, 16)
    t.sing("french-horn", "f4 4 e4 4 g4 4 a4 4 f4 4 e4 4 g4 4 g4 4 e4 4 d4 4 c4 4 f4 4 e4 4 g4 4 f4 2 g4 2 e4 4", .3, -.2, 16)
    t.beat("kick", [0, 2], .7).beat("snare", [1, 3], .5, .1).beat("shake", [.5, 1.5, 2.5, 3.5], 1, -.3).beat("bell", [0, 2], .5, .5, bars=range(16, 32)).beat("crash", [0], .5, bars=range(0, 32, 8))
    return t

if __name__ == "__main__":
    for n, f in SONGS.items():
        if not only or n in only: f().save(f"{out}/music_{n}.ogg", loud={"night": -20, "lost": -20, "dawn": -19, "stone": -20, "title": -18}.get(n, -17))
