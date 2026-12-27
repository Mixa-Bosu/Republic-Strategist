extends SoiLand
## [place soi_hold]: the north gate of Jygat, where Piton, Drift and Ash make
## droids think they are a battalion: a barricade of whatever there was with
## helmets on poles behind it, a stove under a tarpaulin, houses with lamps on
## and nobody in. Over the barricade the ground goes down to the pass, and the
## droids' fortress stands on the plateau across, its tower up through the
## clouds. North is -z.
##
##   [place soi_hold]           first light, before the attack
##   [place soi_hold after]     noon, after it: the array is gone, half of the
##                              helmets are down, droids lie before the barricade
##   word `ship`: a gunship stands in the yard already
##
##   [do lands]      she comes in over the roofs and sets down (done "lands")
##   [do array]      the array on the tower goes (done "array" once it's down)
##   [do away]       she lifts off again
##   [do army]       their lamps come up the pass
##   [do tank N]     N of their tanks burn over there

const SHIP := Vector3(7.6, 0.0, 4.6)
const SHIP_YAW := 8.0
const WALL := -5.2                   ## z of the barricade
const FAR := Vector3(-16.0, -26.0, -300.0)
const TOWER := Vector3(22.0, 0.0, -6.0)
const HIGH := 78.0

var flier: SoiFlier
var after := false
var posts: Array = []                ## the helmets on poles
var _array: Node3D
var _gone := -1.0                    # seconds since it went
var _flash: MeshInstance3D
var _glow: OmniLight3D
var _army: Array = []                # their lamps, their tanks
var _comes := -1.0
var _tanks: Array = []
var _clock := 0.0
var _soon: Array = []                # [seconds, Callable]


var _rough := FastNoiseLite.new()


func build(args: Array) -> void:
	after = "after" in args
	_rough.seed = 9
	_rough.frequency = 0.0058
	_rough.fractal_type = FastNoiseLite.FRACTAL_RIDGED
	_rough.fractal_octaves = 4
	bright = 0.95
	flat = Vector2(18.0, 17.0)
	if after:
		sky(WORLD, "day", {"sun": "ffe8cc", "sun_e": 2.3, "pitch": -30.0, "yaw": 118.0, "ambient": 0.95, "exposure": 1.0, "glow": 0.4}, 50.0)
	else:
		sky(WORLD, "dusk", {"sun": "ff9f70", "sun_e": 2.0, "pitch": -9.0, "yaw": 74.0, "ambient": 0.85, "fill": "93a8dc", "exposure": 1.0, "glow": 0.6}, 50.0)
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_EXPONENTIAL
	env.fog_density = 0.0019
	env.fog_light_color = Color("b4c0d6") if after else Color("8d86a4")
	env.fog_sky_affect = 0.0
	rim = 0.8
	rim_col = Color("ffd9b4") if after else Color("ffb58a")
	sound = "wind_snow"
	sound_db = -11.0
	var r := RandomNumberGenerator.new()
	r.seed = 496
	snowfield(45.0, 1.0)
	country(r, Vector2(17, 16), func(p: Vector3, rr := 0.0) -> bool: return (absf(p.x) > 24.0 + rr or p.z > 22.0 + rr) and not (p.z < -6.0 and absf(p.x) < 34.0 + rr - 0.3 * p.z))
	_pass()
	_houses()
	_barricade(r)
	_corner()
	_over_there(r)
	flier = SoiFlier.put(self, SHIP, SHIP_YAW)
	flier.ship.visible = after or "ship" in args
	snowing("snow", 0.16 if after else 0.35)
	settled()
	flier.solid()
	solids.plan(boxes)
	_where()


