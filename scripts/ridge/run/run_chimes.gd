class_name RunChimes
extends RunTrap
## Lengths of pipe the engineers have hung in a frame of the mine, as an alarm:
## whoever walks through pushes them aside and they chime, for the droids to
## hear as well. No charge. One can go under them, or shoot one down to have
## the droids look there.
##
##   RunChimes.hung(part, frame)        frame: one of RunTimber.frames

const STRING := 1.34              ## metres over the floor: about how low they hang
const RATTLES := 22.0             ## ... and how far off they can be heard
const MANY := 9
const WIDE := 0.25                ## metres round somebody's middle that they can't hang in
const DIES := 1.1                 ## how soon they hang still again
const AGAIN := 1.7                ## seconds before they are heard once more
const HEAR := 5.0                 ## ... and how near one of ours has to be for it

var _pipes: Array[Dictionary] = []       # {node, long, low, o, v, there}
var _along := Vector3.RIGHT
var _low := INF
var _quiet := 0.0                 # seconds until they can chime again


static func hung(p: RunPart, frame: Dictionary) -> RunChimes:
	var n := RunChimes.new()
	n._begins(p, "chimes")
	n._hang_in(frame)
	return n


func _hang_in(frame: Dictionary) -> void:
	var p: Array = frame.posts[0]
	var q: Array = frame.posts[1]
	var from: Vector3 = p[1]
	var to: Vector3 = q[1]
	_along = ((to - from) * Vector3(1, 0, 1)).normalized()
	out = (frame.way as Vector3).normalized()
	var deck_ := land.deck((from.x + to.x) * 0.5, (from.z + to.z) * 0.5)
	a = Vector3(from.x, deck_ + STRING, from.z)
	b = Vector3(to.x, deck_ + STRING, to.z)
	var r := RandomNumberGenerator.new()
	r.seed = hash(from.snappedf(0.01))
	for i in MANY:
		var u := (i + 0.5 + r.randf_range(-0.18, 0.18)) / MANY
		var at := (from + _along * 0.13).lerp(to - _along * 0.13, u) + out * (0.045 if i % 2 else -0.045)
		at.y = lerpf(from.y, to.y, u) - 0.025
		var long := lerpf(0.34, 0.16, float((i * 4) % MANY) / (MANY - 1))
		var low := deck_ + r.randf_range(1.38, 1.52)
		_hangs_one(at, at.y - low, long, r)


func _hangs_one(at: Vector3, hangs: float, long: float, r: RandomNumberGenerator) -> void:
	var n := Node3D.new()
	add_child(n)
	n.global_position = at
	n.rotation.y = r.randf() * TAU
	var wide := r.randf_range(0.0105, 0.0145)
	VetKit.rod(n, Vector3.ZERO, Vector3(0, long - hangs + 0.002, 0), 0.0016, RunMineKit.rope())
	# (sawn off, so one looks into it from below; a knot through two holes)
	RunMineKit.join(n, [
		RunMineKit.turned([[wide - 0.0025, 0.0], [wide, 0.0], [wide, long], [wide - 0.0025, long], [wide - 0.0025, 0.0]], Transform3D(Basis.IDENTITY, Vector3(0, -hangs, 0)), 14),
		RunMineKit.round_bar(Vector3(-wide - 0.004, long - hangs - 0.012, 0), Vector3(wide + 0.004, long - hangs - 0.012, 0), 0.0022, 6)],
		LiveSet.worn(Color("8f8a80") if r.randf() < 0.7 else Color("8a6448"), 0.42, 1.0, 0.75, 0.35, 0.0))
	_pipes.append({"node": n, "turn": n.basis, "hangs": hangs, "long": long, "o": Vector2.ZERO, "v": Vector2(r.randf_range(-0.05, 0.05), r.randf_range(-0.05, 0.05)), "there": true})
	_low = minf(_low, at.y - hangs)


