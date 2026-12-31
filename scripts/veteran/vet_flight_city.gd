class_name VetFlightCity
extends Node3D
## The way out of Chaleydonia by night, as the shuttle flies it: a street
## between crystal towers that never runs straight for long, the port with its
## guns, the last few roofs, and then dark plain with broken crystal on it.
##
## The course is a line with a place for every metre `s` of it:
##   at(s)     the middle of the way there (Transform3D: -z ahead, no bank)
##   bend(s)   how sharply it turns (1 / radius, + to the right)
##   wide(s)   how far out from the middle her own middle may be before a wingtip touches
##   over(s), under(s)   how far up and down
## The towers stand along it, so that what you see is what you hit.
##
## Everything is a few big meshes, one for every CHUNK metres. show(s) shows
## those in sight. skyline() is the same city by itself, seen from far off.

const LAYER := 2                     # what the moon shines on
const STEP := 4.0
const CHUNK := 160.0
const SEES := 1150.0                 # metres ahead that are drawn
const WING := 13.0                   # her middle to a wingtip, a little less than it is
const STREET := -88.0                # the street, under the middle of the way

## Where each part of it starts, and where the plain takes over.
const CITY := 0.0
const GUNS := 3120.0
const ENGINE := 5080.0
const PLAIN := 6500.0
const END := 8600.0

## The bends: [from, how long, degrees to the right].
const BENDS := [[420, 400, 34], [860, 420, -44], [1330, 380, -30], [1760, 440, 48], [2240, 380, -36], [2660, 380, 32],
	[3300, 520, -18], [4000, 560, 22], [4700, 340, -12], [5240, 420, 20], [5760, 460, -24]]
## The ups and downs: [from, how long, metres].
const HILLS := [[-400, 380, 34], [520, 240, -20], [930, 230, 26], [1400, 220, -24], [1880, 260, 30], [2330, 220, -22], [2740, 240, 18],
	[3150, 360, 12], [4600, 400, -14], [5300, 500, -22], [6000, 460, -16], [6480, 760, -40]]
## Bridges over the street: [s, where: 1 over your head, -1 under you, how far from the middle of the way].
const BRIDGES := [[700, 1, 17], [1090, -1, 15], [1240, 1, 18], [1560, 1, 16], [1700, -1, 16], [2090, -1, 15], [2170, 1, 17], [2500, 1, 16], [2600, -1, 17], [2930, 1, 17],
	[5420, 1, 20], [5900, 1, 19]]

const SHADE := "shader_type spatial;
render_mode diffuse_lambert, specular_schlick_ggx;
uniform vec3 deep = vec3(0.012, 0.05, 0.12); uniform vec3 bright = vec3(0.30, 0.74, 1.0); uniform vec3 warm = vec3(1.0, 0.68, 0.36); uniform float lit = 1.0; uniform vec2 cell = vec2(2.7, 3.5); uniform vec3 low = vec3(-90.0, 30.0, 0.13); uniform float sunk = 1.0; uniform vec4 plain = vec4(0.0);
varying float id; varying float across; varying float wide; varying float flat_; varying float high; varying vec3 way; varying vec2 on_plain;
float h(vec2 q) { q = fract(q * vec2(0.1031, 0.1030)); q += dot(q, q.yx + 33.33); return fract((q.x + q.y) * q.x * 11.7 + q.y); }
void vertex() { id = UV2.x; flat_ = UV2.y; across = COLOR.r; wide = COLOR.g * 64.0; high = VERTEX.y; way = NORMAL; on_plain = abs(VERTEX.xz - plain.xy) - plain.z; }
void fragment() {
	vec2 g = UV / cell; vec2 c = floor(g); vec2 f = fract(g); vec2 w = fwidth(g);
	float fine = 1.0 - smoothstep(0.35, 0.9, max(w.x, w.y)); w += 0.02;
	float win = smoothstep(0.14, 0.14 + w.x, f.x) * smoothstep(0.86, 0.86 - w.x, f.x) * smoothstep(0.30, 0.30 + w.y, f.y) * smoothstep(0.78, 0.78 - w.y, f.y);
	float r = h(c + floor(id * 17.0)); float busy = 0.10 + 0.34 * h(vec2(floor(id * 31.0), floor(c.y / 6.0)));
	float on = step(1.0 - busy, r); float dim = 0.35 + 1.1 * fract(r * 13.7);
	vec3 col = mix(warm, bright * 1.1, step(0.80, fract(r * 7.3)));
	float glow = mix(busy * 0.30, win * on * dim, fine);
	float edge = min(across, 1.0 - across) * wide; float ew = fwidth(across * wide);
	float rim = exp(-max(edge - 0.12, 0.0) / (0.32 + ew * 0.7)) * (1.0 - flat_);
	float inner = exp(-edge / 5.0) * 0.5 + 0.12;
	float face = 0.5 + 0.5 * sin(id * 40.0 + dot(way, vec3(2.0, 3.0, 1.4)));
	float foot = 1.0 - smoothstep(low.x, low.y, high);
	vec3 body = mix(deep, bright * 0.22, face * 0.55 + inner * 0.4);
	float seam = smoothstep(0.93, 1.0, f.y) * 0.25 * fine;
	ALBEDO = body * 0.9; ROUGHNESS = 0.22; METALLIC = 0.3; SPECULAR = 0.6;
	EMISSION = (1.0 - flat_) * col * glow * 1.55 * lit + bright * (rim * 0.34 + inner * 0.075 + foot * low.z + seam * 0.10) + body * 0.45;
	// (down at the street a tower goes over into what lies there: FLOOR's own colour, or the plain's)
	float out_there = step(max(on_plain.x, on_plain.y), 0.0);
	float mist = exp(-max(high - mix(-91.0, plain.w, out_there), 0.0) / 15.0) * sunk;
	ALBEDO *= 1.0 - mist; SPECULAR *= 1.0 - mist; ROUGHNESS = mix(ROUGHNESS, 1.0, mist); EMISSION = mix(EMISSION, mix(vec3(0.050, 0.108, 0.186), vec3(0.033, 0.091, 0.178), out_there), mist);
}"

