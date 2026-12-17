extends RefCounted
## Space battles: the first stage of a siege, enemy counter-attacks and pirate
## interdictions. They run in real time, slowly (hours, not minutes), and keep
## running while the game is closed. Game (game_state.gd) owns one of these;
## the fullscreen map in scripts/space/space_view.gd only shows and orders.
##
## A battle is a plain Dictionary so it saves with the campaign:
##   {key, pid, kind, label, started, last, units[], pods[], reinforce[], log[], over}
## Map units: the field is 3000 x 2000. Your side arrives at the top, the
## planet (if any) sits below the bottom edge.

const MAP := Vector2(3000, 2000)
const PLANET_POS := Vector2(1500, 2350)
const STEP := 20.0                 # seconds per simulation chunk when catching up
const POD_SPEED := 5.0
const RESCUE_RANGE := 90.0

## dph = damage per hour. Tuned so one Venator against a planet's guard
## ships takes roughly 6 hours.
const SHIPS := {
	"venator":   {"name": "Venator", "hull": 6000, "shield": 3000, "dph": 800, "range": 700, "speed": 2.5, "size": 1.3},
	"mixoo":     {"name": "Frigate", "hull": 1500, "shield": 500, "dph": 300, "range": 550, "speed": 5.0, "size": 0.55, "rescue": true},
	"frigate":   {"name": "Frigate", "hull": 1800, "shield": 600, "dph": 400, "range": 600, "speed": 4.0, "size": 0.6},
	"shuttle":   {"name": "Shuttle", "hull": 800, "shield": 300, "dph": 120, "range": 450, "speed": 7.0, "size": 0.4},
	"dropship":  {"name": "Dropship", "hull": 1400, "shield": 500, "dph": 120, "range": 400, "speed": 5.0, "size": 0.6, "rescue": true},
	"command":   {"name": "Command ship", "hull": 9000, "shield": 4000, "dph": 700, "range": 800, "speed": 2.0, "size": 1.5},
	"arc170":    {"name": "ARC-170 squadron", "hull": 300, "shield": 0, "dph": 250, "range": 260, "speed": 14.0, "size": 0.18, "fighter": true},
	"battery":   {"name": "Orbital battery", "hull": 2500, "shield": 800, "dph": 300, "range": 800, "speed": 0.0, "size": 0.5},
	"munificent": {"name": "Munificent frigate", "hull": 3000, "shield": 1200, "dph": 600, "range": 650, "speed": 2.5, "size": 1.0},
	"lucrehulk": {"name": "Lucrehulk battleship", "hull": 14000, "shield": 6000, "dph": 1600, "range": 850, "speed": 1.4, "size": 2.4},
	"providence": {"name": "Providence carrier", "hull": 7000, "shield": 3000, "dph": 1200, "range": 750, "speed": 2.0, "size": 1.6},
	"vulture":   {"name": "Vulture droid swarm", "hull": 400, "shield": 0, "dph": 200, "range": 250, "speed": 12.0, "size": 0.18, "fighter": true},
	"hutt_cruiser": {"name": "Hutt cruiser", "hull": 4000, "shield": 1500, "dph": 700, "range": 650, "speed": 2.2, "size": 1.2},
	"gunship":   {"name": "Cartel gunship", "hull": 900, "shield": 200, "dph": 300, "range": 400, "speed": 7.0, "size": 0.45},
	"corsair":   {"name": "Corsair", "hull": 900, "shield": 200, "dph": 300, "range": 400, "speed": 7.0, "size": 0.45},
	"pirate_frigate": {"name": "Pirate frigate", "hull": 2000, "shield": 500, "dph": 450, "range": 550, "speed": 3.5, "size": 0.8},
}

var g   # the Game autoload

func _init(game) -> void:
	g = game


# ================================================================ starting

static func stats(kind: String) -> Dictionary:
	return SHIPS.get(kind, SHIPS.munificent)


func _unit(side: String, kind: String, pos: Vector2, extra := {}) -> Dictionary:
	var s := stats(kind)
	var u := {
		"id": g.next_space_id(), "side": side, "kind": kind, "name": s.name,
		"hull": float(s.hull), "max_hull": float(s.hull), "shield": float(s.shield), "max_shield": float(s.shield),
		"dph": float(s.dph), "range": float(s.range), "speed": float(s.speed),
		"pos": pos, "order": {"type": "attack"}, "target": -1, "gone": false,
	}
	u.merge(extra, true)
	return u


