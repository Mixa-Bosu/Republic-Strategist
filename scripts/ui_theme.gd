class_name UITheme
extends RefCounted
## Dark theme for every menu, built in code so it's easy to tweak.
## Battlefront II menus crossed with Empire at War (Casper, Dec 17): chunky
## see-through navy panels, thick steel-blue frames with cut (chamfered)
## corners, tall condensed capitals, and an orange glow under the mouse.

const BG := Color("04070c")
const PANEL := Color(0.012, 0.03, 0.06, 0.86)
const PANEL_LIGHT := Color(0.05, 0.09, 0.15, 0.88)
const LINE := Color(0.46, 0.66, 0.92, 0.55)
const BLUE := Color("4f9ae8")
const BLUE_DEEP := Color(0.04, 0.09, 0.17, 0.9)
const TEXT := Color("e4e9f0")
const MUTED := Color("8d9bb0")
const FONT_PATH := "res://assets/fonts/Oswald.ttf"
const ACCENT := Color("d64545")
const GOLD := Color("e9b824")
const ORANGE := Color("f08a24")


static var _font: Font


## The condensed menu font (Oswald, SIL Open Font License).
static func font(weight: int = 400) -> Font:
	if _font == null and ResourceLoader.exists(FONT_PATH):
		_font = load(FONT_PATH)
	if _font == null:
		return ThemeDB.fallback_font
	var f := FontVariation.new()
	f.base_font = _font
	f.variation_opentype = {"wght": weight}
	f.spacing_glyph = 1
	return f


static func build() -> Theme:
	var t := Theme.new()
	t.default_font = font(400)
	t.default_font_size = 16

	t.set_stylebox("panel", "PanelContainer", frame())
	t.set_stylebox("panel", "Panel", frame())

	t.set_stylebox("normal", "Button", btn_box())
	t.set_stylebox("hover", "Button", hot_box())
	t.set_stylebox("pressed", "Button", hot_box(Color(ORANGE, 0.22)))
	var off := btn_box()
	off.bg_color = Color(0.02, 0.03, 0.05, 0.6)
	off.border_color = Color(LINE, 0.22)
	off.border_width_bottom = 2
	t.set_stylebox("disabled", "Button", off)
	t.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	t.set_color("font_color", "Button", TEXT)
	t.set_color("font_hover_color", "Button", ORANGE)
	t.set_color("font_pressed_color", "Button", ORANGE.lightened(0.2))
	t.set_color("font_disabled_color", "Button", MUTED.darkened(0.35))

	t.set_color("font_color", "Label", TEXT)
	t.set_color("default_color", "RichTextLabel", TEXT)

	t.set_stylebox("panel", "PopupPanel", box(PANEL, ORANGE, 0, 14))
	t.set_stylebox("panel", "AcceptDialog", box(PANEL, ORANGE, 0, 14))
	t.set_stylebox("embedded_border", "Window", box(PANEL, ORANGE, 0, 14))
	t.set_color("title_color", "Window", TEXT)

	t.set_stylebox("scroll", "VScrollBar", box(BG, Color(BLUE, 0.2), 3, 2))
	t.set_stylebox("grabber", "VScrollBar", box(Color(BLUE, 0.6), BLUE, 3, 2))
	t.set_stylebox("grabber_highlight", "VScrollBar", box(ORANGE, ORANGE, 3, 2))
	t.set_stylebox("panel", "TooltipPanel", frame(Color(0.02, 0.04, 0.08, 0.96), Color(BLUE, 0.8), 8))
	t.set_color("font_color", "TooltipLabel", TEXT)
	return t


## A panel with cut corners (corner_detail 1 turns rounded corners into
## straight 45-degree chamfers, the Empire at War look). radius 0 = 5 px cut.
static func box(bg: Color, border: Color, radius: int = 0, pad: int = 10) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = Color(bg, minf(bg.a, 0.9))
	s.border_color = border
	s.set_border_width_all(1)
	s.set_corner_radius_all(radius if radius > 0 else 5)
	s.corner_detail = 1
	s.anti_aliasing = false
	s.set_content_margin_all(pad)
	return s


## A big chunky frame: thick steel-blue border, heavier along the top, a
## faint blue glow around it.
static func frame(bg: Color = PANEL, border: Color = LINE, pad: int = 12) -> StyleBoxFlat:
	var s := box(bg, border, 9, pad)
	s.set_border_width_all(2)
	s.border_width_top = 4
	s.shadow_color = Color(BLUE, 0.12)
	s.shadow_size = 6
	return s


