extends Control

const GS := preload("res://scripts/game_state.gd")   # for its static helpers
const SC := preload("res://scripts/space_combat.gd")
## The ship manager: one of your ships up close. The hull turns slowly in the
## middle with its module hardpoints laid out around it (like the build slots
## around a planet); click a hardpoint to fit, order or strip a module. The
## right side has three pages:
##   CREW     - who's aboard, by detachment, with transfers to other ships here
##   TACTICS  - the ship's abilities (and what reputation unlocks), its doctrine
##   SERVICE  - reputation, paint and the ship's record
## Arrows (or Q / E) flip through your other ships.

const PREVIEW := Vector2i(700, 520)
const SLOT := 64.0

var _id := -1
var _page := "crew"
var _vp: SubViewport
var _svc: SubViewportContainer
var _spin: Node3D
var _model: Node3D
var _model_kind := ""
var _model_paint := "-"
var _cam: Camera3D
var _slots_layer: Control
var _slot_btns := []          # [{btn, anchor (local Vector3), idx}]
var _lines: Control
var _title: Label
var _sub: Label
var _right: VBoxContainer
var _tabs := {}
var _popup: PanelContainer
var _paint_row: HBoxContainer
var _drag_spin := false
var _yaw_speed := 0.22


func _ready() -> void:
	UITheme.fill(self)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var bg := ColorRect.new()
	bg.color = Color(UITheme.BG, 0.99)
	UITheme.fill(bg)
	add_child(bg)
	# A faint blueprint grid behind everything.
	var grid := Control.new()
	UITheme.fill(grid)
	grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	grid.draw.connect(func():
		var sz := grid.size
		for x in range(0, int(sz.x), 40):
			grid.draw_line(Vector2(x, 0), Vector2(x, sz.y), Color(0.3, 0.55, 1.0, 0.035))
		for y in range(0, int(sz.y), 40):
			grid.draw_line(Vector2(0, y), Vector2(sz.x, y), Color(0.3, 0.55, 1.0, 0.035)))
	add_child(grid)

	# ---- header
	var head := HBoxContainer.new()
	head.position = Vector2(36, 18)
	head.anchor_right = 1
	head.offset_left = 36
	head.offset_right = -36
	head.offset_top = 18
	head.add_theme_constant_override("separation", 12)
	add_child(head)
	var tcol := VBoxContainer.new()
	tcol.add_theme_constant_override("separation", 0)
	tcol.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(tcol)
	_title = UITheme.label("", 32, UITheme.ORANGE)
	tcol.add_child(_title)
	_sub = UITheme.label("", 14, UITheme.MUTED)
	tcol.add_child(_sub)
	head.add_child(UITheme.button("◀", func(): _flip(-1)))
	head.add_child(UITheme.button("▶", func(): _flip(1)))
	head.add_child(UITheme.button("Rename", _rename))
	head.add_child(UITheme.button("✕ Close", hide))

	# ---- the hull and its hardpoints
	_svc = SubViewportContainer.new()
	_svc.position = Vector2(20, 92)
	_svc.size = Vector2(PREVIEW)
	_svc.stretch = true
	_svc.mouse_filter = Control.MOUSE_FILTER_PASS
	_svc.gui_input.connect(_spin_input)
	add_child(_svc)
	_vp = SubViewport.new()
	_vp.size = PREVIEW
	_vp.own_world_3d = true
	_vp.transparent_bg = true
	_vp.msaa_3d = Viewport.MSAA_2X
	_svc.add_child(_vp)
	_cam = Camera3D.new()
	_cam.position = Vector3(0, 1.55, 3.6)
	_cam.fov = 38
	_vp.add_child(_cam)
	_cam.look_at(Vector3(0, -0.1, 0))
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-40, 30, 0)
	sun.light_energy = 1.6
	_vp.add_child(sun)
	var fill := DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(-20, 210, 0)
	fill.light_energy = 0.55
	fill.light_color = Color(0.5, 0.7, 1.0)
	_vp.add_child(fill)
	for r in [1.6, 1.25, 0.9]:
		var ring := MeshInstance3D.new()
		var tor := TorusMesh.new()
		tor.inner_radius = r - 0.008
		tor.outer_radius = r
		ring.mesh = tor
		ring.material_override = Models.glow(Color(0.3, 0.65, 1.0), 0.35 if r == 1.6 else 0.18)
		ring.position.y = -0.62
		_vp.add_child(ring)
	var disc := MeshInstance3D.new()
	var dm := CylinderMesh.new()
	dm.top_radius = 1.6
	dm.bottom_radius = 1.6
	dm.height = 0.005
	disc.mesh = dm
	disc.material_override = Models.glow(Color(0.2, 0.45, 0.9), 0.07)
	disc.position.y = -0.63
	_vp.add_child(disc)
	_spin = Node3D.new()
	_vp.add_child(_spin)
	_lines = Control.new()
	_lines.position = _svc.position
	_lines.size = _svc.size
	_lines.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lines.draw.connect(_draw_lines)
	add_child(_lines)
	_slots_layer = Control.new()
	_slots_layer.position = _svc.position
	_slots_layer.size = _svc.size
	_slots_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_slots_layer)

	# ---- paint swatches under the hull
	var pbox := HBoxContainer.new()
	pbox.position = Vector2(40, 92 + PREVIEW.y + 6)
	pbox.add_theme_constant_override("separation", 8)
	add_child(pbox)
	pbox.add_child(UITheme.label("PAINT", 14, UITheme.ORANGE))
	_paint_row = HBoxContainer.new()
	_paint_row.add_theme_constant_override("separation", 6)
	pbox.add_child(_paint_row)

	# ---- right column: pages
	var rp := PanelContainer.new()
	rp.add_theme_stylebox_override("panel", UITheme.box(Color(0.015, 0.02, 0.028, 0.9), Color(UITheme.LINE, 0.5), 0, 14))
	rp.anchor_left = 1
	rp.anchor_right = 1
	rp.anchor_bottom = 1
	rp.offset_left = -520
	rp.offset_right = -24
	rp.offset_top = 92
	rp.offset_bottom = -24
	add_child(rp)
	var rcol := VBoxContainer.new()
	rcol.add_theme_constant_override("separation", 10)
	rp.add_child(rcol)
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 18)
	rcol.add_child(tabs)
	for k in [["crew", "Crew"], ["tactics", "Tactics"], ["service", "Service record"]]:
		var b := UITheme.button(k[1], func():
			_page = k[0]
			_rebuild())
		b.flat = true
		tabs.add_child(b)
		_tabs[k[0]] = b
	var rule := ColorRect.new()
	rule.color = UITheme.LINE
	rule.custom_minimum_size = Vector2(0, 1)
	rcol.add_child(rule)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	rcol.add_child(scroll)
	_right = VBoxContainer.new()
	_right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_right.add_theme_constant_override("separation", 8)
	scroll.add_child(_right)

	_popup = PanelContainer.new()
	_popup.add_theme_stylebox_override("panel", UITheme.box(Color(0.02, 0.025, 0.035, 0.97), UITheme.ORANGE, 0, 12))
	_popup.visible = false
	add_child(_popup)

	Sfx.wire_buttons(self)
	Game.changed.connect(func():
		if visible:
			_rebuild())


