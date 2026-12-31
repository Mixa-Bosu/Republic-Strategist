class_name VetFieldsGunship
extends Node3D
## The gunship of the 83rd, down on the crystal plain. She comes in from the
## city with her lamp on whoever stands out there, turns broadside as she
## slows, blows the dust and the gas away from under her, and sits down; later
## she takes her men up again and goes back the way she came.
##
##   var g := VetFieldsGunship.new(); place.add_child(g); g.set_up(where, floor_at)
##   g.come()          then every frame g.tick(delta, whom)     whom: what her lamp looks at
##   g.age, g.landed, g.left                                    where she is in it
##   g.go()            up and away, once everybody is aboard
##   g.bay(p)          a spot in her bay (x to starboard, y over its floor, z aft), in the place
##   g.wind(p)         what she blows with there: Vector3, metres a second
##
## Her nose is at -z, her open doors at +x and -x.

const FLOOR := CineLaat.FLOOR
const STANDS := 1.735                    ## from the ground to her middle, when she's down
const DOWN := 15.2                       ## seconds from the first of her to her belly on the ground
const LAMP := Vector3(0.0, -1.35, -5.75) ## under her chin

## On her way in: when, where (from her place on the ground: x, height, z), and
## which way her nose is (degrees; 180 is towards you).
const IN := [
	[0.0, Vector3(-28, 43, -155), 192.0],
	[4.2, Vector3(-19, 25, -98), 192.0],
	[7.6, Vector3(-9.5, 13.0, -45), 194.0],
	[10.2, Vector3(-3.0, 6.6, -14.5), 206.0],
	[12.2, Vector3(-0.4, 3.3, -2.4), 250.0],
	[13.7, Vector3(0.0, 1.15, 0.0), 269.0],
	[DOWN, Vector3(0, 0, 0), 270.0],
]
## And out again, over the roofs of the city.
const OUT := [
	[0.0, Vector3(0, 0, 0), 270.0],
	[1.5, Vector3(0, 0.9, 0), 270.0],
	[3.4, Vector3(-0.6, 4.6, -1.5), 283.0],
	[5.6, Vector3(-5.0, 12.0, -12.0), 322.0],
	[8.4, Vector3(-16.0, 24.0, -48.0), 350.0],
	[12.5, Vector3(-34.0, 49.0, -150.0), 354.0],
	[16.0, Vector3(-46.0, 92.0, -290.0), 354.0],
]

const DUST := "shader_type spatial;
render_mode blend_mix, unshaded, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// What she blows up: rings of dust that run out over the ground from under
// her, rise as they slow down, and are gone.
uniform sampler2D t : source_color, filter_linear_mipmap;
uniform sampler2D dt : hint_depth_texture, filter_nearest;
uniform vec3 col = vec3(0.4);
uniform vec3 lit = vec3(0.0);
uniform float blast = 0.0;
uniform float clock = 0.0;
varying flat vec4 paint;
varying flat vec2 spin;
float h(float n) { return fract(sin(n * 91.17) * 43758.5453); }
void vertex() {
	vec3 u = INSTANCE_CUSTOM.xyz;
	float s = INSTANCE_CUSTOM.w;
	float life = mix(1.7, 3.0, h(s + 1.0));
	float a = fract(clock / life + u.x);
	float way = u.y * TAU + 0.3 * sin(clock * 0.7 + s * 20.0);
	float r = mix(1.8, mix(10.0, 19.0, h(s + 2.0)), 1.0 - pow(1.0 - a, 1.9));
	vec3 q = vec3(cos(way) * r * 1.2, 0.18 + mix(0.5, 2.6, h(s + 3.0)) * a * a, sin(way) * r);
	float big = mix(0.9, 4.6, a) * mix(0.7, 1.3, h(s + 4.0));
	float k = smoothstep(0.0, 0.10, a) * pow(1.0 - a, 1.3) * blast;
	vec4 v = VIEW_MATRIX * (MODEL_MATRIX * vec4(q, 1.0));
	k *= smoothstep(0.7, 3.2, -v.z);
	if (k < 0.004) { big = 0.0; }
	paint = vec4(col + lit * pow(1.0 - a, 2.0), k * 0.92);
	float w = h(s + 6.0) * TAU + a * mix(-1.5, 1.5, h(s + 7.0));
	spin = vec2(sin(w), cos(w));
	v.xy += VERTEX.xy * big;
	VERTEX = v.xyz;
	NORMAL = vec3(0.0, 0.0, 1.0);
	POSITION = PROJECTION_MATRIX * v;
	MODELVIEW_MATRIX = mat4(1.0);
}
void fragment() {
	vec2 u = UV - 0.5;
	u = mat2(vec2(spin.y, spin.x), vec2(-spin.x, spin.y)) * u + 0.5;
	float z = texture(dt, SCREEN_UV).r;
	vec4 v = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, z * 2.0 - 1.0, 1.0);
	ALBEDO = paint.rgb;
	ALPHA = texture(t, u).a * paint.a * smoothstep(0.0, 0.7, VERTEX.z - v.z / v.w) * smoothstep(0.5, 0.36, length(UV - 0.5));
}"

