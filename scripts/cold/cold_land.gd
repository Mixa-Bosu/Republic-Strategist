class_name ColdLand
extends LiveLand
## The land outside Cold Store Nine: Umbara, where it is always night. Black
## and violet mud with water standing in it, thin mist close to the ground, a
## few pale plants that glow, dead trees, a sky with torn cloud and a few stars,
## and a paler haze low in the north, so that the black wall stands out against
## it. The place itself (scripts/live/places/cold_line.gd) is built on this.
##
## North is -z, as everywhere. The tanks stand on a low bank, and the field
## falls away from them to the foot of the wall.

const WORLD := "umbara"
const LOW := -4.6                  ## how much lower the field lies than the bank
const TILE := 12.5                 ## metres of mud in one mesh near the camp: a lamp only reaches eight things
const NIGHT := "
shader_type sky;
render_mode use_debanding;
// Umbara's night: the painted storm and the painted stars, graded down to
// violet, a haze along the ground that is palest in the north, and `flash`,
// what goes off down there, on the underside of the clouds.
uniform sampler2D cloud : source_color, filter_linear, repeat_enable;
uniform sampler2D star : source_color, filter_linear, repeat_enable;
uniform float open = 0.3;
uniform float flash = 0.0;
uniform vec3 fire = vec3(1.0, 0.52, 0.24);
uniform vec3 haze = vec3(0.115, 0.105, 0.235);
uniform vec3 pale = vec3(0.24, 0.36, 0.50);
uniform float dust = 0.0;
uniform vec3 dusty = vec3(0.24, 0.17, 0.20);
void sky() {
	vec3 d = normalize(EYEDIR);
	float el = asin(clamp(d.y, -1.0, 1.0));
	float az = atan(d.x, -d.z);
	float up = clamp(el / (PI * 0.5), 0.004, 0.997);
	vec3 c = textureLod(cloud, vec2(0.62 + az / TAU + TIME * 0.0004, 1.0 - up), 0.0).rgb;
	float l = dot(c, vec3(0.3, 0.5, 0.2));
	float thick = smoothstep(0.10, 0.55, l);
	vec3 sky_ = mix(vec3(0.007, 0.007, 0.020), vec3(0.062, 0.058, 0.130), pow(l, 1.35) * 1.15);
	vec3 st = textureLod(star, vec2(0.5 + az / TAU, 1.0 - up), 0.0).rgb;
	float sl = dot(st, vec3(0.333));
	sky_ += vec3(0.72, 0.78, 1.0) * smoothstep(0.16, 0.7, sl) * (1.0 - thick * (1.0 - open)) * smoothstep(0.03, 0.4, d.y) * 0.9;
	float north = pow(max(cos(az), 0.0), 2.0);
	vec3 hz = mix(haze, pale, north * 0.85);
	sky_ = mix(sky_, hz * (0.80 + 0.45 * l), exp(-pow(max(d.y, 0.0) / (0.085 + 0.20 * north), 1.4)) * 0.94);
	float near_fire = exp(-pow(az / 0.75, 2.0)) * exp(-max(d.y, 0.0) / 0.30);
	sky_ += fire * flash * near_fire * (0.35 + 0.9 * l);
	sky_ = mix(sky_, dusty * (0.55 + 0.65 * exp(-max(d.y, 0.0) / 0.35)), dust);
	if (d.y < 0.0) {
		sky_ = mix(hz, vec3(0.05, 0.045, 0.08), smoothstep(0.0, 0.15, -d.y));
	}
	COLOR = sky_;
}
"
const MUD := "
shader_type spatial;
// Wet mud. COLOR: r trodden (boots and tanks have been over it), g how much
// water stands in it, b stone showing through on the slopes.
uniform sampler2D soil : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D soil_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D trod : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D trod_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D slow : source_color, repeat_enable, filter_linear_mipmap;
uniform vec3 tint = vec3(0.50, 0.46, 0.56);
uniform float dusty = 0.0;
varying vec3 wp;
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
float grey(vec3 c) { return dot(c, vec3(0.3, 0.55, 0.15)); }
void fragment() {
	vec2 q = wp.xz;
	float a = grey(texture(slow, q / 41.0).rgb);
	float b = grey(texture(slow, q / 9.0 + vec2(0.37, 0.11)).rgb);
	float m = clamp((a - 0.40) * 3.0 + (b - 0.40) * 1.3 + 0.5, 0.0, 1.0);
	vec2 s2 = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) * q;
	vec3 c1 = mix(texture(soil, q / 2.7).rgb, texture(soil, s2 / 4.3).rgb, smoothstep(0.35, 0.65, b));
	vec3 n1 = mix(texture(soil_n, q / 2.7).rgb, texture(soil_n, s2 / 4.3).rgb, smoothstep(0.35, 0.65, b));
	vec3 c2 = texture(trod, q / 3.6).rgb;
	vec3 n2 = texture(trod_n, q / 3.6).rgb;
	float t = clamp(COLOR.r * 1.25 - 0.35 * m, 0.0, 1.0);
	float g = grey(mix(c1, c2, t));
	vec3 c = tint * mix(0.10, 0.62, clamp(g * 1.5, 0.0, 1.0)) * mix(0.72, 1.12, m);
	c = mix(c, vec3(0.21, 0.20, 0.27) * (0.5 + g), COLOR.b * 0.8);
	// (the water finds the low places, as deep as the photo's own dents)
	float deep = COLOR.g * 1.2 - m * 0.75 - g * 0.55;
	float wet = smoothstep(-0.10, 0.16, deep);
	float soft = max(fwidth(deep) * 1.6, 0.0);
	float pool = smoothstep(0.08 - soft, 0.19 + soft, deep) * (1.0 - smoothstep(0.25, 0.6, soft) * 0.6);
	c *= mix(1.0, 0.5, wet);
	// (standing water: what you see in it is the sky)
	c = mix(c, vec3(0.21, 0.195, 0.215), pool);
	ALBEDO = mix(c, vec3(0.30, 0.255, 0.27) * (0.6 + 0.6 * g), dusty * (1.0 - 0.55 * pool));
	NORMAL_MAP = mix(mix(n1, n2, t), vec3(0.5, 0.5, 1.0), pool);
	NORMAL_MAP_DEPTH = mix(1.25, 0.0, pool);
	ROUGHNESS = mix(mix(mix(0.78, 0.36, wet), 0.045, pool), 0.95, dusty * 0.8);
	METALLIC = 0.86 * pool * (1.0 - 0.8 * dusty);
	SPECULAR = mix(0.45, 0.6, pool);
}
"
## Near-black blue steel in big plates, smooth, with the thinnest of seams: what
## everything of General Renn's is made of.
const STEEL := "
shader_type spatial;
uniform sampler2D g : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec3 col = vec3(0.045, 0.055, 0.080);
uniform vec2 plate = vec2(3.6, 1.8);
uniform float rough = 0.34;
uniform float grime = 0.5;
uniform float metal = 0.55;
varying vec3 wp;
varying vec3 wn;
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize(mat3(MODEL_MATRIX) * NORMAL);
}
void fragment() {
	vec3 w = abs(wn);
	vec2 q = w.y > 0.6 ? wp.xz : (w.x > w.z ? wp.zy : wp.xy);
	vec2 s = plate;
	q.x += floor(q.y / s.y) * s.x * 0.5;
	vec2 f = abs(fract(q / s) - 0.5) * s;
	vec2 wd = fwidth(q) + 0.004;
	vec2 e = smoothstep(s * 0.5 - 0.012 - wd, s * 0.5 - 0.012 + wd * 0.2, f);
	float seam = max(e.x, e.y) * clamp(0.05 / max(wd.x, wd.y), 0.0, 1.0);
	float tone = fract(sin(dot(floor(q / s), vec2(12.98, 78.23))) * 43758.5);
	float d = dot(texture(g, q * 0.13).rgb, vec3(0.333));
	ALBEDO = col * (0.85 + 0.3 * tone) * mix(1.0, 0.55 + 0.9 * d, grime) * (1.0 - 0.75 * seam);
	ROUGHNESS = clamp(rough + 0.10 * tone + (d - 0.4) * 0.35 * grime, 0.05, 1.0);
	METALLIC = metal;
	SPECULAR = 0.55;
}
"