## The street, a long way down: lamps, and what drives there as streaks of light.
const ROAD := "shader_type spatial; render_mode unshaded;
uniform vec3 low = vec3(0.012, 0.030, 0.065);
float h(vec2 q) { return fract(sin(dot(q, vec2(12.9898, 78.233))) * 43758.5453); }
void fragment() {
	float x = UV.x; float s = UV.y; vec3 c = low;
	float ax = abs(x);
	float fx = fwidth(x) + 0.05;
	for (int i = 0; i < 4; i++) {
		float lane = 5.0 + float(i) * 5.5; float dir = i % 2 == 0 ? 1.0 : -1.0;
		for (int k = 0; k < 2; k++) {
			float sg = k == 0 ? 1.0 : -1.0; float d = abs(x - sg * lane);
			float q = s * 0.028 + sg * dir * TIME * (0.9 + 0.2 * float(i)); float n = h(vec2(floor(q), float(i) + sg * 9.0));
			float car = step(0.45, n) * smoothstep(0.0, 0.2, fract(q)) * smoothstep(0.75, 0.2, fract(q));
			c += (sg * dir > 0.0 ? vec3(1.0, 0.20, 0.08) : vec3(1.0, 0.86, 0.62)) * car * smoothstep(1.1 + fx, 0.0, d) * 1.6;
		}
	}
	float lamp = smoothstep(2.6, 0.0, length(vec2(ax - 31.0, (fract(s / 22.0) - 0.5) * 22.0)));
	c += vec3(1.0, 0.70, 0.38) * lamp * 1.4 + vec3(0.10, 0.09, 0.06) * exp(-pow((ax - 31.0) / 9.0, 2.0));
	c += vec3(0.05, 0.16, 0.28) * smoothstep(38.0, 60.0, ax) * 0.5;
	ALBEDO = c;
}"

## ... and the rest of the city's floor, out to where the haze has it: the lamps of the streets across.
const FLOOR := "shader_type spatial; render_mode unshaded;
uniform vec3 col = vec3(0.037, 0.110, 0.205); uniform vec2 from = vec2(0.0);
varying vec2 at;
void vertex() { at = VERTEX.xz + from; }
void fragment() {
	vec2 g = abs(fract(at / vec2(86.0, 118.0)) - 0.5) * vec2(86.0, 118.0);
	vec2 k = (fract(at.yx / 24.0) - 0.5) * 24.0; vec2 w = fwidth(at) + 0.05;
	float far = 1.0 - smoothstep(5.0, 14.0, max(w.x, w.y));
	float l = smoothstep(2.4 + w.x, 0.0, length(vec2(g.x - 4.0, k.x))) + smoothstep(2.4 + w.y, 0.0, length(vec2(g.y - 4.0, k.y)));
	float road = exp(-pow(g.x / 9.0, 2.0)) + exp(-pow(g.y / 9.0, 2.0));
	ALBEDO = col * (0.8 + 0.2 * smoothstep(12.0, 30.0, min(g.x, g.y))) + vec3(0.10, 0.08, 0.05) * road + vec3(1.0, 0.70, 0.38) * l * 0.8 * far;
}"

## A lamp that hangs in the air: always turned to you, never smaller than a spark.
const LAMP := "shader_type spatial; render_mode blend_add, unshaded, depth_draw_never, cull_disabled, shadows_disabled;
varying vec4 col;
void vertex() { col = COLOR; float sz = max(length(MODEL_MATRIX[0].xyz), length(CAMERA_POSITION_WORLD - MODEL_MATRIX[3].xyz) * 0.0042); MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * sz, INV_VIEW_MATRIX[1] * sz, INV_VIEW_MATRIX[2], MODEL_MATRIX[3]); }
void fragment() { float d = length(UV * 2.0 - 1.0); ALBEDO = col.rgb * col.a * (pow(max(0.0, 1.0 - d), 2.4) + smoothstep(0.26, 0.10, d) * 1.6); }"

