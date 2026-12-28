class_name FuelCart
## The cart her fuel comes in, and the hose from it: a tank in its cradle on a
## low frame, the pump behind it with the hose's reel on its side, a bar to pull
## it by. All of it out of one painted sheet (tools/fuel_cart.py), so it's one
## material and two meshes. Its front is towards -z, its floor is y = 0.

const SHEET := "res://assets/ship/fuel_cart.jpg"
const BUMPS := "res://assets/ship/fuel_cart_n.jpg"
const ACROSS := Vector2(2048, 1024)
## Where each part is on it, in pixels (800 a metre): the same as in the tool.
const PLACES := {"tank": Rect2(4, 4, 688, 780), "front": Rect2(700, 4, 656, 448), "side": Rect2(1364, 4, 352, 448), "dome": Rect2(1724, 4, 300, 300),
	"top": Rect2(700, 460, 688, 384), "hatch": Rect2(1396, 460, 336, 240), "steel": Rect2(1740, 312, 296, 140), "bare": Rect2(1396, 708, 336, 200),
	"yellow": Rect2(1740, 460, 296, 180), "rubber": Rect2(1740, 648, 296, 180), "stripes": Rect2(4, 792, 688, 100), "frame": Rect2(4, 900, 688, 100),
	"wheel": Rect2(700, 852, 168, 168), "tyre": Rect2(876, 852, 330, 168), "plate": Rect2(1214, 852, 174, 168), "reel": Rect2(1740, 836, 184, 184)}
## Half as wide as the hose is.
const HOSE := 0.042
const TANK := Vector3(0, 0.68, -0.29)
const ROUND := 0.31
## (a cylinder's own way is up: along the cart, and out to its side)
const ALONG := Basis(Vector3(1, 0, 0), Vector3(0, 0, 1), Vector3(0, -1, 0))
const OUT := Basis(Vector3(0, 1, 0), Vector3(-1, 0, 0), Vector3(0, 0, 1))

static var _paint: StandardMaterial3D
static var _dark: StandardMaterial3D

var _st := SurfaceTool.new()
var _n := 0


static func build(cart: Node3D) -> void:
	var f := FuelCart.new()
	f._st.begin(Mesh.PRIMITIVE_TRIANGLES)
	f._frame()
	f._tank()
	f._pump()
	f._reel()
	var m := MeshInstance3D.new()
	m.name = "Cart"
	m.mesh = f._shade(f._done(), Vector2(0.44, 0.88), 0.22)
	cart.add_child(m)


static func wheel(up: Node3D, at: Vector3) -> void:
	var f := FuelCart.new()
	f._st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var way := Transform3D(OUT if at.x < 0.0 else OUT * Basis(Vector3.RIGHT, PI), Vector3.ZERO)
	f._turned([[0.105, -0.052], [0.138, -0.055], [0.15, -0.042], [0.15, 0.042], [0.138, 0.055], [0.105, 0.052]], way, "tyre", 3)
	f._turned([[0.105, 0.052], [0.098, 0.03]], way, "rubber", 1)
	f._disc(0.106, way.translated_local(Vector3(0, 0.032, 0)), "wheel", 0.66)
	f._turned([[0.034, 0.032], [0.034, 0.062], [0.024, 0.07], [0.0, 0.07]], way, "bare", 1, 12)
	var w := Node3D.new()
	w.name = "Wheel%d" % up.get_child_count()
	w.position = at
	up.add_child(w)
	var m := MeshInstance3D.new()
	m.mesh = f._done()
	w.add_child(m)


