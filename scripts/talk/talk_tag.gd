class_name TalkTag
extends PanelContainer
## The little name tag that pops up over a story character when you hover
## them (command room, Armoury): their name, role and a message icon. The
## icon shows "!" when they have something new to say. Click to talk.

signal talk(id: String)

var id := ""
var _name: Label
var _role: Label
var _icon: Control
var _new := false


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	add_theme_stylebox_override("panel", UITheme.frame(Color(0.012, 0.03, 0.065, 0.94), UITheme.BLUE, 8))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(row)
	_icon = Control.new()
	_icon.custom_minimum_size = Vector2(30, 28)
	_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_icon.draw.connect(_draw_icon)
	row.add_child(_icon)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", -2)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(col)
	_name = UITheme.label("", 15, UITheme.ORANGE)
	_name.add_theme_font_override("font", UITheme.kfont())
	_name.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(_name)
	_role = UITheme.label("", 11, UITheme.MUTED)
	_role.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(_role)
	gui_input.connect(func(ev):
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			talk.emit(id)
			accept_event())
	set_meta("help", "Click to talk. A \"!\" means they have something new to tell you.")


func show_for(char_id: String, has_new: bool, hint := "click to talk") -> void:
	id = char_id
	_new = has_new
	var info := Cast.info(char_id)
	_name.text = String(info.get("short", char_id)).to_upper()
	_role.text = "%s  ·  %s" % ["WOUNDED" if Game.cast_wounded(char_id) else info.get("role", ""), hint]
	_icon.queue_redraw()
	show()


## The same tag for someone who isn't in the cast (a clone in the bunk room).
func show_custom(tag_id: String, title: String, line: String) -> void:
	id = tag_id
	_new = false
	_name.text = title.to_upper()
	_role.text = line
	_icon.queue_redraw()
	show()


func _draw_icon() -> void:
	var c := Color(UITheme.ORANGE) if _new else Color(0.85, 0.92, 1.0)
	var r := Rect2(2, 2, 26, 18)
	_icon.draw_rect(r, Color(c, 0.18))
	_icon.draw_rect(r, c, false, 2.0)
	_icon.draw_colored_polygon(PackedVector2Array([Vector2(8, 20), Vector2(14, 20), Vector2(7, 27)]), c)
	if _new:
		_icon.draw_line(Vector2(15, 5), Vector2(15, 13), c, 3.0)
		_icon.draw_rect(Rect2(13.5, 15, 3, 3), c)
	else:
		for k in 3:
			_icon.draw_circle(Vector2(9 + k * 6, 11), 1.8, c)
