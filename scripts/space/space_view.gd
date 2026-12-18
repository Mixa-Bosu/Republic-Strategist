extends Node3D

const GS := preload("res://scripts/game_state.gd")   # for its static helpers
## The fullscreen space battle map: slow, real time, like a classic space RTS.
## The fight itself runs in Game.space (space_combat.gd) whether this is open
## or not; this only draws it and passes on your orders.
##
## Two modes:
##   battle  - a live fight (siege, defence, pirates).
##   defence - planning screen for one of your worlds: place your ships, pick
##             a formation and each ship's doctrine for when the enemy comes.
##
## Left-click or drag a box to select your ships. Right-click an enemy to focus
## fire, right-click space to move (a marker shows where). WASD / middle-drag
## to pan, wheel to zoom, 1-5 fire abilities, Esc closes.

signal closed

const K := 0.01                       # world metres per map unit
const PV := preload("res://scripts/planet_view.gd")
const SC := preload("res://scripts/space_combat.gd")
const SIDE_COL := {"republic": Color("4fa8ff"), "cis": Color("ff4a3a"), "hutt": Color("b86cff"), "pirate": Color("ff8a2a")}
const FRIEND := Color("5fe08a")
const FOE := Color("ff5a4a")
const CARD_H := 206.0
const MINIMAP := Vector2(236, 158)

var key := ""
var mode := "battle"
var _preview := {}     # defence mode: a fake battle dict holding your ships
var _cam: Camera3D
var _focus := Vector3(0, 0, -4)
var _dist := 24.0
var _pitch := 40.0
var _units := {}       # unit id -> {node, model, kind, side}
var _pods := []        # pod nodes
var _bolts := []       # {node, from, to, t, dur}
var _fire_cd := {}     # unit id -> seconds to next visible shot
var _sel := {}         # unit id -> true
var _markers := []     # {pos: Vector3, t, col, kind}
var _drag_from := Vector2.ZERO
var _dragging := false
var _drag_units := false   # defence mode: dragging selected ships around
var _drag_last := Vector2.ZERO
var _panning := false
var _ui: CanvasLayer
var _overlay: Control
var _title: Label
var _clock: Label
var _strength: Control
var _log: RichTextLabel
var _log_head: Label
var _result: PanelContainer
var _planet: Node3D
var _time := 0.0
var _last_sig := ""

# Bottom-left unit card
var _card: PanelContainer
var _card_vp: SubViewport
var _card_spin: Node3D
var _card_kind := ""
var _card_name: Label
var _card_class: Label
var _card_bars: Control
var _card_status: Label
var _cmd_row: HBoxContainer
var _ab_panel: PanelContainer
var _ab_row: HBoxContainer
var _ab_title: Label
var _ab_buttons := []      # [{btn, id}]
var _strip: HBoxContainer
var _strip_sig := ""
var _minimap: Control
var _auto_btn: IconButton
var _popup: PanelContainer
var _hint: Label
var _wheel: CommandWheel
var _wheel_uid := -1
var _pick_move := false     # the wheel's MOVE: next left click sets the destination
var _def_panel: PanelContainer
var _def_box: VBoxContainer
var _log_panel: PanelContainer


func _ready() -> void:
	visible = false
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.004, 0.005, 0.012)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.36, 0.38, 0.46)
	e.ambient_light_energy = 0.75
	e.glow_enabled = true
	e.glow_intensity = 0.9
	e.glow_bloom = 0.08
	env.environment = e
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-38, 150, 0)
	sun.light_energy = 1.45
	sun.light_color = Color(1.0, 0.95, 0.88)
	add_child(sun)
	var rim := DirectionalLight3D.new()
	rim.rotation_degrees = Vector3(-15, -20, 0)
	rim.light_energy = 0.45
	rim.light_color = Color(0.45, 0.6, 1.0)
	add_child(rim)
	_stars()
	_nebula()
	_sun_flare()
	_cam = Camera3D.new()
	_cam.fov = 50
	_cam.far = 600
	add_child(_cam)
	_build_ui()
	_update_cam()


## A distant star glowing at the edge of the field.
func _sun_flare() -> void:
	var q := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(70, 70)
	q.mesh = qm
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	var g := GradientTexture2D.new()
	g.fill = GradientTexture2D.FILL_RADIAL
	g.fill_from = Vector2(0.5, 0.5)
	g.fill_to = Vector2(1.0, 0.5)
	var grad := Gradient.new()
	grad.set_color(0, Color(1.0, 0.85, 0.6, 0.9))
	grad.add_point(0.08, Color(1.0, 0.7, 0.4, 0.45))
	grad.set_color(grad.get_point_count() - 1, Color(1.0, 0.5, 0.2, 0.0))
	g.gradient = grad
	m.albedo_texture = g
	q.material_override = m
	q.position = Vector3(-70, 10, 90)
	add_child(q)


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


func _make_planet(pid: String) -> void:
	_planet = Node3D.new()
	add_child(_planet)
	var kind: String = PV.GLOBE_OF.get(pid, "green")
	var model: Node3D = null
	if PV.GLOBE_MODELS.has(kind) and ResourceLoader.exists(PV.GLOBE_MODELS[kind]):
		model = Models.load_model([PV.GLOBE_MODELS[kind]])
	var r := 26.0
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
	_planet.position = to_world(SC.PLANET_POS) + Vector3(-30.0, -22.0, 34.0)
	_planet.rotation_degrees.y = 40.0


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




# ================================================================ open / close

## The battle (or, in defence mode, the planning preview) being shown.
func _data() -> Dictionary:
	if mode == "defence":
		return _preview
	return Game.battles.get(key, {})


func _clear() -> void:
	for id in _units:
		_units[id].node.queue_free()
	_units.clear()
	for p in _pods:
		p.queue_free()
	_pods.clear()
	_sel.clear()
	_markers.clear()
	_strip_sig = ""
	_last_sig = ""
	_close_popup()
	if _planet:
		_planet.queue_free()
		_planet = null


func open(k: String) -> void:
	mode = "battle"
	key = k
	_clear()
	var b: Dictionary = Game.battles.get(key, {})
	if b.is_empty():
		return
	if b.planet:
		_make_planet(b.pid)
	_title.text = ("SPACE BATTLE · %s" % b.label).to_upper()
	_auto_btn.active = b.get("auto", true)
	_auto_btn.visible = true
	_def_panel.visible = false
	_log_panel.visible = true
	_log_head.text = "BATTLE LOG"
	_result.hide()
	_show()
	var mine: Array = Game.space.alive(b, Game.REPUBLIC)
	if not mine.is_empty():
		_focus = to_world(mine[0].pos) + Vector3(0, 0, 4)
	_update_cam()


## The defence planner for one of your worlds.
func open_defence(pid: String) -> void:
	mode = "defence"
	key = pid
	_clear()
	_build_preview()
	_make_planet(pid)
	_title.text = ("DEFENCE PLAN · %s" % Game.planets[pid].name).to_upper()
	_auto_btn.visible = false
	_def_panel.visible = true
	_log_panel.visible = false
	_log_head.text = "DEFENCE PLAN"
	_result.hide()
	_rebuild_def_panel()
	_show()
	_focus = to_world(Vector2(1500, 1400))
	_update_cam()


func _show() -> void:
	visible = true
	_ui.visible = true
	_cam.make_current()


func _build_preview() -> void:
	var p: Dictionary = Game.planets[key]
	var plan: Dictionary = Game.defence_plan(key)
	var mine: Array = Game.armies_at(key, Game.REPUBLIC).filter(func(a): return a.get("ship", "") != "" and not Game.in_transit(a))
	var units: Array = Game.space._republic_units(mine, false, plan.get("formation", "line"), plan.get("layout", {}))
	var nb: int = Game.defence_of(key) - mine.filter(func(a): return a.get("ship", "") == "venator").size()
	for k in maxi(0, nb):
		units.append(Game.space._unit(Game.REPUBLIC, "battery", Vector2(700 + k * 400, 1750), {"doctrine": plan.get("battery_doctrine", "nearest"), "name": "Orbital battery"}))
	_preview = {"key": "defence_" + key, "pid": key, "kind": "plan", "label": p.name, "units": units, "pods": [],
		"log": [], "last": GS._now(), "started": GS._now(), "planet": true}


func close() -> void:
	visible = false
	_ui.visible = false
	_close_popup()
	closed.emit()


# ================================================================ ship models

