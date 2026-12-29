class_name DroidRocket
extends RefCounted
## The rocket B2 (Casper, Dec 28: "how about a rocket b2 battle droid?", and he
## picked the one with the launcher arm). Every battle has one of these
## (battle.rockets); most of the time it is empty.
##
## It marks a red 3x3 on its turn, as ships and tanks do, and the rocket comes
## down when yours is over. Destroy it before that, stun it or shove it off its
## tile, and there is no rocket. Two a fight, never two turns running; the rest
## of the time it shoots like any B2. It can't aim at anybody who is close.

const REP := "republic"
const CIS := "cis"

const ROUNDS := 2                    # rockets it carries
const FAR := 11.0                    # tiles
const NEAR := 3.0                    # nothing closer than this: it would be in it itself
const RUSHED := 2.0                  # with a man this near it uses its wrist blaster
const STEPS_OFF := 0.05              # what a tile's walk counts against a spot to fire from
const RED := "#ff6060"

static var force := -1               # the dev menu and tests: 1 = there is always one, 0 = never

var b: Node                          # battle.gd
var shells: Array = []               # [{cell, by, from, seen}]: where, when your turn ends


func _init(battle: Node) -> void:
	b = battle


# ================================================================ asked by the rest

## The ones that will come down: not from a droid that is scrap by now, that
## somebody has stunned, or that isn't where it aimed from.
func live() -> Array:
	return shells.filter(_holds)


func _holds(s: Dictionary) -> bool:
	return int(s.by.hp) > 0 and int(s.by.get("stunned", 0)) == 0 and s.by.cell == s.from


## The tiles that are marked red (once it has been seen to aim).
func red() -> Array:
	var out := []
	for s in live():
		if s.seen or not b.animate:
			out.append_array(b.strike_cells(s.cell))
	return out


func in_zone(c: Vector2i) -> bool:
	return live().any(func(s): return b._cheb(s.cell, c) <= 1)


func aims(u: Dictionary) -> bool:
	return live().any(func(s): return is_same(s.by, u))


static func left(u: Dictionary) -> int:
	return int(u.get("rockets", ROUNDS))


# ================================================================ its turn

## Marks the ground if that is worth it, or -1.0 to fight like the other B2s.
func act(u: Dictionary) -> float:
	if u.get("kind", "") != "rocket" or left(u) <= 0 or int(u.ap) <= 0 or int(u.get("fired", -9)) >= int(b.round_no) \
			or int(u.get("startled", -1)) == int(b.round_no) or aims(u):
		return -1.0
	var men: Array = b.alive(REP)
	if b.sight != null:
		b.sight.droids_look()
		men = b.sight.foes()
	men = men.filter(func(m): return not m.get("thing", false) and not m.get("holding", false))
	if men.is_empty():
		return -1.0
	var pick := best(u, men)
	if pick.is_empty():
		return -1.0
	if pick.from != u.cell:
		await b.pause(b.move_unit(u, pick.from))
		if b._ending or int(u.hp) <= 0 or int(u.ap) <= 0 or u.cell != pick.from:
			return 0.0
	var s := {"cell": pick.cell, "by": u, "from": u.cell, "seen": false}
	shells.append(s)
	u.ap = 0
	u.ow = {}
	u.shown = maxi(int(u.get("shown", -1)), int(b.round_no) + 1)
	u.last_cell = u.cell
	b._log_msg("[color=%s]Rocket incoming.[/color] Impact: end of your turn, red zone" % RED)
	if not b.animate or b.view == null:
		s.seen = true
		return 0.0
	if not b.test and not Game.flags.get("rocket_told", false):
		Game.flags["rocket_told"] = true
		b.hud.lesson("Rocket B2: red zone, end of your turn. Stop the rocket: destroy or stun the droid.")
	return RocketFx.aims(b.view, u, s, _near(s.cell, men))


## Whoever is in the red calls it out (the one nearest the middle).
func _near(c: Vector2i, men: Array) -> Dictionary:
	var out := {}
	for m in men:
		if b._cheb(m.cell, c) <= 1 and m.side == REP and (out.is_empty() or m.cell == c):
			out = m
	return out


