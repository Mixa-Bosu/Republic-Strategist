class_name RunSheet
extends Node3D
## One of the pages as a thing (RunPage is what stands on it): the pad with its
## wire, the open log book, sheets of paper that curl, the map, and the dugout
## door with the chalk on it. RunPapers puts them out, and into Rook's hands.
##
## Its own frame: x to the right as he reads it, y up the page, z out of it to
## his eyes; the middle of what he reads is the origin. The door stands on its
## foot, the chalk on its +z side.
##
##   RunSheet.made("pad")       .size: metres, as wide and tall as he has to see
##   s.grip("r")                where his hand holds it: [palm, fingers, palm's way, closed, thumb's joints]

const TALL := {"pad": 0.148, "first": 0.204, "last": 0.204, "scrap": 0.122, "order": 0.168, "list": 0.194, "map": 0.36}     ## metres
const DOOR := Vector3(1.0, 1.9, 0.038)
const CHALK := Vector4(-0.435, 1.66, 0.87, 1.0266)        # left, top, wide, tall
## The cut edges of many leaves.
const LEAVES := "shader_type spatial; render_mode diffuse_burley;
uniform vec3 col = vec3(0.6); uniform float many = 26.0; uniform vec3 lift = vec3(0.0);
float h(float x) { return fract(sin(x * 91.7) * 4375.85); }
void fragment() {
	float l = UV.y * many; float i = floor(l);
	float k = mix(0.55, 1.0, h(i)) * mix(0.72, 1.0, smoothstep(0.0, 0.35, fract(l) + 0.25 * h(floor(UV.x * 9.0) + i)));
	k *= 0.80 + 0.35 * h(floor(UV.x * 46.0) + i * 3.0) * h(floor(UV.x * 7.0));
	// (old paper is brown at its edges: red enough that the blue of the night doesn't turn it green)
	ALBEDO = col * vec3(1.03, 0.80, 0.61) * k; EMISSION = ALBEDO * lift; ROUGHNESS = 0.95; SPECULAR = 0.2;
}"

## His right hand on each: how far it is from the lower corner, where the
## fingers point (behind the page), how far they are closed, and his thumb's
## three joints (in front of it).
const GRIPS := {
	"order": [Vector3(0.004, 0.012, -0.004), Vector3(-0.55, 0.72, -0.42), 0.0, [0.9, 0.6, 0.4]],
	"scrap": [Vector3(0.005, -0.004, -0.004), Vector3(-0.55, 0.72, -0.42), 0.0, [0.9, 0.6, 0.4]],
	"list": [Vector3(0.007, 0.010, -0.004), Vector3(-0.55, 0.72, -0.42), 0.0, [0.9, 0.6, 0.4]],
	"pad": [Vector3(0.010, 0.000, -0.004), Vector3(-0.58, 0.68, -0.46), -0.05, [0.7, 0.6, 0.4]],
	"first": [Vector3(0.012, 0.004, 0.004), Vector3(-0.55, 0.66, -0.52), -0.1, [0.6, 0.5, 0.4]],
	"last": [Vector3(0.012, 0.004, 0.000), Vector3(-0.55, 0.66, -0.50), -0.1, [0.6, 0.5, 0.4]],
	"map": [Vector3(0.004, 0.040, -0.004), Vector3(-0.55, 0.72, -0.42), 0.0, [0.9, 0.6, 0.4]],
}
const PALM := Vector3(-0.68, -0.55, 0.50)
const SHUT := 1.42                ## radians each strip of a folded sheet stands up

static var _made := {}

var which := ""
var size := Vector2(0.2, 0.15)
var wide := 0.2                  ## between the edges he holds it by
var over: ShaderMaterial         ## the page he reads
var _shut := 0.0
var _mats: Array[ShaderMaterial] = []


