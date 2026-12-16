class_name RoomDressing
extends RefCounted
## Builds the dark war room around the holotable: an eight-sided chamber with
## panelled walls, glowing consoles, light strips, a ceiling projector and a
## big viewport looking out into space. All made from simple shapes so it
## stays dark and moody, the way the visual novel scenes need it.

const RADIUS := 6.2          # centre to wall
const HEIGHT := 4.2
const SIDES := 8
const WALL := Color("1b232f")
const TRIM := Color("2a3442")
const ORANGE := Color("f08a24")
const BLUE := Color(0.35, 0.75, 1.0)
const PLANET_MODELS := ["res://assets/models/planet_habitable.glb", "res://assets/models/planet_habitable.gltf"]

const SCREEN_SHADER := """
shader_type spatial;
render_mode unshaded;
uniform vec4 tint : source_color = vec4(0.35, 0.75, 1.0, 1.0);
uniform float seed = 0.0;
float hash(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
void fragment() {
	vec2 uv = UV;
	float t = TIME + seed * 10.0;
	// Rows of readouts that flicker, a scan line, a faint border.
	vec2 cell = floor(vec2(uv.x * 14.0, uv.y * 10.0));
	float on = step(0.45, hash(cell + floor(t * 0.7 + hash(cell) * 3.0)));
	float bar = step(0.15, fract(uv.x * 14.0)) * step(0.3, fract(uv.y * 10.0)) * on;
	float scan = smoothstep(0.02, 0.0, abs(fract(uv.y - t * 0.15) - 0.5));
	float edge = 1.0 - step(0.03, uv.x) * step(uv.x, 0.97) * step(0.04, uv.y) * step(uv.y, 0.96);
	float glow = bar * 0.55 + scan * 0.35 + edge * 0.8 + 0.06;
	ALBEDO = tint.rgb * glow;
}
"""

const SPACE_SHADER := """
shader_type spatial;
render_mode unshaded, cull_disabled;
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
void fragment() {
	vec2 uv = UV * vec2(3.0, 1.6);
	vec3 col = vec3(0.004, 0.006, 0.014);
	// A faint nebula band.
	col += vec3(0.08, 0.04, 0.12) * smoothstep(0.6, 0.0, abs(UV.y - 0.55 + 0.15 * sin(UV.x * 4.0)));
	for (int layer = 0; layer < 3; layer++) {
		float sc = 60.0 + float(layer) * 70.0;
		vec2 c = floor(uv * sc);
		float h = hash(c + float(layer) * 17.0);
		if (h > 0.985) {
			vec2 f = fract(uv * sc) - 0.5;
			float s = smoothstep(0.25, 0.0, length(f));
			col += vec3(0.8, 0.85, 1.0) * s * (0.5 + 0.5 * sin(TIME * (1.0 + h * 3.0) + h * 50.0));
		}
	}
	ALBEDO = col;
}
"""


