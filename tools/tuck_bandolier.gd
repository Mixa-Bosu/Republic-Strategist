extends SceneTree
## The bandolier under a backpack (Casper, Dec 28: "the bandoiler hes wearing
## clips through his backpack"). Its end hangs down the right shoulder blade
## and leans out to the arm, so the edge of a pack cut it in two along its
## length. This bends that end in and presses it flat: over the shoulder it is
## the same strap, and then it goes in under the pack.
##
##   godot --headless --path . -s tools/tuck_bandolier.gd
##
## Makes bandolier_k.scn, _ck, _pk and _cpk out of bandolier.scn, _cross,
## _pauldron and _both (Bodygroups.FITS), and the chest strap's _j files, which
## only lie flatter under a jetpack's plate. In a file x is his left, y behind
## him, z up, a thousandth of a unit is about 13 cm.

const FILES := {"bandolier": "bandolier_k", "bandolier_cross": "bandolier_ck", "bandolier_pauldron": "bandolier_pk", "bandolier_both": "bandolier_cpk"}
const PRESS := {"cross_strap": "cross_strap_j", "cross_strap_pauldron": "cross_strap_pj", "cross_strap_comm": "cross_strap_gj", "cross_strap_comm_pauldron": "cross_strap_gpj"}
const EDGE := -0.72        # where its outer edge may be under a pack (their edge is at -0.82)
const TOP := 11.65         # the upper edge of a pack there
const FLAT := 1.04         # how far behind him it may stand out at that height
const SINK := 0.08         # ... but no deeper than this into what it lies on
const IN := 0.32           # and deeper from there down: nobody sees it

var _edge := []            # its outer edge, by height, from FROM up
const FROM := 10.7
const STEP := 0.05
var _down := 0.0
var _press := false


func _init() -> void:
	for f in FILES:
		_tuck("res://assets/models/%s.scn" % f, "res://assets/models/%s.scn" % FILES[f])
	_press = true
	for f in PRESS:
		_tuck("res://assets/models/%s.scn" % f, "res://assets/models/%s.scn" % PRESS[f])
	quit()


func _tuck(from: String, to: String) -> void:
	var n: Node = (load(from) as PackedScene).instantiate()
	var mi: MeshInstance3D = n if n is MeshInstance3D else n.find_children("*", "MeshInstance3D", true, false)[0]
	var was := mi.mesh as ArrayMesh
	_measure(was)
	var now := ArrayMesh.new()
	now.resource_name = was.resource_name
	var moved := 0
	for s in was.get_surface_count():
		var a := was.surface_get_arrays(s)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var no: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
		var ta: PackedFloat32Array = a[Mesh.ARRAY_TANGENT] if a[Mesh.ARRAY_TANGENT] != null else PackedFloat32Array()
		for i in v.size():
			var p := v[i] * 1000.0
			var q := _bent(p)
			if q.is_equal_approx(p):
				continue
			moved += 1
			var b := Basis((_bent(p + Vector3(0.01, 0, 0)) - q) / 0.01, (_bent(p + Vector3(0, 0.01, 0)) - q) / 0.01, (_bent(p + Vector3(0, 0, 0.01)) - q) / 0.01)
			v[i] = q / 1000.0
			no[i] = (b.inverse().transposed() * no[i]).normalized()
			if ta.size() > 0:
				var t := (b * Vector3(ta[i * 4], ta[i * 4 + 1], ta[i * 4 + 2]))
				t = (t - no[i] * t.dot(no[i])).normalized()
				ta[i * 4] = t.x
				ta[i * 4 + 1] = t.y
				ta[i * 4 + 2] = t.z
		a[Mesh.ARRAY_VERTEX] = v
		a[Mesh.ARRAY_NORMAL] = no
		if ta.size() > 0:
			a[Mesh.ARRAY_TANGENT] = ta
		now.add_surface_from_arrays(was.surface_get_primitive_type(s), a, [], {}, was.surface_get_format(s) & ~0x1FFFFF)
		now.surface_set_name(s, was.surface_get_name(s))
		now.surface_set_material(s, was.surface_get_material(s))
	mi.mesh = now
	var p := PackedScene.new()
	p.pack(n)
	print(to, " ", ResourceSaver.save(p, to, ResourceSaver.FLAG_COMPRESS), " moved ", moved, " in ", _edge.max(), " down ", _down)
	n.free()


## How far out its edge is at every height, and how far off his back.
func _measure(m: ArrayMesh) -> void:
	var out := []
	for i in 40:
		out.append(0.0)
	_down = 0.0
	for s in m.get_surface_count():
		for x in m.surface_get_arrays(s)[Mesh.ARRAY_VERTEX]:
			var p: Vector3 = x * 1000.0
			if p.y < 0.5:
				continue
			for k in 3:
				var j := int((p.z - FROM) / STEP) + k - 1
				if j >= 0 and j < 40:
					out[j] = maxf(out[j], EDGE - p.x)
			if absf(p.z - TOP - 0.03) < 0.05:
				_down = maxf(_down, p.y - FLAT)
	_down = minf(_down, SINK)
	# (all the way down as far in as anywhere above, and no steps in it)
	for j in range(38, -1, -1):
		out[j] = maxf(out[j], out[j + 1])
	_edge = []
	for j in 40:
		var sum := 0.0
		for k in range(-3, 4):
			sum += out[clampi(j + k, 0, 39)]
		_edge.append(sum / 7.0)


func _bent(p: Vector3) -> Vector3:
	var back := smoothstep(0.45, 0.95, p.y)
	if back <= 0.0 or p.z > 12.3:
		return p
	if _press:
		return p - Vector3(0, 0.28 * smoothstep(0.8, 1.05, p.y) * smoothstep(11.05, 11.3, p.z) * (1.0 - smoothstep(11.56, 11.7, p.z)), 0)
	var j := clampf((p.z - FROM) / STEP - 0.5, 0.0, 38.99)
	var in_ := lerpf(_edge[int(j)], _edge[int(j) + 1], j - int(j)) * (1.0 - smoothstep(TOP, TOP + 0.5, p.z))
	var down := _down * (1.0 - smoothstep(TOP, TOP + 0.2, p.z)) + IN * (1.0 - smoothstep(TOP - 0.3, TOP - 0.05, p.z))
	return p + Vector3(in_, -down, 0) * back