## Old planks laid in the mud. UV: metres along the plank, and across it from 0
## to 1. COLOR: r a number of its own for every plank, g how long it is.
const WOOD := "
shader_type spatial;
uniform sampler2D g : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
void fragment() {
	float own = COLOR.r;
	vec2 q = vec2(UV.x * 0.11 + own * 7.3, (UV.y + own * 13.0) * 0.55);
	float a = dot(texture(g, q).rgb, vec3(0.333));
	float b = dot(texture(g, vec2(UV.x * 0.5 + own * 3.0, UV.y * 0.18 + own * 5.0)).rgb, vec3(0.333));
	float grain = smoothstep(0.25, 0.7, a);
	vec3 c = mix(vec3(0.115, 0.092, 0.080), vec3(0.34, 0.285, 0.235), grain) * mix(0.62, 1.15, own);
	// (mud where boots have been, wet in the middle)
	float mud = smoothstep(0.42, 0.62, b + 0.10 * sin(own * 40.0));
	c = mix(c, vec3(0.085, 0.070, 0.080), mud * 0.75);
	// the nails, two at each end
	float ends = min(UV.x, COLOR.g * 4.0 - UV.x);
	vec2 n = vec2(ends - 0.12, abs(UV.y - 0.5) * 0.19 - 0.055);
	c *= mix(0.25, 1.0, smoothstep(0.006, 0.010, length(n)));
	c *= mix(0.35, 1.0, smoothstep(0.0, 0.06, min(UV.y, 1.0 - UV.y)));
	ALBEDO = c;
	ROUGHNESS = mix(0.62, 0.24, mud);
	SPECULAR = 0.5;
}
"

