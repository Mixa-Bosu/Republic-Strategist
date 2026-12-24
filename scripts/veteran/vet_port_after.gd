class_name VetPortAfter
extends SkeletonModifier3D
## Runs something every frame once a man has been posed: after his clip, after
## what carries him from one clip into the next (CrewFlow), and after what keeps
## his boots where he put them (CrewBody). A hand that has to be on a thing, a
## back that bends over it: what is laid on here is what you see.
##
##   VetPortAfter.on(rig, func(delta): VetPortAfter.hand(rig, "r", ...))
##
## A droid has no such chain: for him it runs in his _process.

const WRIST := preload("res://scripts/veteran/vet_flat_wrist.gd")

var run: Callable


static func on(rig: Node, what: Callable) -> Node:
	var man := rig as TrooperRig
	if man == null or man.skeleton() == null:
		var e := Every.new()
		e.run = what
		e.process_priority = 12
		rig.add_child(e)
		return e
	var a := VetPortAfter.new()
	a.run = what
	man.skeleton().add_child(a)
	in_order(man.skeleton())
	return a


class Every extends Node:
	var run: Callable

	func _process(delta: float) -> void:
		if run.is_valid():
			run.call(delta)


func _process_modification_with_delta(delta: float) -> void:
	if run.is_valid():
		run.call(delta)
	for i in range(get_index() + 1, get_parent().get_child_count()):
		var c := get_parent().get_child(i)
		if c is SkeletonModifier3D and not c is VetPortAfter and not c is VetFolk.Face:
			# (somebody has given him another one since: that goes before this)
			in_order.call_deferred(get_skeleton())
			return


## Last of all these, and after them what hangs on his arms and legs: his
## sleeves, his skirts, his face.
static func in_order(sk: Skeleton3D) -> void:
	if sk == null or not is_instance_valid(sk):
		return
	var all := sk.get_children()
	for c in all:
		if c is VetPortAfter:
			sk.move_child(c, -1)
	for c in all:
		if c is VetFolk.Face:
			sk.move_child(c, -1)


## Turn one of his bones further (degrees: forward, round to his left, over to
## his right). Unlike TrooperRig.nudge it adds up when two things turn the same
## bone: here everything starts from his clip again each frame.
static func turn(rig: TrooperRig, key: String, forward: float, round_ := 0.0, over := 0.0) -> void:
	rig._nudged.erase(key)
	rig.nudge(key, forward, round_, over)


## Up a kerb, down it, or on a ramp: his boots each on the ground that is under
## it. lift: [0.0, 0.0], how high each is now (he keeps it). ground: how high it
## is at a place (world).
static func treads(rig: TrooperRig, lift: Array, ground: Callable, delta: float) -> void:
	var y := rig.global_position.y
	var on := rig.global_basis.z.normalized()
	for i in 2:
		var s := "l" if i == 0 else "r"
		var a := rig.bone_pos(s + "_foot")
		var up := maxf(maxf(ground.call(a), ground.call(a + on * 0.17)), ground.call(a - on * 0.08)) - y
		lift[i] = lerpf(lift[i], maxf(0.0, up), 1.0 - exp(-16.0 * delta))
		if lift[i] > 0.002:
			rig.put_foot(s, a + Vector3(0, lift[i], 0))


## A palm on a point, as far as his arm and his wrist can do it. fingers and
## palm are ways in the world; elbow is where that goes in his own space (x to
## his left, z ahead). w eases it on and off.
static func hand(rig: TrooperRig, s: String, at: Vector3, fingers: Vector3, palm: Vector3, elbow: Vector3, grip := 0.5, w := 1.0) -> void:
	if w <= 0.001:
		return
	rig.hinged[s] = true
	var to: Array = WRIST.within(rig, s, [at, fingers, palm, grip, elbow])
	rig.lay_hand(s, to[0], to[1], to[2], to[4], grip, -1.0, w)


## The same for a hand that has a long way to go (from his side to something
## over his shoulder): it goes there through the air, his arm bent for every
## place on the way. Between two such poses alone an arm may take the other way
## round, all at once.
static func hand_there(rig: TrooperRig, s: String, at: Vector3, fingers: Vector3, palm: Vector3, elbow: Vector3, grip := 0.5, w := 1.0) -> void:
	if w <= 0.001:
		return
	hand(rig, s, rig.palm_point(s).lerp(at, w), fingers, palm, elbow, grip, smoothstep(0.0, 0.45, w))


