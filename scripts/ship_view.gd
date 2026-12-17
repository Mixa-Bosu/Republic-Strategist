extends Control
## One of your ships up close: name it, paint it, fit modules, see who's
## aboard and move detachments between ships at the same world.

const PREVIEW := Vector2i(560, 420)

var _id := -1
var _vp: SubViewport
var _spin: Node3D
var _model_kind := ""
var _model_paint := "-"
var _right: VBoxContainer
var _title: Label


func _ready() -> void:
	UITheme.fill(self)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var bg := ColorRect.new()
	bg.color = Color(UITheme.BG, 0.985)
	UITheme.fill(bg)
	add_child(bg)
	var root := HBoxContainer.new()
	UITheme.fill(root)
	root.offset_left = 40
	root.offset_right = -40
	root.offset_top = 24
	root.offset_bottom = -24
	root.add_theme_constant_override("separation", 28)
	add_child(root)

	var left := VBoxContainer.new()
	left.add_theme_constant_override("separation", 10)
	root.add_child(left)
	_title = UITheme.label("", 34, UITheme.ORANGE)
	left.add_child(_title)
	var svc := SubViewportContainer.new()
	svc.custom_minimum_size = Vector2(PREVIEW)
	svc.stretch = true
	left.add_child(svc)
	_vp = SubViewport.new()
	_vp.size = PREVIEW
	_vp.own_world_3d = true
	_vp.transparent_bg = true
	svc.add_child(_vp)
	var cam := Camera3D.new()
	cam.position = Vector3(0, 1.4, 3.2)
	cam.fov = 40
	_vp.add_child(cam)
	cam.look_at(Vector3.ZERO)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-40, 30, 0)
	sun.light_energy = 1.6
	_vp.add_child(sun)
	var fill := DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(-20, 210, 0)
	fill.light_energy = 0.5
	fill.light_color = Color(0.5, 0.7, 1.0)
	_vp.add_child(fill)
	_spin = Node3D.new()
	_vp.add_child(_spin)
	left.add_child(UITheme.label("ESC  BACK", 13, UITheme.MUTED))

	var scroll := ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root.add_child(scroll)
	_right = VBoxContainer.new()
	_right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_right.add_theme_constant_override("separation", 8)
	scroll.add_child(_right)
	Sfx.wire_buttons(self)
	Game.changed.connect(func():
		if visible:
			_rebuild())


func open(id: int) -> void:
	_id = id
	show()
	_rebuild()


func _process(delta: float) -> void:
	if visible:
		_spin.rotation.y += delta * 0.25


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel"):
		hide()
		get_viewport().set_input_as_handled()


func _ship() -> Dictionary:
	return Game.army_by_id(_id)


