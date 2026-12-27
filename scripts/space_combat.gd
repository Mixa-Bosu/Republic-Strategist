extends RefCounted
## Space battles: the first stage of a siege, enemy counter-attacks and pirate
## interdictions. They run in real time, slowly (hours, not minutes), and keep
## running while the game is closed. Game (game_state.gd) owns one of these;
## the fullscreen map in scripts/space/space_view.gd only shows and orders.
##
## A battle is a plain Dictionary so it saves with the campaign:
##   {key, pid, kind, label, tier, started, last, units[], pods[], reinforce[],
##    log[], over, goals{}, auto}
## Map units: the field is 3000 x 2000. The attacker arrives at the top, the
## planet (if any) sits below the bottom edge with its orbit zone in front.
##
## v0.22 space overhaul (Casper):
## - Separatist worlds are Loose, Medium or Heavy (DefenceTiers), so fights
##   run about 1-2, 2-3 or up to 6 hours.
## - Medium and capital ships have hardpoints (shield generator, hangar,
##   turbolaser batteries, engines, bridge). Aim at one to knock it out.
## - Lose the bridge and a ship is crippled: it drifts out of the fight.
##   Separatist frigates and capitals that go down sometimes drift too.
## - Win goals: kill (or cripple) their flagship, hold orbit, or drop the
##   planet's shield. Any one wins; destroying everything still works.
## - Auto: a commander moves your ships, picks targets and fires abilities.
##   Off: your orders only (ships still shoot what's in range).
##
## v0.23 space overhaul, part 2 (Casper): fighter squadrons.
## - A squadron is one unit, a cluster of craft (stats "craft"). Its hull is
##   the whole cluster's: as it drops, craft are lost one by one and its
##   firepower drops with them (craft_left).
## - Carriers (CARRIERS) ready squadrons on their flight deck: pick a type
##   (SQUADRONS), pay supplies, the deck crews take a while, then it
##   launches. u.hangar = {bays, queue[{kind, left, prep, paid}], rate, ...}.
##   A squadron can come back aboard to repair and rearm (order "dock").
## - Heavy worlds are led by a named admiral (Admirals) with a trait.
## - The ship of yours that did the most gets "ship of the battle".

const DT := preload("res://scripts/space/defence_tiers.gd")
const ST := preload("res://scripts/space/terrain.gd")
const OB := preload("res://scripts/space/orbitals.gd")
const HK := preload("res://scripts/space/hunker_calls.gd")

const MAP := Vector2(3000, 2000)
const PLANET_POS := Vector2(1500, 2350)
## The orbit zone in front of the planet. Hold it alone long enough and the
## orbit is yours (or theirs, when they attack your world).
const ORBIT_POS := Vector2(1500, 1660)
const ORBIT_R := 520.0
## The planetary shield generator sits on the planet's edge.
const SHIELD_POS := Vector2(1500, 1960)
const STEP := 20.0                 # seconds per simulation chunk when catching up
const POD_SPEED := 5.0
const RESCUE_RANGE := 90.0
const CMD_EVERY := 30.0            # seconds between a commander's decisions
const PRECISION := 0.85            # aimed fire at a hardpoint: a bit less damage overall
const WRECK_ODDS := 0.4            # a downed Separatist frigate/capital drifts instead of blowing up
## "Take prizes" (part 6): your gunners aim to cripple big droid ships instead
## of destroying them, so they can be boarded. Nearly every one of them then
## ends up adrift, but finishing a ship carefully takes longer.
const PRIZE_FIRE_ODDS := 0.9       # ... with the order on
const PRIZE_FIRE_BELOW := 0.3      # careful shooting starts at this much hull left
const PRIZE_FIRE_COST := 0.7       # damage your ships do to her from there
const DMG_SCALE := 1.7            # every ship's firepower (the other knob)
const HEAVY_TOUGH := 1.3           # ships guarding a heavy world: reinforced hulls
const HP_SCALE := 1.0              # every hull and shield (one knob for battle length)
const FLAG_TOUGH := 1.5            # flagships: half as tough again
const SCREEN_RANGE := 700.0        # escorts this close shield their flagship
const SCREEN_PER := 0.15           # damage kept off the flagship per escort (max 60%)

## Elbow room (Casper, v0.30: "I want the ships in the space battle to stay
## further apart... sometimes it's too close and it becomes way too
## cluttered"). Ships ease apart until they have SPACING map units between
## them for every point of size (two Venators: about 340, a little under a
## Venator's length). Ships of opposite sides may close to SPACING_FOES of
## that. The smaller ship gives way; stations and wrecks don't move at all.
const SPACING := 150.0
const SPACING_FOES := 0.7
const SQ_SPACING := 135.0       # squadrons of the same side keep this far apart
const PUSH_SPEED := 3.5         # how fast crowded ships ease apart (map units a second)

## Ship classes. dph = damage per hour. cls: fighter, small, medium, capital,
## station. hp: hardpoints (see HP). Tuned so a fight runs 1-2 hours against
## loose defences, 2-3 against medium and up to 6 against heavy ones.
const SHIPS := {
	# Republic
	"venator":   {"name": "Venator", "cls": "capital", "hull": 12000, "shield": 6000, "dph": 3000, "range": 700, "speed": 2.5, "size": 1.3, "track": 0.3,
		"hp": ["shield", "hangar", "guns", "guns", "engines", "bridge"]},
	"command":   {"name": "Command ship", "cls": "capital", "hull": 15000, "shield": 8000, "dph": 2400, "range": 800, "speed": 2.0, "size": 1.5, "track": 0.3,
		"hp": ["shield", "guns", "guns", "engines", "bridge"]},
	"frigate":   {"name": "Frigate", "cls": "medium", "hull": 4500, "shield": 1800, "dph": 1500, "range": 600, "speed": 4.0, "size": 0.6, "track": 0.55,
		"hp": ["shield", "guns", "engines", "bridge"]},
	"mixoo":     {"name": "Frigate", "cls": "medium", "hull": 3200, "shield": 1200, "dph": 1000, "range": 550, "speed": 5.0, "size": 0.55, "rescue": true, "track": 0.55,
		"hp": ["shield", "guns", "engines", "bridge"]},
	"shuttle":   {"name": "Shuttle", "cls": "small", "hull": 1200, "shield": 500, "dph": 300, "range": 450, "speed": 7.0, "size": 0.4},
	"dropship":  {"name": "Dropship", "cls": "small", "hull": 2400, "shield": 900, "dph": 300, "range": 400, "speed": 5.0, "size": 0.6, "rescue": true},
	# Squadrons: one unit is a whole cluster. craft = how many fly in it; hull
	# and dph are for the full cluster. dogfight / strike = damage against
	# fighters / against ships. Bombers hit big ships 2.5x and through shields.
	"arc170":    {"name": "ARC-170 squadron", "cls": "fighter", "hull": 800, "shield": 0, "dph": 760, "range": 260, "speed": 14.0, "size": 0.18, "fighter": true, "craft": 4, "dogfight": 1.1, "strike": 0.8},
	"v19":       {"name": "V-19 Torrent squadron", "cls": "fighter", "hull": 600, "shield": 0, "dph": 620, "range": 240, "speed": 16.0, "size": 0.16, "fighter": true, "craft": 6, "dogfight": 1.5, "strike": 0.5},
	"vwing":     {"name": "V-wing squadron", "cls": "fighter", "hull": 560, "shield": 0, "dph": 660, "range": 230, "speed": 18.0, "size": 0.14, "fighter": true, "craft": 8, "dogfight": 1.75, "strike": 0.35},
	"ywing":     {"name": "Y-wing bomber squadron", "cls": "fighter", "hull": 960, "shield": 0, "dph": 480, "range": 240, "speed": 9.0, "size": 0.2, "fighter": true, "bomber": true, "craft": 4, "dogfight": 0.5},
	"battery":   {"name": "Orbital battery", "cls": "station", "hull": 4000, "shield": 1500, "dph": 900, "range": 800, "speed": 0.0, "size": 0.5, "track": 1.0},
	# Orbital defences (part 4): either side can have them, none of them move.
	# pieces = a cluster that loses one model at a time (like a squadron's
	# craft). track = how well its guns follow fighters. ion = strips shields
	# only. relay = the fire-control satellite. ion_gun = the planetary cannon.
	"platform":  {"name": "Gun platform", "cls": "station", "hull": 9000, "shield": 3500, "dph": 2100, "range": 850, "speed": 0.0, "size": 0.55, "track": 0.3},
	"sat":       {"name": "Defence satellites", "cls": "station", "hull": 3000, "shield": 0, "dph": 1100, "range": 520, "speed": 0.0, "size": 0.34, "pieces": 3, "track": 0.9},
	"mines":     {"name": "Laser minefield", "cls": "station", "hull": 2400, "shield": 0, "dph": 1500, "range": 330, "speed": 0.0, "size": 0.26, "pieces": 6, "track": 0.5, "mine": true},
	"ionmines":  {"name": "Ion minefield", "cls": "station", "hull": 2000, "shield": 0, "dph": 1500, "range": 380, "speed": 0.0, "size": 0.26, "pieces": 4, "ion": true, "mine": true},
	"comsat":    {"name": "Fire-control relay", "cls": "station", "hull": 1800, "shield": 600, "dph": 0, "range": 0, "speed": 0.0, "size": 0.45, "relay": true},
	"ioncannon": {"name": "Planetary ion cannon", "cls": "station", "hull": 12000, "shield": 0, "dph": 0, "range": 1500, "speed": 0.0, "size": 0.8, "ion_gun": true},
	# Separatists
	"vulture":   {"name": "Vulture droid swarm", "cls": "fighter", "hull": 400, "shield": 0, "dph": 420, "range": 250, "speed": 12.0, "size": 0.16, "fighter": true, "craft": 8, "strike": 0.5},
	"trifighter": {"name": "Tri-fighter wing", "cls": "fighter", "hull": 520, "shield": 0, "dph": 560, "range": 260, "speed": 13.0, "size": 0.18, "fighter": true, "craft": 6, "dogfight": 1.3, "strike": 0.4},
	"hyena":     {"name": "Hyena bomber wing", "cls": "fighter", "hull": 560, "shield": 0, "dph": 380, "range": 240, "speed": 10.0, "size": 0.2, "fighter": true, "bomber": true, "craft": 4, "dogfight": 0.5},
	"gunboat":   {"name": "Droid gunboat", "cls": "small", "hull": 1800, "shield": 500, "dph": 650, "range": 450, "speed": 6.0, "size": 0.42},
	"munificent": {"name": "Munificent frigate", "cls": "medium", "hull": 6000, "shield": 3000, "dph": 1700, "range": 650, "speed": 2.5, "size": 1.0,
		"hp": ["shield", "guns", "engines", "bridge"]},
	"recusant":  {"name": "Recusant destroyer", "cls": "medium", "hull": 7500, "shield": 2500, "dph": 2100, "range": 650, "speed": 2.8, "size": 1.15,
		"hp": ["shield", "guns", "guns", "engines", "bridge"]},
	"providence": {"name": "Providence carrier", "cls": "capital", "hull": 13000, "shield": 6000, "dph": 2600, "range": 750, "speed": 2.0, "size": 1.6,
		"hp": ["shield", "hangar", "guns", "guns", "engines", "bridge"]},
	"subjugator": {"name": "Subjugator heavy cruiser", "cls": "capital", "hull": 24000, "shield": 10000, "dph": 4600, "range": 900, "speed": 1.6, "size": 2.2,
		"hp": ["shield", "guns", "guns", "guns", "engines", "bridge"]},
	"lucrehulk": {"name": "Lucrehulk battleship", "cls": "capital", "hull": 30000, "shield": 12000, "dph": 4200, "range": 850, "speed": 1.4, "size": 2.4,
		"hp": ["shield", "hangar", "hangar", "guns", "guns", "engines", "bridge"]},
	"shieldgen": {"name": "Planetary shield generator", "cls": "station", "hull": 14000, "shield": 0, "dph": 0, "range": 0, "speed": 0.0, "size": 0.9, "objective": true},
	# Hutts and pirates
	"hutt_cruiser": {"name": "Hutt cruiser", "cls": "capital", "hull": 8000, "shield": 3000, "dph": 2000, "range": 650, "speed": 2.2, "size": 1.2,
		"hp": ["shield", "guns", "engines", "bridge"]},
	"gunship":   {"name": "Cartel gunship", "cls": "small", "hull": 1800, "shield": 400, "dph": 600, "range": 400, "speed": 7.0, "size": 0.45},
	"corsair":   {"name": "Corsair", "cls": "small", "hull": 1800, "shield": 400, "dph": 600, "range": 400, "speed": 7.0, "size": 0.45},
	"pirate_frigate": {"name": "Pirate frigate", "cls": "medium", "hull": 4000, "shield": 1000, "dph": 1300, "range": 550, "speed": 3.5, "size": 0.8,
		"hp": ["shield", "guns", "engines", "bridge"]},
}

## Hardpoints on medium and capital ships (Casper: "target shields, hangars,
## guns, engines or the bridge on big ships"). frac = share of the hull it
## has as its own health. at = where it sits on the hull (x across, y up,
## z along the ship, in ship lengths; +z is the bow).
const HP := {
	"shield": {"name": "Shield generator", "icon": "hp_shield", "frac": 0.18, "at": [Vector3(0, 0.16, 0.05)],
		"about": "If destroyed: shields gone for good"},
	"hangar": {"name": "Hangar bay", "icon": "hp_hangar", "frac": 0.15, "at": [Vector3(0, 0.02, 0.28), Vector3(0, 0.02, 0.0)],
		"about": "If destroyed: no more fighters"},
	"guns": {"name": "Turbolaser battery", "icon": "hp_guns", "frac": 0.14, "at": [Vector3(-0.22, 0.06, 0.08), Vector3(0.22, 0.06, 0.08), Vector3(0, 0.08, 0.36)],
		"about": "Each one destroyed: less firepower"},
	"engines": {"name": "Engines", "icon": "hp_engines", "frac": 0.18, "at": [Vector3(0, 0.03, -0.47)],
		"about": "If destroyed: ship can't move"},
	"bridge": {"name": "Bridge", "icon": "hp_bridge", "frac": 0.3, "at": [Vector3(0, 0.22, -0.26)],
		"about": "If destroyed: ship disabled. Flagship: fleet retreats."},
}

## Ships whose guns, engines and bridge are nowhere near the usual places
## (same space as HP.at). SpaceView puts these right where they say.
const HP_SPOTS := {
	"recusant": {
		"guns": [Vector3(0, -0.087, 0.33), Vector3(0.068, -0.044, 0.29), Vector3(-0.068, -0.044, 0.29)],
		"engines": [Vector3(0, 0.065, -0.3)], "bridge": [Vector3(0, 0.006, 0.414)], "shield": [Vector3(0, 0.082, -0.01)],
	},
}

## Squadrons a carrier can ready (Casper, v0.23): pick one, pay supplies, the
## deck crews "cook" it (pilots to their ships, fuelling, arming) and it
## launches as one cluster. prep = seconds on the deck. needs = the module
## the carrier must have fitted.
const SQUADRONS := {
	"arc170": {"short": "ARC-170", "role": "Heavy fighter", "supplies": 8, "prep": 600.0,
		"about": "Craft: 4. All-round, tail gunners."},
	"v19": {"short": "V-19 Torrent", "role": "Interceptor", "supplies": 5, "prep": 360.0,
		"about": "Craft: 6. Cheap, fast to ready. Strong vs fighters, weak vs ships."},
	"vwing": {"short": "V-wing", "role": "Fast interceptor", "supplies": 7, "prep": 480.0,
		"about": "Craft: 8. Fastest. Best vs fighters, very weak vs big ships."},
	"ywing": {"short": "Y-wing", "role": "Bomber", "supplies": 12, "prep": 900.0, "needs": "bomber_bay",
		"about": "Craft: 4. Torpedoes: x2.5 vs big ships, half ignores shields. Weak vs fighters."},
	"vulture": {"short": "Vulture", "role": "Droid fighter", "supplies": 0, "prep": 540.0, "about": "Craft: 8 droid fighters"},
	"trifighter": {"short": "Tri-fighter", "role": "Droid interceptor", "supplies": 0, "prep": 660.0, "about": "Craft: 6 droid interceptors. Target: squadrons."},
	"hyena": {"short": "Hyena", "role": "Droid bomber", "supplies": 0, "prep": 840.0, "about": "Craft: 4 droid bombers. Torpedoes ignore shields."},
}
## Ships with a flight deck. bays = squadrons in space (or on the deck) at
## once; types = what they can ready; ready = the flight that starts on the
## deck for free; reserve = squadrons the enemy has to send, all told.
const CARRIERS := {
	"venator": {"bays": 3, "types": ["arc170", "v19", "vwing", "ywing"], "ready": "arc170"},
	"command": {"bays": 1, "types": ["v19", "vwing"]},
	"providence": {"bays": 3, "types": ["vulture", "vulture", "trifighter", "hyena"], "ready": "vulture", "reserve": 5},
	"lucrehulk": {"bays": 5, "types": ["vulture", "vulture", "trifighter", "hyena", "hyena"], "ready": "vulture", "reserve": 10},
}
const DOCK_RANGE := 70.0           # a squadron this close to its carrier lands
## How well each class of ship tracks fighters with its guns: big turbolasers
## can't follow them, gunboats and corvettes can. Point defence (the flak
## ability) makes it four times better. A ship with its own "track" in SHIPS
## uses that instead: Republic warships and orbital batteries carry proper
## point-defence crews (v0.30, after droid swarms proved near unkillable).
const TRACKING := {"capital": 0.15, "station": 0.3, "medium": 0.3, "small": 0.9}
## AUTO pulls a badly hurt ship out of the line at this much hull, and your
## last big ship in an attack sooner still, taking the fleet with her: a
## beaten fleet that gets away can be repaired, a dead one can't.
const PULL_OUT := 0.15
const PULL_OUT_LAST := 0.3
## Hunker's read on a siege before it starts (see `odds`): your fleet's
## weight over theirs. Set from the balance sim.
const ODDS_GOOD := 1.0
const ODDS_EVEN := 0.8
const ODDS_BAD := 0.6
const SQ_REFUND := 0.5             # supplies back for a squadron you stand down (by craft left)
const SQ_NAMES := ["Blue", "Gold", "Red", "Green", "Grey", "Amber", "Cobalt", "Lancer", "Talon", "Ember", "Javelin", "Kestrel"]
## A carrier's own squadron (Casper, v0.23.1): it keeps its name from battle
## to battle and earns ranks. Each rank is worth this much firepower and
## toughness; a full roster of your own Pilot clones is worth WING_PILOTS more.
const WING_RANKS := [[0, "Green"], [6, "Blooded"], [15, "Veteran"], [30, "Ace"]]
const WING_RANK_BONUS := 0.12
const WING_PILOTS := 0.25
const WING_NAMES := ["Dawn", "Ember", "Lantern", "Kestrel", "Vanguard", "Tempest", "Halo", "Corsair", "Anvil", "Wraith"]
## A squadron that makes Ace earns a callsign (Casper, v0.26). Made up.
const WING_CALLSIGNS := ["Stormcrows", "Nightjars", "Sunhawks", "Last Word", "Longshots", "Gravediggers", "Lucky Sevens",
	"Hellions", "Wolfpack", "Lamplighters", "Ironsides", "Firebrands"]

## The most squadrons the Separatists keep in the air at once.
const SQ_CAP := 12
const AUTO_BUDGETS := [0, 30, 60, 120]   # supplies AUTO may spend on squadrons in one battle

var g   # the Game autoload

func _init(game) -> void:
	g = game


# ================================================================ classes

static func stats(kind: String) -> Dictionary:
	return SHIPS.get(kind, SHIPS.munificent)


static func cls_of(kind: String) -> String:
	return String(stats(kind).get("cls", "medium"))


## Frigates and capital ships: the ones with hardpoints that can be crippled.
static func is_big(kind: String) -> bool:
	return cls_of(kind) in ["medium", "capital"]


static func is_station(kind: String) -> bool:
	return cls_of(kind) == "station"


## Where hardpoint i of a ship sits on its hull (ship lengths, +z = bow).
static func hp_local(u: Dictionary, i: int) -> Vector3:
	var hps: Array = u.get("hps", [])
	if i < 0 or i >= hps.size():
		return Vector3.ZERO
	var k: String = hps[i].k
	var nth := 0
	for j in i:
		if hps[j].k == k:
			nth += 1
	var spots: Array = HP_SPOTS.get(u.kind, {}).get(k, HP[k].at)
	return spots[mini(nth, spots.size() - 1)]


# ================================================================ starting

