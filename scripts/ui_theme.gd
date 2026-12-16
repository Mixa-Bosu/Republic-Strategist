class_name UITheme
extends RefCounted
## Dark theme for every menu, built in code so it's easy to tweak.
## Styled after the Battlefront II menus: see-through black panels, thin
## light outlines, square corners, tall condensed capitals, and an orange
## glow on whatever is under the mouse.

const BG := Color("050608")
const PANEL := Color(0.02, 0.025, 0.03, 0.82)
const PANEL_LIGHT := Color(0.08, 0.09, 0.1, 0.85)
const LINE := Color(0.78, 0.8, 0.84, 0.42)
const TEXT := Color("e4e7eb")
const MUTED := Color("9097a0")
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

	t.set_stylebox("panel", "PanelContainer", box(PANEL, LINE, 0))
	t.set_stylebox("panel", "Panel", box(PANEL, LINE, 0))

	t.set_stylebox("normal", "Button", box(Color(0, 0, 0, 0.6), LINE, 0, 10))
	t.set_stylebox("hover", "Button", hot_box())
	t.set_stylebox("pressed", "Button", hot_box(Color(ORANGE, 0.22)))
	t.set_stylebox("disabled", "Button", box(Color(0, 0, 0, 0.45), Color(LINE, 0.18), 0, 10))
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

	t.set_stylebox("scroll", "VScrollBar", box(BG, BG, 4))
	t.set_stylebox("grabber", "VScrollBar", box(LINE, LINE, 4))
	return t


## A panel: corners stay square for the Battlefront look (radius is ignored,
## kept so older calls still work).
static func box(bg: Color, border: Color, radius: int = 0, pad: int = 10) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = Color(bg, minf(bg.a, 0.88))
	s.border_color = border
	s.set_border_width_all(1)
	s.set_corner_radius_all(0)
	s.set_content_margin_all(pad)
	return s


## The highlighted state: orange outline with a soft glow and a bar on top.
static func hot_box(bg: Color = Color(ORANGE, 0.08), pad: int = 10) -> StyleBoxFlat:
	var s := box(bg, ORANGE, 0, pad)
	s.set_border_width_all(2)
	s.border_width_top = 3
	s.shadow_color = Color(ORANGE, 0.35)
	s.shadow_size = 10
	return s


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
