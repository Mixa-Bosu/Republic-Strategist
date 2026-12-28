class_name HullPaint
extends RefCounted
## Real plating for the ships whose model came as bare coloured shapes: plates,
## hatches, vents, rivets, soot and lit windows, laid on from all sides by the
## ship's own size (no UVs needed). The model keeps its shapes and its paint
## scheme. Sheets: assets/ship/hull/ (tools/hull_plates.py).

const PLATES := "res://assets/ship/hull/hull_plates.png"
const PLATES_N := "res://assets/ship/hull/hull_plates_n.png"

## By model file: the ship's length in metres, which materials are glass or
## engine mouths, and how many windows are lit, e.g.
## "name of the .glb": {"metres": 139.0, "glass": ["glass"], "engine": ["engine"], "windows": 1.0, "bell": -52.0}
## A small ship also has: "tile", how many metres the sheet covers on her (small
## plates), "upright", if the plates of her sides stand on end (from near by, rows
## of them lying down are bricks), "pane", how big the panes of her cockpit are,
## and "lamps", which materials are lights and how bright.
const SHIPS := {
	"ministry_shuttle": {"metres": 26.0, "glass": ["darkwindow"], "engine": ["blueengineglow"], "tile": 15.0, "upright": true, "pane": Vector2(0.86, 1.46),
		"lamps": {"whitelight": 1.3, "redglow": 1.2, "bluelight": 0.9, "yellowglow": 1.0}},
	"republic_frigate": {"metres": 139.0, "glass": ["glass"], "engine": ["engine"], "windows": 1.0, "bell": -52.0},
}

const SHADER := "
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform vec4 base : source_color = vec4(0.6, 0.6, 0.6, 1.0);
uniform mat4 to_ship;                 // from the mesh's own space to metres, +Z = bow
uniform sampler2D plates : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D plates_n : repeat_enable, filter_linear_mipmap_anisotropic, hint_normal;
uniform float tile = 32.0;
uniform float painted = 0.0;          // 1 = coloured paint that chips down to grey
uniform float windows = 0.0;
uniform float rough = 0.62;
uniform float world = 0.0;            // 1 = laid on by where it stands (rooms), not by the ship
uniform float upright = 0.0;          // 1 = a wall's plates stand on end (lying down they look like bricks)
uniform float metal = 0.12;
uniform float contrast = 1.0;         // how far apart the plates are in tone
uniform float glass = 0.0;            // 1 = the panes of her bridge, lit from inside
uniform vec2 pane_size = vec2(1.9, 3.0);
uniform float bell_z = -9999.0;       // aft of here, plates that face aft are the inside of an engine
varying vec3 sp;
varying vec3 sn;
varying flat mat3 to_view;

float hash(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5453); }

void vertex() {
	sp = (to_ship * vec4(VERTEX, 1.0)).xyz;
	mat3 m = mat3(to_ship);
	sn = m * NORMAL;
	mat3 im = inverse(m);
	to_view = mat3(MODELVIEW_MATRIX) * im;
	if (world > 0.5) {
		sp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
		sn = MODEL_NORMAL_MATRIX * NORMAL;
		to_view = mat3(VIEW_MATRIX);
	}
}

