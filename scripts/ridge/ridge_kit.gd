class_name RidgeKit
extends RefCounted
## The small things in Lt Rook's war story: the field telephone with a lamp for
## each listening hole, its handset, a mug, a can of soup, a lantern, and the
## wire on its stakes. Built out of LiveSet's own pieces, so `p` is the place
## they stand in.

const GREEN := Color("4a4f42")        # army paint, worn
const PLATE := Color("d8d0b8")        # enamel
const INK := Color("22201c")
const HOLES := ["3", "4", "5"]
const LAMP_COL := Color("ffb45a")
const SET := Vector3(0.44, 0.20, 0.26)        # the box: along the front, up, deep


## A lamp behind glass on the set. on(k) from 0 to 1; it takes a moment to
## glow and a moment to die, as a filament does.
class Lamp extends Node3D:
	var pane: ShaderMaterial
	var glass: ShaderMaterial
	var light: OmniLight3D
	var k := 0.0
	var want := 0.0
	var power := 1.0                  # what the whole set gets (a loose wire)

	func tick(delta: float) -> void:
		k = lerpf(k, want, 1.0 - exp(-(16.0 if want > k else 9.0) * delta))
		show_at(k * power)

	func show_at(v: float) -> void:
		pane.set_shader_parameter("power", 0.05 + 2.2 * v)
		glass.set_shader_parameter("power", 0.03 + 0.80 * v)
		light.light_energy = 0.95 * v
		light.visible = v > 0.01


## The set, its face towards its own +z (where the man sits), its back to -z.
## Returns {node, lamps: [Lamp x 3], hook: where the handset hangs}.
static func radio_set(p: LiveSet, up: Node3D) -> Dictionary:
	var n := Node3D.new()
	n.name = "RidgeSetBox"
	up.add_child(n)
	var paint := LiveSet.worn(GREEN, 0.5, 1.0, 0.6, 0.25, 0.0)
	var dark := LiveSet.worn(Color("23262a"), 0.5, 0.8, 0.5, 0.35, 0.0)
	var steel := LiveSet.worn(Color("7c7f80"), 0.5, 0.7, 0.45, 0.6, 0.0)
	var rubber := LiveSet.worn(Color("121315"), 0.5, 0.4, 0.75, 0.0, 0.0)
	var w := SET.x
	var h := SET.y
	var d := SET.z
	p.box(Vector3(w, h, d), Vector3(0, h * 0.5, 0), paint, n)
	# a steel frame round both ends, feet, two catches
	for s: float in [-1.0, 1.0]:
		p.lump([[Vector3(0.016, h + 0.016, 0.02), Vector3(s * (w * 0.5 + 0.004), h * 0.5, d * 0.5 - 0.004)], [Vector3(0.016, h + 0.016, 0.02), Vector3(s * (w * 0.5 + 0.004), h * 0.5, -d * 0.5 + 0.004)],
			[Vector3(0.016, 0.02, d), Vector3(s * (w * 0.5 + 0.004), h - 0.002, 0)], [Vector3(0.016, 0.02, d), Vector3(s * (w * 0.5 + 0.004), 0.004, 0)]], dark, n)
		p.box(Vector3(0.05, 0.03, 0.012), Vector3(s * 0.12, h - 0.035, -d * 0.5 - 0.006), steel, n)
		# a carrying strap's lug, and the strap hanging down
		p.rod(Vector3(s * (w * 0.5 + 0.012), h - 0.06, -0.03), Vector3(s * (w * 0.5 + 0.012), h - 0.06, 0.03), 0.006, steel, n)
	# The face: three keys under three lamps, a dial, a crank's hub.
	p.box(Vector3(w - 0.05, h - 0.05, 0.01), Vector3(0, h * 0.5 - 0.004, d * 0.5 + 0.003), dark, n)
	for i in 3:
		var x := (i - 1) * 0.125
		p.rod(Vector3(x, 0.065, d * 0.5), Vector3(x, 0.065, d * 0.5 + 0.022), 0.014, steel, n)
		p.box(Vector3(0.010, 0.05, 0.008), Vector3(x, 0.08, d * 0.5 + 0.026), steel, n, Vector3(-18, 0, 0))
	# The back: a louvre, a stencil, the terminals with the wires on them.
	for i in 5:
		p.box(Vector3(0.12, 0.006, 0.008), Vector3(-0.115, 0.055 + i * 0.018, -d * 0.5 - 0.002), dark, n, Vector3(25, 0, 0))
	var name_ := _print("FS-3  FIELD SET", 0.017, Color("c8c4ae"), 0.7)
	name_.position = Vector3(0.10, 0.125, -d * 0.5 - 0.0025)
	name_.rotation.y = PI
	n.add_child(name_)
	for i in 3:
		var x := 0.05 + i * 0.05
		p.rod(Vector3(x, 0.05, -d * 0.5), Vector3(x, 0.05, -d * 0.5 - 0.022), 0.007, steel, n)
	# The lamps on top, each in a cage, each with its number on enamel.
	var lamps := []
	for i in 3:
		lamps.append(_lamp(p, n, Vector3((1 - i) * 0.15, h, -0.03), HOLES[i], steel, dark))
	# The cradle for the handset at one end.
	for s: float in [-1.0, 1.0]:
		p.box(Vector3(0.05, 0.028, 0.012), Vector3(0, h + 0.012, 0.095 + s * 0.022), rubber, n)
	return {"node": n, "lamps": lamps, "size": SET, "jack": Vector3(-w * 0.5 + 0.03, 0.05, d * 0.5 + 0.01)}


