extends Node3D
## The fullscreen space battle map: slow, real-time, Age of Empires style.
## The fight itself runs in Game.space (space_combat.gd) whether this is open
## or not; this only draws it and passes on your orders.
##
## Left-click or drag a box to select your ships. Right-click an enemy to focus
## fire, right-click empty space to move. WASD / middle-drag to pan, wheel to zoom.

signal closed

const K := 0.01                       # world metres per map unit
const PV := preload("res://scripts/planet_view.gd")
const SIDE_COL := {"republic": Color("4fa8ff"), "cis": Color("ff4a3a"), "hutt": Color("b86cff"), "pirate": Color("ff8a2a")}

var key := ""
var _cam: Camera3D
var _focus := Vector3(0, 0, -4)
var _dist := 26.0
var _units := {}       # unit id -> {node, ring, kind, side}
var _pods := []        # pod nodes
var _bolts := []       # {node, from, to, t, dur}
var _fire_cd := {}     # unit id -> seconds to next visible shot
var _sel := {}         # unit id -> true
var _drag_from := Vector2.ZERO
var _dragging := false
var _panning := false
var _ui: CanvasLayer
var _overlay: Control
var _title: Label
var _clock: Label
var _bars: Label
var _info: RichTextLabel
var _orders: GridContainer
var _abilities: VBoxContainer
var _auto_btn: Button
var _ab_sig := ""
var _log: Label
var _result: PanelContainer
var _planet: Node3D
var _time := 0.0
var _last_log := ""


func _ready() -> void:
	visible = false
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.003, 0.004, 0.01)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.35, 0.38, 0.45)
	e.ambient_light_energy = 0.7
	e.glow_enabled = true
	e.glow_intensity = 0.8
	env.environment = e
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, 140, 0)
	sun.light_energy = 1.3
	add_child(sun)
	_stars()
	_nebula()
	_cam = Camera3D.new()
	_cam.fov = 45
	_cam.far = 400
	add_child(_cam)
	_build_ui()
	_update_cam()


func _nebula() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	for i in 7:
		var q := MeshInstance3D.new()
		var qm := QuadMesh.new()
		qm.size = Vector2.ONE * rng.randf_range(30, 60)
		q.mesh = qm
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		var g := GradientTexture2D.new()
		g.fill = GradientTexture2D.FILL_RADIAL
		g.fill_from = Vector2(0.5, 0.5)
		g.fill_to = Vector2(1.0, 0.5)
		var grad := Gradient.new()
		var c: Color = [Color(0.25, 0.1, 0.4), Color(0.05, 0.2, 0.4), Color(0.4, 0.12, 0.08)][i % 3]
		grad.set_color(0, Color(c, 0.22))
		grad.set_color(1, Color(c, 0.0))
		g.gradient = grad
		m.albedo_texture = g
		q.material_override = m
		q.rotation_degrees.x = -90
		q.position = Vector3(rng.randf_range(-60, 60), -20, rng.randf_range(-40, 70))
		add_child(q)


func _stars() -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.instance_count = 1400
	var q := QuadMesh.new()
	q.size = Vector2(0.08, 0.08)
	mm.mesh = q
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for i in mm.instance_count:
		var p := Vector3(rng.randf_range(-90, 90), rng.randf_range(-40, -8), rng.randf_range(-70, 90))
		var xf := Transform3D(Basis().rotated(Vector3.RIGHT, -PI / 2).scaled(Vector3.ONE * rng.randf_range(0.5, 2.2)), p)
		mm.set_instance_transform(i, xf)
		var c := Color(1, 1, 1).lerp(Color(0.6, 0.75, 1.0), rng.randf()) * rng.randf_range(0.4, 1.0)
		mm.set_instance_color(i, c)
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mmi.material_override = m
	add_child(mmi)


static func to_world(p: Vector2) -> Vector3:
	return Vector3(-(p.x - 1500.0) * K, 0.0, (p.y - 1000.0) * K)


