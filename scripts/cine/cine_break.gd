class_name CineBreak
extends RefCounted
## A big ship whose back breaks (for the end of the Bastion, where the line says
## "The Bastion breaks apart behind her").
##
## Her hull is there twice, once as her bow and once as her stern. A shader
## leaves out what lies on the other side of a torn line across her, so until
## she breaks the two are one ship. The torn edges glow and are black with
## soot, plates and beams stick out of them, and between the hull's skins you
## see her decks. The same shader blows holes in her: `wounds`, each
## [where, in ship lengths, how big, the second it opens] (for wear() also the
## way it faces). wear() gives a ship that stays whole her wounds alone.

const SHADER := """
shader_type spatial;
render_mode cull_disabled;
uniform sampler2D paint : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D bumps : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rough : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec4 col : source_color = vec4(1.0);
uniform vec3 shine = vec3(0.0);
uniform sampler2D lights : source_color, hint_default_black, filter_linear_mipmap_anisotropic, repeat_enable;   // her lit windows
uniform vec3 lit = vec3(0.0);
uniform bool textured = true;
uniform float metal = 1.0;
uniform float rougher = 1.0;
uniform sampler2D plates : filter_linear_mipmap_anisotropic, repeat_enable;        // hull_plates.png: tone, joints, dirt
uniform sampler2D plates_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float plated = 0.0;          // how often that sheet repeats over her length, on top of her own paint (0: not)
uniform float deck = 0.004;          // the height of a deck
uniform mat4 to_ship = mat4(1.0);    // from the mesh to the ship, her length 1
uniform float line = 0.04;           // where she breaks, along her
uniform float aft = 1.0;             // 1: her stern is what's left, -1: her bow
uniform float burnt = 0.0;           // 0: she's whole
uniform float t = 0.0;
uniform float heat = 1.0;            // the edges cool down
uniform float loose = 0.0;           // 1: torn bits, their tone and how hot they are in COLOR; 2: a deck, broken off where it likes
uniform int many = 0;
uniform vec4 wounds[16];             // where, and how big
uniform float born[16];
uniform float through = 0.0;         // 1: a hole is a hole, she's thin there
uniform vec4 gate = vec4(0.0);       // a doorway torn open in her flank: its middle, half its width along her (0: none)
uniform vec2 gate_more = vec2(0.0);  // half its height, how far into her nothing is left
varying vec3 at;
varying flat vec3 eye;
varying vec3 faces;
varying flat mat3 to_view;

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
	eye = (to_ship * inverse(MODELVIEW_MATRIX) * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	faces = mat3(to_ship) * NORMAL;
	to_view = mat3(MODELVIEW_MATRIX) * inverse(mat3(to_ship));
}

void fragment() {
	// Where she tears: great bites, teeth in them, and splinters.
	vec3 q = vec3(at.xy, 0.0);
	float tear = line + (lumps(vec3(q.xy * vec2(11.0, 34.0), 2.0)) - 0.5) * 0.090 + (lumps(vec3(q.xy * vec2(34.0, 60.0), 1.0)) - 0.5) * 0.045 + (lumps(vec3(q.xy * 95.0, 5.0)) - 0.5) * 0.016;
	if (loose > 1.5) {
		tear = line - aft * 0.030 + (lumps(vec3(at.x * 16.0, floor(at.y * 60.0) * 3.7, 2.0)) - 0.5) * 0.085 + (lumps(vec3(at.x * 80.0, at.y * 80.0, 5.0)) - 0.5) * 0.022;
	}
	float d = aft == 0.0 || (loose > 0.5 && loose < 1.5) ? 9.0 : (at.z - tear) * aft;       // how far from the edge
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
	// Small plates, their joints and the dirt on them, and short rows of
	// windows along her decks: most are dark, she has next to no power.
	vec3 lamp = vec3(0.0);
	if (plated > 0.0) {
		vec3 n = abs(normalize(faces));
		bool flank = n.x >= max(n.y, n.z);
		bool top = !flank && n.y > n.z;
		vec2 uv = (flank ? vec2(at.z, -at.y) : (top ? at.zx + 0.37 : vec2(at.x, -at.y) + 0.71)) * plated;
		vec3 d = texture(plates, uv).rgb;
		vec2 bump = texture(plates_n, uv).xy * 2.0 - 1.0;
		float joint = clamp((0.5 - d.g) * 2.4, 0.0, 1.0);
		c.rgb *= (1.0 + (d.r - 0.5) * 0.7) * (1.0 - 0.55 * joint) * (1.0 + 0.3 * clamp((d.g - 0.53) * 4.0, 0.0, 1.0)) * mix(1.0, 0.72, smoothstep(0.5, 0.95, d.b));
		ROUGHNESS = clamp(ROUGHNESS + (0.5 - d.r) * 0.45 + joint * 0.3, 0.15, 1.0);
		NORMAL = normalize(NORMAL + to_view * ((flank || top ? vec3(0.0, 0.0, 1.0) : vec3(1.0, 0.0, 0.0)) * bump.x + (top ? vec3(1.0, 0.0, 0.0) : vec3(0.0, -1.0, 0.0)) * bump.y) / length(to_view[0]) * 0.35);
		if (n.y < 0.5) {
			vec2 q = vec2((flank ? at.z : at.x) / (deck * 0.55), at.y / deck + 400.0);
			vec2 cell = floor(q);
			vec2 f = abs(fract(q) - 0.5);
			vec2 e = clamp(fwidth(q), vec2(0.02), vec2(1.0));
			float row = dice(vec3(floor(cell.x / 9.0), cell.y, 1.0));
			float pane = smoothstep(0.24 + e.x, 0.24 - e.x, f.x) * smoothstep(0.11 + e.y, 0.11 - e.y, f.y) * step(0.80, row) * clamp(1.6 - max(e.x, e.y) * 1.6, 0.0, 1.0);
			c.rgb *= 1.0 - 0.9 * pane;
			ROUGHNESS = mix(ROUGHNESS, 0.12, pane);
			lamp = vec3(1.0, 0.62, 0.30) * pane * step(0.955, row) * step(0.35, dice(vec3(cell, 4.0))) * 0.9;
		}
	}
	lamp += texture(lights, UV).rgb * lit;
	// The holes in her: how far this is out of the nearest (1 = its rim), how
	// black it is round them, and the light of what burns in there.
	float open = 9.0;
	float black = 0.0;
	float fire = 0.0;
	for (int i = 0; i < many; i++) {
		float on = clamp((t - born[i]) * 2.5, 0.0, 1.0);
		vec3 v = at - wounds[i].xyz;
		float r = wounds[i].w;
		float k = length(v) / (r * max(on, 0.05));
		if (on <= 0.0 || k > 9.0) {
			continue;
		}
		open = min(open, k + (lumps(at * 1.3 / r) - 0.5) * 1.1 + (lumps(at * 4.5 / r + 3.0) - 0.5) * 0.55);
		black = max(black, smoothstep(4.2, 1.1, k + (lumps(at * vec3(1.6, 1.6, 0.6) / r) - 0.5) * 3.0));
		fire += exp(-k * k * 0.075) * (0.8 + 0.2 * sin(t * 9.0 + float(i) * 2.0) * sin(t * 3.7 + float(i))) * on;
	}
	if (gate.w > 0.0 && (loose < 0.5 || loose > 1.5)) {
		vec3 v = at - gate.xyz;
		float r = gate_more.x;
		vec2 side = max(abs(v.zy) - vec2(gate.w - r * 0.5, r * 0.5), 0.0);
		float k = 0.5 + length(side) / r;          // 1 on its rim, and one more for every half height out
		k += (lumps(at * 1.7 / r) - 0.5) * 0.30 + (lumps(at * 6.0 / r + 3.0) - 0.5) * 0.22;
		if (abs(v.x) < gate_more.y) {
			if (k < 1.0) {
				discard;
			}
			open = min(open, k);
			black = max(black, smoothstep(2.6, 1.0, k + (lumps(at * 1.6 / r) - 0.5) * 1.6));
			fire += exp(-k * k * 0.30) * (0.75 + 0.25 * sin(t * 8.0) * sin(t * 2.9));
		}
	}
	float soot = max(burnt * smoothstep(0.16, 0.0, d + (lumps(at * 40.0) - 0.5) * 0.09), black);
	// The torn rim itself is hot, and here and there the plating behind it.
	float rim = burnt * smoothstep(0.0042 * mix(0.5, 1.0, heat), 0.0, d + (lumps(at * 190.0) - 0.4) * 0.006) * smoothstep(0.30, 0.65, lumps(at * 38.0));
	float ember = burnt * smoothstep(0.07, 0.0, d) * smoothstep(0.45, 0.95, lumps(at * 60.0) * 0.6 + lumps(at * 170.0 + vec3(0.0, t * 0.3, 0.0)) * 0.4);
	rim = max(rim, smoothstep(1.22, 1.02, open) * smoothstep(0.35, 0.8, lumps(at * 120.0)) * 0.7);
	// The plates round it are dented and buckled.
	float bent = max(smoothstep(3.0, 1.1, open), burnt * smoothstep(0.05, 0.0, d));
	if (bent > 0.01) {
		vec3 dent = vec3(lumps(at * 105.0), lumps(at * 105.0 + 7.0), lumps(at * 105.0 + 13.0)) - 0.5;
		NORMAL = normalize(NORMAL + dent * 1.9 * bent);
		c.rgb *= mix(1.0, 0.70 + 0.6 * lumps(at * 260.0), bent * 0.7);
	}
	ALBEDO = c.rgb * (1.0 - 0.92 * soot);
	METALLIC *= 1.0 - soot;
	ROUGHNESS = mix(ROUGHNESS, 0.85, soot);
	EMISSION = (shine + lamp) * (1.0 - soot) + c.rgb * vec3(1.0, 0.36, 0.09) * min(fire, 1.6) * 0.42
		+ vec3(1.0, 0.30, 0.06) * rim * mix(0.6, 1.8, heat) + vec3(0.9, 0.13, 0.02) * ember * mix(0.25, 1.0, heat);
	if (loose > 0.5 && loose < 1.5) {
		ALBEDO = c.rgb * COLOR.r;
		EMISSION = vec3(1.0, 0.27, 0.05) * COLOR.g * mix(0.25, 1.8, heat) * (0.4 + lumps(at * 160.0)) + c.rgb * vec3(1.0, 0.36, 0.09) * 0.25 * heat;
	}
	if (open < 1.0) {
		if (through > 0.5) {
			discard;
		}
		// Into her: the edges of two decks and the frames between them, black
		// against what burns behind.
		vec3 way = normalize(at - eye);
		vec3 in_ = at + way * wounds[0].w * 0.6;
		vec3 far_ = at + way * wounds[0].w * 1.6;
		float decks = smoothstep(0.10, 0.16, abs(fract(in_.y * 95.0) - 0.5)) * smoothstep(0.05, 0.10, abs(fract((in_.z + in_.x) * 70.0 + dice(vec3(floor(in_.y * 95.0)))) - 0.5));
		float glow = smoothstep(0.35, 0.95, lumps(far_ * 75.0 + vec3(0.0, -t * 0.5, 0.0)) * 0.65 + lumps(far_ * 210.0) * 0.35);
		ALBEDO = vec3(0.012);
		METALLIC = 0.0;
		ROUGHNESS = 0.9;
		EMISSION = (vec3(0.8, 0.12, 0.012) * (0.10 + glow) + vec3(1.0, 0.5, 0.12) * glow * glow) * decks * smoothstep(1.0, 0.55, open) * 0.9;
	} else if (!FRONT_FACING && through > 0.5) {
		ALBEDO *= 0.35;                // (the inside of a shell)
		EMISSION += vec3(1.0, 0.33, 0.08) * min(fire, 1.0) * 0.12;
	}
}
"""

