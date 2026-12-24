class_name ShipStew
extends Node3D
## Stew out of his galley: the same B1 in his cook's paint (MessCook), without
## the pot to stir. He stands about, looks at whoever is talking and has a few
## gestures. A live scene keeps him in `men` like anybody else.

var droid: DroidRig
var sees := Vector3.INF          # what he turns his head to (world)
var _sk: Skeleton3D
var _player: AnimationPlayer
var _neck := -1
var _back := -1
var _look := 0.0
var _busy := 0.0


static func create() -> ShipStew:
	var c := ShipStew.new()
	c.name = "Stew"
	c.droid = DroidRig.create(false, false, false, "b1", MessCook.VARIANT)
	c.add_child(c.droid)
	c._player = c.droid.find_children("*", "AnimationPlayer", true, false).front()
	if c._player == null or not ResourceLoader.exists(MessCook.LIB):
		return c
	if c.droid._gun:
		c.droid._gun.visible = false
	c._sk = c._player.get_parent()
	c._neck = c._sk.find_bone(MessCook.BONE + "Neck1")
	c._back = c._sk.find_bone(MessCook.BONE + "Spine2")
	c._player.add_animation_library("cook", load(MessCook.LIB))
	c.droid.drive("cook/idle")
	c._player.seek(2.0, true)
	c._player.mixer_applied.connect(c._pose)
	return c


func gesture(clip: String) -> void:
	if _player != null and _player.has_animation("cook/" + clip):
		droid.drive("cook/" + clip, 1.0, 0.45)
		_busy = _player.get_animation("cook/" + clip).length - 0.5


func _process(delta: float) -> void:
	if _busy > 0.0:
		_busy -= delta
		if _busy <= 0.0:
			droid.drive("cook/idle", 1.0, 0.5)
	var want := 0.0
	if sees != Vector3.INF and is_inside_tree():
		var p := to_local(sees)
		want = clampf(atan2(p.x, p.z), -1.15, 1.15)
	_look = lerp_angle(_look, want, 1.0 - exp(-3.5 * minf(delta, 0.05)))


## His neck takes most of a look round, his back the rest.
func _pose() -> void:
	if _sk == null or not is_inside_tree() or absf(_look) < 0.005:
		return
	var up := (_sk.global_basis.orthonormalized().inverse() * Vector3.UP).normalized()
	for e in [[_back, 0.3], [_neck, 0.7]]:
		var i: int = e[0]
		if i < 0:
			continue
		var g := _sk.get_bone_global_pose(i).basis.get_rotation_quaternion()
		var over := _sk.get_bone_global_pose(_sk.get_bone_parent(i)).basis.get_rotation_quaternion()
		_sk.set_bone_pose_rotation(i, (over.inverse() * Quaternion(up, _look * float(e[1])) * g).normalized())
