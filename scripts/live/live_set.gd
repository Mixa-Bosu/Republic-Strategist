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
const GRIME := "res://assets/ground/dirty_concrete_albedo.jpg"      # a photograph of a dirty concrete floor: for stone, mud, tyres
const SCUFFED := "res://assets/ship/worn_metal.png"                 # sprayed plate, years old (tools/worn_metal.py)
const KIT_WORN := "res://assets/models/hallway_worn.glb"            # the hallway kit in pressed plate, riveted ...
const KIT_PAINT := "res://assets/ship/hallway_worn.png"             # ... and its paint (both: tools/kit_worn.py)

## Painted metal that has been aboard a warship for years: soft stains, grime
## that has run down it, long scratches, chips down to the steel, and a skin
## that catches the lamps. It lies on a thing from three sides, so nothing needs
## an unwrapping of its own, and it is darker towards the deck.
const PAINTED := "
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform vec3 col = vec3(0.5);
uniform sampler2D own : source_color, filter_linear_mipmap_anisotropic, hint_default_white;
uniform sampler2D scuffed : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float size = 2.6;
uniform float dirt = 0.9;
uniform float rough = 0.62;
uniform float metal = 0.2;
uniform float foot = 0.5;
uniform float hard = 1.0;             // 0 = cloth, leather, paper: it stains, but there's no steel under it
uniform float along = 0.0;            // 1 = the paint lies on the thing itself, for what moves
varying vec3 wp;
varying vec3 wn;
varying vec3 there;
varying float high;
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize(mat3(MODEL_MATRIX) * NORMAL);
	there = wp;
	high = wp.y;
	if (along > 0.5) {
		wp = VERTEX;
		wn = NORMAL;
	}
}
void fragment() {
	vec3 n = normalize(wn);
	vec3 w = pow(abs(n), vec3(8.0));
	w /= w.x + w.y + w.z;
	// (a scratch is as long as a scratch is, however large the wall)
	vec3 p = wp / clamp(size, 0.45, 1.9);
	vec4 a = texture(scuffed, vec2(p.z, -p.y));
	vec4 b = texture(scuffed, p.xz);
	vec4 c = texture(scuffed, vec2(p.x, -p.y));
	vec4 s = a * w.x + b * w.y + c * w.z;
	p = wp / (max(size, 1.1) * 2.6) + 0.31;
	float big = texture(scuffed, vec2(p.z, -p.y)).b * w.x + texture(scuffed, p.xz).b * w.y + texture(scuffed, vec2(p.x, -p.y)).b * w.z - 0.5;
	float k = 1.0 + dirt * ((s.b - 0.5) * 1.9 + big * 2.6);
	k *= mix(1.0 - foot, 1.0, smoothstep(0.0, 0.9, high));
	// (more of them where the paint is thin already)
	float gone = clamp(s.a * (0.6 + big * 5.0) * 1.4, 0.0, 1.0) * dirt * hard;
	// Every edge gets knocked: where the plate turns within a finger's width
	// (and outwards) the paint is gone in places, and grime sits beside it.
	vec3 nx = dFdx(n), ny = dFdy(n), px = dFdx(there), py = dFdy(there);
	float turn = sqrt((dot(nx, nx) + dot(ny, ny)) / max(dot(px, px) + dot(py, py), 1e-9)) * step(0.0, dot(nx, px) + dot(ny, py));
	float rub = smoothstep(9.0, 22.0, turn) * smoothstep(0.40, 0.62, 0.5 + (s.b - 0.5) * 2.6 + big * 2.4 + s.a * 0.3) * min(dirt * 1.5, 1.0) * hard;
	gone = max(gone, rub);
	vec4 o = texture(own, UV);
	gone = max(gone, (1.0 - o.a) * (0.5 + 0.5 * s.b));
	vec3 paint = col * o.rgb * clamp(k, 0.15, 1.5);
	// (steel in the middle of a chip, the dark edge of the paint round it)
	float pale = clamp(max(col.r, max(col.g, col.b)) * 1.15, 0.2, 0.56);
	vec3 bare = mix(vec3(1.0, 1.02, 1.05) * pale * mix(0.55, 1.12, smoothstep(0.3, 0.75, gone)), o.rgb * 0.8, step(o.a, 0.98)) * (0.5 + 0.5 * k);
	ALBEDO = mix(paint, bare, smoothstep(0.0, 0.7, gone) * 0.9);
	ROUGHNESS = clamp(rough + (0.5 - s.b) * 1.1 * hard - big * 0.9 * hard - gone * 0.16, 0.2, 1.0);
	METALLIC = mix(metal, 0.6, gone * 0.7);
	SPECULAR = 0.5;
	vec3 lean = vec3(0.0, a.y - 0.5, a.x - 0.5) * w.x + vec3(b.x - 0.5, 0.0, 0.5 - b.y) * w.y + vec3(c.xy - 0.5, 0.0) * w.z;
	lean *= 1.7 * hard * min(dirt * 1.6, 1.0);
	if (along > 0.5) {
		lean = mat3(MODEL_MATRIX) * lean;
	}
	NORMAL = normalize(NORMAL + mat3(VIEW_MATRIX) * lean);
}
"

