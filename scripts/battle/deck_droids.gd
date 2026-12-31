class_name DeckDroids
extends RefCounted
## The hard ones aboard a ship, in boarding fights only: a droideka that holds a
## doorway, and a commando with a vibrosword.
##
## The droideka stands IN a bulkhead door on the way to the bridge. It doesn't
## leave: it fires, or watches the corridor. Its shield is thicker there. Shot
## down, it curls up on its next turn and rolls back to the door behind it, once.
## A detonator, a shot from the next tile or the security console gets round it.
##
## The commando with a vibrosword has no blaster. It keeps out of your men's
## sight until one of them is within reach, then it is on him in one turn. A
## raised riot shield stops the blade.

const HOLD_SHIELD := 6        # its shield in a doorway (a loose droideka has 4)
const HIT := 85               # a cut, whatever cover he is in
const READY := 25             # the odds a droideka in a door wants before it fires
const WAITS := 2              # turns a sword lies in wait before it comes anyway

static var force := -1        # tests: a level() of their own

var b                         # battle.gd


func _init(battle) -> void:
	b = battle


# ================================================================ who is aboard

## Your first fights are against plain B1s, aboard ships too, and so are the
## first two ships you take: 0. A few of them on the next two, and always on
## the easiest difficulty, or against a detachment of four: 1. After that: 2.
static func level(d: Dictionary) -> int:
	if force >= 0:
		return force
	if d.get("test", false):
		return 0 if d.get("green", false) else (1 if Game.prize_small(d) else 2)
	if String(d.get("story", "")) != "" or Game.prize_green(d) or maxi(int(Game.flags.get("fights", 0)), (Game.flags.get("missions", []) as Array).size()) < DroidKinds.QUIET:
		return 0
	return 1 if Game.difficulty == "acolyte" or Game.prize_small(d) or int(Game.flags.get("boardings", 0)) < 4 else 2


## How many of them a ship carries: [droidekas, swords].
static func crew(size: String, hard: int, rng: RandomNumberGenerator) -> Array:
	if hard <= 0:
		return [0, 0]
	match size:
		"capital":
			return [1, 1 if hard < 2 or rng.randf() < 0.5 else 2]
		"super":
			return [1, 1 if hard < 2 else 2]
	if hard < 2 and rng.randf() < 0.5:
		return [0, 0]
	return [1, 0] if rng.randf() < 0.5 else [0, 1]


