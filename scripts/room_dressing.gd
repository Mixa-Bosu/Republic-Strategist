class_name RoomDressing
extends RefCounted
## Builds the dark war room around the holotable: an eight-sided chamber with
## panelled walls, glowing consoles, light strips, a ceiling projector and a
## big viewport looking out into space. Mostly simple shapes, so it stays dark
## and moody the way the visual novel scenes need it, with a few pieces from
## Quaternius's sci-fi kit (the blast door's frame, crates, pipes).
##
## You can walk round it (HubWalk), the holotable being the main focus: a blast
## door at the back where you come in, tactical screens either side of the
## window, console banks, a supply corner, a weapons rack, ceiling beams.
## build() also hands back what's solid for the walker.

const RADIUS := 8.4          # centre to wall
const HEIGHT := 5.2
const SIDES := 8
const UPLIGHT := 2.8         # how bright the hanging lamps make the ceiling
const DAIS_R := 2.9          # the raised floor round the holotable
const DAIS_H := 0.12
const WALL := Color("161d27")
const TRIM := Color("222b37")
const DARK := Color("0d1117")
const ORANGE := Color("f08a24")
const BLUE := Color(0.35, 0.75, 1.0)
const CANYON_VIEW := "res://assets/ship/canyon_view.jpg"
const PLANET_OUT := 2.6               # how many times further off than it was
## What stands at each wall (0 = the window behind the table, 4 = the door).
const LAYOUT := ["window", "tactical", "bank", "supply", "door", "rack", "lean", "tactical"]
## Where Rook leans on the "lean" wall (metres along it, see wall_along).
const LEAN_AT := 2.15
## Overhead parts (beams, projector housing) sit on this render layer: the
## holotable camera leaves it out so nothing hangs between you and the map.
const OVERHEAD_LAYER := 3
## Only the holotable camera sees this layer (the old flat star screen behind
## the window), and only the walker sees ANNEX_LAYER: the corridor and bunk
## room behind the side door. The room's own lights leave the annex out, so
## they don't shine through its walls (no shadows in this renderer).
const TABLE_LAYER := 4
const ANNEX_LAYER := 5
## The side door to the corridor and the bunk room: it slides, at the end of the
## supply wall (3) beside the blast door. Metres along the wall (wall_along) to
## its middle, its width and height.
const SIDE_WALL := 3
const SIDE_AT := 1.95
const SIDE_W := 1.7
const SIDE_H := 2.7
## The mess hall's door, in wall 6.
const MESS_WALL := 6
const MESS_AT := 2.1
const MESS_W := 1.2
const MESS_H := 2.4
## Behind it (in that wall's frame: x along the wall, z out from the middle):
## a corridor running straight out, and the bunk room off its right side.
const HALL_X := Vector2(1.1, 2.8)       # corridor's inside walls
const RECORDS_Z := 9.86                 # the crew records' board, on the left wall by the bunk room
const HALL_END := 15.3                  # the sealed door at its end
const BUNK_SEAT := 0.47                 # how far before a bunk's middle somebody sits on its edge
const BUNK_DRAWER := 0.525             # ... and the front of the drawers under his mattress
const BUNK_BOW := 10.0                  # ... leaning forward so many degrees: the panel of the bunk above starts at his neck
const BUNK_CORNER := 2                  # the one in the corner, with the end of another bunk before its pillow
const BUNK_BENCH := Vector3(-5.35, 0, 12.87)   # the bench at the far end: far enough from the bunk by the post to turn round before it
const BUNK_X := Vector2(-8.2, 0.9)      # bunk room's inside walls
const BUNK_Z := Vector2(10.0, 15.5)
const BUNK_DOOR := Vector2(11.7, 13.3)  # the gap from the corridor into it
const ANNEX_H := 3.0
const MED_X := Vector2(-1.4, 5.4)       # medbay's inside walls, past the corridor's end door
const MED_Z := Vector2(15.8, 21.3)
const LOCK_X := Vector2(3.0, 7.0)       # the armoury locker room's inside walls, off the corridor's right
const LOCK_Z := Vector2(9.8, 15.0)
const LOCK_DOOR := Vector2(11.1, 12.4)  # the gap from the corridor into it
const MED_H := 2.3                  # how high the medbay's and the rooms' doorways are
const BUNK_H := 2.42
const LOCK_H := 2.3