const WORN := "
shader_type spatial;
// Stone, plaster and mud: a dirty floor's own photograph, laid on the same way.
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
// A bulb or a tube, brightest where it faces you: what is flat shines evenly.
uniform vec3 glow = vec3(1.0);
uniform float power = 1.0;
varying vec3 bend;
void vertex() { bend = NORMAL; }
void fragment() {
	float round_ = clamp(length(fwidth(bend)) * 400.0, 0.0, 1.0);
	float f = pow(clamp(dot(normalize(NORMAL), VIEW), 0.0, 1.0), 1.6);
	vec3 c = mix(glow, mix(glow * (0.42 + 0.68 * f), vec3(1.0), 0.35 * f * f), round_);
	ALBEDO = c * power + vec3(0.02, 0.022, 0.026);
}
"

const SCREEN := "
shader_type spatial;
render_mode unshaded;
// A terminal's screen: a heading, lines of small writing nobody can read that
// move up now and then, and beside them a trace that runs and a column of bars.
uniform vec3 col = vec3(0.35, 0.75, 1.0);
uniform float seed = 0.0;
float h(vec2 p) { return fract(sin(dot(p, vec2(12.99, 78.23)) + seed) * 43758.5453); }
float box(vec2 p, vec2 a, vec2 b) {
	vec2 w = max(fwidth(p), vec2(0.0001));
	vec2 s = smoothstep(a - w, a + w, p) * (1.0 - smoothstep(b - w, b + w, p));
	return s.x * s.y;
}
float writing(vec2 u, vec2 n) {
	// letters of three by five dots, in words; too far off to tell apart they're a grey line
	vec2 g = u * n;
	vec2 c = floor(g);
	vec2 f = fract(g);
	float long_ = 0.3 + 0.65 * h(vec2(3.0, c.y));
	float word = step(0.2, h(vec2(floor(c.x * 0.37 + c.y * 1.7), c.y))) * step(c.x / n.x, long_) * step(0.12, h(vec2(9.0, c.y)));
	vec2 dots = floor(f * vec2(4.0, 7.0));
	float in_ = step(dots.x, 2.5) * step(0.5, dots.y) * step(dots.y, 5.5);
	float ink = step(0.42, h(c * 7.0 + dots)) * in_;
	float far = clamp(max(fwidth(g.x) * 4.0, fwidth(g.y) * 7.0) - 0.7, 0.0, 1.0);
	float line = smoothstep(0.1, 0.25, f.y) * smoothstep(0.88, 0.72, f.y);
	return word * mix(ink, line * 0.42, far);
}
void fragment() {
	vec2 u = UV;
	float on = box(u, vec2(0.03, 0.05), vec2(0.40, 0.115)) * 0.75 + box(u, vec2(0.86, 0.05), vec2(0.97, 0.115)) * 0.45;
	on += box(u, vec2(0.03, 0.150), vec2(0.97, 0.156)) * 0.5;
	vec2 t = (u - vec2(0.03, 0.19)) / vec2(0.57, 0.76);
	if (t.x > 0.0 && t.x < 1.0 && t.y > 0.0 && t.y < 1.0) {
		on += writing(t + vec2(0.0, floor(TIME * 0.8) / 13.0), vec2(30.0, 13.0)) * 0.95;
	}
	vec2 q = (u - vec2(0.65, 0.20)) / vec2(0.32, 0.36);
	if (q.x > 0.0 && q.x < 1.0 && q.y > 0.0 && q.y < 1.0) {
		float x = q.x * 5.5 + floor(TIME * 6.0) * 0.12;
		float y = 0.5 + 0.22 * sin(x * 1.3 + seed) * sin(x * 0.7) + 0.10 * sin(x * 4.1);
		float w = max(fwidth(q.y) * 1.1, 0.018);
		vec2 net = abs(fract(q * vec2(6.0, 4.0)) - 0.5);
		on += smoothstep(w * 2.0, w * 0.6, abs(q.y - y)) * 0.9 + 0.10 * smoothstep(0.44, 0.5, max(net.x, net.y));
	}
	vec2 r = (u - vec2(0.65, 0.62)) / vec2(0.32, 0.31);
	if (r.x > 0.0 && r.x < 1.0 && r.y > 0.0 && r.y < 1.0) {
		vec2 c = vec2(r.x, r.y * 5.0);
		float full = 0.25 + 0.7 * h(vec2(floor(c.y), 5.0 + floor(TIME * 0.35)));
		on += box(vec2(r.x, fract(c.y)), vec2(0.0, 0.28), vec2(full, 0.72)) * 0.55;
	}
	float edge = smoothstep(0.0, 0.03, min(min(u.x, 1.0 - u.x), min(u.y, 1.0 - u.y) * 0.6));
	ALBEDO = col * (0.055 + 0.80 * min(on, 1.1)) * edge;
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
static var _lit_kit := {}

var t := 0.0
var rng := RandomNumberGenerator.new()
var panes: Array[ShaderMaterial] = []     # the lamps' glass, in three groups that don't flicker as one
var _wide: Array[ShaderMaterial] = []     # the same for wide ones
var _thrown: Array[ShaderMaterial] = []   # and the light they throw on the plate round them
var lamps: Array = []                     # {light, cold, red, on}: see lamp_pair
var _fires: Array = []
var _sparks: Array = []


func _init() -> void:
	rng.seed = 7
	for i in 3:
		var tube := LampKit.own(Color.WHITE)
		panes.append(tube[0])
		_thrown.append(tube[1])
		_wide.append(LampKit.glass(true).duplicate())
		pane_glow(i, Vector3(0.85, 0.93, 1.0), 1.0)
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

## Whatever is worn: painted metal, or with no metal in it cloth and leather
## (small sheets) or stone and mud (large ones). `along`: it moves, so its paint
## has to lie on the thing itself and not on the world.
static func worn(col: Color, size := 2.6, dirt := 0.9, rough := 0.62, metal := 0.2, foot := 0.5, along := false) -> ShaderMaterial:
	var key := str([col, size, dirt, rough, metal, foot, along])
	if not _worn.has(key):
		var o := {"col": Vector3(col.r, col.g, col.b), "size": size, "dirt": dirt, "rough": rough, "metal": metal, "foot": foot}
		if metal <= 0.1 and rough >= 0.7 and size > 1.45:
			o["grime"] = load(GRIME)
			_worn[key] = CineKit.shader_mat(WORN, o)
		else:
			o["scuffed"] = load(SCUFFED)
			o["hard"] = 1.0 if metal >= 0.1 and (metal >= 0.2 or col.v > 0.13) else 0.0      # (nearly black and no metal: rubber)
			o["along"] = 1.0 if along or size < 0.65 else 0.0        # (small things get carried about)
			_worn[key] = CineKit.shader_mat(PAINTED, o)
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
	var mesh: Mesh = _kit_worn(called)
	if mesh == null:
		push_warning("No such piece: " + called)
		return n
	if not holes.is_empty():
		var key := called + str(holes)
		if not _worn_kit.has(key):
			_worn_kit[key] = ShipDeck._pierced(mesh, holes)
		mesh = _worn_kit[key]
	mesh = _kit_lit(mesh)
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
	if not called.begins_with("Door"):
		var b: AABB = n.transform * mesh.get_aabb()
		_kit_lies.append([Rect2(b.position.x, b.position.z, b.size.x, b.size.z), n.transform.affine_inverse(), called, k])
	return n


# ---------------------------------------------------------------- the Mixoo-1's way in

## Many boxes of one paint as one mesh: [size, where, how it is turned].
func lump(parts: Array, mat: Material, up: Node3D = null, shade := true) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for p in parts:
		var turn := Vector3.ZERO if p.size() < 3 else p[2] as Vector3
		var b := Basis.from_euler(turn * (PI / 180.0))
		st.append_from(ShipKit.box(p[0]), 0, Transform3D(b, p[1]))
	var n := MeshInstance3D.new()
	n.mesh = st.commit()
	n.material_override = mat
	if not shade:
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	(up if up != null else self).add_child(n)
	return n


## A lamp this big whose glass looks to `out` (LampKit.strip).
func shiny(size: Vector3, at: Vector3, out: Vector3, col: Color, power: float, up: Node3D = null, o := {}) -> Node3D:
	var d := o.duplicate()
	d["out"] = out
	return LampKit.on(up if up != null else self, size, at, col, power, d)


## The same on the place's own light: it goes out, flickers and turns red with
## the rest of its group (light_up).
func grid_lamp(size: Vector3, at: Vector3, out: Vector3, group: int, power := 1.5, up: Node3D = null, o := {}) -> Node3D:
	var d := o.duplicate()
	d["out"] = out
	d.merge({"throw": 0.4})
	return LampKit.on(up if up != null else self, size, at, grid_paint(size, group), power, d)


## Glass and thrown light of one lamp or row of its own, for what blinks, changes
## colour or goes out (paint_glow, paint_power). `wide`: for a pane.
static func own_paint(glow: Vector3, power: float, wide := false) -> Array:
	var mats := LampKit.own(Color.WHITE, power, wide)
	paint_glow(mats, glow)
	return mats


static func paint_glow(mats: Array, glow: Vector3) -> void:
	for m: ShaderMaterial in mats:
		m.set_shader_parameter("tint", Color(glow.x, glow.y, glow.z).linear_to_srgb())


static func paint_power(mats: Array, power: float) -> void:
	for m: ShaderMaterial in mats:
		m.set_shader_parameter("power", power)


func own_lamp(size: Vector3, at: Vector3, out: Vector3, mats: Array, up: Node3D = null, o := {}) -> Node3D:
	var d := o.duplicate()
	d["out"] = out
	d.merge({"throw": 0.4})
	return LampKit.on(up if up != null else self, size, at, mats, 1.3, d)


## A ring of short lamps lying flat: they look outward (`o`: {"out": true}), or up,
## or down (`down`).
func ring_lamp(r: float, at: Vector3, col: Variant, power: float, up: Node3D = null, o := {}, down := false) -> Node3D:
	var n := Node3D.new()
	n.position = at
	(up if up != null else self).add_child(n)
	var h := RangeKit.Heap.new([])
	LampKit.hoop(h, Transform3D(Basis(Vector3.RIGHT, Vector3.BACK, Vector3.DOWN) if down else LampKit.FLAT, Vector3.ZERO), r, col, power, o)
	h.done(n)
	return n


## Rows of keys on a tray, some of them lit: `size` = the tray, it lies in the
## frame `x` (LampKit.FLAT on a desk). `cols`: the colours, the first the most.
func key_rows(up: Node3D, x: Transform3D, size: Vector2, many: Vector2i, cols: Array, live := 0.6) -> void:
	var list := []
	var one := size / Vector2(many)
	for i in many.x:
		for j in many.y:
			if rng.randf() < 0.10:
				continue
			var at := Vector2((i + 0.5) * one.x, (j + 0.5) * one.y) - size / 2.0
			var lit_ := rng.randf() < live
			var col: Color = cols[0 if rng.randf() < 0.6 else rng.randi() % cols.size()] if lit_ else Color("39424c")
			list.append([at, one * Vector2(0.74, 0.70), col, rng.randi() % 30 if lit_ and rng.randf() < 0.55 else -1, lit_ and rng.randf() < 0.12])
	LampKit.put(up, x, LampKit.keys(size + Vector2.ONE * 0.022, list))


## The two paints of a group, for a lamp laid in a heap.
func grid_paint(size: Vector3, group: int) -> Array:
	var by := [size.x, size.y, size.z]
	by.sort()
	var g := group % panes.size()
	return [_wide[g] if by[1] > 0.15 else panes[g], _thrown[g]]


## What's behind the Mixoo-1's hatch: a narrow room with lockers, a bench and a
## shut door at the end. `gate`: x into her, from the sill, 3.4 wide.
func hatch_room(gate: Node3D) -> void:
	var pale := worn(Color("8d949b"), 1.5, 0.6, 0.6, 0.15, 0.0)
	var red_ := worn(Color("7b2b24"), 1.2, 0.7, 0.6, 0.1, 0.0)
	var dark := worn(Color("2b3037"), 1.3, 0.7, 0.55, 0.3, 0.0)
	lump([[Vector3(7.3, 0.2, 3.7), Vector3(4.6, -0.11, 0)]], dark, gate)
	for i in 5:
		var p := ShipKit.put(gate, "Platform_Metal2", Vector3(1.65 + i * 1.5, 0.0, 0), 0.0, Vector3(0.375, 1.0, 0.8), "bunk_deck")
		for m in p.get_children():
			(m as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for s in [-1.0, 1.0]:
		ShipKit.wall(gate, ["WallAstra_Straight_Flat"], Vector3(0.95, 0, s * 1.66), Vector3(8.0, 0, s * 1.66), Vector3(0, 0, -s), "bunk", 2.6, 2.35)
		var ribs := []
		for i in 4:
			ribs.append([Vector3(0.14, 2.6, 0.2), Vector3(1.0 + i * 2.33, 1.3, s * 1.62)])
		lump(ribs, dark, gate)
		lump([[Vector3(7.0, 0.3, 0.16), Vector3(4.5, 0.15, s * 1.64)], [Vector3(7.0, 0.1, 0.42), Vector3(4.5, 2.52, s * 1.6), Vector3(s * -40.0, 0, 0)]], dark, gate)
		# a rail to hold, a bench folded down
		rod(Vector3(1.2, 1.12, s * 1.56), Vector3(4.0, 1.12, s * 1.56), 0.02, worn(Color("4f5b67"), 3.4, 0.5, 0.52, 0.3, 0.12), gate)
		lump([[Vector3(2.4, 0.08, 0.42), Vector3(6.2, 0.46, s * 1.46)], [Vector3(2.4, 0.5, 0.06), Vector3(6.2, 0.85, s * 1.62)]], red_, gate)
		shiny(Vector3(5.8, 0.03, 0.09), Vector3(4.4, 2.46, s * 1.36), Vector3.DOWN, Color("ffe6c4"), 1.8, gate, {"each": 1.45})
		shiny(Vector3(6.6, 0.025, 0.03), Vector3(4.6, 0.045, s * 1.6), Vector3(0, 0, -s), Color("6fb7ff"), 1.2, gate, {"each": 1.1})
	lump([[Vector3(7.3, 0.16, 3.7), Vector3(4.6, 2.66, 0)], [Vector3(0.2, 0.2, 3.4), Vector3(2.4, 2.5, 0)], [Vector3(0.2, 0.2, 3.4), Vector3(5.2, 2.5, 0)]], dark, gate)
	# the door further in
	lump([[Vector3(0.2, 2.7, 0.95), Vector3(8.1, 1.3, -1.35)], [Vector3(0.2, 2.7, 0.95), Vector3(8.1, 1.3, 1.35)], [Vector3(0.2, 0.5, 2.0), Vector3(8.1, 2.45, 0)]], pale, gate)
	lump([[Vector3(0.08, 2.25, 0.9), Vector3(8.16, 1.1, -0.46)], [Vector3(0.08, 2.25, 0.9), Vector3(8.16, 1.1, 0.46)], [Vector3(0.12, 0.14, 1.7), Vector3(8.12, 1.5, 0)], [Vector3(0.12, 0.14, 1.7), Vector3(8.12, 0.7, 0)]], red_, gate)
	shiny(Vector3(0.03, 0.06, 0.7), Vector3(8.0, 2.31, 0), Vector3.LEFT, Color("7dffa0"), 1.6, gate)
	var pad := ShipKit.control(gate, Vector3(1.0, 1.32, 1.52), 0.0, Color("5b6878"), Color("ffb060"), 1, 4.0)
	pad.rotation.y = 0.0
	# cases, lashed down
	for e in [["case", "Case", Vector3(7.3, 0.0, 0.9), 0.2, 0.8], ["ammo", "Ammo", Vector3(7.45, 0.0, -1.0), 1.4, 0.7]]:
		ShipKit.prop(gate, e[0], e[1], e[2], e[3], Color("aab2ba"), e[4])
	for i in 2:
		var l := ShipKit.lamp(gate, Vector3(2.4 + i * 3.4, 2.15, 0), Color("ffdcb0"), 2.0, 4.6, false)
		l.set_meta("own", true)


## Cuts a box out of whatever is under `top`: a doorway in a hull that hasn't
## got one. `hole`: the middle of the box and how it's turned, in this place's
## space.
func cut(top: Node3D, hole: Transform3D, size: Vector3) -> void:
	var box_ := AABB(-size * 0.5, size)
	for m: MeshInstance3D in top.find_children("*", "MeshInstance3D", true, false):
		var to := m.transform
		var up := m.get_parent()
		while up != self and up is Node3D:
			to = (up as Node3D).transform * to
			up = up.get_parent()
		to = hole.affine_inverse() * to
		if m.mesh == null or not (to * m.mesh.get_aabb()).intersects(box_):
			continue
		var out := ArrayMesh.new()
		for s in m.mesh.get_surface_count():
			var a := m.mesh.surface_get_arrays(s)
			if m.mesh.surface_get_primitive_type(s) == Mesh.PRIMITIVE_TRIANGLES:
				_cut_out(a, to, box_)
			out.add_surface_from_arrays(m.mesh.surface_get_primitive_type(s), a)
			out.surface_set_material(s, m.mesh.surface_get_material(s))
		m.mesh = out


static func _cut_out(a: Array, to: Transform3D, box_: AABB) -> void:
	var vs: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var ns: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV] if a[Mesh.ARRAY_TEX_UV] != null else PackedVector2Array()
	var ts: PackedFloat32Array = a[Mesh.ARRAY_TANGENT] if a[Mesh.ARRAY_TANGENT] != null else PackedFloat32Array()
	var cs: PackedColorArray = a[Mesh.ARRAY_COLOR] if a[Mesh.ARRAY_COLOR] != null else PackedColorArray()
	var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX] if a[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(vs.size()))
	var there := to * vs
	var back := to.affine_inverse()
	var near := box_.grow(0.001)
	var lo := near.position
	var hi := near.end
	var kept := PackedInt32Array()
	for i in range(0, idx.size(), 3):
		var p := there[idx[i]]
		var q := there[idx[i + 1]]
		var r := there[idx[i + 2]]
		if p.x < lo.x and q.x < lo.x and r.x < lo.x or p.x > hi.x and q.x > hi.x and r.x > hi.x \
				or p.y < lo.y and q.y < lo.y and r.y < lo.y or p.y > hi.y and q.y > hi.y and r.y > hi.y \
				or p.z < lo.z and q.z < lo.z and r.z < lo.z or p.z > hi.z and q.z > hi.z and r.z > hi.z:
			kept.append_array([idx[i], idx[i + 1], idx[i + 2]])
			continue
		var poly := []
		for k in 3:
			var v := idx[i + k]
			poly.append([there[v], ns[v], uv[v] if v < uv.size() else Vector2.ZERO])
		for part: Array in ShipDeck._outside(poly, box_):
			var first := vs.size()
			for c in part:
				vs.append(back * (c[0] as Vector3))
				ns.append((c[1] as Vector3).normalized())
				if not uv.is_empty():
					uv.append(c[2])
				if not cs.is_empty():
					cs.append(cs[idx[i]])
				if not ts.is_empty():
					ts.append_array(ts.slice(idx[i] * 4, idx[i] * 4 + 4))
			for k in range(1, part.size() - 1):
				kept.append_array([first, first + k, first + k + 1])
	for k in a.size():
		a[k] = null
	a[Mesh.ARRAY_VERTEX] = vs
	a[Mesh.ARRAY_NORMAL] = ns
	if not uv.is_empty():
		a[Mesh.ARRAY_TEX_UV] = uv
	if not ts.is_empty():
		a[Mesh.ARRAY_TANGENT] = ts
	if not cs.is_empty():
		a[Mesh.ARRAY_COLOR] = cs
	a[Mesh.ARRAY_INDEX] = kept


