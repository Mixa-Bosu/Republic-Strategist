class_name OutpostCore
extends RefCounted
## The computer core of the droids' outpost on Anaxes, inside its rock walls:
## a column of memory plates from the floor to the roof, a desk on either side
## of it, racks along one wall and the droids' charging stands along the other.
## Built into the yard's own place (outpost.gd), which you look into it from.

const WEST := -4.0
const EAST := 5.0
const FRONT := -6.42
const BACK := -10.98
const SILL := -5.09                        # where its floor ends outside
const H := 2.62
const NEAR := 17.0
const LOW := 0.06                          # its floor is that much higher than the yard
const AT := Vector3(1.0, LOW, -10.0)       # the column
const R := 0.52
const GAP := Vector2(-0.12, 2.12)          # the way in
const STANDS := [-7.35, -8.55, -9.75]      # the charging stands on the west wall
const BLUE := Color(0.35, 0.82, 1.0)
const AMBER := Color(1.0, 0.62, 0.25)
const RIB := Color("56514a")
const PAD := Color("665a4c")
const RUST := Color("a8947c")

var p: LiveLand
var far := false                           # only what is seen from across the yard
var light: OmniLight3D
var _seed := 0.0


func _init(place: LiveLand, from_far := false) -> void:
	p = place
	far = from_far


func build() -> void:
	_shell()
	var from := p.get_child_count()
	_column()
	if not far:
		_desks()
		_back_wall()
		_light(from, 0.0)
		from = p.get_child_count()
		_racks()
		_stands()
		_overhead()
		_on_walls()
		_lies_about()
		_light(from, NEAR)
	_lamps()


## The sun doesn't get at what stands in here: none of it throws a shadow, and
## from `most` metres on it isn't drawn (0 = always).
func _light(from: int, most: float) -> void:
	for i in range(from, p.get_child_count()):
		var n := p.get_child(i)
		for g: GeometryInstance3D in ([n] if n is GeometryInstance3D else []) + n.find_children("*", "GeometryInstance3D", true, false):
			g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			g.visibility_range_end = most


## Your eyes, or a boot: is that in here?
static func inside(at: Vector2, by := 0.0) -> bool:
	return at.x > WEST - by and at.x < EAST + by and at.y < FRONT + 0.9 + by and at.y > BACK - by


func _shell() -> void:
	var dark := p.worn(Color("2b2724"), 1.6, 0.8, 0.7, 0.2, 0.2)
	var steel := p.worn(RIB, 1.4, 0.9, 0.55, 0.35, 0.2)
	var tones := [p.worn(Color("4a4440"), 1.2, 1.0, 0.6, 0.2, 0.0), p.worn(Color("413b37"), 1.2, 1.0, 0.6, 0.2, 0.0)]
	var wide := EAST - WEST
	var deep := FRONT - BACK
	var mid := Vector3((EAST + WEST) * 0.5, 0, (FRONT + BACK) * 0.5)
	for i in 7:
		for j in 4:
			p.slab(tones[(i + j) % 2], Vector3(wide / 7.0 - 0.02, 0.1, deep / 4.0 - 0.02), Vector3(WEST + wide * (i + 0.5) / 7.0, LOW - 0.05, BACK + deep * (j + 0.5) / 4.0))
	p.slab(dark, Vector3(wide + 0.3, 0.08, deep + 0.3), mid + Vector3(0, LOW - 0.06, 0))
	p.slab(dark, Vector3(wide + 0.3, 0.1, deep + 0.3), mid + Vector3(0, H + 0.05, 0))
	# the way in through the rock wall
	p.slab(tones[1], Vector3(GAP.y - GAP.x, 0.1, SILL - FRONT + 0.03), Vector3((GAP.x + GAP.y) * 0.5, LOW - 0.052, (SILL + FRONT - 0.03) * 0.5))
	p.slab(steel, Vector3(GAP.y - GAP.x, 0.1, 0.12), Vector3((GAP.x + GAP.y) * 0.5, LOW - 0.045, SILL - 0.05))
	p.pour()
	for z in [-7.3, -8.7, -10.1]:
		p.slab(steel, Vector3(wide, 0.2, 0.18), Vector3(mid.x, H - 0.1, z))
	p.pour()
	p.panelled(Vector3(WEST, LOW, mid.z), 90.0, deep, H - LOW, RIB, PAD, 0.12)
	p.panelled(Vector3(EAST, LOW, mid.z), -90.0, deep, H - LOW, RIB, PAD, 0.12)
	p.panelled(Vector3(mid.x, LOW, BACK), 0.0, wide, H - LOW, RIB, PAD, 0.12)
	p.panelled(Vector3((WEST + GAP.x) * 0.5, LOW, FRONT), 180.0, GAP.x - WEST, H - LOW, RIB, PAD, 0.12)
	p.panelled(Vector3((EAST + GAP.y) * 0.5, LOW, FRONT), 180.0, EAST - GAP.y, H - LOW, RIB, PAD, 0.12)
	for x: float in [GAP.x - 0.02, GAP.y + 0.02]:
		p.slab(steel, Vector3(0.16, H - LOW, 0.36), Vector3(x, (H + LOW) * 0.5, FRONT + 0.06))
	p.slab(steel, Vector3(GAP.y - GAP.x + 0.2, 0.18, 0.36), Vector3((GAP.x + GAP.y) * 0.5, H - 0.1, FRONT + 0.06))
	p.pour()


