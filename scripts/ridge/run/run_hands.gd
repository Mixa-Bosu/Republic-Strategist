class_name RunHands
extends RangeHands
## Your arms on the run to command: a private's, in armour, mud to the elbow.
## The light of the place falls on them, and a little of their own so that they
## never go black.

const SEEN := 1 | (1 << (LAYER - 1))

var bare := false                ## no rifle: his fists (RunFists says where they are)
var bare_at := {}                ## side -> [where the palm is, how it lies, how far it's closed], before your eyes. More: how far each joint of his thumb is, and which way his arm comes; or that for all five fingers (Vector3), where his elbow goes and his shoulder is; or "under", how thick (what lies flat on it: HoldHand)
var glow := 1.0                  ## how much light of their own they have
var lean := 0.0                  ## -1 to 1: how far you lean out, left or right
var _own: Array[OmniLight3D] = []
var _power := []
var _plates := {}
var _flat := {}                  # side, shape and thickness -> how each finger lies then
var _gaiters := {}               # what closes the gap between his glove and his cuff, however his wrist is bent
var gives := []                  ## [palm, fingers, palm's way, how far it's shut] in the world: your left hand is held out to somebody
var gives_w := 0.0
var _says := ""                  # what your left hand is showing (SIGNS)
var _says_t := 0.0
var _says_w := 0.0
var throws := -1.0               ## seconds into throwing a canister (THROW), or -1
var _throws_w := 0.0
var _tube: RunTube


static func on(up: Node3D) -> RunHands:
	var h := RunHands.new()
	h.name = "Hands"
	up.add_child(h)
	h._arms()
	h._lamps()
	h._light_up()
	h.visible = false
	return h


func _arms() -> void:
	var r := TrooperRig.create(1.8, Color.WHITE, RidgeMen.look("rook", true, "dc15s"), true)
	r.anim_set = "loco"
	r.state = TrooperRig.AIM
	r.gun_away = true
	r.transform = Transform3D(Basis(Vector3.UP, PI), NECK)
	add_child(r)
	_rig = r
	r.body.active = false
	TrooperMud.wear(r, Vector4(0.6, 0.5, 0.4, 0.5), 0.8)
	for m: MeshInstance3D in r.find_children("*", "MeshInstance3D", true, false):
		if r._gun != null and r._gun.is_ancestor_of(m):
			continue
		if m.skin == null or m.mesh == null or not m.visible:
			m.visible = false
			continue
		# (his armour there is a smooth tube: _guard() is what one sees of it)
		if String(m.name).begins_with("clone_armor"):
			m.visible = false
			continue
		_arms_only(m)
		m.visible = m.mesh.get_surface_count() > 0
		m.material_override = _glove(m.get_active_material(0) as BaseMaterial3D)
	var suit: Material = null
	for m: MeshInstance3D in r.find_children("body*", "MeshInstance3D", true, false):
		suit = m.material_override if m.material_override != null else suit
	for side: String in ["l", "r"]:
		_cuffs[side] = _guard(side)
		_cuffs[side].get_child(0).add_child(_stuffing(suit))
		add_child(_cuffs[side])
		_plates[side] = _back_of_hand(side)
		add_child(_plates[side])
		_gaiters[side] = _gaiter()
		add_child(_gaiters[side])
	r._player.mixer_applied.connect(_pose)
	_shows(self)


func _pose() -> void:
	if bare:
		_fists()
	elif key != "":
		super()
	else:
		_empty()
	_left_hand()
	if not visible or key == "" and not bare and _says_w <= 0.0 and gives_w <= 0.0 and _throws_w <= 0.0:
		return
	for side: String in ["l", "r"]:
		var b := _rig.bone_basis(side + "_hand").orthonormalized()
		var hand := _rig.bone_pos(side + "_hand")
		(_plates[side] as Node3D).global_transform = Transform3D(Basis(-b.z, -b.x, b.y), hand)
		var y := ((_rig.bone_pos(side + "_fore") - hand).normalized() - b.x).normalized()
		var z := (b.z - y * b.z.dot(y)).normalized()
		(_gaiters[side] as Node3D).global_transform = Transform3D(Basis(y.cross(z), y, z), hand)


## Running: across you with its nose ahead and to the left, the stock out past
## your right elbow.
const RUNS := {
	"dc15s": [Vector3(0.184, -0.262, -0.392), Vector3(-3.5, 35.0, 9.0)],
}
const CANTS := 27.0              # degrees it tips over when you lean out
const AIMS := {"dc15s": 6.2, "e5": 5.6}      # degrees higher than at the range, looking down it: its front sight is where the bolts go


func _carried() -> Array:
	var low: Array = RUNS.get(key, CARRY[key])
	return [low[0], low[1]]


## Once from side to side in two steps, up twice in that, highest just after it
## turns back; its nose goes further than its stock. It comes a little after
## your boots do.
func _strides() -> Array:
	var how := clampf(step.y, 0.0, 1.0) * lerpf(0.34, 1.0, smoothstep(0.0, 1.0, carry)) * (1.0 - 0.88 * near) * (1.0 - 0.5 * absf(lean))
	var f := step.x - 0.9
	var side := cos(f)
	var up := -cos(2.0 * f + 0.49)
	return [Vector3(0.036 * side, 0.0215 * up - 0.004 * side, 0.007 * sin(2.0 * f)) * how,
		Vector3(2.0 * up, -2.1 * side, -1.6 * side + 0.7 * sin(2.0 * f)) * how]