## The big sheets of paint and the ships of these scenes: nine tenths of the time
## a place takes to build goes into unpacking them, one after the other. They are
## asked for all at once, in the background, before anything else is made, and
## whoever needs one takes it from there. (ahead() can be called earlier still,
## while the scene before is running.)
const SKIES := ["res://assets/sky/map_storm.jpg", "res://assets/sky/map_stars.jpg"]
const SHIP_OFF := ["separatist_shuttle_0.jpg", "separatist_shuttle_1.jpg", "separatist_shuttle_2.jpg", "separatist_shuttle_3.jpg", "separatist_shuttle.glb"]
const BANK := ["laat_0.jpg", "laat_1.jpg", "laat_2.jpg", "laat_3.jpg", "laat_4.jpg", "laat_5.jpg", "laat_6.jpg",
	"77_clone_attachments.jpg", "77_armor.jpg", "77_helmet.jpg", "77_body.jpg", "77_strap_armor.jpg", "77_cross_strap.jpg", "77_bandolier.jpg", "77_kama.jpg", "77_pauldron.jpg",
	"77_pilot.jpg", "77_helmet_engineer.jpg", "77_medic_clone_attachments.jpg", "77_medic_armor.jpg", "77_medic_helmet.jpg", "unassigned_bacara_helmet.jpg",
	"face_clone.jpg", "hair.jpg", "helmet_visor.jpg", "jetpack.jpg", "rangefinder.jpg",
	"clone_unassigned.fbx", "clone_unassigned_officer.fbx", "clone_unassigned_engineer.fbx", "clone_unassigned_pilot.fbx", "clone_unassigned_heavy.fbx", "laat.glb"]
