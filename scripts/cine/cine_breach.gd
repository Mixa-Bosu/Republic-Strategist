class_name CineBreach
extends RefCounted
## The boarding scenes.
##
##   adrift   the prize, dead in space and burning, our ship standing off
##   breach   the gunship crossing to her with her bay doors shut, the wreck
##            growing ahead, and in through the blast doors we shot open,
##            seen from inside her hangar
##
## Space shots are built at CineKit.UNIT metres to a unit. The gunship is
## real size, so the two parts of `breach` that have her in them are built in
## metres.

# ================================================================ her bay doors, shut

## The gunship's model has her bay open and no door of her own to close it:
## only the aft leaf, slid back along the hull. These are the forward
## leaves, one a side, drawn shut over the opening in the same plane as the
## aft ones. Measured off the hull (ztest/doorhole): the profile is the aft
## leaf's at z 2.0, and the hull widens by TAPER a metre going aft.
const LEAF := [Vector2(0.745, 1.0), Vector2(0.76, 0.80), Vector2(0.77, 0.62), Vector2(1.45, -0.70), Vector2(1.58, -0.78), Vector2(1.70, -1.05), Vector2(1.73, -1.57)]
const SLOPE := 2              ## the profile's slanted face starts at this point (the windows are on it)
const LEAF_AT := 2.0          ## the z the profile was measured at
const TAPER := 0.0375
const LEAF_FROM := -0.52      ## the leaf's leading and trailing edge (ship space)
const LEAF_TO := 1.93
const LEAF_PAINT := Color(0.5, 0.5, 0.47)      ## (only if the hull's own paint can't be found)
const PAINT_FROM := Vector3(4.0, -1.25, 2.35)  ## a ray at a plain part of the aft leaf: its paint is the new leaf's
const SLITS := [-0.05, 0.5, 1.05]  ## where its slit windows are, by z, leaning as the aft leaf's do
const SLIT_LEAN := 14.0


static func _leaf_x(i: int, z: float) -> float:
	return (LEAF[i] as Vector2).x - TAPER * (LEAF_AT - z)


## The hull's own paint where the aft leaf is plain: [material, uv], so the
## new leaf takes the light exactly as the hull beside it does.
static func _hull_paint(ship: Node3D) -> Array:
	var best := INF
	var out: Array = []
	var dir := Vector3(-1, 0, 0)
	for mi in ship.find_children("*", "MeshInstance3D", true, false):
		var m := (mi as MeshInstance3D).mesh
		if m == null or (mi as MeshInstance3D).material_override != null:
			continue
		var xf := _to_ship(mi as Node3D, ship)
		for si in m.get_surface_count():
			var arr := m.surface_get_arrays(si)
			var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var uvs = arr[Mesh.ARRAY_TEX_UV]
			var idx = arr[Mesh.ARRAY_INDEX]
			if uvs == null or uvs.size() != vs.size():
				continue
			var n: int = idx.size() if idx != null and idx.size() > 0 else vs.size()
			for i in range(0, n - 2, 3):
				var ia: int = idx[i] if idx != null and idx.size() > 0 else i
				var ib: int = idx[i + 1] if idx != null and idx.size() > 0 else i + 1
				var ic: int = idx[i + 2] if idx != null and idx.size() > 0 else i + 2
				var a: Vector3 = xf * vs[ia]
				if absf(a.z - PAINT_FROM.z) > 1.5 or a.x < 0.5:
					continue
				var b: Vector3 = xf * vs[ib]
				var c: Vector3 = xf * vs[ic]
				var h = Geometry3D.ray_intersects_triangle(PAINT_FROM, dir, a, b, c)
				if h == null:
					continue
				var d := PAINT_FROM.x - (h as Vector3).x
				if d < best:
					best = d
					var w := Geometry3D.get_triangle_barycentric_coords(h, a, b, c)
					out = [(mi as MeshInstance3D).get_active_material(si), (uvs[ia] as Vector2) * w.x + (uvs[ib] as Vector2) * w.y + (uvs[ic] as Vector2) * w.z]
	return out


static func shut_doors(ship: Node3D) -> void:
	if ship.has_node("BayDoors"):
		return
	var doors := Node3D.new()
	doors.name = "BayDoors"
	ship.add_child(doors)
	var found := _hull_paint(ship)
	var paint: Material = found[0] if not found.is_empty() and found[0] != null else Models.mat(LEAF_PAINT, 0.0, 0.7)
	var uv: Vector2 = found[1] if not found.is_empty() else Vector2.ZERO
	var lining := Models.mat(Color(0.1, 0.11, 0.13), 0.2, 0.85)
	var dark := Models.mat(Color(0.04, 0.05, 0.065), 0.6, 0.25)
	var edge := Models.mat(Color(0.2, 0.2, 0.2), 0.3, 0.6)
	for side: float in [1.0, -1.0]:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var inner := SurfaceTool.new()
		inner.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in LEAF.size() - 1:
			var y0: float = (LEAF[i] as Vector2).y
			var y1: float = (LEAF[i + 1] as Vector2).y
			var a := Vector3(_leaf_x(i, LEAF_FROM) * side, y0, LEAF_FROM)
			var b := Vector3(_leaf_x(i, LEAF_TO) * side, y0, LEAF_TO)
			var c := Vector3(_leaf_x(i + 1, LEAF_TO) * side, y1, LEAF_TO)
			var d := Vector3(_leaf_x(i + 1, LEAF_FROM) * side, y1, LEAF_FROM)
			var n := (b - a).cross(d - a).normalized()
			if n.x * side < 0.0:
				n = -n
			# (Godot's front faces wind clockwise.)
			for p: Vector3 in ([a, c, b, a, d, c] if side > 0.0 else [a, b, c, a, c, d]):
				st.set_normal(n)
				st.set_uv(uv)
				st.add_vertex(p)
			# Its leading edge has some thickness, seen from her bow quarter.
			var a_in := a - Vector3(0.09 * side, 0, 0)
			var d_in := d - Vector3(0.09 * side, 0, 0)
			for p: Vector3 in ([a, a_in, d_in, a, d_in, d] if side > 0.0 else [a, d_in, a_in, a, d, d_in]):
				st.set_normal(Vector3(0, 0, -1))
				st.set_uv(uv)
				st.add_vertex(p)
			# Its inner face: dark, for whoever looks in past the turret's arch.
			var back := Vector3(0.05 * side, 0, 0)
			for p: Vector3 in ([a, b, c, a, c, d] if side > 0.0 else [a, c, b, a, d, c]):
				inner.set_normal(-n)
				inner.add_vertex(p - back)
		var leaf := MeshInstance3D.new()
		leaf.mesh = st.commit()
		leaf.material_override = paint
		doors.add_child(leaf)
		var inside := MeshInstance3D.new()
		inside.mesh = inner.commit()
		inside.material_override = lining
		doors.add_child(inside)
		# The slanted face: where the windows are, and a rail along its foot.
		var top := Vector3(_leaf_x(SLOPE, 0.7) * side, (LEAF[SLOPE] as Vector2).y, 0.7)
		var foot := Vector3(_leaf_x(SLOPE + 1, 0.7) * side, (LEAF[SLOPE + 1] as Vector2).y, 0.7)
		var up := (top - foot).normalized()
		var along := Vector3(TAPER * side, 0, 1).normalized()
		var out := along.cross(up).normalized()
		if out.x * side < 0.0:
			out = -out
		var face := Basis(along, up, along.cross(up).normalized())
		for z: float in SLITS:
			var slit := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = Vector3(0.085, 1.16, 0.03)
			slit.mesh = bm
			slit.material_override = dark
			var mid := foot.lerp(top, 0.5) + along * (z - 0.7)
			slit.transform = Transform3D(face * Basis(Vector3(0, 0, 1), deg_to_rad(SLIT_LEAN) * side), mid + out * 0.004)
			doors.add_child(slit)
		for at: float in [0.015, 0.99]:
			var rail := MeshInstance3D.new()
			var rm := BoxMesh.new()
			rm.size = Vector3(LEAF_TO - LEAF_FROM, 0.04, 0.03)
			rail.mesh = rm
			rail.material_override = edge
			rail.transform = Transform3D(face, foot.lerp(top, at) + along * ((LEAF_FROM + LEAF_TO) * 0.5 - 0.7) + out * 0.004)
			doors.add_child(rail)


