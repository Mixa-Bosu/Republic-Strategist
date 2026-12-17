class_name DroidRig
extends Node3D
## A B1 battle droid: Casper's model (assets/models/b1_droid.glb) when it's
## there, else one built from simple shapes. Animated in code.
## Same states as TrooperRig so the battle can treat both alike.

enum { IDLE, RUN, AIM }

var state := IDLE
var _parts := {}
var _t := randf() * 10.0
var _recoil := 0.0
var _aim_blend := 0.0
var _run_blend := 0.0


const MODELS := ["res://assets/models/b1_droid.glb", "res://assets/models/b1_droid.gltf"]
const HEIGHT := 1.91
const MODEL_TURN := 0.0   # degrees to spin the model if it faces the wrong way

var _body: Node3D        # the model, when there is one


static func create(commander: bool, hutt: bool = false, pirate: bool = false) -> DroidRig:
	var d := DroidRig.new()
	if not d._build_model(commander):
		d._build(commander)
	if hutt or pirate:
		# Hutt cartel muscle wears purple, pirates rust orange.
		var tint := StandardMaterial3D.new()
		tint.albedo_color = Color(0.64, 0.42, 0.84, 0.45) if hutt else Color(0.8, 0.4, 0.2, 0.5)
		tint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		tint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		for m in d.find_children("*", "MeshInstance3D", true, false):
			m.material_overlay = tint
	return d


## The model file holds two droids side by side: keep the first one.
func _build_model(commander: bool) -> bool:
	var model := Models.load_model(MODELS)
	if model == null:
		return false
	var meshes := model.find_children("*", "MeshInstance3D", true, false)
	for i in range(1, meshes.size()):
		meshes[i].queue_free()
	if meshes.is_empty():
		return false
	var keep: MeshInstance3D = meshes[0]
	# Measure just that droid, in model space.
	var xf := Transform3D.IDENTITY
	var n: Node = keep
	var chain := []
	while n != model:
		chain.push_front(n)
		n = n.get_parent()
	for c in chain:
		xf = xf * c.transform
	var box: AABB = xf * keep.mesh.get_aabb()
	var k := HEIGHT / box.size.y
	var turn := Node3D.new()
	turn.rotation_degrees.y = MODEL_TURN
	add_child(turn)
	_body = Node3D.new()
	turn.add_child(_body)
	model.scale = Vector3.ONE * k
	model.position = Vector3(-box.get_center().x * k, -box.position.y * k, -box.get_center().z * k)
	_body.add_child(model)
	# E-5 blaster in the right hand (the model's arms hang at its sides).
	var gun := Node3D.new()
	gun.position = Vector3(-0.27, 0.84, 0.12)
	_body.add_child(gun)
	for part in [[Vector3(0.05, 0.07, 0.5), Vector3(0, 0, 0.05)], [Vector3(0.03, 0.1, 0.05), Vector3(0, -0.06, -0.08)]]:
		var gm := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = part[0]
		gm.mesh = bm
		gm.position = part[1]
		gm.material_override = Models.mat(Color("2a2621"), 0.5, 0.5)
		gun.add_child(gm)
	if commander:
		# OOM command droids wear yellow markings.
		var tint := StandardMaterial3D.new()
		tint.albedo_color = Color(0.95, 0.75, 0.2, 0.35)
		tint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		tint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		keep.material_overlay = tint
	return true


