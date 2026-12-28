class_name FieldTerminal
extends RefCounted
## The terminal of a droid compound (v0.231): the world's own worn steel, as
## the posts and doors beside it, with two live screens, a board of keys and a
## holo pane over it. It was the science lab's console, a clean white box out
## on the sand. Its screens face +z; about 1.4 m wide and high.

const WIDE := 1.24               # between the cheeks
const LEAN := 24.0               # how far back the screens lean, degrees
const BLUE := Color("6fd0ff")

# Its outline from the side, (z, y), from the foot of the front up and over.
const SIDE := [
	Vector2(0.36, 0.10), Vector2(0.36, 0.66), Vector2(0.45, 0.71), Vector2(0.45, 0.77),
	Vector2(0.03, 0.87), Vector2(-0.158, 1.292), Vector2(-0.07, 1.33), Vector2(-0.07, 1.38), Vector2(-0.42, 1.38), Vector2(-0.42, 0.10)]

static var _dark: StandardMaterial3D
static var _lit := {}


static func build(key: String) -> Node3D:
	var root := Node3D.new()
	var steel := CompoundKit.mat(key, "trim")
	var k := CompoundKit.Kit.new()
	k.level(0.0, 1.4)
	if _dark == null:
		_dark = Models.mat(Color("191c20"), 0.55, 0.45)
	var l := Vector3(WIDE * 0.5, 0, 0)
	for i in SIDE.size() - 1:
		var a := Vector3(0, SIDE[i].y, SIDE[i].x)
		var b := Vector3(0, SIDE[i + 1].y, SIDE[i + 1].x)
		k.quad(steel, a - l, a + l, b + l, b - l, 0.9, 0.9 if i == 0 else 0.0)
	# The foot is set back, and dark.
	k.box(_dark, Vector3(0, 0.05, -0.03), Vector3(WIDE, 0.1, 0.70))
	for s: float in [-1.0, 1.0]:
		_cheek(k, steel, s)
	_front(k, steel)
	_board(k, key)
	_screens(root, k, steel)
	# The lamp of the holo pane, on top.
	k.box(_dark, Vector3(0, 1.395, -0.24), Vector3(0.62, 0.03, 0.10))
	k.box(_lamp(BLUE, 1.4), Vector3(0, 1.413, -0.24), Vector3(0.54, 0.008, 0.025))
	# Its cable, in a duct along the floor.
	k.box(steel, Vector3(WIDE * 0.5 + 0.16, 0.05, -0.20), Vector3(0.24, 0.1, 0.16), 0.9)
	k.box(steel, Vector3(WIDE * 0.5 + 0.21, 0.04, -0.50), Vector3(0.12, 0.08, 0.60), 0.9)
	k.commit(root)
	for n in root.get_children():
		n.remove_meta("aim_skip")            # (no wall of the grid: the aim camera has to see it)
	var pane := _quad(Vector2(0.66, 0.34), RoomScreens.pane_material(0, 3.0, 0.66 / 0.34))
	pane.position = Vector3(0, 1.62, -0.24)
	pane.rotation_degrees.x = -10.0
	pane.name = "Holo"
	root.add_child(pane)
	return root


## Somebody has got what he wanted out of it: the screens go dark.
static func off(terminal: Node) -> void:
	var holo := terminal.find_child("Holo", true, false) as Node3D
	if holo != null:
		holo.visible = false
	for n in terminal.find_children("Pane*", "MeshInstance3D", true, false):
		(n as MeshInstance3D).material_override = Models.mat(Color("0b1015"), 0.2, 0.2)


# A side plate, proud of everything between the two.
static func _cheek(k: CompoundKit.Kit, m: Material, s: float) -> void:
	var x := s * WIDE * 0.5
	for p in [
			[Vector2(0.42, 0.0), Vector2(-0.45, 0.0), Vector2(-0.45, 0.80), Vector2(0.49, 0.80)],
			[Vector2(0.49, 0.80), Vector2(-0.45, 0.80), Vector2(-0.45, 0.93), Vector2(0.10, 0.93)],
			[Vector2(0.10, 0.93), Vector2(-0.45, 0.93), Vector2(-0.45, 1.42), Vector2(-0.05, 1.42)]]:
		var a := []
		var b := []
		for q: Vector2 in p:
			a.append(Vector3(x + s * 0.055, q.y, q.x))
			b.append(Vector3(x - s * 0.012, q.y, q.x))
		if s > 0.0:
			k.quad(m, a[0], a[1], a[2], a[3], 0.8)
			k.quad(m, b[1], b[0], b[3], b[2], 0.8)
		else:
			k.quad(m, a[1], a[0], a[3], a[2], 0.8)
			k.quad(m, b[0], b[1], b[2], b[3], 0.8)
		# Its edge, in front and on top.
		for e in [[3, 0], [2, 3]]:
			if e == [2, 3] and p[2].y < 1.0:
				continue
			if s > 0.0:
				k.quad(m, b[e[1]], a[e[1]], a[e[0]], b[e[0]], 1.0)
			else:
				k.quad(m, a[e[1]], b[e[1]], b[e[0]], a[e[0]], 1.0)


