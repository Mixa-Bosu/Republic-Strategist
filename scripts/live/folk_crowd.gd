class_name FolkCrowd
extends Node3D
## A crowd of real people (VetFolk, the figures from the Christophsis chapter)
## for the price of a handful. Each figure is drawn as often as he's in the
## crowd, in one go, and the shader moves him: what a clip does with his bones
## is read into a picture once (_learn), and everybody plays it from a moment
## of his own. (v0.174, Casper on the memories: "The people in your flashbacks
## look very AI generated". Before, they were coats made out of rings of points.)
##
##   var c := FolkCrowd.new()
##   add_child(c)                                   # (in the tree first)
##   c.add("hooded", Vector3(1, 0, -6), 12.0, {"calm": "gest/idle_neutral", "hot": "gest/angry", "temper": 0.3, "holds": "umbrella"})
##   c.lay({"rim_col": Color("8fa8ff"), "rim": 0.5})
##   c.clock(t, temper)                             # every frame
##
## calm, hot: his clip, and the one he goes over to as he gets angry (temper is
## his own, clock's comes on top). holds: "umbrella" or "board", in his right
## hand. Whoever has to walk somewhere, or talk, is a VetFolk of his own.

const FRAMES := 32                 # a clip is read this many times
const NEAR := 9.0                  # metres off its middle a part of the crowd is drawn finer
const PATCH := 7.0                 # the crowd is cut into parts this deep, so those far off can be drawn simpler

## What both of his materials get in front of their own work. (Each row of
## `moves` is one moment: three texels a bone, then what he holds, then how
## long the clip is.)
const HEAD := "
uniform sampler2D moves : filter_nearest, repeat_disable;
uniform int bones = 90;
uniform float now = 0.0;
uniform float temper = 0.0;
uniform vec3 rim_col = vec3(0.45, 0.6, 1.0);
uniform float rim = 0.0;
uniform float dark = 1.0;
varying flat float his;
varying flat float suit;
float hash1(float x) { return fract(sin(x * 91.7 + 3.1) * 43758.5453); }
mat4 bone_in(int b, int row) {
	return transpose(mat4(texelFetch(moves, ivec2(b * 3, row), 0), texelFetch(moves, ivec2(b * 3 + 1, row), 0), texelFetch(moves, ivec2(b * 3 + 2, row), 0), vec4(0.0, 0.0, 0.0, 1.0)));
}
// where a clip is just now: two rows, and how far from the one to the other
vec3 moment(float clip, float seed) {
	int first = int(clip + 0.5) * FRAMES;
	float secs = max(texelFetch(moves, ivec2(bones * 3 + 3, first), 0).x, 0.1);
	float u = fract(now * (0.88 + 0.26 * hash1(seed + 0.3)) / secs + seed * 7.0) * float(FRAMES);
	return vec3(float(first) + floor(u), float(first) + mod(floor(u) + 1.0, float(FRAMES)), fract(u));
}
mat4 two(int b, vec3 m) {
	mat4 p = bone_in(b, int(m.x + 0.5));
	mat4 q = bone_in(b, int(m.y + 0.5));
	return p * (1.0 - m.z) + q * m.z;
}
float how_hot(vec4 own) { return smoothstep(0.30, 0.62, own.z + temper * (0.35 + 0.95 * hash1(own.x + 0.7))); }
mat4 folk_at(uvec4 b, vec4 w, vec4 own) {
	float hot = how_hot(own);
	float calm = mod(own.y, 16.0);
	float wild = floor(own.y / 16.0);
	mat4 all = mat4(0.0);
	if (hot < 0.999) {
		vec3 m = moment(calm, own.x);
		all += (two(int(b.x), m) * w.x + two(int(b.y), m) * w.y + two(int(b.z), m) * w.z + two(int(b.w), m) * w.w) * (1.0 - hot);
	}
	if (hot > 0.001) {
		vec3 m = moment(wild, own.x);
		all += (two(int(b.x), m) * w.x + two(int(b.y), m) * w.y + two(int(b.z), m) * w.z + two(int(b.w), m) * w.w) * hot;
	}
	return all;
}
"
const MOVE := "
	{
		mat4 m = folk_at(BONE_INDICES, BONE_WEIGHTS, INSTANCE_CUSTOM);
		VERTEX = (m * vec4(VERTEX, 1.0)).xyz;
		NORMAL = normalize(mat3(m) * NORMAL);
		TANGENT = normalize(mat3(m) * TANGENT);
		BINORMAL = normalize(mat3(m) * BINORMAL);
		his = INSTANCE_CUSTOM.x;
		suit = INSTANCE_CUSTOM.w;
	}
