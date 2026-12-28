class_name ColdRennShip
extends RefCounted
## The bridge of General Renn's own ship (story/cold/bridge), dead: the same
## near-black blue steel and thin lamp lines as in his prison, and all of them
## out. Two red emergency lamps breathe over the doors, a broken board spits
## sparks, and the stars go slowly round in the window behind the only chair.
##
##   var s := ColdRennShip.new(place)      builds it, x to the right as you come in, his chair before the window at -z
##   s.tick(dt)                            the stars, the lamps, the sparks

const HALF := 2.55               # from the middle to a side wall
const DOOR := 3.05               # the wall with the door in it
const GLASS := -2.75             # the window
const HIGH := 2.55
const CHAIR := Vector3(0, 0, -0.62)
const SEAT := 0.415              # the top of it
const TURNS := 0.017             # radians a second she goes round
const RED := Color("ff2a18")

const SKY := "
shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled, fog_disabled, depth_draw_never;
// Stars, and the dark side of Umbara with a violet seam of light along its edge.
uniform vec3 at = vec3(0.0, 0.0, -1.0);
uniform vec3 sun = vec3(1.0, 0.0, 0.0);
uniform float wide = 0.62;
varying vec3 d;
void vertex() { d = VERTEX; }
float h(vec3 p) { p = fract(p * vec3(443.897, 441.423, 437.195)); p += dot(p, p.yzx + 19.19); return fract((p.x + p.y) * p.z); }
float n3(vec3 p) {
	vec3 i = floor(p); vec3 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h(i), h(i + vec3(1,0,0)), f.x), mix(h(i + vec3(0,1,0)), h(i + vec3(1,1,0)), f.x), f.y),
		mix(mix(h(i + vec3(0,0,1)), h(i + vec3(1,0,1)), f.x), mix(h(i + vec3(0,1,1)), h(i + vec3(1,1,1)), f.x), f.y), f.z);
}
vec3 stars(vec3 v, float size, float many, float bright) {
	vec3 p = v * size;
	vec3 c = floor(p);
	float r = h(c);
	vec3 o = vec3(h(c + 3.1), h(c + 7.7), h(c + 13.3)) * 0.6 + 0.2;
	float dist = length(cross(normalize(c + o), v)) * size;
	float s = step(1.0 - many, r) * smoothstep(0.16, 0.0, dist) * (0.35 + 0.65 * h(c + 21.0));
	return mix(vec3(0.72, 0.82, 1.0), vec3(1.0, 0.88, 0.74), step(0.72, h(c + 5.0))) * s * bright;
}
void fragment() {
	vec3 v = normalize(d);
	vec3 c = vec3(0.006, 0.008, 0.016) + vec3(0.030, 0.022, 0.055) * pow(n3(v * 3.0 + 4.0), 3.0) * 1.6;
	c += stars(v, 46.0, 0.10, 2.6) + stars(v, 90.0, 0.13, 1.3) + stars(v, 21.0, 0.05, 4.0);
	float a = acos(clamp(dot(v, normalize(at)), -1.0, 1.0));
	vec3 side = normalize(v - at * dot(v, at));
	float day = dot(side, normalize(sun - at * dot(sun, at)));
	float over = a - wide;
	float px = fwidth(a) + 0.0015;
	float disc = smoothstep(px, -px, over);
	float k = clamp(a / wide, 0.0, 1.0);
	float up = sqrt(max(1.0 - k * k, 0.0));
	vec3 nn = normalize(side * k - at * up);
	float lit = clamp(dot(nn, normalize(sun)) * 1.15 + 0.12, 0.0, 1.0);
	float cl = n3(nn * vec3(5.0, 15.0, 5.0)) * 0.6 + n3(nn * vec3(11.0, 36.0, 11.0) + 9.0) * 0.4;
	vec3 land = mix(vec3(0.010, 0.009, 0.020), vec3(0.060, 0.045, 0.105), smoothstep(0.35, 0.75, cl));
	land += vec3(0.33, 0.27, 0.62) * lit * (0.22 + 0.9 * smoothstep(0.4, 0.8, cl));
	land += vec3(0.05, 0.42, 0.44) * smoothstep(0.80, 0.93, n3(nn * 26.0)) * (1.0 - lit) * 0.35;
	float air = exp(-max(over, 0.0) * 26.0) * (1.0 - disc) + disc * pow(k, 9.0) * 0.75;
	c = mix(c, land, disc);
	c += mix(vec3(0.16, 0.10, 0.42), vec3(0.42, 0.62, 1.0), smoothstep(-0.1, 0.9, day)) * air * (0.16 + 1.25 * smoothstep(-0.35, 1.0, day));
	ALBEDO = c;
}
"

