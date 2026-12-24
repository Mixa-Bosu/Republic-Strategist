class_name LiveSet
extends LivePlace
## A place built from the game's own pieces (the hallway kit, the ship kit,
## plain worn metal): what the Bastion and the Mixoo-1 of the story's live
## scenes have in common. Lamps, fires, loose cables, smoke, a board on a wall.
##
## The renderer gives one mesh eight lamps at most. A module of the hallway kit
## is one mesh: two lamps of its own and what reaches in from next door.

const K := 0.62                 # the hallway kit's scale here ...
const M := 8.0 * K              # ... and one module of it, in metres
const GRIME := "res://assets/ground/dirty_concrete_albedo.jpg"

const WORN := "
shader_type spatial;
// Painted metal that has been aboard a warship for years. The dirt lies on it
// from three sides, so nothing needs an unwrapping of its own, and it gathers
// towards the deck.
uniform vec3 col = vec3(0.5);
uniform sampler2D own : source_color, filter_linear_mipmap_anisotropic, hint_default_white;
uniform sampler2D grime : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float size = 2.6;
uniform float dirt = 0.9;
uniform float rough = 0.62;
uniform float metal = 0.2;
uniform float foot = 0.5;
varying vec3 wp;
varying vec3 wn;
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize(mat3(MODEL_MATRIX) * NORMAL);
}
float tri(vec3 p, vec3 w) {
	return dot(texture(grime, p.zy).rgb * w.x + texture(grime, p.xz).rgb * w.y + texture(grime, p.xy).rgb * w.z, vec3(0.333));
}
void fragment() {
	vec3 w = pow(abs(normalize(wn)), vec3(6.0));
	w /= w.x + w.y + w.z;
	float mean = max(dot(textureLod(grime, vec2(0.5), 10.0).rgb, vec3(0.333)), 0.01);
	float g = tri(wp / size, w) / mean;
	float g2 = tri(wp / (size * 3.7) + 0.31, w) / mean;
	float k = mix(1.0, g * mix(1.0, g2, 0.8), dirt);
	k *= mix(1.0 - foot, 1.0, smoothstep(0.0, 0.9, wp.y));
	ALBEDO = col * texture(own, UV).rgb * clamp(k, 0.15, 1.7);
	ROUGHNESS = clamp(rough + (1.0 - k) * 0.5, 0.15, 1.0);
	METALLIC = metal;
	SPECULAR = 0.4;
}
"
## A lamp's glass: `glow` is its colour, `power` how hot. One material for a
## whole row of them, so the lot can die at once.
const PANE := "
shader_type spatial;
render_mode unshaded;
uniform vec3 glow = vec3(1.0);
uniform float power = 1.0;
void fragment() {
	ALBEDO = glow * power + vec3(0.02, 0.022, 0.026);
}
"

const SCREEN := "
shader_type spatial;
render_mode unshaded;
// A terminal's screen: rows of writing nobody can read, a line that crawls.
uniform vec3 col = vec3(0.35, 0.75, 1.0);
uniform float seed = 0.0;
float h(vec2 p) { return fract(sin(dot(p, vec2(12.99, 78.23)) + seed) * 43758.5); }
void fragment() {
	vec2 g = vec2(34.0, 15.0);
	vec2 c = floor(UV * g + vec2(0.0, floor(TIME * 1.6)));
	float row = h(vec2(1.0, c.y));
	float on = step(0.32, h(c)) * step(c.x / g.x, 0.25 + 0.7 * row) * step(0.18, row);
	vec2 f = fract(UV * g);
	on *= step(0.22, f.y) * step(f.y, 0.78) * step(0.1, f.x);
	float edge = smoothstep(0.0, 0.04, min(min(UV.x, 1.0 - UV.x), min(UV.y, 1.0 - UV.y) * 0.6));
	ALBEDO = col * (0.07 + 0.95 * on) * edge;
}
"