func _make_unit(u: Dictionary) -> Dictionary:
	var node := Node3D.new()
	add_child(node)
	var size: float = SC.stats(u.kind).size * 3.0
	var model := _ship_model(u.kind, size)
	node.add_child(model)
	# Engine glow at the stern.
	if SC.stats(u.kind).speed > 0.0:
		var eg := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = size * 0.06
		sm.height = size * 0.12
		eg.mesh = sm
		var col: Color = Color(0.5, 0.75, 1.0) if u.side == Game.REPUBLIC else Color(1.0, 0.55, 0.3)
		eg.material_override = Models.glow(col, 0.9)
		eg.position = Vector3(0, 0, -size * 0.5)
		node.add_child(eg)
	node.position = to_world(u.pos)
	return {"node": node, "model": model, "side": u.side, "kind": u.kind, "size": size}


# ================================================================ every frame

func _process(delta: float) -> void:
	if not visible:
		return
	_time += delta
	var b := _data()
	if b.is_empty():
		_show_result()
		_update_bolts(delta)
		_overlay.queue_redraw()
		return
	for u in b.units:
		var alive: bool = u.hull > 0.0 and not u.gone
		if not _units.has(u.id):
			if not alive:
				continue
			_units[u.id] = _make_unit(u)
		var v: Dictionary = _units[u.id]
		if not alive:
			if v.node.visible:
				_explode(v.node.position, u.get("gone", false), v.size)
				v.node.visible = false
				_sel.erase(u.id)
			continue
		var target := to_world(u.pos)
		var old: Vector3 = v.node.position
		v.node.position = old.lerp(target, clampf(delta * (12.0 if mode == "defence" else 4.0), 0.0, 1.0))
		v.node.position.y = sin(_time * 0.7 + u.id) * 0.08
		var look := Vector3.ZERO
		var tgt: Dictionary = Game.space.unit_by_id(b, u.get("target", -1)) if mode == "battle" else {}
		if not tgt.is_empty():
			look = to_world(tgt.pos) - v.node.position
		var moved: Vector3 = target - old
		if moved.length() > 0.002:
			look = moved
		if mode == "defence":
			look = Vector3(0, 0, -1)   # face out, towards where they'll come from
		if look.length() > 0.01 and SC.stats(u.kind).speed > 0.0:
			v.node.rotation.y = lerp_angle(v.node.rotation.y, atan2(look.x, look.z), clampf(delta * 1.5, 0.0, 1.0))
		# Visible shots: a bolt every so often while the ship is firing.
		if u.get("firing", false) and not tgt.is_empty():
			_fire_cd[u.id] = _fire_cd.get(u.id, randf()) - delta
			if _fire_cd[u.id] <= 0.0:
				var fighter: bool = SC.stats(u.kind).get("fighter", false)
				_fire_cd[u.id] = randf_range(0.4, 1.3) if not fighter else randf_range(0.15, 0.4)
				var hot: bool = float(u.get("fx", {}).get("broadside", 0.0)) > b.last
				_bolt(v.node.position, to_world(tgt.pos), SIDE_COL.get(u.side, Color.WHITE), fighter)
				if hot:
					_bolt(v.node.position + Vector3(0.3, 0, 0), to_world(tgt.pos), SIDE_COL.get(u.side, Color.WHITE), false)
	if _wheel.visible:
		var wu: Dictionary = Game.space.unit_by_id(b, _wheel_uid)
		if wu.is_empty() or wu.hull <= 0.0 or wu.gone:
			_wheel.close()
		else:
			_wheel.center = _screen(wu)
			_wheel.items = _wheel_items(b, wu)
	_sync_pods(b)
	_update_bolts(delta)
	_update_hud(b)
	for m in _markers.duplicate():
		m.t += delta
		if m.t > 1.1:
			_markers.erase(m)
	_overlay.queue_redraw()
	_minimap.queue_redraw()
	_strength.queue_redraw()
	_card_bars.queue_redraw()
	_pan_keys(delta)
	if _card_spin:
		_card_spin.rotation.y += delta * 0.35


func _pan_keys(delta: float) -> void:
	if get_viewport().gui_get_focus_owner() is LineEdit:
		return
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
	# Lower and closer when zoomed in, more top-down when zoomed out.
	var pitch := deg_to_rad(lerpf(30.0, 58.0, clampf((_dist - 10.0) / 40.0, 0.0, 1.0)))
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


func _bolt(from: Vector3, to: Vector3, col: Color, small: bool) -> void:
	var mi := MeshInstance3D.new()
	var cm := CapsuleMesh.new()
	cm.radius = 0.025 if small else 0.045
	cm.height = 0.35 if small else 0.7
	mi.mesh = cm
	mi.material_override = Models.glow(col.lightened(0.35), 1.0)
	add_child(mi)
	var aim := to + Vector3(randf_range(-0.3, 0.3), 0, randf_range(-0.3, 0.3))
	mi.look_at_from_position(from, aim, Vector3.UP)
	mi.rotate_object_local(Vector3.RIGHT, PI / 2)
	_bolts.append({"node": mi, "from": from, "to": aim, "t": 0.0, "dur": maxf(0.25, from.distance_to(aim) / 20.0)})


func _update_bolts(delta: float) -> void:
	for bl in _bolts.duplicate():
		bl.t += delta
		var f: float = bl.t / bl.dur
		if f >= 1.0:
			bl.node.queue_free()
			_bolts.erase(bl)
			if randf() < 0.35:
				_spark(bl.to)
			continue
		bl.node.position = bl.from.lerp(bl.to, f)


## A little flash where a bolt hits.
func _spark(at: Vector3) -> void:
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.12
	sm.height = 0.24
	mi.mesh = sm
	mi.material_override = Models.glow(Color(1.0, 0.85, 0.55), 0.9)
	mi.position = at
	add_child(mi)
	var tw := create_tween()
	tw.tween_property(mi, "scale", Vector3.ONE * 2.2, 0.25)
	tw.parallel().tween_property(mi, "transparency", 1.0, 0.25)
	tw.tween_callback(mi.queue_free)


func _explode(at: Vector3, jumped: bool, size: float) -> void:
	for k in (1 if jumped else 3):
		var mi := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.4 * maxf(1.0, size * 0.5)
		sm.height = sm.radius * 2.0
		mi.mesh = sm
		mi.material_override = Models.glow(Color(0.6, 0.85, 1.0) if jumped else [Color(1.0, 0.6, 0.2), Color(1.0, 0.9, 0.6), Color(0.9, 0.3, 0.1)][k], 0.9)
		mi.position = at + Vector3(randf_range(-0.4, 0.4), 0, randf_range(-0.4, 0.4)) * size
		add_child(mi)
		var tw := create_tween()
		tw.tween_interval(k * 0.15)
		tw.tween_property(mi, "scale", Vector3.ONE * (0.3 if jumped else 3.5 - k * 0.6), 0.9)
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
				_dist = minf(52.0, _dist / 0.9)
				_update_cam()
			MOUSE_BUTTON_MIDDLE:
				_panning = event.pressed
			MOUSE_BUTTON_LEFT:
				_close_popup()
				if event.pressed:
					_drag_from = event.position
					_drag_last = event.position
					_dragging = true
					_drag_units = mode == "defence" and _unit_at(event.position, true) != -1 and _sel.has(_unit_at(event.position, true))
				else:
					_dragging = false
					if _drag_units:
						_drag_units = false
						_save_layout()
					elif _pick_move:
						_pick_move = false
						if _drag_from.distance_to(event.position) < 8.0:
							_move_to(event.position)
					else:
						var clicked := _unit_at(event.position, true) if _drag_from.distance_to(event.position) < 8.0 else -1
						if mode == "battle" and clicked != -1 and _sel.has(clicked) and _sel.size() == 1 and not event.shift_pressed:
							_open_wheel(clicked)
						else:
							_select(_drag_from, event.position, event.shift_pressed)
			MOUSE_BUTTON_RIGHT:
				if event.pressed:
					_close_popup()
					_command(event.position)
	elif event is InputEventMouseMotion:
		if _panning:
			_focus += Vector3(event.relative.x, 0, event.relative.y) * 0.0025 * _dist
			_clamp_focus()
			_update_cam()
		elif _dragging and _drag_units:
			var a = _ground(_drag_last)
			var c = _ground(event.position)
			_drag_last = event.position
			if a != null and c != null:
				var d: Vector2 = to_map(c) - to_map(a)
				for id in _sel:
					var u: Dictionary = Game.space.unit_by_id(_preview, id)
					if not u.is_empty() and SC.stats(u.kind).speed > 0.0:
						u.pos = (u.pos + d).clamp(Vector2(60, 60), SC.MAP - Vector2(60, 60))
	elif event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE:
			if _pick_move:
				_pick_move = false
			elif _popup and _popup.visible:
				_close_popup()
			else:
				close()
		elif event.keycode >= KEY_1 and event.keycode <= KEY_9:
			var i: int = event.keycode - KEY_1
			if i < _ab_buttons.size():
				_fire_ability(_ab_buttons[i].id)
		elif event.keycode == KEY_TAB:
			_cycle_selection()


