extends Control
## Research: Pte Vale's desk. The tree, one branch at a time: columns are the
## levels, lines show what needs what. One project runs at a time. What it opens
## is bought on the ships' own screens.
## Vale stands on the left like Rook does in the Armoury: tips, and a proper
## talk if you click him. Right-click anything and he explains it.
##
## The Classes tab is where the crew's handbooks go: hand one in, Vale reads it,
## and the class and its armour are unlocked (handbooks.gd).

signal talk_requested(id: String)

const GS := preload("res://scripts/game_state.gd")   # for its static helpers

const STANCE := [["walk/at_ease", 14.0, 24.0], ["unarmed_idle", 8.0, 12.0]]      # (PoseFlow.ways)
const VALE_NAME := "Pte. Vale · research"
const TIPS := [
	"Private Vale, sir. Research desk, as per your standing orders. Right-click anything in here and I'll read you the relevant paragraph.",
	"One project at a time, sir. Regulations. It costs credits and supplies up front and takes hours on the war's clock, and it carries on while you're busy elsewhere.",
	"A finished project counts for the whole fleet, sir. Open any ship's screen and the new level is there to buy.",
	"One weapon, one defence, one special on every ship. Decide what she's for, sir. Then write it down. I have a form.",
	"Research Stations on your worlds speed me up by a quarter each. One working station opens the level 2 projects. Two open level 3.",
	"The crew's own handbooks go in the Classes tab, sir. I read one at a time, and it doesn't hold up the ship projects.",
	"The dark markets sell plans as well as gear, sir. No research, no paperwork. I disapprove. It does save time.",
]
## A picture for the projects that give a fleet-wide bonus instead of a module.
const PERK_ICON := {"fly_v19": "fighter", "fly_vwing": "fighter", "fly_arc170": "fighter", "deck_crews": "launch", "sar": "pods", "aces": "rally", "power_routing": "ion", "reactor_1": "core", "reactor_2": "core",
	"fab_1": "repairs", "fab_2": "repairs", "salvage": "tractor", "brig_floor": "battle/door", "team_6": "troop_bay", "team_8": "troop_bay",
	"gun_dc15a": "battle/dc15a", "gun_z6": "battle/z6", "gun_rps6": "battle/rps6"}
const NODE := Vector2(260, 56)       # the smallest a project's box gets
const NODE_MOST := Vector2(440, 78)
const COL_GAP := 30.0
const ROW_GAP := 6.0
const HEAD_H := 26.0
const LEFT_W := 318.0
const EDGE := 36.0

var _branch := "weapons"
var _node_pick := ""
var _tip := 0
var _body: VBoxContainer
var _who: Label
var _line: RichTextLabel
var _vale: RegimentOffice.Caller
var _tabs: HBoxContainer
var _stage_tag: TalkTag
var _live := []               # callables run once a second (progress bars, time left)
var _clock := 0.0


