class_name Shards
extends Skeleton3D
## Cover that is blown up, in the pieces it is made of: single sandbags, whole
## little crates, planks, bent plates with a torn edge, lumps of rock and
## concrete. They are cut from its own mesh and start from where they were in it.
## Every piece is a bone of this skeleton and has a body of its own while it
## flies; when they lie still the bodies go and one still mesh stays.
##
## The cutting is done once per kind of cover, beside the game while a battle
## begins (soon(), ahead()). make() gets one ready, go() lets it fly. What lies on
## a tile that is free again is no cover: it is low, and not where a man stands.

const BIT := 1 << 25               # the collision layer they are on for each other
const MOST := 10                   # pieces to a tile (or `most` in MADE), half as many again to two; what is over goes up in the dust
const AT_ONCE := 60                # flying at a time on a field: past that a blast throws fewer
const FEWEST := 5
const EDGE := 0.33                 # no side of a triangle that is cut is longer than this
const ROUGH := 2100                # corners of a surface: with more than that a coarser version of it is cut,
const ROUGH_STONE := 1100          # ... of stone: that is cut right through, over and over
const PATCH := 0.16                # metres: at least as far round a place in the picture a cut face takes its paint from
const ROOM := 0.4                  # ... and as far as it would like to have
const SETTLE := 4.5                # after this they just lie there
const APART := 0.62                # as far as they stay from the middle of a man
const SPARE := 4                   # times as many pieces are cut as fly at a time (which of them, is drawn by lot)
const LOW := 0.25                  # metres: so thick is a piece at the most, lying flat
const OVER := 0.06                 # ... and with that much air under it, it lies on another one
const TIPS := 90.0                 # radians a second, each second: what stands on end goes over
const LEANS := 1.2                 # seconds: what isn't down flat by then leans on something
const TIDY := 3.6                  # seconds: whatever isn't all right by then stays as it is
const SLIDES := 16.0               # metres a second, each second: what lies on another one or in the way slides off
const TORN := 0.07                 # metres: how ragged the edge of a sheet is
const DEEP := 0.03                 # ... and as far as a corner may go into the ground
const FLOOR := Vector2(4.5, 0.75) # metres: how far round it they have a floor to land on, and how fine that is
const THICK := 0.035               # what a sheet of metal is made to be
const SHRINK := 0.3                # seconds, behind the flash and the dust: then they are as big as `left` says

## What a kind of cover is made of.
## skin: "solid" (stone, closed inside), "sheet" (hollow: plates), "boards"
## (planks as long as bit.x and as wide as bit.y), "" (what is loose already).
## whole: loose parts up to this size stay as they are (metres, 0 = it is all
## one part). bit: about how big the pieces of the rest are. edge: EDGE for it.
## cloth: they are bags, and what of its picture is clean cloth (on a piece for
## one tile, for two): where they touched each other it is black.
## left: how much of a piece's size it has when it lies there. dust: what goes
## up with it, as [colour, how much]; no colour = that of the rocks there.
const ROCK := {"skin": "solid", "whole": 0.0, "bit": Vector3(0.62, 0.52, 0.6), "left": 0.66, "dust": [Color.TRANSPARENT, 1.0]}
const SLAB := {"skin": "solid", "whole": 0.6, "bit": Vector3(0.5, 0.42, 0.6), "left": 0.8, "dust": [Color("b4b1a8"), 1.0]}
const SNOW := {"skin": "solid", "whole": 0.0, "bit": Vector3(0.55, 0.45, 0.55), "left": 0.6, "dust": [Color("e8eef4"), 1.1]}
const METAL := {"skin": "sheet", "whole": 0.0, "bit": Vector3(0.62, 0.55, 0.55), "left": 0.85, "dust": [Color("3a3835"), 0.55]}
const LOG := {"skin": "solid", "whole": 0.0, "bit": Vector3(0.8, 0.45, 0.42), "left": 0.75, "dust": [Color("6f5b44"), 0.6]}
const MADE := {
	"sandbags": {"skin": "", "whole": 0.9, "cloth": [Rect2(0.083, 0.267, 0.058, 0.107), Rect2(0.478, 0.554, 0.048, 0.117)], "left": 0.92, "dust": [Color("c2a87c"), 1.5]},
	"ammo": {"skin": "", "whole": 1.2, "most": 5, "left": 0.8, "dust": [Color("7c7059"), 0.6]},
	"cases": {"skin": "sheet", "whole": 0.4, "bit": Vector3(0.6, 0.5, 0.6), "left": 0.9, "dust": [Color("3a3835"), 0.5]},
	"wood": {"skin": "boards", "whole": 0.7, "bit": Vector3(0.7, 0.13, 0.13), "most": 20, "left": 1.0, "dust": [Color("8b7452"), 0.7]},
	"drums": {"skin": "sheet", "whole": 0.6, "bit": Vector3(0.5, 0.6, 0.5), "left": 0.95, "dust": [Color("2e2c2a"), 0.8]},
	"pipes_low": {"skin": "", "whole": 0.3, "edge": 0.7, "bit": Vector3(1.0, 0.5, 0.5), "left": 1.0, "dust": [Color("3a3835"), 0.5]},
	"crystal_low": {"skin": "solid", "whole": 0.8, "bit": Vector3(0.6, 0.5, 0.6), "left": 0.8, "dust": [Color("cfe0ee"), 0.7]},
	"rubble": {"skin": "solid", "whole": 1.0, "bit": Vector3(0.6, 0.6, 0.6), "left": 0.75, "dust": [Color("a09a90"), 1.0]},
	"scrap": {"skin": "", "whole": 1.0, "bit": Vector3(0.6, 0.6, 0.6), "left": 0.8, "dust": [Color("4a443c"), 0.8]},
	"tarp_low": {"skin": "sheet", "whole": 0.0, "bit": Vector3(0.6, 0.55, 0.55), "left": 0.85, "dust": [Color("6d6047"), 0.8]},
	"sofa": {"skin": "sheet", "whole": 0.7, "bit": Vector3(0.62, 0.55, 0.55), "left": 0.9, "dust": [Color("8a8172"), 0.8]},
	"wall_low": SLAB, "slab": SLAB, "road": SLAB, "stump": LOG, "log": LOG, "low_ice": SNOW, "snow_low": SNOW,
	"low_ledge": ROCK, "low_grey": ROCK, "low_cream": ROCK, "low_mossy": ROCK, "low_orange": ROCK, "rock": ROCK,
}

static var _cuts := {}             # what it was cut from (_key) -> {mesh, from, scale, bits: [{mid, size, hull, flat, thin, left}]}
static var _soon: Array = []       # what is to be cut before anybody fires at it: [the piece, is it only there for that]
static var _job := {}              # the one that is being cut beside the game: {key, raw, task, got}
static var _flying := 0

var made := {}                     # its row in MADE
var _bits: Array[Bit] = []
var _men := PackedVector3Array()
var _tiles := PackedVector3Array() # the middles of the tiles that are free now
var _ground: Callable
var _place := Vector3.ZERO
var _floor: StaticBody3D
var _t := 0.0