func _screen(u: Dictionary) -> Vector2:
	return _cam.unproject_position(_units[u.id].node.position) if _units.has(u.id) else Vector2(-999, -999)


## World point on the battle plane under a screen position (or null).
func _ground(at: Vector2):
	var from := _cam.project_ray_origin(at)
	var dir := _cam.project_ray_normal(at)
	if absf(dir.y) < 0.001:
		return null
	return from + dir * (-from.y / dir.y)


func _unit_at(at: Vector2, mine: bool) -> int:
	var b := _data()
	if b.is_empty():
		return -1
	var best := -1
	var bd := 42.0
	for u in Game.space.alive(b, Game.REPUBLIC if mine else "enemy"):
		var d := _screen(u).distance_to(at)
		if d < bd:
			bd = d
			best = u.id
	return best


func _select(a: Vector2, c: Vector2, add: bool) -> void:
	var b := _data()
	if b.is_empty():
		return
	if not add:
		_sel.clear()
	var mine: Array = Game.space.alive(b, Game.REPUBLIC)
	if a.distance_to(c) < 8.0:
		var id := _unit_at(c, true)
		if id != -1:
			if add and _sel.has(id):
				_sel.erase(id)
			else:
				_sel[id] = true
		return
	var r := Rect2(a, c - a).abs()
	for u in mine:
		if r.has_point(_screen(u)) and (SC.stats(u.kind).speed > 0.0 or mode == "defence"):
			_sel[u.id] = true


func _cycle_selection() -> void:
	var b := _data()
	if b.is_empty():
		return
	var mine: Array = Game.space.alive(b, Game.REPUBLIC).filter(func(u): return not SC.stats(u.kind).get("fighter", false))
	if mine.is_empty():
		return
	var cur := -1
	for i in mine.size():
		if _sel.has(mine[i].id):
			cur = i
	_sel.clear()
	var u: Dictionary = mine[(cur + 1) % mine.size()]
	_sel[u.id] = true
	_focus = to_world(u.pos) + Vector3(0, 0, 3)
	_clamp_focus()
	_update_cam()


func _command(at: Vector2) -> void:
	var b := _data()
	if b.is_empty() or _sel.is_empty():
		return
	var hit = _ground(at)
	if hit == null:
		return
	if mode == "defence":
		# Move the selected group so its middle lands where you clicked.
		var mid := Vector2.ZERO
		var n := 0
		for id in _sel:
			var u: Dictionary = Game.space.unit_by_id(_preview, id)
			if not u.is_empty() and SC.stats(u.kind).speed > 0.0:
				mid += u.pos
				n += 1
		if n == 0:
			return
		mid /= n
		var d: Vector2 = to_map(hit) - mid
		for id in _sel:
			var u: Dictionary = Game.space.unit_by_id(_preview, id)
			if not u.is_empty() and SC.stats(u.kind).speed > 0.0:
				u.pos = (u.pos + d).clamp(Vector2(60, 60), SC.MAP - Vector2(60, 60))
		_markers.append({"pos": hit, "t": 0.0, "col": FRIEND, "kind": "move"})
		_save_layout()
		Sfx.play("ui_confirm")
		return
	var foe := _unit_at(at, false)
	if foe != -1:
		var fu: Dictionary = Game.space.unit_by_id(b, foe)
		_markers.append({"pos": _units[foe].node.position, "t": 0.0, "col": FOE, "kind": "attack", "unit": foe})
		_order_selected({"type": "focus", "target": fu.id})
		return
	var p := to_map(hit).clamp(Vector2.ZERO, SC.MAP)
	# Keep the group's shape: each ship moves by the same offset.
	var movers: Array = []
	var mid := Vector2.ZERO
	for id in _sel:
		var u: Dictionary = Game.space.unit_by_id(b, id)
		if not u.is_empty() and u.speed > 0.0:
			movers.append(u)
			mid += u.pos
	if movers.is_empty():
		return
	mid /= movers.size()
	for u in movers:
		var off: Vector2 = (u.pos - mid).limit_length(420.0)
		u.order = {"type": "move", "point": (p + off).clamp(Vector2.ZERO, SC.MAP)}
	_markers.append({"pos": hit, "t": 0.0, "col": FRIEND, "kind": "move"})
	Sfx.play("ui_confirm")


func _order_selected(order: Dictionary) -> void:
	var b := _data()
	if b.is_empty() or mode != "battle":
		return
	for id in _sel:
		var u: Dictionary = Game.space.unit_by_id(b, id)
		if not u.is_empty() and u.speed > 0.0:
			u.order = order.duplicate()
	Sfx.play("ui_confirm")


## Lines the selected ships (or the whole fleet) up in a formation, centred on
## where they are now, facing the enemy.
func _apply_formation(f: String) -> void:
	var b := _data()
	if b.is_empty():
		return
	var group: Array = []
	for u in Game.space.alive(b, Game.REPUBLIC):
		if SC.stats(u.kind).speed > 0.0 and not SC.stats(u.kind).get("fighter", false) and (_sel.is_empty() or _sel.has(u.id)):
			group.append(u)
	if group.is_empty():
		return
	group.sort_custom(func(x, y): return SC.stats(x.kind).size > SC.stats(y.kind).size)
	var mid := Vector2.ZERO
	for u in group:
		mid += u.pos
	mid /= group.size()
	var slots := Galaxy.formation_slots(f, group.size())
	var facing_down: bool = mode == "battle" and b.kind != "defence"
	for i in group.size():
		var off: Vector2 = slots[i]
		var spot: Vector2 = mid + (off if facing_down else Vector2(off.x, -off.y))
		spot = spot.clamp(Vector2(60, 60), SC.MAP - Vector2(60, 60))
		if mode == "defence":
			group[i].pos = spot
		else:
			group[i].order = {"type": "move", "point": spot}
		_markers.append({"pos": to_world(spot), "t": 0.0, "col": FRIEND, "kind": "move"})
	if mode == "defence":
		Game.defence_plan(key).formation = f
		_save_layout()
	Sfx.play("ui_confirm")


func _save_layout() -> void:
	if mode != "defence":
		return
	var plan: Dictionary = Game.defence_plan(key)
	var lay := {}
	for u in _preview.units:
		if u.has("army_id"):
			lay[str(u.army_id)] = u.pos
	plan.layout = lay
	Game.queue_save()


func _set_doctrine(d: String) -> void:
	var b := _data()
	var any := false
	for id in _sel:
		var u: Dictionary = Game.space.unit_by_id(b, id)
		if u.is_empty():
			continue
		u.doctrine = d
		any = true
		if u.has("army_id"):
			var a: Dictionary = Game.army_by_id(u.army_id)
			if not a.is_empty():
				a.doctrine = d
		elif u.kind == "battery" and mode == "defence":
			Game.defence_plan(key).battery_doctrine = d
			for x in _preview.units:
				if x.kind == "battery":
					x.doctrine = d
	if any:
		Game.queue_save()
		Sfx.play("ui_confirm")
	_last_sig = ""


# ---- command wheel (Zero Company style): orders + abilities around a ship

func _open_wheel(id: int) -> void:
	var b := _data()
	var u: Dictionary = Game.space.unit_by_id(b, id)
	if u.is_empty() or mode != "battle":
		return
	_close_popup()
	_sel.clear()
	_sel[id] = true
	_wheel_uid = id
	_wheel.open_at(_screen(u), String(u.name), _wheel_items(b, u))
	Sfx.play("ui_click")


