class_name ShipCard
extends RefCounted
## A card for one of your ships (a still of the model, name, reputation,
## hull, hardpoints). Used by the Army screen and Hunker's hangar.

const GS := preload("res://scripts/game_state.gd")
const SIZE := Vector2(300, 330)


static func make(a: Dictionary, on_press: Callable) -> Control:
	var panel := Button.new()
	panel.custom_minimum_size = SIZE
	var flat := UITheme.btn_box()
	flat.bg_color = Color(UITheme.BLUE_DEEP, 0.4)
	panel.add_theme_stylebox_override("normal", flat)
	panel.add_theme_stylebox_override("hover", UITheme.hover_box())
	panel.add_theme_stylebox_override("pressed", UITheme.hover_box())
	panel.focus_mode = Control.FOCUS_NONE
	panel.pressed.connect(on_press)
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
	var svc := SharpView.new()
	svc.custom_minimum_size = Vector2(SIZE.x - 20, 170)
	svc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(svc)
	var vp := SubViewport.new()
	vp.own_world_3d = true
	vp.msaa_3d = Viewport.MSAA_4X
	vp.transparent_bg = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	svc.add_child(vp)
	# Render a few frames, then freeze: it's only a still.
	svc.ready.connect(func():
		await svc.get_tree().create_timer(0.4).timeout
		if is_instance_valid(svc):
			svc.freeze())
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
	col.add_child(_line(UITheme.title(String(a.name), 19)))
	var lvl: int = Game.ship_rep_level(a)
	col.add_child(_line(UITheme.label("%s  ·  %s %s" % [hull_name(a), "★".repeat(lvl) + "☆".repeat(4 - lvl), Game.ship_rep_name(a)], 14)))
	col.add_child(_line(UITheme.label("%s  ·  %d / %d aboard" % [where(a), Game.army_size(a), Game.ship_capacity(a)], 14, UITheme.MUTED)))
	var hf: float = float(a.get("hull", SpaceStats.max_hull(a))) / SpaceStats.max_hull(a)
	var bar := Control.new()
	bar.custom_minimum_size = Vector2(0, 7)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.draw.connect(func():
		bar.draw_style_box(UITheme.slab(Color(0, 0, 0, 0.6)), Rect2(Vector2.ZERO, bar.size))
		bar.draw_style_box(UITheme.slab(Color("6fd36f") if hf > 0.6 else Color("e9b824") if hf > 0.3 else Color("e05a5a")), Rect2(Vector2.ZERO, Vector2(bar.size.x * hf, bar.size.y))))
	col.add_child(bar)
	var mods := HBoxContainer.new()
	mods.add_theme_constant_override("separation", 4)
	mods.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(mods)
	for slot in Fittings.SLOTS:
		var mid: String = Game.fittings.fitted(a, slot)
		var ic := UITheme.line_icon(Fittings.icon_of(mid) if mid != "" else "plus", 22, UITheme.LINE if mid != "" else Color(UITheme.LINE, 0.3))
		mods.add_child(ic)
	return panel


static func _line(l: Label) -> Label:
	l.clip_text = true
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


## The ship's class name (Venator, Republic frigate...).
static func hull_name(a: Dictionary) -> String:
	var k: String = a.get("ship", "")
	if Game.HULLS.has(k):
		return Game.HULLS[k].name
	return {"mixoo": "Republic frigate", "frigate": "Republic frigate"}.get(k, k.capitalize())


static func where(a: Dictionary) -> String:
	if a.has("recall"):
		return "Regrouping · jumps in %s" % GS.duration_text(maxf(0.0, float(a.recall.at) - GS._now()))
	if Game.in_transit(a):
		var dest: String = a.path[a.path.size() - 1]
		return "En route to %s · %s" % [Game.planets[dest].name, Game.eta_text(a)]
	if Game.planets.has(a.get("planet", "")):
		return "At %s" % Game.planets[a.planet].name
	return "Deep space"
