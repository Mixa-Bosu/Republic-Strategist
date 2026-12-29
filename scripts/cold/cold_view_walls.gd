class_name ColdWalls
extends Node3D
## The high walls of Cold Store Nine in the fight (ColdPrisonView), and which
## of them are up. Seen from above a wall as high as a prison's hides the floor
## behind it. So the building is cut into parts, stretches of wall of a few
## tiles, corners, doors, pillars, shelves and the stairs, and a part that
## stands between the camera and somebody or something that has to be seen comes
## down to breast height (ShipDeck.CUT, how a cut wall looks everywhere) and
## goes up again when it is in nobody's way.
##
## A part slides down as one: every corner of what is built with Maker knows
## where it is when its part is up (that is how it is built) and when it is down
## (UV.x), and riding() makes a shader put it in between. Collision (Solid) is
## made from the mesh as it is built: a bolt always meets the whole wall.
##
## What has to be seen (_points): everybody on the field who is in the picture,
## the crews in the cells, the tiles whoever is selected can walk to, the one
## under the mouse, and the cell blocks that are still shut. In the aim view it
## is only the two men it is about, and nothing may stand in or right before the
## lens; all other walls are up then.

const CELL := BattleView.CELL
const CUT := ShipDeck.CUT
const TALL := CUT + CELL + 0.15        # metres: how high the walls are
const DROP := TALL - CUT
const DOOR := 2.30                     # the leaves of a door; over them comes the lintel, then wall
const SKIN := ColdView.SKIN
const FOLD := 1.55                     # the stairs, when they are down: the upper half of them is gone

const LONGEST := 4                     # tiles of straight wall in one part
const DOWN_IN := 0.30                  # seconds
const UP_IN := 0.65
const HOLD := 0.45                     # so long after it was last in the way does it go up
const AHEAD := 0.16                    # seconds: the walls are ready for where the camera will be
const EVERY := 0.10                    # seconds from one look at everything to the next
const THINKS := 0.05                   # ... and from one decision to the next
const JUMP := 3.0                      # metres in one frame: that was a cut, nothing glides
const RAYS := 90                       # so many a frame at most
const MOST := 256                      # parts there can be
const LENS := 0.55                     # metres round the lens in which no wall stands

## Tiles that are one part, whatever else would divide them: the loading door
## and the walls with a name on them.
const WHOLE := [Rect2i(0, 9, 1, 5), Rect2i(3, 3, 5, 1)]

enum { WALL, CORNER, DOORWAY, PILLAR, STAIRS, SHELF, BARS }

var view: ColdPrisonView
var v: BattleView
var parts: Array = []                  # {kind, cells, low, top, by (its neighbours), want, k, seen (when it was last in the way)}
var _at := PackedInt32Array()          # tile -> its part, -1: none
var _high := PackedFloat32Array()      # ... and how high that goes there
var _makers := {}                      # lot -> Maker
var _img: Image
var _tex: ImageTexture
var _riders: Array = []                # [node, part, its height when that is down]: lies on top of it
var _cuts: Array = []                  # [material, part, its cut when down, when up]
var _dims: Array = []                  # [material, part, its power when down, when up]
var _clock := 0.0
var _next := 0.0
var _think := 0.0
var _stirs := false                    # some part is on its way up or down
var _eye := Vector3.INF
var _way := Vector3.ZERO               # metres a second
var _asks := PackedVector3Array()
var _asked := 0
var _hit := PackedByteArray()          # parts in the way, as far as this look has got ...
var _blocks_it := PackedByteArray()    # ... and what the last whole one found
var _reach := {}
var _reach_for: Array = []
var _was_at := {}                      # uid -> where he was at the last look
var _looked := 0.0                     # when that was
var _same: Array = []                  # (nobody has moved since, nor has the camera: no need to look again)


# ================================================================ what moves

## A shader whose corners go up and down with their part. Only what Maker has
## built does (UV2.y says so): the same paint may be on anything else.
static func riding(code: String) -> String:
	const HEAD := "uniform sampler2D rise : filter_nearest, repeat_disable;\n"
	const MOVE := "
	if (UV2.y > 6.5) {
		vec2 st = texelFetch(rise, ivec2(int(UV2.x), 0), 0).rg;
		float up = IN_SHADOW_PASS ? st.g : st.r;
		VERTEX.y = mix(UV.x, VERTEX.y, up);
		if (UV.y > 0.5 && up < 0.02) { VERTEX = vec3(0.0, -60.0, 0.0); }
	}
