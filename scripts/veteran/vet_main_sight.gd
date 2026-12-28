class_name VetMainSight
extends Control
## Where the pistol points: four short strokes round a dot, wider while he
## runs or has just fired, amber on a droid it reaches, a cross for a hit. Round
## its right side, how hot the pistol is; too hot, and it runs empty again
## before he can fire. Under it, how far off a droid is that it doesn't reach.

const ROUND := 44.0              # how far out the heat runs round it
const SPAN := deg_to_rad(104.0)

var spread := 0.0                ## 0 to 1
var on := false                  ## it is on one of them
var far := ""                    ## "41 m": on one who is too far off
var heat := 0.0                  ## 0 to 1
var hot := false                 ## it has shut itself off
var _heat := 0.0
var _seen := 0.0                 # how much of that one sees
var _far := 0.0
var _far_text := ""
var _t := 0.0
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
	_t = _t + delta if hot else 0.0
	_heat = lerpf(_heat, heat, 1.0 - exp(-22.0 * delta))
	_seen = move_toward(_seen, 1.0 if hot or _heat > 0.03 else 0.0, delta * (9.0 if hot or _heat > 0.03 else 2.5))
	if far != "":
		_far_text = far
	_far = move_toward(_far, 1.0 if far != "" else 0.0, delta * 8.0)
	queue_redraw()


func _draw() -> void:
	var c := size / 2.0
	_draw_heat(c)
	if shown <= 0.01:
		return
	var col := UITheme.TEXT.lerp(UITheme.GOLD, _at)
	var dark := Color(0, 0.02, 0.05, 0.55 * shown)
	col.a = 0.92 * shown
	var gap := 7.0 + 13.0 * _wide
	for w: Vector2 in [Vector2.RIGHT, Vector2.LEFT, Vector2.UP, Vector2.DOWN]:
		draw_line(c + w * (gap - 1.0), c + w * (gap + 10.0), dark, 4.0)
		draw_line(c + w * gap, c + w * (gap + 9.0), col, 2.0, true)
	draw_circle(c, 2.6, dark)
	draw_circle(c, 1.6, col)
	if _far > 0.0:
		var f := UITheme.font(600)
		draw_string_outline(f, c + Vector2(-40, 40), _far_text, HORIZONTAL_ALIGNMENT_CENTER, 80, 15, 4, Color(dark, dark.a * _far))
		draw_string(f, c + Vector2(-40, 40), _far_text, HORIZONTAL_ALIGNMENT_CENTER, 80, 15, Color(UITheme.MUTED, _far * shown))
	if _hit > 0.0:
		var h := Color(UITheme.GOLD, _hit * shown)
		var r := 8.0 + 5.0 * (1.0 - _hit)
		for w: Vector2 in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
			draw_line(c + w * r, c + w * (r + 7.0), h, 2.5, true)


func _draw_heat(c: Vector2) -> void:
	if _seen <= 0.01:
		return
	var from := SPAN / 2.0
	var col := UITheme.LINE
	if hot:
		col = UITheme.ACCENT.lerp(Color.WHITE, 0.35 * (0.5 + 0.5 * cos(_t * 15.0)))
	elif _heat > 0.55:
		col = UITheme.GOLD.lerp(UITheme.ACCENT, smoothstep(0.78, 0.92, _heat))
	draw_arc(c, ROUND, -from - 0.03, from + 0.03, 40, Color(0, 0.02, 0.05, 0.5 * _seen), 9.0, true)
	# (in pieces, as the filters are)
	var n := 10
	var gap := 0.028
	var each := SPAN / n
	for i in n:
		var a := from - i * each - gap / 2.0
		var full := clampf(_heat * n - i, 0.0, 1.0)
		draw_arc(c, ROUND, a, a - each + gap, 6, Color(UITheme.LINE, 0.2 * _seen), 5.0, true)
		if full > 0.02:
			draw_arc(c, ROUND, a, a - (each - gap) * full, 6, Color(col, 0.95 * _seen), 5.0, true)
	if hot:
		var f := UITheme.font(700)
		var at := c + Vector2(ROUND + 14.0, 6.0)
		draw_string_outline(f, at, "Overheated", HORIZONTAL_ALIGNMENT_LEFT, -1, 17, 5, Color(0, 0.02, 0.05, 0.6 * _seen))
		draw_string(f, at, "Overheated", HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color(col, _seen))
