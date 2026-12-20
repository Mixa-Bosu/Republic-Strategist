extends Control
## The Armoury and the Hangar: one big menu, two tabs (Casper, Dec 17).
##  ARMOURY: your clones sorted like the tracker (Company > Platoon >
##           Detachment) as 3D headshot cards. Lt. Rook (ARC) stands on the
##           left and talks you through them. Click a clone: his own panel
##           slides in from the right, stopping short of Rook.
##  HANGAR:  your ships, with Sgt Hunker (pilot) doing the same job.
## Hover the helper for his name tag and click to talk to him. Right-click
## anything and whoever is on duty explains it.

signal talk_requested(id: String)
signal ship_requested(id: int)

const GS := preload("res://scripts/game_state.gd")   # for its static helpers

const CARD := Vector2(128, 188)
const PILOT_NAME := "Sgt Hunker · pilot"
const ARC_NAME := "Lt. Rook · ARC trooper"

const PILOT_TIPS := [
	"Commander! Welcome to my hangar. Hunker, best pilot in the sector. Right-click anything you're unsure about and I'll tell you what it does. Mostly ships.",
	"Click a ship for its full sheet: paint, crew, hardpoints, med bay. Hover the little icons for what's bolted on.",
	"Pulling a ship out of a siege? She needs about fifteen minutes to regroup before she jumps. She keeps shooting till then.",
	"Ships level up by winning fights, and every level unlocks an ability. The clankers' crews level up too. Don't let their veterans get away, sir.",
	"Space battle tip: click a ship or its picture at the bottom and the command wheel pops open. Hover a slice and it tells you what it does. Saves so much shouting.",
	"Supplies keep the lights on. Every building eats a little each day. Skip it and things break, and if you borrowed from the Hutts... they send friends.",
	"Want a world to like you? Talk to Minks on the planet panel. Liked worlds pay more. Hated ones hire droids. Ask me how I know. Don't ask me how I know.",
]
const ARC_TIPS := [
	"Rook. I know every man in here. Pick a trooper, you get his whole record.",
	"Every clone in here is one of your real figures. Add one in your tracker, export, hit Sync: they ship in through your Docks.",
	"Right-click anything you don't get. I'll explain it. Once.",
	"Sorted the way your tracker sorts them. Company, platoon, detachment. Change it there, sync, it changes here.",
	"Ground fights earn XP. Enough XP, promotion. Copy the list from Promotions into your tracker.",
	"Wounded go to an Infirmary, or a med bay on a ship. Slow. They come back. Most of them.",
	"Some don't come back. They're at the bottom of the list. Fallen. Don't scroll past them too fast.",
]

