class_name Ragdoll
extends SkeletonModifier3D
## A clone or a battle droid that goes down for good, limp: no clip, he falls
## the way he was going and the way the bolt pushed him, over whatever is there.
## (A droid caught by explosives goes to bits instead: DroidWreck.)
##
## Twenty points of him (hips, waist, chest, shoulders, head, elbows, hands,
## knees, feet, and the pack on his back) are held together by the lengths of
## his bones, and by how far a joint goes: knees fold one way, a leg doesn't go
## up behind his back, his chin stops at his chest. For the first half second
## his legs still try to carry him, unless a blast has thrown him. They meet the
## ground and every solid thing round him, with the weight of armour on stone.
## His bones follow the points.
##
##   var r := Ragdoll.fall(rig, push, floor_at, solids)      push: metres a second
##   r.middle(), r.still, r.landed(at, speed)
##   r.follow = node    goes along the ground under him (the ring, the tag and the camera are on it)
##   r.holds("sl", at)  somebody has him by that point and pulls it there; lets() it go
##   r.rest()          he stays as he lies: from here on that is his pose and no work
##                     any more. By itself once he is still, or when somebody has to
##                     do something with him now.
##   r.up_again()      he is as he was before (a new start for the pilot)

signal rested()                 ## he lies still, and that is his pose from now on
signal landed(at: Vector3, speed: float)      ## his body meets the ground, once or twice

const VB := "ValveBiped.Bip01_"
const STEP := 1.0 / 120.0
const ROUNDS := 7                # how often each step goes over all his joints
const PULL := 9.8
const CARRY := 0.42              # seconds his legs still try
const CALM := Vector3(1.1, 1.8, 0.6)   # from when to when he may be moving less and less when he comes to rest, and how long that takes him
const RUB := Vector2(0.75, 0.2)   # what lies on the ground keeps so much of its speed from step to step, that many seconds after his back is down
const FAR := Vector2(0.9, 1.8)   # metres from where he stood: from here on he slows down, no further than that (half a metre more by a blast)
const STEEP := 0.4               # ground that is so much higher is a wall
const GRASP := 12.0               # metres a second, as fast as somebody who has hold of him moves him
const MEN := 0.24                # how thick somebody is who stands beside him

## point -> [the bone it sits on, how far off it (the rig's space, standing
## straight), how thick he is there, kilos]
const PACK := Vector3(0.0, 0.13, -0.25)     # (with a backpack; without one, only what armour is behind his chest: _behind)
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
## A droid is built in another way: point -> [how far off its bone, how thick it
## is there]. (A left one stands for the right one too.)
const BUILT := {
	"b1": {"bk": [Vector3(0.0, 0.07, -0.16), 0.09], "nk": [Vector3.ZERO, 0.2], "ch": [Vector3.ZERO, 0.11], "hd": [Vector3(0.0, 0.03, 0.07), 0.12], "el": [Vector3.ZERO, 0.055], "wl": [Vector3.ZERO, 0.04],
		"fl": [Vector3(0.09, -0.17, 0.0), 0.025], "al": [Vector3.ZERO, 0.07], "tl": [Vector3(0.0, 0.0, 0.05), 0.04]},
	"b2": {"bk": [Vector3(0.0, 0.25, -0.25), 0.14], "ch": [Vector3.ZERO, 0.24], "nk": [Vector3.ZERO, 0.22], "sl": [Vector3.ZERO, 0.17], "hl": [Vector3.ZERO, 0.18],
		"el": [Vector3.ZERO, 0.13], "wl": [Vector3.ZERO, 0.12], "fl": [Vector3(0.06, -0.12, -0.02), 0.07], "al": [Vector3.ZERO, 0.15], "tl": [Vector3(0.0, -0.02, 0.07), 0.075]},
	"commando": {"hd": [Vector3(0.0, 0.03, 0.08), 0.17], "ch": [Vector3.ZERO, 0.17], "wa": [Vector3.ZERO, 0.15], "el": [Vector3.ZERO, 0.11], "wl": [Vector3.ZERO, 0.06],
		"fl": [Vector3(0.14, -0.18, -0.03), 0.055], "al": [Vector3.ZERO, 0.08], "tl": [Vector3.ZERO, 0.04]},
}
enum {HL, HR, WA, CH, SL, SR, NK, BK, HD, EL, ER, WL, WR, FL, FR, KL, KR, AL, AR, TL, TR}     # (their places in the lists, in that order)
const ROUND_HIM := [EL, WL, FL, ER, WR, FR]
const LEG_OF := [[HL, KL, AL, TL], [HR, KR, AR, TR]]
const BETWEEN := [[SL, EL, 3], [SR, ER, 3], [EL, WL, 3], [ER, WR, 3], [HL, KL, 3], [HR, KR, 3], [KL, AL, 3], [KR, AR, 3],
	[WA, CH, 1], [CH, NK, 1], [CH, SL, 1], [CH, SR, 1], [HL, SL, 1], [HR, SR, 1]]      # so many times on the way from one to the other he is as solid as at their ends
const PARTS := [[WA, CH, NK, BK, HD, SL, SR, HL, HR], [EL, WL, FL, SL], [ER, WR, FR, SR], [KL, AL, TL, HL], [KR, AR, TR, HR]]     # his trunk, his arms, his legs, each with the point it hangs on
const OUT_BY := 0.05               # as far as he comes out of something at a time
const KNEE_OUT := 0.85             # how far (radians) a knee points to a side
const TWISTS := 0.8                # ... and his chest turns against his hips
const HEARD := [HL, HR, CH, BK, HD, SL, SR, KL, KR]      # what makes a sound where it lands

const WEARS := {"pack": 0.13, "radio": 0.15, "arc": 0.12, "jet": 0.16, "cody": 0.16, "rocket": 0.16}     # how deep that is on his back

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
## bone, the point it ends at; the upper half of an arm or a leg: the lower one too
const LIMBS := [["L_UpperArm", "el", "L_Forearm", "wl"], ["L_Forearm", "wl"], ["L_Hand", "fl"], ["R_UpperArm", "er", "R_Forearm", "wr"], ["R_Forearm", "wr"], ["R_Hand", "fr"],
	["L_Thigh", "kl", "L_Calf", "al"], ["L_Calf", "al"], ["L_Foot", "tl"], ["R_Thigh", "kr", "R_Calf", "ar"], ["R_Calf", "ar"], ["R_Foot", "tr"]]