func _unit(side: String, kind: String, pos: Vector2, extra := {}) -> Dictionary:
	var s := stats(kind)
	var u := {
		"id": g.next_space_id(), "side": side, "kind": kind, "name": s.name, "cls": cls_of(kind),
		"hull": float(s.hull) * HP_SCALE, "max_hull": float(s.hull) * HP_SCALE, "shield": float(s.shield) * HP_SCALE, "max_shield": float(s.shield) * HP_SCALE,
		"dph": float(s.dph) * DMG_SCALE, "range": float(s.range), "speed": float(s.speed),
		"pos": pos, "order": {"type": "attack"}, "target": -1, "gone": false,
	}
	var hps := []
	for k in s.get("hp", []):
		hps.append({"k": k, "hp": 0.0, "max": 0.0})
	u.hps = hps
	if s.get("objective", false):
		u.objective = true
	if s.has("craft"):
		u.craft_max = int(s.craft)
	if s.has("pieces"):
		u.pieces_max = int(s.pieces)
	u.merge(extra, true)
	_rescale(u)
	return u


## Hardpoint health follows the hull (after veterancy or plating changes it).
func _rescale(u: Dictionary) -> void:
	for h in u.get("hps", []):
		h.max = float(u.max_hull) * float(HP[h.k].frac)
		h.hp = h.max


## An enemy ship with its crew's experience: veterans hit harder, last longer
## and unlock more abilities (Galaxy.SHIP_ABILITIES). Hutt crews start blooded.
func _enemy_unit(side: String, kind: String, pos: Vector2, xp: int, extra := {}) -> Dictionary:
	var u := _unit(side, kind, pos, extra)
	var lvl := Galaxy.enemy_level(xp)
	if side == g.HUTT:
		lvl = mini(4, lvl + 1)
	lvl = mini(4, lvl + int(extra.get("vet", 0)))   # an old-hand admiral's crews
	u.xp = xp
	u.rep_level = lvl
	u.dph *= 1.0 + 0.12 * lvl
	u.max_hull *= 1.0 + 0.10 * lvl
	if u.get("flag", false):
		u.max_hull *= FLAG_TOUGH
		u.max_shield *= FLAG_TOUGH
	if u.get("heavy", false):
		u.max_hull *= HEAVY_TOUGH
		u.max_shield *= HEAVY_TOUGH
	u.shield = u.max_shield
	u.hull = u.max_hull
	_rescale(u)
	if lvl > 0 and not u.has("story"):
		u.name = "%s %s" % [Galaxy.ENEMY_RANKS[lvl], u.name]
	if u.get("flag", false):
		u.name = "Flagship · " + String(u.name)
	_fit_hangar(u)
	return u


## Your ships at a world (or one ship, for a pirate jump) become battle units.
func _republic_units(armies: Array, top: bool, formation := "line", layout := {}) -> Array:
	var out := []
	var ships := armies.filter(func(a): return a.get("ship", "") != "")
	# Biggest ships take the front slots of the formation.
	ships.sort_custom(func(x, y): return stats(x.ship).size > stats(y.ship).size)
	var slots := Galaxy.formation_slots(formation, ships.size())
	var anchor := Vector2(MAP.x * 0.5, 300.0) if top else Vector2(MAP.x * 0.5, 1450.0)
	var i := 0
	for a in ships:
		var kind: String = a.get("ship", "")
		var off: Vector2 = slots[i]
		# Slot offsets point "back" with -y; the attacker faces down the map (+y).
		var pos := anchor + (Vector2(off.x, -off.y) if not top else off)
		if layout.has(str(a.id)):
			pos = layout[str(a.id)]
		pos = pos.clamp(Vector2(60, 60), MAP - Vector2(60, 60))
		var u := _unit(g.REPUBLIC, kind, pos, {"army_id": a.id, "name": a.name,
			"rep_level": g.ship_rep_level(a), "doctrine": a.get("doctrine", "nearest")})
		u.dph *= 1.0 + 0.15 * g.ship_rep_level(a)
		# What her modules do (part 3): flat bonuses now, the rest is read
		# from u.fx when she fires and when she's hit.
		var fx: Dictionary = g.ship_fx(a)
		u.dph *= 1.0 + float(fx.get("dmg", 0.0))
		u.max_hull *= 1.0 + float(fx.get("hull", 0.0))
		u.max_shield *= maxf(0.2, 1.0 + float(fx.get("shield", 0.0)))
		if not fx.is_empty():
			u.fx = fx
		_rescale(u)
		u.hull = minf(float(a.get("hull", u.max_hull)), u.max_hull)
		u.shield = minf(float(a.get("shield", u.max_shield)), u.max_shield)
		if stats(kind).get("rescue", false) or g.ship_has(a, "recovery"):
			u.rescue = true
		if a.get("fault", false):
			u.fault = {"in": Emberwake.BLINK_EVERY * randf_range(0.6, 1.0), "out": 0.0, "kept": 0.0}
		_fit_hangar(u, a)
		out.append(u)
		i += 1
	return out


## Enemy ships take their places: small fry out front, frigates behind them,
## capital ships at the back with the flagship guarding the orbit.
## top: they hold the top of the map (when they attack your world).
func _enemy_layout(list: Array, top: bool) -> void:
	var rows := {"fighter": [], "small": [], "medium": [], "capital": []}
	for u in list:
		if is_station(u.kind):
			# A gun platform towed along (the blockade of Anaxes): far off to
			# one side, out of reach of the fight for the middle.
			u.pos = Vector2(MAP.x * 0.5 + 1080.0, MAP.y - 1690.0 if top else 1690.0)
			continue
		rows.get(u.cls, rows.medium).append(u)
	var ys := {"fighter": 1060.0, "small": 1170.0, "medium": 1340.0, "capital": 1610.0}
	var deep := {"fighter": 110.0, "small": 130.0, "medium": 250.0, "capital": 330.0}
	for k in rows:
		var row: Array = rows[k]
		row.sort_custom(func(x, y): return x.get("flag", false) and not y.get("flag", false))
		# Middle out: the first (the flagship, if any) sits in the centre and
		# the rest take turns left and right, each with the room its size
		# needs (v0.30). A row that would run off the map starts a second line.
		var left := 0.0
		var right := 0.0
		var line := 0
		var in_line := 0
		for i in row.size():
			var half: float = float(stats(row[i].kind).size) * SPACING if k != "fighter" else SQ_SPACING * 0.55
			var x := 0.0
			if in_line > 0 and maxf(left, right) + half * 2.0 > MAP.x * 0.5 - 80.0:
				line += 1
				in_line = 0
			if in_line == 0:
				left = half
				right = half
			elif in_line % 2 == 1:
				x = right + half
				right = x + half
			else:
				x = -(left + half)
				left = -x + half
			in_line += 1
			var y: float = ys[k] + line * float(deep[k]) + (in_line % 2) * float(deep[k]) * 0.28 + randf_range(-15, 15)
			if top:
				y = MAP.y - y
			row[i].pos = Vector2(MAP.x * 0.5 + x + randf_range(-20, 20), y).clamp(Vector2(60, 60), MAP - Vector2(60, 60))


## Starts (or joins) the space battle at a world. kind: siege, defence,
## clash, scout, or relief (part 5: you hold the orbit of a world you're
## still taking, and a Separatist fleet arrives to win it back).
func start_at(pid: String, kind: String, only_army: Dictionary = {}) -> Dictionary:
	if g.battles.has(pid):
		return g.battles[pid]
	var p: Dictionary = g.planets[pid]
	var mine: Array = [only_army] if not only_army.is_empty() else g.armies_at(pid, g.REPUBLIC)
	var relief: bool = kind == "relief"
	var defending: bool = p.owner == g.REPUBLIC or p.owner == g.ALLY or relief
	var tier: String = "" if defending else g.defence_tier(pid)
	var b := {"key": pid, "pid": pid, "kind": kind, "label": p.name, "started": g._now(), "last": g._now(),
		"units": [], "pods": [], "reinforce": [], "log": [], "over": "", "planet": true, "sfx": {}, "tier": tier, "auto": true}
	b.terrain = ST.for_world(pid)
	if relief:
		# Your ships, in orbit where the last fight left them. No batteries or
		# platforms: this isn't your world yet. The ground fight goes on below.
		b.units.append_array(_republic_units(mine, false, g.fleet_formation(mine)))
		b.ground_on = true
	elif defending:
		var plan: Dictionary = p.get("defence_plan", {})
		b.units.append_array(_republic_units(mine, false, plan.get("formation", "line"), plan.get("layout", {})))
		for k in g.defence_of(pid) - _venators(mine):
			b.units.append(_unit(g.REPUBLIC, "battery", Vector2(700 + k * 400, 1750), {"doctrine": plan.get("battery_doctrine", "nearest")}))
		for k in mini(g.fighters_at(pid), 6):
			b.units.append(_unit(g.REPUBLIC, "arc170", Vector2(1200 + k * 120, 1550), {"doctrine": "fighters", "name": _squadron_name(b)}))
		b.units.append_array(_orbital_units(pid, g.REPUBLIC))
	else:
		b.units.append_array(_republic_units(mine, true, g.fleet_formation(mine)))
	# The enemy: the world's guard ships, plus any fleets in orbit.
	var theirs := []
	var fleet: Array = p.get("fleet", []) if g.hostile(p.owner) else []
	# Heavy Separatist worlds: a named admiral leads from the flagship.
	var adm: Dictionary = g.admiral_at(pid) if tier == "heavy" and p.owner == g.CIS else {}
	var vet := 1 if adm.get("trait", "") == "veteran" else 0
	for i in fleet.size():
		var e: Dictionary = fleet[i]
		var u := _enemy_unit(p.owner, e.kind, Vector2.ZERO, int(e.get("xp", 0)), {"planet_slot": i, "flag": e.get("flag", false), "heavy": tier == "heavy", "vet": vet})
		u.hull = minf(float(e.get("hull", u.max_hull)), u.max_hull)
		theirs.append(u)
	for a in g.enemies_at(pid):
		for i in a.get("ships", []).size():
			var e: Dictionary = a.ships[i]
			var extra := {"army_id": a.id, "ship_slot": i, "flag": e.get("flag", false)}
			if e.has("story"):
				# Hunker's Emberwake (v0.52): she has a name, never runs, and
				# stays in one piece when she's beaten.
				extra.story = String(e.story)
				extra.name = String(e.get("ship_name", "Emberwake"))
			var u := _enemy_unit(a.faction, e.kind, Vector2.ZERO, int(e.get("xp", 0)), extra)
			u.hull = minf(float(e.get("hull", u.max_hull)), u.max_hull)
			if u.has("story") and u.has("hangar"):
				# Droid fighters off a stolen Venator's deck.
				u.hangar = {"bays": 2, "queue": [{"kind": "vulture", "left": 0.0, "prep": 1.0, "paid": 0, "free": true}], "rate": 1.0,
					"bomber": true, "reserve": 3, "types": ["vulture", "vulture", "trifighter"]}
			theirs.append(u)
	_enemy_layout(theirs, defending)
	b.units.append_array(theirs)
	if not defending and g.hostile(p.owner) and p.get("planet_shield", false):
		b.units.append(_unit(p.owner, "shieldgen", SHIELD_POS, {"name": "Planetary shield"}))
	if not defending and p.owner == g.CIS:
		b.units.append_array(_orbital_units(pid, p.owner))
	# Heavy worlds call for help once the fight is on.
	if tier == "heavy":
		b.reinforce.append({"at": g._now() + 5400.0, "kind": "recusant", "side": p.owner})
		b.reinforce.append({"at": g._now() + 5400.0, "kind": "vulture", "side": p.owner})
		b.reinforce.append({"at": g._now() + 5400.0, "kind": "trifighter", "side": p.owner})
	if g.intel_level(pid) >= 100:
		for u in b.units:
			if u.side == g.REPUBLIC:
				u.dph *= 1.15   # full scouting intel: you know their weak spots
	b.rep_top = not defending
	b.v = 23
	_setup_goals(b, defending)
	_log(b, "Battle begins over %s." % p.name)
	if relief:
		_log(b, "Separatist relief fleet in orbit. Hold the orbit for the ground troops.")
	if tier != "":
		_log(b, "%s: %s" % [DT.info(tier).name, DT.info(tier).about])
	if not b.terrain.is_empty():
		_log(b, "Charts show: %s." % ST.describe(b.terrain).to_lower())
	_apply_admiral(b, adm)
	_tag_waves(b, defending)
	Emberwake.opening(b)
	Soi.allies(b)
	g.battles[pid] = b
	return b


## Who came with whom (v0.46.3; Casper): the ships of one fleet move are a
## "wave", and a ship that came on her own is a wave of one. The battle's
## opening cutscene shows wave 0, the biggest, and every other wave gets a
## cutscene of its own (CineShots.wave_scenes). Ships on station when the
## enemy arrives (`together`) are all wave 0.
func _tag_waves(b: Dictionary, together: bool) -> void:
	var groups := {}
	for u in b.units:
		if u.side != g.REPUBLIC or not u.has("army_id"):
			continue
		var a: Dictionary = g.army_by_id(u.army_id)
		var group := "all"
		if not together:
			group = ("f%d" % int(a.fleet)) if a.has("fleet") else ("a%d" % int(u.army_id))
		if not groups.has(group):
			groups[group] = []
		groups[group].append(u)
	var order := groups.keys()
	var weight := func(list: Array) -> float:
		var w := 0.0
		for u in list:
			w += 1.0 + float(stats(u.kind).get("size", 0.5))
		return w
	order.sort_custom(func(x, y): return weight.call(groups[x]) > weight.call(groups[y]))
	b.waves = []
	for i in order.size():
		var group := String(order[i])
		for u in groups[group]:
			u.wave = i
		b.waves.append({"id": i, "at": g._now(), "fleet": int(group.substr(1)) if group.begins_with("f") else -1})


## The wave a ship that joins a running battle belongs to: the one her
## fleet-mates opened a moment ago, or a new one.
func _join_wave(b: Dictionary, a: Dictionary) -> int:
	if not b.has("waves"):
		b.waves = [{"id": 0, "at": float(b.get("started", 0.0)), "fleet": -1}]
	var now: float = g._now()
	var fid := int(a.get("fleet", -1))
	var top := 0
	for w in b.waves:
		top = maxi(top, int(w.id))
		if fid != -1 and int(w.get("fleet", -1)) == fid and w.get("joined", false) and absf(now - float(w.at)) < 5.0:
			return int(w.id)
	b.waves.append({"id": top + 1, "at": now, "fleet": fid, "joined": true})
	return top + 1


## A world's orbital defences as battle units (part 4). Yours: whatever is
## built and assembled in its orbit slots, plus a planetary ion cannon on the
## surface. Theirs: what the world's defence tier rolled.
func _orbital_units(pid: String, side: String) -> Array:
	var out := []
	var counts := {}
	var mine: bool = side == g.REPUBLIC
	var tough: float = 1.0 + (OB.ARMOUR if mine and g.lab.has_perk("orb_armour") else 0.0)
	var list: Array = g.orbitals(pid)
	for i in list.size():
		var o: Dictionary = list[i]
		var kind: String = o.get("kind", "")
		if kind == "" or (mine and not g.orbital_ready(o)):
			continue
		var uk: String = OB.info(kind).get("unit", kind)
		var u := _orbital_unit(side, uk, int(counts.get(uk, 0)), tough, {"orb_slot": i})
		counts[uk] = int(counts.get(uk, 0)) + 1
		u.hull = u.max_hull * clampf(float(o.get("hull", 1.0)), 0.05, 1.0)
		out.append(u)
	if mine:
		var slots: Array = g.planets[pid].get("slots", [])
		for i in slots.size():
			if slots[i].get("kind", "") == "ioncannon" and not slots[i].get("broken", false):
				out.append(_orbital_unit(side, "ioncannon", int(counts.get("ioncannon", 0)), tough, {"build_slot": i}))
				counts["ioncannon"] = int(counts.get("ioncannon", 0)) + 1
	return out


func _orbital_unit(side: String, kind: String, n: int, tough: float, extra: Dictionary) -> Dictionary:
	var u := _unit(side, kind, OB.spot(kind, n), extra)
	u.max_hull *= tough
	u.max_shield *= tough
	u.hull = u.max_hull
	u.shield = u.max_shield
	_rescale(u)
	return u


## A throwaway battle from the developer menu: made-up ships against a
## world's tier of defences. Nothing that happens in it is kept.
func start_test(pid: String, rep_kinds: Array, tier: String, terrain := "world") -> Dictionary:
	var key := "test"
	if g.battles.has(key):
		g.battles.erase(key)
	var p: Dictionary = g.planets[pid]
	var b := {"key": key, "pid": pid, "kind": "test", "label": "Test · %s" % p.name, "started": g._now(), "last": g._now(),
		"units": [], "pods": [], "reinforce": [], "log": [], "over": "", "planet": true, "sfx": {}, "tier": tier, "auto": true, "test": true}
	match terrain:
		"world":
			b.terrain = ST.for_world(pid)
		"none":
			b.terrain = []
		"both":
			b.terrain = ST.sample()
		_:
			b.terrain = ST.sample(terrain)
	var slots := Galaxy.formation_slots("line", rep_kinds.size())
	var names := ["Resolute", "Steadfast", "Valiant", "Defiance", "Triumphant", "Vigilance", "Aegis", "Lark"]
	for i in rep_kinds.size():
		var pos: Vector2 = Vector2(MAP.x * 0.5, 300.0) + slots[i]
		var ru := _unit(g.REPUBLIC, rep_kinds[i], pos.clamp(Vector2(60, 60), MAP - Vector2(60, 60)), {"name": names[i % names.size()]})
		_fit_hangar(ru)
		b.units.append(ru)
	var theirs := []
	# A heavy test gets an admiral too (the world's own, or any of them).
	var adm: Dictionary = {}
	if tier == "heavy":
		adm = Admirals.home_of(pid)
		if adm.is_empty():
			adm = Admirals.LIST[randi() % Admirals.LIST.size()]
	var vet := 1 if adm.get("trait", "") == "veteran" else 0
	for e in DT.roll_fleet(tier, pid in Galaxy.cis_core_ids(), pid in Galaxy.STRONGHOLDS):
		theirs.append(_enemy_unit(g.CIS, e.kind, Vector2.ZERO, 0, {"flag": e.get("flag", false), "heavy": tier == "heavy", "vet": vet}))
	_enemy_layout(theirs, false)
	b.units.append_array(theirs)
	if DT.roll_shield(tier):
		b.units.append(_unit(g.CIS, "shieldgen", SHIELD_POS, {"name": "Planetary shield"}))
	var orb_n := {}
	for o in OB.roll_enemy(tier, pid in Galaxy.cis_core_ids(), pid in Galaxy.STRONGHOLDS):
		b.units.append(_orbital_unit(g.CIS, o.kind, int(orb_n.get(o.kind, 0)), 1.0, {}))
		orb_n[o.kind] = int(orb_n.get(o.kind, 0)) + 1
	if tier == "heavy":
		b.reinforce.append({"at": g._now() + 5400.0, "kind": "recusant", "side": g.CIS})
	b.rep_top = true
	b.v = 23
	_setup_goals(b, false)
	_log(b, "Test battle: %s. Nothing is saved. Squadrons: free." % DT.info(tier).name.to_lower())
	_apply_admiral(b, adm)
	g.battles[key] = b
	return b


## Reinforcements: one of your ships drops out of hyperspace into a battle
## that is already running. It arrives at your edge of the map.
func join(b: Dictionary, a: Dictionary) -> void:
	for u in b.units:
		if u.get("army_id", -1) == a.id and u.side == g.REPUBLIC and not u.gone and u.hull > 0.0:
			return   # already fighting here
	var top: bool = b.get("rep_top", b.kind != "defence")
	var fresh := _republic_units([a], top)
	var wave := _join_wave(b, a) if not fresh.is_empty() else 0
	for u in fresh:
		u.pos = Vector2(randf_range(700, 2300), 70.0 if top else 1930.0)
		u.wave = wave
		b.units.append(u)
	if not fresh.is_empty():
		_log(b, "Reinforcements: %s has arrived" % a.name)


func _venators(list: Array) -> int:
	var n := 0
	for a in list:
		if a.get("ship", "") == "venator":
			n += 1
	return n


## Pirates drop one of your ships out of hyperspace.
func start_pirates(a: Dictionary, enc: Dictionary) -> Dictionary:
	var key := "deep_%d" % a.id
	var b := {"key": key, "pid": "", "kind": "pirate", "label": "Deep space near %s" % g.planets[a.planet].name,
		"started": g._now(), "last": g._now(), "units": [], "pods": [], "reinforce": [], "log": [], "over": "",
		"planet": false, "army_id": a.id, "pod_dest": g.nearest_world(a), "sfx": {}, "tier": "", "auto": true}
	b.units.append_array(_republic_units([a], true))
	for i in enc.ships.size():
		b.units.append(_enemy_unit(g.PIRATE, enc.ships[i], Vector2(1000 + i * 350, 1300 + (i % 2) * 120), int(enc.get("xp", 0)), {"flag": i == 0 and enc.ships.size() > 1}))
	b.v = 23
	_setup_goals(b, false)
	_log(b, "%s's raiders incoming" % enc.captain)
	g.battles[key] = b
	return b