## The hose through `way`, from her cart to what it's screwed onto in her side
## (`end`, its own way straight into her). `floor`: the deck, in the same space.
static func hose(way: Array, end: Transform3D, floor: Transform3D) -> Mesh:
	var f := FuelCart.new()
	f._st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var line := _line(way)
	f._pipe(line, HOSE, "rubber")
	# A sleeve of ribs where it bends up to her, a clamp at the end of that.
	var tail: Array = line.slice(line.size() - 9)
	f._pipe(tail, HOSE + 0.009, "rubber", 2.4)
	# The coupling: her own flange with its bolts, the collar with its grips, the
	# two levers that lock it, the ferrule the hose is pressed into.
	f._turned([[0.0, 0.05], [0.112, 0.05], [0.112, 0.022], [0.106, 0.016], [0.0, 0.016]], end, "bare", 2, 28)
	f._disc(0.108, end.rotated_local(Vector3.RIGHT, PI).translated_local(Vector3(0, -0.0155, 0)), "plate", 1.0)
	f._turned([[0.062, 0.016], [0.078, 0.008], [0.078, -0.012], [0.071, -0.018], [0.071, -0.03], [0.078, -0.036], [0.078, -0.056], [0.071, -0.062], [0.071, -0.072], [0.076, -0.078], [0.07, -0.092], [0.058, -0.094]], end, "yellow", 2, 24)
	f._turned([[0.06, -0.09], [0.06, -0.118], [0.056, -0.122], [0.056, -0.136], [0.062, -0.14], [0.062, -0.156], [0.05, -0.164]], end, "bare", 1, 20)
	for a in [0.0, PI]:
		var by := end.rotated_local(Vector3.UP, a)
		f._box(Vector3(0.018, 0.03, 0.036), by.translated_local(Vector3(0.082, -0.022, 0)), {}, "bare", 0.004)
		f._box(Vector3(0.011, 0.13, 0.024), by.translated_local(Vector3(0.098, -0.076, 0)).rotated_local(Vector3.BACK, -0.14), {}, "steel", 0.003)
	return _lies_on(f._done(), line, floor)


# ---------------------------------------------------------------- its parts

func _frame() -> void:
	for sx in [-1.0, 1.0]:
		for z in [-0.445, 0.445]:
			_box(Vector3(0.07, 0.10, 0.89), Transform3D(Basis.IDENTITY, Vector3(sx * 0.36, 0.285, z)), {}, "frame", 0.006)
		# (a guard over each wheel)
		for z in [-0.6, 0.6]:
			for e in [[-0.115, 0.045, 0.55], [0.0, 0.075, 0.0], [0.115, 0.045, -0.55]]:
				_box(Vector3(0.15, 0.012, 0.13), Transform3D(Basis(Vector3.RIGHT, -float(e[2])), Vector3(sx * 0.485, 0.27 + float(e[1]), z + float(e[0]))), {}, "steel", 0.003)
	for z in [-0.6, -0.02, 0.6]:
		_box(Vector3(0.66, 0.07, 0.08), Transform3D(Basis.IDENTITY, Vector3(0, 0.285, z)), {}, "frame", 0.005)
	for z in [-0.6, 0.6]:
		_turned([[0.022, -0.46], [0.022, 0.46]], Transform3D(OUT, Vector3(0, 0.15, z)), "bare", 1, 10)
	for z in [-0.92, 0.92]:
		_box(Vector3(0.98, 0.13, 0.05), Transform3D(Basis.IDENTITY, Vector3(0, 0.285, z)), {}, "stripes", 0.007)
	# The bar it's pulled by, folded up against its front.
	for sx in [-1.0, 1.0]:
		_box(Vector3(0.05, 0.07, 0.06), Transform3D(Basis.IDENTITY, Vector3(sx * 0.2, 0.31, -0.965)), {}, "steel", 0.005)
		_rod(Vector3(sx * 0.2, 0.30, -0.97), Vector3(sx * 0.12, 0.98, -1.0), 0.016, "yellow")
	_rod(Vector3(-0.17, 0.98, -1.0), Vector3(0.17, 0.98, -1.0), 0.021, "rubber")


func _tank() -> void:
	const HALF := 0.43
	const SIDES := 14
	for sx in [-1.0, 1.0]:
		var first := _n
		for i in SIDES + 1:
			var a := PI * i / SIDES
			var out := Vector3(sx * sin(a), cos(a), 0)
			for k in 2:
				# (what's written on it reads from left to right on both sides)
				_put(TANK + out * ROUND + Vector3(0, 0, -sx * HALF * (2 * k - 1)), out, "tank", Vector2(k, float(i) / SIDES))
		for i in SIDES:
			var a := first + i * 2
			_quad(a, a + 1, a + 3, a + 2)
	for sz in [-1.0, 1.0]:
		_dome(TANK + Vector3(0, 0, sz * HALF), sz)
		var strap := Transform3D(ALONG, TANK + Vector3(0, 0, sz * 0.3))
		_turned([[ROUND, -0.027], [ROUND + 0.008, -0.024], [ROUND + 0.008, 0.024], [ROUND, 0.027]], strap, "steel", 6, 28)
		_box(Vector3(0.60, 0.15, 0.08), Transform3D(Basis.IDENTITY, Vector3(0, 0.40, TANK.z + sz * 0.3)), {}, "frame", 0.006)
		for sx in [-1.0, 1.0]:     # (its buckle)
			_box(Vector3(0.03, 0.07, 0.07), Transform3D(Basis(Vector3.BACK, sx * 0.5), TANK + Vector3(sx * 0.28, 0.165, sz * 0.3)), {}, "bare", 0.004)
	var top := Transform3D(Basis.IDENTITY, TANK + Vector3(0, ROUND, 0))
	_turned([[0.10, -0.012], [0.10, 0.014], [0.082, 0.018], [0.082, 0.045], [0.0, 0.045]], top, "steel", 2, 20)
	_turned([[0.07, 0.045], [0.07, 0.066], [0.062, 0.074], [0.0, 0.074]], top, "yellow", 1, 16)
	_box(Vector3(0.15, 0.016, 0.022), top.translated_local(Vector3(0, 0.082, 0)).rotated_local(Vector3.UP, 0.5), {}, "bare", 0.004)
	# (a pipe out of the bottom of it, back to the pump)
	_rod(TANK + Vector3(0.12, -0.22, 0.40), Vector3(0.12, 0.44, 0.45), 0.03, "bare")


