class_name Ragdoll
extends SkeletonModifier3D
## A clone who goes down for good, limp: no clip, he falls the way he was going
## and the way the bolt pushed him, over whatever is there. (Casper: "When the
## pilot dies I want there to be a ragdoll animation".)
##
## Twenty points of him (hips, waist, chest, shoulders, head, elbows, hands,
## knees, feet, and the pack on his back) are held together by the lengths of
## his bones, and by how far a joint goes: knees fold one way, a leg doesn't go
## up behind his back, his chin stops at his chest. For the first half second
## his legs still try to carry him. They meet the floor and every solid thing
## round him, with the weight of armour on stone. His bones follow the points.
##
##   var r := Ragdoll.fall(rig, push, floor_at, solids)      push: metres a second
##   r.middle(), r.still, r.landed(at, speed)
##   r.up_again()                                            he is as he was before

signal landed(at: Vector3, speed: float)      ## his body meets the ground, once or twice

const VB := "ValveBiped.Bip01_"
const STEP := 1.0 / 120.0
const ROUNDS := 7                # how often each step goes over all his joints
const PULL := 9.8
const CARRY := 0.42              # seconds his legs still try

## point -> [the bone it sits on, how far off it (the rig's space, standing
## straight), how thick he is there, kilos]
const POINTS := {
	"hl": ["L_Thigh", Vector3.ZERO, 0.115, 9.0], "hr": ["R_Thigh", Vector3.ZERO, 0.115, 9.0],
	"wa": ["Spine1", Vector3.ZERO, 0.12, 8.0], "ch": ["Spine2", Vector3.ZERO, 0.135, 9.0],
	"sl": ["L_UpperArm", Vector3.ZERO, 0.095, 5.0], "sr": ["R_UpperArm", Vector3.ZERO, 0.095, 5.0],
	"nk": ["Neck1", Vector3.ZERO, 0.08, 4.0], "bk": ["Spine2", Vector3(0.0, 0.13, -0.25), 0.10, 6.0],
	"hd": ["Head1", Vector3(0.0, 0.09, 0.0), 0.135, 6.0],
	"el": ["L_Forearm", Vector3.ZERO, 0.055, 2.5], "er": ["R_Forearm", Vector3.ZERO, 0.055, 2.5],
	"wl": ["L_Hand", Vector3.ZERO, 0.045, 1.5], "wr": ["R_Hand", Vector3.ZERO, 0.045, 1.5],
	"fl": ["L_Hand", Vector3(0.09, -0.11, 0.0), 0.03, 0.7], "fr": ["R_Hand", Vector3(-0.09, -0.11, 0.0), 0.03, 0.7],
	"kl": ["L_Calf", Vector3.ZERO, 0.08, 5.0], "kr": ["R_Calf", Vector3.ZERO, 0.08, 5.0],
	"al": ["L_Foot", Vector3.ZERO, 0.085, 3.0], "ar": ["R_Foot", Vector3.ZERO, 0.085, 3.0],
	"tl": ["L_Toe0", Vector3.ZERO, 0.03, 1.2], "tr": ["R_Toe0", Vector3.ZERO, 0.03, 1.2],
}
## What holds them together: [a, b, at least, at most], in shares of how far
## apart they are when he stands straight.
const HELD := [
	# his hips, his chest: stiff
	["hl", "hr", 1.0, 1.0], ["hl", "wa", 1.0, 1.0], ["hr", "wa", 1.0, 1.0], ["wa", "ch", 1.0, 1.0],
	["sl", "sr", 1.0, 1.0], ["sl", "ch", 1.0, 1.0], ["sr", "ch", 1.0, 1.0], ["nk", "ch", 1.0, 1.0], ["nk", "sl", 1.0, 1.0], ["nk", "sr", 1.0, 1.0],
	["bk", "ch", 1.0, 1.0], ["bk", "sl", 1.0, 1.0], ["bk", "sr", 1.0, 1.0], ["bk", "nk", 1.0, 1.0],
	# the one on the other: he bends ahead, less to a side and little back
	["hl", "sl", 0.76, 1.03], ["hr", "sr", 0.76, 1.03], ["hl", "sr", 0.80, 1.05], ["hr", "sl", 0.80, 1.05], ["wa", "nk", 0.92, 1.0], ["bk", "hl", 0.84, 1.3], ["bk", "hr", 0.84, 1.3],
	# his head
	["nk", "hd", 1.0, 1.0], ["ch", "hd", 0.87, 1.02], ["sl", "hd", 0.76, 1.22], ["sr", "hd", 0.76, 1.22], ["bk", "hd", 0.88, 1.35],
	# arms
	["sl", "el", 1.0, 1.0], ["el", "wl", 1.0, 1.0], ["wl", "fl", 1.0, 1.0], ["el", "fl", 0.80, 1.0], ["sl", "wl", 0.36, 0.995],
	["sr", "er", 1.0, 1.0], ["er", "wr", 1.0, 1.0], ["wr", "fr", 1.0, 1.0], ["er", "fr", 0.80, 1.0], ["sr", "wr", 0.36, 0.995],
	# legs
	["hl", "kl", 1.0, 1.0], ["kl", "al", 1.0, 1.0], ["al", "tl", 1.0, 1.0], ["kl", "tl", 0.86, 1.10], ["hl", "al", 0.40, 0.995],
	["hr", "kr", 1.0, 1.0], ["kr", "ar", 1.0, 1.0], ["ar", "tr", 1.0, 1.0], ["kr", "tr", 0.86, 1.10], ["hr", "ar", 0.40, 0.995],
	# how far a thigh goes: back, up to his chest, out and in under the other one
	["kl", "bk", 0.90, 1.5], ["kr", "bk", 0.90, 1.5], ["kl", "nk", 0.52, 1.1], ["kr", "nk", 0.52, 1.1], ["kl", "hr", 0.86, 1.24], ["kr", "hl", 0.86, 1.24],
	# ... and an elbow behind him
	["el", "bk", 0.72, 1.6], ["er", "bk", 0.72, 1.6],
]
const APART := [["kl", "kr", 0.17], ["al", "ar", 0.17], ["kl", "ar", 0.15], ["kr", "al", 0.15], ["wl", "wr", 0.10], ["el", "er", 0.2]]
const LIMBS := [["L_UpperArm", "el"], ["L_Forearm", "wl"], ["L_Hand", "fl"], ["R_UpperArm", "er"], ["R_Forearm", "wr"], ["R_Hand", "fr"],
	["L_Thigh", "kl"], ["L_Calf", "al"], ["L_Foot", "tl"], ["R_Thigh", "kr"], ["R_Calf", "ar"], ["R_Foot", "tr"]]

