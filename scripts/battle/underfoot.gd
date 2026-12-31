class_name Underfoot
extends RefCounted
## The ground under each of his feet. His clip has them both on one level
## floor, as high as the ground is under the middle of him: on the edge of a
## shell hole or a slope one would hang in the air and the other be buried.
## While he stands, each goes to where the ground is under it and lies along
## it, and his hips come down (or up) with the lower one. While he walks or
## runs his clip's own feet will do.
##
## His BodyLayer runs it, after his clip and his Boots, for clones and droids
## that a BattleView has on its field. The ground is only asked for again when
## a foot has moved.

const MOST_DOWN := 0.36          # metres a foot goes down from the height he stands at,
const MOST_UP := 0.30            # ... and up
const HIPS_UP := 0.2
const FLAT := 0.004              # less than this and he is left as he is
const MOVED := 0.02              # metres: then the ground there is asked for again
const QUICK := 13.0              # how fast it all goes there (a spring that never swings past)
const EDGE := 0.2                # heel and toe as far apart as this: it is a step, and all of the foot is up on it
const LEAN := 0.5                # as far as a foot tips (radians)
const SHIN := 0.7                # ... and the shin of the knee he is down on
const VB := "ValveBiped.Bip01_"
## The clips he stands in, besides those without a "/" in their name.
const STANDS := ["pistol", "mix", "gest", "act", "hurt", "fight"]

class One:
	var legs: Boots.One           # (which bones, and how long)
	var asked := Vector2.INF      # where the ground was asked for last,
	var from := 0.0               # ... with him standing this high,
	var heel := 0.0               # ... and what it said: over or under that (metres)
	var toe := 0.0
	var side := 0.0
	var knee_asked := Vector2.INF
	var knee := 0.0
	var kneels := false
	var rise := 0.0               # how far it is from where the clip has it, and how fast that changes
	var rise_v := 0.0
	var pitch := 0.0
	var roll := 0.0
	var shin := 0.0
	var toe_asked := Vector2.INF
	var toe_y := 0.0              # what is under the toe behind him
	var goes := false             # it is set this frame: to there, lying so (the skeleton's space)
	var to := Vector3.ZERO
	var lies := Quaternion.IDENTITY

var under: Callable              # (x, z, y): how high he'd stand there who stands at y now, NAN = nowhere near
var pad := Vector2.ZERO          # on a hard floor: from the joint of his knee down to what he kneels on, and as much for the toe behind it (0: they sink in)
var _leg: Array[One] = []
var _hips := -1
var _on := 0.0
var _sink := 0.0
var _sink_v := 0.0


## to_rig: from the skeleton's space to the rig's.
func _init(sk: Skeleton3D, to_rig: Transform3D, ground: Callable) -> void:
	under = ground
	for s in ["L", "R"]:
		var it := One.new()
		it.legs = Boots.leg(sk, to_rig, s)
		if it.legs == null:
			_leg.clear()
			return
		_leg.append(it)
	_hips = sk.get_bone_parent(_leg[0].legs.thigh)


static func stands_in(clip: String) -> bool:
	return not ("walk" in clip or "run" in clip or "sprint" in clip or "strafe" in clip) and (not "/" in clip or clip.get_slice("/", 0) in STANDS)


func step(sk: Skeleton3D, rig: Node3D, dt: float, stands: bool) -> void:
	if _leg.is_empty():
		return
	if dt <= 0.0:                      # (a second time in one frame: the same)
		if _on > 0.0 or _sink != 0.0:
			_put(sk, sk.global_transform, rig.global_transform)
			for it in _leg:
				_shin(sk, it, sk.global_transform, rig.global_position.y, rig.global_transform.basis.get_scale().y, 0.0)
		return
	_on = move_toward(_on, 1.0 if stands else 0.0, dt * 5.0)
	if _on <= 0.0 and absf(_sink) < FLAT and absf(_leg[0].rise) < FLAT and absf(_leg[1].rise) < FLAT and absf(_leg[0].shin) + absf(_leg[1].shin) < 0.01:
		_sink = 0.0
		return
	var here := rig.global_transform
	var y := here.origin.y
	var k := here.basis.get_scale().y
	var world := sk.global_transform
	var low := INF
	var knee := -INF
	for it in _leg:
		var ankle := world * sk.get_bone_global_pose(it.legs.foot).origin
		var toe := world * sk.get_bone_global_pose(it.legs.toe).origin
		var want := 0.0
		var pitch := 0.0
		var roll := 0.0
		if stands:
			var on := Vector2(ankle.x, ankle.z)
			if on.distance_to(it.asked) > MOVED or absf(y - it.from) > 0.01:
				_ask(it, on, Vector2(toe.x, toe.z), y)
			# (on the ball of it, his heel up: only what is under that counts)
			var up := ankle.y - y - it.legs.rest_foot * k
			var flat := 1.0 - smoothstep(0.04, 0.12, up)
			var long := maxf(0.1, Vector2(toe.x - ankle.x, toe.z - ankle.z).length())
			pitch = clampf(atan2(it.toe - it.heel, long), -LEAN, LEAN) * flat
			roll = clampf(it.side, -LEAN * 0.6, LEAN * 0.6) * flat
			want = lerpf(it.toe, (it.toe + it.heel) * 0.5 - tan(pitch) * long * 0.5, flat)
			# Down on that knee, it is the knee that has to lie right, and all of him with it.
			var at := world * sk.get_bone_global_pose(it.legs.calf).origin
			it.kneels = at.y - y < 0.2 * k
			if it.kneels:
				var kn := Vector2(at.x, at.z)
				if kn.distance_to(it.knee_asked) > MOVED:
					it.knee_asked = kn
					it.knee = _near(under.call(kn.x, kn.y, y), y)
				want = it.knee + maxf(0.0, pad.x * k - (at.y - y))
				knee = maxf(knee, want)
			low = minf(low, want)
		else:
			it.kneels = false
		var n := maxi(1, ceili(dt / 0.012))
		for i in n:
			it.rise_v += ((want * _on - it.rise) * QUICK * QUICK - it.rise_v * 2.0 * QUICK) * dt / n
			it.rise += it.rise_v * dt / n
		var f := 1.0 - exp(-QUICK * dt)
		it.pitch += (pitch * _on - it.pitch) * f
		it.roll += (roll * _on - it.roll) * f
	var to := 0.0 if low == INF else (knee if knee > -INF else minf(low, HIPS_UP))
	var m := maxi(1, ceili(dt / 0.012))
	for i in m:
		_sink_v += ((to * _on - _sink) * QUICK * QUICK - _sink_v * 2.0 * QUICK) * dt / m
		_sink += _sink_v * dt / m
	_put(sk, world, here)
	for it in _leg:
		_shin(sk, it, world, y, k, dt)