func tick(dt: float) -> void:
	t += dt
	if mode != SET:
		return
	_quiet -= dt
	var you: RunYou = part.you
	var in_it := []
	if not you.out and (land.deck(you.pos.x, you.pos.z) + part.walk.tall) > _low - 0.02:
		in_it.append([you.pos, true])
	if part.mate != null and part.mate.here():
		in_it.append([part.mate.pos, false])
	for d in part.droids:
		if d.alive() and d.tall() > STRING and not d.knows_traps():
			in_it.append([d.pos, true])
	var left := minf(dt, 0.1)
	while left > 0.0:
		var s := minf(left, 0.02)
		left -= s
		for e in _pipes:
			if e.there:
				_swings(e, in_it, s)
	for e in _pipes:
		if e.there:
			var o: Vector2 = e.o
			var side := _along * o.x + out * o.y
			var lean := Quaternion(Vector3.DOWN, (Vector3.DOWN * float(e.hangs) + side).normalized())
			(e.node as Node3D).basis = Basis(lean) * (e.turn as Basis)


func _swings(e: Dictionary, in_it: Array, s: float) -> void:
	var o: Vector2 = e.o
	var v: Vector2 = e.v
	v += (-o * 9.8 / float(e.hangs) - v * DIES) * s
	o += v * s
	var hook := (e.node as Node3D).global_position
	for w: Array in in_it:
		var d := (hook - (w[0] as Vector3)) * Vector3(1, 0, 1)
		var off_ := Vector2(d.dot(_along), d.dot(out)) + o
		if off_.length() > WIDE or absf(hook.y - (w[0] as Vector3).y) > 3.0:
			continue
		var to := off_.normalized() * WIDE if off_.length() > 0.01 else Vector2(0, WIDE)
		var was := o
		o = (o + to - off_).limit_length(float(e.hangs) * 0.8)
		v = ((o - was) / s).limit_length(1.6)
		_touched(w[0], w[1])
	e.o = o
	e.v = v


func _touched(at: Vector3, heard: bool) -> void:
	if _quiet > 0.0:
		return
	_quiet = AGAIN
	if heard:
		rattles(at)
	elif part.you.pos.distance_to(at) < HEAR:
		Sfx.play_from("chimes", land, (a + b) * 0.5, -8.0, 0.05)


## Something has gone against them.
func rattles(at: Vector3) -> void:
	Sfx.play_from("chimes", land, (a + b) * 0.5, -1.0, 0.05)
	part.noise_at(at, RATTLES)
	part._note("chimes")


## A bolt through one of them brings that one down.
func shot(from: Vector3, to: Vector3) -> bool:
	if mode != SET:
		return false
	for e in _pipes:
		if not e.there:
			continue
		var n: Node3D = e.node
		var low := n.global_transform * Vector3(0, -float(e.hangs), 0)
		var top := n.global_transform * Vector3(0, float(e.long) - float(e.hangs), 0)
		var c := Geometry3D.get_closest_points_between_segments(from, to, low, top)
		if c[0].distance_to(c[1]) < 0.04:
			_comes_down(e)
			return true
	return false


func _comes_down(e: Dictionary) -> void:
	e.there = false
	var n: Node3D = e.node
	var to := n.global_position + out * 0.12
	to.y = land.lie(to.x, to.z) + 0.015
	n.global_position = n.global_transform * Vector3(0, -float(e.hangs), 0)
	(n.get_child(0) as Node3D).visible = false
	for c in n.get_children():
		(c as Node3D).position.y += float(e.hangs)
	var secs := sqrt(maxf(0.0, n.global_position.y - to.y) * 2.0 / 9.8)
	var tw := create_tween().set_parallel()
	tw.tween_property(n, "global_position", to, secs).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(n, "rotation", Vector3(PI * 0.5, n.rotation.y, 0.0), secs)
	for o in _pipes:
		if o.there:
			o.v += Vector2(randf_range(-0.3, 0.3), randf_range(-0.3, 0.3))
	Sfx.play_from("chimes", land, (a + b) * 0.5, 2.0, 0.05, 0.9)
	part.noise_at((a + b) * 0.5, RATTLES)
	part._note("chimes shot")
	if not _pipes.any(func(p: Dictionary) -> bool: return p.there):
		mode = GONE
		off.emit(self)


func goes_off() -> void:
	pass
