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
##   [do guns]       the droids on the ledge turn our two cannons on the city

const SHIP := Vector3(7.6, 0.0, 4.6)
const SHIP_YAW := 8.0
const WALL := -5.2                   ## z of the barricade
const FAR := Vector3(-16.0, -26.0, -300.0)
const TOWER := Vector3(12.0, 0.0, -4.0)        ## SoiGunner's fortress has its stump there
const HIGH := 78.0
const BASE := 7.0                    ## its legs stand on that
const LEDGE := Vector3(47.0, 14.0, -66.0)      ## the middle of the ledge over the city
const GUNS := [Vector3(-11.8, 1.1, 3.2), Vector3(-0.6, 1.1, 11.8)]      ## our cannons on it, from there

var flier: SoiFlier
var after := false
var posts: Array = []                ## the helmets on poles
var _array: Node3D
var _shaft: Node3D                   # what holds it up, and what is left of that
var _stub: Node3D
var _bits: Array = []                # [node, how it goes, how it turns]
var _dust: Array = []                # [quad, seconds, how wide it gets]
var _gone := -1.0                    # seconds since it went
var _flash: MeshInstance3D
var _glow: OmniLight3D
var _army: Array = []                # their lamps, their tanks
var _comes := -1.0
var _tanks: Array = []
var _guns: Array = []                ## our cannons on the ledge: [round, up and down, which way it is turned]
var _turns := -1.0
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
	_ledge(r)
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
	return y + rough * rough * 150.0 * maxf(smoothstep(74.0, 210.0, absf(x - mid)) * smoothstep(40.0, 130.0, d), smoothstep(345.0, 460.0, d)) * (1.0 - _behind_ledge(x, z))