# ================================================================ squadrons and flight decks (v0.23)

## Craft still flying in a squadron (0 for anything that isn't one).
static func craft_left(u: Dictionary) -> int:
	var n := int(u.get("craft_max", 0))
	if n <= 0 or float(u.get("max_hull", 0.0)) <= 0.0:
		return 0
	return clampi(ceili(float(u.hull) / float(u.max_hull) * n), 0, n)


static func is_squadron(u: Dictionary) -> bool:
	return int(u.get("craft_max", 0)) > 0


## Satellites and mines come as a cluster too, but one that stays put: it
## loses a piece at a time as its hull goes (0 for anything else).
static func pieces_left(u: Dictionary) -> int:
	var n := int(u.get("pieces_max", 0))
	if n <= 0 or float(u.get("max_hull", 0.0)) <= 0.0:
		return 0
	return clampi(ceili(float(u.hull) / float(u.max_hull) * n), 0, n)


static func is_cluster(u: Dictionary) -> bool:
	return int(u.get("pieces_max", 0)) > 0


static func wing_level(xp: int) -> int:
	var lvl := 0
	for i in WING_RANKS.size():
		if xp >= int(WING_RANKS[i][0]):
			lvl = i
	return lvl


static func wing_rank(xp: int) -> String:
	return WING_RANKS[wing_level(xp)][1]


## A dedicated squadron's name with its callsign: Dawn Squadron "Stormcrows".
static func wing_title(w: Dictionary) -> String:
	var cs := String(w.get("callsign", ""))
	return "%s \"%s\"" % [w.name, cs] if cs != "" else String(w.get("name", ""))


static func is_carrier(kind: String) -> bool:
	return CARRIERS.has(kind)


## Gives a carrier its flight deck. `a` = your ship (its modules count);
## without one (test ships, the enemy) everything is fitted.
func _fit_hangar(u: Dictionary, a: Dictionary = {}) -> void:
	var c: Dictionary = CARRIERS.get(u.kind, {})
	if c.is_empty():
		return
	var h := {"bays": int(c.bays), "queue": [], "rate": 1.0, "bomber": true}
	if c.has("reserve"):
		h.reserve = int(c.reserve)
	if not a.is_empty():
		h.bomber = g.ship_has(a, "bomber_bay")
		h.types = g.fighter_kinds(a)
		if g.ship_has(a, "flight_deck"):
			h.bays += 1
			h.rate = 1.25
		if g.lab.has_perk("deck_crews"):
			h.rate *= 1.15   # research: deck crew drills
		# Her own squadron waits on the deck: no charge, and it keeps its
		# name, rank and pilots between battles.
		var w: Dictionary = g.wing_of(a)
		if not w.is_empty():
			h.queue.append({"kind": String(w.kind), "left": 0.0, "prep": 1.0, "paid": 0, "free": true, "wing": true, "name": w.name})
	elif c.has("ready"):
		# The ship's ready flight: on the deck, no charge.
		h.queue.append({"kind": c.ready, "left": 0.0, "prep": 1.0, "paid": 0, "free": true})
	u.hangar = h


func _squadron_name(b: Dictionary) -> String:
	var n := int(b.get("sq_n", 0))
	b.sq_n = n + 1
	var nm: String = SQ_NAMES[n % SQ_NAMES.size()]
	return "%s Squadron" % nm if n < SQ_NAMES.size() else "%s Squadron %d" % [nm, n / SQ_NAMES.size() + 1]


## Squadrons this carrier has in space right now.
func squadrons_out(b: Dictionary, u: Dictionary) -> Array:
	return b.units.filter(func(x): return int(x.get("carrier", -1)) == int(u.id) and not x.gone and x.hull > 0.0)


## Bays with nothing in them (not out, not on the deck).
func hangar_free(b: Dictionary, u: Dictionary) -> int:
	if not u.has("hangar"):
		return 0
	return int(u.hangar.bays) - squadrons_out(b, u).size() - u.hangar.queue.size()


## The hangar as it is for Hunker's lesson: ARC-170s on loan, and nothing to
## pay for them (Casper: "keep the ARC-170s in the first mission just for
## information purposes and hunker teaching you about it").
func lend_fighters(b: Dictionary) -> void:
	b.loan = true
	for u in b.units:
		if u.side == g.REPUBLIC and u.has("hangar") and u.kind == "venator":
			u.hangar.types = ["arc170"]
			u.hangar.queue = [{"kind": "arc170", "left": 0.0, "prep": 1.0, "paid": 0, "free": true}]


## Has your side unlocked this squadron for this carrier?
func unlocked(u: Dictionary, kind: String) -> bool:
	return u.side != g.REPUBLIC or kind in u.hangar.get("types", CARRIERS[u.kind].types) or (SQUADRONS[kind].has("needs") and g.lab.flies(kind))


## Supplies a squadron costs to ready (nothing in test battles, or on loan).
func squadron_cost(b: Dictionary, u: Dictionary, kind: String) -> int:
	if u.side != g.REPUBLIC or b.get("test", false) or b.get("loan", false):
		return 0
	return int(SQUADRONS.get(kind, {}).get("supplies", 0))


## Why this carrier can't ready that squadron right now ("" = it can).
func squadron_problem(b: Dictionary, u: Dictionary, kind: String) -> String:
	if not u.has("hangar") or not SQUADRONS.has(kind):
		return "No flight deck."
	if u.hull <= 0.0 or u.gone or u.get("crippled", false):
		return "Ship disabled"
	if not can_launch(u):
		return "Hangar destroyed"
	if not kind in CARRIERS.get(u.kind, {}).get("types", []):
		return "%s: wrong ship type" % stats(u.kind).name
	if not unlocked(u, kind):
		return "ARC-170s only (this battle)" if b.get("loan", false) else "Locked. Research: Pte. Vale"
	if SQUADRONS[kind].has("needs") and not u.hangar.get("bomber", false):
		return "Needs: %s (Ships tab)" % Galaxy.module_name(SQUADRONS[kind].needs)
	if hangar_free(b, u) <= 0:
		return "Bays: %d, all in use" % int(u.hangar.bays)
	var cost := squadron_cost(b, u, kind)
	if cost > 0 and g.econ.supplies() < cost:
		return "Needs %d supplies (you have %d)" % [cost, g.econ.supplies()]
	return ""


## Tell a carrier to ready a squadron. Returns "" or why it can't.
func order_squadron(b: Dictionary, u: Dictionary, kind: String) -> String:
	var why := squadron_problem(b, u, kind)
	if why != "":
		return why
	var cost := squadron_cost(b, u, kind)
	if cost > 0:
		g.econ.add_supplies(-cost)
	var prep: float = float(SQUADRONS[kind].prep) / float(u.hangar.get("rate", 1.0))
	u.hangar.queue.append({"kind": kind, "left": prep, "prep": prep, "paid": cost})
	if u.side == g.REPUBLIC:
		_log(b, "%s: preparing %s" % [u.name, _a(stats(kind).name)])
	return ""


static func _a(noun: String) -> String:
	return ("an " if noun.left(1).to_lower() in ["a", "e", "i", "o", "u"] else "a ") + noun


## Stand down a squadron on the deck. One that never flew: all its supplies
## back. One that came home to rearm: half, by the craft it has left.
func cancel_squadron(b: Dictionary, u: Dictionary, i: int) -> int:
	var q: Array = u.get("hangar", {}).get("queue", [])
	if i < 0 or i >= q.size():
		return 0
	var e: Dictionary = q[i]
	q.remove_at(i)
	var back := int(e.get("paid", 0))
	if e.has("craft"):
		back = int(floor(back * SQ_REFUND * float(e.craft) / maxf(1.0, float(stats(e.kind).get("craft", 1)))))
	if back > 0 and not b.get("test", false):
		g.econ.add_supplies(back)
	return back


func _foe_near(b: Dictionary, u: Dictionary, dist: float) -> bool:
	for f in _foes_of(b, u):
		if f.pos.distance_to(u.pos) < dist:
			return true
	return false


## The flight deck at work: the squadron at the head of the queue is readied,
## then launched. The free ready flight waits until the enemy is close.
func _run_hangar(b: Dictionary, u: Dictionary, dt: float) -> void:
	var h: Dictionary = u.hangar
	_hangar_ai(b, u)
	if h.queue.is_empty() or not can_launch(u):
		return
	var e: Dictionary = h.queue[0]
	e.left = maxf(0.0, float(e.left) - dt / float(h.get("slow", 1.0)))
	if float(e.left) > 0.0:
		return
	if e.get("free", false) and not _foe_near(b, u, 1100.0):
		return
	h.queue.remove_at(0)
	_launch_squadron(b, u, e)


func _launch_squadron(b: Dictionary, u: Dictionary, e: Dictionary) -> Dictionary:
	var kind: String = e.kind
	var ours: bool = u.side == g.REPUBLIC
	var down: bool = b.get("rep_top", true) == ours    # which way the enemy is
	var pos: Vector2 = u.pos + Vector2(randf_range(-60, 60), 80.0 if down else -80.0)
	var extra := {"carrier": u.id, "paid": int(e.get("paid", 0)),
		"doctrine": "capitals" if stats(kind).get("bomber", false) else "fighters"}
	var sq: Dictionary
	if ours:
		extra.name = String(e.get("name", _squadron_name(b)))
		sq = _unit(u.side, kind, pos, extra)
		# A famous ship's pilots are better pilots.
		sq.rep_level = int(u.get("rep_level", 0))
		sq.dph *= 1.0 + 0.1 * int(sq.rep_level)
		if e.get("wing", false) and u.has("army_id"):
			_wing_up(b, u, sq)
	else:
		sq = _enemy_unit(u.side, kind, pos, int(u.get("xp", 0)), extra)
	sq.launched = b.last
	if e.has("craft"):
		sq.hull = sq.max_hull * clampf(float(e.craft) / float(sq.craft_max), 0.05, 1.0)
	b.units.append(sq)
	if ours:
		_log(b, "%s launches %s (%s)." % [u.name, sq.name, SQUADRONS[kind].short])
	else:
		_log(b, "%s launches %s." % [u.name, _a(stats(kind).name.to_lower())])
	return sq


## The carrier's own squadron takes off: its rank and the clones flying
## with it make it better than a scratch squadron.
func _wing_up(b: Dictionary, u: Dictionary, sq: Dictionary) -> void:
	var a: Dictionary = g.army_by_id(u.army_id)
	var w: Dictionary = a.get("wing", {})
	if w.is_empty():
		return
	sq.wing = int(u.army_id)
	var lvl := wing_level(int(w.get("xp", 0)))
	var flying: Array = g.wing_pilots(a, true)
	var boost: float = (1.0 + WING_RANK_BONUS * lvl) * (1.0 + WING_PILOTS * minf(1.0, float(flying.size()) / float(sq.craft_max)))
	sq.dph *= boost
	sq.max_hull *= boost
	sq.hull = sq.max_hull
	sq.wing_lvl = lvl
	if String(w.get("callsign", "")) != "":
		sq.callsign = String(w.callsign)
	if not b.has("wings"):
		b.wings = {}
	var key := str(int(u.army_id))
	if not b.wings.has(key):
		b.wings[key] = {"pilots": flying.map(func(t): return int(t.uid)), "kills": 0, "lost": 0}
	sq.wing_pilots = b.wings[key].pilots.size()


## The ship a squadron goes home to: its own carrier, or (if she's gone) the
## nearest friendly flight deck with a free bay.
func _home_carrier(b: Dictionary, u: Dictionary) -> Dictionary:
	var own := unit_by_id(b, int(u.get("carrier", -1)))
	if not own.is_empty() and own.hull > 0.0 and not own.gone and not own.get("crippled", false) and can_launch(own):
		return own
	var decks := alive(b, u.side if u.side == g.REPUBLIC else "enemy").filter(func(c): return c.has("hangar") and can_launch(c) and hangar_free(b, c) > 0)
	return _nearest(u.pos, decks)


## A squadron lands: back on the deck to repair and rearm, then out again.
func _dock(b: Dictionary, u: Dictionary, home: Dictionary) -> void:
	var left := craft_left(u)
	var full := int(u.craft_max)
	u.gone = true
	u.docked = true
	# Lost craft are replaced from the carrier's spares, for supplies (a
	# share of the squadron's price each). AUTO stays inside its budget.
	var fresh := full - left
	var cost := 0
	var per: float = float(SQUADRONS.get(u.kind, {}).get("supplies", 0)) / float(full)
	if b.get("loan", false):
		per = 0.0
	if u.side == g.REPUBLIC and g.lab.has_perk("sar"):
		per *= 0.5   # research: search and rescue flights bring the pilots home
	if u.side == g.REPUBLIC and per > 0.0 and fresh > 0:
		var by_hand: bool = u.order.get("player", false)
		var purse: float = INF
		if not b.get("test", false):
			purse = float(g.econ.supplies())
		if not by_hand:
			purse = minf(purse, float((60 if b.get("test", false) else auto_budget()) - int(b.get("sq_auto", 0))))
		fresh = clampi(int(floor(purse / per)), 0, fresh)
		cost = int(ceil(per * fresh))
		if not by_hand:
			b.sq_auto = int(b.get("sq_auto", 0)) + cost
		if not b.get("test", false):
			g.econ.add_supplies(-cost)
		else:
			cost = 0
	var prep: float = float(SQUADRONS.get(u.kind, {}).get("prep", 600.0)) / float(home.hangar.get("rate", 1.0))
	var rearm: float = clampf(prep * (0.25 + 0.75 * float(full - left) / full), 120.0, prep)
	var entry := {"kind": u.kind, "left": rearm, "prep": rearm, "paid": int(u.get("paid", 0)) + cost,
		"name": u.name, "craft": left + fresh, "rearm": true}
	if u.has("wing"):
		entry.wing = true
		var rec: Dictionary = b.get("wings", {}).get(str(int(u.wing)), {})
		if not rec.is_empty():
			rec.lost = maxi(int(rec.lost), full - left)   # its worst sortie
			u.wing_counted = true
	home.hangar.queue.append(entry)
	if u.side == g.REPUBLIC:
		var add := ""
		if fresh > 0:
			add = " %d replacement craft%s." % [fresh, (" for %d supplies" % cost) if cost > 0 else ""]
		_log(b, "%s landed on %s. Craft: %d of %d.%s Rearming: %s." % [u.name, home.name, left, full, add, g.duration_text(rearm)])


## Supplies back for what's left of a squadron that leaves the fight.
func _refund(b: Dictionary, u: Dictionary) -> int:
	if u.side != g.REPUBLIC or b.get("test", false) or int(u.get("paid", 0)) <= 0:
		return 0
	var back := int(floor(int(u.paid) * SQ_REFUND * float(craft_left(u)) / maxf(1.0, float(u.craft_max))))
	u.paid = 0
	if back > 0:
		g.econ.add_supplies(back)
	return back


## Supplies AUTO may spend on squadrons in one battle (your setting).
func auto_budget() -> int:
	return int(g.eco.get("sq_budget", AUTO_BUDGETS[1]))


## Who decides what to ready: the droid brains for their carriers, and your
## flight officers while AUTO is on (inside the supply budget you set).
func _hangar_ai(b: Dictionary, u: Dictionary) -> void:
	var h: Dictionary = u.hangar
	if b.has("routed") or not h.queue.is_empty() or not can_launch(u) or hangar_free(b, u) <= 0 or u.has("ally"):
		return   # (another regiment's ship has the flights she came with: yours aren't hers to pay for)
	if u.get("crippled", false) or not _foe_near(b, u, 1500.0):
		return
	var types: Array = h.get("types", CARRIERS[u.kind].types)
	if u.side != g.REPUBLIC:
		if int(h.get("reserve", 0)) <= 0:
			return
		# The sky only holds so many swarms at once (and so does the screen).
		if alive(b, u.side).filter(func(f): return is_squadron(f)).size() >= SQ_CAP:
			return
		h.reserve = int(h.reserve) - 1
		var k: String = types[randi() % types.size()]
		var prep: float = float(SQUADRONS[k].prep) / float(h.get("rate", 1.0))
		h.queue.append({"kind": k, "left": prep, "prep": prep, "paid": 0})
		return
	if not _auto(b):
		return
	var budget: int = 60 if b.get("test", false) else auto_budget()
	var spent := int(b.get("sq_auto", 0))
	# What's needed: fighters if theirs outnumber ours, bombers for big
	# ships (with an ordnance bay), otherwise ARC-170s.
	var foe_f := 0
	var foe_big := 0
	for f in alive(b, "enemy"):
		if is_squadron(f):
			foe_f += 1
		elif is_big(f.kind):
			foe_big += 1
	var my_f := 0
	var my_b := 0
	for m in alive(b, g.REPUBLIC):
		if is_squadron(m):
			if stats(m.kind).get("bomber", false):
				my_b += 1
			else:
				my_f += 1
	var want := ["arc170", "v19"]
	if foe_f > my_f:
		want = ["vwing", "v19", "arc170"]
	elif foe_big > 0 and my_b < 2 and h.get("bomber", false):
		want = ["ywing", "arc170", "v19"]
	want.append_array(["arc170", "v19", "vwing"].filter(func(k): return not k in want))   # (whatever you have)
	for k in want:
		if not k in types:
			continue
		var cost: int = int(SQUADRONS[k].supplies)
		if spent + cost > budget:
			continue
		if order_squadron(b, u, k) == "":
			b.sq_auto = spent + cost
			return


# ================================================================ admirals (v0.23)

## A named admiral takes the flagship and bends the battle to their trait.
func _apply_admiral(b: Dictionary, adm: Dictionary) -> void:
	if adm.is_empty():
		return
	var flag := unit_by_id(b, int(b.get("goals", {}).get("flagship", -1)))
	if flag.is_empty():
		return
	var tr: String = adm.trait
	b.admiral = adm.id
	b.adm_trait = tr
	flag.admiral = adm.id
	match tr:
		"iron":
			flag.max_hull *= 1.25
			flag.max_shield *= 1.25
			flag.hull = flag.max_hull
			flag.shield = flag.max_shield
			_rescale(flag)
		"swarm":
			for u in b.units:
				if u.side != g.REPUBLIC and u.has("hangar"):
					u.hangar.rate = 1.4
					u.hangar.reserve = int(u.hangar.get("reserve", 0)) + 3
		"butcher":
			for u in b.units:
				if u.side != g.REPUBLIC:
					u.dph *= 1.15
	var t: Dictionary = Admirals.TRAITS[tr]
	_log(b, "%s commands their fleet. %s: %s" % [adm.name, t.name, t.about])
	_log(b, "%s: \"%s\"" % [adm.short, adm.taunt])
	_apply_grudge(b, adm, flag)


## An admiral who got away from you once has thought about why they lost
## (Casper, v0.23.1): they bring a counter to the way you won.
func _apply_grudge(b: Dictionary, adm: Dictionary, flag: Dictionary) -> void:
	var gr: Dictionary = g.admiral_grudge.get(adm.id, {})
	if gr.is_empty() or b.get("test", false):
		return
	var how: String = gr.get("how", "guns")
	var sid: int = int(b.get("goals", {}).get("shield", -1))
	if how == "shield" and unit_by_id(b, sid).is_empty():
		how = "guns"
	if how == "orbit" and not b.get("goals", {}).has("orbit_need"):
		how = "guns"
	var xp: int = int(flag.get("xp", 0))
	match how:
		"fighters":
			for u in b.units:
				if u.side != g.REPUBLIC and not stats(u.kind).get("fighter", false):
					u.flak_up = true
			for dx in [-140.0, 140.0]:
				b.units.append(_enemy_unit(flag.side, "gunboat", flag.pos + Vector2(dx, 70.0 if b.get("rep_top", true) else -70.0), xp))
		"flagship":
			b.screen_add = 0.2
			b.units.append(_enemy_unit(flag.side, "munificent", flag.pos + Vector2(160.0, 0.0), xp))
		"orbit":
			b.goals.orbit_need = float(b.goals.orbit_need) * 1.5
		"shield":
			var proj := unit_by_id(b, sid)
			proj.max_hull *= 2.0
			proj.hull = proj.max_hull
		_:
			for u in b.units:
				if u.side != g.REPUBLIC and u.max_shield > 0.0:
					u.max_shield *= 1.2
					u.shield = u.max_shield
	b.adm_counter = how
	var c: Dictionary = Admirals.COUNTERS[how]
	_log(b, "Known enemy: %s, last met at %s. %s: %s" % [adm.short, gr.get("at", "another world"), c.name, c.about])


## How you beat them, for an admiral who lives to remember it.
func _won_how(b: Dictionary) -> String:
	var goals: Dictionary = b.get("goals", {})
	if float(b.get("rep_dealt", 0.0)) > 0.0 and float(b.get("sq_dealt", 0.0)) / float(b.rep_dealt) >= 0.3:
		return "fighters"
	if goals.get("orbit_won", false):
		return "orbit"
	if goals.get("shield_down", false):
		return "shield"
	if goals.get("flag_down", false) or goals.get("flag_fled", false):
		return "flagship"
	return "guns"