## Level in the yard; past the barricade it goes down into the pass, and up
## again to where they are.
func land(x: float, z: float) -> float:
	var d := -z - 9.0
	var y := super(x, z)
	if d <= 0.0:
		return y
	var rough := _rough.get_noise_2d(x, z) * 0.5 + 0.5
	var mid := FAR.x * clampf(d / 290.0, 0.0, 1.0)
	y += (46.0 + FAR.y) * smoothstep(190.0, 262.0, d) - 46.0 * smoothstep(0.0, 130.0, d)
	y += (rough - 0.5) * 9.0 * smoothstep(20.0, 60.0, d) * (1.0 - smoothstep(170.0, 235.0, d))
	return y + rough * rough * 150.0 * maxf(smoothstep(74.0, 210.0, absf(x - mid)) * smoothstep(40.0, 130.0, d), smoothstep(345.0, 460.0, d))


# ================================================================ where everybody is

func _where() -> void:
	start = "south"
	mark("south", on(0.6, 7.0), 180.0)
	# At the barricade.
	mark("scope", on(-2.1, -3.75), 180.0)
	mark("wall1", on(0.6, -3.7), 184.0)
	mark("wall2", on(-4.6, -3.7), 172.0)
	mark("wall3", on(2.9, -3.7), 178.0)
	mark("wall4", on(-7.0, -3.6), 170.0)
	mark("wall5", on(6.3, -3.6), 186.0)
	mark("wall6", on(-0.7, -3.3), 180.0)
	mark("wall7", on(3.4, -2.9), 192.0)
	mark("beat_w", on(-8.8, -2.6), 90.0)
	mark("beat_e", on(6.6, -2.3), -90.0)
	# Round Sergeant Post.
	mark("post", posts[2].position + Vector3(0, 1.5, 0))
	mark("by_post", on(-0.2, -2.5), 236.0)
	mark("salute", on(-1.55, -2.35), 148.0)
	# Two of them face to face, and the others round them, open to the south.
	mark("p_e", on(0.95, -0.75), -88.0)
	mark("p_s", on(-0.6, -0.7), 92.0)
	mark("p_sw", on(-1.45, -1.4), 58.0)
	mark("p_se", on(1.95, -1.95), -128.0)
	mark("p_far", on(-2.5, -1.75), 118.0)
	mark("p_far2", on(-3.3, -0.9), 98.0)
	mark("p_far3", on(2.95, -1.2), -104.0)
	mark("p_w", on(-3.9, -2.2), 110.0)
	# The stove, where Ash has a table.
	mark("stove", on(-7.9, 2.9), -70.0)
	mark("stove2", on(-7.4, 4.3), -112.0)
	mark("sit", on(-9.4, 4.7), 118.0)
	mark("bench", on(-8.2, 5.4), 62.0)
	mark("nurse", on(-7.45, 4.75), -48.0)
	mark("ledge", on(3.2, -7.2), 160.0)
	mark("out1", on(1.2, -11.5), 175.0)
	mark("out2", on(2.4, -12.5), 175.0)
	mark("out3", on(-0.2, -12.0), 175.0)
	mark("gap", on(4.05, -4.3), 178.0)
	flier.marks("ship", Vector3(0, 0, 2.0))
	camera("north", Vector3(1.55, 2.25, 1.9), Vector3(-1.5, 2.0, -14.0), 54.0)
	camera("far", Vector3(-3.2, 2.3, -2.4), Vector3(-1.6, 7.6, -60.0), 27.0)
	(cams.far as Dictionary)["thing"] = true
	camera("army", Vector3(-3.2, 2.5, -2.4), Vector3(-2.9, 1.7, -60.0), 19.0)
	(cams.army as Dictionary)["thing"] = true
	camera("wall", Vector3(3.6, 1.9, -1.7), Vector3(-3.0, 1.15, -4.2), 50.0)
	camera("yard", Vector3(-6.4, 2.2, -1.4), Vector3(4.6, 1.9, 3.4), 56.0)
	camera("post", Vector3(0.35, 1.78, 3.1), Vector3(-0.05, 1.34, -1.2), 45.0)
	camera("post_w", Vector3(-3.6, 1.8, 1.3), Vector3(0.1, 1.3, -1.2), 48.0)
	camera("face", Vector3(1.55, 1.95, -6.0), Vector3(-0.95, 1.36, -2.7), 38.0)
	camera("stove", Vector3(-5.0, 1.7, 2.0), Vector3(-8.0, 0.85, 5.2), 46.0)
	camera("ledge", Vector3(-1.2, 2.2, -1.4), Vector3(4.6, 1.8, -30.0), 46.0)
	camera("wide", Vector3(0.6, 3.0, 7.6), Vector3(-0.8, 1.2, -4.0), 58.0)