"
	if code.contains("void vertex() {"):
		return code.replace("void vertex() {", HEAD + "void vertex() {" + MOVE)
	return code.replace("void fragment() {", HEAD + "void vertex() {" + MOVE + "}\nvoid fragment() {")


func paint(code: String, params := {}) -> ShaderMaterial:
	var m := CineKit.shader_mat(riding(code), params)
	m.set_shader_parameter("rise", _tex)
	return m


## The steel of one lot, on walls that move.
class Steel extends ColdRooms.Steel:
	var walls: ColdWalls
	var of: Array = []                 # for each of its lines: [part, y when that is down, when up], or []

	func mat(kind := "wall") -> ShaderMaterial:
		var fresh := not _made.has(kind)
		var m := super(kind)
		if fresh:
			m.shader = CineKit.shader(ColdWalls.riding(ColdRooms.STEEL))
			if not kind in ["floor", "wall"]:
				# (its one seam lies outside the building, not down the middle of the stairs)
				m.set_shader_parameter("plate", Vector2(400.0, 0.55 if kind == "door" else 400.0))
				m.set_shader_parameter("shift", Vector2(200.0, 0.0 if kind == "door" else 200.0))
			m.set_shader_parameter("rise", walls._tex)
		return m

	## The lamp lines it shows are where the lamps are now.
	func follow() -> void:
		var from := PackedVector4Array()
		var to := PackedVector4Array()
		for i in lines.size():
			var l: Array = lines[i]
			var y: float = l[0].y if of[i].is_empty() else lerpf(of[i][1], of[i][2], walls.up(of[i][0]))
			from.append(Vector4(l[0].x, y, l[0].z, l[2]))
			to.append(Vector4(l[1].x, y, l[1].z, l[3]))
		from.resize(14)
		to.resize(14)
		set_all("from", from)
		set_all("to", to)


