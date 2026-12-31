class_name VetFront
extends RefCounted
## The front of 1140 Prism Court, one house in a row of houses: a porch you go
## up into by six steps, the glass doors at the back of it, over the porch the
## same floor of windows and the same tower as its neighbours have, and its
## number on the beam, no bigger than theirs. It is seen from the street in
## the evening, from the pilot's run at night, and from the lobby behind it.
##
## 13 metres wide, facing +z, the middle of its door at the origin. The row's
## line of fronts is at z = 3 (ROW), the steps go down to z = 5 (the street
## there is 0.9 m lower).

const WIDE := 13.0
const DOWN := 0.9
const STEPS_TO := 5.0
const ROW := 3.0                 # the front of the houses beside it
const BEAM := 3.45               # over the porch: from here ...
const TOP := 6.55                # ... to the cornice, where the tower begins
const GLASS_W := 4.2             # half of the glass front ...
const GLASS_H := 3.8             # ... and how high it is
const DOOR_H := 2.7
const LEAF := 1.05               # one of the two doors that slide
const LANDING := 2.0             # the flat bit before the doors
const STEPS := 6
const NUMBER_Y := 3.74


## How high the ground is before the door: the landing, the steps as a slope,
## the street. (For floor_at, with z as the front has it.)
static func ground_at(z: float) -> float:
	return -DOWN * clampf((z - LANDING) / (STEPS_TO - LANDING), 0.0, 1.0)


## The top of the step somebody's boot comes down on.
static func step_at(z: float) -> float:
	if z <= LANDING:
		return 0.0
	return -DOWN * minf(1.0, ceilf((z - LANDING) / (STEPS_TO - LANDING) * STEPS) / STEPS)


