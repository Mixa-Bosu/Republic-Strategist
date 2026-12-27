class_name NamesBook
extends Node3D
## Minks's book of names, open: covers, the leaves under them, and two pages
## you can write on. On his knees in the bunk room (ShipNames), and under the
## lamp in the command room (vet_ink.gd). On the left are the seven who went in
## the escape pods, in pencil; whoever is home again is rubbed out.
##
## Its own frame: x to the right as he reads it, y up out of it, z down the page.
##
##   var b := NamesBook.new()           a page is a Leaf: b.left, b.right
##   b.spot(p, up, -1.0)                where a spot on a page is (p in PAPER's units)
##   b.row(i)                           the strokes of the i-th man's two lines, on the left page
##   b.write(from, words)               all of it as far as that
##   b.rub(i, x)                        rubbed out as far as x across the page

const BIG := 1.18                         # his book is a big one
const LEAF := Vector2(0.146, 0.202) * BIG # one page
const PAPER := Vector2(870, 1200)         # ... in the units it is drawn in
const INK := Color("16193a")
const GRAPHITE := Color(0.15, 0.15, 0.18, 0.86)
const RUBBED := 0.13                      # what is left of a pencil line then

const NAMES := [["Capt. Uro", "gets everybody else out first"], ["Lt. Looker", "sees it before you do"], ["Cpl. Starrs", "a terrible hand at cards"], ["Cpl. Finch", "I spy"],
	["Pte. Marker", "never put the bag down"], ["Pte. Plasma", "does exactly what he's told, loudly"], ["Pte. Crowe", "sleeps anywhere. Not in his boots"]]
const WHO := ["uro", "looker", "starrs", "finch", "sully", "plasma", "crowe"]

## How each of them writes: how far it leans, how big, how unsteady, how wide, letters a second.
const HANDS := {"minks": {"lean": 0.24, "big": 1.0, "wild": 0.035, "wide": 0.92, "pace": 5.0}, "mate": {"lean": -0.03, "big": 1.12, "wild": 0.085, "wide": 1.06, "pace": 3.4}}

var left: Leaf
var right: Leaf
var _rows := []


func _init() -> void:
	name = "Book"
	var cover := VetKit.worn(Color("5a2f22"), 0.4, 0.8, 0.8, 0.0, 0.0)
	var block := StandardMaterial3D.new()
	block.albedo_color = Color("c9bd9f")
	block.roughness = 1.0
	for s in [-1.0, 1.0]:
		VetKit.box(self, Vector3(LEAF.x + 0.009, 0.005, LEAF.y + 0.014), Vector3(s * (LEAF.x + 0.009) * 0.5, 0.0026, 0), cover)
		_pages(s, block)
	left = _leaf(-1.0)
	right = _leaf(1.0)
	left.pencil = true
	for i in NAMES.size():
		var tilt: float = [-0.4, 0.3, -0.2, 0.5, -0.3, 0.2, -0.5][i]
		var of := []
		for l in [[NAMES[i][0], 112.0, 190.0 + i * 150.0, 50.0], [NAMES[i][1], 150.0, 250.0 + i * 150.0, 29.0]]:
			for st: PackedVector2Array in strokes(l[0], "minks", Vector2(l[1], l[2]), l[3], tilt):
				of.append([st, GRAPHITE, 5.8 if l[3] > 40.0 else 4.6])
		_rows.append(of)


## The page of names as it is now: the first `many` of them written, and those
## who are home again rubbed out.
func names(many := 7) -> void:
	left.done = []
	for i in mini(many, _rows.size()):
		left.done.append_array(row(i))
		if Pods.used() and not Pods.missing(WHO[i]):
			_fade(i, INF)
	left.changed()


func row(i: int) -> Array:
	return _rows[i]


## Rubbed out as far as x across the page.
func rub(i: int, x: float) -> void:
	_fade(i, x)
	left.changed()


func _fade(i: int, x: float) -> void:
	for l in _rows[i]:
		var p: PackedVector2Array = l[0]
		var k := smoothstep(-10.0, 60.0, x - p[p.size() / 2].x)
		l[1] = Color(GRAPHITE, minf((l[1] as Color).a, lerpf(GRAPHITE.a, RUBBED * (0.7 + 0.6 * fposmod(p[0].x * 0.137, 1.0)), k)))