## An enemy ship with its crew's experience: veterans hit harder, last longer
## and unlock more abilities (Galaxy.SHIP_ABILITIES). Hutt crews start blooded.
func _enemy_unit(side: String, kind: String, pos: Vector2, xp: int, extra := {}) -> Dictionary:
	var u := _unit(side, kind, pos, extra)
	var lvl := Galaxy.enemy_level(xp)
	if side == g.HUTT:
		lvl = mini(4, lvl + 1)
	u.xp = xp
	u.rep_level = lvl
	u.dph *= 1.0 + 0.12 * lvl
	u.max_hull *= 1.0 + 0.10 * lvl
	u.hull = u.max_hull
	if lvl > 0:
		u.name = "%s %s" % [Galaxy.ENEMY_RANKS[lvl], u.name]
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
		u.hull = float(a.get("hull", u.max_hull))
		u.shield = float(a.get("shield", u.max_shield))
		u.dph *= 1.0 + 0.15 * g.ship_rep_level(a)
		if g.ship_has(a, "guns"):
			u.dph *= 1.25
		if g.ship_has(a, "plating"):
			u.max_hull *= 1.3
			u.hull = float(a.get("hull", u.max_hull))
		u.hull = minf(u.hull, u.max_hull)
		if stats(kind).get("rescue", false) or g.ship_has(a, "recovery"):
			u.rescue = true
		out.append(u)
		i += 1
	return out


## Starts (or joins) the space battle at a world. kind: siege, defence, clash, scout.
func start_at(pid: String, kind: String, only_army: Dictionary = {}) -> Dictionary:
	if g.battles.has(pid):
		return g.battles[pid]
	var p: Dictionary = g.planets[pid]
	var mine: Array = [only_army] if not only_army.is_empty() else g.armies_at(pid, g.REPUBLIC)
	var defending: bool = p.owner == g.REPUBLIC or p.owner == g.ALLY
	var b := {"key": pid, "pid": pid, "kind": kind, "label": p.name, "started": g._now(), "last": g._now(),
		"units": [], "pods": [], "reinforce": [], "log": [], "over": "", "planet": true, "sfx": {}}
	if defending:
		var plan: Dictionary = p.get("defence_plan", {})
		b.units.append_array(_republic_units(mine, false, plan.get("formation", "line"), plan.get("layout", {})))
		for k in g.defence_of(pid) - _venators(mine):
			b.units.append(_unit(g.REPUBLIC, "battery", Vector2(700 + k * 400, 1750), {"doctrine": plan.get("battery_doctrine", "nearest")}))
		for k in mini(g.fighters_at(pid), 6):
			b.units.append(_unit(g.REPUBLIC, "arc170", Vector2(1200 + k * 120, 1550), {"doctrine": "fighters"}))
	else:
		b.units.append_array(_republic_units(mine, true, g.fleet_formation(mine)))
	# The enemy: the world's guard ships, plus any fleets in orbit.
	var y_enemy := 300.0 if defending else 1450.0
	var n := 0
	var fleet: Array = p.get("fleet", [])
	for i in fleet.size():
		var e: Dictionary = fleet[i]
		var u := _enemy_unit(p.owner, e.kind, Vector2(900 + n * 300, y_enemy + (n % 2) * 90), int(e.get("xp", 0)), {"planet_slot": i})
		u.hull = minf(float(e.get("hull", u.max_hull)), u.max_hull)
		b.units.append(u)
		n += 1
	for a in g.enemies_at(pid):
		for i in a.get("ships", []).size():
			var e: Dictionary = a.ships[i]
			var u := _enemy_unit(a.faction, e.kind, Vector2(900 + n * 300, y_enemy + (n % 2) * 90), int(e.get("xp", 0)), {"army_id": a.id, "ship_slot": i})
			u.hull = minf(float(e.get("hull", u.max_hull)), u.max_hull)
			b.units.append(u)
			n += 1
	# Bring a bigger fleet and they call in more ships: bigger battles last longer.
	var capitals := 0
	for u in b.units:
		if u.side == g.REPUBLIC and not stats(u.kind).get("fighter", false) and u.kind != "battery":
			capitals += 1
	if not defending and p.owner == g.CIS:
		for k in maxi(0, capitals - 1):
			b.reinforce.append({"at": g._now() + 3600.0 * (k + 1), "kind": "munificent", "side": g.CIS})
	if g.intel_level(pid) >= 100:
		for u in b.units:
			if u.side == g.REPUBLIC:
				u.dph *= 1.15   # full scouting intel: you know their weak spots
	b.rep_top = not defending
	_log(b, "Battle begins over %s." % p.name)
	g.battles[pid] = b
	return b


