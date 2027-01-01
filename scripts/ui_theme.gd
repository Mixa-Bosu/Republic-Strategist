class_name UITheme
extends RefCounted
## The look of every menu, built in code so it's easy to tweak.
## Blue hologram glass: see-through blue panes with a thin pale edge, one soft
## corner and one sharp one, faint scanlines, plain short words in one condensed
## font. Amber means one thing only: this is picked, or it needs you. Red is the
## enemy or something wrong.

const BG := Color("04101c")
const PANEL := Color(0.031, 0.165, 0.29, 0.84)
const PANEL_LIGHT := Color(0.07, 0.32, 0.51, 0.7)
const LINE := Color("9fe0ff")                       # a pane's edge
const BLUE := Color("6fc4ee")                       # a button's edge
const BLUE_DEEP := Color(0.07, 0.32, 0.51, 0.72)    # a button's face
const TEXT := Color("eefaff")
const MUTED := Color("a9d3ea")
const FONT_PATH := "res://assets/fonts/DawnCondensed-%d.ttf"
const ACCENT := Color("ff8d7a")
const GOLD := Color("ffc859")
const ORANGE := Color("d8f3ff")                     # headings and plain highlights: near white (amber is only for "picked" and "needs you")
const AMBER_DEEP := Color(0.43, 0.285, 0.035, 0.82) # behind something picked
const AMBER_TEXT := Color("ffe2a6")
const GREEN := Color("7df0a8")
const GLASS := preload("res://scripts/glass.gdshader")


static var _fonts := {}
static var _glass_mat: ShaderMaterial


## The menu font, 400 to 700: Saira Condensed (SIL Open Font License) with a
## little room between l and a full stop, or "Cpl." reads "CpL"
## (tools/menu_font.py, where its other name comes from too).
static func font(weight: int = 500) -> Font:
	var w := clampi(roundi(weight / 100.0) * 100, 400, 700)
	if not _fonts.has(w):
		var path := FONT_PATH % w
		_fonts[w] = load(path) if ResourceLoader.exists(path) else ThemeDB.fallback_font
	return _fonts[w]


static func build() -> Theme:
	var t := Theme.new()
	t.default_font = font(500)
	t.default_font_size = 16

	t.set_stylebox("panel", "PanelContainer", frame())
	t.set_stylebox("panel", "Panel", frame())

	t.set_stylebox("normal", "Button", btn_box())
	t.set_stylebox("hover", "Button", hover_box())
	t.set_stylebox("pressed", "Button", hot_box())
	t.set_stylebox("hover_pressed", "Button", hot_box())
	var off := btn_box()
	off.bg_color = Color(PANEL, 0.5)
	off.border_color = Color(BLUE, 0.3)
	t.set_stylebox("disabled", "Button", off)
	t.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	t.set_font("font", "Button", font(600))
	t.set_color("font_color", "Button", TEXT)
	t.set_color("font_hover_color", "Button", Color.WHITE)
	t.set_color("font_pressed_color", "Button", AMBER_TEXT)
	t.set_color("font_hover_pressed_color", "Button", AMBER_TEXT)
	t.set_color("font_disabled_color", "Button", Color(MUTED, 0.6))

	t.set_color("font_color", "Label", TEXT)
	t.set_color("default_color", "RichTextLabel", TEXT)
	t.set_font("normal_font", "RichTextLabel", font(500))
	t.set_font("bold_font", "RichTextLabel", font(700))

	var pop := frame(Color(PANEL, 0.96), LINE, 14)
	t.set_stylebox("panel", "PopupPanel", pop)
	t.set_stylebox("panel", "PopupMenu", pop)
	t.set_stylebox("hover", "PopupMenu", hot_box())
	t.set_stylebox("panel", "AcceptDialog", pop)
	t.set_stylebox("embedded_border", "Window", pop)
	t.set_color("title_color", "Window", TEXT)

	t.set_stylebox("normal", "LineEdit", box(Color(0.02, 0.1, 0.18, 0.85), BLUE, 0, 8))
	t.set_stylebox("focus", "LineEdit", box(Color(0.02, 0.1, 0.18, 0.85), GOLD, 0, 8))
	t.set_stylebox("normal", "OptionButton", btn_box())
	t.set_stylebox("hover", "OptionButton", hover_box())
	t.set_stylebox("pressed", "OptionButton", hot_box())

	for st in ["VScrollBar", "HScrollBar"]:
		t.set_stylebox("scroll", st, box(Color(LINE, 0.1), Color.TRANSPARENT, 3, 2))
		t.set_stylebox("grabber", st, box(Color(BLUE, 0.7), Color.TRANSPARENT, 3, 2))
		t.set_stylebox("grabber_highlight", st, box(LINE, Color.TRANSPARENT, 3, 2))
		t.set_stylebox("grabber_pressed", st, box(GOLD, Color.TRANSPARENT, 3, 2))
	var track := StyleBoxFlat.new()
	track.bg_color = Color(LINE, 0.25)
	track.set_corner_radius_all(4)
	var full := StyleBoxFlat.new()
	full.bg_color = LINE
	full.set_corner_radius_all(4)
	t.set_stylebox("background", "ProgressBar", track)
	t.set_stylebox("fill", "ProgressBar", full)
	t.set_stylebox("panel", "TooltipPanel", frame(Color(PANEL, 0.96), LINE, 8))
	t.set_color("font_color", "TooltipLabel", TEXT)
	return t