## The ships whose own paint is too coarse for a camera as near as `wear`'s:
## how often the sheet of plates repeats over them, and a deck's height in ship lengths.
const PLATED := {"munificent": [18.0, 0.0044]}

var bow: Node3D                          # both turn round the middle of the break
var stern: Node3D
var parts: Array = []                    # their materials
var torn: Array = []                     # the plates and beams that stick out of the break
var fires: Array = []                    # [glow, seed, how strong]
var _w := 1.0
var _z := 0.0


## Breaks `ship` (of CineKit.ship) at `line` of her length. Null if she's made
## of something this can't cut: she stays whole then.
static func of(ship: Node3D, line: float, wounds := []) -> CineBreak:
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
	var skin := Plating.new(ship)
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
		b._splinters(half, shader, side, line, skin)
		if side < 0.0:
			b.bow = half
		else:
			b.stern = half
	turn.visible = false
	b._open(wounds)
	return b


## Blows holes in a ship that stays in one piece. `through`: her hull is only a
## shell there, you see out of the other side. `gate`: a doorway torn open in
## her starboard side with nothing left behind it, so that a room can stand
## there: [its middle, half its size (along her, up), how deep], in ship lengths.
static func wear(ship: Node3D, wounds: Array, through := true, gate := []) -> CineBreak:
	var b := CineBreak.new()
	b._w = float(ship.get_meta("length"))
	var shader := Shader.new()
	shader.code = SHADER
	var fine: Array = PLATED.get(String(ship.get_meta("kind")), [])
	for m: MeshInstance3D in ship.get_child(0).find_children("*", "MeshInstance3D", true, false):
		var here := Transform3D(Basis.from_scale(Vector3.ONE / b._w), Vector3.ZERO) * _within(m, ship)
		for i in m.mesh.get_surface_count():
			var was := m.get_active_material(i) as BaseMaterial3D
			# (a hull that comes with a picture of her lit windows is only cut for a doorway)
			if was != null and (was.emission_texture == null or not gate.is_empty()):
				var now := b._paint(shader, was, here, 0.0, 0.0)
				now.set_shader_parameter("through", 1.0 if through else 0.0)
				if not fine.is_empty() and not was.emission_enabled:
					now.set_shader_parameter("plates", load(HullPaint.PLATES))
					now.set_shader_parameter("plates_n", load(HullPaint.PLATES_N))
					now.set_shader_parameter("plated", fine[0])
					now.set_shader_parameter("deck", fine[1])
				m.set_surface_override_material(i, now)
				if was.emission_texture != null and m.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
					# (walls that are modelled inside out: with both sides drawn they'd throw their shadow on themselves)
					var cast := MeshInstance3D.new()
					cast.mesh = m.mesh
					cast.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
					m.add_child(cast)
					m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# (the plates that were over each hole, blown out and hanging by their hinges)
	var r := RandomNumberGenerator.new()
	r.seed = 3
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for w in wounds:
		var up: Vector3 = (w[3] as Vector3).normalized()
		var one := up.cross(Vector3.BACK if absf(up.z) < 0.8 else Vector3.RIGHT).normalized()
		var big := float(w[1])
		var n := r.randi_range(6, 9)
		for i in n:
			var way := one.rotated(up, TAU * (i + r.randf_range(-0.3, 0.3)) / n)
			b._peel(st, r, Transform3D(Basis(up.cross(-way), up, -way), (w[0] as Vector3) + way * big * r.randf_range(0.95, 1.25) - up * big * 0.05),
				big * r.randf_range(0.45, 1.1), big * r.randf_range(0.5, 1.15), r.randf_range(1.0, 2.7))
	if not gate.is_empty():
		var half: Vector2 = gate[1]
		for i in 22:
			# (evenly round its rim: the long sides first, then the short ones)
			var a := TAU * (i + r.randf_range(-0.3, 0.3)) / 22.0
			var rim := Vector3(0, clampf(sin(a) * 1.3, -1.0, 1.0) * half.y, clampf(cos(a) * 1.15, -1.0, 1.0) * half.x)
			var way := (Vector3(0, rim.y, 0) * (1.0 if absf(rim.y) >= half.y * 0.98 else 0.15) + Vector3(0, 0, rim.z) * (1.0 if absf(rim.z) >= half.x * 0.98 else 0.05)).normalized()
			b._peel(st, r, Transform3D(Basis(Vector3.RIGHT.cross(-way), Vector3.RIGHT, -way), (gate[0] as Vector3) + rim * r.randf_range(1.02, 1.12) - Vector3(half.y * 0.04, 0, 0)),
				half.y * r.randf_range(0.4, 0.9), half.y * r.randf_range(0.35, 0.85), r.randf_range(1.4, 2.8))
	b._torn_bits(st, ship, shader, 0.0, 0.0)
	b._open(wounds)
	for m: ShaderMaterial in b.parts if not gate.is_empty() else []:
		var mid: Vector3 = gate[0]
		m.set_shader_parameter("gate", Vector4(mid.x, mid.y, mid.z, (gate[1] as Vector2).x))
		m.set_shader_parameter("gate_more", Vector2((gate[1] as Vector2).y, float(gate[2])))
	return b


