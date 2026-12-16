extends Node3D
## The command room: you stand at a holotable that projects the galaxy.
## Sectors are tinted by who holds them (orange = your command, red = other
## Republic worlds, blue = Separatists). Ships orbit their planet; click one
## to see who's aboard. Click one of your worlds to open its build slots.
##
## Your own models go in assets/models/ (see README). If a file is missing a
## simple placeholder is built instead.

signal end_turn_requested
signal import_requested
signal planet_requested(pid: String)

const HOLOTABLE_MODELS := ["res://assets/models/holotable.glb", "res://assets/models/holotable.gltf"]
const SHIP_MODELS := {
	"venator": ["res://assets/models/venator.glb", "res://assets/models/venator.gltf"],
	"mixoo": ["res://assets/models/mixoo.glb", "res://assets/models/mixoo.gltf"],
}
const SHIP_LENGTH := {"venator": 0.075, "mixoo": 0.04}
const SHIP_ORBIT := {"venator": 0.075, "mixoo": 0.05}
const TROOPER_HEIGHT := 1.8   # troopers in the room are scaled to this many metres
const MINI_HEIGHT := 0.07     # holo-troopers (droid garrisons) on the map
const HOLO_Y := 1.30          # height of the projected map
const MAP_CENTER := Vector2(815, 500)
const MAP_SCALE := 1.0 / 700.0
const HOLO_BLUE := Color(0.35, 0.75, 1.0)
const TERRITORY_RADIUS := 0.18
const ZOOM_MIN := 0.6
const ZOOM_MAX := 4.5

var selected_planet := ""
var selected_army := {}

var _camera: Camera3D
var _yaw := 0.0
var _pitch := 52.0
var _distance := 3.0
var _focus := Vector3.ZERO    # point on the map the camera looks at
var _intro_playing := false
var _travel_pos = null        # Vector3 while Mixoo-1 flies to Anaxes
var _marker_nodes := {}       # army id -> {"node", "label", "col"}
var _ship_nodes := {}         # army id -> Node3D
var _dragging := false
var _panning := false
var _holo: Node3D
var _planet_nodes := {}       # id -> MeshInstance3D
var _lanes: MeshInstance3D
var _markers: Node3D
var _ships: Node3D
var _territory: MeshInstance3D
var _select_ring: MeshInstance3D
var _time := 0.0

# HUD
var _turn_label: Label
var _credits_label: Label
var _dock_label: Label
var _panel_title: Label
var _panel_body: RichTextLabel
var _army_list: VBoxContainer
var _open_btn: Button
var _recruit_btn: Button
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
	pass
	var table := Models.load_model(HOLOTABLE_MODELS)
	if table == null:
		table = _placeholder_table()
	add_child(table)

	# Troopers standing around the table, leaving your side (front) open.
	var spots := [Vector3(-2.0, 0, -0.9), Vector3(2.0, 0, -0.9), Vector3(-0.9, 0, -2.1), Vector3(0.9, 0, -2.1)]
	for i in spots.size():
		var t := Models.make_trooper(TROOPER_HEIGHT)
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


func _make_mini(col: Color) -> Node3D:
	var t := Models.make_trooper(MINI_HEIGHT)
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

const TERRITORY_SHADER := """
shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never;

uniform vec2 pts[24];
uniform vec4 cols[24];
uniform int count = 0;
uniform float radius = 0.2;
uniform float time = 0.0;

varying vec2 map_pos;

void vertex() {
	map_pos = VERTEX.xz;
}

void fragment() {
	float d1 = 1e9;
	int i1 = 0;
	for (int i = 0; i < count; i++) {
		float d = distance(map_pos, pts[i]);
		if (d < d1) { d1 = d; i1 = i; }
	}
	vec4 c = cols[i1];
	// Nearest world that belongs to someone else.
	float d2 = 1e9;
	for (int i = 0; i < count; i++) {
		if (distance(cols[i], c) > 0.01) {
			d2 = min(d2, distance(map_pos, pts[i]));
		}
	}
	float a = 0.0;
	if (d1 < radius && c.a > 0.0) {
		float edge = min((d2 - d1) * 0.5, radius - d1);
		a = 0.10 + 0.04 * sin(time * 1.5 + d1 * 40.0);
		a = max(a, smoothstep(0.012, 0.0, edge) * 0.75);
		a *= c.a;
	}
	ALBEDO = c.rgb;
	ALPHA = a;
}
"""


