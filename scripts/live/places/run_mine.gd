class_name RunMine
extends RunLand
## The old mine between the ruined trench and command: a net of ways no wider
## than a man, one level of it. What one sees of the rock is a model
## (tools/mine_mesh.py digs it by the plan in tools/mine_plan.py), and that tool
## writes down how much room there is everywhere, how deep the floor lies and
## how high the roof is: data/run_mine.json. The timber, the rails and all that
## was left there are put in here (RunTimber, RunMineDress).
##
## Nobody sees far in it, so it is shown piece by piece: what can be seen from
## where one stands is written down there too.

const PLAN := "res://data/run_mine.json"
const ROCK := "res://assets/env/mine/mine.glb"
const AIR := Color("040507")             ## what is left at the end of a tunnel
const SHINES := 1.9                      ## metres: so near to what he looks at a lantern has to be for him to do without his visor

## What light there is without any lamp: all round, on the rock, on the timber.
const LAMP_ON := [0.10, 0.035, 0.020]

var half := 0.0                          ## metres from the middle to the edge of the plan
var lines_ := {}                         ## name -> {letter, main, pts: PackedVector3Array}: the ways, as lines on the floor
var main := PackedVector3Array()         ## the right way, from one end to the other
var shut: Array = []                     ## what closes the ways nobody gets down: {way, kind, at, into, wide}
var rock: ShaderMaterial
var soil: ShaderMaterial                ## the same, all loose earth: heaps, what the droids dug out
var open_air: Array = []                ## the ways out: [where, how many metres in the day gets]
var _back: OmniLight3D                 # light off what his lamp lights
var visor: RunVisor
var timber: RunTimber
var dress: RunMineDress                  ## what lies about in it
var pool: RunPool                        ## the low water
var tall_ways: RunWays                   ## for the droids: they don't crawl
var nooks: RunNooks                      ## where one of them can lie in wait
var spot_lit := Vector3.INF              ## where your lamp falls on the rock
var lanterns: Array[Dictionary] = []     ## as RidgeKit.lantern() has them, with "at" and "reach"
var here := Vector2i(-99, -99)           ## the tile one looks from
var seen := {}                           ## the pieces one can see from there
var _room: PackedByteArray
var _over: PackedByteArray
var _deep := PackedFloat32Array()
var _fine := 0.2
var _n_fine := 0
var _step := 0.85
var _n_deep := 0
var _view := 5
var _sees := {}                          # tile -> [piece]
var _hulls := {}                         # piece -> [TriangleMesh, AABB]
var _parts: Array = []                   # [node, [piece]]: shown while one of those is seen
var _t := 0.0
var _spot_t := 0.0
var _burst: Array = []                   # lights for flares(): {light, left, long, power}


func _init() -> void:
	super()
	var f: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(PLAN))
	plan = f.rows
	half = plan.size() * Trenches.CELL * 0.5
	_fine = f.fine
	_n_fine = int(f.n)
	_step = f.step
	_n_deep = int(f.m)
	_view = int(f.view)
	_room = _unpacked(f.room, _n_fine * _n_fine)
	_over = _unpacked(f.over, _n_fine * _n_fine)
	var deep := _unpacked(f.floor, _n_deep * _n_deep * 2)
	_deep.resize(_n_deep * _n_deep)
	for i in _deep.size():
		_deep[i] = deep.decode_s16(i * 2) / 1000.0
	for w: Dictionary in f.ways:
		lines_[w.name] = {"letter": w.letter, "main": w.main, "pts": _points(w.pts)}
	main = _points(f.main)
	for s: Dictionary in f.shut:
		shut.append({"way": s.way, "kind": s.kind, "at": Vector2(s.x, s.z), "into": Vector2(s.dx, s.dz), "wide": float(s.wide)})
	for k: String in f.sees:
		_sees[Vector2i(int(k) % plan.size(), int(k) / plan.size() - Trenches.PAST)] = PackedInt32Array(f.sees[k])


static func _unpacked(what: String, size: int) -> PackedByteArray:
	return Marshalls.base64_to_raw(what).decompress(size, FileAccess.COMPRESSION_DEFLATE)


static func _points(all: Array) -> PackedVector3Array:
	var out := PackedVector3Array()
	for p: Array in all:
		out.append(Vector3(p[0], p[1], p[2]))
	return out