## Yellow and black, worn at the edges: stripes that run at 45 degrees over
## whatever wears it, so that a frame needs one strip and not twenty.
const HAZARD := "
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform sampler2D grime : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec4 col : source_color = vec4(0.72, 0.5, 0.1, 1.0);
uniform float wide = 0.11;
varying vec3 lp;
void vertex() { lp = VERTEX; }
void fragment() {
	float g = texture(grime, lp.xy * 1.7 + lp.zz * 0.4).r;
	float f = texture(grime, lp.yx * 6.0).g;
	float s = abs(fract((lp.x + lp.y) / wide) - 0.5) * 2.0;
	float w = fwidth(lp.x + lp.y) / wide * 2.0;
	float k = smoothstep(0.5 - w, 0.5 + w, s);
	vec3 c = mix(vec3(0.035, 0.036, 0.04), col.rgb, k);
	c = mix(c, vec3(0.2, 0.2, 0.21), smoothstep(0.62, 0.78, f) * 0.75);
	ALBEDO = c * mix(0.45, 1.05, g);
	ROUGHNESS = 0.72;
	METALLIC = 0.1;
	SPECULAR = 0.35;
}"

static var _worn := {}
static var _own := {}

var t := 0.0
var rng := RandomNumberGenerator.new()
var panes: Array[ShaderMaterial] = []     # the lamps' glass, in three groups that don't flicker as one
var lamps: Array = []                     # {light, cold, red, on}: see lamp_pair
var _fires: Array = []
var _sparks: Array = []


func _init() -> void:
	rng.seed = 7
	for i in 3:
		panes.append(CineKit.shader_mat(PANE, {"glow": Vector3(0.85, 0.93, 1.0), "power": 1.0}))
	env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("05070c")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("4a5c7c")
	env.ambient_light_energy = 1.0
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = 1.35
	env.glow_enabled = true
	env.glow_intensity = 0.8
	env.glow_bloom = 0.05


# ---------------------------------------------------------------- pieces

static func worn(col: Color, size := 2.6, dirt := 0.9, rough := 0.62, metal := 0.2, foot := 0.5) -> ShaderMaterial:
	var key := str([col, size, dirt, rough, metal, foot])
	if not _worn.has(key):
		_worn[key] = CineKit.shader_mat(WORN, {"col": Vector3(col.r, col.g, col.b), "size": size, "dirt": dirt, "rough": rough, "metal": metal,
			"foot": foot, "grime": load(GRIME)})
	return _worn[key]


## Warning stripes; `wide` = one yellow and one black together, in metres.
static func hazard(wide := 0.11, col := Color("b8841e")) -> ShaderMaterial:
	var key := "hazard%s%s" % [wide, col.to_html()]
	if not _own.has(key):
		_own[key] = CineKit.shader_mat(HAZARD, {"grime": load(GRIME), "wide": wide, "col": col})
	return _own[key]


## A piece of the hallway kit with its roof on, in worn paint. `holes`: boxes
## cut out of it, in the kit's own units.
func hall(called: String, at: Vector3, yaw := 0.0, tint := Color("aeb6c0"), group := 0, holes: Array = [], k := K) -> MeshInstance3D:
	ShipDeck._load_kit()
	var n := MeshInstance3D.new()
	n.name = called
	var mesh: Mesh = ShipDeck._meshes.get(called)
	if mesh == null:
		push_warning("No such piece: " + called)
		return n
	if not holes.is_empty():
		var key := called + str(holes)
		if not ShipDeck._meshes.has(key):
			ShipDeck._meshes[key] = ShipDeck._pierced(mesh, holes)
		mesh = ShipDeck._meshes[key]
	n.mesh = mesh
	for i in mesh.get_surface_count():
		var m := mesh.surface_get_material(i) as BaseMaterial3D
		if m == null or m.resource_name.contains("Glass"):
			n.set_surface_override_material(i, _glass())
		elif m.emission_enabled:
			n.set_surface_override_material(i, panes[group % panes.size()])
		else:
			n.set_surface_override_material(i, _kit_paint(m, tint))
	n.scale = Vector3.ONE * k
	n.position = at
	n.rotation_degrees.y = yaw
	add_child(n)
	return n


static func _kit_paint(m: BaseMaterial3D, tint: Color) -> ShaderMaterial:
	var key := str([m.albedo_texture.get_instance_id() if m.albedo_texture != null else 0, tint])
	if not _own.has(key):
		var c := worn(tint, 5.2, 0.34, 0.55, 0.22, 0.3).duplicate() as ShaderMaterial
		c.set_shader_parameter("own", m.albedo_texture)
		_own[key] = c
	return _own[key]