## Plates on plates, each ruled with the small lights of what's written in it.
const MEMORY := "
shader_type spatial;
uniform vec3 cold = vec3(0.30, 0.78, 1.0);
uniform vec3 warm = vec3(1.0, 0.55, 0.18);
uniform vec2 many = vec2(72.0, 5.0);        // lights round it, and rows of them
uniform float seed = 0.0;
uniform float power = 1.7;
uniform vec2 span = vec2(0.0, 1.0);         // how high it begins and ends
varying vec3 at;
void vertex() { at = VERTEX; }
float h(vec2 q) { return fract(sin(dot(q, vec2(12.99, 78.23)) + seed) * 43758.5453); }
void fragment() {
	vec2 g = vec2(atan(at.x, at.z) / 6.28319 + 0.5, (at.y - span.x) / (span.y - span.x)) * many;
	vec2 c = floor(g);
	vec2 f = abs(fract(g) - 0.5);
	vec2 w = clamp(fwidth(at.yy) * many.y / (span.y - span.x) * vec2(1.0), vec2(0.001), vec2(0.3));
	float dot_ = (1.0 - smoothstep(0.34 - w.x, 0.34 + w.x, f.x)) * (1.0 - smoothstep(0.20 - w.y, 0.20 + w.y, f.y));
	float beat = floor(TIME * (1.5 + 3.0 * h(c.yy)) + h(c) * 9.0);
	float on = step(0.45, h(c + beat * 0.37)) * (0.35 + 0.65 * h(c * 1.7));
	float run = smoothstep(0.10, 0.0, abs(fract(c.x / many.x - TIME * (0.05 + 0.05 * h(c.yy + 3.0)) - h(c.yy)) - 0.5) - 0.02);
	vec3 col = mix(cold, warm, step(0.86, h(c.yy + floor(c.x / 9.0))));
	ALBEDO = vec3(0.012, 0.014, 0.017);
	ROUGHNESS = 0.3;
	EMISSION = col * dot_ * (on * 0.5 + run * 1.1) * power + cold * 0.018;
}"


