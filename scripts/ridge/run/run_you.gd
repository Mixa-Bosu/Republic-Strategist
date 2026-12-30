class_name RunYou
extends RefCounted
## You, as the droids see you: where you are, what of you sticks out, how much
## you have taken.

const HEAL_AFTER := 2.8
const HEAL := 0.3                # per second
const SLOWLY := 0.45             # ... that much of it while he fights with his hands

var walk: RunWalk
var hurt := 0.0                  ## 1: down
var since := 9.0                 ## seconds since the last one
var out := false                 ## you can't be hit now (a ladder, the black)
var fists := false               ## he has no rifle
var noise := 0.0                 ## how far off you can be heard, metres; it dies down


func _init(w: RunWalk) -> void:
	walk = w


var pos: Vector3:
	get:
		return walk.pos


var low: bool:
	get:
		return walk.low


func alive() -> bool:
	return hurt < 1.0


func head() -> Vector3:
	return walk.eye().origin


## The middle of what one aims at.
func chest() -> Vector3:
	return walk.pos + Vector3(0.0, walk.tall - 0.36, 0.0) + Vector3(cos(walk.yaw), 0.0, -sin(walk.yaw)) * walk.lean * 0.3


func tick(dt: float) -> void:
	since += dt
	noise = maxf(0.0, noise - dt * 30.0)
	if since > HEAL_AFTER * (1.0 if not fists else 1.6) and alive():
		hurt = move_toward(hurt, 0.0, HEAL * dt * (1.0 if not fists else SLOWLY))