var rng := RandomNumberGenerator.new()
var guns: Array = []                     # where the flak stands: {s, side, at: Vector3}
var length := 0.0
var _pos := PackedVector3Array()
var _turn := PackedFloat32Array()        # heading (radians, + to the left, as a yaw)
var _bend := PackedFloat32Array()
var _rise := PackedFloat32Array()        # how steeply it climbs
var _wide := PackedFloat32Array()
var _chunks: Array = []                  # [[node, from, to], ...]
var _st: SurfaceTool
var _floor: MeshInstance3D
static var _mat: ShaderMaterial


static func paint() -> ShaderMaterial:
	if _mat == null:
		_mat = CineKit.shader_mat(SHADE)
	return _mat


# ================================================================ the course

func lay() -> void:
	rng.seed = 1140
	var n := int((END + 500.0) / STEP)
	var p := Vector3.ZERO
	var a := 0.0
	for i in n:
		var s := i * STEP - 400.0
		var k := 0.0
		for b in BENDS:
			k += _slope(s, b[0], b[1]) * deg_to_rad(b[2])
		var up := 0.0
		for b in HILLS:
			up += _slope(s, b[0], b[1]) * float(b[2])
		_pos.append(p)
		_turn.append(a)
		_bend.append(k)
		_rise.append(up)
		_wide.append(_room(s))
		a -= k * STEP
		p += Vector3(-sin(a), up, -cos(a)) * STEP
	length = END


## How far through something spread out over `long` metres each metre takes you (sums to 1).
static func _slope(s: float, from: float, long: float) -> float:
	var u := (s - from) / long
	if u <= 0.0 or u >= 1.0:
		return 0.0
	return smoothstep(0.0, 0.3, u) * (1.0 - smoothstep(0.7, 1.0, u)) / (long * 0.7)


## Half the room between the walls.
static func _room(s: float) -> float:
	var w := lerpf(74.0, 35.0, smoothstep(120.0, 420.0, s))
	w -= 4.0 * smoothstep(1500.0, 1800.0, s) * (1.0 - smoothstep(2350.0, 2500.0, s))
	w = lerpf(w, 92.0, smoothstep(GUNS - 120.0, GUNS + 160.0, s))
	w = lerpf(w, 40.0, smoothstep(ENGINE - 160.0, ENGINE + 220.0, s))
	return lerpf(w, 400.0, smoothstep(PLAIN - 160.0, PLAIN + 60.0, s))


func _i(s: float) -> float:
	return clampf((s + 400.0) / STEP, 0.0, _pos.size() - 2.001)


func at(s: float) -> Transform3D:
	var f := _i(s)
	var i := int(f)
	var u := f - i
	var p := _pos[i].lerp(_pos[i + 1], u)
	var yaw := lerpf(_turn[i], _turn[i + 1], u)
	return Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, atan(lerpf(_rise[i], _rise[i + 1], u))), p)


func bend(s: float) -> float:
	return _bend[int(_i(s))]


func climb(s: float) -> float:
	return _rise[int(_i(s))]


## How much steeper it gets with every metre.
func hump(s: float) -> float:
	var i := int(_i(s))
	return (_rise[i + 1] - _rise[maxi(i - 1, 0)]) / (2.0 * STEP)


func wide(s: float) -> float:
	return _wide[int(_i(s))] - WING


func over(s: float) -> float:
	var room := 60.0
	for b in BRIDGES:
		if int(b[1]) > 0:
			room = minf(room, float(b[2]) - 6.0 + maxf(absf(s - float(b[0])) - 16.0, 0.0) * 1.2)
	return room


func under(s: float) -> float:
	var room := 34.0 if s < PLAIN else 26.0
	if s > ENGINE:
		room = 20.0
	for b in BRIDGES:
		if int(b[1]) < 0:
			room = minf(room, float(b[2]) - 7.0 + maxf(absf(s - float(b[0])) - 16.0, 0.0) * 1.2)
	return room


## The ground under the plain (the whole city stands on it).
func ground() -> float:
	return at(PLAIN + 760.0).origin.y - 6.0


# ================================================================ what stands along it

func build() -> void:
	if _pos.is_empty():
		lay()
	_moon()
	var s := -400.0
	while s < PLAIN + 200.0:
		_chunk(s, s + CHUNK)
		s += CHUNK
	_road()
	_lamps()
	_guns()
	_plain()


## Cold light from high on one side: on the city, not in the cabin (LAYER).
func _moon() -> void:
	var l := DirectionalLight3D.new()
	l.light_color = Color("9cc4ff")
	l.light_energy = 0.55
	l.light_specular = 0.12
	l.light_cull_mask = LAYER
	l.rotation_degrees = Vector3(-38, 36, 0)
	add_child(l)


func _begin() -> void:
	_st = SurfaceTool.new()
	_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_st.set_smooth_group(-1)


