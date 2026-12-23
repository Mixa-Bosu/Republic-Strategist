class_name Sfx
extends RefCounted
## Sound effects. Casper picked them one by one (Dec 23, v0.126), most of them
## free recordings; who made them is on the Credits page and in the README. Each
## file is at the loudness it has in the game, so 0 dB is right for most calls.
##   Sfx.play("ui_click")          one-shot
##   Sfx.play_at("blaster_clone", node)  3D, from a node's position
##   Sfx.loop("room_war", owner)   looping ambience that lives with owner
##   Sfx.loop_at("tank_hover", node)   the same from a spot in the 3D world
##   Sfx.play_from("hit_ground", node, at)   once, from a bare place in node's space
## A sound that comes often can have several recordings: hit_metal_1.wav,
## hit_metal_2.wav... Any place that plays "hit_metal" gets another one each
## time, never the same twice in a row.

const DIR := "res://assets/audio/sfx/"
## (radio_open: v0.79.4. Weighed as the ear hears them, a scene's static stood
## 3 to 11 dB over the voices; now its first rush is 3 dB under a voice at a
## cue's usual -6. Casper: "The static when Hunker contacts bastion is too
## loud", "same with the static during other scenes".)
## (ui_click, ui_confirm: v0.97.2. They stood 7 and 9 dB over a voice and more
## than 20 over a space battle's guns and music, and "Got it" played both at
## once. Casper: "The click sound in space battles, like when i click "got it"
## for hunker is super loud". Now every click is 4 dB under a voice, so no
## caller has to turn it down for itself.)
## (v0.134: the new clicks are made at that loudness, so they are not in here.)
const VOLUME := {"text_blip": -16.0, "radio_open": -10.0, "reveal_rise": -7.0,
	# (louder than their files can be without breaking up)
	"stun_shot": 1.7, "boom_big": 0.3, "boom_orbital": 1.7, "bridge_fall": 1.2, "wind_snow": 7.2, "wind_ash": 1.1, "war_far": 0.6,
	"turn_yours": 1.6, "turn_droids": 1.7, "contact": 0.7, "kill_slow": 1.2, "report_won": 1.7, "report_lost": 2.5}
## Every moment in the game has a sound of its own, by its own name. Until its
## file is in the folder, one the game already had stands in: [file, dB, pitch].
## A moment that is neither here nor in the folder is silent.
const STAND_INS := {
	"droid_break": ["droid_down", 0.0, 1.0],
	"klaxon": ["hangar_alarm", -9.0, 1.0],
}
## What comes in crowds (a squad's boots, the bolts of a burst) starts at most
## once in this many milliseconds, whoever makes it.
const SPACING := {"step_ground": 60, "step_b1": 70, "step_b2": 90, "hit_ground": 70, "hit_metal": 70, "hit_armour": 70, "bolt_past": 110,
	"shield_hit": 60, "boom_grenade": 60, "cover_smash": 120, "body_fall": 60, "droid_break": 60, "water_splash": 90, "charge_beep": 300,
	"fighter_guns": 320, "fighter_guns_droid": 320, "fighter_guns_pad": 320, "flak": 260, "ship_shield_hit": 420, "hull_hit": 460, "torpedo": 700, "torpedo_hit": 500, "boom_fighter": 220, "pod_launch": 350, "fighter_launch": 900, "fighter_pass": 5200,
	"ui_hover": 40, "map_zoom": 45, "contact": 400}
## Played once, these are another file: radio_static.wav is the flat hiss that
## loops, faintly, under a transmission; a scene's [sfx radio_static] and the
## holocall get radio_open.wav, a channel opening (a short rush of static that
## dies away inside two seconds; tools/cine_sfx.py).
const ONCE := {"radio_static": "radio_open"}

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


const TAKES := 8                 # name_1 to name_8


static func stream(name: String) -> AudioStream:
	if not _cache.has(name):
		_cache[name] = _file(name)
		if _cache[name] == null:
			var r := AudioStreamRandomizer.new()
			r.playback_mode = AudioStreamRandomizer.PLAYBACK_RANDOM_NO_REPEATS
			for i in range(1, TAKES + 1):
				var s := _file("%s_%d" % [name, i])
				if s == null:
					break
				r.add_stream(-1, s)
			if r.streams_count > 0:
				_cache[name] = r
	return _cache[name]


