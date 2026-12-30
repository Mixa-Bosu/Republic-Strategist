class_name RunSight
extends Control
## What is on the glass while you have a blaster up: four short ticks that open
## as you run and fire and go away when you look along it, a cross for a hit,
## and down on the right how much is left.

var spread := 0.0                ## 0 to 1
var on := false                  ## one of them is in front of it
var show_to := 0.0
var shots := -1                  ## left in it, or -1: nothing that counts
var full := 30
var packs := 0
var bombs := 0                   ## thermal detonators
var loading := false
var held := 0.0                  ## how long a key has been held that has to be held: a ring goes round
var _shown := 0.0
var _at := 0.0
var _wide := 0.0
var _hit := 0.0
var _down := false               # that hit was the last it took
var _count := 0.0
var _pulse := 0.0


func _init() -> void:
	set_anchors_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE


func hit(last := false) -> void:
	_hit = 1.0
	_down = last


func _process(delta: float) -> void:
	_shown = move_toward(_shown, show_to, delta * 6.0)
	_at = move_toward(_at, 1.0 if on else 0.0, delta * 12.0)
	_wide = lerpf(_wide, spread, 1.0 - exp(-16.0 * delta))
	_hit = move_toward(_hit, 0.0, delta * 3.4)
	_count = move_toward(_count, 1.0 if shots >= 0 else 0.0, delta * 3.0)
	_pulse = fmod(_pulse + delta, 0.7)
	queue_redraw()


func _draw() -> void:
	var c := size / 2.0
	if _shown > 0.01:
		var col := Color(UITheme.TEXT.lerp(UITheme.GOLD, _at), 0.85 * _shown)
		var dark := Color(0, 0.02, 0.05, 0.5 * _shown)
		var gap := 6.0 + 20.0 * _wide
		for w: Vector2 in [Vector2.RIGHT, Vector2.LEFT, Vector2.UP, Vector2.DOWN]:
			draw_line(c + w * (gap - 1.0), c + w * (gap + 8.0), dark, 3.6)
			draw_line(c + w * gap, c + w * (gap + 7.0), col, 1.8, true)
	if held > 0.0:
		draw_arc(c, 17.0, 0.0, TAU, 48, Color(0, 0.02, 0.05, 0.45), 5.0, true)
		draw_arc(c, 17.0, -PI * 0.5, -PI * 0.5 + TAU * minf(held, 1.0), 48, Color(UITheme.GOLD, 0.95), 2.6, true)
	if _hit > 0.0:
		var h := Color(UITheme.GOLD if not _down else UITheme.ACCENT, _hit)
		var r := 9.0 + 6.0 * (1.0 - _hit)
		for w: Vector2 in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
			draw_line(c + w * r, c + w * (r + 6.0), h, 2.4, true)
	if _count > 0.01 and shots >= 0:
		_left()


## A stroke for every shot, the packs after it, and the detonators.
func _left() -> void:
	var at := size - Vector2(34, 30)
	var dark := Color(0, 0.02, 0.05, 0.5 * _count)
	var few := shots <= full / 5
	var col := UITheme.ACCENT if few else UITheme.TEXT
	var f := UITheme.font(700)
	var n := str(shots) if not loading else "--"
	var w := f.get_string_size(n, HORIZONTAL_ALIGNMENT_RIGHT, -1, 34).x
	var p := at - Vector2(74 + w, 0)
	draw_string_outline(f, p, n, HORIZONTAL_ALIGNMENT_LEFT, -1, 34, 6, dark)
	draw_string(f, p, n, HORIZONTAL_ALIGNMENT_LEFT, -1, 34, Color(col, _count * (1.0 if not few or _pulse < 0.42 else 0.55)))
	for i in packs:
		var r := Rect2(at - Vector2(58 - (i % 5) * 11, 12 - floori(i / 5.0) * -15), Vector2(7, 11))
		draw_rect(r.grow(1.5), dark)
		draw_rect(r, Color(UITheme.LINE, 0.9 * _count))
	for i in bombs:
		var o := at - Vector2(52 - i * 18, 38)
		draw_circle(o, 7.6, dark)
		draw_circle(o, 6.0, Color(UITheme.TEXT, 0.9 * _count))
		draw_circle(o, 2.0, Color(UITheme.ACCENT, _count))
