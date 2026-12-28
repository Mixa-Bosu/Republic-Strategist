class_name ColdRooms
extends RefCounted
## What the inside of Cold Store Nine is made of (story/cold/in, cells and
## office): near-black blue steel in big even plates, thin cold white lamp
## lines, small labels, paper forms. General Renn keeps it, so nothing in here
## is dirty, loose or crooked.
##
## The steel is polished: it shows the lamp lines of the room it is in, softer
## the further off they are. A room hands its lines over once (Steel.lines) and
## every plate, floor and door made from it has them.

const FORMS := "res://assets/models/cold_forms.jpg"      # eight of his forms, four to a row
const FORM := Vector2(0.27, 0.36)                        # one of them, in metres
const COLD := Color("cfe2ff")                            # his lamps
const PITCH := 2.75                                      # from one shelf to the next one up
const BAY := 1.65                                        # and from one tube to the next
const TUBE_R := 0.55

const STEEL := "
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// Blue steel in plates, and in it the lamps of the room.
uniform vec3 col = vec3(0.02, 0.028, 0.04);
uniform vec3 glow = vec3(0.81, 0.89, 1.0);
uniform vec2 plate = vec2(1.65, 2.75);
uniform vec2 shift = vec2(0.0);
uniform float rough = 0.42;
uniform float metal = 0.35;
uniform float shine = 1.0;
uniform float blur = 0.05;
uniform float fill = 0.0;
uniform float sheen = 0.05;
uniform int lines = 0;
uniform vec4 from[14];
uniform vec4 to[14];
uniform sampler2D grime : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
varying vec3 wp;
varying vec3 wn;
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize(mat3(MODEL_MATRIX) * NORMAL);
}
float h(vec2 p) { return fract(sin(dot(p, vec2(12.99, 78.23))) * 43758.5); }
void fragment() {
	vec3 n = normalize(wn);
	vec3 a = abs(n);
	vec2 q = a.y > 0.6 ? wp.xz : (a.x > a.z ? wp.zy : wp.xy);
	vec2 g = (q + shift) / plate;
	vec2 w = fwidth(g) * 1.2 + 0.0001;
	vec2 e = 0.5 - abs(fract(g) - 0.5);
	vec2 s = 1.0 - smoothstep(vec2(0.0018), vec2(0.0018) + w, e);
	float far = clamp(1.0 - max(w.x, w.y) * 4.0, 0.0, 1.0);
	float seam = max(s.x, s.y) * far;
	float tone = mix(1.0, 0.80 + 0.40 * h(floor(g)), 0.55);
	float smear = texture(grime, q * 0.31).g;
	float m = texture(grime, q * 0.093 + 0.37).r;
	ALBEDO = col * tone * (0.82 + 0.36 * m) * (1.0 - 0.7 * seam);
	METALLIC = metal;
	SPECULAR = 0.5;
	ROUGHNESS = clamp(rough + (smear - 0.4) * 0.22, 0.12, 1.0);
	// the lamp lines, as the steel shows them
	vec3 v = normalize(wp - CAMERA_POSITION_WORLD);
	vec3 r = reflect(v, normalize(n + (vec3(m, smear, 1.0 - m) - 0.45) * 0.018));
	float sum = 0.0;
	for (int i = 0; i < lines; i++) {
		vec3 u = to[i].xyz - from[i].xyz;
		vec3 o = wp - from[i].xyz;
		float b = dot(r, u);
		float c = dot(u, u);
		float k = clamp((dot(u, o) - b * dot(r, o)) / max(c - b * b, 0.0001), 0.0, 1.0);
		vec3 on = from[i].xyz + u * k;
		float t = dot(on - wp, r);
		float d = length(wp + r * max(t, 0.0) - on);
		float wide = to[i].w + max(t, 0.0) * blur;
		sum += from[i].w * exp(-d * d / (wide * wide)) * min(1.0, to[i].w * 3.0 / wide) * step(0.02, t);
	}
	float edge = pow(1.0 - clamp(dot(-v, n), 0.0, 1.0), 4.0);
	EMISSION = glow * (sum * shine * mix(0.22, 1.0, edge) * (1.0 - 0.8 * seam) * (0.75 + 0.5 * smear) + sheen * edge * 0.6) + col * fill * tone * (1.0 - 0.7 * seam);
}
"

