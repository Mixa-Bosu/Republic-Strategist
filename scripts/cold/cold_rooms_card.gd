class_name ColdCard
extends Node3D
## A card of blue light over a small projector on the floor: where you are,
## what you are here for, who holds it. A pane of the game's own glass
## (UITheme) with real letters on it, thrown up by a flat disc.
##
##   var c := ColdCard.make(place, Vector3(0, 0, -2.4), ["title", ["Objective", "free the crews"], ...])
##   c.show_it(true)        it opens from a line, and shuts to one again
##   c.tick(delta)
##
## It looks along -z, towards whoever comes from there.

const WIDE := 2.36               ## metres
const TALL := 1.06
const OVER := 1.24               ## its lower edge over the floor
const PANE := "
shader_type spatial;
render_mode blend_mix, unshaded, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
uniform vec4 glass : source_color = vec4(0.022, 0.120, 0.215, 0.72);
uniform vec4 edge : source_color = vec4(0.62, 0.88, 1.0, 1.0);
uniform vec2 size = vec2(2.36, 1.06);
uniform float up = 1.0;
uniform float lit = 1.0;
varying vec2 at;
void vertex() { at = VERTEX.xy; }
float box(vec2 q, vec2 b, float r) { vec2 d = abs(q) - b + r; return length(max(d, 0.0)) + min(max(d.x, d.y), 0.0) - r; }
void fragment() {
	vec2 b = size * 0.5 * vec2(1.0, max(up, 0.012));
	// (the corners of the game's panes: one soft, one sharp)
	float r = min((at.x * at.y > 0.0) ? 0.085 : 0.014, b.y * 0.9);
	float d = box(at, b, r);
	float px = fwidth(d) + 0.0008;
	float in_ = 1.0 - smoothstep(-px, px, d);
	float rim = 1.0 - smoothstep(0.007, 0.007 + px * 1.5, abs(d + 0.010));
	float glow = exp(-max(-d, 0.0) * 14.0) * 0.16;
	float rows = 0.92 + 0.08 * smoothstep(0.2, 0.8, abs(fract(at.y * 46.0 + TIME * 0.35) - 0.5) * 2.0);
	float sweep = smoothstep(0.16, 0.0, abs(fract(TIME * 0.11) * 1.8 - 0.4 - (at.y / size.y + 0.5))) * 0.035;
	float side = 0.90 + 0.25 * (at.y / size.y + 0.5);
	vec3 c = glass.rgb * 1.35 * side * rows + edge.rgb * (rim * 0.95 + glow + sweep);
	ALBEDO = c * lit;
	ALPHA = clamp(in_ * mix(glass.a, 1.0, rim), 0.0, 1.0) * clamp(lit * 1.4, 0.0, 1.0);
}
"
const BEAM := "
shader_type spatial;
render_mode blend_add, unshaded, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
uniform vec3 col = vec3(0.32, 0.66, 1.0);
uniform float power = 1.0;
varying float v;
varying float u;
void vertex() { v = UV.y; u = UV.x; }
void fragment() {
	float s = 0.6 + 0.4 * sin(u * 57.0 + TIME * 0.9) * sin(u * 23.0 - TIME * 0.6);
	float e = smoothstep(0.0, 0.10, u) * smoothstep(1.0, 0.90, u);
	ALBEDO = col * power * s * e * (0.05 + 0.22 * v * v);
}
"

var _pane: ShaderMaterial
var _beam: ShaderMaterial
var _eye: ShaderMaterial
var _light: OmniLight3D
var _words: Array = []           # [Label3D, its colour, which row]
var _want := 0.0
var _k := 0.0                    # how far it's open
var _t := 0.0


## rows: a title, then [what, the answer] for each line under it.
static func make(place: Node3D, at: Vector3, rows: Array, layer := 1) -> ColdCard:
	var c := ColdCard.new()
	c.name = "Card"
	c._build(rows, layer)
	c.position = at
	place.add_child(c)
	return c


