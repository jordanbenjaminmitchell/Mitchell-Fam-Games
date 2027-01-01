extends RefCounted
## What makes the tower stronger: charms for this run, and upgrades that stay for good. Also the combo, the Moonburst
## and the Eclipse, who waits behind the last night. Names and lines are in data/words.json.

## Charms: one of three after every night that was won. r: 0 common, 1 rare, 2 golden.
## Most effects are numbers that the siege already knows. The new ones are read by the functions below.
const CHARMS = {
 "oak_wand": {"r":0,"pic":"m_Lance","effect":{"spellDamage":5}},
 "cat_whisker": {"r":0,"pic":"g_hour","effect":{"spellCooldown":2}},
 "big_spoon": {"r":0,"pic":"g_belt","effect":{"brewOutput":1}},
 "fire_bead": {"r":0,"pic":"i_Fire","effect":{"spellBurn":1}},
 "snow_globe": {"r":0,"pic":"i_Water","effect":{"spellSlow":1}},
 "wind_chime": {"r":0,"pic":"i_Air","effect":{"spellPush":1}},
 "round_lens": {"r":0,"pic":"g_lens","effect":{"spellSplashRadius":22}},
 "blue_marble": {"r":0,"pic":"g_mana","effect":{"maxMana":20,"manaRegen":4}},
 "brick": {"r":0,"pic":"g_armor","effect":{"tower_armor":0.12}},
 "bell": {"r":0,"pic":"tower","effect":{"towerBolt":8}},
 "tea_cup": {"r":0,"pic":"g_heart","effect":{"dawnHeal":14}},
 "lucky_coin": {"r":0,"pic":"g_coin","effect":{"nightGold":30}},
 "cork": {"r":0,"pic":"g_cork","effect":{"potionHaste":3}},
 "wide_neck": {"r":0,"pic":"b_Water","effect":{"potion_radius":14}},
 "hot_sauce": {"r":0,"pic":"b_Fire","effect":{"potion_damage":8}},
 "oil_can": {"r":0,"pic":"g_gear","effect":{"turret_haste":0.25}},
 "spyglass": {"r":0,"pic":"g_scope","effect":{"turret_range":30,"turret_damage":4}},
 "mud_boots": {"r":0,"pic":"i_Earth","effect":{"foeSlow":1}},
 "surprise_box": {"r":1,"pic":"g_scroll","effect":{"waveBottle":1}},
 "magic_straw": {"r":1,"pic":"b_Steam","effect":{"bottleBack":1}},
 "drum": {"r":1,"pic":"g_hour","effect":{"sixthHit":1}},
 "cactus": {"r":1,"pic":"i_Acid","effect":{"thorns":1}},
 "popcorn": {"r":1,"pic":"b_Saltpeter","effect":{"deathFire":1}},
 "storm_jar": {"r":1,"pic":"m_Chain","effect":{"killBolt":1}},
 "big_boots": {"r":1,"pic":"i_Iron","effect":{"bigHit":1}},
 "towel": {"r":1,"pic":"i_Salt","effect":{"wetBonus":1}},
 "red_scarf": {"r":1,"pic":"g_heart","effect":{"lowRage":1}},
 "gold_ring": {"r":1,"pic":"g_coin","effect":{"richWand":1}},
 "metronome": {"r":1,"pic":"i_Time","effect":{"comboTime":1,"comboGold":1}},
 "moon_lamp": {"r":1,"pic":"i_Moon","effect":{"burstFast":2}},
 "echo_shell": {"r":1,"pic":"m_EchoOrb","effect":{"spellEcho":1,"spellChain":1}},
 "honey_pot": {"r":1,"pic":"g_heart","effect":{"killHeal":1}},
 "star_map": {"r":2,"pic":"i_Sun","effect":{"burstPower":2,"burstStart":1}},
 "third_candle": {"r":2,"pic":"g_candle","effect":{"night_actions":1}},
 "golden_feather": {"r":2,"pic":"g_whole","effect":{"lastStand":1,"tower_armor":0.1}},
 "twin_wand": {"r":2,"pic":"m_EldritchMirror","effect":{"spellDamage":6,"spellCooldown":2,"spellChain":1}},
}
## Upgrades for good. One price for every level, and every level adds the effect again.
const TOWER = {
 "wand": {"row":"wand","pic":"m_Lance","cost":[4,8,14,22,32],"effect":{"spellDamage":2}},
 "wrist": {"row":"wand","pic":"g_hour","cost":[6,12,20],"effect":{"spellCooldown":1}},
 "splash": {"row":"wand","pic":"g_lens","cost":[5,10,16],"effect":{"spellSplashRadius":10}},
 "burst": {"row":"wand","pic":"i_Moon","cost":[6,12,20],"effect":{"burstFast":1}},
 "mana": {"row":"wand","pic":"g_mana","cost":[4,8,14],"effect":{"maxMana":10}},
 "walls": {"row":"tower","pic":"g_armor","cost":[4,8,14,22,32],"effect":{"tower_armor":0.07}},
 "bolts": {"row":"tower","pic":"tower","cost":[4,8,14,22],"effect":{"towerBolt":4}},
 "mortar": {"row":"tower","pic":"g_hammer","cost":[5,10,16],"effect":{"dawnHeal":6}},
 "turret": {"row":"tower","pic":"g_whole","cost":[18],"effect":{"startTurretCore":1}},
 "stand": {"row":"tower","pic":"g_heart","cost":[24],"effect":{"lastStand":1}},
 "shelf": {"row":"shop","pic":"b_Fire","cost":[3,6,10],"effect":{"startBottles":1}},
 "jar": {"row":"shop","pic":"g_coin","cost":[3,6,10,15],"effect":{"startGold":20}},
 "cauldron": {"row":"shop","pic":"cauldron","cost":[12,26],"effect":{"brewOutput":1}},
 "candle": {"row":"shop","pic":"g_candle","cost":[40],"effect":{"night_actions":1}},
 "lens": {"row":"shop","pic":"g_scope","cost":[5,10,16],"effect":{"turret_damage":3}},
 "chest": {"row":"luck","pic":"g_scroll","cost":[16],"effect":{"charmPick":1}},
 "polish": {"row":"luck","pic":"i_Sun","cost":[10,20],"effect":{"charmRare":1}},
 "dice": {"row":"luck","pic":"g_dice","cost":[5,10],"effect":{"rerolls":1}},
}
const ROWS = ["wand", "tower", "shop", "luck"]
const NAMES_TO_END = 3          # so many true names call the Eclipse
const COMBO_TIME = 2.6
const FRENZY_AT = 10

