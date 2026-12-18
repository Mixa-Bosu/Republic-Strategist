extends Control
## Research and the workshop: Pte Vale's desk (Casper, space overhaul part 3).
##  RESEARCH:  the tree, one branch at a time. Columns are the tiers (Mk I to
##             Mk III), lines show what needs what. One project runs at a
##             time, on the real clock.
##  WORKSHOP:  every schematic you hold as a card. Click one, build it; it
##             comes off the bench into the fleet stores.
##  STORES:    the modules you own and haven't fitted, and what each ship
##             carries. Fitting happens on a ship's Modules page.
## Vale stands on the left like Rook does in the Armoury: tips, and a proper
## talk if you click him. Right-click anything and he explains it.

signal talk_requested(id: String)
signal ship_requested(id: int)

const GS := preload("res://scripts/game_state.gd")   # for its static helpers

const VALE_NAME := "Pte Vale · research & workshop"
const TIPS := [
	"Private Vale, sir. Research desk and workshop, as per your standing orders. Right-click anything in here and I'll read you the relevant paragraph.",
	"One project at a time, sir. Regulations. It costs credits and supplies up front and takes real hours, and it carries on while you're away.",
	"A finished project gives the workshop a schematic. The workshop turns schematics into modules, and modules go into the fleet stores until you fit them.",
	"Every ship has one offence slot, one defence slot and a few utility slots. Her reactor feeds the first two. The best of both never fits, sir. I checked the tables twice.",
	"Research Stations on your worlds speed me up by a quarter each. One working station unlocks the Mk II projects. Two unlock Mk III.",
	"The dark markets sell schematics as well as gear, sir. No research, no paperwork. I disapprove. It does save time.",
	"Fitting is done on the ship's own Modules page. At a shipyard it's instant. Anywhere else a courier brings it from the stores in two hours.",
]
## A picture for the projects that give a fleet-wide bonus instead of a module.
const PERK_ICON := {"deck_crews": "launch", "sar": "pods", "aces": "rally", "power_routing": "ion", "reactor_1": "core", "reactor_2": "core",
	"fab_1": "repairs", "fab_2": "repairs", "salvage": "tractor"}
const NODE := Vector2(262, 56)
const COL_GAP := 30.0
const ROW_GAP := 8.0
const HEAD_H := 24.0

var mode := "research"        # "research", "workshop" or "stores"
var _branch := "weapons"
var _node_pick := ""
var _mod_pick := ""
var _filter := ""
var _tip := 0
var _title: Label
var _tabs := {}
var _status: Label
var _body: VBoxContainer
var _who: Label
var _line: RichTextLabel
var _view: SubViewport
var _vale: Node3D
var _spot: SpotLight3D
var _stage_tag: TalkTag
var _live := []               # callables run once a second (progress bars, time left)
var _clock := 0.0
var _grid_scroll: ScrollContainer
var _keep_scroll := 0
var _detail: VBoxContainer
var _tiles := []


## One project in the tree.
class TreeNode extends Button:
	var node_id := ""
	var state := "open"       # done, active, open, short (can't pay), locked
	var sub := ""
	var picked := false
	var frac := 0.0
	var icon_id := ""

	func _init() -> void:
		focus_mode = Control.FOCUS_NONE
		for st in ["normal", "hover", "pressed", "disabled", "focus"]:
			add_theme_stylebox_override(st, StyleBoxEmpty.new())
		mouse_entered.connect(queue_redraw)
		mouse_exited.connect(queue_redraw)

	func _draw() -> void:
		var n: Dictionary = Research.NODES.get(node_id, {})
		if n.is_empty():
			return
		var col: Color = {"done": Color("6fd18b"), "active": UITheme.GOLD, "open": UITheme.BLUE, "short": UITheme.BLUE, "locked": UITheme.MUTED}[state]
		var hot := is_hovered()
		var c := 8.0
		var pts := PackedVector2Array([Vector2(c, 0), Vector2(size.x, 0), Vector2(size.x, size.y - c), Vector2(size.x - c, size.y), Vector2(0, size.y), Vector2(0, c)])
		var bg := Color(0.03, 0.06, 0.11, 0.96)
		if state == "done":
			bg = Color(0.04, 0.12, 0.08, 0.96)
		elif state == "active":
			bg = Color(0.14, 0.11, 0.02, 0.96)
		if picked or hot:
			bg = bg.lightened(0.08)
		draw_colored_polygon(pts, bg)
		if state == "active":
			draw_rect(Rect2(Vector2(c, size.y - 4), Vector2((size.x - 2 * c) * frac, 3)), col)
		var fade := 0.5 if state == "locked" else 1.0
		draw_polyline(pts + PackedVector2Array([pts[0]]), UITheme.ORANGE if picked else Color(col, (0.9 if hot else 0.6) * fade), 2.0 if picked else 1.2, true)
		SpaceIcons.draw(self, icon_id, Rect2(Vector2(10, 12), Vector2(32, 32)), Color(col if state != "open" and state != "short" else UITheme.TEXT, fade), 1.8)
		var f := UITheme.font()
		draw_string(f, Vector2(52, 23), String(n.name).to_upper(), HORIZONTAL_ALIGNMENT_LEFT, size.x - 60, 13, Color(UITheme.TEXT, fade))
		draw_string(f, Vector2(52, 42), sub, HORIZONTAL_ALIGNMENT_LEFT, size.x - 60, 11, Color(UITheme.ACCENT if state == "short" else col, 0.95 * fade))


