class_name FlightFlyer
extends RefCounted
## One droid fighter, or your wing pilot: where it is and what it is up to.
## FlightWorld moves them all with think().

enum {RUN, BREAK, JINK, DYING, SLEEP, FORM, LOOSE, AWAY, TOWED, TAIL, FLEE}
## RUN: at its prey, guns first. BREAK: off to one side, to come round again.
## JINK: shot at, throws itself about. SLEEP: folded up on a hull. FORM: beside
## its leader. LOOSE: circling, waiting its turn. AWAY: leaving the fight. TOWED: a dead one,
## drifting along for practice. TAIL: hangs on behind your wing pilot. FLEE: your wing
## pilot with one of those behind him.

var kind := "vulture"
var node: StarFighter               ## a ship of its own (your wing pilot), or null: one of many (MultiMesh)
var pilot: FlightSeat
var ours := false
var size := 1.25
var hp := 4.0
var full := 4.0
var pace := 1.0                     ## how fast it is beside its like
var aim := 0.022                    ## how wide its shots go (radians)
var rate := 1.0                     ## how often it shoots

var pos := Vector3.ZERO
var fwd := Vector3.BACK
var up := Vector3.UP
var speed := 22.0
var vel := Vector3.ZERO
var state := RUN
var t := 0.0
var wp := Vector3.ZERO
var prey: Variant                   ## a FlightFlyer, a friend's row, the player's ship, or null
var slot := Vector3.ZERO            ## FORM: where, seen from the leader
var gun := 0.0
var burst := 0
var spin := 0.0
var own := 0.0                      ## a number of its own, 0 to 1
var hot := 0.0                      ## just hit
var roll_t := -1.0
var roll_dir := 1.0
var from := Vector3.ZERO            ## its trail
var piece := -1
var last_way := Vector3.BACK
var last_t := -9.0
var called := false                 ## the wing pilot has said something about this one
var tag := ""
var tow := Vector3.ZERO             ## TOWED: what it goes round, how wide and how fast it does
var tow_r := 0.0
var tow_v := 0.0
var bite := 1.0                     ## TAIL: what each of its hits takes off him
var gone := false                   ## aboard the Mixoo-1 again (your wing pilot, badly hit)


func basis() -> Basis:
	var x := up.cross(fwd).normalized()
	return Basis(x, fwd.cross(x), fwd)


func alive() -> bool:
	return state != DYING and hp > 0.0


func awake() -> bool:
	return alive() and state != SLEEP