func _commit(mat: Material, from: float, to: float) -> void:
	_st.generate_normals()
	var n := MeshInstance3D.new()
	n.mesh = _st.commit()
	n.material_override = mat
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.layers = LAYER
	add_child(n)
	_chunks.append([n, from, to])


## Show what is in sight from there and nothing else.
func show_from(s: float) -> void:
	for c in _chunks:
		(c[0] as Node3D).visible = float(c[2]) > s - 140.0 and float(c[1]) < s + SEES
	var p := at(s).origin
	_floor.position = Vector3(p.x, STREET - 3.0, p.z)
	(_floor.material_override as ShaderMaterial).set_shader_parameter("from", Vector2(p.x, p.z))


func _chunk(from: float, to: float) -> void:
	_begin()
	for side: float in [-1.0, 1.0]:
		var s := from + rng.randf_range(0.0, 8.0)
		while s < to:
			var here := at(s)
			var w := _wide[int(_i(s))]
			var out: Vector3 = here.basis.x.slide(Vector3.UP).normalized() * side
			var dense := 1.0
			var tall := rng.randf_range(110.0, 260.0)
			if s < 160.0 or (s > GUNS and s < ENGINE):
				tall = rng.randf_range(46.0, 120.0)
				dense = 1.9
			elif s > ENGINE + 200.0:
				tall = lerpf(150.0, 62.0, clampf((s - ENGINE) / (PLAIN - ENGINE), 0.0, 1.0)) * rng.randf_range(0.8, 1.2)
				dense = 1.4
			if s > PLAIN - 40.0:
				break
			var r := rng.randf_range(9.0, 16.0)
			var mid: Vector3 = here.origin + out * (w + r * 1.14 + rng.randf_range(0.0, 3.0))
			mid.y = 0.0
			_tower(mid, r, STREET - 6.0, here.origin.y + tall - 60.0, 5 + rng.randi() % 3)
			if rng.randf() < 0.55:
				# a small one leaning on its foot, away from the street
				_tower(mid + out * r * 1.2 + here.basis.z * r * rng.randf_range(-1.0, 1.0), r * 0.6, STREET - 6.0, here.origin.y + tall * rng.randf_range(0.3, 0.8) - 60.0, 5)
			if rng.randf() < 0.85 / dense:
				# and a big one behind
				var r2 := rng.randf_range(14.0, 24.0)
				var back: Vector3 = here.origin + out * (w + 44.0 + r2 + rng.randf_range(0.0, 46.0)) - here.basis.z * rng.randf_range(0.0, 20.0)
				back.y = 0.0
				if _free(back, r2, s):
					_tower(back, r2, STREET - 6.0, here.origin.y + tall * rng.randf_range(1.0, 1.7) - 40.0, 6)
			s += (r * 2.0 + rng.randf_range(2.0, 12.0)) * dense
	for b in BRIDGES:
		if float(b[0]) >= from and float(b[0]) < to:
			_bridge(float(b[0]), float(b[1]), float(b[2]))
	_commit(paint(), from, to)


## A tower behind the first row mustn't stand in the street further on, where it bends round.
func _free(p: Vector3, r: float, s: float) -> bool:
	for i in range(-12, 26):
		var q := at(s + i * 14.0).origin
		if Vector2(p.x - q.x, p.z - q.z).length() < r * 1.2 + _wide[int(_i(s + i * 14.0))] + 2.0:
			return false
	return true


func _quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, u0: float, u1: float, id: float, flat_ := 0.0) -> void:
	var w := Color(0, minf(a.distance_to(b) / 64.0, 1.0), 0)
	for e in [[a, u0, 0.0], [d, u0, 0.0], [b, u1, 1.0], [b, u1, 1.0], [d, u0, 0.0], [c, u1, 1.0]]:
		_st.set_uv(Vector2(e[1], (e[0] as Vector3).y + 200.0))
		_st.set_uv2(Vector2(id, flat_))
		_st.set_color(Color(e[2], w.g, 0))
		_st.add_vertex(e[0])


## A tower of crystal: straight up, a shoulder cut slantwise, a small flat top.
func _tower(mid: Vector3, r: float, y0: float, y1: float, sides: int) -> void:
	var id := rng.randf()
	var a0 := rng.randf() * TAU
	var tip := rng.randf() * TAU
	var h := y1 - y0
	var rows := []
	for j in 3:
		var row := PackedVector3Array()
		var k: float = [1.0, 0.92, 0.34][j]
		for i in sides:
			var a := a0 + TAU * i / sides
			var out := r * k * (1.0 + (0.12 if i % 2 else -0.05))
			var y: float = [y0, y1 - minf(r * 1.9, h * 0.4), y1][j]
			if j == 1:
				y -= cos(a - tip) * r * 0.9
			elif j == 2:
				y += cos(a - tip) * r * 0.2
			row.append(Vector3(mid.x + sin(a) * out, y, mid.z + cos(a) * out))
		rows.append(row)
	for j in 2:
		var u := 0.0
		for i in sides:
			var q := (i + 1) % sides
			var wide_: float = (rows[0] as PackedVector3Array)[i].distance_to(rows[0][q])
			_quad(rows[j][i], rows[j][q], rows[j + 1][q], rows[j + 1][i], u, u + wide_, id)
			u += wide_
	for i in range(1, sides - 1):
		for v in [rows[2][0], rows[2][i + 1], rows[2][i]]:
			_st.set_uv(Vector2.ZERO)
			_st.set_uv2(Vector2(id, 1.0))
			_st.set_color(Color(0.5, 1.0, 0))
			_st.add_vertex(v)


