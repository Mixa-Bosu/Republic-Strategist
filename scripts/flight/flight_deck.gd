class_name FlightDeck
extends RefCounted
## Where your own fighter stands in the Mixoo-1's hangar (Casper, Dec 29:
## "climbing a ladder to the second floor/catwalk area where they climb into
## the ship", "On the catwalk let's also make a terminal where you can buy
## upgrades for your ship"): two berths beside the starboard catwalk, the one
## by the ladder yours and the other your wing pilot's, a walkway out to each
## cockpit that slides back before she lifts, and between the two a balcony
## with the workshop's terminal, looking out over the pad.
##
## HangarBay.shell leaves the catwalk's rail open at GAPS; everything else of
## it is made here, in the hangar's own space.

const FLOOR := HangarBay.WALK_Y + 0.06                   ## the catwalk's deck
const EDGE := ShipDecks.HG_HALF_W - HangarBay.WALK_W     ## and its inner edge (x)
## The middle of each fighter's engines (StarFighter's own origin): yours, and
## your wing pilot's. (The tips of their folded wings end a hand's breadth
## clear of the shuttle's, and of the gunship as she swings out.)
const BERTHS := [Vector3(12.4, 3.9, 5.0), Vector3(12.4, 3.9, -4.6)]
## The walkways, behind the folded wing: from BERTHS z to here and here.
const SPUR := Vector2(0.85, 1.75)
const SPUR_OUT := 15.38                                  ## the fixed part ends here, clear of her engine
const BRIDGE := 1.06                                     ## and the sliding part reaches this much further in
## The ladder up: the middle of it at its first rung.
const LADDER := Vector3(16.24, 0.28, 10.9)
const RUNGS := 11                                        ## ... and this one is level with the catwalk
## The balcony between them, with the terminal on its edge.
const BALCONY := Rect2(15.08, -1.42, 1.22, 1.72)
const DESK := Vector3(15.36, FLOOR, -0.56)
const GAPS := [Vector2(LADDER.z - 0.42, LADDER.z + 0.42), Vector2(5.0 + 0.85, 5.0 + 1.75), Vector2(-1.42, 0.30), Vector2(-4.6 + 0.85, -4.6 + 1.75)]
## The stretch of the catwalk that's finished from below too (z).
const UNDER := Vector2(-8.6, 13.4)
## What carries her: pads under the roots of her wings, and under her engines.
const FORE := Vector3(1.1, -0.07, -1.35)
const AFT := Vector3(2.39, -0.34, 2.32)

const GRATE := "
shader_type spatial;
render_mode cull_disabled, specular_schlick_ggx;
uniform sampler2D wear : filter_linear_mipmap_anisotropic, repeat_enable;
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	// Steel bars, open between them; from far off a darker sheet.
	vec2 p = wp.xz * vec2(9.0, 26.0);
	vec2 w = fwidth(p);
	vec2 d = abs(fract(p) - 0.5);
	float far = smoothstep(0.25, 0.7, max(w.x, w.y));
	float bar = max(smoothstep(0.34 - w.x, 0.34 + w.x, d.x), smoothstep(0.27 - w.y, 0.27 + w.y, d.y));
	float s = texture(wear, wp.xz * 0.6).r;
	ALBEDO = mix(vec3(0.17, 0.18, 0.195), vec3(0.34, 0.35, 0.36), smoothstep(0.62, 0.9, s)) * mix(1.0, 0.55, far);
	ROUGHNESS = mix(0.42, 0.75, s); METALLIC = 0.55; SPECULAR = 0.5;
	ALPHA = mix(bar, 1.0, far);
	ALPHA_SCISSOR_THRESHOLD = 0.5;
}
"


static func steel() -> Material:
	return LiveSet.worn(Color("58616c"), 1.1, 0.8, 0.5, 0.5, 0.0, true)


static func pale() -> Material:
	return LiveSet.worn(Color("77818c"), 1.1, 0.7, 0.55, 0.4, 0.0, true)


static func yellow() -> Material:
	return LiveSet.worn(Color("b58a1e"), 1.1, 1.0, 0.6, 0.15, 0.0, true)