# ---------------------------------------------------------------- what they stand on

## The kit's halls have gratings along both sides, a hand's breadth over the
## deck, and no two pieces have them alike. How high the floor is, off the
## pieces themselves, so nobody's feet go into them. For a place's floor_at.
func kit_floor(p: Vector2) -> float:
	var y := 0.0
	for e in _kit_lies:
		if (e[0] as Rect2).has_point(p):
			y = maxf(y, _kit_height(e[2], (e[1] as Transform3D) * Vector3(p.x, 0, p.y)) * float(e[3]))
	return y


const KIT_STEP := 0.11                 # how fine that is, in the kit's own units (about 7 cm)
const KIT_WALL := 0.62                 # over this it isn't something to stand on
var _kit_lies: Array = []               # [where it is, into its own space, which piece, how big]
static var _kit_heights := {}          # piece -> [corner, how many each way, heights]

static func _kit_height(called: String, at: Vector3) -> float:
	if not _kit_heights.has(called):
		var mesh: Mesh = ShipDeck._meshes[called]
		var b := mesh.get_aabb()
		var n := Vector2i(ceili(b.size.x / KIT_STEP) + 1, ceili(b.size.z / KIT_STEP) + 1)
		var hs := PackedFloat32Array()
		hs.resize(n.x * n.y)
		var tris := mesh.generate_triangle_mesh()
		for i in n.x:
			for j in n.y:
				var o := Vector3(b.position.x + i * KIT_STEP, KIT_WALL, b.position.z + j * KIT_STEP)
				var hit := tris.intersect_segment(o, o + Vector3.DOWN * 1.2)
				var h: float = (hit.position as Vector3).y if not hit.is_empty() else 0.0
				hs[i * n.y + j] = h if h > 0.012 and h < KIT_WALL - 0.02 else 0.0
		_kit_heights[called] = [b.position, n, hs]
	var g: Array = _kit_heights[called]
	var n: Vector2i = g[1]
	var i := roundi((at.x - (g[0] as Vector3).x) / KIT_STEP)
	var j := roundi((at.z - (g[0] as Vector3).z) / KIT_STEP)
	return (g[2] as PackedFloat32Array)[i * n.y + j] if i >= 0 and j >= 0 and i < n.x and j < n.y else 0.0