func open(id: int) -> void:
	_id = id
	_popup.visible = false
	show()
	move_to_front()
	_rebuild()


func _my_ships() -> Array:
	return Game.armies.filter(func(a): return a.faction == Game.REPUBLIC and a.get("ship", "") != "")


func _flip(d: int) -> void:
	var list := _my_ships()
	if list.is_empty():
		return
	var i := list.find(_ship())
	_id = list[(i + d + list.size()) % list.size()].id
	_popup.visible = false
	_rebuild()


func _process(delta: float) -> void:
	if not visible:
		return
	if not _drag_spin:
		_spin.rotation.y += delta * _yaw_speed
	_place_slots()
	_lines.queue_redraw()


func _spin_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_drag_spin = event.pressed
		if event.pressed:
			_popup.visible = false
	elif event is InputEventMouseMotion and _drag_spin:
		_spin.rotation.y += event.relative.x * 0.01


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed("ui_cancel"):
		if _popup.visible:
			_popup.visible = false
		else:
			hide()
		get_viewport().set_input_as_handled()
	elif event is InputEventKey and event.pressed and not event.echo and not (get_viewport().gui_get_focus_owner() is LineEdit):
		if event.keycode == KEY_Q:
			_flip(-1)
		elif event.keycode == KEY_E:
			_flip(1)


func _ship() -> Dictionary:
	return Game.army_by_id(_id)


func _toast(text: String) -> void:
	if text != "":
		Game.message.emit(text)


func _rename() -> void:
	var a := _ship()
	_popup_at(Vector2(size.x - 560, 80), func(col: VBoxContainer):
		col.add_child(UITheme.label("RENAME SHIP", 14, UITheme.ORANGE))
		var e := LineEdit.new()
		e.text = a.name
		e.custom_minimum_size.x = 300
		col.add_child(e)
		var ok := func(_t = ""):
			Game.rename_ship(a, e.text)
			_popup.visible = false
		e.text_submitted.connect(ok)
		col.add_child(UITheme.button("Save name", ok))
		e.grab_focus.call_deferred())


# ================================================================ building

func _rebuild() -> void:
	var a := _ship()
	if a.is_empty():
		hide()
		return
	_title.text = String(a.name).to_upper()
	var where := "In hyperspace" if Game.in_transit(a) else "At %s" % Game.planets[a.planet].name if Game.planets.has(a.planet) else "Deep space"
	var cls: String = Game.HULLS[a.ship].name if Game.HULLS.has(a.ship) else {"mixoo": "Republic frigate", "frigate": "Republic frigate", "venator": "Venator Star Destroyer"}.get(a.ship, a.ship)
	var hull := int(100.0 * float(a.get("hull", SpaceStats.max_hull(a))) / SpaceStats.max_hull(a))
	_sub.text = "%s  ·  %s  ·  Hull %d%%  ·  %s  ·  %s" % [cls, where, hull, Game.ship_rep_name(a), "Shipyard here: modules fit instantly" if Game.at_shipyard(a) else "No shipyard here: order parts by courier"]
	for k in _tabs:
		UITheme.tab_style(_tabs[k], k == _page)
	_update_model(a)
	_build_slots(a)
	_build_paints(a)
	for c in _right.get_children():
		c.queue_free()
	match _page:
		"crew":
			_crew_page(a)
		"tactics":
			_tactics_page(a)
		_:
			_service_page(a)


func _section(text: String, extra := "") -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	_right.add_child(row)
	row.add_child(UITheme.label(text, 16, UITheme.ORANGE))
	if extra != "":
		var e := UITheme.label(extra, 13, UITheme.MUTED)
		e.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		e.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		row.add_child(e)