func build(_words := []) -> void:
	open_up()
	dressed()
	settled()


## The rock and the dark.
func open_up() -> void:
	dig(3)
	env.background_color = AIR
	env.ambient_light_color = Color("8a94a6")
	env.ambient_light_energy = LAMP_ON[0]
	env.tonemap_exposure = 1.15
	env.fog_enabled = true
	env.fog_light_color = AIR
	env.fog_light_energy = 1.0
	env.fog_density = 0.045
	env.fog_sky_affect = 0.0
	sun.visible = false
	rim = 0.0
	rock = ShaderMaterial.new()
	rock.shader = load("res://scripts/ridge/run/run_rock.gdshader")
	rock.set_shader_parameter("rock", load("res://assets/ground/rock035_albedo.jpg"))
	rock.set_shader_parameter("rock_normal", load("res://assets/ground/rock035_normal.jpg"))
	rock.set_shader_parameter("dirt", load("res://assets/ground/brown_mud_rocks_01_albedo.jpg"))
	rock.set_shader_parameter("dirt_normal", load("res://assets/ground/brown_mud_rocks_01_normal.jpg"))
	rock.set_shader_parameter("dark", LAMP_ON[1])
	soil = rock.duplicate()
	soil.set_shader_parameter("earthy", 1.0)
	for what: String in ["log", "plank", "iron", "rail"]:
		(RunTimber.skin(what) as ShaderMaterial).set_shader_parameter("dark", LAMP_ON[2])
	var all: Node = (load(ROCK) as PackedScene).instantiate()
	for m: MeshInstance3D in all.find_children("*", "MeshInstance3D", true, false):
		var n := MeshInstance3D.new()
		n.mesh = m.mesh
		n.material_override = rock
		add_child(n)
		var key := int(String(m.name).get_slice("_", 1))
		_hulls[key] = [m.mesh.generate_triangle_mesh(), m.mesh.get_aabb().grow(0.05)]
		_parts.append([n, [key]])
	all.free()
	for i in 3:
		var l := OmniLight3D.new()
		l.omni_range = 9.0
		l.omni_attenuation = 0.9
		l.light_energy = 0.0
		l.visible = false
		add_child(l)
		_burst.append({"light": l, "left": 0.0, "long": 1.0, "power": 0.0})
	visor = RunVisor.new()
	add_child(visor)
	_back = OmniLight3D.new()
	_back.light_color = RunLamp.COL
	_back.omni_range = 5.5
	_back.omni_attenuation = 0.9
	_back.light_specular = 0.0
	_back.visible = false
	add_child(_back)


## The props and what else stands in it. A place built for a test has its own.
func dressed() -> void:
	timber = RunTimber.new()
	add_child(timber)
	timber.setup(self)
	dress = RunMineDress.new()
	add_child(dress)
	dress.setup(self)
	for n: Node in timber.get_children() + dress.get_children():
		sorts(n)


func _ways() -> RunWays:
	var w := RunMineWays.new()
	w.crawls = false
	tall_ways = w.setup(self)
	nooks = RunNooks.new(self)
	return RunMineWays.new().setup(self)


# ================================================================ shown or not

## The piece of the mine that lies there.
func piece(x: float, z: float) -> int:
	return clampi(floori((x + half) / (Trenches.CELL * _view)), 0, 99) * 100 + clampi(floori((z + half) / (Trenches.CELL * _view)), 0, 99)


## From now on that is only there while one can see the pieces it stands in.
func sorts(n: Node) -> void:
	if n is Light3D:
		if n is OmniLight3D and n.get_parent() is Node3D:
			_parts.append([n, _pieces(AABB((n as Node3D).global_position, Vector3.ZERO).grow(1.0))])
		return
	if n is Node3D and not n is GeometryInstance3D and n.get_child_count() > 0 and not n.has_meta("whole"):
		var all := _box_of(n as Node3D)
		if all.size.x > Trenches.CELL * _view or all.size.z > Trenches.CELL * _view:
			for c in n.get_children():
				sorts(c)
			return
	var box := _box_of(n as Node3D) if n is Node3D else AABB()
	if box.size != Vector3.ZERO:
		_parts.append([n, _pieces(box.grow(0.1))])