static func made(kind: String) -> RunSheet:
	var s := RunSheet.new()
	s.which = kind
	s.name = "Page_" + kind
	if kind == "door":
		s.size = Vector2(CHALK.z, CHALK.w)
		s._door()
		return s
	var units: Vector2 = RunPage.SHEETS[kind].size
	var high: float = TALL[kind]
	s.size = Vector2(high * units.x / units.y, high)
	s.wide = s.size.x
	match kind:
		"pad":
			s._pad()
		"first", "last":
			s._book()
		"list":
			s._page(kind, func(x: float, y: float) -> float:
				var third := absf(fposmod((y + 1.0) * 1.5, 2.0) - 1.0)
				return 0.0015 + 0.0075 * (1.0 - third) + 0.006 * pow(maxf(0.0, x * 0.6 - y * 0.4), 3.0))
		"scrap":
			s._page(kind, func(x: float, y: float) -> float:
				return 0.001 + 0.013 * pow((1.0 - y) * 0.5, 2.0) * (0.35 + 0.65 * absf(x)) + 0.0035 * sin(x * 2.6 + 0.6) * (1.0 - y) * 0.5 + 0.0016 * sin(x * 9.0 + y * 7.0))
		"order":
			s._page(kind, func(x: float, y: float) -> float:
				return 0.001 + 0.016 * pow((1.0 - y) * 0.5, 2.2) * (0.25 + 0.75 * x * x) + 0.0030 * (1.0 - absf(x)) * (1.0 - y) * 0.5 + 0.0012 * sin(y * 8.0 + x * 3.0))
		"map":
			s._page(kind, func(x: float, y: float) -> float:
				var f := absf(fposmod((x + 1.0) * 2.0, 2.0) - 1.0)
				return 0.0015 + 0.0055 * (1.0 - f) * (0.55 + 0.45 * sin(x * 5.0 + 1.0)) + 0.0025 * (1.0 - absf(y)) + 0.0015 * sin(x * 11.0 + y * 3.0), 64, 26)
	return s


## How far it can be seen without a lamp: 1 as he holds it to read.
func light(k: float) -> void:
	for m in _mats:
		if m.get_shader_parameter("where") != null:
			m.set_shader_parameter("lift", 0.60 * k)
		else:
			m.set_shader_parameter("lift", Vector3(0.62, 0.60, 0.56) * k)


## Folded up along the folds it has (the map): 1 shut, 0 flat.
func folded(how: float) -> void:
	if how != _shut:
		_shut = how
		over.set_shader_parameter("shut", how)


## Where a spot on the page is: p in RunPage's units.
func spot(p: Vector2) -> Vector3:
	var u := p / (RunPage.SHEETS[which].size as Vector2)
	return Vector3((u.x - 0.5) * size.x, (0.5 - u.y) * size.y, 0.004)


## His hand on its edge, in the sheet's own frame: [where the palm is, where the
## fingers point, where the palm looks, how far it is closed, and each joint of his thumb].
func grip(side: String) -> Array:
	var s := 1.0 if side == "r" else -1.0
	var g: Array = GRIPS.get(which, GRIPS.order)
	var at: Vector3 = g[0]
	var fingers: Vector3 = g[1]
	var x := wide * 0.5 * cos(_shut * SHUT) + at.x
	return [Vector3(s * x, at.y - size.y * 0.5, at.z), fingers * Vector3(s, 1, 1), PALM * Vector3(s, 1, 1), g[2], g[3]]


# ================================================================ paper

static func _paper(kind: String) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://scripts/ridge/run/run_sheet.gdshader")
	m.set_shader_parameter("page", RunPage.tex(kind))
	if kind == "map":
		m.set_shader_parameter("back", Vector3(0.40, 0.35, 0.26))
	return m


func _own(m: ShaderMaterial) -> ShaderMaterial:
	_mats.append(m)
	return m


func _put(mesh: Mesh, m: Material, at := Vector3.ZERO, shade := true) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = mesh
	n.material_override = m
	n.position = at
	if not shade:
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(n)
	return n


