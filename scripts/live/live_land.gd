class_name LiveLand
extends LiveSet
## A live scene's place under the open sky: ground with height in it, rock,
## sun with shadows, a wind that moves the dust, smoke that climbs. The
## battle maps' own ground, rock, sky and props, so that a cutscene stands on
## the world the fight was on.
##
## A place says how high its ground is drawn (land) and, where there is more to
## walk on than ground, how high a man stands (lie): that is its floor_at.

const COMPOUND := "geonosis"       # whose walls the droids' buildings here are
const STEP := 1.7                  # one length of such a wall

## How a B1 lies when it has come to pieces: every piece's turn (x, y, z, w)
## and place, from its body's middle on the ground. (DroidWreck let seven of
## them fall. Those that were down before the scene begins needn't.)
const WRECKS := [
	{"body": [-0.525, -0.478, -0.384, 0.590, 0.00, 0.15, 0.00], "r_arm": [0.830, 0.085, -0.552, -0.002, 0.03, 0.03, 0.20], "r_shin": [-0.481, -0.512, 0.518, -0.487, -0.28, 0.02, -0.59], "r_fore": [0.416, 0.578, -0.569, 0.412, 0.13, 0.07, -0.03],
		"l_leg": [-0.756, 0.377, 0.063, 0.531, -0.06, 0.22, -0.27], "l_fore": [-0.416, 0.581, -0.574, -0.399, 0.04, 0.01, -0.47], "r_leg": [-0.364, 0.612, 0.647, 0.273, -0.04, 0.06, -0.27], "l_arm": [-0.301, 0.640, 0.639, 0.302, 0.20, 0.01, -0.28],
		"l_shin": [-0.219, -0.667, 0.674, -0.228, 0.22, 0.02, -0.47], "head": [0.150, -0.658, 0.721, 0.154, 0.46, 0.01, 0.24]},
	{"body": [0.237, -0.043, 0.954, -0.176, 0.00, 0.28, 0.00], "r_arm": [-0.356, 0.592, 0.579, 0.433, 0.56, -0.00, -0.58], "r_shin": [0.709, -0.002, -0.010, 0.705, 0.26, 0.03, -0.39], "r_fore": [0.464, 0.533, 0.538, -0.459, 0.52, -0.00, -0.28],
		"l_leg": [-0.441, 0.133, -0.554, 0.694, 0.27, 0.36, -0.06], "l_fore": [0.009, 0.225, -0.003, 0.974, 0.01, 0.04, 0.27], "r_leg": [0.192, 0.151, -0.620, 0.746, 0.18, 0.37, -0.20], "l_arm": [0.164, -0.233, -0.446, 0.849, -0.12, 0.25, 0.21],
		"l_shin": [-0.692, 0.073, 0.086, 0.713, 0.41, 0.01, 0.06], "head": [-0.112, 0.729, 0.667, 0.105, 0.33, 0.02, 0.50]},
	{"body": [-0.046, 0.168, 0.008, 0.985, 0.00, 0.23, 0.00], "r_arm": [0.298, 0.642, 0.641, -0.298, 1.05, 0.02, 1.23], "r_shin": [0.278, 0.654, -0.650, 0.270, 0.58, 0.02, 0.68], "r_fore": [0.002, 0.993, -0.006, -0.115, 0.91, 0.05, 0.21],
		"l_leg": [0.384, 0.605, 0.624, -0.314, 1.39, -0.01, -0.40], "l_fore": [-0.073, 0.702, 0.705, 0.073, 2.32, 0.07, 1.02], "r_leg": [0.212, -0.674, 0.676, 0.211, -0.57, 0.01, 1.08], "l_arm": [0.403, -0.156, 0.841, -0.325, 0.23, 0.20, 0.06],
		"l_shin": [-0.187, -0.635, 0.734, -0.153, 1.83, -0.01, 1.88], "head": [0.443, 0.597, 0.544, -0.389, 1.22, 0.02, 0.40]},
	{"body": [0.695, 0.118, -0.057, 0.707, 0.00, 0.13, 0.00], "r_arm": [-0.588, -0.396, -0.390, 0.588, -0.66, 0.02, -0.17], "r_shin": [-0.609, 0.685, -0.357, -0.177, -0.56, 0.37, -0.14], "r_fore": [0.409, 0.558, 0.570, -0.443, -0.56, 0.02, 0.07],
		"l_leg": [-0.030, -0.706, 0.707, -0.031, -0.26, 0.03, 0.07], "l_fore": [0.553, 0.002, 0.833, 0.005, -0.37, 0.04, -0.03], "r_leg": [-0.282, -0.015, 0.929, 0.238, -0.27, 0.19, 0.07], "l_arm": [-0.700, 0.008, 0.081, 0.710, -0.62, 0.01, -0.00],
		"l_shin": [-0.503, -0.496, -0.500, 0.502, -0.65, 0.03, 0.04], "head": [-0.049, 0.390, 0.020, 0.919, 0.43, 0.17, -0.18]},
	{"body": [0.566, -0.426, 0.430, 0.560, 0.00, 0.10, 0.00], "r_arm": [0.581, 0.725, 0.346, 0.132, 0.09, 0.23, 0.18], "r_shin": [0.648, 0.272, -0.283, 0.652, -0.41, 0.03, -0.43], "r_fore": [0.742, -0.465, -0.410, 0.257, 0.02, 0.46, 0.23],
		"l_leg": [-0.144, 0.695, -0.691, -0.136, -0.10, 0.03, -0.26], "l_fore": [0.687, 0.001, 0.727, 0.003, -0.12, 0.04, -0.54], "r_leg": [-0.050, -0.583, 0.746, -0.318, -0.09, 0.19, -0.26], "l_arm": [0.139, -0.681, 0.693, 0.193, 0.10, 0.02, -0.65],
		"l_shin": [-0.677, 0.208, 0.202, 0.676, -0.47, 0.02, -0.10], "head": [-0.699, 0.097, 0.098, 0.701, -0.21, 0.03, 0.39]},
	{"body": [0.727, 0.003, 0.686, -0.003, 0.00, 0.06, 0.00], "r_arm": [0.584, -0.411, -0.511, -0.478, 2.25, 0.01, 1.18], "r_shin": [-0.319, 0.630, 0.637, 0.310, 0.14, 0.02, 1.24], "r_fore": [-0.002, 0.888, -0.003, -0.460, 2.05, 0.05, -0.25],
		"l_leg": [0.138, -0.009, 0.990, 0.001, 0.62, 0.05, 2.50], "l_fore": [-0.417, -0.553, 0.562, -0.451, 0.49, 0.02, 0.67], "r_leg": [0.422, 0.573, 0.570, -0.411, 0.46, 0.02, 1.15], "l_arm": [0.408, 0.577, -0.576, 0.411, 0.57, 0.02, 0.91],
		"l_shin": [-0.393, 0.610, -0.521, -0.449, -0.26, 0.01, 1.74], "head": [0.397, -0.578, 0.585, 0.407, 1.91, 0.03, -0.80]},
	{"body": [0.645, -0.230, 0.290, 0.669, 0.00, 0.13, 0.00], "r_arm": [-0.417, 0.905, 0.015, 0.088, 0.16, 0.28, 0.10], "r_shin": [0.520, 0.478, -0.483, 0.518, -0.31, 0.02, -0.53], "r_fore": [-0.249, -0.651, 0.665, -0.271, 0.00, 0.09, 0.05],
		"l_leg": [-0.053, -0.705, 0.705, -0.051, -0.20, 0.03, -0.18], "l_fore": [0.501, 0.478, -0.500, 0.520, -0.04, 0.02, 0.22], "r_leg": [0.287, 0.459, -0.647, 0.537, -0.20, 0.19, -0.19], "l_arm": [0.158, -0.689, 0.691, 0.155, 0.18, 0.02, 0.11],
		"l_shin": [-0.584, 0.409, 0.396, 0.578, -0.59, 0.03, -0.24], "head": [-0.123, -0.602, -0.094, 0.784, 0.39, 0.18, 0.27]},
]