# ================================================================ the town side

func _house(k: CompoundKit.Kit, lamps: CompoundKit.Kit, mid: Vector2, s: Vector3, lit: Array, side: float) -> void:
	var x := s.x * 0.5
	var z := s.z * 0.5
	facade(k, mid + Vector2(-x, z), mid + Vector2(x, z), s.y, 0.5)
	facade(k, mid + Vector2(-x, -z), mid + Vector2(x, -z), s.y, 0.5)
	facade(k, mid + Vector2(-x, -z), mid + Vector2(-x, z), s.y, 0.5)
	facade(k, mid + Vector2(x, -z), mid + Vector2(x, z), s.y, 0.5)
	k.box(steel("trim"), Vector3(mid.x, s.y + 0.1, mid.y), Vector3(s.x + 0.7, 0.4, s.z + 0.7), 0.8)
	k.box(ground_mat, Vector3(mid.x, s.y + 0.36, mid.y), Vector3(s.x + 0.5, 0.16, s.z + 0.5), 0.3)
	# Windows to the yard: some with a lamp on, some dark.
	var n := int(s.z / 2.6)
	for f in 2:
		for i in n:
			var at := Vector3(mid.x + side * (x + 0.29), 1.9 + 2.9 * f, mid.y - z + s.z * (i + 0.5) / n)
			if at.y > s.y - 0.8:
				continue
			var on_ := (i + f * n) in lit
			k.box(steel("trim"), at, Vector3(0.12, 1.5, 1.24), 0.4)
			(lamps if on_ else k).box(CompoundKit._lamp(Color("ffa95a"), 1.0) if on_ else Models.mat(Color("161b24"), 0.6, 0.25), at + Vector3(side * 0.05, 0, 0), Vector3(0.06, 1.2, 0.95))


func _houses() -> void:
	var k := CompoundKit.Kit.new()
	var l := CompoundKit.Kit.new()
	_house(k, l, Vector2(-15.6, 2.4), Vector3(8.0, 6.4, 13.0), [0, 2, 3, 6, 9], 1.0)
	_house(k, l, Vector2(17.8, 1.0), Vector3(8.0, 7.6, 15.0), [1, 4, 5, 8], -1.0)
	_house(k, l, Vector2(-17.0, 16.5), Vector3(9.0, 8.4, 11.0), [1, 2, 5], 1.0)
	k.commit(self)
	l.commit(self)
	if not after:
		lamp_at(Vector3(-10.6, 2.0, 0.6), Color("ffc48a"), 1.3, 6.0, 0.0)


