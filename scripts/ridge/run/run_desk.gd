class_name RunDesk
extends RefCounted
## The things that lie about in the command room (RunCommand): the map, a tray
## with papers in it, the medic's bag, coats on their pegs, a sheet of paper
## that folds up (the sergeant's report, wet through).
##
## The two pictures, the map and the report, are drawn once by
## tools/bake_run_desk.gd: change them there.

const MAP := "res://assets/models/run_desk_map.jpg"
const REPORT := "res://assets/models/run_desk_report.jpg"
const WEAVE := "res://assets/ship/card_cloth"     ## canvas and wool: grey, a picture and its bumps
const MAP_SIZE := Vector2(1.28, 0.72)
const PAGE := Vector2(0.19, 0.263)            ## a page of a field pad, metres

static var _mats := {}


static func cloth(col: Color, big := 1.0) -> StandardMaterial3D:
	var key := "%s%.2f" % [col.to_html(), big]
	if not _mats.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_color = col
		m.albedo_texture = load(WEAVE + ".jpg")
		m.normal_enabled = true
		m.normal_texture = load(WEAVE + "_n.jpg")
		m.uv1_scale = Vector3(big, big, 1.0)
		m.roughness = 1.0
		m.metallic_specular = 0.1
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		_mats[key] = m
	return _mats[key]


static func paper(col: Color, picture := "", wet := 0.0) -> StandardMaterial3D:
	var key := "%s%s%.2f" % [col.to_html(), picture, wet]
	if not _mats.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_color = col
		m.albedo_texture = load(picture) if picture != "" else load(VetKit.GRIME)
		if picture == "":
			m.uv1_scale = Vector3(0.6, 0.6, 1.0)
			m.uv1_offset = Vector3(0.2, 0.1, 0.0)
		m.roughness = lerpf(0.95, 0.42, wet)
		m.metallic_specular = lerpf(0.2, 0.55, wet)
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		_mats[key] = m
	return _mats[key]


## A grid of nu x nv squares: at.call(u, v) -> Vector3, u and v from 0 to 1.
static func grid(nu: int, nv: int, at: Callable, mat: Material, uv := Rect2(0, 0, 1, 1), flip := false) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)
	for j in nv + 1:
		for i in nu + 1:
			var u := float(i) / nu
			var v := float(j) / nv
			st.set_uv(uv.position + uv.size * Vector2(u, v))
			st.add_vertex(at.call(u, v))
	for j in nv:
		for i in nu:
			var p := j * (nu + 1) + i
			for q: int in ([p, p + nu + 1, p + 1, p + 1, p + nu + 1, p + nu + 2] if flip else [p, p + 1, p + nu + 1, p + 1, p + nu + 2, p + nu + 1]):
				st.add_index(q)
	st.generate_normals()
	st.generate_tangents()
	var m := st.commit()
	m.surface_set_material(0, mat)
	return m


## The map, its middle at the origin, its north away from +z: it has been
## folded and doesn't lie quite flat.
static func chart(up: Node3D) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.name = "Map"
	n.mesh = grid(48, 28, func(u: float, v: float) -> Vector3:
		var x := (u - 0.5) * MAP_SIZE.x
		var z := (v - 0.5) * MAP_SIZE.y
		var h := 0.0025
		for f: float in [0.25, 0.5, 0.75]:
			h += 0.0042 * exp(-absf(u - f) * 40.0) * (1.0 if f != 0.5 else -0.4)
		h += 0.0036 * exp(-absf(v - 0.5) * 30.0)
		var far := maxf(absf(u - 0.5), absf(v - 0.5)) * 2.0
		h += 0.013 * smoothstep(0.90, 1.0, far) * maxf(0.0, sin(u * 7.0 + v * 4.0 + 0.7))
		return Vector3(x, h, z), paper(Color(0.90, 0.88, 0.84), MAP))
	up.add_child(n)
	return n