func _bar(frac: float, col: Color, h := 8.0) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(0, h)
	c.draw.connect(func():
		c.draw_rect(Rect2(Vector2.ZERO, c.size), Color(0, 0, 0, 0.6))
		c.draw_rect(Rect2(Vector2.ZERO, Vector2(c.size.x * clampf(frac, 0, 1), c.size.y)), col)
		c.draw_rect(Rect2(Vector2.ZERO, c.size), Color(UITheme.LINE, 0.4), false, 1.0))
	return c


# ---- crew page

func _crew_page(a: Dictionary) -> void:
	var cap: int = Game.ship_capacity(a)
	var n: int = Game.army_size(a)
	_section("ABOARD", "%d / %d berths" % [n, cap])
	_right.add_child(_bar(float(n) / maxf(1.0, cap), UITheme.ORANGE, 6))
	var others := []
	if not Game.in_transit(a) and Game.planets.has(a.planet):
		others = Game.armies_at(a.planet, Game.REPUBLIC).filter(func(o): return o != a and not Game.in_transit(o))
	if a.squads.is_empty():
		_right.add_child(UITheme.label("Nobody aboard. Take a detachment aboard from another ship or the garrison below.", 13, UITheme.MUTED, true))
	for sq in a.squads:
		_right.add_child(_squad_card(a, sq, others, true))
	if not others.is_empty():
		var any := false
		for o in others:
			for sq in o.squads:
				if not any:
					_section("ALSO AT %s" % Game.planets[a.planet].name.to_upper(), "take them aboard")
					any = true
				_right.add_child(_squad_card(o, sq, [a], false))
	var bay: Dictionary = a.get("medbay", {})
	if Game.ship_has(a, "medbay"):
		_section("MED BAY")
		var t: Dictionary = Game.trooper_by_uid(bay.get("uid", -1)) if not bay.is_empty() else {}
		_right.add_child(UITheme.label("Treating %s · back on their feet in %s" % [t.get("name", "?"), GS.duration_text(float(bay.ready_at) - GS._now())] if not t.is_empty() else "No wounded aboard. The med bay patches people up one at a time, an hour each.", 13, UITheme.TEXT, true))


func _squad_card(owner: Dictionary, sq: Dictionary, targets: Array, aboard: bool) -> Control:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UITheme.box(Color(0.03, 0.04, 0.05, 0.85), Color(UITheme.ORANGE, 0.45) if aboard else Color(UITheme.LINE, 0.3), 0, 10))
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	panel.add_child(col)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	col.add_child(head)
	var hurt: int = sq.troopers.filter(func(t): return t.get("wounded", false)).size()
	var nm := UITheme.label(sq.name.to_upper(), 15, UITheme.TEXT)
	nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nm.clip_text = true
	head.add_child(nm)
	var stat := "%d troopers" % sq.troopers.size()
	if hurt > 0:
		stat += " · %d wounded" % hurt
	if not aboard:
		stat += " · on %s" % owner.name
	head.add_child(UITheme.label(stat, 12, UITheme.ACCENT if hurt > 0 else UITheme.MUTED))
	# Dog tags: one chip per trooper, portrait + rank + name.
	var flow := HFlowContainer.new()
	flow.add_theme_constant_override("h_separation", 6)
	flow.add_theme_constant_override("v_separation", 6)
	col.add_child(flow)
	for t in sq.troopers:
		flow.add_child(_tag(t))
	var acts := HFlowContainer.new()
	acts.add_theme_constant_override("h_separation", 6)
	col.add_child(acts)
	for o in targets:
		var label := ("Move to %s" % o.name) if aboard else "Take aboard"
		var bt := UITheme.button(label, func(): _toast(Game.move_squad(owner, sq, o)))
		bt.add_theme_font_size_override("font_size", 13)
		acts.add_child(bt)
	return panel


func _tag(t: Dictionary) -> Control:
	var chip := PanelContainer.new()
	chip.add_theme_stylebox_override("panel", UITheme.box(Color(0, 0, 0, 0.55), Color(UITheme.ACCENT, 0.7) if t.get("wounded", false) else Color(UITheme.LINE, 0.35), 0, 3))
	chip.tooltip_text = "%s%s" % [t.name, "  (wounded)" if t.get("wounded", false) else ""]
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 5)
	chip.add_child(row)
	var pic := TextureRect.new()
	pic.texture = Portraits.of(t)
	pic.custom_minimum_size = Vector2(26, 26)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	if t.get("wounded", false):
		pic.modulate = Color(1, 0.55, 0.55)
	row.add_child(pic)
	var r := Ranks.info(t.get("rank", "private"))
	if t.get("rank", "private") != "private":
		row.add_child(UITheme.label(r.short, 11, Color(r.c)))
	row.add_child(UITheme.label(String(t.name), 12, UITheme.TEXT))
	return chip


# ---- tactics page