"
## Their colours: no two of the same make in the very same cloth.
const DYE := "
vec3 dyed(vec3 c, float piece) {
	float a = hash1(his * 3.1 + piece * 0.37);
	float b = hash1(his * 5.3 + piece * 0.61 + 0.2);
	c = mix(vec3(dot(c, vec3(0.3, 0.55, 0.15))), c, 0.5 + 1.5 * a);
	c *= mix(vec3(1.22, 0.98, 0.78), vec3(0.80, 1.0, 1.24), hash1(his * 7.7 + piece * 0.2));
	return c * (0.45 + 0.95 * b);
}
"
const EDGE := "
	{
		float f = pow(1.0 - clamp(abs(dot(normalize(NORMAL), VIEW)), 0.0, 1.0), 2.6);
		EMISSION = rim_col * rim * f * (0.25 + 0.75 * clamp((mat3(INV_VIEW_MATRIX) * normalize(NORMAL)).y * 0.7 + 0.4, 0.0, 1.0)) * 0.3;
	}
"
## An umbrella, or a board on a stick, held upright in his right hand.
const THING := "
void vertex() {
	float hot = how_hot(INSTANCE_CUSTOM);
	mat4 m = two(bones, moment(mod(INSTANCE_CUSTOM.y, 16.0), INSTANCE_CUSTOM.x)) * (1.0 - hot) + two(bones, moment(floor(INSTANCE_CUSTOM.y / 16.0), INSTANCE_CUSTOM.x)) * hot;
	VERTEX = (m * vec4(VERTEX, 1.0)).xyz;
	NORMAL = normalize(mat3(m) * NORMAL);
	his = INSTANCE_CUSTOM.x;
	suit = 0.0;
	at = UV;
	what = COLOR.r;
}
float h2(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7)) + his * 9.0) * 43758.5453); }
float n2(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h2(i), h2(i + vec2(1, 0)), f.x), mix(h2(i + vec2(0, 1)), h2(i + vec2(1, 1)), f.x), f.y); }
void fragment() {
	float u = hash1(his + 0.77);
	vec3 cloth = u < 0.34 ? vec3(0.06, 0.07, 0.09) : (u < 0.56 ? vec3(0.27, 0.055, 0.07) : (u < 0.78 ? vec3(0.05, 0.18, 0.23) : vec3(0.28, 0.20, 0.07)));
	vec3 c = vec3(0.09, 0.08, 0.075);
	float r = 0.4;
	if (what > 0.75) {
		// the cloth between two ribs, darker along the seams
		c = cloth * (0.72 + 0.5 * n2(at * vec2(26.0, 9.0))) * mix(0.6, 1.0, smoothstep(0.0, 0.10, min(fract(at.x * 8.0), 1.0 - fract(at.x * 8.0))));
		if (!FRONT_FACING) c *= 0.55;
		r = 0.32;
	} else if (what > 0.4) {
		// what they want, without a word you could read: struck out, three demands, one big arrow, a sun
		c = mix(vec3(0.42, 0.40, 0.36), cloth * 3.0 + 0.05, step(0.5, hash1(his + 0.4)));
		vec2 q = (at - 0.5) * vec2(2.9, 2.1) + 0.06 * (n2(at * 9.0) - 0.5);
		float w = 0.16 + 0.05 * n2(at * 31.0);
		float kind = floor(hash1(his + 0.13) * 4.0);
		float ink = 0.0;
		if (kind < 0.5) ink = max(smoothstep(w, w * 0.7, abs(length(q) - 0.68)), smoothstep(w, w * 0.7, abs(q.x + q.y) * 0.707) * step(length(q), 0.7));
		else if (kind < 1.5) for (int i = 0; i < 3; i++) ink = max(ink, smoothstep(0.15, 0.10, abs(q.y - 0.55 + 0.55 * float(i))) * step(-1.1, q.x) * step(q.x, 1.1 - 0.9 * hash1(his + float(i))) * step(0.16, fract(q.x * 3.1 + 5.0 * hash1(his + float(i) * 2.0))));
		else if (kind < 2.5) ink = max(smoothstep(w, w * 0.7, abs(abs(q.x) + q.y - 0.55) * 0.707) * step(-0.15, q.y), smoothstep(w, w * 0.7, abs(q.x)) * step(-0.8, q.y) * step(q.y, 0.5));
		else ink = max(smoothstep(0.40, 0.34, length(q)), smoothstep(0.35, 0.6, cos(atan(q.y, q.x) * 8.0)) * step(0.5, length(q)) * step(length(q), 0.88));
		c = mix(c, vec3(0.05, 0.03, 0.03), ink * 0.9) * (0.6 + 0.4 * n2(at * vec2(16.0, 9.0)) + 0.12 * n2(at * 60.0));
		r = 0.85;
	}
	ALBEDO = c * dark;
	ROUGHNESS = r;
	SPECULAR = 0.45;
	if (what > 0.4) RIM
}
"

