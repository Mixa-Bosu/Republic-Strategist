class_name FieldAir
extends RefCounted
## Night and bad weather in a ground fight (Casper, Dec 22, picked "Night and
## bad weather": dark or stormy fights where both sides see less far, with
## flares and lamps). Every mission on a planet has one of these (battle.air),
## and on most days it is empty; aboard ships it stays null.
##
## What it is like down there goes by the world and the turn (at), so the
## landing screen, the ride down and the fight agree, and a player who doesn't
## like it can wait a turn or two.
##
## Night: everybody sees less far, except into the light. Lamps stand on the
## field, and each of your men has a hand flare. Whoever stands in the light can
## be seen from as far as by day, and is easier to hit. Lamps can be switched
## off, shot out, blown up, or all cut from a terminal.
## Storms: everybody sees less far still and hears less, and over a few tiles
## the wind takes the shot. In a thunderstorm there's no wind to speak of, but
## now and then lightning shows everyone to everyone.
## Mimban: its ordinary days are foggy as well (USUAL). That is no storm: only
## nobody sees quite as far as elsewhere.

const REP := "republic"
const CIS := "cis"

## see: how much of the usual reach is left, for looking and for guards who
## notice somebody. hear: how far droids that nobody sees are heard
## (FieldSight.HEARD by day). carry: how far steps and shots carry to a guard.
## wind: aim on shots further than WIND_FROM tiles. flash: lightning
## shows the field on every so many-th round.
const KINDS := {
	"night": {"name": "Night", "see": 0.7, "hear": 14.0,
		"told": "Visibility: low (night)",
		"lesson": "Visibility: low. Lit areas: visible.\nLamps: Interact to switch off, or shoot out.\nHand flares: 1 per soldier."},
	"thunder": {"name": "Thunderstorm", "see": 0.65, "hear": 7.0, "carry": 0.7, "flash": 3,
		"told": "Visibility: low (thunderstorm)",
		"lesson": "Visibility: low. Noise: masked.\nLightning every 3rd round: everyone visible."},
	"sand": {"name": "Sandstorm", "see": 0.6, "hear": 6.0, "carry": 0.6, "wind": -15,
		"told": "Visibility: low (sandstorm). Long shots: less aim.",
		"lesson": STORMY % "sandstorm"},
	"snow": {"name": "Blizzard", "see": 0.6, "hear": 6.0, "carry": 0.6, "wind": -15,
		"told": "Visibility: low (blizzard). Long shots: less aim.",
		"lesson": STORMY % "blizzard"},
	"ash": {"name": "Ash storm", "see": 0.6, "hear": 6.0, "carry": 0.6, "wind": -15,
		"told": "Visibility: low (ash storm). Long shots: less aim.",
		"lesson": STORMY % "storm"},
	"fog": {"name": "Thick fog", "see": 0.6, "hear": 12.0,
		"told": "Visibility: low (fog)",
		"lesson": "Visibility: low. Noise: normal."},
	"murk": {"name": "Fog", "see": 0.8, "hear": 12.0, "mild": true,
		"told": "Visibility: reduced (fog)",
		"lesson": "Visibility: reduced. Noise: normal."},
}
## What an ordinary day is like, where it is never quite clear.
const USUAL := {"mimban": "murk"}
const STORMY := "Weather: %s.\nVisibility and noise: low. Shots past 5 tiles: -15 aim, both sides."
const WIND_FROM := 5.0
const NIGHT_ODDS := 0.20      # how many turns in a hundred it is night over a world,
const STORM_ODDS := 0.16      # or storming
const IN_LIGHT := 10          # aim against somebody in the light at night
const BLIND := -15            # aim at somebody he can't see himself, only by word from the others
const BLIND_MILD := -10       # ... on a foggy day
const LAMPS := 5              # on the field, at most
const LAMP_REACH := 2.3       # tiles round a lamp that are lit
const LAMP_SHOT := 9.0        # how far a man can shoot one out
const LAMP_CLEAR := 7.0       # none this near where you land
const POWER_OUT := 0.6        # how far droids still see with the power cut
const FLARE := "torch"        # the hand flare's button (Abilities)
const FLARE_ROUNDS := 2       # how many of your turns it burns