## (.ogg: the long recorded loops)
static func _file(name: String) -> AudioStream:
	for ext in [".wav", ".ogg"]:
		if ResourceLoader.exists(DIR + name + ext):
			return load(DIR + name + ext)
	return null


## What plays for a moment: its own file, or its stand-in ([file, dB, pitch]).
static func source(name: String) -> Array:
	name = ONCE.get(name, name)
	return STAND_INS[name] if STAND_INS.has(name) and stream(name) == null else [name, 0.0, 1.0]


## Has a moment a sound at all, its own or another's?
static func has(name: String) -> bool:
	return stream(String(source(name)[0])) != null


static var _last := {}


static func _crowded(name: String) -> bool:
	if not SPACING.has(name):
		return false
	var now := Time.get_ticks_msec()
	if now - int(_last.get(name, -1000)) < int(SPACING[name]):
		return true
	_last[name] = now
	return false


## A sound from a place where nobody stands (in the space of `on`).
static func play_from(name: String, on: Node3D, at: Vector3, volume_db: float = 0.0, pitch_jitter: float = 0.08, pitch: float = 1.0) -> void:
	if on == null or not on.is_inside_tree() or muted:
		return
	var ear := Node3D.new()
	on.add_child(ear)
	ear.position = at
	play_at(name, ear, volume_db, pitch_jitter, pitch)
	ear.queue_free()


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


static var _held_back := false


static func _root() -> Node:
	var tree := Engine.get_main_loop() as SceneTree
	if not _held_back:
		# Ten things blowing up at once is loud, not broken up: the last stop
		# before the speakers takes off what is over the top.
		_held_back = true
		var stop := AudioEffectHardLimiter.new()
		stop.ceiling_db = -0.5
		AudioServer.add_bus_effect(0, stop)
	return tree.root if tree else null


## Plays a sound once. pitch_jitter makes repeats sound less samey.
## late: seconds into the file to start at. Gives back what plays it, for a sound
## that has to end early (fade_out), or null.
static func play(name: String, volume_db: float = 0.0, pitch_jitter: float = 0.0, pitch: float = 1.0, late: float = 0.0) -> AudioStreamPlayer:
	if name == "" or _crowded(name):
		return null
	var from := source(name)
	name = from[0]
	volume_db += float(from[1])
	pitch *= float(from[2])
	var s := stream(name)
	var root := _root()
	if s == null or root == null or muted:
		return null
	var p := AudioStreamPlayer.new()
	p.stream = _one_shot(name, s)
	p.volume_db = VOLUME.get(name, 0.0) + volume_db
	p.pitch_scale = pitch + randf_range(-pitch_jitter, pitch_jitter)
	if CLICKS.has(name) and not _one_click(name, p):
		p.free()
		return null
	if name.begins_with("ui_"):
		p.process_mode = Node.PROCESS_MODE_ALWAYS      # (the menu over a paused fight)
	root.add_child(p)
	p.finished.connect(p.queue_free)
	p.play(late)
	return p


## One press, one sound: a button clicks by itself, and what it does often has
## a sound as well (a screen opens, something is paid). Within PRESS ms (or a
## couple of slow frames) the one that says more, the higher number, takes the
## other's place, and anything else that would come on top is dropped.
const CLICKS := {"ui_click": 0, "ui_tab": 1, "ui_back": 1, "ui_confirm": 2, "ui_panel": 2, "ui_refused": 3, "title_press": 3,
	"call_in": 3, "call_out": 3, "select_man": 3, "map_world": 3, "map_ship": 3, "clock_pause": 3, "game_saved": 3, "armour_swap": 3, "module_fit": 3,
	"credits_spent": 4, "perk_pick": 4, "fleet_course": 4, "build_start": 5, "new_campaign": 5, "report_won": 5, "report_lost": 5, "promotion": 5}
const PRESS := 80
const PRESS_FRAMES := 2
static var _click: AudioStreamPlayer
static var _click_at := -1000
static var _click_frame := -1000
static var _click_name := ""


static func _one_click(name: String, p: AudioStreamPlayer) -> bool:
	var now := Time.get_ticks_msec()
	var frame := Engine.get_process_frames()
	if now - _click_at < PRESS or frame - _click_frame <= PRESS_FRAMES:
		if int(CLICKS[name]) <= int(CLICKS.get(_click_name, -1)):
			return false
		if _click != null and is_instance_valid(_click):
			_click.queue_free()
	_click = p
	_click_at = now
	_click_frame = frame
	_click_name = name
	return true