func _build(commander: bool) -> void:
	var tan := Color("c9a46a") if not commander else Color("8a8f99")
	var dark := Color("6e5a3c") if not commander else Color("3e434b")
	var body := Models.mat(tan, 0.2, 0.7)
	var joint := Models.mat(dark, 0.3, 0.6)
	# pivot name -> [parent, pivot position]
	var pivots := {
		"hips": [null, Vector3(0, 1.0, 0)],
		"torso": ["hips", Vector3(0, 0.05, 0)],
		"head": ["torso", Vector3(0, 0.62, 0.08)],
		"l_leg": ["hips", Vector3(0.1, 0, 0)],
		"r_leg": ["hips", Vector3(-0.1, 0, 0)],
		"l_shin": ["l_leg", Vector3(0, -0.5, 0)],
		"r_shin": ["r_leg", Vector3(0, -0.5, 0)],
		"l_arm": ["torso", Vector3(0.22, 0.5, 0)],
		"r_arm": ["torso", Vector3(-0.22, 0.5, 0)],
	}
	for key in pivots:
		var n := Node3D.new()
		n.position = pivots[key][1]
		var parent: Node3D = self if pivots[key][0] == null else _parts[pivots[key][0]]
		parent.add_child(n)
		_parts[key] = n
	# [pivot, size, offset, material]
	var boxes := [
		["torso", Vector3(0.34, 0.36, 0.22), Vector3(0, 0.35, 0), body],
		["torso", Vector3(0.08, 0.2, 0.08), Vector3(0, 0.12, 0), joint],
		["head", Vector3(0.12, 0.1, 0.36), Vector3(0, 0.02, 0.12), body],
		["head", Vector3(0.06, 0.06, 0.06), Vector3(0, 0.0, -0.05), joint],
		["l_leg", Vector3(0.06, 0.5, 0.06), Vector3(0, -0.25, 0), body],
		["r_leg", Vector3(0.06, 0.5, 0.06), Vector3(0, -0.25, 0), body],
		["l_shin", Vector3(0.06, 0.48, 0.06), Vector3(0, -0.24, 0), body],
		["r_shin", Vector3(0.06, 0.48, 0.06), Vector3(0, -0.24, 0), body],
		["l_shin", Vector3(0.1, 0.04, 0.18), Vector3(0, -0.48, 0.04), joint],
		["r_shin", Vector3(0.1, 0.04, 0.18), Vector3(0, -0.48, 0.04), joint],
		["l_arm", Vector3(0.05, 0.55, 0.05), Vector3(0, -0.27, 0), body],
		["r_arm", Vector3(0.05, 0.55, 0.05), Vector3(0, -0.27, 0), body],
		["r_arm", Vector3(0.05, 0.08, 0.4), Vector3(0, -0.55, 0.12), joint],  # blaster
	]
	for b in boxes:
		var m := MeshInstance3D.new()
		var mesh := BoxMesh.new()
		mesh.size = b[1]
		m.mesh = mesh
		m.position = b[2]
		m.material_override = b[3]
		_parts[b[0]].add_child(m)


func recoil() -> void:
	_recoil = 1.0


func _process(delta: float) -> void:
	_t += delta
	_recoil = move_toward(_recoil, 0.0, delta * 6.0)
	_aim_blend = move_toward(_aim_blend, 1.0 if state == AIM else 0.0, delta * 5.0)
	_run_blend = move_toward(_run_blend, 1.0 if state == RUN else 0.0, delta * 6.0)
	if _body != null:
		_animate_model()
		return
	var run := _t * 10.0
	var sw := sin(run) * _run_blend
	_parts.l_leg.rotation.x = -sw * 0.6
	_parts.r_leg.rotation.x = sw * 0.6
	_parts.l_shin.rotation.x = maxf(0.0, cos(run)) * 0.8 * _run_blend
	_parts.r_shin.rotation.x = maxf(0.0, -cos(run)) * 0.8 * _run_blend
	_parts.hips.position.y = 1.0 + absf(sin(run)) * 0.05 * _run_blend
	_parts.torso.rotation.x = 0.15 * _run_blend + sin(_t * 1.7) * 0.02
	_parts.head.rotation.y = sin(_t * 0.9) * 0.15 * (1.0 - _aim_blend)
	_parts.l_arm.rotation.x = lerpf(sw * 0.5, -1.2, _aim_blend)
	_parts.r_arm.rotation.x = lerpf(-sw * 0.5, -1.45, _aim_blend) + _recoil * 0.3


## The model is one solid piece, so it moves as a whole: a stiff, clattering
## droid march (rock side to side with little hops), a lean into the aim and
## a kick when it fires.
func _animate_model() -> void:
	var run := _t * 9.0
	var march := _run_blend
	_body.position.y = absf(sin(run)) * 0.06 * march
	_body.rotation.z = sin(run) * 0.07 * march
	_body.rotation.x = 0.12 * march + 0.08 * _aim_blend - _recoil * 0.08 + sin(_t * 1.7) * 0.01
	_body.rotation.y = sin(_t * 0.7) * 0.05 * (1.0 - _aim_blend) * (1.0 - march)
	_body.position.z = -_recoil * 0.05