## What each world's own sky (CineWeather.WORLDS) turns into at night (missing:
## it is as good as night there already) and in a storm: [kind, sky].
const NIGHTS := {"day": "dark", "dusk": "dark", "city_dusk": "city_night", "storm": "dark", "snow": "night_snow", "sand": "dark", "dust": "dark", "jungle": "dark",
	"mire": "mire_night", "mire_amber": "mire_night"}
const STORMS := {"day": ["thunder", "tempest"], "dusk": ["thunder", "tempest"], "city_dusk": ["thunder", "tempest"], "storm": ["thunder", "tempest"],
	"jungle": ["thunder", "tempest"], "city_night": ["thunder", "city_rain"], "sand": ["sand", "sandstorm"], "dust": ["sand", "sandstorm"],
	"snow": ["snow", "blizzard"], "night_snow": ["snow", "night_blizzard"], "ash": ["ash", "ashstorm"],
	"umbara": ["fog", "mist"], "night": ["fog", "night_mist"], "mire": ["fog", "mire_fog"], "mire_amber": ["fog", "mire_fog_amber"]}

static var force := ""        # the dev menu and tests: "night", "storm" or "clear"

var b: Node                   # battle.gd
var kind := ""                # "" = an ordinary day
var struck := false            # lightning this round
var blackout := false         # the power to this place is cut (Mission.edge.dark): their eyes are half as good
var lamps: Array = []         # [{"cell", "on"}]
var flares: Array = []        # [{"cell", "cells", "until" (round)}]


# ================================================================ over a world

## What it is like over this world now: "" (its own sky, or what is USUAL
## there), "night", or one of the storms. The same all through a turn.
static func at(pid: String) -> String:
	var k := _hour(pid)
	return k if k != "" else String(USUAL.get(pid, ""))


static func _hour(pid: String) -> String:
	if force != "":
		return "" if force == "clear" else can(pid, force)
	if RidgeFight.live:
		return can(pid, "night")
	if SoiFight.live:
		return can(pid, SoiFight.hour) if SoiFight.hour != "" else ""
	if not Game.planets.has(pid) or Prologue.active() or int(Game.flags.get("fights", 0)) < DroidKinds.QUIET:
		return ""
	var roll := _roll([pid, int(Game.turn)])
	if roll < NIGHT_ODDS:
		return can(pid, "night")
	return can(pid, "storm") if roll < NIGHT_ODDS + STORM_ODDS else ""


## 0..1, the same for the same things all through a campaign.
static func _roll(what: Array) -> float:
	if not Game.flags.has("air_seed"):
		Game.flags["air_seed"] = randi() % 100000
	return float(absi(hash(what + [int(Game.flags.air_seed)])) % 1000) / 1000.0


## A world with two days (CineWeather.LATE): is it late there this turn?
static func late(pid: String) -> bool:
	return _roll([pid, int(Game.turn), "late"]) < 0.5


## The kind of night or storm this world can have ("" = none).
static func can(pid: String, what: String) -> String:
	var own := CineWeather.own_look(pid)
	if what == "night":
		return "night" if NIGHTS.has(own) else ""
	return String((STORMS.get(own, ["", ""]) as Array)[0])


## The sky for it (CineWeather.LOOKS, MapLook.LOOKS).
static func look(pid: String, what: String) -> String:
	var own := CineWeather.own_look(pid)
	if what == "" or KINDS.get(what, {}).has("mild"):
		return own
	return String(NIGHTS.get(own, own)) if what == "night" else String((STORMS.get(own, ["", own]) as Array)[1])


## For the landing screen ("" = nothing to say).
static func told(pid: String) -> String:
	var k := at(pid)
	return String(KINDS[k].told) if k != "" else ""


# ================================================================ in a fight

func _init(battle: Node, what := "") -> void:
	b = battle
	kind = what if KINDS.has(what) else ""