func _rebuild() -> void:
	var a := _ship()
	if a.is_empty():
		hide()
		return
	_title.text = String(a.name).to_upper()
	_update_model(a)
	for c in _right.get_children():
		c.queue_free()
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 10)
	_right.add_child(head)
	var name_edit := LineEdit.new()
	name_edit.text = a.name
	name_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_edit.text_submitted.connect(func(t: String): Game.rename_ship(a, t))
	head.add_child(name_edit)
	head.add_child(UITheme.button("Rename", func(): Game.rename_ship(a, name_edit.text)))
	head.add_child(UITheme.button("✕ Close", hide))

	# Status
	var where := "In hyperspace" if Game.in_transit(a) else "At %s" % Game.planets[a.planet].name if Game.planets.has(a.planet) else "Deep space"
	var hull := int(100.0 * float(a.get("hull", SpaceStats.max_hull(a))) / SpaceStats.max_hull(a))
	_right.add_child(UITheme.label("%s  ·  Hull %d%%  ·  %s" % [where, hull, "shipyard here" if Game.at_shipyard(a) else "no shipyard here"], 15, UITheme.MUTED))

	# Reputation
	_section("REPUTATION")
	var lvl := Game.ship_rep_level(a)
	var next := "" if lvl >= Game.REP_LEVELS.size() - 1 else "  ·  %d/%d to %s" % [int(a.get("rep", 0)), Game.REP_LEVELS[lvl + 1], Game.REP_NAMES[lvl + 1]]
	_right.add_child(UITheme.label("%s%s" % [Game.ship_rep_name(a), next], 17, UITheme.GOLD))
	_right.add_child(UITheme.label("Won battles build it. Each level: +15% firepower. Lone enemy ships flee from famous fleets, and pirates come less often (but bigger).", 12, UITheme.MUTED, true))

	# Paint
	_section("PAINT")
	var paints := HBoxContainer.new()
	paints.add_theme_constant_override("separation", 6)
	_right.add_child(paints)
	for k in Game.PAINTS:
		var p: Dictionary = Game.PAINTS[k]
		var b := Button.new()
		b.custom_minimum_size = Vector2(34, 34)
		b.tooltip_text = p.name
		var sw := Color(p.col, 1.0) if k != "" else Color("9aa0a8")
		var on: bool = a.get("paint", "") == k
		b.add_theme_stylebox_override("normal", UITheme.box(sw, UITheme.ORANGE if on else UITheme.LINE, 0, 2))
		b.add_theme_stylebox_override("hover", UITheme.box(sw.lightened(0.2), UITheme.ORANGE, 0, 2))
		b.pressed.connect(func(): Game.paint_ship(a, k))
		paints.add_child(b)
	_right.add_child(UITheme.label(Game.PAINTS[a.get("paint", "")].name, 13, UITheme.MUTED))

	# Modules
	_section("MODULES  %d/%d" % [a.get("modules", []).size(), Game.module_slots(a)])
	for id in a.get("modules", []):
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		_right.add_child(row)
		var l := UITheme.label("■ %s" % Galaxy.module_name(id), 16, UITheme.TEXT)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(l)
		row.add_child(UITheme.button("Remove", func(): Game.remove_module(a, id)))
		if id == "medbay":
			var bay: Dictionary = a.get("medbay", {})
			var t := Game.trooper_by_uid(bay.get("uid", -1)) if not bay.is_empty() else {}
			_right.add_child(UITheme.label("   Treating %s · %s" % [t.get("name", "?"), Game.duration_text(float(bay.ready_at) - Game._now())] if not t.is_empty() else "   Nobody to treat", 12, UITheme.MUTED))
	for o in a.get("orders", []):
		_right.add_child(UITheme.label("◌ %s on its way · %s" % [Galaxy.module_name(o.id), Game.duration_text(float(o.ready_at) - Game._now())], 15, UITheme.ORANGE))
	var free: int = Game.module_slots(a) - a.get("modules", []).size() - a.get("orders", []).size()
	if free > 0:
		var dark_here: bool = a.planet in Galaxy.DARK_MARKETS and not Game.in_transit(a)
		for id in Galaxy.MODULES:
			var m: Dictionary = Galaxy.MODULES[id]
			if Game.ship_has(a, id) or (m.get("dark", false) and not dark_here):
				continue
			var row := HBoxContainer.new()
			row.add_theme_constant_override("separation", 8)
			_right.add_child(row)
			var info := VBoxContainer.new()
			info.add_theme_constant_override("separation", 0)
			info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			row.add_child(info)
			info.add_child(UITheme.label(("☠ " if m.get("dark", false) else "") + m.name, 15, Color("c8643c") if m.get("dark", false) else UITheme.TEXT))
			info.add_child(UITheme.label(m.about, 11, UITheme.MUTED, true))
			var fit := UITheme.button("Fit · %d" % m.cost, func(): _toast(Game.install_module(a, id)))
			fit.disabled = Game.credits[Game.REPUBLIC] < m.cost or (not m.get("dark", false) and not Game.at_shipyard(a))
			row.add_child(fit)
			if not m.get("dark", false):
				var ob := UITheme.button("Order · %d" % int(m.cost * Game.ORDER_MARKUP), func(): _toast(Game.order_module(a, id)))
				ob.disabled = Game.credits[Game.REPUBLIC] < int(m.cost * Game.ORDER_MARKUP)
				row.add_child(ob)
		if not dark_here:
			_right.add_child(UITheme.label("Dark-market gear (stealth, cloaks) is sold at Florrum Market and the Rodian Trade Post.", 11, UITheme.MUTED, true))

	# Crew
	_section("ABOARD  %d/%d" % [Game.army_size(a), Game.ship_capacity(a)])
	var others := []
	if not Game.in_transit(a) and Game.planets.has(a.planet):
		others = Game.armies_at(a.planet, Game.REPUBLIC).filter(func(o): return o != a and not Game.in_transit(o))
	for sq in a.squads:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		_right.add_child(row)
		var hurt: int = sq.troopers.filter(func(t): return t.get("wounded", false)).size()
		var l := UITheme.label("%s  ·  %d%s" % [sq.name, sq.troopers.size(), "  (%d wounded)" % hurt if hurt > 0 else ""], 15, UITheme.TEXT)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(l)
		for o in others:
			row.add_child(UITheme.button("→ %s" % o.name, func(): _toast(Game.move_squad(a, sq, o))))
	if a.squads.is_empty():
		_right.add_child(UITheme.label("Nobody aboard.", 14, UITheme.MUTED))
	for o in others:
		for sq in o.squads:
			var row := HBoxContainer.new()
			row.add_theme_constant_override("separation", 8)
			_right.add_child(row)
			var l := UITheme.label("%s on %s  ·  %d" % [sq.name, o.name, sq.troopers.size()], 14, UITheme.MUTED)
			l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			row.add_child(l)
			row.add_child(UITheme.button("Take aboard", func(): _toast(Game.move_squad(o, sq, a))))


func _section(text: String) -> void:
	var gap := Control.new()
	gap.custom_minimum_size.y = 6
	_right.add_child(gap)
	_right.add_child(UITheme.label(text, 18, UITheme.ORANGE))
	var rule := ColorRect.new()
	rule.color = UITheme.LINE
	rule.custom_minimum_size = Vector2(0, 1)
	_right.add_child(rule)


func _toast(text: String) -> void:
	if text != "":
		Game.message.emit(text)


func _update_model(a: Dictionary) -> void:
	var kind: String = a.get("ship", "")
	var paint: String = a.get("paint", "")
	if kind == _model_kind and paint == _model_paint:
		return
	for c in _spin.get_children():
		c.queue_free()
	_model_kind = kind
	_model_paint = paint
	var paths: Array = HoloMap.SHIP_MODELS.get(kind if kind != "frigate" else "mixoo", [])
	var m := Models.load_model(paths)
	if m == null:
		return
	var bx := Models.bounds(m, Transform3D.IDENTITY)
	var longest: float = maxf(bx.size.x, maxf(bx.size.y, bx.size.z))
	if longest > 0.0:
		m.scale = Vector3.ONE * (2.5 / longest)
		m.position = -bx.get_center() * m.scale.x
	_spin.add_child(m)
	if paint != "":
		var over := StandardMaterial3D.new()
		over.albedo_color = Game.PAINTS[paint].col
		over.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		for mi in m.find_children("*", "MeshInstance3D", true, false):
			mi.material_overlay = over
