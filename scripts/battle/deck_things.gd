class_name DeckThings
extends RefCounted
## What is built into a boarded ship's deck: the crew's desks, the wall station,
## the war table, the bridge's table, the hatches of the escape pods and the coils
## round the ion cannon. DeckLook says where they go.
##
## The battle looks down on them from 25 metres, a killing shot from two: so big
## shapes first, then keys and screens that hold up close.

const WARM := Color("ffb050")
const COOL := Color("5fd0ff")
const PALE := Color("dbe7ff")
const RED := Color("ff5327")

## The stars on the war table's glass: rings, spokes, a few lanes between worlds.
const CHART := "
shader_type spatial;
render_mode unshaded, shadows_disabled;
uniform vec4 tint : source_color = vec4(0.42, 0.74, 1.0, 1.0);
uniform float radius = 1.9;
varying vec2 at;
void vertex() { at = VERTEX.xz; }
float line(float d, float w) { float a = fwidth(d) + 0.0005; return (1.0 - smoothstep(w, w + a * 1.5, abs(d))) * clamp(w * 2.0 / a, 0.35, 1.0); }
vec2 world(float i) { float a = i * 2.39996 + 0.7; return vec2(cos(a), sin(a)) * sqrt((i + 0.6) / 13.0) * 0.86; }
float seg(vec2 p, vec2 a, vec2 b) { vec2 d = b - a; return length(p - a - d * clamp(dot(p - a, d) / dot(d, d), 0.0, 1.0)); }
void fragment() {
	vec2 p = at / radius;
	float r = length(p);
	float a = atan(p.y, p.x);
	float lit = 0.0;
	for (float i = 1.0; i < 5.0; i += 1.0) lit += line(r - i * 0.24, 0.0016) * 0.30;
	float spoke = abs(fract(a / 6.28318 * 12.0 + 0.5) - 0.5) / 12.0 * 6.28318 * r;
	lit += line(spoke, 0.0014) * 0.16 * step(0.12, r) * step(r, 0.96);
	float tick = abs(fract(a / 6.28318 * 72.0 + 0.5) - 0.5) / 72.0 * 6.28318 * r;
	lit += line(tick, 0.0022) * step(0.925, r) * step(r, 0.96) * 0.8;
	lit += line(r - 0.965, 0.004) * 0.9;
	vec3 col = vec3(0.0);
	vec2 was = world(0.0);
	for (float i = 0.0; i < 13.0; i += 1.0) {
		vec2 w = world(i);
		float d = length(p - w);
		bool theirs = mod(i * 7.0, 5.0) < 2.0;
		vec3 c = theirs ? vec3(1.0, 0.30, 0.16) : tint.rgb;
		col += c * (1.0 - smoothstep(0.010, 0.016, d)) * 1.1;
		col += c * line(d - 0.030, 0.0022) * 0.7;
		col += c * exp(-d * 26.0) * 0.16;
		if (i > 0.0 && mod(i, 4.0) > 0.5) {
			float s = seg(p, was, w);
			float run = 0.45 + 0.55 * smoothstep(0.30, 0.0, abs(fract(length(p - was) * 3.0 - TIME * 0.25) - 0.5));
			lit += line(s, 0.0018) * 0.45 * run;
		}
		was = w;
	}
	float swept = fract((a - TIME * 0.35) / 6.28318);
	float wash = 0.075 + 0.07 * exp(-r * r * 2.5) + 0.10 * pow(swept, 9.0);
	float ripple = smoothstep(0.35, 0.0, abs(fract(r * 5.0 - TIME * 0.35) - 0.5)) * 0.018;
	ALBEDO = vec3(0.004, 0.010, 0.018) + tint.rgb * (lit * 0.85 + wash + ripple) * step(r, 0.99) + col;
}
"

