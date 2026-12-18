class_name ModuleTile
extends Button
## One ship module as a square card: its picture, mark, name, the reactor
## power it draws and how many you hold. Used for the fleet stores in the
## Ships tab and in Pte Vale's workshop (part 3).

const SLOT_COL := {"off": Color("f08a24"), "def": Color("4f9ae8"), "util": Color("9fb2cc")}
const DARK_COL := Color("c8643c")

var module_id := ""
var count := 0               # shown as "x2" when above 1
var picked := false          # the selected card
var dim := false             # can't be used right now (still clickable)
var note := ""               # a line instead of the power draw ("NO SCHEMATIC", "ON THE BENCH"...)
var progress := -1.0         # 0..1: a bar along the bottom (workshop jobs)
var warn := false            # the note is a problem (drawn in red)


func _init(id := "", n := 0, px := Vector2(100, 108)) -> void:
	module_id = id
	count = n
	custom_minimum_size = px
	focus_mode = Control.FOCUS_NONE
	text = ""
	var m: Dictionary = Galaxy.MODULES.get(id, {})
	if not m.is_empty():
		tooltip_text = "%s\n%s" % [m.name, m.about]
	for st in ["normal", "hover", "pressed", "disabled", "focus"]:
		add_theme_stylebox_override(st, StyleBoxEmpty.new())
	mouse_entered.connect(queue_redraw)
	mouse_exited.connect(queue_redraw)


static func colour_of(id: String) -> Color:
	var m: Dictionary = Galaxy.MODULES.get(id, {})
	if m.get("dark", false):
		return DARK_COL
	return SLOT_COL.get(m.get("slot", "util"), SLOT_COL.util)


func _draw() -> void:
	var m: Dictionary = Galaxy.MODULES.get(module_id, {})
	if m.is_empty():
		return
	var col := colour_of(module_id)
	var hot := is_hovered()
	var r := Rect2(Vector2.ZERO, size)
	var fade := 0.45 if dim else 1.0
	# The card: a chamfered box in the slot's colour.
	var c := 9.0
	var pts := PackedVector2Array([Vector2(c, 0), Vector2(size.x, 0), Vector2(size.x, size.y - c), Vector2(size.x - c, size.y), Vector2(0, size.y), Vector2(0, c)])
	draw_colored_polygon(pts, Color(col, 0.2) if picked else (Color(col, 0.11) if hot else Color(0.03, 0.06, 0.11, 0.95)))
	var edge := col if (picked or hot) else Color(col, 0.45 * fade)
	draw_polyline(pts + PackedVector2Array([pts[0]]), edge, 2.0 if picked else 1.2, true)
	if picked:
		draw_line(Vector2(c, 1.5), Vector2(size.x, 1.5), col, 3.0)
	var f := UITheme.font()
	# Mark, top left. How many, top right.
	var tier := int(m.get("tier", 1))
	if m.get("slot", "util") != "util":
		draw_string(f, Vector2(12, 16), "MK " + ["", "I", "II", "III"][clampi(tier, 0, 3)], HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(col, 0.95 * fade))
	elif m.get("dark", false):
		draw_string(f, Vector2(12, 16), "DARK", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(col, 0.95 * fade))
	if count > 1:
		var ct := "x%d" % count
		var tw := f.get_string_size(ct, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
		draw_rect(Rect2(Vector2(size.x - tw - 12, 4), Vector2(tw + 8, 16)), Color(col, 0.9))
		draw_string(f, Vector2(size.x - tw - 8, 17), ct, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color.BLACK)
	# The picture.
	var isz := minf(size.x * 0.4, size.y * 0.36)
	var ir := Rect2(Vector2((size.x - isz) * 0.5, 18), Vector2(isz, isz))
	SpaceIcons.draw(self, Galaxy.module_icon(module_id), ir, Color(UITheme.TEXT if not (hot or picked) else col.lightened(0.25), fade), maxf(1.6, isz / 22.0))
	# Name: two lines at most, without the mark (that's in the corner).
	var nm := String(m.name)
	for cut in [" Mk III", " Mk II", " Mk I"]:
		nm = nm.replace(cut, "")
	draw_multiline_string(f, Vector2(5, 18 + isz + 14), nm.to_upper(), HORIZONTAL_ALIGNMENT_CENTER, size.x - 10, 10, 2, Color(UITheme.TEXT, fade))
	# Bottom line: power draw, or a note.
	var foot := note
	var foot_col := Color(UITheme.ACCENT if warn else UITheme.MUTED, fade)
	if foot == "":
		var pw := int(m.get("power", 0))
		foot = "POWER %d" % pw if pw > 0 else "NO POWER"
		if pw > 0:
			foot_col = Color(col, 0.95 * fade)
	draw_string(f, Vector2(0, size.y - 6), foot, HORIZONTAL_ALIGNMENT_CENTER, size.x, 10, foot_col)
	if progress >= 0.0:
		draw_rect(Rect2(Vector2(8, size.y - 5), Vector2(size.x - 16 - c, 3)), Color(0, 0, 0, 0.6))
		draw_rect(Rect2(Vector2(8, size.y - 5), Vector2((size.x - 16 - c) * clampf(progress, 0.0, 1.0), 3)), col)
