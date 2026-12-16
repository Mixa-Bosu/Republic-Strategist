extends Node3D
## The command room: you stand at a holotable that projects the galaxy.
## Click a planet to see what's there, click a lit hyperlane neighbour to move
## the selected army, then End turn.
##
## Your own models go in assets/models/ (see README). If a file is missing a
## simple placeholder is built instead.

signal end_turn_requested
signal import_requested

const HOLOTABLE_MODELS := ["res://assets/models/holotable.glb", "res://assets/models/holotable.gltf"]
const TROOPER_MODELS := ["res://assets/models/clone_trooper.glb", "res://assets/models/clone_trooper.fbx"]
const TROOPER_HEIGHT := 1.8   # troopers in the room are scaled to this many metres
const MINI_HEIGHT := 0.11     # holo-troopers on the map
const TROOPER_TURN := 0.0     # degrees to spin your trooper model if it faces the wrong way
const HOLO_Y := 1.30          # height of the projected map
const MAP_CENTER := Vector2(530, 365)
const MAP_SCALE := 1.0 / 480.0
const HOLO_BLUE := Color(0.35, 0.75, 1.0)

var selected_planet := ""
var selected_army := {}

var _camera: Camera3D
var _yaw := 0.0
var _pitch := 48.0
var _distance := 3.0
var _intro_playing := false
var _trooper_scene: PackedScene
var _marker_nodes := {}       # army id -> {"node", "label", "faction", "col"}
var _dragging := false
var _holo: Node3D
var _planet_nodes := {}       # id -> MeshInstance3D
var _lanes: MeshInstance3D
var _markers: Node3D
var _select_ring: MeshInstance3D
var _time := 0.0

# HUD
var _turn_label: Label
var _credits_label: Label
var _panel_title: Label
var _panel_body: RichTextLabel
var _army_list: VBoxContainer
var _recruit_btn: Button
var _merge_btn: Button
var _hint: Label
var _toast: Label
var _toast_time := 0.0
var _end_btn: Button
var _layer: CanvasLayer


func _ready() -> void:
	_build_room()
	_build_holomap()
	_build_hud()
	Game.changed.connect(refresh)
	Game.message.connect(toast)
	visibility_changed.connect(func(): _layer.visible = visible)
	_layer.visible = visible
	refresh()


# ================================================================ room

func _build_room() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("05070c")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("2a3850")
	env.ambient_light_energy = 0.6
	env.glow_enabled = true
	env.glow_intensity = 0.9
	env.glow_bloom = 0.15
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)

	var holo_light := OmniLight3D.new()
	holo_light.light_color = HOLO_BLUE
	holo_light.light_energy = 1.0
	holo_light.omni_range = 5.0
	holo_light.position = Vector3(0, HOLO_Y, 0)
	add_child(holo_light)

	var top := SpotLight3D.new()
	top.light_color = Color("ffd9b0")
	top.light_energy = 1.4
	top.spot_range = 8.0
	top.spot_angle = 50.0
	top.position = Vector3(0, 5, 0)
	top.rotation_degrees = Vector3(-90, 0, 0)
	add_child(top)

	var floor_mesh := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(16, 16)
	floor_mesh.mesh = plane
	floor_mesh.material_override = _mat(Color("161c26"), 0.0, 0.6)
	add_child(floor_mesh)

	# Holotable: your model, or a placeholder table.
	_trooper_scene = _find_scene(TROOPER_MODELS)
	var table := _load_model(HOLOTABLE_MODELS)
	if table == null:
		table = _placeholder_table()
	add_child(table)

	# Troopers standing around the table, leaving your side (front) open.
	var spots := [Vector3(-2.0, 0, -0.9), Vector3(2.0, 0, -0.9), Vector3(-0.9, 0, -2.1), Vector3(0.9, 0, -2.1)]
	for i in spots.size():
		var t := _make_trooper(TROOPER_HEIGHT)
		if t == null:
			t = _placeholder_trooper(Game.FACTION_COLOR[Game.REPUBLIC] if i == 0 else Color("e8ecf2"))
		t.position = spots[i]
		add_child(t)
		t.look_at(Vector3(0, t.position.y, 0), Vector3.UP, true)

	_camera = Camera3D.new()
	_camera.fov = 50
	add_child(_camera)
	_update_camera()