func map_to_holo(p: Vector2) -> Vector3:
	var v := (p - MAP_CENTER) * MAP_SCALE
	return Vector3(v.x, HOLO_Y, v.y)


func _build_holomap() -> void:
	_holo = Node3D.new()
	add_child(_holo)

	# Territory: each world tints the space around it in its owner's colour.
	_territory = MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(2.7, 1.7)
	_territory.mesh = plane
	_territory.position.y = HOLO_Y - 0.004
	var sm := ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = TERRITORY_SHADER
	sm.shader = sh
	sm.set_shader_parameter("radius", TERRITORY_RADIUS)
	sm.render_priority = 10
	_territory.material_override = sm
	_holo.add_child(_territory)

	for pid in Game.planets:
		var p: Dictionary = Game.planets[pid]
		var m := MeshInstance3D.new()
		var s := SphereMesh.new()
		s.radius = 0.012 + p.income / 6000.0
		s.height = s.radius * 2
		m.mesh = s
		m.position = map_to_holo(p.pos)
		_holo.add_child(m)
		_planet_nodes[pid] = m
		var label := Label3D.new()
		label.text = p.name
		label.font_size = 36
		label.pixel_size = 0.0011
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		label.no_depth_test = true
		label.modulate = Color(0.85, 0.95, 1.0, 0.9)
		label.outline_size = 8
		label.render_priority = 13
		label.outline_render_priority = 12
		label.position = Vector3(0, -0.045, 0)
		m.add_child(label)

	# Sector names lie flat on the map, Stellaris style.
	var sums := {}
	for pid in Game.planets:
		var p: Dictionary = Game.planets[pid]
		var sec: String = p.get("sector", "")
		if sec == "":
			continue
		if not sums.has(sec):
			sums[sec] = [Vector2.ZERO, 0]
		sums[sec][0] += p.pos
		sums[sec][1] += 1
	for sec in sums:
		var l := Label3D.new()
		l.text = Game.SECTORS.get(sec, sec).to_upper()
		l.font_size = 64
		l.pixel_size = 0.0008
		l.outline_size = 0
		l.modulate = Color(0.75, 0.85, 1.0, 0.16)
		l.render_priority = 11
		l.no_depth_test = true
		l.rotation_degrees.x = -90
		l.position = map_to_holo(sums[sec][0] / sums[sec][1]) + Vector3(0, 0.002, 0.06)
		_holo.add_child(l)

	_lanes = MeshInstance3D.new()
	_lanes.mesh = ImmediateMesh.new()
	_lanes.material_override = _glow(Color.WHITE, 1.0, true)
	_holo.add_child(_lanes)

	_markers = Node3D.new()
	_holo.add_child(_markers)
	_ships = Node3D.new()
	_holo.add_child(_ships)

	_select_ring = MeshInstance3D.new()
	var t := TorusMesh.new()
	t.inner_radius = 0.045
	t.outer_radius = 0.052
	_select_ring.mesh = t
	_select_ring.material_override = _glow(UITheme.GOLD, 1.0)
	_select_ring.visible = false
	_holo.add_child(_select_ring)


func _holo_color(owner: String) -> Color:
	return Game.FACTION_COLOR[owner]


func refresh() -> void:
	if _holo == null:
		return
	if not selected_army.is_empty() and not selected_army in Game.armies:
		selected_army = {}
	for pid in _planet_nodes:
		var col: Color = _holo_color(Game.planets[pid].owner).lerp(HOLO_BLUE, 0.2)
		_planet_nodes[pid].material_override = _glow(col, 0.9)

	var pts := PackedVector2Array()
	var cols := PackedVector4Array()
	for pid in Game.planets:
		var p: Dictionary = Game.planets[pid]
		var v := map_to_holo(p.pos)
		pts.append(Vector2(v.x, v.z))
		var c: Color = _holo_color(p.owner)
		cols.append(Vector4(c.r, c.g, c.b, 0.0 if p.owner == Game.NEUTRAL else 1.0))
	var sm: ShaderMaterial = _territory.material_override
	sm.set_shader_parameter("pts", pts)
	sm.set_shader_parameter("cols", cols)
	sm.set_shader_parameter("count", pts.size())

	# Hyperlanes, gold where the selected ship can go.
	var im: ImmediateMesh = _lanes.mesh
	im.clear_surfaces()
	im.surface_begin(Mesh.PRIMITIVE_LINES)
	var movable := _can_move()
	for pid in Game.planets:
		for l in Game.planets[pid].links:
			if pid < l:
				var hot: bool = movable and selected_army.planet in [pid, l]
				var c := Color(UITheme.GOLD, 0.9) if hot else Color(HOLO_BLUE, 0.3)
				im.surface_set_color(c)
				im.surface_add_vertex(map_to_holo(Game.planets[pid].pos))
				im.surface_set_color(c)
				im.surface_add_vertex(map_to_holo(Game.planets[l].pos))
	im.surface_end()

	_refresh_markers()
	_refresh_ships()

	_select_ring.visible = selected_planet != ""
	if selected_planet != "":
		_select_ring.position = map_to_holo(Game.planets[selected_planet].pos)
	_refresh_hud()


