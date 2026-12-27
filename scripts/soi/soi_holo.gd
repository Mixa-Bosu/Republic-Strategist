class_name SoiHolo
extends Node3D
## What the little projector on a crate shows (Soi's story): the men at the
## other end, small and blue, and a map of Jygat with the droids' fortress over
## the valley from it, for the plan.
##
##   say([ids])        those men stand on it ([] = nobody)
##   map(what)         "off", "all", or one thing in gold: city, army, array, guns, hub

const TALL := 0.86
const BLUE := Color("7fc4ff")
const GOLD := Color("ffc24a")

var place: LivePlace
var _men: Array = []             # [id, rig, whoever had that id before]
var _map: Node3D
var _bits := {}                  # name -> [meshes]
var _beam: MeshInstance3D
var _t := 0.0


static func on(p: LivePlace, at: Vector3, yaw := 0.0) -> SoiHolo:
	var h := SoiHolo.new()
	h.place = p
	h.position = at
	h.rotation.y = deg_to_rad(yaw)
	p.add_child(h)
	h._foot()
	return h


## The projector itself: a flat round thing with a glass eye.
func _foot() -> void:
	for e in [[0.21, 0.24, 0.05, 0.025, Models.mat(Color("2c3036"), 0.6, 0.5)], [0.15, 0.15, 0.012, 0.055, Models.glow(BLUE, 1.6)]]:
		var m := MeshInstance3D.new()
		var c := CylinderMesh.new()
		c.top_radius = e[0]
		c.bottom_radius = e[1]
		c.height = e[2]
		c.radial_segments = 24
		c.rings = 1
		m.mesh = c
		m.position.y = e[3]
		m.material_override = e[4]
		add_child(m)
	var mat := ShaderMaterial.new()
	mat.shader = RoomScreens._shader("beam", RoomScreens.BEAM_SHADER)
	mat.set_shader_parameter("strength", 0.35)
	mat.set_shader_parameter("rings", 0.6)
	_beam = MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = 0.42
	c.bottom_radius = 0.13
	c.height = 0.24
	c.cap_top = false
	c.cap_bottom = false
	_beam.mesh = c
	_beam.position.y = 0.18
	_beam.material_override = mat
	_beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_beam.visible = false
	add_child(_beam)
	var l := OmniLight3D.new()
	l.name = "Glow"
	l.light_color = BLUE
	l.light_energy = 0.0
	l.omni_range = 3.2
	l.position.y = 0.6
	add_child(l)


func _lit() -> void:
	var yes := not _men.is_empty() or (_map != null and _map.visible)
	_beam.visible = yes
	(get_node("Glow") as OmniLight3D).light_energy = 1.5 if yes else 0.0


func say(ids: Array) -> void:
	var was := _men.size()
	_men_off()
	if ids.is_empty():
		_lit()
		if was > 0:
			Sfx.play_at("holo_off", self, -8.0)
		return
	map("off")
	var stage := place.stage
	var mat := ShaderMaterial.new()
	mat.shader = RoomScreens._shader("holo", RoomScreens.HOLO_SHADER)
	mat.set_shader_parameter("strength", 1.05)
	var sets := [["idle"], ["unarmed_idle", "walk/one_hip"], ["life/listening", "walk/at_ease", "idle"]]
	for i in ids.size():
		var id := String(ids[i])
		var x := (float(i) - (ids.size() - 1) / 2.0) * 0.46
		var rig := TrooperRig.create(TALL, Color.WHITE, stage.look_of(id) if stage != null else Cast.look_of(id), false)
		rig.set_meta("holo", true)
		rig.anim_set = "hub"
		rig.anim = String(sets[mini(ids.size(), 3) - 1][i % sets[mini(ids.size(), 3) - 1].size()])
		rig.transform = transform * Transform3D(Basis(Vector3.UP, -x * 0.5), Vector3(x, 0.07, absf(x) * 0.12))
		place.add_child(rig)
		for g: MeshInstance3D in rig.find_children("*", "MeshInstance3D", true, false):
			g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			g.extra_cull_margin = 2.0
			if g.mesh != null:
				for k in g.mesh.get_surface_count():
					g.set_surface_override_material(k, mat)
		if stage == null:
			_men.append([id, rig, null])
			continue
		var who := stage.key(id)
		var old: LiveMan = stage.men.get(who)
		var man := ShipCaller.take_in(stage, who, rig, TALL * 0.92)
		man.free = true
		man.pose = "unarmed_idle"
		if man.body != null:
			man.body.active = false
		place.on_air.append(who)
		_men.append([who, rig, old])
	_lit()
	Sfx.play_at("holo_on", self, -3.0)