## A world in light: its seas dark, its land brighter, a net of lines round it.
const GLOBE := "
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, fog_disabled;
uniform vec4 tint : source_color = vec4(0.42, 0.74, 1.0, 1.0);
varying vec3 at;
void vertex() { at = normalize(VERTEX); }
float hash(vec3 p) { return fract(sin(dot(p, vec3(127.1, 311.7, 74.7))) * 43758.5453); }
float noise(vec3 p) {
	vec3 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash(i), hash(i + vec3(1,0,0)), f.x), mix(hash(i + vec3(0,1,0)), hash(i + vec3(1,1,0)), f.x), f.y),
		mix(mix(hash(i + vec3(0,0,1)), hash(i + vec3(1,0,1)), f.x), mix(hash(i + vec3(0,1,1)), hash(i + vec3(1,1,1)), f.x), f.y), f.z);
}
float line(float d, float w) { float a = fwidth(d); return (1.0 - smoothstep(w, w + a * 1.5, abs(d))) * clamp(w * 2.0 / a, 0.2, 1.0); }
void fragment() {
	vec3 p = normalize(at);
	float n = noise(p * 2.3 + 3.0) * 0.6 + noise(p * 5.1) * 0.28 + noise(p * 11.0) * 0.12;
	float land = smoothstep(0.50, 0.53, n);
	float shore = 1.0 - smoothstep(0.0, 0.012 + fwidth(n), abs(n - 0.515));
	float lat = asin(clamp(p.y, -1.0, 1.0));
	float lon = atan(p.z, p.x);
	float net = line(abs(fract(lat / 3.14159 * 9.0) - 0.5), 0.012);
	if (abs(p.y) < 0.96 && abs(abs(lon) - 3.14159) > 0.05) net = max(net, line(abs(fract(lon / 6.28318 * 18.0) - 0.5), 0.012));
	float edge = pow(1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), 2.4);
	float beat = 0.95 + 0.05 * sin(TIME * 23.0) * sin(TIME * 3.1);
	ALBEDO = tint.rgb * (0.045 + land * 0.17 + shore * 0.34 + net * 0.13 + edge * 0.75) * beat;
}
"

## The charge between a coil's ribs: threads of it running round.
const CHARGE := "
shader_type spatial;
render_mode unshaded, shadows_disabled;
uniform vec4 tint : source_color = vec4(0.31, 0.78, 1.0, 1.0);
varying vec3 at;
void vertex() { at = VERTEX; }
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}
void fragment() {
	float a = atan(at.z, at.x);
	float round_ = a * 4.0;
	float y = at.y * 9.0;
	float sway = noise(vec2(round_ * 1.7 + TIME * 1.9, y * 0.3)) - 0.5;
	float one = abs(fract(y + sway * 1.6 + noise(vec2(round_ * 5.0 - TIME * 3.0, 4.0)) * 0.5) - 0.5);
	float thread = exp(-one * one * 90.0);
	float body = 0.34 + 0.40 * noise(vec2(round_ * 2.0 - TIME * 0.9, y));
	ALBEDO = tint.rgb * (body + thread * 1.1) + vec3(0.7, 0.95, 1.0) * thread * thread * 0.9;
}
"

## A small ship in light whose plates are flat: each side as bright as it faces up.
const SMALL := "
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform vec4 tint : source_color = vec4(1.0, 0.30, 0.16, 1.0);
varying vec3 way;
void vertex() { way = normalize(mat3(MODEL_MATRIX) * NORMAL); }
void fragment() {
	float rim = pow(1.0 - abs(dot(normalize(NORMAL), normalize(VIEW))), 2.0);
	ALBEDO = tint.rgb * (0.34 + 0.30 * way.y + 0.16 * way.x + rim * 0.5) * (0.94 + 0.06 * sin(TIME * 23.0));
}
"

## A hologram's slow turn.
class Turn:
	extends Node3D
	var by := 0.12

	func _process(delta: float) -> void:
		rotate_y(by * delta)


static var _made := {}      # what every ship has the same of: name -> Material or PackedScene


