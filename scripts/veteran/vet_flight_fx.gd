class_name VetFlightFx
extends Node3D
## What flies past her in VetFlight: dust as streaks of light, the lamps of the
## city sweeping through the cabin, the guns' lights and their tracers and the
## bursts, fire where an engine was, sparks in here when she is hit.
##
## `city` is the course (VetFlightCity), in place.outside(); so are tracers and
## bursts. Dust and lamps belong to the deck.

const STREAK := "shader_type spatial; render_mode blend_add, unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform float gone = 0.0; uniform float power = 0.0; uniform float long = 2.6; uniform vec2 slip = vec2(0.0); varying float k;
void vertex() { vec3 o = MODEL_MATRIX[3].xyz; float z = mod(o.z + gone, 170.0) - 150.0; vec3 at = vec3(o.xy - slip * z, z); vec3 to = normalize(CAMERA_POSITION_WORLD - at); vec3 way = normalize(vec3(-slip, 1.0)); vec3 side = normalize(cross(way, to)); k = smoothstep(-150.0, -90.0, z) * smoothstep(6.0, -14.0, z);
	float thin = 0.014 + 0.00055 * length(CAMERA_POSITION_WORLD - at); VERTEX = at + side * VERTEX.x * 2.0 * thin + way * VERTEX.y * long; POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(VERTEX, 1.0); }
void fragment() { float a = smoothstep(1.0, 0.0, abs(UV.x * 2.0 - 1.0)) * smoothstep(0.0, 0.35, UV.y) * smoothstep(1.0, 0.65, UV.y); ALBEDO = vec3(0.42, 0.66, 0.95) * a * k * power; }"
const GLARE := "shader_type spatial; render_mode blend_add, unshaded, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled; uniform vec3 c = vec3(1.0, 0.16, 0.06); uniform float k = 0.0;
void vertex() { float sz = max(length(MODEL_MATRIX[0].xyz), length(CAMERA_POSITION_WORLD - MODEL_MATRIX[3].xyz) * 0.03); MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * sz, INV_VIEW_MATRIX[1] * sz, INV_VIEW_MATRIX[2], MODEL_MATRIX[3]); }
void fragment() { vec2 p = UV * 2.0 - 1.0; float r = length(p); float e = max(0.0, 1.0 - r); float core = smoothstep(0.22 * k + 0.02, 0.0, r) * 2.4; float ray = max(0.0, 1.0 - abs(p.y) * 40.0 - abs(p.x)) * 0.9; ALBEDO = (c * (pow(e, 3.0) * 1.5 + ray) + mix(c, vec3(1.0), 0.75) * core) * k; }"
const FLAK := 9
const TRACERS := 14

var place: Node3D                       ## the cockpit (VetPlace)
var city: VetFlightCity
var _dust: ShaderMaterial
var _gone := 0.0
var _lamps: Array = []                  # the light that comes in from each side
var _glares: Array = []                 # [node, gun, seconds]
var _trace: Array = []
var _burst: Array = []
var _b_next := 0
var _t_next := 0
var _fire: OmniLight3D
var _fire_k := 0.0
var _red: Array = []
var _t := 0.0
var _debris: Array = []
var _earth: Array = []                  # clouds of it, thrown up as she ploughs
var _earth_in := 0.0
var beam := 1.0                         # how well the lamp under her nose still burns
var _nose: SpotLight3D


func _init() -> void:
	process_priority = 5