static func _lamp(p: LiveSet, up: Node3D, at: Vector3, number: String, steel: Material, dark: Material) -> Lamp:
	var l := Lamp.new()
	l.position = at
	up.add_child(l)
	p.lathe([[0.036, 0.0], [0.036, 0.012], [0.030, 0.016], [0.026, 0.026], [0.0, 0.026]], steel, Vector3.ZERO, 0.0, 360.0, 24, l)
	# the glass: a dome, amber, that glows with the thread in it
	l.glass = CineKit.shader_mat(GLASS, {"glow": Vector3(1.0, 0.36, 0.03), "power": 0.04})
	var dome := []
	for i in 9:
		var a := i / 8.0 * PI * 0.5
		dome.append([0.0245 * cos(a), 0.046 + 0.026 * sin(a)])
	dome.push_front([0.0245, 0.024])
	var g := p.lathe(dome, l.glass, Vector3.ZERO, 0.0, 360.0, 24, l)
	g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	l.pane = CineKit.shader_mat(LiveSet.PANE, {"glow": Vector3(1.0, 0.66, 0.26), "power": 0.05})
	var thread := MeshInstance3D.new()
	var ball := SphereMesh.new()
	ball.radius = 0.008
	ball.height = 0.018
	ball.radial_segments = 12
	ball.rings = 6
	thread.mesh = ball
	thread.material_override = l.pane
	thread.position.y = 0.044
	thread.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	l.add_child(thread)
	# the cage
	for i in 4:
		var a := (i + 0.5) * TAU / 4.0
		var o := Vector3(cos(a), 0, sin(a))
		p.cable([o * 0.031 + Vector3(0, 0.014, 0), o * 0.031 + Vector3(0, 0.050, 0), o * 0.022 + Vector3(0, 0.074, 0), Vector3(0, 0.082, 0)], 0.0017, steel, l)
	p.lathe([[0.0325, 0.046], [0.0325, 0.050], [0.0295, 0.050], [0.0295, 0.046]], steel, Vector3.ZERO, 0.0, 360.0, 20, l)
	# the number, on both sides
	for s: float in [-1.0, 1.0]:
		var e := p.box(Vector3(0.036, 0.036, 0.004), Vector3(0.0, 0.024, s * 0.045), LiveSet.worn(PLATE, 0.5, 0.5, 0.4, 0.0, 0.0), l, Vector3(-s * 14.0, 0, 0))
		var t := _print(number, 0.034, INK, 1.0)
		t.position = Vector3(0, 0, s * 0.0026)
		t.rotation.y = 0.0 if s > 0.0 else PI
		e.add_child(t)
	l.light = ShipKit.lamp(l, Vector3(0, 0.075, 0), LAMP_COL, 0.0, 2.6, false)
	l.light.omni_attenuation = 1.1
	l.show_at(0.0)
	return l


