extends LiveLand
## The comms room of the droids' outpost on Anaxes: small and dark, daylight
## through a broken window, consoles under it, and in the corner the
## long-range transmitter that goes up through the roof into the mast.
##
## [place outpost_comms]
## [place outpost_comms dead]   after the call: the transmitter is burnt out,
##                              half the screens are dark, smoke
## Cues: warm on|off     the transmitter comes up; "on" once more: it sends
##       you on|off      you, in light, over the little projector (the call is
##                       patched through to the ship)
##       fry             it burns out (what "dead" looks like from the start)

const W := 3.2                             # half as wide
const NORTH := -2.9                        # the window's wall
const SOUTH := 2.7
const H := 2.8
const SILL := 1.02
const HEAD := 2.28
const PANES := [[-2.05, -0.86], [-0.74, 0.62], [0.74, 1.95]]
const TX := Vector3(-2.45, 0.0, 0.05)      # the transmitter
const PLATE := Vector3(1.05, 0.0, 0.35)    # and the projector you stand on
const AMBER := Color("ffb45c")

var _dead := false
var _heat := 0.3                           # how hot the transmitter's core is
var _heat_to := 0.3
var _core: ShaderMaterial
var _coil: ShaderMaterial
var _core_light: OmniLight3D
var _screens: Array = []                   # [material, its colour, dies]
var _screen_light: OmniLight3D
var _tube: Array
var _tube_light: SpotLight3D
var _plate_k := 0.0
var _plate_to := 0.0
var _plate_mat: Array
var _plate_light: OmniLight3D
var _you: Node3D
var _far: LivePlace


func build(args: Array) -> void:
	_dead = "dead" in args
	sun.visible = false
	_outside()
	_shell()
	_window()
	_desks()
	_transmitter()
	_rest()
	_lights()
	_marks()
	_cameras()
	sound = "console_work"
	sound_db = -4.0
	if _dead:
		_burnt(true)


## The yard, as it is out there. The window looks east over it.
func _outside() -> void:
	_far = load("res://scripts/live/places/outpost.gd").new()
	add_child(_far)
	_far.build(["far"])
	_far.transform = Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3.ZERO)
	_far.position = -(_far.basis * Vector3(-10.6, 0.0, 3.2)) + Vector3(0, -0.55, 0.0)
	env = _far.env
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("5c6478")
	env.ambient_light_energy = 0.5
	env.background_energy_multiplier = 1.9
	env.tonemap_exposure = 1.3
	env.glow_intensity = 0.7
	# (so bright out there that it's nearly white from in here)
	var s: DirectionalLight3D = _far.get("sun")
	s.light_energy = 4.6
	s.directional_shadow_max_distance = 42.0
	_unseen()
	rim = 0.45
	rim_col = Color("ffdcb0")


## What stands beside this room or behind it can't be seen through its window.
func _unseen() -> void:
	for c: Node3D in _far.get_children().filter(func(n): return n is Node3D and not n is Light3D):
		var b := Models.bounds(c, Transform3D.IDENTITY)
		var at := (_far.transform * b).position.z if b.size != Vector3.ZERO else (_far.transform * c.position).z
		if at > NORTH - 1.2:
			c.visible = false


# ---------------------------------------------------------------- the room

