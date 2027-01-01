extends RefCounted
## Everything Rolly Boy knows: how deep the Earth is, the parts, the marbles, the words that are spoken, and the word puzzles.
const MILE := 5280

# ---------------------------------------------------------------- how deep it is
## The end of every floor, in feet below the grass. The last one of each ten is a real place (see docs/rolly-boy.md).
static var _ends: Array = []
static func ends() -> Array:
	if _ends.is_empty():
		for i in range(1, 11): _ends.append(i * 100)
		_ends.append_array([2000, 3500])
		for m in [1, 2, 3, 4, 5, 6, 7]: _ends.append(m * MILE)
		_ends.append(40230)
		for m in [8, 9, 10, 11, 12, 13, 14, 15, 17]: _ends.append(m * MILE)
		_ends.append(98425)
		for m in [25, 40, 55, 70, 90, 115, 145, 180, 215]: _ends.append(m * MILE)
		_ends.append(1345144)
		for m in [270, 285, 300, 315, 330, 345, 360, 375, 390]: _ends.append(m * MILE)
		_ends.append(2165354)
		for m in [500, 620, 750, 900, 1050, 1200, 1350, 1500, 1650]: _ends.append(m * MILE)
		_ends.append(9468504)
		for m in [1950, 2100, 2250, 2400, 2550, 2700, 2850, 3000, 3100]: _ends.append(m * MILE)
		_ends.append(16909449)
		for m in [3275, 3350, 3425, 3500, 3575, 3650, 3725, 3800, 3900]: _ends.append(m * MILE)
		_ends.append(20902231)
	return _ends
const CENTER := 20902231
const FLOORS := 80

## How deep Rolly is after so many floors. Parts of a floor count too.
static func depth(f: float) -> float:
	var e := ends()
	var k := clampi(int(f), 0, FLOORS)
	if k >= FLOORS: return CENTER
	return lerpf(0.0 if k == 0 else float(e[k - 1]), float(e[k]), f - k)

static func commas(n: int) -> String:
	var a := str(n)
	for i in range(a.length() - 3, 0, -3): a = a.insert(i, ",")
	return a

## The grass is zero, and everything below it has a minus.
static func sign_(ft: float) -> String:
	var n := int(ft)
	if n <= 0: return "0 ft"
	if n < MILE: return "-%s ft" % commas(n)
	var m := ft / MILE
	if m < 99.95:
		var s := "%.1f" % m
		return "-%s mi" % s.trim_suffix(".0")
	# The last number shows only when he is really there
	var whole := roundi(m)
	if n < CENTER: whole = mini(whole, 3958)
	return "-%s mi" % commas(whole)

## Real things at the depth where they really are: [feet, name, line, who looks out of the window]
const SIGHTS := [[260, "Train station", "rb_train"], [750, "Big cave", "rb_cave"], [4850, "Science lab", "rb_lab"], [35876, "Bottom of the sea", "rb_sea"]]
const LANDS := ["Dirt", "Deep Drill", "Crack Track", "Slow Roll", "Squeeze Street", "Big Below", "Metal Swirl", "Heart of Earth"]
## What a stretch is made of: back, back light, back dark, floor, floor top, the music
const LOOK := [["a8713f", "bb8450", "8d5b31", "7a4a28", "6aa857", "meadow"], ["6d6a78", "7f7c8b", "575463", "8a5230", "d99a4a", "town"], ["8b6f6a", "a08279", "735a56", "5b4744", "e2c69a", "farm"],
	["8a8a45", "a0a053", "70703a", "56562c", "f0b648", "candy"], ["7a5a92", "9070a8", "634679", "4a3460", "f3a6c0", "ocean"], ["9c3f36", "b3524a", "7f302a", "5a211e", "f2994a", "snow"],
	["39485e", "4a5c76", "2b374a", "1f2937", "9fd0dd", "space"], ["d98a48", "eaa663", "bf7236", "8f4f24", "fff0c0", "disco"]]

