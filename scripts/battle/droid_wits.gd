class_name DroidWits
extends RefCounted
## What a droid does besides walking up and shooting. Every battle has one of
## these (battle.wits); the tutorial switches it off.
##
## First contact: on the turn a group of droids first sees your men, or they first
## see one of the group, it only moves. No shot, no overwatch, no blade, no rocket.
## Lying low: when droids are alerted, some of the groups that haven't seen
## anybody stay hidden at their posts. They fight once somebody comes by, and set
## off when the others are gone and nobody has been seen for a while.
## Other moves than a shot: hunker down, fall back, flank, smoke.
## At a relay only some of them go for it, and only from close by.

const REP := "republic"
const CIS := "cis"

const HUNKER := 20            # aim against one that has hunkered down, and no critical hits
const SMOKES := 6.0           # tiles it throws a smoke grenade
const HURT := 0.5             # with this much of its health left it may fall back
const RUNS := 0.5             # ... how often it does then
const PUFF := 0.5             # how often one with a smoke grenade throws it when it would help
const SLINKS := 0.33          # how often a group that only heard something stays where it is
const NEST := 4               # tiles from its post that one looks for a place to hide
const NEAR_RELAY := 4.5       # tiles: from further off nobody fires at the relay
const SAPPERS := 3            # one in so many goes for it
## How often it does something else than fire, by the odds of the shot it has:
## [odds from, share].
const ELSE := [[65, 0.15], [45, 0.35], [0, 0.6]]

static var off := false       # tests: everybody as before

var b: Node                   # battle.gd
var _bands := 0


func _init(battle: Node) -> void:
	b = battle


func _on() -> bool:
	return not off and not b.tutorial


func _legs(u: Dictionary) -> bool:
	return u.side == CIS and not u.get("turret", false) and not u.get("thing", false) and not u.has("bubble_max") \
		and u.get("kind", "") not in ["sharp", "blade", "rocket"] and u.t.get("droid", false)


func _is_b2(u: Dictionary) -> bool:
	return DroidRig.kind_for(u.t) in ["b2", "rocket"]


# ================================================================ first contact

## Notes the round its group first sees one of your men, and the round they first
## see one of the group.
func look(u: Dictionary) -> void:
	if u.side != CIS or int(u.hp) <= 0 or u.get("thing", false) or not _on():
		return
	if not u.has("found") and b.in_sight(u):
		_note(u, "found")
	if not u.has("spotted") and u.get("awake", true) and int(u.get("stunned", 0)) == 0 and _sees_any(u):
		_note(u, "spotted")
	if u.get("lurks", false) and _sees_any(u):
		_up(u)


func _note(u: Dictionary, what: String) -> void:
	for o in _group(u):
		if not o.has(what):
			o[what] = int(b.round_no)


## It, and whoever it stands with or came in with.
func _group(u: Dictionary) -> Array:
	var g := _name(u)
	if g == "-1":
		return [u]
	return b.alive(CIS).filter(func(o): return is_same(o, u) or _name(o) == g and not o.get("turret", false))


static func _name(u: Dictionary) -> String:
	return str(u.get("band", u.get("post", -1)))


## These have come in together.
func band(list: Array) -> void:
	_bands += 1
	for u in list:
		u.band = "in%d" % _bands


func look_all() -> void:
	for u in b.alive(CIS):
		look(u)


## Woken, by whatever it was: this turn goes on that.
func woke(u: Dictionary) -> void:
	if _on():
		u.startled = int(b.round_no)


func _sees_any(u: Dictionary) -> bool:
	for m in b.alive(REP):
		var far := Vector2(m.cell).distance_to(Vector2(u.cell))
		if m.get("thing", false):
			if far <= NEAR_RELAY and b.line_of_sight(u.cell, m.cell):
				return true
			continue
		if b.sight == null:
			if far <= b.SIGHT and b.line_of_sight(u.cell, m.cell):
				return true
		elif not b.mission.hidden(m, u) and (b.sight.can_see(u, m.cell) or b.sight.known.has(m.t.uid) and far <= float(u.range) and b.line_of_sight(u.cell, m.cell)):
			return true
	return false


## Has it just met your men? Then it only moves this turn.
func caught(u: Dictionary) -> bool:
	var r := int(b.round_no)
	return u.side == CIS and (int(u.get("startled", -1)) == r or _on() and (int(u.get("found", -1)) == r or int(u.get("spotted", -1)) == r))


## No shots from this one yet: it has just met them, or hasn't at all.
func holds(u: Dictionary) -> bool:
	return u.side == CIS and _on() and not u.get("thing", false) and (caught(u) or not u.has("spotted"))


