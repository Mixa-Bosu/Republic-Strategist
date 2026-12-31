extends VetPlace
## Scene 20: the crystal plain outside Chaleydonia, in the middle of the
## night. The shuttle lies with her nose in the ground, one engine smoking, a
## torch on a box shines on what you've been trying to mend for an hour. Far
## behind stands the city, under a pale haze that drifts this way; and over the
## haze comes the gunship of the 83rd, who saw her go down.
##
## Metres, y up. The city and the haze lie at -z. She came down from there, so
## her nose points at +z and her right-hand side, with the open intake, is
## where you stand.
##
## Cues: come (and on the way: heard, lamp, turns, down, creed) · tap · scrape ·
## general · lay · mend · kick · engine · bear · aboard · leave.

const MIASMA := ["acrid", "hex", "litmus", "creed"]
const PALE := Color("b9c4a2")            # the gas, by the light there is
const SHIP_AT := Vector3(8.3, 0.0, -4.4)
const SHIP_YAW := 174.0
const PITCH := -3.4                      # her nose down
const ROLL := 2.6                        # and over to the wing that touched first
const HINGE := Vector3(0, 0.94, -9.29)   # of the hatch, in her own space
const INTAKE := Vector3(5.74, 1.22, -0.9) # the middle of it, in her right flank

const LAND_AT := Vector3(-5.0, 0.0, -15.2)   # where the gunship sits down, her open side to you
const CASE := 0.60                       # how high the two cases beside your man are
const COVERS := {"acrid": "cover_r", "hex": "cover_l"}   # (each to his own side: they don't cross)
## Where they stand in her bay: to starboard, aft, and which way (degrees, 90 is out of her door).
const BAY := {"acrid": [0.42, -0.15, 80.0], "hex": [0.40, 0.80, 70.0], "creed": [-0.50, 1.95, 90.0], "litmus": [-0.52, 0.10, 82.0]}
const EDGE := 0.60                       # that far the first two come forward to her sill once her door is open
## The big crystals that stand round the place: x, z, how tall.
const STANDS := [[-11.5, -7.5, 5.6], [-13.5, 0.5, 7.5], [-10.4, 5.6, 3.6], [-8.6, 10.2, 5.2], [-20.5, -9.5, 9.0], [-18.6, -3.0, 4.4], [-2.0, 14.5, 4.0], [2.6, 17.5, 7.0],
	[-19.0, 8.0, 12.0], [-6.8, 13.4, 2.2], [-12.4, -3.4, 2.4], [-10.6, 2.9, 1.7], [15.5, -7.0, 8.0], [17.0, 4.0, 10.0], [13.8, 12.0, 6.0]]
const LIES := [Vector2(0.25, -2.35), Vector2(0.05, -1.05), Vector2(-0.95, -3.0)]     # where there's room to lay a man down
const WIND := 3.4                        # metres a second: it lifts a cloak, and lets it fall again
const WINDS := Vector2(0.26, 0.97)       # which way the wind goes: from the city
const SEES := 1700.0                     # how far your eyes reach out here: as far as the stars

signal ticked(delta: float)

var ship: Node3D
var crew := {}                           # id -> VetFieldsMan
var lost: TrooperRig
var haze: VetHaze
var far_haze: VetHaze
var _bits: Array = []                    # every bank of haze and smoke
var _smoke: VetHaze
var gunship: VetFieldsGunship
var carry: VetFieldsCarry                # who has him in his arms, or had: Creed, and later your own man
var _aboard := {}                        # who stands in the gunship's bay now
var _laid := false
var _cloaks := {}                        # id -> the cloth on his shoulders
var _fan: Node3D
var _fan_v := 0.0
var _runs := 0.0                         # how far the engine is up
var _chunk: Node3D
var _glow: Array = []                    # the lamps of the engine
var _rough := FastNoiseLite.new()
var _hills := FastNoiseLite.new()
var _to_ship := Transform3D.IDENTITY
var _shake := 0.0
var _t := 0.0
var _jolt := 0.0


func build(_args: Array) -> void:
	_rough.seed = 11
	_rough.frequency = 0.055
	_rough.fractal_octaves = 3
	_hills.seed = 5
	_hills.frequency = 0.011
	for f in [_put_ship, _sky, _land, _crystals, _wreckage, _marks, _gunship, _people, _air_]:
		f.call()
	_cams()
	_solids()
	floor_at = floor_y
	Sfx.loop_at("wind_light", self, -9.0, 30.0, 200.0)


# ================================================================ the ground

## How high the ground is. Nearly flat where they walk; behind her the furrow
## she ploughed, and the earth she pushed up in front of her.
func _ground(x: float, z: float) -> float:
	var out := Vector2((x + 1.0) / 8.0, (z + 5.0) / 14.0).length()
	# (and flat where the gunship can sit)
	var pad := Vector2((x - LAND_AT.x) / 13.0, (z - LAND_AT.z) / 9.5).length()
	var y := _rough.get_noise_2d(x, z) * lerpf(0.03, 0.75, smoothstep(0.75, 2.6, out) * smoothstep(0.8, 1.6, pad))
	for e: Array in STANDS:
		# (a big one has heaved up the ground it came out of)
		var r := 0.30 * float(e[2]) + 0.25
		var d := Vector2(x - float(e[0]), z - float(e[1])).length_squared() / (r * r)
		if d < 6.0:
			y += (0.10 + 0.035 * float(e[2])) * exp(-d) * (1.0 + 0.9 * _rough.get_noise_2d(x * 6.0, z * 6.0))
	var far := Vector2(x, z).length()
	y += smoothstep(38.0, 110.0, far) * (1.0 - absf(_hills.get_noise_2d(x, z)) * 2.2) * 7.0
	var p := _to_ship * Vector3(x, 0, z)
	if p.z > 5.0 and p.z < 80.0 and absf(p.x) < 9.0:
		var along := smoothstep(5.0, 11.0, p.z) * (1.0 - smoothstep(40.0, 78.0, p.z)) * (0.8 + 0.5 * _rough.get_noise_2d(p.z * 3.0, 7.0))
		var ax := absf(p.x + 0.5 * _rough.get_noise_2d(p.z * 2.0, 90.0))
		y += along * (0.5 * exp(-pow((ax - 3.1) / 1.1, 2.0)) - 0.75 * exp(-pow(ax / 1.9, 2.0)))
	if p.z > 0.0 and p.z < 12.0 and p.x > 1.5 and p.x < 8.0:
		# (the bank under the engine on her high side: it lies on that, not on nothing)
		y += (0.46 + 0.045 * p.z) * smoothstep(0.0, 2.6, p.z) * (1.0 - smoothstep(9.0, 11.8, p.z)) * exp(-pow((p.x - 4.72) / 1.15, 2.0)) * (1.0 + 0.15 * _rough.get_noise_2d(x * 4.0, z * 4.0))
	if p.z < -1.0 and p.z > -14.0 and absf(p.x) < 8.0:
		var lane := smoothstep(1.15, 2.1, absf(p.x)) if p.z < -8.6 else 1.0
		for h in [[-2.5, -8.8, 0.85, 1.35], [2.4, -9.0, 0.62, 1.2], [-4.6, -4.4, 0.8, 1.5], [4.7, -3.9, 0.25, 0.9], [-1.9, -11.4, 0.4, 1.2], [2.0, -11.6, 0.3, 1.1]]:
			y += float(h[2]) * exp(-(pow(p.x - float(h[0]), 2.0) + pow(p.z - float(h[1]), 2.0)) / pow(float(h[3]), 2.0)) * lane * (1.0 + 0.6 * _rough.get_noise_2d(x * 5.0, z * 5.0))
	return y


## Where you and they walk: the ground, her ramp, the floor of her bay.
func floor_y(p: Vector2) -> float:
	var low := _ground(p.x, p.y)
	if gunship != null and gunship.landed:
		# (the floor of the gunship's bay, a step up)
		var g := gunship.ship.transform.affine_inverse() * Vector3(p.x, low, p.y)
		if absf(g.x) < 1.45 + 0.085 * clampf(g.z, 0.0, 1.7) and g.z > -0.9 and g.z < 3.7:      # (her sill isn't straight)
			return maxf(low, gunship.ship.position.y + VetFieldsGunship.FLOOR)
	var q := _to_ship * Vector3(p.x, low, p.y)
	if absf(q.x) > 1.05 or q.z < -12.8 or q.z > -2.7:
		return low
	var deck := low
	for i in 2:                          # (she leans: which spot of her is over it depends on how high it is)
		q = _to_ship * Vector3(p.x, deck, p.y)
		deck = (ship.transform * Vector3(q.x, _deck(q.z), q.z)).y
	if q.z < HINGE.z:
		return lerpf(low, maxf(deck, low), smoothstep(-12.78, -12.58, q.z))
	return deck


## The same in her own space: the ramp lies flat on the ground, tip and all.
func _deck(z: float) -> float:
	# (over the sill he has his foot up a little before it)
	return lerpf(HINGE.y + maxf(0.0, HINGE.z - z) * 0.0490, AttackShuttle.FLOOR + 0.015, smoothstep(HINGE.z - 0.25, -9.08, z))


func _land() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Fine squares near you, wide ones towards the hills.
	var line: Array[float] = []
	var x := 0.0
	var step := 0.42
	while x < 260.0:
		line.append(x)
		x += step
		if x > 13.0:
			step *= 1.13
	var ax: Array[float] = []
	for i in range(line.size() - 1, 0, -1):
		ax.append(-line[i])
	ax.append_array(line)
	var n := ax.size()
	for z in ax:
		for xx in ax:
			var p := Vector3(xx + 1.0, 0, z - 4.0)
			p.y = _ground(p.x, p.z)
			st.set_uv(Vector2(p.x, p.z) / 6.0)
			st.add_vertex(p)
	for i in n - 1:
		for j in n - 1:
			var a := i * n + j
			for v in [a, a + 1, a + n, a + 1, a + n + 1, a + n]:
				st.add_index(v)
	st.generate_normals()
	st.generate_tangents()
	var m := StandardMaterial3D.new()
	m.albedo_texture = load("res://assets/ground/rock058_albedo.jpg")
	m.albedo_color = Color("6b7a96")
	m.roughness = 0.72
	for e in ["normal", "nor"]:
		var f := "res://assets/ground/rock058_%s.jpg" % e
		if ResourceLoader.exists(f):
			m.normal_enabled = true
			m.normal_texture = load(f)
			m.normal_scale = 1.2
			break
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3.ONE / 6.0
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	var mi := MeshInstance3D.new()
	mi.name = "Ground"
	mi.mesh = st.commit()
	mi.material_override = m
	add_child(mi)


func _free(p: Vector3, r: float) -> bool:
	if Vector2((p.x + 1.0) / (6.5 + r), (p.z + 7.0) / (13.0 + r)).length() < 1.0:
		return false
	if Vector2((p.x - LAND_AT.x) / (12.5 + r), (p.z - LAND_AT.z) / (8.5 + r)).length() < 1.0:
		return false
	var q := _to_ship * p
	return absf(q.x) > 7.0 + r or q.z > 13.0 + r or q.z < -15.0 - r


# ================================================================ crystals, stones, the city

