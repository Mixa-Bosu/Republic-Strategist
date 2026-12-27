class_name VetFlatHelper
extends Node3D
## The droid that came with the flat: squat, on two short tracks, one arm with a
## cloth over it, and one that fell off years ago. It has stood in its corner
## since there was nobody to keep house for. Its eye still goes with whoever is
## in the room, a little late.

const Room := preload("res://scripts/veteran/vet_flat_room.gd")
const S := preload("res://scripts/veteran/vet_flat_shapes.gd")

var head: Node3D
var eye: MeshInstance3D
var off := false               ## nobody home
var _mat: StandardMaterial3D
var _yaw := 0.0
var _to := 0.0
var _nod := 0.0
var _wait := 2.0
var _t := 0.0


static func make(up: Node3D, at: Vector3, yaw: float, dead: bool) -> VetFlatHelper:
	var n := VetFlatHelper.new()
	n.name = "Helper"
	n.off = dead
	up.add_child(n)
	n.position = at
	n.rotation_degrees.y = yaw
	n._build()
	return n


func _build() -> void:
	var skin := Room.paint("8d7f63", 0.7, 0.85, 0.45, 0.15, 0.2)
	var dark := Room.paint(Room.DARK, 1.0, 0.6, 0.5, 0.2, 0.0)
	var tin := Room.steel("6d6a62", 0.7)
	var red := Room.paint(Room.RUST, 0.7, 0.8, 0.5, 0.1, 0.1)
	var b := Node3D.new()
	add_child(b)
	for s in [-1.0, 1.0]:
		S.pillow(b, Vector3(0.10, 0.17, 0.40), 0.075, dark, Vector3(s * 0.165, 0.086, 0))
		for z in [-0.10, 0.0, 0.10]:
			S.lathe(b, [[0.0, 0.008], [0.040, 0.006], [0.040, -0.004]], tin, Vector3(s * 0.214, 0.085, z), 14).rotation_degrees.z = -90.0 * s
	S.lathe(b, [[0.0, 0.56], [0.10, 0.558], [0.165, 0.535], [0.195, 0.49], [0.205, 0.30], [0.190, 0.16], [0.14, 0.12], [0.0, 0.12]], skin, Vector3.ZERO, 32)
	S.hoop(b, 0.202, 0.008, red, Vector3(0, 0.455, 0), Vector3.ZERO, 32)
	S.hoop(b, 0.204, 0.006, tin, Vector3(0, 0.215, 0), Vector3.ZERO, 32)
	# its front: a flap for the dust, and a grille it talks through
	S.plate(b, 0.17, 0.11, 0.022, 0.025, 0.006, red, Vector3(0, 0.305, 0.190), Vector3(2, 0, 0))
	S.pillow(b, Vector3(0.07, 0.014, 0.014), 0.006, tin, Vector3(0, 0.33, 0.219))
	for i in 4:
		S.pillow(b, Vector3(0.10, 0.007, 0.012), 0.003, dark, Vector3(0, 0.395 + i * 0.015, 0.202), Vector3.ZERO, 1)
	# its arm, and the cloth on it
	var j := Vector3(0.200, 0.43, 0.02)
	VetKit.ball(b, j, 0.042, tin, 14)
	S.tube(b, [j, Vector3(0.275, 0.36, 0.03), Vector3(0.265, 0.34, 0.20)], Vector3.RIGHT, 0.016, tin, 0.05)
	for s in [-1.0, 1.0]:
		S.pillow(b, Vector3(0.010, 0.022, 0.07), 0.004, dark, Vector3(0.265 + s * 0.020, 0.342, 0.235), Vector3(0, s * -9, 0), 1)
	var cloth := Room.paint("a39a83", 0.35, 0.7, 0.95, 0.0, 0.0)
	S.pillow(b, Vector3(0.062, 0.012, 0.13), 0.005, cloth, Vector3(0.268, 0.366, 0.115))
	for s in [-1.0, 1.0]:
		S.pillow(b, Vector3(0.010, 0.17 + 0.03 * s, 0.128), 0.004, cloth, Vector3(0.268 + s * 0.029, 0.285 - 0.015 * s, 0.115), Vector3(0, 0, s * 4))
	# (and where the other one was)
	S.lathe(b, [[0.0, 0.004], [0.026, 0.014], [0.040, 0.012], [0.040, 0.0]], dark, Vector3(-0.192, 0.43, 0.02), 16).rotation_degrees.z = 90
	S.lathe(b, [[0.065, 0.575], [0.060, 0.545]], dark, Vector3.ZERO, 20)
	VetKit.weld(b)
	head = Node3D.new()
	add_child(head)
	head.position.y = 0.575
	S.lathe(head, [[0.0, 0.120], [0.07, 0.112], [0.125, 0.085], [0.150, 0.045], [0.152, 0.018], [0.135, 0.002], [0.0, 0.0]], skin, Vector3.ZERO, 32)
	S.hoop(head, 0.150, 0.006, red, Vector3(0, 0.020, 0), Vector3.ZERO, 32)
	S.lathe(head, [[0.0, 0.030], [0.036, 0.030], [0.040, 0.042], [0.050, 0.035], [0.050, 0.0]], dark, Vector3(0.025, 0.058, 0.110), 22).rotation_degrees.x = 90
	S.lathe(head, [[0.0, 0.024], [0.015, 0.022], [0.015, 0.0]], dark, Vector3(-0.055, 0.050, 0.122), 12).rotation_degrees.x = 90
	VetKit.rod(head, Vector3(-0.07, 0.10, -0.04), Vector3(-0.085, 0.24, -0.06), 0.003, tin)
	VetKit.weld(head)
	_mat = StandardMaterial3D.new()
	_mat.albedo_color = Color(0.03, 0.03, 0.03)
	_mat.emission_enabled = true
	_mat.emission = Color("ffb45a")
	_mat.emission_energy_multiplier = 0.0 if off else 0.9
	_mat.roughness = 0.2
	eye = VetKit.ball(head, Vector3(0.025, 0.058, 0.132), 0.030, _mat, 14)
	eye.scale.z = 0.5
	eye.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if off:
		head.rotation = Vector3(0.30, -0.35, 0.05)


## who: where the one is that it looks at (in its place's space).
func tick(delta: float, who: Vector3) -> void:
	_t += delta
	if off:
		return
	_wait -= delta
	if _wait <= 0.0:
		_wait = randf_range(1.4, 4.5)
		var d := who - position
		var y := wrapf(atan2(d.x, d.z) - rotation.y, -PI, PI)
		if absf(y - _to) > 0.12:
			_to = clampf(y, -1.9, 1.9)
			_nod = clampf(-(d.y - 0.62) / maxf(0.6, Vector2(d.x, d.z).length()) * 0.55, -0.30, 0.1)
	# (in small steps: the gears are worn)
	var speed := 1.5 if fmod(_t, 0.42) < 0.27 else 0.15
	_yaw = move_toward(_yaw, _to, delta * speed)
	head.rotation = Vector3(move_toward(head.rotation.x, _nod, delta * 0.4), _yaw, 0)
	_mat.emission_energy_multiplier = 0.9 * (0.12 if fmod(_t + 0.6, 5.3) < 0.14 else 1.0) * (0.92 + 0.08 * sin(_t * 23.0))