## A piece of the kit as the story's ships have it, or else as it came.
static var _worn_kit := {}
static func _kit_worn(called: String) -> Mesh:
	if _worn_kit.is_empty():
		var root := (load(KIT_WORN) as PackedScene).instantiate()
		for c in root.get_children():
			if c is MeshInstance3D:
				_worn_kit[String(c.name)] = (c as MeshInstance3D).mesh
		root.free()
	return _worn_kit.get(called, ShipDeck._meshes.get(called))


## A piece of the kit whose lamps can wear LampKit's glass (their own paint still
## tells which surface they are).
static func _kit_lit(mesh: Mesh) -> Mesh:
	if not _lit_kit.has(mesh):
		var made := mesh
		for i in mesh.get_surface_count():
			var m := mesh.surface_get_material(i) as BaseMaterial3D
			if m != null and m.emission_enabled and not m.resource_name.contains("Glass"):
				made = LampKit.relit(made, i, Color.WHITE, 1.25)
				(made as ArrayMesh).surface_set_material(i, m)
		_lit_kit[mesh] = made
	return _lit_kit[mesh]


static func _kit_paint(_m: BaseMaterial3D, tint: Color) -> ShaderMaterial:
	var key := "kit" + tint.to_html()
	if not _own.has(key):
		var c := worn(tint, 3.4, 0.62, 0.42, 0.32, 0.3).duplicate() as ShaderMaterial
		c.set_shader_parameter("own", load(KIT_PAINT))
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


