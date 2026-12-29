class_name SoiLand
extends LiveLand
## Mygeeto as Soi's story shows it: snow in tiles (so that a lamp on every
## corner is allowed), the Separatists' concrete walls and steel, drifts along
## their feet, lamps that make pools of light, and snow in the air. The places
## of that story are built on it (soi_fort, soi_lz, soi_hold, soi_tower).
##
## Everything solid is in `solids` with its height, for whoever has to know
## what can be seen from where (SoiSneak); `boxes` is only its floor plan.

const WORLD := "mygeeto"
const TILE := 15.0                ## metres of snow in one mesh

var solids := VetDashSolids.new()
var hides := VetDashSolids.new() ## the ones of those a man can be behind (no lamp posts)
var noise := FastNoiseLite.new()
var flat := Vector2(24.0, 24.0)
var road := PackedVector2Array() ## a trodden track over the snow
var road_wide := 1.7
var fliers: Array[SoiFlier] = [] ## gunships: whoever is in one stands on her deck
var pools: Array = []            ## [{at: Vector2, r}]: where a lamp lights whoever stands there
var snow: CineWeather.Field
var ground_mat: ShaderMaterial
var bright := 0.8                ## how white the snow is
var _slow := FastNoiseLite.new()
var _patch := FastNoiseLite.new()
var _big: FastNoiseLite          # what the hills are made of (far_land)


func _init() -> void:
	super()
	noise.seed = 41
	noise.frequency = 0.035
	noise.fractal_octaves = 4
	_slow.seed = 48
	_slow.frequency = 0.08
	_patch.seed = 54
	_patch.frequency = 0.06
	_patch.fractal_octaves = 3
	wind = Vector3(-1.6, 0.0, 0.5)


func land(x: float, z: float) -> float:
	return Terrain.height(noise, x, z, flat)


## Is he on the deck of a gunship that stands there?
func aboard(p: Vector2) -> bool:
	return fliers.any(func(f: SoiFlier) -> bool: return f.on_deck(p.x, p.y))


## The ground, or the deck of a gunship that stands there.
func lie(x: float, z: float) -> float:
	for f in fliers:
		if f.on_deck(x, z):
			return f.deck()
	return land(x, z)


# ================================================================ what is solid

func solid(at: Vector3, size: Vector3, yaw := 0.0) -> void:
	solids.add(at + Vector3.UP * size.y * 0.5, size, yaw)


func wall_between(a: Vector2, b: Vector2, thick := 0.3) -> void:
	bar(a, b, WALL_LOW, thick)

const WALL_LOW := 1.2


## A long box between two points on the ground, `h` high from `low` up.
func bar(a: Vector2, b: Vector2, h: float, thick := 0.6, low := 0.0, tag := "", walk := true) -> void:
	var mid := (a + b) * 0.5
	var way := b - a
	solids.add(Vector3(mid.x, low + (h - low) * 0.5, mid.y), Vector3(way.length(), h - low, thick), -rad_to_deg(way.angle()), tag, walk)


## Once everything stands.
func settled() -> void:
	solids.plan(boxes)
	hides.list.assign(solids.list.filter(func(b): return b.shot and maxf(b.half.x, b.half.z) > 0.3 and b.half.y > 0.2))
	_thrift()


## Small things throw no shadow and aren't drawn from far off, nor is a rivet
## worth a draw of its own in the sun's far half.
func _thrift() -> void:
	for m: MeshInstance3D in find_children("*", "MeshInstance3D", true, false):
		if m.mesh == null or m.skin != null:
			continue
		var box := (m.global_transform if m.is_inside_tree() else m.transform) * m.get_aabb()
		var big := box.get_longest_axis_size()
		if big < 0.55 or box.size.y < 0.07:
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if big < 1.1 and m.visibility_range_end == 0.0:
			m.visibility_range_end = 20.0 + big * 26.0


## How much light falls on whoever stands there: 0 the dark, 1 under a lamp.
func lit(p: Vector3) -> float:
	var k := 0.0
	for e: Dictionary in pools:
		var d := Vector2(p.x, p.z).distance_to(e.at)
		if d < float(e.r):
			k = maxf(k, 1.0 - smoothstep(float(e.r) * 0.55, float(e.r), d))
	return k


# ================================================================ snow

