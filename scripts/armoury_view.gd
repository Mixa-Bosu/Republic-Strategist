extends Control
## The Armoury: its own big menu. Your clones sorted like the tracker
## (Company > Platoon > Detachment), and two story clones standing in the
## room: Sgt Hunker (pilot) explains the game, Lt. Rook (ARC) knows every
## soldier. Hover either for their name tag and click to talk to them.
## Right-click anything (here or anywhere in the game) and Hunker tells you
## what it does.

signal talk_requested(id: String)

const GS := preload("res://scripts/game_state.gd")   # for its static helpers

const CARD := Vector2(128, 188)
const PILOT_NAME := "Sgt Hunker · pilot"
const ARC_NAME := "Lt. Rook · ARC trooper"

const PILOT_TIPS := [
	"Commander! Hunker, best pilot in the sector. Right-click anything you're unsure about and I'll tell you what it does. Anywhere. I know everything. Mostly ships.",
	"Every clone in here is one of your real figures. Add one in your tracker, export, hit Sync: they ship in through your Docks. Like magic, but with paperwork.",
	"Ships level up by winning fights, and every level unlocks an ability. The clankers' crews level up too. Don't let their veterans get away, sir.",
	"Space battle tip: click a ship or its picture at the bottom and the command wheel pops open. Hover a slice and it tells you what it does. Saves so much shouting.",
	"Supplies keep the lights on. Every building eats a little each day. Skip it and things break, and if you borrowed from the Hutts... they send friends.",
	"Want a world to like you? Talk to Minks on the planet panel. Liked worlds pay more. Hated ones hire droids. Ask me how I know. Don't ask me how I know.",
]
const ARC_TIPS := [
	"Rook. I know every man in here. Pick a trooper, you get the short version.",
	"Sorted the way your tracker sorts them. Company, platoon, detachment. Change it there, sync, it changes here.",
	"Ground fights earn XP. Enough XP, promotion. Copy the list from Promotions into your tracker.",
	"Wounded go to an Infirmary, or a med bay on a ship. Slow. They come back. Most of them.",
]

var _speaker := "pilot"
var _tip := {"pilot": 0, "arc": 0}
var _who: Label
var _line: RichTextLabel
var _list: VBoxContainer
var _count: Label
var _units := {}             # tracker unit id -> {name, level, parent}
var _selected := {}
var _view: SubViewport
var _pilot: Node3D
var _arc: Node3D
var _spot: SpotLight3D
var _talk_t := 0.0
var _stage_tag: TalkTag


func _ready() -> void:
	UITheme.fill(self)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var bg := ColorRect.new()
	bg.color = Color(UITheme.BG, 0.99)
	UITheme.fill(bg)
	add_child(bg)

	var root := VBoxContainer.new()
	UITheme.fill(root)
	root.offset_left = 36
	root.offset_right = -36
	root.offset_top = 24
	root.offset_bottom = -20
	root.add_theme_constant_override("separation", 12)
	add_child(root)

	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 20)
	root.add_child(head)
	head.add_child(UITheme.label("ARMOURY", 34, UITheme.ORANGE))
	_count = UITheme.label("", 15, UITheme.MUTED)
	head.add_child(_count)
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(gap)
	var close_b := UITheme.button("✕ Close", close)
	close_b.set_meta("help", "Back to the command room. Esc does the same.")
	head.add_child(close_b)

	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 18)
	root.add_child(body)

	# ---- left: the two helpers and their dialogue box
	var left := VBoxContainer.new()
	left.custom_minimum_size.x = 380
	left.add_theme_constant_override("separation", 10)
	body.add_child(left)
	var vpc := SubViewportContainer.new()
	vpc.stretch = true
	vpc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vpc.set_meta("help", "Sgt Hunker and Lt. Rook. Hover one for their name, click to talk.")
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
	box.custom_minimum_size.y = 170
	left.add_child(box)
	var bcol := VBoxContainer.new()
	bcol.add_theme_constant_override("separation", 6)
	box.add_child(bcol)
	_who = UITheme.label("", 17, UITheme.ORANGE)
	bcol.add_child(_who)
	_line = RichTextLabel.new()
	_line.bbcode_enabled = true
	_line.fit_content = true
	_line.scroll_active = false
	_line.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_line.add_theme_font_size_override("normal_font_size", 15)
	_line.add_theme_font_size_override("bold_font_size", 15)
	bcol.add_child(_line)
	var brow := HBoxContainer.new()
	brow.add_theme_constant_override("separation", 8)
	bcol.add_child(brow)
	var nb := UITheme.button("Next tip ▸", _next_tip)
	nb.set_meta("help", "Hear the next tip from whoever is talking.")
	brow.add_child(nb)
	var sw := UITheme.button("Talk to the other one", func(): _set_speaker("arc" if _speaker == "pilot" else "pilot"))
	sw.set_meta("help", "Switch between the pilot (how the game works) and the ARC trooper (your soldiers).")
	brow.add_child(sw)

	# ---- right: the roster, by company / platoon / detachment
	var scroll := ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	body.add_child(scroll)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 8)
	scroll.add_child(_list)

	root.add_child(UITheme.label("RIGHT-CLICK ANYTHING: HELP   ·   ESC  BACK", 13, UITheme.MUTED))
	Game.changed.connect(func():
		if visible:
			_rebuild())


