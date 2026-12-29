class_name StarFighter
extends Node3D
## Your V-19 Torrent, true to size (1 unit = 1 m), nose along -Z, the middle
## of her engines at y 0. The wings turn round the engines, the lower fin drops
## and swings to starboard, the canopy tips forward. Model: AirStudios, cut and
## fitted out by us (tools/fighter/).

const MODEL := "res://assets/models/fighter/v19.glb"
const BACK := "res://assets/models/fighter/v19_back.glb"      # the wall behind the seat (tools/fighter/back.py)
const DIR := "res://assets/models/fighter/v19_"
const FIRE := Color(0.62, 0.82, 1.0)

## Where her shots leave: the two wing tips, and the two torpedo bays below.
const MUZZLES := [Vector3(5.77, -4.68, -4.62), Vector3(-5.52, -4.84, -4.62)]
const TUBES := [Vector3(1.32, -0.62, -0.5), Vector3(-1.32, -0.62, -0.5)]
const NOZZLES := [Vector3(2.405, -0.03, 3.14), Vector3(-2.36, -0.03, 3.14)]
## The pilot's hips on the seat, and his eyes.
const SEAT := Vector3(0, -0.10, -0.12)
const EYES := Vector3(0, 0.86, -0.18)
## The top of the wing root beside the cockpit, where a man stands to get in.
const DECK_Y := 0.40

const HULL := "
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx, cull_disabled;
uniform sampler2D skin : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D orm : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D bumps : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D painted : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D scuffs : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 coat : source_color = vec3(0.42, 0.045, 0.04);   // her painted panels
uniform float recoat = 0.0;            // 0 = as she left the yard, 1 = in the coat
uniform float hurt = 0.0;              // 0 whole, 1 shot to pieces
uniform float fresh = 1.0;             // the holes still glow
uniform float flash = 0.0;             // the shield, for a blink
varying vec3 at;
varying vec3 way;
void vertex() { at = VERTEX; way = NORMAL; }
float h3(vec3 p) { p = fract(p * 0.3183099 + 0.1); p *= 17.0; return fract(p.x * p.y * p.z * (p.x + p.y + p.z)); }
float n3(vec3 x) {
	vec3 i = floor(x); vec3 f = fract(x); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h3(i), h3(i + vec3(1,0,0)), f.x), mix(h3(i + vec3(0,1,0)), h3(i + vec3(1,1,0)), f.x), f.y),
		mix(mix(h3(i + vec3(0,0,1)), h3(i + vec3(1,0,1)), f.x), mix(h3(i + vec3(0,1,1)), h3(i + vec3(1,1,1)), f.x), f.y), f.z);
}
// The hits near here, one to a cell and only in so many of them: soot, bare
// metal, how deep.
vec3 shots(vec3 g, float many) {
	vec3 out_ = vec3(0.0);
	vec3 base = floor(g - 0.5);
	for (int i = 0; i < 8; i++) {
		vec3 cell = base + vec3(float(i & 1), float((i >> 1) & 1), float((i >> 2) & 1));
		if (h3(cell + 0.37) > many) continue;
		vec3 d = g - cell - 0.25 - 0.5 * vec3(h3(cell + 11.1), h3(cell + 23.3), h3(cell + 37.7));
		float size = mix(0.15, 0.36, h3(cell + 51.9));
		vec3 e = d;
		e.z *= d.z > 0.0 ? 0.5 : 1.2;
		float t = length(d) / (size * 0.36);
		out_ = max(out_, vec3(smoothstep(1.0, 0.2, length(e) / size), smoothstep(1.0, 0.82, t), smoothstep(0.85, 0.3, t)));
	}
	return out_;
}
void fragment() {
	vec3 c = texture(skin, UV).rgb;
	vec3 m = texture(orm, UV).rgb;
	// Fine scuffs, so she holds up from an arm's length away.
	vec3 w = abs(way); w = pow(w, vec3(6.0)); w /= (w.x + w.y + w.z);
	float s = texture(scuffs, at.zy * 0.55).r * w.x + texture(scuffs, at.xz * 0.55).r * w.y + texture(scuffs, at.xy * 0.55).r * w.z;
	if (recoat > 0.0) {
		// Her red panels, clean or gone maroon with dust (tools/fighter/coatmask.py).
		float dust = clamp((min(c.g, c.b) - 0.01) * 2.2, 0.0, 0.5);
		vec3 paint = mix(coat * clamp(0.35 + c.r * 4.2, 0.0, 1.25), vec3(dot(c, vec3(0.3, 0.59, 0.11)) * 2.0), dust);
		c = mix(c, paint, texture(painted, UV).r * recoat);
	}
	c *= mix(0.86, 1.07, s);
	float ro = clamp(m.g * 0.92 - 0.06 + (0.5 - s) * 0.22, 0.24, 0.95);
	float me = m.b * 0.42;
	if (hurt > 0.001) {
		// Where bolts came in: soot blown aft, torn to bare metal in the middle.
		vec3 wob = vec3(n3(at * 6.0), n3(at * 6.0 + 7.3), n3(at * 6.0 + 13.9)) - 0.5;
		vec3 big = shots((at + wob * 0.24) / 1.25, hurt * 1.3);
		vec3 small = shots((at + wob * 0.12) / 0.56 + 31.7, hurt * 1.1);
		float grain = 0.72 + 0.56 * n3(at * 17.0);
		float soot = clamp(max(big.x, small.x * 0.8) * grain, 0.0, 1.0);
		float torn = max(big.y, small.y);
		float deep = max(big.z, small.z);
		float grime = smoothstep(0.38, 0.85, n3(at * 0.9) * 0.65 + n3(at * 3.7) * 0.35) * hurt * 0.55;
		c = mix(c, c * vec3(0.42, 0.39, 0.36), grime);
		c = mix(c, vec3(0.016, 0.015, 0.014), soot * 0.94);
		c = mix(c, mix(vec3(0.20, 0.19, 0.18) * (0.55 + 0.9 * s), vec3(0.008), deep), torn);
		ro = mix(mix(ro, 0.95, max(soot, grime * 0.6)), 0.48, torn * (1.0 - deep));
		me = mix(me * (1.0 - soot), 0.65, torn * (1.0 - deep));
		// (what still glows in there, till it has gone cold)
		EMISSION = vec3(1.0, 0.25, 0.04) * torn * smoothstep(0.15, 0.75, deep) * n3(at * 21.0 + vec3(0.0, TIME * 0.5, 0.0)) * fresh * 3.2;
	}
	float rim = pow(1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), 2.0);
	EMISSION += vec3(0.35, 0.7, 1.0) * flash * (0.12 + rim * 1.3);
	ALBEDO = c;
	AO = m.r; AO_LIGHT_AFFECT = 0.35;
	ROUGHNESS = ro; METALLIC = me; SPECULAR = 0.45;
	NORMAL_MAP = texture(bumps, UV).rgb; NORMAL_MAP_DEPTH = 1.0;
}
"
const GLASS := "
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, specular_schlick_ggx, shadows_disabled;
uniform vec4 tint : source_color = vec4(0.62, 0.30, 0.07, 1.0);
uniform float inside = 0.0;            // looked through by the pilot himself
void fragment() {
	vec3 n = normalize(FRONT_FACING ? NORMAL : -NORMAL);
	float rim = pow(1.0 - clamp(abs(dot(n, normalize(VIEW))), 0.0, 1.0), 2.4);
	ALBEDO = tint.rgb * mix(0.55, 1.0, rim);
	ALPHA = mix(mix(0.20, 0.62, rim), 0.05, inside);
	ROUGHNESS = 0.07; METALLIC = 0.0; SPECULAR = 0.8;
}
"