# ================================================================ a ship that is dead and burning

## A ship's hull for _hit: every triangle of it in the ship's own space,
## sorted into slices along her length, so that a ray across her (one that
## stays at one z) only has to look at the slice it is in.
const SLICES := 96

static func _hull(big: Node3D) -> Dictionary:
	var tris: Array = []
	var lo := INF
	var hi := -INF
	for mi in big.find_children("*", "MeshInstance3D", true, false):
		var m := (mi as MeshInstance3D).mesh
		if m == null or (mi as MeshInstance3D).material_override is ShaderMaterial:
			continue          # (engine discs, lamps and glows are not hull)
		var xf := _to_ship(mi as Node3D, big)
		for si in m.get_surface_count():
			var arr := m.surface_get_arrays(si)
			var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var idx = arr[Mesh.ARRAY_INDEX]
			var moved := PackedVector3Array()
			moved.resize(vs.size())
			for i in vs.size():
				var p: Vector3 = xf * vs[i]
				moved[i] = p
				lo = minf(lo, p.z)
				hi = maxf(hi, p.z)
			if idx != null and idx.size() > 0:
				for i in range(0, idx.size() - 2, 3):
					tris.append([moved[idx[i]], moved[idx[i + 1]], moved[idx[i + 2]]])
			else:
				for i in range(0, moved.size() - 2, 3):
					tris.append([moved[i], moved[i + 1], moved[i + 2]])
	var slices: Array = []
	for i in SLICES:
		slices.append([])
	var dz := maxf((hi - lo) / SLICES, 0.0001)
	for t in tris:
		var za: float = minf((t[0] as Vector3).z, minf((t[1] as Vector3).z, (t[2] as Vector3).z))
		var zb: float = maxf((t[0] as Vector3).z, maxf((t[1] as Vector3).z, (t[2] as Vector3).z))
		for k in range(clampi(int((za - lo) / dz), 0, SLICES - 1), clampi(int((zb - lo) / dz), 0, SLICES - 1) + 1):
			(slices[k] as Array).append(t)
	return {"slices": slices, "lo": lo, "dz": dz}


static func _to_ship(n: Node3D, ship: Node3D) -> Transform3D:
	var xf := Transform3D.IDENTITY
	var at: Node = n
	while at != null and at != ship:
		if at is Node3D:
			xf = (at as Node3D).transform * xf
		at = at.get_parent()
	return xf


## The first thing a ray across her meets on the hull: [where, which way
## that faces], or [] when it misses her. (`dir` must have no z.)
static func _hit(hull: Dictionary, from: Vector3, dir: Vector3) -> Array:
	var best := INF
	var out: Array = []
	var k := int((from.z - float(hull.lo)) / float(hull.dz))
	if k < 0 or k >= SLICES:
		return out
	for t in hull.slices[k]:
		var h = Geometry3D.ray_intersects_triangle(from, dir, t[0], t[1], t[2])
		if h != null:
			var d := ((h as Vector3) - from).dot(dir)
			if d < best:
				best = d
				var n := ((t[1] as Vector3) - (t[0] as Vector3)).cross((t[2] as Vector3) - (t[0] as Vector3)).normalized()
				out = [h, n if n.dot(dir) < 0.0 else -n]
	return out


## Where the Munificent in "adrift" was hit: [where, in her lengths, the way that
## faces, how big the hole is, how much burns in it (0: it has burnt out)]. All
## on the side the camera sees and well in from her edges.
const HITS := [
	[Vector3(0.016, 0.023, 0.096), Vector3(0.0, 1.0, 0.0), 0.024, 1.25], [Vector3(0.078, 0.040, 0.205), Vector3(0.32, 0.95, 0.04), 0.042, 1.0],
	[Vector3(0.083, 0.049, -0.072), Vector3(0.43, 0.89, 0.13), 0.034, 0.9], [Vector3(-0.046, 0.046, 0.200), Vector3(-0.04, 1.0, 0.03), 0.026, 0.0],
	[Vector3(0.040, 0.041, 0.318), Vector3(0.04, 1.0, 0.06), 0.015, 0.0], [Vector3(-0.003, 0.016, -0.098), Vector3(0.0, 1.0, 0.0), 0.017, 0.7],
	[Vector3(0.128, 0.004, -0.120), Vector3(0.88, 0.48, -0.02), 0.013, 0.0], [Vector3(0.028, 0.048, -0.215), Vector3(0.60, 0.80, 0.0), 0.015, 0.45],
]

## Fires, small blasts and wreckage for a hull that has been shot to a
## standstill. `W` is her length in the shot's units, `hull` her skin
## (_hull): the fires sit on her skin, most on her back, some on the side
## `flank` (+1 starboard), each in the hole it burnt (CineBreak.wear); `hits` =
## or just there (as HITS). `gate`: her doorway (CineBreak.wear). Returns what
## _burn_frame needs.
static func _burn(big: Node3D, W: float, rng: RandomNumberGenerator, hull: Dictionary, flank := 1.0, fires := 12, bits := 90, hits := [], gate := []) -> Dictionary:
	var flames := CineFire.new(rng.randi() % 1000)
	big.add_child(flames)
	var out := {"fires": [], "flames": flames, "W": W, "spots": []}
	var holes := hits.duplicate()
	for i in (fires if hits.is_empty() else 0):
		var z := lerpf(-0.36, 0.38, (i + rng.randf() * 0.6) / fires) * W
		var hit: Array = []
		if i % 3 == 2:
			hit = _hit(hull, Vector3(W * flank, rng.randf_range(-0.01, 0.02) * W, z), Vector3(-flank, 0, 0))
		if hit.is_empty():
			hit = _hit(hull, Vector3(rng.randf_range(-0.04, 0.04) * W, W, z), Vector3(0, -1, 0))
		if not hit.is_empty():
			var size := rng.randf_range(0.012, 0.026)
			var at := (hit[0] as Vector3) / W
			# (a round one through the edge of the doorway would spoil its shape)
			if gate.is_empty() or absf(at.z - gate[0].z) > gate[1].x + size * 1.6 or absf(at.y - gate[0].y) > gate[1].y + size * 1.6:
				holes.append([at, hit[1], size, 1.0])
	for i in holes.size():
		var h: Array = holes[i]
		var up: Vector3 = h[1]
		var at := (h[0] as Vector3) * W
		var size := float(h[2]) * W
		out.spots.append(at + up * size * 0.3)
		if float(h[3]) <= 0.0:
			continue
		# Fire low in the hole and out along her, over the light it gives, and
		# her smoke off every other one.
		var fire := CineKit.glow(size * 2.6, Color(1.0, 0.42, 0.14), 0.0, 0.15)
		fire.position = at + up * size * 0.3
		big.add_child(fire)
		out.fires.append([fire, rng.randf() * 6.0])
		flames.burn(at + up * size * 0.15, size * 3.0 * float(h[3]), up, -4.0, 1.9, 18, Vector3(0.15, 0.0, 1.0))
		if i % 2 == 0:
			flames.fume(at + up * size, size * 4.2, up * 0.6 + Vector3(0.1, 0.3, 1.0), -14.0, 7.0, 10)
	out["wears"] = CineBreak.wear(big, holes.map(func(h): return [h[0], h[2], -9.0, h[1]]), not hits.is_empty(), gate)
	var blasts := CineKit.Blasts.new()
	big.add_child(blasts)
	out["blasts"] = blasts
	# What has come off her hangs about her: most of it small, and by the holes
	# the plates themselves, as they were torn out.
	var scrap := CineScrap.new(rng.randi() % 1000)
	big.add_child(scrap)
	out["scrap"] = scrap
	for i in bits:
		var dir := Vector3(rng.randf_range(-1, 1), rng.randf_range(-0.5, 0.9), rng.randf_range(-1, 1)).normalized()
		var from: Vector3 = out.spots[i % maxi(out.spots.size(), 1)] if not out.spots.is_empty() else Vector3.ZERO
		var far := rng.randf()
		var at := from + dir * W * lerpf(0.02, 0.26, far * far)
		var drift := dir * W * rng.randf_range(0.002, 0.01)
		if gate.is_empty() or not _before(gate, W, at + drift * (CROSS + WIDE * 0.5)):
			scrap.piece(at, drift, W * scrap.some_size(0.004, 0.026 * (1.1 - far)), rng.randf_range(0.15, 0.7))
	for h in holes:
		for k in 4:
			var dir := ((h[1] as Vector3) * 1.2 + scrap.way() * 0.8).normalized()
			var at := (h[0] as Vector3) * W + dir * W * rng.randf_range(0.03, 0.12)
			var drift := dir * W * rng.randf_range(0.002, 0.007)
			if gate.is_empty() or not _before(gate, W, at + drift * (CROSS + WIDE * 0.5)):
				scrap.piece(at, drift, W * float(h[2]) * rng.randf_range(0.7, 1.7), rng.randf_range(0.1, 0.35))
	return out