func _pieces(b: AABB) -> Array:
	var out := []
	var wide := Trenches.CELL * _view
	var last := int((half * 2.0 - 0.01) / wide)
	for i in range(floori((b.position.x + half) / wide), floori((b.end.x + half) / wide) + 1):
		for j in range(floori((b.position.z + half) / wide), floori((b.end.z + half) / wide) + 1):
			# (what stands outside its two mouths belongs to the last piece before them)
			out.append(clampi(i, 0, last) * 100 + clampi(j, 0, last))
	return out


func _box_of(n: Node3D) -> AABB:
	var out := AABB()
	for g: Node in [n] + n.find_children("*", "GeometryInstance3D", true, false):
		if g is GeometryInstance3D:
			var b := (g as GeometryInstance3D).global_transform * (g as GeometryInstance3D).get_aabb()
			if g is MultiMeshInstance3D and DisplayServer.get_name() == "headless":
				continue
			out = b if out.size == Vector3.ZERO else out.merge(b)
	return out


func shows(p: Vector3) -> bool:
	return seen.has(piece(p.x, p.z))


## One looks from there now.
func looks_from(p: Vector3) -> void:
	var c := dug.tile(p.x, p.z)
	if c == here or not _sees.has(c):
		return
	here = c
	seen.clear()
	for k: int in _sees[c]:
		seen[k] = true
	for e: Array in _parts:
		if is_instance_valid(e[0]):
			(e[0] as Node3D).visible = (e[1] as Array).any(func(k: int) -> bool: return seen.has(k))
		else:
			e[1] = []


# ================================================================ how much room there is

## Metres from there to the nearest wall; less than nothing in the rock.
func space(p: Vector2) -> float:
	var u := clampf((p.x + half) / _fine - 0.5, 0.0, _n_fine - 1.001)
	var v := clampf((p.y + half) / _fine - 0.5, 0.0, _n_fine - 1.001)
	var i := int(u)
	var j := int(v)
	var k := j * _n_fine + i
	return (lerpf(lerpf(_room[k], _room[k + 1], u - i), lerpf(_room[k + _n_fine], _room[k + _n_fine + 1], u - i), v - j) - 128.0) * 0.01


## The way out of the wall there.
func _off_wall(p: Vector2) -> Vector2:
	const E := 0.14
	return Vector2(space(p + Vector2(E, 0)) - space(p - Vector2(E, 0)), space(p + Vector2(0, E)) - space(p - Vector2(0, E))).normalized()


## From the floor to the roof, or to the beam that hangs lower.
func over(p: Vector2) -> float:
	var i := clampi(int((p.x + half) / _fine), 0, _n_fine - 1)
	var j := clampi(int((p.y + half) / _fine), 0, _n_fine - 1)
	return _over[j * _n_fine + i] * 0.025


## A beam lies across there, its under side so high over the floor.
func beam(m: Vector2, along: Vector2, long: float, under: float) -> void:
	var out := along.orthogonal()
	for a in range(-ceili(long / _fine), ceili(long / _fine) + 1):
		for b in range(-1, 2):
			var p := m + along * a * _fine + out * b * _fine
			var i := clampi(int((p.x + half) / _fine), 0, _n_fine - 1)
			var j := clampi(int((p.y + half) / _fine), 0, _n_fine - 1)
			_over[j * _n_fine + i] = mini(_over[j * _n_fine + i], int(under / 0.025))


func head_room(p: Vector3) -> float:
	return over(Vector2(p.x, p.z))


func in_trench(x: float, z: float) -> bool:
	return space(Vector2(x, z)) > 0.0


func deck(x: float, z: float) -> float:
	var u := clampf((x + half) / _step, 0.0, _n_deep - 1.001)
	var v := clampf((z + half) / _step, 0.0, _n_deep - 1.001)
	var i := int(u)
	var j := int(v)
	var k := j * _n_deep + i
	return lerpf(lerpf(_deep[k], _deep[k + 1], u - i), lerpf(_deep[k + _n_deep], _deep[k + _n_deep + 1], u - i), v - j)


func tall_at(x: float, z: float) -> float:
	return over(Vector2(x, z))


func top(_x: float, _z: float) -> float:
	return 60.0


func lie(x: float, z: float) -> float:
	return deck(x, z)


func lip(_c: Vector2i, _side: int) -> float:
	return 60.0


## In that tile, where one can stand.
func mid(c: Vector2i) -> Vector3:
	var m := dug.mid(c)
	if space(m) < 0.45:
		m = keep_out(m, 0.45, deck(m.x, m.y))
	return Vector3(m.x, deck(m.x, m.y), m.y)