void fragment() {
	vec3 n = normalize(sn);
	vec3 w = pow(abs(n), vec3(10.0));
	w /= w.x + w.y + w.z;
	// u runs fore and aft on the sides, the top and the belly.
	vec2 ux = vec2(sp.z, -sp.y) / tile + vec2(0.0, 0.13);
	vec2 uy = vec2(sp.z, sp.x) / tile + vec2(0.37, 0.5);
	vec2 uz = vec2(sp.x, -sp.y) / tile + vec2(0.71, 0.29);
	if (upright > 0.5) {
		ux = vec2(-sp.y, sp.z) / tile + vec2(0.0, 0.13);
		uz = vec2(-sp.y, sp.x) / tile + vec2(0.71, 0.29);
	}
	vec3 px = texture(plates, ux).rgb, py = texture(plates, uy).rgb, pz = texture(plates, uz).rgb;
	vec3 d = px * w.x + py * w.y + pz * w.z;
	// The same sheet again, three times as large: big plates and long stains.
	float big = texture(plates, ux * 0.29 + 0.21).r * w.x + texture(plates, uy * 0.29 + 0.4).r * w.y + texture(plates, uz * 0.29).r * w.z;
	float stain = texture(plates, ux * vec2(0.17, 0.41)).b * w.x + texture(plates, uy * vec2(0.17, 0.41)).b * w.y + texture(plates, uz * 0.31).b * w.z;
	vec2 nx = texture(plates_n, ux).xy * 2.0 - 1.0, ny = texture(plates_n, uy).xy * 2.0 - 1.0, nz = texture(plates_n, uz).xy * 2.0 - 1.0;
	vec3 bump = vec3(-ny.y, 0.0, ny.x) * w.y;
	bump += upright > 0.5 ? vec3(0.0, -nx.x, -nx.y) * w.x + vec3(-nz.y, -nz.x, 0.0) * w.z : vec3(0.0, nx.y, nx.x) * w.x + vec3(nz.x, nz.y, 0.0) * w.z;
	NORMAL = normalize(to_view * normalize(n + bump * 0.9));
	float tone = ((d.r - 0.5) * 1.35 + (big - 0.5) * 0.8) * contrast;
	float groove = clamp((0.5 - d.g) * 2.4, 0.0, 1.0);
	float lip = clamp((d.g - 0.53) * 5.0, 0.0, 1.0);
	float soot = smoothstep(0.50, 0.95, stain);
	vec3 col = base.rgb * (1.0 + tone * mix(1.0, 0.75, painted));
	// Paint that has gone from the edges of its plates.
	float chip = painted * smoothstep(0.55, 0.85, lip * 0.7 + (d.b - 0.5) * 1.5 + (stain - 0.5));
	col = mix(col, vec3(0.34, 0.345, 0.36) * (1.0 + tone), chip * 0.8);
	col = mix(col, col * vec3(1.18, 1.17, 1.15), lip * (1.0 - painted) * 0.6);
	col *= 1.0 - groove * 0.62;
	col = mix(col, col * vec3(0.55, 0.535, 0.52), soot * 0.6);
	float bell = step(sp.z, bell_z) * smoothstep(-0.75, -0.95, n.z) * (1.0 - painted);
	col = mix(col, vec3(0.035, 0.04, 0.05) * (1.0 + tone), bell);
	ALBEDO = col;
	ROUGHNESS = clamp(rough + (d.b - 0.5) * 0.5 + soot * 0.15, 0.25, 0.95);
	METALLIC = metal;
	SPECULAR = 0.45;
	if (glass > 0.5) {
		// Panes between mullions, some brighter than others, darker to the top.
		float along = abs(n.x) > 0.6 ? sp.z : sp.x;
		vec2 g = vec2(along, sp.y) / pane_size;
		vec2 gf = abs(fract(g) - 0.5);
		vec2 gp = fwidth(g);
		float pane = smoothstep(0.455 + gp.x, 0.455 - gp.x, gf.x) * smoothstep(0.47 + gp.y, 0.47 - gp.y, gf.y);
		float h = hash(floor(g) + 2.0);
		ALBEDO = mix(vec3(0.06, 0.065, 0.075), vec3(0.015, 0.018, 0.025), pane);
		ROUGHNESS = mix(0.5, 0.08, pane);
		METALLIC = 0.0;
		SPECULAR = 0.8;
		NORMAL = normalize(to_view * n);
		EMISSION = mix(vec3(1.0, 0.70, 0.40), vec3(1.0, 0.86, 0.66), h) * pane * (0.35 + 0.65 * h) * mix(1.0, 0.55, fract(g.y)) * 0.8;
	}
	// Lit windows: short rows on the decks of her sides.
	if (windows > 0.0) {
		vec2 q = vec2(sp.z / 1.5, (sp.y + 200.0) / 2.9);
		vec2 cell = floor(q);
		vec2 f = fract(q);
		vec2 grp = vec2(floor(cell.x / 7.0), cell.y);
		float on = step(0.80, hash(grp)) * step(0.22, hash(cell + 3.7));
		vec2 px2 = fwidth(q);
		float far = clamp(max(px2.x, px2.y) * 1.4, 0.0, 1.0);
		vec2 e = max(px2, vec2(0.02));
		float box = smoothstep(0.30 - e.x, 0.30 + e.x, f.x) * smoothstep(0.70 + e.x, 0.70 - e.x, f.x) * smoothstep(0.40 - e.y, 0.40 + e.y, f.y) * smoothstep(0.56 + e.y, 0.56 - e.y, f.y);
		float lit = mix(box, 0.10, far) * on * w.x * windows;
		ALBEDO = mix(ALBEDO, vec3(0.02), lit);
		EMISSION = mix(vec3(1.0, 0.78, 0.5), vec3(0.75, 0.88, 1.0), step(0.7, hash(grp + 9.0))) * lit * 1.5;
	}
}
"