class Bit:
	var bone := 0
	var mid := Vector3.ZERO        # its middle in the mesh
	var hull: PackedVector3Array   # its corners, seen from there
	var flat := Vector3.UP         # which way it is thinnest,
	var thin := 0.0                # ... and how thick it is that way
	var big := 1.0                 # its size against the one that was cut: when it breaks,
	var left := 1.0                # ... and when it lies there
	var far := 0.0                 # from its middle to its furthest corner, then
	var still := 0.0               # seconds it has hardly moved on the ground
	var body: RigidBody3D
	var was := Transform3D.IDENTITY
	var at := Transform3D.IDENTITY


static func row(n: Node3D) -> Dictionary:
	return MADE.get(String(n.get_meta("made", n.get_meta("kind", ""))), METAL)


# ---------------------------------------------------------------- cutting

## Every corner of what is being cut, as it stands on its tile: one long list.
class Soup:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var t := PackedVector3Array()  # tangent
	var h := PackedFloat32Array()  # ... and which way round it goes
	var uv := PackedVector2Array()
	var c := PackedColorArray()
	var weld := PackedInt32Array() # corners in the same place have the same number
	var _at := {}

	func add(p: Vector3, normal: Vector3, tangent: Vector3, hand: float, at: Vector2, col := Color.WHITE) -> int:
		v.append(p)
		n.append(normal)
		t.append(tangent)
		h.append(hand)
		uv.append(at)
		c.append(col)
		var k := Vector3i((p * 1000.0).round())
		if not _at.has(k):
			_at[k] = _at.size()
		weld.append(_at[k])
		return v.size() - 1

	func between(a: int, b: int, k: float) -> int:
		return add(v[a].lerp(v[b], k), n[a].lerp(n[b], k).normalized(), t[a].lerp(t[b], k), h[a], uv[a].lerp(uv[b], k), c[a].lerp(c[b], k))


## The meshes a piece is drawn with (not the light and the pictures in the air):
## for all that are alike in the same order.
static func _meshes(n: Node3D) -> Array[MeshInstance3D]:
	var out: Array[MeshInstance3D] = []
	for m in ([n] if n is MeshInstance3D else []) + n.find_children("*", "MeshInstance3D", true, false):
		if (m as MeshInstance3D).mesh != null and (m == n or (m as MeshInstance3D).visible) and not Solid._airy(m):
			out.append(m)
	return out


## Where one of them is, in the space of the piece.
static func _place_in(n: Node3D, m: Node3D) -> Transform3D:
	var rel := Transform3D.IDENTITY
	while m != n:
		rel = m.transform * rel
		m = m.get_parent() as Node3D
	return rel


## Alike: the same meshes in the same places. One may be a little bigger than
## the other, as long as it is that every way.
static func _key(n: Node3D, meshes: Array[MeshInstance3D]) -> Array:
	var key := [(n.scale / n.scale.y).snappedf(0.02)]
	for m in meshes:
		var x := _place_in(n, m)
		key.append_array([m.mesh.get_instance_id(), x.origin.snappedf(0.02), x.basis.get_scale().snappedf(0.02)])
	return key


## What a piece of cover comes apart into (once for all that are alike).
static func cut(n: Node3D) -> Dictionary:
	var meshes := _meshes(n)
	var key: Array = n.get_meta("cut", [])     # (a crate on its straps has moved a little since)
	if key.size() != meshes.size() * 3 + 1:
		key = _key(n, meshes)
	if _job.get("key") == key:
		_end_job()
	if not _cuts.has(key):
		var raw := _raw(n, meshes)
		_keep(key, raw, _work(raw))
	return _cuts[key]


## This one is to be cut before anybody fires at it. spare: it is only there for
## that, and goes then.
static func soon(n: Node3D, spare := false) -> void:
	_soon.append([n, spare])


## Every frame: the next of them, one at a time, beside the game.
static func ahead() -> void:
	if not _job.is_empty():
		if WorkerThreadPool.is_task_completed(_job.task):
			_end_job()
		return
	while not _soon.is_empty():
		var e: Array = _soon.pop_front()
		if not is_instance_valid(e[0]):
			continue
		var n: Node3D = e[0]
		var meshes := _meshes(n)
		var key := _key(n, meshes)
		var raw := {} if _cuts.has(key) else _raw(n, meshes)
		n.set_meta("cut", key)
		if e[1]:
			n.free()
		if raw.is_empty():
			continue
		var got := []
		_job = {"key": key, "raw": raw, "got": got, "task": WorkerThreadPool.add_task(func(): got.append(_work(raw)), false, "shards")}
		return


static func _end_job() -> void:
	WorkerThreadPool.wait_for_task_completion(_job.task)
	var job := _job
	_job = {}
	if job.key != null and not (job.got as Array).is_empty():
		_keep(job.key, job.raw, job.got[0])


static func _keep(key: Array, raw: Dictionary, got: Dictionary) -> void:
	var mesh := ArrayMesh.new()
	for a: Array in got.surfaces:
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	_cuts[key] = {"mesh": mesh, "from": raw.from, "scale": raw.scale, "bits": got.bits}


## The battle is over: the next one has other cover.
static func forget() -> void:
	for e in _soon:
		if e[1] and is_instance_valid(e[0]):
			(e[0] as Node3D).free()
	_soon.clear()
	_cuts.clear()
	if not _job.is_empty():
		_job.key = null            # (what it is at is thrown away when it is done)


## All that the cutting needs of the meshes: beside the game nobody may ask the
## renderer for anything. from: [which of its meshes, which surface of it].
static func _raw(n: Node3D, meshes: Array[MeshInstance3D]) -> Dictionary:
	var how := row(n)
	var out := {"how": how, "scale": n.scale.y, "from": [], "surfaces": [], "most": ROUGH_STONE if String(how.skin) == "solid" else ROUGH}
	for k in meshes.size():
		var mesh := meshes[k].mesh
		var x := Transform3D(Basis.from_scale(n.scale), Vector3.ZERO) * _place_in(n, meshes[k])
		for s in mesh.get_surface_count():
			if LampKit.melts(meshes[k].get_active_material(s)):
				continue           # (the lamps and keys on it go out: no piece has light of its own)
			var a := mesh.surface_get_arrays(s)
			var many: int = (a[Mesh.ARRAY_INDEX] if a[Mesh.ARRAY_INDEX] != null else a[Mesh.ARRAY_VERTEX]).size()
			out.surfaces.append([a, RenderingServer.mesh_get_surface(mesh.get_rid(), s).get("lods", []) if many > int(out.most) else [], x])
			out.from.append([k, s])
	return out


## The cutting itself: {surfaces: what the mesh of all pieces is made of, bits}.
static func _work(raw: Dictionary) -> Dictionary:
	var soup := Soup.new()
	var tris := []                 # [surface, a, b, c]
	for s in raw.surfaces.size():
		_read(raw.surfaces[s], soup, tris, s, raw.most)
	var bits := _apart(soup, tris, raw.how)
	return {"surfaces": _surfaces(soup, bits, raw.surfaces.map(func(r): return r[0][Mesh.ARRAY_COLOR] != null)), "bits": bits.map(func(b): return {"mid": b.mid, "size": b.size, "hull": b.hull, "flat": b.flat, "thin": b.thin, "left": b.left})}