## You have answered their admiral on the open channel (ThreatCall), or hung up.
func answer(b: Dictionary, kind: String) -> void:
	var flag: Array = b.units.filter(func(u): return u.has("admiral") and u.hull > 0.0 and not u.gone)
	Parley.give(b, kind, flag[0] if not flag.is_empty() else {})


static func _middle(list: Array, none: Vector2) -> Vector2:
	return none if list.is_empty() else list.reduce(func(s, u): return s + u.pos, Vector2.ZERO) / list.size()


func admiral_of(b: Dictionary) -> Dictionary:
	return Admirals.by_id(String(b.get("admiral", "")))


# ================================================================ win goals

## Any one of these wins the space stage (Casper): kill their flagship, hold
## orbit, or drop the planet's shield. When they attack one of your worlds,
## they win by holding your orbit; you win by breaking their flagship.
func _setup_goals(b: Dictionary, defending: bool) -> void:
	var flag := {}
	for u in b.units:
		if u.side != g.REPUBLIC and u.get("flag", false):
			flag = u
	if flag.is_empty():
		# No flagged ship: the biggest frigate or capital leads (if any).
		for u in b.units:
			if u.side != g.REPUBLIC and is_big(u.kind) and (flag.is_empty() or stats(u.kind).size > stats(flag.kind).size):
				flag = u
		if not flag.is_empty():
			flag.flag = true
			flag.name = "Flagship · " + String(flag.name)
	var goals := {"flagship": flag.get("id", -1), "attacker": "enemy" if defending else g.REPUBLIC}
	if b.get("planet", false):
		goals.orbit = 0.0
		goals.orbit_need = DT.hold_seconds(b.get("tier", "")) if not defending else 2400.0
	for u in b.units:
		if u.kind == "shieldgen":
			goals.shield = u.id
	b.goals = goals


func _in_orbit(u: Dictionary) -> bool:
	return u.pos.distance_to(ORBIT_POS) <= ORBIT_R


## Ships that count for holding orbit: anything but fighters (stations count
## for the side that owns the world: your batteries keep their orbit contested).
func _holds(u: Dictionary) -> bool:
	return cls_of(u.kind) != "fighter" and u.kind != "shieldgen" and u.kind != "ioncannon"


func _check_goals(b: Dictionary, dt: float) -> void:
	var goals: Dictionary = b.get("goals", {})
	if goals.is_empty() or b.has("routed"):
		return
	var fid: int = int(goals.get("flagship", -1))
	if fid != -1:
		var f := unit_by_id(b, fid)
		if f.is_empty() or f.hull <= 0.0 or f.get("crippled", false) or (f.gone and not f.get("escaped", false)):
			goals.flag_down = true
			var how := "crippled" if f.get("crippled", false) else "destroyed"
			var adm := admiral_of(b)
			if not adm.is_empty():
				_log(b, "%s: \"%s\"" % [adm.short, adm.down])
			_rout(b, "enemy", "%s: disabled. The droid fleet is retreating." % f.name if f.has("story") else "Flagship destroyed: %s. The %s fleet is retreating." % [how, "droid" if f.get("side", "") == g.CIS else "enemy"])
			_radio(b, "ember_down" if f.has("story") else "flagship_down")
			return
		if f.gone and f.get("escaped", false):
			# Their flagship ran: the rest lose heart and follow it out.
			goals.flag_fled = true
			var adm2 := admiral_of(b)
			_rout(b, "enemy", "%s has fled. Enemy fleet retreating." % (adm2.name if not adm2.is_empty() else "Their flagship"))
			_radio(b, "flagship_down")
			return
	if goals.has("orbit"):
		var attacker: String = goals.attacker
		var a_in := false
		var d_in := false
		for u in alive(b):
			if not _holds(u) or not _in_orbit(u):
				continue
			if _same(u.side, attacker):
				a_in = true
			else:
				d_in = true
		goals.contested = a_in and d_in
		goals.holding = a_in and not d_in
		if a_in and not d_in:
			goals.orbit = float(goals.orbit) + dt
		elif d_in and not a_in:
			goals.orbit = maxf(0.0, float(goals.orbit) - dt * 0.5)
		if float(goals.orbit) >= float(goals.orbit_need):
			goals.orbit_won = true
			if attacker == g.REPUBLIC:
				_rout(b, "enemy", "Orbit secured: %s. Enemy fleet retreating." % b.label)
				_radio(b, "orbit_held")
			else:
				_rout(b, g.REPUBLIC, "Orbit lost. Enemy landing in progress.")
			return
	var sid: int = int(goals.get("shield", -1))
	if sid != -1:
		var s := unit_by_id(b, sid)
		if s.is_empty() or s.hull <= 0.0:
			goals.shield_down = true
			_rout(b, "enemy", "Planetary shield down. Landing: open. Enemy fleet retreating.")
			_radio(b, "shield_down")


## Your team calls a won goal over the radio (not in test battles).
func _radio(b: Dictionary, kind: String) -> void:
	if b.get("test", false):
		return
	var text: String = b.log[0].text if not b.log.is_empty() else ""
	g._log(text, kind, {"planet": b.label})


## One side gives up: every ship it has left jumps out over the next minute
## or so (stations stay behind). The other side has won.
func _rout(b: Dictionary, side: String, why: String) -> void:
	b.routed = "enemy" if side != g.REPUBLIC else g.REPUBLIC
	_log(b, why)
	for u in alive(b, side):
		if speed_of(u) <= 0.0 and is_station(u.kind):
			continue
		if u.has("story"):
			continue   # the Emberwake fights on: her captain has nowhere to run
		u.jump_at = b.last + randf_range(10.0, 75.0)
		u.order = {"type": "retreat"}


# ================================================================ running

## A battle lasts a quarter of an hour at the very most, in real minutes on
## your clock (Casper: "these space battles take too long, lets make them last
## a maximum of 15 minutes"). Most are over in three to eight. One that runs
## long speeds up by itself, however slow the war is set, and at LIMIT the
## side that is losing breaks off. A paused battle doesn't count.
const LIMIT := 14.0 * 60.0
## [real seconds into the battle, game seconds a second it runs at, at least].
const PACE := [[240.0, 0.0], [360.0, 40.0], [600.0, 40.0], [720.0, 70.0]]


## `real` seconds of fighting have gone by. war: the war's clock moved too, at
## `rate`; the battles keep their own lead on it when they run without it, or
## faster.
func count_time(real: float, rate: float, war: bool) -> void:
	for b in g.battles.values():
		b.real = float(b.get("real", 0.0)) + real
		if b.get("test", false) or b.get("tutorial", false):
			continue   # (on their own clock: advance_all)
		b.lead = float(b.get("lead", 0.0)) + real * (pace_of(b, rate) - (rate if war else 0.0))


## Game seconds this battle runs through in a real second.
func pace_of(b: Dictionary, rate := -1.0) -> float:
	if b.get("test", false):
		return float(b.get("speed", 1.0))
	if rate < 0.0:
		rate = float(g.SPEEDS[g.speed])
	if b.get("tutorial", false):
		rate = float(b.get("speed", 1.0))
	var real: float = float(b.get("real", 0.0))
	var least := 0.0
	for i in PACE.size():
		if real >= float(PACE[i][0]):
			least = float(PACE[i][1])
			if i + 1 < PACE.size():
				least = lerpf(least, float(PACE[i + 1][1]), (real - float(PACE[i][0])) / (float(PACE[i + 1][0]) - float(PACE[i][0])))
	return maxf(rate, minf(least, 70.0))


## Has the battle sped up by itself, past the speed you picked?
func hurried(b: Dictionary) -> bool:
	return not b.get("test", false) and not b.get("tutorial", false) and pace_of(b) > float(g.SPEEDS[g.speed]) + 1.0


## About how long is left, in real seconds at the speed it runs at.
func real_left(b: Dictionary) -> float:
	var left := time_left(b) / maxf(1.0, pace_of(b))
	if not b.get("test", false):
		left = minf(left, LIMIT + 20.0 - float(b.get("real", 0.0)))
	return maxf(0.0, left)


## "About 4 min left".
func left_text(b: Dictionary) -> String:
	var left := real_left(b)
	return "Nearly done" if left < 45.0 or b.has("routed") else "About %d min left" % maxi(1, roundi(left / 60.0))


## Some seconds of this battle's time as you'll live them: "25 s", "2 min".
func real_text(b: Dictionary, sec: float) -> String:
	var s := sec / maxf(1.0, pace_of(b))
	return "%d s" % maxi(1, ceili(s)) if s < 90.0 else "%d min" % roundi(s / 60.0)


## The quarter of an hour is up: whoever is worse off breaks off.
func _time_up(b: Dictionary) -> void:
	var worth := [0.0, 0.0]
	for i in 2:
		var hp := 0.0
		var guns := 0.0
		for u in alive(b, g.REPUBLIC if i == 0 else "enemy"):
			hp += u.hull + u.shield
			guns += dph_of(u)
		worth[i] = sqrt(hp * guns)
	b.timed_out = true
	b.reinforce.clear()
	if worth[0] >= worth[1] * 0.8:
		_rout(b, "enemy", "Enemy fleet retreating")
		for u in alive(b, "enemy"):
			if u.has("story"):
				# (The Emberwake never runs: she's out of fight, and adrift.)
				_cripple(b, u, "%s: disabled, adrift" % u.name)
	else:
		_rout(b, g.REPUBLIC, "Out of ammunition. Fleet retreating.")


## Runs every battle forward to `until` (unix time), in chunks.
func advance_all(until: float) -> void:
	for key in g.battles.keys():
		var b: Dictionary = g.battles[key]
		if int(b.get("v", 0)) < 23:
			migrate(b)
		var goal: float = until + float(b.get("lead", 0.0))
		if b.get("test", false) or b.get("tutorial", false):
			# Developer test battles keep their own clock, and it can run
			# faster than the war clock (the SPEED button on the battle map).
			# So does the space tutorial over Anaxes (Prologue).
			# On real seconds of play, not the war's clock (v0.48).
			var now_real: float = g.play_secs
			var seen: float = float(b.get("seen", now_real))
			var real := maxf(0.0, now_real - seen)
			if b.get("tutorial", false):
				# About five minutes on screen, however you play it: Hunker
				# winds the clock up once it runs long (Prologue.space_speed),
				# unless you have set the SPEED button yourself.
				var was: float = float(b.get("tut_real", 0.0))
				b.tut_real = was + real
				if not b.get("speed_set", false):
					b.speed = Prologue.space_speed(float(b.tut_real))
					if was <= Prologue.SPACE_HURRY and float(b.tut_real) > Prologue.SPACE_HURRY:
						_log(b, "Sgt. Hunker: \"Bit more time manipulation, sir. Let's wrap this one up.\"")
			goal = float(b.last) + real * pace_of(b)
			b.seen = maxf(seen, now_real)
		if float(b.get("real", 0.0)) >= LIMIT and not b.has("routed") and b.over == "" and not b.get("test", false):
			_time_up(b)
		while b.over == "" and b.last < goal:
			var dt := minf(STEP, goal - b.last)
			step(b, dt)
			b.last += dt
		if b.over != "":
			_finish(b)


## Battles saved before v0.23: squadrons become clusters and carriers get
## their flight decks.
func migrate(b: Dictionary) -> void:
	b.v = 23
	for u in b.units:
		if stats(u.kind).has("craft") and not u.has("craft_max"):
			u.craft_max = int(stats(u.kind).craft)
		if is_carrier(u.kind) and not u.has("hangar"):
			_fit_hangar(u, g.army_by_id(u.army_id) if u.has("army_id") and u.side == g.REPUBLIC else {})


## Ships still in the fight: not destroyed, not gone, not crippled.
func alive(b: Dictionary, side: String = "") -> Array:
	return b.units.filter(func(u): return not u.gone and u.hull > 0.0 and not u.get("crippled", false) and (side == "" or _same(u.side, side)))


## What a side still has to fight with: its ships, stations and the
## squadrons based on the planet. Squadrons off a carrier don't count: with
## no deck left to land on, they're finished.
func _ships_left(b: Dictionary, side: String) -> Array:
	var left := alive(b, side).filter(func(u): return not u.has("carrier"))
	# Another regiment's ships (Soi.allies) fight beside yours, not for you:
	# over a world that isn't yours the battle is lost with your last ship.
	if side == g.REPUBLIC and (b.get("rep_top", false) or b.get("kind", "") == "relief") and left.all(func(u): return u.has("ally")):
		return []
	return left


## Crippled ships drifting on the map (boardable wrecks, later).
func wrecks(b: Dictionary) -> Array:
	return b.units.filter(func(u): return not u.gone and u.hull > 0.0 and u.get("crippled", false))


func _same(a: String, b: String) -> bool:
	if b == "enemy":
		return a != g.REPUBLIC
	return a == b


func _foes_of(b: Dictionary, u: Dictionary) -> Array:
	var list := alive(b, "enemy") if u.side == g.REPUBLIC else alive(b, g.REPUBLIC)
	# A ship in a nebula can only be picked out from close by (hardened
	# sensors see twice as far into the gas).
	var sight: float = ST.NEBULA_SIGHT * (2.0 if u.get("fx", {}).has("neb_safe") else 1.0)
	return list.filter(func(f): return not _active(b, f, "ghost") and not (f.get("in_neb", false) and u.pos.distance_to(f.pos) > sight))


## Side-wide effects (coordinate fire, spotting, jamming) live on the battle.
func _side_fx(b: Dictionary, side: String, id: String) -> bool:
	var grp := "rep" if side == g.REPUBLIC else "foe"
	return float(b.get("sfx", {}).get(grp + "_" + id, 0.0)) > b.last


func _set_side_fx(b: Dictionary, side: String, id: String, until: float) -> void:
	if not b.has("sfx"):
		b.sfx = {}
	b.sfx[("rep" if side == g.REPUBLIC else "foe") + "_" + id] = until


# ---- hardpoint effects

## How many hardpoints of a kind the ship has, and how many still work.
func hp_total(u: Dictionary, k: String) -> int:
	return u.get("hps", []).filter(func(h): return h.k == k).size()


func hp_working(u: Dictionary, k: String) -> int:
	return u.get("hps", []).filter(func(h): return h.k == k and h.hp > 0.0).size()


func hp_down(u: Dictionary, k: String) -> bool:
	return hp_working(u, k) < hp_total(u, k)


## Ships that are too close ease apart (v0.30, see SPACING). The smaller
## one gives way more; what can't move (stations, wrecks, a ship with dead
## engines or stunned by an ion cannon) stays put and the other goes round.
## Squadrons only keep clear of their own side's squadrons.
func _separate(b: Dictionary, dt: float) -> void:
	if b.get("no_sep", false):
		return   # (balance sims compare with and without)
	var list: Array = b.units.filter(func(u): return not u.gone and u.hull > 0.0)
	var n := list.size()
	for u in list:
		u.erase("crowded")
	for i in n:
		var a: Dictionary = list[i]
		var a_sq: bool = is_squadron(a)
		var a_size: float = float(stats(a.kind).size)
		for j in range(i + 1, n):
			var c: Dictionary = list[j]
			if is_squadron(c) != a_sq:
				continue   # fighters fly in between the big ships
			var same: bool = (a.side == g.REPUBLIC) == (c.side == g.REPUBLIC)
			var need := SQ_SPACING
			if a_sq:
				if not same:
					continue
			else:
				need = (a_size + float(stats(c.kind).size)) * SPACING * (1.0 if same else SPACING_FOES)
			var d: Vector2 = c.pos - a.pos
			var dist := d.length()
			if dist >= need:
				continue
			var can_a := _can_shift(b, a)
			var can_c := _can_shift(b, c)
			if not can_a and not can_c:
				continue
			var dir: Vector2 = d / dist if dist > 0.5 else Vector2.from_angle(float(int(a.id) * 37 + int(c.id) * 11))
			var push: float = minf(need - dist, PUSH_SPEED * (4.0 if a_sq else 1.0) * dt)
			# The smaller ship gives way more.
			var share_a: float = float(stats(c.kind).size) / maxf(0.01, a_size + float(stats(c.kind).size))
			if not can_c:
				share_a = 1.0
			elif not can_a:
				share_a = 0.0
			if share_a > 0.0:
				a.pos = (a.pos - dir * push * share_a).clamp(Vector2(-80, -80), MAP + Vector2(80, 80))
				a.crowded = true
			if share_a < 1.0:
				c.pos = (c.pos + dir * push * (1.0 - share_a)).clamp(Vector2(-80, -80), MAP + Vector2(80, 80))
				c.crowded = true


func _can_shift(b: Dictionary, u: Dictionary) -> bool:
	return speed_of(u) > 0.0 and float(u.get("ion_until", 0.0)) <= float(b.last) and not u.has("jump_at")


func speed_of(u: Dictionary) -> float:
	if u.get("crippled", false) or (hp_total(u, "engines") > 0 and hp_working(u, "engines") == 0):
		return 0.0
	return float(u.speed)


## Firepower after lost turbolaser batteries (all gone: point-defence only).
func dph_of(u: Dictionary) -> float:
	if is_squadron(u):
		return float(u.dph) * float(craft_left(u)) / float(u.craft_max)
	if is_cluster(u):
		return float(u.dph) * float(pieces_left(u)) / float(u.pieces_max)
	var n := hp_total(u, "guns")
	if n == 0:
		return float(u.dph)
	return float(u.dph) * (1.0 - 0.7 * float(n - hp_working(u, "guns")) / n)


func can_launch(u: Dictionary) -> bool:
	return hp_total(u, "hangar") == 0 or hp_working(u, "hangar") > 0


## Picks a target the way the ship's doctrine says.
func pick_target(u: Dictionary, foes: Array) -> Dictionary:
	if foes.is_empty():
		return {}
	var doctrine: String = u.get("doctrine", "nearest")
	# Objectives (the shield generator) only when told, or when nothing else is left.
	var pool := foes.filter(func(f): return not f.get("objective", false))
	if pool.is_empty():
		pool = foes
	match doctrine:
		"capitals":
			var caps := pool.filter(func(f): return not stats(f.kind).get("fighter", false))
			if not caps.is_empty():
				pool = caps
			if stats(u.kind).get("bomber", false):
				# Bombers: frigates and capital ships are what the torpedoes are for.
				var bigs := pool.filter(func(f): return is_big(f.kind))
				if not bigs.is_empty():
					pool = bigs
		"fighters":
			var fs := pool.filter(func(f): return stats(f.kind).get("fighter", false) or stats(f.kind).size < 0.5)
			if not fs.is_empty():
				pool = fs
	# Don't chase across the whole map: prefer what's within twice our range.
	var near := pool.filter(func(f): return u.pos.distance_to(f.pos) < u.range * 2.0)
	if not near.is_empty() and doctrine != "nearest" and doctrine != "guard":
		pool = near
	match doctrine:
		"strongest":
			var best: Dictionary = pool[0]
			for f in pool:
				if f.hull + f.shield > best.hull + best.shield:
					best = f
			return best
		"weakest":
			var best: Dictionary = pool[0]
			for f in pool:
				if f.hull / f.max_hull < best.hull / best.max_hull:
					best = f
			return best
	return _nearest(u.pos, pool)


func unit_by_id(b: Dictionary, id: int) -> Dictionary:
	for u in b.units:
		if u.id == id:
			return u
	return {}


## Is offline catch-up (or AUTO) running this side's ships?
func _auto(b: Dictionary) -> bool:
	return b.get("auto", true) or g._quiet


