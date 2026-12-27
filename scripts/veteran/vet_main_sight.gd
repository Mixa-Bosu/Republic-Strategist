class_name VetMainSight
extends Control
## Where the pistol points: four short strokes round a dot, wider while he
## runs or has just fired, amber on a droid, a cross for a hit.

var spread := 0.0                ## 0 to 1
var on := false                  ## it is on one of them
var shown := 0.0                 # how much of it one sees
var show_to := 0.0
var _hit := 0.0
var _at := 0.0
var _wide := 0.0


func _init() -> void:
	set_anchors_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE


func hit() -> void:
	_hit = 1.0


func _process(delta: float) -> void:
	shown = move_toward(shown, show_to, delta * 5.0)
	_hit = move_toward(_hit, 0.0, delta * 3.2)
	_at = move_toward(_at, 1.0 if on else 0.0, delta * 12.0)
	_wide = lerpf(_wide, spread, 1.0 - exp(-14.0 * delta))
	queue_redraw()


func _draw() -> void:
	if shown <= 0.01:
		return
	var c := size / 2.0
	var col := UITheme.TEXT.lerp(UITheme.GOLD, _at)
	var dark := Color(0, 0.02, 0.05, 0.55 * shown)
	col.a = 0.92 * shown
	var gap := 7.0 + 13.0 * _wide
	for w: Vector2 in [Vector2.RIGHT, Vector2.LEFT, Vector2.UP, Vector2.DOWN]:
		draw_line(c + w * (gap - 1.0), c + w * (gap + 10.0), dark, 4.0)
		draw_line(c + w * gap, c + w * (gap + 9.0), col, 2.0, true)
	draw_circle(c, 2.6, dark)
	draw_circle(c, 1.6, col)
	if _hit > 0.0:
		var h := Color(UITheme.GOLD, _hit * shown)
		var r := 8.0 + 5.0 * (1.0 - _hit)
		for w: Vector2 in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
			draw_line(c + w * r, c + w * (r + 7.0), h, 2.5, true)
