extends Control
## Research: Pte Vale's desk (Casper, space overhaul part 3). The tree, one
## branch at a time: columns are the levels, lines show what needs what. One
## project runs at a time. What it opens is bought on the ships' own screens
## (the workshop and the fleet stores went in v0.64).
## Vale stands on the left like Rook does in the Armoury: tips, and a proper
## talk if you click him. Right-click anything and he explains it.
##
## The Classes tab (v0.86) is where the crew's handbooks go: hand one in, Vale
## reads it, and the class and its armour are unlocked (handbooks.gd).

signal talk_requested(id: String)

const GS := preload("res://scripts/game_state.gd")   # for its static helpers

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
	"fab_1": "repairs", "fab_2": "repairs", "salvage": "tractor", "team_6": "troop_bay", "team_8": "troop_bay",
	"gun_dc15a": "battle/dc15a", "gun_z6": "battle/z6", "gun_rps6": "battle/rps6"}
const NODE := Vector2(262, 56)
const COL_GAP := 30.0
const ROW_GAP := 8.0
const HEAD_H := 24.0

var _branch := "weapons"
var _node_pick := ""
var _tip := 0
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


## One project in the tree.
class TreeNode extends Button:
	var node_id := ""
	var state := "open"       # done, active, open, short (can't pay), locked
	var sub := ""
	var picked := false
	var frac := 0.0
	var icon_id := ""
	var _icon: Texture2D      # (a drawing of its own, kept: one nobody holds is gone before it's drawn)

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
		draw_polyline(pts + PackedVector2Array([pts[0]]), UITheme.GOLD if picked else Color(col, (0.9 if hot else 0.6) * fade), 2.0 if picked else 1.2, true)
		var ink := Color(col if state != "open" and state != "short" else UITheme.TEXT, fade)
		if "/" in icon_id:           # (a drawing of its own: the blasters)
			if _icon == null:
				_icon = UITheme.line_tex(icon_id)
			draw_texture_rect(_icon, Rect2(Vector2(9, 11), Vector2(34, 34)), false, ink)
		else:
			SpaceIcons.draw(self, icon_id, Rect2(Vector2(10, 12), Vector2(32, 32)), ink, 1.8)
		var f := UITheme.font()
		draw_string(f, Vector2(52, 23), String(n.name), HORIZONTAL_ALIGNMENT_LEFT, size.x - 60, 13, Color(UITheme.TEXT, fade))
		draw_string(f, Vector2(52, 42), sub, HORIZONTAL_ALIGNMENT_LEFT, size.x - 60, 11, Color(UITheme.ACCENT if state == "short" else col, 0.95 * fade))


func _ready() -> void:
	UITheme.fill(self)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var bg := ColorRect.new()
	bg.color = Color(UITheme.BG, 0.9)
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
	head.add_child(UITheme.label("Research", 34, UITheme.ORANGE))
	_status = UITheme.label("", 13, UITheme.MUTED)
	_status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_status.mouse_filter = Control.MOUSE_FILTER_PASS
	_status.set_meta("help", "Research Stations: +25% speed each (max 4). 1 station: level 2 projects. 2 stations: level 3.")
	head.add_child(_status)
	var close_b := UITheme.button("✕ Close", close)
	close_b.set_meta("help", "Back (Esc)")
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
	vpc.set_meta("help", "Pte. Vale, research. Click: talk")
	vpc.gui_input.connect(_stage_input)
	vpc.mouse_exited.connect(func(): _stage_tag.hide())
	left.add_child(vpc)
	_stage_tag = TalkTag.new()
	_stage_tag.hide()
	_stage_tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vpc.add_child(_stage_tag)
	_view = SubViewport.new()
	_view.own_world_3d = true
	_view.transparent_bg = true
	_view.msaa_3d = Viewport.MSAA_2X
	vpc.add_child(_view)
	_build_stage()
	var box := PanelContainer.new()
	box.add_theme_stylebox_override("panel", UITheme.frame(Color(UITheme.PANEL, 0.9), Color(UITheme.BLUE, 0.8), 14))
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
	nb.set_meta("help", "Next tip")
	brow.add_child(nb)
	var tk := UITheme.button("Talk to Vale", func(): talk_requested.emit("vale"))
	tk.set_meta("help", "Talk")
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
	e.background_mode = Environment.BG_CLEAR_COLOR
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
	# The same black room with LED strips as the Armoury, in gold.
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


