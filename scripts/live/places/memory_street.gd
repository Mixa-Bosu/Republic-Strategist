extends LiveSet
## A memory of the lower levels (story/chip/memory_guard.txt): a deep street in
## the rain, at night, the Guard in red across it, and a crowd that doesn't want
## to go home. The buildings, the signs and the people are this place's own.
## memory_steps.gd is made from the same pieces: the veil, the people, Heap.
##
##   [do skip]            time jumps: the picture tears, and they've moved
##   [do uneasy 0.6]      how restless they are, 0 to 1
##   [do shove]           somebody goes down as he pushes past
##   [do white 1 1.5]     the edges burn white, that much, in so many seconds
##
## Seen through your own eyes only ([view eyes only]). The street runs down -z.
## The people are the ones of the Christophsis chapter (VetFolk), the many of
## them as a FolkCrowd (v0.174).

const HALF := 5.3                      # the middle of the street to the houses
const ALLEY := [-7.6, -10.4]           # the gap between two of them, on the left

## How you see it: soft and doubled towards the edges, the light a little burnt.
const VEIL := "
shader_type canvas_item;
uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_linear;
uniform float t = 0.0;
uniform float soft = 1.0;
uniform float white = 0.0;
uniform float skip = 0.0;
uniform float edge_dark = 0.8;
uniform vec3 warm = vec3(1.0);
float h(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
float n2(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y);
}
void fragment() {
	vec2 uv = SCREEN_UV;
	vec2 c = uv - 0.5;
	float r = length(c * vec2(1.0, 0.86)) * 1.42;
	float e = smoothstep(0.42, 1.02, r);
	uv += c * 0.007 * sin(t * 0.8) * soft;
	uv.x += skip * (h(vec2(floor(uv.y * 26.0), floor(t * 24.0))) - 0.5) * 0.09;
	vec2 px = SCREEN_PIXEL_SIZE;
	float wide = (0.6 + 15.0 * e) * soft + skip * 9.0;
	vec3 s = vec3(0.0);
	float w = 0.0;
	for (int i = 0; i < 12; i++) {
		float a = float(i) * 2.39996;
		float d = sqrt((float(i) + 0.5) / 12.0);
		float k = 1.2 - d;
		s += texture(screen, uv + vec2(cos(a), sin(a)) * d * wide * px * (1.0 / (px.y * 1080.0))).rgb * k;
		w += k;
	}
	s /= w;
	// everything twice, a little apart, towards the edges
	float o = (0.0025 + 0.014 * e) * soft + skip * 0.03;
	vec2 by = vec2(o * (0.85 + 0.15 * sin(t * 0.9)), o * 0.3 * sin(t * 0.55));
	vec3 a1 = texture(screen, uv + by).rgb;
	vec3 a2 = texture(screen, uv - by).rgb;
	vec3 twice = vec3(a1.r, (a1.g + a2.g) * 0.5, a2.b);
	s = mix(s, max(s * 0.72, twice * 0.92), (0.14 + 0.46 * e) * soft);
	// burnt: the bright parts bleach, the dark ones keep their colour
	float l = dot(s, vec3(0.299, 0.587, 0.114));
	s = mix(s, vec3(l), smoothstep(0.55, 1.0, l) * 0.55);
	s = s * warm * (1.0 + 0.28 * smoothstep(0.35, 0.95, l));
	s *= 1.0 - edge_dark * 0.62 * pow(clamp(r - 0.42, 0.0, 1.0), 1.4) * (1.0 - white);
	s += (h(uv * 931.0 + fract(t)) - 0.5) * 0.02 * soft;
	float far = r + 0.16 * (n2(c * 5.0 + t * 0.5) - 0.5) + 0.05 * sin(t * 2.1);
	s = mix(s, vec3(1.0, 0.985, 0.955), smoothstep(1.32 - white * 1.4, 1.75 - white * 1.4, far) * step(0.001, white));
	COLOR = vec4(s, 1.0);
}
"

