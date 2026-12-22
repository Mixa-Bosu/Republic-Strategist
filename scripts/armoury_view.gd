extends Control
## The Armoury, opened from the lockers, and the ships' page, opened from the
## hangar and the reactor desk. One screen over the room you stand in:
##  TROOPERS: the lockers. Your clones on a pane on the left, sorted like the
##            tracker (Company > Platoon > Detachment); the one you pick
##            stands in the middle with his kit, perks and record round him
##            (TrooperPanel).
##  CLASSES and MEMORIAL: every perk tree, and the wall.
##  SHIPS:    your ships.
## Lt. Rook (Sgt Hunker for the ships) talks you through it from the strip
## along the bottom: click him to talk. Right-click anything and he explains.

signal talk_requested(id: String)
signal ship_requested(id: int)

const GS := preload("res://scripts/game_state.gd")   # for its static helpers

const CARD := Vector2(128, 188)
const PILOT_NAME := "Sgt Hunker"
const ARC_NAME := "Lt. Rook"
const ROSTER_W := 286.0

const PILOT_TIPS := [
	"Commander! Welcome to my hangar. Hunker, best pilot in the sector. Right-click anything you're unsure about and I'll tell you what it does. Mostly ships.",
	"Click a ship for its full sheet: paint, crew, hardpoints, med bay. Hover the little icons for what's bolted on.",
	"Pulling a ship out of a siege? She needs about fifteen minutes to regroup before she jumps. She keeps shooting till then.",
	"Ships level up by winning fights, and every level unlocks an ability. The clankers' crews level up too. Don't let their veterans get away, sir.",
	"Space battle tip: click a ship and her orders pop up under the fleet list. Hold the mouse over one and it tells you what it does. Saves so much shouting.",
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

var mode := "troops"          # "troops", "classes", "memorial" or "ships"
var _speaker := "arc"
var _tip := {"pilot": 0, "arc": 0}
var _bg: ColorRect
var _title: Label
var _tabs := {}
var _roster: GlassPane         # the lockers' clones
var _names: ScrollContainer
var _name_list: VBoxContainer
var _rows := {}                # trooper uid -> his button in the roster
var _scroll: ScrollContainer   # the other pages
var _list: VBoxContainer
var _panel: TrooperPanel
var _heads := {}               # model look -> SubViewport (one 3D headshot per model)
var _heads_root: Node
var _count: Label
var _units := {}               # tracker unit id -> {name, level, parent}
var _selected := {}            # the trooper in the middle
var _guide: Button             # Rook's or Hunker's face: click to talk
var _guide_face: Control
var _who: Label
var _line: RichTextLabel
var _talk_btn: Button
var _esc: Label


func _ready() -> void:
	UITheme.fill(self)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_bg = ColorRect.new()
	_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UITheme.fill(_bg)
	add_child(_bg)

	# ---- the clones, in the lockers
	_panel = TrooperPanel.new()
	UITheme.fill(_panel)
	_panel.offset_left = 34 + ROSTER_W + 24
	_panel.offset_right = -34
	_panel.offset_top = 78
	_panel.offset_bottom = -92
	add_child(_panel)
	_panel.changed.connect(_rebuild_roster)
	_roster = GlassPane.new(0.05, true, 12)
	_roster.anchor_bottom = 1.0
	_roster.offset_left = 34
	_roster.offset_right = 34 + ROSTER_W
	_roster.offset_top = 78
	_roster.offset_bottom = -126
	add_child(_roster)
	_names = ScrollContainer.new()
	_names.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_roster.add_child(_names)
	_name_list = VBoxContainer.new()
	_name_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_name_list.add_theme_constant_override("separation", 4)
	_names.add_child(_name_list)

	# ---- every other page
	_scroll = ScrollContainer.new()
	UITheme.fill(_scroll)
	_scroll.offset_left = 34
	_scroll.offset_right = -34
	_scroll.offset_top = 78
	_scroll.offset_bottom = -92
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(_scroll)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 8)
	_scroll.add_child(_list)

	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 10)
	head.anchor_right = 1.0
	head.offset_left = 34
	head.offset_right = -34
	head.offset_top = 20
	add_child(head)
	_title = UITheme.title("Armoury", 32)
	_title.custom_minimum_size.x = 150
	head.add_child(_title)
	for k in [["troops", "Troopers", "Your clones and their kit, with Lt. Rook."], ["classes", "Classes", "Every class and its perk tree."], ["memorial", "Memorial", "The clones who didn't come back."]]:
		var tb := UITheme.button(k[1], func(): open(k[0]))
		tb.set_meta("help", k[2])
		tb.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		head.add_child(tb)
		_tabs[k[0]] = tb
	_count = UITheme.label("", 15, UITheme.MUTED)
	head.add_child(_count)

	_build_strip()
	# The 3D headshots render off-screen, once per model.
	_heads_root = Node.new()
	add_child(_heads_root)
	Game.changed.connect(func():
		if visible:
			_rebuild())


