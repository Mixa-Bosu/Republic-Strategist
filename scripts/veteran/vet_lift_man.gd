class_name VetLiftMan
extends SkeletonModifier3D
## A man you watch from a metre away in a lift: what his hands are on, where
## his boots stand, how his hips get down to the floor and who he looks at.
## His clips go on underneath (TrooperRig, CrewFlow); this has the last word on
## him, and only while a scene has asked for it (`take`). Everything goes from
## where it is, at the speed it has, to where it's told to be, and stops there
## without a jerk, so a new order in the middle of an old one never shows.
##
##   var m := VetLiftMan.on(rig)
##   m.take()                                          his boots stay where they stand
##   m.walk(Vector3(0.4, 0, -0.6), 180.0, 1.2)         a step or two, and round
##   m.hand("r", func(): return [point, fingers, palm, grip], 0.6)     the palm goes there and stays on it
##   m.look(func(): return other.eyes(), 0.5)
##   m.turn("chest", Vector3(20, 0, 0), 0.8)           bends: degrees forward, to his left, over to his left
##   m.leave(0.6)                                      back to his clip
##   m.tick(delta)                                     every frame
##
## All places are in the world, but for `sink`, `seat` and the arcs of his
## hands: those are in his own space (x to his left, y up, z ahead).

const CrewRun := preload("res://scripts/crew/crew_run.gd")
const FAR := 0.10              ## metres a boot may be from where it belongs before he takes a step
const ROUND := 0.42            ## and radians
const ARM := 0.505             ## how far from his shoulder a palm gets without his back helping
const HEAD_ROUND := 68.0       ## degrees his head goes round from his chest
const HEAD_UP := 42.0
const HEAD_DOWN := 52.0
const HEAD_OVER := 26.0        ## and over to a side
const WRIST := 70.0            ## how far a wrist bends
const TWIST := 82.0            ## and how far a hand turns about its arm, forearm and wrist together

var rig: TrooperRig
var on := false                ## a scene has him
var seen := {}                 ## where things ended up last frame (world): l_palm, r_palm, l_foot ..., head, chest, hips
var after: Array[Callable] = []    ## what goes with him once he's posed (a pack on his back, a letter in his hand)
var breath := 0.6              ## how deep he breathes, and how many times a minute
var pace := 15.0
var shiver := 0.0              ## metres his hands shake
var gives := 1.0               ## how much of his back helps his arms (0: it's told where to be, and stays there)
var gun_way := Vector3(0.30, -0.66, 0.68)     ## which way his rifle points while he has it in his right hand alone (his own space)
var idle := true               ## he looks about a little when nobody asks for his eyes
var restless := 0.0            ## 1: his weight goes from one leg to the other now and then, and his shoulders a bit with it, for as long as he stands or kneels there (0: not)
var walls: Array[Plane] = []    ## where his helmet and his elbows can't go (his parent's space, facing the room)
var beside: VetLiftMan = null   ## somebody close by: his elbows go round that one's legs and trunk too
var on_floor := false          ## no part of him goes through the floor (a man who falls flat, or gets up off his face)
var far_moved := {"hand": 0.0, "foot": 0.0, "hips": 0.0, "head": 0.0}      ## the most any of them moved in one frame (tests)
var far_when := {}

var _sk: Skeleton3D
var _w := Way.new()            ## how much of all this shows (x)
var _root := Way.new()
var _yaw := Way.new()
var _weight := Way.new()       ## where that has his hips, and how far round his chest (`restless`)
var _round_a_bit := Way.new()
var _shifts_in := 2.0
var _moves := false            ## his place is ours
var _walks := false
var _next := ""                ## the boot that goes next
var _sink := Way.new()
var _seat := Way.new()
var _seat_w := Way.new()
var _bends := {}               ## bone -> Way
var _feet := {}
var _hands := {}
var _gaze := Callable()
var _gaze_w := Way.new()
var _eye := Vector3.ZERO       ## how far his head has turned from its clip (degrees against his chest: round, down, over) and how fast that changes
var _eye_v := Vector3.ZERO
var _arm_is := {}              ## how his arms are made (`_measure`)
var _leg_is := {}
var _spine0 := -1
var _lean := Vector3.ZERO      ## how far his back helps his arms (degrees)
var _lean_v := Vector3.ZERO
var _drop := 0.0               ## how far his hips give for his legs to reach
var _drop_v := 0.0
var _short := 0.0
var _sway := Vector3.ZERO
var _sway_v := Vector3.ZERO
var _jolt := Vector3.ZERO      ## the floor went from under him: his hips on a spring
var _jolt_v := Vector3.ZERO
var _phase := 0.0
var _clock := 0.0
var _deep := Way.new()
var _neck := -1
var _head := -1
var _collar := {}
var _toe := {}
var _homes := {}               ## where his clip has his boots, in his own space
var _seed := 0.0
var _rest_w := 1.0             ## how much of his looking about there is
var _was := {}
var _put := Transform3D(Basis.IDENTITY, Vector3.INF)      ## where we last put him


# ================================================================ something on its way

## A place (or three numbers) that goes from where it is, at the speed it has,
## to where it's sent, in the time it's given.
class Way extends RefCounted:
	var at := Vector3.ZERO
	var vel := Vector3.ZERO
	var _a := Vector3.ZERO
	var _v := Vector3.ZERO
	var _b := Vector3.ZERO
	var _t := 0.0
	var _secs := 0.0
	var _clock := 0.0
	var _due: Array = []
	var _path := PackedVector3Array()      ## the places it goes by, and how far along each is
	var _along := PackedFloat32Array()

	## By way of some places, round their corners, in one go: off gently, on
	## at one speed, and gently in.
	func by(places: Array, secs: float) -> void:
		var v := vel
		go(places[-1], secs)
		_v = v
		_path = PackedVector3Array([at])
		_path.append_array(PackedVector3Array(places))
		for pass_i in 3:
			var cut := PackedVector3Array([_path[0]])
			for i in _path.size() - 1:
				if i > 0:
					cut.append(_path[i].lerp(_path[i + 1], 0.25))
				if i < _path.size() - 2:
					cut.append(_path[i].lerp(_path[i + 1], 0.75))
			cut.append(_path[-1])
			_path = cut
		_along = PackedFloat32Array([0.0])
		for i in range(1, _path.size()):
			_along.append(_along[-1] + _path[i].distance_to(_path[i - 1]))

	func _on_path(t: float) -> Vector3:
		var u := clampf(t / _secs, 0.0, 1.0)
		const R := 0.32
		var k := u - R * 0.5
		if u < R:
			var x := u / R
			k = R * (x * x * x - x * x * x * x * 0.5)
		elif u > 1.0 - R:
			var x := (1.0 - u) / R
			k = 1.0 - R - R * (x * x * x - x * x * x * x * 0.5)
		k = clampf(k / (1.0 - R), 0.0, 1.0) * _along[-1]
		var i := clampi(_along.bsearch(k), 1, _path.size() - 1)
		var to := _path[i - 1].lerp(_path[i], clampf((k - _along[i - 1]) / maxf(_along[i] - _along[i - 1], 0.0001), 0.0, 1.0))
		# (what it still had of its own way when it set off)
		return to + _v * t * pow(maxf(0.0, 1.0 - t / 0.5), 3.0)

	func go(to: Vector3, secs: float, wait := 0.0) -> void:
		if wait > 0.0:
			_due.append([_clock + wait, to, secs])
			_due.sort_custom(func(a, b): return a[0] < b[0])
			return
		_path.clear()
		_a = at
		_v = vel
		_b = to
		_t = 0.0
		_secs = maxf(secs, 0.001)

	func jump(to: Vector3) -> void:
		_path.clear()
		at = to
		_a = to
		_b = to
		vel = Vector3.ZERO
		_v = Vector3.ZERO
		_secs = 0.0
		_due.clear()

	func to() -> Vector3:
		return _due[-1][1] if not _due.is_empty() else _b

	func still() -> bool:
		return _t >= _secs and _due.is_empty()

	func forget() -> void:
		_due.clear()

	func step(dt: float) -> Vector3:
		_clock += dt
		while not _due.is_empty() and _due[0][0] <= _clock:
			var e: Array = _due.pop_front()
			go(e[1], e[2])
		_t += dt
		at = _where(_t)
		vel = _speed(_t)
		return at

	## Where it will be in a while.
	func then(ahead: float) -> Vector3:
		return _where(_t + ahead)

	func _where(t: float) -> Vector3:
		if t >= _secs:
			return _b
		if not _path.is_empty():
			return _on_path(t)
		var u := t / _secs
		var d := _b - _a
		var v := _v * _secs
		var u3 := u * u * u
		return _a + v * u + (d * 10.0 - v * 6.0) * u3 + (d * -15.0 + v * 8.0) * u3 * u + (d * 6.0 - v * 3.0) * u3 * u * u

	func _speed(t: float) -> Vector3:
		if t >= _secs:
			return Vector3.ZERO
		if not _path.is_empty():
			return (_on_path(t + 0.01) - _on_path(maxf(t - 0.01, 0.0))) / (0.01 + minf(t, 0.01))
		var u := t / _secs
		var d := _b - _a
		var v := _v * _secs
		var u2 := u * u
		return (v + (d * 10.0 - v * 6.0) * 3.0 * u2 + (d * -15.0 + v * 8.0) * 4.0 * u2 * u + (d * 6.0 - v * 3.0) * 5.0 * u2 * u2) / _secs


class Foot:
	var w := Way.new()             ## how much of it is ours and not his clip's (x)
	var at := Vector3.ZERO         ## its ankle, and how it's turned: round, and up on its toe (degrees)
	var yaw := 0.0
	var pitch := 0.0
	var from := Vector3.ZERO
	var from_yaw := 0.0
	var from_pitch := 0.0
	var to := Vector3.ZERO
	var to_yaw := 0.0
	var to_pitch := 0.0
	var t := 1.0
	var secs := 1.0
	var high := 0.0
	var roll := true

	func up() -> bool:
		return t < secs