var p: LiveSet
var steel := ColdRooms.Steel.new()
var sky: MeshInstance3D
var sun: SpotLight3D
var red: Array[OmniLight3D] = []
var flash: OmniLight3D
var t := 0.0
var _glow: Array[ShaderMaterial] = []        # the red strips
var _dead: ShaderMaterial                    # the white ones
var _dying: ShaderMaterial                   # one of them hasn't quite given up
var _screen: ShaderMaterial
var _jets: Array = []                        # the broken board: [particles, when it goes off next]
var _spit := 0.0
var _axis := Vector3(0.34, 0.90, 0.27).normalized()
var _rng := RandomNumberGenerator.new()


func _init(place: LiveSet) -> void:
	p = place
	_rng.seed = 41
	for s in [-1.0, 1.0]:
		steel.line(Vector3(s * 1.86, 2.44, DOOR - 0.2), Vector3(s * 1.86, 2.44, -1.6), 0.55, 0.02)
	steel.line(Vector3(-0.62, 2.32, DOOR - 0.06), Vector3(0.62, 2.32, DOOR - 0.06), 1.5, 0.03)
	steel.line(Vector3(-2.46, 0.24, 1.2), Vector3(-2.46, 0.24, -1.2), 1.0, 0.02)
	steel.line(Vector3(2.46, 0.24, 1.2), Vector3(2.46, 0.24, -1.2), 1.0, 0.02)
	_dead = ColdRooms.pane(ColdRooms.COLD, 0.035)
	_dying = ColdRooms.pane(ColdRooms.COLD, 0.05)
	_hull()
	_window()
	_desks()
	_chair()
	_his_desk()
	_door()
	_lamps()
	_sky()


## A box, its middle at `at`.
func _b(size: Vector3, at: Vector3, kind := "wall", rot := Vector3.ZERO) -> MeshInstance3D:
	return VetKit.box(p, size, at, steel.mat(kind), rot)


func _strip(size: Vector3, at: Vector3, mat: Material, rot := Vector3.ZERO) -> MeshInstance3D:
	return ColdRooms.quiet(VetKit.box(p, size, at, mat, rot)) as MeshInstance3D


func _red_strip(size: Vector3, at: Vector3, power := 3.0) -> void:
	var m := ColdRooms.pane(RED, power)
	m.set_meta("power", power)
	_glow.append(m)
	_strip(size, at, m)


