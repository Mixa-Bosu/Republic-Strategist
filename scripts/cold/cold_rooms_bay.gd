class_name ColdBay
extends RefCounted
## The loading bay before Cold Store Nine: a black, ribbed, roofed bay set
## back into his wall, 11 m wide and 15 m deep, open to the night at its far
## end. At its back the loading door: two leaves of brushed steel in a deep
## frame, three bolts across the middle, five lamps over it. Red while it is
## locked; one after another they go white, the bolts draw, the leaves part
## (ColdHall moves them), and light and cold fall out. In is +z, as in ColdHall:
## the bay lies at z below 0.
##
## The lamps up in the roof that wash the wall and the door, and those on the
## men's blasters, are worked out in the paint of the bay (LAMPS), not by the
## renderer: a mesh gets eight lamps of a kind, and there are nine of you. So
## the roof's lamps fall on nothing but the bay, and the men stand dark before it.
##
##   bay.build(steel)       steel: ColdRooms.Steel of the hall
##   bay.unlock(k)          0 locked, 1 the lamps are white and the bolts are out
##   bay.tick(dt, open)     open: how far the leaves are, 0 to 1
##   bay.lit_by(lamps)      every frame: the men's GunLamps

const HALF := 5.5                ## half its width, metres
const DEEP := 15.0
const HIGH := 6.8
const OUT := 0.46                ## the frame stands out from the wall so far
const LAYER := 1 << 10           ## what the bay is drawn on: the hall's lamps leave it out
const RED := Color("ff4a22")
const ROWS := 6
const ROW := 0.62               ## from one panel of the door to the next, metres
const BOLTS := [0.62 + ROW * 0.5, 0.62 + ROW * 2.5, 0.62 + ROW * 4.5]

## Lamps in the paint: place and reach, way and the cosine of half the cone,
## colour. p, n in the world.
const LAMPS := "
uniform vec4 lamp_at[5];
uniform vec4 lamp_way[5];
uniform vec3 lamp_col[5];
uniform float lamps = 1.0;
vec3 washed(vec3 p, vec3 n, vec3 v, float hard, out vec3 spec) {
	vec3 sum = vec3(0.0);
	spec = vec3(0.0);
	for (int i = 0; i < 5; i++) {
		vec3 to = lamp_at[i].xyz - p;
		float d = length(to);
		to /= max(d, 0.001);
		float c = dot(-to, lamp_way[i].xyz);
		if (c <= lamp_way[i].w || d >= lamp_at[i].w) { continue; }
		float in_ = smoothstep(lamp_way[i].w, mix(lamp_way[i].w, 1.0, 0.75), c);
		float far = clamp(1.0 - d / lamp_at[i].w, 0.0, 1.0);
		vec3 l = lamp_col[i] * (in_ * far * far);
		sum += l * max(dot(n, to), 0.0);
		spec += l * pow(max(dot(n, normalize(to - v)), 0.0), hard);
	}
	spec *= lamps;
	return sum * lamps;
}
// The lamps on the men's blasters: place and how bright, way and the cosine of
// half the cone. A round pool with a clear edge, on whatever they point at.
uniform int guns = 0;
uniform vec4 gun_at[9];
uniform vec4 gun_way[9];
uniform float pool = 2.4;
vec3 pools(vec3 p, vec3 n) {
	float sum = 0.0;
	for (int i = 0; i < guns; i++) {
		vec3 to = gun_at[i].xyz - p;
		float d = length(to);
		to /= max(d, 0.001);
		float c = dot(-to, gun_way[i].xyz);
		float w = gun_way[i].w;
		if (c <= w) { continue; }
		float in_ = smoothstep(w, mix(w, 1.0, 0.26), c) * (0.66 + 0.34 * smoothstep(w, 1.0, c));
		float nl = max(dot(n, to), 0.0);
		sum += gun_at[i].w * in_ * mix(nl, 1.0, 0.35) * smoothstep(0.0, 0.06, nl) * smoothstep(12.0, 4.0, d) * smoothstep(-0.3, 2.6, d) / (0.55 + 0.45 * d);
	}
	return vec3(0.90, 0.94, 1.0) * sum * pool;
}
// what comes from the renderer's own lamps (the row over the door, the card)
uniform float gain = 1.6;
void light() {
	float nl = clamp(dot(NORMAL, LIGHT), 0.0, 1.0);
	DIFFUSE_LIGHT += nl * ATTENUATION * LIGHT_COLOR / PI * gain;
	float k = mix(8.0, 160.0, 1.0 - ROUGHNESS);
	SPECULAR_LIGHT += pow(clamp(dot(NORMAL, normalize(LIGHT + VIEW)), 0.0, 1.0), k) * (k + 8.0) * 0.0009 * SPECULAR_AMOUNT * nl * ATTENUATION * LIGHT_COLOR;
}
"

