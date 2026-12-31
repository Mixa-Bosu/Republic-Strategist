class_name VetLandingBoots
extends SkeletonModifier3D
## A droid's boots on the top floor of Prism Court (VetLandingView), as Boots
## does it for the clones: one that is on the ground stays where it is until
## its clip lifts it, a droid that turns on the spot takes steps for it, and on
## the stairs each boot comes down on a step of its own instead of going
## through the edge of one. It runs last, after his clip and his BodyLayer.
##
##   VetLandingBoots.on(rig, func(at: Vector3) -> float: height of the floor there)

const DOWN := 0.03               # metres off its lowest a heel or a toe still counts as on the ground
const UP := 0.055                # ... and once it's down, how high it goes to count as lifted
const CLEAR := 0.045             # how high it swings past the other one, at least
const FAR := 0.27                # as far as a boot may be left behind before it has to follow
const WRENCH := 0.7              # ... and as far round (radians)
const STEP_FAR := 0.08           # standing, it steps when a boot is further off than this
const STEP_ROUND := 0.4          # ... or this far round
const STEP_TIME := 0.3
const STEP_UP := 0.07
const TIP := 0.07                # metres from the joint of its toes to the end of them
const VB := "ValveBiped.Bip01_"

var rig: DroidRig
var floor_at: Callable
var _leg: Array = []
var _root := Vector3.INF
var _going := 0.0                # metres a second over the ground
var _goes := false
var _lowest := 0.0
var _on := 0.0                   # how much of all this shows (0: it falls, and has let go of everything)
var _sunk := 0.0
var _sunk_v := 0.0


class Leg:
	var thigh := -1
	var calf := -1
	var foot := -1
	var toe := -1
	var side := Vector3.RIGHT    # the way across the boot (the foot bone's own space)
	var rest_foot := 0.0
	var rest_toe := 0.0
	var rest_tip := 0.0
	var a := 0.0
	var b := 0.0
	var fresh := true
	var down := false
	var off := Vector3.ZERO      # how far it is from where the clip has it (world, level), how far round, and how fast that changes
	var turn := 0.0
	var off_v := Vector3.ZERO
	var turn_v := 0.0
	var at := Vector3.ZERO       # where it is
	var clip := Vector3.ZERO     # where the clip had it a frame ago, and its toe
	var clip_toe := Vector3.ZERO
	var clip_yaw := 0.0
	var step := -1.0             # how far through a step of its own (0 to 1), or -1
	var from := Vector3.ZERO
	var from_yaw := 0.0
	var from_h := 0.0
	var at_h := 0.0              # how high over its floor
	var arc := 0.0
	var lift := 0.0
	var floor_y := 0.0           # the floor under it, against the floor under the droid


static func on(of: DroidRig, floor_height: Callable) -> VetLandingBoots:
	if of._sk == null or of is DroidekaRig:
		return null
	var m := VetLandingBoots.new()
	m.rig = of
	m.floor_at = floor_height
	if not m._learn(of._sk):
		return null
	of._sk.add_child(m)
	return m


func _learn(sk: Skeleton3D) -> bool:
	var to_rig := rig.global_transform.affine_inverse() * sk.global_transform
	for s: String in ["L", "R"]:
		var l := Leg.new()
		l.thigh = sk.find_bone(VB + s + "_Thigh")
		l.calf = sk.find_bone(VB + s + "_Calf")
		l.foot = sk.find_bone(VB + s + "_Foot")
		l.toe = sk.find_bone(VB + s + "_Toe0")
		if -1 in [l.thigh, l.calf, l.foot, l.toe]:
			return false
		var flat := to_rig * sk.get_bone_global_rest(l.foot)
		var toe := to_rig * sk.get_bone_global_rest(l.toe).origin
		l.rest_foot = flat.origin.y
		l.rest_toe = toe.y
		l.rest_tip = toe.y + (toe - flat.origin).normalized().y * TIP
		var ahead := (toe - flat.origin) * Vector3(1, 0, 1)
		l.side = flat.basis.orthonormalized().inverse() * Vector3.UP.cross(ahead.normalized())
		var hip := sk.get_bone_global_rest(l.thigh).origin
		var knee := sk.get_bone_global_rest(l.calf).origin
		l.a = hip.distance_to(knee)
		l.b = knee.distance_to(sk.get_bone_global_rest(l.foot).origin)
		_leg.append(l)
	return true


