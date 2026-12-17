extends Control

const GS := preload("res://scripts/game_state.gd")   # for its static helpers
## The Army screen, opened from the command room. Two tabs, like the clone
## army tracker:
##  ORDER OF BATTLE: every ship and garrison, its detachments, who leads them,
##                   and who's still on the way in through the docks.
##  ARMOURY:         a headshot card for every clone you have in the game.

const CARD := Vector2(150, 222)
const SHIP_CARD := Vector2(300, 330)

signal ship_requested(id: int)
signal armoury_requested

var _tab := "oob"
var _tabs := {}
var _body: ScrollContainer
var _count: Label


func _ready() -> void:
	UITheme.fill(self)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var bg := ColorRect.new()
	bg.color = Color(UITheme.BG, 0.985)
	UITheme.fill(bg)
	add_child(bg)

	var root := VBoxContainer.new()
	UITheme.fill(root)
	root.offset_left = 48
	root.offset_right = -48
	root.offset_top = 28
	root.offset_bottom = -28
	root.add_theme_constant_override("separation", 14)
	add_child(root)

	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 26)
	root.add_child(head)
	head.add_child(UITheme.label("ARMY", 34, UITheme.ORANGE))
	for k in [["oob", "Order of battle"], ["ships", "Ships"], ["armoury", "Armoury"], ["promos", "Promotions"]]:
		var b := UITheme.button(k[1], _select.bind(k[0]))
		b.flat = true
		head.add_child(b)
		_tabs[k[0]] = b
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(gap)
	_count = UITheme.label("", 15, UITheme.MUTED)
	head.add_child(_count)
	head.add_child(UITheme.button("✕ Close", close))

	var rule := ColorRect.new()
	rule.color = UITheme.LINE
	rule.custom_minimum_size = Vector2(0, 1)
	root.add_child(rule)

	_body = ScrollContainer.new()
	_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root.add_child(_body)
	root.add_child(UITheme.label("ESC  BACK", 13, UITheme.MUTED))
	Game.changed.connect(func():
		if visible:
			_rebuild())


func open(tab: String = "") -> void:
	if tab != "":
		_tab = tab
	show()
	_rebuild()


func close() -> void:
	hide()


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel"):
		close()
		get_viewport().set_input_as_handled()


func _select(tab: String) -> void:
	if tab == "armoury":
		armoury_requested.emit()   # the Armoury is its own big menu now
		return
	_tab = tab
	_rebuild()


func _rebuild() -> void:
	for k in _tabs:
		var on: bool = k == _tab
		_tabs[k].add_theme_color_override("font_color", UITheme.ORANGE if on else UITheme.MUTED)
		_tabs[k].add_theme_stylebox_override("normal", UITheme.hot_box(Color(UITheme.ORANGE, 0.1), 8) if on else StyleBoxEmpty.new())
	for c in _body.get_children():
		c.queue_free()
	var troopers := _all_troopers()
	_count.text = "%d clones in the field · %d inbound" % [troopers.size(), _inbound_count()]
	if _tab == "oob":
		_body.add_child(_order_of_battle())
	elif _tab == "promos":
		_body.add_child(_promotions())
	elif _tab == "ships":
		_body.add_child(_ships())
	else:
		_body.add_child(_armoury(troopers))


# ================================================================ data

func _republic_armies() -> Array:
	return Game.armies.filter(func(a): return a.faction == Game.REPUBLIC)


func _all_troopers() -> Array:
	var out := []
	for a in _republic_armies():
		for sq in a.squads:
			for t in sq.troopers:
				if t.get("hero", false):
					continue   # the Armoury is for clones: you and the Jedi stay out
				out.append({"t": t, "squad": sq.name, "army": a.name})
	out.sort_custom(func(x, y):
		var rx := Game.rank_order(x.t.rank)
		var ry := Game.rank_order(y.t.rank)
		return rx < ry if rx != ry else String(x.t.name) < String(y.t.name))
	return out


func _inbound_count() -> int:
	var n := Game.arrivals.size()
	for p in Game.planets.values():
		for s in p.get("slots", []):
			if s.kind == "dock" and s.has("current"):
				n += 1
	return n


## The detachment's leader: the highest rank in it.
static func commanding_officer(sq: Dictionary) -> Dictionary:
	var best := {}
	for t in sq.troopers:
		if t.get("hero", false) and t.get("look", "") == "officer":
			return t   # wherever you are, you're in charge
		if best.is_empty() or Ranks.order(t.rank) < Ranks.order(best.rank):
			best = t
	return best