## Does what hangs there (metres, her own space) hide her doorway, or the
## gunship on its way to it, from the camera of the wide part (`stand`)?
static func _before(gate: Array, W: float, at: Vector3) -> bool:
	var off := at - (gate[0] as Vector3) * W
	var k := off.x / WIDE_FROM
	return k > 0.0 and k < 1.2 and absf(off.z) < 40.0 + 62.0 * k and off.y > -32.0 and off.y < 32.0 + 58.0 * k


## A small blast on her skin at `when`, somewhere that is already burning.
static func _pop(burn: Dictionary, rng: RandomNumberGenerator, when: float, size: float) -> void:
	if (burn.spots as Array).is_empty():
		return
	var at: Vector3 = burn.spots[rng.randi() % (burn.spots as Array).size()]
	(burn.blasts as CineKit.Blasts).add(at + Vector3(rng.randf_range(-1, 1), rng.randf_range(0, 1), rng.randf_range(-1, 1)) * float(burn.W) * 0.02, when, float(burn.W) * size)


static func _burn_frame(burn: Dictionary, t: float) -> void:
	(burn.blasts as CineKit.Blasts).frame(t)
	(burn.flames as CineFire).frame(t)
	(burn.scrap as CineScrap).frame(t)
	(burn.wears as CineBreak).frame(0.0, t)
	for f in burn.fires:
		CineKit.set_power(f[0], 0.55 + 0.2 * sin(t * 7.0 + float(f[1])) * sin(t * 2.3 + float(f[1]) * 2.0))


## Her own power is gone: no engines, and the last of her lights fail.
static func _dead(big: Node3D, lights_out := 2.2) -> void:
	var lamps := big.get_node_or_null("lamps") as CineKit.Lamps
	if lamps != null:
		lamps.level = 0.6
		lamps.off_at = lights_out


# ================================================================ adrift

## The prize: dead in space over the world she fought for, listing, on fire,
## wreckage drifting off her. One of ours stands off in the distance.
## opts: kind (her model), ship (ours), planet, sky.
static func adrift(opts := {}) -> CineShot:
	var o := opts.duplicate()
	var s := CineShots._space(o, Vector3(-24, 128, 0))
	s.length = 8.0
	var kind := String(o.get("kind", "munificent"))
	var big := CineKit.ship(kind, 0.0, false)
	var W := float(big.get_meta("length"))
	s.add_child(big)
	_dead(big)
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	# The Munificent lies with her engines to the camera, the others with their
	# bows (at any other turn her shell hides the rest of her).
	var stern := kind == "munificent"
	var burn := _burn(big, W, rng, {}, 1.0, 0, 90, HITS) if stern else _burn(big, W, rng, _hull(big), -1.0, 9, 90)
	(burn.flames as CineFire).lit_from(s.sun_dir())
	var booms: Array = []
	for i in 5:
		var when := 0.7 + 1.55 * i + rng.randf() * 0.5
		_pop(burn, rng, when, rng.randf_range(0.07, 0.13))
		booms.append([when, "boom_far", -14.0 - 2.0 * rng.randf()])
	s.sounds = booms
	CineShots._planet(s, o, Vector3(-W * 3.6, -W * 5.2, -W * 7.0), W * 4.2)
	# Ours, standing off beyond her with her lights on.
	var ours := CineKit.ship(String(o.get("ship", "mixoo")))
	var L := float(ours.get_meta("length"))
	s.add_child(ours)
	ours.position = Vector3(-W * 0.75, W * 0.12, -W * 1.25)
	ours.rotation_degrees = Vector3(0, -118, 0)
	s.step(func(t: float, _dt: float):
		_burn_frame(burn, t)
		# She turns slowly, listing, the end that is nearer to us dropping.
		big.rotation_degrees = Vector3(6.0 + t * 0.3, 25.0 + t * 0.9, -11.0 - t * 0.7) if stern else Vector3(-6.0 - t * 0.3, 205.0 + t * 0.9, 11.0 + t * 0.7)
		CineKit.throttle(ours, 0.35)
		ours.position.x = -W * 0.75 + t * L * 0.03
		# The camera drifts in along her from above her sunlit side.
		var k := t / 8.0
		s.look(Vector3(W * lerpf(0.66, 0.54, k), W * lerpf(0.36, 0.3, k), W * lerpf(0.62, 0.5, k)), Vector3(W * 0.02, -W * 0.02, -W * 0.03), lerpf(-6.0, -3.0, k))
		s.cam.fov = lerpf(44.0, 41.0, k))
	return s


# ================================================================ the gunship crosses, and goes in

const CROSS := 4.4          ## seconds beside the gunship
const WIDE := 3.6           ## ... looking in at the doorway on her flank, the gunship going at it
const INSIDE := 4.6         ## ... in her hangar, as the gunship comes in through the doors
const WIDE_FROM := 260.0    ## metres out from the doorway its camera stands
## Where her doorway is, when it isn't looked for (_flank): z and y in her
## lengths, and where the camera of the wide part stands (see `stand`). The
## Munificent's is in the long flat beam along her side, clear of her antenna boom.
const DOORS := {"munificent": [0.046, -0.0452, Vector2(62, 30)]}
const MOUTH := Vector2(34.0, 12.0)    ## her hangar's doorway, metres
const GATE := 0.8           ## the hole in her plating is this much wider than the doorway on every side
const BAY := Vector3(46.0, 15.0, 60.0)    ## the hangar behind it
const SET_AT := Vector3(0, -9000, 0)      ## where the hangar is built, far from the rest

