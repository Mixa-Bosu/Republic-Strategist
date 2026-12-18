class_name HelpLibrary
extends Control
## The ? help library (Casper, round 18): pick a topic on the left, read how
## it works on the right. Opened from the ? button at the top left.

const TOPICS := [
	["Getting around", "Moving the camera and your ships", [
		"[b]Camera[/b]: WASD or middle-drag to pan. Right-drag or Q/E to turn. Mouse wheel to zoom. Galaxy zooms out to everything, Focus brings you home.",
		"[b]Moving a ship[/b]: click your ship, then click any world to set a course. The ETA shows on the toast. Click empty space or right-click to let go.",
		"Ships fly in real time. Hostile space is slower, and a ship loaded with modules may get stopped and searched on the way.",
	]],
	["Reading the map", "Colours, rings and symbols", [
		"[color=#f08a24]Orange[/color] is your command, [color=#d64545]red[/color] the rest of the Republic, [color=#3d82dc]blue[/color] the Separatists, [color=#a36cd6]purple[/color] the Hutts. Grey worlds are unclaimed. Diamonds are space stations.",
		"[b]Rings[/b]: a big gold ring marks the world you clicked. A small, thin ring means you clicked one of your ships (or troops) there instead. A pulsing blue ring is where droids are massing, a red one is the world they're after.",
		"[b]Dashed lines[/b]: gold for your ships' routes, red for Separatist fleets. Brighter lanes are the big hyperspace routes, which are faster.",
		"[b]A ship flashing gold and blue[/b] is waiting for your orders at the edge of a hostile system: click it and choose pass through, scout or siege.",
	]],
	["Core worlds", "What wins the war", [
		"Every side has worlds its war depends on. For the Republic that's [b]Kamino[/b] (clone production) and [b]Coruscant[/b] (the Senate).",
		"The Separatists have three: [b]Geonosis[/b] (droid foundries), [b]Raxus[/b] (their Parliament) and [b]Muunilinst[/b] (the Banking Clan's vaults). Take all three to win the war.",
		"Each one you take hurts them: without Geonosis droid squads cost them half as much again, without Raxus their offensives come a third less often, and without Muunilinst their income drops by a quarter.",
		"The hexagon and number in the war strip is how many they still hold. Hover it for the list, and click a world there to find it on the map.",
	]],
	["Transmissions and intel", "Your team on the radio", [
		"While you're zoomed in on the holotable, your team radios in at the top of the screen: Commander Minks when a ship arrives, Lt. Rook when droids move, Sgt Hunker when there's a space battle, Cpl Tessek when scouting.",
		"Zoomed out (or in another screen), the messages wait a little and play when you zoom back in. You still get a short note at the bottom of the screen.",
		"Everything also lands in the [b]intel console[/b] at the bottom of the side panel, with the time it happened.",
	]],
	["Help everywhere", "Right-click anything", [
		"Right-click any button, label or picture and it tells you what it does. Most panels also explain themselves when you hover them.",
	]],
	["Time and resources", "Resources, the clock and pausing", [
		"The war runs in real time, even while the game is closed. Your worlds pay credits and supplies every 30 minutes: that's the [b]Resources in mm:ss[/b] timer.",
		"Hover the timer for everything coming in and going out over the next 24 hours: income, the daily supply drop, upkeep, loans and arrivals.",
		"[b]Pause[/b]: once a week you can freeze the war for as long as you like. The Separatists stop too. No new pause is earned while paused.",
	]],
	["Credits and supplies", "Your two currencies", [
		"[b]Credits[/b] pay for buildings, recruits, ships and modules.",
		"[b]Supplies[/b] keep buildings running. Every building eats a few supplies a day. If you can't pay, buildings wear down and finally break.",
		"Logistics (top bar) shows upkeep, branded parts, Hutt loans and how each world feels about you.",
	]],
	["Worlds", "Buildings, reputation and rebels", [
		"Click one of your worlds and Open planet: each world has building slots (Docks, Infirmaries, defences...).",
		"Worlds like or dislike you. Liked worlds pay more and send gifts. Hated ones protest, sabotage, and may hire droids. Talk to Commander Minks on the planet panel to win them over.",
	]],
	["Your army", "Tracker sync, docks and the Armoury", [
		"In a tracker campaign your army is your real LEGO clones. Export from the clone army tracker, then Sync. New clones ship in through your Docks (about 30 minutes each).",
		"Army shows your order of battle, ships and promotions. The Armoury (from Army) has every clone's panel: model, rank, class, perks, service record and notes.",
	]],
	["Classes and perks", "One perk per rank", [
		"A clone's class comes from his tracker role (no role means Infantry). Five classes have perk trees so far: Infantry, Military Police, Medic, Spotter and Sniper.",
		"Every rank from Lance Corporal up earns one perk point. Unlock perks in order in the clone's panel. A gold PERK tag on a card means one is waiting.",
		"Armoury > Classes shows every tree.",
	]],
	["Ground battles", "Turn-based fights on the surface", [
		"One detachment lands at a time (up to 8 clones). Click a trooper, then a blue tile to move or a droid to shoot. Each trooper has two actions: move twice, or move and shoot.",
		"Cover matters: crates give 20%, walls 40%. Medics can heal a clone next to them. Auto-resolve fights it for you.",
		"Battles give XP: 1 for fighting, 1 for a win, 1 per kill. Enough XP and a clone is promoted.",
	]],
	["Wounds and the fallen", "Infirmaries, med bays, KIA", [
		"The first time a clone goes down, he's only wounded. Send him to an Infirmary (or a ship's med bay) to recover.",
		"A clone who's been wounded before can die when he goes down again: 15% after a win, 35% after a loss, halved if a medic is still standing.",
		"The fallen go to the Memorial. Story clones mourn them for two days.",
	]],
	["Sieges", "Taking a world", [
		"Arrive at a hostile world and choose: pass through, scout, or siege.",
		"A siege is a space battle first, then you land detachments for the ground fight. Win both and the world is yours. Then they'll try to take it back.",
	]],
	["Space battles", "Ships, the command wheel, escape pods", [
		"Space battles run slowly in real time, even while you're away. Click a ship (or its picture at the bottom) to open the command wheel and give orders.",
		"A destroyed ship's crew bails out in escape pods. A recovery bay (or a dropship) can pick them up; otherwise they land on the nearest world, and droid worlds capture them.",
		"A ship can be recalled from a battle: it regroups for 15 minutes, then jumps out.",
	]],
	["Ships", "Modules, fleets and reputation", [
		"Open a ship to change modules, paint, crew and tactics. At a shipyard modules fit instantly; elsewhere you order parts by courier.",
		"Group ships at the same world into a fleet so they move and fight together.",
		"Ships earn reputation by winning. Famous ships scare off small pirates, but the ones that still come are nastier.",
	]],
	["Pirates and Hutts", "Hails, boarding and debt", [
		"Pirates can pull a big ship out of hyperspace or board a small one when it arrives. They hail you on an open frequency: pay, talk, or fight.",
		"The Hutts lend credits at 25% interest. Pay late and they send collectors.",
	]],
	["Story", "Your clones and their stories", [
		"Hover anyone in the hub for their name, click to talk. The Story menu shows how much each clone trusts you and how far their story has got.",
	]],
	["Developer menu", "Testing tools (F10)", [
		"F10 or DEV opens buttons that fire events straight away: raids, space battles, pods, pirates, wounds, XP, time skips. They really happen in your campaign.",
		"Its Test battle uses throwaway clones, so nothing from it is kept.",
	]],
]

