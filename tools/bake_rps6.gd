extends SceneTree
## Puts Casper's RPS-6 (assets/models/rps6.glb) on a clone's back the way he
## approved it on Whisk of the 50th (Dec 19: "straight and along the side of
## the trooper ... touching the back, and not floating"): upright on the right
## half, tied to the chest bone. Saves assets/models/rps6_back.scn, which
## Bodygroups.add_parts hangs on the skeleton. Its paint is "50_rps6.jpg" (and
## the 77th's "77_rps6.jpg": Pte. Bell, Dec 23); any other regiment's is
## "unassigned_rps6.jpg", or its own "<reg>_rps6.jpg" if it has one.
##
## It leans out four degrees, about its place on his shoulder blade (Dec 28):
## dead straight it stood right behind his helmet, where he couldn't have turned
## his head, and that much takes its end clear past the helmet's side.
##
## Two brackets on his back plate and a strap to his belt hold it (Dec 28): it
## lay against the plate with nothing that kept it there, a loose pipe from the
## side. They are a second surface in the same mesh, with the paint of his own
## chest strap ("77_cross_strap.jpg"): its webbing round the tube, its buckles'
## metal for the feet, so they show against the black.
##   godot --headless --path . -s tools/bake_rps6.gd
## prints TUBE_AT for scripts/battle/trooper_rig.gd, which has to be the same.

const BONE := "ValveBiped.Bip01_Spine2"
const BELT := "ValveBiped.Bip01_Pelvis"
## From the launcher's own space to the skeleton's, standing at rest: first
## straight up his back, then leant out (all in metres on a man at rest: x to
## his left, y behind him, z up, and the skeleton's are a hundredth of that).
const UPRIGHT := Transform3D(Vector3(0, 0.009902681, -0.0013917299), Vector3(0.01, 0, 0),
	Vector3(0, -0.0013917299, -0.009902681), Vector3(-0.001188045, 0.0012530145, 0.009357314))
const LEAN := 0.071
const ABOUT := Vector3(-0.092, 0.156, 1.19)
const ASIDE := -0.023

## The brackets: how high, how thick the tube is there, how high the band is,
## where behind him his plate is and which way it slopes off.
const CLAMPS := [[1.135, 0.0165, 0.024, 0.104, 0.42], [1.022, 0.0325, 0.030, 0.076, 0.60]]
## The strap to his belt: how high, how thick the tube is, where his belt is.
const STRAP := [0.885, 0.0345, 0.030, Vector3(-0.088, 0.034, 0.893)]
## On his strap's sheet: webbing (across it, along it), and metal.
const WEB := Rect2(0.158, 0.170, 0.080, 0.27)
const METAL := Rect2(0.498, 0.262, 0.018, 0.055)
const BUCKLE := Rect2(0.336, 0.418, 0.114, 0.044)
const OUT := "res://assets/models/rps6_back.scn"

var at: Transform3D
var up: Vector3
var _v := PackedVector3Array()
var _n := PackedVector3Array()
var _uv := PackedVector2Array()
var _i := PackedInt32Array()
var _low := PackedFloat32Array()      # how much of each point goes with his belt


