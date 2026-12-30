class_name TrenchView
extends Node3D
## What stands in and along the trenches of a field (Trenches): boarded walls,
## sandbags on the lip, duckboards, ladders, dugouts, wire in front, and the
## water in the low places. The pieces are our own (assets/env/trench).

const KIT := "res://assets/env/trench/trench.glb"
const WOOD := "res://assets/env/trench/wood.glb"       # the dead trees (tools/dead_wood.py)
const DIR := "res://assets/env/trench/%s_%s.jpg"
const WALLS := ["wall_boards_a", "wall_boards_b", "wall_boards_c", "wall_upright_a", "wall_upright_b", "wall_iron_a", "wall_iron_b", "wall_broken"]
const ODDS := [5, 5, 5, 2, 2, 3, 2, 2]
const BAGS := ["bags_a", "bags_b", "bags_c", "bags_d"]
## How far they stand up over the lip, sunk into it as they are: a man in the
## trench fires over them, and climbs out over them.
const TOPS := {"bags_a": 0.27, "bags_b": 0.27, "bags_c": 0.17, "bags_d": 0.28, "dugout": 0.33}
const SUNK := {"bags_a": 0.02, "bags_b": 0.03, "bags_c": -0.02, "bags_d": 0.13}
const BOARDS := 0.14        # how far the boards stand into the trench
const STEP := Vector3(0.84, 0.29, 0.39)      # a fire step: half as long as this, this high, this far in from the wall
const DUCKS := ["duck_a", "duck_a", "duck_b", "duck_c"]
const TRODDEN := 0.34       # the wire men run over is this flat (beyond the field it stands)
const FIELD_WATER := -0.1   # the puddles stand this high
## surface of the kit -> its picture, and how it takes the light
const SKINS := {
	"trench_wood": {"skin": "old_planks_02", "tint": "dcc8ae", "desat": 0.2, "soak": 0.45},
	"trench_log": {"file": "res://assets/ground/bark_brown_02_%s.jpg", "tint": "b0a494", "desat": 0.45, "soak": 0.5},
	"trench_iron": {"skin": "worn_corrugated_iron", "tint": "a89888", "desat": 0.2, "metal": 0.2, "rough": 0.6, "soak": 0.5},
	"trench_bag": {"skin": "hessian_230", "tint": "e0d0ae", "desat": 0.2, "soak": 0.35, "clean": 0.3},
	"trench_steel": {"plain": 1.0, "tint": "3c342e", "metal": 0.25, "rough": 0.55, "soak": 0.3},
	"trench_dark": {"plain": 1.0, "tint": "050505", "soak": 0.0},
	"trench_cloth": {"plain": 1.0, "tint": "6a614c", "soak": 0.6},
}

static var _meshes := {}
static var _mats := {}

var tops := {}                # [tile, the side of it] -> how far the lip stands up there (TOPS)
var ladders := {}             # ... -> how far from the middle of it a ladder stands (metres along TrenchView.along)
var steps := {}               # ... -> true: a fire step
var walls := {}               # ... -> the piece that stands there
var _room := {}               # tile -> room()
var _lots := {}               # piece -> [Transform3D]
var _dug: Trenches
var _land: Callable           # the ground without the trenches


static func has() -> bool:
	return ResourceLoader.exists(KIT)


static func skin(name_: String) -> ShaderMaterial:
	if _mats.has(name_):
		return _mats[name_]
	var s: Dictionary = SKINS.get(name_, SKINS.trench_wood)
	var m := ShaderMaterial.new()
	m.resource_name = name_
	m.shader = load("res://scripts/battle/trench.gdshader")
	if s.has("skin") or s.has("file"):
		for part in ["albedo", "normal"]:
			m.set_shader_parameter("skin" if part == "albedo" else "skin_normal", load(DIR % [s.skin, part] if s.has("skin") else String(s.file) % part))
	m.set_shader_parameter("mud", load("res://assets/ground/brown_mud_02_albedo.jpg"))
	var c := Color(String(s.tint))
	m.set_shader_parameter("tint", Vector3(c.r, c.g, c.b))
	for k in ["desat", "size", "plain", "rough", "metal", "soak", "clean"]:
		if s.has(k):
			m.set_shader_parameter(k, float(s[k]))
	_mats[name_] = m
	return m


