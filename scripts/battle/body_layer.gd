class_name BodyLayer
extends SkeletonModifier3D
## What a fighter's body does on top of the clip he is playing (v0.61): his
## back, shoulders and head turn to what he aims at or watches, the shot
## kicks through him, a hit rocks him, and both hands stay on his weapon.
## It runs after the AnimationPlayer every frame and the skeleton forgets it
## afterwards, so nothing here can pile up. Works on anything with
## ValveBiped bones: the clones and both kinds of droid.

const VB := "ValveBiped.Bip01_"
## The bones that turn him, and how much of the turn each one takes.
const BACK := [["Spine", 0.2], ["Spine1", 0.3], ["Spine2", 0.5]]
const AIM_YAW := 80.0            # how far he twists before his feet have to turn (degrees)
const AIM_PITCH := 42.0
const LOOK_YAW := 78.0
const LOOK_PITCH := 28.0

var rig: Node3D                  ## the TrooperRig or DroidRig it belongs to

## What he aims at (world space); null = nothing.
var aim_at = null
var aim_rate := 6.0              ## how fast the weapon comes up (1 / seconds, roughly)
## What he keeps an eye on when he isn't aiming (world space); null = nothing.
var look_at = null

## Hands with something to do: "l" or "r" -> [a point in world space, how
## far it is there (0 to 1), how much it fidgets]. The rig's free hand types,
## bandages, reaches out.
var hands := {}

var aim_w := 0.0                 ## 0 to 1: how far his weapon is up
var keep_pose := false           ## remember where every bone ended up (a droid that may be shot to pieces)
var _last: Array[Transform3D] = []
var _look_w := 0.0
var _aim_dir := Vector3.FORWARD  # the way the barrel points now, in the rig's space (it swings, it doesn't snap)
var _look_dir := Vector3.BACK
var _kick := 0.0                 # the shot: back and up, a spring
var _kick_v := 0.0
var _time := 0.0
var _rock := Vector2.ZERO        # a hit: x = tipped back, y = tipped to his left (radians), a spring
var _rock_v := Vector2.ZERO
var _back: Array = []            # [[bone, share], ...]
var _head := -1
var _neck := -1
var _chest := -1


func setup(of: Node3D) -> void:
	rig = of
	var sk := get_parent() as Skeleton3D
	for e in BACK:
		var i := sk.find_bone(VB + String(e[0]))
		if i != -1:
			_back.append([i, float(e[1])])
			_chest = i
	_head = sk.find_bone(VB + "Head1")
	_neck = sk.find_bone(VB + "Neck1")


## The weapon goes off. `power`: 1 is a rifle shot.
func kick(power := 1.0) -> void:
	_kick_v += 9.0 * power


## Something hits him: `push` is the way it was going (world space),
## `power` 1 is one blaster bolt.
func rock(push: Vector3, power := 1.0) -> void:
	if rig == null:
		return
	var d := rig.global_transform.basis.orthonormalized().inverse() * push
	_rock_v += Vector2(-d.z, d.x).normalized() * 3.4 * power


## How far the weapon is thrown up and back right now (0 to about 1).
func kicked() -> float:
	return clampf(_kick, -0.2, 1.4)


## Which way his chest faces against the way the clip's rest does, about the
## upright (radians, in the rig's space): half a turn with his back to a wall.
func chest_yaw() -> float:
	var sk := get_skeleton()
	if _chest == -1 or sk == null:
		return 0.0
	var turn := (sk.get_bone_global_pose(_chest).basis.orthonormalized() * sk.get_bone_global_rest(_chest).basis.orthonormalized().inverse())
	var to_rig := (rig.global_transform.affine_inverse() * sk.global_transform).basis.orthonormalized()
	var f := to_rig * (turn * (to_rig.inverse() * Vector3(0, 0, 1)))
	return atan2(f.x, f.z)