## Adds the room to parent. Returns nodes that animate: {"blinkers": [...]}.
static func build(parent: Node3D) -> Dictionary:
	var room := Node3D.new()
	room.name = "WarRoom"
	parent.add_child(room)
	var blinkers := []
	var step := TAU / SIDES
	var apothem := RADIUS
	var side_len := 2.0 * apothem * tan(step / 2.0)

	# Floor: dark deck plates, a raised ring round the table, light strips.
	_box(room, Vector3(RADIUS * 2.4, 0.1, RADIUS * 2.4), Vector3(0, -0.05, 0), Models.mat(Color("0a0d12"), 0.6, 0.55))
	var dais := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 2.6
	cyl.bottom_radius = 2.7
	cyl.height = 0.08
	cyl.radial_segments = 48
	dais.mesh = cyl
	dais.position.y = 0.04
	dais.material_override = Models.mat(Color("121821"), 0.7, 0.4)
	room.add_child(dais)
	var ring := MeshInstance3D.new()
	var tor := TorusMesh.new()
	tor.inner_radius = 2.62
	tor.outer_radius = 2.68
	tor.rings = 64
	ring.mesh = tor
	ring.position.y = 0.085
	ring.material_override = _emit(BLUE, 1.2)
	room.add_child(ring)
	# Radial floor seams.
	for i in SIDES:
		var a := i * step + step / 2.0
		var seam := _box(room, Vector3(0.03, 0.012, RADIUS - 2.8), Vector3.ZERO, _emit(Color(0.2, 0.3, 0.45), 0.6))
		seam.position = Vector3(sin(a), 0, cos(a)) * (2.8 + (RADIUS - 2.8) / 2.0) + Vector3(0, 0.005, 0)
		seam.rotation.y = a

	# Ceiling: faces down only, so the camera can rise above it and still see
	# the map. A glowing ring marks the holo projector.
	var ceil := MeshInstance3D.new()
	var cp := PlaneMesh.new()
	cp.size = Vector2(RADIUS * 2.4, RADIUS * 2.4)
	cp.flip_faces = true
	ceil.mesh = cp
	ceil.position.y = HEIGHT
	ceil.material_override = Models.mat(Color("07090d"), 0.4, 0.7)
	room.add_child(ceil)
	var pring := MeshInstance3D.new()
	var pt := TorusMesh.new()
	pt.inner_radius = 1.0
	pt.outer_radius = 1.06
	pt.rings = 48
	pring.mesh = pt
	pring.position.y = HEIGHT - 0.02
	pring.material_override = _emit(BLUE, 1.0)
	room.add_child(pring)

	# Walls. Side 0 (behind the table, facing you) is the big viewport.
	for i in SIDES:
		var a := i * step
		var pivot := Node3D.new()
		pivot.rotation.y = a + PI
		room.add_child(pivot)
		if i == 0:   # straight ahead of the player, behind the table (-Z)
			_viewport_wall(pivot, side_len, apothem)
		else:
			_wall(pivot, side_len, apothem, i, blinkers)

	# Pillars at the corners, with a light strip up each one.
	for i in SIDES:
		var a := i * step + step / 2.0
		var r := apothem / cos(step / 2.0) - 0.15
		var pil := _box(room, Vector3(0.45, HEIGHT, 0.45), Vector3(sin(a) * r, HEIGHT / 2.0, cos(a) * r), Models.mat(TRIM, 0.7, 0.4))
		pil.rotation.y = a
		var strip := _box(room, Vector3(0.05, HEIGHT - 0.8, 0.02), Vector3(sin(a) * (r - 0.24), HEIGHT / 2.0, cos(a) * (r - 0.24)), _emit(ORANGE if i % 2 == 0 else BLUE, 0.9))
		strip.rotation.y = a

	# Soft light washing down each wall from the ceiling.
	for i in SIDES:
		if i == 0:
			continue
		var a := i * step + PI
		var l := SpotLight3D.new()
		l.light_color = Color("9fb8d8") if i % 2 == 0 else Color("ffc89a")
		l.light_energy = 2.2
		l.spot_range = 6.0
		l.spot_angle = 55.0
		l.spot_attenuation = 0.8
		var dir := Vector3(sin(a), 0, cos(a))
		l.position = dir * (apothem - 1.6) + Vector3(0, HEIGHT - 0.2, 0)
		room.add_child(l)
		l.look_at(dir * (apothem + 0.2) + Vector3(0, 0.6, 0))

	# A few dust motes drifting in the holo light.
	var dust := GPUParticles3D.new()
	dust.amount = 40
	dust.lifetime = 8.0
	dust.preprocess = 8.0
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(1.3, 0.9, 1.3)
	pm.gravity = Vector3(0, 0.01, 0)
	pm.initial_velocity_min = 0.0
	pm.initial_velocity_max = 0.03
	pm.direction = Vector3(0, 1, 0)
	pm.spread = 180.0
	dust.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(0.006, 0.006)
	var qm := StandardMaterial3D.new()
	qm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	qm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	qm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	qm.albedo_color = Color(0.6, 0.85, 1.0, 0.25)
	q.material = qm
	dust.draw_pass_1 = q
	dust.position.y = 1.8
	room.add_child(dust)

	return {"blinkers": blinkers}