# ---------------------------------------------------------------- the parts
const FAMILIES := ["wheels", "magnets", "bells", "snow", "bubbles", "clocks", "sparks", "stars"]
const TINT := ["d9692a", "c4472d", "e9b23b", "7fc3e0", "4aa39b", "8a5a3a", "6a4a86", "2f5d8a"]
## id, family, name, what it does in a few words
const PARTS := [
	["zip", 0, "Zip Wheels", "Roll faster"], ["brakes", 0, "Good Brakes", "Stop and turn fast"], ["treads", 0, "Treads", "Belts can't push you"], ["stripe", 0, "Racing Stripe", "Zoom past baddies"],
	["magnet", 1, "Big Magnet", "Pull treats close"], ["sweep", 1, "Floor Sweep", "Grab treats when you land"], ["nut", 1, "Lucky Nut", "Find more bolts"], ["belt", 1, "Tool Belt", "Cheaper swaps"],
	["ding", 2, "Ding", "Ring when you land"], ["gong", 2, "Wall Gong", "Hit the wall to ring"], ["boxes", 2, "Box Pop", "Crash through boxes"], ["deep", 2, "Deep Note", "Bigger rings"],
	["cap", 3, "Snow Cap", "Land and make it snow"], ["trail", 3, "Cold Trail", "Leave a frosty trail"], ["ball", 3, "Snowball", "Freeze who comes close"], ["globe", 3, "Snow Globe", "Freeze them near the roof"],
	["wrap", 4, "Bubble Wrap", "Get bubbles"], ["coat", 4, "Bouncy Coat", "Bumps bounce off"], ["foam", 4, "Foam Roof", "More room after a pop"], ["soap", 4, "Soap Trail", "Roll far, get a bubble"],
	["gear", 5, "Slow Gear", "Slower floor"], ["tea", 5, "Tea Break", "The floor waits for you"], ["watch", 5, "Stop Watch", "Stop to stop the floor"], ["long", 5, "Long Bell", "More time at the top"],
	["plug", 6, "Plug In", "Zap when you land"], ["sock", 6, "Static Sock", "Roll to make sparks"], ["fork", 6, "Forked Wire", "Sparks jump"], ["fuse", 6, "Fuse", "Bump back with a zap"],
	["rim", 7, "Star Rim", "Wider double holes"], ["pocket", 7, "Star Pocket", "Grab treats you skip"], ["comet", 7, "Comet", "Doubles go boom"], ["wish", 7, "Wish", "Doubles make bubbles"]]
## Four parts of one family make its big toy.
const BIG := [["Zoom Buggy", "Go fast, never get bumped"], ["Vacuum Truck", "Slurp up every treat"], ["Thunder Drum", "Shake the whole floor"], ["Snow Day", "Cold means frozen"], ["Bubble Bus", "Bubbles for every boss"], ["Cuckoo Clock", "A bird lifts the roof"], ["Firefly Parade", "Two fireflies guard you"], ["Shooting Star", "Doubles charge your smash"]]
## Two parts from each of two families light up their pair power.
const PAIRS := {
	"01": ["Street Sweeper", "Fast pulls treats"], "02": ["Crash Cymbal", "Turn fast and ring"], "03": ["Ice Skates", "Turn fast and snow"], "04": ["Bumper Car", "Fast bumps pop baddies"], "05": ["Quick Stop", "Brake to stop the floor"], "06": ["Dynamo", "Roll to zap"], "07": ["Slingshot", "Wall first, wider double"],
	"12": ["Brass Band", "Treats ring"], "13": ["Frost Fridge", "Treats make snow"], "14": ["Bubble Gum", "Pops grab treats"], "15": ["Watch Chain", "Treats slow the floor"], "16": ["Rail Coil", "Treats zap"], "17": ["Comet Net", "Doubles catch bolts"],
	"23": ["Sleigh Bell", "Rings make snow"], "24": ["Soap Bell", "Pops ring loud"], "25": ["Dinner Bell", "Rings stop the floor"], "26": ["Electric Bell", "Rings zap"], "27": ["Sonic Boom", "Doubles stun them all"],
	"34": ["Snow Fort", "Pops freeze them all"], "35": ["Winter Break", "Snow near the roof"], "36": ["Snow Light", "Snow zaps"], "37": ["Frozen Star", "Doubles freeze them"],
	"45": ["Time Capsule", "Pops buy time"], "46": ["Plasma Ball", "Bumps zap two"], "47": ["Star Soap", "Doubles stop bumps"], "56": ["Alarm Clock", "Zaps near the roof"], "57": ["Night Sky", "Doubles slow the floor"], "67": ["Meteor Shower", "Doubles rain sparks"]}
