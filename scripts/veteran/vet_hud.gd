class_name VetHud
extends CanvasLayer
## What is on the glass in the playable parts of the Christophsis chapter: the
## goal at the top left, the filters at the bottom left, the sniper at the
## bottom right, radio lines at the bottom, one prompt over them, and what
## happens to the whole picture (a hit, a black-out, a fade).
##
##   hud.goal("Reach the lift", "12 m")
##   hud.filters([["GENERAL", 71], ["HALVES", 66]])
##   hud.radio("pilot", "Pilot", "Just stretching my legs!")   queued, one after another
##   hud.sniper("RUN", 0.7, "2.1 s", UITheme.GREEN)            or hud.sniper() for none
##   hud.prompt("E", "Take the docket")                        or hud.prompt() for none
##   hud.hit(); hud.flash(Color.WHITE); await hud.fade_out(); hud.fade_in()

const LOW := 40.0              # a filter under this is gold, under VERY_LOW red
const VERY_LOW := 15.0
const HOLD := 1.1              # seconds a radio line stays once it is said

var _root: Control
var _goal: VBoxContainer
var _goal_text: Label
var _goal_more: Label
var _goals: Array = []
var _filters: VBoxContainer
var _rows := {}
var _shot: VBoxContainer
var _shot_word: Label
var _shot_more: Label
var _shot_bar: ProgressBar
var _strip: PanelContainer
var _strip_who: Label
var _strip_text: Label
var _queue: Array = []
var _line: Speech
var _left := 0.0
var _prompt: HBoxContainer
var _prompt_sig := ""
var _tint: ColorRect
var _edge: ColorRect
var _black: ColorRect
var _hurt := 0.0
var _low := 0.0                # how dark and red the edge is while you run out of air
var _t := 0.0


func _init() -> void:
	layer = 40
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)
	_edge = ColorRect.new()
	_edge.set_anchors_preset(Control.PRESET_FULL_RECT)
	_edge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_edge.material = CineKit.shader_mat("shader_type canvas_item; uniform float k = 0.0; uniform vec3 c = vec3(0.9, 0.08, 0.05); void fragment() { vec2 p = UV * 2.0 - 1.0; float r = smoothstep(0.55, 1.45, length(p)); COLOR = vec4(c, r * k); }")
	_root.add_child(_edge)
	_tint = _sheet(Color(1, 1, 1, 0))
	_goal = VBoxContainer.new()
	_goal.position = Vector2(46, 38)
	_goal.add_theme_constant_override("separation", 0)
	_goal.add_child(_small("OBJECTIVE"))
	_goal_text = _lab("", 25)
	_goal.add_child(_goal_text)
	_goal_more = _lab("", 18, UITheme.GOLD)
	_goal.add_child(_goal_more)
	_goal.visible = false
	_root.add_child(_goal)
	_filters = VBoxContainer.new()
	_filters.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	_filters.offset_left = 46
	_filters.offset_top = -40
	_filters.offset_bottom = -40
	_filters.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_filters.add_theme_constant_override("separation", 2)
	_filters.add_child(_small("FILTER"))
	_filters.visible = false
	_root.add_child(_filters)
	_shot = VBoxContainer.new()
	_shot.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	_shot.offset_right = -46
	_shot.offset_left = -236
	_shot.offset_top = -40
	_shot.offset_bottom = -40
	_shot.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_shot.add_theme_constant_override("separation", 2)
	_shot.add_child(_small("SNIPER"))
	_shot_word = _lab("", 30)
	_shot.add_child(_shot_word)
	_shot_bar = _bar()
	_shot.add_child(_shot_bar)
	_shot_more = _lab("", 18)
	_shot.add_child(_shot_more)
	_shot.visible = false
	_root.add_child(_shot)
	_strip = PanelContainer.new()
	_strip.add_theme_stylebox_override("panel", UITheme.box(Color(0.016, 0.063, 0.11, 0.72), Color(0.62, 0.88, 1.0, 0.25), 3, 12))
	_strip.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_strip.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_strip.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_strip.offset_bottom = -34
	_strip.offset_top = -34
	_strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_strip.visible = false
	var words := VBoxContainer.new()
	words.add_theme_constant_override("separation", 0)
	_strip.add_child(words)
	_strip_who = _lab("", 15, UITheme.GOLD)
	words.add_child(_strip_who)
	_strip_text = _lab("", 20)
	_strip_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_strip_text.custom_minimum_size.x = 500
	words.add_child(_strip_text)
	_root.add_child(_strip)
	_prompt = HBoxContainer.new()
	_prompt.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_prompt.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_prompt.offset_top = -176
	_prompt.offset_bottom = -146
	_prompt.add_theme_constant_override("separation", 10)
	_prompt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_prompt)
	_black = _sheet(Color(0, 0, 0, 0))


func _sheet(col: Color) -> ColorRect:
	var r := ColorRect.new()
	r.color = col
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(r)
	return r


