class_name ProgressStrip
extends Control
## The war at a glance: how much of the galaxy each side holds.

const ORDER := ["republic", "hutt", "", "cis"]
const NAMES := {"republic": "REPUBLIC", "cis": "SEPARATISTS", "hutt": "HUTTS", "": "UNCLAIMED"}


func _draw() -> void:
	var share: Dictionary = Game.progress()
	var font := UITheme.font(400)
	var bar := Rect2(0, 0, size.x, 8)
	draw_rect(bar, Color(0, 0, 0, 0.6))
	var x := 0.0
	for f in ORDER:
		var w: float = share.get(f, 0.0) * size.x
		if w <= 0.5:
			continue
		var col: Color = Game.FACTION_COLOR[f] if f != "" else Color(0.45, 0.5, 0.58)
		draw_rect(Rect2(x, 0, w, 8), col)
		if w > 70:
			draw_string(font, Vector2(x + 2, 24), "%s %d%%" % [NAMES[f], roundi(share[f] * 100)], HORIZONTAL_ALIGNMENT_LEFT, w - 4, 12, Color(col.lightened(0.3), 0.95))
		x += w
	draw_rect(bar, Color(1, 1, 1, 0.35), false, 1.0)
