class_name OpPlan
extends Control
## The plan for a mission with several detachments (Operation). The jobs stand
## side by side in the order they're done, each with the detachment that does
## it. Click a job, then one of your detachments below. A job nobody was given
## goes to a team that is flown on by LAAT from an earlier one, and one
## detachment can be given several. It opens with a plan that makes sense, so Go
## is always one click away.

signal go(plan: Dictionary, dice: bool)
signal alone                 # the ordinary mission after all
signal closed                # "Not yet": it waits at the gunship (at_ship)

const WIDE := 1140.0
const CARD := Vector2(352, 300)
const TEAM := Vector2(276, 58)
const SEAT_W := 196.0        # the words beside the commander's picture

var pid := ""
var kind := ""
var plan := {}               # job id -> one of `teams`
var teams: Array = []        # Operation.teams()
var test := false
var at_ship := false         # planned at the gunship (Muster): you can walk away from it again
var _crew := {}              # who does what, the teams that are flown on included (Operation.crew)
var _on := ""                # the job you're giving a detachment to
var _foes := {}              # how many droids a job has, as far as you know
var _pane: PanelContainer


func _init() -> void:
	UITheme.fill(self)
	mouse_filter = Control.MOUSE_FILTER_STOP
	hide()
	var dim := ColorRect.new()
	dim.color = Color(0.0, 0.03, 0.08, 0.55)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UITheme.fill(dim)
	add_child(dim)
	var mid := CenterContainer.new()
	mid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UITheme.fill(mid)
	add_child(mid)
	_pane = PanelContainer.new()
	_pane.add_theme_stylebox_override("panel", UITheme.frame(Color(UITheme.PANEL, 0.94), UITheme.LINE, 22))
	mid.add_child(_pane)


## who: the detachments to pick from (left out: whoever is at pid).
func open(at: String, op: String, who: Array = [], for_test := false, by_gunship := false) -> void:
	pid = at
	kind = op
	test = for_test
	at_ship = by_gunship
	teams = who if not who.is_empty() else Operation.teams(at)
	plan = Operation.suggest(op, teams)
	_on = Operation.OPS[op].main
	for id in Operation.OPS[op].jobs:
		if not plan.has(id):
			_on = id
	_fill()
	show()
	move_to_front()
	_pane.modulate.a = 0.0
	create_tween().tween_property(_pane, "modulate:a", 1.0, 0.25)


func _fill() -> void:
	for c in _pane.get_children():
		_pane.remove_child(c)
		c.queue_free()
	var op: Dictionary = Operation.OPS[kind]
	_crew = Operation.crew(kind, plan)
	var on := {}
	for id in _crew:
		on[id] = _crew[id].team
	_foes = Operation.hostiles(pid, on, test)
	var col := VBoxContainer.new()
	col.custom_minimum_size.x = WIDE
	col.add_theme_constant_override("separation", 14)
	_pane.add_child(col)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 14)
	col.add_child(top)
	var head := VBoxContainer.new()
	head.add_theme_constant_override("separation", 0)
	head.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(head)
	head.add_child(UITheme.title("%s: %s" % [op.title, Game.planets[pid].name], 32))
	head.add_child(UITheme.label("Jobs: %d, detachments: %d" % [op.jobs.size(), Operation.sent(plan).size()], 16, UITheme.MUTED))
	var facts := VBoxContainer.new()
	facts.add_theme_constant_override("separation", 3)
	facts.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top.add_child(facts)
	for f in _facts():
		var h := HBoxContainer.new()
		h.alignment = BoxContainer.ALIGNMENT_END
		h.add_theme_constant_override("separation", 7)
		h.add_child(UITheme.label(String(f[1]), 15, f[2]))
		h.add_child(UITheme.line_icon(String(f[0]), 17, f[2]))
		facts.add_child(h)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_child(row)
	var n := 0
	for id in op.jobs:
		if n > 0:
			row.add_child(UITheme.line_icon("right", 22, UITheme.MUTED))
		n += 1
		row.add_child(_job(id, n))
	col.add_child(UITheme.label("Available detachments: %d" % teams.size(), 15, UITheme.MUTED))
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 10)
	for e in teams:
		grid.add_child(_team(e))
	UITheme.scroll_into(scroll, grid)
	scroll.custom_minimum_size.y = mini(2, ceili(teams.size() / 4.0)) * (TEAM.y + 10.0) - 10.0
	col.add_child(scroll)
	col.add_child(_foot())
	Sfx.wire_buttons(_pane)