static func levels()->int:
 var n = 0
 for id in TOWER:n += TOWER[id].cost.size()
 return n

## The upgrades of the tower, at the start of a run.
static func build(s, have:Dictionary):
 for id in TOWER:
  for i in clampi(int(have.get(id, 0)), 0, TOWER[id].cost.size()):s.apply_effect(TOWER[id].effect)
 s.gold += int(s.bonuses.get("startGold", 0))
 for kind in ["Fire", "Water"]:s.stock[kind] = s.stock.get(kind, 0) + int(s.bonuses.get("startBottles", 0))
 s.mana = s.max_mana()

## Stardust for a night that was won.
static func dust(s)->int:
 var n = 2.0 + s.day / 2 + (12 if s.day == 9 else 0) + (30 if s.finale else 0)
 return ceili(n * (0.75 if s.gentle else 1.5 if s.dark else 1.0))

static func offer(s)->Array:
 if s.charm_offer.is_empty():
  var r = RandomNumberGenerator.new()
  r.seed = s.seed_value * 31 + s.day * 877 + s.charms.size() * 13 + 5
  var out = []
  var want = 3 + mini(1, int(s.bonuses.get("charmPick", 0)))
  var luck = 0.06 * s.bonuses.get("charmRare", 0)
  while out.size() < want:
   var roll = r.randf()
   var rank = 2 if roll < 0.05 + luck * 0.5 and s.day >= 2 else 1 if roll < 0.36 + luck * 2 else 0
   var pool = CHARMS.keys().filter(func(k):return CHARMS[k].r == rank and k not in s.charms and k not in out)
   if pool.is_empty():pool = CHARMS.keys().filter(func(k):return k not in s.charms and k not in out)
   if pool.is_empty():break
   out.append(pool[r.randi() % pool.size()])
  s.charm_offer = out
 return s.charm_offer

static func take(s, id:String)->bool:
 if s.charm_picks <= 0 or id not in offer(s):return false
 s.charms.append(id)
 s.charm_offer = []
 s.charm_picks -= 1
 s.apply_effect(CHARMS[id].effect)
 return true

# ---------------------------------------------------------------- during the siege
static func start(s):
 s.combo = 0
 s.combo_left = 0.0
 s.frenzy = 0.0
 s.stood = false
 s.burst = 50.0 if s.bonuses.get("burstStart", 0) > 0 else 0.0

