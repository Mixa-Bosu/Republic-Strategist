class_name CineBreak
extends RefCounted
## A big ship whose back breaks (v0.220, for the end of the Bastion: the line
## says "The Bastion breaks apart behind her", and she stayed in one piece).
##
## Her hull is there twice, once as her bow and once as her stern. A shader
## leaves out what lies on the other side of a torn line across her, so until
## she breaks the two are one ship. The torn edges glow and are black with
## soot, and between the hull's skins you see her decks.

const SHADER := """
shader_type spatial;
render_mode cull_disabled;
uniform sampler2D paint : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D bumps : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rough : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec4 col : source_color = vec4(1.0);
uniform vec3 shine = vec3(0.0);
uniform bool textured = true;
uniform float metal = 1.0;
uniform float rougher = 1.0;
uniform mat4 to_ship = mat4(1.0);    // from the mesh to the ship, her length 1
uniform float line = 0.04;           // where she breaks, along her
uniform float aft = 1.0;             // 1: her stern is what's left, -1: her bow
uniform float burnt = 0.0;           // 0: she's whole
uniform float t = 0.0;
uniform float heat = 1.0;            // the edges cool down
varying vec3 at;

float dice(vec3 p) {
	return fract(sin(dot(p, vec3(127.1, 311.7, 74.7))) * 43758.5453);
}

float lumps(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(dice(i), dice(i + vec3(1, 0, 0)), f.x), mix(dice(i + vec3(0, 1, 0)), dice(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(dice(i + vec3(0, 0, 1)), dice(i + vec3(1, 0, 1)), f.x), mix(dice(i + vec3(0, 1, 1)), dice(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

void vertex() {
	at = (to_ship * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float tear = line + (lumps(vec3(at.xy * 22.0, 1.0)) - 0.5) * 0.060 + (lumps(vec3(at.xy * 85.0, 5.0)) - 0.5) * 0.022;
	float d = (at.z - tear) * aft;       // how far from the edge
	if (d < 0.0) {
		discard;
	}
	vec4 c = col;
	ROUGHNESS = rougher;
	METALLIC = metal;
	if (textured) {
		c *= texture(paint, UV);
		vec3 r = texture(rough, UV).rgb;
		ROUGHNESS = rougher * r.g;
		METALLIC = metal * r.b;
		NORMAL_MAP = texture(bumps, UV).rgb;
	}
	float soot = burnt * smoothstep(0.16, 0.0, d + (lumps(at * 40.0) - 0.5) * 0.09);
	float hot = burnt * smoothstep(0.015 * mix(0.45, 1.0, heat), 0.0, d + (lumps(at * 210.0 + vec3(0.0, t * 0.4, 0.0)) - 0.3) * 0.016);
	ALBEDO = c.rgb * (1.0 - 0.88 * soot);
	METALLIC *= 1.0 - soot;
	EMISSION = shine * (1.0 - soot) + vec3(1.0, 0.36, 0.08) * hot * hot * mix(0.7, 2.6, heat) * (1.0 + 0.25 * sin(t * 6.0 + at.x * 60.0));
}
"""

var bow: Node3D                          # both turn round the middle of the break
var stern: Node3D
var parts: Array = []                    # their materials
var fires: Array = []                    # [glow, seed, how strong]
var _w := 1.0
var _z := 0.0


## Breaks `ship` (of CineKit.ship) at `line` of her length. Null if she's made
## of something this can't cut: she stays whole then.
static func of(ship: Node3D, line: float) -> CineBreak:
	var turn := ship.get_child(0) as Node3D if ship.get_child_count() > 0 else null
	if turn == null:
		return null
	var hull := turn.find_children("*", "MeshInstance3D", true, false)
	for m: MeshInstance3D in hull:
		for i in m.mesh.get_surface_count():
			if not m.get_active_material(i) is BaseMaterial3D:
				return null
	if hull.is_empty():
		return null
	var b := CineBreak.new()
	b._w = float(ship.get_meta("length"))
	b._z = line * b._w
	var shader := Shader.new()
	shader.code = SHADER
	for side in [-1.0, 1.0]:
		var half := Node3D.new()
		half.name = "bow" if side < 0.0 else "stern"
		half.position.z = b._z
		var copy := turn.duplicate() as Node3D
		ship.add_child(half)
		half.add_child(copy)
		copy.position.z -= b._z
		for m: MeshInstance3D in copy.find_children("*", "MeshInstance3D", true, false):
			var x := _within(m, copy)
			x = copy.transform * x
			x.origin.z += b._z
			var here := Transform3D(Basis.from_scale(Vector3.ONE / b._w), Vector3.ZERO) * x
			for i in m.mesh.get_surface_count():
				m.set_surface_override_material(i, b._paint(shader, m.get_active_material(i), here, side, line))
		b._decks(half, shader, side, line)
		if side < 0.0:
			b.bow = half
		else:
			b.stern = half
	turn.visible = false
	return b