## Puts together what belongs to parts: one mesh for each paint. How it lies
## when its part is down is worked out by `low`, a height for a height, or given.
class Maker extends RefCounted:
	var steel: ColdRooms.Steel
	var also := 0                      # one more render layer for what is put in now (a lamp can be for that alone)
	var _bags := {}

	func _init(s: ColdRooms.Steel) -> void:
		steel = s

	## kind: one of Steel's ("rib": like a wall, but too thin to throw a shadow),
	## or a paint of its own (made with ColdWalls.paint).
	func _bag(kind: Variant, casts: bool) -> Dictionary:
		var m: ShaderMaterial = (steel.mat("wall" if kind == "rib" else kind)) if kind is String else kind
		var key := "%d %s %d" % [m.get_instance_id(), casts, also]
		if not _bags.has(key):
			_bags[key] = {"mat": m, "casts": casts, "also": also, "v": PackedVector3Array(), "n": PackedVector3Array(), "uv": PackedVector2Array(), "of": PackedVector2Array(), "i": PackedInt32Array()}
		return _bags[key]

	## Four corners, one after another round the edge; `n`: the side it is seen from.
	func face(part: int, kind: Variant, p: Array, n: Vector3, low: Array, gone := false, casts := false) -> void:
		var b := _bag(kind, casts)
		var at: int = b.v.size()
		for i in 4:
			b.v.append(p[i])
			b.n.append(n)
			b.uv.append(Vector2(low[i], 1.0 if gone else 0.0))
			b.of.append(Vector2(part + 0.25, 7.0))
		var right: bool = ((p[2] - p[0]) as Vector3).cross(p[1] - p[0]).dot(n) > 0.0
		for i in ([0, 1, 2, 0, 2, 3] if right else [0, 2, 1, 0, 3, 2]):
			b.i.append(at + i)

	## A box from corner to corner. la, lb: how high its bottom and its top are
	## when it is down (NAN: ColdWalls.low). gone: it is not there at all then.
	func box(part: int, kind: Variant, a: Vector3, b: Vector3, la := NAN, lb := NAN, gone := false) -> void:
		var lo := a.min(b)
		var hi := a.max(b)
		la = ColdWalls.low(lo.y) if is_nan(la) else la
		lb = ColdWalls.low(hi.y) if is_nan(lb) else lb
		var casts: bool = kind is String and kind in ["wall", "dark", "door"]
		var c := [Vector3(lo.x, 0, lo.z), Vector3(hi.x, 0, lo.z), Vector3(hi.x, 0, hi.z), Vector3(lo.x, 0, hi.z)]
		const OUT := [Vector3.FORWARD, Vector3.RIGHT, Vector3.BACK, Vector3.LEFT]
		var y0 := Vector3(0, lo.y, 0)
		var y1 := Vector3(0, hi.y, 0)
		for i in 4:
			var p: Vector3 = c[i]
			var q: Vector3 = c[(i + 1) % 4]
			face(part, kind, [p + y0, q + y0, q + y1, p + y1], OUT[i], [la, la, lb, lb], gone, casts)
		face(part, kind, c.map(func(p): return p + y1), Vector3.UP, [lb, lb, lb, lb], gone, casts)
		if lo.y > 0.02:
			face(part, kind, c.map(func(p): return p + y0), Vector3.DOWN, [la, la, la, la], gone, casts)

	func size(part: int, kind: Variant, s: Vector3, at: Vector3, la := NAN, lb := NAN, gone := false) -> void:
		box(part, kind, at - s * 0.5, at + s * 0.5, la, lb, gone)

	## A box that lies any way; nothing of it is higher than `top` when it is down.
	func lean(part: int, kind: Variant, x: Transform3D, s: Vector3, top: float, gone := false) -> void:
		var casts: bool = kind is String and kind in ["wall", "dark", "door"]
		var h := s * 0.5
		for f in [[Vector3.UP, Vector3(h.x, 0, 0), Vector3(0, 0, h.z), h.y], [Vector3.RIGHT, Vector3(0, h.y, 0), Vector3(0, 0, h.z), h.x], [Vector3.BACK, Vector3(h.x, 0, 0), Vector3(0, h.y, 0), h.z]]:
			for side: float in [-1.0, 1.0]:
				var mid: Vector3 = f[0] * f[3] * side
				var p := [x * (mid - f[1] - f[2]), x * (mid + f[1] - f[2]), x * (mid + f[1] + f[2]), x * (mid - f[1] + f[2])]
				face(part, kind, p, (x.basis * (f[0] * side)).normalized(), p.map(func(q): return minf(q.y, top)), gone, casts)

	func done(up: Node3D) -> void:
		for k in _bags:
			var b: Dictionary = _bags[k]
			var arrays := []
			arrays.resize(Mesh.ARRAY_MAX)
			arrays[Mesh.ARRAY_VERTEX] = b.v
			arrays[Mesh.ARRAY_NORMAL] = b.n
			arrays[Mesh.ARRAY_TEX_UV] = b.uv
			arrays[Mesh.ARRAY_TEX_UV2] = b.of
			arrays[Mesh.ARRAY_INDEX] = b.i
			var mesh := ArrayMesh.new()
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
			var m := MeshInstance3D.new()
			m.mesh = mesh
			m.material_override = b.mat
			m.layers |= int(b.also)
			if not b.casts:
				ColdRooms.quiet(m)
			m.add_to_group("loose")            # (VetKit.weld would lose which part it belongs to)
			m.set_meta("aim_skip", true)       # (AimCam: its box is the whole lot; the grid knows where walls are)
			up.add_child(m)
		_bags.clear()


## Where a height goes when a wall comes down: its upper edge moves as it is,
## what is below breast height stays, the rest folds up in between.
static func low(y: float) -> float:
	if y >= TALL - 0.18:
		return y - DROP
	return y if y <= CUT - 0.18 else CUT - 0.18


# ================================================================ the parts