## Reinforcements: one of your ships drops out of hyperspace into a battle
## that is already running. It arrives at your edge of the map.
func join(b: Dictionary, a: Dictionary) -> void:
	for u in b.units:
		if u.get("army_id", -1) == a.id and u.side == g.REPUBLIC and not u.gone and u.hull > 0.0:
			return   # already fighting here
	var top: bool = b.get("rep_top", b.kind != "defence")
	var fresh := _republic_units([a], top)
	for u in fresh:
		u.pos = Vector2(randf_range(700, 2300), 70.0 if top else 1930.0)
		b.units.append(u)
	if not fresh.is_empty():
		_log(b, "Reinforcements! %s drops out of hyperspace and joins the fight." % a.name)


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
		"planet": false, "army_id": a.id, "pod_dest": g.nearest_world(a), "sfx": {}}
	b.units.append_array(_republic_units([a], true))
	for i in enc.ships.size():
		b.units.append(_enemy_unit(g.PIRATE, enc.ships[i], Vector2(1000 + i * 350, 1300 + (i % 2) * 120), int(enc.get("xp", 0))))
	_log(b, "%s's raiders close in." % enc.captain)
	g.battles[key] = b
	return b


# ================================================================ running

## Runs every battle forward to `until` (unix time), in chunks.
func advance_all(until: float) -> void:
	for key in g.battles.keys():
		var b: Dictionary = g.battles[key]
		while b.over == "" and b.last < until:
			var dt := minf(STEP, until - b.last)
			step(b, dt)
			b.last += dt
		if b.over != "":
			_finish(b)


func alive(b: Dictionary, side: String = "") -> Array:
	return b.units.filter(func(u): return not u.gone and u.hull > 0.0 and (side == "" or _same(u.side, side)))


func _same(a: String, b: String) -> bool:
	if b == "enemy":
		return a != g.REPUBLIC
	return a == b


func _foes_of(b: Dictionary, u: Dictionary) -> Array:
	var list := alive(b, "enemy") if u.side == g.REPUBLIC else alive(b, g.REPUBLIC)
	return list.filter(func(f): return not _active(b, f, "ghost"))


## Side-wide effects (coordinate fire, spotting, jamming) live on the battle.
func _side_fx(b: Dictionary, side: String, id: String) -> bool:
	var grp := "rep" if side == g.REPUBLIC else "foe"
	return float(b.get("sfx", {}).get(grp + "_" + id, 0.0)) > b.last


func _set_side_fx(b: Dictionary, side: String, id: String, until: float) -> void:
	if not b.has("sfx"):
		b.sfx = {}
	b.sfx[("rep" if side == g.REPUBLIC else "foe") + "_" + id] = until


## Picks a target the way the ship's doctrine says.
func pick_target(u: Dictionary, foes: Array) -> Dictionary:
	if foes.is_empty():
		return {}
	var doctrine: String = u.get("doctrine", "nearest")
	var pool := foes
	match doctrine:
		"capitals":
			var caps := foes.filter(func(f): return not stats(f.kind).get("fighter", false))
			if not caps.is_empty():
				pool = caps
		"fighters":
			var fs := foes.filter(func(f): return stats(f.kind).get("fighter", false) or stats(f.kind).size < 0.5)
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