## A piece of the kit, with its materials on.
static func mesh(piece: String) -> Mesh:
	if _meshes.is_empty():
		for file: String in [KIT, WOOD]:
			var root: Node = (load(file) as PackedScene).instantiate()
			for mi: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
				var m := mi.mesh.duplicate() as ArrayMesh
				for i in m.get_surface_count():
					var had := m.surface_get_material(i)
					m.surface_set_material(i, skin(String(had.resource_name) if had != null else "trench_wood"))
				_meshes[String(mi.name)] = m
			root.free()
	return _meshes.get(piece)


## One piece by itself (a dead trunk on a tile of the field).
static func one(piece: String) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh(piece)
	return mi


## A dead tree on a tile of the field.
static func trunk(piece: String, rng: RandomNumberGenerator) -> Node3D:
	var n := Node3D.new()
	var mi := one(piece)
	mi.rotation.y = rng.randf() * TAU
	mi.scale = Vector3.ONE * rng.randf_range(0.9, 1.15)
	n.add_child(mi)
	return n


## What is left of the forest round the field. free.call(p) = how high the
## ground is there, NAN where nothing may stand.
const LOW_WOOD := ["trunk_low", "trunk_mid", "trunk_stub", "trunk_low", "trunk_fallen", "trunk_mid"]
const HIGH_WOOD := ["trunk_high", "trunk_thin", "trunk_tall", "trunk_split", "trunk_lean", "trunk_snapped", "trunk_high", "trunk_thin", "trunk_tall", "trunk_mid", "trunk_stub", "trunk_fallen"]
const LIES := {"trunk_fallen": 5.2, "trunk_snapped": 2.9}      # how far off its other end is on the ground (metres)
const APART := 6.0          # never two of a kind closer than this

static func wood(root: Node3D, count: int, rng: RandomNumberGenerator, inner: Vector2, free: Callable) -> void:
	var lots := {}
	var drift := FastNoiseLite.new()
	drift.seed = rng.randi()
	drift.frequency = 0.045
	var tries := count * 10
	while count > 0 and tries > 0:
		tries -= 1
		var p := Vector3(rng.randf_range(-44, 44), 0, rng.randf_range(-44, 30))
		if absf(p.x) < inner.x + 1.0 and absf(p.z) < inner.y + 1.0 or rng.randf() > smoothstep(-0.3, 0.3, drift.get_noise_2d(p.x, p.z)):
			continue
		var y: float = free.call(p)
		if is_nan(y):
			continue
		p.y = y - 0.05
		# (low on the camera's side)
		var kinds: Array = LOW_WOOD if p.z > inner.y - 4.0 else HIGH_WOOD
		var piece := ""
		for k in 6:
			var may: String = kinds[rng.randi() % kinds.size()]
			if not (lots.get(may, []) as Array).any(func(t: Transform3D) -> bool: return Vector2(t.origin.x - p.x, t.origin.z - p.z).length() < APART):
				piece = may
				break
		if piece == "":
			continue
		var turn := Basis(Vector3.UP, rng.randf() * TAU)
		var grow := rng.randf_range(0.8, 1.25)
		var high := grow * rng.randf_range(0.8, 1.35)
		if LIES.has(piece):
			var end: Vector3 = p + turn.x * float(LIES[piece]) * grow
			var there: float = free.call(end)
			if is_nan(there) or absf(there - y) > 1.6 or absf(end.x) < inner.x + 1.5 and absf(end.z) < inner.y + 1.5:
				continue
			turn = turn * Basis(Vector3.BACK, atan2(there - y, float(LIES[piece]) * grow))
			high = grow
		else:
			var tips := 0.32 if rng.randf() < 0.16 else 0.09
			turn = turn * Basis.from_euler(Vector3(rng.randf_range(-tips, tips), 0, rng.randf_range(-tips, tips)))
			# (no root hangs in the air on a slope or where it leans: it is that much deeper in the ground)
			var hangs := 0.0
			for d: Vector3 in [Vector3.RIGHT, Vector3.LEFT, Vector3.BACK, Vector3.FORWARD]:
				var foot := p + turn * d * 1.2 * grow
				var there: float = free.call(foot)
				if not is_nan(there):
					hangs = maxf(hangs, foot.y - there)
			p.y -= minf(hangs, 0.6)
		if not lots.has(piece):
			lots[piece] = []
		lots[piece].append(Transform3D(turn.scaled_local(Vector3(grow, high, grow)), p))
		count -= 1
	for piece in lots:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = mesh(piece)
		mm.instance_count = lots[piece].size()
		for i in lots[piece].size():
			mm.set_instance_transform(i, lots[piece][i])
		var node := MultiMeshInstance3D.new()
		node.multimesh = mm
		root.add_child(node)


