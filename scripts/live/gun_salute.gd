extends RefCounted
## A man with a rifle in his hands salutes ([clip id life/salute], LiveMan.once).
## (Casper, Dec 28: "when they salute they salute with their guns to their
## head".) His right hand lets go of the grip, goes up to his helmet and comes
## back to it. The rifle stays in his left hand, which keeps the hold it had:
## without the other one its butt sinks and its muzzle comes up before his
## left shoulder. His boots and his back are those of any salute.
##
## All of it is laid over the way he holds the rifle at that moment and starts
## and ends exactly there, whatever that is: nothing jumps.

const SALUTE := "life/salute"
const LIB := "at_arms"         # the same salute with both hands on the rifle, made here
const TOP := 1.0               # seconds into the clip: his hand is at his helmet
## Where his left fist has the rifle then, from between his shoulders (x to his
## left, y up, z ahead), which way it points, and which way its sights are.
const HOLDS := Vector3(0.125, -0.075, 0.265)
const POINTS := Vector3(0.50, 0.85, 0.10)
const SIGHTS := Vector3(-0.80, 0.50, 0.33)
## Seconds: the rifle goes over, his right hand leaves it and gets there, and
## the same on the way back.
const OVER := [0.0, 0.6]
const UP := [0.10, 0.76]
const DOWN := [1.70, 2.36]
const BACK := [1.80, 2.44]
const AROUND := Vector3(-0.13, -0.02, 0.07)     # how far out to his side it goes on its way: not past his throat

static var _made: AnimationLibrary
static var _arm := {}          # skeleton bone name -> how it is turned at the top of a salute

var m: LiveMan
var t := INF
var quick := 1.0
var _hand := Transform3D.IDENTITY   # his right hand from his head, saluting (the skeleton's space)
var _ready := false


func _init(who: LiveMan) -> void:
	m = who


func busy() -> bool:
	return t < float(BACK[1])


## False: not with that in his hands.
func go(pace: float) -> bool:
	var rig := m.man
	if rig == null or m.body == null or rig._gun_side != "r" or not rig.has_clip(SALUTE):
		return false
	if not _ready:
		_learn()
	if busy():
		return true
	t = 0.0
	quick = pace * randf_range(0.95, 1.06)      # (two of them aren't one man)
	if m.doing != LiveMan.GO:
		var c := _with_both_hands("gest/idle_rifle" if m.clip == "gest/idle_rifle" else "rifle_idle")
		if c != "":
			rig.gesture(c, 0.3, quick)
	return true


## He's got to be somewhere: down with it.
func hurry() -> void:
	if t < float(UP[1]):
		t = float(BACK[1]) - t      # (back the way he came)
	elif t < float(DOWN[0]):
		t = DOWN[0]


## His salute with the arms of a man who has his rifle in both hands.
func _with_both_hands(stands: String) -> String:
	var rig := m.man
	if _made == null:
		_made = AnimationLibrary.new()
	var c := stands.replace("/", "_")
	if not _made.has_animation(c):
		if not rig.has_clip(stands):
			return ""
		var a: Animation = rig._player.get_animation(SALUTE).duplicate(true)
		var b := rig._player.get_animation(stands)
		for i in a.get_track_count():
			if a.track_get_type(i) != Animation.TYPE_ROTATION_3D:
				continue
			var nm := _bone(a, i)
			if not ("Clavicle" in nm or rig._on_an_arm(rig.skeleton().find_bone(nm))):
				continue
			var from := b.find_track(b.track_get_path(_track(b, nm)), Animation.TYPE_ROTATION_3D) if _track(b, nm) >= 0 else -1
			if from < 0:
				continue
			while a.track_get_key_count(i) > 0:
				a.track_remove_key(i, 0)
			a.rotation_track_insert_key(i, 0.0, b.rotation_track_interpolate(from, 0.0))
		_made.add_animation(c, a)
	if not rig._player.has_animation_library(LIB):
		rig._player.add_animation_library(LIB, _made)
	return LIB + "/" + c


static func _bone(a: Animation, i: int) -> String:
	return String(a.track_get_path(i).get_concatenated_subnames())


static func _track(a: Animation, nm: String) -> int:
	for i in a.get_track_count():
		if a.track_get_type(i) == Animation.TYPE_ROTATION_3D and _bone(a, i) == nm:
			return i
	return -1


## How his right arm is when he salutes, and where that has his hand.
func _learn() -> void:
	_ready = true
	var rig := m.man
	var sk := rig.skeleton()
	var a := rig._player.get_animation(SALUTE)
	if _arm.is_empty():
		for i in a.get_track_count():
			if a.track_get_type(i) == Animation.TYPE_ROTATION_3D:
				_arm[_bone(a, i)] = a.rotation_track_interpolate(i, TOP)
	var at := func(bone: int) -> Transform3D:
		var x := Transform3D.IDENTITY
		while bone >= 0:
			var own := sk.get_bone_rest(bone)
			if _arm.has(sk.get_bone_name(bone)):
				own.basis = Basis(_arm[sk.get_bone_name(bone)] as Quaternion)
			x = Transform3D(own.basis.orthonormalized(), own.origin) * x
			bone = sk.get_bone_parent(bone)
		return x
	_hand = (at.call(rig._bone.head) as Transform3D).affine_inverse() * (at.call(rig._bone.r_hand) as Transform3D)


