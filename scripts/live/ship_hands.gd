class_name ShipHands
extends SkeletonModifier3D
## What one man's hands do in the scenes aboard that none of his clips knows: a
## book held out to somebody, a box lifted off its crate, a finger that points,
## a hand on a switch. It comes after everything else that poses him, so what
## he holds is where his hand is in the same frame.
##
##   var h := ShipHands.of(man)                 the one he has, or a new one
##   h.to("r", "book", func(): return [point, fingers, palm, grip], 0.5, elbow)
##   h.free_up("r")                             back to what his clip does with it
##   h.keep(thing, "r", at)                     it stays in that hand
##   h.lean = 12.0                              degrees forward from his middle
##   h.pen["r"] = 1.0                           a pen in those fingers
##   h.grips("r", "under", 0.036)               his fingers round something flat (HoldHand); "" lets go
##
## A place for a hand is CrewHands': the point its palm lies on, the way its
## fingers point, the way its palm faces, how far it is shut. All in his own
## frame: x to his left, y up, z ahead.

const ELBOW := Vector3(0.8, -0.65, -0.35)      # where his left elbow goes, if nobody says

var rig: TrooperRig
var arms := CrewHands.new()
var lean := 0.0                # how far he bends, asked for
var turn := 0.0                # and turns from the middle, to his left
var closed := {}               # side -> how far that hand stays shut round what's in it
var pen := {}                  # side -> 1.0: his fingers hold a pen in it (PenHand)
var _grip := {}                # side -> how his fingers are round something flat: bone -> rotation (HoldHand)
var _grip_now := {}            # side -> [how much of it isn't his clip's, bone -> rotation now]
var head := Vector2.ZERO       # degrees his head turns to his left, and nods, besides
var trunk := Vector3.INF       # where his chest is with all of that, in the world
var _head := Vector2.ZERO
var _head_v := Vector2.ZERO
var sink := 0.0                # metres his hips go down, his boots where they are
var _lean := 0.0
var _turn := 0.0
var _sink := 0.0
var _v := Vector3.ZERO
var _jobs := {}                # side -> [key, Callable, seconds, elbow]
var _poles := {}
var _palm := {}                # side -> [bone, how the palm lies in it]
var _turned := {}              # side -> how far that elbow has come round to the way it bends (1: all of it)
var _things: Array = []        # Held
var seen := {}                 # side -> his palm as he was last seen (his bones are his clip's again outside of here)
var _shut := {}
var _pen := {}
var _last := 0


class Held:
	var node: Node3D
	var at: Callable              # where it belongs now (world)
	var from := Transform3D.IDENTITY   # where it was, as seen from there, when that changed
	var was: Variant = null            # (world, until he has been posed once more)
	var u := 1.0
	var takes := 0.4


static func of(m: LiveMan) -> ShipHands:
	return on_rig(m.man) if m != null and m.man != null else null


static func on_rig(r: TrooperRig) -> ShipHands:
	if r.has_meta("ship_hands") and is_instance_valid(r.get_meta("ship_hands")):
		return r.get_meta("ship_hands")
	var h := ShipHands.new()
	h.name = "ShipHands"
	h.rig = r
	r.set_meta("ship_hands", h)
	r.skeleton().add_child(h)
	for s in ["l", "r"]:
		var probe := r.hand_prop(Node3D.new(), s, 0.0)
		if probe != null:
			var hold := probe.get_parent() as BoneAttachment3D
			h._palm[s] = [r.skeleton().find_bone(hold.bone_name), probe.transform]
			hold.queue_free()
	return h


## That hand is shut already, round something he had before.
func fist(s: String) -> void:
	closed[s] = 1.0
	_shut[s] = 1.0


## That hand to a place, or on along with it. `at` is asked every frame.
func to(s: String, key: String, at: Callable, takes := 0.5, elbow := ELBOW) -> void:
	_jobs[s] = [key + s, at, takes, elbow]