## A surface's corners and triangles, from one of its coarser versions if it has a lot of them.
static func _read(raw: Array, soup: Soup, tris: Array, nr: int, most: int) -> void:
	var a: Array = raw[0]
	var x: Transform3D = raw[2]
	var vs: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var idx := PackedInt32Array()
	if a[Mesh.ARRAY_INDEX] != null:
		idx = a[Mesh.ARRAY_INDEX]
	if idx.is_empty():
		idx = PackedInt32Array(range(vs.size()))
	if idx.size() > most:
		for l in raw[1]:
			var data: PackedByteArray = l.index_data
			var short := vs.size() <= 65536
			if data.size() / (6 if short else 12) >= 200:
				var few := PackedInt32Array()
				if short:
					few.resize(data.size() / 2)
					for i in few.size():
						few[i] = data.decode_u16(i * 2)
				else:
					few = data.to_int32_array()
				idx = few
				if idx.size() <= most:
					break
	var ns = a[Mesh.ARRAY_NORMAL]
	var ts = a[Mesh.ARRAY_TANGENT]
	var uv = a[Mesh.ARRAY_TEX_UV]
	var col = a[Mesh.ARRAY_COLOR]
	var to := {}
	for i in range(0, idx.size(), 3):
		var tri := [nr, 0, 0, 0]
		for q in 3:
			var k := idx[i + q]
			if not to.has(k):
				to[k] = soup.add(x * vs[k], (x.basis * ns[k]).normalized() if ns != null else Vector3.UP,
					(x.basis * Vector3(ts[k * 4], ts[k * 4 + 1], ts[k * 4 + 2])).normalized() if ts != null else Vector3.RIGHT, ts[k * 4 + 3] if ts != null else 1.0,
					uv[k] if uv != null else Vector2.ZERO, col[k] if col != null else Color.WHITE)
			tri[q + 1] = to[k]
		tris.append(tri)


## The pieces: [{tris, mid, size, hull, flat, thin, left}].
static func _apart(soup: Soup, tris: Array, how: Dictionary) -> Array:
	var whole := float(how.whole)
	var bits := []
	if tris.is_empty():
		return bits                # (nothing is drawn there)
	var cloth := Rect2()
	if how.has("cloth"):
		cloth = how.cloth[1 if _box(soup, tris).get_longest_axis_size() > 2.2 else 0]
	for part: Array in (_parts(soup, tris) if whole > 0.0 else [tris]):
		var box := _box(soup, part)
		if whole > 0.0 and box.get_longest_axis_size() <= whole:
			if box.get_longest_axis_size() <= 0.09:
				continue
			if cloth.has_area():
				if box.get_longest_axis_size() > 0.25:
					bits.append({"tris": _bag(soup, part[0][0], box, cloth)})
				continue
			_lid(soup, part, _patch(soup, part))
			bits.append({"tris": part})
			continue
		if not how.has("bit"):
			continue
		if String(how.skin) == "boards":
			for board: Array in _boards(soup, part, box, how.bit):
				_back(soup, board, 0.0)
				bits.append({"tris": board})
			continue
		if String(how.skin) == "solid":
			for lump: Array in _split(soup, part, box, how.bit):
				bits.append({"tris": lump})
			continue
		if String(how.skin) == "sheet":
			for plate: Array in _plates(soup, _finer(soup, part, float(how.get("edge", EDGE))), box, how.bit):
				_back(soup, plate)
				bits.append({"tris": plate})
			continue
		for cell: Array in _cells(soup, _finer(soup, part, float(how.get("edge", EDGE))), box, how.bit):
			bits.append({"tris": cell})
	for b in bits:
		var room := _box(soup, b.tris)
		b.mid = room.get_center()
		b.size = room.size.x * room.size.y + room.size.y * room.size.z + room.size.x * room.size.z
		b.hull = _hull(soup, b.tris, b.mid)
		var thin := _thinnest(b.hull)
		b.flat = thin[0]
		b.thin = thin[1]
		b.left = minf(float(how.left), LOW / maxf(float(thin[1]), 0.01))
	# (of a lot of them only the biggest have a chance to be seen: make())
	bits.sort_custom(func(a, b): return a.size > b.size)
	return bits.slice(0, int(how.get("most", MOST)) * SPARE)


## Which way a piece is thinnest, and how thick it is that way.
static func _thinnest(hull: PackedVector3Array) -> Array:
	const WAYS := 90
	var best := Vector3.UP
	var least := INF
	for i in WAYS:
		var y := 1.0 - i / float(WAYS)
		var r := sqrt(1.0 - y * y)
		var way := Vector3(cos(i * 2.39996) * r, y, sin(i * 2.39996) * r)
		var from := INF
		var to := -INF
		for p in hull:
			var d := p.dot(way)
			from = minf(from, d)
			to = maxf(to, d)
		if to - from < least:
			least = to - from
			best = way
	return [best, least]


## What hangs together, and what lies inside one another (a pipe and its lining):
## as near as `inside` are their middles then.
static func _parts(soup: Soup, tris: Array, inside := 0.1) -> Array:
	var up := PackedInt32Array(range(soup.v.size()))
	var root := func(i: int) -> int:
		while up[i] != i:
			up[i] = up[up[i]]
			i = up[i]
		return i
	for t in tris:
		var a: int = root.call(soup.weld[t[1]])
		up[root.call(soup.weld[t[2]])] = a
		up[root.call(soup.weld[t[3]])] = a
	var by := {}
	for t in tris:
		var r: int = root.call(soup.weld[t[1]])
		if not by.has(r):
			by[r] = []
		by[r].append(t)
	var out := []                  # [its triangles, its middle, its size]
	for r in by:
		var box := _box(soup, by[r])
		var mid := box.get_center()
		var into = null
		for o in out:
			if (o[1] as Vector3).distance_to(mid) < inside:
				into = o
				break
		if into == null:
			out.append([by[r], mid])
		else:
			into[0].append_array(by[r])
	return out.map(func(o): return o[0])


static func _box(soup: Soup, tris: Array) -> AABB:
	var box := AABB(soup.v[tris[0][1]], Vector3.ZERO)
	for t in tris:
		for q in [1, 2, 3]:
			box = box.expand(soup.v[t[q]])
	return box


## Long sides are halved till none is longer than `most`.
static func _finer(soup: Soup, tris: Array, most: float) -> Array:
	var out := []
	var todo := tris.duplicate()
	var mids := {}
	while not todo.is_empty():
		var t: Array = todo.pop_back()
		var far := most
		var side := -1
		for q in 3:
			var d := soup.v[t[1 + q]].distance_to(soup.v[t[1 + (q + 1) % 3]])
			if d > far:
				far = d
				side = q
		if side == -1:
			out.append(t)
			continue
		var a: int = t[1 + side]
		var b: int = t[1 + (side + 1) % 3]
		var c: int = t[1 + (side + 2) % 3]
		var key := Vector2i(mini(a, b), maxi(a, b))
		if not mids.has(key):
			mids[key] = soup.between(key.x, key.y, 0.5)
		todo.append([t[0], a, mids[key], c])
		todo.append([t[0], mids[key], b, c])
	return out


