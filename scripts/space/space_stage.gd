class_name SpaceStage
extends Node3D
## Everything round a space battle that isn't in it (v0.60): the sky with its
## stars, the sun, the world below with its air, and specks of dust that
## drift past the camera so you can feel it move. Built to hold up whichever
## way you look.

const SUN_ROT := Vector3(-30, 152, 0)
const DUST_BOX := 26.0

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
var planet: PlanetGlobe
var planet_at := Vector3.ZERO       ## its middle, from the middle of the battle (WorldSights.SEATS)
var planet_r := 0.0                ## 0: deep space
var one_sun := false               ## the planet in the very light the ships are in (a battle has it lit from where it looks best)
var _sights: Node3D
var _disc: MeshInstance3D
var _twin: MeshInstance3D          ## Tatooine's second sun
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
	for old in [planet, _sights, _twin]:
		if old != null:
			old.queue_free()
	planet = null
	_sights = null
	_twin = null
	planet_r = 0.0
	if planet_id == "":
		return
	var seat := WorldSights.seat(planet_id)
	SpaceSkies.fit(env.sky.sky_material, sky, seat.sky)
	planet_at = seat.at
	planet_r = seat.r
	var light: Vector3 = sun_dir() if one_sun else seat.sun
	planet = PlanetGlobe.make(planet_id, planet_r, -planet_at, light)
	planet.position = planet_at
	add_child(planet)
	if planet_id == "tatooine":
		_twin = CineKit.glow(105.0, Color(1.0, 0.62, 0.38), 1.3)
		_twin.extra_cull_margin = 2000.0
		add_child(_twin)
	_sights = WorldSights.make(planet_id, light)
	add_child(_sights)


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
	var way := global_basis * sun_dir()
	_disc.global_position = cam.global_position + way * 1000.0
	if _twin:
		_twin.global_position = cam.global_position + way.rotated(Vector3.UP, 0.13) * 990.0 + Vector3.DOWN * 45.0
	_dust_mat.set_shader_parameter("cam", cam.global_position)
	if planet:
		planet.drift(dt)
	if _sights:
		WorldSights.drift(_sights, dt)