func step(b: Dictionary, dt: float) -> void:
	var now: float = b.last + dt
	# Fire-control relays (part 4): a side with one alive hits harder.
	b.relay_rep = false
	b.relay_foe = false
	for u in b.units:
		if u.hull > 0.0 and not u.gone and stats(u.kind).get("relay", false):
			if u.side == g.REPUBLIC:
				b.relay_rep = true
			else:
				b.relay_foe = true
	for r in b.reinforce.duplicate():
		if now >= r.at:
			b.reinforce.erase(r)
			if b.has("routed"):
				continue
			var top: bool = not b.get("rep_top", true)
			var ru := _enemy_unit(r.side, r.kind, Vector2(randf_range(600, 2400), 70.0 if top else 1930.0), 0)
			# (A call of Hunker's may have softened them up on the way in.)
			ru.hull = float(ru.hull) * float(r.get("hull", 1.0))
			ru.shield = float(ru.shield) * float(r.get("shield", 1.0))
			b.units.append(ru)
			_log(b, "Enemy reinforcements: %s" % stats(r.kind).name)
	for u in b.units:
		if u.gone or u.hull <= 0.0:
			continue
		# Routed ships jump out one by one.
		if u.has("jump_at") and now >= float(u.jump_at):
			u.gone = true
			u.escaped = true
			continue
		if u.get("crippled", false):
			# Adrift: tumbling slowly, fires burning.
			u.pos += Vector2(u.get("drift", Vector2.ZERO)) * dt
			u.pos = u.pos.clamp(Vector2(-60, -60), MAP + Vector2(60, 60))
			continue
		if u.has("carrier"):
			# Her carrier jumped out: the squadron lands and goes with her.
			var home := unit_by_id(b, int(u.carrier))
			if not home.is_empty() and home.gone and home.hull > 0.0 and not home.get("docked", false):
				_refund(b, u)
				u.gone = true
				u.docked = true
				continue
		# Ships you ordered away jump out once they've regrouped.
		if u.side == g.REPUBLIC and u.has("army_id"):
			var a: Dictionary = g.army_by_id(u.army_id)
			if a.has("recall") and now >= float(a.recall.at):
				u.gone = true
				u.recalled = true
				a.hull = maxf(1.0, u.hull)
				a.shield = u.shield
				_log(b, "%s: regrouped, jumped out" % u.name)
				g.recall_now(a)
				continue
		if u.has("call_back") and now >= float(u.call_back):
			# Pulled out of the line on a call of Hunker's: back to work.
			u.erase("call_back")
			u.order = {"type": "attack"}
		_auto_abilities(b, u, now)
		if u.has("hangar"):
			_run_hangar(b, u, dt)
		if Parley.busy(b, u):
			# Your answer has it thinking: it sits there, or looks behind it.
			u.firing = false
			if speed_of(u) > 0.0:
				Flanks.turn(u, u.pos, {"pos": u.pos * 2.0 - _middle(alive(b, g.REPUBLIC), u.pos)} if Parley.looks_back(b) else {}, dt)
			continue
		var was: Vector2 = u.pos
		_act(b, u, dt)
		if float(u.get("ion_until", 0.0)) <= now and speed_of(u) > 0.0:
			Flanks.turn(u, was, unit_by_id(b, int(u.get("target", -1))) if u.get("firing", false) else {}, dt)
	_separate(b, dt)
	if not b.has("routed"):
		_commander_rep(b, now)
		_commander_foe(b, now)
		_run_calls(b, now)
	_move_pods(b, dt)
	_check_goals(b, dt)
	if b.has("routed"):
		var left := alive(b, b.routed).filter(func(u): return speed_of(u) > 0.0 or not is_station(u.kind))
		if left.is_empty():
			b.over = g.REPUBLIC if b.routed != g.REPUBLIC else "enemy"
	elif _ships_left(b, g.REPUBLIC).is_empty():
		b.over = "enemy"
	elif _ships_left(b, "enemy").is_empty() and b.reinforce.all(func(r): return r.get("skip_if_won", false)):
		# (Ships still on their way that only come for a fight in progress
		# find an empty field and jump straight back out.)
		b.over = g.REPUBLIC


func _act(b: Dictionary, u: Dictionary, dt: float) -> void:
	# Where she is (part 4): in the rocks, in the gas, or hit by an ion bolt.
	var terr: Array = b.get("terrain", [])
	var mods: Dictionary = u.get("fx", {})
	u.in_rock = not terr.is_empty() and ST.at(terr, u.pos, "asteroids")
	u.in_neb = not terr.is_empty() and ST.at(terr, u.pos, "nebula")
	var stunned: bool = float(u.get("ion_until", 0.0)) > b.last
	# Hunker's Emberwake: her port shields fail every now and then.
	if u.has("fault") and Emberwake.blink(u, dt):
		_log(b, "%s: port shields down for %s" % [u.name, real_text(b, Emberwake.BLINK_FOR)])
		if u.side != g.REPUBLIC and not u.fault.has("said"):
			u.fault.said = true
			_radio(b, "ember_blink")
	# Shields come back slowly (much faster with power diverted to them),
	# never once the shield generator is gone.
	if u.get("no_shield", false) or Emberwake.dark(u):
		u.shield = 0.0
	elif not stunned:
		var regen := 0.32 if _active(b, u, "shields") else 0.08
		if u.side != g.REPUBLIC and b.get("adm_trait", "") == "iron":
			regen *= 2.0
		regen *= float(mods.get("regen", 1.0))   # shield regenerators, power routing
		regen *= _ev(b, u, "regen")
		if u.in_neb:
			regen *= ST.NEBULA_REGEN_SAFE if mods.has("neb_safe") else ST.NEBULA_REGEN
		u.shield = minf(u.max_shield, u.shield + u.max_shield * regen / 3600.0 * dt)
	# The rocks chew a big hull (never to death): navigation deflectors stop it.
	if u.in_rock and is_big(u.kind) and not mods.has("rock_safe") and u.hull > u.max_hull * ST.ROCK_FLOOR:
		u.hull = maxf(u.max_hull * ST.ROCK_FLOOR, u.hull - u.max_hull * ST.ROCK_DMG * dt / 60.0)
		if not u.get("rock_warned", false):
			u.rock_warned = true
			_log(b, "%s: in asteroids, hull damage" % u.name)
	if stunned:
		u.firing = false   # an ion bolt: dead in space until her systems restart
		return
	if stats(u.kind).get("ion_gun", false):
		_ion_cannon(b, u)
		return
	# Damage control teams patch the hull while she fights.
	var fix: float = float(u.get("fx", {}).get("repair", 0.0))
	if fix > 0.0 and u.hull > 0.0 and u.hull < u.max_hull and not u.get("crippled", false):
		u.hull = minf(u.max_hull, u.hull + u.max_hull * fix * dt / 60.0)
	var order: Dictionary = u.order
	var foes := _foes_of(b, u)
	if order.type == "dock":
		# Back to the flight deck to repair and rearm.
		var home := _home_carrier(b, u)
		if home.is_empty():
			u.order = {"type": "attack"}
			order = u.order
		else:
			_move_toward(b, u, home.pos, dt)
			if u.pos.distance_to(home.pos) < DOCK_RANGE:
				_dock(b, u, home)
			else:
				_fire(b, u, foes, dt)
			return
	if order.type == "escort":
		# Stay with a ship and jump whatever comes near her.
		var ward := unit_by_id(b, int(order.get("target", u.get("carrier", -1))))
		if ward.is_empty() or ward.hull <= 0.0 or ward.gone:
			u.order = {"type": "attack"}
			order = u.order
		else:
			var threats := foes.filter(func(f): return f.pos.distance_to(ward.pos) < 520.0)
			var t := pick_target(u, threats)
			if t.is_empty():
				var post: Vector2 = ward.pos + Vector2(cos(float(u.id)), sin(float(u.id))) * 110.0
				if u.pos.distance_to(post) > 30.0:
					_move_toward(b, u, post, dt)
			else:
				u.target = t.id
				if u.pos.distance_to(t.pos) > reach(u) * 0.85:
					_move_toward(b, u, t.pos, dt)
			_fire(b, u, foes, dt)
			return
	if order.type == "retreat":
		var top: bool = b.get("rep_top", true) == (u.side == g.REPUBLIC)
		var edge := Vector2(u.pos.x, -60.0 if top else MAP.y + 60.0)
		_move_toward(b, u, edge, dt)
		if u.pos.distance_to(edge) < 20.0 and not u.has("jump_at"):
			u.gone = true
			u.escaped = u.side != g.REPUBLIC
			_log(b, "%s: left the battle" % u.name)
		_fire(b, u, foes, dt)
		return
	if order.type == "rescue" and not b.pods.is_empty():
		var near := _nearest_pod(b, u.pos)
		_move_toward(b, u, near.pos, dt)
		_fire(b, u, foes, dt)
		return
	if order.type == "sweep":
		# Fighting her way there: whatever comes into reach first, then on.
		var prey := unit_by_id(b, u.target)
		if prey.is_empty() or not _stops_for(u, prey) or not foes.has(prey) or u.pos.distance_to(prey.pos) > reach(u):
			prey = pick_target(u, foes.filter(func(f): return _stops_for(u, f) and u.pos.distance_to(f.pos) <= reach(u)))
		if not prey.is_empty():
			u.target = prey.id
			if u.pos.distance_to(prey.pos) > reach(u) * 0.85:
				_move_toward(b, u, prey.pos, dt)
			_fire(b, u, foes, dt)
			return
	if order.type in ["move", "sweep"]:
		_move_toward(b, u, order.point, dt)
		# There, or as near as the ships already there leave room for. A stop
		# with more behind it is only flown past.
		var near := 10.0 if not u.get("crowded", false) else 160.0
		if not order.get("then", []).is_empty():
			near = maxf(near, 70.0)
		if u.pos.distance_to(order.point) < near:
			_next_order(u, {"type": "hold"})
		_fire(b, u, foes, dt)
		return
	# attack / hold / focus
	var target := {}
	if order.type == "focus":
		target = unit_by_id(b, order.target)
		# A crippled ship can still be finished off if you order it (on a route
		# they leave her adrift and fly on; and nobody finishes off the Emberwake).
		if target.is_empty() or target.hull <= 0.0 or target.gone or (target.get("crippled", false) and target.has("story")) \
				or (target.get("crippled", false) and not order.get("then", []).is_empty() and not order.get("finish", false)):
			_next_order(u, {"type": "attack"})
			target = {}
			if u.order.type in ["move", "sweep"]:
				_fire(b, u, foes, dt)
				return
	if target.is_empty():
		var cur := unit_by_id(b, u.target)
		# Stick with a target while it lives (no flip-flopping every step).
		if not cur.is_empty() and cur.hull > 0.0 and not cur.gone and foes.has(cur) and u.get("doctrine", "nearest") != "nearest":
			target = cur
		else:
			target = pick_target(u, foes)
	if target.is_empty():
		u.firing = false
		# Nobody in sight, but they're in the gas somewhere: go and look.
		if order.type == "attack" and u.get("doctrine", "") != "guard" and speed_of(u) > 0.0:
			var hidden := (alive(b, "enemy") if u.side == g.REPUBLIC else alive(b, g.REPUBLIC)).filter(func(f): return f.get("in_neb", false) and not _active(b, f, "ghost"))
			if not hidden.is_empty():
				_move_toward(b, u, _nearest(u.pos, hidden).pos, dt)
		return
	u.target = target.id
	var d: float = u.pos.distance_to(target.pos)
	if order.get("flank", false) and Flanks.weak(target):
		# Round behind her, and stay there.
		if not Flanks.behind(u.pos, target, reach(u)):
			_move_toward(b, u, Flanks.way_round(u.pos, target, reach(u)), dt)
	elif order.type != "hold" and u.get("doctrine", "") != "guard" and d > reach(u) * 0.85:
		_move_toward(b, u, target.pos, dt)
	_fire(b, u, foes, dt)


## She has done what she was told: on to the next stop of her route (v0.68),
## or `rest` when that was the last.
func _next_order(u: Dictionary, rest: Dictionary) -> void:
	var then: Array = u.order.get("then", [])
	if then.is_empty():
		u.order = rest
		return
	var next: Dictionary = then[0]
	next.player = u.order.get("player", false)
	next.then = then.slice(1)
	u.order = next


## Would she stop for this one on her way? Ships shoot at fighters in passing;
## fighters stop for anything.
func _stops_for(u: Dictionary, f: Dictionary) -> bool:
	return f.hull > 0.0 and not f.gone and not f.get("crippled", false) \
			and (stats(u.kind).get("fighter", false) or not stats(f.kind).get("fighter", false))


## How far her guns reach right now: a nebula blinds the sensors (unless
## they're hardened).
func reach(u: Dictionary) -> float:
	if u.get("in_neb", false) and not u.get("fx", {}).has("neb_safe"):
		return float(u.range) * ST.NEBULA_RANGE
	return float(u.range)


## The planetary ion cannon (part 4): every few minutes, one bolt at the
## biggest hostile ship in reach. It does no damage: her shields drop and she
## is dead in space for a minute. Ion-hardened circuits halve both.
func _ion_cannon(b: Dictionary, u: Dictionary) -> void:
	if not u.has("ion_next"):
		u.ion_next = b.last + OB.ION_FIRST
	if b.last < float(u.ion_next) or b.has("routed"):
		return
	var best := {}
	for f in _foes_of(b, u):
		if stats(f.kind).get("fighter", false) or is_station(f.kind) or u.pos.distance_to(f.pos) > float(u.range):
			continue
		if float(f.get("ion_until", 0.0)) > b.last:
			continue
		# The biggest ship in reach; among equals, the one hit longest ago.
		if best.is_empty() or float(f.max_hull) > float(best.max_hull) \
				or (float(f.max_hull) == float(best.max_hull) and float(f.get("ion_until", 0.0)) < float(best.get("ion_until", 0.0))):
			best = f
	if best.is_empty():
		u.ion_next = b.last + 30.0   # nothing in reach: look again shortly
		return
	u.ion_next = b.last + OB.ION_EVERY
	if u.side != g.REPUBLIC and int(b.get("ion_skip", 0)) > 0:
		# "Ride the cycle": Hunker calls the beat and the shot goes wide.
		b.ion_skip = int(b.ion_skip) - 1
		u.ion_shot = {"at": b.last, "target": -1}
		u.last_shot = b.last
		_log(b, "Their ion cannon fires wide. Hunker: \"And jink! %s.\"" % ("last one this battle" if int(b.ion_skip) == 0 else "Beautiful"))
		return
	var hard: bool = best.get("fx", {}).has("ion_hard")
	best.shield = float(best.shield) * OB.ION_HARD if hard else 0.0
	var soft := 1.0
	if u.side != g.REPUBLIC and b.get("ion_soft", false):
		b.erase("ion_soft")
		soft = 0.5
	best.ion_until = b.last + OB.ION_STUN * (OB.ION_HARD if hard else 1.0) * soft
	best.firing = false
	u.ion_shot = {"at": b.last, "target": best.id}
	u.last_shot = b.last
	var whose := "Our" if u.side == g.REPUBLIC else "Their"
	if hard:
		_log(b, "%s ion cannon hit %s. Resisted: 50%%." % [whose, best.name])
	else:
		_log(b, "%s ion cannon hit %s: shields down, disabled 1 minute" % [whose, best.name])


func _fire(b: Dictionary, u: Dictionary, foes: Array, dt: float) -> void:
	if u.get("crippled", false) or float(u.dph) <= 0.0:
		u.firing = false
		return
	var target := unit_by_id(b, u.target)
	var ordered: bool = u.order.get("type", "") == "focus" and int(u.order.get("target", -1)) == int(target.get("id", -2))
	var valid: bool = not target.is_empty() and target.hull > 0.0 and not target.gone and (foes.has(target) or (ordered and target.get("crippled", false)))
	if not valid or u.pos.distance_to(target.pos) > reach(u):
		target = _nearest(u.pos, foes)
		if target.is_empty() or u.pos.distance_to(target.pos) > reach(u):
			u.firing = false
			return
		u.target = target.id
		ordered = false
	u.firing = true
	u.last_shot = b.last
	var dmg: float = dph_of(u) / 3600.0 * dt * randf_range(0.85, 1.15)
	if _active(b, u, "shields"):
		dmg *= 0.7
	if _side_fx(b, u.side, "coordinate"):
		dmg *= 1.25
	if _side_fx(b, u.side, "spot"):
		dmg *= 1.15
	if _side_fx(b, u.side, "jammed"):
		dmg *= 0.7
	if _active(b, u, "broadside"):
		dmg *= 1.6
	if _active(b, target, "evade"):
		dmg *= 0.5
	if _active(b, target, "scan"):
		dmg *= 1.4
	dmg *= _ev(b, u, "out") * _ev(b, target, "in")   # what Hunker's calls left behind
	# Fighters chew up fighters, capital guns struggle to track them.
	var small: bool = stats(target.kind).get("fighter", false)
	var fighter: bool = stats(u.kind).get("fighter", false)
	var sfx: Dictionary = u.get("fx", {})          # the shooter's modules
	var tfx: Dictionary = target.get("fx", {})     # the target's
	if small and not fighter:
		var track: float = float(stats(u.kind).get("track", TRACKING.get(cls_of(u.kind), 0.3)))
		dmg *= minf(1.2, track * 4.0) if _active(b, u, "flak") else track
		if u.get("flak_up", false):
			dmg *= 2.5   # an admiral who has met your fighters before
		dmg *= float(sfx.get("anti_fighter", 1.0))   # flak batteries
	elif small:
		dmg *= float(stats(u.kind).get("dogfight", 1.0))    # fighter against fighter
	elif fighter:
		dmg *= float(stats(u.kind).get("strike", 1.0))      # fighter against a ship
	# Bombers are made for big ships: their torpedoes go through shields.
	var bypass := 0.0
	if stats(u.kind).get("bomber", false) and is_big(target.kind):
		dmg *= 2.5
		bypass = 0.5
	# Aimed at a hardpoint (your order, or a veteran crew's choice).
	var aim := -1
	if ordered:
		aim = int(u.order.get("hp", -1))
	elif int(u.get("aim_at", -1)) == int(target.id):
		aim = int(u.get("aim_hp", -1))
	if aim >= 0 and not stats(u.kind).get("bomber", false):
		dmg *= PRECISION   # (bombers drop their torpedoes right on it)
	if aim >= 0:
		dmg *= 1.0 + float(sfx.get("hp_dmg", 0.0))   # slicer targeting suite
	# Proton torpedo tubes: made for big targets, part of it skips the shields.
	if sfx.has("vs_big") and (is_big(target.kind) or is_station(target.kind)):
		dmg *= 1.0 + float(sfx.vs_big)
		bypass = maxf(bypass, float(sfx.get("bypass", 0.0)))
	if target.get("flag", false):
		dmg *= 1.0 - screen(b, target) * (1.0 - float(sfx.get("pierce", 0.0)))
	# The target's defences: point defence against small craft and mines, ECM against all.
	if fighter or stats(u.kind).get("mine", false):
		dmg *= 1.0 - float(tfx.get("pd", 0.0))
	dmg *= 1.0 - float(tfx.get("ecm", 0.0))
	# Terrain and orbital defences (part 4): rocks get in the way of guns
	# firing into a field from outside, and a fire-control relay sharpens
	# everyone's aim on its side.
	if target.get("in_rock", false) and not u.get("in_rock", false) and not fighter:
		dmg *= 1.0 - ST.ROCK_COVER
	if b.get("relay_rep" if u.side == g.REPUBLIC else "relay_foe", false):
		dmg *= 1.0 + OB.RELAY_BONUS
	dmg *= Parley.worth(b, u)   # what you told their admiral
	dmg *= Flanks.shot(b, u, target)   # in the side or the stern it hurts more
	_hit(b, u, target, dmg, aim, bypass)


## How much of the damage aimed at a flagship its escorts soak up: frigates
## and capital ships close by keep it safe until they're dealt with.
func screen(b: Dictionary, flag: Dictionary) -> float:
	var n := 0
	for f in alive(b, flag.side):
		if f.id != flag.id and is_big(f.kind) and f.pos.distance_to(flag.pos) < SCREEN_RANGE:
			n += 1
	var extra: float = float(b.get("screen_add", 0.0))
	# (Drawn out by what you said, it has left most of that cover behind.)
	var part := Parley.LOOSE if Parley.drawn(b, flag) else 1.0
	if flag.has("admiral") and b.get("adm_trait", "") == "calculating":
		return minf(0.85, 0.2 * n + extra) * part
	return minf(0.6 + extra, SCREEN_PER * n + extra) * part