## One loose sheet. lies: how far it stands off what it lies on, at x and y from -1 to 1.
func _page(kind: String, lies: Callable, nx := 36, ny := 24) -> void:
	if not _made.has(kind):
		_made[kind] = _skin(size, lies, nx, ny)
	over = _own(_paper(kind))
	_put(_made[kind], over)


static func _skin(far: Vector2, lies: Callable, nx: int, ny: int) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)
	for j in ny + 1:
		for i in nx + 1:
			var x := 2.0 * i / nx - 1.0
			var y := 1.0 - 2.0 * j / ny
			st.set_uv(Vector2(float(i) / nx, float(j) / ny))
			st.add_vertex(Vector3(x * far.x * 0.5, y * far.y * 0.5, lies.call(x, y)))
	for j in ny:
		for i in nx:
			var a := j * (nx + 1) + i
			for k: int in [a, a + 1, a + nx + 1, a + 1, a + nx + 2, a + nx + 1]:
				st.add_index(k)
	st.generate_normals()
	return st.commit()


## The edges round a stack of leaves: `line` its outline, from z0 to z1 at each point.
static func _edges(line: Array) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var along := 0.0
	for i in line.size() - 1:
		var a: Array = line[i]
		var b: Array = line[i + 1]
		var p: Vector2 = a[0]
		var q: Vector2 = b[0]
		var far := along + p.distance_to(q) * 20.0
		var n := Vector3(q.y - p.y, p.x - q.x, 0.0).normalized()
		var quad := [[Vector3(p.x, p.y, a[1]), Vector2(along, 0)], [Vector3(p.x, p.y, a[2]), Vector2(along, 1)], [Vector3(q.x, q.y, b[2]), Vector2(far, 1)], [Vector3(q.x, q.y, b[1]), Vector2(far, 0)]]
		for k: int in [0, 1, 2, 0, 2, 3]:
			st.set_normal(n)
			st.set_uv(quad[k][1])
			st.add_vertex(quad[k][0])
		along = far
	return st.commit()


func _leaves(col: Color, many: float) -> ShaderMaterial:
	return _own(CineKit.shader_mat(LEAVES, {"col": Vector3(col.r, col.g, col.b), "many": many}).duplicate())


# ================================================================ the signal trooper's pad

func _pad() -> void:
	const THICK := 0.0095
	var w := size.x * 0.5
	var h := size.y * 0.5
	if not _made.has("pad"):
		_made.pad = _skin(size, func(x: float, y: float) -> float:
			# (the top leaf has been folded back so often that its foot stands up)
			return 0.0004 + 0.0070 * pow((1.0 - y) * 0.5, 3.0) * (0.35 + 0.65 * smoothstep(-0.6, 1.0, x)) + 0.0006 * sin(x * 6.0 + y * 4.0), 36, 24)
		_made.pad_under = _skin(size - Vector2(0.003, 0.0015), func(x: float, y: float) -> float:
			return 0.0024 * pow((1.0 - y) * 0.5, 4.0) * (0.5 - 0.5 * x), 16, 10)
		var o := size * 0.5 - Vector2(0.0015, 0.0008)
		_made.pad_edges = _edges([[Vector2(-o.x, -o.y), -THICK, 0.0], [Vector2(o.x, -o.y), -THICK, 0.0], [Vector2(o.x, o.y), -THICK, 0.0], [Vector2(-o.x, o.y), -THICK, 0.0], [Vector2(-o.x, -o.y), -THICK, 0.0]])
		# the wire through its head
		var ring := TorusMesh.new()
		ring.inner_radius = 0.0068
		ring.outer_radius = 0.0084
		ring.rings = 22
		ring.ring_segments = 7
		var st := SurfaceTool.new()
		for i in 23:
			var x := ((37.0 + i * 37.5) / 900.0 - 0.5) * size.x
			var turn := Basis(Vector3.BACK, PI / 2.0 + 0.10 * sin(i * 2.3)) * Basis(Vector3.RIGHT, 0.0)
			st.append_from(ring, 0, Transform3D(turn, Vector3(x, h - 0.0010, -THICK * 0.5 + 0.0006)))
		_made.pad_wire = st.commit()
	over = _own(_paper("pad"))
	_put(_made.pad, over)
	var under := StandardMaterial3D.new()
	under.albedo_color = Color("9c957f")
	under.albedo_texture = load(VetKit.GRIME)
	under.roughness = 0.95
	_put(_made.pad_under, under, Vector3(0, 0, -0.0002))
	_put(_made.pad_edges, _leaves(Color("a79f86"), 24.0))
	VetKit.box(self, Vector3(size.x + 0.004, size.y + 0.002, 0.0018), Vector3(0, -0.001, -THICK - 0.0009), VetKit.worn(Color("5d5440"), 0.3, 0.9, 0.9, 0.0, 0.0))
	_put(_made.pad_wire, VetKit.worn(Color("8a8c8c"), 0.2, 0.7, 0.35, 0.8, 0.0))
	wide = w * 2.0