## Ground armies (droid garrisons) are little holo-figures standing on their
## planet. Ships are drawn separately and orbit.
func _refresh_markers() -> void:
	var seen := {}
	for pid in Game.planets:
		var base := map_to_holo(Game.planets[pid].pos)
		var sides := [[Game.REPUBLIC, -1.0], [Game.CIS, 1.0]]
		for side in sides:
			var list := []
			for a in Game.armies_at(pid, side[0]):
				if a.get("ship", "") == "":
					list.append(a)
			for i in list.size():
				var a: Dictionary = list[i]
				seen[a.id] = true
				var col: Color = Game.FACTION_COLOR[side[0]].lerp(Color.WHITE, 0.15)
				if a.get("moved", false):
					col = col.darkened(0.45)
				if a == selected_army:
					col = UITheme.GOLD
				var target := base + Vector3(side[1] * (0.04 + i * 0.025), 0.0, 0.02)
				var m: Dictionary = _marker_nodes.get(a.id, {})
				if m.is_empty():
					var made := _make_mini(col) if a.faction == Game.REPUBLIC else _make_droid_mini(col)
					made.position = target
					_markers.add_child(made)
					var n := Label3D.new()
					n.font_size = 26
					n.pixel_size = 0.0011
					n.billboard = BaseMaterial3D.BILLBOARD_ENABLED
					n.no_depth_test = true
					n.outline_size = 6
					n.position = Vector3(0, MINI_HEIGHT + 0.015, 0)
					made.add_child(n)
					m = {"node": made, "label": n, "col": col}
					_marker_nodes[a.id] = m
				var node: Node3D = m.node
				m.label.text = str(Game.army_size(a))
				if m.col != col:
					_tint(node, _glow(col, 0.8))
					m.col = col
				var dir := target - node.position
				if dir.length() > 0.001:
					if dir.length() > 0.05:
						node.rotation.y = atan2(dir.x, dir.z)
					var tw := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
					tw.tween_property(node, "position", target, 0.8 if dir.length() > 0.05 else 0.2)
	for id in _marker_nodes.keys():
		if not seen.has(id):
			_marker_nodes[id].node.queue_free()
			_marker_nodes.erase(id)


func _refresh_ships() -> void:
	var seen := {}
	for a in Game.armies:
		var kind: String = a.get("ship", "")
		if kind == "":
			continue
		seen[a.id] = true
		var col: Color = UITheme.GOLD if a == selected_army else Color(1.0, 0.85, 0.65)
		if not _ship_nodes.has(a.id):
			var n := _make_ship(kind)
			n.position = _ship_target(a)
			_ships.add_child(n)
			_ship_nodes[a.id] = n
			n.set_meta("col", Color.BLACK)
		var node: Node3D = _ship_nodes[a.id]
		if node.get_meta("col") != col:
			_tint(node, _glow(col, 0.9))
			node.set_meta("col", col)
	for id in _ship_nodes.keys():
		if not seen.has(id):
			_ship_nodes[id].queue_free()
			_ship_nodes.erase(id)


