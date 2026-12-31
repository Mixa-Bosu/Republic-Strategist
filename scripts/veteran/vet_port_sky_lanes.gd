class_name VetPortSkyLanes
extends Node3D
## The traffic over Chaleydonia. Near: some twenty ships that cross low over
## the street (z -61), the square (z -110) and the port's gate (z -29), where no
## tower stands (VetPortTown.CROSSING), and a few haulers high over all of it.
## Far: sixty more as one mesh, and beyond those only their lamps.
##
##   var sky := VetPortSkyLanes.new(); place.add_child(sky); sky.tick(delta)
##   sky.ships      the near ones: each a Node3D that moves (front +z), with
##                  get_meta("kind") = "speeder", "van" or "hauler", and
##                  get_meta("speed") in metres a second. visible = it's there.
##
## All in one lane are equally fast, so nobody drives into anybody.

## from, to, how fast, and what flies in it at which part of the way
const LANES := [
	[Vector3(-138, 16.5, -59.4), Vector3(138, 14.6, -59.4), 15.0, [["speeder", 0.02], ["van", 0.27], ["speeder", 0.44], ["speeder", 0.78]]],
	[Vector3(138, 20.0, -63.0), Vector3(-138, 21.5, -63.0), 11.0, [["hauler", 0.10], ["speeder", 0.38], ["van", 0.66], ["van", 0.90]]],
	[Vector3(134, 16.0, -112.6), Vector3(-138, 18.5, -108.8), 12.0, [["van", 0.05], ["speeder", 0.30], ["speeder", 0.37], ["hauler", 0.72]]],
	[Vector3(-138, 24.0, -108.4), Vector3(134, 22.5, -112.0), 17.0, [["speeder", 0.20], ["van", 0.52], ["speeder", 0.86]]],
	[Vector3(-138, 18.0, -26.4), Vector3(138, 20.5, -26.4), 13.0, [["van", 0.12], ["speeder", 0.55], ["speeder", 0.81]]],
	[Vector3(138, 25.0, -31.0), Vector3(-138, 24.0, -31.0), 9.0, [["hauler", 0.33], ["van", 0.70]]]]
const LOOKS := {"speeder": ["fly_car", "fly_car_b", "speeder_e", "fly_car", "speeder_b"], "van": ["fly_truck"], "hauler": ["fly_bus"]}
const SEES := 118.0              # from here on they're only their lamps

## The far lanes: from, to, how many ships, how big. The first four go through the same gaps, higher up.
## (Each of them clear of every tower and of the mast: ztest/ways.tscn.)
const FAR := [
	[Vector3(-150, 34, -59.8), Vector3(150, 33, -59.8), 5, 1.1], [Vector3(150, 40, -62.0), Vector3(-150, 42, -62.0), 5, 1.35],
	[Vector3(130, 33, -113), Vector3(-150, 36, -109), 5, 1.2], [Vector3(-150, 43, -109), Vector3(130, 41, -113), 5, 1.35],
	[Vector3(-21, 90, 137), Vector3(-4, 77, -226), 7, 1.3], [Vector3(18, 90, -234), Vector3(-15, 97, 132), 7, 1.5],
	[Vector3(-148, 88, -83), Vector3(147, 115, -45), 7, 2.1], [Vector3(150, 124, -50), Vector3(-150, 118, -34), 7, 2.5],
	[Vector3(-17, 125, 142), Vector3(5, 101, -244), 8, 2.4], [Vector3(124, 58, -114), Vector3(0, 47, -114), 5, 1.8]]

const HULL := "shader_type spatial;
render_mode cull_back, unshaded, shadows_disabled, fog_disabled;
varying vec3 c; varying vec2 k; varying float far;
void vertex() {
	float run_ = fract(INSTANCE_CUSTOM.x + TIME * INSTANCE_CUSTOM.y);
	VERTEX *= smoothstep(0.0, 0.04, run_) * smoothstep(1.0, 0.96, run_);
	VERTEX.z += (run_ - 0.5) * INSTANCE_CUSTOM.w;
	vec3 n = normalize(mat3(MODEL_MATRIX) * NORMAL);
	// (no lamp reaches them: blue from the sky on top, and what the streets give off from below)
	vec3 lit = mix(vec3(0.20, 0.34, 0.56), vec3(0.46, 0.72, 1.12), 0.5 + 0.5 * n.y) + vec3(0.62, 0.40, 0.22) * max(-n.y, 0.0) * 0.55 + 0.16 * abs(n.x);
	c = COLOR.rgb * 0.62 * lit * mix(vec3(0.7, 0.85, 1.05), vec3(1.25, 1.0, 0.8), INSTANCE_CUSTOM.z); k = UV2;
	if (UV2.x > 0.3) c = COLOR.rgb * UV2.x * 2.0;
	far = clamp((-(MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).z - 30.0) / 260.0, 0.0, 1.0);
}
void fragment() { ALBEDO = mix(c, vec3(0.010, 0.032, 0.075), far * (k.x > 0.3 ? 0.25 : 0.75)); }"

