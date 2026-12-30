class_name RidgeTrenchDress
extends Node3D
## What the fight adds to the ridge (RidgeTrench): the trench fallen in at one
## end and burning at the other, so it's fought between the two; what a bolt, a
## camera and the bits of a droid run into; and the handset, that he can pick up.

const NORTH := -11.6             ## where one can't go on (z)
const SOUTH := 11.7

var place: LivePlace
var phone: Phone
var walls: StaticBody3D
var ends: Array = []
var poles: Array = []
var fire_at := Vector3.ZERO


func setup(p: LivePlace) -> RidgeTrenchDress:
	place = p
	name = "TrenchDress"
	p.add_child(self)
	# (what is further off than anybody gets here is only work for whoever asks)
	p.solids.list.assign(p.solids.list.filter(func(b: VetDashSolids.Box) -> bool: return b.xf.origin.x < -22.0 and absf(b.xf.origin.z) < 24.0))
	_nook()
	_ends_of_the_sheet()
	_its_posts()
	_boards()
	_lights()
	_fallen_in()
	_burning()
	p.solids.plan(p.boxes)
	_earth()
	phone = Phone.new()
	add_child(phone)
	phone.setup(p)
	return self


func _box(at: Vector3, size: Vector3, tag: String, walks := true, tilt := 0.0) -> void:
	var b: VetDashSolids.Box = place.solids.add(at, size, 0.0, tag, walks)
	if tilt != 0.0:
		b.xf = Transform3D(Basis(Vector3.BACK, tilt), at)
		b.inv = b.xf.affine_inverse()


## The table, the posts and the sheet over it.
func _nook() -> void:
	var m: Vector2 = (place.dug.mid(place.NOOK[0]) + place.dug.mid(place.NOOK[1])) * 0.5
	var y: float = place.bare(m.x, m.y) - Trenches.DEEP
	_box(Vector3(m.x + 0.12, y + 0.34, m.y + 0.17), Vector3(0.52, 0.68, 1.22), "table")
	_box(Vector3(m.x + 0.16, y + 0.80, m.y + 0.12), Vector3(0.26, 0.28, 0.44), "table", false)
	for s: float in [-1.0, 1.0]:
		_box(Vector3(m.x - 0.85, y + 1.0, m.y + s * 1.61), Vector3(0.12, 2.2, 0.12), "post")
	var a := Vector3(m.x - 1.16, y + 2.20, m.y)
	var b := Vector3(m.x + 1.30, y + 1.83, m.y)
	_box((a + b) * 0.5, Vector3(a.distance_to(b), 0.10, 3.9), "tarp", false, atan2(b.y - a.y, b.x - a.x))


## One stands on the duckboards, not in them: how high they lie, over the floor
## of the trench, every ten centimetres of it.
const TOP := 0.08
const FROM := Vector2(-34.0, -18.0)
const FINE := 0.1
const WIDE := Vector2i(80, 360)
var _tops := PackedFloat32Array()

func _boards() -> void:
	_tops.resize(WIDE.x * WIDE.y)
	for n: MultiMeshInstance3D in place.find_children("*", "MultiMeshInstance3D", true, false):
		var size: Vector3 = n.multimesh.mesh.get_aabb().size if n.multimesh != null and n.multimesh.mesh != null else Vector3.ZERO
		if size.y > 0.14 or size.y < 0.08 or absf(size.x - 1.7) > 0.02 or size.z < 0.8 or size.z > 1.0:
			continue
		for i in n.multimesh.instance_count:
			var x := n.global_transform * n.multimesh.get_instance_transform(i)
			var at := Vector2(x.origin.x, x.origin.z)
			var c := Vector2i(((at - FROM) / FINE).round())
			if c.x < 12 or c.y < 12 or c.x > WIDE.x - 13 or c.y > WIDE.y - 13:
				continue
			var back := x.affine_inverse()
			for j in range(c.y - 11, c.y + 12):
				for k in range(c.x - 11, c.x + 12):
					var p := back * Vector3(FROM.x + k * FINE, x.origin.y, FROM.y + j * FINE)
					var off := Vector2(maxf(absf(p.x) - 0.85, 0.0), maxf(absf(p.z) - 0.42, 0.0)).length()
					var o := j * WIDE.x + k
					_tops[o] = maxf(_tops[o], TOP * (1.0 - smoothstep(0.0, 0.16, off)))
	var was: Callable = place.floor_at
	place.floor_at = func(p: Vector2) -> float: return float(was.call(p)) + _top(p)