func _column() -> void:
	var dark := p.worn(Color("2f2b28"), 1.0, 0.8, 0.5, 0.35, 0.2)
	var steel := p.worn(Color("7a7064"), 1.0, 0.9, 0.5, 0.45, 0.0)
	p.lathe([[0.0, 0.0], [0.98, 0.0], [0.98, 0.07], [0.9, 0.13], [0.84, 0.13], [0.8, 0.24], [0.66, 0.3], [0.0, 0.3]], dark, AT, 0, 360, 40)
	p.lathe([[0.60, 2.14], [0.70, 2.2], [0.70, 2.34], [0.62, 2.42], [0.58, 2.62]], dark, AT, 0, 360, 40)
	var rows := 6
	var step := (2.16 - 0.3) / rows
	for i in rows:
		var y := 0.3 + step * i
		p.lathe([[R - 0.02, y], [R + 0.07, y + 0.015], [R + 0.07, y + 0.085], [R - 0.02, y + 0.10]], steel if i % 2 == 0 else dark, AT, 0, 360, 40)
		p.lathe([[R, y + 0.09], [R, y + step + 0.01]], CineKit.shader_mat(MEMORY, {"seed": 3.1 * i, "many": Vector2(64, 5), "span": Vector2(y + 0.10, y + step)}), AT, 0, 360, 40)
	for i in 6:
		var a := TAU * (i + 0.5) / 6.0
		var out := Vector3(sin(a), 0, cos(a))
		p.slab(dark, Vector3(0.1, 2.0, 0.16), AT + out * (R + 0.08) + Vector3(0, 1.22, 0), Vector3(0, rad_to_deg(a), 0))
		p.slab(steel, Vector3(0.05, 1.86, 0.03), AT + out * (R + 0.172) + Vector3(0, 1.22, 0), Vector3(0, rad_to_deg(a), 0))
	p.pour()
	p.ring_lamp(0.90, AT + Vector3(0, 0.125, 0), BLUE, 1.4, null, {"each": 0.3, "wide": 0.03, "high": 0.016})
	p.ring_lamp(0.64, AT + Vector3(0, 2.14, 0), BLUE, 1.5, null, {"each": 0.3, "wide": 0.04, "high": 0.02}, true)
	p.post(AT, 0.98)
	light = ShipKit.lamp(p, AT + Vector3(0, 1.5, 1.15), Color("7cccff"), 2.2, 4.8, false)


## Keys and a picture on a slanted top, at either side of the column and turned
## to whoever stands in front of it.
func _desks() -> void:
	var body := p.worn(Color("574c42"), 1.2, 0.9, 0.55, 0.25, 0.3)
	var top := p.worn(Color("3a342f"), 0.9, 0.7, 0.5, 0.3, 0.0)
	var trim := p.worn(Color("6e675e"), 0.9, 0.9, 0.5, 0.4, 0.0)
	var n := 0
	for e in [[Vector3(-1.02, LOW, -9.72), 26.0], [Vector3(-2.27, LOW, -9.04), 30.0], [Vector3(3.02, LOW, -9.72), -26.0]]:
		var b := Basis(Vector3.UP, deg_to_rad(e[1]))
		var at: Vector3 = e[0]
		var put := func(mat: Material, size: Vector3, off: Vector3, tip := 0.0) -> void:
			p.slab(mat, size, at + b * off, Vector3(tip, e[1], 0))
		put.call(body, Vector3(1.28, 0.74, 0.56), Vector3(0, 0.37, 0))
		for s in [-1.0, 1.0]:
			put.call(body, Vector3(0.56, 0.54, 0.06), Vector3(s * 0.30, 0.38, 0.30))
			put.call(trim, Vector3(0.03, 0.16, 0.03), Vector3(s * 0.07, 0.50, 0.345))
		for k in 6:
			put.call(top, Vector3(0.36, 0.022, 0.05), Vector3(-0.34, 0.24 + k * 0.05, 0.325), 32.0)
		put.call(top, Vector3(1.26, 0.09, 0.50), Vector3(0, 0.05, 0.06))
		put.call(top, Vector3(1.32, 0.07, 0.76), Vector3(0, 0.84, 0.05), 17.0)
		put.call(trim, Vector3(1.34, 0.05, 0.05), Vector3(0, 0.745, 0.42))
		for s in [-1.0, 1.0]:
			put.call(trim, Vector3(0.05, 0.86, 0.62), Vector3(s * 0.66, 0.43, 0.02))
		# the middle one's picture stands behind its keys, the others' hang on the wall
		if n == 1:
			for s in [-1.0, 1.0]:
				put.call(trim, Vector3(0.05, 0.46, 0.05), Vector3(s * 0.34, 1.10, -0.27))
			put.call(top, Vector3(1.06, 0.52, 0.06), Vector3(0, 1.38, -0.235), -10.0)
			_screen(Vector2(0.96, 0.43), at + b * Vector3(0, 1.385, -0.200), b * Basis(Vector3.RIGHT, deg_to_rad(-10.0)), AMBER)
		var keys := []
		for k in 30:
			var r := p.rng.randf()
			var hot := [Color("ffb060"), Color("6fd0ff"), Color("ff5a3c")][p.rng.randi() % 3] as Color if r < 0.3 else Color("847c70")
			keys.append([Vector2((k % 10 - 4.5) * 0.105, (1 - int(k / 10.0)) * 0.078), Vector2(0.074, 0.050), hot, (k * 7 + n * 11) % 40 if r < 0.3 else -1, r < 0.05])
		LampKit.put(p, Transform3D(b * Basis(Vector3.RIGHT, deg_to_rad(17.0)) * LampKit.FLAT, at + b * Vector3(0, 0.825, 0.205)), LampKit.keys(Vector2(1.10, 0.27), keys))
		p.solid(at, Vector3(1.34, 1, 0.8), e[1])
		n += 1
	p.pour()


