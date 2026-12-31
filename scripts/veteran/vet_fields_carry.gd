class_name VetFieldsCarry
extends RefCounted
## One man carries another in both arms: under his shoulder blades and under
## his knees, his head at the carrier's right. He goes down on a knee with him
## and lays him on the ground, his legs and his hips first, then his back, his
## head last, and draws his hands out from under him; or takes him up again,
## the other way round.
##
## The one who's carried is a line of five points that hang from each other
## (head, shoulders, hips, knees, heels). In somebody's arms they go with the
## shoulders of whoever has him; on the ground they lie on it; and each of them
## gets from the one to the other in its own time (`on`). What he can't do is
## float: his lowest side is where the arms or the ground are.
##
##   var c := VetFieldsCarry.new(man, lost, ground)     man: VetFieldsMan, ground(Vector2) -> height
##   var d := VetFieldsCarry.new(other, lost, ground, c)     the next one who takes him up
##   c.hold()                         he has him in his arms, from now on
##   await c.lay(where)               where: Transform3D on the ground, his hips there, his head at +z
##   c.lying(where)                   he lies there, nobody has him
##   await c.take()                   he stands behind him (stand()) and picks him up
##   c.tick(delta)                    every frame, after the man's own tick

signal ticked(delta: float)

const CLIP := "rescue/kneel_by"      ## down on a knee over somebody and up again: from 0 down, 2.0 to 3.6 there, 5.1 up
const DOWN_AT := 2.05
const RISE_AT := 3.62
const UP_AT := 4.95
## Measured on him as he lies (clip life/sleeping, made for a bed): how far that is over what he lies on.
const BED := 0.128
const HIPS := Vector3(0.0, 0.27, 0.08)
const BACK := 0.46                   ## from his hips to his shoulders
const THICK := 0.146                 ## from the middle of his back down to what he lies on
## In the arms: his shoulders and his hips from the middle of the carrier's shoulders.
const ARM_BACK := Vector2(-0.33, -0.27)
const ARM_HIPS := Vector2(0.10, -0.40)
const ARM_OUT := 0.47
const KNEE := 0.082                  ## the middle of his knee is that far off the ground at least
const LOW_ELBOW := Vector3(0.35, -0.80, -0.60)       ## of a hand that lies under him palm up, down at the ground
const HEEL := 0.088
const FRONT := 0.027                 ## how high his front boot is in that clip, down on his knee
const REACH := 0.79                  ## his hips on the ground, before the one who kneels
const ASIDE := 0.13

var m: VetFieldsMan
var r: TrooperRig
var lost: TrooperRig
var ground := Callable()
var has := false                     ## he's in his arms, or going there or down from there
var stays := false                   ## once he has laid him down he stays by him, on his knee
var on := {"back": 0.0, "hips": 0.0, "legs": 0.0, "head": 0.0}     ## 0 in the arms, 1 on the ground
var kneels := 0.0                    ## how far down the carrier is
var where := Transform3D.IDENTITY    ## where he lies
var arm_down := 1.0                  ## how freely his far arm hangs
var held_head := 0.0                 ## a hand under his helmet
var tucks := 0.0                     ## his shins hang in under his knees: where there's little room to either side
var hitch := 0.0                     ## metres he has him higher just now, to get a better hold
var _lie := {}
var _dir := {}                       ## which way his legs lie, in his own space
var _at := {}                        ## the points he hangs by, with their own weight: name -> [where, how fast]
var _swing := Vector2.ZERO
var _swing_v := Vector2.ZERO
var _was := Vector3.INF
var _last := Vector3.INF


## before: who had him until now (what's known of how he lies goes on from him).
func _init(man: VetFieldsMan, who: TrooperRig, floor_at: Callable, before: VetFieldsCarry = null) -> void:
	m = man
	r = man.rig
	lost = who
	ground = floor_at
	if before != null and not before._lie.is_empty():
		_lie = before._lie
		_dir = before._dir
		return
	lost.anim = "life/sleeping"
	if lost.is_inside_tree():
		lost.play_anim("life/sleeping", 0.0, 0.5)