class Hand:
	var aim := Callable()
	var w := Way.new()             ## how much of his arm is ours (x)
	var off := Way.new()           ## how far it still is from where it's going (his own space)
	var turn_off := Vector3.ZERO   ## and how far round
	var t := 1.0
	var secs := 1.0
	var arc := Vector3.ZERO
	var grip := Way.new()
	var elbow := Vector3.ZERO
	var elbow_from := Vector3.ZERO
	var now := []                  ## [point, quaternion] as it was last frame, in his own space
	var vel := Vector3.ZERO
	var pole := Vector3.ZERO       ## the side of his arm his elbow is on (his own space)
	var round := 0.0               ## how far that is from where he was told, so that his wrist is easy (degrees)
	var round_v := 0.0
	var best := 0.0
	var lay := Quaternion.IDENTITY    ## how it lay a frame ago (his own space)
	var twist := 0.0
	var rolls := Vector2.ZERO      ## how far his upper arm and his forearm are turned about their own length against his clip
	var rolled := 0.0              ## and how much of that he has done
	var fresh := true
	var tick := 0


static func on_rig(r: TrooperRig) -> VetLiftMan:
	for c in r.skeleton().get_children():
		if c is VetLiftMan:
			return c
	CrewFlow.of(r)
	var m := VetLiftMan.new()
	m._learn(r)
	r.skeleton().add_child(m)
	return m


func _learn(r: TrooperRig) -> void:
	rig = r
	_sk = r.skeleton()
	_seed = r.get_instance_id() % 1000 * 0.37
	_phase = _seed
	_neck = _sk.find_bone("ValveBiped.Bip01_Neck1")
	_head = int(r._bone.head)
	for s in ["l", "r"]:
		_feet[s] = Foot.new()
		_hands[s] = Hand.new()
		_collar[s] = _sk.find_bone("ValveBiped.Bip01_%s_Clavicle" % s.to_upper())
		_toe[s] = _sk.find_bone("ValveBiped.Bip01_%s_Toe0" % s.to_upper())
		r.hinged[s] = true
		_arm_is[s] = _measure(s)
		_leg_is[s] = _measure_leg(s)
	_spine0 = _sk.find_bone("ValveBiped.Bip01_Spine")
	for k in ["pelvis", "spine", "chest", "head"]:
		_bends[k] = Way.new()
	_deep.jump(Vector3(breath, pace, 0))
	splay.jump(Vector3(32, 0, 0))
	r.lies_down(1.6)
	_sk.skeleton_updated.connect(_as_drawn)


# ================================================================ orders

## He's ours: his boots stay where they stand and his place is where it is.
func take(secs := 0.3) -> void:
	_held = true
	if not on or _over:
		on = true
		_over = false
		_sk.move_child(self, -1)
		_root.jump(rig.position)
		_yaw.jump(Vector3(rig.rotation.y, 0, 0))
		_moves = false
		_put.origin = Vector3.INF
		for s in ["l", "r"]:
			pin(s, secs)
	_w.forget()
	_w.go(Vector3.RIGHT, secs)


## Back to what his clip does with him. Only his head, his breath and nothing
## else stay ours. (His place stays where it is now.)
func leave(secs := 0.6) -> void:
	_held = false
	for s in ["l", "r"]:
		let_go(s, secs)
		foot_free(s, secs)
	_sink.go(Vector3.ZERO, secs)
	_seat_w.go(Vector3.ZERO, secs)
	for k in _bends:
		(_bends[k] as Way).go(Vector3.ZERO, secs)
	look_free(secs)
	_walks = false
	gives = 1.0


## He's all his clip's (and whoever moves him by the story's word).
var _over := false             ## all his clip's, but for the last bit of ours
func done_with() -> void:
	if on and not _over:
		_over = true
		_w.go(Vector3.ZERO, 0.45)
	_held = false
	_moves = false
	_put.origin = Vector3.INF


## The clip he does it on.
func base(clip: String, blend := 0.5, at := -1.0, speed := 1.0) -> void:
	rig.play_anim(clip, blend, at)
	rig.clip_speed(speed)


## To a place, facing `yaw` (degrees), in steps of his own.
func walk(to: Vector3, yaw: float, secs := 1.2) -> void:
	take()
	for s in ["l", "r"]:
		pin(s, 0.25)
	_moves = true
	var y := deg_to_rad(yaw)
	y = _yaw.at.x + wrapf(y - _yaw.at.x, -PI, PI)
	_root.go(to, secs)
	_yaw.go(Vector3(y, 0, 0), secs)
	_walks = true


## To a place by way of others: he looks where he goes, and comes round to
## `yaw` on the last of it.
func walk_by(places: Array, yaw: float, secs: float) -> void:
	take()
	for s in ["l", "r"]:
		pin(s, 0.25)
	_moves = true
	var from := _root.at
	_root.by(places, secs)
	var y0 := _yaw.at.x
	var y2 := y0 + wrapf(deg_to_rad(yaw) - y0, -PI, PI)
	var ahead := _root.then(secs * 0.55) - from
	if ahead.length() > 0.35:
		var y1 := y0 + wrapf(atan2(ahead.x, ahead.z) - y0, -PI, PI)
		var last := y1 + wrapf(y2 - y1, -PI, PI)
		if absf(y1 - y0) + absf(last - y1) > deg_to_rad(215.0):
			# (rather a step or two to a side than right round himself)
			y1 = lerpf(y0, y2, 0.5)
			last = y2
		_yaw.go(Vector3(y1, 0, 0), secs * 0.55)
		_yaw.go(Vector3(last, 0, 0), secs * 0.55, secs * 0.40)
	else:
		_yaw.go(Vector3(y2, 0, 0), secs * 0.9)
	_walks = true


## The same without steps: a man who's down shifts on the floor.
func shift(to: Vector3, yaw: float, secs := 0.8) -> void:
	take()
	_moves = true
	_walks = false
	_root.go(to, secs)
	_yaw.go(Vector3(_yaw.at.x + wrapf(deg_to_rad(yaw) - _yaw.at.x, -PI, PI), 0, 0), secs)


## His hips lower (or off to a side) than his clip has them.
func sink(by: Vector3, secs := 0.6, wait := 0.0) -> void:
	_sink.go(by, secs, wait)


## His hips at a place of their own, in his space; null: where the clip has them.
func seat(to: Variant, secs := 1.0, wait := 0.0) -> void:
	if to == null:
		_seat_w.go(Vector3.ZERO, secs, wait)
		return
	if _seat_w.at.x < 0.01 and _seat_w.to().x < 0.5:
		_seat.jump(rig.to_local(seen.get("hips", rig.global_position + Vector3(0, 0.95, 0))) - _sink.at)
		_seat_w.go(Vector3.RIGHT, 0.12)
	_seat.go(to, secs, wait)


func turn(bone: String, by: Vector3, secs := 0.6, wait := 0.0) -> void:
	(_bends[bone] as Way).go(by, secs, wait)


## He looks at something: a place, or a Callable that says where it is now.
func look(at: Variant, secs := 0.5) -> void:
	_gaze = at if at is Callable else func(): return at
	_gaze_w.go(Vector3.RIGHT, secs)


func look_free(secs := 0.6) -> void:
	_gaze_w.go(Vector3.ZERO, secs)


## A palm onto something and it stays there. aim: a Callable that gives, in the
## world, [the point, the way his fingers lie, the way his palm faces, how far
## it's shut (0.4), which way his elbow points (his own space, or left out),
## how far his thumb hooks round (left out: with the fingers)].
## arc: how far out of the straight line it goes on the way there.
func hand(s: String, aim: Callable, secs := 0.6, arc := Vector3.ZERO) -> void:
	var h: Hand = _hands[s]
	var to: Array = aim.call()
	var mine := rig.global_transform.affine_inverse()
	var goal := mine * (to[0] as Vector3)
	var way := mine.basis.orthonormalized() * _lie(to[1], to[2])
	var now: Array = h.now
	if h.w.at.x < 0.05 or now.is_empty():
		# (it starts from where his clip has it)
		now = [mine * (seen.get(s + "_palm", to[0]) as Vector3), (mine.basis.orthonormalized() * (seen.get(s + "_lie", Basis.IDENTITY) as Basis)).get_rotation_quaternion()]
		h.vel = Vector3.ZERO
		h.grip.jump(Vector3(0.2, 0, 0))
		h.elbow = seen.get(s + "_bent", Vector3.ZERO)
	elif h.w.at.x < 0.98:
		# (half let go: from where it is by now it's the hand's again)
		now = [mine * (seen.get(s + "_palm", to[0]) as Vector3), (mine.basis.orthonormalized() * (seen.get(s + "_lie", Basis.IDENTITY) as Basis)).get_rotation_quaternion()]
		h.elbow = seen.get(s + "_bent", h.elbow)
		h.w.jump(Vector3.RIGHT)
	else:
		h.w.jump(Vector3.RIGHT)
	h.elbow_from = h.elbow
	h.aim = aim
	h.off.jump(now[0] - goal)
	h.off.vel = h.vel
	h.off.go(Vector3.ZERO, secs)
	h.turn_off = BodyLayer._turn_of((now[1] as Quaternion) * way.get_rotation_quaternion().inverse())
	h.t = 0.0
	h.secs = maxf(secs, 0.05)
	h.arc = arc
	h.w.go(Vector3.RIGHT, clampf(secs * 0.5, 0.12, 0.25))


## That hand back to his clip.
func let_go(s: String, secs := 0.5, wait := 0.0) -> void:
	(_hands[s] as Hand).w.go(Vector3.ZERO, secs, wait)


func holds(s: String) -> bool:
	return (_hands[s] as Hand).w.to().x > 0.5