## Floor, walls that lean in over your head, ribs, the ceiling with its two dead lines of light.
func _hull() -> void:
	var long := DOOR - GLASS
	var mid := (DOOR + GLASS) * 0.5
	_b(Vector3(HALF * 2 + 0.4, 0.1, long + 0.6), Vector3(0, -0.05, mid), "floor")
	# a runner up to his chair, a finger's breadth higher than the rest
	_b(Vector3(1.5, 0.024, 3.0), Vector3(0, 0.012, 1.45), "desk")
	for s in [-1.0, 1.0]:
		_strip(Vector3(0.012, 0.006, 3.0), Vector3(s * 0.77, 0.022, 1.45), _dead)
	_b(Vector3(3.8, 0.1, long + 0.6), Vector3(0, HIGH + 0.05, mid), "dark")
	for s: float in [-1.0, 1.0]:
		_b(Vector3(0.12, 1.32, long), Vector3(s * (HALF + 0.06), 0.66, mid), "wall")
		# (the upper half leans in)
		_b(Vector3(0.10, 1.42, long), Vector3(s * (HALF - 0.30), 1.93, mid), "wall", Vector3(0, 0, s * 26.0))
		_b(Vector3(0.09, 0.07, long), Vector3(s * (HALF - 0.01), 1.315, mid), "trim")
		_strip(Vector3(0.02, 0.018, long - 1.2), Vector3(s * (HALF - 0.055), 1.275, mid + 0.2), _dead)
		_b(Vector3(0.16, 0.16, long), Vector3(s * (HALF - 0.06), 0.08, mid), "dark")
		# the lines along the ceiling
		_b(Vector3(0.20, 0.05, long - 0.5), Vector3(s * 1.72, HIGH - 0.02, mid), "trim")
		_strip(Vector3(0.05, 0.012, long - 0.9), Vector3(s * 1.72, HIGH - 0.048, mid), _dying if s > 0.0 else _dead)
		for i in 4:
			var z := DOOR - 0.75 - i * 1.32
			_b(Vector3(0.10, 1.30, 0.16), Vector3(s * (HALF - 0.03), 0.70, z), "trim")
			_b(Vector3(0.10, 1.44, 0.16), Vector3(s * (HALF - 0.36), 1.915, z), "trim", Vector3(0, 0, s * 26.0))
			_b(Vector3(1.9, 0.10, 0.16), Vector3(s * 0.95, HIGH - 0.04, z), "trim")
		_red_strip(Vector3(0.014, 0.022, 0.62), Vector3(s * (HALF - 0.09), 0.23, 0.4), 2.2)
	# a grille in the ceiling between the ribs, pipes beside it
	for i in 3:
		var z := DOOR - 1.41 - i * 1.32
		_b(Vector3(0.9, 0.04, 0.8), Vector3(0, HIGH - 0.03, z), "dark")
		for k in 7:
			_b(Vector3(0.86, 0.016, 0.03), Vector3(0, HIGH - 0.056, z - 0.33 + k * 0.11), "trim")
	var black := VetKit.worn(Color("14181d"), 0.6, 0.4, 0.6, 0.1, 0.0)
	for s: float in [-1.0, 1.0]:
		VetKit.rod(p, Vector3(s * 0.62, HIGH - 0.10, DOOR), Vector3(s * 0.62, HIGH - 0.10, GLASS + 0.5), 0.022, black)
	# one lamp line has come off at one end and hangs by its wire
	VetKit.cable(p, [Vector3(-0.72, 2.46, 0.95), Vector3(-0.66, 2.20, 0.88), Vector3(-0.78, 1.98, 0.93), Vector3(-0.70, 1.86, 1.02)], 0.007, black)
	VetKit.cable(p, [Vector3(-0.80, 2.46, 0.90), Vector3(-0.92, 2.25, 0.98), Vector3(-0.86, 2.08, 0.92)], 0.005, black)
	# his labels
	for l in [["9-01  AIR", Vector3(-HALF + 0.105, 1.42, 1.62), 90.0], ["9-02  HEAT", Vector3(-HALF + 0.105, 1.42, 0.30), 90.0], ["9-03  POWER", Vector3(HALF - 0.105, 1.42, 0.30), -90.0], ["9-04  STORES", Vector3(HALF - 0.105, 1.42, 1.62), -90.0]]:
		_word(l[0], l[1], l[2], 0.052)


func _word(text: String, at: Vector3, yaw: float, tall: float, col := Color("8b9db4"), power := 0.32) -> void:
	VetKit.words(p, text, at, yaw, tall / 45.0, col, 64, power)


## The window: three panes over a low sill, their frame leaning out at the foot.
func _window() -> void:
	var z := GLASS
	_b(Vector3(HALF * 2 + 0.3, 0.72, 0.5), Vector3(0, 0.36, z - 0.10), "wall")
	_b(Vector3(HALF * 2 + 0.3, 0.06, 0.62), Vector3(0, 0.74, z + 0.0), "trim")
	_b(Vector3(HALF * 2 + 0.3, 0.34, 0.5), Vector3(0, HIGH - 0.09, z - 0.05), "dark")
	_b(Vector3(HALF * 2, 0.05, 0.36), Vector3(0, HIGH - 0.27, z + 0.04), "trim")
	for s: float in [-1.0, 1.0]:
		_b(Vector3(0.07, 1.62, 0.12), Vector3(s * 0.86, 1.52, z - 0.02), "trim")
		_b(Vector3(0.52, 1.9, 0.4), Vector3(s * (HALF - 0.02), 1.6, z - 0.05), "dark", Vector3(0, 0, s * 20.0))
		_b(Vector3(0.06, 1.74, 0.10), Vector3(s * 1.99, 1.52, z + 0.02), "trim", Vector3(0, 0, s * 20.0))
	_strip(Vector3(HALF * 2 - 0.4, 0.010, 0.02), Vector3(0, 0.775, z + 0.29), _dead)
	# a crack in the glass, in the corner
	var ice := CineKit.shader_mat("shader_type spatial; render_mode unshaded, blend_add, shadows_disabled, depth_draw_never; void fragment() { ALBEDO = vec3(0.10, 0.13, 0.18); }")
	for c in [[Vector2(1.80, 1.98), Vector2(1.52, 1.83)], [Vector2(1.52, 1.83), Vector2(1.31, 1.86)], [Vector2(1.52, 1.83), Vector2(1.40, 1.60)], [Vector2(1.80, 1.98), Vector2(1.66, 1.62)], [Vector2(1.66, 1.62), Vector2(1.70, 1.38)], [Vector2(1.80, 1.98), Vector2(1.34, 2.10)]]:
		ColdRooms.quiet(VetKit.rod(p, Vector3(c[0].x, c[0].y, z - 0.03), Vector3(c[1].x, c[1].y, z - 0.03), 0.0018, ice))


