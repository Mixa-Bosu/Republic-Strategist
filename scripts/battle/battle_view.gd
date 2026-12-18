class_name BattleView
extends Node3D
## The 3D side of a battle: terrain, cover, units, camera and effects.
## battle.gd owns the rules and tells this view what to show.

const CELL := 1.7             # metres per grid tile
const UNIT_HEIGHT := 1.8

var cols := 14
var rows := 9
var camera: Camera3D
var _noise: FastNoiseLite
var _flat := Vector2(16, 11)
var _units := {}              # unit dict (by uid key) -> {"node", "rig", "label", "ring"}
var _overlay: MeshInstance3D
var _cover := {}              # grid cell -> the crate/rock standing on it
var _scenery: Node3D
var _fx: Node3D
var _cam_target := Vector3.ZERO
var _cam_yaw := 0.0
var _cam_pitch := 58.0
var _cam_dist := 24.0
var _dragging := false
var _sun: DirectionalLight3D
var _flyby_timer := -1.0
const LAAT_TURN := 0.0   # spin if the gunship flies sideways
const V19_TURN := 0.0
const LAAT_MODELS := ["res://assets/models/laat.glb"]
const V19_MODELS := ["res://assets/models/v19_torrent.glb"]
const ARC170_MODELS := ["res://assets/models/arc170.glb"]
const ARC170_TURN := 0.0


func _ready() -> void:
	camera = Camera3D.new()
	camera.fov = 45
	camera.far = 400
	add_child(camera)
	_sun = DirectionalLight3D.new()
	_sun.shadow_enabled = true
	_sun.light_energy = 0.9
	_sun.rotation_degrees = Vector3(-55, 35, 0)
	add_child(_sun)
	_overlay = MeshInstance3D.new()
	_overlay.mesh = ImmediateMesh.new()
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.no_depth_test = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	_overlay.material_override = m
	add_child(_overlay)
	_fx = Node3D.new()
	add_child(_fx)


# ================================================================ building

func build(planet_id: String, grid: Array, units: Array) -> void:
	var indoor: bool = Terrain.biome(planet_id).get("indoor", false)
	if _scenery:
		_scenery.queue_free()
	for k in _units:
		_units[k].node.queue_free()
	_units.clear()
	for c in _fx.get_children():
		c.queue_free()
	_cover.clear()
	cols = grid.size()
	rows = grid[0].size()
	_flat = Vector2(cols * CELL * 0.6, rows * CELL * 0.6)

	var b := Terrain.biome(planet_id)
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	_noise = FastNoiseLite.new()
	_noise.seed = rng.randi()
	_noise.frequency = 0.035
	_noise.fractal_octaves = 4
	if indoor:
		_noise.set_meta("indoor", true)

	_scenery = Node3D.new()
	add_child(_scenery)
	_scenery.add_child(Terrain.build_ground(_noise, _flat, b))
	camera.environment = Terrain.make_environment(b)
	_sun.light_color = Color(b.sun)

	# Cover from the grid.
	var rock_col := Color(b.rock)
	for x in cols:
		for y in rows:
			var c := Vector2i(x, y)
			var t: int = grid[x][y]
			if t == 1:
				var r := Terrain.make_rock(rng, rock_col.lerp(Color(b.ground[2]), rng.randf() * 0.3), rng.randf_range(0.9, 1.15))
				r.position = cell_pos(c) + Vector3(0, 0.25, 0)
				_scenery.add_child(r)
				_cover[c] = r
			elif t == 2:
				var w := Terrain.make_tall(b.tall, rng, rock_col, rng.randf_range(2.8, 3.8))
				w.position = cell_pos(c)
				_scenery.add_child(w)

	if indoor:
		_build_corridor(rock_col, rng)
	else:
		_build_scenery(b, rock_col, rng)
		if planet_id_biome_cold(b):
			_snow_cliffs(rng)

	for u in units:
		_add_unit(u)
	if not indoor:
		_fly_in(units)
		_flyby_timer = randf_range(6.0, 12.0)

	_cam_target = Vector3(3.0, 0, 1.0)
	_cam_yaw = 0.0
	_cam_pitch = 58.0
	_cam_dist = 28.0
	_update_camera()
	camera.make_current()
	# Swoop down onto the field.
	var start_d := _cam_dist + 14.0
	var tw := create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_method(func(d: float): _cam_dist = d; _update_camera(), start_d, _cam_dist, 1.6)


