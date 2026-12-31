class_name VetKit
extends RefCounted
## What the places of the Christophsis chapter are built from: boxes, turned
## shapes and rods in worn paint, light, smoke, sparks and bolts.
##
## Every builder takes the node it goes into first. When a place is up, call
## weld() on it: everything that never moves becomes one mesh per material.

const GRIME := "res://assets/ground/dirty_concrete_albedo.jpg"

## Paint with dirt in it, the dirt laid on by where it is in the world (so two
## plates side by side don't repeat). foot: darker towards the floor.
const WORN := "shader_type spatial;
uniform vec3 col = vec3(0.5); uniform sampler2D own : source_color, filter_linear_mipmap_anisotropic, hint_default_white;
uniform sampler2D grime : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float size = 2.6; uniform float dirt = 0.9; uniform float rough = 0.62; uniform float metal = 0.2; uniform float foot = 0.5; uniform float base = 0.0; uniform bool rides = false;
varying vec3 wp; varying vec3 wn;
void vertex() {
	if (rides) { vec3 k = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz)); wp = VERTEX * k; wn = normalize(NORMAL / k); }
	else { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = normalize(mat3(MODEL_MATRIX) * NORMAL); }
}
vec3 tri(sampler2D s, vec3 p, vec3 w) { return texture(s, p.zy).rgb * w.x + texture(s, p.xz).rgb * w.y + texture(s, p.xy).rgb * w.z; }
void fragment() {
	vec3 w = pow(abs(normalize(wn)), vec3(6.0)); w /= w.x + w.y + w.z;
	vec3 mean = textureLod(grime, vec2(0.5), 10.0).rgb;
	float g = dot(tri(grime, wp / size, w), vec3(0.333)) / max(dot(mean, vec3(0.333)), 0.01);
	float g2 = dot(tri(grime, wp / (size * 3.7) + 0.31, w), vec3(0.333)) / max(dot(mean, vec3(0.333)), 0.01);
	float k = mix(1.0, g * mix(1.0, g2, 0.8), dirt);
	k *= mix(1.0 - foot, 1.0, smoothstep(0.0, 0.9, wp.y - base));
	ALBEDO = col * texture(own, UV).rgb * clamp(k, 0.15, 1.7);
	ROUGHNESS = clamp(rough + (1.0 - k) * 0.5, 0.15, 1.0); METALLIC = metal; SPECULAR = 0.4;
}"

static var _worn := {}
static var _riding := {}


static func worn(col: Color, size := 2.6, dirt := 0.9, rough := 0.62, metal := 0.2, foot := 0.5, base := 0.0) -> ShaderMaterial:
	var key := str([col, size, dirt, rough, metal, foot, base])
	if not _worn.has(key):
		_worn[key] = CineKit.shader_mat(WORN, {"col": Vector3(col.r, col.g, col.b), "size": size, "dirt": dirt, "rough": rough, "metal": metal,
			"foot": foot, "base": base, "grime": load(GRIME)})
	return _worn[key]


## The same paint for a thing that moves: its dirt goes along with it.
static func riding(mat: Material) -> Material:
	if not mat is ShaderMaterial or (mat as ShaderMaterial).shader != CineKit.shader(WORN) or mat.get_shader_parameter("rides") == true:
		return mat
	if not _riding.has(mat):
		_riding[mat] = mat.duplicate()
		_riding[mat].set_shader_parameter("rides", true)
	return _riding[mat]


## ... on all there is of it.
static func ride(n: Node3D) -> void:
	for m: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		if m.material_override != null:
			m.material_override = riding(m.material_override)


static func lit(col: Color, power := 1.0) -> StandardMaterial3D:
	return RoomDressing._emit(col, power)


# ================================================================ shapes

static func box(up: Node3D, size: Vector3, at: Vector3, mat: Material, rot := Vector3.ZERO) -> MeshInstance3D:
	var n := RoomDressing._box(up, size, at, mat)
	n.rotation_degrees = rot
	return n


static func glow_box(up: Node3D, size: Vector3, at: Vector3, col: Color, power := 1.6) -> MeshInstance3D:
	var n := box(up, size, at, lit(col, power))
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return n