static func to_map(w: Vector3) -> Vector2:
	return Vector2(1500.0 - w.x / K, w.z / K + 1000.0)


# ================================================================ open / close

func open(k: String) -> void:
	key = k
	for id in _units:
		_units[id].node.queue_free()
	_units.clear()
	for p in _pods:
		p.queue_free()
	_pods.clear()
	_sel.clear()
	if _planet:
		_planet.queue_free()
		_planet = null
	var b: Dictionary = Game.battles.get(key, {})
	if b.is_empty():
		return
	if b.planet:
		_make_planet(b.pid)
	_title.text = ("SPACE BATTLE · %s" % b.label).to_upper()
	_auto_btn.text = "Auto abilities: %s" % ("ON" if b.get("auto", true) else "OFF")
	_result.hide()
	visible = true
	_ui.visible = true
	_cam.make_current()
	# Start looking at your ships.
	var mine: Array = Game.space.alive(b, Game.REPUBLIC)
	if not mine.is_empty():
		_focus = to_world(mine[0].pos) + Vector3(0, 0, 3)
	_update_cam()


func close() -> void:
	visible = false
	_ui.visible = false
	closed.emit()


func _make_planet(pid: String) -> void:
	_planet = Node3D.new()
	add_child(_planet)
	var kind: String = PV.GLOBE_OF.get(pid, "green")
	var model: Node3D = null
	if PV.GLOBE_MODELS.has(kind) and ResourceLoader.exists(PV.GLOBE_MODELS[kind]):
		model = Models.load_model([PV.GLOBE_MODELS[kind]])
	var r := 9.0
	if model != null:
		# Keep only the planet itself (some models come with moons).
		var meshes := model.find_children("*", "MeshInstance3D", true, false)
		var biggest: MeshInstance3D = null
		var vol := 0.0
		for mi in meshes:
			var v: float = mi.get_aabb().size.length()
			if v > vol:
				vol = v
				biggest = mi
		for mi in meshes:
			if mi != biggest:
				mi.queue_free()
		var xf := Transform3D.IDENTITY
		var chain := []
		var n: Node = biggest
		while n != null and n != model:
			chain.push_front(n)
			n = n.get_parent()
		for c in chain:
			xf = xf * c.transform
		var bx: AABB = xf * biggest.mesh.get_aabb()
		var big: float = maxf(bx.size.x, maxf(bx.size.y, bx.size.z))
		_planet.add_child(model)
		if big > 0.0:
			var k := r * 2.0 / big
			model.scale = Vector3.ONE * k
			model.position = -bx.get_center() * k
	else:
		var mi := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = r
		sm.height = r * 2.0
		mi.mesh = sm
		mi.material_override = Models.mat(Color("3a6f9a"), 0.0, 0.8)
		_planet.add_child(mi)
	_planet.position = to_world(preload("res://scripts/space_combat.gd").PLANET_POS) + Vector3(0, -6.0, 4.0)


# ================================================================ ship models

func _make_unit(u: Dictionary) -> Dictionary:
	var node := Node3D.new()
	add_child(node)
	var size: float = Game.space.stats(u.kind).size * 2.0
	var model := _ship_model(u.kind, size)
	node.add_child(model)
	var col: Color = SIDE_COL.get(u.side, Color.WHITE)
	var ring := MeshInstance3D.new()
	var tor := TorusMesh.new()
	tor.inner_radius = size * 0.55
	tor.outer_radius = size * 0.6
	ring.mesh = tor
	ring.material_override = Models.glow(col, 0.5)
	ring.position.y = -0.15
	node.add_child(ring)
	node.position = to_world(u.pos)
	return {"node": node, "ring": ring, "model": model, "side": u.side, "kind": u.kind}