func _init(of: ColdPrisonView) -> void:
	view = of
	v = of.v
	name = "ColdWalls"
	process_priority = 90              # (after whatever moves the camera: AimCam, ColdRise)
	_at.resize(v.cols * v.rows)
	_at.fill(-1)
	_high.resize(_at.size())
	_divide()
	_img = Image.create(MOST, 1, false, Image.FORMAT_RGF)
	for i in MOST:
		_img.set_pixel(i, 0, _rise(i, 1.0))
	_tex = ImageTexture.create_from_image(_img)
	_hit.resize(MOST)
	_blocks_it.resize(MOST)


func at(c: Vector2i) -> int:
	return _at[c.y * v.cols + c.x] if c.x >= 0 and c.y >= 0 and c.x < v.cols and c.y < v.rows else -1


## What the shaders are told: how far up a part is, and how far for its shadow.
## The walls throw the one they have when they are down, whatever they do: the
## light on the floor stays as it is when the camera turns.
func _rise(i: int, k: float) -> Color:
	return Color(k, k if i < parts.size() and parts[i].kind == STAIRS else 0.0, 0)


## How far up it is now (0..1).
func up(i: int) -> float:
	return smoothstep(0.0, 1.0, float(parts[i].k))


func maker(c: Vector2i) -> Maker:
	var l: Dictionary = view.lot(c)
	if not _makers.has(l.at):
		_makers[l.at] = Maker.new(l.steel)
	return _makers[l.at]


## All that has been put together, one mesh for each paint and lot.
func built() -> void:
	for k in _makers:
		_makers[k].done(view._lots[k].node)
	_makers.clear()


## It lies on top of the wall on this tile (as it is when that is down).
func ride(n: Node3D, c: Vector2i) -> void:
	_riders.append([n, at(c), n.position.y])


func cut_with(m: ShaderMaterial, part: int, down: float, top: float) -> void:
	_cuts.append([m, part, down, top])


func dim_with(m: ShaderMaterial, part: int, down: float, top: float) -> void:
	_dims.append([m, part, down, top])


func _part(kind: int, cells: Array, down := CUT, top := TALL) -> int:
	parts.append({"kind": kind, "cells": cells, "low": down, "top": top, "by": [], "want": 1.0, "k": 1.0, "seen": -9.0})
	for c: Vector2i in cells:
		_at[c.y * v.cols + c.x] = parts.size() - 1
		_high[c.y * v.cols + c.x] = top
	return parts.size() - 1


func _divide() -> void:
	var body := {}
	for x in v.cols:
		for y in v.rows:
			var c := Vector2i(x, y)
			if view.is_wall(c) and view._near_floor(c):
				body[c] = true
	var goes := func(c: Vector2i) -> bool: return body.has(c) or view.is_door(c)
	# straight stretches first, along x and along y
	for along: Vector2i in [Vector2i.RIGHT, Vector2i.DOWN]:
		var over := Vector2i(along.y, along.x)
		var straight := func(c: Vector2i) -> bool:
			return body.has(c) and (goes.call(c + along) or goes.call(c - along)) and not goes.call(c + over) and not goes.call(c - over)
		for c: Vector2i in body:
			if at(c) >= 0 or not straight.call(c) or straight.call(c - along) and not _whole(c - along, c):
				continue
			var run := [c]
			while straight.call(run[-1] + along) and not _whole(run[-1], run[-1] + along):
				run.append(run[-1] + along)
			var n: int = 1 if _whole_at(c) >= 0 else ceili(run.size() / float(LONGEST))
			for i in n:
				_part(WALL, run.slice(run.size() * i / n, run.size() * (i + 1) / n))
	for c: Vector2i in body:
		if at(c) < 0:
			_part(CORNER, [c])
	for x in v.cols:
		for y in v.rows:
			var c := Vector2i(x, y)
			match view.char_at(c):
				"D", "d", "1", "2", "3":
					_part(DOORWAY, [c])
				"I":
					_part(PILLAR, [c], CUT + 0.2, TALL + 0.1)
				"S":
					if view.char_at(c + Vector2i.LEFT) != "S":
						var all := [c]
						while view.char_at(all[-1] + Vector2i.RIGHT) == "S":
							all.append(all[-1] + Vector2i.RIGHT)
						_part(SHELF, all, 2.05, TALL)
	var r := ColdMaps.STAIRS
	var steps := []
	for x in r.size.x:
		for y in r.size.y:
			steps.append(r.position + Vector2i(x, y))
	_part(STAIRS, steps, FOLD)
	for c: Vector2i in steps:
		_high[c.y * v.cols + c.x] = [1.25, 2.10, 2.85, TALL][c.x - r.position.x]
	for i in parts.size():
		for c: Vector2i in parts[i].cells:
			for d in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
				var o := at(c + d)
				if o >= 0 and o != i and int(parts[o].kind) <= DOORWAY and not parts[i].by.has(o):
					parts[i].by.append(o)
	for e: Dictionary in parts:
		if e.kind == CORNER:
			e.by = e.by.filter(func(o): return parts[o].kind == WALL)