func _shell() -> void:
	var pad := worn(Color("6b5846"), 1.6, 0.8, 0.8, 0.05, 0.35)
	var pad2 := worn(Color("584838"), 1.6, 0.8, 0.8, 0.05, 0.35)
	var steel := worn(Color("77695a"), 1.4, 0.9, 0.55, 0.25, 0.2)
	var dark := worn(Color("2b2724"), 1.6, 0.8, 0.7, 0.2, 0.2)
	var grey := worn(Color("4a4440"), 1.2, 1.0, 0.6, 0.2, 0.0)
	# The floor, plate by plate, and the roof.
	for i in 5:
		for j in 5:
			slab(grey if (i + j) % 2 == 0 else worn(Color("433d39"), 1.2, 1.0, 0.6, 0.2, 0.0), Vector3(1.26, 0.1, 1.14), Vector3(-W + 0.64 + i * 1.28, -0.05, NORTH + 0.56 + j * 1.14))
	pour()
	box(Vector3(W * 2.0 + 0.6, 0.2, 9.0), Vector3(0, -0.16, 0.9), dark)
	box(Vector3(W * 2.0 + 0.8, 0.3, SOUTH - NORTH + 0.8), Vector3(0, H + 0.16, (SOUTH + NORTH) * 0.5), dark)
	for z in [-1.7, -0.2, 1.3]:
		slab(steel, Vector3(W * 2.0, 0.22, 0.2), Vector3(0, H - 0.1, z))
	pour()
	# Padded walls between steel ribs, as the droids' own comms rooms have them.
	var side := func(at: Vector3, yaw: float, long: float, from: float, to: float) -> void:
		var b := Basis(Vector3.UP, deg_to_rad(yaw))
		slab(dark, Vector3(long, H, 0.24), at + b * Vector3(0, H * 0.5, -0.17), Vector3(0, yaw, 0))
		var n := maxi(1, roundi((to - from) / 1.1))
		var s := (to - from) / n
		for i in n:
			var x := from + s * (i + 0.5)
			for e in [[0.62, 0.86], [1.52, 0.8]]:
				slab(pad if (i + int(e[0] * 2.0)) % 2 == 0 else pad2, Vector3(s - 0.14, e[1], 0.1), at + b * Vector3(x, e[0], 0.0), Vector3(0, yaw, 0))
		for i in n + 1:
			slab(steel, Vector3(0.09, H, 0.13), at + b * Vector3(from + s * i, H * 0.5, 0.01), Vector3(0, yaw, 0))
		slab(steel, Vector3(to - from, 0.16, 0.14), at + b * Vector3((from + to) * 0.5, 0.08, 0.01), Vector3(0, yaw, 0))
		slab(steel, Vector3(to - from, 0.1, 0.2), at + b * Vector3((from + to) * 0.5, 2.05, 0.03), Vector3(0, yaw, 0))
	side.call(Vector3(-W, 0, (SOUTH + NORTH) * 0.5), 90.0, SOUTH - NORTH + 0.5, -2.8, 2.8)
	pour()
	side.call(Vector3(W, 0, (SOUTH + NORTH) * 0.5), -90.0, SOUTH - NORTH + 0.5, -2.8, 2.8)
	pour()
	# South, with the door in it.
	var gap := Vector2(-2.4, -1.2)
	side.call(Vector3((gap.y + W) * 0.5, 0, SOUTH), 180.0, W - gap.y, -(W - gap.y) * 0.5, (W - gap.y) * 0.5)
	slab(dark, Vector3(gap.x + W, H, 0.24), Vector3((gap.x - W) * 0.5, H * 0.5, SOUTH + 0.17))
	slab(dark, Vector3(gap.y - gap.x, H - 2.2, 0.24), Vector3((gap.x + gap.y) * 0.5, (H + 2.2) * 0.5, SOUTH + 0.17))
	for x in gap_edges(gap):
		slab(steel, Vector3(0.14, 2.3, 0.42), Vector3(x, 1.15, SOUTH + 0.08))
	slab(steel, Vector3(gap.y - gap.x + 0.28, 0.16, 0.42), Vector3((gap.x + gap.y) * 0.5, 2.28, SOUTH + 0.08))
	pour()
	# The way in behind it.
	for s in [-1.0, 1.0]:
		slab(pad2, Vector3(0.2, H, 3.4), Vector3((gap.x + gap.y) * 0.5 + s * 0.95, H * 0.5, SOUTH + 2.0))
	slab(dark, Vector3(2.4, 0.2, 3.4), Vector3((gap.x + gap.y) * 0.5, 2.6, SOUTH + 2.0))
	slab(pad, Vector3(2.4, H, 0.2), Vector3((gap.x + gap.y) * 0.5, H * 0.5, SOUTH + 3.7))
	pour()
	walls = [[Vector2(-1, 0), W - 0.15], [Vector2(1, 0), W - 0.15], [Vector2(0, -1), -(NORTH + 0.15)], [Vector2(0, 1), SOUTH + 3.5]]
	wall_between(Vector2(gap.y, SOUTH + 0.1), Vector2(W, SOUTH + 0.1), 0.3)
	wall_between(Vector2(-W, SOUTH + 0.1), Vector2(gap.x, SOUTH + 0.1), 0.3)
	wall_between(Vector2(gap.y + 0.1, SOUTH), Vector2(gap.y + 0.1, SOUTH + 3.5), 0.2)
	wall_between(Vector2(gap.x - 0.1, SOUTH), Vector2(gap.x - 0.1, SOUTH + 3.5), 0.2)


static func gap_edges(gap: Vector2) -> Array:
	return [gap.x - 0.05, gap.y + 0.05]


