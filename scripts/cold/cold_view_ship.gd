class_name ColdShipView
extends ColdView
## General Renn's ship, dead in space, cut open so that you can look into her:
## her hull and her two shot-out engines round the rooms, Umbara and the stars
## under her. No lights but the emergency lamps, amber where you came in and
## red up to his bridge, and what your men wear on their helmets. What isn't
## strapped down floats. (His shelves are strapped down.)

const AMBER := Color("ffa848")
const UMBRA := Color("9d8cff")
const MID := 6.5                        # the line down the middle of her, in tiles
const DECK := CUT - 0.13                # the hull, where it is cut
## Half of her outline from the nose to the tail: tiles, and how far from MID.
const OUTLINE := [Vector2(28.4, 0.0), Vector2(28.1, 1.8), Vector2(27.0, 3.5), Vector2(25.0, 4.8), Vector2(22.0, 5.7), Vector2(18.0, 6.6), Vector2(15.0, 7.4),
	Vector2(11.0, 7.7), Vector2(7.2, 7.4), Vector2(4.6, 6.4), Vector2(2.4, 5.0), Vector2(0.9, 3.4), Vector2(0.7, 1.7)]
## The rooms: whose light it is, how bright, and what the steel there shows.
const ROOMS := {
	"air": {"col": Color("cfe2ff"), "line": 1.25, "wash": 1.1},
	"cabin": {"col": Color("ffa848"), "line": 1.15, "wash": 1.0},
	"north": {"col": Color("ff5a34"), "line": 0.9, "wash": 0.9},
	"south": {"col": Color("ffa848"), "line": 0.8, "wash": 0.8},
	"door": {"col": Color("ff4326"), "line": 1.35, "wash": 1.25},
	"bridge": {"col": Color("ff4326"), "line": 1.25, "wash": 1.1},
}
## Things that turn in the air on their own, a mesh for each kind: every one
## has its own way round and its own time for it.
const LOOSE := "
shader_type spatial;
render_mode cull_disabled;
uniform vec3 col = vec3(0.6);
uniform sampler2D pic : source_color, filter_linear_mipmap;
uniform float drawn = 0.0;
uniform float rough = 0.6;
uniform float metal = 0.0;
uniform float lit = 0.0;
uniform float drift = 1.0;
varying float own;
vec3 turn(vec3 v, vec3 k, float a) { return v * cos(a) + cross(k, v) * sin(a) + k * dot(k, v) * (1.0 - cos(a)); }
void vertex() {
	own = INSTANCE_CUSTOM.r;
	vec3 k = normalize(vec3(sin(own * 40.0), cos(own * 73.0), sin(own * 97.0 + 1.0)) + 0.01);
	float a = TIME * INSTANCE_CUSTOM.g + own * 6.2831;
	VERTEX = turn(VERTEX, k, a);
	NORMAL = turn(NORMAL, k, a);
	VERTEX += vec3(sin(TIME * 0.13 + own * 50.0) * 0.20, sin(TIME * 0.21 + own * 31.0) * 0.11, cos(TIME * 0.11 + own * 17.0) * 0.20) * drift;
}
void fragment() {
	vec3 c = col * (0.72 + 0.5 * fract(own * 7.7));
	if (drawn > 0.5) {
		c = texture(pic, vec2(UV.x * 0.242 + 0.004 + 0.25 * floor(own * 3.99), UV.y * 0.488 + 0.006 + 0.5 * step(0.5, fract(own * 9.1)))).rgb * col;
	}
	ALBEDO = c;
	ROUGHNESS = rough;
	METALLIC = metal;
	EMISSION = c * lit;
	NORMAL = FRONT_FACING ? NORMAL : -NORMAL;
}
"
## Something hot inside what is left of an engine.
const EMBER := "
shader_type spatial;
render_mode unshaded, cull_disabled;
uniform float power = 1.0;
uniform sampler2D grime : source_color, repeat_enable, filter_linear_mipmap;
varying vec3 p;
void vertex() { p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 q = p.zy * 0.23 + p.xz * 0.11;
	float a = texture(grime, q + vec2(TIME * 0.004, 0.0)).g;
	float b = texture(grime, q * 2.7 - vec2(0.0, TIME * 0.007)).r;
	float h = smoothstep(0.42, 0.80, a * 0.62 + b * 0.52);
	ALBEDO = (vec3(0.016, 0.010, 0.010) + mix(vec3(0.55, 0.05, 0.01), vec3(1.6, 0.75, 0.22), h * h) * h) * power;
}
"
## The light a helmet lamp leaves in the dust.
const BEAM := "
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_back, shadows_disabled, fog_disabled;
uniform vec3 glow = vec3(0.86, 0.92, 1.0);
uniform float power = 1.0;
varying float far;
void vertex() { far = clamp(-VERTEX.z / 4.2, 0.0, 1.0); }
void fragment() {
	float rim = pow(abs(dot(normalize(NORMAL), VIEW)), 1.6);
	ALBEDO = glow * power * rim * pow(1.0 - far, 2.2) * 0.17;
}
"

var _sky: MeshInstance3D
var _sky_mats: Array = []               # where you see through her: they show the same sky
var _spin := Basis.IDENTITY
var _pulse: Array = []                  # [lamp, how bright, its moment]: the red ones breathe
var _heart: ShaderMaterial               # the machine's heart, going out
var _heart_lamp: OmniLight3D
var _embers: Array = []
var _loose: Array = []                  # [thing, where it is, its moment]: the cases, on their straps
var _jets: Array = []                   # [sparks, where, when next]
var _flash: OmniLight3D
var _spit := 0.0
var _torches := {}
var _bad: ShaderMaterial                # a screen that won't give up
var _renn: TrooperRig
var _papers: ShaderMaterial


func zone(c: Vector2i) -> String:
	if c.x <= 6:
		return "air"
	if c.x <= 15:
		return "north" if c.y <= 3 else ("south" if c.y >= 9 else "cabin")
	return "door" if c.x <= 19 else "bridge"


## (Her tail door stands open: that is how they came in.)
func is_wall(c: Vector2i) -> bool:
	return char_at(c) == "#"


func pane(z: String) -> ShaderMaterial:
	if not _panes.has(z):
		var r: Dictionary = ROOMS.get(z, ROOMS.cabin)
		_panes[z] = ColdRooms.pane(r.col, float(r.line))
	return _panes[z]


# ================================================================ the light

func _light() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("010204")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("8c8fc4")
	env.ambient_light_energy = 0.55
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.25
	env.glow_enabled = true
	env.glow_intensity = 0.7
	env.glow_bloom = 0.02
	v.camera.environment = env
	# What comes round the edge of Umbara: a cold bright edge on everything.
	v._sun.light_color = Color("c3ccff")
	v._sun.light_energy = 0.42
	v._sun.light_specular = 0.25
	v._sun.rotation_degrees = Vector3(-46, 146, 0)
	v._sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	v._sun.directional_shadow_max_distance = 46.0
	var fill := DirectionalLight3D.new()
	fill.light_color = Color("b9bfe6")
	fill.light_energy = 0.42
	fill.light_specular = 0.1
	fill.rotation_degrees = Vector3(-40, -20, 0)
	add_child(fill)
	lamp(corner(3.4, 6.5, 2.2), ROOMS.air.col, 1.1, 7.0)
	lamp(corner(8.6, 5.2, 2.3), AMBER, 2.4, 7.5)
	lamp(corner(13.4, 7.8, 2.3), AMBER, 2.2, 7.5)
	lamp(corner(11.0, 10.8, 2.1), AMBER, 2.0, 6.0)
	for e in [[Vector2(11.0, 2.3), 2.6, 6.0, 0.0], [Vector2(17.5, 4.6), 3.2, 7.0, 0.35], [Vector2(17.5, 8.4), 3.0, 6.5, 0.5], [Vector2(21.2, 4.4), 2.6, 6.5, 0.8], [Vector2(21.2, 8.6), 2.6, 6.5, 1.0]]:
		_pulse.append([ShipKit.lamp(v._scenery, corner(e[0].x, e[0].y, 2.2), RED, e[1], e[2], false), e[1], e[3]])
	# Umbara through his window
	var s := ShipKit.spot(v._scenery, corner(31.0, 5.0, 6.5), corner(22.2, 6.6, 0.0), Color("a79dff"), 8.0, 30.0, 17.5, false)
	s.light_specular = 0.8