func _ship_model(kind: String, size: float) -> Node3D:
	var paths: Dictionary = HoloMap.SHIP_MODELS
	if paths.has(kind):
		var m := Models.load_model(paths[kind])
		if m != null:
			var root := Node3D.new()
			var bx := Models.bounds(m, Transform3D.IDENTITY)
			var longest: float = maxf(bx.size.x, bx.size.z)
			if longest > 0.0:
				m.scale = Vector3.ONE * (size / longest)
				m.position = -bx.get_center() * m.scale.x
			root.add_child(m)
			return root
	return _proc_ship(kind, size)


## Stand-in enemy ships built from shapes (until we have models for them).
func _proc_ship(kind: String, size: float) -> Node3D:
	var root := Node3D.new()
	var hull_col := Color("5b5f66")
	var accent := Color("ff4a3a")
	match kind:
		"hutt_cruiser", "gunship":
			hull_col = Color("6b5a3e")
			accent = Color("b86cff")
		"corsair", "pirate_frigate":
			hull_col = Color("4a3a30")
			accent = Color("ff8a2a")
		"battery":
			hull_col = Color("8a8f96")
			accent = Color("4fa8ff")
	var mat := Models.mat(hull_col, 0.6, 0.45)
	var glow := Models.glow(accent, 0.9)
	match kind:
		"munificent":
			_box(root, Vector3(size * 0.22, size * 0.16, size), Vector3.ZERO, mat)
			_box(root, Vector3(size * 0.08, size * 0.75, size * 0.22), Vector3(0, 0, -size * 0.1), mat)
			_box(root, Vector3(size * 0.3, size * 0.05, size * 0.12), Vector3(0, 0, size * 0.46), mat)
			_box(root, Vector3(size * 0.04, size * 0.04, size * 0.9), Vector3(0, size * 0.1, 0), glow)
		"providence":
			var w := MeshInstance3D.new()
			var pm := PrismMesh.new()
			pm.size = Vector3(size * 0.45, size, size * 0.18)
			w.mesh = pm
			w.rotation_degrees.x = 90
			w.material_override = mat
			root.add_child(w)
			_box(root, Vector3(size * 0.1, size * 0.22, size * 0.2), Vector3(0, size * 0.14, -size * 0.25), mat)
			_box(root, Vector3(size * 0.3, size * 0.03, size * 0.03), Vector3(0, size * 0.1, -size * 0.35), glow)
		"vulture", "arc170_fake":
			for i in 5:
				var a := float(i) / 5.0 * TAU
				_box(root, Vector3(size * 0.35, size * 0.06, size * 0.18), Vector3(cos(a), 0.1 * i, sin(a)) * size * 0.9, mat)
				_box(root, Vector3(size * 0.08, size * 0.08, size * 0.08), Vector3(cos(a), 0.1 * i + 0.05, sin(a)) * size * 0.9, glow)
		"hutt_cruiser":
			var c := MeshInstance3D.new()
			var cm := CapsuleMesh.new()
			cm.radius = size * 0.2
			cm.height = size
			c.mesh = cm
			c.rotation_degrees.x = 90
			c.material_override = mat
			root.add_child(c)
			_box(root, Vector3(size * 0.6, size * 0.05, size * 0.25), Vector3(0, 0, -size * 0.2), mat)
			_box(root, Vector3(size * 0.05, size * 0.05, size * 0.3), Vector3(0, size * 0.2, 0), glow)
		"battery":
			var c := MeshInstance3D.new()
			var cy := CylinderMesh.new()
			cy.top_radius = size * 0.4
			cy.bottom_radius = size * 0.5
			cy.height = size * 0.25
			c.mesh = cy
			c.material_override = mat
			root.add_child(c)
			_box(root, Vector3(size * 0.1, size * 0.1, size * 0.6), Vector3(0, size * 0.2, size * 0.2), glow)
		_:
			_box(root, Vector3(size * 0.4, size * 0.12, size), Vector3.ZERO, mat)
			_box(root, Vector3(size * 0.9, size * 0.04, size * 0.25), Vector3(0, 0, -size * 0.2), mat)
			_box(root, Vector3(size * 0.06, size * 0.06, size * 0.3), Vector3(0, size * 0.08, size * 0.3), glow)
	return root