## What it was written with: six sides of worn paint, a sharpened end, a
## chewed one. Its point is the origin, and it lies along +y.
static func pencil() -> Node3D:
	var n := Node3D.new()
	n.name = "Pencil"
	var paint := VetKit.worn(Color("5b2a1e"), 0.06, 0.9, 0.5, 0.0, 0.0)
	var wood := VetKit.worn(Color("b58f62"), 0.05, 0.6, 0.9, 0.0, 0.0)
	var lead := StandardMaterial3D.new()
	lead.albedo_color = Color("26272b")
	lead.metallic = 0.35
	lead.roughness = 0.45
	VetKit.lathe(n, [[0.0, 0.0], [0.0005, 0.0008], [0.0011, 0.0062]], lead, Vector3.ZERO, 12)
	VetKit.lathe(n, [[0.0011, 0.0062], [0.0036, 0.0205]], wood, Vector3.ZERO, 12)
	VetKit.lathe(n, [[0.0037, 0.0200], [0.0039, 0.0215], [0.0039, 0.1180]], paint, Vector3.ZERO, 6)
	VetKit.lathe(n, [[0.0040, 0.1172], [0.0042, 0.1180], [0.0040, 0.1200], [0.0042, 0.1222], [0.0040, 0.1244], [0.0042, 0.1262], [0.0036, 0.1270]], VetKit.worn(Color("8d7a45"), 0.1, 0.8, 0.4, 0.7, 0.0), Vector3.ZERO, 14)
	VetKit.lathe(n, [[0.0036, 0.1268], [0.0037, 0.1320], [0.0028, 0.1352], [0.0, 0.1358]], VetKit.worn(Color("6d4a44"), 0.05, 0.9, 0.9, 0.0, 0.0), Vector3.ZERO, 14)
	return n


## Hammered through a page into what's behind it. The page is at the origin.
static func nail() -> Node3D:
	var n := Node3D.new()
	n.name = "Nail"
	var iron := VetKit.worn(Color("5b4a3f"), 0.05, 0.9, 0.6, 0.7, 0.0)
	VetKit.lathe(n, [[0.0, -0.022], [0.0014, -0.018], [0.0015, 0.0052]], iron, Vector3.ZERO, 10)
	VetKit.lathe(n, [[0.0015, 0.0050], [0.0046, 0.0050], [0.0050, 0.0060], [0.0044, 0.0072], [0.0, 0.0076]], iron, Vector3.ZERO, 16)
	for c: Node3D in n.get_children():
		c.rotation = Vector3(PI / 2.0 - 0.16, 0.06, 0.0)
	return n


# ================================================================ the watch log