## Plays a sound from a spot in the 3D world.
static func play_at(name: String, at: Node3D, volume_db: float = 0.0, pitch_jitter: float = 0.08, pitch: float = 1.0) -> void:
	if _crowded(name):
		return
	var from := source(name)
	name = from[0]
	volume_db += float(from[1])
	pitch *= float(from[2])
	var s := stream(name)
	if s == null or at == null or not at.is_inside_tree() or muted:
		return
	var p := AudioStreamPlayer3D.new()
	p.stream = _one_shot(name, s)
	p.volume_db = VOLUME.get(name, 0.0) + volume_db
	p.unit_size = 18.0
	p.pitch_scale = pitch + randf_range(-pitch_jitter, pitch_jitter)
	at.get_tree().root.add_child(p)
	p.global_position = at.global_position
	p.finished.connect(p.queue_free)
	p.play()


## A looping background sound owned by a node (stops when it's freed or hidden).
static func loop(name: String, owner: Node, volume_db: float = 0.0) -> AudioStreamPlayer:
	var from := source(name)
	var s := looped(from[0])
	if s == null:
		return null
	var p := AudioStreamPlayer.new()
	p.stream = s
	p.volume_db = VOLUME.get(from[0], 0.0) + float(from[1]) + volume_db
	p.pitch_scale = from[2]
	p.autoplay = true
	owner.add_child(p)
	_only_shown(p)
	return p


## A copy of a sound that goes round for good.
static func looped(name: String) -> AudioStream:
	var s := stream(name)
	if s is AudioStreamWAV:
		var w := (s as AudioStreamWAV).duplicate() as AudioStreamWAV
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_begin = 0
		# (in samples. It was data.size() / 2, which only fits raw 16 bit mono:
		# the files are packed when imported, so a loop turned back early.)
		w.loop_end = int(w.get_length() * w.mix_rate)
		return w
	if s is AudioStreamOggVorbis:
		var o := (s as AudioStreamOggVorbis).duplicate() as AudioStreamOggVorbis
		o.loop = true
		return o
	return s


## A loop from a spot in the 3D world: it goes with the node, and out with it.
## reach: metres until it is gone.
static func loop_at(name: String, at: Node3D, volume_db: float = 0.0, unit: float = 6.0, reach: float = 60.0) -> AudioStreamPlayer3D:
	var from := source(name)
	var s := looped(from[0])
	if s == null or at == null:
		return null
	var p := AudioStreamPlayer3D.new()
	p.stream = s
	p.volume_db = VOLUME.get(from[0], 0.0) + float(from[1]) + volume_db
	p.pitch_scale = from[2]
	p.unit_size = unit
	p.max_distance = reach
	p.autoplay = true
	at.add_child(p)
	_only_shown(p)
	return p


## A hidden scene is a quiet one: its loops wait until it is seen again. (A
## battle is only put away when it is over: its rain went on over the ship.)
static func _only_shown(p: Node) -> void:
	var n := p.get_parent()
	while n != null and not (n is Node3D or n is CanvasItem):
		n = n.get_parent()
	if n == null:
		return
	# (The loop may be gone long before the scene is.)
	var it: WeakRef = weakref(p)
	var look := func():
		if it.get_ref() != null:
			it.get_ref().set("stream_paused", not n.is_visible_in_tree())
	n.connect("visibility_changed", look)
	p.tree_exiting.connect(func():
		if it.get_ref() != null and (it.get_ref() as Node).is_queued_for_deletion() and n.is_connected("visibility_changed", look):
			n.disconnect("visibility_changed", look))
	if n.is_inside_tree():
		look.call()


## A loop dies away and is gone.
static func fade_out(p: Node, seconds := 0.6) -> void:
	if p == null or not is_instance_valid(p) or not p.is_inside_tree():
		return
	var tw := p.create_tween()
	tw.tween_property(p, "volume_db", -60.0, seconds)
	tw.tween_callback(p.queue_free)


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
	b.pressed.connect(func(): play(String(b.get_meta("press", "ui_click"))))
	# (one you can't press right now says so)
	b.gui_input.connect(func(e: InputEvent):
		if b.disabled and e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			play("ui_refused"))