## Scenery around the edges.
func _build_scenery(b: Dictionary, rock_col: Color, rng: RandomNumberGenerator) -> void:
	for i in 70:
		var ang := rng.randf() * TAU
		var dist := rng.randf_range(1.45, 3.4)
		var p := Vector3(cos(ang) * _flat.x * dist, 0, sin(ang) * _flat.y * dist)
		if absf(p.x) < cols * CELL * 0.55 and absf(p.z) < rows * CELL * 0.55:
			continue
		p.y = ground_height(p.x, p.z) - 0.3
		var big := rng.randf_range(4.0, 16.0) if rng.randf() < 0.6 else rng.randf_range(1.0, 2.0)
		# Keep the camera side low so giant spires don't block the view.
		if p.z > 0.0:
			big = minf(big, rng.randf_range(1.0, 3.6))
		var n: Node3D
		if big > 3.0:
			n = Terrain.make_tall(b.tall, rng, rock_col.darkened(rng.randf() * 0.2), big)
			n.scale = Vector3.ONE * (1.0 + big / 8.0)
		else:
			n = Terrain.make_rock(rng, rock_col, big)
		n.position = p
		_scenery.add_child(n)


func planet_id_biome_cold(b: Dictionary) -> bool:
	return b.get("cold", false)


## Icy worlds get real rock-and-snow cliffs around the battlefield.
func _snow_cliffs(rng: RandomNumberGenerator) -> void:
	for i in 5:
		var m := Models.load_model(["res://assets/models/snow_rocks.glb"])
		if m == null:
			return
		var bx := Models.bounds(m, Transform3D.IDENTITY)
		var big: float = maxf(bx.size.x, bx.size.z)
		var k := 26.0 / maxf(big, 0.01)
		m.scale = Vector3.ONE * k
		var ang := PI * 1.1 + i * 0.32 + rng.randf_range(-0.08, 0.08)   # the far side, away from the camera
		var p := Vector3(cos(ang) * _flat.x * 2.6, 0, sin(ang) * _flat.y * 2.6)
		m.position = p - Vector3(bx.get_center().x, bx.position.y, bx.get_center().z) * k + Vector3(0, ground_height(p.x, p.z) - 1.5, 0)
		m.rotation.y = rng.randf() * TAU
		_scenery.add_child(m)


## Ship interior: bulkhead walls and lights around the deck.
func _build_corridor(col: Color, rng: RandomNumberGenerator) -> void:
	var half := Vector2((cols + 1) * CELL / 2.0, (rows + 1) * CELL / 2.0)
	var wall_mat := Models.mat(Color("4a515c"), 0.5, 0.5)
	var trim := Models.glow(Color("ff5a3a"), 1.0)
	for side in [-1, 1]:
		for axis in [0, 1]:
			var w := MeshInstance3D.new()
			var box := BoxMesh.new()
			box.size = Vector3(half.x * 2 + 2, 3.0, 0.6) if axis == 0 else Vector3(0.6, 3.0, half.y * 2 + 2)
			w.mesh = box
			w.material_override = wall_mat
			w.position = Vector3(0, 1.5, side * half.y) if axis == 0 else Vector3(side * half.x, 1.5, 0)
			_scenery.add_child(w)
			# Red alarm strip along the wall.
			var strip := MeshInstance3D.new()
			var sb := BoxMesh.new()
			sb.size = Vector3(box.size.x, 0.08, box.size.z + 0.05) if axis == 0 else Vector3(box.size.x + 0.05, 0.08, box.size.z)
			strip.mesh = sb
			strip.material_override = trim
			strip.position = w.position + Vector3(0, 0.9, 0)
			_scenery.add_child(strip)
	for i in 4:
		var light := OmniLight3D.new()
		light.light_color = Color("ff6a4a") if i % 2 == 0 else Color("c8d4ff")
		light.omni_range = 9.0
		light.light_energy = 1.2
		light.position = Vector3((i - 1.5) * half.x * 0.6, 3.5, 0)
		_scenery.add_child(light)