## How far a hand is shut, whatever its place says.
func arrived(s: String) -> bool:
	var h: Hand = _hands[s]
	return h.t >= h.secs


## A boot stays where it is now.
func pin(s: String, secs := 0.3) -> void:
	var f: Foot = _feet[s]
	if f.w.to().x > 0.5 and f.w.at.x > 0.5:
		return
	var x: Transform3D = seen.get(s + "_foot", Transform3D.IDENTITY)
	if Engine.get_process_frames() - _drawn_at < 3 and rig.global_position.distance_to(_drawn.me) < 0.08:
		x = _drawn[s]       # (as he was last drawn, with all that's done to him after this)
	elif f.w.at.x < 0.05 or x == Transform3D.IDENTITY:
		# (where his clip has it: he may have been put somewhere else since he was last drawn)
		x = _sk.global_transform * _sk.get_bone_global_pose(rig._bone[s + "_foot"])
	f.yaw = _foot_yaw(s, x.basis)
	f.at = Vector3(x.origin.x, _ankle_high(s) + rig.global_position.y, x.origin.z)
	f.pitch = 0.0
	f.t = 1.0
	f.secs = 1.0
	f.w.go(Vector3.RIGHT, secs)


func foot_free(s: String, secs := 0.4, wait := 0.0) -> void:
	(_feet[s] as Foot).w.go(Vector3.ZERO, secs, wait)


## A boot to a place (its ankle over that spot on the floor; y is added to how
## high an ankle is), turned to `yaw` degrees, up on its toe by `pitch`.
func foot(s: String, to: Vector3, yaw: float, secs := 0.4, high := 0.05, pitch := 0.0) -> void:
	var f: Foot = _feet[s]
	if f.w.to().x < 0.5:
		pin(s, minf(0.2, secs * 0.5))
	f.from = f.at
	f.from_yaw = f.yaw
	f.from_pitch = f.pitch
	f.to = to + Vector3(0, _ankle_high(s), 0)
	f.to_yaw = f.yaw + wrapf(deg_to_rad(yaw) - f.yaw, -PI, PI)
	f.to_pitch = pitch
	f.t = 0.0
	f.secs = secs
	f.high = high
	f.roll = true


## The floor went from under him.
func jolt(by: Vector3) -> void:
	_jolt_v += by


func breathe(depth: float, a_minute: float, secs := 2.0) -> void:
	_deep.go(Vector3(depth, a_minute, 0), secs)


# ================================================================ where he is

func eyes() -> Vector3:
	var h: Transform3D = seen.get("head", Transform3D(Basis.IDENTITY, rig.global_position + Vector3(0, 1.62, 0)))
	return h.origin


## A place that goes with a part of him: `at` in his own space as he stands at
## rest ("chest", "head" or "pelvis").
func on_him(part: String, at: Vector3) -> Vector3:
	return (seen.get(part + "_moved", rig.global_transform) as Transform3D) * at


func way_on_him(part: String, way: Vector3) -> Vector3:
	return ((seen.get(part + "_moved", rig.global_transform) as Transform3D).basis * way).normalized()


func palm(s: String) -> Vector3:
	return seen.get(s + "_palm", rig.global_position + Vector3(0, 0.9, 0))


func moved(part: String) -> Transform3D:
	return seen.get(part + "_moved", rig.global_transform)


func yaw_now() -> float:
	return rad_to_deg(rig.rotation.y)


# ================================================================ every frame

func tick(dt: float) -> void:
	_alone(dt)
	_clothes_last()
	_clock += dt
	_deep.step(dt)
	_phase = fposmod(_phase + dt * _deep.at.y / 60.0 * TAU, TAU)
	if not on:
		return
	_w.step(dt)
	if _over and _w.at.x < 0.001:
		on = false
		_over = false
		return
	if _moves:
		if _put.origin != Vector3.INF and rig.position.distance_to(_put.origin) > 0.004:
			# (the story has him now)
			leave(0.4)
			_moves = false
			_put.origin = Vector3.INF
			return
		rig.position = _root.step(dt)
		rig.rotation.y = _yaw.step(dt).x
		_put.origin = rig.position
	_sink.step(dt)
	_seat.step(dt)
	_seat_w.step(dt)
	_gaze_w.step(dt)
	for k in _bends:
		(_bends[k] as Way).step(dt)
	_tick_weight(dt)
	splay.step(dt)
	for s in _feet:
		_step_foot(_feet[s], dt)
	if _walks:
		_steps()
	for s in _hands:
		var h: Hand = _hands[s]
		h.w.step(dt)
		h.off.step(dt)
		h.grip.step(dt)
		h.t += dt
	# (in short steps: on a slow computer one long one throws a spring out of the picture)
	var parts := ceili(dt / 0.034)
	for i in parts:
		_springs(dt / parts)


## From one leg to the other, never twice the same.
func _tick_weight(dt: float) -> void:
	_weight.step(dt)
	_round_a_bit.step(dt)
	_shifts_in -= dt
	if restless <= 0.0 or not _held:
		if not _weight.to().is_zero_approx():
			_weight.go(Vector3.ZERO, 0.8)
			_round_a_bit.go(Vector3.ZERO, 0.8)
		return
	if _walks or not _root.still() or not _sink.still():
		_shifts_in = maxf(_shifts_in, 0.9)
	if _shifts_in > 0.0:
		return
	var way := -signf(_weight.to().x) if _weight.to().x != 0.0 else (1.0 if randf() < 0.5 else -1.0)
	var secs := randf_range(0.9, 1.6)
	_weight.go(Vector3(way * randf_range(0.014, 0.030), randf_range(-0.010, 0.0), randf_range(-0.010, 0.010)) * restless, secs)
	_round_a_bit.go(Vector3(randf_range(-1.5, 2.0), randf_range(-4.0, 4.0), way * randf_range(-2.4, -0.8)) * restless, secs * 1.15)
	_shifts_in = secs + randf_range(1.2, 3.6)


func _springs(dt: float) -> void:
	# (his hips on a spring over his boots; the floor is what jumps)
	var pull := _jolt * -150.0 - _jolt_v * 11.0
	_jolt_v += pull * dt
	_jolt += _jolt_v * dt
	_jolt.y = maxf(_jolt.y, -0.34)
	var over := Vector3.ZERO
	var l: Foot = _feet.l
	var r: Foot = _feet.r
	if l.up() != r.up() and _walks:
		var stands: Foot = r if l.up() else l
		over = rig.global_basis.orthonormalized().inverse() * (stands.at - (l.at + r.at) * 0.5)
		over.y = 0.0
		over *= 0.34
	_sway_v += ((over - _sway) * 90.0 - _sway_v * 17.0) * dt
	_sway += _sway_v * dt
	_drop_v += ((_short - _drop) * 220.0 - _drop_v * 28.0) * dt
	_drop = maxf(0.0, _drop + _drop_v * dt)


func _step_foot(f: Foot, dt: float) -> void:
	f.w.step(dt)
	if f.t >= f.secs:
		return
	f.t += dt
	var u := clampf(f.t / f.secs, 0.0, 1.0)
	var e := TrooperRig.ease(u)
	f.at = f.from.lerp(f.to, e) + Vector3(0, f.high * 16.0 * u * u * (1.0 - u) * (1.0 - u), 0)
	f.yaw = lerpf(f.from_yaw, f.to_yaw, e)
	f.pitch = lerpf(f.from_pitch, f.to_pitch, e)
	if f.high > 0.0:
		f.pitch += sin(u * TAU) * sin(u * PI) * 16.0 * minf(1.0, f.high / 0.05)
	if u >= 1.0:
		f.at = f.to
		f.yaw = f.to_yaw
		f.pitch = f.to_pitch


## The boots of a man who goes somewhere: when one is too far from where it
## belongs, it steps to where it will belong when it lands.
func _steps() -> void:
	if _homes.is_empty():
		return
	var gone := _root.still() and _yaw.still()
	var most := ""
	var worst := 0.0
	var goal := {}
	var takes := 0.33
	var landing := false
	for s in ["l", "r"]:
		var f: Foot = _feet[s]
		var ahead := takes * 1.45      # (past where he'll be when it lands: he walks over it)
		var there := Transform3D(Basis(Vector3.UP, _yaw.then(ahead).x), _root.then(ahead))
		var home: Array = _homes[s]
		var to := there * (home[0] as Vector3)
		to.y = rig.position.y
		if rig.get_parent() is Node3D:
			to = (rig.get_parent() as Node3D).global_transform * to
		var yaw := _yaw.then(ahead).x + float(home[1])
		goal[s] = [to, yaw]
		var off := Vector2(to.x - f.at.x, to.z - f.at.z).length() / (0.022 if gone else FAR)
		off = maxf(off, absf(wrapf(yaw - f.yaw, -PI, PI)) / (0.10 if gone else ROUND))
		if f.up():
			if f.t < f.secs * 0.80:
				return
			landing = true
			continue
		if s == _next:
			off *= 1.6
		if off > worst:
			worst = off
			most = s
	if worst < (2.6 if landing else 1.0):
		if gone and not landing:
			_walks = false
		return
	var f: Foot = _feet[most]
	var far := Vector2(goal[most][0].x - f.at.x, goal[most][0].z - f.at.z).length()
	foot(most, goal[most][0], rad_to_deg(goal[most][1]), clampf(0.25 + far * 0.24, 0.27, 0.38), clampf(0.022 + far * 0.14, 0.03, 0.09))
	_next = "l" if most == "r" else "r"
	Sfx.play_from("step_deck", rig, f.to, -13.0 if far > 0.12 else -18.0)


