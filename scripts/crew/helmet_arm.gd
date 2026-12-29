class_name HelmetArm
extends RefCounted
## His helmet off and under his left arm: it rests against his hip, face
## forward, his forearm down the outside of it and his hand in under its lower
## edge. It goes with him as he walks. His right hand is free, and he can
## salute with it, his fingers to his bare brow.
##
## Laid over the way he stands or walks, after everything else that poses him.
## In his own space: x to his left, y up, z ahead, metres at 1.8 m.

## The helmet: its middle, at its rim, from the middle of his hips (and from
## there out to his left until it's clear of him). How it is turned: its face out
## to his left, its crown over to him (radians).
const AT := Vector3(0.150, 0.080, 0.125)
const TURNED := Vector2(0.20, -0.10)
const CLEARS := 0.016                # metres it's off his belt, his hip and what he has there ...
const FARTHEST := 0.20               # ... and the most that puts it further out
const WITH_CHEST := 0.4              # how much it goes with his chest, and with his hips for the rest
const SETTLES := 13.0                # 1 / seconds: how quickly it is where that has it
## His left hand on it: how high up it and how far to the front his palm is, how
## far off it (less than 0: in under it), and in its space which way his fingers
## point and his palm faces.
const HAND := Vector2(0.008, 0.035)
const OFF := 0.004
const WIDE := 0.24                   # metres: a helmet wider than that flares out over his hand ...
const WIDE_ROUND := Vector2(0.7, 1.0)     # ... and for every metre more his hand goes this much further to the front, and out
const FINGERS := Vector3(-0.62, -0.50, 0.60)
const PALM := Vector3(-0.66, 0.74, -0.06)
const GRIP := 0.42
const ELBOW := Vector3(0.85, -0.50, -0.25)

## The salute: the middle of his palm from his head, which way his fingers point
## and his palm faces, and where his elbow is.
const BROW := Vector3(-0.160, 0.076, 0.060)
const ALONG := Vector3(0.86, 0.50, -0.02)
const FACES := Vector3(0.36, -0.72, -0.58)
const HAND_OF := ["title", "salute"]     # the clip that has his fingers flat and together
const HAND_AT := 1.6                 # seconds into it
const ARM_UP := Vector3(-0.95, -0.12, 0.05)
const PAST := Vector3(-0.36, 0.10, 0.30)     # on its way there his hand comes past here (from his chest)
const ELBOW_BACK := Vector3(-0.70, -0.40, -0.59)     # and his elbow starts out behind him
const WRIST := [0.45, 0.80]          # radians his hand bends off the line of his forearm: from here it's held back, and it never gets further
const UP := 0.70                     # seconds to his brow
const DOWN := 0.95                   # ... and down again
const TURNS_BACK := 14.0             # 1 / seconds: how quickly he thinks better of it
const STANDS := [0.8, 0.03]          # how straight he stands for it (CrewBody.braced), and radians his chest is out

static var _flat := {}
static var _off := {}                # what he wears -> _clears

var rig: TrooperRig
var body: CrewBody
var hat: Node3D
var w := 0.0                         # how much of his left arm is on it
var on := false                      # he has it there
var up := 0.0                        # how far his right hand is on its way to his brow
var salutes := false
var quick := 1.0
var on_feet := true                  # his back straightens with it: not on a seat
var _pace := 0.0
var _stood := false
var _out := 0.0
var _low := 0.0
var _front := 0.0
var _wide := 0.0
var _at := Transform3D.IDENTITY      # where it is (his own space)
var _was := Transform3D.IDENTITY
var _set := false


func _init(r: TrooperRig) -> void:
	rig = r


## Off his head and there it is (a scene opens like that). False: he has none.
func take() -> bool:
	if on:
		return true
	hat = rig.take_off("helmet")
	if hat == null:
		return false
	rig.add_child(hat)
	_low = CineHelmet.low(hat)
	_wide = maxf(0.0, (hat.get_meta("size") as Vector3).x - WIDE * rig.size())
	_front = HAND.y * rig.size() + _wide * WIDE_ROUND.x
	_out = _clears()
	hat = CineHelmet.lined(hat)
	rig.wear(false)
	rig.left_full = true
	on = true
	w = 1.0
	_set = false
	return true


## Back on his head, or put away somewhere.
func gone(wears := true) -> void:
	if is_instance_valid(hat):
		hat.queue_free()
	hat = null
	rig.left_full = false
	if on and wears:
		rig.wear(true)
	on = false
	w = 0.0
	salutes = false


func salute(yes := true) -> void:
	salutes = yes


## At once, his hand where it was before it. (The helmet stays.)
func over() -> void:
	salutes = false
	up = 0.0
	tick(0.0)


## Each frame before he's posed.
func tick(delta: float) -> void:
	# (told otherwise on the way, his hand slows down before it turns back)
	var pace := quick / (UP if salutes else -DOWN)
	_pace = pace if up <= 0.0 or up >= 1.0 else lerpf(_pace, pace, 1.0 - exp(-TURNS_BACK * delta))
	up = clampf(up + _pace * delta, 0.0, 1.0)
	if body != null and is_instance_valid(body) and (up > 0.0 and on_feet or _stood):
		_stood = up > 0.0 and on_feet
		var e := TrooperRig.ease(up) * float(on_feet)
		body.braced = float(STANDS[0]) * e
		body.proud = float(STANDS[1]) * e


func apply(delta: float) -> void:
	if on and is_instance_valid(hat):
		_carry(delta)
	if up > 0.0:
		_to_brow()