## On the floor there, or as near to it as one can stand.
func spot(x: float, z: float) -> Vector3:
	var p := Vector2(x, z)
	if space(p) < 0.35:
		p = keep_out(p, 0.35, deck(x, z))
	return Vector3(p.x, deck(p.x, p.y), p.y)


func keep_out(p: Vector2, r: float, y: float) -> Vector2:
	for i in 5:
		var was := p
		var far := space(p)
		if far < r:
			var out := _off_wall(p)
			if out != Vector2.ZERO:
				p += out * minf(r - far, 0.4)
		p = _round_things(p, r, y)
		if p.distance_to(was) < 0.002:
			break
	return p


## The point of a way so many metres along it: {at, way} (on the floor, flat).
func along(called: String, far: float) -> Dictionary:
	return _on_line(lines_[called].pts, far)


## The same on the right way through the whole mine.
func on_main(far: float) -> Dictionary:
	return _on_line(main, far)


static func _on_line(pts: PackedVector3Array, far: float) -> Dictionary:
	var gone := 0.0
	for i in pts.size() - 1:
		var step := pts[i].distance_to(pts[i + 1])
		if gone + step >= far or i == pts.size() - 2:
			var w := ((pts[i + 1] - pts[i]) * Vector3(1, 0, 1)).normalized()
			return {"at": pts[i].lerp(pts[i + 1], clampf((far - gone) / maxf(step, 0.001), 0.0, 1.0)), "way": w}
		gone += step
	return {"at": pts[0], "way": Vector3.FORWARD}


## How far along the right way that is, metres.
func gone_by(p: Vector3) -> float:
	var best := INF
	var out := 0.0
	var gone := 0.0
	for i in main.size() - 1:
		var q := Geometry3D.get_closest_point_to_segment(p, main[i], main[i + 1])
		var d := q.distance_squared_to(p)
		if d < best:
			best = d
			out = gone + main[i].distance_to(q)
		gone += main[i].distance_to(main[i + 1])
	return out


# ================================================================ what a bolt meets

func earth(from: Vector3, way: Vector3, most: float) -> float:
	return float(rock_at(from, way, most).get("far", most))


## The rock as one sees it, that way: {at, out, far}, or nothing.
func rock_at(from: Vector3, way: Vector3, most: float) -> Dictionary:
	var g := most
	var out := Vector3.ZERO
	var to := from + way * most
	# (piece by piece along the way it goes)
	var wide := Trenches.CELL * _view
	var t := 0.0
	var last := -1
	var at := from
	while t <= most:
		var key := piece(at.x, at.z)
		if key != last:
			last = key
			for d: int in [0, 100, -100, 1, -1]:
				# (a wall may lie just over the edge of the next one)
				if d != 0 and not _by_edge(at, d, wide):
					continue
				var h: Array = _hulls.get(key + d, [])
				if h.is_empty() or not (h[1] as AABB).intersects_segment(from, to) and not (h[1] as AABB).has_point(from):
					continue
				var m := (h[0] as TriangleMesh).intersect_segment(from, to)
				if not m.is_empty() and from.distance_to(m.position) < g:
					g = from.distance_to(m.position)
					out = m.normal
		if g < t:
			break
		var x := _to_edge(at.x, way.x, wide)
		var z := _to_edge(at.z, way.z, wide)
		t += minf(minf(x, z), most) + 0.002
		at = from + way * t
	if g >= most:
		return {}
	return {"far": g, "at": from + way * g, "out": -out if out.dot(way) > 0.0 else out}


func _by_edge(at: Vector3, d: int, wide: float) -> bool:
	var u := fposmod(at.x + half, wide)
	var v := fposmod(at.z + half, wide)
	return u > wide - 0.4 if d == 100 else u < 0.4 if d == -100 else v > wide - 0.4 if d == 1 else v < 0.4


func _to_edge(x: float, way: float, wide: float) -> float:
	if absf(way) < 0.00001:
		return INF
	var u := fposmod(x + half, wide)
	return (wide - u) / way if way > 0.0 else u / -way


## (a post or a beam hides nobody)
func sees(a: Vector3, b: Vector3, grow := 0.0) -> bool:
	var d := b - a
	var far := d.length()
	return far < 0.05 or earth(a, d / far, far) >= far - 0.02 and solids.ray(a, b, grow, RunTimber.BEAM).is_empty()