## A desk along each side, the same on both: a sloping board of keys, three
## screens over it. One of them has burst.
func _desks() -> void:
	var pad := VetKit.worn(Color("232c36"), 1.0, 0.2, 0.5, 0.2, 0.0)
	_screen = CineKit.shader_mat(LiveSet.SCREEN, {"col": Vector3(0.10, 0.17, 0.24), "seed": 3.0})
	var off := CineKit.shader_mat("shader_type spatial; uniform vec3 c = vec3(0.004, 0.006, 0.009); void fragment() { ALBEDO = c; ROUGHNESS = 0.12; METALLIC = 0.1; SPECULAR = 0.6; }")
	for s: float in [-1.0, 1.0]:
		var x := s * 2.06
		_b(Vector3(0.78, 0.74, 2.3), Vector3(s * 2.18, 0.39, -0.95), "dark")
		_b(Vector3(0.86, 0.05, 2.36), Vector3(s * 2.12, 0.785, -0.95), "desk")
		_b(Vector3(0.05, 0.60, 2.2), Vector3(s * 1.79, 0.42, -0.95), "trim")
		_strip(Vector3(0.008, 0.014, 2.1), Vector3(s * 1.762, 0.66, -0.95), _dead)
		for i in 3:
			var z := -0.23 - i * 0.72
			# the board, sloping up to the wall
			_b(Vector3(0.44, 0.035, 0.60), Vector3(x - s * 0.02, 0.855, z), "trim", Vector3(0, 0, s * 12.0))
			var keys := []
			for a in 4:
				for b in 7:
					keys.append([Vector3(0.050, 0.014, 0.050), Vector3(-0.13 + a * 0.066, 0.024, -0.21 + b * 0.070)])
			var board := p.lump(keys, pad, null, false)
			board.position = Vector3(x - s * 0.02, 0.855, z)
			board.rotation_degrees.z = s * 12.0
			# its screen
			var up := Node3D.new()
			p.add_child(up)
			up.position = Vector3(s * 2.36, 1.10, z)
			up.rotation_degrees = Vector3(0, -s * 90.0, 0)
			VetKit.box(up, Vector3(0.58, 0.36, 0.05), Vector3(0, 0, -0.03), steel.mat("trim"), Vector3(-14, 0, 0))
			var face := ColdRooms.quiet(VetKit.box(up, Vector3(0.52, 0.30, 0.012), Vector3(0, 0.0, 0.002), off if not (s < 0.0 and i == 1) else _screen, Vector3(-14, 0, 0)))
			if s > 0.0 and i == 1:
				face.visible = false
				_burst(up)
		_word(["HELM", "FEED"][int(s > 0.0)], Vector3(s * 1.758, 0.715, -0.95), -s * 90.0, 0.045)
	p.solid(Vector3(2.15, 0, -0.95), Vector3(0.86, 1, 2.4))
	p.solid(Vector3(-2.15, 0, -0.95), Vector3(0.86, 1, 2.4))