## Along the bottom: whoever is on duty, what he says, and the way out.
func _build_strip() -> void:
	var foot := HBoxContainer.new()
	foot.anchor_top = 1.0
	foot.anchor_right = 1.0
	foot.anchor_bottom = 1.0
	foot.grow_vertical = Control.GROW_DIRECTION_BEGIN
	foot.offset_left = 34
	foot.offset_right = -34
	foot.offset_bottom = -16
	foot.add_theme_constant_override("separation", 14)
	add_child(foot)
	var box := PanelContainer.new()
	box.add_theme_stylebox_override("panel", UITheme.speech_box(8))
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	foot.add_child(box)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	box.add_child(row)
	_guide = Button.new()
	_guide.flat = true
	_guide.focus_mode = Control.FOCUS_NONE
	_guide.custom_minimum_size = Vector2(48, 48)
	_guide.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_guide.pressed.connect(_talk)
	row.add_child(_guide)
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 0)
	row.add_child(col)
	_who = UITheme.label("", 14, UITheme.MUTED)
	col.add_child(_who)
	_line = RichTextLabel.new()
	_line.bbcode_enabled = true
	_line.fit_content = true
	_line.scroll_active = false
	_line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_line.add_theme_font_size_override("normal_font_size", 16)
	_line.add_theme_font_size_override("bold_font_size", 16)
	col.add_child(_line)
	var nb := UITheme.icon_button("right", "", _next_tip, 18)
	nb.set_meta("help", "Hear the next tip.")
	nb.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(nb)
	_talk_btn = UITheme.button("Talk", _talk)
	_talk_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_talk_btn.set_meta("help", "A proper conversation: his story, and whatever you want to ask.")
	row.add_child(_talk_btn)
	var out := Button.new()
	out.focus_mode = Control.FOCUS_NONE
	out.pressed.connect(close)
	out.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	out.set_meta("help", "Back to the room. Esc does the same.")
	foot.add_child(out)
	var orow := HBoxContainer.new()
	orow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	orow.add_theme_constant_override("separation", 8)
	out.add_child(orow)
	orow.position = Vector2(10, 8)
	orow.add_child(UITheme.key_cap("Esc"))
	_esc = UITheme.label("Close the lockers", 16)
	orow.add_child(_esc)
	orow.resized.connect(func(): out.custom_minimum_size = orow.size + Vector2(22, 16))


func open(which := "") -> void:
	if which != "":
		mode = which
	show()
	move_to_front()
	_units = {}
	if mode != "ships" and Training.any_open():
		Game.kamino.erase("fresh")   # (you've seen the new men: HubAlerts)
	if Game.tracker_path != "":
		var r := ArmyImport.load_troopers(Game.tracker_path)
		if r.ok:
			_units = r.units
	var ships := mode == "ships"
	var lockers := mode == "troops"
	# The lockers stay in sight behind the clones; the lists need it darker.
	_bg.color = Color(UITheme.BG, 0.45 if lockers else 0.86)
	_title.text = "Your ships" if ships else "Armoury"
	_esc.text = "Back" if ships else "Close the lockers"
	for k in _tabs:
		(_tabs[k] as Button).visible = not ships
		UITheme.tab_style(_tabs[k], k == mode)
	_roster.visible = lockers
	_scroll.visible = not lockers
	if not lockers:
		_panel.clear()
	_set_guide("pilot" if ships else "arc")
	_rebuild()
	_set_speaker("pilot" if ships else "arc")


## Straight to one clone's record (from his bunk).
func open_trooper(uid: int) -> void:
	for e in _troopers():
		if int(e.t.get("uid", -1)) == uid:
			_selected = e.t
	open("troops")
	say(_about(_entry(_selected)), "arc")


func close() -> void:
	hide()
	_panel.clear()


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel"):
		close()
		get_viewport().set_input_as_handled()


# ================================================================ talking

## The guide on duty says something in the dialogue box.
func say(text: String, who := "") -> void:
	if who == "":
		who = "pilot" if mode == "ships" else "arc"
	_speaker = who
	_who.text = PILOT_NAME if who == "pilot" else ARC_NAME
	_line.text = text
	Sfx.play("text_blip")