## One project in the tree.
class TreeNode extends Button:
	var node_id := ""
	var _row: HBoxContainer
	var _sub: Label
	var _mark: TextureRect
	var _bar: TextureProgressBar

	func _init(id: String, icon_id: String) -> void:
		node_id = id
		focus_mode = Control.FOCUS_NONE
		_row = HBoxContainer.new()
		_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_row.add_theme_constant_override("separation", 10)
		UITheme.fill(_row)
		_row.offset_left = 10
		_row.offset_right = -10
		add_child(_row)
		if "/" in icon_id:           # (a drawing of its own: the blasters)
			_row.add_child(UITheme.line_icon(icon_id, 34))
		else:
			var pic := Control.new()
			pic.custom_minimum_size = Vector2(32, 32)
			pic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
			pic.draw.connect(func(): SpaceIcons.draw(pic, icon_id, Rect2(Vector2.ZERO, pic.size), UITheme.TEXT, 1.8))
			_row.add_child(pic)
		var col := VBoxContainer.new()
		col.mouse_filter = Control.MOUSE_FILTER_IGNORE
		col.alignment = BoxContainer.ALIGNMENT_CENTER
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		col.add_theme_constant_override("separation", -2)
		_row.add_child(col)
		var name := UITheme.label(String(Research.NODES[id].name), 16)
		name.add_theme_font_override("font", UITheme.font(600))
		_sub = UITheme.label("", 14, UITheme.MUTED)
		for l: Label in [name, _sub]:
			l.clip_text = true
			l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			l.mouse_filter = Control.MOUSE_FILTER_IGNORE
			col.add_child(l)
		_mark = UITheme.line_icon("check", 20, UITheme.GREEN)
		_row.add_child(_mark)
		_bar = UITheme.bar("blue", 4)
		_bar.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
		_bar.offset_left = 10
		_bar.offset_right = -10
		_bar.offset_top = -11
		_bar.offset_bottom = -6
		_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_bar)

	func pick(on: bool) -> void:
		var idle := UITheme.btn_box()
		idle.bg_color = Color(UITheme.BLUE_DEEP, 0.4)
		idle.border_color = Color(UITheme.BLUE, 0.55)
		for st in ["normal", "hover", "pressed", "hover_pressed"]:
			add_theme_stylebox_override(st, UITheme.hot_box() if on else (idle if st == "normal" else UITheme.hover_box()))

	## state: done, active, open, short (can't pay) or locked.
	func tell(state: String, words: String, frac := 0.0) -> void:
		_sub.text = words
		_sub.add_theme_color_override("font_color", {"done": UITheme.GREEN, "active": UITheme.LINE, "short": UITheme.ACCENT.lightened(0.15)}.get(state, UITheme.MUTED))
		_row.modulate.a = 0.6 if state == "locked" else 1.0
		_mark.visible = state in ["done", "locked"]
		if state == "locked":
			_mark.texture = UITheme.line_tex("lock")
			_mark.modulate = UITheme.MUTED
		_bar.visible = state == "active"
		_row.offset_bottom = -7.0 if _bar.visible else 0.0
		_bar.value = frac * 100.0


func _ready() -> void:
	UITheme.fill(self)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var bg := ColorRect.new()
	bg.color = Color(UITheme.BG, 0.94)
	UITheme.fill(bg)
	add_child(bg)

	var root := VBoxContainer.new()
	UITheme.fill(root)
	root.offset_left = EDGE
	root.offset_right = -EDGE
	root.offset_top = 22
	root.offset_bottom = -18
	root.add_theme_constant_override("separation", 12)
	add_child(root)

	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 22)
	root.add_child(head)
	head.add_child(UITheme.title("Research", 34))
	_tabs = HBoxContainer.new()
	_tabs.add_theme_constant_override("separation", 8)
	_tabs.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_tabs.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(_tabs)
	var close_b := UITheme.key_button("Esc", "Close", close)
	close_b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(close_b)

	var cols := HBoxContainer.new()
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cols.add_theme_constant_override("separation", 18)
	root.add_child(cols)
	_build_vale(cols)

	# ---- right: the page
	_body = VBoxContainer.new()
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.add_theme_constant_override("separation", 10)
	cols.add_child(_body)

	Sfx.wire_buttons(self)
	Game.changed.connect(func():
		if visible:
			_rebuild())
	resized.connect(func():
		if visible:
			_rebuild())
	visibility_changed.connect(func():
		if not visible:
			_vale.wake(false))


## The left side: Vale over his projector, and what he has to say.
func _build_vale(into: Control) -> void:
	var left := VBoxContainer.new()
	left.custom_minimum_size.x = LEFT_W
	left.add_theme_constant_override("separation", 10)
	into.add_child(left)
	var stage := Control.new()
	stage.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stage.set_meta("help", "Pte. Vale, research. Click: talk")
	stage.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	stage.gui_input.connect(_stage_input)
	stage.mouse_exited.connect(func(): _stage_tag.hide())
	left.add_child(stage)
	_vale = RegimentOffice.Caller.new()
	_vale.whole = true
	UITheme.fill(_vale)
	stage.add_child(_vale)
	_stage_tag = TalkTag.new()
	_stage_tag.hide()
	_stage_tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.add_child(_stage_tag)

	var box := PanelContainer.new()
	box.add_theme_stylebox_override("panel", UITheme.frame(UITheme.PANEL, UITheme.LINE, 14))
	box.custom_minimum_size.y = 204
	left.add_child(box)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	box.add_child(col)
	_who = UITheme.label(VALE_NAME, 15, UITheme.MUTED)
	_who.add_theme_font_override("font", UITheme.font(600))
	col.add_child(_who)
	_line = RichTextLabel.new()
	_line.bbcode_enabled = true
	_line.fit_content = false
	_line.scroll_active = true
	_line.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_line.add_theme_font_size_override("normal_font_size", 16)
	_line.add_theme_font_size_override("bold_font_size", 16)
	col.add_child(_line)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	col.add_child(row)
	row.add_child(UITheme.icon_button("right", "Next tip", _next_tip, 16))
	row.add_child(UITheme.icon_button("comm", "Talk to Vale", func(): talk_requested.emit("vale"), 18))


