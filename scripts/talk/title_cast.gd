class_name TitleCast
extends Control
## The main menu's rotating character shot (Casper, round 14: "like XCOM's
## saves menu"). One story clone at a time, head and shoulders, half in the
## dark: a hard warm key from one side, a cold rim from behind, almost no
## ambient. Every few seconds the shot fades to the next clone.

const HOLD := 8.0        # seconds on each clone
const FADE := 1.1
const FADE_SHADER := """
shader_type canvas_item;
void fragment() {
	vec4 c = texture(TEXTURE, UV);
	c.a *= smoothstep(0.0, 0.45, UV.x) * (1.0 - smoothstep(0.8, 1.0, UV.y));
	COLOR = c;
}
"""

var _vp: SubViewport
var _view: SubViewportContainer
var _rig: TrooperRig
var _cam: Camera3D
var _name: Label
var _role: Label
var _order: Array = []
var _at := -1
var _t := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_view = SubViewportContainer.new()
	_view.stretch = true
	_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UITheme.fill(_view)
	add_child(_view)
	_vp = SubViewport.new()
	_vp.own_world_3d = true
	_vp.transparent_bg = true
	_vp.msaa_3d = Viewport.MSAA_2X
	_view.add_child(_vp)
	_stage()

	# Fade the left and bottom edges out so the clone melts into the stars.
	var mat := ShaderMaterial.new()
	mat.shader = Shader.new()
	mat.shader.code = FADE_SHADER
	_view.material = mat

	var cap := VBoxContainer.new()
	cap.anchor_left = 1.0
	cap.anchor_right = 1.0
	cap.anchor_top = 1.0
	cap.anchor_bottom = 1.0
	cap.offset_left = -520
	cap.offset_right = -40
	cap.offset_top = -190
	cap.offset_bottom = -120
	cap.alignment = BoxContainer.ALIGNMENT_END
	cap.add_theme_constant_override("separation", 0)
	add_child(cap)
	_name = UITheme.label("", 22, UITheme.ORANGE)
	_name.add_theme_font_override("font", UITheme.kfont())
	_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	cap.add_child(_name)
	_role = UITheme.label("", 13, UITheme.MUTED)
	_role.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	cap.add_child(_role)
	for l in [_name, _role]:
		l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
		l.add_theme_constant_override("outline_size", 6)
	_next()


func _stage() -> void:
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_CLEAR_COLOR
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.25, 0.32, 0.5)
	e.ambient_light_energy = 0.12
	env.environment = e
	_vp.add_child(env)
	# Hard warm key from screen-left: lights one side of the helmet only.
	var key := SpotLight3D.new()
	key.position = Vector3(-1.9, 1.85, 0.35)
	key.look_at_from_position(key.position, Vector3(0, 1.5, 0), Vector3.UP)
	key.light_color = Color(1.0, 0.62, 0.3)
	key.light_energy = 5.0
	key.spot_range = 5.0
	key.spot_angle = 20.0
	key.spot_angle_attenuation = 0.6
	_vp.add_child(key)
	# Cold rim from behind on the other side, to cut the dark half out of the black.
	var rim := OmniLight3D.new()
	rim.position = Vector3(0.9, 1.9, -0.9)
	rim.light_color = Color(0.35, 0.6, 1.0)
	rim.light_energy = 1.4
	rim.omni_range = 2.4
	_vp.add_child(rim)
	_cam = Camera3D.new()
	_cam.fov = 30
	_vp.add_child(_cam)


## Story clones who are still alive (the fallen drop out of the rotation).
func _who() -> Array:
	var out := []
	for id in ["minks", "rook", "hunker", "tessek", "pike", "sully", "torque", "vale", "chime"]:
		if not Game.cast_dead(id):
			out.append(id)
	return out


func _next() -> void:
	_order = _who()
	if _order.is_empty():
		return
	_at = (_at + 1) % _order.size()
	var id: String = _order[_at]
	var info := Cast.info(id)
	if _rig:
		_rig.queue_free()
	var look := String(info.get("look", ""))
	_rig = TrooperRig.create(1.8, Color.WHITE, look, false)
	_rig.rotation_degrees.y = 28
	if id == "rook":
		_rig.pose = "crossed"
	elif id == "minks":
		_rig.pose = "behind"
	_vp.add_child(_rig)
	_name.text = String(info.name).to_upper()
	_role.text = String(info.role).to_upper() if String(info.role).contains("Company") \
		else "%s  ·  %s" % [String(info.role).to_upper(), Cast.COMPANY.to_upper()]
	_t = 0.0


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_t += delta
	# A slow push-in over each hold, like a cinematic.
	var k := clampf(_t / HOLD, 0.0, 1.0)
	_cam.look_at_from_position(Vector3(-0.1 + 0.03 * k, 1.58, 1.75 - 0.15 * k), Vector3(-0.16, 1.48, 0), Vector3.UP)
	if _t < FADE:
		modulate.a = _t / FADE
	elif _t > HOLD - FADE:
		modulate.a = clampf((HOLD - _t) / FADE, 0.0, 1.0)
	if _t >= HOLD:
		_next()