## Down on one knee, the toe of that foot has to touch the ground behind him:
## the shin tips about the knee for it.
func _shin(sk: Skeleton3D, it: One, world: Transform3D, y: float, k: float, dt: float) -> void:
	if not it.kneels and absf(it.shin) < 0.01:
		it.shin = 0.0
		return
	var knee := world * sk.get_bone_global_pose(it.legs.calf).origin
	var back := world * sk.get_bone_global_pose(it.legs.toe).origin - knee
	var want := 0.0
	if it.kneels and _on > 0.0:
		# (where it comes down with the shin as it was a frame ago)
		var on := Vector2(knee.x, knee.z) + Vector2(back.x, back.z).normalized() * back.length() * cos(asin(clampf(back.y / maxf(0.01, back.length()), -1.0, 1.0)) - it.shin)
		if on.distance_to(it.toe_asked) > MOVED:
			it.toe_asked = on
			it.toe_y = _near(under.call(on.x, on.y, y), y)
		var long := maxf(0.01, back.length())
		var drop := y + it.toe_y + maxf(it.legs.rest_toe, pad.y) * k - knee.y
		want = clampf(asin(clampf(back.y / long, -1.0, 1.0)) - asin(clampf(drop / long, -1.0, 1.0)), -SHIN, SHIN) * _on
	it.shin += (want - it.shin) * (1.0 - exp(-QUICK * dt))
	if absf(it.shin) < 0.01:
		return
	var level := Vector3(back.x, 0.0, back.z).normalized()
	BodyLayer._turn(sk, it.legs.calf, Quaternion((world.basis.inverse() * level.cross(Vector3.DOWN)).normalized(), it.shin))


## What is under heel, toe and the outer edge of a foot, against y.
func _ask(it: One, heel: Vector2, toe: Vector2, y: float) -> void:
	it.asked = heel
	it.from = y
	var way := (toe - heel).normalized()
	var tip := toe + way * 0.05
	it.heel = _near(under.call(heel.x, heel.y, y), y)
	it.toe = _near(under.call(tip.x, tip.y, y), y)
	if absf(it.toe - it.heel) > EDGE:
		it.toe = maxf(it.toe, it.heel)
		it.heel = it.toe
		it.side = 0.0
		return
	# (its right, as he looks along it)
	var by := (heel + tip) * 0.5 + Vector2(-way.y, way.x) * 0.08
	it.side = atan2(_near(under.call(by.x, by.y, y), y) - (it.heel + it.toe) * 0.5, 0.08)


func _near(high: float, y: float) -> float:
	return 0.0 if is_nan(high) else clampf(high - y, -MOST_DOWN, MOST_UP)


func _put(sk: Skeleton3D, world: Transform3D, here: Transform3D) -> void:
	var inv := world.affine_inverse()
	var up := inv.basis * Vector3.UP
	var axis := up.normalized()
	var moved := absf(_sink) > FLAT
	for it in _leg:
		# (where each belongs, before his hips take it along)
		var tips := absf(it.pitch) > 0.01 or absf(it.roll) > 0.01
		it.goes = tips or absf(it.rise - _sink) > FLAT
		if not it.goes:
			continue
		var fx := sk.get_bone_global_pose(it.legs.foot)
		it.to = fx.origin + up * it.rise
		it.lies = fx.basis.get_rotation_quaternion()
		if tips:
			var ahead := sk.get_bone_global_pose(it.legs.toe).origin - fx.origin
			ahead = (ahead - axis * ahead.dot(axis)).normalized()
			var across := axis.cross(ahead)
			it.lies = Quaternion(across, -it.pitch) * Quaternion(ahead, -it.roll) * it.lies
	if moved:
		var pa := sk.get_bone_parent(_hips)
		var px := sk.get_bone_global_pose(pa) if pa != -1 else Transform3D.IDENTITY
		sk.set_bone_pose_position(_hips, px.affine_inverse() * (sk.get_bone_global_pose(_hips).origin + up * _sink))
	for it in _leg:
		if it.goes:
			Boots.set_foot(sk, it.legs, it.to, it.lies, world, here)