var _who := []                     # {who, at, yaw, calm, hot, temper, holds, tall, look, seed}
var _mats: Array[ShaderMaterial] = []
var _rng := RandomNumberGenerator.new()
static var _known := {}            # figure + the clips he knows -> [Texture2D, clip -> its number, bones]
static var _shaders := {}
static var _things := {}


func _init(seeded := 7) -> void:
	_rng.seed = seeded


## One of them more. who: a name out of VetFolk.WHO.
func add(who: String, at: Vector3, yaw: float, how := {}) -> void:
	var e := {"who": who, "at": at, "yaw": yaw, "calm": "gest/idle_neutral", "hot": "gest/angry", "temper": 0.0, "holds": "", "tall": _rng.randf_range(0.965, 1.04),
		"look": _rng.randi() % VetFolk.looks(VetFolk.find(who)), "seed": _rng.randf()}
	e.merge(how, true)
	_who.append(e)


## Everybody is in: build them. paint: rim_col, rim, dark, dust (all optional).
## simple: 1 draws them as fine as any model, less makes do with fewer points.
func lay(paint := {}, simple := 1.0) -> void:
	var groups := {}
	for e in _who:
		var g := [e.who, floori(-(e.at as Vector3).z / PATCH)]
		if not groups.has(g):
			groups[g] = []
		groups[g].append(e)
	# (what each figure has to know: everybody's clips, his own hands full or not)
	var clips := {}
	for e in _who:
		var c: Array = clips.get(e.who, [])
		for k in [[e.calm, e.holds], [e.hot, e.holds]]:
			if not c.has(k):
				c.append(k)
		clips[e.who] = c
	var paints := {}
	for g in groups:
		var who: String = g[0]
		var known := _learn(who, clips[who])
		if not paints.has(who):
			paints[who] = _paint(who, known, paint)
		_draw_these(who, groups[g], known, paints[who], simple)


func clock(t: float, temper := 0.0) -> void:
	for m in _mats:
		m.set_shader_parameter("now", t)
		m.set_shader_parameter("temper", temper)


