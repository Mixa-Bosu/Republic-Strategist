class_name Sfx
extends RefCounted
## Sound effects. All sounds in assets/audio/sfx/ were synthesised for this
## game (no outside samples), so they're free to use.
##   Sfx.play("ui_click")          one-shot
##   Sfx.play_at("blaster_clone", node)  3D, from a node's position
##   Sfx.loop("room_hum", owner)   looping ambience that lives with owner

const DIR := "res://assets/audio/sfx/"
const VOLUME := {"ui_hover": -14.0, "text_blip": -16.0, "step": -10.0, "room_hum": -12.0}

const MUSIC_DIR := "res://assets/audio/music/"
## Your own music for your ears only (Casper, Dec 18): a file named after a
## track (music_hub.mp3, music_menu.ogg...) in one of these folders plays
## instead of ours. Neither folder ever goes to GitHub (local_music/ is in
## .gitignore, user:// lives in your app data). .ogg, .mp3 or .wav.
const LOCAL_MUSIC_DIRS := ["user://music/", "res://local_music/"]
const LOCAL_MUSIC_EXTS := ["ogg", "mp3", "wav"]

static var _cache := {}
static var _music: AudioStreamPlayer
static var _music_name := ""
static var muted := false


static func stream(name: String) -> AudioStream:
	if not _cache.has(name):
		var path := DIR + name + ".wav"
		_cache[name] = load(path) if ResourceLoader.exists(path) else null
	return _cache[name]


static var _once := {}


## A sound to play once: a file that loops (the radio static under
## transmissions) gets a copy that doesn't. v0.53: a story's [sfx radio_static]
## and the holocall played the looping file as a one-shot, so it never
## stopped (Casper: "the entire time im playing there is a super loud static").
static func _one_shot(name: String, s: AudioStream) -> AudioStream:
	if s is AudioStreamWAV and (s as AudioStreamWAV).loop_mode != AudioStreamWAV.LOOP_DISABLED:
		if not _once.has(name):
			var c := (s as AudioStreamWAV).duplicate() as AudioStreamWAV
			c.loop_mode = AudioStreamWAV.LOOP_DISABLED
			_once[name] = c
		return _once[name]
	return s


static func _root() -> Node:
	var tree := Engine.get_main_loop() as SceneTree
	return tree.root if tree else null


## Plays a sound once. pitch_jitter makes repeats sound less samey.
static func play(name: String, volume_db: float = 0.0, pitch_jitter: float = 0.0, pitch: float = 1.0) -> void:
	var s := stream(name)
	var root := _root()
	if s == null or root == null or muted:
		return
	var p := AudioStreamPlayer.new()
	p.stream = _one_shot(name, s)
	p.volume_db = VOLUME.get(name, 0.0) + volume_db
	p.pitch_scale = pitch + randf_range(-pitch_jitter, pitch_jitter)
	root.add_child(p)
	p.finished.connect(p.queue_free)
	p.play()


## Plays a sound from a spot in the 3D world.
static func play_at(name: String, at: Node3D, volume_db: float = 0.0, pitch_jitter: float = 0.08) -> void:
	var s := stream(name)
	if s == null or at == null or not at.is_inside_tree() or muted:
		return
	var p := AudioStreamPlayer3D.new()
	p.stream = _one_shot(name, s)
	p.volume_db = VOLUME.get(name, 0.0) + volume_db
	p.unit_size = 18.0
	p.pitch_scale = 1.0 + randf_range(-pitch_jitter, pitch_jitter)
	at.get_tree().root.add_child(p)
	p.global_position = at.global_position
	p.finished.connect(p.queue_free)
	p.play()


## A looping background sound owned by a node (stops when it's freed or hidden).
static func loop(name: String, owner: Node, volume_db: float = 0.0) -> AudioStreamPlayer:
	var s := stream(name)
	if s == null:
		return null
	if s is AudioStreamWAV:
		var w := (s as AudioStreamWAV).duplicate() as AudioStreamWAV
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_begin = 0
		w.loop_end = w.data.size() / 2
		s = w
	var p := AudioStreamPlayer.new()
	p.stream = s
	p.volume_db = VOLUME.get(name, 0.0) + volume_db
	p.autoplay = true
	owner.add_child(p)
	return p


## Adds hover and click sounds to every button under a node, now and later.
static func wire_buttons(node: Node) -> void:
	for b in node.find_children("*", "BaseButton", true, false):
		_wire(b)
	node.child_entered_tree.connect(func(c: Node):
		if c is BaseButton:
			_wire(c)
		for b in c.find_children("*", "BaseButton", true, false):
			_wire(b))


static func _wire(b: BaseButton) -> void:
	if b.has_meta("sfx"):
		return
	b.set_meta("sfx", true)
	b.mouse_entered.connect(func():
		if not b.disabled:
			play("ui_hover"))
	b.pressed.connect(func(): play("ui_click"))


## Your own file for this track, if you dropped one in (see LOCAL_MUSIC_DIRS).
static func local_music(name: String) -> AudioStream:
	for dir in LOCAL_MUSIC_DIRS:
		for ext in LOCAL_MUSIC_EXTS:
			var path: String = dir + name + "." + ext
			if not FileAccess.file_exists(path):
				continue
			var s: AudioStream = null
			match ext:
				"ogg": s = AudioStreamOggVorbis.load_from_file(path)
				"mp3": s = AudioStreamMP3.load_from_file(path)
				"wav": s = AudioStreamWAV.load_from_file(path)
			if s != null:
				return s
			push_warning("Couldn't play %s: is it a real .%s file?" % [path, ext])
	return null