static func part(id: String) -> Array:
	for p in PARTS: if p[0] == id: return p
	return []
static func pair_key(a: int, b: int) -> String: return "%d%d" % [mini(a, b), maxi(a, b)]

## Two tracks to pick from after the drill, the roller and the drum: id, name, what it does
const TRACKS := {20: [["rail", "Rail Ride", "More bolts, more belts"], ["bump", "Bumper Park", "Bounce for bubbles"]], 40: [["ice", "Ice Cart", "Slick floors, more snow"], ["yard", "Bell Yard", "More boxes to crash"]], 60: [["star", "Star Rail", "Doubles give bubbles"], ["pit", "Pit Stop", "More hearts and help"]]}

# ---------------------------------------------------------------- the marbles in the jar
## id, name, the part it starts with, how to win it
const MARBLES := [["rolly", "Rolly Boy", "", ""], ["cat", "Cat's Eye", "rim", "Do a double drop"], ["steel", "Steelie", "ding", "Pass the deep drill"], ["aggie", "Aggie", "wrap", "Reach the mantle"], ["galaxy", "Galaxy", "plug", "Bonk 50 baddies"],
	["glow", "Glow Marble", "magnet", "Reach the metal"], ["shooter", "The Shooter", "stripe", "Reach the inner core"], ["earth", "Little Earth", "gear", "Reach the center"], ["gold", "Golden Seam", "comet", "Center in 60 drops"]]

const BOSSES := ["Pip the Mole", "Bit by Bit", "Old Crab", "Dough the Roller", "Snap and Pop", "Boom the Drum", "Captain Compass", "Upside-Down Arcade"]
## Small ones: name, half its width, can it be bonked
const TOYS := {tick = ["Tick", 26, true], clunk = ["Clunk", 34, true], huffy = ["Huffy", 27, true], dozer = ["Dozer", 32, true], prickle = ["Prickle", 28, false], pad = ["Echo", 30, true], dinghy = ["Dinghy", 36, true], copy = ["Me Too", 24, true]}
const PICKS := ["bolt", "bubble", "heart", "snow", "bell", "clock", "jack", "giant", "drill"]

