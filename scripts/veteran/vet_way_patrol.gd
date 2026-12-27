class_name VetWayPatrol
extends RefCounted
## Three droids who come down the street once, on the other side from where you
## are, while everybody stands still by a wall. And the ones at the barricade,
## who only stand there.
##
##   var p := VetWayPatrol.new(place, town)
##   p.start()              they come out of the square, up the street to the gate
##   p.tick(delta)
##   p.near(at)             how far the nearest of them is

const FILE := [0.0, 1.5, 3.1]             # how far behind the first one each walks
const LINES := ["They are standing still.", "That is consistent with the curfew.", "The curfew is not until ten.", "Then they are early."]
const LINES_WALKS := ["That one is walking.", "Walking is permitted until ten.", "Should we tell it the time?", "It has not asked."]
const MARCH := 1.24                       # they don't stroll: this much faster than one on a round

## Three in step with where they're going.
class Marcher extends SoiWatch:
	func _go(pace: float, dt: float) -> bool:
		return super(pace * MARCH, dt)

var place: LivePlace
var town: VetPortTown
var droids: Array[SoiWatch] = []
var guards: Array[SoiWatch] = []
var walking := false
var over := false
var lane := 1.05
var says := Callable()                     # (line, which of them) -> void
var _t := 0.0
var _said := 0
var _lines: Array = LINES
var _was := Vector3.INF
var _goes := 0.0                           # how fast you've been going lately


func _init(to: LivePlace, on: VetPortTown) -> void:
	place = to
	town = on
	var i := 0
	for e: Array in VetWayCourt.GUARDS:
		var w := SoiWatch.new().setup("b1")
		place.add_child(w)
		w.round_of([{"at": e[0], "look": e[1]}])
		w._look = deg_to_rad(float(e[1]))
		w._scan = i * 1.7
		w.tick(0.01)
		guards.append(w)
		i += 1


func start(side := 1.0) -> void:
	lane = 1.05 * side
	walking = true
	_t = 0.0
	for i in 3:
		var w := Marcher.new()
		w.setup("b1")
		place.add_child(w)
		w.floor_at = town.floor_at
		var x := lane + (0.22 if i == 1 else 0.0)
		w.round_of([Vector3(x, 0, -100.5 - FILE[i]), {"at": Vector3(x, 0, -48.0 - FILE[i]), "wait": 999.0, "look": 0.0}], false)
		w._scan = i * 2.1
		w.stepped.connect(func(d: SoiWatch) -> void: Sfx.play_at("step_b1", d, -9.0, 0.08))
		droids.append(w)


## They keep to that side (1 = the right-hand one as you come from the port).
func over_to(side: float) -> void:
	lane = 1.05 * side
	for i in droids.size():
		var w := droids[i]
		if not w._path.is_empty():
			var x := lane + (0.22 if i == 1 else 0.0)
			w._path = [Vector3(x, 0, minf(w.position.z + 7.0, -49.0 - FILE[i])), Vector3(x, 0, -48.0 - FILE[i])]


func near(at: Vector3) -> float:
	var best := INF
	for w in droids:
		best = minf(best, w.position.distance_to(at))
	return best


## `eye`: where you are, for who is worth moving.
func tick(delta: float, eye: Vector3) -> void:
	for w in guards:
		var d := w.position.distance_to(eye)
		w.visible = d < 62.0
		w.process_mode = Node.PROCESS_MODE_INHERIT if d < 42.0 else Node.PROCESS_MODE_DISABLED
		if d < 42.0:
			w.tick(delta)
	if not walking:
		return
	_t += delta
	if _was != Vector3.INF:
		_goes = lerpf(_goes, ((eye - _was) * Vector3(1, 0, 1)).length() / maxf(delta, 0.001), 1.0 - exp(-2.0 * delta))
	_was = eye
	for w in droids:
		w.tick(delta)
	if says.is_valid() and _said < LINES.size():
		var first: SoiWatch = droids[0]
		var by := first.position.z - eye.z
		if by > -3.5 and _t > 1.0:
			if _said == 0:
				_lines = LINES if _goes < 0.35 else LINES_WALKS
			says.call(_lines[_said], _said)
			_said += 1
			_t = -[2.6, 3.0, 2.8, 3.0][_said - 1]
	if droids[0].state == SoiWatch.STOP and (eye.z < -72.0 or droids[0].position.distance_to(eye) > 30.0):
		# (up at the gate, where they belong)
		walking = false
		over = true
		for w in droids:
			w.queue_free()
		droids.clear()