## A ship from assets/models (venator.glb / mixoo.glb), or a simple holo-shape.
func _make_ship(kind: String) -> Node3D:
	var length: float = SHIP_LENGTH.get(kind, 0.05)
	var model := Models.load_model(SHIP_MODELS.get(kind, []))
	var root := Node3D.new()
	if model != null:
		var b := Models.bounds(model, Transform3D.IDENTITY)
		var longest: float = max(b.size.x, b.size.z)
		if longest > 0.0:
			model.scale = Vector3.ONE * (length / longest)
		root.add_child(model)
		return root
	if kind == "venator":
		# Arrowhead hull with a bridge tower.
		var hull := MeshInstance3D.new()
		var pm := PrismMesh.new()
		pm.size = Vector3(length * 0.55, length, length * 0.12)
		hull.mesh = pm
		hull.rotation_degrees.x = 90
		root.add_child(hull)
		var tower := MeshInstance3D.new()
		var bx := BoxMesh.new()
		bx.size = Vector3(length * 0.12, length * 0.1, length * 0.08)
		tower.mesh = bx
		tower.position = Vector3(0, length * 0.08, -length * 0.3)
		root.add_child(tower)
	else:
		var body := MeshInstance3D.new()
		var cap := CapsuleMesh.new()
		cap.radius = length * 0.16
		cap.height = length
		body.mesh = cap
		body.rotation_degrees.x = 90
		root.add_child(body)
		var wings := MeshInstance3D.new()
		var bx := BoxMesh.new()
		bx.size = Vector3(length * 0.9, length * 0.05, length * 0.3)
		wings.mesh = bx
		wings.position.z = -length * 0.15
		root.add_child(wings)
	return root


## Where a ship should be right now: orbiting its planet, out in deep space,
## or on its way to Anaxes.
func _ship_target(a: Dictionary) -> Vector3:
	var kind: String = a.get("ship", "")
	if kind == "mixoo" and _travel_pos != null:
		return _travel_pos
	if a.planet == "":
		var sp: Vector2 = a.get("space_pos", Game.MIXOO_START)
		return map_to_holo(sp) + Vector3(0, 0.03, 0)
	var r: float = SHIP_ORBIT.get(kind, 0.06)
	var ang: float = _time * (0.35 if kind == "mixoo" else 0.22) + a.id * 1.7
	return map_to_holo(Game.planets[a.planet].pos) + Vector3(cos(ang) * r, 0.03, sin(ang) * r)


func _update_ships(delta: float) -> void:
	for id in _ship_nodes:
		var a := Game.army_by_id(id)
		if a.is_empty():
			continue
		var node: Node3D = _ship_nodes[id]
		var target := _ship_target(a)
		var step := target - node.position
		var new_pos := node.position.lerp(target, clamp(delta * 3.0, 0.0, 1.0))
		if step.length() > 0.0005:
			var heading := new_pos - node.position
			if heading.length() > 0.00001:
				node.rotation.y = lerp_angle(node.rotation.y, atan2(heading.x, heading.z), clamp(delta * 6.0, 0.0, 1.0))
		node.position = new_pos
		node.position.y = target.y + sin(_time * 2.0 + id) * 0.004


func _can_move() -> bool:
	return Game.phase == "campaign" and not selected_army.is_empty() \
		and selected_army.faction == Game.REPUBLIC and selected_army.planet != "" \
		and not selected_army.get("moved", false) and selected_army in Game.armies


func _process(delta: float) -> void:
	_time += delta
	if not visible:
		return
	_holo.position.y = sin(_time * 1.3) * 0.006
	for pid in _planet_nodes:
		_planet_nodes[pid].rotation.y += delta * 0.4
	_select_ring.rotation = Vector3(sin(_time * 2.0) * 0.4, _time, 0)
	(_territory.material_override as ShaderMaterial).set_shader_parameter("time", _time)
	_update_ships(delta)
	if _toast_time > 0:
		_toast_time -= delta
		_toast.modulate.a = clamp(_toast_time, 0.0, 1.0)
	if _intro_playing or get_viewport().gui_get_focus_owner() is LineEdit:
		return
	var orbit := 0.0
	if Input.is_key_pressed(KEY_Q):
		orbit -= 1
	if Input.is_key_pressed(KEY_E):
		orbit += 1
	var pan := Vector2(
		float(Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT)) - float(Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT)),
		float(Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN)) - float(Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP)))
	if orbit != 0:
		_yaw += orbit * delta * 1.2
	if pan != Vector2.ZERO:
		_pan(pan * delta * (0.4 + _distance * 0.35))
	if orbit != 0 or pan != Vector2.ZERO:
		_update_camera()