## A normal button: dark navy plate, blue frame, thicker bottom lip.
static func btn_box(pad: int = 10) -> StyleBoxFlat:
	var s := box(BLUE_DEEP, Color(BLUE, 0.65), 6, pad)
	s.set_border_width_all(2)
	s.border_width_bottom = 3
	s.border_color = Color(BLUE, 0.6)
	return s


## The highlighted state: orange outline with a soft glow and a bar on top.
static func hot_box(bg: Color = Color(ORANGE, 0.1), pad: int = 10) -> StyleBoxFlat:
	var s := box(bg, ORANGE, 6, pad)
	s.set_border_width_all(2)
	s.border_width_top = 4
	s.shadow_color = Color(ORANGE, 0.35)
	s.shadow_size = 10
	return s


## A flat tab button (Armoury, Army, ship sheet). Every state keeps the same
## padding, so the text never gets squeezed on hover (Casper, round 18).
static func tab_style(b: Button, on: bool) -> void:
	var hot := hot_box(Color(ORANGE, 0.1), 8)
	var idle := StyleBoxEmpty.new()
	var faint := box(Color(BLUE, 0.12), Color(BLUE, 0.5), 6, 8)
	for sb in [hot, idle, faint]:
		sb.content_margin_left = 12
		sb.content_margin_right = 12
		sb.content_margin_top = 6
		sb.content_margin_bottom = 6
	for st in ["normal", "hover", "pressed", "hover_pressed", "focus", "disabled"]:
		var use: StyleBox = hot if on else (faint if st in ["hover", "hover_pressed", "pressed"] else idle)
		b.add_theme_stylebox_override(st, use)
	b.add_theme_color_override("font_color", ORANGE if on else MUTED)
	b.add_theme_color_override("font_hover_color", ORANGE if on else TEXT)
	b.add_theme_color_override("font_pressed_color", ORANGE)
	b.add_theme_color_override("font_focus_color", ORANGE if on else MUTED)


## Our own icons (assets/ui/icons, drawn for the game; Casper picked them).
static func icon_tex(id: String) -> Texture2D:
	var path := "res://assets/ui/icons/%s.png" % id
	return load(path) if ResourceLoader.exists(path) else null


static func icon(id: String, px: int = 22) -> TextureRect:
	var r := TextureRect.new()
	r.texture = icon_tex(id)
	r.custom_minimum_size = Vector2(px, px)
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return r


static func label(text: String, size: int = 15, color: Color = TEXT, wrap: bool = false) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	if wrap:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


static func button(text: String, on_press: Callable) -> Button:
	var b := Button.new()
	b.text = text.to_upper()
	b.pressed.connect(on_press)
	return b


# ---- Kenney "UI Pack: Sci-fi" (CC0, kenney.nl) pieces, tinted to fit.

const KENNEY := "res://assets/ui/kenney/"
static var _kfont: Font


## Kenney Future Narrow: for name plates and big numbers.
static func kfont() -> Font:
	if _kfont == null:
		_kfont = load(KENNEY + "KenneyFutureNarrow.ttf") if ResourceLoader.exists(KENNEY + "KenneyFutureNarrow.ttf") else font(500)
	return _kfont


## A glossy progress bar (Kenney): colour "blue", "gold" or "green".
static func bar(colour: String = "blue", h: float = 18.0) -> TextureProgressBar:
	var b := TextureProgressBar.new()
	b.texture_under = load(KENNEY + "bar_track.png")
	b.texture_progress = load(KENNEY + "bar_%s.png" % colour)
	b.nine_patch_stretch = true
	b.stretch_margin_left = 8
	b.stretch_margin_right = 8
	b.stretch_margin_top = 6
	b.stretch_margin_bottom = 6
	b.custom_minimum_size = Vector2(80, h)
	b.max_value = 100
	b.mouse_filter = Control.MOUSE_FILTER_PASS
	return b


## A notched Kenney panel, tinted (their art is light grey: a tint darkens it).
static func kpanel(tint: Color, pad: int = 12) -> StyleBoxTexture:
	var s := StyleBoxTexture.new()
	s.texture = load(KENNEY + "panel_notches.png")
	s.modulate_color = tint
	s.texture_margin_left = 14
	s.texture_margin_right = 14
	s.texture_margin_top = 14
	s.texture_margin_bottom = 14
	s.set_content_margin_all(pad)
	return s


## Stretch a control over its whole parent.
static func fill(c: Control) -> void:
	c.anchor_left = 0
	c.anchor_top = 0
	c.anchor_right = 1
	c.anchor_bottom = 1
	c.offset_left = 0
	c.offset_top = 0
	c.offset_right = 0
	c.offset_bottom = 0