## How high a page lies: it comes up out of the fold in a round, and falls a
## little to its edge. u: 0 at the fold, 1 at the edge.
static func lies(u: float) -> float:
	return (0.006 + 0.013 * (1.0 - exp(-u * 8.0)) * (1.0 - 0.22 * u * u)) * BIG


## What's under a page: the rest of the book on that side, its edges showing.
func _pages(s: float, mat: Material) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var w := LEAF.x
	var h := LEAF.y * 0.5
	var quad := func(a: Vector3, b: Vector3, c: Vector3, d: Vector3, n: Vector3) -> void:
		for v in ([a, b, c, a, c, d] if (b - a).cross(c - a).dot(n) < 0.0 else [a, c, b, a, d, c]):
			st.set_normal(n)
			st.add_vertex(v)
	var n := 12
	for i in n:
		var u0 := float(i) / n
		var u1 := float(i + 1) / n
		var y0 := lies(u0) - 0.0004
		var y1 := lies(u1) - 0.0004
		for z in [-1.0, 1.0]:
			quad.call(Vector3(s * u0 * w, 0.005, z * h), Vector3(s * u1 * w, 0.005, z * h), Vector3(s * u1 * w, y1, z * h), Vector3(s * u0 * w, y0, z * h), Vector3(0, 0, z))
	# (the leaves lie a hair apart: a stair of them)
	for k in 5:
		var a := lerpf(0.005, lies(1.0) - 0.0004, k / 5.0)
		var b := lerpf(0.005, lies(1.0) - 0.0004, (k + 1) / 5.0)
		var x := s * (w + 0.0008 * (2.0 - absf(k - 2.0)) * 0.5)
		quad.call(Vector3(x, a, -h), Vector3(x, a, h), Vector3(x, b, h), Vector3(x, b, -h), Vector3(s, 0, 0))
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = mat
	add_child(mi)


## The page you see, and what is drawn on it.
func _leaf(s: float) -> Leaf:
	var leaf := Leaf.new()
	leaf.left = s < 0.0
	leaf.vp = SubViewport.new()
	leaf.vp.size = Vector2i(812, 1120)
	leaf.vp.disable_3d = true
	leaf.vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	leaf.size = Vector2(leaf.vp.size)
	leaf.vp.add_child(leaf)
	add_child(leaf.vp)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 24
	for i in n + 1:
		var u := float(i) / n
		var e := 0.01
		var slope := (lies(minf(u + e, 1.0)) - lies(maxf(u - e, 0.0))) / ((minf(u + e, 1.0) - maxf(u - e, 0.0)) * LEAF.x)
		for z in 2:
			st.set_uv(Vector2(1.0 - u if s < 0.0 else u, z))
			st.set_normal(Vector3(-s * slope, 1, 0).normalized())
			st.add_vertex(Vector3(s * u * LEAF.x, lies(u), (z - 0.5) * LEAF.y))
	for i in n:
		var a := i * 2
		for v in ([a, a + 2, a + 1, a + 1, a + 2, a + 3] if s > 0.0 else [a, a + 1, a + 2, a + 1, a + 3, a + 2]):
			st.add_index(v)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	leaf.mat = StandardMaterial3D.new()
	leaf.mat.roughness = 0.95
	leaf.mat.metallic_specular = 0.2
	leaf.mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	leaf.mat.albedo_texture = leaf.vp.get_texture()
	leaf.mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	mi.material_override = leaf.mat
	add_child(mi)
	return leaf


## Where a spot on a page is, in the book's own frame (side: -1 the left one).
func spot(p: Vector2, up := 0.0, side := 1.0) -> Vector3:
	var u := clampf(p.x / PAPER.x, 0.0, 1.0)
	if side < 0.0:
		return Vector3((u - 1.0) * LEAF.x, lies(1.0 - u) + up, (p.y / PAPER.y - 0.5) * LEAF.y)
	return Vector3(u * LEAF.x, lies(u) + up, (p.y / PAPER.y - 0.5) * LEAF.y)