## You lean out with your head, and the rifle tips over to that side: round your
## line of sight when you look down it, or else round its own muzzle.
func _tipped(x: Transform3D) -> Transform3D:
	if near > 0.001 and carry < 1.0:
		# (looking down he has it higher as it is)
		var up := float(AIMS.get(key, 0.0)) - 4.2 * smoothstep(0.15, 0.36, global_basis.z.y)
		x = Transform3D(Basis(Vector3.RIGHT, deg_to_rad(up) * TrooperRig.ease(near) * (1.0 - carry)), Vector3.ZERO) * x
	if absf(lean) < 0.001:
		return x
	var nose := x * (GUNS[key].muzzle as Vector3)
	var about := Vector3(nose.x, nose.y, 0.0) * (1.0 - 0.45 * TrooperRig.ease(near))
	var turn_ := Basis(Vector3.BACK, deg_to_rad(-lean * CANTS))
	return Transform3D(turn_, about - turn_ * about) * x


## Nothing in his hands any more, also where one sees them without a rifle.
func clear() -> void:
	super()
	throws = -1.0
	_throws_w = 0.0
	for k: String in _guns:
		(_guns[k].node as Node3D).visible = false
	key = ""


func _fists() -> void:
	if not visible or bare_at.is_empty():
		return
	var me := global_transform
	var in_rig := _rig.global_basis.orthonormalized().inverse()
	var sk := _rig.skeleton()
	for side: String in ["r", "l"]:
		var e: Array = bare_at[side]
		var s := 1.0 if side == "r" else -1.0
		var at: Vector3 = e[0]
		var all := e.size() > 3 and e[3] is Array and (e[3] as Array).size() == 5
		# (his shoulder goes with a blow, or his arm would be too short)
		var root := RunFists.SHOULDER * Vector3(s, 1, 1) if e.size() < 6 else e[5] as Vector3
		var far := at - root
		root += far.normalized() * maxf(0.0, far.length() - 0.50)
		if e.size() > 4 and e[4] is Vector3 and not all:
			root = at + (e[4] as Vector3) * 0.57
		var arm: int = _rig._bone[side + "_upper"]
		var up_to := sk.global_transform * sk.get_bone_global_pose(sk.get_bone_parent(arm))
		sk.set_bone_pose_position(arm, up_to.affine_inverse() * (me * root))
		var b := me.basis.orthonormalized() * Basis(e[1] as Quaternion)
		_rig.lay_hand(side, me * at, b.z, b.y, in_rig * me.basis * (e[4] as Vector3 if all and e.size() > 4 else Vector3(0.55 * s, -0.83, 0.12)), float(e[2]))
		if e.size() > 3 and e[3] is String:
			_holds_flat(side, e[3], e[4], sk.global_basis.orthonormalized().inverse() * b)
		elif all:
			for i in 5:
				var c: Vector3 = e[3][i]
				for j in 3:
					_rig.curl_finger(side, i, c[j], j)
		elif e.size() > 3:
			for j in 3:
				_rig.curl_finger(side, 0, float(e[3][j]), j)
		var hand := _rig.bone_pos(side + "_hand")
		var up := (_rig.bone_pos(side + "_fore") - hand).normalized()
		var flat := _rig.bone_basis(side + "_hand").z.normalized()
		flat = (flat - up * flat.dot(up)).normalized()
		(_cuffs[side] as Node3D).global_transform = Transform3D(Basis(up.cross(flat), up, flat).scaled_local(Vector3(1.04, 1.0, 1.10)), hand + up * CUFF)


## Which way his forearm runs with his hand there, his shoulder there and his
## elbow out that way (all in the world).
func fore_way(side: String, root: Vector3, hand: Vector3, elbow: Vector3) -> Vector3:
	var a := _rig.bone_pos(side + "_upper").distance_to(_rig.bone_pos(side + "_fore"))
	var b := _rig.bone_pos(side + "_fore").distance_to(_rig.bone_pos(side + "_hand"))
	var far := hand - root
	root += far.normalized() * maxf(0.0, far.length() - 0.50)
	far = hand - root
	var d := clampf(far.length(), absf(a - b) + 0.01, a + b - 0.002)
	var way := far.normalized()
	var k := clampf((a * a + d * d - b * b) / (2.0 * a * d), -1.0, 1.0)
	var pole := (elbow - way * elbow.dot(way)).normalized()
	return (way * d - (way * k + pole * sqrt(1.0 - k * k)) * a).normalized()


## His wrist from the middle of his palm: behind it, and back along his fingers.
const WRIST := Vector2(0.022, 0.055)
const BENDS := Vector2(0.44, 0.60)       ## radians it bends: easily, and at most

## The way his fingers and his palm go with a hand laid there, as nearly as his
## wrist lets them: [fingers, palm]. (All in the world.)
func wrist(side: String, root: Vector3, at: Vector3, fingers: Vector3, palm: Vector3, elbow := Vector3.ZERO) -> Array:
	var f := fingers.normalized()
	var p := (palm - f * palm.dot(f)).normalized()
	if elbow == Vector3.ZERO:
		elbow = global_basis.orthonormalized() * Vector3(0.55 if side == "r" else -0.55, -0.83, 0.12)
	var lies := Basis(p.cross(f), p, f)
	var now := lies
	for i in 4:
		var way := fore_way(side, root, at - now.z * WRIST.y - now.y * WRIST.x, elbow)
		var bent := way.angle_to(lies.z)
		if bent <= BENDS.x:
			now = lies
			continue
		var room := BENDS.y - BENDS.x
		var goes := BENDS.x + room * (1.0 - exp(-(bent - BENDS.x) / room))
		var round_ := way.cross(lies.z)
		if round_.length() < 0.001:
			break
		now = Basis(round_.normalized(), goes - bent) * lies
	return [now.z, now.y]