## It has just come into their sight with an action left: into cover with it.
func scrambles(u: Dictionary, foes: Array) -> float:
	if not _on() or int(u.ap) <= 0 or u.get("turret", false) or u.has("bubble_max") or b.trench != null:
		u.ap = 0
		return 0.0
	var to := shelter(u, foes)
	if to == u.cell:
		u.ap = 0
		return 0.0
	var t: float = b.move_unit(u, to)
	u.ap = 0
	return t


## The tile with the best cover against whoever could fire at it there, not far
## from where it is.
func shelter(u: Dictionary, foes: Array) -> Vector2i:
	var ways: Dictionary = b.reachable(u, int(u.move))
	ways[u.cell] = 0
	var best: Vector2i = u.cell
	var top := -INF
	for c in ways:
		var s: float = _safe(c, foes) - 0.8 * float(ways[c]) + (b.mission.taste(u, c) if b.mission != null else 0.0)
		if b.rockets.in_zone(c):
			s -= 80.0
		if s > top:
			top = s
			best = c
	return best


## 40 = nobody has a line to it, or it is behind something tall. Less for every
## one of them who has it in the open.
func _safe(c: Vector2i, foes: Array) -> float:
	var worst := 40.0
	var open := 0
	for f in foes:
		if f.get("thing", false) or Vector2(c).distance_to(Vector2(f.cell)) > float(f.range) + 2.0 or not b.line_of_sight(c, f.cell):
			continue
		var k := float(b.cover(c, f.cell))
		worst = minf(worst, k)
		open += int(k <= 0.0)
	return worst - 4.0 * open


# ================================================================ who comes, and who stays

## The droids are on the field. Where they are up and about from the start, some
## of them hold back.
func landed() -> void:
	if not _on() or b.sight == null or b.mission == null or b.trench != null or ColdFight.on(b) or RidgeFight.on(b):
		return
	# (Coming at you from one side they have no posts: by threes then.)
	var line: Array = b.fighters(CIS).filter(func(u): return not b.mission.guards and int(u.get("post", 0)) == 0)
	for i in range(0, line.size(), 3):
		band(line.slice(i, i + 3))
	_hold_back(_by_group(b.fighters(CIS).filter(func(u): return u.get("awake", true) and _may_lurk(u))), 2 if b.mission.guards else 3)
	if b.mission.kind == "relay":
		sappers(b.fighters(CIS).filter(func(u): return not u.get("lurks", false)))


func _by_group(list: Array) -> Dictionary:
	var out := {}
	for u in list:
		var g := _name(u)
		if not out.has(g):
			out[g] = []
		out[g].append(u)
	return out


func _may_lurk(u: Dictionary) -> bool:
	return not u.get("turret", false) and not u.get("thing", false) and not u.t.get("boss", false) and not u.has("lurks") \
		and not b.radio.carries(u) and not u.has("holds")


## One group in `share` stays where it is, any of them.
func _hold_back(groups: Dictionary, share: int) -> void:
	var ids := groups.keys()
	ids.shuffle()
	for g in ids.slice(0, ids.size() / share):
		for u in groups[g]:
			u.lurks = true
			u.home = u.get("home", u.cell)


## The alarm has gone, for everybody. new: whoever it woke.
func alarmed(new: Array) -> void:
	if not _on() or b.sight == null or b.trench != null or ColdFight.on(b) or RidgeFight.on(b):
		return
	_hold_back(_by_group(new.filter(_may_lurk)), 2)


## A shot or a bang has woken this one and its group. Do they stay where they are?
func overheard(u: Dictionary) -> void:
	if not _on() or b.sight == null or b.trench != null or ColdFight.on(b) or RidgeFight.on(b) or randf() >= SLINKS:
		return
	var all := _group(u)
	if all.any(_sees_any):
		return
	for o in all.filter(_may_lurk):
		o.lurks = true
		o.home = o.get("home", o.cell)


## Somebody has come by: it and its group are in the fight.
func _up(u: Dictionary) -> void:
	for o in _group(u):
		o.lurks = false


## Everybody who holds back sets off (the last of them), or the group nearest your
## men. Returns whether there was one.
func set_off(all := false) -> bool:
	var left: Array = b.fighters(CIS).filter(func(u): return u.get("lurks", false))
	if left.is_empty():
		return false
	if all:
		for u in left:
			u.lurks = false
		return true
	var men: Array = b.alive(REP)
	var best := {}
	var near := INF
	for u in left:
		for m in men:
			var d := Vector2(u.cell).distance_to(Vector2(m.cell))
			if d < near:
				near = d
				best = u
	_up(best)
	return true


## Are all that are left and awake hiding somewhere?
func all_lurk() -> bool:
	var up: Array = b.fighters(CIS).filter(func(u): return u.get("awake", true))
	return not up.is_empty() and up.all(func(u): return u.get("lurks", false))