var mode := "troops"          # "troops" (Armoury, Rook) or "ships" (Hangar, Hunker)
var _speaker := "arc"
var _tip := {"pilot": 0, "arc": 0}
var _title: Label
var _tabs := {}
var _scroll: ScrollContainer
var _panel: TrooperPanel
var _heads := {}             # model look -> SubViewport (one 3D headshot per model)
var _talk_btn: Button
var _heads_root: Node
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
	bg.color = Color(0, 0, 0, 1)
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
	_title = UITheme.label("ARMOURY", 34, UITheme.ORANGE)
	_title.custom_minimum_size.x = 190
	head.add_child(_title)
	for k in [["troops", "Troopers", "Your clones, with Lt. Rook."], ["ships", "Ships", "Your ships, with Sgt Hunker."], ["classes", "Classes", "Every class and its perk tree."], ["memorial", "Memorial", "The clones who didn't come back."]]:
		var tb := UITheme.button(k[1], func(): open(k[0]))
		tb.flat = true
		tb.set_meta("help", k[2])
		head.add_child(tb)
		_tabs[k[0]] = tb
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
	vpc.set_meta("help", "Your guide in here. Hover him for his name, click to talk.")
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
	# A fixed size (Casper, v0.21): a long line used to grow the box and
	# squash the 3D view above it, so Rook seemed to jump.
	box.custom_minimum_size.y = 236
	left.add_child(box)
	var bcol := VBoxContainer.new()
	bcol.add_theme_constant_override("separation", 6)
	box.add_child(bcol)
	_who = UITheme.label("", 17, UITheme.ORANGE)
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
	_talk_btn = UITheme.button("Talk", func(): talk_requested.emit("hunker" if mode == "ships" else "rook"))
	_talk_btn.set_meta("help", "A proper conversation: his story, and whatever you want to ask.")
	brow.add_child(_talk_btn)

	# ---- right: the roster, by company / platoon / detachment
	_scroll = ScrollContainer.new()
	_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	body.add_child(_scroll)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 8)
	_scroll.add_child(_list)

	root.add_child(UITheme.label("CLICK A CARD FOR DETAILS   ·   RIGHT-CLICK ANYTHING: HELP   ·   ESC  BACK", 13, UITheme.MUTED))
	# One clone's panel, sliding in over the roster.
	_panel = TrooperPanel.new()
	_panel.visible = false
	add_child(_panel)
	_panel.closed.connect(func():
		say("Next.", "arc")
		_rebuild())   # his card picks up any bodygroup change
	# The 3D headshots render off-screen, once per model.
	_heads_root = Node.new()
	add_child(_heads_root)
	Game.changed.connect(func():
		if visible and not _panel.visible:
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
	# Casper (round 18): no set, just black with LED strips behind the guide.
	for k in 6:
		var x: float = [-1.9, -1.25, -0.75, 0.75, 1.25, 1.9][k]
		var led := MeshInstance3D.new()
		var lm := BoxMesh.new()
		lm.size = Vector3(0.035, 2.6 if absf(x) > 1.0 else 1.9, 0.02)
		led.mesh = lm
		led.material_override = Models.glow(Color(0.3, 0.6, 1.0) if k % 3 != 1 else Color(1.0, 0.55, 0.15), 0.9)
		led.position = Vector3(x, 1.5, -1.6 - absf(x) * 0.2)
		_view.add_child(led)
	var sill := MeshInstance3D.new()
	var sm := BoxMesh.new()
	sm.size = Vector3(5.0, 0.025, 0.02)
	sill.mesh = sm
	sill.material_override = Models.glow(Color(0.3, 0.6, 1.0), 0.6)
	sill.position = Vector3(0, 0.35, -1.7)
	_view.add_child(sill)
	# One guide at a time: Rook in the Armoury, Hunker in the Hangar.
	# Casper's clips: Hunker bored/idle like in the hub, Rook on the idle clip
	# (v0.36: no code poses in the Armoury).
	_pilot = TrooperRig.create(1.8, Color.WHITE, Cast.look_of("hunker"), false)
	_pilot.stage("hunker")
	_pilot.rotation_degrees.y = 8
	_view.add_child(_pilot)
	_arc = TrooperRig.create(1.8, Color.WHITE, Cast.look_of("rook"), false)
	_arc.stage("rook")
	_arc.rotation_degrees.y = -8
	_view.add_child(_arc)
	var cam := Camera3D.new()
	cam.fov = 40
	_view.add_child(cam)
	cam.look_at_from_position(Vector3(0, 1.6, 1.3), Vector3(0, 1.48, 0), Vector3.UP)   # head and chest (Casper, round 18)


func open(which := "") -> void:
	if which != "":
		mode = which
	show()
	move_to_front()
	_panel.visible = false
	_units = {}
	if Game.tracker_path != "":
		var r := ArmyImport.load_troopers(Game.tracker_path)
		if r.ok:
			_units = r.units
	var ships := mode == "ships"
	_title.text = "HANGAR" if ships else ("MEMORIAL" if mode == "memorial" else ("CLASSES" if mode == "classes" else "ARMOURY"))
	for k in _tabs:
		var on: bool = k == mode
		UITheme.tab_style(_tabs[k], on)
	_pilot.visible = ships
	_arc.visible = not ships
	_talk_btn.text = "Talk to Hunker" if ships else "Talk to Rook"
	_rebuild()
	_set_speaker("pilot" if ships else "arc")


## Straight to one clone's record (from the war room's bunk room).
func open_trooper(uid: int) -> void:
	open("troops")
	await get_tree().process_frame
	for e in _troopers():
		if int(e.t.get("uid", -1)) == uid:
			_selected = e.t
			_panel.show_trooper(e, _scroll.get_global_rect())
			say(_about(e), "arc")
			return


func close() -> void:
	hide()
	_panel.visible = false


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel"):
		if _panel.visible:
			_panel.close()
		else:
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

## The guide on duty says something in the dialogue box.
func say(text: String, who := "") -> void:
	if who == "":
		who = "pilot" if mode == "ships" else "arc"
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
	var who := "hunker" if mode == "ships" else "rook"
	if event is InputEventMouseMotion:
		_stage_tag.show_for(who, Game.has_new_talk(who))
		_stage_tag.reset_size()
		_stage_tag.position = Vector2(_view.size.x * 0.5 - _stage_tag.size.x * 0.5, 14)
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
	if mode == "ships":
		_rebuild_ships()
		return
	if mode == "memorial":
		_rebuild_memorial()
		return
	if mode == "classes":
		_rebuild_classes()
		return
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
			"A company from your tracker. Everything under it is sorted the same way as on the website." if co != "Not in your tracker" else "Clones the tracker doesn't list (story characters or recruits). Grouped by ship and squad.",
			_regiment_button("_untracked" if co == "Not in your tracker" else String(co))))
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
	# The fallen: they stay on the list, at the bottom.
	if not Game.fallen.is_empty():
		_list.add_child(_header("FALLEN", "%d" % Game.fallen.size(), 0, "Clones killed in action. Their records stay here."))
		var flow := HFlowContainer.new()
		flow.add_theme_constant_override("h_separation", 10)
		flow.add_theme_constant_override("v_separation", 10)
		for t in Game.fallen:
			flow.add_child(_card({"t": t, "squad": "", "army": {}}))
		_list.add_child(flow)