## Every button in the game, wherever and whenever it is made: main.gd hangs
## this on the tree. A button with another sound of its own says so with
## set_meta("press", name); UITheme.tab_style does it for tabs.
static func any_button(n: Node) -> void:
	if n is BaseButton:
		_wire(n)


## A screen that opens and shuts with a sound, however it is done (its button,
## Esc, or another screen that takes its place).
static func screen(p: CanvasItem, opens := "ui_panel", shuts := "ui_back") -> void:
	var was := [p.visible]
	p.visibility_changed.connect(func():
		if p.visible == was[0]:
			return      # (it is what it stands in that came or went)
		was[0] = p.visible
		if p.is_inside_tree():
			play(opens if p.visible else shuts))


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
	if _scene != "":
		# A battle's music: start its list again at the level it was at.
		var scene := _scene
		var loud := _music_db > _quiet + 1.0
		_scene = ""
		battle_music(loud, scene)
		return
	var name := _music_name
	_music_name = ""
	music(name, _music_db)


## Background music: one track at a time, looped, with a short crossfade.
## The hub, title and command tracks in assets/audio/music/ were synthesised
## for this game; the battle tracks are by Luis Humanoide (credits in the
## README, which plays where in data/music.json).
## fade: seconds the new track takes to come up.
static func music(name: String, volume_db: float = -10.0, fade: float = 2.0) -> void:
	if _won != "" and _music_name == _won and _music != null and is_instance_valid(_music) and name != "music_menu":
		_after = [name, volume_db, fade]      # after the victory track (see victory_music)
		return
	_won = ""
	if name == _music_name and _scene == "":
		return
	_scene = ""
	_queue = []
	_start(name, volume_db, fade, true)


## Your file for a track or else the game's (see LOCAL_MUSIC_DIRS), or null.
static func track_stream(name: String) -> AudioStream:
	if name == "":
		return null
	var s: AudioStream = local_music(name)
	if s == null and ResourceLoader.exists(MUSIC_DIR + name + ".ogg"):
		s = load(MUSIC_DIR + name + ".ogg")
	return s


static func has_track(name: String) -> bool:
	return name != "" and (local_music_path(name) != "" or ResourceLoader.exists(MUSIC_DIR + name + ".ogg"))


## Swap to a track. loop: it goes round for good; otherwise, when it ends,
## the scene's next track follows (_next_track).
static func _start(name: String, volume_db: float, fade: float, loop: bool) -> void:
	var root := _root()
	if root == null:
		return
	_music_name = name
	_music_db = volume_db
	_music_fade = fade
	var old := _music
	_music = null
	if _music_tw != null and _music_tw.is_valid():
		_music_tw.kill()
	if old and is_instance_valid(old):
		var tw := old.create_tween()
		tw.tween_property(old, "volume_db", -60.0, 1.2)
		tw.tween_callback(old.queue_free)
	var s: AudioStream = track_stream(name)
	if s == null:
		return
	if s is AudioStreamOggVorbis:
		(s as AudioStreamOggVorbis).loop = loop
	elif s is AudioStreamMP3:
		(s as AudioStreamMP3).loop = loop
	var p := AudioStreamPlayer.new()
	p.stream = s
	if loop:
		if s is AudioStreamWAV:
			p.finished.connect(p.play)   # WAVs have no loop points: start again
	else:
		p.finished.connect(func():
			if _music == p:
				_next_track())
	p.volume_db = -60.0
	p.bus = _music_bus()
	p.process_mode = Node.PROCESS_MODE_ALWAYS          # (it plays on while a fight is paused)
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
	if _held:                    # (its turn comes when the scene is over)
		p.volume_db = -60.0
		p.stream_paused = true
		return
	_music_tw = p.create_tween()
	secs = maxf(secs, 0.05)
	if p.volume_db > -50.0:
		# Already sounding: ease from one level to the other.
		_music_tw.tween_property(p, "volume_db", volume_db, secs).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	elif _scene != "":
		# A scene's music comes up from silence by loudness, not by decibels,
		# so the fade is heard for its whole length and the motif lands on full.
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