func _crystals() -> void:
	var sets := [[], [], [], []]
	var deep := range(4).map(func(k: int) -> ArrayMesh: return _deep(k))
	var big := []
	for e: Array in STANDS:
		var k := rng.randi() % 4
		MapLand._rooted(sets[k], MapLand._stand(Vector3(e[0], 0.0, e[1]), e[2], rng, 0.14), e[2], _ground)
		big.append([deep[k], sets[k][-1], e[2]])
	for i in 70:
		var a := rng.randf() * TAU
		var d := rng.randf_range(24.0, 110.0)
		var p := Vector3(sin(a) * d, 0, cos(a) * d)
		if not _free(p, 3.0) or (absf(p.x) < 9.0 and p.z < -20.0 and p.z > -46.0):
			continue
		var h := rng.randf_range(4.0, 15.0) * (0.55 + d / 110.0)
		if p.z < -10.0 and p.z > -70.0 and absf(p.x + 9.0) < 17.0:
			h *= 0.4                      # (nor do these stand in the gunship's way)
		if absf(p.x / maxf(-p.z, 1.0)) < 0.34 and p.z < 0.0:
			h *= 0.42                     # (the city shows over these)
		MapLand._rooted(sets[i % 4], MapLand._stand(p, h, rng, 0.2), h, _ground)
	for i in 90:
		var a := rng.randf() * TAU
		var d := rng.randf_range(7.0, 32.0)
		var p := Vector3(sin(a) * d - 1.0, 0, cos(a) * d - 4.0)
		if not _free(p, 0.2):
			continue
		var h := rng.randf_range(0.3, 1.5)
		MapLand._rooted(sets[i % 4], MapLand._stand(p, h, rng, 0.25), h, _ground)
	# What she broke on her way: single pieces that lie in the furrow, and between those that still stand round her nose.
	var broken := []
	for i in 120:
		var q := Vector3(rng.randf_range(-6.0, 6.0), 0, rng.randf_range(10.0, 42.0))
		if i % 3 == 0:
			q = Vector3([-2.4, 2.5, -4.7, 4.9][i % 4] + rng.randfn() * 0.8, 0, [-9.2, -9.4, -4.8, -4.4][i % 4] + rng.randfn() * 0.8)
		if absf(q.x) < 1.35 and q.z < 0.0:
			continue
		if i % 3 == 0:
			q.x += [-0.8, 0.8, 0.0, 0.0][i % 4]
		var p := _to_ship.affine_inverse() * q
		var h := rng.randf_range(0.18, 0.8)
		var at := MapLand._stand(p, h, rng, 0.2)
		if not _clear_of_her(q, h * 0.3) or not _clear_of_things(p, h * 0.3):
			continue
		if i % 3 == 0:
			MapLand._rooted(sets[i % 4], at, h, _ground)
			continue
		broken.append(_along_ground(p, Vector3(at.basis.z.x, 0, at.basis.z.z).normalized(), h, i * 1.7))
	# And at the feet of the big ones what has come off them, among stones.
	var own := RandomNumberGenerator.new()
	own.seed = 41
	var foot := []
	for e: Array in STANDS:
		for i in 7 + int(e[2]):
			var a := own.randf() * TAU
			var d := float(e[2]) * own.randf_range(0.15, 0.40) + 0.2
			var p := Vector3(float(e[0]) + sin(a) * d, 0, float(e[1]) + cos(a) * d)
			if i % 3 == 0:
				foot.append(MapLand._stand(Vector3(p.x, _ground(p.x, p.z), p.z), own.randf_range(0.9, 1.7) + 0.16 * float(e[2]), own, 0.2))
			else:
				var way := own.randf() * TAU
				broken.append(_along_ground(p, Vector3(sin(way), 0, cos(way)), own.randf_range(0.12, 0.30) + 0.03 * float(e[2]), i * 1.3))
	for e: Array in big:
		_breaks_out(e[0], e[1], e[2], own, sets, foot)
	MapLand._many(self, _piece(), MapLand.crystal_mat("christophsis"), broken, true)
	for k in 4:
		MapLand._many(self, deep[k], MapLand.crystal_mat("christophsis"), sets[k], true)
	var stones := []
	var kinds: Array = MapLand._pieces("stones")
	for k in kinds:
		stones.append([])
	if not kinds.is_empty():
		for i in 230:
			var a := rng.randf() * TAU
			var d := sqrt(rng.randf()) * 24.0
			var p := Vector3(sin(a) * d - 1.0, 0, cos(a) * d - 4.0)
			var s := rng.randf_range(0.8, 3.0) * (1.0 if _free(p, 0.0) else 0.45)
			p.y = _ground(p.x, p.z) - 0.015 * s
			stones[i % kinds.size()].append(MapLand._stand(p, s, rng, 0.14))
		for i in foot.size():
			stones[i % kinds.size()].append(foot[i])
		for k in kinds.size():
			MapLand._many(self, kinds[k], MapLand._clutter_mat("stones", kinds[k], "7f90b4", 1.0), stones[k], false)
	# Chaleydonia, behind it all.
	var city := Node3D.new()
	add_child(city)
	var rows := []
	for i in 26:
		var x := (i - 12.5) * 8.5 + rng.randf_range(-4, 4)
		var mid := exp(-pow(x / 62.0, 2.0))
		rows.append([x, -205.0 + rng.randf_range(-34, 26), rng.randf_range(5, 10), rng.randf_range(16, 34) + 62.0 * mid * rng.randf_range(0.45, 1.0)])
	VetKit.towers(city, rng, -2.0, rows)
	VetKit.weld(city)


## Where a piece that long lies: along the ground, one end of it a little in.
func _along_ground(p: Vector3, way: Vector3, h: float, turned: float) -> Transform3D:
	var end := p + way * h
	way = Vector3(end.x, _ground(end.x, end.z) + h * 0.03, end.z) - Vector3(p.x, _ground(p.x, p.z) - h * 0.02, p.z)
	var up := way.normalized()
	var x := up.cross(Vector3.UP).normalized()
	return Transform3D((Basis(x, up, x.cross(up)) * Basis(Vector3.UP, turned)).scaled(Vector3.ONE * h), Vector3(p.x, _ground(p.x, p.z) + h * 0.03, p.z))


## Where the shafts of a big one break out of the ground: young crystals that lean
## away from it, and stones, all along every side of theirs.
func _breaks_out(of: ArrayMesh, at: Transform3D, h: float, own: RandomNumberGenerator, young: Array, stones: Array) -> void:
	var v: PackedVector3Array = of.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	for i in range(0, v.size(), 9):
		var ends := []
		for e in [[i, i + 2], [i + 1, i + 4]]:
			var low := at * v[e[0]]
			var high := at * v[e[1]]
			if low.y > _ground(low.x, low.z) or high.y < _ground(high.x, high.z):
				break
			for step in 10:
				var mid := (low + high) * 0.5
				if mid.y < _ground(mid.x, mid.z):
					low = mid
				else:
					high = mid
			ends.append(low)
		if ends.size() < 2:
			continue
		var side: Vector3 = ends[1] - ends[0]
		var out := Vector3.UP.cross(side).normalized()
		for n in int(side.length() / 0.38 + own.randf()):
			var p := (ends[0] as Vector3) + side * own.randf() + out * own.randf_range(-0.02, 0.10)
			p.y = _ground(p.x, p.z)
			if own.randf() < 0.3:
				stones.append(MapLand._stand(p - Vector3(0, 0.02, 0), own.randf_range(1.0, 2.2) + 0.12 * h, own, 0.5))
			else:
				var lean := Basis(Vector3.UP.cross(out).normalized(), own.randf_range(0.15, 0.75)) * Basis(Vector3.UP, own.randf() * TAU)
				(young[own.randi() % 4] as Array).append(Transform3D(lean.scaled(Vector3.ONE * (own.randf_range(0.20, 0.50) + 0.03 * h)), p))


## A crowd of crystals whose shafts go on down into the ground, each its own way:
## one that leans shows no cut foot where the ground falls away under it.
static func _deep(k: int) -> ArrayMesh:
	var a := MapLand.crystal_mesh(k).surface_get_arrays(0)
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	for i in range(0, v.size(), 9):         # (three triangles a side: two of the shaft, one of the tip)
		var low := [v[i], v[i + 1]]
		var high := [v[i + 2], v[i + 4]]
		for e in [[i, 0], [i + 1, 1], [i + 3, 1]]:
			v[e[0]] = (low[e[1]] as Vector3) + ((low[e[1]] as Vector3) - (high[e[1]] as Vector3)).normalized() * 0.16
	a[Mesh.ARRAY_VERTEX] = v
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return m


## Does nothing of that size at q (her own space, level) stand in her hull or on her ramp?
func _clear_of_her(q: Vector3, r: float) -> bool:
	if absf(q.x) < 1.35 + r and q.z < 0.0:
		return false
	return not (absf(q.x) < (3.3 if q.z > -8.0 else 2.4) + r and q.z > -9.6 - r and q.z < 9.0)


## Nor in what lies about where he has been working.
func _clear_of_things(p: Vector3, r: float) -> bool:
	for a: Array in [[Vector2(2.3, -4.6), Vector2(2.1, 0.4)], [Vector2(2.6, -3.0), Vector2(3.1, -2.3)], [Vector2(3.1, -2.3), Vector2(2.9, -0.9)], [Vector2(2.1, 0.4), Vector2(1.2, 1.4)], [Vector2(-2.1, 0.2), Vector2(-2.0, 1.1)]]:
		if Geometry2D.get_closest_point_to_segment(Vector2(p.x, p.z), a[0], a[1]).distance_to(Vector2(p.x, p.z)) < 0.5 + r:
			return false
	return true


## One broken off: a metre from its jagged foot to its tip, both ends shut.
static func _piece() -> ArrayMesh:
	var r := RandomNumberGenerator.new()
	r.seed = 21
	var rings := [[], []]
	for i in 6:
		var a := TAU * i / 6.0
		var out := r.randf_range(0.085, 0.115)
		rings[0].append(Vector3(cos(a) * out * 0.9, r.randf_range(-0.03, 0.07), sin(a) * out * 0.9))
		rings[1].append(Vector3(cos(a) * out, 0.76 + 0.09 * cos(a + 1.0), sin(a) * out))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	for i in 6:
		var j := (i + 1) % 6
		for v in [[rings[0][i], 0.2], [rings[0][j], 0.2], [rings[1][i], 0.75], [rings[0][j], 0.2], [rings[1][j], 0.75], [rings[1][i], 0.75], [rings[1][i], 0.75], [rings[1][j], 0.75], [Vector3(0.02, 1.0, 0.01), 1.0],
				[rings[0][j], 0.2], [rings[0][i], 0.2], [Vector3(0.01, 0.05, -0.02), 0.35]]:
			st.set_color(Color(v[1], 0.4, 0))
			st.add_vertex(v[0])
	st.generate_normals()
	return st.commit()


# ================================================================ sky, light, haze

func _sky() -> void:
	var sky := VetKit.night(self, env, 0.0, Color("16233c"), false)
	var sm := sky.material_override as ShaderMaterial
	sm.set_shader_parameter("low", Vector3(0.189, 0.266, 0.266))
	sm.set_shader_parameter("high", Vector3(0.092, 0.134, 0.161))
	sm.set_shader_parameter("band", Vector3(0.042, 0.049, 0.035))
	env.fog_enabled = true
	env.fog_light_color = Color("46574a")
	env.fog_density = 0.011
	env.fog_sky_affect = 0.55
	env.ambient_light_color = Color("3c5074")
	env.ambient_light_energy = 0.75
	light = Node3D.new()
	add_child(light)
	var moon := DirectionalLight3D.new()
	moon.light_color = Color("9db8e8")
	moon.light_energy = 0.8
	moon.rotation_degrees = Vector3(-34, -115, 0)
	moon.shadow_enabled = true
	moon.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	moon.directional_shadow_max_distance = 34.0
	moon.shadow_blur = 1.4
	light.add_child(moon)


func _air_() -> void:
	# The bank they come out of, and the one over the city.
	haze = VetHaze.make(self, AABB(Vector3(-30, -0.5, -40), Vector3(56, 17.0, 26)), 560, 8.8, PALE.darkened(0.26), 0.34)
	haze.flow = Vector3(0.12, 0, 0.5)
	haze.heavy = 0.8
	haze.near = Vector2(2.0, 8.0)
	haze.edge = Vector3(5, 7.0, 7)
	far_haze = VetHaze.make(self, AABB(Vector3(-130, -4, -215), Vector3(260, 34, 120)), 150, 46.0, PALE.darkened(0.55), 0.13)
	far_haze.flow = Vector3(0.5, 0, 1.2)
	far_haze.heavy = 0.8
	# Thin rags of it that are here already, low over the ground.
	var rags := VetHaze.make(self, AABB(Vector3(-13, -0.05, -17), Vector3(20, 0.9, 20)), 60, 2.2, PALE.darkened(0.5), 0.05)
	rags.flow = Vector3(0.1, 0, 0.35)
	rags.near = Vector2(0.8, 3.0)
	_rags = rags
	_bits = [haze, far_haze, rags]
	# Light behind them, in the haze.
	ShipKit.spot(light, Vector3(-4, 7, -22), Vector3(-0.6, 0.6, -6), Color("c9dca8"), 9.0, 38, 34, false)
	haze.lamp(0, Vector3(-3, 3.0, -21), Color("9db184"), 15.0, 0.42)
	# And her own work lamp, high on her flank behind you: whoever comes up to you has a face.
	ShipKit.spot(light, Vector3(3.6, 4.6, 7.2), Vector3(-0.6, 0.9, -1.6), Color("e2e6cc"), 3.4, 40, 22, false)
	# One engine smokes.
	var from: Vector3 = ship.transform * Vector3(3.5, 2.6, 7.6)
	_smoke = VetHaze.make(self, AABB(Vector3(from.x - 0.35, from.y, from.z - 0.35), Vector3(0.7, 9.0, 0.7)), 80, 1.5, Color("0f1114"), 0.4)
	_smoke.flow = Vector3(0, 1.1, 0)
	_smoke.spread = 3.4
	_smoke.edge = Vector3(0, 1.6, 0)
	_smoke.rotation = Vector3(0.10, 0, -0.16)
	_smoke.lamp(0, from + Vector3(0, 0.2, 0), Color("ff7a30"), 2.2, 0.7)
	_bits.append(_smoke)
	var ember := ShipKit.lamp(light, from + Vector3(-0.2, 0.3, 0.6), Color("ff7a34"), 1.6, 5.0, false)
	# (and what shows in the intake once she runs)
	_glow = [ember, ShipKit.lamp(light, ship.transform * (INTAKE + Vector3(0.55, 0.0, 0.0)), Color("8fc4ff"), 0.0, 3.4, false)]