func _pump() -> void:
	var at := Transform3D(Basis.IDENTITY, Vector3(0, 0.60, 0.62))
	_box(Vector3(0.82, 0.56, 0.44), at, {"+z": "front", "-z": "front", "+x": "side", "-x": "side"}, "frame", 0.008)
	_box(Vector3(0.86, 0.035, 0.48), Transform3D(Basis.IDENTITY, Vector3(0, 0.885, 0.62)), {"+y": "top"}, "frame", 0.006)
	# A bent hatch on top of it, that somebody's always beating flat: one corner
	# still stands up.
	var lid := Transform3D(Basis.from_euler(Vector3(0, 0.12, 0)), Vector3(0.02, 0.915, 0.68))
	const NX := 9
	const NZ := 7
	var first := _n
	for j in NZ + 1:
		for i in NX + 1:
			var u := Vector2(float(i) / NX, float(j) / NZ)
			_put(lid * _bent(u), lid.basis * (_bent(u + Vector2(0, 0.02)) - _bent(u - Vector2(0, 0.02))).cross(_bent(u + Vector2(0.02, 0)) - _bent(u - Vector2(0.02, 0))).normalized(), "hatch", u)
	for j in NZ:
		for i in NX:
			var a := first + j * (NX + 1) + i
			_quad(a, a + 1, a + NX + 2, a + NX + 1)
	for e in [[0.0, 0.0, 1.0, 0.0], [1.0, 0.0, 1.0, 1.0], [1.0, 1.0, 0.0, 1.0], [0.0, 1.0, 0.0, 0.0]]:      # (its edge)
		var out := (lid.basis * Vector3(float(e[3]) - float(e[1]), 0, float(e[0]) - float(e[2]))).normalized()
		first = _n
		for i in 9:
			var u := Vector2(lerpf(e[0], e[2], i / 8.0), lerpf(e[1], e[3], i / 8.0))
			var p := _bent(u)
			_put(lid * p, out, "steel", Vector2(i / 8.0, 0.0))
			_put(lid * Vector3(p.x, p.y - 0.016, p.z), out, "steel", Vector2(i / 8.0, 0.2))
		for i in 8:
			_quad(first + i * 2, first + i * 2 + 2, first + i * 2 + 3, first + i * 2 + 1)
	for x in [-0.13, 0.13]:      # (its hinges)
		_turned([[0.0, -0.035], [0.011, -0.035], [0.011, 0.035], [0.0, 0.035]], lid * Transform3D(OUT, Vector3(x, 0.014, -0.152)), "bare", 1, 10)


## The hatch's plate over 0..1 across it.
static func _bent(u: Vector2) -> Vector3:
	var up := smoothstep(0.62, 1.25, u.x * 0.55 + u.y * 0.6) * 0.045 + 0.004 * sin(u.x * 7.0) * u.y
	return Vector3((u.x - 0.5) * 0.42, 0.012 + up, (u.y - 0.5) * 0.30)