func _screen(size: Vector2, at: Vector3, turn: Basis, col: Color) -> void:
	_seed += 1.9
	_plate(size, Transform3D(turn, at), CineKit.shader_mat(LiveSet.SCREEN, {"col": Vector3(col.r, col.g, col.b), "seed": _seed}))


func _plate(size: Vector2, x: Transform3D, mat: Material) -> void:
	var n := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = size
	n.mesh = q
	n.material_override = mat
	n.transform = x
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.add_child(n)


## The canyon from above: its heights in lines, what they know of in it, and a
## sweep that goes round.
const CHART := "
shader_type spatial;
render_mode unshaded;
uniform vec3 col = vec3(1.0, 0.58, 0.22);
uniform float wide = 1.9;
float h(vec2 q) { return fract(sin(dot(q, vec2(12.99, 78.23))) * 43758.5453); }
float n(vec2 q) {
	vec2 i = floor(q);
	vec2 f = fract(q);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1.0, 0.0)), f.x), mix(h(i + vec2(0.0, 1.0)), h(i + vec2(1.0, 1.0)), f.x), f.y);
}
float high(vec2 q) {
	float canyon = smoothstep(0.10, 0.42, abs(q.y - 0.5 - 0.17 * sin(q.x * 3.1 + 0.6) - 0.05 * sin(q.x * 9.0)));
	return canyon * (0.55 + 0.45 * n(q * 5.0)) + 0.16 * n(q * 11.0);
}
float ring(vec2 q, vec2 at, float r) { float d = abs(length(q - at) - r); return 1.0 - smoothstep(0.004, 0.004 + fwidth(d) * 1.5 + 0.001, d); }
void fragment() {
	vec2 q = vec2(UV.x * wide, UV.y);
	float a = high(q) * 9.0;
	float w = fwidth(a) * 0.9;
	float l = 1.0 - smoothstep(w * 0.4, w, abs(fract(a) - 0.5));
	float bold = 1.0 - smoothstep(w * 0.8, w * 1.7, abs(fract(a / 3.0) * 3.0 - 1.5));
	vec2 net = abs(fract(q * 6.0) - 0.5);
	vec2 nw = fwidth(q * 6.0);
	float grid = max(1.0 - smoothstep(0.0, nw.x, 0.5 - net.x), 1.0 - smoothstep(0.0, nw.y, 0.5 - net.y));
	vec2 home = vec2(wide * 0.5, 0.52);
	vec2 d = q - home;
	float turn = fract((atan(d.y, d.x) / 6.28318) - TIME * 0.09);
	float sweep = pow(turn, 7.0) * step(length(d), 0.44);
	vec3 c = col * (l * 0.42 + bold * 0.35 + grid * 0.10 + sweep * 0.20 + ring(q, home, 0.44) * 0.5 + ring(q, home, 0.22) * 0.25);
	// this outpost, and two that don't answer any more
	c += vec3(0.5, 0.95, 1.0) * (ring(q, home, 0.022) + (1.0 - smoothstep(0.007, 0.010, length(d))));
	float blink = step(0.5, fract(TIME * 0.7));
	c += vec3(1.0, 0.16, 0.08) * blink * (ring(q, vec2(wide * 0.24, 0.40), 0.020) + ring(q, vec2(wide * 0.79, 0.58), 0.020));
	vec2 edge = min(UV, 1.0 - UV) * vec2(wide, 1.0);
	c += col * 0.7 * (1.0 - smoothstep(0.004, 0.007, abs(min(edge.x, edge.y) - 0.022)));
	ALBEDO = vec3(0.006, 0.006, 0.008) + c * 0.95;
}"


