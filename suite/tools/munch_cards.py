"""Every card of Munch Maze: its rule, its picture and its words, written to data/munch.json.
A card is either a stat that is always on, a new kind of present, a pal, or a rule: when this happens, you get that.
The words of a rule are made from the rule itself, so they always tell the truth."""
import json, pathlib
ROOT = pathlib.Path(__file__).parents[1]
S = {}          # id -> card
def card(id, name, rank, icon, text="", **k):
    assert id not in S, id
    S[id] = dict(name=name, rank=rank, icon=icon, text=text, **k)
def stat(id, name, rank, icon, text, pic, **s): card(id, name, rank, icon, text, stat=s, then=pic.split())

# ---- always on
stat("shoes1", "Quick Feet", 0, "feet", "You run a little faster.", "me shoe:+", speed=.08)
stat("shoes2", "Roller Skates", 1, "skate", "You run faster.", "me shoe:++", speed=.14)
stat("shoes3", "Jet Plane", 2, "jet", "You run a lot faster!", "me shoe:+++", speed=.22)
stat("slow1", "Cactus Patch", 0, "cactus", "All monsters are a little slower.", "m snail", foe=.08)
stat("slow2", "Mud Puddle", 1, "mudpit", "All monsters are slower.", "m snail snail", foe=.14)
stat("slow3", "Snail Spell", 2, "snail", "All monsters are a lot slower!", "m snail snail snail", foe=.22)
stat("long1", "Big Clock", 0, "clock", "Every power lasts longer.", "gift clock:+", long=.25)
stat("long2", "Yo-Yo", 1, "yoyo", "Every power lasts a lot longer.", "gift clock:++", long=.5)
stat("lstar", "Jar of Stars", 0, "jar", "Stars last longer.", "@star clock:+", long_star=.6)
stat("lsnow", "Igloo", 0, "igloo", "Ice lasts longer.", "@snow clock:+", long_snow=.6)
stat("lshoes", "Warm Boots", 0, "boot", "Fast shoes last longer.", "@shoes clock:+", long_shoes=.6)
stat("ljack", "Jack's Bone", 0, "bone", "Jack stays longer.", "@jack clock:+", long_jack=.8)
stat("ahead", "Long Spoon", 1, "spoon", "You eat cookies that are two steps ahead.", "me go:2 cookie", ahead=2)
stat("reach", "Big Teeth", 2, "teeth", "You eat all the cookies next to you!", "me around", reach=1)
stat("fewer", "Nap Time", 1, "asleep", "One monster stays in bed.", "m:-1 bed", fewer=1)
stat("gifts1", "One More Present", 0, "bag", "One more present in every maze.", "gift:+1", gifts=1)
stat("gifts2", "Present Pile", 1, "box", "Two more presents in every maze.", "gift:+2", gifts=2)
stat("mail1", "Mailbox", 0, "mailbox", "New presents come sooner.", "clock:- gift", mail=.25)
stat("mail2", "Delivery Van", 1, "van", "New presents come a lot sooner.", "clock:-- gift", mail=.45)
stat("rich1", "Coin Purse", 0, "coin", "All points count a little more.", "star:+", rich=.2)
stat("rich2", "Piggy Bank", 1, "pig", "All points count more.", "star:++", rich=.45)
stat("rich3", "Golden Crown", 2, "crown", "All points count double!", "star:x2", rich=1.0)
stat("silly1", "Silly Hat", 0, "hat", "Monsters get lost more often.", "m what", silly=.15)
stat("silly2", "Spinning Top", 1, "top", "Monsters get lost a lot.", "m what what", silly=.3)
stat("sleep", "Lullaby", 0, "musicbox", "Monsters wake up later.", "m bed clock:+", sleep=3.5)
stat("stay", "Cozy House", 0, "house", "A bonked monster stays home longer.", "dizzy home clock:+", stay=5)
stat("dice", "Lucky Dice", 1, "dice", "You get four cards to pick from.", "card:4", cards=1)
stat("luck", "Four-Leaf Luck", 1, "leaf", "You find more golden cards.", "gold:+", luck=1)
stat("broom1", "Broom", 0, "broom", "Some of the cookies are gone when you start.", "flag cookie:-", clean=.1)
stat("broom2", "Magic Mop", 1, "mop", "Lots of the cookies are gone when you start.", "flag cookie:--", clean=.2)
stat("key", "Tunnel Key", 0, "key", "Only you can use the tunnel.", "me tunnel", key=1)
stat("drum", "Big Drum", 0, "drum", "A bonk gives double points.", "dizzy star:x2", bonk=1)
stat("cherry", "Cherry on Top", 0, "cherry", "The cupcake gives a thousand points.", "cake star:1000", cake=1)
stat("hammer", "Big Hammer", 1, "hammer", "A king goes down twice as fast.", "king:-2", king=1)
stat("heart", "Strong Heart", 1, "heart", "You have one more heart.", "heart:+1", heart=1)
stat("robot", "Helper Robot", 2, "robot", "Everything you count, you count faster!", "cookie:10 go cookie:7", quick=.3)
# ---- new kinds of presents
def floor(id, name, rank, icon, text): card("new_" + id, name, rank, icon, text, floor=id, then=["gift", "go", "@" + id])
floor("zoom", "Rocket Ship", 0, "rocket", "Now there are rockets in the presents. Zoom!")
floor("bell", "School Bell", 1, "bell", "Now there are bells in the presents. All monsters go home!")
floor("jam", "Sticky Jam", 0, "jam", "Now there is jam in the presents. It makes monsters slow.")
floor("ghost", "Ghost Sheet", 0, "ghost", "Now there are ghosts in the presents. Nobody can see you!")
floor("coin", "Treasure Gem", 0, "gem", "Now there are gems in the presents. They make points double.")
floor("rainbow", "Rainbow", 1, "rainbow", "Now there are rainbows in the presents. You get three powers at once!")
# ---- pals
def pal(id, name, rank, icon, text, pic): card("pal_" + id, name, rank, icon, text, pal=id, then=pic.split())
pal("duck", "Hungry Duck", 0, "duck", "A duck comes along and eats cookies for you.", "duck cookie cookie")
pal("rabbit", "Speedy Rabbit", 2, "rabbit", "A fast rabbit comes along and eats cookies for you!", "rabbit cookie cookie cookie")
pal("turtle", "Guard Turtle", 1, "turtle", "A turtle follows you and bonks monsters.", "turtle dizzy")
pal("penguin", "Cool Penguin", 1, "penguin", "A penguin follows you and freezes monsters.", "penguin ice")
pal("monkey", "Helpful Monkey", 1, "monkey", "A monkey opens presents for you.", "monkey gift")