## The screen that burst: a hole with wires in it, soot on the wall round it.
func _burst(up: Node3D) -> void:
	var dark := Models.mat(Color("050505"), 0.0, 1.0)
	VetKit.box(up, Vector3(0.50, 0.28, 0.02), Vector3(0, 0, -0.045), dark, Vector3(-14, 0, 0))
	var cu := VetKit.worn(Color("8a4a22"), 1.0, 0.2, 0.4, 0.6, 0.0)
	var bl := VetKit.worn(Color("2b4a66"), 1.0, 0.2, 0.6, 0.0, 0.0)
	for i in 6:
		var a := Vector3(-0.17 + i * 0.066, -0.07 + 0.10 * _rng.randf(), -0.03)
		VetKit.cable(up, [a, a + Vector3(_rng.randf_range(-0.03, 0.03), 0.02, 0.06), a + Vector3(_rng.randf_range(-0.06, 0.06), _rng.randf_range(-0.02, 0.08), 0.10 + 0.05 * _rng.randf())], 0.0035, cu if i % 2 else bl)
	# (bits of its glass still in the frame)
	var glass := CineKit.shader_mat("shader_type spatial; render_mode cull_disabled; void fragment() { ALBEDO = vec3(0.01, 0.014, 0.02); ROUGHNESS = 0.08; SPECULAR = 0.8; }")
	for g in [[Vector2(-0.26, -0.15), Vector2(-0.10, -0.15), Vector2(-0.26, 0.03)], [Vector2(0.26, 0.15), Vector2(0.08, 0.15), Vector2(0.26, -0.02)], [Vector2(-0.26, 0.15), Vector2(-0.17, 0.15), Vector2(-0.26, 0.06)], [Vector2(0.26, -0.15), Vector2(0.16, -0.15), Vector2(0.26, -0.08)]]:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for q: Vector2 in g:
			st.set_normal(Vector3.BACK)
			st.add_vertex(Vector3(q.x, q.y, 0))
		var m := MeshInstance3D.new()
		m.mesh = st.commit()
		m.material_override = glass
		m.rotation_degrees.x = -14.0
		up.add_child(m)
	flash = ShipKit.lamp(p, up.position + Vector3(-0.35, 0.12, 0.0), Color("ffc890"), 0.0, 3.4, false)
	var j := VetKit.spark_jet(p, up.position + Vector3(-0.08, 0.03, 0), Vector3(-1, 0.35, 0.12), 34, 1.7, 1.5, Color("ffc078"))
	var m2 := j.process_material as ParticleProcessMaterial
	m2.gravity = Vector3.ZERO              # (nothing falls in here)
	m2.damping_min = 0.6
	m2.damping_max = 1.3
	m2.spread = 32.0
	m2.scale_min = 0.25
	m2.scale_max = 0.6
	j.one_shot = true
	j.explosiveness = 0.86
	j.emitting = false
	_jets = [j, 1.4, up.position]


## The only chair: slim, high in the back, no arms, on a round foot.
func _chair() -> void:
	var n := Node3D.new()
	n.name = "Chair"
	p.add_child(n)
	n.position = CHAIR
	var trim := steel.mat("trim")
	VetKit.lathe(p, [[0.0, 0.010], [0.60, 0.010], [0.63, 0.007], [0.66, 0.0]], steel.mat("dark"), Vector3(CHAIR.x, 0, CHAIR.z), 56)
	ColdRooms.quiet(VetKit.lathe(p, [[0.585, 0.0102], [0.595, 0.013], [0.605, 0.0102]], _dead, Vector3(CHAIR.x, 0, CHAIR.z), 56))
	VetKit.lathe(n, [[0.0, 0.01], [0.15, 0.01], [0.15, 0.028], [0.06, 0.062], [0.045, 0.10], [0.045, SEAT - 0.07], [0.10, SEAT - 0.055], [0.10, SEAT - 0.04], [0.0, SEAT - 0.04]], trim, Vector3(0, 0, -0.02), 32)
	var hide := VetKit.worn(Color("12151b"), 1.4, 0.3, 0.42, 0.05, 0.0)
	# the seat, a little hollow, and the back: one bent shell
	var line := [[0.235, SEAT - 0.030], [0.20, SEAT - 0.004], [0.10, SEAT], [-0.06, SEAT], [-0.17, SEAT + 0.012], [-0.225, SEAT + 0.06], [-0.250, SEAT + 0.16], [-0.268, SEAT + 0.36], [-0.292, SEAT + 0.62], [-0.330, SEAT + 0.86], [-0.352, SEAT + 0.98], [-0.366, SEAT + 1.03]]
	var wide := [0.195, 0.205, 0.21, 0.21, 0.212, 0.215, 0.218, 0.215, 0.205, 0.180, 0.150, 0.110]
	n.add_child(_shell(line, wide, 0.022, hide))
	n.add_child(_shell(line, wide.map(func(w): return w + 0.012), 0.012, steel.mat("trim"), 0.016))
	# two seams in its back, and one thin silver line, like his coat's
	var silver := VetKit.worn(Color("8d99a8"), 1.0, 0.1, 0.3, 0.8, 0.0)
	for i in range(4, line.size() - 1):
		var a := Vector3(0.0, line[i][1], line[i][0] - 0.031)
		var b := Vector3(0.0, line[i + 1][1], line[i + 1][0] - 0.031)
		VetKit.rod(n, a, b, 0.003, silver)
	VetKit.box(n, Vector3(0.07, 0.30, 0.035), Vector3(0, SEAT + 0.02, -0.272), trim, Vector3(4, 0, 0))
	VetKit.box(n, Vector3(0.07, 0.035, 0.26), Vector3(0, SEAT - 0.055, -0.14), trim)
	p.post(CHAIR, 0.3)