static var _asked: Array[String] = []

static func ahead(word := "line") -> void:
	for f: String in SKIES + (SHIP_OFF if word == "yard" else BANK).map(func(n): return "res://assets/models/" + n):
		if not f in _asked and ResourceLoader.exists(f) and not ResourceLoader.has_cached(f) and ResourceLoader.load_threaded_request(f) == OK:
			_asked.append(f)


## The place stands: it holds what it took, and the rest may go.
static func let_go() -> void:
	for f in _asked:
		ResourceLoader.load_threaded_get(f)
	_asked.clear()


static var _wood: ShaderMaterial
static var _steel := {}
static var _mud: ShaderMaterial

var sky_mat: ShaderMaterial
var mud: ShaderMaterial
var hazes: Array[VetHaze] = []
var _hills := FastNoiseLite.new()
var _bumps := FastNoiseLite.new()


func _init() -> void:
	super()
	_hills.seed = 38
	_hills.frequency = 0.016
	_hills.fractal_octaves = 4
	_bumps.seed = 9
	_bumps.frequency = 0.09
	_bumps.fractal_octaves = 3
	wind = Vector3(0.5, 0.0, 0.35)


# ================================================================ sky and light

func night(open := 0.3) -> void:
	sky_mat = ShaderMaterial.new()
	sky_mat.shader = Shader.new()
	sky_mat.shader.code = NIGHT
	sky_mat.set_shader_parameter("cloud", load("res://assets/sky/map_storm.jpg"))
	sky_mat.set_shader_parameter("star", load("res://assets/sky/map_stars.jpg"))
	sky_mat.set_shader_parameter("open", open)
	var s := Sky.new()
	s.sky_material = sky_mat
	s.radiance_size = Sky.RADIANCE_SIZE_128
	s.process_mode = Sky.PROCESS_MODE_QUALITY
	env = Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = s
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("565a92")
	env.ambient_light_energy = 0.36
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = 1.45
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_EXPONENTIAL
	env.fog_light_color = Color("36304f")
	env.fog_density = 0.0030
	env.fog_sky_affect = 0.0
	env.glow_enabled = true
	env.glow_intensity = 0.75
	env.glow_bloom = 0.04
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.10
	env.adjustment_saturation = 1.10
	# What there is of a moon, behind the clouds, over your left shoulder.
	sun.light_color = Color("a8a4ff")
	sun.light_energy = 0.42
	sun.rotation_degrees = Vector3(-38.0, 152.0, 0.0)
	sun.directional_shadow_max_distance = 46.0
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_split_1 = 0.3
	sun.shadow_blur = 1.6


# ================================================================ the ground

func land(x: float, z: float) -> float:
	var y := LOW * smoothstep(-15.0, -58.0, z)
	y += _bumps.get_noise_2d(x, z) * lerpf(0.05, 0.34, smoothstep(11.0, 26.0, maxf(absf(x) * 0.6, absf(z + 1.0))))
	# Ridges behind the gunship and out to the sides, so that the camp lies in a hollow.
	var back := maxf(smoothstep(27.0, 62.0, z), smoothstep(52.0, 120.0, absf(x)) * smoothstep(-90.0, -30.0, z))
	y += back * (4.0 + 11.0 * (_hills.get_noise_2d(x, z) + 0.45))
	return y


## How trodden, how wet, how stony.
func _soil(x: float, z: float) -> Color:
	var camp := 1.0 - smoothstep(10.0, 24.0, Vector2(x * 0.62, z - 1.0).length())
	var y := land(x, z)
	var steep := absf(land(x + 1.0, z) - y) + absf(land(x, z + 1.0) - y)
	return Color(maxf(camp, 0.25 * smoothstep(20.0, 0.0, absf(x))), clampf(0.62 + 0.16 * camp - 0.9 * steep, 0.0, 1.0), smoothstep(0.32, 0.75, steep))