## Dust and streaks over a ship's plain paint, and the seams of her plates.
## It lies on her where she stood: if she moves, tell it where she is now.
const HULL := "
shader_type spatial;
render_mode blend_mul, unshaded, depth_draw_never, shadows_disabled;
uniform sampler2D g : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform mat4 inv;
uniform float plate = 8.0;             // 0 = she has plates of her own
uniform float k = 1.0;
uniform vec3 dust = vec3(0.86, 0.72, 0.56);
varying vec3 p;
varying vec3 n;
void vertex() {
	p = (inv * MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	n = normalize(mat3(inv * MODEL_MATRIX) * NORMAL);
}
float seam(vec2 q) {
	vec2 s = vec2(plate, plate * 0.46);
	q.x += floor(q.y / s.y) * s.x * 0.37;
	vec2 f = abs(fract(q / s) - 0.5) * s;
	vec2 w = fwidth(q) + 0.05;
	vec2 l = smoothstep(s * 0.5 - w * 1.3, s * 0.5 - w * 0.3, f);
	return max(l.x, l.y);
}
float shade(vec2 q) {
	vec2 s = vec2(plate, plate * 0.46);
	q.x += floor(q.y / s.y) * s.x * 0.37;
	return fract(sin(dot(floor(q / s), vec2(12.98, 78.23))) * 43758.5);
}
float tri(vec3 q, vec3 w) {
	return dot(texture(g, q.zy).rgb * w.x + texture(g, q.xz).rgb * w.y + texture(g, q.xy).rgb * w.z, vec3(0.333));
}
void fragment() {
	vec3 w = pow(abs(n), vec3(8.0));
	w /= w.x + w.y + w.z;
	vec2 q = w.x > 0.5 ? p.zy : (w.y > 0.5 ? p.zx : p.xy);
	float m = dot(textureLod(g, vec2(0.5), 10.0).rgb, vec3(0.333));
	float d = mix(1.0, clamp(tri(p / 26.0, w) / m, 0.3, 1.1), k) * mix(1.0, clamp(tri(p / 5.0, w) / m, 0.6, 1.15), k * 0.6);
	vec3 c = vec3(0.86, 0.84, 0.82) * d * (plate > 0.0 ? mix(0.88, 1.0, shade(q)) * (1.0 - 0.2 * seam(q)) : 1.0);
	// (sand on all that lies flat, and up her belly)
	c *= mix(vec3(1.0), dust, clamp(smoothstep(4.0, -14.0, p.y) * 0.7 + smoothstep(0.5, 1.0, n.y) * 0.45, 0.0, 1.0));
	ALBEDO = c;
}
"

static var _fallen := {}

var sun := DirectionalLight3D.new()
var scars: GroundScars
var wind := Vector3(0.75, 0.0, -0.3)      # metres a second, near the ground


func _init() -> void:
	super()
	add_child(sun)
	sun.shadow_enabled = true
	floor_at = func(p: Vector2) -> float: return lie(p.x, p.y)


## How high the ground is. Every place has its own.
func land(_x: float, _z: float) -> float:
	return 0.0


## How high a man stands there: the ground, or a ramp over it.
func lie(x: float, z: float) -> float:
	return land(x, z)


## Whoever the scene calls that, for what a place does with him.
func figure(id: String) -> TrooperRig:
	var stage := get_parent().get_parent() as LiveStage if get_parent() != null else null
	if stage == null or not stage.men.has(stage.key(id)):
		return null
	return (stage.men[stage.key(id)] as LiveMan).rig as TrooperRig


func on(x: float, z: float, up := 0.0) -> Vector3:
	return Vector3(x, lie(x, z) + up, z)


## The sky, the sun and the haze of the battle maps. `more`: numbers of
## MapLook's to set otherwise.
func sky(biome: String, hour: String, more := {}, reach := 70.0) -> void:
	var r := MapLook.row(biome, hour)
	r.merge(more, true)
	env = MapLook.apply(r, sun)
	# (two splits: with four, everything that throws a shadow is drawn five times)
	sun.directional_shadow_max_distance = reach
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_split_1 = minf(17.0 / reach, 0.5)
	sun.directional_shadow_blend_splits = true


# ---------------------------------------------------------------- the land

## A sheet of land over these lines of x and z. under: where near_ground lies
## over it, so it keeps down there.
func sheet(xs: PackedFloat32Array, zs: PackedFloat32Array, mat: Material, under := Rect2()) -> MeshInstance3D:
	var vs := PackedVector3Array()
	var idx := PackedInt32Array()
	var n := xs.size()
	for z in zs:
		for x in xs:
			vs.append(Vector3(x, land(x, z) - (0.45 if under.has_point(Vector2(x, z)) else 0.0), z))
	for i in zs.size() - 1:
		for j in n - 1:
			var p := i * n + j
			idx.append_array([p, p + 1, p + n, p + 1, p + n + 1, p + n] if zs[1] > zs[0] else [p, p + n, p + 1, p + 1, p + n, p + n + 1])
	var m := MeshInstance3D.new()
	m.mesh = MapLand._commit(vs, idx)
	m.material_override = mat
	add_child(m)
	return m


## The near ground, in the battle maps' own photos: `half` metres each way
## round `mid`, its edge let down under the rest of the land, not along a line.
func near_ground(mid: Vector2, half: float, step: float, mat: Material, rocky := Callable()) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var slow := FastNoiseLite.new()
	slow.seed = 11
	slow.frequency = 0.05
	slow.fractal_octaves = 3
	var n := int(half * 2.0 / step)
	for i in n + 1:
		for j in n + 1:
			var x := mid.x - half + j * step
			var z := mid.y - half + i * step
			var edge := minf(minf(j, n - j), minf(i, n - i)) * step
			st.set_color(Color(0.96 + 0.16 * slow.get_noise_2d(x * 1.6, z * 1.6), smoothstep(0.02, 0.3, slow.get_noise_2d(x + 90.0, z)),
				float(rocky.call(x, z)) if rocky.is_valid() else 0.0))
			st.set_uv(Vector2(x, z) * 0.1)
			var over := smoothstep(4.0, 7.0, edge + 9.0 * slow.get_noise_2d(x * 2.2 + 40.0, z * 2.2)) * smoothstep(0.0, 3.0, edge)
			st.add_vertex(Vector3(x, land(x, z) + lerpf(-0.5, 0.07 * (1.0 - smoothstep(12.0, 17.0, edge)), over), z))
	for i in n:
		for j in n:
			var p := i * (n + 1) + j
			for q in [p, p + 1, p + n + 1, p + 1, p + n + 2, p + n + 1]:
				st.add_index(q)
	st.generate_normals()
	st.generate_tangents()
	var m := MeshInstance3D.new()
	m.mesh = st.commit()
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)
	return m


