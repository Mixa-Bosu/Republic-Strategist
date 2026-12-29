class_name TeamStage
extends Control
## A detachment on the projector (the detachment terminal in the hangar): its men
## standing in formation as holograms, the leader out in front, each with his
## name at his feet. Click one to pick him.

signal picked(t: Dictionary)          ## {} = the empty deck between them

const HOLO := "
shader_type canvas_item;
render_mode blend_add;
uniform float jolt = 0.0;             // 1 as somebody steps on or off
// Light on the air: blue with scanlines, and a little of their own paint.
void fragment() {
	float t = floor(TIME * 13.0);
	float row = floor(UV.y * 46.0);
	float slip = (fract(sin(row * 12.9898 + t * 4.1) * 43758.5453) - 0.5) * 0.05 * jolt;
	vec3 c = texture(TEXTURE, UV + vec2(slip, 0.0)).rgb;
	float light = dot(c, vec3(0.3, 0.5, 0.2));
	float lines = 0.86 + 0.14 * sin(UV.y * 900.0 - TIME * 5.0);
	vec3 blue = mix(vec3(0.02, 0.15, 0.32), vec3(0.74, 0.95, 1.0), smoothstep(0.03, 0.72, light)) * smoothstep(0.004, 0.05, light);
	COLOR = vec4(mix(blue, c * 1.25, 0.34) * lines * (1.0 + jolt * 0.35), 1.0);
}
"
const APART := 0.98                   ## metres between two men of a row
const DEEP := 1.1                    ## ... and between two rows
const MOST := 14                      ## how many are shown
const FOV := 27.0
const DOWN := 0.27                    ## how far the camera looks down on them (radians)
## The ways they stand with a rifle, so they don't all stand alike: [set, clip].
const WAYS := [["loco", ""], ["hub", "rifle_idle"], ["hub", "gest/idle_rifle"]]
const WAYS_OTHER := [["loco", ""], ["hub", "rifle_idle"], ["hub", "unarmed_idle"]]      ## (with anything but a DC-15S)

var led := true                       ## the first man leads (not in the reserves)
var apart := APART                    ## metres between two men of a row, if they need more room
var chosen := {}                      ## the man you picked
var more := 0                         ## men who didn't fit on the projector
var stay_aboard := []                 ## men of it there's no room for in a fight

var _vp: SubViewport
var _view: TextureRect
var _mat: ShaderMaterial
var _tags: Control
var _cam: Camera3D
var _men: Array = []                  ## [{t, look, rig, to}] in their order, leader first
var _coming: Array = []               ## men still to be built, one a frame
var _over := {}
var _jolt := 0.0
var _d := 6.0
var _look_y := 0.9
var _icons := {}                      ## held here, or they're gone before they're painted


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	_view = TextureRect.new()
	_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_view.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	UITheme.fill(_view)
	_mat = ShaderMaterial.new()       # (dressed before it goes on, or it never shows)
	_mat.shader = Shader.new()
	_mat.shader.code = HOLO
	_view.material = _mat
	add_child(_view)
	_tags = Control.new()
	_tags.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UITheme.fill(_tags)
	_tags.draw.connect(_draw_tags)
	add_child(_tags)
	_vp = SubViewport.new()
	_vp.own_world_3d = true
	_vp.msaa_3d = Viewport.MSAA_2X
	_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_vp)
	_view.texture = _vp.get_texture()
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color.BLACK
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.5, 0.6, 0.75)
	e.ambient_light_energy = 0.55
	env.environment = e
	_vp.add_child(env)
	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-32, 28, 0)
	key.light_energy = 1.15
	_vp.add_child(key)
	var rim := DirectionalLight3D.new()
	rim.rotation_degrees = Vector3(-25, 200, 0)
	rim.light_color = Color(0.5, 0.75, 1.0)
	rim.light_energy = 0.9
	_vp.add_child(rim)
	_cam = Camera3D.new()
	_cam.fov = FOV
	_vp.add_child(_cam)
	resized.connect(_measure)
	_measure()


func _measure() -> void:
	var k := clampf(get_window().size.y / 720.0, 1.0, 2.0) if is_inside_tree() else 1.0
	_vp.size = Vector2i((size * k).max(Vector2(64, 64)))


func wake(on: bool) -> void:
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS if on else SubViewport.UPDATE_DISABLED
	if not on:
		show_men([])


