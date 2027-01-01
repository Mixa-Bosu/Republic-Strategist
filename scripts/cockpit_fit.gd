class_name CockpitFit
extends RefCounted
## What the Mixoo-1's cockpit is fitted with: the dash under the glass with
## its screens and hood, the pedestal with the throttles, a side console by
## each seat, the overhead panel, the nav and systems stations behind the
## seats, two yokes and the conduits along the roof. Every switch, dial and
## readout is on one sheet (assets/ship/hull/switchboard*, made by
## tools/switchboard.py): 2 x 1 metres of controls at true size.

const SHEET := "res://assets/ship/hull/switchboard"
const YOKE := Vector3(0, 0.80, 1.24)        # a yoke's hub, from the foot of the ship's nose, when somebody flies from there
const YOKE_ALONG := Vector3(0, 0.4138, 0.9104)     # the way its column comes out of the dash
const YOKE_IN := 0.215                      # and how far it goes back in, so the seat can turn round behind it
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


## A pipe bent through these points.
static func pipe(root: Node3D, through: Array, r: float, mat: Material) -> MeshInstance3D:
	var c := Curve3D.new()
	c.bake_interval = 0.008
	for i in through.size():
		var lead: Vector3 = (through[mini(i + 1, through.size() - 1)] - through[maxi(i - 1, 0)]) / 6.0
		c.add_point(through[i], -lead, lead)
	var at := c.get_baked_points()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var x := Vector3.RIGHT
	for i in at.size():
		var y := (at[mini(i + 1, at.size() - 1)] - at[maxi(i - 1, 0)]).normalized()
		x = (x - y * x.dot(y)).normalized() if absf(x.dot(y)) < 0.99 else y.cross(Vector3.FORWARD).normalized()
		for j in 15:
			var out := x.rotated(y, -TAU * (j % 14) / 14.0)
			st.set_normal(out)
			st.set_uv(Vector2(j / 14.0, i * 0.1))
			st.add_vertex(at[i] + out * r)
	for i in at.size() - 1:
		for j in 14:
			var p := i * 15 + j
			for v in [p, p + 1, p + 15, p + 15, p + 1, p + 16]:
				st.add_index(v)
	var m := MeshInstance3D.new()
	m.mesh = st.commit()
	m.material_override = mat
	root.add_child(m)
	return m


## A yoke: a column out of its socket in the dash, the hub, and two horns with
## grips. `push` slides it, and right in the hub lies in the socket.
static func yoke(root: Node3D, at: Vector3) -> Node3D:
	var tr := trim()
	var rb := rubber()
	var grip := Models.mat(Color(0.05, 0.053, 0.06), 0.0, 0.72)
	var along := Basis(Quaternion(Vector3.UP, YOKE_ALONG))
	var socket := MessHall._turned("yoke_socket", [[0.078, -0.33], [0.078, -0.010], [0.0745, -0.003], [0.070, 0.0], [0.0635, 0.0], [0.0615, -0.002], [0.0615, -0.016], [0.0605, -0.0185], [0.027, -0.0185], [0.027, -0.06]], tr, 40)
	socket.transform = Transform3D(along, at - YOKE_ALONG * (YOKE_IN + 0.018))
	root.add_child(socket)
	var it := Node3D.new()
	it.name = "Yoke"
	it.position = at
	it.set_meta("out", at)
	root.add_child(it)
	rod(it, -YOKE_ALONG * 0.50, Vector3.ZERO, 0.0255, tr)
	var hub := MessHall._turned("yoke_hub", [[0.0, -0.036], [0.030, -0.034], [0.050, -0.022], [0.058, -0.004], [0.058, 0.014], [0.053, 0.023], [0.046, 0.025], [0.043, 0.019], [0.0, 0.019]], tr, 32)
	hub.transform.basis = along
	it.add_child(hub)
	var plate := MessHall._turned("yoke_plate", [[0.042, 0.016], [0.042, 0.021], [0.038, 0.024], [0.016, 0.024], [0.013, 0.021], [0.0, 0.021]], rb, 32)
	plate.transform.basis = along
	it.add_child(plate)
	for s: float in [-1.0, 1.0]:
		var elbow := Vector3(s * 0.15, -0.02, 0.0)
		var up := Vector3(s * 0.035, 0.15, 0.03).normalized()
		pipe(it, [Vector3(s * 0.03, 0, 0), Vector3(s * 0.085, -0.014, 0), Vector3(s * 0.135, -0.030, -0.002), elbow + up * 0.012], 0.0145, tr)
		var lies := Basis(Quaternion(Vector3.UP, up))
		var g := MessHall._turned("yoke_grip", [[0.0, -0.002], [0.019, 0.0], [0.0215, 0.006], [0.019, 0.016], [0.0205, 0.034], [0.0185, 0.048], [0.0212, 0.064], [0.019, 0.080],
			[0.0215, 0.096], [0.0192, 0.112], [0.0218, 0.130], [0.0225, 0.146], [0.0255, 0.156], [0.0258, 0.166], [0.022, 0.174], [0.0, 0.177]], grip)
		g.transform = Transform3D(lies, elbow)
		it.add_child(g)
		var ring := MessHall._turned("yoke_ring", [[0.021, 0.0], [0.0236, 0.001], [0.0236, 0.006], [0.021, 0.007]], tr)
		ring.transform = Transform3D(lies, elbow + up * 0.147)
		it.add_child(ring)
		# under your thumb, and under your finger
		var key := MessHall._turned("yoke_key", [[0.0105, -0.004], [0.0105, 0.003], [0.0075, 0.004], [0.0075, 0.007], [0.0055, 0.0085], [0.0, 0.009]], Models.mat(Color("8e2a20"), 0.1, 0.45))
		key.transform = Transform3D(Basis(Quaternion(Vector3.UP, (up + Vector3(-s * 0.15, 0, 0.55)).normalized())), elbow + up * 0.168 + Vector3(-s * 0.003, 0, 0.010))
		it.add_child(key)
		pipe(it, [elbow + up * 0.142 + Vector3(0, 0, -0.018), elbow + up * 0.130 + Vector3(0, 0, -0.032), elbow + up * 0.108 + Vector3(0, 0, -0.030)], 0.0045, tr)
	return it