## A hanging or lying cable through some points, one mesh. every: metres between its rings.
func cable(pts: Array, r := 0.022, mat: Material = null, up: Node3D = null, every := 0.12) -> MeshInstance3D:
	var c := Curve3D.new()
	for i in pts.size():
		var d: Vector3 = ((pts[mini(i + 1, pts.size() - 1)] as Vector3) - (pts[maxi(i - 1, 0)] as Vector3)) * 0.22
		c.add_point(pts[i], -d, d)
	if every < 0.12:
		c.bake_interval = every * 0.5
	var n := maxi(4, int(c.get_baked_length() / every))
	var near := minf(0.05, every)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings := []
	var was := Vector3.ZERO
	for i in n + 1:
		var at := c.sample_baked(c.get_baked_length() * i / n)
		var on := c.sample_baked(minf(c.get_baked_length(), c.get_baked_length() * i / n + near)) - c.sample_baked(maxf(0.0, c.get_baked_length() * i / n - near))
		var y := on.normalized()
		var x := y.cross(Vector3.RIGHT if absf(y.x) < 0.9 else Vector3.UP).normalized()
		x = -x if x.dot(was) < 0.0 else x        # (or it is pinched there)
		was = x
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


## Lit letters on a wall: the ones cut from steel (SignKit) where it has the word.
func sign_(text: String, at: Vector3, yaw: float, col: Color, tall := 0.16, up: Node3D = null, lit := true) -> Node3D:
	if SignKit.WORDS.has(text):
		var w := SignKit.word(text, tall * 0.96, col, 1.4, lit)
		w.position = at
		w.rotation_degrees.y = yaw
		(up if up != null else self).add_child(w)
		return w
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
	s.shadow_bias = 0.07          # (walls that lean in under it were ruled with fine lines)
	s.shadow_normal_bias = 2.4
	var o := ShipKit.lamp(self, at + Vector3(0, -0.7, 0), Color("d4e2ff"), cold * 0.42, reach * 0.95, false)
	o.light_specular = 0.45
	lamps.append({"light": s, "cold": cold, "red": red, "col": red_col, "group": group})
	lamps.append({"light": o, "cold": cold * 0.42, "red": red * 0.6, "col": red_col, "group": group})