## Wet asphalt. It gives the signs back: every sign is handed to it, and it
## works out where each would lie in the wet.
const WET := "
shader_type spatial;
uniform sampler2D tex : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D nor : repeat_enable, filter_linear_mipmap_anisotropic, hint_normal;
uniform sampler2D grime : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec3 tint = vec3(0.4);
uniform float scale = 0.3;
uniform float rain = 1.0;
uniform vec4 at[20];             // the middle of a sign, and half its height
uniform vec4 col[20];            // its light, and half its width
uniform int many = 0;
uniform vec3 sky = vec3(0.05, 0.07, 0.13);
uniform float now = 0.0;
varying vec3 wp;
float h1(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
vec2 ring(vec2 p, float size, float seed) {
	vec2 g = p / size;
	vec2 id = floor(g);
	vec2 f = fract(g) - 0.5;
	float s = h1(id + seed);
	float life = fract(now * (0.9 + 0.5 * s) + s * 7.0);
	vec2 mid = (vec2(h1(id + seed + 3.1), h1(id + seed + 7.7)) - 0.5) * 0.5;
	vec2 d = f - mid;
	float r = length(d);
	float wave = sin((r - life * 0.42) * 62.0) * smoothstep(0.09, 0.0, abs(r - life * 0.42)) * (1.0 - life) * (1.0 - life);
	return d / max(r, 0.01) * wave;
}
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 p = wp.xz;
	vec3 a = texture(tex, p * scale).rgb;
	vec3 nm = texture(nor, p * scale).xyz * 2.0 - 1.0;
	float g = dot(texture(grime, p * 0.06).rgb, vec3(0.333));
	float g2 = dot(texture(grime, p * 0.19 + 0.3).rgb, vec3(0.333));
	float pool = smoothstep(0.52, 0.66, g * 0.65 + g2 * 0.5 + 0.03);
	float near = 1.0 / (1.0 + length(VERTEX) * 0.09);
	vec2 rip = (ring(p, 0.42, 0.0) + ring(p + 0.21, 0.29, 5.0) + 0.7 * ring(p * 1.1 + 3.7, 0.61, 9.0)) * rain * near;
	vec3 N = normalize(vec3(nm.x * mix(0.30, 0.02, pool) + rip.x * mix(0.05, 0.16, pool), 1.0, nm.y * mix(0.30, 0.02, pool) + rip.y * mix(0.05, 0.16, pool)));
	vec3 V = normalize((INV_VIEW_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz - wp);
	vec3 R = reflect(-V, N);
	float fres = 0.10 + 0.9 * pow(1.0 - clamp(dot(N, V), 0.0, 1.0), 3.0);
	float rough = mix(0.34, 0.10, pool);
	vec3 back = sky * (0.4 + 0.9 * pow(1.0 - abs(R.y), 2.0));
	float flat_ = max(dot(R.xz, R.xz), 0.0004);
	for (int i = 0; i < many; i++) {
		vec3 to = at[i].xyz - wp;
		float u = dot(to.xz, R.xz) / flat_;
		if (u <= 0.0) continue;
		vec3 q = wp + R * u - at[i].xyz;
		float blur = 0.05 + rough * length(to);
		float hw = col[i].w;
		float side = dot(q.xz, q.xz) / (hw * hw + blur * blur * 0.10);
		float v = max(abs(q.y) - at[i].w, 0.0) / (blur * 1.5);
		back += col[i].rgb * exp(-side) * exp(-v * v) * hw / (hw + blur * 0.32);
	}
	vec3 wet = a * tint * mix(0.5, 0.26, pool);
	ALBEDO = wet;
	EMISSION = back * fres * mix(0.5, 1.0, pool);
	NORMAL = normalize((VIEW_MATRIX * vec4(N, 0.0)).xyz);
	ROUGHNESS = mix(0.42, 0.12, pool);
	SPECULAR = 0.55;
	METALLIC = 0.0;
}
"

## A sign in no language: tubes bent between the points of a small lattice.
const NEON := "
shader_type spatial;
render_mode unshaded;
uniform vec3 glow = vec3(1.0, 0.3, 0.3);
uniform float power = 2.6;
uniform vec2 cells = vec2(1.0, 5.0);
uniform float seed = 0.0;
uniform float bad = 0.0;            // how often a letter drops out
uniform float now = 0.0;
float h(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233)) + seed * 17.0) * 43758.5453); }
float seg(vec2 p, vec2 a, vec2 b) { vec2 q = p - a; vec2 d = b - a; return length(q - d * clamp(dot(q, d) / max(dot(d, d), 0.0001), 0.0, 1.0)); }
void fragment() {
	vec2 g = UV * cells;
	vec2 id = floor(g);
	vec2 f = (fract(g) - 0.5) * 1.34;
	float d = 9.0;
	// four strokes from point to point, a bow, and sometimes a dot
	vec2 was = vec2(floor(h(id + 0.5) * 3.0) - 1.0, floor(h(id + 1.5) * 3.0) - 1.0) * vec2(0.32, 0.40);
	for (int i = 0; i < 4; i++) {
		vec2 k = id + float(i) * 3.7;
		vec2 next = h(k + 2.5) < 0.5 ? vec2((floor(h(k + 3.5) * 3.0) - 1.0) * 0.32, was.y) : vec2(was.x, (floor(h(k + 4.5) * 3.0) - 1.0) * 0.40);
		if (h(k + 8.5) > 0.82) next = -was;
		d = min(d, seg(f, was, next));
		was = next;
	}
	float turn = h(id + 6.0) > 0.5 ? 1.0 : -1.0;
	vec2 b = f - vec2(0.0, 0.18 * turn);
	d = min(d, abs(length(b) - 0.2) + max(0.0, -b.y * turn) * 2.0);
	if (h(id + 9.0) > 0.6) d = min(d, abs(length(f + vec2(0.0, 0.30 * turn)) - 0.045));
	float px = fwidth(g.y) * 1.2;
	float tube = smoothstep(0.052 + px, 0.018, d);
	float core = smoothstep(0.026 + px, 0.0, d);
	float halo = exp(-d * 9.0) * 0.5;
	float on = step(bad * 0.5, h(id + floor(now * 9.0) * 0.37)) * (0.93 + 0.07 * sin(now * 47.0 + seed));
	vec2 e = min(UV, 1.0 - UV);
	float rand = step(min(e.x * cells.x, e.y * cells.y), 0.035);
	vec3 c = glow * (tube * 1.0 + halo) + vec3(1.0) * core * 0.55;
	ALBEDO = c * power * on + glow * rand * power * 0.35 + vec3(0.006, 0.007, 0.01) + glow * 0.02;
}
"