## For the pane with the mission on it ("" = nothing to say).
func line() -> String:
	var cut := "Power out: droid sight -%d%%" % roundi(100.0 - POWER_OUT * 100.0) if blackout else ""
	var own := _sky_line()
	return cut if own == "" else (own if cut == "" else "%s\n%s" % [cut, own])


func _sky_line() -> String:
	if kind == "":
		return ""
	var out := String(KINDS[kind].name)
	if KINDS[kind].has("flash"):
		var n: int = (int(KINDS[kind].flash) - int(b.round_no) % int(KINDS[kind].flash)) % int(KINDS[kind].flash)
		return out + (", lightning now" if n == 0 else (", lightning next round" if n == 1 else ", lightning in %d rounds" % n))
	if KINDS[kind].has("wind"):
		return out + ", %d aim past %d tiles" % [int(KINDS[kind].wind), int(WIND_FROM)]
	if night() and not lamps.is_empty():
		var n := lamps.filter(burns).size()
		return out + (", %d lamp%s on" % [n, "" if n == 1 else "s"] if n > 0 else ", all lamps out")
	return out


## The first time you fight in it.
func lesson() -> String:
	return String(KINDS[kind].lesson) if kind != "" else ""


func night() -> bool:
	return kind == "night"


func storm() -> bool:
	return kind != "" and kind != "night" and not mild()


## An ordinary day where it is never quite clear (USUAL).
func mild() -> bool:
	return kind != "" and KINDS[kind].has("mild")


## Of this many tiles by day, how many are left.
func see(tiles: float) -> float:
	return tiles if kind == "" else float(roundi(tiles * float(KINDS[kind].see)))


func hear(tiles: float) -> float:
	return tiles if kind == "" else float(KINDS[kind].hear)


## How far steps and shots carry to a guard.
func carry(tiles: float) -> float:
	return tiles * float(KINDS[kind].get("carry", 1.0)) if kind != "" else tiles


## How near a guard notices somebody on that tile.
func notice(tiles: float, at_: Vector2i) -> float:
	if blackout:
		tiles *= POWER_OUT
	return tiles if kind == "" or (night() and lit(at_)) else tiles * float(KINDS[kind].see)


## A thing (the relay) can't tell on anybody who shoots at it out of the dark:
## whoever wants to hit it has to come near enough to see it himself.
func hides(u: Dictionary, from: Vector2i, target_: Dictionary) -> bool:
	return kind != "" and not mild() and b.sight != null and target_.get("thing", false) and not b.sight.near_enough(u, from, target_.cell)


## What it does to a shot: [[why, aim]].
func aim(u: Dictionary, from: Vector2i, target_: Dictionary, dist: float) -> Array:
	var out := []
	if kind == "" or b.sight == null:
		return out
	var in_light: bool = night() and lit(target_.cell)
	if in_light and not target_.get("thing", false):
		out.append(["In the light", IN_LIGHT])
	elif not target_.get("thing", false) and not b.sight.near_enough(u, from, target_.cell) and not (u.side == REP and b.mission.hears(target_.cell)):
		out.append(["Fog: harder to see", BLIND_MILD] if mild() else ["Dark: harder to see" if night() else "Visibility: very low", BLIND])
	if KINDS[kind].has("wind") and dist > WIND_FROM:
		out.append(["Wind", int(KINDS[kind].wind)])
	return out


## Your turn begins. Returns a line for the log, or "".
func new_round() -> String:
	flares = flares.filter(func(f): return int(f.until) >= int(b.round_no))
	struck = kind != "" and KINDS[kind].has("flash") and int(b.round_no) % int(KINDS[kind].flash) == 0
	if not struck or b.sight == null:
		return ""
	for f in b.alive(CIS):
		b.sight.give_away(f)
	if b.alive(CIS).any(func(f): return f.get("awake", true)):
		b.sight.tell_all()
	if b.animate and b.view:
		b.view.lightning()
	return "Lightning: everyone visible"


# ================================================================ light

## Is this tile in the light?
func lit(c: Vector2i) -> bool:
	return lamps.any(func(l): return burns(l) and near(l.cell, c)) or flares.any(func(f): return (f.cells as Array).has(c)) or b.perks.lit(c)