var rig: TrooperRig
var still := false               ## he lies there
var secs := 0.0                  ## since he let go
var _floor := Callable()
var _solids: Array = []          # what is near him (VetDashSolids.Box)
var _push := Vector3.ZERO
var _seen := 0
var _left := 0.0
var _id := {}                    # point -> its place in the lists below
var _p := PackedVector3Array()   # where each is, and was a step ago (the world)
var _q := PackedVector3Array()
var _r := PackedFloat32Array()   # how thick, and how easily it is moved
var _w := PackedFloat32Array()
var _held: Array = []            # [a, b, least, most] in metres
var _legs: Array = []            # [hip, foot, how far apart they were, how long that lasts]
var _touch := PackedByteArray()
var _was := PackedVector3Array() # where they were a quarter of a second ago
var _look := 0.0
var _own: Array[Transform3D] = []   # every bone against the one it hangs from, when he let go
var _turn := {}                  # bone -> how it is turned (the world), and which way along it that was
var _way := {}
var _hips0 := Basis.IDENTITY     # ... and his hips and chest as the points have them
var _chest0 := Basis.IDENTITY
var _hips_at := Vector3.ZERO
var _hips_was := Quaternion.IDENTITY   # how far they had turned a frame ago
var _chest_was := Quaternion.IDENTITY
var _neck := Vector3.UP          # from his neck to the middle of his head, then
var _guns: Array = []            # [the node, what it hung from, its place there]
var _heard := 0
var _others: Array = []