## A small desk at his left hand. Everything on it lies where it belongs, held
## down by a bar of steel: he thinks of that. (Only his cup had no bar. Its ring
## is still there.)
func _his_desk() -> void:
	const AT := Vector3(1.10, 0.0, -1.36)
	const TOP := 0.735
	_b(Vector3(0.66, 0.030, 0.50), AT + Vector3(0, TOP - 0.015, 0), "desk")
	_b(Vector3(0.60, 0.050, 0.44), AT + Vector3(0, TOP - 0.055, 0), "dark")
	_b(Vector3(0.10, TOP - 0.08, 0.30), AT + Vector3(0, (TOP - 0.08) * 0.5, 0), "trim")
	_b(Vector3(0.44, 0.014, 0.38), AT + Vector3(0, 0.007, 0), "dark")
	_strip(Vector3(0.60, 0.006, 0.006), AT + Vector3(0, TOP - 0.016, 0.252), _dead)
	var white := VetKit.worn(Color("c9cdc8"), 1.0, 0.05, 0.9, 0.0, 0.0)
	var silver := VetKit.worn(Color("a9b4c2"), 1.0, 0.1, 0.24, 0.8, 0.0)
	VetKit.box(p, Vector3(0.21, 0.034, 0.28), AT + Vector3(-0.17, TOP + 0.017, 0.0), white)
	var top := MeshInstance3D.new()
	var q := PlaneMesh.new()
	q.size = Vector2(0.21, 0.28)
	top.mesh = q
	top.material_override = CineKit.shader_mat(ColdRennLoose.SHEET, {"t": load(ColdRooms.FORMS), "part": Vector4(0.751, 0.502, 0.248, 0.496), "curl": 0.0})
	p.add_child(top)
	top.position = AT + Vector3(-0.17, TOP + 0.0352, 0.0)
	VetKit.box(p, Vector3(0.235, 0.008, 0.022), AT + Vector3(-0.17, TOP + 0.040, -0.10), silver)
	for x in [-0.113, 0.113]:
		VetKit.box(p, Vector3(0.008, 0.040, 0.022), AT + Vector3(-0.17 + x, TOP + 0.020, -0.10), silver)
	ColdRooms.stamp(p, AT + Vector3(0.03, TOP, -0.10), steel)
	# the slot his pen lay in, and where his cup stood
	VetKit.box(p, Vector3(0.022, 0.006, 0.17), AT + Vector3(0.03, TOP + 0.003, 0.09), steel.mat("dark"))
	VetKit.lathe(p, [[0.050, 0.0], [0.050, 0.0025], [0.053, 0.0025], [0.053, 0.0]], silver, AT + Vector3(0.20, TOP, 0.0), 40)
	p.solid(AT, Vector3(0.66, 1, 0.50))


