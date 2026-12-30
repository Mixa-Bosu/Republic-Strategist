class_name RunWorks
extends RefCounted
## The works inside one of the engineers' charges, without how they look
## (RunTin) and without the man at them (RunDefuse): a clock that runs off,
## rings that turn on it one after the other, each with a notch and a sprung pin
## over it, and wires that cross, of which one goes to the detonator.
##
##   var w := RunWorks.new("post", 3, seed)      wire: pins, board: wires, post: both
##   w.start()   w.tick(dt)   w.press()   w.cut(i)
##
## How hard it is goes from 0 to 5. Angles are clockwise from the top.

signal ticks()                    ## the clock, once a beat
signal sets(i: int)               ## that pin is in
signal slips(i: int)              ## it came down on the rim and is back up
signal snips(i: int, right: bool)
signal stops()                    ## all done: it stands still

const PINS := {"wire": [2, 2, 2, 3, 3, 3], "board": [0, 0, 0, 0, 0, 0], "post": [2, 2, 2, 2, 3, 3]}
const WIRES := {"wire": [0, 0, 0, 0, 0, 0], "board": [2, 3, 3, 4, 5, 5], "post": [2, 2, 3, 4, 4, 5]}
const SECS := {"wire": [18.0, 16.0, 14.0, 13.0, 11.0, 9.0], "board": [13.0, 11.5, 10.0, 9.0, 8.0, 7.0], "post": [22.0, 20.0, 17.5, 16.0, 14.5, 13.0]}
const SLOW := 1.75                ## radians a second: the first ring of the first one
const FAST := 2.75                ## ... and of the last one
const QUICKER := [1.0, 1.22, 1.42]  ## every ring turns faster than the one before it
const SLACK := [0.075, 0.095, 0.130]  ## radians: how far off the pin still finds the notch
const HOLDS := 0.10               ## seconds a pin is held down on the rim before it's back up
const LATE := 0.05                ## seconds: so long after the notch has gone by it still falls in
const AGAIN := 0.34               ## seconds after a slip until one can press again
const REST := 0.40                ## seconds from one pin that is in to the next ring that turns
const COSTS := 2.0                ## seconds, a slip
const LAST := 1.3                 ## seconds that are left after the wrong wire
const HURRY := 4.0                ## seconds: from here on it ticks faster and faster

var kind := "wire"
var hard := 0
var pins := 0
var wires := 0
var secs := 18.0                  ## all it had
var left := -1.0                  ## seconds left; -1: it doesn't run yet
var angle: Array[float] = []      ## of each ring's notch
var speed: Array[float] = []
var at: Array[float] = []         ## where each pin is
var into: Array[bool] = []        ## which are in
var ring := 0                     ## the one that turns
var goes_to: Array[int] = []      ## wire (by its place on the clock) -> its place at the other end
var lane: Array[int] = []         ## ... and the place it goes through half way
var live := 0                     ## the wire that goes to the detonator
var gone: Array[int] = []         ## the wires that are cut
var wrong := false
var done := false
var pressed := -1.0               ## seconds since the pin went down on the rim
var rest := 0.0                   ## seconds until the next ring turns
var beat := 0
var _beat := 0.0
var _wait := 0.0
var _rng := RandomNumberGenerator.new()


func _init(what: String, how_hard: int, seed_v: int) -> void:
	kind = what
	hard = clampi(how_hard, 0, 5)
	_rng.seed = seed_v
	pins = PINS[kind][hard]
	wires = WIRES[kind][hard]
	secs = SECS[kind][hard]
	for i in pins:
		at.append([-0.46, 0.46][i] if pins == 2 else [-0.58, 0.0, 0.58][i])
		# They turn the way a clock does, so that the notch doesn't come from under his hand; the
		# last one goes the other way, but for the easy ones.
		var way := -1.0 if i == pins - 1 and hard > 0 else 1.0
		speed.append(way * lerpf(SLOW, FAST, hard / 5.0) * float(QUICKER[i]))
		angle.append(at[i] - signf(way) * _rng.randf_range(2.2, 4.4))
		into.append(false)
	_tangle()


## Which wire goes where: never straight up for the live one, and they all cross.
func _tangle() -> void:
	if wires == 0:
		return
	for go in 60:
		goes_to.assign(_shuffled())
		lane.assign(_shuffled())
		live = _rng.randi() % wires
		if (wires == 2 or absi(goes_to[live] - live) >= 1) and crossings() >= wires - 1 and crossings_of(live) >= mini(wires - 1, 2):
			return


func _shuffled() -> Array:
	var out := range(wires)
	for i in range(wires - 1, 0, -1):
		var k := _rng.randi_range(0, i)
		var v: int = out[i]
		out[i] = out[k]
		out[k] = v
	return out


## How often that wire crosses the others.
func crossings_of(i: int) -> int:
	var n := 0
	for k in wires:
		if k != i:
			n += int((i < k) != (lane[i] < lane[k])) + int((lane[i] < lane[k]) != (goes_to[i] < goes_to[k]))
	return n


func crossings() -> int:
	var n := 0
	for i in wires:
		n += crossings_of(i)
	return n / 2


func start() -> void:
	if left < 0.0:
		left = secs


## What there is to do: "pins", "wires" or nothing.
func step() -> String:
	if done or wrong:
		return ""
	return "pins" if ring < pins else "wires" if wires > 0 else ""


## Seconds from one beat to the next.
func pace() -> float:
	return 0.5 if left > HURRY else lerpf(0.11, 0.40, clampf(left / HURRY, 0.0, 1.0))


## Returns true when the time is up.
func tick(dt: float) -> bool:
	if left < 0.0 or done:
		return false
	left -= dt
	_beat -= dt
	if _beat <= 0.0:
		_beat = pace()
		beat += 1
		ticks.emit()
	if left <= 0.0:
		left = 0.0
		return true
	if ring >= pins or wrong:
		return false
	_wait = maxf(0.0, _wait - dt)
	rest = maxf(0.0, rest - dt)
	if rest > 0.0:
		return false
	angle[ring] = wrapf(angle[ring] + speed[ring] * dt, -PI, PI)
	if pressed >= 0.0:
		pressed += dt
		if absf(off()) <= float(SLACK[ring]):
			_goes_in()
		elif pressed > HOLDS:
			_slips()
	return false


## How far the notch still has to go to the pin that is next (less than nothing: it's past it).
func off() -> float:
	return angle_difference(angle[ring], at[ring]) * signf(speed[ring])


## Down with the pin that is next.
func press() -> void:
	if step() != "pins" or pressed >= 0.0 or left < 0.0 or rest > 0.0 or _wait > 0.0:
		return
	if off() < 0.0 and -off() <= float(SLACK[ring]) + absf(speed[ring]) * LATE:
		_goes_in()
		return
	pressed = 0.0


func _goes_in() -> void:
	var i := ring
	into[i] = true
	angle[i] = at[i]
	pressed = -1.0
	rest = REST
	ring += 1
	sets.emit(i)
	if step() == "":
		_stops()


func _slips() -> void:
	pressed = -1.0
	_wait = AGAIN
	left = maxf(0.05, left - COSTS)
	slips.emit(ring)


## The cutters go through that wire.
func cut(i: int) -> void:
	if step() != "wires" or i in gone or i < 0 or i >= wires:
		return
	gone.append(i)
	if i == live:
		snips.emit(i, true)
		_stops()
		return
	wrong = true
	left = minf(left, LAST)
	snips.emit(i, false)


func _stops() -> void:
	done = true
	stops.emit()