## Which of WHOLE a tile is in.
func _whole_at(c: Vector2i) -> int:
	return WHOLE.find_custom(func(r): return (r as Rect2i).has_point(c))


## Does one end between these two tiles?
func _whole(a: Vector2i, b: Vector2i) -> bool:
	return _whole_at(a) != _whole_at(b)


## The bars of one cell: up when the walls on both sides of it are.
func bars(beside: Array) -> int:
	var by := []
	for c in beside:
		if at(c) >= 0 and not by.has(at(c)):
			by.append(at(c))
	parts.append({"kind": BARS, "cells": [], "low": CUT, "top": TALL, "by": by, "want": 1.0, "k": 1.0, "seen": -9.0})
	return parts.size() - 1


# ================================================================ what has to be seen

func _process(delta: float) -> void:
	if not v.visible or not v.is_inside_tree():
		_eye = Vector3.INF
		return
	_clock += delta
	var eye := v.camera.global_position
	var cut := _eye == Vector3.INF or eye.distance_to(_eye) > JUMP
	_way = Vector3.ZERO if cut else _way.lerp((eye - _eye) / maxf(delta, 0.001), 0.4)
	_eye = eye
	if cut:
		for e: Dictionary in parts:
			e.seen = -9.0
		_blocks_it.fill(0)
	var aim: AimCam = v.aim
	if aim != null and aim.active() and aim._state != AimCam.OUT:
		_aimed(aim, eye)
		_asks.clear()
		_same = []
		_blocks_it.fill(0)
	else:
		# (On its way back up it is known where the camera will be.)
		var there: Vector3 = aim._to.pos if aim != null and aim.active() else eye + _way.limit_length(40.0) * AHEAD
		if cut:
			_gather(there)
			_look(there, _asks.size())
		elif _asks.is_empty() and _clock >= _next:
			_next = _clock + EVERY
			_gather(there)
		_look(there, RAYS)
		_doors_shown(there)
	_by_lens(eye)
	if cut or _clock >= _think:
		_think = _clock + THINKS
		_wants()
	if _stirs or cut:
		_move(delta, cut)


## A door has to be found from anywhere: where the camera can't look in under
## its lintel at the middle of its floor, it is open from above, between walls
## that may well stand.
func _doors_shown(eye: Vector3) -> void:
	for e: Dictionary in view.doors:
		var to: Vector3 = eye - (e.at as Vector3)
		var out := absf(to.x if e.across else to.z)
		var along := absf(to.z if e.across else to.x)
		var near := CELL * 0.5 / maxf(out, 0.01)       # of the way: there it has left the doorway
		if along * near > CELL * 0.5 - 0.12 or to.y * near > DOOR - 0.1:
			parts[at(e.cell)].seen = _clock


## So many more of the points: what stands between them and the eye?
func _look(eye: Vector3, n: int) -> void:
	if _asks.is_empty():
		return
	for i in mini(n, _asks.size() - _asked):
		_ask(_asks[_asked], eye)
		_asked += 1
	if _asked >= _asks.size():
		_blocks_it = _hit.duplicate()
		_hit.fill(0)
		_asks.clear()
		_asked = 0


