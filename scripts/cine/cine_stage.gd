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
var _smear: ShaderMaterial
var _over := false
var _played := {}
var _eased := {}
var _ringing: Array = []       # the one-shots still sounding
var _beds: Array = []          # the shot's loops, as they come up: [player, its level] or null


## The picture wiped along the way the camera turns, as a film camera does.
const SMEAR := "
shader_type canvas_item;
uniform vec2 way = vec2(0.0);
void fragment() {
	vec3 sum = vec3(0.0);
	for (int i = 0; i < 9; i++) {
		sum += texture(TEXTURE, clamp(UV + way * (float(i) / 8.0 - 0.5), vec2(0.001), vec2(0.999))).rgb;
	}
	COLOR = vec4(sum / 9.0, 1.0);
}
"


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_vp = SubViewport.new()
	_vp.own_world_3d = true
	_vp.msaa_3d = msaa
	_vp.add_to_group(Picture.VIEWS)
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
	_eased = {}
	_beds.resize(shot.beds.size())
	shot.frame(0.0, 0.0)
	_curtains()
	return shot


func clear() -> void:
	# (A scene can have its room go on a while into what follows: `beds_out`.)
	var tail := shot.beds_out if shot != null and is_instance_valid(shot) else -1.0
	for b in _beds:
		if b != null:
			if tail > 0.0 and is_instance_valid(b[0]) and (b[0] as Node).is_inside_tree():
				_tail(b[0] as AudioStreamPlayer, tail)
			else:
				Sfx.fade_out(b[0], BED_OUT)
	_beds = []
	if shot != null and is_instance_valid(shot):
		_vp.remove_child(shot)
		shot.queue_free()
	shot = null
	_say.clear()
	_rect.visible = false
	_white.color.a = 0.0
	_dark.color.a = 0.0
	_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED


## A bed goes on for `secs` after its scene, under what follows, and goes by
## loudness. The scene's own player is paused the moment the cutscene is put
## away (Sfx's loops are only heard while their scene is shown), so the tail
## is a player of its own at the root that takes the loop up where it is.
func _tail(old: AudioStreamPlayer, secs: float) -> void:
	var p := AudioStreamPlayer.new()
	p.stream = old.stream
	p.pitch_scale = old.pitch_scale
	p.bus = old.bus
	p.volume_db = old.volume_db
	var at := old.get_playback_position()
	old.stop()
	old.queue_free()
	get_tree().root.add_child(p)
	p.play(at)
	var tw := p.create_tween()
	tw.tween_method(func(a: float): p.volume_db = linear_to_db(maxf(a, 0.001)),
			db_to_linear(p.volume_db), 0.0, secs).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_callback(p.queue_free)


## The scene is cut short (skipped): what still sounds goes with the picture.
func hush(seconds := 0.25) -> void:
	for p in _ringing:
		if is_instance_valid(p):
			Sfx.fade_out(p, seconds)
	_ringing = []
	for b in _beds:
		if b != null:
			Sfx.fade_out(b[0], seconds)
	_beds.fill(null)
	if shot != null:
		shot.beds = []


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
			# sounds a little.
			db += Sfx.duck(true, not Sfx.ENGINES.has(String(s[1])))
			var p := Sfx.play(String(s[1]), db)
			if p != null:
				_ringing = _ringing.filter(func(q): return is_instance_valid(q))
				_ringing.append(p)
	for i in shot.music.size():
		var m: Array = shot.music[i]
		if time >= float(m[0]) and not _eased.has(i):
			_eased[i] = true
			Sfx.music_level(float(m[1]), float(m[2]))
	for i in shot.beds.size():
		_bed(i)
	if not _over and time >= shot.length:
		_over = true
		ended.emit()


const BED_FADE := 0.5
const BED_OUT := 0.5           # ...when the shot is cut away from under it


## One of the shot's loops: up at its start, down at its end, and back for the
## music like everything else.
func _bed(i: int) -> void:
	var b: Array = shot.beds[i]
	var from := float(b[0])
	var till := float(b[1]) if float(b[1]) >= 0.0 else INF
	if _beds[i] == null:
		if time < from or time >= till:
			return
		var p := Sfx.loop(String(b[2]), self, float(b[3]) if b.size() > 3 else 0.0)
		if p == null:
			return
		if b.size() > 6:
			p.play(fposmod(time - float(b[6]), p.stream.get_length()))
		_beds[i] = [p, p.volume_db]
	var up := CineKit.ramp(time, from, from + maxf(float(b[4]) if b.size() > 4 else BED_FADE, 0.01))
	var down := CineKit.ramp(time, till - maxf(float(b[5]) if b.size() > 5 else BED_FADE, 0.01), till) if till < INF else 0.0
	(_beds[i][0] as AudioStreamPlayer).volume_db = float(_beds[i][1]) + linear_to_db(maxf(sin(up * (1.0 - down) * PI / 2.0), 0.0001)) + Sfx.duck(false, not Sfx.ENGINES.has(String(b[2])))


func _curtains() -> void:
	_white.color = Color(shot.veil.r, shot.veil.g, shot.veil.b, clampf(shot.white, 0.0, 1.0))
	_dark.color.a = clampf(shot.dark, 0.0, 1.0)
	if shot.smear.length() < 0.001:
		_rect.material = null
		return
	if _smear == null:
		_smear = CineKit.shader_mat(SMEAR)
	_smear.set_shader_parameter("way", shot.smear)
	_rect.material = _smear