func _open(wounds: Array) -> void:
	var where := PackedVector4Array()
	var when := PackedFloat32Array()
	for w in wounds.slice(0, 16):
		var p: Vector3 = w[0]
		where.append(Vector4(p.x, p.y, p.z, float(w[1])))
		when.append(float(w[2]))
	where.resize(16)
	when.resize(16)
	for m: ShaderMaterial in parts:
		m.set_shader_parameter("many", mini(wounds.size(), 16))
		m.set_shader_parameter("wounds", where)
		m.set_shader_parameter("born", when)


## The skin of a ship, to ask where a line meets it (all in her own space).
class Plating:
	var parts: Array = []        # [its triangles, from her space into the mesh's]

	func _init(ship: Node3D) -> void:
		for m: MeshInstance3D in ship.get_child(0).find_children("*", "MeshInstance3D", true, false):
			var tris := m.mesh.generate_triangle_mesh()
			if tris != null:
				parts.append([tris, CineBreak._within(m, ship).affine_inverse()])

	## The first of her that a line from `from` along `dir` meets: [where, the
	## way that faces], or [].
	func hit(from: Vector3, dir: Vector3) -> Array:
		var best := INF
		var out: Array = []
		for p in parts:
			var x: Transform3D = p[1]
			var h: Dictionary = (p[0] as TriangleMesh).intersect_ray(x * from, (x.basis * dir).normalized())
			if h.is_empty():
				continue
			var at := x.affine_inverse() * (h.position as Vector3)
			var far := (at - from).dot(dir)
			if far > 0.0 and far < best:
				best = far
				var n := (x.basis.transposed() * (h.normal as Vector3)).normalized()
				out = [at, n if n.dot(dir) < 0.0 else -n]
		return out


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
		var own := Vector3(of_.emission.r, of_.emission.g, of_.emission.b) * of_.emission_energy_multiplier
		if of_.emission_texture == null:
			m.set_shader_parameter("shine", own)
		else:
			var add := of_.emission_operator == BaseMaterial3D.EMISSION_OP_ADD
			m.set_shader_parameter("shine", own if add else Vector3.ZERO)
			m.set_shader_parameter("lights", of_.emission_texture)
			m.set_shader_parameter("lit", Vector3.ONE * of_.emission_energy_multiplier if add else own)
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
	var m := _paint(shader, plain, Transform3D(Basis.from_scale(Vector3.ONE / _w), Vector3(0, 0, line)), side, line)
	m.set_shader_parameter("loose", 2.0)
	n.material_override = m
	half.add_child(n)
	# fires in the break
	for i in 4:
		var f := CineKit.glow(_w * randf_range(0.05, 0.10), Color(1.0, 0.33, 0.08), 0.0, 0.0)
		f.position = Vector3(lerpf(-0.09, 0.09, i / 3.0), randf_range(-0.085, -0.03), side * 0.012) * _w
		half.add_child(f)
		fires.append([f, randf() * 6.0, randf_range(0.6, 1.0)])


