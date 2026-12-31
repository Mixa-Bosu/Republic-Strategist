class_name Solid
extends Node3D
## What a body or a bolt can't go through: the walls, doors, rocks and crates of
## a battlefield as they are drawn, not as the grid has them. The fighters ask it
## where to stand and where to fire from, and a bolt that misses ends in the
## first thing it meets.

const LAYER := 1 << 11
const FLOOR := 1 << 10            # the ground and all that lies flat: only what falls asks for it
const LOW := 0.45                 # nothing lower than this stops anybody
const FLAT := 0.3                 # square metres: smaller than this is no floor

var field := AABB(Vector3.ONE * -500.0, Vector3.ONE * 1000.0)     # nothing outside it counts
var _of := {}                     # the thing drawn -> its StaticBody3D
var _flat_of := {}                # ... and the one for its low parts, if it can be blown up
var _shapes := {}                 # Mesh -> its shape: a hundred crates share a few
var _capsule := CapsuleShape3D.new()
var _ask := PhysicsShapeQueryParameters3D.new()


func _init() -> void:
	_ask.shape = _capsule
	_ask.collision_mask = LAYER


## Everything drawn under `thing`, but for what was added on its own before.
## Glass, light and holograms stop nothing, and neither does what is lower than `least`.
func add(thing: Node3D, least := LOW) -> void:
	if thing == null or _of.has(thing) or not thing.is_inside_tree():
		return
	var body: StaticBody3D = null
	for m in ([thing] if thing is MeshInstance3D else []) + thing.find_children("*", "MeshInstance3D", true, false):
		var mi := m as MeshInstance3D
		if mi.mesh == null or mi.has_meta("ground") or _airy(mi):
			continue
		var room := mi.global_transform * mi.get_aabb()
		if room.size.y < least or room.size.x > 150.0 or not field.intersects(room) or _left_out(mi, thing):
			continue
		if not _shapes.has(mi.mesh):
			_shapes[mi.mesh] = _shape_of(mi.mesh)
		if _shapes[mi.mesh] == null:
			continue
		if body == null:
			body = StaticBody3D.new()
			body.collision_layer = LAYER
			body.collision_mask = 0
			add_child(body)
			body.set_meta("of", thing)
			_of[thing] = body
		var cs := CollisionShape3D.new()
		cs.shape = _shapes[mi.mesh]
		body.add_child(cs)
		cs.global_transform = mi.global_transform


## Plain boxes, [where its middle is and how it lies, its size]: the earth round
## a trench, which is a hole in the ground and nothing that is drawn.
func boxes(of: Array) -> void:
	var body := StaticBody3D.new()
	body.collision_layer = LAYER
	body.collision_mask = 0
	add_child(body)
	for b: Array in of:
		if not _shapes.has(b[1]):
			_shapes[b[1]] = BoxShape3D.new()
			(_shapes[b[1]] as BoxShape3D).size = b[1]
		var cs := CollisionShape3D.new()
		cs.shape = _shapes[b[1]]
		cs.transform = b[0]
		body.add_child(cs)


## The shapes of everything that stands here, one list for each thing.
func standing() -> Array:
	return _of.values().filter(is_instance_valid).map(func(b): return (b as Node).get_children())


## The ground, floors, steps and whatever else is too low to stop a man, as
## they are drawn: a droid's pieces come to rest on them (DroidWreck). loose: the
## things that can be blown up. What is low of them goes with them (drop()).
func lay_floor(roots: Array, loose := []) -> void:
	var body := _flat_body()
	for r in roots:
		for m in (r as Node3D).find_children("*", "MeshInstance3D", true, false):
			var mi := m as MeshInstance3D
			if mi.mesh == null or mi.mesh is ImmediateMesh or not mi.is_visible_in_tree() or _airy(mi):
				continue
			if not mi.has_meta("ground"):
				var room := mi.global_transform * mi.get_aabb()
				if room.size.y >= LOW or room.size.x * room.size.z < FLAT or not field.intersects(room):
					continue
			if not _shapes.has(mi.mesh):
				_shapes[mi.mesh] = _shape_of(mi.mesh)
			if _shapes[mi.mesh] == null:
				continue
			var cs := CollisionShape3D.new()
			cs.shape = _shapes[mi.mesh]
			var n: Node = mi
			while n != r and not n in loose:
				n = n.get_parent()
			if n != r and not _flat_of.has(n):
				_flat_of[n] = _flat_body()
			_flat_of.get(n, body).add_child(cs)
			cs.global_transform = mi.global_transform