## The near ground from -half to half, in tiles.
func snowfield(half := 45.0, step := 1.0) -> void:
	ground_mat = Terrain.ground_material(Terrain.ground_spec(WORLD)).duplicate()
	ground_mat.set_shader_parameter("path_wide", road_wide if road.size() > 1 else 0.0)
	ground_mat.set_shader_parameter("albedo_scale", bright)
	var n := int(TILE / step)
	var many := int(half * 2.0 / TILE)
	for ti in many:
		for tj in many:
			var x0 := -half + tj * TILE
			var z0 := -half + ti * TILE
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			for i in n + 1:
				for j in n + 1:
					_snow_point(st, x0 + j * step, z0 + i * step, land(x0 + j * step, z0 + i * step))
			for i in n:
				for j in n:
					var p := i * (n + 1) + j
					for q in [p, p + 1, p + n + 1, p + 1, p + n + 2, p + n + 1]:
						st.add_index(q)
			_snow_mesh(st)


func _snow_mesh(st: SurfaceTool) -> MeshInstance3D:
	st.generate_tangents()
	var m := MeshInstance3D.new()
	m.mesh = st.commit()
	m.material_override = ground_mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)
	return m


func _snow_point(st: SurfaceTool, x: float, z: float, y: float, normal: Variant = null) -> void:
	var g := 0.24
	var d := Vector2(absf(x) / flat.x, absf(z) / flat.y).length()
	st.set_color(Color(lerpf(0.86, 1.08, _slow.get_noise_2d(x, z) * 0.5 + 0.5),
		smoothstep(0.88 - g, 1.12 - g, _patch.get_noise_2d(x, z) * 0.5 + 0.5), clampf(smoothstep(1.05, 2.0, d) * 0.9, 0.0, 1.0)))
	st.set_uv(Vector2(x, z) * 0.1)
	if road.size() > 1:
		st.set_uv2(_on_road(Vector2(x, z)))
	st.set_normal(normal if normal != null else Vector3(land(x - 0.5, z) - land(x + 0.5, z), 1.0, land(x, z - 0.5) - land(x, z + 0.5)).normalized())
	st.add_vertex(Vector3(x, y, z))


## How far off the middle of the track, and how far along it.
func _on_road(p: Vector2) -> Vector2:
	var best := INF
	var out := Vector2(99, 0)
	var on := 0.0
	for i in road.size() - 1:
		var a := road[i]
		var way := road[i + 1] - a
		var u := clampf((p - a).dot(way) / way.length_squared(), 0.0, 1.0)
		var d := p.distance_to(a + way * u)
		if d < best:
			best = d
			out = Vector2(d * (1.0 if way.cross(p - a) > 0.0 else -1.0), on + way.length() * u)
		on += way.length()
	return out


## Snow blown up against something: from a to b, `out` is where it runs out to.
func drift(a: Vector2, b: Vector2, out: Vector2, h := 0.55, wide := 1.3) -> void:
	var long := a.distance_to(b)
	var way := (b - a) / long
	var n := maxi(3, int(long / 0.7))
	var parts := ceili(long / TILE)
	var from := 0
	for q in parts:
		var to := mini(n, roundi(float(n) * (q + 1) / parts))
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in range(from, to + 1):
			var s := long * i / n
			var p := a + way * s
			var ends := smoothstep(0.0, 1.2, s) * smoothstep(0.0, 1.2, long - s)
			var hh := h * (0.62 + 0.75 * _slow.get_noise_2d(p.x * 5.0, p.y * 5.0)) * (0.25 + 0.75 * ends)
			var ww := wide * (0.8 + 0.6 * _patch.get_noise_2d(p.x * 6.0, p.y * 6.0)) * (0.5 + 0.5 * ends)
			for k in 6:
				var u := k / 5.0
				var r := p + out * ww * u
				var y := hh * pow(1.0 - u, 1.7)
				var up := hh * 1.7 * pow(1.0 - u, 0.7) / ww
				_snow_point(st, r.x, r.y, land(r.x, r.y) + y - 0.02 * u, Vector3(out.x * up, 1.0, out.y * up).normalized())
		var m := to - from
		var turned := way.cross(out) > 0.0
		for i in m:
			for k in 5:
				var p := i * 6 + k
				for v in ([p, p + 6, p + 1, p + 1, p + 6, p + 7] if turned else [p, p + 1, p + 6, p + 1, p + 7, p + 6]):
					st.add_index(v)
		_snow_mesh(st)
		from = to