## Her two screens: what is round her on the left (you in the middle, up is
## ahead), how she is on the right.
const SCREENS := "
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
uniform bool radar = true;
uniform vec4 seen[12];                 // where (-1 to 1), 1 a droid 2 a friend 3 home, how far over or under
uniform float shield = 1.0;
uniform float hull = 1.0;
uniform float heat = 0.0;
uniform float boost = 1.0;
uniform float on = 1.0;
float ring(float r, float at, float w) { return smoothstep(w, w * 0.35, abs(r - at)); }
float box(vec2 p, vec2 b) { vec2 d = abs(p) - b; return length(max(d, 0.0)) + min(max(d.x, d.y), 0.0); }
float ink(float d) { return smoothstep(0.02, -0.005, d); }
void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	p.x *= 1.30;
	p.y = -p.y;
	vec3 blue = vec3(0.35, 0.78, 1.0);
	vec3 c = vec3(0.012, 0.055, 0.085);
	float r = length(p);
	float a = atan(p.y, p.x);
	if (radar) {
		c += blue * (ring(r, 0.90, 0.025) * 0.9 + ring(r, 0.60, 0.014) * 0.30 + ring(r, 0.30, 0.014) * 0.30);
		c += blue * 0.20 * (smoothstep(0.012, 0.0, abs(p.x)) + smoothstep(0.012, 0.0, abs(p.y))) * step(r, 0.9);
		float sweep = fract((a + TIME * 1.7) / 6.2831853);
		c += blue * 0.30 * pow(sweep, 6.0) * step(r, 0.9);
		c += blue * ink(box(p - vec2(0.0, 0.01), vec2(0.02, 0.06)));
		for (int i = 0; i < 12; i++) {
			if (seen[i].z < 0.5) continue;
			vec2 q = p - seen[i].xy * 0.88;
			vec3 k = seen[i].z < 1.5 ? vec3(1.0, 0.24, 0.14) : (seen[i].z < 2.5 ? vec3(0.45, 0.85, 1.0) : vec3(1.0, 0.78, 0.35));
			float d = seen[i].z < 2.5 ? length(q) - 0.05 : box(q, vec2(0.05));
			c = mix(c, k, ink(d));
			c = mix(c, k, 0.7 * ink(box(q - vec2(0.0, seen[i].w * 0.07), vec2(0.008, abs(seen[i].w) * 0.07))));
		}
	} else {
		// She from above, her shields round her.
		vec2 s = p + vec2(0.45, 0.0);
		vec3 h = hull > 0.35 ? vec3(0.49, 0.94, 0.66) : vec3(1.0, 0.30, 0.2);
		float d = min(box(s, vec2(0.07, 0.34)), min(box(vec2(abs(s.x) - 0.17, s.y + 0.04), vec2(0.045, 0.28)), box(s + vec2(0.0, 0.05), vec2(0.17, 0.10))));
		c = mix(c, h * (0.55 + 0.45 * step(fract(s.y * 14.0), 0.8)), ink(d) * 0.9);
		float q = length(s * vec2(1.0, 0.92));
		float turn = fract((atan(s.x, s.y) + 3.14159265) / 6.2831853);
		c += blue * ring(q, 0.62, 0.05) * (turn < shield ? 1.0 : 0.13) * step(0.12, fract(turn * 20.0));
		// two bars: guns, boost
		for (int i = 0; i < 2; i++) {
			vec2 b = p - vec2(0.62 + float(i) * 0.36, 0.0);
			float k = i == 0 ? heat : boost;
			vec3 col = i == 0 ? mix(blue, vec3(1.0, 0.3, 0.15), smoothstep(0.55, 0.9, heat)) : vec3(1.0, 0.78, 0.35);
			float inside = ink(box(b, vec2(0.10, 0.62)));
			float lit = step(b.y, -0.62 + 1.24 * k) * step(0.16, fract((b.y + 0.62) * 9.0));
			c = mix(c, col * mix(0.14, 1.0, lit), inside * step(0.16, fract((b.y + 0.62) * 9.0)));
		}
	}
	c *= 0.90 + 0.10 * sin(UV.y * 260.0);
	c += blue * 0.05 * smoothstep(0.9, 1.0, max(abs(UV.x - 0.5), abs(UV.y - 0.5)) * 2.0);
	ALBEDO = c * on;
}
"