func _box(root: Node3D, sz: Vector3, pos: Vector3, mat: Material) -> void:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.position = pos
	mi.material_override = mat
	root.add_child(mi)


# ================================================================ every frame

func _process(delta: float) -> void:
	if not visible:
		return
	_time += delta
	var b: Dictionary = Game.battles.get(key, {})
	if b.is_empty():
		_show_result()
		_update_bolts(delta)
		return
	var seen := {}
	for u in b.units:
		var alive: bool = u.hull > 0.0 and not u.gone
		if not _units.has(u.id):
			if not alive:
				continue
			_units[u.id] = _make_unit(u)
		var v: Dictionary = _units[u.id]
		seen[u.id] = true
		if not alive:
			if v.node.visible:
				_explode(v.node.position, u.get("gone", false))
				v.node.visible = false
				_sel.erase(u.id)
			continue
		var target := to_world(u.pos)
		var old: Vector3 = v.node.position
		v.node.position = old.lerp(target, clampf(delta * 4.0, 0.0, 1.0))
		v.node.position.y = sin(_time * 0.8 + u.id) * 0.06
		var look := Vector3.ZERO
		var tgt: Dictionary = Game.space.unit_by_id(b, u.get("target", -1))
		if not tgt.is_empty():
			look = to_world(tgt.pos) - v.node.position
		var moved: Vector3 = target - old
		if moved.length() > 0.002:
			look = moved
		if look.length() > 0.01 and Game.space.stats(u.kind).speed > 0.0:
			v.node.rotation.y = lerp_angle(v.node.rotation.y, atan2(look.x, look.z), clampf(delta * 1.5, 0.0, 1.0))
		v.ring.visible = _sel.has(u.id) or u.side != Game.REPUBLIC
		v.ring.material_override = Models.glow(Color(1.0, 0.85, 0.3) if _sel.has(u.id) else SIDE_COL.get(u.side, Color.WHITE), 0.8 if _sel.has(u.id) else 0.35)
		# Visible shots: a bolt every so often while the ship is firing.
		if u.get("firing", false) and not tgt.is_empty():
			_fire_cd[u.id] = _fire_cd.get(u.id, randf()) - delta
			if _fire_cd[u.id] <= 0.0:
				_fire_cd[u.id] = randf_range(0.5, 1.6) if not Game.space.stats(u.kind).get("fighter", false) else randf_range(0.2, 0.5)
				_bolt(v.node.position, to_world(tgt.pos), SIDE_COL.get(u.side, Color.WHITE))
	_sync_pods(b)
	_update_bolts(delta)
	_update_hud(b)
	_overlay.queue_redraw()
	_pan_keys(delta)


func _pan_keys(delta: float) -> void:
	var dir := Vector3.ZERO
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
		dir.z += 1
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
		dir.z -= 1
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		dir.x += 1
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		dir.x -= 1
	if dir != Vector3.ZERO:
		_focus += dir.normalized() * delta * _dist * 0.6
		_clamp_focus()
		_update_cam()


func _clamp_focus() -> void:
	_focus.x = clampf(_focus.x, -16, 16)
	_focus.z = clampf(_focus.z, -12, 14)


func _update_cam() -> void:
	var pitch := deg_to_rad(52.0)
	_cam.position = _focus + Vector3(0, sin(pitch), -cos(pitch)) * _dist
	_cam.look_at(_focus)


func _sync_pods(b: Dictionary) -> void:
	while _pods.size() < b.pods.size():
		var mi := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.12
		sm.height = 0.24
		mi.mesh = sm
		mi.material_override = Models.glow(Color(1.0, 0.95, 0.7), 0.95)
		add_child(mi)
		_pods.append(mi)
	while _pods.size() > b.pods.size():
		_pods.pop_back().queue_free()
	for i in b.pods.size():
		_pods[i].position = to_world(b.pods[i].pos) + Vector3(0, 0.1, 0)
		_pods[i].visible = fmod(_time * 2.0 + i, 1.0) < 0.75