## How far a yoke is out: 0 right in, 1 where a man has it in his hands.
static func push(it: Node3D, k: float) -> void:
	it.position = (it.get_meta("out") as Vector3) - YOKE_ALONG * YOKE_IN * (1.0 - clampf(k, 0.0, 1.0))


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
	# (the lip's padding leaves room for the yokes)
	for e in [[-half_w + 0.05, pilot.x - 0.33], [pilot.x + 0.33, copilot.x - 0.33], [copilot.x + 0.33, half_w - 0.05]]:
		rod(root, Vector3(e[0], 0.69, front + 1.0), Vector3(e[1], 0.69, front + 1.0), 0.032, rb)
		for x: float in e:
			ball(root, Vector3(x, 0.69, front + 1.0), 0.032, rb)
	board(root, Vector3(0, 0.36, front + 0.781), Vector3.BACK, Vector3.UP, Vector2(w - 0.1, 0.36), Vector2(0.4, 0.55), 0.35)
	for e in [[pilot.x, 3, Color("ffb347"), 0.56], [0.0, 1, Color("6fe39a"), 0.36], [copilot.x, 0, RoomDressing.BLUE, 0.56]]:
		screen(root, mid + Vector3(float(e[0]), 0, 0) + up * 0.02, n, up, Vector2(e[3], 0.30), int(e[1]), e[2], float(e[0]) * 3.1 + 7.0)
	RoomDressing._solid(info, Transform3D(Basis.IDENTITY, Vector3(0, 0, front + 0.5)), Vector3(half_w * 2.0, 0, 1.04), 0.8)
	info.yokes = [pilot, copilot].map(func(p: Vector3): return yoke(root, Vector3(p.x, 0, front) + YOKE))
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
	prism(root, [Vector2(block.z - 0.13, block.y), Vector2(block.z + 0.13, block.y - 0.02), Vector2(block.z + 0.09, block.y + 0.05), Vector2(block.z, block.y + 0.075), Vector2(block.z - 0.09, block.y + 0.055)], 0.0, 0.27, tr)
	for k in 3:
		# (each in its slot)
		prism(root, [Vector2(block.z - 0.076, block.y + 0.03), Vector2(block.z + 0.076, block.y + 0.03), Vector2(block.z + 0.076, block.y + 0.0555), Vector2(block.z, block.y + 0.0766), Vector2(block.z - 0.076, block.y + 0.0597)], -0.08 + k * 0.08, 0.021, rb)
		var foot := block + Vector3(-0.08 + k * 0.08, 0.05, 0.01)
		var tip := foot + Vector3(0, 0.15, -0.07 + k * 0.035)
		rod(root, foot, tip, 0.008, tr)
		var knob := MessHall._turned("throttle", [[0.0, -0.034], [0.009, -0.034], [0.0125, -0.031], [0.0125, -0.027], [0.0155, -0.026], [0.0165, -0.022], [0.0165, -0.010], [0.0148, -0.008], [0.0148, -0.004], [0.0165, -0.002],
			[0.0165, 0.002], [0.0148, 0.004], [0.0148, 0.008], [0.0165, 0.010], [0.0165, 0.022], [0.0155, 0.026], [0.0125, 0.027], [0.0125, 0.031], [0.009, 0.034], [0.0, 0.034]], Models.mat(Color("8c2f20") if k == 1 else Color("8d949d"), 0.1, 0.5))
		knob.transform = Transform3D(Basis(Vector3.BACK, PI / 2.0), tip)
		root.add_child(knob)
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