const BEAM := "shader_type spatial;
render_mode blend_add, unshaded, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// Her lamp in the haze: a cone of light, soft at its rim, thinner the further it goes.
uniform vec3 c = vec3(1.0);
uniform float power = 1.0;
varying float along;
void vertex() { along = UV.y; }
void fragment() {
	float rim = pow(abs(dot(normalize(NORMAL), normalize(VIEW))), 2.2);
	ALBEDO = c * power * rim * pow(1.0 - along, 2.4);
}"

const SHEETS := ["res://assets/models/laat_miasma_hull.jpg", "res://assets/models/laat_miasma_parts.jpg"]

var ship: Node3D
var age := -1.0                          ## seconds since she was called
var landed := false
var left := false
var blast := 0.0                         ## how hard she blows on the ground, 0 to 1
var power := 0.0                         ## her engines, 0 to 1
var lamp_on := 1.0
var _out := -1.0
var _home := Vector3.ZERO
var _ground := Callable()
var _was := Vector3.ZERO
var _v := Vector3.ZERO
var _tilt := Vector2.ZERO                # nose up, over to the right (degrees)
var _tilt_v := Vector2.ZERO
var _sinks := 0.0                        # on her legs: how far she goes down as she takes her own weight
var _sinks_v := 0.0
var _dust: MultiMeshInstance3D
var _dust_mat: ShaderMaterial
var _clock := 0.0
var _head: Node3D
var _spot: SpotLight3D
var _beam: MeshInstance3D
var _beam_mat: ShaderMaterial
var _star: MeshInstance3D
var _bay_lamp: SpotLight3D
var _go := 0.0                           # her bay lamp: red, green
var _hum: AudioStreamPlayer3D
var _roar: AudioStreamPlayer3D
var _touched := false


## where: her place on the ground. floor_at(Vector2) -> how high it is there.
func set_up(where: Vector3, floor_at: Callable) -> void:
	name = "Gunship83"
	_ground = floor_at
	_home = Vector3(where.x, float(floor_at.call(Vector2(where.x, where.z))) + STANDS, where.z)
	ship = CineLaat.gunship([], false)
	for f in SHEETS:
		if ResourceLoader.load_threaded_get_status(f) != ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
			ResourceLoader.load_threaded_get(f)
	LaatSkins.miasma(ship)
	_leaf = VetGunshipLeaf.make()
	ship.add_child(_leaf)
	add_child(ship)
	for l in ship.find_children("*", "OmniLight3D", true, false):
		(l as OmniLight3D).light_energy = 0.9
	_lamps()
	_blown()
	visible = false


