class_name SignKit
extends RefCounted
## What is written on the ship: words off one sheet (tools/ship_signs.py), cut
## through a steel plate with a light behind them, or worn paint. Local axes: +z towards whoever reads it, y up.

const SHEET := "res://assets/ship/signs.png"
const CAP := 72.0            # pixels to a capital's height
const ROOM := 33.0           # and what is left round a word
const WORDS := {
	"FLIGHT CONTROL": Rect2(0, 0, 739, 138),
	"SQUAD MANAGEMENT": Rect2(739, 0, 954, 138),
	"REGIMENT CHANNELS": Rect2(0, 138, 935, 138),
	"ARMOURY": Rect2(935, 138, 475, 138),
	"BUNKS": Rect2(1410, 138, 341, 138),
	"MEDBAY": Rect2(0, 276, 408, 138),
	"MESS HALL": Rect2(408, 276, 518, 138),
	"FIGHTERS": Rect2(926, 276, 456, 138),
	"LIFT": Rect2(1382, 276, 229, 138),
	"REACTOR": Rect2(1611, 276, 431, 138),
	"RANGE": Rect2(0, 414, 338, 138),
	"BRIG": Rect2(338, 414, 258, 138),
	"INTERVIEW": Rect2(596, 414, 518, 138),
	"CELL 1": Rect2(1114, 414, 305, 138),
	"CELL 2": Rect2(1419, 414, 321, 138),
	"CELL 3": Rect2(0, 552, 319, 138),
	"CELL 4": Rect2(319, 552, 323, 138),
	"CELL 5": Rect2(642, 552, 321, 138),
	"CELL 6": Rect2(963, 552, 324, 138),
	"CELL 7": Rect2(1287, 552, 318, 138),
	"CELL 8": Rect2(1605, 552, 325, 138),
	"CELL 9": Rect2(0, 690, 324, 138),
	"CELL 10": Rect2(324, 690, 360, 138),
	"CELL 11": Rect2(684, 690, 342, 138),
	"CELL 12": Rect2(1026, 690, 357, 138),
	"CELL 13": Rect2(1383, 690, 355, 138),
	"CELL 14": Rect2(0, 828, 359, 138),
	"CELL 15": Rect2(359, 828, 357, 138),
	"CELLS 8-15": Rect2(716, 828, 500, 138),
	"0": Rect2(1216, 828, 115, 138),
	"1": Rect2(1331, 828, 97, 138),
	"2": Rect2(1428, 828, 112, 138),
	"3": Rect2(1540, 828, 110, 138),
	"4": Rect2(1650, 828, 114, 138),
	"5": Rect2(1764, 828, 112, 138),
	"6": Rect2(1876, 828, 115, 138),
	"7": Rect2(0, 966, 109, 138),
	"8": Rect2(109, 966, 116, 138),
	"9": Rect2(225, 966, 115, 138),
	"HANGAR": Rect2(340, 966, 404, 138),
	"HANGAR 2": Rect2(744, 966, 480, 138),
	"DECK 6  AFT": Rect2(1224, 966, 547, 138),
	"DECK 9": Rect2(0, 1104, 347, 138),
	"ESCAPE PODS": Rect2(347, 1104, 611, 138),
	"BULKHEAD 7": Rect2(958, 1104, 569, 138),
	"POD": Rect2(1527, 1104, 229, 138),
	"POD 1": Rect2(1756, 1104, 290, 138),
	"POD 2": Rect2(0, 1242, 305, 138),
	"POD 3": Rect2(305, 1242, 304, 138),
	"COLD STORE 9": Rect2(609, 1242, 632, 138),
	"COLD STORE NINE": Rect2(1241, 1242, 775, 138),
	"COLD STORE": Rect2(0, 1380, 553, 138),
	"LOADING": Rect2(553, 1380, 421, 138),
	"OFFICE": Rect2(974, 1380, 336, 138),
	"ROOF": Rect2(1310, 1380, 279, 138),
	"9-C": Rect2(1589, 1380, 197, 138),
	"BLOCK": Rect2(0, 1518, 321, 138),
	"MEMORIAL": Rect2(321, 1518, 508, 138),
}

## Letters with a light behind: bright in the middle of a stroke, a dark line
## where the plate is cut, and the light spilt round them.
const LIT := "
shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, shadows_disabled;
uniform vec4 room : source_color = vec4(1.0);
uniform sampler2D sheet : repeat_disable, filter_linear_mipmap_anisotropic;
void fragment() {
	vec4 s = texture(sheet, UV);
	vec3 col = pow(COLOR.rgb, vec3(2.2));
	float k = COLOR.a * 8.0;
	float in_it = smoothstep(0.35, 0.65, s.r);
	float deep = smoothstep(0.55, 1.0, s.r) * (0.55 + 0.6 * smoothstep(0.55, 1.05, s.g));
	float cut = smoothstep(0.02, 0.5, s.r) * (1.0 - in_it);
	vec3 light = mix(col, vec3(1.0), 0.45 * deep) * deep * k * in_it;
	light += col * s.g * s.g * 0.34 * k * (1.0 - in_it);
	ALBEDO = light * room.rgb;
	ALPHA = clamp(in_it + cut * 0.8, 0.0, 1.0);
}
"