var rig: Node3D                  # a TrooperRig or a DroidRig
var _to_model := Transform3D.IDENTITY   # from his bones at rest to the rig's space
var _thin := 1.0                 # how thick he is against a man
var _size := 1.0                 # (a general is drawn bigger)
var follow: Node3D = null        ## goes along the ground under his hips
var slides_off := false          ## he doesn't stay hanging over a crate or a wall: somebody has to be able to help him
var leans := 0.0                 ## which knee goes first, 1 his left, -1 his right (0: as it comes)
var lies_on: Array = []          ## who lies there already: [[from, to, how thick], ..], thick lines he comes to lie on or beside (the world)
var into: Node3D = null          ## where what he drops lands (else: whatever he stands in)
var dropped: Array[Node3D] = []  ## ... and that is it
var _solid: Solid = null         # a battlefield's walls and rocks
var _ask := PhysicsShapeQueryParameters3D.new()
var _ball := SphereShape3D.new()
var _ray := PhysicsRayQueryParameters3D.new()     # ... what is under a point, the way it goes, and is there anything near him
var _through := PhysicsRayQueryParameters3D.new()
var _wide := PhysicsShapeQueryParameters3D.new()
var _ground := PackedFloat32Array()   # how high it lies under each point
var _safe := PackedVector3Array()     # ... and where that was
var _near := true                # is there anything to run into
var _free := PackedVector3Array()     # where each point, and what is between them, was last outside of it
var _mids: Array = []            # ... [a, b, how far from one to the other]
var _part := PackedByteArray()   # which of PARTS each of all those is of, and which parts have something near them
var _by := PackedByteArray()
var _half := 0
var _from := Vector3.ZERO        # where his hips were, and does he keep near it
var _leash := false
var _no_deck := false
var _rests := false
var _blown := false
var still := false               ## he lies there
var secs := 0.0                  ## since he let go
var _floor := Callable()
var _solids: Array = []          # what is near him (VetDashSolids.Box)
var _men: Array = []             # who stands near him: [where, how tall]
var _push := Vector3.ZERO
var _seen := 0
var _left := 0.0
var _id := {}                    # point -> its place in the lists below
var _p := PackedVector3Array()   # where each is, and was a step ago (the world)
var _q := PackedVector3Array()
var _r := PackedFloat32Array()   # how thick, and how easily it is moved
var _w := PackedFloat32Array()
var _slim := PackedFloat32Array()     # his ankles and toes: how thick they are from the side, and how far they are off the floor when he stands
var _flat := PackedFloat32Array()
var _ha := PackedInt32Array()    # what holds which two together, at least and at most how far apart (metres),
var _hb := PackedInt32Array()    # and how much of what is wrong each of them makes good
var _least := PackedFloat32Array()
var _most := PackedFloat32Array()
var _ga := PackedFloat32Array()
var _gb := PackedFloat32Array()
var _limbs: Array = []           # [bone, the point it ends at, is it an upper arm, where the lower half ends (-1: it is no upper half), what that bends about]
var _spine: Array = []           # [bone, how much of his chest's turn it has, is it his chest]
var _ends: Array = []            # neck, head, collarbones
var _legs: Array = []            # [hip, foot, how far apart they were, how long that lasts]
var _tall := 1.0                 # how upright his back is (0: he lies)
var _aloft := 0.0                # ... and how high he is over the ground
var _low := Vector2(0.42, 0.4)   # (how upright, how high) no more than that and he lies
var _down_for := 0.0             # seconds since his back is down
var _net := Vector3.ZERO         # how far his own joints have shoved him, all of him taken together
var _calm := -1.0                # how long he has been coming to rest
var _back := PACK
var _arms: Array = []            # [shoulder, wrist, fingers, how long an arm that gives is]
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
var _shown: Array = []           # what he had in his hands before
var _heard := 0
var _others: Array = []
var _hands := {}                 # point -> where somebody who has hold of it pulls it (the world)


## He falls, from the way he is now. push: what hits him (metres a second).
## floor_at: how high the ground is at a Vector2. solids: a battlefield's Solid,
## or a VetDashSolids. blown: by an explosion, all of him is thrown.
static func fall(who: Node3D, push: Vector3, floor_at: Callable, solids = null, blown := false) -> Ragdoll:
	var me := Ragdoll.new()
	me.rig = who
	me._push = push
	me._floor = floor_at
	me._blown = blown
	if solids is Solid:
		me._solid = solids
		me._ask.shape = me._ball
		me._ask.collision_mask = Solid.LAYER
		me._ray.collision_mask = Solid.FLOOR
		me._ray.hit_back_faces = false
		me._through.collision_mask = Solid.LAYER
		me._through.hit_from_inside = false
		var room := SphereShape3D.new()
		room.radius = 1.5
		me._wide.shape = room
		me._wide.collision_mask = Solid.LAYER
	elif solids != null:
		var here := who.global_position
		for b in solids.list:
			if (b.xf.origin as Vector3).distance_to(here) < 5.0 + (b.half as Vector3).length():
				me._solids.append(b)
	var sk: Skeleton3D = who._sk
	me._to_model = who._to_model if who is TrooperRig else who.global_transform.affine_inverse() * sk.global_transform
	me._size = who.global_basis.get_scale().x
	if who is DroidRig:
		me._thin = {"b2": 1.25, "commando": 0.8}.get((who as DroidRig).kind, 0.6)
	sk.add_child(me)
	if who.body != null:
		sk.move_child(me, who.body.get_index() + 1)       # (what hangs on him comes after it)
	me._set_up(sk)
	return me


## Has it a man's bones? (A droideka hasn't, and droids made of boxes neither.)
static func can(who: Node3D) -> bool:
	if not (who is TrooperRig or who is DroidRig) or who._sk == null or who._player == null:
		return false
	for k: String in POINTS:
		if (who._sk as Skeleton3D).find_bone(VB + String(POINTS[k][0])) == -1:
			return false
	return not (who is DroidRig) or (who as DroidRig).kind != "droideka"


## Somebody stands beside him, and isn't walked through: how high he is.
func stands(at: Vector3, tall: float) -> void:
	_men.append([at, at.y + tall])


## He stays about where he fell (a tile, for whoever has to get to him).
func keeps_near() -> void:
	_leash = true


## Somebody has him by one of his points (a key of POINTS), and that is where he
## pulls it. The rest of him hangs from there.
func holds(k: String, at: Vector3) -> void:
	_hands[k] = at
	still = false
	_calm = -1.0
	secs = minf(secs, 0.9)
	if _rests:                   # (he lay there already)
		_rests = false
		_was.clear()
		active = true


## ... and lets go of him. shove: how fast he goes on from there (metres a second), his legs less.
func lets(shove := Vector3.ZERO) -> void:
	_hands.clear()
	for k: String in _id:
		_q[_id[k]] = _p[_id[k]] - shove * STEP * (0.5 if k in ["kl", "kr", "al", "ar", "tl", "tr"] else 1.0)


## Where one of his points is (a key of POINTS).
func point(k: String) -> Vector3:
	return _p[_id[k]] if _id.has(k) and not _p.is_empty() else rig.global_position