func field() -> void:
	if _mud == null:
		_mud = CineKit.shader_mat(MUD, {"slow": load(GRIME)})
		for e in [["soil", "brown_mud_03"], ["trod", "muddy_tracks"]]:
			_mud.set_shader_parameter(e[0], load("res://assets/ground/%s_albedo.jpg" % e[1]))
			_mud.set_shader_parameter(e[0] + "_n", load("res://assets/ground/%s_normal.jpg" % e[1]))
	mud = _mud
	mud.set_shader_parameter("dusty", 0.0)
	for i in 6:
		for j in 6:
			_tile(-37.5 + j * TILE, -37.5 + i * TILE, TILE, TILE, 10)
	# Further off in big sheets.
	for j in 4:
		_tile(-120.0 + j * 60.0, -127.5, 60.0, 90.0, 18)
	for s in [-1.0, 1.0]:
		_tile(-87.5 if s < 0.0 else 37.5, -37.5, 50.0, 75.0, 16)
		_tile(-187.5 if s < 0.0 else 87.5, -37.5, 100.0, 75.0, 12)
		_tile(-240.0 if s < 0.0 else 120.0, -127.5, 120.0, 90.0, 10)
	_tile(-100.0, 37.5, 200.0, 50.0, 26)


# ================================================================ duckboards

const BIN := 0.04                  ## metres of a walk in one entry of the list of its planks
const SOLE := 0.02                 ## most of a boot is on a plank: then he stands on it
const LIP := 0.17                  ## and as far his toes may be out over a hole

var decks: Array = []              ## [Rect2, how high, from, along, across, how long, [lowest, highest] per BIN]: where you stand on planks
var holes: Array = []              ## Rect2: where one is missing

## (every plank ends where it ends: a boot stood in the ones that stick out)
func lie(x: float, z: float) -> float:
	var p := Vector2(x, z)
	for d in decks:
		if not (d[0] as Rect2).has_point(p):
			continue
		var q: Vector2 = p - (d[2] as Vector2)
		var s := q.dot(d[3])
		var w := q.dot(d[4])
		var ends: PackedFloat32Array = d[6]
		var i := clampi(int(s / BIN), 0, ends.size() / 2 - 1) * 2
		if w > ends[i] - SOLE and w < ends[i + 1] + SOLE and s > -SOLE and s < float(d[5]) + SOLE:
			return d[1]
		for h: Rect2 in holes:
			if h.has_point(p):
				var l: Vector2 = d[3]
				var off := absf((p - h.get_center()).dot(l)) - absf(h.size.dot(l)) * 0.5
				return land(x, z) - 0.05 if off < -LIP else float(d[1])
	return land(x, z)


