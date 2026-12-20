class_name RoomDressing
extends RefCounted
## Builds the dark war room around the holotable: an eight-sided chamber with
## panelled walls, glowing consoles, light strips, a ceiling projector and a
## big viewport looking out into space. Mostly simple shapes, so it stays dark
## and moody the way the visual novel scenes need it, with a few pieces from
## Quaternius's sci-fi kit (the blast door's frame, crates, pipes).
##
## Dec 20 (Casper: "expand the hub a little, make it a bit bigger and better,
## keep the dark theme ... the holotable being the main focus"): you can walk
## round it now (HubWalk), so it's bigger and has more in it: a blast door at
## the back where you come in, tactical screens either side of the window,
## console banks, a supply corner, a weapons rack, ceiling beams. build()
## also hands back what's solid for the walker.

const RADIUS := 8.4          # centre to wall
const HEIGHT := 5.2
const SIDES := 8
const DAIS_R := 2.9          # the raised floor round the holotable
const DAIS_H := 0.12
const WALL := Color("161d27")
const TRIM := Color("222b37")
const DARK := Color("0d1117")
const ORANGE := Color("f08a24")
const BLUE := Color(0.35, 0.75, 1.0)
const PLANET_MODELS := ["res://assets/models/planet_habitable.glb", "res://assets/models/planet_habitable.gltf"]
## What stands at each wall (0 = the window behind the table, 4 = the door).
const LAYOUT := ["window", "tactical", "bank", "supply", "door", "rack", "lean", "tactical"]
## Where Rook leans on the "lean" wall (metres along it, see wall_along).
const LEAN_AT := 2.15
## Overhead parts (beams, projector housing) sit on this render layer: the
## holotable camera leaves it out so nothing hangs between you and the map.
const OVERHEAD_LAYER := 3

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