class Ship:
	var node: Node3D
	var from: Vector3
	var way: Vector3
	var long := 0.0
	var at := 0.0
	var speed := 12.0
	var lamps: Array = []        # [where on it, size]
	var bob := 0.0

var ships: Array = []
var _all: Array[Ship] = []
var _lamps: MultiMesh
var _t := 0.0


func _init() -> void:
	name = "SkyLanes"
	var many := 0
	var i := 0
	for l: Array in LANES:
		for e: Array in l[3]:
			_all.append(_ship(l[0], l[1], l[2], e[0], e[1], i))
			many += _all[-1].lamps.size()
			i += 1
	# their lamps, all of them in one draw
	_lamps = MultiMesh.new()
	_lamps.transform_format = MultiMesh.TRANSFORM_3D
	_lamps.use_custom_data = true
	_lamps.mesh = CineKit.quad()
	_lamps.instance_count = many
	var n := 0
	for s in _all:
		for e: Array in s.lamps:
			var c := (e[2] as Color).srgb_to_linear()
			_lamps.set_instance_custom_data(n, Color(c.r, c.g, c.b, e[1]))
			n += 1
	var mi := MultiMeshInstance3D.new()
	mi.name = "Lamps"
	mi.multimesh = _lamps
	mi.custom_aabb = AABB(Vector3(-150, 0, -130), Vector3(300, 60, 130))
	mi.material_override = CineKit.shader_mat(VetPortKit.GLOWS)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	_far()
	VetPortKit.traffic(self, [[Vector3(-300, 86, -210), Vector3(300, 96, -180), 16], [Vector3(300, 70, 60), Vector3(-300, 78, 40), 14]])
	tick(0.0)


func _ship(from: Vector3, to: Vector3, speed: float, kind: String, part: float, i: int) -> Ship:
	var s := Ship.new()
	s.from = from
	s.long = from.distance_to(to)
	s.way = (to - from) / s.long
	s.speed = speed
	s.at = part * s.long
	s.bob = i * 1.7
	s.node = Node3D.new()
	s.node.name = kind.capitalize() + str(i)
	s.node.set_meta("kind", kind)
	s.node.set_meta("speed", speed)
	add_child(s.node)
	var called: String = LOOKS[kind][i % (LOOKS[kind] as Array).size()]
	var size := VetProps.size_of(called)
	var body := VetProps.put(s.node, called, Vector3(0, 0.0 if called.begins_with("fly_") else -size.y / 2.0, 0))
	for g: GeometryInstance3D in body.find_children("*", "GeometryInstance3D", true, false) + ([body] if body is GeometryInstance3D else []):
		g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		g.lod_bias = 0.8
	# two white before, two red behind, and one under it that says it's there
	var x := size.x * 0.32
	var z := size.z * 0.5
	for e in [-1.0, 1.0]:
		s.lamps.append([Vector3(e * x, -size.y * 0.08, z + 0.05), 1.5 if kind == "speeder" else 2.1, Color("ffe6bc")])
		s.lamps.append([Vector3(e * x, 0.0, -z - 0.05), 1.0 if kind == "speeder" else 1.4, Color("ff5a30")])
	s.lamps.append([Vector3(0, -size.y * 0.5 - 0.1, 0), 1.1 if kind == "speeder" else 1.6, Color("7fd0ff") if i % 3 else Color("ffb050")])
	s.node.basis = Basis.looking_at(-s.way)
	ships.append(s.node)
	return s


## A small ship far off: a hull that tapers, two pods on stubs, a row of lit
## windows, the glow of its engines, two lamps under it.
static func _hull() -> ArrayMesh:
	var p := VetPortPile.new()
	var skin := VetPortKit.paint("4a5668", 0.6, 0.2)
	var ring := func(z: float, w: float, h: float, y: float) -> PackedVector3Array:
		var o := PackedVector3Array()
		for k in 8:
			var a := TAU * (k + 0.5) / 8.0
			o.append(Vector3(cos(a) * w, y + sin(a) * h, z))
		return o
	p.loft([ring.call(-2.3, 0.5, 0.34, 0.1), ring.call(-1.7, 0.85, 0.52, 0.1), ring.call(0.6, 0.9, 0.55, 0.05), ring.call(1.7, 0.66, 0.4, -0.04), ring.call(2.5, 0.22, 0.14, -0.14)], skin, true, false, 3)
	for e in [-1.0, 1.0]:
		p.box(Vector3(0.8, 0.09, 0.8), Vector3(e * 1.15, 0.0, -0.9), VetPortKit.paint("3a4454"), Vector3(0, 0, -e * 9.0), 0.0)
		p.loft([ring.call(-2.0, 0.16, 0.16, 0.0), ring.call(-1.2, 0.27, 0.25, 0.0), ring.call(0.5, 0.14, 0.13, 0.0)].map(func(r: PackedVector3Array) -> PackedVector3Array: return Transform3D(Basis.IDENTITY, Vector3(e * 1.62, -0.06, 0)) * r), skin, true, false, 3)
		p.box(Vector3(0.22, 0.2, 0.05), Vector3(e * 1.62, -0.06, -2.02), VetPortKit.paint("ff8a4a", 0.4, 0, 1.3), Vector3.ZERO, 0.0)
		p.box(Vector3(0.02, 0.13, 1.5), Vector3(e * 0.885, 0.2, -0.3), VetPortKit.paint("ffcf92", 0.4, 0, 0.8), Vector3.ZERO, 0.0)
	p.box(Vector3(0.7, 0.3, 0.05), Vector3(0, 0.1, -2.32), VetPortKit.paint("ff7a40", 0.4, 0, 1.2), Vector3.ZERO, 0.0)
	p.box(Vector3(0.16, 0.05, 0.3), Vector3(0, -0.52, 0.5), VetPortKit.paint("bfe6ff", 0.4, 0, 1.4), Vector3.ZERO, 0.0)
	return p.mesh()