## Letters painted on something: they take the light like the paint they are.
static func _print(text: String, tall: float, col: Color, solid := 1.0) -> Label3D:
	var t := Label3D.new()
	t.text = text
	t.font = UITheme.font(800)
	t.font_size = 96
	t.pixel_size = tall / 70.0
	t.modulate = Color(col, solid)
	t.outline_size = 0
	t.shaded = true
	t.double_sided = false
	t.no_depth_test = false
	t.render_priority = 1
	t.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return t


const GLASS := "
shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, specular_schlick_ggx;
// thick amber glass over a small lamp: dark at rest with a glint on it, and
// lit from within brighter through its middle than at its rim
uniform vec3 glow = vec3(1.0, 0.7, 0.35);
uniform float power = 0.04;
void fragment() {
	float rim = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	ALBEDO = glow * 0.10;
	ROUGHNESS = 0.12;
	SPECULAR = 0.6;
	EMISSION = glow * power * (1.35 - 0.9 * rim * rim);
	ALPHA = clamp(mix(0.45, 0.92, rim) + power * 0.35, 0.0, 1.0);
}
"


## The handset: an ear and a mouth on a bar, and the key along the inside of
## it. Its middle is where a hand closes; +y up to the ear, +z away from his
## face. Returns {node, key: the bar he presses}.
static func handset(p: LiveSet, up: Node3D) -> Dictionary:
	var n := Node3D.new()
	n.name = "Handset"
	up.add_child(n)
	var black := LiveSet.worn(Color("191a1c"), 0.45, 0.7, 0.42, 0.1, 0.0, true)
	var steel := LiveSet.worn(Color("7c7f80"), 0.5, 0.7, 0.45, 0.6, 0.0, true)
	p.cable([Vector3(0, 0.085, -0.006), Vector3(0, 0.045, 0.012), Vector3(0, -0.045, 0.012), Vector3(0, -0.085, -0.006)], 0.0145, black, n)
	for s: float in [1.0, -1.0]:
		var c := p.lathe([[0.0, 0.0], [0.020, 0.0], [0.027, 0.006], [0.030, 0.018], [0.030, 0.026], [0.024, 0.030], [0.0, 0.030]], black, Vector3(0, s * 0.088, 0.004), 0.0, 360.0, 24, n)
		c.rotation_degrees = Vector3(-90 + s * 14.0, 0, 0)
	var k := p.box(Vector3(0.012, 0.06, 0.008), Vector3(0.0, 0.0, -0.006), steel, n)
	return {"node": n, "key": k}