## All of it now: what is left of his fall, that many seconds at most.
func hurry(most := 4.0) -> void:
	var n := 0
	while _seen == 2 and not still and n < int(most / STEP):
		if n % 4 == 0:
			_looks()
		secs += STEP
		_step()
		n += 1
	if _seen == 2:
		_pose(get_skeleton())


## There is no floor any more: a bridge that goes down under him.
func falls_through() -> void:
	_no_deck = true
	still = false
	_was.clear()
	secs = minf(secs, 1.0)


func _set_up(sk: Skeleton3D) -> void:
	var stands := {}
	_back = _behind()
	if rig is DroidRig and (rig as DroidRig).kind == "b2":     # (his chest is that thick)
		_low = Vector2(0.6, 0.62)
	for k: String in POINTS:
		var e: Array = _point(k)
		var i := sk.find_bone(VB + String(e[0]))
		_id[k] = _r.size()
		stands[k] = (_to_model * sk.get_bone_global_rest(i).origin + (e[1] as Vector3)) * _size
		_r.append(float(e[2]) * _size)
		_flat.append(maxf(_r[-1], (stands[k] as Vector3).y))
		_w.append(1.0 / float(e[3]))
		_touch.append(0)
	_slim = _r.duplicate()
	for e: Array in HELD:
		var d: float = (stands[e[0]] as Vector3).distance_to(stands[e[1]])
		_holds(_id[e[0]], _id[e[1]], d * float(e[2]), d * float(e[3]), 1.0)
	for e: Array in APART:
		_holds(_id[e[0]], _id[e[1]], float(e[2]) * _size, INF, 0.7)
	for s: String in ["l", "r"]:
		_arms.append([_id["s" + s], _id["w" + s], _id["f" + s], (stands["s" + s] as Vector3).distance_to(stands["w" + s]) * 0.88])
	for e: Array in LIMBS:
		var i := sk.find_bone(VB + String(e[0]))
		var one := [i, _id[e[1]], "UpperArm" in String(e[0]), -1, Vector3.ZERO]
		if e.size() > 2:
			# (what its elbow or knee turns about, in the upper half's own space)
			var low := sk.find_bone(VB + String(e[2]))
			var way := sk.get_bone_rest(low).origin.normalized()
			var axle := sk.get_bone_rest(low).basis.get_rotation_quaternion() * Vector3.BACK
			one[3] = _id[e[3]]
			one[4] = (axle - way * axle.dot(way)).normalized() * (-1.0 if one[2] else 1.0)
		_limbs.append(one)
	for e: Array in [["Pelvis", 0.0], ["Spine", 0.25], ["Spine1", 0.6], ["Spine2", 1.0], ["Spine4", 1.0]]:
		_spine.append([sk.find_bone(VB + String(e[0])), e[1], e[0] == "Spine2"])
	_ends = [sk.find_bone(VB + "Neck1"), sk.find_bone(VB + "Head1"), sk.find_bone(VB + "L_Clavicle"), sk.find_bone(VB + "R_Clavicle")]
	if rig is TrooperRig:
		(rig as TrooperRig).lies_down(4.0)
	else:
		for m: MeshInstance3D in (rig as DroidRig)._model.find_children("*", "MeshInstance3D", true, false):
			m.extra_cull_margin = 4.0 / maxf(m.global_basis.get_scale().x, 0.01)


func _holds(a: int, b: int, least: float, most: float, much: float) -> void:
	_ha.append(a)
	_hb.append(b)
	_least.append(least)
	_most.append(most)
	var w := much / (_w[a] + _w[b])
	_ga.append(w * _w[a])
	_gb.append(w * _w[b])


func _behind() -> Vector3:
	if rig is TrooperRig:
		return Vector3(0.0, 0.13, -0.10 - (float(WEARS.get((rig as TrooperRig)._on_his_back(), 0.0)) if not (rig as TrooperRig).has_tube() else 0.12))
	return Vector3(0.0, 0.13, -0.22 if rig is RadioRig else (-0.17 if (rig as DroidRig).kind == "b2" else -0.10))


func _point(k: String) -> Array:
	var e: Array = POINTS[k]
	var off: Vector3 = _back if k == "bk" else e[1]
	var built: Dictionary = BUILT.get((rig as DroidRig).kind, {}) if rig is DroidRig else {}
	var right := k.ends_with("r")
	var one: String = k.left(1) + "l" if right else k
	if not built.has(one) or k == "bk" and rig is RadioRig:
		return [e[0], off, float(e[2]) * _thin, e[3]]
	off = built[one][0]
	return [e[0], off * Vector3(-1.0, 1.0, 1.0) if right else off, built[one][1], e[3]]


## Where the points are in the pose he is in.
func _read(sk: Skeleton3D) -> PackedVector3Array:
	var out := PackedVector3Array()
	var g := sk.global_transform
	var up := _to_model.basis.orthonormalized().inverse()
	for k: String in POINTS:
		var e: Array = _point(k)
		var i := sk.find_bone(VB + String(e[0]))
		var x := sk.get_bone_global_pose(i)
		var at := g * x.origin
		if e[1] != Vector3.ZERO:
			var turn := x.basis.orthonormalized() * sk.get_bone_global_rest(i).basis.orthonormalized().inverse()
			at += g.basis.orthonormalized() * (turn * (up * (e[1] as Vector3))) * _size
		out.append(at)
	return out


func _frame(a: int, b: int, foot: Vector3, top: Vector3) -> Basis:
	var x := (_p[a] - _p[b]).normalized()
	var y := top - foot
	y = (y - x * y.dot(x)).normalized()
	return Basis(x, y, x.cross(y))


func _hips() -> Basis:
	return _frame(HL, HR, (_p[HL] + _p[HR]) / 2.0, _p[WA])


func _chest() -> Basis:
	return _frame(SL, SR, _p[CH], _p[NK])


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
		_looks()
		while _left >= STEP:
			_left -= STEP
			_step()
	if follow != null and is_instance_valid(follow):
		var at := (_p[HL] + _p[HR]) / 2.0
		follow.global_position = Vector3(at.x, minf((_ground[HL] + _ground[HR]) / 2.0, at.y), at.z)
	_pose(sk, 1.0 - exp(-14.0 * dt))
	if still and not _rests:
		_rests = true
		rest.call_deferred()


## That is how he lies: his bones stay there with nobody holding them.
func rest() -> void:
	var sk := get_parent() as Skeleton3D
	if sk == null or not active:
		return
	active = false
	still = true
	if _seen < 2 or _p.is_empty():
		return
	_pose(sk)
	rested.emit()