func _box(x: Transform3D, size: Vector3, id: float, flat_ := 0.0) -> void:
	var h := size * 0.5
	var c := []
	for y in [-h.y, h.y]:
		for e in [[-1, -1], [1, -1], [1, 1], [-1, 1]]:
			c.append(x * Vector3(e[0] * h.x, y, e[1] * h.z))
	for i in 4:
		var q := (i + 1) % 4
		_quad(c[q], c[i], c[i + 4], c[q + 4], 0.0, (c[i] as Vector3).distance_to(c[q]), id, flat_)
	_quad(c[0], c[1], c[2], c[3], 0.0, size.x, id, 1.0)
	_quad(c[7], c[6], c[5], c[4], 0.0, size.x, id, 1.0)


## A bridge from tower to tower. way 1: you go under it.
func _bridge(s: float, way: float, off: float) -> void:
	var x := at(s)
	x.basis = Basis(Vector3.UP, x.basis.get_euler().y + rng.randf_range(-0.12, 0.12))
	var w := _wide[int(_i(s))] * 2.0 + 26.0
	x.origin.y += way * (off + 3.5)
	var id := rng.randf()
	_box(x, Vector3(w, 7.0, 11.0), id)
	_box(x.translated_local(Vector3(0, -4.0, 0)), Vector3(w, 1.0, 13.0), id, 1.0)
	_box(x.translated_local(Vector3(0, 4.0, 0)), Vector3(w, 1.0, 13.0), id, 1.0)


## The street itself, a ribbon under the whole way.
func _road() -> void:
	var mat := CineKit.shader_mat(ROAD)
	var s := -400.0
	while s < PLAIN:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var n := int(CHUNK * 2.0 / 16.0)
		for i in n + 1:
			var x := at(s + i * 16.0)
			var side := x.basis.x.slide(Vector3.UP).normalized()
			for e in [-66.0, 66.0]:
				st.set_uv(Vector2(e, s + i * 16.0))
				st.set_normal(Vector3.UP)
				st.add_vertex(Vector3(x.origin.x, STREET, x.origin.z) + side * e)
		for i in n:
			for k in [0, 2, 1, 1, 2, 3]:
				st.add_index(i * 2 + k)
		var m := MeshInstance3D.new()
		m.mesh = st.commit()
		mat.render_priority = -1
		m.material_override = mat
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(m)
		_chunks.append([m, s, s + CHUNK * 2.0])
		s += CHUNK * 2.0
	_floor = MeshInstance3D.new()
	var flat := PlaneMesh.new()
	flat.size = Vector2.ONE * 3200.0
	_floor.mesh = flat
	_floor.material_override = CineKit.shader_mat(FLOOR)
	_floor.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_floor)
	_chunks.append([_floor, -INF, PLAIN - 500.0])


## The lamps that mark the way through the air: amber on both sides, in pairs, and red on the bridges.
func _lamps() -> void:
	var rows := []
	var s := -60.0
	while s < ENGINE + 1300.0:
		if s < GUNS or s > ENGINE:
			var x := at(s)
			var w := _wide[int(_i(s))]
			for side: float in [-1.0, 1.0]:
				rows.append([s, x * Vector3(side * (w - 1.0), -1.0, 0), 1.9, Color(1.0, 0.56, 0.18, 1.3)])
		s += 48.0
	for b in BRIDGES:
		var x := at(float(b[0]))
		for i in range(-3, 4):
			rows.append([float(b[0]), x * Vector3(i * _wide[int(_i(b[0]))] / 3.3, float(b[1]) * (float(b[2]) - 1.2), 7.2), 1.3, Color(1.0, 0.16, 0.08, 1.4)])
	# and everything else that shines up there: signs, roofs
	for i in 420:
		var q := rng.randf_range(100.0, PLAIN - 100.0)
		var x := at(q)
		var side := 1.0 if rng.randf() < 0.5 else -1.0
		rows.append([q, x * Vector3(side * (_wide[int(_i(q))] + rng.randf_range(-0.5, 60.0)), rng.randf_range(-60.0, 80.0), 0), rng.randf_range(0.8, 2.2), [Color(0.4, 0.85, 1.0, 0.9), Color(1.0, 0.8, 0.5, 0.9), Color(1.0, 0.3, 0.5, 0.7)][rng.randi() % 3]])
	rows.sort_custom(func(a, b): return a[0] < b[0])
	var from := 0
	while from < rows.size():
		var to := from
		while to < rows.size() and float(rows[to][0]) < float(rows[from][0]) + 640.0:
			to += 1
		_glows(rows.slice(from, to), rows[from][0], rows[to - 1][0])
		from = to


