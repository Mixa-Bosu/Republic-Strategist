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

static var _cache := {}
static var _music: AudioStreamPlayer
static var _music_name := ""
static var muted := false


static func stream(name: String) -> AudioStream:
	if not _cache.has(name):
		var path := DIR + name + ".wav"
		_cache[name] = load(path) if ResourceLoader.exists(path) else null
	return _cache[name]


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
	p.stream = s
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
	p.stream = s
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


## Background music: one track at a time, looped, with a short crossfade.
## Tracks in assets/audio/music/ were composed for this game (synthesised).
static func music(name: String, volume_db: float = -10.0) -> void:
	if name == _music_name:
		return
	var root := _root()
	if root == null:
		return
	_music_name = name
	var path := MUSIC_DIR + name + ".ogg"
	var old := _music
	_music = null
	if old and is_instance_valid(old):
		var tw := old.create_tween()
		tw.tween_property(old, "volume_db", -60.0, 1.2)
		tw.tween_callback(old.queue_free)
	if name == "" or not ResourceLoader.exists(path):
		return
	var s: AudioStream = load(path)
	if s is AudioStreamOggVorbis:
		(s as AudioStreamOggVorbis).loop = true
	var p := AudioStreamPlayer.new()
	p.stream = s
	p.volume_db = -60.0
	root.add_child.call_deferred(p)
	p.ready.connect(func():
		p.play()
		var tw := p.create_tween()
		tw.tween_property(p, "volume_db", volume_db, 2.0), CONNECT_ONE_SHOT)
	_music = p