## The canyon's chart on one side of the column, three small pictures on the other.
func _back_wall() -> void:
	var top := p.worn(Color("3a342f"), 0.9, 0.7, 0.5, 0.3, 0.0)
	var trim := p.worn(Color("6e675e"), 0.9, 0.9, 0.5, 0.4, 0.0)
	var chart := Vector3(-1.72, 1.72, BACK + 0.19)
	p.slab(top, Vector3(2.12, 1.18, 0.10), chart - Vector3(0, 0, 0.055))
	for s in [-1.0, 1.0]:
		p.slab(trim, Vector3(0.06, 1.24, 0.13), chart + Vector3(s * 1.08, 0, -0.045))
		p.slab(trim, Vector3(2.2, 0.05, 0.13), chart + Vector3(0, s * 0.605, -0.045))
	_plate(Vector2(2.02, 1.08), Transform3D(Basis.IDENTITY, chart), CineKit.shader_mat(CHART, {"wide": 2.02 / 1.08}))
	for e in [[3.0, 1.95, 0.78, 0.46, AMBER], [3.92, 1.95, 0.78, 0.46, BLUE], [3.46, 1.42, 0.78, 0.46, Color(0.45, 1.0, 0.6)]]:
		var at := Vector3(e[0], e[1], BACK + 0.20)
		p.slab(top, Vector3(float(e[2]) + 0.08, float(e[3]) + 0.08, 0.08), at - Vector3(0, 0, 0.045))
		p.slab(trim, Vector3(0.09, 0.09, 0.14), at - Vector3(0, 0, 0.13))
		_screen(Vector2(e[2], e[3]), at, Basis.IDENTITY, e[4])
	p.pour()


func _racks() -> void:
	for e in [["ServerA", -7.55], ["ServerB", -8.75], ["ServerA", -9.95]]:
		var n := ShipKit.prop(p, "servers", e[0], Vector3(EAST - 0.42, LOW, e[1]), -PI / 2.0, RUST, 0.92)
		if n != null:
			var s := EnvProps.size_of(n)
			p.solid(Vector3(EAST - 0.42, 0, e[1]), Vector3(s.z, 1, s.x))


## Three stands for the droids that guard the place. Two of them never got as
## far as the yard: they stand there folded up, as they came off the ship.
func _stands() -> void:
	var steel := p.worn(Color("77695a"), 1.2, 0.9, 0.55, 0.25, 0.1)
	var dark := p.worn(Color("24211f"), 1.2, 0.8, 0.6, 0.3, 0.1)
	var x := WEST + 0.12
	for i in STANDS.size():
		var z: float = STANDS[i]
		p.slab(dark, Vector3(0.62, 0.09, 0.86), Vector3(x + 0.34, LOW + 0.045, z))
		p.slab(dark, Vector3(0.10, 1.98, 0.66), Vector3(x + 0.06, LOW + 1.0, z))
		for s in [-1.0, 1.0]:
			p.slab(steel, Vector3(0.34, 2.06, 0.07), Vector3(x + 0.17, LOW + 1.03, z + s * 0.44))
		p.slab(steel, Vector3(0.5, 0.12, 0.95), Vector3(x + 0.25, LOW + 2.08, z))
		p.slab(steel, Vector3(0.10, 0.10, 0.34), Vector3(x + 0.12, LOW + 1.42, z))
		p.solid(Vector3(x + 0.34, 0, z), Vector3(0.68, 1, 0.96))
		LampKit.on(p, Vector3(0.03, 0.05, 0.5), Vector3(x + 0.515, LOW + 2.08, z), AMBER if i != 1 else Color("ff5a3c"), 1.5, {"out": Vector3.RIGHT})
		p.cable([Vector3(x + 0.1, LOW + 2.12, z + 0.3), Vector3(x + 0.2, H - 0.12, z + 0.42), Vector3(x + 0.55, H - 0.08, z + 0.7)], 0.026)
		if i == 1:
			continue
		var d := DroidRig.create(false, false, false, "b1", "geonosis")
		p.add_child(d)
		d.position = Vector3(x + 0.36, LOW + 0.09, z)
		d.rotation_degrees.y = 90.0
		d._gun.visible = false
		d.body.active = false
		d._player.add_animation_library("march", load(RunMarcher.MOVES))
		d._player.play("march/off")
		d._player.seek(0.0, true)
		d._player.pause()
		d.process_mode = Node.PROCESS_MODE_DISABLED
	p.pour()


