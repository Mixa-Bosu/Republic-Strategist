extends Control

const GS := preload("res://scripts/game_state.gd")   # for its static helpers
const SC := preload("res://scripts/space_combat.gd")
## One of your planets up close: the world in the middle, 5 build slots around
## it (only the first is open for now) and your ships slowly orbiting.
## Click a ship to see who's aboard.

signal closed
signal import_requested

const CENTER := Vector2(470, 395)
const PLANET_R := 120.0
const SLOT_ORBIT := Vector2(310, 245)
const SLOT_SIZE := Vector2(210, 100)
## 3D planet models (Theia Prime set by ADITYA 3D) picked by world. Worlds not
## listed here keep the drawn planet in their own colours.
const GLOBE_MODELS := {
	"lava": "res://assets/models/planet_lava.glb",
	"ocean": "res://assets/models/planet_scifi.glb",
	"green": "res://assets/models/planet_habitable.glb",
}
const GLOBE_OF := {
	"mustafar": "lava",
	"kamino": "ocean", "rodia": "ocean", "chandrila": "ocean", "christophsis": "ocean",
	"naboo": "green", "alderaan": "green", "corellia": "green",
	"onderon": "green", "kashyyyk": "green", "felucia": "green", "dantooine": "green",
	"lothal": "green", "anaxes": "green", "carida": "green", "raxus": "green",
	"ord_mantell": "green", "bothawui": "green", "saleucami": "green",
}

var planet_id := ""
var _t := 0.0
var _tick := 0.0
var _selected_ship := -1
var _ship_hits := []          # [{id, pos}] from the last frame, for clicks

var _title: Label
var _sub: Label
var _slots: Array = []        # Buttons
var _side_title: Label
var _side_body: RichTextLabel
var _popup: PanelContainer
var _popup_box: VBoxContainer
var _popup_scroll: ScrollContainer
const POPUP_MAX_H := 600.0
var _globe_vp: SubViewport
var _globe_kind := ""
var _globe_spin: Node3D
var _ship_vps := {}           # ship id -> {vp, pivot}: 3D Venators drawn as sprites
const SHIP_VP := Vector2i(260, 170)
## Orbital defences (part 4): the Orbit tab's four slots, and where what's
## built there floats beside the planet.
const ORBIT_SPOTS := [Vector2(-250, -185), Vector2(250, -185), Vector2(-250, 185), Vector2(250, 185)]
const ORBIT_DRAW := [Vector2(-138, -98), Vector2(138, -98), Vector2(-138, 98), Vector2(138, 98)]
var _tab := "surface"         # "surface" (buildings), "orbit" (orbital defences) or "patrol" (v0.51)
var _tab_btns := {}
var _oslots: Array = []       # the orbit slot buttons
var _patrol_btn: Button       # the Patrol tab's one card, under the planet (v0.51)
const SHIP_PITCH := 28.0


func _ready() -> void:
	UITheme.fill(self)
	var stars := StarField.new()
	UITheme.fill(stars)
	stars.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(stars)
	var drawer := Control.new()
	UITheme.fill(drawer)
	drawer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	drawer.draw.connect(_draw_planet.bind(drawer))
	drawer.name = "Drawer"
	add_child(drawer)

	_title = UITheme.label("", 38, UITheme.ORANGE)
	_title.position = Vector2(32, 18)
	add_child(_title)
	_sub = UITheme.label("", 15, UITheme.MUTED)
	_sub.position = Vector2(34, 70)
	add_child(_sub)

	var back := UITheme.button("◀ Holotable", func():
		hide()
		closed.emit())
	_pin(back, Vector2(1, 0), Rect2(-160, 18, 140, 42))
	add_child(back)
	var sync := UITheme.button("Sync tracker", func(): import_requested.emit())
	_pin(sync, Vector2(1, 0), Rect2(-310, 18, 140, 42))
	add_child(sync)

	for i in Game.SLOT_COUNT:
		var b := Button.new()
		b.custom_minimum_size = SLOT_SIZE
		b.size = SLOT_SIZE
		var ang := -PI / 2 + i * TAU / Game.SLOT_COUNT
		b.position = CENTER + Vector2(cos(ang) * SLOT_ORBIT.x, sin(ang) * SLOT_ORBIT.y) - SLOT_SIZE / 2
		b.pressed.connect(_on_slot.bind(i))
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.add_theme_font_size_override("font_size", 14)
		add_child(b)
		_slots.append(b)

	for i in Orbitals.SLOTS:
		var ob := Button.new()
		ob.custom_minimum_size = SLOT_SIZE
		ob.size = SLOT_SIZE
		ob.position = CENTER + ORBIT_SPOTS[i] - SLOT_SIZE / 2
		ob.pressed.connect(_on_orbit.bind(i))
		ob.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		ob.add_theme_font_size_override("font_size", 14)
		ob.visible = false
		add_child(ob)
		_oslots.append(ob)
	var tabs := HBoxContainer.new()
	tabs.position = Vector2(32, 98)
	tabs.add_theme_constant_override("separation", 12)
	add_child(tabs)
	for id in ["surface", "orbit", "patrol"]:
		var tb := UITheme.button(id, func():
			_tab = id
			_popup.visible = false
			refresh())
		tb.custom_minimum_size = Vector2(150, 34)
		tabs.add_child(tb)
		_tab_btns[id] = tb
	_tab_btns.surface.tooltip_text = "What's built on the ground: docks, infirmaries, factories, research."
	_tab_btns.orbit.tooltip_text = "What guards the sky: satellites, mines and gun platforms that fight in the space battle when this world is attacked."
	_tab_btns.patrol.tooltip_text = "One detachment can patrol a world you hold: it keeps order, wins the people over and is first to fight if the droids land. Military Police are best at it."
	_patrol_btn = Button.new()
	_patrol_btn.custom_minimum_size = Vector2(380, 104)
	_patrol_btn.size = Vector2(380, 104)
	_patrol_btn.position = CENTER + Vector2(-190, PLANET_R + 70)
	_patrol_btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_patrol_btn.add_theme_font_size_override("font_size", 15)
	_patrol_btn.pressed.connect(_on_patrol)
	_patrol_btn.visible = false
	add_child(_patrol_btn)

	var side := PanelContainer.new()
	_pin(side, Vector2(1, 0), Rect2(-330, 76, 314, 0))
	side.anchor_bottom = 1
	side.offset_bottom = -16
	add_child(side)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	side.add_child(col)
	_side_title = UITheme.label("", 20, UITheme.ORANGE)
	col.add_child(_side_title)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	col.add_child(scroll)
	_side_body = RichTextLabel.new()
	_side_body.bbcode_enabled = true
	_side_body.fit_content = true
	_side_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_side_body)

	_popup = PanelContainer.new()
	_popup.add_theme_stylebox_override("panel", UITheme.box(UITheme.PANEL, UITheme.ORANGE, 12, 16))
	_pin(_popup, Vector2(0.5, 0.5), Rect2(-420, -150, 420, 300))
	_popup.visible = false
	add_child(_popup)
	# Long lists (the build menus) scroll instead of running off the screen.
	_popup_scroll = ScrollContainer.new()
	_popup_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_popup.add_child(_popup_scroll)
	_popup_box = VBoxContainer.new()
	_popup_box.add_theme_constant_override("separation", 10)
	_popup_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_popup_scroll.add_child(_popup_box)

	Game.changed.connect(func(): if visible: refresh())