## A plain sheet of glass: a small sharp corner top left and bottom right, a
## soft one top right and bottom left. radius = the soft corner (0 = 10).
static func box(bg: Color, border: Color, radius: int = 0, pad: int = 10) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(1 if border.a > 0.0 else 0)
	var soft := radius if radius > 0 else 10
	s.corner_radius_top_left = mini(3, soft)
	s.corner_radius_bottom_right = mini(3, soft)
	s.corner_radius_top_right = soft
	s.corner_radius_bottom_left = soft
	s.corner_detail = 6
	s.anti_aliasing = true
	s.set_content_margin_all(pad)
	return s


## A pane: thicker pale edge and a big soft corner. Every PanelContainer
## with this box gets the scanlines by itself (see watch).
static func frame(bg: Color = PANEL, border: Color = LINE, pad: int = 12) -> StyleBoxFlat:
	var s := box(bg, border, 18, pad)
	s.set_border_width_all(2)
	s.set_meta("glass", true)
	return s


## The box somebody's words stand in: the same glass, nearly solid, so the
## words hold up in the dark bunks and in the white medbay. It can point at
## whoever is talking (SpeechShape).
static func speech_box(pad: int = 10, bg: Color = Color(PANEL, 0.93), border: Color = LINE) -> SpeechShape:
	var s := SpeechShape.new()
	s.bg_color = bg
	s.border_color = border
	s.set_content_margin_all(pad)
	s.set_meta("glass", true)
	return s


## A box of words next to somebody's picture, its point at his face. `up`: how
## far down that is from the top of the box.
static func said_beside(row: Container, up: float, pad: int = 16, left := true) -> PanelContainer:
	var p := PanelContainer.new()
	var look := speech_box(pad, Color(PANEL, 0.9), BLUE)
	p.add_theme_stylebox_override("panel", look)
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p.resized.connect(func(): look.point_at(SpeechShape.LEFT if left else SpeechShape.RIGHT, Vector2(-99.0 if left else p.size.x + 99.0, up), p))
	row.add_child(p)
	return p


## A dark field inside a pane: a card, a seat, a row.
static func inset(pad: int = 10) -> StyleBoxFlat:
	return box(Color(BG, 0.45), Color(LINE, 0.45), 10, pad)


## A normal button: a lighter blue pane.
static func btn_box(pad: int = 10) -> StyleBoxFlat:
	var s := box(BLUE_DEEP, BLUE, 11, pad)
	s.set_border_width_all(2)
	s.content_margin_top = minf(pad, 7)
	s.content_margin_bottom = minf(pad, 7)
	return s


## Under the mouse: the same button, lit up.
static func hover_box(pad: int = 10) -> StyleBoxFlat:
	var s := btn_box(pad)
	s.bg_color = Color(0.13, 0.46, 0.68, 0.88)
	s.border_color = Color("d8f3ff")
	return s


## Picked, or the thing to press next: amber glass.
static func hot_box(bg: Color = AMBER_DEEP, pad: int = 10) -> StyleBoxFlat:
	var s := btn_box(pad)
	s.bg_color = Color(AMBER_DEEP, maxf(bg.a, 0.82))
	s.border_color = GOLD
	return s


## Make a button the amber one: the next thing to do.
static func call_to(b: Button, on := true) -> Button:
	for st in ["normal", "hover", "pressed", "hover_pressed"]:
		if on:
			var sb := hot_box()
			if st == "hover":
				sb.bg_color = Color(0.6, 0.41, 0.07, 0.92)
			b.add_theme_stylebox_override(st, sb)
		else:
			b.remove_theme_stylebox_override(st)
	for c in ["font_color", "font_hover_color", "font_pressed_color"]:
		if on:
			b.add_theme_color_override(c, AMBER_TEXT if c != "font_hover_color" else Color.WHITE)
		else:
			b.remove_theme_color_override(c)
	return b