# ---- when this happens, you get that
HEARTS = {"heart"}
def when(w, n):
    return {"eat": f"Every {n} cookies,", "power": "With every present," if n == 1 else f"With every {nth(n)} present,", "bonk": "When you bonk a monster," if n == 1 else f"Every {n} bonks,",
        "cake": "When you eat the cupcake,", "tunnel": "When you use the tunnel,", "run": f"After {n} steps straight ahead,", "turn": f"Every {n} corners,", "tick": f"Every {n} seconds,",
        "near": "When a monster is close,", "start": "At the start of every maze,", "last": f"When only {n} cookies are left,", "saved": "When your bubble pops,", "caught": "After a monster catches you,", "win": "After every maze," if n == 1 else f"Every {n} mazes,",
        "star": "With every star,", "snow": "With every snowball,", "shoes": "With every pair of fast shoes,", "jack": "When Jack helps you,", "bubble": "With every bubble,", "poison": "With every potion,"}[w]
def nth(n): return {2: "second", 3: "third", 4: "fourth"}.get(n, "")
def sec(n): return f"for {n} seconds"
def get(g, n):
    return {"star": f"you are a star {sec(n)}!", "snow": f"all monsters freeze {sec(n)}!", "shoes": f"you run fast {sec(n)}.", "jack": f"Jack brings you cookies {sec(n)}.", "bubble": "you get a bubble.", "poison": "a potion chases a monster away.",
        "far": f"{n} more cookies fly to you.", "row": "you eat the whole row!", "ring": "you eat the cookies all around you!", "ice1": f"the closest monster freezes {sec(n)}.", "home1": "the closest monster goes home.", "homeall": "all monsters go home!",
        "slow": f"the monsters are slow {sec(n)}.", "scare": f"the monsters run away {sec(n)}.", "ghost": f"nobody can see you {sec(n)}.", "drop": "a new present comes.", "pts": f"you get {n} points.", "cake": "a cupcake comes.", "zoom": "a rocket zooms you ahead!", "heart": "you get a heart back.", "coin": f"points are double {sec(n)}."}[g]