## A bolt goes by the rock as one sees it.
func meets(from: Vector3, way: Vector3, most: float) -> Dictionary:
	var h := rock_at(from, way, most)
	var g: float = h.get("far", most)
	var s := solids.ray(from, from + way * g)
	if not s.is_empty():
		return {"far": float(s.t) * g, "at": s.at, "out": s.out, "what": s.tag if s.tag != RunTimber.BEAM else "wood"}
	if h.is_empty():
		return {"far": most, "at": from + way * most, "out": Vector3.ZERO, "what": ""}
	return {"far": g, "at": h.at, "out": h.out, "what": "rock" if (h.out as Vector3).y < 0.7 else "ground"}


## In the water one gets on slower.
func slow(p: Vector3) -> float:
	return lerpf(1.0, 0.70, clampf(pool.deep(p) / 0.45, 0.0, 1.0)) if pool != null else 1.0


# ================================================================ light

## A lantern: how much light it throws on whoever stands near it counts, too (lit).
func lantern_at(at: Vector3, energy := 1.3, reach := 6.5, shadow := false) -> Dictionary:
	var l := RidgeKit.lantern(self, self, energy, reach, shadow)
	(l.node as Node3D).position = at
	l.at = at
	l.reach = reach
	lanterns.append(l)
	var keys := []
	var c := dug.tile(at.x, at.z)
	for k: int in _sees.get(c, []):
		if _near_piece(k, at) < reach * 0.8:
			keys.append(k)
	_parts.append([l.node, keys if not keys.is_empty() else [piece(at.x, at.z)]])
	return l


func _near_piece(k: int, at: Vector3) -> float:
	var wide := Trenches.CELL * _view
	var x := k / 100 * wide - half
	var z := k % 100 * wide - half
	return Vector2(at.x - clampf(at.x, x, x + wide), at.z - clampf(at.z, z, z + wide)).length()


## How well one can be seen there by what burns: 0 the dark, 1 right under a lantern.
func lit(p: Vector3) -> float:
	var k := 0.0
	for l in lanterns:
		var at: Vector3 = l.at
		var reach := float(l.reach) * 0.5
		var far := at.distance_to(p + Vector3.UP * 1.2)
		if far < reach and not l.get("out", false) and sees(at + Vector3.DOWN * 0.2, p + Vector3.UP * 1.2):
			k = maxf(k, 1.0 - far / reach)
	return k


## Put one out, or light it again.
func burns(l: Dictionary, yes: bool) -> void:
	l.out = not yes
	(l.light as Light3D).light_energy = float(l.energy) if yes else 0.0
	(l.hot as ShaderMaterial).set_shader_parameter("power", 2.4 if yes else 0.0)


func flares(at: Vector3, col: Color, power: float, secs: float) -> void:
	var best: Dictionary = _burst[0]
	for b: Dictionary in _burst:
		if float(b.left) < float(best.left):
			best = b
	var l: OmniLight3D = best.light
	l.position = at
	l.light_color = col.lerp(Color.WHITE, 0.25)
	l.omni_range = 9.0 + 5.0 * minf(power, 1.0)
	best.power = 7.0 * power
	best.long = secs
	best.left = secs


## lamp: how bright the lamp on the rifle is. With none, the sight of his visor
## comes on; right by a lantern it isn't needed.
func eyes(dt: float, lamp: float) -> void:
	var c := get_viewport().get_camera_3d() if is_inside_tree() else null
	if c == null:
		return
	looks_from(c.global_position)
	var near := INF
	var before := c.global_position - c.global_basis.z * 1.4
	for l in lanterns:
		if not l.get("out", false) and (l.node as Node3D).visible:
			near = minf(near, (l.at as Vector3).distance_to(before))
	for e: Array in open_air:
		near = minf(near, before.distance_to(e[0]) * SHINES / float(e[1]))
	_spot_t -= dt
	if _spot_t <= 0.0:
		_spot_t = 0.1
		var h := rock_at(c.global_position, -c.global_basis.z, 14.0) if lamp > 0.4 else {}
		spot_lit = h.at + h.out * 0.2 if not h.is_empty() else Vector3.INF
	_bounces(dt, c, lamp)
	visor.tick(dt, c, lamp > 0.25 or near < SHINES + (0.6 if not visor.on else 0.0))