## A sheet as it lies about: a little curled, a corner up.
static func sheet(up: Node3D, size: Vector2, at: Vector3, deg: float, col: Color, seed_v := 0.0, picture := "") -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = grid(8, 10, func(u: float, v: float) -> Vector3:
		var h := 0.0012 + 0.0035 * pow(absf(u - 0.5) * 2.0, 3.0) * (0.6 + 0.4 * sin(seed_v * 3.0 + v * 4.0)) + 0.010 * smoothstep(1.25, 2.0, u + (v if sin(seed_v * 7.0) > 0.0 else 1.0 - v))
		return Vector3((u - 0.5) * size.x, h, (v - 0.5) * size.y), paper(col, picture))
	n.position = at
	n.rotation_degrees.y = deg
	up.add_child(n)
	return n


## A tray of wire and tin with what has come in: [the tray, how high its pile is].
static func tray(p: LiveSet, up: Node3D) -> Array:
	var n := Node3D.new()
	n.name = "Tray"
	up.add_child(n)
	var tin := LiveSet.worn(Color("55584c"), 0.45, 0.9, 0.5, 0.35, 0.0)
	var w := 0.245
	var d := 0.325
	p.box(Vector3(w, 0.006, d), Vector3(0, 0.012, 0), tin, n)
	for s: float in [-1.0, 1.0]:
		p.box(Vector3(0.005, 0.042, d), Vector3(s * w * 0.5, 0.030, 0), tin, n)
		p.rod(Vector3(s * w * 0.5, 0.051, -d * 0.5), Vector3(s * w * 0.5, 0.051, d * 0.5), 0.0038, tin, n)
		for t: float in [-1.0, 1.0]:
			p.rod(Vector3(s * (w * 0.5 - 0.018), 0.0, t * (d * 0.5 - 0.02)), Vector3(s * (w * 0.5 - 0.018), 0.012, t * (d * 0.5 - 0.02)), 0.007, tin, n)
	p.box(Vector3(w, 0.042, 0.005), Vector3(0, 0.030, -d * 0.5), tin, n)
	p.rod(Vector3(-w * 0.5, 0.051, -d * 0.5), Vector3(w * 0.5, 0.051, -d * 0.5), 0.0038, tin, n)
	var y := 0.016
	for i in 9:
		sheet(n, PAGE * (1.0 if i % 3 != 2 else 0.86), Vector3(0.012 * sin(i * 2.3), y, 0.010 * sin(i * 3.7) + 0.012), 4.0 * sin(i * 1.9), Color("d2cbb6").lerp(Color("b3a78c"), 0.5 + 0.5 * sin(i * 2.9)), i * 1.7)
		y += 0.0026
	return [n, y]


## The medic's bag: canvas, a flap with two straps over it, a red band, and the
## strap it hangs by. Its middle is at the origin, its flap towards +z.
## {node, strap: the loop over it, lying}
static func bag(p: LiveSet, up: Node3D) -> Dictionary:
	var n := Node3D.new()
	n.name = "Bag"
	up.add_child(n)
	var canvas := cloth(Color("7d7a62"), 2.4)
	var dark := cloth(Color("4a4638"), 2.0)
	var steel := LiveSet.worn(Color("8b8d8c"), 0.4, 0.6, 0.4, 0.6, 0.0, true)
	var half := Vector3(0.17, 0.125, 0.075)
	# (a soft box: what's in it pushes its sides out)
	var soft := func(u: float, v: float, grow: float) -> Vector3:
		var a := u * TAU
		var y := lerpf(-1.0, 1.0, v)
		var k := 1.0 / pow(pow(absf(cos(a)), 5.0) + pow(absf(sin(a)), 5.0), 0.2)
		var r := pow(maxf(1.0 - pow(absf(y), 6.0), 0.0), 0.2)
		return Vector3(cos(a) * k * r * half.x, y * half.y, sin(a) * k * r * half.z * (1.0 + 0.10 * (1.0 - y * y) + 0.03 * sin(a * 6.0 + y * 4.0))) * grow
	var body := MeshInstance3D.new()
	body.mesh = grid(40, 18, func(u: float, v: float) -> Vector3: return soft.call(u, v, 1.0), canvas, Rect2(0, 0, 1.4, 0.5))
	n.add_child(body)
	var flap := MeshInstance3D.new()
	flap.mesh = grid(20, 16, func(u: float, v: float) -> Vector3:
		var x := lerpf(-1.0, 1.0, u) * half.x * 1.03
		var a := v * 1.9
		var z := lerpf(-half.z * 0.9, half.z * 1.16, smoothstep(0.0, 0.55, v))
		var y := half.y * 1.05 - maxf(0.0, v - 0.45) * 0.21 + 0.006 * sin(a * 2.0)
		return Vector3(x, y - 0.012 * pow(absf(x) / half.x, 6.0), z + 0.004 * sin(x * 30.0) * v), canvas, Rect2(0.1, 0.1, 0.6, 0.4))
	n.add_child(flap)
	for s: float in [-1.0, 1.0]:
		var x := s * half.x * 0.52
		p.box(Vector3(0.026, 0.13, 0.005), Vector3(x, -0.005, half.z * 1.24), dark, n)
		p.lump([[Vector3(0.036, 0.005, 0.006), Vector3(x, -0.022, half.z * 1.30)], [Vector3(0.036, 0.005, 0.006), Vector3(x, 0.004, half.z * 1.30)],
			[Vector3(0.005, 0.030, 0.006), Vector3(x - 0.016, -0.009, half.z * 1.30)], [Vector3(0.005, 0.030, 0.006), Vector3(x + 0.016, -0.009, half.z * 1.30)]], steel, n)
	p.box(Vector3(half.x * 2.0 * 0.99, 0.034, 0.004), Vector3(0, 0.062, half.z * 1.215), cloth(Color("8e2f26"), 1.5), n)
	return {"node": n, "half": half, "cloth": dark}


