class_name DroidWreck
extends Node3D
## A battle droid coming to pieces (v0.61). The moment it is shot down its
## model is swapped for a dozen stiff pieces (head, body, upper arms,
## forearms, thighs, shins), cut from its own mesh, in the pose it was in.
## Some joints hold and some give: it folds up like the string-cut puppets in
## the shows, and its head may go its own way. When the pieces have settled
## they are left lying as plain meshes.
##
## The cutting is done once per kind of droid (cut(), called while a battle
## loads) and shared by every droid of that kind; the paint comes from the
## droid itself.

const VB := "ValveBiped.Bip01_"
## piece -> [its own bone, the piece it hangs from, weight in kilos]
const PIECES := {
	"body": ["Spine2", "", 16.0], "head": ["Head1", "body", 3.0],
	"r_arm": ["R_UpperArm", "body", 2.5], "r_fore": ["R_Forearm", "r_arm", 2.0],
	"l_arm": ["L_UpperArm", "body", 2.5], "l_fore": ["L_Forearm", "l_arm", 2.0],
	"r_leg": ["R_Thigh", "body", 4.0], "r_shin": ["R_Calf", "r_leg", 3.0],
	"l_leg": ["L_Thigh", "body", 4.0], "l_shin": ["L_Calf", "l_leg", 3.0],
	"t_leg": ["T_Thigh", "body", 3.0], "t_shin": ["T_Calf", "t_leg", 2.0],      # (a droideka's third)
}
const LAYER := 1 << 10            # nothing else in the game collides
const SETTLE := 5.0               # after this it is just lying there

static var _cuts := {}            # droid kind -> {piece: {mesh, box}}

var _bodies := {}
var _t := 0.0
var _still := false


## Cut a kind of droid into its pieces (once).
static func cut(rig: DroidRig) -> Dictionary:
	if rig.kind == "" or rig._sk == null:
		return {}
	if _cuts.has(rig.kind):
		return _cuts[rig.kind]
	var sk := rig._sk
	# Which piece each bone belongs to: the nearest piece bone up the tree.
	var own := {}
	for p in PIECES:
		own[sk.find_bone(VB + String(PIECES[p][0]))] = p
	var piece_of := {}
	for i in sk.get_bone_count():
		var j := i
		while j != -1 and not own.has(j):
			j = sk.get_bone_parent(j)
		piece_of[i] = own[j] if j != -1 else "body"
	var tools := {}                # piece -> [[mesh index, surface, SurfaceTool], ...]
	var boxes := {}
	var meshes := rig._model.find_children("*", "MeshInstance3D", true, false)
	for mi_i in meshes.size():
		var mi := meshes[mi_i] as MeshInstance3D
		if not mi.visible or mi.skin == null or mi.mesh == null:
			continue
		# Vertex -> bone: where the bind puts it, at rest, seen from its piece's bone.
		var bone_of_bind := []
		var place := []
		for b in mi.skin.get_bind_count():
			var bn := sk.find_bone(String(mi.skin.get_bind_name(b))) if String(mi.skin.get_bind_name(b)) != "" else mi.skin.get_bind_bone(b)
			bone_of_bind.append(bn)
			if bn == -1:
				place.append(Transform3D.IDENTITY)
				continue
			var root := sk.find_bone(VB + String(PIECES[piece_of[bn]][0]))
			place.append(sk.get_bone_global_rest(root).affine_inverse() * sk.get_bone_global_rest(bn) * mi.skin.get_bind_pose(b))
		for s in mi.mesh.get_surface_count():
			var a := mi.mesh.surface_get_arrays(s)
			var vs: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			var ns: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
			var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
			var bs = a[Mesh.ARRAY_BONES]
			var ws = a[Mesh.ARRAY_WEIGHTS]
			var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX]
			var per: int = bs.size() / vs.size()
			var bind_of := PackedInt32Array()
			bind_of.resize(vs.size())
			for v in vs.size():
				var top := 0.0
				for k in per:
					if ws[v * per + k] > top:
						top = ws[v * per + k]
						bind_of[v] = bs[v * per + k]
			var out := {}         # piece -> [verts, normals, uvs]
			for tri in idx.size() / 3:
				var p: String = piece_of.get(bone_of_bind[bind_of[idx[tri * 3]]], "body")
				if not out.has(p):
					out[p] = [PackedVector3Array(), PackedVector3Array(), PackedVector2Array()]
				var o: Array = out[p]
				for c in 3:
					var v := idx[tri * 3 + c]
					var bind := bind_of[v]
					if piece_of.get(bone_of_bind[bind], "body") != p:
						bind = bind_of[idx[tri * 3]]      # a triangle over a joint stays in one piece
					var x: Transform3D = place[bind]
					var at := x * vs[v]
					o[0].append(at)
					o[1].append((x.basis * ns[v]).normalized())
					o[2].append(uv[v] if v < uv.size() else Vector2.ZERO)
					boxes[p] = (boxes[p] as AABB).expand(at) if boxes.has(p) else AABB(at, Vector3.ZERO)
			for p in out:
				var arr := []
				arr.resize(Mesh.ARRAY_MAX)
				arr[Mesh.ARRAY_VERTEX] = out[p][0]
				arr[Mesh.ARRAY_NORMAL] = out[p][1]
				arr[Mesh.ARRAY_TEX_UV] = out[p][2]
				if not tools.has(p):
					tools[p] = {"mesh": ArrayMesh.new(), "from": []}
				(tools[p].mesh as ArrayMesh).add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
				tools[p].from.append([String(mi.name), s])
	for p in tools:
		tools[p].box = boxes[p]
	_cuts[rig.kind] = tools
	return tools