## Three panes, the middle one shot out: what is left of it stands in the frame.
func _window() -> void:
	var dark := worn(Color("2b2724"), 1.6, 0.8, 0.7, 0.2, 0.2)
	var pad := worn(Color("6b5846"), 1.6, 0.8, 0.8, 0.05, 0.35)
	var steel := worn(Color("8a7a68"), 1.2, 0.9, 0.55, 0.25, 0.0)
	var from := float(PANES[0][0]) - 0.1
	var to := float(PANES[2][1]) + 0.1
	slab(dark, Vector3(W * 2.0 + 0.5, SILL, 0.3), Vector3(0, SILL * 0.5, NORTH - 0.15))
	slab(dark, Vector3(W * 2.0 + 0.5, H - HEAD, 0.3), Vector3(0, (H + HEAD) * 0.5, NORTH - 0.15))
	slab(dark, Vector3(from + W + 0.25, HEAD - SILL, 0.3), Vector3((from - W - 0.25) * 0.5, (HEAD + SILL) * 0.5, NORTH - 0.15))
	slab(dark, Vector3(W + 0.25 - to, HEAD - SILL, 0.3), Vector3((to + W + 0.25) * 0.5, (HEAD + SILL) * 0.5, NORTH - 0.15))
	slab(pad, Vector3(W + from - 0.2, 1.2, 0.1), Vector3((from - W) * 0.5, 1.62, NORTH + 0.02))
	slab(pad, Vector3(W - to - 0.2, 1.2, 0.1), Vector3((to + W) * 0.5, 1.62, NORTH + 0.02))
	slab(steel, Vector3(to - from + 0.2, 0.09, 0.5), Vector3((from + to) * 0.5, SILL, NORTH - 0.08))
	slab(steel, Vector3(to - from + 0.2, 0.12, 0.44), Vector3((from + to) * 0.5, HEAD, NORTH - 0.1))
	for x in [from, to, (float(PANES[0][1]) + float(PANES[1][0])) * 0.5, (float(PANES[1][1]) + float(PANES[2][0])) * 0.5]:
		slab(steel, Vector3(0.13, HEAD - SILL, 0.4), Vector3(x, (HEAD + SILL) * 0.5, NORTH - 0.1))
	pour()
	var glass := StandardMaterial3D.new()
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.albedo_color = Color(0.62, 0.62, 0.55, 0.16)
	glass.roughness = 0.12
	glass.cull_mode = BaseMaterial3D.CULL_DISABLED
	for i in [0, 2]:
		var q := MeshInstance3D.new()
		var m := QuadMesh.new()
		m.size = Vector2(float(PANES[i][1]) - float(PANES[i][0]), HEAD - SILL)
		q.mesh = m
		q.material_override = glass
		q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		q.position = Vector3((float(PANES[i][0]) + float(PANES[i][1])) * 0.5, (HEAD + SILL) * 0.5, NORTH - 0.14)
		add_child(q)
	# Shards in the frame, on the desk and on the floor.
	var shard := glass.duplicate() as StandardMaterial3D
	shard.albedo_color = Color(0.82, 0.86, 0.82, 0.42)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tri := func(a: Vector3, b: Vector3, c: Vector3) -> void:
		st.set_normal((b - a).cross(c - a).normalized())
		for v in [a, b, c]:
			st.add_vertex(v)
	var x0 := float(PANES[1][0])
	var x1 := float(PANES[1][1])
	var z := NORTH - 0.14
	var x := x0
	while x < x1 - 0.05:
		var w := rng.randf_range(0.08, 0.26)
		var e := minf(x + w, x1)
		tri.call(Vector3(x, SILL + 0.04, z), Vector3(e, SILL + 0.04, z), Vector3(lerpf(x, e, rng.randf_range(0.1, 0.9)), SILL + 0.04 + rng.randf_range(0.05, 0.34), z))
		if rng.randf() < 0.7:
			tri.call(Vector3(x, HEAD - 0.06, z), Vector3(lerpf(x, e, rng.randf_range(0.2, 0.8)), HEAD - 0.06 - rng.randf_range(0.04, 0.22), z), Vector3(e, HEAD - 0.06, z))
		x = e
	for s in [0, 1]:
		var y := SILL + 0.1
		var sx := x0 if s == 0 else x1
		while y < HEAD - 0.15:
			var y2 := y + rng.randf_range(0.12, 0.3)
			tri.call(Vector3(sx, y, z), Vector3(sx + (0.05 + rng.randf() * 0.2) * (1.0 if s == 0 else -1.0), (y + y2) * 0.5, z), Vector3(sx, minf(y2, HEAD - 0.06), z))
			y = y2
	for i in 46:
		var p := Vector3(rng.randf_range(-1.3, 1.3), 0.008, rng.randf_range(-1.95, 0.5) - 0.2)
		if i < 14:
			p = Vector3(rng.randf_range(-0.8, 0.8), 0.93 + rng.randf() * 0.02, NORTH + rng.randf_range(0.15, 0.3))
		var r := rng.randf_range(0.02, 0.07)
		var a := rng.randf() * TAU
		tri.call(p + Vector3(cos(a), 0, sin(a)) * r, p + Vector3(cos(a + 2.2), 0.06, sin(a + 2.2)) * r, p + Vector3(cos(a + 4.0), 0.0, sin(a + 4.0)) * r * 0.8)
	var n := MeshInstance3D.new()
	n.mesh = st.commit()
	n.material_override = shard
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(n)


