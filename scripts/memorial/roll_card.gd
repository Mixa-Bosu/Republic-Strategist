class_name RollCard
extends Control
## The name that's being read in the roll call, low on the screen: his rank and
## name, and under it his number and where he fell.

var _box: VBoxContainer
var _name: Label
var _sub: Label
var _line: Speech
var _more := 0.0               # seconds till what's under his name is there
var _keys: Control
var _shown := 0.0
var _gone := true


func _init() -> void:
	UITheme.fill(self)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	theme = UITheme.build()
	_box = VBoxContainer.new()
	_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_box.anchor_left = 0.0
	_box.anchor_right = 1.0
	_box.anchor_top = 0.80
	_box.anchor_bottom = 0.80
	_box.add_theme_constant_override("separation", 2)
	add_child(_box)
	_name = UITheme.title("", 44)
	_sub = UITheme.label("", 21, Color("c9d3dc"))
	for l: Label in [_name, _sub]:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		l.add_theme_color_override("font_outline_color", Color(0.01, 0.02, 0.03, 0.75))
		l.add_theme_constant_override("outline_size", 9)
		_box.add_child(l)
	_sub.add_theme_font_override("font", UITheme.font(600))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	row.add_child(UITheme.key_cap("E", Color("d8f3ff"), 14))
	row.add_child(UITheme.label("End", 16))
	row.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT, Control.PRESET_MODE_MINSIZE, 28)
	row.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	row.grow_vertical = Control.GROW_DIRECTION_BEGIN
	row.modulate.a = 0.0
	_keys = row
	add_child(row)
	for n in find_children("*", "Control", true, false):
		(n as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
	_box.modulate.a = 0.0


func name_him(t: Dictionary, line: String, by: CrewWalk.Man, secs: float) -> void:
	var num := String(t.get("num", "")) if CloneNames.has_name(t) else ""
	var where := String((t.get("fell", {}) as Dictionary).get("p", ""))
	_sub.text = ", ".join([num, where].filter(func(s: String) -> bool: return s != "")) + ("\n" + line if line != "" else "")
	_type("%s %s" % [String(Ranks.info(String(t.get("rank", "private"))).n), String(t.get("name", ""))], by, secs * 0.55)
	_more = minf(0.45, secs * 0.3)
	_sub.modulate.a = 0.0


## He says something himself.
func say(text: String, by: CrewWalk.Man) -> void:
	_sub.text = Cast.short_of(by.id)
	_type(text, by, 1.6)
	_more = 0.0


func _type(text: String, by: CrewWalk.Man, most: float) -> void:
	if _line != null:
		_line.stop()
	_gone = false
	_box.modulate.a = 1.0
	_line = Speech.type_out(_name, by.id if by != null else "", text, {"cps": 30.0, "max": most, "unit": 7.0}.merged({"at": by.rig} if by != null else {}))


func up() -> bool:
	return not _gone


func away() -> void:
	_gone = true


func tick(delta: float) -> void:
	_shown += delta
	_keys.modulate.a = 0.75 * smoothstep(2.6, 3.4, _shown)
	if _line != null:
		_line.tick(delta)
	_more -= delta
	if _more <= 0.0:
		_sub.modulate.a = move_toward(_sub.modulate.a, 1.0, delta / 0.3)
	if _gone:
		_box.modulate.a = move_toward(_box.modulate.a, 0.0, delta / 0.5)