## How he lies with nothing under him but a floor: learned from the clip, once.
func learn() -> bool:
	if not _lie.is_empty():
		return true
	if lost._player == null or lost._player.current_animation != "life/sleeping":
		return false
	var sk := lost.skeleton()
	for i in sk.get_bone_count():
		_lie[i] = sk.get_bone_pose_rotation(i)
	lost.set_process(false)
	lost._player.active = false
	var inv := lost.global_transform.orthonormalized().affine_inverse()
	for s in ["l", "r"]:
		_dir[s + "_thigh"] = (inv * lost.bone_pos(s + "_calf") - inv * lost.bone_pos(s + "_thigh")).normalized()
		_dir[s + "_calf"] = (inv * lost.bone_pos(s + "_foot") - inv * lost.bone_pos(s + "_calf")).normalized()
	return true


func hold() -> void:
	has = true
	kneels = 0.0
	for k in on:
		on[k] = 0.0
	arm_down = 1.0
	held_head = 0.0
	_at = {}
	m.over = pose
	m.hand("r", under_back, 0.01)
	m.hand("l", under_knees, 0.01)


## He lies there and nobody has him.
func lying(at: Transform3D) -> void:
	has = false
	where = at
	for k in on:
		on[k] = 1.0
	arm_down = 0.0
	held_head = 0.0
	if learn():
		_pose_lost(1.0 / 60.0)


## Where whoever takes him up stands, and which way he faces.
func stand(at: Transform3D) -> Transform3D:
	var head := at.basis.z * Vector3(1, 0, 1)
	var to := Vector3.UP.cross(head).normalized()       # (from him to the one on the ground)
	to = -to if to.dot(at.basis.x) < 0.0 else to
	return Transform3D(Basis(Vector3.UP, atan2(to.x, to.z)), at.origin - to * REACH + head.normalized() * ASIDE)


func tick(delta: float) -> void:
	if delta <= 0.0:
		return
	if not has and _lie.is_empty():
		lying(where)
	ticked.emit(delta)


func _secs(t: float) -> void:
	while t > 0.0:
		t -= await ticked


func _during(secs: float, fn: Callable) -> void:
	var t := 0.0
	while t < secs:
		t += await ticked
		fn.call(minf(t, secs))


static func _e(t: float, a: float, b: float) -> float:
	return smoothstep(a, b, t)


# ================================================================ down, and up

func _kneel(secs: float) -> void:
	# (into the clip's own stance first, a step with his left)
	m.play(CLIP, 0.45, 0.0, 0.0)
	_boots(false)
	await _secs(0.5)
	_boots(true)
	m.rig.clip_speed(DOWN_AT / secs)


func _boots(clip: bool) -> void:
	if m.body != null and is_instance_valid(m.body):
		m.body.upright = false
		m.body.loose = false
		m.body.afloor = clip


## Down on a knee with him, and onto the ground: there, his head at +z.
func lay(at: Transform3D) -> void:
	where = at
	await _kneel(1.9)
	m.bow(34.0, 2.7)
	await _during(1.9, func(t: float) -> void:
		kneels = _e(t, 0.0, 1.8)
		on.legs = _e(t, 1.0, 2.3) * 0.999
		on.hips = _e(t, 1.1, 2.5))
	m.rig.clip_speed(0.22)
	await _during(1.0, func(t: float) -> void:
		on.legs = _e(t + 1.9, 1.0, 2.3)
		on.hips = _e(t + 1.9, 1.1, 2.5)
		on.back = _e(t, 0.0, 1.35)
		arm_down = 1.0 - _e(t, 0.4, 1.4))
	Sfx.play_at("armour_move_1", lost, -10.0)
	# His knees are down: that hand comes out from under them, towards himself, and lies on his chest.
	m.hand("l", on_chest, 1.15, Vector3(0, 0.10, -0.16))
	await _during(0.4, func(t: float) -> void:
		on.back = _e(t + 1.0, 0.0, 1.35)
		arm_down = 1.0 - _e(t + 1.0, 0.4, 1.4)
		held_head = _e(t, 0.0, 0.4))
	# The other slides up from his shoulders to his helmet, and that goes down last.
	m.hand("r", under_head, 0.9, Vector3(0, 0.03, -0.05))
	m.turn_bone("chest", Vector3(9.0, -17.0, 4.0), 0.9)
	m.turn_bone("spine", Vector3(4.0, -12.0, 0.0), 0.9)
	await _secs(0.9)
	await _during(1.15, func(t: float) -> void: on.head = _e(t, 0.0, 1.1))
	Sfx.play_at("hit_ground_2", lost, -26.0)
	m.hand("r", beside_head, 0.6, Vector3(0, 0.02, -0.04))
	await _secs(1.5)
	has = false
	if stays:
		m.over = Callable()
		m.rig.clip_speed(0.01)
		return
	# And up again, his hand on his own knee.
	m.hand("l", on_knee, 0.9, Vector3(0, 0.06, -0.06))
	m.hand("r", at_side, 1.3, Vector3(0, 0.05, -0.03))
	m.turn_bone("chest", Vector3.ZERO, 1.2)
	m.turn_bone("spine", Vector3.ZERO, 1.2)
	await _secs(0.35)
	await _rise(1.65)
	m.let_go("l", 0.9)
	m.let_go("r", 0.7)
	m.play(m.stand, 0.6, 0.0)
	_boots(false)
	await _secs(0.7)
	_free()