func _placeholder_table() -> Node3D:
	var root := Node3D.new()
	root.name = "PlaceholderHolotable"
	var base := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.6
	cyl.bottom_radius = 0.8
	cyl.height = 0.95
	base.mesh = cyl
	base.position.y = 0.475
	base.material_override = _mat(Color("2b3442"), 0.6, 0.4)
	root.add_child(base)
	var top := MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = 1.45
	disc.bottom_radius = 1.4
	disc.height = 0.08
	top.mesh = disc
	top.position.y = 0.99
	top.material_override = _mat(Color("1d2430"), 0.7, 0.35)
	root.add_child(top)
	var ring := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 1.32
	torus.outer_radius = 1.38
	ring.mesh = torus
	ring.position.y = 1.035
	ring.material_override = _glow(HOLO_BLUE, 1.0)
	root.add_child(ring)
	# Light cone of the projector.
	var cone := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = 1.35
	c.bottom_radius = 1.3
	c.height = HOLO_Y - 1.04
	c.cap_top = false
	c.cap_bottom = false
	cone.mesh = c
	cone.position.y = 1.04 + c.height / 2
	cone.material_override = _glow(HOLO_BLUE, 0.06)
	root.add_child(cone)
	return root


func _placeholder_trooper(col: Color) -> Node3D:
	var root := Node3D.new()
	root.name = "PlaceholderTrooper"
	var body := MeshInstance3D.new()
	var cap := CapsuleMesh.new()
	cap.radius = 0.22
	cap.height = 1.45
	body.mesh = cap
	body.position.y = 0.73
	body.material_override = _mat(Color("b9c0cb"), 0.05, 0.8)
	root.add_child(body)
	var head := MeshInstance3D.new()
	var sph := SphereMesh.new()
	sph.radius = 0.15
	sph.height = 0.3
	head.mesh = sph
	head.position.y = 1.6
	head.material_override = _mat(col, 0.1, 0.4)
	root.add_child(head)
	var visor := MeshInstance3D.new()
	var bx := BoxMesh.new()
	bx.size = Vector3(0.2, 0.04, 0.05)
	visor.mesh = bx
	visor.position = Vector3(0, 1.62, 0.13)
	visor.material_override = _mat(Color("0b0f17"), 0.0, 0.2)
	root.add_child(visor)
	return root


func _find_scene(paths: Array) -> PackedScene:
	for path in paths:
		if ResourceLoader.exists(path):
			var scene = load(path)
			if scene is PackedScene:
				return scene
	return null


func _load_model(paths: Array) -> Node3D:
	var scene := _find_scene(paths)
	return scene.instantiate() if scene else null


## Your trooper model scaled to a height, feet on y = 0, facing +Z.
## Returns null when there's no model file.
func _make_trooper(height: float) -> Node3D:
	if _trooper_scene == null:
		return null
	var model: Node3D = _trooper_scene.instantiate()
	var holder := Node3D.new()
	holder.add_child(model)
	var box := _bounds(model, Transform3D.IDENTITY)
	if box.size.y > 0.001:
		var k := height / box.size.y
		model.scale = Vector3.ONE * k
		model.position = Vector3(-box.get_center().x * k, -box.position.y * k, -box.get_center().z * k)
	model.rotation_degrees.y = TROOPER_TURN
	_fix_materials(model)
	# Bone poses only stick once the skeleton is in the scene.
	model.ready.connect(_relax_arms.bind(model), CONNECT_ONE_SHOT)
	return holder