static func dark() -> Material:
	return LiveSet.worn(Color("23282f"), 1.1, 0.6, 0.6, 0.4, 0.0, true)


static func grate() -> Material:
	return CineKit.shader_mat(GRATE, {"wear": load(LiveSet.SCUFFED)})


static func build(root: Node3D, info: Dictionary) -> void:
	var on := Node3D.new()
	on.name = "FlightDeck"
	root.add_child(on)
	var me := {"root": on, "bridges": [], "ships": [], "bridge": [1.0, 1.0]}
	info["flight"] = me
	for i in BERTHS.size():
		_cradle(on, info, BERTHS[i])
		_walkway(on, me, BERTHS[i])
	_ladder(on, info)
	_balcony(on)
	_terminal(on, info)
	_under(on)
	_batch(on)
	# Light up there: a strip along the wall by each fighter, and what it gives.
	for z in [9.3, 5.9, -0.4, -3.3 - 2.9]:
		_bit(on, Vector3(0.1, 0.1, 2.4), Vector3(ShipDecks.HG_HALF_W - 0.42, FLOOR + 2.35, z), dark())
		_bit(on, Vector3(0.03, 0.06, 2.3), Vector3(ShipDecks.HG_HALF_W - 0.485, FLOOR + 2.34, z), RoomDressing._emit(Color("ffe6c4"), 1.5)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for z in [7.6, -1.9]:
		var l := OmniLight3D.new()
		l.position = Vector3(16.6, FLOOR + 2.3, z)
		l.light_color = Color("ffe2bd")
		l.light_energy = 2.0
		l.omni_range = 7.5
		l.omni_attenuation = 1.1
		l.light_specular = 0.3
		on.add_child(l)


## Boxes of one paint in one mesh for each part of the deck: a few draws
## instead of a few hundred.
static func _batch(on: Node3D) -> void:
	var heaps := {}
	for c in on.get_children():
		var m := c as MeshInstance3D
		if m == null or not String(m.name).begins_with("@") or m.material_override == null or m.get_child_count() > 0 or m.mesh.get_surface_count() != 1:
			continue
		var key := "%d/%d/%d" % [m.material_override.get_instance_id(), floori(m.position.z / 5.0), m.cast_shadow]
		if not heaps.has(key):
			heaps[key] = []
		(heaps[key] as Array).append(m)
	for key in heaps:
		var h: Array = heaps[key]
		if h.size() < 2:
			continue
		var st := SurfaceTool.new()
		for m: MeshInstance3D in h:
			st.append_from(m.mesh, 0, m.transform)
		var one := MeshInstance3D.new()
		one.name = "Batch"
		one.mesh = st.commit()
		one.material_override = h[0].material_override
		one.cast_shadow = h[0].cast_shadow
		on.add_child(one)
		for m: MeshInstance3D in h:
			on.remove_child(m)
			m.free()


static func _bit(on: Node3D, size: Vector3, at: Vector3, mat: Material, turn := Vector3.ZERO) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = ShipKit.box(size)
	m.position = at
	m.rotation = turn
	m.material_override = mat
	on.add_child(m)
	return m


## A round bar from a to b.
static func _bar(on: Node3D, a: Vector3, b: Vector3, r: float, mat: Material, sides := 12) -> MeshInstance3D:
	var c := CylinderMesh.new()
	c.top_radius = r
	c.bottom_radius = r
	c.height = a.distance_to(b)
	c.radial_segments = sides
	c.rings = 1
	var m := MeshInstance3D.new()
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, c.get_mesh_arrays())
	m.mesh = am
	m.transform = Transform3D(Basis(Quaternion(Vector3.UP, (b - a).normalized())) if absf((b - a).normalized().y) < 0.9999 else Basis.IDENTITY, (a + b) * 0.5)
	m.material_override = mat
	on.add_child(m)
	return m


# ---------------------------------------------------------------- what she stands on