func _bolt(from: Vector3, to: Vector3, col: Color) -> void:
	var mi := MeshInstance3D.new()
	var cm := CapsuleMesh.new()
	cm.radius = 0.035
	cm.height = 0.5
	mi.mesh = cm
	mi.material_override = Models.glow(col.lightened(0.3), 1.0)
	add_child(mi)
	var aim := to + Vector3(randf_range(-0.3, 0.3), 0, randf_range(-0.3, 0.3))
	mi.position = from
	mi.look_at_from_position(from, aim, Vector3.UP)
	mi.rotate_object_local(Vector3.RIGHT, PI / 2)
	_bolts.append({"node": mi, "from": from, "to": aim, "t": 0.0, "dur": maxf(0.25, from.distance_to(aim) / 18.0)})


func _update_bolts(delta: float) -> void:
	for bl in _bolts.duplicate():
		bl.t += delta
		var f: float = bl.t / bl.dur
		if f >= 1.0:
			bl.node.queue_free()
			_bolts.erase(bl)
			continue
		bl.node.position = bl.from.lerp(bl.to, f)


func _explode(at: Vector3, jumped: bool) -> void:
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.5
	sm.height = 1.0
	mi.mesh = sm
	mi.material_override = Models.glow(Color(0.6, 0.85, 1.0) if jumped else Color(1.0, 0.6, 0.2), 0.9)
	mi.position = at
	add_child(mi)
	var tw := create_tween()
	tw.tween_property(mi, "scale", Vector3.ONE * (0.3 if jumped else 4.0), 0.9)
	tw.parallel().tween_property(mi, "transparency", 1.0, 0.9)
	tw.tween_callback(mi.queue_free)
	if not jumped:
		Sfx.play("explosion")


# ================================================================ input

func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventMouseButton:
		match event.button_index:
			MOUSE_BUTTON_WHEEL_UP:
				_dist = maxf(8.0, _dist * 0.9)
				_update_cam()
			MOUSE_BUTTON_WHEEL_DOWN:
				_dist = minf(48.0, _dist / 0.9)
				_update_cam()
			MOUSE_BUTTON_MIDDLE:
				_panning = event.pressed
			MOUSE_BUTTON_LEFT:
				if event.pressed:
					_drag_from = event.position
					_dragging = true
				else:
					_dragging = false
					_select(_drag_from, event.position, event.shift_pressed)
			MOUSE_BUTTON_RIGHT:
				if event.pressed:
					_command(event.position)
	elif event is InputEventMouseMotion and _panning:
		_focus += Vector3(event.relative.x, 0, event.relative.y) * 0.0025 * _dist
		_clamp_focus()
		_update_cam()
	elif event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		close()


func _screen(u: Dictionary) -> Vector2:
	return _cam.unproject_position(_units[u.id].node.position) if _units.has(u.id) else Vector2(-999, -999)


func _select(a: Vector2, c: Vector2, add: bool) -> void:
	var b: Dictionary = Game.battles.get(key, {})
	if b.is_empty():
		return
	if not add:
		_sel.clear()
	var mine: Array = Game.space.alive(b, Game.REPUBLIC)
	if a.distance_to(c) < 8.0:
		var best := {}
		var bd := 40.0
		for u in mine:
			var d := _screen(u).distance_to(c)
			if d < bd:
				bd = d
				best = u
		if not best.is_empty():
			_sel[best.id] = true
		return
	var r := Rect2(a, c - a).abs()
	for u in mine:
		if r.has_point(_screen(u)):
			_sel[u.id] = true