## The steel of the bay. `brush` 1: brushed along its length, as the door is.
const STEEL := "
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform vec3 col = vec3(0.05);
uniform float rough = 0.45;
uniform float metal = 0.3;
uniform float gloss = 40.0;
uniform float shine = 0.5;
uniform float dirt = 0.6;
uniform float brush = 0.0;
uniform float along = 0.0;
uniform sampler2D grime : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
varying vec3 wp;
varying vec3 wn;
varying vec3 lp;
" + LAMPS + "
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	lp = VERTEX;
	wn = normalize(mat3(MODEL_MATRIX) * NORMAL);
}
void fragment() {
	vec3 n = normalize(wn);
	vec3 a = abs(n);
	vec3 s = along > 0.5 ? lp : wp;
	vec2 q = a.y > 0.6 ? s.xz : (a.x > a.z ? s.zy : s.xy);
	float m = texture(grime, q * 0.17 + 0.31).g;
	float f = texture(grime, q * 0.83).r;
	float lines = texture(grime, vec2(q.x * 0.10, q.y * 7.0)).g;
	float t = 1.0 + dirt * ((m - 0.45) * 1.1 + (f - 0.45) * 0.45) + brush * (lines - 0.45) * 0.9;
	ALBEDO = col * max(t, 0.12);
	METALLIC = metal;
	SPECULAR = 0.5;
	ROUGHNESS = clamp(rough + (f - 0.4) * 0.25, 0.14, 1.0);
	vec3 v = normalize(wp - CAMERA_POSITION_WORLD);
	vec3 bump = n;
	bump += vec3(0.0, (lines - 0.45) * 0.16 * brush, 0.0);
	vec3 g;
	vec3 l = washed(wp, normalize(bump), v, gloss, g);
	EMISSION = ALBEDO * (l + pools(wp, n)) + g * shine * (0.6 + 0.8 * f) * mix(vec3(1.0), col * 6.0, metal);
}
"

## The floor: plates, wet here and there, his trolleys' two rails, a painted
## line that leads to the door. It shows the door, softer the further off it is.
const FLOOR := "
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform vec3 col = vec3(0.20, 0.22, 0.27);
uniform vec3 paint = vec3(0.62, 0.40, 0.17);
uniform vec2 door = vec2(1.95, 4.35);
uniform vec3 door_col = vec3(0.03, 0.06, 0.11);
uniform vec3 gap_col = vec3(0.55, 0.72, 1.0);
uniform vec3 bar_col = vec3(1.0, 0.3, 0.1);
uniform float open = 0.0;
uniform sampler2D grime : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
varying vec3 wp;
" + LAMPS + "
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
float line(float x, float w) { float e = fwidth(x) * 1.2; return 1.0 - smoothstep(w, w + e + 0.001, abs(x)); }
void fragment() {
	vec2 q = wp.xz;
	vec2 g = vec2(q.x / 1.375, q.y / 1.5);
	g.x += 0.5;
	vec2 e = (0.5 - abs(fract(g) - 0.5)) * vec2(1.375, 1.5);
	vec2 w = fwidth(q) * 1.1;
	float seam = max(1.0 - smoothstep(0.006, 0.006 + w.x + 0.002, e.x), 1.0 - smoothstep(0.006, 0.006 + w.y + 0.002, e.y));
	float big = texture(grime, q * 0.085 + 0.17).g;
	float mid = texture(grime, q * 0.31 + 0.6).r;
	float fine = texture(grime, q * 1.27).g;
	float own = fract(sin(dot(floor(g), vec2(12.99, 78.23))) * 43758.5);
	float wet = smoothstep(0.42, 0.66, big * 0.7 + mid * 0.3);
	vec3 c = col * (0.84 + 0.26 * own) * (0.86 + 0.28 * mid) * (0.92 + 0.16 * fine);
	float r = 0.46 + (fine - 0.45) * 0.22;
	// the painted line, and one across where a trolley stops; worn through where the wheels go
	float worn = smoothstep(0.24, 0.50, mid * 0.6 + fine * 0.4 + 0.06);
	float p = max(line(q.x, 0.17) * step(q.y, -1.52), line(q.y + 1.60, 0.055) * step(abs(q.x), 2.0));
	c = mix(c, paint * (0.55 + 0.7 * fine), p * worn * 0.92);
	// the rails: a groove, and the bright head of the rail in it
	float rx = abs(q.x) - 0.78;
	float groove = line(rx, 0.062);
	float head = line(rx, 0.026);
	c = mix(c, vec3(0.008), groove);
	c = mix(c, vec3(0.30, 0.34, 0.40), head);
	r = mix(r, 0.22, head);
	c *= 1.0 - 0.8 * seam * (1.0 - groove);
	c *= mix(1.0, 0.72, wet);
	r = mix(r, 0.13, wet * (1.0 - head));
	ALBEDO = c;
	METALLIC = 0.1 + 0.6 * head;
	SPECULAR = 0.5;
	ROUGHNESS = clamp(r, 0.10, 1.0);
	// (the slightest waves in it, or it would be a mirror)
	vec3 n = normalize(vec3((mid - 0.45) * 0.05 + (fine - 0.45) * 0.035, 1.0, (big - 0.45) * 0.05 + (fine - 0.45) * 0.03));
	vec3 v = normalize(wp - CAMERA_POSITION_WORLD);
	vec3 s;
	vec3 l = washed(wp, n, v, 60.0, s);
	// the door in it
	vec3 to = reflect(v, n);
	float t = (0.35 - wp.z) / max(to.z, 0.02);
	vec2 h = (wp + to * t).xy;
	float soft = 0.05 + t * mix(0.16, 0.035, wet);
	float in_x = smoothstep(door.x + soft, door.x - soft, abs(h.x));
	float in_y = smoothstep(door.y + soft, door.y - soft, h.y) * smoothstep(-soft, soft * 0.5, h.y);
	float gap = smoothstep(door.x * open + soft * 0.7, door.x * open - soft * 0.7, abs(h.x)) * in_y * smoothstep(0.0, 0.03, open);
	float ribs = 0.65 + 0.35 * smoothstep(0.1, 0.3, abs(fract(h.y / 0.62) - 0.5) / (1.0 + soft * 3.0));
	vec3 seen = door_col * in_x * in_y * ribs * (0.45 + 0.75 * clamp(h.y / door.y, 0.0, 1.0)) * (1.0 - gap) + gap_col * gap;
	float bar = exp(-pow((h.y - door.y - 0.22) / (0.10 + soft), 2.0)) * smoothstep(1.6 + soft, 1.6 - soft, abs(h.x)) * 0.12 / (0.12 + soft);
	seen += bar_col * bar;
	float edge = mix(0.05, 0.9, pow(1.0 - clamp(dot(-v, n), 0.0, 1.0), 3.0)) * mix(0.28, 1.0, wet) * (1.0 - 0.8 * seam) * step(0.0, to.z);
	EMISSION = ALBEDO * (l + pools(wp, vec3(0.0, 1.0, 0.0))) + s * mix(0.05, 0.28, wet) + seen * edge;
}
"