## Somebody on screen is saying a line: the ship's music makes room for him,
## and comes back once he is done (Casper, Dec 23: "When the generals are
## talking, the music is a bit loud"). Speech calls this every frame of a line
## that is typed out in a panel. Under a fight the music is low already, and a
## story scene has its own (StoryMusic).
const TALK_DIP := -6.0
const TALK_HOLD := 900           # ms after his last letter before it rises: no pumping between two lines
static var _talk_at := -TALK_HOLD
static var _talk_ms := 0
static var _dipping := false


static func talk_over() -> void:
	if _music_db < THEME_QUIET + 4.0:
		return
	_talk_at = Time.get_ticks_msec()
	if not _dipping:
		_dipping = true
		_talk_ms = _talk_at
		(Engine.get_main_loop() as SceneTree).process_frame.connect(_talk_tick)


static func _talk_tick() -> void:
	var now := Time.get_ticks_msec()
	var delta := minf(0.1, (now - _talk_ms) / 1000.0)
	_talk_ms = now
	var bus := AudioServer.get_bus_index(_music_bus())
	var down := now - _talk_at < TALK_HOLD and _music_db >= THEME_QUIET + 4.0
	var db := move_toward(AudioServer.get_bus_volume_db(bus), TALK_DIP if down else 0.0, (14.0 if down else 3.0) * delta)
	AudioServer.set_bus_volume_db(bus, db)
	if not down and db >= 0.0:
		_dipping = false
		(Engine.get_main_loop() as SceneTree).process_frame.disconnect(_talk_tick)


## The bus the ship's, the title's and the battles' music plays on.
static func _music_bus() -> StringName:
	if AudioServer.get_bus_index("Music") < 0:
		AudioServer.add_bus()
		AudioServer.set_bus_name(AudioServer.bus_count - 1, "Music")
		AudioServer.set_bus_send(AudioServer.bus_count - 1, "Master")
	return &"Music"


static var _held := false


## A story scene plays a song of its own, or wants quiet: the game's music
## steps out, and waits where it was until the scene is over (v0.97.2). They
## used to play on top of each other: the title's song ran all through the
## opening (Casper: "After the ship leaves after rescuing me, I can hear two
## songs at once"), and the hub's under every scene with a cue. Music asked
## for meanwhile waits too.
static func hold_music(on: bool) -> void:
	if on == _held:
		return
	_held = on
	if _music == null or not is_instance_valid(_music) or not _music.is_inside_tree():
		return                   # (one that is about to start asks for itself: _fade_music)
	if not on:
		_music.stream_paused = false
		_fade_music(_music, _music_db, 2.0)
		return
	if _music_tw != null and _music_tw.is_valid():
		_music_tw.kill()
	var p := _music
	_music_tw = p.create_tween()
	_music_tw.tween_property(p, "volume_db", -60.0, 1.0)
	_music_tw.tween_callback(func(): p.stream_paused = true)


# ---------------------------------------------------------------- battle music

## Dawnbreaker Company's theme (Casper, Dec 22): "fade in when you go ground
## combat or space battle cutscenes, like the LAAT showing and that, and then
## once its done loading it fades out to be quieter during the mission".
## It is "Star Wars: Special Operations Theme" by Luis Humanoide, cut to start
## 2.2 seconds before the motif (41.9 s into his track), so the fade-in ends
## as the tune lands.
const THEME := "music_dawnbreaker"
## Casper, Dec 22, on the gunship ride: "make the music louder and the sound
## effect quieter". So over a cutscene the music is up 3 dB more (v0.55), the
## engines step back 12 dB (they did 6) and the other cutscene sounds 5 dB.
const THEME_LOUD := -1.0        # over a loading cutscene (the hub's music plays at -10). Was -3 until v0.69.1 (Casper: "get the music just a tad louder")
const THEME_QUIET := -17.0      # under the mission
const THEME_IN := 2.2           # seconds to fade in: the motif lands as it gets there
const THEME_DOWN := 3.5         # seconds to sink once the mission starts
const THEME_UP := 1.6           # ...and to swell again for a cutscene in mid-battle
const NEXT_IN := 1.4            # the next track of a scene comes up in this long
const THEME_DUCK := -12.0       # a cutscene's engines step back this far (dB) while the music is up
const THEME_DUCK_FX := -5.0     # ...and its other sounds (clicks, the comlink, boots, thunder, rain) this far