func _glows(rows: Array, from: float, to: float) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = CineKit.quad()
	mm.instance_count = rows.size()
	for i in rows.size():
		mm.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * float(rows[i][2]) * 2.0), rows[i][1]))
		mm.set_instance_color(i, rows[i][3])
	var n := MultiMeshInstance3D.new()
	n.multimesh = mm
	n.material_override = CineKit.shader_mat(LAMP)
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.layers = LAYER
	n.extra_cull_margin = 40.0
	add_child(n)
	_chunks.append([n, from, to])


## The port: gantries on both sides, a gun on each.
func _guns() -> void:
	_begin()
	var i := 0
	var s := GUNS + 380.0
	while s < ENGINE + 260.0:
		var side := -1.0 if i % 2 == 0 else 1.0
		var x := at(s)
		var foot := x.origin + x.basis.x.slide(Vector3.UP).normalized() * side * 62.0
		var top := x.origin.y - 17.0
		var b := Basis(Vector3.UP, x.basis.get_euler().y)
		_box(Transform3D(b, Vector3(foot.x, (STREET + top) * 0.5, foot.z)), Vector3(7, top - STREET, 7), 0.3)
		_box(Transform3D(b, Vector3(foot.x, top, foot.z)), Vector3(17, 2.5, 17), 0.3, 1.0)
		for k in [-1.0, 1.0]:
			_box(Transform3D(b * Basis(Vector3.UP, -side * 0.5) * Basis(Vector3.RIGHT, 0.4), Vector3(foot.x, top + 5.0, foot.z) + b.x * k * 1.6 + b.z * 4.0), Vector3(1.0, 1.0, 12.0), 0.3, 1.0)
		_box(Transform3D(b, Vector3(foot.x, top + 3.0, foot.z)), Vector3(6, 4, 6), 0.3, 1.0)
		guns.append({"s": s, "side": side, "at": Vector3(foot.x, top + 6.5, foot.z) + b.z * 9.0})
		i += 1
		s += 98.0
	_commit(paint(), GUNS, ENGINE + 300.0)


## Past the last roofs: nothing but ground, and crystal standing out of it.
func _plain() -> void:
	var y := ground()
	var from := at(PLAIN - 500.0)
	var g := VetKit.ground(self, "rock058", Color("5a7196"), 3400.0, 21.0, 0.8, 0.0)
	var gm := g.material_override as StandardMaterial3D
	gm.uv1_world_triplanar = false      # (all of this moves past you: the stones go with it)
	gm.emission_enabled = true          # (the sky's own light on it: with the moon alone it's a black sheet)
	gm.emission_texture = gm.albedo_texture
	gm.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
	gm.emission = Color(0.42, 0.52, 0.86)
	gm.emission_energy_multiplier = 1.0
	g.position = at(PLAIN + 900.0).origin * Vector3(1, 0, 1) + Vector3(0, y, 0)
	g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	g.layers = LAYER
	paint().set_shader_parameter("plain", Vector4(g.position.x, g.position.z, 1700.0, y))
	_chunks.append([g, PLAIN - 500.0, 99999.0])
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = VetProps.mesh_of("crystal_far")      # (four metres of real crystal, sized below)
	var spots := []
	for i in 700:
		var s := rng.randf_range(PLAIN - 60.0, PLAIN + 1900.0)
		var x := at(s)
		var out := rng.randf_range(9.0, 60.0) if i % 2 else rng.randf_range(30.0, 420.0)
		if s < PLAIN + 200.0:
			out += 40.0
		var p := x * Vector3(out * (1.0 if rng.randf() < 0.5 else -1.0), 0, 0)
		var tall := rng.randf_range(1.2, 4.5) if out < 60.0 else rng.randf_range(3.0, 26.0)
		spots.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.RIGHT, rng.randf_range(-0.25, 0.25)) * Basis.IDENTITY.scaled(Vector3(tall * 0.8, tall, tall * 0.8) / 4.0), Vector3(p.x, y - 0.2 - tall * 0.04, p.z)))
	mm.instance_count = spots.size()
	for i in spots.size():
		mm.set_instance_transform(i, spots[i])
	var n := MultiMeshInstance3D.new()
	n.multimesh = mm
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.layers = LAYER
	add_child(n)
	_chunks.append([n, PLAIN - 500.0, 99999.0])
	from = from


# ================================================================ the same city from far away