const PANE := "
shader_type spatial;
render_mode unshaded;
uniform vec3 glow = vec3(1.0);
uniform float power = 1.0;
void fragment() { ALBEDO = glow * power + vec3(0.012, 0.014, 0.018); }
"

## Many forms in one mesh. COLOR.r is how bright it hangs, COLOR.g its own
## moment. In a draught, or when the guns go, they stir: `stir` 0 to 1.
const PAPER := "
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
uniform sampler2D t : source_color, filter_linear_mipmap_anisotropic;
uniform float stir = 0.0;
uniform float light = 1.0;
uniform vec3 tint = vec3(0.90, 0.96, 1.0);
varying vec3 c;
void vertex() {
	c = COLOR.rgb;
	float down = UV2.y;
	float p = COLOR.g * 40.0;
	float s = sin(TIME * (3.1 + COLOR.g * 1.7) + p) * 0.6 + sin(TIME * 7.3 + p * 2.3) * 0.4;
	VERTEX += NORMAL * (0.012 + (0.055 + 0.05 * s) * stir) * down * down;
	VERTEX.y += 0.02 * stir * down * down * abs(s);
}
void fragment() {
	vec3 p = texture(t, UV).rgb;
	ALBEDO = p * tint * c.r * light * (FRONT_FACING ? 1.0 : 0.35) * mix(1.06, 0.82, UV2.y);
}
"

## The padding in a tube. There's no lamp in every one of them: the light comes
## down over it in the paint.
const PAD := "
shader_type spatial;
render_mode unshaded, cull_back;
uniform vec3 glow = vec3(0.81, 0.89, 1.0);
uniform float power = 1.0;
uniform float tall = 2.5;
varying vec3 lp;
varying vec3 ln;
void vertex() { lp = VERTEX; ln = NORMAL; }
void fragment() {
	float up = clamp(lp.y / tall, 0.0, 1.0);
	// (its ribs catch the lamp in the lid on their upper sides)
	float rib = 0.70 + 0.30 * smoothstep(-0.35, 0.55, ln.y);
	float mid = 0.50 + 0.50 * smoothstep(0.0, 0.9, abs(ln.z));
	float l = 0.30 + 0.85 * exp(-(1.0 - up) * 2.6) + 0.22 * exp(-up * 6.0);
	ALBEDO = mix(vec3(0.16, 0.21, 0.29), glow * 0.72, clamp(l * 0.8, 0.0, 1.0)) * l * rib * mid * power;
}
"


## The steel of one room, with the lamp lines of that room in it.
class Steel extends RefCounted:
	var lines: Array = []                 # [from, to, how bright, how thick]
	var _made := {}

	func line(a: Vector3, b: Vector3, power := 1.0, r := 0.03) -> void:
		lines.append([a, b, power, r])

	## `kind`: floor, wall, dark, trim, door, desk.
	func mat(kind := "wall") -> ShaderMaterial:
		if _made.has(kind):
			return _made[kind]
		var p: Dictionary = {
			"floor": {"col": Color("0f151d"), "plate": Vector2(BAY, BAY), "rough": 0.22, "metal": 0.2, "shine": 1.0, "blur": 0.045, "sheen": 0.03},
			"wall": {"col": Color("1a2430"), "plate": Vector2(BAY, PITCH), "rough": 0.42, "metal": 0.35, "shine": 0.42, "blur": 0.12, "sheen": 0.05},
			"dark": {"col": Color("10161e"), "plate": Vector2(50, 50), "rough": 0.5, "metal": 0.3, "shine": 0.28, "blur": 0.2, "sheen": 0.06},
			"trim": {"col": Color("2e3a48"), "plate": Vector2(50, 50), "rough": 0.34, "metal": 0.5, "shine": 0.5, "blur": 0.16, "sheen": 0.10},
			"door": {"col": Color("1d2834"), "plate": Vector2(50, 0.55), "rough": 0.34, "metal": 0.45, "shine": 0.6, "blur": 0.09, "sheen": 0.06},
			"desk": {"col": Color("0c1118"), "plate": Vector2(50, 50), "rough": 0.12, "metal": 0.15, "shine": 1.2, "blur": 0.025, "sheen": 0.05},
		}[kind]
		var c: Color = p.col
		p.col = Vector3(c.r, c.g, c.b)
		var m := CineKit.shader_mat(STEEL, p)
		m.set_shader_parameter("grime", load(LiveSet.GRIME))
		var from := PackedVector4Array()
		var to := PackedVector4Array()
		for l in lines.slice(0, 14):
			from.append(Vector4(l[0].x, l[0].y, l[0].z, l[2]))
			to.append(Vector4(l[1].x, l[1].y, l[1].z, l[3]))
		m.set_shader_parameter("lines", from.size())
		if not from.is_empty():
			from.resize(14)
			to.resize(14)
			m.set_shader_parameter("from", from)
			m.set_shader_parameter("to", to)
		_made[kind] = m
		return m

	func set_all(what: String, v: Variant) -> void:
		for k in _made:
			(_made[k] as ShaderMaterial).set_shader_parameter(what, v)

	## The lamps burn so bright now (1: as they were made).
	func burn(k: float) -> void:
		set_all("glow", Vector3(COLD.r, COLD.g, COLD.b) * k)