## Where the blast doors are on her starboard flank, in her own space:
## [where, which way the wall faces there, how uneven it is (metres)]. It is
## found by rays straight in from her side, so the way to it along her own
## x axis is clear of the rest of her, and that is the line the gunship
## flies.
static func _flank(hull: Dictionary, W: float, zs := [0.03, -0.06, 0.12, -0.14, 0.2, -0.22], ys := [0.0, 0.012, -0.012, 0.03, -0.03, 0.05, -0.05]) -> Array:
	var best: Array = []
	var top := -INF
	for z: float in zs:
		for y: float in ys:
			var mid := _hit(hull, Vector3(W, y * W, z * W), Vector3(-1, 0, 0))
			if mid.is_empty():
				continue
			var p: Vector3 = mid[0]
			var near := p.x
			var far := p.x
			for c: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
				var h := _hit(hull, Vector3(W, p.y + c.y * MOUTH.y * 0.5, p.z + c.x * MOUTH.x * 0.5), Vector3(-1, 0, 0))
				near = minf(near, (h[0] as Vector3).x if not h.is_empty() else p.x - 40.0)
				far = maxf(far, (h[0] as Vector3).x if not h.is_empty() else p.x)
			# Best: a wall that faces straight out, flat over the whole
			# doorway, near her middle.
			var score := (mid[1] as Vector3).x - (far - near) / 25.0 - absf(z) * 0.6
			if score > top:
				top = score
				best = [Vector3(far, p.y, p.z), mid[1], far - near]
	if best.is_empty():
		return [Vector3(W * 0.06, 0, 0), Vector3(1, 0, 0), 0.0]
	return best


## How far in (x, her own space) the hangar has to begin for its end wall, its
## roof and its deck to lie under her plating everywhere.
static func _behind(hull: Dictionary, W: float, flank: Array) -> float:
	var mid: Vector3 = flank[0]
	var x := mid.x - float(flank[2])
	for y: float in [-0.5, 0.0, 0.5, BAY.y / MOUTH.y - 0.45]:
		for k in 7:
			var h := _hit(hull, Vector3(W, mid.y + y * MOUTH.y, mid.z + lerpf(-0.5, 0.5, k / 6.0) * BAY.x), Vector3(-1, 0, 0))
			if not h.is_empty():
				x = minf(x, (h[0] as Vector3).x)
	return x - 1.4


## What is between the hole in her plating and the hangar: burnt walls from the
## hangar's doorway out to just under her skin, and from there a rim that goes
## on under the skin all round, for whoever looks in past the edge of the hole.
## `mid`, `front`: the middle of the doorway, and where the hangar begins (x).
static func _throat(big: Node3D, hull: Dictionary, W: float, mid: Vector3, front: float) -> void:
	const UNDER := 0.5                       # metres under her skin
	const OUT := [0.0, 0.6, 1.4, 2.6, 3.4]   # how far out from the doorway her plating is looked up
	var round_: Array = []                   # round the doorway: [(z, y) from its middle, the way out]
	for side in 4:
		var turn := Vector2(1, 0) if side == 0 else (Vector2(0, -1) if side == 1 else (Vector2(-1, 0) if side == 2 else Vector2(0, 1)))
		var out := Vector2(-turn.y, turn.x)
		var cuts := 16 if side % 2 == 0 else 6
		for i in cuts:
			round_.append([(out + turn * lerpf(-1.0, 1.0, float(i) / cuts)) * MOUTH * 0.5, out if i > 0 else (out - turn)])
	var n := round_.size()
	var rings: Array = [round_.map(func(p): return Vector3(front, mid.y + p[0].y, mid.z + p[0].x))]
	var deep: Array = []                     # her plating out there, ring by ring; none = all the way in
	for off: float in OUT:
		deep.append(round_.map(func(p):
			var at: Vector2 = p[0] + p[1] * off
			var h := _hit(hull, Vector3(W, mid.y + at.y, mid.z + at.x), Vector3(-1, 0, 0))
			return front if h.is_empty() else (h[0] as Vector3).x))
	for k in OUT.size() - 1:
		var ring: Array = []
		for i in n:
			var at: Vector2 = round_[i][0] + round_[i][1] * float(OUT[k])
			# (the lowest of what is next to it: a step in her plating would let it out)
			var x := INF
			for by: Array in ([deep[k]] if k == 0 else [deep[k], deep[k + 1]]):
				x = minf(x, minf(by[i], minf(by[(i + 1) % n], by[(i + n - 1) % n])))
			ring.append(Vector3(maxf(x - UNDER, front), mid.y + at.y, mid.z + at.x))
		rings.append(ring)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in rings.size() - 1:
		for i in n:
			var a: Vector3 = rings[k][i]
			var b: Vector3 = rings[k][(i + 1) % n]
			var c: Vector3 = rings[k + 1][(i + 1) % n]
			var d: Vector3 = rings[k + 1][i]
			for tri: Array in [[a, b, c], [a, c, d]]:
				var up := ((tri[2] as Vector3) - (tri[0] as Vector3)).cross((tri[1] as Vector3) - (tri[0] as Vector3)).normalized()
				for face: Array in [[tri, up], [[tri[0], tri[2], tri[1]], -up]]:
					for p: Vector3 in face[0]:
						st.set_normal(face[1])
						st.add_vertex(p)
	var m := MeshInstance3D.new()
	m.mesh = st.commit()
	m.material_override = HullPaint.room(Color(0.13, 0.125, 0.125), 26.0, 0.75, 0.3, 0.2, true)
	m.layers = BAY_BIT
	big.add_child(m)


## Is the straight line from a to b (her own space) clear of her hull?
static func _clear(hull: Dictionary, a: Vector3, b: Vector3) -> bool:
	var lo := float(hull.lo)
	var dz := float(hull.dz)
	var k0 := clampi(int((minf(a.z, b.z) - lo) / dz), 0, SLICES - 1)
	var k1 := clampi(int((maxf(a.z, b.z) - lo) / dz), 0, SLICES - 1)
	for k in range(k0, k1 + 1):
		for t in hull.slices[k]:
			if Geometry3D.segment_intersects_triangle(a, b, t[0], t[1], t[2]) != null:
				return false
	return true