## Where the middles of its pieces are: one in each cell of a grid that isn't
## quite straight. [them, what to multiply a place with first: the cells are
## seldom cubes]
static func _seeds(box: AABB, bit: Vector3, first: int) -> Array:
	var r := RandomNumberGenerator.new()
	r.seed = first
	var n := Vector3i(maxi(1, roundi(box.size.x / bit.x)), maxi(1, roundi(box.size.y / bit.y)), maxi(1, roundi(box.size.z / bit.z)))
	var cell := box.size / Vector3(n)
	var one := Vector3(1.0 / maxf(cell.x, 0.05), 1.0 / maxf(cell.y, 0.05), 1.0 / maxf(cell.z, 0.05))
	var seeds := PackedVector3Array()
	for x in n.x:
		for y in n.y:
			for z in n.z:
				# (every other row is shifted, like bricks)
				var off := Vector3(0.25 if (y + z) % 2 == 1 else -0.25, 0, 0) if n.x > 1 else Vector3.ZERO
				seeds.append((box.position + cell * (Vector3(x, y, z) + Vector3.ONE * 0.5 + off + Vector3(r.randf_range(-0.28, 0.28), r.randf_range(-0.28, 0.28), r.randf_range(-0.28, 0.28)))) * one)
	return [seeds, one]


## Every triangle goes to the seed that is nearest to it.
static func _cells(soup: Soup, tris: Array, box: AABB, bit: Vector3) -> Array:
	var got := _seeds(box, bit, 11 + tris.size())
	var seeds: PackedVector3Array = got[0]
	var one: Vector3 = got[1]
	var own := []
	for i in seeds.size():
		own.append([])
	for t in tris:
		var mid := (soup.v[t[1]] + soup.v[t[2]] + soup.v[t[3]]) / 3.0 * one
		var best := 0
		var least := INF
		for i in seeds.size():
			var d := mid.distance_squared_to(seeds[i])
			if d < least:
				least = d
				best = i
		own[best].append(t)
	return own.filter(func(c: Array): return c.size() > 2)


## All seeds but one, the nearest to it first: they take the most away.
static func _others(seeds: PackedVector3Array, i: int) -> Array:
	var out := range(seeds.size()).filter(func(j): return j != i)
	out.sort_custom(func(a, b): return seeds[a].distance_squared_to(seeds[i]) < seeds[b].distance_squared_to(seeds[i]))
	return out


## Sheet metal: it tears between the seeds, and every side of a box or a barrel
## goes its own way. (With two sides to a piece it would stand there like a frame.)
static func _plates(soup: Soup, tris: Array, box: AABB, bit: Vector3) -> Array:
	var got := _seeds(box, bit, 11 + tris.size())
	var seeds: PackedVector3Array = got[0]
	var one: Vector3 = got[1]
	var out := []
	for i in seeds.size():
		var part := tris
		for j: int in _others(seeds, i):
			var way := seeds[j] - seeds[i]
			part = _cut_off(soup, part, way * one, ((seeds[j] + seeds[i]) * 0.5).dot(way), [])
			if part.is_empty():
				break
		var sides := {}
		for t in part:
			var n := (soup.v[t[3]] - soup.v[t[1]]).cross(soup.v[t[2]] - soup.v[t[1]])
			var flat := n.abs().max_axis_index()
			var side := flat * 2 + int(n[flat] > 0.0)
			if not sides.has(side):
				sides[side] = []
			sides[side].append(t)
		for side: Array in sides.values():
			# (ribs that don't touch each other would fly on as one: a comb)
			for plate: Array in _parts(soup, side, 0.0):
				var size := _box(soup, plate).size
				if size.length() > 0.22 and size[size.max_axis_index()] < size.length() * 0.995:      # (no slivers)
					out.append(plate)
	return out


## Stone breaks along flat faces: a piece is all that is nearer to its own seed
## than to any other, and where it was cut from the rest it is closed.
static func _split(soup: Soup, tris: Array, box: AABB, bit: Vector3) -> Array:
	var got := _seeds(box, bit, 11 + tris.size())
	var seeds: PackedVector3Array = got[0]
	var one: Vector3 = got[1]
	# (round each seed the place that is furthest from a seam of the picture: the cut faces get their paint from there)
	var seams := _seams(soup, tris)
	var paint := []
	var most := PackedFloat32Array()
	paint.resize(seeds.size())
	most.resize(seeds.size())
	most.fill(-1.0)
	var stone := 0.0
	var picture := 0.0
	for t in tris:
		var mid := (soup.v[t[1]] + soup.v[t[2]] + soup.v[t[3]]) / 3.0 * one
		stone += (soup.v[t[2]] - soup.v[t[1]]).cross(soup.v[t[3]] - soup.v[t[1]]).length()
		picture += absf((soup.uv[t[2]] - soup.uv[t[1]]).cross(soup.uv[t[3]] - soup.uv[t[1]]))
		var best := 0
		var least := INF
		for i in seeds.size():
			var d := mid.distance_squared_to(seeds[i])
			if d < least:
				least = d
				best = i
		var at := (soup.uv[t[1]] + soup.uv[t[2]] + soup.uv[t[3]]) / 3.0
		var room := INF
		for i in range(0, seams.size(), 2):
			room = minf(room, at.distance_squared_to(Geometry2D.get_closest_point_to_segment(at, seams[i], seams[i + 1])))
			if room <= most[best]:
				break
		if room > most[best]:
			most[best] = room
			paint[best] = at
	var much := maxf(1e-4, sqrt(picture / maxf(stone, 1e-4)))
	var out := []
	for i in seeds.size():
		if paint[i] == null:
			continue
		var others := _others(seeds, i)
		var part := tris.duplicate()
		# (the nearest place in the picture that has room for a whole face, else the widest)
		var near: int = i
		for j: int in others:
			if most[near] >= ROOM * ROOM * much * much:
				break
			if most[j] > most[near]:
				near = j
		var from := [paint[near], much, maxf(PATCH, sqrt(most[near]) / much)]
		for j: int in others:
			var way := seeds[j] - seeds[i]
			part = _cut_off(soup, part, way * one, ((seeds[j] + seeds[i]) * 0.5).dot(way), from)
			if part.is_empty():
				break
		if part.size() < 4 or _box(soup, part).get_longest_axis_size() < 0.12:
			continue
		_lid(soup, part, from)
		out.append(part)
	return out


## Where the picture of some triangles ends: two corners of it for each such edge.
static func _seams(soup: Soup, tris: Array) -> PackedVector2Array:
	var open := {}                 # twice its middle -> [corner, corner], or null: something is on its other side too
	for t in tris:
		for q in 3:
			var a := soup.uv[t[1 + q]]
			var b := soup.uv[t[1 + (q + 1) % 3]]
			var key := Vector2i(((a + b) * 8192.0).round())
			open[key] = null if open.has(key) else [a, b]
	var out := PackedVector2Array()
	for e in open.values():
		if e != null:
			out.append(e[0])
			out.append(e[1])
	return out