# ---------------------------------------------------------------- what is said
const SAY := {
	rb_hi = "Rolly Boy! Roll all the way down to the middle of the Earth!",
	rb_go = "I'll go this way!", rb_tip_roll = "Roll to the hole!", rb_tip_double = "Two holes! One drop!", rb_tip_bonk = "Land on them to bonk them!", rb_tip_smash = "Smash is ready!", rb_tip_prickle = "Ouch! That one is prickly!", rb_tip_boss = "Drop on his head!", rb_tip_hole = "Find a hole!", rb_tip_jump = "Swipe up to jump!", rb_tip_jump_pc = "Press the up arrow to jump!", rb_tip_snow = "Bump the frozen ones!",
	rb_double = "Double drop!", rb_double2 = "Two at once!", rb_boop = "Boop! Try that one again.", rb_heart1 = "One heart left. You can do it!", rb_over = "What a roll! Want to go again?", rb_pick = "Pick a part!", rb_track = "Pick a track!", rb_stop = "Rest stop!", rb_power = "You made a new power!", rb_big = "You built a big toy!", rb_newmarble = "You won a new marble!",
	rb_grass = "Here's the grass. That's zero!", rb_d1 = "Minus one hundred feet! That's below the grass.", rb_d2 = "Minus two hundred! Farther down!", rb_d3 = "Minus three hundred!", rb_mile = "One whole mile down! That is five thousand two hundred eighty feet.",
	rb_train = "Trains stop this far down!", rb_cave = "There's a real cave this deep!", rb_lab = "People work in a lab this far down!", rb_sea = "This deep is the bottom of the sea! Hi, Mako!",
	rb_s1 = "One thousand feet down! We're just getting started.", rb_s2 = "Seven and a half miles! Nobody ever drilled deeper than this. We're going farther!", rb_s3 = "That thin part was the crust. Now we're in the mantle!", rb_s4 = "This rock is hot, and it moves very, very slowly.", rb_s5 = "The rock up there pushes down so hard, it squeezes the rock into new shapes!", rb_s6 = "The outer core! Here the metal is liquid. It flows!", rb_s7 = "The inner core! It's squeezed so hard, the hot metal stays solid!",
	rb_center = "We made it! The very middle of the Earth!", rb_float = "I can float!", rb_took = "It took you", rb_drops = "drops!", rb_record = "That's a new record!", rb_far = "How far did you go?",
	rb_b0 = "Watch my nose!", rb_b1 = "Tap, tap, tap! I'm Bit!", rb_b2 = "Snip, snap! This is my crack!", rb_b3 = "Lean with me!", rb_b4 = "Snap! Pop!", rb_b5 = "Here comes the beat!", rb_b6 = "Follow my arrow!", rb_b7 = "I can do all their tricks!",
	rb_w0 = "My nose!", rb_w1 = "I'm stuck!", rb_w2 = "I lost my grip!", rb_w3 = "I'm all flat!", rb_w4 = "Pop goes Snap!", rb_w5 = "What a beat!", rb_w6 = "I'm lost!", rb_w7 = "Game over!",
	rb_flat1 = "Here I come, little marble!", rb_flat2 = "Squish, squish!", rb_flat3 = "Hey! Come back!", rb_flat4 = "I'm stuck in the hole!",
	rb_mo1 = "Hi, I'm Mo! Take one.", rb_mo2 = "Pick a good one!", rb_mo3 = "Ooh, shiny parts!",
	rb_giant = "Giant Rolly!", rb_drill = "Drill! Hold on!", rb_jack = "Jack's here! He gets the treats.", rb_snow = "Freeze!", rb_clock = "Slow floor!", rb_bell = "Ding dong!", rb_bubble = "A bubble!", rb_heart = "A heart!",
	rb_left = "Left.", rb_right = "Right.", rb_we = "We are", rb_feetdown = "feet below the grass!", rb_milesdown = "miles below the grass!", rb_look = "Look!", rb_yes1 = "Yes!", rb_yes2 = "You got it!",
	rb_rhyme = "What rhymes with", rb_first = "What starts like", rb_last = "What ends like", rb_blend = "Put these together."}
## Words on buttons and signs, and everything that is read from them.
const SHOWN := ["Rolly Boy", "Just Roll", "Roll and Learn", "Keep going", "New trip", "My marbles", "My parts", "Pace", "Slow", "Normal", "Fast", "3 hearts", "Smash", "Swap", "Straight", "Next", "Roll again", "Go again", "Math", "Words", "Both", "Add", "Take away", "Arcade", "Done", "Play", "Math level", "Hear it", "Show me"]