## Burns, craters and the tracks of the droids' tanks, on the ground `mat` is on.
func scarred(mat: ShaderMaterial) -> void:
	scars = GroundScars.new()
	mat.set_shader_parameter("scars", scars.texture())
	mat.set_shader_parameter("scars_wide", GroundScars.WIDE)


## Small things strewn about: stones, branches, dry bush (MapLand's own).
## where: () -> Vector2, INF for "not there".
func strew(what: String, n: int, tint: String, small: float, big: float, where: Callable, shadow := false) -> void:
	var meshes := MapLand._pieces(what)
	if meshes.is_empty():
		return
	var sets := []
	for m in meshes:
		sets.append([])
	for i in n:
		var p: Vector2 = where.call()
		if p == Vector2.INF:
			continue
		var s := lerpf(small, rng.randf_range(small, big), rng.randf())
		sets[rng.randi() % sets.size()].append(MapLand._stand(on(p.x, p.y, -0.015 * s), s, rng, 0.14))
	for k in meshes.size():
		MapLand._many(self, meshes[k], MapLand._clutter_mat(what, meshes[k], tint, 1.0), sets[k], shadow)


## A rock of EnvProps.ROCKS, `high` metres and never wider than twice that.
func boulder(kind: String, x: float, z: float, high: float, tint := Color("f0a070"), hard := 0.7) -> Node3D:
	var n := EnvProps.piece(EnvProps.ROCKS[kind], -1, rng, tint)
	if n == null:
		return null
	var s := EnvProps.size_of(n)
	return stand(n, x, z, rng.randf() * 360.0, minf(high / maxf(s.y, 0.01), high * 2.0 / maxf(maxf(s.x, s.z), 0.01)), hard, high * 0.08)