# ================================================================ the shuttle

func _put_ship() -> void:
	ship = AttackShuttle.create()
	ship.name = "Shuttle"
	add_child(ship)
	var b := Basis(Vector3.UP, deg_to_rad(SHIP_YAW)) * Basis(Vector3.RIGHT, deg_to_rad(PITCH)) * Basis(Vector3.BACK, deg_to_rad(ROLL))
	ship.transform = Transform3D(b, SHIP_AT)
	ship.position.y = 0.09 - (b * HINGE).y      # (the sill of her hatch is level with the ground)
	_to_ship = Transform3D(Basis(Vector3.UP, deg_to_rad(SHIP_YAW)), Vector3(SHIP_AT.x, 0, SHIP_AT.z)).affine_inverse()
	AttackShuttle.legs(ship, 0.0)
	AttackShuttle.wings(ship, 1.0)
	AttackShuttle.hatch(ship, 1.0)
	AttackShuttle.part(ship, "Ramp").rotation.x = deg_to_rad(AttackShuttle.RAMP + 16.0 + 3.2)
	# The left wing touched first: it lies broken beside her.
	AttackShuttle.part(ship, "WingL").rotation.z = deg_to_rad(-34.0)
	AttackShuttle.part(ship, "WingTipL").rotation.z = deg_to_rad(-24.0)


func _wreckage() -> void:
	# The intake in her flank, open, and what's stuck in it. (Its z is into her.)
	var hub := Node3D.new()
	hub.name = "Intake"
	ship.add_child(hub)
	hub.position = INTAKE
	hub.rotation_degrees.y = -90
	var steel := VetKit.worn(Color("5a6068"), 0.5, 0.8, 0.35, 0.7, 0.0)
	var dark := VetKit.worn(Color("101317"), 0.5, 0.6, 0.6, 0.3, 0.0)
	var red := VetKit.worn(Color("6e1f1b"), 0.6, 0.8, 0.5, 0.2, 0.0)
	for e in [[[[0.47, -0.02], [0.50, 0.15], [0.56, 0.17], [0.60, 0.13], [0.62, 0.0]], red], [[[0.0, 0.012], [0.475, 0.012]], dark], [[[0.475, 0.015], [0.47, 0.155]], steel]]:
		var r := VetKit.lathe(hub, e[0], e[1], Vector3.ZERO, 40, true)
		r.rotation_degrees.x = -90
	for i in 8:
		var a := TAU * (i + 0.5) / 8.0
		VetKit.box(hub, Vector3(0.05, 0.05, 0.03), Vector3(sin(a) * 0.57, cos(a) * 0.57, -0.16), steel, Vector3(0, 0, -rad_to_deg(a)))
	_fan = Node3D.new()
	_fan.add_to_group("loose")
	hub.add_child(_fan)
	_fan.position.z = -0.075
	for i in 11:
		var arm := Node3D.new()
		_fan.add_child(arm)
		arm.rotation.z = TAU * i / 11.0
		VetKit.box(arm, Vector3(0.13, 0.37, 0.010), Vector3(0, 0.27, 0), steel, Vector3(0, 38, 0))
	var nose := VetKit.lathe(_fan, [[0.095, -0.02], [0.085, 0.04], [0.05, 0.10], [0.0, 0.12]], steel, Vector3.ZERO, 20)
	nose.rotation_degrees.x = -90
	VetKit.weld(_fan)
	_fan.rotation.z = 0.3
	_chunk = Node3D.new()
	add_child(_chunk)
	var c := MeshInstance3D.new()
	c.mesh = _shard()
	c.material_override = MapLand.crystal_mat("christophsis")
	_chunk.add_child(c)
	_chunk.global_transform = Transform3D(hub.global_basis * Basis.from_euler(Vector3(0.7, 0.4, 0.5)), hub.global_transform * Vector3(0.12, 0.16, -0.10))
	# The torch on its box, the tools, a plate taken off her side.
	var things := Node3D.new()
	add_child(things)
	var by := Vector3(1.55, 0, 1.0)
	by.y = _ground(by.x, by.z)
	var box := VetKit.worn(Color("5b3a2c"), 0.6, 0.8, 0.6, 0.3, 0.0)
	VetKit.box(things, Vector3(0.52, 0.24, 0.30), by + Vector3(0, 0.12, 0), box, Vector3(0, 24, 0))
	VetKit.box(things, Vector3(0.54, 0.05, 0.32), by + Vector3(0, 0.235, 0), dark, Vector3(0, 24, 0))
	VetKit.box(things, Vector3(0.18, 0.03, 0.04), by + Vector3(0, 0.29, 0), steel, Vector3(0, 24, 0))
	for e in [[0.5, 0.34, 40.0, 0.26], [0.66, 0.12, 10.0, 0.20], [0.42, 0.60, 75.0, 0.31]]:
		var at: Vector3 = by + Vector3(-float(e[0]), 0, float(e[1]))
		_spanner(things, Transform3D(Basis(Vector3.UP, deg_to_rad(float(e[2]))), Vector3(at.x, _ground(at.x, at.z) + 0.012, at.z)), e[3], VetKit.worn(Color("3b3f45"), 0.5, 0.7, 0.5, 0.35, 0.0))
	var off: Vector3 = _intake() + Vector3(0.02, 0, 1.60)
	_cover(things, Transform3D(Basis.from_euler(Vector3(6, 33, 4) * PI / 180.0), Vector3(off.x, _ground(off.x, off.z) + 0.055, off.z)), dark)
	var from: Vector3 = ship.transform * (INTAKE + Vector3(0.1, -0.3, -0.75))
	var hangs := [from]
	for e in [[-0.015, 0.34, 0.0], [-0.035, 0.18, 0.015], [-0.04, 0.085, 0.05], [-0.02, 0.035, 0.11], [0.04, 0.017, 0.18]]:      # (it hangs down, and turns out along the ground)
		hangs.append(Vector3(from.x + e[0], _ground(from.x + e[0], from.z + e[2]) + e[1], from.z + e[2]))
	VetKit.cable(things, hangs, 0.013, null, 0.04)
	var line := [hangs[-1]]
	# (round behind the lid, where nobody walks)
	for e in [[2.62, -3.00], [2.86, -2.92], [3.06, -2.72], [3.12, -2.42], [3.08, -2.08], [3.00, -1.74], [3.02, -1.38], [2.98, -1.02], [2.82, -0.68], [2.62, -0.36], [2.42, -0.04], [2.24, 0.26], [2.10, 0.55]]:
		line.append(Vector3(e[0], _ground(e[0], e[1]) + 0.017, e[1]))
	VetKit.cable(things, line + [Vector3(by.x + 0.34, by.y + 0.06, by.z - 0.17), Vector3(by.x + 0.21, by.y + 0.12, by.z - 0.09)], 0.013)
	# Two cases one on the other, where your man stands.
	var by2 := Vector3(-2.02, 0, 0.62)
	by2.y = _ground(by2.x, by2.z) - 0.02
	var green := VetKit.worn(Color("4a5148"), 0.6, 0.8, 0.6, 0.2, 0.0)
	for e in [[0.0, 0.34, 0.0, box], [0.34, 0.28, 7.0, green]]:
		VetKit.box(things, Vector3(0.46, float(e[1]) - 0.035, 0.98), by2 + Vector3(0, float(e[0]) + float(e[1]) * 0.5 - 0.0175, 0), e[3], Vector3(0, e[2], 0))
		VetKit.box(things, Vector3(0.48, 0.035, 1.0), by2 + Vector3(0, float(e[0]) + float(e[1]) - 0.0175, 0), dark, Vector3(0, e[2], 0))
		var turned := Basis(Vector3.UP, deg_to_rad(float(e[2])))
		for z in [-0.3, 0.3]:
			VetKit.box(things, Vector3(0.03, 0.07, 0.06), by2 + turned * Vector3(0.24, float(e[0]) + float(e[1]) - 0.05, z), steel, Vector3(0, e[2], 0))
		# (irons round its corners, and a grip at either end)
		for z in [-0.485, 0.485]:
			for x in [-0.225, 0.225]:
				VetKit.box(things, Vector3(0.034, float(e[1]) - 0.040, 0.034), by2 + turned * Vector3(x, float(e[0]) + float(e[1]) * 0.5 - 0.0175, z), dark, Vector3(0, e[2], 0))
			var g := by2 + turned * Vector3(0.0, float(e[0]) + float(e[1]) * 0.55, z * 1.055)
			VetKit.rod(things, g - turned * Vector3(0.075, 0, 0), g + turned * Vector3(0.075, 0, 0), 0.010, steel)
			for x in [-0.075, 0.075]:
				VetKit.box(things, Vector3(0.018, 0.03, 0.036), g + turned * Vector3(x, 0, -signf(z) * 0.012), dark, Vector3(0, e[2], 0))
	VetKit.weld(things)
	_torch(by + Vector3(-0.05, 0.31, -0.04))
	# Her own lamps still work: one in the bay.
	ShipKit.lamp(light, ship.transform * Vector3(0, 2.7, -6.2), Color("ff9a6a"), 0.9, 4.2, false)


## An open spanner that long, flat on the ground: its shaft, and a jaw at either end.
func _spanner(up: Node3D, at: Transform3D, long: float, mat: Material) -> void:
	var put := func(size: Vector3, p: Vector3, turn := 0.0) -> void:
		VetKit.box(up, size, at * p, mat, Vector3(0, rad_to_deg(at.basis.get_euler().y) + turn, 0))
	put.call(Vector3(0.016, 0.007, long - 0.05), Vector3.ZERO)
	for k: float in [1.0, -1.0]:
		var w := 0.021 if k > 0.0 else 0.016
		put.call(Vector3(w * 1.7, 0.010, 0.020), Vector3(0, 0, k * (long * 0.5 - 0.022)))
		for x: float in [1.0, -1.0]:
			put.call(Vector3(0.010, 0.010, 0.030), Vector3(x * w * 0.78, 0, k * (long * 0.5 - 0.004)), x * k * 16.0)


## The lid off her engine, inside up: a rim, two ribs, the holes of its bolts,
## and the corner somebody bent getting it off.
func _cover(up: Node3D, at: Transform3D, dark: Material) -> void:
	var tin := VetKit.worn(Color("7f7c72"), 0.5, 0.95, 0.5, 0.45, 0.0)
	var put := func(size: Vector3, p: Vector3, mat: Material, tip := Vector3.ZERO) -> void:
		var b := at.basis * Basis.from_euler(tip * PI / 180.0)
		VetKit.box(up, size, at * p, mat, b.get_euler() * 180.0 / PI)
	put.call(Vector3(0.50, 0.012, 0.44), Vector3(-0.06, 0, 0), tin)
	put.call(Vector3(0.12, 0.012, 0.31), Vector3(0.25, 0, -0.065), tin)
	put.call(Vector3(0.15, 0.012, 0.14), Vector3(0.255, 0.028, 0.155), tin, Vector3(-16, 0, 24))
	for k in [-1.0, 1.0]:
		put.call(Vector3(0.50, 0.034, 0.018), Vector3(-0.06, 0.012, 0.211 * k), tin)
		put.call(Vector3(0.022, 0.024, 0.40), Vector3(-0.06 + 0.11 * k, 0.012, 0), tin)
		for x in [-0.27, -0.06, 0.15]:
			put.call(Vector3(0.02, 0.003, 0.02), Vector3(x, 0.0075, 0.183 * k), dark)
	put.call(Vector3(0.018, 0.034, 0.44), Vector3(-0.301, 0.012, 0), tin)
	put.call(Vector3(0.018, 0.034, 0.29), Vector3(0.301, 0.012, -0.075), tin)