func _command(at: Vector2) -> void:
	var b: Dictionary = Game.battles.get(key, {})
	if b.is_empty() or _sel.is_empty():
		return
	var foe := {}
	var bd := 40.0
	for u in Game.space.alive(b, "enemy"):
		var d := _screen(u).distance_to(at)
		if d < bd:
			bd = d
			foe = u
	var order := {}
	if not foe.is_empty():
		order = {"type": "focus", "target": foe.id}
	else:
		var from := _cam.project_ray_origin(at)
		var dir := _cam.project_ray_normal(at)
		if absf(dir.y) < 0.001:
			return
		var hit := from + dir * (-from.y / dir.y)
		var p := to_map(hit).clamp(Vector2.ZERO, Game.space.MAP)
		order = {"type": "move", "point": p}
	_order_selected(order)


func _order_selected(order: Dictionary) -> void:
	var b: Dictionary = Game.battles.get(key, {})
	if b.is_empty():
		return
	for id in _sel:
		var u: Dictionary = Game.space.unit_by_id(b, id)
		if not u.is_empty() and u.speed > 0.0:
			u.order = order.duplicate()
	Sfx.play("ui_confirm")


# ================================================================ HUD

func _build_ui() -> void:
	_ui = CanvasLayer.new()
	_ui.layer = 5
	_ui.visible = false
	add_child(_ui)
	var root := Control.new()
	UITheme.fill(root)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.theme = UITheme.build()
	_ui.add_child(root)
	Sfx.wire_buttons(root)
	_overlay = Control.new()
	UITheme.fill(_overlay)
	_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay.draw.connect(_draw_overlay)
	root.add_child(_overlay)

	var top := PanelContainer.new()
	top.anchor_right = 1
	top.offset_left = 12
	top.offset_right = -12
	top.offset_top = 10
	top.offset_bottom = 74
	root.add_child(top)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 18)
	top.add_child(row)
	var tcol := VBoxContainer.new()
	tcol.add_theme_constant_override("separation", 0)
	row.add_child(tcol)
	_title = UITheme.label("", 22, UITheme.ORANGE)
	tcol.add_child(_title)
	_clock = UITheme.label("", 13, UITheme.MUTED)
	tcol.add_child(_clock)
	_bars = UITheme.label("", 15, UITheme.TEXT)
	_bars.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_bars.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	row.add_child(_bars)
	row.add_child(UITheme.button("◀ Holotable", close))

	var side := PanelContainer.new()
	side.anchor_left = 1
	side.anchor_right = 1
	side.anchor_bottom = 1
	side.offset_left = -300
	side.offset_right = -12
	side.offset_top = 84
	side.offset_bottom = -12
	root.add_child(side)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	side.add_child(scroll)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.add_child(col)
	col.add_child(UITheme.label("ORDERS", 18, UITheme.ORANGE))
	_info = RichTextLabel.new()
	_info.bbcode_enabled = true
	_info.fit_content = true
	_info.custom_minimum_size.y = 90
	_info.add_theme_font_size_override("normal_font_size", 14)
	_info.add_theme_font_size_override("bold_font_size", 14)
	col.add_child(_info)
	_abilities = VBoxContainer.new()
	_abilities.add_theme_constant_override("separation", 4)
	col.add_child(_abilities)
	_orders = GridContainer.new()
	_orders.columns = 2
	_orders.add_theme_constant_override("h_separation", 6)
	_orders.add_theme_constant_override("v_separation", 6)
	col.add_child(_orders)
	_orders.add_child(UITheme.button("Select all", func():
		var b: Dictionary = Game.battles.get(key, {})
		if not b.is_empty():
			for u in Game.space.alive(b, Game.REPUBLIC):
				if u.speed > 0.0:
					_sel[u.id] = true))
	_orders.add_child(UITheme.button("Attack nearest", func(): _order_selected({"type": "attack"})))
	_orders.add_child(UITheme.button("Hold", func(): _order_selected({"type": "hold"})))
	_orders.add_child(UITheme.button("Get pods", func(): _order_selected({"type": "rescue"})))
	_orders.add_child(UITheme.button("Retreat", func(): _order_selected({"type": "retreat"})))
	_auto_btn = UITheme.button("Auto abilities: ON", func():
		var b: Dictionary = Game.battles.get(key, {})
		if not b.is_empty():
			b.auto = not b.get("auto", true)
			_auto_btn.text = "Auto abilities: %s" % ("ON" if b.auto else "OFF"))
	_orders.add_child(_auto_btn)
	for btn in _orders.get_children():
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.clip_text = true
	var gap := Control.new()
	gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(gap)
	col.add_child(UITheme.label("Click or drag to select · right-click an enemy to focus fire, space to move · WASD / middle-drag to pan · wheel to zoom", 11, UITheme.MUTED, true))

	_log = UITheme.label("", 13, UITheme.MUTED, true)
	_log.anchor_top = 1
	_log.anchor_bottom = 1
	_log.offset_left = 16
	_log.offset_right = 620
	_log.offset_top = -150
	_log.offset_bottom = -12
	_log.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	root.add_child(_log)

	_result = PanelContainer.new()
	_result.anchor_left = 0.5
	_result.anchor_right = 0.5
	_result.anchor_top = 0.4
	_result.offset_left = -240
	_result.offset_right = 240
	_result.add_theme_stylebox_override("panel", UITheme.box(Color(0.02, 0.025, 0.03, 0.96), UITheme.ORANGE, 0, 18))
	_result.hide()
	root.add_child(_result)


