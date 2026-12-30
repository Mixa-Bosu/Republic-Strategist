class_name RunLand
extends SoiLand
## A place of Rook's run to command: ground with trenches in it that are deeper
## than a man, drawn as a plan of letters. It knows how high the ground is
## anywhere, what a bolt meets on its way, and where one can stand.
##
## A place that is built on it fills `plan` (one letter a tile, x along the line,
## z down), calls dig() and then raise_up().

const DEEP := 1.95
const GRID := 0.5                ## metres between two points of the heights it keeps
const RISES := 0.5                ## as high as one steps up without climbing
const BOARDS := 0.14             # how far the planks stand into the trench
const LAMP_TILE := 9             # tiles: the planks, the bags and the ground are cut into pieces this wide

var dug: Trenches
var plan: Array = []
var view: RunView
var mist: MireFog
var covers: Array[VetDashCover] = []       ## what one can get down behind
var ways: RunWays
var _ways_up: RunWays
var bags := {}                   ## tile and side -> how high the bags stand there over the ground (_key)
var roofs := {}                  ## tile -> [its under side, its top]
var mounds: Array = []           ## earth on a roof or in a trench: [Rect2, how high it is at x, z (NAN: none there)]
var ladders: Array = []          ## [{foot, out: Vector2 to the wall, top}]
var in_open := false             ## they walk on the ground up there, not in the trenches
var wall := BOARDS               ## how far a wall stands into its tile
var _bare: PackedFloat32Array
var _top: PackedFloat32Array
var _n := 0                      # points along x, and along z
var _m := 0
var _half := Vector2.ZERO
var _water := {}                 # square of GRID -> how high the water stands in it, outside the trenches


func _init() -> void:
	super()
	solids = RunSolids.new()
	noise.set_meta("mire", true)        # low ground is a hand deep in water, never a lake


# ================================================================ the plan

## The letters of the plan that are trench. What else they mean is the place's own.
func is_trench(_letter: String) -> bool:
	return _letter != " " and _letter != "#"


func dig(seed_v := 19, deep := DEEP) -> void:
	var rows := plan.size() - Trenches.PAST * 2
	dug = Trenches.new((plan[0] as String).length(), rows, seed_v)
	dug.deep = deep
	for j in plan.size():
		var line: String = plan[j]
		for i in line.length():
			if is_trench(line[i]):
				dug.cells[Vector2i(i, j - Trenches.PAST)] = "ours"


func letter(c: Vector2i) -> String:
	var j := c.y + Trenches.PAST
	return (plan[j] as String)[c.x] if j >= 0 and j < plan.size() and c.x >= 0 and c.x < (plan[j] as String).length() else " "


## Every tile with that letter.
func tiles(called: String) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for j in plan.size():
		for i in (plan[j] as String).length():
			if (plan[j] as String)[i] == called:
				out.append(Vector2i(i, j - Trenches.PAST))
	return out


## The trench tiles in a stretch of the plan: tile -> true.
func zone(from: Vector2i, to: Vector2i) -> Dictionary:
	var out := {}
	for i in range(from.x, to.x + 1):
		for j in range(from.y, to.y + 1):
			if dug.has(Vector2i(i, j)):
				out[Vector2i(i, j)] = true
	return out


## The middle of a tile, on what one stands on there.
func mid(c: Vector2i) -> Vector3:
	var m := dug.mid(c)
	return Vector3(m.x, lie(m.x, m.y), m.y)


# ================================================================ heights

## The ground without anything dug into it.
func bare(x: float, z: float) -> float:
	return Terrain.land(noise, x, z, flat)


## Asked for many times a frame, so it is worked out once.
func _survey() -> void:
	_half = dug.span * 0.5
	_n = int(dug.span.x / GRID) + 1
	_m = int(dug.span.y / GRID) + 1
	_bare.resize(_n * _m)
	_top.resize(_n * _m)
	for j in _m:
		var z := -_half.y + j * GRID
		for i in _n:
			var x := -_half.x + i * GRID
			var h := bare(x, z)
			_bare[j * _n + i] = h
			var in_it := dug.has(dug.tile(x, z))
			if in_it or dug.out_of(x, z) < Trenches.CUT_OUT:
				if dug.gentle:
					h += dug.shelled(x, z)
				elif not in_it:
					h = maxf(h, h + dug.delta(x, z))
			else:
				h += dug.delta(x, z)
			_top[j * _n + i] = h