func _screen(size: Vector2, at: Vector3, turn: Vector3, col: Color, dies := true, up: Node3D = null) -> MeshInstance3D:
	var m := CineKit.shader_mat(SCREEN, {"col": Vector3(col.r, col.g, col.b), "seed": 1.7 * _screens.size()})
	_screens.append([m, col, dies])
	var n := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = size
	n.mesh = q
	n.material_override = m
	n.position = at
	n.rotation_degrees = turn
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	(up if up != null else self).add_child(n)
	return n


## The consoles: a row under the window, slanted tops with keys and a screen.
func _desks() -> void:
	var body := worn(Color("574c42"), 1.2, 0.9, 0.55, 0.25, 0.3)
	var top := worn(Color("3a342f"), 0.9, 0.7, 0.5, 0.3, 0.0)
	var trim := worn(Color("8a7a68"), 0.9, 0.9, 0.5, 0.3, 0.0)
	var cols := [Color(1.0, 0.62, 0.25), Color(0.35, 0.85, 1.0), Color(0.45, 1.0, 0.6)]
	for i in 3:
		var x := -1.35 + i * 1.36
		slab(body, Vector3(1.3, 0.72, 0.56), Vector3(x, 0.4, NORTH + 0.36))
		slab(body, Vector3(1.24, 0.5, 0.1), Vector3(x, 0.42, NORTH + 0.66))
		slab(top, Vector3(1.32, 0.07, 0.74), Vector3(x, 0.86, NORTH + 0.42), Vector3(17, 0, 0))
		slab(trim, Vector3(1.34, 0.05, 0.05), Vector3(x, 0.765, NORTH + 0.79))
		slab(trim, Vector3(0.05, 0.86, 0.6), Vector3(x + 0.67, 0.44, NORTH + 0.38))
		var keys := []
		for k in 30:
			var on_ := rng.randf()
			var hot := [Color("ffb060"), Color("6fd0ff"), Color("ff5a3c")][rng.randi() % 3] as Color if on_ < 0.3 else Color("847c70")
			keys.append([Vector2((k % 10 - 4.5) * 0.105, (1 - int(k / 10.0)) * 0.078), Vector2(0.074, 0.050), hot, (k * 7 + i * 11) % 40 if on_ < 0.3 else -1, on_ < 0.05])
		LampKit.put(self, Transform3D(Basis(Vector3.RIGHT, deg_to_rad(17.0)) * LampKit.FLAT, Vector3(x, 0.847, NORTH + 0.575)), LampKit.keys(Vector2(1.10, 0.27), keys))
		_screen(Vector2(0.98, 0.26), Vector3(x, 0.955, NORTH + 0.29), Vector3(-73, 0, 0), cols[i], i != 1)
	pour()
	# Two more on arms, one on the pier by the window.
	for e in [[2.62, 1.62, NORTH + 0.42, -28.0, 0], [2.62, 1.18, NORTH + 0.42, -28.0, 1], [-2.62, 1.55, NORTH + 0.3, 24.0, 2]]:
		var b := Basis(Vector3.UP, deg_to_rad(e[3]))
		var at := Vector3(e[0], e[1], e[2])
		slab(top, Vector3(0.66, 0.42, 0.08), at - b.z * 0.045, Vector3(0, e[3], 0))
		slab(trim, Vector3(0.05, 0.05, 0.4), at - b.z * 0.25, Vector3(0, e[3], 0))
		_screen(Vector2(0.58, 0.34), at, Vector3(0, e[3], 0), cols[int(e[4])], int(e[4]) != 1)
	pour()
	solid(Vector3(0.0, 0, NORTH + 0.4), Vector3(4.2, 1, 0.75))


