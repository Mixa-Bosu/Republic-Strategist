class_name SkillBlock
extends VBoxContainer
## A trooper's six skills (Skills) as a block for any screen that shows him: an
## icon, the name, five marks and what the level does. A right click on a row
## says what the skill is for.

var _man := {}
var _name_w := 84.0


func _init(t: Dictionary, name_w := 84.0) -> void:
	_man = t
	_name_w = name_w
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_theme_constant_override("separation", 1)
	for id in Skills.ALL:
		add_child(_row(id))


func _row(id: String) -> Control:
	var n := Skills.level(_man, id)
	var some := Skills.points(_man, id) > 0
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_STOP
	row.set_meta("help", Skills.help(id))
	row.add_theme_constant_override("separation", 7)
	row.add_child(UITheme.line_icon(String(Skills.INFO[id].icon), 17, UITheme.LINE if some else Color(UITheme.MUTED, 0.7)))
	var l := UITheme.label(Skills.title(id), 15, UITheme.TEXT if some else UITheme.MUTED)
	l.custom_minimum_size.x = _name_w
	row.add_child(l)
	row.add_child(Pips.new(Skills.along(Skills.points(_man, id))))
	var what := UITheme.label(Skills.gives(id, n), 14, UITheme.MUTED)
	what.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	what.clip_text = true
	what.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	row.add_child(what)
	return row


## Five slanted marks, one a level. The next one fills up as he learns.
class Pips extends Control:
	const WIDE := 13.0
	const GAP := 4.0
	const LEAN := 4.0

	var at := 0.0             ## 2.5 = two levels and half of the third

	func _init(n: float, high := 10.0) -> void:
		at = n
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		custom_minimum_size = Vector2(Skills.TOP * (WIDE + GAP) - GAP + LEAN, high)
		size_flags_vertical = Control.SIZE_SHRINK_CENTER

	func _draw() -> void:
		for i in Skills.TOP:
			var x := i * (WIDE + GAP)
			_mark(x, WIDE, Color(UITheme.BLUE, 0.28))
			var full := clampf(at - i, 0.0, 1.0)
			if full > 0.0:
				_mark(x, WIDE * full, UITheme.LINE if full >= 1.0 else Color(UITheme.LINE, 0.55))

	func _mark(x: float, w: float, col: Color) -> void:
		draw_colored_polygon(PackedVector2Array([Vector2(x + LEAN, 0), Vector2(x + LEAN + w, 0), Vector2(x + w, size.y), Vector2(x, size.y)]), col)