static func pane(col := COLD, power := 1.6) -> ShaderMaterial:
	return CineKit.shader_mat(PANE, {"glow": Vector3(col.r, col.g, col.b), "power": power})


static func quiet(m: GeometryInstance3D) -> GeometryInstance3D:
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return m


## Everybody is in the pose he was just given, at once: [pose] takes more than
## half a second, and a scene that opens on it showed them all sit down through
## their benches. For the dark before the first picture.
static func settled(stage: LiveStage) -> void:
	if stage == null:
		return
	for m: LiveMan in stage.men.values():
		if m.man == null or not is_instance_valid(m.man) or m == stage.me or m.free:
			continue
		if m.man.flow != null:
			m.man.flow.cut()
		if m.body != null and is_instance_valid(m.body):
			m.body.reset()


## Gets going and slows down again: 0 to 1.
static func eased(u: float) -> float:
	u = clampf(u, 0.0, 1.0)
	return u * u * u * (u * (u * 6.0 - 15.0) + 10.0)


# ================================================================ forms

static func paper() -> ShaderMaterial:
	return CineKit.shader_mat(PAPER, {"t": load(FORMS)})


## Forms hanging about, one mesh: each [where its hole is (Transform3D, it
## faces +z), which of the eight, how bright].
static func forms(up: Node3D, list: Array, mat: Material, size := FORM) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const ROWS := 5
	for i in list.size():
		var x: Transform3D = list[i][0]
		var k := int(list[i][1])
		var at := Vector2(k % 4, k / 4) * Vector2(0.25, 0.5)
		var own := fposmod(i * 0.61803 + 0.13, 1.0)
		for j in ROWS:
			var v0 := float(j) / ROWS
			var v1 := float(j + 1) / ROWS
			for c in [Vector2(0, v0), Vector2(1, v0), Vector2(1, v1), Vector2(0, v0), Vector2(1, v1), Vector2(0, v1)]:
				st.set_color(Color(list[i][2], own, 0))
				st.set_normal(x.basis.z)
				st.set_uv(at + Vector2(lerpf(0.004, 0.246, c.x), lerpf(0.006, 0.494, c.y)))
				st.set_uv2(c)
				st.add_vertex(x * Vector3((c.x - 0.5) * size.x, (0.06 - c.y) * size.y, 0.0))
	var m := MeshInstance3D.new()
	m.mesh = st.commit()
	m.material_override = mat
	quiet(m)
	up.add_child(m)
	m.add_to_group("loose")
	return m


# ================================================================ a tube

static var _tube: Dictionary = {}