## The light over the streets there: what all of it stands in, and its feet fade into.
const TOWN := "uniform float reach = 1250.0; uniform vec2 block = vec2(112.0, 138.0);
vec3 streets(vec2 p) { return mix(vec3(0.120, 0.165, 0.250), vec3(0.026, 0.062, 0.130), smoothstep(0.05, 1.05, length(p / vec2(1.0, 0.8)) / reach)); }
"
## The ground of it: blocks, lamps along every street, traffic on the wide ones.
const TOWN_FLOOR := "shader_type spatial; render_mode unshaded, blend_mix, depth_draw_never, shadows_disabled;" + TOWN + "
varying vec2 p;
float h(vec2 q) { q = fract(q * vec2(0.1031, 0.1030)); q += dot(q, q.yx + 33.33); return fract((q.x + q.y) * q.x * 11.7 + q.y); }
void vertex() { p = VERTEX.xz; }
// a street: how bright so far from its middle (a: along it, px: metres to a pixel)
vec3 street(float d, float a, float id, vec2 px) {
	float big = step(mod(id + 40.0, 4.0), 0.5); float half_ = mix(5.0, 11.0, big); float w = max(half_, px.x);
	float lit = exp(-d * d / (w * w)) * half_ / w; float near = 1.0 - smoothstep(4.0, 11.0, max(px.x, px.y));
	float lamp = smoothstep(4.0 + px.x, 0.5, length(vec2(abs(d) - half_, (fract(a / 26.0) - 0.5) * 26.0)));
	float q = a / 58.0 + (d > 0.0 ? 1.0 : -1.0) * TIME * 0.5; float f = fract(q);
	float cw = max(2.2, px.x); float car = big * step(0.35, h(vec2(floor(q), id))) * smoothstep(0.0, 0.1, f) * smoothstep(0.55, 0.1, f) * exp(-pow(abs(d) - 4.5, 2.0) / (cw * cw)) * 2.2 / cw;
	return vec3(1.0, 0.66, 0.34) * (lit * (0.20 + 0.16 * big) * mix(0.75 + 0.5 * h(vec2(floor(a / 80.0), id)), 1.0, 0.4) + lamp * near * 0.9) + (d > 0.0 ? vec3(1.0, 0.24, 0.10) : vec3(1.0, 0.9, 0.74)) * car;
}
void fragment() {
	vec2 q = p / block; vec2 c = floor(q + 0.5); vec2 d = (q - c) * block; vec2 px = fwidth(p) + 0.01;
	float a = atan(p.x, p.y * 1.25); float k = length(p / vec2(1.0, 0.8)) / reach * (1.0 + 0.07 * sin(a * 3.0 + 1.0) + 0.05 * sin(a * 7.0));
	vec2 yard = floor(p / 23.0); float fine = 1.0 - smoothstep(6.0, 16.0, max(px.x, px.y));
	float win = step(0.80, h(yard)) * smoothstep(7.0 + px.x, 2.0, length((fract(p / 23.0) - 0.5) * 23.0)) * fine;
	float gone = smoothstep(1.02, 1.42, k); float out_ = 1.0 - smoothstep(1.3, 2.05, k);
	// (past the last houses the wide roads go on, thinner and thinner)
	vec2 wide = step(mod(c + 40.0, vec2(4.0)), vec2(0.5));
	vec3 on = street(d.x, p.y, c.x, px) * mix(1.0, wide.x, gone) + street(d.y, p.x, c.y, px.yx) * mix(1.0, wide.y, gone);
	float road = max(exp(-pow(d.x / 16.0, 2.0)) * wide.x, exp(-pow(d.y / 16.0, 2.0)) * wide.y);
	ALBEDO = streets(p) * (0.80 + 0.25 * h(floor(q) + 9.0)) + on + mix(vec3(1.0, 0.72, 0.42), vec3(0.45, 0.8, 1.0), step(0.93, h(yard))) * win * 0.35 * (1.0 - gone);
	ALPHA = max(1.0 - gone, road * out_ * 0.8);
}"

## The towers of it and the low houses between them: as SHADE, but their feet are in that light.
## (INSTANCE_CUSTOM: what a house is lit by, how high it was made, where it stands / reach)
static func _far_paint(reach: float) -> ShaderMaterial:
	var code := SHADE.replace("varying float id;", TOWN + "varying vec2 at; varying float id;") \
		.replace("id = UV2.x;", "float one = step(0.001, INSTANCE_CUSTOM.y); at = mix(VERTEX.xz, INSTANCE_CUSTOM.zw * reach, one); id = fract(UV2.x + INSTANCE_CUSTOM.x * one);") \
		.replace("high = VERTEX.y;", "high = VERTEX.y * mix(1.0, INSTANCE_CUSTOM.y, one);")
	code = code.left(code.rfind("}")) + "\tfloat deep_ = exp(-max(high - 5.0, 0.0) / 17.0); ALBEDO *= 1.0 - deep_; SPECULAR *= 1.0 - deep_; ROUGHNESS = mix(ROUGHNESS, 1.0, deep_);
	EMISSION = mix(EMISSION + vec3(1.0, 0.66, 0.34) * 0.10 * exp(-max(high, 0.0) / 40.0), streets(at), deep_ * 0.92);
}"
	return CineKit.shader_mat(code, {"cell": Vector2(7.0, 9.0), "lit": 1.6, "low": Vector3(-6.0, 70.0, 0.0), "sunk": 0.0, "reach": reach})