## Which file is playing for a track: yours or ours. For the dev menu.
static func local_music_path(name: String) -> String:
	for dir in LOCAL_MUSIC_DIRS:
		for ext in LOCAL_MUSIC_EXTS:
			if FileAccess.file_exists(String(dir) + name + "." + ext):
				return String(dir) + name + "." + ext
	return ""


## Start the current track again (picks up a file you just dropped in).
static func reload_music() -> void:
	var name := _music_name
	_music_name = ""
	music(name, _music_db)


## Background music: one track at a time, looped, with a short crossfade.
## Tracks in assets/audio/music/ were composed for this game (synthesised).
## fade: seconds the new track takes to come up.
static func music(name: String, volume_db: float = -10.0, fade: float = 2.0) -> void:
	if name == _music_name:
		return
	var root := _root()
	if root == null:
		return
	_music_name = name
	_music_db = volume_db
	_music_fade = fade
	var path := MUSIC_DIR + name + ".ogg"
	var old := _music
	_music = null
	if _music_tw != null and _music_tw.is_valid():
		_music_tw.kill()
	if old and is_instance_valid(old):
		var tw := old.create_tween()
		tw.tween_property(old, "volume_db", -60.0, 1.2)
		tw.tween_callback(old.queue_free)
	var s: AudioStream = local_music(name) if name != "" else null
	if s == null:
		if name == "" or not ResourceLoader.exists(path):
			return
		s = load(path)
	if s is AudioStreamOggVorbis:
		(s as AudioStreamOggVorbis).loop = true
	elif s is AudioStreamMP3:
		(s as AudioStreamMP3).loop = true
	var p := AudioStreamPlayer.new()
	p.stream = s
	if s is AudioStreamWAV:
		p.finished.connect(p.play)   # WAVs have no loop points: start again
	p.volume_db = -60.0
	root.add_child.call_deferred(p)
	p.ready.connect(func():
		p.play()
		# (the level asked for last: a cutscene may have raised it meanwhile)
		_fade_music(p, _music_db, _music_fade), CONNECT_ONE_SHOT)
	_music = p


static var _music_db := -10.0
static var _music_fade := 2.0
static var _music_tw: Tween


static func _fade_music(p: AudioStreamPlayer, volume_db: float, secs: float) -> void:
	if _music_tw != null and _music_tw.is_valid():
		_music_tw.kill()
	_music_tw = p.create_tween()
	secs = maxf(secs, 0.05)
	if p.volume_db > -50.0:
		# Already sounding: ease from one level to the other.
		_music_tw.tween_property(p, "volume_db", volume_db, secs).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	elif _music_name == THEME:
		# The theme comes up from silence by loudness, not by decibels, so
		# the fade is heard for its whole length and the motif lands on full.
		_music_tw.tween_method(func(a: float): p.volume_db = linear_to_db(maxf(a, 0.001)),
				0.0, db_to_linear(volume_db), secs).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	else:
		_music_tw.tween_property(p, "volume_db", volume_db, secs)     # (as it always was)


## Ease the track that is playing up or down to a level.
static func music_level(volume_db: float, secs: float = 2.0) -> void:
	_music_db = volume_db
	_music_fade = secs
	if _music != null and is_instance_valid(_music) and _music.is_inside_tree():
		_fade_music(_music, volume_db, secs)


# ---------------------------------------------------------------- the company's theme

## Dawnbreaker Company's theme (Casper, Dec 22): "fade in when you go ground
## combat or space battle cutscenes, like the LAAT showing and that, and then
## once its done loading it fades out to be quieter during the mission".
## The track is someone else's music, so it is not in the repository: it
## plays from your own copy (music_dawnbreaker.ogg / .mp3 in LOCAL_MUSIC_DIRS,
## cut to start just before the motif). Without one, battles keep our own
## music_battle at its usual level, as before.
const THEME := "music_dawnbreaker"
const THEME_LOUD := -6.0        # over a loading cutscene (our music plays at -10)
const THEME_QUIET := -17.0      # under the mission
const THEME_IN := 2.2           # seconds to fade in: the motif lands as it gets there
const THEME_DOWN := 3.5         # seconds to sink once the mission starts
const THEME_UP := 1.6           # ...and to swell again for a cutscene in mid-battle


static func has_theme() -> bool:
	return local_music_path(THEME) != "" or ResourceLoader.exists(MUSIC_DIR + THEME + ".ogg")


static func theme_playing() -> bool:
	return _music_name == THEME


## Going into a battle, on the ground or in space. cutscene: a loading
## cutscene is about to play (the gunship ride, the fleet pulling up), so the
## theme fades in at full level; mission_music() takes it down afterwards.
## No cutscene: it comes in at the mission's level.
static func battle_music(cutscene: bool = false) -> void:
	if not has_theme():
		music("music_battle")
		return
	if _music_name != THEME:
		music(THEME, THEME_LOUD if cutscene else THEME_QUIET, THEME_IN if cutscene else THEME_DOWN)
	else:
		music_level(THEME_LOUD if cutscene else THEME_QUIET, THEME_UP if cutscene else THEME_DOWN)


## Loading is done and the mission starts: the theme sinks under the fight.
static func mission_music() -> void:
	if _music_name == THEME:
		music_level(THEME_QUIET, THEME_DOWN)
