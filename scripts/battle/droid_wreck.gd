class_name DroidWreck
extends Node3D
## A battle droid coming to pieces. The moment it is shot down its model is
## swapped for a dozen stiff pieces (head, body, upper arms, forearms, thighs,
## shins), cut from its own mesh, in the pose it was in. Some joints hold and
## some give: it folds up like the string-cut puppets in the shows, and its head
## may go its own way. When the pieces have settled they are left lying as plain
## meshes.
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
const ROUND := 48                 # so many ways round a piece is felt for its outside
const SETTLE := 5.0               # after this it is just lying there
const STANDS := 0.46              # with its body this far off the ground and at rest it is still up on its knees
const FLOORS_FROM := 12           # the first collision layer the pieces' floors use, one each
const HOLDS := 1 << 9             # what holds nothing but these pieces: the steps of a stair, a wall that is drawn low

const MUDDY := 90                # ... no more pieces than this carry the mud over (every one of them takes a place of its own in the shaders)

static var _cuts := {}            # droid kind -> {piece: {mesh, box}}
static var _falling: Array = []   # the ones still coming down

var _bodies := {}
var _mids := {}                   # piece -> its middle, seen from its bone
var _wide := {}                   # piece -> how far round that it reaches, more or less
var _floors := {}                 # piece -> what it lies on
var _ground: Callable             # (x, z) -> how high the field lies there
var _t := 0.0
var _legs: Array[Joint3D] = []    # what holds its legs together, and them to its body
var _way := Vector3.ZERO          # which way it was thrown
var _up := 0.0                    # for so long it has stood there (-1: it has given way)
var _still := false


## Cut a kind of droid into its pieces (once).
static func cut(rig: DroidRig) -> Dictionary:
	if rig.kind == "" or rig._sk == null:
		return {}
	if _cuts.has(rig.cut_as()):
		return _cuts[rig.cut_as()]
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
	var rest := TrooperMud.rest_of(rig)      # (the mud on it goes by where a point was on the whole droid)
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
			var out := {}         # piece -> [verts, normals, uvs, where they were]
			for tri in idx.size() / 3:
				var p: String = piece_of.get(bone_of_bind[bind_of[idx[tri * 3]]], "body")
				if not out.has(p):
					out[p] = [PackedVector3Array(), PackedVector3Array(), PackedVector2Array(), PackedVector3Array()]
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
					o[3].append(rest * vs[v])
					boxes[p] = (boxes[p] as AABB).expand(at) if boxes.has(p) else AABB(at, Vector3.ZERO)
			for p in out:
				var arr := []
				arr.resize(Mesh.ARRAY_MAX)
				arr[Mesh.ARRAY_VERTEX] = out[p][0]
				arr[Mesh.ARRAY_NORMAL] = out[p][1]
				arr[Mesh.ARRAY_TEX_UV] = out[p][2]
				arr[Mesh.ARRAY_CUSTOM0] = (out[p][3] as PackedVector3Array).to_byte_array().to_float32_array()
				if not tools.has(p):
					tools[p] = {"mesh": ArrayMesh.new(), "from": []}
				(tools[p].mesh as ArrayMesh).add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, Mesh.ARRAY_CUSTOM_RGB_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
				tools[p].from.append([String(mi.name), s])
	for p in tools:
		tools[p].box = boxes[p]
		tools[p].hull = _hull((tools[p].mesh as ArrayMesh).create_convex_shape(true, false).points)
	_cuts[rig.cut_as()] = tools
	return tools


## The points of a piece that stick out furthest, all the way round: what it
## lies on once it is down.
static func _hull(points: PackedVector3Array) -> PackedVector3Array:
	var out := PackedVector3Array()
	for i in ROUND:
		var y := 1.0 - 2.0 * (i + 0.5) / ROUND
		var a := i * 2.399963
		var way := Vector3(cos(a) * sqrt(1.0 - y * y), y, sin(a) * sqrt(1.0 - y * y))
		var best := points[0]
		for v in points:
			if v.dot(way) > best.dot(way):
				best = v
		if best not in out:
			out.append(best)
	return out


## Take a droid apart where it stands. push: the way it is thrown (world
## space, metres a second); blown: an explosion did it (it goes to bits).
## Returns null if this droid can't be cut (then the old fall is used).
## ground: how high the field lies at (x, z), where nothing is drawn.
static func from_rig(rig: DroidRig, into: Node3D, push: Vector3, blown: bool, ground: Callable) -> DroidWreck:
	var parts := cut(rig)
	if parts.is_empty():
		return null
	var w := DroidWreck.new()
	into.add_child(w)
	w._ground = ground
	w._break(rig, parts, push, blown)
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
				if rig.has_meta("mud") and get_tree().get_nodes_in_group("muddy_bits").size() < MUDDY:
					mi.add_to_group("muddy_bits")
					for what in ["mud", "joint", "own"]:
						mi.set_instance_shader_parameter(what, src.get_instance_shader_parameter(what))
		b.add_child(mi)
		var cs := CollisionShape3D.new()
		var shape := ConvexPolygonShape3D.new()
		var mid := (parts[p].box as AABB).get_center()
		var hull := PackedVector3Array()
		for v: Vector3 in parts[p].hull:
			hull.append((v - mid) * k)
		shape.points = hull
		shape.margin = 0.004
		cs.shape = shape
		cs.position = mid * k          # (its weight is there)
		b.add_child(cs)
		_bodies[p] = b
		_mids[p] = cs.position
		_wide[p] = (parts[p].box as AABB).size.length() * k * 0.3
		_floor_for(p, b)
	_falling.append(self)
	_way = Vector3(push.x, 0.0, push.z).normalized()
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
		if "leg" in p or "shin" in p:
			_legs.append(j)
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


