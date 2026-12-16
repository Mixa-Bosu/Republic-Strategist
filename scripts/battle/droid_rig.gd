class_name DroidRig
extends Node3D
## A battle droid built from simple shapes, animated in code.
## Same states as TrooperRig so the battle can treat both alike.

enum { IDLE, RUN, AIM }

var state := IDLE
var _parts := {}
var _t := randf() * 10.0
var _recoil := 0.0
var _aim_blend := 0.0
var _run_blend := 0.0


static func create(commander: bool) -> DroidRig:
	var d := DroidRig.new()
	d._build(commander)
	return d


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