## What falls, and the sound of it.
func snowing(look: String, amount := 1.0) -> void:
	var l := CineWeather.look(look).duplicate()
	l["amount"] = float(l.get("amount", 1.0)) * amount
	snow = CineWeather.Field.new(l, sun, env)
	add_child(snow)


## How high those hills are (their mesh runs in long steps between).
func far_land(x: float, z: float) -> float:
	var w: Dictionary = MapLand.WORLDS[WORLD]
	return MapLand._far_height(String(w.shape), float(w.high), noise, _big, x, z, flat)


## The hills round it, crystals and stones. (No cliffs: MapLand stands those
## wherever it likes, and here that would be through a wall.)
func country(r: RandomNumberGenerator, inner: Vector2, free: Callable) -> void:
	var w: Dictionary = MapLand.WORLDS[WORLD]
	add_child(MapLand._country(WORLD, w, noise, flat))
	_big = MapLand._far_noise(noise)
	MapLand._crystals(self, w, noise, flat, inner, r, free, func(x: float, z: float) -> float:
		# (out there never higher than 0: on top of the ridges they'd be the skyline)
		return minf(far_land(x, z), 0.0 if Vector2(x, z).length() > 56.0 else INF))
	for c in w.clutter:
		MapLand._scatter(self, c, noise, flat, inner, r, func(_p, _r = 0.0): return true)


const SNOWED := "
shader_type spatial;
render_mode blend_mix, depth_draw_never;
uniform float much = 0.6;
uniform sampler2D g : source_color, repeat_enable, filter_linear_mipmap;
varying vec3 wp;
varying vec3 wn;
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize(mat3(MODEL_MATRIX) * NORMAL);
	VERTEX += NORMAL * 0.012;
}
void fragment() {
	float n = dot(texture(g, wp.xz * 0.21).rgb, vec3(0.333)) * 0.6 + dot(texture(g, wp.xz * 0.9).rgb, vec3(0.333)) * 0.4;
	n = clamp((n - 0.32) * 2.4, 0.0, 1.0);
	float a = smoothstep(1.02 - much * 0.75, 1.2 - much * 0.75, wn.y * 0.62 + n * 0.62);
	ALBEDO = vec3(0.60, 0.66, 0.75) * (0.8 + 0.3 * n);
	ROUGHNESS = 0.9;
	SPECULAR = 0.2;
	ALPHA = a * smoothstep(0.35, 0.6, wn.y);
}
"

## Snow lying on whatever faces up.
static func snowed(n: Node3D, much := 0.6) -> Node3D:
	if n == null:
		return null
	var m := CineKit.shader_mat(SNOWED, {"g": load(GRIME), "much": much})
	for x in n.find_children("*", "MeshInstance3D", true, false):
		(x as MeshInstance3D).material_overlay = m
	return n


# ================================================================ walls

static func steel(which: String) -> Material:
	return CompoundKit.mat(WORLD, which)