## Open on its table: the page he reads on the right, the one before it on the
## left, what is left of the book under both.
func _book() -> void:
	var leaf := size
	var thick := {-1.0: 0.007, 1.0: 0.017} if which == "first" else {-1.0: 0.020, 1.0: 0.0035}
	var cloth := VetKit.worn(Color("37402f"), 0.22, 1.0, 0.9, 0.0, 0.0)
	var edge := _leaves(Color("b0a488"), 30.0)
	for s: float in [-1.0, 1.0]:
		var t: float = thick[s]
		var key := "%s%d" % [which, int(s)]
		if not _made.has(key):
			_made[key] = [_book_page(leaf, s, t), _book_block(leaf, s, t)]
		var m := _own(_paper(which if s > 0.0 else which + "_l"))
		_put(_made[key][0], m)
		if s > 0.0:
			over = m
		_put(_made[key][1], edge)
		var board := VetKit.box(self, Vector3(leaf.x + 0.007, leaf.y + 0.011, 0.0032), Vector3(s * (leaf.x + 0.007) * 0.5 + s * 0.003, 0.0, 0.0016), cloth)
		board.rotation.y = -s * 0.018
	VetKit.box(self, Vector3(0.016, leaf.y + 0.011, 0.0024), Vector3(0, 0, 0.0009), VetKit.worn(Color("2a3126"), 0.22, 1.0, 0.9, 0.0, 0.0))
	wide = leaf.x * 2.0 + 0.012
	# (what he wants to see is both pages)
	size = Vector2(leaf.x * 2.0, leaf.y)


## It comes up out of the fold in a round, and falls a little to its edge.
static func _lies(u: float, t: float) -> float:
	return 0.0040 + t * (1.0 - exp(-u * 9.0)) * (1.0 - 0.16 * u * u) + 0.0016 * sin(u * PI)


static func _book_page(leaf: Vector2, s: float, t: float) -> ArrayMesh:
	var m := _skin(leaf, func(x: float, y: float) -> float:
		var u := 0.5 + 0.5 * x * s
		return _lies(u, t) + 0.0045 * pow(maxf(0.0, u - 0.55 - 0.25 * y), 2.0), 40, 14)
	var st := SurfaceTool.new()
	st.append_from(m, 0, Transform3D(Basis(), Vector3(s * leaf.x * 0.5, 0, 0)))
	return st.commit()


static func _book_block(leaf: Vector2, s: float, t: float) -> ArrayMesh:
	var line := []
	var h := leaf.y * 0.5 - 0.0008
	for i in 13:
		var u := i / 12.0
		line.append([Vector2(s * u * leaf.x * 0.996, -h), 0.003, _lies(u, t) - 0.0005])
	line.append([Vector2(s * leaf.x * 0.996, h), 0.003, _lies(1.0, t) - 0.0005])
	for i in 12:
		var u := 1.0 - (i + 1) / 12.0
		line.append([Vector2(s * u * leaf.x * 0.996, h), 0.003, _lies(u, t) - 0.0005])
	if s < 0.0:
		line.reverse()
	return _edges(line)


# ================================================================ the dugout door