func _first_look() -> void:
	v._cam_target = v.cell_pos(d.exits[0]) + Vector3(6.2, 0, 0.6)
	v._cam_pitch = 56.0
	v._cam_dist = 25.0


func _floor_paint(mat: ShaderMaterial) -> void:
	super(mat)
	mat.set_shader_parameter("rough", 0.34)


## Her steel is a shade lighter than the prison's: there is so little light.
func _paint_steel() -> void:
	_shades({"floor": Color("3a3f47"), "wall": Color("3a434f"), "dark": Color("171c23"), "trim": Color("56606e"), "door": Color("566272"), "desk": Color("161c25")})
	for k in _lots:
		var s: ColdRooms.Steel = _lots[k].steel
		var glow: Color = [ROOMS.air.col, AMBER, RED, RED][clampi(k.x, 0, 3)]
		s.set_all("glow", Vector3(glow.r, glow.g, glow.b))


func _dress() -> void:
	_paint_steel()
	for z in ROOMS:
		if _panes.has("wash" + z):
			var col: Color = ROOMS[z].col
			var m: ShaderMaterial = _panes["wash" + z]
			m.set_shader_parameter("glow", Vector3(col.r, col.g, col.b))
			m.set_shader_parameter("power", float(ROOMS[z].wash))
	for e in doors:
		_paint_door(e, AMBER)
	_forms = ColdRooms.paper()
	_forms.set_shader_parameter("light", 0.9)
	_tube_glow = ColdRooms.pane(AMBER, 1.2)
	_heavens()
	_hull()
	_wings()
	_engine(-1.0, 7.0)
	_engine(1.0, 5.2)
	_collar()
	_things()
	_machine()
	_shelves()
	_bunks()
	_bridge()
	_torn(corner(13.4, 4.0), 0.0, "cabin")
	_torn(corner(17.4, 3.0), 0.0, "door")
	_afloat()
	_flash = ShipKit.lamp(v._scenery, corner(12, 6, 1.5), Color("ffd2a0"), 0.0, 6.0, false)


## The lamps of the doors here say where the way goes on.
func _lock(e: Dictionary) -> void:
	e.locked = true


# ================================================================ outside

## The stars and the dark side of Umbara, slowly going round her (it's she who
## turns). They hang where the camera is, and are also what you see through
## the holes in her.
func _heavens() -> void:
	_sky = MeshInstance3D.new()
	var ball := SphereMesh.new()
	ball.radius = 150.0
	ball.height = 300.0
	ball.radial_segments = 32
	ball.rings = 16
	_sky.mesh = ball
	var how := {"at": Vector3(-0.02, -0.99, 0.12).normalized(), "sun": Vector3(0.58, 0.16, -0.80).normalized(), "wide": 0.86}
	_sky.material_override = CineKit.shader_mat(ColdRennShip.SKY, how)
	_sky.extra_cull_margin = 300.0
	_sky.set_meta("ground", true)
	_sky.set_meta("aim_skip", true)
	ColdRooms.quiet(_sky)
	add_child(_sky)


## The same sky, seen through something in her.
func _through() -> ShaderMaterial:
	var code := ColdRennShip.SKY.replace("cull_front, ", "cull_disabled, ").replace("d = VERTEX;", "d = spin * ((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz - CAMERA_POSITION_WORLD);").replace("varying vec3 d;", "varying vec3 d;\nuniform mat3 spin = mat3(1.0);\nuniform vec3 tint = vec3(0.0);").replace("ALBEDO = c;", "ALBEDO = c * 0.95 + tint;")
	var m := CineKit.shader_mat(code)
	for k in ["at", "sun", "wide"]:
		m.set_shader_parameter(k, (_sky.material_override as ShaderMaterial).get_shader_parameter(k))
	_sky_mats.append(m)
	return m


## Her outline all the way round, rounded off: tiles.
static func outline() -> PackedVector2Array:
	var half := []
	for p: Vector2 in OUTLINE:
		half.append(p)
	var pts := []
	for p: Vector2 in half:
		pts.append(Vector2(p.x, MID - p.y))
	half.reverse()
	for p: Vector2 in half:
		if p.y > 0.0:
			pts.append(Vector2(p.x, MID + p.y))
	var got := PackedVector2Array()
	var n := pts.size()
	for i in n:
		var a: Vector2 = pts[i]
		var b: Vector2 = pts[(i + 1) % n]
		if i == OUTLINE.size() - 1:       # (her tail is straight)
			got.append(a)
			continue
		for j in 4:
			got.append(a.cubic_interpolate(b, pts[(i - 1 + n) % n], pts[(i + 2) % n], j / 4.0))
	return got


## The hull round the rooms, cut at the same height as they are, and her skin
## falling away outside it.
func _hull() -> void:
	var line := outline()
	var steel: ColdRooms.Steel = lot(Vector2i(0, 0)).steel
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for x in range(-1, v.cols + 3):
		for y in range(-2, v.rows + 2):
			if _drawn(Vector2i(x, y)):
				continue
			for poly: PackedVector2Array in Geometry2D.intersect_polygons(PackedVector2Array([Vector2(x, y), Vector2(x + 1, y), Vector2(x + 1, y + 1), Vector2(x, y + 1)]), line):
				var idx := Geometry2D.triangulate_polygon(poly)
				for i in range(0, idx.size(), 3):
					var a := corner(poly[idx[i]].x, poly[idx[i]].y, DECK)
					var b := corner(poly[idx[i + 1]].x, poly[idx[i + 1]].y, DECK)
					var c := corner(poly[idx[i + 2]].x, poly[idx[i + 2]].y, DECK)
					if (b - a).cross(c - a).y > 0.0:
						var q := b
						b = c
						c = q
					for p in [a, b, c]:
						st.set_normal(Vector3.UP)
						st.add_vertex(p)
	var core := MeshInstance3D.new()
	core.mesh = st.commit()
	core.material_override = CineKit.shader_mat(ColdRooms.STEEL, {"col": Vector3(0.030, 0.036, 0.048), "plate": Vector2(CELL * 1.5, CELL * 2.0), "rough": 0.6, "metal": 0.3, "fill": 0.25, "sheen": 0.05})
	(core.material_override as ShaderMaterial).set_shader_parameter("grime", load(LiveSet.GRIME))
	core.set_meta("ground", true)
	ColdRooms.quiet(core)
	v._scenery.add_child(core)
	# the skin: out and down in three bends, a bright edge where it's cut
	var skin := SurfaceTool.new()
	skin.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rim := SurfaceTool.new()
	rim.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := line.size()
	var out := []
	for i in n:
		var way := (line[(i + 1) % n] - line[(i - 1 + n) % n]).normalized()
		out.append(Vector2(way.y, -way.x))
	var rings := [[0.0, DECK + 0.03], [0.10, DECK + 0.03], [0.48, 0.72], [0.82, 0.0], [0.70, -0.9], [-0.6, -1.7]]
	for k in rings.size() - 1:
		var sink: SurfaceTool = rim if k == 0 else skin
		for i in n:
			var j := (i + 1) % n
			var p := []
			for e in [[i, k], [j, k], [j, k + 1], [i, k + 1]]:
				var q: Vector2 = line[e[0]] + (out[e[0]] as Vector2) * float(rings[e[1]][0])
				p.append(corner(q.x, q.y, rings[e[1]][1]))
			var nn: Vector3 = (p[2] - p[0]).cross(p[1] - p[0]).normalized()
			if nn.dot(Vector3(out[i].x, 0.4, out[i].y)) < 0.0:
				nn = -nn
				p.reverse()
			for q in [p[0], p[1], p[2], p[0], p[2], p[3]]:
				sink.set_normal(nn)
				sink.add_vertex(q)
	for e in [[skin, "wall"], [rim, "trim"]]:
		var m := MeshInstance3D.new()
		m.mesh = (e[0] as SurfaceTool).commit()
		m.material_override = _hull_steel(e[1])
		m.set_meta("ground", true)
		ColdRooms.quiet(m)
		v._scenery.add_child(m)
	# what is between the rooms and the skin: ribs, pipes, a few tanks
	var up := chunk()
	var trim := steel.mat("trim")
	var pipe := VetKit.worn(Color("7a6a52"), 1.0, 0.4, 0.5, 0.4, 0.0)
	var pale := VetKit.worn(Color("8a94a2"), 1.0, 0.4, 0.5, 0.3, 0.0)
	for s: float in [-1.0, 1.0]:
		for x: float in [16.0, 18.4, 20.8, 23.2]:
			var y := 4.5 if x < 24.0 else 3.6
			var far := _half(x) - 0.05
			VetKit.box(up, Vector3(0.14, 0.10, (far - y) * CELL), corner(x, MID + s * (y + far) * 0.5, DECK + 0.03), trim)
		for x: float in [2.6, 4.4, 6.0]:
			var far := _half(x) - 0.05
			VetKit.box(up, Vector3(0.14, 0.10, (far - 2.5) * CELL), corner(x, MID + s * (2.5 + far) * 0.5, DECK + 0.03), trim)
		for k in 3:
			VetKit.rod(up, corner(15.1, MID + s * (4.75 + k * 0.16), DECK + 0.06), corner(23.6, MID + s * (4.75 + k * 0.16), DECK + 0.06), 0.05, pipe if k == 1 else trim)
			VetKit.rod(up, corner(1.4, MID + s * (2.75 + k * 0.16), DECK + 0.06), corner(6.9, MID + s * (2.75 + k * 0.16), DECK + 0.06), 0.05, pipe if k == 2 else trim)
		for x: float in [17.2, 19.6]:
			var t := VetKit.lathe(up, [[0.0, -0.75], [0.22, -0.70], [0.32, -0.55], [0.32, 0.55], [0.22, 0.70], [0.0, 0.75]], pale, corner(x, MID + s * 5.75, DECK + 0.08), 14)
			t.rotation_degrees.z = 90.0
	VetKit.weld(up)
	for m in up.get_children():
		ColdRooms.quiet(m)