var dash: Array = []     # her two screens' looks, once somebody has sat down in her (screens())
var body: Node3D
var canopy: Node3D
var stick: Node3D
var throttle: Node3D
var hull_mats: Array = []
var glass_mat: ShaderMaterial
const FLAME := "
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled, skip_vertex_transform;
// What burns behind a nozzle: a flat flame along +Z that always has its broad
// side to you. The harder she burns, the longer it gets.
uniform vec4 col : source_color = vec4(0.5, 0.75, 1.0, 1.0);
uniform float power = 1.0;
uniform float stretch = 1.0;
uniform float seed = 0.0;
varying float long_;
varying float seen;
void vertex() {
	long_ = (0.25 + 1.35 * pow(max(power, 0.0), 1.6)) * stretch;
	long_ *= 1.0 + 0.035 * sin(TIME * 47.0 + seed * 5.0) + 0.025 * sin(TIME * 71.0 + seed * 9.0);
	vec3 way = (MODEL_MATRIX * vec4(0.0, 0.0, 1.0, 0.0)).xyz;
	vec3 p = MODEL_MATRIX[3].xyz + way * (long_ * UV.y - 0.04);
	vec3 eye = CAMERA_POSITION_WORLD - p;
	vec3 side = cross(way, eye) + vec3(0.00001);
	seen = clamp(length(side) / (length(way) * length(eye)) * 3.4, 0.0, 1.0);
	p += normalize(side) * (UV.x - 0.5) * 0.92 * length(way);
	VERTEX = (VIEW_MATRIX * vec4(p, 1.0)).xyz;
}
void fragment() {
	float x = abs(UV.x * 2.0 - 1.0);
	float y = UV.y;
	float w = mix(0.50, 0.12, pow(y, 0.65));
	float left = 1.0 - y;
	float glow = exp(-pow(x / w, 2.0) * 2.0) * pow(left, 1.5);
	float core = exp(-pow(x / (w * 0.45), 2.0) * 2.2) * pow(left, 3.2);
	float beat = 1.0 + 0.13 * sin(y * long_ * 8.0 - TIME * 38.0 + seed) * smoothstep(0.0, 0.15, y);
	ALBEDO = (col.rgb * glow * 0.75 + mix(col.rgb, vec3(1.0), 0.75) * core * 0.85) * beat * min(power, 1.5) * (0.25 + 0.75 * seen);
}
"