## project = jump straight to it in the tree (a ship's screen does that).
func open(project := "") -> void:
	var first := not visible
	show()
	move_to_front()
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
		_stage_tag.position = Vector2(_view.size.x * 0.5 - _stage_tag.size.x * 0.5, 14)
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		talk_requested.emit("vale")


# ================================================================ pages

func _rebuild() -> void:
	_live.clear()
	for c in _body.get_children():
		c.queue_free()
	var st: int = Game.lab.stations()
	_status.text = "Stations: %d  ·  Speed: +%d%%  ·  %s" % [st, int(round((Game.lab.speed() - 1.0) * 100.0)),
		"All levels: open" if st >= 2 else ("Level 2: open. Level 3: 2 stations" if st == 1 else "Level 2: 1 station. Level 3: 2 stations")]
	_research_page()


func _panel(pad := 10) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UITheme.box(Color(UITheme.PANEL, 0.9), Color(UITheme.LINE, 0.45), 0, pad))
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
	if _branch == "classes":
		_study_strip()
		_branch_tabs()
		_classes_page()
		return
	var lab = Game.lab
	# What Vale is working on right now.
	var strip := _panel()
	_body.add_child(strip)
	var srow := HBoxContainer.new()
	srow.add_theme_constant_override("separation", 14)
	strip.add_child(srow)
	var act: Dictionary = lab.active()
	if act.is_empty():
		var idle := UITheme.label("Project: none. Pick one below.", 14, UITheme.MUTED, true)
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
		var nm := UITheme.label("In progress  ·  %s" % String(n.name), 15, UITheme.GOLD)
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
		var shelve := UITheme.button("Shelve", func(): say(_or(lab.cancel_research(), "No project to cancel")))
		shelve.set_meta("help", "Cancel project. Refund: 50%.")
		srow.add_child(shelve)

	_branch_tabs()

	# The tree: levels left to right, lines for what needs what. A branch with
	# no level 1 projects starts at level 2.
	var ids: Array = Research.branch_nodes(_branch)
	var rows := 1
	var low := 3
	for id in ids:
		rows = maxi(rows, int(Research.NODES[id].row) + 1)
		low = mini(low, int(Research.NODES[id].tier))
	var canvas := Control.new()
	canvas.custom_minimum_size = Vector2(NODE.x * 3 + COL_GAP * 2, HEAD_H + rows * (NODE.y + ROW_GAP))
	canvas.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body.add_child(canvas)
	var st: int = lab.stations()
	for t in range(low, 4):
		var need: int = Research.STATIONS_FOR_TIER[t]
		var ok: bool = st >= need
		var hl := UITheme.label("Level %d%s" % [t, "" if need == 0 else ("  ·  open" if ok else "  ·  needs %d Research Station%s" % [need, "" if need == 1 else "s"])],
			12, UITheme.MUTED if ok else UITheme.ACCENT)
		hl.position = Vector2((t - low) * (NODE.x + COL_GAP), 0)
		canvas.add_child(hl)
	var spot := func(id: String) -> Vector2:
		var n: Dictionary = Research.NODES[id]
		return Vector2((int(n.tier) - low) * (NODE.x + COL_GAP), HEAD_H + int(n.row) * (NODE.y + ROW_GAP))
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
		dcol.add_child(UITheme.label("Click a project for cost and effect. Green: done. Gold: in progress. Grey: locked.", 13, UITheme.MUTED, true))
		return
	_node_detail(dcol, _node_pick)


