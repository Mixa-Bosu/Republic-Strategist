class_name VetAboardThings
extends RefCounted
## What lies about in the scenes aboard the Mixoo-1 before and after
## Christophsis: Hunker's handbook, shut or open; the sack of flour and what's
## thrown of it; the flare; the parcel with the pilot's lunch; three permits.

const TALL := 0.215              # the handbook: how high a page is ...
const WIDE := 0.155              # ... and how wide
const THICK := 0.036             # shut

## Flour in the air: all of it one draw, moved by `t` (seconds since it was
## thrown), so that it stands still when the scene does.
const PUFFS := "shader_type spatial;
render_mode blend_mix, unshaded, depth_draw_never, cull_disabled, shadows_disabled;
uniform sampler2D tex : source_color, filter_linear_mipmap;
uniform sampler2D dt : hint_depth_texture, filter_nearest;
uniform vec3 col : source_color = vec3(0.8);
uniform float t = 0.0;
uniform float life = 6.0;
uniform float alpha = 0.5;
uniform vec3 way = vec3(0.0, 0.0, 1.0);
uniform float speed = 3.0;
varying flat float a;
varying flat vec2 spin;
float h(float n) { return fract(sin(n * 91.17) * 43758.5453); }
void vertex() {
	float s = INSTANCE_CUSTOM.w * 977.0;
	vec3 r = INSTANCE_CUSTOM.xyz * 2.0 - 1.0;
	float late = h(s) * 0.16;
	float u = max(0.0, t - late);
	float fast = mix(0.45, 1.0, h(s + 1.0));
	float slows = 3.4;
	float gone = (1.0 - exp(-slows * u)) / slows;
	vec3 v = normalize(way + r * mix(0.10, 0.62, h(s + 2.0))) * speed * fast;
	vec3 p = v * gone + r * (0.06 + 0.20 * (1.0 - exp(-u * 0.7)) + 0.030 * u);
	p.y += -0.13 * u * h(s + 3.0) - 0.05 * u + 0.05 * sin(u * 0.8 + s);
	p.x += 0.06 * sin(u * 0.6 + s * 1.7);
	p.z += 0.06 * cos(u * 0.5 + s * 1.3);
	float mine = life * mix(0.45, 1.0, h(s + 4.0));
	float grown = mix(0.10, 0.62, h(s + 5.0)) * (0.35 + 1.5 * (1.0 - exp(-1.7 * u)) + 0.10 * u);
	a = smoothstep(0.0, 0.05, u) * (1.0 - smoothstep(mine * 0.25, mine, u)) * alpha * mix(0.4, 1.0, h(s + 6.0)) / (0.55 + grown);
	float ang = s + u * (h(s + 7.0) - 0.5) * 0.9;
	spin = vec2(cos(ang), sin(ang));
	vec3 at = (MODEL_MATRIX * vec4(p, 1.0)).xyz;
	at.y = max(at.y, 0.05);
	vec3 rx = INV_VIEW_MATRIX[0].xyz; vec3 ry = INV_VIEW_MATRIX[1].xyz;
	at += (rx * VERTEX.x + ry * VERTEX.y) * grown;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(at, 1.0);
	VERTEX = (VIEW_MATRIX * vec4(at, 1.0)).xyz;
}
void fragment() {
	vec2 u = mat2(vec2(spin.x, spin.y), vec2(-spin.y, spin.x)) * (UV - 0.5) + 0.5;
	vec4 v = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, texture(dt, SCREEN_UV).r * 2.0 - 1.0, 1.0);
	float gap = VERTEX.z - v.z / v.w;
	float soft = smoothstep(0.0, 0.30, gap) * smoothstep(0.10, 0.55, -VERTEX.z);
	ALBEDO = col;
	// (round, however it is turned: the picture's own corners never show)
	ALPHA = texture(tex, u).a * a * soft * smoothstep(0.5, 0.36, length(UV - 0.5));
}"