static func _pin(c: Control, anchor: Vector2, r: Rect2) -> void:
	c.anchor_left = anchor.x
	c.anchor_right = anchor.x
	c.anchor_top = anchor.y
	c.anchor_bottom = anchor.y
	c.offset_left = r.position.x
	c.offset_top = r.position.y
	c.offset_right = r.end.x
	c.offset_bottom = r.end.y


func open(pid: String, tab := "surface") -> void:
	planet_id = pid
	_tab = tab
	_set_globe(GLOBE_OF.get(pid, ""))
	_selected_ship = -1
	_popup.visible = false
	show()
	refresh()


func refresh() -> void:
	if planet_id == "":
		return
	var p: Dictionary = Game.planets[planet_id]
	_title.text = p.name.to_upper()
	_sub.text = "%s  ·  +%d credits every 30 min  ·  %d credits  ·  %d supplies  ·  People: %s (%+d)" % [p.get("region", ""), Game.income_of_world(p), Game.credits[Game.REPUBLIC], Game.econ.supplies(), Game.econ.rep_name(p), Game.econ.rep(p)]
	var slots: Array = p.get("slots", [])
	var orbit: bool = _tab == "orbit"
	var surface: bool = _tab == "surface"
	var orbs: Array = Game.orbitals(planet_id) if p.owner == Game.REPUBLIC else []
	for id in _tab_btns:
		var on: bool = id == _tab
		UITheme.tab_style(_tab_btns[id], on)
		if not on:
			# The other tab still reads as a button.
			var idle := UITheme.box(Color(UITheme.BLUE, 0.08), Color(UITheme.BLUE, 0.4), 6, 8)
			idle.content_margin_left = 12
			idle.content_margin_right = 12
			idle.content_margin_top = 6
			idle.content_margin_bottom = 6
			_tab_btns[id].add_theme_stylebox_override("normal", idle)
	_tab_btns.orbit.text = "ORBIT  %d/%d" % [orbs.filter(func(o): return not o.is_empty()).size(), Orbitals.SLOTS]
	var pat := Game.patrol_of(planet_id)
	_tab_btns.patrol.text = "PATROL  ✓" if not pat.is_empty() else "PATROL"
	_patrol_btn.visible = _tab == "patrol"
	_patrol_btn.text = _patrol_text(pat)
	_patrol_btn.disabled = p.owner != Game.REPUBLIC or Game.is_station(planet_id)
	_patrol_btn.add_theme_stylebox_override("normal", UITheme.box(Color(UITheme.PANEL, 0.92), UITheme.ORANGE if not pat.is_empty() else UITheme.LINE, 0, 10))
	_patrol_btn.add_theme_stylebox_override("hover", UITheme.hot_box())
	_patrol_btn.add_theme_stylebox_override("disabled", UITheme.box(Color(UITheme.BG, 0.85), UITheme.PANEL_LIGHT, 10, 10))
	for i in _oslots.size():
		var ob: Button = _oslots[i]
		ob.visible = orbit
		var o: Dictionary = orbs[i] if i < orbs.size() else {}
		ob.disabled = i >= orbs.size()
		ob.text = _orbit_text(o)
		var ocol := UITheme.LINE if o.is_empty() else (UITheme.ORANGE if Game.orbital_ready(o) else UITheme.GOLD)
		ob.add_theme_stylebox_override("normal", UITheme.box(Color(UITheme.PANEL, 0.92), ocol, 0, 10))
		ob.add_theme_stylebox_override("hover", UITheme.hot_box())
		ob.add_theme_stylebox_override("disabled", UITheme.box(Color(UITheme.BG, 0.85), UITheme.PANEL_LIGHT, 10, 10))
	for i in _slots.size():
		var b: Button = _slots[i]
		b.visible = surface
		var s: Dictionary = slots[i] if i < slots.size() else {"unlocked": false, "kind": ""}
		b.disabled = not s.unlocked
		b.text = _slot_text(s)
		var col := UITheme.ORANGE if s.kind != "" else (UITheme.LINE if s.unlocked else UITheme.PANEL_LIGHT)
		b.add_theme_stylebox_override("normal", UITheme.box(Color(UITheme.PANEL, 0.92), col, 0, 10))
		b.add_theme_stylebox_override("hover", UITheme.hot_box())
		b.add_theme_stylebox_override("disabled", UITheme.box(Color(UITheme.BG, 0.85), UITheme.PANEL_LIGHT, 10, 10))
	_refresh_side()