## Light that stands in the cold before the open door, in sheets one behind
## the other. Where it is follows from the lamp inside it comes from.
const SHAFT := "
shader_type spatial;
render_mode blend_add, unshaded, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
uniform vec3 col = vec3(0.62, 0.76, 1.0);
uniform vec3 from = vec3(0.0, 6.4, 7.5);
uniform vec3 door = vec3(1.95, 4.35, 0.45);
uniform float open = 0.0;
uniform float power = 1.0;
uniform sampler2D grime : source_color, repeat_enable, filter_linear_mipmap;
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float f = (from.z - door.z) / max(from.z - wp.z, 0.1);
	vec2 at = from.xy + (wp.xy - from.xy) * f;
	float away = door.z - wp.z;
	float soft = 0.03 + away * 0.045;
	float m = smoothstep(door.x * open + soft, door.x * open - soft, abs(at.x)) * smoothstep(door.y + soft, door.y - soft, at.y) * smoothstep(-0.02, 0.35, wp.y);
	float rays = 0.55 + 0.9 * texture(grime, vec2(at.x * 0.23 + TIME * 0.004, 0.37)).g * texture(grime, vec2(at.x * 0.61 - TIME * 0.006, 0.81)).r * 2.0;
	float smoke = 0.45 + 1.1 * texture(grime, wp.xy * vec2(0.10, 0.16) + vec2(TIME * 0.013, wp.z * 0.13 - TIME * 0.02)).g;
	float near = smoothstep(0.4, 2.2, length(wp - CAMERA_POSITION_WORLD));
	ALBEDO = col * m * rays * smoke * near * power * exp(-away * 0.28) * smoothstep(0.0, 0.06, open);
}
"

var h                             # the hall (ColdHall)
var p                             # the place (cold_store.gd)
var leaves: Array = []            # [node, shut x, open x], as ColdHall has them
var panel_at := Vector3.ZERO      # the middle of its keys, before the wall
var lamps: Array = []             # [spot or omni, how bright]: what falls on the men
var red: OmniLight3D              # what the row over the door throws down
var key: SpotLight3D
var walls: Array = []             # every ShaderMaterial that has the lamps in it
var _floor: ShaderMaterial
var _shaft: ShaderMaterial
var _bolts: Array = []            # [node, shut x, drawn x]
var _over: Array = []             # the five lamps' glass
var _edge: ShaderMaterial         # the line round the frame
var _panel: ShaderMaterial
var _mats := {}
var _mist: VetHaze
var _roll: CPUParticles3D
var _dust: Array = []
var _k := 0.0
var _said := 0
var _open := 0.0


func _init(hall) -> void:
	h = hall
	p = hall.p


func build() -> void:
	_front()
	_door()
	_sides()
	_deck()
	_goods()
	_light()
	unlock(0.0)


# ================================================================ paint

func mat(kind: String) -> ShaderMaterial:
	if _mats.has(kind):
		return _mats[kind]
	var o: Dictionary = {
		"wall": {"col": Color("2b3a4c"), "rough": 0.5, "metal": 0.25, "gloss": 26.0, "shine": 0.16, "dirt": 0.75},
		"dark": {"gain": 2.0, "pool": 8.0, "col": Color("151b24"), "rough": 0.55, "metal": 0.25, "gloss": 24.0, "shine": 0.08, "dirt": 0.6},
		"trim": {"pool": 4.5, "col": Color("3a4859"), "rough": 0.36, "metal": 0.5, "gloss": 60.0, "shine": 0.30, "dirt": 0.5},
		"leaf": {"gain": 2.0, "pool": 8.0, "col": Color("2c3f58"), "rough": 0.40, "metal": 0.35, "gloss": 22.0, "shine": 0.30, "dirt": 0.35, "brush": 1.0},
		"case": {"pool": 5.0, "col": Color("262f3b"), "rough": 0.42, "metal": 0.3, "gloss": 50.0, "shine": 0.22, "dirt": 0.7},
	}[kind]
	var c: Color = o.col
	o.col = Vector3(c.r, c.g, c.b)
	o.grime = load(LiveSet.GRIME)
	o.along = 1.0 if kind == "leaf" else 0.0      # (its grain goes with it)
	var m := _shines(CineKit.shader_mat(STEEL, o))
	_mats[kind] = m
	return m