## A panelled wall with a console and a screen.
static func _wall(pivot: Node3D, width: float, dist: float, index: int, blinkers: Array) -> void:
	var wall := _box(pivot, Vector3(width, HEIGHT, 0.2), Vector3(0, HEIGHT / 2.0, dist), Models.mat(WALL, 0.5, 0.6))
	# Raised panels.
	for row in 3:
		for col in 2:
			var w := width / 2.0 - 0.35
			var p := _box(pivot, Vector3(w, 0.95, 0.06), Vector3((col - 0.5) * (w + 0.2), 0.9 + row * 1.1, dist - 0.12), Models.mat(TRIM, 0.6, 0.5))
			p.name = "Panel"
	# Light strip along the top.
	_box(pivot, Vector3(width - 0.4, 0.05, 0.03), Vector3(0, HEIGHT - 0.35, dist - 0.16), _emit(BLUE, 0.7))
	# Console desk with a tilted screen and a row of blinking buttons.
	var desk := _box(pivot, Vector3(width * 0.62, 0.9, 0.7), Vector3(0, 0.45, dist - 0.5), Models.mat(Color("141a23"), 0.7, 0.45))
	desk.name = "Console"
	var top := _box(pivot, Vector3(width * 0.62, 0.05, 0.55), Vector3(0, 0.93, dist - 0.55), Models.mat(Color("0c1016"), 0.5, 0.4))
	top.rotation.x = deg_to_rad(-12)
	var screen := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(width * 0.5, 0.7)
	screen.mesh = qm
	screen.position = Vector3(0, 1.55, dist - 0.3)
	screen.rotation = Vector3(deg_to_rad(-8), PI, 0)
	var sm := ShaderMaterial.new()
	sm.shader = Shader.new()
	sm.shader.code = SCREEN_SHADER
	sm.set_shader_parameter("tint", ORANGE if index % 3 == 0 else BLUE)
	sm.set_shader_parameter("seed", float(index))
	screen.material_override = sm
	pivot.add_child(screen)
	for b in 6:
		var col := Color("ff4040") if b % 3 == 0 else (Color("40ff80") if b % 3 == 1 else ORANGE)
		var btn := _box(pivot, Vector3(0.06, 0.02, 0.04), Vector3((b - 2.5) * 0.12, 0.97, dist - 0.72), _emit(col, 1.5))
		btn.rotation.x = deg_to_rad(-12)
		blinkers.append({"node": btn, "speed": 0.6 + randf() * 2.0, "phase": randf() * TAU})


## The wall behind the table: a wide window out to space, with a planet.
static func _viewport_wall(pivot: Node3D, width: float, dist: float) -> void:
	var sill := 0.9
	var win_h := 2.6
	_box(pivot, Vector3(width, sill, 0.3), Vector3(0, sill / 2.0, dist), Models.mat(WALL, 0.5, 0.6))
	_box(pivot, Vector3(width, HEIGHT - sill - win_h, 0.3), Vector3(0, HEIGHT - (HEIGHT - sill - win_h) / 2.0, dist), Models.mat(WALL, 0.5, 0.6))
	# Window frame struts.
	for x in [-0.5, -0.17, 0.17, 0.5]:
		_box(pivot, Vector3(0.12, win_h, 0.2), Vector3(x * width, sill + win_h / 2.0, dist - 0.05), Models.mat(TRIM, 0.7, 0.4))
	_box(pivot, Vector3(width, 0.1, 0.2), Vector3(0, sill + win_h * 0.62, dist - 0.05), Models.mat(TRIM, 0.7, 0.4))
	# Space beyond the glass.
	var space := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(width * 3.0, 8.0)
	space.mesh = qm
	space.position = Vector3(0, 2.2, dist + 6.0)
	space.rotation.y = PI
	var sm := ShaderMaterial.new()
	sm.shader = Shader.new()
	sm.shader.code = SPACE_SHADER
	space.material_override = sm
	pivot.add_child(space)
	# A planet hanging outside: Casper's model if it's there, else a sphere.
	var planet := Models.load_model(PLANET_MODELS)
	if planet == null:
		var pm := MeshInstance3D.new()
		var s := SphereMesh.new()
		s.radius = 2.4
		s.height = 4.8
		pm.mesh = s
		pm.material_override = Models.mat(Color("2b4a6b"), 0.0, 0.9)
		planet = pm
	else:
		# Scale by height: the model has moons spread out sideways.
		var b := Models.bounds(planet, Transform3D.IDENTITY)
		var k: float = 4.6 / max(b.size.y, 0.001)
		var holder := Node3D.new()
		planet.scale = Vector3.ONE * k
		holder.add_child(planet)
		Models.play_loop(planet, 0.05)
		planet = holder
	planet.position = Vector3(1.6, 1.2, dist + 5.0)
	pivot.add_child(planet)
	var sun := DirectionalLight3D.new()
	sun.light_color = Color("ffe2c0")
	sun.light_energy = 1.3
	sun.light_cull_mask = 1 << 1
	pivot.add_child(sun)
	_set_layer(planet, 2)
	sun.rotation_degrees = Vector3(-10, 145, 0)


static func _set_layer(n: Node, layer: int) -> void:
	if n is VisualInstance3D:
		n.layers = 1 << (layer - 1)
	for c in n.get_children():
		_set_layer(c, layer)


## Animate console buttons. Call every frame.
static func animate(info: Dictionary, t: float) -> void:
	for b in info.get("blinkers", []):
		b.node.visible = sin(t * b.speed + b.phase) > -0.3


static func _box(parent: Node3D, size: Vector3, pos: Vector3, mat: Material) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	m.mesh = b
	m.position = pos
	m.material_override = mat
	parent.add_child(m)
	return m


static func _emit(col: Color, energy: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = col * energy
	return m