func _branch_tabs() -> void:
	var lab = Game.lab
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 18)
	_body.add_child(tabs)
	for bid in Research.BRANCH_ORDER:
		if bid == "ground" and Game.json_led:
			continue      # (their detachments are as big as they get: TeamSize)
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
	var open: int = Handbooks.ORDER.filter(func(b): return Handbooks.done(b)).size()
	var cb := UITheme.button("Classes  %d/%d" % [open, Handbooks.ORDER.size()], func():
		_branch = "classes"
		_rebuild())
	cb.flat = true
	cb.set_meta("help", "Classes: most unlock with a handbook from the crew")
	UITheme.tab_style(cb, _branch == "classes")
	if _branch != "classes" and Handbooks.studying() == "" and not Handbooks.held().is_empty():
		cb.add_theme_color_override("font_color", UITheme.GOLD)   # (a book to hand in)
	tabs.add_child(cb)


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
		nb.sub = "✔ Researched" if how == "" else "✔ Plans from %s" % how
		return
	if lab.active().get("id", "") == id:
		nb.state = "active"
		nb.frac = lab.research_frac()
		nb.sub = "In progress  ·  %s left" % GS.duration_text(lab.research_left())
		return
	var cost := "%s  ·  %d cr  ·  %d sup" % [GS.duration_text(lab.research_seconds(id)), int(n.credits), int(n.supplies)]
	for need in n.needs:
		if not lab.is_done(need):
			nb.state = "locked"
			nb.sub = "Needs %s" % String(Research.NODES[need].name)
			return
	var want: int = Research.STATIONS_FOR_TIER[int(n.tier)]
	if lab.stations() < want:
		nb.state = "locked"
		nb.sub = "Needs %d research station%s" % [want, "" if want == 1 else "s"]
		return
	nb.state = "open" if Game.credits[Game.REPUBLIC] >= int(n.credits) and Game.econ.supplies() >= int(n.supplies) else "short"
	nb.sub = cost


func _node_detail(col: VBoxContainer, id: String) -> void:
	var lab = Game.lab
	var n: Dictionary = Research.NODES[id]
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 12)
	col.add_child(top)
	var nm := UITheme.label(String(n.name), 17, UITheme.ORANGE)
	nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(nm)
	top.add_child(UITheme.label("%s  ·  Level %d" % [Research.BRANCHES[n.branch].name, int(n.tier)], 13, UITheme.MUTED))
	col.add_child(UITheme.label(n.about, 13, UITheme.TEXT, true))
	for mid in n.gives:
		var m: Dictionary = Galaxy.MODULES[mid]
		col.add_child(UITheme.label("Cost per ship: %d credits. %s" % [Game.fittings.price(Fittings.family_of(mid), Fittings.level_of(mid)), m.about], 13, UITheme.BLUE, true))
	if n.has("perk"):
		col.add_child(UITheme.label("For good: %s." % Research.PERKS[n.perk], 13, UITheme.BLUE, true))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	col.add_child(row)
	if lab.is_done(id):
		var how: String = str(Game.lab_state.get("bought", {}).get(id, ""))
		row.add_child(UITheme.label("✔ Researched." if how == "" else "✔ Plans owned (%s)" % how, 14, Color("6fd18b")))
		return
	if lab.active().get("id", "") == id:
		row.add_child(UITheme.label("Status: in progress", 14, UITheme.GOLD))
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
		Sfx.play("ui_confirm" if r.begins_with("Research started") else "ui_refused")
		say("Logged, sir. %s" % r if r.begins_with("Research started") else r))
	go.disabled = why != ""
	go.set_meta("help", "Pay and start. Limit: 1 project at a time.")
	row.add_child(go)
	if why != "":
		col.add_child(UITheme.label(why, 12, UITheme.ACCENT, true))


# ---------------------------------------------------------------- classes

const BOOK_CARD := Vector2(212, 96)
var _book_pick := ""