## project = jump straight to it in the tree (a ship's screen does that).
func open(project := "") -> void:
	var first := not visible
	show()
	move_to_front()
	_vale.wake(true)
	_vale.show_man(Cast.look_of("vale"), STANCE)
	if Research.NODES.has(project):
		_branch = Research.NODES[project].branch
		_node_pick = project
	elif first and Handbooks.studying() == "" and not Handbooks.held().is_empty():
		_branch = "classes"   # (you've got a book for him)
		_book_pick = Handbooks.held()[0]
	_rebuild()
	if first:
		say(TIPS[_tip % TIPS.size()])


func close() -> void:
	hide()


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel"):
		close()
		get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	if not visible:
		return
	_clock += delta
	if _clock >= 1.0:
		_clock = 0.0
		for f in _live:
			f.call()


func say(text: String) -> void:
	_line.text = text
	Sfx.play("text_blip")


func _next_tip() -> void:
	_tip += 1
	say(TIPS[_tip % TIPS.size()])


func _stage_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		_stage_tag.show_for("vale", Game.has_new_talk("vale"))
		_stage_tag.reset_size()
		_stage_tag.position = Vector2(_vale.size.x * 0.5 - _stage_tag.size.x * 0.5, 14)
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		talk_requested.emit("vale")


# ================================================================ pages

func _rebuild() -> void:
	_live.clear()
	for c in _tabs.get_children() + _body.get_children():
		c.get_parent().remove_child(c)
		c.queue_free()
	_branch_tabs()
	if _branch == "classes":
		_study_strip()
		_classes_page()
	else:
		_research_page()
	Sfx.wire_buttons(_tabs)
	Sfx.wire_buttons(_body)


func _panel(pad := 14) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UITheme.frame(UITheme.PANEL, UITheme.LINE, pad))
	return p


## What the stations give: how fast he works, and which levels are open.
func _stations() -> Label:
	var st: int = Game.lab.stations()
	var l := UITheme.label("Stations: %d  ·  Speed: +%d%%  ·  %s" % [st, int(round((Game.lab.speed() - 1.0) * 100.0)),
		"All levels: open" if st >= 2 else ("Level 2: open. Level 3: 2 stations" if st == 1 else "Level 2: 1 station. Level 3: 2 stations")], 14, UITheme.MUTED)
	l.mouse_filter = Control.MOUSE_FILTER_PASS
	l.set_meta("help", "Research Stations: +25% speed each (max 4). 1 station: level 2 projects. 2 stations: level 3.")
	return l


# ---------------------------------------------------------------- research

func _research_page() -> void:
	if Research.NODES.get(_node_pick, {}).get("branch", "") != _branch:
		_node_pick = _first_pick()
	_project_strip()
	_tree()
	_node_detail(_node_pick)


## Which project a page opens on: the one he works on, or the first you could
## start.
func _first_pick() -> String:
	var ids: Array = Research.branch_nodes(_branch)
	var now: String = Game.lab.active().get("id", "")
	if now in ids:
		return now
	var open: Array = ids.filter(func(id): return not Game.lab.is_done(id) and Research.NODES[id].needs.all(func(n): return Game.lab.is_done(n)))
	return open[0] if not open.is_empty() else ids[0]


