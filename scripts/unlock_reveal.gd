class_name UnlockReveal
extends Control
## Something you've found, turning in the middle of your screen (Casper, Dec
## 23: "have the model spin around on your screen in the middle and show a
## little like 'item unlocked' or something, kinda like those gatcha games").
## The ship goes dark, a dark shape comes up out of the projector spinning
## faster and faster, and with a flash it's him. Works for anything in Finds.
##
## open([[find, kit], ...], done): one after the other. E or the button goes
## on, a click hurries the build-up along, dragging turns him.

signal closed

const RISE := 1.65           # seconds from the dark to the flash
const GUARD := 450           # ms before a key counts (E is what picked it up)
const FRONT := 0.26          # he ends up nearly facing you

var _list := []
var _done := Callable()
var _id := ""
var _kit := ""
var _at := 0
var _t := 0.0                # seconds into this one
var _lit := false            # the flash has been
var _spin := 0.0
var _speed := 0.0
var _drag := false
var _back: ColorRect
var _sh: ShaderMaterial
var _box: SubViewportContainer
var _view: SubViewport
var _cam: Camera3D
var _rig: TrooperRig
var _rim: OmniLight3D
var _beam: MeshInstance3D
var _beam_mat: ShaderMaterial
var _burst: CPUParticles3D
var _motes: CPUParticles3D
var _rings: Array[MeshInstance3D] = []
var _shape: ShaderMaterial    # what he looks like before the flash
var _white: StandardMaterial3D
var _meshes: Array = []
var _words: Control
var _tw: Tween


const SHAPE := "shader_type spatial;
render_mode unshaded, cull_back;
uniform vec4 tint : source_color;
uniform float k = 0.0;
void fragment() {
	float edge = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.6);
	float line = 0.82 + 0.18 * step(0.5, fract(FRAGCOORD.y / 5.0));
	vec3 blue = vec3(0.35, 0.75, 1.0);
	ALBEDO = vec3(0.006, 0.035, 0.065) * (1.0 + 2.0 * k) + mix(blue, tint.rgb, 0.7 * k) * edge * line * (1.3 + 1.6 * k);
}"
const BEAM := "shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform vec4 tint : source_color;
uniform float k = 0.0;
void fragment() {
	float up = 1.0 - UV.y;
	float side = pow(abs(dot(NORMAL, VIEW)), 1.6);
	ALBEDO = tint.rgb;
	ALPHA = clamp(pow(1.0 - up, 1.8) * side * k * 0.75, 0.0, 1.0);
}"


func _init() -> void:
	UITheme.fill(self)
	mouse_filter = Control.MOUSE_FILTER_STOP
	hide()
	_back = ColorRect.new()
	_back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UITheme.fill(_back)
	_sh = ShaderMaterial.new()
	_sh.shader = preload("res://scripts/unlock_back.gdshader")
	_back.material = _sh
	add_child(_back)
	_box = SubViewportContainer.new()
	_box.stretch = true
	_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UITheme.fill(_box)
	add_child(_box)
	_view = SubViewport.new()
	_view.own_world_3d = true
	_view.transparent_bg = true
	_view.msaa_3d = Viewport.MSAA_4X
	_view.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	_box.add_child(_view)
	_stage()
	_words = Control.new()
	_words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UITheme.fill(_words)
	add_child(_words)