## Its turn while it lies low: once into a place near its post nobody sees, and
## there it stays.
func lies_low(u: Dictionary) -> float:
	var t := 0.0
	var men: Array = b.sight.foes()
	if not u.get("hid", false):
		u.hid = true
		var ways: Dictionary = b.reachable(u, int(u.move))
		ways[u.cell] = 0
		var best: Vector2i = u.cell
		var top := -INF
		for c in ways:
			if Vector2(c).distance_to(Vector2(u.home)) > NEST:
				continue
			var s := -0.5 * float(ways[c])
			for d in b.DIRS4:
				s += 0.1 * float(b.cover_at(c + d))
			for m in men:
				s -= 12.0 if b.line_of_sight(c, m.cell) and not m.get("thing", false) else 0.0
			if s > top:
				top = s
				best = c
		if best != u.cell:
			t = b.move_unit(u, best)
	u.ap = 0
	return t


# ================================================================ the relay

## Which of these go for the relay. The others fight whoever is in the way.
func sappers(list: Array) -> void:
	var i := 0
	for u in list:
		if u.get("turret", false) or u.get("kind", "") in ["sharp", "tactical"]:
			continue
		u.sapper = i % SAPPERS == 0
		i += 1


## Whom it reckons with, out of everybody it knows of.
func picks(u: Dictionary, foes: Array) -> Array:
	if off or u.side != CIS or u.get("sapper", false) or b.mission == null or b.mission.relay.is_empty():
		return foes
	var men := foes.filter(func(f): return not f.get("relay", false))
	return men if not men.is_empty() else foes


## Is that thing too far off to be fired at? (A relay takes more than a stray bolt.)
func too_far(u: Dictionary, f: Dictionary) -> bool:
	return not off and u.side == CIS and bool(f.t.get("relay", false)) and Vector2(u.cell).distance_to(Vector2(f.cell)) > NEAR_RELAY


# ================================================================ other moves than a shot

## Before anything else: one that was hit and is in a bad way gets out of their
## sight, to the others or back to its post. Returns -1.0 if it doesn't.
func falls_back(u: Dictionary, foes: Array) -> float:
	var was := int(u.get("hp_was", u.max_hp))
	u.hp_was = int(u.hp)
	if not _on() or not _legs(u) or _is_b2(u) or b.trench != null or not b.deck.is_empty() or u.get("ran_off", false) or b.sight == null or b.sight.closing \
			or int(u.hp) >= was or float(u.hp) > float(u.max_hp) * HURT or b.radio.carries(u) or u.t.get("boss", false) or b.fighters(CIS).size() <= FieldSight.LAST \
			or randf() >= RUNS:
		return -1.0
	var men := foes.filter(func(f): return not f.get("thing", false))
	if men.is_empty():
		return -1.0
	var pals: Array = b.fighters(CIS).filter(func(o): return not is_same(o, u) and not o.get("turret", false))
	var ways: Dictionary = b.reachable(u)
	var best: Vector2i = u.cell
	var top := -INF
	for c in ways:
		if men.any(func(m): return Vector2(c).distance_to(Vector2(m.cell)) <= float(m.range) + 1.0 and b.sight_line(m.cell, c).ok) or b.rockets.in_zone(c):
			continue
		var s := 0.0
		for d in b.DIRS4:
			s += 0.05 * float(b.cover_at(c + d))
		var mate := INF
		for p in pals:
			mate = minf(mate, Vector2(p.cell).distance_to(Vector2(c)))
		s -= minf(mate, Vector2(u.get("home", c)).distance_to(Vector2(c)))
		for m in men:
			s += 0.3 * minf(Vector2(c).distance_to(Vector2(m.cell)), 12.0)
		if s > top:
			top = s
			best = c
	if best == u.cell:
		return -1.0
	u.ran_off = true
	_says(u, "Falling back", "panic")
	var t: float = b.move_unit(u, best)
	u.ap = 0
	return t


## It has moved, and has this shot. What it does with its other action: seconds,
## or -1.0 to go ahead and fire.
func instead(u: Dictionary, chance: int, foes: Array) -> float:
	if not _on() or not _legs(u) or int(u.ap) <= 0:
		return -1.0
	var men := foes.filter(func(f): return not f.get("thing", false) and Vector2(u.cell).distance_to(Vector2(f.cell)) <= float(f.range) + 1.0 and b.sight_line(f.cell, u.cell).ok)
	if men.is_empty():
		return -1.0
	if randf() < PUFF:
		var at := _puff(u, men)
		if at.x >= 0:
			return _smokes(u, at)
	var share := 0.0
	for e in ELSE:
		if chance >= int(e[0]):
			share = float(e[1])
			break
	if randf() >= share * (0.5 if _is_b2(u) else 1.0):
		return -1.0
	if b.trench == null and chance < 45 and randf() < 0.5:
		var round_it := _side(u, men)
		if round_it != u.cell:
			_says(u, "Flanking", "go")
			var t: float = b.move_unit(u, round_it)
			u.ap = 0
			return t
	if _is_b2(u):
		return -1.0
	if _behind(u.cell, men) >= 0.5:
		return hunkers(u)
	# Out in the open: it gets behind something first.
	var to := shelter(u, men)
	if to == u.cell or _behind(to, men) <= _behind(u.cell, men):
		return -1.0
	_says(u, "Taking cover", "panic")
	var w: float = b.move_unit(u, to)
	u.ap = 0
	return w