## What they could carry, across the road between the two houses, with gaps
## that a rifle fits through.
func _barricade(r: RandomNumberGenerator) -> void:
	var cold := Color("c6ced8")
	for e in [["half_cargo_crate", -9.6, 0.3, 4.0, 0.95], ["half_sandbags_2t", -7.0, 0.0, 2.0, 1.0], ["half_supply_cases", -4.7, 0.15, -7.0, 0.9], ["half_durasteel", -2.4, -0.1, 3.0, 0.9], ["half_sandbags_2t", 0.1, 0.05, -3.0, 1.0],
			["half_wood_crates", 2.2, 0.1, 6.0, 0.9], ["half_sandbags_1t", 5.9, 0.1, -4.0, 1.0], ["half_road_barrier", 8.0, -0.1, 5.0, 1.0], ["half_tarp_cargo", 9.9, 0.2, -6.0, 0.95], ["half_broken_wall", 12.6, 0.0, 0.0, 1.0], ["half_slab", -12.4, 0.1, 3.0, 1.0]]:
		var n := thing(e[0], e[1], WALL + e[2], e[3], e[4], 1.0, cold)
		snowed(n, 0.55)
	drift(Vector2(-13, WALL - 0.9), Vector2(13, WALL - 0.9), Vector2(0, -1), 0.45, 1.6)
	# The battalion.
	for e in [[-8.2, -4.35], [-5.85, -4.3], [-0.95, -3.3], [1.75, -4.3], [5.3, -4.35], [7.2, -4.2], [8.5, -4.3]]:
		var d := SoiKit.dummy(self, r)
		d.position = on(e[0], e[1])
		d.rotation.y = PI + r.randf_range(-0.25, 0.25)
		posts.append(d)
	if after:
		for i in [1, 4, 6]:
			var d: Node3D = posts[i]
			d.rotation = Vector3(-1.32 if i == 4 else 1.25, d.rotation.y, 0.2)
			d.position += Vector3(0, 0.16, 0.5 if i == 4 else 1.1)
		for e in [[-6.0, -8.2, 20.0], [-3.1, -7.4, 200.0], [-1.0, -9.4, 80.0], [1.3, -7.6, 300.0], [4.4, -11.4, 140.0], [6.4, -7.9, 240.0], [-8.4, -10.4, 10.0], [0.4, -12.2, 170.0], [6.9, -11.6, 60.0]]:
			wreck(r.randi() % WRECKS.size(), e[0], e[1], e[2], "snow", true)
		var n := EnvProps.named("field/wreck_aat.glb", "wreck_aat")
		if n != null:
			snowed(stand(n, -7.6, -17.5, 200.0, 1.0, 1.0), 0.25)
			plume(on(-7.4, -17.6, 1.6), 12.0, 1.5, Color(0.10, 0.095, 0.10), 30, 0.7)


## Ash's corner: a tarpaulin, a table of crates, a stove, a bed for one.
func _corner() -> void:
	var cold := Color("c8d0da")
	var t := thing("tarp_shelter/TarpOlive", -9.7, 4.6, 90.0, 1.0, 0.0, cold)
	if t != null:
		snowed(t, 0.5)
	thing("half_ammo_crates", -9.9, 2.4, 84.0, 0.72, 1.0, cold)
	thing("half_supply_cases", -6.0, 7.2, 20.0, 0.8, 1.0, cold)
	thing("half_drums", -10.4, 7.6, 40.0, 0.85, 1.0, cold)
	fire(on(-8.6, 3.5, 0.3), 0.32, 4.5, 1.8)
	var seat := worn(Color("6d6a58"), 0.8, 0.7, 0.5, 0.2, 0.0)
	var yaw := Vector3(0, 62, 0)
	box(Vector3(0.66, 0.42, 0.46), on(-8.32, 5.33, 0.21), seat).rotation_degrees = yaw
	box(Vector3(0.69, 0.05, 0.49), on(-8.32, 5.33, 0.43), seat).rotation_degrees = yaw
	var ring := CylinderMesh.new()
	ring.top_radius = 0.24
	ring.bottom_radius = 0.2
	ring.height = 0.42
	ring.radial_segments = 14
	var m := MeshInstance3D.new()
	m.mesh = ring
	m.material_override = worn(Color("4a4038"), 1.0, 0.8, 0.7, 0.5, 0.0)
	m.position = on(-8.6, 3.5, 0.2)
	add_child(m)
	post(on(-8.6, 3.5), 0.32)
	stand(EnvProps.named("field/floodlights.glb", "StandDouble"), 3.6, -2.4, 200.0, 1.0, 0.4)


# ================================================================ over there