## Trays of cable from the column to the walls, and what hangs out of them.
func _overhead() -> void:
	var steel := p.worn(Color("5d5348"), 1.2, 0.9, 0.55, 0.25, 0.0)
	var c := p.worn(Color("191614"), 0.8, 0.5, 0.7, 0.1, 0.0)
	var c2 := p.worn(Color("5a2a1c"), 0.8, 0.6, 0.7, 0.1, 0.0)
	var y := H - 0.27
	for x in [Vector2(WEST + 0.1, AT.x - 0.5), Vector2(AT.x + 0.5, EAST - 0.1)]:
		for s in [-1.0, 1.0]:
			p.slab(steel, Vector3(x.y - x.x, 0.07, 0.02), Vector3((x.x + x.y) * 0.5, y, AT.z + 0.25 + s * 0.19))
		for i in 9:
			p.slab(steel, Vector3(0.03, 0.02, 0.38), Vector3(lerpf(x.x, x.y, (i + 0.5) / 9.0), y - 0.03, AT.z + 0.25))
		for i in 4:
			p.cable([Vector3(x.x, y + 0.02, AT.z + 0.12 + i * 0.085), Vector3((x.x + x.y) * 0.5, y + 0.015 + 0.01 * (i % 2), AT.z + 0.14 + i * 0.08), Vector3(x.y, y + 0.02, AT.z + 0.12 + i * 0.085)], 0.022, c if i != 2 else c2)
	p.pour()
	for e in [[Vector3(0.2, y, -9.75), Vector3(0.45, 2.25, -9.6), Vector3(0.62, 2.3, -9.72)], [Vector3(1.8, y, -9.75), Vector3(1.55, 2.2, -9.55), Vector3(1.4, 2.3, -9.7)]]:
		p.cable(e, 0.03, c)
	p.cable([Vector3(2.9, H, -7.3), Vector3(3.2, 2.1, -7.5), Vector3(3.9, 2.2, -7.9), Vector3(4.5, H, -8.1)], 0.024, c)
	p.cable([Vector3(-0.9, H, -7.3), Vector3(-0.8, 2.05, -7.35), Vector3(-0.86, 1.72, -7.28)], 0.024, c)
	p.sparks(Vector3(-0.86, 1.70, -7.28), Vector3(0.1, -0.6, 0.3), 6.0)
	# on the floor, from the column to the racks and to the desks
	p.cable([AT + Vector3(0.8, 0.1, 0.35), Vector3(2.3, LOW + 0.03, -8.9), Vector3(3.4, LOW + 0.03, -8.7), Vector3(4.25, LOW + 0.12, -8.75)], 0.034, c)
	p.cable([AT + Vector3(-0.8, 0.1, 0.35), Vector3(-0.3, LOW + 0.03, -9.0), Vector3(-1.5, LOW + 0.03, -8.5), Vector3(-2.5, LOW + 0.1, -8.95)], 0.034, c)


func _lies_about() -> void:
	ShipKit.prop(p, "case", "Case", Vector3(4.15, LOW, -6.98), 0.22, RUST, 0.85)
	p.solid(Vector3(4.15, 0, -6.98), Vector3(0.9, 1, 0.7))
	ShipKit.prop(p, "case", "Case", Vector3(-3.3, LOW, -6.85), -0.3, Color("8a7a68"), 0.7)
	p.solid(Vector3(-3.3, 0, -6.85), Vector3(0.75, 1, 0.6))
	var w := p.wreck(3, 3.1, -7.75, 205.0, "geonosis")
	w.position.y = LOW
	# the shots that came in at the door
	for e in [[Vector3(2.35, 1.35, BACK + 0.10), 0.0, 0.6], [Vector3(-2.9, 1.05, BACK + 0.10), 0.0, 0.5], [Vector3(EAST - 0.10, 1.75, -6.95), -90.0, 0.55]]:
		p.burn_mark(e[0], e[1], e[2])
	# and the sand the wind brings in
	var n := MeshInstance3D.new()
	var q := PlaneMesh.new()
	q.size = Vector2(3.4, 2.6)
	q.subdivide_width = 24
	q.subdivide_depth = 18
	n.mesh = q
	n.material_override = CineKit.shader_mat(SAND, {"door": Vector2((GAP.x + GAP.y) * 0.5, FRONT + 0.75), "half": (GAP.y - GAP.x) * 0.5})
	n.position = Vector3((GAP.x + GAP.y) * 0.5, LOW + 0.004, FRONT - 0.45)
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.add_child(n)


