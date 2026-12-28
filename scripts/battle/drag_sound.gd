class_name DragSound
extends RefCounted
## Something heavy pulled over a floor: one long scrape for as long as it
## moves. Casper (Dec 28, on Hunker pulling Wick out): "the noise so it isnt
## repeating and is one continuous drag until he stops". (It was a one second
## sound with a clack in it, set off once with every other heave.)
## It breathes a little with how fast it goes, and dies away when it stands.
##
##   var s := DragSound.new(node)   s.slide(metres a second, delta)   s.stop()

const TOP := 1.7                 # metres a second: as loud as it gets
const LEAST := 0.15              # slower than this it doesn't start
const BREATHES := 0.15           # how much of its speed one hears (0: none; more than this sounds like pull after pull)
const DIES := 0.45               # seconds

var _on: Node3D
var _p: AudioStreamPlayer3D
var _top := 0.0                  # dB
var _db := 0.0
var _seen := 0                   # the frame it last moved in


func _init(on: Node3D, volume_db := 0.0) -> void:
	_on = on
	_top = volume_db


## Once a frame while it is on its way.
func slide(speed: float, delta: float) -> void:
	_seen = Engine.get_process_frames()
	if not is_instance_valid(_p):
		_p = null
		if speed < LEAST or Sfx.muted or not is_instance_valid(_on):
			return
		_db = _top - 24.0
		_p = Sfx.loop_at("drag_loop", _on, _db, 18.0, 0.0)
		if _p == null:
			return
		if _p.is_inside_tree():
			# (seek() does nothing before the first physics frame of it)
			_p.stop()
			_p.play(randf() * _p.stream.get_length())
			_p.get_tree().process_frame.connect(_look)
	_p.stream_paused = not _p.is_visible_in_tree()
	var k := clampf(speed / TOP, 0.02, 1.0)
	_db = lerpf(_db, _top + BREATHES * linear_to_db(k), 1.0 - exp(-14.0 * delta))
	_p.volume_db = _db
	# (Close by it is this lid one hears, not the volume: they go together.)
	_p.max_db = _db + 3.0
	_p.pitch_scale = lerpf(0.98, 1.02, k)


func stop() -> void:
	if is_instance_valid(_p):
		if _p.is_inside_tree() and _p.get_tree().process_frame.is_connected(_look):
			_p.get_tree().process_frame.disconnect(_look)
		_p.stream_paused = not _p.is_visible_in_tree()
		Sfx.fade_out(_p, DIES)
	_p = null


## With a menu over the story nothing moves, and nothing scrapes.
func _look() -> void:
	if is_instance_valid(_p) and Engine.get_process_frames() > _seen + 1:
		_p.stream_paused = true