## Which tracks a kind of battle plays (data/music.json; these are the same,
## for when that file is missing or broken). lead: plays first, loud over a
## loading cutscene and then quiet. tracks: follow in turn at the quiet
## level, then the lead again, so a long mission never loops one piece.
## level: the quiet level, if not THEME_QUIET. story: what a story scene's
## [music ...] asks for by name, and its track (the first one on disk).
const MUSIC_TABLE := "res://data/music.json"
const MUSIC_DEFAULT := {
	"scenes": {
		"ground": {"lead": "music_dawnbreaker", "tracks": ["battlefront", "troopers_march", "pursuit_and_escape"]},
		"space": {"lead": "music_dawnbreaker", "tracks": ["the_chase", "chase_scherzo", "escape_from_the_empire", "millenium_falcon_chase"]},
		"boarding": {"lead": "", "tracks": ["dark_ruins_exploration", "the_ancient_sith_temple"], "level": -12.0},
		"title": {"lead": "", "tracks": ["secrets_of_the_jedi", "trust_only_in_the_force"], "level": -10.0},
		"victory": {"lead": "", "tracks": ["space_adventures"], "level": -10.0},
	},
	"story": {
		"mixoo": ["call_to_adventure", "music_command"],
		"high_command": ["katabasis_i", "music_command"],
		"crew": ["the_distant_sun", "music_command"],
		"scan": ["the_vision", "music_command"],
		"won": ["where_stars_fall", "music_command"],
		"won_war": ["titan", "space_adventures"],
		"lost": ["the_fall", "music_command"],
		"fight": ["escape_from_the_empire", "music_battle"]
	},
}

static var _table := {}
static var _scene := ""          # the kind of battle whose music is running ("" = a plain looped track)
static var _queue: Array = []    # the tracks that follow the one playing, in turn
static var _queue_at := 0
static var story_song: AudioStreamPlayer = null     # the song of the story scene that is on (StoryMusic)
static var _quiet := THEME_QUIET


static func music_table() -> Dictionary:
	if _table.is_empty():
		_table = MUSIC_DEFAULT
		if FileAccess.file_exists(MUSIC_TABLE):
			var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(MUSIC_TABLE))
			if d is Dictionary and (d as Dictionary).get("scenes") is Dictionary:
				_table = d
			else:
				push_warning("data/music.json doesn't read as JSON: using the built-in music table.")
	return _table


static func has_theme() -> bool:
	return has_track(THEME)


## Going into a battle. scene: "ground", "space" or "boarding" (the table
## above). cutscene: a loading cutscene is about to play (the gunship ride,
## the fleet pulling up), so the music fades in at full level;
## mission_music() takes it down afterwards. No cutscene: it comes in at the
## mission's level. With none of the scene's tracks on disk, battles play
## our own music_battle as they always did.
static func battle_music(cutscene: bool = false, scene: String = "ground") -> void:
	var sc: Dictionary = (music_table().get("scenes", {}) as Dictionary).get(scene, {})
	var lead := String(sc.get("lead", ""))
	var list: Array = []          # the scene's tracks that are on disk, the lead first
	for t in [lead] + (sc.get("tracks", []) as Array):
		if has_track(String(t)) and not list.has(String(t)):
			list.append(String(t))
	if list.is_empty():
		music("music_battle")
		return
	if _scene == scene and _music != null and is_instance_valid(_music):
		# The same battle's music is already running: only the level moves.
		music_level(THEME_LOUD if cutscene else _quiet, THEME_UP if cutscene else THEME_DOWN)
		return
	_won = ""
	_scene = scene
	_quiet = float(sc.get("level", THEME_QUIET))
	_queue = list
	_queue_at = 1
	_start(String(list[0]), THEME_LOUD if cutscene else _quiet, THEME_IN if cutscene else THEME_DOWN, list.size() == 1)


## A scene that isn't a battle but has a list of its own in the table (v0.55:
## the title screen): its tracks in turn at its level, or `fallback` looped
## if none of them is on disk.
static func scene_music(scene: String, fallback: String) -> void:
	var sc: Dictionary = (music_table().get("scenes", {}) as Dictionary).get(scene, {})
	for t in [sc.get("lead", "")] + (sc.get("tracks", []) as Array):
		if has_track(String(t)):
			battle_music(false, scene)
			return
	music(fallback)