func _top(p: Vector2) -> float:
	var u := (p.x - FROM.x) / FINE
	var v := (p.y - FROM.y) / FINE
	if u < 0.0 or v < 0.0 or u >= WIDE.x - 1.0 or v >= WIDE.y - 1.0:
		return 0.0
	var i := int(u)
	var j := int(v)
	var o := j * WIDE.x + i
	return lerpf(lerpf(_tops[o], _tops[o + 1], u - i), lerpf(_tops[o + WIDE.x], _tops[o + WIDE.x + 1], u - i), v - j)


## One more lantern, a small one, on a nail in the wall by the ladder: without
## it one wouldn't see the sergeant there. And Three's lamp, so that one sees
## from anywhere in the trench that it's lit.
func _lights() -> void:
	var y: float = place.bare(-28.95, -5.1) - Trenches.DEEP
	var at := Vector3(-29.03, y + 1.06, -5.1)
	RidgeKit.lantern(place, self, 0.7, 4.6, false).node.position = at
	place.rod(at + Vector3(-0.02, 0.0, 0), at + Vector3(0.14, 0.03, 0), 0.006, LiveSet.worn(Color("3a3836"), 0.5, 0.8, 0.5, 0.5, 0.0), self)
	var lamp: RidgeKit.Lamp = place.radio.lamps[0]
	lamp.power = 1.15
	for e: Array in [[0.16, 0.85], [0.55, 0.50]]:
		var m := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2.ONE * float(e[0])
		m.mesh = q
		m.position.y = 0.046
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var glow := BattleFx.paint("dot", Color(1.0, 0.30, 0.05, e[1]), true)
		glow.disable_fog = true
		m.material_override = glow
		lamp.add_child(m)


## The sheet over the nook hangs down at both sides. Those two ends by
## themselves: from beside the nook the camera has one of them right in front.
func _ends_of_the_sheet() -> void:
	var m: Vector2 = (place.dug.mid(place.NOOK[0]) + place.dug.mid(place.NOOK[1])) * 0.5
	for n: MeshInstance3D in place.find_children("*", "MeshInstance3D", true, false):
		if n.mesh == null or n.mesh.get_surface_count() != 1:
			continue
		var box := n.global_transform * n.mesh.get_aabb()
		if absf(box.size.z - 3.9) > 0.5 or box.size.x < 2.2 or box.size.x > 3.2 or absf(box.get_center().z - m.y) > 0.3 or box.size.y > 1.6:
			continue
		var t := MeshDataTool.new()
		if t.create_from_surface(n.mesh, 0) != OK:
			continue
		var parts := [SurfaceTool.new(), SurfaceTool.new(), SurfaceTool.new()]
		for p: SurfaceTool in parts:
			p.begin(Mesh.PRIMITIVE_TRIANGLES)
		for f in t.get_face_count():
			# (the furthest of its corners: cut along the threads, not in teeth)
			var z := 0.0
			for k in 3:
				var o := (n.global_transform * t.get_vertex(t.get_face_vertex(f, k))).z - m.y
				z = o if absf(o) > absf(z) else z
			var p: SurfaceTool = parts[0 if absf(z) < 1.68 else (1 if z < 0.0 else 2)]
			for k in 3:
				var v := t.get_face_vertex(f, k)
				p.set_normal(t.get_vertex_normal(v))
				p.set_tangent(t.get_vertex_tangent(v))
				p.set_uv(t.get_vertex_uv(v))
				p.set_color(t.get_vertex_color(v))
				p.add_vertex(t.get_vertex(v))
		var paint := n.get_active_material(0)
		for i in 3:
			var one := MeshInstance3D.new()
			one.mesh = (parts[i] as SurfaceTool).commit()
			one.material_override = paint
			one.transform = n.global_transform
			one.cast_shadow = n.cast_shadow
			place.add_child(one)
			if i > 0:
				ends.append([one, Vector2(m.x, m.y + (-1.75 if i == 1 else 1.75)), -1.0 if i == 1 else 1.0, n.cast_shadow])
		n.visible = false


