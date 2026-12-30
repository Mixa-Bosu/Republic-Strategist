class_name CockpitFit
extends RefCounted
## What the Mixoo-1's cockpit is fitted with: the dash under the glass with
## its screens and hood, the pedestal with the throttles, a side console by
## each seat, the overhead panel, the nav and systems stations behind the
## seats, two yokes and the conduits along the roof. Every switch, dial and
## readout is on one sheet (assets/ship/hull/switchboard*, made by
## tools/switchboard.py): 2 x 1 metres of controls at true size.

const SHEET := "res://assets/ship/hull/switchboard"
const BOARD := "
shader_type spatial;
uniform sampler2D sheet : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D glow : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D bump : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec2 size = vec2(1.0, 0.5);   // metres
uniform vec2 from = vec2(0.0);        // where on the sheet it starts
uniform float power = 1.0;
void fragment() {
	vec2 uv = from + UV * size * vec2(0.5, 1.0);
	ALBEDO = texture(sheet, uv).rgb * 0.8;
	NORMAL_MAP = texture(bump, uv).rgb;
	NORMAL_MAP_DEPTH = 0.9;
	ROUGHNESS = 0.55;
	METALLIC = 0.15;
	SPECULAR = 0.4;
	// Every lamp has a habit of its own: most hold, some wink, a few flicker.
	vec2 cell = floor(uv * vec2(46.0, 23.0));
	float h = fract(sin(dot(cell, vec2(12.99, 78.23))) * 43758.55);
	float wink = h < 0.72 ? 1.0 : mix(0.12, 1.0, step(0.45, fract(TIME * (0.18 + h * 0.5) + h * 17.0)));
	EMISSION = texture(glow, uv).rgb * wink * power * 0.95;
}
"

static var _shader: Shader


static func steel() -> Material:
	return HullPaint.room(Color(0.115, 0.125, 0.15), 5.0, 0.58, 0.55)


static func trim() -> Material:
	return HullPaint.room(Color(0.24, 0.26, 0.30), 4.0, 0.5, 0.4)


static func rubber() -> Material:
	return Models.mat(Color(0.022, 0.023, 0.026), 0.0, 0.9)


## A board of controls: `at` its middle, `n` the way it faces, `up` the way its
## top edge points.
static func board(root: Node3D, at: Vector3, n: Vector3, up: Vector3, size: Vector2, from: Vector2, power := 1.0) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = size
	m.mesh = q
	n = n.normalized()
	up = (up - n * up.dot(n)).normalized()
	m.transform = Transform3D(Basis(up.cross(n), up, n), at + n * 0.004)
	if _shader == null:
		_shader = Shader.new()
		_shader.code = BOARD
	var sm := ShaderMaterial.new()
	sm.shader = _shader
	sm.set_shader_parameter("sheet", load(SHEET + ".png"))
	sm.set_shader_parameter("glow", load(SHEET + "_glow.png"))
	sm.set_shader_parameter("bump", load(SHEET + "_n.png"))
	sm.set_shader_parameter("size", size)
	sm.set_shader_parameter("from", from)
	sm.set_shader_parameter("power", power)
	m.material_override = sm
	root.add_child(m)
	return m


## A solid of one outline (z, y), `width` wide along x, its middle at x.
static func prism(root: Node3D, outline: Array, x: float, width: float, mat: Material, yaw := 0.0) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var h := width / 2.0
	var pts := PackedVector2Array(outline)
	if Geometry2D.is_polygon_clockwise(pts):
		pts.reverse()
	var tri := func(a: Vector3, b: Vector3, c: Vector3, n: Vector3) -> void:
		if (b - a).cross(c - a).dot(n) > 0.0:      # (the engine's front faces are clockwise)
			var t := b
			b = c
			c = t
		for v in [a, b, c]:
			st.set_normal(n)
			st.set_uv(Vector2.ZERO)
			st.add_vertex(v)
	for i in pts.size():
		var a := pts[i]
		var b := pts[(i + 1) % pts.size()]
		var d := (b - a).normalized()
		var n := Vector3(0, -d.x, d.y)              # (z, y) outline, counter-clockwise
		var p := [Vector3(-h, a.y, a.x), Vector3(h, a.y, a.x), Vector3(h, b.y, b.x), Vector3(-h, b.y, b.x)]
		tri.call(p[0], p[1], p[2], n)
		tri.call(p[0], p[2], p[3], n)
	var cap := Geometry2D.triangulate_polygon(pts)
	for s: float in [-1.0, 1.0]:
		for k in range(0, cap.size(), 3):
			tri.call(Vector3(h * s, pts[cap[k]].y, pts[cap[k]].x), Vector3(h * s, pts[cap[k + 1]].y, pts[cap[k + 1]].x), Vector3(h * s, pts[cap[k + 2]].y, pts[cap[k + 2]].x), Vector3(s, 0, 0))
	var m := MeshInstance3D.new()
	m.mesh = st.commit()
	m.material_override = mat
	m.position.x = x
	m.rotation.y = yaw
	root.add_child(m)
	return m