func _process_modification_with_delta(dt: float) -> void:
	var sk := get_skeleton()
	if sk == null or dt <= 0.0 or not is_instance_valid(rig) or not rig.is_inside_tree() or not floor_at.is_valid():
		return
	var falls: bool = rig._dying or rig.body != null and rig.body.limp != null
	_on = move_toward(_on, 0.0 if falls else 1.0, dt * (12.0 if falls else 7.0))
	var here := rig.global_transform
	var root := here.origin
	var k := here.basis.get_scale().y
	var world := sk.global_transform
	var put := _root == Vector3.INF or root.distance_to(_root) > 0.6
	_going = 0.0 if put else lerpf(_going, Vector2(root.x - _root.x, root.z - _root.z).length() / dt, 1.0 - exp(-30.0 * dt))
	_goes = _going > (0.25 if _goes else 0.5)
	_root = root
	var stairs := absf(float(floor_at.call(root)) - root.y) > 0.001 or root.y < -0.001
	for i in 2:
		var l: Leg = _leg[i]
		var fx := world * sk.get_bone_global_pose(l.foot)
		var tx := world * sk.get_bone_global_pose(l.toe).origin
		var across := fx.basis.orthonormalized() * l.side
		var yaw := atan2(-across.z, across.x)
		var low := minf(fx.origin.y - root.y - l.rest_foot * k, tx.y - root.y - l.rest_toe * k)
		# (a clip made for lighter legs never comes down all the way: what its lowest is, he learns as he goes)
		if _goes:
			_lowest = minf(_lowest + 0.02 * dt, low)
		low -= clampf(_lowest, 0.0, 0.05 * k) if _goes else 0.0
		if put or l.fresh:
			l.fresh = false
			l.off = Vector3.ZERO
			l.turn = 0.0
			l.step = -1.0
			l.lift = 0.0
			l.down = low < DOWN * k
			l.clip = fx.origin
			l.clip_toe = tx
			l.clip_yaw = yaw
			l.at = fx.origin
		var off0 := l.off
		var turn0 := l.turn
		if l.step >= 0.0:
			_stepping(l, dt, fx.origin, yaw, low)
		elif l.down:
			# (it goes over its toe once the heel is up)
			var by_foot := (fx.origin - l.clip) * Vector3(1, 0, 1)
			var by_toe := (tx - l.clip_toe) * Vector3(1, 0, 1)
			var heel_up := fx.origin.y - root.y - l.rest_foot * k > UP * k
			l.off -= by_toe if heel_up or by_toe.length() < by_foot.length() and tx.y - root.y - l.rest_toe * k < UP * k else by_foot
			l.turn = clampf(l.turn - angle_difference(l.clip_yaw, yaw), -WRENCH, WRENCH)
			# (up on its toes, or down on a knee with them behind it: the end of them is the lowest)
			var tip := tx.y + (tx - fx.origin).normalized().y * TIP * k - root.y - l.rest_tip * k
			l.lift = lerpf(l.lift, maxf(0.0, -minf(low, tip)), 1.0 - exp(-24.0 * dt))
			var far := l.off.length() / k
			if _goes:
				l.down = low < UP * k
				if l.down and far > FAR:
					_lift_off(l, k)       # (left behind: his clip would drag it along)
			elif (far > STEP_FAR or absf(l.turn) > STEP_ROUND) and (_leg[1 - i] as Leg).step < 0.0:
				_lift_off(l, k)
		elif _goes:
			# In the air: back to the clip before it comes down.
			var e := exp(-20.0 * dt)
			var ov := l.off_v + l.off * 20.0
			l.off = (l.off + ov * dt) * e
			var tv := l.turn_v + l.turn * 20.0
			l.turn = (l.turn + tv * dt) * e
			# (down, and not still swinging ahead over the floor: there it is clear of it)
			var fast := ((fx.origin - l.clip) * Vector3(1, 0, 1)).length() / dt
			l.lift = lerpf(l.lift, clampf(CLEAR * k - low, 0.0, CLEAR * k * 1.5) * smoothstep(_going * 0.6, _going * 1.1, fast), 1.0 - exp(-30.0 * dt))
			l.down = low < DOWN * k and fast < maxf(1.2, _going * 0.4)
		elif low < DOWN * k:
			l.down = true           # (it stands where it came down; the step to where it belongs is the next one)
		else:
			_lift_off(l, k)
		l.off_v = (l.off - off0) / dt
		l.turn_v = (l.turn - turn0) / dt
		l.clip = fx.origin
		l.clip_toe = tx
		l.clip_yaw = yaw
		var at := fx.origin + l.off
		var goes := (at - l.at) * Vector3(1, 0, 1) / dt
		l.at = at
		l.at_h = low + l.lift
		# The step it is over, or will come down on: its toe's, if that is the higher one.
		var under := 0.0
		if stairs:
			var toe := (tx - fx.origin) * Vector3(1, 0, 1)
			under = maxf(float(floor_at.call(at)), float(floor_at.call(at + toe * 1.75))) - root.y
			if l.down:
				# (on the ground: the floor there doesn't move, only the droid goes up past it)
				l.floor_y = lerpf(l.floor_y, under, 1.0 - exp(-45.0 * dt))
			else:
				# (in the air: over the edges it is about to come to)
				for x: float in [0.03, 0.06]:
					under = maxf(under, float(floor_at.call(at + toe * 1.75 + (goes * x).limit_length(0.42))) - root.y)
				l.floor_y = lerpf(l.floor_y, maxf(under, l.floor_y - 3.0 * dt), 1.0 - exp(-32.0 * dt))
		else:
			l.floor_y = lerpf(l.floor_y, 0.0, 1.0 - exp(-26.0 * dt))
	_put(sk, world, dt)


