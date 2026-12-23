class_name TitleScreen
extends Control
## The title screen (Casper, Dec 23: "redo the main menu when you start the
## game to fit in line with the UI we have now", and the hologram: title_holo.gd).
##
## The war room of the ship, dark and empty: two photos of the game's own room
## (env_tools/ui/titlebooth.gd takes them), one with the holotable off and one
## in the light of what stands on it. The hologram's `power` mixes them, so
## the whole room comes and goes with it (a little after it), and a third picture says how close
## everything is, so it gives a little when you move the mouse. On the left
## the same glass and rows as the pause menu.

signal continue_picked
signal new_picked
signal load_picked
signal link_picked
signal credits_picked
signal quit_picked
signal back_picked                    ## Esc

const ART := "res://assets/ui/title/war_room_%s"
## The photo, on a screen 720 high: how wide it is, and where its table stands.
const PHOTO_W := 1720.0
const TABLE_X := 1200.0
const TABLE_AT := 0.71                ## where the table should stand: this far across the screen
const MENU_W := 330.0
const LEFT := 64.0
const ROOM := "
shader_type canvas_item;
uniform sampler2D dark : filter_linear, repeat_disable;
uniform sampler2D lit : filter_linear, repeat_disable;
uniform sampler2D depth : filter_linear, repeat_disable;   // 2 / metres
uniform float power = 0.0;
uniform float red = 0.0;
uniform float sway = 0.0;            // metres your eye has moved to the right
uniform float table = 0.59;          // how close the table is, in the depth picture
varying flat float slide;
void vertex() {
	// (1108 = 720 / 2 / tan(18 degrees), over the photo's 1720)
	slide = sway * 0.5 * 1108.0 / 1720.0;
}
void fragment() {
	// The closest thing that slides onto this spot (as in vn_player.gd).
	float near = 0.9;
	for (int i = 0; i < 18 && texture(depth, UV + vec2(slide * (near - table), 0.0)).r < near; i++) {
		near -= 0.05;
	}
	float over = near + 0.05;
	for (int i = 0; i < 4; i++) {
		float mid = (near + over) * 0.5;
		if (texture(depth, UV + vec2(slide * (mid - table), 0.0)).r < mid) { over = mid; } else { near = mid; }
	}
	vec2 at = UV + vec2(slide * (max(near, 0.0) - table), 0.0);
	vec3 off = texture(dark, at).rgb;
	vec3 glow = max(texture(lit, at).rgb - off, vec3(0.0));
	float all = dot(glow, vec3(0.3, 0.4, 0.3));
	glow = mix(glow, vec3(1.15, 0.24, 0.16) * all, red);
	vec3 c = off + glow * power;
	// Quieter behind the menu, and at the edges of a very wide screen.
	c *= mix(0.34, 1.0, smoothstep(0.16, 0.48, SCREEN_UV.x));
	c *= 1.0 - 0.66 * smoothstep(0.74, 0.82, SCREEN_UV.x) * smoothstep(0.24, 0.12, SCREEN_UV.y);
	c *= smoothstep(0.0, 0.05, UV.x) * smoothstep(1.0, 0.95, UV.x) * mix(1.0, 0.72, smoothstep(0.55, 1.0, UV.y));
	COLOR = vec4(c, 1.0);
}
"

var holo: TitleHolo
var note: Label                       ## the line under the menu
var busy := func() -> bool: return false     ## something is open over the title: the keys are not ours

var _room: TextureRect
var _mat: ShaderMaterial
var _pane: GlassPane
var _menu: VBoxContainer
var _rows: Array = []                 ## [{id, button, icon, label, side}]
var _pick := 0                        ## the row the keys are on
var _tag: Control                     ## the hologram's name, with its line
var _tag_name: Label
var _tag_line: Label
var _t := 0.0
var _light := 0.0                     ## how far the room is lit up


func _ready() -> void:
	UITheme.fill(self)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var black := ColorRect.new()
	black.color = Color("010409")
	black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UITheme.fill(black)
	add_child(black)
	_mat = CineKit.shader_mat(ROOM)
	for k in ["dark", "lit"]:
		_mat.set_shader_parameter(k, _art(k + ".jpg"))
	_mat.set_shader_parameter("depth", _art("depth.png"))
	_room = TextureRect.new()
	_room.texture = _art("dark.jpg")
	_room.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_room.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_room.material = _mat
	add_child(_room)
	holo = TitleHolo.new()
	add_child(holo)
	_build_tag()
	_build_menu()
	var version := UITheme.label(version_text(), 14, Color(UITheme.MUTED, 0.6))
	version.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	version.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	version.offset_left = -20
	version.offset_right = -20
	version.offset_top = -34
	version.offset_bottom = -12
	version.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	add_child(version)
	holo.raised.connect(_name_it)
	resized.connect(_fit)
	_fit()
	refresh()


