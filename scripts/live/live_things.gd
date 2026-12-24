class_name LiveThings
extends RefCounted
## What people carry in the story's live scenes ([carry marker bag]). A thing's
## own zero is where the hand has hold of it; it hangs down from there.

static func make(called: String) -> Node3D:
	match called:
		"bag":
			return bag()
	return null


## A medic's bag: worn canvas, a flap, two buckles, a blue cross, its strap.
static func bag() -> Node3D:
	var n := Node3D.new()
	n.name = "Bag"
	var cloth := LiveSet.worn(Color("b9b2a0"), 0.5, 0.7, 0.9, 0.0, 0.0)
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


static func _box(up: Node3D, size: Vector3, at: Vector3, mat: Material) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = ShipKit.box(size)
	m.material_override = mat
	m.position = at
	up.add_child(m)
	return m