## What is on this side of a plane (way * p < off), closed there.
## paint: [a place in the picture, how much of it goes to a metre, how many metres there are round it];
## empty: it stays open, and the edge is torn.
static func _cut_off(soup: Soup, tris: Array, way: Vector3, off: float, paint: Array) -> Array:
	var out := []
	var rim := []                  # [surface, corner, corner]
	var there := {}
	for t in tris:
		var d := [soup.v[t[1]].dot(way) - off, soup.v[t[2]].dot(way) - off, soup.v[t[3]].dot(way) - off]
		if d[0] <= 0.0 and d[1] <= 0.0 and d[2] <= 0.0:
			out.append(t)
			continue
		if d[0] > 0.0 and d[1] > 0.0 and d[2] > 0.0:
			continue
		var poly := []
		var fresh := []
		for q in 3:
			var n := (q + 1) % 3
			var a: int = t[1 + q]
			var b: int = t[1 + n]
			if d[q] <= 0.0:
				poly.append(a)
			if (d[q] <= 0.0) != (d[n] <= 0.0):
				var key := Vector2i(mini(a, b), maxi(a, b))
				if not there.has(key):
					var k := soup.between(a, b, d[q] / (d[q] - d[n]))
					if paint.is_empty():
						soup.v[k] += way.normalized() * (fposmod(soup.v[k].dot(Vector3(37.1, 51.7, 43.3)), 1.0) - 0.7) * TORN
					there[key] = k
				poly.append(there[key])
				fresh.append(there[key])
		for q in range(1, poly.size() - 1):
			out.append([t[0], poly[0], poly[q], poly[q + 1]])
		rim.append([t[0], fresh[0], fresh[1]])
	if rim.size() < 3 or paint.is_empty():
		return out
	var mid := Vector3.ZERO
	for e in rim:
		mid += (soup.v[e[1]] + soup.v[e[2]]) / (rim.size() * 2.0)
	var far := 0.01
	for e in rim:
		far = maxf(far, mid.distance_to(soup.v[e[1]]))
	var normal := way.normalized()
	var on := _onto(normal, mid, far, paint)
	# (not quite flat: a little hollow, or it swells)
	var core := mid + normal * far * (fposmod(mid.x * 5.3 + mid.y * 7.1 + mid.z * 3.7, 0.3) - 0.17)
	for e in rim:
		var a := soup.v[e[1]]
		var b := soup.v[e[2]]
		if (core - a).cross(b - a).dot(normal) < 0.0:
			_flat(soup, e[0], [b, a, core], [on.call(b), on.call(a), paint[0]], out)
		else:
			_flat(soup, e[0], [a, b, core], [on.call(a), on.call(b), paint[0]], out)
	return out


## Where in the picture a place on a flat new face is.
static func _onto(normal: Vector3, mid: Vector3, far: float, paint: Array) -> Callable:
	var x := normal.cross(Vector3.UP if absf(normal.y) < 0.8 else Vector3.RIGHT).normalized()
	var y := normal.cross(x)
	var much := float(paint[1]) * minf(1.0, float(paint[2]) / far)
	return func(p: Vector3) -> Vector2: return (paint[0] as Vector2) + Vector2((p - mid).dot(x), (p - mid).dot(y)) * much


## A crate comes apart in its boards: every side of it is sawn into strips
## along its longer way, and those are broken here and there, at a slant.
static func _boards(soup: Soup, tris: Array, box: AABB, bit: Vector3) -> Array:
	var out := {}
	for t in tris:
		var n := (soup.v[t[3]] - soup.v[t[1]]).cross(soup.v[t[2]] - soup.v[t[1]])      # (which way it faces)
		var flat := n.abs().max_axis_index()
		var ways := [0, 1, 2].filter(func(a): return a != flat)
		var long: int = ways[0] if box.size[ways[0]] >= box.size[ways[1]] else ways[1]
		var wide: int = ways[1] if long == ways[0] else ways[0]
		var side := 1 if n[flat] > 0.0 else 0
		var strips := maxi(1, roundi(box.size[wide] / bit.y))
		var strip := box.size[wide] / strips
		var parts := maxi(1, roundi(box.size[long] / bit.x))
		var part := box.size[long] / parts
		var at := [soup.v[t[1]][wide], soup.v[t[2]][wide], soup.v[t[3]][wide]]
		var first := clampi(floori((float(at.min()) - box.position[wide]) / strip), 0, strips - 1)
		var last := clampi(floori((float(at.max()) - box.position[wide]) / strip), first, strips - 1)
		for i in range(first, last + 1):
			var off := fposmod(i * 0.618 + flat * 0.3 + side * 0.17, 1.0) - 0.5      # (where this one is broken)
			var slant := fposmod(i * 0.37 + side * 0.4, 1.0) - 0.5
			var over := func(p: Vector3) -> float: return p[wide] - box.position[wide]
			var on := func(p: Vector3) -> float: return p[long] - box.position[long] - (off * 0.7 + slant * ((p[wide] - box.position[wide]) / strip - i)) * part * 0.5
			var band := _between(soup, [t[1], t[2], t[3]], over, strip * i, strip * (i + 1))
			if band.size() < 3:
				continue
			for k in parts + 1:
				var poly := _between(soup, band, on, (k - 0.5) * part if k > 0 else -INF, (k + 0.5) * part if k < parts else INF)
				var key := [flat, side, i, k]
				for q in range(1, poly.size() - 1):
					if not out.has(key):
						out[key] = []
					out[key].append([t[0], poly[0], poly[q], poly[q + 1]])
	return out.values()


## What of a flat shape lies between two marks, by a measure of its corners.
static func _between(soup: Soup, poly: Array, measure: Callable, from: float, to: float) -> Array:
	for mark in [[from, 1.0], [to, -1.0]]:
		if is_inf(mark[0]):
			continue
		var out := []
		for i in poly.size():
			var a: int = poly[i]
			var b: int = poly[(i + 1) % poly.size()]
			var da: float = (float(measure.call(soup.v[a])) - float(mark[0])) * float(mark[1])
			var db: float = (float(measure.call(soup.v[b])) - float(mark[0])) * float(mark[1])
			if da >= 0.0:
				out.append(a)
			if (da > 0.0001 and db < -0.0001) or (da < -0.0001 and db > 0.0001):
				out.append(soup.between(a, b, da / (da - db)))
		poly = out
	return poly