func _stage() -> void:
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_CLEAR_COLOR
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.5, 0.6, 0.78)
	e.ambient_light_energy = 0.62
	env.environment = e
	_view.add_child(env)
	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-32, 28, 0)
	key.light_color = Color(1.0, 0.97, 0.93)
	key.light_energy = 1.15
	_view.add_child(key)
	for s in [[Vector3(-1.3, 1.9, -1.2), Color(0.4, 0.7, 1.0), 4.0], [Vector3(1.3, 1.5, -1.1), Color.WHITE, 3.2]]:
		var l := OmniLight3D.new()
		l.position = s[0]
		l.light_color = s[1]
		l.light_energy = s[2]
		l.omni_range = 4.0
		_view.add_child(l)
		_rim = l                  # (the second one is in his own colour)
	# The projector under him, and the light that comes out of it.
	for r in [0.42, 0.58, 0.8]:
		var ring := MeshInstance3D.new()
		var tor := TorusMesh.new()
		tor.inner_radius = r - 0.007
		tor.outer_radius = r + 0.007
		tor.rings = 72
		ring.mesh = tor
		ring.material_override = Models.glow(Color(0.5, 0.84, 1.0), 0.75)
		_view.add_child(ring)
		_rings.append(ring)
	_beam = MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.74
	cm.bottom_radius = 0.58
	cm.height = 2.5
	cm.cap_top = false
	cm.cap_bottom = false
	cm.radial_segments = 48
	_beam.mesh = cm
	_beam.position.y = 1.25
	_beam_mat = ShaderMaterial.new()
	_beam_mat.shader = Shader.new()
	_beam_mat.shader.code = BEAM
	_beam.material_override = _beam_mat
	_view.add_child(_beam)
	_motes = _sparks(46, 3.2, 0.035)
	_motes.position.y = 0.05
	_motes.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	_motes.emission_ring_axis = Vector3.UP
	_motes.emission_ring_radius = 0.95
	_motes.emission_ring_inner_radius = 0.35
	_motes.emission_ring_height = 0.1
	_motes.direction = Vector3.UP
	_motes.spread = 6.0
	_motes.gravity = Vector3.ZERO
	_motes.initial_velocity_min = 0.3
	_motes.initial_velocity_max = 0.85
	_burst = _sparks(90, 1.5, 0.07)
	_burst.one_shot = true
	_burst.explosiveness = 0.98
	_burst.position.y = 1.0
	_burst.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	_burst.emission_sphere_radius = 0.35
	_burst.direction = Vector3.UP
	_burst.spread = 180.0
	_burst.gravity = Vector3(0, -0.9, 0)
	_burst.initial_velocity_min = 1.2
	_burst.initial_velocity_max = 3.6
	_burst.damping_min = 1.6
	_burst.damping_max = 2.6
	_cam = Camera3D.new()
	_cam.fov = 30
	_view.add_child(_cam)
	# (his boots and the rings clear of the name under them, his fin clear of
	# the line over him)
	_cam.position = Vector3(0, 1.1, 6.0)
	_cam.rotation_degrees.x = -4.6
	_shape = ShaderMaterial.new()
	_shape.shader = Shader.new()
	_shape.shader.code = SHAPE
	_white = StandardMaterial3D.new()
	_white.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_white.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA


func _sparks(n: int, life: float, big: float) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.amount = n
	p.lifetime = life
	p.emitting = false
	var q := QuadMesh.new()
	q.size = Vector2.ONE * big * 2.4
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.billboard_keep_scale = true
	m.vertex_color_use_as_albedo = true
	m.albedo_texture = FindProp.star()
	q.material = m
	p.mesh = q
	var small := Curve.new()
	small.add_point(Vector2(0, 0.0))
	small.add_point(Vector2(0.15, 1.0))
	small.add_point(Vector2(1, 0.0))
	p.scale_amount_curve = small
	p.scale_amount_min = 0.35
	_view.add_child(p)
	return p


## list: Finds.waiting(). done is called once the last one is put away.
func open(list: Array, done := Callable()) -> void:
	_list = list.duplicate()
	_done = done
	show()
	move_to_front()
	_sh.set_shader_parameter("dark", 0.0)
	create_tween().tween_method(func(v: float): _sh.set_shader_parameter("dark", v), 0.0, 1.0, 0.35)
	_next()


func _next() -> void:
	if _list.is_empty():
		_shut()
		return
	var e: Array = _list.pop_front()
	_id = e[0]
	_kit = e[1]
	_at = Time.get_ticks_msec()
	_t = 0.0
	_lit = false
	_spin = PI
	_speed = 1.5
	_words.modulate.a = 1.0
	for c in _words.get_children():
		_words.remove_child(c)
		c.queue_free()
	var tint := Color(String(Finds.LIST[_id].tint))
	_sh.set_shader_parameter("tint", tint)
	_sh.set_shader_parameter("ring", 0.0)
	_sh.set_shader_parameter("flash", 0.0)
	_shape.set_shader_parameter("tint", tint)
	_beam_mat.set_shader_parameter("tint", Color(0.45, 0.8, 1.0))
	_rim.light_color = tint
	_burst.color = tint.lerp(Color.WHITE, 0.45)
	_motes.color = Color(0.7, 0.92, 1.0)
	if _rig != null:
		_rig.queue_free()
	_rig = TrooperRig.create(1.8, Color.WHITE, Finds.look(_kit), false)
	_rig.anim_set = "hub"
	_rig.anim = "unarmed_idle"
	_view.add_child(_rig)
	_meshes = _rig.find_children("*", "MeshInstance3D", true, false)
	for m: MeshInstance3D in _meshes:
		m.material_override = _shape
	_motes.emitting = true
	Sfx.play("reveal_rise")
	_place()