func _ready() -> void:
	UITheme.fill(self)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var bg := ColorRect.new()
	bg.color = Color(0, 0, 0, 1)
	UITheme.fill(bg)
	add_child(bg)

	var root := VBoxContainer.new()
	UITheme.fill(root)
	root.offset_left = 36
	root.offset_right = -36
	root.offset_top = 24
	root.offset_bottom = -16
	root.add_theme_constant_override("separation", 10)
	add_child(root)

	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 20)
	root.add_child(head)
	_title = UITheme.label("RESEARCH", 34, UITheme.ORANGE)
	_title.custom_minimum_size.x = 190
	head.add_child(_title)
	for k in [["research", "Research", "The research tree. One project at a time."], ["workshop", "Workshop", "Build modules from the schematics you hold."],
			["stores", "Fleet stores", "The modules you own, and what each ship carries."]]:
		var tb := UITheme.button(k[1], func(): open(k[0]))
		tb.flat = true
		tb.set_meta("help", k[2])
		head.add_child(tb)
		_tabs[k[0]] = tb
	_status = UITheme.label("", 13, UITheme.MUTED)
	_status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_status.mouse_filter = Control.MOUSE_FILTER_PASS
	_status.set_meta("help", "Research Stations are buildings on your worlds. Each working one makes research 25% faster (up to four). One unlocks the Mk II projects, two unlock Mk III.")
	head.add_child(_status)
	var close_b := UITheme.button("✕ Close", close)
	close_b.set_meta("help", "Back to the command room. Esc does the same.")
	head.add_child(close_b)

	var cols := HBoxContainer.new()
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cols.add_theme_constant_override("separation", 18)
	root.add_child(cols)

	# ---- left: Vale and what he has to say
	var left := VBoxContainer.new()
	left.custom_minimum_size.x = 318
	left.add_theme_constant_override("separation", 10)
	cols.add_child(left)
	var vpc := SubViewportContainer.new()
	vpc.stretch = true
	vpc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vpc.set_meta("help", "Pte Vale runs research and the workshop. Hover him for his name, click to talk.")
	vpc.gui_input.connect(_stage_input)
	vpc.mouse_exited.connect(func(): _stage_tag.hide())
	left.add_child(vpc)
	_stage_tag = TalkTag.new()
	_stage_tag.hide()
	_stage_tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vpc.add_child(_stage_tag)
	_view = SubViewport.new()
	_view.own_world_3d = true
	_view.transparent_bg = false
	_view.msaa_3d = Viewport.MSAA_2X
	vpc.add_child(_view)
	_build_stage()
	var box := PanelContainer.new()
	box.add_theme_stylebox_override("panel", UITheme.frame(Color(0.015, 0.035, 0.07, 0.95), Color(UITheme.BLUE, 0.8), 14))
	box.custom_minimum_size.y = 214
	left.add_child(box)
	var bcol := VBoxContainer.new()
	bcol.add_theme_constant_override("separation", 6)
	box.add_child(bcol)
	_who = UITheme.label(VALE_NAME, 17, UITheme.ORANGE)
	bcol.add_child(_who)
	_line = RichTextLabel.new()
	_line.bbcode_enabled = true
	_line.fit_content = false
	_line.scroll_active = true
	_line.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_line.add_theme_font_size_override("normal_font_size", 15)
	_line.add_theme_font_size_override("bold_font_size", 15)
	bcol.add_child(_line)
	var brow := HBoxContainer.new()
	brow.add_theme_constant_override("separation", 8)
	bcol.add_child(brow)
	var nb := UITheme.button("Next tip ▸", _next_tip)
	nb.set_meta("help", "Hear the next tip.")
	brow.add_child(nb)
	var tk := UITheme.button("Talk to Vale", func(): talk_requested.emit("vale"))
	tk.set_meta("help", "A proper conversation: his story, and whatever you want to ask.")
	brow.add_child(tk)

	# ---- right: the page
	_body = VBoxContainer.new()
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.add_theme_constant_override("separation", 8)
	cols.add_child(_body)

	Sfx.wire_buttons(self)
	Game.changed.connect(func():
		if visible:
			_rebuild())


