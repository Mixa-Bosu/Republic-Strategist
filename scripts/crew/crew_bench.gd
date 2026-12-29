class_name CrewBench
extends RefCounted
## In to a mess table and out again. A bench stands so near the table that
## there's no room to stand between the two: whoever steps over it with his face
## to the table has his shins in the bench and his thighs in the table top. So he
## does what people do there: he stands side-on behind the bench, gets one leg
## over it, sits down astride, turns to the table and brings the other leg over
## after him. Out it goes the other way round.
##
## The whole of it is laid down here from moment to moment, his hips and both
## his boots, in the seat's own frame: x along the bench the way he faces as he
## stands beside it, y up from the deck, z to the table. Whoever moves him
## (CrewWalk, the ship in a story scene) calls `tick` and puts him where `root`
## says; CrewBody calls `pose` in place of what it does with his legs itself.

const IN := 3.4               # seconds
const OUT := 3.2
const SEAT := 0.02            # how high his rig is once he sits (MessHall.SEAT)

# Moments (0: he stands beside it, 1: he sits at the table), then x y z.
const HIPS := [[0.0, 0.22, 0.895, -0.40], [0.10, 0.22, 0.885, -0.435], [0.23, 0.23, 0.87, -0.34], [0.38, 0.21, 0.80, -0.11],
	[0.47, 0.14, 0.70, -0.01], [0.58, 0.0, 0.56, 0.02], [0.70, 0.0, 0.555, 0.03], [0.86, 0.0, 0.525, 0.07], [1.0, 0.0, 0.491, 0.094]]
const NEAR := [[0.0, 0.25, 0.115, -0.30], [0.08, 0.25, 0.115, -0.30], [0.15, 0.30, 0.42, -0.31], [0.215, 0.34, 0.635, -0.18], [0.28, 0.34, 0.645, 0.08],
	[0.345, 0.31, 0.50, 0.30], [0.42, 0.28, 0.115, 0.33], [0.62, 0.28, 0.115, 0.33], [0.69, 0.12, 0.165, 0.37], [0.77, -1.0, 0.0, 0.0]]
const FAR := [[0.0, 0.25, 0.115, -0.49], [0.27, 0.25, 0.115, -0.49], [0.40, 0.275, 0.195, -0.48], [0.455, 0.285, 0.19, -0.41], [0.505, 0.28, 0.115, -0.32], [0.59, 0.28, 0.115, -0.32],
	[0.645, 0.37, 0.28, -0.46], [0.70, 0.52, 0.49, -0.27], [0.755, 0.50, 0.565, -0.02], [0.80, 0.46, 0.55, 0.13], [0.85, 0.39, 0.45, 0.27], [0.92, 0.21, 0.17, 0.34], [0.985, -1.0, 0.0, 0.0]]
# Which way he faces, and his boots: 1 along the bench, 0 to the table.
const TURNS := [[0.0, 1.0], [0.60, 1.0], [0.78, 0.56], [0.955, 0.0], [1.0, 0.0]]
const NEAR_TURNS := [[0.0, 1.0], [0.62, 1.0], [0.77, 0.0], [1.0, 0.0]]
const FAR_TURNS := [[0.0, 1.0], [0.66, 1.0], [0.80, 0.8], [0.88, 0.32], [0.95, 0.0], [1.0, 0.0]]
const HEEL := [[0.0, 0.0], [0.27, 0.0], [0.40, 0.44], [0.455, 0.34], [0.505, 0.0], [1.0, 0.0]]     # the far one up on its toes as he sits down over the other (radians)
# And which way his knees bend: ahead, out to the sides of the bench, up as the near leg goes over. (The far
# one goes round outside: straight up, it stands before his chest and in his tray.)
const NEAR_KNEE := [[0.0, 1.0, 0.6, 0.0], [0.18, 1.0, 0.6, 0.0], [0.30, 0.7, 0.45, 0.55], [0.42, 0.72, 0.45, 0.5], [0.60, 0.7, 0.45, 0.5], [0.76, 0.3, 0.6, 0.8], [0.93, 0.0, 0.6, 0.8], [1.0, 0.0, 0.6, 0.8]]
const FAR_KNEE := [[0.0, 1.0, 0.6, 0.0], [0.40, 1.0, 0.6, 0.0], [0.49, 0.75, 0.45, -0.5], [0.58, 0.75, 0.45, -0.45], [0.64, 0.35, 0.87, -0.22], [0.70, 0.05, 0.78, -0.58], [0.755, 0.1, 0.74, -0.66], [0.80, 0.3, 0.72, -0.60],
	[0.845, 0.55, 0.72, -0.40], [0.885, 0.85, 0.45, 0.25], [0.93, 0.4, 0.5, 0.6], [0.975, 0.0, 0.6, 0.8], [1.0, 0.0, 0.6, 0.8]]