## The strap of a bag through some points (its own mesh again and again, as he moves).
static func strap(n: MeshInstance3D, pts: PackedVector3Array, faces: PackedVector3Array, wide := 0.032) -> void:
	var m := n.mesh as ImmediateMesh
	m.clear_surfaces()
	m.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in pts.size() - 1:
		var q := []
		for k in [i, i + 1]:
			var way := (pts[mini(k + 1, pts.size() - 1)] - pts[maxi(k - 1, 0)]).normalized()
			var side := way.cross(faces[k]).normalized() * wide * 0.5
			q.append([pts[k] - side, faces[k], Vector2(0, k * 0.1)])
			q.append([pts[k] + side, faces[k], Vector2(0.06, k * 0.1)])
		for j: int in [0, 2, 1, 1, 2, 3]:
			m.surface_set_normal(q[j][1])
			m.surface_set_uv(q[j][2])
			m.surface_add_vertex(q[j][0])
	m.surface_end()


## A round cord through some points, the same way.
static func cord(n: MeshInstance3D, pts: PackedVector3Array, r := 0.0042, corners := 6) -> void:
	var m := n.mesh as ImmediateMesh
	m.clear_surfaces()
	m.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	var last := pts.size() - 1
	for i in last:
		var ends := []
		for j: int in [i, i + 1]:
			var way := (pts[mini(j + 1, last)] - pts[maxi(j - 1, 0)]).normalized()
			var side := way.cross(Vector3.UP if absf(way.y) < 0.95 else Vector3.RIGHT).normalized()
			ends.append([pts[j], side, side.cross(way)])
		for k in corners:
			var q := []
			for e: Array in ends:
				for c: int in [k, k + 1]:
					var out: Vector3 = (e[1] as Vector3) * cos(TAU * c / corners) + (e[2] as Vector3) * sin(TAU * c / corners)
					q.append([(e[0] as Vector3) + out * r, out])
			for j: int in [0, 1, 2, 1, 3, 2]:
				m.surface_set_normal(q[j][1])
				m.surface_add_vertex(q[j][0])
	m.surface_end()