## 1 in the wedge the ledge hides, from the barricade: nothing stands up in it,
## so that the two guns and the droids have the sky behind them.
func _behind_ledge(x: float, z: float) -> float:
	var off := absf(angle_difference(atan2(x - 2.4, -5.7 - z), 0.645))
	return (1.0 - smoothstep(0.27, 0.50, off)) * smoothstep(80.0, 125.0, Vector2(x, z).length())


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
	mark("wall6", on(-0.2, -3.72), 180.0)
	mark("wall8", on(-3.4, -3.75), 176.0)
	mark("wall9", on(7.95, -3.5), 190.0)
	mark("beat_w", on(-8.8, -2.6), 90.0)
	mark("beat_m", on(-0.3, -1.4), 90.0)
	mark("beat_back", on(-2.7, -0.6), -60.0)
	# Round Sergeant Post.
	mark("post", posts[2].position + Vector3(0, 1.5, 0))
	mark("by_post", on(-0.2, -2.5), 236.0)
	mark("salute", on(-1.55, -2.35), 148.0)
	# Two of them face to face, and the others round them, open to the south.
	mark("p_e", on(0.95, -0.75), -88.0)
	mark("p_s", on(-0.6, -0.7), 92.0)
	mark("p_sw", on(-1.75, -1.2), 66.0)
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
	mark("bench_up", on(-7.68, 5.62), 118.0)
	mark("bench_out", on(-6.1, 5.35), 118.0)
	mark("nurse", on(-7.45, 4.75), -48.0)
	mark("ledge", LEDGE + Vector3(-6.0, 4.0, 8.0))
	mark("hub", FAR + Vector3(-20.0, 12.0, -10.0))
	# Out through the gap, two abreast, and up to the ledge.
	mark("gap_w", on(3.68, -4.9), 172.0)
	mark("gap_e", on(4.36, -4.9), 172.0)
	for i in 5:
		mark("out_w%d" % (i + 1), on(3.1 + [0.0, 1.0, -0.9, 0.5, -0.4][i], -17.5), 168.0)
		mark("out_e%d" % (i + 1), on(6.2 + [0.0, 1.0, -0.8, 1.9, 0.4][i], -16.5), 160.0)
	flier.marks("ship", Vector3(0, 0, 2.0))
	camera("north", Vector3(1.55, 2.25, 1.9), Vector3(-1.5, 2.0, -14.0), 54.0)
	camera("far", Vector3(-3.2, 2.3, -2.4), Vector3(-1.6, 7.6, -60.0), 27.0)
	(cams.far as Dictionary)["thing"] = true
	camera("hub", Vector3(-0.4, 3.5, -6.0), Vector3(-30.0, -3.0, -306.0), 11.0)
	(cams.hub as Dictionary)["thing"] = true
	camera("army", Vector3(-3.2, 2.5, -2.4), Vector3(-2.9, 1.7, -60.0), 19.0)
	(cams.army as Dictionary)["thing"] = true
	camera("wall", Vector3(3.6, 1.9, -1.7), Vector3(-3.0, 1.15, -4.2), 50.0)
	camera("yard", Vector3(-6.4, 2.2, -1.4), Vector3(4.6, 1.9, 3.4), 56.0)
	camera("post", Vector3(0.35, 1.78, 3.1), Vector3(-0.05, 1.34, -1.2), 45.0)
	camera("post_w", Vector3(-3.6, 1.8, 1.3), Vector3(0.1, 1.3, -1.2), 48.0)
	camera("face", Vector3(1.55, 1.95, -6.0), Vector3(-0.95, 1.36, -2.7), 38.0)
	camera("stove", Vector3(-5.0, 1.6, 6.35), Vector3(-7.9, 0.98, 5.0), 44.0)
	camera("ledge", Vector3(2.4, 2.6, -5.7), LEDGE + Vector3(-6.2, 2.7, 8.6), 12.5)
	(cams.ledge as Dictionary)["thing"] = true
	camera("out", Vector3(2.0, 3.0, -1.6), Vector3(8.6, 2.75, -20.0), 55.0)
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
			if on_:
				lamps.lamp(CompoundKit.WINDOW, at + Vector3(side * 0.10, 0, 0), Vector3(0.03, 1.12, 0.88), Vector3(side, 0, 0), 0.85, {"bars": 0.4, "throw": 0.0, "high": 0.04})
			else:
				k.box(Models.mat(Color("161b24"), 0.6, 0.25), at + Vector3(side * 0.05, 0, 0), Vector3(0.06, 1.2, 0.95))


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
	drift(Vector2(-13, WALL - 0.9), Vector2(3.1, WALL - 0.9), Vector2(0, -1), 0.45, 1.6)
	drift(Vector2(4.95, WALL - 0.9), Vector2(13, WALL - 0.9), Vector2(0, -1), 0.45, 1.6)
	# The battalion.
	for e in [[-8.2, -4.35], [-5.85, -4.3], [-0.95, -3.3], [1.75, -4.3], [5.3, -4.35], [7.2, -4.2], [8.5, -4.3]]:
		var d := SoiKit.dummy(self, r)
		d.position = on(e[0], e[1])
		d.rotation.y = PI + r.randf_range(-0.25, 0.25)
		posts.append(d)
		if not after or not posts.size() - 1 in [1, 4, 6]:
			post(on(e[0], e[1]), 0.2)
	if after:
		for i in [1, 4, 6]:
			var d: Node3D = posts[i]
			d.rotation = Vector3(-1.32 if i == 4 else 1.25, d.rotation.y, 0.2)
			d.position += Vector3(0, 0.16, 0.5 if i == 4 else 1.1)
		for e in [[-6.0, -8.2, 20.0], [-3.1, -7.4, 200.0], [-1.0, -9.4, 80.0], [1.0, -7.6, 300.0], [1.2, -10.9, 140.0], [8.3, -8.2, 240.0], [-8.4, -10.4, 10.0], [-1.3, -12.6, 170.0], [9.8, -11.9, 60.0]]:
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
	box(Vector3(0.66, 0.42, 0.46), on(-8.42, 5.28, 0.21), seat).rotation_degrees = yaw
	box(Vector3(0.69, 0.05, 0.49), on(-8.42, 5.28, 0.43), seat).rotation_degrees = yaw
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
	stand(EnvProps.named("field/floodlights.glb", "StandDouble"), 5.4, -1.9, 214.0, 1.0, 0.4)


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
		vs[i].y = _low(v.x, v.z, v.y)
	arr[Mesh.ARRAY_VERTEX] = vs
	var raw := ArrayMesh.new()
	raw.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var st := SurfaceTool.new()
	st.create_from(raw, 0)
	st.generate_normals()
	m.mesh = st.commit()
	# (no great crystal stands in it: they'd hide the tower. And the stones that
	# lay on the hills there have nothing to lie on)
	for c in get_children():
		if c is MultiMeshInstance3D and c.material_override != MapLand.crystal_mat("mygeeto"):
			var stones: MultiMesh = c.multimesh
			for i in stones.instance_count:
				var p := stones.get_instance_transform(i).origin
				if p.z < -12.0 and p.y > land(p.x, p.z) + 1.0:
					stones.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * 0.001), p - Vector3(0, 50, 0)))
		if c is MultiMeshInstance3D and c.material_override == MapLand.crystal_mat("mygeeto"):
			var mm: MultiMesh = c.multimesh
			for i in mm.instance_count:
				var t := mm.get_instance_transform(i)
				var p := t.origin
				if p.z < -8.0 and absf(p.x + 0.05 * -p.z) < 20.0 - 0.36 * p.z or Vector2(p.x - LEDGE.x, p.z - LEDGE.z).length() < 70.0 or _behind_ledge(p.x, p.z) > 0.1:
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