## The box at the other end of the line: a crank, two posts for the wire and the
## handset across the top. {node, phone: its handset}
static func field_phone(p: LiveSet, up: Node3D) -> Dictionary:
	var n := Node3D.new()
	n.name = "FieldPhone"
	up.add_child(n)
	var green := LiveSet.worn(GREEN, 0.9, 0.75, 0.62, 0.15, 0.0, true)
	var steel := LiveSet.worn(Color("7c7f80"), 0.5, 0.7, 0.45, 0.6, 0.0, true)
	var black := LiveSet.worn(Color("191a1c"), 0.45, 0.7, 0.42, 0.1, 0.0, true)
	p.box(Vector3(0.24, 0.13, 0.15), Vector3(0, 0.065, 0), green, n)
	p.box(Vector3(0.25, 0.012, 0.16), Vector3(0, 0.132, 0), green, n)
	for x: float in [-0.095, 0.095]:
		p.box(Vector3(0.016, 0.034, 0.05), Vector3(x, 0.152, 0), steel, n)
	p.cable([Vector3(0.12, 0.07, 0.0), Vector3(0.15, 0.07, 0.0)], 0.007, steel, n)
	p.cable([Vector3(0.15, 0.07, 0.0), Vector3(0.152, 0.115, 0.02)], 0.006, steel, n)
	p.cable([Vector3(0.152, 0.115, 0.02), Vector3(0.185, 0.115, 0.02)], 0.009, black, n)
	for x: float in [-0.05, -0.02]:
		p.cable([Vector3(x, 0.10, 0.074), Vector3(x, 0.10, 0.094)], 0.006, steel, n)
	var h := handset(p, n)
	h.node.transform = Transform3D(Basis(Vector3.BACK, PI * 0.5) * Basis(Vector3.UP, PI), Vector3(0, 0.178, 0))
	# (a small lamp that is lit while a key's down on it, here or at the far end)
	p.cable([Vector3(0.075, 0.10, 0.074), Vector3(0.075, 0.10, 0.086)], 0.011, steel, n)
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color("2a1a08")
	glass.roughness = 0.25
	glass.emission_enabled = true
	glass.emission = Color(1.0, 0.42, 0.05)
	glass.emission_energy_multiplier = 0.0
	var lens := MeshInstance3D.new()
	var ball := SphereMesh.new()
	ball.radius = 0.0095
	ball.height = 0.019
	ball.radial_segments = 14
	ball.rings = 7
	lens.mesh = ball
	lens.material_override = glass
	lens.position = Vector3(0.075, 0.10, 0.088)
	lens.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(lens)
	return {"node": n, "phone": h.node, "key": h.key, "lamp": glass, "lens": lens}


## A wooden ladder against a wall of earth: `at` is its foot in the plane of
## the rungs, `out` the way from it to whoever climbs. Rungs as SoiKit's.
static func ladder(p: LiveSet, up: Node3D, at: Vector3, out: Vector3, high: float) -> void:
	var n := Node3D.new()
	up.add_child(n)
	n.transform = Transform3D(Basis(Vector3.UP, atan2(out.x, out.z)), at)
	var wood := LiveSet.worn(Color("5a4a38"), 0.6, 1.0, 0.95, 0.0, 0.0)
	var r := RandomNumberGenerator.new()
	r.seed = 11
	for s: float in [-1.0, 1.0]:
		p.box(Vector3(0.062, high + 0.29 + 0.05 * s, 0.045), Vector3(s * 0.235, (high + 0.29 + 0.05 * s) * 0.5 - 0.15, 0.0), wood, n)
	for i in range(1, int(round(high / SoiKit.RUNG)) + 1):
		var b := p.box(Vector3(0.55, 0.052, 0.030), Vector3(r.randf_range(-0.012, 0.012), i * SoiKit.RUNG, 0.022), wood, n)
		b.rotation.z = r.randf_range(-0.035, 0.035)


## A soup can with a wire handle, warm. Its lid is off.
static func can(p: LiveSet, up: Node3D) -> Node3D:
	var n := Node3D.new()
	n.name = "SoupCan"
	up.add_child(n)
	var tin := LiveSet.worn(Color("6d6a62"), 0.45, 1.0, 0.5, 0.5, 0.0, true)
	p.lathe([[0.0, 0.0], [0.098, 0.0], [0.104, 0.006], [0.104, 0.05], [0.106, 0.055], [0.104, 0.06], [0.104, 0.17], [0.106, 0.175], [0.104, 0.18], [0.104, 0.236], [0.109, 0.241], [0.109, 0.246], [0.101, 0.246], [0.099, 0.205]], tin, Vector3.ZERO, 0.0, 360.0, 36, n)
	var soup := StandardMaterial3D.new()
	soup.albedo_color = Color("6a3b1c")
	soup.roughness = 0.25
	p.lathe([[0.0, 0.200], [0.0995, 0.200]], soup, Vector3.ZERO, 0.0, 360.0, 36, n)
	var hoop := []
	for i in 9:
		var a := i / 8.0 * PI
		hoop.append(Vector3(cos(a) * 0.106, 0.225 + sin(a) * 0.15, 0))
	p.cable(hoop, 0.0032, LiveSet.worn(Color("7c7f80"), 0.5, 0.7, 0.45, 0.6, 0.0, true), n)
	return n