## How deep in the mud he is who stands there: 0 at the edge of it, 1 well in.
static func soft(dug: Trenches, x: float, z: float) -> float:
	var c := dug.tile(x, z)
	if not dug.mud.has(c):
		return 0.0
	var at := Vector2(x, z) - dug.mid(c)
	var gap := 0.3
	for d: Vector2i in Trenches.DIRS8:
		if not dug.mud.has(c + d):
			gap = minf(gap, Vector2(Trenches.CELL * 0.5 - at.x * d.x if d.x != 0 else 0.0, Trenches.CELL * 0.5 - at.y * d.y if d.y != 0 else 0.0).length())
	return smoothstep(0.0, 0.3, gap)


## Where the deep mud lies, for the ground's own shader: red, GRAIN pixels to a
## tile, its corners worn off. `wet`: where water stands (_wet) - green is how
## high, blue that there is some, fading out round it.
const GRAIN := 4
const LOWEST := 2.0         # metres under 0 that green can say
static func slough(dug: Trenches, ground: ShaderMaterial, wet := []) -> void:
	if dug.mud.is_empty():
		return
	var lo := Vector2i(999, 999)
	var hi := -lo
	for c: Vector2i in dug.mud:
		lo = lo.min(c)
		hi = hi.max(c)
	for w in wet:
		lo = lo.min(dug.tile(w[0].position.x, w[0].position.y))
		hi = hi.max(dug.tile(w[0].end.x, w[0].end.y))
	lo -= Vector2i.ONE
	var size := hi + Vector2i(2, 2) - lo
	var mud := Image.create(size.x * GRAIN, size.y * GRAIN, false, Image.FORMAT_R8)
	for c: Vector2i in dug.mud:
		var k := (c - lo) * GRAIN
		mud.fill_rect(Rect2i(k, Vector2i.ONE * GRAIN), Color.WHITE)
		for d: Vector2i in Trenches.DIRS8:
			if d.x != 0 and d.y != 0 and not dug.mud.has(c + Vector2i(d.x, 0)) and not dug.mud.has(c + Vector2i(0, d.y)):
				var on := k + Vector2i(GRAIN - 1 if d.x > 0 else 0, GRAIN - 1 if d.y > 0 else 0)
				mud.set_pixelv(on, Color.BLACK)
				mud.set_pixelv(on - Vector2i(d.x, 0), Color(0.45, 0, 0))
				mud.set_pixelv(on - Vector2i(0, d.y), Color(0.45, 0, 0))
	_soften(mud, 2)
	var at := dug.mid(lo) - Vector2.ONE * Trenches.CELL * 0.5
	var stands := Image.create(mud.get_width(), mud.get_height(), false, Image.FORMAT_R8)
	var some := Image.create(mud.get_width(), mud.get_height(), false, Image.FORMAT_R8)
	for w in wet:
		var r: Rect2 = w[0]
		var from := Vector2i(((r.position - at) / Trenches.CELL * GRAIN).floor()) - Vector2i.ONE
		var to := Vector2i(((r.end - at) / Trenches.CELL * GRAIN).ceil()) + Vector2i.ONE
		stands.fill_rect(Rect2i(from, to - from), Color((float(w[1]) + LOWEST) / LOWEST, 0, 0))
		some.fill_rect(Rect2i(from + Vector2i.ONE, to - from - Vector2i.ONE * 2), Color.WHITE)
	_soften(some, 4)
	var a := mud.get_data()
	var b := stands.get_data()
	var c := some.get_data()
	var all := PackedByteArray()
	all.resize(a.size() * 3)
	for i in a.size():
		all[i * 3] = a[i]
		all[i * 3 + 1] = b[i]
		all[i * 3 + 2] = c[i]
	ground.set_shader_parameter("slough", ImageTexture.create_from_image(Image.create_from_data(mud.get_width(), mud.get_height(), false, Image.FORMAT_RGB8, all)))
	ground.set_shader_parameter("slough_at", Vector4(at.x, at.y, size.x * Trenches.CELL, size.y * Trenches.CELL))