## He falls, from the way he is now. push: what hits him (metres a second).
static func fall(who: TrooperRig, push: Vector3, floor_at: Callable, solids = null) -> Ragdoll:
	var me := Ragdoll.new()
	me.rig = who
	me._push = push
	me._floor = floor_at
	var here := who.global_position
	if solids != null:
		for b in solids.list:
			if (b.xf.origin as Vector3).distance_to(here) < 5.0 + (b.half as Vector3).length():
				me._solids.append(b)
	var sk := who._sk
	sk.add_child(me)
	if who.body != null:
		sk.move_child(me, who.body.get_index() + 1)       # (what hangs on him comes after it)
	me._set_up(sk)
	return me


func _set_up(sk: Skeleton3D) -> void:
	var stands := {}
	for k: String in POINTS:
		var e: Array = POINTS[k]
		var i := sk.find_bone(VB + String(e[0]))
		_id[k] = _r.size()
		stands[k] = rig._to_model * sk.get_bone_global_rest(i).origin + (e[1] as Vector3)
		_r.append(e[2])
		_w.append(1.0 / float(e[3]))
		_touch.append(0)
	for e: Array in HELD:
		var d: float = (stands[e[0]] as Vector3).distance_to(stands[e[1]])
		_held.append([_id[e[0]], _id[e[1]], d * float(e[2]), d * float(e[3])])
	rig.lies_down(4.0)


## Where the points are in the pose he is in.
func _read(sk: Skeleton3D) -> PackedVector3Array:
	var out := PackedVector3Array()
	var g := sk.global_transform
	var up := rig._to_model.basis.orthonormalized().inverse()
	for k: String in POINTS:
		var e: Array = POINTS[k]
		var i := sk.find_bone(VB + String(e[0]))
		var x := sk.get_bone_global_pose(i)
		var at := g * x.origin
		if e[1] != Vector3.ZERO:
			var turn := x.basis.orthonormalized() * sk.get_bone_global_rest(i).basis.orthonormalized().inverse()
			at += g.basis.orthonormalized() * (turn * (up * (e[1] as Vector3)))
		out.append(at)
	return out


func _frame(a: int, b: int, foot: Vector3, top: Vector3) -> Basis:
	var x := (_p[a] - _p[b]).normalized()
	var y := top - foot
	y = (y - x * y.dot(x)).normalized()
	return Basis(x, y, x.cross(y))


func _hips() -> Basis:
	return _frame(_id.hl, _id.hr, (_p[_id.hl] + _p[_id.hr]) / 2.0, _p[_id.wa])


func _chest() -> Basis:
	return _frame(_id.sl, _id.sr, _p[_id.ch], _p[_id.nk])


func _process_modification_with_delta(delta: float) -> void:
	var sk := get_skeleton()
	if sk == null or rig == null or delta <= 0.0:
		return
	var dt := minf(delta, 0.05)
	if _seen == 0:
		_q = _read(sk)               # (one look, to see how fast each of them goes)
		_seen = 1
		return
	if _seen == 1:
		_let_go(sk, dt)
		_seen = 2
	secs += dt
	if not still:
		_left += dt
		while _left >= STEP:
			_left -= STEP
			_step()
	_pose(sk)