## The room with nothing on, for the page after this one (the difficulty).
static func still() -> TextureRect:
	var r := TextureRect.new()
	r.texture = _art("dark.jpg")
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UITheme.fill(r)
	return r


static func _art(what: String) -> Texture2D:
	return load(ART % what) if ResourceLoader.exists(ART % what) else null


## The newest version in the changelog ("" when the file isn't there).
static func version_text() -> String:
	var f := FileAccess.open("res://CHANGELOG.md", FileAccess.READ)
	while f != null and not f.eof_reached():
		var l := f.get_line()
		if l.begins_with("## v"):
			return l.substr(3).get_slice(" ", 0).trim_suffix(":")
	return ""


## The photo is as high as the screen; the table stands TABLE_AT across, or as
## near to that as the photo reaches.
func _fit() -> void:
	var s := size.y / 720.0
	var x := maxf(size.x * TABLE_AT, size.x - (PHOTO_W - TABLE_X) * s)
	x = minf(x, TABLE_X * s)
	if size.x > PHOTO_W * s:
		x = (size.x - PHOTO_W * s) * 0.5 + TABLE_X * s     # (wider than the photo)
	_room.position = Vector2(x - TABLE_X * s, 0)
	_room.size = Vector2(PHOTO_W, 720.0) * s
	holo.size = TitleHolo.FIELD * s
	holo.position = Vector2(x - holo.size.x * 0.5, 0)
	_tag.offset_right = minf(0.0, _room.position.x + _room.size.x - size.x)     # (never past the photo)
	_tag.queue_redraw()


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_t += delta
	var mouse := clampf(get_local_mouse_position().x / maxf(size.x, 1.0) - 0.5, -0.5, 0.5)
	var to := mouse * 0.12 + 0.025 * sin(_t * 0.21)
	holo.sway = lerpf(holo.sway, to, 1.0 - exp(-2.2 * delta))
	_mat.set_shader_parameter("sway", holo.sway)
	_light = lerpf(_light, holo.power, 1.0 - exp(-9.0 * delta))
	_mat.set_shader_parameter("power", _light)
	_mat.set_shader_parameter("red", holo.red)
	_tag.modulate.a = _light


# ================================================================ the menu

func _build_menu() -> void:
	var col := VBoxContainer.new()
	col.anchor_top = 0.5
	col.anchor_bottom = 0.5
	col.offset_left = LEFT
	col.offset_right = LEFT + 640.0
	col.offset_top = -330.0
	col.offset_bottom = 330.0
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 0)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(col)
	var t := UITheme.title("Republic Strategist", 60, UITheme.ORANGE)
	t.add_theme_color_override("font_outline_color", Color(0.25, 0.65, 1.0, 0.10))
	t.add_theme_constant_override("outline_size", 14)
	col.add_child(t)
	var sub := UITheme.label("They put something in your head. Find out what, before it wakes.", 18, UITheme.MUTED)
	sub.add_theme_font_override("font", UITheme.font(400))
	col.add_child(sub)
	_gap(col, 26)
	_pane = GlassPane.new(0.05, true, 16)
	_pane.custom_minimum_size.x = MENU_W
	_pane.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	col.add_child(_pane)
	_menu = VBoxContainer.new()
	_menu.add_theme_constant_override("separation", 7)
	_pane.add_child(_menu)
	_row("continue", "play", "Continue", continue_picked)
	_row("new", "flag", "New campaign", new_picked)
	_row("load", "up", "Load game", load_picked)
	_row("link", "person", "Link tracker", link_picked)
	_row("credits", "star", "Credits", credits_picked)
	_row("quit", "x", "Quit", quit_picked)
	Sfx.wire_buttons(_menu)
	_gap(col, 44)
	note = UITheme.label("", 15, UITheme.MUTED, true)
	note.custom_minimum_size = Vector2(460, 22)
	note.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	note.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(note)


func _gap(box: Control, h: float) -> void:
	var g := Control.new()
	g.custom_minimum_size.y = h
	g.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(g)


func _row(id: String, icon: String, text: String, to: Signal) -> void:
	var b := Button.new()
	b.name = id
	b.set_meta("press", "title_press")
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size.y = 46
	b.pressed.connect(func(): to.emit())
	var h := HBoxContainer.new()
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_theme_constant_override("separation", 13)
	UITheme.fill(h)
	h.offset_left = 14
	h.offset_right = -14
	b.add_child(h)
	var i := UITheme.line_icon(icon, 21)
	h.add_child(i)
	var l := UITheme.label(text, 19)
	l.add_theme_font_override("font", UITheme.font(600))
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(l)
	var side := UITheme.label("", 14, UITheme.MUTED)
	side.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(side)
	_menu.add_child(b)
	var at := _rows.size()
	b.mouse_entered.connect(func():
		_pick = at
		_mark())
	_rows.append({"id": id, "button": b, "icon": i, "label": l, "side": side})