static func _soften(im: Image, by: int) -> void:
	var n := im.get_size()
	im.resize(maxi(1, n.x / by), maxi(1, n.y / by), Image.INTERPOLATE_BILINEAR)
	im.resize(n.x, n.y, Image.INTERPOLATE_CUBIC)


## The earth on every side of the trenches and the bags on top of it, as boxes
## (Solid): a bolt ends in them, and a man keeps clear of them.
func earth() -> Array:
	var out := []
	for k in tops:
		var c: Vector2i = k[0]
		var d: Vector2i = k[1]
		var at := _dug.mid(c) + Vector2(d) * Trenches.CELL * 0.5
		var lies := Basis(Vector3.UP, atan2(float(d.x), float(d.y)))
		var lip: float = _land.call(at.x + d.x * 0.3, at.y + d.y * 0.3)
		out.append([Transform3D(lies, Vector3(at.x, lip - 0.8, at.y) - Vector3(d.x, 0.0, d.y) * (BOARDS - 0.3)), Vector3(Trenches.CELL, 1.6, 0.6)])
		if float(tops[k]) > 0.1:
			var high := snappedf(float(tops[k]) * 0.92, 0.01)
			out.append([Transform3D(lies, Vector3(at.x, lip + high * 0.5, at.y) + Vector3(d.x, 0.0, d.y) * 0.18), Vector3(Trenches.CELL, high, 0.3)])
	return out


## Along the wall on that side of a tile.
static func along(d: Vector2i) -> Vector2i:
	return Vector2i(-d.y, d.x)


## How high over the duckboards a boot is there: on a fire step, or 0.
func step_up(x: float, z: float) -> float:
	if steps.is_empty():
		return 0.0
	var c := _dug.tile(x, z)
	var at := Vector2(x, z) - _dug.mid(c)
	for d: Vector2i in Trenches.DIRS4:
		if steps.has([c, d]) and Trenches.CELL * 0.5 - at.dot(Vector2(d)) < STEP.z and absf(at.dot(Vector2(along(d)))) < STEP.x:
			return STEP.y
	return 0.0


## How far a tile of the trench is open from its middle, to the left, right, up
## and down (metres): to the boards, to a fire step, or on into the next tile.
func room(c: Vector2i) -> Vector4:
	if not _room.has(c):
		var out := Vector4.ONE * Trenches.CELL
		for i in 4:
			var d: Vector2i = Trenches.DIRS4[i]
			if not _dug.has(c + d):
				out[i] = Trenches.CELL * 0.5 - (STEP.z if steps.has([c, d]) else BOARDS)
		_room[c] = out
	return _room[c]


## How far that wall stands out where a man sits against it: `at` metres along it
## (TrenchView.along) from the middle of the tile, `half` to either side.
func sticks_out(c: Vector2i, d: Vector2i, at: float, half := 0.2) -> float:
	var m := mesh(String(walls.get([c, d], "")))
	var out := 0.0
	if m == null:
		return out
	for i in m.get_surface_count():
		for v: Vector3 in m.surface_get_arrays(i)[Mesh.ARRAY_VERTEX]:
			if v.y > 0.25 and v.y < 1.15 and absf(-v.x - at) < half:
				out = maxf(out, -v.z)
	return out


## Where along the wall a man stands who looks out over it: out of the way of a
## ladder (metres from the middle of the tile).
func clear_of_ladder(c: Vector2i, d: Vector2i) -> float:
	var at := float(ladders.get([c, d], 0.0))
	return -signf(at) * maxf(0.0, 0.78 - absf(at))