## One empty stasis tube, its pane gone round to the side: the same as the one
## they had you in, a size smaller. {steel, dark, pad, glow, glass}: meshes, to
## be drawn many times (lid is painted like the pad: a dull glass in the ring). It stands on y 0 and looks +z.
static func tube() -> Dictionary:
	if not _tube.is_empty():
		return _tube
	var hold := Node3D.new()
	var k := {"steel": Node3D.new(), "dark": Node3D.new(), "pad": Node3D.new(), "glow": Node3D.new(), "lid": Node3D.new(), "glass": Node3D.new()}
	for n: Node3D in k.values():
		hold.add_child(n)
	var none := StandardMaterial3D.new()
	var r := TUBE_R
	# foot, lid
	VetKit.lathe(k.dark, [[0.0, 0.0], [r * 1.24, 0.0], [r * 1.24, 0.09], [r * 1.14, 0.14], [r * 1.14, 0.20], [r * 1.02, 0.25], [0.0, 0.25]], none, Vector3.ZERO, 16)
	VetKit.lathe(k.steel, [[r, 0.25], [r, 0.30], [r * 0.94, 0.33], [0.0, 0.33]], none, Vector3.ZERO, 26)
	VetKit.lathe(k.steel, [[0.0, 2.10], [r * 0.92, 2.10], [r, 2.13], [r * 1.05, 2.18], [r * 1.05, 2.32], [r * 0.95, 2.40], [r * 0.6, 2.45], [0.0, 2.45]], none, Vector3.ZERO, 26)
	VetKit.lathe(k.dark, [[r * 1.056, 2.21], [r * 1.056, 2.28]], none, Vector3.ZERO, 26)
	# the shell behind him, its padding
	VetKit.lathe(k.steel, [[r, 0.31], [r, 2.14]], none, Vector3.ZERO, 16, false, 100, 260)
	var rib := []
	for i in 25:      # (eight cushions, one over the other)
		rib.append([r * [0.915, 0.855, 0.855][i % 3], lerpf(0.34, 2.10, (floorf(i / 3.0) + [0.0, 0.12, 0.88][i % 3]) / 8.0)])
	rib.reverse()
	VetKit.lathe(k.pad, rib, none, Vector3.ZERO, 16, false, 98, 262)
	for s: float in [-1.0, 1.0]:
		VetKit.box(k.dark, Vector3(0.12, 1.84, 0.11), Vector3(s * r * 0.98, 1.22, 0.0), none)
		VetKit.box(k.glow, Vector3(0.022, 1.56, 0.012), Vector3(s * r * 0.92, 1.24, 0.062), none)
		for y: float in [0.52, 0.94, 1.56, 1.92]:
			VetKit.box(k.steel, Vector3(0.15, 0.07, 0.14), Vector3(s * r, y, 0), none)
		# what held him: straps, undone, hanging straight
		VetKit.box(k.dark, Vector3(0.05, 0.34, 0.012), Vector3(s * 0.27, 1.17, -0.30), none, Vector3(4, s * -30, 0))
		VetKit.box(k.dark, Vector3(0.05, 0.26, 0.012), Vector3(s * 0.25, 0.60, -0.31), none, Vector3(4, s * -30, 0))
		VetKit.box(k.steel, Vector3(0.062, 0.05, 0.02), Vector3(s * 0.27, 0.99, -0.29), none, Vector3(4, s * -30, 0))
	VetKit.box(k.dark, Vector3(0.24, 0.20, 0.08), Vector3(0, 1.86, -0.38), none)
	# the light in the lid
	VetKit.lathe(k.lid, [[0.0, 2.092], [r * 0.50, 2.092]], none, Vector3.ZERO, 20, true)
	VetKit.lathe(k.glow, [[r * 0.54, 2.090], [r * 0.60, 2.090]], none, Vector3.ZERO, 20, true)
	VetKit.lathe(k.glow, [[r * 1.146, 0.155], [r * 1.146, 0.18]], none, Vector3.ZERO, 16)
	# the pane, gone round until it stands at his left like a wing
	VetKit.lathe(k.glass, [[r * 1.10, 0.36], [r * 1.10, 2.08]], none, Vector3.ZERO, 14, true, 42, 128)
	for a: float in [42.0, 128.0]:
		VetKit.lathe(k.steel, [[r * 1.09, 0.34], [r * 1.13, 0.34], [r * 1.13, 2.10], [r * 1.09, 2.10]], none, Vector3.ZERO, 2, true, a - 1.6, a + 1.6)
	for y: float in [0.35, 2.06]:
		VetKit.lathe(k.steel, [[r * 1.09, y], [r * 1.13, y], [r * 1.13, y + 0.035], [r * 1.09, y + 0.035]], none, Vector3.ZERO, 14, true, 42, 128)
	# the box on its foot, and the hook the form hangs from
	VetKit.box(k.dark, Vector3(0.34, 0.16, 0.12), Vector3(0, 0.24, r * 1.12), none, Vector3(-24, 0, 0))
	VetKit.box(k.glow, Vector3(0.10, 0.012, 0.01), Vector3(-0.06, 0.262, r * 1.12 + 0.066), none, Vector3(-24, 0, 0))
	VetKit.rod(k.steel, Vector3(HOOK.x, HOOK.y + 0.012, 0.03), HOOK + Vector3(0, 0.012, 0.02), 0.007, none)
	VetKit.rod(k.steel, HOOK + Vector3(0, 0.014, 0.018), HOOK + Vector3(0, -0.012, 0.018), 0.006, none)
	VetKit.rod(k.steel, Vector3(HOOK.x, HOOK.y - 0.16, 0.03), Vector3(HOOK.x, HOOK.y + 0.01, 0.22), 0.005, none)
	for key in k:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for m: Node in (k[key] as Node3D).find_children("*", "MeshInstance3D", true, false):
			var mi := m as MeshInstance3D
			for i in mi.mesh.get_surface_count():
				var own := SurfaceTool.new()
				own.create_from(mi.mesh, i)
				own.index()
				st.append_from(own.commit(), 0, mi.transform)
		_tube[key] = st.commit()
	hold.free()
	return _tube