static func _glass() -> Material:
	if not _own.has("glass"):
		var m := StandardMaterial3D.new()
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.albedo_color = Color(0.5, 0.65, 0.8, 0.08)
		m.roughness = 0.1
		_own["glass"] = m
	return _own["glass"]


func box(size: Vector3, at: Vector3, mat: Material, up: Node3D = null, rot := Vector3.ZERO) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = ShipKit.box(size)
	n.material_override = mat
	n.position = at
	n.rotation_degrees = rot
	(up if up != null else self).add_child(n)
	return n


## A shape turned on a lathe: `line` is its outline, [radius, height] from the
## bottom up.
func lathe(line: Array, mat: Material, at := Vector3.ZERO, a0 := 0.0, a1 := 360.0, seg := 40, up: Node3D = null) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in line.size() - 1:
		for j in seg:
			var a := deg_to_rad(lerpf(a0, a1, float(j) / seg))
			var b := deg_to_rad(lerpf(a0, a1, float(j + 1) / seg))
			var p := Vector3(sin(a) * line[i][0], line[i][1], cos(a) * line[i][0])
			var q := Vector3(sin(b) * line[i][0], line[i][1], cos(b) * line[i][0])
			var r := Vector3(sin(a) * line[i + 1][0], line[i + 1][1], cos(a) * line[i + 1][0])
			var s := Vector3(sin(b) * line[i + 1][0], line[i + 1][1], cos(b) * line[i + 1][0])
			st.set_smooth_group(i)
			for v in [p, r, q, q, r, s]:
				st.add_vertex(v)
	st.generate_normals()
	var n := MeshInstance3D.new()
	n.mesh = st.commit()
	n.material_override = mat
	n.position = at
	(up if up != null else self).add_child(n)
	return n


func rod(a: Vector3, b: Vector3, r: float, mat: Material, up: Node3D = null) -> MeshInstance3D:
	var c := CylinderMesh.new()
	c.top_radius = r
	c.bottom_radius = r
	c.height = a.distance_to(b)
	c.radial_segments = 10
	c.rings = 1
	var n := MeshInstance3D.new()
	n.mesh = c
	n.material_override = mat
	(up if up != null else self).add_child(n)
	var y := (b - a).normalized()
	var x := y.cross(Vector3.RIGHT if absf(y.x) < 0.9 else Vector3.UP).normalized()
	n.transform = Transform3D(Basis(x, y, x.cross(y)), (a + b) / 2.0)
	return n


## A hanging or lying cable through some points, one mesh.
func cable(pts: Array, r := 0.022, mat: Material = null, up: Node3D = null) -> MeshInstance3D:
	var c := Curve3D.new()
	for i in pts.size():
		var d: Vector3 = ((pts[mini(i + 1, pts.size() - 1)] as Vector3) - (pts[maxi(i - 1, 0)] as Vector3)) * 0.22
		c.add_point(pts[i], -d, d)
	var n := maxi(4, int(c.get_baked_length() / 0.12))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings := []
	for i in n + 1:
		var at := c.sample_baked(c.get_baked_length() * i / n)
		var on := c.sample_baked(minf(c.get_baked_length(), c.get_baked_length() * i / n + 0.05)) - c.sample_baked(maxf(0.0, c.get_baked_length() * i / n - 0.05))
		var y := on.normalized()
		var x := y.cross(Vector3.RIGHT if absf(y.x) < 0.9 else Vector3.UP).normalized()
		var z := x.cross(y)
		var ring := []
		for k in 7:
			var a := TAU * k / 6.0
			ring.append([at + (x * cos(a) + z * sin(a)) * r, x * cos(a) + z * sin(a)])
		rings.append(ring)
	for i in n:
		for k in 6:
			for e in [rings[i][k], rings[i + 1][k], rings[i][k + 1], rings[i][k + 1], rings[i + 1][k], rings[i + 1][k + 1]]:
				st.set_normal(e[1])
				st.add_vertex(e[0])
	var m := MeshInstance3D.new()
	m.mesh = st.commit()
	m.material_override = mat if mat != null else worn(Color("15181c"), 0.8, 0.5, 0.6, 0.1, 0.0)
	(up if up != null else self).add_child(m)
	return m


