class_name VetHud
extends CanvasLayer
## What is on the glass in the playable parts of the Christophsis chapter, in
## the game's blue glass: the goal at the top left, as in a ground battle; the
## filters at the bottom left, a leaning pane with each man's bust; the sniper
## at the bottom right, a sight that runs empty; radio lines at the bottom, one
## prompt over them, and what happens to the whole picture (a hit, a black-out,
## a fade).
##
##   hud.goal("Reach the lift", "12 m")
##   hud.filters([["You", 71], ["Halves", 66]])
##   hud.clock("Roof", 95.0)                                   under the filters: minutes and seconds, or hud.clock() for none
##   hud.radio("pilot", "Pilot", "Just stretching my legs!")   queued, one after another
##   hud.sniper("Run", 0.7, "2.1 s", UITheme.GREEN)            or hud.sniper() for none
##   hud.prompt("E", "Take the docket")                        or hud.prompt() for none
##   hud.checkpoint("The gate")                                at the top, for a moment
##   hud.hit(); hud.flash(Color.WHITE); await hud.fade_out(); hud.fade_in()

const LOW := 40.0              # a filter under this is gold, under VERY_LOW red
const VERY_LOW := 15.0
const HOLD := 1.1              # seconds a radio line stays once it is said
const EDGE := 24.0             # from the edge of the screen, as in a ground battle

var _root: Control
var _goal: PanelContainer
var _goal_icon: TextureRect
var _goal_text: Label
var _goal_more: Label
var _goal_col: VBoxContainer
var _goals: Array = []
var _filters: GlassPane
var _air_col: VBoxContainer
var _rows := {}                # name -> _Air
var _clock: HBoxContainer
var _clock_text: Label
var _clock_left: Label
var _shot: _Sight
var _strip: PanelContainer
var _strip_who: Label
var _strip_text: Label
var _queue: Array = []
var _line: Speech
var _left := 0.0
var _prompt: PanelContainer
var _prompt_row: HBoxContainer
var _prompt_sig := ""
var _mark: PanelContainer      # "Checkpoint", and which
var _mark_text: Label
var _mark_tw: Tween
var _tint: ColorRect
var _edge: ColorRect
var _black: ColorRect
var _hurt := 0.0
var _low := 0.0                # how dark and red the edge is while you run out of air
var _t := 0.0


func _init() -> void:
	layer = 40
	_root = Control.new()
	_root.theme = UITheme.build()
	_root.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)
	_edge = ColorRect.new()
	_edge.set_anchors_preset(Control.PRESET_FULL_RECT)
	_edge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_edge.material = CineKit.shader_mat("shader_type canvas_item; uniform float k = 0.0; uniform vec3 c = vec3(0.9, 0.08, 0.05); void fragment() { vec2 p = UV * 2.0 - 1.0; float r = smoothstep(0.55, 1.45, length(p)); COLOR = vec4(c, r * k); }")
	_root.add_child(_edge)
	_tint = _sheet(Color(1, 1, 1, 0))
	_build_goal()
	_build_filters()
	_shot = _Sight.new()
	_shot.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	_shot.offset_left = -EDGE - _Sight.WIDE
	_shot.offset_top = -EDGE - _Sight.HIGH
	_shot.offset_right = -EDGE
	_shot.offset_bottom = -EDGE
	_shot.visible = false
	_root.add_child(_shot)
	_strip = PanelContainer.new()
	_strip.add_theme_stylebox_override("panel", UITheme.speech_box(13))
	_strip.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_strip.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_strip.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_strip.offset_bottom = -26
	_strip.offset_top = -26
	_strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_strip.visible = false
	var words := VBoxContainer.new()
	words.add_theme_constant_override("separation", 0)
	_strip.add_child(words)
	_strip_who = UITheme.title("", 15, UITheme.MUTED)
	words.add_child(_strip_who)
	_strip_text = _lab("", 20)
	_strip_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_strip_text.custom_minimum_size.x = 500
	words.add_child(_strip_text)
	_root.add_child(_strip)
	_prompt = PanelContainer.new()
	var smoke := StyleBoxFlat.new()
	smoke.bg_color = Color(0.01, 0.07, 0.13, 0.62)
	smoke.set_corner_radius_all(8)
	smoke.content_margin_left = 10
	smoke.content_margin_right = 14
	smoke.content_margin_top = 6
	smoke.content_margin_bottom = 7
	_prompt.add_theme_stylebox_override("panel", smoke)
	_prompt.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_prompt.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_prompt.offset_top = -184
	_prompt.offset_bottom = -146
	_prompt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_prompt.visible = false
	_prompt_row = HBoxContainer.new()
	_prompt_row.add_theme_constant_override("separation", 10)
	_prompt_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_prompt.add_child(_prompt_row)
	_root.add_child(_prompt)
	_build_mark()
	_black = _sheet(Color(0, 0, 0, 0))