## What he carried in both arms is these hands' from now on. In those arms his
## elbows hadn't turned the way they bend: they come round to it little by little.
func takes_over() -> void:
	_turned = {"l": 0.0, "r": 0.0}


func free_up(s := "") -> void:
	for k in (["l", "r"] if s == "" else [s]):
		_jobs.erase(k)
		arms.free_up([k])


## His fingers round something flat, `high` thick ("under", "hang", "flat",
## "beside": HoldHand), or his own again.
func grips(s: String, shape := "", high := 0.0) -> void:
	var key := "%s %.3f" % [shape, high]
	if _grip.has(s) and _grip[s][0] == key:
		return
	if shape == "" or not _palm.has(s):
		_grip.erase(s)
		return
	var x := rig._bone_global(_palm[s][0]).basis * (_palm[s][1] as Transform3D).basis
	_grip[s] = [key, PenHand.turns(rig, s, HoldHand.ways(shape, high, s), x.orthonormalized())]


## What that hand is at: the word it was sent with, "" for nothing.
func does(s: String) -> String:
	return String(_jobs[s][0]).trim_suffix(s) if _jobs.has(s) else ""


func busy(s: String) -> bool:
	return _jobs.has(s)


## How the palm of that hand lies (world): z along his fingers, y out of it.
func palm(s: String) -> Transform3D:
	var sk := rig.skeleton()
	if not _palm.has(s):
		return rig.global_transform
	var x: Transform3D = sk.global_transform * sk.get_bone_global_pose(_palm[s][0]) * (_palm[s][1] as Transform3D)
	return x.orthonormalized()


## Something goes with him from now on: in a hand (s, and how it lies in the
## palm), or wherever `s` says (a Callable giving a world transform).
func keep(node: Node3D, s: Variant, lies := Transform3D.IDENTITY, takes := 0.0) -> void:
	drop(node)
	var h := Held.new()
	h.node = node
	h.at = s if s is Callable else func() -> Transform3D: return palm(s) * lies
	h.takes = maxf(takes, 0.001)
	if takes > 0.0:
		h.was = node.global_transform
		h.u = 0.0
	node.top_level = true
	_things.append(h)


## ... and no longer. It stays where it is.
func drop(node: Node3D) -> void:
	_things = _things.filter(func(h: Held) -> bool: return is_instance_valid(h.node) and h.node != node)


func has(node: Node3D) -> bool:
	return _things.any(func(h: Held) -> bool: return h.node == node)