## What he's reading.
func _study_strip() -> void:
	var strip := _panel()
	_body.add_child(strip)
	var id := Handbooks.studying()
	if id == "":
		var held := Handbooks.held()
		strip.add_child(UITheme.label("Handbooks: ask the crew" if held.is_empty()
			else ("Handbooks ready: 1. Hand in below." if held.size() == 1 else "Handbooks ready: %d. Hand in below." % held.size()),
			14, UITheme.MUTED if held.is_empty() else UITheme.GOLD, true))
		return
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 4)
	strip.add_child(col)
	var top := HBoxContainer.new()
	col.add_child(top)
	var nm := UITheme.label("Vale is reading  ·  %s" % String(Handbooks.BOOKS[id].title), 15, UITheme.GOLD)
	nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(nm)
	var left := UITheme.label("", 14, UITheme.TEXT)
	top.add_child(left)
	var bar := _bar(UITheme.GOLD)
	col.add_child(bar)
	var tick := func():
		if is_instance_valid(bar):
			bar.set_meta("frac", Handbooks.study_frac())
			bar.queue_redraw()
			left.text = "%s left" % GS.duration_text(Handbooks.study_left())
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
	grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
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
	for side in ["left", "top", "right", "bottom"]:
		row.set("offset_" + side, 9.0 if side in ["left", "top"] else -9.0)
	card.add_child(row)
	var have := Handbooks.holding(id) or Handbooks.studying() == id or Handbooks.done(id)
	row.add_child(BookCover.make(id, have, Vector2(55, 78)))
	var col := VBoxContainer.new()
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 3)
	row.add_child(col)
	var nm := UITheme.label(Handbooks.entry(id), 17, UITheme.TEXT, true)
	var st := _book_state(id)
	var sub := UITheme.label(String(st[0]), 13, st[1], true)
	for l in [nm, sub]:
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		col.add_child(l)
	return card


func _book_detail(id: String) -> void:
	var b := Handbooks.info(id)
	var have := Handbooks.holding(id) or Handbooks.studying() == id or Handbooks.done(id)
	var det := _panel(12)
	det.custom_minimum_size.y = 146
	_body.add_child(det)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	det.add_child(row)
	row.add_child(BookCover.make(id, have, Vector2(85, 120)))
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 4)
	row.add_child(col)
	col.add_child(UITheme.label(String(b.title) if have else Handbooks.entry(id), 19, UITheme.TEXT))
	if have:
		col.add_child(UITheme.label(("From %s. %s" % [Handbooks.owner(id), b.about] if Handbooks.BOOKS.has(id) else String(b.about)), 13, UITheme.MUTED, true))
	var gives := []
	for c in b.opens:
		gives.append("%s  ·  %s" % [Classes.info(c).name, String(Classes.info(c).about).replace("\n", "  ·  ")])
		gives.append("In battle: %s" % ", ".join(Abilities.class_buttons(c).map(func(a): return String(Abilities.info(a).name))))
	if Handbooks.BOOKS.has(id) and Handbooks.ways_of(b.opens[0]).size() > 1:
		gives.append("Training: %d turns, %d with both teachers" % [Training.BASIC_TURNS, Training.BOTH])
	var wear := Handbooks.armour_words(id)
	if wear != "":
		gives.append("Armour: " + (wear if id in ["medic", "mp"] else wear.trim_suffix(")") + ", plain)"))
	if Handbooks.PICKED_MEN.has(id):
		gives.append("Needs: Sergeant or higher")
	for g in gives:
		col.add_child(UITheme.label(g, 13, UITheme.BLUE, true))
	var fill := Control.new()
	fill.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(fill)
	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", 14)
	col.add_child(foot)
	if Handbooks.done(id):
		foot.add_child(UITheme.label("✔ Unlocked. Teacher: you." if b.has("memory") else "✔ Unlocked", 14, UITheme.GREEN))
		return
	var why := Handbooks.problem(id)
	var say_it := UITheme.label(why if why != "" else "Reading time: %s. Runs next to ship projects." % GS.duration_text(Handbooks.study_seconds(id)), 14, UITheme.TEXT, true)
	say_it.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	foot.add_child(say_it)
	if Handbooks.holding(id):
		var go := UITheme.button("Hand it in", func():
			var no := Handbooks.hand_in(id)
			Sfx.play("ui_confirm" if no == "" else "ui_refused")
			say(no if no != "" else String(b.vale)))
		go.disabled = why != ""
		foot.add_child(go)