## How far from the middle her hull goes at `x`.
func _half(x: float) -> float:
	for i in OUTLINE.size() - 1:
		if x <= OUTLINE[i].x and x >= OUTLINE[i + 1].x:
			return lerpf(OUTLINE[i].y, OUTLINE[i + 1].y, inverse_lerp(OUTLINE[i].x, OUTLINE[i + 1].x, x))
	return 0.0


func _hull_steel(kind: String) -> ShaderMaterial:
	var how: Dictionary = {"wall": {"col": Vector3(0.105, 0.118, 0.150), "plate": Vector2(2.4, 1.3), "rough": 0.5, "metal": 0.35, "sheen": 0.16},
		"trim": {"col": Vector3(0.34, 0.38, 0.46), "plate": Vector2(50, 50), "rough": 0.4, "metal": 0.4, "sheen": 0.2, "fill": 0.25}}[kind]
	var m := CineKit.shader_mat(ColdRooms.STEEL, how)
	m.set_shader_parameter("grime", load(LiveSet.GRIME))
	return m


## Two short wings swept back, thin, lower than the deck. The one on your side
## has lost its tip.
func _wings() -> void:
	var skin := _hull_steel("wall")
	var edge := _hull_steel("trim")
	for s: float in [-1.0, 1.0]:
		var torn := s > 0.0
		var a := Vector2(17.0, 7.4)
		var b := Vector2(6.0, 7.9)
		var c := Vector2(1.6, 12.6) if not torn else Vector2(4.6, 10.4)
		var e := Vector2(4.4, 12.9) if not torn else Vector2(8.6, 10.9)
		var poly := [a, e, c, b]
		if torn:
			poly = [a, e, Vector2(7.7, 10.3), Vector2(7.2, 10.9), Vector2(6.3, 10.2), Vector2(5.6, 10.8), c, b]
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var flat := PackedVector2Array()
		for p: Vector2 in poly:
			flat.append(Vector2(p.x, MID + s * p.y))
		var idx := Geometry2D.triangulate_polygon(flat)
		var hi := func(p: Vector2) -> float: return 0.10 - 0.05 * absf(p.y - MID)
		for i in range(0, idx.size(), 3):
			var t := [flat[idx[i]], flat[idx[i + 1]], flat[idx[i + 2]]]
			var q: Array = t.map(func(p): return corner(p.x, p.y, hi.call(p)))
			if (q[1] - q[0]).cross(q[2] - q[0]).y > 0.0:
				q.reverse()
			for p in q:
				st.set_normal(Vector3(0, 1, s * 0.08).normalized())
				st.add_vertex(p)
		var up := chunk()
		up.set_meta("ground", true)
		var m := MeshInstance3D.new()
		m.mesh = st.commit()
		m.material_override = skin
		ColdRooms.quiet(m)
		up.add_child(m)
		for i in flat.size():
			var p := flat[i]
			var q := flat[(i + 1) % flat.size()]
			ColdRooms.quiet(VetKit.rod(up, corner(p.x, p.y, hi.call(p) - 0.06), corner(q.x, q.y, hi.call(q) - 0.06), 0.09, edge))
		# spars under the skin where it tore, and a lamp on the tip that is still there
		if torn:
			for x: float in [5.0, 6.4, 7.8]:
				ColdRooms.quiet(VetKit.rod(up, corner(x, MID + 10.0, -0.12), corner(x - 0.35, MID + 11.4 - fmod(x, 1.0), -0.16), 0.05, edge))
		else:
			ColdRooms.quiet(VetKit.box(up, Vector3(0.5, 0.12, 0.2), corner(3.1, MID - 12.75, -0.2), ColdRooms.pane(RED, 2.4)))


## One of her engines, shot out: a ring of torn plates, and it still glows.
func _engine(s: float, hot: float) -> void:
	var n := Node3D.new()
	v._scenery.add_child(n)
	n.set_meta("ground", true)
	n.position = corner(1.4, MID + s * 4.55, 0.55)
	n.rotation_degrees = Vector3(0, s * -4.0, 0)
	var skin := _hull_steel("wall")
	var edge := _hull_steel("trim")
	var soot := VetKit.worn(Color("191a1f"), 0.6, 0.6, 0.8, 0.2, 0.0)
	var body := VetKit.lathe(n, [[0.0, 3.6], [0.7, 3.5], [1.25, 2.9], [1.55, 1.8], [1.62, 0.2], [1.60, -1.6]], skin, Vector3.ZERO, 28, true)
	body.rotation_degrees.z = -90.0
	for x: float in [1.7, 0.1, -1.55]:
		var ring := VetKit.lathe(n, [[1.60, -0.10], [1.70, -0.08], [1.70, 0.08], [1.60, 0.10]], edge, Vector3(x, 0, 0), 28)
		ring.rotation_degrees.z = -90.0
	# the inside of her, black, and what still burns in it
	var bore := VetKit.lathe(n, [[1.45, -1.9], [1.35, -0.4], [0.9, 0.2], [0.0, 0.3]], soot, Vector3.ZERO, 24, true)
	bore.rotation_degrees.z = -90.0
	VetKit.weld(n)
	var hot_mat := CineKit.shader_mat(EMBER, {"power": hot})
	hot_mat.set_shader_parameter("grime", load(LiveSet.GRIME))
	var fire := VetKit.lathe(n, [[1.30, -0.55], [0.85, 0.05], [0.0, 0.12]], hot_mat, Vector3.ZERO, 24, true)
	fire.rotation_degrees.z = -90.0
	ColdRooms.quiet(fire)
	_embers.append([hot_mat, hot, s])
	# its plates, burst outwards like a flower
	var tear := Node3D.new()
	n.add_child(tear)
	for i in 13:
		var a := TAU * i / 13.0 + rng.randf_range(-0.1, 0.1)
		var long := rng.randf_range(0.7, 1.9)
		var open := rng.randf_range(8.0, 52.0)
		var p := Node3D.new()
		tear.add_child(p)
		p.position = Vector3(-1.62, cos(a) * 1.56, sin(a) * 1.56)
		p.rotation = Vector3(a, 0, 0)
		var q := Node3D.new()
		p.add_child(q)
		q.rotation_degrees.z = -open * 0.8
		VetKit.box(q, Vector3(long, 0.05, rng.randf_range(0.42, 0.74)), Vector3(-long * 0.5, 0, 0), skin if i % 3 else edge, Vector3(0, rng.randf_range(-14, 14), 0))
	VetKit.weld(tear)
	for m in n.find_children("*", "GeometryInstance3D", true, false):
		ColdRooms.quiet(m)
	var l := ShipKit.lamp(n, Vector3(-2.6, 0.5, 0), Color("ff7a2c"), 2.6 * hot / 7.0, 8.0, false)
	_embers[-1].append(l)
	_embers[-1].append(l.light_energy)
	_jet(n.position + Vector3(-1.8, 0.8, 0), Vector3(-1, 0.7, -s * 0.4), 2.4)