static func _shader(name: String, code: String, params := {}) -> ShaderMaterial:
	if not _made.has(name):
		_made[name] = CineKit.shader_mat(code, params)
	return _made[name]


static func _holo(tint: Color, strength := 1.0) -> ShaderMaterial:
	var key := "holo%s%.1f" % [tint.to_html(), strength]
	if not _made.has(key):
		var m := ShaderMaterial.new()
		m.shader = RoomScreens._shader("holo", RoomScreens.HOLO_SHADER)
		m.set_shader_parameter("tint", tint)
		m.set_shader_parameter("strength", strength)
		_made[key] = m
	return _made[key]


static func _screen(parent: Node3D, x: Transform3D, size: Vector2, mode: int, tint: Color, seed_: float) -> void:
	var key := "screen%d%s%.0f%.2f" % [mode, tint.to_html(), seed_, size.x / size.y]
	if not _made.has(key):
		_made[key] = RoomScreens.screen_material(mode, tint, seed_, size.x / size.y)
	var q := QuadMesh.new()
	q.size = size
	var m := MeshInstance3D.new()
	m.mesh = q
	m.material_override = _made[key]
	m.transform = x
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(m)


# ================================================================ desks

## A desk you stand at, on its +z side: a slope of keys, a screen laid back behind
## it, vents and lamps at its back. `metal`: the ship's; `n`: which one of them it
## is (what is on its screens and keys). Two alike share their meshes, so Shards
## cuts them once.
static func desk(metal: Color, n: int, wide := 1.24) -> Node3D:
	var key := "desk%s%d_%.2f" % [metal.to_html(), n, wide]
	if not _made.has(key):
		var one := _desk(metal, n, wide)
		for part in one.find_children("*", "", true, false):
			part.owner = one
		var kept := PackedScene.new()
		kept.pack(one)
		one.free()
		_made[key] = kept
	return (_made[key] as PackedScene).instantiate()