## Models often come in a T- or A-pose. Swing the upper arms down to the sides.
func _relax_arms(model: Node) -> void:
	var found := model.find_children("*", "Skeleton3D", true, false)
	if found.is_empty():
		return
	var sk: Skeleton3D = found[0]
	# Skeleton space -> model space, to know which way is up and out.
	var to_model := Transform3D.IDENTITY
	var n: Node = sk
	while n != model and n is Node3D:
		to_model = n.transform * to_model
		n = n.get_parent()
	var up := (to_model.basis.inverse() * Vector3.UP).normalized()
	var out_axis := (to_model.basis.inverse() * Vector3.RIGHT).normalized()
	# Upper arm first, then forearm, so the whole arm ends up hanging straight.
	for pair in [["upperarm", "forearm"], ["forearm", "hand"]]:
		for i in sk.get_bone_count():
			if not pair[0] in sk.get_bone_name(i).to_lower():
				continue
			var child := -1
			for j in sk.get_bone_children(i):
				if pair[1] in sk.get_bone_name(j).to_lower():
					child = j
			if child == -1:
				continue
			var from := sk.get_bone_global_pose(i)
			var arm := sk.get_bone_global_pose(child).origin - from.origin
			var mx := (to_model * from.origin).x
			var side := signf(mx) if absf(mx) > 0.0001 else 1.0
			# Mostly straight down, slightly out from the body.
			var want := -up + out_axis * side * 0.15
			var q := Quaternion(arm.normalized(), want.normalized())
			var new_global := Basis(q) * from.basis
			var parent := sk.get_bone_parent(i)
			var parent_basis := sk.get_bone_global_pose(parent).basis if parent != -1 else Basis.IDENTITY
			sk.set_bone_pose_rotation(i, (parent_basis.inverse() * new_global).get_rotation_quaternion())


## Combined bounds of every mesh under a node, in the node's parent space.
func _bounds(n: Node, xf: Transform3D) -> AABB:
	var out := AABB()
	var first := true
	if n is Node3D:
		xf = xf * n.transform
	if n is MeshInstance3D and n.mesh:
		out = xf * n.mesh.get_aabb()
		first = false
	for c in n.get_children():
		var b := _bounds(c, xf)
		if b.size == Vector3.ZERO:
			continue
		out = b if first else out.merge(b)
		first = false
	return out


## If the model's textures weren't found, give it clean armour colours instead of grey.
func _fix_materials(n: Node) -> void:
	if n is MeshInstance3D and n.mesh:
		for i in n.mesh.get_surface_count():
			var m: Material = n.mesh.surface_get_material(i)
			if m is BaseMaterial3D and m.albedo_texture == null:
				var mname: String = m.resource_name.to_lower()
				# A texture named after the material (e.g. body.jpg) wins.
				var tex := _model_texture(mname)
				if tex:
					var tm := _mat(Color.WHITE, 0.0, 0.6)
					tm.albedo_texture = tex
					n.set_surface_override_material(i, tm)
					continue
				var col := Color("e6e6e2")
				var rough := 0.6
				if "visor" in mname:
					col = Color("0d0f14")
					rough = 0.2
				elif "body" in mname:
					col = Color("2b2b2b")
				n.set_surface_override_material(i, _mat(col, 0.0, rough))
	for c in n.get_children():
		_fix_materials(c)


func _model_texture(mat_name: String) -> Texture2D:
	for ext in [".jpg", ".png"]:
		var path: String = "res://assets/models/" + mat_name + ext
		if ResourceLoader.exists(path):
			return load(path)
	return null


## Small see-through hologram of a trooper for the map.
func _make_mini(col: Color) -> Node3D:
	var t := _make_trooper(MINI_HEIGHT)
	if t == null:
		# No model: a little holo-pawn instead.
		t = Node3D.new()
		var body := MeshInstance3D.new()
		var cap := CapsuleMesh.new()
		cap.radius = 0.018
		cap.height = MINI_HEIGHT * 0.8
		body.mesh = cap
		body.position.y = MINI_HEIGHT * 0.4
		t.add_child(body)
		var head := MeshInstance3D.new()
		var sph := SphereMesh.new()
		sph.radius = 0.016
		sph.height = 0.032
		head.mesh = sph
		head.position.y = MINI_HEIGHT * 0.9
		t.add_child(head)
	_tint(t, _glow(col, 0.8))
	return t


## Skinny battle-droid hologram.
func _make_droid_mini(col: Color) -> Node3D:
	var t := Node3D.new()
	var parts := [
		[Vector3(0.012, 0.06, 0.01), Vector3(0, 0.03, 0)],
		[Vector3(0.03, 0.035, 0.015), Vector3(0, 0.075, 0)],
		[Vector3(0.012, 0.03, 0.025), Vector3(0, 0.105, 0.008)],
	]
	for p in parts:
		var m := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = p[0]
		m.mesh = b
		m.position = p[1]
		t.add_child(m)
	_tint(t, _glow(col, 0.8))
	return t


func _tint(n: Node, mat: Material) -> void:
	if n is GeometryInstance3D:
		n.material_override = mat
	for c in n.get_children():
		_tint(c, mat)