func _lamps() -> void:
	_head = Node3D.new()
	ship.add_child(_head)
	_head.position = LAMP
	_spot = SpotLight3D.new()
	_spot.light_color = Color("dfeaff")
	_spot.light_energy = 0.0
	_spot.spot_range = 95.0
	_spot.spot_angle = 9.0
	_spot.spot_attenuation = 0.55
	_spot.spot_angle_attenuation = 1.4
	_spot.light_specular = 1.6
	_spot.shadow_enabled = false
	_head.add_child(_spot)
	_beam = MeshInstance3D.new()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 28
	for i in n + 1:
		var a := TAU * i / n
		for e in [[0.0, 0.16], [1.0, 1.0]]:
			st.set_uv(Vector2(float(i) / n, e[0]))
			st.set_normal(Vector3(cos(a), sin(a), 0.0))
			st.add_vertex(Vector3(cos(a) * float(e[1]), sin(a) * float(e[1]), -float(e[0])))
	for i in n:
		for v in [0, 1, 2, 2, 1, 3]:
			st.add_index(i * 2 + v)
	_beam.mesh = st.commit()
	_beam_mat = CineKit.shader_mat(BEAM, {"c": Vector3(0.62, 0.72, 0.86)}) as ShaderMaterial
	_beam.material_override = _beam_mat
	_beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_beam.extra_cull_margin = 40.0
	_head.add_child(_beam)
	_star = VetKit.star(ship, LAMP + Vector3(0, 0, -0.15), 3.0, Color(0.85, 0.93, 1.0), false)
	# White light out of her bay onto whoever gets out of it.
	ShipKit.lamp(ship, Vector3(0.0, 0.75, 2.3), Color("dfe8e4"), 0.85, 4.2, false)
	_bay_lamp = ShipKit.spot(ship, Vector3(0.1, 0.95, 1.1), Vector3(4.0, -2.2, 1.1), Color("e9eef0"), 0.0, 62, 11, false)


func _blown() -> void:
	_dust = MultiMeshInstance3D.new()
	var quad := QuadMesh.new()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = quad
	mm.instance_count = 240
	var rng := RandomNumberGenerator.new()
	rng.seed = 83
	for i in 240:
		mm.set_instance_transform(i, Transform3D.IDENTITY)
		mm.set_instance_custom_data(i, Color(rng.randf(), rng.randf(), rng.randf(), rng.randf()))
	_dust.multimesh = mm
	_dust_mat = CineKit.shader_mat(DUST, {"t": VetKit.puff_tex(), "col": Vector3(0.40, 0.43, 0.42), "lit": Vector3(0.20, 0.21, 0.20)}) as ShaderMaterial
	_dust.material_override = _dust_mat
	_dust.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_dust.custom_aabb = AABB(Vector3(-24, -2, -22), Vector3(48, 9, 44))
	_dust.position = _home - Vector3(0, STANDS, 0)
	_dust.add_to_group("loose")
	_dust.visible = false
	add_child(_dust)


func come() -> void:
	if age >= 0.0:
		return
	age = 0.0
	visible = true
	_was = _where(IN, 0.0)[0]
	_put(0.0)
	_hum = Sfx.loop_at("gunship_ride", ship, -30.0, 26.0, 420.0)
	_roar = Sfx.loop_at("engine_deep", ship, -34.0, 20.0, 300.0)


func go() -> void:
	if _out < 0.0:
		_out = 0.0
		landed = false
		Sfx.play_at("laat_start", ship, 2.0)


## She's down at once (a scene that begins later, or a test).
func at_once() -> void:
	come()
	age = DOWN
	landed = true
	power = 0.35
	_put(0.0)


## Her paint is a big sheet: it's read while the scene before this one runs.
static func ahead() -> void:
	for f in SHEETS:
		ResourceLoader.load_threaded_request(f)


static func _where(keys: Array, t: float) -> Array:
	var i := 0
	while i < keys.size() - 2 and t > float(keys[i + 1][0]):
		i += 1
	var a: Array = keys[i]
	var b: Array = keys[i + 1]
	var before: Array = keys[maxi(i - 1, 0)]
	var after: Array = keys[mini(i + 2, keys.size() - 1)]
	var h := float(b[0]) - float(a[0])
	var u := clampf((t - float(a[0])) / h, 0.0, 1.0)
	var go_a: Vector3 = ((b[1] as Vector3) - (before[1] as Vector3)) / (float(b[0]) - float(before[0])) * h
	var go_b: Vector3 = ((after[1] as Vector3) - (a[1] as Vector3)) / (float(after[0]) - float(a[0])) * h
	var y_a := (float(b[2]) - float(before[2])) / (float(b[0]) - float(before[0])) * h
	var y_b := (float(after[2]) - float(a[2])) / (float(after[0]) - float(a[0])) * h
	if i == 0:
		go_a = Vector3.ZERO if (a[1] as Vector3) == Vector3.ZERO else ((b[1] as Vector3) - (a[1] as Vector3))
		y_a = 0.0
	if i == keys.size() - 2:
		go_b = Vector3.ZERO if (b[1] as Vector3) == Vector3.ZERO else ((b[1] as Vector3) - (a[1] as Vector3))
		y_b = 0.0
	var uu := u * u
	var uuu := uu * u
	var h0 := 2.0 * uuu - 3.0 * uu + 1.0
	var h1 := uuu - 2.0 * uu + u
	var h2 := -2.0 * uuu + 3.0 * uu
	var h3 := uuu - uu
	return [(a[1] as Vector3) * h0 + go_a * h1 + (b[1] as Vector3) * h2 + go_b * h3, float(a[2]) * h0 + y_a * h1 + float(b[2]) * h2 + y_b * h3]