## A flat tab button (Armoury, Army, ship sheet). Every state keeps the same
## padding, so the text never gets squeezed on hover.
static func tab_style(b: Button, on: bool) -> void:
	b.set_meta("press", "ui_tab")      # (Sfx: a page turned, not a click)
	var hot := hot_box(AMBER_DEEP, 8)
	var idle := btn_box(8)
	idle.bg_color = Color(BLUE_DEEP, 0.35)
	idle.border_color = Color(BLUE, 0.45)
	var faint := hover_box(8)
	for sb in [hot, idle, faint]:
		sb.content_margin_left = 12
		sb.content_margin_right = 12
		sb.content_margin_top = 6
		sb.content_margin_bottom = 6
	for st in ["normal", "hover", "pressed", "hover_pressed", "focus", "disabled"]:
		var use: StyleBox = hot if on else (faint if st in ["hover", "hover_pressed", "pressed"] else idle)
		b.add_theme_stylebox_override(st, use)
	b.add_theme_color_override("font_color", AMBER_TEXT if on else MUTED)
	b.add_theme_color_override("font_hover_color", AMBER_TEXT if on else TEXT)
	b.add_theme_color_override("font_pressed_color", AMBER_TEXT)
	b.add_theme_color_override("font_focus_color", AMBER_TEXT if on else MUTED)


## A small amber "!" on a button's corner: something waits behind it.
static func badge(b: Button, on: bool) -> void:
	var mark := b.get_node_or_null("Badge") as Control
	if mark == null and on:
		mark = key_cap("!", GOLD, 12)
		mark.name = "Badge"
		mark.set_anchors_preset(Control.PRESET_TOP_RIGHT)
		mark.grow_horizontal = Control.GROW_DIRECTION_BEGIN
		mark.offset_left = 7
		mark.offset_right = 7
		mark.offset_top = -8
		mark.offset_bottom = -8
		b.add_child(mark)
	if mark != null:
		mark.visible = on


## Scanlines on every pane, wherever it's built: main.gd calls this once and
## each PanelContainer with a glass box picks the shader up as it appears.
static func watch(tree: SceneTree) -> void:
	tree.node_added.connect(func(n: Node):
		if n is PanelContainer and not n.is_node_ready():      # (not one that's only been moved)
			n.ready.connect(_glaze.bind(n), CONNECT_ONE_SHOT))


static func _glaze(p: PanelContainer) -> void:
	if p.material == null and not p.use_parent_material and p.get_theme_stylebox("panel").has_meta("glass"):
		p.material = glass_material()


static func glass_material() -> ShaderMaterial:
	if _glass_mat == null:
		_glass_mat = ShaderMaterial.new()
		_glass_mat.shader = GLASS
	return _glass_mat


## Our own icons (assets/ui/icons, drawn for the game).
static func icon_tex(id: String) -> Texture2D:
	var path := "res://assets/ui/icons/%s.png" % id
	return load(path) if ResourceLoader.exists(path) else null


static func icon(id: String, px: int = 22) -> TextureRect:
	return _pic(icon_tex(id), px)


## The glass look's line icons (assets/ui/glass, white, tinted here).
static func line_tex(id: String) -> Texture2D:
	var path := "res://assets/ui/glass/%s.svg" % id
	return load(path) if ResourceLoader.exists(path) else null


static func line_icon(id: String, px: int = 22, col: Color = TEXT) -> TextureRect:
	var r := _pic(line_tex(id), px)
	r.modulate = col
	return r


static func _pic(tex: Texture2D, px: int) -> TextureRect:
	var r := TextureRect.new()
	r.texture = tex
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
	if size >= 20:
		l.add_theme_font_override("font", font(700))      # headings and big numbers
	if wrap:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


static func button(text: String, on_press: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.pressed.connect(on_press)
	return b


## A button with a line icon in front of its words.
static func icon_button(id: String, text: String, on_press: Callable, px: int = 20) -> Button:
	var b := button(text, on_press)
	b.icon = line_tex(id)
	b.expand_icon = false
	b.add_theme_constant_override("icon_max_width", px)
	b.add_theme_constant_override("h_separation", 8)
	b.focus_mode = Control.FOCUS_NONE
	return b


## A key cap: which key does this.
static func key_cap(text: String, col: Color = Color("d8f3ff"), px: int = 15) -> PanelContainer:
	var p := PanelContainer.new()
	var s := StyleBoxFlat.new()
	s.bg_color = col
	s.set_corner_radius_all(4)
	s.content_margin_left = 7
	s.content_margin_right = 7
	s.content_margin_top = 1
	s.content_margin_bottom = 2
	p.add_theme_stylebox_override("panel", s)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var l := label(text, px, Color("06263c"))
	l.add_theme_font_override("font", font(700))
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(l)
	return p


## A button that says which key does it: a key cap, then the words.
static func key_button(key: String, text: String, on: Callable) -> Button:
	var b := button("", on)
	b.focus_mode = Control.FOCUS_NONE
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 9)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var cap := key_cap(key, Color("d8f3ff"), 14)
	cap.custom_minimum_size.x = 22
	row.add_child(cap)
	var l := label(text, 17)
	l.add_theme_font_override("font", font(600))
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(l)
	b.add_child(row)
	fill(row)
	row.offset_left = 13
	key_fit(b)
	b.custom_minimum_size.y = 44
	return b