## Is this lamp still on? (The crate it stands on may be gone.)
func burns(l: Dictionary) -> bool:
	return l.on and int(b.grid[l.cell.x][l.cell.y]) != b.FLOOR


static func near(lamp: Vector2i, c: Vector2i) -> bool:
	return Vector2(lamp).distance_to(Vector2(c)) <= LAMP_REACH


## Everything lit, one byte a tile (FieldSight.Snap.mask). Empty: nothing.
func light_map(cols: int, rows: int) -> PackedByteArray:
	var out := PackedByteArray()
	if not night() or lamps.is_empty() and flares.is_empty() and b.perks.flares.is_empty():
		return out
	out.resize(cols * rows)
	for x in cols:
		for y in rows:
			if lit(Vector2i(x, y)):
				out[x * rows + y] = 1
	return out


## Lamps go up on the field, before the droids are placed on it for good: by
## the posts and whatever the mission is about, where a crate stands anyway,
## or on open ground with room to walk all the way round. None near your
## landing.
func set_up() -> void:
	lamps.clear()
	if not night() or blackout or RidgeFight.on(b):       # (nobody lights a lamp out there)
		return
	var start: Array = b.mission.map.get("start", [])
	var taken := {}
	for p in b.props:
		taken[p.cell] = true
	for g in b.mission.guns:
		for c in FieldMap._cells(g.rect):
			taken[c] = true
	for what in ["landmark", "core"]:
		for c in FieldMap._cells(b.mission.map.get(what, Rect2i())):
			taken[c] = true
	# (Nor on a tank, or on the way over a canal.)
	for t in b.mission.map.get("tanks", []) + [b.mission.map.get("armour", {})]:
		for c in FieldMap._cells((t as Dictionary).get("rect", Rect2i())):
			taken[c] = true
	for g in b.mission.map.get("gens", []):
		for c in FieldMap._cells(g):
			taken[c] = true
	for what in ["bridge", "catwalk"]:
		var w: Rect2i = b.mission.map.get(what, Rect2i())
		if w.size.x > 0:
			for c in FieldMap._cells(w.grow_individual(1, 0, 1, 0)):
				taken[c] = true
	var walls: Dictionary = b.compound.get("cells", {})
	var crates := []
	for x in b.cols:
		for y in b.rows:
			var c := Vector2i(x, y)
			if int(b.grid[x][y]) == b.CRATE and not taken.has(c) and not walls.has(c) \
					and start.all(func(s): return Vector2(s).distance_to(Vector2(c)) > _clear()):
				crates.append(c)
	crates.shuffle()
	var wanted := []
	for g in b.mission.guns:
		wanted.append(FieldMap._cells(g.rect)[0])
	if b.mission.zone.size.x > 0:
		wanted.append(b.mission.zone.get_center())
	for g in b.mission.map.get("posts", []):
		if not g.is_empty():
			wanted.append(g[0])
	for w in wanted:
		var close := crates.filter(func(c): return Vector2(c).distance_to(Vector2(w)) <= 3.2)
		close.sort_custom(func(p, q): return Vector2(p).distance_to(Vector2(w)) < Vector2(q).distance_to(Vector2(w)))
		if not close.any(func(c): return _stand(c, 5.0)):
			for c: Vector2i in Abilities.blast_cells(w, 2):
				if _roomy(c, taken, start) and _put_up(c, 5.0, start[0]):
					break
	for c in crates:
		if lamps.size() >= LAMPS - 1:
			break
		_stand(c, 6.5)
	for i in 200:
		if lamps.size() >= 3:
			break
		var c := Vector2i(randi() % b.cols, randi() % b.rows)
		if _roomy(c, taken, start):
			_put_up(c, 5.5, start[0])