func _build_stage() -> void:
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0, 0, 0)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.4, 0.5, 0.7)
	e.ambient_light_energy = 0.6
	env.environment = e
	_view.add_child(env)
	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-35, 30, 0)
	key.light_energy = 1.0
	_view.add_child(key)
	var rim := OmniLight3D.new()
	rim.position = Vector3(0, 2.4, -1.6)
	rim.light_color = Color(0.4, 0.65, 1.0)
	rim.light_energy = 2.0
	rim.omni_range = 5.0
	_view.add_child(rim)
	_spot = SpotLight3D.new()
	_spot.light_color = Color(1.0, 0.8, 0.55)
	_spot.light_energy = 3.0
	_spot.spot_range = 6.0
	_spot.spot_angle = 22.0
	_view.add_child(_spot)
	# The same black room with LED strips as the Armoury, in workshop gold.
	for k in 6:
		var x: float = [-1.9, -1.25, -0.75, 0.75, 1.25, 1.9][k]
		var led := MeshInstance3D.new()
		var lm := BoxMesh.new()
		lm.size = Vector3(0.035, 2.6 if absf(x) > 1.0 else 1.9, 0.02)
		led.mesh = lm
		led.material_override = Models.glow(Color(1.0, 0.72, 0.2) if k % 3 != 1 else Color(0.3, 0.6, 1.0), 0.9)
		led.position = Vector3(x, 1.5, -1.6 - absf(x) * 0.2)
		_view.add_child(led)
	var sill := MeshInstance3D.new()
	var sm := BoxMesh.new()
	sm.size = Vector3(5.0, 0.025, 0.02)
	sill.mesh = sm
	sill.material_override = Models.glow(Color(1.0, 0.72, 0.2), 0.6)
	sill.position = Vector3(0, 0.35, -1.7)
	_view.add_child(sill)
	_vale = TrooperRig.create(1.8, Color.WHITE, Cast.look_of("vale"), false)
	_vale.rotation_degrees.y = -6
	_view.add_child(_vale)
	var cam := Camera3D.new()
	cam.fov = 40
	_view.add_child(cam)
	cam.look_at_from_position(Vector3(0, 1.6, 1.3), Vector3(0, 1.48, 0), Vector3.UP)
	_spot.position = Vector3(0, 3.2, 1.2)
	_spot.look_at(Vector3(0, 1.0, 0), Vector3.UP)


func open(which := "") -> void:
	if which != "" and which != mode:
		mode = which
		_keep_scroll = 0
	var first := not visible
	show()
	move_to_front()
	_rebuild()
	if first:
		say(TIPS[_tip % TIPS.size()])


func close() -> void:
	hide()


## Jump to a project in the tree (from the workshop's locked cards).
func show_project(node_id: String) -> void:
	var n: Dictionary = Research.NODES.get(node_id, {})
	if n.is_empty():
		return
	mode = "research"
	_branch = n.branch
	_node_pick = node_id
	_rebuild()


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
		_stage_tag.position = Vector2(_view.size.x * 0.5 - _stage_tag.size.x * 0.5, 14)
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		talk_requested.emit("vale")


# ================================================================ pages

func _rebuild() -> void:
	if is_instance_valid(_grid_scroll):
		_keep_scroll = _grid_scroll.scroll_vertical
	_live.clear()
	_tiles.clear()
	_grid_scroll = null
	_detail = null
	for c in _body.get_children():
		c.queue_free()
	_title.text = {"research": "RESEARCH", "workshop": "WORKSHOP", "stores": "FLEET STORES"}[mode]
	for k in _tabs:
		UITheme.tab_style(_tabs[k], k == mode)
	var st: int = Game.lab.stations()
	_status.text = "%d Research Station%s  ·  research speed +%d%%  ·  %s" % [st, "" if st == 1 else "s", int(round((Game.lab.speed() - 1.0) * 100.0)),
		"Mk III unlocked" if st >= 2 else ("Mk II unlocked, Mk III needs 2" if st == 1 else "Mk II needs 1, Mk III needs 2")]
	match mode:
		"workshop":
			_workshop_page()
		"stores":
			_stores_page()
		_:
			_research_page()


func _panel(pad := 10) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UITheme.box(Color(0.012, 0.022, 0.04, 0.95), Color(UITheme.LINE, 0.45), 0, pad))
	return p


