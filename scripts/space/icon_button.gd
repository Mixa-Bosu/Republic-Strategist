class_name IconButton
extends Button
## A square picture button: a line-art icon (SpaceIcons), an optional count
## badge, a hotkey in the corner, a cooldown sweep and a lock when the ability
## isn't unlocked yet. Text shows as a tooltip.

var icon_id := ""
var accent := UITheme.ORANGE
var cooldown := 0.0          # 0..1 of the cooldown still to go
var cooldown_text := ""
var locked := false
var count := 0
var hotkey := ""
var active := false          # effect currently running (glows)
var caption := ""            # small text under the icon


func _init(id := "", tip := "", size_px := 56.0) -> void:
	icon_id = id
	tooltip_text = tip
	custom_minimum_size = Vector2(size_px, size_px)
	focus_mode = Control.FOCUS_NONE
	text = ""


func _draw() -> void:
	var r := Rect2(Vector2.ZERO, size)
	var hot := is_hovered() and not disabled
	var bg := Color(0.03, 0.06, 0.11, 0.92)
	if active:
		bg = Color(accent, 0.22)
	draw_rect(r, bg)
	# Inner bevel lines: a slightly lighter top edge, darker bottom.
	draw_line(Vector2(1, 1), Vector2(size.x - 1, 1), Color(1, 1, 1, 0.12), 1.0)
	draw_line(Vector2(1, size.y - 1), Vector2(size.x - 1, size.y - 1), Color(0, 0, 0, 0.6), 1.0)
	var border := accent if hot or active else Color(UITheme.LINE, 0.7)
	if disabled and not locked:
		border = Color(UITheme.LINE, 0.3)
	draw_rect(r, border, false, 2.0 if hot or active else 1.0)
	var col := UITheme.TEXT
	if hot or active:
		col = accent.lightened(0.15)
	if disabled:
		col = Color(UITheme.MUTED, 0.55)
	var icon_r := Rect2(Vector2(size.x * 0.18, size.y * (0.12 if caption == "" else 0.08)), Vector2(size.x * 0.64, size.y * (0.64 if caption == "" else 0.56)))
	if icon_id != "":
		SpaceIcons.draw(self, icon_id, icon_r, col, maxf(1.5, size.x / 30.0))
	if caption != "":
		var f := UITheme.font()
		var fs := int(clampf(size.x / 6.0, 9, 13))
		var tw := f.get_string_size(caption, HORIZONTAL_ALIGNMENT_CENTER, -1, fs).x
		draw_string(f, Vector2((size.x - tw) * 0.5, size.y - 5), caption, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)
	if cooldown > 0.0 and not locked:
		# A dark sweep that shrinks as the cooldown runs down.
		var pts := PackedVector2Array([r.get_center()])
		var steps := 24
		for i in steps + 1:
			var a := -PI / 2 + TAU * (1.0 - cooldown) + TAU * cooldown * float(i) / steps
			pts.append(r.get_center() + Vector2(cos(a), sin(a)) * size.length())
		var clip := _clip_poly(pts, r)
		if clip.size() >= 3:
			draw_colored_polygon(clip, Color(0, 0, 0, 0.62))
		if cooldown_text != "":
			var f := UITheme.font()
			var fs := int(clampf(size.x / 4.5, 10, 15))
			var tw := f.get_string_size(cooldown_text, HORIZONTAL_ALIGNMENT_CENTER, -1, fs).x
			draw_string(f, Vector2((size.x - tw) * 0.5, size.y * 0.5 + fs * 0.35), cooldown_text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color.WHITE)
	if locked:
		draw_rect(r, Color(0, 0, 0, 0.55))
		SpaceIcons.draw(self, "lock", Rect2(size * 0.32, size * 0.36), Color(UITheme.GOLD, 0.85), 1.5)
	if count > 1:
		var f := UITheme.font()
		draw_rect(Rect2(Vector2(size.x - 20, 2), Vector2(18, 16)), Color(accent, 0.9))
		draw_string(f, Vector2(size.x - 16, 15), "%d" % count, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color.BLACK)
	if hotkey != "":
		draw_string(UITheme.font(), Vector2(4, 13), hotkey, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(UITheme.MUTED, 0.9))


func _clip_poly(pts: PackedVector2Array, r: Rect2) -> PackedVector2Array:
	var poly := PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)])
	var res := Geometry2D.intersect_polygons(pts, poly)
	return res[0] if not res.is_empty() else PackedVector2Array()


func _process(_d: float) -> void:
	queue_redraw()