## His boots, when everybody has had his say.
var _drawn := {}
var _drawn_at := -99
func _as_drawn() -> void:
	if not is_inside_tree() or not rig.is_inside_tree() or _untimed:
		return
	_drawn_at = Engine.get_process_frames()
	_drawn.me = rig.global_position
	for s in ["l", "r"]:
		_drawn[s] = _sk.global_transform * _sk.get_bone_global_pose(rig._bone[s + "_foot"])
		if not _held:
			# (a cloak that holds his arms down comes after this: his hands set off from there)
			seen[s + "_palm"] = rig.palm_point(s)
			seen[s + "_lie"] = _hand_lies(s)
			seen[s + "_bent"] = _elbow_way(s)


## On the stage two more layers go over a man (CrewBody and CrewRun: his boots,
## how he leans, where he looks). They came after this one and moved him once
## more, a man on the floor too. They go out as this comes in: before it, so
## that it starts from where they had him. As it lets him go they're back
## behind it, and take his boots from where it leaves them. (Their `influence`
## won't do: at either end of it he jumps some centimetres.)
var _theirs := 1.0             ## how much of theirs there is
var _held := false             ## between `take` and `leave`
var walked := false            ## somebody else walks him: his boots and his strides are theirs, all the rest of him is still ours
var _mix: Mix = null
var _undo: Undo = null
var _untimed := false          ## this pose was only laid out, with no time in it: nobody sees it


## Between `take` and `leave` this one comes last of all that moves him.
func has_him() -> bool:
	return _held and _mix != null


func _alone(dt: float) -> void:
	if _sk == null:
		return
	var ours := _held and not walked
	_theirs = move_toward(_theirs, 0.0 if ours else 1.0, dt / (0.3 if ours else 0.45))
	var first: Node = null
	var last: Node = null
	for c in _sk.get_children():
		if not c is SkeletonModifier3D or c == _mix or c is VetFolk.Face:
			continue
		last = c
		if c is CrewBody or c.get_script() == CrewRun:
			(c as SkeletonModifier3D).active = _theirs > 0.0
			if first == null:
				first = c
	if first == null:
		return
	if _mix == null:
		_mix = Mix.new()
		_sk.add_child(_mix)
		_undo = Undo.new()
		_undo.mix = _mix
		_sk.add_child(_undo)
	if _held and last != self:
		_sk.move_child(self, -1)
	elif not _held and get_index() > first.get_index():
		_sk.move_child(self, first.get_index())
	_mix.behind = not _held
	_mix.k = smoothstep(0.0, 1.0, _theirs)
	if _held and _mix.get_index() > first.get_index():
		_sk.move_child(_mix, first.get_index())
	_undo.on = _theirs > 0.0 and _theirs < 1.0
	var them := 0
	for c in _sk.get_children():
		if c is CrewBody or c.get_script() == CrewRun:
			them = c.get_index()
	if _undo.get_index() != them + 1:
		_sk.move_child(_undo, them + (1 if _undo.get_index() > them else 0))
	if not _held and _mix.get_index() < first.get_index():
		_sk.move_child(_mix, _undo.get_index())


## His sleeves, his skirts and his face come after all that moves him: they hang
## on his arms and legs as you see them.
func _clothes_last() -> void:
	var after := maxi(get_index(), _mix.get_index() if _mix != null else 0)
	for c in _sk.get_children():
		if c is VetFolk.Face and c.get_index() < after:
			_sk.move_child(c, -1)


## Keeps how he is before those two have him, and mixes that with what they
## make of him: when this comes after them the other one (Undo) does it, else he
## goes behind them and does it.
class Mix extends SkeletonModifier3D:
	var behind := false
	var k := 1.0
	var _q: Array[Quaternion] = []
	var _p := PackedVector3Array()

	func keep(sk: Skeleton3D) -> void:
		_q.resize(sk.get_bone_count())
		_p.resize(sk.get_bone_count())
		for i in _q.size():
			_q[i] = sk.get_bone_pose_rotation(i)
			_p[i] = sk.get_bone_pose_position(i)

	func back(sk: Skeleton3D) -> void:
		if _q.size() != sk.get_bone_count():
			return
		for i in _q.size():
			var q := sk.get_bone_pose_rotation(i)
			if not q.is_equal_approx(_q[i]):
				sk.set_bone_pose_rotation(i, _q[i].slerp(q, k).normalized())
			var p := sk.get_bone_pose_position(i)
			if p != _p[i]:
				sk.set_bone_pose_position(i, _p[i].lerp(p, k))

	func _process_modification_with_delta(_delta: float) -> void:
		if k >= 1.0 and behind:
			return
		if behind:
			back(get_skeleton())
		else:
			keep(get_skeleton())


## Right after those two: as much of what they made of him goes as Mix says. What
## comes later (a cloak that holds his arms down) stays as it is.
class Undo extends SkeletonModifier3D:
	var mix: Mix
	var on := false

	func _process_modification_with_delta(_delta: float) -> void:
		if on and not mix.behind:
			mix.back(get_skeleton())


func _process_modification_with_delta(delta: float) -> void:
	_untimed = delta <= 0.0 and not seen.is_empty()
	if _sk == null or _untimed:
		return      # (a clip that was just put on him is laid out once before its time: nobody sees that)
	var w := _w.at.x if on else 0.0
	var to_sk := _sk.global_transform.affine_inverse()
	var me := rig.global_transform
	# Where his clip has his boots, before anything is done to him.
	for s in ["l", "r"]:
		var x := _sk.global_transform * _sk.get_bone_global_pose(rig._bone[s + "_foot"])
		_homes[s] = [me.affine_inverse() * x.origin, wrapf(_foot_yaw(s, x.basis) - rig.rotation.y, -PI, PI)]
	var hip: int = rig._bone.pelvis
	# ---- his hips
	var at := me.affine_inverse() * (_sk.global_transform * _sk.get_bone_global_pose(hip).origin)
	if w > 0.0:
		at = at.lerp(_seat.at, _seat_w.at.x)
		at += (_sink.at + _weight.at + _jolt + _sway - Vector3(0, _drop, 0)) * w
		var par := _sk.get_bone_parent(hip)
		var p := to_sk * (me * at)
		_sk.set_bone_pose_position(hip, _sk.get_bone_global_pose(par).affine_inverse() * p if par != -1 else p)
	# ---- his back
	var b := _wave() * _deep.at.x
	var give := Vector3(_jolt.y * -70.0, 0, _jolt.x * 60.0) + Vector3(_jolt.z * 60.0, 0, 0)
	_bend("pelvis", _bends.pelvis.at * w)
	_bend("spine", (_bends.spine.at + _lean * 0.45 + give * 0.3) * w + Vector3(0.5 * b, 0, 0))
	_bend("chest", (_bends.chest.at + _round_a_bit.at + _lean * 0.55 + give * 0.4) * w + Vector3(-1.5 * b, 0, 0) + Vector3(sin(_clock * 0.61 + _seed) * 0.35, sin(_clock * 0.47 + _seed) * 0.7, sin(_clock * 0.53 + _seed * 3.0) * 0.4) * _rest_w * w)
	for s in ["l", "r"]:
		_spin(_collar[s], Quaternion(me.basis.z.normalized(), deg_to_rad(1.1 * b * (1.0 if s == "l" else -1.0))))
	_bend("head", (_bends.head.at - give * 0.4) * w + Vector3(0.8 * b, 0, 0))
	if w > 0.0 and on_floor:
		_off_floor(to_sk, w)
	if w > 0.0:
		_look(delta, w)
		_off_walls(w)
		_legs(delta, w)
		_arms(delta, w)
	_note(delta)
	if _mix != null and _mix.behind and _mix.k < 1.0:
		_mix.keep(_sk)
	for c in after:
		if c.is_valid():
			c.call()


## How thick he is, plates and all, round some of his bones.
const THICK := [["head", 0.135], ["chest", 0.175], ["pelvis", 0.13], ["l_fore", 0.075], ["r_fore", 0.075], ["l_hand", 0.045], ["r_hand", 0.045],
	["l_calf", 0.085], ["r_calf", 0.085], ["l_foot", 0.075], ["r_foot", 0.075]]

## His hips as much higher as it takes for all of him to lie on the floor and not in it.
func _off_floor(to_sk: Transform3D, w: float) -> void:
	var up := rig.get_parent() as Node3D
	var floor_y := up.global_position.y if up != null else 0.0
	var deep := 0.0
	for e: Array in THICK:
		# (a boot that has its own place, and the shin over it, get there without his hips)
		var part: String = e[0]
		var own := (_feet[part[0]] as Foot).w.at.x if part.ends_with("_foot") or part.ends_with("_calf") else 0.0
		deep = maxf(deep, (float(e[1]) - (rig.bone_pos(part).y - floor_y)) * (1.0 - own))
	for s in ["l", "r"]:
		if _toe[s] != -1:
			var y := (_sk.global_transform * _sk.get_bone_global_pose(_toe[s])).origin.y - floor_y
			deep = maxf(deep, (0.01 - y) * (1.0 - (_feet[s] as Foot).w.at.x))
	if deep <= 0.0:
		return
	var hip: int = rig._bone.pelvis
	var par := _sk.get_bone_parent(hip)
	var p := to_sk * (_sk.global_transform * _sk.get_bone_global_pose(hip).origin + Vector3(0, deep * w, 0))
	_sk.set_bone_pose_position(hip, _sk.get_bone_global_pose(par).affine_inverse() * p if par != -1 else p)


## His helmet leans on a wall, and not in it: his chest comes off it as far as that takes.
func _off_walls(w: float) -> void:
	if walls.is_empty():
		return
	var there := (rig.get_parent() as Node3D).global_transform
	for p in walls:
		var wall: Plane = there * p
		var mid := rig.bone_moved("head") * Vector3(0, 1.64, 0.03)
		var deep := 0.15 * rig.size() - wall.distance_to(mid)
		if deep > 0.0:
			_spin(rig._bone.chest, Quaternion(Vector3.UP.cross(wall.normal).normalized(), minf(deep / maxf(mid.distance_to(rig.bone_pos("chest")), 0.2), 0.5) * w))