func _update_hud(b: Dictionary) -> void:
	var mine: Array = Game.space.alive(b, Game.REPUBLIC)
	var theirs: Array = Game.space.alive(b, "enemy")
	var stage := "STAGE 1 OF 3 · SPACE" if b.kind == "siege" else "DEFENCE" if b.kind == "defence" else "PIRATES" if b.kind == "pirate" else "ENGAGEMENT"
	_clock.text = "%s  ·  fighting for %s  ·  about %s left" % [stage, Game.duration_text(Game._now() - float(b.started)), Game.duration_text(Game.space.time_left(b))]
	_bars.text = "◆ %d ships  %s   vs   %s  %d ships ◆" % [mine.size(), _strength(mine), _strength(theirs), theirs.size()]
	var lines := []
	for l in b.log.slice(0, 6):
		lines.append(l.text)
	_log.text = "\n".join(lines)
	if not b.log.is_empty() and b.log[0].text != _last_log:
		_last_log = b.log[0].text
	var info := []
	var shown := 0
	for id in _sel:
		shown += 1
		if shown > 4:
			info.append("[color=#8796ab]…and %d more[/color]" % (_sel.size() - 4))
			break
		var u: Dictionary = Game.space.unit_by_id(b, id)
		if u.is_empty():
			continue
		var o: String = {"attack": "attacking", "hold": "holding", "focus": "focus fire", "move": "moving", "retreat": "retreating", "rescue": "collecting pods"}.get(u.order.type, "")
		var sh := " [color=#7fb8ff]S %d%%[/color]" % int(100 * u.shield / u.max_shield) if u.max_shield > 0.0 else ""
		info.append("[b]%s[/b] [color=#8796ab]%s[/color]\n   [color=#8fdc8f]H %d%%[/color]%s" % [u.name, o, int(100 * u.hull / u.max_hull), sh])
	if info.is_empty():
		info.append("[color=#8796ab]Select a ship. Your captains fight on their own (attack nearest) when you're away.[/color]")
	if not b.pods.is_empty():
		info.append("[color=#ffe9a0]%d escape pods drifting towards %s[/color]" % [b.pods.size(), "the planet" if b.planet else "the nearest world"])
	_info.text = "\n".join(info)
	_update_abilities(b)