## A bent strip along `line` ([z, y]), so wide on each side, so thick.
static func _shell(line: Array, wide: Array, thick: float, mat: Material, back := 0.0) -> MeshInstance3D:
	var curve := Curve3D.new()
	for i in line.size():
		curve.add_point(Vector3(0, line[i][1], line[i][0]))
	var pts: Array[Vector3] = []
	var ws: Array[float] = []
	const N := 40
	for i in N + 1:
		var u := float(i) / N * (line.size() - 1)
		var k := mini(int(u), line.size() - 2)
		var f := u - k
		var v := func(j: int) -> Vector3: return Vector3(0, line[clampi(j, 0, line.size() - 1)][1], line[clampi(j, 0, line.size() - 1)][0])
		pts.append((v.call(k) as Vector3).cubic_interpolate(v.call(k + 1), v.call(k - 1), v.call(k + 2), f))
		ws.append(lerpf(wide[k], wide[k + 1], smoothstep(0.0, 1.0, f)))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const M := 12
	var rows := []
	for i in N + 1:
		var way := (pts[mini(i + 1, N)] - pts[maxi(i - 1, 0)]).normalized()
		var out := Vector3(1, 0, 0).cross(way).normalized() * -1.0        # (towards whoever sits in it)
		var row := []
		for side in 2:
			for j in M + 1:
				var x := lerpf(-1.0, 1.0, float(j) / M) * (1.0 if side == 0 else -1.0)
				# (its edges come forward a little, and are rounded)
				var dish := 0.022 * x * x
				var e := sqrt(maxf(0.0, 1.0 - pow(absf(x), 6.0)))
				row.append(pts[i] + Vector3(x * ws[i], 0, 0) + out * (dish - back + thick * (e if side == 0 else -e) * 0.5 - thick * 0.5))
		rows.append(row)
	var wide_row := (M + 1) * 2
	for i in N:
		for j in wide_row:
			var j2 := (j + 1) % wide_row
			for q in [rows[i][j], rows[i + 1][j], rows[i + 1][j2], rows[i][j], rows[i + 1][j2], rows[i][j2]]:
				st.add_vertex(q)
	for i in [0, N]:
		for j in M:
			var a: Vector3 = rows[i][j]
			var b: Vector3 = rows[i][j + 1]
			var c: Vector3 = rows[i][wide_row - 1 - j]
			var d: Vector3 = rows[i][wide_row - 2 - j]
			for q in ([a, b, d, a, d, c] if i == 0 else [a, d, b, a, c, d]):
				st.add_vertex(q)
	st.index()
	st.generate_normals()
	var n := MeshInstance3D.new()
	n.mesh = st.commit()
	n.material_override = mat
	return n


## The way in: both leaves pushed open by hand, the dark of the ship behind it.
func _door() -> void:
	var z := DOOR
	for s: float in [-1.0, 1.0]:
		_b(Vector3(1.75, HIGH + 0.1, 0.14), Vector3(s * 1.60, HIGH * 0.5, z + 0.07), "wall")
		_b(Vector3(0.12, 2.26, 0.30), Vector3(s * 0.735, 1.13, z + 0.05), "trim")
		_strip(Vector3(0.012, 2.0, 0.012), Vector3(s * 0.812, 1.13, z - 0.012), _dead)
		# a leaf, not all the way in
		_b(Vector3(0.46, 2.16, 0.07), Vector3(s * (0.80 if s < 0.0 else 0.62), 1.10, z + 0.12), "door")
		_b(Vector3(0.05, 0.26, 0.09), Vector3(s * (0.63 if s < 0.0 else 0.45), 1.12, z + 0.12), "trim")
	_b(Vector3(1.6, 0.36, 0.20), Vector3(0, 2.38, z + 0.05), "trim")
	# the passage
	_b(Vector3(2.2, 0.08, 2.9), Vector3(0, -0.04, z + 1.6), "floor")
	_b(Vector3(2.2, 0.08, 2.9), Vector3(0, 2.38, z + 1.6), "dark")
	for s: float in [-1.0, 1.0]:
		_b(Vector3(0.10, 2.4, 2.9), Vector3(s * 0.98, 1.2, z + 1.6), "wall")
		for i in 2:
			_b(Vector3(0.10, 2.4, 0.12), Vector3(s * 0.90, 1.2, z + 0.95 + i * 1.2), "trim")
		_strip(Vector3(0.012, 0.014, 2.6), Vector3(s * 0.925, 1.36, z + 1.6), _dead)
	_b(Vector3(2.2, 2.5, 0.1), Vector3(0, 1.2, z + 3.05), "door")
	_red_strip(Vector3(0.16, 0.03, 0.012), Vector3(0, 2.16, z + 2.99), 2.0)
	_word("BRIDGE", Vector3(0, 2.46, z - 0.06), 180.0, 0.075)
	_word("9-00", Vector3(-1.62, 1.72, z - 0.012), 180.0, 0.20, Color("5e6c80"), 0.22)
	# the emergency lamp over it, in its cage
	_red_strip(Vector3(0.62, 0.045, 0.045), Vector3(0, 2.265, z - 0.085), 3.4)
	for k in 5:
		_b(Vector3(0.012, 0.075, 0.075), Vector3(-0.28 + k * 0.14, 2.265, z - 0.085), "dark")
	p.wall_between(Vector2(-HALF, z + 0.07), Vector2(-0.68, z + 0.07), 0.14)
	p.wall_between(Vector2(0.68, z + 0.07), Vector2(HALF, z + 0.07), 0.14)
	for s: float in [-1.0, 1.0]:
		p.wall_between(Vector2(s * HALF, z), Vector2(s * HALF, GLASS), 0.12)
		p.wall_between(Vector2(s * 0.95, z), Vector2(s * 0.95, z + 3.0), 0.10)
	p.wall_between(Vector2(-HALF, GLASS), Vector2(HALF, GLASS), 0.4)