## What is known before anyone goes down: [[icon, words, colour]].
func _facts() -> Array:
	var out := []
	if test:
		return [["eye", "Test: nothing saved", UITheme.MUTED]]
	var known := Operation.expected(pid)
	if known != "":
		out.append(["eye", "Enemy status: alerted (%s)" % known, UITheme.ACCENT])
	else:
		out.append(["eye", "Enemy status: unaware", UITheme.GREEN])
	var help := Contacts.help_text(pid, Operation.OPS[kind].jobs.map(func(id): return Operation.JOBS[id].kind))
	if help != "":
		out.append(["comm", help, UITheme.GREEN])
	var air := FieldAir.told(pid)
	if air != "":
		out.append(["cloud", air.trim_suffix("."), UITheme.MUTED])
	var sky: Dictionary = Game.orbit_state(pid)
	if int(sky.get("strikes", 0)) > 0:
		out.append(["ship", "Orbital strikes: %d" % int(sky.strikes), UITheme.MUTED])
	elif int(sky.get("foe_strikes", 0)) > 0:
		out.append(["ship", "Orbit: enemy", UITheme.ACCENT])
	return out


func _face(b: Button, sep := 9) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", sep)
	UITheme.fill(row)
	row.offset_left = 8
	row.offset_right = -10
	b.add_child(row)
	return row


static func _cut(l: Label) -> Label:
	l.clip_text = true
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


## One job: what it is, who does it, and what it means if nobody does.
func _job(id: String, n: int) -> Control:
	var d: Dictionary = Operation.JOBS[id]
	var on := id == _on
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = CARD
	b.set_meta("job", id)
	b.pressed.connect(func():
		_on = id
		_fill())
	UITheme.call_to(b, on)
	if not on:
		b.add_theme_stylebox_override("normal", UITheme.box(Color(UITheme.BLUE_DEEP, 0.4), Color(UITheme.BLUE, 0.6), 11, 10))
	var col := VBoxContainer.new()
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_theme_constant_override("separation", 8)
	UITheme.fill(col)
	col.offset_left = 16
	col.offset_right = -16
	col.offset_top = 13
	col.offset_bottom = -13
	b.add_child(col)
	var top := HBoxContainer.new()
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_theme_constant_override("separation", 10)
	top.add_child(UITheme.line_icon(String(d.icon), 26, UITheme.GOLD if on else UITheme.LINE))
	var name := UITheme.title(String(d.name), 23, UITheme.AMBER_TEXT if on else UITheme.TEXT)
	name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(name)
	top.add_child(UITheme.title(str(n), 23, UITheme.MUTED))
	col.add_child(top)
	var facts := VBoxContainer.new()
	facts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	facts.add_theme_constant_override("separation", -3)
	var who: Dictionary = _crew.get(id, {})
	for f in Operation.facts(id, test):
		var good: bool = String(f[0]) == "Best class" and not who.is_empty() and Operation.good_at(who.team, id)
		facts.add_child(_fact(String(f[0]), String(f[1]), UITheme.GREEN if good else UITheme.TEXT))
	facts.add_child(_fact("Hostiles", str(_foes[id]) if _foes.has(id) else "Unknown", UITheme.TEXT))
	col.add_child(facts)
	col.add_child(_seat(id))
	if String(who.get("from", "")) != "":
		var foot := HBoxContainer.new()
		foot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		foot.add_theme_constant_override("separation", 7)
		foot.add_child(UITheme.line_icon("ship", 16, UITheme.LINE))
		foot.add_child(UITheme.label("LAAT from: %s" % Operation.JOBS[who.from].name, 15, UITheme.LINE))
		col.add_child(foot)
	return b


## "Objective: Slice gate lock unseen"
static func _fact(what: String, much: String, tone: Color) -> Control:
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 6)
	row.add_child(UITheme.label(what + ":", 16, UITheme.MUTED))
	row.add_child(UITheme.label(much, 16, tone))
	return row


## Who does it.
func _seat(id: String) -> Control:
	var p := PanelContainer.new()
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.custom_minimum_size.y = 72
	p.add_theme_stylebox_override("panel", UITheme.inset(8))
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 10)
	p.add_child(row)
	if not _crew.has(id):
		var none := UITheme.label("Unassigned", 17, UITheme.MUTED)
		none.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		none.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(UITheme.line_icon("person", 30, UITheme.MUTED))
		row.add_child(none)
		return p
	var e: Dictionary = _crew[id].team
	row.add_child(HoloHeads.bust(e.boss, 54))
	var col := VBoxContainer.new()
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_theme_constant_override("separation", -2)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	col.add_child(_cut(UITheme.title(String(e.sq.name), 19)))
	col.add_child(_cut(_boss(e.boss, SEAT_W)))
	col.add_child(_cut(UITheme.label("Squad Size: %s" % TeamStats.soldiers(e.sq, _seats()), 15, UITheme.MUTED)))
	var care := TeamStats.care_line(TeamStats.going(e.sq, _seats()))
	col.add_child(_cut(UITheme.label(care[0], 15, UITheme.ACCENT if care[1] else UITheme.MUTED)))
	row.add_child(col)
	if not _crew[id].own:
		p.modulate.a = 0.72      # (nobody gave them this one: they're flown on to it)
		return p
	var x := UITheme.icon_button("x", "", func():
		plan.erase(id)
		_on = id
		_fill(), 14)
	x.tooltip_text = "Remove"
	x.custom_minimum_size = Vector2(32, 32)
	x.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(x)
	return p