func _init() -> void:
	var clone: Node = load("res://assets/models/clone_unassigned_officer.fbx").instantiate()
	var sk: Skeleton3D = clone.find_children("*", "Skeleton3D", true, false)[0]
	var from: Node = load("res://assets/models/rps6.glb").instantiate()
	var lean := Basis(Vector3(0, 1, 0), -LEAN)
	at = Transform3D(lean, (ABOUT + Vector3(ASIDE, 0, 0)) * 0.01 - lean * (ABOUT * 0.01)) * UPRIGHT
	up = (lean * Vector3(0, 0.139, 0.990)).normalized()
	print("const TUBE_AT := Transform3D(%s, %s,\n\t%s, %s)" % [at.basis.x, at.basis.y, at.basis.z, at.origin].map(func(q: Vector3) -> String: return "Vector3(%.9f, %.9f, %.9f)" % [q.x, q.y, q.z]))
	var root := Node3D.new()
	root.name = "rps6_back"
	var skin := Skin.new()
	for b in [BONE, BELT]:
		skin.add_named_bind(b, sk.get_bone_global_rest(sk.find_bone(b)).affine_inverse())
	var plain := StandardMaterial3D.new()   # only its name counts: Models.fix_materials finds the paint by it
	plain.resource_name = "rps6"
	for src: MeshInstance3D in from.find_children("*", "MeshInstance3D", true, false):
		var to := at * _in_scene(src)
		var mesh := ArrayMesh.new()
		for i in src.mesh.get_surface_count():
			var a: Array = src.mesh.surface_get_arrays(i)
			var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
			for j in v.size():
				v[j] = to * v[j]
				n[j] = (to.basis * n[j]).normalized()
			var bones := PackedInt32Array()
			var weights := PackedFloat32Array()
			for j in v.size():
				bones.append_array([0, 0, 0, 0])
				weights.append_array([1.0, 0.0, 0.0, 0.0])
			a[Mesh.ARRAY_VERTEX] = v
			a[Mesh.ARRAY_NORMAL] = n
			a[Mesh.ARRAY_TANGENT] = null
			a[Mesh.ARRAY_BONES] = bones
			a[Mesh.ARRAY_WEIGHTS] = weights
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
			mesh.surface_set_material(i, plain)
		_holders(mesh)
		var out := MeshInstance3D.new()
		out.name = "rps6_launcher"
		out.mesh = mesh
		out.skin = skin
		root.add_child(out)
		out.owner = root
	var scene := PackedScene.new()
	scene.pack(root)
	print(ResourceSaver.save(scene, OUT, ResourceSaver.FLAG_COMPRESS))
	quit()


func _in_scene(n: Node3D) -> Transform3D:
	var t := n.transform
	var p := n.get_parent()
	while p is Node3D:
		t = (p as Node3D).transform * t
		p = p.get_parent()
	return t


## Where the middle of the tube is, this high up.
func _mid(z: float) -> Vector3:
	var p := at * (UPRIGHT.affine_inverse() * (ABOUT * 0.01)) * 100.0
	return p + up * ((z - p.z) / up.z)


## What it hangs in, as a surface of its own.
func _holders(mesh: ArrayMesh) -> void:
	var side := Vector3(1, 0, 0).slide(up).normalized()
	var back := up.cross(side)
	for c in CLAMPS:
		var r: float = c[1]
		var h: float = c[2]
		var mid := _mid(c[0])
		_band(mid, side, back, r + 0.004, h)
		# its foot: a plate that lies on his back plate, two arms from it to the band
		var slope := Vector3(cos(c[4]), sin(c[4]), 0)
		var foot := Vector3(mid.x, float(c[3]) + 0.006, mid.z)
		_block(foot, Vector3(r * 2.0 + 0.040, 0.012, h + 0.022), slope, Vector3(0, 0, 1), METAL)
		for s: float in [-1.0, 1.0]:
			var near := foot + slope * s * (r + 0.002)
			var far := mid + side * s * (r + 0.0065)
			_block((near + far) * 0.5, Vector3(0.006, near.distance_to(far) + 0.012, h * 0.72), (far - near).cross(up).normalized(), up, METAL)
			_block(foot + slope * s * (r + 0.014) + Vector3(0, 0.008, 0), Vector3(0.008, 0.005, 0.008), slope, Vector3(0, 0, 1), METAL)
		# and the buckle its band is pulled tight with, behind
		_block(mid + back * (r + 0.007), Vector3(minf(0.042, r * 1.9), 0.006, h * 1.12), side, up, BUCKLE)
	# The strap: round the tube, and both its ends to a clip on his belt.
	var mid := _mid(STRAP[0])
	var r: float = STRAP[1]
	var h: float = STRAP[2]
	var belt: Vector3 = STRAP[3]
	_band(mid, side, back, r + 0.003, h)
	_block(mid + back * (r + 0.006), Vector3(0.046, 0.006, h * 1.15), side, up, BUCKLE)
	for s: float in [-1.0, 1.0]:
		_web(mid + side * s * (r + 0.003) - back * 0.006, belt + Vector3(s * 0.020, 0.004, 0), side * s, h)
	_block(belt + Vector3(0, 0.004, 0), Vector3(0.062, 0.012, h + 0.014), Vector3(cos(0.5), sin(0.5), 0), Vector3(0, 0, 1), BUCKLE, 1.0)
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	var bones := PackedInt32Array()
	var weights := PackedFloat32Array()
	for low in _low:
		bones.append_array([0, 1, 0, 0])
		weights.append_array([1.0 - low, low, 0.0, 0.0])
	a[Mesh.ARRAY_VERTEX] = _v
	a[Mesh.ARRAY_NORMAL] = _n
	a[Mesh.ARRAY_TEX_UV] = _uv
	a[Mesh.ARRAY_INDEX] = _i
	a[Mesh.ARRAY_BONES] = bones
	a[Mesh.ARRAY_WEIGHTS] = weights
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	var plain := StandardMaterial3D.new()
	plain.resource_name = "cross_strap"
	mesh.surface_set_material(mesh.get_surface_count() - 1, plain)