## Rain that goes where the camera goes.
const RAIN := "
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform vec3 room = vec3(16.0, 11.0, 16.0);
uniform vec3 fall = vec3(-0.9, -13.0, 0.6);
uniform vec3 col = vec3(0.55, 0.68, 0.95);
uniform float now = 0.0;
varying float v_a;
varying vec2 v_uv;
void vertex() {
	vec3 eye = (INV_VIEW_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	vec3 home = INSTANCE_CUSTOM.xyz * room;
	float k = 0.8 + 0.4 * INSTANCE_CUSTOM.w;
	vec3 at = mod(home + fall * k * now - eye, room) - room * 0.5 + eye;
	vec3 d = normalize(fall);
	vec3 side = normalize(cross(d, eye - at));
	float long = 0.34 * k;
	vec3 w = at + d * VERTEX.y * long + side * VERTEX.x * 0.0048 * (1.0 + 0.09 * distance(eye, at));
	VERTEX = (inverse(MODEL_MATRIX) * vec4(w, 1.0)).xyz;
	float r = distance(eye, at);
	v_a = smoothstep(0.7, 2.2, r) * smoothstep(8.0, 5.0, r) * step(0.02, at.y) * (0.5 + 0.5 * INSTANCE_CUSTOM.w);
	v_uv = UV;
}
void fragment() { ALBEDO = col * v_a * (1.0 - abs(v_uv.y * 2.0 - 1.0)) * 0.5; }
"

var glass: ShaderMaterial         # the veil
var temper := 0.15
var want_temper := 0.15
var _clocks: Array[ShaderMaterial] = []       # everything that wants to know the time
var _skip := 0.0
var _white := 0.0
var _want_white := 0.0
var _white_in := 1.0
var crowds: Array[FolkCrowd] = []            # all of them
var _crowds: Array = []           # the same people, a moment later
var _crowd_now := 0
var _signs: Array = []            # [middle, half height, half width, colour] for the wet
var _glows: Array = []            # [light, how bright, how unsteady, phase]
var _search: SpotLight3D
var _alley_t := 0.0


# ================================================================ pieces for both memories

## A lot of boxes as one mesh for each material: a whole house is a few draws.
class Heap:
	var by := {}

	func box(size: Vector3, at: Vector3, mat: Material, rot := Vector3.ZERO) -> void:
		if not by.has(mat):
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			by[mat] = st
		var s: SurfaceTool = by[mat]
		var b := Basis.from_euler(rot * PI / 180.0) if rot != Vector3.ZERO else Basis.IDENTITY
		var h := size * 0.5
		for a in 3:
			for k: float in [-1.0, 1.0]:
				var n := Vector3.ZERO
				n[a] = k
				var u := Vector3.ZERO
				var v := Vector3.ZERO
				u[(a + 1) % 3] = 1.0
				v[(a + 2) % 3] = 1.0
				if k < 0.0:
					u = -u
				var c := [n - u - v, n + u - v, n + u + v, n - u + v]
				var uv := [Vector2(0, 1), Vector2(1, 1), Vector2(1, 0), Vector2(0, 0)]
				for i in [0, 2, 1, 0, 3, 2]:
					s.set_normal(b * n)
					s.set_uv(uv[i])
					s.add_vertex(at + b * ((c[i] as Vector3) * h))

	func pipe(a: Vector3, c: Vector3, r: float, mat: Material, seg := 7) -> void:
		if not by.has(mat):
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			by[mat] = st
		var s: SurfaceTool = by[mat]
		var y := (c - a).normalized()
		var x := y.cross(Vector3.RIGHT if absf(y.x) < 0.9 else Vector3.UP).normalized()
		var z := x.cross(y)
		for i in seg:
			var p := x * cos(TAU * i / seg) + z * sin(TAU * i / seg)
			var q := x * cos(TAU * (i + 1) / seg) + z * sin(TAU * (i + 1) / seg)
			for e in [[a, p], [c, q], [c, p], [a, p], [a, q], [c, q]]:
				s.set_normal(e[1])
				s.add_vertex((e[0] as Vector3) + (e[1] as Vector3) * r)

	func lay(up: Node3D, shadow := false) -> void:
		for mat in by:
			var n := MeshInstance3D.new()
			n.mesh = (by[mat] as SurfaceTool).commit()
			n.material_override = mat
			n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			up.add_child(n)


## One of them you can send about ([run runner ...]). who, look: as in VetFolk.
## clean: how much of the street's dust he keeps on him.
func someone(id: String, at: Vector3, yaw: float, who: String, look := 0, dust := 0.12) -> TrooperRig:
	var r := VetFolk.make(self, at, yaw, VetFolk.find(who), look)
	r.name = id.to_pascal_case()
	var m: MeshInstance3D = r.skeleton().get_node("town_mesh")
	var cloth := m.get_surface_override_material(0).duplicate() as ShaderMaterial
	cloth.set_shader_parameter("dust", dust)
	cloth.set_shader_parameter("dust_col", DUST)
	m.set_surface_override_material(0, cloth)
	men[id] = r
	return r


## What the many of them can be doing: at ease, and once they've had enough;
## with one hand full, and with both free.
const CALM := ["gest/idle_neutral", "life/folded", "gest/weight_shift", "life/cold", "act/idle", "gest/idle_sad"]
const CALM_HELD := ["gest/idle_neutral", "gest/weight_shift"]
const HOT := ["gest/angry", "life/arguing", "life/fist_pump", "melee/battlecry", "gest/annoyed_shake"]
const HOT_HELD := ["gest/angry", "gest/annoyed_shake"]
const DUST := Color(0.30, 0.29, 0.28)

## A crowd out of these figures, no two alike next to each other. those: [where, which way (degrees),
## what he holds, temper].
func crowd(those: Array, kinds: Array, paint: Dictionary, simple := 1.0) -> FolkCrowd:
	var c := FolkCrowd.new(rng.randi())
	add_child(c)
	var bag := []
	# (each figure does one thing at ease and one in anger: enough, there are so many figures)
	var does := {}
	for i in kinds.size():
		does[kinds[i]] = [CALM[i % CALM.size()], HOT[i % HOT.size()], CALM_HELD[i % CALM_HELD.size()], HOT_HELD[i % HOT_HELD.size()]]
	var placed := []
	for e in those:
		if bag.size() < kinds.size():
			var more := kinds.duplicate()
			for i in range(more.size() - 1, 0, -1):
				var j := rng.randi_range(0, i)
				var x = more[i]
				more[i] = more[j]
				more[j] = x
			bag = more + bag
		# (the next in the bag who hasn't a twin near here)
		var k := bag.size() - 1
		for i in range(bag.size() - 1, -1, -1):
			if not placed.any(func(p): return p[0] == bag[i] and (p[1] as Vector3).distance_to(e[0]) < 3.2):
				k = i
				break
		var who: String = bag.pop_at(k)
		placed.append([who, e[0]])
		var h := 2 if e[2] != "" else 0
		c.add(who, e[0], e[1], {"holds": e[2], "temper": e[3], "calm": does[who][h], "hot": does[who][h + 1]})
	c.lay(paint, simple)
	crowds.append(c)
	return c


## The veil over the picture. It lies on the place's own picture, under the words.
func _veil(warm: Color, soft := 1.0, edge_dark := 0.8) -> void:
	var over := CanvasLayer.new()
	over.layer = 1
	add_child(over)
	var r := ColorRect.new()
	r.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	glass = CineKit.shader_mat(VEIL, {"warm": Vector3(warm.r, warm.g, warm.b), "soft": soft, "edge_dark": edge_dark})
	r.material = glass
	over.add_child(r)


func _rain(many: int, col := Color(0.55, 0.68, 0.95)) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	var q := QuadMesh.new()
	q.size = Vector2(2, 1)
	mm.mesh = q
	mm.instance_count = many
	for i in many:
		mm.set_instance_transform(i, Transform3D.IDENTITY)
		mm.set_instance_custom_data(i, Color(rng.randf(), rng.randf(), rng.randf(), rng.randf()))
	var n := MultiMeshInstance3D.new()
	n.multimesh = mm
	var m := CineKit.shader_mat(RAIN, {"col": Vector3(col.r, col.g, col.b)})
	n.material_override = m
	_clocks.append(m)
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.custom_aabb = AABB(Vector3(-300, -50, -300), Vector3(600, 200, 600))
	add_child(n)


## Speeders far overhead, in their lanes along the street: [x, height, z, turned, which way].
func _lanes(rows: Array, per := 26, lane := 320.0, size := Vector3(1.9, 0.2, 0.5)) -> void:
	var streak := BoxMesh.new()
	streak.size = size
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = streak
	mm.instance_count = rows.size() * per
	for k in rows.size():
		var e: Array = rows[k]
		for i in per:
			var id := k * per + i
			mm.set_instance_transform(id, Transform3D(Basis(Vector3.UP, float(e[3])), Vector3(float(e[0]), float(e[1]) + rng.randf_range(-0.7, 0.7), float(e[2]))))
			mm.set_instance_custom_data(id, Color(rng.randf(), float(e[4]) * rng.randf_range(13.0, 17.0), 0, 0))
			mm.set_instance_color(id, Color(1.0, 0.9, 0.72) if float(e[4]) > 0.0 else Color(1.0, 0.26, 0.16))
	var n := MultiMeshInstance3D.new()
	n.multimesh = mm
	var m := ShaderMaterial.new()
	m.shader = load("res://scripts/battle/traffic.gdshader")
	m.set_shader_parameter("lane", lane)
	n.material_override = m
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.custom_aabb = AABB(Vector3(-300, 0, -300), Vector3(600, 200, 600))
	add_child(n)


## Towers further off, by the battle's own city kit: [x, z, wide, high, kind].
func _towers(rows: Array, wall: Color, lights: float, sharp := 2.4) -> void:
	var sets := [[], [], [], []]
	for r in rows:
		sets[int(r[4])].append(Transform3D(Basis(Vector3.UP, (rng.randi() % 4) * PI / 2.0).scaled(Vector3(r[2], r[3], r[2])), Vector3(r[0], -0.5, r[1])))
	var m := (MapLand._tower_mat() as ShaderMaterial).duplicate() as ShaderMaterial
	m.set_shader_parameter("wall", Vector3(wall.r, wall.g, wall.b))
	m.set_shader_parameter("lights", lights)
	m.set_shader_parameter("light_n", sharp)
	for k in 4:
		MapLand._many(self, MapLand._tower_mesh(k), m, sets[k], false)


func _glow(at: Vector3, col: Color, power: float, reach: float, bad := 0.0) -> OmniLight3D:
	var l := ShipKit.lamp(self, at, col, power, reach, false)
	l.light_specular = 0.6
	_glows.append([l, power, bad, rng.randf() * 9.0])
	return l


# ================================================================ the street

func build(_args: Array) -> void:
	rng.seed = 41
	env.background_color = Color("131a31")
	env.ambient_light_color = Color("40507c")
	env.ambient_light_energy = 0.62
	env.tonemap_exposure = 1.25
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_EXPONENTIAL
	env.fog_light_color = Color("1d2747")
	env.fog_density = 0.019
	env.fog_sky_affect = 0.0
	env.glow_enabled = true
	env.glow_intensity = 1.0
	env.glow_bloom = 0.08
	rim = 0.55
	rim_col = Color("a9bcff")
	sound = "street_rain"
	sound_db = -11.0
	_neons()
	_houses()
	_ground()
	_overhead()
	_line_across()
	_people()
	_rain(1100)
	_veil(Color(1.05, 0.98, 1.0))
	_plan()


## The signs first: the wet ground has to know where they are.
func _neons() -> void:
	var red := Color("ff3448")
	var teal := Color("2fd8e6")
	var amber := Color("ffab38")
	var pink := Color("f052c4")
	var green := Color("74e87c")
	# [x, y, z, wide, high, colour, out from the wall or across, flaw]
	for e in [
		[-1, 5.4, 0.6, 0.95, 3.6, red, 1, 0.0], [1, 4.7, -2.4, 0.9, 3.4, teal, 1, 0.0], [-1, 3.95, -4.9, 2.7, 0.72, amber, 0, 0.0],
		[1, 6.6, -8.2, 0.95, 4.2, pink, 1, 0.25], [1, 3.7, -11.2, 2.5, 0.7, red, 0, 0.0], [-1, 5.2, -12.4, 0.9, 3.3, teal, 1, 0.0],
		[-1, 7.8, -18.5, 1.1, 4.6, green, 1, 0.0], [1, 5.0, -17.6, 0.95, 3.6, amber, 1, 0.12], [-1, 4.4, -24.0, 2.6, 0.8, pink, 0, 0.0],
		[1, 9.0, -27.0, 1.2, 5.4, teal, 1, 0.0], [-1, 9.6, -34.0, 1.3, 5.6, red, 1, 0.0], [1, 6.2, -38.0, 1.2, 4.2, green, 1, 0.0],
		[0.12, 11.6, -30.4, 4.6, 1.2, pink, 2, 0.0]]:
		_sign(e)


func _sign(e: Array) -> void:
	var side := float(e[0])
	var wide := float(e[3])
	var high := float(e[4])
	var col: Color = e[5]
	var how := int(e[6])
	var x := side * (HALF - 0.62) if how == 1 else (side * (HALF - 0.12) if how == 0 else side)
	var at := Vector3(x, float(e[1]), float(e[2]))
	var hold := Node3D.new()
	hold.position = at
	# a sign that hangs out is turned a little to whoever comes up the street
	hold.rotation_degrees.y = 0.0 if how == 2 else (-side * 16.0 if how == 1 else -side * 78.0)
	add_child(hold)
	var case := worn(Color("0f1217"), 1.0, 0.6, 0.5, 0.4, 0.0)
	box(Vector3(wide + 0.1, high + 0.1, 0.16), Vector3.ZERO, case, hold).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if how == 1:
		for y in [-0.36, 0.36]:
			box(Vector3(0.75, 0.06, 0.06), Vector3(side * (wide * 0.5 + 0.3), high * float(y), 0), case, hold)
	var q := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(wide, high)
	q.mesh = qm
	q.position.z = 0.085
	q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := CineKit.shader_mat(NEON, {"glow": Vector3(col.r, col.g, col.b), "seed": rng.randf() * 50.0, "bad": float(e[7]), "power": 2.5,
		"cells": Vector2(1.0, roundf(high / wide / 0.95)) if high > wide else Vector2(roundf(wide / high / 0.82), 1.0)})
	_clocks.append(m)
	q.material_override = m
	hold.add_child(q)
	var out := hold.basis.z
	if at.z > -32.0:
		_glow(at + out * 1.1 + Vector3(0, -high * 0.12, 0), col, 1.9 if at.z > -14.0 else 2.6, 6.5 if at.z > -14.0 else 9.0, float(e[7]))
	_signs.append([at, high * 0.5, wide * 0.42, col * (2.1 if how == 1 else 1.7)])


## The houses along both sides: a shop below, windows and what people have
## bolted on above. One mesh a material for each, eight metres of street apiece.
func _houses() -> void:
	var skins := [Color("2b3140"), Color("343039"), Color("263139"), Color("38352f"), Color("2a2c38")]
	var trim := worn(Color("171b22"), 1.4, 0.7, 0.55, 0.4, 0.2)
	var pipe := worn(Color("3a3230"), 0.9, 0.9, 0.6, 0.4, 0.2)
	var warm := _pane(Color("ffbf76"), 1.25)
	var pale := _pane(Color("cfe2ff"), 1.0)
	var dim := _pane(Color("d08a48"), 0.42)
	var black := Models.mat(Color("07090d"), 0.5, 0.18)
	var shops := [Color("ff9d4a"), Color("67c8ff"), Color("ffd08a"), Color("ff6a5a"), Color("8fe0c0")]
	for side: float in [-1.0, 1.0]:
		var z := 9.0
		var i := 0
		while z > -44.0:
			var long := rng.randf_range(6.6, 9.4)
			if side < 0.0 and z > float(ALLEY[0]) and z - long < float(ALLEY[0]) + 1.5:
				long = z - float(ALLEY[0])                # (this one ends where the alley begins)
			var h := Heap.new()
			var skin := worn(skins[rng.randi() % skins.size()], 3.4, 0.9, 0.62, 0.1, 0.35)
			var skin2 := worn(skins[rng.randi() % skins.size()].lightened(0.08), 2.2, 0.8, 0.6, 0.15, 0.2)
			var mid := z - long * 0.5
			var tall := rng.randf_range(12.0, 19.0)
			var back := rng.randf_range(0.0, 0.45)
			var x := side * (HALF + 2.0 + back)
			var face := side * (HALF + back)                    # the wall's own line
			h.box(Vector3(4.0, tall, long - 0.12), Vector3(x, tall * 0.5, mid), skin)
			# a plinth, and a band between the storeys that sticks out
			h.box(Vector3(0.3, 0.34, long - 0.1), Vector3(face - side * 0.06, 0.17, mid), trim)
			for y in [3.35, 6.6, 9.9, 13.2]:
				if y < tall:
					h.box(Vector3(0.44, 0.2, long), Vector3(face - side * 0.1, y, mid), trim)
			for e in [z - 0.25, z - long + 0.25]:
				h.box(Vector3(0.5, tall, 0.42), Vector3(face - side * 0.08, tall * 0.5, e), skin2)
			if z < 7.0 and z > -30.0:
				_shop(h, side, face, mid, long, trim, black, shops[(i + (2 if side > 0.0 else 0)) % shops.size()])
			# the windows: rows of small ones with bars of light behind some
			var bays := int((long - 1.4) / 1.18)
			for f in 5:
				var y := 4.5 + f * 1.62
				if y > tall - 0.8:
					break
				for b in bays:
					var wz := mid + (b - (bays - 1) * 0.5) * 1.18
					var lit := rng.randf()
					var m: Material = warm if lit < 0.2 else (pale if lit < 0.29 else (dim if lit < 0.5 else black))
					h.box(Vector3(0.06, 0.82, 0.62), Vector3(face - side * 0.01, y, wz), m)
					h.box(Vector3(0.16, 0.07, 0.76), Vector3(face - side * 0.06, y - 0.46, wz), trim)
					h.box(Vector3(0.1, 0.9, 0.05), Vector3(face - side * 0.04, y, wz), trim)
					if rng.randf() < 0.13:
						h.box(Vector3(0.46, 0.42, 0.6), Vector3(face - side * 0.26, y - 0.72, wz), skin2)
			# pipes up the wall, and a balcony or two
			for k in 3:
				var pz := mid + rng.randf_range(-0.46, 0.46) * long
				h.pipe(Vector3(face - side * 0.16, 0.2, pz), Vector3(face - side * 0.16, tall, pz), rng.randf_range(0.035, 0.085), pipe)
			for k in 2:
				var by := 6.75 + 3.3 * k
				if by < tall - 1.0 and rng.randf() < 0.75:
					var bz := mid + rng.randf_range(-0.2, 0.2) * long
					h.box(Vector3(1.0, 0.1, 2.4), Vector3(face - side * 0.5, by, bz), trim)
					h.box(Vector3(0.05, 0.05, 2.4), Vector3(face - side * 0.98, by + 0.85, bz), trim)
					for r in 9:
						h.box(Vector3(0.03, 0.85, 0.03), Vector3(face - side * 0.98, by + 0.44, bz - 1.15 + r * 0.2875), trim)
			h.lay(self)
			z -= long
			if side < 0.0 and absf(z - float(ALLEY[0])) < 0.2:
				z = ALLEY[1]
			i += 1
	# the alley: steps of light going up between two walls, and steam
	var a := Heap.new()
	var wall := worn(Color("2a3036"), 2.4, 0.9, 0.6, 0.1, 0.3)
	var am := (float(ALLEY[0]) + float(ALLEY[1])) * 0.5
	a.box(Vector3(7.0, 12.0, 0.3), Vector3(-HALF - 3.6, 6.0, float(ALLEY[0]) + 0.05), wall)
	a.box(Vector3(7.0, 12.0, 0.3), Vector3(-HALF - 3.6, 6.0, float(ALLEY[1]) - 0.05), wall)
	a.box(Vector3(0.3, 12.0, 3.4), Vector3(-HALF - 7.4, 6.0, am), wall)
	for k in 6:
		a.pipe(Vector3(-HALF - 0.4 - k * 1.1, 3.0 + 0.5 * (k % 3), float(ALLEY[0])), Vector3(-HALF - 0.4 - k * 1.1, 3.0 + 0.5 * (k % 3), float(ALLEY[1])), 0.06, pipe)
	a.box(Vector3(0.05, 2.1, 1.0), Vector3(-HALF - 7.2, 1.05, am + 0.4), _pane(Color("7fe6d8"), 1.6))
	a.lay(self)
	_glow(Vector3(-HALF - 5.9, 2.2, am + 0.2), Color("7fe6d8"), 3.0, 7.0)
	smoke(Vector3(-HALF - 3.2, 0.5, am), 1.9, Color(0.45, 0.75, 0.78, 0.13), 9, Vector3(0.1, 0.32, 0), Vector3(1.4, 0.3, 0.8), 5.0)


func _pane(col: Color, power: float) -> ShaderMaterial:
	return CineKit.shader_mat(PANE, {"glow": Vector3(col.r, col.g, col.b), "power": power})


## What's at street level: an awning, a lit counter behind shutters, a door.
func _shop(h: Heap, side: float, face: float, mid: float, long: float, trim: Material, black: Material, col: Color) -> void:
	var wide := minf(long - 2.6, 4.2)
	var wz := mid + 0.6
	h.box(Vector3(0.3, 2.45, wide + 0.3), Vector3(face - side * 0.02, 1.55, wz), black)
	h.box(Vector3(0.05, 1.5, wide), Vector3(face - side * 0.19, 1.85, wz), _pane(col.darkened(0.25), 0.5))
	h.box(Vector3(0.5, 0.95, wide + 0.2), Vector3(face - side * 0.16, 0.5, wz), trim)
	h.box(Vector3(0.62, 0.07, wide + 0.34), Vector3(face - side * 0.2, 1.0, wz), trim)
	var n := int(wide / 0.36)
	for i in n + 1:
		h.box(Vector3(0.05, 1.56, 0.05), Vector3(face - side * 0.24, 1.8, wz - wide * 0.5 + i * wide / n), trim)
	for y in [1.55, 2.1]:
		h.box(Vector3(0.04, 0.05, wide), Vector3(face - side * 0.24, y, wz), trim)
	# things that hang in the window, dark against the light
	for i in int(wide * 2.0):
		h.box(Vector3(0.05, rng.randf_range(0.12, 0.42), rng.randf_range(0.08, 0.26)), Vector3(face - side * 0.215, rng.randf_range(1.35, 2.3), wz + rng.randf_range(-0.46, 0.46) * wide), black)
	h.box(Vector3(1.5, 0.06, wide + 0.7), Vector3(face - side * 0.72, 2.92, wz), worn(col.lerp(Color("30333c"), 0.72), 1.1, 0.8, 0.8, 0.0, 0.0), Vector3(0, 0, side * 11.0))
	h.box(Vector3(0.05, 0.16, wide + 0.7), Vector3(face - side * 1.45, 2.71, wz), trim)
	h.box(Vector3(0.12, 2.2, 1.0), Vector3(face - side * 0.02, 1.1, mid - long * 0.5 + 0.95), black)
	h.box(Vector3(0.1, 0.06, 0.9), Vector3(face - side * 0.1, 2.32, mid - long * 0.5 + 0.95), _pane(Color("cfe2ff"), 1.6))
	_glow(Vector3(face - side * 1.15, 1.9, wz), col, 1.55, 5.6)
	_signs.append([Vector3(face - side * 0.2, 1.85, wz), 0.7, wide * 0.36, col * 0.62])


func _ground() -> void:
	var m := CineKit.shader_mat(WET, {"tex": load("res://assets/ground/asphalt_02_albedo.jpg"), "nor": load("res://assets/ground/asphalt_02_normal.jpg"),
		"grime": load(GRIME), "tint": Vector3(0.5, 0.52, 0.6), "sky": Vector3(0.055, 0.075, 0.15), "scale": 0.36})
	_clocks.append(m)
	# (the searchlight behind you lies in it too)
	_signs.append([Vector3(1.6, 5.2, -46.0), 7.0, 2.2, Color(0.55, 0.7, 1.0) * 0.6])
	var at := PackedVector4Array()
	var col := PackedVector4Array()
	_signs.sort_custom(func(a, b): return (a[0] as Vector3).z > (b[0] as Vector3).z)
	for i in 20:
		var e: Array = _signs[i] if i < _signs.size() else [Vector3(0, 90, 0), 0.1, 0.1, Color.BLACK]
		at.append(Vector4(e[0].x, e[0].y, e[0].z, e[1]))
		col.append(Vector4(e[3].r, e[3].g, e[3].b, e[2]))
	m.set_shader_parameter("at", at)
	m.set_shader_parameter("col", col)
	m.set_shader_parameter("many", mini(_signs.size(), 20))
	# in pieces, so each has lamps enough
	for i in 9:
		var p := MeshInstance3D.new()
		var pm := PlaneMesh.new()
		pm.size = Vector2(HALF * 2.0 - 2.2, 7.0)
		p.mesh = pm
		p.position = Vector3(0, 0, 6.5 - i * 7.0)
		p.material_override = m
		p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(p)
		for s: float in [-1.0, 1.0]:
			var w := box(Vector3(1.9, 0.14, 6.98), Vector3(s * (HALF - 0.2), 0.05, 6.5 - i * 7.0), m)
			w.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var fill := MeshInstance3D.new()
	var fm := PlaneMesh.new()
	fm.size = Vector2(80, 260)
	fill.mesh = fm
	fill.position = Vector3(0, -0.02, -100)
	fill.material_override = Models.mat(Color("0a0d14"), 0.1, 0.5)
	add_child(fill)
	# a grating down the middle with steam coming up, and what's been dropped
	var h := Heap.new()
	var iron := worn(Color("1b1f25"), 0.8, 0.8, 0.5, 0.5, 0.0)
	for z in [-6.2, -15.5]:
		h.box(Vector3(1.5, 0.05, 2.0), Vector3(1.9, 0.012, z), Models.mat(Color("030405"), 0.0, 1.0))
		for i in 11:
			h.box(Vector3(1.5, 0.05, 0.05), Vector3(1.9, 0.03, z - 0.95 + i * 0.19), iron)
	for i in 26:
		h.box(Vector3(rng.randf_range(0.06, 0.3), 0.02, rng.randf_range(0.05, 0.2)), Vector3(rng.randf_range(-3.6, 3.6), 0.015, rng.randf_range(-14, 1)), worn(Color("6d675c").darkened(rng.randf() * 0.5), 0.5, 0.6, 0.9, 0.0, 0.0), Vector3(0, rng.randf() * 180, 0))
	h.lay(self)
	smoke(Vector3(1.9, 0.6, -6.2), 1.7, Color(0.62, 0.72, 0.95, 0.12), 9, Vector3(-0.08, 0.5, 0.05), Vector3(0.6, 0.2, 0.8), 4.6)
	smoke(Vector3(1.9, 0.7, -15.5), 2.6, Color(0.85, 0.6, 0.75, 0.13), 9, Vector3(0.05, 0.6, 0), Vector3(0.6, 0.2, 0.8), 5.5)
	smoke(Vector3(-2.0, 1.6, -24.0), 5.5, Color(0.36, 0.44, 0.75, 0.12), 8, Vector3(0.2, 0.1, 0), Vector3(3.5, 1.0, 3.0), 10.0)


## What hangs over a street that never sees the sky.
func _overhead() -> void:
	var h := Heap.new()
	var steel := worn(Color("232935"), 2.2, 0.8, 0.55, 0.4, 0.0)
	var lamp := _pane(Color("ffd9a4"), 2.2)
	for e in [[-20.5, 8.2, 2.6], [-31.5, 12.4, 3.2], [-47.0, 9.4, 3.0], [-62.0, 17.0, 4.0]]:
		var z := float(e[0])
		var y := float(e[1])
		h.box(Vector3(16, 0.5, e[2]), Vector3(0, y, z), steel)
		for s: float in [-1.0, 1.0]:
			h.box(Vector3(16, 0.09, 0.07), Vector3(0, y + 1.3, z + s * float(e[2]) * 0.5), steel)
			for k in 15:
				h.box(Vector3(0.05, 1.1, 0.05), Vector3(-7 + k, y + 0.75, z + s * float(e[2]) * 0.5), steel)
		for k in 7:
			h.box(Vector3(0.75, 0.09, 0.14), Vector3(-6 + k * 2.0, y - 0.29, z + float(e[2]) * 0.44), lamp)
	h.lay(self)
	# cables from wall to wall, sagging
	for e in [[-1.6, 6.6, 7.4], [-6.4, 7.4, 6.9], [-13.0, 8.6, 7.6], [-17.0, 7.2, 8.8]]:
		var z := float(e[0])
		cable([Vector3(-HALF, e[1], z), Vector3(-1.8, float(e[1]) - 0.95, z - 0.4), Vector3(1.6, float(e[2]) - 1.0, z - 0.6), Vector3(HALF, e[2], z - 0.9)], 0.025)
	# the towers these houses are only the feet of, and the ones further down
	var rows := []
	for i in 10:
		for s: float in [-1.0, 1.0]:
			var w := rng.randf_range(10.0, 14.0)
			rows.append([s * (HALF + 2.6 + w * 0.5 + rng.randf_range(0, 1.4)), 10.0 - i * 12.5, w, rng.randf_range(65, 130), [0, 3, 0, 3][rng.randi() % 4]])
	rows.append([7.0, -132.0, 25.0, 150.0, 1])
	rows.append([-14.0, -140.0, 24.0, 120.0, 3])
	_towers(rows, Color("1f2536"), 0.36, 2.0)
	_lanes([[-2.2, 24.0, -60.0, PI / 2.0, 1.0], [2.4, 30.0, -60.0, PI / 2.0, -1.0], [-0.4, 41.0, -60.0, PI / 2.0, 1.0], [3.4, 55.0, -60.0, PI / 2.0, -1.0], [0.0, 34.0, -74.0, 0.0, 1.0], [0.0, 22.0, -98.0, 0.0, -1.0]])


## The Guard's own light behind you, and three low posts with a bar of red
## between them: this far and no further.
func _line_across() -> void:
	_search = ShipKit.spot(self, Vector3(0.9, 5.4, 6.8), Vector3(0.2, 0.4, -7.0), Color("cfdcff"), 3.4, 25.0, 26.0, true)
	_search.light_specular = 0.05
	_search.distance_fade_enabled = false
	_search.spot_attenuation = 0.45
	_search.shadow_blur = 1.4
	var back := ShipKit.spot(self, Vector3(1.6, 8.6, -34.0), Vector3(0, 0, -6.0), Color("8fb4ff"), 9.0, 32.0, 44.0, false)
	back.light_specular = 0.05
	back.spot_attenuation = 0.4
	var h := Heap.new()
	var steel := worn(Color("5b6470"), 0.8, 0.7, 0.45, 0.5, 0.2)
	var red := _pane(Color("ff2a1c"), 2.6)
	for x: float in [-4.1, -1.9, 2.7, 4.2]:
		h.box(Vector3(0.34, 0.06, 0.34), Vector3(x, 0.03, -3.4), steel)
		h.box(Vector3(0.13, 0.95, 0.13), Vector3(x, 0.5, -3.4), steel)
		h.box(Vector3(0.17, 0.05, 0.17), Vector3(x, 0.99, -3.4), red)
	for e in [[-3.0, 2.2], [3.45, 1.5]]:
		for y in [0.55, 0.86]:
			h.box(Vector3(e[1], 0.018, 0.018), Vector3(e[0], y, -3.4), red)
	h.lay(self)
	_glow(Vector3(-3.0, 0.8, -3.2), Color("ff3a28"), 1.3, 3.0)
	_glow(Vector3(3.5, 0.8, -3.2), Color("ff3a28"), 1.1, 2.6)


func _people() -> void:
	var kinds := VetFolk.WHO.map(func(w): return w.id).filter(func(w): return w not in ["per", "docker", "worker4", "worker1"])
	for k in 2:
		var who := []
		var spots := []
		var tries := 0
		while who.size() < (58 if k == 0 else 64) and tries < 4000:
			tries += 1
			var z := -5.0 - pow(rng.randf(), 1.35) * (19.0 if k == 0 else 17.0)
			var x := rng.randf_range(-4.4, 4.4)
			if k == 1:
				z += 0.55
			# (room in front for the ones who move by themselves, and the way to the alley)
			if z > -6.1 and x > -3.4 and x < 1.8 or z > -10.9 and z < -5.4 and x < -1.6 + (z + 5.4) * 0.2:
				continue
			var with: String = ["", "", "umbrella", "", "umbrella"][rng.randi() % 5]
			# (an umbrella wants room round it)
			if spots.any(func(p): return Vector2(p.x, p.y).distance_to(Vector2(x, z)) < (0.92 if with != "" and p.z > 0.0 else 0.66)):
				continue
			spots.append(Vector3(x, z, 1.0 if with != "" else 0.0))
			var far := clampf((-z - 5.0) / 18.0, 0.0, 1.0)
			var yaw := rng.randf_range(-38.0, 38.0)
			if far > 0.72 and rng.randf() < 0.4:
				yaw = rng.randf_range(150.0, 210.0)
			who.append([Vector3(x, 0.12 if absf(x) > HALF - 1.15 else 0.0, z), yaw, with, rng.randf_range(0.0, 0.32) if rng.randf() < 0.35 else 0.0])
		var n := crowd(who, kinds, {"rim_col": Color("8fa8ff"), "rim": 0.55, "dust": 0.1, "dust_col": DUST})
		n.visible = k == 0
		_crowds.append(n)
	# the ones in front, each with his own mind
	someone("runner", Vector3(-1.35, 0, -5.55), 12.0, "youth", 1)
	someone("pushed", Vector3(-2.3, 0, -6.15), 24.0, "docker", 0)
	someone("woman", Vector3(0.55, 0, -5.35), -10.0, "woman", 0)
	someone("loud", Vector3(1.6, 0, -5.0), -24.0, "worker4", 1)
	someone("old", Vector3(-0.35, 0, -6.1), 4.0, "old", 0)
	someone("late", Vector3(2.9, 0, -5.4), -32.0, "worker1", 1)


func _plan() -> void:
	start = "start"
	mark("start", Vector3(0.75, 0, 4.4), 180.0)
	mark("post", Vector3(0.35, 0, -1.0), 180.0)               # where you stand
	mark("step", Vector3(0.1, 0, -2.0), 184.0)                # a step nearer
	mark("beside", Vector3(-1.15, 0, -2.75), 150.0)           # the man beside you
	mark("beside2", Vector3(1.75, 0, -1.7), 200.0)
	mark("left", Vector3(-3.3, 0, -2.5), 160.0)
	mark("right", Vector3(3.2, 0, -2.6), 205.0)
	mark("behind", Vector3(2.6, 0, 2.2), 190.0)
	mark("gap", Vector3(-0.6, 0, -4.4), 200.0)
	mark("step_l", Vector3(-1.0, 0, -2.6), 30.0)              # the same man, a moment later: you see his shoulder
	mark("pushed_by", Vector3(-2.1, 0, -6.6), 200.0)          # past somebody, who goes down
	mark("chase", Vector3(-1.2, 0, -4.6), 200.0)
	mark("chase2", Vector3(-0.2, 0, -4.9), 200.0)
	mark("corner2", Vector3(-2.9, 0, -7.4), -120.0)
	mark("alley", Vector3(-HALF - 1.2, 0, -9.0), -90.0)
	mark("alley2", Vector3(-HALF - 6.4, 0, -9.1), -90.0)
	mark("corner", Vector3(-3.6, 0, -8.3), -110.0)
	camera("over", Vector3(3.6, 3.0, 4.6), Vector3(-0.4, 1.0, -5.5), 56.0)
	solid(Vector3(HALF + 1.0, 1, -18), Vector3(2.0, 2, 56))
	solid(Vector3(-HALF - 1.0, 1, (9.0 + float(ALLEY[0])) * 0.5), Vector3(2.0, 2, 9.0 - float(ALLEY[0])))
	solid(Vector3(-HALF - 1.0, 1, float(ALLEY[1]) - 17.0), Vector3(2.0, 2, 34.0))
	solid(Vector3(0, 1, 7.4), Vector3(12, 2, 1.0))
	for x: float in [-4.1, -1.9, 2.7, 4.2]:
		post(Vector3(x, 0, -3.4), 0.14)
	solid(Vector3(-3.0, 0.5, -3.4), Vector3(2.2, 1, 0.12))
	solid(Vector3(3.45, 0.5, -3.4), Vector3(1.5, 1, 0.12))
	solid(Vector3(1.0, 1, -13.5), Vector3(6.4, 2, 13.0))       # the crowd itself
	floor_at = _floor


func _floor(p: Vector2) -> float:
	return 0.12 if absf(p.x) > HALF - 1.15 and p.x > -HALF - 0.1 else 0.0


# ================================================================ what it does

func cue(what: String, args := []) -> bool:
	match what:
		"skip":
			_skip = 1.0
			if _crowds.size() > 1:
				(_crowds[_crowd_now] as Node3D).visible = false
				_crowd_now = (_crowd_now + 1) % _crowds.size()
				(_crowds[_crowd_now] as Node3D).visible = true
		"uneasy":
			want_temper = float(args[0]) if args.size() > 0 else 0.6
		"shove":
			var stage := get_viewport().get_parent() as LiveStage if is_inside_tree() else null
			if stage != null and stage.men.has("pushed"):
				(stage.men["pushed"] as LiveMan).holds("loco/death_right")       # (off his feet: he only falls)
		"white":
			_want_white = float(args[0]) if args.size() > 0 else 1.0
			_white_in = maxf(0.05, float(args[1]) if args.size() > 1 else 1.5)
		_:
			return false
	return true


func tick(delta: float) -> void:
	super(delta)
	_life(delta)
	if _search != null:
		# (a man holds it, and he looks for faces)
		_search.look_at(Vector3(0.2 + 1.5 * sin(t * 0.37) + 0.5 * sin(t * 0.91), 0.5, -7.2 + 1.0 * sin(t * 0.23)))
	for e in _glows:
		var bad := float(e[2])
		var x := t + float(e[3])
		var k := 0.96 + 0.04 * sin(x * 13.0)
		if bad > 0.0 and fposmod(sin(floorf(x * 9.0) * 12.9) * 4375.5, 1.0) < bad:
			k = 0.25
		(e[0] as Light3D).light_energy = float(e[1]) * k


## The clock everything goes by, the people, the veil.
func _life(delta: float) -> void:
	temper = move_toward(temper, want_temper, delta * 0.5)
	for m in _clocks:
		m.set_shader_parameter("now", t)
		m.set_shader_parameter("temper", temper)
	for c in crowds:
		c.clock(t, temper)
	_skip = move_toward(_skip, 0.0, delta / 0.42)
	_white = move_toward(_white, _want_white, delta / _white_in)
	if glass != null:
		# (with MOTION off nothing in it sways or tears)
		var stage := get_viewport().get_parent() as LiveStage if is_inside_tree() else null
		var moves := stage == null or stage.motion
		glass.set_shader_parameter("t", t if moves else 0.0)
		glass.set_shader_parameter("skip", _skip * _skip if moves else 0.0)
		glass.set_shader_parameter("white", _white)