func _put(piece: String, at: Vector3, yaw: float, tilt := Vector3.ZERO, grow := 1.0) -> void:
	if not _lots.has(piece):
		_lots[piece] = []
	_lots[piece].append(Transform3D((Basis(Vector3.UP, yaw) * Basis.from_euler(tilt)).scaled(Vector3.ONE * grow), at))


## land.call(x, z) = how high the ground would lie there without any trench.
func build(dug: Trenches, land: Callable, rng: RandomNumberGenerator, taken: Callable) -> void:
	name = "TrenchView"
	_dug = dug
	_land = land
	var total := 0
	for o in ODDS:
		total += o
	for c: Vector2i in dug.cells:
		var whose: String = dug.cells[c]
		var m := dug.mid(c)
		var floor_y: float = float(land.call(m.x, m.y)) - dug.deep
		var open := []
		for d: Vector2i in Trenches.DIRS4:
			if dug.has(c + d):
				open.append(d)
		# Duckboards, along the way it runs, trodden down to where men's boots are.
		if rng.randf() < 0.86 and not dug.mud.has(c):
			var along := absf(Vector2(open[0]).x) > 0.5 if not open.is_empty() else false
			if open.size() > 1:
				along = open.filter(func(d): return d.x != 0).size() >= open.filter(func(d): return d.y != 0).size()
			_put(DUCKS[rng.randi() % DUCKS.size()], Vector3(m.x + rng.randf_range(-0.05, 0.05), floor_y - 0.085, m.y + rng.randf_range(-0.05, 0.05)), (0.0 if along else PI / 2) + PI * (rng.randi() % 2) + rng.randf_range(-0.04, 0.04))
		var foe := Vector2i.RIGHT if whose == "ours" else Vector2i.LEFT
		for d: Vector2i in Trenches.DIRS4:
			if dug.has(c + d):
				continue
			var at := m + Vector2(d) * Trenches.CELL * 0.5
			var yaw := atan2(float(d.x), float(d.y))
			var lip: float = land.call(at.x + d.x * 0.3, at.y + d.y * 0.3)
			var roll := rng.randi() % total
			var piece: String = WALLS[0]
			for i in WALLS.size():
				roll -= ODDS[i]
				if roll < 0:
					piece = WALLS[i]
					break
			if d == -foe and rng.randf() < 0.13 and open.size() == 2:
				piece = "dugout"
			_put(piece, Vector3(at.x, floor_y, at.y), yaw, Vector3(rng.randf_range(-0.02, 0.035), 0, 0))
			walls[[c, d]] = piece
			tops[[c, d]] = float(TOPS.get(piece, 0.0))
			if piece != "dugout":
				# Sandbags: thick towards the foe, here and there behind.
				var odds := 0.95 if d == foe else (0.45 if d == -foe else 0.75)
				if rng.randf() < odds:
					var bag: String = BAGS[rng.randi() % 4] if d == foe else BAGS[[1, 2, 2][rng.randi() % 3]]
					_put(bag, Vector3(at.x, lip - float(SUNK[bag]), at.y), yaw + rng.randf_range(-0.03, 0.03))
					tops[[c, d]] = float(TOPS[bag])
				if d == foe and rng.randf() < 0.16:
					# (to one side: the middle is where they climb out, and where a man stands who looks over it)
					var by := along(d)
					var hand := 1 if rng.randf() < 0.5 else -1
					if not dug.has(c + by * hand) and dug.has(c - by * hand):
						hand = -hand
					ladders[[c, d]] = hand * (0.6 if dug.has(c + by * hand) and not dug.has(c + by * hand + d) else 0.46)
					var aside := Vector2(by) * float(ladders[[c, d]])
					_put("ladder", Vector3(at.x + aside.x, floor_y, at.y + aside.y), yaw)
				elif d == foe and rng.randf() < 0.3:
					_put("step", Vector3(at.x, floor_y, at.y), yaw)
					steps[[c, d]] = true
		# A post on every inner corner.
		for a: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT]:
			for b: Vector2i in [Vector2i.UP, Vector2i.DOWN]:
				if dug.has(c + a) != dug.has(c + b) and rng.randf() < 0.6:
					continue
				var k := m + Vector2(a + b) * (Trenches.CELL * 0.5 - 0.05)
				if dug.has(c + a) and dug.has(c + b) and not dug.has(c + a + b):
					_put("post", Vector3(k.x, floor_y, k.y), rng.randf() * TAU)
	_wire(rng, taken)
	for piece in _lots:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = mesh(piece)
		mm.instance_count = _lots[piece].size()
		for i in _lots[piece].size():
			mm.set_instance_transform(i, _lots[piece][i])
		var node := MultiMeshInstance3D.new()
		node.multimesh = mm
		if piece.begins_with("wire"):
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(node)
	add_child(_water())