func _bar(col: Color) -> Control:
	var b := Control.new()
	b.custom_minimum_size = Vector2(0, 8)
	b.set_meta("frac", 0.0)
	b.draw.connect(func():
		b.draw_rect(Rect2(Vector2.ZERO, b.size), Color(0, 0, 0, 0.7))
		b.draw_rect(Rect2(Vector2.ZERO, Vector2(b.size.x * float(b.get_meta("frac")), b.size.y)), col)
		b.draw_rect(Rect2(Vector2.ZERO, b.size), Color(UITheme.LINE, 0.5), false, 1.0))
	return b


# ---------------------------------------------------------------- research

func _research_page() -> void:
	var lab = Game.lab
	# What Vale is working on right now.
	var strip := _panel()
	_body.add_child(strip)
	var srow := HBoxContainer.new()
	srow.add_theme_constant_override("separation", 14)
	strip.add_child(srow)
	var act: Dictionary = lab.active()
	if act.is_empty():
		var idle := UITheme.label("NO PROJECT RUNNING.  Pick one below. It costs credits and supplies up front, takes real time, and carries on while you're away.", 14, UITheme.MUTED, true)
		idle.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		srow.add_child(idle)
	else:
		var n: Dictionary = Research.NODES[act.id]
		var scol := VBoxContainer.new()
		scol.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		scol.add_theme_constant_override("separation", 4)
		srow.add_child(scol)
		var top := HBoxContainer.new()
		scol.add_child(top)
		var nm := UITheme.label("IN PROGRESS  ·  %s" % String(n.name).to_upper(), 15, UITheme.GOLD)
		nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		top.add_child(nm)
		var left := UITheme.label("", 14, UITheme.TEXT)
		top.add_child(left)
		var bar := _bar(UITheme.GOLD)
		scol.add_child(bar)
		var tick := func():
			if not is_instance_valid(bar):
				return
			bar.set_meta("frac", lab.research_frac())
			bar.queue_redraw()
			left.text = "%s left" % GS.duration_text(lab.research_left())
		tick.call()
		_live.append(tick)
		var shelve := UITheme.button("Shelve", func(): say(_or(lab.cancel_research(), "Nothing to shelve, sir.")))
		shelve.set_meta("help", "Drop this project. Half of what it cost comes back.")
		srow.add_child(shelve)

	# Branches.
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 18)
	_body.add_child(tabs)
	for bid in Research.BRANCH_ORDER:
		var ids: Array = Research.branch_nodes(bid)
		var done: int = ids.filter(func(x): return lab.is_done(x)).size()
		var tb := UITheme.button("%s  %d/%d" % [Research.BRANCHES[bid].name, done, ids.size()], func():
			_branch = bid
			_node_pick = ""
			_rebuild())
		tb.flat = true
		tb.set_meta("help", Research.BRANCHES[bid].about)
		UITheme.tab_style(tb, bid == _branch)
		tabs.add_child(tb)

	# The tree: tiers left to right, lines for what needs what.
	var ids: Array = Research.branch_nodes(_branch)
	var rows := 1
	for id in ids:
		rows = maxi(rows, int(Research.NODES[id].row) + 1)
	var canvas := Control.new()
	canvas.custom_minimum_size = Vector2(NODE.x * 3 + COL_GAP * 2, HEAD_H + rows * (NODE.y + ROW_GAP))
	canvas.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body.add_child(canvas)
	var st: int = lab.stations()
	for t in [1, 2, 3]:
		var need: int = Research.STATIONS_FOR_TIER[t]
		var ok: bool = st >= need
		var hl := UITheme.label("TIER %s%s" % [["", "I", "II", "III"][t], "" if need == 0 else ("  ·  unlocked" if ok else "  ·  needs %d Research Station%s" % [need, "" if need == 1 else "s"])],
			12, UITheme.MUTED if ok else UITheme.ACCENT)
		hl.position = Vector2((t - 1) * (NODE.x + COL_GAP), 0)
		canvas.add_child(hl)
	var spot := func(id: String) -> Vector2:
		var n: Dictionary = Research.NODES[id]
		return Vector2((int(n.tier) - 1) * (NODE.x + COL_GAP), HEAD_H + int(n.row) * (NODE.y + ROW_GAP))
	canvas.draw.connect(func():
		for id in ids:
			for need in Research.NODES[id].needs:
				var a: Vector2 = spot.call(need) + Vector2(NODE.x, NODE.y * 0.5)
				var b: Vector2 = spot.call(id) + Vector2(0, NODE.y * 0.5)
				var col := Color("6fd18b", 0.8) if lab.is_done(need) else Color(UITheme.LINE, 0.5)
				var mx := b.x - COL_GAP * 0.5
				canvas.draw_polyline(PackedVector2Array([a, Vector2(mx, a.y), Vector2(mx, b.y), b]), col, 1.5, true)
				canvas.draw_colored_polygon(PackedVector2Array([b, b + Vector2(-7, -4), b + Vector2(-7, 4)]), col))
	for id in ids:
		var n: Dictionary = Research.NODES[id]
		var nb := TreeNode.new()
		nb.node_id = id
		nb.icon_id = Galaxy.module_icon(n.gives[0]) if not n.gives.is_empty() else PERK_ICON.get(n.get("perk", ""), "scan")
		nb.position = spot.call(id)
		nb.size = NODE
		nb.picked = id == _node_pick
		_node_state(nb)
		nb.pressed.connect(func():
			_node_pick = id
			_rebuild())
		canvas.add_child(nb)
		if nb.state == "active":
			_live.append(func():
				if is_instance_valid(nb):
					_node_state(nb)
					nb.queue_redraw())

	# The project you clicked.
	var det := _panel(12)
	det.custom_minimum_size.y = 150
	_body.add_child(det)
	var dcol := VBoxContainer.new()
	dcol.add_theme_constant_override("separation", 4)
	det.add_child(dcol)
	if _node_pick == "" or not Research.NODES.has(_node_pick):
		dcol.add_child(UITheme.label("Click a project to see what it gives and what it costs. Green: researched. Gold: in progress. Grey: something is still missing.", 13, UITheme.MUTED, true))
		return
	_node_detail(dcol, _node_pick)