static func rod(root: Node3D, a: Vector3, b: Vector3, r: float, mat: Material) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var c := CapsuleMesh.new()
	c.radius = r
	c.height = a.distance_to(b) + r * 2.0
	c.radial_segments = 14
	c.rings = 4
	m.mesh = c
	var y := (b - a).normalized()
	var x := y.cross(Vector3.FORWARD if absf(y.z) < 0.9 else Vector3.RIGHT).normalized()
	m.transform = Transform3D(Basis(x, y, x.cross(y)), (a + b) / 2.0)
	m.material_override = mat
	root.add_child(m)
	return m


static func ball(root: Node3D, at: Vector3, r: float, mat: Material, squash := 1.0) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2.0
	s.radial_segments = 18
	s.rings = 9
	m.mesh = s
	m.scale.y = squash
	m.position = at
	m.material_override = mat
	root.add_child(m)
	return m


## A screen set into a panel: glass, and a frame that stands proud of it.
static func screen(root: Node3D, at: Vector3, n: Vector3, up: Vector3, size: Vector2, kind: int, col: Color, seed_: float) -> void:
	n = n.normalized()
	up = (up - n * up.dot(n)).normalized()
	var b := Basis(up.cross(n), up, n)
	var glass := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = size
	glass.mesh = q
	glass.transform = Transform3D(b, at + n * 0.014)
	glass.material_override = RoomScreens.screen_material(kind, col, seed_, size.x / size.y)
	root.add_child(glass)
	var f := trim()
	for e in [[Vector2(0, 1), Vector3(size.x + 0.05, 0.026, 0.034)], [Vector2(0, -1), Vector3(size.x + 0.05, 0.026, 0.034)], [Vector2(1, 0), Vector3(0.026, size.y, 0.034)], [Vector2(-1, 0), Vector3(0.026, size.y, 0.034)]]:
		var bar := MeshInstance3D.new()
		bar.mesh = ShipKit.box(e[1])
		bar.transform = Transform3D(b, at + b * Vector3(e[0].x * (size.x + 0.024) / 2.0, e[0].y * (size.y + 0.024) / 2.0, 0.012))
		bar.material_override = f
		root.add_child(bar)