func _shines(m: ShaderMaterial) -> ShaderMaterial:
	var at := PackedVector4Array()
	var way := PackedVector4Array()
	var col := PackedVector3Array()
	var top: float = ColdHall.DOOR.y
	for e in [
		# the one that shines on the door
		[Vector3(0.0, 6.5, -2.7), Vector3(0.0, 3.0, 0.4), 11.0, 40.0, Color("86b4ff"), 5.6],
		# and those down the wall on both sides of it
		[Vector3(3.25, 6.75, -0.95), Vector3(3.25, 0.0, -0.02), 8.6, 27.0, Color("7fb2ff"), 7.5],
		[Vector3(-3.25, 6.75, -0.95), Vector3(-3.25, 0.0, -0.02), 8.6, 27.0, Color("7fb2ff"), 7.5],
		# the row over the door
		[Vector3(0.0, top + 0.10, -0.75), Vector3(0.0, 0.0, -0.55), 4.6, 74.0, RED, 0.0],
		# the night behind you
		[Vector3(-2.0, 5.2, -18.0), Vector3(0.0, 0.0, -6.0), 17.0, 50.0, Color("7a63d8"), 0.55]]:
		at.append(Vector4(e[0].x, e[0].y, e[0].z, e[2]))
		var w: Vector3 = (e[1] - e[0]).normalized()
		way.append(Vector4(w.x, w.y, w.z, cos(deg_to_rad(e[3]))))
		col.append(Vector3(e[4].r, e[4].g, e[4].b) * float(e[5]))
	m.set_shader_parameter("lamp_at", at)
	m.set_shader_parameter("lamp_way", way)
	m.set_shader_parameter("lamp_col", col)
	m.set_meta("lamps", col)
	walls.append(m)
	return m


# ================================================================ shapes

## A box with its edges taken off, `c` metres: they catch the light.
static func block(up: Node3D, size: Vector3, at: Vector3, m: Material, c := 0.02, rot := Vector3.ZERO) -> MeshInstance3D:
	var s := size * 0.5
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pt := func(k: Vector3, axis: int) -> Vector3:
		var v := k * (s - Vector3.ONE * c)
		v[axis] = k[axis] * s[axis]
		return v
	var face := func(q: Array) -> void:
		var n: Vector3 = ((q[1] - q[0]) as Vector3).cross(q[2] - q[0])
		if n.dot(q[0] + q[1] + q[2]) > 0.0:       # (seen from outside they go round with the clock)
			q.reverse()
			n = -n
		st.set_normal(-n.normalized())
		for i in range(1, q.size() - 1):
			for v: Vector3 in [q[0], q[i], q[i + 1]]:
				st.add_vertex(v)
	for a in 3:
		var b := (a + 1) % 3
		var d := (a + 2) % 3
		for i: float in [-1.0, 1.0]:
			var q := []
			for e: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
				var k := Vector3.ZERO
				k[a] = i
				k[b] = e.x
				k[d] = e.y
				q.append(pt.call(k, a))
			face.call(q)
			for j: float in [-1.0, 1.0]:
				var k := Vector3.ZERO
				k[a] = i
				k[b] = j
				k[d] = -1.0
				var l := k
				l[d] = 1.0
				face.call([pt.call(k, a), pt.call(l, a), pt.call(l, b), pt.call(k, b)])
	for x: float in [-1.0, 1.0]:
		for y: float in [-1.0, 1.0]:
			for z: float in [-1.0, 1.0]:
				var k := Vector3(x, y, z)
				face.call([pt.call(k, 0), pt.call(k, 1), pt.call(k, 2)])
	var n := MeshInstance3D.new()
	n.mesh = st.commit()
	n.material_override = m
	n.position = at
	n.rotation_degrees = rot
	up.add_child(n)
	return n


func _group() -> Node3D:
	var n := Node3D.new()
	p.add_child(n)
	return n


## Welded, and on the bay's own layer.
func _done(n: Node3D, shadow := true) -> void:
	VetKit.weld(n)
	for m in n.find_children("*", "GeometryInstance3D", true, false):
		(m as GeometryInstance3D).layers = LAYER
		if not shadow:
			ColdRooms.quiet(m)


# ================================================================ the wall with the door in it

