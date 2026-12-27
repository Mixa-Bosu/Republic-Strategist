class_name GroundFeet
extends RefCounted
## Where things meet the ground: one small picture of the field from above that the
## ground shader reads (red = right at the foot of something, green = the metre
## round it). There the ground lies in shade, and sand, snow or leaves have blown up
## against it. The outlines also say where rubble gathers (MapLand.rubble).
##
## The outline of a thing is taken from its own shape (Solid has them all), only
## the part a man could touch with his boot: a tree is its trunk, an arch its feet.
## Of walls and platforms (one mesh for a whole compound) it is the lines they stand on.

const WIDE := 66.0               # metres it covers, centred on the field (as GroundScars)
const PIX := 1024
const KEEP := 256                # the picture the shader gets: a pixel is 26 cm
const HIGH := 0.55               # metres over the ground that count as its foot
const MOST := 500                # points looked at for one shape
const BIG := 4.2                 # metres: what is wider is no lump but walls or platforms

var outlines: Array[PackedVector2Array] = []
var lines := PackedVector2Array()          # the feet of walls: from, to, from, to...
var texture: ImageTexture


## solid: what stands on the field. ground: ground.call(x, z) = how high it lies.
func _init(solid: Solid, ground: Callable, paint := true) -> void:
	var points := {}             # shape -> a sample of its corners
	for thing in solid.standing():
		for cs: CollisionShape3D in thing:
			var f := cs.shape as ConcavePolygonShape3D
			if f == null:
				continue
			if not points.has(f):
				points[f] = _sample(f.get_faces())
			if _outline(points[f], cs.global_transform, ground):
				_stand_on(f.get_faces(), cs.global_transform, ground)
	if paint:
		texture = ImageTexture.create_from_image(_picture())


static func _sample(all: PackedVector3Array) -> PackedVector3Array:
	if all.size() <= MOST:
		return all
	var out := PackedVector3Array()
	# (a step that shares no factor with three, or it is always the same corner)
	var step := maxi(all.size() / MOST, 1)
	if step % 3 == 0:
		step += 1
	var i := 0
	while i < all.size():
		out.append(all[i])
		i += step
	return out


## True when it is too big to be one lump.
func _outline(points: PackedVector3Array, at: Transform3D, ground: Callable) -> bool:
	var y: float = ground.call(at.origin.x, at.origin.z)
	var low := PackedVector2Array()
	for p in points:
		var q := at * p
		if q.y < y + HIGH and q.y > y - 1.5:
			low.append(Vector2(q.x, q.z))
	if low.size() < 3:
		return points.size() >= MOST
	var hull := Geometry2D.convex_hull(low)
	var box := Rect2(hull[0], Vector2.ZERO)
	for p in hull:
		box = box.expand(p)
	if maxf(box.size.x, box.size.y) > BIG:
		return true
	if hull.size() > 3:
		outlines.append(hull)
	return false


## The lower edges of the faces that reach the ground.
func _stand_on(faces: PackedVector3Array, at: Transform3D, ground: Callable) -> void:
	var had := {}
	var step := 3 * maxi(1, faces.size() / 18000)
	for i in range(0, faces.size() - 2, step):
		var a := at * faces[i]
		var b := at * faces[i + 1]
		var c := at * faces[i + 2]
		# (its two lowest corners)
		if a.y > b.y and a.y > c.y:
			a = c
		elif b.y > c.y:
			b = c
		var mid := (a + b) * 0.5
		if a.distance_squared_to(b) < 0.02 or absf(a.y - b.y) > 0.3:
			continue
		var key := Vector2i(roundi(mid.x * 5.0), roundi(mid.z * 5.0))
		if had.has(key):
			continue
		var y: float = ground.call(mid.x, mid.z)
		if mid.y > y + HIGH or mid.y < y - 1.5:
			continue
		had[key] = true
		lines.append(Vector2(a.x, a.z))
		lines.append(Vector2(b.x, b.z))


func _picture() -> Image:
	var img := Image.create(PIX, PIX, false, Image.FORMAT_L8)
	for hull in outlines:
		_fill(img, hull)
	for i in range(0, lines.size(), 2):
		var a := (lines[i] / WIDE + Vector2(0.5, 0.5)) * PIX
		var b := (lines[i + 1] / WIDE + Vector2(0.5, 0.5)) * PIX
		var n := ceili(a.distance_to(b) / 3.0)
		for k in n + 1:
			img.fill_rect(Rect2i(Vector2i(a.lerp(b, float(k) / maxi(n, 1))) - Vector2i(2, 2), Vector2i(4, 4)), Color(0.85, 0.85, 0.85))
	# Halved again and again it blurs, for next to nothing.
	img.resize(PIX / 2, PIX / 2, Image.INTERPOLATE_BILINEAR)
	img.resize(KEEP, KEEP, Image.INTERPOLATE_BILINEAR)
	var near := img.duplicate() as Image
	var s := KEEP
	while s > 64:
		s /= 2
		img.resize(s, s, Image.INTERPOLATE_BILINEAR)
	img.resize(KEEP, KEEP, Image.INTERPOLATE_CUBIC)
	var a := near.get_data()
	var b := img.get_data()
	var both := PackedByteArray()
	both.resize(KEEP * KEEP * 2)
	for i in a.size():
		both[i * 2] = a[i]
		both[i * 2 + 1] = b[i]
	return Image.create_from_data(KEEP, KEEP, false, Image.FORMAT_RG8, both)


static func _fill(img: Image, hull: PackedVector2Array) -> void:
	var px := PackedVector2Array()
	var top := INF
	var foot := -INF
	for p in hull:
		var q := (p / WIDE + Vector2(0.5, 0.5)) * PIX
		px.append(q)
		top = minf(top, q.y)
		foot = maxf(foot, q.y)
	for y in range(maxi(int(top), 0), mini(int(foot) + 1, PIX)):
		var l := INF
		var r := -INF
		for i in px.size() - 1:
			var a := px[i]
			var b := px[i + 1]
			if (a.y <= y) == (b.y <= y):
				continue
			var x := lerpf(a.x, b.x, (y - a.y) / (b.y - a.y))
			l = minf(l, x)
			r = maxf(r, x)
		if r >= l:
			img.fill_rect(Rect2i(int(l), y, int(r - l) + 1, 1), Color.WHITE)