static func _desk(metal: Color, n: int, wide: float) -> Node3D:
	var root := Node3D.new()
	var h := RangeKit.Heap.new([])
	var body := metal.lightened(0.20)
	var dark := metal.darkened(0.25)
	var side := Basis(Vector3.BACK, Vector3.UP, Vector3.LEFT)       # (a profile, z and y, cut across it)
	var prof := func(pts: Array, w: float, mid: float, col: Color) -> void:
		BrigKit.fine(h, RangeKit.cut(PackedVector2Array(pts), w), Transform3D(side, Vector3(mid, 0, 0)), col)
	prof.call([Vector2(-0.34, 0.0), Vector2(0.20, 0.0), Vector2(0.20, 0.09), Vector2(0.25, 0.13), Vector2(0.27, 0.60), Vector2(0.39, 0.72), Vector2(0.40, 0.78), Vector2(0.03, 0.90), Vector2(-0.24, 1.10), Vector2(-0.33, 1.08), Vector2(-0.36, 0.98), Vector2(-0.32, 0.12)], wide - 0.12, 0.0, body)
	for s: float in [-1.0, 1.0]:
		prof.call([Vector2(-0.38, 0.0), Vector2(0.27, 0.0), Vector2(0.31, 0.12), Vector2(0.32, 0.58), Vector2(0.43, 0.70), Vector2(0.44, 0.81), Vector2(0.05, 0.945), Vector2(-0.23, 1.15), Vector2(-0.36, 1.13), Vector2(-0.41, 0.99)], 0.06, s * (wide / 2.0 - 0.03), dark)
	BrigKit.fine(h, ShipKit.box(Vector3(wide - 0.10, 0.09, 0.50)), Transform3D(Basis.IDENTITY, Vector3(0, 0.045, -0.06)), Color("14181d"))
	# the front: two doors with a gap between them, the lamp under the lip
	for s: float in [-1.0, 1.0]:
		var w := wide / 2.0 - 0.12
		h.add(LampKit.plate(Vector2(w - 0.02, 0.36), {"high": 0.016, "round": 0.02, "paint": body.lightened(0.06)}), Transform3D(Basis(Vector3.RIGHT, -0.04), Vector3(s * w / 2.0, 0.36, 0.262)))
	LampKit.strip(h, Transform3D.IDENTITY, Vector3(wide - 0.24, 0.022, 0.012), Vector3(0, 0.637, 0.31), WARM if n % 3 == 0 else COOL, 1.4, {"out": Vector3(0, -0.45, 0.9).normalized(), "each": 1.4, "throw": 0.16})
	# its slope of keys
	var tilt := atan2(0.12, 0.37)
	var top := Transform3D(Basis(Vector3.RIGHT, tilt), Vector3(0, 0.842, 0.21))
	var list := []
	var cols := int((wide - 0.30) / 0.088)
	for i in cols:
		for j in 3:
			var k := (i * 7 + j * 5 + n * 3) % 11
			var on := k < 5
			list.append([Vector2((i - (cols - 1) / 2.0) * 0.088, (1 - j) * 0.072), Vector2(0.066, 0.050), [COOL, PALE, WARM, COOL, RED][k] if on else BrigKit.CAP, (i * 3 + j * 11 + n) % 40 if on else -1, on and k == 2])
	LampKit.add_keys(h, top * Transform3D(LampKit.FLAT, Vector3.ZERO), LampKit.keys(Vector2(wide - 0.22, 0.246), list))
	# the screen behind it, in its frame, a round dial's lamp either side
	var lean := atan2(0.20, 0.27)
	var up := Transform3D(Basis(Vector3.RIGHT, lean) * LampKit.FLAT, Vector3(0, 1.002, -0.103))
	var sw := wide - 0.44
	h.add(LampKit.plate(Vector2(sw + 0.07, 0.31), {"high": 0.020, "round": 0.02, "paint": Color("1a1f26")}), up, null, false)
	for s: float in [-1.0, 1.0]:
		for t: float in [-0.08, 0.0, 0.08]:
			h.add(LampKit.stud(0.016, [WARM, COOL, RED][(n + int(t * 13.0) + 3) % 3], 1.3, {"throw": 0.05}), up * Transform3D(Basis.IDENTITY, Vector3(s * (sw / 2.0 + 0.085), t, 0.004)), null, false)
	_screen(root, up * Transform3D(Basis.IDENTITY, Vector3(0, 0, 0.0225)), Vector2(sw, 0.25), n % 4, COOL if n % 3 != 0 else WARM, float(n % 5))
	# its back: a vent and the cables down to the deck
	h.add(LampKit.plate(Vector2(wide - 0.30, 0.44), {"high": 0.014, "round": 0.02, "paint": dark}), Transform3D(Basis(Vector3.UP, PI) * Basis(Vector3.RIGHT, 0.02), Vector3(0, 0.62, -0.342)))
	for i in 6:
		BrigKit.fine(h, ShipKit.box(Vector3(wide - 0.44, 0.022, 0.03)), Transform3D(Basis(Vector3.RIGHT, 0.5), Vector3(0, 0.47 + i * 0.058, -0.362)), Color("14181d"), false)
	for s: float in [-1.0, 1.0]:
		h.add(RangeKit.cable(PackedVector3Array([Vector3(s * 0.22, 0.36, -0.33), Vector3(s * 0.23, 0.20, -0.40), Vector3(s * 0.28, 0.04, -0.42), Vector3(s * 0.40, 0.02, -0.44)]), 0.018), Transform3D.IDENTITY, ShipKit.metal(Color("14181d"), 0.1, 0.8), false)
	h.done(root)
	return root