## They take the place of B1s in a garrison (see battle.gd garrison()).
static func post(plan: Dictionary, d: Dictionary, rng: RandomNumberGenerator, out: Array) -> void:
	var want := crew(String(plan.size), level(d), rng)
	var line := func(e: Dictionary) -> bool:
		return not e.get("guard", false) and String(e.t.get("model", "")) == "" and String(e.t.rank) == "private"
	if int(want[0]) > 0:
		# The last bulkhead before the bridge: it takes the place of somebody
		# who stood in front of it (or of whoever stood nearest).
		var gate: Dictionary = ShipDeck.last_gate(plan)
		if not gate.is_empty():
			var at: Vector2i = gate.cell
			var near := out.filter(line)
			near.sort_custom(func(x, y): return _steps(x.cell, at) < _steps(y.cell, at))
			if not near.is_empty():
				var with: Dictionary = near[0]
				out.erase(with)
				var t := DroidKinds.become({"rank": "corporal", "role": "", "droid": true, "uid": -1 - out.size() - 200}, "droideka")
				out.append({"t": t, "army": -1, "cell": at, "post": int(with.post), "holds": at})
	# The swords wait off the main corridor, or further along it.
	var spots := out.filter(func(e): return line.call(e) and not plan.posts[int(e.post)].get("first", false) and String(plan.posts[int(e.post)].room) != "hangar")
	for i in range(spots.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp = spots[i]
		spots[i] = spots[j]
		spots[j] = tmp
	var roomy := spots.filter(func(e): return String(plan.posts[int(e.post)].room) != "corridor")
	spots = roomy + spots.filter(func(e): return not roomy.has(e))
	for i in mini(int(want[1]), spots.size()):
		DroidKinds.become(spots[i].t, "blade")


static func _steps(a: Vector2i, c: Vector2i) -> int:
	return absi(a.x - c.x) + absi(a.y - c.y)


## His place in a door, once he is a unit.
static func settle_in(u: Dictionary, door: Vector2i) -> void:
	u.holds = door
	u.bubble = HOLD_SHIELD
	u.bubble_max = HOLD_SHIELD


## What the gunship's scanner makes of them, as you go in ("" = nothing much).
func warning() -> String:
	var kinds: Array = b.alive(Game.CIS).map(func(u): return "holds" if u.has("holds") else String(u.get("kind", "")))
	var out := []
	if kinds.has("holds"):
		out.append("Droideka: last doorway before the bridge. Weak to: detonators, point blank shots, security station.")
	var swords := kinds.count("blade")
	if swords > 0:
		out.append("Commando droid aboard: vibrosword, melee only." if swords == 1 \
			else "Commando droids aboard: %d. Vibroswords, melee only." % swords)
	return " ".join(out)


# ================================================================ their turn

## Does this one play by the rules here, and not by battle.gd's own?
func leads(u: Dictionary) -> bool:
	return u.has("holds") or u.get("kind", "") == "blade"


func act(u: Dictionary) -> float:
	return await _hold(u) if u.has("holds") else await _hunt(u)


## The droideka in the door.
func _hold(u: Dictionary) -> float:
	if int(u.bubble) <= 0 and not u.get("fell_back", false):
		var next := _door_behind(u)
		if next.x >= 0:
			u.fell_back = true
			u.erase("holds")
			b._log_msg("[color=#ffd166]%s: shield down, falling back to the next door[/color]" % u.t.name)
			var t: float = b.move_unit(u, next)
			if u.hp > 0:
				u.holds = u.cell
				u.bubble_hit = false       # (it has until its next turn to build the shield up again)
			u.ap = 0
			return t
	var foes: Array = b.alive(Game.REPUBLIC)
	var best: Dictionary = b._best_target(u, foes)
	if int(best.chance) >= READY:
		b._bark(u, "spot", 0.4)
		return b.shoot(u, best.target)
	if b.can_overwatch(u) and not foes.is_empty():
		return b.overwatch(u, _down_the_hall(u, foes))
	u.ap = 0
	return 0.0


## The door nearest the bridge that it can still get to, or (-1, -1).
func _door_behind(u: Dictionary) -> Vector2i:
	var free: Dictionary = b.reachable(u, int(u.move) * 3)      # (it rolls, and nobody is stopping it)
	var far := ShipDeck.depths(b.deck)
	var best := Vector2i(-1, -1)
	var top: int = far.get(u.cell, 0)
	for d in b.deck.doors:
		if (d.get("bulkhead", false) or d.get("bridge", false)) and free.has(d.cell) and int(far.get(d.cell, 0)) > top:
			top = int(far[d.cell])
			best = d.cell
	return best


## Where a droideka in a door looks: at whoever is nearest by the corridors,
## which is along the hall and never at a wall.
func _down_the_hall(u: Dictionary, foes: Array) -> float:
	var field: Dictionary = b._walk_field(foes.map(func(f): return f.cell))
	var best := Vector2i.ZERO
	var low := INF
	for w in ShipDeck.WAYS:
		if float(field.get(u.cell + w, INF)) < low:
			low = float(field[u.cell + w])
			best = w
	return Vector2(best).angle() if best != Vector2i.ZERO else PI


## The one with the sword.
func _hunt(u: Dictionary) -> float:
	var foes: Array = b.alive(Game.REPUBLIC).filter(func(f): return not f.get("turret", false))
	if foes.is_empty():
		u.ap = 0
		return 0.0
	var plan := strike_plan(u, foes) if not b.wits.caught(u) else {}
	var time := 0.0
	if not plan.is_empty():
		u.waited = 0
		var leap: bool = plan.cell != u.cell
		if leap:
			b._bark(u, "go", 0.7)
			time = b.move_unit(u, plan.cell)
			if b._ending or u.hp <= 0 or u.cell != plan.cell or int(u.ap) <= 0:
				u.ap = 0
				return time
			await b.pause(time)
		return cut(u, plan.who)
	# Nobody within reach: closer, by the way they can't see, or it lies in wait.
	var from := foes.map(func(f): return f.cell)
	var field: Dictionary = b._walk_field(from)
	var bold: bool = int(u.get("waited", 0)) >= WAITS
	var score := func(c: Vector2i) -> float:
		var seen := 0
		for f in foes:
			if Vector2(c).distance_to(Vector2(f.cell)) <= float(f.range) and b.line_of_sight(f.cell, c):
				seen += 1
		return -float(field.get(c, 99)) * 1.5 - (0.5 if bold else 7.0) * seen
	b._los.clear()
	b._los_on = true
	var best: Vector2i = u.cell
	var top: float = score.call(u.cell)
	for c in b.reachable(u, int(u.move)):
		var s: float = score.call(c)
		if s > top:
			top = s
			best = c
	b._los_on = false
	if best != u.cell:
		u.waited = 0
		time = b.move_unit(u, best)
	else:
		u.waited = int(u.get("waited", 0)) + 1
	u.ap = 0
	return time


## Whom it can be on this turn, and from which tile: {who, cell}, or {}.
## extra: how far it could go if it had not moved yet (for the warning).
func strike_plan(u: Dictionary, foes: Array) -> Dictionary:
	var free: Dictionary = b.reachable(u, int(u.move)) if int(u.ap) >= 2 else {}
	free[u.cell] = 0
	var cones: Array = b.watchers_of(u)
	var out := {}
	var top := -INF
	for f in foes:
		var worth := 30.0 - 4.0 * int(f.hp)
		if int(f.hp) <= int(u.dmg):
			worth += 25.0
		if not (f.ow as Dictionary).is_empty():
			worth += 8.0
		if f.get("shield", false):
			worth -= 80.0
			if b._perk(f, "riot_taunt") and b._cheb(f.cell, u.cell) <= BattlePerks.TAUNT:
				worth += 200.0
		for x in range(-1, 2):
			for y in range(-1, 2):
				var c: Vector2i = f.cell + Vector2i(x, y)
				if c == f.cell or not free.has(c) or not reaches(c, f.cell):
					continue
				var s := worth - 0.6 * int(free[c])
				if c != u.cell:
					for w in cones:
						if b.in_cone(w, c):
							s -= 12.0
				if s > top:
					top = s
					out = {"who": f, "cell": c}
	return out


## Can a sword get from this tile to the next one? Not round the corner of a wall.
func reaches(a: Vector2i, c: Vector2i) -> bool:
	if b._cheb(a, c) != 1 or not b.line_of_sight(a, c):
		return false
	if a.x == c.x or a.y == c.y:
		return true
	return b.grid[a.x][c.y] != b.WALL and b.grid[c.x][a.y] != b.WALL


## Could one of them you can see be on him there before your next turn?
func in_reach(at: Vector2i, me: Dictionary) -> Array:
	var out := []
	for u in b.alive(Game.CIS):
		if u.get("kind", "") != "blade" or not u.get("awake", false) or int(u.get("stunned", 0)) > 0 or not b.in_sight(u):
			continue
		if b._cheb(u.cell, at) > int(u.move) + 1:
			continue
		var was: Vector2i = me.cell
		me.cell = at
		var free: Dictionary = b.reachable(u, int(u.move))
		free[u.cell] = 0
		for c in free:
			if reaches(c, at):
				out.append(u.cell)
				break
		me.cell = was
	return out


## The cut. Cover is no help against it; a riot shield is.
func cut(u: Dictionary, who: Dictionary) -> float:
	u.ap = 0
	u.ow = {}
	var out := {"hit": false, "dmg": 0, "blocked": who.get("shield", false), "killed": false}
	var name_: String = u.t.name
	if out.blocked:
		b._log_msg("[color=#8fd0ff]%s: sword blocked by shield[/color]" % who.t.name)
	elif randi() % 100 < HIT and not b.perks.dodges(who, false):
		out.hit = true
		out.dmg = b.perks.hurt(who, int(u.dmg) + randi() % 2)
		out.killed = who.hp <= 0
		if out.killed:
			u.kills = int(u.get("kills", 0)) + 1
			b._log_msg("%s cuts %s down." % [name_, who.t.name])
		else:
			b._log_msg("%s cuts %s for %d." % [name_, who.t.name, int(out.dmg)])
	else:
		b._log_msg("%s: sword attack on %s, missed" % [name_, who.t.name])
	if not b.animate or b.view == null:
		return 0.0
	b.view.show_pair(u, who, 0.0)
	return b.view.close.cut(u, who, out)


# ================================================================ the way round it

## A droideka that still has a shield to lose.
func shielded() -> Dictionary:
	for u in b.alive(Game.CIS):
		if u.has("bubble_max") and not u.get("drained", false):
			return u
	return {}


## From the security console: the shield goes, and stays gone.
func drain(who: String) -> void:
	for u in b.alive(Game.CIS):
		if u.has("bubble_max") and not u.get("drained", false):
			u.drained = true
			u.bubble = 0
			u.bubble_hit = true
			b._log_msg("[color=#7dff9a]%s: droideka power cut, shield offline (%s)[/color]" % [who, u.t.name])
			if b.animate and b.view:
				b.view.shield_cut(u)