func _slot_text(s: Dictionary) -> String:
	if not s.unlocked:
		return "🔒 Locked"
	match s.kind:
		"dock":
			if s.has("current"):
				return "REPUBLIC DOCK\n%s arriving in %s\n%d more in the queue" % [s.current.name, _clock(Game.seconds_left(s)), Game.arrivals.size()]
			return "REPUBLIC DOCK\nWaiting for troopers.\nAdd figures in your tracker!"
		"factory":
			var built := int(s.get("built", 0))
			if built >= Game.FACTORY_MAX and not s.has("job"):
				return "SHIP FACTORY\n%d ARC-170s built\nHangar full · click for hulls" % built
			var jb: Dictionary = s.get("job", {})
			if not jb.is_empty():
				return "SHIP FACTORY\nBuilding %s\n%s left" % [Game.HULLS[jb.hull].name, GS.duration_text(float(jb.ready_at) - GS._now())]
			return "SHIP FACTORY\n%d ARC-170s built\nnext in %s · click for hulls" % [built, GS.duration_text((Game.FACTORY_TURNS - int(s.get("progress", 0))) * Game.INCOME_SECONDS)]
		"lab":
			var act: Dictionary = Game.lab.active()
			if act.is_empty():
				return "RESEARCH STATION\nNo project running\nResearch +%d%% faster" % int(round((Game.lab.speed() - 1.0) * 100.0))
			return "RESEARCH STATION\n%s\n%s left" % [Research.NODES[act.id].name, GS.duration_text(Game.lab.research_left())]
		"ioncannon":
			if s.get("broken", false):
				return "PLANETARY ION CANNON\nKnocked out · click to rebuild"
			return "PLANETARY ION CANNON\nCovers the whole sky\nStuns attacking capital ships"
		"infirmary":
			var pts := Game.infirmary_patients(s)
			var beds := Game.infirmary_beds(s)
			var lines := ["INFIRMARY  %d/%d beds" % [pts.size(), beds]]
			for pt in pts.slice(0, 3):
				var t := Game.trooper_by_uid(pt.uid)
				lines.append("%s · %s" % [t.get("name", "?"), _clock(maxi(0, int(float(pt.ready_at) - GS._now())))])
			var n := Game.wounded_at(planet_id).size()
			if pts.size() < beds:
				lines.append("%d wounded waiting, click" % n if n > 0 else "No wounded here")
			return "\n".join(lines)
	return "+ Build"


static func _clock(sec: int) -> String:
	return "%d:%02d" % [sec / 60, sec % 60]


func _refresh_side() -> void:
	var ship := Game.army_by_id(_selected_ship)
	if ship.is_empty() and _tab == "orbit":
		_side_title.text = "Orbital defences"
		_side_body.text = "\n".join(_orbit_lines())
		return
	if ship.is_empty() and _tab == "patrol":
		_side_title.text = "Patrol"
		_side_body.text = "\n".join(_patrol_lines())
		return
	if ship.is_empty():
		_side_title.text = "In orbit"
		var lines := []
		for a in Game.armies_at(planet_id, Game.REPUBLIC):
			lines.append("[b]%s[/b]  %d aboard" % [a.name, Game.army_size(a)])
		lines.append("")
		lines.append("[color=#8796ab]Click a ship to see who's aboard.[/color]")
		if not Game.arrivals.is_empty() or Game.dock_count() > 0:
			lines.append("")
			lines.append("[b]From your tracker[/b]: %d troopers waiting to ship" % Game.arrivals.size())
		if Game.tracker_path == "":
			lines.append("")
			lines.append("[color=#8796ab]Link your tracker export with Sync tracker so your real figures join the fight.[/color]")
		_side_body.text = "\n".join(lines)
		return
	_side_title.text = ship.name
	var lines := []
	for s in ship.squads:
		var head := "[b]%s[/b]" % s.name
		if s.get("phase", "") != "":
			head += " [color=#8796ab]Phase %s[/color]" % ("I" if s.phase == "p1" else "II")
		lines.append(head)
		for t in s.troopers:
			var r := Game.rank_info(t.rank)
			var tag := "[color=#%s]%s[/color] " % [r.c, r.short] if r.short != "" else ""
			var state := ""
			if t.get("in_infirmary", false):
				state = " [color=#6fd36f](infirmary)[/color]"
			elif t.get("wounded", false):
				state = " [color=#ff6060](wounded)[/color]"
			var role := " [color=#8796ab](%s)[/color]" % t.role if t.get("role", "") != "" else ""
			lines.append("   %s%s%s%s" % [tag, t.name, role, state])
	_side_body.text = "\n".join(lines)


# ================================================================ slots