## His fingers under something flat, his thumb on top of it. palm: how his palm
## lies, as his skeleton has it.
func _holds_flat(side: String, shape: String, high: float, palm: Basis) -> void:
	var key_ := "%s %s %.3f" % [side, shape, high]
	if not _flat.has(key_):
		_flat[key_] = PenHand.turns(_rig, side, HoldHand.ways(shape, high, side), palm)
	for i: int in _flat[key_]:
		_rig.skeleton().set_bone_pose_rotation(i, _flat[key_][i])


# ================================================================ your left hand, by itself

const TELLS := 0.95              ## seconds a sign takes
const LEAVES := 0.20             # ... of them to get there, and to get back
const BACK := 0.24
## What it can tell a man behind you: when, where the palm is before your eyes,
## the way its fingers go and the way it looks. `curl`: how far each finger is
## shut, the thumb first; `from`: where his shoulder is meanwhile.
const SIGNS := {
	"come": {"curl": [0.0, 0.12, 0.10, 0.12, 0.18], "at": [
		[0.0, Vector3(-0.165, -0.150, -0.560), Vector3(0.22, 0.42, -0.88), Vector3(0.30, 0.82, 0.48)],
		[0.24, Vector3(-0.165, -0.095, -0.555), Vector3(0.18, 0.80, -0.57), Vector3(0.28, 0.50, 0.82)],
		[0.48, Vector3(-0.130, -0.105, -0.430), Vector3(0.34, 0.86, 0.38), Vector3(0.36, -0.50, 0.79)],
		[0.62, Vector3(-0.150, -0.095, -0.500), Vector3(0.24, 0.92, -0.30), Vector3(0.30, 0.22, 0.93)],
		[0.80, Vector3(-0.120, -0.125, -0.410), Vector3(0.38, 0.78, 0.50), Vector3(0.36, -0.62, 0.70)]]},
	"stay": {"curl": [0.0, -0.16, -0.18, -0.16, -0.12], "from": Vector3(-0.20, -0.36, -0.20), "at": [
		[0.0, Vector3(-0.170, -0.190, -0.420), Vector3(0.10, 0.86, -0.50), Vector3(0.22, -0.48, -0.84)],
		[0.24, Vector3(-0.150, -0.080, -0.410), Vector3(0.06, 0.99, 0.02), Vector3(0.12, 0.01, -0.99)],
		[0.40, Vector3(-0.135, -0.090, -0.485), Vector3(0.06, 0.97, 0.22), Vector3(0.10, 0.21, -0.97)],
		[0.58, Vector3(-0.138, -0.086, -0.465), Vector3(0.06, 0.98, 0.16), Vector3(0.10, 0.15, -0.98)],
		[0.76, Vector3(-0.137, -0.090, -0.475), Vector3(0.06, 0.98, 0.18), Vector3(0.10, 0.17, -0.98)]]},
	"there": {"curl": [0.62, -0.14, 0.94, 0.98, 1.0], "from": Vector3(-0.30, -0.27, -0.09), "at": [
		[0.0, Vector3(-0.200, -0.200, -0.420), Vector3(0.24, 0.50, -0.83), Vector3(0.48, -0.78, -0.40)],
		[0.28, Vector3(-0.160, -0.118, -0.530), Vector3(0.29, 0.24, -0.93), Vector3(0.50, -0.86, -0.08)],
		[0.44, Vector3(-0.168, -0.128, -0.500), Vector3(0.29, 0.29, -0.91), Vector3(0.50, -0.86, -0.08)],
		[0.58, Vector3(-0.157, -0.116, -0.540), Vector3(0.29, 0.23, -0.93), Vector3(0.50, -0.86, -0.08)],
		[0.80, Vector3(-0.160, -0.118, -0.530), Vector3(0.29, 0.24, -0.93), Vector3(0.50, -0.86, -0.08)]]},
	"hold": {"curl": [0.92, 1.0, 1.0, 1.0, 1.0], "at": [
		[0.0, Vector3(-0.170, -0.190, -0.440), Vector3(0.10, 0.92, -0.36), Vector3(0.30, -0.36, -0.88)],
		[0.26, Vector3(-0.165, -0.060, -0.470), Vector3(0.10, 0.99, -0.05), Vector3(0.24, -0.06, -0.97)],
		[0.42, Vector3(-0.165, -0.078, -0.470), Vector3(0.10, 0.99, -0.08), Vector3(0.24, -0.09, -0.97)],
		[0.80, Vector3(-0.165, -0.075, -0.470), Vector3(0.10, 0.99, -0.07), Vector3(0.24, -0.08, -0.97)]]},
	"go": {"curl": [0.20, -0.06, -0.08, -0.06, 0.0], "at": [
		[0.0, Vector3(-0.160, -0.100, -0.430), Vector3(0.10, 0.90, -0.42), Vector3(0.96, -0.02, 0.24)],
		[0.22, Vector3(-0.155, -0.045, -0.450), Vector3(0.08, 0.95, -0.28), Vector3(0.96, -0.02, 0.24)],
		[0.44, Vector3(-0.110, -0.125, -0.600), Vector3(0.12, 0.10, -0.99), Vector3(0.94, -0.32, 0.08)],
		[0.80, Vector3(-0.112, -0.120, -0.595), Vector3(0.12, 0.13, -0.98), Vector3(0.94, -0.32, 0.08)]]},
	"after me": {"curl": [0.70, -0.10, 0.96, 1.0, 1.0], "at": [
		[0.0, Vector3(-0.165, -0.180, -0.440), Vector3(0.12, 0.90, -0.42), Vector3(0.45, -0.42, -0.79)],
		[0.26, Vector3(-0.155, -0.085, -0.480), Vector3(0.08, 0.99, -0.10), Vector3(0.36, -0.12, -0.93)],
		[0.44, Vector3(-0.155, -0.100, -0.475), Vector3(0.08, 0.99, -0.05), Vector3(0.36, -0.08, -0.93)],
		[0.58, Vector3(-0.155, -0.085, -0.480), Vector3(0.08, 0.99, -0.10), Vector3(0.36, -0.12, -0.93)],
		[0.80, Vector3(-0.155, -0.088, -0.480), Vector3(0.08, 0.99, -0.10), Vector3(0.36, -0.12, -0.93)]]},
}