## As wide as a key button's words ask for (again, when they change).
static func key_fit(b: Button) -> void:
	b.custom_minimum_size.x = b.get_child(0).get_combined_minimum_size().x + 26


## A heading: heavier than the text round it.
static func title(text: String, size: int = 24, col: Color = TEXT) -> Label:
	var l := label(text, size, col)
	l.add_theme_font_override("font", font(700))
	return l


# ---- Kenney "UI Pack: Sci-fi" (CC0, kenney.nl) pieces, tinted to fit.

const KENNEY := "res://assets/ui/kenney/"
static var _kfont: Font


## Name plates and big numbers: the menu font at its heaviest (it was
## Kenney's until the glass look: one font family now).
static func kfont() -> Font:
	return font(700)


## A thin progress bar: colour "blue", "gold", "green" or "red".
static func bar(colour: String = "blue", h: float = 8.0) -> TextureProgressBar:
	var b := TextureProgressBar.new()
	b.texture_under = _pill()
	b.texture_progress = _pill()
	b.tint_under = Color(LINE, 0.25)
	b.tint_progress = {"gold": GOLD, "green": GREEN, "red": ACCENT}.get(colour, LINE)
	b.nine_patch_stretch = true
	b.stretch_margin_left = 4
	b.stretch_margin_right = 4
	b.stretch_margin_top = 4
	b.stretch_margin_bottom = 4
	b.custom_minimum_size = Vector2(80, minf(h, 10.0) + 2.0)      # (the picture's clear rim)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.max_value = 100
	b.mouse_filter = Control.MOUSE_FILTER_PASS
	return b


static var _pill_tex: ImageTexture
static var _slabs := {}


## A plain bar of one colour with smooth edges, for whoever draws his own: one
## box a colour, kept.
static func slab(col: Color, radius := 2) -> StyleBoxFlat:
	var key := [col, radius]
	if not _slabs.has(key):
		var s := StyleBoxFlat.new()
		s.bg_color = col
		s.set_corner_radius_all(radius)
		s.corner_detail = 3
		_slabs[key] = s
	return _slabs[key]


## A thin line across a pane.
static func rule(col := Color(BLUE, 0.45), h := 2.0) -> Panel:
	var p := Panel.new()
	p.custom_minimum_size.y = h
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_theme_stylebox_override("panel", slab(col, 0))
	return p


## Puts a column into a ScrollContainer with room between it and the bar.
## keep = the room stays when there is nothing to scroll.
static func scroll_into(sc: ScrollContainer, col: Control, keep := false, gap := 8) -> void:
	var pad := MarginContainer.new()
	pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pad.size_flags_vertical = col.size_flags_vertical
	sc.add_child(pad)
	pad.add_child(col)
	var bar := sc.get_v_scroll_bar()
	var fit := func(): pad.add_theme_constant_override("margin_right", gap if keep or bar.visible else 0)
	bar.visibility_changed.connect(fit)
	fit.call()


## A small white rounded square the bars stretch. One clear pixel all round, or
## a bar in a leaning pane has steps along its edge.
static func _pill() -> ImageTexture:
	if _pill_tex == null:
		var img := Image.create(10, 10, false, Image.FORMAT_RGBA8)
		for y in 10:
			for x in 10:
				var d := (Vector2(x, y) - Vector2(4.5, 4.5)).abs() - Vector2(1.0, 1.0)
				var r := Vector2(maxf(d.x, 0.0), maxf(d.y, 0.0)).length()
				img.set_pixel(x, y, Color(1, 1, 1, clampf(3.0 - r, 0.0, 1.0)))
		_pill_tex = ImageTexture.create_from_image(img)
	return _pill_tex


## The frame round a portrait or a talk (it was a Kenney plate). The tint
## is only kept so old calls read the same.
static func kpanel(_tint: Color, pad: int = 12) -> StyleBoxFlat:
	return frame(PANEL, LINE, pad)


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