func _process_modification_with_delta(delta: float) -> void:
	if rig == null:
		return
	# (asked twice in one frame: the second time nothing moves on)
	var f := Engine.get_process_frames()
	var dt := clampf(delta, 0.0, 0.1) if f != _last else 0.0
	_last = f
	var was := Vector3(_lean, _turn, _sink)
	var want := Vector3(lean, turn, sink * 100.0)
	was.z *= 100.0
	# (a spring that never overshoots: it starts and ends softly)
	_v += ((want - was) * 42.0 - _v * 13.0) * dt
	was += _v * dt
	_lean = was.x
	_turn = was.y
	_sink = was.z / 100.0
	var stood := rig.chest() if rig.armed else Transform3D.IDENTITY
	if absf(_sink) > 0.0005:
		var sk := rig.skeleton()
		var feet := [rig.bone_pos("l_foot"), rig.bone_pos("r_foot")]
		var lies := [rig.bone_basis("l_foot"), rig.bone_basis("r_foot")]
		var i := sk.find_bone("ValveBiped.Bip01_Pelvis")
		if i >= 0:
			var g := sk.global_transform * sk.get_bone_global_pose(i)
			g.origin += Vector3.DOWN * _sink - rig.global_basis.z.normalized() * _sink * 0.35
			sk.set_bone_global_pose(i, sk.global_transform.affine_inverse() * g)
			# (his legs go over to that softly: a knee isn't quite where his clip had it)
			var w := smoothstep(0.0, 0.04, absf(_sink))
			for k in 2:
				var side: String = ["l", "r"][k]
				var legs := {}
				for part in ["_thigh", "_calf", "_foot"]:
					var bone: int = rig._bone[side + part]
					legs[bone] = sk.get_bone_pose_rotation(bone)
				rig.put_foot(side, feet[k], 1.0, lies[k])
				for bone: int in legs:
					sk.set_bone_pose_rotation(bone, (legs[bone] as Quaternion).slerp(sk.get_bone_pose_rotation(bone), w))
	if absf(_lean) > 0.05 or absf(_turn) > 0.05:
		rig.nudge("spine", _lean * 0.55, _turn * 0.5)
		rig.nudge("chest", _lean * 0.45, _turn * 0.5)
		rig.nudge("head", -_lean * 0.35, -_turn * 0.4)
	if absf(_sink) > 0.0005 or absf(_lean) > 0.05 or absf(_turn) > 0.05:
		rig.gun_goes_with(rig.chest() * stood.affine_inverse())
	_head_v += ((head - _head) * 30.0 - _head_v * 11.0) * dt
	_head += _head_v * dt
	if _head.length() > 0.05:
		rig.nudge("head", _head.y, _head.x)
	for s in _jobs:
		var j: Array = _jobs[s]
		var at: Array = (j[1] as Callable).call()
		at[3] = maxf(at[3], float(closed.get(s, 0.0)))      # (round what's in it)
		arms.on(s, j[0], at, j[2])
		_poles[j[0]] = j[3]
	# (shut first, then on its way: a fist opens as slowly as his arm goes)
	for s in ["l", "r"]:
		_shut[s] = move_toward(float(_shut.get(s, 0.0)), float(closed.get(s, 0.0)), dt / 0.3)
		if _shut[s] > 0.01:
			rig.close_hand(s, _shut[s])
	var hinged := rig.hinged
	for s in ["l", "r"]:                     # (an elbow bends the way an elbow does)
		_turned[s] = move_toward(float(_turned.get(s, 1.0)), 1.0, dt / 0.6)
	rig.hinged = {"l": smoothstep(0.0, 1.0, _turned.l), "r": smoothstep(0.0, 1.0, _turned.r)}
	arms.apply(rig, dt, _poles)
	rig.hinged = hinged
	for s in ["l", "r"]:
		_hold_flat(s, dt)
		_pen[s] = move_toward(float(_pen.get(s, 0.0)), float(pen.get(s, 0.0)), dt / 0.35)
		PenHand.hold(rig, TrooperRig.ease(_pen[s]), s)
	for s in _palm:
		seen[s] = palm(s)
	trunk = rig.bone_pos("chest")
	for h: Held in _things:
		if not is_instance_valid(h.node):
			continue
		var x: Transform3D = h.at.call()
		if h.was != null:
			h.from = (x.affine_inverse() * (h.was as Transform3D)).orthonormalized()
			h.was = null
		if h.u < 1.0:
			h.u = minf(1.0, h.u + dt / h.takes)
			var e := TrooperRig.ease(h.u)
			x = x * h.from.interpolate_with(Transform3D.IDENTITY, e)
		h.node.global_transform = x


## His fingers go from one hold to the next, and back to his clip's.
func _hold_flat(s: String, dt: float) -> void:
	var want: Dictionary = _grip[s][1] if _grip.has(s) else {}
	if want.is_empty() and not _grip_now.has(s):
		return
	if not _grip_now.has(s):
		_grip_now[s] = [0.0, want.duplicate()]
	var g: Array = _grip_now[s]
	g[0] = move_toward(g[0], 0.0 if want.is_empty() else 1.0, dt / 0.35)
	if g[0] <= 0.0:
		_grip_now.erase(s)
		return
	var sk := rig.skeleton()
	for i in g[1]:
		if want.has(i):
			g[1][i] = (g[1][i] as Quaternion).slerp(want[i], 1.0 - exp(-dt * 9.0))
		sk.set_bone_pose_rotation(i, sk.get_bone_pose_rotation(i).slerp(g[1][i], TrooperRig.ease(g[0])))