func _tactics_page(a: Dictionary) -> void:
	var lvl: int = Game.ship_rep_level(a)
	_section("ABILITIES", "%s · fired from the space battle map" % Game.ship_rep_name(a))
	for ab in Galaxy.abilities_of(a.ship):
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		_right.add_child(row)
		var ib := IconButton.new(ab.icon, ab.about, 52)
		ib.locked = ab.lvl > lvl
		ib.mouse_filter = Control.MOUSE_FILTER_PASS
		row.add_child(ib)
		var txt := VBoxContainer.new()
		txt.add_theme_constant_override("separation", 0)
		txt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(txt)
		txt.add_child(UITheme.label(ab.name, 15, UITheme.TEXT if ab.lvl <= lvl else UITheme.MUTED))
		txt.add_child(UITheme.label(ab.about, 12, UITheme.MUTED, true))
		var cd := "Cooldown %s" % GS.duration_text(ab.cd)
		txt.add_child(UITheme.label(cd if ab.lvl <= lvl else "Unlocks at %s (%d reputation)" % [Game.REP_NAMES[ab.lvl], Game.REP_LEVELS[ab.lvl]], 11, UITheme.GOLD if ab.lvl > lvl else Color("6fd36f")))
	if Galaxy.abilities_of(a.ship).is_empty():
		_right.add_child(UITheme.label("This hull has no special abilities.", 13, UITheme.MUTED))
	if SC.is_carrier(a.ship):
		_flight_deck(a)
	_section("DOCTRINE", "how the captain picks targets")
	var drow := HFlowContainer.new()
	drow.add_theme_constant_override("h_separation", 6)
	drow.add_theme_constant_override("v_separation", 6)
	_right.add_child(drow)
	var cur: String = a.get("doctrine", "nearest")
	for k in Galaxy.DOCTRINES:
		var d: Dictionary = Galaxy.DOCTRINES[k]
		var ib := IconButton.new(d.icon, "%s\n%s" % [d.name, d.about], 52)
		ib.active = k == cur
		ib.accent = UITheme.GOLD
		ib.pressed.connect(func(): Game.set_doctrine(a, k))
		drow.add_child(ib)
	var dd: Dictionary = Galaxy.DOCTRINES.get(cur, Galaxy.DOCTRINES.nearest)
	_right.add_child(UITheme.label("%s: %s" % [dd.name, dd.about], 13, UITheme.TEXT, true))
	if a.get("fleet", -1) != -1 and Game.fleets.has(str(a.fleet)):
		_section("FLEET FORMATION", Game.fleet_name(a))
		var frow := HFlowContainer.new()
		frow.add_theme_constant_override("h_separation", 6)
		_right.add_child(frow)
		var icons := {"line": "move", "wedge": "formation", "column": "retreat", "wall": "shields", "ring": "station"}
		var fcur: String = Game.fleets[str(a.fleet)].get("formation", "line")
		for k in Galaxy.FORMATIONS:
			var ib := IconButton.new(icons[k], "%s\n%s" % [Galaxy.FORMATIONS[k].name, Galaxy.FORMATIONS[k].about], 52)
			ib.active = k == fcur
			ib.pressed.connect(func():
				Game.set_fleet_formation(a, k)
				_rebuild())
			frow.add_child(ib)
		_right.add_child(UITheme.label("The fleet opens every space battle in this formation.", 12, UITheme.MUTED, true))


## What this carrier can put in the air (v0.23).
func _flight_deck(a: Dictionary) -> void:
	var car: Dictionary = SC.CARRIERS[a.ship]
	_wing_section(a, car)
	var bays: int = int(car.bays) + (1 if Game.ship_has(a, "flight_deck") else 0)
	_section("FLIGHT DECK", "%d bays · readied in battle for supplies" % bays)
	var row := HFlowContainer.new()
	row.add_theme_constant_override("h_separation", 8)
	row.add_theme_constant_override("v_separation", 6)
	_right.add_child(row)
	for k in car.types:
		var sq: Dictionary = SC.SQUADRONS[k]
		var st: Dictionary = SC.SHIPS[k]
		var locked: bool = sq.has("needs") and not Game.ship_has(a, sq.needs)
		var bt := ShipButton.new(String(k), "", 84)
		bt.caption = "LOCKED" if locked else "%d SUP" % int(sq.supplies)
		bt.locked = locked
		bt.accent = UITheme.GOLD
		bt.tooltip_text = "%s  ·  %s\n%s\n%d craft  ·  %d supplies  ·  on the deck for %s%s" % [st.name, sq.role, sq.about, int(st.craft), int(sq.supplies),
			GS.duration_text(float(sq.prep)), ("\nNeeds the %s module." % Galaxy.module_name(sq.needs)) if locked else ""]
		row.add_child(bt)
	_right.add_child(UITheme.label("Pick a squadron in battle: the deck crews ready it, then it launches as one group you command. Lost craft are gone for good; a squadron that docks is repaired and topped up for supplies.", 12, UITheme.MUTED, true))
	var brow := HBoxContainer.new()
	brow.add_theme_constant_override("separation", 10)
	_right.add_child(brow)
	var bb := UITheme.button("AUTO budget: %d supplies a battle" % Game.space.auto_budget(), func():
		var i := SC.AUTO_BUDGETS.find(Game.space.auto_budget())
		Game.eco.sq_budget = SC.AUTO_BUDGETS[(i + 1) % SC.AUTO_BUDGETS.size()]
		Game.queue_save()
		_rebuild())
	bb.tooltip_text = "How many supplies AUTO (and your captains while you're away) may spend on squadrons in one battle. Click to change: 0, 30, 60 or 120."
	brow.add_child(bb)