func _men_off() -> void:
	var stage := place.stage
	for c in _men:
		place.on_air.erase(c[0])
		if stage != null and stage.men.has(c[0]) and (stage.men[c[0]] as LiveMan).rig == c[1]:
			for b: LiveBox in stage._boxes:
				if b.man == stage.men[c[0]]:
					b.hush()
			if stage._spoke == stage.men[c[0]]:
				stage._spoke = null
			for o: LiveMan in stage.men.values():
				if o.look is LiveMan and o.look == stage.men[c[0]]:
					o.look = null      # (he looks at the crate till somebody speaks)
					o.hears(position + Vector3(0, 0.4, 0), 0.0)
			stage.men.erase(c[0])
			if c[2] != null:
				stage.men[c[0]] = c[2]
		(c[1] as Node3D).queue_free()
	_men.clear()


# ================================================================ the map

func map(what: String) -> void:
	if what == "off":
		if _map != null:
			_map.visible = false
		_lit()
		return
	_men_off()
	if _map == null:
		_draw_map()
	var on_ := _map.visible
	_map.visible = true
	for k in _bits:
		for m: MeshInstance3D in _bits[k]:
			var a := 1.0 if what == "all" or k == what else 0.62
			m.material_override = _light(GOLD if k == what else BLUE, a * (0.55 if k == "land" else (0.24 if m.has_meta("fill") else 1.0)))
	_lit()
	if not on_:
		Sfx.play_at("holo_on", self, -5.0)


var _mats := {}

func _light(c: Color, a: float) -> Material:
	var k := "%s%.2f" % [c.to_html(false), a]
	if not _mats.has(k):
		_mats[k] = HoloMap.glow(c, a)
	return _mats[k]


func _bit(called: String, mesh: Mesh, at := Vector3.ZERO, fill := false) -> void:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.position = at
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if fill:
		m.set_meta("fill", true)
	_map.add_child(m)
	if not _bits.has(called):
		_bits[called] = []
	_bits[called].append(m)


## Boxes, each a pale body with bright edges.
func _blocks(called: String, rows: Array) -> void:
	var body := SurfaceTool.new()
	body.begin(Mesh.PRIMITIVE_TRIANGLES)
	var edge := SurfaceTool.new()
	edge.begin(Mesh.PRIMITIVE_LINES)
	for e in rows:
		var s: Vector3 = e[0]
		var t := Transform3D(Basis.from_euler((e[2] as Vector3) * (PI / 180.0)) if e.size() > 2 else Basis.IDENTITY, e[1])
		var b := BoxMesh.new()
		b.size = s
		body.append_from(b, 0, t)
		for i in 8:
			var p := Vector3(0.5 if i & 1 else -0.5, 0.5 if i & 2 else -0.5, 0.5 if i & 4 else -0.5)
			for k in [1, 2, 4]:
				if not (i & k):
					edge.add_vertex(t * (p * s))
					edge.add_vertex(t * ((p + Vector3(1.0 if k == 1 else 0.0, 1.0 if k == 2 else 0.0, 1.0 if k == 4 else 0.0)) * s))
	_bit(called, body.commit(), Vector3.ZERO, true)
	_bit(called, edge.commit())