# At the card table you look at it from the front, so there it stays behind his arm, no higher than the table top.
const LOW_FAR := [[0.0, 0.25, 0.115, -0.49], [0.27, 0.25, 0.115, -0.49], [0.40, 0.275, 0.195, -0.48], [0.455, 0.285, 0.19, -0.41], [0.505, 0.28, 0.115, -0.32], [0.59, 0.28, 0.115, -0.32],
	[0.645, 0.37, 0.28, -0.46], [0.70, 0.49, 0.495, -0.27], [0.755, 0.46, 0.57, -0.01], [0.80, 0.43, 0.55, 0.14], [0.85, 0.37, 0.45, 0.27], [0.92, 0.21, 0.17, 0.34], [0.985, -1.0, 0.0, 0.0]]
const LOW_KNEE := [[0.0, 1.0, 0.6, 0.0], [0.40, 1.0, 0.6, 0.0], [0.49, 0.75, 0.45, -0.5], [0.58, 0.75, 0.45, -0.45], [0.64, 0.30, 0.45, -0.80], [0.70, -0.20, 0.14, -0.96], [0.755, 0.05, 0.02, -1.0], [0.80, 0.30, 0.08, -0.94],
	[0.845, 0.62, 0.30, -0.70], [0.885, 0.85, 0.40, 0.15], [0.93, 0.4, 0.5, 0.6], [0.975, 0.0, 0.6, 0.8], [1.0, 0.0, 0.6, 0.8]]
const LOW_TURNS := [[0.0, 1.0], [0.58, 1.0], [0.76, 0.5], [0.95, 0.0], [1.0, 0.0]]
const SITS := 0.40            # from here on it's his sitting clip he moves in
const TAKES := 0.5            # seconds that takes over
const BOWS := [[0.0, 0.0], [0.20, 4.0], [0.40, 17.0], [0.52, 15.0], [0.62, 2.0], [0.78, -7.0], [0.90, 2.0], [1.0, 0.0]]      # degrees forward
const LEANS := [[0.0, 0.0], [0.08, 3.0], [0.22, 8.0], [0.34, 2.0], [0.42, 0.0], [0.63, 0.0], [0.77, -9.0], [0.89, -2.0], [1.0, 0.0]]   # and over to the side that's away from the table as he stands
const LOWERS := [[0.0, 0.0], [0.40, 0.0], [0.58, 0.55], [0.64, 0.5], [0.78, 0.25], [0.88, 0.5], [0.98, 1.0], [1.0, 1.0]]      # how low he has his tray: clear of his knee

var body: CrewBody
var seat := Transform3D.IDENTITY      # on the deck under it, z to the table (world)
var way := 1.0                        # to which side of it he faces as he stands there: 1 his left at the table
var out := false
var leg_low := false
var u := 0.0
var sitting := false                  # his clip's the sitting one now
var _rig_from := Transform3D.IDENTITY # where his rig was as it began
var _boots := []                      # and his boots: [where, which way] for the near one and the far one
var _ends := []                       # where his clip has them once he sits
var _hips_from := Vector3.ZERO
var _started := false
var _v := Vector3.ZERO                # how fast he moved and turned as it began
var _spin := 0.0


## to: the seat, z to the table. side: 1 or -1, `way`. v, spin: how fast he
## still moves and turns.
## leg_down: his far one stays low (LOW_FAR).
static func on(b: CrewBody, to: Transform3D, side: float, gets_up := false, v := Vector3.ZERO, spin := 0.0, leg_down := false) -> CrewBench:
	var it := CrewBench.new()
	it.body = b
	it.seat = _deck(to)
	it.way = side
	it.out = gets_up
	it.u = 1.0 if gets_up else 0.0
	it.sitting = gets_up
	it._rig_from = b.rig.global_transform
	it._v = v
	it._spin = spin
	it.leg_low = leg_down
	b.legs = it
	return it


static func _deck(to: Transform3D) -> Transform3D:
	var z := Vector3(to.basis.z.x, 0, to.basis.z.z).normalized()
	return Transform3D(Basis(Vector3.UP.cross(z), Vector3.UP, z), to.origin - Vector3(0, SEAT, 0))