## Damage lands: shields soak it first, what gets through hits the hull and
## (aimed, or by luck) a hardpoint.
func _hit(b: Dictionary, src: Dictionary, target: Dictionary, dmg: float, aim: int, bypass := 0.0) -> void:
	if target.has("story") and target.get("crippled", false):
		return   # (Hunker called cease fire: the Emberwake is never destroyed)
	if target.get("no_shield", false):
		target.shield = 0.0
	if src.get("side", "") == g.REPUBLIC and prize_fire(target) and not target.get("crippled", false) \
			and target.hull < float(target.max_hull) * PRIZE_FIRE_BELOW:
		dmg *= PRIZE_FIRE_COST   # shooting to cripple, not to kill
	dmg *= Emberwake.open_side(target)      # (Hunker's: her port side is open)
	# Ion cannons strip shields faster: each point of their damage takes off
	# more shield, so less of the volley is wasted on it.
	var ion: float = maxf(1.0, float(src.get("fx", {}).get("vs_shield", 1.0)))
	# Ion mines (part 4) only ever touch shields, three times as fast as guns.
	var ion_only: bool = stats(String(src.get("kind", ""))).get("ion", false)
	if ion_only:
		ion = 3.0
		if target.get("fx", {}).has("ion_hard"):
			dmg *= OB.ION_HARD
	var soak := minf(target.shield / ion, dmg * (1.0 - bypass))
	target.shield = maxf(0.0, target.shield - soak * ion)
	var through := dmg - soak
	if ion_only:
		through = 0.0
	# Credit for the hit goes to the ship (a squadron's goes to its carrier).
	var who := src
	if src.has("carrier"):
		var home := unit_by_id(b, int(src.carrier))
		if not home.is_empty():
			who = home
	var landed: float = minf(dmg, target.hull + soak)
	who.dealt = float(who.get("dealt", 0.0)) + landed
	if src.get("side", "") == g.REPUBLIC:
		# (For an admiral who gets away: how much of this was fighters?)
		b.rep_dealt = float(b.get("rep_dealt", 0.0)) + landed
		if src.has("carrier"):
			b.sq_dealt = float(b.get("sq_dealt", 0.0)) + landed
	if through <= 0.0:
		return
	target.hull -= through
	# The space tutorial (Prologue): your ships take a beating but stay in it.
	var spared: bool = (b.get("tutorial", false) or b.has("floor")) and target.side == g.REPUBLIC and not is_squadron(target)
	if spared:
		target.hull = maxf(target.hull, float(target.max_hull) * Prologue.SPACE_FLOOR)
	if target.hull <= 0.0 and not stats(target.kind).get("fighter", false):
		who.kills = int(who.get("kills", 0)) + 1
	if target.hull <= 0.0 and src.has("wing"):
		var rec: Dictionary = b.get("wings", {}).get(str(int(src.wing)), {})
		if not rec.is_empty():
			rec.kills = int(rec.kills) + 1
	var hps: Array = target.get("hps", []) if not spared else []
	if not hps.is_empty():
		var h := {}
		var guard: float = 1.0 - float(target.get("fx", {}).get("hp_guard", 0.0))   # damage control teams
		if aim >= 0 and aim < hps.size() and hps[aim].hp > 0.0:
			h = hps[aim]
			h.hp -= through * guard
		elif randf() < 0.3:
			var live := hps.filter(func(x): return x.hp > 0.0)
			if not live.is_empty():
				h = live[randi() % live.size()]
				h.hp -= through * 0.6 * guard
		if not h.is_empty() and h.hp <= 0.0:
			h.hp = 0.0
			_hardpoint_down(b, target, h)
	if target.hull <= 0.0:
		target.hull = 0.0
		_downed(b, target)


func _hardpoint_down(b: Dictionary, u: Dictionary, h: Dictionary) -> void:
	var who: String = u.name if u.side != g.REPUBLIC else u.name
	match h.k:
		"shield":
			u.shield = 0.0
			u.no_shield = true
			_log(b, "%s: shield generator destroyed" % who)
		"hangar":
			_log(b, "%s: hangar destroyed" % who)
		"guns":
			_log(b, "%s: turbolaser battery destroyed" % who)
		"engines":
			_log(b, "%s: engines destroyed" % who)
		"bridge":
			if u.hull > 0.0 and not u.get("crippled", false):
				_cripple(b, u, "%s: bridge destroyed, ship disabled" % who)


## Is the "take prizes" order on, and is this a ship it applies to?
func prize_fire(u: Dictionary) -> bool:
	return g.eco.get("prize_fire", false) and u.get("side", "") == g.CIS and g.prize_kind(String(u.get("kind", "")))


## A crippled ship that will be left adrift to be boarded once the battle is
## won: the droid navy's frigates and capital ships, over a world.
func _prize_ok(b: Dictionary, u: Dictionary) -> bool:
	return not b.get("test", false) and String(b.get("pid", "")) != "" and u.side == g.CIS and g.prize_kind(String(u.kind))


## Out of the fight but not destroyed: she drifts slowly with fires burning.
## Separatist wrecks are salvaged after a win (and boardable in a later round).
func _cripple(b: Dictionary, u: Dictionary, why: String) -> void:
	u.crippled = true
	u.firing = false
	u.hull = maxf(u.hull, u.max_hull * 0.04)
	u.shield = 0.0
	u.no_shield = true
	u.order = {"type": "hold"}
	u.drift = Vector2(randf_range(-1, 1), randf_range(-1, 1)).normalized() * 0.6
	_log(b, why)
	if u.side == g.REPUBLIC and u.has("army_id") and g.army_by_id(u.army_id).get("ship", "") == "mixoo":
		u.gone = true
		u.disabled = true
		_log(b, "Mixoo-1: disabled, out of the battle")


## Hull at zero. Big Separatist ships sometimes stay in one piece, adrift.
func _downed(b: Dictionary, u: Dictionary) -> void:
	var odds: float = PRIZE_FIRE_ODDS if prize_fire(u) else WRECK_ODDS
	if b.get("tutorial", false) and String(b.get("lesson", "")) != "defence":
		odds = 1.0   # the space tutorial always leaves her to board
	if u.has("story"):
		odds = 1.0   # the Emberwake is there to be boarded (v0.52)
	if u.side != g.REPUBLIC and is_big(u.kind) and not u.get("crippled", false) and randf() < odds:
		u.hull = u.max_hull * 0.04
		_cripple(b, u, "%s: disabled, adrift" % u.name)
		return
	_destroyed(b, u)


func _destroyed(b: Dictionary, u: Dictionary) -> void:
	u.hull = 0.0
	_log(b, "%s destroyed!" % u.name if u.side != g.REPUBLIC else "We lost %s!" % u.name)
	if u.side != g.REPUBLIC or not u.has("army_id"):
		return
	var a: Dictionary = g.army_by_id(u.army_id)
	if a.is_empty():
		return
	if a.get("ship", "") == "mixoo":
		# Mixoo-1 is too stubborn to die: she limps out with her crew.
		u.hull = 1.0
		u.gone = true
		u.disabled = true
		_log(b, "Mixoo-1: disabled, out of the battle")
		return
	_abandon(b, u, a)


## Everyone aboard scrambles for the escape pods.
func _abandon(b: Dictionary, u: Dictionary, a: Dictionary) -> void:
	for sq in a.squads:
		if sq.troopers.is_empty():
			continue
		b.pods.append({"pos": u.pos + Vector2(randf_range(-40, 40), randf_range(-40, 40)), "squad": sq.name,
			"troopers": sq.troopers.duplicate(), "phase": sq.get("phase", ""), "spare": sq.get("spare", false)})
	if not a.squads.is_empty():
		_log(b, "Escape pods launched: %s" % u.name)
	a.squads = []
	a.lost_in_battle = true


func _nearest(pos: Vector2, list: Array) -> Dictionary:
	var best := {}
	var bd := INF
	for x in list:
		var d: float = pos.distance_to(x.pos)
		if d < bd:
			bd = d
			best = x
	return best


func _nearest_pod(b: Dictionary, pos: Vector2) -> Dictionary:
	return _nearest(pos, b.pods)


func _move_toward(b: Dictionary, u: Dictionary, to: Vector2, dt: float) -> void:
	var sp := speed_of(u)
	if sp <= 0.0:
		return
	# Asteroid fields (part 4): big ships crawl inside one, and swing around
	# it unless that's where they're headed. Navigation deflectors let them
	# cut straight through.
	var terr: Array = b.get("terrain", [])
	if not terr.is_empty() and is_big(u.kind):
		var safe: bool = u.get("fx", {}).has("rock_safe")
		if u.get("in_rock", false):
			sp *= ST.ROCK_SLOW_SAFE if safe else ST.ROCK_SLOW
		elif not safe:
			to = ST.detour(terr, u.pos, to)
	var d: Vector2 = to - u.pos
	var stepv: float = sp * dt
	if d.length() <= stepv:
		u.pos = to
	else:
		u.pos += d.normalized() * stepv
	u.pos = u.pos.clamp(Vector2(-80, -80), MAP + Vector2(80, 80))


## Pods drift towards the planet (or off the map towards the nearest world).
## A ship that can rescue scoops up any pod it gets close to.
func _move_pods(b: Dictionary, dt: float) -> void:
	var dest: Vector2 = PLANET_POS if b.planet else Vector2(MAP.x * 0.5, MAP.y + 200.0)
	for pod in b.pods.duplicate():
		pod.pos += (dest - pod.pos).normalized() * POD_SPEED * dt
		for u in alive(b, g.REPUBLIC):
			if u.get("rescue", false) and u.pos.distance_to(pod.pos) < RESCUE_RANGE:
				var a: Dictionary = g.army_by_id(u.get("army_id", -1))
				if not a.is_empty():
					g.take_squad(a, g.pod_squad(pod))
					b.pods.erase(pod)
					_log(b, "%s: escape pod recovered (%s)" % [u.name, pod.squad])
					break
		if b.pods.has(pod) and pod.pos.distance_to(dest) < 140.0:
			b.pods.erase(pod)
			if not b.get("test", false):
				g.pods_landed(b, pod)


func _log(b: Dictionary, text: String) -> void:
	b.log.push_front({"at": b.last, "text": text})
	if b.log.size() > 40:
		b.log.resize(40)


## Rough guess at how long is left: the quickest of wearing them down,
## breaking their flagship or finishing the hold on orbit.
func time_left(b: Dictionary) -> float:
	var mine := 0.0
	var theirs := 0.0
	var hp_mine := 0.0
	var hp_theirs := 0.0
	for u in alive(b):
		if u.side == g.REPUBLIC:
			mine += dph_of(u)
			hp_mine += u.hull + u.shield
		else:
			theirs += dph_of(u)
			hp_theirs += u.hull + u.shield
	var t1 := hp_theirs / maxf(mine, 1.0)
	var t2 := hp_mine / maxf(theirs, 1.0)
	var best := minf(t1, t2)
	var goals: Dictionary = b.get("goals", {})
	var f := unit_by_id(b, int(goals.get("flagship", -1)))
	if not f.is_empty() and f.hull > 0.0 and not f.get("crippled", false):
		var bridge: float = f.hull
		for h in f.get("hps", []):
			if h.k == "bridge":
				bridge = h.hp
		best = minf(best, (f.shield + bridge) / maxf(mine * 0.45, 1.0) + 0.25)
	var est := best * 3600.0 * 1.3
	if goals.get("holding", false) and goals.get("attacker", "") == g.REPUBLIC:
		est = minf(est, float(goals.orbit_need) - float(goals.orbit))
	return est


# ================================================================ commanders

## AUTO (Casper: "if you press auto it will automatically do all this for
## you"): a commander moves your ships, picks targets and hardpoints. Off,
## your orders stand (ships still shoot what's in range). Offline it's
## always on.
## Fighting weight of one ship for the pre-battle read (see `odds`):
## [toughness, firepower]. Fighters count for what they do to ships.
func _weight(kind: String, hull_frac := 1.0, lvl := 0, flag := false) -> Array:
	var s := stats(kind)
	if s.is_empty():
		return [0.0, 0.0]
	var hp: float = float(s.hull) * (1.0 + 0.1 * lvl) * hull_frac + float(s.shield)
	var dph: float = float(s.dph) * (1.0 + 0.12 * lvl)
	if s.get("fighter", false):
		dph *= float(s.get("strike", 1.0)) * (2.0 if s.get("bomber", false) else 1.0)
	if flag:
		hp *= FLAG_TOUGH
	if s.get("ion", false):
		dph *= 0.4   # ion mines only strip shields
	# A carrier's flights (and half of what it holds in reserve).
	if CARRIERS.has(kind):
		var c: Dictionary = CARRIERS[kind]
		var f := stats(String(c.get("ready", "")))
		if not f.is_empty():
			var n: float = float(c.bays) + float(c.get("reserve", 0)) * 0.5
			hp += float(f.hull) * n
			dph += float(f.dph) * float(f.get("strike", 1.0)) * float(c.bays)
	return [hp, dph]


## A rough read on a siege before it starts (v0.30): the ships you would
## bring against the guard fleet and what the world has in orbit. Returns {}
## when their fleet isn't known, otherwise {ratio, word, text, col}:
## ratio above 1 is in your favour. It is a pilot's guess, not a promise.
func odds(pid: String, ships: Array) -> Dictionary:
	if not g.planets.has(pid) or not g.knows_ships(pid):
		return {}
	var mine := [0.0, 0.0]
	for a in ships:
		var kind: String = a.get("ship", "")
		if kind == "" or stats(kind).is_empty():
			continue
		var fx: Dictionary = g.ship_fx(a)
		var w := _weight(kind, 1.0, 0)
		var full: float = float(stats(kind).hull) * (1.0 + float(fx.get("hull", 0.0)))
		var hull: float = minf(float(a.get("hull", full)), full)
		mine[0] += hull + float(stats(kind).shield) * maxf(0.2, 1.0 + float(fx.get("shield", 0.0))) + (float(w[0]) - float(stats(kind).hull) - float(stats(kind).shield))
		mine[1] += float(w[1]) * (1.0 + 0.15 * g.ship_rep_level(a)) * (1.0 + float(fx.get("dmg", 0.0)))
	for s: Array in Soi.beside(pid):
		var w := _weight(s[0])
		mine[0] += float(w[0])
		mine[1] += float(w[1])
	var foes := [0.0, 0.0]
	var heavy: bool = g.defence_tier(pid) == "heavy"
	for e in g.enemy_ships_at(pid):
		var kind: String = e.get("kind", "")
		var s := stats(kind)
		if s.is_empty():
			continue
		var w := _weight(kind, clampf(float(e.get("hull", s.hull)) / maxf(1.0, float(s.hull)), 0.05, 1.0), Galaxy.enemy_level(int(e.get("xp", 0))), e.get("flag", false))
		foes[0] += float(w[0]) * (HEAVY_TOUGH if heavy and is_big(kind) else 1.0)
		foes[1] += float(w[1])
	var cannon := false
	if g.planets[pid].owner != g.REPUBLIC:
		for o in g.orbitals(pid):
			var uk: String = OB.info(String(o.get("kind", ""))).get("unit", String(o.get("kind", "")))
			if uk == "ioncannon":
				cannon = true
				continue
			var w := _weight(uk, clampf(float(o.get("hull", 1.0)), 0.05, 1.0))
			foes[0] += float(w[0])
			foes[1] += float(w[1])
	var a_pow: float = sqrt(float(mine[0]) * float(mine[1]))
	var b_pow: float = sqrt(float(foes[0]) * float(foes[1])) * (1.1 if cannon else 1.0)
	if a_pow <= 0.0:
		return {}
	var ratio: float = 9.0 if b_pow <= 0.0 else a_pow / b_pow
	var out := {"ratio": ratio}
	if ratio >= ODDS_GOOD:
		out.merge({"word": "Good odds", "col": Color("6fd18b"), "text": "Odds: good"})
	elif ratio >= ODDS_EVEN:
		out.merge({"word": "Even fight", "col": Color("e9b824"), "text": "Odds: even. Expect damage."})
	elif ratio >= ODDS_BAD:
		out.merge({"word": "Outgunned", "col": Color("ff9a3c"), "text": "Odds: bad. Bring more ships."})
	else:
		out.merge({"word": "Badly outgunned", "col": Color("ff5a4a"), "text": "Odds: hopeless"})
	return out


## The attack is lost: every Republic ship that can still move heads for the
## jump point, squadrons back to their decks first.
func _break_off(b: Dictionary, mine: Array, lead: Dictionary) -> void:
	_log(b, "%s: critical, no cover. Fleet: %s" % [lead.name, "leaving orbit" if b.get("kind", "") == "relief" else "retreating"])
	b.broke_off = true
	for u in mine:
		if is_squadron(u):
			if u.has("carrier") and not _home_carrier(b, u).is_empty():
				u.order = {"type": "dock"}
			continue
		if u.has("army_id") or u.has("ally") or b.get("test", false):
			u.order = {"type": "retreat"}


func _commander_rep(b: Dictionary, now: float) -> void:
	if not _auto(b) or now < float(b.get("cmd_rep", 0.0)):
		return
	b.cmd_rep = now + CMD_EVERY
	var goals: Dictionary = b.get("goals", {})
	var mine := alive(b, g.REPUBLIC).filter(func(u): return speed_of(u) > 0.0)
	var foes := alive(b, "enemy")
	if mine.is_empty() or foes.is_empty():
		return
	var flag := unit_by_id(b, int(goals.get("flagship", -1)))
	if not flag.is_empty() and (flag.hull <= 0.0 or flag.get("crippled", false) or flag.gone):
		flag = {}
	var shield_gen := unit_by_id(b, int(goals.get("shield", -1)))
	if not shield_gen.is_empty() and shield_gen.hull <= 0.0:
		shield_gen = {}
	var attacking: bool = goals.get("attacker", "") == g.REPUBLIC
	var big := mine.filter(func(u): return is_big(u.kind))
	for u in mine:
		var o: String = u.order.get("type", "attack")
		if u.order.get("player", false) and o in ["retreat", "rescue", "move", "sweep", "focus", "hold", "dock", "escort"]:
			continue   # an order you gave by hand stands (until it's done)
		if u.has("call_back"):
			continue   # pulled back on a call of Hunker's
		if is_squadron(u):
			# Shot to pieces: back to the deck to repair and rearm.
			# Down to a third of its craft, a squadron heads home. One with your
			# own clones in the cockpits turns back sooner, at half.
			var thin: int = 2 if int(u.get("wing_pilots", 0)) > 0 else 3
			if craft_left(u) * thin <= int(u.craft_max) and u.has("carrier") and not _home_carrier(b, u).is_empty():
				if o != "dock":
					u.order = {"type": "dock"}
				continue
			if stats(u.kind).get("bomber", false):
				# Bombers go for what their carrier is shooting at (or the
				# nearest big ship): shield generator first, then the guns.
				var home := unit_by_id(b, int(u.get("carrier", -1)))
				var prey := unit_by_id(b, int(home.get("target", -1))) if not home.is_empty() else {}
				if prey.is_empty() or prey.hull <= 0.0 or prey.gone or not is_big(prey.kind) or prey.get("crippled", false):
					prey = _nearest(u.pos, foes.filter(func(f): return is_big(f.kind)))
				if not prey.is_empty():
					var at := _hp_index(prey, "shield")
					if at == -1:
						at = _hp_index(prey, "guns")
					u.order = {"type": "focus", "target": prey.id, "hp": at}
					continue
			if o != "attack" and o != "escort":
				u.order = {"type": "attack"}
			continue
		# Badly hurt: pull out before she's lost.
		if u.hull < u.max_hull * PULL_OUT and big.size() > 1 and (u.has("army_id") or u.has("ally")):
			if o != "retreat":
				u.order = {"type": "retreat"}
				_log(b, "%s: critical, falling back" % u.name)
			continue
		# The last big ship of an attack doesn't fight to the death: she
		# breaks off while she can still make the jump, and the fleet goes
		# with her. (Defending a world, she stays: there is nowhere better.)
		# Holding the orbit of a world that isn't yours yet counts as away
		# from home too (a relief battle, part 5).
		if (attacking or b.get("kind", "") == "relief") and is_big(u.kind) and big.size() == 1 and (u.has("army_id") or b.get("test", false)) \
				and u.hull < u.max_hull * PULL_OUT_LAST and not b.get("no_pull_out", false):
			if o != "retreat":
				_break_off(b, mine, u)
			continue
		if not b.pods.is_empty() and u.get("rescue", false):
			u.order = {"type": "rescue"}
			continue
		if is_big(u.kind) and not flag.is_empty():
			# Go for the flagship: its escorts first while they screen it,
			# then guns down its shields and on to the bridge.
			var tgt := flag
			if screen(b, flag) >= 0.3:
				var escorts := foes.filter(func(f): return f.id != flag.id and is_big(f.kind) and f.pos.distance_to(flag.pos) < SCREEN_RANGE)
				if not escorts.is_empty():
					tgt = _nearest(u.pos, escorts)
			var aim := _hp_index(tgt, "bridge")
			u.order = {"type": "focus", "target": tgt.id, "hp": aim, "flank": _goes_round(b, u, tgt)}
			continue
		if attacking and goals.has("orbit"):
			if not shield_gen.is_empty() and goals.get("holding", false):
				u.order = {"type": "focus", "target": shield_gen.id, "hp": -1}
				continue
			if not _in_orbit(u):
				var spot := ORBIT_POS + Vector2(randf_range(-1, 1), randf_range(-1, 1)) * ORBIT_R * 0.5
				u.order = {"type": "move", "point": spot}
				continue
		if o != "attack" and o != "hold":
			u.order = {"type": "attack"}


## Would a captain take her round behind this one? Only something quicker on
## her feet than the prey and in good shape, and only while the prey has her
## bow on somebody else.
func _goes_round(b: Dictionary, u: Dictionary, prey: Dictionary) -> bool:
	if b.get("no_flank", false) or cls_of(u.kind) == "capital" or stats(u.kind).get("fighter", false) or not Flanks.weak(prey):
		return false
	if u.hull < u.max_hull * 0.5 or speed_of(u) <= speed_of(prey):
		return false
	var busy := unit_by_id(b, int(prey.get("target", -1)))
	return prey.get("firing", false) and not busy.is_empty() and busy.id != u.id and not is_squadron(busy)


