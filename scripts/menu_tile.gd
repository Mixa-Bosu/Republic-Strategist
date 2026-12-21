class_name MenuTile
extends Button
## A big Battlefront-style menu tile: name in the top-left corner and a
## line-art picture in the middle. Lights up orange under the mouse.

var title := ""
var art := ""      # "continue", "new", "load", "link", "quit", "holo"


static func make(title_text: String, art_kind: String, on_press: Callable) -> MenuTile:
	var t := MenuTile.new()
	t.title = title_text.to_upper()
	t.art = art_kind
	t.custom_minimum_size = Vector2(250, 250)
	t.pressed.connect(on_press)
	t.mouse_entered.connect(t.queue_redraw)
	t.mouse_exited.connect(t.queue_redraw)
	return t


func _draw() -> void:
	var hot := is_hovered() and not disabled
	var col := UITheme.ORANGE if hot else (UITheme.TEXT if not disabled else UITheme.MUTED.darkened(0.4))
	var font := UITheme.font(400)
	draw_string(font, Vector2(24, 46), title, HORIZONTAL_ALIGNMENT_LEFT, size.x - 40, 24, col)
	if hot:
		draw_rect(Rect2(28, 0, 90, 4), UITheme.ORANGE)
	var c := Vector2(size.x / 2.0, size.y * 0.6)
	var w := 1.6
	match art:
		"continue":   # a holotable: disc, projector beam, planet
			draw_arc(c + Vector2(0, 40), 62, PI, TAU, 48, col, w)
			draw_line(c + Vector2(-62, 40), c + Vector2(62, 40), col, w)
			draw_arc(c - Vector2(0, 8), 26, 0, TAU, 48, col, w)
			draw_arc(c - Vector2(0, 8), 40, -0.5, 1.2, 32, col, w * 0.6)
			for k in 3:
				draw_line(c + Vector2(-20 + k * 20, 38), c + Vector2(-8 + k * 8, 18), col, 1.0)
		"new":        # a clone helmet outline
			draw_arc(c - Vector2(0, 10), 44, PI, TAU, 40, col, w)
			draw_line(c + Vector2(-44, -10), c + Vector2(-44, 30), col, w)
			draw_line(c + Vector2(44, -10), c + Vector2(44, 30), col, w)
			draw_line(c + Vector2(-44, 30), c + Vector2(-22, 44), col, w)
			draw_line(c + Vector2(44, 30), c + Vector2(22, 44), col, w)
			draw_line(c + Vector2(-34, -2), c + Vector2(34, -2), col, w)
			draw_line(c + Vector2(-6, -2), c + Vector2(-6, 30), col, w)
			draw_line(c + Vector2(6, -2), c + Vector2(6, 30), col, w)
			draw_arc(c + Vector2(-14, 34), 5, 0, TAU, 16, col, 1.0)
			draw_arc(c + Vector2(14, 34), 5, 0, TAU, 16, col, 1.0)
		"link":       # tracker datapad with a link arrow
			draw_rect(Rect2(c - Vector2(34, 48), Vector2(68, 96)), col, false, w)
			for k in 4:
				draw_line(c + Vector2(-22, -30 + k * 16), c + Vector2(22 - (k % 2) * 14, -30 + k * 16), col, 1.0)
			draw_arc(c + Vector2(58, 10), 18, 0, TAU, 32, col, w)
			draw_line(c + Vector2(50, 10), c + Vector2(66, 10), col, w)
			draw_line(c + Vector2(58, 2), c + Vector2(58, 18), col, w)
		"load":       # three data cards fanned out
			for k in 3:
				var o := Vector2(-26 + k * 18, -36 + k * 12)
				draw_rect(Rect2(c + o, Vector2(52, 66)), col, false, w if k == 2 else 1.0)
			for k in 3:
				draw_line(c + Vector2(18, -6 + k * 12), c + Vector2(52 - (k % 2) * 12, -6 + k * 12), col, 1.0)
		"quit":       # power symbol
			draw_arc(c, 40, -PI * 0.35, PI * 1.35, 48, col, w)
			draw_line(c - Vector2(0, 50), c - Vector2(0, 8), col, w)
		_:
			draw_arc(c, 40, 0, TAU, 48, col, w)
	# Little corner ticks like a targeting frame.
	var tick := 10.0
	var tc := Color(col, 0.6)
	draw_line(Vector2(12, size.y - 12), Vector2(12 + tick, size.y - 12), tc, 1.0)
	draw_line(Vector2(12, size.y - 12), Vector2(12, size.y - 12 - tick), tc, 1.0)
	draw_line(Vector2(size.x - 12, size.y - 12), Vector2(size.x - 12 - tick, size.y - 12), tc, 1.0)
	draw_line(Vector2(size.x - 12, size.y - 12), Vector2(size.x - 12, size.y - 12 - tick), tc, 1.0)