# ================================================================ holo map

func map_to_holo(p: Vector2) -> Vector3:
	var v := (p - MAP_CENTER) * MAP_SCALE
	return Vector3(v.x, HOLO_Y, v.y)


func _build_holomap() -> void:
	_holo = Node3D.new()
	add_child(_holo)
	for pid in Game.planets:
		var p: Dictionary = Game.planets[pid]
		var m := MeshInstance3D.new()
		var s := SphereMesh.new()
		s.radius = 0.028 + p.income / 4000.0
		s.height = s.radius * 2
		m.mesh = s
		m.position = map_to_holo(p.pos)
		_holo.add_child(m)
		_planet_nodes[pid] = m
		var label := Label3D.new()
		label.text = p.name
		label.font_size = 40
		label.pixel_size = 0.0018
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		label.no_depth_test = true
		label.modulate = Color(0.85, 0.95, 1.0, 0.9)
		label.outline_size = 8
		label.position = Vector3(0, -0.11, 0)
		m.add_child(label)

	_lanes = MeshInstance3D.new()
	_lanes.mesh = ImmediateMesh.new()
	_lanes.material_override = _glow(Color.WHITE, 1.0, true)
	_holo.add_child(_lanes)

	_markers = Node3D.new()
	_holo.add_child(_markers)

	_select_ring = MeshInstance3D.new()
	var t := TorusMesh.new()
	t.inner_radius = 0.1
	t.outer_radius = 0.115
	_select_ring.mesh = t
	_select_ring.material_override = _glow(UITheme.GOLD, 1.0)
	_select_ring.visible = false
	_holo.add_child(_select_ring)


func refresh() -> void:
	if _holo == null:
		return
	for pid in _planet_nodes:
		var col: Color = Game.FACTION_COLOR[Game.planets[pid].owner].lerp(HOLO_BLUE, 0.25)
		_planet_nodes[pid].material_override = _glow(col, 0.85)

	# Hyperlanes, gold where the selected army can go.
	var im: ImmediateMesh = _lanes.mesh
	im.clear_surfaces()
	im.surface_begin(Mesh.PRIMITIVE_LINES)
	var movable := _can_move()
	for pid in Game.planets:
		for l in Game.planets[pid].links:
			if pid < l:
				var hot: bool = movable and selected_army.planet in [pid, l]
				im.surface_set_color(Color(UITheme.GOLD, 0.9) if hot else Color(HOLO_BLUE, 0.35))
				im.surface_add_vertex(map_to_holo(Game.planets[pid].pos))
				im.surface_set_color(Color(UITheme.GOLD, 0.9) if hot else Color(HOLO_BLUE, 0.35))
				im.surface_add_vertex(map_to_holo(Game.planets[l].pos))
	im.surface_end()

	_refresh_markers()

	_select_ring.visible = selected_planet != ""
	if selected_planet != "":
		_select_ring.position = map_to_holo(Game.planets[selected_planet].pos)
	_refresh_hud()


## Each army is a little holo-figure standing on its planet. When an army
## moves, its figure slides along the hyperlane.
func _refresh_markers() -> void:
	var seen := {}
	for pid in Game.planets:
		var base := map_to_holo(Game.planets[pid].pos)
		var sides := [[Game.REPUBLIC, -1.0], [Game.CIS, 1.0]]
		for side in sides:
			var list := Game.armies_at(pid, side[0])
			for i in list.size():
				var a: Dictionary = list[i]
				seen[a.id] = true
				var col: Color = Game.FACTION_COLOR[side[0]].lerp(Color.WHITE, 0.15)
				if a.get("moved", false):
					col = col.darkened(0.45)
				if a == selected_army:
					col = UITheme.GOLD
				var target := base + Vector3(side[1] * (0.075 + i * 0.045), 0.0, 0.03)
				var m: Dictionary = _marker_nodes.get(a.id, {})
				if m.is_empty():
					var made := _make_mini(col) if a.faction == Game.REPUBLIC else _make_droid_mini(col)
					made.position = target
					_markers.add_child(made)
					var n := Label3D.new()
					n.font_size = 30
					n.pixel_size = 0.0015
					n.billboard = BaseMaterial3D.BILLBOARD_ENABLED
					n.no_depth_test = true
					n.outline_size = 6
					n.position = Vector3(0, MINI_HEIGHT + 0.025, 0)
					made.add_child(n)
					m = {"node": made, "label": n, "col": col}
					_marker_nodes[a.id] = m
				var node: Node3D = m.node
				m.label.text = str(Game.army_size(a))
				if m.col != col:
					_tint(node, _glow(col, 0.8))
					m.col = col
				m.label.material_override = null
				var dir := target - node.position
				if dir.length() > 0.001:
					if dir.length() > 0.08:
						# Turn to face the way it's walking.
						node.rotation.y = atan2(dir.x, dir.z)
					var tw := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
					tw.tween_property(node, "position", target, 0.8 if dir.length() > 0.08 else 0.2)
	for id in _marker_nodes.keys():
		if not seen.has(id):
			_marker_nodes[id].node.queue_free()
			_marker_nodes.erase(id)


