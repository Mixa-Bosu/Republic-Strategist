class_name SpaceStage
extends Node3D
## Everything round a space battle that isn't in it (v0.60): the sky with its
## stars, the sun, the world below with its air, and specks of dust that
## drift past the camera so you can feel it move. Built to hold up whichever
## way you look.

const PV := preload("res://scripts/planet_view.gd")
const SUN_ROT := Vector3(-30, 152, 0)
const PLANET_R := 150.0
static var PLANET_SUN := Vector3(0.9, 0.32, 0.3).normalized()
## From the middle of the battle: down and to the right of the usual view.
const PLANET_AT := Vector3(-150, -98, 196)
const DUST_BOX := 26.0

const GLOBE_SHADER := "
shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled;
uniform sampler2D tex : source_color, hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec4 tint : source_color = vec4(1.0);
uniform vec4 air : source_color = vec4(0.45, 0.7, 1.0, 1.0);
uniform vec3 sun = vec3(0.0, 1.0, 0.0);
varying vec3 out_way;
void vertex() {
	out_way = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz;
}
void fragment() {
	float l = dot(normalize(out_way), sun);
	float day = smoothstep(-0.12, 0.75, l);
	vec3 c = texture(tex, UV).rgb * tint.rgb;
	// Dusk goes warm just before the night side.
	vec3 dusk = mix(vec3(1.25, 0.72, 0.48), vec3(1.0), smoothstep(0.0, 0.4, l));
	float edge = pow(1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), 3.0);
	ALBEDO = c * (vec3(0.012, 0.016, 0.03) + dusk * day * 0.62) * (1.0 - edge * 0.5) + air.rgb * edge * day * 0.55;
}
"

const HALO_SHADER := "
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_front, shadows_disabled, fog_disabled;
// The thin skin of air past the edge of the world, worked out from how near
// each line of sight passes, so it stays round and soft however close you are.
uniform vec4 col : source_color = vec4(0.45, 0.7, 1.0, 1.0);
uniform vec3 sun = vec3(0.0, 0.3, 1.0);
uniform vec3 mid;
uniform float rad = 150.0;
varying vec3 at;
void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	vec3 ray = normalize(at - CAMERA_POSITION_WORLD);
	vec3 to = mid - CAMERA_POSITION_WORLD;
	vec3 near = CAMERA_POSITION_WORLD + ray * dot(to, ray) - mid;
	float h = (length(near) / rad - 0.995) / 0.05;
	float lit = smoothstep(-0.25, 0.6, dot(normalize(near), sun));
	ALBEDO = col.rgb * exp(-max(h, 0.0) * 4.5) * smoothstep(1.0, 0.5, h) * (0.05 + 0.95 * lit) * 0.6;
}
"

const DUST_SHADER := "
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
// Specks that wrap round the camera, so there is always dust near it.
uniform vec3 cam;
uniform float box = 26.0;
varying float a;
void vertex() {
	vec3 c = MODEL_MATRIX[3].xyz;
	c = mod(c - cam + box * 0.5, box) - box * 0.5 + cam;
	float d = distance(c, cam);
	float s = 0.0035 * d + 0.002;
	a = smoothstep(box * 0.5, box * 0.3, d) * smoothstep(0.4, 1.6, d) * INSTANCE_CUSTOM.x;
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * s, INV_VIEW_MATRIX[1] * s, INV_VIEW_MATRIX[2], vec4(c, 1.0));
}
void fragment() {
	float d = length(UV * 2.0 - 1.0);
	ALBEDO = vec3(0.75, 0.85, 1.0) * smoothstep(1.0, 0.0, d) * a;
}
"

var env := Environment.new()
var sun := DirectionalLight3D.new()
var fill := DirectionalLight3D.new()
var planet: Node3D
var _spin: Node3D
var _disc: MeshInstance3D
var _dust: MultiMeshInstance3D
var _dust_mat: ShaderMaterial