## A full sandbag, as big as `box`: fat in the middle, flat where it is tied.
static func _bag(soup: Soup, nr: int, box: AABB, cloth: Rect2) -> Array:
	const ROUND := 10
	const LONG := 6
	var a := box.size.max_axis_index()
	var c := 1 if a != 1 else 0          # (it is thin that way,)
	var w := 3 - a - c                   # (... and wide this way)
	var mid := box.get_center()
	var sag := fposmod(mid.x * 3.7 + mid.y * 5.1 + mid.z * 2.3, 1.0) - 0.5
	var at := []
	for i in LONG + 1:
		var t := i / float(LONG) * 2.0 - 1.0
		var thick := pow(1.0 - pow(absf(t), 3.0), 0.5) * 0.92 + 0.08
		var wide := 0.8 + 0.2 * (1.0 - t * t)
		var ring := []
		for k in ROUND:
			var o := k * TAU / ROUND
			var x := signf(cos(o)) * pow(absf(cos(o)), 0.7) * wide
			var y := signf(sin(o)) * pow(absf(sin(o)), 0.8) * thick * (1.0 + sag * 0.3 * sin(t * 4.0 + o))
			var p := mid
			p[a] += t * box.size[a] * 0.5
			p[w] += x * box.size[w] * 0.5
			p[c] += y * box.size[c] * 0.5 + sag * t * 0.05
			ring.append(p)
		at.append(ring)
	# (which way round a triangle goes to be seen from outside)
	var ahead := Vector3.ZERO
	ahead[a] = 1.0
	var over := Vector3.ZERO
	over[w] = 1.0
	var up := Vector3.ZERO
	up[c] = 1.0
	var turns := ahead.dot(over.cross(up)) > 0.0
	var nrs := []
	for i in LONG + 1:
		var line := []
		for k in ROUND + 1:
			var p: Vector3 = at[i][k % ROUND]
			var n: Vector3 = ((at[i][(k + 1) % ROUND] as Vector3) - (at[i][(k + ROUND - 1) % ROUND] as Vector3)).cross((at[mini(i + 1, LONG)][k % ROUND] as Vector3) - (at[maxi(i - 1, 0)][k % ROUND] as Vector3)).normalized()
			if n.dot(p - mid) < 0.0:
				n = -n
			var side := pingpong(k * 2.0 / ROUND, 1.0)
			line.append(soup.add(p, n, n.cross(ahead).normalized(), 1.0, cloth.position + cloth.size * Vector2(side, i / float(LONG))))
		nrs.append(line)
	var out := []
	for i in LONG:
		for k in ROUND:
			var q := [nrs[i][k], nrs[i][k + 1], nrs[i + 1][k + 1], nrs[i + 1][k]]
			if turns:
				q.reverse()
			out.append([nr, q[0], q[1], q[2]])
			out.append([nr, q[0], q[2], q[3]])
	for i in [0, LONG]:
		for k in range(1, ROUND - 1):
			var q := [nrs[i][0], nrs[i][k], nrs[i][k + 1]]
			if turns == (i == LONG):
				q.reverse()
			out.append([nr, q[0], q[1], q[2]])
	return out


## What was never drawn, because nobody could see it (the under side of a
## box on the ground), is closed: flat, over each hole.
static func _lid(soup: Soup, tris: Array, paint: Array) -> void:
	var next := {}
	for e in _rim(soup, tris):
		next[soup.weld[e[1]]] = e
	while not next.is_empty():
		var loop := []
		var k: int = next.keys()[0]
		while next.has(k):
			loop.append(next[k])
			var to: int = soup.weld[next[k][2]]
			next.erase(k)
			k = to
		if loop.size() < 3:
			continue
		var mid := Vector3.ZERO
		for e in loop:
			mid += soup.v[e[1]] / loop.size()
		var normal := Vector3.ZERO
		var far := 0.01
		for e in loop:
			normal += (mid - soup.v[e[2]]).cross(soup.v[e[1]] - soup.v[e[2]])
			far = maxf(far, mid.distance_to(soup.v[e[1]]))
		var on := _onto(normal.normalized(), mid, far, paint)
		for e in loop:
			_flat(soup, e[0], [soup.v[e[2]], soup.v[e[1]], mid], [on.call(soup.v[e[2]]), on.call(soup.v[e[1]]), paint[0]], tris)


## Paint for that (as in _cut_off), out of the biggest triangle there is.
static func _patch(soup: Soup, tris: Array) -> Array:
	var most := 0.0
	var out := [Vector2.ZERO, 0.0, 1.0]
	for t in tris:
		var a := soup.v[t[2]] - soup.v[t[1]]
		var b := soup.v[t[3]] - soup.v[t[1]]
		var twice := a.cross(b).length()
		if twice > most:
			most = twice
			var piece := absf((soup.uv[t[2]] - soup.uv[t[1]]).cross(soup.uv[t[3]] - soup.uv[t[1]]))
			out = [(soup.uv[t[1]] + soup.uv[t[2]] + soup.uv[t[3]]) / 3.0, sqrt(piece / twice), twice / (a.length() + b.length() + a.distance_to(b))]
	return out


## The open edges of some triangles, each the way round its triangle has it.
static func _rim(soup: Soup, tris: Array) -> Array:
	var seen := {}
	for t in tris:
		for q in 3:
			var a: int = t[1 + q]
			var b: int = t[1 + (q + 1) % 3]
			var key := Vector2i(mini(soup.weld[a], soup.weld[b]), maxi(soup.weld[a], soup.weld[b]))
			if seen.has(key):
				seen[key] = null
			else:
				seen[key] = [t[0], a, b]
	return seen.values().filter(func(e): return e != null)


static func _flat(soup: Soup, nr: int, p: Array, uv: Array, into: Array) -> void:
	var normal := ((p[2] as Vector3) - (p[0] as Vector3)).cross((p[1] as Vector3) - (p[0] as Vector3))
	if normal.length_squared() < 1e-9:
		return
	normal = normal.normalized()
	var along := ((p[1] as Vector3) - (p[0] as Vector3)).normalized()
	into.append([nr, soup.add(p[0], normal, along, 1.0, uv[0]), soup.add(p[1], normal, along, 1.0, uv[1]), soup.add(p[2], normal, along, 1.0, uv[2])])


## A piece of sheet metal or a board: bent a little, with a back and an edge.
static func _back(soup: Soup, tris: Array, bends := 1.0) -> void:
	var rim := _rim(soup, tris)
	var mid := Vector3.ZERO
	var out := Vector3.ZERO
	for t in tris:
		mid += soup.v[t[1]] / tris.size()
		out += soup.n[t[1]]
	out = out.normalized() if out.length() > 0.01 else Vector3.UP
	var along := out.cross(Vector3.UP if absf(out.y) < 0.8 else Vector3.RIGHT).normalized().rotated(out, fposmod(mid.x * 7.0 + mid.y * 13.0, PI))
	var curl := (0.25 + fposmod(mid.x * 3.1 + mid.z * 5.7, 0.5)) * bends
	var front := {}
	var back := {}
	var bent := func(i: int, deep: float) -> Vector3:
		var d := (soup.v[i] - mid).dot(along)
		return soup.v[i] - out * d * d * curl - soup.n[i] * deep
	for t in tris:
		for q in [1, 2, 3]:
			var i: int = t[q]
			if not front.has(i):
				front[i] = soup.add(bent.call(i, 0.0), soup.n[i], soup.t[i], soup.h[i], soup.uv[i], soup.c[i])
				back[i] = soup.add(bent.call(i, THICK), -soup.n[i], soup.t[i], -soup.h[i], soup.uv[i], soup.c[i])
	var more := []
	for e in rim:
		var a: int = e[1]
		var b: int = e[2]
		_flat(soup, e[0], [soup.v[front[b]], soup.v[front[a]], soup.v[back[a]]], [soup.uv[b], soup.uv[a], soup.uv[a]], more)
		_flat(soup, e[0], [soup.v[front[b]], soup.v[back[a]], soup.v[back[b]]], [soup.uv[b], soup.uv[a], soup.uv[b]], more)
	var both := []
	for t in tris:
		both.append([t[0], front[t[1]], front[t[2]], front[t[3]]])
		both.append([t[0], back[t[1]], back[t[3]], back[t[2]]])
	tris.assign(both + more)