## What holds the boarding shuttle to her tail: its own light comes in.
func _collar() -> void:
	var up := chunk(corner(1.0, MID))
	var white := VetKit.worn(Color("c9cdd2"), 1.4, 0.35, 0.55, 0.1, 0.0)
	var red := VetKit.worn(Color("a03226"), 1.2, 0.4, 0.6, 0.0, 0.0)
	var grey := VetKit.worn(Color("5c646e"), 1.2, 0.4, 0.6, 0.2, 0.0)
	var long := 6.4
	VetKit.box(up, Vector3(long, 0.10, 2.1), Vector3(-long * 0.5, -0.04, 0), grey)
	for i in 9:
		VetKit.box(up, Vector3(0.05, 0.03, 1.9), Vector3(-0.35 - i * 0.7, 0.02, 0), white)
	for s: float in [-1.0, 1.0]:
		VetKit.box(up, Vector3(1.5, CUT + 0.05, 0.42), Vector3(-0.75, (CUT + 0.05) * 0.5, s * 1.22), grey)
		VetKit.box(up, Vector3(0.24, CUT + 0.10, 0.60), Vector3(-0.30, (CUT + 0.10) * 0.5, s * 1.30), white)
		VetKit.box(up, Vector3(0.24, CUT + 0.10, 0.60), Vector3(-1.10, (CUT + 0.10) * 0.5, s * 1.30), white)
		# her nose, cut open like the rest
		VetKit.box(up, Vector3(long - 1.5, CUT, 0.55), Vector3(-1.5 - (long - 1.5) * 0.5, CUT * 0.5, s * 1.55), white, Vector3(0, s * -7.0, 0))
		VetKit.box(up, Vector3(long - 1.5, 0.34, 0.57), Vector3(-1.5 - (long - 1.5) * 0.5, 0.86, s * 1.56), red, Vector3(0, s * -7.0, 0))
		ColdRooms.quiet(VetKit.box(up, Vector3(long - 2.2, 0.05, 0.03), Vector3(-long * 0.5 - 0.6, CUT - 0.12, s * 1.16), pane("air"), Vector3(0, s * -7.0, 0)))
	VetKit.weld(up)
	lamp(corner(-0.8, MID, 2.2), Color("e2ecff"), 1.3, 7.0)
	# the way it falls into the dark of her
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_pour(st, corner(1.0, MID - 0.42, 0.016), corner(1.0, MID + 0.42, 0.016), corner(5.6, MID + 1.4, 0.016), corner(5.6, MID - 1.4, 0.016), 0.62, 0.0)
	var m := MeshInstance3D.new()
	m.mesh = st.commit()
	m.material_override = CineKit.shader_mat(WASH, {"glow": Vector3(0.86, 0.92, 1.0), "power": 0.9})
	m.sorting_offset = -4.0
	ColdRooms.quiet(m)
	v._scenery.add_child(m)


# ================================================================ inside

## The cases that are cover: off the deck, held by their straps.
func _things() -> void:
	var rows: Array = ColdMaps.of(which)
	for y in v.rows:
		for x in v.cols:
			var c := Vector2i(x, y)
			if rows[y][x] != "c":
				continue
			var n := chunk(v.cell_pos(c))
			var steel: ColdRooms.Steel = lot(c).steel
			var box := Node3D.new()
			n.add_child(box)
			_case(box, steel, (x * 7 + y * 3) % 3)
			# (a lid's edge you can't miss: this is cover)
			ColdRooms.quiet(VetKit.box(box, Vector3(1.10, 0.03, 0.02), Vector3(0, 0.44, 0.60), _tube_glow))
			var own := fposmod(x * 0.618 + y * 0.37, 1.0)
			box.position = Vector3(0, 0.13, 0)
			box.rotation_degrees = Vector3(lerpf(-5, 5, own), lerpf(-9, 9, fposmod(own * 7.0, 1.0)), lerpf(5, -5, fposmod(own * 3.0, 1.0)))
			_loose.append([box, box.transform, own])
			var belt := VetKit.worn(Color("c98a34"), 1.0, 0.4, 0.8, 0.0, 0.0)
			var straps := Node3D.new()
			n.add_child(straps)
			for s: float in [-1.0, 1.0]:
				for z: float in [-1.0, 1.0]:
					VetKit.rod(straps, Vector3(s * 0.52, 0.62, z * 0.50), Vector3(s * 0.74, 0.01, z * 0.70), 0.016, belt)
					VetKit.box(straps, Vector3(0.12, 0.03, 0.12), Vector3(s * 0.74, 0.015, z * 0.70), steel.mat("trim"))
			VetKit.weld(straps)
			for m in straps.get_children():
				ColdRooms.quiet(m)
			v._cover[c] = n


## What ran her: two drums in a cradle, pipes to both walls. It's going out.
func _machine() -> void:
	var up := chunk(corner(11.0, 6.5))
	var steel: ColdRooms.Steel = lot(Vector2i(10, 6)).steel
	var trim := steel.mat("trim")
	var wall := steel.mat("wall")
	var dark := steel.mat("dark")
	_heart = ColdRooms.pane(Color("ff9a3a"), 2.2)
	VetKit.box(up, Vector3(3.30, 0.22, 1.60), Vector3(0, 0.11, 0), trim)
	VetKit.box(up, Vector3(3.05, 0.62, 1.34), Vector3(0, 0.50, 0), wall)
	VetKit.box(up, Vector3(3.20, 0.08, 1.48), Vector3(0, 0.83, 0), trim)
	for s: float in [-1.0, 1.0]:
		VetKit.lathe(up, [[0.0, 0.0], [0.66, 0.0], [0.66, 0.16], [0.56, 0.20], [0.56, 0.86], [0.66, 0.90], [0.66, 1.06], [0.44, 1.16], [0.0, 1.16]], dark, Vector3(s * 0.80, 0.84, 0), 28)
		for i in 9:
			var a := PI * (i - 1) / 8.0 + 0.2
			VetKit.box(up, Vector3(0.07, 0.68, 0.07), Vector3(s * 0.80 + cos(a) * 0.60, 1.38, sin(a) * 0.60), trim, Vector3(0, -rad_to_deg(a), 0))
			if i in ([2, 3, 6] if s > 0.0 else [4]):
				ColdRooms.quiet(VetKit.box(up, Vector3(0.02, 0.56, 0.14), Vector3(s * 0.80 + cos(a + 0.2) * 0.565, 1.38, sin(a + 0.2) * 0.565), _heart, Vector3(0, -rad_to_deg(a + 0.2), 0)))
		VetKit.rod(up, Vector3(s * 1.45, 0.50, 0.30), Vector3(s * 1.45, 0.50, 0.68), 0.09, trim)
		for i in 3:
			ColdRooms.quiet(VetKit.box(up, Vector3(0.16, 0.05, 0.012), Vector3(s * 0.9 - 0.24 + i * 0.24, 0.60, 0.676), _heart))
	VetKit.weld(up)
	_heart_lamp = lamp(corner(11.4, 7.5, 1.2), Color("ff9a4a"), 1.3, 4.6)
	_lamps.pop_back()
	_jet(corner(11.5, 6.6, 1.9), Vector3(0.5, 0.8, 0.8), 1.7)


## His shelves, on the walls you look at: everything the same size, in line,
## a strap across it. One strap has given.
func _shelves() -> void:
	for e in [[7.12, 10.5, 4.0, 0.62], [8.12, 10.7, 10.0, 9.0], [12.1, 13.88, 10.0, 9.0], [10.12, 11.92, 1.0, 9.0]]:
		_shelf(corner(e[0], e[2]), corner(e[1], e[2]), e[3])