func _add_unit(u: Dictionary) -> void:
	var node := Node3D.new()
	add_child(node)
	var droid: bool = u.t.get("droid", false)
	var team: Color = Game.FACTION_COLOR[u.side]
	var rig: Node3D = DroidRig.create(u.t.rank != "private", u.t.get("hutt", false), u.t.get("pirate", false)) if droid else TrooperRig.create(UNIT_HEIGHT, team, TrooperRig.look_for(u.t))
	if rig is TrooperRig:
		(rig as TrooperRig).anim_set = "loco"   # Casper's rifle locomotion pack (v0.32)
	node.add_child(rig)
	if u.t.get("boss", false):
		rig.scale *= 1.35   # generals stand out on the field
	# Team ring on the ground.
	var ring := MeshInstance3D.new()
	var tor := TorusMesh.new()
	tor.inner_radius = 0.48
	tor.outer_radius = 0.56
	ring.mesh = tor
	ring.position.y = 0.05
	ring.material_override = Models.glow(team, 0.9)
	node.add_child(ring)
	# Rank tag and health above the head.
	var label := Label3D.new()
	label.font = UITheme.font(400)
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.font_size = 36
	label.pixel_size = 0.0065
	label.outline_size = 10
	label.position.y = UNIT_HEIGHT + 0.45
	node.add_child(label)
	node.position = cell_pos(u.cell)
	# Face the other side: Republic deploys on the left (-x).
	node.rotation.y = PI / 2 if u.side == Game.REPUBLIC else -PI / 2
	_units[u.t.uid] = {"node": node, "rig": rig, "label": label, "ring": ring, "team": team}
	update_unit(u, false)


# ================================================================ coordinates

func ground_height(x: float, z: float) -> float:
	return Terrain.height(_noise, x, z, _flat) if _noise else 0.0


func cell_pos(c: Vector2i) -> Vector3:
	var x := (c.x - (cols - 1) / 2.0) * CELL
	var z := (c.y - (rows - 1) / 2.0) * CELL
	return Vector3(x, ground_height(x, z), z)


func screen_to_cell(screen: Vector2) -> Vector2i:
	var from := camera.project_ray_origin(screen)
	var dir := camera.project_ray_normal(screen)
	if absf(dir.y) < 0.0001:
		return Vector2i(-1, -1)
	# Walk the ray down to the ground (the battle area is nearly flat).
	var t := (0.0 - from.y) / dir.y
	var p := from + dir * t
	p = from + dir * ((ground_height(p.x, p.z) - from.y) / dir.y)
	var cx := roundi(p.x / CELL + (cols - 1) / 2.0)
	var cy := roundi(p.z / CELL + (rows - 1) / 2.0)
	return Vector2i(cx, cy)


func unit_screen_pos(u: Dictionary) -> Vector2:
	return camera.unproject_position(_units[u.t.uid].node.global_position + Vector3(0, UNIT_HEIGHT + 0.9, 0))


# ================================================================ units

func update_unit(u: Dictionary, selected: bool) -> void:
	var v: Dictionary = _units.get(u.t.uid, {})
	if v.is_empty():
		return
	var pips := ""
	for i in u.max_hp:
		pips += "▮" if i < u.hp else "▯"
	var tag: String = u.label
	v.label.text = (tag + "\n" if tag != "" else "") + pips
	v.label.modulate = u.color if tag != "" else Color.WHITE
	v.ring.material_override = Models.glow(UITheme.GOLD if selected else v.team, 0.95 if selected else 0.7)
	v.ring.scale = Vector3.ONE * (1.25 if selected else 1.0)
	if u.side == Game.REPUBLIC and u.ap <= 0:
		v.label.modulate = Color(v.label.modulate, 0.45)


## Walk a unit along a path of cells. Returns how long it takes.
func move_unit(u: Dictionary, path: Array) -> float:
	var v: Dictionary = _units[u.t.uid]
	var node: Node3D = v.node
	v.rig.state = TrooperRig.RUN
	# A smooth curve through the cells, so troopers round corners instead of
	# snapping, and turn to face where they're heading.
	var curve := Curve3D.new()
	curve.add_point(node.position)
	for c in path:
		curve.add_point(cell_pos(c))
	for i in range(1, curve.point_count - 1):
		var d := (curve.get_point_position(i + 1) - curve.get_point_position(i - 1)) * 0.22
		curve.set_point_in(i, -d)
		curve.set_point_out(i, d)
	var length := curve.get_baked_length()
	var step := 0.3
	var time := step * path.size()
	var tw := create_tween()
	tw.tween_method(func(t: float):
		var at := curve.sample_baked(t * length, true)
		var ahead := curve.sample_baked(minf(t * length + 0.4, length), true)
		var dir := ahead - at
		if dir.length() > 0.01:
			node.rotation.y = lerp_angle(node.rotation.y, atan2(dir.x, dir.z), 0.35)
		node.position = at, 0.0, 1.0, time).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_callback(func(): v.rig.state = TrooperRig.IDLE)
	return step * path.size() + 0.1