static func _slab(parent: Node3D, size: Vector3, at: Vector3, rot_deg: Vector3, m: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = m
	mi.position = at
	mi.rotation_degrees = rot_deg
	parent.add_child(mi)
	return mi


static func _lit(col: Color, energy: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(col.r * energy, col.g * energy, col.b * energy)
	return m


## A guide light let into the deck: glass that takes the bay's own light
## when it is dead, and glows when it is not. (Unshaded, a dead one was a
## black hole in the pool of a ship's landing lights.)
static func _guide(energy: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.085, 0.1, 0.125)
	m.roughness = 0.28
	m.emission_enabled = true
	m.emission = Color(0.55, 0.75, 1.0)
	m.emission_energy_multiplier = energy
	return m


const HOT := "
shader_type spatial;
render_mode cull_disabled;
void fragment() {
	// COLOR.r: how hot the metal is, 0 where the plate ends to 1 at the hottest tip
	float h = COLOR.r * COLOR.r * COLOR.r;
	ALBEDO = vec3(0.035, 0.03, 0.03);
	ROUGHNESS = 0.9;
	EMISSION = vec3(2.4 * h, 0.95 * h * h, 0.3 * h * h * h);
}
"

## The torn end of a plate, `long` metres of it along y from `at` up, teeth out
## to `out` metres along x: black where it burnt, red to yellow at the tips.
static func _ragged(parent: Node3D, at: Vector3, long: float, out: float, thick: float, seed_: int, rot_deg := Vector3.ZERO) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := maxi(5, int(long / 0.3))
	var rows: Array = []        # one a point along the edge: [y, where it leaves the plate, its tip, how hot]
	var tear := rng.randf_range(0.3, 0.7)       # how far it is torn here: it wanders from tooth to tooth
	for i in n + 1:
		var y := long * clampf((i + (rng.randf_range(-0.4, 0.4) if i > 0 and i < n else 0.0)) / n, 0.0, 1.0)
		tear = clampf(tear + rng.randf_range(-0.35, 0.35), 0.0, 1.0)
		var tip := out * tear * (rng.randf_range(0.7, 1.0) if i % 2 == 0 else rng.randf_range(0.25, 0.8))
		rows.append([y, -out * rng.randf_range(0.2, 0.5), tip, rng.randf_range(0.45, 1.0) * lerpf(0.8, 1.0, tear)])
	var z := thick * 0.5
	for i in n:
		var a: Array = rows[i]
		var b: Array = rows[i + 1]
		for face: float in [-1.0, 1.0]:
			# (its two sides, a hair off the plate's own, and drawn together at the tips)
			var quad := [[Vector3(a[1], a[0], z * 1.04 * face), 0.0], [Vector3(b[1], b[0], z * 1.04 * face), 0.0], [Vector3(b[2], b[0], z * 0.25 * face), b[3]], [Vector3(a[2], a[0], z * 0.25 * face), a[3]]]
			for k: int in [0, 1, 2, 0, 2, 3]:
				st.set_color(Color(float(quad[k][1]), 0, 0))
				st.set_normal(Vector3(0.3, 0, face).normalized())
				st.add_vertex(quad[k][0])
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = CineKit.shader_mat(HOT, {})
	mi.position = at
	mi.rotation_degrees = rot_deg
	parent.add_child(mi)


## What is left of a blast door leaf in its frame: plates torn off at
## different lengths and bent, each with its broken edge still glowing.
## `at` is the foot of the jamb, `into` which way the leaf ran from there
## (+1 or -1 along x), `blown` which way the blast bent it (+z in, -z out).
static func _torn(root: Node3D, at: Vector3, height: float, into: float, blown: float, rng: RandomNumberGenerator, leaf: Material) -> void:
	var n := 6
	for i in n:
		var h := height / n
		var w := rng.randf_range(1.6, 6.5)
		var bend := rng.randf_range(12.0, 58.0) * blown * into
		var hinge := Node3D.new()
		hinge.position = at + Vector3(0, h * (i + 0.5), 0)
		hinge.rotation_degrees = Vector3(rng.randf_range(-5, 5), -bend, rng.randf_range(-7, 7))
		root.add_child(hinge)
		_slab(hinge, Vector3(w, h * 1.04, 0.3), Vector3(w * 0.5 * into, 0, 0), Vector3.ZERO, leaf)
		_ragged(hinge, Vector3(w * into, -h * 0.52 * into, 0), h * 1.04, rng.randf_range(0.35, 0.9), 0.3, rng.randi(), Vector3(0, 0, 0.0 if into > 0.0 else 180.0))


## Her hangar, seen from inside: a long dark bay, the doorway at -Z with
## what is left of its blast doors. Returns {root, fires, lamps, mm, falls}.
static func _hangar(s: CineShot, rng: RandomNumberGenerator) -> Dictionary:
	var root := Node3D.new()
	root.name = "WreckHangar"
	root.position = SET_AT
	s.add_child(root)
	var hull := HullPaint.room(Color(0.28, 0.29, 0.325), 26.0, 0.68, 0.3, 0.2, true)
	var floor_m := HullPaint.room(Color(0.20, 0.205, 0.225), 18.0, 0.58, 0.8)
	var trim := HullPaint.room(Color(0.38, 0.40, 0.45), 30.0, 0.5, 0.2, 0.2, true)
	var panel := HullPaint.room(Color(0.19, 0.195, 0.23), 16.0, 0.6, 0.45, 0.2, true)
	var scorch := Models.mat(Color(0.03, 0.028, 0.028), 0.2, 0.95)
	var leaf := HullPaint.room(Color(0.32, 0.34, 0.39), 12.0, 0.55, 0.6)
	var hw := BAY.x * 0.5
	var mw := MOUTH.x * 0.5
	var zf := -BAY.z * 0.5      # the doorway's plane
	_slab(root, Vector3(BAY.x, 0.6, BAY.z), Vector3(0, -0.3, 0), Vector3.ZERO, floor_m)
	_slab(root, Vector3(BAY.x, 0.6, BAY.z), Vector3(0, BAY.y + 0.3, 0), Vector3.ZERO, hull)
	var cheek := (BAY.x - MOUTH.x) * 0.5
	for side: float in [-1.0, 1.0]:
		_slab(root, Vector3(0.8, BAY.y, BAY.z), Vector3((hw + 0.4) * side, BAY.y * 0.5, 0), Vector3.ZERO, hull)
		# The wall beside the doorway, and ribs along the bay.
		_slab(root, Vector3(cheek, BAY.y, 1.6), Vector3((hw - cheek * 0.5) * side, BAY.y * 0.5, zf), Vector3.ZERO, hull)
		for i in 6:
			_slab(root, Vector3(0.7, BAY.y, 0.9), Vector3((hw - 0.35) * side, BAY.y * 0.5, zf + 6.0 + i * 9.5), Vector3.ZERO, trim)
			_slab(root, Vector3(hw, 0.7, 0.9), Vector3(hw * 0.5 * side, BAY.y - 0.35, zf + 6.0 + i * 9.5), Vector3.ZERO, trim)
		# Wall panels between the ribs: a darker band, a lighter one over it.
		for i in 6:
			_slab(root, Vector3(0.1, 4.6, 7.6), Vector3((hw - 0.05) * side, 2.5, zf + 10.75 + i * 9.5), Vector3.ZERO, panel)
			_slab(root, Vector3(0.12, 0.5, 7.6), Vector3((hw - 0.06) * side, 9.6, zf + 10.75 + i * 9.5), Vector3.ZERO, trim)
			_slab(root, Vector3(0.14, 1.6, 2.2), Vector3((hw - 0.07) * side, 11.6, zf + 10.75 + i * 9.5), Vector3.ZERO, panel)
		# A walkway along each wall, with a rail.
		_slab(root, Vector3(2.2, 0.25, BAY.z - 8.0), Vector3((hw - 1.1) * side, 5.6, 4.0), Vector3.ZERO, trim)
		_slab(root, Vector3(0.08, 0.08, BAY.z - 8.0), Vector3((hw - 2.2) * side, 6.7, 4.0), Vector3.ZERO, trim)
	_slab(root, Vector3(BAY.x, BAY.y - MOUTH.y, 1.6), Vector3(0, MOUTH.y + (BAY.y - MOUTH.y) * 0.5, zf), Vector3.ZERO, hull)
	_slab(root, Vector3(BAY.x, BAY.y, 0.8), Vector3(0, BAY.y * 0.5, BAY.z * 0.5 + 0.4), Vector3.ZERO, hull)
	# Guide lights down the deck: most of them dead, some failing.
	var lamps: Array = []
	for i in 9:
		for side: float in [-1.0, 1.0]:
			var on := rng.randf() < 0.5
			var strip := _slab(root, Vector3(0.3, 0.04, 2.6), Vector3(8.5 * side, -0.004, zf + 6.0 + i * 5.8), Vector3.ZERO, _guide(1.5 if on else 0.0))
			_slab(root, Vector3(0.42, 0.04, 2.74), Vector3(8.5 * side, -0.011, zf + 6.0 + i * 5.8), Vector3.ZERO, scorch)
			if on and rng.randf() < 0.5:
				lamps.append([strip, rng.randf() * 9.0])
	# Emergency lamps on the walls, and what little other light is left.
	for i in 3:
		for side: float in [-1.0, 1.0]:
			_slab(root, Vector3(0.12, 0.35, 1.1), Vector3((hw - 0.75) * side, 3.6, zf + 10.5 + i * 19.0), Vector3.ZERO, _lit(Color(1.0, 0.16, 0.1), 2.2))
			var red := OmniLight3D.new()
			red.light_color = Color(1.0, 0.22, 0.15)
			red.light_energy = 1.1
			red.omni_range = 15.0
			red.position = Vector3((hw - 1.8) * side, 3.6, zf + 10.5 + i * 19.0)
			root.add_child(red)
	var dim := OmniLight3D.new()
	dim.light_color = Color(0.72, 0.8, 1.0)
	dim.light_energy = 2.2
	dim.omni_range = 70.0
	dim.omni_attenuation = 0.5
	dim.position = Vector3(0, BAY.y - 2.0, 2.0)
	dim.light_specular = 0.15      # (one lamp for the whole bay: no hot spot of it on the deck)
	root.add_child(dim)
	var dim2 := dim.duplicate() as OmniLight3D
	dim2.light_energy = 1.2
	dim2.position = Vector3(-6.0, 5.0, zf + 16.0)
	root.add_child(dim2)
	# The blast doors: two leaves that met in the middle. Torn plates of
	# each are left in the frame, the left blown in, the right bent out into
	# space; the rest of the left leaf lies on the deck, and plates hang from
	# the top rail.
	_torn(root, Vector3(-mw, 0, zf - 0.2), MOUTH.y, 1.0, 1.0, rng, leaf)
	_torn(root, Vector3(mw, 0, zf - 0.2), MOUTH.y, -1.0, -1.0, rng, leaf)
	for i in 5:
		var w := rng.randf_range(2.5, 5.5)
		var drop := rng.randf_range(0.8, 3.4)
		var hinge := Node3D.new()
		hinge.position = Vector3(-mw + 4.0 + i * (MOUTH.x - 8.0) / 4.0 + rng.randf_range(-1.5, 1.5), MOUTH.y, zf - 0.2)
		hinge.rotation_degrees = Vector3(rng.randf_range(-40, 46), rng.randf_range(-10, 10), rng.randf_range(-6, 6))
		root.add_child(hinge)
		_slab(hinge, Vector3(w, drop, 0.3), Vector3(0, -drop * 0.5, 0), Vector3.ZERO, leaf)
		_ragged(hinge, Vector3(-w * 0.5, -drop, 0), w, rng.randf_range(0.3, 0.8), 0.3, rng.randi(), Vector3(0, 0, -90.0))
	_slab(root, Vector3(mw * 0.8, 0.5, MOUTH.y * 0.8), Vector3(-mw * 0.36, 0.6, zf + 10.5), Vector3(-5, 27, 4), leaf)
	# (its edge towards the doorway, along the plate's own -z)
	var lies := Basis.from_euler(Vector3(deg_to_rad(-5.0), deg_to_rad(27.0), deg_to_rad(4.0)))
	var edge := Node3D.new()
	edge.transform = Transform3D(lies * Basis(Vector3(0, 0, -1), Vector3(1, 0, 0), Vector3(0, -1, 0)), Vector3(-mw * 0.36, 0.6, zf + 10.5) + lies * Vector3(-mw * 0.4, 0, -MOUTH.y * 0.4))
	root.add_child(edge)
	_ragged(edge, Vector3.ZERO, mw * 0.8, 0.9, 0.5, 5)
	_slab(root, Vector3(MOUTH.x + 4.0, 0.04, 9.0), Vector3(0, 0.03, zf + 4.4), Vector3.ZERO, scorch)
	for i in 26:
		# What the blast threw down the bay.
		var size := rng.randf_range(0.25, 1.3)
		_slab(root, Vector3(size, size * rng.randf_range(0.2, 0.6), size * rng.randf_range(0.5, 1.4)), Vector3(rng.randf_range(-mw, mw * 0.8), size * 0.2, zf + rng.randf_range(1.0, 26.0)),
			Vector3(rng.randf_range(-20, 20), rng.randf_range(0, 180), rng.randf_range(-20, 20)), leaf)
	# Fires at the doorway, and the light of them. (No sun in here: their smoke
	# is only as light as the bay.)
	var fires: Array = []
	var flames := CineFire.new(31)
	(flames.material_override as ShaderMaterial).set_shader_parameter("smoke_dark", Color(0.05, 0.05, 0.055))
	(flames.material_override as ShaderMaterial).set_shader_parameter("smoke_lit", Color(0.2, 0.19, 0.19))
	root.add_child(flames)
	for at: Vector3 in [Vector3(-mw + 1.8, 0.9, zf + 1.4), Vector3(mw - 1.5, 1.6, zf + 0.6), Vector3(-mw * 0.42, 1.0, zf + 9.0), Vector3(mw - 2.4, MOUTH.y - 1.2, zf + 0.2), Vector3(-mw + 1.0, MOUTH.y * 0.72, zf + 0.3)]:
		var fire := CineKit.glow(rng.randf_range(2.6, 4.6), Color(1.0, 0.48, 0.16), 0.0, 0.6)
		fire.position = at
		root.add_child(fire)
		var low := at.y < 2.0          # on the deck, or up on the door's frame
		flames.burn(at - Vector3(0, 0.5 if low else 0.2, 0), 4.2 if low else 2.8, Vector3(0, 1, 0.12), -4.0, 1.1, 20 if low else 14, Vector3(1, 0, 0))
		if low and absf(at.x) > mw * 0.6:          # (none in the middle: it would hide whoever comes in)
			flames.fume(at + Vector3(0, 2.4, 0.5), 3.6, Vector3(0, 1, 0.5), -8.0, 4.0, 7)
		var light := OmniLight3D.new()
		light.light_color = Color(1.0, 0.52, 0.22)
		light.omni_range = 30.0
		light.omni_attenuation = 1.4
		light.position = at + Vector3(0, 1.6, 2.5)
		root.add_child(light)
		fires.append([fire, light, rng.randf() * 6.0])
	# Sparks falling from the torn top rail.
	var sparks := MultiMeshInstance3D.new()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var sb := BoxMesh.new()
	sb.size = Vector3(0.06, 0.34, 0.06)
	mm.mesh = sb
	mm.instance_count = 60
	sparks.multimesh = mm
	sparks.material_override = _lit(Color(1.0, 0.72, 0.32), 3.0)
	sparks.extra_cull_margin = 60.0
	root.add_child(sparks)
	var falls: Array = []
	for i in mm.instance_count:
		var from_x := rng.randf_range(-mw * 0.9, mw * 0.95)
		falls.append([Vector3(from_x, MOUTH.y - rng.randf_range(0.2, 2.5), zf + rng.randf_range(-0.6, 0.6)), rng.randf() * 1.6, rng.randf_range(0.9, 1.6), Vector3(rng.randf_range(-1.2, 1.2), 0, rng.randf_range(0.3, 2.6))])
	# Droid fighters that never launched, dark in their racks: each hangs from
	# an arm off the wall by two clamps, over a tray on the deck.
	var racks := Models.load_model(HoloMap.SHIP_MODELS.get("vulture", []))
	if racks != null:
		var vb := Models.bounds(racks, Transform3D.IDENTITY)
		var vk := 7.0 / maxf(maxf(vb.size.x, vb.size.z), 0.001)
		for i in 4:
			var v: Node3D = racks if i == 0 else racks.duplicate()
			v.scale = v.scale * vk
			var side := -1.0 if i % 2 == 0 else 1.0
			var vh := vb.size.y * vk
			var at := Vector3((hw - 5.4) * side, 3.1, zf + 24.0 + (i / 2) * 14.0)
			v.position = at + Vector3(0, -vb.position.y * vk, 0)
			v.rotation_degrees = Vector3(0, -90.0 * side, 0)
			root.add_child(v)
			var top := at.y + vh + 0.75
			for z in [-0.95, 0.95]:
				_slab(root, Vector3(6.6, 0.5, 0.36), Vector3((hw - 3.3) * side, top, at.z + z), Vector3.ZERO, trim)
				_slab(root, Vector3(3.9, 0.3, 0.26), Vector3((hw - 1.9) * side, top - 1.25, at.z + z), Vector3(0, 0, -38.0 * side), trim)
				for x in [-1.0, 1.0]:
					_slab(root, Vector3(0.24, 1.3, 0.3), Vector3(at.x + x * 1.05, top - 0.7, at.z + z), Vector3(0, 0, 9.0 * x), leaf)
			_slab(root, Vector3(1.1, 0.34, 3.2), Vector3(at.x, top + 0.05, at.z), Vector3.ZERO, leaf)
			_slab(root, Vector3(0.1, 0.18, 0.5), Vector3((hw - 6.65) * side, top, at.z), Vector3.ZERO, _lit(Color(1.0, 0.16, 0.08), 1.3))
			_slab(root, Vector3(5.4, 0.16, 4.6), Vector3(at.x, 0.08, at.z), Vector3.ZERO, leaf)
	return {"root": root, "fires": fires, "flames": flames, "lamps": lamps, "mm": mm, "falls": falls, "dims": [dim, dim2]}


## Her hangar at `t`: its fires, its failing lamps, the sparks off the door frame.
static func _bay_frame(bay: Dictionary, t: float) -> void:
	(bay.flames as CineFire).frame(t)
	for f in bay.fires:
		var p := 0.7 + 0.3 * sin(t * 8.0 + float(f[2])) * sin(t * 2.7 + float(f[2]) * 2.0)
		CineKit.set_power(f[0], 0.3 * p)
		(f[1] as OmniLight3D).light_energy = 1.1 * p
	for l in bay.lamps:
		((l[0] as MeshInstance3D).material_override as StandardMaterial3D).emission_energy_multiplier = 1.5 if fposmod(sin(t * 31.0 + float(l[1])) * 43758.5, 1.0) > 0.3 else 0.1
	var mm: MultiMesh = bay.mm
	for i in (bay.falls as Array).size():
		var f: Array = bay.falls[i]
		var age := fposmod(t + float(f[1]), float(f[2]))
		var size := 1.0 - age / float(f[2])
		mm.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * size), (f[0] as Vector3) + (f[3] as Vector3) * age + Vector3(0, -1.7 * age * age, 0)))