## Open ground where a lamp would be in nobody's way?
func _roomy(c: Vector2i, taken: Dictionary, start: Array) -> bool:
	if not b.in_bounds(c) or int(b.grid[c.x][c.y]) != b.FLOOR or taken.has(c) or b._doors.has(c) or b.ramps.has(c) or b.decks.has(c) \
			or (b.compound.get("cells", {}) as Dictionary).has(c) or not b.unit_at(c).is_empty() or b.mission.zone.has_point(c):
		return false
	if b.trench != null and (b.trench.has(c) or b.trench.mud.has(c)):
		return false
	for d in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
		if b._doors.has(c + d) or b.ramps.has(c + d) or taken.has(c + d):
			return false
	return start.all(func(s): return Vector2(s).distance_to(Vector2(c)) > _clear()) and not b.mission.map.get("posts", []).any(func(g): return (g as Array).has(c))


## How near your landing one may stand: where you hold the ground, nearer.
func _clear() -> float:
	return LAMP_CLEAR if b.mission.attacking else 3.0


## A new one, if nothing on the field is cut off by it.
func _put_up(c: Vector2i, apart: float, from: Vector2i) -> bool:
	var before: int = b._walk_field([from]).size()
	b.grid[c.x][c.y] = b.CRATE
	if b._walk_field([from]).size() == before - 1 and _stand(c, apart):
		return true
	b.grid[c.x][c.y] = b.FLOOR
	return false


func _stand(c: Vector2i, apart: float) -> bool:
	if lamps.size() >= LAMPS or lamps.any(func(l): return Vector2(l.cell).distance_to(Vector2(c)) < apart):
		return false
	# (The relay you guard doesn't stand in the light, unless somebody puts it there.)
	if not b.mission.relay.is_empty() and near(c, b.mission.relay.cell):
		return false
	lamps.append({"cell": c, "on": true})
	return true


## Every man brings a hand flare on a night like this.
func hand_out() -> void:
	if not night():
		return
	for u in b.alive(REP):
		if u.get("turret", false) or u.get("thing", false) or u.get("unarmed", false) or not u.has("abils"):
			continue
		u.abils = (u.abils as Array) + [FLARE]
		u.left[FLARE] = 1


## He has thrown one: the ground round it is lit for two of your turns.
func throw(cells: Array, c: Vector2i) -> void:
	flares.append({"cell": c, "cells": cells, "until": int(b.round_no) + FLARE_ROUNDS - 1})


# ================================================================ putting the lights out

## What he could do about the lamps (battle.interactions).
func options(u: Dictionary) -> Array:
	var best := -1
	var far := LAMP_SHOT + 0.01
	for i in lamps.size():
		if not burns(lamps[i]):
			continue
		var c: Vector2i = lamps[i].cell
		if b._cheb(u.cell, c) <= 1:
			return [{"kind": "air", "i": i, "act": "lamp_off", "label": "Switch off lamp", "cost": 1, "ok": true, "cell": c,
				"desc": "Silent. The area goes dark."}]
		var d := Vector2(u.cell).distance_to(Vector2(c))
		if d < far and b.sight_line(u.cell, c).ok and not b.mission.shielded(u.cell, c):
			far = d
			best = i
	if best < 0:
		return []
	return [{"kind": "air", "i": best, "act": "lamp_shot", "label": "Shoot out lamp", "cost": 1, "ok": true, "cell": lamps[best].cell,
		"desc": "Distance: %d tiles. Always hits. Nearby droids hear it." % roundi(far)}]


## Does one of them. Returns how long it takes to show.
func use(u: Dictionary, opt: Dictionary) -> float:
	var l: Dictionary = lamps[opt.i]
	l.on = false
	var t := 0.0
	if opt.act == "lamp_shot":
		b._log_msg("%s shoots out a lamp." % u.t.name)
		b.heard(u, u.cell)
		b.heard(u, l.cell)
	else:
		b._log_msg("%s switches off a lamp." % u.t.name)
	if b.animate and b.view and b.view.lights != null:
		t = b.view.lights.out(l, u if opt.act == "lamp_shot" else {})
	return t


## From a terminal: all of them at once.
func cut() -> void:
	for l in lamps:
		if burns(l) and b.animate and b.view and b.view.lights != null:
			b.view.lights.out(l, {})
		l.on = false