## From this point up to the eye, tile by tile, until it is above all walls:
## every part that would hide it if it were up.
func _ask(p: Vector3, eye: Vector3) -> void:
	var rise := eye.y - p.y
	var far := 1.0 if rise < 0.01 else minf(1.0, (TALL + 0.1 - p.y) / rise)
	var gx := p.x / CELL + v.cols * 0.5
	var gz := p.z / CELL + v.rows * 0.5
	var dx := (eye.x - p.x) / CELL
	var dz := (eye.z - p.z) / CELL
	var cx := floori(gx)
	var cz := floori(gz)
	var sx := 1 if dx > 0.0 else -1
	var sz := 1 if dz > 0.0 else -1
	var nx := INF if absf(dx) < 0.0001 else (cx + maxi(sx, 0) - gx) / dx
	var nz := INF if absf(dz) < 0.0001 else (cz + maxi(sz, 0) - gz) / dz
	var ex := INF if absf(dx) < 0.0001 else 1.0 / absf(dx)
	var ez := INF if absf(dz) < 0.0001 else 1.0 / absf(dz)
	var t := 0.0
	while t < far:
		var on := minf(minf(nx, nz), far)
		if cx >= 0 and cz >= 0 and cx < v.cols and cz < v.rows:
			var i := _at[cz * v.cols + cx]
			if i >= 0 and _hit[i] == 0:
				var e: Dictionary = parts[i]
				if p.y + rise * on > float(e.low) and p.y + rise * t < _high[cz * v.cols + cx]:
					_hit[i] = 1
					e.seen = _clock
		t = on
		if nx < nz:
			cx += sx
			nx += ex
		else:
			cz += sz
			nz += ez


func _gather(eye: Vector3) -> void:
	_where_to()
	var rising: bool = v.rise != null and is_instance_valid(v.rise) and v.rise.going()
	var got := PackedVector3Array()
	var gap := maxf(0.02, _clock - _looked)
	_looked = _clock
	var same: Array = [eye.snapped(Vector3.ONE * 0.05), _reach_for, v._pointed, rising]
	# everybody who is in the picture, where he is and where he is about to be
	if v.rules != null:
		for u: Dictionary in v.rules.units:
			var e: Dictionary = v._units.get(u.t.uid, {})
			if e.is_empty() or int(u.hp) <= 0 and u.side != Game.REPUBLIC or not is_instance_valid(e.node) or not (e.node as Node3D).visible:
				continue
			var p: Vector3 = (e.node as Node3D).global_position
			var way: Vector3 = (p - _was_at.get(u.t.uid, p)) / gap
			_was_at[u.t.uid] = p
			same.append(p.snapped(Vector3.ONE * 0.05))
			_body(got, p, eye)
			if way.length() > 0.5 and way.length() < 12.0:
				_body(got, p + way * 0.4, eye)
	for b: Dictionary in view._blocks:
		for m: Dictionary in b.men:
			var p: Vector3 = (m.rig as Node3D).global_position
			got.append(p + Vector3(0, 0.9, 0))
			got.append(p + Vector3(0, 1.2 if m.sits and not m.up else 1.75, 0))
	if not rising:
		for c: Vector2i in _reach:
			_tile(got, c)
		if at(v._pointed) < 0 and v._pointed.x >= 0:
			_tile(got, v._pointed)
		var m = v.rules.mission if v.rules != null else null
		if m is ColdPrison:
			for c: Vector2i in m._fronts():
				_tile(got, c)
	if same == _same:
		return
	_same = same
	_asks = got
	_asked = 0
	_hit.fill(0)


## A tile is seen when its middle is: a wall may cover a third of it.
func _tile(got: PackedVector3Array, c: Vector2i) -> void:
	var p := v.cell_pos(c) + Vector3(0, 0.05, 0)
	got.append(p)
	for d: Vector2 in [Vector2(-0.25, -0.25), Vector2(0.25, -0.25), Vector2(-0.25, 0.25), Vector2(0.25, 0.25)]:
		got.append(p + Vector3(d.x, 0, d.y))


func _body(got: PackedVector3Array, p: Vector3, eye: Vector3) -> void:
	var side := Vector3(eye.z - p.z, 0, p.x - eye.x).normalized() * 0.38
	got.append(p + Vector3(0, 0.1, 0))
	got.append(p + Vector3(0, 1.0, 0) + side)
	got.append(p + Vector3(0, 1.0, 0) - side)
	got.append(p + Vector3(0, 1.9, 0))