func _set_speaker(who: String) -> void:
	var tips: Array = PILOT_TIPS if who == "pilot" else ARC_TIPS
	say(tips[int(_tip[who]) % tips.size()], who)


func _next_tip() -> void:
	_tip[_speaker] = int(_tip[_speaker]) + 1
	_set_speaker(_speaker)


func _talk() -> void:
	talk_requested.emit("hunker" if mode == "ships" else "rook")


## Whose face is on the strip.
func _set_guide(who: String) -> void:
	if _guide_face:
		_guide_face.queue_free()
	_guide_face = HoloHeads.bust({"cast": "hunker" if who == "pilot" else "rook"}, 48)
	_guide.add_child(_guide_face)
	_guide.set_meta("help", "%s is on duty here. Click to talk to him." % (PILOT_NAME if who == "pilot" else ARC_NAME))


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
		return [UNLISTED, String(e.army.name), String(e.squad)]
	return [company if company != "" else "No company", platoon if platoon != "" else "No platoon", det if det != "" else String(e.squad)]


func _rebuild() -> void:
	if mode == "troops":
		_rebuild_roster()
		return
	for c in _list.get_children():
		c.queue_free()
	match mode:
		"ships":
			_rebuild_ships()
		"memorial":
			_rebuild_memorial()
		"classes":
			_rebuild_classes()


## The roster's entry for a trooper: {t, squad, army}.
func _entry(t: Dictionary) -> Dictionary:
	for e in _troopers():
		if is_same(e.t, t):
			return e
	return {"t": t, "squad": "", "army": {}}


## The lockers' pane: every clone by company, platoon and detachment, the
## fallen at the bottom, and the one you picked in the middle of the screen.
func _rebuild_roster() -> void:
	var keep := _names.scroll_vertical
	for c in _name_list.get_children():
		_name_list.remove_child(c)
		c.queue_free()
	_rows.clear()
	var all := _troopers()
	_count.text = "%d clone%s" % [all.size(), "" if all.size() == 1 else "s"]
	var tree := {}
	for e in all:
		var p := _place(e)
		if not tree.has(p[0]):
			tree[p[0]] = {}
		var under := "%s  ·  %s" % [p[2], p[1]] if p[1] != "No platoon" else String(p[2])
		if not tree[p[0]].has(under):
			tree[p[0]][under] = []
		tree[p[0]][under].append(e)
	var companies := tree.keys()
	companies.sort_custom(func(x, y): return x != UNLISTED and (y == UNLISTED or String(x) < String(y)))
	var first := {}
	for co in companies:
		var listed: bool = co != UNLISTED
		# A campaign without a tracker has no companies: the squads will do.
		if listed or companies.size() > 1 or Game.json_led:
			_name_list.add_child(UITheme.title(String(co), 19))
		_name_list.add_child(_regiment_button(String(co) if listed else "_untracked"))
		var squads: Array = tree[co].keys()
		squads.sort()
		for sq in squads:
			var l := UITheme.label(String(sq), 14, UITheme.MUTED)
			l.clip_text = true
			l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			_name_list.add_child(l)
			var men: Array = tree[co][sq]
			men.sort_custom(func(x, y):
				var rx := Game.rank_order(x.t.rank)
				var ry := Game.rank_order(y.t.rank)
				return rx < ry if rx != ry else String(x.t.name) < String(y.t.name))
			for e in men:
				if first.is_empty():
					first = e
				_name_list.add_child(_name_row(e))
	# The fallen: they stay on the list, at the bottom.
	if not Game.fallen.is_empty():
		_name_list.add_child(UITheme.label("Fallen", 14, UITheme.ACCENT))
		for t in Game.fallen:
			_name_list.add_child(_name_row({"t": t, "squad": "", "army": {}}))
	var now := _entry(_selected) if not _selected.is_empty() else {}
	if now.is_empty() or (now.army.is_empty() and not now.t.has("fell")):
		now = first
	if now.is_empty():
		_name_list.add_child(UITheme.label("No clones aboard yet.", 16, UITheme.MUTED, true))
		_panel.clear()
		return
	_pick(now, false)
	(func(): _names.scroll_vertical = keep).call_deferred()


const UNLISTED := "Not in your tracker"


## Put a clone in the middle.
func _pick(e: Dictionary, speak := true) -> void:
	_selected = e.t
	for uid in _rows:
		_light(_rows[uid], uid == int(e.t.get("uid", -1)))
	_panel.show_trooper(e)
	if speak:
		say(_about(e), "arc")