## What Vale is working on right now.
func _project_strip() -> void:
	var lab = Game.lab
	var strip := _panel(12)
	_body.add_child(strip)
	var act: Dictionary = lab.active()
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	strip.add_child(row)
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	col.add_theme_constant_override("separation", 5)
	row.add_child(col)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 14)
	col.add_child(top)
	if act.is_empty():
		var idle := UITheme.label("Project: none", 16)
		idle.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		top.add_child(idle)
		top.add_child(_stations())
		return
	var n: Dictionary = Research.NODES[act.id]
	top.add_child(UITheme.title("In progress  ·  %s" % String(n.name), 16))
	var left := UITheme.label("", 15)
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(left)
	top.add_child(_stations())
	var bar := UITheme.bar("blue", 8)
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_child(bar)
	var tick := func():
		if not is_instance_valid(bar):
			return
		bar.value = lab.research_frac() * 100.0
		left.text = "%s left" % GS.turns_text(lab.research_left())
	tick.call()
	_live.append(tick)
	var shelve := UITheme.icon_button("x", "Shelve", func(): say(_or(lab.cancel_research(), "No project to cancel")), 14)
	shelve.set_meta("help", "Cancel project. Refund: 50%.")
	row.add_child(shelve)


## The tree: levels left to right, lines for what needs what. A branch with
## no level 1 projects starts at level 2. The boxes grow into the pane.
func _tree() -> void:
	var lab = Game.lab
	var ids: Array = Research.branch_nodes(_branch)
	var rows := 1
	var low := 3
	for id in ids:
		rows = maxi(rows, int(Research.NODES[id].row) + 1)
		low = mini(low, int(Research.NODES[id].tier))
	var pane := _panel()
	pane.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body.add_child(pane)
	var canvas := Control.new()
	canvas.custom_minimum_size.y = HEAD_H + rows * (NODE.y + ROW_GAP) - ROW_GAP
	pane.add_child(canvas)
	var st: int = lab.stations()
	var heads := {}
	for t in range(low, 4):
		var need: int = Research.STATIONS_FOR_TIER[t]
		var ok: bool = st >= need
		heads[t] = UITheme.label("Level %d%s" % [t, "" if need == 0 else ("  ·  open" if ok else "  ·  needs %d Research Station%s" % [need, "" if need == 1 else "s"])],
			14, UITheme.MUTED if ok else UITheme.ACCENT.lightened(0.15))
		canvas.add_child(heads[t])
	var boxes := {}
	for id in ids:
		var n: Dictionary = Research.NODES[id]
		var nb := TreeNode.new(id, Galaxy.module_icon(n.gives[0]) if not n.gives.is_empty() else PERK_ICON.get(n.get("perk", ""), "scan"))
		nb.pick(id == _node_pick)
		_node_state(nb)
		nb.pressed.connect(func():
			_node_pick = id
			_rebuild())
		canvas.add_child(nb)
		boxes[id] = nb
		if lab.active().get("id", "") == id:
			_live.append(func():
				if is_instance_valid(nb):
					_node_state(nb))
	var lay := func() -> void:
		var wide := 4 - low
		var box := Vector2((canvas.size.x - COL_GAP * (wide - 1)) / wide, (canvas.size.y - HEAD_H + ROW_GAP) / rows - ROW_GAP).clamp(NODE, NODE_MOST)
		for t in heads:
			heads[t].position = Vector2((t - low) * (box.x + COL_GAP), -4)
		for id in boxes:
			boxes[id].position = Vector2((int(Research.NODES[id].tier) - low) * (box.x + COL_GAP), HEAD_H + int(Research.NODES[id].row) * (box.y + ROW_GAP))
			boxes[id].size = box
	canvas.resized.connect(lay)
	canvas.draw.connect(func():
		for id in ids:
			for need in Research.NODES[id].needs:
				var a: Vector2 = boxes[need].position + boxes[need].size * Vector2(1.0, 0.5)
				var b: Vector2 = boxes[id].position + boxes[id].size * Vector2(0.0, 0.5)
				var col := UITheme.LINE if lab.is_done(need) else Color(UITheme.BLUE, 0.5)
				var mx := b.x - COL_GAP * 0.5
				canvas.draw_polyline(PackedVector2Array([a, Vector2(mx, a.y), Vector2(mx, b.y), b - Vector2(8, 0)]), col, 1.6, true)
				canvas.draw_colored_polygon(PackedVector2Array([b, b + Vector2(-8, -5), b + Vector2(-8, 5)]), col))