## A breath: in quicker than out, and a rest after it.
func _wave() -> float:
	var u := _phase / TAU
	if u < 0.36:
		return TrooperRig.ease(u / 0.36)
	return 1.0 - TrooperRig.ease(minf(1.0, (u - 0.36) / 0.5))


func _bend(key: String, by: Vector3) -> void:
	if by.is_zero_approx() or not rig._bone.has(key):
		return
	var i: int = rig._bone[key]
	if key == "spine" and _spine0 != -1 and _sk.get_bone_parent(i) == _spine0:
		# (two joints of his back share it: one alone would fold)
		by *= 0.5
		var turn := _sk.get_bone_rest(_spine0).basis.orthonormalized()
		var a := (turn * (rig._axis[key] as Vector3)).normalized()
		var u := (turn * (rig._twist[key] as Vector3)).normalized()
		var first := Quaternion(u, deg_to_rad(by.y)) * Quaternion(a.cross(u).normalized(), deg_to_rad(-by.z)) * Quaternion(a, deg_to_rad(by.x))
		_sk.set_bone_pose_rotation(_spine0, (first * _sk.get_bone_pose_rotation(_spine0)).normalized())
	var side: Vector3 = rig._axis[key]
	var up: Vector3 = rig._twist[key]
	var q := Quaternion(up, deg_to_rad(by.y)) * Quaternion(side.cross(up).normalized(), deg_to_rad(-by.z)) * Quaternion(side, deg_to_rad(by.x))
	_sk.set_bone_pose_rotation(i, (q * _sk.get_bone_pose_rotation(i)).normalized())


## Turn a bone by a turn of the world's.
func _spin(i: int, by: Quaternion) -> void:
	if i == -1:
		return
	var b := (_sk.global_transform * _sk.get_bone_global_pose(i)).basis.orthonormalized()
	_sk.set_bone_pose_rotation(i, (_sk.get_bone_pose_rotation(i) * (b.inverse() * Basis(by) * b).get_rotation_quaternion()).normalized())


## His face: all of it is measured against his chest, however that lies, so a
## man bent over somebody looks at him the same way as one who stands.
func _look(delta: float, w: float) -> void:
	var chest := rig.bone_moved("chest").basis.orthonormalized()
	var is_now := _angles(chest.inverse() * rig.bone_moved("head").basis.orthonormalized())
	var want := Vector3.ZERO
	var k := _gaze_w.at.x
	if k > 0.001 and _gaze.is_valid():
		var to: Vector3 = _gaze.call()
		var d := (chest.inverse() * (to - rig.bone_pos("head"))).normalized()
		var flat := Vector2(d.x, d.z).length()
		var round := clampf(rad_to_deg(atan2(d.x, d.z)), -160.0, 160.0)
		# (straight below him or behind him there's no telling which way round: he keeps the one he has)
		var was := clampf(is_now.x + _eye.x, -HEAD_ROUND, HEAD_ROUND)
		if absf(round) > 125.0 and round * was < 0.0:
			round = signf(was) * HEAD_ROUND
		round = lerpf(was, soft(round, HEAD_ROUND), smoothstep(0.10, 0.35, flat))
		var low := -rad_to_deg(asin(clampf(d.y, -1.0, 1.0)))
		low = soft(low, _down_most(round) if low > 0.0 else HEAD_UP)
		# (and he keeps it as level as his neck lets him)
		var lies := chest * Basis.from_euler(Vector3(deg_to_rad(low), deg_to_rad(round), 0), EULER_ORDER_YXZ)
		var over := 0.0
		if Vector2(lies.x.y, lies.y.y).length() > 0.25:
			over = -rad_to_deg(atan2(lies.x.y, lies.y.y)) * smoothstep(0.25, 0.7, Vector2(lies.x.y, lies.y.y).length())
		want = Vector3(round - is_now.x, low - is_now.y, soft(over, 16.0) - is_now.z) * k
	delta = minf(delta, 0.05)
	_eye_v += ((want - _eye) * 62.0 - _eye_v * 15.0) * delta
	_eye += _eye_v * delta
	var by := is_now + _eye * w
	by.x = soft(by.x, HEAD_ROUND + 6.0)
	by.y = soft(by.y, _down_most(by.x) + 4.0) if by.y > 0.0 else soft(by.y, HEAD_UP + 4.0)
	by.z = soft(by.z, HEAD_OVER)
	_rest_w = move_toward(_rest_w, 1.0 if idle else 0.0, delta * 0.4)
	by += Vector3(sin(_clock * 0.43 + _seed) * 2.0 + sin(_clock * 0.97 + _seed * 2.0) * 1.1, sin(_clock * 0.37 + _seed) * 0.9 + sin(_clock * 1.31 + _seed) * 0.6, sin(_clock * 0.83 + _seed) * 0.6) * _rest_w
	by = is_now.lerp(by, w)
	# (his neck takes a bit more than a third of the way, his head the rest)
	var head := rig.bone_moved("head").basis.orthonormalized()
	var goal := chest * Basis.from_euler(Vector3(deg_to_rad(by.y), deg_to_rad(by.x), deg_to_rad(by.z)), EULER_ORDER_YXZ)
	var all := (goal * head.inverse()).get_rotation_quaternion()
	_spin(_neck, Quaternion.IDENTITY.slerp(all, 0.38))
	head = rig.bone_moved("head").basis.orthonormalized()
	_spin(_head, (goal * head.inverse()).get_rotation_quaternion())


## How a head lies against his chest: degrees round to his left, down, and over.
static func _angles(lies: Basis) -> Vector3:
	var e := lies.get_euler(EULER_ORDER_YXZ)
	return Vector3(rad_to_deg(e.y), rad_to_deg(e.x), rad_to_deg(e.z))


## A head that's turned round doesn't go down as far.
static func _down_most(round: float) -> float:
	return lerpf(HEAD_DOWN, 30.0, smoothstep(20.0, HEAD_ROUND, absf(round)))


## Up to a limit, and slower the nearer it gets.
static func soft(x: float, most: float) -> float:
	var free := most * 0.75
	if absf(x) <= free:
		return x
	return signf(x) * (free + (most - free) * tanh((absf(x) - free) / (most - free)))


func _legs(delta: float, w: float) -> void:
	var over := 0.0
	for s in ["l", "r"]:
		var f: Foot = _feet[s]
		var k := f.w.at.x * w
		if k <= 0.001:
			continue
		var x := _boot(s, f)
		var clip := {}
		for e in ["_thigh", "_calf", "_foot"]:
			clip[rig._bone[s + e]] = _sk.get_bone_pose_rotation(rig._bone[s + e])
		var thigh := _sk.get_bone_global_pose(rig._bone[s + "_thigh"]).basis.get_rotation_quaternion()
		over = maxf(over, rig.put_foot(s, x.origin, k, x.basis) * k)
		_knee(s, thigh, Vector3(sin(f.yaw), 0, cos(f.yaw)), k, delta)
		if _toe[s] != -1:
			# (his toes stay flat on the floor, also while the boot goes up behind them)
			var his := _sk.get_bone_pose_rotation(_toe[s])
			_sk.set_bone_pose_rotation(_toe[s], _sk.get_bone_rest(_toe[s]).basis.get_rotation_quaternion())
			_spin(_toe[s], Quaternion(Vector3.UP.cross(Basis(Vector3.UP, f.yaw).z).normalized(), deg_to_rad(-clampf(f.pitch, 0.0, 55.0))))
			_sk.set_bone_pose_rotation(_toe[s], his.slerp(_sk.get_bone_pose_rotation(_toe[s]), k))
		if k < 0.3:
			for i in clip:
				_sk.set_bone_pose_rotation(i, (clip[i] as Quaternion).slerp(_sk.get_bone_pose_rotation(i), smoothstep(0.0, 0.3, k)))
	_short = clampf(_drop + over + 0.004, 0.0, 0.3) if over > 0.0005 else maxf(0.0, _short - maxf(0.02, _short * 2.6) * delta)


func _measure_leg(s: String) -> Dictionary:
	var t := _sk.get_bone_global_rest(rig._bone[s + "_thigh"])
	var c := _sk.get_bone_global_rest(rig._bone[s + "_calf"])
	var f := _sk.get_bone_global_rest(rig._bone[s + "_foot"])
	var way := (c.origin - t.origin).normalized()
	var ahead := (rig._to_model.basis.inverse() * Vector3.BACK).normalized()
	var qt := t.basis.get_rotation_quaternion()
	var qc := c.basis.get_rotation_quaternion()
	return {"way": qt.inverse() * way, "axle": (qt.inverse() * ahead.cross(way)).normalized(),
		"calf": qt.inverse() * qc, "calf_way": qc.inverse() * (f.origin - c.origin).normalized()}