func _can_move() -> bool:
	return not selected_army.is_empty() and selected_army.faction == Game.REPUBLIC \
		and not selected_army.moved and selected_army in Game.armies


func _process(delta: float) -> void:
	_time += delta
	if not visible:
		return
	_holo.position.y = sin(_time * 1.3) * 0.008
	for pid in _planet_nodes:
		_planet_nodes[pid].rotation.y += delta * 0.4
	_select_ring.rotation = Vector3(sin(_time * 2.0) * 0.4, _time, 0)
	if _toast_time > 0:
		_toast_time -= delta
		_toast.modulate.a = clamp(_toast_time, 0.0, 1.0)
	var orbit := Input.get_axis("ui_left", "ui_right")
	if Input.is_key_pressed(KEY_Q):
		orbit -= 1
	if Input.is_key_pressed(KEY_E):
		orbit += 1
	if orbit != 0 and not _intro_playing:
		_yaw += orbit * delta * 1.2
		_update_camera()


func _update_camera() -> void:
	var pitch := deg_to_rad(_pitch)
	var target := Vector3(0, HOLO_Y - 0.15, 0)
	var dir := Vector3(sin(_yaw) * cos(pitch), sin(pitch), cos(_yaw) * cos(pitch))
	_camera.position = target + dir * _distance
	_camera.look_at(target)


# ================================================================ input

## Walk up to the table: the camera starts back in the room, swoops in,
## and the holo-map flickers on.
func play_intro() -> void:
	_intro_playing = true
	_layer.visible = false
	_holo.scale = Vector3(1, 0.02, 1)
	_set_view(-0.9, 16.0, 7.0)
	var tw := create_tween().set_parallel(true)
	tw.tween_method(func(t: float): _set_view(lerpf(-0.9, 0.0, t), lerpf(16.0, 48.0, t), lerpf(7.0, 3.0, t)), 0.0, 1.0, 2.4) \
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(_holo, "scale", Vector3.ONE, 0.7).set_delay(1.6) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.chain().tween_callback(func():
		_intro_playing = false
		_layer.visible = visible)


func _set_view(yaw: float, pitch: float, distance: float) -> void:
	_yaw = yaw
	_pitch = pitch
	_distance = distance
	_update_camera()


func _unhandled_input(event: InputEvent) -> void:
	if not visible or _intro_playing:
		return
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_RIGHT:
			_dragging = event.pressed
		elif event.pressed and event.button_index == MOUSE_BUTTON_WHEEL_UP:
			_distance = max(1.8, _distance - 0.15)
			_update_camera()
		elif event.pressed and event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_distance = min(5.5, _distance + 0.15)
			_update_camera()
		elif event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			var army_id := army_at(event.position)
			if army_id != -1:
				click_army(army_id)
				get_viewport().set_input_as_handled()
				return
			var pid := planet_at(event.position)
			if pid != "":
				click_planet(pid)
				get_viewport().set_input_as_handled()
	elif event is InputEventMouseMotion and _dragging:
		_yaw -= event.relative.x * 0.006
		_update_camera()


func planet_at(screen: Vector2) -> String:
	var best := ""
	var best_d := 34.0
	for pid in _planet_nodes:
		var wp: Vector3 = _planet_nodes[pid].global_position
		if _camera.is_position_behind(wp):
			continue
		var d := _camera.unproject_position(wp).distance_to(screen)
		if d < best_d:
			best_d = d
			best = pid
	return best