# ---------------------------------------------------------------- the word puzzles
## Every choice has a picture. First the one that fits, then the one that does not.
const WORDS := {
	rhyme = ["cat hat pig", "bee tree sun", "star car fish", "goat boat duck", "king ring egg", "snake cake bird", "moon spoon apple", "fox box cow", "mouse house tie", "bug rug ball", "hen pen kite", "train rain frog", "clock sock bear", "nose rose truck", "corn horn cup", "bell shell lion"],
	first = ["moon map fish", "sun sock ball", "boat bus cat", "dog duck pig", "fish fan ring", "hat house tree", "lion leaf bear", "pig pen goat", "rabbit ring moon", "tiger tie boat", "cat car bee", "net nose king", "jar jam star", "key kite apple", "gift goat lemon", "van vest drum"],
	last = ["sun fan cup", "duck sock ball", "cat boat dog", "dog pig bus", "bird bed fox", "bus horse king", "moon pen car", "cup ship bee", "drum jam net", "bell ball hat", "leaf giraffe egg", "web crab star", "book truck pie", "egg bug lion", "van corn fish", "snail wheel goat"],
	blend = ["sun+flower sunflower seashell", "pan+cake pancake cupcake", "cup+cake cupcake pancake", "pop+corn popcorn pineapple", "snow+man snowman sandcastle", "rain+bow rainbow raincoat", "foot+ball football baseball", "base+ball baseball basketball", "mail+box mailbox birdhouse", "bird+house birdhouse mailbox", "butter+fly butterfly sunflower", "sea+shell seashell sailboat", "lady+bug ladybug butterfly", "rain+coat raincoat rainbow", "skate+board skateboard snowman", "tooth+brush toothbrush skateboard"]}
const ASKS := {
	meaning = [["Which one can you wear?", "hat", "bed"], ["Which one can fly?", "bird", "fish"], ["Which one do you eat?", "pizza", "shoe"], ["Which one is hot?", "fire", "igloo"], ["Which one is cold?", "icecream", "sun"], ["Which one can swim?", "fish", "chair"], ["Which one has wheels?", "car", "apple"], ["Which one lives on a farm?", "cow", "shark"],
		["Which one tells time?", "clock", "spoon"], ["Which one do you read?", "book", "ball"], ["Which one makes music?", "guitar", "sock"], ["Which one is big?", "elephant", "ant"], ["Which one is tiny?", "ant", "whale"], ["Which one do you sleep in?", "bed", "cup"], ["Which one opens a lock?", "key", "banana"], ["Which one grows in a garden?", "carrot", "robot"]],
	story = [["Pip hid a sock. What did he hide?", "sock", "hat"], ["Rolly saw a train. What did he see?", "train", "boat"], ["Mo ate a pear. What did he eat?", "pear", "egg"], ["Ezra got a kite. What did he get?", "kite", "drum"], ["Liam lost a shoe. What did he lose?", "shoe", "ball"], ["Jack dug up a bone. What did he find?", "bone", "key"], ["It rained, so Mo got an umbrella. What did he get?", "umbrella", "cake"], ["Rolly was sleepy. Where did he go?", "bed", "bus"],
		["Pip put on a hat and a boot. What went on his foot?", "boot", "hat"], ["The frog sat on a log. Who sat down?", "frog", "log"], ["First Mo ate corn. Then he ate pie. What came first?", "corn", "pie"], ["First we saw a bear. Then we saw a fox. Who came last?", "fox", "bear"], ["Bit gave Pip a red ball. What did Pip get?", "ball", "book"], ["The cat ran away from the dog. Who ran away?", "cat", "dog"], ["Rolly rolled past a cow and a tree. Which one says moo?", "cow", "tree"], ["Mako took the boat to see a whale. What did he ride?", "boat", "whale"]]}
const STRANDS := ["rhyme", "first", "last", "blend", "meaning", "story"]
const STD := {rhyme = ["RF.K.2a"], first = ["RF.K.2d"], last = ["RF.K.2d"], blend = ["RF.K.2b"], meaning = ["L.K.5a"], story = ["RL.K.1"]}