## It stands on the west wall: a drum, coils round a hot core, and the pipe
## that goes up through the roof into the mast.
func _transmitter() -> void:
	var dark := worn(Color("35302c"), 1.0, 0.9, 0.5, 0.35, 0.2)
	var steel := worn(Color("8a7a68"), 1.0, 0.9, 0.5, 0.35, 0.0)
	lathe([[0.0, 0.0], [0.62, 0.0], [0.62, 0.1], [0.52, 0.16], [0.5, 0.52], [0.56, 0.58], [0.56, 0.68], [0.4, 0.74], [0.3, 0.76], [0.0, 0.76]], dark, TX, 0, 360, 28)
	lathe([[0.3, 1.96], [0.42, 1.98], [0.55, 2.06], [0.55, 2.2], [0.4, 2.3], [0.34, 2.9]], dark, TX, 0, 360, 28)
	for i in 4:
		var a := PI * 0.25 + i * PI * 0.5
		rod(TX + Vector3(cos(a) * 0.48, 0.66, sin(a) * 0.48), TX + Vector3(cos(a) * 0.48, 2.12, sin(a) * 0.48), 0.032, steel)
	_core = CineKit.shader_mat(PANE, {"glow": Vector3(1.0, 0.78, 0.5), "power": 1.4})
	_coil = CineKit.shader_mat(PANE, {"glow": Vector3(1.0, 0.52, 0.2), "power": 0.9})
	lathe([[0.075, 0.74], [0.1, 1.0], [0.075, 1.35], [0.1, 1.7], [0.075, 1.98]], _core, TX, 0, 360, 14)
	for i in 6:
		var m := MeshInstance3D.new()
		var r := TorusMesh.new()
		r.inner_radius = 0.24 + 0.05 * sin(i * 1.05)
		r.outer_radius = r.inner_radius + 0.05
		r.rings = 26
		r.ring_segments = 8
		m.mesh = r
		m.material_override = _coil if i % 2 == 0 else steel
		m.position = TX + Vector3(0, 0.88 + i * 0.2, 0)
		add_child(m)
	# Its panel, with the lever.
	slab(dark, Vector3(0.5, 0.62, 0.16), TX + Vector3(0.62, 1.2, 0.0), Vector3(0, 90, 0))
	slab(steel, Vector3(0.12, 1.0, 0.12), TX + Vector3(0.6, 0.5, 0.0))
	slab(steel, Vector3(0.04, 0.2, 0.04), TX + Vector3(0.75, 1.32, 0.14), Vector3(0, 0, -30))
	lathe(range(11).map(func(i): return [0.035 * sin(PI * i / 10.0), -0.035 * cos(PI * i / 10.0)]), ShipKit.metal(Color("a02c22"), 0.1, 0.35), TX + Vector3(0.8, 1.42, 0.14), 0, 360, 18)
	pour()
	_screen(Vector2(0.3, 0.22), TX + Vector3(0.71, 1.3, -0.06), Vector3(0, 90, 0), Color(1.0, 0.6, 0.25))
	var c := worn(Color("191614"), 0.8, 0.5, 0.7, 0.1, 0.0)
	cable([TX + Vector3(0.5, 0.3, -0.4), TX + Vector3(0.7, 0.05, -1.0), Vector3(-1.9, 0.04, -1.9), Vector3(-1.5, 0.3, -2.2)], 0.045, c)
	cable([TX + Vector3(0.3, 2.3, 0.3), TX + Vector3(0.5, 2.1, 0.9), TX + Vector3(0.1, 2.4, 1.6), TX + Vector3(-0.5, 2.5, 2.0)], 0.04, c)
	cable([TX + Vector3(0.45, 0.4, 0.4), TX + Vector3(0.6, 0.05, 0.9), TX + Vector3(0.1, 0.05, 1.4)], 0.035, c)
	post(TX, 0.72)