## From here on nobody holds him up.
func _let_go(sk: Skeleton3D, dt: float) -> void:
	_p = _read(sk)
	var side := 1.0 if randf() < 0.5 else -1.0
	for k: String in _id:
		var i: int = _id[k]
		var v := ((_p[i] - _q[i]) / dt).limit_length(6.0)
		var much: float = {"sl": 1.15 + 0.3 * side, "sr": 1.15 - 0.3 * side, "nk": 1.1, "hd": 0.8, "ch": 1.1, "bk": 1.1, "wa": 0.8, "hl": 0.5, "hr": 0.5, "kl": 0.12, "kr": 0.12, "al": 0.0, "ar": 0.0, "tl": 0.0, "tr": 0.0}.get(k, 0.7)
		_q[i] = _p[i] - (v + _push * much) * STEP
	var g := sk.global_transform.basis.get_rotation_quaternion()
	_own.clear()
	for i in sk.get_bone_count():
		_own.append(sk.get_bone_pose(i))
		_turn[i] = g * sk.get_bone_global_pose(i).basis.get_rotation_quaternion()
	for e: Array in LIMBS:
		var i := sk.find_bone(VB + String(e[0]))
		_way[i] = (_p[_id[e[1]]] - sk.global_transform * sk.get_bone_global_pose(i).origin).normalized()
	_hips0 = _hips()
	_chest0 = _chest()
	# (what is bent further than that already, on his heels behind a crate,
	# stays free to: it isn't a spring)
	for e: Array in _held:
		var far := _p[e[0]].distance_to(_p[e[1]])
		if e[3] - e[2] > 0.001:
			e[2] = minf(e[2], far * 0.98)
			e[3] = maxf(e[3], far * 1.01)
	_neck = _p[_id.hd] - _p[_id.nk]
	_hips_at = _hips0.inverse() * (sk.global_transform * sk.get_bone_global_pose(0).origin - (_p[_id.hl] + _p[_id.hr]) / 2.0)
	# (one knee goes before the other)
	for s: String in ["l", "r"]:
		_legs.append([_id["h" + s], _id["a" + s], _p[_id["h" + s]].distance_to(_p[_id["a" + s]]), CARRY * (1.0 if (s == "l") == (side > 0.0) else 0.55)])
	if rig._player != null:
		rig._dying = true
		rig._player.pause()
	for m in sk.get_children():
		if m is BodyLayer or m is GunHold.Layer:
			_others.append(m)
			(m as SkeletonModifier3D).active = false
	_drop_guns()


# ================================================================ a step

func _step() -> void:
	var n := _p.size()
	# (the last of it he comes to rest, and doesn't tremble)
	var keep := lerpf(0.997, 0.965, smoothstep(0.9, 2.3, secs))
	for i in n:
		var v := ((_p[i] - _q[i]) * keep).limit_length(8.0 * STEP)
		_q[i] = _p[i]
		_p[i] += v + Vector3.DOWN * PULL * STEP * STEP
	_look += STEP
	if _look > 0.25:
		_look = 0.0
		var most := 0.0
		for i in _was.size():
			most = maxf(most, _was[i].distance_to(_p[i]))
		still = secs > 1.0 and not _was.is_empty() and most < 0.006 or secs > 7.0
		_was = _p.duplicate()
	for k in ROUNDS:
		_joints(1.0 if k > 0 else 0.8)
		_meets(k == ROUNDS - 1)


func _apart(a: int, b: int, least: float, most: float, much := 1.0) -> void:
	var d := _p[b] - _p[a]
	var l := d.length()
	if l < 0.0001:
		return
	var off := 0.0
	if l < least:
		off = l - least
	elif l > most:
		off = l - most
	if off == 0.0:
		return
	d *= off / l * much / (_w[a] + _w[b])
	_p[a] += d * _w[a]
	_p[b] -= d * _w[b]


## A joint that is as far as it goes gives, and doesn't spring back.
func _nudge(i: int, by: Vector3) -> void:
	_p[i] += by
	_q[i] += by * 0.92


func _joints(much: float) -> void:
	for e: Array in _held:
		_apart(e[0], e[1], e[2], e[3], much)
	for e: Array in APART:
		_apart(_id[e[0]], _id[e[1]], e[2], INF, 0.7)
	for e: Array in _legs:
		var has := 1.0 - secs / float(e[3])
		if has > 0.0:
			_apart(e[0], e[1], float(e[2]) * (0.80 + 0.18 * has), INF, 0.22 * has)
	# (All of this pushes one part of him as much as it pulls at the others: a man
	# who moves himself along by his own joints takes off.)
	var side := (_p[_id.hl] - _p[_id.hr]).normalized()
	for s: String in ["l", "r"]:
		var h: int = _id["h" + s]
		var k: int = _id["k" + s]
		var a: int = _id["a" + s]
		# The knee is ahead of the line from his hip to his ankle, never behind it.
		var fore := (_p[a] - _p[h]).normalized().cross(side)
		if fore.length() > 0.3:
			fore = fore.normalized()
			var o := (_p[k] - _p[h]).dot(fore)
			if o < 0.015:
				var by := fore * (0.015 - o) * 0.5 / (2.0 * _w[k] + 0.5 * (_w[h] + _w[a]))
				_nudge(k, by * 2.0 * _w[k])
				_nudge(h, by * -_w[h])
				_nudge(a, by * -_w[a])
	# His arms go round him, not through him.
	var foot := (_p[_id.hl] + _p[_id.hr]) / 2.0
	var up := _p[_id.nk] - foot
	for k: String in ["el", "wl", "fl", "er", "wr", "fr"]:
		var i: int = _id[k]
		var u := clampf((_p[i] - foot).dot(up) / up.length_squared(), 0.0, 1.0)
		var d := _p[i] - foot - up * u
		var r := 0.16 + _r[i]
		var l := d.length()
		if l < r and l > 0.001:
			var by := d / l * (r - l) * 0.6 / _w[i]
			_nudge(i, by * _w[i])
			_nudge(_id.hl, by * -_w[_id.hl] * (1.0 - u) * 0.5)
			_nudge(_id.hr, by * -_w[_id.hr] * (1.0 - u) * 0.5)
			_nudge(_id.nk, by * -_w[_id.nk] * u * 0.5)
			_nudge(_id.ch, by * -_w[_id.ch] * u * 0.5)


