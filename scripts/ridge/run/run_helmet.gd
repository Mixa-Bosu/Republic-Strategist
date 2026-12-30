class_name RunHelmet
extends CanvasLayer
## Rook takes his helmet off, or puts it on, while you look out of it: his own
## two hands and the helmet (CineHelmet) over whatever you see at the time. The
## picture is only dark for the moment his face is in it.
##
##   var h := RunHelmet.for_man("rook")      add it once: it stands ready
##   h.plays(false, then)                    off; true: on. then: called when it's done
##   h.stops()                               not at it any more, wherever he was

const SHUTS := 0.16              ## seconds until it is dark, before it comes off
const OPENS := 0.45              ## and until one sees again, once it is on
const MUD := Vector4(0.6, 0.5, 0.45, 0.24)       ## what he has crawled through (TrooperMud.wear)
const MUD_ON_IT := Vector4(0.46, 0.0, 0.62, 0.0)    ## and on the helmet: caked round its rim, spatters further up

var _shots := {}                 # on or off -> CineShot
var _views := {}                 # and the SubViewport it stands in
var _show: TextureRect
var _black: ColorRect
var _on := false
var _t := -1.0
var _then := Callable()
var _clean := 3                  # frames until his armour is as it will be drawn, and gets its mud
var _rests := 6                  # and until both shots have been drawn, and wait


## by_day: he does it out in the open, a strong lamp on his face.
static func for_man(who: String, by_day := false) -> RunHelmet:
	var h := RunHelmet.new()
	h.layer = 30
	h._show = TextureRect.new()
	h._show.set_anchors_preset(Control.PRESET_FULL_RECT)
	h._show.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h._show.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	h.add_child(h._show)
	h._black = ColorRect.new()
	h._black.set_anchors_preset(Control.PRESET_FULL_RECT)
	h._black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h._black.color = Color(0, 0, 0, 0)
	h.add_child(h._black)
	for on: bool in [false, true]:
		var v := SubViewport.new()
		v.own_world_3d = true
		v.transparent_bg = true
		v.render_target_update_mode = SubViewport.UPDATE_DISABLED
		v.size = Vector2i(1280, 720)
		h.add_child(v)
		var o := {"who": {"look": RidgeMen.look(who)}}
		var s: CineShot = CineHelmet.on(o) if on else CineHelmet.off(o)
		s.env.background_mode = Environment.BG_CLEAR_COLOR
		v.add_child(s)
		if by_day:
			h._lamp_on(s)
		else:
			h._lit(s, on)
		h._shots[on] = s
		h._views[on] = v
	h.visible = false
	return h


## By the lamps of the room as it comes off; by the day at the door as he puts it on.
func _lit(s: CineShot, on: bool) -> void:
	s.env.ambient_light_color = Color("8f969c") if on else Color("8a6f52")
	s.env.ambient_light_energy = 0.42
	s.sun.light_color = Color("c9d3da") if on else Color("ffca92")
	s.sun.light_energy = 0.62 if on else 0.75
	s.sun.rotation_degrees = Vector3(-30.0, 190.0 if on else 140.0, 0.0)
	s.fill.light_color = Color("ffca92") if on else Color("9fb0bf")
	s.fill.light_energy = 0.12


## The cold lamp ahead of him, a little to his right and higher than he is, and
## the grey sky behind him for what the lamp doesn't get to.
func _lamp_on(s: CineShot) -> void:
	s.env.ambient_light_color = Color("8f98a2")
	s.env.ambient_light_energy = 0.42
	s.sun.light_color = Color("e8eefc")
	s.sun.light_energy = 1.7
	s.sun.rotation_degrees = Vector3(-16.0, -19.0, 0.0)
	# (its inside stays dark: the lamp is on the other side of it)
	s.sun.shadow_enabled = true
	s.sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	s.sun.directional_shadow_max_distance = 3.0
	s.sun.shadow_bias = 0.02
	s.fill.light_color = Color("a8b2bc")
	s.fill.light_energy = 0.34
	s.fill.rotation_degrees = Vector3(-55.0, 160.0, 0.0)