## Lines for a sheet from `a` to `b`: `fine` metres apart round `mid`, and wider
## apart the further they are from it.
static func lines(a: float, b: float, mid: float, fine: float, grow := 1.045, flat := 30.0) -> PackedFloat32Array:
	var up := [mid]
	var step := fine
	while up[-1] < b:
		if up[-1] - mid > flat:
			step *= grow
		up.append(up[-1] + step)
	var down := []
	var x := mid
	step = fine
	while x > a:
		if mid - x > flat:
			step *= grow
		x -= step
		down.append(x)
	down.reverse()
	return PackedFloat32Array(down + up)


# ---------------------------------------------------------------- things that stand about

## One of the props, on the ground. hard: how much of its size is solid (0:
## you walk through it, which only does for what lies flat).
func stand(n: Node3D, x: float, z: float, yaw := 0.0, k := 1.0, hard := 1.0, sink := 0.03) -> Node3D:
	if n == null:
		return null
	n.scale *= k
	n.rotation_degrees.y = yaw
	n.position = on(x, z, -sink)
	add_child(n)
	if hard > 0.0:
		var s := EnvProps.size_of(n) * n.scale * hard
		solid(n.position, s, yaw)
	return n


func thing(file: String, x: float, z: float, yaw := 0.0, k := 1.0, hard := 1.0, tint := Color.WHITE) -> Node3D:
	return stand(FieldProps.model(file.get_slice("/", 0), file.get_slice("/", 1) if "/" in file else "", tint), x, z, yaw, k, hard)