func _where(a: Dictionary) -> String:
	if Game.in_transit(a):
		var dest: String = a.path[a.path.size() - 1]
		return "En route to %s · %s" % [Game.planets[dest].name, GS.duration_text(Game.eta_seconds(a))]
	if Game.planets.has(a.get("planet", "")):
		return "At %s" % Game.planets[a.planet].name
	return "Deep space"


# ================================================================ order of battle

func _order_of_battle() -> Control:
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 12)
	for a in _republic_armies():
		col.add_child(_army_block(a))
	col.add_child(_inbound_block())
	return col


func _army_block(a: Dictionary) -> Control:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UITheme.box(UITheme.PANEL, UITheme.LINE, 0, 12))
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	panel.add_child(col)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 14)
	col.add_child(head)
	var kind: String = {"venator": "VENATOR", "mixoo": "FRIGATE", "frigate": "FRIGATE"}.get(a.get("ship", ""), "GARRISON")
	head.add_child(UITheme.label(kind, 13, UITheme.ORANGE))
	head.add_child(UITheme.label(String(a.name).to_upper(), 20, UITheme.TEXT))
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(gap)
	head.add_child(UITheme.label(_where(a), 14, UITheme.MUTED))
	if a.squads.is_empty():
		col.add_child(UITheme.label("No troops aboard.", 14, UITheme.MUTED))
	for sq in a.squads:
		col.add_child(_squad_row(sq))
	return panel


func _squad_row(sq: Dictionary) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	var co := commanding_officer(sq)
	if not co.is_empty():
		var pic := TextureRect.new()
		pic.texture = Portraits.of(co)
		pic.custom_minimum_size = Vector2(44, 44)
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		row.add_child(pic)
	var info := VBoxContainer.new()
	info.add_theme_constant_override("separation", 0)
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(info)
	var name_row := HBoxContainer.new()
	name_row.add_theme_constant_override("separation", 10)
	info.add_child(name_row)
	name_row.add_child(UITheme.label(sq.name, 17, UITheme.TEXT))
	var ph: String = sq.get("phase", "")
	if ph != "":
		name_row.add_child(_badge("PHASE " + ("I" if ph == "p1" else "II"), UITheme.MUTED))
	if not co.is_empty():
		var r := Ranks.info(co.rank)
		var lead := "Commanding officer: %s" % co.name if co.get("hero", false) else "Commanding officer: %s %s" % [r.n, co.name] if co.rank != "private" else "Acting commanding officer: %s" % co.name
		info.add_child(UITheme.label(lead, 13, Color(r.c).lerp(UITheme.TEXT, 0.35)))
	var hurt := 0
	for t in sq.troopers:
		if t.get("wounded", false):
			hurt += 1
	var stats := "%d troopers" % sq.troopers.size()
	if hurt > 0:
		stats += " · %d wounded" % hurt
	row.add_child(UITheme.label(stats, 14, UITheme.ACCENT if hurt > 0 else UITheme.MUTED))
	return row


func _inbound_block() -> Control:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UITheme.box(UITheme.PANEL, Color(UITheme.ORANGE, 0.5), 0, 12))
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	panel.add_child(col)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 14)
	col.add_child(head)
	head.add_child(UITheme.label("DOCKS", 13, UITheme.ORANGE))
	head.add_child(UITheme.label("INBOUND", 20, UITheme.TEXT))
	var docks := Game.dock_count()
	var any := false
	for pid in Game.planets:
		for s in Game.planets[pid].get("slots", []):
			if s.kind == "dock" and s.has("current"):
				any = true
				col.add_child(_inbound_row(s.current, "Docking at %s · %s" % [Game.planets[pid].name, GS.duration_text(Game.seconds_left(s))]))
	for i in Game.arrivals.size():
		var t: Dictionary = Game.arrivals[i]
		var wait := ""
		if docks > 0:
			wait = "In the queue · next up is random"
		else:
			wait = "Waiting for a Republic Dock"
		col.add_child(_inbound_row(t, wait))
		any = true
	if not any:
		col.add_child(UITheme.label("Nobody on the way. Add clones in your tracker, export, then Sync tracker.", 14, UITheme.MUTED, true))
	return panel


func _inbound_row(t: Dictionary, status: String) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	var pic := TextureRect.new()
	pic.texture = Portraits.of(t)
	pic.custom_minimum_size = Vector2(36, 36)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	row.add_child(pic)
	var r := Ranks.info(t.get("rank", "private"))
	var who := UITheme.label(("%s %s" % [r.n, t.name]) if t.get("rank", "private") != "private" else String(t.name), 16, UITheme.TEXT)
	who.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(who)
	if t.get("unit_name", "") != "":
		row.add_child(UITheme.label(t.unit_name, 13, UITheme.MUTED))
	row.add_child(UITheme.label(status, 14, UITheme.ORANGE))
	return row