func _process_modification_with_delta(delta: float) -> void:
	var sk := get_skeleton()
	if sk == null or rig == null or not is_instance_valid(rig):
		return
	var dt := minf(delta, 0.05)
	# The springs: stiff enough to be over in about a third of a second.
	_kick_v += (-260.0 * _kick - 22.0 * _kick_v) * dt
	_kick += _kick_v * dt
	_rock_v += (-150.0 * _rock - 13.0 * _rock_v) * dt
	_rock += _rock_v * dt
	aim_w = move_toward(aim_w, 1.0 if aim_at != null else 0.0, dt * aim_rate * (1.0 if aim_at != null else 0.7))
	_look_w = move_toward(_look_w, 1.0 if look_at != null and aim_at == null else 0.0, dt * 2.6)
	var to_rig := (rig.global_transform.affine_inverse() * sk.global_transform)
	var to_sk := to_rig.basis.orthonormalized().inverse()
	var w := TrooperRig.ease(aim_w)

	if w > 0.001 and rig.has_method("barrel"):
		var hold: Array = rig.barrel(to_rig)          # [where the grip is, which way the clip points it]
		if aim_at != null:
			var want: Vector3 = (rig.global_transform.affine_inverse() * (aim_at as Vector3)) - (hold[0] as Vector3)
			want = _within(want.normalized(), 0.0, AIM_YAW, AIM_PITCH)
			_aim_dir = _swing(_aim_dir, want, 1.0 - exp(-14.0 * dt)) if aim_w > 0.35 else want
		var was: Vector3 = hold[1]
		var yaw := angle_difference(atan2(was.x, was.z), atan2(_aim_dir.x, _aim_dir.z)) * w
		var pitch := (asin(clampf(_aim_dir.y, -1.0, 1.0)) - asin(clampf(was.y, -1.0, 1.0))) * w
		_twist(sk, to_sk, yaw, pitch)

	# The shot goes through his shoulders, the hit through all of him.
	var k := kicked()
	if absf(k) > 0.004 or _rock.length() > 0.002:
		var side := to_sk * Vector3(1, 0, 0)
		var fore := to_sk * Vector3(0, 0, 1)
		var q := Quaternion(side.normalized(), -deg_to_rad(4.5) * k - _rock.x) * Quaternion(fore.normalized(), -_rock.y)
		for e in _back:
			_turn(sk, e[0], Quaternion.IDENTITY.slerp(q, float(e[1])))

	if _head != -1 and _look_w > 0.001 and w < 0.99:
		if look_at != null:
			var eye := to_rig * sk.get_bone_global_pose(_head).origin
			var want := ((rig.global_transform.affine_inverse() * (look_at as Vector3)) - eye).normalized()
			_look_dir = _swing(_look_dir, want, 1.0 - exp(-7.0 * dt))
		var lw := TrooperRig.ease(_look_w) * (1.0 - w)
		var turn := (sk.get_bone_global_pose(_head).basis.orthonormalized() * sk.get_bone_global_rest(_head).basis.orthonormalized().inverse())
		var f := (to_rig.basis.orthonormalized() * (turn * (to_sk * Vector3(0, 0, 1)))).normalized()
		var body := chest_yaw()
		var goal := _within(_look_dir, body, LOOK_YAW, LOOK_PITCH)
		var y := angle_difference(atan2(f.x, f.z), atan2(goal.x, goal.z)) * lw
		var p := (asin(clampf(goal.y, -1.0, 1.0)) - asin(clampf(f.y, -1.0, 1.0))) * lw
		var axis := to_sk * Vector3(cos(atan2(goal.x, goal.z)), 0.0, -sin(atan2(goal.x, goal.z)))
		var q := Quaternion(axis.normalized(), -p) * Quaternion((to_sk * Vector3.UP).normalized(), y)
		if _neck != -1:
			_turn(sk, _neck, Quaternion.IDENTITY.slerp(q, 0.4))
			_turn(sk, _head, Quaternion.IDENTITY.slerp(q, 0.6))
		else:
			_turn(sk, _head, q)

	if rig.has_method("hold_weapon"):
		rig.hold_weapon(self, w, _aim_dir)
	for s in hands:
		var h: Array = hands[s]
		var up := sk.find_bone(VB + String(s).to_upper() + "_UpperArm")
		var fo := sk.find_bone(VB + String(s).to_upper() + "_Forearm")
		var ha := sk.find_bone(VB + String(s).to_upper() + "_Hand")
		if up == -1 or fo == -1 or ha == -1 or float(h[1]) < 0.001:
			continue
		_time += dt
		var p: Vector3 = h[0]
		if float(h[2]) > 0.0:
			p += Vector3(sin(_time * 11.0), sin(_time * 17.0 + 1.0) * 0.7, sin(_time * 13.0 + 2.0)) * 0.03 * float(h[2])
		var from := sk.get_bone_global_pose(ha).origin
		var to := (sk.global_transform.affine_inverse() * p)
		arm_to(sk, up, fo, ha, from.lerp(to, TrooperRig.ease(float(h[1]))), false)
	if keep_pose:
		_last.resize(sk.get_bone_count())
		for i in sk.get_bone_count():
			_last[i] = sk.get_bone_global_pose(i)