## What sticks out of the break: plates of her skin all the way round it, peeled
## up or crumpled in, and the ends of her beams, bent.
func _splinters(half: Node3D, shader: Shader, side: float, line: float, skin: Plating) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 5 if side < 0.0 else 9
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 34:
		var a := TAU * (i + r.randf_range(-0.5, 0.5)) / 34.0
		var dir := Vector3(cos(a), sin(a), 0.0)
		# (from well behind the edge, under her skin: how far that is torn back there is the shader's to know)
		var z := line + side * 0.036
		var h := skin.hit(Vector3(0, -0.04, z) * _w + dir * _w, -dir)
		if h.is_empty():
			continue
		var up: Vector3 = (h[1] as Vector3).slide(Vector3.BACK).normalized()
		var out := Vector3(0, 0, -side)
		var x := Transform3D(Basis(up.cross(out), up, out), (h[0] as Vector3) / _w - up * 0.0016 - Vector3(0, 0, line))
		_peel(st, r, x, r.randf_range(0.022, 0.060), r.randf_range(0.040, 0.085), r.randf_range(-0.8, 0.2) if r.randf() < 0.4 else r.randf_range(0.2, 1.25))
	var box := BoxMesh.new()
	for i in 12:
		var from := Vector3(r.randf_range(-0.10, 0.10), r.randf_range(-0.085, -0.028), side * 0.03)
		var turn := Basis(Vector3.UP, r.randf_range(-0.35, 0.35)) * Basis(Vector3.RIGHT, r.randf_range(-0.35, 0.35)) * Basis(Vector3.UP, 0.0 if side < 0.0 else PI)
		var thick := r.randf_range(0.0022, 0.0042)
		for k in 4:
			var long := r.randf_range(0.014, 0.026)
			var tone := lerpf(0.55, 0.16, k / 3.0)
			_tinted(st, box, Transform3D(turn * Basis.from_scale(Vector3(thick, thick * 1.5, long * 1.06)), from + turn.z * long * 0.5), Color(tone, 0.35 * r.randf() + (0.75 if k == 3 else 0.0), 0))
			from += turn.z * long
			turn = turn * Basis(Vector3(r.randf_range(-1, 1), r.randf_range(-1, 1), 0.01).normalized(), r.randf_range(0.05, 0.5))
	torn.append(_torn_bits(st, half, shader, side, line))