func _front() -> void:
	var door: Vector2 = ColdHall.DOOR
	var deep: float = ColdHall.THICK
	for s: float in [-1.0, 1.0]:
		var n := _group()
		var from := door.x * 0.5
		var w := HALF - from
		VetKit.box(n, Vector3(w + 0.4, HIGH, deep), Vector3(s * (from + (w + 0.4) * 0.5), HIGH * 0.5, deep * 0.5), mat("dark"))
		# staves, every other one further out
		var x := from + 0.62
		var i := 0
		while x < HALF - 0.05:
			var out := 0.13 if i % 2 == 0 else 0.07
			block(n, Vector3(0.44, HIGH, out * 2.0), Vector3(s * (x + 0.22), HIGH * 0.5, 0.0), mat("wall"), 0.035)
			x += 0.50
			i += 1
		block(n, Vector3(w - 0.5, 0.34, 0.40), Vector3(s * (from + 0.5 + (w - 0.5) * 0.5), 0.17, -0.02), mat("trim"), 0.03)
		# the frame: a deep jamb with a step in it
		block(n, Vector3(0.40, door.y + 0.62, OUT + 0.30), Vector3(s * (from + 0.36), (door.y + 0.62) * 0.5, -OUT * 0.5 + 0.15), mat("trim"), 0.05)
		block(n, Vector3(0.18, door.y + 0.1, OUT + 0.5), Vector3(s * (from + 0.09), (door.y + 0.1) * 0.5, -OUT * 0.5 + 0.35), mat("dark"), 0.025)
		for y: float in [0.62, 2.0, 3.4]:
			block(n, Vector3(0.10, 0.22, 0.05), Vector3(s * (from + 0.37), y, -OUT - 0.02), mat("dark"), 0.015)
		_done(n)
		p.wall_between(Vector2(s * from, 0.2), Vector2(s * (HALF + 0.4), 0.2), 1.15)
	# over it: the lintel with his five lamps, and the wall on up
	var n := _group()
	VetKit.box(n, Vector3(door.x, ColdHall.HIGH - door.y, deep), Vector3(0, (ColdHall.HIGH + door.y) * 0.5, deep * 0.5), mat("dark"))
	block(n, Vector3(door.x + 1.12, 0.62, OUT + 0.42), Vector3(0, door.y + 0.33, -OUT * 0.5 + 0.10), mat("trim"), 0.06)
	block(n, Vector3(door.x - 0.2, 0.26, 0.10), Vector3(0, door.y + 0.30, -OUT - 0.10), mat("dark"), 0.03)
	block(n, Vector3(door.x + 0.7, 0.10, OUT + 0.62), Vector3(0, door.y + 0.70, -OUT * 0.5 + 0.02), mat("trim"), 0.03)
	for i in 9:
		block(n, Vector3(0.44, HIGH - door.y - 0.7, 0.2 if i % 2 else 0.12), Vector3((i - 4) * 0.50, (HIGH + door.y + 0.7) * 0.5, 0.0), mat("wall"), 0.03)
	_done(n)
	for i in 5:
		var g := ColdRooms.pane(RED, 1.0)
		_over.append(g)
		_on(ColdRooms.quiet(block(p, Vector3(0.44, 0.075, 0.05), Vector3((i - 2) * 0.66, door.y + 0.30, -OUT - 0.155), g, 0.012)))
	_edge = ColdRooms.pane(RED, 0.4)
	for s: float in [-1.0, 1.0]:
		_on(ColdRooms.quiet(VetKit.box(p, Vector3(0.012, door.y - 0.1, 0.028), Vector3(s * (from_door() + 0.004), door.y * 0.5, -OUT + 0.10), _edge)))
	_on(ColdRooms.quiet(VetKit.box(p, Vector3(door.x - 0.02, 0.012, 0.028), Vector3(0, door.y + 0.012, -OUT + 0.10), _edge)))
	# his number beside it, on a plate of its own, over the men's heads
	var plate := _group()
	block(plate, Vector3(1.10, 1.62, 0.06), Vector3(4.12, 3.72, -0.17), mat("dark"), 0.02)
	_done(plate)
	_painted(SignKit.paint(p, "9", Vector3(4.12, 3.90, -0.204), 180, 0.739, Color("7f9cc4")))
	_painted(SignKit.paint(p, "LOADING", Vector3(4.12, 3.15, -0.204), 180, 0.141, Color("7f9cc4")))
	_painted(SignKit.paint(p, "COLD STORE NINE", Vector3(0, door.y + 0.56, -OUT - 0.115), 180, 0.096, Color("8fa8c8")))
	_keys()


func from_door() -> float:
	return ColdHall.DOOR.x * 0.5


## The panel, on the side of the frame's left hand as you look out of it: whoever
## stands there in cover has it before his left hand.
func _keys() -> void:
	var at := Vector3(from_door() + 0.84, 1.36, -0.16)
	panel_at = at + Vector3(0, -0.02, -0.085)
	var n := _group()
	block(n, Vector3(0.34, 0.52, 0.12), at, mat("trim"), 0.02)
	VetKit.box(n, Vector3(0.26, 0.42, 0.02), at + Vector3(0, 0, -0.06), mat("dark"))
	_done(n)
	_panel = ColdRooms.pane(RED, 1.2)
	_on(ColdRooms.quiet(VetKit.box(p, Vector3(0.20, 0.035, 0.01), at + Vector3(0, 0.15, -0.072), _panel)))
	var keys := Node3D.new()
	p.add_child(keys)
	var lit := ColdRooms.pane(Color("9db4d2"), 0.30)
	for i in 12:
		ColdRooms.quiet(VetKit.box(keys, Vector3(0.040, 0.026, 0.012), at + Vector3((i % 4 - 1.5) * 0.052, 0.07 - (i / 4) * 0.042, -0.072), lit))
	_done(keys, false)


func _painted(n: Node3D) -> void:
	for w: VisualInstance3D in n.find_children("*", "VisualInstance3D", true, false):
		w.layers = LAYER


func _on(n: VisualInstance3D) -> VisualInstance3D:
	n.layers = LAYER
	return n


# ================================================================ the door