var jets: Array = []
var fold := 0.0          # 0 = flying, 1 = folded
var fin_in := 0.0        # the fin: 0 = down, 1 = tucked under a wing
var fin_side := 1.0      # ... the starboard one (1), or the port one (-1)
var open := 0.0          # the canopy
var power := 0.0
var stretch := 1.0       # how long her flames are drawn: longer in flight, where you look along them
var _parts := {}
var _rest := {}
var _glow: OmniLight3D

static var _kept := {}


func _init(lights := true) -> void:
	body = (_file(MODEL) as PackedScene).instantiate()
	add_child(body)
	body.add_child((_file(BACK) as PackedScene).instantiate())
	for n in ["WingR", "WingL", "Fin", "Canopy", "Stick", "Throttle"]:
		_parts[n] = body.find_child(n, true, false)
		_rest[n] = (_parts[n] as Node3D).transform
	canopy = _parts.Canopy
	stick = _parts.Stick
	throttle = _parts.Throttle
	_paint()
	for i in NOZZLES.size():
		var e := CineKit.engine(NOZZLES[i], 0.225, FIRE, i * 1.7)
		add_child(e)
		var flame := e.get_child(1) as MeshInstance3D   # (a cone fades out seen from behind, and that's where you are)
		flame.mesh = CineKit.quad()
		flame.transform = Transform3D.IDENTITY
		flame.custom_aabb = AABB(Vector3(-1, -1, -0.5), Vector3(2, 2, 14))
		flame.material_override = CineKit.shader_mat(FLAME, {"col": FIRE, "seed": i * 1.7})
		jets.append(e)
	if lights:
		_glow = OmniLight3D.new()
		_glow.light_color = Color(0.55, 0.75, 1.0)
		_glow.omni_range = 9.0
		_glow.position = Vector3(0, 0.1, 4.6)
		_glow.light_energy = 0.0
		add_child(_glow)
	burn(0.0)


static func _file(p: String) -> Resource:
	if not _kept.has(p):
		_kept[p] = load(p)
	return _kept[p]


## Every file she is made of, for reading ahead of time.
static func files() -> Array:
	var out := [MODEL, BACK, LiveSet.SCUFFED]
	for k in ["hull", "fin", "ear"]:
		for t in ["", "_orm", "_n"]:
			out.append(DIR + k + t + ".jpg")
	return out


func _paint() -> void:
	var flat := {
		"steel": LiveSet.worn(Color("33363b"), 0.6, 0.6, 0.45, 0.6, 0.0, true), "steel2": LiveSet.worn(Color("3c4046"), 0.6, 0.8, 0.55, 0.5, 0.0, true),
		"tub": LiveSet.worn(Color("14161a"), 0.6, 0.5, 0.75, 0.1, 0.0, true), "trim": LiveSet.worn(Color("3a3c40"), 0.5, 0.7, 0.55, 0.3, 0.0, true),
		"bulkhead": LiveSet.worn(Color("55504a"), 0.6, 0.75, 0.6, 0.25, 0.0, true),
		"leather": LiveSet.worn(Color("3a1712"), 0.6, 0.7, 0.8, 0.0, 0.0, true),
		"lit_amber": Models.glow(Color(1.0, 0.55, 0.14), 1.5), "lit_green": Models.glow(Color(0.35, 1.0, 0.6), 1.2),
		"lit_red": Models.glow(Color(1.0, 0.16, 0.08), 1.5), "screen": Models.glow(Color(0.12, 0.42, 0.62), 0.9), "gunsight": Models.glow(Color(0.9, 0.12, 0.06), 0.8),
	}
	for k in ["hull", "fin", "ear"]:
		var m := CineKit.shader_mat(HULL, {"skin": _file(DIR + k + ".jpg"), "orm": _file(DIR + k + "_orm.jpg"), "bumps": _file(DIR + k + "_n.jpg"), "painted": _file(DIR + k + "_coat.png"), "scuffs": _file(LiveSet.SCUFFED)})
		hull_mats.append(m)
		flat["hull" if k == "hull" else "hull_" + k] = m
	glass_mat = CineKit.shader_mat(GLASS)
	glass_mat.render_priority = 1
	flat["glass"] = glass_mat
	for g in body.find_children("*", "MeshInstance3D", true, false):
		for i in g.mesh.get_surface_count():
			var was: Material = g.mesh.surface_get_material(i)
			var n: String = was.resource_name if was else ""
			g.set_surface_override_material(i, flat.get(n, flat.steel))