func _lift_off(l: Leg, k: float) -> void:
	l.step = 0.0
	l.down = false
	l.from_h = maxf(0.0, l.at_h)
	l.from = l.clip + l.off
	l.from_yaw = l.clip_yaw + l.turn
	l.arc = STEP_UP * k * clampf(0.35 + l.off.length() / 0.3 + absf(l.turn) * 0.4, 0.0, 1.2) * clampf(1.0 - l.from_h / (0.14 * k), 0.0, 1.0)


func _stepping(l: Leg, dt: float, clip: Vector3, yaw: float, low: float) -> void:
	l.step = minf(1.0, l.step + dt / (STEP_TIME * (0.75 if _goes else 1.0)))
	var x := smoothstep(0.0, 1.0, l.step)
	l.off = (l.from - clip) * Vector3(1, 0, 1) * (1.0 - x)
	l.turn = clampf(angle_difference(yaw, l.from_yaw) * (1.0 - x), -WRENCH, WRENCH)
	# (from as high as it was, whatever the clip does with it meanwhile)
	l.lift = l.from_h * (1.0 - x) + l.arc * sin(PI * pow(l.step, 0.85)) - minf(low, low * (1.0 - x))
	if l.step >= 1.0:
		l.step = -1.0
		l.down = true


## The boots where they belong, and the knees and hips after them.
func _put(sk: Skeleton3D, world: Transform3D, dt: float) -> void:
	if _on < 0.002:
		return
	var inv := world.affine_inverse()
	var axis := (inv.basis * Vector3.UP).normalized()
	var size := inv.basis.get_scale().x
	var want := []
	var short := 0.0
	for l: Leg in _leg:
		var fx := sk.get_bone_global_pose(l.foot)
		var at := inv * (world * fx.origin + (l.off + Vector3.UP * (l.lift + l.floor_y)) * _on)
		var hip := sk.get_bone_global_pose(l.thigh).origin
		var reach := (l.a + l.b) * 0.99
		var level := (at - hip) - axis * (at - hip).dot(axis)
		var drop := (hip - at).dot(axis) - sqrt(maxf(0.0, reach * reach - level.length_squared()))
		if l.down or l.step >= 0.0:
			short = maxf(short, drop)
		want.append([at, Quaternion(axis, l.turn * _on) * fx.basis.get_rotation_quaternion()])
	var to := clampf(short, 0.0, 0.2 * size)
	var n := maxi(1, ceili(dt / 0.009))
	for i in n:
		var o := 30.0 if to > _sunk else 15.0
		_sunk_v += ((to - _sunk) * o * o - _sunk_v * 2.0 * o) * dt / n
		_sunk = maxf(0.0, _sunk + _sunk_v * dt / n)
	if _sunk > 0.001 * size:
		var hips := sk.get_bone_parent(int((_leg[0] as Leg).thigh))
		var pa := sk.get_bone_parent(hips)
		var px := sk.get_bone_global_pose(pa) if pa != -1 else Transform3D.IDENTITY
		sk.set_bone_pose_position(hips, px.affine_inverse() * (sk.get_bone_global_pose(hips).origin - axis * _sunk))
	for i in 2:
		_bend(sk, _leg[i], want[i][0], want[i][1], world)