static func _cradle(on: Node3D, info: Dictionary, at: Vector3) -> void:
	var rubber := Models.mat(Color("141619"), 0.0, 0.92)
	var ram := Models.mat(Color("aeb6bf"), 0.9, 0.22)
	for fore in [true, false]:
		var p: Vector3 = FORE if fore else AFT
		for sx in [-1.0, 1.0]:
			var foot := Vector3(at.x + sx * p.x, 0, at.z + p.z)
			var top := at.y + p.y
			# The post: a plate bolted to the deck, a square leg, a ram out of it.
			_bit(on, Vector3(0.62, 0.05, 0.62), foot + Vector3(0, 0.025, 0), dark())
			_bit(on, Vector3(0.36, 0.16, 0.36), foot + Vector3(0, 0.12, 0), yellow())
			for bx in [-0.24, 0.24]:
				for bz in [-0.24, 0.24]:
					_bar(on, foot + Vector3(bx, 0.04, bz), foot + Vector3(bx, 0.075, bz), 0.026, ram, 6)
			_bit(on, Vector3(0.24, 2.1, 0.24), foot + Vector3(0, 1.22, 0), steel())
			_bit(on, Vector3(0.262, 0.62, 0.262), foot + Vector3(0, 0.55, 0), HangarBay.hazard())
			_bit(on, Vector3(0.31, 0.12, 0.31), foot + Vector3(0, 2.3, 0), yellow())
			_bar(on, foot + Vector3(0, 2.3, 0), foot + Vector3(0, top - 0.2, 0), 0.066, ram, 18)
			_bit(on, Vector3(0.3, 0.07, 0.3), foot + Vector3(0, top - 0.215, 0), steel())
			for g in [-1.0, 1.0]:      # gussets at the foot
				_bit(on, Vector3(0.02, 0.24, 0.16), foot + Vector3(g * 0.13, 0.27, 0.16), steel(), Vector3(0.5, 0, 0))
			if fore:
				# (a pad as long as her wing root, tipped the way that slopes)
				_bit(on, Vector3(0.5, 0.09, 0.9), foot + Vector3(0, top - 0.135, 0), yellow())
				_bit(on, Vector3(0.46, 0.09, 0.84), foot + Vector3(0, top - 0.048, 0), rubber)
			else:
				# (a saddle: she lies in it by the round of her engine)
				var mid := Vector3(foot.x, at.y - 0.03, foot.z)
				for k in 7:
					var a := deg_to_rad(lerpf(-62.0, 62.0, k / 6.0))
					var out := Vector3(sin(a), -cos(a), 0)
					_bit(on, Vector3(0.128, 0.05, 0.5), mid + out * 0.352, rubber, Vector3(0, 0, a))
					_bit(on, Vector3(0.142, 0.05, 0.42), mid + out * 0.402, yellow(), Vector3(0, 0, a))
			RoomDressing._solid(info, Transform3D(Basis.IDENTITY, foot), Vector3(0.5, 0, 0.5))
		# The two of them tied together, over a man's head.
		var y := 2.96 if fore else 2.16
		if fore:
			_bit(on, Vector3(p.x * 2.0 - 0.13, 0.12, 0.14), Vector3(at.x, 2.36, at.z + p.z), steel())
		else:
			_bit(on, Vector3(p.x * 2.0 - 0.24, 0.16, 0.16), Vector3(at.x, y, at.z + p.z), steel())
			for sx in [-1.0, 1.0]:
				var a := Vector3(at.x + sx * (p.x - 0.12), 1.45, at.z + p.z)
				var b := Vector3(at.x + sx * (p.x - 0.85), y - 0.06, at.z + p.z)
				_bar(on, a, b, 0.035, steel())
	# Painted on the deck under her: the box she stands in, and its number.
	var paint := Models.mat(Color("c9a227"), 0.2, 0.7)
	var w := 3.2
	for e in [[Vector3(0.12, 0.012, 7.6), Vector3(-w, 0.012, -0.55)], [Vector3(0.12, 0.012, 7.6), Vector3(w, 0.012, -0.55)], [Vector3(w * 2.0 + 0.12, 0.012, 0.12), Vector3(0, 0.012, -4.35)], [Vector3(w * 2.0 + 0.12, 0.012, 0.12), Vector3(0, 0.012, 3.25)]]:
		_bit(on, e[0], Vector3(at.x, 0, at.z) + (e[1] as Vector3), paint).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var word := Label3D.new()
	word.text = "1" if at == BERTHS[0] else "2"
	word.font_size = 220
	word.pixel_size = 0.0062
	word.outline_size = 0
	word.modulate = Color("c9a227")
	word.shaded = true
	word.position = Vector3(at.x - w + 0.72, 0.02, at.z + 2.55)
	word.rotation = Vector3(-PI / 2.0, -PI / 2.0, 0)
	on.add_child(word)