## The security console: a desk with a board of three screens standing over it, its
## back to the wall.
static func station(metal: Color) -> Node3D:
	var root := desk(metal, 4, 1.3)
	var h := RangeKit.Heap.new([])
	var body := metal.lightened(0.20)
	var back := Transform3D(Basis(Vector3.RIGHT, -0.30), Vector3(0, 1.42, -0.30))
	BrigKit.fine(h, ShipKit.box(Vector3(1.24, 0.62, 0.07)), back, body)
	for s: float in [-1.0, 1.0]:
		BrigKit.fine(h, ShipKit.box(Vector3(0.05, 0.68, 0.11)), back * Transform3D(Basis.IDENTITY, Vector3(s * 0.62, 0, 0.0)), metal.darkened(0.25))
		BrigKit.fine(h, ShipKit.box(Vector3(0.10, 0.34, 0.08)), Transform3D(Basis.IDENTITY, Vector3(s * 0.40, 1.10, -0.28)), metal.darkened(0.25))
	LampKit.strip(h, back, Vector3(1.10, 0.020, 0.012), Vector3(0, 0.285, 0.040), COOL, 1.3, {"out": Vector3.BACK, "each": 1.4, "throw": 0.12})
	for k in 3:
		var w: float = [0.32, 0.42, 0.32][k]
		var at := back * Transform3D(Basis.IDENTITY, Vector3([-0.40, 0.0, 0.40][k], -0.03, 0.035))
		h.add(LampKit.plate(Vector2(w + 0.045, 0.49 if k == 1 else 0.40), {"high": 0.018, "round": 0.018, "paint": Color("1a1f26"), "screws": false}), at, null, false)
		_screen(root, at * Transform3D(Basis.IDENTITY, Vector3(0, 0, 0.0205)), Vector2(w, 0.44 if k == 1 else 0.35), [3, 1, 0][k], COOL, float(k + 1))
	h.done(root)
	return root


# ================================================================ tables

## The bridge's round table with the ship herself over it. `ship`: her class.
static func bridge_table(metal: Color, ship: String) -> Node3D:
	var root := Node3D.new()
	var h := RangeKit.Heap.new([])
	_drum(h, metal, 0.80, 0.84, 9)
	h.done(root)
	_glass(root, 0.54, 0.845)
	var turn := Turn.new()
	turn.name = "Holo"
	turn.position.y = 1.42
	root.add_child(turn)
	var file := "res://assets/models/%s.glb" % ship
	if ResourceLoader.exists(file):
		_ship(turn, file, Vector3.ZERO, 0.0, 1.15, _holo(COOL, 0.42))
	_lamp(root, 1.6, 6.0, 1.2)
	return root


## The table in the operations room, 4.8 m across: the war on its glass and a world
## with both fleets over it. `theirs`: the class of ship you are aboard.
static func war_table(metal: Color, theirs: String) -> Node3D:
	var root := Node3D.new()
	var h := RangeKit.Heap.new([])
	_drum(h, metal, 2.42, 0.94, 12)
	h.done(root)
	_glass(root, 1.86, 0.945)
	var turn := Turn.new()
	turn.name = "Holo"
	turn.by = 0.07
	turn.position.y = 2.0
	root.add_child(turn)
	var ball := SphereMesh.new()
	ball.radius = 0.52
	ball.height = 1.04
	ball.radial_segments = 48
	ball.rings = 24
	_air(turn, ball, Transform3D.IDENTITY, _shader("globe", GLOBE))
	var lines := RangeKit.Heap.new([])
	var tip := Basis.from_euler(Vector3(0.18, 0, 0.10))
	for r: float in [0.90, 1.30, 1.70]:
		lines.add(BrigKit.ghost_ring(r, 0.010, 72), Transform3D(tip, Vector3.ZERO), _shader("air", BrigKit.AIR, {"tint": COOL, "power": 0.55}), false)
	var ours := RangeKit.Heap.new([])
	var red := _shader("small", SMALL)
	var file := "res://assets/models/%s.glb" % (theirs if theirs in ["providence", "recusant", "subjugator"] else "providence")
	for i in 9:
		var r: float = [0.90, 1.30, 1.70][i % 3]
		var a := i * 2.39996 + 0.4
		var at := tip * Vector3(cos(a) * r, 0.0, sin(a) * r)
		if i % 3 == 1:
			_wedge(ours, Transform3D(tip * Basis(Vector3.UP, -a), at), 0.50, red)
		else:
			_ship(turn, file, at, -a, 0.52, _holo(COOL, 0.8))
	lines.done(turn)
	ours.done(turn)
	for m: MeshInstance3D in turn.find_children("*", "MeshInstance3D", true, false):
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_lamp(root, 2.0, 8.0, 1.6)
	return root


