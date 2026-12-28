class_name LiveThings
extends RefCounted
## What people carry in the story's live scenes ([carry marker bag]). A thing's
## own zero is where the hand has hold of it; it hangs down from there. What
## takes two arms (BOTH) has its zero in the middle of its bottom.
const BOTH := ["box", "tray", "trays", "bowls"]
## Where his hands go on those: from the middle to a side, and how high.
const GRIP := {"box": Vector2(0.2, 0.055), "tray": Vector2(0.2, 0.012), "trays": Vector2(0.2, 0.012), "bowls": Vector2(0.155, 0.02)}
const PAPERS := Vector3(0.4, 0.25, 0.3)       # the box of papers, without what sticks out of it

static func make(called: String) -> Node3D:
	match called:
		"bag":
			return bag()
		"box":
			return papers()
		"tray", "trays", "bowls":
			return dinner(called)
		"bar":
			return bar()
		"discs":
			var box := SoiKit.discs()                # (as it stands on a table in the mess)
			LiveStage.show_up(box)
			return box
		"boots":
			# Crowe's, by the cord he hung them up with.
			var n := Node3D.new()
			n.name = "Boots"
			EmptyBeds._hang(n)
			return n
	return null


## Somebody's dinner: a tray, a second one across it, or two bowls and nothing under them.
static func dinner(called: String) -> Node3D:
	var n := Node3D.new()
	n.name = called.capitalize()
	if called == "bowls":
		for s in [-1.0, 1.0]:
			var b := MessHall.bowl()
			b.position = Vector3(s * 0.088, 0.0, 0.01)
			n.add_child(b)
		return n
	MessHall._meal(n, Vector3.ZERO, PI, 0.9)
	if called == "trays":
		# (the other one rides on the rims of the first one's bowl and mug)
		var top := MessHall._meal(n, Vector3(0.012, 0.106, 0.02), PI - 0.16, 0.9)
		top.name = "Top"
	return n


## A ration bar, its wrapper torn open at one end.
static func bar() -> Node3D:
	var n := Node3D.new()
	n.name = "Bar"
	_box(n, Vector3(0.042, 0.075, 0.018), Vector3(0, 0.045, 0), Models.mat(Color("8a6238"), 0.0, 0.85))
	_box(n, Vector3(0.045, 0.085, 0.021), Vector3(0, -0.02, 0), Models.mat(Color("c3c9cf"), 0.5, 0.35))
	return n


## A medic's bag: worn canvas, a flap, two buckles, a blue cross, its strap.
static func bag() -> Node3D:
	var n := Node3D.new()
	n.name = "Bag"
	var cloth := LiveSet.worn(Color("a19a84"), 0.5, 0.9, 0.95, 0.0, 0.0)
	var edge := LiveSet.worn(Color("8b5a34"), 0.4, 0.8, 0.8, 0.0, 0.0)
	var metal := Models.mat(Color("b8bec6"), 0.8, 0.35)
	var mid := Vector3(0, -0.215, 0)
	_box(n, Vector3(0.27, 0.2, 0.1), mid + Vector3(0, -0.025, 0), cloth)
	_box(n, Vector3(0.282, 0.12, 0.112), mid + Vector3(0, 0.042, 0), cloth)
	for s in [-1.0, 1.0]:
		_box(n, Vector3(0.014, 0.206, 0.104), mid + Vector3(s * 0.135, -0.025, 0), edge)
		for f in [-1.0, 1.0]:
			_box(n, Vector3(0.028, 0.155, 0.005), mid + Vector3(s * 0.075, 0.014, f * 0.057), edge)
			_box(n, Vector3(0.036, 0.026, 0.008), mid + Vector3(s * 0.075, -0.036, f * 0.058), metal)
	_box(n, Vector3(0.284, 0.011, 0.115), mid + Vector3(0, -0.019, 0), edge)
	var blue := Models.mat(Color("4f9fd8"), 0.0, 0.7)
	for f in [-1.0, 1.0]:
		_box(n, Vector3(0.062, 0.02, 0.004), mid + Vector3(0, 0.045, f * 0.0575), blue)
		_box(n, Vector3(0.02, 0.062, 0.004), mid + Vector3(0, 0.045, f * 0.0575), blue)
	# its strap, up round his fingers
	var pts := [Vector3(-0.13, -0.115, 0), Vector3(-0.105, -0.03, 0), Vector3(-0.03, 0.006, 0), Vector3(0.03, 0.006, 0), Vector3(0.105, -0.03, 0), Vector3(0.13, -0.115, 0)]
	for i in pts.size() - 1:
		var a: Vector3 = pts[i]
		var b: Vector3 = pts[i + 1]
		var m := _box(n, Vector3(0.034, 0.008, a.distance_to(b) + 0.006), (a + b) / 2.0, edge)
		m.basis = Basis.looking_at((b - a).normalized(), Vector3(0, 0, 1)) * Basis(Vector3.BACK, PI / 2.0)
	return n


