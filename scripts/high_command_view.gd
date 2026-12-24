class_name HighCommandView
extends Control
## The line to High Command (Casper, Dec 23: "The call from high command UI and
## to pick which I go for is not like the UI or menus we currently have, lets
## fix it"). It was a plain pop-up list and then the crew's talk box; now both
## officers stand on the projector like the regiments' commanders
## (RegimentOffice), General Cross on the left, Commodore Tallis on the right,
## each with his order on a pane beside him: take one, both or neither.
##
## The rules and the words are in directives.gd; this is only the screen.

signal closed
signal focus_requested(pid: String)   ## "Show world": the holotable, at the order's world

const IDS := ["hc_army", "hc_navy"]
const PANE := 300.0
const TOP := 84.0
const ICONS := {"hc_army": "helmet", "hc_navy": "ship"}
const STANCES := {
	"hc_army": [["walk/parade", 13.0, 22.0], ["unarmed_idle", 9.0, 14.0]],
	"hc_navy": [["walk/akimbo", 14.0, 24.0], ["unarmed_idle", 8.0, 12.0]],
}

var on := "hc_army"                   ## who is speaking
var _men := {}                        ## id -> RegimentOffice.Caller
var _plates := {}                     ## id -> the box with his name under him
var _panes := {}                      ## id -> [GlassPane, VBoxContainer]
var _orders: Label
var _who: Label
var _line: RichTextLabel
var _said: Speech
var _wait := 0.0                      ## the call is still coming through
var _sure := ""                       ## who hears "Sure?" on the next click
var _sig := ""


func _ready() -> void:
	UITheme.fill(self)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var dim := ColorRect.new()
	var sm := ShaderMaterial.new()
	sm.shader = Shader.new()
	sm.shader.code = SystemMenu.BLUR
	dim.material = sm
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UITheme.fill(dim)
	add_child(dim)

	var head := VBoxContainer.new()
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_theme_constant_override("separation", -4)
	head.anchor_right = 1
	head.offset_top = 20
	add_child(head)
	_orders = UITheme.label("", 18, UITheme.MUTED)
	for l: Label in [UITheme.title("High Command", 32), _orders]:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		head.add_child(l)

	for i in IDS.size():
		_build_side(IDS[i], i == 0)

	# ---- what's being said
	var box := PanelContainer.new()
	box.name = "Said"
	box.add_theme_stylebox_override("panel", UITheme.speech_box(14))
	box.anchor_left = 0.5
	box.anchor_right = 0.5
	box.anchor_top = 1
	box.anchor_bottom = 1
	box.offset_left = -280
	box.offset_right = 280
	box.offset_top = -200
	box.offset_bottom = -76
	box.grow_vertical = Control.GROW_DIRECTION_BEGIN      # (a longer brief grows up, never cut)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(box)
	var words := VBoxContainer.new()
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	words.add_theme_constant_override("separation", 2)
	box.add_child(words)
	_who = UITheme.title("", 17, UITheme.MUTED)
	words.add_child(_who)
	_line = RichTextLabel.new()
	_line.bbcode_enabled = true
	_line.scroll_active = false
	_line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_line.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_line.fit_content = true
	_line.add_theme_font_size_override("normal_font_size", 18)
	words.add_child(_line)

	var foot := HBoxContainer.new()
	foot.alignment = BoxContainer.ALIGNMENT_CENTER
	foot.anchor_right = 1
	foot.anchor_top = 1
	foot.anchor_bottom = 1
	foot.offset_top = -62
	foot.offset_bottom = -20
	foot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(foot)
	var done := UITheme.key_button("Esc", "Hang up", close)
	done.name = "Done"
	done.custom_minimum_size.y = 42
	foot.add_child(done)
	Sfx.wire_buttons(foot)
	Game.changed.connect(func():
		if visible:
			refresh())