func _door() -> void:
	var door: Vector2 = ColdHall.DOOR
	var w := door.x * 0.5
	var z: float = ColdHall.THICK * 0.55
	for s: float in [-1.0, 1.0]:
		var n := Node3D.new()
		p.add_child(n)
		VetKit.box(n, Vector3(w, door.y, 0.14), Vector3(0, door.y * 0.5, 0.0), mat("dark"))
		# (the side that faces the hall)
		for i in ROWS:
			block(n, Vector3(w - 0.24, ROW - 0.08, 0.05), Vector3(0, 0.62 + i * ROW + ROW * 0.5, 0.075), mat("trim"), 0.02)
		# a kick plate, six panels with a rail between every two, a stile on both sides
		block(n, Vector3(w - 0.06, 0.52, 0.10), Vector3(0, 0.27, -0.08), mat("dark"), 0.03)
		for i in 3:
			VetKit.box(n, Vector3(w - 0.34, 0.022, 0.012), Vector3(0, 0.15 + i * 0.11, -0.132), mat("trim"))
		for i in ROWS:
			var y := 0.62 + i * ROW
			block(n, Vector3(w - 0.30, ROW - 0.115, 0.07), Vector3(0, y + ROW * 0.5 + 0.015, -0.075), mat("leaf"), 0.022)
			block(n, Vector3(w - 0.10, 0.085, 0.16), Vector3(0, y, -0.08), mat("dark"), 0.02)
		block(n, Vector3(w - 0.10, 0.08, 0.16), Vector3(0, door.y - 0.04, -0.08), mat("dark"), 0.02)
		for e: float in [-1.0, 1.0]:
			block(n, Vector3(0.13, door.y - 0.01, 0.19), Vector3(e * (w * 0.5 - 0.066), door.y * 0.5, -0.03), mat("trim"), 0.025)
		# where the bolts go: a housing with rails for each
		for y: float in BOLTS:
			block(n, Vector3(0.46, 0.30, 0.11), Vector3(-s * (w * 0.5 - 0.36), y, -0.155), mat("dark"), 0.03)
			for e: float in [-1.0, 1.0]:
				block(n, Vector3(0.62, 0.05, 0.13), Vector3(-s * (w * 0.5 - 0.32), y + e * 0.115, -0.16), mat("trim"), 0.012)
		_done(n)
		n.position = Vector3(s * w * 0.5, 0, z)
		leaves.append([n, s * w * 0.5, s * (w * 1.5 - 0.06)])
		if s > 0.0:
			for y: float in BOLTS:
				var b := Node3D.new()
				n.add_child(b)
				block(b, Vector3(0.74, 0.15, 0.075), Vector3.ZERO, mat("trim"), 0.02)
				_done(b)
				b.position = Vector3(-w * 0.5, y, -0.175)
				_bolts.append([b, -w * 0.5, -w * 0.5 + 0.42])
	# the sill they walk over, ribbed
	var sill := _group()
	block(sill, Vector3(door.x + 0.1, 0.10, 1.36), Vector3(0, -0.043, 0.22), mat("trim"), 0.02)
	for i in 6:
		VetKit.box(sill, Vector3(door.x - 0.1, 0.006, 0.05), Vector3(0, 0.008, -0.34 + i * 0.12), mat("dark"))
	_done(sill, false)


# ================================================================ the sides, the roof, the floor

func _sides() -> void:
	var line := ColdRooms.pane(ColdRooms.COLD, 0.42)
	for s: float in [-1.0, 1.0]:
		var n := _group()
		VetKit.box(n, Vector3(0.4, HIGH, DEEP), Vector3(s * (HALF + 0.2), HIGH * 0.5, -DEEP * 0.5), mat("dark"))
		for i in 14:
			block(n, Vector3(0.16, HIGH, 0.86), Vector3(s * HALF, HIGH * 0.5, -0.72 - i * 1.02), mat("wall"), 0.035)
		for i in 5:
			var z := -1.75 - i * 3.06
			block(n, Vector3(0.50, HIGH, 0.40), Vector3(s * (HALF - 0.14), HIGH * 0.5, z), mat("trim"), 0.05)
			block(n, Vector3(0.62, 0.5, 0.56), Vector3(s * (HALF - 0.12), 0.25, z), mat("dark"), 0.05)
		for y: float in [4.55, 4.80, 5.02]:
			VetKit.rod(n, Vector3(s * (HALF - 0.52), y, -0.3), Vector3(s * (HALF - 0.52), y, -DEEP), 0.055 if y > 4.6 else 0.10, mat("trim"))
		_done(n, false)
		_on(ColdRooms.quiet(VetKit.box(p, Vector3(0.012, 0.022, DEEP - 1.0), Vector3(s * (HALF - 0.10), 0.40, -DEEP * 0.5), line)))
		p.wall_between(Vector2(s * (HALF - 0.05), -DEEP), Vector2(s * (HALF - 0.05), 0.2), 0.8)
	var top := _group()
	VetKit.box(top, Vector3(HALF * 2.0 + 0.8, 0.3, DEEP), Vector3(0, HIGH + 0.15, -DEEP * 0.5), mat("dark"))
	for i in 5:
		block(top, Vector3(HALF * 2.0, 0.42, 0.36), Vector3(0, HIGH - 0.2, -1.75 - i * 3.06), mat("trim"), 0.05)
	for x: float in [-1.0, 1.0]:
		block(top, Vector3(0.20, 0.26, DEEP), Vector3(x * 0.78, HIGH - 0.5, -DEEP * 0.5), mat("trim"), 0.03)
	_done(top, false)
	p.wall_between(Vector2(-HALF, -DEEP + 0.6), Vector2(HALF, -DEEP + 0.6), 0.2)


func _deck() -> void:
	var door: Vector2 = ColdHall.DOOR
	_floor = _shines(CineKit.shader_mat(FLOOR, {"grime": load(LiveSet.GRIME), "door": Vector2(door.x * 0.5, door.y), "gain": 4.0, "pool": 7.0}))
	# (in pieces: a mesh gets eight lamps)
	for i in 5:
		for j in 3:
			var size := Vector3((HALF * 2.0 + 0.4) / 3.0, 0.3, DEEP / 5.0)
			var f := VetKit.box(p, size, Vector3((j - 1) * size.x, -0.15, -(i + 0.5) * size.z), _floor)
			_on(ColdRooms.quiet(f))


# ================================================================ what stands about in it