## A round table's body, its top `y` high and r across: a foot, a waist with lamps
## round it, a rim with a tray of keys and a small lamp for each of `n` places.
static func _drum(h: RangeKit.Heap, metal: Color, r: float, y: float, n: int) -> void:
	var seg := n * 5 if r < 1.2 else n * 4
	var body := metal.lightened(0.20)
	var k := minf(r / 1.2, 1.0)
	BrigKit.fine(h, BrigKit.arc([Vector2(r * 0.86, 0.0), Vector2(r * 0.86, 0.10), Vector2(r * 0.82, 0.13)], 0, 360, seg), Transform3D.IDENTITY, metal.darkened(0.25))
	BrigKit.fine(h, BrigKit.arc([Vector2(r * 0.76, 0.10), Vector2(r * 0.72, 0.42), Vector2(r * 0.80, y - 0.26)], 0, 360, seg), Transform3D.IDENTITY, metal)
	BrigKit.fine(h, BrigKit.arc([Vector2(r * 0.80, y - 0.27), Vector2(r * 0.96, y - 0.20), Vector2(r, y - 0.16), Vector2(r, y - 0.05), Vector2(r - 0.03, y - 0.02), Vector2(r - 0.03 - 0.40 * k, y + 0.035), Vector2(r - 0.06 - 0.42 * k, y + 0.045), Vector2(r - 0.08 - 0.42 * k, y - 0.01), Vector2(0.0, y - 0.01)], 0, 360, seg), Transform3D.IDENTITY, body)
	# (its lamps: in the waist, under the rim's lip)
	LampKit.hoop(h, Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(0, y - 0.105, 0)), r, COOL, 1.3, {"out": true, "each": 0.42 if r > 1.2 else 0.17, "wide": 0.030, "throw": 0.05})
	for i in n:
		var a := (i + 0.5) * TAU / n
		var turn := Basis(Vector3.UP, a)
		# a rib up its waist
		BrigKit.fine(h, RangeKit.cut(PackedVector2Array([Vector2(r * 0.70, 0.06), Vector2(r * 0.88, 0.06), Vector2(r * 0.82, 0.30), Vector2(r * 0.88, y - 0.20), Vector2(r * 0.70, y - 0.20)]), 0.09 * k), Transform3D(turn * Basis(Vector3.BACK, Vector3.UP, Vector3.LEFT), Vector3.ZERO), metal.darkened(0.15))
		# the keys of whoever stands there
		var b := i * TAU / n
		var slope := atan2(0.055, 0.40 * k)
		var rim := Transform3D(Basis(Vector3.UP, b) * Basis(Vector3.RIGHT, slope), Basis(Vector3.UP, b) * Vector3(0, y + 0.010, r - 0.03 - 0.21 * k))
		var wide := minf(TAU * (r - 0.3 * k) / n * 0.62, 0.78)
		var cols := maxi(3, int((wide - 0.04) / 0.085))
		var list := []
		for c in cols:
			for j in 2:
				var on := (c * 5 + j * 3 + i * 2) % 7 < 3
				list.append([Vector2((c - (cols - 1) / 2.0) * 0.085, (0.5 - j) * 0.095 * k), Vector2(0.064, 0.066 * k), [COOL, WARM, PALE][(c + i) % 3] if on else BrigKit.CAP, (c * 5 + j * 7 + i * 3) % 40 if on else -1])
		LampKit.add_keys(h, rim * Transform3D(LampKit.FLAT, Vector3.ZERO), LampKit.keys(Vector2(wide, 0.23 * k), list))