func set_up(in_place: Node3D, along: VetFlightCity) -> void:
	place = in_place
	city = along
	var out: Node3D = place.outside()
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	# ---- the lamp under her nose, for the ground
	_nose = SpotLight3D.new()
	_nose.position = Vector3(0.0, 3.0, -11.5)
	_nose.rotation_degrees = Vector3(-10.0, 0, 0)
	_nose.light_color = Color("dfeaff")
	_nose.light_cull_mask = VetFlightCity.LAYER
	_nose.spot_range = 170.0
	_nose.spot_angle = 34.0
	_nose.spot_angle_attenuation = 0.7
	_nose.spot_attenuation = 0.75
	_nose.light_energy = 0.0
	place.add_child(_nose)
	# ---- dust
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var q := QuadMesh.new()
	mm.mesh = q
	mm.instance_count = 260
	for i in mm.instance_count:
		var a := rng.randf() * TAU
		var r := rng.randf_range(3.6, 26.0)
		mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3(cos(a) * r, 4.8 + sin(a) * r * 0.8, rng.randf_range(0.0, 170.0))))
	var n := MultiMeshInstance3D.new()
	n.multimesh = mm
	_dust = CineKit.shader_mat(STREAK)
	n.material_override = _dust
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.custom_aabb = AABB(Vector3(-60, -60, -200), Vector3(120, 120, 260))
	place.add_child(n)
	# ---- the city's light, coming in from both sides; and a gun's
	for s in [-1.0, 1.0]:
		var row := []
		for c in [Color(1.0, 0.62, 0.28), Color(1.0, 0.14, 0.06)]:
			var o := OmniLight3D.new()
			o.light_color = c
			o.omni_range = 13.0
			o.omni_attenuation = 0.9
			o.light_energy = 0.0
			o.light_specular = 0.2
			o.light_cull_mask = ShuttleCockpit.CABIN
			o.position = Vector3(s * 6.0, 6.4, -9.0)
			place.add_child(o)
			row.append(o)
		_lamps.append(row[0])
		_red.append(row[1])
	_fire = OmniLight3D.new()
	_fire.light_color = Color(1.0, 0.45, 0.12)
	_fire.omni_range = 9.0
	_fire.light_energy = 0.0
	_fire.light_cull_mask = ShuttleCockpit.CABIN
	_fire.position = Vector3(-3.6, 5.0, -4.6)
	place.add_child(_fire)
	# ---- what the guns throw
	var mesh := CapsuleMesh.new()
	mesh.radius = 0.24
	mesh.height = 15.0
	mesh.radial_segments = 8
	mesh.rings = 1
	for i in TRACERS:
		var m := MeshInstance3D.new()
		m.mesh = mesh
		m.material_override = CineKit.shader_mat("shader_type spatial; render_mode blend_add, unshaded, depth_draw_never, shadows_disabled, fog_disabled; void fragment() { float f = abs(dot(NORMAL, VIEW)); ALBEDO = vec3(1.0, 0.22, 0.06) * f * 1.6 + vec3(1.0, 0.8, 0.6) * pow(f, 6.0) * 1.8; }")
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.visible = false
		out.add_child(m)
		_trace.append({"n": m, "v": Vector3.ZERO, "t": 0.0, "wait": 0.0})
	for i in FLAK:
		var flash := VetKit.star(out, Vector3.ZERO, 34.0, Color(1.0, 0.62, 0.30), false)
		var puff := VetKit.puff(out, Vector3.ZERO, 8.0, Color(0.10, 0.09, 0.10, 0.0), float(i) + 0.5)
		flash.visible = false
		puff.visible = false
		_burst.append({"flash": flash, "puff": puff, "t": 9.0, "size": 10.0})


## What only turns up on the way, for ShaderWarm.
func looks() -> Node3D:
	_break_some()
	var n := Node3D.new()
	# (the cabin's sparks, that thin out: VetCockpitKit.sparks)
	(VetKit.spark_jet(n, Vector3.ZERO, Vector3.UP).process_material as ParticleProcessMaterial).scale_curve = CurveTexture.new()
	var o := MeshInstance3D.new()
	o.mesh = CineKit.quad()
	o.material_override = CineKit.shader_mat(GLARE)
	o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(o)
	return n


## The light of a gun that is about to fire: it swells for `secs`.
func warn(gun: Dictionary, secs: float) -> void:
	var o := MeshInstance3D.new()
	o.mesh = CineKit.quad()
	o.material_override = CineKit.shader_mat(GLARE)
	o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	o.extra_cull_margin = 60.0
	place.outside().add_child(o)
	o.position = gun.at
	o.scale = Vector3.ONE * 15.0
	_glares.append({"n": o, "side": gun.side, "t": 0.0, "secs": secs})


## Five tracers in a row from a gun to a point (and on past it).
func shoot(gun: Dictionary, to: Vector3, speed := 420.0) -> void:
	for i in 5:
		var e: Dictionary = _trace[_t_next % TRACERS]
		_t_next += 1
		var jig := Vector3(sin(i * 2.4), cos(i * 1.7), 0.0) * 1.3
		var way := (to + jig - (gun.at as Vector3)).normalized()
		(e.n as Node3D).position = gun.at
		(e.n as Node3D).basis = Basis(Quaternion(Vector3.UP, way))
		e.v = way * speed
		e.t = 1.6
		e.wait = i * 0.07
	for g in _glares:
		g.secs = minf(g.secs, g.t)


## A burst of flak in the air.
func burst(at: Vector3, size := 9.0, loud := -4.0) -> void:
	var e: Dictionary = _burst[_b_next % FLAK]
	_b_next += 1
	e.t = 0.0
	e.size = size
	(e.flash as Node3D).position = at
	(e.puff as Node3D).position = at
	(e.flash as Node3D).visible = true
	(e.puff as Node3D).visible = true
	Sfx.play("flak_%d" % (1 + _b_next % 3), loud, 0.1)


func fire(k: float) -> void:
	_fire_k = k