func _rise(secs: float) -> void:
	m.rig.play_part(CLIP, RISE_AT, UP_AT, 0.3, (UP_AT - RISE_AT) / secs, RISE_AT)
	m.bow(0.0, secs * 0.9)
	await _during(secs, func(t: float) -> void: kneels = 1.0 - _e(t, 0.05, secs))


func _free() -> void:
	m.over = Callable()
	if m.body != null and is_instance_valid(m.body):
		m.body.upright = true
		m.body.loose = true


## He stands where stand() says: down to him, hands under him, and up.
func take() -> void:
	m.over = pose
	# (the clip holds an arm straight out before him all the way down)
	m.hand("r", _before_him, 0.5)
	m.hand("l", _on_his_knee, 1.3)
	await _kneel(1.7)
	m.bow(36.0, 2.3)
	await _during(1.1, func(t: float) -> void: kneels = _e(t, 0.0, 1.6))
	m.hand("r", under_back, 1.0, Vector3(0, 0.05, -0.05))
	m.hand("l", under_knees, 1.1, Vector3(0, 0.05, -0.05))
	await _during(0.6, func(t: float) -> void: kneels = _e(t + 1.1, 0.0, 1.6))
	m.rig.clip_speed(0.2)
	await _secs(0.7)
	Sfx.play_at("armour_move_2", lost, -10.0)
	has = true
	_at = {}
	# His back first, then his knees; his head falls back and his arm comes off the ground.
	await _during(1.5, func(t: float) -> void:
		on.head = 1.0 - _e(t, 0.0, 0.8)
		on.back = 1.0 - _e(t, 0.0, 1.35)
		on.legs = 1.0 - _e(t, 0.15, 1.5)
		on.hips = 1.0 - _e(t, 0.25, 1.5)
		arm_down = _e(t, 0.2, 1.2))
	await _rise(1.9)
	m.play(m.stand, 0.6, 0.0)
	_boots(false)
	await _secs(0.7)
	if m.body != null and is_instance_valid(m.body):
		m.body.upright = true


# ================================================================ him

## Called when the carrier is posed for this frame (VetFieldsMan.over).
func pose(delta: float) -> void:
	m.boot_down("l", FRONT * kneels)     # (the clip has the boot before him a little off the ground)
	if learn():
		_pose_lost(delta)


## The middle between the carrier's shoulders, in his own upright space.
func _shoulders() -> Vector3:
	return _me().affine_inverse() * ((r.bone_pos("l_upper") + r.bone_pos("r_upper")) * 0.5)


func _me() -> Transform3D:
	return Transform3D(Basis(Vector3.UP, r.global_rotation.y), r.global_position)


## A point that goes after its place with a little give: he has weight.
func _give(called: String, to: Vector3, delta: float) -> Vector3:
	if not _at.has(called) or (_at[called][0] as Vector3).distance_to(to) > 0.6:
		_at[called] = [to, Vector3.ZERO]
	var a: Array = _at[called]
	var left := minf(delta, 0.1)
	while left > 0.0:
		var dt := minf(left, 0.017)
		left -= dt
		a[1] += ((to - a[0]) * 520.0 - (a[1] as Vector3) * 38.0) * dt
		a[0] += (a[1] as Vector3) * dt
	return a[0]


