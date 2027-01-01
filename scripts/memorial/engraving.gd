class_name Engraving
extends RefCounted
## Words cut into steel: lines of the game's own font put on a picture, and the
## paint that makes them look cut (dark in the cut, light on its lower edge).
## Drawn letter by letter off the font's own sheet, so it needs no viewport.

const FONT := "res://assets/fonts/DawnCondensed-%d.ttf"

const CUT := "
shader_type spatial;
render_mode depth_draw_never, shadows_disabled;
uniform sampler2D words : repeat_disable, filter_linear_mipmap_anisotropic;
uniform vec3 fill : source_color = vec3(0.045, 0.04, 0.035);
uniform vec3 edge : source_color = vec3(1.0, 0.93, 0.80);
void fragment() {
	vec2 px = 1.3 / vec2(textureSize(words, 0));
	float a = texture(words, UV).r;
	float under = texture(words, UV - vec2(0.0, px.y)).r * (1.0 - a);
	float over = (1.0 - texture(words, UV - vec2(0.0, px.y)).r) * a;
	ALBEDO = mix(edge, fill * (1.0 - 0.6 * over), smoothstep(0.0, 0.25, a));
	ALPHA = clamp(a + under * 0.55, 0.0, 1.0);
	ROUGHNESS = 0.7;
	SPECULAR = 0.3;
}
"

static var _fonts := {}


static func font(weight: int) -> FontFile:
	if not _fonts.has(weight):
		_fonts[weight] = load(FONT % weight)
	return _fonts[weight]


static func paint(words: Texture2D) -> ShaderMaterial:
	return CineKit.shader_mat(CUT, {"words": words})


## The same in dark steel: the cut is bright down to the bare metal.
static func bright(words: Texture2D) -> ShaderMaterial:
	return CineKit.shader_mat(CUT, {"words": words, "fill": Color(0.90, 0.78, 0.55), "edge": Color(0.10, 0.10, 0.10)})


## One line on `to` (an L8 picture), its middle at `mid`: `high` is a capital's
## height in pixels, `most` how long it may get (a longer one is set smaller).
static func line(to: Image, text: String, mid: Vector2, high: float, most: float, weight := 600, gap := 0.07) -> void:
	var f := font(weight)
	var ts := TextServerManager.get_primary_interface()
	var size := maxi(6, roundi(high / 0.70))
	var row := _shape(ts, f, text, size, gap)
	if row.long > most:
		size = maxi(6, floori(size * most / float(row.long)))
		row = _shape(ts, f, text, size, gap)
	var at := Vector2(mid.x - float(row.long) / 2.0, mid.y + size * 0.35)
	for g: Dictionary in row.glyphs:
		_glyph(ts, to, g, at)
		at.x += float(g.advance) + size * gap


static func _shape(ts: TextServer, f: FontFile, text: String, size: int, gap: float) -> Dictionary:
	var s := ts.create_shaped_text()
	ts.shaped_text_add_string(s, text, f.get_rids(), size)
	ts.shaped_text_shape(s)
	var glyphs := ts.shaped_text_get_glyphs(s).duplicate(true)
	ts.free_rid(s)
	var long := -size * gap
	for g: Dictionary in glyphs:
		long += float(g.advance) + size * gap
	return {"glyphs": glyphs, "long": long}


static func _glyph(ts: TextServer, to: Image, g: Dictionary, at: Vector2) -> void:
	var rid: RID = g.font_rid
	var size := Vector2i(int(g.font_size), 0)
	var n := int(g.index)
	ts.font_render_glyph(rid, size, n)
	var page := ts.font_get_glyph_texture_idx(rid, size, n)
	if page < 0:
		return
	var key := "%d/%d/%d" % [rid.get_id(), size.x, page]
	var uv := ts.font_get_glyph_uv_rect(rid, size, n)
	var box := Rect2i(Vector2i(uv.position.round()), Vector2i(uv.size.round()))
	var sheet := ts.font_get_texture_image(rid, size, page)
	if sheet == null or box.size.x <= 0:
		return
	var bit := sheet.get_region(box)
	# (white, how much of it in alpha: that is what's wanted)
	var seen := Image.create_empty(box.size.x, box.size.y, false, Image.FORMAT_LA8)
	bit.convert(Image.FORMAT_LA8)
	var from := bit.get_data()
	var out := PackedByteArray()
	out.resize(from.size())
	for i in range(0, from.size(), 2):
		out[i] = 255
		out[i + 1] = from[i + 1]
	seen.set_data(box.size.x, box.size.y, false, Image.FORMAT_LA8, out)
	var off := ts.font_get_glyph_offset(rid, size, n)
	to.blend_rect(seen, Rect2i(Vector2i.ZERO, box.size), Vector2i((at + off + (g.offset as Vector2)).round()))