## Classes (Casper, round 15): what each class does, its perk tree, and
## the clones in it. Five classes have trees so far; the rest come later.
var _cls_pick := "infantry"

func _rebuild_classes() -> void:
	_count.text = "%d classes" % Classes.ORDER.size()
	var chips := HFlowContainer.new()
	chips.add_theme_constant_override("h_separation", 8)
	chips.add_theme_constant_override("v_separation", 8)
	_list.add_child(chips)
	for id in Classes.ORDER:
		var ci := Classes.info(id)
		var has_tree := Classes.is_ready(id)
		var b := UITheme.button(String(ci.name) + ("" if has_tree else "  ·  soon"), func():
			_cls_pick = id
			say(_class_line(id), "arc")
			_rebuild())
		b.custom_minimum_size = Vector2(0, 40)
		if id == _cls_pick:
			b.add_theme_stylebox_override("normal", UITheme.hot_box(Color(UITheme.ORANGE, 0.12), 8))
			b.add_theme_color_override("font_color", UITheme.ORANGE)
		elif not has_tree:
			b.add_theme_color_override("font_color", UITheme.MUTED)
		b.set_meta("help", String(ci.about) + ("" if has_tree else "\nPerk tree coming in a later update."))
		chips.add_child(b)
	var ci := Classes.info(_cls_pick)
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", UITheme.frame(Color(0.015, 0.035, 0.07, 0.95), Color(ci.col), 16))
	_list.add_child(card)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	card.add_child(col)
	var nm := UITheme.label(String(ci.name).to_upper(), 30, Color(ci.col))
	nm.add_theme_font_override("font", UITheme.kfont())
	col.add_child(nm)
	col.add_child(UITheme.label(String(ci.about), 15, UITheme.TEXT, true))
	if Classes.is_ready(_cls_pick):
		col.add_child(UITheme.label("ONE PERK PER RANK: LANCE CORPORAL ▸ CORPORAL ▸ SERGEANT. UNLOCK THEM IN ORDER FROM A CLONE'S PANEL.", 12, UITheme.MUTED, true))
	col.add_child(PerkTree.make(_cls_pick, {}, true))
	# Who's in it.
	var mine := _troopers().filter(func(e): return Classes.of(e.t) == _cls_pick)
	_list.add_child(_header("YOUR %s" % String(ci.name).to_upper(), "%d" % mine.size(), 0,
		"Clones in this class. A gold PERK tag means he has a perk to unlock."))
	if mine.is_empty():
		_list.add_child(UITheme.label("None yet. Give clones this role in your tracker%s." % (", or pick it in a clone's panel" if Classes.is_ready(_cls_pick) else ""), 14, UITheme.MUTED, true))
		return
	var flow := HFlowContainer.new()
	flow.add_theme_constant_override("h_separation", 10)
	flow.add_theme_constant_override("v_separation", 10)
	for e in mine:
		flow.add_child(_card(e))
	_list.add_child(flow)