func _build_stage() -> void:
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.01, 0.02, 0.04)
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
	# Floor: a dark deck with a blue holo ring.
	var floor_mi := MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = 2.2
	disc.bottom_radius = 2.2
	disc.height = 0.05
	floor_mi.mesh = disc
	floor_mi.material_override = Models.mat(Color(0.05, 0.07, 0.1), 0.2, 0.6)
	floor_mi.position.y = -0.025
	_view.add_child(floor_mi)
	var ring := MeshInstance3D.new()
	var tor := TorusMesh.new()
	tor.inner_radius = 2.15
	tor.outer_radius = 2.22
	ring.mesh = tor
	ring.material_override = Models.glow(Color(0.3, 0.6, 1.0), 0.8)
	_view.add_child(ring)
	# Weapon racks behind them (simple shapes).
	for k in 5:
		var rack := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.5, 2.2, 0.12)
		rack.mesh = bm
		rack.material_override = Models.mat(Color(0.12, 0.14, 0.18), 0.25, 0.5)
		rack.position = Vector3(-2.0 + k * 1.0, 1.1, -1.9)
		_view.add_child(rack)
		var lamp := MeshInstance3D.new()
		var lm := BoxMesh.new()
		lm.size = Vector3(0.4, 0.03, 0.02)
		lamp.mesh = lm
		lamp.material_override = Models.glow(Color(0.35, 0.65, 1.0), 0.9)
		lamp.position = Vector3(-2.0 + k * 1.0, 2.0, -1.83)
		_view.add_child(lamp)
	_pilot = TrooperRig.create(1.8, Color.WHITE, "clone_pilot", false)
	_pilot.position = Vector3(-0.75, 0, 0)
	_pilot.rotation_degrees.y = 18
	_view.add_child(_pilot)
	_arc = TrooperRig.create(1.8, Color.WHITE, "clone_arc", false)
	_arc.pose = "crossed"
	_arc.position = Vector3(0.8, 0, -0.2)
	_arc.rotation_degrees.y = -20
	_view.add_child(_arc)
	var cam := Camera3D.new()
	cam.fov = 40
	_view.add_child(cam)
	cam.look_at_from_position(Vector3(0, 1.45, 4.4), Vector3(0, 1.0, 0), Vector3.UP)


func open() -> void:
	show()
	move_to_front()
	_units = {}
	if Game.tracker_path != "":
		var r := ArmyImport.load_troopers(Game.tracker_path)
		if r.ok:
			_units = r.units
	_rebuild()
	_set_speaker(_speaker)


func close() -> void:
	hide()


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel"):
		close()
		get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	if not visible:
		return
	_talk_t += delta
	var who: Node3D = _pilot if _speaker == "pilot" else _arc
	if who and _spot:
		_spot.position = who.position + Vector3(0, 3.2, 1.2)
		_spot.look_at(who.position + Vector3(0, 1.0, 0), Vector3.UP)


# ================================================================ talking

