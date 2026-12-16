class_name PlaceholderSprite
extends Control
## Stand-in for a missing character PNG: a simple trooper silhouette.

var tint := Color("93a3b5")
var caption := ""


func _draw() -> void:
	var w := size.x
	var h := size.y
	var cx := w / 2
	var body := tint.darkened(0.35)
	# Shoulders and torso
	draw_rect(Rect2(cx - w * 0.28, h * 0.42, w * 0.56, h * 0.58), body)
	draw_circle(Vector2(cx - w * 0.28, h * 0.48), w * 0.06, body)
	draw_circle(Vector2(cx + w * 0.28, h * 0.48), w * 0.06, body)
	# Helmet
	var head := h * 0.15
	draw_circle(Vector2(cx, h * 0.27), head, tint.darkened(0.1))
	draw_rect(Rect2(cx - head, h * 0.27, head * 2, head * 0.9), tint.darkened(0.1))
	# T-visor
	var visor := Color("0b0f17")
	draw_rect(Rect2(cx - head * 0.75, h * 0.25, head * 1.5, head * 0.22), visor)
	draw_rect(Rect2(cx - head * 0.12, h * 0.25, head * 0.24, head * 0.75), visor)
	var font := ThemeDB.fallback_font
	var tw := font.get_string_size(caption, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
	draw_string(font, Vector2(cx - tw / 2, h * 0.37 - head * 1.1), caption, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(1, 1, 1, 0.5))


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		queue_redraw()