## Take a droid apart where it stands. push: the way it is thrown (world
## space, metres a second); blown: an explosion did it (it goes to bits).
## Returns null if this droid can't be cut (then the old fall is used).
static func from_rig(rig: DroidRig, into: Node3D, push: Vector3, blown: bool, ground: Callable, things: Array) -> DroidWreck:
	var parts := cut(rig)
	if parts.is_empty():
		return null
	var w := DroidWreck.new()
	into.add_child(w)
	w._break(rig, parts, push, blown)
	w._ground(rig.global_position, ground, things)
	return w


func _break(rig: DroidRig, parts: Dictionary, push: Vector3, blown: bool) -> void:
	var sk := rig._sk
	var paints := {}
	for m in rig._model.find_children("*", "MeshInstance3D", true, false):
		paints[String(m.name)] = m
	var heavy := rig.kind in ["b2", "droideka", "tactical"]
	for p in parts:
		var bone := sk.find_bone(VB + String(PIECES[p][0]))
		var g: Transform3D = sk.global_transform * rig.body.last_pose(bone)
		var k := g.basis.get_scale().x
		var b := RigidBody3D.new()
		b.collision_layer = 0
		b.collision_mask = LAYER
		b.mass = float(PIECES[p][2]) * (2.0 if heavy else 1.0)
		b.linear_damp = 0.15
		b.angular_damp = 1.2
		var pm := PhysicsMaterial.new()
		pm.friction = 0.85
		pm.bounce = 0.22
		b.physics_material_override = pm
		add_child(b)
		b.global_transform = g.orthonormalized()
		var mi := MeshInstance3D.new()
		mi.mesh = parts[p].mesh
		mi.scale = Vector3.ONE * k
		for s in parts[p].from.size():
			var src: MeshInstance3D = paints.get(parts[p].from[s][0])
			if src != null:
				mi.set_surface_override_material(s, src.get_active_material(int(parts[p].from[s][1])))   # (its own paint, or the one it was given)
				mi.material_overlay = src.material_overlay
		b.add_child(mi)
		var box: AABB = parts[p].box
		var cs := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = (box.size * k * 0.86).max(Vector3.ONE * 0.05)
		cs.shape = shape
		cs.position = box.get_center() * k
		b.add_child(cs)
		_bodies[p] = b
	# Which joints hold.
	var gives := {"head": 0.55, "r_arm": 0.3, "l_arm": 0.4, "r_fore": 0.25, "l_fore": 0.25, "r_leg": 0.15, "l_leg": 0.15, "r_shin": 0.2, "l_shin": 0.2, "t_shin": 0.2,
		"t_leg": 9.0}
	if rig.kind == "droideka":
		# On three legs it would stay on its feet: they go from under it.
		gives.merge({"r_leg": 1.8, "l_leg": 1.8}, true)
	for p in PIECES:
		var up: String = PIECES[p][1]
		if up == "" or not _bodies.has(p) or not _bodies.has(up):
			continue
		if randf() < (0.92 if blown else float(gives[p]) * (0.45 if heavy else 1.0)):
			continue
		var j: Joint3D
		if p in ["head", "r_leg", "l_leg", "r_arm", "l_arm"]:
			var ball := ConeTwistJoint3D.new()
			ball.set_param(ConeTwistJoint3D.PARAM_SWING_SPAN, deg_to_rad(75.0))
			ball.set_param(ConeTwistJoint3D.PARAM_TWIST_SPAN, deg_to_rad(40.0))
			j = ball
		else:
			j = PinJoint3D.new()
		add_child(j)
		j.global_transform = Transform3D((_bodies[p] as RigidBody3D).global_transform.basis, (_bodies[p] as RigidBody3D).global_position)
		j.node_a = j.get_path_to(_bodies[up])
		j.node_b = j.get_path_to(_bodies[p])
	for p in _bodies:
		var b: RigidBody3D = _bodies[p]
		var kick := push * (1.0 if p in ["body", "head"] else 0.7)
		if blown:
			kick = push * randf_range(0.7, 1.3) + Vector3(randf_range(-1.6, 1.6), randf_range(1.0, 3.5), randf_range(-1.6, 1.6))
		b.linear_velocity = kick
		b.angular_velocity = Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * (9.0 if blown else 2.6)
	if _bodies.has("body"):
		# Hit in the chest, it goes over backwards.
		var side := Vector3.UP.cross(push.normalized())
		(_bodies["body"] as RigidBody3D).angular_velocity += side * push.length() * 0.9