const LEAF_SECS := 1.7
var _leaf: VetGunshipLeaf
var _leaf_k := 0.0                       # her side door: 0 shut .. 1 all the way back
var _leaf_to := 0.0

## Open her door, or shut it. It takes LEAF_SECS.
func door(open: bool) -> void:
	var to := 1.0 if open else 0.0
	if is_equal_approx(to, _leaf_to):
		return
	_leaf_to = to
	Sfx.play_at("ramp_move", _leaf, -3.0, 0.0, 1.25)


func door_is_open() -> bool:
	return _leaf_k >= 1.0


func _slide(k: float) -> void:
	_leaf_k = k
	_leaf.slide(smoothstep(0.0, 1.0, k))


func _put(delta: float) -> void:
	var now := _where(OUT, _out) if _out >= 0.0 else _where(IN, age)
	var p: Vector3 = now[0]
	var yaw := deg_to_rad(float(now[1]))
	var high := p.y
	# She never hangs quite still in the air.
	var air := smoothstep(0.1, 2.5, high)
	p += Vector3(sin(_clock * 0.9), sin(_clock * 1.31 + 1.0) * 0.6, cos(_clock * 0.73)) * 0.16 * air
	if delta > 0.0:
		var v := (p - _was) / delta
		var push := (v - _v) / delta
		_v = _v.lerp(v, 1.0 - exp(-7.0 * delta))
		var b := Basis(Vector3.UP, yaw)
		var fwd := -b.z
		# (she slows by lifting her nose, and leans the way she's going)
		var want := Vector2(clampf(-push.dot(fwd) * 2.4, -7.0, 15.0), clampf(push.dot(b.x) * 1.9, -13.0, 13.0)) * air
		want += Vector2(sin(_clock * 1.1 + 2.0), sin(_clock * 0.83)) * 0.9 * air
		var dt := minf(delta, 0.034)
		_tilt_v += ((want - _tilt) * 7.0 - _tilt_v * 5.0) * dt
		_tilt += _tilt_v * dt
		var weighs := -0.045 if landed else 0.0
		_sinks_v += ((weighs - _sinks) * 60.0 - _sinks_v * 7.0) * dt
		_sinks += _sinks_v * dt
	_was = p
	ship.transform = Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, deg_to_rad(_tilt.x)) * Basis(Vector3.BACK, deg_to_rad(-_tilt.y)), _home + p + Vector3(0, _sinks, 0))


