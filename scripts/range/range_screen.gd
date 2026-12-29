class_name RangeScreen
extends MeshInstance3D
## A screen of the firing range: the board with everybody's best, or a lane's
## own. Drawn once, when something on it changes.

const GLASS := """
shader_type spatial;
render_mode unshaded;
uniform sampler2D page : source_color, filter_linear_mipmap;
uniform float lines = 300.0;
uniform float power = 1.35;
void fragment() {
	vec3 c = texture(page, UV).rgb;
	vec2 e = abs(UV - 0.5) * 2.0;
	float vig = 1.0 - 0.35 * pow(max(e.x, e.y), 6.0);
	float w = fwidth(UV.y * lines);
	float scan = mix(0.86 + 0.14 * sin(UV.y * lines * 6.2831), 0.86, smoothstep(0.25, 0.6, w));
	float roll = 0.05 * smoothstep(0.06, 0.0, abs(fract(UV.y - TIME * 0.12) - 0.5));
	ALBEDO = (c * power * scan + vec3(0.35, 0.7, 1.0) * roll) * vig;
}
"""
static var _glass: Shader

var page: Page
var _view: SubViewport


class Page:
	extends Control
	var kind := "board"
	var data := {}

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color("06131f"))
		if kind == "board":
			_board()
		else:
			_lane()

	func _ticks(at: Vector2, n: int, of: int, w: float, h: float, gap: float, col: Color) -> void:
		for i in of:
			draw_rect(Rect2(at + Vector2(i * (w + gap), 0), Vector2(w, h)), col if i < n else Color(UITheme.LINE, 0.13))

	func _board() -> void:
		var f := UITheme.font(600)
		var b := UITheme.font(700)
		var s := size
		draw_string(b, Vector2(56, 104), "Best of 20", HORIZONTAL_ALIGNMENT_LEFT, -1, 74, UITheme.TEXT)
		draw_rect(Rect2(56, 136, s.x - 112, 3), Color(UITheme.LINE, 0.55))
		var rows: Array = data.get("rows", [])
		var top := 160.0
		var each := minf((s.y - top - 36.0) / maxi(rows.size(), 1), 116.0)
		for i in rows.size():
			var y := top + i * each
			var you: bool = rows[i][0] == "You"
			var col := UITheme.GOLD if you else UITheme.TEXT
			if you:
				draw_rect(Rect2(40, y + 6, s.x - 80, each - 12), Color(UITheme.AMBER_DEEP, 0.55))
				draw_rect(Rect2(40, y + 6, 6, each - 12), UITheme.GOLD)
			elif i > 0 and rows[i - 1][0] != "You":
				draw_rect(Rect2(56, y, s.x - 112, 2), Color(UITheme.LINE, 0.14))
			var n := int(rows[i][1])
			var base := y + each * 0.5 + 21.0
			draw_string(f, Vector2(72, base), str(i + 1) if n > 0 else "", HORIZONTAL_ALIGNMENT_LEFT, -1, 50, Color(UITheme.MUTED, 0.75))
			draw_string(f, Vector2(134, base), rows[i][0], HORIZONTAL_ALIGNMENT_LEFT, -1, 60, col)
			_ticks(Vector2(440, y + each * 0.5 - 19.0), n, 20, 17, 38, 9, Color(UITheme.GOLD if you else UITheme.BLUE, 0.95))
			draw_string(b, Vector2(s.x - 72 - 140, base + 3), str(n) if n > 0 else "-", HORIZONTAL_ALIGNMENT_RIGHT, 140, 66, col)

	func _lane() -> void:
		var f := UITheme.font(600)
		var b := UITheme.font(700)
		draw_string(f, Vector2(30, 74), String(data.get("name", "")), HORIZONTAL_ALIGNMENT_LEFT, -1, 62, UITheme.TEXT)
		draw_rect(Rect2(30, 96, size.x - 60, 3), Color(UITheme.LINE, 0.5))
		var of := int(data.get("of", 0))
		if data.has("word"):
			draw_string(b, Vector2(30, 190), String(data.word), HORIZONTAL_ALIGNMENT_LEFT, -1, 80, UITheme.GREEN if of == 0 else UITheme.GOLD)
		if of == 0:
			return
		var you: bool = data.get("you", false)
		var hits := int(data.get("hits", 0))
		var gone := int(data.get("gone", hits))
		if not data.has("word"):
			draw_string(b, Vector2(30, 186), "Hits: %d / %d" % [hits, of], HORIZONTAL_ALIGNMENT_LEFT, -1, 80, UITheme.GOLD if you else UITheme.TEXT)
		_ticks(Vector2(30, 218), hits, of, 14, 34, 7.1, UITheme.GOLD if you else UITheme.BLUE)
		# (how many of them have been and gone)
		draw_rect(Rect2(30, 260, (size.x - 60) * gone / float(of), 5), Color(UITheme.LINE, 0.6))


## A screen `wide` metres across, facing +z of what it hangs on.
static func hang(parent: Node3D, kind: String, px: Vector2i, wide: float, lines: float) -> RangeScreen:
	var m := RangeScreen.new()
	var v := SubViewport.new()
	v.size = px
	v.disable_3d = true
	v.render_target_update_mode = SubViewport.UPDATE_ONCE
	m._view = v
	m.add_child(v)
	m.page = Page.new()
	m.page.kind = kind
	m.page.size = px
	v.add_child(m.page)
	var q := QuadMesh.new()
	q.size = Vector2(wide, wide * px.y / px.x)
	m.mesh = q
	if _glass == null:
		_glass = Shader.new()
		_glass.code = GLASS
	var mat := ShaderMaterial.new()
	mat.shader = _glass
	mat.set_shader_parameter("page", v.get_texture())
	mat.set_shader_parameter("lines", lines)
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(m)
	return m


func show_page(what: Dictionary) -> void:
	if page.data == what:
		return
	page.data = what
	page.queue_redraw()
	_view.render_target_update_mode = SubViewport.UPDATE_ONCE