func _low(x: float, z: float, y: float) -> float:
	var far := smoothstep(20.0, 60.0, -z)
	if far <= 0.0:
		return y
	y = lerpf(y, minf(y, 6.0), _behind_ledge(x, z))
	var off := absf(x - FAR.x * clampf(-z / 300.0, 0.0, 1.0)) - 26.0 - 0.22 * absf(z)
	return lerpf(y, land(x, z) + 0.10 * y, far * (1.0 - smoothstep(-16.0, 30.0, off + 8.0 * sin(z * 0.045))))


func far_land(x: float, z: float) -> float:
	return _low(x, z, super(x, z))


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
	if after:
		_seen_by_day()
		return
	var fort := _fort()
	var c: Node3D = fort[0]
	_stub = fort[1]
	_stub.visible = false
	_tower(c)
	var stone := StandardMaterial3D.new()
	stone.albedo_color = Color("3f4154")
	stone.roughness = 1.0
	stone.disable_fog = true         # (darker than the haze they stand in)
	# The cloud it goes up through.
	_cloud(r, c, Color(0.72, 0.62, 0.68))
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


func _cloud(r: RandomNumberGenerator, c: Node3D, cloud: Color) -> void:
	for i in 15:
		var m := _soft_quad(Vector2(r.randf_range(70, 130), r.randf_range(12, 22)), Color(cloud, r.randf_range(0.35, 0.6)))
		m.position = Vector3(TOWER.x + r.randfn(0.0, 62.0), 48.0 + r.randfn(0.0, 5.0), TOWER.z + (34.0 if i % 2 == 0 else -30.0) + i)
		c.add_child(m)


## The fortress as SoiGunner has it before his barrel: [all of it, what is left
## of the tower, where it burns].
func _fort() -> Array:
	var ridge: SoiLand = (load("res://scripts/live/places/soi_ridge.gd") as GDScript).new()
	ridge._fortress()
	var yard: Node3D = ridge.stump.get_parent()
	ridge.remove_child(yard)
	yard.position = FAR
	add_child(yard)
	var burns: Array = ridge.smokes.map(func(at: Vector3) -> Vector3: return at - ridge.FAR + FAR)
	var out := [yard, ridge.stump, burns]
	ridge.free()
	return out


## After it the tower is a stump, still burning.
func _seen_by_day() -> void:
	var burns: Array = _fort()[2]
	for i in burns.size():
		_smoke(burns[i], 60.0 if i == 0 else 26.0, 7.0 if i == 0 else 4.0)