## What was laid just now is found at once, and not only from the next step of
## the world on.
func settle() -> void:
	var body := _flat_body()
	var ask := PhysicsTestMotionParameters3D.new()
	ask.from = body.global_transform
	PhysicsServer3D.body_test_motion(body.get_rid(), ask)      # (it brings all shapes up to date first)
	body.free()


func _flat_body() -> StaticBody3D:
	var body := StaticBody3D.new()
	body.collision_layer = FLOOR
	body.collision_mask = 0
	add_child(body)
	return body


## Hidden, or part of something with a body of its own (a door's leaf)?
func _left_out(n: Node, up_to: Node) -> bool:
	while n != null:
		if n is Node3D and not (n as Node3D).visible or n != up_to and _of.has(n):
			return true
		if n == up_to:
			return false
		n = n.get_parent()
	return false


## A mesh's shape, without the leaves of a tree: those give way.
static func _shape_of(mesh: Mesh) -> Shape3D:
	var hard := []
	for i in mesh.get_surface_count():
		var m := mesh.surface_get_material(i) as ShaderMaterial
		if m == null or m.shader == null or not m.shader.resource_path.ends_with("leaf.gdshader"):
			hard.append(i)
	if hard.size() == mesh.get_surface_count():
		return mesh.create_trimesh_shape()
	if hard.is_empty():
		return null
	var only := ArrayMesh.new()
	for i in hard:
		only.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, mesh.surface_get_arrays(i))
	return only.create_trimesh_shape()


const AIR := ["holo_mark", "mire_fog", "mire_water"]     # the shaders of what nothing stops at

static func _airy(mi: MeshInstance3D) -> bool:
	var m := mi.get_active_material(0)
	if m is ShaderMaterial and (m as ShaderMaterial).shader != null:
		var s := (m as ShaderMaterial).shader
		if s.resource_path.get_file().get_basename() in AIR or s.code.contains("blend_add"):
			return true
	return m is BaseMaterial3D and ((m as BaseMaterial3D).transparency == BaseMaterial3D.TRANSPARENCY_ALPHA or (m as BaseMaterial3D).blend_mode == BaseMaterial3D.BLEND_MODE_ADD)


## It is gone (a crate blown up, a gun wrecked).
func drop(thing) -> void:
	for of: Dictionary in [_of, _flat_of]:
		if of.has(thing):
			if is_instance_valid(of[thing]):
				of[thing].queue_free()
			of.erase(thing)


## A door's leaves: open, they are inside the wall.
func let_through(thing, open: bool) -> void:
	if _of.has(thing) and is_instance_valid(_of[thing]):
		(_of[thing] as StaticBody3D).collision_layer = 0 if open else LAYER


## The first thing between two places: {position, normal}, or {}.
func between(a: Vector3, b: Vector3) -> Dictionary:
	if not is_inside_tree() or a.is_equal_approx(b):
		return {}
	var q := PhysicsRayQueryParameters3D.create(a, b, LAYER)
	q.hit_back_faces = true
	return get_world_3d().direct_space_state.intersect_ray(q)


## How far a box of that size gets from `from` along `way` before it meets
## something (metres; INF: nothing there). It feels the thin arm of a sofa too,
## where a ray goes by.
func reaches(from: Vector3, size: Vector3, way: Vector3) -> float:
	var box := BoxShape3D.new()
	box.size = size
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = box
	q.collision_mask = LAYER
	q.transform.origin = from
	q.motion = way
	var got := get_world_3d().direct_space_state.cast_motion(q)
	return INF if got.is_empty() or got[1] >= 1.0 else got[0] * way.length()


## Is a man standing at `at` (his feet) inside something? `r`: how wide he is,
## `from`..`to`: which part of him.
func touches(at: Vector3, r := 0.2, from := 0.5, to := 1.6) -> bool:
	if not is_inside_tree():
		return false
	_capsule.radius = r
	_capsule.height = maxf(to - from, r * 2.0)
	_ask.transform = Transform3D(Basis(), at + Vector3(0, (from + to) * 0.5, 0))
	return not get_world_3d().direct_space_state.intersect_shape(_ask, 1).is_empty()