func _or(text: String, fallback: String) -> String:
	return text if text != "" else fallback


## Colour and small print for a project box.
func _node_state(nb: TreeNode) -> void:
	var lab = Game.lab
	var id := nb.node_id
	var n: Dictionary = Research.NODES[id]
	if lab.is_done(id):
		nb.state = "done"
		var how: String = str(Game.lab_state.get("bought", {}).get(id, ""))
		nb.sub = "✔ RESEARCHED" if how == "" else "✔ SCHEMATIC FROM %s" % how.to_upper()
		return
	if lab.active().get("id", "") == id:
		nb.state = "active"
		nb.frac = lab.research_frac()
		nb.sub = "IN PROGRESS  ·  %s left" % GS.duration_text(lab.research_left())
		return
	var cost := "%s  ·  %d cr  ·  %d sup" % [GS.duration_text(lab.research_seconds(id)), int(n.credits), int(n.supplies)]
	for need in n.needs:
		if not lab.is_done(need):
			nb.state = "locked"
			nb.sub = "NEEDS %s" % String(Research.NODES[need].name).to_upper()
			return
	var want: int = Research.STATIONS_FOR_TIER[int(n.tier)]
	if lab.stations() < want:
		nb.state = "locked"
		nb.sub = "NEEDS %d RESEARCH STATION%s" % [want, "" if want == 1 else "S"]
		return
	nb.state = "open" if Game.credits[Game.REPUBLIC] >= int(n.credits) and Game.econ.supplies() >= int(n.supplies) else "short"
	nb.sub = cost


func _node_detail(col: VBoxContainer, id: String) -> void:
	var lab = Game.lab
	var n: Dictionary = Research.NODES[id]
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 12)
	col.add_child(top)
	var nm := UITheme.label(String(n.name).to_upper(), 17, UITheme.ORANGE)
	nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(nm)
	top.add_child(UITheme.label("%s  ·  Tier %s" % [Research.BRANCHES[n.branch].name, ["", "I", "II", "III"][int(n.tier)]], 13, UITheme.MUTED))
	col.add_child(UITheme.label(n.about, 13, UITheme.TEXT, true))
	for mid in n.gives:
		var m: Dictionary = Galaxy.MODULES[mid]
		col.add_child(UITheme.label("Schematic: %s  (%s slot%s)  ·  %s" % [m.name, Galaxy.SLOT_NAMES[m.slot], ", draws %d power" % int(m.power) if int(m.get("power", 0)) > 0 else "", m.about], 13, UITheme.GOLD, true))
	if n.has("perk"):
		col.add_child(UITheme.label("Fleet-wide, for good: %s." % Research.PERKS[n.perk], 13, UITheme.GOLD, true))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	col.add_child(row)
	if lab.is_done(id):
		var how: String = str(Game.lab_state.get("bought", {}).get(id, ""))
		row.add_child(UITheme.label("✔ Researched." if how == "" else "✔ You already hold this schematic (%s)." % how, 14, Color("6fd18b")))
		return
	if lab.active().get("id", "") == id:
		row.add_child(UITheme.label("Pte Vale is working on it.", 14, UITheme.GOLD))
		return
	var base: float = float(n.hours) * 3600.0
	var secs: float = lab.research_seconds(id)
	var cost := UITheme.label("%d credits  ·  %d supplies  ·  %s%s" % [int(n.credits), int(n.supplies), GS.duration_text(secs),
		"  (%s without stations)" % GS.duration_text(base) if secs < base - 1.0 else ""], 14, UITheme.TEXT)
	cost.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(cost)
	var why: String = lab.research_problem(id)
	var go := UITheme.button("Start research", func():
		var r: String = lab.start_research(id)
		say("Logged, sir. %s" % r if r.begins_with("Research started") else r))
	go.disabled = why != ""
	go.set_meta("help", "Pays the cost now and starts the clock. One project at a time.")
	row.add_child(go)
	if why != "":
		col.add_child(UITheme.label(why, 12, UITheme.ACCENT, true))