## A stretch of the droids' wall from a to b, along x or along z: their
## compounds' own posts, ribs, steel cap and lamps. h over 2 = a real wall.
func rampart(k: CompoundKit.Kit, a: Vector2, b: Vector2, h: float, out := Vector3.ZERO, ends := [true, true], piped := true) -> void:
	var wall := CompoundKit.mat(COMPOUND, "wall")
	var trim := CompoundKit.mat(COMPOUND, "trim")
	var dark := Models.mat(Color("26241f"), 0.3, 0.7)
	var long := a.distance_to(b)
	var n := maxi(1, roundi(long / STEP))
	var way := Vector3(b.x - a.x, 0, b.y - a.y) / long
	var d := Vector2i(roundi(way.x), roundi(way.z))
	var s := long / n
	var low := (lie(a.x, a.y) + lie(b.x, b.y)) * 0.5 - 0.06
	for i in n + 1:
		var at := Vector3(a.x, low, a.y) + way * s * i
		if i == 0 or i == n:
			if ends[0 if i == 0 else 1]:
				CompoundKit._pillar(k, at, h, [d if i == 0 else -d], false, wall, trim, CompoundKit.AMBER, 1.5)
		else:
			k.level(low, low + h)
			CompoundKit._middle(k, Vector2i(i, 0), at, h, [d, -d], out, wall, trim, dark)
	for i in n:
		var mid := Vector3(a.x, low, a.y) + way * s * (i + 0.5)
		k.level(low, low + h)
		if h > 2.0:
			k.run(mid, way, s, [[0.30, 0.0, trim, 0.2, 0.0], [0.30, 0.24, trim, 1.0, 0.0], [0.21, 0.34, wall, 0.0, 0.0], [0.19, h - 0.66, wall, 0.0, 1.0],
				[0.185, h - 0.44, trim, 0.6, 0.0], [0.185, h - 0.38, dark, 0.0, 0.0], [0.13, h - 0.36, dark, 0.0, 0.0], [0.13, h - 0.24, dark, 0.0, 0.0],
				[0.22, h - 0.22, trim, 0.4, 0.0], [0.22, h - 0.05, trim, 1.0, 0.0], [0.17, h, trim, 0.0, 0.0]])
			if i % 2 == 0:
				CompoundKit.groove(k, mid + Vector3(0, h - 0.3, 0), way, 0.142, 0.7, CompoundKit.AMBER, 1.5)
			if piped and out != Vector3.ZERO and i % 3 != 1:
				CompoundKit._pipes(k, mid + out * 0.27, way, s, trim, dark)
		else:
			k.run(mid, way, s, [[0.30, 0.0, trim, 0.2, 0.0], [0.30, 0.2, trim, 1.0, 0.0], [0.21, 0.29, wall, 0.0, 0.0],
				[0.195, h - 0.18, trim, 0.4, 0.0], [0.235, h - 0.15, trim, 0.3, 0.0], [0.235, h - 0.05, trim, 1.0, 0.0], [0.19, h, trim, 0.0, 0.0]])
	wall_between(a, b, 0.7)


