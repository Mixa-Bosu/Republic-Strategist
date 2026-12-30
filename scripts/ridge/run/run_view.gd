class_name RunView
extends TrenchView
## The planks, bags and duckboards of a trench that is deeper than a man
## (RunLand): two rows of wall one over the other, the upper one set back. It is
## cut into pieces, because no more than eight lamps shine on one mesh.

const RISE := 0.76               # how far the upper row stands over the lower one
const BACK := 0.07               # ... and behind it
const PIECE := 6                 # tiles
const LOW := ["wall_boards_a", "wall_boards_b", "wall_boards_c", "wall_upright_a", "wall_upright_b", "wall_iron_a", "wall_iron_b"]
const LOW_ODDS := [5, 5, 5, 3, 3, 2, 2]
const HIGH := ["wall_boards_a", "wall_boards_b", "wall_boards_c", "wall_iron_a", "wall_iron_b", "wall_broken", ""]
const HIGH_ODDS := [5, 5, 5, 3, 3, 1, 2]

var bare_walls := {}             ## tile -> true: nothing stands along its walls (a place that fills them itself)
var no_bags := {}                ## tile -> true: none on the lip there
var no_ducks := {}               ## tile -> true: no duckboards
var under := {}                  ## tile -> how much light gets there (a dugout): 0 to 1
var _lit := 1.0                  # ... at the piece that goes up now
var _backs: Array[Transform3D] = []
var _edges := {}                 # a mesh -> [Transform3D]: the boards that close those corners


static func _pick(from: Array, odds: Array, rng: RandomNumberGenerator) -> String:
	var all := 0
	for o: int in odds:
		all += o
	var r := rng.randi() % all
	for i in from.size():
		r -= int(odds[i])
		if r < 0:
			return from[i]
	return from[0]


func _put(piece: String, at: Vector3, yaw: float, tilt := Vector3.ZERO, grow := 1.0) -> void:
	super("%s|%d|%d|%.2f" % [piece, floori(at.x / (PIECE * Trenches.CELL)), floori(at.z / (PIECE * Trenches.CELL)), _lit], at, yaw, tilt, grow)


func build(dug: Trenches, land: Callable, rng: RandomNumberGenerator, taken: Callable) -> void:
	name = "TrenchView"
	_dug = dug
	_land = land
	for c: Vector2i in dug.cells:
		var m := dug.mid(c)
		var floor_y: float = float(land.call(m.x, m.y)) - dug.deep
		var open := Trenches.DIRS4.filter(func(d: Vector2i) -> bool: return dug.has(c + d))
		_lit = float(under.get(c, 1.0))
		if rng.randf() < 0.9 and not dug.mud.has(c) and not no_ducks.has(c):
			var along: bool = open.filter(func(d: Vector2i) -> bool: return d.x != 0).size() > open.filter(func(d: Vector2i) -> bool: return d.y != 0).size()
			_put(DUCKS[rng.randi() % DUCKS.size()], Vector3(m.x + rng.randf_range(-0.05, 0.05), floor_y - 0.085, m.y + rng.randf_range(-0.05, 0.05)), (0.0 if along else PI / 2) + PI * (rng.randi() % 2) + rng.randf_range(-0.04, 0.04))
		if not bare_walls.has(c):
			_walls(c, m, floor_y, rng)
	_lit = 1.0
	_wire(rng, taken)
	_stands()
	add_child(_water())