# ---------------------------------------------------------------- the way to her cockpit

static func _walkway(on: Node3D, me: Dictionary, at: Vector3) -> void:
	var z0 := at.z + SPUR.x
	var z1 := at.z + SPUR.y
	var mz := (z0 + z1) * 0.5
	var wide := z1 - z0
	var long := EDGE - SPUR_OUT
	var mx := SPUR_OUT + long * 0.5
	_bit(on, Vector3(long, 0.03, wide - 0.06), Vector3(mx, FLOOR - 0.015, mz), grate())
	for z in [z0 + 0.03, z1 - 0.03]:
		_bit(on, Vector3(long, 0.15, 0.06), Vector3(mx, FLOOR - 0.07, z), steel())
		_bit(on, Vector3(long, 0.07, 0.015), Vector3(mx, FLOOR + 0.035, z + (0.022 if z > mz else -0.022)), yellow())
		# (a strut down to the catwalk's beam)
		_bar(on, Vector3(SPUR_OUT + 0.14, FLOOR - 0.13, z), Vector3(EDGE + 0.32, FLOOR - 0.86, z), 0.032, steel())
		_bit(on, Vector3(0.09, 0.8, 0.09), Vector3(EDGE + 0.34, FLOOR - 0.5, z), steel())
	_bit(on, Vector3(0.07, 0.15, wide), Vector3(SPUR_OUT + 0.035, FLOOR - 0.07, mz), HangarBay.hazard())
	for z in [z0 + 0.03, z1 - 0.03]:
		_rail(on, Vector3(EDGE + 0.05, FLOOR, z), Vector3(SPUR_OUT + 0.05, FLOOR, z))
	_bit(on, Vector3(0.05, 0.02, 0.05), Vector3(SPUR_OUT + 0.05, FLOOR + 1.12, z0 + 0.03), RoomDressing._emit(RoomDressing.ORANGE, 1.2))
	_bit(on, Vector3(0.05, 0.02, 0.05), Vector3(SPUR_OUT + 0.05, FLOOR + 1.12, z1 - 0.03), RoomDressing._emit(RoomDressing.ORANGE, 1.2))
	# The part that slides: over her engine to the root of her wing, on two
	# rails under the fixed one.
	var b := Node3D.new()
	b.name = "Bridge%d" % (me.bridges as Array).size()
	on.add_child(b)
	(me.bridges as Array).append(b)
	var bx := SPUR_OUT - BRIDGE * 0.5 + 0.02
	_bit(b, Vector3(BRIDGE + 0.1, 0.022, wide - 0.22), Vector3(bx, FLOOR - 0.045, mz), grate())
	for z in [z0 + 0.12, z1 - 0.12]:
		_bit(b, Vector3(BRIDGE + 0.1, 0.05, 0.035), Vector3(bx, FLOOR - 0.045, z), pale())
	_bit(b, Vector3(0.07, 0.052, wide - 0.2), Vector3(SPUR_OUT - BRIDGE, FLOOR - 0.045, mz), HangarBay.hazard())
	_bit(b, Vector3(0.05, 0.03, wide - 0.28), Vector3(SPUR_OUT - BRIDGE - 0.02, FLOOR - 0.078, mz), Models.mat(Color("141619"), 0.0, 0.92))