## Your left hand leaves the rifle, tells somebody something and goes back.
func tells(what: String) -> void:
	_says = what
	_says_t = 0.0


func telling() -> bool:
	return _says != ""


## It has something better to do.
func _told(delta: float) -> void:
	if _says == "":
		return
	if _load >= 0.0 or near > 0.35 or gives_w > 0.0 or carry > 0.6 or throws >= 0.0:
		_says_t = maxf(_says_t, TELLS - BACK)
	_says_t += delta
	_says_w = smoothstep(0.0, LEAVES, _says_t) * (1.0 - smoothstep(TELLS - BACK, TELLS, _says_t))
	if _says_t >= TELLS:
		_says = ""
		_says_w = 0.0


## The rifle hangs in one hand meanwhile.
func _loads(delta: float) -> Array:
	var off := super(delta)
	if _says_w > 0.0:
		off[0] += Vector3(0.012, -0.014, 0.012) * _says_w
		off[1] += Vector3(-4.0, 3.0, -5.0) * _says_w
	if _throws_w > 0.0:
		off[0] += Vector3(0.030, -0.040, 0.030) * _throws_w
		off[1] += Vector3(-9.0, 8.0, -9.0) * _throws_w
	return off


## Where a sign has the hand at that moment: [palm, fingers, palm's way].
func _sign_at(t: float) -> Array:
	var line: Array = SIGNS[_says].at
	var i := 0
	while i < line.size() - 2 and t > float(line[i + 1][0]):
		i += 1
	var a: Array = line[i]
	var b: Array = line[i + 1]
	var k := smoothstep(float(a[0]), float(b[0]), t)
	return [(a[1] as Vector3).lerp(b[1], k), _lying(a[2], a[3]).slerp(_lying(b[2], b[3]), k)]


## A canister off the back of his belt, his thumb on the switch, over his
## shoulder and away: when, where the palm is before your eyes, the way its
## fingers go and the way it looks, how far each finger is shut (the thumb
## first). GRABS, PRIMES, READY (it stays there while the key is down), GONE, DONE.
const GRABS := 0.22
const PRIMES := 0.60
const READY := 0.80
const GONE := 0.915
const DONE := 1.34
const THROW := [
	[0.0, Vector3(-0.170, -0.300, -0.360), Vector3(0.10, -0.30, -0.95), Vector3(0.90, 0.40, 0.0), [0.1, 0.2, 0.2, 0.2, 0.2]],
	[GRABS, Vector3(-0.330, -0.560, 0.020), Vector3(0.10, -0.86, -0.50), Vector3(0.96, 0.20, -0.15), [0.2, 0.75, 0.78, 0.80, 0.82]],
	[0.46, Vector3(-0.118, -0.130, -0.385), Vector3(0.50, 0.38, -0.78), Vector3(0.84, -0.38, 0.36), [0.0, 0.75, 0.78, 0.80, 0.82]],
	[PRIMES, Vector3(-0.115, -0.134, -0.380), Vector3(0.50, 0.40, -0.77), Vector3(0.84, -0.38, 0.36), [0.55, 0.75, 0.78, 0.80, 0.82]],
	[READY, Vector3(-0.252, 0.040, -0.268), Vector3(0.05, 0.80, 0.60), Vector3(0.45, 0.52, -0.72), [0.45, 0.75, 0.78, 0.80, 0.82]],
	[GONE, Vector3(-0.070, 0.070, -0.600), Vector3(0.10, 0.62, -0.78), Vector3(0.10, -0.78, -0.62), [0.20, 0.42, 0.40, 0.42, 0.46]],
	[1.08, Vector3(0.030, -0.300, -0.540), Vector3(0.36, -0.52, -0.77), Vector3(-0.20, -0.85, 0.48), [0.05, 0.10, 0.10, 0.12, 0.16]],
	[DONE, Vector3(-0.040, -0.420, -0.400), Vector3(0.30, -0.30, -0.90), Vector3(0.40, 0.60, 0.0), [0.1, 0.2, 0.2, 0.2, 0.2]],
]
const STILL := [2, 3, 4]         # ... in which of them it comes to rest
## The canister in his fist, as his palm sees it: towards his thumb, out of it, along his fingers.
const FIST := Transform3D(Basis(Vector3(1, 0, 0), Vector3(0, -0.643, -0.766), Vector3(0, 0.766, -0.643)), Vector3(-0.026, 0.0245, 0.030))
## His fingers round it, bone by bone, the same way; his thumb over the cap, and on the switch.
const ROUND_IT := {
	"index": [Vector3(0.0, 0.806, 0.592), Vector3(0.0, 0.967, -0.252), Vector3(0.0, 0.547, -0.837)],
	"mid": [Vector3(0.0, 0.806, 0.592), Vector3(0.0, 0.967, -0.252), Vector3(0.0, 0.50, -0.866)],
	"ring": [Vector3(0.0, 0.815, 0.58), Vector3(0.0, 0.96, -0.28), Vector3(0.0, 0.45, -0.893)],
	"pinky": [Vector3(0.0, 0.83, 0.56), Vector3(0.0, 0.94, -0.34), Vector3(0.0, 0.40, -0.917)],
	"thumb": [Vector3(0.913, 0.331, 0.238), Vector3(0.461, 0.387, 0.799), Vector3(-0.146, 0.765, 0.627)],
}
const PRESSES := [Vector3(0.700, 0.626, 0.343), Vector3(0.222, 0.447, 0.867), Vector3(-0.399, 0.696, 0.597)]


