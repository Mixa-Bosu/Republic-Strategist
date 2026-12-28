extends SoiLand
## The top of the droids' tower, above the clouds, at dawn (Soi's story, the end
## of Team A): the ladder comes up out of the cloud to a gallery round the
## tower, a second one from there to the deck with the array on it. The sea of
## clouds goes to the horizon, the mountains stand in it as islands.
##
## Three heights: `RING` (the gallery) and `DECK`; `solids` has everything the
## camera keeps out of, `plan_ring` and `plan_deck` are what a man walks round.
## North is -z. All of it over the gallery hangs from `top`, the array from
## `array`: SoiBlast takes them apart.

const MID := Vector3(0, 0, -4.0)            ## the middle of the tower
const FOOT := Vector3(0, -15.2, 0)          ## the first ladder's rung 0 (its plane), and the rung level with the gallery
const TOP_1 := 56
const RING := 6.08
const UP_2 := Vector3(2.44, RING, -4.0)     ## the second ladder, on the tower's east face
const TOP_2 := 30
const DECK := RING + TOP_2 * 0.38
const DECK_X := Vector2(-9.0, 7.4)
const DECK_Z := Vector2(-11.0, 3.4)
const HATCH := Rect2(2.3, -4.8, 1.5, 1.6)
const GAP := Vector2(4.0, 5.7)              ## where the south rail is open (x): the gantry
const OUT := 9.05                           ## how far south that goes (z): a gunship's wings clear the deck from there
const DISH := Vector3(-3.6, DECK, -4.4)
const SEA := -1.6                           ## the tops of the clouds near the tower

const SEA_SHADER := "
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;
// Dawn over a sea of clouds: slow billows, lit from low on one side, violet in
// their troughs, gone in the haze at the horizon.
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform vec3 lit : source_color;
uniform vec3 shade : source_color;
uniform vec3 deep : source_color;
uniform vec3 haze : source_color;
uniform vec3 glow : source_color;
uniform vec3 sun_to = vec3(0.6, 0.1, -0.7);
uniform float slide = 0.0;
// (something has gone off in them: how long ago, and how bright it still is)
uniform float blast = -1.0;
uniform float burns = 0.0;
varying vec3 at;

float rolls(float r) {
	if (blast < 0.0) return 0.0;
	float front = 6.0 + 46.0 * (1.0 - exp(-blast * 0.55));
	float k = (r - front) / (4.0 + blast * 2.6);
	return (5.2 * exp(-k * k) - 4.4 * smoothstep(front, front * 0.25, r)) * exp(-blast * 0.22);
}

float high(vec2 p, float r) {
	vec2 q = p + vec2(slide, slide * 0.3);
	float a = textureLod(noise, q * 0.00031 + 0.21, 0.0).r;
	float b = textureLod(noise, q * 0.00135 + 0.37, 0.0).r;
	float c = textureLod(noise, q * 0.0062 + 0.11, 0.0).r;
	float d = textureLod(noise, q * 0.021 + 0.63, 0.0).r;
	float far = smoothstep(16.0, 380.0, r);
	return (a - 0.62) * mix(3.0, 66.0, far) + (b - 0.62) * mix(7.0, 46.0, far) * mix(1.0, a * 1.5, far) + (c - 0.6) * mix(4.4, 15.0, far) * (0.4 + b) + (d - 0.6) * 1.6 + rolls(length(p));
}

void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	w.y += high(w.xz, length(w.xz));
	at = w;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(w, 1.0)).xyz;
}

void fragment() {
	float r = length(at.xz);
	float e = mix(0.6, 9.0, smoothstep(10.0, 900.0, r));
	float h = high(at.xz, r);
	vec3 n = normalize(vec3(h - high(at.xz + vec2(e, 0.0), r), e * 1.15, h - high(at.xz + vec2(0.0, e), r)));
	float fine = texture(noise, at.xz * 0.043 + slide * 0.004).r;
	vec3 s = normalize(sun_to);
	float d = dot(n, normalize(vec3(s.x, 0.42, s.z)));
	// (down in the creases it is dark, on top the first light)
	float up = smoothstep(-26.0, 30.0, (at.y + 2.0) * mix(6.0, 1.0, smoothstep(16.0, 380.0, r)));
	float k = smoothstep(0.12, 0.95, d * 0.86 + up * 0.22 + (fine - 0.6) * 0.32);
	vec3 c = mix(deep, shade, smoothstep(-0.25, 0.5, d + up * 0.5 - 0.2));
	c = mix(c, lit, k);
	vec3 v = normalize(at - CAMERA_POSITION_WORLD);
	float to_sun = max(dot(normalize(vec3(v.x, 0.0, v.z)), normalize(vec3(s.x, 0.0, s.z))), 0.0);
	// (thin edges let it through)
	c += glow * pow(to_sun, 6.0) * (0.2 + 0.8 * k) * 0.5;
	// (fire under it: through the thin places first)
	float near = exp(-r / 21.0);
	c += vec3(1.0, 0.42, 0.13) * burns * near * (0.55 + 1.5 * smoothstep(0.75, 0.3, k)) * (0.6 + 0.8 * fine);
	float f = 1.0 - exp(-pow(r / 1900.0, 1.6));
	c = mix(c, haze + glow * pow(to_sun, 10.0) * 0.5, f);
	ALBEDO = c;
}
"