static func _within(m: Node3D, top: Node3D) -> Transform3D:
	var x := m.transform
	var up := m.get_parent()
	while up != top:
		x = (up as Node3D).transform * x
		up = up.get_parent()
	return x


func _paint(shader: Shader, of_: BaseMaterial3D, here: Transform3D, side: float, line: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = shader
	m.set_shader_parameter("col", of_.albedo_color)
	m.set_shader_parameter("textured", of_.albedo_texture != null)
	if of_.albedo_texture != null:
		m.set_shader_parameter("paint", of_.albedo_texture)
		m.set_shader_parameter("bumps", of_.normal_texture)
		m.set_shader_parameter("rough", of_.roughness_texture)
	m.set_shader_parameter("metal", of_.metallic)
	m.set_shader_parameter("rougher", of_.roughness)
	if of_.emission_enabled:
		m.set_shader_parameter("shine", Vector3(of_.emission.r, of_.emission.g, of_.emission.b) * of_.emission_energy_multiplier)
	m.set_shader_parameter("to_ship", Projection(here))
	m.set_shader_parameter("line", line)
	m.set_shader_parameter("aft", side)
	parts.append(m)
	return m


## Her decks and the frames across them, a little way in from the edge: a hull
## isn't hollow. (A Venator's outline there, halved: half as wide as she is.)
func _decks(half: Node3D, shader: Shader, side: float, line: float) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 6:
		var y := -0.100 + 0.0165 * i
		var wide: float = [0.070, 0.100, 0.130, 0.130, 0.110, 0.066][i]
		st.append_from(ShipKit.box(Vector3(wide * 2.0, 0.0035, 0.12) * _w), 0, Transform3D(Basis.IDENTITY, Vector3(0, y, side * 0.05) * _w))
	for i in 7:
		var x := -0.105 + 0.035 * i
		var tall := 0.090 - 0.030 * absf(x) / 0.105
		st.append_from(ShipKit.box(Vector3(0.0035, tall, 0.10) * _w), 0, Transform3D(Basis.IDENTITY, Vector3(x, -0.020 - tall * 0.5 - 0.018 * absf(x) / 0.105, side * 0.055) * _w))
	# (and it's shut a little further in: nobody looks through her)
	st.append_from(ShipKit.box(Vector3(0.20, 0.075, 0.004) * _w), 0, Transform3D(Basis.IDENTITY, Vector3(0, -0.060, side * 0.085) * _w))
	var n := MeshInstance3D.new()
	n.mesh = st.commit()
	var plain := StandardMaterial3D.new()
	plain.albedo_color = Color("4a4e56")
	plain.roughness = 0.8
	plain.metallic = 0.2
	n.material_override = _paint(shader, plain, Transform3D(Basis.from_scale(Vector3.ONE / _w), Vector3(0, 0, line)), side, line)
	half.add_child(n)
	# fires in the break
	for i in 4:
		var f := CineKit.glow(_w * randf_range(0.07, 0.15), Color(1.0, 0.45, 0.16), 0.0, 0.5)
		f.position = Vector3(lerpf(-0.09, 0.09, i / 3.0), randf_range(-0.085, -0.03), side * 0.012) * _w
		half.add_child(f)
		fires.append([f, randf() * 6.0, randf_range(0.6, 1.0)])


## `broke`: seconds since her back broke (0: not yet).
func frame(broke: float, t: float) -> void:
	var hot := CineKit.ramp(broke, 0.0, 0.35)
	for m: ShaderMaterial in parts:
		m.set_shader_parameter("burnt", hot)
		m.set_shader_parameter("t", t)
		m.set_shader_parameter("heat", exp(-broke / 3.5))
	for f in fires:
		CineKit.set_power(f[0], hot * float(f[2]) * (0.75 + 0.25 * sin(t * 7.0 + float(f[1])) * sin(t * 2.3 + float(f[1]) * 2.0)) * lerpf(1.6, 0.8, CineKit.ramp(broke, 0.3, 3.0)))
	# a heavy thing: slow to start, and it never stops
	var u := broke * broke / (broke + 0.8)
	bow.position = Vector3(0, -0.006 * u, 0) * _w + Vector3(0, 0, _z - 0.044 * _w * u)
	bow.rotation = Vector3(deg_to_rad(-3.2 * u), deg_to_rad(1.4 * u), deg_to_rad(2.2 * u))
	stern.position = Vector3(0, 0.004 * u, 0) * _w + Vector3(0, 0, _z + 0.026 * _w * u)
	stern.rotation = Vector3(deg_to_rad(2.4 * u), deg_to_rad(-0.8 * u), deg_to_rad(-1.6 * u))