## A lantern on a hook: glass between two caps, a flame's worth of light in it.
static func lantern(p: LiveSet, up: Node3D, energy := 1.6, reach := 6.5, shadow := true) -> Dictionary:
	var n := Node3D.new()
	n.name = "Lantern"
	up.add_child(n)
	var tin := LiveSet.worn(Color("4b4a45"), 0.45, 1.0, 0.5, 0.4, 0.0)
	p.lathe([[0.0, -0.27], [0.062, -0.27], [0.066, -0.262], [0.066, -0.225], [0.050, -0.212], [0.050, -0.206], [0.0, -0.206]], tin, Vector3.ZERO, 0.0, 360.0, 28, n)
	p.lathe([[0.050, -0.088], [0.058, -0.084], [0.046, -0.058], [0.022, -0.046], [0.020, -0.030], [0.0, -0.028]], tin, Vector3.ZERO, 0.0, 360.0, 28, n)
	var hot := CineKit.shader_mat(LiveSet.PANE, {"glow": Vector3(1.0, 0.72, 0.38), "power": 2.4})
	var flame := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = 0.011
	s.height = 0.046
	flame.mesh = s
	flame.material_override = hot
	flame.position.y = -0.168
	flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(flame)
	var glass := CineKit.shader_mat(GLASS, {"glow": Vector3(1.0, 0.74, 0.42), "power": 0.22})
	var g := p.lathe([[0.044, -0.206], [0.050, -0.17], [0.050, -0.12], [0.044, -0.088]], glass, Vector3.ZERO, 0.0, 360.0, 28, n)
	g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for i in 4:
		var a := i * TAU / 4.0
		var o := Vector3(cos(a), 0, sin(a)) * 0.057
		p.rod(o + Vector3(0, -0.226, 0), o + Vector3(0, -0.080, 0), 0.0022, tin, n)
	var hoop := []
	for i in 7:
		var a := i / 6.0 * PI
		hoop.append(Vector3(cos(a) * 0.05, -0.05 + sin(a) * 0.055, 0))
	p.cable(hoop, 0.0024, tin, n)
	var l := ShipKit.lamp(n, Vector3(0, -0.15, 0), Color("ffb469"), energy, reach, shadow)
	l.omni_attenuation = 1.05
	return {"node": n, "light": l, "hot": hot, "energy": energy}