## A battle is won (v0.55): the victory track plays once through, wherever
## the game goes next; the music asked for meanwhile (the hub's) waits and
## follows it. Nothing happens if the table has no victory track on disk.
static func victory_music() -> void:
	var sc: Dictionary = (music_table().get("scenes", {}) as Dictionary).get("victory", {})
	for t in [sc.get("lead", "")] + (sc.get("tracks", []) as Array):
		if has_track(String(t)):
			_scene = ""
			_queue = []
			_won = String(t)
			_after = []
			_start(_won, float(sc.get("level", -10.0)), 0.6, false)
			return


## A story scene starts music of its own: the victory track gives way.
static func victory_over() -> void:
	if _won != "":
		_next_track()


static var _won := ""            # the victory track while it plays out
static var _after: Array = []    # [name, dB, fade]: the music asked for meanwhile


## Loading is done and the mission starts: the music sinks under the fight.
static func mission_music() -> void:
	if _scene != "":
		music_level(_quiet, THEME_DOWN)


## A scene's track has played out: the next one, at the level it is at now.
static func _next_track() -> void:
	if _won != "":
		# The victory has played out: on to the music that was waiting.
		_won = ""
		var next := _after if _after.size() == 3 else ["music_hub", -10.0, 2.0]
		_after = []
		music(String(next[0]), float(next[1]), float(next[2]))
		return
	if _scene == "" or _queue.is_empty():
		return
	var name := String(_queue[_queue_at % _queue.size()])
	_queue_at += 1
	_start(name, _music_db, NEXT_IN, _queue.size() == 1)


## Engine sounds: a cutscene plays these lower while the music is up.
const ENGINES := ["gunship_ride", "laat_pass", "v19_pass", "cruiser_pass", "hyper_in", "hyper_out",
	"laat_out", "laat_start", "shuttle_in", "shuttle_start", "shuttle_leave", "shuttle_land"]


## How far a cutscene's engines step back for the music, in dB (0 or less):
## all the way while a battle's music is up at its cutscene level, not at
## all once it has sunk under the mission or when there is no such music.
## A loop asks every frame and follows the music's own fade, so nothing
## jumps. settled: for a one-shot, by the level the music is at or is heading
## for, whichever is louder: a fly-by as the theme fades in is already held
## back, and so is one that starts just as it begins to sink (v0.55: thunder
## and a V-19 pass came in at full as the landing ended, over the theme).
##
## A story scene's song counts too, all the way from its first note: in the
## opening the Mixoo-1's engines were 15 to 20 dB over the song that comes up
## with her (Casper, Dec 23: "The music doesn't really fade in when the Mixoo-1
## comes into the cutscene during the opening").
static func duck(settled: bool = false, fx: bool = false) -> float:
	if story_song != null and is_instance_valid(story_song):
		var up := 1.0 if settled else clampf(inverse_lerp(-30.0, StoryMusic.PICTURE, story_song.volume_db), 0.0, 1.0)
		return (THEME_DUCK_FX if fx else THEME_DUCK) * up
	if _scene == "" or _music == null or not is_instance_valid(_music) or _quiet > THEME_LOUD - 0.5:
		return 0.0
	var at := _music.volume_db
	if settled:
		at = maxf(at, _music_db)
	return (THEME_DUCK_FX if fx else THEME_DUCK) * clampf(inverse_lerp(_quiet, THEME_LOUD, at), 0.0, 1.0)


## A story scene's [music ...] cue that the table gives to one of our
## tracks (looped), or null to play the cue's own file. The table names one
## track or a list, and the first that is on disk plays.
static func story_stream(cue: String) -> AudioStream:
	return goes_round(track_stream(story_track(cue)))


static func story_track(cue: String) -> String:
	var t: Variant = (music_table().get("story", {}) as Dictionary).get(cue, "")
	for name in (t if t is Array else [t]):
		if has_track(String(name)):
			return String(name)
	return ""


## A copy of a song that starts again when it ends. (Its own loop switch: a
## battle may be playing the same track through.)
static func goes_round(s: AudioStream) -> AudioStream:
	if s == null:
		return null
	s = s.duplicate()
	if s is AudioStreamOggVorbis:
		(s as AudioStreamOggVorbis).loop = true
	elif s is AudioStreamMP3:
		(s as AudioStreamMP3).loop = true
	return s