func _wheel_items(b: Dictionary, u: Dictionary) -> Array:
	var out := []
	var o: String = u.order.get("type", "attack")
	if u.speed > 0.0:
		out.append({"id": "move", "icon": "move", "title": "Move", "kind": "Order", "about": "Pick a spot on the map. The ship flies there and holds, firing at anything in range.", "active": o == "move"})
		out.append({"id": "attack", "icon": "attack", "title": "Engage", "kind": "Order", "about": "Fight on its own, picking targets by its doctrine.", "active": o == "attack"})
		out.append({"id": "hold", "icon": "hold", "title": "Hold position", "kind": "Order", "about": "Stop and hold here. Still shoots whatever comes into range.", "active": o == "hold"})
		if u.get("rescue", false):
			out.append({"id": "pods", "icon": "pods", "title": "Collect pods", "kind": "Order", "about": "Scoop up drifting escape pods before the enemy takes them prisoner.", "active": o == "rescue"})
		out.append({"id": "retreat", "icon": "retreat", "title": "Retreat", "kind": "Order", "about": "Jump out of the battle. The ship survives but leaves the fight for good.", "active": o == "retreat"})
	var doc: Dictionary = Galaxy.DOCTRINES.get(u.get("doctrine", "nearest"), Galaxy.DOCTRINES.nearest)
	out.append({"id": "doctrine", "icon": doc.icon, "title": "Doctrine: %s" % doc.name, "kind": "Tactics", "about": "How this ship picks targets on its own. Click to change. Now: %s" % doc.about})
	out.append({"id": "focus", "icon": "select", "title": "Focus camera", "kind": "View", "about": "Centre the camera on this ship."})
	var lvl: int = int(u.get("rep_level", 0))
	for e in Galaxy.SHIP_ABILITIES.get(u.kind, []):
		var ab: Dictionary = Galaxy.AB[e[0]]
		var locked: bool = int(e[1]) > lvl
		var it := {"id": "ab:" + String(e[0]), "icon": ab.icon, "title": ab.name, "kind": "Ability", "about": ab.about, "ring": 1, "locked": locked}
		if locked:
			it.about += "\nUnlocks when the ship is %s." % Game.REP_NAMES[int(e[1])]
		else:
			var abd := {"id": e[0]}
			abd.merge(ab)
			var wait: float = Game.space.ability_wait(b, u, abd)
			it.ready = wait <= 0.0
			it.wait = wait / float(ab.cd) if wait > 0.0 else 0.0
			it.wait_text = _short_time(wait) if wait > 0.0 else ""
			it.active = float(u.get("fx", {}).get(e[0], 0.0)) > b.last
		out.append(it)
	return out


func _wheel_picked(it: Dictionary) -> void:
	var id := String(it.id)
	if id.begins_with("ab:"):
		_fire_ability(id.substr(3))
		return
	match id:
		"move":
			_pick_move = true
		"attack":
			_order_selected({"type": "attack"})
		"hold":
			_order_selected({"type": "hold"})
		"pods":
			_order_selected({"type": "rescue"})
		"retreat":
			_order_selected({"type": "retreat"})
		"doctrine":
			_open_doctrines(_card)
		"focus":
			var u: Dictionary = Game.space.unit_by_id(_data(), _wheel_uid)
			if not u.is_empty():
				_focus = to_world(u.pos) + Vector3(0, 0, 3)
				_clamp_focus()
				_update_cam()


func _move_to(at: Vector2) -> void:
	_command(at)   # same as a right-click: ground = move there, enemy = attack it


func _fire_ability(id: String) -> void:
	var b := _data()
	if b.is_empty() or mode != "battle":
		return
	var fired := false
	for sid in _sel:
		var u: Dictionary = Game.space.unit_by_id(b, sid)
		if not u.is_empty() and Game.space.use_ability(b, u, id):
			fired = true
	if fired:
		Sfx.play("ui_confirm")
	_last_sig = ""


# ================================================================ HUD

func _panel_style(border := Color(UITheme.LINE, 0.55), pad := 10) -> StyleBoxFlat:
	var s := UITheme.frame(Color(0.012, 0.03, 0.06, 0.88), border, pad)
	return s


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
	_overlay = Control.new()
	UITheme.fill(_overlay)
	_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay.draw.connect(_draw_overlay)
	root.add_child(_overlay)

	# ---- top left: where and how long
	var top := PanelContainer.new()
	top.add_theme_stylebox_override("panel", _panel_style(Color(UITheme.ORANGE, 0.7), 12))
	top.position = Vector2(12, 10)
	top.custom_minimum_size = Vector2(440, 0)
	root.add_child(top)
	var tcol := VBoxContainer.new()
	tcol.add_theme_constant_override("separation", 0)
	top.add_child(tcol)
	_title = UITheme.label("", 22, UITheme.ORANGE)
	_title.clip_text = true
	_title.custom_minimum_size.x = 410
	tcol.add_child(_title)
	_clock = UITheme.label("", 13, UITheme.MUTED, true)
	_clock.custom_minimum_size.x = 410
	tcol.add_child(_clock)

	# ---- top centre: strength of each side
	_strength = Control.new()
	_strength.anchor_left = 0.5
	_strength.anchor_right = 0.5
	_strength.offset_left = -150
	_strength.offset_right = 150
	_strength.offset_top = 18
	_strength.offset_bottom = 66
	_strength.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_strength.draw.connect(_draw_strength)
	root.add_child(_strength)

	# ---- top right: back + auto
	var tr := HBoxContainer.new()
	tr.anchor_left = 1
	tr.anchor_right = 1
	tr.offset_left = -330
	tr.offset_right = -12
	tr.offset_top = 10
	tr.alignment = BoxContainer.ALIGNMENT_END
	tr.add_theme_constant_override("separation", 8)
	root.add_child(tr)
	_auto_btn = IconButton.new("auto", "Captains use abilities on their own (click to toggle).", 46)
	_auto_btn.caption = "AUTO"
	_auto_btn.pressed.connect(func():
		var b: Dictionary = Game.battles.get(key, {})
		if not b.is_empty():
			b.auto = not b.get("auto", true)
			_auto_btn.active = b.auto
			_toast("Captains will use abilities on their own." if b.auto else "Abilities are yours to fire."))
	tr.add_child(_auto_btn)
	var back := UITheme.button("◀ Holotable", close)
	back.custom_minimum_size.y = 46
	tr.add_child(back)

	# ---- right: battle log
	var logbg := PanelContainer.new()
	logbg.add_theme_stylebox_override("panel", _panel_style(Color(UITheme.LINE, 0.35), 10))
	logbg.anchor_left = 1
	logbg.anchor_right = 1
	logbg.offset_left = -340
	logbg.offset_right = -12
	logbg.offset_top = 66
	logbg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(logbg)
	var logp := VBoxContainer.new()
	logp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	logbg.add_child(logp)
	_log_panel = logbg
	_log_head = UITheme.label("BATTLE LOG", 15, UITheme.ORANGE)
	logp.add_child(_log_head)
	var rule := ColorRect.new()
	rule.color = Color(UITheme.ORANGE, 0.5)
	rule.custom_minimum_size = Vector2(0, 1)
	logp.add_child(rule)
	_log = RichTextLabel.new()
	_log.bbcode_enabled = true
	_log.fit_content = true
	_log.scroll_active = false
	_log.custom_minimum_size.x = 306
	_log.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_log.add_theme_font_size_override("normal_font_size", 13)
	logp.add_child(_log)

	# ---- right: defence planner panel (defence mode only)
	_def_panel = PanelContainer.new()
	_def_panel.add_theme_stylebox_override("panel", _panel_style(Color(UITheme.ORANGE, 0.6), 12))
	_def_panel.anchor_left = 1
	_def_panel.anchor_right = 1
	_def_panel.offset_left = -330
	_def_panel.offset_right = -12
	_def_panel.offset_top = 66
	_def_panel.anchor_bottom = 1
	_def_panel.offset_bottom = -12 - MINIMAP.y - 20
	_def_panel.visible = false
	root.add_child(_def_panel)
	var dscroll := ScrollContainer.new()
	dscroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_def_panel.add_child(dscroll)
	_def_box = VBoxContainer.new()
	_def_box.add_theme_constant_override("separation", 8)
	_def_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dscroll.add_child(_def_box)

	# ---- bottom left: abilities bar above the unit card
	_ab_panel = PanelContainer.new()
	_ab_panel.add_theme_stylebox_override("panel", _panel_style(Color(UITheme.LINE, 0.5), 8))
	_ab_panel.anchor_top = 1
	_ab_panel.anchor_bottom = 1
	_ab_panel.offset_left = 12
	_ab_panel.offset_top = -12 - CARD_H - 8 - 96
	_ab_panel.offset_bottom = -12 - CARD_H - 8
	root.add_child(_ab_panel)
	var abcol := VBoxContainer.new()
	abcol.add_theme_constant_override("separation", 4)
	_ab_panel.add_child(abcol)
	_ab_title = UITheme.label("ABILITIES", 12, UITheme.ORANGE)
	abcol.add_child(_ab_title)
	_ab_row = HBoxContainer.new()
	_ab_row.add_theme_constant_override("separation", 6)
	abcol.add_child(_ab_row)

	# ---- bottom left: the unit card (3D model, name, bars, orders)
	_card = PanelContainer.new()
	_card.add_theme_stylebox_override("panel", _panel_style(Color(UITheme.ORANGE, 0.65), 8))
	_card.anchor_top = 1
	_card.anchor_bottom = 1
	_card.offset_left = 12
	_card.offset_right = 12 + 470
	_card.offset_top = -12 - CARD_H
	_card.offset_bottom = -12
	root.add_child(_card)
	var crow := HBoxContainer.new()
	crow.add_theme_constant_override("separation", 10)
	_card.add_child(crow)
	var svc := SubViewportContainer.new()
	svc.custom_minimum_size = Vector2(176, 176)
	svc.stretch = true
	crow.add_child(svc)
	_card_vp = SubViewport.new()
	_card_vp.size = Vector2i(176, 176)
	_card_vp.own_world_3d = true
	_card_vp.transparent_bg = true
	svc.add_child(_card_vp)
	var ccam := Camera3D.new()
	ccam.position = Vector3(0, 1.3, 2.9)
	ccam.fov = 38
	_card_vp.add_child(ccam)
	ccam.look_at(Vector3.ZERO)
	var csun := DirectionalLight3D.new()
	csun.rotation_degrees = Vector3(-40, 30, 0)
	csun.light_energy = 1.5
	_card_vp.add_child(csun)
	var cfill := DirectionalLight3D.new()
	cfill.rotation_degrees = Vector3(-15, 200, 0)
	cfill.light_energy = 0.5
	cfill.light_color = Color(0.5, 0.7, 1.0)
	_card_vp.add_child(cfill)
	var grid := MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = 1.25
	disc.bottom_radius = 1.25
	disc.height = 0.01
	grid.mesh = disc
	grid.material_override = Models.glow(Color(0.3, 0.6, 1.0), 0.12)
	grid.position.y = -0.55
	_card_vp.add_child(grid)
	_card_spin = Node3D.new()
	_card_vp.add_child(_card_spin)
	var info := VBoxContainer.new()
	info.add_theme_constant_override("separation", 3)
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	crow.add_child(info)
	_card_name = UITheme.label("", 19, UITheme.TEXT)
	_card_name.clip_text = true
	_card_name.custom_minimum_size.x = 260
	info.add_child(_card_name)
	_card_class = UITheme.label("", 12, UITheme.GOLD, true)
	_card_class.custom_minimum_size.x = 260
	info.add_child(_card_class)
	_card_bars = Control.new()
	_card_bars.custom_minimum_size = Vector2(260, 34)
	_card_bars.draw.connect(_draw_card_bars)
	info.add_child(_card_bars)
	_card_status = UITheme.label("", 12, UITheme.MUTED, true)
	_card_status.custom_minimum_size = Vector2(260, 36)
	info.add_child(_card_status)
	var gap := Control.new()
	gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	info.add_child(gap)
	_cmd_row = HBoxContainer.new()
	_cmd_row.add_theme_constant_override("separation", 5)
	info.add_child(_cmd_row)

	# ---- bottom centre: your ships, one card each
	var stripp := PanelContainer.new()
	stripp.add_theme_stylebox_override("panel", _panel_style(Color(UITheme.LINE, 0.4), 6))
	stripp.anchor_top = 1
	stripp.anchor_bottom = 1
	stripp.anchor_right = 1
	stripp.offset_left = 12 + 470 + 10
	stripp.offset_right = -12 - MINIMAP.x - 10
	stripp.offset_top = -12 - 92
	stripp.offset_bottom = -12
	root.add_child(stripp)
	var sscroll := ScrollContainer.new()
	sscroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	stripp.add_child(sscroll)
	_strip = HBoxContainer.new()
	_strip.add_theme_constant_override("separation", 6)
	sscroll.add_child(_strip)

	# ---- bottom right: minimap
	var mmp := PanelContainer.new()
	mmp.add_theme_stylebox_override("panel", _panel_style(Color(UITheme.ORANGE, 0.55), 4))
	mmp.anchor_left = 1
	mmp.anchor_right = 1
	mmp.anchor_top = 1
	mmp.anchor_bottom = 1
	mmp.offset_left = -12 - MINIMAP.x - 8
	mmp.offset_right = -12
	mmp.offset_top = -12 - MINIMAP.y - 8
	mmp.offset_bottom = -12
	root.add_child(mmp)
	_minimap = Control.new()
	_minimap.custom_minimum_size = MINIMAP
	_minimap.draw.connect(_draw_minimap)
	_minimap.gui_input.connect(_minimap_input)
	mmp.add_child(_minimap)

	_hint = UITheme.label("", 12, Color(UITheme.MUTED, 0.85))
	_hint.anchor_left = 0.5
	_hint.anchor_right = 0.5
	_hint.offset_left = -300
	_hint.offset_right = 300
	_hint.offset_top = 78
	_hint.offset_bottom = 96
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(_hint)

	_popup = PanelContainer.new()
	_popup.add_theme_stylebox_override("panel", _panel_style(Color(UITheme.ORANGE, 0.8), 10))
	_popup.visible = false
	root.add_child(_popup)

	_wheel = CommandWheel.new()
	_wheel.picked.connect(_wheel_picked)
	root.add_child(_wheel)

	_result = PanelContainer.new()
	_result.anchor_left = 0.5
	_result.anchor_right = 0.5
	_result.anchor_top = 0.35
	_result.offset_left = -240
	_result.offset_right = 240
	_result.add_theme_stylebox_override("panel", UITheme.box(Color(0.02, 0.025, 0.03, 0.96), UITheme.ORANGE, 0, 18))
	_result.hide()
	root.add_child(_result)
	Sfx.wire_buttons(root)