## The wire along its stakes: a stake every few metres with a pale rag on it,
## so that a man can find the next one in fog, and the wire hanging between
## them. `way`: points on the ground; ground.call(p) = how high it is there.
## Returns the tops of the stakes.
static func wire(p: LiveSet, up: Node3D, way: PackedVector2Array, ground: Callable, r: RandomNumberGenerator, from := Vector3.INF, to := Vector3.INF) -> PackedVector3Array:
	var wood := LiveSet.worn(Color("4a3d30"), 0.5, 1.0, 0.95, 0.0, 0.0)
	var rag := LiveSet.worn(Color("b9b29c"), 0.5, 0.9, 1.0, 0.0, 0.0)
	var black := LiveSet.worn(Color("141414"), 0.6, 0.5, 0.7, 0.05, 0.0)
	var tops := PackedVector3Array()
	var stakes := []
	var rags := []
	for i in way.size():
		var at := Vector3(way[i].x, float(ground.call(way[i])), way[i].y)
		var h := r.randf_range(0.62, 0.82)
		var lean := Vector3(r.randf_range(-7, 7), r.randf_range(0, 360), r.randf_range(-7, 7))
		stakes.append([Vector3(0.035, h + 0.25, 0.03), at + Vector3(0, h * 0.5 - 0.125, 0), lean])
		var top := at + Vector3(0, h - 0.07, 0)
		tops.append(top)
		# a rag tied round it, two ends hanging
		var y := r.randf_range(0, 360)
		rags.append([Vector3(0.052, 0.045, 0.047), top + Vector3(0, -0.03, 0), lean])
		for s: float in [-1.0, 1.0]:
			var out := Basis(Vector3.UP, deg_to_rad(y + s * 24.0)) * Vector3(0.0, 0.0, 0.035)
			rags.append([Vector3(0.036, r.randf_range(0.11, 0.19), 0.004), top + out + Vector3(0, -0.10, 0), Vector3(r.randf_range(-16, 4), y + s * 24.0, r.randf_range(-9, 9))])
	p.lump(stakes, wood, up)
	p.lump(rags, rag, up, false)
	var pts := []
	if from != Vector3.INF:
		pts.append(from)
	for t in tops:
		pts.append(t + Vector3(0, 0.02, 0))
	if to != Vector3.INF:
		pts.append(to)
	var rope := []
	for i in pts.size() - 1:
		var a: Vector3 = pts[i]
		var b: Vector3 = pts[i + 1]
		var sag := minf(0.34, 0.055 * a.distance_to(b)) * r.randf_range(0.7, 1.25)
		for k in 6:
			var u := k / 6.0
			var q := a.lerp(b, u) - Vector3(0, sag * 4.0 * u * (1.0 - u), 0)
			q.y = maxf(q.y, float(ground.call(Vector2(q.x, q.z))) + 0.012) if i > 0 or u > 0.35 else q.y
			rope.append(q)
	rope.append(pts[-1])
	p.cable(rope, 0.0065, black, up)
	return tops


const WOOL := "
shader_type spatial;
render_mode cull_disabled;
// An army blanket: grey-brown wool gone thin, two darker stripes near its
// hem, a mended corner, mud along the bottom. `pull`: from how it lies round
// his shoulders to held shut under his chin (that shape is in CUSTOM0).
uniform sampler2D weave : filter_linear_mipmap, repeat_enable;
uniform sampler2D grime : source_color, filter_linear_mipmap, repeat_enable;
uniform float pull = 0.0;
uniform vec3 wool = vec3(0.33, 0.30, 0.255);
uniform vec3 band = vec3(0.17, 0.10, 0.085);
void vertex() {
	VERTEX = mix(VERTEX, CUSTOM0.xyz, pull);
	NORMAL = normalize(mix(NORMAL, CUSTOM1.xyz, pull));
}
void fragment() {
	vec4 w = texture(weave, UV * vec2(9.0, 7.0));
	vec3 g = texture(grime, UV * vec2(1.3, 0.9)).rgb;
	float dirt = clamp(dot(g, vec3(0.333)) * 1.7, 0.0, 1.0);
	float s = smoothstep(0.803, 0.808, UV.y) * (1.0 - smoothstep(0.842, 0.847, UV.y)) + smoothstep(0.862, 0.866, UV.y) * (1.0 - smoothstep(0.876, 0.880, UV.y));
	vec3 c = mix(wool, band, s);
	c *= 0.55 + 0.75 * dirt;
	float pile = dot(w.rgb, vec3(0.333));
	c *= 0.62 + 0.75 * pile;
	// (mud up from the hem, uneven)
	float m = smoothstep(0.80, 1.02, UV.y + (dirt - 0.5) * 0.25);
	c = mix(c, vec3(0.13, 0.095, 0.065), m * 0.75);
	ALBEDO = FRONT_FACING ? c : c * 0.6;
	NORMAL = FRONT_FACING ? NORMAL : -NORMAL;
	vec3 up = abs(NORMAL);
	NORMAL = normalize(NORMAL + (pile - 0.5) * 0.35 * vec3(dFdx(pile), dFdy(pile), 0.0) * 6.0);
	ROUGHNESS = 0.97;
	SPECULAR = 0.12;
	// wool catches the light along its edge
	RIM = 0.35;
	RIM_TINT = 0.7;
}
"