## The ship's own squadron (Casper, v0.23.1): it launches free at the start
## of every battle, keeps its name and rank, and can be flown by your own
## Pilot clones (optional).
func _wing_section(a: Dictionary, car: Dictionary) -> void:
	var w: Dictionary = Game.wing_of(a)
	if w.is_empty():
		return
	var xp := int(w.get("xp", 0))
	var lvl: int = SC.wing_level(xp)
	_section("DEDICATED SQUADRON", "launches free at the start of every battle")
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 10)
	_right.add_child(head)
	var nm := UITheme.label(SC.wing_title(w).to_upper(), 20, UITheme.GOLD)
	nm.clip_text = true
	nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(nm)
	head.add_child(UITheme.label("%s %s" % ["★".repeat(lvl) + "☆".repeat(SC.WING_RANKS.size() - 1 - lvl), SC.WING_RANKS[lvl][1]], 15, UITheme.GOLD))
	var rb := UITheme.button("Rename", func(): _rename_wing(a))
	rb.add_theme_font_size_override("font_size", 12)
	head.add_child(rb)
	if lvl < SC.WING_RANKS.size() - 1:
		var lo: int = SC.WING_RANKS[lvl][0]
		var hi: int = SC.WING_RANKS[lvl + 1][0]
		_right.add_child(_bar(float(xp - lo) / float(hi - lo), UITheme.GOLD, 6))
	var flying: Array = Game.wing_pilots(a, true)
	var seats: int = Game.wing_seats(a)
	var boost: float = (1.0 + SC.WING_RANK_BONUS * lvl) * (1.0 + SC.WING_PILOTS * minf(1.0, float(flying.size()) / float(maxi(1, seats)))) - 1.0
	_right.add_child(UITheme.label("%d battle%s  ·  %d kill%s  ·  +%d%% firepower and toughness%s" % [int(w.get("battles", 0)), "" if int(w.get("battles", 0)) == 1 else "s",
		int(w.get("kills", 0)), "" if int(w.get("kills", 0)) == 1 else "s", int(round(boost * 100.0)),
		("  ·  %d XP to %s" % [int(SC.WING_RANKS[lvl + 1][0]) - xp, SC.WING_RANKS[lvl + 1][1]]) if lvl < SC.WING_RANKS.size() - 1 else ""], 12, UITheme.TEXT, true))
	# What it flies.
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	_right.add_child(row)
	for k in car.types:
		var sq: Dictionary = SC.SQUADRONS[k]
		var locked: bool = sq.has("needs") and not Game.ship_has(a, sq.needs)
		var bt := ShipButton.new(String(k), "", 62)
		bt.caption = "LOCKED" if locked else sq.short
		bt.locked = locked
		bt.active = k == w.kind
		bt.accent = UITheme.GOLD
		bt.tooltip_text = "%s fly %ss: %s%s" % [w.name, sq.short, sq.about, ("\nNeeds the %s module." % Galaxy.module_name(sq.needs)) if locked else ""]
		bt.pressed.connect(func(): _toast(Game.set_wing_kind(a, String(k))))
		row.add_child(bt)
	# Who flies it.
	var assigned: Array = Game.wing_pilots(a)
	_right.add_child(UITheme.label("PILOTS  %d / %d   (optional)" % [assigned.size(), seats], 13, UITheme.ORANGE))
	var flow := HFlowContainer.new()
	flow.add_theme_constant_override("h_separation", 6)
	flow.add_theme_constant_override("v_separation", 6)
	_right.add_child(flow)
	for t in assigned:
		var chip := _tag(t)
		chip.mouse_filter = Control.MOUSE_FILTER_STOP
		chip.tooltip_text = "%s flies with %s%s. Click to stand him down." % [t.name, w.name, " (wounded: grounded until he's patched up)" if t.get("wounded", false) else ""]
		chip.gui_input.connect(func(ev: InputEvent):
			if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
				Game.unassign_pilot(a, int(t.uid)))
		flow.add_child(chip)
	var spare: Array = Game.pilot_candidates(a)
	if assigned.size() < seats:
		for t in spare:
			var ab := UITheme.button("+ %s" % t.name, func(): _toast(Game.assign_pilot(a, int(t.uid))))
			ab.add_theme_font_size_override("font_size", 12)
			ab.tooltip_text = "Assign %s to %s." % [t.name, w.name]
			flow.add_child(ab)
	var note := "Each pilot aboard makes the squadron hit harder and last longer (up to +%d%% with every cockpit filled), and earns XP for flying. The ground rule applies: a pilot who is shot down is wounded the first time, and can be killed after that." % int(SC.WING_PILOTS * 100.0)
	if assigned.is_empty() and spare.is_empty():
		note = "Optional: clones with the Pilot role in your tracker can fly with this squadron while they are aboard this ship. " + note
	_right.add_child(UITheme.label(note, 12, UITheme.MUTED, true))


func _rename_wing(a: Dictionary) -> void:
	var w: Dictionary = Game.wing_of(a)
	_popup_at(Vector2(size.x - 560, 200), func(col: VBoxContainer):
		col.add_child(UITheme.label("RENAME SQUADRON", 14, UITheme.ORANGE))
		var e := LineEdit.new()
		e.text = w.name
		e.custom_minimum_size.x = 300
		col.add_child(e)
		var ce := LineEdit.new()
		if w.has("callsign"):
			col.add_child(UITheme.label("CALLSIGN", 14, UITheme.ORANGE))
			ce.text = w.callsign
			ce.custom_minimum_size.x = 300
			col.add_child(ce)
		else:
			col.add_child(UITheme.label("A squadron that makes Ace earns a callsign.", 12, UITheme.MUTED))
		var ok := func(_t = ""):
			Game.rename_wing(a, e.text, ce.text)
			_popup.visible = false
		e.text_submitted.connect(ok)
		ce.text_submitted.connect(ok)
		col.add_child(UITheme.button("Save name", ok))
		e.grab_focus.call_deferred())