# Two hatches, one with slots for the air, and a handle.
static func _front(k: CompoundKit.Kit, m: Material) -> void:
	for s: float in [-1.0, 1.0]:
		k.box(m, Vector3(s * 0.31, 0.37, 0.366), Vector3(0.53, 0.44, 0.024), 0.95)
	for i in 6:
		k.box(_dark, Vector3(-0.31, 0.25 + i * 0.05, 0.380), Vector3(0.38, 0.022, 0.006))
	k.box(_dark, Vector3(0.12, 0.39, 0.392), Vector3(0.022, 0.16, 0.022))
	for y in [0.32, 0.46]:
		k.box(_dark, Vector3(0.12, y, 0.383), Vector3(0.022, 0.02, 0.02))
	k.box(_lamp(Color("ffb347"), 1.0), Vector3(0.47, 0.52, 0.380), Vector3(0.05, 0.016, 0.006))


# The desk: keys in two blocks, with a wide one here and there, and three dials.
static func _board(k: CompoundKit.Kit, key: String) -> void:
	var tilt := Basis(Vector3.RIGHT, atan2(0.10, 0.42))
	var at := Vector3(0, 0.82, 0.24)
	k.box(_dark, at + tilt * Vector3(0, 0.004, 0.02), Vector3(1.10, 0.016, 0.30), 0.0, tilt)
	var cap := Models.mat(Color("8c8f90"), 0.5, 0.1)
	var rng := RandomNumberGenerator.new()
	rng.seed = key.hash()
	var glow := [_lamp(BLUE, 1.1), _lamp(Color("ffb347"), 1.0), _lamp(Color("ff5a45"), 1.0)]
	for r in 5:
		var x := -0.51
		while x < 0.30:
			var w := 0.036 if rng.randf() < 0.85 else 0.082
			if absf(x + w * 0.5 + 0.10) > 0.035:
				var m: Material = cap if rng.randf() < 0.8 else glow[rng.randi() % 3]
				k.box(m, at + tilt * Vector3(x + w * 0.5, 0.018, -0.085 + r * 0.048), Vector3(w, 0.014, 0.034), 0.0, tilt)
			x += w + 0.010
	for i in 3:
		k.box(cap, at + tilt * Vector3(0.40, 0.024, -0.07 + i * 0.085), Vector3(0.05, 0.03, 0.05), 0.0, tilt * Basis(Vector3.UP, 0.5 + i))
		k.box(glow[i], at + tilt * Vector3(0.48, 0.016, -0.07 + i * 0.085), Vector3(0.05, 0.010, 0.014), 0.0, tilt)


# Two screens in deep frames.
static func _screens(root: Node3D, k: CompoundKit.Kit, m: Material) -> void:
	var lean := Basis(Vector3.RIGHT, -deg_to_rad(LEAN))
	var mid := Vector3(0, 1.081, -0.064)
	for i in 2:
		var x := -0.305 if i == 0 else 0.305
		var pane := _quad(Vector2(0.52, 0.34), RoomScreens.screen_material(1 + i, BLUE, 2.0 + i * 3.0, 0.52 / 0.34))
		pane.transform = Transform3D(lean, mid + lean * Vector3(x, 0, 0.004))
		pane.name = "Pane%d" % i
		root.add_child(pane)
		for s: float in [-1.0, 1.0]:
			k.box(m, mid + lean * Vector3(x, s * 0.19, 0.016), Vector3(0.60, 0.04, 0.036), 1.0, lean)
			k.box(m, mid + lean * Vector3(x + s * 0.28, 0, 0.016), Vector3(0.04, 0.34, 0.036), 1.0, lean)


static func _quad(size: Vector2, m: Material) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = size
	n.mesh = q
	n.material_override = m
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return n


static func _lamp(c: Color, power: float) -> StandardMaterial3D:
	var id := "%s%.1f" % [c.to_html(), power]
	if not _lit.has(id):
		_lit[id] = Models.glow(c * power, 1.0)
	return _lit[id]