## What his lamp lights throws a little of it back, onto the walls beside him.
## And by a lantern, once the visor lets him see for himself, his eyes find
## more in the dark round it than its own light would show.
func _bounces(dt: float, c: Camera3D, lamp: float) -> void:
	var eyes_ := (1.0 - lamp) * (1.0 - visor.k)
	var to := -c.global_basis.z * 1.0
	if lamp > 0.05:
		to = spot_lit - c.global_position if spot_lit != Vector3.INF else to * 5.0
		to = to.normalized() * clampf(to.length() * 0.6, 0.4, 2.6)
	_back.global_position = _back.global_position.lerp(c.global_position + to, 1.0 - exp(-9.0 * dt))
	_back.light_energy = 0.8 * lamp + 0.5 * eyes_
	_back.visible = _back.light_energy > 0.02


func tick(delta: float) -> void:
	super(delta)
	_t += delta
	if pool != null:
		pool.tick(delta)
	for l in lanterns:
		if l.has("weak") and not l.get("out", false):
			# (its oil is nearly gone)
			var k: float = 0.62 + 0.38 * sin(_t * 9.0 + float(l.weak)) * sin(_t * 2.3 + float(l.weak) * 3.0) - 0.45 * float(sin(_t * 0.9 + float(l.weak)) > 0.93)
			(l.light as Light3D).light_energy = float(l.energy) * k
			(l.hot as ShaderMaterial).set_shader_parameter("power", 2.4 * k)
	for b: Dictionary in _burst:
		b.left = maxf(0.0, float(b.left) - delta)
		var l: OmniLight3D = b.light
		l.visible = float(b.left) > 0.0
		l.light_energy = float(b.power) * pow(float(b.left) / float(b.long), 1.6)


## Dust and small stones come off the roof round about.
func shaken(at: Vector3) -> void:
	for i in 7:
		var p := Vector2(at.x, at.z) + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(0.5, 6.5)
		if space(p) < 0.1:
			continue
		trickle(Vector3(p.x, deck(p.x, p.y) + tall_at(p.x, p.y) - 0.15, p.y), rng.randf_range(0.6, 1.3))


## A trickle of dust and grit from up there, for so many seconds.
func trickle(at: Vector3, secs := 1.0) -> void:
	for e: Array in [[30, 0.013, Color("4a443d"), 1.0], [9, 0.30, Color(0.20, 0.185, 0.165, 0.32), 0.28]]:
		var p := CPUParticles3D.new()
		var fine: bool = float(e[1]) < 0.1
		if fine:
			var b := SphereMesh.new()
			b.radius = float(e[1]) * 0.5
			b.height = float(e[1]) * 0.72
			b.radial_segments = 6
			b.rings = 3
			b.material = grit()
			p.mesh = b
		else:
			var q := QuadMesh.new()
			q.size = Vector2.ONE * float(e[1])
			p.mesh = q
			p.material_override = BattleFx.paint("smoke_a", e[2], false)
		p.amount = e[0]
		p.lifetime = 1.1 if fine else 2.6
		p.one_shot = true
		p.explosiveness = 1.0 - clampf(secs * 0.6, 0.2, 0.9)
		p.direction = Vector3.DOWN
		p.spread = 14.0
		p.initial_velocity_min = 0.2
		p.initial_velocity_max = 0.9 if fine else 0.5
		p.gravity = Vector3(0, -9.0 * float(e[3]) if fine else -0.5, 0)
		p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		p.emission_sphere_radius = 0.22
		p.angle_max = 360.0
		p.scale_amount_min = 0.4
		p.scale_amount_max = 1.5
		if not fine:
			var g := Gradient.new()
			g.set_color(0, Color(1, 1, 1, 0))
			g.set_color(1, Color(1, 1, 1, 0))
			g.add_point(0.15, Color.WHITE)
			p.color_ramp = g
		p.position = at
		add_child(p)
		p.emitting = true
		p.finished.connect(p.queue_free)
	Sfx.play_from("hit_ground", self, at, -13.0, 0.2, 1.4)


static var _grit: StandardMaterial3D

static func grit() -> StandardMaterial3D:
	if _grit == null:
		_grit = StandardMaterial3D.new()
		_grit.albedo_color = Color("5a534b")
		_grit.roughness = 1.0
	return _grit