func step(b: Dictionary, dt: float) -> void:
	var now: float = b.last + dt
	for r in b.reinforce.duplicate():
		if now >= r.at:
			b.reinforce.erase(r)
			b.units.append(_unit(r.side, r.kind, Vector2(randf_range(600, 2400), 1500.0)))
			_log(b, "Enemy reinforcements: a %s drops out of hyperspace." % stats(r.kind).name)
	for u in alive(b):
		# Ships you ordered away jump out once they've regrouped.
		if u.side == g.REPUBLIC and u.has("army_id"):
			var a: Dictionary = g.army_by_id(u.army_id)
			if a.has("recall") and now >= float(a.recall.at):
				u.gone = true
				u.recalled = true
				a.hull = maxf(1.0, u.hull)
				a.shield = u.shield
				_log(b, "%s regrouped and jumped out." % u.name)
				g.recall_now(a)
				continue
		_auto_abilities(b, u, now)
		_act(b, u, dt)
	_move_pods(b, dt)
	if alive(b, g.REPUBLIC).is_empty():
		b.over = "enemy"
	elif alive(b, "enemy").is_empty() and b.reinforce.is_empty():
		b.over = g.REPUBLIC


func _act(b: Dictionary, u: Dictionary, dt: float) -> void:
	# Shields come back slowly (much faster with power diverted to them).
	var regen := 0.32 if _active(b, u, "shields") else 0.08
	u.shield = minf(u.max_shield, u.shield + u.max_shield * regen / 3600.0 * dt)
	var order: Dictionary = u.order
	var foes := _foes_of(b, u)
	if order.type == "retreat":
		var edge := Vector2(u.pos.x, -60.0 if u.side == g.REPUBLIC else MAP.y + 60.0)
		_move_toward(u, edge, dt)
		if u.pos.distance_to(edge) < 20.0:
			u.gone = true
			_log(b, "%s jumped clear of the battle." % u.name)
		_fire(b, u, foes, dt)
		return
	if order.type == "rescue" and not b.pods.is_empty():
		var near := _nearest_pod(b, u.pos)
		_move_toward(u, near.pos, dt)
		_fire(b, u, foes, dt)
		return
	if order.type == "move":
		_move_toward(u, order.point, dt)
		if u.pos.distance_to(order.point) < 10.0:
			u.order = {"type": "hold"}
		_fire(b, u, foes, dt)
		return
	# attack / hold / focus
	var target := {}
	if order.type == "focus":
		target = unit_by_id(b, order.target)
		if target.is_empty() or target.hull <= 0.0 or target.gone:
			u.order = {"type": "attack"}
			target = {}
	if target.is_empty():
		var cur := unit_by_id(b, u.target)
		# Stick with a target while it lives (no flip-flopping every step).
		if not cur.is_empty() and cur.hull > 0.0 and not cur.gone and foes.has(cur) and u.get("doctrine", "nearest") != "nearest":
			target = cur
		else:
			target = pick_target(u, foes)
	if target.is_empty():
		return
	u.target = target.id
	var d: float = u.pos.distance_to(target.pos)
	if order.type != "hold" and u.get("doctrine", "") != "guard" and d > u.range * 0.85:
		_move_toward(u, target.pos, dt)
	_fire(b, u, foes, dt)


func _fire(b: Dictionary, u: Dictionary, foes: Array, dt: float) -> void:
	var target := unit_by_id(b, u.target)
	if target.is_empty() or target.hull <= 0.0 or target.gone or u.pos.distance_to(target.pos) > u.range or not foes.has(target):
		target = _nearest(u.pos, foes)
		if target.is_empty() or u.pos.distance_to(target.pos) > u.range:
			u.firing = false
			return
		u.target = target.id
	u.firing = true
	var dmg: float = u.dph / 3600.0 * dt * randf_range(0.85, 1.15)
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
	# Fighters chew up fighters, capital guns struggle to track them.
	var small: bool = stats(target.kind).get("fighter", false)
	if small and not stats(u.kind).get("fighter", false):
		dmg *= 2.0 if _active(b, u, "flak") else 0.5
	var soak := minf(target.shield, dmg)
	target.shield -= soak
	target.hull -= dmg - soak
	if target.hull <= 0.0:
		target.hull = 0.0
		_destroyed(b, target)