func _pose_lost(delta: float) -> void:
	var sk := lost.skeleton()
	for i: int in _lie:
		sk.set_bone_pose_rotation(i, _lie[i])
	var flat := Transform3D(where.basis.orthonormalized(), where.origin + where.basis.y.normalized() * -BED - where.basis.z.normalized() * HIPS.z)
	var hips := flat * HIPS
	var back := flat * (HIPS + Vector3(0, 0, BACK))
	var side := where.basis.x.normalized()
	var up_ := 1.0 - float(on.hips)
	if has:
		var me := _me()
		var sh := _shoulders()
		var out := lerpf(sh.z + ARM_OUT, minf(sh.z + ARM_OUT, REACH), kneels)
		var h_arm := _give("hips", Vector3(ARM_HIPS.x, sh.y + ARM_HIPS.y + hitch, out), delta)
		var b_arm := _give("back", Vector3(ARM_BACK.x, sh.y + ARM_BACK.y + hitch, out), delta)
		hips = (me * h_arm).lerp(hips, on.hips)
		back = (me * b_arm).lerp(back, on.back)
		# (once his back is off the ground he turns with whoever has him, wherever that one goes)
		var arms := (me.basis * Vector3(0, -0.20, 1)).normalized()
		var up_there := clampf(1.0 - float(on.back), 0.0, 1.0)
		if up_there >= 1.0:
			side = arms
		elif side.dot(arms) > -0.9:
			side = side.slerp(arms, up_there)
	var z := (back - hips).normalized()
	var x := (side - z * side.dot(z)).normalized()
	var b := Basis(x, z.cross(x).normalized(), z)
	lost.global_transform = Transform3D(b, hips - b * HIPS)
	var loose := 1.0 - float(on.back)
	lost.nudge("chest", -8.0 * loose)
	# His legs: over the arm that has his knees, or along the ground.
	for s: String in ["l", "r"]:
		var own := 1.0 if s == "l" else 0.0
		var hang := 1.0 - float(on.legs)
		var along := (-z * Vector3(1, 0, 1)).normalized()
		var thigh := (along + Vector3.UP * lerpf(0.62, 0.52, own) + x * lerpf(-0.03, 0.05, own)).normalized()
		var calf := (along * (lerpf(0.36, 0.22, own) - 0.42 * tucks) + Vector3.DOWN).normalized()
		# (nor any steeper than his leg has room for when it's straight: his knee would have to go the other way)
		var hip := lost.bone_pos(s + "_thigh")
		var knee := lost.bone_pos(s + "_calf")
		var foot := lost.bone_pos(s + "_foot")
		var to := _over_ground(hip, knee, _between(b * (_dir[s + "_thigh"] as Vector3), thigh, hang), KNEE, along)
		_point(s + "_thigh", s + "_calf", _over_ground(hip, hip + (knee - hip).normalized() * (hip.distance_to(knee) + knee.distance_to(foot)), to, HEEL, along))
		# (no heel goes into the ground: his knee opens as it comes down)
		_point(s + "_calf", s + "_foot", _over_ground(lost.bone_pos(s + "_calf"), lost.bone_pos(s + "_foot"), _between(b * (_dir[s + "_calf"] as Vector3), calf, hang), HEEL, along))
	# His head falls back over the arm, unless a hand has it.
	var lolls := loose * (1.0 - float(on.head))
	lost.nudge("head", -20.0 * lolls + 16.0 * held_head * (1.0 - float(on.head)), 8.0 * lolls, 9.0 * lolls)
	_arms(b, x, z, delta)


## Which way a bone from one joint to the next can go without that one coming
## nearer to the ground than `high`: no steeper down than there's room for.
func _over_ground(from: Vector3, next: Vector3, way: Vector3, high: float, along: Vector3) -> Vector3:
	var long := from.distance_to(next)
	var room := (from.y - _floor(from + way * long) - high) / long
	if -way.y <= room:
		return way
	var flat_ := Vector3(way.x, 0, way.z).normalized() if Vector2(way.x, way.z).length() > 0.05 else along
	var dn := clampf(room, -0.6, 1.0)
	return flat_ * sqrt(1.0 - dn * dn) + Vector3.DOWN * dn