## A walk of planks from a to b, along x or along z, `wide` metres, its top at
## `top`: every plank a little crooked, on two bearers in the mud.
func duckboards(a: Vector2, b: Vector2, wide := 1.5, top := 0.13) -> void:
	if _wood == null:
		_wood = CineKit.shader_mat(WOOD, {"g": load(GRIME)})
	var along := (b - a).normalized()
	var across := Vector2(-along.y, along.x)
	var lo := a.min(b) - across.abs() * wide * 0.5
	var hi := a.max(b) + across.abs() * wide * 0.5
	var bins := ceili(a.distance_to(b) / BIN)
	var ends := PackedFloat32Array()
	for i in bins:
		ends.append_array([99.0, -99.0])
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var at := 0.09
	var long := a.distance_to(b)
	while at < long - 0.05:
		var w := rng.randf_range(0.165, 0.205)
		var p := a + along * at
		var gone := false
		for h: Rect2 in holes:
			gone = gone or h.grow(-0.04).has_point(p)
		if not gone:
			var turn := Basis(Vector3.UP, atan2(-across.y, across.x) + rng.randf_range(-0.035, 0.035)) * Basis(Vector3.BACK, rng.randf_range(-0.012, 0.012)) * Basis(Vector3.RIGHT, rng.randf_range(-0.03, 0.03))
			var off := rng.randf_range(-0.06, 0.06)
			var size := Vector3(wide + rng.randf_range(-0.04, 0.10), 0.04, w - 0.018)
			_plank(st, Transform3D(turn, Vector3(p.x, top - 0.02, p.y) + turn.x * off), size)
			for i in range(maxi(0, int((at - w * 0.5) / BIN)), mini(bins, int((at + w * 0.5) / BIN) + 1)):
				ends[i * 2] = minf(ends[i * 2], off - size.x * 0.5)
				ends[i * 2 + 1] = maxf(ends[i * 2 + 1], off + size.x * 0.5)
		at += w
	# (a hand's breadth without a plank at the end of a walk is no hole to step into)
	for i in range(maxi(1, bins - int(0.16 / BIN)), bins):
		if ends[i * 2] > ends[i * 2 + 1]:
			ends[i * 2] = ends[i * 2 - 2]
			ends[i * 2 + 1] = ends[i * 2 - 1]
	decks.append([Rect2(lo, hi - lo).grow(0.17), top, a, along, across, long, ends])
	for s in [-1.0, 1.0]:
		var m: Vector2 = (a + b) * 0.5 + across * float(s) * wide * 0.33
		_plank(st, Transform3D(Basis(Vector3.UP, atan2(-along.y, along.x)), Vector3(m.x, top - 0.10, m.y)), Vector3(long, 0.12, 0.09))
	var mesh := MeshInstance3D.new()
	mesh.mesh = st.commit()
	mesh.material_override = _wood
	add_child(mesh)


## A loose plank: its middle, and how it lies.
func plank(at: Transform3D, size: Vector3) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_plank(st, at, size)
	var mesh := MeshInstance3D.new()
	mesh.mesh = st.commit()
	mesh.material_override = _wood
	add_child(mesh)
	return mesh


func _plank(st: SurfaceTool, at: Transform3D, size: Vector3) -> void:
	var h: Vector3 = size * 0.5
	var own := Color(rng.randf(), size.x / 4.0, 0.0)
	for f in 6:
		var n: Vector3 = [Vector3.UP, Vector3.DOWN, Vector3.LEFT, Vector3.RIGHT, Vector3.FORWARD, Vector3.BACK][f]
		var u := Vector3.RIGHT if absf(n.x) < 0.5 else Vector3.BACK
		var v := n.cross(u)
		var c := []
		for k in [[-1, -1], [1, -1], [1, 1], [-1, 1]]:
			c.append((n + u * k[0] + v * k[1]) * h)
		for i in [0, 2, 1, 0, 3, 2]:
			var p: Vector3 = c[i]
			st.set_color(own)
			st.set_normal((at.basis * n).normalized())
			st.set_uv(Vector2(p.x + h.x, p.z / size.z + 0.5) if absf(n.y) > 0.5 else Vector2(p.x + h.x, p.y / size.y + 0.5))
			st.add_vertex(at * p)


func _tile(x0: float, z0: float, wide: float, deep: float, n: int) -> void:
	var dx := wide / n
	var dz := deep / n
	var w := n + 3
	var ys := PackedFloat32Array()
	for i in w:
		for j in w:
			ys.append(land(x0 + (j - 1) * dx, z0 + (i - 1) * dz))
	var vs := PackedVector3Array()
	var ns := PackedVector3Array()
	var cs := PackedColorArray()
	var uv := PackedVector2Array()
	var idx := PackedInt32Array()
	for i in n + 1:
		for j in n + 1:
			var q := (i + 1) * w + j + 1
			var x := x0 + j * dx
			var z := z0 + i * dz
			vs.append(Vector3(x, ys[q], z))
			ns.append(Vector3((ys[q - 1] - ys[q + 1]) / (2.0 * dx), 1.0, (ys[q - w] - ys[q + w]) / (2.0 * dz)).normalized())
			cs.append(_soil(x, z))
			uv.append(Vector2(x, z))
	for i in n:
		for j in n:
			var p := i * (n + 1) + j
			idx.append_array([p, p + 1, p + n + 1, p + 1, p + n + 2, p + n + 1])
	var tg := PackedFloat32Array()
	for i in vs.size():
		tg.append_array([1.0, 0.0, 0.0, 1.0])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = vs
	arr[Mesh.ARRAY_NORMAL] = ns
	arr[Mesh.ARRAY_TANGENT] = tg
	arr[Mesh.ARRAY_COLOR] = cs
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_INDEX] = idx
	var m := MeshInstance3D.new()
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	m.mesh = mesh
	m.material_override = mud
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)