## One group of the place's lamps: what colour (as light, not as paint), how strong.
func pane_glow(i: int, glow: Vector3, power: float) -> void:
	var tint := Color(glow.x, glow.y, glow.z).linear_to_srgb()
	for m: ShaderMaterial in [panes[i], _wide[i], _thrown[i]]:
		m.set_shader_parameter("tint", tint)
		m.set_shader_parameter("power", power)


## Everything on: 0 dark, 1 a normal day, and red on top of that (0 to 1).
func light_up(day: float, red: float) -> void:
	for i in panes.size():
		var glow := Vector3(0.85, 0.93, 1.0).lerp(Vector3(1.0, 0.2, 0.13), clampf(red, 0.0, 1.0))
		pane_glow(i, glow, maxf(day, red * 1.15) * _flick(i))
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


## A torn cable that spits now and then. It buzzes and snaps, another way each
## time, the light jumps and sparks fly at every snap, and the last of them tick
## on the deck.
func sparks(at: Vector3, way: Vector3, every := 3.0) -> void:
	var showers := []
	for i in 3:              # (a shower that starts again takes the one in the air away: they take turns)
		showers.append(_shower(at, way))
	var l := ShipKit.lamp(self, at, Color("ffd9a0"), 0.0, 3.4, false)
	l.visible = false
	_sparks.append({"p": showers[0], "all": showers, "turn": 0, "light": l, "next": rng.randf() * every, "every": every, "hot": 0.0,
			"snaps": [], "since": 0.0, "shook": false})


