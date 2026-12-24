class_name DoubleVision
extends CanvasLayer
## The chip's headache: for a few seconds you see everything twice, one picture
## sliding off the other, sharp behind the eyes, and then it settles. Nothing
## is ever said about why.
##
##   DoubleVision.over(self)            comes, holds and goes in 4 seconds
##   DoubleVision.over(self, 7.0, 1.4)  longer and worse

const CODE := "shader_type canvas_item;
uniform sampler2D seen : hint_screen_texture, repeat_disable, filter_linear;
uniform float k = 0.0;
uniform vec2 off = vec2(0.03, 0.006);
void fragment() {
	vec2 u = SCREEN_UV;
	vec3 a = texture(seen, u + off * k).rgb;
	vec3 b = texture(seen, u - off * k * 0.8).rgb;
	vec3 c = mix(texture(seen, u).rgb, mix(a, b, 0.5), smoothstep(0.0, 0.12, k));
	float edge = smoothstep(0.45, 1.2, length((UV - 0.5) * 2.0));
	c *= 1.0 - 0.45 * edge * min(k, 1.0);
	COLOR = vec4(c + vec3(0.05, 0.0, 0.0) * k * edge, 1.0);
}"

var _mat: ShaderMaterial
var _t := 0.0
var _secs := 4.0
var _bad := 1.0


static func over(node: Node, secs := 4.0, bad := 1.0) -> DoubleVision:
	var d := DoubleVision.new()
	d._secs = secs
	d._bad = bad
	node.add_child(d)
	Sfx.play("chip_pain", -5.0)
	return d


func _init() -> void:
	layer = 30
	var r := ColorRect.new()
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mat = CineKit.shader_mat(CODE)
	r.material = _mat
	add_child(r)


func _process(delta: float) -> void:
	_t += delta
	var u := _t / _secs
	if u >= 1.0:
		queue_free()
		return
	# Sharp in, a slow swim while it lasts, and a gentle way out.
	var k := smoothstep(0.0, 0.08, u) * (1.0 - smoothstep(0.45, 1.0, u)) * _bad
	_mat.set_shader_parameter("k", k * (0.85 + 0.15 * sin(_t * 2.3)))
	_mat.set_shader_parameter("off", Vector2(0.034, 0.0).rotated(0.16 + 0.12 * sin(_t * 1.1)))