## His fingers on the canister: shut round it by `g`, his thumb down by `k`.
func _holds_tube(palm: Basis, g: float, k: float) -> void:
	for way: String in ["over", "on"]:
		if not _flat.has(way):
			var ways := ROUND_IT.duplicate()
			if way == "on":
				ways.thumb = PRESSES
			_flat[way] = PenHand.turns(_rig, "l", ways, palm)
	var sk := _rig.skeleton()
	for i: int in _flat.over:
		var q: Quaternion = (_flat.over[i] as Quaternion).slerp(_flat.on[i], k)
		sk.set_bone_pose_rotation(i, sk.get_bone_pose_rotation(i).slerp(q, g))


## Where the throw has his hand at that moment: [palm, how it lies, how far each finger is shut].
func _throw_at(t: float) -> Array:
	var i := 0
	while i < THROW.size() - 2 and t >= float(THROW[i + 1][0]):
		i += 1
	var a: Array = THROW[i]
	var b: Array = THROW[i + 1]
	var long := float(b[0]) - float(a[0])
	var k := clampf((t - float(a[0])) / long, 0.0, 1.0)
	var pre: Array = THROW[maxi(i - 1, 0)] if not i in STILL else a
	var post: Array = THROW[mini(i + 2, THROW.size() - 1)] if not i + 1 in STILL else b
	var from := Vector3.ZERO
	var to := Vector3.ZERO
	if not is_same(pre, a):
		from = ((b[1] as Vector3) - (pre[1] as Vector3)) / (float(b[0]) - float(pre[0])) * long
	if not is_same(post, b):
		to = ((post[1] as Vector3) - (a[1] as Vector3)) / (float(post[0]) - float(a[0])) * long
	var k2 := k * k
	var k3 := k2 * k
	var at := (a[1] as Vector3) * (2.0 * k3 - 3.0 * k2 + 1.0) + from * (k3 - 2.0 * k2 + k) + (b[1] as Vector3) * (3.0 * k2 - 2.0 * k3) + to * (k3 - k2)
	# (it turns with the way it goes: slow where it stops)
	var u := k
	if i in STILL and i + 1 in STILL:
		u = smoothstep(0.0, 1.0, k)
	elif i in STILL:
		u = k * k * (1.6 - 0.6 * k)
	elif i + 1 in STILL:
		u = 1.0 - (1.0 - k) * (1.0 - k) * (1.6 - 0.6 * (1.0 - k))
	var curls := []
	for f in 5:
		curls.append(lerpf(float(a[4][f]), float(b[4][f]), smoothstep(0.0, 1.0, k)))
	return [at, _lying(a[2], a[3]).slerp(_lying(b[2], b[3]), u), curls]


func _threw(delta: float) -> void:
	if throws < 0.0:
		_throws_w = move_toward(_throws_w, 0.0, delta / 0.15)
	else:
		_throws_w = smoothstep(0.0, 0.16, throws) * (1.0 - smoothstep(1.06, DONE, throws))
	var has := throws >= GRABS and throws < GONE
	if has and _tube == null:
		_tube = RunTube.make(self)
		_shows(_tube)
	if _tube != null:
		_tube.visible = has
		_tube.lit(throws >= PRIMES - 0.03)
		_tube.pressed(smoothstep(PRIMES - 0.07, PRIMES - 0.02, throws))


## Where the canister leaves his hand, and how it lies there (in the world).
func leaves() -> Transform3D:
	return _in_fist(global_transform.orthonormalized() * Transform3D(Basis(_throw_at(GONE)[1] as Quaternion), _throw_at(GONE)[0]))


func _in_fist(palm: Transform3D) -> Transform3D:
	return palm * FIST