# ---- service page

func _service_page(a: Dictionary) -> void:
	var lvl: int = Game.ship_rep_level(a)
	var rep := int(a.get("rep", 0))
	_section("REPUTATION", "%d points" % rep)
	var stars := HBoxContainer.new()
	stars.add_theme_constant_override("separation", 6)
	_right.add_child(stars)
	stars.add_child(UITheme.label("★".repeat(lvl) + "☆".repeat(4 - lvl), 22, UITheme.GOLD))
	stars.add_child(UITheme.label(Game.ship_rep_name(a).to_upper(), 20, UITheme.GOLD))
	if lvl < Game.REP_LEVELS.size() - 1:
		var lo: int = Game.REP_LEVELS[lvl]
		var hi: int = Game.REP_LEVELS[lvl + 1]
		_right.add_child(_bar(float(rep - lo) / float(hi - lo), UITheme.GOLD, 8))
		_right.add_child(UITheme.label("%d more to %s. Win space battles to earn it (3 a battle, 2 against pirates)." % [hi - rep, Game.REP_NAMES[lvl + 1]], 12, UITheme.MUTED, true))
	for i in range(1, Game.REP_NAMES.size()):
		var got := lvl >= i
		var perks := ["+%d%% firepower" % (15 * i)]
		for ab in Galaxy.abilities_of(a.ship):
			if ab.lvl == i:
				perks.append("unlocks %s" % ab.name)
		if i == 3:
			perks.append("lone enemy ships flee")
		if i == 1:
			perks.append("pirates come less often")
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		_right.add_child(row)
		var tag := UITheme.label(("✔ " if got else "") + Game.REP_NAMES[i].to_upper(), 14, UITheme.GOLD if got else UITheme.MUTED)
		tag.custom_minimum_size.x = 120
		row.add_child(tag)
		var pl := UITheme.label(", ".join(perks), 13, UITheme.TEXT if got else UITheme.MUTED, true)
		pl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(pl)
	_section("RECORD")
	var awards := int(a.get("awards", 0))
	if awards > 0:
		_right.add_child(UITheme.label("★ Ship of the battle x%d" % awards, 14, UITheme.GOLD))
	_right.add_child(UITheme.label("Hull %d / %d  ·  %d module slots  ·  %d berths" % [int(a.get("hull", SpaceStats.max_hull(a))), int(SpaceStats.max_hull(a)), Game.module_slots(a), Game.ship_capacity(a)], 13, UITheme.TEXT, true))
	if a.get("fleet", -1) != -1:
		_right.add_child(UITheme.label("Sails with %s." % Game.fleet_name(a), 13, UITheme.TEXT))
	_section("REPAIRS")
	var fix: String = Game.repair_line(a)
	_right.add_child(UITheme.label("⚒ " + fix if fix != "" else "Hull whole. Nothing to repair.", 13, UITheme.GOLD if fix != "" else UITheme.TEXT, true))
	if Game.big_docks(a.planet) and not Game.in_transit(a) and not a.has("repair") and Game.hull_missing(a) >= 0.005:
		var q: Dictionary = Game.repair_quote(a)
		var rb := UITheme.button("Repair here  ·  %d credits  ·  %s" % [int(q.cost), GS.duration_text(float(q.seconds))], func():
			_toast(Game.buy_repair(a))
			_rebuild())
		rb.disabled = Game.credits[Game.REPUBLIC] < int(q.cost)
		rb.set_meta("help", "The outpost's yard makes the hull whole again. She has to stay docked until it's done.")
		_right.add_child(rb)
		var qr: Dictionary = Game.repair_quote(a, true)
		var rush := UITheme.button("Rush job  ·  %d credits  ·  %s" % [int(qr.cost), GS.duration_text(float(qr.seconds))], func():
			_toast(Game.buy_repair(a, true))
			_rebuild())
		rush.disabled = Game.credits[Game.REPUBLIC] < int(qr.cost)
		rush.set_meta("help", "Double the price, half the time: the yard puts every crew on her.")
		_right.add_child(rush)
	_right.add_child(UITheme.label("Your own Republic Docks and Ship Factories repair ships for free. Large trade outposts (%s) repair any ship for credits, or twice as fast for double. Over a world of yours without a dock the crew can only patch her up to half a hull." % Game.big_dock_names(), 12, UITheme.MUTED, true))


func _build_paints(a: Dictionary) -> void:
	for c in _paint_row.get_children():
		c.queue_free()
	for k in Game.PAINTS:
		var p: Dictionary = Game.PAINTS[k]
		var b := Button.new()
		b.custom_minimum_size = Vector2(30, 30)
		b.tooltip_text = p.name
		var sw := Color(p.col, 1.0) if k != "" else Color("9aa0a8")
		var on: bool = a.get("paint", "") == k
		b.add_theme_stylebox_override("normal", UITheme.box(sw, UITheme.ORANGE if on else UITheme.LINE, 0, 2))
		b.add_theme_stylebox_override("hover", UITheme.box(sw.lightened(0.2), UITheme.ORANGE, 0, 2))
		b.pressed.connect(func(): Game.paint_ship(a, k))
		_paint_row.add_child(b)
	_paint_row.add_child(UITheme.label(Game.PAINTS[a.get("paint", "")].name, 13, UITheme.MUTED))