## Somebody in a thick coat, whose arms were made for somebody without one: they
## hang a little further out, just so far that his hands don't go into it. sits:
## says if he does (his hands lie in his lap then, and this lets them).
static func clear(rig: TrooperRig, sits := Callable()) -> void:
	var sk := rig.skeleton()
	var wide := _coat(rig)
	if wide.is_empty():
		return
	var out := {"l": Vector3.ZERO, "r": Vector3.ZERO}
	var pel: int = rig._bone.pelvis
	var bust: int = rig._bone.chest
	var pel_rest := sk.get_bone_global_rest(pel).affine_inverse()
	var bust_rest := sk.get_bone_global_rest(bust).affine_inverse()
	var to_rig := rig.global_transform.affine_inverse() * sk.global_transform
	var to_sk := to_rig.affine_inverse()
	on(rig, func(delta: float) -> void:
		var rests: bool = sits.is_valid() and sits.call()
		var low := sk.get_bone_global_pose(pel) * pel_rest
		var high := sk.get_bone_global_pose(bust) * bust_rest
		for s: String in out:
			var side := 1.0 if s == "l" else -1.0
			var h := sk.get_bone_global_pose(rig._bone[s + "_hand"])
			var wrist := to_rig * h.origin
			var on_ := (to_rig * (h.origin + h.basis.x.normalized() * 0.1) - wrist).normalized()
			var most := Vector3.ZERO
			if not rests:
				for d: float in [0.0, 0.075, 0.14]:
					var p := h.origin + to_sk.basis * (on_ * d)
					var a := to_rig * (low.affine_inverse() * p)
					var b := to_rig * (high.affine_inverse() * p)
					var u := smoothstep(1.02, 1.18, a.y)
					var q := _out_of(wide, a.lerp(b, u), side)
					if q.length_squared() > most.length_squared():
						most = q
			# (quickly out, and only slowly back: an arm doesn't flutter)
			var was: Vector3 = out[s]
			out[s] = was.lerp(most, 1.0 - exp(-delta * (18.0 if most.length_squared() > was.length_squared() else 2.6)))
			var by: Vector3 = out[s]
			if by.length_squared() < 0.000004:
				continue
			var arm: int = rig._bone[s + "_upper"]
			var g := sk.get_bone_global_pose(arm)
			var from := h.origin - g.origin
			var turn_ := Quaternion(from.normalized(), (from + low.basis * (to_sk.basis * by)).normalized())
			var up := sk.get_bone_global_pose(sk.get_bone_parent(arm)).basis.get_rotation_quaternion()
			sk.set_bone_pose_rotation(arm, (up.inverse() * turn_ * g.basis.get_rotation_quaternion()).normalized()))


## The way out of his coat from a place in it (his own space, as he stands at
## rest), or nothing if it isn't in there.
static func _out_of(wide: PackedVector3Array, p: Vector3, side: float) -> Vector3:
	var k := (p.y - COAT_FROM) / COAT_STEP - 0.5
	if k <= 0.0 or k >= wide.size() - 1.0:
		return Vector3.ZERO
	var w := wide[int(k)].lerp(wide[int(k) + 1], k - floorf(k))
	var a := w.x + 0.02
	var b := lerpf(w.z, w.y, smoothstep(-0.05, 0.05, p.z)) + 0.02
	var c := (p.x / a) * (p.x / a) + (p.z / b) * (p.z / b) - 1.0
	if c >= 0.0:
		return Vector3.ZERO
	# (a hand before his belly goes forward, one at his side goes out: an elbow that is pushed out
	# with a bent arm would take his cape up like a wing)
	var f := smoothstep(0.0, 0.09, p.z)
	var d := Vector3(maxf(p.x * side, 0.0) * side * (1.0 - f) + side * 0.06 * (1.0 - f), 0, p.z * lerpf(0.5, 1.0, f) + 0.01).normalized()
	var aa := (d.x / a) * (d.x / a) + (d.z / b) * (d.z / b)
	var bb := 2.0 * (p.x * d.x / (a * a) + p.z * d.z / (b * b))
	return d * minf((-bb + sqrt(bb * bb - 4.0 * aa * c)) / (2.0 * aa), 0.09)


const COAT_FROM := 0.62
const COAT_STEP := 0.05
static var _coats := {}


## Half its width, and how far it goes out before and behind him, every 5 cm up.
static func _coat(rig: TrooperRig) -> PackedVector3Array:
	var sk := rig.skeleton()
	var mi := sk.get_node_or_null("town_mesh") as MeshInstance3D
	if mi == null:
		return PackedVector3Array()
	var key := "%s %.3f" % [mi.mesh.get_rid().get_id(), sk.transform.basis.get_scale().y]
	if _coats.has(key):
		return _coats[key]
	var wide := PackedVector3Array()
	wide.resize(17)
	var to_rig := rig.global_transform.affine_inverse() * sk.global_transform
	var trunk := {}
	for k: String in ["pelvis", "spine", "chest", "l_thigh", "r_thigh"]:
		if rig._bone.has(k):
			trunk[int(rig._bone[k])] = true
	for i in sk.get_bone_count():
		if sk.get_bone_name(i).begins_with("spine"):
			trunk[i] = true
	var arr := mi.mesh.surface_get_arrays(0)
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var bones: PackedInt32Array = arr[Mesh.ARRAY_BONES]
	var w: PackedFloat32Array = arr[Mesh.ARRAY_WEIGHTS]
	var n := bones.size() / v.size()
	for i in v.size():
		var best := 0
		for j in n:
			if w[i * n + j] > w[i * n + best]:
				best = j
		var b := bones[i * n + best]
		if mi.skin != null:
			b = mi.skin.get_bind_bone(b) if mi.skin.get_bind_bone(b) >= 0 else sk.find_bone(mi.skin.get_bind_name(b))
		if not trunk.has(b):
			continue
		var p := to_rig * v[i]
		var y := int(floorf((p.y - COAT_FROM) / COAT_STEP))
		if y < 0 or y >= wide.size():
			continue
		wide[y] = Vector3(maxf(wide[y].x, absf(p.x)), maxf(wide[y].y, p.z), maxf(wide[y].z, -p.z))
	_coats[key] = wide
	return wide


## 0 to 1 while t runs from a to b, slow at both ends.
static func ease_(t: float, a: float, b: float) -> float:
	return smoothstep(0.0, 1.0, clampf((t - a) / maxf(b - a, 0.001), 0.0, 1.0))


## Up from a to b, and down again from c to d.
static func hump(t: float, a: float, b: float, c: float, d: float) -> float:
	return ease_(t, a, b) * (1.0 - ease_(t, c, d))


## From one place to another by way of a third, in a bow.
static func bow(a: Vector3, over: Vector3, b: Vector3, u: float) -> Vector3:
	return a.lerp(over, u).lerp(over.lerp(b, u), u)