func _shut() -> void:
	_motes.emitting = false
	var tw := create_tween()
	tw.tween_property(self, "modulate:a", 0.0, 0.25)
	tw.tween_callback(func():
		hide()
		modulate.a = 1.0
		if _rig != null:
			_rig.queue_free()
			_rig = null
		_meshes = []
		var f := _done
		_done = Callable()
		closed.emit()
		if f.is_valid():
			f.call())


func _process(delta: float) -> void:
	if not visible or _rig == null:
		return
	_t += delta
	var k := clampf(_t / RISE, 0.0, 1.0)
	if not _lit:
		_speed = lerpf(1.5, 15.0, k * k)
		if _t >= RISE:
			_flash()
	else:
		# Fast at first, then a slow turn for as long as you look.
		_speed = 0.62 + 13.0 * exp(-(_t - RISE) * 2.3)
	if not _drag:
		_spin += _speed * delta
	_sh.set_shader_parameter("turn", _t)
	_sh.set_shader_parameter("aspect", size.x / maxf(size.y, 1.0))
	_place()


func _place() -> void:
	var k := clampf(_t / RISE, 0.0, 1.0)
	var up := 1.0 - pow(1.0 - minf(1.0, k * 1.6), 3.0)
	_rig.rotation.y = _spin
	_rig.position.y = lerpf(-0.5, 0.0, up) if not _lit else 0.0
	_rig.scale = Vector3.ONE * lerpf(0.86, 1.0, up)
	_shape.set_shader_parameter("k", k)
	_beam_mat.set_shader_parameter("k", lerpf(0.25, 1.5, k * k) if not _lit else lerpf(1.6, 0.42, clampf((_t - RISE) / 1.2, 0.0, 1.0)))
	_sh.set_shader_parameter("beams", 0.35 * k * k if not _lit else 1.0)
	for i in _rings.size():
		_rings[i].rotation.y += 0.01
		_rings[i].position.y = 0.012 + 0.05 * sin(_t * 2.0 + i * 1.3) * (1.0 - 0.4 * k) * float(i)


## There he is.
func _flash() -> void:
	_lit = true
	_t = maxf(_t, RISE)
	# (turned so that he's facing you just as he slows down)
	var due := 1.9
	_spin = FRONT - (0.62 * due + 13.0 / 2.3 * (1.0 - exp(-due * 2.3)))
	_white.albedo_color = Color(1, 1, 1, 1)
	for m: MeshInstance3D in _meshes:
		if is_instance_valid(m):
			m.material_override = null
			m.material_overlay = _white
	_burst.restart()
	_burst.emitting = true
	Sfx.play("reveal_hit")
	if _tw != null and _tw.is_valid():
		_tw.kill()
	_tw = create_tween().set_parallel()
	_tw.tween_property(_white, "albedo_color:a", 0.0, 0.6).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	_tw.tween_method(func(v: float): _sh.set_shader_parameter("flash", v), 0.8, 0.0, 0.7).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	_tw.tween_method(func(v: float): _sh.set_shader_parameter("ring", v), 0.02, 1.0, 1.1).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	_tw.chain().tween_callback(func():
		for m in _meshes:
			if is_instance_valid(m):
				m.material_overlay = null)
	Finds.seen(_id, _kit)
	_write()


# ================================================================ the words