## On its side to her, what's left of the hose wound on it.
func _reel() -> void:
	var at := Transform3D(OUT, Vector3(-0.46, 0.62, 0.62))
	for y in [-0.042, 0.042]:
		_turned([[0.226, y - 0.004], [0.232, y - 0.007], [0.232, y + 0.007], [0.226, y + 0.004]], at, "steel", 4, 28)
	_disc(0.228, at.translated_local(Vector3(0, 0.046, 0)), "reel", 0.95)
	_disc(0.228, at.translated_local(Vector3(0, 0.038, 0)).rotated_local(Vector3.RIGHT, PI), "reel", 0.95)
	_disc(0.228, at.translated_local(Vector3(0, -0.038, 0)), "reel", 0.95)
	var coil := []
	for k in 9:
		coil.append([0.165 + 0.022 * absf(sin(PI * k / 4.0)), -0.038 + 0.0095 * k])
	_turned(coil, at, "rubber", 4, 24)
	_turned([[0.052, 0.046], [0.052, 0.062], [0.038, 0.072], [0.0, 0.072]], at, "bare", 1, 14)
	# (and the crank that winds it in)
	_box(Vector3(0.022, 0.012, 0.15), at.translated_local(Vector3(0, 0.078, 0.06)), {}, "steel", 0.003)
	_turned([[0.014, 0.08], [0.014, 0.14], [0.0, 0.14]], at.translated_local(Vector3(0, 0, 0.122)), "rubber", 1, 10)


# ---------------------------------------------------------------- how it's made

func _put(at: Vector3, out: Vector3, place: String, uv: Vector2) -> void:
	var r: Rect2 = PLACES[place]
	_st.set_normal(out)
	_st.set_uv((r.position + Vector2(0.5, 0.5) + uv * (r.size - Vector2.ONE)) / ACROSS)
	_st.add_vertex(at)
	_n += 1


func _quad(a: int, b: int, c: int, d: int) -> void:
	for q in [a, b, c, a, c, d]:
		_st.add_index(q)


## A box with its edges cut. `faces`: what's painted on which side of it ("+y"),
## the rest is `other`, as much of that as it is big.
func _box(size: Vector3, at: Transform3D, faces: Dictionary, other: String, cut: float) -> void:
	var h := size / 2.0
	for e in [["+x", Vector3.RIGHT, Vector3.FORWARD, Vector3.UP], ["-x", Vector3.LEFT, Vector3.BACK, Vector3.UP], ["+z", Vector3.BACK, Vector3.RIGHT, Vector3.UP],
			["-z", Vector3.FORWARD, Vector3.LEFT, Vector3.UP], ["+y", Vector3.UP, Vector3.RIGHT, Vector3.FORWARD], ["-y", Vector3.DOWN, Vector3.RIGHT, Vector3.BACK]]:
		var out: Vector3 = e[1]
		var over: Vector3 = e[2]
		var up: Vector3 = e[3]
		var wide := absf(over.dot(h))
		var tall := absf(up.dot(h))
		var place: String = faces.get(e[0], other)
		var r: Rect2 = PLACES[place]
		var part := Vector2.ONE if faces.has(e[0]) else Vector2(minf(1.0, wide * 1600.0 / r.size.x), minf(1.0, tall * 1600.0 / r.size.y))
		if tall > wide * 2.0 and not faces.has(e[0]):
			part = Vector2(minf(1.0, wide * 1600.0 / r.size.x), 1.0)
		var first := _n
		# (the flat of it, then a strip out to the middle of each cut edge)
		for ring in 2:
			for c in [Vector2(-1, 1), Vector2(1, 1), Vector2(1, -1), Vector2(-1, -1)]:
				var p: Vector3
				var n := out
				if ring == 0:
					p = out * absf(out.dot(h)) + over * float(c.x) * (wide - cut) + up * float(c.y) * (tall - cut)
				else:
					p = out * (absf(out.dot(h)) - cut * 0.5) + over * float(c.x) * (wide - cut * 0.5) + up * float(c.y) * (tall - cut * 0.5)
					n = (out + over * float(c.x) + up * float(c.y)).normalized()
				var k := (1.0 - cut / maxf(wide, 0.001)) if ring == 0 else 1.0
				_put(at * p, (at.basis * n).normalized(), place, Vector2(0.5 + 0.5 * float(c.x) * k, 0.5 - 0.5 * float(c.y) * k) * part)
		_quad(first, first + 1, first + 2, first + 3)
		for i in 4:
			var j := (i + 1) % 4
			_quad(first + 4 + i, first + 4 + j, first + j, first + i)


