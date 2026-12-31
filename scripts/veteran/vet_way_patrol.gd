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

## Who they are: what it is, how far behind the first one and how far in from
## its lane it walks, where in its step it starts, how much it looks about, how
## it walks ("" = the crouch it fights in, its blaster up), what it carries and
## how fast its feet go on that walk. No two are the same, so that they don't
## march in one line and in step.
const WHO := [["oom", 0.0, 0.45, 0.0, 0.25, "officer", "none", 1.0], ["b1", 1.9, 1.6, 0.37, 0.35, "", "", 1.55], ["b1", 4.1, 0.2, 0.71, 0.95, "slouch", "hang", 0.93]]
const FILE := [0.0, 1.9, 4.1]
const LINES := ["They are standing still.", "That is consistent with the curfew.", "The curfew is not until ten.", "Then they are early."]
const LINES_WALKS := ["That one is walking.", "Walking is permitted until ten.", "Should we tell it the time?", "It has not asked."]
## Where they stand before they come: round the corner of the square, where the
## street can't see them (x, z, which way it looks); and their way round it.
const WAITS := [[Vector3(-6.9, 0, -105.2), 62.0], [Vector3(-7.35, 0, -106.9), -20.0], [Vector3(-7.9, 0, -108.3), 128.0]]
const CORNER := [Vector3(-6.7, 0, -105.35), Vector3(-4.6, 0, -105.3), Vector3(-2.4, 0, -104.6)]
const MARCH := 1.14                       # they don't stroll: this much faster than one on a round

## One of them. The first sets the pace; the others keep roughly behind it,
## fall back a little, catch up again: no two of them ever step together.
class Marcher extends SoiWatch:
	var after: Marcher               # who it goes behind
	var gap := 0.0
	var nosy := 0.3                  # how far it turns its head, from one side of the street to the other
	var ready_ := false              # its blaster up, over the ground ahead
	var gait := ""                   # its own way of walking (DroidRig.strolls)
	var fast := 1.55                 # metres a second its feet go on it
	var phase := 0.0                 # where in its step it set off
	var _clock := 0.0
	var _clip := ""

	func _go(pace: float, dt: float) -> bool:
		_clock += dt
		var k := 1.0 + 0.05 * sin(_clock * 0.7 + phase * 9.0)
		if after != null:
			var want := gap + 0.45 * sin(_clock * 0.53 + phase * 17.0)
			k = clampf(1.0 + (after.position.z - position.z - want) * 0.42, 0.72, 1.3)
		var there: bool = super(pace * MARCH * k, dt)
		_head_to = nosy * (0.75 * sin(_clock * (0.9 + phase * 0.4) + phase * 5.0) + 0.25 * sin(_clock * 2.3 + phase * 11.0))
		return there

	func _pose(dt: float) -> void:
		super(dt)
		if rig == null or rig._player == null:
			return
		if gait != "" and rig._drive == "walk_forward":
			rig.drive(gait, clampf(speed / fast, 0.4, 1.7), 0.25)
		# (each clip from another place in it than the one beside it)
		if String(rig._player.current_animation) != _clip:
			_clip = rig._player.current_animation
			rig._player.seek(phase * rig._player.current_animation_length)
		if ready_ and rig.body != null and state == ROUND:
			# (it sweeps with its eyes, and the barrel comes after them)
			rig.body.aim_at = global_position + Vector3(sin(yaw + head * 0.45), 0, cos(yaw + head * 0.45)) * 6.0 + Vector3.UP * 0.55

var place: LivePlace
var town: VetPortTown
var droids: Array[Marcher] = []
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
		w.plants = true
		w.round_of([{"at": e[0], "look": e[1]}])
		w._look = deg_to_rad(float(e[1]))
		w._scan = i * 1.7
		w.tick(0.01)
		guards.append(w)
		i += 1


## Off they go, on that side of the street.
func start(side := 1.0) -> void:
	waits()
	if droids.is_empty():
		return
	lane = 1.05 * side
	walking = true
	_t = 0.0
	for i in droids.size():
		var w := droids[i]
		w._i = 1
		w._path = _road_of(i, w.position)
		w._to_state(SoiWatch.ROUND)


