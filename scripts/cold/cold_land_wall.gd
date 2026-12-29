class_name ColdLandWall
extends Node3D
## Cold Store Nine from the front: one long black wall, smooth, no windows,
## fourteen metres high and longer than you can see, its gate in the middle, the
## roofs of the store behind it, and one lit window at the very top: his office.
##
## It is built of some two thousand pieces that fit together without a gap. All
## of them are one mesh, and the shader moves them: from `fall()` on, a stretch
## of wall that is hit leans over its own foot and sinks, its pieces come loose
## one after another, drop, turn over and lie where they land. It costs one
## draw, is as smooth as the picture is fast, and comes out the same every time.
##
##   ColdLandWall.make(self, broken)   broken: it will have to fall today
##   clock = seconds                   where in its fall it is (below 0: it stands)
##   hits                              [[seconds, point], ...]: what goes off against it, and when

const Z := -118.0                   ## its face
const HIGH := 14.0
const THICK := 5.0
const HALF := 232.0                 ## how far it goes on to either side
const GATE := Vector2(18.0, 9.2)    ## in the middle of it
const STARTS := 3.4                 ## seconds after the first shell that the first stretch goes
const RUNS := 34.0                  ## metres a second it goes on to both sides
const CODE := "
shader_type spatial;
render_mode cull_back;
uniform sampler2D g : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform float clock = -1.0;
uniform float power = 1.0;
uniform float foot = -4.6;
uniform float face = -118.0;
uniform vec4 blast[24];
varying vec3 rp;
varying vec3 rn;
varying float raw;
varying float trim;
varying float lamp;
varying float hot;
varying vec3 got_to;                 // where it is on its way
varying vec4 side_;                  // where on its own face, 0 to 1, and how big that is
mat3 round_(vec3 a, float r) {
	float s = sin(r), c = cos(r), k = 1.0 - c;
	return mat3(vec3(c + a.x * a.x * k, a.y * a.x * k + a.z * s, a.z * a.x * k - a.y * s),
		vec3(a.x * a.y * k - a.z * s, c + a.y * a.y * k, a.z * a.y * k + a.x * s),
		vec3(a.x * a.z * k + a.y * s, a.y * a.z * k - a.x * s, c + a.z * a.z * k));
}
// A whole stretch of it: over its own foot, and down.
vec3 stretch(vec3 p, float t, float hinge, float lean, out mat3 r) {
	float u = t / 2.6;
	r = round_(vec3(1.0, 0.0, 0.0), lean * u * u * (0.35 + 0.65 * u));
	vec3 b = vec3(p.x, foot, hinge);
	return b + r * (p - b) - vec3(0.0, 0.62 * t * t, 0.0);
}
void vertex() {
	rp = VERTEX;
	rn = NORMAL;
	raw = COLOR.r;
	trim = COLOR.g;
	vec3 c = CUSTOM0.xyz;
	float tau = clock - CUSTOM0.w;
	// (his lamp line goes down with it, and out bit by bit)
	lamp = COLOR.b * (tau < -1.3 ? 1.0 : step(0.30 + 0.32 * max(tau, 0.0), fract(sin(floor(clock * 9.0) * 12.9 + floor(CUSTOM0.w * 7.0)) * 437.5)));
	hot = tau > 0.0 ? exp(-tau * 2.6) * (0.35 + 0.65 * UV2.y) : 0.0;
	side_ = CUSTOM2;
	vec3 p = VERTEX;
	if (clock > 0.0 && tau <= 0.0) {
		// (it shakes before it goes)
		float s = smoothstep(-0.9, 0.0, tau) * 0.07;
		p += vec3(sin(clock * 43.0 + c.x), sin(clock * 57.0 + c.x * 1.7), sin(clock * 37.0 + c.x * 0.6)) * s;
	}
	if (tau > 0.0) {
		vec3 rnd = CUSTOM1.xyz;
		float half_ = CUSTOM1.w;
		float leave = UV2.x;
		float ta = min(tau, leave);
		mat3 r;
		vec3 at = stretch(c, ta, UV.x, UV.y, r);
		vec3 off = r * (VERTEX - c);
		vec3 n = r * NORMAL;
		if (tau > leave) {
			mat3 r2;
			vec3 v = leave > 0.05 ? (at - stretch(c, ta - 0.05, UV.x, UV.y, r2)) / 0.05 : vec3(0.0);
			v += vec3(rnd.x * 1.4, 0.8 + rnd.y * 1.6, rnd.z * 1.2 + sign(UV.y) * 0.8) + UV2.y * vec3(rnd.x * 8.0, 7.0 + 5.0 * abs(rnd.y), 5.0 + 4.0 * rnd.z);
			float b = tau - leave;
			float rest = min(foot - 0.35 + 0.45 * rnd.y + 0.10 * half_ * abs(rnd.x) - 0.35 * UV2.y, at.y - 0.2);
			float k = 8.6;
			float down = (v.y + sqrt(max(v.y * v.y + 2.0 * k * (at.y - rest), 0.0))) / k;
			float f = min(b, down);
			float after = max(b - down, 0.0);
			at.xz += v.xz * f + v.xz * 0.16 * (1.0 - exp(-after * 5.0));
			float hop = after / 0.42;
			at.y = b < down ? at.y + v.y * b - 0.5 * k * b * b : rest + (hop < 1.0 ? 1.3 * abs(rnd.z) * hop * (1.0 - hop) : 0.0);
			vec3 ax = normalize(vec3(1.0, 0.30 * rnd.x, 0.34 * rnd.z));
			float was = UV.y * pow(ta / 2.6, 2.0);
			float to = (UV.y >= 0.0 ? 1.0 : -1.0) * (1.5708 + 0.30 * rnd.y) - was + UV2.y * 6.2832;
			float u = clamp(b / max(down, 0.01), 0.0, 1.0);
			float turned = to * (0.86 * u * (0.55 + 0.45 * u) + 0.14 * (1.0 - exp(-after * 6.0)));
			mat3 rr = round_(ax, turned);
			// (what lands goes to pieces and into the mud: under its own dust nobody sees it)
			off = rr * off * mix(1.0, 0.36 + 0.26 * abs(rnd.x), smoothstep(0.0, 1.4, after));
			// (what a shell knocks out goes to pieces at once, inside the fireball)
			off *= UV2.y > 0.0 ? mix(1.0, 0.34 + 0.16 * abs(rnd.z), smoothstep(0.0, 0.16, b)) : 1.0;
			n = rr * n;
		}
		p = at + off;
		NORMAL = n;
	}
	VERTEX = p;
	got_to = p;
}
void fragment() {
	vec3 an = abs(rn);
	vec2 q = an.y > 0.6 ? rp.xz : (an.x > an.z ? rp.zy : rp.xy);
	vec2 s = vec2(7.0, 3.5);
	q.y -= foot;
	q.x += floor(q.y / s.y) * 3.5;
	vec2 f = abs(fract(q / s) - 0.5) * s;
	vec2 wd = fwidth(q) + 0.004;
	vec2 e = smoothstep(s * 0.5 - 0.04 - wd, s * 0.5 - 0.02 + wd * 0.2, f);
	float seam = max(e.x, e.y) * clamp(0.10 / max(wd.x, wd.y), 0.0, 1.0);
	float tone = fract(sin(dot(floor(q / s), vec2(12.98, 78.23))) * 43758.5);
	float d = dot(texture(g, q * 0.045).rgb, vec3(0.333));
	vec3 col = mix(vec3(0.028, 0.034, 0.052), vec3(0.060, 0.070, 0.095), trim) * (0.85 + 0.3 * tone) * (0.7 + 0.6 * d);
	col *= 1.0 - 0.7 * seam;
	// (broken stone: rough, with paler grains and dark hollows in it)
	float grain = 0.5;
	if (raw > 0.5) {
		// (the picture's own middle is 0.25, and it seldom goes 0.1 off that)
		vec3 lump = vec3(texture(g, rp.xy * 0.13 + rp.zz * 0.11).g, texture(g, rp.zy * 0.17 + rp.xx * 0.07).g, texture(g, rp.xz * 0.15 + rp.yy * 0.09).g) - 0.24;
		NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(lump, 0.0)).xyz * 5.0);
		grain = clamp(0.5 + (lump.x + lump.y + texture(g, rp.xz * 0.43 + rp.yy * 0.37).g - 0.24) * 2.4, 0.0, 1.0);
	}
	vec3 inside = vec3(0.150, 0.140, 0.150) * (0.18 + 0.82 * grain);
	ALBEDO = mix(col, inside, raw);
	ROUGHNESS = mix(0.36 + 0.12 * tone, 0.95, raw);
	METALLIC = mix(0.55, 0.0, raw);
	SPECULAR = 0.5;
	vec3 glow = vec3(0.0);
	// (his lamp lines: a hand high, along the top and at the foot)
	if (lamp > 0.0 && rn.z > 0.5) {
		float y = rp.y - foot;
		float w = max(fwidth(rp.y), 0.02);
		float at_ = 1.0 - smoothstep(0.09, 0.09 + w * 1.4, abs(y - 12.6));
		float gap = step(0.06, fract(rp.x / 14.0));
		glow += vec3(0.80, 0.90, 1.0) * at_ * gap * power * 2.3 * clamp(0.18 / w, 0.25, 1.0);
	}
	// What goes off against it lights it.
	for (int i = 0; i < 24; i++) {
		float t = clock - blast[i].z;
		if (t > 0.0 && t < 1.6) {
			// (his window lies further back than the wall)
			vec3 o = got_to - vec3(blast[i].xy, face + (blast[i].y > foot + 18.0 ? -13.6 : 0.4));
			float r = blast[i].w;
			glow += vec3(1.0, 0.50, 0.20) * exp(-dot(o, o) / (r * r)) * exp(-t * 3.4) * (0.35 + 1.2 * d) * 1.5;
			glow += vec3(1.0, 0.42, 0.14) * exp(-dot(o, o) / (r * r * 0.05)) * exp(-t * 1.4) * 0.9;
		}
	}
	// Broken edges are hot, for less than a second.
	vec2 rim = min(side_.xy, 1.0 - side_.xy) * side_.zw;
	float edge = 1.0 - smoothstep(0.02, 0.30, min(rim.x, rim.y) + (grain - 0.5) * 0.45);
	glow += vec3(1.0, 0.36, 0.10) * raw * hot * edge * 2.2;
	EMISSION = glow;
}
"