## From here on nobody holds him up.
func _let_go(sk: Skeleton3D, dt: float) -> void:
	_p = _read(sk)
	var side := leans if leans != 0.0 else (1.0 if randf() < 0.5 else -1.0)
	for k: String in _id:
		var i: int = _id[k]
		var v := ((_p[i] - _q[i]) / dt).limit_length(6.0)
		var much: float = {"sl": 1.15 + 0.3 * side, "sr": 1.15 - 0.3 * side, "nk": 1.1, "hd": 0.8, "ch": 1.1, "bk": 1.1, "wa": 0.8, "hl": 0.5, "hr": 0.5, "kl": 0.12, "kr": 0.12, "al": 0.0, "ar": 0.0, "tl": 0.0, "tr": 0.0}.get(k, 0.7)
		if _blown:                # (all of him is thrown, and it turns him over)
			much = 1.0 + (0.22 if k in ["sl", "sr", "nk", "hd", "ch", "bk"] else -0.12) + randf_range(-0.12, 0.12)
		_q[i] = _p[i] - (v + _push * much) * STEP
	var g := sk.global_transform.basis.get_rotation_quaternion()
	_own.clear()
	for i in sk.get_bone_count():
		_own.append(sk.get_bone_pose(i))
		_turn[i] = g * sk.get_bone_global_pose(i).basis.get_rotation_quaternion()
	for e: Array in _limbs:
		var i: int = e[0]
		_way[i] = (_p[e[1]] - sk.global_transform * sk.get_bone_global_pose(i).origin).normalized()
		if e[3] < 0:                  # (his own space: it goes along with what it hangs on)
			_way[i] = (_turn[i] as Quaternion).inverse() * (_way[i] as Vector3)
	_hips0 = _hips()
	_chest0 = _chest()
	# (what is bent further than that already, on his heels behind a crate,
	# stays free to: it isn't a spring)
	for i in HELD.size():
		var far := _p[_ha[i]].distance_to(_p[_hb[i]])
		if _most[i] - _least[i] > 0.001:
			_least[i] = minf(_least[i], far * 0.98)
			_most[i] = maxf(_most[i], far * 1.01)
	_neck = _p[HD] - _p[NK]
	_from = (_p[HL] + _p[HR]) / 2.0
	_hips_at = _hips0.inverse() * (sk.global_transform * sk.get_bone_global_pose(0).origin - _from)
	# (one knee goes before the other)
	for s: String in ["l", "r"]:
		_legs.append([_id["h" + s], _id["a" + s], _p[_id["h" + s]].distance_to(_p[_id["a" + s]]), CARRY * (1.0 if (s == "l") == (side > 0.0) else 0.55)])
	if rig._player != null:
		rig._dying = true
		rig._player.pause()
	for m in sk.get_children():
		if m is SkeletonModifier3D and m != self and m.active:
			_others.append(m)
			(m as SkeletonModifier3D).active = false
	_drop_guns()


# ================================================================ a step

func _step() -> void:
	var n := _p.size()
	if _blown and secs < 1.2:      # (legs that aren't on the ground carry nobody)
		for e: Array in _legs:
			e[3] = 0.01
	# (the last of it he comes to rest, and doesn't tremble)
	var keep := lerpf(0.997, 0.965, smoothstep(0.9, 2.3, secs))
	_down_for = _down_for + STEP if _tall < _low.x and _aloft < _low.y + 0.05 and _hands.is_empty() else 0.0
	var rubs := lerpf(1.0, RUB.x, smoothstep(0.0, RUB.y, _down_for))
	var most := 8.0 * STEP
	var down := Vector3.DOWN * PULL * STEP * STEP
	var was := _p.duplicate()
	# (No further than that from where he stood.)
	var out := Vector3.ZERO
	var holds := 0.0
	if _leash:
		out = (_p[HL] + _p[HR]) / 2.0 - _from
		out.y = 0.0
		var far := out.length()
		var more := 0.5 if _blown else 0.0
		if far > FAR.x + more:
			out /= far
			holds = 0.12 * smoothstep(FAR.x + more, FAR.y + more, far)
	for i in n:
		var p := _p[i]
		var v := ((p - _q[i]) * keep).limit_length(most)
		if rubs < 1.0:             # (his joints would roll him about otherwise; what is still in the air falls)
			var much := lerpf(1.0, rubs, smoothstep(0.35, 0.1, p.y - _ground[i] - _r[i]))
			v = Vector3(v.x * much, v.y * much if v.y > 0.0 else v.y, v.z * much)
		if holds > 0.0:
			v -= out * maxf(v.dot(out), 0.0) * holds
		_q[i] = p
		_p[i] = p + v + down
	_topples()
	_soles()
	_look += STEP
	if _look > 0.25:
		_look = 0.0
		var far := 0.0
		for i in _was.size():
			far = maxf(far, _was[i].distance_to(_p[i]))
		still = secs > 1.0 and not _was.is_empty() and far < 0.006
		if _calm < 0.0 and (secs > 5.0 or not _was.is_empty() and secs > CALM.x and (_tall < _low.x and _aloft < _low.y
				and far < lerpf(0.08, 0.6, smoothstep(CALM.x, CALM.y, secs)) or secs > CALM.y and far < 0.05)):
			_calm = 0.0
		_was = _p.duplicate()
	for k in ROUNDS:
		for h: String in _hands:
			# (he goes where he is pulled, but isn't thrown there)
			var i: int = _id[h]
			var by := (((_hands[h] as Vector3) - _p[i]) * 0.5).limit_length(GRASP * STEP / ROUNDS)
			_p[i] += by
			_q[i] += by
		_joints(1.0 if k > 0 else 0.8)
		if k % 3 == 0:
			_net = Vector3.ZERO
			_knees()
			_toes()
			_arms_off_head()
			_trunk()
			# (they bend him, but don't push him along over the ground)
			_net /= n
			for i in n:
				_p[i] -= _net
				_q[i] -= _net * 0.92
		_meets(k == ROUNDS - 1)
		if _solid != null and _near and (k == 3 or k == ROUNDS - 1):
			_feels()
			if k > 3:
				_feels_between()
	# (His own joints would go on pushing him along over the ground.)
	if _calm >= 0.0:
		_calm += STEP
		var much := smoothstep(0.0, CALM.z, _calm)
		for i in n:
			_p[i] = _p[i].lerp(was[i], much)
			_q[i] = was[i]
		still = still or _calm > CALM.z