var solids_ring := VetDashSolids.new()
var solids_deck := VetDashSolids.new()
var plan_ring: Array = []
var plan_deck: Array = []
var array: Node3D                          ## all that stands on the deck
var low: Node3D                            ## the gallery and all that is under it
var top: Node3D                            ## the deck and the shaft under it, down to the gallery: it goes too (SoiBlast)
var head: Node3D                           ## the big dish on its arms
var points: Array = []                     ## where charges go: [{at, out, done}]
var beacons: Array = []
var masts: Array = []
var burns := 0.0                           ## how bright that still is in them (SoiBlast)
var blast := -1.0                          ## seconds since something big went off in the clouds round the tower
var under := 1.0                           ## how deep in the cloud the camera is, 0 to 1
var gust := 0.0                            ## the wind on whoever is up there, 0 to 1
var _sea_mat: ShaderMaterial
var _sea: MeshInstance3D
var _sky: ShaderMaterial
var _puffs: Array = []
var _spin: Node3D
var _gust_in := 5.0


func build(_args: Array) -> void:
	sky(WORLD, "day", {"sun": "ffb27a", "sun_e": 2.1, "pitch": -9.0, "yaw": 142.0, "ambient": 0.9, "fill": "8f9cc8", "fill_n": 1.0, "exposure": 1.0, "glow": 0.5}, 46.0)
	_dawn()
	rim = 0.4
	rim_col = Color("ffc79a")
	sound = "wind_snow"
	sound_db = -7.0
	wind = Vector3(-3.2, 0.0, 1.4)
	top = Node3D.new()
	add_child(top)
	var n := get_child_count()
	_shaft()
	_ring()
	# (what is under the deck hangs together too: all of it goes down in the end)
	low = Node3D.new()
	for c in get_children().slice(n):
		remove_child(c)
		low.add_child(c)
	add_child(low)
	_deck()
	_array()
	_far()
	_marks()
	snowing("snow", 0.35)
	_thrift()
	solids_ring.plan(plan_ring)
	solids_deck.plan(plan_deck)
	boxes.assign(plan_ring)
	for s in [solids_ring, solids_deck]:
		solids.list.append_array(s.list)


# ================================================================ sky and sea