## The city on this side of a valley, their fortress on the other, the tower
## with the array over everything, two guns on the ledge between.
func _draw_map() -> void:
	_map = Node3D.new()
	_map.position.y = 0.36
	_map.scale = Vector3.ONE * 1.3
	add_child(_map)
	var r := RandomNumberGenerator.new()
	r.seed = 12
	# The land in lines.
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_LINES)
	var n := 22
	var w := 1.3
	var y := func(x: float, z: float) -> float:
		var v := smoothstep(0.02, 0.2, x + 0.12) * (1.0 - smoothstep(0.2, 0.36, x))
		return -0.13 * v + 0.05 * sin(x * 9.0 + z * 3.0) * sin(z * 11.0) * (0.3 + v) + 0.13 * smoothstep(0.32, 0.6, absf(z)) * (0.6 + 0.4 * sin(x * 13.0))
	for i in n + 1:
		for j in n:
			var a := -w * 0.5 + w * i / n
			var b := -w * 0.5 + w * j / n
			var c := b + w / n
			for e in [[a, b, a, c], [b, a, c, a]]:
				if Vector2(e[0], e[1]).length() < 0.64 and Vector2(e[2], e[3]).length() < 0.64:
					st.add_vertex(Vector3(e[0], y.call(e[0], e[1]), e[1]))
					st.add_vertex(Vector3(e[2], y.call(e[2], e[3]), e[3]))
	_bit("land", st.commit(), Vector3.ZERO)
	var rows := []
	for i in 30:
		var s := Vector3(r.randf_range(0.035, 0.065), r.randf_range(0.03, 0.14), r.randf_range(0.035, 0.065))
		var at := Vector3(-0.4 + r.randfn(0.0, 0.085), 0, r.randfn(0.0, 0.14))
		rows.append([s, at + Vector3(0, y.call(at.x, at.z) + s.y * 0.5, 0), Vector3(0, r.randi() % 4 * 10.0, 0)])
	_blocks("city", rows)
	# Their fortress: walls, the hub, and the tower.
	var f := Vector3(0.42, y.call(0.42, -0.02), -0.02)
	rows = []
	for e in [[Vector3(0.24, 0.03, 0.012), Vector3(0, 0.015, 0.1)], [Vector3(0.24, 0.03, 0.012), Vector3(0, 0.015, -0.1)], [Vector3(0.012, 0.03, 0.2), Vector3(0.12, 0.015, 0)], [Vector3(0.012, 0.03, 0.2), Vector3(-0.12, 0.015, 0)], [Vector3(0.05, 0.03, 0.03), Vector3(0.06, 0.015, 0.05)]]:
		rows.append([e[0], f + e[1]])
	for e in [[0.026, 0.0], [0.018, 0.17], [0.012, 0.34]]:
		rows.append([Vector3(e[0], 0.17, e[0]), f + Vector3(0.03, 0.085 + float(e[1]), 0.0)])
	_blocks("fort", rows)
	_blocks("hub", [[Vector3(0.09, 0.05, 0.06), f + Vector3(-0.05, 0.025, -0.045)]])
	var dish := CylinderMesh.new()
	dish.top_radius = 0.085
	dish.bottom_radius = 0.02
	dish.height = 0.03
	dish.radial_segments = 20
	_bit("array", dish, f + Vector3(0.03, 0.53, 0.0), true)
	for e in [0.085, 0.115]:
		var ring := TorusMesh.new()
		ring.inner_radius = float(e)
		ring.outer_radius = float(e) + 0.007
		ring.rings = 28
		ring.ring_segments = 6
		_bit("array", ring, f + Vector3(0.03, 0.545, 0.0))
	# The guns on the ledge, and what is gathering for the city.
	rows = []
	for z in [0.2, 0.33]:
		var g := Vector3(-0.15, 0, z)
		rows.append([Vector3(0.05, 0.03, 0.05), g + Vector3(0, y.call(g.x, g.z) + 0.02, 0)])
		rows.append([Vector3(0.12, 0.014, 0.016), g + Vector3(0.05, y.call(g.x, g.z) + 0.06, 0), Vector3(0, 12, 18)])
	_blocks("guns", rows)
	rows = []
	for i in 32:
		var at := Vector3(-0.2 + 0.05 * (i % 4) + r.randf() * 0.012, 0, -0.42 + 0.036 * (i / 4) + r.randf() * 0.012)
		rows.append([Vector3(0.034, 0.02, 0.024) if i % 6 == 0 else Vector3(0.01, 0.024, 0.01), at + Vector3(0, y.call(at.x, at.z) + 0.014, 0)])
	_blocks("army", rows)


func _process(dt: float) -> void:
	_t += dt
	if _map != null and _map.visible:
		_map.rotation.y = sin(_t * 0.18) * 0.22