func _floor(p: Vector3) -> float:
	return float(ground.call(Vector2(p.x, p.z))) if ground.is_valid() else 0.0


static func _between(a: Vector3, to: Vector3, k: float) -> Vector3:
	a = a.normalized()
	to = to.normalized()
	return a.slerp(to, clampf(k, 0.0, 1.0)) if absf(a.dot(to)) < 0.999 else a.lerp(to, k).normalized()


func _point(bone: String, child: String, world: Vector3) -> void:
	lost._point(bone, child, (lost._model.global_transform.basis.orthonormalized().inverse() * world).normalized())


## The arm nearer the carrier lies on his own belly; the other hangs from his
## shoulder and swings, and lies on the ground beside him when he does.
func _arms(b: Basis, x: Vector3, z: Vector3, delta: float) -> void:
	# (his left is at -x, as he lies)
	var belly := lost.bone_moved("spine")
	_hand("l", belly * Vector3(0.105, 1.075, 0.235), (belly.basis * Vector3(-0.80, -0.55, 0.05)).normalized(), (belly.basis * Vector3(0.0, 0.05, -1.0)).normalized(), Vector3(-0.75, -0.80, -0.15), 0.25)
	var from := lost.bone_pos("r_upper")
	if _was == Vector3.INF or _was.distance_to(from) > 0.5:
		_was = from
	var push := ((from - _was) / maxf(delta, 0.001)).limit_length(3.0)
	_was = from
	var left := minf(delta, 0.1)
	while left > 0.0:
		var dt := minf(left, 0.02)
		left -= dt
		_swing_v += (-Vector2(push.x, push.z) * 3.0 - _swing * 28.0 - _swing_v * 2.4) * dt
		_swing += _swing_v * dt
	_swing = _swing.limit_length(0.2)
	var over := clampf(from.y - _floor(from) - 0.075, 0.03, 0.60)
	var drop := minf(over, 0.575)
	var away := (x * Vector3(1, 0, 1)).normalized()
	var to_feet := (-z * Vector3(1, 0, 1)).normalized()
	var flat := (away * 0.75 + to_feet * 0.65).normalized() * sqrt(maxf(0.0, 0.60 * 0.60 - drop * drop)) * 0.96
	var hangs := from + Vector3.DOWN * drop + flat + Vector3(_swing.x, 0, _swing.y) * clampf(drop / 0.5, 0.0, 1.0)
	var lies := lost.global_transform * Vector3(0.345, BED + 0.050, 0.03)
	var k := arm_down
	var steep := clampf(drop / 0.5, 0.0, 1.0)
	var fingers := _between(-z, _between((to_feet + away * 0.4).normalized(), (Vector3.DOWN + away * 0.15).normalized(), steep), k)
	var palm := _between((Vector3.DOWN * 0.75 - x * 0.65).normalized(), (-x + to_feet * 0.35).normalized(), k * steep)
	_hand("r", lies.lerp(hangs, k), fingers, palm, Vector3(0.8, -0.1, -0.3).lerp(Vector3(0.35, 0.0, 0.7), k * steep), 0.35)


func _hand(s: String, at: Vector3, fingers: Vector3, palm: Vector3, elbow: Vector3, grip: float) -> void:
	lost.hinged[s] = true
	var can: Array = VetFieldsMan.Wrist.within(lost, s, [at, fingers, palm, grip, elbow])
	lost.lay_hand(s, can[0], can[1], can[2], can[4], can[3])


# ================================================================ the carrier's hands: [palm, fingers, palm's way, elbow, grip]

func _line() -> Array:
	var h := lost.bone_pos("pelvis")
	var s := (lost.bone_pos("l_upper") + lost.bone_pos("r_upper")) * 0.5
	return [h, s]


func _over(p: Vector3) -> Vector3:
	return Vector3(p.x, maxf(p.y, _floor(p) + 0.040), p.z)


func _before_him() -> Array:
	var g := _me().basis
	return [r.bone_pos("pelvis") + g * Vector3(-0.20, 0.02, 0.36), (g * Vector3(0.15, -0.55, 0.8)).normalized(), (g * Vector3(0.75, -0.55, -0.35)).normalized(), Vector3(-0.35, -0.80, -0.45), 0.35]