func _init() -> void:
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.004, 0.005, 0.012)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.42, 0.52, 0.74)
	env.ambient_light_energy = 0.56
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.glow_enabled = true
	env.glow_intensity = 0.9
	env.glow_bloom = 0.06
	env.glow_hdr_threshold = 0.95
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
	sun.rotation_degrees = SUN_ROT
	sun.light_energy = 1.45
	sun.light_color = Color(1.0, 0.95, 0.87)
	add_child(sun)
	# Light thrown back by the world below, so the dark sides keep a shape.
	fill.rotation_degrees = Vector3(32, -28, 0)
	fill.light_energy = 0.42
	fill.light_color = Color(0.5, 0.68, 1.0)
	add_child(fill)
	_disc = CineKit.glow(150.0, Color(1.0, 0.86, 0.62), 1.5)
	_disc.extra_cull_margin = 2000.0
	add_child(_disc)
	_build_dust()


func sun_dir() -> Vector3:
	return sun.transform.basis.z.normalized()


## Which world (or stretch of deep space) this battle is at.
func dress(where: String, planet_id: String) -> void:
	var sky := SpaceSkies.pick(where)
	CineKit.space_sky(env, sky, float(SpaceSkies.SKIES[sky].energy) * 0.8, float(SpaceSkies.SKIES[sky].rot.y))
	if planet != null:
		planet.queue_free()
		planet = null
		_spin = null
	if planet_id == "":
		return
	var kind: String = PV.GLOBE_OF.get(planet_id, "green")
	planet = CineKit.planet(kind, PLANET_R, sun_dir(), _air(kind))
	planet.position = PLANET_AT
	add_child(planet)
	# A world fills half the sky here, so it is lit by a shader of its own,
	# from the side: a lit edge, a night side, never brighter than the battle.
	for mi in planet.find_children("*", "MeshInstance3D", true, false):
		var m := (mi as MeshInstance3D).material_override as ShaderMaterial
		if m == null:
			for i in (mi as MeshInstance3D).mesh.get_surface_count():
				var own := (mi as MeshInstance3D).get_active_material(i) as BaseMaterial3D
				if own != null and own.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED:
					var g := CineKit.shader_mat(GLOBE_SHADER, {"sun": PLANET_SUN, "tint": own.albedo_color, "tex": own.albedo_texture, "air": _air(kind)})
					(mi as MeshInstance3D).set_surface_override_material(i, g)
			continue
		if m.shader == CineKit.shader(CineKit.AIR_SHADER):
			(mi as MeshInstance3D).scale = Vector3.ONE * 1.06
			(mi as MeshInstance3D).material_override = CineKit.shader_mat(HALO_SHADER, {"col": _air(kind), "sun": PLANET_SUN, "mid": PLANET_AT, "rad": PLANET_R})
		else:
			(mi as MeshInstance3D).visible = false   # (the globe's own shader has the haze)
	_spin = planet.get_node_or_null("spin")
	if _spin:
		_spin.rotation_degrees = Vector3(16, 40.0 + float(absi(hash(planet_id)) % 300), 9)


static func _air(kind: String) -> Color:
	match kind:
		"lava": return Color(1.0, 0.5, 0.28)
		"desert", "sand": return Color(1.0, 0.8, 0.55)
	return Color(0.45, 0.7, 1.0)


func _build_dust() -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = CineKit.quad()
	mm.instance_count = 420
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for i in mm.instance_count:
		mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3(rng.randf(), rng.randf(), rng.randf()) * DUST_BOX))
		mm.set_instance_custom_data(i, Color(rng.randf_range(0.12, 0.6), 0, 0, 0))
	_dust = MultiMeshInstance3D.new()
	_dust.multimesh = mm
	_dust_mat = CineKit.shader_mat(DUST_SHADER, {"box": DUST_BOX})
	_dust.material_override = _dust_mat
	_dust.custom_aabb = AABB(Vector3.ONE * -5000.0, Vector3.ONE * 10000.0)
	add_child(_dust)


func frame(cam: Camera3D, dt: float) -> void:
	_disc.global_position = cam.global_position + sun_dir() * 1000.0
	_dust_mat.set_shader_parameter("cam", cam.global_position)
	if _spin:
		_spin.rotate_object_local(Vector3.UP, dt * 0.0022)