## The big tactical screens: a slowly turning wireframe globe, a sweep, grid
## lines and a few blips.
const TACTICAL_SHADER := """
shader_type spatial;
render_mode unshaded;
uniform vec4 tint : source_color = vec4(0.35, 0.75, 1.0, 1.0);
uniform float seed = 0.0;
float hash(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
void fragment() {
	vec2 uv = UV;
	float t = TIME * 0.6 + seed * 7.0;
	vec2 p = (uv - vec2(0.5)) * vec2(1.7, 1.0);
	float grid = (step(0.97, fract(uv.x * 24.0)) + step(0.96, fract(uv.y * 14.0))) * 0.12;
	float r = length(p);
	float globe = 0.0;
	if (r < 0.36) {
		float z = sqrt(0.36 * 0.36 - r * r);
		float lon = atan(p.x, z) + t * 0.4;
		float lat = asin(clamp(p.y / 0.36, -1.0, 1.0));
		globe = (step(0.93, fract(lon * 1.9)) + step(0.92, fract(lat * 2.6))) * 0.5 + 0.08;
	}
	float ring = smoothstep(0.008, 0.0, abs(r - 0.36));
	float ang = atan(p.y, p.x);
	float sweep = smoothstep(0.6, 0.0, mod(t * 1.3 - ang, 6.2831)) * step(r, 0.46) * 0.35;
	float blip = 0.0;
	for (int i = 0; i < 5; i++) {
		vec2 b = vec2(hash(vec2(float(i), seed)) - 0.5, hash(vec2(seed, float(i))) - 0.5) * vec2(1.4, 0.8);
		blip += smoothstep(0.018, 0.0, length(p - b)) * (0.5 + 0.5 * sin(TIME * 3.0 + float(i)));
	}
	float edge = 1.0 - step(0.015, uv.x) * step(uv.x, 0.985) * step(0.025, uv.y) * step(uv.y, 0.975);
	float glow = grid + globe + ring + sweep + blip + edge * 0.8 + 0.04;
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

## Deck plates laid in room space: dark metal squares with seams, a few with
## an inset panel line, bolts at the corners.
const FLOOR_SHADER := """
shader_type spatial;
uniform vec3 base : source_color = vec3(0.085, 0.1, 0.125);
uniform float plate = 1.4;
varying vec3 wpos;
float hash(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
void vertex() { wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 p = wpos.xz / plate;
	vec2 cell = floor(p);
	vec2 f = fract(p);
	float h = hash(cell);
	vec2 e = min(f, 1.0 - f);
	float seam = 1.0 - smoothstep(0.0, 0.02, min(e.x, e.y));
	vec2 g = abs(f - 0.5);
	float inner = smoothstep(0.01, 0.0, abs(max(g.x, g.y) - 0.36)) * step(0.55, h);
	float bolt = smoothstep(0.025, 0.012, length(e - vec2(0.07)));
	vec3 col = base * (0.8 + 0.4 * h);
	col *= 1.0 - 0.7 * seam;
	col *= 1.0 - 0.35 * inner;
	col += vec3(0.05) * bolt;
	ALBEDO = col;
	ROUGHNESS = 0.4 + 0.35 * h;
	METALLIC = 0.45;
}
"""


## Adds the room to parent. Returns what animates ("blinkers") and what the
## walker bumps into: "walls" [[normal, distance]], "boxes" [[Transform2D,
## half size]], "circles" [[centre, radius]], plus "spawn" / "spawn_yaw".
static func build(parent: Node3D) -> Dictionary:
	var room := Node3D.new()
	room.name = "WarRoom"
	parent.add_child(room)
	var info := {"blinkers": [], "walls": [], "boxes": [], "circles": []}
	var step := TAU / SIDES
	var apothem := RADIUS
	var side_len := 2.0 * apothem * tan(step / 2.0)

	_floor(room)
	_dais(room)

	# Walls: what stands at each is in LAYOUT.
	for i in SIDES:
		var a := i * step
		var pivot := Node3D.new()
		pivot.rotation.y = a + PI
		room.add_child(pivot)
		var kind: String = LAYOUT[i]
		match kind:
			"window":
				_viewport_wall(pivot, side_len, apothem, info)
			"door":
				_door_wall(pivot, side_len, apothem, info)
			_:
				_wall(pivot, side_len, apothem, i, kind, info)
		var out := Vector3(-sin(a), 0, -cos(a))
		info.walls.append([Vector2(out.x, out.z), apothem - 0.02])

	# Pillars at the corners, a light strip up each one and the kit's pipe
	# columns beside them.
	for i in SIDES:
		var a := i * step + step / 2.0
		var r := apothem / cos(step / 2.0) - 0.3
		var at := Vector3(-sin(a) * r, 0, -cos(a) * r)
		var pil := _box(room, Vector3(0.7, HEIGHT, 0.7), at + Vector3(0, HEIGHT / 2.0, 0), Models.mat(TRIM, 0.6, 0.45))
		pil.rotation.y = a
		_solid(info, pil.transform, Vector3(0.7, 0, 0.7))
		var strip := _box(room, Vector3(0.06, HEIGHT - 1.2, 0.03), at * ((r - 0.37) / r) + Vector3(0, HEIGHT / 2.0, 0), _emit(ORANGE if i % 2 == 0 else BLUE, 0.9))
		strip.rotation.y = a
		_box(room, Vector3(0.9, 0.25, 0.9), at + Vector3(0, 0.125, 0), Models.mat(DARK, 0.6, 0.5)).rotation.y = a

	_ceiling(room, apothem)

	# Soft light washing down each wall from the ceiling (not the window or
	# the door, which have their own).
	for i in SIDES:
		if LAYOUT[i] in ["window", "door"]:
			continue
		var a := i * step + PI
		var l := SpotLight3D.new()
		l.light_color = Color("9fb8d8") if i % 2 == 0 else Color("ffc89a")
		l.light_energy = 3.0
		l.spot_range = 9.0
		l.spot_angle = 58.0
		l.spot_attenuation = 0.8
		var dir := Vector3(sin(a), 0, cos(a))
		l.position = dir * (apothem - 2.6) + Vector3(0, HEIGHT - 0.3, 0)
		room.add_child(l)
		# Down the wall and across the floor in front of it.
		l.look_at(dir * (apothem - 0.4) + Vector3(0, -0.2, 0))
	# Pools of cool light on the deck between the dais and the walls.
	for i in 4:
		var a := (i + 0.5) * TAU / 4.0
		var pool := OmniLight3D.new()
		pool.light_color = Color("7fa6d8")
		pool.light_energy = 0.55
		pool.omni_range = 4.2
		pool.omni_attenuation = 1.4
		pool.position = Vector3(sin(a), 0, cos(a)) * 5.2 + Vector3(0, 2.6, 0)
		room.add_child(pool)

	# A few dust motes drifting in the holo light.
	var dust := GPUParticles3D.new()
	dust.amount = 60
	dust.lifetime = 8.0
	dust.preprocess = 8.0
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(1.6, 1.1, 1.6)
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
	dust.position.y = 2.0
	room.add_child(dust)

	# You come in through the blast door, facing the table.
	var door_out := wall_out(4)
	info.spawn = door_out * (apothem - 1.6)
	info.spawn_yaw = atan2(door_out.x, door_out.z)
	return info


## Which way wall i faces from the middle of the room, and along it (to its
## left as you look at it from the middle).
static func wall_out(i: float) -> Vector3:
	var a := i * TAU / SIDES
	return Vector3(-sin(a), 0, -cos(a))


static func wall_along(i: float) -> Vector3:
	var a := i * TAU / SIDES
	return Vector3(-cos(a), 0, sin(a))


## The floor's height (the dais round the table is a step up).
static func floor_at(p: Vector2) -> float:
	return DAIS_H if p.length() < DAIS_R else 0.0


static func _floor(room: Node3D) -> void:
	var sm := ShaderMaterial.new()
	sm.shader = Shader.new()
	sm.shader.code = FLOOR_SHADER
	# In tiles, so no single mesh is lit by every light in the room (the
	# compatibility renderer lights each mesh with eight at most).
	var n := 6
	var tile := RADIUS * 2.3 / n
	for x in n:
		for z in n:
			var m := MeshInstance3D.new()
			var pl := PlaneMesh.new()
			pl.size = Vector2(tile, tile)
			m.mesh = pl
			m.position = Vector3((x - (n - 1) / 2.0) * tile, 0.0, (z - (n - 1) / 2.0) * tile)
			m.material_override = sm
			room.add_child(m)
	# Radial seams of light out from the dais to the corners, and two lines of
	# floor lights from the door to the table.
	var step := TAU / SIDES
	for i in SIDES:
		var a := i * step + step / 2.0
		var len := RADIUS / cos(step / 2.0) - 0.8 - (DAIS_R + 0.2)
		var seam := _box(room, Vector3(0.035, 0.012, len), Vector3.ZERO, _emit(Color(0.2, 0.3, 0.45), 0.7))
		seam.position = Vector3(sin(a), 0, cos(a)) * (DAIS_R + 0.2 + len / 2.0) + Vector3(0, 0.006, 0)
		seam.rotation.y = a
	var door := wall_out(4)
	var side := wall_along(4)
	var run := RADIUS - 0.9 - (DAIS_R + 0.4)
	for s in [-1.0, 1.0]:
		var strip := _box(room, Vector3(0.05, 0.012, run), door * (DAIS_R + 0.4 + run / 2.0) + side * s * 1.3 + Vector3(0, 0.006, 0), _emit(BLUE, 0.9))
		strip.rotation.y = atan2(door.x, door.z)
		# Orange chevrons pointing in to the table every metre and a half.
		for k in 3:
			var at: Vector3 = door * (DAIS_R + 1.2 + k * 1.5) + side * s * 1.3
			var chev := _box(room, Vector3(0.22, 0.014, 0.05), at + Vector3(0, 0.008, 0), _emit(ORANGE, 1.1))
			chev.rotation.y = atan2(door.x, door.z) + s * deg_to_rad(35)


## The raised ring round the holotable, with a glowing edge.
static func _dais(room: Node3D) -> void:
	var dais := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = DAIS_R
	cyl.bottom_radius = DAIS_R + 0.06
	cyl.height = DAIS_H
	cyl.radial_segments = 64
	dais.mesh = cyl
	dais.position.y = DAIS_H / 2.0
	var sm := ShaderMaterial.new()
	sm.shader = Shader.new()
	sm.shader.code = FLOOR_SHADER
	sm.set_shader_parameter("base", Color(0.07, 0.085, 0.11))
	sm.set_shader_parameter("plate", 0.9)
	dais.material_override = sm
	room.add_child(dais)
	for e in [[DAIS_R - 0.06, DAIS_R, DAIS_H + 0.005, 1.2], [DAIS_R - 0.9, DAIS_R - 0.86, DAIS_H + 0.004, 0.5]]:
		var ring := MeshInstance3D.new()
		var tor := TorusMesh.new()
		tor.inner_radius = e[0]
		tor.outer_radius = e[1]
		tor.rings = 96
		ring.mesh = tor
		ring.scale.y = 0.4
		ring.position.y = e[2]
		ring.material_override = _emit(BLUE, e[3])
		room.add_child(ring)


## A panelled wall: raised panels, an upper band with a light strip, and what
## LAYOUT puts there (a console with a screen, a crew bank, the supply corner
## or the weapons rack).
static func _wall(pivot: Node3D, width: float, dist: float, index: int, kind: String, info: Dictionary) -> void:
	_box(pivot, Vector3(width, HEIGHT, 0.24), Vector3(0, HEIGHT / 2.0, dist + 0.12), Models.mat(WALL, 0.5, 0.6))
	# Skirting, raised panels, the upper band.
	_box(pivot, Vector3(width - 0.6, 0.35, 0.1), Vector3(0, 0.175, dist - 0.05), Models.mat(DARK, 0.6, 0.5))
	for row in 2:
		for col in 3:
			var w := (width - 1.2) / 3.0 - 0.15
			var p := _box(pivot, Vector3(w, 1.2, 0.06), Vector3((col - 1) * (w + 0.15), 1.15 + row * 1.35, dist - 0.03), Models.mat(TRIM, 0.6, 0.5))
			p.name = "Panel"
	_box(pivot, Vector3(width - 0.6, 0.5, 0.3), Vector3(0, 3.95, dist - 0.15), Models.mat(DARK, 0.6, 0.5))
	_box(pivot, Vector3(width - 0.9, 0.04, 0.03), Vector3(0, 3.68, dist - 0.31), _emit(BLUE if index % 2 == 0 else ORANGE, 0.8))
	_box(pivot, Vector3(width - 0.9, 0.035, 0.03), Vector3(0, HEIGHT - 0.4, dist - 0.02), _emit(BLUE, 0.6))
	match kind:
		"tactical":
			_console(pivot, width * 0.6, dist, index, info, true)
		"bank":
			_console(pivot, width * 0.72, dist, index, info, false)
			# Two standing terminals from the kit at the ends.
			for s in [-1.0, 1.0]:
				var c := EnvProps.kit("Prop_Computer", Color(0.55, 0.6, 0.7))
				if c:
					pivot.add_child(c)
					c.position = Vector3(s * width * 0.43, 0, dist - 0.35)
					c.rotation.y = PI
					_solid(info, _xf(pivot, c.transform), Vector3(0.8, 0, 0.6))
		"lean":
			# A shorter bank, leaving room by the corner for Rook to lean.
			_console(pivot, width * 0.5, dist, index, info, false, -0.95)
			var c := EnvProps.kit("Prop_Computer", Color(0.55, 0.6, 0.7))
			if c:
				pivot.add_child(c)
				c.position = Vector3(-width * 0.43, 0, dist - 0.35)
				c.rotation.y = PI
				_solid(info, _xf(pivot, c.transform), Vector3(0.8, 0, 0.6))
		"supply":
			_supply(pivot, width, dist, info)
		"rack":
			_rack(pivot, width, dist, info)


## A console desk along the wall, with a sloped top, blinking buttons and a
## screen above (tactical: the big globe screen, wider and taller).
static func _console(pivot: Node3D, w: float, dist: float, index: int, info: Dictionary, tactical: bool, x := 0.0) -> void:
	var desk := _box(pivot, Vector3(w, 0.92, 0.75), Vector3(x, 0.46, dist - 0.4), Models.mat(Color("121821"), 0.7, 0.45))
	desk.name = "Console"
	_solid(info, _xf(pivot, desk.transform), Vector3(w, 0, 0.8))
	var top := _box(pivot, Vector3(w, 0.05, 0.6), Vector3(x, 0.95, dist - 0.48), Models.mat(Color("0b0f15"), 0.5, 0.4))
	top.rotation.x = deg_to_rad(-12)
	_box(pivot, Vector3(w + 0.02, 0.03, 0.02), Vector3(x, 0.9, dist - 0.79), _emit(BLUE, 0.7))
	var screen := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(w * 0.95, 1.5) if tactical else Vector2(w * 0.8, 0.75)
	screen.mesh = qm
	screen.position = Vector3(x, 2.05 if tactical else 1.65, dist - 0.06)
	screen.rotation = Vector3(0, PI, 0)
	var sm := ShaderMaterial.new()
	sm.shader = Shader.new()
	sm.shader.code = TACTICAL_SHADER if tactical else SCREEN_SHADER
	sm.set_shader_parameter("tint", ORANGE if index % 3 == 0 else BLUE)
	sm.set_shader_parameter("seed", float(index))
	screen.material_override = sm
	pivot.add_child(screen)
	# A dark bezel round the screen.
	_box(pivot, Vector3(qm.size.x + 0.16, qm.size.y + 0.16, 0.05), screen.position + Vector3(0, 0, 0.035), Models.mat(DARK, 0.6, 0.4))
	var n := int(w / 0.14)
	for b in n:
		var col := Color("ff4040") if b % 3 == 0 else (Color("40ff80") if b % 3 == 1 else ORANGE)
		var btn := _box(pivot, Vector3(0.06, 0.02, 0.04), Vector3(x + (b - (n - 1) / 2.0) * 0.14, 0.99, dist - 0.66), _emit(col, 1.5))
		btn.rotation.x = deg_to_rad(-12)
		info.blinkers.append({"node": btn, "speed": 0.6 + randf() * 2.0, "phase": randf() * TAU})


## Crates, a chest and barrels stacked in the corner (Marker sits on one).
static func _supply(pivot: Node3D, width: float, dist: float, info: Dictionary) -> void:
	var tint := Color(0.6, 0.62, 0.68)
	var stack := [["Prop_Crate4", Vector3(-1.9, 0, -0.75), 0.2], ["Prop_Crate3", Vector3(-1.9, 1.12, -0.75), 0.6],
		["Prop_Crate3", Vector3(-0.75, 0, -0.65), -0.1], ["Prop_Chest", Vector3(0.6, 0, -0.55), 0.0],
		["Prop_Barrel_Large", Vector3(1.55, 0, -0.45), 0.0], ["Prop_Barrel_Large", Vector3(2.15, 0, -0.5), 0.0],
		["Prop_Barrel_Large", Vector3(1.85, 0, -1.0), 0.0]]
	for e in stack:
		var p := EnvProps.kit(String(e[0]), tint)
		if p == null:
			continue
		pivot.add_child(p)
		p.position = Vector3(e[1].x, e[1].y, dist + e[1].z)
		p.rotation.y = PI + float(e[2])
		if e[1].y == 0.0:
			var s := EnvProps.size_of(p)
			_solid(info, _xf(pivot, p.transform), Vector3(s.x, 0, s.z))
	# A work lamp hanging over the crates.
	var lamp := OmniLight3D.new()
	lamp.light_color = Color("ffb36b")
	lamp.light_energy = 0.9
	lamp.omni_range = 3.2
	lamp.position = Vector3(0, 2.6, dist - 1.2)
	pivot.add_child(lamp)
	_box(pivot, Vector3(0.5, 0.06, 0.18), Vector3(0, 2.75, dist - 1.2), _emit(Color("ffcf8a"), 1.4))


## A weapons rack: DC-15 shaped rifles on pegs behind a lit frame, and a
## locker either side.
static func _rack(pivot: Node3D, width: float, dist: float, info: Dictionary) -> void:
	var frame := _box(pivot, Vector3(3.0, 2.2, 0.35), Vector3(0, 1.4, dist - 0.17), Models.mat(Color("10151c"), 0.6, 0.45))
	_solid(info, _xf(pivot, frame.transform), Vector3(3.0, 0, 0.45))
	# A lit back board, so the rifles stand out against it.
	_box(pivot, Vector3(2.8, 1.9, 0.02), Vector3(0, 1.45, dist - 0.36), Models.mat(Color("1e2631"), 0.4, 0.6))
	_box(pivot, Vector3(3.0, 0.04, 0.03), Vector3(0, 2.52, dist - 0.38), _emit(ORANGE, 0.9))
	_box(pivot, Vector3(3.0, 0.04, 0.03), Vector3(0, 0.38, dist - 0.38), _emit(ORANGE, 0.6))
	var gun := Models.mat(Color("2a2d33"), 0.5, 0.45)
	var white := Models.mat(Color("c9cdd3"), 0.1, 0.6)
	for k in 6:
		var x := (k - 2.5) * 0.44
		_box(pivot, Vector3(0.07, 1.05, 0.08), Vector3(x, 1.45, dist - 0.42), gun)          # body and barrel
		_box(pivot, Vector3(0.11, 0.42, 0.09), Vector3(x, 1.42, dist - 0.43), white)        # the white receiver
		_box(pivot, Vector3(0.05, 0.16, 0.07), Vector3(x + 0.06, 1.12, dist - 0.42), gun)   # grip
		_box(pivot, Vector3(0.08, 0.24, 0.1), Vector3(x, 2.0, dist - 0.42), white)          # stock
		_box(pivot, Vector3(0.14, 0.03, 0.14), Vector3(x, 0.9, dist - 0.42), Models.mat(TRIM, 0.6, 0.4))
	var spot := SpotLight3D.new()
	spot.light_color = Color("ffd2a0")
	spot.light_energy = 2.2
	spot.spot_range = 3.4
	spot.spot_angle = 40.0
	var from := Vector3(0, 3.1, dist - 1.3)
	spot.transform = Transform3D(Basis.looking_at(Vector3(0, 1.3, dist) - from, Vector3.UP), from)
	pivot.add_child(spot)
	for s in [-1.0, 1.0]:
		var locker := _box(pivot, Vector3(0.9, 2.3, 0.6), Vector3(s * 2.25, 1.15, dist - 0.3), Models.mat(Color("1a222c"), 0.6, 0.5))
		_solid(info, _xf(pivot, locker.transform), Vector3(0.9, 0, 0.6))
		for k in 3:
			_box(pivot, Vector3(0.75, 0.02, 0.02), Vector3(s * 2.25, 0.6 + k * 0.7, dist - 0.61), _emit(BLUE, 0.4))


## The wall behind the table: a wide window out to space, with a planet.
static func _viewport_wall(pivot: Node3D, width: float, dist: float, info: Dictionary) -> void:
	var sill := 0.9
	var win_h := 3.3
	_box(pivot, Vector3(width, sill, 0.3), Vector3(0, sill / 2.0, dist), Models.mat(WALL, 0.5, 0.6))
	_box(pivot, Vector3(width, HEIGHT - sill - win_h, 0.3), Vector3(0, HEIGHT - (HEIGHT - sill - win_h) / 2.0, dist), Models.mat(WALL, 0.5, 0.6))
	# A ledge under the glass with a light strip.
	var ledge := _box(pivot, Vector3(width, 0.08, 0.5), Vector3(0, sill, dist - 0.2), Models.mat(TRIM, 0.6, 0.4))
	_solid(info, _xf(pivot, ledge.transform), Vector3(width, 0, 0.5))
	_box(pivot, Vector3(width - 0.4, 0.03, 0.03), Vector3(0, sill - 0.06, dist - 0.46), _emit(BLUE, 0.8))
	# Window frame struts.
	for x in [-0.5, -0.17, 0.17, 0.5]:
		_box(pivot, Vector3(0.14, win_h, 0.24), Vector3(x * width, sill + win_h / 2.0, dist - 0.05), Models.mat(TRIM, 0.7, 0.4))
	_box(pivot, Vector3(width, 0.12, 0.24), Vector3(0, sill + win_h * 0.66, dist - 0.05), Models.mat(TRIM, 0.7, 0.4))
	# Space beyond the glass.
	var space := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(width * 3.0, 9.0)
	space.mesh = qm
	space.position = Vector3(0, 2.6, dist + 6.0)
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
		var k: float = 5.4 / max(b.size.y, 0.001)
		var holder := Node3D.new()
		planet.scale = Vector3.ONE * k
		holder.add_child(planet)
		Models.play_loop(planet, 0.05)
		planet = holder
	planet.position = Vector3(1.8, 1.4, dist + 5.5)
	pivot.add_child(planet)
	var sun := DirectionalLight3D.new()
	sun.light_color = Color("ffe2c0")
	sun.light_energy = 1.3
	sun.light_cull_mask = 1 << 1
	pivot.add_child(sun)
	_set_layer(planet, 2)
	sun.rotation_degrees = Vector3(-10, 145, 0)
	# Starlight through the glass, faintly blue.
	var glow := OmniLight3D.new()
	glow.light_color = Color("6f8fc8")
	glow.light_energy = 0.7
	glow.omni_range = 5.0
	glow.position = Vector3(0, 2.4, dist - 1.0)
	pivot.add_child(glow)


## The back wall: the blast door you come in by, in the kit's frame, with a
## control panel and warning lights either side.
static func _door_wall(pivot: Node3D, width: float, dist: float, info: Dictionary) -> void:
	_box(pivot, Vector3(width, HEIGHT, 0.24), Vector3(0, HEIGHT / 2.0, dist + 0.12), Models.mat(WALL, 0.5, 0.6))
	_box(pivot, Vector3(width - 0.6, 0.35, 0.1), Vector3(0, 0.175, dist - 0.05), Models.mat(DARK, 0.6, 0.5))
	_box(pivot, Vector3(width - 0.6, 0.5, 0.3), Vector3(0, 3.95 + 0.5, dist - 0.15), Models.mat(DARK, 0.6, 0.5))
	var frame := EnvProps.kit("Door_Frame_Square", Color(0.7, 0.72, 0.78))
	var door_w := 2.7
	var door_h := 3.3
	if frame:
		EnvProps.fit_height(frame, 4.3)
		pivot.add_child(frame)
		frame.position = Vector3(0, 0, dist - 0.05)
		frame.rotation.y = PI
		door_w = 2.75
		door_h = 3.15
	else:
		for s in [-1.0, 1.0]:
			_box(pivot, Vector3(0.5, 3.6, 0.4), Vector3(s * 1.6, 1.8, dist - 0.1), Models.mat(TRIM, 0.7, 0.4))
		_box(pivot, Vector3(3.7, 0.5, 0.4), Vector3(0, 3.55, dist - 0.1), Models.mat(TRIM, 0.7, 0.4))
	# Two heavy leaves meeting in the middle, hazard stripes along the seam.
	var leaf := Models.mat(Color("1b2028"), 0.6, 0.45)
	var stripe := Models.mat(Color("b8741c"), 0.3, 0.6)
	for s in [-1.0, 1.0]:
		var x: float = s * door_w / 4.0
		_box(pivot, Vector3(door_w / 2.0 - 0.02, door_h, 0.16), Vector3(x, door_h / 2.0, dist), leaf)
		for k in 5:
			var st := _box(pivot, Vector3(0.09, 0.32, 0.02), Vector3(s * 0.12, 0.5 + k * 0.62, dist - 0.09), stripe)
			st.rotation.z = deg_to_rad(35.0 * s)
		_box(pivot, Vector3(door_w / 2.0 - 0.3, 0.1, 0.03), Vector3(x, door_h * 0.55, dist - 0.09), Models.mat(TRIM, 0.6, 0.4))
	_box(pivot, Vector3(0.025, door_h - 0.1, 0.02), Vector3(0, door_h / 2.0, dist - 0.1), _emit(ORANGE, 1.0))
	_solid(info, _xf(pivot, Transform3D(Basis.IDENTITY, Vector3(0, 0, dist - 0.05))), Vector3(4.6, 0, 0.5))
	# Control panels and red / green status lights.
	for s in [-1.0, 1.0]:
		var panel := _box(pivot, Vector3(0.34, 0.5, 0.08), Vector3(s * 2.65, 1.35, dist - 0.05), Models.mat(DARK, 0.6, 0.4))
		panel.name = "DoorPanel"
		_box(pivot, Vector3(0.22, 0.16, 0.02), Vector3(s * 2.65, 1.45, dist - 0.1), _emit(Color("3fe07a"), 1.2))
		_box(pivot, Vector3(0.22, 0.05, 0.02), Vector3(s * 2.65, 1.22, dist - 0.1), _emit(ORANGE, 1.0))
	var warm := OmniLight3D.new()
	warm.light_color = Color("ffa860")
	warm.light_energy = 1.0
	warm.omni_range = 4.0
	warm.position = Vector3(0, 3.9, dist - 0.8)
	pivot.add_child(warm)
	_box(pivot, Vector3(1.6, 0.06, 0.2), Vector3(0, 4.0, dist - 0.2), _emit(Color("ffcf8a"), 1.3))


## Ceiling: faces down only, so the holotable camera can rise above it and
## still see the map. A glowing ring marks the holo projector; beams run out
## to the corners (overhead layer: only seen while you walk).
static func _ceiling(room: Node3D, apothem: float) -> void:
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
	pring.position.y = HEIGHT - 0.5
	pring.material_override = _emit(BLUE, 1.0)
	room.add_child(pring)
	var over := Node3D.new()
	over.name = "Overhead"
	room.add_child(over)
	# The projector housing: a dark collar round the glowing ring.
	var collar := MeshInstance3D.new()
	var ct := TorusMesh.new()
	ct.inner_radius = 1.08
	ct.outer_radius = 1.5
	ct.rings = 48
	collar.mesh = ct
	collar.scale.y = 0.6
	collar.position.y = HEIGHT - 0.45
	collar.material_override = Models.mat(Color("141a22"), 0.6, 0.45)
	over.add_child(collar)
	var step := TAU / SIDES
	for i in SIDES:
		var a := i * step + step / 2.0
		var r0 := 1.45
		var r1 := apothem / cos(step / 2.0) - 0.4
		var beam := _box(over, Vector3(0.32, 0.36, r1 - r0), Vector3(sin(a) * (r0 + r1) / 2.0, HEIGHT - 0.3, cos(a) * (r0 + r1) / 2.0), Models.mat(Color("10151c"), 0.6, 0.5))
		beam.rotation.y = a
		# Hanging lamps along the beams, between the dais and the walls.
		var lamp := _box(over, Vector3(0.5, 0.05, 0.16), Vector3(sin(a) * 4.6, HEIGHT - 0.5, cos(a) * 4.6), _emit(Color("cfe4ff"), 0.9))
		lamp.rotation.y = a + PI / 2.0
	var ring := MeshInstance3D.new()
	var rt := TorusMesh.new()
	rt.inner_radius = 4.45
	rt.outer_radius = 4.75
	rt.rings = 96
	ring.mesh = rt
	ring.scale.y = 0.8
	ring.position.y = HEIGHT - 0.3
	ring.material_override = Models.mat(Color("10151c"), 0.6, 0.5)
	over.add_child(ring)
	_set_layer(over, OVERHEAD_LAYER)


static func _set_layer(n: Node, layer: int) -> void:
	if n is VisualInstance3D:
		n.layers = 1 << (layer - 1)
	for c in n.get_children():
		_set_layer(c, layer)


## Animate console buttons. Call every frame.
static func animate(info: Dictionary, t: float) -> void:
	for b in info.get("blinkers", []):
		b.node.visible = sin(t * b.speed + b.phase) > -0.3


## Something the walker can't walk through (size x and z on the floor).
static func _solid(info: Dictionary, xf: Transform3D, size: Vector3) -> void:
	info.boxes.append(HubWalk.box_from(xf, size))


## A child's transform in room space (pivot sits at the room's origin).
static func _xf(pivot: Node3D, local: Transform3D) -> Transform3D:
	return pivot.transform * local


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