## The mountains stand back to both sides of the pass.
func _pass() -> void:
	var m := get_node_or_null("Country") as MeshInstance3D
	if m == null:
		return
	var arr := (m.mesh as ArrayMesh).surface_get_arrays(0)
	var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	for i in vs.size():
		var v := vs[i]
		var far := smoothstep(20.0, 60.0, -v.z)
		if far <= 0.0:
			continue
		var off := absf(v.x - FAR.x * clampf(-v.z / 300.0, 0.0, 1.0)) - 26.0 - 0.22 * absf(v.z)
		var k := far * (1.0 - smoothstep(-16.0, 30.0, off + 8.0 * sin(v.z * 0.045)))
		vs[i].y = lerpf(v.y, land(v.x, v.z) + 0.10 * v.y, k)
	arr[Mesh.ARRAY_VERTEX] = vs
	var raw := ArrayMesh.new()
	raw.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var st := SurfaceTool.new()
	st.create_from(raw, 0)
	st.generate_normals()
	m.mesh = st.commit()
	# (no great crystal stands in it: they'd hide the tower)
	for c in get_children():
		if c is MultiMeshInstance3D and c.material_override == MapLand.crystal_mat("mygeeto"):
			var mm: MultiMesh = c.multimesh
			for i in mm.instance_count:
				var t := mm.get_instance_transform(i)
				var p := t.origin
				if p.z < -8.0 and absf(p.x + 0.05 * -p.z) < 20.0 - 0.36 * p.z:
					mm.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * 0.001), p - Vector3(0, 50, 0)))
	# The pass itself, and the plateau.
	var xs := PackedFloat32Array()
	for i in 47:
		xs.append(-322.0 + 14.0 * i)
	var zs := PackedFloat32Array()
	for i in 40:
		zs.append(-470.0 + 11.0 * i)
	var far_ := sheet(xs, zs, m.material_override if m.material_override != null else ground_mat)
	far_.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _soft_quad(size: Vector2, col: Color, add := false) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = size
	m.mesh = q
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD if add else BaseMaterial3D.BLEND_MODE_MIX
	mat.albedo_texture = SoiFlier.shine() if add else SoiFlier.soft()
	mat.albedo_color = col
	mat.disable_fog = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return m