## The pilot (or the ARC) says something in the dialogue box.
func say(text: String, who := "pilot") -> void:
	_speaker = who
	_who.text = PILOT_NAME if who == "pilot" else ARC_NAME
	_line.text = text
	_talk_t = 0.0
	Sfx.play("text_blip")


func _set_speaker(who: String) -> void:
	var tips: Array = PILOT_TIPS if who == "pilot" else ARC_TIPS
	say(tips[int(_tip[who]) % tips.size()], who)


func _next_tip() -> void:
	_tip[_speaker] = int(_tip[_speaker]) + 1
	_set_speaker(_speaker)


func _stage_input(event: InputEvent) -> void:
	# Left half of the stage is Hunker, right half Rook.
	var who := "hunker" if event.position.x < _view.size.x * 0.5 else "rook"
	if event is InputEventMouseMotion:
		_stage_tag.show_for(who, Game.has_new_talk(who))
		_stage_tag.reset_size()
		var x: float = _view.size.x * (0.27 if who == "hunker" else 0.73)
		_stage_tag.position = Vector2(x - _stage_tag.size.x * 0.5, 14)
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		talk_requested.emit(who)


# ================================================================ roster

func _troopers() -> Array:
	var out := []
	for a in Game.armies:
		if a.faction != Game.REPUBLIC:
			continue
		for sq in a.squads:
			for t in sq.troopers:
				if t.get("hero", false):
					continue
				out.append({"t": t, "squad": sq.name, "army": a})
	return out


## Company / platoon / detachment names for a trooper from the tracker's tree.
## Troopers the tracker doesn't know are grouped by ship and squad.
func _place(e: Dictionary) -> Array:
	var t: Dictionary = e.t
	var uid := str(t.get("unit_id", ""))
	var company := ""
	var platoon := ""
	var det := ""
	var seen := {}
	var cur := uid
	while _units.has(cur) and not seen.has(cur):
		seen[cur] = true
		var u: Dictionary = _units[cur]
		var lvl := str(u.get("level", "")).to_lower()
		var nm := str(u.get("name", ""))
		if det == "" and (lvl.contains("detachment") or lvl.contains("squad")):
			det = nm
		elif platoon == "" and lvl.contains("platoon"):
			platoon = nm
		elif company == "" and lvl.contains("company"):
			company = nm
		cur = str(u.get("parent", ""))
	if uid != "" and _units.has(uid) and det == "" and platoon == "" and company == "":
		det = str(_units[uid].get("name", ""))
	if company == "" and platoon == "" and det == "":
		return ["Not in your tracker", String(e.army.name), String(e.squad)]
	return [company if company != "" else "No company", platoon if platoon != "" else "No platoon", det if det != "" else String(e.squad)]


func _rebuild() -> void:
	for c in _list.get_children():
		c.queue_free()
	var all := _troopers()
	_count.text = "%d clones" % all.size()
	var tree := {}
	for e in all:
		var p := _place(e)
		if not tree.has(p[0]):
			tree[p[0]] = {}
		if not tree[p[0]].has(p[1]):
			tree[p[0]][p[1]] = {}
		if not tree[p[0]][p[1]].has(p[2]):
			tree[p[0]][p[1]][p[2]] = []
		tree[p[0]][p[1]][p[2]].append(e)
	var companies := tree.keys()
	companies.sort_custom(func(x, y): return x != "Not in your tracker" and (y == "Not in your tracker" or String(x) < String(y)))
	for co in companies:
		var n := 0
		for pl in tree[co]:
			for d in tree[co][pl]:
				n += tree[co][pl][d].size()
		_list.add_child(_header(String(co).to_upper(), "%d troopers" % n, 0,
			"A company from your tracker. Everything under it is sorted the same way as on the website." if co != "Not in your tracker" else "Clones the tracker doesn't list (story characters or recruits). Grouped by ship and squad."))
		var platoons: Array = tree[co].keys()
		platoons.sort()
		for pl in platoons:
			_list.add_child(_header(String(pl), "", 1, "A platoon: a few detachments that fight together."))
			var dets: Array = tree[co][pl].keys()
			dets.sort()
			for d in dets:
				var list: Array = tree[co][pl][d]
				list.sort_custom(func(x, y):
					var rx := Game.rank_order(x.t.rank)
					var ry := Game.rank_order(y.t.rank)
					return rx < ry if rx != ry else String(x.t.name) < String(y.t.name))
				_list.add_child(_header(String(d), "%d" % list.size(), 2, "A detachment: the squad that lands together in a ground battle. Its top-ranked clone leads it."))
				var flow := HFlowContainer.new()
				flow.add_theme_constant_override("h_separation", 10)
				flow.add_theme_constant_override("v_separation", 10)
				for e in list:
					flow.add_child(_card(e))
				_list.add_child(flow)