## Nobody limp sits up by himself: what is left upright of his back goes on over,
## the way it leans already (or the way the bolt went).
func _topples() -> void:
	var up := _p[NK] - (_p[HL] + _p[HR]) / 2.0
	var tall := up.y / maxf(up.length(), 0.01)
	_tall = tall
	var high := maxf(_p[CH].y - _ground[CH], (_p[HL].y + _p[HR].y - _ground[HL] - _ground[HR]) / 2.0) / _size
	_aloft = high
	if slides_off and secs > 0.9:
		if high > 0.4:
			var back := _from - (_p[HL] + _p[HR] + _p[CH]) / 3.0
			back.y = 0.0
			back = back.normalized() * 9.0 * smoothstep(0.4, 0.55, high) * STEP * STEP
			for i in _p.size():
				_p[i] += back * (1.0 if i <= ER else 0.5)
	var lies := _low.x - 0.17
	if tall < lies or secs < 0.55:
		return
	var way := Vector3(up.x, 0, up.z) / maxf(up.length(), 0.01) + Vector3(_push.x, 0, _push.z).normalized() * 0.25
	way = way.normalized() * 5.0 * smoothstep(lies, lies + 0.35, tall) * STEP * STEP
	for i: int in [NK, HD, SL, SR, CH, BK]:
		_p[i] += way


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
	_net += by


## (Written out in one go, without a call in it: it runs 800 times a second for
## each of them, and half a squad may go down at once.)
func _joints(much: float) -> void:
	var p := _p
	var ha := _ha
	var hb := _hb
	var least := _least
	var most := _most
	var ga := _ga
	var gb := _gb
	for i in ha.size():
		var a := ha[i]
		var b := hb[i]
		var d := p[b] - p[a]
		var l := d.length()
		if l < least[i]:
			d *= (l - least[i]) / (l + 0.00001) * much
		elif l > most[i]:
			d *= (l - most[i]) / l * much
		else:
			continue
		p[a] += d * ga[i]
		p[b] -= d * gb[i]
	_p = p
	if secs < CARRY:
		for e: Array in _legs:
			var has := 1.0 - secs / float(e[3])
			if has > 0.0:
				_apart(e[0], e[1], float(e[2]) * (0.80 + 0.18 * has), INF, 0.22 * has)
	# (An arm that lies on something is no prop: his elbow gives, and he goes on down.)
	if _tall > 0.22:
		for e: Array in _arms:
			if _touch[e[1]] + _touch[e[2]] > 0:
				_apart(e[0], e[1], 0.0, e[3] * lerpf(1.0, 0.6, smoothstep(0.3, 1.2, secs)), 0.2)
	# (All of this pushes one part of him as much as it pulls at the others: a man
	# who moves himself along by his own joints takes off.)
	var side := (_p[HL] - _p[HR]).normalized()
	for e: Array in LEG_OF:
		var h: int = e[0]
		var k: int = e[1]
		var a: int = e[2]
		# The knee is ahead of the line from his hip to his ankle, never behind it.
		var fore := (_p[a] - _p[h]).normalized().cross(side)
		if fore.length_squared() > 0.09:
			fore = fore.normalized()
			var o := (_p[k] - _p[h]).dot(fore)
			if o < 0.015:
				var by := fore * (0.015 - o) * 0.5 / (2.0 * _w[k] + 0.5 * (_w[h] + _w[a]))
				_nudge(k, by * 2.0 * _w[k])
				_nudge(h, by * -_w[h])
				_nudge(a, by * -_w[a])
	# His arms go round him, not through him.
	var foot := (_p[HL] + _p[HR]) / 2.0
	var up := _p[NK] - foot
	var long := maxf(up.length_squared(), 0.0001)
	for i: int in ROUND_HIM:
		var d := _p[i] - foot
		var u := clampf(d.dot(up) / long, 0.0, 1.0)
		d -= up * u
		var r := 0.16 * _size + _r[i]
		var l := d.length()
		if l < r and l > 0.001:
			var by := d / l * (r - l) * 0.6 / _w[i]
			_nudge(i, by * _w[i])
			_nudge(HL, by * -_w[HL] * (1.0 - u) * 0.5)
			_nudge(HR, by * -_w[HR] * (1.0 - u) * 0.5)
			_nudge(NK, by * -_w[NK] * u * 0.5)
			_nudge(CH, by * -_w[CH] * u * 0.5)


## A boot that is flat on the ground, with his knee up, has its sole under it.
func _soles() -> void:
	for e: Array in LEG_OF:
		var shin := (_p[e[2]] - _p[e[1]]).normalized()
		var foot := (_p[e[3]] - _p[e[2]]).normalized()
		var sole := shin - foot * shin.dot(foot)
		var down := maxf(0.0, -sole.y) / maxf(sole.length(), 0.3)
		for k in 2:
			var i: int = e[2 + k]
			_r[i] = lerpf(_slim[i], _flat[i], down)


## His thighs don't go far behind him, and his knees point ahead of him, or half
## way out or in: past that his shin comes round.
func _knees() -> void:
	var side := (_p[HL] - _p[HR]).normalized()
	var down := (_p[HL] + _p[HR]) / 2.0 - _p[WA]
	var fore := down.cross(side).normalized()
	for e: Array in LEG_OF:
		var thigh := _p[e[1]] - _p[e[0]]
		var back := -thigh.dot(fore) - 0.5 * thigh.length()
		if back > 0.0:                  # (a leg goes that far behind him and no further)
			_nudge(e[1], fore * back * 0.4)
			_nudge(e[0], fore * back * -0.15)
		thigh = (_p[e[1]] - _p[e[0]]).normalized()
		var hangs := _p[e[2]] - _p[e[1]]
		var axle := thigh.cross(hangs)
		if axle.length() < 0.15 * hangs.length():
			continue
		var is_to := BodyLayer._arc(down, thigh) * side
		var off := (is_to - thigh * is_to.dot(thigh)).signed_angle_to(axle, thigh)
		if absf(off) > KNEE_OUT:
			var by := (Quaternion(thigh, (signf(off) * KNEE_OUT - off) * 0.5) * hangs - hangs) * 0.5
			_nudge(e[2], by)
			_nudge(e[3], by)
			_nudge(e[1], by * -0.2)


## His toes point ahead of his shin, not beside it nor behind it.
func _toes() -> void:
	var side := (_p[HL] - _p[HR]).normalized()
	for e: Array in LEG_OF:
		var a: int = e[2]
		var t: int = e[3]
		var shin := (_p[a] - _p[e[1]]).normalized()
		var axle := (_p[e[1]] - _p[e[0]]).normalized().cross(shin)
		var across := side.lerp(axle.normalized(), smoothstep(0.15, 0.5, axle.length()))
		across -= shin * across.dot(shin)
		if across.length_squared() < 0.04:
			continue
		across = across.normalized()
		var fore := shin.cross(across)
		var foot := _p[t] - _p[a]
		var long := foot.length()
		var out := foot.dot(across)
		var by := fore * maxf(0.0, 0.5 * long - foot.dot(fore)) - across * signf(out) * maxf(0.0, absf(out) - 0.55 * long)
		if by != Vector3.ZERO:
			_nudge(t, by * 0.5)
			_nudge(a, by * -0.2)