static func rod(up: Node3D, a: Vector3, b: Vector3, r: float, mat: Material) -> MeshInstance3D:
	var c := CylinderMesh.new()
	c.top_radius = r
	c.bottom_radius = r
	c.height = a.distance_to(b)
	c.radial_segments = 14 if r > 0.008 else 6
	c.rings = 0
	var n := MeshInstance3D.new()
	n.mesh = c
	n.material_override = mat
	up.add_child(n)
	var y := (b - a).normalized()
	var x := y.cross(Vector3.RIGHT if absf(y.x) < 0.9 else Vector3.UP).normalized()
	n.transform = Transform3D(Basis(x, y, x.cross(y)), (a + b) / 2.0)
	return n


## A shape turned on a lathe. line: [[radius, height], ...]. Going up its
## outside, or in over its top, is what you see (VetFlatShapes.lathe goes the
## other way round). both: it has an inside too.
static func lathe(up: Node3D, line: Array, mat: Material, at := Vector3.ZERO, seg := 48, both := false, a0 := 0.0, a1 := 360.0) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	var mesh := ArrayMesh.new()
	for side in (2 if both else 1):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in line.size() - 1:
			st.set_smooth_group(i)
			for j in seg:
				var a := deg_to_rad(lerpf(a0, a1, float(j) / seg))
				var b := deg_to_rad(lerpf(a0, a1, float(j + 1) / seg))
				var p := Vector3(sin(a) * line[i][0], line[i][1], cos(a) * line[i][0])
				var q := Vector3(sin(b) * line[i][0], line[i][1], cos(b) * line[i][0])
				var r := Vector3(sin(a) * line[i + 1][0], line[i + 1][1], cos(a) * line[i + 1][0])
				var s := Vector3(sin(b) * line[i + 1][0], line[i + 1][1], cos(b) * line[i + 1][0])
				for v in ([p, r, q, q, r, s] if side == 0 else [p, q, r, q, s, r]):
					st.add_vertex(v)
		st.generate_normals()
		st.commit(mesh)
	n.mesh = mesh
	n.position = at
	n.material_override = mat
	up.add_child(n)
	return n


static func ball(up: Node3D, at: Vector3, r: float, mat: Material, segs := 20) -> MeshInstance3D:
	var m := SphereMesh.new()
	m.radius = r
	m.height = r * 2.0
	m.radial_segments = segs
	m.rings = segs / 2
	var n := MeshInstance3D.new()
	n.mesh = m
	n.material_override = mat
	n.position = at
	up.add_child(n)
	return n


## A cable through some points, hanging or lying.
static func cable(up: Node3D, pts: Array, r := 0.025, mat: Material = null, step := 0.16) -> void:
	if mat == null:
		mat = worn(Color("15181c"), 0.8, 0.5, 0.6, 0.1, 0.0)
	var c := Curve3D.new()
	for i in pts.size():
		var d: Vector3 = ((pts[mini(i + 1, pts.size() - 1)] as Vector3) - (pts[maxi(i - 1, 0)] as Vector3)) * 0.22
		c.add_point(pts[i], -d, d)
	var n := int(c.get_baked_length() / step) + 2
	var last := c.sample_baked(0)
	for i in range(1, n + 1):
		var q := c.sample_baked(c.get_baked_length() * i / n)
		if last.distance_to(q) > 0.001:
			rod(up, last, q, r, mat)
		last = q


static func picture(up: Node3D, tex: Texture2D, w: float, h: float, at: Vector3, yaw := 0.0, power := 1.0) -> MeshInstance3D:
	var q := QuadMesh.new()
	q.size = Vector2(w, h)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_texture = tex
	m.albedo_color = Color(power, power, power)
	var n := MeshInstance3D.new()
	n.mesh = q
	n.material_override = m
	n.position = at
	n.rotation_degrees.y = yaw
	up.add_child(n)
	return n


## Letters on a wall. px: metres a pixel at that font size.
static func words(up: Node3D, text: String, at: Vector3, yaw: float, px: float, col: Color, size := 64, power := 1.0) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.font = UITheme.font(600)
	l.font_size = size
	l.pixel_size = px
	l.modulate = Color(col.r * power, col.g * power, col.b * power, col.a)
	l.outline_size = 0
	l.shaded = false
	l.double_sided = false
	l.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	up.add_child(l)
	l.position = at
	l.rotation_degrees.y = yaw
	return l