func _pan(v: Vector2) -> void:
	var right := Vector3(cos(_yaw), 0, -sin(_yaw))
	var fwd := Vector3(sin(_yaw), 0, cos(_yaw))
	_focus += right * v.x + fwd * v.y
	_focus.x = clamp(_focus.x, -1.3, 1.3)
	_focus.z = clamp(_focus.z, -0.8, 0.8)


func make_camera_current() -> void:
	_camera.make_current()


func _update_camera() -> void:
	if _camera == null:
		return
	var pitch := deg_to_rad(_pitch)
	var target := Vector3(_focus.x, HOLO_Y - 0.05, _focus.z)
	var dir := Vector3(sin(_yaw) * cos(pitch), sin(pitch), cos(_yaw) * cos(pitch))
	_camera.position = target + dir * _distance
	_camera.look_at(target)


## Where you are: Mixoo-1 in deep space, or your home world once you have one.
func home_focus() -> Vector3:
	var m := Game.mixoo_ship()
	if Game.phase == "campaign" and Game.planets.has(Game.HOME):
		return map_to_holo(Game.planets[Game.HOME].pos)
	if not m.is_empty():
		return _ship_target(m)
	return Vector3(0, HOLO_Y, 0)


func focus_home() -> void:
	var to := home_focus()
	var from := _focus
	var d0 := _distance
	var tw := create_tween()
	tw.tween_method(func(t: float):
		_focus = from.lerp(Vector3(to.x, 0, to.z), t)
		_distance = lerpf(d0, 1.3, t)
		_update_camera(), 0.0, 1.0, 0.8).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)


# ================================================================ input

## Walk up to the table: the camera starts back in the room, swoops in,
## the holo-map flickers on, then it zooms to where you are.
func play_intro() -> void:
	_intro_playing = true
	_layer.visible = false
	_holo.scale = Vector3(1, 0.02, 1)
	_focus = Vector3.ZERO
	_set_view(-0.9, 16.0, 7.0)
	var home := home_focus()
	var tw := create_tween().set_parallel(true)
	tw.tween_method(func(t: float): _set_view(lerpf(-0.9, 0.0, t), lerpf(16.0, 55.0, t), lerpf(7.0, 2.6, t)), 0.0, 1.0, 2.4) \
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(_holo, "scale", Vector3.ONE, 0.7).set_delay(1.6) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.chain().tween_method(func(t: float):
		_focus = Vector3(home.x, 0, home.z) * t
		_distance = lerpf(2.6, 1.3, t)
		_update_camera(), 0.0, 1.0, 1.2).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	tw.chain().tween_callback(func():
		_intro_playing = false
		_layer.visible = visible)


## Mixoo-1 flies from deep space to Anaxes with the camera following,
## then calls done.
func play_travel(done: Callable) -> void:
	visible = true
	make_camera_current()
	refresh()
	_intro_playing = true
	_layer.visible = false
	var m := Game.mixoo_ship()
	var start := _ship_target(m)
	var goal := map_to_holo(Game.planets[Game.HOME].pos) + Vector3(SHIP_ORBIT.mixoo, 0.03, 0)
	_travel_pos = start
	_focus = Vector3(start.x, 0, start.z)
	_set_view(0.3, 40.0, 1.6)
	toast("Setting course for %s…" % Game.planets[Game.HOME].name)
	var tw := create_tween()
	tw.tween_method(func(t: float):
		_travel_pos = start.lerp(goal, t)
		_focus = Vector3(_travel_pos.x, 0, _travel_pos.z)
		_set_view(lerpf(0.3, 0.0, t), lerpf(40.0, 55.0, t), lerpf(1.6, 1.2, t)), 0.0, 1.0, 4.0) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_interval(0.4)
	tw.tween_callback(func():
		_travel_pos = null
		_intro_playing = false
		_layer.visible = visible
		done.call())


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
		elif event.button_index == MOUSE_BUTTON_MIDDLE:
			_panning = event.pressed
		elif event.pressed and event.button_index == MOUSE_BUTTON_WHEEL_UP:
			_distance = max(ZOOM_MIN, _distance * 0.9)
			_update_camera()
		elif event.pressed and event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_distance = min(ZOOM_MAX, _distance / 0.9)
			_update_camera()
		elif event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			var army_id := army_at(event.position)
			if army_id != -1:
				click_army(army_id)
				get_viewport().set_input_as_handled()
				return
			var pid := planet_at(event.position)
			if pid != "":
				if event.double_click and _can_open(pid):
					planet_requested.emit(pid)
				else:
					click_planet(pid)
				get_viewport().set_input_as_handled()
	elif event is InputEventMouseMotion and _dragging:
		_yaw -= event.relative.x * 0.006
		_pitch = clamp(_pitch + event.relative.y * 0.15, 20.0, 85.0)
		_update_camera()
	elif event is InputEventMouseMotion and _panning:
		_pan(-event.relative * 0.0015 * _distance)
		_update_camera()