## Something round about its own y: `line` is [how far out, how high] along it,
## the sheet goes `times` round it (there and back, so there's no seam).
func _turned(line: Array, at: Transform3D, place: String, times: int, sides := 18) -> void:
	var way := 1.0 if float(line[-1][1]) >= float(line[0][1]) else -1.0
	var long := 0.0
	for i in range(1, line.size()):
		long += Vector2(line[i][0], line[i][1]).distance_to(Vector2(line[i - 1][0], line[i - 1][1]))
	var tall := minf(1.0, long * 800.0 / (PLACES[place] as Rect2).size.y)
	if place == "tyre":
		tall = 1.0
	var gone := 0.0
	for i in range(1, line.size()):
		var a := Vector2(line[i - 1][0], line[i - 1][1])
		var b := Vector2(line[i][0], line[i][1])
		var d := (b - a) * way
		if d.length() < 0.0001:
			continue
		var flat := Vector2(d.y, -d.x).normalized()
		var from := gone
		gone += a.distance_to(b)
		var first := _n
		for k in sides + 1:
			var turn := TAU * k / sides
			var out := Vector3(cos(turn), 0, -sin(turn))
			var u := absf(fposmod(float(k) / sides * times + 1.0, 2.0) - 1.0) if times > 1 else absf(2.0 * k / sides - 1.0)
			var n := (at.basis * (out * flat.x + Vector3.UP * flat.y)).normalized()
			_put(at * (out * a.x + Vector3.UP * a.y), n, place, Vector2(u, from / long * tall))
			_put(at * (out * b.x + Vector3.UP * b.y), n, place, Vector2(u, gone / long * tall))
		for k in sides:
			var q := first + k * 2
			if way > 0.0:
				_quad(q + 1, q + 3, q + 2, q)
			else:
				_quad(q, q + 2, q + 3, q + 1)


## A round plate facing its own y, `part` of the way out to the edge of its place.
func _disc(r: float, at: Transform3D, place: String, part: float) -> void:
	const SIDES := 24
	var first := _n
	_put(at.origin, (at.basis * Vector3.UP).normalized(), place, Vector2(0.5, 0.5))
	for k in SIDES + 1:
		var a := TAU * k / SIDES
		_put(at * Vector3(cos(a) * r, 0, -sin(a) * r), (at.basis * Vector3.UP).normalized(), place, Vector2(0.5 + cos(a) * 0.5 * part, 0.5 - sin(a) * 0.5 * part))
	for k in SIDES:
		for q in [first, first + k + 2, first + k + 1]:
			_st.add_index(q)


## One end of the tank.
func _dome(at: Vector3, sz: float) -> void:
	const SIDES := 28
	const RINGS := 6
	var first := _n
	for i in RINGS + 1:
		var a := PI / 2.0 * i / RINGS
		for k in SIDES + 1:
			var t := TAU * k / SIDES
			var out := Vector3(cos(t), sin(t), 0)
			var n := (out * cos(a) + Vector3(0, 0, sz * sin(a) / 0.36)).normalized()
			_put(at + out * cos(a) * ROUND + Vector3(0, 0, sz * sin(a) * ROUND * 0.36), n, "dome", Vector2(0.5 + out.x * sz * cos(a) * 0.48, 0.5 - out.y * cos(a) * 0.48))
	for i in RINGS:
		for k in SIDES:
			var a := first + i * (SIDES + 1) + k
			if sz > 0.0:
				_quad(a + SIDES + 1, a + SIDES + 2, a + 1, a)
			else:
				_quad(a, a + 1, a + SIDES + 2, a + SIDES + 1)


func _rod(a: Vector3, b: Vector3, r: float, place: String) -> void:
	var up := (b - a).normalized()
	var x := up.cross(Vector3(0.31, 0.17, 0.93)).normalized()
	_turned([[0.0, 0.0], [r, 0.0], [r, a.distance_to(b)], [0.0, a.distance_to(b)]], Transform3D(Basis(x, up, x.cross(up)), a), place, 1, 10)


## Points close together along a soft way through these.
static func _line(way: Array) -> Array:
	var c := Curve3D.new()
	for i in way.size():
		var d: Vector3 = ((way[mini(i + 1, way.size() - 1)] as Vector3) - (way[maxi(i - 1, 0)] as Vector3)) / 6.0
		c.add_point(way[i], -d, d)
	var n := int(c.get_baked_length() / 0.045) + 2
	var line := []
	for i in n + 1:
		line.append(c.sample_baked(c.get_baked_length() * i / n, true))
	# (thick rubber: no sharp corners in it)
	for j in 14:
		for i in range(1, n):
			line[i] = ((line[i - 1] as Vector3) + (line[i] as Vector3) * 2.0 + (line[i + 1] as Vector3)) / 4.0
	return line