func _toast(text: String) -> void:
	Game.message.emit(text)


func _primary(b: Dictionary) -> Dictionary:
	for id in _sel:
		var u: Dictionary = Game.space.unit_by_id(b, id)
		if not u.is_empty() and u.hull > 0.0 and not u.gone:
			return u
	return {}


func _update_hud(b: Dictionary) -> void:
	if mode == "battle":
		var stage := "STAGE 1 OF 3 · SPACE" if b.kind == "siege" else "DEFENDING" if b.kind == "defence" else "PIRATE RAID" if b.kind == "pirate" else "ENGAGEMENT"
		_clock.text = "%s  ·  fighting for %s  ·  about %s left" % [stage, GS.duration_text(GS._now() - float(b.started)), GS.duration_text(Game.space.time_left(b))]
		var lines := []
		for l in b.log.slice(0, 7):
			lines.append(l.text)
		_log.text = "\n".join(lines)
		_hint.text = "MOVE: left-click where the ship should go   ·   Esc: cancel" if _pick_move else "Click a ship or its picture: command wheel   ·   Right-click: move / attack   ·   Tab: next"
	else:
		var p: Dictionary = Game.planets[key]
		_clock.text = "Your ships here wait in this layout. When the enemy comes, the battle starts like this."
		_log.text = ""
		_hint.text = "Drag selected ships to place them   ·   Right-click: move them   ·   Plan on the right"
	var u := _primary(b)
	var sig := "%s|%s|%d|%s" % [mode, str(u.get("id", -1)), _sel.size(), u.get("doctrine", "")]
	if sig != _last_sig:
		_last_sig = sig
		_rebuild_card(b, u)
	_update_card(b, u)
	_update_abilities(b)
	_update_strip(b)


# ---- unit card

func _rebuild_card(b: Dictionary, u: Dictionary) -> void:
	for c in _cmd_row.get_children():
		c.queue_free()
	var kind: String = u.get("kind", "")
	if kind != _card_kind:
		_card_kind = kind
		for c in _card_spin.get_children():
			c.queue_free()
		if kind != "":
			var m := _ship_model(kind, 2.2)
			_card_spin.add_child(m)
	if u.is_empty():
		_card_name.text = "NO SHIP SELECTED"
		_card_class.text = "Click one of your ships, or drag a box around several."
		_card_status.text = ""
		return
	if mode == "battle" and u.speed > 0.0:
		_cmd(_cmd_row, "attack", "Attack (engage by doctrine)", func(): _order_selected({"type": "attack"}))
		_cmd(_cmd_row, "hold", "Hold position", func(): _order_selected({"type": "hold"}))
		_cmd(_cmd_row, "pods", "Collect escape pods", func(): _order_selected({"type": "rescue"}))
		_cmd(_cmd_row, "retreat", "Retreat: jump out of the battle", func(): _order_selected({"type": "retreat"}))
	var dbtn := _cmd(_cmd_row, Galaxy.DOCTRINES.get(u.get("doctrine", "nearest"), Galaxy.DOCTRINES.nearest).icon, "Doctrine: how this ship picks targets", Callable())
	dbtn.pressed.connect(func(): _open_doctrines(dbtn))
	dbtn.accent = UITheme.GOLD
	if SC.stats(kind).speed > 0.0 and not SC.stats(kind).get("fighter", false):
		var fbtn := _cmd(_cmd_row, "formation", "Formation", Callable())
		fbtn.pressed.connect(func(): _open_formations(fbtn))