func _destroyed(b: Dictionary, u: Dictionary) -> void:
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
		_log(b, "Mixoo-1 is crippled and limps out of the fight.")
		return
	# Everyone aboard scrambles for the escape pods.
	for sq in a.squads:
		if sq.troopers.is_empty():
			continue
		b.pods.append({"pos": u.pos + Vector2(randf_range(-40, 40), randf_range(-40, 40)), "squad": sq.name,
			"troopers": sq.troopers.duplicate(), "phase": sq.get("phase", "")})
	_log(b, "Escape pods away from %s!" % u.name)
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


func _move_toward(u: Dictionary, to: Vector2, dt: float) -> void:
	if u.speed <= 0.0:
		return
	var d: Vector2 = to - u.pos
	var stepv: float = u.speed * dt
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
					a.squads.append({"name": pod.squad, "phase": pod.phase, "troopers": pod.troopers})
					b.pods.erase(pod)
					_log(b, "%s picked up an escape pod: %s." % [u.name, pod.squad])
					break
		if b.pods.has(pod) and pod.pos.distance_to(dest) < 140.0:
			b.pods.erase(pod)
			g.pods_landed(b, pod)


func _log(b: Dictionary, text: String) -> void:
	b.log.push_front({"at": b.last, "text": text})
	if b.log.size() > 40:
		b.log.resize(40)


## Rough guess at how long is left, from both sides' firepower.
func time_left(b: Dictionary) -> float:
	var mine := 0.0
	var theirs := 0.0
	var hp_mine := 0.0
	var hp_theirs := 0.0
	for u in alive(b):
		if u.side == g.REPUBLIC:
			mine += u.dph
			hp_mine += u.hull + u.shield
		else:
			theirs += u.dph
			hp_theirs += u.hull + u.shield
	var t1 := hp_theirs / maxf(mine, 1.0)
	var t2 := hp_mine / maxf(theirs, 1.0)
	return minf(t1, t2) * 3600.0 * 1.3


# ================================================================ wrapping up

func _finish(b: Dictionary) -> void:
	g.battles.erase(b.key)
	var won: bool = b.over == g.REPUBLIC
	# Your ships: keep their damage, lose the destroyed ones.
	for u in b.units:
		if u.side != g.REPUBLIC or not u.has("army_id"):
			continue
		var a: Dictionary = g.army_by_id(u.army_id)
		if a.is_empty():
			continue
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
		if won and u.hull > 0.0:
			g.ship_rep_gain(a, 3 if b.kind != "pirate" else 2)
		if u.get("disabled", false) or (u.gone and not won):
			g.ship_retreat(a)
	# Pods still drifting reach the nearest world.
	for pod in b.pods:
		g.pods_landed(b, pod)
	b.pods.clear()
	# The enemy: write back the guard ships and fleets that survived.
	# Surviving enemy crews learn: more if they killed your capital ships.
	var kills := 0
	for u in b.units:
		if u.side == g.REPUBLIC and u.hull <= 0.0 and not stats(u.kind).get("fighter", false):
			kills += 1
	var xp_gain := 3 + 4 * kills + (3 if not won else 0)
	if b.pid != "":
		var p: Dictionary = g.planets[b.pid]
		var keep := []
		for u in b.units:
			if u.has("planet_slot") and u.hull > 0.0:
				keep.append({"kind": u.kind, "hull": u.hull, "xp": int(u.get("xp", 0)) + xp_gain})
		if p.has("fleet"):
			p.fleet = keep
		for a in g.enemies_at(b.pid):
			if not a.has("ships"):
				continue
			var left := []
			for u in b.units:
				if u.get("army_id", -1) == a.id and u.has("ship_slot") and u.hull > 0.0:
					left.append({"kind": u.kind, "hull": u.hull, "xp": int(u.get("xp", 0)) + xp_gain})
			a.ships = left
			if left.is_empty() and won:
				# Their transports are gone: the droids aboard go down with them.
				g.armies.erase(a)
	g.space_battle_over(b, won)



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