## The droid admirals: the flagship guards the orbit from the back, the rest
## engage. They push into the orbit zone when you try to take it (or to take
## yours), and veteran crews aim for your guns and engines.
func _commander_foe(b: Dictionary, now: float) -> void:
	if now < float(b.get("cmd_foe", 0.0)):
		return
	b.cmd_foe = now + CMD_EVERY
	var goals: Dictionary = b.get("goals", {})
	var theirs := alive(b, "enemy").filter(func(u): return speed_of(u) > 0.0)
	var mine := alive(b, g.REPUBLIC)
	if theirs.is_empty() or mine.is_empty():
		return
	var attacking: bool = goals.get("attacker", "") != g.REPUBLIC
	var we_hold: bool = goals.get("holding", false) and not attacking
	for u in theirs:
		if u.order.get("type", "") == "retreat":
			continue
		if stats(u.kind).get("fighter", false):
			continue
		# An admiral who values their own skin runs when it turns.
		if u.has("admiral") and b.get("adm_trait", "") == "coward" and u.hull < u.max_hull * 0.35:
			var adm := admiral_of(b)
			u.order = {"type": "retreat"}
			_log(b, "%s: \"%s\"" % [adm.short, adm.down])
			_log(b, "%s: fleeing. Destroy the flagship's engines to stop the fleet." % adm.name)
			continue
		if Parley.drawn(b, u):
			# Drawn out by what you said: it wants your biggest ship.
			var prey: Array = mine.filter(func(f): return is_big(f.kind) and not f.get("crippled", false))
			if not prey.is_empty():
				prey.sort_custom(func(x, y): return x.max_hull > y.max_hull)
				u.doctrine = "nearest"
				if u.order.type != "focus" or not prey.any(func(f): return int(f.id) == int(u.order.target)):
					u.order = {"type": "focus", "target": prey[0].id}
				continue
		# Veterans pick systems to shoot out.
		var lvl := int(u.get("rep_level", 0))
		var t := unit_by_id(b, int(u.get("target", -1)))
		if lvl >= 2 and not t.is_empty() and not t.get("hps", []).is_empty():
			u.aim_at = t.id
			u.aim_hp = _hp_index(t, "engines" if lvl >= 3 and randf() < 0.5 else "guns")
		# Nobody's shot at anything for a while: stop waiting and go find them.
		var idle := now - float(u.get("last_shot", b.started)) > 1200.0
		if u.get("flag", false) and goals.has("orbit") and not attacking and not idle and b.get("adm_trait", "") != "butcher":
			# The flagship hangs back in the orbit zone.
			if not _in_orbit(u):
				u.order = {"type": "move", "point": ORBIT_POS + Vector2(randf_range(-150, 150), 120)}
			elif u.order.type != "hold":
				u.order = {"type": "hold"}
			u.doctrine = "guard"
			continue
		if goals.has("orbit") and (attacking or we_hold) and not _in_orbit(u) and is_big(u.kind) and randf() < 0.6:
			u.order = {"type": "move", "point": ORBIT_POS + Vector2(randf_range(-1, 1), randf_range(-1, 1)) * ORBIT_R * 0.5}
			continue
		if u.order.type == "move" and u.pos.distance_to(u.order.point) < 20.0:
			u.order = {"type": "attack"}
		elif u.order.type in ["attack", "focus"] and b.get("tier", "") in ["medium", "heavy"] and not b.get("tutorial", false) and not u.get("flag", false):
			# Seasoned crews go round whoever is busy with somebody else. (The
			# ones over a loose world haven't learned that yet.)
			u.order = {"type": "focus", "target": t.id, "flank": true} if not t.is_empty() and _goes_round(b, u, t) else {"type": "attack"}
		elif u.order.type == "hold" and (not u.get("flag", false) or idle):
			u.order = {"type": "attack"}
			u.doctrine = "nearest"


func _hp_index(u: Dictionary, k: String) -> int:
	var hps: Array = u.get("hps", [])
	for i in hps.size():
		if hps[i].k == k and hps[i].hp > 0.0:
			return i
	return -1


# ================================================================ Hunker's calls (part 5)
#
# Every 30 to 60 minutes of a battle over a world, Sgt Hunker radios a
# situation with two or three choices (the words are in
# space/hunker_calls.gd). You have ten minutes; after that he takes the safe
# one himself, which is never the best. b.call is the one waiting,
# b.calls_done the ones this battle has had, b.call_log what was decided.

## What a call left behind on this unit or its side, as one multiplier.
## k: "out" (damage dealt), "in" (damage taken), "regen" (shield recharge).
func _ev(b: Dictionary, u: Dictionary, k: String) -> float:
	var m := 1.0
	for e in u.get("ev", []):
		if e.k == k and b.last >= float(e.from) and b.last < float(e.until):
			m *= float(e.v)
	if b.has("ev_side"):
		for e in b.ev_side.get("rep" if u.side == g.REPUBLIC else "foe", []):
			if e.k == k and b.last >= float(e.from) and b.last < float(e.until):
				m *= float(e.v)
	return m


func _ev_add(b: Dictionary, u: Dictionary, k: String, v: float, secs: float, after := 0.0) -> void:
	if not u.has("ev"):
		u.ev = []
	u.ev = u.ev.filter(func(e): return b.last < float(e.until))
	u.ev.append({"k": k, "v": v, "from": b.last + after, "until": b.last + after + secs})


func _ev_side(b: Dictionary, republic: bool, k: String, v: float, secs: float) -> void:
	if not b.has("ev_side"):
		b.ev_side = {"rep": [], "foe": []}
	b.ev_side["rep" if republic else "foe"].append({"k": k, "v": v, "from": b.last, "until": b.last + secs})


## Is a call's effect running on this unit right now? (For the ship card.)
func call_marks(b: Dictionary, u: Dictionary) -> Array:
	var out := []
	var o := _ev(b, u, "out")
	if o <= 0.01:
		out.append("holding fire")
	elif o > 1.02:
		out.append("+%d%% firepower" % roundi((o - 1.0) * 100.0))
	elif o < 0.98:
		out.append("-%d%% firepower" % roundi((1.0 - o) * 100.0))
	var i := _ev(b, u, "in")
	if i > 1.02:
		out.append("taking +%d%%" % roundi((i - 1.0) * 100.0))
	elif i < 0.98:
		out.append("taking -%d%%" % roundi((1.0 - i) * 100.0))
	if u.has("call_back"):
		out.append("pulled back")
	return out


func _run_calls(b: Dictionary, now: float) -> void:
	if not b.get("planet", false) or b.over != "" or b.get("no_calls", false):
		return
	if b.has("call"):
		if now >= float(b.call.until):
			answer_call(b, int(b.call.def), true)
		return
	if not b.has("call_next"):
		# (A battle from an older save gets its first call a little later.)
		b.call_next = maxf(float(b.started) + randf_range(HK.GAP[0], HK.GAP[1]), now + 300.0)
		return
	if now < float(b.call_next):
		return
	var ids: Array = HK.ORDER.duplicate()
	ids.shuffle()
	for id in ids:
		if id in b.get("calls_done", []):
			continue
		if raise_call(b, id):
			return
	b.call_next = now + 600.0   # nothing worth a call right now


## Puts this call on the radio if the battle has what it needs. (The dev
## menu uses this to fire one on demand.)
func raise_call(b: Dictionary, id: String) -> bool:
	if b.has("call") or not HK.CALLS.has(id):
		return false
	var data := _call_data(b, id)
	if data.is_empty():
		return false
	b.call = {"id": id, "data": data, "at": b.last, "until": b.last + HK.ANSWER, "def": int(HK.CALLS[id].def)}
	if not b.has("calls_done"):
		b.calls_done = []
	b.calls_done.append(id)
	b.erase("call_said")
	var title: String = HK.shown(b.call).title
	_log(b, "Hunker needs a decision: %s. Time: 10 minutes." % title)
	if not b.get("test", false):
		g._log("Hunker needs a decision, %s: %s" % [b.label, title], "hunker_call", {"planet": b.label, "title": title})
	if not g._quiet:
		g.hunker_call.emit(String(b.key))
	return true


## The enemy's flagship while it is still in the fight ({} otherwise).
func _flag_alive(b: Dictionary) -> Dictionary:
	var flag := unit_by_id(b, int(b.get("goals", {}).get("flagship", -1)))
	if flag.is_empty() or flag.hull <= 0.0 or flag.gone or flag.get("crippled", false):
		return {}
	return flag


## What a call needs from the battle, with the names its lines use. {} when
## the battle doesn't have it (no squadron flying, nobody hurt, ...).
func _call_data(b: Dictionary, id: String) -> Dictionary:
	var mine := alive(b, g.REPUBLIC)
	var foes := alive(b, "enemy")
	if mine.is_empty() or foes.is_empty():
		return {}
	var test: bool = b.get("test", false)
	var flag := _flag_alive(b)
	var ships := mine.filter(func(u): return not is_squadron(u) and speed_of(u) > 0.0 and (u.has("army_id") or test))
	var bigs := ships.filter(func(u): return is_big(u.kind))
	var sqs := mine.filter(func(u): return is_squadron(u) and craft_left(u) >= 3 and float(u.get("call_away", 0.0)) <= float(b.last))
	sqs.sort_custom(func(x, y): return craft_left(x) > craft_left(y))
	var data := {"planet": String(b.label)}
	if not sqs.is_empty():
		data.sq = String(sqs[0].name)
		data.sq_id = int(sqs[0].id)
	match id:
		"breach":
			var worst := {}
			for u in bigs:
				var f: float = float(u.hull) / float(u.max_hull)
				if f < 0.6 and f > 0.15 and (worst.is_empty() or f < float(worst.hull) / float(worst.max_hull)):
					worst = u
			if worst.is_empty():
				return {}
			data.ship = String(worst.name)
			data.unit = int(worst.id)
		"gap":
			if sqs.is_empty() or flag.is_empty() or _hp_index(flag, "bridge") == -1:
				return {}
			data.foe = "their flagship"
			data.foe_id = int(flag.id)
			data.part = "hangar" if _hp_index(flag, "hangar") != -1 else ("engines" if _hp_index(flag, "engines") != -1 else "guns")
			if _hp_index(flag, String(data.part)) == -1:
				return {}
		"wake":
			# Only the Separatists have a fleet to call on.
			if foes[0].side != g.CIS or b.get("kind", "") == "pirate":
				return {}
			data.side = String(foes[0].side)
			data.kinds = {"loose": ["vulture", "vulture"], "heavy": ["recusant", "trifighter", "vulture"]}.get(String(b.get("tier", "")), ["munificent", "vulture"])
		"tender":
			if foes[0].side != g.CIS or ships.is_empty():
				return {}
			var small: Dictionary = ships[0]
			for u in ships:
				if float(stats(u.kind).size) < float(stats(small.kind).size):
					small = u
			data.ship = String(small.name)
			data.unit = int(small.id)
		"reactor":
			var caps := bigs.filter(func(u): return cls_of(u.kind) == "capital" and not u.get("no_shield", false))
			if caps.is_empty():
				return {}
			var lead: Dictionary = caps[0]
			for u in caps:
				if float(u.hull) > float(lead.hull):
					lead = u
			data.ship = String(lead.name)
			data.unit = int(lead.id)
		"hail":
			if b.get("goals", {}).get("attacker", "") != g.REPUBLIC or flag.is_empty():
				return {}
			var left := 0.0
			var full := 0.0
			for u in b.units:
				if u.side == g.REPUBLIC or stats(u.kind).get("fighter", false) or is_station(u.kind):
					continue
				full += float(u.max_hull)
				if u.hull > 0.0 and not u.gone and not u.get("crippled", false):
					left += float(u.hull)
			if full <= 0.0 or left / full > 0.45:
				return {}
			data.foe = "their flagship"
			data.foe_id = int(flag.id)
		"rocks":
			if sqs.is_empty() or flag.is_empty() or not b.get("terrain", []).any(func(z): return z.kind == "asteroids"):
				return {}
			data.foe = "their flagship"
			data.foe_id = int(flag.id)
		"ion":
			var guns := foes.filter(func(u): return u.kind == "ioncannon")
			if guns.is_empty():
				return {}
			data.gun = int(guns[0].id)
		"ground":
			if not b.get("ground_on", false) or String(b.get("pid", "")) == "" or bigs.is_empty():
				return {}
			# Only while there are droids on the ground left to fight.
			if not b.get("test", false) and not g.enemies_at(String(b.pid)).any(func(a): return g.army_size(a) > 0):
				return {}
			var big: Dictionary = bigs[0]
			for u in bigs:
				if float(u.max_hull) > float(big.max_hull):
					big = u
			data.ship = String(big.name)
			data.unit = int(big.id)
		"wreck":
			var ws := wrecks(b).filter(func(u): return u.side != g.REPUBLIC)
			if ws.is_empty():
				return {}
			data.foe = "the " + String(ws[0].name).replace("Flagship · ", "")
			data.foe_id = int(ws[0].id)
		_:
			return {}
	return data


## Why choice i of the waiting call can't be picked right now ("" if it can).
func call_problem(b: Dictionary, i: int) -> String:
	if not b.has("call"):
		return "No call waiting."
	var c: Dictionary = HK.CALLS[b.call.id]
	if i < 0 or i >= c.opts.size():
		return "No such choice."
	var o: Dictionary = c.opts[i]
	if o.has("supplies") and not b.get("test", false) and g.econ.supplies() < int(o.supplies):
		return "Needs %d supplies (you have %d)" % [int(o.supplies), g.econ.supplies()]
	if o.get("squadron", false):
		var sq := unit_by_id(b, int(b.call.data.get("sq_id", -1)))
		if sq.is_empty() or sq.hull <= 0.0 or sq.gone:
			return "Needs: 1 active squadron"
	return ""


## Your answer to the waiting call (or Hunker's own, at the deadline).
## Returns what he says back.
func answer_call(b: Dictionary, i: int, by_hunker := false) -> String:
	if not b.has("call"):
		return ""
	var call: Dictionary = b.call
	var c: Dictionary = HK.CALLS[call.id]
	if call_problem(b, i) != "":
		i = int(c.def)
	var shown: Dictionary = HK.shown(call)
	b.erase("call")
	b.call_next = float(b.last) + randf_range(HK.GAP[0], HK.GAP[1])
	var say := HK.fill(_call_effect(b, call, i), call.data)
	var label: String = String(shown.opts[i].label).replace("\"", "")
	if by_hunker:
		_log(b, "No answer. Hunker chose: %s" % label)
		if not b.get("test", false):
			g._log("No answer, %s. Hunker chose (%s): %s" % [b.label, String(shown.title).to_lower(), label], "hunker_auto",
				{"planet": b.label, "title": shown.title, "pick": label})
	else:
		_log(b, "Your call: %s" % label)
	_log(b, "Hunker: \"%s\"" % say)
	if not b.has("call_log"):
		b.call_log = []
	b.call_log.append({"title": shown.title, "pick": label, "auto": by_hunker})
	b.call_said = {"title": shown.title, "pick": label, "say": say, "at": b.last, "auto": by_hunker}
	if not g._quiet:
		g.changed.emit()
	return say


## Takes a share of a hardpoint's health (and knocks it out if that's all of it).
func _call_hit_hp(b: Dictionary, u: Dictionary, k: String, share: float) -> void:
	var at := _hp_index(u, k)
	if at == -1:
		return
	var h: Dictionary = u.hps[at]
	h.hp = float(h.hp) - float(h.max) * share
	if h.hp <= 0.0:
		h.hp = 0.0
		_hardpoint_down(b, u, h)


func _call_effect(b: Dictionary, call: Dictionary, i: int) -> String:
	var c: Dictionary = HK.CALLS[call.id]
	var data: Dictionary = call.data
	var say: String = c.opts[i].say
	var test: bool = b.get("test", false)
	var u := unit_by_id(b, int(data.get("unit", -1)))
	var sq := unit_by_id(b, int(data.get("sq_id", -1)))
	var foe := unit_by_id(b, int(data.get("foe_id", -1)))
	var ok := func(x: Dictionary) -> bool: return not x.is_empty() and x.hull > 0.0 and not x.gone
	match String(call.id):
		"breach":
			if not ok.call(u):
				return say
			if i == 0:
				u.hull = minf(float(u.max_hull), float(u.hull) + float(u.max_hull) * 0.15)
				_ev_add(b, u, "out", 0.5, 360.0)
			elif i == 1:
				_ev_add(b, u, "out", 1.25, 360.0)
				if randf() < 1.0 / 3.0:
					var live: Array = u.get("hps", []).filter(func(h): return h.hp > 0.0 and h.k != "bridge")
					if not live.is_empty():
						var h: Dictionary = live[randi() % live.size()]
						h.hp = 0.0
						_hardpoint_down(b, u, h)
						say = "Cloak failed. Details: log."
			else:
				var back: float = 160.0 if b.get("rep_top", true) else MAP.y - 160.0
				u.order = {"type": "move", "point": Vector2(u.pos.x, back)}
				u.call_back = float(b.last) + 300.0
				_ev_add(b, u, "regen", 2.0, 300.0)
		"gap":
			if not ok.call(sq) or not ok.call(foe):
				return say
			if i == 0:
				_call_hit_hp(b, foe, "bridge", 0.25)
				sq.hull = float(sq.hull) * 0.67
			elif i == 1:
				_call_hit_hp(b, foe, String(data.get("part", "guns")), 0.4)
				sq.hull = float(sq.hull) * 0.85
			else:
				for m in alive(b, g.REPUBLIC):
					if is_squadron(m):
						_ev_add(b, m, "in", 0.7, 360.0)
		"wake":
			var at: float = float(b.last) + 480.0
			var extra := {}
			if i == 0:
				if not test:
					g.econ.add_supplies(-int(c.opts[0].supplies))
				at += 1500.0
				extra = {"shield": 0.5}
			elif i == 1:
				extra = {"hull": 0.67}
			else:
				_ev_side(b, true, "out", 1.1, 600.0)
			for kind in data.get("kinds", []):
				var r := {"at": at, "kind": kind, "side": data.side, "skip_if_won": true}
				r.merge(extra)
				b.reinforce.append(r)
		"tender":
			if i == 0:
				if not test:
					g.econ.add_supplies(25)
				if ok.call(u):
					_ev_add(b, u, "out", 0.0, 300.0)
			elif i == 1:
				for f in alive(b, "enemy"):
					if f.has("hangar"):
						f.hangar.slow = 2.0
		"reactor":
			if not ok.call(u):
				return say
			if i == 0:
				_ev_add(b, u, "out", 1.35, 480.0)
				_ev_add(b, u, "out", 0.5, 240.0, 480.0)
			elif i == 1:
				if not u.get("no_shield", false):
					u.shield = maxf(float(u.shield), float(u.max_shield) * 0.7)
				_ev_add(b, u, "out", 0.75, 300.0)
			elif not u.get("no_shield", false):
				u.shield = minf(float(u.max_shield), float(u.shield) + float(u.max_shield) * 0.1)
		"hail":
			if not ok.call(foe):
				return say
			if i == 0:
				b.goals.flag_fled = true
				_rout(b, String(foe.side), "Enemy fleet accepted and left. Orbit: yours.")
			elif i == 1:
				if randf() < 0.5:
					say = c.opts[1].good
					_cripple(b, foe, "%s has surrendered" % foe.name)
				else:
					say = c.opts[1].bad
					_ev_side(b, false, "out", 1.2, 600.0)
		"rocks":
			if i == 0 and ok.call(foe):
				_ev_add(b, foe, "in", 1.3, 360.0)
				if ok.call(sq) and randf() < 0.25:
					sq.hull = maxf(float(sq.max_hull) / float(sq.craft_max), float(sq.hull) - 2.0 * float(sq.max_hull) / float(sq.craft_max))
					say = c.opts[0].bad
		"ion":
			if i == 0:
				b.ion_skip = 3
				_ev_side(b, true, "out", 0.85, 720.0)
			elif i == 1:
				var gun := unit_by_id(b, int(data.get("gun", -1)))
				if ok.call(gun):
					gun.hull = float(gun.hull) - float(gun.max_hull) * 0.35
					if gun.hull <= 0.0:
						gun.hull = 0.0
						_destroyed(b, gun)
				if ok.call(sq):
					sq.hull = float(sq.hull) * 0.75
			else:
				b.ion_soft = true
		"ground":
			var p: Dictionary = g.planets.get(String(b.get("pid", "")), {})
			if i == 0:
				if not test and not p.is_empty():
					p.strike_bonus = int(p.get("strike_bonus", 0)) + 1
				if ok.call(u):
					_ev_add(b, u, "out", 0.0, 240.0)
			elif i == 1:
				if not test and not p.is_empty():
					p.strafe = true
				if ok.call(sq):
					_ev_add(b, sq, "out", 0.0, 480.0)
					_ev_add(b, sq, "in", 0.0, 480.0)
					sq.call_away = float(b.last) + 480.0
		"wreck":
			if i == 0 and not test:
				var near: String = g.nearest_cis_world(String(b.get("pid", "")))
				if near != "":
					var before: int = g.intel_level(near)
					g.scouting[near] = mini(100, before + 30)
					g._intel_reveals(near, before)
					say += " Intel found: %s, now %d%%." % [g.planets[near].name, g.intel_level(near)]
			elif i == 1 and not test:
				g.credits[g.REPUBLIC] += 60
				g.econ.add_supplies(10)
	return say