## The ground, and what stands on it.
func _meets(last: bool) -> void:
	for i in _p.size():
		var p := _p[i]
		var r := _r[i]
		var g := float(_floor.call(Vector2(p.x, p.z))) if _floor.is_valid() else 0.0
		var deep := g + r - p.y
		if deep > 0.0:
			if last and deep > 0.0 and _touch[i] == 0:
				_touch[i] = 1
				_thud(i, (_q[i].y - p.y) / STEP)
			_out_of(i, Vector3.UP, deep)
		for b in _solids:
			var q: Vector3 = b.inv * _p[i]
			var h: Vector3 = b.half + Vector3.ONE * r
			if absf(q.x) >= h.x or absf(q.y) >= h.y or absf(q.z) >= h.z:
				continue
			# Out by the side it came in by, or the nearest one.
			var was: Vector3 = b.inv * _q[i]
			var ax := 0
			var least := INF
			for j in 3:
				var into := h[j] - absf(q[j])
				if absf(was[j]) >= h[j] - 0.01:
					into *= 0.1
				if j == 1 and q.y < 0.0:
					continue
				if into < least:
					least = into
					ax = j
			var n := Vector3.ZERO
			n[ax] = signf(q[ax])
			var by := h[ax] - absf(q[ax])
			var out: Vector3 = b.xf.basis * n
			_out_of(i, out, minf(by, 0.03))


## Out of what it is in: that stops it, and doesn't throw it back (he may
## have had a knee in the crate already).
func _out_of(i: int, way: Vector3, by: float) -> void:
	var fast := (_p[i] - _q[i]).dot(way)
	_p[i] += way * by
	_q[i] += way * (fast + by - maxf(fast, 0.0))
	_rubs(i, way, by)


## What it slides over holds it back.
func _rubs(i: int, out: Vector3, deep: float) -> void:
	var v := _p[i] - _q[i]
	v -= out * v.dot(out)
	var l := v.length()
	if l > 0.000001:
		_p[i] -= v * minf(1.0, 0.55 * deep / l + 0.012)


func _thud(i: int, speed: float) -> void:
	if _heard < 3 and speed > 0.8 and i in [_id.hl, _id.hr, _id.ch, _id.bk, _id.hd, _id.sl, _id.sr, _id.kl, _id.kr]:
		if _heard == 0 or secs > 0.35:
			_heard += 1
			landed.emit(_p[i], speed)


# ================================================================ his bones