func _draw_these(who: String, those: Array, known: Array, paint: Array, simple: float) -> void:
	var sample: Node3D = VetFolk.body_of(who)
	var mi: MeshInstance3D = sample.get_node("Skeleton3D/town_mesh")
	# (his model is a hundredth of a man. The node is as much too big as he is
	# too small, or he'd always be drawn in his simplest shape.)
	var k := (sample.get_node("Skeleton3D") as Node3D).transform.basis.get_scale().x
	var box := AABB((those[0].at as Vector3), Vector3.ZERO)
	for e in those:
		box = box.expand(e.at)
	box = box.grow(1.2)
	box.size.y += 1.6
	_many(mi.mesh, those, known, k, box, simple, [[0, paint[0]], [1, paint[1]]])
	sample.free()
	for thing in ["umbrella", "board"]:
		var with := those.filter(func(e): return e.holds == thing)
		if not with.is_empty():
			_many(_thing(thing), with, known, 1.0, box, 1.0, [[0, paint[2]]])


func _many(mesh: Mesh, those: Array, known: Array, k: float, box: AABB, simple: float, mats: Array) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true               # (without them every colour of the mesh is black)
	mm.use_custom_data = true
	mm.mesh = _dressed(mesh, mats)
	mm.instance_count = those.size()
	for i in those.size():
		var e: Dictionary = those[i]
		var b := Basis(Vector3.UP, deg_to_rad(float(e.yaw))).scaled(Vector3.ONE * float(e.tall) / k)
		mm.set_instance_transform(i, Transform3D(b, (e.at as Vector3) / k))
		mm.set_instance_color(i, Color.WHITE)
		mm.set_instance_custom_data(i, Color(float(e.seed), float(known[1][[e.calm, e.holds]]) + 16.0 * float(known[1][[e.hot, e.holds]]), float(e.temper), float(e.look)))
	var n := MultiMeshInstance3D.new()
	n.multimesh = mm
	n.scale = Vector3.ONE * k
	n.custom_aabb = AABB(box.position / k, box.size / k)
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.lod_bias = simple
	n.layers = 1 | LiveStage.MEN_LAYER      # (the light that picks out the men picks them out too)
	add_child(n)


## (a multimesh has one material for all of its mesh: so the mesh is a copy with his on it)
static func _dressed(mesh: Mesh, mats: Array) -> Mesh:
	var m := mesh.duplicate() as ArrayMesh
	for e in mats:
		if int(e[0]) < m.get_surface_count():
			m.surface_set_material(e[0], e[1])
	return m


# ---------------------------------------------------------------- his paint

func _paint(who: String, known: Array, how: Dictionary) -> Array:
	var w: Dictionary = VetFolk.WHO[VetFolk.find(who)]
	var out := []
	for what in ["cloth", "face", "thing"]:
		var m := ShaderMaterial.new()
		m.shader = _shader(what)
		m.set_shader_parameter("moves", known[0])
		m.set_shader_parameter("bones", known[2])
		for p in ["rim_col", "rim", "dark"]:
			if how.has(p):
				m.set_shader_parameter(p, how[p])
		out.append(m)
		_mats.append(m)
	VetFolk.paint_on(out[0], w, -1)
	VetFolk.face_on(out[1], w)
	if how.has("dust"):
		out[0].set_shader_parameter("dust", float(how.dust))
	if how.has("dust_col"):
		out[0].set_shader_parameter("dust_col", how.dust_col)
	return out


## The paint VetFolk uses, with the crowd's own bones and colours put in.
static func _shader(what: String) -> Shader:
	if _shaders.has(what):
		return _shaders[what]
	var s := Shader.new()
	var head := HEAD.replace("FRAMES", str(FRAMES))
	if what == "thing":
		s.code = "shader_type spatial;\nrender_mode cull_disabled;\nvarying vec2 at;\nvarying flat float what;\n" + head + THING.replace("RIM\n", EDGE + "\n")
	else:
		var code: String = (load(VetFolk.AT % (what + ".gdshader")) as Shader).code
		code = code.replace("void vertex() {", head + (DYE if what == "cloth" else "") + "void vertex() {" + MOVE)
		code = code.replace("void fragment() {", "void fragment() {" + EDGE)
		code = code.replace("uniform vec3 pal[12]", "uniform vec3 pal[24]")
		code = code.replace("vec3 base = pal[int(zone + 0.5)];", "vec3 base = dyed(pal[int(zone + 0.5) + 12 * int(suit + 0.5)], zone);")
		code = code.replace("ALBEDO = c;", "ALBEDO = c * dark;").replace("ALBEDO = c * mix(1.0, 0.82, eye);", "ALBEDO = c * mix(1.0, 0.82, eye) * dark;")
		s.code = code
	_shaders[what] = s
	return s