## A thigh turned about its own length until his knee bends the way a knee
## does (put_foot only says where the knee goes). `was`: how his clip has it,
## which is how a straight leg stays. `toes`: the way his boot points (the
## world's); his knee goes over it, or nearly.
var splay := Way.new()         ## how far out from over his boot his knee may go (x: degrees)
var _swing := {}               ## [frame, which side his knee is on: his own space]
func _knee(s: String, was: Quaternion, toes: Vector3, k: float, delta: float) -> void:
	var m: Dictionary = _leg_is[s]
	var thigh: int = rig._bone[s + "_thigh"]
	var calf: int = rig._bone[s + "_calf"]
	var foot: int = rig._bone[s + "_foot"]
	var gt := _sk.get_bone_global_pose(thigh)
	var gc := _sk.get_bone_global_pose(calf)
	var gf := _sk.get_bone_global_pose(foot)
	var line := (gf.origin - gt.origin).normalized()
	var over := _sk.global_transform.basis.get_rotation_quaternion().inverse() * toes
	over -= line * over.dot(line)
	var out := gc.origin - gt.origin
	var side := out - line * out.dot(line)
	if over.length() > 0.12 and side.length() > 0.02 * out.length():
		var far := rad_to_deg(over.signed_angle_to(side, line))
		out = out.rotated(line, deg_to_rad((soft(far, splay.at.x) - far) * smoothstep(0.12, 0.45, over.length()) * (1.0 - smoothstep(110.0, 160.0, absf(far))) * k))
	# (and it goes round there: from one side to the other it takes a moment)
	var own := (_sk.global_transform.affine_inverse() * rig.global_transform).basis.get_rotation_quaternion()
	var now_ := out - line * out.dot(line)
	if now_.length() > 0.02 * out.length():
		var had: Array = _swing.get(s, [-9, Vector3.ZERO])
		var old := own * (had[1] as Vector3)
		old -= line * old.dot(line)
		if Engine.get_process_frames() - int(had[0]) < 3 and old.length() > 0.2:
			var jump := old.signed_angle_to(now_, line)
			var most := deg_to_rad(430.0) * maxf(delta, 0.001)
			if absf(jump) > most:
				out = out.rotated(line, (signf(jump) * most - jump) * smoothstep(0.0, 0.3, k))
				now_ = out - line * out.dot(line)
		_swing[s] = [Engine.get_process_frames(), own.inverse() * now_.normalized()]
	var u := out.normalized()
	var f := (gf.origin - gt.origin - out).normalized()
	# (how sure it is which way the knee's axle lies: by the bend of it, and on a straight leg by his boot)
	var axle := u.cross(f)
	var bent := smoothstep(0.03, 0.09, axle.length())
	var by_boot := over.cross(u)
	axle = axle.normalized() * bent + by_boot.normalized() * smoothstep(0.12, 0.45, by_boot.length()) * (1.0 - bent)
	bent = minf(1.0, axle.length())
	var qt := Quaternion((was * (m.way as Vector3)).normalized(), u) * was
	if bent > 0.001:
		var has := qt * (m.axle as Vector3)
		has = (has - u * has.dot(u)).normalized()
		qt = Quaternion(u, has.signed_angle_to(axle.normalized(), u) * bent) * qt
	var lies := gf.basis.get_rotation_quaternion()
	var up := _sk.get_bone_parent(thigh)
	_sk.set_bone_pose_rotation(thigh, (_sk.get_bone_global_pose(up).basis.get_rotation_quaternion().inverse() * qt).normalized())
	var qc := qt * (m.calf as Quaternion)
	qc = Quaternion((qc * (m.calf_way as Vector3)).normalized(), f) * qc
	_sk.set_bone_pose_rotation(calf, (qt.inverse() * qc).normalized())
	_sk.set_bone_pose_rotation(foot, (qc.inverse() * lies).normalized())


## A boot's ankle and lie from where it's told to stand. Up on its toe it turns
## about the ball of it, toes up about its heel.
func _boot(s: String, f: Foot) -> Transform3D:
	var round := Basis(Vector3.UP, f.yaw)
	var leg: Dictionary = rig._leg[s]
	var rest := (rig._to_model.basis * _sk.get_bone_global_rest(rig._bone[s + "_foot"]).basis).orthonormalized()
	var pivot: Vector3 = (leg.toe as Vector3) - (leg.ankle as Vector3) if f.pitch > 0.0 else Vector3(0, -(leg.ankle as Vector3).y, -0.05)
	if f.pitch > 0.0:
		pivot.y = -(leg.ankle as Vector3).y
	var tip := Basis(Vector3.RIGHT, deg_to_rad(f.pitch))
	return Transform3D(round * tip * rest, f.at + round * (pivot - tip * pivot))


func _foot_yaw(s: String, lies: Basis) -> float:
	var rest := (rig._to_model.basis * _sk.get_bone_global_rest(rig._bone[s + "_foot"]).basis).orthonormalized()
	var z := lies.orthonormalized() * rest.inverse() * Vector3.BACK
	# (up on its toes the instep says it better than the toes do)
	z = z * Vector2(z.x, z.z).length() - lies.orthonormalized() * rest.inverse() * Vector3.UP * z.y
	return atan2(z.x, z.z)


func _ankle_high(s: String) -> float:
	return (rig._leg[s].ankle as Vector3).y


## How a hand lies: z along its fingers, y out of the back of it.
static func _lie(fingers: Vector3, palm_way: Vector3) -> Basis:
	var z := fingers.normalized()
	var y := -(palm_way - z * palm_way.dot(z))
	if y.length() < 0.001:
		y = Vector3.UP if absf(z.y) < 0.9 else Vector3.BACK
	y = y.normalized()
	return Basis(y.cross(z), y, z)


func _arms(delta: float, w: float) -> void:
	var me := rig.global_transform
	var b := me.basis.orthonormalized()
	var need := Vector3.ZERO
	var spare := 1.0       # how much arm he has left, of the hand that has the least
	for s in ["l", "r"]:
		var h: Hand = _hands[s]
		var k := h.w.at.x * w
		if k <= 0.002 or not h.aim.is_valid():
			h.now = []
			h.fresh = true
			continue
		var to: Array = h.aim.call()
		var e := TrooperRig.ease(clampf(h.t / h.secs, 0.0, 1.0))
		var goal := me.affine_inverse() * (to[0] as Vector3)
		var at := goal + h.off.at + h.arc * sin(e * PI)
		if shiver > 0.0:
			var c := _clock * 11.0 + (3.0 if s == "l" else 0.0)
			at += Vector3(sin(c * 1.7), sin(c * 2.3 + 1.0), sin(c * 1.3 + 2.0)) * shiver
		var way := (b.inverse() * _lie(to[1], to[2])).get_rotation_quaternion()
		if e < 1.0 and h.turn_off.length() > 0.0001:
			var o := h.turn_off * (1.0 - e)
			way = Quaternion(o.normalized(), o.length()) * way
		var shut := float(to[3]) if to.size() > 3 else 0.4
		h.grip.go(Vector3(shut, 0, 0), 0.18) if absf(h.grip.to().x - shut) > 0.01 else null
		var hint: Vector3 = to[4] if to.size() > 4 else Vector3(0.85 if s == "l" else -0.85, -0.45, -0.35)
		h.elbow = hint if h.elbow_from == Vector3.ZERO else h.elbow_from.normalized().lerp(hint.normalized(), e)
		var bent := h.elbow
		if k < 0.999:
			# On its way to his clip or out of it: the palm goes from the one place
			# to the other, and his arm with it. (Bone by bone it swings about.)
			at = (me.affine_inverse() * rig.palm_point(s)).lerp(at, k)
			way = (b.inverse() * _hand_lies(s)).get_rotation_quaternion().slerp(way, k)
			bent = _elbow_way(s).lerp(h.elbow.normalized(), k)
		if not h.now.is_empty() and delta > 0.0:
			h.vel = ((at - (h.now[0] as Vector3)) / maxf(delta, 0.001)).limit_length(4.0)
		h.now = [at, way]
		var hook := float(to[5]) if to.size() > 5 else -1.0
		_lay(s, h, me * at, (b * Basis(way)).get_rotation_quaternion(), b, bent, k, delta)
		var keep := {}
		if k < 0.3:
			for i in rig._fist_shut.get(s, {}):
				keep[i] = _sk.get_bone_pose_rotation(i)
		rig._grip(s, h.grip.at.x, 0.0, hook)
		for i in keep:
			_sk.set_bone_pose_rotation(i, (keep[i] as Quaternion).slerp(_sk.get_bone_pose_rotation(i), smoothstep(0.0, 0.3, k)))
		# Too far for his arm alone: his back goes with it.
		var from := me.affine_inverse() * rig.bone_pos(s + "_upper")
		var d := (goal + h.off.at) - from
		var far := maxf(0.0, d.length() - ARM) * k
		spare = minf(spare, maxf(0.0, ARM - d.length()) + (1.0 - k) * 0.3)
		if far > 0.0:
			var flat := Vector3(d.x, 0, d.z)
			var aside := flat / maxf(flat.length(), 0.05)
			need.x += far * 125.0 * clampf(aside.z, -0.4, 1.0) + far * 90.0 * clampf(-d.y - 0.25, 0.0, 0.6)
			need.z += far * 95.0 * aside.x
			need.y += far * 60.0 * (-1.0 if s == "l" else 1.0) * clampf(aside.z, 0.0, 1.0)
	need = need.clamp(Vector3(-14, -26, -22), Vector3(48, 26, 22))
	delta = minf(delta, 0.05)
	# (it's what's still missing with his back as it is now; with arm to spare he straightens up)
	var goal_lean := need + _lean * (1.0 - smoothstep(0.0, 0.10, spare))
	goal_lean = goal_lean.clamp(Vector3(-16, -28, -24), Vector3(55, 28, 24))
	if not holds("l") and not holds("r"):
		goal_lean = Vector3.ZERO
	goal_lean *= gives
	_lean_v += ((goal_lean - _lean) * 40.0 - _lean_v * 12.6) * delta
	_lean += _lean_v * delta


## How an arm is made, at rest: which way its bones lie in their own space, the
## axle of its elbow, and each bone against the one it hangs on.
func _measure(s: String) -> Dictionary:
	var c := _sk.get_bone_global_rest(_collar[s])
	var u := _sk.get_bone_global_rest(rig._bone[s + "_upper"])
	var f := _sk.get_bone_global_rest(rig._bone[s + "_fore"])
	var h := _sk.get_bone_global_rest(rig._bone[s + "_hand"])
	var qc := c.basis.get_rotation_quaternion()
	var qu := u.basis.get_rotation_quaternion()
	var qf := f.basis.get_rotation_quaternion()
	var qh := h.basis.get_rotation_quaternion()
	var way := (f.origin - u.origin).normalized()
	var axle := way.cross((rig._to_model.basis.inverse() * Vector3.BACK).normalized()).normalized()
	var plate := _sk.find_bone(_sk.get_bone_name(rig._bone[s + "_upper"]).replace("UpperArm", "Shoulder"))
	if plate != -1 and _sk.get_bone_parent(plate) != int(rig._bone[s + "_upper"]):
		plate = -1
	return {"a": f.origin.distance_to(u.origin), "b": h.origin.distance_to(f.origin),
		"lies": Basis(qu.inverse() * way, qu.inverse() * axle, qu.inverse() * way.cross(axle)).inverse(),
		"way": qu.inverse() * way, "fore_way": qf.inverse() * (h.origin - f.origin).normalized(),
		"upper": qc.inverse() * qu, "fore": qu.inverse() * qf, "hand": qf.inverse() * qh, "plate": plate}