var _body: RichTextLabel
var _title: Label
var _btns: Array = []


func _ready() -> void:
	UITheme.fill(self)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var shade := ColorRect.new()
	shade.color = Color(0, 0.005, 0.015, 0.7)
	UITheme.fill(shade)
	shade.gui_input.connect(func(e):
		if e is InputEventMouseButton and e.pressed:
			hide())
	add_child(shade)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UITheme.frame(Color(0.012, 0.03, 0.06, 0.98), UITheme.BLUE, 16))
	panel.anchor_left = 0.5
	panel.anchor_right = 0.5
	panel.anchor_top = 0.5
	panel.anchor_bottom = 0.5
	panel.offset_left = -500
	panel.offset_right = 500
	panel.offset_top = -290
	panel.offset_bottom = 290
	add_child(panel)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	panel.add_child(col)
	var head := HBoxContainer.new()
	col.add_child(head)
	var t := UITheme.label("HELP LIBRARY", 26, UITheme.ORANGE)
	t.add_theme_font_override("font", UITheme.kfont())
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(t)
	head.add_child(UITheme.button("✕", hide))
	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 16)
	col.add_child(body)
	var ls := ScrollContainer.new()
	ls.custom_minimum_size.x = 290
	ls.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	body.add_child(ls)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 4)
	ls.add_child(list)
	for i in TOPICS.size():
		var b := Button.new()
		b.focus_mode = Control.FOCUS_NONE
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.text = String(TOPICS[i][0]).to_upper()
		b.custom_minimum_size.y = 34
		b.pressed.connect(_show.bind(i))
		list.add_child(b)
		_btns.append(b)
	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation", 8)
	body.add_child(right)
	_title = UITheme.label("", 20, UITheme.ORANGE)
	right.add_child(_title)
	_body = RichTextLabel.new()
	_body.bbcode_enabled = true
	_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body.add_theme_font_size_override("normal_font_size", 16)
	_body.add_theme_font_size_override("bold_font_size", 16)
	right.add_child(_body)
	Sfx.wire_buttons(self)
	_show(0)


func open() -> void:
	show()
	move_to_front()


func _show(i: int) -> void:
	var tp: Array = TOPICS[i]
	_title.text = String(tp[1]).to_upper()
	_body.text = "\n\n".join(tp[2])
	for k in _btns.size():
		UITheme.tab_style(_btns[k], k == i)


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel"):
		hide()
		get_viewport().set_input_as_handled()