var clock := -1.0:
	set(v):
		clock = v
		_mat.set_shader_parameter("clock", v)
		if _window != null:
			_window.visible = lit and v < 2.0
var lit := true                     ## is somebody in the office
var hits: Array = []
var pieces := 0
var foot := ColdLand.LOW
var _mat: ShaderMaterial
var _window: MeshInstance3D
var _rng := RandomNumberGenerator.new()
var _vs := PackedVector3Array()
var _ns := PackedVector3Array()
var _cs := PackedColorArray()
var _c0 := PackedFloat32Array()
var _c1 := PackedFloat32Array()
var _c2 := PackedFloat32Array()
var _uv := PackedVector2Array()
var _uv2 := PackedVector2Array()
var _idx := PackedInt32Array()


static func make(up: Node3D, broken: bool, lit_ := true, nearer := 0.0) -> ColdLandWall:
	var w := ColdLandWall.new()
	w.position.z = nearer
	w.name = "BlackWall"
	w.lit = lit_
	up.add_child(w)
	w._build(broken)
	return w


func _build(broken: bool) -> void:
	_rng.seed = 99
	_mat = CineKit.shader_mat(CODE, {"g": load(LiveSet.GRIME), "foot": foot, "face": Z})
	if broken:
		_plan()
	var fine := broken
	var g := GATE.x * 0.5
	var top := foot + HIGH
	# The wall: small pieces where you see it go, big ones out where the dust has it.
	for e in [[-HALF, -110.0, 9.0], [-110.0, -g, 3.3], [g, 110.0, 3.3], [110.0, HALF, 9.0]]:
		_block(Vector3(e[0], foot, Z - THICK), Vector3(e[1], top, Z), Vector3(e[2] if fine else 40.0, 2.7 if fine else 20.0, 2.5 if fine else 9.0), 1.0, 0.0)
	_block(Vector3(-g, foot + GATE.y, Z - THICK), Vector3(g, top, Z), Vector3(3.0 if fine else 40.0, 2.4 if fine else 9.0, 2.5 if fine else 9.0), 1.0, 0.0)
	# The gate: set back, in a frame that stands out.
	_block(Vector3(-g, foot, Z - 3.4), Vector3(g, foot + GATE.y, Z - 1.9), Vector3(3.0 if fine else 40.0, 3.0 if fine else 9.0, 9.0), 0.0, 1.0)
	for s in [-1.0, 1.0]:
		_block(Vector3(minf(s * g, s * (g + 1.6)), foot, Z - 0.4), Vector3(maxf(s * g, s * (g + 1.6)), foot + GATE.y + 1.4, Z + 1.0), Vector3(9.0, 3.6 if fine else 40.0, 9.0), 0.0, 1.0)
	_block(Vector3(-g, foot + GATE.y, Z - 0.4), Vector3(g, foot + GATE.y + 1.4, Z + 1.0), Vector3(4.5 if fine else 40.0, 9.0, 9.0), 0.0, 1.0)
	# The store behind it, and his office on top of that, with the roof his ship stands on.
	_block(Vector3(-64.0, foot, Z - 48.0), Vector3(78.0, foot + 18.5, Z - THICK - 1.0), Vector3(6.4, 5.0, 11.0) if fine else Vector3(200, 50, 90), 0.0, 0.0)
	_block(Vector3(-26.0, foot + 18.5, Z - 44.0), Vector3(20.0, foot + 25.5, Z - 14.0), Vector3(5.2, 3.6, 10.0) if fine else Vector3(200, 50, 90), 0.0, 0.35)
	_block(Vector3(-27.0, foot + 25.5, Z - 45.0), Vector3(21.0, foot + 26.3, Z - 13.0), Vector3(6.0, 9.0, 11.0) if fine else Vector3(200, 50, 90), 0.0, 1.0)
	_commit()
	# His window.
	_window = MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(13.0, 1.5)
	_window.mesh = q
	_window.material_override = Models.glow(Color("d4e4ff"), 1.5)
	_window.position = Vector3(-6.0, foot + 22.6, Z - 13.9)
	_window.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_window.visible = lit
	add_child(_window)