## Outside the window while the Mixoo-1 sits in the canyon on Anaxes: the canyon
## the story walks about in, in a picture all round.
## By direction from the eye, so the flat screen and the dome agree.
## `ahead` = the window's way out (world).
const CANYON_SHADER := """
shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;
// The story's own canyon (scripts/live/places/canyon.gd), pictured all the way
// round from up here by tools/canyon_view.gd and .py: its middle is the way
// she points, and it runs from 85 degrees up to 50 down.
uniform sampler2D view : source_color, filter_linear, repeat_enable;
uniform vec3 ahead = vec3(0.0, 0.0, 1.0);
varying vec3 wpos;
float hash(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}
void vertex() { wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec3 d = normalize(wpos - CAMERA_POSITION_WORLD);
	vec2 o = normalize(ahead.xz);
	float a = atan(d.z * o.x - d.x * o.y, dot(d.xz, o));     // to the right of ahead
	float up = asin(clamp(d.y, -1.0, 1.0));
	vec3 col = textureLod(view, vec2(a / TAU + 0.5, clamp((radians(85.0) - up) / radians(135.0), 0.001, 0.999)), 0.0).rgb;
	// Dust goes by along the ground.
	float low = smoothstep(0.03, -0.06, up) * smoothstep(-0.55, -0.12, up);
	float gust = noise(vec2(a * 9.0 - TIME * 0.16, up * 34.0)) * noise(vec2(a * 3.0 - TIME * 0.09 + 5.0, up * 9.0));
	ALBEDO = mix(col, vec3(0.80, 0.52, 0.34), low * smoothstep(0.16, 0.62, gust) * 0.34);
}
"""
## Space outside, by direction from the eye (no edges to find): the flat screen
## the table's camera has behind the window, and the dome all round for walking.
const DOME_SHADER := """
shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;
// One of the painted skies the battles have, and stars of our own over it.
uniform sampler2D pano : source_color, filter_linear, repeat_enable;
uniform float energy = 1.0;
uniform float turn = 0.0;
varying vec3 wpos;
float hash(vec3 p) { return fract(sin(dot(p, vec3(127.1, 311.7, 74.7))) * 43758.5453); }
void vertex() { wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec3 d = normalize(wpos - CAMERA_POSITION_WORLD);
	vec2 uv = vec2(fract(turn - atan(d.x, -d.z) / TAU), acos(clamp(d.y, -1.0, 1.0)) / PI);
	vec3 col = textureLod(pano, uv, 0.0).rgb * energy;
	for (int layer = 0; layer < 3; layer++) {
		float sc = 90.0 + float(layer) * 80.0;
		vec3 p = d * sc;
		vec3 c = floor(p);
		float h = hash(c + float(layer) * 17.0);
		if (h > 0.94) {
			vec3 f = fract(p) - 0.5;
			float s = smoothstep(0.2, 0.0, length(f)) * (0.25 + 0.75 * fract(h * 91.0));
			col += mix(vec3(0.7, 0.82, 1.0), vec3(1.0, 0.86, 0.7), fract(h * 37.0)) * s * (0.8 + 0.2 * sin(TIME * (1.0 + h * 3.0) + h * 50.0));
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


## Adds the room to parent. Returns what turns ("spinners") and what the
## walker bumps into: "walls" [[normal, distance]], "boxes" [[Transform2D,
## half size]], "circles" [[centre, radius]], plus "spawn" / "spawn_yaw".
static func build(parent: Node3D) -> Dictionary:
	var room := Node3D.new()
	room.name = "WarRoom"
	parent.add_child(room)
	var info := {"spinners": [], "walls": [], "boxes": [], "circles": []}
	var step := TAU / SIDES
	var apothem := RADIUS
	var side_len := 2.0 * apothem * tan(step / 2.0)

	_floor(room)
	_dais(room)
	_holo_beam(room)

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
		# The wall itself is a slab you can't walk through, split round the
		# side door on its wall (half-planes would wall off the bunk room
		# behind it).
		var spans := [Vector2(-side_len / 2.0 - 0.3, side_len / 2.0 + 0.3)]
		if i == SIDE_WALL:
			spans = [Vector2(-side_len / 2.0 - 0.3, SIDE_AT - SIDE_W / 2.0), Vector2(SIDE_AT + SIDE_W / 2.0, side_len / 2.0 + 0.3)]
			_lay_shade(room, info)
			_annex(pivot, apothem, info)
		elif i == MESS_WALL:
			spans = [Vector2(-side_len / 2.0 - 0.3, MESS_AT - MESS_W / 2.0), Vector2(MESS_AT + MESS_W / 2.0, side_len / 2.0 + 0.3)]
			_lay_shade(room, info)
			MessHall.build(pivot, apothem, info)
		for sp in spans:
			_solid(info, _xf(pivot, Transform3D(Basis.IDENTITY, Vector3((sp.x + sp.y) / 2.0, 0, apothem + 0.28))), Vector3(sp.y - sp.x, 0, 0.6))

	if info.has("bunk_spots"):
		(info.bunk_spots as Array).append_array(info.get("mess_crew", []))

	# Pillars at the corners, a light strip up each one and the kit's pipe
	# columns beside them.
	for i in SIDES:
		var a := i * step + step / 2.0
		var r := apothem / cos(step / 2.0) - 0.3
		var at := Vector3(-sin(a) * r, 0, -cos(a) * r)
		# The kit's hollow columns, or plain pillars without the kit.
		_solid(info, Transform3D(Basis(Vector3.UP, a), at), Vector3(0.8, 0, 0.8))
		if ShipKit.ready():
			ShipKit.put(room, "Column_Hollow", at, a, Vector3(0.68, HEIGHT / 5.0, 0.68), "war")
		else:
			_box(room, Vector3(0.7, HEIGHT, 0.7), at + Vector3(0, HEIGHT / 2.0, 0), Models.mat(TRIM, 0.6, 0.45)).rotation.y = a
		LampKit.put(room, Transform3D(Basis(Vector3.UP, a), at * ((r - 0.41) / r) + Vector3(0, 2.45, 0)), LampKit.upright(1.9, ORANGE if i % 2 == 0 else BLUE, 1.5, {"bar": 0.24, "throw": 0.0}))

	_ceiling(room, apothem)
	_lay_shade(room, info)

	# Soft light washing down each wall from the ceiling (not the window or
	# the door, which have their own).
	for i in SIDES:
		if LAYOUT[i] in ["window", "door"]:
			continue
		var a := i * step + PI
		var l := SpotLight3D.new()
		l.light_color = Color("9fb8d8") if i % 2 == 0 else Color("ffc89a")
		l.light_energy = 4.2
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
		pool.light_energy = 1.3
		pool.omni_range = 5.2
		pool.omni_attenuation = 1.2
		pool.position = Vector3(sin(a), 0, cos(a)) * 5.2 + Vector3(0, 2.6, 0)
		room.add_child(pool)

	if ShipKit.ready():
		ShipKit.probe(room, Vector3(0, HEIGHT / 2.0, 0), Vector3(RADIUS * 2.0 + 0.3, HEIGHT + 0.2, RADIUS * 2.0 + 0.3), Color("7288ac"), 0.75, 0.6)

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
			m.position = Vector3((x - (n - 1) / 2.0) * tile, -0.02 if ShipKit.ready() else 0.0, (z - (n - 1) / 2.0) * tile)
			m.material_override = sm
			room.add_child(m)
	# The kit's deck plates over it. What sticks out under the angled walls lies
	# below the corridor's own deck.
	var step8 := 2.0 * RADIUS / 8.0
	for x in 8:
		for z in 8:
			var lo := Vector2(-RADIUS + x * step8, -RADIUS + z * step8)
			var near := Vector2(clampf(0.0, lo.x, lo.x + step8), clampf(0.0, lo.y, lo.y + step8))
			if (absf(near.x) + absf(near.y)) / sqrt(2.0) > RADIUS - 0.05:
				continue
			var far := (lo + Vector2(step8, step8) / 2.0).length()
			if far < DAIS_R - 1.6:
				continue
			ShipKit.deck(room, "Platform_Metal2", lo, lo + Vector2(step8, step8), 0.0, "war_deck", step8)
	# Steel let into the deck from the dais out to the corners, and two lines of
	# lamps from the door to the table.
	var step := TAU / SIDES
	var h := RangeKit.Heap.new([])
	for i in SIDES:
		var a := i * step + step / 2.0
		var way := Vector3(sin(a), 0, cos(a))
		var len := RADIUS / cos(step / 2.0) - 0.8 - (DAIS_R + 0.2)
		var parts := roundi(len / 1.3)
		for k in parts:
			h.add(LampKit.plate(Vector2(0.13, len / parts - 0.012), {"high": 0.006, "round": 0.012, "screw_in": 0.022, "paint": Color("39424d")}),
				Transform3D(Basis(Vector3.UP.cross(way), way, Vector3.UP), way * (DAIS_R + 0.2 + (k + 0.5) * len / parts)), null, false)
	var door := wall_out(4)
	var side := wall_along(4)
	for s in [-1.0, 1.0]:
		LampKit.path(h, Transform3D.IDENTITY, door * (DAIS_R + 0.35) + side * s * 1.05, door * (RADIUS - 0.5) + side * s * 1.05, BLUE, 1.3)
	var lights := Node3D.new()
	lights.name = "FloorLights"
	room.add_child(lights)
	h.done(lights)


## The raised ring round the holotable, lamps let in along its edge.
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
	if ShipKit.ready():
		dais.position.y -= 0.02
		ShipKit.put(room, "Platform_Round1", Vector3(0, DAIS_H - 0.068, 0), 0.0, Vector3(DAIS_R / 2.98, 1.0, DAIS_R / 2.98), "war_dais")
	var h := RangeKit.Heap.new([])
	LampKit.hoop(h, Transform3D(LampKit.FLAT, Vector3(0, DAIS_H - 0.006, 0)), DAIS_R - 0.05, BLUE, 1.3, {"each": 0.40, "wide": 0.032, "high": 0.016, "collar": 0.010, "throw": 0.24})
	h.add(BrigKit.arc([Vector2(DAIS_R - 0.86, DAIS_H + 0.002), Vector2(DAIS_R - 0.862, DAIS_H + 0.005), Vector2(DAIS_R - 0.898, DAIS_H + 0.005), Vector2(DAIS_R - 0.90, DAIS_H + 0.002)], 0, 360, 96), Transform3D.IDENTITY, ShipKit.metal(TRIM, 0.45, 0.4, "satin"), false)
	h.done(room)


## The holotable's light rising from its top to the map, the pale blue glow
## under the projection that the Clone Wars' tables have.
## Walking only: from the table view it would wash the map out.
static func _holo_beam(room: Node3D) -> void:
	var beam := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 1.27
	cm.bottom_radius = 1.2
	cm.height = 0.25
	cm.cap_top = false
	cm.cap_bottom = false
	cm.radial_segments = 96
	beam.mesh = cm
	beam.position.y = 1.035 + cm.height / 2.0
	var sm := ShaderMaterial.new()
	sm.shader = Shader.new()
	sm.shader.code = RoomScreens.BEAM_SHADER
	sm.set_shader_parameter("strength", 0.45)
	sm.set_shader_parameter("rings", 1.0)
	beam.material_override = sm
	beam.layers = 1 << (OVERHEAD_LAYER - 1)
	room.add_child(beam)
	# The emitter's glow on the tabletop, with slow ripples running out.
	var disc := MeshInstance3D.new()
	var pl := PlaneMesh.new()
	pl.size = Vector2(2.5, 2.5)
	disc.mesh = pl
	disc.position.y = 1.03
	var dm := ShaderMaterial.new()
	dm.shader = Shader.new()
	dm.shader.code = RoomScreens.EMITTER_SHADER
	disc.material_override = dm
	disc.layers = 1 << (OVERHEAD_LAYER - 1)
	room.add_child(disc)


## A panelled wall: raised panels, an upper band with a light strip, and what
## LAYOUT puts there (a console with a screen, a crew bank, the supply corner
## or the weapons rack).
static func _wall(pivot: Node3D, width: float, dist: float, index: int, kind: String, info: Dictionary) -> void:
	# A doorway in it: the side door in wall 3, the mess hall in wall 6.
	var doors := {SIDE_WALL: Vector3(SIDE_AT, SIDE_W, SIDE_H), MESS_WALL: Vector3(MESS_AT, MESS_W, MESS_H)}
	var gap: bool = doors.has(index)
	var door: Vector3 = doors.get(index, Vector3.ZERO)
	var g0 := door.x - door.y / 2.0
	var g1 := door.x + door.y / 2.0
	var slab := Models.mat(WALL, 0.5, 0.6)
	if gap:
		# Round the door: a slab either side and a lintel over it.
		_box(pivot, Vector3(g0 + width / 2.0, HEIGHT, 0.24), Vector3((g0 - width / 2.0) / 2.0, HEIGHT / 2.0, dist + 0.12), slab)
		_box(pivot, Vector3(width / 2.0 - g1, HEIGHT, 0.24), Vector3((g1 + width / 2.0) / 2.0, HEIGHT / 2.0, dist + 0.12), slab)
		_box(pivot, Vector3(door.y, HEIGHT - door.z, 0.24), Vector3(door.x, (HEIGHT + door.z) / 2.0, dist + 0.12), slab)
	else:
		_box(pivot, Vector3(width, HEIGHT, 0.24), Vector3(0, HEIGHT / 2.0, dist + 0.12), slab)
	# The kit's panels up to 3 m, its tops above them with the cable trays, a line
	# of light where they meet.
	var end := g0 - 0.14 if gap else width / 2.0
	ShipKit.wall(pivot, "WallAstra_Straight_Flat", Vector3(-width / 2.0, 0, dist), Vector3(end, 0, dist), Vector3.FORWARD, "war", 3.0, 3.0)
	_tops(pivot, width, dist)
	LampKit.on(pivot, Vector3(width - 0.9, 0.026, 0.05), Vector3(0, 3.0, dist - 0.2), BLUE if index % 2 == 0 else ORANGE, 1.2, {"each": 1.2, "out": Vector3.FORWARD})
	match kind:
		"tactical":
			_console(pivot, width * 0.6, dist, index, info, true)
		"bank":
			_console(pivot, width * 0.56, dist, index, info, false)
			# Two standing terminals from the kit at the ends, clear of the
			# corner pillars, or they'd be sunk into the wall.
			for s in [-1.0, 1.0]:
				_terminal(pivot, s * TERMINAL_AT, dist, info)
			_channels(pivot, dist, info)
		"lean":
			# A shorter bank, leaving room by the corner for Rook to lean.
			_console(pivot, width * 0.38, dist, index, info, false, -0.5)
			_terminal(pivot, -TERMINAL_AT, dist, info)
			# In the gap by the corner is the mess hall's door (MessHall.build).
		"supply":
			_supply(pivot, width, dist, info)
		"rack":
			_rack(pivot, width, dist, info)


## The upper walls: the kit's tops with the cable trays. (They're lit by the
## ceiling's lamps too, so they are on its layer as well as their own.)
static func _tops(pivot: Node3D, width: float, dist: float) -> void:
	var before := pivot.get_child_count()
	ShipKit.tops(pivot, "TopCables_Straight", Vector3(-width / 2.0, 0, dist), Vector3(width / 2.0, 0, dist), Vector3.FORWARD, "war", 3.0, HEIGHT, 3.4)
	for i in range(before, pivot.get_child_count()):
		for m: MeshInstance3D in pivot.get_child(i).find_children("*", "MeshInstance3D", true, false):
			m.layers |= 1 << (OVERHEAD_LAYER - 1)


## The regiment channels on the crew bank, behind Chime: five small projectors
## in a row, one for each commander (command_room.gd's dress_channels stands
## them there), under a sign.
const CHANNEL_GAP := 0.56
static func _channels(pivot: Node3D, dist: float, info: Dictionary) -> void:
	var row := Node3D.new()
	row.name = "Channels"
	row.position = Vector3(0, 0.99, dist - 0.4)
	pivot.add_child(row)
	var cups := []
	for i in 5:
		var at := Node3D.new()
		at.position.x = (2 - i) * CHANNEL_GAP          # (the first on your left: +x is your left here)
		row.add_child(at)
		var m := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.1
		cm.bottom_radius = 0.12
		cm.height = 0.05
		cm.radial_segments = 28
		m.mesh = cm
		m.material_override = Models.mat(DARK, 0.6, 0.45)
		at.add_child(m)
		var h := RangeKit.Heap.new([])
		LampKit.hoop(h, Transform3D(LampKit.FLAT, Vector3(0, 0.018, 0)), 0.078, BLUE, 1.3, {"each": 0.061, "wide": 0.010, "high": 0.014, "collar": 0.003, "throw": 0.0})
		h.add(RangeKit.round_bar(0.058, 0.014, 24), Transform3D(Basis.IDENTITY, Vector3(0, 0.027, 0)), ShipKit.metal(Color("1a2129"), 0.4, 0.4, "satin"), false)
		h.done(at)
		cups.append(at)
	info.channel_pads = cups
	var board := ShipKit.board(pivot, "Board12", "REGIMENT CHANNELS", Vector3(0, 2.5, dist - 0.16), 0.0, Color("ffc85a"), 1.3)
	board.scale.x *= 1.4
	(board.get_child(-1) as Node3D).scale.x /= 1.4
	info.channels = []
	for x in [-1.1, 0.0, 1.1]:
		info.channels.append(_xf(pivot, Transform3D(Basis.IDENTITY, Vector3(x, 0, dist - 0.35))).origin)


## A standing terminal from the kit, its back to the wall. The corner
## pillars and their plinths start 2.78 m along the wall, so its outer edge
## stays inside 2.7.
const TERMINAL_AT := 2.3
static func _terminal(pivot: Node3D, x: float, dist: float, info: Dictionary) -> void:
	var c := EnvProps.kit("Prop_Computer", Color(0.55, 0.6, 0.7))
	if c == null:
		return
	pivot.add_child(c)
	c.position = Vector3(x, 0, dist - 0.34)
	c.rotation.y = PI
	_solid(info, _xf(pivot, c.transform), Vector3(0.78, 0, 0.6), 1.0)


## A console desk along the wall, with a sloped top and rows of round red and
## white buttons, like the Clone Wars' consoles. Tactical walls get a glass pane
## over the desk (wall 7's shows a Venator, with a hologram of one turning over
## the desk); the crew bank shows two recon feeds in visor frames between a
## radar and a red targeting tube; the short bank by Rook runs a targeting
## computer and a pink bar graph.
static func _console(pivot: Node3D, w: float, dist: float, index: int, info: Dictionary, tactical: bool, x := 0.0) -> void:
	var desk := _box(pivot, Vector3(w, 0.92, 0.75), Vector3(x, 0.46, dist - 0.4), Models.mat(Color("121821"), 0.7, 0.45))
	desk.name = "Console"
	_solid(info, _xf(pivot, desk.transform), Vector3(w, 0, 0.8), 1.0)
	ShipKit.strip(pivot, "ShortWall_Triangles_Straight", Vector3(x - w / 2.0, 0.02, dist - 0.775), Vector3(x + w / 2.0, 0.02, dist - 0.775), Vector3.FORWARD, "war_desk", 0.84, 1.0, 2.2)
	var top := _box(pivot, Vector3(w, 0.05, 0.6), Vector3(x, 0.95, dist - 0.48), Models.mat(Color("0b0f15"), 0.5, 0.4))
	top.rotation.x = deg_to_rad(-12)
	LampKit.on(pivot, Vector3(w - 0.04, 0.022, 0.02), Vector3(x, 0.9, dist - 0.79), BLUE, 1.1, {"throw": 0.10})
	if tactical:
		RoomScreens.glass(pivot, w * 0.95, 1.6, Vector3(x, 1.82, dist - 0.2), 1 if index == 7 else 0, float(index))
		if index == 7:
			# A projector on a pedestal past the end of the desk, a Venator
			# turning over it (in front of the dark wall, not the glass).
			var at := Vector3(x + w / 2.0 + 0.42, 0, dist - 0.55)
			var ped := MeshInstance3D.new()
			var pm := CylinderMesh.new()
			pm.top_radius = 0.16
			pm.bottom_radius = 0.24
			pm.height = 1.0
			ped.mesh = pm
			ped.position = at + Vector3(0, 0.5, 0)
			ped.material_override = Models.mat(Color("141a23"), 0.7, 0.4)
			pivot.add_child(ped)
			LampKit.put(pivot, Transform3D(Basis(Vector3.UP, PI) * Basis(Vector3.RIGHT, -0.08), at + Vector3(0, 0.55, -0.20)), LampKit.upright(0.62, BLUE, 1.4, {"bar": 0.10, "throw": 0.0, "screws": false}))
			_solid(info, _xf(pivot, Transform3D(Basis.IDENTITY, at)), Vector3(0.5, 0, 0.5), 0.9)
			var spin := RoomScreens.holo_ship(pivot, "res://assets/models/venator.glb", at + Vector3(0, 1.0, 0), 0.58, 0.95)
			spin.rotation.z = 0.08
			info.spinners.append({"node": spin, "speed": 0.25})
	else:
		var qm := QuadMesh.new()
		qm.size = Vector2(w * 0.8, 0.75)
		var screen := MeshInstance3D.new()
		screen.mesh = qm
		screen.position = Vector3(x, 1.65, dist - 0.2)
		screen.rotation = Vector3(0, PI, 0)
		var bank := index == 2
		var tint := Color(0.55, 0.78, 1.0) if bank else Color(1.0, 0.62, 0.22)
		screen.material_override = RoomScreens.screen_material(4 if bank else 3, tint, float(index), qm.size.x / qm.size.y)
		pivot.add_child(screen)
		# A dark bezel round the screen.
		_box(pivot, Vector3(qm.size.x + 0.16, qm.size.y + 0.16, 0.1), screen.position + Vector3(0, 0, 0.06), Models.mat(DARK, 0.6, 0.4))
		if bank:
			RoomScreens.crt(pivot, Vector3(x - w * 0.38, 0.99, dist - 0.42), 1, Color(0.35, 1.0, 0.45), 2.0)
			RoomScreens.crt(pivot, Vector3(x + w * 0.38, 0.99, dist - 0.42), 5, Color.WHITE, 3.0)
		else:
			RoomScreens.crt(pivot, Vector3(x - w * 0.36, 0.99, dist - 0.42), 2, Color(1.0, 0.5, 0.85), 6.0)
	# Its keys: trays of them side by side, a block of small ones, three big ones
	# with a light under each. Some are lit, some blink, most only wait.
	var dice := RandomNumberGenerator.new()
	dice.seed = 71 + index
	var trays := maxi(1, roundi((w - 0.1) / 0.62))
	var one := (w - 0.1) / trays
	var h := RangeKit.Heap.new([])
	for t in trays:
		var caps := []
		for i in 6:
			for j in 3:
				var lights := dice.randf() < 0.30
				caps.append([Vector2(-one / 2.0 + 0.045 + i * 0.043, (1 - j) * 0.036), Vector2(0.034, 0.027),
					[RED_KEY, Color("ffb050"), Color("dfe8f2"), BLUE][dice.randi() % 4] if lights else BrigKit.CAP, dice.randi() % 40 if lights or j == 0 else -1, lights and dice.randf() < 0.45])
		for i in 3:
			var c: Color = [RED_KEY, Color("dfe8f2"), Color("ffb050"), BLUE][dice.randi() % 4]
			caps.append([Vector2(-one / 2.0 + 0.325 + i * 0.078, 0.018), Vector2(0.062, 0.062), c, dice.randi() % 40, dice.randf() < 0.35])
			caps.append([Vector2(-one / 2.0 + 0.325 + i * 0.078, -0.040), Vector2(0.050, 0.016), c if dice.randf() < 0.6 else BrigKit.CAP, -1])
		h.add(LampKit.keys(Vector2(one - 0.012, 0.142), caps), Transform3D(Basis.IDENTITY, Vector3((t - (trays - 1) / 2.0) * one, 0, 0)), null, false)
	var keys := Node3D.new()
	keys.transform = Transform3D(Basis(Vector3.RIGHT, deg_to_rad(-12)) * Basis(Vector3.UP, PI) * LampKit.FLAT, Vector3(x, 0.938, dist - 0.67))
	pivot.add_child(keys)
	h.done(keys)


## Sealed crates, supply cases and ammunition stacked in the corner (the ship's
## own modelled cargo).
static func _supply(pivot: Node3D, _width: float, dist: float, info: Dictionary) -> void:
	for e in [["crate", "Crate", Vector3(-2.15, 0, -0.75), 0.12, 1.1], ["crate", "Crate", Vector3(-2.12, 1.1, -0.78), 0.5, 0.85],
			["crate", "Crate", Vector3(-0.92, 0, -0.7), -0.08, 1.0], ["case", "Case", Vector3(0.45, 0, -0.55), 0.04, 0.95],
			["ammo", "Ammo", Vector3(0.45, 0.75, -0.55), PI / 2.0 + 0.15, 0.85], ["case", "Case", Vector3(-2.2, 0, -1.85), PI / 2.0 - 0.1, 0.9]]:
		var at: Vector3 = e[2]
		var p := ShipKit.prop(pivot, e[0], e[1], Vector3(at.x, at.y, dist + at.z), e[3], Color(0.6, 0.62, 0.66) if e[0] == "ammo" else Color(1.1, 1.1, 1.12), e[4])
		if p and at.y == 0.0:
			var s := EnvProps.size_of(p)
			_solid(info, _xf(pivot, p.transform), Vector3(s.x, 0, s.z))
			_stands(info, _xf(pivot, p.transform), Vector2(s.x, s.z) * float(e[4]))
	# A work lamp hanging over the crates.
	var lamp := OmniLight3D.new()
	lamp.light_color = Color("ffb36b")
	lamp.light_energy = 0.9
	lamp.omni_range = 3.2
	lamp.position = Vector3(-0.8, 2.6, dist - 1.2)
	pivot.add_child(lamp)
	LampKit.on(pivot, Vector3(0.5, 0.05, 0.14), Vector3(-0.8, 2.72, dist - 1.2), Color("ffcf8a"), 1.6, {"throw": 0.0, "high": 0.06})


## A weapons rack: DC-15 shaped rifles on pegs behind a lit frame, and a
## locker either side.
static func _rack(pivot: Node3D, width: float, dist: float, info: Dictionary) -> void:
	var frame := _box(pivot, Vector3(3.0, 2.2, 0.35), Vector3(0, 1.4, dist - 0.17), Models.mat(Color("10151c"), 0.6, 0.45))
	_solid(info, _xf(pivot, frame.transform), Vector3(3.0, 0, 0.45), 0.7)
	# A lit back board, so the rifles stand out against it.
	_box(pivot, Vector3(2.8, 1.9, 0.02), Vector3(0, 1.45, dist - 0.36), Models.mat(Color("1e2631"), 0.4, 0.6))
	LampKit.on(pivot, Vector3(2.9, 0.036, 0.03), Vector3(0, 2.46, dist - 0.38), Color("ffd9a0"), 1.5, {"each": 1.0, "throw": 0.35})
	LampKit.on(pivot, Vector3(2.9, 0.026, 0.03), Vector3(0, 0.38, dist - 0.38), ORANGE, 1.1, {"each": 1.0, "out": Vector3.FORWARD})
	# The real guns from the Republic weapons pack, upright on pegs, side on.
	# DC-15A rifles on the left, two DC-15S carbines over four DC-17
	# pistols in the middle, the Z-6 rotary cannon on the right.
	var face := dist - 0.37
	for x in [-1.15, -0.74]:
		_mount(pivot, "dc15a", Vector3(x, 1.42, face))
	_watch_peg(pivot, Vector3(-0.33, 1.56, face), info)
	for x in [0.12, 0.52]:
		_peg(pivot, pivot.transform, Vector3(x, 1.56, face), info, "war")
	for k in 4:
		_mount(pivot, "dc17", Vector3(0.0 + k * 0.19, 0.84, face))
	_mount(pivot, "z6", Vector3(1.1, 1.45, face))
	var spot := SpotLight3D.new()
	spot.light_color = Color("e4ecff")
	spot.light_energy = 2.8
	spot.spot_range = 3.4
	spot.spot_angle = 40.0
	var from := Vector3(0, 3.1, dist - 1.3)
	spot.transform = Transform3D(Basis.looking_at(Vector3(0, 1.3, dist) - from, Vector3.UP), from)
	pivot.add_child(spot)
	for s in [-1.0, 1.0]:
		# (two modelled lockers)
		for x in [1.86, 2.47]:
			ShipKit.prop(pivot, "locker", "LockerShut", Vector3(s * x, 0, dist - 0.3), PI)
		_solid(info, _xf(pivot, Transform3D(Basis.IDENTITY, Vector3(s * 2.17, 0, dist - 0.3))), Vector3(1.2, 0, 0.6), 1.0)


## The Republic weapons pack: DC-15A, DC-15S, DC-17, Z-6.
## In the files the barrel runs along +Z at the clone models' scale; each
## mesh's material name picks its texture (cgi_dc15a -> dc15a.jpg ...).
const WEAPON_TEX := {"cgi_dc15a": "dc15a", "cgi_dc15s": "dc15s", "cgi_dc17": "dc17", "cgi_z6": "z6",
	"cgi_bipod": "dc15a_bipod", "cgi_muzzle": "dc15a_muzzle"}
static var _weapon_mats := {}


## One of the guns at a clone's size (1.8 m), or null if its file is missing.
static func weapon(file: String) -> Node3D:
	var path := "res://assets/models/%s.fbx" % file
	if not ResourceLoader.exists(path):
		return null
	var m: Node3D = (load(path) as PackedScene).instantiate()
	for mi in m.find_children("*", "MeshInstance3D", true, false):
		if String(mi.name).contains("bipod_down"):
			mi.get_parent().remove_child(mi)   # the unfolded bipod: keep it folded
			mi.free()
			continue
		var src: Material = (mi as MeshInstance3D).mesh.surface_get_material(0)
		var key := String(src.resource_name) if src else ""
		if not _weapon_mats.has(key):
			var mat := StandardMaterial3D.new()
			mat.albedo_color = Color(0.25, 0.26, 0.28)
			var tex := "res://assets/models/%s.jpg" % WEAPON_TEX.get(key, "-")
			if ResourceLoader.exists(tex):
				mat.albedo_color = Color.WHITE
				mat.albedo_texture = load(tex)
			mat.roughness = 0.45
			mat.metallic = 0.15
			_weapon_mats[key] = mat
		(mi as MeshInstance3D).material_override = _weapon_mats[key]
	m.scale = Vector3.ONE * (1.8 / 1.42)
	var holder := Node3D.new()
	holder.add_child(m)
	return holder


## A gun upright on the rack, barrel up, side on, its middle at (x, y) and its
## back against the board at z, on a little peg.
static func _mount(pivot: Node3D, file: String, at: Vector3) -> void:
	var g := weapon(file)
	if g == null:
		return
	g.basis = Basis(Vector3(0, 0, 1), Vector3(1, 0, 0), Vector3(0, 1, 0))
	var b := Models.bounds(g, Transform3D.IDENTITY)
	var c := b.get_center()
	g.position = Vector3(at.x - c.x, at.y - c.y, at.z - b.end.z)
	pivot.add_child(g)
	_box(pivot, Vector3(0.1, 0.03, 0.1), Vector3(at.x, at.y - b.size.y / 2.0 - 0.015, at.z - 0.05), Models.mat(TRIM, 0.6, 0.4))


## The peg for the rifle of whoever's on watch (CrewRifle), with a rifle like
## his on it for while he's off somewhere else.
static func _watch_peg(pivot: Node3D, at: Vector3, info: Dictionary) -> void:
	_peg(pivot, pivot.transform, at, info, "war")
	if (info.get("pegs", []) as Array).is_empty():
		return
	info.watch_peg = info.pegs.pop_back()
	(info.watch_peg.node as Node3D).visible = false
	var spot := func(p: Vector3) -> Vector3: return _xf(pivot, Transform3D(Basis.IDENTITY, p)).origin
	info.watch_peg.merge({"post": spot.call(Vector3(at.x + 1.35, 0, at.z - 1.25)), "way": spot.call(Vector3(at.x + 1.35, 0, 0)) - spot.call(Vector3(at.x + 1.35, 0, at.z))})


## A carbine upright on its peg like the others, but one a man can hang up and
## take down (CrewRifle; CrewGuard's Military Police use all of info.pegs).
static func _peg(rack: Node3D, to_world: Transform3D, at: Vector3, info: Dictionary, room: String) -> void:
	var g := TrooperRig.blaster_model(1.8)
	if g == null:
		return
	g.basis = Basis(Vector3(0, 0, -1), Vector3(1, 0, 0), Vector3(0, -1, 0))
	var b := Models.bounds(g, Transform3D.IDENTITY)
	var c := b.get_center()
	g.position = Vector3(at.x - c.x, at.y - c.y, at.z - b.end.z)
	rack.add_child(g)
	_box(rack, Vector3(0.1, 0.03, 0.1), Vector3(at.x, at.y - b.size.y / 2.0 - 0.015, at.z - 0.05), Models.mat(TRIM, 0.6, 0.4))
	if not info.has("pegs"):
		info.pegs = []
	info.pegs.append(peg_at(g, to_world, at, room, "hub"))


## What CrewRifle has to know about a rifle on a peg: `node` the rifle, `at`
## where it hangs (world), `stop` where a man stands to reach it. `to_world`
## is the rack's own frame, `at` the middle of the rifle against the board in
## it (the board behind it, further along z).
static func peg_at(node: Node3D, to_world: Transform3D, at: Vector3, room: String, deck: String) -> Dictionary:
	var stop := Vector3(at.x + 0.04, 0, at.z - 0.63)
	return {"node": node, "at": to_world * node.transform, "rack": room,
		"stop": {"name": "the weapons rack", "room": room, "deck": deck, "kind": "line", "what": "rifle", "at": to_world * stop, "face": to_world * (stop + Vector3(0, 0, 1))}}


## The wall behind the table: a wide window out to space, with a planet.
static func _viewport_wall(pivot: Node3D, width: float, dist: float, info: Dictionary) -> void:
	var sill := 0.9
	var win_h := 3.3
	_box(pivot, Vector3(width, sill, 0.3), Vector3(0, sill / 2.0, dist), Models.mat(WALL, 0.5, 0.6))
	_box(pivot, Vector3(width, HEIGHT - sill - win_h, 0.3), Vector3(0, HEIGHT - (HEIGHT - sill - win_h) / 2.0, dist), Models.mat(WALL, 0.5, 0.6))
	ShipKit.strip(pivot, "ShortWall_Triangles_Straight", Vector3(-width / 2.0, 0, dist - 0.16), Vector3(width / 2.0, 0, dist - 0.16), Vector3.FORWARD, "war", sill, 1.0, 3.4)
	ShipKit.strip(pivot, "ShortWall_AccentStrip_Straight", Vector3(-width / 2.0, sill + win_h, dist - 0.16), Vector3(width / 2.0, sill + win_h, dist - 0.16), Vector3.FORWARD, "war", HEIGHT - sill - win_h, 1.0, 3.4)
	# A ledge under the glass with a light strip.
	var ledge := _box(pivot, Vector3(width, 0.08, 0.5), Vector3(0, sill, dist - 0.2), Models.mat(TRIM, 0.6, 0.4))
	_solid(info, _xf(pivot, ledge.transform), Vector3(width, 0, 0.5))
	LampKit.on(pivot, Vector3(width - 0.4, 0.026, 0.03), Vector3(0, sill - 0.075, dist - 0.46), BLUE, 1.2, {"out": Vector3.FORWARD})
	# Window frame struts.
	for x in [-0.5, -0.17, 0.17, 0.5]:
		_box(pivot, Vector3(0.14, win_h, 0.24), Vector3(x * width, sill + win_h / 2.0, dist - 0.05), Models.mat(TRIM, 0.7, 0.4))
	_box(pivot, Vector3(width, 0.12, 0.24), Vector3(0, sill + win_h * 0.66, dist - 0.05), Models.mat(TRIM, 0.7, 0.4))
	# Space beyond the glass. The holotable camera has a flat screen; on foot
	# it's a dome all round the room, because from the side of the window you
	# would see the flat one's edges.
	var space := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(width * 3.0, 9.0)
	space.mesh = qm
	space.position = Vector3(0, 2.6, dist + 6.0)
	space.rotation.y = PI
	var dm := ShaderMaterial.new()
	dm.shader = Shader.new()
	dm.shader.code = DOME_SHADER
	dm.set_shader_parameter("pano", SpaceSkies.texture("bluehaze"))
	dm.set_shader_parameter("turn", 0.74)       # (star clouds ahead, and its glow away to the left, where the light on that world is from)
	space.material_override = dm
	pivot.add_child(space)
	_set_layer(space, TABLE_LAYER)
	var dome := MeshInstance3D.new()
	var sph := SphereMesh.new()
	sph.radius = 60.0
	sph.height = 120.0
	sph.radial_segments = 48
	sph.rings = 24
	dome.mesh = sph
	dome.material_override = dm
	dome.position = Vector3(0, 2.6, 0)
	pivot.add_child(dome)
	_set_layer(dome, OVERHEAD_LAYER)
	info.window_space = space
	info.window_dome = dome
	# The world she's over, painted like the ones in the space battles. (Far off
	# and big, not close and small, so it hangs still while you walk about.)
	var way := Vector3(0.3, 0.7, dist + 5.5) * PLANET_OUT
	var turned := pivot.global_basis if pivot.is_inside_tree() else pivot.basis
	var planet := PlanetGlobe.make("naboo", 3.3 * PLANET_OUT, turned * -way, turned * Vector3(0.6, 0.45, -0.8), 1, 1024, "window")
	planet.position = way
	planet.basis = turned.inverse()       # (its shader counts in the world's directions)
	pivot.add_child(planet)
	_set_layer(planet, 2)
	info.window_planet = planet
	# Starlight through the glass, faintly blue.
	var glow := OmniLight3D.new()
	glow.light_color = Color("6f8fc8")
	glow.light_energy = 0.7
	glow.omni_range = 5.0
	glow.position = Vector3(0, 2.4, dist - 1.0)
	pivot.add_child(glow)
	info.window_glow = glow


## Out of the window: space, or the canyon on Anaxes. The table's flat screen
## and the walker's dome both change; the planet goes.
static func set_outside(info: Dictionary, canyon: bool) -> void:
	if not info.has("window_space"):
		return
	if bool(info.get("canyon", false)) == canyon and info.has("canyon"):
		return
	info.canyon = canyon
	for key in ["window_space", "window_dome"]:
		var m: MeshInstance3D = info[key]
		if not m.has_meta("space_mat"):
			m.set_meta("space_mat", m.material_override)
		if canyon:
			var cm := ShaderMaterial.new()
			cm.shader = Shader.new()
			cm.shader.code = CANYON_SHADER
			cm.set_shader_parameter("view", load(CANYON_VIEW))
			# (from the middle of the war room: the dome itself follows you about down in the hangar)
			var out := (info.window_space as Node3D).global_position
			out.y = 0.0
			cm.set_meta("ahead", out.normalized() if out.length() > 0.01 else Vector3.BACK)
			cm.set_shader_parameter("ahead", cm.get_meta("ahead"))
			m.material_override = cm
		else:
			m.material_override = m.get_meta("space_mat")
	(info.window_planet as Node3D).visible = not canyon
	var glow: OmniLight3D = info.get("window_glow")
	if glow:
		glow.light_color = Color("d9b08a") if canyon else Color("6f8fc8")
		glow.light_energy = 1.1 if canyon else 0.7


## The back wall: the blast door you come in by, in the kit's frame, with a
## control panel and warning lights either side.
static func _door_wall(pivot: Node3D, width: float, dist: float, info: Dictionary) -> void:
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
	# The wall, round the doorway (it's the lift, with the car waiting behind
	# it).
	var side_w := width / 2.0 - door_w / 2.0
	for s in [-1.0, 1.0]:
		_box(pivot, Vector3(side_w, HEIGHT, 0.24), Vector3(s * (door_w / 2.0 + side_w / 2.0), HEIGHT / 2.0, dist + 0.12), Models.mat(WALL, 0.5, 0.6))
		_box(pivot, Vector3(side_w - 0.3, 0.35, 0.1), Vector3(s * (door_w / 2.0 + (side_w - 0.3) / 2.0), 0.175, dist - 0.05), Models.mat(DARK, 0.6, 0.5))
	_box(pivot, Vector3(door_w, HEIGHT - door_h, 0.24), Vector3(0, (HEIGHT + door_h) / 2.0, dist + 0.12), Models.mat(WALL, 0.5, 0.6))
	for s in [-1.0, 1.0]:
		ShipKit.wall(pivot, "WallAstra_Straight_Flat", Vector3(s * 1.95, 0, dist), Vector3(s * width / 2.0, 0, dist), Vector3.FORWARD, "war", 3.0, 3.0)
	_tops(pivot, width, dist)
	# Two heavy leaves meeting in the middle, sliding into the wall's thickness
	# (ShipKit.leaves).
	var leaves := ShipKit.leaves(pivot, "Lift", Vector3(0, 0, dist + 0.1), door_w - 0.14, Color("5c6673"), ORANGE, 1)
	_solid(info, _xf(pivot, Transform3D(Basis.IDENTITY, Vector3(0, 0, dist - 0.05))), Vector3(4.6, 0, 0.5))
	# The call panels either side: up to the cockpit on the left, down to the
	# hangar on the right (as you face the door).
	var panels := []
	for s in [-1.0, 1.0]:
		var panel := ShipKit.control(pivot, Vector3(s * 2.65, 1.32, dist - 0.11), 0.0, Color("6d7a8a"), ORANGE, -1)
		panel.name = "DoorPanel"
		var up: bool = s > 0.0
		var pips := lift_arrow(panel, up)
		panels.append({"at": _xf(pivot, Transform3D(Basis.IDENTITY, Vector3(s * 2.65, 1.1, dist - 0.05))).origin, "to": "cockpit" if up else "hangar", "pips": pips})
	var warm := OmniLight3D.new()
	warm.light_color = Color("ffa860")
	warm.light_energy = 1.0
	warm.omni_range = 4.0
	warm.position = Vector3(0, 3.9, dist - 0.8)
	pivot.add_child(warm)
	LampKit.on(pivot, Vector3(1.6, 0.10, 0.2), Vector3(0, 4.0, dist - 0.2), Color("ffcf8a"), 1.6, {"out": Vector3.FORWARD, "each": 9.0})
	# The car behind the doors.
	var car_at := Vector3(0, 0, dist + 0.24 + 1.25)
	lift_car(pivot, car_at, door_w + 0.3, door_h + 0.3, 2.5)
	var out := _xf(pivot, Transform3D(Basis.IDENTITY, Vector3(0, 0, -1))).origin - _xf(pivot, Transform3D.IDENTITY).origin
	info.lift = {"leaves": leaves, "open": 0.0, "panels": panels,
		"car": _xf(pivot, Transform3D(Basis.IDENTITY, car_at)).origin,
		"step": _xf(pivot, Transform3D(Basis.IDENTITY, Vector3(0, 0, dist - 1.6))).origin,
		"out_yaw": atan2(-out.x, -out.z)}


## An arrow of lit pips on a call panel's screen, pointing up or down. Returns
## each one's own paints, the way it points (light_arrow).
static func lift_arrow(panel: Node3D, up: bool) -> Array:
	var pips := []
	for k in 3:
		var own := LampKit.own(ARROW, 1.0)
		var h := RangeKit.Heap.new([])
		LampKit.strip(h, Transform3D.IDENTITY, Vector3(0.045 + 0.035 * (k if not up else 2 - k), 0.020, 0.006), Vector3(0, 0.045 + k * 0.038, -0.073), own, 1.3, {"out": Vector3.FORWARD, "throw": 0.05, "screws": false})
		h.done(panel)
		pips.append(own)
	if not up:
		pips.reverse()
	return pips


const RED_KEY := Color("ff4a3c")
const ARROW := Color("3fe07a")
const ARROW_CALL := Color("ffb52e")


## The arrow on a call panel: green, or (call) gold and running the way the
## lift would take you, because somebody that way is waiting for you.
static func light_arrow(pips: Array, call: bool, t: float) -> void:
	for k in pips.size():
		var on := fposmod(t * 1.1 - k * 0.2, 1.0)          # (one pip after the other, then a breath)
		var glow := smoothstep(0.0, 0.12, on) * (1.0 - smoothstep(0.3, 0.75, on))
		for m: ShaderMaterial in pips[k]:
			m.set_shader_parameter("tint", ARROW_CALL if call else ARROW)
			m.set_shader_parameter("power", lerpf(0.22, 1.15, glow) if call else 1.0)


## A lift car, its open side at -z (toward the doors), centre of its floor at
## `at`, w wide, h high, d deep: plates on three walls, a kick strip along their
## foot, a hand rail, and a lamp behind bars in the roof.
static func lift_car(parent: Node3D, at: Vector3, w: float, h: float, d: float) -> void:
	var car := Node3D.new()
	car.name = "LiftCar"
	car.position = at
	parent.add_child(car)
	var slab := ShipKit.metal(Color("1c232d"), 0.2, 0.6, "satin")
	var trim := ShipKit.metal(Color("39434f"), 0.3, 0.5, "satin")
	var low := ShipKit.metal(Color("4c5966"), 0.2, 0.55, "satin")
	var high := ShipKit.metal(Color("66727f"), 0.2, 0.55, "satin")
	_box(car, Vector3(w + 0.2, 0.08, d), Vector3(0, -0.04, 0), slab)
	ShipKit.deck(car, "Platform_CenterPlate", Vector2(-w / 2.0, -d / 2.0), Vector2(w / 2.0, d / 2.0), 0.004, "lift_deck", 1.3)
	# (the car's lamp is over the roof, so the ceiling carries its own bit of light)
	var roof: StandardMaterial3D = slab.duplicate()
	roof.emission_enabled = true
	roof.emission = Color("1a212b")
	_box(car, Vector3(w + 0.2, 0.08, d), Vector3(0, h + 0.04, 0), roof)
	# [the wall's middle, which way it looks, how long it is, plates side by side]
	for e in [[Vector3(0, 0, d / 2.0), Vector3.FORWARD, w, 3], [Vector3(-w / 2.0, 0, 0), Vector3.RIGHT, d, 2], [Vector3(w / 2.0, 0, 0), Vector3.LEFT, d, 2]]:
		var side := Node3D.new()
		side.transform = Transform3D(Basis.looking_at(e[1], Vector3.UP), e[0])       # (into the car is -z)
		car.add_child(side)
		var long: float = e[2]
		var n: int = e[3]
		_box(side, Vector3(long + 0.2, h, 0.1), Vector3(0, h / 2.0, 0.05), slab)
		_box(side, Vector3(long, 0.16, 0.05), Vector3(0, 0.08, -0.012), trim)
		_box(side, Vector3(long, 0.14, 0.05), Vector3(0, h - 0.07, -0.012), trim)
		for k in n:
			var x := ((k + 0.5) / n - 0.5) * (long - 0.06)
			for row in [[0.18, 0.93, low], [1.07, h - 0.16, high]]:
				_box(side, Vector3((long - 0.06) / n - 0.022, float(row[1]) - float(row[0]), 0.046), Vector3(x, (float(row[0]) + float(row[1])) / 2.0, -0.004), row[2])
			_box(side, Vector3(0.045, 0.06, 0.09), Vector3(x, 1.0, -0.035), trim)
		var rail := MeshInstance3D.new()
		var rm := CylinderMesh.new()
		rm.top_radius = 0.02
		rm.bottom_radius = 0.02
		rm.height = long - 0.16
		rm.radial_segments = 12
		rail.mesh = rm
		rail.rotation.z = PI / 2.0
		rail.position = Vector3(0, 1.0, -0.085)
		rail.material_override = ShipKit.metal(Color("8b929a"), 0.5, 0.42, "steel")
		side.add_child(rail)
		HangarBay.batch(side, 0)
	for s in [-1.0, 1.0]:
		# (the corners at the back, a line of light up each)
		_box(car, Vector3(0.07, h - 0.3, 0.07), Vector3(s * (w / 2.0 - 0.035), h / 2.0, d / 2.0 - 0.035), trim)
		LampKit.on(car, Vector3(0.022, h - 0.7, 0.02), Vector3(s * (w / 2.0 - 0.080), h / 2.0, d / 2.0 - 0.080), BLUE, 1.1, {"out": Vector3.FORWARD, "each": 0.62, "throw": 0.12}).rotation.y = s * PI / 4.0
	ShipKit.ceiling_panel(car, Vector3(0, h - 0.01, 0), w * 0.46, d * 0.42, Color("dfeaff"), 1.0)
	ShipKit.control(car, Vector3(w / 2.0 - 0.36, 1.36, d / 2.0 - 0.05), 0.0, Color("6d7a8a"), ORANGE, -1)
	# (over the roof: from under it a helmet would be white and the deck black. It
	# casts no shadow, so it is a cone whose front goes straight down along the
	# doors: nothing of the room outside is in it)
	var tip := 27.5
	var l := ShipKit.spot(car, Vector3(0, h + 1.9, -d / 2.0 + 0.04), Vector3(0, h + 1.9 - cos(deg_to_rad(tip)), -d / 2.0 + 0.04 + sin(deg_to_rad(tip))),
			Color("dfe9ff"), 5.6, tip + 1.0, h + 5.5)
	l.spot_angle_attenuation = 0.55
	l.light_specular = 0.2


## The side door in the supply wall, beside the blast door: a framed
## opening with one heavy leaf that slides into the wall as you walk up
## (the command room moves it: info.side_door).
static func _side_door(pivot: Node3D, dist: float, info: Dictionary) -> void:
	# Two modelled leaves in a bolted casing, one half of it in each room.
	var at := Vector3(SIDE_AT, 0, dist + 0.09)
	var leaves := ShipKit.leaves(pivot, "Side", at, SIDE_W, Color("66717f"), BLUE, 1 | 1 << (ANNEX_LAYER - 1))
	ShipKit.casing(pivot, info.annex, "Side", at, 0.0, Color("5a6675"), Color("66727f"), ORANGE)
	# The door control beside it, over the chest.
	ShipKit.control(pivot, Vector3(SIDE_AT - SIDE_W / 2.0 - 0.5, 1.38, dist - 0.11), 0.0, Color("6d7a8a"), Color("3fe07a"), 0, 2.0)
	info.side_door = {"leaves": leaves, "at": _xf(pivot, Transform3D(Basis.IDENTITY, Vector3(SIDE_AT, 0, dist))).origin}


## Behind the side door: a corridor running out from the room to a sealed door,
## and off its right side the bunk room, where some of your other clones are
## resting. Built in the side wall's frame. Everything here is on ANNEX_LAYER,
## lit only by its own lights; info.annex is its root (the command room hides it
## at the table) and info.bunk_spots where clones go.
static func _annex(pivot: Node3D, dist: float, info: Dictionary) -> void:
	var root := Node3D.new()
	root.name = "Annex"
	pivot.add_child(root)
	info.annex = root
	var wall := ShipKit.metal(Color("181f29"), 0.35, 0.6, "satin")
	var trim := Models.mat(TRIM, 0.6, 0.45)
	var dark := Models.mat(DARK, 0.6, 0.5)
	var z0 := dist + 0.24                  # the far face of the room's wall
	var zb := BUNK_Z.y + 0.2               # back of the bunk room
	var fm := ShaderMaterial.new()
	fm.shader = Shader.new()
	fm.shader.code = FLOOR_SHADER
	fm.set_shader_parameter("base", Vector3(0.075, 0.085, 0.1))
	fm.set_shader_parameter("plate", 1.0)
	# --- the corridor
	var hx := (HALL_X.x + HALL_X.y) / 2.0
	var hw := HALL_X.y - HALL_X.x
	var hz := (z0 + HALL_END) / 2.0
	var hl := HALL_END - z0
	_box(root, Vector3(hw + 0.2, 0.02, hl + 0.3), Vector3(hx, -0.004, hz), fm)
	_box(root, Vector3(hw + 0.2, 0.1, hl + 0.3), Vector3(hx, ANNEX_H + 0.05, hz), Models.mat(Color("0b0e13"), 0.5, 0.6))
	# The kit's panels over the slabs, plates underfoot and overhead.
	var f := float(ShipKit.DEPTH.WallAstra_Straight_Flat)
	for e in [[HALL_X.x, z0, BUNK_DOOR.x - 0.12, 1.0], [HALL_X.x, BUNK_DOOR.y + 0.12, HALL_END, 1.0],
			[HALL_X.y, z0, LOCK_DOOR.x - 0.12, -1.0], [HALL_X.y, LOCK_DOOR.y + 0.12, HALL_END, -1.0]]:
		ShipKit.wall(root, "WallAstra_Straight_Flat", Vector3(e[0], 0, e[1]), Vector3(e[0], 0, e[2]), Vector3(e[3], 0, 0), "hall", ANNEX_H, 2.8)
	ShipKit.deck(root, "Platform_CenterPlate", Vector2(HALL_X.x, z0 - 0.1), Vector2(HALL_X.y, HALL_END + 0.2), 0.012, "hall_deck", 1.7)
	ShipKit.deck(root, "Platform_DarkPlates", Vector2(HALL_X.x, z0), Vector2(HALL_X.y, HALL_END), ANNEX_H - 0.015, "ceil", 1.7, true)
	# Right wall with the locker room's doorway; left wall with the bunk room's.
	_wall_slab(root, info, Vector3(HALL_X.y + 0.1, 0, z0), Vector3(HALL_X.y + 0.1, 0, LOCK_DOOR.x), wall)
	_wall_slab(root, info, Vector3(HALL_X.y + 0.1, 0, LOCK_DOOR.y), Vector3(HALL_X.y + 0.1, 0, zb), wall)
	_box(root, Vector3(0.2, ANNEX_H - LOCK_H, LOCK_DOOR.y - LOCK_DOOR.x), Vector3(HALL_X.y + 0.1, (ANNEX_H + LOCK_H) / 2.0, (LOCK_DOOR.x + LOCK_DOOR.y) / 2.0), wall)
	ShipKit.casing(root, root, "Armoury", Vector3(HALL_X.y + 0.15, 0, (LOCK_DOOR.x + LOCK_DOOR.y) / 2.0), PI / 2.0, Color("66727f"), Color("717d80"), Color("ffcf6a"))
	# Their names on blades standing out from the wall, under the pipes, where
	# you read them walking up. Any higher and they clip into the roof.
	ShipKit.board(root, "Blade", "ARMOURY", Vector3(HALL_X.y - 0.115 - 0.47, 2.3, LOCK_DOOR.x - 0.24), PI, Color("ffc85a"), 0.9)
	ShipKit.board(root, "Blade", "BUNKS", Vector3(HALL_X.x + 0.115 + 0.47, 2.3, BUNK_DOOR.x - 0.24), 0.0, Color("ffa85a"), 0.9)
	_wall_slab(root, info, Vector3(HALL_X.x - 0.1, 0, z0), Vector3(HALL_X.x - 0.1, 0, BUNK_DOOR.x), wall)
	_wall_slab(root, info, Vector3(HALL_X.x - 0.1, 0, BUNK_DOOR.y), Vector3(HALL_X.x - 0.1, 0, zb), wall)
	_box(root, Vector3(0.2, ANNEX_H - BUNK_H, BUNK_DOOR.y - BUNK_DOOR.x), Vector3(HALL_X.x - 0.1, (ANNEX_H + BUNK_H) / 2.0, (BUNK_DOOR.x + BUNK_DOOR.y) / 2.0), wall)
	ShipKit.casing(root, root, "Bunk", Vector3(HALL_X.x - 0.1, 0, (BUNK_DOOR.x + BUNK_DOOR.y) / 2.0), -PI / 2.0, Color("66727f"), Color("8a857c"), ORANGE)
	for e in [[HALL_X.x, BUNK_DOOR, BUNK_H, 1.0, "hall"], [BUNK_X.y, BUNK_DOOR, BUNK_H, -1.0, "bunk_wall"], [HALL_X.y, LOCK_DOOR, LOCK_H, -1.0, "hall"], [LOCK_X.x, LOCK_DOOR, LOCK_H, 1.0, "lock_wall"]]:
		_over_door(root, e[0], e[1], e[2], e[3], e[4])
	_jambs(root, (HALL_X.x + BUNK_X.y) / 2.0, BUNK_DOOR, BUNK_H, Color("8a857c"))
	_jambs(root, (HALL_X.y + LOCK_X.x) / 2.0 + 0.05, LOCK_DOOR, LOCK_H, Color("717d80"))
	# Bolted arches, clear of the two doorways, a low light strip each side and a
	# pipe run along the right wall.
	for z in [z0 + 0.38, 10.68, 13.78]:
		var arch := ShipKit.fitting("Rib", Color("5a6675"), BLUE)
		root.add_child(arch)
		arch.position = Vector3(hx, 0, z)
	for e in [[HALL_X.x + f + 0.01, z0, BUNK_DOOR.x - 0.15], [HALL_X.x + f + 0.01, BUNK_DOOR.y + 0.15, HALL_END], [HALL_X.y - f - 0.01, z0, LOCK_DOOR.x - 0.15], [HALL_X.y - f - 0.01, LOCK_DOOR.y + 0.15, HALL_END]]:
		LampKit.on(root, Vector3(0.02, 0.022, float(e[2]) - float(e[1])), Vector3(e[0], 0.13, (float(e[1]) + float(e[2])) / 2.0), BLUE, 1.0, {"out": Vector3.RIGHT if float(e[0]) < hx else Vector3.LEFT, "each": 1.1})
	# Light panels between the ribs, in dark frames. (The left wall before the
	# bunk room has the crew records' board.)
	var rec_at := Vector3(HALL_X.x + f, 1.52, RECORDS_Z)
	info.records_board = RecordsBoard.place(root, rec_at, PI / 2.0)
	info.records_at = _xf(pivot, Transform3D(Basis.IDENTITY, rec_at)).origin
	for e in [[HALL_X.y, 9.85, -1.0], [HALL_X.y, 14.55, -1.0], [HALL_X.x, 14.55, 1.0]]:
		var side: float = e[2]
		RoomScreens.light_panel(root, 0.54, 0.72, Vector3(e[0] + side * f, 1.5, e[1]), side * PI / 2.0, e[1])
	for k in 2:
		var pipe := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.045
		cm.bottom_radius = 0.045
		cm.height = hl
		pipe.mesh = cm
		pipe.rotation.x = PI / 2.0
		pipe.position = Vector3(HALL_X.y - f - 0.1, 2.78 - k * 0.12, hz)
		pipe.material_override = Models.mat(Color("2a323d"), 0.7, 0.4)
		root.add_child(pipe)
	# Ceiling light panels and two lamps.
	for k in 3:
		var lz := z0 + 1.2 + k * ((hl - 2.0) / 2.0)
		ShipKit.ceiling_panel(root, Vector3(hx, ANNEX_H - 0.02, lz), 0.6, 1.0, Color("cfe4ff"), 1.3)
	for lz in [z0 + 1.2, hz, HALL_END - 0.8]:
		ShipKit.lamp(root, Vector3(hx, ANNEX_H - 0.55, lz), Color("b4cdee"), 1.15, 4.2, false)
	ShipKit.probe(root, Vector3(hx, ANNEX_H / 2.0, hz), Vector3(hw + 0.2, ANNEX_H + 0.2, hl + 0.2), Color("7f94b0"), 0.42)
	# The door at the end: into the medbay, sliding open as you come.
	for sx in [-1.0, 1.0]:
		var piece := _box(root, Vector3(0.5, ANNEX_H, 0.2), Vector3(hx + sx * 0.95, ANNEX_H / 2.0, HALL_END + 0.12), wall)
		_solid(info, _xf(pivot, piece.transform), Vector3(0.5, 0, 0.3))
	_box(root, Vector3(1.4, ANNEX_H - MED_H, 0.2), Vector3(hx, (ANNEX_H + MED_H) / 2.0, HALL_END + 0.12), wall)
	# Its name and a medic's cross on a board over it.
	var med_sign := ShipKit.board(root, "Board12", "MEDBAY", Vector3(hx, MED_H + 0.32, HALL_END - 0.0), 0.0, Color("7fe0c0"), 1.0, -0.09)
	var cross := Transform3D(Basis(Vector3.UP, PI), Vector3(0.44, 0.012, -0.046))
	LampKit.put(med_sign, cross, LampKit.pane(Vector2(0.115, 0.115), Color("d8382c"), 1.15, {"high": 0.010, "collar": 0.008, "screws": false, "lens_round": 0.012, "round": 0.014, "throw": 0.10}))
	for e in [Vector2(0.090, 0.026), Vector2(0.026, 0.090)]:
		LampKit.put(med_sign, cross.translated_local(Vector3(0, 0, 0.010)), LampKit.tube(e, Color("f6f8fa"), 1.5, {"high": 0.004, "collar": 0.002, "throw": 0.0}))
	# The medbay is a room of its own, so it can be put away while its door
	# is shut (command_room._show_rooms).
	var med := Node3D.new()
	med.name = "Medbay"
	med.set_meta("pivot", pivot)
	pivot.add_child(med)
	info.med = med
	# The leaves hang from the wall itself: neither the corridor nor the
	# medbay may take them along when it is put away, or there is a hole onto
	# the stars.
	var med_at := Vector3(hx, 0, HALL_END + 0.3)
	info.med_door = {"leaves": ShipKit.leaves(pivot, "Med", med_at, 1.4, Color("aab6bd"), Color("7fe0c0"), 1 << (ANNEX_LAYER - 1)),
		"at": _xf(pivot, Transform3D(Basis.IDENTITY, Vector3(hx, 0, HALL_END))).origin}
	ShipKit.casing(root, med, "Med", med_at, 0.0, Color("66727f"), Color("a4b0b7"), Color("7fe0c0"))
	_lay_shade(root, info, pivot.transform)
	_medbay(med, info, pivot)
	_lay_shade(med, info, pivot.transform)
	_locker_room(root, info, pivot)
	_side_door(pivot, dist, info)
	# --- the bunk room
	var bx := (BUNK_X.x + BUNK_X.y) / 2.0
	var bw := BUNK_X.y - BUNK_X.x
	var bz := (BUNK_Z.x + BUNK_Z.y) / 2.0
	var bl := BUNK_Z.y - BUNK_Z.x
	_box(root, Vector3(bw + 0.2, 0.02, bl + 0.2), Vector3(bx, -0.004, bz), fm)
	_box(root, Vector3(bw + 0.4, 0.1, bl + 0.4), Vector3(bx, ANNEX_H + 0.05, bz), Models.mat(Color("0b0e13"), 0.5, 0.6))
	_wall_slab(root, info, Vector3(BUNK_X.x - 0.1, 0, BUNK_Z.x - 0.2), Vector3(BUNK_X.x - 0.1, 0, zb), wall)
	_wall_slab(root, info, Vector3(BUNK_X.x - 0.2, 0, BUNK_Z.x - 0.1), Vector3(HALL_X.x - 0.2, 0, BUNK_Z.x - 0.1), wall)
	_wall_slab(root, info, Vector3(BUNK_X.x - 0.2, 0, BUNK_Z.y + 0.1), Vector3(HALL_X.x - 0.2, 0, BUNK_Z.y + 0.1), wall)
	# The kit's walls (the bunks and lockers stand in front of their deepest part),
	# plates on the floor and the ceiling.
	var bf := f
	ShipKit.wall(root, "WallAstra_Straight_Flat", Vector3(BUNK_X.x, 0, BUNK_Z.x), Vector3(BUNK_X.x, 0, BUNK_Z.y), Vector3.RIGHT, "bunk_wall", ANNEX_H, 2.8)
	ShipKit.wall(root, "WallAstra_Straight_Flat", Vector3(BUNK_X.x, 0, BUNK_Z.x), Vector3(BUNK_X.y, 0, BUNK_Z.x), Vector3.BACK, "bunk_wall", ANNEX_H, 2.8)
	ShipKit.wall(root, "WallAstra_Straight_Flat", Vector3(BUNK_X.x, 0, BUNK_Z.y), Vector3(BUNK_X.y, 0, BUNK_Z.y), Vector3.FORWARD, "bunk_wall", ANNEX_H, 2.8)
	for e in [[BUNK_Z.x, BUNK_DOOR.x - 0.12], [BUNK_DOOR.y + 0.12, BUNK_Z.y]]:
		ShipKit.wall(root, "WallAstra_Straight_Flat", Vector3(BUNK_X.y, 0, e[0]), Vector3(BUNK_X.y, 0, e[1]), Vector3.LEFT, "bunk_wall", ANNEX_H, 2.8)
	ShipKit.deck(root, "Platform_Metal2", Vector2(BUNK_X.x, BUNK_Z.x), Vector2(HALL_X.x, BUNK_Z.y), 0.012, "bunk_deck", 1.9)
	ShipKit.deck(root, "Platform_DarkPlates", Vector2(BUNK_X.x, BUNK_Z.x), Vector2(BUNK_X.y, BUNK_Z.y), ANNEX_H - 0.015, "ceil", 1.9, true)
	ShipKit.probe(root, Vector3(bx, ANNEX_H / 2.0, bz), Vector3(bw + 0.2, ANNEX_H + 0.2, bl + 0.2), Color("a08870"), 0.42)
	# A dim strip round the floor, like a night light.
	LampKit.on(root, Vector3(0.02, 0.022, bl - 0.2), Vector3(BUNK_X.x + bf, 0.13, bz), BLUE, 0.7, {"out": Vector3.RIGHT, "each": 1.1})
	LampKit.on(root, Vector3(bw - 0.2, 0.022, 0.02), Vector3(bx, 0.13, BUNK_Z.y - bf), BLUE, 0.7, {"out": Vector3.FORWARD, "each": 1.1})
	# Bunks: two along the far wall, four along the back and one by the
	# lockers, two men to each.
	var nth := 0
	var pods := []
	for e in [[BUNK_X.x + 0.5, 11.2, PI / 2.0], [BUNK_X.x + 0.5, 13.38, PI / 2.0], [-6.85, BUNK_Z.y - 0.5, PI], [-4.67, BUNK_Z.y - 0.5, PI],
			[-2.49, BUNK_Z.y - 0.5, PI], [-0.3, BUNK_Z.y - 0.5, PI], [-5.44, BUNK_Z.x + 0.5, 0.0]]:
		_bunk(root, info, pivot, Vector3(e[0], 0, e[1]), e[2], nth)
		pods.append(Transform3D(Basis(Vector3.UP, e[2]), Vector3(e[0], 0, e[1])))
		nth += 1
	_reading(root, pods)
	for e in [[Vector3(BUNK_X.x + 0.5, 0, 12.29), Vector2(1.0, 4.28)], [Vector3(-3.58, 0, BUNK_Z.y - 0.5), Vector2(8.64, 1.0)], [Vector3(-5.44, 0, BUNK_Z.x + 0.5), Vector2(2.1, 1.0)]]:
		_stands(info, _xf(pivot, Transform3D(Basis.IDENTITY, e[0])), e[1], 0.85)
	# The warm pipe under the ceiling, where Crowe dries his boots.
	EmptyBeds.pipe(root)
	# Lockers along the front wall.
	for k in 6:
		var lx := -3.75 + k * 0.62
		var lk_at := Vector3(lx, 0, BUNK_Z.x + bf + 0.16)
		ShipKit.prop(root, "locker", "LockerAjar" if k == 3 else "LockerShut", lk_at)
		_solid(info, _xf(pivot, Transform3D(Basis.IDENTITY, lk_at)), Vector3(0.6, 0, 0.55))
	_stands(info, _xf(pivot, Transform3D(Basis.IDENTITY, Vector3(-2.2, 0, BUNK_Z.x + bf + 0.16))), Vector2(3.7, 0.52), 0.85)
	# A girder where the old end wall stood, on a post beside the lockers.
	_box(root, Vector3(0.2, ANNEX_H, 0.24), Vector3(-4.2, ANNEX_H / 2.0, BUNK_Z.x + 0.3), trim)
	_box(root, Vector3(0.24, 0.16, bl), Vector3(-4.2, ANNEX_H - 0.08, bz), trim)
	# A bench at the far end, a box of kit by the door.
	ShipKit.prop(root, "mess_table", "Bench", BUNK_BENCH, PI / 2.0, Color(0.92, 0.92, 0.94)).scale *= Vector3(0.58, 1, 1.25)
	_solid(info, _xf(pivot, Transform3D(Basis.IDENTITY, BUNK_BENCH)), Vector3(0.62, 0, 1.55), 0.5)
	ShipKit.prop(root, "ammo", "Ammo", Vector3(0.18, 0, 10.45), 0.05, Color.WHITE, 0.8)
	_solid(info, _xf(pivot, Transform3D(Basis.IDENTITY, Vector3(0.18, 0, 10.42))), Vector3(0.9, 0, 0.5), 0.9)
	# The rota by the door: there are never enough beds for everybody.
	_rota(root, Vector3(BUNK_X.y - 0.115, 1.62, 14.0), PI / 2.0)
	# A small table with stools (the Genesis kitchen kit), a card game on it, the cards face down.
	var table := EnvProps.prop("kitchen", "table_round_small", Color(0.29, 0.31, 0.35))
	var tat := Vector3(-1.65, 0, 12.55)
	if table:
		_worn(table)
		root.add_child(table)
		table.position = tat
		table.rotation.y = 0.3
	else:
		_box(root, Vector3(1.0, 0.9, 0.9), tat + Vector3(0, 0.45, 0), dark)
	_solid(info, _xf(pivot, Transform3D(Basis(Vector3.UP, 0.3), tat)), Vector3(1.1, 0, 0.95), 0.6)
	# (the pack, what has been laid, and the other man's hand)
	var cards := Node3D.new()
	cards.position = tat + Vector3(0, 0.902, 0)
	root.add_child(cards)
	var lie := EmptyBeds.fan(5, 0.05).map(func(x: Transform3D) -> Transform3D: return Transform3D(Basis(Vector3.UP, -1.76), Vector3(-0.30, 0, -0.06)) * x)
	for k in 16:
		lie.append(Transform3D(Basis(Vector3.UP, 0.35 + 0.05 * sin(k * 2.4)), Vector3(0.17 + 0.002 * sin(k * 3.1), k * CardTable.STEP, -0.17)))
	for e in [[Vector3(0.02, 0, -0.13), 0.9], [Vector3(-0.05, 1, -0.05), 2.3], [Vector3(0.06, 2, -0.02), 1.5]]:
		lie.append(Transform3D(Basis(Vector3.UP, e[1]), e[0] * Vector3(1, CardTable.STEP, 1)))
	EmptyBeds.lay(cards, lie)
	EmptyBeds.cards(root, tat + Vector3(0, 0.902, 0), Vector3(-1.5, 0, 13.45))
	for e in [Vector3(-2.45, 0, 12.4), Vector3(-1.5, 0, 13.45)]:
		var stool := EnvProps.prop("kitchen", "stool", Color(0.29, 0.31, 0.35))
		if stool:
			_worn(stool)
			root.add_child(stool)
			stool.position = e
		_solid(info, _xf(pivot, Transform3D(Basis.IDENTITY, e)), Vector3(0.5, 0, 0.5), 0.6)
	# Two warm lamps and ceiling panels.
	for e in [Vector3(-1.0, 0, 11.4), Vector3(-2.6, 0, 13.6), Vector3(-5.9, 0, 12.6)]:
		ShipKit.ceiling_panel(root, e + Vector3(0, ANNEX_H - 0.02, 0), 1.0, 0.5, Color("ffdcb0"), 1.2)
		ShipKit.lamp(root, e + Vector3(0, ANNEX_H - 0.75, 0), Color("ffd0a0"), 1.7, 5.5, e.x > -2.0 or e.x < -5.0)
	# Where the 77th's named clones go (Cast.BUNK): [who, where (room space),
	# what they face, clip]. Halves and Dumpling's spots stay empty until
	# they've arrived.
	# Crowe, Looker and Finch are in the locker room with their helmets off,
	# Starrs and Dumpling in the mess hall (MessHall.build).
	var spots := [
		["uro", Vector3(-0.85, 0, 12.95), tat, "standing"],
		["plasma", Vector3(BUNK_X.x + 0.5 + BUNK_SEAT, 0, 13.48), Vector3(0.0, 0, 13.48), "sitting_idle"],
		["halves", Vector3(-0.2, 0, BUNK_Z.y - 0.5 - BUNK_SEAT), Vector3(-0.2, 0, 12.0), "sitting_idle"],
	]
	info.bunk_spots = []
	for sp in spots:
		info.bunk_spots.append({"who": sp[0], "at": _xf(pivot, Transform3D(Basis.IDENTITY, sp[1])).origin,
			"face": _xf(pivot, Transform3D(Basis.IDENTITY, sp[2])).origin, "anim": sp[3]})
	info.bunk_spots.append_array(info.get("lock_crew", []))
	_lay_shade(root, info, pivot.transform)
	for part in [root, med]:
		_set_layer(part, ANNEX_LAYER)
		for l in part.find_children("*", "Light3D", true, false):
			(l as Light3D).light_cull_mask = 1 << (ANNEX_LAYER - 1)


## The wall over a doorway of the annex: plates in the room's own paint, from
## the casing up to the ceiling. (x: the wall's face, way: into the room.)
static func _over_door(root: Node3D, x: float, z: Vector2, h: float, way: float, paint: String) -> void:
	var foot := Vector3(x + way * 0.1, h + 0.13, 0)
	ShipKit.strip(root, "ShortWall_MetalPlates_Straight", foot + Vector3(0, 0, z.x - 0.14), foot + Vector3(0, 0, z.y + 0.14), Vector3(way, 0, 0), paint, ANNEX_H - foot.y, 1.0, 1.7)


## Both sides of a doorway as you walk through it: three bolted plates up each,
## on a dark lining, where the casing's bare edge was.
static func _jambs(root: Node3D, x: float, z: Vector2, h: float, paint: Color) -> void:
	var plate := ShipKit.metal(Color("4a5564").lerp(paint, 0.45), 0.3, 0.6, "satin")
	var dark := ShipKit.metal(Color("1d232b"), 0.35, 0.5, "satin")
	var bolt := CylinderMesh.new()
	bolt.top_radius = 0.008
	bolt.bottom_radius = 0.009
	bolt.height = 0.008
	bolt.radial_segments = 6
	bolt.rings = 0
	var tall := (h - 0.16) / 3.0
	for s in [-1.0, 1.0]:
		var face := z.x if s < 0.0 else z.y
		_box(root, Vector3(0.33, h - 0.13, 0.012), Vector3(x, 0.03 + (h - 0.13) / 2.0, face - s * 0.004), dark)
		for k in 3:
			var mid := Vector3(x, 0.045 + tall * (k + 0.5), face - s * 0.012)
			# (split down the middle, where the wall's two halves meet)
			for side in [-1.0, 1.0]:
				_box(root, Vector3(0.143, tall - 0.022, 0.046), mid + Vector3(side * 0.079, 0, s * 0.012), plate)
				for y in [-0.5, 0.5]:
					var b := MeshInstance3D.new()
					b.mesh = bolt
					b.material_override = dark
					b.position = mid + Vector3(side * 0.118, y * (tall - 0.11), -s * 0.012)
					b.rotation.x = PI / 2.0
					root.add_child(b)


## The medbay: two beds, a bacta tank, a scanner over the second bed, cabinets,
## clean white light. Cider stands between the beds and Marker sits on the first
## one's edge yapping at him (info.med_spots, room space).
static func _medbay(root: Node3D, info: Dictionary, pivot: Node3D) -> void:
	var wall := Models.mat(Color("6c7784"), 0.25, 0.6)   # paler than the war room: a clean room
	var trim := Models.mat(TRIM, 0.6, 0.45)
	var dark := Models.mat(DARK, 0.6, 0.5)
	var white := Models.mat(Color("c9ced6"), 0.15, 0.6)
	var hx := (HALL_X.x + HALL_X.y) / 2.0
	var mx := (MED_X.x + MED_X.y) / 2.0
	var mw := MED_X.y - MED_X.x
	var mz := (MED_Z.x + MED_Z.y) / 2.0
	var ml := MED_Z.y - MED_Z.x
	var fm := ShaderMaterial.new()
	fm.shader = Shader.new()
	fm.shader.code = FLOOR_SHADER
	fm.set_shader_parameter("base", Vector3(0.2, 0.22, 0.24))
	fm.set_shader_parameter("plate", 0.8)
	_box(root, Vector3(mw + 0.2, 0.02, ml + 0.6), Vector3(mx, -0.004, mz - 0.2), fm)
	_box(root, Vector3(mw + 0.4, 0.1, ml + 0.6), Vector3(mx, ANNEX_H + 0.05, mz - 0.2), Models.mat(Color("0b0e13"), 0.5, 0.6))
	_wall_slab(root, info, Vector3(MED_X.x - 0.1, 0, MED_Z.x - 0.2), Vector3(MED_X.x - 0.1, 0, MED_Z.y + 0.1), wall)
	_wall_slab(root, info, Vector3(MED_X.y + 0.1, 0, MED_Z.x - 0.2), Vector3(MED_X.y + 0.1, 0, MED_Z.y + 0.1), wall)
	_wall_slab(root, info, Vector3(MED_X.x - 0.2, 0, MED_Z.y + 0.1), Vector3(MED_X.y + 0.2, 0, MED_Z.y + 0.1), wall)
	# The front wall either side of the corridor's door.
	_wall_slab(root, info, Vector3(MED_X.x - 0.2, 0, MED_Z.x - 0.1), Vector3(hx - 0.75, 0, MED_Z.x - 0.1), wall)
	_wall_slab(root, info, Vector3(hx + 0.75, 0, MED_Z.x - 0.1), Vector3(MED_X.y + 0.2, 0, MED_Z.x - 0.1), wall)
	_box(root, Vector3(1.5, ANNEX_H - MED_H, 0.2), Vector3(hx, (ANNEX_H + MED_H) / 2.0, MED_Z.x - 0.1), wall)
	# The kit's white panels, a rib with drawers between the two beds, and a
	# green-white strip along the skirting.
	var f := float(ShipKit.DEPTH.WallAstra_Straight_Flat)
	ShipKit.wall(root, "WallAstra_Straight_Divided", Vector3(MED_X.x, 0, MED_Z.x), Vector3(MED_X.x, 0, MED_Z.y), Vector3.RIGHT, "med", ANNEX_H)
	_solid(info, _xf(pivot, Transform3D(Basis.IDENTITY, Vector3(MED_X.x + 0.25, 0, mz))), Vector3(0.55, 0, 0.5))
	ShipKit.wall(root, "WallAstra_Straight_Flat", Vector3(MED_X.y, 0, MED_Z.x), Vector3(MED_X.y, 0, MED_Z.y), Vector3.LEFT, "med", ANNEX_H)
	ShipKit.wall(root, "WallAstra_Straight_Flat", Vector3(MED_X.x, 0, MED_Z.y), Vector3(MED_X.y, 0, MED_Z.y), Vector3.FORWARD, "med", ANNEX_H)
	for e in [[MED_X.x, hx - 0.86], [hx + 0.86, MED_X.y]]:
		ShipKit.wall(root, "WallAstra_Straight_Flat", Vector3(e[0], 0, MED_Z.x), Vector3(e[1], 0, MED_Z.x), Vector3.BACK, "med", ANNEX_H, 2.6)
	var over_door := MED_H + 0.13
	ShipKit.strip(root, "ShortWall_MetalPlates_Straight", Vector3(hx - 0.86, over_door, MED_Z.x + 0.08), Vector3(hx + 0.86, over_door, MED_Z.x + 0.08), Vector3.BACK, "med", ANNEX_H - over_door, 1.0, 1.7)
	ShipKit.deck(root, "Platform_Metal2", Vector2(MED_X.x, MED_Z.x - 0.3), Vector2(MED_X.y, MED_Z.y), 0.012, "med_deck", 1.9)
	ShipKit.deck(root, "Platform_DarkPlates", Vector2(MED_X.x, MED_Z.x), Vector2(MED_X.y, MED_Z.y), ANNEX_H - 0.015, "ceil", 1.9, true)
	ShipKit.probe(root, Vector3(mx, ANNEX_H / 2.0, mz), Vector3(mw + 0.2, ANNEX_H + 0.2, ml + 0.2), Color("b4c6d0"), 0.5)
	LampKit.on(root, Vector3(0.02, 0.022, ml - 0.3), Vector3(MED_X.y - f - 0.01, 0.13, mz), Color("8fe8c8"), 1.0, {"out": Vector3.LEFT, "each": 1.1})
	LampKit.on(root, Vector3(mw - 0.3, 0.022, 0.02), Vector3(mx, 0.13, MED_Z.y - f - 0.01), Color("8fe8c8"), 1.0, {"out": Vector3.FORWARD, "each": 1.1})
	var shell := root.get_child_count()
	# A padded examination bed for Marker with a curtain on the door's side and a
	# vital signs monitor, and an operating table under its surgical arms in the
	# middle.
	var beds: Array[Vector3] = [Vector3(MED_X.x + 1.2, 0, 17.25), Vector3(1.15, 0, 19.65)]
	ShipKit.prop(root, "med_bed", "Bed", beds[0])
	_solid(info, _xf(pivot, Transform3D(Basis.IDENTITY, beds[0])), Vector3(2.0, 0, 0.86))
	for n in ["Rail", "CurtainL"]:
		var c := EnvProps.scene_part("props/ship/curtain.glb", n)
		if c:
			root.add_child(c)
			c.position = Vector3(MED_X.x, 0.0, beds[0].z)
	ShipKit.prop(root, "curtain", "Monitor", Vector3(MED_X.x + 0.62, 0, 17.98), 0.9)
	_solid(info, _xf(pivot, Transform3D(Basis.IDENTITY, Vector3(MED_X.x + 0.62, 0, 17.98))), Vector3(0.4, 0, 0.4))
	ShipKit.prop(root, "surgery", "Table", beds[1], PI / 2.0)
	_solid(info, _xf(pivot, Transform3D(Basis.IDENTITY, beds[1])), Vector3(2.0, 0, 0.86))
	# (its head end is towards the window; what he had on his back is clear of the table's foot, a rocket launcher too)
	_bed(info, _xf(pivot, Transform3D(Basis(Vector3.UP, PI), beds[1])), "med", Vector3(0.1, 1.0, 0.0), Vector3(-0.35, 0, 0.8), Vector3(0.78, 0, 0.12), Vector3(0.8, 0, -0.65))
	var rig := EnvProps.scene_part("props/ship/surgery.glb", "Rig")
	if rig:
		root.add_child(rig)
		# (its arms folded up: whoever works at the table walks under them)
		rig.transform = Transform3D(Basis(Vector3.UP, PI / 2.0) * Basis.from_scale(Vector3(0.86, 0.58, 0.86)), beds[1] + Vector3(0, ANNEX_H - 0.12 - 2.706 * 0.58, 0))
	var over := ShipKit.spot(root, beds[1] + Vector3(0, ANNEX_H - 0.2, 0), beds[1], Color("dff4ff"), 3.0, 34.0, 3.6)
	over.light_specular = 0.6
	# (by the cabinets, clear of the desk)
	var drum_at := Vector3(MED_X.y - 1.05, 0, MED_Z.x + 0.52)
	ShipKit.prop(root, "surgery", "Drum", drum_at, 0.4)
	_solid(info, _xf(pivot, Transform3D(Basis.IDENTITY, drum_at)), Vector3(0.5, 0, 0.5))
	ShipKit.prop(root, "cart", "Cart", Vector3(MED_X.x + 0.5, 0, 20.35), PI / 2.0)
	_solid(info, _xf(pivot, Transform3D(Basis.IDENTITY, Vector3(MED_X.x + 0.5, 0, 20.35))), Vector3(0.6, 0, 1.1))
	# The scan of whoever was on the table last, on the back wall.
	ShipKit.prop(root, "scan", "Scan", Vector3(beds[1].x - 0.2, 1.25, MED_Z.y - f - 0.3), PI)
	# The bacta tank in the far corner, its terminal beside it.
	var tank_at := Vector3(MED_X.y - 0.75, 0, MED_Z.y - 0.8)
	var tank := EnvProps.prop("lab", "Tank")
	if tank:
		EnvProps.fit_height(tank, 2.6)
		root.add_child(tank)
		tank.position = tank_at
		_bacta(tank)
	else:
		var cyl := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.5
		cm.bottom_radius = 0.5
		cm.height = 2.2
		cyl.mesh = cm
		cyl.position = tank_at + Vector3(0, 1.2, 0)
		cyl.material_override = _liquid()
		root.add_child(cyl)
	_solid(info, _xf(pivot, Transform3D(Basis.IDENTITY, tank_at)), Vector3(1.2, 0, 1.2))
	info.tank = _xf(pivot, Transform3D(Basis.IDENTITY, tank_at + Vector3(0, 1.3, 0))).origin
	_annex_light(root, tank_at + Vector3(-0.6, 1.3, -0.6), Color("7ff0c0"), 0.7, 3.0)
	var term := EnvProps.prop("lab", "Terminal")
	var term_at := Vector3(MED_X.y - 2.1, 0, MED_Z.y - 0.45)
	if term:
		EnvProps.fit_height(term, 1.3)
		root.add_child(term)
		term.position = term_at
		term.rotation.y = PI
	else:
		_box(root, Vector3(0.8, 1.1, 0.5), term_at + Vector3(0, 0.55, 0), dark)
	_solid(info, _xf(pivot, Transform3D(Basis.IDENTITY, term_at)), Vector3(0.9, 0, 0.6))
	# Cabinets along the right wall, a counter with medical cases on it.
	for k in 3:
		var cz := MED_Z.x + 0.62 + k * 0.6
		ShipKit.prop(root, "locker", "LockerShut", Vector3(MED_X.y - f - 0.27, 0, cz), -PI / 2.0, Color(1.9, 1.85, 1.75))
		_solid(info, _xf(pivot, Transform3D(Basis.IDENTITY, Vector3(MED_X.y - 0.3, 0, cz))), Vector3(0.6, 0, 0.58))
	var counter_at := Vector3(MED_X.y - f - 0.32, 0, MED_Z.x + 3.22)
	_box(root, Vector3(0.6, 0.82, 1.9), counter_at + Vector3(0.02, 0.45, 0), ShipKit.metal(Color("8d9aa3"), 0.2, 0.55, "satin"))
	_box(root, Vector3(0.68, 0.05, 1.96), counter_at + Vector3(0, 0.885, 0), ShipKit.metal(Color("dfe5e9"), 0.1, 0.4, "satin"))
	_box(root, Vector3(0.56, 0.08, 1.86), counter_at + Vector3(0.04, 0.04, 0), dark)
	for k in 3:
		for d in 3:
			_box(root, Vector3(0.02, 0.22, 0.58), counter_at + Vector3(-0.29, 0.22 + d * 0.25, -0.62 + k * 0.62), ShipKit.metal(Color("c3ccd2"), 0.2, 0.5, "satin"))
			_box(root, Vector3(0.03, 0.02, 0.2), counter_at + Vector3(-0.31, 0.28 + d * 0.25, -0.62 + k * 0.62), dark)
	_solid(info, _xf(pivot, Transform3D(Basis.IDENTITY, counter_at)), Vector3(0.64, 0, 1.9))
	ShipKit.prop(root, "ammo", "Ammo", counter_at + Vector3(0, 0.91, -0.35), 0.15, Color.WHITE, 0.55)
	ShipKit.prop(root, "tray", "Tray", counter_at + Vector3(-0.05, 0.915, 0.45), 1.45, Color(2.2, 2.3, 2.4))
	for k in 5:
		var jar := MeshInstance3D.new()
		var jm := CylinderMesh.new()
		jm.top_radius = 0.028
		jm.bottom_radius = 0.028
		jm.height = 0.13
		jar.mesh = jm
		jar.material_override = Models.mat([Color("5fb8a8"), Color("c8d4dc"), Color("b84a3a")][k % 3], 0.0, 0.25)
		jar.position = counter_at + Vector3(0.14, 0.975, 0.32 + k * 0.085)
		root.add_child(jar)
	# Clean, cool light.
	for k in 2:
		var lz := MED_Z.x + 1.6 + k * 2.6
		# (their shadows faint: he who lies on the table is close under it, and his lay across the deck twice his size)
		ShipKit.lamp(root, Vector3(mx - 0.4, ANNEX_H - 0.8, lz), Color("e6f0ff"), 1.5, 6.5, lz > MED_Z.x + 2.5).shadow_opacity = 0.35
	# (The second panel hangs over the desks: further in it would go through
	# the surgical arms' ring, which has a lamp of its own.)
	ShipKit.ceiling_panel(root, Vector3(mx - 0.4, ANNEX_H - 0.02, MED_Z.x + 1.5), 1.8, 0.9, Color("eef6ff"), 1.7)
	ShipKit.ceiling_panel(root, Vector3(3.75, ANNEX_H - 0.02, 19.1), 0.9, 1.8, Color("eef6ff"), 1.7)
	for k in 7:
		var out := Vector3.ZERO if k == 6 else Vector3(0.29, 0, 0).rotated(Vector3.UP, k * TAU / 6.0)
		LampKit.put(root, Transform3D(Basis(Vector3.RIGHT, Vector3.BACK, Vector3.DOWN), beds[1] + Vector3(0, ANNEX_H - 0.04, 0) + out), LampKit.stud(0.10 if k < 6 else 0.13, Color("f2fbff"), 3.2, {"throw": 0.0}))
	# The one lamp with a shadow hangs in the middle of all this: the arms, the
	# screen, a drip stand lay on the pale walls bigger than they are, with
	# stepped edges. So only the men throw one (and the walls, for the rooms next
	# door), and what stands on the deck has a soft dark under it.
	for i in range(shell, root.get_child_count()):
		_no_shadow(root.get_child(i))
	_shade(root, [
		[beds[1], Vector2(1.9, 0.86), 0.0, 0.42, 0.42], [beds[1] + Vector3(0.02, 0, 0), Vector2(0.62, 0.62), 0.0, 0.6, 0.14],
		[beds[0], Vector2(1.8, 0.74), 0.0, 0.55, 0.30],
		[Vector3(MED_X.x + 0.62, 0, 17.98), Vector2(0.42, 0.42), 0.0, 0.45, 0.16],
		[drum_at, Vector2(0.44, 0.44), 0.4, 0.7, 0.14],
		[Vector3(MED_X.x + 0.5, 0, 20.35), Vector2(0.5, 1.0), 0.0, 0.5, 0.22],
		[tank_at, Vector2(1.0, 1.0), 0.0, 0.7, 0.24], [term_at, Vector2(0.86, 0.6), 0.0, 0.7, 0.20],
		[Vector3(MED_X.y - f - 0.27, 0, MED_Z.x + 1.22), Vector2(0.52, 1.80), 0.0, 0.7, 0.20], [counter_at, Vector2(0.62, 1.92), 0.0, 0.7, 0.20]])
	# Where Cider stands and Marker sits (room space).
	var marker_at := beds[0] + Vector3(0.25, 0.18, 0.12)   # well onto the mattress
	var cider_at := Vector3(beds[0].x + 0.55, 0, 18.5)
	info.med_spots = {
		"pike": {"at": _xf(pivot, Transform3D(Basis.IDENTITY, cider_at)).origin, "face": _xf(pivot, Transform3D(Basis.IDENTITY, marker_at)).origin},
		"sully": {"at": _xf(pivot, Transform3D(Basis.IDENTITY, marker_at)).origin, "face": _xf(pivot, Transform3D(Basis.IDENTITY, marker_at + Vector3(0, 0, 1))).origin},
	}


## The armoury locker room: lockers down the far wall and along the back, a
## couple standing open with armour inside, a bench down the middle. Some of the
## men have their helmets off. Rook leans on the lockers; the lockers open the
## Armoury.
## info.lock_spots (world): rook, the clones' places, where the loose
## helmets go.
static func _locker_room(root: Node3D, info: Dictionary, pivot: Node3D) -> void:
	var wall := Models.mat(Color("1a212b"), 0.5, 0.6)
	var trim := Models.mat(TRIM, 0.6, 0.45)
	var dark := Models.mat(DARK, 0.6, 0.5)
	var locker := Models.mat(Color("3a4452"), 0.55, 0.45)
	var white := Models.mat(Color("d8dce2"), 0.1, 0.6)
	var lx := (LOCK_X.x + LOCK_X.y) / 2.0
	var lw := LOCK_X.y - LOCK_X.x
	var lz := (LOCK_Z.x + LOCK_Z.y) / 2.0
	var ll := LOCK_Z.y - LOCK_Z.x
	var fm := ShaderMaterial.new()
	fm.shader = Shader.new()
	fm.shader.code = FLOOR_SHADER
	fm.set_shader_parameter("base", Vector3(0.09, 0.1, 0.115))
	fm.set_shader_parameter("plate", 1.0)
	_box(root, Vector3(lw + 0.3, 0.02, ll + 0.2), Vector3(lx - 0.05, -0.004, lz), fm)
	_box(root, Vector3(lw + 0.4, 0.1, ll + 0.4), Vector3(lx, ANNEX_H + 0.05, lz), Models.mat(Color("0b0e13"), 0.5, 0.6))
	_wall_slab(root, info, Vector3(LOCK_X.y + 0.1, 0, LOCK_Z.x - 0.2), Vector3(LOCK_X.y + 0.1, 0, LOCK_Z.y + 0.2), wall)
	_wall_slab(root, info, Vector3(HALL_X.y + 0.2, 0, LOCK_Z.x - 0.1), Vector3(LOCK_X.y + 0.2, 0, LOCK_Z.x - 0.1), wall)
	_wall_slab(root, info, Vector3(HALL_X.y + 0.2, 0, LOCK_Z.y + 0.1), Vector3(LOCK_X.y + 0.2, 0, LOCK_Z.y + 0.1), wall)
	# The kit's panels where no locker stands, plates and lamps.
	for e in [[LOCK_Z.x, LOCK_DOOR.x - 0.12], [LOCK_DOOR.y + 0.12, LOCK_Z.y]]:
		ShipKit.wall(root, "WallAstra_Straight_Flat", Vector3(LOCK_X.x, 0, e[0]), Vector3(LOCK_X.x, 0, e[1]), Vector3.RIGHT, "lock_wall", ANNEX_H, 2.8)
	ShipKit.wall(root, "WallAstra_Straight_Flat", Vector3(LOCK_X.x, 0, LOCK_Z.x), Vector3(LOCK_X.y, 0, LOCK_Z.x), Vector3.BACK, "lock_wall", ANNEX_H, 2.8)
	ShipKit.wall(root, "WallAstra_Straight_Flat", Vector3(LOCK_X.y, 0, LOCK_Z.x), Vector3(LOCK_X.y, 0, LOCK_Z.y), Vector3.LEFT, "lock_wall", ANNEX_H, 2.8)
	ShipKit.wall(root, "WallAstra_Straight_Flat", Vector3(LOCK_X.x, 0, LOCK_Z.y), Vector3(LOCK_X.y, 0, LOCK_Z.y), Vector3.FORWARD, "lock_wall", ANNEX_H, 2.8)
	ShipKit.deck(root, "Platform_Metal2", Vector2(LOCK_X.x - 0.2, LOCK_Z.x), Vector2(LOCK_X.y, LOCK_Z.y), 0.012, "lock_deck", 1.8)
	ShipKit.deck(root, "Platform_DarkPlates", Vector2(LOCK_X.x, LOCK_Z.x), Vector2(LOCK_X.y, LOCK_Z.y), ANNEX_H - 0.015, "ceil", 1.8, true)
	ShipKit.probe(root, Vector3(lx, ANNEX_H / 2.0, lz), Vector3(lw + 0.2, ANNEX_H + 0.2, ll + 0.2), Color("90a0a8"), 0.45)
	# Two pipes high up along the wall nothing stands against, from one side of the
	# room to the other, over the lockers.
	for e in [[2.44, 0.052, Color("4a5357")], [2.29, 0.034, Color("5d4a3c")]]:
		_pipe(root, Vector3(LOCK_X.x, e[0], LOCK_Z.x + 0.20), Vector3(LOCK_X.y, e[0], LOCK_Z.x + 0.20), e[1], e[2], 1.0, 0.09)
	# Lockers: down the far wall, and along the back. [where, yaw, open?]
	var rows := []
	for k in 8:
		rows.append([Vector3(LOCK_X.y - 0.26, 0, LOCK_Z.x + 0.45 + k * 0.6), -PI / 2.0, k == 2 or k == 5])
	for k in 5:
		rows.append([Vector3(LOCK_X.y - 0.85 - k * 0.6, 0, LOCK_Z.y - 0.26), PI, k == 3])
	var open_ones := []
	for r in rows:
		var at: Vector3 = r[0]
		var yaw: float = r[1]
		var lk := Node3D.new()
		lk.position = at
		lk.rotation.y = yaw
		root.add_child(lk)
		# Local: the door faces +z.
		_box(lk, Vector3(0.58, 0.06, 0.52), Vector3(0, 2.08, -0.02), trim)
		ShipKit.prop(lk, "locker", "LockerOpen" if r[2] else "LockerShut", Vector3.ZERO)
		if r[2]:
			# Open: a carbine on its hook inside.
			var gun := weapon("dc15s")
			if gun:
				gun.basis = Basis(Vector3(0, 0, 1), Vector3(1, 0, 0), Vector3(0, 1, 0))
				var gb := Models.bounds(gun, Transform3D.IDENTITY)
				gun.position = Vector3(0.05, 1.05, -0.05) - gb.get_center()
				lk.add_child(gun)
			open_ones.append(_xf(pivot, lk.transform))
		_solid(info, _xf(pivot, lk.transform), Vector3(0.58, 0, 0.52))
	for e in [[Vector3(LOCK_X.y - 0.26, 0, LOCK_Z.x + 2.55), Vector2(0.52, 4.8)], [Vector3(LOCK_X.y - 2.05, 0, LOCK_Z.y - 0.26), Vector2(3.0, 0.52)]]:
		_stands(info, _xf(pivot, Transform3D(Basis.IDENTITY, e[0])), e[1], 0.85)
	# Looker's shaving mirror, on the back wall's first locker.
	EmptyBeds.mirror(root, Vector3(LOCK_X.y - 0.85 - 2 * 0.6, 1.62, LOCK_Z.y - 0.55), PI)
	# The bench down the middle, its top at 0.42 m (the sitting clips).
	var bench_at := Vector3(lx - 0.2, 0, lz)
	for bz in [-0.76, 0.76]:
		ShipKit.prop(root, "mess_table", "Bench", bench_at + Vector3(0, -0.015, bz * 0.98), PI / 2.0, Color(1.15, 1.16, 1.2), 1.0).scale *= Vector3(0.575, 1, 1.25)
	_solid(info, _xf(pivot, Transform3D(Basis.IDENTITY, bench_at)), Vector3(0.6, 0, 2.7), 0.5)
	# A rack of rifles by the door.
	var rack := Node3D.new()
	rack.position = Vector3(LOCK_X.x + 0.02, 0, LOCK_Z.x + 0.68)
	rack.rotation.y = -PI / 2.0
	root.add_child(rack)
	_box(rack, Vector3(0.88, 1.7, 0.22), Vector3(0, 1.0, -0.13), dark)
	LampKit.on(rack, Vector3(0.76, 0.026, 0.03), Vector3(0, 1.8, -0.25), ORANGE, 1.2, {"out": Vector3.FORWARD})
	for x in [-0.27, 0.27]:
		_mount(rack, "dc15a", Vector3(x, 1.0, -0.24))
	_peg(rack, _xf(pivot, rack.transform), Vector3(0, 1.3, -0.24), info, "lock")
	var case_at := Vector3(LOCK_X.y - 1.16, 0, LOCK_Z.x + 0.44)       # (clear of the lockers)
	ShipKit.prop(root, "ammo", "Ammo", case_at, PI / 2.0, Color(0.80, 0.82, 0.84))
	_solid(info, _xf(pivot, Transform3D(Basis.IDENTITY, case_at)), Vector3(1.1, 0, 0.6))
	_shade(root, [[case_at, Vector2(1.03, 0.52), 0.0, 0.85, 0.10], [case_at, Vector2(1.03, 0.52), 0.0, 0.55, 0.34]])
	_solid(info, _xf(pivot, Transform3D(Basis.IDENTITY, Vector3(LOCK_X.x + 0.25, 0, LOCK_Z.x + 0.75))), Vector3(0.4, 0, 1.3), 0.6)
	# Light: two cool panels and lamps.
	for e in [Vector3(lx, 0, LOCK_Z.x + 1.4), Vector3(lx, 0, LOCK_Z.y - 1.6)]:
		ShipKit.ceiling_panel(root, e + Vector3(0, ANNEX_H - 0.02, 0), 1.6, 0.6, Color("e6f0ff"), 1.5)
		ShipKit.lamp(root, e + Vector3(0, ANNEX_H - 0.75, 0), Color("dfe9ff"), 2.0, 5.5, e.z > 12.0)
	# Where everyone goes (world). Rook leans on the lockers facing the
	# bench. Three of the 77th's named clones from the bunk room, helmets off
	# (they go with the bunk room's clones, info.lock_crew): Crowe sits on the
	# bench with his helmet beside him, Finch stands by an open locker with
	# his on the floor by his boots, turned to the room, Looker stands by the
	# bench end where he put his down.
	var rook_at := Vector3(LOCK_X.y - 0.52 - 0.17, 0, LOCK_Z.x + 0.45 + 0.5 * 0.6)
	var sit_at := bench_at + Vector3(0, 0, 0.5)
	var open1: Transform3D = open_ones[0] if not open_ones.is_empty() else Transform3D.IDENTITY
	var stand_at := Vector3(LOCK_X.y - 0.26 - 0.85, 0, LOCK_Z.x + 0.45 + 5 * 0.6)
	var lk_at := Vector3(LOCK_X.x + 1.0, 0, LOCK_Z.y - 1.1)
	var W := func(v: Vector3) -> Vector3: return _xf(pivot, Transform3D(Basis.IDENTITY, v)).origin
	# [who, where, what he faces, clip, his helmet (where, yaw)]
	var crew := [
		["crowe", sit_at, sit_at + Vector3(-1, 0, 0), "sitting_idle", bench_at + Vector3(0, 0.43, -0.25), 0.9],
		["finch", stand_at, Vector3(lx, 0, lz - 1.0), "unarmed_idle", stand_at + Vector3(0.1, 0, -0.55), -0.6],
		["looker", lk_at, Vector3(lx, 0, lz), "gest/idle_neutral", bench_at + Vector3(0.02, 0.43, 1.3), 2.4],
	]
	info.lock_crew = []
	var helmets := []
	for c in crew:
		info.lock_crew.append({"who": c[0], "at": W.call(c[1]), "face": W.call(c[2]), "anim": c[3], "bare": true})
		helmets.append([c[0], W.call(c[4]), float(c[5])])
	info.lock_spots = {
		"rook": {"at": W.call(rook_at), "face": W.call(rook_at + Vector3(-1, 0, 0))},
		# [whose, where (world), yaw]: on the bench, on the floor.
		"helmets": helmets,
		"lockers": W.call(Vector3(LOCK_X.y - 0.26, 0, lz)),
		"lockers_len": ll,
	}
	info.lock_open = open1


## A straight pipe from a to b, from wall to wall or from deck to roof: a collar
## where it goes through, and every `step` metres a clamp that holds it to the
## wall `off` behind it (the wall looks towards z+).
static func _pipe(root: Node3D, a: Vector3, b: Vector3, r: float, col: Color, step: float, off: float) -> void:
	var mat := ShipKit.metal(col, 0.35, 0.5, "satin")
	var dark := ShipKit.metal(Color("2b3239"), 0.35, 0.5, "satin")
	var way := (b - a).normalized()
	EmptyBeds._tube(root, a, b, r, mat)
	for e in [a, b]:
		EmptyBeds._tube(root, e - way * 0.03, e + way * 0.03, r * 1.7, dark)
	var n := maxi(1, roundi(a.distance_to(b) / step))
	for k in n:
		var at := a.lerp(b, (k + 0.5) / n)
		EmptyBeds._tube(root, at - way * 0.022, at + way * 0.022, r + 0.009, dark)
		_box(root, (way.abs() * 0.034) + (Vector3.ONE - way.abs() - Vector3.BACK) * r * 0.9 + Vector3(0, 0, off), at + Vector3(0, 0, -off / 2.0), dark)


## The soft dark on the deck under what stands there: [[where, how big, turned
## how far, how dark, how far it spreads], ...].
static func _shade(root: Node3D, spots: Array) -> void:
	ShipShade.lay(root, spots.map(func(e: Array) -> Array: return [Transform3D(Basis(Vector3.UP, float(e[2])), e[0]), e[1], e[3], e[4]]))


## The same for what has been noted down since the last time (_solid's `shade`,
## _stands), on `root`, whose place in the room is `x`.
static func _lay_shade(root: Node3D, info: Dictionary, x := Transform3D.IDENTITY) -> void:
	var to := x.affine_inverse()
	ShipShade.lay(root, (info.get("shade", []) as Array).map(func(e: Array) -> Array: return [to * (e[0] as Transform3D), e[1], e[2], e[3]]))
	info.shade = []


## What hangs close to a lamp, and would lie on the walls bigger than it is.
static func _no_shadow(n: Node3D) -> void:
	for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false) + ([n] if n is MeshInstance3D else []):
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## A wall in the annex from a to b (on the floor), floor to ceiling, solid.
static func _wall_slab(root: Node3D, info: Dictionary, a: Vector3, b: Vector3, mat: Material) -> void:
	var mid := (a + b) / 2.0
	var len := a.distance_to(b)
	var along_x := absf(b.x - a.x) > absf(b.z - a.z)
	var size := Vector3(len + 0.2, ANNEX_H + 0.1, 0.2) if along_x else Vector3(0.2, ANNEX_H + 0.1, len)
	var m := _box(root, size, Vector3(mid.x, (ANNEX_H + 0.1) / 2.0, mid.z), mat)
	_solid(info, _xf(root.get_meta("pivot", root.get_parent()), m.transform), Vector3(size.x, 0, size.z))


## The sleeping rota on the bunk room's wall: 14 beds, three watches (three men
## are awake at all times).
static func _rota(root: Node3D, at: Vector3, yaw: float) -> void:
	var h := Node3D.new()
	h.position = at
	h.rotation.y = yaw
	root.add_child(h)
	var b := ShipKit.fitting("BezelTall", Color("5b6878"), ORANGE)
	b.rotation.z = PI / 2.0
	b.scale = Vector3(1.2, 1.2, 1.0)
	h.add_child(b)
	var face := DotBoard.make(Vector2(0.86, 0.645), Vector2i(176, 132))
	face.position = Vector3(0, 0, -0.022)
	face.rotation.y = PI
	h.add_child(face)
	var rows := [["REST ROTA", 14, 2, Color("ffb060")]]
	for k in 3:
		rows.append([["FIRST WATCH", "SECOND WATCH", "THIRD WATCH"][k], 48 + k * 17, 1, Color("dfe6ee"), 12])
		rows.append([["0000 - 0800", "0800 - 1600", "1600 - 2400"][k], 48 + k * 17, 1, Color("8fb8dc"), 98])
	rows.append(["THREE MEN AWAKE AT ALL TIMES", 112, 1, Color("ff8a6a")])
	face.write(rows)


## A two-high bunk, 2 m long along its local x (yaw turns it), its middle on
## the floor at `at`. The lower mattress top is at 0.42 m, like Marker's
## crate, so the sitting clip sits on it.
## (nth: which of the seven it is, for the names on it.)
static func _bunk(root: Node3D, info: Dictionary, pivot: Node3D, at: Vector3, yaw: float, nth := 0) -> void:
	var b := Node3D.new()
	b.position = at
	b.rotation.y = yaw
	root.add_child(b)
	# Two sleeping pods, one on the other, their fronts to +z, on a plinth so the
	# lower mattress top is at 0.42 m. `front` turns the open side to the room for
	# the bunks along the back wall.
	_box(b, Vector3(2.1, 0.14, 0.86), Vector3(0, 0.07, 0), Models.mat(DARK, 0.5, 0.6))
	var steel := ShipKit.metal(Color("44474a"), 0.3, 0.6, "satin")
	for row in 2:
		var y: float = [0.14, 1.42][row]
		pod_paint(ShipKit.prop(b, "bunk", "Pod", Vector3(0, y, 0)), (nth * 2 + row) % 3 != 0)
		# Soft things (tools/bedding.py): no two beds next to each other are
		# left the same way, and every pillow lies as somebody threw it down.
		# The lower mattress comes out over the front of its pod, on its drawers: there
		# is no room to sit under the panel of the upper one, so that's where they
		# sit.
		var kind: String = ["Low", "Up"][row]
		var k := nth * 2 + row
		_bedding(b, "Mattress" + kind, Vector3(0, y, 0))
		_bedding(b, "Blanket%s%d" % [kind, (nth + row * 2) % 3], Vector3(0, y, 0))
		_bedding(b, "Pillow%d" % (k % 3), Vector3(0.83 + 0.012 * sin(k * 2.3), y + 0.27, 0.02 * sin(k * 1.7)), 0.11 * sin(k * 2.9 + 0.6) + (PI if k % 4 > 1 else 0.0))
		# A reading light in the pod's roof.
		LampKit.on(b, Vector3(0.46, 0.015, 0.036), Vector3(0.45, y + 0.95, 0.1), Color("ffd9a8"), 1.6, {"out": Vector3.DOWN})
	# Two drawers for their kit under it, from the deck up to the mattress, and a
	# rim along its foot. (The one in the corner has the end of another bunk
	# before its pillow: one drawer.)
	var end := 0.35 if nth == BUNK_CORNER else 0.97
	var wide := end + 0.61
	var dark := ShipKit.metal(Color("1d2024"), 0.35, 0.5, "satin")
	_box(b, Vector3(wide, 0.25, 0.10), Vector3(end - wide / 2.0, 0.165, 0.465), dark)
	_box(b, Vector3(wide + 0.012, 0.022, 0.13), Vector3(end - wide / 2.0, 0.297, 0.487), steel)
	var n := 1 if nth == BUNK_CORNER else 2
	var each := (wide - 0.03) / n
	for k in n:
		var x := end - 0.015 - each * (k + 0.5)
		_box(b, Vector3(each - 0.018, 0.215, 0.014), Vector3(x, 0.166, BUNK_DRAWER - 0.007), steel)
		# (a grip let into it)
		_box(b, Vector3(0.20, 0.036, 0.004), Vector3(x, 0.105, BUNK_DRAWER + 0.001), dark)
		_box(b, Vector3(0.19, 0.012, 0.014), Vector3(x, 0.117, BUNK_DRAWER + 0.004), steel)
	EmptyBeds.bunk(b, nth)
	# A ladder up the end, before the shelves: two rails from the plinth to the upper
	# bed's edge, held off the pods by a foot at each end.
	var rail := ShipKit.metal(Color("33373b"), 0.35, 0.55, "satin")
	for x in [-1.06, -0.79]:
		_box(b, Vector3(0.028, 1.66, 0.028), Vector3(x, 0.93, 0.515), rail)
		for y in [0.13, 1.72]:
			_box(b, Vector3(0.046, 0.05, 0.09), Vector3(x, y, 0.47), rail)
	for k in 5:
		CrewTools._rod(b, Vector3(-1.06, 0.36 + k * 0.3, 0.515), Vector3(-0.79, 0.36 + k * 0.3, 0.515), 0.013, steel)
	_solid(info, _xf(pivot, b.transform), Vector3(2.2, 0, 1.0))
	# Room for a man on the lower mattress, his helmet and his pack beside it.
	# (in the two corners he sits further from the end of the next bunk)
	var sits := -0.28 if nth in [0, BUNK_CORNER] else -0.1
	_bed(info, _xf(pivot, b.transform), "bunk", Vector3(0.22, 0.41, 0.02), Vector3(sits, 0, BUNK_SEAT), Vector3(0.68, 0, 0.66), Vector3(0.24, 0, 0.7))


static var _beds := {}          # a piece of bedding -> its Mesh
static var _cloths := {}        # what it's made of -> material
static var _pods := {}          # with grey boards? -> what a pod is painted with

## A mattress, a blanket or a pillow, in its pod's own frame.
static func _bedding(b: Node3D, name: String, at: Vector3, yaw := 0.0) -> void:
	if _beds.is_empty():
		var scene := (load("res://assets/env/props/ship/bedding.glb") as PackedScene).instantiate()
		for mi in scene.find_children("*", "MeshInstance3D", true, false):
			_beds[String(mi.name)] = (mi as MeshInstance3D).mesh
		scene.free()
		# [picture, how many of it to the metre (a blanket has one of its own), colour]
		for e in [["Mattress", "bed_linen", 4.0, Color(0.42, 0.47, 0.54)], ["Pillow", "bed_linen", 2.0, Color(0.74, 0.76, 0.79)], ["Blanket", "bed_wool", 1.0, Color(0.62, 0.62, 0.64)]]:
			var m := StandardMaterial3D.new()
			m.albedo_color = e[3]
			m.vertex_color_use_as_albedo = true
			m.albedo_texture = load(ShipKit.SKIN + String(e[1]) + ".jpg")
			m.normal_enabled = true
			m.normal_texture = load(ShipKit.SKIN + String(e[1]) + "_n.jpg")
			m.roughness = 1.0
			m.metallic_specular = 0.15
			m.uv1_scale = Vector3(e[2], e[2], 1.0)
			_cloths[e[0]] = m
	var mi := MeshInstance3D.new()
	mi.mesh = _beds.get(name)
	for kind: String in _cloths:
		if name.begins_with(kind):
			mi.material_override = _cloths[kind]
	mi.position = at
	mi.rotation.y = yaw
	b.add_child(mi)


const KEYS_LIT := 0.85         # how strongly the holotable's keys glow while you walk round it
const KEYS_LOW := 0.22         # and while you stand over the map

## The holotable, or null without its model. The keys round its rim are lit like
## buttons (tools/holotable_keys.py); their material is `keys` on it.
static func holotable(paths := ["res://assets/models/holotable.glb", "res://assets/models/holotable.gltf"]) -> Node3D:
	var table := Models.load_model(paths)
	if table == null:
		return null
	for mi: MeshInstance3D in table.find_children("*", "MeshInstance3D", true, false):
		var was := mi.get_active_material(0) as BaseMaterial3D
		if was != null and was.resource_name == "M_Screens":
			var m := was.duplicate() as BaseMaterial3D
			m.emission_texture = load("res://assets/ship/holotable_keys.jpg")
			m.emission_energy_multiplier = KEYS_LIT
			mi.set_surface_override_material(0, m)
			table.set_meta("keys", m)
	return table


## The pods' own picture is all white edges and bright orange boards: this one is
## worn and quiet (tools/bunk_panels.py), its boards rust or grey.
static func pod_paint(pod: Node3D, grey := false) -> void:
	for mi: MeshInstance3D in pod.find_children("*", "MeshInstance3D", true, false):
		if not _pods.has(grey):
			var m := mi.get_active_material(0).duplicate() as BaseMaterial3D
			m.albedo_texture = load("res://assets/ship/bunk_paint_grey.jpg" if grey else "res://assets/env/props/ship/bunk_paint.jpg")
			_pods[grey] = m
		mi.set_surface_override_material(0, _pods[grey])


## The kitchen kit's beige in ship's grey, its paint scratched and knocked off the
## edges down to the steel. (Its own picture stays: that has the seams.)
static func _worn(n: Node3D) -> void:
	var m := CineKit.shader_mat(LiveSet.PAINTED, {"own": load("res://assets/env/props/kitchen_kitchen_assets_trim1_baseColor.jpg"), "scuffed": load(LiveSet.SCUFFED),
		"col": Vector3(0.23, 0.28, 0.40), "size": 1.0, "dirt": 0.7, "rough": 0.68, "metal": 0.3, "foot": 0.5})
	for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		mi.material_override = m


## What the pods' reading lights do to the wall behind each bed: strongest at the
## top, nearer the pillow. One draw for all of them.
static func _reading(root: Node3D, bunks: Array) -> void:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.25, 0.6, 1.0])
	g.colors = PackedColorArray([Color(1, 1, 1), Color(0.55, 0.55, 0.55), Color(0.13, 0.13, 0.13), Color(0, 0, 0)])
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.65, 0.08)
	t.fill_to = Vector2(0.65, 0.95)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.albedo_texture = t
	m.albedo_color = Color(0.50, 0.38, 0.25)
	m.vertex_color_use_as_albedo = true
	var q := QuadMesh.new()
	q.size = Vector2(1.62, 0.76)
	q.material = m
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = q
	mm.instance_count = bunks.size() * 2
	for i in mm.instance_count:
		# (you look down on the lower bed: all you see of its wall is the foot of it.
		# In front of the wall's panels, which stand out 0.12 m, behind the mattress)
		var low := i % 2 == 0
		mm.set_instance_transform(i, (bunks[i / 2] as Transform3D) * Transform3D(Basis.IDENTITY, Vector3(0.2, 0.64 if low else 1.97, -0.362)))
		mm.set_instance_color(i, Color.WHITE if low else Color(0.5, 0.5, 0.5))
	var n := MultiMeshInstance3D.new()
	n.name = "ReadingLight"
	n.multimesh = mm
	root.add_child(n)


## A bed somebody can lie in (CrewRest): `mid` is the middle of its mattress,
## its pillow towards x+, `at` where he sits down on it (or stands by it), all
## in the bed's own frame.
static func _bed(info: Dictionary, x: Transform3D, room: String, mid: Vector3, at: Vector3, hat: Vector3, pack: Vector3) -> void:
	if not info.has("beds"):
		info.beds = []
	info.beds.append({"room": room, "at": x * at, "face": x * (at + Vector3(0, 0, 2.0)), "bed": x * Transform3D(Basis.IDENTITY, mid), "hat": x * hat, "pack": x * pack})


## What a man floats in: thick and lit from under and over, strings of bubbles
## rising at the glass and behind it.
const LIQUID := "
shader_type spatial;
render_mode unshaded, shadows_disabled;
uniform vec4 tint : source_color = vec4(0.12, 0.50, 0.55, 1.0);
uniform vec4 room : source_color = vec4(1.0);
varying vec3 at;
varying float mid;
float dice(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
float soft(vec2 p) {
	vec2 i = floor(p);
	vec2 f = smoothstep(0.0, 1.0, fract(p));
	return mix(mix(dice(i), dice(i + vec2(1.0, 0.0)), f.x), mix(dice(i + vec2(0.0, 1.0)), dice(i + vec2(1.0)), f.x), f.y);
}
float strings(vec2 p, float many, float size, float speed) {
	float col = floor(p.x * many);
	float s = dice(vec2(col, many));
	if (s < 0.62) return 0.0;
	float y = p.y * 9.0 - TIME * speed * (0.6 + s);
	float row = floor(y);
	float k = dice(vec2(col, row));
	vec2 q = vec2(fract(p.x * many) - 0.5 - 0.22 * sin(y * 0.8 + s * 30.0), fract(y) - 0.5);
	q.x *= 9.0 / many;
	float r = length(q);
	float big = size * (0.4 + 0.6 * k);
	return step(0.45, k) * (smoothstep(big, big * 0.75, r) * 0.35 + smoothstep(0.05, 0.0, abs(r - big * 0.85)) * 0.55);
}
void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	mid = NODE_POSITION_WORLD.y;
}
void fragment() {
	float edge = pow(1.0 - abs(dot(NORMAL, VIEW)), 1.6);
	vec3 n = INV_VIEW_MATRIX[0].xyz;
	float across = dot(at.xz - NODE_POSITION_WORLD.xz, normalize(n.xz));
	float cloud = soft(vec2(across * 5.0 + 3.0, at.y * 3.2 - TIME * 0.10)) * 0.6 + soft(vec2(across * 12.0 - TIME * 0.05, at.y * 8.0 - TIME * 0.16)) * 0.4;
	float ends = 0.55 + 0.45 * smoothstep(0.25, 1.05, abs(at.y - mid));
	float k = mix(0.70, 1.25, cloud) * mix(1.0, 0.45, edge) * ends;
	float bub = strings(vec2(across, at.y), 21.0, 0.15, 1.5) + 0.5 * strings(vec2(across + 0.31, at.y + 0.4), 34.0, 0.13, 1.0);
	ALBEDO = (tint.rgb * k + vec3(0.55, 0.95, 0.95) * bub * 0.38 * (1.0 - edge) + vec3(0.25, 0.6, 0.62) * smoothstep(0.62, 1.0, edge) * 0.35) * room.rgb;
}
"
static var _wet: ShaderMaterial


static func _liquid() -> ShaderMaterial:
	if _wet == null:
		_wet = LampKit.know(CineKit.shader_mat(LIQUID, {}), true, false)
	return _wet


## The lab's yellow tank as a bacta tank: white casing, blue-green liquid.
static func _bacta(tank: Node3D) -> void:
	for mi in tank.find_children("*", "MeshInstance3D", true, false):
		var mesh := (mi as MeshInstance3D).mesh
		for s in mesh.get_surface_count():
			var m := mi.get_active_material(s) as BaseMaterial3D
			if m == null:
				continue
			if m.resource_name.contains("Liquid"):
				mi.set_surface_override_material(s, _liquid())
			elif m.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED:
				var c := m.duplicate() as BaseMaterial3D
				c.albedo_texture = null
				c.albedo_color = Color("c9d2d8")
				c.metallic = 0.2
				c.roughness = 0.45
				mi.set_surface_override_material(s, c)


static func _annex_light(root: Node3D, at: Vector3, col: Color, energy: float, reach: float) -> void:
	var l := OmniLight3D.new()
	l.light_color = col
	l.light_energy = energy
	l.omni_range = reach
	l.omni_attenuation = 1.2
	l.position = at
	root.add_child(l)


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
	# Plates and ribs overhead.
	var plates := Node3D.new()
	room.add_child(plates)
	var step8 := 2.0 * RADIUS / 8.0
	for x in 8:
		for z in 8:
			var lo := Vector2(-RADIUS + x * step8, -RADIUS + z * step8)
			ShipKit.deck(plates, "Platform_X" if (x + z) % 3 == 0 else "Platform_DarkPlates", lo, lo + Vector2(step8, step8), HEIGHT - 0.01, "ceil_dark", step8, true)
	_set_layer(plates, OVERHEAD_LAYER)
	var pring := RangeKit.Heap.new([])
	LampKit.hoop(pring, Transform3D(BrigKit.LYING, Vector3(0, HEIGHT - 0.50, 0)), 1.06, BLUE, 1.5, {"each": 0.30, "wide": 0.070, "high": 0.035, "collar": 0.014, "throw": 0.0})
	pring.done(room)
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
		var beam := _box(over, Vector3(0.32, 0.36, r1 - r0), Vector3(sin(a) * (r0 + r1) / 2.0, HEIGHT - 0.3, cos(a) * (r0 + r1) / 2.0), Models.mat(Color("1a222c"), 0.5, 0.55))
		beam.rotation.y = a
		# Hanging lamps along the beams, between the dais and the walls.
		LampKit.on(over, Vector3(0.7, 0.05, 0.14), Vector3(sin(a) * 4.6, HEIGHT - 0.52, cos(a) * 4.6), Color("cfe4ff"), 1.5, {"throw": 0.0, "high": 0.05}).rotation.y = a + PI / 2.0
		# What they throw up at the ceiling and the upper walls: dim and blue, and
		# on nothing below, so the holotable stays what you look at.
		if i % 2 == 0:
			var up := ShipKit.lamp(over, Vector3(sin(a) * 4.6, HEIGHT - 1.5, cos(a) * 4.6), Color("8fb0e0"), UPLIGHT, 7.0, false)
			up.light_specular = 0.12
			up.light_cull_mask = 1 << (OVERHEAD_LAYER - 1)
	var ring := MeshInstance3D.new()
	var rt := TorusMesh.new()
	rt.inner_radius = 4.45
	rt.outer_radius = 4.75
	rt.rings = 96
	ring.mesh = rt
	ring.scale.y = 0.8
	ring.position.y = HEIGHT - 0.3
	ring.material_override = Models.mat(Color("1a222c"), 0.5, 0.55)
	over.add_child(ring)
	_set_layer(over, OVERHEAD_LAYER)


## Places a walking clone can go, for the crew who wander round the ship:
## info.stops gets {at, face, kind, seat} in room space from [where, what he
## faces, kind (stand, sit, lean, console, eat, sleep), seat height] rows in
## the wall's frame.
static func add_stops(info: Dictionary, pivot: Node3D, rows: Array) -> void:
	if not info.has("stops"):
		info.stops = []
	for r in rows:
		var row := {"at": _xf(pivot, Transform3D(Basis.IDENTITY, r[0])).origin,
			"face": _xf(pivot, Transform3D(Basis.IDENTITY, r[1])).origin, "kind": String(r[2])}
		if float(r[3]) > 0.0:
			row.seat = float(r[3])
		info.stops.append(row)


static func _set_layer(n: Node, layer: int) -> void:
	if n is VisualInstance3D:
		n.layers = 1 << (layer - 1)
	for c in n.get_children():
		_set_layer(c, layer)


## What turns and breathes in the room. Call every frame.
static func animate(info: Dictionary, t: float) -> void:
	for s in info.get("spinners", []):
		(s.node as Node3D).rotation.y = t * float(s.speed)
	# Things that breathe: the reactor's lamp and its glowing paint.
	for p in info.get("pulses", []):
		var e := float(p.base) + float(p.amp) * sin(t * float(p.speed))
		if p.has("light"):
			(p.light as Light3D).light_energy = e
		elif p.has("own"):
			for m: ShaderMaterial in p.own:
				m.set_shader_parameter("power", e)
		elif p.mat is ShaderMaterial:
			(p.mat as ShaderMaterial).set_shader_parameter("energy", e)
		elif (p.mat as BaseMaterial3D).emission_enabled:
			(p.mat as BaseMaterial3D).emission_energy_multiplier = e
		else:
			if not p.has("col"):
				p.col = (p.mat as BaseMaterial3D).albedo_color / float(p.base)
			(p.mat as BaseMaterial3D).albedo_color = (p.col as Color) * e


## Something the walker can't walk through (size x and z on the floor). `shade`:
## how dark the deck is under it (_lay_shade).
static func _solid(info: Dictionary, xf: Transform3D, size: Vector3, shade := 0.0) -> void:
	info.boxes.append(HubWalk.box_from(xf, size))
	if shade > 0.0:
		_stands(info, xf, Vector2(size.x, size.z), shade)


## Something that stands on the deck, for its shade alone.
static func _stands(info: Dictionary, xf: Transform3D, size: Vector2, shade := 1.0) -> void:
	if not info.has("shade"):
		info.shade = []
	(info.shade as Array).append_array(ShipShade.under(Transform3D(xf.basis, Vector3(xf.origin.x, 0, xf.origin.z)), size, shade))


## A child's transform in room space (pivot sits at the room's origin).
static func _xf(pivot: Node3D, local: Transform3D) -> Transform3D:
	return pivot.transform * local


static func _box(parent: Node3D, size: Vector3, pos: Vector3, mat: Material) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = ShipKit.box(size)
	m.position = pos
	m.material_override = ShipKit.dressed(mat)   # scuffed paint, cut edges
	parent.add_child(m)
	return m


static func _emit(col: Color, energy: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = col * energy
	return m