## A hand for somebody, a throw, or a sign: over wherever it was.
func _left_hand() -> void:
	if not visible or gives_w <= 0.0 and _says_w <= 0.0 and _throws_w <= 0.0:
		return
	var me := global_transform
	var in_rig := _rig.global_basis.orthonormalized().inverse()
	var sk := _rig.skeleton()
	var at := Vector3.ZERO
	var b := Basis.IDENTITY
	var w := gives_w
	var curls := []
	var from := SHOULDER
	if gives_w > 0.0:
		at = gives[0]
		b = Basis(_lying(gives[1], gives[2]))
		for i in 5:
			curls.append(float(gives[3]) * (0.55 if i == 0 else 1.0))
	else:
		var throwing := _throws_w > 0.0
		var e := _throw_at(maxf(throws, 0.0)) if throwing else _sign_at(_says_t)
		at = me * (e[0] as Vector3)
		b = me.basis.orthonormalized() * Basis(e[1] as Quaternion)
		w = _throws_w if throwing else _says_w
		curls = e[2] if throwing else SIGNS[_says].curl
		from = Vector3(-0.21, -0.30, -0.12) if throwing else SIGNS[_says].get("from", SHOULDER)
		if throwing and _tube != null:
			_tube.global_transform = _in_fist(Transform3D(b, at))
	# (his shoulder goes along, or his arm would be too short)
	var root := from
	var off := me.affine_inverse() * at - root
	root += off.normalized() * maxf(0.0, off.length() - 0.50)
	var arm: int = _rig._bone["l_upper"]
	var up_to := sk.global_transform * sk.get_bone_global_pose(sk.get_bone_parent(arm))
	sk.set_bone_pose_position(arm, sk.get_bone_pose_position(arm).lerp(up_to.affine_inverse() * (me * root), w))
	_rig.lay_hand("l", at, b.z, b.y, in_rig * me.basis * Vector3(-0.45, -0.88, 0.12), float(curls[2]), -1.0, w)
	if w > 0.4:
		for i in 5:
			_rig.curl_finger("l", i, lerpf(0.35, float(curls[i]), smoothstep(0.4, 0.9, w)))
	if gives_w <= 0.0 and throws >= 0.0:
		var g := smoothstep(GRABS - 0.06, GRABS, throws) * (1.0 - smoothstep(GONE - 0.015, GONE + 0.05, throws))
		if g > 0.0:
			_holds_tube(sk.global_basis.orthonormalized().inverse() * b, g, smoothstep(PRIMES - 0.12, PRIMES - 0.03, throws))
	var hand := _rig.bone_pos("l_hand")
	var up := (_rig.bone_pos("l_fore") - hand).normalized()
	var flat := _rig.bone_basis("l_hand").z.normalized()
	flat = (flat - up * flat.dot(up)).normalized()
	(_cuffs.l as Node3D).global_transform = Transform3D(Basis(up.cross(flat), up, flat).scaled_local(Vector3(1.04, 1.0, 1.10)), hand + up * CUFF)


## Nothing in them, and not up for a fight: both out of sight.
func _empty() -> void:
	if not visible:
		return
	var me := global_transform
	for s: float in [-1.0, 1.0]:
		var side := "l" if s < 0.0 else "r"
		var arm: int = _rig._bone[side + "_upper"]
		var sk := _rig.skeleton()
		var up_to := sk.global_transform * sk.get_bone_global_pose(sk.get_bone_parent(arm))
		sk.set_bone_pose_position(arm, up_to.affine_inverse() * (me * (SHOULDER * Vector3(-s, 1, 1))))
		_rig.lay_hand(side, me * Vector3(0.22 * s, -0.86, -0.10), me.basis * Vector3(0, -1, -0.2), me.basis * Vector3(-s, 0, 0), Vector3.ZERO, 0.4)


# ================================================================ his armour, from close by

const LONG := 0.232              # the forearm piece, from the wrist to the elbow
const ROUND := 132               # corners round it
const ALONG := 110

static var _shell := {}


## The hide his gloves are made of. was: what they have on every man, who is never seen this close.
static func _glove(was: BaseMaterial3D) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://scripts/ridge/run/run_glove.gdshader")
	m.set_shader_parameter("skin", was.albedo_texture if was != null else null)
	return m


## A band of hide in folds round his wrist, from inside his glove to inside his cuff.
static func _gaiter() -> Node3D:
	var n := Node3D.new()
	var line := []
	for i in 33:
		var y := lerpf(-0.024, 0.040, i / 32.0)
		line.append([y, 0.0315 * sqrt(1.0 - pow(y / (0.032 if y < 0.0 else 0.052), 2.0)) + 0.0010 * sin(y * 760.0)])
	_lathe(n, line, _skin("cuff", 0.8))
	return n