func _lamps() -> void:
	red.append(ShipKit.lamp(p, Vector3(0, 2.08, DOOR - 0.45), RED, 1.5, 6.4, false))
	red.append(ShipKit.lamp(p, Vector3(-2.05, 0.55, 0.4), RED, 0.9, 3.6, false))
	sun = ShipKit.spot(p, Vector3(2.4, 3.0, -7.5), Vector3(0, 0.9, 0.2), Color("b9ccff"), 9.0, 26.0, 14.0, true)
	sun.shadow_blur = 1.0
	sun.light_specular = 0.8


func _sky() -> void:
	sky = MeshInstance3D.new()
	var ball := SphereMesh.new()
	ball.radius = 180.0
	ball.height = 360.0
	ball.radial_segments = 32
	ball.rings = 16
	sky.mesh = ball
	var at := Vector3(-0.24, -0.35, -0.90).normalized()
	sky.material_override = CineKit.shader_mat(SKY, {"at": at, "sun": Vector3(0.62, 0.70, -0.20).normalized(), "wide": 0.60})
	sky.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sky.extra_cull_margin = 400.0
	p.add_child(sky)


func tick(dt: float) -> void:
	t += dt
	sky.basis = Basis(_axis, t * TURNS)
	# what light there is outside comes round with the stars
	var a := t * TURNS
	sun.position = Vector3(2.6 - 5.2 * smoothstep(0.0, 1.0, a / 2.6), 2.9 + 0.5 * sin(a), -7.4)
	sun.look_at_from_position(sun.position, Vector3(0.1, 0.95, 0.4))
	# the emergency lamps breathe: 3 s up, 3 s down, never out
	var breath := 0.62 + 0.38 * sin(t * TAU / 5.6)
	red[0].light_energy = 1.9 * breath
	red[1].light_energy = 1.0 * (0.62 + 0.38 * sin(t * TAU / 5.6 - 0.7))
	for m in _glow:
		m.set_shader_parameter("power", float(m.get_meta("power")) * breath)
	steel.set_all("glow", Vector3(RED.r, RED.g, RED.b) * 0.55 * breath)
	# one line of light won't give up: a flicker, now and then
	var u := fmod(t, 7.3)
	var on := 0.0
	if u > 5.2 and u < 6.6:
		on = 0.32 * absf(sin(u * 23.0) * sin(u * 7.1)) + 0.05
	_dying.set_shader_parameter("power", 0.04 + on)
	_screen.set_shader_parameter("col", Vector3(0.10, 0.17, 0.24) * (0.6 + 0.4 * absf(sin(t * 1.7) * sin(t * 5.3))))
	# the board that burst
	if t > float(_jets[1]):
		_jets[1] = t + _rng.randf_range(3.2, 6.0)
		(_jets[0] as GPUParticles3D).restart()
		_spit = 1.0
		if not Sfx.muted:
			Sfx.play_from("sparks", p, _jets[2], -7.0, 0.12, _rng.randf_range(0.9, 1.15))
	_spit = maxf(0.0, _spit - dt * 2.1)
	flash.light_energy = 1.5 * _spit * (0.55 + 0.45 * sin(t * 61.0) * sin(t * 23.0))