## The tower while it stands: four legs that lean in, braced crosswise, a landing
## every so often with a cabin or a cable drum on it, the hoist up the middle,
## stays to the yard, and the array at the top, above the cloud. The legs are one
## mesh, which sinks into its foot when it goes.
func _tower(c: Node3D) -> void:
	_shaft = Node3D.new()
	_shaft.position = TOWER
	c.add_child(_shaft)
	var iron := StandardMaterial3D.new()
	iron.albedo_color = Color("30333d")
	iron.roughness = 0.85
	iron.disable_fog = true          # (it stands against the sky, not in the haze over the snow)
	var frame := SurfaceTool.new()
	frame.begin(Mesh.PRIMITIVE_TRIANGLES)
	var beam := func(a: Vector3, b: Vector3, wide: float) -> void:
		var m := BoxMesh.new()
		m.size = Vector3(wide, a.distance_to(b), wide)
		frame.append_from(m, 0, Transform3D(Basis(Quaternion(Vector3.UP, (b - a).normalized())), (a + b) * 0.5))
	var slab := func(at: Vector3, s: Vector3) -> void:
		var m := BoxMesh.new()
		m.size = s
		frame.append_from(m, 0, Transform3D(Basis.IDENTITY, at))
	var steps := 9
	var half := func(i: int) -> float: return lerpf(4.4, 1.9, float(i) / steps)
	var up := func(i: int) -> float: return BASE + (HIGH - BASE) * float(i) / steps
	var sides := [Vector2(-1, 1), Vector2(1, 1), Vector2(1, -1), Vector2(-1, -1)]
	for i in steps:
		var w: float = half.call(i)
		var v: float = half.call(i + 1)
		var y: float = up.call(i)
		var z: float = up.call(i + 1)
		for k in 4:
			var a: Vector2 = sides[k]
			var b: Vector2 = sides[(k + 1) % 4]
			beam.call(Vector3(a.x * w, y, a.y * w), Vector3(a.x * v, z, a.y * v), 0.8 - 0.03 * i)
			beam.call(Vector3(a.x * w, y, a.y * w), Vector3(b.x * v, z, b.y * v), 0.3)
			beam.call(Vector3(b.x * w, y, b.y * w), Vector3(a.x * v, z, a.y * v), 0.3)
			# (the rail round the landing)
			var r1 := v + 1.0
			beam.call(Vector3(a.x * r1, z + 1.3, a.y * r1), Vector3(b.x * r1, z + 1.3, b.y * r1), 0.2)
			beam.call(Vector3(a.x * r1, z, a.y * r1), Vector3(a.x * r1, z + 1.4, a.y * r1), 0.22)
		slab.call(Vector3(0, z, 0), Vector3(2.0 * v + 2.4, 0.5, 2.0 * v + 2.4))
		if i % 3 == 1:
			slab.call(Vector3(v * 0.5, z + 1.5, v + 0.2), Vector3(2.6, 2.6, 2.0))
		elif i % 3 == 2:
			slab.call(Vector3(-v - 0.6, z + 1.1, 0.4), Vector3(1.6, 1.8, 2.8))
	slab.call(Vector3(0, (BASE + HIGH) * 0.5, 0), Vector3(1.5, HIGH - BASE, 1.5))
	# (the stays: from the third and the sixth landing)
	for e in [[6, 27.0], [3, 17.0]]:
		for k in 4:
			var d: Vector2 = sides[k]
			var w: float = half.call(e[0])
			beam.call(Vector3(d.x * w, up.call(e[0]), d.y * w), Vector3(d.x * e[1], 1.0, d.y * e[1] * 0.8), 0.2)
	var legs := MeshInstance3D.new()
	legs.mesh = frame.commit()
	legs.material_override = iron
	legs.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_shaft.add_child(legs)
	var red := Models.glow(Color("ff4a2e"), 3.0)
	for i in [3, 6]:
		for s in [-1.0, 1.0]:
			var w: float = half.call(i)
			_bit(_shaft, ShipKit.box(Vector3.ONE * 0.7), Vector3(s * (w + 1.0), float(up.call(i)) + 1.7, w + 1.0), red)
	_array = Node3D.new()
	_array.position = TOWER + Vector3(0, HIGH, 0)
	c.add_child(_array)
	# A drum on a ring of struts, three dishes that look outwards, masts between them.
	for e in [[7.4, 6.6, 0.7, 0.6], [3.0, 2.6, 4.6, 3.0], [3.8, 3.8, 0.5, 5.4], [1.6, 2.2, 2.6, 6.8]]:
		_bit(_array, _drum(e[0], e[1], e[2]), Vector3(0, e[3], 0), iron)
	for k in 12:
		var a := TAU * k / 12.0
		_bit(_array, ShipKit.box(Vector3(0.25, 1.3, 0.25)), Vector3(sin(a) * 7.0, 1.4, cos(a) * 7.0), iron)
	for k in 3:
		var a := TAU * k / 3.0 + 0.35
		var out := Vector3(sin(a), 0, cos(a))
		var dish := _bit(_array, _drum(3.7, 0.5, 1.5), out * 5.4 + Vector3(0, 4.6, 0), iron)
		dish.basis = Basis(Quaternion(Vector3.UP, (out + Vector3.UP * 0.55).normalized()))
		_bit(dish, _drum(0.1, 0.14, 2.6), Vector3(0, 1.6, 0), iron)
		_bit(dish, ShipKit.box(Vector3.ONE * 0.5), Vector3(0, 3.0, 0), iron)
		_bit(_array, ShipKit.box(Vector3.ONE * 0.8), out.rotated(Vector3.UP, 1.05) * 7.2 + Vector3(0, 2.4, 0), red)
	for e in [[0.0, 0.0, 9.0], [1.2, -0.9, 5.0], [-1.1, 0.8, 6.0]]:
		_bit(_array, ShipKit.box(Vector3(0.24, e[2], 0.24)), Vector3(e[0], 8.0 + float(e[2]) * 0.5, e[1]), iron)
	_bit(_array, ShipKit.box(Vector3.ONE * 0.8), Vector3(0, 17.3, 0), red)