const ON_FLOOR := "shader_type spatial;
render_mode blend_mix, depth_draw_never, shadows_disabled;
uniform sampler2D g : source_color, repeat_enable, filter_linear_mipmap;
uniform float k = 0.0;
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float n = texture(g, UV * 1.3).r * 0.6 + texture(g, UV * 3.1 + 0.3).r * 0.4;
	float m = textureLod(g, vec2(0.5), 10.0).r;
	float d = smoothstep(1.0, 0.1, length(p) + (n / m - 1.0) * 0.5) * smoothstep(1.0, 0.85, max(abs(p.x), abs(p.y)));
	ALBEDO = vec3(0.80, 0.785, 0.75);
	ROUGHNESS = 1.0;
	SPECULAR = 0.05;
	ALPHA = d * k;
}"


## Hunker's handbook, the cover gone soft: its middle, shut, is its own zero;
## the back lies on y = 0-, the top of a page towards -z. open_ it with fold().
static func handbook() -> Node3D:
	var n := Node3D.new()
	n.name = "Handbook"
	var cover := VetKit.worn(Color("5a2f22"), 0.4, 0.8, 0.85, 0.0, 0.0)
	var paper := StandardMaterial3D.new()
	paper.albedo_color = Color("e6dcc4")
	paper.roughness = 0.95
	var under := THICK / 2.0
	for s in [1.0, -1.0]:
		var hinge := Node3D.new()            # (the spine is on his left)
		hinge.name = "Right" if s > 0.0 else "Left"
		n.add_child(hinge)
		hinge.position = Vector3(-WIDE / 2.0, -under + 0.018, 0)
		VetKit.box(hinge, Vector3(WIDE + 0.004, 0.0035, TALL + 0.006), Vector3(s * WIDE / 2.0, -0.0155, 0), cover)
		VetKit.box(hinge, Vector3(WIDE - 0.012, 0.013, TALL - 0.012), Vector3(s * (WIDE / 2.0 - 0.004), -0.0072, 0), paper)
		var t := BookPages.tex("stick" if s < 0.0 else "breathe")
		if t != null:
			var p := VetKit.picture(hinge, t, WIDE - 0.014, TALL - 0.014, Vector3(s * (WIDE / 2.0 - 0.004), -0.0003, 0))
			p.basis = Basis(Vector3.RIGHT, -PI / 2.0)
			var pm := StandardMaterial3D.new()
			pm.albedo_texture = t
			pm.roughness = 0.95
			pm.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
			p.material_override = pm
	# a paler patch on the front where a label was, and the spine
	var front := n.get_node("Left") as Node3D
	VetKit.box(front, Vector3(0.075, 0.0012, 0.045), Vector3(-WIDE / 2.0, -0.0176, -0.035), VetKit.worn(Color("b09a78"), 0.4, 0.9, 0.9, 0.0, 0.0))
	VetKit.box(n, Vector3(0.004, THICK - 0.004, TALL + 0.004), Vector3(-WIDE / 2.0 - 0.001, 0, 0), cover).name = "Spine"
	fold(n, 0.0)
	return n


## 0 shut, 1 lying open.
static func fold(book: Node3D, k: float) -> void:
	var l := book.get_node("Left") as Node3D
	var r := book.get_node("Right") as Node3D
	l.basis = Basis(Vector3.BACK, -lerpf(PI, 0.16, k))
	r.basis = Basis(Vector3.BACK, 0.16 * k)
	(book.get_node("Spine") as Node3D).visible = k < 0.25


## A flare: a dull red stick, a cap, a cord.
static func flare() -> Node3D:
	var n := Node3D.new()
	n.name = "Flare"
	var red := VetKit.worn(Color("8f2f22"), 0.4, 0.6, 0.7, 0.0, 0.0)
	var dark := VetKit.worn(Color("24272c"), 0.4, 0.6, 0.6, 0.2, 0.0)
	var pale := VetKit.worn(Color("c9c2ae"), 0.4, 0.6, 0.9, 0.0, 0.0)
	VetKit.rod(n, Vector3(0, 0.019, -0.13), Vector3(0, 0.019, 0.10), 0.019, red)
	VetKit.rod(n, Vector3(0, 0.019, 0.10), Vector3(0, 0.019, 0.15), 0.021, dark)
	VetKit.rod(n, Vector3(0, 0.019, -0.045), Vector3(0, 0.019, -0.015), 0.0196, pale)
	VetKit.cable(n, [Vector3(0, 0.02, 0.15), Vector3(0.02, 0.006, 0.185), Vector3(-0.02, 0.005, 0.21), Vector3(0.0, 0.005, 0.17)], 0.0025, dark)
	return n