func _cmd(row: HBoxContainer, icon: String, tip: String, fn: Callable) -> IconButton:
	var bt := IconButton.new(icon, tip, 44)
	if fn.is_valid():
		bt.pressed.connect(fn)
	row.add_child(bt)
	return bt


func _update_card(b: Dictionary, u: Dictionary) -> void:
	if u.is_empty():
		return
	var n := _sel.size()
	_card_name.text = (String(u.name) + ("  +%d" % (n - 1) if n > 1 else "")).to_upper()
	var cls: String = SC.stats(u.kind).name
	var rep := ""
	if u.side != Game.REPUBLIC:
		var el: int = int(u.get("rep_level", 0))
		rep = "  ·  %s %s crew" % ["★".repeat(el) + "☆".repeat(4 - el), Galaxy.ENEMY_RANKS[el]]
	elif u.has("army_id"):
		var a: Dictionary = Game.army_by_id(u.army_id)
		if not a.is_empty():
			rep = "  ·  %s %s" % ["★".repeat(Game.ship_rep_level(a)) + "☆".repeat(4 - Game.ship_rep_level(a)), Game.ship_rep_name(a)]
	_card_class.text = cls + rep
	var o: String = {"attack": "Engaging", "hold": "Holding position", "focus": "Focus fire", "move": "Moving", "retreat": "Retreating", "rescue": "Collecting pods"}.get(u.order.type, "")
	if mode == "defence":
		o = "On station"
	var doc: Dictionary = Galaxy.DOCTRINES.get(u.get("doctrine", "nearest"), Galaxy.DOCTRINES.nearest)
	var fx := []
	for k in u.get("fx", {}):
		if float(u.fx[k]) > float(b.get("last", 0.0)) and Galaxy.AB.has(k):
			fx.append(Galaxy.AB[k].name)
	_card_status.text = "%s  ·  %s%s" % [o, doc.name, ("\n" + ", ".join(fx)) if not fx.is_empty() else ""]


func _draw_card_bars() -> void:
	var b := _data()
	var u := _primary(b) if not b.is_empty() else {}
	if u.is_empty():
		return
	var w := _card_bars.size.x
	var f := UITheme.font()
	var hf: float = u.hull / u.max_hull
	_card_bars.draw_string(f, Vector2(0, 11), "HULL", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, UITheme.MUTED)
	_card_bars.draw_rect(Rect2(46, 3, w - 92, 9), Color(0, 0, 0, 0.6))
	_card_bars.draw_rect(Rect2(46, 3, (w - 92) * hf, 9), Color("6fd36f") if hf > 0.6 else Color("e9b824") if hf > 0.3 else Color("e05a5a"))
	_card_bars.draw_string(f, Vector2(w - 40, 12), "%d%%" % int(hf * 100), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, UITheme.TEXT)
	if u.max_shield > 0.0:
		var sf: float = u.shield / u.max_shield
		_card_bars.draw_string(f, Vector2(0, 28), "SHIELD", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, UITheme.MUTED)
		_card_bars.draw_rect(Rect2(46, 20, w - 92, 9), Color(0, 0, 0, 0.6))
		_card_bars.draw_rect(Rect2(46, 20, (w - 92) * sf, 9), Color("4fa8ff"))
		_card_bars.draw_string(f, Vector2(w - 40, 29), "%d%%" % int(sf * 100), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, UITheme.TEXT)


# ---- abilities bar

func _update_abilities(b: Dictionary) -> void:
	# Every ability among the selected ships, locked ones too (so you can see
	# what reputation will unlock).
	var groups := {}
	var order := []
	var lvl := 0
	for id in _sel:
		var u: Dictionary = Game.space.unit_by_id(b, id)
		if u.is_empty() or u.hull <= 0.0 or u.side != Game.REPUBLIC:
			continue
		lvl = maxi(lvl, int(u.get("rep_level", 0)))
		for ab in Galaxy.abilities_of(u.kind):
			if not groups.has(ab.id):
				groups[ab.id] = {"ab": ab, "ready": [], "wait": INF, "unlocked": false, "active": false}
				order.append(ab.id)
			var gp: Dictionary = groups[ab.id]
			if ab.lvl <= int(u.get("rep_level", 0)):
				gp.unlocked = true
				var wait: float = Game.space.ability_wait(b, u, ab) if mode == "battle" else 0.0
				if wait <= 0.0:
					gp.ready.append(u)
				gp.wait = minf(gp.wait, wait)
				if float(u.get("fx", {}).get(ab.id, 0.0)) > float(b.get("last", 0.0)):
					gp.active = true
	# Several ships selected: only what they can actually fire (no locked
	# clutter). One ship: everything, so you can see what's coming.
	var mine_sel := 0
	for id in _sel:
		var su: Dictionary = Game.space.unit_by_id(b, id)
		if not su.is_empty() and su.side == Game.REPUBLIC and su.hull > 0.0:
			mine_sel += 1
	if mine_sel > 1:
		order = order.filter(func(k): return groups[k].unlocked)
	order = order.slice(0, 9)
	var sig := ",".join(order)
	if sig != str(_ab_row.get_meta("sig", "")):
		_ab_row.set_meta("sig", sig)
		for c in _ab_row.get_children():
			c.queue_free()
		_ab_buttons.clear()
		var i := 0
		for k in order:
			var ab: Dictionary = groups[k].ab
			var bt := IconButton.new(ab.icon, "", 60)
			bt.hotkey = str(i + 1)
			bt.pressed.connect(_fire_ability.bind(k))
			_ab_row.add_child(bt)
			_ab_buttons.append({"btn": bt, "id": k})
			i += 1
	_ab_panel.visible = not order.is_empty()
	_ab_title.text = "ABILITIES" if mode == "battle" else "ABILITIES (USED IN BATTLE)"
	for e in _ab_buttons:
		var gp: Dictionary = groups.get(e.id, {})
		if gp.is_empty():
			continue
		var bt: IconButton = e.btn
		var ab: Dictionary = gp.ab
		bt.locked = not gp.unlocked
		bt.count = gp.ready.size()
		bt.active = gp.active
		bt.disabled = bt.locked or gp.ready.is_empty() or mode != "battle"
		var cd: float = float(ab.cd)
		bt.cooldown = 0.0 if gp.ready.size() > 0 or bt.locked or mode != "battle" else clampf(gp.wait / cd, 0.0, 1.0)
		bt.cooldown_text = "" if bt.cooldown <= 0.0 else _short_time(gp.wait)
		var tip := "%s\n%s" % [ab.name, ab.about]
		if bt.locked:
			tip += "\nUnlocks when the ship is %s." % Game.REP_NAMES[ab.lvl]
		else:
			tip += "\nCooldown %s." % GS.duration_text(cd)
		bt.tooltip_text = tip


func _short_time(sec: float) -> String:
	if sec >= 3600.0:
		return "%dh%02d" % [int(sec / 3600.0), int(fmod(sec, 3600.0) / 60.0)]
	return "%dm" % maxi(1, int(sec / 60.0))


# ---- fleet strip

func _update_strip(b: Dictionary) -> void:
	var mine: Array = Game.space.alive(b, Game.REPUBLIC).filter(func(u): return not SC.stats(u.kind).get("fighter", false))
	var sig := ""
	for u in mine:
		sig += "%d," % u.id
	if sig != _strip_sig:
		_strip_sig = sig
		for c in _strip.get_children():
			c.queue_free()
		for u in mine:
			# A small 3D model of the ship, not a line icon (Casper, v0.21).
			var bt := ShipButton.new(String(u.kind), String(u.name), 76)
			bt.caption = String(u.name).get_slice(" ", u.name.get_slice_count(" ") - 1).left(9)
			bt.accent = FRIEND
			var id: int = u.id
			bt.pressed.connect(func():
				if not Input.is_key_pressed(KEY_SHIFT):
					_sel.clear()
				_sel[id] = true
				if Input.is_key_pressed(KEY_CTRL) or bt.get_meta("last_click", 0.0) > _time - 0.4:
					var uu: Dictionary = Game.space.unit_by_id(_data(), id)
					if not uu.is_empty():
						_focus = to_world(uu.pos) + Vector3(0, 0, 3)
						_clamp_focus()
						_update_cam()
				elif not Input.is_key_pressed(KEY_SHIFT) and mode == "battle":
					_open_wheel(id)
				bt.set_meta("last_click", _time))
			bt.set_meta("uid", u.id)
			_strip.add_child(bt)
	for bt in _strip.get_children():
		var u: Dictionary = Game.space.unit_by_id(b, bt.get_meta("uid", -1))
		if u.is_empty():
			continue
		bt.active = _sel.has(u.id)
		bt.cooldown = 0.0
		bt.tooltip_text = "%s · hull %d%%" % [u.name, int(100 * u.hull / u.max_hull)]