func _carry(delta: float) -> void:
	var k := rig.size()
	var hips := rig.hips()
	var chest := rig.chest()
	var turned := Basis(hips.basis.get_rotation_quaternion().slerp(chest.basis.get_rotation_quaternion(), WITH_CHEST))
	# (upright whatever his hips do: his hand sees to that)
	var ahead := Vector3(turned.z.x, 0.0, turned.z.z).normalized()
	var level := Basis(Vector3.UP.cross(ahead), Vector3.UP, ahead)
	turned = Basis(turned.get_rotation_quaternion().slerp(level.get_rotation_quaternion(), 0.6))
	var to := Transform3D(turned * Basis(Vector3.UP, TURNED.x) * Basis(Vector3.BACK, -TURNED.y), hips.origin + turned * (AT * k + Vector3(_out, -_low, 0.0)))
	if not _set:
		_set = true
		_at = to
	var e := 1.0 - exp(-SETTLES * clampf(delta, 0.0, 0.05))
	_at = Transform3D(Basis(_at.basis.get_rotation_quaternion().slerp(to.basis.get_rotation_quaternion(), e)), _at.origin.lerp(to.origin, e))
	hat.transform = _at
	if w <= 0.0:
		return
	var walls := CineHelmet._walls(hat)
	var high := HAND.x * k + _low
	var wall := CineHelmet._wall(walls, "l", high, _front) if not walls.is_empty() else 0.125 * k
	var g := rig.global_transform * _at
	rig.lay_hand("l", g * Vector3(wall + OFF * k + _wide * WIDE_ROUND.y, high, _front), g.basis * FINGERS, g.basis * PALM, ELBOW, GRIP, -1.0, TrooperRig.ease(w))


## How much further out he has it for what's at his belt there.
func _clears() -> float:
	var key := "%s %.2f" % [rig.outfit, rig.size()]
	if not _off.has(key):
		var sk := rig.skeleton()
		var mid := (rig.global_transform.affine_inverse() * sk.global_transform) * sk.get_bone_global_rest(rig._bone.pelvis).origin
		var at := Transform3D(Basis(Vector3.UP, TURNED.x) * Basis(Vector3.BACK, -TURNED.y), mid + AT * rig.size() + Vector3(0.0, -_low, 0.0))
		var by := WornRoom.off(WornRoom.of_him(rig, ["Pelvis", "Spine", "Spine1", "Spine2", "Spine4", "L_Thigh"]), WornRoom.of_thing(hat, at), Vector3.RIGHT)
		_off[key] = minf(by + CLEARS * rig.size(), FARTHEST)
	return _off[key]


func _to_brow() -> void:
	var k := rig.size()
	var sk := rig.skeleton()
	var i: int = rig._bone.head
	var to_rig := rig.global_transform.affine_inverse() * sk.global_transform
	var turn := (to_rig.basis * sk.get_bone_global_pose(i).basis).orthonormalized() * (to_rig.basis * sk.get_bone_global_rest(i).basis).orthonormalized().inverse()
	var g := rig.global_transform
	var b := g.basis.orthonormalized() * turn
	# Where his hand is at the top of it, and from there back to where his clip has it.
	var keep := rig._arm_as_is("r")
	rig.lay_hand("r", rig.bone_pos("head") + b * BROW * k, b * ALONG, b * FACES, ARM_UP)
	var there := ArmReach.at(rig, "r_hand")
	for j: int in keep:
		sk.set_bone_pose_rotation(j, keep[j])
	var from := ArmReach.at(rig, "r_hand")
	var e := TrooperRig.ease(up)
	var chest := rig.chest()
	var by := chest.origin + chest.basis * PAST * k
	var at := from.origin.lerp(by, e).lerp(by.lerp(there.origin, e), e)
	var rolled := ArmReach.roll(rig, "r")
	ArmReach.to(rig, "r", at, chest.basis * ELBOW_BACK.slerp(ARM_UP.normalized(), e), e)
	var turned := Basis(from.basis.get_rotation_quaternion().slerp(there.basis.get_rotation_quaternion(), TrooperRig.ease(up, 0.1, 0.95)))
	# (on its way his hand would fold back on his wrist)
	var points := (sk.get_bone_global_pose(rig._bone.r_hand).affine_inverse() * sk.get_bone_global_pose(rig._bone.r_finger).origin).normalized()
	var along := (ArmReach.at(rig, "r_hand").origin - ArmReach.at(rig, "r_fore").origin).normalized()
	var bent := (turned * points).angle_to(along)
	if bent > float(WRIST[0]):
		var room := float(WRIST[1]) - float(WRIST[0])
		var most := float(WRIST[0]) + room * (1.0 - exp((float(WRIST[0]) - bent) / room))
		turned = Basis(Quaternion.IDENTITY.slerp(BodyLayer._arc(turned * points, along), (1.0 - most / bent) * smoothstep(0.0, 0.25, up))) * turned
	ArmReach.hand(rig, "r", turned, rolled)
	var fingers := _fingers()
	for f: int in fingers:
		sk.set_bone_pose_rotation(f, sk.get_bone_pose_rotation(f).slerp(fingers[f], e))


## How each finger of that hand is turned with his hand at its highest in a salute.
func _fingers() -> Dictionary:
	var sk := rig.skeleton()
	if _flat.has(sk.get_bone_count()):
		return _flat[sk.get_bone_count()]
	var out := {}
	var a := TrooperRig.anim_lib(HAND_OF[0]).get_animation(HAND_OF[1])
	for i in a.get_track_count():
		var nm := String(a.track_get_path(i).get_concatenated_subnames())
		if a.track_get_type(i) == Animation.TYPE_ROTATION_3D and "R_Finger" in nm and sk.find_bone(nm) >= 0:
			out[sk.find_bone(nm)] = a.rotation_track_interpolate(i, HAND_AT)
	_flat[sk.get_bone_count()] = out
	return out