func _shower(at: Vector3, way: Vector3) -> CPUParticles3D:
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
	p.explosiveness = 0.85
	p.amount = 17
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
	return p


## When each of the wire's sounds snaps, in seconds (wire_1.wav to wire_6.wav).
const WIRE := [[0.0, 0.09, 0.24, 0.34], [0.01, 0.09, 0.16, 0.29], [0.0, 0.07], [0.0, 0.17, 0.24, 0.36, 0.44], [0.01, 0.11, 0.3, 0.4], [0.0, 0.13, 0.25, 0.47, 0.6, 0.81, 0.89]]
const WIRE_APART := [1.4, 4.6] # seconds from one cable that is heard to the next: never on a beat
const WIRE_REACH := 30.0     # metres: further off nobody hears it
var _wire := -1              # the one heard last
var _wire_at := -9.0
var _wire_rest := 0.0


## A cable spits. If another one was heard only just now this one waits for its
## next turn (all of them at once is a mess); one on another deck makes no sound.
## In a jolt they all spit: the first is heard, the others are under the boom.
func _wire_short(s: Dictionary) -> void:
	var eye := get_viewport().get_camera_3d()
	var heard: bool = eye == null or eye.global_position.distance_to((s.p as Node3D).global_position) < WIRE_REACH
	var rest := heard and t - _wire_at < _wire_rest
	if rest and not s.shook:
		return
	s.shook = false
	s.since = 0.0
	s.snaps = [0.0]
	if heard and not rest:
		_wire_at = t
		_wire_rest = lerpf(WIRE_APART[0], WIRE_APART[1], pow(rng.randf(), 1.6))
		_wire = (_wire + 1 + rng.randi() % (WIRE.size() - 1)) % WIRE.size()
		s.snaps = (WIRE[_wire] as Array).duplicate()
		Sfx.play_near("wire_%d" % (_wire + 1), s.p, -7.0, 6.0, WIRE_REACH)