func _build(rows: Array, layer: int) -> void:
	add_to_group("loose")
	# the disc on the floor
	var steel := VetKit.worn(Color("11151b"), 0.8, 0.45, 0.5, 0.5, 0.0)
	var foot := Node3D.new()
	add_child(foot)
	VetKit.lathe(foot, [[0.150, 0.0], [0.150, 0.018], [0.136, 0.034], [0.096, 0.040], [0.092, 0.034], [0.0, 0.034]], steel, Vector3.ZERO, 32)
	for i in 3:
		var a := TAU * (i + 0.5) / 3.0
		VetKit.box(foot, Vector3(0.05, 0.014, 0.03), Vector3(sin(a), 0, cos(a)) * 0.146 + Vector3(0, 0.026, 0), steel, Vector3(0, rad_to_deg(a), 0))
	VetKit.weld(foot)
	_eye = ColdRooms.pane(Color("9fdcff"), 0.0)
	ColdRooms.quiet(VetKit.lathe(self, [[0.086, 0.037], [0.0, 0.040]], _eye, Vector3.ZERO, 28))
	# its beam: from the disc up to the pane's lower edge
	_beam = CineKit.shader_mat(BEAM, {"power": 0.0})
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 12:
		for q in [[i, 0], [i + 1, 0], [i + 1, 1], [i, 0], [i + 1, 1], [i, 1]]:
			var x: float = q[0] / 12.0 - 0.5
			st.set_uv(Vector2(q[0] / 12.0, 1.0 - q[1]))
			st.add_vertex(Vector3(x * lerpf(0.15, WIDE * 0.94, q[1]), lerpf(0.04, OVER, q[1]), 0.0))
	var fan := MeshInstance3D.new()
	fan.mesh = st.commit()
	fan.material_override = _beam
	add_child(ColdRooms.quiet(fan))
	# the pane, and what is written on it
	_pane = CineKit.shader_mat(PANE, {"size": Vector2(WIDE, TALL), "up": 0.0, "lit": 0.0})
	var m := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(WIDE + 0.1, TALL + 0.1)
	m.mesh = quad
	m.material_override = _pane
	m.position = Vector3(0, OVER + TALL * 0.5, 0)
	m.rotation_degrees.y = 180
	add_child(ColdRooms.quiet(m))
	var left := WIDE * 0.5 - 0.13
	var y := OVER + TALL - 0.24
	for i in rows.size():
		if i == 0:
			_word(String(rows[0]), Vector3(left, y, -0.006), 112, 0.00180, UITheme.TEXT, 600, 0)
			var rule := VetKit.box(self, Vector3(WIDE - 0.26, 0.006, 0.002), Vector3(0, y - 0.155, -0.004), _rule())
			ColdRooms.quiet(rule)
			y -= 0.32
			continue
		var a := _word(String(rows[i][0]) + ":", Vector3(left, y, -0.006), 80, 0.00180, UITheme.MUTED, 500, i)
		var w := a.font.get_string_size(a.text, HORIZONTAL_ALIGNMENT_LEFT, -1, a.font_size).x * a.pixel_size
		_word(String(rows[i][1]), Vector3(left - w - 0.05, y, -0.006), 80, 0.00180, UITheme.TEXT, 600, i)
		y -= 0.205
	_light = OmniLight3D.new()
	_light.light_color = Color("6fc4ff")
	_light.light_energy = 0.0
	_light.omni_range = 3.6
	_light.omni_attenuation = 1.3
	_light.light_specular = 0.5
	_light.position = Vector3(0, OVER + 0.2, -0.25)
	add_child(_light)
	for v in find_children("*", "VisualInstance3D", true, false):
		if not v is Light3D:
			(v as VisualInstance3D).layers = layer
	for c in get_children():
		if c != foot:
			_air.append(c)


var _line: ShaderMaterial
var _air: Array = []             # all of it that is light: gone when it's off

func _rule() -> ShaderMaterial:
	_line = ColdRooms.pane(UITheme.LINE, 0.0)
	return _line


func _word(text: String, at: Vector3, size: int, px: float, col: Color, weight: int, row: int) -> Label3D:
	var l := VetKit.words(self, text, at, 180, px, col, size)
	l.font = UITheme.font(weight)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	l.render_priority = 2
	l.modulate.a = 0.0
	_words.append([l, col, row])
	return l


func show_it(yes: bool) -> void:
	if (_want > 0.5) == yes:
		return
	_want = 1.0 if yes else 0.0
	Sfx.play_from("holo_on" if yes else "holo_off", self, Vector3(0, 1.4, 0), -8.0, 0.02, 1.0, -5.0)


func tick(dt: float) -> void:
	_t += dt
	for n in _air:
		n.visible = _k > 0.0 or _want > 0.0
	if _k == _want and _k == 0.0:
		return
	_k = move_toward(_k, _want, dt / (1.5 if _want > 0.0 else 0.55))
	# a line first, then it opens, then the words, row by row
	var up := smoothstep(0.12, 0.42, _k)
	var on := smoothstep(0.0, 0.08, _k)
	var flick := 0.965 + 0.035 * sin(_t * 47.0) * sin(_t * 9.1)
	if _want > 0.0 and _k < 0.5:
		flick *= 0.80 + 0.20 * signf(sin(_t * 61.0) * sin(_t * 23.0))
	_pane.set_shader_parameter("up", up)
	_pane.set_shader_parameter("lit", on * flick)
	_beam.set_shader_parameter("power", on * flick)
	_eye.set_shader_parameter("power", 2.2 * on * flick)
	_line.set_shader_parameter("power", 0.75 * smoothstep(0.42, 0.55, _k))
	_light.light_energy = 0.85 * up * flick
	for w in _words:
		var a := smoothstep(0.45 + 0.13 * int(w[2]), 0.62 + 0.13 * int(w[2]), _k)
		(w[0] as Label3D).modulate = Color(w[1], a * flick)