static func fit(root: Node3D, info: Dictionary, half_w: float, front: float, roof: float, roof_from: float, pilot: Vector3, copilot: Vector3) -> void:
	var st := steel()
	var tr := trim()
	var rb := rubber()
	# ---- the dash: a knee panel, a lip to rest your hands on, the main panel
	# leaning back from it and a black hood over that.
	var w := half_w * 2.0 - 0.02
	prism(root, [Vector2(front, 0.0), Vector2(front + 0.70, 0.0), Vector2(front + 0.70, 0.10), Vector2(front + 0.78, 0.16), Vector2(front + 0.78, 0.56), Vector2(front + 1.0, 0.66), Vector2(front + 1.0, 0.72), Vector2(front + 0.68, 1.03), Vector2(front, 1.03)], 0.0, w, st)
	var n := Vector3(0, 0.32, 0.31).normalized()
	var up := Vector3(0, 0.31, -0.32).normalized()
	var mid := Vector3(0, 0.875, front + 0.84)
	board(root, mid, n, up, Vector2(w - 0.06, 0.40), Vector2(0.13, 0.02))
	prism(root, [Vector2(front + 0.12, 1.03), Vector2(front + 0.70, 1.03), Vector2(front + 0.86, 1.075), Vector2(front + 0.84, 1.105), Vector2(front + 0.62, 1.115), Vector2(front + 0.12, 1.06)], 0.0, w - 0.02, rb)
	rod(root, Vector3(-half_w + 0.05, 0.69, front + 1.0), Vector3(half_w - 0.05, 0.69, front + 1.0), 0.032, rb)
	board(root, Vector3(0, 0.36, front + 0.781), Vector3.BACK, Vector3.UP, Vector2(w - 0.1, 0.36), Vector2(0.4, 0.55), 0.35)
	for e in [[pilot.x, 3, Color("ffb347"), 0.56], [0.0, 1, Color("6fe39a"), 0.36], [copilot.x, 0, RoomDressing.BLUE, 0.56]]:
		screen(root, mid + Vector3(float(e[0]), 0, 0) + up * 0.02, n, up, Vector2(e[3], 0.30), int(e[1]), e[2], float(e[0]) * 3.1 + 7.0)
	RoomDressing._solid(info, Transform3D(Basis.IDENTITY, Vector3(0, 0, front + 0.5)), Vector3(half_w * 2.0, 0, 1.04), 0.8)
	# ---- yokes: a column out of the dash, a hub, and two horns with grips.
	for x: float in [pilot.x, copilot.x]:
		var hub := Vector3(x, 0.80, front + 1.24)
		rod(root, Vector3(x, 0.60, front + 0.80), hub, 0.026, tr)
		ball(root, hub, 0.055, tr, 0.8)
		for s: float in [-1.0, 1.0]:
			var elbow := hub + Vector3(s * 0.15, -0.02, 0.0)
			rod(root, hub, elbow, 0.017, tr)
			rod(root, elbow, elbow + Vector3(s * 0.035, 0.15, 0.03), 0.021, rb)
			ball(root, elbow + Vector3(s * 0.04, 0.18, 0.035), 0.012, ShipKit.metal(Color("a02c22"), 0.1, 0.35))
	# ---- the pedestal between the seats, out of the dash, with the throttles.
	var pz := pilot.z + 0.28
	var pw := 0.36
	prism(root, [Vector2(front + 0.78, 0.0), Vector2(pz, 0.0), Vector2(pz, 0.58), Vector2(pz - 0.12, 0.66), Vector2(front + 0.96, 0.74), Vector2(front + 0.78, 0.74)], 0.0, pw, st)
	var pa := Vector3(0, 0.66, pz - 0.12)
	var pb := Vector3(0, 0.74, front + 0.96)
	var pup := (pb - pa).normalized()
	board(root, (pa + pb) / 2.0, Vector3(0, -pup.z, pup.y), pup, Vector2(pw - 0.03, pa.distance_to(pb) - 0.02), Vector2(0.60, 0.0))
	RoomDressing._solid(info, Transform3D(Basis.IDENTITY, Vector3(0, 0, (pz + front + 0.78) / 2.0)), Vector3(pw + 0.02, 0, pz - front - 0.78), 0.8)
	var block := pa.lerp(pb, 0.42)
	prism(root, [Vector2(block.z - 0.13, block.y), Vector2(block.z + 0.13, block.y - 0.02), Vector2(block.z + 0.09, block.y + 0.05), Vector2(block.z, block.y + 0.075), Vector2(block.z - 0.09, block.y + 0.055)], 0.0, 0.27, rb)
	for k in 3:
		var foot := block + Vector3(-0.08 + k * 0.08, 0.05, 0.01)
		var tip := foot + Vector3(0, 0.15, -0.07 + k * 0.035)
		rod(root, foot, tip, 0.009, tr)
		rod(root, tip + Vector3(-0.022, 0, 0), tip + Vector3(0.022, 0, 0), 0.017, Models.mat(Color("a8321f") if k == 1 else Color("c9ced6"), 0.0, 0.45))
	# ---- a console by each seat, under the side glass.
	for s: float in [-1.0, 1.0]:
		var za := front + 0.98
		var zb := pilot.z + 0.85
		var inner := half_w - 0.44
		var m := prism(root, [Vector2(0.0, 0.0), Vector2(0.30, 0.0), Vector2(0.30, 0.08), Vector2(0.36, 0.12), Vector2(0.36, 0.62), Vector2(0.0, 0.74)], 0.0, zb - za, st, s * -PI / 2.0)
		m.position = Vector3(s * (half_w - 0.08), 0, (za + zb) / 2.0)
		var a := Vector3(s * (half_w - 0.08), 0.74, (za + zb) / 2.0)
		var b := Vector3(s * (half_w - 0.44), 0.62, (za + zb) / 2.0)
		var out := (a - b).normalized()
		board(root, (a + b) / 2.0, Vector3(-s * 0.12, 0.36, 0).normalized(), out, Vector2(zb - za - 0.05, 0.34), Vector2(0.05 if s < 0 else 0.42, 0.5))
		rod(root, Vector3(s * inner, 0.63, za + 0.03), Vector3(s * inner, 0.63, zb - 0.03), 0.02, rb)
		RoomDressing._solid(info, Transform3D(Basis.IDENTITY, Vector3(s * (half_w - 0.26), 0, (za + zb) / 2.0)), Vector3(0.4, 0, zb - za), 0.8)
	# ---- overhead: a panel hung from the roof's edge, tipped to the seats.
	var oc := Vector3(0, roof - 0.17, roof_from + 0.42)
	prism(root, [Vector2(oc.z - 0.38, roof), Vector2(oc.z + 0.42, roof), Vector2(oc.z + 0.40, roof - 0.05), Vector2(oc.z - 0.34, roof - 0.355), Vector2(oc.z - 0.40, roof - 0.33)], 0.0, 2.0, st)
	var o1 := Vector3(0, roof - 0.05, oc.z + 0.40)
	var o2 := Vector3(0, roof - 0.355, oc.z - 0.34)
	var od := (o2 - o1).normalized()
	board(root, (o1 + o2) / 2.0, Vector3(0, od.z, -od.y), -od, Vector2(1.94, o1.distance_to(o2) - 0.03), Vector2(0.02, 0.0))
	# ---- behind the seats: navigation to port, her systems to starboard.
	for s: float in [-1.0, 1.0]:
		var za := -0.2
		var zb := 1.4
		var d := prism(root, [Vector2(0.0, 0.0), Vector2(0.48, 0.0), Vector2(0.48, 0.09), Vector2(0.56, 0.14), Vector2(0.56, 0.74), Vector2(0.62, 0.79), Vector2(0.62, 0.84), Vector2(0.18, 1.04), Vector2(0.10, 1.16), Vector2(0.0, 1.16)], 0.0, zb - za, st, s * -PI / 2.0)
		d.position = Vector3(s * (half_w - 0.1), 0, (za + zb) / 2.0)
		var zc := (za + zb) / 2.0
		var a := Vector3(s * (half_w - 0.72), 0.84, zc)
		var b := Vector3(s * (half_w - 0.28), 1.04, zc)
		board(root, (a + b) / 2.0, Vector3(-s * 0.20, 0.44, 0), (b - a), Vector2(zb - za - 0.05, a.distance_to(b) - 0.02), Vector2(0.62 if s < 0 else 0.10, 0.02 if s < 0 else 0.5))
		var c := Vector3(s * (half_w - 0.20), 1.16, zc)
		board(root, (b + c) / 2.0, Vector3(-s * 0.12, 0.08, 0), (c - b), Vector2(zb - za - 0.05, b.distance_to(c) - 0.01), Vector2(0.3, 0.76))
		# below: service hatches, a vent and the cable runs behind them
		for k in 3:
			var hz := za + 0.27 + k * 0.53
			var hatch := MeshInstance3D.new()
			hatch.mesh = ShipKit.box(Vector3(0.022, 0.46, 0.46))
			hatch.position = Vector3(s * (half_w - 0.666), 0.44, hz)
			hatch.material_override = tr
			root.add_child(hatch)
			for v in 5:
				var slat := MeshInstance3D.new()
				slat.mesh = ShipKit.box(Vector3(0.05, 0.02, 0.3))
				slat.position = Vector3(s * (half_w - 0.672), 0.34 + v * 0.05, hz)
				slat.material_override = rb
				if k == 1:
					root.add_child(slat)
				else:
					slat.free()
			if k != 1:
				rod(root, Vector3(s * (half_w - 0.70), 0.50, hz - 0.07), Vector3(s * (half_w - 0.70), 0.50, hz + 0.07), 0.009, rb)
		rod(root, Vector3(s * (half_w - 0.735), 0.81, za + 0.03), Vector3(s * (half_w - 0.735), 0.81, zb - 0.03), 0.024, rb)
		RoomDressing._solid(info, Transform3D(Basis.IDENTITY, Vector3(s * (half_w - 0.4), 0, zc)), Vector3(0.66, 0, zb - za), 0.8)
		screen(root, Vector3(s * (half_w - 0.17), 1.58, zc), Vector3(-s, 0, 0), Vector3.UP, Vector2(1.2, 0.6), 1 if s < 0.0 else 4, Color("6fe39a") if s < 0.0 else RoomDressing.BLUE, 11.0 + s)
		RoomScreens.light_panel(root, 0.5, 0.7, Vector3(s * (half_w - 0.18), 1.5, 2.2), -s * PI / 2.0, 3.0 + s)
		# conduits along the roof's corner, with their clips
		for k in 3:
			var y := roof - 0.09 - k * 0.075
			var x := s * (half_w - 0.17 - (0.05 if k == 1 else 0.0))
			rod(root, Vector3(x, y, roof_from + 0.1), Vector3(x, y, 3.1), [0.032, 0.022, 0.027][k], [tr, Models.mat(Color("8a3a22"), 0.2, 0.55), rb][k])
		for k in 4:
			var cl := MeshInstance3D.new()
			cl.mesh = ShipKit.box(Vector3(0.14, 0.27, 0.05))
			cl.position = Vector3(s * (half_w - 0.14), roof - 0.16, roof_from + 0.5 + k * 1.15)
			cl.material_override = st
			root.add_child(cl)
		# a grab rail by the glass
		var ga := Vector3(s * (half_w - 0.2), 1.25, roof_from + 0.12)
		rod(root, ga, ga + Vector3(0, 0.55, 0), 0.016, tr)