func _far() -> void:
	var many := 0
	for l: Array in FAR:
		many += int(l[2])
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.use_colors = true                # (without colours of their own the paint of the mesh comes out black)
	mm.mesh = _hull()
	mm.instance_count = many
	# (each its own lamps: two white before, a red one behind, along the lane as it goes)
	var on := MultiMesh.new()
	on.transform_format = MultiMesh.TRANSFORM_3D
	on.use_custom_data = true
	on.mesh = CineKit.quad()
	on.instance_count = many * 3
	var rng := RandomNumberGenerator.new()
	rng.seed = 41
	var i := 0
	for l: Array in FAR:
		var way: Vector3 = l[1] - l[0]
		var fast := rng.randf_range(13.0, 19.0)
		for k in int(l[2]):
			var size: float = float(l[3]) * rng.randf_range(0.85, 1.2)
			# (not on a string: each flies a little beside and above the one before)
			var off := (Vector3(0, rng.randf_range(-1.5, 1.5), 0) + way.normalized().cross(Vector3.UP) * rng.randf_range(-1.0, 1.0) * float(l[4] if l.size() > 4 else 0.7)) * float(l[3])
			mm.set_instance_transform(i, Transform3D(Basis.looking_at(-way.normalized()).scaled_local(Vector3(size * rng.randf_range(0.75, 1.1), size * 0.85, size * rng.randf_range(1.05, 1.9))), ((l[0] as Vector3) + l[1]) * 0.5 + off))
			# (as many places as there are ships in the lane, each a bit out of its own: none in another)
			var b := mm.get_instance_transform(i).basis.z.length()
			mm.set_instance_color(i, Color.WHITE)
			var runs := (k + rng.randf_range(0.0, 0.5)) / float(l[2])
			mm.set_instance_custom_data(i, Color(runs, fast / way.length(), rng.randf(), way.length() / b))
			var at := mm.get_instance_transform(i)
			for e: Array in [[Vector3(0.34, -0.1, 2.1), 0.0, 0.62], [Vector3(-0.34, -0.1, 2.1), 0.0, 0.62], [Vector3(0, 0.1, -2.4), 1.0, 0.7]]:
				var n := i * 3 + (0 if (e[0] as Vector3).x > 0.0 else (1 if e[1] == 0.0 else 2))
				on.set_instance_transform(n, Transform3D(Basis(at.basis.x.normalized(), Vector3.UP, way), at * Vector3((e[0] as Vector3).x, (e[0] as Vector3).y, 0)))
				on.set_instance_custom_data(n, Color(runs + (e[0] as Vector3).z * b / way.length(), fast / way.length(), e[1], e[2]))
			i += 1
	var mi := MultiMeshInstance3D.new()
	mi.name = "Far ships"
	mi.multimesh = mm
	mi.custom_aabb = AABB(Vector3(-320, 0, -340), Vector3(640, 150, 560))
	mi.material_override = CineKit.shader_mat(HULL)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	var lit := MultiMeshInstance3D.new()
	lit.name = "Far lamps"
	lit.multimesh = on
	lit.custom_aabb = mi.custom_aabb
	lit.material_override = CineKit.shader_mat(VetPortKit.TRAFFIC)
	lit.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(lit)


func tick(delta: float) -> void:
	_t += delta
	var eye := Vector3(0, 2, -60)
	if is_inside_tree() and get_viewport().get_camera_3d() != null:
		eye = to_local(get_viewport().get_camera_3d().global_position)
	var n := 0
	for s in _all:
		s.at = fposmod(s.at + s.speed * delta, s.long)
		var k := clampf(minf(s.at, s.long - s.at) / 26.0, 0.02, 1.0)      # (out of the haze, and into it)
		var here := s.from + s.way * s.at + Vector3(0, 0.12 * sin(_t * 0.9 + s.bob) + 0.05 * sin(_t * 2.1 + s.bob), 0)
		s.node.transform = Transform3D(Basis.looking_at(-s.way).rotated(s.way, 0.025 * sin(_t * 0.7 + s.bob)).scaled(Vector3.ONE * k), here)
		var there := here.distance_to(eye) < SEES
		if s.node.visible != there:
			s.node.visible = there
		for e: Array in s.lamps:
			_lamps.set_instance_transform(n, Transform3D(Basis.IDENTITY, s.node.transform * (e[0] as Vector3)))
			n += 1