## The ship shakes: the cables spit within that many seconds, each with this chance.
func jolt_wires(within: float, chance := 1.0) -> void:
	for s in _sparks:
		if rng.randf() < chance:
			s.next = minf(float(s.next), rng.randf() * within)
			s.shook = true


## Its own life: call it from tick.
func burn(delta: float) -> void:
	for f in _fires:
		var x := t * 7.0 + float(f.phase)
		(f.light as Light3D).light_energy = float(f.power) * float(f.on) * (0.82 + 0.1 * sin(x) + 0.08 * sin(x * 2.3 + 1.0))
	for s in _sparks:
		s.next = float(s.next) - delta
		if float(s.next) <= 0.0:
			s.next = float(s.every) * rng.randf_range(0.6, 1.5)
			_wire_short(s)
		while not (s.snaps as Array).is_empty() and float(s.since) >= float(s.snaps[0]):
			(s.snaps as Array).pop_front()
			s.hot = rng.randf_range(0.75, 1.0)
			s.turn = (int(s.turn) + 1) % (s.all as Array).size()
			(s.all[s.turn] as CPUParticles3D).restart()
		s.since = float(s.since) + delta
		s.hot = move_toward(float(s.hot), 0.0, delta / 0.3)
		var l: OmniLight3D = s.light
		l.visible = float(s.hot) > 0.0
		l.light_energy = 2.4 * float(s.hot) * float(s.hot)


func tick(delta: float) -> void:
	t += delta
	burn(delta)