# ================================================================ what grows here, and the mist

## Pale plants that glow, dead trees, stones: out in the field and on the
## ridges, never where `free` says somebody walks.
func wild(r: RandomNumberGenerator, free: Callable, plants := 34) -> void:
	var at := []
	for i in plants * 3:
		if at.size() >= plants:
			break
		var p := Vector2(r.randf_range(-62.0, 62.0), r.randf_range(-70.0, 34.0))
		if not free.call(p):
			continue
		# (they come in little groups)
		for k in r.randi_range(1, 4):
			var q := p + Vector2(r.randfn(), r.randfn()) * 0.9
			at.append(MapLand._stand(on(q.x, q.y, -0.03), r.randf_range(0.35, 1.0), r, 0.12))
	for k in 2:
		MapLand._many(self, MapLand._lantern_mesh(k), MapLand.fungus_mat(0.8), at.filter(func(_a): return true).slice(k * at.size() / 2, (k + 1) * at.size() / 2), false)
	strew("stones", 260, "8880a8", 0.6, 3.0, func() -> Vector2:
		var p := Vector2(r.randf_range(-48.0, 48.0), r.randf_range(-60.0, 34.0))
		return p if free.call(p) else Vector2.INF)


func mist(box: AABB, n: int, size: float, col: Color, thick: float) -> VetHaze:
	var h := VetHaze.make(self, box, n, size, col, thick)
	h.flow = wind
	hazes.append(h)
	return h


# ================================================================ steel and lamps

static func steel(which := "wall") -> ShaderMaterial:
	if not _steel.has(which):
		var p := {"g": load(GRIME)}
		match which:
			"trim":
				p.merge({"col": Vector3(0.085, 0.098, 0.125), "plate": Vector2(2.4, 0.9), "rough": 0.28, "metal": 0.7})
			"gate":
				p.merge({"col": Vector3(0.105, 0.120, 0.150), "plate": Vector2(40.0, 2.1), "rough": 0.30, "metal": 0.6})
			"floor":
				p.merge({"col": Vector3(0.060, 0.068, 0.088), "plate": Vector2(1.6, 1.6), "rough": 0.24, "grime": 0.35, "metal": 0.35})
		_steel[which] = CineKit.shader_mat(STEEL, p)
	return _steel[which]


## One of his thin cold white lamp lines.
static func line_mat(power := 2.2) -> StandardMaterial3D:
	return Models.glow(Color("dbe9ff"), power)


## A lamp of ours: warm.
func warm_lamp(at: Vector3, power := 2.6, reach := 8.0, shadow := false, col := Color("ffc58a")) -> OmniLight3D:
	var l := ShipKit.lamp(self, at, col, power, reach, shadow)
	l.omni_attenuation = 1.1
	return l


## A beam from one point to another, with shadows if it matters.
func beam(at: Vector3, to: Vector3, power: float, wide: float, reach: float, shadow := false, col := Color("ffdcae")) -> SpotLight3D:
	return ShipKit.spot(self, at, to, col, power, wide, reach, shadow)


func tick(dt: float) -> void:
	super(dt)
	for h in hazes:
		h.tick(dt)