const PAINT := "
shader_type spatial;
render_mode depth_draw_never, shadows_disabled;
uniform sampler2D sheet : repeat_disable, filter_linear_mipmap_anisotropic;
void fragment() {
	vec4 s = texture(sheet, UV);
	ALBEDO = pow(COLOR.rgb, vec3(2.2)) * (0.8 + 0.2 * s.b);
	ROUGHNESS = 0.9;
	SPECULAR = 0.2;
	float soft = clamp(fwidth(s.r) * 0.75, 0.05, 0.5);      // (a big one is sharp too)
	ALPHA = smoothstep(0.5 - soft, 0.5 + soft, s.r) * s.b * COLOR.a;
}
"

## A line painted on a deck, worn where it lies: the wear (tools/deck_paint.py)
## goes by the place in the world, twice over in two sizes, so none of it repeats.
const LINE := "
shader_type spatial;
render_mode shadows_disabled;
uniform vec4 paint : source_color = vec4(1.0);
uniform sampler2D wear : hint_default_white, repeat_enable, filter_linear_mipmap_anisotropic;
varying vec2 at;
void vertex() { at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz; }
void fragment() {
	vec3 a = texture(wear, at * 0.41).rgb;
	vec3 b = texture(wear, mat2(vec2(0.80, 0.60), vec2(-0.60, 0.80)) * at * 0.137 + 0.37).rgb;
	float held = a.r * mix(0.35, 1.0, b.r);
	ALBEDO = mix(paint.rgb, vec3(0.10, 0.105, 0.11), 0.16 + 0.42 * a.g * b.b + 0.22 * b.g);
	ROUGHNESS = 0.82;
	SPECULAR = 0.25;
	ALPHA = held * 0.94;
}
"

static var _mats := {}


static func _mat(key: String) -> ShaderMaterial:
	if not _mats.has(key):
		_mats[key] = LampKit.know(CineKit.shader_mat(LIT if key == "lit" else PAINT, {"sheet": load(SHEET)}), key == "lit")
	return _mats[key]


static func deck_paint(col: Color) -> ShaderMaterial:
	var key := "line" + col.to_html()
	if not _mats.has(key):
		_mats[key] = LampKit.know(CineKit.shader_mat(LINE, {"paint": col, "wear": load("res://assets/ship/deck_paint.jpg")}), false)
	return _mats[key]


## How wide a word is at this capital height.
static func wide(text: String, cap: float) -> float:
	return ((WORDS[text] as Rect2).size.x - ROOM * 2.0) / CAP * cap


## The word alone, `cap` metres high, its middle at the origin.
static func word(text: String, cap: float, col: Color, energy := 1.2, lit := true) -> MeshInstance3D:
	var r: Rect2 = WORDS[text]
	var sheet: Texture2D = load(SHEET)
	var full := sheet.get_size()
	var m := MeshInstance3D.new()
	m.name = "Word"
	m.mesh = RangeKit.quad(r.size / CAP * cap, Rect2(r.position / full, r.size / full), Color(col.r, col.g, col.b, clampf(energy / 8.0, 0.0, 1.0) if lit else 1.0))
	m.material_override = _mat("lit" if lit else "paint")
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return m


## A plate of dark steel screwed to a wall, the word cut through it.
static func plate(parent: Node3D, x: Transform3D, text: String, cap: float, col: Color, energy := 1.4) -> Node3D:
	var n := Node3D.new()
	n.name = "Sign"
	n.transform = x
	parent.add_child(n)
	LampKit.put(n, Transform3D.IDENTITY, LampKit.plate(Vector2(wide(text, cap) + cap * 1.95, cap * 2.0), {"paint": Color("2b333d"), "high": 0.04 * clampf(cap / 0.36, 0.4, 1.0)}))
	var w := word(text, cap, col, energy)
	w.position.z = 0.007 + 0.04 * clampf(cap / 0.36, 0.4, 1.0)
	n.add_child(w)
	return n


## A name painted on a wall at `at`, facing +z before `yaw` (degrees). What isn't a
## word of the sheet is put together from its words and figures.
static func paint(parent: Node3D, text: String, at: Vector3, yaw: float, cap: float, col: Color) -> Node3D:
	var n := Node3D.new()
	n.name = "Painted"
	n.position = at
	n.rotation_degrees.y = yaw
	parent.add_child(n)
	var bits := [text] if WORDS.has(text) else Array(text.split(" "))
	var long := -cap * 0.5
	for b: String in bits:
		long += (wide(b, cap) if WORDS.has(b) else _long(b, cap)) + cap * 0.5
	var x := -long / 2.0
	for b: String in bits:
		var w := wide(b, cap) if WORDS.has(b) else _long(b, cap)
		var m := word(b, cap, col, 1.0, false) as Node3D if WORDS.has(b) else digits(b, cap, col, 1.0, false)
		m.position.x = x + w / 2.0
		n.add_child(m)
		x += w + cap * 0.5
	return n


static func _long(figures: String, cap: float) -> float:
	var long := -cap * 0.07
	for c in figures:
		long += wide(c, cap) + cap * 0.07
	return long


## A number, its middle at the origin: lit, or painted on (`lit` false).
static func digits(text: String, cap: float, col: Color, energy := 1.1, lit := true) -> Node3D:
	var n := Node3D.new()
	n.name = "Number"
	var gap := cap * 0.07
	var x := -_long(text, cap) / 2.0
	for c in text:
		var w := word(c, cap, col, energy, lit)
		w.position.x = x + wide(c, cap) / 2.0
		n.add_child(w)
		x += wide(c, cap) + gap
	return n