## One officer: his hologram in the middle, his order on the pane outside.
func _build_side(id: String, left: bool) -> void:
	var edge := 34.0 + PANE + 8.0
	var man := RegimentOffice.Caller.new()
	man.anchor_left = 0.0 if left else 0.5
	man.anchor_right = 0.5 if left else 1.0
	man.anchor_bottom = 1
	man.offset_left = edge if left else 0.0
	man.offset_right = 0.0 if left else -edge
	man.offset_top = TOP
	man.offset_bottom = -236
	add_child(man)
	_men[id] = man
	var hit := Button.new()          # (click the man himself: he speaks)
	hit.flat = true
	hit.focus_mode = Control.FOCUS_NONE
	for st in ["normal", "hover", "pressed", "hover_pressed"]:
		hit.add_theme_stylebox_override(st, StyleBoxEmpty.new())
	UITheme.fill(hit)
	hit.pressed.connect(hear.bind(id))
	man.add_child(hit)
	var pane := GlassPane.new(0.05 if left else -0.05)
	pane.anchor_left = 0 if left else 1
	pane.anchor_right = pane.anchor_left
	pane.offset_left = 34.0 if left else -34.0 - PANE
	pane.offset_right = pane.offset_left + PANE
	pane.offset_top = TOP
	add_child(pane)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	pane.add_child(col)
	Sfx.wire_buttons(col)
	_panes[id] = [pane, col]


# ================================================================ open / close

## which = who called ("" = whoever has something, a new order first).
func open(which := "") -> void:
	if which == "":
		which = "hc_army"
		for state in ["active", "offer"]:
			for id: String in ["hc_navy", "hc_army"]:      # (the last one it fits, so the Army when both have one)
				if String(Directives.of(id).state) == state:
					which = id
	on = which
	_sure = ""
	_sig = ""
	show()
	move_to_front()
	Sfx.visit_music("high_command", self)
	for id: String in IDS:
		Directives.look_again(id)
		_men[id].wake(true)
		_men[id].calm = 1.0
		_men[id].show_man(Cast.look_of(id), STANCES[id])
	_line.text = ""
	_who.text = ""
	_said = null
	_wait = 0.55
	refresh()


func close() -> void:
	if visible:
		hide()
		closed.emit()


func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED and not _men.is_empty() and not visible:
		for id in _men:
			_men[id].wake(false)
		if _said != null:
			_said.stop()


## A click beside the panes: all of what he's saying at once.
func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_hurry()
		accept_event()


func _unhandled_input(event: InputEvent) -> void:
	if not visible or not event is InputEventKey or not event.pressed or event.echo:
		return
	match event.keycode:
		KEY_ESCAPE:
			close()
		KEY_SPACE, KEY_ENTER:
			_hurry()
		KEY_LEFT, KEY_A:
			hear("hc_army")
		KEY_RIGHT, KEY_D:
			hear("hc_navy")
		_:
			return
	get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	if not visible:
		return
	if _wait > 0.0:
		_wait -= delta
		if _wait <= 0.0:
			for id in _men:
				_men[id].calm = 0.0
			hear(on)
	var going: bool = _said != null and _said.tick(delta)
	for id in _men:
		_men[id].talking = going and id == on
		_men[id].modulate = _men[id].modulate.lerp(Color.WHITE if id == on else Color(0.42, 0.46, 0.52), minf(1.0, delta * 7.0))


# ================================================================ talking

## He says what he wants from you (what = what you just told him: Directives.act).
func hear(id: String, what := "") -> void:
	if _wait > 0.0:
		on = id
		return
	on = id
	var text := Directives.says(id, what)
	_who.text = Cast.short_of(id)
	_said = Speech.type_out(_line, id, text, {"radio": true, "max": 7.0})
	_men[id].gesture(GesturePick.for_line(text))
	refresh()


func _hurry() -> void:
	if _said != null and _said.typing():
		_said.finish()


func _act(id: String, what: String) -> void:
	if what == "world":
		focus_requested.emit(Directives.world_of(Directives.of(id)))
		return
	if what == "abandon" and _sure != id:
		_sure = id
		hear(id, "sure")
		return
	_sure = ""
	Directives.act(id, what)
	hear(id, what)


# ================================================================ the orders