## Lit letters on a wall.
func sign_(text: String, at: Vector3, yaw: float, col: Color, tall := 0.16, up: Node3D = null) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.double_sided = false
	l.font = UITheme.font(700)
	l.font_size = 96
	l.pixel_size = tall / 70.0
	l.outline_size = 0
	l.modulate = col
	l.position = at
	l.rotation_degrees.y = yaw
	(up if up != null else self).add_child(l)
	return l


# ---------------------------------------------------------------- light

## A lamp overhead: a spot that throws the men's shadows on the deck, and a
## soft one so the walls aren't black. `cold` and `red` are how strong it is
## on a normal day and in an alarm.
func lamp_pair(at: Vector3, cold: float, red: float, group := 0, red_col := Color("ff2614"), reach := 6.2, shadow := true) -> void:
	var s := ShipKit.spot(self, at, at + Vector3(0.0, -3.0, 0.001), Color("d4e2ff"), cold, 62.0, reach, shadow)
	s.distance_fade_begin = 34.0
	s.distance_fade_shadow = 17.0
	s.spot_attenuation = 0.6
	s.shadow_blur = 1.2
	var o := ShipKit.lamp(self, at + Vector3(0, -0.7, 0), Color("d4e2ff"), cold * 0.42, reach * 0.95, false)
	o.light_specular = 0.2
	lamps.append({"light": s, "cold": cold, "red": red, "col": red_col, "group": group})
	lamps.append({"light": o, "cold": cold * 0.42, "red": red * 0.6, "col": red_col, "group": group})


## Everything on: 0 dark, 1 a normal day, and red on top of that (0 to 1).
func light_up(day: float, red: float) -> void:
	for i in panes.size():
		var glow := Vector3(0.85, 0.93, 1.0).lerp(Vector3(1.0, 0.2, 0.13), clampf(red, 0.0, 1.0))
		panes[i].set_shader_parameter("glow", glow)
		panes[i].set_shader_parameter("power", maxf(day, red * 1.15) * _flick(i))
	for e in lamps:
		var l: Light3D = e.light
		var c := float(e.cold) * day * (1.0 - red)
		var r := float(e.red) * red
		l.light_color = Color("d4e2ff").lerp(e.col, r / maxf(c + r, 0.001))
		l.light_energy = (c + r) * _flick(int(e.group))
		l.visible = l.light_energy > 0.01


func _flick(_group: int) -> float:
	return 1.0


# ---------------------------------------------------------------- fire, smoke, sparks

## Smoke that hangs or drifts: a few soft clouds.
func smoke(at: Vector3, size: float, col: Color, n := 8, drift := Vector3(0, 0.12, 0), spread := Vector3(0.6, 0.3, 0.6), life := 7.0) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	var q := QuadMesh.new()
	q.size = Vector2.ONE * size
	p.mesh = q
	var mat := BattleFx.paint(["smoke_a", "smoke_b", "smoke_c"][rng.randi() % 3], Color(1, 1, 1, 1), false)
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.vertex_color_use_as_albedo = true
	mat.proximity_fade_enabled = true
	mat.proximity_fade_distance = 0.6
	mat.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
	mat.distance_fade_min_distance = 0.4
	mat.distance_fade_max_distance = 1.8
	p.material_override = mat
	p.amount = n
	p.lifetime = life
	p.preprocess = life
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = spread
	p.direction = drift.normalized() if drift.length() > 0.001 else Vector3.UP
	p.spread = 25.0
	p.gravity = Vector3.ZERO
	p.initial_velocity_min = drift.length() * 0.6
	p.initial_velocity_max = drift.length() * 1.4
	p.angle_max = 360.0
	p.angular_velocity_min = -8.0
	p.angular_velocity_max = 8.0
	var grow := Curve.new()
	grow.max_value = 2.0
	grow.add_point(Vector2(0, 0.6))
	grow.add_point(Vector2(1, 1.5))
	p.scale_amount_curve = grow
	var fade := Gradient.new()
	fade.set_color(0, Color(col, 0.0))
	fade.set_color(1, Color(col, 0.0))
	fade.add_point(0.3, col)
	fade.add_point(0.7, col)
	p.color_ramp = fade
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.position = at
	add_child(p)
	return p