func _branch_tabs() -> void:
	var lab = Game.lab
	for bid in Research.BRANCH_ORDER:
		if bid == "ground" and Game.json_led:
			continue      # (their detachments are as big as they get: TeamSize)
		var ids: Array = Research.branch_nodes(bid)
		var done: int = ids.filter(func(x): return lab.is_done(x)).size()
		_tab(bid, "%s  %d/%d" % [Research.BRANCHES[bid].name, done, ids.size()], Research.BRANCHES[bid].about)
	var open: int = Handbooks.ORDER.filter(func(b): return Handbooks.done(b)).size()
	var cb := _tab("classes", "Classes  %d/%d" % [open, Handbooks.ORDER.size()], "Classes: most unlock with a handbook from the crew")
	UITheme.badge(cb, _branch != "classes" and Handbooks.studying() == "" and not Handbooks.held().is_empty())   # (a book to hand in)


func _tab(id: String, words: String, help: String) -> Button:
	var b := UITheme.button(words, func():
		_branch = id
		_node_pick = ""
		_rebuild())
	b.focus_mode = Control.FOCUS_NONE
	b.set_meta("help", help)
	UITheme.tab_style(b, id == _branch)
	_tabs.add_child(b)
	return b


func _or(text: String, fallback: String) -> String:
	return text if text != "" else fallback


## Colour and small print for a project box.
func _node_state(nb: TreeNode) -> void:
	var lab = Game.lab
	var id := nb.node_id
	var n: Dictionary = Research.NODES[id]
	if lab.is_done(id):
		var how: String = str(Game.lab_state.get("bought", {}).get(id, ""))
		nb.tell("done", "Researched" if how == "" else "Plans from %s" % how)
		return
	if lab.active().get("id", "") == id:
		nb.tell("active", "In progress  ·  %s left" % GS.turns_text(lab.research_left()), lab.research_frac())
		return
	for need in n.needs:
		if not lab.is_done(need):
			nb.tell("locked", "Needs %s" % String(Research.NODES[need].name))
			return
	var want: int = Research.STATIONS_FOR_TIER[int(n.tier)]
	if lab.stations() < want:
		nb.tell("locked", "Needs %d research station%s" % [want, "" if want == 1 else "s"])
		return
	nb.tell("open" if Game.credits[Game.REPUBLIC] >= int(n.credits) and Game.econ.supplies() >= int(n.supplies) else "short",
		"%s  ·  %d cr  ·  %d sup" % [GS.turns_text(lab.research_seconds(id)), int(n.credits), int(n.supplies)])


## The project you clicked: what it does on the left, what it takes on the right.
func _node_detail(id: String) -> void:
	var lab = Game.lab
	var n: Dictionary = Research.NODES[id]
	var det := _panel()
	det.custom_minimum_size.y = 148
	_body.add_child(det)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 24)
	det.add_child(row)
	var what := VBoxContainer.new()
	what.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	what.add_theme_constant_override("separation", 4)
	row.add_child(what)
	what.add_child(UITheme.title(String(n.name), 20))
	what.add_child(UITheme.label("%s  ·  Level %d" % [Research.BRANCHES[n.branch].name, int(n.tier)], 14, UITheme.MUTED))
	what.add_child(UITheme.label(n.about, 16, UITheme.TEXT, true))
	for mid in n.gives:
		var m: Dictionary = Galaxy.MODULES[mid]
		what.add_child(UITheme.label("Cost per ship: %d credits. %s" % [Game.fittings.price(Fittings.family_of(mid), Fittings.level_of(mid)), m.about], 15, UITheme.LINE, true))
	if n.has("perk") and String(Research.PERKS[n.perk]) != String(n.about):
		what.add_child(UITheme.label("For good: %s." % Research.PERKS[n.perk], 15, UITheme.LINE, true))
	var side := VBoxContainer.new()
	side.custom_minimum_size.x = 250
	side.alignment = BoxContainer.ALIGNMENT_CENTER
	side.add_theme_constant_override("separation", 6)
	row.add_child(side)
	if lab.is_done(id):
		var how: String = str(Game.lab_state.get("bought", {}).get(id, ""))
		_state_line(side, "check", "Researched" if how == "" else "Plans owned (%s)" % how, UITheme.GREEN)
		return
	if lab.active().get("id", "") == id:
		_state_line(side, "flask", "Status: in progress", UITheme.LINE)
		return
	var base: float = float(n.hours) * 3600.0
	var secs: float = lab.research_seconds(id)
	side.add_child(_right(UITheme.label("%d credits  ·  %d supplies  ·  %s" % [int(n.credits), int(n.supplies), GS.turns_text(secs)], 16)))
	if secs < base - 1.0:
		side.add_child(_right(UITheme.label("%s without stations" % GS.turns_text(base), 14, UITheme.MUTED)))
	var why: String = lab.research_problem(id)
	var go := UITheme.icon_button("flask", "Start research", func():
		var r: String = lab.start_research(id)
		Sfx.play("ui_confirm" if r.begins_with("Research started") else "ui_refused")
		say("Logged, sir. %s" % r if r.begins_with("Research started") else r))
	go.disabled = why != ""
	go.custom_minimum_size.y = 42
	go.size_flags_horizontal = Control.SIZE_SHRINK_END
	go.set_meta("help", "Pay and start. Limit: 1 project at a time.")
	UITheme.call_to(go, why == "")
	side.add_child(go)
	if why != "":
		side.add_child(_right(UITheme.label(why, 14, UITheme.ACCENT.lightened(0.15), true)))