static func _paint(seed_v: float, muddy: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://scripts/ridge/run/run_plate.gdshader")
	m.set_shader_parameter("scuffed", load(LiveSet.SCUFFED))
	m.set_shader_parameter("grime", load(TrooperMud.GRIME))
	m.set_shader_parameter("seed", seed_v)
	m.set_shader_parameter("muddy", muddy)
	return m


## The piece round his forearm: two shells with a seam on each side, a raised
## panel along the outside, a lip at both ends.
static func _guard(side: String) -> Node3D:
	var all := Node3D.new()
	var n := Node3D.new()
	n.rotation.y = -1.9 if side == "l" else 0.9
	all.add_child(n)
	if not _shell.has("guard"):
		_shell.guard = _formed(ROUND, ALONG, _guard_at, true)
	var m := MeshInstance3D.new()
	m.mesh = _shell.guard
	m.material_override = _paint(1.7 if side == "l" else 5.3, 0.50 if side == "l" else 0.44)
	n.add_child(m)
	var black := ShipKit.metal(Color("141517"), 0.0, 0.75)
	# (a rubber seal shuts it round his wrist: one could look up his sleeve)
	var seal := StandardMaterial3D.new()
	seal.albedo_color = Color("0b0b0c")
	seal.roughness = 1.0
	seal.metallic_specular = 0.15
	_lathe(n, [[0.0030, 0.0], [0.0030, 0.020], [0.0050, 0.0232], [0.0024, 0.0264], [0.0044, 0.0296], [0.0014, 0.0328], [0.0, 0.0362]], seal)
	_lathe(n, [[0.0, 0.036], [0.004, 0.0385], [0.03, 0.0395], [0.05, 0.040]], black)
	if side == "l":
		_comm(n)
	return all


## What fills it at the elbow: the suit under his armour is padded there. Two soft
## rolls of it, gathered round his arm, from the plate to inside his sleeve, a
## little out over the rim.
static func _stuffing(suit: Material) -> MeshInstance3D:
	if not _shell.has("stuffing"):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		st.set_smooth_group(0)
		st.set_custom_format(0, SurfaceTool.CUSTOM_RGB_FLOAT)
		var in_ := 36
		for i in in_ + 1:
			var t := float(i) / in_
			for k in ROUND + 1:
				var a := TAU * k / ROUND - PI
				var off := 0.5 * sin(a * 2.0 + 0.7) + 0.3 * sin(a * 5.0 + 2.1) + 0.2 * sin(a * 3.0 - 1.0)
				var r := lerpf(_guard_at(a, LONG).x - 0.0040, 0.019, t)
				var big := sqrt(maxf(0.0, 1.0 - pow((t - 0.25 - 0.02 * off) / 0.28, 2.0)))
				var small := sqrt(maxf(0.0, 1.0 - pow((t - 0.72 - 0.05 * off) / 0.25, 2.0)))
				var high := maxf(0.0135 * big, (0.0105 + 0.0020 * off) * small)
				var folds := sin(a * 31.0 + 2.4 * sin(a * 3.0)) * 0.5 + sin(a * 47.0 + 1.7 * sin(a * 2.0 + 1.0)) * 0.3
				high += folds * 0.0009 * smoothstep(0.0, 0.2, t)
				var p := Vector3(sin(a) * r, LONG - 0.0085 + high, cos(a) * r * 0.90)
				st.set_custom(0, Color(p.x + 0.4, p.y, p.z))
				st.set_uv(Vector2(0.2725, 0.0926))
				st.add_vertex(p)
		for i in in_:
			for k in ROUND:
				var a := i * (ROUND + 1) + k
				for j: int in [a, a + ROUND + 1, a + 1, a + 1, a + ROUND + 1, a + ROUND + 2]:
					st.add_index(j)
		st.generate_normals()
		_shell.stuffing = st.commit()
	var m := MeshInstance3D.new()
	m.mesh = _shell.stuffing
	m.material_override = suit
	return m


## How far out it stands there, and how deep in a groove and how much of an
## edge that is. a: round it, 0 on the outside. y: along it, metres.
static func _guard_at(a: float, y: float) -> Vector3:
	var k := y / LONG
	var r := lerpf(0.0400, 0.0520, smoothstep(0.0, 0.8, k)) + 0.0035 * smoothstep(0.86, 1.0, k)
	var gap := 0.0
	var edge := 0.0
	# the ends: a rolled lip, a groove behind it
	for e: Array in [[0.006, 0.0032, 0.0155], [LONG - 0.007, 0.0030, LONG - 0.0175]]:
		r += float(e[1]) * _bump(y - float(e[0]), 0.0055)
		edge = maxf(edge, _bump(y - float(e[0]), 0.006) * 0.8)
		var g := _bump(y - float(e[2]), 0.0022)
		r -= 0.0018 * g
		gap = maxf(gap, g)
	# where the two shells meet
	var arc := absf(wrapf(a, -PI, PI))
	var seam := _bump((arc - 1.72) * r, 0.0016) * smoothstep(0.018, 0.022, y) * smoothstep(LONG - 0.018, LONG - 0.022, y)
	r -= 0.0021 * seam
	gap = maxf(gap, seam)
	# the panel along the outside: narrower towards the wrist
	var half := lerpf(0.52, 0.66, k) * r
	var off := maxf(arc * r - half, maxf(0.040 - y, y - (LONG - 0.036)))
	r += 0.0036 * smoothstep(0.0016, -0.0016, off)
	edge = maxf(edge, _bump(off + 0.0014, 0.0026))
	gap = maxf(gap, _bump(off - 0.0026, 0.0018) * 0.75)
	# a slot in it, towards the elbow
	var slot := maxf(arc * r - 0.0075, maxf(0.135 - y, y - 0.182))
	r -= 0.0030 * smoothstep(0.0010, -0.0012, slot)
	gap = maxf(gap, smoothstep(0.0008, -0.0014, slot))
	edge = maxf(edge, _bump(slot - 0.0016, 0.0014) * 0.7)
	return Vector3(r, gap, edge)


static func _bump(x: float, wide: float) -> float:
	var k := clampf(absf(x) / wide, 0.0, 1.0)
	return (1.0 - k * k) * (1.0 - k * k)


## A sleeve out of a function of the angle and the height.
static func _formed(round_: int, along_: int, at: Callable, sleeve: bool) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)
	for i in along_ + 1:
		var y := LONG * i / along_
		for k in round_ + 1:
			var a := TAU * k / round_ - PI
			var v: Vector3 = at.call(a, y)
			st.set_color(Color(v.y, v.z, 0.0))
			st.set_uv(Vector2(float(k) / round_, float(i) / along_))
			st.add_vertex(Vector3(sin(a) * v.x, y, cos(a) * v.x * 0.90))
	for i in along_:
		for k in round_:
			var a := i * (round_ + 1) + k
			for j: int in [a, a + round_ + 1, a + 1, a + 1, a + round_ + 1, a + round_ + 2]:
				st.add_index(j)
	if sleeve:
		# (its rim turns in and goes back a bit inside, or it would be thin as paper)
		for e: Array in [[0, -1.0], [along_, 1.0]]:
			var n0: int = (along_ + 1) * (round_ + 1) + (0 if e[0] == 0 else 2 * (round_ + 1))
			var y := LONG * int(e[0]) / along_
			for deep: float in [0.0, 0.020]:
				for k in round_ + 1:
					var a := TAU * k / round_ - PI
					var v: Vector3 = at.call(a, y)
					st.set_color(Color(0.5, 0.2, 0.0))
					st.set_uv(Vector2(float(k) / round_, 0.0))
					st.add_vertex(Vector3(sin(a) * (v.x - 0.0045), y - deep * float(e[1]), cos(a) * (v.x - 0.0045) * 0.90))
			for rows: Array in [[int(e[0]) * (round_ + 1), n0], [n0, n0 + round_ + 1]]:
				for k in round_:
					var a: int = rows[0] + k
					var b: int = rows[1] + k
					var ix := [a, a + 1, b, a + 1, b + 1, b] if e[0] == 0 else [a, b, a + 1, a + 1, b, b + 1]
					for j: int in ix:
						st.add_index(j)
	st.generate_normals()
	return st.commit()