## A line in somebody's hand: strokes in the page's units, a capital `tall`.
static func strokes(text: String, who: String, at: Vector2, tall: float, tilt := 0.0) -> Array:
	var h: Dictionary = HANDS[who]
	var out := []
	var rot := deg_to_rad(tilt)
	for line: PackedVector2Array in BookPages.hand(text, h.wild).strokes:
		var pts := PackedVector2Array()
		for p in line:
			pts.append(at + Vector2((p.x - p.y * float(h.lean)) * float(h.wide), p.y).rotated(rot) * tall)
		out.append(pts)
	return out


## A page of it, drawn.
class Leaf:
	extends Control
	var left := false
	var pencil := false
	var done: Array = []          ## [points, colour, width]: what is written
	var now: Array = []           ## the stroke that is being written, as far as it is
	var vp: SubViewport
	var mat: StandardMaterial3D
	var _grain: Texture2D = load(VetKit.GRIME)
	var _still := false

	## Draw it again.
	func changed() -> void:
		_still = false
		mat.albedo_texture = vp.get_texture()
		vp.render_target_update_mode = SubViewport.UPDATE_ONCE
		queue_redraw()

	## Nothing more is written for now: a copy that stays sharp from far away too.
	func rest() -> void:
		if _still or not is_inside_tree():
			return
		_still = true
		await RenderingServer.frame_post_draw
		if not _still or not is_inside_tree():
			return
		var im := vp.get_texture().get_image()
		if im == null or im.is_empty():
			return
		im.generate_mipmaps()
		mat.albedo_texture = ImageTexture.create_from_image(im)

	func _draw() -> void:
		var k := size.x / 870.0
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE * k)
		var all := Rect2(0, 0, 870, 1200)
		draw_rect(all, Color("e6dcc4"))
		draw_texture_rect_region(_grain, all, Rect2(120 if left else 380, 60, 520, 717), Color(0.84, 0.76, 0.60, 0.20))
		for i in 14:
			draw_line(Vector2(0, 116 + i * 75), Vector2(870, 116 + i * 75), Color(0.52, 0.60, 0.66, 0.42), 2.0)
		var m := 88.0 if left else 70.0
		draw_line(Vector2(m, 0), Vector2(m, 1200), Color(0.69, 0.35, 0.29, 0.38), 2.0)
		for d in done:
			_line(d)
		if not now.is_empty():
			_line(now)
		# The fold, and where thumbs have been.
		var a := 870.0 if left else 0.0
		for e in [[210.0, Color(0.20, 0.13, 0.07, 0.42)], [70.0, Color(0.10, 0.07, 0.04, 0.45)]]:
			var b := absf(a - float(e[0]))
			var c: Color = e[1]
			draw_polygon([Vector2(a, 0), Vector2(b, 0), Vector2(b, 1200), Vector2(a, 1200)], [c, Color(c, 0), Color(c, 0), c])
		var o := 870.0 - a
		var w := absf(o - 90.0)
		var brown := Color(0.42, 0.30, 0.14, 0.22)
		draw_polygon([Vector2(o, 0), Vector2(w, 0), Vector2(w, 1200), Vector2(o, 1200)], [brown, Color(brown, 0), Color(brown, 0), brown])
		draw_polygon([Vector2(0, 1200), Vector2(870, 1200), Vector2(870, 1110), Vector2(0, 1110)], [brown, brown, Color(brown, 0), Color(brown, 0)])

	func _line(d: Array) -> void:
		var p: PackedVector2Array = d[0]
		if p.size() < 2:
			return
		draw_polyline(p, d[1], d[2], true)
		draw_circle(p[0], float(d[2]) * 0.48, d[1])
		if pencil:
			# (graphite: a second, thinner line that doesn't quite lie on the first)
			draw_set_transform(Vector2(0.9, -0.7) * size.x / 870.0, 0.0, Vector2.ONE * size.x / 870.0)
			draw_polyline(p, Color(d[1], 0.30), float(d[2]) * 0.5, true)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE * size.x / 870.0)