## Wire a few metres out in front of each line, with gaps in it. Where men come
## over it, it has been trodden into the ground long ago.
func _wire(rng: RandomNumberGenerator, taken: Callable) -> void:
	for whose in ["ours", "theirs"]:
		var out := 1 if whose == "ours" else -1
		var front := {}            # row -> the tile nearest the foe
		for c: Vector2i in _dug.of(whose) + _dug.cells.keys().filter(func(q): return q.y < 0 or q.y >= _dug.rows):
			if _dug.cells[c] != whose or c.x < 3 or c.x > _dug.cols - 5:
				continue
			if not front.has(c.y) or (c.x - int(front[c.y])) * out > 0:
				front[c.y] = c.x
		var y := -Trenches.PAST + 1
		while y < _dug.rows + Trenches.PAST - 2:
			if front.has(y) and front.has(y + 1) and rng.randf() < 0.72:
				var x: int = maxi(front[y] * out, front[y + 1] * out) * out
				var at := _dug.mid(Vector2i(x, y)) + Vector2(out * (2.55 * Trenches.CELL + rng.randf_range(-0.2, 0.3)), Trenches.CELL * 0.5)
				if not taken.call(at) and _dug.out_of(at.x, at.y) > 0.9:
					var wire := "wire_a" if rng.randf() < 0.5 else "wire_b"
					_put(wire, Vector3(at.x, _on_ground(at), at.y), PI / 2 + rng.randf_range(-0.16, 0.16), Vector3(rng.randf_range(-0.05, 0.05), 0, rng.randf_range(-0.05, 0.05)), rng.randf_range(0.95, 1.1))
					if y >= -1 and y < _dug.rows:
						_lots[wire][-1] = _lots[wire][-1].scaled_local(Vector3(1.0, TRODDEN, 1.15))
			y += 2


func _on_ground(at: Vector2) -> float:
	return float(_land.call(at.x, at.y)) + _dug.delta(at.x, at.y) - 0.03


## The water: the ground's own corners again, lying flat wherever the ground
## is lower than it. What would be no more than a wet spot is left out.
const LEAST := 0.06         # metres deep somewhere, or it isn't a puddle
const LEAST_WIDE := 0.5     # ... and this many square metres
var wet := []               # [Rect2, how high the water stands in it]: all there is outside the trenches