const HOOK := Vector3(-0.56, 1.60, 0.60)      # where the form hangs on a tube: from an arm on its frame, out over the edge of the shelf

const GLASS := "
shader_type spatial;
render_mode blend_add, depth_draw_never, cull_disabled, unshaded, shadows_disabled;
uniform vec3 c = vec3(0.81, 0.89, 1.0);
uniform float power = 1.0;
void fragment() {
	float f = pow(1.0 - abs(dot(normalize(NORMAL), VIEW)), 2.2);
	ALBEDO = c * (0.018 + 0.30 * f) * power;
}
"


## Tubes at all of these places: a few draws for each lot (give it no more
## than stand within 8 m or so: a mesh gets eight lamps).
static func tubes(up: Node3D, at: Array, steel: Steel, pad_mat: Material, glow_mat: Material, glass_mat: Material, shadow := false) -> void:
	var made := tube()
	var paint := {"steel": steel.mat("trim"), "dark": steel.mat("dark"), "pad": pad_mat, "glow": glow_mat, "lid": pad_mat, "glass": glass_mat}
	for key in made:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = made[key]
		mm.instance_count = at.size()
		for i in at.size():
			mm.set_instance_transform(i, at[i])
		var n := MultiMeshInstance3D.new()
		n.multimesh = mm
		n.material_override = paint[key]
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow and key in ["steel", "dark"] else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		up.add_child(n)


# ================================================================ his voice