## The set on his left wrist: three keys and a lamp in a frame.
static func _comm(n: Node3D) -> void:
	var dark := ShipKit.metal(Color("1a1c20"), 0.35, 0.55)
	var grey := ShipKit.metal(Color("50555c"), 0.3, 0.5)
	var at := Vector3(0, 0.083, 0.0438)
	for e: Array in [[Vector3(0.030, 0.052, 0.009), Vector3.ZERO, dark], [Vector3(0.0225, 0.0445, 0.0032), Vector3(0, 0, 0.0050), grey],
			[Vector3(0.0150, 0.0070, 0.0030), Vector3(0, 0.0125, 0.0075), dark], [Vector3(0.0150, 0.0070, 0.0030), Vector3(0, 0.0025, 0.0075), dark], [Vector3(0.0150, 0.0070, 0.0030), Vector3(0, -0.0075, 0.0075), dark]]:
		var m := MeshInstance3D.new()
		m.mesh = ShipKit.box(e[0])
		m.material_override = e[2]
		m.position = at + (e[1] as Vector3)
		m.rotation.x = 0.045
		n.add_child(m)
	var lamp := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = 0.0021
	s.height = 0.0042
	lamp.mesh = s
	lamp.material_override = Models.glow(Color("ff5a3c"), 0.9)
	lamp.position = at + Vector3(0, -0.0172, 0.0072)
	n.add_child(lamp)


## The plate on the back of his hand.
static func _back_of_hand(side: String) -> Node3D:
	var n := Node3D.new()
	if not _shell.has("hand"):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		st.set_smooth_group(0)
		var wide := 40
		var tall_ := 44
		for i in tall_ + 1:
			for k in wide + 1:
				var u := (float(k) / wide - 0.5) * 2.0
				var v := float(i) / tall_
				var half := lerpf(0.030, 0.036, v) * (1.0 - 0.16 * smoothstep(0.8, 1.0, v) - 0.10 * smoothstep(0.15, 0.0, v))
				var rim := minf(1.0 - absf(u), minf(v, 1.0 - v) * 2.0)
				var up := 0.0065 * (1.0 - u * u * 1.5) + 0.0036 * smoothstep(0.0, 0.10, rim) - 0.0012 * _bump(rim - 0.22, 0.05)
				st.set_color(Color(_bump(rim - 0.22, 0.06) * 0.8, _bump(rim - 0.07, 0.07), 0.0))
				st.set_uv(Vector2(u, v))
				st.add_vertex(Vector3(u * half, -0.018 - v * 0.062, up))
		for i in tall_:
			for k in wide:
				var a := i * (wide + 1) + k
				for j: int in [a, a + 1, a + wide + 1, a + 1, a + wide + 2, a + wide + 1]:
					st.add_index(j)
		st.generate_normals()
		_shell.hand = st.commit()
	var m := MeshInstance3D.new()
	m.mesh = _shell.hand
	m.material_override = _paint(2.6 if side == "l" else 3.9, 0.50)
	# (his left hand is thicker over its bone than his right)
	m.position = Vector3(0.004 if side == "l" else -0.005, 0.0, 0.0165 if side == "l" else 0.0085)
	m.scale = Vector3(0.88, 0.94, 1.0)
	n.add_child(m)
	return n


static func _shows(n: Node) -> void:
	if n is GeometryInstance3D:
		(n as GeometryInstance3D).layers = SEEN
		(n as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for c in n.get_children():
		_shows(c)


func _lamps() -> void:
	for e in [[Vector3(-0.8, 1.4, -0.9), Color("a9bfdc"), 0.62, 4.0, 0.4], [Vector3(1.2, 0.7, 0.5), Color("6f7f98"), 0.30, 3.0, 0.15]]:
		var l := OmniLight3D.new()
		l.position = e[0]
		l.light_color = e[1]
		l.light_energy = e[2]
		l.omni_range = e[3]
		l.light_specular = e[4]
		l.light_cull_mask = 1 << (LAYER - 1)
		l.layers = 1 << (LAYER - 1)
		add_child(l)
		_own.append(l)
		_power.append(e[2])


func _gun(k: String) -> Dictionary:
	if _guns.has(k):
		return _guns[k]
	var g := super(k)
	if k == "dc15s":
		_issued(g)
	_shows(g.node)
	if g.pack != null:
		_shows(g.pack)
	return g


## The one a man is handed, not the one off the range's rack.
static func _issued(g: Dictionary) -> void:
	for n: Variant in [g.node, g.pack]:
		if n == null:
			continue
		for mi: MeshInstance3D in (n as Node3D).find_children("*", "MeshInstance3D", true, false):
			var m := mi.material_override as StandardMaterial3D
			if m != null and m.albedo_texture != null:
				m = m.duplicate()
				m.albedo_texture = load("res://assets/range/carbine_field.jpg")
				m.albedo_color = Color(0.9, 0.86, 0.8)
				mi.material_override = m


func tick(delta: float) -> void:
	_told(delta)
	_threw(delta)
	if bare or key == "" and (_says_w > 0.0 or gives_w > 0.0 or _throws_w > 0.0):
		visible = true
		_rig.process_mode = Node.PROCESS_MODE_INHERIT
		_falls(delta)
	elif key == "":
		visible = false
	else:
		super(delta)
	for i in _own.size():
		_own[i].light_energy = float(_power[i]) * glow