func _rest() -> void:
	var tan_ := Color("a8947c")
	for e in [["ServerA", 2.72, -1.2, -1.0], ["ServerB", -2.78, 1.5, 1.0]]:
		var n := ShipKit.prop(self, "servers", e[0], Vector3(e[1], 0, e[2]), PI / 2.0 * float(e[3]), tan_)
		if n != null:
			var s := EnvProps.size_of(n)
			solid(Vector3(e[1], 0, e[2]), Vector3(s.z, 1, s.x))
	ShipKit.prop(self, "case", "Case", Vector3(2.55, 0, 0.4), 0.15, tan_, 0.9)
	solid(Vector3(2.55, 0, 0.4), Vector3(0.9, 1, 0.7))
	# The chair went over with whoever sat in it.
	var seat := ShipKit.prop(self, "seat", "Seat", Vector3(0.55, 0.3, -1.25), 0.6, Color("6a6056"), 0.95)
	if seat != null:
		seat.rotation_degrees = Vector3(-88, 52, 0)
	wreck(3, 1.75, 1.35, 205.0, "geonosis")
	wreck(4, 2.35, 2.05, 100.0, "", false)      # (not in the doorway: people come in there)
	# The projector.
	var dark := worn(Color("2c2a29"), 0.8, 0.7, 0.5, 0.3, 0.0)
	lathe([[0.0, 0.0], [0.46, 0.0], [0.46, 0.09], [0.4, 0.13], [0.36, 0.12], [0.0, 0.12]], dark, PLATE, 0, 360, 36)
	_plate_mat = own_paint(Vector3(0.45, 0.78, 1.0), 0.0)
	ring_lamp(0.325, PLATE + Vector3(0, 0.114, 0), _plate_mat, 1.4, null, {"each": 0.17, "wide": 0.034, "high": 0.016})
	var c := worn(Color("191614"), 0.8, 0.5, 0.7, 0.1, 0.0)
	cable([PLATE + Vector3(-0.3, 0.05, -0.3), Vector3(0.1, 0.02, -0.7), Vector3(-0.4, 0.02, -1.4), Vector3(-0.5, 0.2, -2.15)], 0.022, c)
	# What hangs from the roof, and one that spits.
	cable([Vector3(0.6, H, 0.9), Vector3(0.72, 2.0, 0.95), Vector3(0.66, 1.72, 1.02)], 0.024, c)
	cable([Vector3(-0.4, H, -0.9), Vector3(0.1, 2.35, -0.6), Vector3(0.6, H, 0.1)], 0.022, c)
	cable([Vector3(-0.9, H, 1.6), Vector3(0.0, 2.42, 1.8), Vector3(1.2, H - 0.2, 1.4)], 0.022, c)
	sparks(Vector3(0.66, 1.7, 1.02), Vector3(0.1, -0.6, -0.4), 5.0 if not _dead else 1.8)
	# Where shots went into the wall.
	for e in [[Vector3(-W + 0.09, 1.7, 1.55), 90.0, 0.7], [Vector3(-W + 0.09, 1.1, -1.4), 90.0, 0.5], [Vector3(2.1, 1.75, SOUTH - 0.09), 180.0, 0.8], [Vector3(0.6, 1.3, SOUTH - 0.09), 180.0, 0.55]]:
		_burn_mark(e[0], e[1], e[2])


func _burn_mark(at: Vector3, yaw: float, size: float) -> void:
	var n := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2.ONE * size
	n.mesh = q
	var m := BattleFx.paint(["scorch_a", "scorch_b", "scorch_c"][rng.randi() % 3], Color(0.05, 0.04, 0.035, 0.9), false, false)
	n.material_override = m
	n.position = at
	n.rotation_degrees = Vector3(0, yaw, rng.randf() * 360.0)
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(n)


## Light you can see in the dust, from the window down to the floor.
const SHAFT := "
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
uniform vec3 col = vec3(1.0, 0.82, 0.58);
uniform float power = 0.16;
float h(vec2 p) { return fract(sin(dot(p, vec2(12.99, 78.23))) * 43758.5); }
float n(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1.0, 0.0)), f.x), mix(h(i + vec2(0.0, 1.0)), h(i + vec2(1.0, 1.0)), f.x), f.y);
}
void fragment() {
	float edge = smoothstep(0.0, 0.16, UV.x) * smoothstep(1.0, 0.84, UV.x);
	float far = pow(1.0 - UV.y, 0.9) * smoothstep(0.0, 0.04, UV.y);
	float dust = 0.55 + 0.45 * n(vec2(UV.x * 5.0 + TIME * 0.05, UV.y * 4.0 - TIME * 0.07)) + 0.25 * n(vec2(UV.x * 17.0, UV.y * 9.0 + TIME * 0.1));
	ALBEDO = col * edge * far * dust * power;
}
"