# ================================================================ ships

func _ships() -> Control:
	var grid := GridContainer.new()
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 14)
	var w := get_viewport_rect().size.x - 96
	grid.columns = maxi(1, int(w / (SHIP_CARD.x + 14)))
	for a in _republic_armies():
		if a.get("ship", "") != "":
			grid.add_child(_ship_card(a))
	if grid.get_child_count() == 0:
		return UITheme.label("No ships yet.", 15, UITheme.MUTED)
	return grid


func _ship_card(a: Dictionary) -> Control:
	var panel := Button.new()
	panel.custom_minimum_size = SHIP_CARD
	panel.add_theme_stylebox_override("normal", UITheme.box(UITheme.PANEL, Color(UITheme.LINE, 0.5), 0, 0))
	panel.add_theme_stylebox_override("hover", UITheme.hot_box(Color(UITheme.ORANGE, 0.06), 0))
	panel.add_theme_stylebox_override("pressed", UITheme.hot_box(Color(UITheme.ORANGE, 0.12), 0))
	panel.pressed.connect(func(): ship_requested.emit(a.id))
	var col := VBoxContainer.new()
	UITheme.fill(col)
	col.offset_left = 10
	col.offset_right = -10
	col.offset_top = 8
	col.offset_bottom = -8
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_theme_constant_override("separation", 3)
	panel.add_child(col)
	# A still of the ship, rendered once.
	var svc := SubViewportContainer.new()
	svc.custom_minimum_size = Vector2(SHIP_CARD.x - 20, 170)
	svc.stretch = false
	svc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(svc)
	var vp := SubViewport.new()
	vp.size = Vector2i(int(SHIP_CARD.x - 20), 170)
	vp.own_world_3d = true
	vp.transparent_bg = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	svc.add_child(vp)
	# Render a few frames, then freeze: it's only a still.
	get_tree().create_timer(0.4).timeout.connect(func():
		if is_instance_valid(vp):
			vp.render_target_update_mode = SubViewport.UPDATE_DISABLED)
	var cam := Camera3D.new()
	cam.fov = 36
	vp.add_child(cam)
	cam.look_at_from_position(Vector3(1.6, 1.1, 2.4), Vector3.ZERO)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-40, 30, 0)
	sun.light_energy = 1.5
	vp.add_child(sun)
	var m := Models.load_model(HoloMap.SHIP_MODELS.get(a.ship if a.ship != "frigate" else "mixoo", []))
	if m:
		var bx := Models.bounds(m, Transform3D.IDENTITY)
		var longest: float = maxf(bx.size.x, maxf(bx.size.y, bx.size.z))
		if longest > 0.0:
			m.scale = Vector3.ONE * (2.4 / longest)
			m.position = -bx.get_center() * m.scale.x
		if a.get("paint", "") != "":
			var over := StandardMaterial3D.new()
			over.albedo_color = Game.PAINTS[a.paint].col
			over.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			for mi in m.find_children("*", "MeshInstance3D", true, false):
				mi.material_overlay = over
		vp.add_child(m)
	var name := UITheme.label(String(a.name).to_upper(), 18, UITheme.ORANGE)
	name.clip_text = true
	col.add_child(name)
	var lvl: int = Game.ship_rep_level(a)
	col.add_child(UITheme.label("%s  ·  %s %s" % [Game.HULLS[a.ship].name if Game.HULLS.has(a.ship) else {"mixoo": "Republic frigate", "frigate": "Republic frigate"}.get(a.ship, a.ship), "★".repeat(lvl) + "☆".repeat(4 - lvl), Game.ship_rep_name(a)], 12, UITheme.GOLD))
	col.add_child(UITheme.label("%s  ·  %d / %d aboard" % [_where(a), Game.army_size(a), Game.ship_capacity(a)], 12, UITheme.MUTED))
	var hf: float = float(a.get("hull", SpaceStats.max_hull(a))) / SpaceStats.max_hull(a)
	var bar := Control.new()
	bar.custom_minimum_size = Vector2(0, 6)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.draw.connect(func():
		bar.draw_rect(Rect2(Vector2.ZERO, bar.size), Color(0, 0, 0, 0.6))
		bar.draw_rect(Rect2(Vector2.ZERO, Vector2(bar.size.x * hf, bar.size.y)), Color("6fd36f") if hf > 0.6 else Color("e9b824") if hf > 0.3 else Color("e05a5a")))
	col.add_child(bar)
	var mods := HBoxContainer.new()
	mods.add_theme_constant_override("separation", 4)
	mods.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(mods)
	var have: Array = a.get("modules", [])
	for i in Game.module_slots(a):
		var ib := IconButton.new(have[i] if i < have.size() else "empty", Galaxy.module_name(have[i]) if i < have.size() else "Empty hardpoint", 30)
		ib.active = i < have.size()
		ib.mouse_filter = Control.MOUSE_FILTER_IGNORE
		mods.add_child(ib)
	return panel