func _pose(sk: Skeleton3D) -> void:
	var g := sk.global_transform
	var gi := g.affine_inverse()
	var gq := g.basis.get_rotation_quaternion()
	for i in _own.size():
		sk.set_bone_pose_rotation(i, _own[i].basis.get_rotation_quaternion())
	var hips := _hips()
	var chest := _chest()
	var dh := (hips * _hips0.inverse()).get_rotation_quaternion()
	var dc := (chest * _chest0.inverse()).get_rotation_quaternion()
	sk.set_bone_pose_position(0, gi * ((_p[_id.hl] + _p[_id.hr]) / 2.0 + hips * _hips_at))
	var put := func(i: int, q: Quaternion) -> void: BodyLayer._set_global(sk, i, gq.inverse() * q)
	var now := {}
	for e in [["Pelvis", 0.0], ["Spine", 0.25], ["Spine1", 0.6], ["Spine2", 1.0], ["Spine4", 1.0]]:
		var i := sk.find_bone(VB + String(e[0]))
		put.call(i, dh.slerp(dc, e[1]) * (_turn[i] as Quaternion))
		if e[0] == "Spine2":
			sk.set_bone_pose_position(i, sk.get_bone_global_pose(sk.get_bone_parent(i)).affine_inverse() * (gi * _p[_id.ch]))
	# His head: with his chest, and the rest of the way his neck gives.
	var hd := sk.find_bone(VB + "Head1")
	var nk := sk.find_bone(VB + "Neck1")
	var by := BodyLayer._arc(dc * _neck, _p[_id.hd] - _p[_id.nk])
	put.call(nk, Quaternion.IDENTITY.slerp(by, 0.5) * dc * (_turn[nk] as Quaternion))
	put.call(hd, by * dc * (_turn[hd] as Quaternion))
	for s: String in ["L", "R"]:
		var c := sk.find_bone(VB + s + "_Clavicle")
		put.call(c, dc * (_turn[c] as Quaternion))
	# Arms and legs: each goes on from how it was turned a frame ago, so that it
	# never flips over, however he tumbles.
	for e: Array in LIMBS:
		var i := sk.find_bone(VB + String(e[0]))
		var by_up: Quaternion = now.get(sk.get_bone_parent(i), dc * _chest_was.inverse() if "UpperArm" in String(e[0]) else dh * _hips_was.inverse())
		var way := (_p[_id[e[1]]] - g * sk.get_bone_global_pose(i).origin).normalized()
		var d := (BodyLayer._arc(by_up * (_way[i] as Vector3), way) * by_up).normalized()
		_way[i] = way
		_turn[i] = (d * (_turn[i] as Quaternion)).normalized()
		now[i] = d
		put.call(i, _turn[i])
	_hips_was = dh
	_chest_was = dc


## Where his hips are (the world).
func middle() -> Vector3:
	if _p.is_empty():
		return rig.global_position + Vector3.UP
	return (_p[_id.hl] + _p[_id.hr] + _p[_id.ch]) / 3.0


# ================================================================ what he held

func _drop_guns() -> void:
	if rig.hold == null:
		return
	var up := rig.get_parent()
	for h in rig.hold.guns:
		var n: Node3D = h.node
		if not n.is_visible_in_tree() or h.stow > 0.5:
			continue
		var at := n.global_transform
		_guns.append([n, n.get_parent(), n.transform])
		n.reparent(up, true)
		n.global_transform = at
		var land := at.origin + _push * 0.22 + Vector3(randf_range(-0.35, 0.35), 0, randf_range(-0.35, 0.35))
		land.y = (float(_floor.call(Vector2(land.x, land.z))) if _floor.is_valid() else 0.0) + 0.03
		var size := at.basis.get_scale()
		var from := at.basis.get_rotation_quaternion()
		var to := (Basis(Vector3.UP, randf() * TAU) * Basis(Vector3.BACK, PI / 2.0)).get_rotation_quaternion()
		var fall_for := sqrt(maxf(at.origin.y - land.y, 0.1) * 2.0 / PULL)
		var tw := n.create_tween().set_parallel()
		tw.tween_property(n, "global_position:x", land.x, fall_for)
		tw.tween_property(n, "global_position:z", land.z, fall_for)
		tw.tween_property(n, "global_position:y", land.y, fall_for).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		tw.tween_method(func(k: float) -> void: n.global_basis = Basis(from.slerp(to, k)).scaled_local(size), 0.0, 1.0, fall_for)
		tw.chain().tween_callback(func() -> void: Sfx.play_from("hit_metal", up, land, -12.0, 0.1, 1.5))


## On his feet again, as if nothing had been (a new start).
func up_again() -> void:
	for e: Array in _guns:
		var n: Node3D = e[0]
		if is_instance_valid(n):
			n.reparent(e[1], false)
			n.transform = e[2]
	_guns.clear()
	for m in _others:
		(m as SkeletonModifier3D).active = true
	if rig != null and rig._player != null:
		rig._dying = false
		rig._player.play()
		rig.lies_down(0.0)
	active = false
	queue_free()