## Who stands there, in their order (the leader first if they have one).
## stay: who of them waits aboard in a fight (TeamSize).
func show_men(list: Array, has_leader := true, stay := []) -> void:
	led = has_leader
	stay_aboard = stay
	more = maxi(0, list.size() - MOST)
	var was := _men.map(func(m): return m.t)
	var next := []
	for t in list.slice(0, MOST):
		var look := TrooperRig.look_for(t)
		var at: int = _men.find_custom(func(m): return is_same(m.t, t) and m.look == look)
		next.append(_men[at] if at >= 0 else {"t": t, "look": look, "rig": null, "to": Vector3.ZERO})
	for m in _men:
		if m.rig != null and not next.any(func(n): return is_same(n, m)):
			m.rig.queue_free()
	_men = next
	_coming = _men.filter(func(m): return m.rig == null)
	var spots := formation(_men.size(), led, apart)
	var half := tan(deg_to_rad(FOV * 0.5))
	var across := half * size.x / maxf(1.0, size.y)
	_d = 1.42 / half
	for i in _men.size():
		_men[i].to = spots[i]
		_d = maxf(_d, (absf(spots[i].x) + 0.62) / across + spots[i].z)
	_look_y = 0.98
	if not list.is_empty() and was.size() + _men.size() > 0 and str(was.map(func(t): return t.get("uid", 0))) != str(_men.map(func(m): return m.t.get("uid", 0))):
		_jolt = 1.0
	if not chosen.is_empty() and not _men.any(func(m): return is_same(m.t, chosen)):
		chosen = {}
	_tags.queue_redraw()


## Where n men stand: the leader in front, then rows of four and five, each
## in the gaps of the one before it.
static func formation(n: int, lead: bool, gap := APART) -> Array:
	var out := []
	var row := 0
	if lead and n > 0:
		out.append(Vector3(0, 0, 0.35))
	while out.size() < n:
		var most := 4 if row % 2 == 0 else 5
		var here := mini(most, n - out.size())
		# (a short row still stands in the gaps)
		var from: Array = [-0.5, 0.5, -1.5, 1.5] if most == 4 else [-1.0, 1.0, -2.0, 2.0, 0.0]      # (nobody hides behind the leader if he can help it)
		if not lead and n <= most:
			from = range(here).map(func(i): return i - (here - 1) * 0.5)
		elif lead and n == 4:
			from = [-1.05, 0.5, 1.45]      # (three behind him, as wide on the one side as on the other)
		for i in here:
			out.append(Vector3(float(from[i]) * gap, 0, -DEEP * (row + (0.55 if lead else 0.0))))
		row += 1
	return out


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	if not _coming.is_empty():
		var m: Dictionary = _coming.pop_front()
		var rig := TrooperRig.create(1.8, Color.WHITE, String(m.look), true)
		var way: Array = (WAYS if rig.gun == "" else WAYS_OTHER)[int(m.t.get("uid", 0)) % WAYS.size()]
		rig.anim_set = way[0]
		if way[1] != "":
			rig.anim = way[1]
		rig.position = m.to
		rig.rotation.y = -(m.to as Vector3).x * 0.05
		_vp.add_child(rig)
		m.rig = rig
		_jolt = maxf(_jolt, 0.6)
	for m in _men:
		if m.rig != null:
			m.rig.position = (m.rig.position as Vector3).lerp(m.to, 1.0 - exp(-delta * 7.0))
	_jolt = maxf(0.0, _jolt - delta * 2.6)
	_mat.set_shader_parameter("jolt", _jolt)
	var want := Vector3(0, _look_y + _d * sin(DOWN), _d * cos(DOWN))
	_cam.position = want if _cam.position == Vector3.ZERO else _cam.position.lerp(want, 1.0 - exp(-delta * 6.0))
	_cam.look_at(Vector3(0, _look_y, 0))
	var here := _man_at(get_local_mouse_position()) if Rect2(Vector2.ZERO, size).has_point(get_local_mouse_position()) else {}
	if not is_same(here, _over):
		_over = here
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if not here.is_empty() else Control.CURSOR_ARROW
	_tags.queue_redraw()


## A point on the projector, on this control.
func _on_screen(p: Vector3) -> Vector2:
	return _cam.unproject_position(p) * size / Vector2(_vp.size)


## Everyone standing, the ones in front last.
func _standing() -> Array:
	var out := _men.filter(func(m): return m.rig != null)
	out.sort_custom(func(x, y): return x.rig.position.z < y.rig.position.z)
	return out