## The tiles whoever is selected can walk to (they are marked on the floor).
## While somebody is on his way, and in the droids' turn, they stay as they were.
func _where_to() -> void:
	var b: Node = v.rules
	if b == null or not b.player_turn or b.busy or b.selected.is_empty():
		return
	var u: Dictionary = b.selected
	var m = b.mission
	var key := [u.t.uid, u.cell, u.ap, u.get("legs", 0), u.get("strides", 0), b.round_no, m.shut.size() if m is ColdPrison else 0]
	if key != _reach_for:
		_reach_for = key
		_reach = b.reachable(u) if int(u.hp) > 0 else {}


## Over somebody's shoulder: him, the one he aims at, and what the lens looks at.
func _aimed(aim: AimCam, eye: Vector3) -> void:
	var got := PackedVector3Array()
	for w: Dictionary in [aim._u, aim._target]:
		var e: Dictionary = v._units.get(w.t.uid, {}) if not w.is_empty() else {}
		if not e.is_empty() and is_instance_valid(e.node):
			_body(got, (e.node as Node3D).global_position, eye)
	var eyes := [eye]
	if aim._to.has("pos") and aim._state != AimCam.KILL:
		got.append(aim._to.look)
		eyes.append(aim._to.pos)
		_by_lens(aim._to.pos)
	_hit.fill(0)
	for p in got:
		for e: Vector3 in eyes:
			_ask(p, e)
	_hit.fill(0)


## No wall round the lens, nor right before it.
func _by_lens(eye: Vector3) -> void:
	if eye.y > TALL + 0.6:
		return
	var ahead := -v.camera.global_transform.basis.z
	for far: float in [0.0, 0.5, 1.0, 1.5]:
		var p := eye + ahead * far
		var r := LENS if far == 0.0 else 0.3
		for d: Vector2 in [Vector2.ZERO, Vector2(-r, -r), Vector2(r, -r), Vector2(-r, r), Vector2(r, r)]:
			var i := at(Vector2i(floori((p.x + d.x) / CELL + v.cols * 0.5), floori((p.z + d.y) / CELL + v.rows * 0.5)))
			if i >= 0 and p.y - r < float(parts[i].top):
				parts[i].seen = _clock


# ================================================================ up and down

## A corner stands as long as a wall beside it does, a door only between two
## walls that do. (They come after the walls in the list.)
func _wants() -> void:
	for i in parts.size():
		var e: Dictionary = parts[i]
		var free: bool = _blocks_it[i] == 0 and _clock - float(e.seen) > HOLD
		if free and not e.by.is_empty():
			var kind: int = e.kind
			if kind == CORNER:
				free = false
				for o: int in e.by:
					free = free or parts[o].want > 0.5
			elif kind == DOORWAY or kind == BARS:
				for o: int in e.by:
					free = free and parts[o].want > 0.5
		e.want = 1.0 if free else 0.0
		_stirs = _stirs or e.k != e.want


func _move(delta: float, cut: bool) -> void:
	var moved := {}
	_stirs = false
	for i in parts.size():
		var e: Dictionary = parts[i]
		if e.k == e.want and e.kind != DOORWAY and e.kind != BARS:
			continue
		var k: float = e.want if cut else move_toward(e.k, e.want, delta / (UP_IN if e.want > e.k else DOWN_IN))
		if int(e.kind) in [DOORWAY, BARS]:
			for o in e.by:
				k = minf(k, parts[o].k)            # (its leaves go into the walls beside it)
		if k != float(e.k):
			e.k = k
			moved[i] = true
			_img.set_pixel(i, 0, _rise(i, up(i)))
		_stirs = _stirs or k != float(e.want)
	if moved.is_empty() and not cut:
		return
	_tex.update(_img)
	for r in _riders:
		if moved.has(r[1]) or cut:
			(r[0] as Node3D).position.y = float(r[2]) + DROP * up(r[1])
	for l in _cuts:
		(l[0] as ShaderMaterial).set_shader_parameter("cut", lerpf(l[2], l[3], up(l[1])))
	for l in _dims:
		(l[0] as ShaderMaterial).set_shader_parameter("power", lerpf(l[2], l[3], up(l[1])))
	for l: Dictionary in view._lots.values():
		var s: Steel = l.steel
		if cut or s.of.any(func(o): return not o.is_empty() and moved.has(o[0])):
			s.follow()