func _drum(top: float, foot: float, high: float) -> CylinderMesh:
	var y := CylinderMesh.new()
	y.top_radius = top
	y.bottom_radius = foot
	y.height = high
	y.radial_segments = 20
	y.rings = 1
	return y


func _bit(up: Node3D, mesh: Mesh, at: Vector3, mat: Material) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.position = at
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	up.add_child(m)
	return m


## The ledge over the city, on the other side of the slope before the gate: a
## head of rock with a flat top, and on it the Republic's two cannons, with the
## droids who took them.
func _ledge(r: RandomNumberGenerator) -> void:
	var rock := FastNoiseLite.new()
	rock.seed = 23
	rock.frequency = 0.055
	rock.fractal_octaves = 4
	# (out from the middle, and how far down: the top, its edge, the cliff in steps)
	var down := [[0.0, 0.0], [0.45, 0.05], [0.8, 0.0], [0.97, -0.1], [1.0, -0.9], [1.03, -4.2], [1.09, -6.4], [1.11, -10.5], [1.2, -13.2], [1.23, -19.0], [1.42, -25.0], [1.8, -33.0], [2.5, -46.0]]
	var around := 72
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in down.size():
		for i in around + 1:
			var a := TAU * (i % around) / around
			var d := Vector2(sin(a), cos(a))
			var wide := 19.0 + 1.8 * rock.get_noise_2d(d.x * 24.0, d.y * 24.0)
			var on_ := d * wide * float(down[k][0])
			var y := float(down[k][1])
			var rough := smoothstep(0.9, 1.1, float(down[k][0]))
			on_ += d * rough * 3.4 * rock.get_noise_3d(d.x * 40.0, y * 3.0, d.y * 40.0)
			y += rough * 2.2 * rock.get_noise_3d(d.x * 55.0 + 90.0, y * 2.0, d.y * 55.0) - (0.0 if k > 2 else 0.12 * rock.get_noise_2d(on_.x * 4.0, on_.y * 4.0))
			st.add_vertex(Vector3(on_.x, y, on_.y))
	for k in down.size() - 1:
		for i in around:
			var p := k * (around + 1) + i
			for q in [p, p + 1, p + around + 1, p + 1, p + around + 2, p + around + 1]:
				st.add_index(q)
	st.generate_normals()
	var m := MeshInstance3D.new()
	m.mesh = st.commit()
	m.material_override = MapLand.rock_mat(WORLD, "far" if (MapLand.WORLDS[WORLD] as Dictionary).has("far") else "rock")
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var c := Node3D.new()
	c.name = "Ledge"
	c.position = LEDGE
	add_child(c)
	c.add_child(m)
	var there := rad_to_deg(atan2(FAR.x - LEDGE.x, FAR.z - LEDGE.z))
	var kit := CompoundKit.Kit.new()
	kit.level(0.0, 1.1)
	for at: Vector3 in GUNS:
		kit.post(at - Vector3(0, 3.6, 0), [[3.7, 3.7, 0.0, steel("wall"), 0.2, 0.0], [3.6, 3.6, 2.9, steel("wall"), 0.1, 0.0], [3.6, 3.6, 3.25, steel("trim"), 0.8, 0.0], [3.45, 3.45, 3.6, steel("trim"), 1.0, 0.0]], 1.3)
	kit.commit(c)
	for i in GUNS.size():
		var n := Node3D.new()
		n.position = GUNS[i]
		n.rotation_degrees.y = there + [6.0, -9.0][i]           # (its model points along +z)
		c.add_child(n)
		var big := EnvProps.scene_part("field/big_gun.glb", "big_gun")
		if big == null:
			continue
		big.scale = Vector3.ONE * 1.6
		n.add_child(big)
		snowed(big, 0.25)
		var turn := big.find_child("Turn", true, false) as Node3D
		var barrel := big.find_child("Barrel", true, false) as Node3D
		# (round to the city: the short way for a gun with a wall of rock behind it)
		var home := rad_to_deg(atan2(-LEDGE.x - GUNS[i].x, -LEDGE.z - GUNS[i].z))
		_guns.append([turn, barrel, turn.rotation.y, wrapf(home - n.rotation_degrees.y, -180.0, 180.0)])
	# (dark against the sky: at that distance their snow paint is the colour of it)
	var shade := StandardMaterial3D.new()
	shade.albedo_color = Color(0.05, 0.05, 0.07, 0.62)
	shade.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	shade.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	shade.disable_fog = true
	for e in [[-15.6, 8.2, -60.0], [-9.4, 12.2, -28.0], [-7.6, 12.6, -44.0], [-6.2, 7.2, 20.0], [6.8, 14.2, -40.0]]:
		var d := DroidRig.create(false, false, false, "b1")
		for m_: MeshInstance3D in d.find_children("*", "MeshInstance3D", true, false):
			m_.material_overlay = shade
		d.position = Vector3(e[0], -0.04, e[1])
		d.rotation_degrees.y = e[2] + r.randf_range(-14.0, 14.0)
		c.add_child(d)
	for e in [[-17.0, -2.6], [5.2, 16.0]]:
		var pole := MeshInstance3D.new()
		pole.mesh = ShipKit.box(Vector3(0.14, 3.4, 0.14))
		pole.position = Vector3(e[0], 1.6, e[1])
		pole.material_override = steel("trim")
		c.add_child(pole)
		var lamp := MeshInstance3D.new()
		lamp.mesh = ShipKit.box(Vector3(0.42, 0.42, 0.42))
		lamp.position = Vector3(e[0], 3.4, e[1])
		lamp.material_override = Models.glow(Color("ff4a2e"), 3.0)
		c.add_child(lamp)