func _on_slot(i: int) -> void:
	var s: Dictionary = Game.planets[planet_id].slots[i]
	_popup_clear()
	if s.kind != "" and Game.econ.UPKEEP.has(s.kind):
		# Condition: buildings wear down when their upkeep isn't paid.
		var cond := float(s.get("cond", 100.0))
		if s.get("broken", false):
			_popup_box.add_child(UITheme.label("⚠ BROKEN: no supplies for its upkeep. It does nothing until rebuilt.", 15, UITheme.ACCENT, true))
			var rc: Array = Game.econ.repair_cost(s.kind, Game.planets[planet_id])
			_popup_box.add_child(UITheme.button("Rebuild  ·  %d cr · %d supplies" % rc, func():
				Game.message.emit(Game.econ.repair(planet_id, i))
				refresh()
				_on_slot(i)))
			_popup_box.add_child(UITheme.button("Close", func(): _popup.visible = false))
			_popup_show()
			return
		elif cond < 100.0:
			_popup_box.add_child(UITheme.label("Condition %d%%: upkeep was missed." % int(cond), 14, UITheme.GOLD))
			_popup_box.add_child(UITheme.button("Patch it up  ·  %d supplies" % int(ceil((100.0 - cond) / 10.0)), func():
				Game.message.emit(Game.econ.repair(planet_id, i))
				refresh()
				_on_slot(i)))
	match s.kind:
		"":
			_popup_box.add_child(UITheme.label("BUILD", 22, UITheme.ORANGE))
			for kind in Game.BUILDINGS:
				var info: Dictionary = Game.BUILDINGS[kind]
				var need := "%d cr · %d supplies" % [Game.build_cost(planet_id, kind), Game.econ.BUILD_SUPPLIES.get(kind, 0)]
				var part: String = Game.econ.BUILDING_PARTS.get(kind, "")
				if part != "":
					need += " · 1 %s" % Game.econ.PARTS[part].name
				var b := UITheme.button("%s  ·  %s" % [info.name, need], func():
					if Game.build(planet_id, i, kind):
						_popup.visible = false
					refresh())
				var why := Game.build_problem(planet_id, kind)
				b.disabled = why != ""
				_popup_box.add_child(b)
				_popup_box.add_child(UITheme.label(info.about + ("  Upkeep: %d supplies a day." % Game.econ.UPKEEP.get(kind, 0)) + (("  [%s]" % why) if why != "" else ""), 13, UITheme.MUTED, true))
		"infirmary":
			var beds := Game.infirmary_beds(s)
			var used := Game.infirmary_patients(s).size()
			_popup_box.add_child(UITheme.label("INFIRMARY  ·  %d/%d BEDS" % [used, beds], 20, UITheme.ORANGE))
			var wounded := Game.wounded_at(planet_id)
			if wounded.is_empty():
				_popup_box.add_child(UITheme.label("Nobody here is hurt right now. 👍", 15, UITheme.TEXT))
			for t in wounded:
				var wb := UITheme.button("Admit %s" % t.name, func():
					Game.admit(planet_id, i, t.uid)
					refresh()
					_on_slot(i))
				wb.disabled = used >= beds
				_popup_box.add_child(wb)
			if beds < 5:
				var ub := UITheme.button("Upgrade to 5 beds  ·  %d cr · 1 %s" % [Game.INFIRMARY_UPGRADE, Game.econ.PARTS.medical_suite.name], func():
					Game.upgrade_infirmary(planet_id, i)
					refresh()
					_on_slot(i))
				ub.disabled = Game.credits[Game.REPUBLIC] < Game.INFIRMARY_UPGRADE or Game.econ.parts_of("medical_suite") <= 0
				_popup_box.add_child(ub)
		"lab":
			var st: int = Game.lab.stations()
			_popup_box.add_child(UITheme.label("RESEARCH STATION", 20, UITheme.ORANGE))
			_popup_box.add_child(UITheme.label("Pte Vale's teams work here. You have %d working station%s: research runs %d%% faster. One station unlocks the Mk II projects, two unlock Mk III (up to four count for speed)." % [
				st, "" if st == 1 else "s", int(round((Game.lab.speed() - 1.0) * 100.0))], 13, UITheme.MUTED, true))
			var act: Dictionary = Game.lab.active()
			_popup_box.add_child(UITheme.label("Working on: %s, %s left." % [Research.NODES[act.id].name, GS.duration_text(Game.lab.research_left())] if not act.is_empty()
				else "No project running. Pick one in Research (top bar of the command room).", 15, UITheme.GOLD if not act.is_empty() else UITheme.TEXT, true))
		"factory":
			_popup_box.add_child(UITheme.label("SHIP FACTORY · SLIPWAY", 20, UITheme.ORANGE))
			_popup_box.add_child(UITheme.label("ARC-170s roll out on their own. Lay down one bigger hull at a time here.", 13, UITheme.MUTED, true))
			var job: Dictionary = s.get("job", {})
			if not job.is_empty():
				_popup_box.add_child(UITheme.label("Building %s · ready in %s" % [Game.HULLS[job.hull].name, GS.duration_text(float(job.ready_at) - GS._now())], 15, UITheme.GOLD, true))
			for h in Game.HULLS:
				var info: Dictionary = Game.HULLS[h]
				var hb := UITheme.button("%s  ·  %d credits  ·  %s" % [info.name, info.cost, GS.duration_text(info.hours * 3600.0)], func():
					Game.message.emit(Game.order_hull(planet_id, i, h))
					refresh()
					_on_slot(i))
				hb.disabled = not job.is_empty() or Game.credits[Game.REPUBLIC] < info.cost
				_popup_box.add_child(hb)
				_popup_box.add_child(UITheme.label(info.about, 12, UITheme.MUTED, true))
		"ioncannon":
			_popup_box.add_child(UITheme.label("PLANETARY ION CANNON", 20, UITheme.ORANGE))
			_popup_box.add_child(UITheme.label("In a battle over this world it fires every %d minutes at the biggest enemy ship in reach: her shields drop and she is dead in space for %d seconds. It does no damage itself, so give it guns to work with. If they destroy it in the battle, it has to be rebuilt." % [
				int(Orbitals.ION_EVERY / 60.0), int(Orbitals.ION_STUN)], 13, UITheme.MUTED, true))
		_:
			return
	_popup_box.add_child(UITheme.button("Close", func(): _popup.visible = false))
	_popup_show()


func _popup_clear() -> void:
	for c in _popup_box.get_children():
		_popup_box.remove_child(c)
		c.queue_free()


## Shows the popup as tall as its list needs, up to most of the screen
## (then it scrolls), centred on the planet.
func _popup_show() -> void:
	_popup.visible = true
	_popup_scroll.scroll_vertical = 0
	_fit_popup()
	await get_tree().process_frame   # wrapped labels know their height now
	_fit_popup()


func _fit_popup() -> void:
	var h: float = clampf(_popup_box.get_combined_minimum_size().y, 120.0, POPUP_MAX_H)
	_popup_scroll.custom_minimum_size = Vector2(0, h)
	_pin(_popup, Vector2(0.5, 0.5), Rect2(-420, -h * 0.5 - 16.0, 420, h + 32.0))


# ================================================================ patrol tab (v0.51)

