class_name Comlink
extends Control
## Your wrist comlink (Tab): the ship's deck plan. Every room shows what's in
## it and an amber number when something there wants you; click a room to go
## there. Calls with a clock running (Hunker, a ship adrift, High Command)
## can be answered right here.

signal go(room: String, who: String)
signal answer(id: String)
signal records

const SIZE := Vector2(886, 560)
## Where each room sits on the plan (inside the pane).
const PLAN := {
	"cockpit": Rect2(376, 78, 372, 86),
	"bunks": Rect2(32, 204, 154, 112),
	"medbay": Rect2(202, 204, 162, 112),
	"lockers": Rect2(380, 204, 176, 112),
	"war": Rect2(572, 204, 176, 112),
	"reactor": Rect2(32, 356, 332, 88),
	"hangar": Rect2(376, 356, 372, 88),
	"mess": Rect2(32, 464, 332, 66),
}
const NAMES := {"cockpit": "Cockpit", "bunks": "Bunks", "medbay": "Medbay", "lockers": "Lockers", "war": "War room",
	"reactor": "Reactor room", "hangar": "Hangar", "mess": "Mess hall", "hall": "Corridor"}
const LIFT := Rect2(766, 78, 44, 452)

var _pane: PanelContainer
var _plan: Control
var _records: Button
var _sig := ""


func _init() -> void:
	UITheme.fill(self)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false


func _ready() -> void:
	var dim := ColorRect.new()
	dim.color = Color(0.0, 0.02, 0.05, 0.5)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UITheme.fill(dim)
	add_child(dim)
	_pane = PanelContainer.new()
	_pane.add_theme_stylebox_override("panel", UITheme.frame(Color(UITheme.PANEL, 0.9), UITheme.LINE, 0))
	_pane.set_anchors_preset(Control.PRESET_CENTER)
	_pane.custom_minimum_size = SIZE
	_pane.offset_left = -SIZE.x * 0.5
	_pane.offset_right = SIZE.x * 0.5
	_pane.offset_top = -SIZE.y * 0.5 - 12.0
	_pane.offset_bottom = SIZE.y * 0.5 - 12.0
	add_child(_pane)
	_plan = Control.new()
	_plan.draw.connect(_draw_plan)
	_pane.add_child(_plan)
	# [Tab] Put it away, under the pane's right corner.
	var foot := PanelContainer.new()
	foot.add_theme_stylebox_override("panel", UITheme.frame(UITheme.PANEL, UITheme.LINE, 8))
	foot.set_anchors_preset(Control.PRESET_CENTER)
	foot.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	foot.offset_right = SIZE.x * 0.5
	foot.offset_left = foot.offset_right
	foot.offset_top = SIZE.y * 0.5 + 4.0
	add_child(foot)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	foot.add_child(row)
	row.add_child(UITheme.key_cap("Tab", Color("d8f3ff"), 14))
	row.add_child(UITheme.label("Put it away", 16))
	# Under the other corner: the crew records, from wherever you are.
	_records = UITheme.icon_button("person", "Crew records", func(): records.emit(), 20)
	_records.name = "Records"
	_records.set_anchors_preset(Control.PRESET_CENTER)
	_records.offset_left = -SIZE.x * 0.5
	_records.offset_right = _records.offset_left
	_records.offset_top = SIZE.y * 0.5 + 4.0
	_records.offset_bottom = _records.offset_top + 42.0
	_records.set_meta("help", "Everyone's story, and a tip for what's next")
	add_child(_records)


## rooms: id -> {sub, open: bool, here: bool, count: how many alerts}.
## alerts: HubAlerts.list().
func open(rooms: Dictionary, alerts: Array) -> void:
	_sig = ""
	show()
	refresh(rooms, alerts)
	Sfx.play("ui_confirm")


func close() -> void:
	if visible:
		hide()
		Sfx.play("ui_click")


func refresh(rooms: Dictionary, alerts: Array) -> void:
	var direct := alerts.filter(func(a): return a.direct)
	var sig := str([rooms, direct])
	if sig == _sig:
		return
	_sig = sig
	for c in _plan.get_children():
		_plan.remove_child(c)
		c.queue_free()
	var t := UITheme.title("Comlink", 26)
	t.position = Vector2(30, 20)
	_plan.add_child(t)
	var tip := UITheme.label("Click a room: go there", 16, UITheme.MUTED)
	tip.position = Vector2(SIZE.x - 220, 28)
	tip.size.x = 190
	tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_plan.add_child(tip)
	for id in PLAN:
		_plan.add_child(_room(id, rooms.get(id, {"sub": "Sealed", "open": false, "here": false, "count": 0})))
	_calls(direct)
	_plan.queue_redraw()


func _room(id: String, r: Dictionary) -> Button:
	var b := Button.new()
	b.position = PLAN[id].position
	b.size = PLAN[id].size
	b.focus_mode = Control.FOCUS_NONE
	b.disabled = not r.open
	b.set_meta("room", id)
	if r.here:
		UITheme.call_to(b)
	b.pressed.connect(func(): go.emit(id, ""))
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 0)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UITheme.fill(col)
	col.offset_left = 13
	col.offset_top = 9
	col.offset_right = -10
	b.add_child(col)
	var nm := UITheme.title(String(NAMES[id]), 20, UITheme.TEXT if r.open else UITheme.MUTED)
	nm.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(nm)
	var sub := UITheme.label(String(r.sub), 14, UITheme.GOLD if int(r.count) > 0 else UITheme.MUTED, true)
	sub.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(sub)
	if not r.open:
		b.modulate.a = 0.75
	if int(r.count) > 0:
		var badge := UITheme.key_cap(str(int(r.count)), UITheme.GOLD, 14)
		badge.position = Vector2(PLAN[id].size.x - 34, 10)
		b.add_child(badge)
	return b


## Calls you can answer from anywhere: under the hangar, in amber.
func _calls(direct: Array) -> void:
	var box := HBoxContainer.new()
	box.position = Vector2(376, 464)
	box.size = Vector2(372, 66)
	box.add_theme_constant_override("separation", 10)
	_plan.add_child(box)
	if direct.is_empty():
		var quiet := UITheme.label("No calls waiting", 15, Color(UITheme.MUTED, 0.75))
		quiet.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		quiet.position = Vector2(4, 0)
		box.add_child(quiet)
		return
	for a in direct.slice(0, 2):
		var b := UITheme.call_to(UITheme.icon_button("comm", String(a.text) + ("  " + String(a.clock) if a.clock != "" else ""), func(): answer.emit(String(a.id))))
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.set_meta("answer", a.id)
		box.add_child(b)


func _draw_plan() -> void:
	# The lift shaft, and short links between rooms that open on each other.
	var link := Color(UITheme.LINE, 0.55)
	_plan.draw_rect(LIFT, Color(UITheme.BLUE, 0.18))
	_plan.draw_rect(LIFT, Color(UITheme.LINE, 0.6), false, 1.5)
	var f := UITheme.font(600)
	_plan.draw_string(f, LIFT.position + Vector2(0, LIFT.size.y * 0.5 + 6), "Lift", HORIZONTAL_ALIGNMENT_CENTER, LIFT.size.x, 16, UITheme.MUTED)
	for y in [121.0, 260.0, 400.0]:
		_plan.draw_line(Vector2(748, y), Vector2(766, y), link, 4.0)
	for x in [[186.0, 202.0], [364.0, 380.0], [556.0, 572.0]]:
		_plan.draw_line(Vector2(x[0], 260), Vector2(x[1], 260), link, 4.0)
