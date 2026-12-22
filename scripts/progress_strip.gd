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
	var font := UITheme.font(500)
	var h := 9.0
	var y := 5.0
	var segs := _segments()
	for s in segs:
		var col: Color = Game.FACTION_COLOR[s.f] if s.f != "" else Color(0.45, 0.55, 0.66)
		var on: bool = s.f == _hover
		draw_rect(Rect2(s.x + 1.0, y, maxf(s.w - 2.0, 1.0), h), col.lightened(0.25) if on else col)
	# Who's who, under the ends (and under whatever you point at).
	for s in segs:
		if s.f == _hover:
			_say(font, "%s %d%%" % [NAMES[s.f], s.pct], s, UITheme.TEXT)
			return
	for s in segs:
		if s.f != "" and s.w > 34.0 or s.f in ["republic", "cis"]:
			_say(font, NAMES[s.f], s, UITheme.MUTED)


func _say(font: Font, txt: String, s: Dictionary, col: Color) -> void:
	var tw := font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
	var at: float = s.x if s.f == "republic" else (s.x + s.w - tw if s.f == "cis" else s.x + (s.w - tw) * 0.5)
	draw_string(font, Vector2(clampf(at, 0.0, size.x - tw), 29.0), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, col)
