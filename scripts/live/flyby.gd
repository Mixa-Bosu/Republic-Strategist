class_name Flyby
extends Node
## What flies over your head can be heard: it comes, goes past and is gone.
## Casper (Dec 28): "theres not enough traffic flying overhead, i cant hear it".
## Each kind has a few recordings of a whole pass, whose loudest moment is known
## (PEAK): the sound is started just so far ahead that this moment falls where
## the ship is nearest to your ears, and it comes from where the ship is.
##
##   Flyby.on(ship, "speeder")           once, when a ship that will move is made: speeder, van, hauler, sky
##   Flyby.lanes(place, lanes, 6.0)      the lights in the lanes over the towers ([[from, to, ..], ..]): one every so many seconds
##
## Made by strategist/sounds/overhaul/christophsis/traffic.py, which also writes the peaks.

## near: how far off it was "recorded" (at that distance it is as loud as its file); reach: further off than that it is silent.
const KINDS := {
	"speeder": {"file": "speeder_pass", "near": 8.0, "reach": 40.0},
	"van": {"file": "van_pass", "near": 9.0, "reach": 45.0},
	"hauler": {"file": "hauler_pass", "near": 23.0, "reach": 90.0},
	"sky": {"file": "sky_pass", "near": 48.0, "reach": 130.0, "db": 3.0},
}
## Seconds from the start of a file to its loudest moment.
const PEAK := {"speeder_pass_1": 3.92, "speeder_pass_2": 3.51, "speeder_pass_3": 4.16, "van_pass_1": 5.15, "van_pass_2": 5.05,
	"hauler_pass_1": 7.97, "hauler_pass_2": 7.18, "sky_pass_1": 5.83, "sky_pass_2": 5.47, "sky_pass_3": 5.87, "sky_pass_4": 7.31}
const AT_ONCE := 3               # so many at a time, all kinds together
const APART := 1.3               # seconds between two that start

static var _playing: Array = []
static var _hold: SceneTreeTimer
static var _last_file := {}

var kind := "speeder"
var _ship: Node3D
var _p: AudioStreamPlayer3D
var _file := ""
var _was := Vector3.INF
var _v := Vector3.ZERO
var _done := false               # this pass has had its sound (or came too late for one)


static func on(ship: Node3D, what := "speeder") -> Flyby:
	var f := Flyby.new()
	f.name = "Flyby"
	f.kind = what
	f._ship = ship
	ship.add_child(f)
	return f


static func lanes(up: Node3D, ways: Array, every := 6.0) -> Node:
	var l := Lanes.new()
	l.name = "LaneSounds"
	l.ways = ways
	l.every = every
	up.add_child(l)
	return l


func _process(delta: float) -> void:
	if delta <= 0.0 or not is_instance_valid(_ship) or not _ship.is_inside_tree():
		return
	var at := _ship.global_position
	var step := (at - _was) / delta if _was != Vector3.INF else Vector3.ZERO
	_was = at
	if not _ship.is_visible_in_tree() or step.length() > 90.0:
		_v = Vector3.ZERO
		_done = false
		_leave()
		return
	_v = step if _v == Vector3.ZERO else _v.lerp(step, minf(1.0, delta * 6.0))
	var s2 := _v.length_squared()
	var ear := _ear()
	if s2 < 9.0 or ear == null:
		return
	var rel := at - ear.global_position
	var in_s := -rel.dot(_v) / s2                      # seconds till it is nearest
	if _p != null and is_instance_valid(_p):
		# (a little faster or slower, if it takes a bend)
		var left := float(PEAK[_file]) - _p.get_playback_position()
		if left > 0.4 and in_s > 0.4:
			_p.pitch_scale = lerpf(_p.pitch_scale, clampf(left / in_s, 0.93, 1.08), minf(1.0, delta * 1.5))
		return
	if in_s < -2.0:
		_done = false                                    # (it may turn round and come back)
	if _done or in_s <= 0.0:
		return
	var how: Dictionary = KINDS[kind]
	if _file == "":
		_file = _pick(String(how.file))
	var early := float(PEAK[_file]) - in_s
	if early < 0.0:
		return
	_done = true
	var near := (rel + _v * in_s).length()
	# Half of it gone already (the picture changed, or the story began here): better none than one that breaks in.
	if near > float(how.reach) or early > float(PEAK[_file]) * 0.7 or not _room():
		_file = ""
		return
	_start(early, clampf(-17.0 * log(near / float(how.near)) / log(10.0), -14.0, 2.0) + float(how.get("db", 0.0)))