## A B1 in pieces on the ground, and its gun beside it. One mesh a paint.
func wreck(which: int, x: float, z: float, yaw := 0.0, variant := "geonosis", gun := true) -> Node3D:
	var id := "%d%s" % [which % WRECKS.size(), variant]
	if not _fallen.has(id):
		_fallen[id] = _in_pieces(WRECKS[which % WRECKS.size()], variant)
	var n := Node3D.new()
	var m := MeshInstance3D.new()
	m.mesh = _fallen[id]
	n.add_child(m)
	if gun and _fallen.has("gun"):
		var e := MeshInstance3D.new()
		e.mesh = _fallen.gun
		e.transform = Transform3D(Basis.from_euler(Vector3(0, which * 1.7, PI / 2.0 - 0.06)), Vector3(0.75 * sin(which * 2.1), 0.035, 0.75 * cos(which * 2.1)))
		n.add_child(e)
	n.position = on(x, z)
	n.rotation_degrees.y = yaw
	add_child(n)
	return n


func _in_pieces(lies: Dictionary, variant: String) -> ArrayMesh:
	var rig := DroidRig.create(false, false, false, "b1", variant)
	add_child(rig)
	if not _fallen.has("gun") and rig._gun is MeshInstance3D:
		_fallen["gun"] = (rig._gun as MeshInstance3D).mesh
	var parts := DroidWreck.cut(rig)
	var paints := {}
	for m in rig._model.find_children("*", "MeshInstance3D", true, false):
		paints[String(m.name)] = m
	var k: float = rig._sk.global_basis.get_scale().x
	var by := {}                       # paint -> SurfaceTool
	for p in parts:
		if not lies.has(p):
			continue
		var l: Array = lies[p]
		var x := Transform3D(Basis(Quaternion(l[0], l[1], l[2], l[3]).normalized()).scaled(Vector3.ONE * k), Vector3(l[4], l[5], l[6]))
		for s in parts[p].from.size():
			var src: MeshInstance3D = paints.get(parts[p].from[s][0])
			if src == null:
				continue
			var mat := src.get_active_material(int(parts[p].from[s][1]))
			if not by.has(mat):
				by[mat] = SurfaceTool.new()
				(by[mat] as SurfaceTool).begin(Mesh.PRIMITIVE_TRIANGLES)
			(by[mat] as SurfaceTool).append_from(parts[p].mesh, s, x)
	rig.queue_free()
	rig.visible = false
	var out := ArrayMesh.new()
	for mat in by:
		var st: SurfaceTool = by[mat]
		st.set_material(mat)
		st.commit(out)
	return out