func refresh() -> void:
	var sig := str([on, _sure, IDS.map(func(id): return Directives.of(id)), IDS.map(func(id): return Directives.card(id))])
	if sig == _sig:
		return
	_sig = sig
	var open_n := 0
	var run_n := 0
	for id: String in IDS:
		match String(Directives.of(id).state):
			"offer": open_n += 1
			"active": run_n += 1
		_fill(id)
	_orders.text = "New orders: %d   Accepted: %d" % [open_n, run_n]


func _fill(id: String) -> void:
	var col: VBoxContainer = _panes[id][1]
	for c in col.get_children():
		col.remove_child(c)
		c.queue_free()
	var d := Directives.of(id)
	var info := Cast.info(id)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 10)
	col.add_child(top)
	top.add_child(UITheme.line_icon(ICONS[id], 30, UITheme.LINE))
	var t := VBoxContainer.new()
	t.add_theme_constant_override("separation", -4)
	top.add_child(t)
	t.add_child(UITheme.title(String(info.name), 22))
	t.add_child(UITheme.label("Army orders" if id == "hc_army" else "Navy orders", 15, UITheme.MUTED))
	var rule := ColorRect.new()
	rule.color = Color(UITheme.BLUE, 0.4)
	rule.custom_minimum_size.y = 2
	col.add_child(rule)
	if d.state == "idle":
		col.add_child(UITheme.label("Orders: none right now", 16, UITheme.MUTED))
	else:
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 8)
		col.add_child(h)
		h.add_child(UITheme.line_icon("mark" if d.state == "offer" else "todo", 22, UITheme.GOLD))
		var ti := UITheme.title(Directives.title(d), 20, UITheme.AMBER_TEXT)
		ti.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		ti.custom_minimum_size.x = PANE - 62.0     # (else it wraps by the letter for a moment, and the pane stays that tall)
		ti.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(ti)
	var facts := VBoxContainer.new()
	facts.add_theme_constant_override("separation", -2)
	col.add_child(facts)
	for f in Directives.card(id):
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", 6)
		line.add_child(UITheme.label(String(f[0]) + ":", 16, UITheme.MUTED))
		line.add_child(UITheme.label(String(f[1]), 16, f[2] if f.size() > 2 else UITheme.TEXT))
		facts.add_child(line)
	_streak(col, d)
	var world := Directives.world_of(d)
	if world != "":
		var w := UITheme.icon_button("map", "Show world", _act.bind(id, "world"))
		w.name = "world"
		w.custom_minimum_size.y = 38
		col.add_child(w)
	var bar := HBoxContainer.new()
	bar.add_theme_constant_override("separation", 8)
	col.add_child(bar)
	match String(d.state):
		"offer":
			_button(bar, id, "accept", "check", "Accept", true)
			_button(bar, id, "decline", "x", "Decline")
		"active":
			_button(bar, id, "abandon", "x", "Sure? Counts as failed" if _sure == id else "Call off", _sure == id)
	var pane: GlassPane = _panes[id][0]
	pane.size.y = 0


func _button(bar: HBoxContainer, id: String, what: String, icon: String, text: String, hot := false) -> void:
	var b := UITheme.icon_button(icon, text, _act.bind(id, what))
	b.name = what
	b.custom_minimum_size.y = 42
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UITheme.call_to(b, hot)
	bar.add_child(b)


## Orders done in a row: every third one is a commendation, half the pay again.
func _streak(col: VBoxContainer, d: Dictionary) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 5)
	col.add_child(row)
	row.add_child(UITheme.label("In a row:", 16, UITheme.MUTED))
	var n := int(d.get("streak", 0)) % Directives.STREAK
	for i in Directives.STREAK:
		var last: bool = i == Directives.STREAK - 1
		row.add_child(UITheme.line_icon("star" if last else ("done" if i < n else "todo"), 19, UITheme.LINE if i < n else Color(UITheme.MUTED, 0.6)))
	row.add_child(UITheme.label("+%d%% pay" % roundi((Directives.COMMEND - 1.0) * 100.0), 15, UITheme.GOLD if n == Directives.STREAK - 1 else UITheme.MUTED))