func _read(from: PackedFloat32Array, x: float, z: float) -> float:
	var u := clampf((x + _half.x) / GRID, 0.0, _n - 1.001)
	var v := clampf((z + _half.y) / GRID, 0.0, _m - 1.001)
	var i := int(u)
	var j := int(v)
	var k := j * _n + i
	return lerpf(lerpf(from[k], from[k + 1], u - i), lerpf(from[k + _n], from[k + _n + 1], u - i), v - j)


## The ground up there, over a trench too.
func top(x: float, z: float) -> float:
	return _read(_top, x, z)


## The boards of a trench there (whether there is one or not).
func deck(x: float, z: float) -> float:
	return _read(_bare, x, z) - dug.deep + 0.03


func in_trench(x: float, z: float) -> bool:
	return dug.has(dug.tile(x, z))


## Down in one, not on a roof over it?
func down_in(p: Vector3) -> bool:
	return in_trench(p.x, p.z) and p.y < top(p.x, p.z) - 0.8


## Under something nobody sees through from above?
func roofed(p: Vector3) -> bool:
	return in_trench(p.x, p.z) and roofs.has(dug.tile(p.x, p.z)) and p.y < float(roofs[dug.tile(p.x, p.z)][0])


## How high one stands there.
func lie(x: float, z: float) -> float:
	if _n == 0:
		return land(x, z)
	return deck(x, z) if in_trench(x, z) else top(x, z)


## The same for somebody whose feet are at y: a roof carries him, and so does
## the earth in a trench that has fallen in.
func stands(x: float, z: float, y: float) -> float:
	var h := lie(x, z)
	for m: Array in mounds:
		if (m[0] as Rect2).has_point(Vector2(x, z)):
			var up := float((m[1] as Callable).call(x, z))
			if up > h and y > up - RISES - 0.1:
				h = up
	return h


## The ground for something in the air there: the roof it's over, or the boards
## under it.
func under(p: Vector3) -> float:
	return lie(p.x, p.z) if roofed(p) else stands(p.x, p.z, p.y)


## How deep one stands in water there.
func water(x: float, z: float) -> float:
	var c := dug.tile(x, z)
	if dug.has(c):
		return float(dug.flooded.get(c, 0.0))
	var k := Vector2i(floori(x / GRID), floori(z / GRID))
	return maxf(0.0, float(_water[k]) - top(x, z)) if _water.has(k) else 0.0


static func _key(c: Vector2i, side: int) -> int:
	return ((c.x + 100) * 1000 + c.y + 100) * 4 + side


## How high the wall is on that side of a tile (Trenches.DIRS4), bags and all.
func lip(c: Vector2i, side: int) -> float:
	var d: Vector2i = Trenches.DIRS4[side]
	var m := dug.mid(c) + Vector2(d) * Trenches.CELL * 0.62
	return top(m.x, m.y) + float(bags.get(_key(c, side), 0.0))


# ================================================================ what a bolt meets