## A loudspeaker on a wall: a flat box with a round grille and a small lamp.
## It looks +z. {node, lamp (its glass), light}
static func speaker(up: Node3D, at: Vector3, yaw: float, steel: Steel, size := 1.0) -> Dictionary:
	var n := Node3D.new()
	n.scale = Vector3.ONE * size
	n.position = at
	n.rotation_degrees.y = yaw
	up.add_child(n)
	var trim := steel.mat("trim")
	var dark := steel.mat("dark")
	VetKit.box(n, Vector3(0.66, 0.42, 0.10), Vector3(0, 0, 0.05), dark)
	VetKit.box(n, Vector3(0.60, 0.36, 0.06), Vector3(0, 0, 0.11), trim)
	var ring := VetKit.lathe(n, [[0.152, 0.0], [0.152, 0.03], [0.134, 0.04], [0.128, 0.0]], dark, Vector3(-0.10, 0, 0.135), 32)
	ring.rotation_degrees.x = 90
	var well := VetKit.lathe(n, [[0.13, 0.004], [0.05, 0.020], [0.0, 0.026]], VetKit.worn(Color("050709"), 1.0, 0.2, 0.8, 0.0, 0.0), Vector3(-0.10, 0, 0.135), 24)
	well.rotation_degrees.x = 90
	for i in 7:
		var y := -0.108 + i * 0.036
		var w := 2.0 * sqrt(maxf(0.0, 0.129 * 0.129 - y * y))
		VetKit.box(n, Vector3(w, 0.010, 0.012), Vector3(-0.10, y, 0.166), trim)
	var glass := pane(Color("ff4a30"), 0.0)
	quiet(VetKit.box(n, Vector3(0.055, 0.055, 0.016), Vector3(0.18, 0.09, 0.145), glass))
	VetKit.words(n, "9", Vector3(0.18, -0.06, 0.142), 0, 0.0016, Color("8fa3bd"), 64, 0.8)
	var l := OmniLight3D.new()
	l.light_color = Color("ff5a3c")
	l.light_energy = 0.0
	l.omni_range = 3.4
	l.position = Vector3(0.12, 0.05, 0.42)
	n.add_child(l)
	return {"node": n, "lamp": glass, "light": l, "on": 0.0, "want": 0.0}


## A man's place for him who isn't there: the scene player hangs his words by
## it and his voice comes out of it. (A man's eyes are 1.62 over his feet.)
static func voice_at(at: Vector3) -> Node3D:
	var n := Node3D.new()
	n.name = "Voice"
	n.position = at - Vector3(0, 1.62, 0)
	return n


# ================================================================ dust

## Dust shaken loose from up there: it comes down in thin sheets and hangs.
static func dust(up: Node3D, at: Vector3, spread: Vector3, n: int, fall := 5.0, col := Color(0.62, 0.70, 0.82, 0.16)) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.34, 0.62)
	p.mesh = q
	var mat := BattleFx.paint("smoke_b", Color(1, 1, 1, 1), false)
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.vertex_color_use_as_albedo = true
	p.material_override = mat
	p.amount = n
	p.lifetime = fall
	p.one_shot = true
	p.explosiveness = 0.72
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = spread
	p.direction = Vector3.DOWN
	p.spread = 8.0
	p.gravity = Vector3(0, -0.55, 0)
	p.initial_velocity_min = 0.25
	p.initial_velocity_max = 1.1
	p.damping_min = 0.05
	p.damping_max = 0.25
	p.angle_max = 360.0
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.5
	var fade := Gradient.new()
	fade.set_color(0, Color(col, 0.0))
	fade.set_color(1, Color(col, 0.0))
	fade.add_point(0.12, col)
	fade.add_point(0.55, Color(col, col.a * 0.7))
	p.color_ramp = fade
	p.position = at
	p.emitting = false
	quiet(p)
	up.add_child(p)
	return p


## ... and the grit in it, which falls at once and ticks on the deck.
static func grit(up: Node3D, at: Vector3, spread: Vector3, n: int, high: float) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	var b := BoxMesh.new()
	b.size = Vector3(0.012, 0.012, 0.012)
	p.mesh = b
	p.material_override = VetKit.worn(Color("8c99aa"), 1.0, 0.3, 0.9, 0.0, 0.0)
	p.amount = n
	p.lifetime = sqrt(2.0 * high / 9.0)
	p.one_shot = true
	p.explosiveness = 0.8
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = spread
	p.direction = Vector3.DOWN
	p.spread = 10.0
	p.gravity = Vector3(0, -9.0, 0)
	p.initial_velocity_max = 0.4
	p.scale_amount_min = 0.4
	p.scale_amount_max = 1.4
	p.position = at
	p.emitting = false
	quiet(p)
	up.add_child(p)
	return p