## Six planks, two ledges and a brace behind them, strap hinges and a latch.
func _door() -> void:
	const ROW := [0.172, 0.158, 0.176, 0.164, 0.160, 0.158]
	if not _made.has("door"):
		var st := SurfaceTool.new()
		var x := -DOOR.x * 0.5
		for i in ROW.size():
			var w: float = ROW[i]
			var long := DOOR.y - 0.014 * float((i * 5) % 3)
			var up := Basis(Vector3.BACK, PI / 2.0)
			st.append_from(RunTimber.plank(Vector3(long, 0.026, w), _straight(60 + i), 0.25), 0, Transform3D(up * Basis(Vector3.RIGHT, PI / 2.0), Vector3(x + w * 0.5, DOOR.y * 0.5 + 0.010, 0.0)))
			x += w
		_made.door = st.commit()
		var b := SurfaceTool.new()
		for y: float in [0.34, 1.56]:
			b.append_from(RunTimber.plank(Vector3(0.92, 0.024, 0.13), 70 + int(y * 10.0), 0.3), 0, Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(0, y, -0.026)))
		b.append_from(RunTimber.plank(Vector3(1.36, 0.022, 0.12), 77, 0.3), 0, Transform3D(Basis(Vector3.BACK, 0.90) * Basis(Vector3.RIGHT, PI / 2.0), Vector3(0, 0.95, -0.026)))
		_made.door_back = b.commit()
	var m := ShaderMaterial.new()
	m.shader = load("res://scripts/ridge/run/run_chalk.gdshader")
	m.set_shader_parameter("skin", load("res://assets/env/trench/old_planks_02_albedo.jpg"))
	m.set_shader_parameter("skin_normal", load("res://assets/env/trench/old_planks_02_normal.jpg"))
	m.set_shader_parameter("grime", load("res://assets/ground/dirt_floor_albedo.jpg"))
	m.set_shader_parameter("chalk", RunPage.tex("door"))
	m.set_shader_parameter("where", CHALK)
	over = _own(m)
	_put(_made.door, over)
	_put(_made.door_back, _wood())
	var iron := VetKit.worn(Color("3b332d"), 0.35, 1.0, 0.7, 0.55, 0.0)
	for y: float in [0.34, 1.77]:
		# (a strap that narrows, its pin, four bolts)
		VetKit.box(self, Vector3(0.22, 0.044, 0.005), Vector3(-0.375, y, 0.0165), iron)
		VetKit.box(self, Vector3(0.20, 0.030, 0.005), Vector3(-0.17, y, 0.0165), iron)
		VetKit.ball(self, Vector3(-0.065, y, 0.0165), 0.018, iron, 14).scale.z = 0.25
		VetKit.rod(self, Vector3(-0.497, y - 0.038, 0.014), Vector3(-0.497, y + 0.038, 0.014), 0.011, iron)
		for bx: float in [-0.45, -0.34, -0.22, -0.12]:
			VetKit.ball(self, Vector3(bx, y, 0.0195), 0.0080, iron, 10).scale.z = 0.55
	# the latch
	VetKit.box(self, Vector3(0.050, 0.17, 0.005), Vector3(0.435, 0.52, 0.0165), iron)
	VetKit.cable(self, [Vector3(0.435, 0.455, 0.018), Vector3(0.435, 0.462, 0.050), Vector3(0.435, 0.500, 0.060), Vector3(0.435, 0.545, 0.060), Vector3(0.435, 0.580, 0.048), Vector3(0.435, 0.588, 0.018)], 0.0065, iron)
	VetKit.box(self, Vector3(0.16, 0.026, 0.008), Vector3(0.44, 0.615, 0.022), iron, Vector3(0, 0, -3))
	VetKit.box(self, Vector3(0.018, 0.058, 0.016), Vector3(0.408, 0.615, 0.024), iron)


## What it hangs on: two pins with their plates on the post.
static func hooks() -> Node3D:
	var n := Node3D.new()
	var iron := VetKit.worn(Color("3b332d"), 0.35, 1.0, 0.7, 0.55, 0.0)
	for y: float in [0.34, 1.77]:
		VetKit.rod(n, Vector3(-0.498, y - 0.075, 0.014), Vector3(-0.498, y + 0.050, 0.014), 0.0065, iron)
		VetKit.box(n, Vector3(0.085, 0.016, 0.016), Vector3(-0.538, y - 0.064, 0.014), iron)
		VetKit.box(n, Vector3(0.010, 0.150, 0.046), Vector3(-0.566, y - 0.064, 0.014), iron)
		for b: float in [-0.115, -0.013]:
			VetKit.ball(n, Vector3(-0.560, y + b, 0.014), 0.0075, iron, 10)
	return n


# ================================================================ what they lie on

## A seed from there on for a plank that isn't bent: a page has to lie on it, or words run over it.
static func _straight(n: int) -> int:
	var r := RandomNumberGenerator.new()
	while true:
		r.seed = n
		if absf(r.randf() - 0.5) < 0.04:
			break
		n += 1000
	return n