## Clear glass, with a cold shine.
static func glass(alpha := 0.07, col := Color(0.75, 0.85, 1.0)) -> StandardMaterial3D:
	var g := StandardMaterial3D.new()
	g.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	g.albedo_color = Color(col.r, col.g, col.b, alpha)
	g.roughness = 0.08
	g.metallic_specular = 0.9
	return g


# ================================================================ light and air

const TURNED := "MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * length(MODEL_MATRIX[0]), INV_VIEW_MATRIX[1] * length(MODEL_MATRIX[1]), INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);"
const PUFF := "shader_type spatial; render_mode blend_mix, unshaded, depth_draw_never, cull_disabled, shadows_disabled; uniform sampler2D t : source_color; uniform vec4 c : source_color; uniform float turn; uniform sampler2D dt : hint_depth_texture, filter_nearest; void vertex() { " + TURNED + " } void fragment() { vec2 u = UV - 0.5; float s = sin(turn), k = cos(turn); u = mat2(vec2(k, s), vec2(-s, k)) * u + 0.5; float z = texture(dt, SCREEN_UV).r; vec4 v = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, z * 2.0 - 1.0, 1.0); float gap = VERTEX.z - v.z / v.w; float soft = smoothstep(0.0, 0.35, gap) * smoothstep(0.15, 0.6, -VERTEX.z); ALBEDO = c.rgb; ALPHA = texture(t, u).a * c.a * soft * smoothstep(0.5, 0.36, length(UV - 0.5)); }"
const STAR := "shader_type spatial; render_mode blend_add, unshaded, depth_draw_never, TEST cull_disabled, shadows_disabled, fog_disabled; uniform vec3 c; uniform float power = 1.0; void vertex() { " + TURNED + " } void fragment() { vec2 p = UV * 2.0 - 1.0; float r = length(p); float k = max(0.0, 1.0 - r); float s = max(0.0, 1.0 - abs(p.x) * 26.0 - abs(p.y) * 1.2) + max(0.0, 1.0 - abs(p.y) * 26.0 - abs(p.x) * 1.0); ALBEDO = c * power * (k * k * k * k * 1.6 + s * k * 0.7 + 0.05 * k / max(r, 0.03) * k); }"

static var _puff: Texture2D


static func puff_tex() -> Texture2D:
	if _puff == null:
		_puff = (BattleFx.paint("smoke_b", Color.WHITE, false) as StandardMaterial3D).albedo_texture
	return _puff


static func _quad(up: Node3D, at: Vector3, size: float) -> MeshInstance3D:
	var o := MeshInstance3D.new()
	o.mesh = CineKit.quad()
	o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	up.add_child(o)
	o.position = at
	o.scale = Vector3.ONE * size / maxf(CineKit.quad().size.x, 0.001)
	return o


## One soft ball of smoke or gas that always faces you. For a lot of them that
## drift, use Haze (gas in a lift, the fields) and not hundreds of these.
static func puff(up: Node3D, at: Vector3, size: float, col: Color, turn := 0.0) -> MeshInstance3D:
	var o := _quad(up, at, size)
	o.material_override = CineKit.shader_mat(PUFF, {"t": puff_tex(), "c": col, "turn": turn if turn != 0.0 else hash(at) % 628 / 100.0})
	return o


## A star of light on something too bright to look at. over: seen through what
## stands in front of it.
static func star(up: Node3D, at: Vector3, size: float, col: Color, over := true) -> MeshInstance3D:
	var o := _quad(up, at, size)
	o.material_override = CineKit.shader_mat(STAR.replace("TEST", "depth_test_disabled," if over else ""), {"c": Vector3(col.r, col.g, col.b)})
	return o