func _shelf(a: Vector3, b: Vector3, gave: float) -> void:
	var c := Vector2i(floori(a.x / CELL + v.cols * 0.5 + 0.5), floori(a.z / CELL + v.rows * 0.5 + 0.3))
	var steel: ColdRooms.Steel = lot(c).steel
	var up := chunk(a)
	var long := b.x - a.x
	var deep := 0.34
	var trim := steel.mat("trim")
	var belt := VetKit.worn(Color("c98a34"), 1.0, 0.3, 0.8, 0.0, 0.0)
	var white := VetKit.worn(Color("d9dcdc"), 1.0, 0.15, 0.6, 0.0, 0.0)
	var cards := [VetKit.worn(Color("9c4a32"), 1.0, 0.3, 0.8, 0.0, 0.0), VetKit.worn(Color("6f86a0"), 1.0, 0.3, 0.8, 0.0, 0.0), VetKit.worn(Color("b9a676"), 1.0, 0.3, 0.8, 0.0, 0.0)]
	for x: float in [0.03, long - 0.03]:
		VetKit.box(up, Vector3(0.05, 1.20, deep), Vector3(x, 0.66, deep * 0.5), trim)
	for y: float in [0.10, 0.50, 0.90]:
		VetKit.box(up, Vector3(long, 0.045, deep), Vector3(long * 0.5, y, deep * 0.5), trim)
		ColdRooms.quiet(VetKit.box(up, Vector3(long - 0.14, 0.016, 0.012), Vector3(long * 0.5, y + 0.028, deep + 0.002), _tube_glow))
	for r in 3:
		var y := 0.125 + r * 0.40
		var x := 0.12
		var step: float = [0.115, 0.26, 0.20][r]
		while x < long - 0.16:
			if r == 1 and x > gave * long:
				x += step
				continue
			match r:
				0:       # files, back to back
					VetKit.box(up, Vector3(0.095, 0.29, 0.24), Vector3(x + 0.03, y + 0.145, deep * 0.5), cards[int(x / 0.92) % 3])
				1:       # boxes
					VetKit.box(up, Vector3(0.21, 0.19, 0.22), Vector3(x + 0.08, y + 0.095, deep * 0.5), white if int(x / step) % 4 else cards[1])
				2:       # his cups, handles all one way
					VetKit.lathe(up, [[0.045, 0.0], [0.06, 0.02], [0.065, 0.14], [0.055, 0.14], [0.0, 0.03]], white, Vector3(x + 0.06, y, deep * 0.55), 12)
					VetKit.box(up, Vector3(0.05, 0.06, 0.015), Vector3(x + 0.14, y + 0.08, deep * 0.55), white)
			x += step
		if not (r == 1 and gave < 1.0):
			VetKit.box(up, Vector3(long - 0.06, 0.035, 0.012), Vector3(long * 0.5, y + (0.17 if r < 2 else 0.09), deep + 0.004), belt)
		else:
			VetKit.box(up, Vector3(long * gave, 0.035, 0.012), Vector3(long * gave * 0.5, y + 0.12, deep + 0.004), belt)
			VetKit.cable(up, [Vector3(long * gave, y + 0.12, deep), Vector3(long * gave + 0.3, y + 0.3, deep + 0.35), Vector3(long * gave + 0.25, y + 0.62, deep + 0.6), Vector3(long * gave + 0.6, y + 0.7, deep + 0.7)], 0.016, belt)
	VetKit.weld(up)
	for m in up.get_children():
		if m is GeometryInstance3D:
			ColdRooms.quiet(m)


## His bunk and the one nobody sleeps in, made like a drawing, two straps
## over each. A pillow got away.
func _bunks() -> void:
	var steel: ColdRooms.Steel = lot(Vector2i(8, 1)).steel
	var trim := steel.mat("trim")
	var wool := VetKit.worn(Color("55617a"), 0.8, 0.25, 0.95, 0.0, 0.0)
	var linen := VetKit.worn(Color("c8ccd2"), 0.8, 0.15, 0.9, 0.0, 0.0)
	var belt := VetKit.worn(Color("c98a34"), 1.0, 0.3, 0.8, 0.0, 0.0)
	for x: float in [8.0, 12.0]:
		var up := chunk(corner(x + 1.0, 1.0))
		VetKit.box(up, Vector3(3.10, 0.36, 1.24), Vector3(0, 0.18, 0.70), steel.mat("wall"))
		VetKit.box(up, Vector3(3.20, 0.07, 1.32), Vector3(0, 0.38, 0.70), trim)
		VetKit.box(up, Vector3(3.02, 0.12, 1.12), Vector3(0, 0.47, 0.70), wool)
		VetKit.box(up, Vector3(0.78, 0.13, 1.14), Vector3(-0.85, 0.475, 0.70), linen)
		if x > 9.0:
			VetKit.box(up, Vector3(0.48, 0.12, 0.76), Vector3(-1.20, 0.59, 0.70), linen)
		for s: float in [-0.35, 0.95]:
			VetKit.box(up, Vector3(0.09, 0.135, 1.20), Vector3(s, 0.476, 0.70), belt)
		ColdRooms.quiet(VetKit.box(up, Vector3(2.9, 0.02, 0.015), Vector3(0, 0.30, 1.33), pane("north")))
		VetKit.weld(up)
		for i in 2:
			v._cover[Vector2i(int(x) + i, 1)] = up


## The bridge: his window on Umbara, in the wall and in the deck, four boards,
## and the only chair.
func _bridge() -> void:
	var steel: ColdRooms.Steel = lot(Vector2i(22, 6)).steel
	var trim := steel.mat("trim")
	# the deck here is glass, in a frame of steel
	var a := corner(20.30, 5.10, 0.012)
	var b := corner(22.42, 7.90, 0.012)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for p in [a, Vector3(b.x, a.y, a.z), b, a, b, Vector3(a.x, a.y, b.z)]:
		st.add_vertex(p)
	var glass := MeshInstance3D.new()
	glass.mesh = st.commit()
	glass.material_override = _through()
	(glass.material_override as ShaderMaterial).set_shader_parameter("tint", Vector3(0.012, 0.012, 0.022))
	glass.set_meta("ground", true)
	ColdRooms.quiet(glass)
	v._scenery.add_child(glass)
	var up := chunk()
	for x: float in [a.x, corner(21.0, 0).x, corner(22.0, 0).x, b.x]:
		VetKit.box(up, Vector3(0.09 if x > a.x and x < b.x else 0.16, 0.03, b.z - a.z), Vector3(x, 0.015, (a.z + b.z) * 0.5), trim)
	for z: float in [a.z, corner(0, 6.0).z, corner(0, 7.0).z, b.z]:
		VetKit.box(up, Vector3(b.x - a.x, 0.03, 0.09 if z > a.z and z < b.z else 0.16), Vector3((a.x + b.x) * 0.5, 0.015, z), trim)
	# the window at the end of her: what is left of it under the cut
	for e in [[Vector2(26.0, 5.0), Vector2(26.0, 8.0)], [Vector2(25.0, 4.0), Vector2(25.0, 5.0)], [Vector2(25.0, 8.0), Vector2(25.0, 9.0)]]:
		var p := corner(e[0].x, e[0].y, 0.62) + Vector3(-0.02, 0, 0.16)
		var q := corner(e[1].x, e[1].y, CUT - 0.10) + Vector3(-0.02, 0, -0.16)
		var pane_ := SurfaceTool.new()
		pane_.begin(Mesh.PRIMITIVE_TRIANGLES)
		for r in [p, Vector3(p.x, q.y, p.z), q, p, q, Vector3(q.x, p.y, q.z)]:
			pane_.add_vertex(r)
		var m := MeshInstance3D.new()
		m.mesh = pane_.commit()
		m.material_override = _through()
		(m.material_override as ShaderMaterial).set_shader_parameter("tint", Vector3(0.03, 0.03, 0.07))
		ColdRooms.quiet(m)
		v._scenery.add_child(m)
		VetKit.box(up, Vector3(0.14, 0.07, q.z - p.z + 0.2), Vector3(p.x - 0.02, 0.60, (p.z + q.z) * 0.5), trim)
		for i in roundi((q.z - p.z) / CELL) + 1:
			VetKit.box(up, Vector3(0.10, CUT - 0.62, 0.07), Vector3(p.x - 0.02, (CUT + 0.62) * 0.5, lerpf(p.z, q.z, i / maxf(1.0, roundf((q.z - p.z) / CELL)))), trim)
	VetKit.weld(up)
	for m in up.get_children():
		ColdRooms.quiet(m)
	_bad = CineKit.shader_mat(LiveSet.SCREEN, {"col": Vector3(0.22, 0.42, 0.62), "seed": 3.0})
	for c: Vector2i in [Vector2i(21, 4), Vector2i(21, 8), Vector2i(24, 5), Vector2i(24, 7)]:
		_board(c, c == Vector2i(21, 8), c == Vector2i(24, 5))
	_chair()