func _lights() -> void:
	var s: DirectionalLight3D = _far.get("sun")
	var way := -(_far.basis * s.basis).z
	var m := CineKit.shader_mat(SHAFT, {"power": 0.17 if not _dead else 0.34})
	for i in 3:
		var a := Vector3(PANES[i][0], HEAD, NORTH)
		var b := Vector3(PANES[i][1], HEAD, NORTH)
		for k in 2:
			var up := Vector3(0, -0.35 - 0.55 * k, 0)
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			var far := (HEAD + up.y) / -way.y
			var p := [a + up, b + up, b + up + way * far, a + up + way * far]
			var uv := [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]
			for q in [0, 1, 2, 0, 2, 3]:
				st.set_uv(uv[q])
				st.add_vertex(p[q])
			var n := MeshInstance3D.new()
			n.mesh = st.commit()
			n.material_override = m
			n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(n)
	# Motes in it.
	var g := CPUParticles3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2.ONE * 0.012
	g.mesh = qm
	var gm := BattleFx.paint("dot", Color(1.0, 0.86, 0.64, 0.8), true)
	gm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	g.material_override = gm
	g.amount = 70
	g.lifetime = 9.0
	g.preprocess = 9.0
	g.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	g.emission_box_extents = Vector3(1.9, 0.8, 1.3)
	g.position = Vector3(-0.5, 1.2, -1.2)
	g.gravity = Vector3(0, -0.01, 0)
	g.spread = 180.0
	g.initial_velocity_min = 0.02
	g.initial_velocity_max = 0.09
	g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(g)
	_core_light = ShipKit.lamp(self, TX + Vector3(0.75, 1.5, 0.3), AMBER, 2.4, 4.2, false)
	_screen_light = ShipKit.lamp(self, Vector3(0.2, 1.35, NORTH + 1.0), Color("7fc4ff"), 0.8, 3.0, false)
	_plate_light = ShipKit.lamp(self, PLATE + Vector3(0, 1.0, 0), Color("6fbcff"), 0.0, 2.8, false)
	# One tube overhead that still works, more or less, and one in the hall.
	_tube = own_paint(Vector3(1.0, 0.9, 0.74), 1.2)
	own_lamp(Vector3(0.1, 0.05, 1.3), Vector3(-0.6, H - 0.24, 0.7), Vector3.DOWN, _tube, null, {"throw": 0.0, "high": 0.03, "bars": 0.45})
	box(Vector3(0.2, 0.06, 1.44), Vector3(-0.6, H - 0.2, 0.7), worn(Color("4a4440"), 1.0, 0.8, 0.5, 0.3, 0.0))
	_tube_light = ShipKit.spot(self, Vector3(-0.6, H - 0.3, 0.7), Vector3(-0.5, 0, 0.5), Color("ffe6c4"), 2.6, 68.0, 5.0, true)
	ShipKit.lamp(self, Vector3(-1.8, 2.2, SOUTH + 1.6), Color("ffcf9c"), 1.8, 3.4, false)


# ---------------------------------------------------------------- where men stand, and what sees them

func _marks() -> void:
	start = "door"
	# (whoever stands on the projector stands on it, not in it)
	floor_at = func(p: Vector2) -> float: return 0.128 if p.distance_to(Vector2(PLATE.x, PLATE.z)) < 0.44 else 0.0
	for e in [["door", -1.8, 2.1, 170.0], ["hall", -1.8, SOUTH + 2.6, 180.0], ["you", PLATE.x, PLATE.z, 230.0], ["console", -0.1, -1.72, 180.0], ["console2", 1.3, -1.72, 180.0], ["console3", -1.5, -1.72, 180.0],
			["lever", TX.x + 1.15, TX.z + 0.05, 270.0], ["mid", -0.35, -0.55, 60.0], ["mid2", -1.3, 0.95, 103.0], ["lean", 2.0, -0.5, 300.0], ["back", 0.6, 1.75, 215.0]]:
		mark(e[0], Vector3(e[1], 0.0 if e[0] != "you" else 0.128, e[2]), e[3])


func _cameras() -> void:
	camera("room", Vector3(2.95, 2.5, 2.4), Vector3(-0.75, 0.95, -1.3), 58.0, AABB(Vector3(-4, -1, -4), Vector3(8, 4, 7)))
	camera("close", Vector3(1.0, 1.66, 2.35), Vector3(-1.4, 1.32, -0.9), 46.0)
	camera("desk", Vector3(-2.0, 1.62, -1.75), Vector3(0.5, 1.25, 0.5), 54.0)
	camera("door", Vector3(2.35, 2.1, -0.75), Vector3(-1.55, 1.15, 1.25), 52.0)


# ---------------------------------------------------------------- what it does

func cue(what: String, args := []) -> bool:
	var on_ := args.is_empty() or String(args[0]) != "off"
	match what:
		"warm":
			_heat_to = 0.3 if not on_ else (1.0 if _heat_to < 1.0 else 1.6)      # (once more: he sends)
			if on_:
				Sfx.play_at("power_up", _core_light, -6.0)
			return true
		"you":
			_plate_to = 1.0 if on_ else 0.0
			if on_:
				_in_light()
			Sfx.play_at("holo_on" if on_ else "holo_off", _plate_light, -4.0)
			return true
		"fry":
			_burnt(false)
			return true
	return false