# ---- popups (doctrine, formation)

func _close_popup() -> void:
	if _popup:
		_popup.visible = false


func _open_popup(anchor: Control, title: String, items: Array, on_pick: Callable, current: String) -> void:
	for c in _popup.get_children():
		c.queue_free()
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 4)
	_popup.add_child(col)
	col.add_child(UITheme.label(title, 14, UITheme.ORANGE))
	for it in items:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		col.add_child(row)
		var ib := IconButton.new(it.icon, it.about, 40)
		ib.active = it.id == current
		ib.pressed.connect(func():
			on_pick.call(it.id)
			_close_popup())
		row.add_child(ib)
		var txt := VBoxContainer.new()
		txt.add_theme_constant_override("separation", 0)
		row.add_child(txt)
		var nm := UITheme.button(it.name, func():
			on_pick.call(it.id)
			_close_popup())
		nm.flat = true
		nm.alignment = HORIZONTAL_ALIGNMENT_LEFT
		nm.add_theme_color_override("font_color", UITheme.ORANGE if it.id == current else UITheme.TEXT)
		txt.add_child(nm)
		var ab := UITheme.label(it.about, 11, UITheme.MUTED, true)
		ab.custom_minimum_size.x = 250
		txt.add_child(ab)
	_popup.reset_size()
	_popup.visible = true
	await get_tree().process_frame
	var r := anchor.get_global_rect()
	_popup.reset_size()
	_popup.position = Vector2(r.position.x, r.position.y - _popup.size.y - 8).clamp(Vector2(8, 8), get_viewport().get_visible_rect().size - _popup.size - Vector2(8, 8))


func _open_doctrines(anchor: Control) -> void:
	var b := _data()
	var u := _primary(b)
	var items := []
	for k in Galaxy.DOCTRINES:
		var d: Dictionary = Galaxy.DOCTRINES[k]
		items.append({"id": k, "icon": d.icon, "name": d.name, "about": d.about})
	_open_popup(anchor, "DOCTRINE", items, _set_doctrine, u.get("doctrine", "nearest"))


func _open_formations(anchor: Control) -> void:
	var items := []
	var icons := {"line": "move", "wedge": "formation", "column": "retreat", "wall": "shields", "ring": "station"}
	for k in Galaxy.FORMATIONS:
		var f: Dictionary = Galaxy.FORMATIONS[k]
		items.append({"id": k, "icon": icons.get(k, "formation"), "name": f.name, "about": f.about})
	var cur: String = Game.defence_plan(key).get("formation", "line") if mode == "defence" else ""
	_open_popup(anchor, "FORMATION" + (" (SELECTED SHIPS)" if not _sel.is_empty() else ""), items, _apply_formation, cur)


# ---- defence planner panel

func _rebuild_def_panel() -> void:
	for c in _def_box.get_children():
		c.queue_free()
	var plan: Dictionary = Game.defence_plan(key)
	var ships: Array = _preview.units.filter(func(u): return u.has("army_id"))
	var batteries: Array = _preview.units.filter(func(u): return u.kind == "battery")
	_def_box.add_child(UITheme.label("DEFENCE PLAN", 18, UITheme.ORANGE))
	_def_box.add_child(UITheme.label("GARRISON FLEET", 14, UITheme.GOLD))
	if ships.is_empty():
		_def_box.add_child(UITheme.label("No ships in orbit. Park ships here and they'll defend the world.", 13, UITheme.MUTED, true))
	for u in ships:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		_def_box.add_child(row)
		var ib := IconButton.new(SpaceIcons.ship_glyph(u.kind), "Select", 36)
		ib.accent = FRIEND
		var id: int = u.id
		ib.pressed.connect(func():
			_sel.clear()
			_sel[id] = true)
		row.add_child(ib)
		var txt := VBoxContainer.new()
		txt.add_theme_constant_override("separation", 0)
		row.add_child(txt)
		var nm := UITheme.label(u.name, 14, UITheme.TEXT)
		nm.clip_text = true
		nm.custom_minimum_size.x = 230
		txt.add_child(nm)
		txt.add_child(UITheme.label(Galaxy.DOCTRINES.get(u.get("doctrine", "nearest"), Galaxy.DOCTRINES.nearest).name, 11, UITheme.GOLD))
	if not batteries.is_empty():
		_def_box.add_child(UITheme.label("%d orbital batteries · %s" % [batteries.size(), Galaxy.DOCTRINES.get(plan.get("battery_doctrine", "nearest"), Galaxy.DOCTRINES.nearest).name], 12, UITheme.MUTED, true))
	var f: Dictionary = Galaxy.FORMATIONS.get(plan.get("formation", "line"), Galaxy.FORMATIONS.line)
	_def_box.add_child(UITheme.label("FORMATION", 14, UITheme.GOLD))
	var frow := HBoxContainer.new()
	frow.add_theme_constant_override("separation", 6)
	_def_box.add_child(frow)
	var icons := {"line": "move", "wedge": "formation", "column": "retreat", "wall": "shields", "ring": "station"}
	for k in Galaxy.FORMATIONS:
		var fb := IconButton.new(icons[k], "%s\n%s" % [Galaxy.FORMATIONS[k].name, Galaxy.FORMATIONS[k].about], 48)
		fb.active = plan.get("formation", "line") == k
		fb.pressed.connect(func():
			_sel.clear()
			_apply_formation(k)
			_rebuild_def_panel())
		frow.add_child(fb)
	_def_box.add_child(UITheme.label("%s: %s" % [f.name, f.about], 12, UITheme.MUTED, true))
	_def_box.add_child(UITheme.label("Select a ship (or a battery) and use the doctrine button on its card to choose how it fights.", 12, UITheme.MUTED, true))


# ---- minimap

func _mm(p: Vector2) -> Vector2:
	# Map (with a margin for the planet below) -> minimap pixels.
	var span := Vector2(SC.MAP.x + 400, SC.MAP.y + 900)
	return (p + Vector2(200, 200)) / span * MINIMAP


func _draw_minimap() -> void:
	var r := Rect2(Vector2.ZERO, MINIMAP)
	_minimap.draw_rect(r, Color(0.02, 0.06, 0.12, 0.95))
	for k in 6:
		var x := MINIMAP.x * k / 6.0
		_minimap.draw_line(Vector2(x, 0), Vector2(x, MINIMAP.y), Color(0.3, 0.6, 1.0, 0.08))
	for k in 5:
		var y := MINIMAP.y * k / 5.0
		_minimap.draw_line(Vector2(0, y), Vector2(MINIMAP.x, y), Color(0.3, 0.6, 1.0, 0.08))
	var b := _data()
	if b.is_empty():
		return
	if b.get("planet", false):
		var pc := _mm(SC.PLANET_POS)
		_minimap.draw_arc(pc, MINIMAP.x * 0.16, PI, TAU, 24, Color(0.4, 0.7, 1.0, 0.6), 2.0)
		_minimap.draw_circle(pc, MINIMAP.x * 0.16, Color(0.2, 0.4, 0.6, 0.25))
	var field := Rect2(_mm(Vector2.ZERO), _mm(SC.MAP) - _mm(Vector2.ZERO))
	_minimap.draw_rect(field, Color(0.4, 0.7, 1.0, 0.25), false, 1.0)
	for pod in b.pods:
		_minimap.draw_circle(_mm(pod.pos), 1.5, Color(1, 0.95, 0.7))
	for u in Game.space.alive(b):
		var col := FRIEND if u.side == Game.REPUBLIC else FOE
		var sz: float = clampf(SC.stats(u.kind).size * 3.0, 1.5, 5.0)
		if _sel.has(u.id):
			_minimap.draw_rect(Rect2(_mm(u.pos) - Vector2(sz + 2, sz + 2), Vector2(sz + 2, sz + 2) * 2), Color.WHITE, false, 1.0)
		_minimap.draw_rect(Rect2(_mm(u.pos) - Vector2(sz, sz), Vector2(sz, sz) * 2), col)
	# The camera's view on the battle plane.
	var vs := get_viewport().get_visible_rect().size
	var corners := []
	for c in [Vector2(0, 0), Vector2(vs.x, 0), vs, Vector2(0, vs.y)]:
		var hit = _ground(c)
		if hit == null:
			return
		corners.append(_mm(to_map(hit)))
	corners.append(corners[0])
	var box := PackedVector2Array([Vector2.ZERO, Vector2(MINIMAP.x, 0), MINIMAP, Vector2(0, MINIMAP.y)])
	for piece in Geometry2D.intersect_polyline_with_polygon(PackedVector2Array(corners), box):
		_minimap.draw_polyline(piece, Color(1, 1, 1, 0.75), 1.0)