## The glass in a table's top, the chart in it and the light that rises off it.
static func _glass(root: Node3D, r: float, y: float) -> void:
	var disc := MeshInstance3D.new()
	disc.mesh = RangeKit.round_bar(r, 0.012, 64)
	disc.material_override = _shader("chart%.2f" % r, CHART, {"radius": r})
	disc.position.y = y
	disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(disc)
	var beam := CylinderMesh.new()
	beam.top_radius = r * 0.98
	beam.bottom_radius = r * 0.92
	beam.height = 0.62
	beam.cap_top = false
	beam.cap_bottom = false
	beam.radial_segments = 48
	var m := ShaderMaterial.new()
	m.shader = RoomScreens._shader("beam", RoomScreens.BEAM_SHADER)
	m.set_shader_parameter("strength", 0.12)
	_air(root, beam, Transform3D(Basis.IDENTITY, Vector3(0, y + 0.31, 0)), m)


static func _air(parent: Node3D, mesh: Mesh, x: Transform3D, mat: Material) -> void:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.transform = x
	parent.add_child(m)


## A ship in light, `long` metres, her middle at `at`.
static func _ship(parent: Node3D, file: String, at: Vector3, yaw: float, long: float, mat: Material) -> void:
	var model := Models.load_model([file])
	if model == null:
		return
	var b := Models.bounds(model, Transform3D.IDENTITY)
	var k := long / maxf(maxf(b.size.x, maxf(b.size.y, b.size.z)), 0.001)
	var hold := Node3D.new()
	hold.position = at
	hold.rotation.y = yaw
	parent.add_child(hold)
	model.scale = Vector3.ONE * k
	model.position = -b.get_center() * k
	hold.add_child(model)
	for m: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		m.material_override = mat
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## One of ours, small: a wedge with its two towers.
static func _wedge(h: RangeKit.Heap, x: Transform3D, long: float, mat: Material) -> void:
	var ship := Models.make_venator(long)
	for m in ship.get_children():
		if m is MeshInstance3D and (m as MeshInstance3D).mesh is ArrayMesh or (m is MeshInstance3D and (m as MeshInstance3D).mesh is BoxMesh and ((m as MeshInstance3D).mesh as BoxMesh).size.y > long * 0.02):
			h.add((m as MeshInstance3D).mesh, x * (m as MeshInstance3D).transform, mat, false)
	ship.free()


static func _lamp(root: Node3D, y: float, reach: float, power: float) -> void:
	var lamp := OmniLight3D.new()
	lamp.light_color = Color("5fb8ff")
	lamp.omni_range = reach
	lamp.light_energy = power
	lamp.position.y = y
	root.add_child(lamp)


# ================================================================ pods, cannon

