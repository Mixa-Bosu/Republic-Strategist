class_name ReactorPaint
extends RefCounted
## What the reactor's core and its coil towers wear: the plates of the shell, the
## fire behind them, painted metal on all that holds it up. Models and pictures:
## tools/reactor_core.py.

const AT := "res://assets/ship/"
const MIDDLE := Vector3(0, 3.92, 0)       # the ball's, in the model's own space
const FIRE := 1.585                       # metres; the backs of the plates are at 1.60
## Material of the model -> its colour, metallic, roughness, coat (ShipKit.metal).
const COATS := {
	"GOLD": ["8f7324", 0.35, 0.5, "paint"],
	"STEEL": ["8b9298", 0.35, 0.45, "satin"], "BOLT_2": ["6c7378", 0.35, 0.45, "satin"],
	"lambert2": ["8a98a5", 0.35, 0.5, "paint"], "lambert3": ["7b8b99", 0.35, 0.55, "paint"], "lambert4": ["6f7f8d", 0.35, 0.55, "paint"],
	"lambert22": ["7b9196", 0.3, 0.55, "paint"], "lambert17": ["8f8983", 0.35, 0.5, "steel"], "lambert16": ["b0b2b2", 0.3, 0.5, "satin"],
	"BODY": ["7a8893", 0.35, 0.5, "paint"], "BASE": ["8b9299", 0.35, 0.55, "paint"], "PIPE": ["aaa292", 0.25, 0.5, "satin"],
}
## Light in the round: white where you look into the thick of it, its own colour
## towards the edge, and slow bands that climb through it.
const FIRE_SHADER := """
shader_type spatial;
render_mode unshaded, shadows_disabled;
uniform vec3 col : source_color = vec3(0.4, 0.86, 1.0);
uniform float energy = 2.0;
uniform float bands = 7.0;
varying vec3 at;
void vertex() {
	at = VERTEX;
}
void fragment() {
	float into = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	float round = atan(at.x, at.z);
	float climb = sin(at.y * bands - TIME * 1.9 + sin(round * 2.0 + TIME * 0.6) * 1.4) * 0.5 + 0.5;
	float heat = mix(0.22, 1.0, into * into) * mix(0.68, 1.0, climb);
	ALBEDO = mix(col, vec3(1.0), heat * heat * 0.7) * heat * energy;
}
"""

static var _shell: BaseMaterial3D
static var _coil: BaseMaterial3D
static var _shader: Shader


static func core(n: Node3D, info: Dictionary, glow: Color) -> void:
	for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		for s in mi.mesh.get_surface_count():
			var m := mi.mesh.surface_get_material(s) as BaseMaterial3D
			if m.resource_name == "WHITE":
				mi.set_surface_override_material(s, shell(glow))
				info.pulses.append({"mat": shell(glow), "base": 2.4, "amp": 1.0, "speed": 1.7})
			elif m.resource_name.begins_with("LIGHT"):
				var c := m.duplicate() as BaseMaterial3D
				c.emission_enabled = true
				c.emission = glow
				mi.set_surface_override_material(s, c)
				info.pulses.append({"mat": c, "base": 3.0, "amp": 1.0, "speed": 1.7})
			else:
				mi.set_surface_override_material(s, coat(m))
	var ball := SphereMesh.new()
	ball.radius = FIRE
	ball.height = FIRE * 2.0
	ball.radial_segments = 48
	ball.rings = 24
	var fire := MeshInstance3D.new()
	fire.mesh = ball
	fire.position = MIDDLE
	fire.material_override = _fire(info, glow, 2.0, 0.8, 5.0)
	n.add_child(fire)


static func tower(n: Node3D, info: Dictionary, glow: Color) -> void:
	for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		for s in mi.mesh.get_surface_count():
			var m := mi.mesh.surface_get_material(s) as BaseMaterial3D
			match m.resource_name:
				"LIGHT": mi.set_surface_override_material(s, _fire(info, glow, 2.2, 0.7, 11.0))
				"COIL": mi.set_surface_override_material(s, coil())
				_: mi.set_surface_override_material(s, coat(m))


## The plates; their cut sides and the slots in them are lit from behind.
static func shell(glow: Color) -> BaseMaterial3D:
	if _shell == null:
		_shell = _sheet("core_shell")
		var rough := load(AT + "core_shell_orm.jpg") as Texture2D
		_shell.ao_enabled = true
		_shell.ao_texture = rough
		_shell.ao_light_affect = 0.5
		_shell.roughness_texture = rough
		_shell.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
		_shell.metallic = 0.7
		_shell.metallic_texture = rough
		_shell.metallic_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_BLUE
		_shell.emission_enabled = true
		_shell.emission = glow
		_shell.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
		_shell.emission_texture = load(AT + "core_shell_glow.jpg")
	return _shell


## Copper windings, eight pictures round the tower.
static func coil() -> BaseMaterial3D:
	if _coil == null:
		_coil = _sheet("core_coil")
		_coil.metallic = 0.3
		_coil.roughness = 0.4
	return _coil


static func _sheet(file: String) -> BaseMaterial3D:
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.albedo_texture = load(AT + file + ".jpg")
	m.normal_enabled = true
	m.normal_texture = load(AT + file + "_n.jpg")
	return m


static func coat(m: BaseMaterial3D) -> Material:
	var e: Array = COATS.get(m.resource_name, [])
	if e.is_empty():
		return ShipKit.metal(m.albedo_color, 0.35, 0.55)
	return ShipKit.metal(Color(e[0]), e[1], e[2], e[3])


static func _fire(info: Dictionary, glow: Color, base: float, amp: float, bands: float) -> ShaderMaterial:
	if _shader == null:
		_shader = Shader.new()
		_shader.code = FIRE_SHADER
	var m := ShaderMaterial.new()
	m.shader = _shader
	m.set_shader_parameter("col", glow)
	m.set_shader_parameter("energy", base)
	m.set_shader_parameter("bands", bands)
	info.pulses.append({"mat": m, "base": base, "amp": amp, "speed": 1.7})
	return m