## The picked row is amber; the rest are bare glass.
func _light(b: Button, on: bool) -> void:
	for st in ["normal", "hover", "pressed"]:
		var sb: StyleBoxFlat = UITheme.hot_box(UITheme.AMBER_DEEP, 6) if on else UITheme.btn_box(6)
		if not on:
			sb.bg_color = Color(UITheme.BLUE, 0.0 if st == "normal" else 0.16)
			sb.set_border_width_all(0)
		b.add_theme_stylebox_override(st, sb)


func _name_row(e: Dictionary) -> Button:
	var t: Dictionary = e.t
	var r := Ranks.info(t.rank)
	var dead: bool = t.has("fell")
	var hurt: bool = t.get("wounded", false)
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(0, 54)
	b.set_meta("help", _about(e))
	b.pressed.connect(func():
		Sfx.play("ui_click", -8.0)
		_pick(e))
	_rows[int(t.get("uid", -1))] = b
	_light(b, false)
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 10)
	UITheme.fill(row)
	row.offset_left = 6
	row.offset_right = -8
	b.add_child(row)
	var face := HoloHeads.bust(t, 48, HoloHeads.DOWN if dead else (HoloHeads.HURT if hurt else HoloHeads.BLUE))
	face.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(face)
	var col := VBoxContainer.new()
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", -3)
	row.add_child(col)
	var nm := UITheme.title(String(t.name) if t.rank == "private" else "%s %s" % [r.short, t.name], 17)
	nm.clip_text = true
	nm.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	col.add_child(nm)
	var sub := String(t.get("role", "")) if String(t.get("role", "")) != "" else String(Classes.info(Classes.of(t)).name)
	var tone := UITheme.MUTED
	if dead:
		sub = "Fell at %s" % t.fell.p
		tone = UITheme.ACCENT
	elif hurt:
		sub = "Wounded"
		tone = UITheme.ACCENT
	elif Classes.unspent(t) > 0:
		sub = "Ready for a perk"
		tone = UITheme.GOLD
	elif Training.learning(t) != "":
		sub = "Training as %s" % TrooperPanel._plain(Training.learning(t))
	var sl := UITheme.label(sub, 14, tone)
	sl.clip_text = true
	sl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	col.add_child(sl)
	if Ranks.icon(String(t.rank)) != null:
		row.add_child(Ranks.badge(String(t.rank), 22))
	return b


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
		var open := Handbooks.known(id)
		var b := UITheme.button(String(ci.name) + ("" if has_tree or not open else "  ·  soon"), func():
			_cls_pick = id
			say(_class_line(id), "arc")
			_rebuild())
		b.custom_minimum_size = Vector2(0, 40)
		if id == _cls_pick:
			b.add_theme_stylebox_override("normal", UITheme.hot_box(UITheme.AMBER_DEEP, 8))
			b.add_theme_color_override("font_color", UITheme.GOLD)
		elif not has_tree or not open:
			b.add_theme_color_override("font_color", UITheme.MUTED)
		if not open:
			b.icon = UITheme.line_tex("lock")   # (no handbook yet: Handbooks)
			b.expand_icon = false
			b.add_theme_constant_override("icon_max_width", 13)
			b.add_theme_constant_override("h_separation", 6)
		b.set_meta("help", String(ci.about) + ("" if has_tree else "\nPerk tree coming in a later update."))
		chips.add_child(b)
	var ci := Classes.info(_cls_pick)
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", UITheme.frame(Color(UITheme.PANEL, 0.9), Color(ci.col), 16))
	_list.add_child(card)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	card.add_child(col)
	var nm := UITheme.label(String(ci.name), 30, Color(ci.col))
	nm.add_theme_font_override("font", UITheme.kfont())
	col.add_child(nm)
	col.add_child(UITheme.label(String(ci.about), 15, UITheme.TEXT, true))
	if not Handbooks.known(_cls_pick):
		var lock := HBoxContainer.new()
		lock.add_theme_constant_override("separation", 6)
		lock.add_child(UITheme.line_icon("lock", 15, UITheme.MUTED))
		var how := UITheme.label("Locked. " + Handbooks.hint(_cls_pick), 14, UITheme.MUTED, true)
		how.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lock.add_child(how)
		col.add_child(lock)
	if Classes.is_ready(_cls_pick):
		col.add_child(UITheme.label("One perk per rank: lance corporal ▸ corporal ▸ sergeant. Unlock them in order from a clone's panel.", 12, UITheme.MUTED, true))
	col.add_child(PerkTree.make(_cls_pick, {}, true))
	# Who's learning it.
	var pupils := _troopers().filter(func(e): return Training.learning(e.t) == _cls_pick)
	if not pupils.is_empty():
		col.add_child(UITheme.label("In training: %s." % ", ".join(pupils.map(func(e): return "%s (%s)" % [e.t.name, Training.left_words(e.t)])), 14, UITheme.TEXT, true))
	# Who's in it.
	var mine := _troopers().filter(func(e): return Classes.of(e.t) == _cls_pick)
	_list.add_child(_header("Your clones in this class", "%d" % mine.size(), 0,
		"Clones in this class. A star means he has a perk to pick."))
	if mine.is_empty():
		var how_to := "None yet."
		if Handbooks.known(_cls_pick):
			how_to += " Train one: pick a trooper and open his Perks tab."
		if Game.json_led:
			how_to += " Clones with this role in your tracker show up here too."
		_list.add_child(UITheme.label(how_to, 14, UITheme.MUTED, true))
		return
	var flow := HFlowContainer.new()
	flow.add_theme_constant_override("h_separation", 10)
	flow.add_theme_constant_override("v_separation", 10)
	for e in mine:
		flow.add_child(_card(e))
	_list.add_child(flow)