const BAY_BIT := 1 << 10     ## the render layer of the hangar's meshes while it stands in the wreck

## The hangar where the wreck has it, behind the hole in her side (`at`), or
## apart from everything, for the part inside. In the wreck its lamps reach
## nothing but the hangar: they would shine out through her plating.
static func _bay_at(bay: Dictionary, at: Transform3D, in_wreck: bool) -> void:
	(bay.root as Node3D).transform = at
	for l: OmniLight3D in bay.omnis:
		l.light_cull_mask = BAY_BIT if in_wreck else 0xFFFFF


## The gunship crosses to the prize with her doors shut and flies in through
## the blast doors.
## opts: kind (the prize's model), ship (ours), planet, sky.
static func breach(opts := {}) -> CineShot:
	var o := opts.duplicate()
	var s := CineShots._space(o, Vector3(-24, 128, 0))
	s.length = CROSS + WIDE + INSIDE
	s.cam.near = 0.5
	var rng := RandomNumberGenerator.new()
	rng.seed = 78
	# ---- the prize, real size
	var kind := String(o.get("kind", "munificent"))
	var W := float(CineKit.info(kind).metres)
	var big := CineKit.ship(kind, W, false)
	s.add_child(big)
	_dead(big, -10.0)
	var skin := _hull(big)
	var known: Array = DOORS.get(kind, [])
	var flank := _flank(skin, W) if known.is_empty() else _flank(skin, W, [known[0]], [known[1]])
	# The doorway is a hole in her side (GATE wider than the frame), and her
	# hangar stands behind it, so far in that nothing of it comes out through
	# her plating.
	var front := _behind(skin, W, flank)
	var gate := [(flank[0] as Vector3) / W, (MOUTH * 0.5 + Vector2.ONE * GATE) / W, ((flank[0] as Vector3).x - front + BAY.z + 4.0) / W]
	var burn := _burn(big, W, rng, skin, 1.0, 12, 110, [], gate)
	(burn.flames as CineFire).lit_from(s.sun_dir())
	for i in 6:
		_pop(burn, rng, 0.9 + 1.7 * i + rng.randf(), rng.randf_range(0.04, 0.08))
	big.rotation_degrees = Vector3(-5, 0, 9)
	var door: Vector3 = big.transform * (flank[0] as Vector3)
	var out: Vector3 = big.transform.basis.x.normalized()
	CineShots._planet(s, o, Vector3(-W * 3.0, -W * 4.4, -W * 6.5), W * 4.0)
	# Ours, far behind the gunship.
	var ours_kind := String(o.get("ship", "mixoo"))
	var ours := CineKit.ship(ours_kind, float(CineKit.info(ours_kind).metres))
	s.add_child(ours)
	# ---- the gunship, doors shut, nobody to be seen
	var ship := CineLaat.gunship([], false)
	shut_doors(ship)
	(ship.get_meta("lamp") as OmniLight3D).visible = false
	s.add_child(ship)
	# Her landing lights: two beams ahead of her, and the lamps themselves.
	var beams: Array = []
	for side: float in [-1.0, 1.0]:
		var beam := SpotLight3D.new()
		beam.position = Vector3(0.75 * side, -1.5, -5.4)
		beam.rotation_degrees = Vector3(-7, 0, 0)
		beam.spot_range = 120.0
		beam.spot_angle = 24.0
		beam.spot_attenuation = 0.7
		beam.light_color = Color(0.85, 0.93, 1.0)
		beam.light_energy = 0.0
		ship.add_child(beam)
		var lens := CineKit.glow(1.5, Color(0.85, 0.93, 1.0), 0.0, 1.0)
		lens.position = beam.position + Vector3(0, 0, -0.15)
		ship.add_child(lens)
		beams.append([beam, lens])
	# (Her engines' own glow is only seen from astern: from the side she
	# needs something for the eye to find her by.)
	var tails: Array = []
	for at: Vector3 in CineLaat.NOZZLES:
		var tail := CineKit.glow(2.2, Color(0.62, 0.84, 1.0), 0.0, 0.8)
		tail.position = at + Vector3(0, 0, 0.5)
		ship.add_child(tail)
		tails.append(tail)
	var fwd := -out                           # she flies straight at the doorway
	var right := fwd.cross(Vector3.UP).normalized()
	var up := right.cross(fwd).normalized()
	var facing := Basis(right, up, -fwd)      # her nose is -Z
	# Where the camera of the wide part stands, off the gunship's line
	# (metres right, up): the first place from which nothing of the wreck
	# is between it and the gunship.
	var stand := Vector2(0.0, 34.0)
	var back := big.transform.affine_inverse()
	for c: Vector2 in ([] if known.is_empty() else [known[2]]) + [Vector2(-62, 30), Vector2(62, 30), Vector2(-45, 58), Vector2(45, 58), Vector2(0, 50)]:
		var seen := true
		var eye := back * (door + out * WIDE_FROM + right * c.x + up * c.y)
		for g: float in [3.0, 30.0, 75.0, 130.0, 185.0]:
			if not _clear(skin, eye, back * (door + out * g)):
				seen = false
				break
		if seen:
			stand = c
			break
	ours.position = door + out * (W * 1.5 + 900.0) + right * 420.0 - up * 150.0
	ours.basis = Basis(Vector3.UP, atan2(right.x, right.z) + 0.5)
	var engines: Array = ship.get_children().filter(func(n): return "engine" in String(n.name))
	# ---- her hangar, for the last part, and ours again out of its doorway
	var bay := _hangar(s, rng)
	var zf := -BAY.z * 0.5
	_throat(big, skin, W, flank[0], front)
	bay["omnis"] = (bay.root as Node3D).find_children("*", "OmniLight3D", true, false)
	for v: VisualInstance3D in (bay.root as Node3D).find_children("*", "GeometryInstance3D", true, false):
		v.layers = BAY_BIT
	var in_wreck := Transform3D(Basis.looking_at(out, big.transform.basis.y.normalized()), Vector3.ZERO)
	in_wreck.origin = door - out * ((flank[0] as Vector3).x - front) - in_wreck.basis * Vector3(0, MOUTH.y * 0.5, zf)
	_bay_at(bay, in_wreck, true)
	s.sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	s.sun.directional_shadow_max_distance = WIDE_FROM * 2.0
	var ours_far := CineKit.ship(ours_kind, float(CineKit.info(ours_kind).metres))
	ours_far.position = SET_AT + Vector3(-190.0, 95.0, zf - 1500.0)
	ours_far.rotation_degrees = Vector3(0, 62, 0)
	s.add_child(ours_far)
	s.sounds = [[1.8, "boom_far", -17.0], [CROSS + 0.1, "laat_pass", -9.0], [CROSS + 1.6, "boom_far", -15.0], [CROSS + WIDE + 2.5, "laat_pass", -2.0]]
	s.beds = [[0.0, CROSS, "laat_out", -1.0, 0.8, 0.3], [CROSS + WIDE, -1.0, "laat_out", 0.0, 2.5]]
	var sun_e := s.sun.light_energy
	var fill_e := s.fill.light_energy
	var amb_e := s.env.ambient_light_energy
	var was := {"inside": false}
	s.step(func(t: float, _dt: float):
		_burn_frame(burn, t)
		_bay_frame(bay, t)
		CineKit.throttle(ours, 0.4)
		CineKit.throttle(ours_far, 0.4)
		for e in engines:
			for part in (e as Node).get_children():
				var em := (part as MeshInstance3D).material_override as ShaderMaterial
				if em:
					em.set_shader_parameter("power", 1.25)
		var inside := t >= CROSS + WIDE
		s.sun.light_energy = 0.0 if inside else sun_e
		s.fill.light_energy = 0.04 if inside else fill_e
		s.env.ambient_light_energy = 0.24 if inside else amb_e
		if inside != bool(was.inside):
			was.inside = inside
			_bay_at(bay, Transform3D(Basis.IDENTITY, SET_AT) if inside else in_wreck, not inside)
		# (the sun falls in at the doorway, and her own shape throws shadows on her)
		s.sun.shadow_enabled = t >= CROSS and not inside
		ours_far.visible = inside
		big.visible = not inside
		ours.visible = not inside
		s.dark = 0.0
		var lit := 0.0
		var lens_size := 1.5
		if t < CROSS:
			# From behind her starboard quarter: her shut door, her engines,
			# and the wreck ahead of her getting bigger.
			var gone := 1250.0 - 95.0 * t
			var sway := Vector3(0.5 * sin(t * 0.9), 0.35 * sin(t * 1.3 + 1.0), 0)
			ship.transform = Transform3D(facing * Basis(Vector3(0, 0, 1), deg_to_rad(3.5 * sin(t * 0.8 + 0.4))) * Basis(Vector3(1, 0, 0), deg_to_rad(-2.0)),
				door + out * gone + right * sway.x + up * sway.y)
			var k := t / CROSS
			var at := door + out * gone
			var eye := at + right * lerpf(11.5, 8.5, k) + up * lerpf(1.6, 3.2, k) - fwd * lerpf(12.0, 18.0, k)
			s.look(eye, at + fwd * lerpf(6.0, 14.0, k) - right * lerpf(1.0, 3.0, k) + up * 1.0, lerpf(5.0, 1.5, k))
			s.cam.fov = lerpf(46.0, 50.0, k)
			s.shake = 0.12
		elif not inside:
			# From off the wreck's flank, looking in at the doorway burning in
			# her side, and the gunship's lights going at it.
			var u := t - CROSS
			var gone := 188.0 - 36.0 * u
			ship.transform = Transform3D(facing * Basis(Vector3(0, 0, 1), deg_to_rad(2.0 * sin(u * 0.9))), door + out * gone - up * (5.0 - 1.2 * u))
			var eye := door + out * WIDE_FROM + right * (stand.x - signf(stand.x) * 4.0 * u) + up * (stand.y - 1.5 * u)
			s.look(eye, door + out * (gone * 0.45) + up * 2.0, -4.0)
			s.cam.fov = lerpf(27.0, 23.0, u / WIDE)
			s.shake = 0.05
			lit = 1.0
		else:
			# Inside: the doorway, the stars, and her lights coming.
			var u := t - CROSS - WIDE
			var k := u / INSIDE
			var far := 230.0 * pow(1.0 - CineKit.ramp(u, 0.0, 4.2), 1.7) - 30.0 * CineKit.ramp(u, 2.9, INSIDE)
			lens_size = lerpf(1.5, 7.0, CineKit.ramp(far, 15.0, 200.0))      # (far off her lights are all there is of her)
			var at := SET_AT + Vector3(lerpf(3.0, 1.0, k), lerpf(7.4, 6.2, CineKit.ramp(u, 1.0, 3.6)), zf - far)
			ship.transform = Transform3D(Basis(Vector3.UP, PI) * Basis(Vector3(1, 0, 0), deg_to_rad(lerpf(-1.0, 5.0, CineKit.ramp(u, 2.0, 3.8)))) * Basis(Vector3(0, 0, 1), deg_to_rad(2.5 * sin(u * 1.1))), at)
			var eye := SET_AT + Vector3(-9.5, 2.4, zf + 31.0 - 2.0 * k)
			s.look(eye, SET_AT + Vector3(lerpf(2.5, 0.5, k), lerpf(5.4, 7.0, CineKit.ramp(u, 2.6, INSIDE)), zf + lerpf(-2.0, 8.0, CineKit.ramp(u, 2.6, INSIDE))), 2.0)
			s.cam.fov = 54.0
			s.shake = 0.1 + 0.9 * CineKit.ramp(u, 2.7, 3.9)
			s.dark = CineKit.ramp(u, INSIDE - 0.5, INSIDE - 0.05)
			lit = 1.0
		var wide := t >= CROSS and not inside
		for b in beams:
			(b[0] as SpotLight3D).light_energy = 9.0 * lit if inside else 0.0
			(b[1] as MeshInstance3D).scale = Vector3.ONE * (5.0 if wide else lens_size)
			CineKit.set_power(b[1], 1.6 * lit)
		for tail in tails:
			(tail as MeshInstance3D).scale = Vector3.ONE * (7.0 if wide else 2.2)
			CineKit.set_power(tail, 1.3 if wide else 0.0))
	return s
