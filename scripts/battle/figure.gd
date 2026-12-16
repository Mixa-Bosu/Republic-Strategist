class_name Figure
extends RefCounted
## Simple jointed figures for characters without a 3D model yet:
## clones (if your model is missing), the Jedi Kaela Venn and you, the officer.
## Swap in real models later; these just keep the game playable.

const LOOKS := {
	"": {"body": "e6e6e2", "legs": "e6e6e2", "head": "e6e6e2", "accent": "e9b824"},
	"jedi": {"body": "6b4a32", "legs": "4a3424", "head": "3fb8a8", "accent": "d9c7a0"},     # Twi'lek, Jedi robes
	"officer": {"body": "5a6270", "legs": "3c424c", "head": "c9a58a", "accent": "aeb6c2"},  # grey uniform, metal arm
}


static func build(look: String, height: float, team: Color) -> Node3D:
	var c: Dictionary = LOOKS.get(look, LOOKS[""])
	var root := Node3D.new()
	var k := height / 1.8
	var body := Models.mat(Color(c.body), 0.1, 0.7)
	var legs := Models.mat(Color(c.legs), 0.1, 0.7)
	var skin := Models.mat(Color(c.head), 0.0, 0.6)
	var accent := Models.mat(Color(c.accent), 0.6, 0.35)
	var pivots := {
		"hips": [null, Vector3(0, 0.95, 0)],
		"torso": ["hips", Vector3(0, 0.0, 0)],
		"head": ["torso", Vector3(0, 0.62, 0)],
		"l_leg": ["hips", Vector3(0.11, 0, 0)],
		"r_leg": ["hips", Vector3(-0.11, 0, 0)],
		"l_shin": ["l_leg", Vector3(0, -0.46, 0)],
		"r_shin": ["r_leg", Vector3(0, -0.46, 0)],
		"l_arm": ["torso", Vector3(0.25, 0.52, 0)],
		"r_arm": ["torso", Vector3(-0.25, 0.52, 0)],
	}
	var parts := {}
	for key in pivots:
		var n := Node3D.new()
		n.name = key
		n.position = pivots[key][1]
		(root if pivots[key][0] == null else parts[pivots[key][0]]).add_child(n)
		parts[key] = n
	# [pivot, mesh, size, offset, material]
	var shapes := [
		["torso", "box", Vector3(0.42, 0.6, 0.24), Vector3(0, 0.3, 0), body],
		["head", "sphere", Vector3(0.22, 0.25, 0.23), Vector3(0, 0.14, 0), skin],
		["l_leg", "box", Vector3(0.15, 0.46, 0.17), Vector3(0, -0.23, 0), legs],
		["r_leg", "box", Vector3(0.15, 0.46, 0.17), Vector3(0, -0.23, 0), legs],
		["l_shin", "box", Vector3(0.13, 0.46, 0.15), Vector3(0, -0.23, 0), legs],
		["r_shin", "box", Vector3(0.13, 0.46, 0.15), Vector3(0, -0.23, 0), legs],
		["l_arm", "box", Vector3(0.11, 0.56, 0.12), Vector3(0, -0.28, 0), body],
		["r_arm", "box", Vector3(0.11, 0.56, 0.12), Vector3(0, -0.28, 0), accent if look == "officer" else body],
	]
	match look:
		"jedi":
			# Lekku (head-tails) and a robe skirt.
			shapes.append(["head", "box", Vector3(0.08, 0.42, 0.08), Vector3(0.08, -0.12, -0.1), skin])
			shapes.append(["head", "box", Vector3(0.08, 0.36, 0.08), Vector3(-0.08, -0.1, -0.1), skin])
			shapes.append(["torso", "box", Vector3(0.5, 0.42, 0.3), Vector3(0, -0.12, 0), legs])
			shapes.append(["torso", "box", Vector3(0.44, 0.06, 0.26), Vector3(0, 0.02, 0), Models.mat(Color(c.accent), 0.0, 0.8)])
		"officer":
			shapes.append(["head", "box", Vector3(0.26, 0.08, 0.27), Vector3(0, 0.27, 0.0), legs])          # cap
			shapes.append(["head", "box", Vector3(0.05, 0.05, 0.02), Vector3(0.06, 0.16, 0.115), Models.glow(Color("ff4a2a"), 1.0)])  # cyber eye
			shapes.append(["torso", "box", Vector3(0.12, 0.08, 0.02), Vector3(-0.12, 0.45, 0.125), Models.mat(Color("d64545"), 0.2, 0.5)])  # rank plaque
		_:
			shapes.append(["head", "box", Vector3(0.18, 0.04, 0.03), Vector3(0, 0.15, 0.11), Models.mat(Color("0d0f14"), 0.0, 0.2)])  # visor
	for sh in shapes:
		var m := MeshInstance3D.new()
		var mesh: PrimitiveMesh
		if sh[1] == "sphere":
			mesh = SphereMesh.new()
			mesh.radius = 0.5
			mesh.height = 1.0
		else:
			mesh = BoxMesh.new()
		m.mesh = mesh
		m.scale = sh[2]
		m.position = sh[3]
		m.material_override = sh[4]
		parts[sh[0]].add_child(m)
	# Weapon in the right hand.
	var hand := Node3D.new()
	hand.name = "weapon"
	hand.position = Vector3(0, -0.56, 0.05)
	parts.r_arm.add_child(hand)
	if look == "jedi":
		var hilt := MeshInstance3D.new()
		hilt.mesh = BoxMesh.new()
		hilt.scale = Vector3(0.04, 0.04, 0.22)
		hilt.material_override = Models.mat(Color("b8bcc4"), 0.8, 0.3)
		hand.add_child(hilt)
		var blade := MeshInstance3D.new()
		var cap := CapsuleMesh.new()
		cap.radius = 0.025
		cap.height = 1.0
		blade.mesh = cap
		blade.rotation_degrees.x = 90
		blade.position = Vector3(0, 0, 0.6)
		var glow := Models.glow(Color("5fe36a"), 1.0)
		glow.emission_energy_multiplier = 5.0
		blade.material_override = glow
		hand.add_child(blade)
		var light := OmniLight3D.new()
		light.light_color = Color("5fe36a")
		light.omni_range = 2.5
		light.light_energy = 1.2
		light.position.z = 0.5
		hand.add_child(light)
	else:
		var gun := MeshInstance3D.new()
		gun.mesh = BoxMesh.new()
		gun.scale = Vector3(0.05, 0.08, 0.36 if look == "" else 0.2)
		gun.position.z = 0.12
		gun.material_override = Models.mat(Color("23262b"), 0.6, 0.4)
		hand.add_child(gun)
	root.scale = Vector3.ONE * k
	return root


static func animate(model: Node3D, t: float, run_blend: float, aim_blend: float, recoil: float) -> void:
	var p := func(n: String) -> Node3D: return model.find_child(n, true, false)
	var run := t * 11.0
	var sw := sin(run) * run_blend
	p.call("l_leg").rotation.x = -sw * 0.65
	p.call("r_leg").rotation.x = sw * 0.65
	p.call("l_shin").rotation.x = maxf(0.0, -cos(run)) * 0.9 * run_blend
	p.call("r_shin").rotation.x = maxf(0.0, cos(run)) * 0.9 * run_blend
	p.call("hips").position.y = 0.95 + absf(sin(run)) * 0.05 * run_blend
	p.call("torso").rotation.x = 0.18 * run_blend + sin(t * 2.0) * 0.015
	p.call("l_arm").rotation.x = lerpf(sw * 0.5, -1.0, aim_blend)
	p.call("r_arm").rotation.x = lerpf(-sw * 0.5, -1.45, aim_blend) + recoil * 0.35
	# Lightsabers swing sideways on the strike.
	p.call("r_arm").rotation.z = -recoil * 1.2