## Mud on his sleeves and on the helmet, and both shots drawn once where nobody
## sees it: the first time would stutter.
func _in_mud() -> void:
	for on: bool in _shots:
		var s: CineShot = _shots[on]
		for r: Node in s.get_children():
			if r is TrooperRig:
				TrooperMud.wear(r as TrooperRig, MUD, 0.8)
			elif r is CineHelmet.Hold and (r as CineHelmet.Hold).hat != null:
				_muddy((r as CineHelmet.Hold).hat)
		if _t < 0.0:
			s.frame(CineHelmet.LENGTH * 0.4, 0.0)
			(_views[on] as SubViewport).size = _whole()
			(_views[on] as SubViewport).render_target_update_mode = SubViewport.UPDATE_ONCE


## As big as the picture is.
func _whole() -> Vector2i:
	return Vector2i(get_viewport().get_visible_rect().size)


## Nobody moves in a shot that isn't shown.
func _sleeps(on: bool) -> void:
	(_views[on] as SubViewport).render_target_update_mode = SubViewport.UPDATE_DISABLED
	(_shots[on] as CineShot).process_mode = Node.PROCESS_MODE_DISABLED


## hat: a loose helmet (TrooperRig.take_off), its own parts first in it. Its rim is at 0.
static func _muddy(hat: Node3D) -> void:
	for mi: MeshInstance3D in hat.get_child(0).get_children():
		mi.mesh = TrooperMud.at_rest(mi.mesh as ArrayMesh, hat.global_transform.affine_inverse() * mi.global_transform)
		for i in mi.mesh.get_surface_count():
			var m := mi.get_active_material(i).duplicate() as Material
			m.next_pass = TrooperMud.paint()
			mi.set_surface_override_material(i, m)
		mi.set_instance_shader_parameter("mud", MUD_ON_IT)
		mi.set_instance_shader_parameter("own", Vector2(0.37, 0.8))


func busy() -> bool:
	return _t >= 0.0


func plays(on: bool, then := Callable()) -> void:
	_on = on
	_then = then
	_t = 0.0
	visible = true
	var v: SubViewport = _views[on]
	if v.size != _whole():
		v.size = _whole()
	v.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	(_shots[on] as CineShot).process_mode = Node.PROCESS_MODE_INHERIT
	_show.texture = v.get_texture()
	Sfx.play("helmet_on", -7.0, 0.03, 1.0, CineHelmet.SEALS if on else SHUTS + 0.05)
	_step(0.0)


## At once, and nobody hears that it's done.
func stops() -> void:
	_t = -1.0
	_then = Callable()
	visible = false
	if _rests <= 0:
		_sleeps(false)
		_sleeps(true)


## Not over the pause menu.
func _notification(what: int) -> void:
	if what == NOTIFICATION_DISABLED or what == NOTIFICATION_PAUSED:
		visible = false
	elif what == NOTIFICATION_ENABLED or what == NOTIFICATION_UNPAUSED:
		visible = _t >= 0.0


func _process(delta: float) -> void:
	if _rests > 0:
		_rests -= 1
		if _rests == 0:
			for on: bool in _shots:
				if _t < 0.0 or on != _on:
					_sleeps(on)
	if _clean > 0:
		_clean -= 1
		if _clean == 0:
			_in_mud()
	if _t >= 0.0:
		_step(delta)


func _step(delta: float) -> void:
	_t += delta
	var s: CineShot = _shots[_on]
	var at := _t if _on else _t - SHUTS
	var long := CineHelmet.LENGTH
	s.frame(clampf(at, 0.0, long), delta)
	if _on:
		_black.color.a = s.dark if at < long else 1.0 - smoothstep(0.0, OPENS, at - long)
		# (his hands aren't in the picture yet, and on the first frames they still are where he had them last)
		_show.visible = at > 0.08 and at < long
	else:
		_black.color.a = smoothstep(0.0, 1.0, _t / SHUTS) if at < 0.0 else s.dark
		_show.visible = at >= 0.0
	if at < long + (OPENS if _on else 0.0):
		return
	_t = -1.0
	visible = false
	_sleeps(_on)
	if _then.is_valid():
		_then.call()