const LOOP := 0.125               # from the middle of the parcel to where a hand has it by its string

## Something to eat, wrapped in paper and tied up.
static func lunch() -> Node3D:
	var n := Node3D.new()
	n.name = "Lunch"
	var paper := VetKit.worn(Color("b49a72"), 0.3, 0.5, 0.95, 0.0, 0.0)
	var string := VetKit.worn(Color("ded6c2"), 0.3, 0.3, 0.95, 0.0, 0.0)
	VetKit.box(n, Vector3(0.115, 0.052, 0.15), Vector3.ZERO, paper, Vector3(0, 0, 1.5))
	VetKit.box(n, Vector3(0.10, 0.014, 0.135), Vector3(0.002, 0.030, 0), paper, Vector3(3, 6, -2))
	for s in [-1.0, 1.0]:
		VetKit.box(n, Vector3(0.05, 0.034, 0.02), Vector3(0.0, 0.0, s * 0.078), paper, Vector3(s * 14, 0, 0))
	VetKit.box(n, Vector3(0.121, 0.074, 0.004), Vector3(0, 0.004, 0.012), string)
	VetKit.box(n, Vector3(0.004, 0.074, 0.157), Vector3(0.008, 0.004, 0), string)
	var loop := Node3D.new()          # (what he carries it by)
	loop.name = "Loop"
	loop.visible = false
	n.add_child(loop)
	VetKit.cable(loop, [Vector3(-0.030, 0.004, -0.078), Vector3(-0.026, 0.002, -0.106), Vector3(-0.012, 0.0, -LOOP), Vector3(0.012, 0.0, -LOOP), Vector3(0.026, 0.002, -0.106), Vector3(0.030, 0.004, -0.078)], 0.0022, string)
	return n


## Three miners' permits, held like cards.
static func permits() -> Node3D:
	var n := Node3D.new()
	n.name = "Permits"
	var card := VetKit.worn(Color("b9c4c2"), 0.3, 0.4, 0.8, 0.0, 0.0)
	var dark := VetKit.worn(Color("39434c"), 0.3, 0.3, 0.8, 0.0, 0.0)
	var red := VetKit.worn(Color("8f3a2c"), 0.3, 0.3, 0.8, 0.0, 0.0)
	for i in 3:
		var c := Node3D.new()
		n.add_child(c)
		c.position = Vector3((i - 1) * 0.022, i * 0.003, absf(i - 1) * -0.006)
		c.rotation.y = -(i - 1) * 0.26
		VetKit.box(c, Vector3(0.072, 0.0016, 0.108), Vector3(0, 0, 0.03), card)
		VetKit.box(c, Vector3(0.026, 0.0006, 0.032), Vector3(-0.015, 0.0011, 0.058), dark)
		VetKit.box(c, Vector3(0.022, 0.0006, 0.022), Vector3(0.018, 0.0011, 0.002), red, Vector3(0, 20, 0))
		for k in 3:
			VetKit.box(c, Vector3(0.026, 0.0006, 0.003), Vector3(0.018, 0.0011, 0.066 - k * 0.010), dark)
	return n