func _water() -> MeshInstance3D:
	var xs := _dug.lines(true, _dug.span.x, 1.0)
	var zs := _dug.lines(false, _dug.span.y, 1.0)
	var nx := xs.size()
	var high := _dug.high
	if high.size() != nx * zs.size():
		high = PackedFloat32Array()
		for z in zs:
			for x in xs:
				high.append(float(_land.call(x, z)) + _dug.delta(x, z))
	var pools := _pools()
	# How high it stands in each square of them (NONE: dry).
	var level := PackedFloat32Array()
	level.resize(nx * zs.size())
	level.fill(NONE)
	var dug := {}
	for iz in zs.size() - 1:
		for ix in nx - 1:
			var k := iz * nx + ix
			var mx := (xs[ix] + xs[ix + 1]) * 0.5
			var mz := (zs[iz] + zs[iz + 1]) * 0.5
			var stands := FIELD_WATER
			if _dug.sunk.has(_dug.tile(mx, mz)):
				continue            # a room with a floor
			if _dug.has(_dug.tile(mx, mz)):
				stands = -_dug.deep - 0.045 + float(_dug.flooded.get(_dug.tile(mx, mz), 0.0))
				dug[k] = true
			elif _dug.out_of(mx, mz) < Trenches.CUT_OUT + 0.02:
				continue
			else:
				var near := 1.4
				for h in pools:
					var t := Vector2(mx, mz).distance_to(h.at) / float(h.r)
					if t < near:
						near = t
						stands = h.level
			if minf(minf(high[k], high[k + 1]), minf(high[k + nx], high[k + nx + 1])) <= stands + 0.02:
				level[k] = stands
	_no_drops(level, high, xs, zs, dug)
	wet.clear()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for iz in zs.size() - 1:
		for ix in nx - 1:
			var k := iz * nx + ix
			var stands := level[k]
			if stands == NONE:
				continue
			if not dug.has(k):
				wet.append([Rect2(xs[ix], zs[iz], xs[ix + 1] - xs[ix], zs[iz + 1] - zs[iz]), stands])
			for q: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1)]:
				var i := ix + q.x
				var j := iz + q.y
				var deep := clampf(stands - high[j * nx + i] + 0.02, 0.0, 1.0)
				var steep := 0.0
				if not dug.has(k) and i > 0 and j > 0:
					# (its edge is never a cut: next to water that stands higher or lower it has run out)
					for o in [j * nx + i, j * nx + i - 1, (j - 1) * nx + i, (j - 1) * nx + i - 1]:
						if level[o] != stands:
							deep = 0.0 if level[o] != NONE else deep
					var i2 := mini(i + 1, nx - 1)
					var j2 := mini(j + 1, zs.size() - 1)
					steep = maxf(absf(high[j * nx + i2] - high[j * nx + i - 1]) / (xs[i2] - xs[i - 1]), absf(high[j2 * nx + i] - high[(j - 1) * nx + i]) / (zs[j2] - zs[j - 1]))
				st.set_color(Color(deep, clampf(steep, 0.0, 1.0), 0))
				st.set_normal(Vector3.UP)
				st.add_vertex(Vector3(xs[i], stands, zs[j]))
	var mi := MeshInstance3D.new()
	mi.name = "Water"
	mi.mesh = st.commit()
	var m := ShaderMaterial.new()
	m.shader = load("res://scripts/battle/mire_water.gdshader")
	m.render_priority = -109      # over the mud on a man (-110: his boots are down in it), under the fog, the tiles and everything else that lets light through
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


## How high it stands in every shell hole. Two that touch share one pool.
func _pools() -> Array:
	var out := []
	for h in _dug.holes:
		out.append({"at": h.at, "r": float(h.r), "level": float(_land.call(h.at.x, h.at.y)) - float(h.deep) * float(h.get("dry", 0.62))})
	for i in out.size():
		for j in i:
			if out[i].at.distance_to(out[j].at) < out[i].r + out[j].r:
				out[i].level = minf(out[i].level, out[j].level)
				out[j].level = out[i].level
	return out


## Takes out what is too small or too shallow to be a puddle.
const NONE := -99.0
func _no_drops(level: PackedFloat32Array, high: PackedFloat32Array, xs: PackedFloat32Array, zs: PackedFloat32Array, dug: Dictionary) -> void:
	var nx := xs.size()
	var seen := {}
	for from in level.size():
		if level[from] == NONE or dug.has(from) or seen.has(from):
			continue
		var all := [from]
		seen[from] = true
		var deep := 0.0
		var wide := 0.0
		var i := 0
		while i < all.size():
			var k: int = all[i]
			i += 1
			var under := 0
			for q in [k, k + 1, k + nx, k + nx + 1]:
				deep = maxf(deep, level[k] - high[q])
				under += int(high[q] < level[k])
			wide += (xs[k % nx + 1] - xs[k % nx]) * (zs[k / nx + 1] - zs[k / nx]) * under / 4.0
			for o in [k - 1, k + 1, k - nx, k + nx]:
				if o >= 0 and o < level.size() and level[o] == level[k] and not dug.has(o) and not seen.has(o):
					seen[o] = true
					all.append(o)
		if deep < LEAST or wide < LEAST_WIDE:
			for k in all:
				level[k] = NONE
