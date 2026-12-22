class_name CineStage
extends Control
## Plays 3D shots (CineShot) in a world of their own and shows the picture
## on this control. The story player uses one as a living background, and
## Cinematic plays whole sequences on one.

signal ended          ## the shot has run its length (it may keep moving)

## How finely the picture is drawn: 1 = the screen's own pixels.
static var quality := 1.0
static var msaa := Viewport.MSAA_4X

var shot: CineShot
var time := 0.0
var running := true
var _vp: SubViewport
var _rect: TextureRect
var _white: ColorRect
var _dark: ColorRect
var _say: CineSay
var _over := false
var _played := {}


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_vp = SubViewport.new()
	_vp.own_world_3d = true
	_vp.msaa_3d = msaa
	_vp.size = Vector2i(1280, 720)
	_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_vp.audio_listener_enable_3d = false
	add_child(_vp)
	_rect = TextureRect.new()
	_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_rect.stretch_mode = TextureRect.STRETCH_SCALE
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_rect.texture = _vp.get_texture()
	_rect.visible = false
	add_child(_rect)
	_say = CineSay.new()      # (under the white: a line is lost in the cloud with the picture)
	add_child(_say)
	_white = _sheet(Color(0.93, 0.95, 0.98, 0.0))
	_dark = _sheet(Color(0, 0, 0, 0))


func _sheet(c: Color) -> ColorRect:
	var r := ColorRect.new()
	r.color = c
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(r)
	return r


func _ready() -> void:
	resized.connect(_fit)
	_fit()


## The viewport follows the real pixels this control covers on screen.
func _fit() -> void:
	if size.x < 8.0 or size.y < 8.0:
		return
	var k: float = get_viewport().get_final_transform().get_scale().x if is_inside_tree() else 1.0
	var px := size * k * quality
	if px.y > 1440.0:
		px *= 1440.0 / px.y
	_vp.size = Vector2i(maxi(int(px.x), 16), maxi(int(px.y), 16))


## Start a shot (by name from CineShots, with its options). The old one goes.
func play(shot_name: String, opts := {}) -> CineShot:
	return show_shot(CineShots.make(shot_name, opts))


func show_shot(s: CineShot) -> CineShot:
	clear()
	shot = s
	if shot == null:
		return null
	_vp.add_child(shot)
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_rect.visible = true
	time = 0.0
	_over = false
	_played = {}
	shot.frame(0.0, 0.0)
	_curtains()
	return shot


func clear() -> void:
	if shot != null and is_instance_valid(shot):
		_vp.remove_child(shot)
		shot.queue_free()
	shot = null
	_say.clear()
	_rect.visible = false
	_white.color.a = 0.0
	_dark.color.a = 0.0
	_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED


func is_playing() -> bool:
	return shot != null


func _process(delta: float) -> void:
	if shot == null or not running or not is_visible_in_tree():
		return
	# (The frame a shot was built in is a long one: it mustn't skip the start.)
	advance(minf(delta, 0.1))


## Move the shot on by `delta` seconds (tests step it by hand).
func advance(delta: float) -> void:
	if shot == null:
		return
	time += delta
	var t := time if shot.holds else minf(time, shot.length)
	shot.frame(t, delta)
	_say.frame(shot, time, Vector2(_vp.size))
	_curtains()
	for i in shot.sounds.size():
		var s: Array = shot.sounds[i]
		if time >= float(s[0]) and not _played.has(i):
			_played[i] = true
			var db := float(s[2]) if s.size() > 2 else 0.0
			# Engines step back while a battle's music is up, and the other
			# sounds a little (Casper: "the music louder and the sound effect quieter").
			db += Sfx.duck(true, not Sfx.ENGINES.has(String(s[1])))
			Sfx.play(String(s[1]), db)
	if not _over and time >= shot.length:
		_over = true
		ended.emit()


func _curtains() -> void:
	_white.color = Color(shot.veil.r, shot.veil.g, shot.veil.b, clampf(shot.white, 0.0, 1.0))
	_dark.color.a = clampf(shot.dark, 0.0, 1.0)