## The same box as in a ground battle: an amber icon, the goal, what's left.
func _build_goal() -> void:
	_goal = PanelContainer.new()
	_goal.add_theme_stylebox_override("panel", UITheme.frame(Color(UITheme.PANEL, 0.88), UITheme.LINE, 12))
	_goal.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_goal.position = Vector2(EDGE, 20)
	_goal.custom_minimum_size.x = 220
	_goal.visible = false
	_root.add_child(_goal)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	_goal.add_child(row)
	_goal_icon = UITheme.line_icon("mark", 30, UITheme.GOLD)
	row.add_child(_goal_icon)
	_goal_col = VBoxContainer.new()
	_goal_col.add_theme_constant_override("separation", 1)
	_goal_col.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(_goal_col)
	_goal_text = UITheme.title("", 19)
	_goal_col.add_child(_goal_text)
	_goal_more = UITheme.label("", 15, UITheme.MUTED)
	_goal_col.add_child(_goal_more)


## Where that is on the screen, for whatever else wants the corner.
func goal_rect() -> Rect2:
	return Rect2(_goal.position, _goal.size) if _goal.visible else Rect2()


func _build_mark() -> void:
	_mark = PanelContainer.new()
	_mark.add_theme_stylebox_override("panel", UITheme.frame(Color(UITheme.PANEL, 0.88), UITheme.LINE, 12))
	_mark.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_mark.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_mark.offset_top = 20
	_mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mark.visible = false
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	_mark.add_child(row)
	row.add_child(UITheme.line_icon("done", 28, UITheme.GREEN))
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 0)
	row.add_child(col)
	col.add_child(UITheme.label("Checkpoint", 14, UITheme.MUTED))
	_mark_text = UITheme.title("", 19)
	col.add_child(_mark_text)
	_root.add_child(_mark)


## He got somewhere, and goes on from there if anything happens to him.
func checkpoint(where: String) -> void:
	_mark_text.text = where
	_mark.size = Vector2.ZERO
	_mark.visible = true
	_mark.modulate.a = 0.0
	if _mark_tw != null:
		_mark_tw.kill()
	_mark_tw = create_tween()
	_mark_tw.tween_property(_mark, "modulate:a", 1.0, 0.25)
	_mark_tw.tween_interval(2.2)
	_mark_tw.tween_property(_mark, "modulate:a", 0.0, 0.6)
	_mark_tw.tween_callback(_mark.hide)
	Sfx.play("capture_step", -8.0)


func _build_filters() -> void:
	_filters = GlassPane.new(0.06, false, 9)
	_filters.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	_filters.offset_left = EDGE
	_filters.offset_top = -EDGE
	_filters.offset_bottom = -EDGE
	_filters.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_filters.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_filters.visible = false
	_root.add_child(_filters)
	_air_col = VBoxContainer.new()
	_air_col.add_theme_constant_override("separation", 3)
	_filters.add_child(_air_col)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 7)
	top.add_child(UITheme.line_icon("filter", 15, UITheme.MUTED))
	top.add_child(UITheme.label("Filters", 13, UITheme.MUTED))
	_air_col.add_child(top)
	_clock = HBoxContainer.new()
	_clock.add_theme_constant_override("separation", 7)
	_clock.add_child(UITheme.line_icon("cutter", 18, UITheme.GOLD))
	_clock_text = UITheme.label("", 16)
	_clock_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_clock.add_child(_clock_text)
	_clock_left = UITheme.title("", 20, UITheme.GOLD)
	_clock.add_child(_clock_left)
	_clock.visible = false
	_air_col.add_child(_clock)


func _sheet(col: Color) -> ColorRect:
	var r := ColorRect.new()
	r.color = col
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(r)
	return r


static func _lab(text: String, size: int, col := UITheme.TEXT) -> Label:
	var l := UITheme.label(text, size, col)
	l.add_theme_font_override("font", UITheme.font(600))
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


static func _bar(wide := 128.0) -> ProgressBar:
	var b := ProgressBar.new()
	b.show_percentage = false
	b.max_value = 1.0
	b.step = 0.0
	b.custom_minimum_size = Vector2(wide, 8)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_theme_stylebox_override("background", UITheme.box(Color(UITheme.LINE, 0.16), Color(0, 0, 0, 0), 0, 0))
	b.add_theme_stylebox_override("fill", UITheme.box(UITheme.TEXT, Color(0, 0, 0, 0), 0, 0))
	return b


