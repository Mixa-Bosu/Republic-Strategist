class_name VetTorch
extends RefCounted
## A cutting torch at work, heard from inside the lift: through the floor or
## through the roof. Casper (Dec 28): "Theres no sound from the inside of the
## elevator being cut from below". (There was one, 20 dB under the voices.)
## It bites with a bang, roars, steps back while somebody talks, and after half
## a minute one is used to it; near the end it comes up again.
##
##   var t := VetTorch.new("torch_below", node, -4.0)   t.tick(delta)   t.wake()   t.stop(0.3)
## (torch_below, torch_above, torch_open: strategist/sounds/overhaul/christophsis/lift.py)

const TALK := -5.5               # dB down while somebody speaks
const USED := [16.0, 40.0]       # seconds: from when to when one gets used to it...
const USED_DB := -5.0            # ... and by how much

var base := -4.0
var first := 0.0                 # dB louder than that when it starts, for three seconds
var used := false
var _p: AudioStreamPlayer3D
var _t := 0.0
var _talk := 0.0                 # 0 nobody, 1 somebody
var _hold := 0.0
var _db := -46.0


func _init(file: String, at: Node3D, db: float, louder_first := 0.0, get_used := false) -> void:
	base = db
	first = louder_first
	used = get_used
	_p = Sfx.loop_at(file, at, _db, 2.0, 18.0)


func tick(delta: float) -> void:
	if _p == null or not is_instance_valid(_p):
		return
	_t += delta
	_hold = 0.45 if Voice.talking() else _hold - delta
	_talk = move_toward(_talk, 1.0 if _hold > 0.0 else 0.0, delta / (0.2 if _hold > 0.0 else 1.1))
	var to := base + TALK * _talk + first * (1.0 - smoothstep(2.4, 4.2, _t))
	if used:
		to += USED_DB * smoothstep(float(USED[0]), float(USED[1]), _t)
	_db = lerpf(_db, to, 1.0 - exp(-delta * 4.5))
	_p.volume_db = _db


## As loud as at the start again.
func wake() -> void:
	_t = 0.0


func stop(secs := 0.3) -> void:
	if _p != null and is_instance_valid(_p):
		Sfx.fade_out(_p, secs)
	_p = null