## Blown in at the door: thick along its sides, in ripples further in.
const SAND := "
shader_type spatial;
render_mode blend_mix, depth_draw_never;
uniform vec3 col = vec3(0.400, 0.262, 0.172);
uniform vec2 door;
uniform float half = 1.1;
varying vec2 at;
float h(vec2 q) { return fract(sin(dot(q, vec2(12.99, 78.23))) * 43758.5453); }
float n(vec2 q) {
	vec2 i = floor(q);
	vec2 f = fract(q);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1.0, 0.0)), f.x), mix(h(i + vec2(0.0, 1.0)), h(i + vec2(1.0, 1.0)), f.x), f.y);
}
float deep(vec2 q) {
	float in_ = door.y - q.y;
	float side = abs(q.x - door.x) / half;
	float bank = smoothstep(0.55, 1.05, side) * smoothstep(1.9, 0.5, in_) * smoothstep(1.55, 1.1, side);
	float fan = smoothstep(2.3, 0.1, in_ + side * side * 0.8) * 0.62;
	return bank * 0.75 + fan + (n(q * 2.3) - 0.5) * 0.55 + (n(q * 7.0) - 0.5) * 0.22;
}
void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
	float d = clamp(deep(at) - 0.35, 0.0, 1.0);
	VERTEX.y += d * 0.045;
}
void fragment() {
	float d = deep(at);
	float grain = h(floor(at * 420.0));
	float ripple = 0.5 + 0.5 * sin((at.y + 0.10 * sin(at.x * 5.0) + 0.06 * n(at * 6.0)) * 62.0);
	ALPHA = smoothstep(0.16, 0.52, d + (grain - 0.5) * 0.16) * 0.96;
	ALBEDO = col * (0.72 + 0.20 * ripple * smoothstep(0.35, 0.6, d) + 0.16 * grain + 0.14 * n(at * 9.0));
	ROUGHNESS = 0.97;
	SPECULAR = 0.15;
}"


## Fuse boxes, and the pipes their wires run down in.
func _on_walls() -> void:
	var steel := p.worn(RIB, 1.0, 0.9, 0.5, 0.4, 0.0)
	var dark := p.worn(Color("24211f"), 1.0, 0.8, 0.5, 0.35, 0.0)
	var c := p.worn(Color("191614"), 0.8, 0.5, 0.7, 0.1, 0.0)
	for e in [[Vector3(EAST - 0.17, 1.42, -6.95), -90.0], [Vector3(-2.35, 1.42, FRONT - 0.17), 180.0], [Vector3(3.35, 1.42, FRONT - 0.17), 180.0]]:
		var b := Basis(Vector3.UP, deg_to_rad(e[1]))
		var at: Vector3 = e[0]
		p.slab(dark, Vector3(0.46, 0.66, 0.16), at, Vector3(0, e[1], 0))
		p.slab(steel, Vector3(0.40, 0.44, 0.03), at + b * Vector3(0, -0.07, 0.09), Vector3(0, e[1], 0))
		p.slab(dark, Vector3(0.05, 0.14, 0.05), at + b * Vector3(0.13, -0.07, 0.11), Vector3(0, e[1], 0))
		LampKit.on(p, Vector3(0.24, 0.035, 0.02), at + b * Vector3(-0.03, 0.235, 0.085), AMBER, 1.3, {"out": b * Vector3.BACK})
		for s in [-0.13, 0.0, 0.13]:
			p.cable([at + b * Vector3(s, 0.30, 0.0), at + b * Vector3(s, 0.62, 0.02), at + b * Vector3(s, H - at.y, 0.02)], 0.024, c)
	p.pour()


func _lamps() -> void:
	for x in [-1.6, 3.6]:
		LampKit.on(p, Vector3(1.3, 0.04, 0.10), Vector3(x, H - 0.03, -8.0), Color("ffcf96"), 1.6, {"out": Vector3.DOWN})
		ShipKit.lamp(p, Vector3(x, 2.25, -8.0), Color("ffc890"), 1.7, 4.8, false)