func face(u: Dictionary, target_cell: Vector2i) -> void:
	var v: Dictionary = _units[u.t.uid]
	var dir: Vector3 = cell_pos(target_cell) - v.node.position
	v.node.rotation.y = atan2(dir.x, dir.z)


## Turn, aim, fire a bolt. Returns how long it takes.
func shoot(u: Dictionary, target: Dictionary, hit: bool, dmg: int, killed: bool) -> float:
	var v: Dictionary = _units[u.t.uid]
	var tv: Dictionary = _units[target.t.uid]
	face(u, target.cell)
	v.rig.state = TrooperRig.AIM
	var from: Vector3 = v.node.position + Vector3(0, 1.35, 0) + (tv.node.position - v.node.position).normalized() * 0.6
	var to: Vector3 = tv.node.position + Vector3(0, 1.1, 0)
	if not hit:
		to += Vector3(randf_range(-1.2, 1.2), randf_range(-0.4, 0.9), randf_range(-1.2, 1.2))
	var bolt_col := Color("ff3b3b") if u.side == Game.CIS else Color("4fc3ff")
	var tw := create_tween()
	tw.tween_interval(0.35)
	for i in 2:
		tw.tween_callback(func():
			v.rig.recoil()
			Sfx.play_at("blaster_droid" if u.side == Game.CIS else "blaster_clone", v.node)
			_bolt(from, to, bolt_col))
		tw.tween_interval(0.12)
	tw.tween_interval(0.15)
	tw.tween_callback(func():
		_float_text(to + Vector3(0, 0.6, 0), "-%d" % dmg if hit else "Miss", Color("ff8080") if hit else Color("dde6f2"))
		if hit:
			Sfx.play_at("hit", tv.node, -4.0)
		if killed:
			die(target))
	tw.tween_interval(0.35)
	tw.tween_callback(func(): v.rig.state = TrooperRig.IDLE)
	return 1.3


## Lightsaber attack: dash in, swing, step back.
func slash(u: Dictionary, target: Dictionary, hit: bool, dmg: int, killed: bool) -> float:
	var v: Dictionary = _units[u.t.uid]
	var tv: Dictionary = _units[target.t.uid]
	face(u, target.cell)
	var home: Vector3 = v.node.position
	var lunge: Vector3 = home.lerp(tv.node.position, 0.45)
	var tw := create_tween()
	tw.tween_callback(func(): v.rig.state = TrooperRig.AIM)
	tw.tween_property(v.node, "position", lunge, 0.18)
	tw.tween_callback(func():
		v.rig.recoil()
		_float_text(tv.node.position + Vector3(0, 2.0, 0), "-%d" % dmg if hit else "Blocked", Color("ff8080") if hit else Color("dde6f2"))
		if killed:
			die(target))
	tw.tween_interval(0.25)
	tw.tween_property(v.node, "position", home, 0.25)
	tw.tween_callback(func(): v.rig.state = TrooperRig.IDLE)
	return 0.9


func heal(target: Dictionary) -> float:
	var v: Dictionary = _units[target.t.uid]
	_float_text(v.node.position + Vector3(0, 2.2, 0), "+3", Color("6fd36f"))
	return 0.6


func die(u: Dictionary) -> void:
	var v: Dictionary = _units[u.t.uid]
	v.label.visible = false
	v.ring.visible = false
	v.rig.state = TrooperRig.IDLE
	Sfx.play_at("droid_down" if u.side == Game.CIS else "hit", v.node)
	var tw := create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	if v.rig is TrooperRig and (v.rig as TrooperRig).play_death():
		tw.tween_interval(3.6)    # a death from the locomotion pack, then he sinks away
	else:
		tw.tween_property(v.rig, "rotation:x", -PI / 2, 0.55)
		tw.parallel().tween_property(v.rig, "position:y", 0.15, 0.55)
		tw.tween_interval(2.5)
	tw.tween_property(v.rig, "position:y", -0.6, 1.2)