## A bone's place in the skeleton as he was last seen (this layer's turns
## included, which the skeleton itself has forgotten by now).
func last_pose(bone: int) -> Transform3D:
	if bone >= 0 and bone < _last.size():
		return _last[bone]
	var sk := get_parent() as Skeleton3D
	return sk.get_bone_global_pose(bone) if bone >= 0 else Transform3D.IDENTITY


## Keep a direction (the rig's space) within reach of the way he faces.
static func _within(d: Vector3, facing: float, yaw_max: float, pitch_max: float) -> Vector3:
	var y := clampf(angle_difference(facing, atan2(d.x, d.z)), -deg_to_rad(yaw_max), deg_to_rad(yaw_max)) + facing
	var p := clampf(asin(clampf(d.y, -1.0, 1.0)), -deg_to_rad(pitch_max), deg_to_rad(pitch_max))
	return Vector3(sin(y) * cos(p), sin(p), cos(y) * cos(p))


static func _swing(a: Vector3, b: Vector3, by: float) -> Vector3:
	if a.length() < 0.01 or a.dot(b) < -0.98:
		return b
	return a.slerp(b, by).normalized()


func _twist(sk: Skeleton3D, to_sk: Basis, yaw: float, pitch: float) -> void:
	var up := (to_sk * Vector3.UP).normalized()
	var heading := atan2(_aim_dir.x, _aim_dir.z)
	var side := (to_sk * Vector3(cos(heading), 0.0, -sin(heading))).normalized()
	var q := Quaternion(side, -pitch) * Quaternion(up, yaw)
	for e in _back:
		_turn(sk, e[0], Quaternion.IDENTITY.slerp(q, float(e[1])))


## Turn a bone (and all that hangs from it) by a turn given in the skeleton's space.
static func _turn(sk: Skeleton3D, i: int, q: Quaternion) -> void:
	var g := q * sk.get_bone_global_pose(i).basis.get_rotation_quaternion()
	_set_global(sk, i, g)


static func _set_global(sk: Skeleton3D, i: int, g: Quaternion) -> void:
	var up := sk.get_bone_parent(i)
	var pq := sk.get_bone_global_pose(up).basis.get_rotation_quaternion() if up != -1 else Quaternion.IDENTITY
	sk.set_bone_pose_rotation(i, (pq.inverse() * g).normalized())


## Bring a hand to a place (the skeleton's space) by bending his elbow; the
## elbow stays on the side it is on and the hand keeps the way it lies.
static func arm_to(sk: Skeleton3D, upper: int, fore: int, hand: int, to: Vector3, keep_hand := true) -> void:
	var a := sk.get_bone_global_pose(upper).origin
	var b := sk.get_bone_global_pose(fore).origin
	var c := sk.get_bone_global_pose(hand).origin
	var hq := sk.get_bone_global_pose(hand).basis.get_rotation_quaternion()
	var ab := a.distance_to(b)
	var bc := b.distance_to(c)
	var d := to - a
	if ab < 0.000001 or bc < 0.000001 or d.length() < 0.000001:
		return
	var dist := clampf(d.length(), absf(ab - bc) * 1.02, (ab + bc) * 0.998)
	var dir := d.normalized()
	var pole := (b - a) - dir * (b - a).dot(dir)
	if pole.length() < ab * 0.02:
		pole = (c - a).cross(dir)
		if pole.length() < 0.000001:
			return
	pole = pole.normalized()
	var ca := clampf((ab * ab + dist * dist - bc * bc) / (2.0 * ab * dist), -1.0, 1.0)
	var elbow := a + dir * (ab * ca) + pole * (ab * sqrt(1.0 - ca * ca))
	_turn(sk, upper, _arc(b - a, elbow - a))
	var b2 := sk.get_bone_global_pose(fore).origin
	var c2 := sk.get_bone_global_pose(hand).origin
	_turn(sk, fore, _arc(c2 - b2, a + dir * dist - b2))
	if keep_hand:
		_set_global(sk, hand, hq)


static func _arc(a: Vector3, b: Vector3) -> Quaternion:
	var x := a.normalized()
	var y := b.normalized()
	if x.length() < 0.5 or y.length() < 0.5 or x.cross(y).length() < 0.000001:
		return Quaternion.IDENTITY
	return Quaternion(x, y)
