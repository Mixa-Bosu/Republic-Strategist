class_name BattleCam
extends Camera3D
## The camera of the space battle map (v0.60, Casper: "lets also add 360 view
## to the space battles"). It circles a point, all the way round and right
## over or under the fight:
##
##   hold the right mouse button and drag   turn and tilt
##   middle mouse drag, WASD                slide over the battle
##   Q / E, Z / X                           turn, tilt
##   wheel                                  zoom (towards the mouse)
##   double-click a ship                    lock on and circle her
##   Home                                   back to the start
##
## `focus`, `dist`, `yaw` and `pitch` are where it wants to be; it glides
## there. yaw 0 looks up the map (+Z) and pitch is how far down it looks, in
## degrees (negative = from below).
##
## The film camera (C) cuts between shots of the fight on its own; see
## _next_shot().

const PITCH_MIN := -70.0
const PITCH_MAX := 88.0
const DIST_MIN := 2.2
const DIST_MAX := 92.0
const FIELD := Vector2(36, 27)      ## how far out the focus may slide
const START := {"dist": 34.0, "yaw": 0.0, "pitch": 32.0}

var focus := Vector3.ZERO
var dist := 34.0
var yaw := 0.0
var pitch := 32.0
var lock: Node3D = null             ## the ship it circles (null: free)
var lock_size := 1.0
var avoid := Vector3.ZERO           ## the planet: it never flies through
var avoid_r := 0.0

var film := false                   ## the film camera is on
var subjects: Callable              ## -> Array of {node, size, foe, fighter, heat, at}
var _shot := {}
var _shot_t := 0.0
var _last_kind := ""

var _f := Vector3.ZERO
var _d := 34.0
var _y := 0.0
var _p := 32.0
var _shake := 0.0
var _t := 0.0


func _init() -> void:
	fov = 50.0
	near = 0.08
	far = 1400.0


# ---------------------------------------------------------------- moving it

func snap() -> void:
	_f = focus
	_d = dist
	_y = yaw
	_p = pitch
	_place()


func home(at := Vector3.ZERO) -> void:
	lock = null
	film = false
	fov = 50.0
	focus = at
	dist = START.dist
	pitch = START.pitch
	yaw = START.yaw + 360.0 * roundf((_y - START.yaw) / 360.0)   # the short way round


## How far back it has to stand, looking as it does now, to have all these
## places on screen and clear of the panels round the edge.
func dist_for(places: Array) -> float:
	var y := deg_to_rad(yaw)
	var p := deg_to_rad(pitch)
	var fwd := Vector3(sin(y) * cos(p), -sin(p), cos(y) * cos(p))
	var side := Vector3(-cos(y), 0, sin(y))
	var up := side.cross(fwd)
	var tall := tan(deg_to_rad(fov) * 0.5)
	var view := get_viewport().get_visible_rect().size if is_inside_tree() else Vector2(16, 9)
	var wide := tall * view.x / view.y
	var need := 0.0
	for at in places:
		var d: Vector3 = at - focus
		var h := d.dot(up)
		need = maxf(need, absf(d.dot(side)) / (wide * 0.76) - d.dot(fwd))
		need = maxf(need, absf(h) / (tall * (0.8 if h > 0.0 else 0.5)) - d.dot(fwd))
	return need


## Grab the scene and turn it.
func turn(by: Vector2) -> void:
	yaw -= by.x * 0.26
	pitch = clampf(pitch + by.y * 0.2, PITCH_MIN, PITCH_MAX)


## Directions on the battle plane as the camera sees them.
func right() -> Vector3:
	var a := deg_to_rad(_y)
	return Vector3(-cos(a), 0, sin(a))


func ahead() -> Vector3:
	var a := deg_to_rad(_y)
	return Vector3(sin(a), 0, cos(a))


## Slide over the battle: `by` in pixels of mouse travel.
func drag(by: Vector2) -> void:
	lock = null
	var k := 0.0018 * _d
	_slide((right() * -by.x + ahead() * by.y) * k)


func pan(dir: Vector2, delta: float) -> void:
	lock = null
	_slide((right() * dir.x + ahead() * dir.y) * delta * clampf(_d, 6.0, 60.0) * 0.75)


func _slide(by: Vector3) -> void:
	focus += by
	focus.x = clampf(focus.x, -FIELD.x, FIELD.x)
	focus.z = clampf(focus.z, -FIELD.y, FIELD.y)


## steps > 0 = closer. `at` is the spot on the battle plane under the mouse
## (or null): zooming in heads for it.
func zoom(steps: float, at = null) -> void:
	var before := dist
	dist = clampf(dist * pow(0.88, steps), DIST_MIN if lock == null else maxf(DIST_MIN, lock_size * 0.75), DIST_MAX)
	if at != null and lock == null and steps > 0.0:
		var to: Vector3 = at
		_slide((to - focus).limit_length(before) * (1.0 - dist / before))
		focus.y = lerpf(focus.y, 0.0, 0.2)