func _class_line(id: String) -> String:
	if not Classes.is_ready(id):
		return "%s. No perk tree for them yet, sir. It's on the list." % Classes.info(id).name
	var p: Array = Classes.info(id).perks
	return "%s. Their tree: [b]%s[/b], then [b]%s[/b], then [b]%s[/b]. One per rank, earned in the field." % [Classes.info(id).name, p[0].name, p[1].name, p[2].name]


## The Memorial (Casper): every clone killed in action, newest first.
func _rebuild_memorial() -> void:
	_count.text = "%d fallen" % Game.fallen.size()
	if Game.fallen.is_empty():
		_list.add_child(UITheme.label("Nobody on the wall yet. Keep it that way, sir.", 15, UITheme.MUTED))
		return
	_list.add_child(UITheme.label("THEY DIDN'T COME BACK. REMEMBER THEM.", 15, UITheme.ACCENT))
	for t in Game.fallen:
		var e := {"t": t, "squad": "", "army": {}}
		var b := Button.new()
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(0, 84)
		b.add_theme_stylebox_override("normal", UITheme.box(Color(0.16, 0.03, 0.04, 0.85), Color(UITheme.ACCENT, 0.8), 4, 8))
		b.add_theme_stylebox_override("hover", UITheme.box(Color(0.24, 0.05, 0.06, 0.95), UITheme.ACCENT, 4, 8))
		b.set_meta("help", "Click for his full service record.")
		b.pressed.connect(func():
			_panel.show_trooper(e, _scroll.get_global_rect())
			say(_about(e), "arc"))
		var row := HBoxContainer.new()
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_theme_constant_override("separation", 14)
		UITheme.fill(row)
		row.offset_left = 8
		row.offset_top = 6
		row.offset_bottom = -6
		b.add_child(row)
		var pic := TextureRect.new()
		pic.texture = _head_tex(TrooperRig.look_for(t))
		pic.custom_minimum_size = Vector2(72, 72)
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		pic.modulate = Color(0.55, 0.5, 0.5)
		pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(pic)
		var col := VBoxContainer.new()
		col.mouse_filter = Control.MOUSE_FILTER_IGNORE
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(col)
		var nm := UITheme.label("%s  %s" % [String(Ranks.info(t.rank).short), String(t.name).to_upper()], 20, UITheme.TEXT)
		nm.mouse_filter = Control.MOUSE_FILTER_IGNORE
		col.add_child(nm)
		var fell: Dictionary = t.get("fell", {})
		var hist: Array = t.get("battles", [])
		var kills := 0
		for h in hist:
			kills += int(h.get("kills", 0))
		var sub := UITheme.label("KIA at %s  ·  %s  ·  %d battle%s, %d droid%s down" % [fell.get("p", "?"),
			Time.get_date_string_from_unix_time(int(fell.get("at", 0))), hist.size(), "" if hist.size() == 1 else "s", kills, "" if kills == 1 else "s"], 13, Color("ff8a8a"))
		sub.mouse_filter = Control.MOUSE_FILTER_IGNORE
		col.add_child(sub)
		if String(t.get("num", "")) != "":
			var num := UITheme.label(String(t.num), 12, UITheme.MUTED)
			num.mouse_filter = Control.MOUSE_FILTER_IGNORE
			col.add_child(num)
		_list.add_child(b)