## What hits it, and when, and out of which tank ([seconds, point, tank]): three
## salvos that run along the row from the middle out, each tank at what stands
## before it, and then everybody as fast as he can, further and further out as it
## goes down. Two of them go to the window at the top.
func _plan() -> void:
	hits = []
	var row := [3, 4, 2, 5, 1, 6, 0, 7]
	for k in 3:
		for i in 8:
			var x: float = float(ColdLandGuns.AT[row[i]]) * (0.8 + 0.45 * k) + _rng.randf_range(-3.0, 3.0)
			hits.append([0.75 + k * 1.28 + i * 0.085 + _rng.randf() * 0.03, Vector3(x, foot + _rng.randf_range(2.5, 11.5), Z + 0.4), row[i]])
	for i in 36:
		var t := 4.62 + i * 0.142 + _rng.randf() * 0.06
		var g: int = row[(i * 3) % 8]
		var s := signf(float(ColdLandGuns.AT[g]))
		var x := s * clampf((t - STARTS + 0.6) * RUNS * _rng.randf_range(0.30, 1.0), 4.0, 140.0)
		hits.append([t, Vector3(x, foot + _rng.randf_range(1.0, 10.0), Z + 0.4), g])
	hits[17][1] = Vector3(-8.0, foot + 22.5, Z - 13.6)
	hits[25][1] = Vector3(3.0, foot + 21.0, Z - 13.6)
	hits.sort_custom(func(a, b): return a[0] < b[0])