func go(at: Vector3, how_far := -1.0) -> void:
	lock = null
	focus = Vector3(clampf(at.x, -FIELD.x, FIELD.x), at.y, clampf(at.z, -FIELD.y, FIELD.y))
	if how_far > 0.0:
		dist = how_far


func lock_on(node: Node3D, size: float) -> void:
	lock = node
	lock_size = size
	dist = clampf(minf(dist, size * 2.6), size * 1.1, DIST_MAX)


## A blast at `at`: near ones rattle the view.
func shake(power: float, at: Vector3) -> void:
	_shake = minf(1.2, _shake + power / (1.0 + global_position.distance_to(at) * 0.09))


# ---------------------------------------------------------------- every frame

func frame(delta: float) -> void:
	_t += delta
	_shake = maxf(0.0, _shake - delta * 1.6 * maxf(0.35, _shake))
	if film and _film(delta):
		return
	if lock != null:
		if is_instance_valid(lock) and lock.is_inside_tree():
			focus = lock.global_position
		else:
			lock = null
	if lock == null:
		focus.y = lerpf(focus.y, 0.0, 1.0 - exp(-delta * 1.5))
	var k := 1.0 - exp(-delta * 9.0)
	_f = _f.lerp(focus, k)
	_d = lerpf(_d, dist, k)
	_y = lerpf(_y, yaw, k)
	_p = lerpf(_p, pitch, k)
	fov = lerpf(fov, 50.0, k)
	_place()


func _place() -> void:
	var a := deg_to_rad(_y)
	var p := deg_to_rad(_p)
	var at := _f + Vector3(-sin(a) * cos(p), sin(p), -cos(a) * cos(p)) * _d
	at = _clear(at)
	# Straight down there is no "up" to hold on to: use the way it faces.
	var up := Vector3.UP if absf(_p) < 80.0 else Vector3(sin(a), 0, cos(a)) * signf(_p)
	look_at_from_position(at, _f, up)
	_rattle()


func _clear(at: Vector3) -> Vector3:
	if avoid_r > 0.0:
		var out := at - avoid
		if out.length() < avoid_r * 1.04:
			return avoid + out.normalized() * avoid_r * 1.04
	return at


func _rattle() -> void:
	if _shake <= 0.002:
		return
	var s := _shake * _shake * 0.05
	rotate_object_local(Vector3.RIGHT, sin(_t * 47.0) * s)
	rotate_object_local(Vector3.UP, sin(_t * 39.0 + 1.3) * s)
	rotate_object_local(Vector3.BACK, sin(_t * 31.0 + 0.4) * s * 0.7)


# ---------------------------------------------------------------- the film camera

func start_film() -> void:
	film = true
	lock = null
	_shot = {}


## Back to the player's own view, from where the film camera is now.
func stop_film() -> void:
	if not film:
		return
	film = false
	var fwd := -global_basis.z
	_d = clampf(global_position.distance_to(_f), 8.0, DIST_MAX) if not _shot.is_empty() else _d
	_f = global_position + fwd * _d
	_y = rad_to_deg(atan2(fwd.x, fwd.z))
	_p = clampf(rad_to_deg(asin(clampf(-fwd.y, -1.0, 1.0))), PITCH_MIN, PITCH_MAX)
	focus = Vector3(clampf(_f.x, -FIELD.x, FIELD.x), 0.0, clampf(_f.z, -FIELD.y, FIELD.y))
	yaw = _y
	pitch = maxf(_p, 18.0)
	dist = maxf(_d, 20.0)


## Something worth seeing has just happened (a big ship going down): cut to
## it, unless the shot has only just begun.
func film_cut(node: Node3D, size: float) -> void:
	if film and _shot_t > 1.6 and _last_kind != "blast":
		_begin("blast", {"node": node, "size": size, "at": node.global_position}, {}, 6.5)