func _goods() -> void:
	# close to the lens as it comes in, on both sides
	case_(Vector3(2.3, 1.18, 1.5), Vector3(2.45, 0, -9.3), 2.0)
	case_(Vector3(1.25, 0.72, 1.2), Vector3(3.05, 1.18, -9.25), -4.0)
	case_(Vector3(1.9, 1.02, 1.25), Vector3(-2.35, 0, -7.45), -3.0)
	case_(Vector3(1.5, 1.45, 1.4), Vector3(-4.1, 0, -8.1), 4.0)
	# and what the men behind have for cover
	case_(Vector3(1.55, 1.02, 0.95), Vector3(3.35, 0, -3.75), 6.0)
	case_(Vector3(1.6, 0.98, 1.0), Vector3(-3.45, 0, -4.05), -7.0)
	# empty tubes along the walls: they go in tomorrow
	var pads := CineKit.shader_mat(ColdRooms.PAD, {"power": 0.075, "tall": 2.2})
	var glow := ColdRooms.pane(ColdRooms.COLD, 0.10)
	var clear := CineKit.shader_mat(ColdRooms.GLASS, {"power": 0.22})
	for s: float in [-1.0, 1.0]:
		var n := _group()
		var at := []
		for z: float in ([-5.35, -6.75, -11.6] if s > 0.0 else [-5.95, -10.9, -12.3]):
			at.append(Transform3D(Basis(Vector3.UP, deg_to_rad(-90.0 * s)), Vector3(s * (HALF - 1.05), 0.0, z)))
			p.solid(Vector3(s * (HALF - 1.05), 0, z), Vector3(1.3, 1, 1.3))
		ColdRooms.tubes(n, at, h.steel, pads, glow, clear, true)
		for m in n.find_children("*", "GeometryInstance3D", true, false):
			(m as GeometryInstance3D).layers = LAYER


## One of his cases, on skids: lid, corner posts, ribs, latches.
func case_(size: Vector3, at: Vector3, yaw := 0.0) -> void:
	var n := _group()
	n.position = at
	n.rotation_degrees.y = yaw
	var w := size.x
	var t := size.y
	var d := size.z
	block(n, Vector3(w - 0.08, t - 0.30, d - 0.08), Vector3(0, (t - 0.30) * 0.5 + 0.10, 0), mat("dark"), 0.03)
	block(n, Vector3(w, 0.17, d), Vector3(0, t - 0.085, 0), mat("case"), 0.045)
	block(n, Vector3(w - 0.02, 0.10, d - 0.02), Vector3(0, 0.13, 0), mat("case"), 0.02)
	for s: float in [-1.0, 1.0]:
		block(n, Vector3(0.14, 0.09, d - 0.1), Vector3(s * (w * 0.5 - 0.22), 0.045, 0), mat("dark"), 0.015)
		for e: float in [-1.0, 1.0]:
			block(n, Vector3(0.15, t - 0.20, 0.15), Vector3(s * (w * 0.5 - 0.070), (t - 0.20) * 0.5 + 0.09, e * (d * 0.5 - 0.070)), mat("case"), 0.03)
	for e: float in [-1.0, 1.0]:
		var k := maxi(2, roundi(w / 0.42))
		for i in k - 1:
			block(n, Vector3(0.07, t - 0.36, 0.05), Vector3(-w * 0.5 + (i + 1) * w / k, (t - 0.36) * 0.5 + 0.15, e * (d * 0.5 - 0.035)), mat("case"), 0.015)
		for s: float in [-0.28, 0.28]:
			block(n, Vector3(0.12, 0.17, 0.05), Vector3(s * w, t - 0.19, e * (d * 0.5 + 0.008)), mat("trim"), 0.012)
		var q := maxi(2, roundi(d / 0.42))
		for i in q - 1:
			block(n, Vector3(0.05, t - 0.36, 0.07), Vector3(e * (w * 0.5 - 0.035), (t - 0.36) * 0.5 + 0.15, -d * 0.5 + (i + 1) * d / q), mat("case"), 0.015)
	_done(n)
	if at.y < 0.1:
		p.solid(at, Vector3(w, 1, d), yaw)


# ================================================================ light and mist

func _light() -> void:
	var top: float = ColdHall.DOOR.y
	# down from over the door, out into the bay: it throws the men's shadows at you
	key = ShipKit.spot(p, Vector3(0.0, 6.2, -0.95), Vector3(0, 0, -4.6), Color("9dc0ff"), 0.45, 64, 14.0, true)
	key.spot_attenuation = 0.5
	key.light_specular = 0.55
	key.shadow_blur = 1.4
	red = ShipKit.lamp(p, Vector3(0, top - 0.05, -0.80), RED, 1.0, 4.6, false)
	red.light_specular = 0.8
	lamps = [[key, key.light_energy], [red, red.light_energy]]
	# what the wall's two lamps leave on the men under them: their helmets and
	# shoulders stand out of the dark, and the rest of them doesn't
	for s: float in [-1.0, 1.0]:
		var l := ShipKit.lamp(p, Vector3(s * 3.55, 3.55, 0.05), Color("8fbaff"), 1.5, 4.4, false)
		l.light_cull_mask = LiveStage.MEN_LAYER
		l.omni_attenuation = 1.1
		l.light_specular = 0.7
		lamps.append([l, l.light_energy])
	_shaft = CineKit.shader_mat(SHAFT, {"grime": load(LiveSet.GRIME), "door": Vector3(from_door(), top, ColdHall.THICK * 0.5)})
	for i in 7:
		var m := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(8.0, 5.4)
		m.mesh = q
		m.material_override = _shaft
		m.position = Vector3(0, 2.7, -0.15 - i * 0.72)
		p.add_child(ColdRooms.quiet(m))
	_mist = VetHaze.make(p, AABB(Vector3(-HALF, -0.05, -DEEP), Vector3(HALF * 2.0, 0.75, DEEP - 0.3)), 90, 2.6, Color("26304a"), 0.085)
	_mist.flow = Vector3(0.05, 0, 0.05)
	_mist.heavy = 0.8
	_roll = _rolls()
	for z: float in [-2.6, -7.0]:
		_dust.append(ColdRooms.dust(p, Vector3(0, HIGH - 0.6, z), Vector3(3.4, 0.1, 1.6), 20, 4.2, Color(0.45, 0.55, 0.75, 0.10)))