## Where he stands before he gets over it, and after.
static func beside(to: Transform3D, side: float) -> Transform3D:
	var s := _deck(to)
	return s * Transform3D(Basis(Vector3.UP, side * PI / 2.0), Vector3((float(HIPS[0][1]) - 0.063) * side, 0, HIPS[0][3]))


## A bit of it. True when he's done.
func tick(delta: float) -> bool:
	u = clampf(u + (-delta / OUT if out else delta / IN), 0.0, 1.0)
	sitting = u > SITS + (0.06 if out else 0.0)
	return u <= 0.0 if out else u >= 1.0


## Where his rig is (world).
func root() -> Transform3D:
	var hips := CrewKeys.at(HIPS, u)
	var sat := smoothstep(SITS, 0.58, u)
	var turned := Basis(Vector3.UP, way * PI / 2.0 * CrewKeys.one(LOW_TURNS if leg_low else TURNS, u))
	var x := seat * Transform3D(turned, Vector3(hips.x * way, SEAT * sat, hips.z) - turned.z * lerpf(0.063, 0.094, sat))
	# (from where he really was)
	var k := 1.0 - TrooperRig.ease((1.0 - u if out else u) / 0.22)
	if k > 0.0:
		var was := Transform3D(seat.basis * Basis(Vector3.UP, way * PI / 2.0 * (0.0 if out else 1.0)), Vector3.ZERO)
		var by := angle_difference(CrewBody._yaw(was.basis), CrewBody._yaw(_rig_from.basis))
		x.basis = Basis(Vector3.UP, by * k) * x.basis
		x.origin += (_rig_from.origin - _start()) * k
	if _v != Vector3.ZERO or _spin != 0.0:
		# (and he doesn't stop dead)
		var secs := (1.0 - u) * OUT if out else u * IN
		var on := secs * exp(-6.0 * secs)
		x.basis = Basis(Vector3.UP, _spin * on) * x.basis
		x.origin += _v * on
	return x


## Where his rig would have been.
func _start() -> Vector3:
	return seat * Vector3(0, SEAT, 0) if out else beside(seat.translated(Vector3(0, SEAT, 0)), way).origin


func bow() -> float:
	return CrewKeys.one(BOWS, u)


## How low he holds what he has in his hands: 0 standing, 1 at the table.
func low() -> float:
	return CrewKeys.one(LOWERS, u)


# ---------------------------------------------------------------- his hips and his legs

func pose(sk: Skeleton3D, b: CrewBody, _delta: float) -> void:
	var w := sk.global_transform
	var world := w.basis.get_rotation_quaternion()
	var me := b.rig.global_transform
	var near := 1 if way > 0.0 else 0            # (his right one is the one by the table if he faces to his left)
	var feet := [b._feet[near], b._feet[1 - near]]
	if _ends.is_empty():
		_learn(b, sk, feet)
	# His hips.
	var weight := TrooperRig.ease(u / 0.1) * (1.0 - TrooperRig.ease((u - 0.9) / 0.1))
	var lean := deg_to_rad(CrewKeys.one(LEANS, u)) * way
	CrewBody._twist(sk, world, b._pelvis, Quaternion(me.basis.z.normalized(), -lean))
	var has := w * sk.get_bone_global_pose(b._pelvis).origin
	var hips := CrewKeys.at(HIPS, u)
	var to := seat * Vector3(hips.x * way, hips.y, hips.z)
	var by := (to - has) * weight
	if not _started:
		_hips_from = b._hip
	by += _hips_from * (1.0 - TrooperRig.ease((1.0 - u if out else u) / 0.1))
	var up := sk.get_bone_parent(b._pelvis)
	var pb := (w * sk.get_bone_global_pose(up)).basis if up >= 0 else w.basis
	sk.set_bone_pose_position(b._pelvis, sk.get_bone_pose_position(b._pelvis) + pb.inverse() * by)
	b._hip = by
	b._hip_v = Vector3.ZERO
	# His boots.
	var clips := []
	for f: CrewBody.Foot in feet:
		clips.append(w * sk.get_bone_global_pose(f.foot))
	if not _started:
		_started = true
		for i in 2:
			var f: CrewBody.Foot = feet[i]
			var foot: Transform3D = clips[i]
			var yaw := CrewBody._yaw(foot.basis * Basis(b._rest_yaw(sk, f))) + f.turn
			var at := foot.origin - by + CrewBody._flat(f.off)
			if f.at != Vector3.ZERO and f.at.distance_to(at) < 0.5:
				at = f.at
			_boots.append([at - seat * _boot(i, u), angle_difference(_boot_yaw(i, u), yaw)])
	for i in 2:
		var f: CrewBody.Foot = feet[i]
		var foot: Transform3D = clips[i]
		# (from where they were, till each is on its way)
		var still := _still(i)
		var at: Vector3 = seat * _boot(i, u) + (_boots[i][0] as Vector3) * still
		var yaw := _boot_yaw(i, u) + float(_boots[i][1]) * still
		var tip := 0.16 * smoothstep(0.17, 0.45, at.y - seat.origin.y) + (CrewKeys.one(HEEL, u) if i == 1 else 0.0)
		var q := Quaternion(Vector3.UP, yaw) * Quaternion(Vector3.RIGHT, tip) * b._rest_yaw(sk, f).inverse()
		# (sat down, they're his clip's)
		var home := TrooperRig.ease((u - 0.93) / 0.07)
		at = at.lerp(foot.origin - by, home)
		q = q.slerp(foot.basis.get_rotation_quaternion(), home)
		var knee := CrewKeys.at(NEAR_KNEE if i == 0 else (LOW_KNEE if leg_low else FAR_KNEE), u)
		var pole := (seat.basis * Vector3(knee.x * way, knee.y, knee.z)).normalized()
		var turned := angle_difference(CrewBody._yaw(foot.basis * Basis(b._rest_yaw(sk, f))), CrewBody._yaw(Basis(q) * Basis(b._rest_yaw(sk, f))))
		f.turn = turned * (1.0 - weight)
		b._reach(sk, w, world, f, at, q, pole, weight)
		f.at = at
		f.was = foot.origin
		f.off = CrewBody._flat(at - foot.origin)
		f.turn = turned
		f.on = -1
		f.step = -1.0
		f.off_v = Vector3.ZERO
		f.turn_v = 0.0
		f.stands = at
		f.deck = me.origin.y
		f.under_him = me.origin.y