# ================================================================ wrapping up

func _finish(b: Dictionary) -> void:
	g.battles.erase(b.key)
	var won: bool = b.over == g.REPUBLIC
	if b.get("test", false):
		g.message.emit("Test battle %s." % ("won" if won else "lost"))
		var tr := {"won": won, "lines": []}
		tr.report = BattleReport.space(b, tr)
		g.space_results[b.key] = tr
		g.space_battle_over(b, won)
		return
	# Your ships: keep their damage, lose the destroyed ones.
	for u in b.units:
		if u.side != g.REPUBLIC or not u.has("army_id"):
			continue
		var a: Dictionary = g.army_by_id(u.army_id)
		if a.is_empty():
			continue
		if u.get("crippled", false) and not won and not u.get("disabled", false):
			_abandon(b, u, a)   # left adrift in their space: the crew bails out
		if a.get("lost_in_battle", false):
			g.armies.erase(a)
			continue
		if u.get("recalled", false):
			continue   # already left on your orders
		a.hull = maxf(1.0, u.hull)
		a.shield = u.max_shield
		if a.has("recall"):
			g.recall_now(a)   # was regrouping when the fight ended: off it goes
			continue
		if won and u.hull > 0.0 and not u.get("crippled", false):
			g.ship_rep_gain(a, g.SHIP_REP_WIN if b.kind != "pirate" else 2)
		if u.get("disabled", false) or u.get("crippled", false) or (u.gone and not won):
			g.ship_retreat(a)
	# Squadrons: what's still flying lands (half its supplies back, by craft
	# left, if we won), and anything still on the deck was never spent.
	var sq_back := 0
	for u in b.units:
		if u.side != g.REPUBLIC:
			continue
		if is_squadron(u) and won and not u.gone and u.hull > 0.0:
			sq_back += _refund(b, u)
		if u.has("hangar") and u.hull > 0.0:
			for i in range(u.hangar.queue.size() - 1, -1, -1):
				sq_back += cancel_squadron(b, u, i)
	var result := {"won": won, "label": b.label, "kind": b.kind, "supplies_back": sq_back, "lines": []}
	if sq_back > 0:
		result.lines.append("Squadrons recovered: +%d supplies." % sq_back)
	_award(b, won, result)
	_wings_home(b, won, result)
	_admiral_fate(b, won, result)
	g.space_results[b.key] = result
	# Pods still drifting reach the nearest world.
	for pod in b.pods:
		g.pods_landed(b, pod)
	b.pods.clear()
	RankRules.settle()
	# Separatist wrecks. Frigates and capital ships of the droid navy stay
	# adrift over the world to be boarded (part 6); anything else is stripped
	# by salvage crews on the spot, as before.
	if won:
		var cr := 0
		var sup := 0
		var n := 0
		var adrift := []
		for u in wrecks(b):
			if u.side == g.REPUBLIC:
				continue
			if _prize_ok(b, u):
				var aboard: String = String(b.get("admiral", "")) if u.get("admiral_aboard", false) else ""
				var d: Dictionary = g.add_derelict(b, u, aboard, _won_how(b))
				if b.get("tutorial", false) and String(b.get("lesson", "")) != "defence":
					Prologue.first_prize(d)      # the first boarding: yours to fight
				adrift.append(d)
				continue
			var big: float = stats(u.kind).size
			cr += int(80 * big)
			sup += int(12 * big)
			n += 1
		if n > 0:
			g.credits[g.REPUBLIC] += cr
			g.econ.add_supplies(sup)
			result.salvage = [cr, sup]
			g._report("Salvage: %d wreck%s over %s. +%d credits, +%d supplies." % [n, "" if n == 1 else "s", b.label, cr, sup])
			# Research (salvage analysis): a wreck may give up plans.
			if g.lab.has_perk("salvage") and randf() < minf(0.8, 0.3 * n):
				var found: String = g.lab.salvage_plans()
				if found != "":
					g._report("Plans recovered: %s. Available for every ship." % Galaxy.module_name(found).to_lower(), "schematic_found", {"module": Galaxy.module_name(found).to_lower(), "planet": b.label})
		if not adrift.is_empty():
			var names := []
			for d in adrift:
				names.append(g.prize_title(d))
			var first: bool = adrift.any(func(d): return g.must_board(d))
			result.lines.append(("Adrift, ready to board: %s" % ", ".join(names)) if first else "Adrift, can be boarded for %s: %s" % [g.duration_text(g.PRIZE_SECS), ", ".join(names)])
			result.adrift = adrift.size()
			g._report(("Adrift over %s: %s. Next: board it." if first else "Adrift over %s: %s. Options: board or strip.") % [b.label, ", ".join(names)],
				"prize_first" if first else "prize_adrift", {"ship": names[0], "n": names.size(), "planet": b.label})
			g.prize_adrift.emit(b.pid)
	# The enemy: write back the guard ships and fleets that survived.
	# Surviving enemy crews learn: more if they killed your capital ships.
	var kills := 0
	for u in b.units:
		if u.side == g.REPUBLIC and u.hull <= 0.0 and not stats(u.kind).get("fighter", false):
			kills += 1
	var xp_gain := 3 + 4 * kills + (3 if not won else 0)
	# A station can't run: won on time (LIMIT), theirs is yours to switch off,
	# or it would hold the orbit for ever against ships that guard their spot.
	var lost_station := func(u: Dictionary) -> bool: return won and b.get("timed_out", false) and u.side != g.REPUBLIC and is_station(u.kind)
	if b.pid != "":
		var p: Dictionary = g.planets[b.pid]
		var keep := []
		var fled := []
		for u in b.units:
			if not u.has("planet_slot") or u.hull <= 0.0 or u.get("crippled", false) or lost_station.call(u):
				continue
			var e := {"kind": u.kind, "hull": u.hull, "xp": int(u.get("xp", 0)) + xp_gain}
			if u.get("flag", false):
				e.flag = true
			if u.get("escaped", false) and won:
				fled.append(e)
			else:
				keep.append(e)
		if p.has("fleet"):
			p.fleet = keep
		if not fled.is_empty():
			g.regroup_fleet(b.pid, fled)
		for a in g.enemies_at(b.pid):
			if not a.has("ships"):
				continue
			var left := []
			for u in b.units:
				# (The Emberwake crippled in a fight you lost: they tow her off and patch her up.)
				var kept_story: bool = u.has("story") and not won and u.get("crippled", false)
				if u.get("army_id", -1) == a.id and u.has("ship_slot") and u.hull > 0.0 and not lost_station.call(u) and (kept_story or not u.get("crippled", false)) and not (u.get("escaped", false) and won):
					var e2 := {"kind": u.kind, "hull": u.hull, "xp": int(u.get("xp", 0)) + xp_gain}
					if u.has("story"):
						e2.story = u.story
						e2.ship_name = "Emberwake"
						if kept_story:
							e2.hull = maxf(float(u.hull), float(u.max_hull) * 0.5)
					left.append(e2)
			a.ships = left
			if left.is_empty() and won:
				# Their transports are gone: the droids aboard go down with them.
				g.armies.erase(a)
		g.orbitals_after(b)
	var their: Dictionary = b.get("goals", {})
	if b.kind != "pirate" and not their.get("flag_down", false) and not their.get("flag_fled", false):
		# Their flagship shot down while they were running already: _check_goals had stopped looking.
		var lead := unit_by_id(b, int(their.get("flagship", -1)))
		if not lead.is_empty() and (lead.hull <= 0.0 or lead.get("crippled", false)):
			Directives.on_event("flagship_down", {"planet": b.label})
	result.report = BattleReport.space(b, result)
	g.space_battle_over(b, won)
	if not g._quiet:
		g.space_ended.emit(b.key)



## Ship of the battle (Casper, v0.23): the ship of yours that did the most
## (damage dealt, its squadrons' included, plus the ships it finished) gets
## extra reputation and a mention. Needs at least two of your ships there.
func _award(b: Dictionary, won: bool, result: Dictionary) -> void:
	if not won:
		return
	var total := 0.0
	var best := {}
	var n := 0
	for u in b.units:
		if u.side != g.REPUBLIC or not u.has("army_id") or g.army_by_id(u.army_id).is_empty():
			continue
		n += 1
		var score: float = float(u.get("dealt", 0.0))
		total += score
		if u.hull > 0.0 and (best.is_empty() or score > float(best.get("dealt", 0.0))):
			best = u
	if n < 2 or best.is_empty() or float(best.get("dealt", 0.0)) <= 0.0 or total <= 0.0:
		return
	var a: Dictionary = g.army_by_id(best.army_id)
	var share := int(round(100.0 * float(best.dealt) / total))
	var kills := int(best.get("kills", 0))
	var why := "%d%% of fleet damage" % share
	if kills > 0:
		why += ", ships disabled: %d%s" % [kills, "" if kills == 1 else "s"]
	a.awards = int(a.get("awards", 0)) + 1
	result.award = a.name
	result.lines.append("Ship of the battle: %s (%s). Reputation: +2." % [a.name, why])
	g._report("Ship of the battle, %s: %s, %s" % [b.label, a.name, why], "ship_award", {"ship": a.name, "planet": b.label})
	g.ship_rep_gain(a, 2)


## The carriers' own squadrons after the fight: experience for the squadron
## and its pilots, and the ground rule for anyone who was shot down.
func _wings_home(b: Dictionary, won: bool, result: Dictionary) -> void:
	for key in b.get("wings", {}):
		var a: Dictionary = g.army_by_id(int(key))
		if a.is_empty() or not a.has("wing"):
			continue
		var w: Dictionary = a.wing
		var rec: Dictionary = b.wings[key]
		var last := {}
		for u in b.units:
			if int(u.get("wing", -1)) == int(key):
				last = u
		if last.is_empty():
			continue
		var full: int = int(last.craft_max)
		var left: int = craft_left(last) if last.hull > 0.0 else 0
		if not last.get("wing_counted", false):
			rec.lost = maxi(int(rec.lost), full - left)
		var before := wing_level(int(w.get("xp", 0)))
		if left <= 0:
			# Wiped out: the name lives on, but it's rebuilt around replacements.
			w.xp = int(int(w.get("xp", 0)) * 0.75)
			result.lines.append("%s: destroyed. Rebuilding with new pilots." % w.name)
		else:
			var learnt: int = 1 + (2 if won else 0) + mini(3, int(rec.kills))
			if g.lab.has_perk("aces"):
				learnt = int(ceil(learnt * 1.5))   # research: ace instructors
			w.xp = int(w.get("xp", 0)) + learnt
		w.battles = int(w.get("battles", 0)) + 1
		w.kills = int(w.get("kills", 0)) + int(rec.kills)
		var now := wing_level(int(w.xp))
		if now > before:
			result.lines.append("%s is now %s." % [w.name, WING_RANKS[now][1]])
			g._report("%s (%s): promoted to %s" % [w.name, a.name, WING_RANKS[now][1]], "wing_rank", {"squadron": w.name, "ship": a.name, "rank": WING_RANKS[now][1]})
		var cs: String = g.wing_callsign_check(a)
		if cs != "":
			result.lines.append("%s has earned a callsign: \"%s\"." % [w.name, cs])
		# How likely each of your pilots was among those shot down: everyone
		# if the squadron was wiped out, otherwise a share of its worst sortie
		# (your clones are its best pilots, so they go down less than the rest).
		var shot: float = 1.0 if left <= 0 else 0.6 * clampf(float(rec.lost) / float(maxi(1, full)), 0.0, 1.0)
		result.lines.append_array(g.wing_after(a, rec.pilots, shot, won, b))


## What became of their admiral once the fight is over.
func _admiral_fate(b: Dictionary, won: bool, result: Dictionary) -> void:
	var adm := admiral_of(b)
	if adm.is_empty():
		return
	var f := unit_by_id(b, int(b.get("goals", {}).get("flagship", -1)))
	if f.is_empty():
		return
	if f.hull <= 0.0:
		# Went up with the ship. People sometimes make it to a pod; droids don't.
		if not adm.droid and randf() < 0.4:
			result.lines.append("%s escaped in a pod" % adm.name)
			g.admiral_fate(adm.id, "fled", b, _won_how(b) if won else "")
		else:
			result.lines.append("%s killed with the flagship. Bounty: +%d credits." % [adm.name, Admirals.BOUNTY])
			g.admiral_fate(adm.id, "dead", b)
	elif f.get("crippled", false) and won and _prize_ok(b, f):
		# Still aboard the drifting flagship: yours if a boarding party gets to
		# the bridge before the escape pods are away (part 6).
		f.admiral_aboard = true
		result.lines.append("%s is still aboard the flagship. Board before the pods launch." % adm.name)
	elif f.get("crippled", false) and won:
		var what := "Memory core recovered" if adm.droid else "Taken alive"
		result.lines.append("%s: %s captured on the flagship. +%d credits." % [what, adm.name, Admirals.CAPTURE_BOUNTY])
		g.admiral_fate(adm.id, "captured", b, _won_how(b))
	elif f.get("escaped", false) or b.get("goals", {}).get("flag_fled", false):
		result.lines.append("%s escaped with the flagship" % adm.name)
		g.admiral_fate(adm.id, "fled", b, _won_how(b) if won else "")


# ================================================================ abilities

func _active(b: Dictionary, u: Dictionary, id: String) -> bool:
	return float(u.get("fx", {}).get(id, 0.0)) > b.last


## The abilities this unit can use right now (unlocked by its reputation).
func abilities(u: Dictionary) -> Array:
	var lvl: int = int(u.get("rep_level", 0))
	return Galaxy.abilities_of(u.kind).filter(func(ab): return ab.lvl <= lvl)


func ability_ready(b: Dictionary, u: Dictionary, ab: Dictionary) -> bool:
	return float(u.get("cd", {}).get(ab.id, 0.0)) <= b.last


func ability_wait(b: Dictionary, u: Dictionary, ab: Dictionary) -> float:
	return maxf(0.0, float(u.get("cd", {}).get(ab.id, 0.0)) - b.last)


## Why an ability would do nothing right now, cooled down or not ("" = go on).
func ability_problem(b: Dictionary, u: Dictionary, id: String) -> String:
	match id:
		"scramble":
			if not u.has("hangar") or not can_launch(u):
				return "Hangar destroyed"
			var q: Array = u.hangar.queue
			if q.is_empty():
				return "No fighters aboard" if squadrons_out(b, u).is_empty() else "No squadron waiting in the hangar"
			if float(q[0].left) <= 0.0:
				return "Squadron already launching"
		"ion", "scan":
			var at := unit_by_id(b, int(u.get("target", -1)))
			if (at.is_empty() or at.hull <= 0.0) and pick_target(u, _foes_of(b, u)).is_empty():
				return "No target"
	return ""


## Fire an ability. Returns false if it's locked, still cooling down or of no
## use right now.
func use_ability(b: Dictionary, u: Dictionary, id: String) -> bool:
	var ab := {}
	for x in abilities(u):
		if x.id == id:
			ab = x
	if ab.is_empty() or not ability_ready(b, u, ab) or u.hull <= 0.0 or u.gone or u.get("crippled", false):
		return false
	if ability_problem(b, u, id) != "":
		return false
	var target := unit_by_id(b, u.get("target", -1))
	if id in ["ion", "scan"] and (target.is_empty() or target.hull <= 0.0):
		target = pick_target(u, _foes_of(b, u))
	if not u.has("cd"):
		u.cd = {}
	if not u.has("fx"):
		u.fx = {}
	u.cd[id] = b.last + ab.cd
	if ab.has("dur") and not id in ["coordinate", "spot", "jam", "scan"]:
		u.fx[id] = b.last + ab.dur
	var friends := alive(b, u.side) if u.side == g.REPUBLIC else alive(b, "enemy")
	match id:
		"scramble":
			u.hangar.queue[0].left = 0.0
			_log(b, "%s: all squadrons launching" % u.name)
		"coordinate":
			_set_side_fx(b, u.side, "coordinate", b.last + ab.dur)
			_log(b, "%s: fleet damage +25%%" % u.name)
		"spot":
			_set_side_fx(b, u.side, "spot", b.last + ab.dur)
			_log(b, "%s: spotting for the fleet" % u.name)
		"jam":
			_set_side_fx(b, "enemy" if u.side == g.REPUBLIC else g.REPUBLIC, "jammed", b.last + ab.dur)
			_set_side_fx(b, g.CIS if u.side == g.REPUBLIC else g.REPUBLIC, "jammed", b.last + ab.dur)
			_log(b, "%s: enemy targeting jammed" % u.name)
		"scan":
			if not target.has("fx"):
				target.fx = {}
			target.fx.scan = b.last + ab.dur
			_log(b, "%s: target marked, %s" % [u.name, target.name])
		"ion":
			target.shield *= 0.4
			_log(b, "%s: ion volley on %s" % [u.name, target.name])
		"rally":
			for f in friends:
				if not f.get("no_shield", false):
					f.shield = minf(f.max_shield, f.shield + f.max_shield * 0.3)
			_log(b, "%s: fleet shields restored" % u.name)
		"repairs":
			for f in friends:
				f.hull = minf(f.max_hull, f.hull + f.max_hull * 0.12)
				_patch_hardpoints(f, 0.12)
			_log(b, "%s: fleet repairs" % u.name)
		"repair":
			u.hull = minf(u.max_hull, u.hull + u.max_hull * 0.2)
			_patch_hardpoints(u, 0.25)
			_log(b, "%s: hull repairs" % u.name)
		"tractor":
			var got := 0
			var a: Dictionary = g.army_by_id(u.get("army_id", -1))
			for pod in b.pods.duplicate():
				if pod.pos.distance_to(u.pos) < 900.0 and not a.is_empty():
					g.take_squad(a, g.pod_squad(pod))
					b.pods.erase(pod)
					got += 1
			_log(b, "%s: tractor beam, %d pod%s recovered" % [u.name, got, "" if got == 1 else "s"])
		"shields":
			_log(b, "%s: power to shields" % u.name)
		"broadside":
			_log(b, "%s: full broadside" % u.name)
		"evade":
			_log(b, "%s: evasive manoeuvres" % u.name)
		"flak":
			_log(b, "%s: point defence fire" % u.name)
		"ghost":
			_log(b, "%s goes dark." % u.name)
	return true


## Damage control brings knocked-out systems back a little (not the bridge
## of a crippled ship, and never a shield generator that's gone).
func _patch_hardpoints(u: Dictionary, frac: float) -> void:
	for h in u.get("hps", []):
		if h.hp > 0.0:
			h.hp = minf(h.max, h.hp + h.max * frac)
		elif h.k in ["guns", "engines"] and not u.get("crippled", false):
			h.hp = h.max * frac


## Captains (and the droid brains) use abilities when they make sense.
## Your ships only do this on their own while auto is on.
func _auto_abilities(b: Dictionary, u: Dictionary, now: float) -> void:
	if u.side == g.REPUBLIC and not _auto(b):
		return
	var foes := _foes_of(b, u)
	if foes.is_empty():
		return
	var near := _nearest(u.pos, foes)
	var close: bool = not near.is_empty() and u.pos.distance_to(near.pos) < u.range * 1.5
	var friends := alive(b, u.side) if u.side == g.REPUBLIC else alive(b, "enemy")
	for ab in abilities(u):
		if not ability_ready(b, u, ab):
			continue
		var go := false
		match ab.id:
			"scramble":
				var q: Array = u.get("hangar", {}).get("queue", [])
				go = close and can_launch(u) and not q.is_empty() and float(q[0].left) > 240.0
			"coordinate", "jam", "spot", "broadside", "scan":
				go = close
			"ion":
				var t := unit_by_id(b, u.get("target", -1))
				go = close and not t.is_empty() and t.shield > t.max_shield * 0.5
			"shields":
				go = u.shield < u.max_shield * 0.25 and not u.get("no_shield", false)
			"evade", "ghost":
				go = u.hull < u.max_hull * 0.6
			"repair":
				go = u.hull < u.max_hull * 0.55
			"repairs":
				go = friends.filter(func(f): return f.hull < f.max_hull * 0.6).size() >= 2
			"rally":
				go = friends.filter(func(f): return f.max_shield > 0.0 and f.shield < f.max_shield * 0.3).size() >= 2
			"flak":
				go = foes.filter(func(f): return stats(f.kind).get("fighter", false)).size() >= 2
			"tractor":
				go = b.pods.filter(func(p): return p.pos.distance_to(u.pos) < 900.0).size() >= 1
		if go:
			use_ability(b, u, ab.id)