static func _lab(text: String, size: int, col := UITheme.TEXT) -> Label:
	var l := UITheme.label(text, size, col)
	l.add_theme_color_override("font_shadow_color", Color(0, 0.03, 0.06, 0.85))
	l.add_theme_constant_override("shadow_offset_x", 1)
	l.add_theme_constant_override("shadow_offset_y", 1)
	l.add_theme_constant_override("shadow_outline_size", 4)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


static func _small(text: String) -> Label:
	return _lab(text, 16, UITheme.MUTED)


static func _bar(wide := 128.0) -> ProgressBar:
	var b := ProgressBar.new()
	b.show_percentage = false
	b.max_value = 1.0
	b.step = 0.0
	b.custom_minimum_size = Vector2(wide, 8)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_theme_stylebox_override("background", UITheme.box(Color(0.03, 0.16, 0.29, 0.7), Color(0, 0, 0, 0), 0, 0))
	b.add_theme_stylebox_override("fill", UITheme.box(UITheme.TEXT, Color(0, 0, 0, 0), 0, 0))
	return b


# ================================================================ the corners

## The goal, and what is left of it ("12 m"). "" = none.
func goal(text: String, more := "") -> void:
	if text != _goal_text.text and text != "" and _goal.visible:
		Sfx.play("ui_tab", -8.0)
	_goal.visible = text != ""
	_goal_text.text = text
	_goal_more.text = more
	_goal_more.visible = more != ""


## Several goals: [["Get the docket", true], ["Get to the door", false], ...]
func goals(rows: Array) -> void:
	for l: Label in _goals:
		l.queue_free()
	_goals.clear()
	_goal.visible = not rows.is_empty()
	_goal_text.visible = rows.is_empty()
	for r in rows:
		var l := _lab(String(r[0]), 23, UITheme.GREEN if r[1] else UITheme.TEXT)
		if String(r[0]).begins_with("Optional") and not r[1]:
			l.add_theme_color_override("font_color", UITheme.MUTED)
		_goal.add_child(l)
		_goals.append(l)
	_goal.move_child(_goal_more, -1)


## What is left in each helmet: [[name, 0-100], ...]. [] = none.
func filters(rows: Array) -> void:
	_filters.visible = not rows.is_empty()
	for who in _rows.keys():
		if not rows.any(func(r): return r[0] == who):
			(_rows[who][0] as Control).queue_free()
			_rows.erase(who)
	for r in rows:
		var who := String(r[0])
		if not _rows.has(who):
			var h := HBoxContainer.new()
			h.add_theme_constant_override("separation", 10)
			var n := _lab(who, 19)
			n.custom_minimum_size.x = 104
			h.add_child(n)
			var b := _bar()
			h.add_child(b)
			var v := _lab("", 19)
			h.add_child(v)
			_filters.add_child(h)
			_rows[who] = [h, b, v]
		var k := clampf(float(r[1]), 0.0, 100.0)
		var col := UITheme.TEXT if k > LOW else (UITheme.GOLD if k > VERY_LOW else UITheme.ACCENT)
		(_rows[who][1] as ProgressBar).value = k / 100.0
		(_rows[who][1] as ProgressBar).self_modulate = col
		(_rows[who][2] as Label).text = str(ceili(k))
		(_rows[who][2] as Label).add_theme_color_override("font_color", col)


## The man with the rifle: a word (RUN, WAIT), how full the bar is, a number.
func sniper(word := "", k := 0.0, more := "", col := UITheme.TEXT) -> void:
	_shot.visible = word != ""
	_shot_word.text = word
	_shot_word.add_theme_color_override("font_color", col)
	_shot_bar.value = k
	_shot_bar.self_modulate = col
	_shot_more.text = more
	_shot_more.add_theme_color_override("font_color", col)


## One key and what it does, over the radio strip. No key = just the words.
func prompt(key := "", text := "") -> void:
	if _prompt_sig == key + "|" + text:
		return
	_prompt_sig = key + "|" + text
	for c in _prompt.get_children():
		c.queue_free()
	if key != "":
		_prompt.add_child(UITheme.key_cap(key))
	if text != "":
		_prompt.add_child(_lab(text, 20))


# ================================================================ the radio

## Say a line over the radio strip. voice: whose hum it is ("" = nobody's).
## They wait their turn; now = cut in.
func radio(voice: String, who: String, text: String, now := false) -> void:
	if now:
		hush()
	_queue.append([voice, who, text])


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
		_line = Speech.type_out(_strip_text, e[0], e[2], {"radio": true})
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


func _process(delta: float) -> void:
	_t += delta
	_talk(delta)
	_hurt = move_toward(_hurt, 0.0, delta * 1.3)
	var k := maxf(_hurt, _low * (0.75 + 0.12 * sin(_t * 3.1)))
	(_edge.material as ShaderMaterial).set_shader_parameter("k", k)
	(_edge.material as ShaderMaterial).set_shader_parameter("c", Vector3(0.9, 0.08, 0.05).lerp(Vector3(0.02, 0.01, 0.02), 0.0 if _hurt >= _low else 0.8))