## Handrails from a to b, the way they are on the catwalk.
static func _rail(on: Node3D, a: Vector3, b: Vector3) -> void:
	var n := maxi(1, roundi(a.distance_to(b) / 1.1))
	for i in n + 1:
		var p := a.lerp(b, float(i) / n)
		_bar(on, p + Vector3(0, -0.1, 0), p + Vector3(0, 1.05, 0), 0.024, steel())
	for y in [0.55, 1.05]:
		_bar(on, a + Vector3(0, y, 0), b + Vector3(0, y, 0), 0.024 if y > 1.0 else 0.018, pale())


## One walkway out to her (1) or back under the catwalk (0).
static func bridge(info: Dictionary, i: int, k: float) -> void:
	var me: Dictionary = info.flight
	me.bridge[i] = k
	(me.bridges[i] as Node3D).position.x = (BRIDGE + 0.03) * (1.0 - k)


# ---------------------------------------------------------------- the ladder

static func _ladder(on: Node3D, info: Dictionary) -> void:
	SoiKit.ladder_side(on, LADDER, 4.0, -PI / 2.0, 0.4, FLOOR - LADDER.y)
	# Its rails go on down to the deck; two legs behind it carry the catwalk there.
	for sz in [-1.0, 1.0]:
		_bit(on, Vector3(0.09, 0.32, 0.05), Vector3(LADDER.x, 0.15, LADDER.z + sz * SoiKit.RAIL), LiveSet.worn(Color("7c848e"), 1.2, 0.9, 0.5, 0.5, 0.0))
		_bit(on, Vector3(0.12, FLOOR - 0.16, 0.12), Vector3(LADDER.x + 0.46, (FLOOR - 0.16) * 0.5, LADDER.z + sz * SoiKit.RAIL), steel())
		_bit(on, Vector3(0.3, 0.05, 0.3), Vector3(LADDER.x + 0.46, 0.025, LADDER.z + sz * SoiKit.RAIL), dark())
	# A striped plate before it, a lamp over it, and what it leads to.
	var plate := _bit(on, Vector3(0.9, 0.014, 0.9), Vector3(LADDER.x - 0.55, 0.012, LADDER.z), HangarBay.hazard())
	plate.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_bit(on, Vector3(0.6, 0.012, 0.6), Vector3(LADDER.x - 0.55, 0.018, LADDER.z), dark()).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ShipKit.board(on, "Board12", "FIGHTERS", Vector3(EDGE - 0.02, FLOOR - 0.42, LADDER.z - 1.05), PI / 2.0, Color("ffc85a"), 1.0)
	RoomDressing._solid(info, Transform3D(Basis.IDENTITY, Vector3(LADDER.x + 0.25, 0, LADDER.z)), Vector3(0.7, 0, 0.75))