WHEN = {"eat": "cookie", "power": "gift", "bonk": "dizzy", "cake": "cake", "tunnel": "tunnel", "run": "straight", "turn": "corner", "tick": "clock", "near": "near", "start": "flag", "last": "left", "saved": "pop", "caught": "caught", "win": "cup"}
GET = {"far": "cookie", "row": "row", "ring": "around", "ice1": "ice", "home1": "m home", "homeall": "m m home", "slow": "m snail", "scare": "scare", "drop": "gift", "pts": "star", "cake": "cake", "heart": "heart"}
SHOW = {"eat", "run", "turn", "tick", "last"}
def rule(id, name, rank, icon, w, n, g, m=0):
    a = WHEN.get(w, "@" + w); b = GET.get(g, "@" + g)
    if w in SHOW or n > 1 and w != "near": a += f":{n}"
    if g in ("far", "pts"): b += f":{m}"
    card(id, name, rank, icon, when(w, n) + " " + get(g, m), on=w, n=n, brings=g, m=m, when=a.split(), then=b.split())
R = """
jar2 Cookie_Jar 0 cookie eat 10 far 2
trail Bread_Crumbs 0 bread eat 15 row
popcorn Popcorn 0 popcorn eat 20 ring 2
snowman Snowman_Snack 0 snowman eat 25 ice1 4
juice Fizzy_Juice 0 juice eat 30 shoes 4
starc Star_Cookie 1 star eat 50 star 5
soap Soap_Bubbles 1 soap eat 60 bubble
magnet Cookie_Magnet 0 magnet eat 40 jack 5
peas Magic_Peas 1 peas eat 60 poison
candy Candy_Bag 0 candy eat 45 drop
sax Loud_Horn 0 horn eat 35 scare 3
penny Brick_Road 0 brick eat 10 pts 100
bake Baking_Day 0 cook eat 50 cake
boots Moon_Trip 2 moon eat 50 zoom
homer Home_Run 1 baseball eat 40 home1
bow Pretty_Bow 0 bow power 1 pts 200
balloon Red_Balloon 0 balloon power 1 shoes 3
confetti Party_Time 1 party power 1 ring 2
globe Snow_Globe 1 globe power 1 ice1 4
scissors Snip_Snip 0 scissors power 1 far 4
twoone Hot_Cocoa 1 cup power 3 drop
gum Bubble_Gum 1 lips power 3 bubble
brush Star_Paint 2 paint power 3 star 5
seastar Star_Runner 0 run star 1 shoes 6
comet Comet 2 night star 1 ring 3
cone Snow_Cone 0 icecream snow 1 far 6
mitten Warm_Mitten 1 mitten snow 1 star 4
board Skateboard 0 skateboard shoes 1 row
helmet Bike_Helmet 1 helmet shoes 1 bubble
dog Good_Dog 0 dog jack 1 pts 400
bath Bath_Time 0 tub bubble 1 far 6
swan Swan_Boat 0 swan bubble 1 shoes 5
frog Frog_Soup 0 frog poison 1 home1
shroom Mushroom_Soup 0 mushroom poison 1 slow 6
hand High_Five 0 hand bonk 1 pts 200
bowling Bowling_Ball 0 ball bonk 1 far 4
disco Disco_Ball 1 mirrorball bonk 1 ring 2
lolly Lollipop 0 lolly bonk 3 drop
happy Happy_Dance 0 dance bonk 1 shoes 3
bday Birthday_Cake 1 cake cake 1 star 6
donut Sprinkle_Donut 0 donut cake 1 far 10
milk Glass_of_Milk 0 milk cake 1 shoes 8
pizza Pizza_Party 2 pizza cake 1 homeall
soup Hot_Soup 1 pot cake 1 heart
train Train_Ticket 0 train tunnel 1 shoes 3
door Magic_Door 0 door tunnel 1 scare 3
bridge Long_Bridge 0 bridge tunnel 1 far 3
car Race_Car 0 car run 8 shoes 2
bike Bike_Ride 0 bike run 10 far 3
kite Kite 1 kite run 12 star 2
wheel Steering_Wheel 0 wheel turn 12 far 2
ballet Twirl_Dress 0 dress turn 15 shoes 4
snake Wiggly_Snake 0 snake turn 20 scare 3
spider Spider_Web 0 spider turn 18 ice1 5
rain Rain_Cloud 0 rain tick 12 far 3
sprayer Sprinkler 0 sprayer tick 20 slow 5
bird Early_Bird 0 bird tick 20 drop
lamp Sunny_Day 0 lamp tick 20 ice1 4
bubbles Octopus_Bubbles 1 octopus tick 35 bubble
rooster Loud_Rooster 0 rooster tick 18 scare 2
whistle Whistle 0 flute near 12 scare 2
banana Banana_Peel 0 banana near 14 ice1 3
horse Fast_Horse 0 horse near 10 shoes 2
umbrella Umbrella 1 umbrella near 30 bubble
hedgehog Hedgehog 1 hedgehog near 20 home1
owl Quiet_Owl 1 owl near 16 ghost 3
egg Good_Breakfast 2 egg start 1 star 8
coat Raincoat 0 raincoat start 1 bubble
sock Lucky_Socks 0 sock start 1 shoes 12
rake Head_Start 0 flag start 1 far 12
sled Snow_Day 2 sled start 1 snow 8
basket Picnic_Basket 0 basket start 1 jack 10
map Treasure_Map 0 map start 1 pts 500
magic Magic_Wand 1 wand start 1 ghost 10
race Home_Stretch 0 horse2 last 15 shoes 15
pan Last_Pancakes 0 pancake last 10 far 5
fire Big_Finish 1 light last 15 star 8
pie Dessert 0 pie last 10 pts 500
pin Pop! 0 pin saved 1 ring 3
kangaroo Kangaroo 0 kangaroo saved 1 scare 4
bee Busy_Bee 0 bee saved 1 shoes 6
teddy Teddy_Hug 0 teddy caught 1 bubble
lion Lion_Roar 2 lion caught 1 star 6
taxi Taxi_Home 0 taxi caught 1 far 8
shop Pay_Day 0 mail win 1 pts 1000
apple An_Apple_a_Day 1 apple win 3 heart
"""
have = {p.name[2:-4] for p in (ROOT / "art").glob("e_*.png")}
FIX = {"party": "hat_party", "run": "shoe_rocket", "cup": "mug", "wand": "hat_wizard", "lamp": "moon2", "horse2": "sticker_trophy"}
for l in R.strip().splitlines():
    p = l.split(); rule(p[0], p[1].replace("_", " "), int(p[2]), p[3], p[4], int(p[5]), p[6], int(p[7]) if len(p) > 7 else 0)
for id, c in S.items():
    i = {"moon2": "sun"}.get(FIX.get(c["icon"], c["icon"]), FIX.get(c["icon"], c["icon"]))
    c["icon"] = "e_" + i if i in have else i
    assert (ROOT / "art" / (c["icon"] + ".png")).exists(), (id, c["icon"])
    c["hard"] = c.get("brings") == "heart" or "heart" in c.get("stat", {})
icons = [c["icon"] for c in S.values()]
assert len(set(icons)) == len(icons), [i for i in icons if icons.count(i) > 1]
(ROOT / "data/munch.json").write_text(json.dumps(S, indent=0, ensure_ascii=False))
if __name__ == "__main__": print(len(S), "cards;", [sum(c["rank"] == r for c in S.values()) for r in range(3)], "common, rare, golden; longest:", max((c["text"] for c in S.values()), key=len))