func _patrol_text(pat: Dictionary) -> String:
	var p: Dictionary = Game.planets[planet_id]
	if p.owner != Game.REPUBLIC or Game.is_station(planet_id):
		return "PATROL\nOnly a world you hold can be patrolled"
	if pat.is_empty():
		return "+ SEND A PATROL\nOne detachment walks the streets: order, goodwill, first to fight"
	var fit: int = pat.squad.troopers.filter(func(t): return not t.get("wounded", false)).size()
	var mps := Game.patrol_mps(pat.squad)
	return "ON PATROL · %s\n%d fit · %d Military Police · %d turns on the streets" % [String(pat.squad.name).to_upper(), fit, mps, int(p.get("patrol_turns", 0))]


## The side panel in the Patrol tab: what a patrol does here.
func _patrol_lines() -> Array:
	var p: Dictionary = Game.planets[planet_id]
	var pat := Game.patrol_of(planet_id)
	var lines := []
	if not pat.is_empty():
		lines.append("[b]%s[/b] patrols %s." % [pat.squad.name, p.name])
		for t in pat.squad.troopers:
			var r := Game.rank_info(t.rank)
			var tag := "[color=#%s]%s[/color] " % [r.c, r.short] if r.short != "" else ""
			var cls := Classes.of(t)
			var mp := " [color=#5aa0ff](MP)[/color]" if cls == "mp" else ""
			var hurt := " [color=#ff6060](wounded)[/color]" if t.get("wounded", false) else ""
			lines.append("   %s%s%s%s" % [tag, t.name, mp, hurt])
		lines.append("")
		lines.append("Catches trouble: %d%% of the time" % int(round(Game.patrol_catch(pat.squad) * 100.0)))
		var every := maxi(2, Game.PATROL_REP_EVERY - 2 * Game.patrol_mps(pat.squad))
		lines.append("People: +1 every %d turns, up to Friendly" % every)
		lines.append("")
	else:
		lines.append("[color=#8796ab]Nobody patrols %s.[/color]" % p.name)
		lines.append("")
	lines.append("[b]What a patrol does[/b]")
	lines.append("One detachment per world walks its streets. It stops sabotage and theft before it starts, nobody hires droid mercenaries under its nose, and the people warm to it.")
	lines.append("If the droids land, the patrol is the first detachment on the field.")
	lines.append("[color=#5aa0ff]Military Police are best at it:[/color] each one catches more trouble and wins people over faster, and they fight harder at home.")
	if ChipStory.step() == "hunt":
		lines.append("")
		lines.append("[color=#e8b04f]They're also asking everyone about the logo on your chip.[/color]")
	return lines


func _on_patrol() -> void:
	var p: Dictionary = Game.planets[planet_id]
	var pat := Game.patrol_of(planet_id)
	_popup_clear()
	_popup_box.add_child(UITheme.label("PATROL · %s" % String(p.name).to_upper(), 22, UITheme.ORANGE))
	if not pat.is_empty():
		_popup_box.add_child(UITheme.label("%s walks the streets of %s." % [pat.squad.name, p.name], 15, UITheme.GOLD, true))
		_popup_box.add_child(UITheme.button("Stand down (they stay in the garrison)", func():
			Game.message.emit(Game.end_patrol(planet_id))
			_popup.visible = false
			refresh()))
		for a in Game.armies_at(planet_id, Game.REPUBLIC):
			if not a.has("ship") or Game.in_transit(a):
				continue
			var room_left: int = Game.ship_capacity(a) - Game.army_size(a)
			var b := UITheme.button("Stand down and go back aboard %s" % a.name, func():
				Game.message.emit(Game.end_patrol(planet_id, a))
				_popup.visible = false
				refresh())
			b.disabled = room_left < pat.squad.troopers.size()
			_popup_box.add_child(b)
		_popup_box.add_child(UITheme.label("Or send another detachment instead:", 13, UITheme.MUTED, true))
	else:
		_popup_box.add_child(UITheme.label("Pick one detachment at %s to patrol it. Military Police are best at it." % p.name, 13, UITheme.MUTED, true))
	var any := false
	for a in Game.armies_at(planet_id, Game.REPUBLIC):
		if Game.in_transit(a):
			continue
		for sq in a.squads:
			if not pat.is_empty() and sq == pat.squad:
				continue
			any = true
			var fit: int = sq.troopers.filter(func(t): return not t.get("wounded", false)).size()
			var mps := Game.patrol_mps(sq)
			var label := "%s %s · %d fit%s · from %s" % ["Send" if pat.is_empty() else "Swap in", sq.name, fit, (" · %d MP" % mps) if mps > 0 else "", a.name]
			var b := UITheme.button(label, func():
				if not Game.patrol_of(planet_id).is_empty():
					Game.end_patrol(planet_id)
				Game.message.emit(Game.set_patrol(planet_id, a, sq))
				_popup.visible = false
				refresh())
			var why := Game.patrol_problem(planet_id, a, sq, not pat.is_empty())
			b.disabled = why != ""
			if mps > 0:
				b.add_theme_color_override("font_color", Color("5aa0ff"))
			_popup_box.add_child(b)
			if why != "":
				_popup_box.add_child(UITheme.label("[%s]" % why, 12, UITheme.MUTED, true))
	if not any:
		_popup_box.add_child(UITheme.label("No detachment is at %s. Bring a ship with troopers aboard." % p.name, 14, UITheme.TEXT, true))
	_popup_box.add_child(UITheme.button("Close", func(): _popup.visible = false))
	_popup_show()


# ================================================================ orbit tab (part 4)

func _orbit_text(o: Dictionary) -> String:
	if o.is_empty():
		return "+ Build\nOrbital defence"
	var t: Dictionary = Orbitals.info(o.kind)
	if not Game.orbital_ready(o):
		return "%s\nAssembling · %s left" % [String(t.name).to_upper(), GS.duration_text(Game.orbital_seconds_left(o))]
	return "%s\nIn service · hull %d%%\n%s" % [String(t.name).to_upper(), int(round(float(o.get("hull", 1.0)) * 100.0)), t.role]