## Where the camera is now, and he: the end that hangs in front of it, or
## between the two of them, only throws its shadow.
func looks_from(c: Vector3, him: Vector3) -> void:
	for e: Array in ends:
		var p: Vector2 = e[1]
		var out: float = (c.z - p.y) * float(e[2])
		var his: float = (him.z - p.y) * float(e[2])
		var hides := c.x > p.x - 1.5 and (out > -0.12 and out < 2.4 or out < 0.0 and his > 0.0)
		var one: MeshInstance3D = e[0]
		if int(e[3]) == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
			one.visible = not hides
		else:
			one.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY if hides else e[3]
	# And the post that stands right between them, or right at the camera. (A
	# little further to come back than to go, or it would flicker.)
	var from := Vector2(c.x, c.z)
	var way := Vector2(him.x, him.z) - from
	var far := maxf(way.length(), 0.01)
	for q: Array in poles:
		var to: Vector2 = q[1] - from
		var along := to.dot(way / far)
		var aside := absf(to.cross(way / far))
		var more := 0.12 if q[2] else 0.0
		q[2] = along > 0.0 and along < far - 0.1 and (aside * far / maxf(along, 0.05) < 0.36 + more or to.length() < 0.42 + more)
		(q[0] as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY if q[2] else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	# (and the wires out of the back of the set: thin as they are, a hand's
	# breadth from the camera they're three beams across the picture)
	for l: Array in place.radio.leads:
		var one: MeshInstance3D = l[0]
		var near := 0.45 if one.visible else 0.6
		one.visible = not range((l[1] as Array).size() - 1).any(func(i: int) -> bool: return Geometry3D.get_closest_point_to_segment(c, l[1][i], l[1][i + 1]).distance_to(c) < near)


## The two posts of the nook that stand in the trench: he fights beside them.
func _its_posts() -> void:
	var m: Vector2 = (place.dug.mid(place.NOOK[0]) + place.dug.mid(place.NOOK[1])) * 0.5
	for n: MeshInstance3D in place.find_children("*", "MeshInstance3D", true, false):
		var c := n.mesh as CylinderMesh
		if c == null or c.height < 2.0 or n.global_basis.y.y < 0.95:
			continue
		var at := Vector2(n.global_position.x, n.global_position.z)
		if absf(at.x - m.x + 0.85) < 0.1 and absf(absf(at.y - m.y) - 1.61) < 0.1:
			poles.append([n, at, false])


## The same for the camera, and one thing more that only it runs into: in the
## nook it stays on this side of the bags.
func for_the_eye() -> VetDashSolids:
	var m: Vector2 = (place.dug.mid(place.NOOK[0]) + place.dug.mid(place.NOOK[1])) * 0.5
	var y: float = place.bare(m.x, m.y) - Trenches.DEEP
	var out := Eye.new()
	out.dug = place.dug
	out.nook = place.NOOK
	# (over the lip it goes, not up against it when he is down behind it; and a
	# post in front of it for a moment is better than his helmet all over it)
	out.list.assign(place.solids.list.filter(func(b: VetDashSolids.Box) -> bool: return b.tag not in ["lip", "post"]))
	out.add(Vector3(m.x + 1.02, y + 1.1, m.y), Vector3(0.3, 2.4, 3.5), 0.0, "front")
	return out


## It goes no further out of the trench than over the lip: further back it has
## the bags in front of it, and the wire's posts, and him somewhere behind them.
class Eye extends VetDashSolids:
	const OUT := 1.05
	var dug: Trenches
	var nook: Array = []

	## How far from the trench that is; the nook in its side doesn't count.
	func _off(x: float, z: float) -> float:
		var c := dug.tile(x, z)
		if dug.has(c):
			return 0.0
		var at := Vector2(x, z) - dug.mid(c)
		var best := 99.0
		for n: Vector2i in Trenches.DIRS8:
			if dug.has(c + n) and not c + n in nook:
				best = minf(best, Vector2(Trenches.CELL * 0.5 - at.x * n.x if n.x != 0 else 0.0, Trenches.CELL * 0.5 - at.y * n.y if n.y != 0 else 0.0).length())
		return best

	func ray(a: Vector3, b: Vector3, grow := 0.0, not_tag := "") -> Dictionary:
		var h := super(a, b, grow, not_tag)
		var most := float(h.t) if not h.is_empty() else 1.0
		var n := maxi(2, int(a.distance_to(b) / 0.08))
		var was := 0.0
		for i in range(1, n + 1):
			var k := float(i) / n
			if k >= most:
				break
			var p := a.lerp(b, k)
			var o := _off(p.x, p.z)
			if o > OUT:
				var t := (k - 1.0 / n) + clampf((OUT - was) / maxf(o - was, 0.001), 0.0, 1.0) / n if o < 9.0 else k - 1.0 / n
				return {"t": t, "at": a.lerp(b, t), "out": (a - b).normalized(), "tag": "lip"}
			was = o
		return h


# ================================================================ the two ends of it

## A shell has been in here: the wall's down and the trench is full of it.
func _fallen_in() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 12
	var n := FastNoiseLite.new()
	n.seed = 77
	n.frequency = 0.55
	n.fractal_octaves = 3
	var mid: Vector2 = place.dug.mid(Vector2i(3, 5))
	var x0 := mid.x - 2.0
	var z0 := NORTH - 4.0
	var step := 0.13
	var nx := int(4.0 / step)
	var nz := int(5.2 / step)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in nz + 1:
		for j in nx + 1:
			var x := x0 + j * step
			var z := z0 + i * step
			var k := n.get_noise_2d(x, z)
			var fine := n.get_noise_2d(x * 4.0 + 30.0, z * 4.0)
			var top: float = place.bare(x, z) + 0.16 + 0.42 * k + 0.10 * fine
			var low: float = place.bare(x, z) - Trenches.DEEP - 0.12
			# (steeper at the wall it came out of)
			var full := smoothstep(NORTH + 0.75 + 0.5 * k, NORTH - 1.5 + 0.7 * k, z + 0.35 * (x - mid.x))
			var y := lerpf(low, top, full) + 0.05 * fine
			var edge := minf(minf(j, nx - j), i) * step
			y -= 0.5 * (1.0 - smoothstep(0.0, 0.8, edge))
			st.set_color(Color(0.92 + 0.1 * k, 0.75, 0.0))
			st.set_uv(Vector2(x, z) * 0.1)
			st.add_vertex(Vector3(x, y, z))
	for i in nz:
		for j in nx:
			var p := i * (nx + 1) + j
			for q in [p, p + 1, p + nx + 1, p + 1, p + nx + 2, p + nx + 1]:
				st.add_index(q)
	st.generate_normals()
	st.generate_tangents()
	var m := MeshInstance3D.new()
	m.name = "FallenIn"
	m.mesh = st.commit()
	m.material_override = place.ground_mat
	add_child(m)
	var y: float = place.bare(mid.x, NORTH) - Trenches.DEEP
	# What held the wall up, and a tree that came down with it.
	for e: Array in [["wall_broken", Vector3(mid.x - 0.35, y + 0.10, NORTH - 0.30), Vector3(-58, 24, 9)], ["wall_boards_b", Vector3(mid.x + 0.55, y + 0.35, NORTH - 0.75), Vector3(-44, -38, -14)],
			["wall_iron_a", Vector3(mid.x - 0.1, y + 0.72, NORTH - 1.25), Vector3(-66, 8, 16)], ["post", Vector3(mid.x + 0.52, y - 0.05, NORTH + 0.02), Vector3(-34, 0, -21)], ["post", Vector3(mid.x - 0.62, y + 0.1, NORTH - 0.4), Vector3(28, 40, 47)],
			["duck_c", Vector3(mid.x + 0.1, y + 0.22, NORTH + 0.05), Vector3(24, 82, 6)]]:
		var t := TrenchView.one(e[0])
		t.position = e[1]
		t.rotation_degrees = e[2]
		add_child(t)
	var tree := TrenchView.one("trunk_thin")
	tree.position = Vector3(mid.x - 3.1, float(place.bare(mid.x - 3.0, NORTH - 1.0)) + 0.16, NORTH - 2.0)
	tree.rotation_degrees = Vector3(0, -14, -86)
	add_child(tree)
	_box(Vector3(mid.x, y + 0.9, NORTH - 1.0), Vector3(2.0, 2.0, 2.0), "earth")


## Here it burns: crates and boards, and nobody comes through that.
func _burning() -> void:
	var mid: Vector2 = place.dug.mid(Vector2i(5, 20))
	var y: float = place.bare(mid.x, SOUTH) - Trenches.DEEP
	fire_at = Vector3(mid.x, y, SOUTH + 0.85)
	var black := LiveSet.worn(Color("1d1916"), 0.7, 1.0, 1.0, 0.0, 0.6)
	var wood := LiveSet.worn(Color("3b2f26"), 0.8, 1.0, 0.95, 0.0, 0.4)
	for e: Array in [[Vector3(0.62, 0.44, 0.5), Vector3(-0.42, 0.22, 0.30), Vector3(0, 12, 0), black], [Vector3(0.58, 0.42, 0.5), Vector3(0.36, 0.21, 0.42), Vector3(0, -21, 0), wood],
			[Vector3(0.56, 0.40, 0.48), Vector3(-0.08, 0.60, 0.46), Vector3(9, 34, -7), black], [Vector3(0.12, 0.05, 1.7), Vector3(0.30, 0.52, 0.10), Vector3(-31, 22, 8), black],
			[Vector3(0.14, 0.05, 1.5), Vector3(-0.32, 0.46, 0.05), Vector3(-38, -26, -12), black], [Vector3(0.10, 0.10, 1.9), Vector3(0.02, 0.86, 0.75), Vector3(-17, 74, 5), wood]]:
		place.box(e[0], Vector3(mid.x, y, SOUTH + 0.2) + (e[1] as Vector3), e[3], self, e[2])
	var iron := TrenchView.one("wall_iron_b")
	iron.position = Vector3(mid.x + 0.15, y + 0.05, SOUTH + 1.35)
	iron.rotation_degrees = Vector3(-22, 14, 6)
	add_child(iron)
	place.fire(fire_at + Vector3(0, 0.42, 0), 0.95, 6.5, 2.6)
	place.fire(fire_at + Vector3(-0.35, 0.25, -0.35), 0.55, 0.1, 0.0).light.visible = false
	place.smoke(fire_at + Vector3(-0.2, 1.7, 0.2), 1.5, Color(0.10, 0.095, 0.09, 0.42), 11, Vector3(-0.35, 0.85, 0.1), Vector3(0.3, 0.2, 0.3), 5.0)
	var f := Node3D.new()
	f.position = fire_at + Vector3.UP * 0.5
	add_child(f)
	Sfx.loop_at("fire_loop", f, -9.0, 3.0, 26.0)
	_box(Vector3(mid.x, y + 0.75, SOUTH + 1.0), Vector3(1.9, 1.5, 1.9), "fire")


## For the bits of a droid: the walls of the trench, up to the lip.
func _earth() -> void:
	walls = StaticBody3D.new()
	walls.collision_layer = Solid.LAYER
	walls.collision_mask = 0
	add_child(walls)
	for b: VetDashSolids.Box in place.solids.list:
		if b.tag not in ["lip", "table", "earth", "fire"] or b.xf.origin.x > -26.0:
			continue
		var c := CollisionShape3D.new()
		var s := BoxShape3D.new()
		s.size = b.half * 2.0 - Vector3(0, 0.08, 0)
		c.shape = s
		c.transform = b.xf.translated(Vector3(0, -0.04, 0))
		walls.add_child(c)


# ================================================================ the handset

## It lies in its cradle on the set, or he has it at his helmet, or he has let
## it fall beside it.
class Phone extends Node3D:
	const EAR := Vector3(0.150, 1.655, 0.030)        ## on his model, the left side of his helmet
	const MOUTH := Vector3(0.095, 1.525, 0.150)
	const TAKES := 0.42
	const LIFTS := 0.62

	var node: Node3D
	var cradle := Transform3D.IDENTITY
	var beside := Transform3D.IDENTITY
	var rest := Transform3D.IDENTITY     ## where it lies now
	var man: SoiMan                      ## who has it
	var secs := 0.0
	var off := -1.0                      ## seconds since he put it back
	var _from := Transform3D.IDENTITY
	var _fall := 1.0
	var _head: BoneAttachment3D
	var _cord: MeshInstance3D
	var _im := ImmediateMesh.new()
	var _mat: Material
	var _plug := Vector3.ZERO
	var _low := Vector3.ZERO

	func setup(p: LivePlace) -> void:
		node = RidgeKit.handset(p, self).node
		var set_: Node3D = p.radio.node
		var size: Vector3 = p.radio.size
		var flat := Basis(Vector3.BACK, Vector3.RIGHT, Vector3.UP)
		cradle = _in(set_, Transform3D(flat, Vector3(0.0, size.y + 0.046, 0.095)))
		beside = _in(set_, Transform3D(Basis(Vector3.UP, 0.7) * flat, Vector3(0.33, 0.026, 0.16)))
		_plug = _in(set_, Transform3D(Basis.IDENTITY, p.radio.jack)).origin
		rest = cradle
		node.transform = rest
		_mat = LiveSet.worn(Color("17181a"), 0.5, 0.4, 0.7, 0.0, 0.0, true)
		_cord = MeshInstance3D.new()
		_cord.mesh = _im
		_cord.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_cord)
		_shape(1.0)

	func _in(n: Node3D, x: Transform3D) -> Transform3D:
		var g := x
		var at: Node3D = n
		while at != null and at != get_parent().get_parent():
			g = at.transform * g
			at = at.get_parent() as Node3D
		return g

	## His left hand goes for it, and up with it.
	func take(m: SoiMan) -> void:
		man = m
		secs = 0.0
		off = -1.0
		if _head == null:
			# (his head as it ends up, not as his clip has it)
			_head = BoneAttachment3D.new()
			_head.bone_name = "ValveBiped.Bip01_Head1"
			m.rig._sk.add_child(_head)
		m.reach("l", _hand, TAKES)

	## Back where it belongs; or out of his hand, he has no time for it.
	func put_back(drops := false) -> void:
		if man == null:
			return
		if drops:
			man.let_hand("l", 0.16)
			man = null
			_from = node.transform
			_fall = 0.0
			rest = beside
			return
		off = 0.0

	func held() -> bool:
		return man != null

	var _held := []
	var _was: SoiMan

	## Where it is when it's at his helmet (the world).
	func _at_helmet() -> Transform3D:
		var sk := man.rig._sk
		var h := _head.global_transform * sk.get_bone_global_rest(sk.find_bone(_head.bone_name)).affine_inverse() * man.rig._to_model.affine_inverse()
		var ear := h * EAR
		var mouth := h * MOUTH
		var y := (ear - mouth).normalized()
		var z := (h.basis * Vector3(0.88, -0.10, 0.40)).normalized()
		z = (z - y * z.dot(y)).normalized()
		return Transform3D(Basis(y.cross(z), y, z), (ear + mouth) * 0.5)

	## How much of the way it is up to his ear.
	func up() -> float:
		if man == null:
			return 0.0
		return TrooperRig.ease(secs, TAKES, TAKES + LIFTS) * (1.0 - TrooperRig.ease(off, 0.0, LIFTS) if off >= 0.0 else 1.0)

	func _now() -> Transform3D:
		var k := up()
		var a := rest
		var b := _at_helmet()
		var x := a.interpolate_with(b, k)
		x.origin += (man.fore() * 0.05 - man.right() * 0.10) * sin(PI * k)
		return x

	func _hand() -> Array:
		# (he has let go of it, and his arm is on its way back from there)
		if man == null:
			return _was._out(_held)
		var x := _now()
		var z := x.basis.z.normalized()
		var palm := x.origin + z * 0.027 - x.basis.y.normalized() * 0.012
		# (the bar the same way in his hand from the cradle to his ear, and his thumb at the ear of it;
		# his elbow comes up before him: behind him his hand would have to turn right round on it)
		var k := smoothstep(0.0, 0.6, up())
		var elbow := man.pos + Vector3.UP * 1.12 - man.right() * 0.32 + man.fore() * 0.12
		var fingers := RidgeRadioMan.round_it(Basis(-x.basis.x, x.basis.y, z), palm - elbow)
		var h := [palm, fingers, -z, 0.62, (-man.right() * lerpf(0.8, 0.45, k) + Vector3.DOWN + man.fore() * lerpf(0.2, 1.0, k)).normalized()]
		_was = man
		_held = man._in(h)
		return h

	func tick(dt: float) -> void:
		if man != null:
			secs += dt
			if off >= 0.0:
				off += dt
				if off > LIFTS + 0.02:
					man.let_hand("l", 0.3)
					man = null
					rest = cradle
					node.transform = rest
					_shape(1.0)
					Sfx.play_from("ui_click", self, rest.origin, -10.0, 0.05, 0.6)
					return
			if secs > TAKES:
				node.transform = _now()
			_shape(dt)
		elif _fall < 1.0:
			_fall = minf(1.0, _fall + dt / 0.26)
			node.transform = _from.interpolate_with(rest, _fall * _fall)
			_shape(dt)
			if _fall >= 1.0:
				Sfx.play_from("ui_click", self, rest.origin, -4.0, 0.05, 0.45)

	## Its cord hangs down to the set and swings a little (RidgeRadioMan's).
	func _shape(dt: float) -> void:
		_im.clear_surfaces()
		var a := node.transform * Vector3(0, -0.10, 0.012)
		var b := _plug
		var hang := minf(0.20, 0.03 + a.distance_to(b) * 0.30)
		var low := (a + b) * 0.5 + Vector3(0, -hang, 0) + (b - a).cross(Vector3.UP).normalized() * 0.05
		_low = low if dt >= 1.0 or _low == Vector3.ZERO else _low.lerp(low, 1.0 - exp(-7.0 * dt))
		var pts := PackedVector3Array()
		for i in 17:
			var u := i / 16.0
			pts.append(a * (1.0 - u) * (1.0 - u) + _low * 2.0 * u * (1.0 - u) + b * u * u)
		_im.surface_begin(Mesh.PRIMITIVE_TRIANGLES, _mat)
		for i in 16:
			var way := (pts[i + 1] - pts[i]).normalized()
			var next := (pts[mini(i + 2, 16)] - pts[mini(i + 1, 15)]).normalized()
			for k in 5:
				var q := []
				for e: Array in [[pts[i], way, k], [pts[i + 1], next, k], [pts[i], way, k + 1], [pts[i + 1], next, k + 1]]:
					var s: Vector3 = (e[1] as Vector3).cross(Vector3.FORWARD).normalized()
					var n: Vector3 = s * cos(TAU * int(e[2]) / 5.0) + s.cross(e[1]) * sin(TAU * int(e[2]) / 5.0)
					q.append([(e[0] as Vector3) + n * 0.0042, n])
				for v: int in [0, 1, 2, 2, 1, 3]:
					_im.surface_set_normal(q[v][1])
					_im.surface_add_vertex(q[v][0])
		_im.surface_end()