func _header(title: String, right: String, depth: int, help: String) -> Control:
	var p := PanelContainer.new()
	var col: Color = [UITheme.BLUE, Color(UITheme.BLUE, 0.6), Color(UITheme.LINE, 0.4)][depth]
	var sb := UITheme.box(Color(0.03, 0.07, 0.13, [0.95, 0.7, 0.4][depth]), col, 5, 8)
	sb.border_width_left = [6, 4, 2][depth]
	sb.content_margin_left = 12 + depth * 4
	p.add_theme_stylebox_override("panel", sb)
	p.set_meta("help", help)
	var row := HBoxContainer.new()
	p.add_child(row)
	var l := UITheme.label(("" if depth == 0 else ("▸ " if depth == 1 else "· ")) + title, [20, 16, 14][depth], UITheme.ORANGE if depth == 0 else UITheme.TEXT)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(l)
	if right != "":
		row.add_child(UITheme.label(right, 13, UITheme.MUTED))
	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_left", depth * 18)
	m.add_child(p)
	return m


func _card(e: Dictionary) -> Control:
	var t: Dictionary = e.t
	var r := Ranks.info(t.rank)
	var b := Button.new()
	b.custom_minimum_size = CARD
	b.focus_mode = Control.FOCUS_NONE
	b.set_meta("help", _about(e))
	b.pressed.connect(func():
		_selected = t
		if String(t.get("cast", "")) != "":
			talk_requested.emit(String(t.cast))   # a story clone: talk to him
		else:
			say(_about(e), "arc"))
	if String(t.get("cast", "")) != "":
		var tag := UITheme.label("💬 TALK", 11, UITheme.ORANGE)
		tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tag.position = Vector2(10, 8)
		b.add_child(tag)
	var col := VBoxContainer.new()
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_theme_constant_override("separation", 2)
	UITheme.fill(col)
	col.offset_left = 6
	col.offset_top = 6
	col.offset_right = -6
	b.add_child(col)
	var pic := TextureRect.new()
	pic.texture = Portraits.of(t)
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pic.custom_minimum_size = Vector2(CARD.x - 12, CARD.x - 12)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	if t.get("wounded", false):
		pic.modulate = Color(1, 0.6, 0.6)
	col.add_child(pic)
	var name := UITheme.label(String(t.name), 14, UITheme.TEXT)
	name.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	name.custom_minimum_size.x = CARD.x - 12
	name.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(name)
	var sub := UITheme.label(r.n if String(t.get("role", "")) == "" else (String(t.role) if String(r.short) == "" else "%s · %s" % [r.short, t.role]), 11, Color(r.c) if t.rank != "private" else UITheme.MUTED)
	sub.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	sub.custom_minimum_size.x = CARD.x - 12
	sub.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(sub)
	return b


## What the ARC says about a trooper.
func _about(e: Dictionary) -> String:
	var t: Dictionary = e.t
	var r := Ranks.info(t.rank)
	var bits := ["[b]%s[/b], %s." % [t.name, r.n]]
	if String(t.get("role", "")) != "":
		bits.append("%s." % t.role)
	var where := String(e.army.name)
	if Game.planets.has(e.army.planet):
		where += " at %s" % Game.planets[e.army.planet].name
	bits.append("With %s, aboard %s." % [e.squad, where])
	var xp := Game.xp_progress(t)
	if xp != "":
		bits.append(xp + ".")
	if t.get("wounded", false):
		bits.append("[color=#ff7070]Wounded: get them to an Infirmary or a med bay.[/color]")
	if int(t.get("kills", 0)) > 0:
		bits.append("%d droids down." % int(t.kills))
	return " ".join(bits)