func _rebuild_ships() -> void:
	var grid := HFlowContainer.new()
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 14)
	var n := 0
	for a in Game.armies:
		if a.faction == Game.REPUBLIC and a.get("ship", "") != "":
			grid.add_child(ShipCard.make(a, func():
				say(_ship_line(a), "pilot")
				ship_requested.emit(a.id)))
			n += 1
	_count.text = "%d ships" % n
	if n == 0:
		_list.add_child(UITheme.label("No ships yet. Build a Shipyard and I'll have something to fly.", 15, UITheme.MUTED))
	_list.add_child(grid)


func _ship_line(a: Dictionary) -> String:
	var hf: float = float(a.get("hull", SpaceStats.max_hull(a))) / SpaceStats.max_hull(a)
	if hf < 0.4:
		return "%s's in a bad way, sir. Get her over a friendly world and the yard crews will patch her." % a.name
	return "%s. Lovely ship. Let's have a look under the hood." % a.name


## Which regiment's armour a company wears (Casper, v0.27; the 212th in v0.35,
## the 5th Fleet in v0.37): Auto (a "327", "212" or "5th Fleet" in the unit
## names), Unassigned, the 327th, the 212th or the 5th Fleet. Clones whose
## armour you picked by hand keep it; the story cast is always the 5th Fleet.
func _regiment_button(key: String) -> Button:
	var cur := String(Game.regiments.get(key, ""))
	var label := ""
	for r in Bodygroups.REGIMENTS:
		if r[0] == cur:
			label = String(r[1])
	var b := UITheme.button("REGIMENT: " + label.to_upper(), func():
		var ids := Bodygroups.REGIMENTS.map(func(r): return r[0])
		var next: String = ids[(ids.find(cur) + 1) % ids.size()]
		if next == "":
			Game.regiments.erase(key)
		else:
			Game.regiments[key] = next
		Game.queue_save()
		Sfx.play("text_blip")
		_rebuild())
	b.add_theme_font_size_override("font_size", 13)
	b.set_meta("help", "Which regiment's armour this company wears. Auto: the 327th, the 212th or the 5th Fleet if a unit above them has \"327\", \"212\" or \"5th Fleet\" in its name, else the unassigned regiment (Kamino's clones come in 5th Fleet blue). Clones you gave other armour by hand keep it. The story cast always wears the 5th Fleet.")
	return b