## Every piece lies on a floor of its own: endless and solid all the way down,
## moved along under it, at the height and the slope of whatever is drawn
## there. (One floor for a whole droid lay wrong a few metres off, and the
## pieces of the next droid landed on it, up in the air.)
func _floor_for(p: String, b: RigidBody3D) -> void:
	var bit := 1 << (FLOORS_FROM + PIECES.keys().find(p))
	var body := StaticBody3D.new()
	body.collision_layer = bit
	body.collision_mask = 0
	var cs := CollisionShape3D.new()
	cs.shape = WorldBoundaryShape3D.new()
	body.add_child(cs)
	add_child(body)
	b.collision_mask = Solid.LAYER | HOLDS | bit
	for w in _falling:
		if w._bodies.has(p):
			w._bodies[p].add_collision_exception_with(body)
			b.add_collision_exception_with(w._floors[p])
	_floors[p] = body


func _physics_process(_delta: float) -> void:
	for p in _bodies:
		_lay(p)


## Its floor goes to where the piece is now.
func _lay(p: String) -> void:
	var b: RigidBody3D = _bodies[p]
	var at := b.global_transform * (_mids[p] as Vector3)
	var q := PhysicsRayQueryParameters3D.create(at + Vector3(0, 0.3, 0), at + Vector3(0, -4, 0), Solid.LAYER | Solid.FLOOR)
	q.hit_back_faces = false
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	var under := Vector3(at.x, float(_ground.call(at.x, at.z)), at.z)
	var up := Vector3.UP
	if not hit.is_empty() and hit.position.y > under.y - 0.3:
		under = hit.position
		up = hit.normal
		if hit.collider.has_meta("steps"):       # (a slope over the edges of steps: its own floor goes through their corners)
			under.y -= float(hit.collider.get_meta("steps"))
	(_floors[p] as Node3D).global_transform = Transform3D(Basis(Quaternion(Vector3.UP, up)), under)


func _process(delta: float) -> void:
	if _still:
		return
	_t += delta
	# In slow motion (the kill shot) the physics would tick a few times a
	# second: tick it as often as it takes to stay smooth.
	var want := clampi(int(60.0 / maxf(Engine.time_scale, 0.05)), 60, 480)
	if want != Engine.physics_ticks_per_second:
		Engine.physics_ticks_per_second = want
	_slump(delta)
	if _t > SETTLE:
		settle()


## One that comes to rest on its knees goes down after all: its legs give, and it
## tips over the way it was thrown.
func _slump(delta: float) -> void:
	var b: RigidBody3D = _bodies.get("body")
	if b == null or _up < 0.0:
		return
	var high := (b.global_transform * (_mids.body as Vector3)).y - (_floors.body as Node3D).global_position.y
	_up = _up + delta if high > STANDS and b.linear_velocity.length() < 0.5 else 0.0
	if _up < 0.12:
		return
	_up = -1.0
	for j in _legs:
		j.queue_free()
	var way := _way if _way != Vector3.ZERO else b.global_basis.z
	b.linear_velocity += way * 0.9
	b.angular_velocity += Vector3.UP.cross(way) * 2.4


## Leave the pieces lying as plain meshes.
func settle() -> void:
	if _still:
		return
	_still = true
	set_process(false)
	set_physics_process(false)
	Engine.physics_ticks_per_second = 60
	_falling.erase(self)
	for p in _floors:
		_floors[p].queue_free()
	_floors.clear()
	for p in _bodies:
		var b: RigidBody3D = _bodies[p]
		b.freeze = true
		b.process_mode = Node.PROCESS_MODE_DISABLED


## Somebody comes by, `r` wide, his feet at `at`, that fast: he pushes aside what
## lies in his way. free: a point on the ground -> the nearest one where there is room.
func aside(at: Vector3, v: Vector3, r: float, free: Callable) -> void:
	var on := Vector3(v.x, 0.0, v.z)
	var long := minf(on.length() * 0.12, 0.5)           # (on the run he is as long as his stride)
	on = on.normalized()
	var on_him := false
	for p in _bodies:
		var b: RigidBody3D = _bodies[p]
		var mid := b.global_transform * (_mids[p] as Vector3)
		var off := Vector3(mid.x - at.x, 0.0, mid.z - at.z)
		off -= on * clampf(off.dot(on), -long, long)
		var room: float = r + _wide[p] - off.length()
		if room <= 0.0 or absf(mid.y - at.y) > 0.5:
			continue
		var out := off.normalized() if off.length() > 0.01 else Vector3(on.z, 0.0, -on.x)
		var to: Vector2 = free.call(Vector2(mid.x, mid.z) + Vector2(out.x, out.z) * minf(room, 0.12))
		b.global_position += Vector3(to.x - mid.x, 0.0, to.y - mid.z)
		if not _still:
			b.linear_velocity += out * maxf(0.0, 1.2 - b.linear_velocity.dot(out))
		on_him = true
	if not on_him or _still:
		return
	# (shoved along the ground: no arm or leg is flung up)
	for b: RigidBody3D in _bodies.values():
		var flat := Vector2(b.linear_velocity.x, b.linear_velocity.z).limit_length(1.6)
		b.linear_velocity = Vector3(flat.x, minf(b.linear_velocity.y, 0.3), flat.y)
		b.angular_velocity = b.angular_velocity.limit_length(5.0)


func body() -> Node3D:
	return _bodies.get("body")


func head() -> Node3D:
	return _bodies.get("head")


func _exit_tree() -> void:
	_falling.erase(self)
	if not _still:
		Engine.physics_ticks_per_second = 60