## Sparks in the cabin. side -1 his, 1 yours.
func sparks(side: float, n := 46) -> void:
	var at := Vector3(side * 0.95 + (0.0 if side != 0.0 else 0.1), 5.02, -8.0)
	VetCockpitKit.sparks(place, at, Vector3(-side * 0.5, -0.6, 0.7), n * 3 / 2, 3.0, 0.8)
	Sfx.play("sparks", -7.0, 0.1)


## Every frame. s: where she is on the course; x: how far to the right of its
## middle; v metres a second; slip: how she moves over the ground, from her own nose.
func tick(dt: float, s: float, x: float, v: float, slip: Vector2, lit := 1.0) -> void:
	_t += dt
	_nose.light_energy = 130.0 * beam * smoothstep(VetFlightCity.PLAIN - 250.0, VetFlightCity.PLAIN + 60.0, s)
	_gone = fmod(_gone + v * dt, 170.0)
	_dust.set_shader_parameter("gone", _gone)
	_dust.set_shader_parameter("power", 1.1 * smoothstep(15.0, 70.0, v))
	_dust.set_shader_parameter("long", 0.6 + v * 0.034)
	_dust.set_shader_parameter("slip", slip)
	# the lamps along the way, one pair every 48 m
	var on := lit * (1.0 if s < VetFlightCity.GUNS or (s > VetFlightCity.ENGINE and s < VetFlightCity.PLAIN) else 0.0)
	var u := fposmod((s + 60.0) / 48.0, 1.0)
	for i in 2:
		var gap: float = city.wide(s) + VetFlightCity.WING - x * (i * 2.0 - 1.0)
		var o: OmniLight3D = _lamps[i]
		o.position.z = -7.5 + (u - 0.5) * 26.0
		o.light_energy = on * 3.4 * clampf(26.0 / maxf(gap, 8.0), 0.0, 2.2) * smoothstep(0.0, 0.3, u) * smoothstep(1.0, 0.7, u)
	# the guns' lights
	var red := [0.0, 0.0]
	for g in _glares.duplicate():
		g.t += dt
		var k: float = smoothstep(0.0, 1.0, g.t / maxf(g.secs, 0.01)) * (0.75 + 0.25 * sin(_t * 34.0))
		if g.t > g.secs:
			k = maxf(0.0, 1.6 - (g.t - g.secs) * 6.0)
		((g.n as MeshInstance3D).material_override as ShaderMaterial).set_shader_parameter("k", k)
		red[0 if float(g.side) < 0.0 else 1] = k
		if g.t > g.secs + 0.3:
			(g.n as Node).queue_free()
			_glares.erase(g)
	for i in 2:
		(_red[i] as OmniLight3D).light_energy = 2.6 * float(red[i])
	for e in _trace:
		if e.t <= 0.0:
			continue
		e.wait -= dt
		if e.wait > 0.0:
			continue
		e.t -= dt
		(e.n as Node3D).visible = e.t > 0.0
		(e.n as Node3D).position += (e.v as Vector3) * dt
	for e in _burst:
		if e.t > 3.0:
			continue
		e.t += dt
		var f: MeshInstance3D = e.flash
		f.visible = e.t < 0.22
		f.scale = Vector3.ONE * float(e.size) * (2.2 + 9.0 * e.t) / maxf(CineKit.quad().size.x, 0.001)
		(f.material_override as ShaderMaterial).set_shader_parameter("power", 2.4 * (1.0 - e.t / 0.22))
		var p: MeshInstance3D = e.puff
		p.scale = Vector3.ONE * float(e.size) * (0.5 + 1.1 * (1.0 - exp(-e.t * 3.0))) / maxf(CineKit.quad().size.x, 0.001)
		(p.material_override as ShaderMaterial).set_shader_parameter("c", Color(0.16, 0.13, 0.13).lerp(Color(0.05, 0.06, 0.09), minf(e.t, 1.0)) * Color(1, 1, 1, 0.85 * (1.0 - smoothstep(0.6, 3.0, e.t))))
		p.visible = e.t < 3.0
	_fire.light_energy = _fire_k * (2.2 + 0.9 * sin(_t * 17.0) + 0.7 * sin(_t * 29.0 + 1.0))
	for d in _debris:
		if d.t <= 0.0:
			continue
		d.t -= dt
		d.v += Vector3(0, -9.0, 0) * dt
		(d.n as Node3D).position += (d.v as Vector3) * dt
		(d.n as Node3D).rotate(d.a, float(d.w) * dt)
		var at: Vector3 = (d.n as Node3D).position
		if at.y < 0.8:
			d.t = 0.0
		(d.n as Node3D).visible = d.t > 0.0 and (at.z < -9.3 or absf(at.x) > 1.6)