## A board of keys and a dark screen, breast high: you can kneel behind it.
func _board(c: Vector2i, burst: bool, alive: bool) -> void:
	var n := chunk(v.cell_pos(c))
	var steel: ColdRooms.Steel = lot(c).steel
	var trim := steel.mat("trim")
	var pad := VetKit.worn(Color("515c6b"), 1.0, 0.2, 0.5, 0.2, 0.0)
	VetKit.box(n, Vector3(0.80, 0.80, 1.46), Vector3(0.10, 0.40, 0), steel.mat("wall"))
	VetKit.box(n, Vector3(0.90, 0.08, 1.54), Vector3(0.08, 0.04, 0), steel.mat("dark"))
	VetKit.box(n, Vector3(0.66, 0.05, 1.52), Vector3(-0.22, 0.86, 0), trim, Vector3(0, 0, 13))
	for i in 3:
		for k in 7:
			VetKit.box(n, Vector3(0.09, 0.03, 0.12), Vector3(-0.42 + i * 0.15, 0.845 + i * 0.035, -0.57 + k * 0.19), pad, Vector3(0, 0, 13))
	VetKit.box(n, Vector3(0.10, 0.50, 1.48), Vector3(0.30, 1.05, 0), trim, Vector3(0, 0, -12))
	ColdRooms.quiet(VetKit.box(n, Vector3(0.72, 0.02, 0.03), Vector3(0.10, 0.60, 0.74), pane("bridge")))
	VetKit.weld(n)
	var off := CineKit.shader_mat("shader_type spatial; uniform vec3 c = vec3(0.010, 0.014, 0.022); void fragment() { ALBEDO = c; ROUGHNESS = 0.10; METALLIC = 0.1; SPECULAR = 0.7; }")
	ColdRooms.quiet(VetKit.box(n, Vector3(0.02, 0.40, 1.34), Vector3(0.242, 1.05, 0), _bad if alive else off, Vector3(0, 0, -12)))
	if burst:
		var bl := VetKit.worn(Color("151517"), 1.0, 0.2, 0.9, 0.0, 0.0)
		for i in 7:
			var z := -0.45 + i * 0.15
			VetKit.cable(n, [Vector3(0.24, 1.0, z), Vector3(0.05, 1.18 + rng.randf() * 0.1, z + rng.randf_range(-0.1, 0.1)), Vector3(-0.08 - rng.randf() * 0.2, 1.3 + rng.randf() * 0.35, z + rng.randf_range(-0.25, 0.25))], 0.012, bl)
		_jet(n.position + Vector3(0.1, 1.2, 0.1), Vector3(-0.7, 1.0, 0.3), 1.5)
	v._cover[c] = n


func _chair() -> void:
	var n := chunk(v.cell_pos(ColdMaps.CHAIR))
	var steel: ColdRooms.Steel = lot(ColdMaps.CHAIR).steel
	var trim := steel.mat("trim")
	var hide := VetKit.worn(Color("1b1f28"), 1.4, 0.3, 0.42, 0.05, 0.0)
	VetKit.lathe(n, [[0.0, 0.03], [0.62, 0.03], [0.66, 0.0]], steel.mat("dark"), Vector3.ZERO, 40)
	ColdRooms.quiet(VetKit.lathe(n, [[0.58, 0.031], [0.595, 0.038], [0.61, 0.031]], ColdRooms.pane(ColdRooms.COLD, 1.4), Vector3.ZERO, 40))
	VetKit.lathe(n, [[0.0, 0.03], [0.21, 0.03], [0.21, 0.045], [0.05, 0.09], [0.05, 0.36], [0.12, 0.38], [0.0, 0.38]], trim, Vector3(0.02, 0, 0), 20)
	VetKit.box(n, Vector3(0.46, 0.055, 0.44), Vector3(0.0, 0.40, 0), hide)
	VetKit.box(n, Vector3(0.05, 1.02, 0.42), Vector3(0.285, 0.90, 0), hide, Vector3(0, 0, -7))
	VetKit.box(n, Vector3(0.03, 1.06, 0.45), Vector3(0.315, 0.90, 0), trim, Vector3(0, 0, -7))
	VetKit.weld(n)
	var s := ShipKit.spot(v._scenery, n.position + Vector3(-1.6, 4.6, 1.4), n.position + Vector3(0, 0.9, 0), Color("dfe9ff"), 5.0, 17.0, 9.0, false)
	s.light_specular = 0.5


## A plate torn off the wall, what was behind it, and its cables in the air.
func _torn(at: Vector3, _yaw: float, z: String) -> void:
	var up := chunk(at)
	var c := Vector2i(floori(at.x / CELL + v.cols * 0.5), floori(at.z / CELL + v.rows * 0.5 + 0.2))
	var steel: ColdRooms.Steel = lot(c).steel
	var trim := steel.mat("trim")
	var hole := VetKit.worn(Color("08090b"), 1.0, 0.2, 1.0, 0.0, 0.0)
	var cu := VetKit.worn(Color("b06a34"), 1.0, 0.2, 0.4, 0.6, 0.0)
	var bl := VetKit.worn(Color("4d7aa6"), 1.0, 0.2, 0.6, 0.0, 0.0)
	var ye := VetKit.worn(Color("c9a23a"), 1.0, 0.2, 0.6, 0.0, 0.0)
	VetKit.box(up, Vector3(1.36, 0.94, 0.02), Vector3(0, 0.72, 0.012), hole)
	for i in 5:
		VetKit.rod(up, Vector3(-0.60 + i * 0.13, 0.26, 0.05), Vector3(-0.60 + i * 0.13, 1.18, 0.05), 0.030 if i % 2 else 0.018, [cu, trim, bl][i % 3])
	for y: float in [0.24, 1.20]:
		VetKit.box(up, Vector3(1.44, 0.05, 0.05), Vector3(0, y, 0.03), trim)
	for i in 7:
		var x := 0.10 + i * 0.07
		var p := Vector3(x, 0.45 + rng.randf() * 0.5, 0.05)
		var q := p + Vector3(rng.randf_range(-0.2, 0.3), 0.15 + rng.randf() * 0.2, 0.35 + rng.randf() * 0.2)
		VetKit.cable(up, [p, q, q + Vector3(rng.randf_range(-0.3, 0.4), 0.25 + rng.randf() * 0.35, 0.2 + rng.randf() * 0.3), q + Vector3(rng.randf_range(-0.2, 0.7), 0.6 + rng.randf() * 0.4, 0.3 + rng.randf() * 0.3)], 0.016, [cu, bl, ye, bl][i % 4])
	ColdRooms.quiet(VetKit.box(up, Vector3(0.05, 0.05, 0.03), Vector3(0.46, 1.0, 0.05), pane(z)))
	VetKit.weld(up)
	for m in up.get_children():
		if m is GeometryInstance3D:
			ColdRooms.quiet(m)
	var plate := Node3D.new()
	v._scenery.add_child(plate)
	plate.position = at + Vector3(-0.72, 0.95, 0.62)
	plate.rotation_degrees = Vector3(-28, 24, 38)
	VetKit.box(plate, Vector3(1.34, 0.92, 0.035), Vector3.ZERO, steel.mat("wall"))
	for s: float in [-1.0, 1.0]:
		VetKit.box(plate, Vector3(1.36, 0.05, 0.06), Vector3(0, s * 0.44, 0), trim)
		VetKit.box(plate, Vector3(0.05, 0.92, 0.06), Vector3(s * 0.66, 0, 0), trim)
	VetKit.weld(plate)
	_loose.append([plate, plate.transform, 0.3])
	_jet(at + Vector3(0.35, 0.95, 0.3), Vector3(0.3, 0.6, 1.0), 1.5)