## One leg to its place: the knee stays on the side it is on.
func _bend(sk: Skeleton3D, l: Leg, to: Vector3, lies: Quaternion, world: Transform3D) -> void:
	var hip := sk.get_bone_global_pose(l.thigh).origin
	var knee := sk.get_bone_global_pose(l.calf).origin
	var ankle := sk.get_bone_global_pose(l.foot).origin
	var a := hip.distance_to(knee)
	var b := knee.distance_to(ankle)
	var d := to - hip
	if a < 0.000001 or b < 0.000001 or d.length() < 0.000001:
		return
	var dist := clampf(d.length(), absf(a - b) * 1.02, (a + b) * 0.9985)
	var dir := d.normalized()
	var line := (ankle - hip).normalized()
	var bent := (knee - hip) - line * (knee - hip).dot(line)
	var ahead := (world.basis.inverse() * (rig.global_transform.basis * Vector3.BACK)).normalized()
	# (the knee goes round with the line from the hip to the boot: down on it, that turns a long way)
	var hint := BodyLayer._arc(line, dir) * bent * 8.0 + ahead * a * 0.25
	var pole := (hint - dir * hint.dot(dir)).normalized()
	var ca := clampf((a * a + dist * dist - b * b) / (2.0 * a * dist), -1.0, 1.0)
	var by := BodyLayer._arc(knee - hip, dir * (a * ca) + pole * (a * sqrt(1.0 - ca * ca)))
	BodyLayer._turn(sk, l.thigh, by)
	var k2 := sk.get_bone_global_pose(l.calf).origin
	# (and about itself, so that the knee bends the way it did)
	var axle := by * (knee - hip).cross(ankle - knee) / (a * b)
	var wants := (k2 - hip).cross(hip + dir * dist - k2) / (a * b)
	var bends := smoothstep(0.1, 0.35, minf(axle.length(), wants.length()))
	if bends > 0.0:
		var way := (k2 - hip).normalized()
		BodyLayer._turn(sk, l.thigh, Quaternion(way, axle.signed_angle_to(wants, way) * bends))
	BodyLayer._turn(sk, l.calf, BodyLayer._arc(sk.get_bone_global_pose(l.foot).origin - k2, hip + dir * dist - k2))
	BodyLayer._set_global(sk, l.foot, lies)