## What it breaks, made once and used again.
func _break_some() -> void:
	if not _debris.is_empty():
		return
	# (two of three are crystal, the rest lumps of frozen ground)
	var dirt := VetKit.worn(Color("46597c"))
	for i in 44:
		var m := MeshInstance3D.new()
		var big := 0.6 + 1.5 * fposmod(i * 0.37, 1.0)
		if i % 3:
			m.mesh = VetProps.mesh_of("crystal_a" if i % 2 else "crystal_far")
			m.scale = Vector3(0.9, 1.0, 0.8) * big * (0.42 if i % 2 else 0.12)
		else:
			m.mesh = _clod(i)
			m.material_override = dirt
			m.scale = Vector3(0.30, 0.24 + 0.08 * sin(i * 2.7), 0.36) * big
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.visible = false
		m.layers = VetFlightCity.LAYER
		place.add_child(m)
		_debris.append({"n": m, "t": 0.0, "v": Vector3.ZERO, "a": Vector3(sin(i), cos(i * 1.3), sin(i * 2.1)).normalized(), "w": 9.0})


## A lump of frozen ground, about one across: a rough ball with its sides broken off flat.
static func _clod(k: int) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = 40 + k
	var ball := SphereMesh.new()
	ball.radial_segments = 11
	ball.rings = 6
	ball.radius = 0.5
	ball.height = 1.0
	var a := ball.get_mesh_arrays()
	var sides := []
	for i in 7:
		sides.append([Vector3(rng.randfn(), rng.randfn(), rng.randfn()).normalized(), rng.randf_range(0.24, 0.40)])
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	for i: int in a[Mesh.ARRAY_INDEX]:
		var p: Vector3 = a[Mesh.ARRAY_VERTEX][i]
		var g := (p * 100.0).round()
		p *= 0.86 + 0.26 * fposmod(sin(g.x * 0.127 + g.y * 0.311 + g.z * 0.747 + k) * 437.58, 1.0)
		for s in sides:
			p -= (s[0] as Vector3) * maxf(p.dot(s[0]) - float(s[1]), 0.0) * 0.9
		st.set_color(Color(0.9, 0.9, 0.9))
		st.set_uv(a[Mesh.ARRAY_TEX_UV][i])
		st.add_vertex(p)
	st.generate_normals()
	return st.commit()


## Broken crystal and earth thrown up over the glass. way: from which side it comes.
func splash(n: int, way: float, v: float) -> void:
	_break_some()
	var left := n
	for d in _debris:
		if left <= 0:
			return
		if d.t > 0.0:
			continue
		left -= 1
		(d.n as Node3D).position = Vector3(way * 2.4 + randf_range(-3.4, 3.4), randf_range(3.0, 4.1), randf_range(-17.0, -12.5))
		d.v = Vector3(randf_range(-3, 3) - way * 1.5, randf_range(3.0, 9.0), v * randf_range(0.35, 0.8))
		d.w = randf_range(-14.0, 14.0)
		d.t = 2.4


## The ground she ploughs up comes past the glass. k: how deep she's in it (0 to 1).
func earth(dt: float, k: float, v: float) -> void:
	if _earth.is_empty():
		for i in 22:
			var p := VetKit.puff(place, Vector3.ZERO, 1.0, Color(0, 0, 0, 0), 0.3 + i * 1.7)
			p.visible = false
			_earth.append({"n": p, "t": 9.0, "v": Vector3.ZERO, "big": 1.0})
	_earth_in -= dt * k
	for e in _earth:
		var n: MeshInstance3D = e.n
		if e.t > 1.5:
			if _earth_in > 0.0 or v < 3.0 or k <= 0.0:
				n.visible = false
				continue
			_earth_in = 0.055
			var side := -1.0 if randf() < 0.72 else 1.0
			e.t = 0.0
			e.big = randf_range(1.6, 3.4)
			e.v = Vector3(side * randf_range(0.2, 2.6), randf_range(2.0, 5.5), v * randf_range(0.30, 0.55))
			n.position = Vector3(side * randf_range(0.6, 3.6), randf_range(2.4, 3.2), randf_range(-19.0, -13.0))
			n.visible = true
		e.t += dt
		e.v += Vector3(0, -5.0, 0) * dt
		n.position += (e.v as Vector3) * dt
		n.scale = Vector3.ONE * float(e.big) * (0.5 + 1.3 * float(e.t)) / maxf(CineKit.quad().size.x, 0.001)
		# (what comes right up to the glass is through before you see it)
		var near := smoothstep(-9.6, -12.0, n.position.z)
		(n.material_override as ShaderMaterial).set_shader_parameter("c", Color(0.27, 0.31, 0.39, 0.7 * smoothstep(0.0, 0.12, e.t) * (1.0 - smoothstep(0.5, 1.5, e.t)) * near))