func _man_at(p: Vector2) -> Dictionary:
	var hit := {}
	for m in _standing():
		var feet := _on_screen(m.rig.position)
		var head := _on_screen(m.rig.position + Vector3(0, 1.85, 0))
		var tall := feet.y - head.y
		if Rect2(feet.x - tall * 0.19, head.y, tall * 0.38, tall + 30.0).has_point(p):
			hit = m.t
	return hit


## Where a man's feet are on the whole screen (for the tests).
func spot_of(t: Dictionary) -> Vector2:
	for m in _men:
		if is_same(m.t, t) and m.rig != null:
			return get_global_transform() * (_on_screen(m.rig.position + Vector3(0, 0.9, 0)))
	return Vector2.INF


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		picked.emit(_man_at(event.position))
		accept_event()


# ================================================================ names

func _icon(id: String) -> Texture2D:
	if not _icons.has(id):
		_icons[id] = UITheme.line_tex(id)
	return _icons[id]


func _draw_tags() -> void:
	var c := Vector2(size.x * 0.5, _on_screen(Vector3.ZERO).y if _cam.is_inside_tree() and _cam.position != Vector3.ZERO else size.y * 0.8)
	GlassPane.draw_disc(_tags, c, size.x * 0.44)
	var men := _standing()
	for m in men:
		if is_same(m.t, chosen):
			_ring(m.rig.position, UITheme.GOLD, 2.2)
		elif is_same(m.t, _over):
			_ring(m.rig.position, UITheme.LINE, 1.6)
	for m in men:
		_plate(m)


func _ring(at: Vector3, col: Color, w: float) -> void:
	var pts := PackedVector2Array()
	for i in 33:
		var a := TAU * i / 32.0
		pts.append(_on_screen(at + Vector3(cos(a), 0, sin(a)) * 0.42))
	_tags.draw_polyline(pts, col, w, true)


## His name at his feet: a star for the leader, his rank, and a red cross if
## he's hurt, or a plaster if he has been before.
func _plate(m: Dictionary) -> void:
	var t: Dictionary = m.t
	var lead: bool = led and is_same(m, _men[0])
	var hot: bool = is_same(t, chosen)
	var font := UITheme.font(600)
	var px := 19 if lead else 16
	var name := String(t.name)
	var room := _on_screen(m.rig.position + Vector3(apart * 1.25, 0, 0)).x - _on_screen(m.rig.position).x - 40.0
	while name.length() > 4 and font.get_string_size(name, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > maxf(room, 60.0) and not hot and not is_same(t, _over):
		name = name.left(-2).strip_edges() + "…"
	var wide := font.get_string_size(name, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	var badge: Texture2D = Ranks.icon(String(t.get("rank", "private")), 48)
	var pics := []
	if lead:
		pics.append([_icon("star"), 19.0, UITheme.TEXT])
	if badge != null:
		pics.append([badge, 21.0 if lead else 18.0, Color.WHITE])
	var hurt: bool = t.get("wounded", false)
	if hurt:
		pics.append([_icon("med"), 16.0, UITheme.ACCENT])
	elif Downed.before(t):
		pics.append([_icon("scar"), 16.0, UITheme.GOLD])
	# (He's in it, but there's no room for him in a fight.)
	var stays: bool = stay_aboard.any(func(o): return is_same(o, t))
	if stays:
		pics.append([_icon("ship"), 16.0, UITheme.MUTED])
	var all := wide
	for p in pics:
		all += float(p[1]) + 5.0
	var tall := 28.0 if lead else 24.0
	var at := _on_screen(m.rig.position) + Vector2(0, 8)
	var box := Rect2(at.x - all * 0.5 - 8.0, at.y, all + 16.0, tall)
	var sb := UITheme.box(UITheme.AMBER_DEEP if hot else Color(0.02, 0.1, 0.18, 0.86), UITheme.GOLD if hot else (UITheme.LINE if is_same(t, _over) else Color(UITheme.BLUE, 0.75)), 8, 0)
	_tags.draw_style_box(sb, box)
	var x := box.position.x + 8.0
	for p in pics:
		_tags.draw_texture_rect(p[0], Rect2(x, box.get_center().y - float(p[1]) * 0.5, p[1], p[1]), false, p[2])
		x += float(p[1]) + 5.0
	_tags.draw_string(font, Vector2(x, box.get_center().y + px * 0.34), name, HORIZONTAL_ALIGNMENT_LEFT, -1, px, UITheme.AMBER_TEXT if hot else (UITheme.ACCENT if hurt else (UITheme.MUTED if stays else UITheme.TEXT)))
