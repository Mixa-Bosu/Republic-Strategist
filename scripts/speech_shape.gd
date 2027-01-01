class_name SpeechShape
extends StyleBox
## The box words stand in, all over the game: sharp corners, the top right one
## cut off, and a slanted point on the edge that faces whoever is talking. Box
## and point are one outline.
##
##     var look := UITheme.speech_box(11)
##     box.add_theme_stylebox_override("panel", look)
##     look.point_at(SpeechShape.DOWN, head, box)      # head: in the box's own pixels
##     look.blunt(box)                                 # nobody to point at

enum {NONE, DOWN, UP, LEFT, RIGHT}

const LONG := 15.0           ## how far the point sticks out
const WIDE := 21.0           ## and how wide it is at the box
const LEANS := 4.0           ## the point bends so far towards somebody further off
const KEEPS := 26.0          ## he has to be so far past the middle before the point turns over

var bg_color := UITheme.PANEL
var border_color := UITheme.LINE
var edge := 2.0              ## the line's width
var cut := 15.0              ## the corner that's cut off
var long := LONG
var side := NONE
var _at := 0.0               # where the tip stands along that edge
var _lean := 0.0
var _turn := 1.0             # the slant runs to the right of it, or down (-1: to the left, or up)


## The point goes on that edge, as near to `to` as the edge allows.
func point_at(on: int, to: Vector2, box: Control) -> void:
	var s := box.size
	var flat := on == DOWN or on == UP
	var far := s.x if flat else s.y
	var want := to.x if flat else to.y
	var turn := _turn if on == side else 1.0
	if want > far * 0.5 + (KEEPS if turn > 0.0 else 0.0):
		turn = -1.0
	elif want < far * 0.5 - (KEEPS if turn < 0.0 else 0.0):
		turn = 1.0
	var wide := _wide(far)
	var from := 9.0 + (wide if turn < 0.0 else 0.0)
	var till := far - 9.0 - (wide if turn > 0.0 else 0.0)
	# (well clear of the corner that's cut off)
	if on == UP:
		till -= cut * 2.0
	elif on == RIGHT:
		from += cut * 2.0
	var at := clampf(want, minf(from, till), maxf(from, till))
	var lean := clampf((want - at) * 0.5, -LEANS, LEANS)
	if on == side and turn == _turn and absf(at - _at) < 0.25 and absf(lean - _lean) < 0.25:
		return
	side = on
	_turn = turn
	_at = at
	_lean = lean
	box.queue_redraw()


## Just the box.
func blunt(box: Control) -> void:
	if side != NONE:
		side = NONE
		box.queue_redraw()


func _wide(far: float) -> float:
	return minf(WIDE, far * 0.3)


## Its outline, clockwise from the top left corner.
func outline(r: Rect2) -> PackedVector2Array:
	var a := r.position
	var b := r.end
	var c := minf(cut, minf(r.size.x, r.size.y) * 0.45)
	var pts := PackedVector2Array([a])
	if side == UP:
		pts.append_array(_point(Vector2(a.x, a.y), Vector2.RIGHT, Vector2.UP, r.size.x, 1.0))
	pts.append(Vector2(b.x - c, a.y))
	pts.append(Vector2(b.x, a.y + c))
	if side == RIGHT:
		pts.append_array(_point(Vector2(b.x, a.y), Vector2.DOWN, Vector2.RIGHT, r.size.y, 1.0))
	pts.append(b)
	if side == DOWN:
		pts.append_array(_point(Vector2(a.x, b.y), Vector2.RIGHT, Vector2.DOWN, r.size.x, -1.0))
	pts.append(Vector2(a.x, b.y))
	if side == LEFT:
		pts.append_array(_point(a, Vector2.DOWN, Vector2.LEFT, r.size.y, -1.0))
	return pts


## The three corners of the point, on the edge that starts at `o` and runs
## `along`. way: 1, the outline goes along it; -1, it comes back.
func _point(o: Vector2, along: Vector2, out: Vector2, far: float, way: float) -> PackedVector2Array:
	var straight := o + along * _at
	var slant := straight + along * _wide(far) * _turn
	var tip := straight + along * _lean + out * long
	return PackedVector2Array([straight, tip, slant] if _turn == way else [slant, tip, straight])


func _draw(to: RID, rect: Rect2) -> void:
	var pts := outline(rect.grow(-edge * 0.5))
	RenderingServer.canvas_item_add_polygon(to, pts, PackedColorArray([bg_color]))
	if edge > 0.0 and border_color.a > 0.0:
		# (it starts and ends half way down a side: no seam in a corner)
		var seam := (pts[-1] + pts[0]) * 0.5
		var line := PackedVector2Array([seam])
		line.append_array(pts)
		line.append(seam)
		RenderingServer.canvas_item_add_polyline(to, line, PackedColorArray([border_color]), edge, true)


func _get_draw_rect(rect: Rect2) -> Rect2:
	return rect.grow(long + 2.0)