## The outermost corners of a piece, whichever way it lies.
static func _hull(soup: Soup, tris: Array, mid: Vector3) -> PackedVector3Array:
	var ways := []
	for x in [-1, 0, 1]:
		for y in [-1, 0, 1]:
			for z in [-1, 0, 1]:
				if absi(x) + absi(y) + absi(z) in [1, 3]:
					ways.append(Vector3(x, y, z).normalized())
	var most := PackedFloat32Array()
	most.resize(ways.size())
	most.fill(-INF)
	var at := PackedVector3Array()
	at.resize(ways.size())
	var seen := {}
	for t in tris:
		for q in [1, 2, 3]:
			if seen.has(soup.weld[t[q]]):
				continue
			seen[soup.weld[t[q]]] = true
			var p := soup.v[t[q]] - mid
			for i in ways.size():
				var d := p.dot(ways[i])
				if d > most[i]:
					most[i] = d
					at[i] = p
	var out := PackedVector3Array()
	for p in at:
		if not out.has(p):
			out.append(p)
	return out


## The mesh of all pieces, a surface at a time: every piece hangs on its own bone.
## painted: for each surface, has it colours of its own?
static func _surfaces(soup: Soup, bits: Array, painted: Array) -> Array:
	var out := []
	for s in painted.size():
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		var v := PackedVector3Array()
		var n := PackedVector3Array()
		var t := PackedFloat32Array()
		var uv := PackedVector2Array()
		var c := PackedColorArray()
		var bones := PackedInt32Array()
		var weights := PackedFloat32Array()
		var idx := PackedInt32Array()
		for b in bits.size():
			var to := {}
			for tri in bits[b].tris:
				if tri[0] != s:
					continue
				for q in [1, 2, 3]:
					var i: int = tri[q]
					if not to.has(i):
						to[i] = v.size()
						v.append(soup.v[i])
						n.append(soup.n[i])
						t.append_array([soup.t[i].x, soup.t[i].y, soup.t[i].z, soup.h[i]])
						uv.append(soup.uv[i])
						c.append(soup.c[i])
						bones.append_array([b, 0, 0, 0])
						weights.append_array([1.0, 0.0, 0.0, 0.0])
					idx.append(to[i])
		if v.is_empty():
			# (a surface nothing is left of: its place has to be kept)
			v = PackedVector3Array([Vector3.ZERO, Vector3.ZERO, Vector3.ZERO])
			n = PackedVector3Array([Vector3.UP, Vector3.UP, Vector3.UP])
			t = PackedFloat32Array([1, 0, 0, 1, 1, 0, 0, 1, 1, 0, 0, 1])
			uv = PackedVector2Array([Vector2.ZERO, Vector2.ZERO, Vector2.ZERO])
			c = PackedColorArray([Color.WHITE, Color.WHITE, Color.WHITE])
			bones.resize(12)
			weights = PackedFloat32Array([1, 0, 0, 0, 1, 0, 0, 0, 1, 0, 0, 0])
			idx = PackedInt32Array([0, 1, 2])
		a[Mesh.ARRAY_VERTEX] = v
		a[Mesh.ARRAY_NORMAL] = n
		a[Mesh.ARRAY_TANGENT] = t
		a[Mesh.ARRAY_TEX_UV] = uv
		if painted[s]:
			a[Mesh.ARRAY_COLOR] = c
		a[Mesh.ARRAY_BONES] = bones
		a[Mesh.ARRAY_WEIGHTS] = weights
		a[Mesh.ARRAY_INDEX] = idx
		out.append(a)
	return out


# ---------------------------------------------------------------- flying

## The pieces of n, ready to go: they aren't seen yet. at, other: it stands on
## two tiles and only what is on the first of them goes. ground: (x, z) -> how
## high it is there.
static func make(n: Node3D, into: Node3D, ground: Callable, at := Vector3.INF, other := Vector3.INF) -> Shards:
	var c := cut(n)
	var big := n.scale.y / float(c.scale)
	var turn := n.global_basis.orthonormalized()
	var near := []
	for i in c.bits.size():
		var p: Vector3 = n.global_position + turn * (c.bits[i].mid as Vector3) * big
		if at == Vector3.INF or p.distance_squared_to(at) < p.distance_squared_to(other):
			near.append([float(c.bits[i].size) * randf_range(0.5, 1.5), i])
	if near.is_empty():
		return null
	near.sort_custom(func(a, b): return a[0] > b[0])
	var s := Shards.new()
	s.made = row(n)
	s._ground = ground
	s._place = n.global_position
	for i in c.bits.size():
		s.add_bone(str(i))
		s.set_bone_pose_scale(i, Vector3.ZERO)
	var most := int(s.made.get("most", MOST))
	if at == Vector3.INF and (n.get_meta("cells", []) as Array).size() > 1:
		most += most / 2
	for e in near.slice(0, most):
		var b := Bit.new()
		b.bone = e[1]
		b.mid = c.bits[b.bone].mid
		b.hull = c.bits[b.bone].hull
		b.flat = c.bits[b.bone].flat
		b.thin = c.bits[b.bone].thin
		b.big = big
		b.left = float(c.bits[b.bone].left) * big
		b.at = Transform3D(turn, n.global_position + turn * b.mid * big)
		b.was = b.at
		s._bits.append(b)
	s.visible = false
	into.add_child(s)
	s.global_transform = Transform3D(Basis.IDENTITY, s._place)
	var mi := MeshInstance3D.new()
	mi.mesh = c.mesh
	var meshes := _meshes(n)
	for k in c.from.size():
		var src := meshes[c.from[k][0]]
		mi.set_surface_override_material(k, src.get_active_material(c.from[k][1]))
		mi.material_overlay = src.material_overlay
		if k == 0:
			for p in RenderingServer.instance_geometry_get_shader_parameter_list(src.get_instance()):
				mi.set_instance_shader_parameter(p.name, src.get_instance_shader_parameter(p.name))
	mi.custom_aabb = AABB(Vector3(-8, -4, -8), Vector3(16, 12, 16))
	s.add_child(mi)
	mi.skeleton = mi.get_path_to(s)
	s._lay_floor()
	return s


func _ready() -> void:
	set_process(false)             # (till go())
	set_physics_process(false)


## The ground round it as something they can land on and tip over.
func _lay_floor() -> void:
	var n := int(FLOOR.x * 2.0 / FLOOR.y)
	var at := []
	for z in n + 1:
		for x in n + 1:
			var p := Vector3(x * FLOOR.y - FLOOR.x, 0, z * FLOOR.y - FLOOR.x)
			p.y = float(_ground.call(_place.x + p.x, _place.z + p.z)) - _place.y
			at.append(p)
	var faces := PackedVector3Array()
	for z in n:
		for x in n:
			var i := z * (n + 1) + x
			faces.append_array([at[i], at[i + 1], at[i + n + 1], at[i + 1], at[i + n + 2], at[i + n + 1]])
	var shape := ConcavePolygonShape3D.new()
	shape.set_faces(faces)
	var cs := CollisionShape3D.new()
	cs.shape = shape
	_floor = StaticBody3D.new()
	_floor.collision_layer = BIT
	_floor.collision_mask = 0
	_floor.add_child(cs)
	add_child(_floor)


## Where the pieces are, on the whole.
func middle() -> Vector3:
	var sum := Vector3.ZERO
	for b in _bits:
		sum += b.at.origin
	sum /= maxf(1.0, _bits.size())
	return Vector3(sum.x, float(_ground.call(sum.x, sum.z)), sum.z)