## After everything else that poses him.
func apply(delta: float) -> void:
	var rig := m.man
	var gun := rig.gun_node()
	if gun == null or not gun.visible or rig.slung > 0.5:
		t = INF
		return
	t += delta * quick
	if m.doing == LiveMan.GO and m.speed > 0.6:
		hurry()
	if not busy():
		return
	var sk := rig.skeleton()
	var to_rig := rig.global_transform.affine_inverse() * sk.global_transform
	var to_sk := to_rig.affine_inverse()
	var turned := to_rig.basis.orthonormalized()
	var was := gun.transform
	var big := was.basis.get_scale()
	was.basis = was.basis.orthonormalized()
	var hold := {}                              # his hands, in the rifle's space
	for s: String in ["l", "r"]:
		var h := sk.get_bone_global_pose(rig._bone[s + "_hand"])
		hold[s] = was.affine_inverse() * Transform3D(turned * h.basis.orthonormalized(), to_rig * h.origin)
	var fist := was.affine_inverse() * rig.fist("l")
	# The rifle, about the hand that has it.
	var over := TrooperRig.ease(t, OVER[0], OVER[1]) * (1.0 - TrooperRig.ease(t, BACK[0], BACK[1]))
	var chest := rig.chest()
	var ahead := chest.basis * Vector3.BACK
	var facing := Basis(Vector3.UP, atan2(ahead.x, ahead.z))
	var lies := Basis.looking_at(facing * POINTS, facing * SIGHTS)
	var now := Transform3D(Basis(was.basis.get_rotation_quaternion().slerp(lies.get_rotation_quaternion(), over)), Vector3.ZERO)
	now.origin = (was * fist).lerp(chest.origin + facing * HOLDS * rig.size(), over) - now.basis * fist
	rig.gun_put(Transform3D(now.basis.scaled_local(big), now.origin))
	_put(sk, "l", now * (hold.l as Transform3D), to_sk, turned)
	# And the other one: up to his helmet.
	var u := TrooperRig.ease(t, UP[0], UP[1]) * (1.0 - TrooperRig.ease(t, DOWN[0], DOWN[1]))
	var on: Transform3D = now * (hold.r as Transform3D)
	if u <= 0.001:
		_put(sk, "r", on, to_sk, turned)
		return
	var hi: int = rig._bone.r_hand
	var keep := {}
	for i in sk.get_bone_count():
		var nm := sk.get_bone_name(i)
		if "_R_" in nm and _arm.has(nm) and ("Clavicle" in nm or rig._on_an_arm(i)):
			keep[i] = sk.get_bone_pose_rotation(i)
	var opens := smoothstep(0.0, 0.4, u)
	var from := sk.get_bone_global_pose(hi).origin
	for i in keep:
		sk.set_bone_pose_rotation(i, _arm[sk.get_bone_name(i)])
	var high := sk.get_bone_global_pose(hi).origin
	for i in keep:
		var w := opens if "Finger" in sk.get_bone_name(i) else u
		sk.set_bone_pose_rotation(i, (keep[i] as Quaternion).slerp(_arm[sk.get_bone_name(i)], w))
	var head := sk.get_bone_global_pose(rig._bone.head)
	var top := Transform3D(head.basis.orthonormalized(), head.origin) * _hand
	var at := sk.get_bone_global_pose(hi).origin + (to_sk * on.origin - from).lerp(top.origin - high, u) + to_sk.basis * (facing * AROUND * rig.size() * sin(PI * u))
	BodyLayer.arm_to(sk, rig._bone.r_upper, rig._bone.r_fore, hi, at, false)
	# (on the way his hand goes along with his forearm, his wrist nearly
	# straight: turned by itself from the grip to the helmet it hangs off it)
	var goes := sk.get_bone_global_pose(hi).basis.get_rotation_quaternion()
	var wrist := sk.get_bone_global_pose(hi).origin
	var along := BodyLayer._arc(sk.get_bone_global_pose(rig._bone.r_finger).origin - wrist, wrist - sk.get_bone_global_pose(rig._bone.r_fore).origin)
	goes = Quaternion.IDENTITY.slerp(along, 0.75 * sin(PI * u)) * goes
	goes = goes.slerp((turned.inverse() * on.basis).get_rotation_quaternion(), 1.0 - smoothstep(0.0, 0.3, u))
	BodyLayer._set_global(sk, hi, goes.slerp(top.basis.get_rotation_quaternion(), smoothstep(0.65, 1.0, u)))


## A hand where the rifle has it (`at`: his own space).
func _put(sk: Skeleton3D, s: String, at: Transform3D, to_sk: Transform3D, turned: Basis) -> void:
	var b: Dictionary = m.man._bone
	BodyLayer.arm_to(sk, b[s + "_upper"], b[s + "_fore"], b[s + "_hand"], to_sk * at.origin, false)
	BodyLayer._set_global(sk, b[s + "_hand"], (turned.inverse() * at.basis).get_rotation_quaternion())
