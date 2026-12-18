class_name ProgressStrip
extends Control
## The war at a glance: how much of the galaxy each side holds.
## Casper (round 18): it sits in its own slim section under the top bar, and
## only says which colour is which faction when you hover over it.

const ORDER := ["republic", "hutt", "", "cis"]
const NAMES := {"republic": "Republic", "cis": "Separatists", "hutt": "Hutts", "": "Unclaimed"}

var _hover := "-"


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_PASS
	mouse_exited.connect(func():
		_hover = "-"
		queue_redraw())


func _segments() -> Array:
	var share: Dictionary = Game.progress()
	var out := []
	var x := 0.0
	for f in ORDER:
		var w: float = share.get(f, 0.0) * size.x
		if w <= 0.5:
			continue
		out.append({"f": f, "x": x, "w": w, "pct": roundi(share[f] * 100)})
		x += w
	return out


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var h := "-"
		for s in _segments():
			if event.position.x >= s.x and event.position.x < s.x + s.w:
				h = s.f
		if h != _hover:
			_hover = h
			queue_redraw()


func _get_tooltip(at: Vector2) -> String:
	for s in _segments():
		if at.x >= s.x and at.x < s.x + s.w:
			return "%s: %d%% of the galaxy" % [NAMES[s.f], s.pct]
	return ""


func _draw() -> void:
	var font := UITheme.font(400)
	var h := size.y
	draw_rect(Rect2(0, 0, size.x, h), Color(0, 0, 0, 0.6))
	for s in _segments():
		var col: Color = Game.FACTION_COLOR[s.f] if s.f != "" else Color(0.45, 0.5, 0.58)
		var on: bool = s.f == _hover
		draw_rect(Rect2(s.x, 0, s.w, h), col.lightened(0.25) if on else Color(col, 0.85))
		if on:
			var txt := "%s  %d%%" % [String(NAMES[s.f]).to_upper(), s.pct]
			var tw := font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
			var tx := clampf(s.x + s.w * 0.5 - tw * 0.5, 2.0, size.x - tw - 2.0)
			draw_string(font, Vector2(tx, h * 0.5 + 4.5), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(0, 0, 0, 0.9))
	draw_rect(Rect2(0, 0, size.x, h), Color(1, 1, 1, 0.3), false, 1.0)