## A crate or rock is blown away (fire support flattens cover).
func clear_cover(c: Vector2i) -> void:
	if not _cover.has(c):
		return
	var n: Node3D = _cover[c]
	_cover.erase(c)
	if not is_instance_valid(n):
		return
	var tw := n.create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_interval(0.9)
	tw.tween_property(n, "scale", Vector3.ONE * 0.05, 0.25)
	tw.tween_callback(n.queue_free)


## A salvo from orbit: heavy bolts fall on every tile of the zone, then the
## damage shows. hits: [{u, dmg, killed}]. Returns how long it takes.
func strike(centre: Vector2i, cells: Array, hits: Array, ours: bool) -> float:
	var col := Color("6fd0ff") if ours else Color("ff4a3a")
	var order := cells.duplicate()
	order.shuffle()
	var lean := Vector3(-9.0 if ours else 9.0, 38.0, -6.0)
	var tw := create_tween()
	tw.tween_interval(0.25)
	for i in order.size():
		var c: Vector2i = order[i]
		tw.tween_callback(func():
			var to := cell_pos(c) + Vector3(randf_range(-0.3, 0.3), 0.1, randf_range(-0.3, 0.3))
			_heavy_bolt(to + lean, to, col))
		tw.tween_interval(0.09)
	tw.tween_interval(0.75)
	tw.tween_callback(func():
		for h in hits:
			var u: Dictionary = h.u
			if not _units.has(u.t.uid):
				continue
			var v: Dictionary = _units[u.t.uid]
			_float_text(v.node.position + Vector3(0, 1.9, 0), "-%d" % int(h.dmg), Color("ffb347"))
			if h.killed:
				die(u))
	var _unused := centre
	return 0.25 + order.size() * 0.09 + 0.75 + 0.5


func _heavy_bolt(from: Vector3, to: Vector3, col: Color) -> void:
	var m := MeshInstance3D.new()
	var cap := CapsuleMesh.new()
	cap.radius = 0.16
	cap.height = 3.2
	m.mesh = cap
	m.material_override = Models.glow(col, 1.0)
	m.material_override.emission_energy_multiplier = 6.0
	_fx.add_child(m)
	m.position = from
	m.look_at_from_position(from, to, Vector3.UP)
	m.rotate_object_local(Vector3.RIGHT, PI / 2)
	var tw := m.create_tween()
	tw.tween_property(m, "position", to, 0.7)
	tw.tween_callback(func():
		_blast(to, col)
		m.queue_free())