static var _shader: Shader
static var _mats := {}


## Lay the plating on a freshly loaded model. `file` is its file's name.
static func dress(model: Node3D, file: String) -> void:
	var o: Dictionary = SHIPS.get(file, {})
	if o.is_empty() or model == null or not ResourceLoader.exists(PLATES):
		return
	if _shader == null:
		_shader = Shader.new()
		_shader.code = SHADER
	var b := Models.bounds(model, Transform3D.IDENTITY)
	var k: float = float(o.metres) / maxf(b.size.z, 0.0001)
	var root := Transform3D(Basis.from_scale(Vector3.ONE * k), -b.get_center() * k)
	for mi in model.find_children("*", "MeshInstance3D", true, false):
		var xf := root * _to_root(mi, model)
		for i in mi.mesh.get_surface_count():
			var m := mi.get_active_material(i) as BaseMaterial3D
			if m == null:
				continue
			var what := m.resource_name.to_lower()
			var key := "%s/%s/%d" % [file, mi.name, i]
			if not _mats.has(key):
				var c: Color = m.albedo_color
				var sm := ShaderMaterial.new()
				sm.shader = _shader
				var lit := float(o.get("lamps", {}).get(what, 0.0))
				if lit > 0.0:
					_mats[key] = RoomDressing._emit(c, lit)
					mi.set_surface_override_material(i, _mats[key])
					continue
				var pane: bool = what in o.get("glass", [])
				var red := c.r > c.g * 2.0 and not pane
				if what in o.get("engine", []):
					c = Color(0.03, 0.035, 0.045)
				elif red:
					c = Color(0.62, 0.125, 0.085)
				elif c.r > 0.6:
					c = Color(0.70, 0.70, 0.695)
				sm.set_shader_parameter("base", c)
				sm.set_shader_parameter("to_ship", Projection(xf))
				sm.set_shader_parameter("plates", load(PLATES))
				sm.set_shader_parameter("plates_n", load(PLATES_N))
				sm.set_shader_parameter("painted", 1.0 if red else 0.0)
				sm.set_shader_parameter("windows", float(o.get("windows", 0.0)) if not red and not pane and not what in o.get("engine", []) else 0.0)
				sm.set_shader_parameter("glass", 1.0 if pane else 0.0)
				sm.set_shader_parameter("tile", float(o.get("tile", 32.0)))
				sm.set_shader_parameter("upright", 1.0 if o.get("upright", false) else 0.0)
				sm.set_shader_parameter("pane_size", o.get("pane", Vector2(1.9, 3.0)))
				sm.set_shader_parameter("bell_z", float(o.get("bell", -9999.0)))
				_mats[key] = sm
			mi.set_surface_override_material(i, _mats[key])


## Whether a ship wears it (then nobody need draw plates over her).
static func on(ship: Node3D) -> bool:
	for mi: MeshInstance3D in ship.find_children("*", "MeshInstance3D", true, false):
		for i in mi.get_surface_override_material_count():
			var m := mi.get_surface_override_material(i) as ShaderMaterial
			if m != null and m.shader == _shader:
				return true
	return false


## The same plating for a room's bare slabs. tile = how many metres the sheet
## covers (small = small plates).
static func room(col: Color, tile := 14.0, rough := 0.62, contrast := 1.0, metal := 0.2, upright := false) -> Material:
	if not ResourceLoader.exists(PLATES):
		return Models.mat(col, metal, rough)
	var key := "room %s %.1f %.2f %.2f %.2f %s" % [col.to_html(), tile, rough, contrast, metal, upright]
	if not _mats.has(key):
		if _shader == null:
			_shader = Shader.new()
			_shader.code = SHADER
		var sm := ShaderMaterial.new()
		sm.shader = _shader
		sm.set_shader_parameter("base", col)
		sm.set_shader_parameter("plates", load(PLATES))
		sm.set_shader_parameter("plates_n", load(PLATES_N))
		sm.set_shader_parameter("tile", tile)
		sm.set_shader_parameter("rough", rough)
		sm.set_shader_parameter("metal", metal)
		sm.set_shader_parameter("contrast", contrast)
		sm.set_shader_parameter("world", 1.0)
		sm.set_shader_parameter("upright", 1.0 if upright else 0.0)
		_mats[key] = sm
	return _mats[key]


static func _to_root(n: Node3D, top: Node3D) -> Transform3D:
	var xf := Transform3D.IDENTITY
	var at: Node = n
	while at != null and at is Node3D:
		xf = (at as Node3D).transform * xf
		if at == top:
			break
		at = at.get_parent()
	return xf