func tick(delta: float, whom: Vector3) -> void:
	if age < 0.0 or left:
		return
	_clock += delta
	age += delta
	if _out >= 0.0:
		_out += delta
		if _out >= float(OUT[-1][0]):
			left = true
			visible = false
			for p in [_hum, _roar]:
				if p != null:
					Sfx.fade_out(p, 0.5)
			return
	if age >= 11.7 and age - delta < 11.7:
		door(true)
	if not is_equal_approx(_leaf_k, _leaf_to):
		_slide(move_toward(_leaf_k, _leaf_to, delta / LEAF_SECS))
		if is_equal_approx(_leaf_k, _leaf_to):
			Sfx.play_at("hit_metal_4", ship, -12.0)
	if not landed and _out < 0.0 and age >= DOWN:
		landed = true
		_sinks_v = -0.32
		Sfx.play_at("shuttle_land", ship, -3.0)
	_put(delta)
	var high := ship.position.y - _home.y
	# Full power while she hangs over the ground, hardly any once she's down.
	var want := 0.24 if landed else 1.0
	power = move_toward(power, want, delta * (0.32 if want < power else 0.9))
	var near := (1.0 - smoothstep(4.0, 17.0, high)) * (1.0 - smoothstep(8.0, 40.0, Vector2(ship.position.x - _home.x, ship.position.z - _home.z).length()))
	blast = lerpf(blast, near * smoothstep(0.24, 1.0, power), 1.0 - exp(-2.2 * delta))
	_dust.visible = blast > 0.01
	_dust_mat.set_shader_parameter("blast", blast)
	_dust_mat.set_shader_parameter("clock", _clock)
	_shine(delta, whom, high)
	var far := (ship.global_position - whom).length()
	if _hum != null:
		_hum.volume_db = lerpf(-12.0, 1.0, power) - 5.0 * smoothstep(60.0, 190.0, far)
		_hum.pitch_scale = lerpf(0.72, 1.0, power)
	if _roar != null:
		_roar.volume_db = lerpf(-20.0, -4.0, power * (1.0 - smoothstep(20.0, 120.0, far)))
	_go = move_toward(_go, 1.0 if landed or age > DOWN - 1.6 and _out < 0.0 else 0.0, delta * 3.0)
	CineLaat.set_lamp(ship, _go)
	_bay_lamp.light_energy = 5.0 * smoothstep(9.0, 2.0, high)


## Her lamp: over the ground at first, then on whom it was looking for.
func _shine(delta: float, whom: Vector3, high: float) -> void:
	var found := smoothstep(3.6, 6.4, age) if _out < 0.0 else 0.0
	var seeks := whom + Vector3(sin(_clock * 1.15) * 15.0, 0.0, cos(_clock * 0.83) * 9.0 - 9.0) * (1.0 - found)
	seeks += Vector3(sin(_clock * 2.1), 0.4 * sin(_clock * 1.7), 0) * 0.35
	var on := 1.0
	if _out >= 0.0:
		on = smoothstep(9.0, 5.0, _out)
		seeks = _home + Vector3(6.0 + _out * 1.2, -STANDS, 9.0 - _out)
	elif landed:
		# (down: it lies on the ground before her, and is put out)
		on = lamp_on * smoothstep(DOWN + 4.5, DOWN + 0.6, age)
	else:
		# She turns: it lets go of you before her own side is in its way.
		var side := smoothstep(11.6, 13.4, age)
		seeks = seeks.lerp(_home + Vector3(13.0, -STANDS, 5.0), side)
	var at := _head.global_position
	var way := (global_transform * seeks) - at if not is_equal_approx(at.distance_to(global_transform * seeks), 0.0) else Vector3.FORWARD
	_head.global_basis = Basis.looking_at(way.normalized(), Vector3.UP if absf(way.normalized().y) < 0.98 else Vector3.BACK)
	var long := clampf(way.length() * 1.1, 6.0, 70.0)
	_beam.scale = Vector3(long * 0.135, long * 0.135, long)
	var cam := get_viewport().get_camera_3d()
	var glare := 0.0
	if cam != null:
		glare = pow(clampf((cam.global_position - at).normalized().dot(way.normalized()), 0.0, 1.0), 22.0)
	_beam_mat.set_shader_parameter("power", on * 0.9 * (1.0 - 0.8 * glare))
	_spot.light_energy = on * lerpf(26.0, 9.0, smoothstep(60.0, 12.0, way.length()))
	_spot.visible = on > 0.01
	_beam.visible = on > 0.01
	_star.visible = on > 0.01
	_star.scale = Vector3.ONE * on * (1.8 + 30.0 * glare * smoothstep(6.0, 70.0, way.length()) + 6.0 * glare)


## A place in her bay, and which way her side doors look.
func bay(p: Vector3) -> Vector3:
	return ship.transform * (Vector3(p.x, FLOOR + p.y, p.z))


func yaw() -> float:
	return ship.rotation.y


## How she blows there.
func wind(p: Vector3) -> Vector3:
	if blast < 0.01:
		return Vector3.ZERO
	var off := (p - _home) * Vector3(1, 0, 1)
	var d := off.length()
	var out := off / d if d > 0.1 else Vector3.BACK
	return (out * 10.5 + Vector3.UP * 0.8) * blast / (1.0 + pow(d / 17.0, 2.0))