# ================================================================ armoury

func _armoury(troopers: Array) -> Control:
	var grid := GridContainer.new()
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	var w := get_viewport_rect().size.x - 96
	grid.columns = maxi(1, int(w / (CARD.x + 12)))
	for e in troopers:
		grid.add_child(_card(e))
	return grid


func _card(e: Dictionary) -> Control:
	var t: Dictionary = e.t
	var r := Ranks.info(t.rank)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = CARD
	panel.add_theme_stylebox_override("panel", UITheme.box(UITheme.PANEL, UITheme.LINE, 0, 6))
	panel.tooltip_text = "%s\n%s · %s" % [t.name, e.squad, e.army]
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 4)
	panel.add_child(col)
	var frame := Control.new()
	frame.custom_minimum_size = Vector2(CARD.x - 12, CARD.x - 12)
	col.add_child(frame)
	var pic := TextureRect.new()
	pic.texture = Portraits.of(t)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	UITheme.fill(pic)
	frame.add_child(pic)
	if t.get("wounded", false):
		pic.modulate = Color(1, 0.6, 0.6)
		var tag := _badge("WOUNDED", UITheme.ACCENT)
		tag.position = Vector2(4, 4)
		frame.add_child(tag)
	if t.rank != "private":
		var badge := _badge(r.short, Color(r.c))
		badge.anchor_left = 1.0
		badge.anchor_right = 1.0
		badge.anchor_top = 1.0
		badge.anchor_bottom = 1.0
		badge.grow_horizontal = Control.GROW_DIRECTION_BEGIN
		badge.grow_vertical = Control.GROW_DIRECTION_BEGIN
		badge.offset_right = -4
		badge.offset_bottom = -4
		frame.add_child(badge)
	var name := UITheme.label(t.name, 16, UITheme.TEXT)
	name.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	name.custom_minimum_size.x = CARD.x - 12
	col.add_child(name)
	var sub := UITheme.label(r.n if t.get("role", "") == "" else "%s · %s" % [r.n, t.role], 12, UITheme.MUTED)
	sub.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	sub.custom_minimum_size.x = CARD.x - 12
	col.add_child(sub)
	var xp := Game.xp_progress(t)
	if xp != "":
		col.add_child(UITheme.label(xp, 11, UITheme.ORANGE))
	return panel


func _badge(text: String, col: Color) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UITheme.box(Color(col, 0.22), col, 0, 3))
	var l := UITheme.label(text, 11, col.lerp(Color.WHITE, 0.3))
	p.add_child(l)
	return p


# ================================================================ promotions

## Who got promoted in the field, newest first, with a button that copies the
## list so you can update the clone army tracker.
func _promotions() -> Control:
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 8)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	col.add_child(row)
	var info := UITheme.label("Clones earn XP in battle: 1 for fighting, 1 for winning, 1 per kill. Enough XP and they go up a rank (up to Captain).", 14, UITheme.MUTED, true)
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(info)
	if Game.promotions.is_empty():
		col.add_child(UITheme.label("No promotions yet. Get your troops into a fight!", 16, UITheme.TEXT))
		return col
	row.add_child(UITheme.button("Copy for tracker", func():
		DisplayServer.clipboard_set(Game.promotions_text())
		_count.text = "Copied %d promotions" % Game.promotions.size()))
	row.add_child(UITheme.button("Clear list", func():
		Game.promotions.clear()
		Game.queue_save()
		_rebuild()))
	for p in Game.promotions:
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", 14)
		var who := UITheme.label(p.name if p.num == "" else "%s  %s" % [p.num, p.name], 17, UITheme.TEXT)
		who.custom_minimum_size.x = 320
		line.add_child(who)
		var a := Ranks.info(p.from)
		var b := Ranks.info(p.to)
		line.add_child(UITheme.label(a.n, 15, Color(a.c)))
		line.add_child(UITheme.label("▸", 15, UITheme.MUTED))
		line.add_child(UITheme.label(b.n, 15, Color(b.c)))
		var gap := Control.new()
		gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		line.add_child(gap)
		line.add_child(UITheme.label(GS.duration_text(Time.get_unix_time_from_system() - float(p.at)) + " ago", 13, UITheme.MUTED))
		col.add_child(line)
	return col