func _walls(c: Vector2i, m: Vector2, floor_y: float, rng: RandomNumberGenerator) -> void:
	for d: Vector2i in Trenches.DIRS4:
		if _dug.has(c + d):
			continue
		var out := Vector2(d)
		var at := m + out * Trenches.CELL * 0.5
		var yaw := atan2(out.x, out.y)
		var top: float = _land.call(at.x + out.x * 0.3, at.y + out.y * 0.3)
		_put(_pick(LOW, LOW_ODDS, rng), Vector3(at.x, floor_y, at.y), yaw, Vector3(rng.randf_range(-0.015, 0.02), 0, 0))
		var high := _pick(HIGH, HIGH_ODDS, rng)
		if high != "":
			var by := at + out * BACK
			_put(high, Vector3(by.x, floor_y + RISE + rng.randf_range(-0.03, 0.03), by.y), yaw + rng.randf_range(-0.01, 0.01), Vector3(rng.randf_range(-0.02, 0.05), 0, rng.randf_range(-0.012, 0.012)))
		tops[[c, d]] = 0.0
		if not no_bags.has(c) and rng.randf() < 0.82:
			var bag: String = BAGS[rng.randi() % 4]
			_put(bag, Vector3(at.x, top - float(SUNK[bag]), at.y), yaw + rng.randf_range(-0.03, 0.03))
			tops[[c, d]] = float(TOPS[bag])
	# A log on every corner that sticks out into the way.
	for a: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT]:
		for b: Vector2i in [Vector2i.UP, Vector2i.DOWN]:
			if _dug.has(c + a) and _dug.has(c + b) and not _dug.has(c + a + b):
				var k := m + Vector2(a + b) * (Trenches.CELL * 0.5 + 0.03)
				# (and earth behind the planks there, or one looks through them round the corner)
				_backs.append(Transform3D(Basis.from_scale(Vector3(0.22, _dug.deep + 0.02, 0.22)), Vector3(k.x + (a.x + b.x) * 0.10, floor_y + _dug.deep * 0.5, k.y + (a.y + b.y) * 0.10)))
				for face: Vector2 in [-Vector2(a), -Vector2(b)]:
					var side := Vector2(a + b) + face
					var n := Vector3(face.x, 0, face.y)
					for i in 2:
						var p := k + side * (0.055 + 0.112 * i) + face * rng.randf_range(0.0, 0.018)
						var board := RunTimber.plank(Vector3(_dug.deep + 0.10, 0.035, 0.105), 311 + rng.randi() % 6, 0.5)
						if _lit < 0.99:
							board = RunTimber.inside(board, _lit)
						if not _edges.has(board):
							_edges[board] = []
						_edges[board].append(Transform3D(Basis(Vector3.UP, n, Vector3.UP.cross(n)) * Basis(Vector3.UP, rng.randf_range(-0.012, 0.012)), Vector3(p.x, floor_y + _dug.deep * 0.5 - rng.randf_range(0.0, 0.10), p.y)))
				_put("post", Vector3(k.x, floor_y, k.y), rng.randf() * TAU, Vector3.ZERO, 1.15)
				_put("post", Vector3(k.x, floor_y + 0.95, k.y), rng.randf() * TAU, Vector3(0.02, 0, 0.02), 1.0)


func _stands() -> void:
	for k: String in _lots:
		var piece := k.get_slice("|", 0)
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		var lit := float(k.get_slice("|", 3))
		mm.mesh = mesh(piece) if lit > 0.99 else RunTimber.inside(mesh(piece) as ArrayMesh, lit)
		mm.instance_count = _lots[k].size()
		for i in _lots[k].size():
			mm.set_instance_transform(i, _lots[k][i])
		var node := MultiMeshInstance3D.new()
		node.multimesh = mm
		if piece.begins_with("wire") or piece.begins_with("duck"):
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(node)
	for board: Mesh in _edges:
		_many(board, _edges[board])
	var earth := StandardMaterial3D.new()
	earth.albedo_color = Color("15110d")
	earth.roughness = 1.0
	var box := BoxMesh.new()
	box.material = earth
	_many(box, _backs)


func _many(what: Mesh, where: Array) -> void:
	var all := MultiMesh.new()
	all.transform_format = MultiMesh.TRANSFORM_3D
	all.mesh = what
	all.instance_count = where.size()
	for i in where.size():
		all.set_instance_transform(i, where[i])
	var n := MultiMeshInstance3D.new()
	n.multimesh = all
	add_child(n)


## Where the wire goes is up to whoever has the place: TrenchView puts it in
## front of a line that runs from top to bottom.
func _wire(_rng: RandomNumberGenerator, _taken: Callable) -> void:
	pass