# ---------------------------------------------------------------- what he can do

## Every clip out of `clips` ([clip, what he holds]) on this figure's own
## bones, as a picture: [the picture, clip -> which one it is, how many bones].
func _learn(who: String, clips: Array) -> Array:
	var key := who + str(clips)
	if _known.has(key):
		return _known[key]
	var r := VetFolk.make(self, Vector3.ZERO, 0.0, VetFolk.find(who), 0)
	r.global_transform = Transform3D.IDENTITY
	r.hinged = {"r": true}
	var sk := r.skeleton()
	var mi: MeshInstance3D = sk.get_node("town_mesh")
	var skin := mi.skin
	var n := skin.get_bind_count()
	var binds := []
	for i in n:
		var b := skin.get_bind_bone(i)
		if b < 0:
			b = sk.find_bone(skin.get_bind_name(i))
		binds.append([b, skin.get_bind_pose(i)])
	var wide := (n + 1) * 3 + 1
	var data := PackedFloat32Array()
	data.resize(wide * 4 * FRAMES * clips.size())
	var up := sk.global_transform
	var face := VetFolk.face(r)
	var at := 0
	var number := {}
	for c in clips.size():
		var clip: String = clips[c][0]
		number[clips[c]] = c
		r._player.play(clip, 0.0)
		var secs := r._player.current_animation_length
		for f in FRAMES:
			r._player.seek(secs * f / FRAMES, true)
			var held := Transform3D.IDENTITY
			if clips[c][1] != "":
				held = _holds(r, clips[c][1])
			face._limbs(sk)
			for b in binds:
				var m: Transform3D = up * sk.get_bone_global_pose(b[0]) * (b[1] as Transform3D)
				at = _row(data, at, m)
			at = _row(data, at, held)
			data[at] = secs
			at += 4
	r.free()
	var img := Image.create_from_data(wide, FRAMES * clips.size(), false, Image.FORMAT_RGBAF, data.to_byte_array())
	_known[key] = [ImageTexture.create_from_image(img), number, n]
	return _known[key]


static func _row(data: PackedFloat32Array, at: int, m: Transform3D) -> int:
	var b := m.basis
	var o := m.origin
	data[at] = b.x.x
	data[at + 1] = b.y.x
	data[at + 2] = b.z.x
	data[at + 3] = o.x
	data[at + 4] = b.x.y
	data[at + 5] = b.y.y
	data[at + 6] = b.z.y
	data[at + 7] = o.y
	data[at + 8] = b.x.z
	data[at + 9] = b.y.z
	data[at + 10] = b.z.z
	data[at + 11] = o.z
	return at + 12


## His right hand round the stick, whatever the rest of him is doing: where the
## thing is then (its own origin is his fist, its stick goes up +y).
static func _holds(r: TrooperRig, thing: String) -> Transform3D:
	var ch := r.chest()
	var mid := ch.origin
	var size := r._height / 1.83
	var fist := Vector3(mid.x - 0.17 * size, mid.y - (0.10 if thing == "umbrella" else 0.02) * size, mid.z + 0.27 * size)
	r.lay_hand("r", fist, Vector3(0.75, 0.10, 0.65).normalized(), Vector3(0.65, 0.0, -0.75).normalized(), Vector3(-0.55, -0.85, -0.1), 1.0)
	var palm := r.palm_point("r")
	var lean := Basis(Vector3.BACK, -0.10) * Basis(Vector3.RIGHT, -0.06)
	return Transform3D(lean, palm + Vector3(0.02, 0.0, -0.015))


# ---------------------------------------------------------------- what he holds