## Words as the rest of the game writes them ("STAY LOW" comes out as "Stay
## low", a number stays a number).
static func _plain(text: String) -> String:
	if text != text.to_upper() or text.length() < 2 or text.contains("-") or text.contains("/") or text == "WASD":
		return text
	return text.left(1) + text.substr(1).to_lower()


# ================================================================ the corners

## The goal, and what is left of it ("12 m"). "" = none.
func goal(text: String, more := "") -> void:
	if text != _goal_text.text and text != "":
		if _goal.visible:
			Sfx.play("ui_tab", -8.0)
		_goal.modulate.a = 0.0
		create_tween().tween_property(_goal, "modulate:a", 1.0, 0.35)
	_goal.visible = text != ""
	_goal_text.text = text
	_goal_more.text = more
	_goal_more.visible = more != ""
	_goal_icon.texture = UITheme.line_tex(_goal_pic(text))
	_goal.size = Vector2.ZERO


static func _goal_pic(text: String) -> String:
	var t := text.to_lower()
	for e in [["lift", "lift"], ["door", "door"], ["get in", "door"], ["go in", "door"], ["pilot", "person"], ["stay with", "person"], ["aboard", "ship"], ["ship", "ship"], ["fly", "ship"], ["engine", "ship"], ["climb", "ship"], ["droid", "droid"], ["docket", "book"], ["1140", "map"]]:
		if t.contains(e[0]):
			return e[1]
	return "mark"


## Several goals: [["Get the docket", true], ["Get to the door", false], ...]
func goals(rows: Array) -> void:
	for l: Control in _goals:
		_goal_col.remove_child(l)
		l.queue_free()
	_goals.clear()
	_goal.visible = not rows.is_empty()
	_goal_more.visible = false
	_goal_text.visible = rows.is_empty()
	_goal_icon.texture = UITheme.line_tex("mark")
	for r in rows:
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 8)
		var extra := String(r[0]).begins_with("Optional")
		h.add_child(UITheme.line_icon("done" if r[1] else "todo", 18, UITheme.GREEN if r[1] else (UITheme.MUTED if extra else UITheme.TEXT)))
		var l := UITheme.title(String(r[0]), 17)
		l.add_theme_color_override("font_color", UITheme.GREEN if r[1] else (UITheme.MUTED if extra else UITheme.TEXT))
		h.add_child(l)
		_goal_col.add_child(h)
		_goals.append(h)
	_goal_col.move_child(_goal_more, -1)
	_goal.size = Vector2.ZERO


## What is left in each helmet: [[name, 0-100], ...]. [] = none.
func filters(rows: Array) -> void:
	for who in _rows.keys():
		if not rows.any(func(r): return _plain(String(r[0])) == who):
			_air_col.remove_child(_rows[who])
			(_rows[who] as Control).queue_free()
			_rows.erase(who)
	for r in rows:
		var who := _plain(String(r[0]))
		if not _rows.has(who):
			var a := _Air.new(who)
			_air_col.add_child(a)
			_rows[who] = a
		(_rows[who] as _Air).left(float(r[1]))
	_air_col.move_child(_clock, -1)
	_panes()


## How long till something happens ("Roof", 95 s), under the filters.
func clock(what := "", secs := 0.0) -> void:
	_clock.visible = what != ""
	_clock_text.text = what
	var s := maxi(0, ceili(secs))
	_clock_left.text = "%d:%02d" % [floori(s / 60.0), s % 60]
	_clock_left.add_theme_color_override("font_color", UITheme.GOLD if s > 20 else UITheme.ACCENT)
	_panes()


func _panes() -> void:
	_filters.visible = not _rows.is_empty() or _clock.visible
	(_air_col.get_child(0) as Control).visible = not _rows.is_empty()
	_filters.size = Vector2.ZERO


## The man with the rifle: a word (Run, Wait), how full the ring is, a number.
func sniper(word := "", k := 0.0, more := "", col := UITheme.TEXT) -> void:
	_shot.visible = word != ""
	if word != "":
		_shot.tell(_plain(word), k, more, col)


## One key and what it does, over the radio strip. No key = just the words.
func prompt(key := "", text := "") -> void:
	if _prompt_sig == key + "|" + text:
		return
	_prompt_sig = key + "|" + text
	for c in _prompt_row.get_children():
		_prompt_row.remove_child(c)
		c.queue_free()
	_prompt.visible = key != "" or text != ""
	if key != "":
		_prompt_row.add_child(UITheme.key_cap(_plain(key)))
	if text != "":
		_prompt_row.add_child(_lab(text, 19))
	_prompt.size = Vector2.ZERO