## Down behind its cover until its next turn.
func hunkers(u: Dictionary) -> float:
	u.hunker = true
	u.ap = 0
	u.strides = 0
	if b.in_sight(u):
		b._log_msg("[color=#ff8a6a]%s: hunkered down.[/color]" % u.t.name)
	_says(u, "Hunkered down", "chat")
	if b.animate and b.view:
		b.view.hunker(u, true)
		return 0.5
	return 0.0


## Its side's turn begins: up again.
func turn_began(side: String) -> void:
	if side != CIS:
		return
	for u in b.units:
		if u.get("hunker", false):
			u.erase("hunker")
			if b.animate and b.view:
				b.view.hunker(u, false)
	look_all()


## The share of them it has cover against there.
func _behind(c: Vector2i, men: Array) -> float:
	return float(men.filter(func(m): return b.cover(c, m.cell) > 0 or not b.line_of_sight(c, m.cell)).size()) / maxi(1, men.size())


## A tile one more move gets it to with a line past somebody's cover, and some of
## its own. Its own tile if there is none.
func _side(u: Dictionary, men: Array) -> Vector2i:
	var ways: Dictionary = b.reachable(u, int(u.move))
	var best: Vector2i = u.cell
	var top := 0.0
	var cones: Array = b.watchers_of(u).filter(func(w): return b._reckons_with(CIS, w))
	for c in ways:
		if b.rockets.in_zone(c) or cones.any(func(w): return b.in_cone(w, c)):
			continue
		var s := 0.0
		for m in men:
			var d := Vector2(c).distance_to(Vector2(m.cell))
			if d > 2.0 and d <= float(u.range) and b.cover(u.cell, m.cell) >= 0 and b.cover(m.cell, u.cell) > 0 and b.cover(m.cell, c) == 0 and b.line_of_sight(c, m.cell):
				s = maxf(s, 20.0 - 0.5 * d)
		if s <= 0.0:
			continue
		s += 0.5 * _safe(c, men)
		if s > top:
			top = s
			best = c
	return best


## Where its smoke would do two droids good: the tile in the middle, or (-1, -1).
func _puff(u: Dictionary, men: Array) -> Vector2i:
	if u.get("smoked", false) or not (u.get("kind", "") in ["commando", "tactical"] or String(u.t.get("rank", "private")) != "private") or _is_b2(u):
		return Vector2i(-1, -1)
	var line: Array = b.fighters(CIS).filter(func(o): return not o.get("turret", false) and b.in_sight(o) and not b.perks.in_smoke(o.cell) \
		and men.any(func(m): return b.line_of_sight(m.cell, o.cell)))
	var best := Vector2i(-1, -1)
	var top := 1.5
	for o in line:
		for c in b.strike_cells(o.cell):
			if Vector2(c).distance_to(Vector2(u.cell)) > SMOKES or not b.passable(c) and int(b.grid[c.x][c.y]) == b.WALL or not b.line_of_sight(u.cell, c):
				continue
			var s := 0.0
			for p in line:
				s += (1.0 + (0.3 if p.cell == c else 0.0)) if b._cheb(p.cell, c) <= 1 else 0.0
			for m in b.alive(REP):
				s -= 1.0 if b._cheb(m.cell, c) <= 1 else 0.0
			if s > top:
				top = s
				best = c
	return best


func _smokes(u: Dictionary, at: Vector2i) -> float:
	u.smoked = true
	u.ap = 0
	var cloud := {"cells": b.blast_over(at, true), "until": int(b.round_no) + 1}
	b.perks.clouds.append(cloud)
	b._log_msg("[color=#ff8a6a]%s: smoke, %d aim against anyone inside, 1 turn[/color]" % [u.t.name, BattlePerks.SMOKE])
	_says(u, "Smoke", "order")
	return b.perks.fx.smoke(u, at, cloud) if b.animate and b.view else 0.0


func _says(u: Dictionary, word: String, voice: String) -> void:
	if b.animate and b.view and b.in_sight(u):
		b.view.call_out(u, word, 0.1)
		b._bark(u, voice, 0.7)