## How much of where a boot was as it began it still has.
func _still(i: int) -> float:
	if out:
		return smoothstep(0.62, 0.76, u) if i == 0 else smoothstep(0.80, 0.96, u)
	return 1.0 - (smoothstep(0.08, 0.21, u) if i == 0 else smoothstep(0.41, 0.50, u))


func _boot(i: int, at: float) -> Vector3:
	var keys: Array = NEAR if i == 0 else (LOW_FAR if leg_low else FAR)
	var full := []
	for k: Array in keys:
		if k.size() == 4 and float(k[1]) == -1.0:
			var e: Vector3 = _ends[i]
			full.append([k[0], e.x * way, e.y, e.z])
			full.append([1.01, e.x * way, e.y, e.z])
		else:
			full.append(k)
	var p := CrewKeys.at(full, at)
	return Vector3(p.x * way, p.y, p.z)


## Which way it points (world, radians).
func _boot_yaw(i: int, at: float) -> float:
	var k := CrewKeys.one(NEAR_TURNS if i == 0 else FAR_TURNS, at)
	return CrewBody._yaw(seat.basis) + lerp_angle(float(_ends[i + 2]), way * PI / 2.0, k)


## Where his sitting clip has his boots, from its own tracks: [near, far, and
## which way each points].
func _learn(b: CrewBody, sk: Skeleton3D, feet: Array) -> void:
	var a: Animation = b.rig._player.get_animation("sitting_idle") if b.rig._player != null and b.rig._player.has_animation("sitting_idle") else null
	var spots := []
	var yaws := []
	for f: CrewBody.Foot in feet:
		var x := Transform3D.IDENTITY
		var chain := []
		var i := f.foot
		while i >= 0:
			chain.push_front(i)
			i = sk.get_bone_parent(i)
		for n: int in chain:
			var rest := sk.get_bone_rest(n)
			if a != null:
				var name := sk.get_bone_name(n)
				for t in a.get_track_count():
					if String(a.track_get_path(t)).get_slice(":", 1) != name:
						continue
					if a.track_get_type(t) == Animation.TYPE_ROTATION_3D:
						rest.basis = Basis(a.rotation_track_interpolate(t, 0.0)).scaled(rest.basis.get_scale())
					elif a.track_get_type(t) == Animation.TYPE_POSITION_3D:
						rest.origin = a.position_track_interpolate(t, 0.0)
			x = x * rest
		x = b.rig._to_model * x
		spots.append(x.origin + Vector3(0, SEAT, 0))
		yaws.append(CrewBody._yaw(x.basis * Basis(b._rest_yaw(sk, f))))
	_ends = spots + yaws