## His chest looks the way his hips do, or as far to a side as a back gives.
func _trunk() -> void:
	var up := (_p[NK] - (_p[HL] + _p[HR]) / 2.0).normalized()
	var low := _p[HL] - _p[HR]
	var high := _p[SL] - _p[SR]
	var off := (low - up * low.dot(up)).signed_angle_to(high - up * high.dot(up), up)
	if absf(off) <= TWISTS:
		return
	var by := (off - signf(off) * TWISTS) * 0.25
	low = (Quaternion(up, by) * low - low) * 0.5
	high = (Quaternion(up, -by) * high - high) * 0.5
	_nudge(HL, low)
	_nudge(HR, -low)
	_nudge(SL, high)
	_nudge(SR, -high)


## His arms lie beside his head, and not in it.
func _arms_off_head() -> void:
	for e: Array in [[EL, WL], [WL, FL], [ER, WR], [WR, FR]]:
		var way := _p[e[1]] - _p[e[0]]
		var t := clampf((_p[HD] - _p[e[0]]).dot(way) / maxf(way.length_squared(), 0.0001), 0.0, 1.0)
		var off := _p[e[0]] + way * t - _p[HD]
		var lack := _r[HD] + lerpf(_r[e[0]], _r[e[1]], t) - off.length()
		if lack > 0.0:
			off = off.normalized() * lack * 0.5
			_nudge(e[0], off * (1.0 - t))
			_nudge(e[1], off * t)
			_nudge(HD, off * -0.3)


## The ground, and what stands on it.
func _meets(last: bool) -> void:
	for i in _p.size():
		var r := _r[i]
		var deep := _ground[i] + r - _p[i].y
		if deep > 0.0:
			if last and _touch[i] == 0:
				_touch[i] = 1
				_thud(i, (_q[i].y - _p[i].y) / STEP)
			_out_of(i, Vector3.UP, deep)
		for m: Array in _men:
			var d := _p[i] - (m[0] as Vector3)
			if _p[i].y > m[1]:
				continue
			d.y = 0.0
			var l := d.length()
			if l < MEN + r and l > 0.01:
				_out_of(i, d / l, minf(MEN + r - l, 0.03))
		for e: Array in ([] if not _hands.is_empty() and i <= HD else lies_on):     # (whoever has hold of him lifts his back clear)
			var d := _p[i] - Geometry3D.get_closest_point_to_segment(_p[i], e[0], e[1])
			var l := d.length()
			var thick := float(e[2]) + r
			if l < thick and l > 0.001:
				_out_of(i, d / l, minf(thick - l, 0.02))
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


## A battlefield's rocks and walls, as they are drawn (Solid). Where the ground
## is under each point is looked up once a frame (_looks).
func _feels() -> void:
	var space := _solid.get_world_3d().direct_space_state
	for i in _p.size():
		if _by[_part[i]] > 0:
			_clears(space, i, i, i, 0.0)


## An arm over the edge of a table lies on it, and not in it: what is between two
## points, half of it each time.
func _feels_between() -> void:
	var space := _solid.get_world_3d().direct_space_state
	_half = 1 - _half
	for k in range(_half, _mids.size(), 2):
		if _by[_part[_p.size() + k]] > 0:
			_clears(space, _p.size() + k, _mids[k][0], _mids[k][1], _mids[k][2])


## Where each of them was last outside of everything: where it is now, or if that
## is in something already, his chest or his hip.
func _starts_out(space: PhysicsDirectSpaceState3D) -> void:
	if _mids.is_empty():
		_part.resize(_p.size())
		for n in range(PARTS.size() - 1, -1, -1):
			for i: int in PARTS[n]:
				_part[i] = n
		for e: Array in BETWEEN:
			for k in int(e[2]):
				_mids.append([e[0], e[1], (k + 1.0) / (e[2] + 1.0)])
				_part.append(_part[e[1]] if _part[e[0]] == 0 else _part[e[0]])
	for k in _p.size() + _mids.size():
		var a := k
		var at := _p[a] if k < _p.size() else Vector3.ZERO
		if k >= _p.size():
			var e: Array = _mids[k - _p.size()]
			a = e[1]
			at = _p[e[0]].lerp(_p[a], e[2])
		var from := _p[HL if a in [KL, AL, TL] else (HR if a in [KR, AR, TR] else CH)]
		_through.from = from
		_through.to = at
		if a in [HL, HR, WA, CH, NK, SL, SR] or space.intersect_ray(_through).is_empty():
			_free.append(at)
			continue
		_through.from = at           # (out of something closed nothing is in the way)
		_through.to = from
		_free.append(from if space.intersect_ray(_through).is_empty() else at)


## A point, or one that far from a to b, comes out again on the side it went in.
func _clears(space: PhysicsDirectSpaceState3D, k: int, a: int, b: int, share: float) -> void:
	var p := _p[a].lerp(_p[b], share)
	var r := lerpf(_r[a], _r[b], share)
	_through.from = _free[k]
	_through.to = p
	var hit := space.intersect_ray(_through) if p.distance_squared_to(_free[k]) > 0.000001 else {}
	if not hit.is_empty():
		var by: float = (hit.position - p).dot(hit.normal) + 0.002
		_out_of(a, hit.normal, minf(by, OUT_BY))
		if b != a:
			_out_of(b, hit.normal, minf(by, OUT_BY))
		if by > OUT_BY:
			if p.distance_squared_to(_free[k]) > 0.5:
				_free[k] = p
			return
		p += hit.normal * by
	_free[k] = p
	_ball.radius = r
	_ask.transform = Transform3D(Basis.IDENTITY, p)
	var at := space.get_rest_info(_ask)
	if at.is_empty():
		return
	var out: Vector3 = p - at.point
	var deep := r - out.length()
	if out.length() > 0.002 and deep > 0.0:
		_out_of(a, out.normalized(), minf(deep, 0.03))
		if b != a:
			_out_of(b, out.normalized(), minf(deep, 0.03))