## Many boxes of one paint in one mesh: say each of them, then pour().
var _pile := {}                    # paint -> SurfaceTool

func slab(mat: Material, size: Vector3, at: Vector3, turn := Vector3.ZERO) -> void:
	if not _pile.has(mat):
		_pile[mat] = SurfaceTool.new()
		(_pile[mat] as SurfaceTool).begin(Mesh.PRIMITIVE_TRIANGLES)
	(_pile[mat] as SurfaceTool).append_from(ShipKit.box(size), 0, Transform3D(Basis.from_euler(turn * PI / 180.0), at))


func pour(up: Node3D = null) -> void:
	for mat in _pile:
		var m := MeshInstance3D.new()
		m.mesh = (_pile[mat] as SurfaceTool).commit()
		m.material_override = mat
		(up if up != null else self).add_child(m)
	_pile = {}


## One side of a room of theirs, `at` its foot and facing +z (turned by yaw):
## padded panels between steel ribs, two rows of them and a bare strip on top.
func panelled(at: Vector3, yaw: float, long: float, high: float, rib := Color("77695a"), pad := Color("6b5846"), stains := 0.35) -> void:
	var pads := [worn(pad, 1.6, 0.8, 0.8, 0.05, stains), worn(pad.darkened(0.18), 1.6, 0.8, 0.8, 0.05, stains)]
	var steel := worn(rib, 1.4, 0.9, 0.55, 0.25, 0.2)
	var b := Basis(Vector3.UP, deg_to_rad(yaw))
	var turn := Vector3(0, yaw, 0)
	slab(worn(Color("2b2724"), 1.6, 0.8, 0.7, 0.2, 0.2), Vector3(long, high, 0.24), at + b * Vector3(0, high * 0.5, -0.17), turn)
	var n := maxi(1, roundi(long / 1.1))
	var s := long / n
	for i in n:
		for j in 2:
			slab(pads[(i + j) % 2], Vector3(s - 0.14, [0.86, 0.8][j], 0.1), at + b * Vector3(s * (i + 0.5) - long * 0.5, [0.62, 1.52][j], 0.0), turn)
	for i in n + 1:
		slab(steel, Vector3(0.09, high, 0.13), at + b * Vector3(s * i - long * 0.5, high * 0.5, 0.01), turn)
	slab(steel, Vector3(long, 0.16, 0.14), at + b * Vector3(0, 0.08, 0.01), turn)
	slab(steel, Vector3(long, 0.1, 0.2), at + b * Vector3(0, 2.05, 0.03), turn)
	pour()


## Where a shot went into a wall.
func burn_mark(at: Vector3, yaw: float, size: float) -> void:
	var n := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2.ONE * size
	n.mesh = q
	var m := BattleFx.paint(["scorch_a", "scorch_b", "scorch_c"][rng.randi() % 3], Color(0.05, 0.04, 0.035, 0.9), false, false)
	n.material_override = m
	n.position = at
	n.rotation_degrees = Vector3(0, yaw, rng.randf() * 360.0)
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(n)


# ---------------------------------------------------------------- air