# ================================================================ what floats

## `n` of one kind: at = [where, how big] each; how fast they turn, at most.
func _swarm(mesh: Mesh, mat: Material, at: Array, speed: float) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = mesh
	mm.instance_count = at.size()
	for i in at.size():
		mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * float(at[i][1])), at[i][0]))
		mm.set_instance_custom_data(i, Color(rng.randf(), rng.randf_range(0.25, 1.0) * speed * (1.0 if rng.randf() < 0.5 else -1.0), 0, 0))
	var n := MultiMeshInstance3D.new()
	n.multimesh = mm
	n.material_override = mat
	n.set_meta("aim_skip", true)
	n.extra_cull_margin = 1.0
	ColdRooms.quiet(n)
	add_child(n)


func _mesh_of(make: Callable) -> Mesh:
	var hold := Node3D.new()
	make.call(hold)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for m: MeshInstance3D in hold.find_children("*", "MeshInstance3D", true, false):
		for i in m.mesh.get_surface_count():
			var own := SurfaceTool.new()
			own.create_from(m.mesh, i)
			own.index()
			st.append_from(own.commit(), 0, m.transform)
	hold.free()
	return st.commit()


## So many places in a room (tiles), at the height things drift to when
## nobody holds them. Most of them are along its walls.
func _strewn(r: Rect2, n: int, small: float, big: float, lo := 0.7, hi := 2.3) -> Array:
	var got := []
	for i in n:
		var p := Vector2(rng.randf(), rng.randf())
		if rng.randf() < 0.55:
			if r.size.x > r.size.y:
				p.y = p.y * 0.22 if rng.randf() < 0.7 else 1.0 - p.y * 0.2
			else:
				p.x = p.x * 0.24 if rng.randf() < 0.5 else 1.0 - p.x * 0.24
		got.append([corner(r.position.x + p.x * r.size.x, r.position.y + p.y * r.size.y, rng.randf_range(lo, hi)), rng.randf_range(small, big)])
	return got


func _afloat() -> void:
	var none := StandardMaterial3D.new()
	var cabin := Rect2(7.3, 4.3, 7.4, 4.4)
	var north := Rect2(8.3, 1.3, 5.4, 1.5)
	var south := Rect2(8.3, 10.3, 5.4, 1.5)
	var hall := Rect2(16.3, 3.4, 2.5, 6.2)
	var bridge := Rect2(20.4, 3.4, 4.0, 6.2)
	var air := Rect2(2.4, 5.3, 3.2, 2.4)
	# boxes out of his stores
	var box := _mesh_of(func(up: Node3D):
		VetKit.box(up, Vector3(0.92, 0.70, 0.80), Vector3.ZERO, none)
		for s: float in [-1.0, 1.0]:
			VetKit.box(up, Vector3(1.0, 0.09, 0.88), Vector3(0, s * 0.32, 0), none)
			VetKit.box(up, Vector3(0.12, 0.72, 0.84), Vector3(s * 0.28, 0, 0), none))
	_swarm(box, CineKit.shader_mat(LOOSE, {"col": Vector3(0.44, 0.47, 0.52), "rough": 0.5, "metal": 0.2}),
		_strewn(cabin, 5, 0.32, 0.62, 1.5, 2.5) + _strewn(south, 6, 0.30, 0.60, 0.9, 2.3) + _strewn(hall, 3, 0.34, 0.60, 1.5, 2.4) + _strewn(bridge, 2, 0.28, 0.42, 1.7, 2.4), 0.24)
	# cups, and what was in them
	var cup := _mesh_of(func(up: Node3D):
		VetKit.lathe(up, [[0.0, -0.07], [0.05, -0.07], [0.068, 0.07], [0.058, 0.07], [0.045, -0.05], [0.0, -0.05]], none, Vector3.ZERO, 14, true)
		VetKit.box(up, Vector3(0.06, 0.07, 0.018), Vector3(0.085, 0.0, 0), none))
	_swarm(cup, CineKit.shader_mat(LOOSE, {"col": Vector3(0.95, 0.94, 0.90), "rough": 0.35, "lit": 0.12}),
		_strewn(cabin, 7, 1.6, 2.1) + _strewn(north, 4, 1.6, 2.0) + _strewn(hall, 2, 1.6, 2.0) + _strewn(bridge, 4, 1.5, 1.9) + _strewn(air, 1, 1.6, 1.8, 1.4), 0.7)
	var drop := SphereMesh.new()
	drop.radius = 0.05
	drop.height = 0.1
	drop.radial_segments = 14
	drop.rings = 7
	_swarm(drop, CineKit.shader_mat(LOOSE, {"col": Vector3(0.85, 0.40, 0.13), "rough": 0.08, "lit": 0.25}), _strewn(cabin, 14, 0.4, 1.5) + _strewn(north, 5, 0.4, 1.2) + _strewn(bridge, 10, 0.4, 1.4), 0.2)
	# his forms: they catch what light there is
	var form := QuadMesh.new()
	form.size = Vector2(0.30, 0.42)
	form.subdivide_depth = 3
	_papers = CineKit.shader_mat(LOOSE, {"col": Vector3(0.98, 0.95, 0.88), "drawn": 1.0, "rough": 0.9, "lit": 0.22})
	_papers.set_shader_parameter("pic", load(ColdRooms.FORMS))
	_swarm(form, _papers, _strewn(cabin, 14, 0.85, 1.1) + _strewn(north, 6, 0.85, 1.1) + _strewn(south, 6, 0.85, 1.1) + _strewn(hall, 8, 0.85, 1.1) + _strewn(bridge, 14, 0.85, 1.1) + _strewn(air, 3, 0.85, 1.0, 1.2), 0.6)
	# files off the shelf whose strap gave, a pillow
	var file := BoxMesh.new()
	file.size = Vector3(0.10, 0.30, 0.24)
	_swarm(file, CineKit.shader_mat(LOOSE, {"col": Vector3(0.62, 0.30, 0.20), "rough": 0.8}), _strewn(Rect2(9.0, 4.2, 2.6, 1.0), 9, 0.95, 1.1, 0.8, 2.0) + _strewn(bridge, 3, 0.9, 1.1) + _strewn(hall, 2, 0.9, 1.1), 0.45)
	var pillow := BoxMesh.new()
	pillow.size = Vector3(0.50, 0.16, 0.74)
	_swarm(pillow, CineKit.shader_mat(LOOSE, {"col": Vector3(0.80, 0.82, 0.86), "rough": 0.95}), [[corner(9.2, 2.0, 1.7), 1.0]], 0.16)
	# splinters, inside and all round her
	var chip := _mesh_of(func(up: Node3D):
		var p := PrismMesh.new()
		p.size = Vector3(0.30, 0.42, 0.035)
		p.left_to_right = 0.2
		var m := MeshInstance3D.new()
		m.mesh = p
		up.add_child(m))
	var near := [] + _strewn(Rect2(12.6, 4.1, 2.0, 1.4), 9, 0.2, 0.6, 0.6, 2.0) + _strewn(Rect2(16.4, 3.2, 2.2, 1.6), 9, 0.2, 0.6, 0.6, 2.0) + _strewn(bridge, 6, 0.2, 0.5)
	_swarm(chip, CineKit.shader_mat(LOOSE, {"col": Vector3(0.40, 0.44, 0.50), "metal": 0.4, "rough": 0.4}), near, 0.9)
	var far := _strewn(Rect2(-6, -0.5, 6.0, 4.6), 30, 0.5, 3.0, -2.0, 2.4) + _strewn(Rect2(-6, 9.0, 6.0, 5.0), 30, 0.5, 3.0, -2.0, 2.4) + _strewn(Rect2(1, 16.6, 9.0, 4.0), 24, 0.5, 4.0, -2.5, 0.2) + _strewn(Rect2(14, -4.0, 14.0, 3.0), 10, 0.4, 1.6, -3.0, 0.0) + _strewn(Rect2(12, 15.0, 16.0, 3.0), 10, 0.4, 1.6, -3.0, 0.0)
	_swarm(chip, CineKit.shader_mat(LOOSE, {"col": Vector3(0.34, 0.38, 0.46), "metal": 0.4, "rough": 0.4, "drift": 4.0}), far, 0.35)
	for e in [cabin, hall, bridge]:
		var a := corner(e.position.x, e.position.y, 0.3)
		ColdRooms.motes(v._scenery, AABB(a, Vector3(e.size.x * CELL, 2.2, e.size.y * CELL)), 46)