func _looks() -> void:
	var n := _p.size()
	if _ground.size() != n:
		var feet := (_p[TL] + _p[TR]) / 2.0
		_ground.resize(n)
		_ground.fill(minf(_high_at(feet), feet.y + 0.1))
		_safe = _p.duplicate()
	if _solid == null:
		for i in n:
			_lies_at(i, _high_at(_p[i]))
		return
	var space := _solid.get_world_3d().direct_space_state
	for i in n:
		var p := _p[i]
		var g := _high_at(p)
		if not _no_deck:
			_ray.from = p + Vector3(0, 0.25, 0)
			_ray.to = p + Vector3(0, -4, 0)
			var hit := space.intersect_ray(_ray)
			if not hit.is_empty():
				g = maxf(g, hit.position.y)
		_lies_at(i, g)
	_wide.transform = Transform3D(Basis.IDENTITY, middle())
	_near = not space.intersect_shape(_wide, 1).is_empty()
	if not _near:
		_free.clear()
		return
	if _free.is_empty():
		_starts_out(space)
	_by.resize(PARTS.size())
	for k in PARTS.size():
		var room := AABB(_p[PARTS[k][0]], Vector3.ZERO)
		var thick := 0.0
		for i: int in PARTS[k]:
			room = room.expand(_p[i])
			thick = maxf(thick, _r[i])
		_ball.radius = room.size.length() / 2.0 + thick + 0.12
		_ask.transform = Transform3D(Basis.IDENTITY, room.get_center())
		_by[k] = 0 if space.intersect_shape(_ask, 1).is_empty() else 1
	for k in _free.size():
		if _by[_part[k]] == 0:
			_free[k] = _p[k] if k < n else _p[_mids[k - n][0]].lerp(_p[_mids[k - n][1]], _mids[k - n][2])


## The ground under a point. Ground that is a step higher all of a sudden (the
## side of a deck, of a trench) is a wall: back to where the point came from.
func _lies_at(i: int, g: float) -> void:
	var p := _p[i]
	if g - _ground[i] > STEEP and g - p.y > STEEP * 0.5:
		var s := _safe[i]
		_p[i] = Vector3(s.x, p.y, s.z)
		_q[i] = Vector3(s.x, _q[i].y, s.z)
		return
	_safe[i] = p
	_ground[i] = g


func _high_at(p: Vector3) -> float:
	return float(_floor.call(Vector2(p.x, p.z))) if _floor.is_valid() else 0.0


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
	if _heard < 3 and speed > 0.8 and i in HEARD:
		if _heard == 0 or secs > 0.35:
			_heard += 1
			landed.emit(_p[i], speed)


# ================================================================ his bones

## much: how much of what an arm or a leg is turned wrong about itself is put
## right now.
func _pose(sk: Skeleton3D, much := 1.0) -> void:
	var g := sk.global_transform
	var gi := g.affine_inverse()
	var gq := g.basis.get_rotation_quaternion()
	for i in _own.size():
		sk.set_bone_pose_rotation(i, _own[i].basis.get_rotation_quaternion())
	var hips := _hips()
	var chest := _chest()
	var dh := (hips * _hips0.inverse()).get_rotation_quaternion()
	var dc := (chest * _chest0.inverse()).get_rotation_quaternion()
	sk.set_bone_pose_position(0, gi * ((_p[HL] + _p[HR]) / 2.0 + hips * _hips_at))
	var qi := gq.inverse()
	for e: Array in _spine:
		var i: int = e[0]
		BodyLayer._set_global(sk, i, qi * (dh.slerp(dc, e[1]) * (_turn[i] as Quaternion)))
		if e[2]:
			sk.set_bone_pose_position(i, sk.get_bone_global_pose(sk.get_bone_parent(i)).affine_inverse() * (gi * _p[CH]))
	# His head: with his chest, and the rest of the way his neck gives.
	var nk: int = _ends[0]
	var hd: int = _ends[1]
	var by := BodyLayer._arc(dc * _neck, _p[HD] - _p[NK])
	BodyLayer._set_global(sk, nk, qi * (Quaternion.IDENTITY.slerp(by, 0.5) * dc * (_turn[nk] as Quaternion)))
	BodyLayer._set_global(sk, hd, qi * (by * dc * (_turn[hd] as Quaternion)))
	for k in [2, 3]:
		BodyLayer._set_global(sk, _ends[k], qi * (dc * (_turn[_ends[k]] as Quaternion)))
	# Arms and legs. The upper half goes on from how it was turned a frame ago, so
	# that it never flips over however he tumbles, and turns about itself until its
	# elbow or knee bends the way they do. The rest hangs on it as it did before.
	for e: Array in _limbs:
		var i: int = e[0]
		var way := (_p[e[1]] - g * sk.get_bone_global_pose(i).origin).normalized()
		if e[3] >= 0:
			var by_up := (dc * _chest_was.inverse() if e[2] else dh * _hips_was.inverse())
			_turn[i] = (BodyLayer._arc(by_up * (_way[i] as Vector3), way) * by_up * (_turn[i] as Quaternion)).normalized()
			_way[i] = way
			var low := _p[e[3]] - _p[e[1]]
			var axle := way.cross(low)
			var is_now := (_turn[i] as Quaternion) * (e[4] as Vector3)
			var off := (is_now - way * is_now.dot(way)).signed_angle_to(axle, way) if axle.length_squared() > 0.0001 else 0.0
			_turn[i] = (Quaternion(way, off * much * smoothstep(0.15, 0.45, axle.length() / maxf(low.length(), 0.01))) * (_turn[i] as Quaternion)).normalized()
		else:
			var hangs := (_turn[sk.get_bone_parent(i)] as Quaternion) * _own[i].basis.get_rotation_quaternion()
			_turn[i] = (BodyLayer._arc(hangs * (_way[i] as Vector3), way) * hangs).normalized()
		BodyLayer._set_global(sk, i, qi * (_turn[i] as Quaternion))
	_hips_was = dh
	_chest_was = dc


## Where his hips are (the world).
func middle() -> Vector3:
	if _p.is_empty():
		return rig.global_position + Vector3.UP
	return (_p[HL] + _p[HR] + _p[CH]) / 3.0


## What lies there of him, as thick lines: [from, to, how thick] (the world).
func lines() -> Array:
	if _p.is_empty():
		return []
	var out := [[(_p[HL] + _p[HR]) / 2.0, _p[NK], _r[CH]], [_p[NK], _p[HD], _r[HD]]]
	for e: Array in LEG_OF:
		out.append([_p[e[0]], _p[e[1]], _r[e[1]]])
		out.append([_p[e[1]], _p[e[2]], _r[e[1]]])
	for e: Array in [[SL, EL, WL], [SR, ER, WR]]:
		out.append([_p[e[0]], _p[e[1]], _r[e[1]]])
		out.append([_p[e[1]], _p[e[2]], _r[e[2]]])
	return out


## Which way his head lies from his hips (the world).
func headed() -> Vector3:
	return _p[HD] - (_p[HL] + _p[HR]) / 2.0 if not _p.is_empty() else Vector3.UP


# ================================================================ what he held