## The ground under it (a flat piece, laid the way the ground lies here) and
## whatever stands about: `things` = [[middle, size], ...] in world space.
func _ground(at: Vector3, height: Callable, things: Array) -> void:
	var body := StaticBody3D.new()
	body.collision_layer = LAYER
	body.collision_mask = 0
	add_child(body)
	var h: float = height.call(at.x, at.z)
	var r := 1.6
	var slope := Vector3(float(height.call(at.x - r, at.z)) - float(height.call(at.x + r, at.z)), r * 2.0,
		float(height.call(at.x, at.z - r)) - float(height.call(at.x, at.z + r))).normalized()
	var cs := CollisionShape3D.new()
	var plane := WorldBoundaryShape3D.new()
	plane.plane = Plane(slope, slope.dot(Vector3(at.x, h, at.z)))
	cs.shape = plane
	body.add_child(cs)
	for t in things:
		var c := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = t[1]
		c.shape = box
		body.add_child(c)
		c.global_position = t[0]


func _process(delta: float) -> void:
	if _still:
		return
	_t += delta
	# In slow motion (the kill shot) the physics would tick a few times a
	# second: tick it as often as it takes to stay smooth.
	var want := clampi(int(60.0 / maxf(Engine.time_scale, 0.05)), 60, 480)
	if want != Engine.physics_ticks_per_second:
		Engine.physics_ticks_per_second = want
	if _t > SETTLE:
		settle()


## Leave the pieces lying as plain meshes.
func settle() -> void:
	if _still:
		return
	_still = true
	set_process(false)
	Engine.physics_ticks_per_second = 60
	for p in _bodies:
		var b: RigidBody3D = _bodies[p]
		b.freeze = true
		b.process_mode = Node.PROCESS_MODE_DISABLED


func body() -> Node3D:
	return _bodies.get("body")


func head() -> Node3D:
	return _bodies.get("head")


func _exit_tree() -> void:
	if not _still:
		Engine.physics_ticks_per_second = 60