func _over_there(r: RandomNumberGenerator) -> void:
	var c := Node3D.new()
	c.position = FAR
	add_child(c)
	var stone := StandardMaterial3D.new()
	stone.albedo_color = Color("3f4154") if not after else Color("6b7284")
	stone.roughness = 1.0
	stone.disable_fog = true         # (darker than the haze they stand in)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var lit := SurfaceTool.new()
	lit.begin(Mesh.PRIMITIVE_TRIANGLES)
	var put := func(to: SurfaceTool, at: Vector3, s: Vector3) -> void:
		var b := BoxMesh.new()
		b.size = s
		to.append_from(b, 0, Transform3D(Basis.IDENTITY, at))
	# The wall with its towers, the hub and the barracks behind it.
	put.call(st, Vector3(0, 4, 38), Vector3(118, 10, 3))
	for x in [-59, -30, -5, 14, 38, 59]:
		put.call(st, Vector3(x, 6.5, 38), Vector3(5, 15, 5))
		put.call(lit, Vector3(x, 12.6, 40.6), Vector3(2.4, 0.7, 0.3))
	for e in [[-20, -10, 34, 17, 24], [-24, -12, 15, 25, 12], [30, -20, 34, 11, 15], [44, 12, 22, 9, 13], [-46, 18, 18, 10, 16]]:
		put.call(st, Vector3(e[0], e[3] * 0.5, e[1]), Vector3(e[2], e[3], e[4]))
		for i in 4:
			if r.randf() < 0.7:
				put.call(lit, Vector3(e[0] + r.randf_range(-0.4, 0.4) * e[2], maxf(11.0, e[3] * r.randf_range(0.6, 0.86)), e[1] + e[4] * 0.5 + 0.3), Vector3(2.6, 0.7, 0.3))
	for x in [-26, -15]:
		put.call(st, Vector3(x, 31, -10), Vector3(0.7, 14, 0.7))
	# The tower: four legs that lean in, a landing every so often.
	var high := HIGH if not after else HIGH - 9.0
	var steps := 11
	for i in steps:
		var a := i / float(steps)
		var y := high * (a + 0.5 / steps)
		var w := lerpf(5.4, 2.2, a)
		for x in [-1, 1]:
			for z in [-1, 1]:
				put.call(st, TOWER + Vector3(x * w, y, z * w), Vector3(0.95, high / steps + 0.4, 0.95))
		put.call(st, TOWER + Vector3(0, high * a, 0), Vector3(w * 2.3, 0.6, w * 2.3))
	put.call(st, TOWER + Vector3(0, 3.5, 0), Vector3(14, 7, 14))
	for e in [[st, stone], [lit, Models.glow(Color("ff9a58"), 1.6)]]:
		var m := MeshInstance3D.new()
		m.mesh = (e[0] as SurfaceTool).commit()
		m.material_override = e[1]
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		c.add_child(m)
	# The array at the top of it, above the cloud.
	_array = Node3D.new()
	_array.position = TOWER + Vector3(0, HIGH, 0)
	c.add_child(_array)
	var iron := StandardMaterial3D.new()
	iron.albedo_color = Color("4a4c60")
	iron.disable_fog = true
	iron.metallic = 0.4
	iron.roughness = 0.6
	for e in [[7.6, 2.0, 2.2, 0.8], [8.4, 8.4, 0.7, 2.2], [3.2, 2.6, 2.6, 4.0], [0.4, 0.8, 9.0, 8.5]]:
		var y := CylinderMesh.new()
		y.top_radius = e[0]
		y.bottom_radius = e[1]
		y.height = e[2]
		y.radial_segments = 20
		y.rings = 1
		var m := MeshInstance3D.new()
		m.mesh = y
		m.position.y = e[3]
		m.material_override = iron
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_array.add_child(m)
	for a in 3:
		var b := MeshInstance3D.new()
		b.mesh = ShipKit.box(Vector3(1.0, 1.0, 0.4))
		b.position = Vector3(cos(a * TAU / 3.0) * 8.0, 2.8, sin(a * TAU / 3.0) * 8.0)
		b.material_override = Models.glow(Color("ff4a2e"), 3.0)
		_array.add_child(b)
	_array.visible = not after
	if after:
		_smoke(FAR + TOWER + Vector3(0, high, 0), 60.0, 7.0)
	# The cloud it goes up through.
	var cloud := Color(0.72, 0.62, 0.68) if not after else Color(0.84, 0.87, 0.92)
	for i in 15:
		var m := _soft_quad(Vector2(r.randf_range(70, 130), r.randf_range(12, 22)), Color(cloud, r.randf_range(0.35, 0.6)))
		m.position = Vector3(TOWER.x + r.randfn(0.0, 62.0), 48.0 + r.randfn(0.0, 5.0), TOWER.z + (34.0 if i % 2 == 0 else -30.0) + i)
		c.add_child(m)
	# What they send: three columns out of the gate, lamps on, and their tanks.
	for k in 2:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		var b := BoxMesh.new()
		b.size = Vector3(0.75, 0.55, 0.4) if k == 0 else Vector3(4.2, 2.6, 6.4)
		mm.mesh = b
		mm.instance_count = 150 if k == 0 else 9
		for i in mm.instance_count:
			var c_ := (i % 3) * 21.0 - 30.0
			var at := Vector3(c_ + (int(i / 3.0) % 5) * 1.9 + r.randf() * 0.5, 0, -256.0 + int(i / 15.0) * 3.1) if k == 0 else Vector3(c_ + 13.0, 0, -254.0 + int(i / 3.0) * 11.0)
			at.y = land(at.x, at.z) + (1.7 if k == 0 else 1.2)
			mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, at))
		var it := MultiMeshInstance3D.new()
		it.multimesh = mm
		it.material_override = Models.glow(Color("ff5a3a"), 2.6) if k == 0 else stone
		it.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		it.visible = false
		add_child(it)
		_army.append(it)


## Smoke that far off: black against the sky, not the colour of the haze.
func _smoke(at: Vector3, high: float, wide: float) -> CPUParticles3D:
	var p := plume(at, high, wide, Color(0.05, 0.045, 0.055), 44, 0.95)
	var m := (p.material_override as StandardMaterial3D).duplicate() as StandardMaterial3D
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.disable_fog = true
	m.proximity_fade_enabled = false
	p.material_override = m
	p.gravity *= 0.45
	return p


