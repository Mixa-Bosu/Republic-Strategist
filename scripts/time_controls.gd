class_name TimeControls
extends PanelContainer
## The war's clock on screen (v0.48; Casper, Dec 21: "not real time, you can
## pause whenever you want" ... "ships and that take multiple turns"):
## the turn and day, how far into the turn the clock is, pause/play, four
## speeds and NEXT TURN (runs fast to the next turn, then pauses).
## Space pauses, + and - change speed (main.gd). Used in the hub and over the
## space battle map.

var _turn: Label
var _day: Label
var _bar: ProgressBar
var _play: Button
var _speeds: Array[Button] = []
var _next: Button
var _tick := 0.0


func _ready() -> void:
	add_theme_stylebox_override("panel", UITheme.box(Color(0.01, 0.02, 0.04, 0.92), Color(UITheme.ORANGE, 0.7), 4, 8))
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_meta("help", "The war's clock. It only moves while you play: Space pauses, + and - change speed, NEXT TURN runs to the next turn and stops there. One turn is 10 minutes of war; ships take a few turns to cross a hyperlane.")
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	add_child(row)
	var info := VBoxContainer.new()
	info.add_theme_constant_override("separation", 0)
	info.custom_minimum_size.x = 150
	row.add_child(info)
	_turn = UITheme.label("TURN 1", 17, UITheme.ORANGE)
	_turn.add_theme_font_override("font", UITheme.kfont())
	info.add_child(_turn)
	_day = UITheme.label("DAY 1 · 06:00", 12, UITheme.MUTED)
	info.add_child(_day)
	_bar = ProgressBar.new()
	_bar.show_percentage = false
	_bar.custom_minimum_size = Vector2(140, 4)
	_bar.max_value = 1.0
	_bar.step = 0.0
	var fill := StyleBoxFlat.new()
	fill.bg_color = UITheme.ORANGE
	var back := StyleBoxFlat.new()
	back.bg_color = Color(1, 1, 1, 0.08)
	_bar.add_theme_stylebox_override("fill", fill)
	_bar.add_theme_stylebox_override("background", back)
	info.add_child(_bar)
	_play = _btn("❚❚", func(): Game.toggle_pause(), "Pause or play the war (Space).")
	_play.custom_minimum_size = Vector2(44, 40)
	row.add_child(_play)
	for k in range(1, Game.SPEEDS.size()):
		var b := _btn("›".repeat(k), func(): Game.set_speed(k), "%s speed (+ and - keys)." % String(Game.SPEED_NAMES[k]).capitalize())
		b.custom_minimum_size = Vector2(22 + 8 * k, 40)
		row.add_child(b)
		_speeds.append(b)
	_next = _btn("NEXT TURN", func(): Game.next_turn(), "Run the clock fast to the next turn, then pause.")
	_next.custom_minimum_size = Vector2(0, 40)
	row.add_child(_next)
	Game.clock_changed.connect(_refresh)
	_refresh()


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
	_turn.text = "FIRST MISSION" if opening else "TURN %d" % Game.turn
	_day.text = Game.day_text() + ("  ·  PAUSED" if Game.is_paused() else "")
	_bar.value = Prologue.wait_progress() if opening else Game.turn_progress()
	_play.text = "▶" if Game.is_paused() else "❚❚"
	_play.add_theme_color_override("font_color", UITheme.GOLD if Game.is_paused() else UITheme.TEXT)
	for i in _speeds.size():
		var on: bool = not Game.is_paused() and Game.speed == i + 1
		_speeds[i].add_theme_color_override("font_color", UITheme.ORANGE if on else (UITheme.TEXT if Game.speed == i + 1 else UITheme.MUTED))
	_next.disabled = not Game.can_next_turn()
	_next.text = "NEXT TURN…" if Game.running_next_turn() else "NEXT TURN"