# ================================================================ hardpoints

## Where the hardpoint markers sit on the hull (fractions of the model's
## bounding box) and where their buttons go on screen (fractions of the view).
const HARDPOINTS := [
	[Vector3(0.0, 0.5, 0.35), Vector2(0.10, 0.16)],
	[Vector3(0.0, 0.3, -0.4), Vector2(0.90, 0.16)],
	[Vector3(-0.45, 0.0, 0.0), Vector2(0.06, 0.62)],
	[Vector3(0.45, 0.0, 0.0), Vector2(0.94, 0.62)],
	[Vector3(0.0, -0.3, 0.1), Vector2(0.50, 0.93)],
]


func _build_slots(a: Dictionary) -> void:
	for c in _slots_layer.get_children():
		c.queue_free()
	_slot_btns.clear()
	var mods: Array = a.get("modules", [])
	var orders: Array = a.get("orders", [])
	var n: int = Game.module_slots(a)
	for i in n:
		var hp: Array = HARDPOINTS[i % HARDPOINTS.size()]
		var holder := VBoxContainer.new()
		holder.add_theme_constant_override("separation", 2)
		holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_slots_layer.add_child(holder)
		var bt: IconButton
		var cap := ""
		if i < mods.size():
			bt = IconButton.new(mods[i], Galaxy.module_name(mods[i]), SLOT)
			bt.active = true
			bt.accent = Color("c8643c") if Galaxy.MODULES.get(mods[i], {}).get("dark", false) else UITheme.ORANGE
			cap = Galaxy.module_name(mods[i])
		elif i < mods.size() + orders.size():
			var o: Dictionary = orders[i - mods.size()]
			bt = IconButton.new(o.id, "On its way", SLOT)
			bt.cooldown = 0.6
			bt.cooldown_text = _short(float(o.ready_at) - GS._now())
			cap = "Courier: " + Galaxy.module_name(o.id)
		else:
			bt = IconButton.new("empty", "Empty hardpoint: click to fit a module", SLOT)
			cap = "Empty"
		bt.pressed.connect(_slot_menu.bind(i, bt))
		bt.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		holder.add_child(bt)
		var l := UITheme.label(cap.to_upper(), 11, UITheme.TEXT if i < mods.size() else UITheme.MUTED)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.custom_minimum_size.x = 110
		holder.add_child(l)
		holder.set_meta("frac", hp[1])
		_slot_btns.append({"holder": holder, "btn": bt, "anchor": hp[0], "idx": i})


func _short(sec: float) -> String:
	sec = maxf(0.0, sec)
	if sec >= 3600.0:
		return "%dh%02d" % [int(sec / 3600.0), int(fmod(sec, 3600.0) / 60.0)]
	return "%dm" % maxi(1, int(sec / 60.0))


func _place_slots() -> void:
	for e in _slot_btns:
		var h: Control = e.holder
		var f: Vector2 = h.get_meta("frac")
		h.position = f * _slots_layer.size - Vector2(55, SLOT * 0.5)


## The hardpoint's spot on the turning hull, in screen space.
func _anchor_screen(e: Dictionary) -> Vector2:
	if _model == null:
		return _slots_layer.size * 0.5
	var bx: AABB = _model.get_meta("box", AABB(Vector3(-1, -0.3, -1), Vector3(2, 0.6, 2)))
	var local: Vector3 = bx.get_center() + bx.size * e.anchor
	var world := _spin.global_transform * (_model.transform * local)
	return _cam.unproject_position(world)


func _draw_lines() -> void:
	for e in _slot_btns:
		var h: Control = e.holder
		var from := h.position + Vector2(55, SLOT * 0.5)
		var to := _anchor_screen(e)
		var col := Color(UITheme.ORANGE, 0.55) if e.btn.active else Color(0.4, 0.7, 1.0, 0.35)
		var mid := Vector2(from.x, to.y) if absf(from.y - to.y) > 40.0 else (from + to) * 0.5
		_lines.draw_line(from, mid, col, 1.0)
		_lines.draw_line(mid, to, col, 1.0)
		_lines.draw_circle(to, 3.5, col)
		_lines.draw_arc(to, 7.0 + sin(Time.get_ticks_msec() / 300.0) * 1.5, 0, TAU, 16, Color(col, col.a * 0.6), 1.0)