func _bang() -> void:
	_gone = 0.0
	var at := FAR + TOWER + Vector3(0, HIGH + 3.0, 6.0)
	_flash = _soft_quad(Vector2.ONE * 230.0, Color(1.0, 0.66, 0.36, 1.0), true)
	_flash.position = at
	add_child(_flash)
	_glow = OmniLight3D.new()
	_glow.light_color = Color("ffb070")
	_glow.omni_range = 150.0
	_glow.position = at
	add_child(_glow)
	_smoke(at + Vector3(0, -4, -4), 62.0, 9.0).preprocess = 3.0
	_soon.append([1.0, func(): Sfx.play("boom_far_1", -5.0)])
	_soon.append([2.5, func(): Sfx.play("boom_far_2", -10.0)])


func _burn(n: int) -> void:
	for i in n:
		_soon.append([0.3 + i * 1.5, func():
			var at := FAR + Vector3([-40.0, 6.0, 30.0][i % 3], 6.0, 44.0)
			var f := _soft_quad(Vector2.ONE * 90.0, Color(1.0, 0.66, 0.36, 1.0), true)
			f.position = at
			add_child(f)
			_tanks.append([f, 0.0])
			_smoke(at, 44.0, 6.0).preprocess = 2.0
			_soon.append([0.8, func(): Sfx.play("boom_far_%d" % (1 + i % 2), -9.0)])])


# ================================================================ what the scene asks for

func cue(what: String, args := []) -> bool:
	match what:
		"lands":
			if flier.ship.visible:
				done.emit.call_deferred("lands")
			else:
				flier.ship.visible = true
				flier.lands(Vector3(48, 30, 60))
		"array":
			_bang()
		"army":
			_comes = 0.0
			for a in _army:
				a.visible = true
		"away":
			flier.away(Vector3(48, 30, 60))
		"tank":
			_burn(int(args[0]) if not args.is_empty() else clampi(int(Game.flags.get("soi_rigged", 1)), 0, 3))
		_:
			return false
	return true


func tick(dt: float) -> void:
	super(dt)
	_clock += dt
	for e in _soon.duplicate():
		e[0] -= dt
		if e[0] <= 0.0:
			_soon.erase(e)
			(e[1] as Callable).call()
	var is_ := flier.tick(dt)
	if is_ != "":
		done.emit(is_)
	if _comes >= 0.0:
		_comes += dt
		for a: Node3D in _army:
			a.position = Vector3(0, 0.05 * sin(_comes * 5.0) - 0.05 * _comes, 0.9 * _comes)
	if _gone >= 0.0 and _gone < 9.0:
		var was := _gone
		_gone += dt
		var k := exp(-_gone * 1.7) * (1.0 + 0.25 * sin(_gone * 31.0))
		_flash.scale = Vector3.ONE * (0.35 + 1.1 * (1.0 - exp(-_gone * 5.0)))
		((_flash as MeshInstance3D).material_override as StandardMaterial3D).albedo_color.a = clampf(k, 0.0, 1.0)
		_glow.light_energy = 14.0 * k
		# It leans, lets go, and is down through the cloud.
		var u := maxf(0.0, _gone - 0.7)
		_array.rotation = Vector3(0.05 * u * u, 0, -0.16 * u * u).limit_length(1.9)
		_array.position = TOWER + Vector3(minf(3.4 * u, 16.0), HIGH - 2.2 * maxf(0.0, u - 0.7) ** 2.2, 0)
		if was < 5.5 and _gone >= 5.5:
			_array.visible = false
			done.emit("array")
	for t in _tanks:
		t[1] += dt
		(t[0].material_override as StandardMaterial3D).albedo_color.a = exp(-float(t[1]) * 1.9)
		(t[0] as Node3D).scale = Vector3.ONE * (0.4 + 0.8 * (1.0 - exp(-float(t[1]) * 6.0)))