## Off they fly from `blast`; not into any of `men` (where they are on the ground).
## tiles: the middles of those that are free now. Somebody will stand there.
func go(blast: Vector3, men: PackedVector3Array, tiles := PackedVector3Array()) -> void:
	_men = men
	_tiles = tiles
	var most := maxi(AT_ONCE - _flying, FEWEST)
	_bits = _bits.slice(0, most)
	_flying += _bits.size()
	visible = true
	for b in _bits:
		var body := RigidBody3D.new()
		body.collision_layer = BIT
		body.collision_mask = BIT | Solid.LAYER | Solid.FLOOR | DroidWreck.HOLDS
		body.linear_damp = 0.05
		body.angular_damp = 1.0
		var pm := PhysicsMaterial.new()
		pm.friction = 0.7
		pm.bounce = 0.12
		body.physics_material_override = pm
		var cs := CollisionShape3D.new()
		var shape := ConvexPolygonShape3D.new()
		var low := INF
		var corners := PackedVector3Array()
		for p in b.hull:
			corners.append(p * b.left)
			b.far = maxf(b.far, p.length() * b.left)
			low = minf(low, (b.at * (p * b.left)).y)
		shape.points = corners
		shape.margin = 0.005
		cs.shape = shape
		body.add_child(cs)
		# (what stood in the ground starts on top of it)
		b.at.origin.y += maxf(0.0, float(_ground.call(b.at.origin.x, b.at.origin.z)) + 0.02 - low)
		b.was = b.at
		body.transform = Transform3D(b.at.basis, b.at.origin - _place)
		add_child(body)
		var out := (b.at.origin - blast) * Vector3(1, 0, 1)
		var near := clampf(1.4 - out.length() * 0.35, 0.5, 1.2)
		out = out.normalized() if out.length() > 0.08 else Vector3.RIGHT.rotated(Vector3.UP, randf() * TAU)
		out = out.rotated(Vector3.UP, randf_range(-0.6, 0.6))
		var high := clampf((b.at.origin.y - _place.y) / 1.1, 0.0, 1.0)
		body.linear_velocity = (out * randf_range(1.5, 3.4) + Vector3(0, randf_range(1.2, 3.0) + high * 1.6, 0)) * near
		body.angular_velocity = Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * randf_range(3.0, 11.0)
		b.body = body
	_pose(1.0)
	set_process(true)
	set_physics_process(true)


func _physics_process(delta: float) -> void:
	for b in _bits:
		b.was = b.at
		if b.body.freeze:
			continue
		b.at = b.body.global_transform
		var p := b.at.origin
		var floor_y := float(_ground.call(p.x, p.z))
		var down := p.y - floor_y < b.far
		var lies := true
		if down:
			var low := Vector3(0, INF, 0)
			var top := Vector3(0, -INF, 0)
			for c in b.hull:
				var q := b.at.basis * c
				if q.y > top.y:
					top = q
				if q.y < low.y:
					low = q
			top = p + top * b.left
			low = p + low * b.left
			# (the floor has no thickness, a thin one could go through it)
			var deep := float(_ground.call(low.x, low.z)) - low.y
			if deep > DEEP:
				b.body.global_position.y += deep - DEEP
				b.body.linear_velocity.y = maxf(0.0, b.body.linear_velocity.y)
			if _t > SHRINK and _t < TIDY:
				lies = _lies_low(b, top - low, -deep, delta)
		elif _t > 0.7 and p.distance_to(b.was.origin) < delta:
			# (it has come to rest on top of them, or on a ledge of the wall: back and down)
			b.body.linear_velocity += ((_place - p) * Vector3(1, 0, 1)).normalized() * SLIDES * delta
			b.body.sleeping = false
		# (a round one would roll on and on, and down every slope: once it is down
		# it soon comes to a stop, and stays)
		b.body.linear_damp = 2.5 + 5.0 * maxf(0.0, _t - 0.9) if down else 0.05
		b.body.angular_damp = b.body.linear_damp + 2.0
		b.still = b.still + delta if down and lies and _t > SHRINK and p.distance_to(b.was.origin) < 0.3 * delta else 0.0
		for m in _men:
			var off := Vector3(p.x - m.x, 0, p.z - m.z)
			if off.length_squared() < APART * APART and p.y < m.y + 1.9:
				b.still = 0.0
				b.body.sleeping = false
				b.body.linear_velocity += off.normalized() * (APART - off.length() + 0.1) * 60.0 * delta
		if b.still > 0.25:
			b.body.freeze = true


## A man has to be able to walk over it: what stands on end is tipped over, and
## what lies on another one or in the middle of a tile slides off. Is it all right?
func _lies_low(b: Bit, up: Vector3, over: float, delta: float) -> bool:
	var ok := true
	var stands := up.y > maxf(LOW, b.thin * b.left) + 0.06
	if stands:
		var way := b.at.basis * b.flat
		b.body.angular_velocity += (way if way.y > 0.0 else -way).cross(Vector3.UP) * TIPS * delta
		ok = false
	var off := Vector3.ZERO
	var p := b.at.origin
	if stands and _t > LEANS:
		off = (up * Vector3(-1, 0, -1)).normalized() * 0.5     # (its foot slips away from what it leans on)
	elif over > OVER:
		var least := INF
		for o in _bits:
			var d := (p - o.at.origin) * Vector3(1, 0, 1)
			if o != b and d.length_squared() < least:
				least = d.length_squared()
				off = d.normalized()
	for m in _tiles:
		var d := (p - m) * Vector3(1, 0, 1)
		if d.length() < 0.35 + b.far * 0.8 and not (stands and _t > LEANS):
			off += d.normalized() * 1.5
	if off != Vector3.ZERO:
		b.body.linear_velocity += off.limit_length(1.5) * SLIDES * delta
		ok = false
	if not ok:
		b.body.sleeping = false
	return ok


func _process(delta: float) -> void:
	_t += delta
	_pose(Engine.get_physics_interpolation_fraction())
	if _t > SETTLE or _t > 1.0 and _bits.all(func(b: Bit): return b.body.sleeping or b.body.freeze):
		_settle()


func _pose(k: float) -> void:
	var small := smoothstep(0.0, SHRINK, _t)
	for b in _bits:
		var big := lerpf(b.big, b.left, small)
		var turn := b.was.basis.get_rotation_quaternion().slerp(b.at.basis.get_rotation_quaternion(), k)
		set_bone_pose_rotation(b.bone, turn)
		set_bone_pose_scale(b.bone, Vector3.ONE * big)
		set_bone_pose_position(b.bone, b.was.origin.lerp(b.at.origin, k) - _place - turn * b.mid * big)


## They lie where they are.
func _settle() -> void:
	_t = maxf(_t, SHRINK)
	_pose(1.0)
	_flying -= _bits.size()
	var room := AABB(_bits[0].at.origin - _place, Vector3.ZERO) if not _bits.is_empty() else AABB()
	for b in _bits:
		for c in b.hull:
			room = room.expand(b.at * (c * b.left) - _place)
		b.body.queue_free()
	for m in get_children():
		if m is MeshInstance3D:
			(m as MeshInstance3D).custom_aabb = room.grow(0.05)
	_bits.clear()
	_floor.queue_free()
	set_process(false)
	set_physics_process(false)


func _exit_tree() -> void:
	_flying -= _bits.size() if is_processing() else 0
	_bits.clear()