## COLOR.r says which part: 0 a stick, 0.5 the board, 1 the cloth.
static func _thing(called: String) -> ArrayMesh:
	if _things.has(called):
		return _things[called]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var stick := func(from: float, to: float, r: float) -> void:
		st.set_color(Color(0, 0, 0))
		st.set_uv(Vector2.ZERO)
		for i in 6:
			var a := Vector3(sin(TAU * i / 6.0), 0, cos(TAU * i / 6.0))
			var b := Vector3(sin(TAU * (i + 1) / 6.0), 0, cos(TAU * (i + 1) / 6.0))
			for q in [[a, from], [b, from], [b, to], [a, from], [b, to], [a, to]]:
				st.set_normal(q[0])
				st.add_vertex((q[0] as Vector3) * r + Vector3(0, q[1], 0))
	if called == "umbrella":
		stick.call(-0.16, 0.98, 0.009)
		stick.call(-0.20, -0.08, 0.016)
		# eight ribs, the cloth hanging a little between them
		var rings := [[0.012, 0.985], [0.16, 0.955], [0.30, 0.895], [0.42, 0.81], [0.515, 0.70]]
		for j in 8:
			for i in rings.size() - 1:
				for s in 4:
					var p := func(e: Array, u: float) -> Vector3:
						var a := TAU * (j + u) / 8.0
						var sag := sin(PI * u)
						return Vector3(sin(a) * e[0] * (1.0 - 0.055 * sag), float(e[1]) + 0.012 * sag * float(e[0]) / 0.5, cos(a) * e[0] * (1.0 - 0.055 * sag))
					var c := [p.call(rings[i], s / 4.0), p.call(rings[i + 1], s / 4.0), p.call(rings[i + 1], (s + 1) / 4.0), p.call(rings[i], (s + 1) / 4.0)]
					var uv := [Vector2((j + s / 4.0) / 8.0, i / 4.0), Vector2((j + s / 4.0) / 8.0, (i + 1) / 4.0), Vector2((j + (s + 1) / 4.0) / 8.0, (i + 1) / 4.0), Vector2((j + (s + 1) / 4.0) / 8.0, i / 4.0)]
					var nor := ((c[1] as Vector3) - (c[0] as Vector3)).cross((c[2] as Vector3) - (c[0] as Vector3)).normalized()
					if nor.y < 0.0:
						nor = -nor
					st.set_color(Color(1, 0, 0))
					st.set_normal(nor)
					for v in [0, 1, 2, 0, 2, 3]:
						st.set_uv(uv[v])
						st.add_vertex(c[v])
			# the rib itself, under the cloth
			var a := TAU * j / 8.0
			var way := Vector3(sin(a), 0, cos(a))
			var side := Vector3(cos(a), 0, -sin(a)) * 0.004
			st.set_color(Color(0, 0, 0))
			st.set_normal(Vector3.DOWN)
			var from := way * 0.02 + Vector3(0, 0.70, 0)
			var to := way * 0.29 + Vector3(0, 0.885, 0)
			for v in [from - side, to - side, to + side, from - side, to + side, from + side]:
				st.set_uv(Vector2.ZERO)
				st.add_vertex(v)
	else:
		stick.call(-0.35, 1.06, 0.013)
		st.set_color(Color(0.5, 0, 0))
		var q := [Vector3(-0.36, 0.62, 0), Vector3(0.33, 0.59, 0), Vector3(0.32, 1.04, 0), Vector3(-0.35, 1.07, 0)]
		var uv := [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]
		for z: float in [0.022, 0.012]:
			st.set_normal(Vector3(0, 0, 1 if z > 0.015 else -1))
			for v in ([0, 1, 2, 0, 2, 3] if z > 0.015 else [0, 2, 1, 0, 3, 2]):
				st.set_uv(uv[v] if z > 0.015 else Vector2(1.0, -3.0))
				st.add_vertex((q[v] as Vector3) + Vector3(0, 0, z))
	_things[called] = st.commit()
	return _things[called]