## Tell the shader which ones are going off now (it knows of 24).
func light(t: float) -> void:
	var now := []
	for h in hits:
		if t >= float(h[0]) - 0.1 and t < float(h[0]) + 1.6:
			now.append(Vector4(h[1].x, h[1].y, h[0], 9.0))
	while now.size() < 24:
		now.append(Vector4(0, 0, 999.0, 1.0))
	_mat.set_shader_parameter("blast", now.slice(0, 24))


## When the stretch at x goes.
func goes(x: float) -> float:
	var part := roundi(x / 15.0)
	var own := fposmod(sin(part * 12.9898 + 4.0) * 43758.5453, 1.0)
	return STARTS + absf(part * 15.0) / RUNS + own * 0.9


## One solid block, cut into pieces of about `cell`.
func _block(a: Vector3, b: Vector3, cell: Vector3, lamp: float, trim: float) -> void:
	var s := b - a
	var n := Vector3i(maxi(1, roundi(s.x / cell.x)), maxi(1, roundi(s.y / cell.y)), maxi(1, roundi(s.z / cell.z)))
	var step := Vector3(s.x / n.x, s.y / n.y, s.z / n.z)
	# The corners all pieces share, each a little off its place.
	var pts := PackedVector3Array()
	var w := n.x + 1
	var h := n.y + 1
	for k in n.z + 1:
		for j in h:
			for i in w:
				var p := a + Vector3(i, j, k) * step
				if i > 0 and i < n.x:
					p.x += _rng.randf_range(-0.3, 0.3) * step.x
				if j > 0 and j < n.y:
					p.y += _rng.randf_range(-0.3, 0.3) * step.y
				if k > 0 and k < n.z:
					p.z += _rng.randf_range(-0.2, 0.2) * step.z
				pts.append(p)
	var hinge := b.z if b.z > Z - 6.0 else b.z - s.z * 0.3
	for k in n.z:
		for j in n.y:
			for i in n.x:
				var o := (k * h + j) * w + i
				var c := [pts[o], pts[o + 1], pts[o + w], pts[o + w + 1], pts[o + w * h], pts[o + w * h + 1], pts[o + w * h + w], pts[o + w * h + w + 1]]
				_piece(c, [i == 0, i == n.x - 1, j == 0, j == n.y - 1, k == 0, k == n.z - 1], hinge, lamp, trim, (j + 0.5) / n.y)