## An arm laid so that its palm is on a point (the world's) and lies the way
## it's asked to, with an elbow that bends the way an elbow does. When that
## would break his wrist, his elbow goes round to where it's easier, as far as
## it can; and what's still too much his hand doesn't do.
func _lay(s: String, h: Hand, point: Vector3, lie: Quaternion, b: Basis, hint: Vector3, k: float, delta: float) -> void:
	var m: Dictionary = _arm_is[s]
	var g := _sk.global_transform
	var gq := g.basis.get_rotation_quaternion()
	var collar := _sk.get_bone_global_pose(_collar[s]).basis.get_rotation_quaternion()
	var hand := rig._bone_global(rig._bone[s + "_hand"])
	if not m.has("palm"):
		# (his fingers' roots never move in his hand: once will do)
		m.palm = hand.affine_inverse() * (g.affine_inverse() * rig.palm_point(s))
		m.big = 1.0 / maxf(g.basis.get_scale().x, 0.001)
		m.held = (gq.inverse() * _hand_lies(s).get_rotation_quaternion()).inverse() * hand.basis.get_rotation_quaternion()
	var to := g.affine_inverse() * point
	var sh := _sk.get_bone_global_pose(rig._bone[s + "_upper"]).origin
	var mine := gq.inverse() * b.get_rotation_quaternion()        # his own space -> the skeleton's
	var chest := gq.inverse() * rig.bone_moved("chest").basis.get_rotation_quaternion()
	var lies := (gq.inverse() * lie * (m.held as Quaternion)).normalized()
	var o := 1.0 if s == "l" else -1.0
	# (a hand that goes past its own shoulder goes round in front of it: his arm doesn't fold up any further)
	var ahead := chest * Vector3(o * 0.25, -0.15, 1.0).normalized()
	var clear := (float(m.a) + float(m.b)) * 0.46
	var wrist := to - lies * (m.palm as Vector3)
	wrist += ahead * maxf(0.0, clear - wrist.distance_to(sh)) * 1.25 * k
	var dir := (wrist - sh).normalized()
	# The side his elbow is on: as told; where that's nearly along his arm, as it was.
	var pole := mine * hint.normalized()
	pole -= dir * pole.dot(dir)
	if h.pole != Vector3.ZERO:
		var was := mine * h.pole
		pole += (was - dir * was.dot(dir)) * (0.55 * (1.0 - smoothstep(0.15, 0.6, pole.length())) + 0.02)
	pole = pole.normalized() if pole.length() > 0.001 else dir.cross(mine * Vector3.RIGHT).normalized()
	# And round from there to where his wrist has it easy.
	h.tick += 1
	if h.fresh or h.tick % 4 == 0:
		var limbs := _in_his_way()
		var least := INF
		var pick := h.best
		var least_by := INF
		var pick_by := h.best
		for i in range(-6, 7):
			var c := _strain(m, sh, wrist, dir, pole.rotated(dir, deg_to_rad(i * 17.0)), lies, collar, chest, o, limbs) + pow(i * 17.0 / 75.0, 2.0)
			if not h.fresh:
				c += pow((i * 17.0 - h.best) / 80.0, 2.0) * 0.6
			if c < least:
				least = c
				pick = i * 17.0
			if c < least_by and absf(i * 17.0 - h.best) < 18.0:
				least_by = c
				pick_by = i * 17.0
		# (no more than a bit better on the other side of his knee: it stays on this one)
		if not h.fresh and least_by < least + 1.2:
			least = least_by
			pick = pick_by
		for d in [-8.0, 8.0]:
			var c := _strain(m, sh, wrist, dir, pole.rotated(dir, deg_to_rad(pick + d)), lies, collar, chest, o, limbs) + pow((pick + d) / 75.0, 2.0)
			if not h.fresh:
				c += pow((pick + d - h.best) / 80.0, 2.0) * 0.6
			if c < least:
				least = c
				pick += d
				break
		h.best = pick
	if h.fresh:
		h.round = h.best
		h.round_v = 0.0
	else:
		var dt := minf(delta, 0.05)
		h.round_v += ((h.best - h.round) * 60.0 - h.round_v * 15.5) * dt
		h.round += h.round_v * dt
	pole = pole.rotated(dir, deg_to_rad(h.round * k))
	if not h.fresh and h.pole != Vector3.ZERO:
		# (an elbow doesn't fly about when his hand goes past his shoulder)
		var was := mine * h.pole
		was -= dir * was.dot(dir)
		if was.length() > 0.02:
			was = was.normalized()
			var far := was.signed_angle_to(pole, dir)
			var most := deg_to_rad(420.0) * maxf(delta, 0.001)
			if absf(far) > most:
				pole = was.rotated(dir, signf(far) * most)
	h.pole = mine.inverse() * pole
	var got := []
	# (an open hand that can't lie flat: its fingertips stay on the thing, the heel of it comes up)
	var into := gq.inverse() * lie * Vector3.DOWN
	var flat := (1.0 - smoothstep(0.35, 0.65, h.grip.at.x)) * k
	for pass_i in 3:
		wrist = to - lies * (m.palm as Vector3)
		wrist += ahead * maxf(0.0, clear - wrist.distance_to(sh)) * 1.25 * k
		got = _bones(m, sh, wrist, pole)
		var rel := (got[1] as Quaternion).inverse() * lies
		var rest: Quaternion = m.hand
		var turned := _twist_of(rest, rel)
		turned = h.twist + wrapf(turned - h.twist, -180.0, 180.0) if not h.fresh else turned
		if absf(turned) > 230.0:
			turned = wrapf(turned, -180.0, 180.0)
		var may := soft(turned, TWIST)
		if not h.fresh:
			may = h.twist + clampf(may - h.twist, -500.0 * maxf(delta, 0.001), 500.0 * maxf(delta, 0.001))
		var from := rest * Vector3.RIGHT
		var bent := rel * Vector3.RIGHT
		var far := from.angle_to(bent)
		var swing := Quaternion.IDENTITY
		if far > 0.001 and far < PI - 0.001:
			swing = Quaternion(from.cross(bent).normalized(), deg_to_rad(soft(rad_to_deg(far), WRIST)))
		lies = ((got[1] as Quaternion) * swing * rest * Quaternion(Vector3.RIGHT, deg_to_rad(may))).normalized()
		if pass_i == 2:
			h.twist = may
		elif flat > 0.0:
			var tips: Vector3 = (lies * (m.held as Quaternion).inverse()) * Vector3.BACK * 0.115 * float(m.big)
			to = g.affine_inverse() * point - into * maxf(0.0, tips.dot(into) - 0.004 * float(m.big)) * flat
	# (a hand turns over in a moment, not in no time)
	var turn_most := deg_to_rad(620.0) * maxf(delta, 0.001)
	var rest_way := (m.hand as Quaternion) * Vector3.RIGHT
	if not h.fresh:
		var was := (mine * h.lay).normalized()
		var by := was.angle_to(lies.normalized())
		if by > turn_most:
			# (no slower than his wrist lets it: his forearm may be going round as well)
			var easy := ((got[1] as Quaternion) * rest_way)
			for much in [1.0, 1.6, 2.5, 4.0]:
				var slow := was.slerp(lies.normalized(), minf(1.0, turn_most * much / by)).normalized()
				if much == 4.0 or easy.angle_to(slow * Vector3.RIGHT) < deg_to_rad(WRIST + 12.0):
					lies = slow
					break
	h.lay = (mine.inverse() * lies).normalized()
	if h.fresh:
		h.rolled = 0.0
		h.rolls = Vector2.ZERO
	h.fresh = false
	# His forearm takes its half of what his hand is turned.
	var up: Quaternion = got[0]
	var fore := (got[1] as Quaternion) * Quaternion(m.fore_way, deg_to_rad(h.twist * 0.5))
	h.rolled = minf(h.rolled + delta / 0.45, k)
	if h.rolled < 0.999:
		# (they come round about their own length more slowly than they get there: his elbow plates don't flip over)
		var left := 1.0 - smoothstep(0.0, 1.0, h.rolled)
		h.rolls.x = _roll(_sk.get_bone_global_pose(rig._bone[s + "_upper"]).basis.get_rotation_quaternion(), up, m.way, h.rolls.x)
		h.rolls.y = _roll(_sk.get_bone_global_pose(rig._bone[s + "_fore"]).basis.get_rotation_quaternion(), fore, m.fore_way, h.rolls.y)
		up = Quaternion((up * (m.way as Vector3)).normalized(), -h.rolls.x * left) * up
		fore = Quaternion((fore * (m.fore_way as Vector3)).normalized(), -h.rolls.y * left) * fore
	else:
		h.rolls = Vector2.ZERO
	var w := smoothstep(0.0, 0.3, k)
	var plate: int = m.plate
	if plate != -1:
		# (the plate on his shoulder doesn't go round with the arm in it)
		var plain := collar * (m.upper as Quaternion)
		plain = Quaternion((plain * (m.way as Vector3)).normalized(), (up * (m.way as Vector3)).normalized()) * plain
		var p := (up.inverse() * plain * _sk.get_bone_rest(plate).basis.get_rotation_quaternion()).normalized()
		_sk.set_bone_pose_rotation(plate, _sk.get_bone_pose_rotation(plate).slerp(p, w))
	for e in [["_upper", collar.inverse() * up], ["_fore", up.inverse() * fore], ["_hand", fore.inverse() * lies]]:
		var i: int = rig._bone[s + e[0]]
		_sk.set_bone_pose_rotation(i, _sk.get_bone_pose_rotation(i).slerp((e[1] as Quaternion).normalized(), w).normalized())


