class_name RocketFx
extends RefCounted
## How the rocket B2's rocket looks (DroidRocket has the rules): it stands up,
## the tube comes round and stays on the spot, the ground there goes red. When
## your turn is over the round leaves it, climbs over what is in the way and
## dives into the middle.

const SPEED := 14.0                  # metres a second
const LOFTS := [1.9, 2.6, 3.4, 4.4, 5.6]    # how high it goes over the ground it is after, until nothing is in the way
const BEND := 0.62                   # how far along it is highest
const SHOW := 2.3                    # seconds of him, close up
const SMOKE := Color(0.72, 0.7, 0.68, 0.45)


static func _rig(view: BattleView, u: Dictionary) -> RocketRig:
	return view._units.get(u.t.uid, {}).get("rig") as RocketRig


## It marks s.cell. man: the one of yours who shouts, or {}. Returns how long.
static func aims(view: BattleView, u: Dictionary, s: Dictionary, man: Dictionary) -> float:
	var rig := _rig(view, u)
	var red := func():
		s.seen = true
		view.rules._refresh_ui()
	if rig == null:
		red.call()
		return 0.0
	if view.eyes != null:
		view.eyes.reveal(u)
	var f := view.fighter(u)
	var to := view.cell_pos(s.cell)
	var turn := f.braces(to)
	s.over = bend(view, _shoulder(view, u), to)
	view.after(turn * 0.6, func():
		rig.at = s.over
		Sfx.play_at("servo_turn", rig, 0.0, 0.03))
	view.after(turn, func():
		if f.done or not view.aim.watch(u, SHOW):
			view.look_at_place(view.cell_pos(u.cell))
			return
		# (From him the camera goes straight to where it will land.)
		_home(view, to))
	view.grunt(u, "order", 0.0, 0.5 + turn)
	var t := turn + SHOW + 0.45
	view.after(t, func():
		view.look_at_place(to)
		red.call()
		Sfx.play("alert_red"))
	if not man.is_empty():
		view.call_out(man, "Rocket!", t + 0.55)
		view.grunt(man, "spot", 2.0, t + 0.55)
	return t + 1.5


## Where the camera is when it has seen him close up.
static func _home(view: BattleView, at: Vector3) -> void:
	view._follow = {}
	view._cam_target = Vector3(clampf(at.x, -view._pan.x, view._pan.x), 0.0, clampf(at.z, -view._pan.y, view._pan.y))


static func _shoulder(view: BattleView, u: Dictionary) -> Vector3:
	return view.cell_pos(u.cell) + Vector3(0, 1.55, 0)


## The point it is steered over on its way there: as low as it can and still
## clear what stands between (what it hits in the end is in the red anyway).
static func bend(view: BattleView, from: Vector3, to: Vector3) -> Vector3:
	var out := Vector3.ZERO
	for h: float in LOFTS:
		out = from.lerp(to, BEND)
		out.y = maxf(from.y, to.y) + h - 1.2
		if view.solid == null:
			break
		var last := from + (out - from).normalized() * 0.7
		var free := true
		for i in range(1, 13):
			var p := on_way(from, out, to, i / 12.0)
			if Vector2(p.x - to.x, p.z - to.z).length() < BattleView.CELL * 1.3:
				break
			if not view.solid.between(last, p).is_empty() or view.ground_height(p.x, p.z) > p.y - 0.15:
				free = false
				break
			last = p
		if free:
			break
	return out


static func on_way(from: Vector3, over: Vector3, to: Vector3, k: float) -> Vector3:
	return from.lerp(over, k).lerp(over.lerp(to, k), k)


## It fires, and it lands. Returns how long that takes.
static func fires(view: BattleView, u: Dictionary, c: Vector2i, cells: Array, hits: Array) -> float:
	var rig := _rig(view, u)
	var to := view.cell_pos(c) + Vector3(0, 0.1, 0)
	if rig == null:
		return view.strike(c, cells, hits, false)
	var over: Vector3 = rig.at if rig.at != null else bend(view, _shoulder(view, u), to)
	if view.eyes != null:
		view.eyes.reveal(u)
	var lead := 1.15
	var from0 := _shoulder(view, u)
	var fly := (from0.distance_to(over) + over.distance_to(to)) / SPEED
	var film := view.aim.launch(u, to, view.cell_pos(u.cell), lead, lead + fly)
	if film:
		_home(view, to)
	else:
		view.look_at_place(view.cell_pos(u.cell), 15.0)
	view.after(lead, func():
		var from := rig.muzzle()
		var way := (over - from).normalized()
		rig.fires()
		rig.recoil()
		Sfx.play_at("rocket_launch", rig, 0.0, 0.05)
		view.fx.muzzle(from, way, PerkFx.AMBER, 1.6)
		view.fx.puff(rig.vent(), 7, Color(0.75, 0.73, 0.7, 0.6), 0.7, 1.4, 1.0)
		if not film:
			view.look_at_place(to)
		var sh := RocketRound.new()
		view._fx.add_child(sh)
		sh.scale = Vector3.ONE * 1.25
		sh.look_at_from_position(from, over, Vector3.UP)
		sh.burns()
		view._tw().tween_method(func(k: float):
			if not is_instance_valid(sh) or not sh.is_inside_tree():
				return
			var p := on_way(from, over, to, k)
			if p.distance_to(sh.position) > 0.01:
				sh.look_at_from_position(p, p + (p - sh.position), Vector3.UP)
				sh.scale = Vector3.ONE * 1.25, 0.0, 1.0, fly)
		view.after(fly, sh.spent)
		for i in 6:
			view.after(0.15 + i * 0.13, func(): view.fx.puff(rig.muzzle(), 1, SMOKE, 0.25, 0.35, 1.2)))
	view.after(lead + fly, func():
		view._blast(to, PerkFx.AMBER, 1.0)
		view.scar(to, 4.2, "crater")
		view.fx.shake = maxf(view.fx.shake, 0.6)
		view._blown(to, hits))
	view.after(lead + fly + 0.5, func(): lowers(view, u))
	return lead + fly + 1.4


## The tube comes down: it has fired, or somebody has stopped it.
static func lowers(view: BattleView, u: Dictionary) -> void:
	var rig := _rig(view, u)
	var f := view.fighter(u)
	if rig == null or int(u.hp) <= 0:
		return
	rig.at = null
	rig.loaded = DroidRocket.left(u) > 0
	if f != null:
		f.unbraced(RocketRig.DOWN_IN * 0.5)