func _dawn() -> void:
	_sky = CineKit.shader_mat(CineLaat.SKY_SHADER, {"top": Color("17274f"), "mid": Color("7f86b4"), "low": Color("ffb98a"), "haze": Color("aeb4c8"),
		"sun_col": Color(1.0, 0.66, 0.36), "disc": 1.0, "moon": 0.0, "stars": 0.16, "sun_to": sun.transform.basis.z})
	env.sky.sky_material = _sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.fog_mode = Environment.FOG_MODE_EXPONENTIAL
	env.fog_sky_affect = 0.0
	env.glow_hdr_threshold = 1.1
	_sea_mat = CineKit.shader_mat(SEA_SHADER, {"noise": _domes(), "lit": Color("ffdcc6"), "shade": Color("a7a2c6"), "deep": Color("6c74a4"), "haze": Color("dcab9a"),
		"glow": Color(1.0, 0.52, 0.22), "sun_to": sun.transform.basis.z})
	var vs := PackedVector3Array()
	var idx := PackedInt32Array()
	var seg := 120
	var rs := [0.0]
	var step := 1.6
	while rs[-1] < 5200.0:
		rs.append(float(rs[-1]) + step)
		step *= 1.055
	for r in rs:
		for j in seg:
			var a := TAU * j / seg
			vs.append(Vector3(cos(a) * r, 0, sin(a) * r))
	for i in rs.size() - 1:
		for j in seg:
			var p := i * seg + j
			var q := i * seg + (j + 1) % seg
			idx.append_array([p, q, p + seg, q, q + seg, p + seg])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = vs
	arr[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	_sea = MeshInstance3D.new()
	_sea.mesh = m
	_sea.material_override = _sea_mat
	_sea.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_sea.position = Vector3(MID.x, SEA, MID.z)
	_sea.custom_aabb = AABB(Vector3(-5300, -120, -5300), Vector3(10600, 240, 10600))
	add_child(_sea)
	# (and wisps round the tower, that one climbs through)
	var r := RandomNumberGenerator.new()
	r.seed = 9
	for i in 22:
		var a := r.randf() * TAU
		var d := r.randf_range(5.0, 26.0)
		var w := r.randf_range(7.0, 17.0)
		var at := Vector3(MID.x + cos(a) * d, SEA + r.randf_range(-2.4, 1.5) - w * 0.10, MID.z + sin(a) * d)
		var q := MeshInstance3D.new()
		q.mesh = CineKit.quad()
		q.scale = Vector3(w, w * 0.42, 1.0)
		q.position = at
		var mat := CineKit.shader_mat(CineLaat.PUFF_SHADER, {"noise": CineLaat.noise(), "seed": Vector2(r.randf(), r.randf()), "alpha": r.randf_range(0.3, 0.62), "near": 7.0,
			"lit": Color("ffd2b0"), "shade": Color("8f92b8")})
		q.material_override = mat
		q.extra_cull_margin = w
		q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(q)
		_puffs.append([q, at, r.randf_range(0.3, 0.8), a])


static var _dome_tex: ImageTexture

## Heaps with creases between them, as clouds are from above (made once).
static func _domes() -> ImageTexture:
	if _dome_tex == null:
		var n := FastNoiseLite.new()
		n.noise_type = FastNoiseLite.TYPE_CELLULAR
		n.cellular_return_type = FastNoiseLite.RETURN_DISTANCE
		n.cellular_distance_function = FastNoiseLite.DISTANCE_EUCLIDEAN_SQUARED
		n.cellular_jitter = 1.0
		n.frequency = 0.035
		n.fractal_type = FastNoiseLite.FRACTAL_FBM
		n.fractal_octaves = 4
		n.fractal_gain = 0.45
		n.seed = 12
		var img := n.get_seamless_image(256, 256, true)
		img.generate_mipmaps()
		_dome_tex = ImageTexture.create_from_image(img)
	return _dome_tex


## Peaks standing in it, a long way off.
func _far() -> void:
	var rock := CineKit.shader_mat("
shader_type spatial;
render_mode unshaded, fog_disabled;
uniform vec3 sun_to;
uniform vec3 haze : source_color;
varying vec3 n;
varying vec3 at;
void vertex() { n = normalize(mat3(MODEL_MATRIX) * NORMAL); at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float d = dot(normalize(n), normalize(sun_to + vec3(0.0, 0.25, 0.0)));
	float white = smoothstep(0.30, 0.62, n.y + 0.12 * sin(at.y * 0.11 + at.x * 0.03));
	vec3 c = mix(mix(vec3(0.16, 0.17, 0.26), vec3(0.42, 0.43, 0.62), white), mix(vec3(0.62, 0.40, 0.33), vec3(1.0, 0.76, 0.58), white), smoothstep(-0.05, 0.6, d));
	float far = 1.0 - exp(-length(at.xz) / 3000.0);
	ALBEDO = mix(c, haze, clamp(far + smoothstep(34.0, -8.0, at.y) * 0.5, 0.0, 0.96));
}", {"sun_to": sun.transform.basis.z, "haze": Color("d5a69c")})
	_ridge = FastNoiseLite.new()
	_ridge.seed = 5
	_ridge.frequency = 1.0
	_ridge.fractal_type = FastNoiseLite.FRACTAL_RIDGED
	_ridge.fractal_octaves = 5
	_ridge.fractal_gain = 0.55
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# (which way, how far off, how high, how wide along the ridge and across, how it lies)
	for e in [[18.0, 1500.0, 190.0, 900.0, 420.0, 20.0], [66.0, 1150.0, 150.0, 520.0, 330.0, -35.0], [118.0, 1700.0, 260.0, 1100.0, 480.0, 60.0], [176.0, 1350.0, 170.0, 700.0, 380.0, 10.0],
			[238.0, 1050.0, 190.0, 560.0, 360.0, 75.0], [292.0, 1900.0, 330.0, 1300.0, 560.0, -20.0], [334.0, 1200.0, 210.0, 640.0, 360.0, 35.0]]:
		var a := deg_to_rad(float(e[0]))
		_massif(st, Vector3(sin(a) * float(e[1]), SEA - 34.0, -cos(a) * float(e[1])), e[2], Vector2(e[3], e[4]), deg_to_rad(float(e[5])))
	st.generate_normals()
	_hills = MeshInstance3D.new()
	_hills.mesh = st.commit()
	_hills.material_override = rock
	_hills.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_hills)


var _ridge: FastNoiseLite
var _hills: MeshInstance3D

func _massif(st: SurfaceTool, at: Vector3, high: float, wide: Vector2, yaw: float) -> void:
	var nx := 46
	var nz := 24
	var b := Basis(Vector3.UP, yaw)
	var own := at.x * 0.013
	var f := func(i: int, j: int) -> Vector3:
		var u := Vector2(float(i) / nx * 2.0 - 1.0, float(j) / nz * 2.0 - 1.0)
		var p := Vector3(u.x * wide.x * 0.5, 0, u.y * wide.y * 0.5)
		var r := _ridge.get_noise_2d(p.x / 330.0 + own, p.z / 260.0) * 0.5 + 0.5
		var c := _ridge.get_noise_2d(p.x / 95.0 + own * 2.0, p.z / 95.0 + 7.0) * 0.5 + 0.5
		var fall := clampf(1.0 - Vector2(u.x, u.y * 1.05).length(), 0.0, 1.0)
		p.y = high * fall * (0.55 + 1.0 * r) * (0.8 + 0.42 * c) + high * 0.06 * fall
		return at + b * p
	st.set_smooth_group(-1)
	for i in nx:
		for j in nz:
			var a: Vector3 = f.call(i, j)
			var c: Vector3 = f.call(i + 1, j)
			var d: Vector3 = f.call(i, j + 1)
			var e: Vector3 = f.call(i + 1, j + 1)
			if maxf(maxf(a.y, c.y), maxf(d.y, e.y)) < SEA - 30.0:
				continue
			for v in [a, c, d, c, e, d]:
				st.add_vertex(v)


# ================================================================ the tower

func _iron() -> Material:
	return worn(Color("59606b"), 2.2, 0.9, 0.62, 0.35, 0.0)


## Four legs, rings and crosses between them, a pipe up the middle.
func _shaft() -> void:
	var trim := steel("trim")
	var wall := steel("wall")
	var dark := Models.mat(Color("1d2024"), 0.4, 0.6)
	for part in [[-26.0, RING - 0.3, 3.7, 0.62, self], [RING - 0.3, DECK - 0.6, 2.0, 0.46, top]]:
		var y0: float = part[0]
		var y1: float = part[1]
		var h: float = part[2]
		var w: float = part[3]
		var k := CompoundKit.Kit.new()
		k.level(-30.0, DECK)
		for sx in [-1.0, 1.0]:
			for sz in [-1.0, 1.0]:
				k.box(trim, Vector3(MID.x + sx * (h - w * 0.5), (y0 + y1) * 0.5, MID.z + sz * (h - w * 0.5)), Vector3(w, y1 - y0, w), 0.4)
		var bay := 3.8 if h > 3.0 else 2.85
		var n := roundi((y1 - y0) / bay)
		for i in n + 1:
			var y := lerpf(y0, y1, float(i) / n)
			for f in 4:
				var b := Basis(Vector3.UP, f * PI * 0.5)
				k.box(trim, MID * Vector3(1, 0, 1) + Vector3(0, y, 0) + b * Vector3(0, 0, h - w * 0.5), Vector3(h * 2.0 - w, 0.24, 0.2), 0.5, b)
				if i < n:
					var y2 := lerpf(y0, y1, float(i + 1) / n)
					var a0 := Vector3(-(h - w), y, h - w * 0.5)
					var a1 := Vector3(h - w, y2, h - w * 0.5)
					var c := MID * Vector3(1, 0, 1)
					k.pipe(trim, c + b * a0, c + b * a1, 0.07)
					k.pipe(trim, c + b * Vector3(-a0.x, y, a0.z), c + b * Vector3(-a1.x, y2, a1.z), 0.07)
		var low := y0
		var high := y1 + (0.1 if part[4] == top else 0.0)
		k.post(Vector3(MID.x, low, MID.z), [[1.15, 1.15, 0.0, wall, 0.1, 0.0], [1.15, 1.15, high - low, wall, 0.1, 0.0]], 0.4)
		for i in 9:
			var y := -20.0 + i * 4.3
			if y >= y0 and y < y1:
				k.post(Vector3(MID.x, y, MID.z), [[1.28, 1.28, 0.0, trim, 0.6, 0.0], [1.28, 1.28, 0.34, trim, 0.6, 0.0]], 0.44)
		for x in [-0.5, 0.0, 0.5]:
			k.pipe(dark, Vector3(MID.x + x, low, MID.z + 1.3), Vector3(MID.x + x, high, MID.z + 1.3), 0.11)
		k.commit(part[4])
	SoiKit.ladder(self, FOOT, TOP_1 * SoiKit.RUNG, false, null, 0.34, TOP_1 * SoiKit.RUNG)
	SoiKit.ladder_side(top, UP_2, TOP_2 * SoiKit.RUNG, PI * 0.5, 0.42, TOP_2 * SoiKit.RUNG)
	# (the camera keeps out of them)
	solids_ring.add(Vector3(MID.x, -6.0, MID.z), Vector3(7.4, 23.6, 7.4), 0.0, "tower", false)
	solids_ring.add(Vector3(MID.x, (RING + DECK) * 0.5, MID.z), Vector3(4.0, DECK - RING, 4.0), 0.0, "tower")


## A rail from a to b, a post every two metres, and what it stands for in a plan.
func _rail(k: CompoundKit.Kit, a: Vector2, b: Vector2, y: float, into: VetDashSolids) -> void:
	var trim := steel("trim")
	var long := a.distance_to(b)
	var way := (b - a) / long
	var n := maxi(1, roundi(long / 2.0))
	for i in n + 1:
		var p := a + way * long * i / n
		k.box(trim, Vector3(p.x, y + 0.55, p.y), Vector3(0.07, 1.1, 0.07), 0.6)
	for h in [0.12, 0.62, 1.1]:
		var m := (a + b) * 0.5
		k.box(trim, Vector3(m.x, y + h, m.y), Vector3(absf(way.x) * long + 0.06, 0.16 if h < 0.2 else 0.06, absf(way.y) * long + 0.06), 0.8)
	into.add(Vector3((a.x + b.x) * 0.5, y + 0.55, (a.y + b.y) * 0.5), Vector3(absf(way.x) * long + 0.1, 1.1, absf(way.y) * long + 0.1), 0.0, "rail", true, false)


func _grate() -> Material:
	return worn(Color("474d57"), 0.9, 0.8, 0.7, 0.4, 0.0)


func _ring() -> void:
	var k := CompoundKit.Kit.new()
	var trim := steel("trim")
	k.level(RING - 1.0, RING + 1.2)
	var h := 4.0
	# (its plates: south up to the ladder's plane)
	for e in [[Vector3(0, 0, 3.0), Vector3(8.0, 0.16, 2.0)], [Vector3(0, 0, -3.0), Vector3(8.0, 0.16, 2.0)], [Vector3(3.0, 0, 0), Vector3(2.0, 0.16, 4.0)], [Vector3(-3.0, 0, 0), Vector3(2.0, 0.16, 4.0)]]:
		k.box(trim, MID * Vector3(1, 0, 1) + e[0] + Vector3(0, RING - 0.08, 0), e[1], 0.15)
	for s in [-1.0, 1.0]:
		for z in [-7.4, -4.0, -0.6]:
			k.box(trim, Vector3(s * 3.5, RING - 0.34, z), Vector3(1.0, 0.4, 0.2), 0.3)
	var x0 := MID.x - h + 0.05
	var x1 := MID.x + h - 0.05
	var z0 := MID.z - h + 0.05
	var z1 := MID.z + h - 0.05
	_rail(k, Vector2(x0, z1), Vector2(-0.5, z1), RING, solids_ring)
	_rail(k, Vector2(0.5, z1), Vector2(x1, z1), RING, solids_ring)
	_rail(k, Vector2(x0, z0), Vector2(x1, z0), RING, solids_ring)
	_rail(k, Vector2(x0, z0), Vector2(x0, z1), RING, solids_ring)
	_rail(k, Vector2(x1, z0), Vector2(x1, z1), RING, solids_ring)
	k.commit(self)
	# (nobody walks back out through the gap)
	solids_ring.add(Vector3(0, RING + 0.5, 0.16), Vector3(0.9, 1.0, 0.2), 0.0, "gap", true, false)
	_patches(RING + 0.012, [[Vector2(-3.0, -1.0), 0.9], [Vector2(2.9, -7.2), 0.8], [Vector2(-3.1, -6.6), 0.8], [Vector2(1.8, -0.8), 0.6], [Vector2(-0.6, -7.2), 0.6]])
	var b := thing("half_ammo_crates", -3.3, -7.25, 0.0, 0.62, 0.0, Color("c2ccd8"))
	if b != null:
		b.position.y = RING
		solids_ring.add(Vector3(-3.3, RING + 0.4, -7.3), Vector3(1.0, 0.8, 0.8), 0.0, "crate")


func _deck() -> void:
	var k := CompoundKit.Kit.new()
	var trim := steel("trim")
	var wall := steel("wall")
	k.level(DECK - 1.4, DECK + 1.2)
	var x0 := DECK_X.x
	var x1 := DECK_X.y
	var z0 := DECK_Z.x
	var z1 := DECK_Z.y
	var h0 := HATCH.position
	var h1 := HATCH.end
	# (round the hatch)
	for e in [[x0, h0.x, z0, z1], [h1.x, x1, z0, z1], [h0.x, h1.x, z0, h0.y], [h0.x, h1.x, h1.y, z1]]:
		k.box(trim, Vector3((e[0] + e[1]) * 0.5, DECK - 0.12, (e[2] + e[3]) * 0.5), Vector3(e[1] - e[0], 0.24, e[3] - e[2]), 0.1)
	# its beams, and what holds it out from the tower
	for z in [z0 + 0.3, -7.6, -5.6, -2.4, -0.4, z1 - 0.3]:
		k.box(trim, Vector3((x0 + x1) * 0.5, DECK - 0.46, z), Vector3(x1 - x0, 0.46, 0.26), 0.3)
	for x in [x0 + 0.2, -5.6, x1 - 0.2]:
		k.box(trim, Vector3(x, DECK - 0.42, (z0 + z1) * 0.5), Vector3(0.24, 0.38, z1 - z0), 0.3)
	for sx in [-1.0, 1.0]:
		for z in [-5.6, -2.4]:
			k.pipe(trim, Vector3(sx * 1.9, DECK - 5.2, z), Vector3(-6.6 if sx < 0.0 else 6.4, DECK - 0.6, z), 0.13)
	for x in [-1.6, 1.6]:
		k.pipe(trim, Vector3(x, DECK - 5.2, -2.1), Vector3(x, DECK - 0.6, 2.6), 0.13)
		k.pipe(trim, Vector3(x, DECK - 5.2, -5.9), Vector3(x, DECK - 0.6, -10.2), 0.13)
	_rail(k, Vector2(x0 + 0.05, z0 + 0.05), Vector2(x1 - 0.05, z0 + 0.05), DECK, solids_deck)
	_rail(k, Vector2(x0 + 0.05, z0 + 0.05), Vector2(x0 + 0.05, z1 - 0.05), DECK, solids_deck)
	_rail(k, Vector2(x1 - 0.05, z0 + 0.05), Vector2(x1 - 0.05, z1 - 0.05), DECK, solids_deck)
	_rail(k, Vector2(x0 + 0.05, z1 - 0.05), Vector2(GAP.x, z1 - 0.05), DECK, solids_deck)
	_rail(k, Vector2(GAP.y, z1 - 0.05), Vector2(x1 - 0.05, z1 - 0.05), DECK, solids_deck)
	# round the hatch, open where the ladder comes up
	_rail(k, Vector2(h1.x + 0.05, h0.y), Vector2(h1.x + 0.05, h1.y), DECK, solids_deck)
	_rail(k, Vector2(h0.x + 0.2, h0.y - 0.05), Vector2(h1.x, h0.y - 0.05), DECK, solids_deck)
	_rail(k, Vector2(h0.x + 0.2, h1.y + 0.05), Vector2(h1.x, h1.y + 0.05), DECK, solids_deck)
	solids_deck.add(Vector3(h0.x + 0.6, DECK + 0.4, h0.y + 0.8), Vector3(0.9, 0.8, 1.6), 0.0, "hatch", true, false)
	k.commit(top)
	_gantry()
	# the deck itself, for the camera (from both sides)
	solids_deck.add(Vector3((x0 + h0.x) * 0.5, DECK - 0.3, (z0 + z1) * 0.5), Vector3(h0.x - x0, 0.6, z1 - z0), 0.0, "deck", false)
	solids_deck.add(Vector3((h1.x + x1) * 0.5, DECK - 0.3, (z0 + z1) * 0.5), Vector3(x1 - h1.x, 0.6, z1 - z0), 0.0, "deck", false)
	solids_deck.add(Vector3((h0.x + h1.x) * 0.5, DECK - 0.3, (z0 + h0.y) * 0.5), Vector3(h1.x - h0.x, 0.6, h0.y - z0), 0.0, "deck", false)
	solids_deck.add(Vector3((h0.x + h1.x) * 0.5, DECK - 0.3, (h1.y + z1) * 0.5), Vector3(h1.x - h0.x, 0.6, z1 - h1.y), 0.0, "deck", false)
	_patches(DECK + 0.012, [[Vector2(5.2, -8.6), 1.5], [Vector2(-7.0, 1.6), 1.3], [Vector2(0.6, 1.9), 1.1], [Vector2(5.6, 0.6), 0.9], [Vector2(-7.6, -9.6), 1.4], [Vector2(0.8, -9.8), 1.2], [Vector2(0.6, -2.6), 0.7]], top)


## A gantry out over the clouds, where their own transports put things down:
## long enough for a gunship's bay to lie at its end with her wings clear of
## the deck (Casper's pictures, Dec 28: her nose and a ball turret stood in the
## rail). No rail at the end, nor where her wing goes over it.
func _gantry() -> void:
	var k := CompoundKit.Kit.new()
	var trim := steel("trim")
	k.level(DECK - 1.8, DECK + 1.2)
	var x := (GAP.x + GAP.y) * 0.5
	var w := GAP.y - GAP.x
	var z0 := DECK_Z.y
	var long := OUT - z0
	k.box(trim, Vector3(x, DECK - 0.09, z0 + long * 0.5), Vector3(w, 0.18, long), 0.12)
	for s in [-1.0, 1.0]:
		k.box(trim, Vector3(x + s * (w * 0.5 - 0.08), DECK - 0.3, z0 + long * 0.5), Vector3(0.16, 0.34, long), 0.35)
		k.pipe(trim, Vector3(x + s * (w * 0.5 - 0.1), DECK - 3.6, z0 - 1.2), Vector3(x + s * (w * 0.5 - 0.1), DECK - 0.42, OUT - 1.5), 0.10)
	for i in 5:
		k.box(trim, Vector3(x, DECK - 0.36, z0 + 0.7 + i * (long - 1.2) / 4.0), Vector3(w, 0.2, 0.14), 0.4)
	_rail(k, Vector2(GAP.x, z0 - 0.05), Vector2(GAP.x, z0 + 3.4), DECK, solids_deck)
	_rail(k, Vector2(GAP.y, z0 - 0.05), Vector2(GAP.y, z0 + 1.9), DECK, solids_deck)
	k.commit(top)
	for i in 4:
		box(Vector3(0.30, 0.012, 0.16), Vector3(GAP.x + 0.26 + i * 0.4, DECK + 0.008, OUT - 0.16), hazard(), top)
	for s in [-1.0, 1.0]:
		var l := box(Vector3(0.09, 0.07, 0.16), Vector3(x + s * (w * 0.5 - 0.06), DECK + 0.035, OUT - 0.3), Models.glow(Color("ffab58"), 2.4), top)
		l.name = "Lamp"
	# (nobody walks off it)
	solids_deck.add(Vector3(x, DECK + 0.5, OUT + 0.08), Vector3(w + 0.4, 1.0, 0.16), 0.0, "edge", true, false)
	for s in [-1.0, 1.0]:
		var from := z0 + (3.4 if s < 0.0 else 1.9)
		solids_deck.add(Vector3(x + s * (w * 0.5 + 0.02), DECK + 0.5, (from + OUT) * 0.5), Vector3(0.1, 1.0, OUT - from), 0.0, "edge", true, false)


## Snow the wind has left lying.
func _patches(y: float, list: Array, on: Node3D = null) -> void:
	var m := worn(Color("e4ebf6"), 1.3, 0.12, 0.9, 0.0, 0.0)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for e in list:
		var c: Vector2 = e[0]
		var r: float = e[1]
		var pts := []
		for j in 18:
			var a := TAU * j / 18.0
			var q := r * (0.72 + 0.34 * noise.get_noise_2d(c.x * 30.0 + cos(a) * 26.0, c.y * 30.0 + sin(a) * 26.0) + 0.16 * sin(a * 3.0 + c.x))
			pts.append(Vector2(c.x + cos(a) * q, c.y + sin(a) * q * 0.8))
		for j in 18:
			var a: Vector2 = pts[j]
			var b: Vector2 = pts[(j + 1) % 18]
			for v in [Vector3(c.x, y + 0.03, c.y), Vector3(a.x, y, a.y), Vector3(b.x, y, b.y)]:
				st.set_normal(Vector3.UP)
				st.add_vertex(v)
	var n := MeshInstance3D.new()
	n.mesh = st.commit()
	n.material_override = m
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	(on if on != null else self).add_child(n)


# ================================================================ the array

func _array() -> void:
	array = Node3D.new()
	top.add_child(array)
	var paint := worn(Color("8c8f94"), 2.4, 0.8, 0.5, 0.25, 0.0)
	var iron := _iron()
	var dark := worn(Color("2a2e34"), 1.4, 0.7, 0.6, 0.3, 0.0)
	var red := Models.glow(Color("ff3a24"), 2.4)
	var amber := Models.glow(Color("ffab58"), 1.6)
	# its foot: a block with lit slots, a turntable, two arms
	var foot := CompoundKit.Kit.new()
	foot.level(DECK, DECK + 2.2)
	foot.post(DISH, [[2.1, 1.9, 0.0, steel("trim"), 0.6, 0.0], [2.1, 1.9, 0.3, steel("wall"), 0.2, 0.0], [1.8, 1.6, 1.5, steel("trim"), 0.6, 0.0], [1.9, 1.7, 1.6, steel("trim"), 0.8, 0.0], [1.9, 1.7, 1.8, steel("trim"), 0.0, 0.0]], 0.4)
	foot.commit(array)
	for s in [-1.0, 1.0]:
		box(Vector3(0.5, 0.07, 0.03), DISH + Vector3(s * 0.8, 1.02, 1.74), amber, array)
	lathe([[1.5, 0.0], [1.5, 0.35], [1.2, 0.5], [0.9, 0.5], [0.9, 1.5], [0.0, 1.5]], iron, DISH + Vector3(0, 1.8, 0), 0.0, 360.0, 28, array)
	_spin = Node3D.new()
	_spin.position = DISH + Vector3(0, 3.0, 0)
	_spin.rotation_degrees = Vector3(0, 208.0, 0)
	array.add_child(_spin)
	for s in [-1.0, 1.0]:
		box(Vector3(0.34, 2.5, 0.7), Vector3(s * 1.15, 1.1, 0), iron, _spin)
	head = Node3D.new()
	head.position = Vector3(0, 2.0, 0)
	head.rotation_degrees.x = 52.0        # (looks up and out)
	_spin.add_child(head)
	bowl_paint = paint
	var bowl := lathe(bowl_line(), paint, Vector3.ZERO, 0.0, 360.0, 40, head)
	bowl.name = "Bowl"
	for i in 12:
		var a := TAU * i / 12.0
		var o := Vector3(sin(a), 0, cos(a))
		rod(o * 0.5 + Vector3(0, 0.05, 0), o * 4.4 + Vector3(0, 0.36 + 4.4 * 4.4 * 0.058 - 0.08, 0), 0.055, iron, head)
	lathe([[0.0, -0.3], [0.8, -0.3], [0.9, 0.0], [0.7, 0.5], [0.0, 0.5]], iron, Vector3.ZERO, 0.0, 360.0, 20, head)
	for i in 3:
		var a := TAU * i / 3.0 + 0.3
		rod(Vector3(sin(a) * 3.3, 0.5 + 3.3 * 3.3 * 0.058, cos(a) * 3.3), Vector3(sin(a) * 0.2, 3.9, cos(a) * 0.2), 0.05, iron, head)
	lathe([[0.0, 3.5], [0.26, 3.6], [0.34, 3.95], [0.2, 4.3], [0.0, 4.4]], dark, Vector3.ZERO, 0.0, 360.0, 16, head)
	box(Vector3.ONE * 0.14, Vector3(0, 4.46, 0), red, head)
	# masts at the corners
	for e in [[Vector3(-7.9, DECK, -9.9), 11.5], [Vector3(6.3, DECK, -9.8), 13.5], [Vector3(-7.9, DECK, 2.3), 9.0]]:
		_mast(e[0], e[1], iron, dark, red)
	# the second dish, on a post by the north-east
	var post := Vector3(2.0, DECK, -8.8)
	lathe([[0.55, 0.0], [0.55, 0.2], [0.26, 0.36], [0.22, 2.7], [0.0, 2.7]], iron, post, 0.0, 360.0, 16, array)
	var two := Node3D.new()
	two.position = post + Vector3(0, 2.8, 0)
	two.rotation_degrees = Vector3(0, 160.0, 0)
	array.add_child(two)
	var tilt := Node3D.new()
	tilt.rotation_degrees.x = 64.0
	two.add_child(tilt)
	var l2 := []
	for i in 7:
		var r := 1.7 * i / 6.0
		l2.append([r, 0.2 + r * r * 0.16])
	for i in 7:
		var r := 1.7 * (6 - i) / 6.0
		l2.append([r, 0.13 + r * r * 0.16])
	lathe(l2, paint, Vector3.ZERO, 0.0, 360.0, 30, tilt)
	rod(Vector3.ZERO, Vector3(0, 1.5, 0), 0.035, iron, tilt)
	box(Vector3.ONE * 0.16, Vector3(0, 1.5, 0), dark, tilt)
	# power: two cabinets with a lit face, and the cables between it all
	var cab := Vector3(5.0, DECK, -6.6)
	for i in 2:
		var at := cab + Vector3(0, 0, -1.3 * i)
		box(Vector3(0.9, 1.9, 1.1), at + Vector3(0, 0.98, 0), dark, array)
		box(Vector3(1.0, 0.1, 1.2), at + Vector3(0, 1.96, 0), iron, array)
		box(Vector3(1.0, 0.12, 1.2), at + Vector3(0, 0.06, 0), iron, array)
		for q in 3:
			box(Vector3(0.02, 0.05, 0.7), at + Vector3(-0.462, 1.62 - q * 0.17, 0), amber if q != 1 else red, array)
	var y := DECK + 0.05
	cable([Vector3(4.6, y + 0.3, -7.0), Vector3(3.9, y, -7.3), Vector3(2.6, y, -7.1), Vector3(0.4, y, -6.6), Vector3(-1.4, y, -5.6), DISH + Vector3(1.9, 0.3, -0.7)], 0.055, null, array)
	cable([Vector3(4.6, y + 0.2, -6.4), Vector3(3.7, y, -6.2), Vector3(1.9, y, -6.0), Vector3(-0.6, y, -5.2), DISH + Vector3(1.95, 0.4, -0.2)], 0.045, null, array)
	cable([DISH + Vector3(-1.2, 0.3, 1.75), Vector3(-5.2, y, -1.6), Vector3(-6.6, y, 0.6), Vector3(-7.7, y, 2.1)], 0.05, null, array)
	cable([Vector3(4.6, y + 0.3, -8.2), Vector3(3.6, y, -8.7), Vector3(2.5, y + 0.1, -8.8)], 0.045, null, array)
	for e in [[DISH + Vector3(0, 0.9, 0), Vector3(4.2, 1.8, 3.8), "dish"], [DISH + Vector3(0, 3.0, 0), Vector3(2.6, 3.0, 2.0), "dish"], [cab + Vector3(0, 1.0, -0.65), Vector3(1.0, 2.0, 2.5), "power"], [post + Vector3(0, 1.4, 0), Vector3(1.1, 2.8, 1.1), "dish2"]]:
		solids_deck.add(e[0], e[1], 0.0, e[2])
	# (where the charges go: on the block, a cabinet, the second dish, a mast)
	points = [
		{"at": DISH + Vector3(0.5, 0.78, 1.76), "out": Vector3(0, 0, 1), "done": false},
		{"at": cab + Vector3(-0.47, 0.72, 0.0), "out": Vector3(-1, 0, 0), "done": false},
		{"at": post + Vector3(0, 0.74, 0.28), "out": Vector3(0, 0, 1), "done": false},
		{"at": Vector3(-7.9, DECK + 0.74, 1.95), "out": Vector3(0, 0, -1), "done": false},
	]


var bowl_paint: Material

## What the big dish's bowl is turned from (SoiBlast cuts it in pieces).
static func bowl_line() -> Array:
	var line := []
	for i in 9:
		var r := 4.7 * i / 8.0
		line.append([r, 0.5 + r * r * 0.058])
	for i in 9:
		var r := 4.7 * (8 - i) / 8.0
		line.append([r, 0.38 + r * r * 0.058 - 0.05 * (8 - i) / 8.0])
	return line


func _mast(at: Vector3, high: float, iron: Material, dark: Material, red: Material) -> void:
	var n := Node3D.new()
	n.position = at
	array.add_child(n)
	masts.append(n)
	lathe([[0.5, 0.0], [0.5, 0.18], [0.34, 0.3], [0.3, 1.3], [0.2, 1.5], [0.17, high * 0.5], [0.09, high * 0.52], [0.07, high - 0.2], [0.0, high]], iron, Vector3.ZERO, 0.0, 360.0, 14, n)
	for i in 5:
		var y := high * (0.55 + 0.085 * i)
		var w := 1.5 - i * 0.2
		box(Vector3(w, 0.05, 0.05), Vector3(0, y, 0), dark, n, Vector3(0, 35.0 * i, 0))
	var b := box(Vector3.ONE * 0.18, Vector3(0, high + 0.05, 0), red, n)
	beacons.append(b)
	solids_deck.add(at + Vector3(0, 1.0, 0), Vector3(0.75, 2.0, 0.75), 0.0, "mast")


# ================================================================ where

func _marks() -> void:
	start = "ladder"
	mark("ladder", FOOT + Vector3(0, 10 * SoiKit.RUNG, SoiMan.OFF), 180.0)
	mark("ring", Vector3(0, RING, -1.0), 180.0)
	mark("up", Vector3(UP_2.x + SoiMan.OFF, RING, UP_2.z), 270.0)
	mark("deck", Vector3(1.6, DECK, -4.0), 270.0)
	mark("edge", Vector3((GAP.x + GAP.y) * 0.5, DECK, OUT - 1.0), 0.0)
	mark("gantry", Vector3((GAP.x + GAP.y) * 0.5, DECK, DECK_Z.y - 0.6), 0.0)
	floor_at = func(_p: Vector2) -> float: return RING


## Which of its floors somebody is on.
func floor_of(p: Vector3) -> int:
	return 2 if p.y > DECK - 1.0 else (1 if p.y > RING - 1.0 else 0)


func tick(delta: float) -> void:
	super(delta)
	var c := get_viewport().get_camera_3d() if is_inside_tree() else null
	var y := c.global_position.y if c != null else 0.0
	under = 1.0 - smoothstep(SEA - 1.2, SEA + 3.6, y)
	env.fog_density = lerpf(0.0007, 0.17, under * under)
	env.fog_light_color = Color("e4b7a2").lerp(Color("98a2bd"), under)
	env.ambient_light_color = Color("9aa4cc").lerp(Color("a6b2cf"), under)
	sun.light_energy = lerpf(2.1, 0.25, under)
	_sky.set_shader_parameter("cloud", under)
	_sea.visible = under < 0.86
	_hills.visible = under < 0.6
	if snow != null:
		snow.visible = under > 0.12
	_sea_mat.set_shader_parameter("slide", t * 1.4)
	if blast >= 0.0:
		_sea_mat.set_shader_parameter("blast", blast)
		_sea_mat.set_shader_parameter("burns", burns)
	for p in _puffs:
		var q: MeshInstance3D = p[0]
		q.position = (p[1] as Vector3) + Vector3(sin(t * 0.05 * float(p[2]) + float(p[3])) * 2.6, 0.25 * sin(t * 0.21 * float(p[2]) + float(p[3])), cos(t * 0.04 * float(p[2]) + float(p[3])) * 2.2)
		q.visible = under < 0.95
	for i in beacons.size():
		(beacons[i] as Node3D).visible = fmod(t + i * 0.37, 1.6) < 0.7
	if _spin != null:
		_spin.rotation.y = deg_to_rad(208.0 + 14.0 * sin(t * 0.09))
	# (it comes in gusts)
	_gust_in -= delta
	if _gust_in < 0.0:
		_gust_in = rng.randf_range(6.0, 11.0)
	gust = lerpf(gust, smoothstep(2.6, 1.8, _gust_in) if _gust_in < 2.6 else 0.0, 1.0 - exp(-2.2 * delta))