## How far a bone has to go round about its own length to get from the one lie to
## the other (radians), counted on from what it was a frame ago.
static func _roll(from: Quaternion, to: Quaternion, way: Vector3, was: float) -> float:
	var u := (to * way).normalized()
	var q := to * (Quaternion((from * way).normalized(), u) * from).inverse()
	var x := 2.0 * atan2(Vector3(q.x, q.y, q.z).dot(u), q.w)
	return was + wrapf(x - was, -PI, PI)


## His upper arm and forearm (the skeleton's space) for a wrist there and an elbow on that side.
static func _bones(m: Dictionary, sh: Vector3, wrist: Vector3, pole: Vector3) -> Array:
	var a: float = m.a
	var b: float = m.b
	var d := wrist - sh
	var dir := d.normalized()
	pole = (pole - dir * pole.dot(dir)).normalized()
	var dist := clampf(d.length(), maxf(absf(a - b) * 1.05, (a + b) * 0.25), (a + b) * 0.998)
	var ang := acos(clampf((a * a + dist * dist - b * b) / (2.0 * a * dist), -1.0, 1.0))
	var u := dir * cos(ang) + pole * sin(ang)
	var f := (dir * dist - u * a).normalized()
	var axle := pole.cross(dir)
	var up := (Basis(u, axle, u.cross(axle)) * (m.lies as Basis)).get_rotation_quaternion()
	var fore := up * (m.fore as Quaternion)
	return [up, Quaternion((fore * (m.fore_way as Vector3)).normalized(), f) * fore, u]


## What his elbows go round: his trunk and his helmet, his legs while he sits or
## kneels, the man beside him and the walls. [from, to, how thick, a metre] or [wall, a metre] (the skeleton's space)
func _in_his_way() -> Array:
	var big := 1.0 / maxf(_sk.global_transform.basis.get_scale().x, 0.001)
	var hip := _sk.get_bone_global_pose(rig._bone.pelvis).origin
	var top := (_sk.get_bone_global_pose(rig._bone.l_upper).origin + _sk.get_bone_global_pose(rig._bone.r_upper).origin) * 0.5
	var face := _sk.global_transform.affine_inverse() * (rig.bone_moved("head") * Vector3(0, 1.64, 0.04))
	var out := [[hip, hip.lerp(top, 0.75), 0.12 * big, big], [face, face + (top - hip) * 0.01, 0.13 * big, big]]
	if not walls.is_empty():
		var there: Transform3D = _sk.global_transform.affine_inverse() * (rig.get_parent() as Node3D).global_transform
		for w in walls:
			out.append([there * w, big])
	if is_instance_valid(beside) and beside.seen.has("hips") and beside.rig.global_position.distance_to(rig.global_position) < 1.3:
		var here := _sk.global_transform.affine_inverse()
		var hips: Vector3 = here * (beside.seen.hips as Vector3)
		out.append([hips, hips.lerp(here * (((beside.seen.l_shoulder as Vector3) + (beside.seen.r_shoulder as Vector3)) * 0.5), 0.85), 0.13 * big, big])
		for s in ["l", "r"]:
			out.append([here * (beside.seen[s + "_hip"] as Vector3), here * (beside.seen[s + "_knee"] as Vector3), 0.075 * big, big])
			out.append([here * (beside.seen[s + "_knee"] as Vector3), here * (beside.seen[s + "_foot"] as Transform3D).origin, 0.062 * big, big])
	if _seat_w.at.x < 0.5:
		return out
	for s in ["l", "r"]:
		var at := []
		for k in ["_thigh", "_calf", "_foot"]:
			at.append(_sk.get_bone_global_pose(rig._bone[s + k]).origin)
		out.append([at[0], at[1], 0.075 * big, big])
		out.append([at[1], at[2], 0.062 * big, big])
	return out


## How hard an arm would have it that way (0: easy).
static func _strain(m: Dictionary, sh: Vector3, wrist: Vector3, _dir: Vector3, pole: Vector3, lies: Quaternion, collar: Quaternion, chest: Quaternion, o: float, limbs := []) -> float:
	var got := _bones(m, sh, wrist, pole)
	var rel := (got[1] as Quaternion).inverse() * lies
	var turned := absf(_twist_of(m.hand, rel))
	var bent := rad_to_deg((rel * Vector3.RIGHT).angle_to((m.hand as Quaternion) * Vector3.RIGHT))
	var arm := absf(_twist_of(m.upper, collar.inverse() * (got[0] as Quaternion)))
	var u := chest.inverse() * (got[2] as Vector3)
	var through := 0.0
	var elbow := sh + (got[2] as Vector3) * float(m.a)
	for x in limbs:
		if x[0] is Plane:
			through += pow(maxf(0.0, 0.056 - (x[0] as Plane).distance_to(elbow) / float(x[1])) / 0.018, 2.0)
			continue
		for part in [[sh.lerp(elbow, 0.4), elbow, 0.052], [elbow, elbow.lerp(wrist, 0.85), 0.046]]:
			var near := Geometry3D.get_closest_points_between_segments(part[0], part[1], x[0], x[1])
			through += pow(maxf(0.0, (float(x[2]) - near[0].distance_to(near[1])) / float(x[3]) + float(part[2])) / 0.022, 2.0)
	return through + pow(maxf(0.0, bent - 40.0) / 20.0, 2.0) + pow(maxf(0.0, turned - 50.0) / 22.0, 2.0) + pow(maxf(0.0, arm - 80.0) / 20.0, 2.0) \
		+ pow(maxf(0.0, -u.x * o - 0.15) / 0.22, 2.0) + pow(maxf(0.0, -u.z - 0.60) / 0.2, 2.0) + pow(maxf(0.0, u.y + 0.40) / 0.36, 2.0)


## Degrees a bone is turned about its own length against how it lies at rest.
static func _twist_of(q0: Quaternion, q: Quaternion) -> float:
	var a := q0 * Vector3.RIGHT
	var b := q * Vector3.RIGHT
	var swing := Quaternion(a, b) if a.dot(b) > -0.9999 else Quaternion(q0 * Vector3.BACK, PI)
	var left := (swing * q0).inverse() * q
	return rad_to_deg(wrapf(2.0 * atan2(left.x, left.w), -PI, PI))


## How a hand lies as it is now (the world's): z along its fingers.
func _hand_lies(s: String) -> Basis:
	var g := _sk.global_transform.basis.orthonormalized()
	if not (rig._fingers.has(s + "_mid1") and rig._fingers.has(s + "_index") and rig._fingers.has(s + "_pinky")):
		return g
	var hand := rig._bone_global(rig._bone[s + "_hand"])
	var f := (rig._bone_global(rig._fingers[s + "_mid1"]).origin - hand.origin).normalized()
	var k := (rig._bone_global(rig._fingers[s + "_index"]).origin - rig._bone_global(rig._fingers[s + "_pinky"]).origin).normalized()
	return _lie(g * f, g * f.cross(k) * (-1.0 if s == "r" else 1.0))


## And which way his elbow is, off the line from his shoulder to his hand (his own space).
func _elbow_way(s: String) -> Vector3:
	var a := rig.bone_pos(s + "_upper")
	var line := (rig.bone_pos(s + "_hand") - a).normalized()
	var to := rig.bone_pos(s + "_fore") - a
	to -= line * to.dot(line)
	if to.length() < 0.02:
		return Vector3(0.6 if s == "l" else -0.6, -0.6, -0.5).normalized()
	return (rig.global_basis.orthonormalized().inverse() * to).normalized()


## What came of it, for everybody who asks before the next frame.
func _note(delta: float) -> void:
	for s in ["l", "r"]:
		seen[s + "_palm"] = rig.palm_point(s)
		seen[s + "_foot"] = _sk.global_transform * _sk.get_bone_global_pose(rig._bone[s + "_foot"])
		seen[s + "_lie"] = _hand_lies(s)
		seen[s + "_bent"] = _elbow_way(s)
		# (where his hip joint ended up: asked between two frames the bones lie as his clip has them)
		seen[s + "_hip"] = rig.bone_pos(s + "_thigh")
		seen[s + "_knee"] = rig.bone_pos(s + "_calf")
		seen[s + "_shoulder"] = rig.bone_pos(s + "_upper")
	for k in ["head", "chest", "pelvis"]:
		seen[k + "_moved"] = rig.bone_moved(k)
	seen["hips"] = rig.bone_pos("pelvis")
	var hm: Transform3D = seen.head_moved
	seen["head"] = Transform3D(hm.basis, hm * Vector3(0, 1.63, 0.13))
	if not _was.is_empty():
		for e in [["hand", "l_palm"], ["hand", "r_palm"], ["hips", "hips"], ["foot", "l_foot"], ["foot", "r_foot"], ["head", "head"]]:
			var p: Vector3 = seen[e[1]].origin if seen[e[1]] is Transform3D else seen[e[1]]
			var d := p.distance_to(_was[e[1]])
			if d > float(far_moved[e[0]]):
				far_moved[e[0]] = d
				far_when[e[0]] = snappedf(_clock, 0.01)
	for k in ["l_palm", "r_palm", "hips", "l_foot", "r_foot", "head"]:
		_was[k] = seen[k].origin if seen[k] is Transform3D else seen[k]


func forget_moved() -> void:
	far_moved = {"hand": 0.0, "foot": 0.0, "hips": 0.0, "head": 0.0}
	far_when = {}