## A whole city round a point, as you see it coming down on it: some 200 towers,
## the highest in the middle, low houses in the blocks between them, the streets
## and what drives there. radius in metres.
static func skyline(up: Node3D, radius := 1500.0, count := 230, seed_ := 7) -> VetFlightCity:
	var c := VetFlightCity.new()
	up.add_child(c)
	c.rng.seed = seed_
	var paint_ := _far_paint(radius)
	var block := Vector2(112.0, 138.0)
	var full := {}
	var tips := []
	c._begin()
	for i in count:
		var k := pow(c.rng.randf(), 0.75)
		var a := c.rng.randf() * TAU
		var p := Vector3(sin(a), 0, cos(a) * 0.8) * radius * k
		var r := c.rng.randf_range(16.0, 34.0) * lerpf(1.3, 0.8, k)
		# (in its block, not on the street)
		var cell := (Vector2(p.x, p.z) / block).floor()
		var room := Vector2(maxf(block.x * 0.5 - 8.0 - r, 0.0), maxf(block.y * 0.5 - 8.0 - r, 0.0))
		var in_ := Vector2(p.x, p.z) - (cell + Vector2.ONE * 0.5) * block
		in_ = in_.clamp(-room, room)
		p.x = (cell.x + 0.5) * block.x + in_.x
		p.z = (cell.y + 0.5) * block.y + in_.y
		var tall := lerpf(430.0, 70.0, pow(k, 0.7)) * c.rng.randf_range(0.55, 1.25)
		c._tower(p, r, -6.0, tall, 5 + c.rng.randi() % 3)
		if not full.has(cell):
			full[cell] = []
		full[cell].append(Vector3(p.x, r, p.z))
		if tall > 230.0:
			tips.append([0.0, Vector3(p.x, tall + 3.0, p.z), 4.0, Color(1.0, 0.16, 0.08, 1.2)])
	c._moon()
	c._commit(paint_, 0, 1e6)
	c._glows(tips, 0, 1e6)
	c._low_town(radius, block, full, paint_)
	var pool := MeshInstance3D.new()
	var flat := PlaneMesh.new()
	flat.size = Vector2.ONE * radius * 4.2
	pool.mesh = flat
	pool.material_override = CineKit.shader_mat(TOWN_FLOOR, {"reach": radius, "block": block})
	pool.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pool.position = Vector3(0, 5.0, 0)
	c.add_child(pool)
	return c


## The low houses in the blocks of skyline(): four kinds, some 1500 of them in four draws.
func _low_town(radius: float, block: Vector2, full: Dictionary, mat: Material) -> void:
	var rows := [[], [], [], []]
	var n := Vector2i((Vector2(radius, radius * 0.8) * 1.3 / block).ceil())
	for ix in range(-n.x, n.x):
		for iz in range(-n.y, n.y):
			var cell := Vector2(ix, iz)
			for i in 6:
				var q := (cell + Vector2(0.23 + 0.54 * (i % 2), 0.19 + 0.31 * (i / 2))) * block + Vector2(rng.randf_range(-4.0, 4.0), rng.randf_range(-3.0, 3.0))
				var k := Vector2(q.x, q.y / 0.8).length() / radius
				var tall := lerpf(74.0, 13.0, smoothstep(0.1, 1.1, k)) * rng.randf_range(0.45, 1.25)
				var kind := rng.randi() % 4
				if rng.randf() > 1.18 - 0.95 * smoothstep(0.55, 1.25, k) or k > 1.27:
					continue
				if (full.get(cell, []) as Array).any(func(t: Vector3) -> bool: return Vector2(t.x - q.x, t.z - q.y).length() < t.y + 13.0):
					continue
				var s := rng.randf_range(0.75, 1.15)
				rows[kind].append([Transform3D(Basis(Vector3.UP, (rng.randi() % 4) * PI * 0.5).scaled_local(Vector3(s, tall / 40.0, s)), Vector3(q.x, 0, q.y)), Color(rng.randf(), tall / 40.0, q.x / radius, q.y / radius)])
	for kind in 4:
		_begin()
		match kind:
			0:
				_tower(Vector3.ZERO, 17.0, -4.0, 40.0, 5)
			1:
				_tower(Vector3.ZERO, 19.0, -4.0, 40.0, 6)
			2:
				_box(Transform3D(Basis.IDENTITY, Vector3(0, 18, 0)), Vector3(36, 44, 28), 0.3)
			_:
				_box(Transform3D(Basis.IDENTITY, Vector3(-6, 18, 0)), Vector3(22, 44, 36), 0.6)
				_box(Transform3D(Basis.IDENTITY, Vector3(11, 8, 6)), Vector3(14, 24, 22), 0.8)
		_st.generate_normals()
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = true
		mm.mesh = _st.commit()
		mm.instance_count = rows[kind].size()
		for i in rows[kind].size():
			mm.set_instance_transform(i, rows[kind][i][0])
			mm.set_instance_custom_data(i, rows[kind][i][1])
		var m := MultiMeshInstance3D.new()
		m.multimesh = mm
		m.material_override = mat
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.layers = LAYER
		add_child(m)