## One button per ability among the selected ships; it fires on every
## selected ship that has it ready.
func _update_abilities(b: Dictionary) -> void:
	var groups := {}   # ability id -> {ab, ready: [units], wait}
	for id in _sel:
		var u: Dictionary = Game.space.unit_by_id(b, id)
		if u.is_empty() or u.hull <= 0.0:
			continue
		for ab in Galaxy.ABILITIES.get(u.kind, []):
			var gp: Dictionary = groups.get(ab.id, {"ab": ab, "ready": [], "wait": INF})
			var wait: float = Game.space.ability_wait(b, u, ab)
			if wait <= 0.0:
				gp.ready.append(u)
			gp.wait = minf(gp.wait, wait)
			groups[ab.id] = gp
	var sig := ""
	for k in groups:
		sig += "%s%d%d|" % [k, groups[k].ready.size(), int(groups[k].wait / 60.0)]
	if sig == _ab_sig:
		return
	_ab_sig = sig
	for c in _abilities.get_children():
		c.queue_free()
	if groups.is_empty():
		return
	_abilities.add_child(UITheme.label("ABILITIES", 14, UITheme.ORANGE))
	for k in groups:
		var gp: Dictionary = groups[k]
		var ready: Array = gp.ready
		var label: String = gp.ab.name if ready.size() <= 1 else "%s ×%d" % [gp.ab.name, ready.size()]
		if ready.is_empty():
			label += "  (%s)" % Game.duration_text(gp.wait)
		var bt := UITheme.button(label, func():
			for u in ready:
				Game.space.use_ability(b, u, k)
			Sfx.play("ui_confirm")
			_ab_sig = "")
		bt.disabled = ready.is_empty()
		bt.tooltip_text = gp.ab.get("about", "")
		bt.clip_text = true
		_abilities.add_child(bt)


func _strength(list: Array) -> String:
	var hp := 0.0
	var mx := 0.0
	for u in list:
		hp += u.hull + u.shield
		mx += u.max_hull + u.max_shield
	if mx <= 0.0:
		return "0%"
	return "%d%%" % int(100.0 * hp / mx)


func _draw_overlay() -> void:
	var b: Dictionary = Game.battles.get(key, {})
	if b.is_empty():
		return
	for u in Game.space.alive(b):
		if not _units.has(u.id) or _cam.is_position_behind(_units[u.id].node.position):
			continue
		var p := _screen(u)
		var w: float = clampf(Game.space.stats(u.kind).size * 60.0, 26.0, 90.0) * (22.0 / _dist)
		w = clampf(w, 22.0, 110.0)
		var top := p + Vector2(-w * 0.5, -w * 0.45 - 12.0)
		var hf: float = u.hull / u.max_hull
		var col := Color("6fd36f") if hf > 0.6 else Color("e9b824") if hf > 0.3 else Color("e05a5a")
		_overlay.draw_rect(Rect2(top, Vector2(w, 5)), Color(0, 0, 0, 0.6))
		_overlay.draw_rect(Rect2(top, Vector2(w * hf, 5)), col)
		if u.max_shield > 0.0:
			_overlay.draw_rect(Rect2(top + Vector2(0, -4), Vector2(w * u.shield / u.max_shield, 3)), Color("4fa8ff"))
		if _sel.has(u.id) or (u.side != Game.REPUBLIC and _dist < 20.0):
			_overlay.draw_string(UITheme.font(), top + Vector2(0, -8), u.name, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(1, 1, 1, 0.85))
	if _dragging:
		var m := get_viewport().get_mouse_position()
		var r := Rect2(_drag_from, m - _drag_from).abs()
		if r.size.length() > 8.0:
			_overlay.draw_rect(r, Color(1.0, 0.85, 0.3, 0.12))
			_overlay.draw_rect(r, Color(1.0, 0.85, 0.3, 0.7), false, 1.0)


func _show_result() -> void:
	if _result.visible:
		return
	for c in _result.get_children():
		c.queue_free()
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	_result.add_child(col)
	var won := false
	for u in _units.values():
		if u.side == Game.REPUBLIC and u.node.visible:
			won = true
	col.add_child(UITheme.label("SPACE BATTLE WON" if won else "SPACE BATTLE LOST", 26, UITheme.ORANGE))
	col.add_child(UITheme.label("Check the holotable for what's next." if won else "Survivors are falling back.", 15, UITheme.TEXT, true))
	col.add_child(UITheme.button("Back to the holotable", close))
	_result.show()