## Sawn planks nailed up in the trench, its foot at the origin: a "table" for
## the map, or a "crate" to put a book on.
static func stand(what: String) -> MeshInstance3D:
	if not _made.has(what):
		var st := SurfaceTool.new()
		var put := func(size_: Vector3, at: Vector3, turn: Basis, n: int, dirt := 0.2) -> void:
			st.append_from(RunTimber.plank(size_, n, dirt), 0, Transform3D(turn, at))
		var up := Basis(Vector3.BACK, PI / 2.0)
		if what == "table":
			for i in 5:
				put.call(Vector3(1.24 + 0.03 * ((i * 3) % 4), 0.034, 0.142), Vector3(0.012 * (i % 3) - 0.01, STAND.table - 0.017, (i - 2) * 0.147), Basis(), _straight(100 + i))
			for x: float in [-0.52, 0.52]:
				put.call(Vector3(0.70, 0.034, 0.085), Vector3(x, STAND.table - 0.052, 0.0), Basis(Vector3.UP, PI / 2.0), 110 + int(x * 10.0))
				for z: float in [-0.29, 0.29]:
					put.call(Vector3(STAND.table - 0.03, 0.072, 0.072), Vector3(x, (STAND.table - 0.03) * 0.5 - 0.01, z), up, 120 + int(x * 10.0 + z * 20.0), 0.45)
				put.call(Vector3(0.60, 0.024, 0.09), Vector3(x + signf(x) * 0.046, 0.22, 0.0), Basis(Vector3.UP, PI / 2.0) * Basis(Vector3.RIGHT, PI / 2.0), 130 + int(x * 10.0), 0.5)
			put.call(Vector3(1.10, 0.024, 0.09), Vector3(0.0, 0.42, -0.332), Basis(Vector3.BACK, 0.36) * Basis(Vector3.RIGHT, PI / 2.0), 140, 0.4)
		else:
			var h: float = STAND.crate
			for i in 3:
				var y := 0.055 + i * (h - 0.03) / 3.0 + 0.005
				for z: float in [-0.205, 0.205]:
					put.call(Vector3(0.70, 0.020, 0.118), Vector3(0, y, z), Basis(Vector3.RIGHT, PI / 2.0), 150 + i + int(z * 20.0), 0.35)
				for x: float in [-0.341, 0.341]:
					put.call(Vector3(0.39, 0.020, 0.118), Vector3(x, y, 0), Basis(Vector3.UP, PI / 2.0) * Basis(Vector3.RIGHT, PI / 2.0), 160 + i + int(x * 20.0), 0.35)
			for i in 4:
				put.call(Vector3(0.72, 0.020, 0.106), Vector3(0.004 * (i % 2), h - 0.010, (i - 1.5) * 0.109), Basis(), _straight(170 + i))
			for x: float in [-0.27, 0.27]:
				put.call(Vector3(h - 0.03, 0.022, 0.075), Vector3(x, h * 0.5 - 0.006, 0.226), up * Basis(Vector3.RIGHT, PI / 2.0), 180 + int(x * 10.0), 0.4)
				put.call(Vector3(h - 0.03, 0.022, 0.075), Vector3(x, h * 0.5 - 0.006, -0.226), up * Basis(Vector3.RIGHT, PI / 2.0), 185 + int(x * 10.0), 0.4)
		_made[what] = st.commit()
	var n := MeshInstance3D.new()
	n.name = what.capitalize()
	n.mesh = _made[what]
	n.material_override = _wood()
	return n


## The planks of the mine, without the light they have of their own down there.
static func _wood() -> Material:
	if not _made.has("wood"):
		_made.wood = RunTimber.skin("plank").duplicate()
		(_made.wood as ShaderMaterial).set_shader_parameter("dark", 0.05)
	return _made.wood


const STAND := {"table": 0.80, "crate": 0.41}      ## metres high
