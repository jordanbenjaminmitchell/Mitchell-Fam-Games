"""The tune for the end of a run in Pocket Science: a slow blues on a bar piano. python3 tools/pocket_over.py out.ogg"""
import sys
from band import Tune
t = Tune(74, "Am7 Dm7 Am7 Am7 Dm7 Dm7 Am7 Am7 E7 Dm7 Am7 E7", swing=.34)
t.walk("contrabass", .5).comp("piano", [1, 2.5], .2, -.25, 52, hold=.6)
t.sing("saxophone", "e4 1.5 g4 .5 a4 2 c5 1 a4 .5 g4 .5 f4 2 e4 1 d4 .5 c4 .5 a3 2 r 4 f4 1.5 a4 .5 c5 2 d5 1 c5 .5 a4 .5 f4 2 e4 1 g4 .5 e4 .5 c4 2 r 4 g#4 1 b4 1 d5 1 b4 1 a4 1 f4 1 d4 2 c4 1 e4 .5 c4 .5 a3 2 b3 2 e4 2", .42, .2)
t.beat("brush", [1, 3], 1).beat("hat", [0, 1, 1.5, 2, 3, 3.5], .6, .3).beat("kick", [0], .4)
t.save(sys.argv[1], loud=-20)
