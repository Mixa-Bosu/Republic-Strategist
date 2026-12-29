class_name TrenchMarks
extends MeshInstance3D
## The marks on the map where they go down into a trench (BattleView's
## overlay). A tile down there is marked on its floor and up its walls, and what
## stands before them hides them, so they are seen to be down in it; over that
## goes a thin veil at the height of the lip, that is seen from anywhere. Lines
## go down the one wall and up the other, faint where the ground is before them.

const BEHIND := 0.32          # how much is left of a line behind the near wall
const OVER := 0.17            # over the floor: clear of the duckboards
const IN := 0.29              # as far off a wall as the boards and posts stand out

var view: BattleView
var dug: Trenches
var _pts := PackedVector3Array()
var _cols := PackedColorArray()


func _init(v: BattleView, of: Trenches, like: BaseMaterial3D) -> void:
	view = v
	dug = of
	mesh = ImmediateMesh.new()
	material_override = like.duplicate()
	(material_override as BaseMaterial3D).no_depth_test = false


func begin() -> void:
	_pts.clear()
	_cols.clear()


func commit() -> void:
	var im: ImmediateMesh = mesh
	im.clear_surfaces()
	if _pts.is_empty():
		return
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in _pts.size():
		im.surface_set_color(_cols[i])
		im.surface_add_vertex(_pts[i])
	im.surface_end()


func _face(a: Vector3, b: Vector3, c: Vector3, d: Vector3, low: Color, high: Color) -> void:
	_pts.append_array([a, b, c, a, c, d])
	_cols.append_array([low, low, high, low, high, high])


## A band from a to b: as it is where it can be seen, faint where it can't.
func _band(im: ImmediateMesh, a: Vector3, b: Vector3, side: Vector3, col: Color) -> void:
	_face(a - side, a + side, b + side, b - side, col, col)
	var dim := Color(col, col.a * BEHIND)
	view._tri(im, a - side, a + side, b + side, dim)
	view._tri(im, a - side, b + side, b - side, dim)


func _flat(im: ImmediateMesh, a: Vector3, b: Vector3, w: float, col: Color) -> void:
	_band(im, a, b, Vector3(a.z - b.z, 0.0, b.x - a.x).normalized() * w * 0.5, col)


func _floor(c: Vector2i) -> Vector3:
	return view.cell_pos(c) + Vector3(0, OVER, 0)


## How high the lip stands on that side, its bags with it.
func top(c: Vector2i, d: Vector2i) -> float:
	var at := dug.mid(c) + Vector2(d) * (Trenches.CELL * 0.5 + 0.25)
	return view.lid(at.x, at.y) + view.lip_top(c, d)


func tile(im: ImmediateMesh, c: Vector2i, half: float, col: Color) -> void:
	var p := _floor(c)
	var h := Trenches.CELL * half
	var wide := {}
	for d: Vector2i in Trenches.DIRS4:
		wide[d] = h if dug.has(c + d) else Trenches.CELL * 0.5 - IN
	var on := Color(col, minf(0.9, col.a * 1.7))
	var up := Color(col, col.a * 0.5)
	_face(p + Vector3(-wide[Vector2i.LEFT], 0, -wide[Vector2i.UP]), p + Vector3(wide[Vector2i.RIGHT], 0, -wide[Vector2i.UP]), p + Vector3(wide[Vector2i.RIGHT], 0, wide[Vector2i.DOWN]), p + Vector3(-wide[Vector2i.LEFT], 0, wide[Vector2i.DOWN]), on, on)
	for d: Vector2i in dug.lips(c):
		var m := p + Vector3(d.x, 0, d.y) * float(wide[d])
		var a := m + Vector3(-d.y, 0, d.x) * float(wide[Vector2i(-d.y, d.x)])
		var b := m - Vector3(-d.y, 0, d.x) * float(wide[Vector2i(d.y, -d.x)])
		var high := Vector3(0, top(c, d) - view.lip_top(c, d) - p.y, 0)
		_face(a, b, b + high, a + high, on, up)
	view._quad(im, c, half, Color(col, col.a * 0.45), true)


## The border of what is marked: along the lip, or over the floor from wall to wall.
func edge(im: ImmediateMesh, c: Vector2i, d: Vector2i, col: Color) -> void:
	var p := _floor(c)
	var h := Trenches.CELL * 0.5
	var m := p + Vector3(d.x, 0, d.y) * (h - 0.05)
	var along := Vector3(-d.y, 0, d.x) * h
	if dug.has(c + d):
		_flat(im, m - along, m + along, 0.09, col)
	else:
		m.y = top(c, d) - 0.04
		view._strip(im, m - along, m + along, 0.09, col)


## A piece of the way he goes, from the middle of a tile to that of the next.
func way(im: ImmediateMesh, a: Vector2i, c: Vector2i, w: float, col: Color) -> void:
	if dug.has(a) and dug.has(c):
		_flat(im, _floor(a), _floor(c), w, col)
		return
	var deep := a if dug.has(a) else c
	var out := c if dug.has(a) else a
	var d := out - deep
	var o := Vector3(d.x, 0, d.y)
	var lip := (view.cell_pos(deep) + view.cell_pos(out)) * 0.5
	lip.y = top(deep, d) - 0.05
	var foot := lip + o * 0.5
	foot.y = view.ground_height(foot.x, foot.z)
	var down := lip - o * IN
	view._strip(im, view.cell_pos(out), foot, w, col)
	view._strip(im, foot, lip + o * 0.3, w, col)
	view._strip(im, lip + o * 0.3, down, w, col)
	var low := _floor(deep)
	var wall := Vector3(down.x, low.y, down.z)
	_band(im, down + Vector3(0, 0.1, 0), wall, Vector3(-o.z, 0, o.x) * w * 0.5, col)
	_flat(im, wall, low, w, col)


func ring(im: ImmediateMesh, c: Vector2i, r: float, col: Color) -> void:
	var p := _floor(c)
	r = minf(r, Trenches.CELL * 0.5 - IN + 0.06)
	var was := p + Vector3(r, 0, 0)
	for i in range(1, 29):
		var a := TAU * i / 28.0
		var q := p + Vector3(cos(a) * r, 0, sin(a) * r)
		_flat(im, was, q, 0.07, col)
		was = q


func cross(im: ImmediateMesh, c: Vector2i, r: float, col: Color) -> void:
	var p := _floor(c)
	for s: float in [1.0, -1.0]:
		_flat(im, p + Vector3(-r, 0.02, -r * s), p + Vector3(r, 0.02, r * s), 0.12, col)