## How many of a detachment go: another regiment's men take places.
func _seats() -> int:
	return TeamSize.limit() if test else Muster.seats(pid, Operation.OPS[kind].jobs.map(func(id): return Operation.JOBS[id].kind))


## A detachment to pick, with the number of the job it has.
func _team(e: Dictionary) -> Button:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = TEAM
	b.set_meta("team", String(e.sq.name))
	b.set_meta("help", TeamStats.CARE)
	b.pressed.connect(give.bind(e))
	var row := _face(b)
	var pic := HoloHeads.bust(e.boss, 44)
	pic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(pic)
	var col := VBoxContainer.new()
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_theme_constant_override("separation", -2)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	col.add_child(_cut(UITheme.title(String(e.sq.name), 17)))
	var about := TeamStats.soldiers(e.sq, _seats())
	if e.men.any(func(t): return Abilities.can_slice(t)):
		about += ", Signaller"
	if Downed.medic_in(TeamStats.going(e.sq, _seats())):
		about += ", Medic"
	col.add_child(_cut(UITheme.label(about, 14, UITheme.MUTED)))
	row.add_child(col)
	var jobs: Array = Operation.OPS[kind].jobs
	var does: Array = range(jobs.size()).filter(func(i): return _crew.has(jobs[i]) and is_same(_crew[jobs[i]].team, e)).map(func(i): return str(i + 1))
	if not does.is_empty():
		row.add_child(UITheme.title(", ".join(does), 18, UITheme.LINE))
	return b


## This detachment does the job that is picked, on top of any it has already.
func give(e: Dictionary) -> void:
	if plan.has(_on) and is_same(plan[_on], e):
		plan.erase(_on)
		_fill()
		return
	plan[_on] = e
	if Operation.sent(plan).size() < mini(teams.size(), Operation.most(teams)):
		for id in Operation.OPS[kind].jobs:
			if not plan.has(id):
				_on = id
				break
	_fill()


static func _ranked(t: Dictionary) -> String:
	return "%s %s" % [Ranks.info(String(t.rank)).n, t.name]


## Who leads a detachment, with the short rank where the full one doesn't fit
## into `wide` pixels.
static func _boss(t: Dictionary, wide: float) -> Label:
	var l := UITheme.label("Commander: %s" % _ranked(t), 15, UITheme.MUTED)
	if UITheme.font().get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x > wide:
		l.text = "Commander: %s" % Ranks.called(t)
	return l


func _foot() -> Control:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	if at_ship:
		var back := UITheme.key_button("Esc", "Not yet", close)
		back.custom_minimum_size.y = 46
		h.add_child(back)
	if not test and Contacts.joint_at(pid) == "":
		var one := UITheme.icon_button("person", "Standard mission", func():
			hide()
			alone.emit())
		one.custom_minimum_size.y = 46
		h.add_child(one)
	var no := Operation.problem(kind, plan)
	var boss := Operation.head_of(plan.values())
	var say := UITheme.label(no if no != "" else "Mission Commander: %s" % _ranked(boss), 16, UITheme.ACCENT if no != "" else UITheme.MUTED, true)
	say.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	say.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	say.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	h.add_child(say)
	var dice := UITheme.icon_button("ff", "Auto-resolve", _start.bind(true))
	dice.custom_minimum_size.y = 46
	h.add_child(dice)
	var ok := UITheme.icon_button("up", "Launch", _start.bind(false))
	ok.custom_minimum_size.y = 46
	h.add_child(ok)
	for b in [dice, ok]:
		b.disabled = no != ""
	UITheme.call_to(ok, no == "")
	return h


func close() -> void:
	if visible:
		hide()
		closed.emit()


func _unhandled_input(event: InputEvent) -> void:
	if visible and at_ship and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		close()


func _start(dice: bool) -> void:
	if Operation.problem(kind, plan) != "":
		return
	Sfx.play("ui_confirm")
	hide()
	go.emit(plan, dice)
