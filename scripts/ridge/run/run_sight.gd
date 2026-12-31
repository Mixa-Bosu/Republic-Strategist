class_name RunSight
extends Control
## What is on the glass: a short cross in the middle when a shot of yours hits,
## a ring there while a key has to be held, and down on the right how much is
## left in the blaster. There is nothing to aim by: one looks along the rifle.

var shots := -1                  ## left in it, or -1: nothing that counts
var full := 30
var packs := 0
var bombs := 0                   ## thermal detonators
var loading := false
var held := 0.0                  ## how long a key has been held that has to be held: a ring goes round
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
	_hit = move_toward(_hit, 0.0, delta * 3.4)
	_count = move_toward(_count, 1.0 if shots >= 0 else 0.0, delta * 3.0)
	_pulse = fmod(_pulse + delta, 0.7)
	queue_redraw()


func _draw() -> void:
	var c := size / 2.0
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
		_tube(at - Vector2(51 - i * 13, 38), dark)


## A detonator on its end: the cap with its switch, two clamps, the ribs.
func _tube(o: Vector2, dark: Color) -> void:
	var white := Color(UITheme.TEXT, 0.9 * _count)
	draw_rect(Rect2(o + Vector2(-5.0, -11.5), Vector2(10.0, 22.0)), dark)
	draw_rect(Rect2(o + Vector2(-1.5, -10.5), Vector2(3.0, 2.5)), Color(UITheme.ACCENT, _count))
	draw_rect(Rect2(o + Vector2(-3.5, -8.0), Vector2(7.0, 17.0)), white)
	for y: float in [-5.5, 2.0, 4.5, 7.0]:
		draw_rect(Rect2(o + Vector2(-3.5, y), Vector2(7.0, 1.0)), Color(0, 0.02, 0.05, 0.75 * _count))