## The box of papers Vale saves: a dull archive crate, corners knocked, open
## at the top, crammed with folders and loose sheets.
static func papers() -> Node3D:
	var n := Node3D.new()
	n.name = "Papers"
	var side := LiveSet.worn(Color("6f7466"), 0.5, 0.8, 0.8, 0.0, 0.0)
	var rim := LiveSet.worn(Color("3b4046"), 0.4, 0.7, 0.6, 0.35, 0.0)
	var s := PAPERS
	_box(n, Vector3(s.x, 0.012, s.z), Vector3(0, 0.006, 0), rim)
	for k in [-1.0, 1.0]:
		_box(n, Vector3(s.x, s.y, 0.012), Vector3(0, s.y / 2.0, k * (s.z / 2.0 - 0.006)), side)
		_box(n, Vector3(0.012, s.y, s.z), Vector3(k * (s.x / 2.0 - 0.006), s.y / 2.0, 0), side)
		_box(n, Vector3(s.x + 0.014, 0.022, 0.02), Vector3(0, s.y - 0.008, k * (s.z / 2.0 - 0.003)), rim)
		_box(n, Vector3(0.02, 0.022, s.z + 0.014), Vector3(k * (s.x / 2.0 - 0.003), s.y - 0.008, 0), rim)
		_box(n, Vector3(0.004, 0.026, 0.1), Vector3(k * (s.x / 2.0 + 0.001), s.y * 0.72, 0), Models.mat(Color("0b0d10"), 0.0, 1.0))
		for j in [-1.0, 1.0]:
			_box(n, Vector3(0.026, s.y - 0.01, 0.026), Vector3(k * (s.x / 2.0 - 0.009), s.y / 2.0, j * (s.z / 2.0 - 0.009)), rim)
	# a label on both long sides, half torn off on one of them
	var tag := LiveSet.worn(Color("cfc7ae"), 0.3, 0.7, 0.95, 0.0, 0.0)
	_box(n, Vector3(0.13, 0.07, 0.003), Vector3(0.04, 0.14, s.z / 2.0 + 0.001), tag)
	_box(n, Vector3(0.08, 0.07, 0.003), Vector3(-0.02, 0.14, -s.z / 2.0 - 0.001), tag)
	for i in 3:
		_box(n, Vector3([0.1, 0.075, 0.09][i], 0.005, 0.002), Vector3([0.04, 0.028, 0.035][i], 0.158 - i * 0.016, s.z / 2.0 + 0.0032), Models.mat(Color("2a2a2c"), 0.0, 1.0))
	# folders and sheets, none of them straight
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	var cols := [Color("d8d0bb"), Color("e4dfd0"), Color("b9a57c"), Color("d9d4c6"), Color("8f9aa3"), Color("a8794f")]
	var z := -s.z / 2.0 + 0.026
	while z < s.z / 2.0 - 0.02:
		var thick := rng.randf_range(0.004, 0.017)
		var tall := s.y + rng.randf_range(-0.02, 0.035)
		var m := _box(n, Vector3(rng.randf_range(0.27, 0.355), tall, thick), Vector3(rng.randf_range(-0.012, 0.012), tall / 2.0 + 0.012, z + thick / 2.0), LiveSet.worn(cols[rng.randi() % cols.size()], 0.35, 0.35, 0.95, 0.0, 0.0))
		m.rotation_degrees = Vector3(rng.randf_range(-3.0, 3.0), 0, rng.randf_range(-3.5, 3.5))
		z += thick + 0.002
	for i in 3:
		var m := _box(n, Vector3(0.21, 0.002, 0.28), Vector3([-0.05, 0.05, 0.0][i], s.y + 0.03 + i * 0.006, [0.02, -0.02, 0.03][i]), LiveSet.worn(Color("e2dccb"), 0.4, 0.25, 0.95, 0.0, 0.0))
		m.rotation_degrees = Vector3([6.0, -5.0, 3.0][i], [14.0, -22.0, 70.0][i], [-4.0, 5.0, 2.0][i])
	return n


static func _box(up: Node3D, size: Vector3, at: Vector3, mat: Material) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = ShipKit.box(size)
	m.material_override = mat
	m.position = at
	up.add_child(m)
	return m