# ---------------------------------------------------------------- workshop

func _chips(count_of: Callable) -> HBoxContainer:
	var chips := HBoxContainer.new()
	chips.add_theme_constant_override("separation", 14)
	for k in [["", "All"], ["off", "Offence"], ["def", "Defence"], ["util", "Utility"]]:
		var cb := UITheme.button("%s %d" % [k[1], int(count_of.call(k[0]))], func():
			_filter = k[0]
			_mod_pick = ""
			_keep_scroll = 0
			_rebuild())
		cb.flat = true
		UITheme.tab_style(cb, _filter == k[0])
		chips.add_child(cb)
	return chips


## A scrolling shelf of module cards. cards: [{id, n, note, dim}].
func _shelf(cards: Array, height: float, on_pick: Callable, empty_text: String) -> void:
	var frame := _panel(8)
	frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body.add_child(frame)
	_grid_scroll = ScrollContainer.new()
	_grid_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_grid_scroll.custom_minimum_size.y = height
	frame.add_child(_grid_scroll)
	var flow := HFlowContainer.new()
	flow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	flow.add_theme_constant_override("h_separation", 8)
	flow.add_theme_constant_override("v_separation", 8)
	_grid_scroll.add_child(flow)
	for e in cards:
		var t := ModuleTile.new(String(e.id), int(e.get("n", 0)), Vector2(108, 112))
		t.note = String(e.get("note", ""))
		t.dim = bool(e.get("dim", false))
		t.warn = bool(e.get("warn", false))
		t.picked = e.id == _mod_pick
		t.pressed.connect(func():
			_mod_pick = String(e.id)
			for o in _tiles:
				o.picked = o.module_id == _mod_pick
				o.queue_redraw()
			on_pick.call())
		flow.add_child(t)
		_tiles.append(t)
	if cards.is_empty():
		var none := UITheme.label(empty_text, 13, UITheme.MUTED, true)
		none.custom_minimum_size.x = 600
		flow.add_child(none)
	if _keep_scroll > 0:
		var keep := _keep_scroll
		var sc := _grid_scroll
		get_tree().process_frame.connect(func():
			if is_instance_valid(sc):
				sc.scroll_vertical = keep, CONNECT_ONE_SHOT)