func _torn_bits(st: SurfaceTool, on: Node3D, shader: Shader, side: float, line: float) -> MeshInstance3D:
	st.generate_normals()
	var n := MeshInstance3D.new()
	n.mesh = st.commit()
	var plain := StandardMaterial3D.new()
	plain.albedo_color = Color("53565c")
	plain.roughness = 0.6
	plain.metallic = 0.3
	plain.albedo_texture = load(ShipSkin.PANELS)
	plain.normal_texture = load(ShipSkin.PANELS_N)
	var m := _paint(shader, plain, Transform3D(Basis.IDENTITY, Vector3(0, 0, line)), side, line)
	m.set_shader_parameter("loose", 1.0)
	n.material_override = m
	n.scale = Vector3.ONE * _w
	on.add_child(n)
	return n


## One plate, `wide` and `long`, out along z and bent up (or in, below 0) by
## `curl` in all: its end is torn, and hot.
func _peel(st: SurfaceTool, r: RandomNumberGenerator, x: Transform3D, wide: float, long: float, curl: float) -> void:
	var rows := 5
	var side_ways := r.randf_range(-0.5, 0.5)
	var twist := r.randf_range(-0.6, 0.6)
	var pts: Array = []
	var at := Vector3.ZERO
	var bend := 0.0
	for i in rows + 1:
		var u := float(i) / rows
		var w := wide * 0.5 * (1.0 if u < 0.7 else lerpf(1.0, r.randf_range(0.25, 0.75), (u - 0.7) / 0.3)) * r.randf_range(0.72, 1.15)
		var across := Vector3.RIGHT.rotated(Vector3.BACK, twist * u * u)
		var mid := Vector3(side_ways * wide * u * u, 0, 0)
		# (no straight ends: each corner of it tore off somewhere else)
		var tooth := func() -> Vector3: return Vector3(0, 0, r.randf_range(-0.5, 0.5) * long / rows * (0.6 if i < rows else 2.2))
		pts.append([at + mid - across * w + tooth.call(), at + mid + Vector3(0, wide * 0.10 * u, 0) + tooth.call(), at + mid + across * w + tooth.call(), u])
		bend += curl / rows * 2.0 * u
		at += Vector3(0, sin(bend), cos(bend)) * long / rows
	for i in rows:
		for k in 2:
			var a: Array = pts[i]
			var b: Array = pts[i + 1]
			for v in [[a, k], [b, k], [b, k + 1], [a, k], [b, k + 1], [a, k + 1]]:
				var u: float = v[0][3]
				st.set_color(Color(lerpf(0.55, 0.06, pow(u, 0.6)), smoothstep(0.7, 1.0, u) * (0.6 if v[1] != 1 else 0.2), 0))
				st.set_uv(Vector2(float(v[1]) * wide, u * long) * 5.0)
				st.add_vertex(x * (v[0][v[1]] as Vector3))