## The catwalk from below, as you see it from the ladder: plates on joists, two
## pipes along the wall, and a lamp by the ladder (it was one black board).
static func _under(on: Node3D) -> void:
	var mid := ShipDecks.HG_HALF_W - HangarBay.WALK_W * 0.5
	var y := HangarBay.WALK_Y - 0.06
	var z := UNDER.x
	while z < UNDER.y - 0.1:
		var n := minf(1.55, UNDER.y - z)
		_bit(on, Vector3(HangarBay.WALK_W - 0.12, 0.02, n - 0.10), Vector3(mid, y - 0.01, z + n * 0.5), pale())
		_bit(on, Vector3(HangarBay.WALK_W - 0.06, 0.11, 0.07), Vector3(mid, y - 0.055, z), steel())
		z += n
	_bit(on, Vector3(0.06, 0.09, UNDER.y - UNDER.x), Vector3(EDGE + 0.09, y - 0.05, (UNDER.x + UNDER.y) * 0.5), steel())
	for p in [[0.22, 0.055, pale()], [0.38, 0.032, LiveSet.worn(Color("8a4a30"), 1.1, 0.8, 0.5, 0.5, 0.0, true)]]:
		var x: float = ShipDecks.HG_HALF_W - float(p[0])
		_bar(on, Vector3(x, y - 0.18, UNDER.x), Vector3(x, y - 0.18, UNDER.y), p[1], p[2])
	for at in [LADDER.z - 2.2, 3.4, -5.6]:
		_bit(on, Vector3(0.16, 0.06, 1.15), Vector3(mid - 0.1, y - 0.14, at), dark())
		_bit(on, Vector3(0.10, 0.02, 1.05), Vector3(mid - 0.1, y - 0.175, at), RoomDressing._emit(Color("ffe6c4"), 1.5)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var l := OmniLight3D.new()
	l.position = Vector3(mid - 0.35, y - 0.75, LADDER.z - 1.9)
	l.light_color = Color("ffe2bd")
	l.light_energy = 1.6
	l.omni_range = 6.0
	l.omni_attenuation = 0.9
	l.light_specular = 0.25
	on.add_child(l)


# ---------------------------------------------------------------- the balcony and its terminal

static func _balcony(on: Node3D) -> void:
	var r := BALCONY
	var mx := r.position.x + r.size.x * 0.5
	var mz := r.position.y + r.size.y * 0.5
	_bit(on, Vector3(r.size.x, 0.03, r.size.y - 0.06), Vector3(mx, FLOOR - 0.015, mz), grate())
	for z in [r.position.y + 0.03, r.end.y - 0.03]:
		_bit(on, Vector3(r.size.x, 0.15, 0.06), Vector3(mx, FLOOR - 0.07, z), steel())
		_bar(on, Vector3(r.position.x + 0.14, FLOOR - 0.13, z), Vector3(EDGE + 0.32, FLOOR - 0.98, z), 0.032, steel())
		_bit(on, Vector3(0.09, 0.92, 0.09), Vector3(EDGE + 0.34, FLOOR - 0.56, z), steel())
		_rail(on, Vector3(EDGE + 0.05, FLOOR, z), Vector3(r.position.x + 0.04, FLOOR, z))
	_bit(on, Vector3(0.06, 0.15, r.size.y), Vector3(r.position.x + 0.03, FLOOR - 0.07, mz), HangarBay.hazard())
	_rail(on, Vector3(r.position.x + 0.04, FLOOR, r.position.y + 0.03), Vector3(r.position.x + 0.04, FLOOR, r.end.y - 0.03))


## The workshop's desk: a screen tipped up at you, a slate to either side, and
## your fighter over it, small and turning.
static func _terminal(on: Node3D, info: Dictionary) -> void:
	var desk := Node3D.new()
	desk.name = "FighterTerminal"
	# (its own space: you stand at +z)
	desk.transform = Transform3D(Basis(Vector3.UP, PI / 2.0), DESK)
	on.add_child(desk)
	var frame := dark()
	var trim := steel()
	_bit(desk, Vector3(1.16, 0.06, 0.42), Vector3(0, 0.03, 0.0), frame)
	for sx in [-1.0, 1.0]:
		_bit(desk, Vector3(0.09, 0.86, 0.3), Vector3(sx * 0.46, 0.47, -0.02), trim)
		_bit(desk, Vector3(0.02, 0.5, 0.025), Vector3(sx * 0.515, 0.5, 0.06), RoomDressing._emit(RoomDressing.ORANGE, 1.0))
	_bit(desk, Vector3(0.82, 0.5, 0.2), Vector3(0, 0.56, -0.03), pale())
	for k in 3:
		_bit(desk, Vector3(0.6, 0.012, 0.012), Vector3(0, 0.45 + 0.09 * k, 0.075), frame)
	var top := Node3D.new()
	top.position = Vector3(0, 0.99, 0.05)
	top.rotation.x = 0.62
	desk.add_child(top)
	_bit(top, Vector3(1.2, 0.06, 0.5), Vector3.ZERO, frame)
	_bit(top, Vector3(1.24, 0.04, 0.045), Vector3(0, 0.025, 0.25), trim)
	for e in [[Vector2(0.62, 0.38), 0.0, 4, RoomDressing.BLUE, 71.0], [Vector2(0.22, 0.38), -0.46, 2, RoomDressing.ORANGE, 72.0], [Vector2(0.22, 0.38), 0.46, 3, RoomDressing.BLUE, 73.0]]:
		var scr := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = e[0]
		scr.mesh = q
		scr.rotation.x = -PI / 2.0
		scr.position = Vector3(e[1], 0.0325, -0.005)
		scr.material_override = RoomScreens.screen_material(e[2], e[3], e[4], (e[0] as Vector2).x / (e[0] as Vector2).y)
		top.add_child(scr)
	_bit(desk, Vector3(0.5, 0.05, 0.2), Vector3(0, 1.13, -0.2), frame)
	var spin := RoomScreens.holo_ship(desk, "res://assets/models/v19_torrent.glb", Vector3(0, 1.155, -0.2), 0.42, 0.56)
	info.spinners.append({"node": spin, "speed": 0.4})
	info["flight_desk"] = (info.root as Node3D).position + DESK + Vector3(0.1, 1.0, 0)
	(info.flight as Dictionary)["desk"] = desk


# ---------------------------------------------------------------- the ships

## The fighters at the berths: none, yours, or both. Folded, canopies up.
static func park(info: Dictionary, how_many: int) -> Array:
	var me: Dictionary = info.flight
	var ships: Array = me.ships
	while ships.size() < how_many:
		var i := ships.size()
		var s := StarFighter.new(false)
		s.name = "Fighter%d" % (i + 1)
		s.fin_side = -1.0
		s.position = BERTHS[i]
		(me.root as Node3D).add_child(s)
		s.set_fold(1.0)
		s.set_canopy(1.0)
		ships.append(s)
	for i in ships.size():
		(ships[i] as Node3D).visible = i < how_many
	return ships


## As they stand there just now, in the hub, a story scene or a cutscene: both,
## in your paint and with your shot holes, once Hunker has given them to you.
static func dress(info: Dictionary) -> void:
	var ships := park(info, 2 if Wings.yours() else 0)
	for s: StarFighter in ships:
		s.set_coat(Wings.coat())
	if not ships.is_empty():
		(ships[0] as StarFighter).set_hurt(Wings.soot() * 0.8, 0.0)


# ---------------------------------------------------------------- walking up there

## The floor up there at a place on the plan (the hangar's own x and z): the
## catwalk, the walkways, and the roots of her wing that you step down on.
static func floor_at(p: Vector2) -> float:
	for b: Vector3 in BERTHS:
		if absf(p.y - b.z) < 2.6 and p.x < SPUR_OUT - 0.02:
			return on_wing(b, p) if p.x < SPUR_OUT - BRIDGE - 0.06 else FLOOR - 0.034
	return FLOOR


## How high her starboard wing root is there.
static func on_wing(b: Vector3, p: Vector2) -> float:
	return b.y + lerpf(0.455, 0.27, clampf((absf(p.x - b.x) - 0.95) / 0.85, 0.0, 1.0))


## What keeps you on it (HubWalk): [walls, boxes]. The walkways are closed at
## the catwalk: you go aboard from there.
static func rails() -> Array:
	var y0 := ShipDecks.HG_FRONT + 0.9
	var y1 := ShipDecks.HG_BACK - 0.55
	var walls := [[Vector2(1, 0), ShipDecks.HG_HALF_W - 0.02], [Vector2(0, -1), -y0], [Vector2(0, 1), y1], [Vector2(-1, 0), -BALCONY.position.x]]
	var boxes := []
	var add := func(x0: float, x1: float, z0: float, z1: float) -> void:
		boxes.append(HubWalk.box_from(Transform3D(Basis.IDENTITY, Vector3((x0 + x1) * 0.5, 0, (z0 + z1) * 0.5)), Vector3(x1 - x0, 0, z1 - z0)))
	add.call(14.0, EDGE + 0.06, y0 - 1.0, BALCONY.position.y + 0.05)
	add.call(14.0, EDGE + 0.06, BALCONY.end.y - 0.05, y1 + 1.0)
	add.call(DESK.x - 0.35, DESK.x + 0.24, DESK.z - 0.62, DESK.z + 0.62)
	for z: float in HangarBay.ribs():
		add.call(ShipDecks.HG_HALF_W - 0.56, ShipDecks.HG_HALF_W + 0.3, z - 0.42, z + 0.42)
	return [walls, boxes]