## You're aboard the ship: here you are only light.
func _in_light() -> void:
	if _you != null:
		return
	for c in get_children():
		if c is TrooperRig and String(c.get_meta("who", "")) == "you":
			_you = c
	if _you == null:
		return
	var m := ShaderMaterial.new()
	m.shader = RoomScreens._shader("holo", RoomScreens.HOLO_SHADER)
	m.set_shader_parameter("strength", 1.3)
	for g: MeshInstance3D in _you.find_children("*", "MeshInstance3D", true, false):
		g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if g.material_override is ShaderMaterial:
			g.material_override = _cloth_of_light(g.material_override, m)
		elif g.material_override != null:
			g.material_override = m
		for i in g.mesh.get_surface_count() if g.mesh != null else 0:
			g.set_surface_override_material(i, m)
		g.material_overlay = null
	on_air = ["you"]


static var _light_cloth: Shader

## Your cloak in light: its own cloth (its shader lays it round you), the
## hologram's paint, and nothing where it's torn.
static func _cloth_of_light(cloth: ShaderMaterial, light: ShaderMaterial) -> ShaderMaterial:
	if _light_cloth == null:
		var c := cloth.shader.code
		var h := light.shader.code
		var ends := c.rfind("}", c.find("void fragment()") - 1)
		_light_cloth = Shader.new()
		_light_cloth.code = c.left(ends).replace("render_mode cull_disabled;", h.substr(h.find("render_mode"), h.find("void vertex()") - h.find("render_mode"))) \
			+ "	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;\n}\n" \
			+ h.substr(h.find("void fragment()")).replace("void fragment() {", "void fragment() {\n	if (texture(paint, UV).a < 0.5) { discard; }")
	# (the sheet's own material: its knots are laid through it every frame)
	var m := cloth if bool(cloth.get_shader_parameter("hangs")) else cloth.duplicate() as ShaderMaterial
	m.shader = _light_cloth
	m.set_shader_parameter("strength", light.get_shader_parameter("strength"))
	return m


func _burnt(already: bool) -> void:
	_dead = true
	_heat_to = 0.0
	for s in _screens:
		if s[2]:
			(s[0] as ShaderMaterial).set_shader_parameter("col", Vector3(s[1].r, s[1].g, s[1].b) * 0.04)
	_burn_mark(TX + Vector3(-0.66, 1.75, 0.05), 90.0, 2.2)
	smoke(TX + Vector3(0.1, 2.1, 0.1), 1.1, Color(0.20, 0.185, 0.17, 0.62), 22, Vector3(0.16, 0.14, -0.1), Vector3(0.3, 0.2, 0.3), 6.0)
	smoke(Vector3(-0.4, 2.35, 0.1), 1.9, Color(0.34, 0.31, 0.28, 0.34), 16, Vector3(0.05, 0.0, -0.12), Vector3(2.4, 0.15, 1.8), 9.0)
	fire(TX + Vector3(0.1, 0.72, 0.15), 0.5, 3.4, 2.2)
	sparks(TX + Vector3(0.3, 1.9, 0.2), Vector3(0.7, -0.1, 0.3), 1.6)
	sparks(TX + Vector3(0.5, 1.1, -0.1), Vector3(0.9, 0.3, 0.0), 2.7)
	if already:
		_heat = 0.0
	else:
		Sfx.play_at("sparks", _core_light, 2.0)


func tick(delta: float) -> void:
	super(delta)
	_heat = move_toward(_heat, _heat_to, delta * (3.0 if _heat_to < _heat else 0.7))
	var hum := 0.92 + 0.08 * sin(t * 27.0) + 0.06 * sin(t * 6.1)
	_core.set_shader_parameter("power", 1.7 * _heat * hum + 0.02)
	_coil.set_shader_parameter("power", 0.95 * _heat * (0.8 + 0.2 * sin(t * 4.0)) + 0.02)
	_core_light.light_energy = 2.4 * _heat * hum
	_core_light.visible = _heat > 0.02
	_screen_light.light_energy = (0.35 if _dead else 0.85) * (0.94 + 0.06 * sin(t * 13.0))
	# (the tube: a bad ballast. Once the transmitter has gone it mostly isn't)
	var f := 1.0
	var beat := fposmod(t, 6.7 if not _dead else 2.3)
	if beat < 0.5:
		f = 0.25 + 0.75 * absf(sin(beat * 31.0))
	if _dead:
		f *= 0.3
	paint_power(_tube, 1.25 * f)
	_tube_light.light_energy = 2.6 * f
	_plate_k = move_toward(_plate_k, _plate_to, delta / 0.5)
	paint_power(_plate_mat, 1.5 * _plate_k)
	_plate_light.light_energy = 1.5 * _plate_k * (0.92 + 0.08 * sin(t * 37.0))
	_plate_light.visible = _plate_k > 0.01
	if _you != null and _plate_k <= 0.01 and _plate_to == 0.0:
		_you.visible = false