func _right(l: Label) -> Label:
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	return l


func _state_line(into: Control, icon: String, words: String, col: Color) -> void:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_END
	row.add_theme_constant_override("separation", 8)
	into.add_child(row)
	row.add_child(UITheme.line_icon(icon, 20, col))
	row.add_child(UITheme.label(words, 16, col))


# ---------------------------------------------------------------- classes

const BOOK_CARD := Vector2(212, 89)
var _book_pick := ""


## What he's reading.
func _study_strip() -> void:
	var strip := _panel(12)
	_body.add_child(strip)
	var id := Handbooks.studying()
	if id == "":
		var held := Handbooks.held()
		strip.add_child(UITheme.label("Handbooks ready: none" if held.is_empty() else "Handbooks ready: %d" % held.size(),
			16, UITheme.TEXT if held.is_empty() else UITheme.GOLD))
		return
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 5)
	strip.add_child(col)
	var top := HBoxContainer.new()
	col.add_child(top)
	var nm := UITheme.title("Vale is reading  ·  %s" % String(Handbooks.BOOKS[id].title), 16)
	nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(nm)
	var left := UITheme.label("", 15)
	top.add_child(left)
	var bar := UITheme.bar("blue", 8)
	col.add_child(bar)
	var tick := func():
		if is_instance_valid(bar):
			bar.value = Handbooks.study_frac() * 100.0
			left.text = "%s left" % GS.turns_text(Handbooks.study_left())
	tick.call()
	_live.append(tick)


func _classes_page() -> void:
	if _book_pick == "":
		var held := Handbooks.held()
		_book_pick = Handbooks.studying() if Handbooks.studying() != "" else (String(held[0]) if not held.is_empty() else String(Handbooks.ORDER[0]))
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	_body.add_child(grid)
	for id in Handbooks.ORDER:
		grid.add_child(_book_card(id))
	_book_detail(_book_pick)


## [short line, colour] for a book's card.
func _book_state(id: String) -> Array:
	var b := Handbooks.info(id)
	if Handbooks.done(id):
		return ["Remembered" if b.has("memory") else "Unlocked", UITheme.GREEN]
	if b.has("tryouts"):
		return ["Teacher: commando squad leader", UITheme.MUTED]
	if b.has("project"):
		return ["Ground project", UITheme.TEXT if Game.lab.active().get("id", "") != b.project else UITheme.GOLD]
	if b.has("memory"):
		var due: bool = Memories.asking() and b.memory == "shields"
		return ["Talk to %s" % Cast.short_of(Memories.doctor()) if due else "From your memory", UITheme.GOLD if due else UITheme.MUTED]
	if Handbooks.studying() == id:
		return ["Status: being read", UITheme.GOLD]
	if Handbooks.holding(id):
		return ["Status: ready to hand in", UITheme.GOLD]
	if b.has("gift"):
		return ["Teacher: %s" % Regiments.title(b.gift), UITheme.MUTED]
	if not Cast.known(b.who):
		return ["Teacher: aboard", UITheme.MUTED]
	return [("Ask %s" if Handbooks.ready(id) else "%s isn't ready") % Cast.short_of(b.who), UITheme.TEXT if Handbooks.ready(id) else UITheme.MUTED]