func _workshop_page() -> void:
	var lab = Game.lab
	# The bench: what's being built.
	var bench := _panel()
	_body.add_child(bench)
	var brow := HBoxContainer.new()
	brow.add_theme_constant_override("separation", 10)
	bench.add_child(brow)
	var jobs: Array = lab.jobs()
	var bt := UITheme.label("THE BENCH\n%d build line%s" % [lab.lines(), "" if lab.lines() == 1 else "s"], 13, UITheme.GOLD)
	bt.custom_minimum_size.x = 96
	bt.mouse_filter = Control.MOUSE_FILTER_PASS
	bt.set_meta("help", "The workshop builds one module at a time (two with the Second build line project). Finished modules go into the fleet stores.")
	brow.add_child(bt)
	if jobs.is_empty():
		var idle := UITheme.label("Nothing on the bench. Click a schematic below and build it: it comes off the bench into the fleet stores.", 13, UITheme.MUTED, true)
		idle.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		idle.custom_minimum_size.y = 64
		idle.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		brow.add_child(idle)
	for i in jobs.size():
		var j: Dictionary = jobs[i]
		var jt := ModuleTile.new(String(j.id), 0, Vector2(92, 96))
		jt.tooltip_text = "%s\nClick to take it off the bench: everything it cost comes back." % Galaxy.module_name(j.id)
		jt.pressed.connect(func(): say(_or(lab.cancel_build(i), "")))
		brow.add_child(jt)
		var tick := func():
			if not is_instance_valid(jt):
				return
			var now: float = GS._now()
			if now < float(j.start):
				jt.note = "WAITING"
				jt.progress = 0.0
			else:
				jt.note = GS.duration_text(float(j.ready_at) - now).to_upper()
				jt.progress = clampf((now - float(j.start)) / maxf(1.0, float(j.ready_at) - float(j.start)), 0.0, 1.0)
			jt.queue_redraw()
		tick.call()
		_live.append(tick)

	# Schematics: what you can build, then what you can't yet.
	var cards := []
	var counts := {"": 0, "off": 0, "def": 0, "util": 0}
	var locked := []
	for mid in Galaxy.MODULES:
		var m: Dictionary = Galaxy.MODULES[mid]
		var known: bool = lab.knows(mid)
		if known:
			counts[""] += 1
			counts[m.slot] += 1
		if _filter != "" and m.slot != _filter:
			continue
		if known:
			# A schematic you hold is never dimmed; a red note says what's short.
			var part: String = Game.econ.module_part(mid)
			var short_part: bool = part != "" and Game.econ.parts_of(part) <= 0
			cards.append({"id": mid, "n": lab.owned(mid), "note": "NEEDS A PART" if short_part else "%d CR" % int(m.cost),
				"warn": short_part or Game.credits[Game.REPUBLIC] < int(m.cost)})
		else:
			locked.append({"id": mid, "n": 0, "note": "DARK MARKET" if m.get("dark", false) else "NO SCHEMATIC", "dim": true})
	var order := {"off": 0, "def": 1, "util": 2}
	var by_slot := func(x, y):
		var sx: int = order[Galaxy.module_slot(x.id)]
		var sy: int = order[Galaxy.module_slot(y.id)]
		if sx != sy:
			return sx < sy
		return String(Galaxy.MODULES[x.id].name) < String(Galaxy.MODULES[y.id].name)
	cards.sort_custom(by_slot)
	locked.sort_custom(by_slot)
	var crow := _chips(func(k): return counts[k])
	_body.add_child(crow)
	var info := UITheme.label("%d schematics held  ·  %d still to find" % [counts[""], Galaxy.MODULES.size() - counts[""]], 13, UITheme.MUTED)
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	crow.add_child(info)
	_shelf(cards + locked, 232, _workshop_detail, "No schematics of that kind yet.")
	var det := _panel(12)
	det.custom_minimum_size.y = 128
	_body.add_child(det)
	_detail = VBoxContainer.new()
	_detail.add_theme_constant_override("separation", 4)
	det.add_child(_detail)
	_workshop_detail()


func _workshop_detail() -> void:
	if not is_instance_valid(_detail):
		return
	for c in _detail.get_children():
		c.queue_free()
	var lab = Game.lab
	if _mod_pick == "" or not Galaxy.MODULES.has(_mod_pick):
		_detail.add_child(UITheme.label("Click a card. Bright cards are schematics you hold: the workshop can build them. Dim ones still need research, or the dark market.", 13, UITheme.MUTED, true))
		return
	var id := _mod_pick
	var m: Dictionary = Galaxy.MODULES[id]
	var top := HBoxContainer.new()
	_detail.add_child(top)
	var nm := UITheme.label(String(m.name).to_upper(), 17, ModuleTile.colour_of(id))
	nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(nm)
	top.add_child(UITheme.label("%s slot%s  ·  you own %d (%d in stores, %d fitted)" % [Galaxy.SLOT_NAMES[m.slot], "  ·  draws %d power" % int(m.power) if int(m.get("power", 0)) > 0 else "",
		lab.owned(id) + lab.fitted(id), lab.owned(id), lab.fitted(id)], 12, UITheme.MUTED))
	_detail.add_child(UITheme.label(m.about, 13, UITheme.TEXT, true))
	if not lab.knows(id):
		var node: String = Research.node_for(id)
		if node != "":
			var row := HBoxContainer.new()
			row.add_theme_constant_override("separation", 12)
			_detail.add_child(row)
			var l := UITheme.label("No schematic yet. Research \"%s\" (%s, Tier %s), or look for it on the dark markets." % [Research.NODES[node].name, Research.BRANCHES[Research.NODES[node].branch].name,
				["", "I", "II", "III"][int(Research.NODES[node].tier)]], 13, UITheme.ACCENT, true)
			l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			row.add_child(l)
			row.add_child(UITheme.button("Show in the tree", func(): show_project(node)))
		else:
			_detail.add_child(UITheme.label("Dark-market gear. Florrum Market and the Rodian Trade Post sell it finished, and some pirates do too.", 13, UITheme.ACCENT, true))
		return
	var c: Dictionary = lab.build_cost(id)
	var parts := "%d credits  ·  %d supplies" % [int(c.credits), int(c.supplies)]
	if String(c.part) != "":
		var have: int = Game.econ.parts_of(c.part)
		parts += "  ·  1 %s (%s)" % [Game.econ.PARTS[c.part].name, "have %d" % have if have > 0 else "buy one in Logistics"]
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	_detail.add_child(row)
	var cl := UITheme.label("%s  ·  takes %s" % [parts, GS.duration_text(lab.build_seconds(id))], 14, UITheme.TEXT, true)
	cl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(cl)
	var why: String = lab.build_problem(id)
	var go := UITheme.button("Build one", func():
		var r: String = lab.build(id)
		say("On the bench, sir. %s" % r.get_slice(". ", 1) if r.contains("on the bench") else r))
	go.disabled = why != ""
	go.set_meta("help", "Pays the cost now. The module comes off the bench into the fleet stores; fit it on a ship's Modules page.")
	row.add_child(go)
	if why != "":
		_detail.add_child(UITheme.label(why, 12, UITheme.ACCENT, true))