## Where to stand and what to hit: {from, cell}, or {}. Most of your men in it,
## the middle counting double, none of its own.
func best(u: Dictionary, men: Array) -> Dictionary:
	var worth := {}
	for m in men:
		for c in b.strike_cells(m.cell):
			if worth.has(c) or live().any(func(s): return b._cheb(s.cell, c) <= 2) \
					or b.mission != null and b.mission.incoming().any(func(s): return b._cheb(s.cell, c) <= 2):
				continue
			var w := 0.0
			for t in b.strike_cells(c):
				var here: Array = men.filter(func(o): return o.cell == t)
				if not here.is_empty():
					w += 2.1 if t == c else 1.0
					w += 0.3 if b.DIRS4.any(func(d): return b.cover_at(t + d) == b.COVER_HALF) else 0.0
				else:
					var own: Dictionary = b.unit_at(t)
					w -= 3.0 if not own.is_empty() and own.side == u.side else 0.0
			worth[c] = w
	var marks: Array = worth.keys().filter(func(c): return float(worth[c]) >= 1.0)
	marks.sort_custom(func(p, q): return float(worth[p]) > float(worth[q]))
	if marks.is_empty():
		return {}
	var steps: Dictionary = b.reachable(u, int(u.move)) if int(u.ap) > 1 else {}
	steps[u.cell] = 0
	var out := {}
	var top := 0.0
	b._los.clear()
	b._los_on = true
	for f in steps:
		if men.any(func(m): return Vector2(m.cell).distance_to(Vector2(f)) <= RUSHED):
			continue
		# Behind something, up high and a good way off, if it has the choice.
		var here := 0.4 * float(b.lift.get(f, 0.0)) - float(steps[f]) * STEPS_OFF
		var near := INF
		for m in men:
			near = minf(near, Vector2(m.cell).distance_to(Vector2(f)))
			here += 0.012 * float(b.cover(f, m.cell)) / men.size()
		here += 0.05 * minf(near, 8.0)
		for c in marks:
			var s := float(worth[c]) + here
			if s <= top:
				break                      # (they are sorted: nothing better from here)
			var d := Vector2(c).distance_to(Vector2(f))
			if d >= NEAR and d <= FAR and b.line_of_sight(f, c) and _open(f, c):
				top = s
				out = {"from": f, "cell": c}
				break
	b._los_on = false
	return out


## Nothing it would hit right in front of its tube: it stands up to fire.
func _open(from: Vector2i, to: Vector2i) -> bool:
	var d := Vector2(to - from).normalized()
	return b.cover_at(from + Vector2i(roundi(d.x), roundi(d.y))) < b.COVER_FULL


# ================================================================ when your turn is over

## They leave the tube. Returns how long it takes to show.
func land() -> float:
	var t := 0.0
	for s in live():
		s.by.rockets = left(s.by) - 1
		s.by.fired = int(b.round_no)
		t = maxf(t, b._strike(s.cell, CIS, s.by))
	shells.clear()
	return t


## Has somebody stopped one? (After everything your men do.)
func check() -> void:
	for s in shells.duplicate():
		if _holds(s):
			continue
		shells.erase(s)
		b._log_msg("[color=#7dff9a]Rocket stopped.[/color]")
		if b.animate and b.view != null:
			RocketFx.lowers(b.view, s.by)


## Off a red zone, for the men who fight on their own: in cover, on their way.
## His own tile if there is nowhere to go.
func way_out(u: Dictionary) -> Vector2i:
	var to: Vector2i = u.cell
	var top := -INF
	var foes: Array = b.sight.our_foes() if b.sight != null else b.alive(CIS)
	var steps: Dictionary = b.reachable(u, int(u.move))
	var field: Dictionary = b._walk_field(b.mission.pull(u)) if b.mission != null else {}
	for c in steps:
		if in_zone(c) or b.mission != null and b.mission.in_shell(c):
			continue
		var s := -float(steps[c]) * 0.3 - float(field.get(c, 0)) * 1.0
		for f in foes:
			s += float(b.cover(c, f.cell)) * 0.2
		if s > top:
			top = s
			to = c
	return to


## For the warning at the top of the screen ("" = nothing).
func warning() -> String:
	return "Rocket: end of your turn" if live().any(func(s): return s.seen) else ""
