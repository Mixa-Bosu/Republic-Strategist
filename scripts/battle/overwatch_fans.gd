class_name OverwatchFans
extends MeshInstance3D
## The overwatch cones on the ground: yours blue, theirs red. What a droid sees
## that hasn't noticed anybody is a paler red (ColdAlarms).
##
## The rules say at once who watches where, and at once when that is over; what
## there is to see runs behind. So a droid's cone waits until it has got to its
## place and then folds open, a cone that has caught somebody stays until the
## shot, and one that is over fades away.

const OPENS := 0.55            # seconds
const SHUTS := 0.35
const SEG := 18
const RINGS := 4               # the film over a cone follows the ground in so many steps from him
const BEHIND := 0.3            # what is left of it behind a crate or a man

var view: Node3D               # BattleView: cell_pos, ground_height and its brushes
var _clock := 0.0
var _fans := {}                # uid -> {cone, k: how far open, a: how solid, on}
var _wait := {}                # uid -> when it may be seen
var _stay := {}                # uid -> until when it is to be seen


func _init(v: Node3D) -> void:
	view = v
	mesh = ImmediateMesh.new()


func clear() -> void:
	_fans.clear()
	_wait.clear()
	_stay.clear()
	(mesh as ImmediateMesh).clear_surfaces()


## He is on his way to where he will watch from.
func after(uid, delay: float) -> void:
	_stay.erase(uid)
	if delay > 0.0:
		_wait[uid] = _clock + delay
	else:
		_wait.erase(uid)


func waits(uid) -> bool:
	return _wait.has(uid)


## Spent, but the shot is still to come.
func until(uid, delay: float) -> void:
	_wait.erase(uid)
	if delay > 0.0 and _fans.has(uid):
		_stay[uid] = _clock + delay


## Out of the fight.
func drop(uid) -> void:
	_wait.erase(uid)
	_stay.erase(uid)
	if _fans.has(uid):
		_fans[uid].on = false


## The cones there are by the rules (battle.gd _cone_draw).
func set_all(cones: Array) -> void:
	var seen := {}
	for c in cones:
		var uid = c.get("uid", 0)
		seen[uid] = true
		if _wait.has(uid):
			continue
		var f: Dictionary = _fans.get(uid, {})
		var turned: bool = not f.is_empty() and (f.cone.cell != c.cell or not is_equal_approx(float(f.cone.dir), float(c.dir)))
		if f.is_empty() or turned and not c.preview:
			# (Yours is on the ground already while you turn it.)
			f = {"k": 1.0 if c.ours else 0.0, "a": 1.0 if c.ours else 0.0}
			_fans[uid] = f
		f.cone = c
		f.on = true
		_stay.erase(uid)
	for uid in _fans:
		if not seen.has(uid) and not _stay.has(uid):
			_fans[uid].on = false
	_draw()


func _process(delta: float) -> void:
	_clock += delta
	for uid in _wait.keys():
		if _clock >= float(_wait[uid]):
			_wait.erase(uid)
	for uid in _stay.keys():
		if _clock >= float(_stay[uid]):
			_stay.erase(uid)
			if _fans.has(uid):
				_fans[uid].on = false
	var moved := false
	for uid in _fans.keys():
		var f: Dictionary = _fans[uid]
		if f.on and (f.k < 1.0 or f.a < 1.0):
			f.k = minf(1.0, f.k + delta / OPENS)
			f.a = minf(1.0, f.a + delta / OPENS * 1.6)
			moved = true
		elif not f.on:
			f.a -= delta / SHUTS
			moved = true
			if f.a <= 0.0:
				_fans.erase(uid)
	if moved:
		_draw()


func _draw() -> void:
	var im: ImmediateMesh = mesh
	im.clear_surfaces()
	if _fans.is_empty():
		return
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	view._ghost = BEHIND
	for uid in _fans:
		var f: Dictionary = _fans[uid]
		_fan(im, f.cone, ease(clampf(f.k, 0.0, 1.0), 0.35), smoothstep(0.0, 1.0, clampf(f.a, 0.0, 1.0)))
	im.surface_end()
	view._ghost = view.BEHIND


## One cone: its tiles tinted, a fan over them, its edges drawn.
func _fan(im: ImmediateMesh, cone: Dictionary, open: float, solid: float) -> void:
	var ours: bool = cone.get("ours", true)
	var preview: bool = cone.get("preview", false)
	var quiet: bool = cone.get("quiet", false)
	var col := Color(0.3, 0.85, 1.0) if ours else (Color(1.0, 0.45, 0.32) if cone.get("sees", false) else Color(1.0, 0.25, 0.18))
	var reach := float(cone.range) * lerpf(0.25, 1.0, open)
	if not quiet:
		for c in cone.get("tiles", []):
			# Each tile lights up as the edge of the fan gets to it.
			var lit := clampf((reach - Vector2(c).distance_to(Vector2(cone.cell))) * 0.7 + 1.0, 0.0, 1.0) if open < 1.0 else 1.0
			if lit > 0.0:
				view._quad(im, c, 0.46, Color(col, (0.18 if preview else 0.12) * solid * lit), true)
	var at: Vector3 = view.cell_pos(cone.cell)
	at.y = view.lid(at.x, at.z)       # (out over the lip of a trench, not down in it)
	var dir := float(cone.dir)
	var half := float(cone.half) * lerpf(0.12, 1.0, open)
	var fill := Color(col, (0.16 if preview else (0.02 if quiet else (0.05 if cone.get("sees", false) else 0.1))) * solid)
	var line := Color(col, (0.95 if preview else (0.22 if quiet else 0.7)) * solid)
	var o := at + Vector3(0, 0.12, 0)
	var was := PackedVector3Array()      # the arc before this one, nearer to him
	was.resize(SEG + 1)
	was.fill(o)
	for k in range(1, RINGS + 1):
		var pts := PackedVector3Array()
		for i in SEG + 1:
			var a := dir - half + 2.0 * half * i / SEG
			var p := at + Vector3(cos(a), 0, sin(a)) * reach * float(view.CELL) * k / RINGS
			p.y = view.lid(p.x, p.z) + 0.12
			pts.append(p)
		for i in SEG:
			view._tri(im, was[i], pts[i], pts[i + 1], fill)
			if k > 1:
				view._tri(im, was[i], pts[i + 1], was[i + 1], fill)
			if k == RINGS:
				view._strip(im, pts[i], pts[i + 1], 0.08, line)
		view._strip(im, was[0], pts[0], 0.08, line)
		view._strip(im, was[-1], pts[-1], 0.08, line)
		was = pts