static func tick(s, dt:float):
 s.frenzy = maxf(0, s.frenzy - dt)
 if s.combo > 0:
  s.combo_left -= dt
  if s.combo_left <= 0:s.combo = 0

static func killed(s, e:Dictionary):
 if s.lively:
  s.combo += 1
  s.combo_left = COMBO_TIME + s.bonuses.get("comboTime", 0)
  s.stats["best_combo"] = maxi(int(s.stats.get("best_combo", 0)), s.combo)
  if s.combo % 5 == 0:
   s.gold += 1 + int(s.bonuses.get("comboGold", 0)) * 2
   s.mana = minf(s.max_mana(), s.mana + 4)
   s.events.append({"type":"combo", "n":s.combo, "pos":Vector2(e.x, e.y)})
  if s.combo == FRENZY_AT:
   s.frenzy = 4.0
   s.events.append({"type":"frenzy"})
  if s.burst < 100:
   s.burst = minf(100, s.burst + (8.0 if e.max_hp > 140 else 3.2) * (1 + 0.2 * s.bonuses.get("burstFast", 0)))
   if s.burst >= 100:s.events.append({"type":"burst_ready"})
 var n = int(s.stats.kills)
 if s.bonuses.get("killHeal", 0) > 0 and n % 8 == 0:s.hp = minf(100, s.hp + s.bonuses.killHeal)
 if s.bonuses.get("deathFire", 0) > 0 and e.burn > 0:
  # One pop at a time, or a crowd would go in a single frame
  s.delayed.append({"life":0.12, "point":Vector2(e.x, e.y - 12), "profile":{"damage":18.0 * s.bonuses.deathFire, "radius":80.0, "burn":1.0, "burnDps":6.0}, "source":"Fire"})
  s.events.append({"type":"impact", "kind":"Fire", "pos":Vector2(e.x, e.y - 12), "radius":70.0})
 if s.bonuses.get("killBolt", 0) > 0 and n % 10 == 0:
  var big = {}
  for q in s.enemies:if q.hp > 0 and (big.is_empty() or q.hp > big.hp):big = q
  if not big.is_empty():
   s.events.append({"type":"sky_bolt", "pos":Vector2(big.x, big.y - 20)})
   s.damage(big, 70.0 * s.bonuses.killBolt, "Tower", true)

## How much harder a hit lands because of charms. 1.0 when there are none.
static func force(s, e:Dictionary, source:String)->float:
 var b:Dictionary = s.bonuses
 var q = 1.0
 if b.get("bigHit", 0) > 0 and e.max_hp > 140:q += 0.3 * b.bigHit
 if b.get("wetBonus", 0) > 0 and e.wet > 0:q += 0.3 * b.wetBonus
 if source == "Spell" and b.get("lowRage", 0) > 0 and s.hp < 45:q += 0.6 * b.lowRage
 return q

## What the wand gets on top: a full purse, and every sixth hit.
static func wand(s, amount:float)->float:
 if s.bonuses.get("richWand", 0) > 0:amount += minf(12, int(s.gold / 30)) * s.bonuses.richWand
 if s.bonuses.get("sixthHit", 0) > 0 and s.stats.basic_casts % 6 == 0:amount *= 3
 return amount

static func can_burst(s)->bool:return s.phase == "siege" and s.burst >= 100

## Everybody on the field is hit, pushed back and dizzy.
static func fire_burst(s)->bool:
 if not can_burst(s):return false
 s.burst = 0.0
 s.stats["bursts"] = s.stats.get("bursts", 0) + 1
 s.events.append({"type":"burst"})
 for e in s.enemies.duplicate():
  if e.hp <= 0:continue
  s.damage(e, 42.0 + 4.0 * s.day + 20.0 * s.bonuses.get("burstPower", 0), "Burst", true)
  if e.hp > 0 and e.kind not in ["rival", "eclipse"]:
   e.stun = maxf(e.stun, 1.6)
   e.x = minf(932, e.x + 46)
   s.Roles.interrupt(e, s)
 return true

static func wave(s):
 if s.bonuses.get("waveBottle", 0) > 0:
  var pool = s.belt_pouch_pool()
  for i in int(s.bonuses.waveBottle):
   var kind = pool[s.offer_rng.randi() % pool.size()]
   s.stock[kind] = s.stock.get(kind, 0) + 1
   s.events.append({"type":"gift", "kind":kind})