func army_at(screen: Vector2) -> int:
	var best := -1
	var best_d := 18.0
	for id in _marker_nodes:
		var a := Game.army_by_id(id)
		if a.is_empty() or a.faction != Game.REPUBLIC:
			continue
		var wp: Vector3 = _marker_nodes[id].node.global_position + Vector3(0, MINI_HEIGHT * 0.5, 0)
		if _camera.is_position_behind(wp):
			continue
		var d := _camera.unproject_position(wp).distance_to(screen)
		if d < best_d:
			best_d = d
			best = id
	return best


## Clicking one of your holo-troopers picks that army.
func click_army(id: int) -> void:
	var a := Game.army_by_id(id)
	# Clicking a trooper on a planet you can jump to still means "move there".
	if _can_move() and a.planet != selected_army.planet and Game.is_linked(selected_army.planet, a.planet):
		click_planet(a.planet)
		return
	selected_army = a
	selected_planet = a.planet
	refresh()


func click_planet(pid: String) -> void:
	if _can_move() and Game.is_linked(selected_army.planet, pid):
		var from: String = Game.planets[selected_army.planet].name
		if Game.move_army(selected_army, pid):
			toast("%s jumps from %s to %s." % [selected_army.name, from, Game.planets[pid].name])
		selected_planet = pid
		refresh()
		return
	selected_planet = pid
	selected_army = {}
	for a in Game.armies_at(pid, Game.REPUBLIC):
		if not a.moved:
			selected_army = a
			break
	refresh()


# ================================================================ HUD

func _build_hud() -> void:
	_layer = CanvasLayer.new()
	var layer := _layer
	add_child(layer)
	var root := Control.new()
	UITheme.fill(root)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.theme = UITheme.build()
	layer.add_child(root)

	# Top bar
	var bar := PanelContainer.new()
	bar.anchor_right = 1
	bar.offset_bottom = 58
	bar.offset_left = 12
	bar.offset_right = -12
	bar.offset_top = 10
	root.add_child(bar)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 18)
	bar.add_child(row)
	_turn_label = UITheme.label("", 17, UITheme.GOLD)
	row.add_child(_turn_label)
	_credits_label = UITheme.label("", 16)
	_credits_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	row.add_child(_credits_label)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(spacer)
	row.add_child(UITheme.button("Import army", func(): import_requested.emit()))
	_end_btn = UITheme.button("End turn ▶", func(): end_turn_requested.emit())
	_end_btn.add_theme_color_override("font_color", UITheme.GOLD)
	row.add_child(_end_btn)

	# Side panel
	var side := PanelContainer.new()
	side.anchor_left = 1
	side.anchor_right = 1
	side.anchor_bottom = 1
	side.offset_left = -330
	side.offset_right = -12
	side.offset_top = 70
	side.offset_bottom = -12
	root.add_child(side)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	side.add_child(col)
	_panel_title = UITheme.label("", 22)
	col.add_child(_panel_title)
	_panel_body = RichTextLabel.new()
	_panel_body.bbcode_enabled = true
	_panel_body.fit_content = true
	_panel_body.scroll_active = false
	col.add_child(_panel_body)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	col.add_child(scroll)
	_army_list = VBoxContainer.new()
	_army_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_army_list)
	_merge_btn = UITheme.button("Merge armies here", func():
		Game.merge_armies(selected_planet, Game.REPUBLIC)
		selected_army = {}
		refresh())
	col.add_child(_merge_btn)
	_recruit_btn = UITheme.button("", func():
		if Game.recruit(selected_planet):
			toast("Fresh squad deployed on %s." % Game.planets[selected_planet].name))
	col.add_child(_recruit_btn)
	_hint = UITheme.label("", 13, UITheme.MUTED, true)
	col.add_child(_hint)

	_toast = UITheme.label("", 17, Color.WHITE)
	_toast.anchor_left = 0
	_toast.anchor_right = 1
	_toast.anchor_top = 1
	_toast.anchor_bottom = 1
	_toast.offset_left = 20
	_toast.offset_right = -350
	_toast.offset_top = -56
	_toast.offset_bottom = -20
	_toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast.modulate.a = 0
	root.add_child(_toast)

	var help := UITheme.label("Click a planet or your holo-troopers · right-drag or Q/E to turn · wheel to zoom", 12, UITheme.MUTED)
	help.anchor_top = 1
	help.anchor_bottom = 1
	help.offset_left = 16
	help.offset_top = -24
	help.offset_right = 600
	root.add_child(help)