## They turn slowly, and not both at once.
func _guns_turn(dt: float) -> void:
	_turns += dt
	for i in _guns.size():
		var e: Array = _guns[i]
		var u := smoothstep(0.0, 1.0, clampf((_turns - [0.0, 2.2][i]) / [21.0, 24.0][i], 0.0, 1.0))
		(e[0] as Node3D).rotation.y = float(e[2]) + deg_to_rad(float(e[3])) * u


## Smoke that far off: black against the sky, not the colour of the haze.
## `old`: it has been burning for so many seconds only.
func _smoke(at: Vector3, high: float, wide: float, old := -1.0) -> CPUParticles3D:
	var p := plume(at, high, wide, Color(0.05, 0.045, 0.055), 44, 0.95)
	var m := (p.material_override as StandardMaterial3D).duplicate() as StandardMaterial3D
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.disable_fog = true
	m.proximity_fade_enabled = false
	p.material_override = m
	p.gravity *= 0.45
	if old >= 0.0:
		p.preprocess = old
		p.restart()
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
	# The array goes to pieces in it, the fire runs down the tower from floor to
	# floor, and then the tower goes, straight down (as SoiBlast has it from above).
	_soon.append([0.22, _pieces])
	for i in 5:
		_soon.append([0.85 + i * 0.24, _flare.bind(TOWER + Vector3(0, HIGH * (0.84 - i * 0.17), 6.0), 34.0 + i * 4.0)])
	_soon.append([1.0, func(): Sfx.play("boom_far_1", -5.0)])
	_soon.append([2.5, func(): Sfx.play("boom_far_2", -9.0)])
	_soon.append([SINKS + 1.5, func(): Sfx.play("bridge_fall", -13.0)])
	for i in 7:
		_soon.append([SINKS + 0.7 + i * 0.42, _dust_up.bind(i)])
	_soon.append([SINKS + 2.3, _flare.bind(TOWER + Vector3(2.0, 9.0, 9.0), 70.0)])
	_soon.append([SINKS + 2.6, func(): _smoke(FAR + TOWER + Vector3(0, 9.0, 0), 62.0, 9.0, 3.0)])