## A fire on the deck or in a wall, and the light it gives.
func fire(at: Vector3, size: float, reach := 5.0, power := 3.0) -> Dictionary:
	var hold := Node3D.new()
	hold.position = at
	add_child(hold)
	var p := CPUParticles3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.55, 0.8) * size
	p.mesh = q
	var mat := BattleFx.paint("fire", Color(1.0, 0.62, 0.28), true)
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.vertex_color_use_as_albedo = true
	p.material_override = mat
	p.amount = 14
	p.lifetime = 0.8
	p.preprocess = 1.0
	p.lifetime_randomness = 0.4
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(0.42, 0.05, 0.3) * size
	p.direction = Vector3.UP
	p.spread = 12.0
	p.gravity = Vector3(0, 1.2, 0)
	p.initial_velocity_min = 0.7 * size
	p.initial_velocity_max = 1.5 * size
	p.angle_min = -18.0
	p.angle_max = 18.0
	var grow := Curve.new()
	grow.add_point(Vector2(0, 0.55))
	grow.add_point(Vector2(0.3, 1.0))
	grow.add_point(Vector2(1, 0.25))
	p.scale_amount_curve = grow
	var fade := Gradient.new()
	fade.set_color(0, Color(1.0, 0.8, 0.5, 0.0))
	fade.set_color(1, Color(0.7, 0.12, 0.03, 0.0))
	fade.add_point(0.15, Color(1.0, 0.75, 0.42, 0.9))
	fade.add_point(0.6, Color(1.0, 0.42, 0.14, 0.7))
	p.color_ramp = fade
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	hold.add_child(p)
	var l := ShipKit.lamp(hold, Vector3(0, 0.7 * size, 0), Color("ff8a3c"), power, reach, false)
	var f := {"at": hold, "light": l, "power": power, "phase": rng.randf() * 9.0, "on": 1.0}
	_fires.append(f)
	return f


## A torn cable that spits now and then.
func sparks(at: Vector3, way: Vector3, every := 3.0) -> void:
	var p := CPUParticles3D.new()
	var mesh := QuadMesh.new()
	mesh.size = Vector2(0.012, 0.11)
	p.mesh = mesh
	var mat := BattleFx.paint("dot", Color(1.0, 0.86, 0.6), true, false)
	mat.vertex_color_use_as_albedo = true
	p.material_override = mat
	p.particle_flag_align_y = true
	p.one_shot = true
	p.emitting = false
	p.explosiveness = 0.75
	p.amount = 34
	p.lifetime = 0.9
	p.lifetime_randomness = 0.5
	p.direction = way
	p.spread = 38.0
	p.gravity = Vector3(0, -7.5, 0)
	p.initial_velocity_min = 0.8
	p.initial_velocity_max = 3.6
	var fade := Gradient.new()
	fade.set_color(0, Color(1.6, 1.4, 1.1))
	fade.set_color(1, Color(1, 0.35, 0.1, 0.0))
	p.color_ramp = fade
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.position = at
	add_child(p)
	var l := ShipKit.lamp(self, at, Color("ffd9a0"), 0.0, 3.4, false)
	l.visible = false
	_sparks.append({"p": p, "light": l, "next": rng.randf() * every, "every": every, "hot": 0.0})


## Its own life: call it from tick.
func burn(delta: float) -> void:
	for f in _fires:
		var x := t * 7.0 + float(f.phase)
		(f.light as Light3D).light_energy = float(f.power) * float(f.on) * (0.82 + 0.1 * sin(x) + 0.08 * sin(x * 2.3 + 1.0))
	for s in _sparks:
		s.next = float(s.next) - delta
		if float(s.next) <= 0.0:
			s.next = float(s.every) * rng.randf_range(0.6, 1.5)
			s.hot = 1.0
			(s.p as CPUParticles3D).restart()
			Sfx.play_at("sparks", s.p, -4.0, 0.14)
		s.hot = move_toward(float(s.hot), 0.0, delta / 0.45)
		var l: OmniLight3D = s.light
		l.visible = float(s.hot) > 0.0
		l.light_energy = 2.4 * float(s.hot) * float(s.hot)


func tick(delta: float) -> void:
	t += delta
	burn(delta)