func planet_at(screen: Vector2) -> String:
	var best := ""
	var best_d := 30.0
	for pid in _planet_nodes:
		var wp: Vector3 = _planet_nodes[pid].global_position
		if _camera.is_position_behind(wp):
			continue
		var d := _camera.unproject_position(wp).distance_to(screen)
		if d < best_d:
			best_d = d
			best = pid
	return best


## Your ships, then your holo-troopers, under the mouse.
func army_at(screen: Vector2) -> int:
	var best := -1
	var best_d := 22.0
	var spots := {}
	for id in _ship_nodes:
		spots[id] = _ship_nodes[id].global_position
	for id in _marker_nodes:
		spots[id] = _marker_nodes[id].node.global_position + Vector3(0, MINI_HEIGHT * 0.5, 0)
	for id in spots:
		var a := Game.army_by_id(id)
		if a.is_empty() or a.faction != Game.REPUBLIC:
			continue
		var wp: Vector3 = spots[id]
		if _camera.is_position_behind(wp):
			continue
		var d := _camera.unproject_position(wp).distance_to(screen)
		if d < best_d:
			best_d = d
			best = id
	return best


## Clicking one of your ships shows who's aboard.
func click_army(id: int) -> void:
	var a := Game.army_by_id(id)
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
	refresh()


func _can_open(pid: String) -> bool:
	return Game.phase == "campaign" and Game.planets[pid].owner == Game.REPUBLIC \
		and Game.planets[pid].get("slots", []).size() > 0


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
	_turn_label = UITheme.label("", 17, UITheme.ORANGE)
	row.add_child(_turn_label)
	_credits_label = UITheme.label("", 16)
	row.add_child(_credits_label)
	_dock_label = UITheme.label("", 14, UITheme.MUTED)
	row.add_child(_dock_label)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(spacer)
	row.add_child(UITheme.button("◎ Focus", focus_home))
	row.add_child(UITheme.button("Sync tracker", func(): import_requested.emit()))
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
	_panel_title = UITheme.label("", 22, UITheme.ORANGE)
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
	_open_btn = UITheme.button("Open planet ▸", func(): planet_requested.emit(selected_planet))
	_open_btn.add_theme_color_override("font_color", UITheme.ORANGE)
	col.add_child(_open_btn)
	_recruit_btn = UITheme.button("", func():
		if Game.recruit(selected_planet):
			toast("Fresh squad boards at %s." % Game.planets[selected_planet].name))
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

	var help := UITheme.label("Click planets and ships · WASD or middle-drag to pan · right-drag or Q/E to turn · wheel to zoom", 12, UITheme.MUTED)
	help.anchor_top = 1
	help.anchor_bottom = 1
	help.offset_left = 16
	help.offset_top = -24
	help.offset_right = 800
	root.add_child(help)


func toast(text: String) -> void:
	if _toast == null:
		return
	_toast.text = text
	_toast_time = 3.5