static func _tinted(st: SurfaceTool, mesh: Mesh, x: Transform3D, tint: Color) -> void:
	for p in mesh.get_faces():
		st.set_color(tint)
		st.set_uv(Vector2(0.5, 0.5))
		st.add_vertex(x * p)


## `broke`: seconds since her back broke (0: not yet).
func frame(broke: float, t: float) -> void:
	var hot := CineKit.ramp(broke, 0.0, 0.35)
	for m: ShaderMaterial in parts:
		m.set_shader_parameter("burnt", hot)
		m.set_shader_parameter("t", t)
		m.set_shader_parameter("heat", exp(-broke / 3.5))
	for n: Node3D in torn:
		n.visible = broke > 0.0
	for f in fires:
		CineKit.set_power(f[0], hot * float(f[2]) * (0.75 + 0.25 * sin(t * 7.0 + float(f[1])) * sin(t * 2.3 + float(f[1]) * 2.0)) * lerpf(1.6, 0.8, CineKit.ramp(broke, 0.3, 3.0)))
	if bow == null:
		return
	# a heavy thing: slow to start, and it never quite stops
	var u := broke * broke / (broke + 0.8 + 0.05 * broke * broke)
	bow.position = Vector3(0, -0.006 * u, 0) * _w + Vector3(0, 0, _z - 0.044 * _w * u)
	bow.rotation = Vector3(deg_to_rad(-3.2 * u), deg_to_rad(1.4 * u), deg_to_rad(2.2 * u))
	stern.position = Vector3(0, 0.004 * u, 0) * _w + Vector3(0, 0, _z + 0.026 * _w * u)
	stern.rotation = Vector3(deg_to_rad(2.4 * u), deg_to_rad(-0.8 * u), deg_to_rad(-1.6 * u))