## They are there, round the corner, and nobody in the street sees them yet.
func waits() -> void:
	if not droids.is_empty() or over:
		return
	for i in 3:
		var e: Array = WHO[i]
		var w := Marcher.new()
		w.setup(e[0])
		place.add_child(w)
		w.plants = true
		w.floor_at = town.floor_at
		w.after = droids[0] if i > 0 else null
		w.gap = e[1]
		w.phase = e[3]
		w.nosy = e[4]
		w.ready_ = e[5] == ""
		w.gait = w.rig.strolls(e[5], e[6]) if e[5] != "" and w.rig != null else ""
		w.fast = e[7]
		var x := _beside(i)
		w.round_of([{"at": WAITS[i][0], "wait": 999.0, "look": WAITS[i][1]}, {"at": Vector3(x, 0, -48.0 - FILE[i]), "wait": 999.0, "look": 0.0}], false)
		w._path = []
		w._wait = INF
		w._look = deg_to_rad(float(WAITS[i][1]))
		w.yaw = w._look
		w._to_state(SoiWatch.STOP)
		w._place()
		w._scan = i * 2.1
		w.stepped.connect(func(d: SoiWatch) -> void: Sfx.play_at("step_b1", d, -9.0, 0.08))
		droids.append(w)


## How far from the middle of the street it keeps.
func _beside(i: int) -> float:
	return lane - signf(lane) * float(WHO[i][2])


## Its way up the street from there: not along a ruler.
func _road_of(i: int, from: Vector3) -> Array:
	var x := _beside(i)
	var out: Array = []
	if from.z < -103.6:
		out = CORNER.filter(func(p: Vector3) -> bool: return p.x > from.x + 0.1)
	var z := maxf(from.z, -106.5) + 7.0
	var end: float = -48.0 - FILE[i]
	while z < end - 4.0:
		out.append(Vector3(x + 0.16 * sin(z * 0.31 + i * 2.2) + 0.08 * sin(z * 0.83 + i * 4.1), 0, z))
		z += 4.5
	out.append(Vector3(x, 0, end))
	return out


## They keep to that side (1 = the right-hand one as you come from the port).
func over_to(side: float) -> void:
	lane = 1.05 * side
	for i in droids.size():
		var w := droids[i]
		if not w._path.is_empty():
			w._path = _road_of(i, w.position)


func near(at: Vector3) -> float:
	var best := INF
	for w in droids:
		best = minf(best, w.position.distance_to(at))
	return best


## Would you see it go?
func _seen(w: Marcher) -> bool:
	var c := place.get_viewport().get_camera_3d() if place.is_inside_tree() else null
	var at := w.global_position + Vector3(0, 1.0, 0)
	return c != null and c.global_position.distance_to(at) < 75.0 and c.is_position_in_frustum(at)


## `eye`: where you are, for who is worth moving.
func tick(delta: float, eye: Vector3) -> void:
	for w in guards:
		var d := w.position.distance_to(eye)
		w.visible = d < 62.0
		w.process_mode = Node.PROCESS_MODE_INHERIT if d < 42.0 else Node.PROCESS_MODE_DISABLED
		if d < 42.0:
			w.tick(delta)
	if not walking:
		if not droids.is_empty() and droids[0].position.distance_to(eye) < 62.0:
			for w in droids:
				w.tick(delta)
		return
	_t += delta
	if _was != Vector3.INF:
		_goes = lerpf(_goes, ((eye - _was) * Vector3(1, 0, 1)).length() / maxf(delta, 0.001), 1.0 - exp(-2.0 * delta))
	_was = eye
	for w in droids:
		w.tick(delta)
	if says.is_valid() and _said < LINES.size():
		var first := droids[0]
		var by := first.position.z - eye.z
		if by > -3.5 and _t > 1.0:
			if _said == 0:
				_lines = LINES if _goes < 0.35 else LINES_WALKS
			says.call(_lines[_said], _said)
			_said += 1
			_t = -[2.6, 3.0, 2.8, 3.0][_said - 1]
	if droids[0].state == SoiWatch.STOP and (eye.z < -72.0 or droids[0].position.distance_to(eye) > 30.0) and not droids.any(_seen):
		# (up at the gate, where they belong)
		walking = false
		over = true
		var life: VetPortLife = place.get("life")
		for w in droids:
			if life != null:
				life.others.erase(w)
			w.queue_free()
		droids.clear()