func toast(text: String) -> void:
	if _toast == null:
		return
	_toast.text = text
	_toast_time = 3.5


func _refresh_hud() -> void:
	if _turn_label == null:
		return
	_turn_label.text = "Turn %d" % Game.turn
	_credits_label.text = "💰 %d credits  (+%d per turn)   ·   %s" % [
		Game.credits[Game.REPUBLIC], Game.income_of(Game.REPUBLIC), Game.army_source]
	_end_btn.disabled = Game.game_over != ""

	for c in _army_list.get_children():
		c.queue_free()
	if selected_planet == "":
		_panel_title.text = "Holotable"
		_panel_body.text = "Pick a planet to see who's there.\n\n[color=#8796ab]Red is ours, blue is theirs, grey is free for the taking. Planets give credits every turn.[/color]"
		_merge_btn.visible = false
		_recruit_btn.visible = false
		_hint.text = ""
		return

	var p: Dictionary = Game.planets[selected_planet]
	_panel_title.text = p.name
	var owner_col: Color = Game.FACTION_COLOR[p.owner]
	_panel_body.text = "[color=#%s]%s[/color]  ·  [color=#e9b824]+%d[/color] credits per turn" % [
		owner_col.to_html(false), Game.FACTION_NAME[p.owner], p.income]

	var mine := Game.armies_at(selected_planet, Game.REPUBLIC)
	var theirs := Game.armies_at(selected_planet, Game.CIS)
	for a in mine:
		var b := Button.new()
		b.text = "%s%s  ·  %d troopers%s" % ["▶ " if a == selected_army else "", a.name, Game.army_size(a), "  (moved)" if a.moved else ""]
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.pressed.connect(func():
			selected_army = a
			refresh())
		_army_list.add_child(b)
		if a == selected_army:
			var info := RichTextLabel.new()
			info.bbcode_enabled = true
			info.fit_content = true
			info.text = _army_text(a)
			_army_list.add_child(info)
	for a in theirs:
		var l := UITheme.label("◆ %s  ·  %d droids" % [a.name, Game.army_size(a)], 15, Game.FACTION_COLOR[Game.CIS].lightened(0.3))
		_army_list.add_child(l)
	if mine.is_empty() and theirs.is_empty():
		_army_list.add_child(UITheme.label("No forces here.", 14, UITheme.MUTED))

	_merge_btn.visible = mine.size() > 1
	_recruit_btn.visible = p.owner == Game.REPUBLIC
	_recruit_btn.text = "Recruit a squad (%d)" % Game.SQUAD_COST
	_recruit_btn.disabled = Game.credits[Game.REPUBLIC] < Game.SQUAD_COST
	if _can_move():
		_hint.text = "Click a gold-linked planet to move %s." % selected_army.name
	elif not selected_army.is_empty() and selected_army.moved:
		_hint.text = "%s already moved this turn." % selected_army.name
	else:
		_hint.text = ""


func _army_text(a: Dictionary) -> String:
	var lines := []
	for s in a.squads:
		var head := "[b]%s[/b]" % s.name
		if s.get("phase", "") != "":
			head += " [color=#8796ab]Phase %s[/color]" % ("I" if s.phase == "p1" else "II")
		if s.get("vehicle", "") != "":
			head += " [color=#8796ab]· %s[/color]" % s.vehicle
		lines.append(head)
		for t in s.troopers:
			var r := Game.rank_info(t.rank)
			var tag := "[color=#%s]%s[/color] " % [r.c, r.short] if r.short != "" else ""
			var role := " [color=#8796ab](%s)[/color]" % t.role if t.get("role", "") != "" else ""
			lines.append("   %s%s%s" % [tag, t.name, role])
	return "\n".join(lines)


# ================================================================ materials

static func _mat(col: Color, metal: float, rough: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.metallic = metal
	m.roughness = rough
	return m


static func _glow(col: Color, alpha: float, vertex_colors: bool = false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(col, alpha)
	m.vertex_color_use_as_albedo = vertex_colors
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	if alpha < 1.0 or vertex_colors:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.emission_enabled = true
	m.emission = col
	m.emission_energy_multiplier = 1.5
	return m
