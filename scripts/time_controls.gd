class_name TimeControls
extends PanelContainer
## The war's clock on screen (v0.48; Casper, Dec 21: "not real time, you can
## pause whenever you want" ... "ships and that take multiple turns"):
## the turn and day, how far into the turn the clock is, pause/play, four
## speeds and Next turn (runs fast to the next turn, then pauses).
## Space pauses, + and - change speed (main.gd). Used in the hub and over the
## space battle map.

var plain := false          # set before it's added: no pane of its own (it sits in one)
var brief := false          # ... and only the buttons: no turn and day (space battles)
var _turn: Label
var _day: Label
var _bar: TextureProgressBar
var _play: Button
var _speeds: Array[Button] = []
var _next: Button
var _tick := 0.0
var _held := false


func _ready() -> void:
	add_theme_stylebox_override("panel", StyleBoxEmpty.new() if plain else UITheme.frame(Color(UITheme.PANEL, 0.88), UITheme.LINE, 9))
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_meta("help", "The war's clock. It only moves while you play: Space pauses, + and - change speed, Next turn runs to the next turn and stops there. One turn is 10 minutes of war; ships take a few turns to cross a hyperlane.")
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 5)
	add_child(row)
	var info := VBoxContainer.new()
	info.add_theme_constant_override("separation", -1)
	info.custom_minimum_size.x = 108
	info.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	info.visible = not brief
	row.add_child(info)
	_turn = UITheme.title("Turn 1", 18)
	info.add_child(_turn)
	_day = UITheme.label("", 13, UITheme.MUTED)
	info.add_child(_day)
	_bar = UITheme.bar("blue", 4)
	_bar.custom_minimum_size = Vector2(98, 4)
	_bar.max_value = 1.0
	_bar.step = 0.0
	info.add_child(_bar)
	_play = _btn("", func(): Game.toggle_pause(), "Pause or play the war (Space).")
	_play.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_play.add_theme_constant_override("icon_max_width", 20)
	_play.custom_minimum_size = Vector2(44, 38)
	row.add_child(_play)
	for k in range(1, Game.SPEEDS.size()):
		var b := _btn("›".repeat(k), func(): Game.set_speed(k), "%s speed (+ and - keys)." % String(Game.SPEED_NAMES[k]).capitalize())
		b.custom_minimum_size = Vector2(22 + 6 * k, 38)
		for st in ["normal", "hover", "pressed", "hover_pressed"]:
			var sb := UITheme.btn_box(4) if st == "normal" else UITheme.hover_box(4)
			sb.set_border_width_all(1)
			b.add_theme_stylebox_override(st, sb)
		row.add_child(b)
		_speeds.append(b)
	_next = _btn("Next turn", func(): Game.next_turn(), "Run the clock fast to the next turn, then pause (N)." if not brief else "Run the clock fast to the next turn, then pause.")
	if not brief:
		UITheme.call_to(_next)
	_next.custom_minimum_size = Vector2(96, 38)
	row.add_child(_next)
	Game.clock_changed.connect(_refresh)
	_refresh()


## Where its Next turn button is on the screen (the hint points at it).
func next_rect() -> Rect2:
	return _next.get_global_rect()


func _btn(text: String, on: Callable, tip: String) -> Button:
	var b := UITheme.button(text, on)
	b.focus_mode = Control.FOCUS_NONE
	b.tooltip_text = tip
	b.add_theme_font_size_override("font_size", 15)
	return b


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_tick += delta
	if _tick < 0.1:
		return
	_tick = 0.0
	_refresh()


func _refresh() -> void:
	if _turn == null:
		return
	var opening := Prologue.active()
	_turn.text = "First mission" if opening else "Turn %d" % Game.turn
	_day.text = Game.day_text().capitalize().replace(" · ", ", ") if not Game.is_paused() else "Paused"
	_day.add_theme_color_override("font_color", UITheme.GOLD if Game.is_paused() else UITheme.MUTED)
	_bar.value = Prologue.wait_progress() if opening else Game.turn_progress()
	_play.icon = UITheme.line_tex("play" if Game.is_paused() else "pause")
	if brief and Game.is_paused() != _held:
		_held = Game.is_paused()   # stopped: it's waiting for you
		UITheme.call_to(_play, _held)
	for i in _speeds.size():
		var on: bool = not Game.is_paused() and Game.speed == i + 1
		_speeds[i].add_theme_color_override("font_color", UITheme.GOLD if on else (UITheme.TEXT if Game.speed == i + 1 else UITheme.MUTED))
	_next.disabled = not Game.can_next_turn()
	_next.text = "Running…" if Game.running_next_turn() else "Next turn"