## A column of black smoke, risen already: it leans with the wind, grows and
## thins out. `high`: how far up it goes, `wide`: a puff's size at the foot.
func plume(at: Vector3, high: float, wide: float, dark := Color(0.07, 0.065, 0.065), n := 44, thick := 0.8) -> CPUParticles3D:
	var life := high / 1.7
	var p := CPUParticles3D.new()
	var q := QuadMesh.new()
	q.size = Vector2.ONE * wide
	p.mesh = q
	var mat := BattleFx.paint("smoke_b", Color.WHITE, false)
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.vertex_color_use_as_albedo = true
	mat.proximity_fade_enabled = true
	mat.proximity_fade_distance = 1.0
	p.material_override = mat
	p.amount = n
	p.lifetime = life
	p.preprocess = life
	p.fixed_fps = 20
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = wide * 0.14
	p.direction = Vector3.UP
	p.spread = 7.0
	p.gravity = Vector3(wind.x, 0.0, wind.z) * 0.16
	p.initial_velocity_min = 1.4
	p.initial_velocity_max = 2.0
	p.angle_max = 360.0
	p.angular_velocity_min = -10.0
	p.angular_velocity_max = 10.0
	p.scale_amount_min = 0.8
	p.scale_amount_max = 1.25
	var grow := Curve.new()
	grow.max_value = 6.0
	grow.add_point(Vector2(0, 0.5))
	grow.add_point(Vector2(0.25, 1.5))
	grow.add_point(Vector2(1, 4.6))
	p.scale_amount_curve = grow
	var fade := Gradient.new()
	fade.set_color(0, Color(dark.lerp(Color(0.4, 0.16, 0.05), 0.3), 0.0))
	fade.set_color(1, Color(dark.lerp(Color(0.42, 0.42, 0.44), 0.6), 0.0))
	fade.add_point(0.05, Color(dark, thick))
	fade.add_point(0.35, Color(dark.lerp(Color(0.3, 0.29, 0.29), 0.35), thick * 0.72))
	fade.add_point(0.7, Color(dark.lerp(Color(0.4, 0.4, 0.42), 0.55), thick * 0.3))
	p.color_ramp = fade
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.position = at
	add_child(p)
	return p


## Dust that the wind takes along the ground, and the grains in it.
func blown_dust(mid: Vector3, half: Vector3, col: Color, n := 14, size := 4.5) -> void:
	var p := smoke(mid, size, col, n, wind, half, 9.0)
	p.spread = 9.0
	var g := CPUParticles3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.03, 0.012)
	g.mesh = q
	var mat := BattleFx.paint("dot", Color(1.0, 0.86, 0.7, 0.75), false)
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	g.material_override = mat
	g.amount = n * 6
	g.lifetime = 5.0
	g.preprocess = 5.0
	g.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	g.emission_box_extents = Vector3(half.x, 0.9, half.z)
	g.direction = wind.normalized()
	g.spread = 14.0
	g.gravity = Vector3(0, -0.06, 0)
	g.initial_velocity_min = wind.length() * 1.6
	g.initial_velocity_max = wind.length() * 4.0
	g.scale_amount_min = 0.4
	g.scale_amount_max = 1.2
	g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	g.position = mid + Vector3(0, 0.5, 0)
	add_child(g)


# ---------------------------------------------------------------- ships

## Years of dust over a ship. Put her down first (or tell it where she is: "inv").
## plate: how big her plates are, for a ship with none of her own (these seams
## over HullPaint's plates are a brick wall).
func dusty(ship: Node3D, plate := 8.0, dirt := 1.0) -> ShaderMaterial:
	var m := CineKit.shader_mat(HULL, {"g": load(GRIME), "inv": Projection(ship.global_transform.affine_inverse()), "plate": 0.0 if HullPaint.on(ship) else plate, "k": dirt})
	for x in ship.find_children("*", "MeshInstance3D", true, false):
		(x as MeshInstance3D).material_overlay = m
	return m