# ---------------------------------------------------------------- stores

func _stores_page() -> void:
	var lab = Game.lab
	var everything: Array = lab.stores_list("")
	var crow := _chips(func(k):
		var n := 0
		for e in everything:
			if k == "" or Galaxy.module_slot(e.id) == k:
				n += int(e.n)
		return n)
	_body.add_child(crow)
	var info := UITheme.label("Modules you own and haven't fitted. Fit them on a ship's Modules page.", 13, UITheme.MUTED)
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	crow.add_child(info)
	var cards := []
	for e in lab.stores_list(_filter):
		cards.append({"id": e.id, "n": e.n})
	_shelf(cards, 120, _stores_detail, "The stores are empty. Build modules in the Workshop, or buy them from station traders, the dark markets and pirates.")
	var det := _panel(12)
	det.custom_minimum_size.y = 92
	_body.add_child(det)
	_detail = VBoxContainer.new()
	_detail.add_theme_constant_override("separation", 4)
	det.add_child(_detail)
	_stores_detail()
	# What every ship carries.
	_body.add_child(UITheme.label("FITTED ACROSS THE FLEET", 15, UITheme.ORANGE))
	var sc := ScrollContainer.new()
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.custom_minimum_size.y = 150
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body.add_child(sc)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 4)
	sc.add_child(list)
	for a in Game.armies:
		if a.faction != Game.REPUBLIC or not a.has("ship") or Game.module_slots(a) == 0:
			continue
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		list.add_child(row)
		var sb := UITheme.button(a.name, func(): ship_requested.emit(int(a.id)))
		sb.custom_minimum_size.x = 190
		sb.alignment = HORIZONTAL_ALIGNMENT_LEFT
		sb.set_meta("help", "Open this ship's Modules page to fit or swap.")
		row.add_child(sb)
		for kind in ["off", "def", "util"]:
			var want: int = 1 if kind != "util" else Game.utility_slots(a)
			var have: Array = Game.modules_in(a, kind)
			for i in want:
				var ib := IconButton.new(Galaxy.module_icon(have[i]) if i < have.size() else "empty", Galaxy.module_name(have[i]) if i < have.size() else "Empty %s slot" % String(Galaxy.SLOT_NAMES[kind]).to_lower(), 34)
				ib.accent = ModuleTile.colour_of(have[i]) if i < have.size() else ModuleTile.SLOT_COL[kind]
				ib.active = i < have.size()
				ib.mouse_filter = Control.MOUSE_FILTER_PASS
				ib.disabled = false
				row.add_child(ib)
		var pw := UITheme.label("reactor %d / %d" % [Game.power_used(a), Game.reactor(a)], 13, UITheme.MUTED)
		pw.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pw.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		row.add_child(pw)


func _stores_detail() -> void:
	if not is_instance_valid(_detail):
		return
	for c in _detail.get_children():
		c.queue_free()
	var lab = Game.lab
	if _mod_pick == "" or lab.owned(_mod_pick) <= 0:
		_detail.add_child(UITheme.label("Click a card to read it. To fit one, open a ship below and use her Modules page.", 13, UITheme.MUTED, true))
		return
	var id := _mod_pick
	var m: Dictionary = Galaxy.MODULES[id]
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	_detail.add_child(row)
	var nm := UITheme.label("%s   ·   %s slot%s" % [String(m.name).to_upper(), Galaxy.SLOT_NAMES[m.slot], ", draws %d power" % int(m.power) if int(m.get("power", 0)) > 0 else ""], 15, ModuleTile.colour_of(id))
	nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(nm)
	var back: int = lab.scrap_value(id)
	var sb := UITheme.button("Scrap  ·  +%d supplies" % back, func(): say(lab.scrap(id)))
	sb.set_meta("help", "Break a module you don't need down for supplies. It's gone for good.")
	row.add_child(sb)
	_detail.add_child(UITheme.label(m.about, 13, UITheme.TEXT, true))