## The side panel in the Orbit tab: what the space around this world is
## like, what's up there and what it costs.
func _orbit_lines() -> Array:
	var p: Dictionary = Game.planets[planet_id]
	var lines := ["[b]Space around %s[/b]" % p.name]
	var terr: Array = SpaceTerrain.for_world(planet_id)
	if terr.is_empty():
		lines.append("Open space. Nothing in the way of the guns.")
	var seen := {}
	for z in terr:
		if seen.has(z.kind):
			continue
		seen[z.kind] = true
		var k: Dictionary = SpaceTerrain.KINDS[z.kind]
		var n: int = terr.filter(func(x): return x.kind == z.kind).size()
		lines.append("[color=#%s]%s%s[/color]: %s" % [Color(k.col).to_html(false), k.name, " × %d" % n if n > 1 else "", k.about])
		lines.append("[color=#8796ab]Ships fitted with %s are protected.[/color]" % Galaxy.MODULES[k.counter].name)
	lines.append("")
	lines.append("[b]In orbit[/b]")
	var any := false
	for o in Game.orbitals(planet_id):
		if o.is_empty():
			continue
		any = true
		var t: Dictionary = Orbitals.info(o.kind)
		lines.append("%s · %s" % [t.name, ("hull %d%%" % int(round(float(o.get("hull", 1.0)) * 100.0))) if Game.orbital_ready(o) else "assembling, %s" % GS.duration_text(Game.orbital_seconds_left(o))])
	if not any:
		lines.append("[color=#8796ab]Nothing yet. Click a slot to build.[/color]")
	var guns := int(p.get("defence", 0))
	if guns > 0:
		lines.append("Surface batteries · %d" % guns)
	if p.get("slots", []).any(func(sl): return sl.kind == "ioncannon" and not sl.get("broken", false)):
		lines.append("Planetary Ion Cannon · on the surface")
	lines.append("Upkeep: %d supplies a day" % Game.orbital_upkeep(p))
	lines.append("")
	if Game.orbital_guard(planet_id):
		lines.append("[color=#6fd36f]This world fights back on its own: raiders get a space battle even with no fleet of yours here.[/color]")
	else:
		lines.append("[color=#8796ab]With satellites, mines or a gun platform in service, this world fights off raiders even when no fleet of yours is here.[/color]")
	lines.append("[color=#8796ab]Destroyed defences are gone; damaged ones are repaired over a few hours. More types: Research, Orbital branch.[/color]")
	return lines


func _on_orbit(i: int) -> void:
	var list: Array = Game.orbitals(planet_id)
	if i >= list.size():
		return
	var o: Dictionary = list[i]
	_popup_clear()
	if o.is_empty():
		_popup_box.add_child(UITheme.label("BUILD IN ORBIT", 22, UITheme.ORANGE))
		for kind in Orbitals.ORDER:
			var t: Dictionary = Orbitals.info(kind)
			var b := UITheme.button("%s  ·  %d cr · %d supplies" % [t.name, Game.orbital_cost(planet_id, kind), int(t.supplies)], func():
				if Game.build_orbital(planet_id, i, kind):
					_popup.visible = false
				refresh())
			var why := Game.orbital_problem(planet_id, kind)
			b.disabled = why != ""
			_popup_box.add_child(b)
			_popup_box.add_child(UITheme.label("%s  Upkeep %d a day · assembled in %s.%s" % [t.about, int(t.upkeep), GS.duration_text(Game.orbital_minutes(kind) * 60.0),
				("  [%s]" % why) if why != "" else ""], 12, UITheme.MUTED, true))
	else:
		var t: Dictionary = Orbitals.info(o.kind)
		_popup_box.add_child(UITheme.label(String(t.name).to_upper(), 20, UITheme.ORANGE))
		_popup_box.add_child(UITheme.label(("In service · hull %d%%" % int(round(float(o.get("hull", 1.0)) * 100.0))) if Game.orbital_ready(o)
			else "Crews are assembling it: in service in %s. It can't fight until then." % GS.duration_text(Game.orbital_seconds_left(o)), 15, UITheme.GOLD, true))
		_popup_box.add_child(UITheme.label("%s  Upkeep: %d supplies a day." % [t.about, int(t.upkeep)], 13, UITheme.MUTED, true))
		var back := int(round(int(t.supplies) * Orbitals.SCRAP_BACK * clampf(float(o.get("hull", 1.0)), 0.0, 1.0)))
		var sb := UITheme.button("Take it down  ·  %d supplies back" % back, func():
			var got: int = Game.scrap_orbital(planet_id, i)
			if got >= 0:
				Game.message.emit("%s over %s taken down: %d supplies recovered." % [t.name, Game.planets[planet_id].name, got])
				_popup.visible = false
			refresh())
		sb.disabled = Game.battles.has(planet_id)
		_popup_box.add_child(sb)
	_popup_box.add_child(UITheme.button("Close", func(): _popup.visible = false))
	_popup_show()


## What's built in orbit, floating beside the planet (dim while the crews
## are still assembling it). One sprite per piece for satellites and mines.
func _draw_orbitals(c: Control) -> void:
	var p: Dictionary = Game.planets[planet_id]
	if p.owner != Game.REPUBLIC:
		return
	var list: Array = Game.orbitals(planet_id)
	for i in mini(list.size(), ORBIT_DRAW.size()):
		var o: Dictionary = list[i]
		if o.is_empty():
			continue
		var unit: String = Orbitals.info(o.kind).get("unit", o.kind)
		var at: Vector2 = CENTER + ORBIT_DRAW[i] + Vector2(0, sin(_t * 0.5 + i * 1.7) * 3.0)
		var shade := 1.0 if Game.orbital_ready(o) else 0.45
		var heading := Vector2(cos(_t * 0.12 + i), sin(_t * 0.12 + i) * 0.5)
		var n: int = int(SC.SHIPS[unit].get("pieces", 1))
		if n <= 1:
			_draw_ship3d(c, "orb_" + unit, unit, at, heading, shade, 0.4 if unit == "platform" else 0.32)
		else:
			for k in n:
				var off := Vector2((k % 3 - 1) * 30.0, (k / 3) * 34.0 - (17.0 if n > 3 else 0.0))
				_draw_ship3d(c, "orb_" + unit, unit, at + off, heading, shade, 0.3 if SC.SHIPS[unit].get("mine", false) else 0.24)
		if not Game.orbital_ready(o):
			c.draw_string(UITheme.font(400), at + Vector2(-60, 44 if ORBIT_DRAW[i].y < 0 else -34), "ASSEMBLING", HORIZONTAL_ALIGNMENT_CENTER, 120, 11, Color(UITheme.GOLD, 0.85))