func _put(p: Vector3, out: Vector3, uv: Vector2, low := 0.0) -> void:
	_v.append(p * 0.01)
	_n.append(out.normalized())
	_uv.append(uv)
	_low.append(low)


## Webbing round the tube.
func _band(mid: Vector3, side: Vector3, back: Vector3, r: float, h: float) -> void:
	const N := 20
	# (round it, then its two edges)
	for part in [[r, -0.5, r, 0.5], [r, 0.5, r - 0.006, 0.5], [r - 0.006, -0.5, r, -0.5]]:
		var first := _v.size()
		for k in N + 1:
			var out := side * cos(TAU * k / N) + back * sin(TAU * k / N)
			for e in 2:
				_put(mid + out * float(part[e * 2]) + up * h * float(part[e * 2 + 1]), out if part[0] == part[2] else up * signf(float(part[1])),
					WEB.position + WEB.size * Vector2(e if part[0] == part[2] else 0.04 * e, float(k) / N))
		for k in N:
			var q := first + k * 2
			_two(q, q + 1, q + 3, q + 2)


## A strap from the tube to his belt, both sides of it.
func _web(from: Vector3, to: Vector3, out: Vector3, h: float) -> void:
	const N := 5
	for s: float in [-1.0, 1.0]:
		var first := _v.size()
		for k in N + 1:
			var u := float(k) / N
			# (pulled tight, with a little belly)
			var p := from.lerp(to, u) + out * (0.006 * sin(PI * u) + 0.0015 * s) + Vector3(0, 0, -0.004 * sin(PI * u))
			for e in 2:
				_put(p + (up.lerp(Vector3(0, 0, 1), u)) * h * (e - 0.5), out * s, WEB.position + WEB.size * Vector2(e, u * 0.6), u)
		for k in N:
			var q := first + k * 2
			_two(q, q + 1, q + 3, q + 2)


func _block(mid: Vector3, size: Vector3, x: Vector3, z: Vector3, paint: Rect2, low := 0.0) -> void:
	var y := z.cross(x).normalized()
	for f in [[x, y, z, size.x, size.y, size.z], [y, z, x, size.y, size.z, size.x], [z, x, y, size.z, size.x, size.y]]:
		for s: float in [-1.0, 1.0]:
			var first := _v.size()
			# (the whole of its picture on the side that shows, a corner of it on the others)
			var part := 1.0 if f[0] == y else 0.12
			for e in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
				var c := Vector2(e.y, e.x) if f[0] == y else (e as Vector2)
				_put(mid + (f[0] as Vector3) * s * float(f[3]) * 0.5 + (f[1] as Vector3) * e.x * float(f[4]) * 0.5 + (f[2] as Vector3) * e.y * float(f[5]) * 0.5,
					(f[0] as Vector3) * s, paint.position + paint.size * (c * part * 0.5 + Vector2(0.5 * part, 0.5 * part)), low)
			_two(first, first + 1, first + 2, first + 3)


## Four corners into two triangles that face the way their normal does.
func _two(a: int, b: int, c: int, d: int) -> void:
	# (Godot's front is clockwise)
	if (_v[b] - _v[a]).cross(_v[c] - _v[a]).dot(_n[a]) > 0.0:
		_i.append_array([a, c, b, a, d, c])
	else:
		_i.append_array([a, b, c, a, c, d])