## Wings and fin: 0 = as she flies, 1 = folded for the hangar. The fin may
## run on a clock of its own.
func set_fold(k: float, fin := -1.0) -> void:
	fold = k
	fin_in = k if fin < 0.0 else fin
	_parts.WingR.transform = (_rest.WingR as Transform3D) * Transform3D(Basis(Vector3.BACK, deg_to_rad(147.6) * fold), Vector3.ZERO)
	_parts.WingL.transform = (_rest.WingL as Transform3D) * Transform3D(Basis(Vector3.BACK, deg_to_rad(-150.1) * fold), Vector3.ZERO)
	# It drops clear of the slot first, then swings.
	var drop := smoothstep(0.0, 0.25, fin_in) * 0.36
	var turn := clampf((fin_in - 0.18) / 0.82, 0.0, 1.0)
	var r: Transform3D = _rest.Fin
	_parts.Fin.transform = Transform3D(Basis(Vector3.BACK, deg_to_rad(90.0) * fin_side * turn), r.origin + Vector3(0, -drop, 0))


func set_canopy(k: float) -> void:
	open = k
	canopy.transform = (_rest.Canopy as Transform3D) * Transform3D(Basis(Vector3.RIGHT, deg_to_rad(-64.0) * k), Vector3.ZERO)


## The engines: 0 cold, 1 cruising, 2 boost.
func burn(p: float) -> void:
	power = p
	for e in jets:
		e.visible = p > 0.004
		for part in e.get_children():
			var m := (part as MeshInstance3D).material_override as ShaderMaterial
			if m:
				m.set_shader_parameter("power", p)
				m.set_shader_parameter("stretch", stretch)
	if _glow:
		_glow.light_energy = p * 1.7
		_glow.visible = p > 0.01


## How badly she is hit, 0 to 1, and how hot the holes still are.
func set_hurt(k: float, fresh := 1.0) -> void:
	for m in hull_mats:
		m.set_shader_parameter("hurt", k)
		m.set_shader_parameter("fresh", fresh)


func set_flash(k: float) -> void:
	for m in hull_mats:
		m.set_shader_parameter("flash", k)


## Her painted panels in another colour (null = as she left the yard).
func set_coat(col: Variant) -> void:
	for m in hull_mats:
		m.set_shader_parameter("recoat", 0.0 if col == null else 1.0)
		if col != null:
			m.set_shader_parameter("coat", col)


## Stick and throttle follow the hands: pitch, roll and speed, each -1 to 1.
func hands(pitch: float, roll: float, speed: float) -> void:
	stick.transform = (_rest.Stick as Transform3D) * Transform3D(Basis.from_euler(Vector3(pitch * 0.22, 0, -roll * 0.24)), Vector3.ZERO)
	throttle.transform = (_rest.Throttle as Transform3D) * Transform3D(Basis(Vector3.RIGHT, -speed * 0.45), Vector3.ZERO)


## The two screens come on. Only for the ship you sit in: nobody sees them from
## outside.
func screens() -> void:
	for g in body.find_children("*", "MeshInstance3D", true, false):
		for i in g.mesh.get_surface_count():
			var was: Material = g.mesh.surface_get_material(i)
			if was != null and was.resource_name == "screen":
				g.set_surface_override_material(i, Models.glow(Color(0.004, 0.02, 0.03), 0.2))
	for x in [-1.0, 1.0]:
		var q := QuadMesh.new()
		q.size = Vector2(0.172, 0.126)
		var g := MeshInstance3D.new()
		g.mesh = q
		var m := CineKit.shader_mat(SCREENS, {"radar": x < 0.0})
		g.material_override = m
		add_child(g)
		g.position = Vector3(0.2555 * x, 0.4085, -0.9765)
		g.rotation.x = deg_to_rad(-42.2)
		dash.append(m)


## Seen from the pilot's own seat: clear glass.
func from_inside(yes: bool) -> void:
	glass_mat.set_shader_parameter("inside", 1.0 if yes else 0.0)