## How far along a ray it meets the earth (metres), or `most`: the walls of a
## trench tile by tile, the open ground in short steps.
func earth(from: Vector3, way: Vector3, most: float) -> float:
	var cell := Trenches.CELL
	var c := dug.tile(from.x, from.z)
	var sx := 1 if way.x > 0.0 else -1
	var sz := 1 if way.z > 0.0 else -1
	var x0 := (c.x - dug.cols * 0.5) * cell
	var z0 := (c.y - dug.rows * 0.5) * cell
	var tx := (x0 + (cell if sx > 0 else 0.0) - from.x) / way.x if absf(way.x) > 0.00001 else INF
	var tz := (z0 + (cell if sz > 0 else 0.0) - from.z) / way.z if absf(way.z) > 0.00001 else INF
	var dx := cell / absf(way.x) if absf(way.x) > 0.00001 else INF
	var dz := cell / absf(way.z) if absf(way.z) > 0.00001 else INF
	var t := 0.0
	var down := dug.has(c)
	while true:
		var to := minf(minf(tx, tz), most)
		var y := from.y + way.y * to
		if down:
			var p := from + way * to
			var low := deck(p.x, p.z)
			if y < low:
				var y1 := from.y + way.y * t
				return t + (to - t) * clampf((y1 - low) / maxf(y1 - y, 0.0001), 0.0, 1.0)
			if way.y > 0.0 and roofs.has(c) and y > float(roofs[c][0]) and from.y + way.y * t <= float(roofs[c][0]):
				return maxf(t, (float(roofs[c][0]) - from.y) / way.y)
			if way.y < 0.0 and roofs.has(c) and y < float(roofs[c][1]) and from.y + way.y * t > float(roofs[c][1]):
				return (float(roofs[c][1]) - from.y) / way.y
		else:
			var g := _open(from, way, t, to)
			if g < to:
				return g
		if to >= most:
			return most
		var side := 0
		var along := 1.0
		if tx < tz:
			c.x += sx
			tx += dx
			side = 1 if sx > 0 else 0
			along = absf(way.x)
		else:
			c.y += sz
			tz += dz
			side = 3 if sz > 0 else 2
			along = absf(way.z)
		var now := dug.has(c)
		if down and not now and y < lip(c - Trenches.DIRS4[side], side):
			return maxf(t, to - wall / maxf(along, 0.2))
		if not down and now and roofs.has(c) and y < float(roofs[c][1]):
			return to
		down = now
		t = to
	return most


func _open(from: Vector3, way: Vector3, t0: float, t1: float) -> float:
	var t := t0
	while t < t1:
		var to := minf(t + 0.6, t1)
		var p := from + way * to
		if p.y < top(p.x, p.z):
			for i in 4:
				var half := (t + to) * 0.5
				p = from + way * half
				if p.y < top(p.x, p.z):
					to = half
				else:
					t = half
			return minf(to, t1 - 0.0001)
		t = to
	return t1


## Is there nothing between two points?
func sees(a: Vector3, b: Vector3, grow := 0.0) -> bool:
	var d := b - a
	var far := d.length()
	return far < 0.05 or earth(a, d / far, far) >= far - 0.02 and solids.ray(a, b, grow).is_empty()


## The first thing on the way: {far, at, out, what: "wood" (the wall), "ground", a box's tag, or "" for nothing}.
func meets(from: Vector3, way: Vector3, most: float) -> Dictionary:
	var g := earth(from, way, most)
	var h := solids.ray(from, from + way * g)
	if not h.is_empty():
		return {"far": float(h.t) * g, "at": h.at, "out": h.out, "what": h.tag}
	if g >= most:
		return {"far": most, "at": from + way * most, "out": Vector3.ZERO, "what": ""}
	var at := from + way * g
	var up := in_trench(at.x, at.z) and at.y > deck(at.x, at.z) + 0.12
	return {"far": g, "at": at, "out": Vector3.UP if not up else -Vector3(way.x, 0, way.z).normalized(), "what": "wood" if up else "ground"}


## A light that is there for a moment (a shot, a charge), on whatever is round it.
func flares(_at: Vector3, _col: Color, _power: float, _secs: float) -> void:
	pass


## lamp: how bright the lamp on the rifle is, 0 to 1.
func eyes(_dt: float, _lamp: float) -> void:
	pass


## Something big went off there.
func shaken(_at: Vector3) -> void:
	pass


## How fast one gets on there: 1 as ever, less in water.
func slow(_p: Vector3) -> float:
	return 1.0


## How high it is over the floor there: 99 under the sky.
func head_room(_p: Vector3) -> float:
	return 99.0


# ================================================================ where one can stand

func solid_near(p: Vector2) -> Array:
	return (solids as RunSolids).near(p)


## Out of everything solid for somebody `r` wide whose feet are at `y`.
func keep_out(p: Vector2, r: float, y: float) -> Vector2:
	for i in 3:
		var was := p
		var c := dug.tile(p.x, p.y)
		if dug.has(c):
			var here := dug.mid(c)
			for d: Vector2i in Trenches.DIRS8:
				if dug.has(c + d):
					continue
				var at := here + Vector2(d) * Trenches.CELL
				if y > top(at.x - d.x * 0.5, at.y - d.y * 0.5) - RISES:
					continue
				var half := Trenches.CELL * 0.5 + wall
				var near := Vector2(clampf(p.x, at.x - half, at.x + half), clampf(p.y, at.y - half, at.y + half))
				var off := p - near
				var far := off.length()
				if far >= r:
					continue
				if far > 0.0001:
					p = near + off / far * r
				elif d.x != 0 and (d.y == 0 or absf(p.x - here.x) > absf(p.y - here.y)):
					p.x = at.x - d.x * (half + r)
				else:
					p.y = at.y - d.y * (half + r)
		p = _round_things(p, r, y)
		if p.distance_to(was) < 0.0005:
			break
	return p