## One man's filter: his bust, his name, ten lamps and the number.
class _Air extends Control:
	const HIGH := 34.0
	const WIDE := 172.0
	var _name := ""
	var _k := 100.0
	var _bust: TextureRect
	var _t := 0.0

	func _init(who: String) -> void:
		_name = who
		custom_minimum_size = Vector2(WIDE, HIGH)
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		var him := _who(who)
		_bust = HoloHeads.bust(him, 32) if not him.is_empty() else UITheme.line_icon("person", 24, UITheme.LINE)
		_bust.position = Vector2(0, 1) if not him.is_empty() else Vector2(4, 5)
		_bust.size = Vector2(32, 32) if not him.is_empty() else Vector2(24, 24)
		add_child(_bust)

	static func _who(called: String) -> Dictionary:
		if called in ["You", "General"]:
			return {"look": LiveLooks.you()}
		for r in ["first", "second", "pilot"]:
			if Veteran.name_of(r) == called:
				return Veteran.man(r)
		return {}

	func left(k: float) -> void:
		k = clampf(k, 0.0, 100.0)
		if not is_equal_approx(k, _k):
			_k = k
			queue_redraw()

	func _process(delta: float) -> void:
		_t += delta
		if _k <= VetHud.VERY_LOW:
			queue_redraw()

	func _draw() -> void:
		var col := UITheme.LINE if _k > VetHud.LOW else (UITheme.GOLD if _k > VetHud.VERY_LOW else UITheme.ACCENT)
		if _k <= VetHud.VERY_LOW:
			col = col.lerp(Color.WHITE, 0.35 * (0.5 + 0.5 * sin(_t * 7.0)))
		if _k <= VetHud.VERY_LOW and _bust.texture is ImageTexture:
			_bust.modulate = HoloHeads.HURT
		var f := UITheme.font(600)
		draw_string(f, Vector2(40, 15), _name, HORIZONTAL_ALIGNMENT_LEFT, 92, 15, UITheme.TEXT)
		draw_string(UITheme.font(700), Vector2(WIDE - 40, 16), "%d%%" % ceili(_k), HORIZONTAL_ALIGNMENT_RIGHT, 40, 16, UITheme.TEXT if _k > VetHud.LOW else col)
		var w := (WIDE - 40.0 - 9 * 2.0) / 10.0
		for i in 10:
			var full := clampf(_k / 10.0 - i, 0.0, 1.0)
			var r := Rect2(40 + i * (w + 2.0), 23, w, 6)
			draw_rect(r, Color(UITheme.LINE, 0.16))
			if full > 0.0:
				draw_rect(Rect2(r.position, Vector2(w * full, 6)), col)


