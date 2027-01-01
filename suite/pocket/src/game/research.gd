class_name Research
extends RefCounted
## Research: upgrades that stay for every run from now on. Paid for with Notes, which every cleared table brings.
## "cost" has one price for each level. "needs" is the one that comes before it in its row.
const GROUPS := [["cue", "Cue", Color("d9692a")], ["table", "Table", Color("4e7f4b")], ["shop", "Shop", Color("2f5d8a")], ["lab", "Lab", Color("6a4a86")]]
const ALL := {
	"chalkbox": {"name": "Chalk Box", "group": "cue", "cost": [2, 4, 7], "pic": "C", "desc": "Start every run with +1 Chalk.", "now": "+%d Chalk", "by": 1},
	"mulligan": {"name": "Free Miss", "group": "cue", "cost": [4], "pic": "0", "desc": "Your first miss on every table costs no Chalk."},
	"opening": {"name": "Open Break", "group": "cue", "cost": [3], "pic": "B", "desc": "On the break, place the cue ball anywhere on the table."},
	"refill": {"name": "Fresh Tip", "group": "cue", "cost": [7], "needs": "chalkbox", "pic": "+1", "desc": "Clearing a table gives +1 more Chalk."},
	"second": {"name": "Second Wind", "group": "cue", "cost": [6, 10], "needs": "mulligan", "pic": "2", "desc": "Once a run, running out of Chalk gives you 3 more.", "now": "%d times a run", "by": 1},
	"jaws": {"name": "Polished Pockets", "group": "table", "cost": [2, 4, 6], "pic": "O", "desc": "Every pocket is 4% wider.", "now": "%d%% wider", "by": 4},
	"headstart": {"name": "Head Start", "group": "table", "cost": [3, 6], "pic": ">", "desc": "Every table starts with 8% of its target scored.", "now": "%d%% scored", "by": 8},
	"soft8": {"name": "Kinder 8", "group": "table", "cost": [3], "pic": "8", "desc": "Sinking the 8 early costs 5% of the target, not 15%."},
	"warm": {"name": "Warm Cloth", "group": "table", "cost": [5, 9], "needs": "headstart", "pic": "H", "desc": "Every table starts with +1 Heat.", "now": "Heat %d", "by": 1},
	"hotter": {"name": "Hotter Pocket", "group": "table", "cost": [7], "needs": "jaws", "pic": "x3", "desc": "The hot pocket pays half as much again."},
	"seed": {"name": "Seed Money", "group": "shop", "cost": [1, 3, 5], "pic": "$", "desc": "Start every run with $2 more.", "now": "+$%d", "by": 2},
	"freelook": {"name": "Free Look", "group": "shop", "cost": [3], "pic": "R", "desc": "The first reroll in every Pro Shop is free."},
	"shelf": {"name": "Longer Shelf", "group": "shop", "cost": [5], "pic": "4", "desc": "The Pro Shop offers 4 Elements, not 3."},
	"savings": {"name": "Savings", "group": "shop", "cost": [5], "needs": "seed", "pic": "%", "desc": "After a table, every $5 you hold earns $1 (up to $4)."},
	"regular": {"name": "Regular", "group": "shop", "cost": [8], "needs": "shelf", "pic": "-1", "desc": "Elements cost $1 less."},
	"starter": {"name": "First Element", "group": "lab", "cost": [4, 8], "pic": "E", "desc": "Start every run with one Element, picked from 3.", "now": "Level %d", "by": 1, "more": ["Common Elements", "Uncommon Elements too"]},
	"lucky": {"name": "Treated Ball", "group": "lab", "cost": [3], "pic": "I", "desc": "Start every run with a random Isotope on one ball."},
	"toolbox": {"name": "First Catalyst", "group": "lab", "cost": [4], "pic": "K", "desc": "Start every run with a random Catalyst."},
	"chain": {"name": "Quick Chain", "group": "lab", "cost": [6, 10], "needs": "lucky", "pic": "x", "desc": "Chain starts 0.25 higher on every shot.", "now": "+%s Chain", "by": 0.25},
	"slot": {"name": "Seventh Slot", "group": "lab", "cost": [12], "needs": "starter", "pic": "7", "desc": "Hold 7 Elements, not 6."},
}

static var PATH: String:
	get: return PocketPaper.home("settings.cfg")
var notes := 0
var have := {}          # id -> level

static func open_for(id: String, levels: Dictionary) -> bool: return not ALL[id].has("needs") or int(levels.get(ALL[id].needs, 0)) > 0
static func total_cost() -> int:
	var n := 0
	for id in ALL: for c in ALL[id].cost: n += int(c)
	return n

func level(id: String) -> int: return int(have.get(id, 0))
func full(id: String) -> bool: return level(id) >= ALL[id].cost.size()
func price(id: String) -> int: return 0 if full(id) else int(ALL[id].cost[level(id)])
func can_buy(id: String) -> bool: return not full(id) and open_for(id, have) and notes >= price(id)
func any_to_buy() -> bool: return ALL.keys().any(can_buy)
func done() -> int:
	var n := 0
	for id in have: n += level(id)
	return n
static func levels() -> int:
	var n := 0
	for id in ALL: n += ALL[id].cost.size()
	return n

func buy(id: String) -> bool:
	if not can_buy(id): return false
	notes -= price(id)
	have[id] = level(id) + 1
	save_file()
	return true

## What the level you have gives, in a few words.
static func now_text(id: String, lv: int) -> String:
	var q: Dictionary = ALL[id]
	if lv <= 0: return ""
	if q.has("more"): return q.more[lv - 1]
	if not q.has("now"): return "Yours"
	var v: Variant = q.by * lv
	return q.now % ("%.2f" % v if v is float else v)

## Notes for a cleared table. Later tables and harder levels bring more.
static func earned(table_index: int, handicap: int, final: bool) -> int: return 1 + int(table_index >= 4) + int(handicap >= 3) + (4 if final else 0)
func earn(n: int) -> void:
	notes += n
	save_file()

func load_file() -> void:
	var c := ConfigFile.new()
	if c.load(PATH) != OK: return
	notes = maxi(0, int(c.get_value("research", "notes", 0)))
	have = {}
	var was: Variant = c.get_value("research", "have", {})
	if was is Dictionary: for id in was: if ALL.has(id): have[id] = clampi(int(was[id]), 0, ALL[id].cost.size())

func save_file() -> void:
	var c := ConfigFile.new()
	c.load(PATH)
	c.set_value("research", "notes", notes)
	c.set_value("research", "have", have)
	c.save(PATH)