## [height, half as wide, half as deep, how far back its middle is] of the
## blanket round a man of 1.83 m as he stands at rest, from his neck down.
## (Up at his neck it keeps clear of a head that turns and nods.)
const ROUND := [[1.522, 0.134, 0.122, -0.020], [1.518, 0.146, 0.130, -0.020], [1.505, 0.184, 0.140, -0.019], [1.482, 0.242, 0.152, -0.018], [1.436, 0.298, 0.170, -0.018], [1.360, 0.330, 0.190, -0.020],
	[1.250, 0.340, 0.205, -0.022], [1.120, 0.345, 0.222, -0.026], [0.980, 0.360, 0.248, -0.032], [0.850, 0.385, 0.285, -0.040]]

## A blanket round a man's shoulders, in the space of his model at rest: it goes
## where his chest goes (CrewBody.back). `pull` on its material: 0 to 1.
static func blanket(seed_v := 3) -> MeshInstance3D:
	var n := FastNoiseLite.new()
	n.seed = seed_v
	n.frequency = 1.0
	var nu := 72
	var nv := 34
	var both := [PackedVector3Array(), PackedVector3Array()]
	var uv := PackedVector2Array()
	for j in nv + 1:
		var v := float(j) / nv
		for i in nu + 1:
			var u := float(i) / nu * 2.0 - 1.0          # -1 his right hand's edge, 1 his left's
			uv.append(Vector2(u * 0.5 + 0.5, v))
			for pulled in 2:
				both[pulled].append(_fold(u, v, pulled == 1, n))
	var ix := PackedInt32Array()
	for j in nv:
		for i in nu:
			var q := j * (nu + 1) + i
			for k in [q, q + nu + 1, q + 1, q + 1, q + nu + 1, q + nu + 2]:
				ix.append(k)
	var ns := [_normals(both[0], ix), _normals(both[1], ix)]
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = both[0]
	a[Mesh.ARRAY_NORMAL] = ns[0]
	a[Mesh.ARRAY_TEX_UV] = uv
	a[Mesh.ARRAY_INDEX] = ix
	a[Mesh.ARRAY_CUSTOM0] = (both[1] as PackedVector3Array).to_byte_array().to_float32_array()
	a[Mesh.ARRAY_CUSTOM1] = (ns[1] as PackedVector3Array).to_byte_array().to_float32_array()
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, (Mesh.ARRAY_CUSTOM_RGB_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) | (Mesh.ARRAY_CUSTOM_RGB_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT))
	var mi := MeshInstance3D.new()
	mi.name = "Blanket"
	mi.mesh = m
	mi.material_override = CineKit.shader_mat(WOOL, {"weave": load("res://assets/models/poncho_weave.png"), "grime": load(LiveSet.GRIME)})
	mi.custom_aabb = AABB(Vector3(-0.7, 0.5, -0.7), Vector3(1.4, 1.4, 1.4))
	return mi