## A round pipe along a line of points, ribbed every so often (`ribs` times as often).
func _pipe(line: Array, r: float, place: String, ribs := 1.0) -> void:
	const SIDES := 12
	var side := Vector3.ZERO
	var v := 0.0
	var tall := (PLACES[place] as Rect2).size.y / 800.0 / ribs
	var last := line.size() - 1
	for i in line.size():
		var p: Vector3 = line[i]
		var on: Vector3 = ((line[mini(i + 1, last)] as Vector3) - (line[maxi(i - 1, 0)] as Vector3)).normalized()
		# (its section comes along with it without twisting)
		side = (side - on * side.dot(on)).normalized() if side != Vector3.ZERO else on.cross(Vector3(0.3, 0.2, 1.0)).normalized()
		for again in 2:
			# (each piece ends on one ring and the next begins on its twin)
			if again == 0 and i == 0 or again == 1 and i == last:
				continue
			for k in SIDES + 1:
				var out := side.rotated(on, TAU * k / SIDES)
				_put(p + out * r, out, place, Vector2(absf(2.0 * k / SIDES - 1.0), v if again == 1 else minf(1.0, v + (line[i - 1] as Vector3).distance_to(p) / tall)))
			if again == 0:
				for k in SIDES:
					var a := _n - 2 * (SIDES + 1) + k
					_quad(a, a + SIDES + 1, a + SIDES + 2, a + 1)
				v += (line[i - 1] as Vector3).distance_to(p) / tall
				if v > 1.0 - 0.045 / tall:
					v = 0.0


func _done() -> ArrayMesh:
	if _paint == null:
		_paint = StandardMaterial3D.new()
		_paint.albedo_texture = load(SHEET)
		_paint.normal_enabled = true
		_paint.normal_texture = load(BUMPS)
		_paint.metallic = 0.2
		_paint.metallic_specular = 0.4
		_paint.roughness = 0.62
	_st.generate_tangents()
	_st.set_material(_paint)
	return _st.commit()


# ---------------------------------------------------------------- the dark under it

## (No lamp here throws a shadow, and without one it hangs over the deck.)
static func _dim() -> StandardMaterial3D:
	if _dark == null:
		_dark = StandardMaterial3D.new()
		_dark.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_dark.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_dark.vertex_color_use_as_albedo = true
		_dark.disable_receive_shadows = true
	return _dark


## Under the cart: `half` its size, `soft` how far it fades past that.
func _shade(mesh: ArrayMesh, half: Vector2, soft: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var xs := [-half.x - soft, -half.x, half.x, half.x + soft]
	var zs := [-half.y - soft, -half.y, half.y, half.y + soft]
	for z in 4:
		for x in 4:
			st.set_color(Color(0, 0, 0, 0.72 if x in [1, 2] and z in [1, 2] else 0.0))
			st.add_vertex(Vector3(xs[x], 0.008, zs[z]))
	for z in 3:
		for x in 3:
			var a := z * 4 + x
			# (a corner is cut the way that keeps it round)
			for q in ([a, a + 1, a + 4, a + 1, a + 5, a + 4] if (x == 0) == (z == 0) or x == 1 or z == 1 else [a, a + 1, a + 5, a, a + 5, a + 4]):
				st.add_index(q)
	st.set_material(_dim())
	return st.commit(mesh)


## Along the deck under a hose: dark and narrow where it lies, wider and gone
## where it lifts off.
static func _lies_on(mesh: ArrayMesh, line: Array, floor: Transform3D) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var to := floor.affine_inverse()
	for i in line.size():
		var p: Vector3 = to * (line[i] as Vector3)
		var on: Vector3 = to.basis * ((line[mini(i + 1, line.size() - 1)] as Vector3) - (line[maxi(i - 1, 0)] as Vector3))
		on.y = 0.0
		var side := on.normalized().cross(Vector3.UP) if on.length() > 0.004 else Vector3.ZERO
		var high := maxf(0.0, p.y - HOSE - 0.012)
		var dark := 0.8 * exp(-high / 0.09)
		for k in 5:
			var x := (k - 2) / 2.0 * (HOSE * 2.3 + high * 0.6)
			st.set_color(Color(0, 0, 0, dark * [0.0, 0.62, 1.0, 0.62, 0.0][k]))
			st.add_vertex(floor * (Vector3(p.x, 0.007, p.z) + side * x))
	for i in line.size() - 1:
		for k in 4:
			var a := i * 5 + k
			for q in [a, a + 5, a + 1, a + 1, a + 5, a + 6]:
				st.add_index(q)
	st.set_material(_dim())
	return st.commit(mesh)