## The sniper: his sight. The ring runs empty (your time to run), or fills up
## (his time to aim), the word in it says what to do.
class _Sight extends Control:
	const WIDE := 196.0
	const HIGH := 196.0
	var _word := ""
	var _k := 0.0
	var _more := ""
	var _col := UITheme.TEXT
	var _t := 0.0

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func tell(word: String, k: float, more: String, col: Color) -> void:
		if word != _word:
			_t = 0.0
		_word = word
		_k = clampf(k, 0.0, 1.0)
		_more = more
		_col = col

	func _process(delta: float) -> void:
		if visible:
			_t += delta
			queue_redraw()

	func _draw() -> void:
		var c := Vector2(WIDE, HIGH) / 2.0
		var r := 80.0
		draw_circle(c, r + 10.0, Color(UITheme.PANEL, 0.80))
		draw_arc(c, r + 10.0, 0, TAU, 72, Color(UITheme.LINE, 0.85), 2.0, true)
		# his cross hairs, not through the words
		for i in 4:
			var d := Vector2.RIGHT.rotated(i * PI / 2.0)
			draw_line(c + d * (r - 14.0), c + d * (r + 18.0), Color(UITheme.LINE, 0.9), 2.0, true)
		for i in 60:
			if i % 15 == 0:
				continue
			var d := Vector2.UP.rotated(i * TAU / 60.0)
			var on := i / 60.0 < _k
			draw_line(c + d * (r - 7.0), c + d * (r + 3.0), _col if on else Color(UITheme.LINE, 0.22), 3.0, true)
		# a beat when the word changes, and while he has you
		var big := 1.0 + 0.22 * exp(-_t * 9.0)
		if _col == UITheme.ACCENT:
			big += 0.05 * sin(_t * 16.0)
		var f := UITheme.font(700)
		var px := int((38 if _word.length() < 6 else 27) * big)
		var wide := f.get_string_size(_word, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
		draw_string(f, c + Vector2(-wide / 2.0, px * 0.34 - (7.0 if _more != "" else 0.0)), _word, HORIZONTAL_ALIGNMENT_LEFT, -1, px, _col)
		if _more != "":
			var w2 := f.get_string_size(_more, HORIZONTAL_ALIGNMENT_LEFT, -1, 19).x
			draw_string(f, c + Vector2(-w2 / 2.0, 31), _more, HORIZONTAL_ALIGNMENT_LEFT, -1, 19, UITheme.TEXT)
		draw_string(UITheme.font(600), c + Vector2(-60, -34), "Sniper", HORIZONTAL_ALIGNMENT_CENTER, 120, 14, UITheme.MUTED)


# ================================================================ the radio

## Say a line over the radio strip. voice: whose hum it is ("" = nobody's).
## They wait their turn; now = cut in.
func radio(voice: String, who: String, text: String, now := false, db := 0.0) -> void:
	if now:
		hush()
	_queue.append([voice, who, text, db])


## Somebody you hear without the radio. how: what Speech takes ("at": where he is).
func voice_from(voice: String, who: String, text: String, how: Dictionary) -> void:
	_queue.append([voice, who, text, how])


func hush() -> void:
	_queue.clear()
	if _line != null:
		_line.stop()
	_line = null
	_left = 0.0
	_strip.visible = false


func talking() -> bool:
	return _line != null or not _queue.is_empty()


func _talk(delta: float) -> void:
	if _line == null:
		if _queue.is_empty():
			return
		var e: Array = _queue.pop_front()
		_strip_who.text = String(e[1])
		_strip_who.visible = e[1] != ""
		_strip.visible = true
		_line = Speech.type_out(_strip_text, e[0], e[2], e[3] if e[3] is Dictionary else {"radio": true, "db": float(e[3])})
		_left = HOLD + String(e[2]).length() * 0.012
	elif _line.typing():
		_line.tick(delta)
	else:
		_line.tick(delta)
		_left -= delta
		if _left <= 0.0:
			_line = null
			_strip.visible = not _queue.is_empty()


# ================================================================ the whole picture

## He was hit, or you were: red round the edge for a moment.
func hit(k := 1.0) -> void:
	_hurt = maxf(_hurt, k)


## 0 to 1: the edge closes in and stays (the last of a filter).
func dark(k: float) -> void:
	_low = clampf(k, 0.0, 1.0)


func flash(col := Color.WHITE, secs := 0.3, strength := 0.9) -> void:
	_tint.color = Color(col.r, col.g, col.b, strength)
	create_tween().tween_property(_tint, "color:a", 0.0, secs)


func fade_out(secs := 0.6) -> void:
	var tw := create_tween()
	tw.tween_property(_black, "color:a", 1.0, secs)
	await tw.finished


func fade_in(secs := 0.6) -> void:
	_black.color.a = 1.0
	var tw := create_tween()
	tw.tween_property(_black, "color:a", 0.0, secs)
	await tw.finished


func black(on := true) -> void:
	_black.color.a = 1.0 if on else 0.0


## As big as the rest of the game's words, whatever it is drawn into. The
## picture of a scene has as many pixels as the screen and the quality ask for:
## unscaled, everything here comes out twice as big on a small one and half as
## big on a large one.
func _fits() -> void:
	if not is_inside_tree():
		return
	var vp := get_viewport()
	var big := vp.get_visible_rect().size
	var k := 1.0 if vp is Window else big.y / maxf(get_tree().root.get_visible_rect().size.y, 1.0)
	if is_equal_approx(k, scale.x) and _root.size.is_equal_approx(big / k):
		return
	scale = Vector2.ONE * k
	_root.size = big / k
	if not vp is Window:
		vp.oversampling_override = k          # (its letters drawn at the size they are seen at)


func _enter_tree() -> void:
	_fits()


func _process(delta: float) -> void:
	_t += delta
	_fits()
	_talk(delta)
	_hurt = move_toward(_hurt, 0.0, delta * 1.3)
	var k := maxf(_hurt, _low * (0.75 + 0.12 * sin(_t * 3.1)))
	(_edge.material as ShaderMaterial).set_shader_parameter("k", k)
	(_edge.material as ShaderMaterial).set_shader_parameter("c", Vector3(0.9, 0.08, 0.05).lerp(Vector3(0.02, 0.01, 0.02), 0.0 if _hurt >= _low else 0.8))