## A greatcoat on a peg: it hangs by its collar at the origin, its back to -z,
## one half of its front buttoned over the other.
static func coat(up: Node3D, at: Vector3, deg: float, col: Color, long := 1.02, seed_v := 0.0) -> Node3D:
	var n := Node3D.new()
	n.name = "Coat"
	n.position = at
	n.rotation_degrees.y = deg
	up.add_child(n)
	var wool := cloth(col, 3.2)
	# round it (sin a over 0: its front) and so many metres down
	var on := func(a: float, down: float, off := 0.0) -> Vector3:
		var v := down / long
		var hung := smoothstep(0.015, 0.17, down)
		var wide := lerpf(0.052, 0.180, hung) * lerpf(1.0, 1.20, v) + off
		var thick := lerpf(0.034, 0.062, hung) * lerpf(1.0, 1.35, v) + off
		var fold := 1.0 + (0.16 * sin(a * 5.0 + seed_v + v * 1.4) + 0.09 * sin(a * 9.0 + seed_v * 2.0)) * smoothstep(0.12, 0.9, v)
		var y := -down - 0.10 * hung * pow(absf(cos(a)), 1.6) * (1.0 - smoothstep(0.17, 0.5, down)) + 0.012 * sin(a * 3.0 + seed_v) * v
		return Vector3(cos(a) * wide * lerpf(1.0, fold, 0.35), y, maxf(sin(a) * thick * fold, -0.045) + 0.055)
	var add := func(nu: int, nv: int, f: Callable, uv: Rect2) -> void:
		var m := MeshInstance3D.new()
		m.mesh = grid(nu, nv, f, wool, uv)
		n.add_child(m)
	add.call(56, 30, func(u: float, v: float) -> Vector3: return on.call(u * TAU, v * long), Rect2(0, 0, 1.0, 1.1))
	# the half that lies on top, and the flaps of two pockets
	add.call(12, 30, func(u: float, v: float) -> Vector3: return on.call(lerpf(1.80, 0.55, u), lerpf(0.05, long + 0.004, v), lerpf(0.007, -0.003, u)), Rect2(0.2, 0.3, -0.2, 1.05))
	for s: float in [-1.0, 1.0]:
		add.call(8, 3, func(u: float, v: float) -> Vector3: return on.call(PI * 0.5 - s * lerpf(0.42, 1.12, u), long * 0.56 + 0.075 * v + 0.01 * u, 0.010 + 0.003 * sin(v * PI)), Rect2(0.1, 0.1, 0.2, 0.08))
		add.call(18, 20, func(u: float, v: float) -> Vector3:
			var a := u * TAU
			# (round at the top, where it goes into the shoulder, and a cuff turned up at the other end)
			var r := lerpf(0.060, 0.046, v) * sqrt(maxf(1.0 - pow(1.0 - minf(v / 0.10, 1.0), 2.0), 0.0)) + (0.005 if v > 0.86 else 0.0)
			r *= 1.0 + 0.10 * sin(v * 17.0 + a * 2.0 + seed_v) * smoothstep(0.15, 0.6, v)
			var mid := Vector3(s * (0.150 + 0.052 * smoothstep(0.0, 0.4, v)), -0.115 - v * 0.62, 0.060 + 0.045 * v * v)
			return mid + Vector3(cos(a) * r, 0.0, sin(a) * r * 0.85), Rect2(0, 0, 0.35, 0.7))
	# its collar: up round the neck and turned down again
	add.call(26, 8, func(u: float, v: float) -> Vector3:
		var a := lerpf(PI * 0.5 + 0.30, PI * 2.5 - 0.30, u)
		var front := pow(maxf(sin(a), 0.0), 3.0)
		var out := 0.026 * smoothstep(0.35, 1.0, v) + 0.012 * front * v
		var y := lerpf(-0.03, 0.030, v / 0.4) if v < 0.4 else lerpf(0.030, -0.040 - 0.035 * front, (v - 0.4) / 0.6)
		return Vector3(cos(a) * (0.055 + out), y, maxf(sin(a) * (0.036 + out), -0.045) + 0.055), Rect2(0, 0, 0.4, 0.12))
	var horn := StandardMaterial3D.new()
	horn.albedo_color = Color("2b2219")
	horn.roughness = 0.4
	var button := CylinderMesh.new()
	button.top_radius = 0.0095
	button.bottom_radius = 0.0115
	button.height = 0.005
	button.radial_segments = 12
	button.rings = 1
	button.material = horn
	for i in 5:
		var m := MeshInstance3D.new()
		m.mesh = button
		var down := 0.15 + i * 0.125
		m.position = on.call(1.66, down, 0.0085)
		m.rotation.x = PI * 0.5
		n.add_child(m)
	return n