## A blaster bolt hanging in the air between two points: a white core in a
## coloured sheath. Move or free it yourself (VetShot does, for one that flies).
static func bolt(up: Node3D, a: Vector3, b: Vector3, col := Color("ff3a20"), r := 0.022) -> Node3D:
	var n := Node3D.new()
	up.add_child(n)
	rod(n, a, b, r * 0.5, lit(Color("fff0e8"), 5.0)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var o := rod(n, a, b, r, CineKit.shader_mat("shader_type spatial; render_mode blend_add, unshaded, depth_draw_never, shadows_disabled; uniform vec3 c; void fragment() { ALBEDO = c * pow(abs(dot(NORMAL, VIEW)), 1.5) * 2.2; }", {"c": Vector3(col.r, col.g, col.b)}))
	o.scale = Vector3(2.4, 1.02, 2.4)
	o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return n


## A burst of sparks that fly, fall and go out by themselves.
static func sparks(up: Node3D, at: Vector3, way: Vector3, n := 40, speed := 3.0, life := 0.6, col := Color("ffc98a")) -> GPUParticles3D:
	var p := spark_jet(up, at, way, n, speed, life, col)
	p.one_shot = true
	p.explosiveness = 0.92
	p.finished.connect(p.queue_free)
	p.restart()
	return p


## The same without end (the cutter under the lift), until emitting is off.
static func spark_jet(up: Node3D, at: Vector3, way: Vector3, n := 60, speed := 2.6, life := 0.6, col := Color("ffd9a0")) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = n
	p.lifetime = life
	p.local_coords = false
	p.visibility_aabb = AABB(Vector3.ONE * -6, Vector3.ONE * 12)
	var m := ParticleProcessMaterial.new()
	m.direction = way.normalized()
	m.spread = 38.0
	m.initial_velocity_min = speed * 0.35
	m.initial_velocity_max = speed * 1.25
	m.gravity = Vector3(0, -9.8, 0)
	m.scale_min = 0.5
	m.scale_max = 1.2
	m.particle_flag_align_y = true
	p.process_material = m
	var b := BoxMesh.new()
	b.size = Vector3(0.006, 0.075, 0.006)
	b.material = lit(col, 4.0)
	p.draw_pass_1 = b
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	up.add_child(p)
	p.position = at
	return p


# ================================================================ the crystal city

const CITY := "shader_type spatial; uniform vec3 deep = vec3(0.02, 0.09, 0.2); uniform vec3 bright = vec3(0.35, 0.75, 1.0); uniform float lit = 1.0; uniform vec3 warm = vec3(1.0, 0.72, 0.4); varying vec3 p; varying vec3 n; varying float id; float h(vec2 q) { return fract(sin(dot(q, vec2(12.9898, 78.233))) * 43758.5453); } void vertex() { p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; n = normalize(mat3(MODEL_MATRIX) * NORMAL); id = floor(UV2.x + 0.5); } void fragment() { vec3 a = normalize(cross(vec3(0.0, 1.0, 0.0), n) + 1e-4); float u = dot(p, a); vec2 g = vec2(u / 0.85, p.y / 1.55); vec2 c = floor(g); vec2 f = fract(g); vec2 w = fwidth(g) + 0.02; float win = smoothstep(0.18, 0.18 + w.x, f.x) * smoothstep(0.82, 0.82 - w.x, f.x) * smoothstep(0.30, 0.30 + w.y, f.y) * smoothstep(0.74, 0.74 - w.y, f.y); float r = h(c + floor(id) + floor(n.xz * 7.0 + 0.01)); float on = step(0.80, r); float face = 0.5 + 0.5 * dot(n, normalize(vec3(0.4, 0.5, 0.6))); float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0); float seam = smoothstep(0.96, 1.0, f.y) * 0.4; vec3 body = mix(deep, bright * 0.5, pow(face, 1.6) * 0.8 + 0.10 * sin(p.y * 0.07 + id)); body *= mix(1.5, 0.75, smoothstep(0.0, 45.0, p.y)); ALBEDO = body; ROUGHNESS = 0.16; METALLIC = 0.35; SPECULAR = 0.7; vec3 wc = mix(warm, bright, step(0.86, fract(r * 7.3))); float edge = smoothstep(0.0, 1.0, face); EMISSION = wc * win * on * lit * (0.6 + 1.3 * fract(r * 13.7)) + bright * (0.03 + 0.20 * edge * edge + 0.45 * fres) * (0.55 + 0.45 * lit) + body * seam; }"

static var _city := {}


static func city_mat(lit_k := 1.0) -> ShaderMaterial:
	if not _city.has(lit_k):
		_city[lit_k] = CineKit.shader_mat(CITY, {"lit": lit_k})
	return _city[lit_k]


## A tower grown out of blue crystal, its windows lit, with three small ones
## round its foot. r: its radius, h: its height, both in metres.
static func tower(up: Node3D, rng: RandomNumberGenerator, at: Vector3, r: float, h: float, sides := 6, lean := 0.0, lit_k := 1.0, brood := true) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	var id := Vector2(floorf(at.x * 1.7 + at.z), 0)
	var ring := []
	var a0 := rng.randf() * TAU
	var tip := rng.randf() * TAU
	for j in 3:
		var row := []
		var y: float = [-1.0, h - r * 2.1, h][j]
		var k: float = [1.0, 0.94, 0.30][j]
		for i in sides:
			var a: float = a0 + TAU * i / sides
			var out := r * k * (1.0 + (0.13 if i % 2 else -0.05))
			var tall := y
			if j == 1:
				tall -= cos(a - tip) * r * 0.9
			if j == 2:
				tall += cos(a - tip) * r * 0.22
			row.append(Vector3(sin(a) * out, tall, cos(a) * out))
		ring.append(row)
	for j in 2:
		for i in sides:
			var q := (i + 1) % sides
			for v in [ring[j][i], ring[j + 1][i], ring[j][q], ring[j][q], ring[j + 1][i], ring[j + 1][q]]:
				st.set_uv2(id)
				st.add_vertex(v)
	for i in range(1, sides - 1):
		for v in [ring[2][0], ring[2][i + 1], ring[2][i]]:
			st.set_uv2(id)
			st.add_vertex(v)
	st.generate_normals()
	var n := MeshInstance3D.new()
	n.mesh = st.commit()
	up.add_child(n)
	n.position = at
	n.rotation = Vector3(rng.randf_range(-lean, lean), 0, rng.randf_range(-lean, lean))
	n.material_override = city_mat(lit_k)
	if brood:
		for i in 3:
			var a := rng.randf() * TAU
			var m := tower(up, rng, at + Vector3(sin(a), 0, cos(a)) * r * 0.95, r * rng.randf_range(0.35, 0.6), h * rng.randf_range(0.25, 0.75), sides, 0.0, lit_k, false)
			m.rotation = Vector3(cos(a), 0, -sin(a)) * rng.randf_range(0.02, 0.13)
	return n


## rows: [[x, z, radius, height, lit (1)], ...]
static func towers(up: Node3D, rng: RandomNumberGenerator, foot_y: float, rows: Array) -> void:
	for e in rows:
		tower(up, rng, Vector3(e[0], foot_y, e[1]), e[2], e[3], 5 + rng.randi() % 3, 0.03, e[4] if e.size() > 4 else 1.0)


const NIGHT := "shader_type spatial; render_mode unshaded, fog_disabled, shadows_disabled; uniform vec3 low = vec3(0.20, 0.36, 0.60); uniform vec3 high = vec3(0.025, 0.05, 0.13); uniform vec3 band = vec3(0.42, 0.26, 0.20); varying vec3 d; float h(vec3 q) { return fract(sin(dot(q, vec3(12.9898, 78.233, 37.719))) * 43758.5453); } void vertex() { d = normalize(VERTEX); } void fragment() { float y = d.y; vec3 c = mix(low, high, smoothstep(-0.02, 0.42, y)); c += band * exp(-pow((y - 0.005) * 16.0, 2.0)); vec3 g = floor(normalize(d) * 320.0); float s = step(0.9982, h(g)) * smoothstep(0.08, 0.3, y); ALBEDO = c + vec3(0.7, 0.85, 1.0) * s * h(g + 3.0); }"

## The night over Chaleydonia, and dark ground to the edge of the world (at
## foot_y; mid_z: where the middle of it is). ground false: only the sky.
static func night(up: Node3D, env: Environment, foot_y := 0.0, col := Color("1a2b4c"), ground_too := true, mid_z := -900.0) -> MeshInstance3D:
	env.background_mode = Environment.BG_COLOR
	env.background_color = col
	var sky := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 1500
	sm.height = 3000
	sm.flip_faces = true
	sky.mesh = sm
	sky.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sky.material_override = CineKit.shader_mat(NIGHT)
	up.add_child(sky)
	if ground_too:
		var gm := StandardMaterial3D.new()
		gm.albedo_color = Color("16253c")
		gm.roughness = 0.5
		box(up, Vector3(3000, 1, 3000), Vector3(0, foot_y - 0.5, mid_z), gm).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return sky


## Ground with a scanned surface on it. bump: how far it rises and falls.
static func ground(up: Node3D, tex: String, tint: Color, size: float, scale: float, wet := 0.8, bump := 0.10) -> MeshInstance3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = load("res://assets/ground/%s_albedo.jpg" % tex)
	m.albedo_color = tint
	m.roughness = wet
	for e in ["normal", "nor"]:
		var f := "res://assets/ground/%s_%s.jpg" % [tex, e]
		if ResourceLoader.exists(f):
			m.normal_enabled = true
			m.normal_texture = load(f)
			m.normal_scale = 1.2
			break
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3.ONE / scale
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var k := 90 if bump > 0.0 else 8
	for z in k + 1:
		for x in k + 1:
			var p := Vector3((float(x) / k - 0.5) * size, 0, (float(z) / k - 0.5) * size)
			p.y = ground_y(p.x, p.z, bump)
			st.set_uv(Vector2(p.x, p.z))
			st.add_vertex(p)
	for z in k:
		for x in k:
			var a := z * (k + 1) + x
			for i in [a, a + 1, a + k + 1, a + 1, a + k + 2, a + k + 1]:
				st.add_index(i)
	st.generate_normals()
	st.generate_tangents()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = m
	up.add_child(mi)
	return mi


static var _bumps: FastNoiseLite

static func ground_y(x: float, z: float, bump := 0.10) -> float:
	if bump <= 0.0:
		return 0.0
	if _bumps == null:
		_bumps = FastNoiseLite.new()
		_bumps.seed = 4
		_bumps.frequency = 0.12
	return _bumps.get_noise_2d(x, z) * bump * clampf(Vector2(x, z).length() / 6.0, 0.1, 4.0)


# ================================================================ things people hold

## Hunker's handbook, open. left, right: what is on its two pages, or null.
static func book(up: Node3D, at: Vector3, yaw := 0.0, k := 1.0, left: Texture2D = null, right: Texture2D = null) -> Node3D:
	var n := Node3D.new()
	up.add_child(n)
	n.position = at
	n.rotation_degrees.y = yaw
	n.scale = Vector3.ONE * k
	var cover := worn(Color("5a2f22"), 0.4, 0.8, 0.8, 0.0, 0.0)
	var paper := StandardMaterial3D.new()
	paper.albedo_color = Color("e6dcc4")
	paper.roughness = 0.95
	for s in [-1.0, 1.0]:
		box(n, Vector3(0.155, 0.006, 0.215), Vector3(s * 0.078, 0.004, 0), cover, Vector3(0, 0, s * -3))
		box(n, Vector3(0.145, 0.014, 0.2), Vector3(s * 0.074, 0.014, 0), paper, Vector3(0, 0, s * -4))
		var tex: Texture2D = left if s < 0 else right
		if tex != null:
			var p := picture(n, tex, 0.145, 0.2, Vector3(s * 0.074, 0.0216, 0))
			p.basis = Basis(Vector3.BACK, deg_to_rad(s * -4)) * Basis(Vector3.RIGHT, -PI / 2)
			var pm := StandardMaterial3D.new()
			pm.albedo_texture = tex
			pm.roughness = 0.95
			pm.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
			p.material_override = pm
	return n


## The long case with the rifles in it ("DRILL BITS"). Its long side is z.
static func long_case(up: Node3D, at: Vector3, yaw := 0.0) -> Node3D:
	var n := Node3D.new()
	up.add_child(n)
	n.position = at
	n.rotation_degrees.y = yaw
	var skin := worn(Color("3b4148"), 0.5, 0.6, 0.5, 0.4, 0.0)
	var band := worn(Color("20242a"), 0.5, 0.6, 0.4, 0.5, 0.0)
	var brass := worn(Color("a07a36"), 0.5, 0.5, 0.3, 0.7, 0.0)
	box(n, Vector3(0.17, 0.27, 1.05), Vector3.ZERO, skin)
	box(n, Vector3(0.176, 0.012, 1.056), Vector3(0, 0.05, 0), band)
	for z in [-0.505, -0.30, 0.30, 0.505]:        # (the end ones stand a little proud of the case)
		box(n, Vector3(0.182, 0.282, 0.05), Vector3(0, 0, z), band)
	for z in [-0.18, 0.18]:
		box(n, Vector3(0.19, 0.05, 0.06), Vector3(0, 0.05, z), brass)
	box(n, Vector3(0.03, 0.02, 0.17), Vector3(0, 0.185, 0), band)
	for z in [-0.08, 0.08]:
		box(n, Vector3(0.03, 0.06, 0.02), Vector3(0, 0.16, z), band)
	words(n, "DRILL BITS", Vector3(0.088, -0.04, 0), 90, 0.0009, Color("b9ae92"), 48, 0.8)
	return n


# ================================================================ one mesh per material

## Everything under `root` that never moves, put together: one mesh for each
## material and shadow setting, and the pieces gone. A lobby of 700 boxes draws
## as a dozen. Left alone: skinned figures, labels, lights, particles, anything
## with see-through paint of its own, and every node (with all below it) that is
## in `keep` or in the group "loose".
static func weld(root: Node3D, keep: Array = []) -> int:
	var bags := {}
	var gone: Array = []
	_gather(root, Transform3D.IDENTITY, keep, bags, gone)
	for key in bags:
		var bag: Dictionary = bags[key]
		var mi := MeshInstance3D.new()
		mi.name = "Welded"
		mi.mesh = (bag.st as SurfaceTool).commit()
		mi.material_override = bag.mat
		mi.cast_shadow = bag.shadow
		mi.layers = bag.layers
		root.add_child(mi)
	for n: Node in gone:
		n.get_parent().remove_child(n)
		n.free()
	return bags.size()


static func _gather(n: Node, xf: Transform3D, keep: Array, bags: Dictionary, gone: Array) -> void:
	for c in n.get_children():
		if c in keep or c.is_in_group("loose") or not c is Node3D or c is Skeleton3D:
			continue
		if not (c as Node3D).visible or c.get_script() != null:
			continue
		var at: Transform3D = xf * (c as Node3D).transform
		_gather(c, at, keep, bags, gone)
		if not c is MeshInstance3D or (c as MeshInstance3D).mesh == null or (c as MeshInstance3D).skin != null:
			continue
		var mi := c as MeshInstance3D
		if mi.material_overlay != null or mi.get_child_count() > 0:
			continue
		var mats: Array = []
		for i in mi.mesh.get_surface_count():
			mats.append(mi.get_active_material(i))
		if mats.any(func(m): return m == null or m.next_pass != null or _see_through(m)):
			continue
		for i in mats.size():
			var key := "%d %d %d" % [mats[i].get_instance_id(), mi.cast_shadow, mi.layers]
			if not bags.has(key):
				var st := SurfaceTool.new()
				st.begin(Mesh.PRIMITIVE_TRIANGLES)
				bags[key] = {"st": st, "mat": mats[i], "shadow": mi.cast_shadow, "layers": mi.layers}
			# (one with no list of corners is dropped when it is joined to those
			# that have one: it gets a list first)
			if mi.mesh is ArrayMesh and (mi.mesh as ArrayMesh).surface_get_array_index_len(i) == 0:
				var own := SurfaceTool.new()
				own.create_from(mi.mesh, i)
				own.index()
				(bags[key].st as SurfaceTool).append_from(own.commit(), 0, at)
			else:
				(bags[key].st as SurfaceTool).append_from(mi.mesh, i, at)
		gone.append(mi)


static func _see_through(m: Material) -> bool:
	if m is BaseMaterial3D:
		return (m as BaseMaterial3D).transparency == BaseMaterial3D.TRANSPARENCY_ALPHA
	var code: String = (m as ShaderMaterial).shader.code if m is ShaderMaterial and (m as ShaderMaterial).shader != null else ""
	return code.contains("blend_") or code.contains("ALPHA =") or code.contains("INV_VIEW_MATRIX")