static func _fold(u: float, v: float, pulled: bool, n: FastNoiseLite) -> Vector3:
	var at := v * (ROUND.size() - 1)
	var k := mini(int(at), ROUND.size() - 2)
	var f := at - k
	var r := []
	for i in 4:
		# (smooth from one height to the next)
		var p0: float = ROUND[maxi(k - 1, 0)][i]
		var p1: float = ROUND[k][i]
		var p2: float = ROUND[k + 1][i]
		var p3: float = ROUND[mini(k + 2, ROUND.size() - 1)][i]
		r.append(cubic_interpolate(p1, p2, p0, p3, f))
	# How far round it comes: over both shoulders, open in front; his right arm
	# is out of it, his left hand has the other edge.
	var right := lerpf(148.0, 104.0, smoothstep(0.10, 0.42, v))
	var left := lerpf(152.0, 134.0, smoothstep(0.60, 1.0, v))
	if pulled:
		left = lerpf(196.0, 146.0, smoothstep(0.15, 0.85, v))
		right = lerpf(158.0, 112.0, smoothstep(0.12, 0.42, v))
	var a := deg_to_rad(absf(u) * (left if u > 0.0 else right)) * signf(u)
	var big := smoothstep(0.22, 1.0, v)
	# folds that start at his shoulders and open downwards
	var w := 0.020 * big * cos(a * 8.0 + 2.2 * n.get_noise_2d(a * 0.8, v * 0.7)) + 0.012 * big * cos(a * 17.0 + 1.1) + 0.014 * n.get_noise_3d(cos(a) * 2.0, v * 2.6, sin(a) * 2.0)
	w += 0.010 * sin(v * 21.0 + 3.0 * n.get_noise_2d(a, 4.0)) * exp(-pow((v - 0.16) / 0.14, 2.0))      # bunched round his neck
	var out := Vector3(sin(a), 0, -cos(a))
	var p := Vector3(out.x * (r[1] + w), r[0], out.z * (r[2] + w) + r[3])
	# (his left arm is under it, bent, his fist at the edge)
	if u > 0.0:
		var arm := exp(-pow((v - (0.63 if not pulled else 0.58)) / 0.20, 2.0))
		p.x += 0.045 * arm * smoothstep(deg_to_rad(40.0), deg_to_rad(95.0), a) * smoothstep(deg_to_rad(165.0), deg_to_rad(120.0), a)
		p.z += 0.158 * arm * smoothstep(deg_to_rad(75.0), deg_to_rad(118.0), a) * lerpf(1.0, 0.66, smoothstep(deg_to_rad(134.0), deg_to_rad(152.0), a))
	# the front hangs straight down off his shoulders, not round his belly
	var front := smoothstep(deg_to_rad(95.0), deg_to_rad(150.0), absf(a))
	p.z += 0.035 * front * smoothstep(0.1, 0.4, v)
	# (and at his throat it falls open)
	var top := smoothstep(0.40, 0.0, v)
	if not pulled or u <= 0.0:
		p.y -= 0.075 * front * top
		p.z += 0.030 * front * top
	else:
		# (up at his chin and round it, no higher: his mouth is at 1.52)
		p.y += 0.012 * smoothstep(0.0, 0.25, u) * top - 0.052 * front * top
		p.z += 0.088 * front * top
		p.x += 0.02 * front
		# (over his wrist, up at his chin)
		p.z += 0.085 * exp(-pow((v - 0.41) / 0.10, 2.0)) * smoothstep(deg_to_rad(108.0), deg_to_rad(145.0), a) * lerpf(1.0, 0.5, smoothstep(deg_to_rad(165.0), deg_to_rad(190.0), a))
	# its hem isn't level
	p.y += 0.020 * n.get_noise_2d(a * 1.6, 9.0) * smoothstep(0.7, 1.0, v)
	return p


static func _normals(vs: PackedVector3Array, ix: PackedInt32Array) -> PackedVector3Array:
	var out := PackedVector3Array()
	out.resize(vs.size())
	for i in range(0, ix.size(), 3):
		var c := (vs[ix[i + 2]] - vs[ix[i]]).cross(vs[ix[i + 1]] - vs[ix[i]])
		for k in 3:
			out[ix[i + k]] += c
	for i in out.size():
		out[i] = out[i].normalized()
	return out