## A wall of theirs from a to b (along x or z): cast concrete between ribs, its
## foot battered, a steel cap with a lit groove. thick: at the top.
func rampart_high(k: CompoundKit.Kit, a: Vector2, b: Vector2, h: float, thick := 0.7, glow := Color("ffab58"), base := 0.0, solid_too := true) -> void:
	var wall := steel("wall")
	var trim := steel("trim")
	var dark := Models.mat(Color("22252a"), 0.3, 0.7)
	var lamp := CompoundKit._lamp(glow, 1.1)
	var long := a.distance_to(b)
	var way := Vector3(b.x - a.x, 0, b.y - a.y) / long
	var out := Vector3(-way.z, 0, way.x)
	var t := thick * 0.5
	var low := base - 0.05
	k.level(low, low + h)
	var bays := maxi(1, roundi(long / 4.5))
	var s := long / bays
	for i in bays:
		var mid := Vector3(a.x, low, a.y) + way * s * (i + 0.5)
		k.run(mid, way, s, [[t + 0.34, 0.0, trim, 0.15, 0.0], [t + 0.34, 0.42, wall, 0.25, 0.0], [t + 0.02, 1.25, wall, 0.0, 0.0], [t, h - 1.0, wall, 0.0, 1.0],
			[t, h - 0.62, trim, 0.6, 0.0], [t + 0.10, h - 0.55, trim, 0.3, 0.0], [t + 0.10, h - 0.42, dark, 0.0, 0.0], [t - 0.02, h - 0.40, dark, 0.0, 0.0], [t - 0.02, h - 0.28, trim, 0.0, 0.0],
			[t + 0.16, h - 0.26, trim, 0.7, 0.0], [t + 0.16, h - 0.06, trim, 1.0, 0.0], [t + 0.08, h, trim, 0.0, 0.0]])
		if i % 2 == 0:
			for e in [-1.0, 1.0]:
				k.box(lamp, mid + out * e * (t + 0.005) + Vector3(0, h - 0.34, 0), way.abs() * s * 0.55 + out.abs() * 0.03 + Vector3(0, 0.06, 0))
	for i in bays + 1:
		var at := Vector3(a.x, low, a.y) + way * s * i
		var w := 0.62
		var d := t + 0.30
		var x := w * 0.5 if absf(way.x) > 0.5 else d
		var z := d if absf(way.x) > 0.5 else w * 0.5
		k.post(at, [[x + 0.16, z + 0.2, 0.0, trim, 0.2, 0.0], [x + 0.16, z + 0.2, 0.5, trim, 0.5, 0.0], [x, z, 0.8, wall, 0.0, 0.0], [x - 0.05, z - 0.08, h - 0.5, trim, 0.2, 0.0],
			[x, z, h - 0.42, trim, 0.2, 0.0], [x, z, h + 0.12, trim, 0.5, 0.0], [x - 0.08, z - 0.08, h + 0.2, trim, 0.0, 0.0]], 0.09)
	if solid_too:
		bar(a, b, base + h, thick + 0.5, base, "wall")


## A plain face for a building: concrete in big panels with a steel band.
func facade(k: CompoundKit.Kit, a: Vector2, b: Vector2, h: float, thick := 0.4, low := 0.0, solid_too := true) -> void:
	var wall := steel("wall")
	var trim := steel("trim")
	var long := a.distance_to(b)
	var way := Vector3(b.x - a.x, 0, b.y - a.y) / long
	var t := thick * 0.5
	k.level(low, low + h)
	k.run(Vector3((a.x + b.x) * 0.5, low, (a.y + b.y) * 0.5), way, long, [[t + 0.12, 0.0, trim, 0.2, 0.0], [t + 0.12, 0.36, trim, 0.4, 0.0], [t, 0.44, wall, 0.0, 0.0], [t, h - 0.8, wall, 0.0, 1.0],
		[t, h - 0.5, trim, 0.5, 0.0], [t + 0.1, h - 0.44, trim, 0.4, 0.0], [t + 0.1, h - 0.08, trim, 1.0, 0.0], [t, h, trim, 0.0, 0.0]])
	var n := maxi(1, roundi(long / 3.2))
	for i in n + 1:
		var at := Vector3(a.x, low, a.y) + way * long * i / n
		k.box(trim, at + Vector3(0, h * 0.5, 0), Vector3(0.24, h, thick + 0.16) if absf(way.x) > 0.5 else Vector3(thick + 0.16, h, 0.24), 0.12)
	if solid_too:
		bar(a, b, low + h, thick + 0.16, low, "wall")


# ================================================================ lamps

## A lamp on a post or a wall that lights a patch of ground: whoever stands in
## it is seen from further off.
func lamp_at(at: Vector3, col := Color("ffd09c"), power := 3.0, reach := 8.0, pool := 4.6, shadow := false) -> OmniLight3D:
	var l := ShipKit.lamp(self, at, col, power, reach, shadow)
	l.omni_attenuation = 1.0
	if pool > 0.0:
		pools.append({"at": Vector2(at.x, at.z), "r": pool, "light": l})
	return l


func lamp_post(x: float, z: float, yaw := 0.0, col := Color("ffd09c"), pool := 4.6) -> void:
	thing("lamp_post/LampPost", x, z, yaw, 1.0, 0.0, Color("c8d0dc"))
	solids.add(on(x, z, 2.0), Vector3(0.3, 4.0, 0.3), yaw, "post")
	var out := Basis(Vector3.UP, deg_to_rad(yaw)) * Vector3(0, 3.7, 0.35)
	lamp_at(on(x, z) + out, col, 3.4, 9.0, pool)