## A sack of flour, open, most of it still in there. Its foot is its zero.
static func sack() -> Node3D:
	var n := Node3D.new()
	n.name = "Sack"
	var rings := [[0.0, 0.0], [0.17, 0.004], [0.215, 0.035], [0.232, 0.10], [0.236, 0.18], [0.224, 0.27], [0.206, 0.345], [0.196, 0.40], [0.214, 0.425], [0.222, 0.452], [0.208, 0.474], [0.188, 0.466], [0.178, 0.43], [0.172, 0.39]]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var seg := 44
	var noise := FastNoiseLite.new()
	noise.seed = 4
	noise.frequency = 1.0
	var at := func(i: int, k: int) -> Vector3:
		var a := TAU * (k % seg) / seg
		var r: float = rings[i][0]
		var y: float = rings[i][1]
		var loose := smoothstep(0.02, 0.12, y)
		r *= 1.0 + loose * (0.085 * noise.get_noise_3d(cos(a) * 1.4, y * 5.0, sin(a) * 1.4) + 0.030 * sin(a * 9.0 + y * 6.0) * smoothstep(0.25, 0.42, y))
		return Vector3(cos(a) * r * 1.10, y + 0.022 * loose * noise.get_noise_3d(cos(a) * 1.8, 7.0, sin(a) * 1.8), sin(a) * r * 0.90)
	st.set_smooth_group(0)
	for i in rings.size() - 1:
		for k in seg:
			for v in [[i, k], [i + 1, k + 1], [i + 1, k], [i, k], [i, k + 1], [i + 1, k + 1]]:
				st.set_uv(Vector2(float(v[1]) / seg * 4.0, float(v[0]) * 0.25))
				st.add_vertex(at.call(v[0], v[1]))
	st.index()
	st.generate_normals()
	var m := MeshInstance3D.new()
	m.mesh = st.commit()
	m.material_override = VetKit.worn(Color("a08d6d"), 0.35, 0.55, 0.97, 0.0, 0.0)
	n.add_child(m)
	var white := StandardMaterial3D.new()
	white.albedo_color = Color("d8d3c8")
	white.roughness = 1.0
	white.metallic_specular = 0.05
	# the flour in it: a low heap that ends at the sack's own wall
	var top := SurfaceTool.new()
	top.begin(Mesh.PRIMITIVE_TRIANGLES)
	top.set_smooth_group(0)
	var heap := [[1.0, 0.386], [0.62, 0.402], [0.28, 0.414], [0.0, 0.418]]
	for i in heap.size() - 1:
		for k in seg:
			for v in [[i, k], [i, k + 1], [i + 1, k + 1], [i, k], [i + 1, k + 1], [i + 1, k]]:
				var p: Vector3 = at.call(rings.size() - 1, v[1])
				var f: Array = heap[v[0]]
				top.add_vertex(Vector3(p.x * float(f[0]), f[1], p.z * float(f[0])))
	top.index()
	top.generate_normals()
	var flour := MeshInstance3D.new()
	flour.name = "Flour"
	flour.mesh = top.commit()
	flour.material_override = white
	n.add_child(flour)
	# some of it has gone over the rim: crumbs of different size, on it and inside it
	for e in [[5, 10], [19, 6], [34, 8]]:
		for i in int(e[1]):
			var on: Vector3 = at.call(9 + i % 3, int(e[0]) + (i * 5) % 7 - 3)
			VetKit.ball(n, on * Vector3(0.985, 1.0, 0.985), 0.010 + 0.011 * fposmod(i * 0.37, 1.0), white, 8).scale = Vector3(1.0, 0.6, 1.0)
	return n


## A handful of it, thrown: the puffs of one throw. Set "t" as time goes by.
static func thrown(up: Node3D, from: Vector3, way: Vector3, speed := 3.2, many := 60, alpha := 0.42, life := 7.0) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = QuadMesh.new()          # (one metre)
	mm.instance_count = many
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(from) + many
	for i in many:
		mm.set_instance_transform(i, Transform3D.IDENTITY)
		mm.set_instance_custom_data(i, Color(rng.randf(), rng.randf(), rng.randf(), rng.randf()))
	var m := MultiMeshInstance3D.new()
	m.name = "Thrown"
	m.multimesh = mm
	m.material_override = CineKit.shader_mat(PUFFS, {"tex": VetKit.puff_tex(), "col": Color("b9b4a9"), "life": life, "alpha": alpha, "way": way.normalized(), "speed": speed})
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.custom_aabb = AABB(Vector3(-3, -2.5, -3), Vector3(6, 5, 6))
	up.add_child(m)
	m.position = from
	return m


## What comes down of it: white on the deck round where they stood. "k" 0 to 1.
static func on_floor(up: Node3D, at: Vector3, size: Vector2) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var p := PlaneMesh.new()
	p.size = size
	m.mesh = p
	m.material_override = CineKit.shader_mat(ON_FLOOR, {"g": load(VetKit.GRIME), "k": 0.0})
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	up.add_child(m)
	m.position = at + Vector3(0, 0.006, 0)
	return m