## Out of the boxes that stand there.
func _round_things(p: Vector2, r: float, y: float) -> Vector2:
	for b: VetDashSolids.Box in solid_near(p):
		if not b.walk or b.xf.origin.y + b.half.y < y + 0.35 or b.xf.origin.y - b.half.y > y + 1.7:
			continue
		var q := b.inv * Vector3(p.x, b.xf.origin.y, p.y)
		var near := Vector2(clampf(q.x, -b.half.x, b.half.x), clampf(q.z, -b.half.z, b.half.z))
		var off := Vector2(q.x, q.z) - near
		var far := off.length()
		if far >= r:
			continue
		var to := near + off / far * r if far > 0.0001 else Vector2.ZERO
		if far <= 0.0001:
			var gx := b.half.x - absf(q.x)
			var gz := b.half.z - absf(q.z)
			to = Vector2(signf(q.x) * (b.half.x + r), q.z) if gx < gz else Vector2(q.x, signf(q.z) * (b.half.z + r))
		var w := b.xf * Vector3(to.x, 0, to.y)
		p = Vector2(w.x, w.z)
	return p


# ================================================================ what stands there

## The ground, the planks and the bags, once dig() is done and the holes are in.
func raise_up(biome := "mimban", free := Callable()) -> void:
	dug.settle()
	noise.set_meta("trenches", dug)
	_survey()
	var ground := Terrain.build_ground(noise, flat, Terrain.biome(biome), biome)
	ground_mat = (ground.material_override as ShaderMaterial).duplicate()
	_ground_in_pieces(ground)
	scarred(ground_mat)
	var r := RandomNumberGenerator.new()
	r.seed = 5
	view = RunView.new()
	add_child(view)
	_before(view)
	view.build(dug, bare, r, free if free.is_valid() else func(_p: Vector2) -> bool: return false)
	for w: Array in view.wet:
		var r2: Rect2 = w[0]
		for i in range(floori(r2.position.x / GRID), ceili(r2.end.x / GRID)):
			for j in range(floori(r2.position.y / GRID), ceili(r2.end.y / GRID)):
				_water[Vector2i(i, j)] = w[1]
	for k: Array in view.tops:
		bags[_key(k[0], Trenches.DIRS4.find(k[1]))] = float(view.tops[k])


## What the boards have to know before they go up: where a roof is, where none of them stand.
func _before(_v: RunView) -> void:
	pass


## Cut up: no more than eight lamps shine on one mesh.
func _ground_in_pieces(ground: MeshInstance3D) -> void:
	var a := ground.mesh.surface_get_arrays(0)
	var xs := dug.lines(true, dug.span.x, Terrain.SIZE / Terrain.RES)
	var zs := dug.lines(false, dug.span.y, Terrain.SIZE / Terrain.RES)
	ground.free()
	var cut := func(all: PackedFloat32Array) -> Array:
		var out := [0]
		for i in all.size():
			if all[i] - all[out[-1]] > LAMP_TILE * Trenches.CELL:
				out.append(i)
		if out[-1] != all.size() - 1:
			out.append(all.size() - 1)
		return out
	var cx: Array = cut.call(xs)
	var cz: Array = cut.call(zs)
	var wide := xs.size()
	for p in cz.size() - 1:
		for q in cx.size() - 1:
			var w: int = cx[q + 1] - cx[q] + 1
			var h: int = cz[p + 1] - cz[p] + 1
			var b := []
			b.resize(Mesh.ARRAY_MAX)
			for what in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_TANGENT, Mesh.ARRAY_COLOR, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_TEX_UV2]:
				if a[what] == null:
					continue
				var per := 4 if what == Mesh.ARRAY_TANGENT else 1
				var some: Variant = a[what].slice(0, 0)
				for j in h:
					var from: int = ((cz[p] + j) * wide + cx[q]) * per
					some.append_array(a[what].slice(from, from + w * per))
				b[what] = some
			var ix := PackedInt32Array()
			for j in h - 1:
				for i in w - 1:
					var k := j * w + i
					ix.append_array([k, k + 1, k + w, k + 1, k + w + 1, k + w])
			b[Mesh.ARRAY_INDEX] = ix
			var m := ArrayMesh.new()
			m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, b)
			var n := MeshInstance3D.new()
			n.mesh = m
			n.material_override = ground_mat
			n.set_meta("ground", true)
			add_child(n)