# ================================================================ drawing

func _process(delta: float) -> void:
	if not visible:
		return
	_t += delta
	_tick += delta
	if _globe_spin:
		_globe_spin.rotation.y += delta * 0.02
	if _tick >= 1.0:
		_tick = 0.0
		refresh()
	get_node("Drawer").queue_redraw()


func _ship_pos(i: int, count: int) -> Vector3:
	# x, y on screen and z = depth (negative = behind the planet)
	var ang := _t * 0.18 + i * TAU / maxi(1, count)
	return Vector3(CENTER.x + cos(ang) * 205.0, CENTER.y + sin(ang) * 62.0 - 10.0, sin(ang))


func _draw_planet(c: Control) -> void:
	var ships := Game.armies_at(planet_id, Game.REPUBLIC)
	_ship_hits.clear()
	for i in ships.size():
		var p := _ship_pos(i, ships.size())
		if p.z < 0:
			_draw_ship(c, ships[i], Vector2(p.x, p.y), 0.8)
	_draw_fighters(c, false)
	# Planet: glow, body, bands, terminator shade.
	var b := Terrain.biome(planet_id)
	var base := Color(b.ground[0])
	c.draw_circle(CENTER, PLANET_R + 22, Color(Color(b.horizon), 0.06))
	c.draw_circle(CENTER, PLANET_R + 10, Color(Color(b.horizon), 0.12))
	if _globe_vp and _globe_kind != "":
		var half := PLANET_R * GLOBE_VIEW
		c.draw_texture_rect(_globe_vp.get_texture(), Rect2(CENTER - Vector2(half, half), Vector2(half, half) * 2), false)
		_draw_orbitals(c)
		_draw_front_ships(c, ships)
		return
	c.draw_circle(CENTER, PLANET_R, base)
	for k in 7:
		var y := -PLANET_R + (k + 0.5) * PLANET_R * 2 / 7.0
		var w := sqrt(maxf(0.0, PLANET_R * PLANET_R - y * y))
		var off := fmod(_t * 6.0 + k * 37.0, w * 2.0) - w
		var col := Color(b.ground[k % 3]).lerp(base, 0.4)
		c.draw_line(CENTER + Vector2(-w, y), CENTER + Vector2(w, y), Color(col, 0.55), 10.0)
		c.draw_circle(CENTER + Vector2(off, y), 12.0 + k % 3 * 5, Color(Color(b.ground[2]), 0.5))
	# Night side
	for k in 14:
		c.draw_circle(CENTER + Vector2(28 + k * 3, 0), PLANET_R - k * 2, Color(0, 0, 0, 0.045))
	c.draw_arc(CENTER, PLANET_R, 0, TAU, 96, Color(Color(b.horizon), 0.6), 2.5, true)
	_draw_orbitals(c)
	_draw_front_ships(c, ships)


## ARC-170s from this world's factories fly a tighter, quicker loop.
func _draw_fighters(c: Control, front: bool) -> void:
	var n := Game.fighters_at(planet_id)
	if n == 0:
		return
	var shown := mini(n, 3)
	for i in shown:
		var ang := _t * 0.45 + i * 0.22
		var z := sin(ang)
		if (z >= 0) != front:
			continue
		var pos := CENTER + Vector2(cos(ang) * 168.0, sin(ang) * 44.0 + 18.0)
		var heading := Vector2(-sin(ang) * 168.0, cos(ang) * 44.0)
		_draw_ship3d(c, "arc%d" % i, "arc170", pos, heading, 1.0 if front else 0.75, 0.3)
	if front:
		var font := UITheme.font(400)
		c.draw_string(font, CENTER + Vector2(-60, PLANET_R + 48), "ARC-170 × %d" % n, HORIZONTAL_ALIGNMENT_CENTER, 120, 13, Color(UITheme.TEXT, 0.7))


func _draw_front_ships(c: Control, ships: Array) -> void:
	_draw_fighters(c, true)
	for i in ships.size():
		var p := _ship_pos(i, ships.size())
		if p.z >= 0:
			_draw_ship(c, ships[i], Vector2(p.x, p.y), 1.0)


const GLOBE_VIEW := 1.6   # the globe texture covers this many planet radii each way


## Renders the planet model into a small transparent viewport that the
## drawing code paints in the middle of the screen.
func _set_globe(kind: String) -> void:
	if kind == _globe_kind:
		return
	if _globe_vp:
		_globe_vp.queue_free()
		_globe_vp = null
	_globe_kind = ""
	if kind == "" or not ResourceLoader.exists(GLOBE_MODELS[kind]):
		return
	var model := Models.load_model([GLOBE_MODELS[kind]])
	if model == null:
		return
	_globe_kind = kind
	_globe_vp = SubViewport.new()
	var px := int(PLANET_R * GLOBE_VIEW * 2)
	_globe_vp.size = Vector2i(px, px)
	_globe_vp.transparent_bg = true
	_globe_vp.own_world_3d = true
	_globe_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_globe_vp)
	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("26324a")
	env.ambient_light_energy = 0.6
	var we := WorldEnvironment.new()
	we.environment = env
	_globe_vp.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-15, -55, 0)
	sun.light_energy = 1.4
	_globe_vp.add_child(sun)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = GLOBE_VIEW * 2.0
	cam.position = Vector3(0, 0, 10)
	_globe_vp.add_child(cam)
	_globe_spin = Node3D.new()
	_globe_vp.add_child(_globe_spin)
	_globe_spin.add_child(model)
	# Fit the planet itself to radius 1: the mesh closest to the centre
	# (moons off to the side don't count; clouds around it are fine).
	var box := AABB()
	var best := INF
	for m in model.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = m
		var xf := mi.transform
		var node := mi.get_parent()
		while node != null and node != _globe_spin and node is Node3D:
			xf = (node as Node3D).transform * xf
			node = node.get_parent()
		var b: AABB = xf * mi.mesh.get_aabb()
		var d := b.get_center().length() / maxf(0.001, b.size.y)
		if d < best - 0.01 or (absf(d - best) <= 0.01 and b.size.y < box.size.y):
			best = d
			box = b
	if box.size == Vector3.ZERO:
		box = Models.bounds(model, Transform3D.IDENTITY)
	var k := 2.0 / maxf(0.001, minf(box.size.y, box.size.x))
	model.scale = Vector3.ONE * k
	model.position = -box.get_center() * k
	Models.play_loop(model, 0.1)