func _film(delta: float) -> bool:
	_shot_t += delta
	var dead: bool = _shot.is_empty() or _shot_t > float(_shot.long)
	if not dead and _shot.kind != "blast":
		var n = _shot.a.node
		dead = not is_instance_valid(n) or not (n as Node3D).visible
	if dead and not _next_shot():
		return false
	var u := clampf(_shot_t / float(_shot.long), 0.0, 1.0)
	var a: Dictionary = _shot.a
	if is_instance_valid(a.node):
		a.at = (a.node as Node3D).global_position
	var at: Vector3 = a.at
	var size: float = a.size
	var side: float = _shot.side
	var fwd: Vector3 = _shot.fwd
	if is_instance_valid(a.node) and _shot.kind in ["chase", "shoulder", "bow"]:
		fwd = fwd.slerp((a.node as Node3D).global_basis.z.normalized(), 1.0 - exp(-delta * 1.4)).normalized()
		_shot.fwd = fwd
	var out := fwd.cross(Vector3.UP).normalized() * side
	var eye := at
	var to := at
	match String(_shot.kind):
		"flank":     # slides along her side
			eye = at + out * size * 0.95 + fwd * size * lerpf(0.75, -0.35, u) + Vector3.UP * size * 0.16
			to = at + fwd * size * lerpf(0.2, -0.05, u)
		"bow":       # low off the bow, the ship coming on over you
			eye = at + fwd * size * lerpf(1.15, 0.95, u) + out * size * 0.34 + Vector3.DOWN * size * 0.1
			to = at + Vector3.UP * size * 0.04
		"shoulder":  # over her bridge at whoever she is fighting
			var foe: Vector3 = at + fwd * 10.0
			if not _shot.b.is_empty() and is_instance_valid(_shot.b.node):
				foe = (_shot.b.node as Node3D).global_position
			var line := (foe - at).normalized()
			var wide := line.cross(Vector3.UP).normalized() * side
			eye = at - line * size * lerpf(0.95, 0.8, u) + wide * size * 0.42 + Vector3.UP * size * lerpf(0.3, 0.38, u)
			to = at.lerp(foe, 0.55)
		"chase":     # on a fighter's tail
			eye = at - fwd * size * 3.4 + Vector3.UP * size * 0.9 + out * size * 0.8
			to = at + fwd * size * 5.0
		"wide":
			var w: float = float(_shot.turn) + u * 0.32 * side
			eye = at + Vector3(sin(w), 0.34, cos(w)) * size * 3.2
			to = at
		"blast":
			var w: float = float(_shot.turn) + u * 0.22 * side
			eye = at + Vector3(sin(w), 0.22, cos(w)) * size * lerpf(1.75, 2.3, u)
			to = at
	if _shot_t <= delta * 1.5:
		_shot.eye = eye
		_shot.to = to
	# A heavy camera: it eases after what it films.
	var k := 1.0 - exp(-delta * (6.0 if _shot.kind == "chase" else 3.5))
	_shot.eye = (_shot.eye as Vector3).lerp(eye, k)
	_shot.to = (_shot.to as Vector3).lerp(to, k)
	fov = float(_shot.fov)
	_f = _shot.to
	if (_shot.eye as Vector3).distance_to(_shot.to) > 0.01:
		look_at_from_position(_clear(_shot.eye), _shot.to, Vector3.UP)
	_rattle()
	return true


func _next_shot() -> bool:
	var list: Array = subjects.call() if subjects.is_valid() else []
	if list.is_empty():
		return false
	var ships := list.filter(func(s): return not s.fighter)
	var wings := list.filter(func(s): return s.fighter)
	var kinds := ["flank", "bow", "shoulder", "wide", "chase", "flank", "shoulder", "chase"]
	kinds.shuffle()
	for kind in kinds:
		if kind == _last_kind:
			continue
		var pool: Array = wings if kind == "chase" else ships
		if pool.is_empty():
			continue
		# The busiest of a few picks: ships that are firing or burning.
		var a: Dictionary = pool.pick_random()
		for i in 2:
			var o: Dictionary = pool.pick_random()
			if float(o.heat) > float(a.heat):
				a = o
		var b := {}
		if kind == "shoulder":
			var foes := ships.filter(func(s): return s.foe != a.foe)
			if foes.is_empty():
				continue
			foes.sort_custom(func(x, y): return x.at.distance_to(a.at) < y.at.distance_to(a.at))
			b = foes[0]
		if kind == "wide":
			a = a.duplicate()
			a.size = maxf(float(a.size), 5.0)
		_begin(kind, a, b, randf_range(5.0, 7.5))
		return true
	_begin("wide", list[0], {}, 6.0)
	return true


func _begin(kind: String, a: Dictionary, b: Dictionary, long: float) -> void:
	_last_kind = kind
	_shot_t = 0.0
	var fwd := Vector3.FORWARD
	if is_instance_valid(a.node):
		fwd = (a.node as Node3D).global_basis.z.normalized()
	_shot = {"kind": kind, "a": a, "b": b, "long": long, "side": [-1.0, 1.0].pick_random(), "fwd": fwd,
		"turn": randf() * TAU, "fov": {"flank": 42.0, "bow": 46.0, "shoulder": 40.0, "chase": 58.0, "wide": 38.0, "blast": 40.0}[kind],
		"eye": Vector3.ZERO, "to": Vector3.ZERO}