## The cold that falls out over the sill once the door is open, low, and fast
## at first.
func _rolls() -> CPUParticles3D:
	var c := CPUParticles3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(1.5, 1.0)
	c.mesh = q
	var m := BattleFx.paint("smoke_b", Color(1, 1, 1, 1), false)
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.vertex_color_use_as_albedo = true
	c.material_override = m
	c.amount = 46
	c.lifetime = 4.6
	c.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	c.emission_box_extents = Vector3(from_door() - 0.3, 0.25, 0.3)
	c.direction = Vector3(0, 0.05, -1)
	c.spread = 24.0
	c.gravity = Vector3(0, -0.10, 0)
	c.initial_velocity_min = 0.7
	c.initial_velocity_max = 2.1
	c.damping_min = 0.25
	c.damping_max = 0.55
	c.angle_max = 360.0
	c.angular_velocity_min = -12.0
	c.angular_velocity_max = 12.0
	c.scale_amount_min = 0.6
	c.scale_amount_max = 1.7
	var fade := Gradient.new()
	fade.set_color(0, Color(0.62, 0.74, 1.0, 0.0))
	fade.set_color(1, Color(0.35, 0.45, 0.70, 0.0))
	fade.add_point(0.10, Color(0.62, 0.74, 1.0, 0.23))
	fade.add_point(0.55, Color(0.42, 0.54, 0.82, 0.12))
	c.color_ramp = fade
	c.position = Vector3(0, 0.30, 0.2)
	c.emitting = false
	ColdRooms.quiet(c)
	p.add_child(c)
	return c


# ================================================================ what it does

## 0: locked. The lamps go white one after another (up to 0.55), then the bolts draw.
func unlock(k: float) -> void:
	_k = clampf(k, 0.0, 1.0)
	var white := Vector3(0.80, 0.90, 1.0)
	var r := Vector3(RED.r, RED.g, RED.b)
	var n := 0.0
	for i in 5:
		# (from the middle outwards)
		var on := smoothstep(0.0, 0.10, _k - 0.09 * absi(i - 2) * 2.0 - 0.02)
		n += on / 5.0
		(_over[i] as ShaderMaterial).set_shader_parameter("glow", r.lerp(white, on))
		(_over[i] as ShaderMaterial).set_shader_parameter("power", lerpf(1.5, 3.0, on))
	_edge.set_shader_parameter("glow", r.lerp(white, n))
	_edge.set_shader_parameter("power", lerpf(0.55, 1.7, n))
	_panel.set_shader_parameter("glow", r.lerp(Vector3(0.75, 1.0, 0.9), smoothstep(0.0, 0.05, _k)))
	var c := RED.lerp(Color("cfe2ff"), n)
	red.light_color = c
	red.light_energy = lerpf(1.0, 1.5, n)
	lamps[1][1] = red.light_energy
	_floor.set_shader_parameter("bar_col", Vector3(c.r, c.g, c.b) * lerpf(0.9, 1.4, n))
	for m: ShaderMaterial in walls:
		var col: PackedVector3Array = m.get_meta("lamps")
		col[3] = Vector3(c.r, c.g, c.b) * lerpf(1.5, 1.9, n)
		m.set_shader_parameter("lamp_col", col)
	for i in _bolts.size():
		var u := ColdRooms.eased((_k - 0.58 - 0.05 * i) / 0.32)
		(_bolts[i][0] as Node3D).position.x = lerpf(_bolts[i][1], _bolts[i][2], u)


## The leaves are so far apart now (0 to 1), and the lamps burn so bright.
func tick(dt: float, open: float, burn: float) -> void:
	_mist.tick(dt)
	for e in lamps:
		(e[0] as Light3D).light_energy = float(e[1]) * burn
	for m: ShaderMaterial in walls:
		m.set_shader_parameter("lamps", burn)
	if open > 0.02 and _open <= 0.02:
		_roll.emitting = true
	if open > 0.0 and open != _open or _open == 0.0:
		_floor.set_shader_parameter("open", open)
		_shaft.set_shader_parameter("open", open)
	_open = open


## What the men's blasters light up in here. (Their lights leave the bay out:
## LAYER.)
func lit_by(theirs: Array) -> void:
	var at := PackedVector4Array()
	var way := PackedVector4Array()
	for l: GunLamp in theirs:
		if at.size() == 9 or not is_instance_valid(l) or not l.is_inside_tree() or not l.light.visible or not l.is_visible_in_tree():
			continue
		var x := l.light.global_transform
		if x.origin.z > 1.0 and x.basis.z.z < 0.0:       # (he's in the hall, and looks further in)
			continue
		var w := -x.basis.z.normalized()
		at.append(Vector4(x.origin.x, x.origin.y, x.origin.z, l.light.light_energy / 4.7))
		way.append(Vector4(w.x, w.y, w.z, cos(deg_to_rad(l.light.spot_angle))))
	var n := at.size()
	at.resize(9)
	way.resize(9)
	for m: ShaderMaterial in walls:
		m.set_shader_parameter("guns", n)
		if n > 0:
			m.set_shader_parameter("gun_at", at)
			m.set_shader_parameter("gun_way", way)


func hit(k: float) -> void:
	if k > 0.2:
		for d: CPUParticles3D in _dust:
			d.restart()


## The light in the cold before the door, 0 to 1: less of it as you go in.
func glare(k: float) -> void:
	_shaft.set_shader_parameter("power", 0.055 * k)