## An escape pod's hatch in a wall, its middle at the origin, looking along +z: a
## collar out through the skirting, the door in it with its ribs, wheel and window,
## a ring of lamps that say how it is (`turn_pod`).
static func pod_hatch(metal: Color) -> Node3D:
	var root := Node3D.new()
	var h := RangeKit.Heap.new([])
	var out := Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3.ZERO)       # (turned about y, laid to look along z)
	var body := metal.lightened(0.24)
	var dark := metal.darkened(0.2)
	BrigKit.fine(h, BrigKit.arc([Vector2(0.70, -0.30), Vector2(0.70, 0.14), Vector2(0.67, 0.18), Vector2(0.56, 0.18), Vector2(0.535, 0.155), Vector2(0.535, 0.0)], 0, 360, 40), out, body)
	for i in 8:
		var a := (i + 0.5) * TAU / 8.0
		var x := Transform3D(Basis(Vector3.BACK, a), Vector3.ZERO)
		BrigKit.fine(h, ShipKit.box(Vector3(0.16, 0.10, 0.40)), x * Transform3D(Basis.IDENTITY, Vector3(0, 0.70, -0.02)), dark)
	# the door: a plate, a dished middle, four ribs
	BrigKit.fine(h, BrigKit.arc([Vector2(0.535, 0.045), Vector2(0.40, 0.055), Vector2(0.36, 0.085), Vector2(0.20, 0.095), Vector2(0.0, 0.095)], 0, 360, 40), out, body.lightened(0.05))
	for i in 4:
		var x := Transform3D(Basis(Vector3.BACK, i * PI / 2.0 + PI / 4.0), Vector3.ZERO)
		BrigKit.fine(h, ShipKit.box(Vector3(0.085, 0.24, 0.05)), x * Transform3D(Basis.IDENTITY, Vector3(0, 0.40, 0.085)), dark)
	# a window you see nothing through, its rim, two handles
	h.add(RangeKit.round_bar(0.135, 0.02, 28), out * Transform3D(Basis.IDENTITY, Vector3(0, 0.10, 0)), ShipKit.metal(Color("0c1218"), 0.6, 0.12, "satin"), false)
	BrigKit.fine(h, BrigKit.arc([Vector2(0.185, 0.09), Vector2(0.185, 0.125), Vector2(0.140, 0.13), Vector2(0.135, 0.10)], 0, 360, 28), out, dark)
	for s: float in [-1.0, 1.0]:
		BrigKit.rod(h, Transform3D.IDENTITY, Vector3(s * 0.27, -0.11, 0.135), Vector3(s * 0.27, 0.11, 0.135), 0.014, Color("c9a227"))
		for t: float in [-0.10, 0.10]:
			BrigKit.rod(h, Transform3D.IDENTITY, Vector3(s * 0.27, t, 0.08), Vector3(s * 0.27, t, 0.135), 0.012, Color("c9a227"))
	var glow := LampKit.own(WARM, 1.0)
	LampKit.hoop(h, Transform3D(Basis.IDENTITY, Vector3(0, 0, 0.181)), 0.612, glow, 1.7, {"each": 0.30, "wide": 0.034, "throw": 0.10, "bars": 0.0})
	h.done(root)
	root.set_meta("glow", glow)
	return root


## Its lamps' colour: gold, a pod is there; blue, it is held shut.
static func turn_pod(hatch: Node3D, col: Color) -> void:
	for m: ShaderMaterial in hatch.get_meta("glow", []):
		m.set_shader_parameter("tint", col)


## One coil round the cannon's barrel, about y: two thick flanges bolted together,
## ribs between them and the charge behind those.
static func coil(root: Node3D, x: Transform3D, metal: Material, dark: Material) -> void:
	var h := RangeKit.Heap.new([])
	var shape := func(line: Array, mat: Material, seg := 36) -> void:
		h.add(BrigKit.arc(line, 0, 360, seg), x, mat)
	for s: float in [-1.0, 1.0]:
		var l := [Vector2(1.34, s * 0.62), Vector2(1.62, s * 0.62), Vector2(1.74, s * 0.54), Vector2(1.74, s * 0.30), Vector2(1.66, s * 0.22), Vector2(1.44, s * 0.22)]
		if s < 0.0:
			l.reverse()
		l.reverse()
		shape.call(l, dark)
	_air(root, RangeKit.round_bar(1.60, 0.50, 36), x, _shader("charge", CHARGE))
	for t: float in [-0.11, 0.11]:
		shape.call([Vector2(1.56, t - 0.016), Vector2(1.655, t - 0.016), Vector2(1.655, t + 0.016), Vector2(1.56, t + 0.016)], metal)
	for i in 10:
		var a := i * TAU / 10.0
		var turn := Basis(Vector3.UP, a)
		h.add(ShipKit.box(Vector3(0.16, 0.66, 0.10)), x * Transform3D(turn, turn * Vector3(0, 0, 1.70)), metal)
		for t: float in [-0.42, 0.42]:
			h.add(RangeKit.round_bar(0.045, 0.05, 6), x * Transform3D(turn * Basis(Vector3.RIGHT, PI / 2.0), turn * Vector3(0, t, 1.755)), metal, false)
	h.done(root)
