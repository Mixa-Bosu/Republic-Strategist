class_name GlassPane
extends PanelContainer
## A pane of hologram glass that leans like a projected sheet: one edge a
## little shorter than the other, over a small projector disc. Everything
## put inside it leans along (it shares the pane's material). Clicks still
## land on the flat layout, so keep the lean small: at 0.06 the corners of a
## 400 px tall pane move 12 px.

const DISC_DROP := 22.0      # how far under the pane its disc sits

var disc := true
var _mat: ShaderMaterial
var _was := Rect2()


## lean > 0 shortens the right edge (a pane on the left of the screen),
## lean < 0 the left edge.
func _init(lean := 0.06, with_disc := true, pad := 14) -> void:
	disc = with_disc
	_mat = ShaderMaterial.new()
	_mat.shader = UITheme.GLASS
	_mat.set_shader_parameter("lean", lean)
	material = _mat
	add_theme_stylebox_override("panel", UITheme.frame(UITheme.PANEL, UITheme.LINE, pad))


func _enter_tree() -> void:
	if not get_tree().node_added.is_connected(_adopt):
		get_tree().node_added.connect(_adopt)


func _exit_tree() -> void:
	if get_tree().node_added.is_connected(_adopt):
		get_tree().node_added.disconnect(_adopt)


## Whatever goes into the pane leans with it.
func _adopt(n: Node) -> void:
	if n is CanvasItem and n != self and (n as CanvasItem).material == null and is_ancestor_of(n):
		(n as CanvasItem).use_parent_material = true


func _process(_delta: float) -> void:
	if not is_visible_in_tree():
		return
	var r := get_global_rect()
	if r != _was:
		_was = r
		_mat.set_shader_parameter("pane", Vector4(r.position.x, r.position.y, r.size.x, r.size.y))
		queue_redraw()


func _draw() -> void:
	if disc:
		draw_disc(self, Vector2(size.x * 0.5, size.y + DISC_DROP), minf(size.x * 0.46, 150.0))


## The projector disc under a pane: two flat rings of light.
static func draw_disc(ci: CanvasItem, at: Vector2, r: float) -> void:
	var flat := 0.17
	for ring in [[1.0, 2.0, 0.75], [0.6, 1.4, 0.5]]:
		var pts := PackedVector2Array()
		for i in 49:
			var a := TAU * i / 48.0
			pts.append(at + Vector2(cos(a), sin(a) * flat) * r * float(ring[0]))
		if ring[0] == 1.0:
			ci.draw_colored_polygon(pts.slice(0, 48), Color(UITheme.BLUE, 0.13))
		ci.draw_polyline(pts, Color(UITheme.LINE, float(ring[2])), float(ring[1]), true)