const SINKS := 2.1               # seconds after the flash

func _flare(at: Vector3, wide: float) -> void:
	var f := _soft_quad(Vector2.ONE * wide, Color(1.0, 0.62, 0.30, 1.0), true)
	f.position = FAR + at
	add_child(f)
	_tanks.append([f, 0.0])


func _pieces() -> void:
	_array.visible = false
	var r := RandomNumberGenerator.new()
	r.seed = 5
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color("2c2d3a")
	dark.disable_fog = true
	for i in 16:
		var m := MeshInstance3D.new()
		var hot := i % 3 == 0
		m.mesh = ShipKit.box(Vector3(r.randf_range(0.8, 4.4), r.randf_range(0.3, 0.9), r.randf_range(0.8, 3.0)) * (0.5 if hot else 1.0))
		m.material_override = Models.glow(Color("ff8a3c"), 2.4) if hot else dark
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.position = FAR + TOWER + Vector3(r.randf_range(-7, 7), HIGH + r.randf_range(-1, 5), r.randf_range(-3, 7))
		add_child(m)
		_bits.append([m, Vector3(signf(m.position.x - FAR.x - TOWER.x) * r.randf_range(2, 15), r.randf_range(1, 15), r.randf_range(-3, 8)), Vector3(r.randfn(), r.randfn(), r.randfn()) * 1.6])


## The snow and the dust it throws up where it comes down, rolling out low.
func _dust_up(i: int) -> void:
	var q := _soft_quad(Vector2(1.0, 0.52), Color(0.84, 0.76, 0.78, 0.0))
	q.position = FAR + TOWER + Vector3([0.0, -13.0, 14.0, -5.0, 25.0, -27.0, 7.0][i], 7.0 + (i % 3) * 3.0, 12.0 + i * 0.6)
	add_child(q)
	_dust.append([q, 0.0, [64.0, 48.0, 50.0, 78.0, 46.0, 48.0, 90.0][i]])


func _burn(n: int) -> void:
	for i in n:
		_soon.append([0.3 + i * 1.5, func():
			var at := FAR + Vector3([-40.0, 6.0, 30.0][i % 3], 6.0, 44.0)
			var f := _soft_quad(Vector2.ONE * 90.0, Color(1.0, 0.66, 0.36, 1.0), true)
			f.position = at
			add_child(f)
			_tanks.append([f, 0.0])
			_smoke(at, 44.0, 6.0, 2.0)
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
		"guns":
			_turns = 0.0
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
	if _turns >= 0.0:
		_guns_turn(dt)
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
		var u := maxf(0.0, _gone - SINKS)
		_shaft.position.y = TOWER.y - 1.2 * u - 3.6 * u * u
		_shaft.rotation = Vector3(0.0, 0.05, -0.012) * u
		_stub.visible = u > 1.6
		_shaft.visible = _shaft.position.y > -HIGH - 2.0
		if was < 6.4 and _gone >= 6.4:
			done.emit("array")
	for e in _bits:
		e[1] += Vector3.DOWN * 7.5 * dt
		(e[0] as Node3D).position += (e[1] as Vector3) * dt
		(e[0] as Node3D).rotation += (e[2] as Vector3) * dt
		(e[0] as Node3D).visible = (e[0] as Node3D).position.y > FAR.y
	for e in _dust:
		e[1] += dt
		var w := 1.0 - exp(-float(e[1]) * 0.75)
		(e[0] as Node3D).scale = Vector3.ONE * float(e[2]) * (0.25 + 0.95 * w)
		((e[0] as MeshInstance3D).material_override as StandardMaterial3D).albedo_color.a = 0.95 * smoothstep(0.0, 0.5, float(e[1])) * exp(-float(e[1]) * 0.09)
	for t in _tanks:
		t[1] += dt
		(t[0].material_override as StandardMaterial3D).albedo_color.a = exp(-float(t[1]) * 1.9)
		(t[0] as Node3D).scale = Vector3.ONE * (0.4 + 0.8 * (1.0 - exp(-float(t[1]) * 6.0)))