## state: "evening" (whole; the doors open by themselves), "night" (locked,
## lamps off), "broken" (no glass left). body false: only the front, for the
## lobby that has a room of its own behind it.
## Gives back {node, doors: Doors, glass: [panes], solids: [[at, size, yaw], ...],
## lamps: [...], open: Callable}. front.open.call(k): the doors stand open so
## far (0 shut, 1 open), whoever is near; open.call(-1) and they see to it
## themselves again.
static func build(up: Node3D, state := "evening", body := true) -> Dictionary:
	var n := Node3D.new()
	n.name = "Front"
	up.add_child(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1140
	var day := state == "evening"
	var dark := VetKit.worn(Color("1d2836"), 2.0, 0.6, 0.45, 0.4, 0.1)
	var trim := VetKit.worn(Color("9a7638"), 2.0, 0.5, 0.3, 0.7, 0.1)
	var K := VetPortKit
	var c := K.Plot.new(n, "Stone", Vector3.ZERO)
	var st := c.solid

	# The steps, each a slab that goes in under the next, between two cheeks.
	for i in STEPS:
		var z1 := LANDING + (STEPS_TO - LANDING) * float(i + 1) / STEPS
		st.box(Vector3(WIDE - 0.9, 0.16, z1 + 0.3), Vector3(0, -0.08 - DOWN * float(i + 1) / STEPS, (z1 - 0.3) / 2.0), K.STONE if i % 2 else K.PALE)
		st.box(Vector3(WIDE - 0.9, 0.012, 0.05), Vector3(0, -DOWN * float(i + 1) / STEPS + 0.002, z1 - 0.06), K.DARK, Vector3.ZERO, 0.0)
	st.box(Vector3(WIDE - 0.9, 0.2, LANDING + 0.3), Vector3(0, -0.1, (LANDING - 0.3) / 2.0), K.PALE)
	st.box(Vector3(WIDE - 0.9, 0.012, 0.05), Vector3(0, 0.002, LANDING - 0.06), K.DARK, Vector3.ZERO, 0.0)
	st.box(Vector3(3.4, 0.02, 1.0), Vector3(0, 0.008, 0.95), K.RUBBER)
	var edge := WIDE / 2.0 - 0.25
	for s in [-1.0, 1.0]:
		st.box(Vector3(0.49, 1.2, STEPS_TO - 0.2), Vector3(s * edge, -0.45, STEPS_TO / 2.0 + 0.1), K.DEEP)
		st.box(Vector3(0.62, 0.08, STEPS_TO - 0.1), Vector3(s * edge, 0.18, STEPS_TO / 2.0 + 0.1), K.PALE)

	# The wall the doors are in: two sides, a plate over the glass.
	var side := WIDE / 2.0 - GLASS_W
	for s in [-1.0, 1.0]:
		st.box(Vector3(side, TOP, 0.5), Vector3(s * (GLASS_W + side / 2.0), TOP / 2.0, 0), K.STONE)
		st.box(Vector3(side - 0.7, 0.5, 0.1), Vector3(s * (GLASS_W + side / 2.0 + 0.3), 0.25, 0.27), K.DEEP)
		st.box(Vector3(0.626, 4.0, 0.8), Vector3(s * (GLASS_W + 0.307), 2.0, 0.42), K.DARK)
		st.box(Vector3(0.66, 0.07, 0.84), Vector3(s * (GLASS_W + 0.31), 1.1, 0.42), K.BRASS)
		# the porch's own sides, with a pier at the front like the ones the neighbours have
		st.box(Vector3(0.3, 4.2, ROW), Vector3(s * (WIDE / 2.0 - 0.15), 2.1, ROW / 2.0), K.STONE)
		st.box(Vector3(0.5, 3.9, 0.5), Vector3(s * edge, 2.1, ROW - 0.25), K.STONE)
		st.box(Vector3(0.58, 0.3, 0.58), Vector3(s * edge, 0.37, ROW - 0.25), K.DEEP)
		st.box(Vector3(0.58, 0.09, 0.58), Vector3(s * edge, BEAM - 0.05, ROW - 0.25), K.DARK)
	st.box(Vector3(GLASS_W * 2.0, 6.9 - GLASS_H, 0.5), Vector3(0, GLASS_H + (6.9 - GLASS_H) / 2.0, 0), K.STONE)
	# The beam with the number on it, the porch's ceiling, and the floor over it.
	st.box(Vector3(WIDE - 0.012, 0.62, 0.42), Vector3(0, BEAM + 0.3, ROW - 0.23), K.DARK)
	st.box(Vector3(WIDE + 0.06, 0.08, 0.6), Vector3(0, BEAM + 0.65, ROW - 0.08), K.STONE)
	st.box(Vector3(WIDE - 0.024, 0.16, ROW), Vector3(0, BEAM + 0.62, ROW / 2.0), K.DEEP, Vector3.ZERO, 0.0)
	VetWayCourt.upper(c, K.put(Vector3(0, 0, ROW)), WIDE, BEAM + 0.66, TOP, {"win_y": VetWayCourt.WIN - DOWN, "windows": 6}, rng, not day)
	var num := VetKit.words(n, "1140", Vector3(0, NUMBER_Y, ROW - 0.012), 0, 0.0062, Color("ffe2b0"), 56, 0.7 if day else 0.25)
	num.name = "Number"
	# A lamp in the ceiling, as in every porch in town.
	st.box(Vector3(0.9, 0.05, 0.2), Vector3(0, BEAM + 0.52, 1.5), K.paint("ffe0b0", 0.4, 0, 1.6 if day else 0.0), Vector3.ZERO, 0.0)

	# Glass and its bars.
	var bars := Node3D.new()
	bars.name = "Bars"
	n.add_child(bars)
	var open_w := LEAF * 2.0
	for i in 9:
		var x := -GLASS_W + i * LEAF
		var h := GLASS_H
		if absf(x) < 0.01:
			VetKit.box(bars, Vector3(0.07, h - DOOR_H, 0.12), Vector3(0, DOOR_H + (h - DOOR_H) / 2.0, 0.02), dark)
			continue
		VetKit.box(bars, Vector3(0.07, h, 0.13), Vector3(x, h / 2.0, 0.02), dark)
	VetKit.box(bars, Vector3(GLASS_W * 2.0, 0.09, 0.14), Vector3(0, DOOR_H, 0.02), dark)
	VetKit.box(bars, Vector3(GLASS_W * 2.0, 0.08, 0.14), Vector3(0, GLASS_H - 0.03, 0.02), dark)
	for s in [-1.0, 1.0]:
		var w := GLASS_W - LEAF
		VetKit.box(bars, Vector3(w, 0.05, 0.11), Vector3(s * (LEAF + w / 2.0), 1.0, 0.02), dark)
		VetKit.box(bars, Vector3(w, 0.16, 0.13), Vector3(s * (LEAF + w / 2.0), 0.08, 0.02), dark)
	var glass: Array = []
	var pane := VetKit.glass(0.10 if day else 0.14, Color(0.62, 0.8, 1.0))
	if body and day:            # (from the street: clear, a little warm from the hall behind it)
		pane = VetKit.glass(0.05, Color("d8c4a0"))
	if state != "broken":
		for s in [-1.0, 1.0]:
			var w := GLASS_W - LEAF
			glass.append(VetKit.box(n, Vector3(w, DOOR_H, 0.02), Vector3(s * (LEAF + w / 2.0), DOOR_H / 2.0, 0.02), pane))
		glass.append(VetKit.box(n, Vector3(GLASS_W * 2.0, GLASS_H - DOOR_H, 0.02), Vector3(0, (GLASS_H + DOOR_H) / 2.0, 0.02), pane))
	else:
		_teeth(n, rng)
	var doors := Doors.new()
	doors.name = "Doors"
	n.add_child(doors)
	doors.setup(state, dark, trim, pane)
	if state != "broken":
		glass.append_array(doors.panes)
	for g: MeshInstance3D in glass:
		g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# The tower it's the foot of.
	var up_there := VetPortPile.new()
	up_there.tower(rng, Vector3(0.6, TOP, -6.4), 7.4, 64.0, 6, 0.015, 0.95 if day else 0.5, 1.0, PI / 6.0)
	up_there.tower(rng, Vector3(-3.6, TOP, -13.0), 4.6, 46.0, 5, 0.06, 0.9 if day else 0.5)
	up_there.commit(n, K.city_mat(1.0), false, "Tower")
	if body:
		_body(n, day)
	var lamps: Array = []
	if day:
		lamps.append(K.light(n, Vector3(0, 3.5, 1.7), Color("ffca94"), 2.0, 6.5, false, 30))
		lamps.append(K.beam(n, Vector3(0, 3.0, -0.2), Vector3(0, -0.9, 6.0), Color("ffc983"), 2.6, 56, 9.0, false, 36))
	c.finish([])
	if not day:
		(c.node.get_child(0) as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	VetKit.weld(bars)

	var mid := GLASS_W + side / 2.0
	var solids := [[Vector3(-mid, 1, 0.1), Vector3(side, 2, 0.8), 0.0], [Vector3(mid, 1, 0.1), Vector3(side, 2, 0.8), 0.0],
		[Vector3(-(GLASS_W + 0.31), 1, 0.42), Vector3(0.62, 2, 0.8), 0.0], [Vector3(GLASS_W + 0.31, 1, 0.42), Vector3(0.62, 2, 0.8), 0.0],
		[Vector3(-(WIDE / 2.0 - 0.25), 0, STEPS_TO / 2.0 + 0.1), Vector3(0.5, 2, STEPS_TO - 0.2), 0.0], [Vector3(WIDE / 2.0 - 0.25, 0, STEPS_TO / 2.0 + 0.1), Vector3(0.5, 2, STEPS_TO - 0.2), 0.0]]
	for s in [-1.0, 1.0]:
		var w := GLASS_W - open_w / 2.0
		solids.append([Vector3(s * (LEAF + w / 2.0), 1, 0.02), Vector3(w, 2, 0.14), 0.0])
	return {"node": n, "doors": doors, "glass": glass, "bars": bars, "solids": solids, "lamps": lamps, "number": num, "open": doors.stand_open}


## What is left in the bars once the glass has gone: a jagged rim along each of
## them, with gaps in it.
static func _teeth(n: Node3D, rng: RandomNumberGenerator) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rim := func(a: Vector3, b: Vector3, inn: Vector3) -> void:
		var long := a.distance_to(b)
		var x := 0.0
		var high := 0.0
		while x < long - 0.03:
			var on := minf(x + rng.randf_range(0.03, 0.16), long)
			var to := 0.0 if on >= long else (rng.randf_range(0.0, 0.05) if rng.randf() < 0.55 else rng.randf_range(0.06, 0.26))
			if x == 0.0:
				high = rng.randf_range(0.02, 0.2)
			var p := a.lerp(b, x / long)
			var q := a.lerp(b, on / long)
			if high > 0.012 or to > 0.012:
				var edge := absf(on - x) / maxf(Vector2(on - x, to - high).length(), 0.001)      # (how much of its height is distance from its edge)
				_bit(st, [p, q, q + inn * to, p + inn * high], [high * edge, to * edge, 0.0, 0.0], inn.cross(b - a).normalized())
			x = on
			high = to
	for i in 8:
		var x0 := -GLASS_W + i * LEAF
		var door := absf(x0 + LEAF / 2.0) < LEAF
		for r in [[0.16 if not door else 0.0, DOOR_H], [DOOR_H, GLASS_H]]:
			if door and r[1] == DOOR_H:
				continue
			var lo := Vector3(x0 + 0.035, float(r[0]) + 0.045, 0.02)
			var hi := Vector3(x0 + LEAF - 0.035, float(r[1]) - 0.045, 0.02)
			rim.call(Vector3(lo.x, lo.y, lo.z), Vector3(lo.x, hi.y, lo.z), Vector3.RIGHT)
			rim.call(Vector3(hi.x, lo.y, lo.z), Vector3(hi.x, hi.y, lo.z), Vector3.LEFT)
			rim.call(Vector3(lo.x, hi.y, lo.z), Vector3(hi.x, hi.y, lo.z), Vector3.DOWN)
			rim.call(Vector3(lo.x, lo.y, lo.z), Vector3(hi.x, lo.y, lo.z), Vector3.UP)
	var mi := MeshInstance3D.new()
	mi.name = "Teeth"
	mi.mesh = st.commit()
	mi.material_override = shard_mat()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(mi)


## Some of it catches the light and most of it doesn't: 0 to 1 for a place on it.
static func glint(p: Vector3) -> float:
	return pow(fposmod(sin(p.dot(Vector3(127.1, 311.7, 74.7))) * 4375.85, 1.0), 2.5)


## One bit of broken glass, its corners in turn. edges: how far each is from the
## broken edge (metres).
static func _bit(st: SurfaceTool, at: Array, edges: Array, up: Vector3) -> void:
	var lit := Vector2(glint(at[0]), glint(at[2]))
	for i in range(1, at.size() - 1):
		for k: int in [0, i, i + 1]:
			st.set_normal(up)
			st.set_uv(Vector2(edges[k], 0.0))
			st.set_uv2(lit)
			st.add_vertex(at[k])


## ... and one that is broken all round: up from its middle to its rim.
static func shard(st: SurfaceTool, at: Array, up: Vector3) -> void:
	var mid := Vector3.ZERO
	for p: Vector3 in at:
		mid += p / at.size()
	var deep := INF
	for i in at.size():
		var p: Vector3 = at[i]
		var q: Vector3 = at[(i + 1) % at.size()]
		deep = minf(deep, (mid - p).cross((q - p).normalized()).length())
	for i in at.size():
		for e: Array in [[mid, deep], [at[i], 0.0], [at[(i + 1) % at.size()], 0.0]]:
			st.set_normal(up)
			st.set_uv(Vector2(e[1], 0.0))
			st.set_uv2(Vector2(glint(mid), glint(at[i])))
			st.add_vertex(e[0])


static var _shard: ShaderMaterial

## Broken glass, wherever it lies or flies: clear, and bright where it has broken
## and where a lamp is in it. UV.x: how far from the edge (metres); UV2: how much
## its face and that edge catch.
const SHARD := "shader_type spatial; render_mode blend_mix, cull_disabled, depth_draw_never, shadows_disabled;
uniform vec3 col : source_color = vec3(0.55, 0.74, 0.92);
void fragment() {
	float w = max(0.0035, fwidth(UV.x) * 0.9);
	float edge = 1.0 - smoothstep(0.0, w, UV.x);
	float thin = 1.0 - clamp(abs(dot(normalize(NORMAL), normalize(VIEW))), 0.0, 1.0);
	edge *= clamp(0.0035 / w + 0.2, 0.0, 1.0) * (0.12 + 0.88 * UV2.y);
	ALBEDO = col * mix(0.45, 1.0, max(edge, UV2.x)); ROUGHNESS = 0.06; METALLIC = 0.0; SPECULAR = 0.9;
	EMISSION = col * (0.03 + 0.05 * UV2.x + 0.12 * edge);
	ALPHA = clamp(0.12 + 0.30 * pow(thin, 3.0) + 0.34 * UV2.x + 0.5 * edge, 0.0, 0.9);
}"

static func shard_mat() -> ShaderMaterial:
	if _shard == null:
		_shard = CineKit.shader_mat(SHARD)
	return _shard


## The foot of the building behind the front, for whoever only sees it from the
## street: its sides, and a lobby you can look into but not walk.
static func _body(n: Node3D, day: bool) -> void:
	if day:                # (the hall has walls and a ceiling of its own, and what hangs on them)
		_hall(n)
		return
	var c := Node3D.new()
	c.name = "Body"
	n.add_child(c)
	var wall := VetKit.worn(Color("3f5676"), 4.0, 0.5, 0.45, 0.2, 0.2)
	# (thinner than the hall's own walls and in the middle of them: in one plane with those they flickered)
	for s in [-1.0, 1.0]:
		VetKit.box(c, Vector3(0.24, TOP, 18.0), Vector3(s * (WIDE / 2.0 - 0.2), TOP / 2.0 - 0.01, -9.2), wall)
	VetKit.box(c, Vector3(WIDE - 0.1, TOP, 0.24), Vector3(0, TOP / 2.0 - 0.015, -18.2), wall)
	VetKit.box(c, Vector3(WIDE - 0.1, 0.24, 18.0), Vector3(0, TOP - 0.1, -9.22), wall)
	VetKit.weld(c)


## What you see through the glass in the evening: the hall as it is (the stone,
## the pillars and the walkway of VetLobbyKit), its lamps and all that stands in
## it, without shadows: you walk in at its doors before the picture goes, and
## come out of the dark in the same hall. From the other end of the court there's
## a warm glow in its place.
static func _hall(up: Node3D) -> void:
	var c := Node3D.new()
	c.name = "Hall"
	up.add_child(c)
	c.position.y = -0.006            # (its floor a hair under the sill, its mat a hair over it)
	VetLobbyKit.room(c, false)
	for i in VetLobbyKit.PILLARS.size():
		VetLobbyKit.pillar(c, VetLobbyKit.PILLARS[i], 0, i + 1, true)
	VetLobbyKit.bench(c, Vector3(0.2, 0, -5.8))
	VetLobbyKit.planter(c, Vector3(-5.0, 0, -6.2), Vector3(1.6, 0.66, 0.95), 0.0, 1.05, 2)
	VetLobbyKit.planter(c, Vector3(5.0, 0, -5.9), Vector3(1.6, 0.66, 0.95), 0.0, 1.05, 5)
	VetLobbyKit.planter(c, Vector3(-0.4, 0, -17.35), Vector3(1.1, 0.6, 0.7), 0.0, 1.0, 9)
	VetLobbyKit.planter(c, Vector3(-5.6, 0, -16.9), Vector3(1.1, 0.6, 0.9), 0.0, 1.5, 11)
	VetLobbyKit.desk(c, Vector3(4.9, 0, -13.4), false)
	VetLobbyKit.trolley(c, Vector3(-5.6, 0, -8.6), 90.0)
	VetLobbyThings.furnish(c, false)
	for g: GeometryInstance3D in c.find_children("*", "GeometryInstance3D", true, false):
		g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		g.visibility_range_end = SEE_IN
	var far := VetKit.box(up, Vector3(GLASS_W * 2.0, GLASS_H - 0.2, 0.05), Vector3(0, GLASS_H / 2.0, -1.2), VetLobbyKit.glow(Color("a07c50"), 0.5))
	far.name = "FarHall"
	far.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	far.visibility_range_begin = SEE_IN
	VetPortKit.light(up, Vector3(0, 4.6, -4.2), Color("ffb870"), 16.0, 12.0, false, SEE_IN - 8.0)
	VetPortKit.light(up, Vector3(0, 4.2, -12.0), Color("ffb870"), 15.0, 12.0, false, SEE_IN - 8.0)

const SEE_IN := 40.0


## The two doors in the middle of the glass. In the evening they open by
## themselves for whoever comes near (the camera, and anybody in `who`); at
## night they're locked. want: 0 or 1 to say so yourself, -1 = by themselves.
class Doors:
	extends Node3D
	const REACH := 3.1
	const SECS := 0.85
	var who: Array = []              ## figures it opens for besides you
	var want := -1.0
	var locked := false
	var panes: Array = []
	var gone := false                ## no doors left
	var _leaf: Array[Node3D] = []
	var _t := 0.0                    # 0 shut, 1 open
	var _to := 0.0
	var _rattle := 0.0

	func setup(state: String, dark: Material, trim: Material, pane: Material) -> void:
		locked = state != "evening"
		gone = state == "broken"
		for s in [-1.0, 1.0]:
			var l := Node3D.new()
			l.name = "Leaf"
			add_child(l)
			l.position.z = -0.16       # (they slide away behind the bars)
			_leaf.append(l)
			if gone:
				continue
			for x in [0.035, VetFront.LEAF - 0.045]:
				VetKit.box(l, Vector3(0.07, VetFront.DOOR_H - 0.06, 0.05), Vector3(s * x, VetFront.DOOR_H / 2.0 - 0.02, 0.05), dark)
			for y in [0.09, 1.0, VetFront.DOOR_H - 0.08]:
				VetKit.box(l, Vector3(VetFront.LEAF - 0.06, 0.09 if y != 1.0 else 0.05, 0.05), Vector3(s * (VetFront.LEAF / 2.0), y, 0.05), dark)
			VetKit.rod(l, Vector3(s * 0.12, 0.86, 0.1), Vector3(s * 0.12, 1.42, 0.1), 0.012, trim)
			for y in [0.9, 1.38]:
				VetKit.rod(l, Vector3(s * 0.12, y, 0.1), Vector3(s * 0.12, y, 0.06), 0.008, trim)
			VetKit.weld(l)
			var g := VetKit.box(l, Vector3(VetFront.LEAF - 0.08, VetFront.DOOR_H - 0.1, 0.016), Vector3(s * (VetFront.LEAF / 2.0), VetFront.DOOR_H / 2.0, 0.05), pane)
			g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			panes.append(g)
		_set_leaves()

	## So far open, from now on (0 to 1); below 0: by themselves again.
	func stand_open(k: float) -> void:
		want = -1.0 if k < 0.0 else clampf(k, 0.0, 1.0)

	## Is there room to walk through?
	func is_open() -> bool:
		return gone or _t > 0.6

	## Somebody pulls at them and they don't give.
	func rattle() -> void:
		_rattle = 1.0
		Sfx.play_at("hit_metal", self, -10.0, 0.05, 0.8)

	## The glass has gone out of them; the frames stay.
	func smash() -> void:
		gone = true
		for l in _leaf:
			l.visible = false
		panes = []

	func _process(delta: float) -> void:
		if gone:
			set_process(false)
			return
		var to := want
		if to < 0.0:
			to = 0.0
			if not locked:
				var near := who.duplicate()
				var cam := get_viewport().get_camera_3d()
				if cam != null:
					near.append(cam)
				for w in near:
					if is_instance_valid(w):
						var p := to_local((w as Node3D).global_position)
						if absf(p.x) < 2.4 and absf(p.z) < REACH and absf(p.y) < 4.0:
							to = 1.0
		if to != _to:
			_to = to
			Sfx.play_at("lift_doors", self, -7.0, 0.03, 1.12 if to > 0.5 else 1.0)
		if _t == _to and _rattle <= 0.0:
			return
		_t = move_toward(_t, _to, delta / SECS)
		_rattle = maxf(0.0, _rattle - delta * 2.6)
		_set_leaves()

	func _set_leaves() -> void:
		var u := TrooperRig.ease(_t) * (VetFront.LEAF - 0.1) + sin(_rattle * 40.0) * 0.012 * _rattle
		if _leaf.size() == 2:
			_leaf[0].position.x = -u
			_leaf[1].position.x = u
