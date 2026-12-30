class_name HubHud
extends Control
## What's on the screen while you walk the ship: the room's name, one objective,
## the comlink, and tags on the things themselves. No button row: every menu
## lives in its own room, and the comlink (Tab) gets you there.

var tags: HubTags
var _head: VBoxContainer
var _seated := false      # you're at the card table: only what can't wait stays on the screen, top right
var _room: Label
var _day: Label
var _goal: PanelContainer
var _goal_text: Label
var _wait: HBoxContainer
var _wait_text: Label
var _goal_bar: TextureProgressBar
var _goal_n: Label
var _link: PanelContainer
var _link_word: Label
var _badge: PanelContainer
var _badge_n: Label
var _why: Label
var _free: PanelContainer # how you go on walking, only while the mouse is free
var _waits := 0           # how many things wait for you on the comlink
var _new_till := 0        # till when the newest is shown at the table, too (ticks)
var lesson: WalkLesson    # Minks shows you round, once per campaign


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
	_head = head
	_room = UITheme.title("", 28)
	head.add_child(_room)
	_day = UITheme.label("", 17, Color(UITheme.TEXT, 0.92))
	_day.add_theme_font_override("font", UITheme.font(600))
	head.add_child(_day)
	_room.add_theme_color_override("font_shadow_color", Color(0, 0.02, 0.05, 0.8))
	_room.add_theme_constant_override("shadow_outline_size", 5)
	_inked(_day)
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
	# Nothing to do but wait (the supply shuttle): the key that brings it in.
	_wait = HBoxContainer.new()
	_wait.add_theme_constant_override("separation", 9)
	col.add_child(_wait)
	_wait.add_child(UITheme.key_cap("N", UITheme.GOLD, 15))
	_wait_text = UITheme.label("Next turn", 17, UITheme.AMBER_TEXT)
	_wait_text.add_theme_font_override("font", UITheme.font(600))
	_wait.add_child(_wait_text)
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
	_link_word = UITheme.label("Comlink", 18)
	lrow.add_child(_link_word)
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
	_why.add_theme_font_override("font", UITheme.font(600))
	_inked(_why)
	add_child(_why)
	_free = PanelContainer.new()
	_free.add_theme_stylebox_override("panel", UITheme.frame(UITheme.PANEL, UITheme.LINE, 11))
	_free.anchor_left = 0.5
	_free.anchor_right = 0.5
	_free.anchor_top = 1
	_free.anchor_bottom = 1
	_free.offset_bottom = -26
	_free.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_free.grow_vertical = Control.GROW_DIRECTION_BEGIN
	add_child(_free)
	var frow := HBoxContainer.new()
	frow.add_theme_constant_override("separation", 10)
	_free.add_child(frow)
	frow.add_child(UITheme.key_cap("Right-click"))
	frow.add_child(UITheme.label("Walk", 18))
	lesson = WalkLesson.new()
	add_child(lesson)
	for n in find_children("*", "Control", true, false):
		(n as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE


## Small words with no glass behind them: a dark line round each letter, or they
## are lost before a white wall.
static func _inked(l: Label) -> void:
	l.add_theme_color_override("font_outline_color", Color(0.01, 0.04, 0.08, 0.88))
	l.add_theme_constant_override("outline_size", 6)


## At the card table (PlayerCards) and in a lane of the range the screen is for
## what you do there: the comlink is a small faint thing up in the corner till
## something new comes in, and the room's name and the objective wait.
func at_table(yes: bool) -> void:
	if yes == _seated:
		return
	_seated = yes
	for e in [[_link, -26.0, 26.0, 0.0], [_why, -108.0, 82.0, 24.0]]:
		var c: Control = e[0]
		c.anchor_top = 0 if yes else 1
		c.anchor_bottom = c.anchor_top
		c.offset_top = e[2] if yes else e[1]
		c.offset_bottom = c.offset_top + e[3]
	_link.grow_vertical = Control.GROW_DIRECTION_END if yes else Control.GROW_DIRECTION_BEGIN
	for n: Control in [_head, _goal, _free, lesson]:
		n.modulate.a = 0.0 if yes else 1.0
	_new_till = 0
	_seated_link()
	_link.modulate.a = LINK_FAINT if yes else 1.0


const LINK_FAINT := 0.55
const LINK_NEW := 7000         # milliseconds something new is shown for

func _seated_link() -> void:
	var small := _seated and Time.get_ticks_msec() >= _new_till
	_link_word.visible = not small
	_why.visible = not small
	if _seated:
		_link.modulate.a = move_toward(_link.modulate.a, LINK_FAINT if small else 1.0, get_process_delta_time() * 2.0)


## What's up there in that corner then.
func top_right() -> Array:
	return [_link, _why].filter(func(c: Control): return c.visible).map(func(c: Control): return c.get_global_rect()).filter(func(r: Rect2): return r.has_area())


## The cards round the edge of the screen: no tag may lie under one.
func cards() -> Array:
	if _seated:
		return top_right()
	var out := [_head, _goal, _link, lesson].filter(func(c: Control): return c.is_visible_in_tree()).map(func(c: Control): return c.get_global_rect())
	if _why.text != "":       # (its box is wider than its words)
		var r := _why.get_global_rect()
		var w := _why.get_minimum_size().x
		out.append(Rect2(r.end.x - w, r.position.y, w, r.size.y))
	return out.filter(func(r: Rect2): return r.has_area())


func set_room(title: String) -> void:
	_room.text = title


## The first objective still open, and how many of the list are done. When
## that one is only a wait ("wait": how long), it says how to pass the time
## ("Next turn").
func set_goals(list: Array) -> void:
	_goal.visible = false
	var done := 0
	var next := ""
	var wait := false
	for o in list:
		if o.done:
			done += 1
		elif next == "":
			next = String(o.text)
			wait = o.has("wait")
	_wait.visible = wait
	if next == "":
		return
	_goal.visible = true
	Speech.caption(_goal_text, next.get_slice(" (", 0) if next.length() > 60 else next)
	_goal_bar.get_parent().visible = list.size() > 1
	_goal_bar.max_value = list.size()
	_goal_bar.value = done
	_goal_n.text = "%d of %d" % [done, list.size()]


## here: the room you're in (what waits in another one says where).
func set_alerts(alerts: Array, here := "") -> void:
	_badge.visible = not alerts.is_empty()
	_badge_n.text = str(alerts.size())
	if alerts.size() > _waits and _seated:
		_new_till = Time.get_ticks_msec() + LINK_NEW
	_waits = alerts.size()
	if alerts.is_empty():
		_why.text = ""
	else:
		var a: Dictionary = alerts[0]
		var room := String(Comlink.NAMES.get(a.room, a.room)).to_lower()
		var where := " (%s)" % room if here != "" and a.room != here and HubAlerts.leads(a) and not String(a.text).to_lower().ends_with(room) else ""
		Speech.caption(_why, String(a.text) + where + ("  " + String(a.clock) if a.clock != "" else ""))


func tick(free_mouse: bool) -> void:
	if _seated:
		_seated_link()
	if _wait.visible:
		var go := Game.running_next_turn()
		_wait_text.text = "Time is passing" if go else "Next turn"
		_wait.modulate.a = 1.0 if go else 0.72 + 0.28 * sin(Time.get_ticks_msec() * 0.005)
	_day.text = ("Turn %d, %s" % [Game.turn, Game.day_text().get_slice(" ·", 0).to_lower()] if Game.phase == "campaign" and not Prologue.active() else "") \
		+ ("  ·  paused" if Game.phase == "campaign" and Game.is_paused() else "")
	_free.visible = free_mouse and not lesson.visible
	# (a tag in view that says the same is enough)
	_why.modulate.a = move_toward(_why.modulate.a, 0.0 if tags.says(_why.text) else 1.0, get_process_delta_time() * 4.0)
	lesson.stand_at(Vector2((size.x - lesson.size.x) * 0.5, size.y - 26.0))