## What he had in his hands falls beside him; a pistol in its holster and a rifle
## on his back stay where they are. (All of them are copies: his own are put
## away as after any death.)
func _drop_guns() -> void:
	var sk := get_skeleton()
	if rig is DroidRig:
		var gun: Node3D = (rig as DroidRig)._gun
		if gun != null:
			_shown.append([gun, gun.visible])
			_drops(gun)
			gun.visible = false
		return
	var r := rig as TrooperRig
	var all: Array = []            # [node, is it in his hands, the bone it stays with else]
	if r._gun != null and r.hold == null:
		all.append([r._gun, r.slung < 0.5 and r.across < 0.5, "Pelvis" if r.sidearm else "Spine2"])
	for h: GunHold in [r.hold, r.tube]:
		if h != null:
			for g in h.guns:
				var out: bool = g.stow < 0.5 if h == r.hold else h.draw > 0.5
				all.append([g.node, out and (h != r.hold or r.across < 0.5), ("L" if g.side == "l" else "R") + "_Thigh" if h == r.hold and r.across < 0.5 else "Spine2"])
	for e: Array in all:
		var n: Node3D = e[0]
		_shown.append([n, n.visible])
		if not n.is_visible_in_tree():
			continue
		if e[1]:
			_drops(n)
		else:
			_keeps(sk, n, e[2])
	var back: Node3D = r._tube_back
	var hung := back != null and back.visible
	r._drop_guns()
	if back != null:
		_shown.append([back, hung])
		back.visible = hung


func _copy(n: Node3D) -> Node3D:
	return n.duplicate(0) as Node3D


func _keeps(sk: Skeleton3D, n: Node3D, bone: String) -> void:
	var on := BoneAttachment3D.new()
	on.bone_name = VB + bone
	sk.add_child(on)
	var c := _copy(n)
	on.add_child(c)
	c.transform = (sk.global_transform * sk.get_bone_global_pose(sk.find_bone(on.bone_name))).affine_inverse() * n.global_transform
	dropped.append(on)


## It leaves his hands and lands beside him, on its side.
func _drops(what: Node3D) -> void:
	if not what.is_visible_in_tree():
		return
	var up: Node3D = into if into != null else rig.get_parent()
	var at := what.global_transform
	var n := _copy(what)
	up.add_child(n)
	n.global_transform = at
	dropped.append(n)
	# (Out to one side of where he falls, not under him.)
	var on := _push * Vector3(1, 0, 1)
	var aside := on.normalized().cross(Vector3.UP) if on.length() > 0.1 else Vector3.RIGHT.rotated(Vector3.UP, randf() * TAU)
	var hip := rig.global_position
	var land := at.origin + on * randf_range(0.08, 0.22) + aside * randf_range(0.45, 0.75) * (1.0 if (at.origin - hip).dot(aside) + randf_range(-0.2, 0.2) > 0.0 else -1.0)
	var tilt := Vector3.UP
	if _solid != null:
		# (Not in a wall or a crate: this side of it. And on whatever slope is there.)
		_through.from = at.origin
		_through.to = land + (land - at.origin).normalized() * 0.3
		var hit := _solid.get_world_3d().direct_space_state.intersect_ray(_through)
		if not hit.is_empty():
			land = at.origin
		tilt = Vector3(_high(land - Vector3(0.3, 0, 0)) - _high(land + Vector3(0.3, 0, 0)), 0.6, _high(land - Vector3(0, 0, 0.3)) - _high(land + Vector3(0, 0, 0.3))).normalized()
	var size := at.basis.get_scale()
	var from := at.basis.get_rotation_quaternion()
	var ahead := at.basis.z.normalized()
	var yaw := atan2(ahead.x, ahead.z) + randf_range(-0.7, 0.7)
	var side := Basis(Vector3.BACK, PI / 2.0 * (1.0 if randf() < 0.5 else -1.0))
	var box := _box(n)
	var high := _high(land)
	var to := Quaternion.IDENTITY
	for turn: float in [0.0, 0.5, -0.5, 1.0, -1.0, 1.6]:
		to = (BodyLayer._arc(Vector3.UP, tilt) * (Basis(Vector3.UP, yaw + turn) * side).get_rotation_quaternion()).normalized()
		# (on the lowest of it, whatever stands out from that side)
		var low := INF
		for i in 8:
			low = minf(low, (to * (box.get_endpoint(i) * size)).dot(tilt))
		land.y = high - low / tilt.y + 0.004
		if _has_room(land, to, size, box):
			break
	var fall_for := sqrt(maxf(at.origin.y - land.y, 0.1) * 2.0 / PULL)
	var tw := n.create_tween().set_parallel()
	tw.tween_property(n, "global_position:x", land.x, fall_for)
	tw.tween_property(n, "global_position:z", land.z, fall_for)
	tw.tween_property(n, "global_position:y", land.y, fall_for).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tw.tween_method(func(k: float) -> void: n.global_basis = Basis(from.slerp(to, k)).scaled_local(size), 0.0, 1.0, fall_for)
	tw.chain().tween_callback(func() -> void: Sfx.play_from("hit_metal", up, land, -12.0, 0.1, 1.5))


## The box round all of a gun, as it is held.
static func _box(gun: Node3D) -> AABB:
	var out := AABB()
	for m: MeshInstance3D in ([gun] if gun is MeshInstance3D else []) + gun.find_children("*", "MeshInstance3D", true, false):
		if m.mesh != null and m.is_visible_in_tree():
			var b := gun.global_transform.affine_inverse() * m.global_transform * m.get_aabb()
			out = b if out.size == Vector3.ZERO else out.merge(b)
	return out


## Does it lie there without either end of it in a wall or a crate?
func _has_room(land: Vector3, to: Quaternion, size: Vector3, box: AABB) -> bool:
	if _solid == null:
		return true
	var space := _solid.get_world_3d().direct_space_state
	var mid := box.get_center()
	_through.from = land + to * (mid * size)
	for end: float in [box.position.z, box.end.z]:
		_through.to = land + to * (Vector3(mid.x, mid.y, end) * size)
		if not space.intersect_ray(_through).is_empty():
			return false
	return true


func _high(at: Vector3) -> float:
	var g := _high_at(at)
	if _solid != null:
		_ray.from = Vector3(at.x, at.y + 0.1, at.z)
		_ray.to = _ray.from + Vector3(0, -4, 0)
		var hit := _solid.get_world_3d().direct_space_state.intersect_ray(_ray)
		if not hit.is_empty():
			g = maxf(g, hit.position.y)
	return g


## Nothing of his lies there any more.
func clear_up() -> void:
	for n in dropped:
		if is_instance_valid(n):
			n.queue_free()
	dropped.clear()


## On his feet again, as if nothing had been (a new start).
func up_again() -> void:
	clear_up()
	for e: Array in _shown:
		if is_instance_valid(e[0]):
			(e[0] as Node3D).visible = e[1]
	_shown.clear()
	for m in _others:
		(m as SkeletonModifier3D).active = true
	if rig != null and rig._player != null:
		rig._dying = false
		rig._player.play()
		if rig is TrooperRig:
			(rig as TrooperRig).lies_down(0.0)
	active = false
	queue_free()