func _book_card(id: String) -> Button:
	var card := Button.new()
	card.custom_minimum_size = BOOK_CARD
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.focus_mode = Control.FOCUS_NONE
	for st in ["normal", "hover", "pressed", "hover_pressed"]:
		card.add_theme_stylebox_override(st, UITheme.hot_box(UITheme.AMBER_DEEP, 8) if id == _book_pick else (UITheme.btn_box(8) if st == "normal" else UITheme.hover_box(8)))
	card.pressed.connect(func():
		_book_pick = id
		_rebuild())
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 10)
	UITheme.fill(row)
	row.offset_left = 9
	row.offset_right = -9
	row.offset_top = 5
	row.offset_bottom = -5
	card.add_child(row)
	var have := Handbooks.holding(id) or Handbooks.studying() == id or Handbooks.done(id)
	row.add_child(BookCover.make(id, have, Vector2(50, 71)))
	var col := VBoxContainer.new()
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 3)
	row.add_child(col)
	var nm := UITheme.label(Handbooks.entry(id), 17, UITheme.TEXT, true)
	var st := _book_state(id)
	var sub := UITheme.label(String(st[0]), 14, st[1], true)
	for l in [nm, sub]:
		l.add_theme_constant_override("line_spacing", -4)
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		col.add_child(l)
	return card


func _book_detail(id: String) -> void:
	var b := Handbooks.info(id)
	var have := Handbooks.holding(id) or Handbooks.studying() == id or Handbooks.done(id)
	var det := _panel(16)
	det.custom_minimum_size.y = 152
	det.size_flags_vertical = Control.SIZE_EXPAND_FILL      # (as high for one book as for the next)
	_body.add_child(det)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	det.add_child(row)
	row.add_child(BookCover.make(id, have, Vector2(85, 120)))
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 0)
	row.add_child(col)
	col.add_child(UITheme.title(String(b.title) if have else Handbooks.entry(id), 20))
	if have:
		col.add_child(UITheme.label(("From %s. %s" % [Handbooks.owner(id), b.about] if Handbooks.BOOKS.has(id) else String(b.about)), 15, UITheme.MUTED, true))
	var gives := []
	for c in b.opens:
		gives.append("%s  ·  %s" % [Classes.info(c).name, String(Classes.info(c).about).replace("\n", "  ·  ")])
		gives.append("In battle: %s" % ", ".join(Abilities.class_buttons(c).map(func(a): return String(Abilities.info(a).name))))
	var rank := Handbooks.rank_for(b.opens[0])
	var learn := "Training: %s" % ("from %s" % Ranks.info(rank).n if rank != "" else "regiment troopers")
	if Handbooks.BOOKS.has(id) and Handbooks.ways_of(b.opens[0]).size() > 1:
		learn += ", %d turns, %d with both teachers" % [Training.BASIC_TURNS, Training.BOTH]
	if not Game.json_led:
		learn += "  ·  Limit: " + ", ".join(b.opens.map(func(c): return "%s%d" % [String(Classes.info(c).short) + " " if b.opens.size() > 1 else "", Training.limit(c)]))
	var wear := Handbooks.armour_words(id)
	if wear != "":      # (one line, or a book with two classes runs off the screen)
		learn += "  ·  Armour: " + (wear if id in ["medic", "mp"] else wear.trim_suffix(")") + ", plain)")
	gives.append(learn)
	for g in gives:
		col.add_child(UITheme.label(g, 15, UITheme.TEXT, true))
	var fill := Control.new()
	fill.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(fill)
	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", 14)
	col.add_child(foot)
	if Handbooks.done(id):
		_state_line(foot, "check", "Unlocked. Teacher: you." if b.has("memory") else "Unlocked", UITheme.GREEN)
		return
	var why := Handbooks.problem(id)
	var say_it := UITheme.label(why if why != "" else "Reading time: %s" % GS.turns_text(Handbooks.study_seconds(id)), 15, UITheme.TEXT, true)
	say_it.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	foot.add_child(say_it)
	if Handbooks.holding(id):
		var go := UITheme.icon_button("book", "Hand it in", func():
			var no := Handbooks.hand_in(id)
			Sfx.play("ui_confirm" if no == "" else "ui_refused")
			say(no if no != "" else String(b.vale)))
		go.disabled = why != ""
		UITheme.call_to(go, why == "")
		foot.add_child(go)