func _refresh_hud() -> void:
	if _turn_label == null:
		return
	var campaign := Game.phase == "campaign"
	_turn_label.text = "Turn %d" % Game.turn if campaign else "Deep space"
	_credits_label.text = "💰 %d  (+%d/turn)" % [Game.credits[Game.REPUBLIC], Game.income_of(Game.REPUBLIC)]
	var docks := Game.dock_count()
	if Game.tracker_path == "":
		_dock_label.text = "Tracker not linked"
	elif docks == 0:
		_dock_label.text = "%d troopers waiting · build a Dock" % Game.arrivals.size()
	else:
		_dock_label.text = "%d troopers inbound · %d dock%s" % [Game.arrivals.size(), docks, "" if docks == 1 else "s"]
	_end_btn.disabled = Game.game_over != "" or not campaign

	for c in _army_list.get_children():
		c.queue_free()
	_open_btn.visible = false
	_recruit_btn.visible = false
	_hint.text = ""

	if selected_planet == "" and not selected_army.is_empty():
		# A ship out in deep space.
		_panel_title.text = selected_army.name
		_panel_body.text = "[color=#8796ab]Drifting in deep space.[/color]"
		_add_ship_info(selected_army)
		return
	if selected_planet == "":
		_panel_title.text = "Holotable"
		_panel_body.text = "Click a planet or a ship.\n\n[color=#8796ab][color=#f08a24]Orange[/color] is your command, [color=#d64545]red[/color] is the rest of the Republic, [color=#3d82dc]blue[/color] is Separatist space.[/color]"
		return

	var p: Dictionary = Game.planets[selected_planet]
	_panel_title.text = p.name
	var owner_col: Color = Game.FACTION_COLOR[p.owner]
	_panel_body.text = "[color=#%s]%s[/color]  ·  %s\n[color=#e9b824]+%d[/color] credits per turn" % [
		owner_col.to_html(false), Game.FACTION_NAME[p.owner], Game.SECTORS.get(p.get("sector", ""), ""), p.income]

	var mine := Game.armies_at(selected_planet, Game.REPUBLIC)
	var theirs := Game.armies_at(selected_planet, Game.CIS)
	for a in mine:
		var b := Button.new()
		var icon := "🚀 " if a.get("ship", "") != "" else ""
		b.text = "%s%s%s  ·  %d%s" % ["▶ " if a == selected_army else "", icon, a.name, Game.army_size(a), "  (moved)" if a.get("moved", false) else ""]
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.pressed.connect(func():
			selected_army = {} if a == selected_army else a
			refresh())
		_army_list.add_child(b)
		if a == selected_army:
			_add_ship_info(a)
	for a in theirs:
		var l := UITheme.label("◆ %s  ·  %d droids" % [a.name, Game.army_size(a)], 15, Game.FACTION_COLOR[Game.CIS].lightened(0.3))
		_army_list.add_child(l)
	if mine.is_empty() and theirs.is_empty():
		_army_list.add_child(UITheme.label("No forces here.", 14, UITheme.MUTED))

	_open_btn.visible = _can_open(selected_planet)
	_recruit_btn.visible = campaign and p.owner == Game.REPUBLIC
	_recruit_btn.text = "Recruit a squad (%d)" % Game.SQUAD_COST
	_recruit_btn.disabled = Game.credits[Game.REPUBLIC] < Game.SQUAD_COST
	if _can_move():
		_hint.text = "Click a gold-linked planet to send %s there." % selected_army.name


func _add_ship_info(a: Dictionary) -> void:
	var info := RichTextLabel.new()
	info.bbcode_enabled = true
	info.fit_content = true
	info.text = _army_text(a)
	_army_list.add_child(info)


func _army_text(a: Dictionary) -> String:
	var lines := []
	for s in a.squads:
		var head := "[b]%s[/b]" % s.name
		if s.get("phase", "") != "":
			head += " [color=#8796ab]Phase %s[/color]" % ("I" if s.phase == "p1" else "II")
		lines.append(head)
		for t in s.troopers:
			var r := Game.rank_info(t.rank)
			var tag := "[color=#%s]%s[/color] " % [r.c, r.short] if r.short != "" else ""
			var role := " [color=#8796ab](%s)[/color]" % t.role if t.get("role", "") != "" else ""
			var hurt := ""
			if t.get("in_infirmary", false):
				hurt = " [color=#6fd18b]✚ infirmary[/color]"
			elif t.get("wounded", false):
				hurt = " [color=#e05a5a]wounded[/color]"
			lines.append("   %s%s%s%s" % [tag, t.name, role, hurt])
	return "\n".join(lines)


# ================================================================ materials


static func _mat(col: Color, metal: float, rough: float) -> StandardMaterial3D:
	return Models.mat(col, metal, rough)


## Holo materials draw after the table so the map always floats on top.
static func _glow(col: Color, alpha: float, vertex_colors: bool = false) -> StandardMaterial3D:
	var m := Models.glow(col, alpha, vertex_colors)
	m.render_priority = 12
	return m