## From the wall or a class page to his locker.
func _show_clone(e: Dictionary) -> void:
	_selected = e.t
	open("troops")
	say(_about(e), "arc")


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
	_list.add_child(UITheme.label("They didn't come back. Remember them.", 15, UITheme.ACCENT))
	for t in Game.fallen:
		var e := {"t": t, "squad": "", "army": {}}
		var b := Button.new()
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(0, 84)
		b.add_theme_stylebox_override("normal", UITheme.box(Color(0.16, 0.03, 0.04, 0.85), Color(UITheme.ACCENT, 0.8), 4, 8))
		b.add_theme_stylebox_override("hover", UITheme.box(Color(0.24, 0.05, 0.06, 0.95), UITheme.ACCENT, 4, 8))
		b.set_meta("help", "Click for his full service record.")
		b.pressed.connect(func():
			_show_clone(e))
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
		var nm := UITheme.label("%s  %s" % [String(Ranks.info(t.rank).short), String(t.name)], 20, UITheme.TEXT)
		nm.mouse_filter = Control.MOUSE_FILTER_IGNORE
		col.add_child(nm)
		var fell: Dictionary = t.get("fell", {})
		var rec := Game.record_of(t)
		var sub := UITheme.label("Fell at %s, %s  ·  Battles %d  ·  Won %d  ·  Kills %d" % [fell.get("p", "?"),
			Time.get_date_string_from_unix_time(int(fell.get("at", 0))), int(rec.fought), int(rec.won), int(rec.kills)], 14, UITheme.ACCENT)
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


## Which regiment's armour a company wears (Casper, v0.27): Auto (a number
## like "77th" in the unit names), plain, the 77th, or any other regiment
## you've met (Casper, Dec 22; Regiments). Clones whose armour you picked by
## hand keep it; the story cast always wears the 77th's.
func _regiment_button(key: String) -> Button:
	var open := Bodygroups.REGIMENTS.filter(func(r): return Regiments.unlocked(String(r[0])))
	# A regiment set before the lock shows as what the company wears for now.
	var cur := Regiments.worn(String(Game.regiments.get(key, "")))
	var label := ""
	for r in open:
		if r[0] == cur:
			label = String(r[1])
	var b := UITheme.button("Regiment: " + label, func():
		var ids := open.map(func(r): return r[0])
		var next: String = ids[(ids.find(cur) + 1) % ids.size()]
		if next == "":
			Game.regiments.erase(key)
		else:
			Game.regiments[key] = next
		Game.queue_save()
		Sfx.play("text_blip")
		_rebuild())
	b.add_theme_font_size_override("font_size", 13)
	b.set_meta("help", "Which regiment's armour this company wears. Auto goes by the unit names in your tracker, else plain armour. You start with plain and the 77th's; meet another regiment and theirs is here too. Clones you gave other armour by hand keep it. The story cast always wears the 77th's.")
	return b


func _header(title: String, right: String, depth: int, help: String, extra: Control = null) -> Control:
	var p := PanelContainer.new()
	var col: Color = [UITheme.BLUE, Color(UITheme.BLUE, 0.6), Color(UITheme.LINE, 0.4)][depth]
	var sb := UITheme.box(Color(UITheme.PANEL, [0.9, 0.7, 0.4][depth]), col, 5, 8)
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
		_show_clone(e))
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
		var tag := UITheme.label("KIA" if t.has("fell") else "Story", 11, UITheme.ACCENT if t.has("fell") else UITheme.ORANGE)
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
		var perk := UITheme.label("★ Perk", 11, UITheme.GOLD)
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
