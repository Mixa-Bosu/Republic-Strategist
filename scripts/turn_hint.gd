class_name TurnHint
extends PanelContainer
## The light round the Next turn button at the holotable and the amber note
## under it, up while the story only waits for time to pass (Casper, Dec 22: "There needs to be an
## indicator that while youre waiting for the supply ship to come you need to
## click next turn").

const TIP := 9.0

var _pad: MarginContainer
var _text: Label
var _t := 0.0
var _button := Rect2()
var _words := true        # (no room for them beside an open pane)


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	var pad := MarginContainer.new()
	_pad = pad
	for k in [["left", 13], ["right", 14], ["top", 8 + int(TIP)], ["bottom", 8]]:
		pad.add_theme_constant_override("margin_" + k[0], k[1])
	add_child(pad)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	pad.add_child(row)
	row.add_child(UITheme.key_cap("N", UITheme.GOLD, 14))
	_text = UITheme.label("", 16, UITheme.AMBER_TEXT)
	row.add_child(_text)
	for c in [pad, row, _text]:
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hide()


## Points at `button` (on screen); "" = nothing to wait for. words = there is
## room under the button to say what for.
func point(what: String, button: Rect2, words: bool, delta: float) -> void:
	visible = what != ""
	if not visible:
		return
	_t += delta
	_button = button
	_words = words
	_pad.modulate.a = 1.0 if words else 0.0
	_text.text = "Time is passing" if Game.running_next_turn() else "Next turn. " + what
	reset_size()
	var wide := get_viewport_rect().size.x
	global_position = Vector2(clampf(button.get_center().x - size.x * 0.5, 12.0, wide - size.x - 12.0),
		button.end.y + 12.0 + (0.0 if Game.running_next_turn() else 3.0 * sin(_t * 5.0)))
	queue_redraw()


func _draw() -> void:
	if not Game.running_next_turn():
		var k := fposmod(_t * 0.8, 1.0)
		var ring := UITheme.box(Color(0, 0, 0, 0), Color(UITheme.GOLD, 0.9 * (1.0 - k)), 12)
		ring.set_border_width_all(2)
		draw_style_box(ring, Rect2(_button.position - global_position, _button.size).grow(1.0 + 9.0 * k))
	if not _words:
		return
	var r := Rect2(0, TIP, size.x, size.y - TIP)
	var sb := UITheme.hot_box()
	draw_style_box(sb, r)
	var x := size.x * 0.5
	draw_colored_polygon([Vector2(x - TIP, TIP + 1.5), Vector2(x, 0), Vector2(x + TIP, TIP + 1.5)], UITheme.GOLD)