# ================================================================ sparks

func _jet(at: Vector3, way: Vector3, hard: float) -> void:
	var j := VetKit.spark_jet(v._scenery, at, way, 30, hard, 1.3, Color("ffc078"))
	var m := j.process_material as ParticleProcessMaterial
	m.gravity = Vector3.ZERO              # (nothing falls in here)
	m.damping_min = 0.6
	m.damping_max = 1.3
	m.spread = 34.0
	m.scale_min = 0.7
	m.scale_max = 1.7
	j.one_shot = true
	j.explosiveness = 0.86
	j.emitting = false
	_jets.append([j, at, rng.randf_range(0.6, 6.0)])


# ================================================================ the people

## He sits in his chair and looks at the door. (He isn't a unit: nobody shoots
## at him, and he doesn't get up.)
func _people(_units: Array) -> void:
	var at := v.cell_pos(ColdMaps.CHAIR)
	_renn = VetAboardRenn.make(v._scenery, Transform3D(Basis(Vector3.UP, -PI * 0.5), at + Vector3(-0.04, -0.02, 0)))
	_renn.play_anim("sitting_idle", 0.0, 0.5)
	VetAboardRenn.pale(_renn, 0.52)      # (your men's helmet lamps are bright)


## A lamp on the helmet of everybody who is yours.
func _torch() -> Dictionary:
	var l := SpotLight3D.new()
	l.light_color = Color("eaf1ff")
	l.light_energy = 0.0
	l.spot_range = 8.0
	l.spot_angle = 25.0
	l.spot_angle_attenuation = 1.2
	l.spot_attenuation = 0.8
	l.light_specular = 0.3
	l.shadow_enabled = false
	add_child(l)
	var star := MeshInstance3D.new()
	star.mesh = CineKit.quad()
	star.material_override = BattleFx.paint("flare", Color("eaf1ff"), true)
	star.scale = Vector3.ONE * 0.32
	ColdRooms.quiet(star)
	add_child(star)
	var cone := VetKit.lathe(self, [[0.05, 0.0], [1.35, 4.2]], CineKit.shader_mat(BEAM), Vector3.ZERO, 20, true)
	ColdRooms.quiet(cone)
	cone.set_meta("aim_skip", true)
	return {"light": l, "star": star, "cone": cone, "way": Vector3.ZERO}


func _wear(delta: float) -> void:
	for u in v.rules.units:
		if u.side != Game.REPUBLIC or not v._units.has(u.t.uid):
			continue
		var rig := v._units[u.t.uid].rig as TrooperRig
		if rig == null:
			continue
		if not _torches.has(u.t.uid):
			_torches[u.t.uid] = _torch()
		var t: Dictionary = _torches[u.t.uid]
		var on: bool = rig.is_visible_in_tree()
		var up: bool = int(u.hp) > 0
		var l := t.light as SpotLight3D
		l.light_energy = move_toward(l.light_energy, (2.6 if up else 0.7) if on else 0.0, delta * 5.0)
		for n in [t.star, t.cone, l]:
			(n as Node3D).visible = on
		(t.cone as Node3D).visible = on and up
		if not on:
			continue
		var head := rig.bone_at("head")
		if head == Vector3.INF:
			head = v._units[u.t.uid].node.global_position + Vector3(0, 1.5, 0)
		var ahead := rig.chest_faces()
		if rig.body != null and rig.body.aim_at != null and rig.body.aim_w > 0.5:
			ahead = ((rig.body.aim_at as Vector3) - head).normalized()
		ahead.y = clampf(ahead.y, -0.35, 0.2) - 0.14
		ahead = ahead.normalized()
		t.way = ahead if t.way == Vector3.ZERO else (t.way as Vector3).lerp(ahead, 1.0 - exp(-9.0 * delta)).normalized()
		var way: Vector3 = t.way
		var side := way.cross(Vector3.UP).normalized()
		var at := head + Vector3(0, 0.13, 0) + side * -0.11 + way * 0.12
		l.look_at_from_position(at, at + way, Vector3.UP)
		(t.star as Node3D).position = at
		var long := side.cross(way).normalized()
		(t.cone as Node3D).transform = Transform3D(Basis(side, way, side.cross(way)).orthonormalized(), at)
		if long == Vector3.ZERO:
			continue


## He has him: the camera goes to the chair.
func taken(u: Dictionary) -> float:
	var at := v.cell_pos(ColdMaps.CHAIR)
	if not u.is_empty() and v._units.has(u.t.uid):
		at = at.lerp((v._units[u.t.uid].node as Node3D).position, 0.4)
	for e in v._units.values():
		(e.ring as Node3D).visible = false      # (nobody is under orders any more)
	glide(at, 33.0, 8.4, 3.1)
	return 3.7


# ================================================================ a frame

func _tick(delta: float) -> void:
	_sky.position = v.camera.global_position
	_spin = Basis(Vector3(0.34, 0.90, 0.27).normalized(), _t * 0.004)
	_sky.basis = _spin
	for m in _sky_mats:
		(m as ShaderMaterial).set_shader_parameter("spin", _spin.inverse())
	# the red lamps breathe, 3 s up and 3 s down, one after the other towards him
	for e in _pulse:
		(e[0] as Light3D).light_energy = float(e[1]) * (0.74 + 0.26 * sin(_t * TAU / 5.6 - float(e[2]) * 1.6))
	for z in ["north", "door", "bridge"]:
		var k := 0.80 + 0.20 * sin(_t * TAU / 5.6 - {"north": 0.0, "door": 0.6, "bridge": 1.5}[z])
		pane(z).set_shader_parameter("power", float(ROOMS[z].line) * k)
		if _panes.has("wash" + z):
			(_panes["wash" + z] as ShaderMaterial).set_shader_parameter("power", float(ROOMS[z].wash) * k)
	# the machine's heart: a beat that gets lost now and then
	var u := fmod(_t, 9.0)
	var beat := 0.55 + 0.45 * exp(-fmod(_t, 1.5) * 2.6)
	if u > 6.4 and u < 7.7:
		beat = 0.16 + 0.5 * absf(sin(u * 31.0) * sin(u * 11.0))
	_heart.set_shader_parameter("power", 2.6 * beat)
	_heart_lamp.light_energy = 1.7 * beat
	_bad.set_shader_parameter("col", Vector3(0.22, 0.42, 0.62) * (0.7 + 0.5 * absf(sin(_t * 1.7) * sin(_t * 5.3))))
	for e in _embers:
		var k := 0.84 + 0.16 * sin(_t * 2.3 + float(e[2])) * sin(_t * 0.9)
		(e[0] as ShaderMaterial).set_shader_parameter("power", float(e[1]) * k)
		(e[3] as Light3D).light_energy = float(e[4]) * k
	for e in _loose:
		var own := float(e[2]) * TAU
		var b := e[1] as Transform3D
		(e[0] as Node3D).transform = Transform3D(Basis(Vector3.UP, 0.035 * sin(_t * 0.43 + own)) * Basis(Vector3.RIGHT, 0.028 * sin(_t * 0.37 + own * 2.0)) * b.basis, b.origin + Vector3(0, 0.030 * sin(_t * 0.61 + own), 0))
	for j in _jets:
		if _t > float(j[2]):
			j[2] = _t + rng.randf_range(3.0, 8.5)
			(j[0] as GPUParticles3D).restart()
			_flash.position = j[1] + Vector3(0, 0.3, 0)
			_spit = 1.0
			Sfx.play_at("sparks", j[0], -13.0, 0.12, rng.randf_range(0.9, 1.15), 0.0, -6.0)
	_spit = maxf(0.0, _spit - delta * 2.1)
	_flash.light_energy = 1.5 * _spit * (0.55 + 0.45 * sin(_t * 61.0) * sin(_t * 23.0))
	if v.rules != null:
		_wear(delta)