func _header(title: String, right: String, depth: int, help: String, extra: Control = null) -> Control:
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
	if extra:
		row.add_theme_constant_override("separation", 12)
		row.add_child(extra)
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
		_panel.show_trooper(e, _scroll.get_global_rect())
		say(_about(e), "arc"))
	var col := VBoxContainer.new()
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_theme_constant_override("separation", 2)
	UITheme.fill(col)
	col.offset_left = 6
	col.offset_top = 6
	col.offset_right = -6
	b.add_child(col)
	# A 3D headshot of the model he wears (Casper: no photos on the cards).
	var frame := PanelContainer.new()
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var fb := UITheme.box(Color(0.05, 0.1, 0.18).lerp(Color(r.c), 0.12), Color(Color(r.c) if t.rank != "private" else UITheme.LINE, 0.6), 3, 0)
	if t.has("fell"):
		# Killed in action: red highlight (Casper).
		fb = UITheme.box(Color(0.25, 0.03, 0.04, 0.9), UITheme.ACCENT, 3, 0)
		fb.set_border_width_all(2)
		b.add_theme_stylebox_override("normal", UITheme.box(Color(0.14, 0.02, 0.03, 0.9), UITheme.ACCENT, 4, 6))
	frame.add_theme_stylebox_override("panel", fb)
	col.add_child(frame)
	var pic := TextureRect.new()
	pic.texture = _head_tex(TrooperRig.look_for(t))
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pic.custom_minimum_size = Vector2(CARD.x - 12, CARD.x - 12)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	if t.has("fell"):
		pic.modulate = Color(0.45, 0.45, 0.5)
	elif t.get("wounded", false):
		pic.modulate = Color(1, 0.72, 0.72)
	frame.add_child(pic)
	if String(t.get("cast", "")) != "" or t.has("fell"):
		var tag := UITheme.label("KIA" if t.has("fell") else "STORY", 11, UITheme.ACCENT if t.has("fell") else UITheme.ORANGE)
		tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tag.position = Vector2(6, 4)
		pic.add_child(tag)
	# The tracker's rank insignia on the picture's corner, like the tracker.
	if Ranks.icon(String(t.rank)) != null:
		var ins := Ranks.badge(String(t.rank), 24)
		ins.position = Vector2(CARD.x - 12 - 28, CARD.x - 12 - 28)
		ins.size = Vector2(24, 24)
		pic.add_child(ins)
	if Classes.unspent(t) > 0:
		var perk := UITheme.label("★ PERK", 11, UITheme.GOLD)
		perk.mouse_filter = Control.MOUSE_FILTER_IGNORE
		perk.position = Vector2(CARD.x - 12 - 56, 4)
		pic.add_child(perk)
	var nm_lbl := UITheme.label(String(t.name), 14, UITheme.TEXT)
	nm_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	nm_lbl.custom_minimum_size.x = CARD.x - 12
	nm_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(nm_lbl)
	var sub := UITheme.label(r.n if String(t.get("role", "")) == "" else (String(t.role) if String(r.short) == "" else "%s · %s" % [r.short, t.role]), 11, Color(r.c) if t.rank != "private" else UITheme.MUTED)
	sub.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	sub.custom_minimum_size.x = CARD.x - 12
	sub.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(sub)
	return b


## A 3D headshot for a model, rendered once off-screen and shared by every
## card that uses that model.
func _head_tex(look: String) -> Texture2D:
	if not _heads.has(look):
		var vp := SubViewport.new()
		vp.size = Vector2i(200, 200)
		_heads_root.add_child(vp)
		CastPortrait.stage(vp, look, "head")
		_heads[look] = vp
		get_tree().create_timer(0.6).timeout.connect(func():
			if is_instance_valid(vp):
				vp.render_target_update_mode = SubViewport.UPDATE_DISABLED)
	return (_heads[look] as SubViewport).get_texture()


## What Rook says about a trooper.
func _about(e: Dictionary) -> String:
	var t: Dictionary = e.t
	var r := Ranks.info(t.rank)
	if t.has("fell"):
		return "[b]%s[/b]. %s. Fell at %s. ...Good soldier." % [t.name, r.n, t.fell.p]
	if String(t.get("cast", "")) != "":
		return "[b]%s[/b]. One of ours from Mixoo-1. Want his story, talk to him in the command room." % t.name
	var bits := ["[b]%s[/b], %s." % [t.name, r.n]]
	if String(t.get("role", "")) != "":
		bits.append("%s." % t.role)
	var where := String(e.army.get("name", ""))
	if Game.planets.has(e.army.get("planet", "")):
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