func _write() -> void:
	var info: Dictionary = Finds.LIST[_id]
	var tint := Color(String(info.tint)).lerp(Color.WHITE, 0.25)
	# Over him: what just happened.
	var top := PanelContainer.new()
	top.add_theme_stylebox_override("panel", UITheme.frame(Color(UITheme.PANEL, 0.7), tint, 9))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 9)
	top.add_child(row)
	row.add_child(UITheme.line_icon("star", 22, tint))
	row.add_child(UITheme.title("Item unlocked" if Finds.open(_kit) else "Item found", 24))
	_put(top, 0.0, 22.0)
	# Under him: what it is.
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 0)
	col.alignment = BoxContainer.ALIGNMENT_END
	col.anchor_top = 1.0
	col.anchor_bottom = 1.0
	col.anchor_right = 1.0
	col.grow_vertical = Control.GROW_DIRECTION_BEGIN
	col.offset_bottom = -26.0
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_words.add_child(col)
	var nm := UITheme.title(String(info.name), 58)
	nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nm.add_theme_color_override("font_shadow_color", Color(0, 0.03, 0.07, 0.8))
	nm.add_theme_constant_override("shadow_offset_y", 2)
	nm.add_theme_constant_override("shadow_outline_size", 10)
	col.add_child(nm)
	var full := UITheme.label(String(info.full), 21, UITheme.MUTED)
	full.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(full)
	var chips := HBoxContainer.new()
	chips.alignment = BoxContainer.ALIGNMENT_CENTER
	chips.add_theme_constant_override("separation", 10)
	chips.custom_minimum_size.y = 56
	for k in info.kits:
		chips.add_child(_chip(String(k[0]), String(k[1]), tint))
	col.add_child(chips)
	for n in [[nm, 0.12], [full, 0.3], [chips, 0.45]]:
		_fade(n[0], n[1])
	# In the corners: whose design it is, and on you go.
	if info.has("art"):
		var by := UITheme.label("Concept art: %s" % info.art, 16, UITheme.MUTED)
		by.anchor_top = 1.0
		by.anchor_bottom = 1.0
		by.offset_left = 28
		by.offset_top = -52
		by.offset_bottom = -26
		_words.add_child(by)
		_fade(by, 0.7)
	var go := UITheme.key_button("E", "Continue" if _list.is_empty() else "Next", _on)
	go.anchor_left = 1.0
	go.anchor_right = 1.0
	go.anchor_top = 1.0
	go.anchor_bottom = 1.0
	go.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	go.grow_vertical = Control.GROW_DIRECTION_BEGIN
	go.offset_right = -28
	go.offset_bottom = -24
	_words.add_child(go)
	_fade(go, 0.9)


## One of the skins in it: yours, or what it waits for.
func _chip(kit: String, what: String, tint: Color) -> PanelContainer:
	var yours := Finds.open(kit)
	var now := kit == _kit
	var p := PanelContainer.new()
	var sb := UITheme.box(Color(UITheme.BLUE_DEEP, 0.75 if now else 0.35), tint if now else Color(UITheme.BLUE, 0.45), 11, 8)
	sb.set_border_width_all(2)
	sb.content_margin_left = 13
	sb.content_margin_right = 14
	p.add_theme_stylebox_override("panel", sb)
	p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 7)
	p.add_child(row)
	row.add_child(UITheme.line_icon("check" if yours else "lock", 17, UITheme.TEXT if yours else UITheme.MUTED))
	var needs := " or ".join(Finds.classes(kit).map(func(c): return String(Classes.info(c).name)))
	var wait := "Needs: %s class" % needs if what == needs else "%s: learn %s" % [what, needs]
	row.add_child(UITheme.label(what if yours else wait, 17, UITheme.TEXT if yours else UITheme.MUTED))
	return p


func _put(c: Control, wait: float, y: float) -> void:
	c.anchor_left = 0.5
	c.anchor_right = 0.5
	c.grow_horizontal = Control.GROW_DIRECTION_BOTH
	c.offset_top = y - 22.0
	_words.add_child(c)
	_fade(c, wait)
	c.create_tween().tween_property(c, "offset_top", y, 0.4).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func _fade(c: CanvasItem, wait: float) -> void:
	c.modulate.a = 0.0
	c.create_tween().tween_property(c, "modulate:a", 1.0, 0.35).set_delay(wait)


# ================================================================ going on

func _on() -> void:
	if not visible or Time.get_ticks_msec() - _at < GUARD:
		return
	if not _lit:
		_t = RISE              # (you've seen it coming)
		return
	if _t - RISE < 0.45 or modulate.a < 1.0:
		return
	_next()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_drag = event.pressed and _lit
		if not event.pressed and not _lit:
			_on()
	elif event is InputEventMouseMotion and _drag:
		_spin += event.relative.x * 0.012


func _input(event: InputEvent) -> void:
	if not is_visible_in_tree() or not event is InputEventKey or not event.pressed:
		return
	if event.keycode >= KEY_F1 and event.keycode <= KEY_F12:
		return
	get_viewport().set_input_as_handled()
	if not event.echo and event.keycode in [KEY_E, KEY_SPACE, KEY_ENTER, KEY_KP_ENTER, KEY_ESCAPE]:
		_on()
