class_name RunMarcher
extends DroidRig
## A B1 of the army on the plain that comes close enough to be looked at. It plays
## the clips its kind has for the ranks (tools/bake_march.gd): on the march with
## its blaster across its body or on its back, at a jog, folded on the ground and
## up out of that. Each clip has the blaster too, which hangs from its chest.
##
##   var r := RunMarcher.made()
##   r.at("across", 0.4)        there it is, that far into the clip (seconds)
##   r.on = place.top           its feet go where the ground is

const MOVES := "res://assets/anims/droid_march.res"

var on := Callable()             ## (x, z) -> how high the ground is there
var _is := ""
var _tread: Tread


static func made(variant := "") -> RunMarcher:
	var r := RunMarcher.new()
	r._build_rigged("b1", false, variant)
	r._falls_in()
	return r


func _falls_in() -> void:
	body.active = false
	body.queue_free()
	body = null
	var chest := BoneAttachment3D.new()
	chest.name = "Held"
	_sk.add_child(chest)
	chest.bone_name = BodyLayer.VB + "Spine4"
	remove_child(_gun)
	_gun.name = "E5"
	chest.add_child(_gun)
	var size := 1.0
	var n: Node3D = _sk
	while n != self:
		size *= n.transform.basis.get_scale().x
		n = n.get_parent()
	_gun.scale = Vector3.ONE / size
	_player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	_player.add_animation_library("march", _lib(MOVES))
	_tread = Tread.new()
	_tread.of = self
	_sk.add_child(_tread)
	at("across", 0.0)


func at(clip: String, t: float) -> void:
	if _is != clip:
		_is = clip
		_player.play("march/" + clip)
	_player.seek(t, true)


## (Whoever has it in his ranks moves it: there is nothing it does by itself.)
func _process(_delta: float) -> void:
	pass


## Its feet on ground that isn't flat: each goes as much higher or lower as the
## ground under it is, and lies along it; its hips come down with the lower one.
class Tread:
	extends SkeletonModifier3D

	const SEEN := 26.0           # metres from the camera: further off nobody sees it
	const MOST := 0.28

	var of: RunMarcher
	var _legs: Array[Boots.One] = []

	func _process_modification_with_delta(_delta: float) -> void:
		if not of.on.is_valid():
			return
		var sk := get_skeleton()
		var here := of.global_transform
		var cam := of.get_viewport().get_camera_3d()
		if cam != null and cam.global_position.distance_squared_to(here.origin) > SEEN * SEEN:
			return
		if _legs.is_empty():
			for s: String in ["L", "R"]:
				_legs.append(Boots.leg(sk, here.affine_inverse() * sk.global_transform, s))
		var world := sk.global_transform
		var inv := world.affine_inverse()
		var up := inv.basis * Vector3.UP
		var ahead := here.basis.z.normalized()
		var feet: Array[Transform3D] = []
		var high := [0.0, 0.0]
		var tips := [0.0, 0.0]
		for i in 2:
			var f := sk.get_bone_global_pose(_legs[i].foot)
			feet.append(f)
			var p := world * f.origin
			var heel := float(of.on.call(p.x - ahead.x * 0.06, p.z - ahead.z * 0.06))
			var toe := float(of.on.call(p.x + ahead.x * 0.14, p.z + ahead.z * 0.14))
			high[i] = clampf(heel * 0.6 + toe * 0.4 - here.origin.y, -MOST, MOST)
			var flat := 1.0 - smoothstep(0.02, 0.14, p.y - here.origin.y - _legs[i].rest_foot)
			tips[i] = clampf(atan2(toe - heel, 0.20), -0.4, 0.4) * flat
		if absf(high[0]) + absf(high[1]) < 0.006:
			return
		var hips := sk.get_bone_parent(_legs[0].thigh)
		sk.set_bone_pose_position(hips, sk.get_bone_pose_position(hips) + up * minf(minf(high[0], high[1]), 0.10))
		var side := (inv.basis * here.basis.x).normalized()
		for i in 2:
			var lies := Quaternion(side, -float(tips[i])) * feet[i].basis.get_rotation_quaternion()
			Boots.set_foot(sk, _legs[i], feet[i].origin + up * float(high[i]), lies, world, here)
