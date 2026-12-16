class_name UITheme
extends RefCounted
## Dark theme for every menu, built in code so it's easy to tweak.

const BG := Color("0b0f17")
const PANEL := Color("121926")
const PANEL_LIGHT := Color("1b2536")
const LINE := Color("2a3850")
const TEXT := Color("dde6f2")
const MUTED := Color("8796ab")
const ACCENT := Color("d64545")
const GOLD := Color("e9b824")
const ORANGE := Color("f08a24")


static func build() -> Theme:
	var t := Theme.new()
	t.default_font_size = 15

	t.set_stylebox("panel", "PanelContainer", box(PANEL, LINE, 10))
	t.set_stylebox("panel", "Panel", box(PANEL, LINE, 10))

	t.set_stylebox("normal", "Button", box(PANEL_LIGHT, LINE, 8, 8))
	t.set_stylebox("hover", "Button", box(Color("24324a"), ACCENT, 8, 8))
	t.set_stylebox("pressed", "Button", box(ACCENT.darkened(0.3), ACCENT, 8, 8))
	t.set_stylebox("disabled", "Button", box(PANEL, PANEL_LIGHT, 8, 8))
	t.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	t.set_color("font_color", "Button", TEXT)
	t.set_color("font_hover_color", "Button", Color.WHITE)
	t.set_color("font_disabled_color", "Button", MUTED.darkened(0.3))

	t.set_color("font_color", "Label", TEXT)
	t.set_color("default_color", "RichTextLabel", TEXT)

	t.set_stylebox("panel", "PopupPanel", box(PANEL, ACCENT, 10, 14))
	t.set_stylebox("panel", "AcceptDialog", box(PANEL, ACCENT, 10, 14))
	t.set_stylebox("embedded_border", "Window", box(PANEL, ACCENT, 10, 14))
	t.set_color("title_color", "Window", TEXT)

	t.set_stylebox("scroll", "VScrollBar", box(BG, BG, 4))
	t.set_stylebox("grabber", "VScrollBar", box(LINE, LINE, 4))
	return t


static func box(bg: Color, border: Color, radius: int, pad: int = 10) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(1)
	s.set_corner_radius_all(radius)
	s.set_content_margin_all(pad)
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
	b.text = text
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
