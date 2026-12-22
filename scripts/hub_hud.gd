class_name HubHud
extends Control
## What's on the screen while you walk the ship (Casper's hologram look, Dec
## 22): the room's name, one objective, the comlink, and tags on the things
## themselves. No button row: every menu lives in its own room, and the
## comlink (Tab) gets you there.

var tags: HubTags
var _room: Label
var _day: Label
var _goal: PanelContainer
var _goal_text: Label
var _goal_bar: TextureProgressBar
var _goal_n: Label
var _link: PanelContainer
var _badge: PanelContainer
var _badge_n: Label
var _why: Label
var _hint: Label
var _hint_t := 0.0


func _init() -> void:
	UITheme.fill(self)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	tags = HubTags.new()
	add_child(tags)
	# Top left: where you are and when.
	var head := VBoxContainer.new()
	head.position = Vector2(34, 24)
	head.add_theme_constant_override("separation", -2)
	add_child(head)
	_room = UITheme.title("", 28)
	head.add_child(_room)
	_day = UITheme.label("", 16, UITheme.MUTED)
	head.add_child(_day)
	for l in [_room, _day]:
		l.add_theme_color_override("font_shadow_color", Color(0, 0.02, 0.05, 0.8))
		l.add_theme_constant_override("shadow_outline_size", 5)
	# Bottom left: the one thing to do next.
	_goal = PanelContainer.new()
	_goal.add_theme_stylebox_override("panel", UITheme.frame(UITheme.PANEL, UITheme.LINE, 12))
	_goal.anchor_top = 1
	_goal.anchor_bottom = 1
	_goal.offset_left = 34
	_goal.offset_right = 34 + 330
	_goal.offset_top = -98
	_goal.offset_bottom = -26
	_goal.grow_vertical = Control.GROW_DIRECTION_BEGIN
	add_child(_goal)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	_goal.add_child(row)
	row.add_child(UITheme.line_icon("target", 28, UITheme.GOLD))
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	col.add_theme_constant_override("separation", 5)
	row.add_child(col)
	_goal_text = UITheme.label("", 16, UITheme.TEXT, true)
	col.add_child(_goal_text)
	var brow := HBoxContainer.new()
	brow.add_theme_constant_override("separation", 8)
	col.add_child(brow)
	_goal_bar = UITheme.bar("gold", 7)
	_goal_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	brow.add_child(_goal_bar)
	_goal_n = UITheme.label("", 14, UITheme.MUTED)
	brow.add_child(_goal_n)
	# Bottom right: the comlink, and why it's blinking.
	_link = PanelContainer.new()
	_link.add_theme_stylebox_override("panel", UITheme.frame(UITheme.PANEL, UITheme.LINE, 11))
	for side in [_link]:
		side.anchor_left = 1
		side.anchor_right = 1
		side.anchor_top = 1
		side.anchor_bottom = 1
	_link.offset_right = -34
	_link.offset_bottom = -26
	_link.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_link.grow_vertical = Control.GROW_DIRECTION_BEGIN
	add_child(_link)
	var lrow := HBoxContainer.new()
	lrow.add_theme_constant_override("separation", 10)
	_link.add_child(lrow)
	lrow.add_child(UITheme.key_cap("Tab"))
	lrow.add_child(UITheme.label("Comlink", 18))
	_badge = UITheme.key_cap("0", UITheme.GOLD)
	_badge_n = _badge.get_child(0)
	lrow.add_child(_badge)
	_why = UITheme.label("", 16, UITheme.GOLD)
	_why.anchor_left = 1
	_why.anchor_right = 1
	_why.anchor_top = 1
	_why.anchor_bottom = 1
	_why.offset_right = -36
	_why.offset_left = -600
	_why.offset_top = -108
	_why.offset_bottom = -84
	_why.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_why.add_theme_color_override("font_shadow_color", Color(0, 0.02, 0.05, 0.8))
	_why.add_theme_constant_override("shadow_outline_size", 5)
	add_child(_why)
	_hint = UITheme.label("", 15, UITheme.MUTED)
	_hint.anchor_right = 1
	_hint.anchor_top = 1
	_hint.anchor_bottom = 1
	_hint.offset_top = -50
	_hint.offset_bottom = -26
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_hint)
	for n in find_children("*", "Control", true, false):
		(n as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE


## The controls, for a while (after stepping back, or freeing the mouse).
func show_hint(sec: float) -> void:
	_hint_t = maxf(_hint_t, sec)


func set_room(title: String) -> void:
	_room.text = title


## The first objective still open, and how many of the list are done.
func set_goals(list: Array) -> void:
	_goal.visible = false
	var done := 0
	var next := ""
	for o in list:
		if o.done:
			done += 1
		elif next == "":
			next = String(o.text)
	if next == "":
		return
	_goal.visible = true
	_goal_text.text = next.get_slice(":", 0) if next.length() > 60 and next.contains(":") else next
	_goal_bar.get_parent().visible = list.size() > 1
	_goal_bar.max_value = list.size()
	_goal_bar.value = done
	_goal_n.text = "%d of %d" % [done, list.size()]


func set_alerts(alerts: Array) -> void:
	_badge.visible = not alerts.is_empty()
	_badge_n.text = str(alerts.size())
	_why.text = ""
	if not alerts.is_empty():
		var a: Dictionary = alerts[0]
		_why.text = String(a.text) + ("  " + String(a.clock) if a.clock != "" else "")


func tick(delta: float, free_mouse: bool) -> void:
	_day.text = ("Turn %d, %s" % [Game.turn, Game.day_text().get_slice(" ·", 0).to_lower()] if Game.phase == "campaign" and not Prologue.active() else "") \
		+ ("  ·  paused" if Game.phase == "campaign" and Game.is_paused() else "")
	_hint_t = maxf(0.0, _hint_t - delta)
	if free_mouse:
		_hint.text = "Mouse free. Right click to walk again"
		_hint.add_theme_color_override("font_color", UITheme.GOLD)
		_hint.modulate.a = 1.0
	else:
		_hint.text = "WASD walk     E use     Right click frees the mouse     Esc menu"
		_hint.add_theme_color_override("font_color", UITheme.MUTED)
		_hint.modulate.a = clampf(_hint_t / 1.5, 0.0, 1.0)