## Draws a ship as a little 3D render (Venator, the frigate Mixoo-1, ARC-170s),
## turned to face the way it's flying. Returns false if there's no model.
func _draw_ship3d(c: Control, key: String, kind: String, pos: Vector2, heading: Vector2, shade: float, scale: float = 1.0) -> bool:
	var e: Dictionary = _ship_vps.get(key, {})
	if e.is_empty():
		var model := Models.load_model(HoloMap.SHIP_MODELS.get(kind, []))
		if model == null and kind == "venator":
			model = Models.make_venator(1.6)
		elif model != null:
			var bb := Models.bounds(model, Transform3D.IDENTITY)
			var k := 1.6 / maxf(0.001, maxf(bb.size.x, bb.size.z))
			if key.begins_with("orb_"):
				# Satellites and mines stand tall: fit the whole of them in.
				k = 1.15 / maxf(0.001, maxf(bb.size.y, maxf(bb.size.x, bb.size.z)))
			model.scale = Vector3.ONE * k
			model.position = -bb.get_center() * k
		if model == null:
			_ship_vps[key] = {"none": true}
			return false
		var vp := SubViewport.new()
		vp.size = SHIP_VP
		vp.transparent_bg = true
		vp.own_world_3d = true
		vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		add_child(vp)
		var env := Environment.new()
		env.background_mode = Environment.BG_CLEAR_COLOR
		env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		env.ambient_light_color = Color("8090a8")
		env.ambient_light_energy = 0.7
		var we := WorldEnvironment.new()
		we.environment = env
		vp.add_child(we)
		var sun := DirectionalLight3D.new()
		sun.rotation_degrees = Vector3(-35, -55, 0)
		sun.light_energy = 1.3
		vp.add_child(sun)
		var cam := Camera3D.new()
		cam.projection = Camera3D.PROJECTION_ORTHOGONAL
		cam.size = 1.35
		cam.rotation_degrees.x = -SHIP_PITCH
		cam.position = Vector3(0, sin(deg_to_rad(SHIP_PITCH)), cos(deg_to_rad(SHIP_PITCH))) * 5.0
		vp.add_child(cam)
		var pivot := Node3D.new()
		vp.add_child(pivot)
		pivot.add_child(model)
		e = {"vp": vp, "pivot": pivot}
		_ship_vps[key] = e
	if e.has("none"):
		return false
	(e.pivot as Node3D).rotation.y = atan2(heading.x, heading.y / sin(deg_to_rad(SHIP_PITCH)))
	var tex: Texture2D = (e.vp as SubViewport).get_texture()
	var size := Vector2(SHIP_VP) * (0.75 + 0.25 * shade) * scale
	c.draw_texture_rect(tex, Rect2(pos - size / 2.0, size), false, Color(shade, shade, shade))
	return true


## Which way ship number i is moving along its on-screen orbit.
func _ship_heading(i: int, count: int) -> Vector2:
	var ang := _t * 0.18 + i * TAU / maxi(1, count)
	return Vector2(-sin(ang) * 205.0, cos(ang) * 62.0)


func _draw_ship(c: Control, a: Dictionary, pos: Vector2, shade: float) -> void:
	var col := Color("c8ccd4").darkened(1.0 - shade)
	var sel: bool = a.id == _selected_ship
	var ships := Game.armies_at(planet_id, Game.REPUBLIC)
	var kind: String = a.get("ship", "")
	var k3 := kind if kind == "venator" else "mixoo"
	var sc := 1.0 if kind == "venator" else 0.55
	if _draw_ship3d(c, "army%d" % a.id, k3, pos, _ship_heading(maxi(0, ships.find(a)), ships.size()), shade, sc):
		pass
	elif kind == "venator":
		# Wedge-shaped Star Destroyer, pointing right.
		var pts := PackedVector2Array([pos + Vector2(46, 0), pos + Vector2(-30, -18), pos + Vector2(-38, 0), pos + Vector2(-30, 18)])
		c.draw_colored_polygon(pts, col)
		c.draw_line(pos + Vector2(-30, 0), pos + Vector2(40, 0), Color("d64545").darkened(1.0 - shade), 2.0)
		c.draw_rect(Rect2(pos + Vector2(-26, -6), Vector2(10, 12)), col.darkened(0.3))
	else:
		var pts := PackedVector2Array([pos + Vector2(16, 0), pos + Vector2(-10, -7), pos + Vector2(-6, 0), pos + Vector2(-10, 7)])
		c.draw_colored_polygon(pts, Color("e9b824").darkened(1.0 - shade))
		c.draw_circle(pos + Vector2(-11, 0), 3, Color("7fd4ff"))
	if sel:
		c.draw_arc(pos, 52 if a.get("ship", "") == "venator" else 22, 0, TAU, 32, UITheme.GOLD, 2.0)
	var font := UITheme.font(400)
	c.draw_string(font, pos + Vector2(-30, 34), a.name, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(UITheme.TEXT, 0.8 * shade))
	_ship_hits.append({"id": a.id, "pos": pos, "r": 44.0 if a.get("ship", "") == "venator" else 20.0})


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		for h in _ship_hits:
			if event.position.distance_to(h.pos) < h.r:
				_selected_ship = h.id if _selected_ship != h.id else -1
				_refresh_side()
				return
		_selected_ship = -1
		_refresh_side()