## Specks that hang in the light and hardly move.
static func motes(up: Node3D, box: AABB, n: int) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.012, 0.012)
	p.mesh = q
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.vertex_color_use_as_albedo = true
	p.material_override = mat
	p.amount = n
	p.lifetime = 11.0
	p.preprocess = 11.0
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = box.size * 0.5
	p.gravity = Vector3.ZERO
	p.direction = Vector3(0.2, -1, 0.1)
	p.spread = 60.0
	p.initial_velocity_min = 0.02
	p.initial_velocity_max = 0.09
	p.scale_amount_min = 0.4
	p.scale_amount_max = 1.0
	var fade := Gradient.new()
	fade.set_color(0, Color(0.6, 0.72, 0.9, 0.0))
	fade.set_color(1, Color(0.6, 0.72, 0.9, 0.0))
	fade.add_point(0.3, Color(0.6, 0.72, 0.9, 0.42))
	fade.add_point(0.7, Color(0.6, 0.72, 0.9, 0.42))
	p.color_ramp = fade
	p.position = box.get_center()
	quiet(p)
	up.add_child(p)
	return p


## It clicks, and its lamp comes on: he's on. (off: he has let go of it)
static func talks(s: Dictionary, p: LivePlace, on: bool) -> void:
	if on == (float(s.want) > 0.0):
		return
	s.want = 1.0 if on else 0.0
	Sfx.play_from("radio_open" if on else "droid_radio_cut", p, (s.node as Node3D).position, -5.0 if on else -9.0, 0.02, 0.9, -3.0)


## Its lamp goes with his voice.
static func speaks(s: Dictionary, p: LivePlace, dt: float) -> void:
	if s.is_empty():
		return
	s.on = move_toward(float(s.on), float(s.want), dt / (0.06 if float(s.want) > 0.0 else 0.35))
	var k := float(s.on)
	if k > 0.0 and p.stage != null and p.stage.typing():
		var t := Time.get_ticks_msec() * 0.001 if not p is LiveSet else (p as LiveSet).t
		k *= 0.78 + 0.22 * sin(t * 19.0) * sin(t * 7.3 + 1.0)
	(s.lamp as ShaderMaterial).set_shader_parameter("power", 2.6 * k)
	(s.light as Light3D).light_energy = 1.7 * k


# ================================================================ what lies on his desk and his trolley

## His stamp, standing on its pad.
static func stamp(up: Node3D, at: Vector3, steel: Steel) -> void:
	var dark := steel.mat("dark")
	VetKit.box(up, Vector3(0.105, 0.022, 0.075), at + Vector3(0, 0.011, 0), dark)
	VetKit.box(up, Vector3(0.090, 0.006, 0.060), at + Vector3(0, 0.0245, 0), VetKit.worn(Color("5e1a24"), 1.0, 0.2, 0.9, 0.0, 0.0))
	VetKit.box(up, Vector3(0.080, 0.026, 0.048), at + Vector3(0, 0.040, 0), steel.mat("trim"))
	VetKit.lathe(up, [[0.013, 0.0], [0.010, 0.022], [0.017, 0.048], [0.018, 0.060], [0.012, 0.070], [0.0, 0.073]], VetKit.worn(Color("14181f"), 1.0, 0.1, 0.25, 0.1, 0.0), at + Vector3(0, 0.052, 0), 20)


## A pen lying along z (yaw 0), its middle at `at`.
static func pen(up: Node3D, at: Vector3, yaw: float) -> Node3D:
	var n := Node3D.new()
	up.add_child(n)
	n.position = at
	n.rotation_degrees.y = yaw
	var black := VetKit.worn(Color("0d1015"), 1.0, 0.1, 0.18, 0.2, 0.0)
	var silver := VetKit.worn(Color("a9b4c2"), 1.0, 0.1, 0.22, 0.8, 0.0)
	VetKit.rod(n, Vector3(0, 0.0055, -0.062), Vector3(0, 0.0055, 0.040), 0.0055, black)
	VetKit.rod(n, Vector3(0, 0.0055, 0.034), Vector3(0, 0.0055, 0.040), 0.0060, silver)
	VetKit.rod(n, Vector3(0, 0.0055, 0.040), Vector3(0, 0.0055, 0.062), 0.0036, silver)
	VetKit.box(n, Vector3(0.0028, 0.0020, 0.038), Vector3(0, 0.0120, -0.040), silver)
	return n