## True when the tower should have fallen but did not.
static func saved(s)->bool:
 if s.hp > 0 or s.stood or s.bonuses.get("lastStand", 0) <= 0:return false
 s.stood = true
 s.hp = 25.0
 s.events.append({"type":"last_stand"})
 return true

# ---------------------------------------------------------------- the Eclipse
## The last night of all. It can be tried as often as you like, and it does not touch the run that is open.
static func ready(bound:Array)->bool:return bound.size() >= NAMES_TO_END

## Every time it wins, it is a little more tired the next time.
static func last_night(s, tries:int = 0):
 if tries > 0:s.bonuses["eclipseTired"] = tries
 s.finale = true
 s.day = 10
 s.route = "Sun"
 s.actions = 6 + int(s.bonuses.get("night_actions", 0))
 s.gold += 240
 s.charm_picks = 5
 # Everything from the names that hold, and enough to mix with
 var kinds = ["Fire", "Water"] + s.bound_essences
 for k in s.Campaign.PLAYABLE:if kinds.size() < 11 and k not in kinds:kinds.append(k)
 for k in kinds:
  if k not in s.active_essences:s.active_essences.append(k)
  if k not in s.discovered_essences:s.discovered_essences.append(k)
  s.stock[k] = s.stock.get(k, 0) + 2
 for q in s.Night.RECIPES:if q.ingredients.all(func(i):return i in s.active_essences):s.known_recipes[q.id] = true
 s._build_schedule()

static func plan(s):
 s.schedule.append({"time":0.6, "kind":"eclipse", "x":929.0})
 s.schedule.sort_custom(func(a, b):return a.time < b.time)

static func boss_born(s, e:Dictionary):
 e.hp = 1750.0 * (0.55 if s.gentle else 1.4 if s.dark else 1.0) * (1.0 - 0.07 * minf(6, s.bonuses.get("eclipseTired", 0)))
 e.max_hp = e.hp
 e.x = 850.0
 e.y = 372.0
 e["act"] = 0; e["act_left"] = 5.0; e["tell"] = -1.0; e["tell_hurt"] = 0.0; e["calls"] = 0

static func boss_alive(s)->bool:return s.finale and s.enemies.any(func(e):return e.kind == "eclipse" and e.hp > 0)

static func boss_hit(s, e:Dictionary, amount:float):
 if e.tell >= 0:
  e.tell_hurt += amount
  if e.tell_hurt >= 60:
   e.tell = -1.0
   e.act_left = 4.5
   s.stats["beams_stopped"] = s.stats.get("beams_stopped", 0) + 1
   s.events.append({"type":"beam_stopped", "pos":Vector2(e.x, e.y)})
 # Three times it calls for help, as it gets weaker
 while e.hp > 0 and e.calls < 3 and e.hp < e.max_hp * (0.75 - 0.25 * e.calls):
  e.calls += 1
  for i in 4 + e.calls:s.schedule_extra.append({"kind":["minion", "runner", "veil", "minion", "bruiser"][(i + e.calls) % 5], "x":700.0 + i * 38})
  s.events.append({"type":"boss_call", "n":e.calls})

static func boss_tick(s, e:Dictionary, dt:float):
 # Too big to push, to scare or to send to sleep
 e.sleep = 0.0; e.confuse = 0.0; e.stun = 0.0
 e.x = clampf(e.x, 560, 850)
 if e.tell < 0 and e.x > 600:e.x -= 11.0 * dt * e.slow
 if e.tell >= 0:
  e.tell -= dt
  if e.tell < 0:
   e.act_left = 5.5
   s.events.append({"type":"beam", "pos":Vector2(e.x, e.y)})
   s.hurt_tower(e, 12.0 + 2.5 * e.calls)
  return
 e.act_left -= dt
 if e.act_left <= 0:
  e.tell = 2.6
  e.tell_hurt = 0.0
  s.events.append({"type":"beam_tell", "pos":Vector2(e.x, e.y)})

## The sun cannot come up while the Eclipse is there. New foes keep walking in.
static func hold(s, dt:float)->bool:
 if not boss_alive(s) or s.clock < 28.5:return false
 s.hold_clock += dt
 if s.hold_clock >= 7.0:
  s.hold_clock = 0.0
  for i in 4:s.schedule_extra.append({"kind":["minion", "minion", "runner", "minion"][i], "x":929.0 - i * 24})
 return true