## A lump the size of a fist.
func _shard() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	var r := RandomNumberGenerator.new()
	r.seed = 3
	var top := []
	var low := []
	for i in 6:
		var a := TAU * i / 6.0
		top.append(Vector3(cos(a), 0, sin(a)) * r.randf_range(0.045, 0.07) + Vector3(0, r.randf_range(0.02, 0.05), 0))
		low.append(Vector3(cos(a), 0, sin(a)) * r.randf_range(0.04, 0.065) - Vector3(0, r.randf_range(0.02, 0.05), 0))
	var a := Vector3(0.01, 0.10, 0.0)
	var b := Vector3(-0.01, -0.09, 0.015)
	for i in 6:
		var j := (i + 1) % 6
		for v in [[top[i], 0.7], [top[j], 0.7], [a, 1.0], [low[i], 0.2], [b, 0.0], [low[j], 0.2], [top[i], 0.7], [low[i], 0.2], [top[j], 0.7], [top[j], 0.7], [low[i], 0.2], [low[j], 0.2]]:
			st.set_color(Color(v[1], 0.6, 0))
			st.add_vertex(v[0])
	st.generate_normals()
	return st.commit()


## Your torch: the only warm light out here.
func _torch(at: Vector3) -> void:
	var n := Node3D.new()
	add_child(n)
	n.position = at
	var to := Vector3(-1.1, 1.0, -3.6)
	n.look_at_from_position(at, to)
	var skin := VetKit.worn(Color("2b3036"), 0.3, 0.6, 0.5, 0.4, 0.0)
	VetKit.rod(n, Vector3(0, 0, 0.12), Vector3(0, 0, -0.05), 0.021, skin)
	VetKit.rod(n, Vector3(0, 0, -0.05), Vector3(0, 0, -0.10), 0.034, skin)
	var glass := VetKit.rod(n, Vector3(0, 0, -0.100), Vector3(0, 0, -0.103), 0.030, VetKit.lit(Color("ffe3b4"), 5.0))
	glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var ray := at + (to - at).normalized() * 0.12
	ShipKit.spot(light, ray, to, Color("ffdfae"), 7.5, 33, 19, true)
	ShipKit.lamp(light, ray + Vector3(0, 0.25, 0.1), Color("ffcf94"), 0.55, 3.2, false)
	VetKit.star(self, ray, 0.55, Color(1.0, 0.82, 0.55) * 0.7, false)


# ================================================================ where, and who

func _intake() -> Vector3:
	return ship.transform * INTAKE


func _marks() -> void:
	var at := func(called: String, x: float, z: float, yaw: float) -> void:
		mark(called, Vector3(x, floor_y(Vector2(x, z)), z), yaw)
	at.call("start", 0.15, 1.7, 182.0)
	at.call("mate", -1.25, 1.05, 176.0)
	at.call("acrid", -2.35, -1.15, 24.0)
	at.call("hex", -3.3, -2.3, 40.0)
	at.call("litmus", -1.25, -3.75, 22.0)
	at.call("creed", 0.25, -3.6, 0.0)
	at.call("lay", 0.25, -2.35, -90.0)
	at.call("creed_by", 1.55, -2.55, -24.0)      # once he has put him down: at his feet
	at.call("hex_near", -2.95, -2.45, 38.0)      # where they stay once they've been up to you
	at.call("litmus_near", 1.75, -0.75, -36.0)
	at.call("cover_l", -6.7, -5.9, -42.0)              # (clear of the end of her wing)
	at.call("cover_r", -1.6, -9.4, 118.0)
	at.call("air", -10.0, -46.0, 0.0)
	marks["air"].origin.y = 13.0
	at.call("pad", LAND_AT.x, LAND_AT.z, 0.0)
	marks["pad"].origin.y += 2.0
	at.call("case", -2.02, 0.62, 90.0)
	var i := _intake()
	at.call("intake", i.x - 1.0, i.z + 0.07, 88.0)
	at.call("mend", i.x - 0.70, i.z + 0.05, 88.0)       # (as near as his hand needs it)
	at.call("engine", i.x - 0.8, i.z + 0.9, 118.0)
	var ramp: Vector3 = ship.transform * Vector3(0, 1.0, -13.2)
	at.call("ramp", ramp.x, ramp.z, SHIP_YAW + 180.0)
	var bay: Vector3 = ship.transform * Vector3(0.1, 1.0, -5.6)
	at.call("bay", bay.x, bay.z, SHIP_YAW)
	at.call("back", -0.6, -0.4, 172.0)
	start = "start"


func _gunship() -> void:
	gunship = VetFieldsGunship.new()
	add_child(gunship)
	gunship.set_up(LAND_AT, func(p: Vector2) -> float: return _ground(p.x, p.y))


func _miasma(id: String) -> TrooperRig:
	var b: Dictionary = Bodygroups.decode(Cast.look_of(id, true).trim_prefix("clone_unassigned:"))
	b.helmet = true
	b.back = "radio"
	b.poncho = true
	b = Bodygroups.comms_rule(b)
	var r := TrooperRig.create(VetMen.TALL, Color.WHITE, "clone_unassigned:" + Bodygroups.encode(b), COVERS.has(id))
	r.anim_set = "hub"
	r.anim = "gest/idle_rifle" if id == "acrid" else "gest/idle_neutral"
	add_child(r)
	men[id] = r
	if id == "hex":
		r.carry = "away"
	_cloaks[id] = r.get_children().filter(func(c): return c is PonchoCloth)
	return r


func _people() -> void:
	var gaits := {"acrid": ["heavy", 1.10], "hex": ["easy", 1.38], "litmus": ["bounce", 1.12], "creed": ["carry", 0.98]}
	var stands := {"acrid": "gest/idle_rifle", "hex": "gest/idle_happy2", "litmus": "gest/idle_neutral", "creed": "gest/idle_neutral"}
	for id: String in MIASMA:
		var m := VetFieldsMan.new(_miasma(id), floor_y)
		m.gait = gaits[id][0]
		m.pace = gaits[id][1]
		m.stand = stands[id]
		m.careful = true
		crew[id] = m
		_aboard[id] = true
	# Your own man: his rifle in both his hands, and a case beside him to lay it on.
	var mate := person("mate", "mate", {"pack": true, "gun": true, "flour": 0.5})
	mate.anim = "gest/idle_rifle"
	crew.mate = VetFieldsMan.new(mate, floor_y)
	crew.mate.pace = 1.0
	crew.mate.careful = true
	crew.mate.play("gest/idle_rifle", 0.0)
	# The one who stayed in the lift, in Creed's arms.
	lost = VetMen.make(self, "lost", {"flour": 0.6})
	lost.hinged = {"l": true, "r": true}
	men["lost"] = lost
	carry = VetFieldsCarry.new(crew.creed, lost, floor_y)
	carry.hold()
	# And the pilot, in the back of her.
	var p := VetMen.make(self, "pilot", {"flour": 0.0})
	men["pilot"] = p
	VetFieldsPilot.sit(self, ship, p, 6)
	VetFieldsPilot.blanket(ship, 6)
	for r: TrooperRig in men.values():
		_thin_shadow(r, r == p)
	for id: String in MIASMA:
		(men[id] as TrooperRig).visible = false
	lost.visible = false
	_in_her_bay()