## The flash and the dirt where a heavy bolt lands.
func _blast(at: Vector3, col: Color) -> void:
	var ball := MeshInstance3D.new()
	var sp := SphereMesh.new()
	sp.radius = 0.5
	sp.height = 1.0
	ball.mesh = sp
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(1.0, 0.75, 0.4, 0.9).lerp(col, 0.25)
	ball.material_override = mat
	ball.position = at + Vector3(0, 0.3, 0)
	_fx.add_child(ball)
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.7, 0.4)
	light.omni_range = 7.0
	light.light_energy = 5.0
	ball.add_child(light)
	Sfx.play_at("explosion", ball, -3.0, 0.2)
	var tw := ball.create_tween().set_parallel(true)
	tw.tween_property(ball, "scale", Vector3.ONE * 3.4, 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(mat, "albedo_color:a", 0.0, 0.45)
	tw.tween_property(light, "light_energy", 0.0, 0.45)
	tw.chain().tween_callback(ball.queue_free)


func _bolt(from: Vector3, to: Vector3, col: Color) -> void:
	var m := MeshInstance3D.new()
	var cap := CapsuleMesh.new()
	cap.radius = 0.05
	cap.height = 0.9
	m.mesh = cap
	m.material_override = Models.glow(col, 1.0)
	m.material_override.emission_energy_multiplier = 4.0
	_fx.add_child(m)
	m.position = from
	m.look_at_from_position(from, to, Vector3.UP)
	m.rotate_object_local(Vector3.RIGHT, PI / 2)
	var light := OmniLight3D.new()
	light.light_color = col
	light.omni_range = 3.0
	light.light_energy = 2.0
	m.add_child(light)
	var dur := from.distance_to(to) / 45.0
	var tw := m.create_tween()
	tw.tween_property(m, "position", to, dur)
	tw.tween_callback(m.queue_free)


func _float_text(p: Vector3, text: String, col: Color) -> void:
	var l := Label3D.new()
	l.font = UITheme.font(400)
	l.text = text
	l.modulate = col
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.font_size = 64
	l.pixel_size = 0.01
	l.outline_size = 12
	l.position = p
	_fx.add_child(l)
	var tw := l.create_tween().set_parallel(true)
	tw.tween_property(l, "position:y", p.y + 1.2, 1.1)
	tw.tween_property(l, "modulate:a", 0.0, 1.1).set_delay(0.4)
	tw.chain().tween_callback(l.queue_free)


# ================================================================ overlay

## Highlights: blue tiles you can move to, a white hover square, a red aim line.
## zone = the 3x3 of a fire support call you're aiming (orange); danger =
## where their bombardment lands next (red).
func draw_overlay(moves: Dictionary, hover: Vector2i, aim_from: Vector2i, aim_to: Vector2i, zone: Array = [], danger: Array = []) -> void:
	var im: ImmediateMesh = _overlay.mesh
	im.clear_surfaces()
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	var any := false
	for c in moves:
		_quad(im, c, 0.42, Color(0.35, 0.75, 1.0, 0.28))
		any = true
	for c in danger:
		_quad(im, c, 0.48, Color(0.85, 0.0, 0.08, 0.6))
		any = true
	for c in zone:
		_quad(im, c, 0.48, Color(1.0, 0.5, 0.05, 0.7 if c == hover else 0.5))
		any = true
	if hover.x >= 0 and hover.y >= 0 and hover.x < cols and hover.y < rows:
		_quad(im, hover, 0.47, Color(1, 1, 1, 0.22))
		any = true
	if not any:
		_quad(im, Vector2i(-100, -100), 0.0, Color(0, 0, 0, 0))
	im.surface_end()
	if aim_from.x >= 0:
		im.surface_begin(Mesh.PRIMITIVE_LINES)
		var a := cell_pos(aim_from) + Vector3(0, 1.2, 0)
		var b := cell_pos(aim_to) + Vector3(0, 1.2, 0)
		im.surface_set_color(Color(1, 0.35, 0.35, 0.8))
		im.surface_add_vertex(a)
		im.surface_set_color(Color(1, 0.35, 0.35, 0.8))
		im.surface_add_vertex(b)
		im.surface_end()


func _quad(im: ImmediateMesh, c: Vector2i, half: float, col: Color) -> void:
	var p := cell_pos(c) + Vector3(0, 0.08, 0)
	var h := CELL * half
	var corners := [p + Vector3(-h, 0, -h), p + Vector3(h, 0, -h), p + Vector3(h, 0, h), p + Vector3(-h, 0, h)]
	for i in [0, 1, 2, 0, 2, 3]:
		im.surface_set_color(col)
		im.surface_add_vertex(corners[i])


# ================================================================ camera

func _update_camera() -> void:
	var pitch := deg_to_rad(_cam_pitch)
	var dir := Vector3(sin(_cam_yaw) * cos(pitch), sin(pitch), cos(_cam_yaw) * cos(pitch))
	camera.position = _cam_target + dir * _cam_dist
	camera.look_at(_cam_target)


func camera_input(event: InputEvent) -> bool:
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_MIDDLE:
			_dragging = event.pressed
			return true
		if event.pressed and event.button_index == MOUSE_BUTTON_WHEEL_UP:
			_cam_dist = maxf(8.0, _cam_dist - 1.5)
			_update_camera()
			return true
		if event.pressed and event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_cam_dist = minf(45.0, _cam_dist + 1.5)
			_update_camera()
			return true
	elif event is InputEventMouseMotion and _dragging:
		_cam_yaw -= event.relative.x * 0.006
		_cam_pitch = clampf(_cam_pitch + event.relative.y * 0.2, 25.0, 85.0)
		_update_camera()
		return true
	return false


func _process(delta: float) -> void:
	if not visible:
		return
	if _flyby_timer > 0.0:
		_flyby_timer -= delta
		if _flyby_timer <= 0.0:
			_flyby()
			_flyby_timer = randf_range(14.0, 25.0)
	var pan := Vector2(Input.get_axis("ui_left", "ui_right"), Input.get_axis("ui_up", "ui_down"))
	if Input.is_key_pressed(KEY_A): pan.x -= 1
	if Input.is_key_pressed(KEY_D): pan.x += 1
	if Input.is_key_pressed(KEY_W): pan.y -= 1
	if Input.is_key_pressed(KEY_S): pan.y += 1
	var turn := 0.0
	if Input.is_key_pressed(KEY_Q): turn -= 1
	if Input.is_key_pressed(KEY_E): turn += 1
	if pan != Vector2.ZERO or turn != 0.0:
		var right := Vector3(cos(_cam_yaw), 0, -sin(_cam_yaw))
		var fwd := Vector3(sin(_cam_yaw), 0, cos(_cam_yaw))
		_cam_target += (right * pan.x + fwd * pan.y) * delta * 14.0
		_cam_target.x = clampf(_cam_target.x, -20, 20)
		_cam_target.z = clampf(_cam_target.z, -15, 15)
		_cam_yaw += turn * delta * 1.5
		_update_camera()


# ================================================================ air support

## A model scaled so its longest side is length metres, nose along +Z.
func _air_model(paths: Array, length: float, turn_deg: float) -> Node3D:
	var m := Models.load_model(paths)
	if m == null:
		return null
	var b := Models.bounds(m, Transform3D.IDENTITY)
	var big: float = max(b.size.x, max(b.size.y, b.size.z))
	var holder := Node3D.new()
	var spin := Node3D.new()
	spin.rotation_degrees.y = turn_deg
	holder.add_child(spin)
	m.scale = Vector3.ONE * (length / big)
	m.position = -b.get_center() * (length / big)
	spin.add_child(m)
	return holder


## The battle opens with a LAAT/i gunship dropping your squad off: it swoops
## in, hovers over them, then climbs away.
func _fly_in(units: Array) -> void:
	var centre := Vector3.ZERO
	var n := 0
	for u in units:
		if u.side == Game.REPUBLIC:
			centre += cell_pos(u.cell)
			n += 1
	if n == 0:
		return
	centre /= n
	var laat := _air_model(LAAT_MODELS, 12.0, LAAT_TURN)
	if laat == null:
		return
	_fx.add_child(laat)
	Sfx.play("laat_pass", -3.0)
	var hover := centre + Vector3(-1.5, 7.0, -6.0)
	var start := hover + Vector3(-55, 14, -25)
	var leave := hover + Vector3(-40, 35, 50)
	laat.position = start
	laat.look_at(hover, Vector3.UP, true)
	var tw := create_tween()
	tw.tween_property(laat, "position", hover, 1.8).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(laat, "rotation:x", deg_to_rad(-8), 1.8)
	tw.tween_interval(0.8)
	tw.tween_callback(func():
		if is_instance_valid(laat):
			laat.look_at(leave, Vector3.UP, true))
	tw.tween_property(laat, "position", leave, 2.0).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(laat.queue_free)


## Every so often a pair of V-19 Torrents streak over the battlefield.
func _flyby() -> void:
	var dir := Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)).normalized()
	if dir.length() < 0.1:
		dir = Vector3.RIGHT
	var side := Vector3(-dir.z, 0, dir.x)
	Sfx.play("v19_pass", -4.0, 0.1)
	# With ARC-170s from your factories, they take some of the passes.
	var arc := Game.fighters_total() > 0 and randf() < 0.5
	for i in 2:
		var f := _air_model(ARC170_MODELS, 7.0, ARC170_TURN) if arc else _air_model(V19_MODELS, 6.0, V19_TURN)
		if f == null:
			return
		_fx.add_child(f)
		var off := side * (i * 5.0 - 2.5) - dir * i * 4.0 + Vector3(0, 16 + i * 1.5, 0)
		var a := -dir * 90.0 + off
		var b := dir * 90.0 + off
		f.position = a
		f.look_at(b, Vector3.UP, true)
		f.rotation.z = deg_to_rad(randf_range(-20, 20))
		var tw := create_tween()
		tw.tween_interval(i * 0.25)
		tw.tween_property(f, "position", b, 3.2)
		tw.tween_callback(f.queue_free)