func _slot_menu(i: int, bt: Control) -> void:
	var a := _ship()
	var mods: Array = a.get("modules", [])
	var orders: Array = a.get("orders", [])
	var at := bt.get_global_rect().position + Vector2(bt.size.x + 10, 0)
	_popup_at(at, func(col: VBoxContainer):
		if i < mods.size():
			var id: String = mods[i]
			var m: Dictionary = Galaxy.MODULES[id]
			col.add_child(UITheme.label(m.name.to_upper(), 16, UITheme.ORANGE))
			var ab := UITheme.label(m.about, 13, UITheme.TEXT, true)
			ab.custom_minimum_size.x = 300
			col.add_child(ab)
			if id == "medbay":
				var bay: Dictionary = a.get("medbay", {})
				col.add_child(UITheme.label("Treating someone now." if not bay.is_empty() else "Idle: nobody wounded aboard.", 12, UITheme.MUTED))
			col.add_child(UITheme.button("Strip it out (no refund)", func():
				Game.remove_module(a, id)
				_popup.visible = false))
			return
		if i < mods.size() + orders.size():
			var o: Dictionary = orders[i - mods.size()]
			col.add_child(UITheme.label("COURIER INBOUND", 16, UITheme.ORANGE))
			col.add_child(UITheme.label("%s arrives in %s." % [Galaxy.module_name(o.id), GS.duration_text(float(o.ready_at) - GS._now())], 13, UITheme.TEXT, true))
			return
		col.add_child(UITheme.label("FIT A MODULE", 16, UITheme.ORANGE))
		var yard: bool = Game.at_shipyard(a)
		var dark_here: bool = a.planet in Galaxy.DARK_MARKETS and not Game.in_transit(a)
		col.add_child(UITheme.label("Shipyard here: fit it now." if yard else "No shipyard here: order it, a courier brings it in 2 hours.", 12, UITheme.MUTED, true))
		for id in Galaxy.MODULES:
			var m: Dictionary = Galaxy.MODULES[id]
			if Game.ship_has(a, id) or orders.any(func(o): return o.id == id):
				continue
			if m.get("carrier", false) and not SC.is_carrier(a.ship):
				continue
			var dark: bool = m.get("dark", false)
			if dark and not dark_here:
				continue
			var row := HBoxContainer.new()
			row.add_theme_constant_override("separation", 8)
			col.add_child(row)
			var ib := IconButton.new(id, m.about, 40)
			ib.accent = Color("c8643c") if dark else UITheme.ORANGE
			ib.mouse_filter = Control.MOUSE_FILTER_IGNORE
			ib.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
			row.add_child(ib)
			var txt := VBoxContainer.new()
			txt.add_theme_constant_override("separation", 0)
			txt.custom_minimum_size.x = 250
			txt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			row.add_child(txt)
			txt.add_child(UITheme.label(("☠ " if dark else "") + m.name, 14, Color("e08a5c") if dark else UITheme.TEXT))
			txt.add_child(UITheme.label(m.about, 11, UITheme.MUTED, true))
			var need: Dictionary = Game.module_needs(id)
			var need_txt := "%d supplies" % need.supplies
			if need.part != "":
				var have: int = Game.econ.parts_of(need.part)
				need_txt += "  ·  1 %s (%s)" % [Game.econ.PARTS[need.part].name, "have %d" % have if have > 0 else "buy in Logistics"]
			txt.add_child(UITheme.label(need_txt, 11, UITheme.GOLD if need.part == "" or Game.econ.parts_of(need.part) > 0 else UITheme.ACCENT, true))
			var credits: int = Game.credits[Game.REPUBLIC]
			if yard or dark:
				var fb := UITheme.button("Fit · %d" % m.cost, func():
					_toast(Game.install_module(a, id))
					_popup.visible = false)
				fb.disabled = credits < m.cost
				fb.size_flags_vertical = Control.SIZE_SHRINK_CENTER
				row.add_child(fb)
			else:
				var cost := int(m.cost * Game.ORDER_MARKUP)
				var ob := UITheme.button("Order · %d" % cost, func():
					_toast(Game.order_module(a, id))
					_popup.visible = false)
				ob.disabled = credits < cost
				ob.size_flags_vertical = Control.SIZE_SHRINK_CENTER
				row.add_child(ob)
		if not dark_here:
			col.add_child(UITheme.label("☠ Dark-market gear (stealth, cloaks) is only sold at Florrum Market and the Rodian Trade Post.", 11, Color("c8643c"), true)))


func _popup_at(at: Vector2, fill: Callable) -> void:
	for c in _popup.get_children():
		c.queue_free()
	# A scroll box so a long list (the module list) never runs off screen.
	var sc := ScrollContainer.new()
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_popup.add_child(sc)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	col.custom_minimum_size.x = 420
	sc.add_child(col)
	fill.call(col)
	_popup.visible = true
	await get_tree().process_frame
	var max_h := size.y - 60.0
	sc.custom_minimum_size = Vector2(440, minf(col.get_combined_minimum_size().y, max_h))
	_popup.reset_size()
	await get_tree().process_frame
	_popup.reset_size()
	_popup.position = at.clamp(Vector2(8, 8), (size - _popup.size - Vector2(8, 8)).max(Vector2(8, 8)))
	_popup.move_to_front()


# ================================================================ model

func _update_model(a: Dictionary) -> void:
	var kind: String = a.get("ship", "")
	var paint: String = a.get("paint", "")
	if kind == _model_kind and paint == _model_paint and _model != null:
		return
	for c in _spin.get_children():
		c.queue_free()
	_model = null
	_model_kind = kind
	_model_paint = paint
	var paths: Array = HoloMap.SHIP_MODELS.get(kind if kind != "frigate" else "mixoo", [])
	var m := Models.load_model(paths)
	if m == null:
		return
	var bx := Models.bounds(m, Transform3D.IDENTITY)
	var longest: float = maxf(bx.size.x, maxf(bx.size.y, bx.size.z))
	if longest > 0.0:
		m.scale = Vector3.ONE * (2.6 / longest)
		m.position = -bx.get_center() * m.scale.x
	m.set_meta("box", bx)
	_spin.add_child(m)
	_model = m
	if paint != "":
		var over := StandardMaterial3D.new()
		over.albedo_color = Game.PAINTS[paint].col
		over.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		for mi in m.find_children("*", "MeshInstance3D", true, false):
			mi.material_overlay = over