## What throws no shadow of its own: what lies under his plates or his cloth,
## and the thin things. (Seven men are a lot of triangles to draw twice more.)
func _thin_shadow(r: TrooperRig, none := false) -> void:
	for x in r.find_children("*", "MeshInstance3D", true, false):
		var n := String(x.name)
		if none or n.begins_with("body_smd") or n.begins_with("radio_hoses") or n.begins_with("poncho_scarf") or n.contains("visor") \
				or (n.begins_with("radio_pack") and men.values().has(r) and r.outfit.contains("poncho=1")):
			(x as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _cams() -> void:
	var all := AABB(Vector3(-14, -2, -30), Vector3(20, 8, 46))
	camera("haze", Vector3(0.35, 1.38, 3.9), Vector3(-0.55, 1.22, -5.0), 42, null)
	camera("wide", Vector3(-6.6, 2.7, 4.6), Vector3(0.6, 0.9, -2.6), 58, all)
	camera("beside", Vector3(2.05, 1.55, -0.35), Vector3(-0.35, 1.32, 1.25), 52, null)     # (you and whoever is with you, from the side)
	camera("engine", _intake() + Vector3(-2.5, 0.75, 1.9), _intake() + Vector3(-0.45, -0.25, 0.0), 50, null)
	camera("hatch", ship.transform * Vector3(3.4, 3.6, -14.8), ship.transform * Vector3(-0.2, 1.4, -9.8), 58, AABB(Vector3(2.4, -2, 4.4), Vector3(9, 6, 10)))
	camera("bay", ship.transform * Vector3(0.72, 3.0, -3.1), ship.transform * Vector3(-0.25, 1.4, -8.2), 72, AABB(ship.transform * Vector3(0, 1, -6.0) - Vector3(1.6, 1.5, 3.3), Vector3(3.2, 4, 6.6)))


func _solids() -> void:
	for w in [[Vector2(-1, 0), 9.0], [Vector2(0, -1), 14.5], [Vector2(0, 1), 12.5], [Vector2(1, 0), 11.5]]:
		walls.append(w)
	var put := func(x0: float, x1: float, z0: float, z1: float) -> void:
		solid(ship.transform * Vector3((x0 + x1) * 0.5, 0, (z0 + z1) * 0.5) * Vector3(1, 0, 1), Vector3(x1 - x0, 1, z1 - z0), SHIP_YAW)
	put.call(-5.3, 5.3, -2.75, 9.2)
	put.call(3.6, 5.9, -3.7, 9.2)
	put.call(4.6, 5.0, -5.2, -3.6)
	put.call(1.05, 2.6, -9.9, -2.7)
	put.call(-2.6, -1.05, -9.9, -2.7)
	put.call(-14.0, -2.6, -4.0, 9.0)
	post(Vector3(1.55, 0, 1.0), 0.34)
	solid((marks.case as Transform3D).origin, Vector3(0.5, 1.0, 1.02))


# ================================================================ every frame

var _eye: Camera3D
var _eye_far := 0.0

func _see_far() -> void:
	var c := get_viewport().get_camera_3d() if is_inside_tree() else null
	if c == null or c.far >= SEES:
		return
	_eye = c
	_eye_far = c.far
	c.far = SEES


func _exit_tree() -> void:
	if is_instance_valid(_eye) and _eye_far > 0.0:
		_eye.far = _eye_far


func tick(delta: float) -> void:
	super(delta)
	_see_far()
	if delta <= 0.0:
		for h: VetHaze in _bits:
			h.tick(0.0)
		return
	_t += delta
	for h: VetHaze in _bits:
		h.tick(delta)
	_with_stage()
	_sways(delta)
	gunship.tick(delta, _you().origin)
	_in_her_bay(delta)
	for m: VetFieldsMan in crew.values():
		m.tick(delta)
	carry.tick(delta)
	_blow(delta)
	ticked.emit(delta)
	_engine(delta)


## The wind from the city, over all of them: the cloth has its own gusts and
## lulls (PonchoCloth), each man's at his own moment. Under the gunship there's
## hers on top of it, stronger the nearer he stands.
func _blow(delta: float) -> void:
	for id: String in _cloaks:
		var r: TrooperRig = men[id]
		if not r.visible:
			continue
		var v := Vector3(WINDS.x, 0.0, WINDS.y) * WIND
		if _aboard.has(id):
			v *= 0.35                    # (she keeps most of it off them)
		else:
			v += gunship.wind(r.position)
		for c: PonchoCloth in _cloaks[id]:
			c.wind = v
	# She drives the gas off the plain, and it comes back once she's quiet.
	var b := gunship.blast
	haze.level = move_toward(haze.level, lerpf(1.0, 0.42, smoothstep(0.1, 0.7, b)), delta * (0.22 if b > 0.1 else 0.03))
	haze.flow = haze.flow.lerp(Vector3(0.12, 0.0, 0.5).lerp(Vector3(-0.8, 0.5, -5.5), b), 1.0 - exp(-1.5 * delta))
	_rags.flow = _rags.flow.lerp(Vector3(0.1, 0.0, 0.35).lerp(Vector3(1.0, 0.0, 6.5), b), 1.0 - exp(-2.5 * delta))


var _rags: VetHaze

var _edge := {}                          # who has come forward to her sill, and how far (0..1)

## Her door is open: two steps up to the sill.
func _to_the_sill(id: String, when: float) -> void:
	var m: VetFieldsMan = crew[id]
	while gunship.age < when:
		await ticked
	m.play("loco/walk_forward", 0.3)
	await _during(0.95, func(u: float) -> void: _edge[id] = u * u * (3.0 - 2.0 * u))
	if not _covering.has(id):
		m.play("gest/idle_rifle", 0.3)


## Whoever is in her bay goes where she goes.
func _in_her_bay(delta := 0.0) -> void:
	for id: String in _aboard:
		var m: VetFieldsMan = crew[id]
		var at: Array = BAY[id]
		var spot := Transform3D(Basis(Vector3.UP, deg_to_rad(float(at[2]))), Vector3(at[0] + EDGE * float(_edge.get(id, 0.0)), VetFieldsGunship.FLOOR, at[1]))
		if _aboard[id] is Array:             # (he has just got in: from where he stands to his place)
			_aboard[id][1] = minf(1.0, float(_aboard[id][1]) + delta / 0.85)
			spot = (_aboard[id][0] as Transform3D).interpolate_with(spot, TrooperRig.ease(_aboard[id][1]))
		m.rig.transform = gunship.ship.transform * spot
		m.yaw = atan2(m.rig.basis.z.x, m.rig.basis.z.z)
		m._last = m.rig.transform
		if m.body != null and is_instance_valid(m.body):
			# (back in, he's on his own feet till her door is shut)
			var stands: bool = _aboard[id] is Array and not _shut
			m.body.upright = stands
			m.body.loose = stands
			m.body.walking = false
			m.body.afloor = not stands


var _shut := false                       # her door, behind them all

## The scene player that shows this place (none in a test).
func _stage() -> LiveStage:
	return get_parent().get_parent() as LiveStage if get_parent() != null else null


var _met := false
var _own := {}                           # who is this place's own just now

## The scene player's men have boots and a back of their own: the same ones go
## on here. Whoever a cue has isn't given another way of standing meanwhile;
## where he looks is still the story's, unless the cue has him look at something.
func _with_stage() -> void:
	var stage := _stage()
	if stage == null:
		return
	if not _met:
		_met = true
		for id in ["lost", "pilot"]:
			var lies: LiveMan = stage.men.get(id)
			if lies != null:
				lies.free = true
				if lies.body != null:
					lies.body.queue_free()
					lies.body = null
		for id: String in crew:
			_share(id, stage.men.get(id))
	for id: String in _own:
		var lm: LiveMan = stage.men.get(id)
		if lm == null:
			continue
		lm.free = true
		lm.yaw = lm.rig.rotation.y
		if not _eyes.has(id):
			lm._mind(0.0)
			(crew[id] as VetFieldsMan).look(lm.looks)


func _share(id: String, lm: LiveMan) -> void:
	if lm == null or lm.body == null:
		return
	var m: VetFieldsMan = crew[id]
	m.body = lm.body
	m.body.after = func(delta: float) -> void:
		if not lm.free:
			lm._posed(delta)
		elif lm._has_gun():
			m.rig.gun_follow()     # (the rifle goes where his hands are now)
		m._after(delta)
	if _own.has(id):
		lm.free = true


## With his rifle before him, his hands on his hips or his arms folded, he only
## breathes in that clip: now and then his weight goes over onto his other leg.
func _sways(delta: float) -> void:
	var stage := _stage()
	for id: String in crew:
		var lm: LiveMan = stage.men.get(id) if stage != null else null
		if lm == null or lm.free or lm.doing != LiveMan.STAND or not is_instance_valid(lm.body) or not lm.clip in QUIET:
			_sway_in[id] = randf_range(1.0, 3.0)
			continue
		_sway_in[id] = float(_sway_in.get(id, 2.0)) - delta
		if _sway_in[id] <= 0.0:
			_sway_in[id] = randf_range(4.0, 8.0)
			lm.body.shift()


const QUIET := ["gest/idle_rifle", "walk/hips", "walk/one_hip", "walk/belt", "walk/folded"]
var _sway_in := {}                       # id -> seconds till he does


const KEEPS := ["_fresh", "_look", "_look_v", "_around", "_around_v", "_turn", "_lead", "_drag", "_drag_v", "_tall", "_once", "_centre", "bow", "swing", "dip", "over"]
var _eyes := {}

## A cue has him, or has done with him.
func _mine(id: String, yes: bool) -> void:
	var m: VetFieldsMan = crew[id]
	if yes:
		_own[id] = true
	else:
		_own.erase(id)
		_eyes.erase(id)
	var stage := _stage()
	var lm: LiveMan = stage.men.get(id) if stage != null else null
	if lm == null:
		return
	if yes:
		lm.free = true
		if is_instance_valid(m.body):
			m.body.upright = true
			m.body.loose = true
		if lm.rig.flow != null:
			lm.rig.flow.minds = false
	elif lm.free:
		# (his back and his hips go on from where they are, he doesn't start anew)
		var kept := {}
		if is_instance_valid(m.body):
			for k in KEEPS:
				kept[k] = m.body.get(k)
		lm.take_over()
		for k: String in kept:
			m.body.set(k, kept[k])
		lm.stood = maxf(lm.stood, 4.0)


func _look_at(id: String, p: Vector3) -> void:
	_eyes[id] = true
	(crew[id] as VetFieldsMan).look(p)


func _look_free(id: String) -> void:
	_eyes.erase(id)
	(crew[id] as VetFieldsMan).look(Vector3.INF)


func _engine(delta: float) -> void:
	_fan_v = move_toward(_fan_v, _runs * 26.0, delta * 7.0)
	_fan.rotation.z += _fan_v * delta
	(_glow[0] as OmniLight3D).light_energy = (1.3 + 0.5 * sin(_t * 11.0) * sin(_t * 7.3)) * (1.0 - 0.7 * _runs)
	# (a boot against her side: all of it shivers a little, and is still again)
	_jolt = maxf(0.0, _jolt - delta * 3.4)
	_fan.position = Vector3(sin(_t * 91.0), cos(_t * 77.0), 0) * 0.006 * _jolt * _jolt + Vector3(0, 0, -0.075)
	if _glow.size() > 1:
		(_glow[1] as OmniLight3D).light_energy = 1.5 * smoothstep(3.0, 24.0, _fan_v) * (1.0 + 0.08 * sin(_t * 31.0))


# ================================================================ cues

func cue(what: String, args := []) -> bool:
	if super(what, args):
		return true
	match what:
		"come": _come()
		"tap": _tap()
		"general": _general()
		"mend": _mend()
		"scrape": _scrape()
		"lay": _lay()
		"kick": _kick()
		"engine": _start()
		"leave": _leave()
		"bear": _bear()
		"aboard": _bear_aboard()
		_: return false
	return true


## So many seconds of the place's own time.
func _secs(t: float) -> void:
	while t > 0.0:
		t -= await ticked


## fn.call(0 to 1) over so many seconds.
func _during(secs: float, fn: Callable) -> void:
	var t := 0.0
	while t < secs:
		t += await ticked
		fn.call(clampf(t / secs, 0.0, 1.0))


var _pad_box: Variant = null
var _ball_box: Variant = null
var _wing_box: Variant = null

func _come() -> void:
	gunship.come()
	# (nobody stands where she sits down)
	solid(LAND_AT + Vector3(-2.0, 0, 0), Vector3(16.6, 1.0, 3.6))
	_pad_box = boxes[-1]
	# (and the glass turret on her side, ahead of the door)
	solid(LAND_AT + Vector3(0.85, 0, 2.95), Vector3(1.15, 1.0, 1.75))
	_ball_box = boxes[-1]
	# (her wing comes down to a man's shoulders out at its end)
	solid(LAND_AT + Vector3(-3.87, 0, 6.90), Vector3(3.45, 1.0, 2.4))
	_wing_box = boxes[-1]
	for id: String in MIASMA:
		_mine(id, true)
		(men[id] as TrooperRig).visible = true
		_aboard[id] = true
	lost.visible = true
	(crew.acrid as VetFieldsMan).play("gest/idle_rifle", 0.0)
	_to_the_sill("hex", 12.85)
	_to_the_sill("acrid", 13.15)
	for e in [[1.8, "heard"], [6.3, "lamp"], [11.6, "turns"], [VetFieldsGunship.DOWN, "down"]]:
		_later(e[0], func() -> void: done.emit(e[1]))
	while gunship.age < 13.86:
		await ticked
	_covers("hex", Vector2(-0.12, 1.05))
	while gunship.age < 14.22:
		await ticked
	_covers("acrid", Vector2(-0.28, 1.05))
	while not gunship.landed:
		await ticked
	await _secs(0.9)
	_walks_off("creed", [Vector3(-5.5, 0, -10.4), (marks.creed as Transform3D).origin], "creed")
	await _secs(2.6)
	_walks_off("litmus", [Vector3(-5.6, 0, -10.6), (marks.litmus as Transform3D).origin], "litmus")


## Off her sill while she's still in the air: down into his knees, a push, both
## boots on the ground with his rifle up, and off at a run; then on a knee with
## his back to you, first one side of her, then the other.
func _covers(id: String, off: Vector2) -> void:
	var m: VetFieldsMan = crew[id]
	_covering[id] = true
	var r := m.rig
	r.play_anim("loco/jump_up", 0.24, 0.0)
	r.clip_speed(DropOff.UP_LOW / 0.34)
	await _secs(0.34)
	r.clip_speed(1.0)
	Sfx.play_at("armour_move_2", r, -6.0)
	await _secs(DropOff.UP_OFF - DropOff.UP_LOW)
	_aboard.erase(id)
	_edge.erase(id)
	var from := r.transform
	var yaw := atan2(from.basis.z.x, from.basis.z.z)
	var to := from.origin + Vector3(off.x, 0, off.y)
	to.y = floor_y(Vector2(to.x, to.z))
	var up := 1.1
	var air := (up + sqrt(up * up + 2.0 * 9.8 * maxf(0.1, from.origin.y - to.y))) / 9.8
	var falls := [0]
	await _during(air, func(u: float) -> void:
		var t := u * air
		var on := (u * u * 2.0 if u < 0.25 else u - 0.125) / 0.875     # (he gets going as his knees push)
		r.position = Vector3(lerpf(from.origin.x, to.x, on), maxf(to.y, from.origin.y + up * t - 4.9 * t * t), lerpf(from.origin.z, to.z, on))
		r.basis = from.basis.slerp(Basis(Vector3.UP, yaw), minf(u * 2.0, 1.0))
		if falls[0] < 2 and air - t <= DropOff.DOWN_ON:
			falls[0] = 2
			r.play_part("loco/jump_down", maxf(0.0, DropOff.DOWN_ON - air + t), r._player.get_animation("loco/jump_down").length, 0.13)
		elif falls[0] < 1 and t > 0.12:
			falls[0] = 1
			r.play_anim("loco/jump_loop", 0.12, 0.0)
		m._last = r.transform)
	r.position = to
	m._last = r.transform
	_afloor(m, false)
	Sfx.play_at("boots_land_%d" % (1 if id == "hex" else 3), r, -3.0)
	await _secs(DropOff.DOWN_GO - DropOff.DOWN_ON + (0.21 if id == "hex" else 0.13))
	_mine(id, false)
	_told("run", [id, COVERS[id]])
	if id == "hex":
		await _secs(0.4)
	while _still_going(id):
		await ticked
	_told("pose", [id, "loco/idle_crouching_aiming"])
	_raise(m, KNEELS_UP, 0.4)
	await _secs(1.9 if id == "acrid" else 3.0)
	_told("pose", [id, "off"])
	_raise(m, 0.0, 0.5)
	await _secs(0.5)
	_told("run", [id, id])
	while _still_going(id):
		await ticked
	_covering.erase(id)
	if id == "acrid":
		done.emit("come")


var _covering := {}

const KNEELS_UP := 0.074     # that much higher, or the knee he's on is in the ground
const TOE := 0.035           # his toes' joint over what he stands on
const ANKLE := 0.107         # and his ankle

## Up by that, his front boot and his toes behind him down on the ground again.
func _raise(m: VetFieldsMan, to: float, secs: float) -> void:
	var r := m.rig
	var from := r._model.position.y
	m.over = func(_delta: float) -> void:
		var ankle := r.bone_pos("l_foot")
		m.boot_down("l", clampf(ankle.y - floor_y(Vector2(ankle.x, ankle.z)) - ANKLE, 0.0, r._model.position.y))
		# (his shin turns about his knee, no more than that)
		var knee := r.bone_pos("r_calf")
		var toe := r.bone_pos("r_toe")
		var gap := (toe.y - floor_y(Vector2(toe.x, toe.z)) - TOE) * r._model.position.y / KNEELS_UP
		var shin := r.bone_pos("r_foot") - knee
		var hinge := (knee - r.bone_pos("r_thigh")).cross(shin)
		if gap > 0.0 and hinge.length() > 0.001:
			var by := -asin(clampf(gap / maxf(knee.distance_to(toe), 0.1), 0.0, 0.4))
			CrewBody._twist(r.skeleton(), r.skeleton().global_basis.get_rotation_quaternion(), r._bone["r_calf"], Quaternion(hinge.normalized(), by))
	# (down again once his knee is off the ground)
	var late := 0.35 if to < from else 0.0
	await _during(secs, func(u: float) -> void: r._model.position.y = lerpf(from, to, TrooperRig.ease(clampf((u - late) / (1.0 - late), 0.0, 1.0))))
	if to <= 0.0:
		m.over = Callable()


func _still_going(id: String) -> bool:
	var stage := _stage()
	return stage != null and stage.men.has(id) and not (stage.men[id] as LiveMan).arrived


## A command of the story's, from here.
func _told(what: String, words: Array) -> void:
	var stage := _stage()
	if stage != null:
		stage.run(what, words)


## Out of her side door when she's down, a step onto the ground, and on.
func _walks_off(id: String, points: Array, called: String) -> void:
	var m: VetFieldsMan = crew[id]
	_aboard.erase(id)
	m.rig.rotation = Vector3(0, m.yaw, 0)
	if is_instance_valid(m.body):
		m.body.afloor = false
		m.body.upright = true
	var to: Transform3D = marks[id]
	# (straight out through the middle of the opening, shoulders and all: her door lies behind z 1.88)
	var way := [gunship.bay(Vector3(0.55, 0, 0.80)), gunship.bay(Vector3(1.6, 0, 0.72)), gunship.bay(Vector3(2.7, 0, 0.72))]
	_goes(id, way + points, to.basis.get_euler().y, way.size() + 1)
	while m.busy():
		await ticked
	if id != "creed":
		_mine(id, false)
	else:
		# (round the one in his arms as well, not only round him)
		var c := m.rig.transform
		solid(c * Vector3(0.05, 0, 0.57), Vector3(1.35, 1.0, 0.55), rad_to_deg(m.yaw))
		_held_box = boxes[-1]
		_holds_him("creed")
	done.emit(called)


## A man's whole weight in his arms while they talk: now and then it goes over
## onto his other leg, and he hitches him up.
func _holds_him(id: String) -> void:
	var m: VetFieldsMan = crew[id]
	var held := carry
	_holder = id
	var i := 0
	while true:
		await _secs(rng.randf_range(4.0, 7.5) if i > 0 else 3.0)
		if _holder != id or not is_instance_valid(m.body):
			return
		m.body.shift()
		i += 1
		if i % 2 == 0:
			await _secs(0.5)
			if _holder == id:
				await _during(0.9, func(u: float) -> void: held.hitch = 0.045 * pow(sin(PI * u), 2.0))


var _holder := ""


## A cue's own man on his way, round what stands there and round whoever stands
## there, you as well. The first `plain` points and the last `tail` ones are
## gone to straight (out of a door, up a ramp).
func _goes(id: String, points: Array, then := NAN, plain := 0, tail := 0) -> void:
	var m: VetFieldsMan = crew[id]
	var stage := _stage()
	var out := []
	var from := Vector2(m.at().x, m.at().z)
	for i in points.size():
		var p := Vector2(points[i].x, points[i].z)
		if stage != null and i >= plain and i < points.size() - tail and from.distance_to(p) > 0.6:
			var others := movers
			var y := _you_stand().origin
			movers = others + [[Vector2(y.x, y.z), 0.4]]
			var round_them := stage.way(from, p, stage.men.get(id))
			movers = others
			for k in range(1, round_them.size() - 1):
				out.append(round_them[k])
		out.append(p)
		from = p
	m.go(out, then)


## Up to somebody, wherever he is by the time he gets there. near: how far from
## him he stops, side: how far to the other one's left, by: what he goes past on
## his way there.
func _up_to(id: String, whom: Callable, near: float, side := 0.0, by := []) -> void:
	var m: VetFieldsMan = crew[id]
	for i in 3:
		var w: Transform3D = whom.call()
		var f := Vector3(w.basis.z.x, 0, w.basis.z.z).normalized()
		var to := w.origin + f * near + f.cross(Vector3.UP) * -side
		if Vector2(to.x - m.at().x, to.z - m.at().z).length() < (0.10 if i == 0 else 0.30):
			break
		var d := w.origin - to
		_goes(id, by + [to] if i == 0 else [to], atan2(d.x, d.z))
		while m.busy():
			await ticked
	var now := (whom.call() as Transform3D).origin - m.at()
	if absf(angle_difference(m.yaw, atan2(now.x, now.z))) > 0.12:
		m.face(atan2(now.x, now.z))
		while m.busy():
			await ticked


## Where you stand, and which way you look (+z).
func _you_stand() -> Transform3D:
	var e := _you()
	return Transform3D(Basis(Vector3.UP, atan2(-e.basis.z.x, -e.basis.z.z)), Vector3(e.origin.x, floor_y(Vector2(e.origin.x, e.origin.z)), e.origin.z))


## Two knocks with the flat of his fingers on somebody's helmet, with the hand he
## hasn't got his rifle in. top: the spot, each frame. hit: what happens at each.
func _knock(m: VetFieldsMan, top: Callable, hit: Callable) -> void:
	var up := [0.0]
	var at := func() -> Array:
		var t: Vector3 = top.call()
		var back := (m.at() - t) * Vector3(1, 0, 1)
		back = back.normalized()
		var tilt := deg_to_rad(4.0 + 26.0 * float(up[0]))
		var lies := (-back * cos(tilt) + Vector3.UP * sin(tilt)).normalized()
		return [t + back * 0.075 + Vector3.UP * (0.012 + 0.085 * float(up[0])), lies, (Vector3.DOWN * cos(tilt) - back * sin(tilt)).normalized(), Vector3(0.75, -0.55, 0.1), 0.12]
	up[0] = 1.0
	m.hand("l", at, 1.15, Vector3(0, 0.0, 0.03))
	await _secs(1.2)
	for i in 2:
		await _during(0.13, func(u: float) -> void: up[0] = 1.0 - u * u)
		hit.call()
		await _during(0.20, func(u: float) -> void: up[0] = 0.8 * TrooperRig.ease(u))
		await _secs(0.05)
	await _secs(0.15)
	m.let_go("l", 1.0)


## Hex, for luck: the one with the shaking rifle first, then you.
func _tap() -> void:
	var h: VetFieldsMan = crew.hex
	var mate: VetFieldsMan = crew.mate
	while _covering.has("hex"):
		await ticked
	_mine("hex", true)
	var crown := func() -> Vector3: return mate.rig.bone_moved("head") * Vector3(0.0, 1.862, 0.050)
	_look_at("hex", mate.at() + Vector3(0, 1.62, 0))
	# (beside him, and round by that side: his rifle may point straight ahead. He stops a quarter of a metre short of that)
	await _up_to("hex", func() -> Transform3D: return mate.rig.transform, 0.14, -0.58, [mate.at() + mate.rig.basis * Vector3(-0.65, 0, 1.6)])
	await _knock(h, crown, func() -> void:
		Sfx.play_at("hit_armour_2", mate.rig, -21.0)
		mate.turn_bone("head", Vector3(5, 0, 0), 0.07)
		_later(0.09, func() -> void: mate.turn_bone("head", Vector3.ZERO, 0.24)))
	done.emit("tapped")
	await _secs(0.2)
	_look_at("hex", _you().origin)
	await _up_to("hex", _you_stand, 0.88, 0.12)
	_look_at("hex", _you().origin)
	var over_eyes := func() -> Vector3:
		var e := _you()
		var f := Vector3(-e.basis.z.x, 0, -e.basis.z.z).normalized()
		return e.origin + f * 0.085 + Vector3(0, 0.135, 0)
	await _knock(h, over_eyes, func() -> void:
		Sfx.play_at("hit_armour_3", h.rig, -17.0)
		var stage := _stage()
		if stage != null:
			stage.shake(2.2, 0.22))
	done.emit("tap")
	await _secs(0.45)
	# (his rifle hangs till he's away from you: up in both his hands it would go through your legs)
	_look_free("hex")
	var to: Transform3D = marks.hex_near
	_goes("hex", [to.origin], to.basis.get_euler().y)
	while h.busy():
		await ticked
	_mine("hex", false)


func _later(secs: float, fn: Callable) -> void:
	await _secs(secs)
	fn.call()


# ---------------------------------------------------------------- Litmus and his jar

var _jar: Node3D
var _dust: Node3D
var _blade: Node3D

func _make_jar() -> void:
	var rig: TrooperRig = men.litmus
	_jar = Node3D.new()
	var n := Node3D.new()
	_jar.add_child(n)
	n.rotation.z = -PI / 2                 # (its lid on the side of his thumb)
	n.position.y = 0.030
	var glass := VetKit.glass(0.16, Color(0.80, 0.92, 0.95))
	VetKit.lathe(n, [[0.0, -0.040], [0.027, -0.040], [0.030, -0.036], [0.030, 0.026], [0.024, 0.036], [0.024, 0.046]], glass, Vector3.ZERO, 18, true)
	VetKit.lathe(n, [[0.0255, 0.040], [0.0265, 0.043], [0.0255, 0.046]], VetKit.worn(Color("8a8f94"), 0.3, 0.6, 0.4, 0.6, 0.0), Vector3.ZERO, 18, true)
	_dust = VetKit.lathe(n, [[0.0, 0.0], [0.0265, 0.0], [0.0265, 0.022], [0.012, 0.027], [0.0, 0.028]], VetKit.worn(Color("d9d6c0"), 0.2, 0.4, 0.95, 0.0, 0.0), Vector3(0, -0.038, 0), 18)
	_dust.scale = Vector3(1, 0.05, 1)
	rig.hand_prop(_jar, "l", 0.0)
	_blade = Node3D.new()
	var steel := VetKit.worn(Color("a9afb4"), 0.3, 0.5, 0.3, 0.8, 0.0)
	VetKit.box(_blade, Vector3(0.016, 0.0014, 0.070), Vector3(0.012, 0.020, 0.105), steel)
	VetKit.box(_blade, Vector3(0.013, 0.010, 0.095), Vector3(0.012, 0.020, 0.022), VetKit.worn(Color("2b3036"), 0.3, 0.6, 0.6, 0.1, 0.0))
	rig.hand_prop(_blade, "r", 0.0)
	_jar.visible = false
	_blade.visible = false


## He's already at your shoulder plate with it.
func _scrape() -> void:
	var m: VetFieldsMan = crew.litmus
	_mine("litmus", true)
	if _jar == null:
		_make_jar()
	_look_at("litmus", _you().origin + Vector3(0, -0.2, 0))
	# (out of his pocket as he comes)
	var mine := func(p: Vector3) -> Vector3: return m.rig.global_transform.orthonormalized() * p
	var way := func(p: Vector3) -> Vector3: return (m.rig.global_basis.orthonormalized() * p).normalized()
	m.hand("l", func() -> Array: return [mine.call(Vector3(0.17, 1.0, 0.10)), way.call(Vector3(-0.35, -0.55, 0.75)), way.call(Vector3(-0.9, 0.1, -0.35)), Vector3(0.6, -0.6, -0.5), 0.6], 0.55)
	m.hand("r", func() -> Array: return [mine.call(Vector3(-0.17, 1.0, 0.10)), way.call(Vector3(0.35, -0.55, 0.75)), way.call(Vector3(0.9, 0.1, -0.35)), Vector3(-0.6, -0.6, -0.5), 0.6], 0.6)
	_later(0.55, func() -> void:
		_jar.visible = true
		_blade.visible = true
		m.hand("l", func() -> Array: return [mine.call(Vector3(0.10, 1.17, 0.31)), way.call(Vector3(-0.72, 0.10, 0.60)), way.call(Vector3(-0.55, 0.05, -0.80)), Vector3(0.6, -0.8, -0.2), 0.62], 0.7)
		m.hand("r", func() -> Array: return [mine.call(Vector3(-0.13, 1.13, 0.30)), way.call(Vector3(0.45, 0.25, 0.85)), way.call(Vector3(0.75, -0.55, -0.20)), Vector3(-0.6, -0.8, -0.2), 0.62], 0.7))
	await _up_to("litmus", _you_stand, 0.78, -0.27, [Vector3(-1.45, 0, -2.75)])      # (well clear of the one in Creed's arms)
	# The edge of the plate on your right shoulder, as your own eyes have it.
	var plate := func() -> Transform3D:
		var y := _you_stand()
		return Transform3D(y.basis, y.origin + Vector3(0, _you().origin.y - y.origin.y, 0)) * Transform3D(Basis.IDENTITY, Vector3(-0.215, -0.205, 0.235))
	var stroke := [0.0]
	var to_you := func() -> Vector3: return (_you_stand().origin - m.at()).normalized()
	m.bow(9.0, 0.8)
	m.hand("l", func() -> Array:
		var p: Transform3D = plate.call()
		return [p.origin + p.basis * Vector3(-0.012, -0.082, 0.055), way.call(Vector3(-0.62, 0.14, 0.77)), way.call(Vector3(-0.76, 0.08, -0.62)), Vector3(0.6, -0.85, -0.1), 0.62], 0.7)
	m.hand("r", func() -> Array:
		var p: Transform3D = plate.call()
		var k := float(stroke[0])
		var fwd: Vector3 = to_you.call()
		return [p.origin + p.basis * Vector3(-0.055 + 0.012 * k, 0.045 - 0.050 * k, 0.110), (fwd * 0.62 + p.basis.x * 0.55 + Vector3.DOWN * 0.55).normalized(), (p.basis.x * 0.35 + Vector3.DOWN * 0.80 - fwd * 0.30).normalized(), Vector3(-0.8, -0.35, 0.0), 0.6], 0.75)
	await _secs(0.8)
	for i in 4:
		Sfx.play_at("broom_sweep_%d" % (1 + i % 3), m.rig, -21.0)
		await _during(0.30, func(u: float) -> void:
			stroke[0] = TrooperRig.ease(u)
			_dust.scale.y = maxf(_dust.scale.y, 0.05 + 0.24 * (i + u)))
		await _during(0.20, func(u: float) -> void: stroke[0] = 1.0 - TrooperRig.ease(u))
	_look_free("litmus")
	_mine("litmus", false)
	done.emit("scrape")
	# He holds it up between you, and has eyes for nothing else.
	m.bow(0.0, 0.9)
	var held := func() -> Vector3: return mine.call(Vector3(0.10, 1.27, 0.42))
	m.hand("l", func() -> Array: return [held.call(), way.call(Vector3(-0.55, 0.45, 0.70)), way.call(Vector3(-0.70, 0.10, -0.70)), Vector3(0.7, -0.8, 0.0), 0.62], 0.9)
	m.hand("r", func() -> Array: return [mine.call(Vector3(-0.16, 1.05, 0.26)), way.call(Vector3(0.55, 0.10, 0.80)), way.call(Vector3(0.75, -0.45, -0.35)), Vector3(-0.6, -0.8, -0.2), 0.62], 0.9)
	m.turn_bone("head", Vector3(11, 9, 0), 0.8)
	await _secs(2.6)
	m.turn_bone("head", Vector3.ZERO, 0.9)
	await _secs(1.2)
	m.hand("l", func() -> Array: return [mine.call(Vector3(0.10, 1.14, 0.30)), way.call(Vector3(-0.72, 0.10, 0.60)), way.call(Vector3(-0.55, 0.05, -0.80)), Vector3(0.6, -0.8, -0.2), 0.62], 0.9)
	_told("walk", ["litmus", "litmus_near"])
	await _secs(0.4)
	_blade.visible = false                  # (in his belt again)
	m.let_go("r", 0.7)


## Your man has said who you are. Each of them takes it his own way: Creed
## stands up straight, as far as that goes with a man in his arms; Hex has his
## hand on his own helmet; Litmus puts the jar down out of sight. Acrid has
## found the engine by now.
func _general() -> void:
	var c: VetFieldsMan = crew.creed
	_told("look", ["creed", "you"])
	c.turn_bone("chest", Vector3(-6.0, 0, 0), 0.55)
	c.turn_bone("spine", Vector3(-4.0, 0, 0), 0.55)
	_later(0.35, _oh_no)
	_later(0.8, _goes_quiet)
	await _secs(1.0)
	done.emit("general")
	await _secs(3.0)
	c.turn_bone("chest", Vector3.ZERO, 1.6)
	c.turn_bone("spine", Vector3.ZERO, 1.6)


func _oh_no() -> void:
	var h: VetFieldsMan = crew.hex
	_told("look", ["hex", "you"])
	var r := h.rig
	# (the hand off the barrel: the other one has his rifle)
	h.hand("l", func() -> Array:
		var t := r.bone_moved("head")
		var b := t.basis.orthonormalized()
		return [t * Vector3(0.045, 1.835, 0.115), (-b.x * 0.75 + b.y * 0.45 - b.z * 0.25).normalized(), (-b.z * 0.65 - b.y * 0.75).normalized(), Vector3(0.85, -0.35, 0.25), 0.15], 0.75, r.global_basis.orthonormalized() * Vector3(0.05, 0, 0.12))
	h.turn_bone("head", Vector3(9, 0, 0), 0.7)
	await _secs(3.4)
	h.turn_bone("head", Vector3.ZERO, 0.6)
	h.let_go("l", 0.8, r.global_basis.orthonormalized() * Vector3(0.08, 0, 0.20))


func _goes_quiet() -> void:
	var m: VetFieldsMan = crew.litmus
	_told("look", ["litmus", "you"])
	var mine := func(p: Vector3) -> Vector3: return m.rig.global_transform.orthonormalized() * p
	var way := func(p: Vector3) -> Vector3: return (m.rig.global_basis.orthonormalized() * p).normalized()
	await _secs(1.1)
	if _jar != null:
		m.hand("l", func() -> Array: return [mine.call(Vector3(0.20, 0.94, 0.13)), way.call(Vector3(-0.30, -0.45, 0.80)), way.call(Vector3(-0.90, 0.05, -0.35)), Vector3(0.6, -0.6, -0.5), 0.62], 1.3)
	m.turn_bone("head", Vector3(15, 0, 0), 1.0)
	await _secs(3.6)
	m.turn_bone("head", Vector3.ZERO, 1.2)


## Down on a knee with him, and onto the ground (VetFieldsCarry); then Creed is
## up again, and goes to stand at his head.
func _lay() -> void:
	var c: VetFieldsMan = crew.creed
	_mine("creed", true)
	_holder = ""
	_clear_ground()
	boxes.erase(_held_box)
	var lie: Transform3D = marks.lay
	var to := carry.stand(lie)
	_goes("creed", [to.origin], to.basis.get_euler().y)
	while c.busy():
		await ticked
	await _secs(0.3)
	_look_at("creed", lie.origin + Vector3(-0.3, 0.15, 0))
	_lies_there()
	await carry.lay(lie)
	_look_at("creed", _you().origin)
	await _secs(0.5)
	_look_free("creed")
	_mine("creed", false)
	done.emit("lay")
	_told("walk", ["creed", "creed_by"])


## Where he can lie: not where you're standing, and nobody has to step over you.
func _clear_ground() -> void:
	var y := _you_stand().origin
	var best := -1.0
	for spot: Vector2 in LIES:
		var on := Vector2(clampf(y.x, spot.x - 0.95, spot.x + 0.95), clampf(y.z, spot.y - 0.95, spot.y + 0.1))
		var room := minf(on.distance_to(Vector2(y.x, y.z)), 1.0)
		if room > best + 0.05:
			best = room
			mark("lay", Vector3(spot.x, floor_y(spot), spot.y), -90.0)
	# He himself: at the other one's feet then, or if you're there, where he knelt.
	var l: Vector3 = (marks.lay as Transform3D).origin
	var by := l + Vector3(1.30, 0, -0.40)
	if Vector2(by.x - y.x, by.z - y.z).length() < 0.95:
		by = l + Vector3(0.0, 0, -1.15)
	mark("creed_by", Vector3(by.x, floor_y(Vector2(by.x, by.z)), by.z), rad_to_deg(atan2(y.x - by.x, y.z - by.z)))


## Nobody walks through him while he lies there.
func _lies_there() -> void:
	_laid = true
	solid((marks.lay as Transform3D).origin + Vector3(0.05, 0, 0), Vector3(1.8, 1.0, 0.5))
	_lost_box = boxes[-1]


var _lost_box: Variant = null
var _held_box: Variant = null


## Where your head is and which way you look: the camera, if it's a man's eyes
## near here; else the place you begin at.
func _you() -> Transform3D:
	var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
	if cam != null:
		var p := global_transform.affine_inverse() * cam.global_transform
		var up := p.origin.y - floor_y(Vector2(p.origin.x, p.origin.z))
		if up > 1.1 and up < 1.95 and Vector2(p.origin.x, p.origin.z).distance_to(Vector2(marks.start.origin.x, marks.start.origin.z)) < 6.0 and _eyes_ok(p.origin):
			return p
	var m: Transform3D = marks.start
	return Transform3D(Basis(Vector3.UP, mark_yaw("start")), m.origin + Vector3(0, HubWalk.EYE, 0))


## (a corner camera at a man's height is nobody's eyes)
func _eyes_ok(at: Vector3) -> bool:
	for c in cams.values():
		if (c.at as Vector3).distance_to(at) < 0.25:
			return false
	return true


## Acrid has a look at it first: bent down to it, his hand on the rim, his head
## going from one side of it to the other.
func _mend() -> void:
	var m: VetFieldsMan = crew.acrid
	while _still_going("acrid"):
		await ticked
	_mends = true
	_told("look", ["acrid", "intake"])
	var rim := func() -> Array:
		var hub: Transform3D = _fan.get_parent().global_transform
		var out := hub.basis.z.normalized()           # (into her)
		return [hub * Vector3(0.446, 0.309, -0.198), (Vector3.UP + hub.basis.x.normalized() * 0.35).normalized(), out, Vector3(0.7, -0.7, 0.0), 0.12]
	await _secs(0.4)
	var stage := _stage()
	var lm: LiveMan = stage.men.get("acrid") if stage != null else null
	var at_it := false
	var next := 0.0
	var i := 0
	while _mends:
		# (when he says something to somebody he stands up for it)
		var wants := lm == null or lm.looks == Vector3.INF or lm.looks.distance_to(_intake()) < 1.6
		if wants != at_it:
			at_it = wants
			next = 0.0
			if at_it:
				m.bow(19.0, 1.4)
				m.hand("l", rim, 1.1, Vector3(0, 0.05, 0))
			else:
				m.bow(0.0, 0.8)
				m.let_go("l", 0.8)
				m.turn_bone("spine", Vector3.ZERO, 0.8)
				m.turn_bone("head", Vector3.ZERO, 0.8)
		next -= await ticked
		if at_it and next <= 0.0:
			i += 1
			next = rng.randf_range(1.6, 3.4)
			m.turn_bone("head", Vector3(6.0 * sin(i * 2.4), 11.0 * cos(i * 1.7), 0), 0.9)
			m.turn_bone("spine", Vector3(3.0 * sin(i * 1.3), 7.0 * sin(i * 2.1), 5.0 * cos(i * 2.9)), 1.3)
	m.turn_bone("head", Vector3.ZERO, 0.6)
	m.turn_bone("spine", Vector3.ZERO, 0.6)
	m.let_go("l", 0.6)
	m.bow(0.0, 0.7)


var _mends := false

## Acrid mends it: his boot, twice.
func _kick() -> void:
	var m: VetFieldsMan = crew.acrid
	if _mends:
		_mends = false
		await _secs(0.8)
	_mine("acrid", true)
	var at: Transform3D = marks.intake
	if m.at().distance_to(at.origin) > 0.12 or absf(angle_difference(m.yaw, at.basis.get_euler().y)) > 0.15:
		m.back_first = m.at().distance_to(at.origin) < 0.6       # (a step back from it)
		m.go([at.origin], at.basis.get_euler().y)
		while m.busy():
			await ticked
		m.back_first = false
	_look_at("acrid", _intake())
	await _secs(0.7)
	for i in 2:
		m.play("rescue/kick_door", 0.22, 0.0, 1.08)
		if m.body != null and is_instance_valid(m.body):
			m.body.upright = false
		await _secs(0.36)
		_afloor(m, true)
		await _secs(0.38)
		Sfx.play_at("hull_hit_%d" % (1 + i), _fan, -9.0)
		Sfx.play_at("hit_metal_%d" % (2 + i), _fan, -8.0)
		_jolt = 1.0
		if i == 1:
			_fall()
		await _secs(0.42)
		_afloor(m, false)
		await _secs(0.52)
	if m.body != null and is_instance_valid(m.body):
		m.body.upright = true
	m.play(m.stand, 0.5)
	_look_at("acrid", _chunk.position)
	await _secs(1.1)
	_look_free("acrid")
	_mine("acrid", false)
	done.emit("kick")


func _afloor(m: VetFieldsMan, yes: bool) -> void:
	if m.body != null and is_instance_valid(m.body):
		m.body.afloor = yes


## The piece that was stuck in it: out over the lip, down, and it lies there.
func _fall() -> void:
	var v := Vector3(-0.75, 0.45, 1.05)          # (clear of his boots)
	var spin := Vector3(2.0, -5.0, 7.0)
	_chunk.position += Vector3(-0.12, 0.0, 0.0)
	var hits := 0
	var t := 0.0
	while t < 4.0:
		var d: float = await ticked
		t += d
		v.y -= 9.8 * d
		_chunk.position += v * d
		_chunk.basis = Basis(spin.normalized(), spin.length() * d) * _chunk.basis
		var low := _ground(_chunk.position.x, _chunk.position.z) + 0.05
		if _chunk.position.y < low:
			_chunk.position.y = low
			if v.y < -0.5:
				Sfx.play_at("hit_ground_%d" % (1 + hits), _chunk, -12.0 - hits * 6.0)
			hits += 1
			v = Vector3(v.x * 0.55, -v.y * 0.32 if v.y < -0.5 else 0.0, v.z * 0.55)
			spin *= 0.5
			if v.length() < 0.12:
				return


## It catches: a cough, another, and then it runs.
func _start() -> void:
	Sfx.play_at("shuttle_start", _fan, -4.0)
	_runs = 0.18
	await _secs(0.5)
	_runs = 0.05
	await _secs(0.35)
	_runs = 1.0
	await _secs(2.2)
	done.emit("engine")
	Sfx.loop_at("engine_deep", _fan, -16.0, 6.0, 40.0)


## Back aboard her, one after the other, and up. Acrid and Hex stand by her door
## until the other two are in.
func _leave() -> void:
	var left := {}
	# (whoever stands furthest in goes first, so that nobody has to get past anybody)
	_queue = ["litmus", "creed", "acrid", "hex"]
	for e in [["litmus", 0.0], ["creed", 0.3], ["acrid", 0.9], ["hex", 1.5]]:
		left[e[0]] = true
		_later(e[1], func() -> void:
			await _back_aboard(e[0])
			left.erase(e[0]))
	while not left.is_empty():
		await ticked
	await _secs(0.4)
	gunship.door(false)
	await _secs(VetFieldsGunship.LEAF_SECS - 0.2)
	_shut = true
	done.emit("aboard83")
	await _secs(0.4)
	gunship.go()
	if _pad_box != null:
		boxes.erase(_pad_box)
		boxes.erase(_ball_box)
		boxes.erase(_wing_box)
	await _secs(6.0)
	done.emit("leave")


## Where each goes through her side: clear of the post in front and of the leaf behind.
const DOORS := {"litmus": 0.80, "acrid": 0.05, "hex": 0.80, "creed": 0.68}
const WAITS := {"litmus": [2.5, 0.80, 180], "creed": [2.9, 0.68, 180], "acrid": [2.75, 2.05, 14], "hex": [3.7, 2.92, 27]}   # x and z in her space, and which way he looks
var _queue: Array = []                   # who still has to get in, in that order

func _back_aboard(id: String) -> void:
	var m: VetFieldsMan = crew[id]
	var at: Array = BAY[id]
	var z: float = DOORS[id]
	var door := gunship.bay(Vector3(WAITS[id][0], 0, WAITS[id][1]))
	var stage := _stage()
	_look_free(id)
	if stage != null:
		if _own.has(id):
			_mine(id, false)
		_told("look", [id, "off"])
		_told("walk" if id == "creed" else "run", [id, "%.2f,%.2f,%d" % [door.x, door.z, WAITS[id][2]]])
		while _still_going(id):
			await ticked
	_mine(id, true)
	m.pace = 1.35
	m.gait = "plain"
	while not _queue.is_empty() and _queue[0] != id:          # (one at a time)
		await ticked
	m.go([gunship.bay(Vector3(2.5, 0, z)), gunship.bay(Vector3(1.4, 0, z)), gunship.bay(Vector3(0.45, 0, z)), gunship.bay(Vector3(at[0], 0, at[1]))], gunship.yaw() + deg_to_rad(float(at[2])))
	while m.busy():
		await ticked
		if not _queue.is_empty() and _queue[0] == id and (gunship.ship.transform.affine_inverse() * m.rig.position).x < (1.6 if id == "acrid" else 0.7):
			_queue.pop_front()
	_queue.erase(id)
	var here := gunship.ship.transform.affine_inverse() * m.rig.transform
	_aboard[id] = [here, 0.0]


# ---------------------------------------------------------------- your man carries him in

var _case_gun: Node3D

## His rifle, laid down on the case beside him: his hands stay on it till it lies.
func _puts_rifle_down(m: VetFieldsMan) -> void:
	var r := m.rig
	var c: Transform3D = marks.case
	var top := c.origin + Vector3(0.09, CASE + 0.036, 0)
	var stand := c.origin + Vector3(0.72, 0, 0.0)      # (any nearer and the boot he has forward is in the case)
	m.go([stand], -PI / 2)
	while m.busy():
		await ticked
	_look_at("mate", top)
	m.play("gest/idle_rifle", 0.4)
	await _secs(0.45)
	var gun := r.gun_node()
	if gun == null:
		return
	var now := [Transform3D.IDENTITY]
	var size := gun.global_basis.get_scale()
	# (how his hands lie on it, taken while he's posed: before that they're where his clip alone has them)
	var hands := {}
	m.over = func(_delta: float) -> void:
		now[0] = gun.global_transform.orthonormalized()
		var inv: Transform3D = now[0].affine_inverse()
		for s in ["l", "r"]:
			var a: Array = m._as_clip(s)
			hands[s] = [inv * (a[0] as Vector3), inv.basis * (a[1] as Vector3), inv.basis * (a[2] as Vector3), a[3], 0.55]
	while hands.is_empty():
		await ticked
	m.over = Callable()
	var from: Transform3D = now[0]
	# On its side along the case, its barrel away to his left.
	var d := Vector3(0.06, 0, 1).normalized()
	var way := Basis(Vector3.UP, (-d).cross(Vector3.UP).normalized(), -d).orthonormalized()
	var to := Transform3D(way, top - way * Vector3(0, 0.02, -0.22))
	r.gun_rest = r.global_transform.affine_inverse() * from.scaled_local(size)
	for s: String in ["l", "r"]:
		m.hand(s, func() -> Array:
			var t: Transform3D = now[0]
			var a: Array = hands[s]
			return [t * (a[0] as Vector3), t.basis * (a[1] as Vector3), t.basis * (a[2] as Vector3), a[3], a[4]], 0.35)
	m.bow(33.0, 1.1)
	await _during(1.25, func(u: float) -> void:
		var k := TrooperRig.ease(u)
		var t := from.interpolate_with(to, k)
		t.origin += Vector3(0.10, 0.10, 0) * sin(PI * k)
		now[0] = t
		r.gun_rest = r.global_transform.affine_inverse() * t.scaled_local(size))
	Sfx.play_at("hit_metal_2", r, -22.0)
	# It lies there by itself from here on.
	_case_gun = gun.duplicate(0) as Node3D
	add_child(_case_gun)
	_case_gun.global_transform = to.scaled_local(size)
	_case_gun.visible = true
	r.gun_away = true
	r.gun_rest = null
	m.stand = "gest/idle_neutral"
	m.let_go("l", 0.8)
	await _secs(0.12)
	m.let_go("r", 0.9)
	m.bow(0.0, 1.0)
	m.play("gest/idle_neutral", 0.9)
	await _secs(0.8)


## Your own man goes to the one who stayed in the lift, down on a knee, and
## takes him up in both arms.
func _bear() -> void:
	var m: VetFieldsMan = crew.mate
	_mine("mate", true)
	if not _laid:                          # (nobody has laid him down: a test)
		(crew.creed as VetFieldsMan).let_go("l", 0.1)
		(crew.creed as VetFieldsMan).let_go("r", 0.1)
		(crew.creed as VetFieldsMan).over = Callable()
		_lies_there()
	await _puts_rifle_down(m)
	var c := VetFieldsCarry.new(m, lost, floor_y, carry)
	c.lying(marks.lay)
	carry = c
	var to := c.stand(marks.lay)
	_look_at("mate", lost.global_position + Vector3(0, 0.2, 0))
	m.gait = "plain"
	var head := (marks.lay as Transform3D).origin + Vector3(-1.45, 0, 0)       # (round his head)
	_goes("mate", [head, to.origin], to.basis.get_euler().y)
	while m.busy():
		await ticked
	await _secs(0.35)
	if _lost_box != null:
		boxes.erase(_lost_box)
	done.emit("kneels")
	await c.take()
	_look_free("mate")
	_mine("mate", false)
	_holds_him("mate")
	done.emit("bear")


## And round her nose with him, up the ramp and in.
func _bear_aboard() -> void:
	var m: VetFieldsMan = crew.mate
	_holder = ""
	_mine("mate", true)
	var deck := func(x: float, z: float) -> Vector3: return ship.transform * Vector3(x, 1.0, z)
	m.gait = "carry"
	m.pace = 0.92
	m.go([Vector3(0.1, 0, -1.2), Vector3(-0.35, 0, 2.4), Vector3(1.4, 0, 6.75), deck.call(-1.0, -15.0), deck.call(-0.02, -12.6), deck.call(-0.02, -9.4), deck.call(-0.02, -6.6)])
	while m.busy():
		# (she's as wide inside as he is long)
		var q := _to_ship * m.at()
		if carry != null:
			carry.tucks = smoothstep(-13.4, -10.4, q.z) * (1.0 - smoothstep(1.0, 1.8, absf(q.x)))
		await ticked
	done.emit("aboard")


## Stand somebody somewhere at once (the picture cuts in the same moment).
func _stand_at(m: VetFieldsMan, at: Vector3, yaw: float) -> void:
	var y := floor_y(Vector2(at.x, at.z))
	m.rig.position = Vector3(at.x, y, at.z)
	m.rig.rotation = Vector3(0, yaw, 0)
	m.yaw = yaw
	m.speed = 0.0
	m._low = 0.0
	m._low_v = 0.0
	m._knee = 0.0
	m._knee_v = 0.0
	m.doing = VetFieldsMan.STAY
	m._last = m.rig.transform
	m._spin = 0.0
	if m.body != null and is_instance_valid(m.body):
		m.body._fresh = true