## The land goes on past its edge, coarser, into the fog.
func beyond(wide := 42.0) -> void:
	var lines := func(half: float) -> PackedFloat32Array:
		var out := PackedFloat32Array()
		var x := -half - wide
		while x < half + wide + 0.1:
			out.append(x)
			x += 0.5 if absf(absf(x + 0.25) - half) < 1.0 else 3.0
		return out
	var ring := RunDugout.earth(self, lines.call(_half.x), lines.call(_half.y), func(px: float, pz: float) -> float:
		return NAN if absf(px) < _half.x - 0.6 and absf(pz) < _half.y - 0.6 else bare(px, pz) - 0.05)
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ring.set_meta("ground", true)
	ring.set_meta("far", true)
	add_child(ring)


## Once everything stands.
func settled() -> void:
	super()
	ways = _ways()


func _ways() -> RunWays:
	return RunWays.new().setup(self, in_open)


## The same for those who go about on the ground up there.
func ways_up() -> RunWays:
	if in_open:
		return ways
	if _ways_up == null:
		_ways_up = RunWays.new().setup(self, true)
	return _ways_up


## Something one can get down behind (or walk round): it stands on the ground at `at`.
func cover(id: String, at: Vector3, size: Vector3, yaw := 0.0) -> VetDashCover:
	var c := VetDashCover.new().setup(id, "crate", at, size, yaw, 999, size.y < 1.3)
	covers.append(c)
	solids.add(at + Vector3.UP * size.y * 0.5, size, yaw, id)
	return c


func ladder_at(c: Vector2i, side: int, aside := 0.0) -> Dictionary:
	var d: Vector2i = Trenches.DIRS4[side]
	var m := dug.mid(c) + Vector2(d) * (Trenches.CELL * 0.5 - 0.16) + Vector2(TrenchView.along(d)) * aside
	var foot := Vector3(m.x, deck(m.x, m.y), m.y)
	RidgeKit.ladder(self, self, foot, -Vector3(d.x, 0, d.y), dug.deep + 0.25)
	var up := m + Vector2(d) * 0.85
	var out := {"foot": foot - Vector3(d.x, 0, d.y) * 0.42, "out": Vector2(d), "top": Vector3(up.x, top(up.x, up.y), up.y)}
	ladders.append(out)
	return out


## The fog of a night on Mimban, over the sky of the ridge (its SKIES).
func night_air(s: Dictionary) -> void:
	sky("mimban", s.look, {"sky": "mire", "tint": s.tint, "gain": s.gain, "haze": s.haze, "haze_high": 0.5, "haze_most": 1.0, "sun": s.sun, "sun_e": s.sun_e, "pitch": s.pitch, "yaw": s.yaw,
		"ambient": s.ambient, "fill": s.fill, "fog": s.fog, "exposure": s.exposure}, float(s.get("shadows", 34.0)))
	env.ssao_enabled = false
	rim = 0.25
	rim_col = Color("a8c4ff")
	sound = "wind"
	sound_db = -16.0
	mist = MireFog.new(s.fog_look, float(s.get("glow_yaw", s.yaw)), Vector2(20, 22))
	mist.quiet = true
	mist.mat.set_shader_parameter("thick", s.thick)
	mist.mat.set_shader_parameter("tall", s.tall)
	mist.mat.set_shader_parameter("near_clear", float(s.get("near_clear", 1.6)))
	for k in ["shade", "bright"]:
		var c := Color(String(s[k]))
		mist.mat.set_shader_parameter(k, Vector3(c.r, c.g, c.b))
	add_child(mist)