func _on_his_knee() -> Array:
	var g := _me().basis
	return [r.bone_pos("l_calf") + g * Vector3(0.01, 0.105, -0.05), (g * Vector3(-0.25, -0.25, 0.95)).normalized(), (g * Vector3(0.0, -1.0, -0.2)).normalized(), Vector3(0.75, -0.25, -0.50), 0.25]


func under_back() -> Array:
	var me := _me()
	var l := _line()
	var b := lost.global_basis.orthonormalized()
	var at: Vector3 = (l[1] as Vector3).lerp(l[0], 0.22)
	var low := smoothstep(0.45, 1.0, float(on.back))
	# (under him; and as he comes down on it, out to his near side)
	at += -b.y * (THICK + 0.012) - b.x * lerpf(0.02, 0.17, low)
	return [_over(at), (me.basis.z + Vector3.UP * lerpf(0.10, 0.02, low) - me.basis.x * 0.12).normalized(), (Vector3.UP - me.basis.z * 0.1).normalized(), Vector3(-0.55, -0.80, -0.15).lerp(LOW_ELBOW, low), lerpf(0.42, 0.15, low)]


func under_knees() -> Array:
	var me := _me()
	var k := (lost.bone_pos("l_calf") + lost.bone_pos("r_calf")) * 0.5
	var th := (lost.bone_pos("l_thigh") + lost.bone_pos("r_thigh")) * 0.5
	var low := smoothstep(0.45, 1.0, float(on.legs))
	var at := k.lerp(th, 0.16) - Vector3.UP * lerpf(0.098, 0.085, low) - lost.global_basis.x.normalized() * lerpf(0.02, 0.16, low)
	return [_over(at), (me.basis.z + Vector3.UP * lerpf(0.16, 0.02, low) + me.basis.x * 0.10).normalized(), (Vector3.UP - me.basis.z * 0.1).normalized(), Vector3(0.55, -0.80, -0.15), lerpf(0.45, 0.15, low)]


func under_head() -> Array:
	var me := _me()
	var h := lost.bone_moved("head")
	var at := h * Vector3(0.055, 1.66, -0.115)
	return [_over(at), (me.basis.z * 0.9 - me.basis.x * 0.35).normalized(), (Vector3.UP * 0.9 + me.basis.z * 0.1).normalized(), LOW_ELBOW, 0.3]


func beside_head() -> Array:
	var me := _me()
	var h := lost.bone_moved("head")
	var at := h * Vector3(0.185, 1.62, -0.02)
	return [_over(at), (me.basis.z * 0.75 - me.basis.x * 0.6 + Vector3.DOWN * 0.1).normalized(), (me.basis.z * 0.6 + Vector3.DOWN * 0.35 + me.basis.x * 0.2).normalized(), Vector3(-0.7, -0.45, -0.2), 0.2]


func on_chest() -> Array:
	var h := lost.bone_moved("chest")
	var b := h.basis.orthonormalized()
	return [h * Vector3(0.03, 1.25, 0.235), (-b.x + b.y * 0.55).normalized(), -b.z, Vector3(0.75, -0.35, -0.3), 0.15]


## Down beside his own thigh (the clip's own arm points at something).
func at_side() -> Array:
	var me := _me()
	var h := r.bone_pos("r_thigh")
	var k := r.bone_pos("r_calf")
	var dn := (k - h).normalized()
	return [h + dn * 0.20 - me.basis.x * 0.125 + me.basis.z * 0.05, (dn + me.basis.z * 0.15 + Vector3.DOWN * 0.6).normalized(), me.basis.x, Vector3(-0.4, -0.2, -0.9), 0.35]


func on_knee() -> Array:
	var me := _me()
	var k := r.bone_pos("l_calf")
	var th := (r.bone_pos("l_calf") - r.bone_pos("l_thigh")).normalized()
	return [k - th * 0.05 + Vector3.UP * 0.085, (th - me.basis.x * 0.35).normalized(), (Vector3.DOWN - me.basis.z * 0.1).normalized(), Vector3(0.85, -0.2, -0.4), 0.3]