func _start(from: float, db: float) -> void:
	var s := Sfx.stream(_file)
	if s == null or Sfx.muted:
		return
	_p = AudioStreamPlayer3D.new()
	_p.stream = s
	_p.attenuation_model = AudioStreamPlayer3D.ATTENUATION_DISABLED    # (far and near are in the recording)
	_p.volume_db = db if from < 0.3 else -50.0
	_p.max_db = 6.0
	_p.panning_strength = 1.2
	_ship.add_child(_p)
	_p.finished.connect(_over)
	_p.play(from)
	if from >= 0.3:
		_p.create_tween().tween_property(_p, "volume_db", db, 0.7).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	_playing.append(_p)
	_hold = get_tree().create_timer(APART, false)


func _over() -> void:
	if _p != null and is_instance_valid(_p):
		_playing.erase(_p)
		_p.queue_free()
	_p = null
	_file = ""


func _leave() -> void:
	if _p != null and is_instance_valid(_p):
		_playing.erase(_p)
		Sfx.fade_out(_p, 0.6)
	_p = null
	_file = ""


func _exit_tree() -> void:
	_playing.erase(_p)


func _ear() -> Node3D:
	var v := _ship.get_viewport()
	var l := v.get_audio_listener_3d()
	return l if l != null else v.get_camera_3d()


static func _room() -> bool:
	_playing = _playing.filter(func(p): return is_instance_valid(p) and not (p as Node).is_queued_for_deletion())
	return _playing.size() < AT_ONCE and (_hold == null or _hold.time_left <= 0.0)


## One of its recordings, never the same twice in a row.
static func _pick(name: String) -> String:
	var all: Array = PEAK.keys().filter(func(k: String): return k.begins_with(name) and k != _last_file.get(name, ""))
	_last_file[name] = all[randi() % all.size()]
	return _last_file[name]


## The lanes are only lights: now and then one of them has a voice, so that
## something always goes by up there.
class Lanes extends Node:
	var ways: Array = []
	var every := 6.0
	var speed := 22.0
	var _next := 1.0
	var _up_there: Array = []        # [node, seconds left]

	func _process(delta: float) -> void:
		for g: Array in _up_there.duplicate():
			g[1] -= delta
			(g[0] as Node3D).position += (g[2] as Vector3) * delta
			if g[1] <= 0.0:
				(g[0] as Node).queue_free()
				_up_there.erase(g)
		_next -= delta
		var up := get_parent() as Node3D
		if _next > 0.0 or up == null or not up.is_visible_in_tree():
			return
		_next = every * randf_range(0.7, 1.4)
		var cam := up.get_viewport().get_camera_3d()
		if cam == null or ways.is_empty():
			return
		var l: Array = ways[randi() % ways.size()]
		var ear := up.to_local(cam.global_position)
		var way := ((l[1] as Vector3) - (l[0] as Vector3)).normalized()
		var here := (l[0] as Vector3) + way * (ear - (l[0] as Vector3)).dot(way)      # (where it is nearest to you)
		var n := Node3D.new()
		up.add_child(n)
		n.position = here - way * speed * 7.6 + Vector3(0, randf_range(-3, 3), 0)
		Flyby.on(n, "sky")
		_up_there.append([n, 17.0, way * speed])