func _minimap_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT \
			or event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
		var span := Vector2(SC.MAP.x + 400, SC.MAP.y + 900)
		var p: Vector2 = event.position / MINIMAP * span - Vector2(200, 200)
		_focus = to_world(p)
		_clamp_focus()
		_update_cam()


# ---- top strength bars

func _strength_of(list: Array) -> float:
	var hp := 0.0
	var mx := 0.0
	for u in list:
		hp += u.hull + u.shield
		mx += u.max_hull + u.max_shield
	return hp / mx if mx > 0.0 else 0.0


func _draw_strength() -> void:
	var b := _data()
	if b.is_empty() or mode != "battle":
		return
	var mine: Array = Game.space.alive(b, Game.REPUBLIC)
	var theirs: Array = Game.space.alive(b, "enemy")
	var w := _strength.size.x
	var f := UITheme.font()
	var half := w * 0.5 - 22
	var a := _strength_of(mine)
	var c := _strength_of(theirs)
	_strength.draw_rect(Rect2(-10, -4, w + 20, 56), Color(0.015, 0.02, 0.028, 0.82))
	_strength.draw_line(Vector2(-10, -4), Vector2(w + 10, -4), Color(UITheme.ORANGE, 0.6), 2.0)
	_strength.draw_rect(Rect2(0, 18, half, 12), Color(0, 0, 0, 0.6))
	_strength.draw_rect(Rect2(half * (1.0 - a), 18, half * a, 12), Color("4fa8ff"))
	_strength.draw_rect(Rect2(w - half, 18, half, 12), Color(0, 0, 0, 0.6))
	_strength.draw_rect(Rect2(w - half, 18, half * c, 12), FOE)
	_strength.draw_rect(Rect2(0, 18, half, 12), Color(UITheme.LINE, 0.5), false, 1.0)
	_strength.draw_rect(Rect2(w - half, 18, half, 12), Color(UITheme.LINE, 0.5), false, 1.0)
	_strength.draw_string(f, Vector2(0, 12), "REPUBLIC · %d SHIPS" % mine.size(), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("8cc8ff"))
	var t := "%d SHIPS · ENEMY" % theirs.size()
	_strength.draw_string(f, Vector2(w - f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x, 12), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("ff9a8a"))
	_strength.draw_string(f, Vector2(w * 0.5 - 8, 29), "VS", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, UITheme.MUTED)
	_strength.draw_string(f, Vector2(0, 45), "%d%%" % int(a * 100), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, UITheme.TEXT)
	var ct := "%d%%" % int(c * 100)
	_strength.draw_string(f, Vector2(w - f.get_string_size(ct, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x, 45), ct, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, UITheme.TEXT)


# ---- the 3D overlay: badges, bars, rings, markers

## A circle on the battle plane, seen through the camera (an ellipse).
func _ring(center: Vector3, radius: float, col: Color, width: float, gaps: bool) -> void:
	var n := 40
	var pts := PackedVector2Array()
	for i in n + 1:
		var a := TAU * i / n
		var w := center + Vector3(cos(a), 0, sin(a)) * radius
		if _cam.is_position_behind(w):
			return
		pts.append(_cam.unproject_position(w))
	if not gaps:
		_overlay.draw_polyline(pts, col, width, true)
		return
	# Four arcs with gaps, like a targeting reticle.
	for q in 4:
		var seg := PackedVector2Array()
		for i in range(q * 10 + 1, q * 10 + 9):
			seg.append(pts[i])
		_overlay.draw_polyline(seg, col, width, true)


func _draw_overlay() -> void:
	var b := _data()
	for m in _markers:
		var f: float = m.t / 1.1
		var pos: Vector3 = m.pos
		if m.has("unit") and _units.has(m.unit):
			pos = _units[m.unit].node.position
		var col: Color = Color(m.col, 1.0 - f)
		if m.kind == "move":
			_ring(pos, lerpf(1.2, 0.25, f), col, 2.0, false)
			_ring(pos, lerpf(0.7, 0.1, f), Color(col, col.a * 0.7), 1.5, false)
			if not _cam.is_position_behind(pos):
				var p := _cam.unproject_position(pos)
				for d in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
					_overlay.draw_line(p + d * (10.0 - 6.0 * f), p + d * (16.0 - 6.0 * f), col, 2.0)
		else:
			_ring(pos, lerpf(2.2, 1.2, f), col, 2.5, true)
	if b.is_empty():
		return
	# Target lines from your selected ships.
	if mode == "battle":
		for id in _sel:
			var u: Dictionary = Game.space.unit_by_id(b, id)
			if u.is_empty() or not _units.has(u.id):
				continue
			var t: Dictionary = Game.space.unit_by_id(b, u.get("target", -1))
			if u.order.type == "move":
				var to := to_world(u.order.point)
				if not _cam.is_position_behind(to):
					_dash(_screen(u), _cam.unproject_position(to), Color(FRIEND, 0.5))
			elif not t.is_empty() and t.hull > 0.0 and _units.has(t.id):
				_dash(_screen(u), _screen(t), Color(FOE, 0.45))
	for u in Game.space.alive(b):
		if not _units.has(u.id) or _cam.is_position_behind(_units[u.id].node.position):
			continue
		var v: Dictionary = _units[u.id]
		var mine: bool = u.side == Game.REPUBLIC
		var col := FRIEND if mine else FOE
		var fighter: bool = SC.stats(u.kind).get("fighter", false)
		if _sel.has(u.id):
			_ring(v.node.position, v.size * 0.6, Color(col, 0.95), 2.0, true)
		var p := _screen(u)
		# Badge + bars float above the ship.
		var lift := 26.0 + clampf(v.size * 140.0 / _dist, 0.0, 70.0)
		var bsz := 18.0 if not fighter else 13.0
		var bp := p + Vector2(-bsz * 0.5, -lift - bsz)
		_overlay.draw_rect(Rect2(bp, Vector2(bsz, bsz)), Color(0, 0, 0, 0.65))
		_overlay.draw_rect(Rect2(bp, Vector2(bsz, bsz)), Color(col, 0.95 if _sel.has(u.id) else 0.7), false, 1.5)
		SpaceIcons.draw(_overlay, SpaceIcons.ship_glyph(u.kind), Rect2(bp + Vector2(2, 2), Vector2(bsz - 4, bsz - 4)), col, 1.2)
		var bw := 36.0 if not fighter else 20.0
		var hf: float = u.hull / u.max_hull
		var top := p + Vector2(-bw * 0.5, -lift + 4)
		_overlay.draw_rect(Rect2(top, Vector2(bw, 4)), Color(0, 0, 0, 0.7))
		_overlay.draw_rect(Rect2(top, Vector2(bw * hf, 4)), Color("6fd36f") if hf > 0.6 else Color("e9b824") if hf > 0.3 else Color("e05a5a"))
		if u.max_shield > 0.0:
			_overlay.draw_rect(Rect2(top + Vector2(0, 5), Vector2(bw, 3)), Color(0, 0, 0, 0.7))
			_overlay.draw_rect(Rect2(top + Vector2(0, 5), Vector2(bw * u.shield / u.max_shield, 3)), Color("4fa8ff"))
		if (_sel.has(u.id) or (not mine and _dist < 16.0)) and not fighter:
			_overlay.draw_string(UITheme.font(), bp + Vector2(bsz + 5, 13), u.name, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(1, 1, 1, 0.9))
		# Running effects get little pips under the bars.
		var pip := 0
		for k in u.get("fx", {}):
			if float(u.fx[k]) > float(b.get("last", 0.0)) and Galaxy.AB.has(k):
				SpaceIcons.draw(_overlay, Galaxy.AB[k].icon, Rect2(top + Vector2(pip * 13, 11), Vector2(11, 11)), UITheme.GOLD, 1.0)
				pip += 1
	if _dragging and not _drag_units:
		var m := get_viewport().get_mouse_position()
		var r := Rect2(_drag_from, m - _drag_from).abs()
		if r.size.length() > 8.0:
			_overlay.draw_rect(r, Color(FRIEND, 0.1))
			_overlay.draw_rect(r, Color(FRIEND, 0.8), false, 1.0)


func _dash(a: Vector2, c: Vector2, col: Color) -> void:
	var d := c - a
	var n := int(d.length() / 12.0)
	for i in n:
		if i % 2 == 0:
			_overlay.draw_line(a + d * (float(i) / n), a + d * (float(i + 1) / n), col, 1.5)


func _show_result() -> void:
	if _result.visible or mode != "battle":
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