## Fire an ability. Returns false if it's locked or still cooling down.
func use_ability(b: Dictionary, u: Dictionary, id: String) -> bool:
	var ab := {}
	for x in abilities(u):
		if x.id == id:
			ab = x
	if ab.is_empty() or not ability_ready(b, u, ab) or u.hull <= 0.0 or u.gone:
		return false
	var target := unit_by_id(b, u.get("target", -1))
	if id in ["ion", "scan"] and (target.is_empty() or target.hull <= 0.0):
		var foes := _foes_of(b, u)
		target = pick_target(u, foes)
		if target.is_empty():
			return false
	if not u.has("cd"):
		u.cd = {}
	if not u.has("fx"):
		u.fx = {}
	u.cd[id] = b.last + ab.cd
	if ab.has("dur") and not id in ["coordinate", "spot", "jam", "scan"]:
		u.fx[id] = b.last + ab.dur
	var friends := alive(b, u.side) if u.side == g.REPUBLIC else alive(b, "enemy")
	match id:
		"launch":
			for k in 2:
				b.units.append(_unit(u.side, "arc170", u.pos + Vector2(randf_range(-80, 80), 60), {"name": "ARC-170 squadron", "carrier": u.id, "doctrine": "fighters"}))
			_log(b, "%s launches ARC-170 squadrons!" % u.name)
		"vultures":
			for k in 2:
				b.units.append(_unit(u.side, "vulture", u.pos + Vector2(randf_range(-80, 80), -60)))
			_log(b, "%s launches vulture droids!" % u.name)
		"coordinate":
			_set_side_fx(b, u.side, "coordinate", b.last + ab.dur)
			_log(b, "%s coordinates the fleet's fire: +25%% damage." % u.name)
		"spot":
			_set_side_fx(b, u.side, "spot", b.last + ab.dur)
			_log(b, "%s is spotting for the fleet." % u.name)
		"jam":
			_set_side_fx(b, "enemy" if u.side == g.REPUBLIC else g.REPUBLIC, "jammed", b.last + ab.dur)
			_set_side_fx(b, g.CIS if u.side == g.REPUBLIC else g.REPUBLIC, "jammed", b.last + ab.dur)
			_log(b, "%s jams the enemy's targeting." % u.name)
		"scan":
			if not target.has("fx"):
				target.fx = {}
			target.fx.scan = b.last + ab.dur
			_log(b, "%s marks %s: weak points found." % [u.name, target.name])
		"ion":
			target.shield *= 0.4
			_log(b, "%s hits %s with an ion volley: shields failing!" % [u.name, target.name])
		"rally":
			for f in friends:
				f.shield = minf(f.max_shield, f.shield + f.max_shield * 0.3)
			_log(b, "%s rallies the fleet: shields back up." % u.name)
		"repairs":
			for f in friends:
				f.hull = minf(f.max_hull, f.hull + f.max_hull * 0.12)
			_log(b, "%s sends repair teams across the fleet." % u.name)
		"repair":
			u.hull = minf(u.max_hull, u.hull + u.max_hull * 0.2)
			_log(b, "%s's damage control teams patch the hull." % u.name)
		"tractor":
			var got := 0
			var a: Dictionary = g.army_by_id(u.get("army_id", -1))
			for pod in b.pods.duplicate():
				if pod.pos.distance_to(u.pos) < 900.0 and not a.is_empty():
					a.squads.append({"name": pod.squad, "phase": pod.phase, "troopers": pod.troopers})
					b.pods.erase(pod)
					got += 1
			_log(b, "%s's tractor beam pulls in %d escape pod%s." % [u.name, got, "" if got == 1 else "s"])
		"shields":
			_log(b, "%s diverts power to the shields." % u.name)
		"broadside":
			_log(b, "%s opens up with a full broadside!" % u.name)
		"evade":
			_log(b, "%s breaks into evasive manoeuvres." % u.name)
		"flak":
			_log(b, "%s fills the sky with point-defence fire." % u.name)
		"ghost":
			_log(b, "%s goes dark." % u.name)
	return true


## Captains (and the droid brains) use abilities when they make sense.
## Your ships only do this on their own while auto is on.
func _auto_abilities(b: Dictionary, u: Dictionary, now: float) -> void:
	if u.side == g.REPUBLIC and not b.get("auto", true):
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
			"launch", "vultures", "coordinate", "jam", "spot", "broadside", "scan":
				go = close
			"ion":
				var t := unit_by_id(b, u.get("target", -1))
				go = close and not t.is_empty() and t.shield > t.max_shield * 0.5
			"shields":
				go = u.shield < u.max_shield * 0.25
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