## A row's button, by its id ("continue", "new", "load", "link", "credits", "quit").
func row(id: String) -> Button:
	return _rows[_rows.find_custom(func(r): return r.id == id)].button


## Which rows there are now, and what they say on the right.
func refresh() -> void:
	var newest := Saves.newest()
	row("continue").visible = Game.has_save()
	row("load").visible = not Saves.list().is_empty()
	var linked := Game.tracker_path != ""
	for r in _rows:
		match r.id:
			"continue":
				r.side.text = "Turn %d  ·  %s" % [int(newest.get("turn", 1)), Saves.when_text(float(newest.get("saved_at", 0.0)))] if not newest.is_empty() else ""
			"link":
				r.side.text = "Linked" if linked else "Not linked"
	note.text = "Tracker linked: %s" % Game.tracker_path.get_file() if linked \
		else "Tip: drop your clone army tracker export on this window"
	_pick = 0
	_step(0)


func _unhandled_input(event: InputEvent) -> void:
	if not is_visible_in_tree() or not event is InputEventKey or not event.pressed:
		return
	if event.keycode == KEY_ESCAPE:
		back_picked.emit()
	elif busy.call():
		return
	match event.keycode:
		KEY_UP, KEY_W:
			_step(-1)
		KEY_DOWN, KEY_S:
			_step(1)
		KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
			if event.echo:
				return
			(_rows[_pick].button as Button).pressed.emit()
		KEY_ESCAPE:
			pass
		_:
			return
	get_viewport().set_input_as_handled()


## To the next row that is there (0 = this one, or the first one below it).
func _step(by: int) -> void:
	_pick = posmod(_pick + by, _rows.size())
	while not (_rows[_pick].button as Button).visible:
		_pick = posmod(_pick + (by if by != 0 else 1), _rows.size())
	_mark()


## Amber on the row you're on, as in the pause menu.
func _mark() -> void:
	for i in _rows.size():
		var r: Dictionary = _rows[i]
		var on := i == _pick
		var sb: StyleBoxFlat = UITheme.hot_box() if on else UITheme.btn_box()
		if not on:
			sb.bg_color = Color(UITheme.BLUE_DEEP, 0.3)
			sb.border_color = Color(UITheme.BLUE, 0.4)
			sb.set_border_width_all(1)
		for st in ["normal", "hover", "pressed"]:
			(r.button as Button).add_theme_stylebox_override(st, sb)
		(r.icon as TextureRect).modulate = UITheme.AMBER_TEXT if on else UITheme.LINE
		(r.label as Label).add_theme_color_override("font_color", UITheme.AMBER_TEXT if on else UITheme.TEXT)
		(r.side as Label).add_theme_color_override("font_color", Color(UITheme.AMBER_TEXT, 0.8) if on else UITheme.MUTED)


# ================================================================ the hologram's name

func _build_tag() -> void:
	_tag = Control.new()
	_tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UITheme.fill(_tag)
	_tag.draw.connect(_draw_tag)
	add_child(_tag)
	_tag_name = UITheme.title("", 28)
	_tag_line = UITheme.label("", 17, UITheme.MUTED)
	for l in [[_tag_name, 34.0, 38.0], [_tag_line, 78.0, 24.0]]:
		var w: Label = l[0]
		w.anchor_left = 1.0
		w.anchor_right = 1.0
		w.offset_left = -440
		w.offset_right = -40
		w.offset_top = l[1]
		w.offset_bottom = l[1] + l[2]
		w.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		w.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_tag.add_child(w)


func _name_it(show_: Dictionary) -> void:
	var said := TitleHolo.caption(show_)
	_tag_name.text = said[0]
	_tag_line.text = said[1]
	var col := Color("ffd9cf") if show_.get("red", false) else UITheme.TEXT
	_tag_name.add_theme_color_override("font_color", col)
	_tag.queue_redraw()


## A line under the name, down to the light it belongs to.
func _draw_tag() -> void:
	if _tag_name.text == "":
		return
	var wide := maxf(_text_width(_tag_name), _text_width(_tag_line))
	var right := _tag.size.x - 40.0
	var from := Vector2(right - wide - 18.0, 110.0)
	var to := Vector2(minf(holo.position.x + holo.size.x * 0.5 + 120.0, from.x - 20.0), 0)
	to.y = from.y + (from.x - to.x) * 0.55
	if to.y > 210.0:
		to = Vector2(from.x - 100.0 / 0.55, 210.0)
	var col := Color(UITheme.ACCENT if holo.red > 0.5 else UITheme.LINE, 0.7)
	_tag.draw_polyline(PackedVector2Array([Vector2(right, from.y), from, to]), col, 1.5, true)
	_tag.draw_circle(to, 3.0, col)


static func _text_width(l: Label) -> float:
	return l.get_theme_font("font").get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, l.get_theme_font_size("font_size")).x