const FACES := [[0, 4, 6, 2], [1, 3, 7, 5], [0, 1, 5, 4], [2, 6, 7, 3], [0, 2, 3, 1], [4, 5, 7, 6]]
const OUT := [Vector3.LEFT, Vector3.RIGHT, Vector3.DOWN, Vector3.UP, Vector3.FORWARD, Vector3.BACK]

func _piece(c: Array, outer: Array, hinge: float, lamp: float, trim: float, up: float) -> void:
	var broken := not hits.is_empty()
	var mid := Vector3.ZERO
	for p: Vector3 in c:
		mid += p / 8.0
	var part := roundi(mid.x / 15.0)
	var t0 := goes(mid.x) + clampf((Z - 8.0 - mid.z) * 0.035, 0.0, 1.4) if broken else 999.0
	# Most stretches come down towards us, some fall away from us.
	var own := fposmod(sin(part * 78.233 + 1.0) * 43758.5453, 1.0)
	var lean := (0.75 + 0.45 * own) * (1.0 if own > 0.3 else -0.75)
	# The lowest give first, under all the rest.
	var leave := lerpf(0.35, 2.3, pow(up, 0.75)) + _rng.randf_range(-0.3, 0.45)
	var kick := 0.0
	for h in hits:
		if (h[1] as Vector3).distance_to(mid) < 2.7 and mid.z > Z - 6.0 and float(h[0]) < t0:
			t0 = h[0]
			leave = 0.0
			kick = _rng.randf_range(0.6, 1.0)
	var rnd := [_rng.randf_range(-1, 1), _rng.randf_range(-1, 1), _rng.randf_range(-1, 1)]
	var size := (c[7] as Vector3).distance_to(c[0]) * 0.5
	pieces += 1
	for f in 6:
		if not outer[f] and not broken:
			continue
		if f == 2 and outer[f]:
			continue
		var q: Array = FACES[f]
		var nn: Vector3 = OUT[f]
		if not outer[f]:
			nn = -((c[q[1]] as Vector3) - (c[q[0]] as Vector3)).cross((c[q[2]] as Vector3) - (c[q[0]] as Vector3)).normalized()
			if nn.dot(OUT[f]) < 0.0:
				nn = -nn
		var base := _vs.size()
		var turned := ((c[q[1]] as Vector3) - (c[q[0]] as Vector3)).cross((c[q[2]] as Vector3) - (c[q[0]] as Vector3)).dot(nn) > 0.0
		var wide := (c[q[0]] as Vector3).distance_to(c[q[1]])
		var high := (c[q[1]] as Vector3).distance_to(c[q[2]])
		for i in 4:
			_vs.append(c[q[i]])
			_ns.append(nn)
			_cs.append(Color(0.0 if outer[f] else 1.0, trim, lamp))
			_uv.append(Vector2(hinge, lean))
			_uv2.append(Vector2(maxf(leave, 0.0), kick))
			_c0.append_array([mid.x, mid.y, mid.z, t0])
			_c1.append_array([rnd[0], rnd[1], rnd[2], size])
			_c2.append_array([1.0 if i in [1, 2] else 0.0, 1.0 if i in [2, 3] else 0.0, wide, high])
		_idx.append_array([base, base + 2, base + 1, base, base + 3, base + 2] if turned else [base, base + 1, base + 2, base, base + 2, base + 3])


func _commit() -> void:
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = _vs
	arr[Mesh.ARRAY_NORMAL] = _ns
	arr[Mesh.ARRAY_COLOR] = _cs
	arr[Mesh.ARRAY_TEX_UV] = _uv
	arr[Mesh.ARRAY_TEX_UV2] = _uv2
	arr[Mesh.ARRAY_CUSTOM0] = _c0
	arr[Mesh.ARRAY_CUSTOM1] = _c1
	arr[Mesh.ARRAY_CUSTOM2] = _c2
	arr[Mesh.ARRAY_INDEX] = _idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) | (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT) | (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM2_SHIFT))
	var m := MeshInstance3D.new()
	m.name = "Pieces"
	m.mesh = mesh
	m.material_override = _mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.extra_cull_margin = 40.0
	add_child(m)
	for a in [_vs, _ns, _cs, _c0, _c1, _c2, _uv, _uv2, _idx]:
		a.clear()
