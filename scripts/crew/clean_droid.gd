class_name CleanDroid
extends Node3D
## The cleaning droid: one small grey box on wheels that goes round the corridor
## and the rooms off it. It picks a spot, rolls there along a wall, looks left
## and right before a doorway, rubs at the floor for a while and thinks about
## the next one. Whoever comes its way has the way: it scurries to one side, or
## backs off from a boot, and waits till he's past.
##
## Where it can go is read off the rooms as they stand (DroidFloor), so a room
## that's new is one more room to clean.
## CommandRoom calls tick() once a frame, after the crew have taken their step.

enum {THINK, ROLL, CLEAN, AWAY, HOLD, TAIL}

const PAINT := "res://assets/ship/clean_droid"
const AXLE := 0.14             # its wheels, before and behind its middle
const TRACK := 0.06            # and to either side
const WHEEL := 0.03
const SPEED := 0.45            # m/s on its rounds
const BRISK := 0.62            # through a doorway
const DASH := 1.35             # out of somebody's way
const RUB := 0.25              # and as it cleans
const PICKS_UP := 1.1          # m/s2
const BRAKE := 0.75
const SPIN := 2.6              # rad/s
const LEAD := 0.26             # metres ahead of it that it steers for
const SOON := 2.6              # seconds it looks ahead for boots
const STEP := 0.3              # ... in steps of this
const NEAR_HIM := 0.60         # metres it keeps from where a man will walk
const NEAR_YOU := 0.66
const STILL_HIM := 0.52        # and from somebody who stands there
const LAYERS := 16             # lit like the corridor, where nothing else is known
## How much each room draws it; one that isn't here has 1.
const DRAWS := {"hall": 3.0, "bunk": 2.6, "lock": 1.8, "med": 1.3, "mess": 1.6, "war": 1.3}
const TALK_EVERY := 600.0      # seconds between two words about it
## What they say about it. "": anybody.
const SAYS := {
	"rook": ["Still behind me, is it?"],
	"finch": ["Four all, sir. I slipped."],
	"": ["Mind your feet, sir. It won't mind its own.", "It's done that bit, sir. It did that bit this morning."],
}

static var _paint: StandardMaterial3D

var room: Node3D               # the command room
var still := false             # (a test may have it stand)
var doing := THINK
var at := Vector2.ZERO
var yaw := 0.0
var speed := 0.0               # m/s, below 0 it backs
var spin := 0.0
var ground := DroidFloor.new() # where it can go
var _body := Node3D.new()      # all of it but its shade
var _shade: ShipShade
var _lit := 0
var _hum: AudioStreamPlayer3D
var _db := 0.0
var _loud := 0.0
var _jolt := 0.0
var _nod := 0.0                # radians it dips its nose as it brakes
var _nods := 0.0
var _y := 0.0
var _way := PackedVector2Array()
var _total := 0.0
var _gone := 0.0
var _gates: Array = []         # on this way: {from, mid, to, way, looked, open, waits}
var _through := {}             # the one it's in
var _asks := Vector3.INF       # the door that opens for it
var _goal := Vector2.INF
var _room := ""                # the room it's doing
var _more := 0                 # and how many spots of it are left
var _clock := 0.0
var _done := {}                # room's name -> when it was last there
var _steps: Array = []         # one after the other: ["turn", yaw], ["run", metres, m/s, facing], ["wait", s]
var _t := 0.0
var _ran := 0.0
var _wants := 0.0              # m/s and the way it wants to face, this moment
var _faces := 0.0
var _hurry := false
var _who: Array = []           # who's about: {at, path, near, still, you, m}
var _look_in := 0.0
var _rest_in := 8.0            # seconds on the move till it stops for a moment
var _flinch_in := 0.0
var _greet_in := 6.0
var _stuck := 0.0
var _jammed := 0
var _safe_for := 0.0
var _moved := {}               # a man's id -> when he last took a step
var _tucked := 0.0             # seconds it stays where it is, as there's no better place
var _looked_at := 0.0
var _balked := 0               # times running that somebody stood in its way
var _holds_up := 0.0           # seconds somebody has stood there for it
var _flees := false            # on a longer way out from before somebody's boots
var _tail := {}                # {m, left, trail}
var _tail_in := 90.0
var _pressed := 0.0            # seconds you've stood against it
var _soft := false             # ... so you may walk on
var _you_was := Vector3.INF
var _last := 0
var _lost := true              # it has to turn up somewhere again
var _says_in := 240.0
var _said := {}
var _seen_by := {}             # {m, left}: who looks at it just now
var _seen_in := 20.0


func setup(r: Node3D) -> void:
	room = r
	ground.room = r
	name = "CleanDroid"
	add_child(_body)
	_build(_body)
	_shade = ShipShade.lay(self, ShipShade.under(Transform3D.IDENTITY, Vector2(0.15, 0.40), 0.9))
	_shade.layers = (1 << 20) - 1
	_hum = RoomSound.spot("droid_roll", self, Vector3(0, 0.08, 0), 1.2, 7.0)
	if _hum != null:
		_db = _hum.volume_db
		_hum.volume_db = -80.0
	_stands_in_hall()


func _stands_in_hall() -> void:
	var p := CrewLife.annex(RoomDressing.HALL_X.x + 0.45, 10.6)
	at = Vector2(p.x, p.z)
	var out := RoomDressing.wall_out(RoomDressing.SIDE_WALL)
	yaw = atan2(out.x, out.z)
	_y = 0.012
	_lie()
	_light("hall")
	visible = true


## Its skin and the one lamp on its nose.
static func _build(body: Node3D) -> void:
	var skin := VetProps.put(body, "mouse_droid", Vector3.ZERO) as MeshInstance3D
	if _paint == null:
		_paint = (skin.mesh.surface_get_material(0) as StandardMaterial3D).duplicate()
		_paint.albedo_texture = load(PAINT + ".jpg")
		var orm := load(PAINT + "_orm.jpg") as Texture2D
		_paint.ao_texture = orm
		_paint.roughness_texture = orm
		_paint.metallic_texture = orm
	skin.material_override = _paint
	skin.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# (its nose slopes: 0.83 back for each metre up)
	var out := Vector3(0.0, 0.638, 0.770)
	var lens := LampKit.put(body, Transform3D(Basis(Vector3.RIGHT, out.cross(Vector3.RIGHT), out), Vector3(0.027, 0.178, 0.1385)),
		LampKit.stud(0.0085, Color("ffba6c"), 1.5, {"throw": 0.022, "strong": 0.16}))
	lens.name = "Lens"


# ---------------------------------------------------------------- once a frame

func tick(delta: float) -> void:
	var now := Time.get_ticks_msec()
	if not room._roam.on:
		away()
		return
	if _last > 0 and now - _last > CrewWalk.AWAY:
		_lost = true
	_last = now
	if ground.tick(delta):
		_looks_again()
	if ground.plan == null:
		visible = false
		return
	_mind_you(delta)
	if _lost:
		_turn_up()
	var left := minf(delta, 0.25)
	while left > 0.0001 and not still:
		var dt := minf(left, 0.034)
		left -= dt
		_live(dt)
	_lie()
	_show()
	_sound(delta)
	_noticed(delta)


## Out of the rooms altogether (a scene plays in them, or nobody's aboard yet).
func away() -> void:
	if _lost and not visible:
		return
	visible = false
	_lost = true
	_drop_all()
	_loud = 0.0
	if _hum != null:
		_hum.volume_db = -80.0


## While the ship gets ready (RoomWarm): in the corridor, so that its paint is known.
func warm(on: bool) -> void:
	if on:
		_stands_in_hall()
	_lost = true


## The rooms have changed: it carries on if it still can.
func _looks_again() -> void:
	if room._roam.closed(_where()) or not ground.is_free(at) and not _in_view(at):
		_lost = true
	elif not ground.is_free(at):
		_drop_all()
		_shuffles()
	elif _goal != Vector2.INF and not ground.is_free(_goal) or Array(_way).any(func(p): return not ground.is_free(p)):
		_drop_all()


func _exit_tree() -> void:
	ground.drop()


## Somewhere else, where you can't see it come from.
func _turn_up() -> void:
	_drop_all()
	_look_round(false)
	for i in 60:
		_room = _next_room()
		if _room == "":
			break
		var p: Vector2 = ground.spots[_room].pick_random()
		if not _in_view(p) and _safe(p):
			at = p
			yaw = ground.along_wall(p, randf() * TAU)
			speed = 0.0
			spin = 0.0
			_lost = false
			_lit = 0
			_steps = [["wait", randf_range(0.5, 6.0)]]
			return
	visible = false


func _in_view(p: Vector2) -> bool:
	if not room._roam.room_seen(CrewLife.room_at(_up(p))) or room._camera == null:
		return false
	var cam: Camera3D = room._camera
	return cam.global_position.distance_to(_up(p)) < 2.5 or cam.is_position_in_frustum(_up(p) + Vector3(0, 0.15, 0))


# ---------------------------------------------------------------- what it does

func _live(dt: float) -> void:
	_t += dt
	_clock += dt
	_rest_in -= dt if speed > 0.2 else 0.0
	_flinch_in -= dt
	_greet_in -= dt
	_tail_in -= dt
	_look_in -= dt
	if _look_in <= 0.0:
		_look_round()
		_look_in = 0.1 if _hurried() else 0.2
		_mind_them(_look_in)
	_wants = 0.0
	_faces = yaw
	_hurry = doing == AWAY or _flees
	if not _steps.is_empty():
		_take_step()
	else:
		match doing:
			THINK: _think()
			ROLL: _roll(dt)
			CLEAN: _thinks_about_it()
			AWAY: _hold()
			HOLD: _watch_him()
			TAIL: _follow(dt)
	_move(dt)


func _take_step() -> void:
	var s: Array = _steps[0]
	var over := false
	match s[0]:
		"wait":
			over = _t >= float(s[1])
		"turn":
			_faces = s[1]
			over = absf(angle_difference(yaw, s[1])) < 0.05 and absf(spin) < 0.4 or _t > 2.5
		"run":
			var left := absf(float(s[1])) - _ran
			_faces = s[3] if s.size() > 3 else yaw
			_wants = signf(s[1]) * minf(float(s[2]), sqrt(2.0 * (3.0 if _hurry else 0.6) * maxf(left, 0.0)) + 0.02)
			over = left < 0.012 or _stuck > (0.07 if _hurry else 0.25) or _t > 6.0
			if over and doing == AWAY:
				_look_in = 0.0
	if over:
		_steps.pop_front()
		_t = 0.0
		_ran = 0.0


func _do(steps: Array) -> void:
	_steps = steps
	_t = 0.0
	_ran = 0.0


## It turns and rolls as its wheels let it: never sideways, never at once.
func _move(dt: float) -> void:
	var off := angle_difference(yaw, _faces)
	var most := SPIN * (2.3 if _hurry else 1.0)
	spin = move_toward(spin, clampf(off * 7.0, -most, most), (34.0 if _hurry else 13.0) * dt)
	yaw = wrapf(yaw + spin * dt, -PI, PI)
	var want := _wants * clampf(1.25 - absf(off) / 0.55, 0.0, 1.0)
	var quick := 1.5 if absf(want) < absf(speed) or want * speed < 0.0 else PICKS_UP
	var was := speed
	speed = move_toward(speed, want, quick * (3.4 if _hurry else 1.0) * dt)
	var next := at + _ahead() * speed * dt
	if absf(speed) > 0.001 and not _fits(next):
		_stuck += dt
		speed = 0.0
	else:
		at = next
		_ran += absf(speed) * dt
		if absf(speed) > 0.02 or absf(_wants) < 0.02:
			_stuck = 0.0
	# (it dips its nose as it brakes)
	_nods += ((was - speed) / dt * 0.011 - _nod) * 260.0 * dt - _nods * 15.0 * dt
	_nod = clampf(_nod + _nods * dt, -0.03, 0.03)


func _fits(p: Vector2) -> bool:
	if not ground.lets_it(at, p):
		return false
	for w in _who:
		var him := _now(w)
		var d := him.distance_to(p)
		if d < (0.50 if w.you else 0.42) and d < him.distance_to(at):
			return false
	return true


func _drop_all() -> void:
	doing = THINK
	_do([])
	_leave_way()
	_goal = Vector2.INF
	_tail = {}


func _leave_way() -> void:
	_way = PackedVector2Array()
	_gates = []
	_through = {}
	_asks = Vector3.INF
	_flees = false


## On to the next spot, unless there's somebody to go after.
func _think() -> void:
	for i in 4:
		_goal = _next_spot()
		if _goal != Vector2.INF and _go_to(_goal):
			return
	_goal = Vector2.INF
	_do([["wait", randf_range(1.0, 2.5)]])


## It does a few spots in a room before it goes on to another.
func _next_spot() -> Vector2:
	if _more <= 0 or not ground.spots.has(_room) or room._roam.closed(_room):
		_room = _next_room()
		_more = randi_range(3, 5)
	var best := INF
	var out := Vector2.INF
	for i in 14 if _room != "" else 0:
		var p: Vector2 = ground.spots[_room].pick_random()
		if p.distance_to(at) < 0.8 or ground.narrow(p) or not _safe(p):
			continue
		var s := randf() + p.distance_to(at) * 0.25
		if s < best:
			best = s
			out = p
	if out == Vector2.INF:
		_more -= 1
	return out


## The one that draws it most and that it hasn't done for a while. The one
## you're in does, a little more than the others.
func _next_room() -> String:
	var draws := {}
	var all := 0.0
	var yours := CrewLife.room_at(room._walk.pos) if _you_here() else ""
	for k in ground.spots:
		if room._roam.closed(k):
			continue
		var d: float = DRAWS.get(k, 1.0) * clampf((_clock - float(_done.get(k, -300.0))) / 300.0, 0.08, 1.0)
		draws[k] = d * (2.0 if k == yours else 1.0)
		all += draws[k]
	var pick := randf() * all
	for k in draws:
		pick -= draws[k]
		if pick <= 0.0:
			return k
	return ""


func _go_to(goal: Vector2) -> bool:
	_leave_way()
	var crowd := []
	for w in _who:
		if w.still:
			for p: Vector2 in w.path:
				crowd.append([p, 0.6])
	_way = ground.way(at, goal, crowd)
	_total = DroidFloor.length(_way)
	_gates = ground.gates(_way)
	_gone = 0.0
	if _way.size() < 2 or null in _gates:
		_leave_way()
		return false
	doing = ROLL
	_do([])
	return true


## On its way. It steers for a point a little ahead of it.
func _roll(dt: float) -> void:
	var end := _total
	var gate := {}
	for g in _gates:
		if not g.done:
			gate = g
			if not g.open:
				end = minf(end, g.from)
			break
	var aim := DroidFloor.on(_way, _gone)
	for i in 24:
		if _gone >= end or at.distance_to(aim) >= LEAD:
			break
		_gone = minf(_gone + 0.02, end)
		aim = DroidFloor.on(_way, _gone)
	var to := aim - at
	var left := to.length() + end - _gone
	if end - _gone < 0.001 and (left < 0.03 or left < 0.14 and to.dot(_ahead()) < 0.02):
		if _flees:
			_hold()
		elif gate.is_empty() or gate.open:
			_cleans()
		else:
			_at_doorway(gate, dt)
		return
	if to.length() > 0.05:
		_faces = atan2(to.x, to.y)
	var here := _gone - at.distance_to(aim)
	_through = {}
	if not gate.is_empty() and gate.open:
		if here > float(gate.to):
			gate.done = true
			_asks = Vector3.INF
		else:
			_through = gate
	var pace := SPEED * (1.0 + 0.09 * sin(Time.get_ticks_msec() * 0.0013))
	if not _through.is_empty():
		pace = DASH if _hurried() else BRISK
	if _flees:
		pace = DASH
	_wants = minf(pace, sqrt(2.0 * BRAKE * maxf(left - 0.015, 0.0)) + 0.025)
	if _stuck > 0.8:
		_stuck = 0.0
		_jammed += 1
		if _jammed > 2 or _goal == Vector2.INF or not _go_to(_goal):
			_jammed = 0
			_drop_all()
		_shuffles()
		return
	if _rest_in <= 0.0 and not _flees:
		_rest_in = randf_range(5.0, 15.0)
		if _through.is_empty() and end - here > 1.0 and not ground.narrow(at) and ground.doorway_by(at, 1.3).is_empty():
			_hesitates()


## Caught at a corner: to the middle of where it stands, and on from there.
func _shuffles() -> void:
	var mid := ground.middle(at)
	var to := mid - at
	if mid == Vector2.INF or to.length() < 0.015:
		_do([["wait", 0.5]])
		return
	var face := atan2(to.x, to.y)
	var back := absf(angle_difference(yaw, face)) > PI / 2.0
	face += PI if back else 0.0
	_do([["wait", 0.2], ["turn", face], ["run", -to.length() if back else to.length(), 0.2, face], ["wait", 0.1]])


## It stops for a moment, and sometimes looks at something only it has seen.
func _hesitates() -> void:
	var to := yaw + randf_range(0.3, 0.75) * (1.0 if randf() < 0.5 else -1.0)
	match randi() % 4:
		0: _do([["wait", randf_range(0.5, 1.1)]])
		1: _do([["wait", randf_range(0.3, 0.5)], ["turn", to], ["wait", randf_range(0.4, 0.9)], ["turn", yaw], ["wait", 0.15]])
		2: _do([["wait", 0.35], ["run", -0.12, 0.2], ["wait", randf_range(0.3, 0.7)]])
		3: _do([["wait", 0.25], ["turn", yaw + signf(to - yaw) * 0.2], ["turn", yaw], ["wait", 0.3]])


## It stands before a doorway: a look left and right, and then it waits for the
## door, or for whoever is coming through.
func _at_doorway(g: Dictionary, dt: float) -> void:
	var dir: Vector2 = g.dir
	var on := atan2(dir.x, dir.y)
	if not g.looked:
		g.looked = true
		var a := randf_range(0.42, 0.68) * (1.0 if randf() < 0.5 else -1.0)
		var all := [["wait", 0.15], ["turn", on + a], ["wait", randf_range(0.15, 0.45)], ["turn", on - a * randf_range(0.8, 1.1)], ["wait", randf_range(0.15, 0.45)], ["turn", on]]
		_do(all if not (g.way.door as Dictionary).is_empty() or randf() < 0.7 else [all[0], all[1], all[2], all[5]])
		return
	_faces = on
	g.waits += dt
	if not _free_through(g):
		_asks = Vector3.INF
		if g.waits > 7.0:
			_elsewhere()
		return
	var door: Dictionary = g.way.door
	if door.is_empty():
		g.open = true
		return
	_asks = door.at
	if float(door.get("k", 0.0)) >= 0.95:
		g.open = true
	elif g.waits > 9.0:
		_elsewhere()


func _elsewhere() -> void:
	_drop_all()
	_do([["wait", randf_range(0.3, 0.9)]])


## Does nobody need that doorway while it's in it?
func _free_through(g: Dictionary) -> bool:
	for w in _who:
		for p: Vector2 in w.path:
			if p.distance_to(g.way.at) < 0.95 or p.distance_to((g.way.at as Vector2) + (g.dir as Vector2) * 0.7) < 0.6:
				return false
	return true


func _hurried() -> bool:
	return _who.any(func(w): return not w.still and _now(w).distance_to(at) < 2.2)


## It's there: to and fro over the same bit of floor, along the wall.
func _cleans() -> void:
	doing = CLEAN
	_leave_way()
	_jammed = 0
	_more -= 1
	_balked = 0
	_done[_where()] = _clock
	var face := ground.along_wall(at, yaw)
	var steps := [["wait", randf_range(0.2, 0.5)], ["turn", face], ["wait", 0.1]]
	var p := at
	var lean := randf_range(0.10, 0.2) * (1.0 if randf() < 0.5 else -1.0)
	for i in randi_range(3, 6):
		var way := Vector2(sin(face), cos(face))
		var long := _free_ahead(p, way, randf_range(0.17, 0.3))
		p += way * long
		var back := _free_ahead(p, -way, maxf(long, 0.15) * randf_range(0.6, 1.1))
		p -= way * back
		steps.append(["run", long, RUB, face])
		if randf() < 0.5:
			steps.append(["wait", randf_range(0.05, 0.3)])
		steps.append(["run", -back, RUB, face])
		face += lean * (1.0 if i % 3 != 2 else -2.2)
		if randf() < 0.25:
			steps.append(["wait", randf_range(0.3, 0.9)])
	_do(steps)


func _free_ahead(p: Vector2, way: Vector2, most: float) -> float:
	var on := 0.0
	while on + 0.03 <= most and ground.is_free(p + way * (on + 0.03)):
		on += 0.03
	return on


## Done there. It looks at what it has done, or for the next spot, or does nothing for a bit.
func _thinks_about_it() -> void:
	doing = THINK
	_goal = Vector2.INF
	var long := randf_range(7.0, 16.0) if randf() < 0.22 else randf_range(0.8, 3.5)
	if ground.narrow(at):
		long = minf(long, 1.0)
	var steps := [["wait", randf_range(0.3, 0.8)]]
	if randf() < 0.45:
		var a := randf_range(0.35, 0.8) * (1.0 if randf() < 0.5 else -1.0)
		steps.append_array([["turn", yaw + a], ["wait", randf_range(0.4, 1.0)], ["turn", yaw - a * 0.6]])
	steps.append(["wait", long])
	_do(steps)


# ---------------------------------------------------------------- whoever comes its way

func _you_here() -> bool:
	return room.walking and room._deck == "hub" and not room._lifting


static func _now(w: Dictionary) -> Vector2:
	return w.at if w.m == null or w.m.rig == null else w.m.pos()


## Everybody about, and where they'll be over the next few seconds.
func _look_round(only_near := true) -> void:
	_who.clear()
	var crew: CrewWalk = room._roam
	for m: CrewWalk.Man in crew.men.values():
		if m.rig == null or m.deck != "hub" or only_near and m.pos().distance_to(at) > 7.0:
			continue
		var walks: bool = m.doing in [CrewWalk.WALK, CrewWalk.TURN, CrewWalk.RISE] and m.gone < m.total - 0.02 and not m.way.is_empty()
		# (who has stood there for a while on his way goes on doing so)
		if m.doing != CrewWalk.WALK or m.speed > 0.05:
			_moved[m.id] = _clock
		walks = walks and _clock - float(_moved.get(m.id, _clock)) < 1.5
		var w := {"at": m.pos(), "path": [], "near": NEAR_HIM, "still": not walks and m.doing != CrewWalk.RUN, "you": false, "m": m}
		if walks:
			var pace := maxf(m.speed, crew._pace(m) * 0.8)
			var late := 0.0 if m.doing == CrewWalk.WALK else 0.5
			# (he walks a little beside his way where he goes round somebody)
			var beside := m.pos() - CrewPaths.smooth(m.way, m.gone, m.total)
			var t := 0.0
			while t <= SOON + 0.8:
				w.path.append(CrewPaths.at(m.way, minf(m.gone + pace * maxf(0.0, t - late), m.total)) + beside * maxf(1.0 - t / 2.0, 0.0))
				t += STEP
			w.path[0] = m.pos()
		elif m.doing == CrewWalk.RUN:
			for k in 11:
				w.path.append(m.pos() + Vector2(sin(m.yaw), cos(m.yaw)) * m.speed * k * STEP)
		else:
			w.path.append(m.pos())
			w.near = STILL_HIM
			if m.job != null:
				w.near = 1.25 if m.job.kind == "sweep" else float(CrewJob.WIDE.get(m.job.kind, 0.55)) + 0.25
			if CrewWalk.sits_at(m.place) or m.place.kind == "lean":
				w.path.append(m.pos() + Vector2(sin(m.yaw), cos(m.yaw)) * 0.45)      # (his boots)
		_who.append(w)
	for id in room._crew:
		var r: Node3D = room._crew[id]
		if not crew.men.has(id) and r.visible and absf(r.position.y) < 3.0:
			_who.append(_stands_there(DroidFloor.flat(r.position), STILL_HIM))
	if room._med_stand_in != null:
		_who.append(_stands_there(DroidFloor.flat(room._med_stand_in.position), STILL_HIM))
	for id in room._finds:
		var f: Node3D = room._finds[id]
		if absf(f.global_position.y) < 3.0:
			_who.append(_stands_there(DroidFloor.flat(f.global_position), 0.42))
	if _you_here():
		var v := Vector2(room._walk.vel.x, room._walk.vel.z)
		var w := _stands_there(DroidFloor.flat(room._walk.pos), 0.62)
		w.you = true
		if v.length() > 0.35:
			w.still = false
			w.near = NEAR_YOU
			for k in range(1, 8):
				w.path.append(w.at + v * k * STEP * 0.95)
		_who.append(w)


static func _stands_there(p: Vector2, near: float) -> Dictionary:
	return {"at": p, "path": [p], "near": near, "still": true, "you": false, "m": null}


## Does anybody need the place where it is? Whoever stands or sits there
## already has all he needs, unless it's at his boots.
func _in_the_way() -> bool:
	for w in _who:
		if w.still:
			if (w.path as Array).any(func(p): return (p as Vector2).distance_to(at) < 0.40):
				return true
		elif not (not _tail.is_empty() and w.m == _tail.m) and (w.path as Array).any(func(p): return (p as Vector2).distance_to(at) < float(w.near)):
			return true
	return false


## Will nobody be there, from `late` seconds on? `more`: metres to spare.
func _safe(p: Vector2, late := 0.0, more := 0.0) -> bool:
	for w in _who:
		if not _tail.is_empty() and w.m == _tail.m:
			continue
		var from := 0 if w.still else maxi(0, floori(late / STEP) - 1)
		for k in range(from, w.path.size()):
			if (w.path[k] as Vector2).distance_to(p) < float(w.near) + more:
				return false
	return true


## Is somebody coming that it would meet if it just rolled on?
func _would_meet() -> bool:
	var here := _gone - LEAD
	for k in 8:
		var p := DroidFloor.on(_way, clampf(here + maxf(speed, 0.3) * k * STEP, 0.0, _total))
		for w in _who:
			if not w.still and k < w.path.size() and (w.path[k] as Vector2).distance_to(p) < float(w.near):
				return true
	return false


## Or does somebody stand right where it's going?
func _stands_ahead() -> bool:
	for on: float in [0.1, 0.3, 0.5]:
		var p := DroidFloor.on(_way, clampf(_gone - LEAD + on, 0.0, _total))
		for w in _who:
			if w.still and (w.path as Array).any(func(q): return (q as Vector2).distance_to(p) < minf(0.44, (q as Vector2).distance_to(at))):
				return true
	return false


## It thinks of something else, and takes longer over it each time.
func _balks() -> void:
	_drop_all()
	_balked += 1
	if _balked > 2:
		_more = 0
	_do([["wait", randf_range(0.4, 0.9) * mini(_balked, 6)]])


## A few times a second: does anybody need the place where it is?
func _mind_them(since: float) -> void:
	if doing == AWAY and not _steps.is_empty() and _steps[0][0] == "run":
		return
	_tucked = maxf(_tucked - since, 0.0)
	_holds_up = _holds_up + since if not _who.filter(_waits_for_it).is_empty() else 0.0
	if not _through.is_empty():
		# (in a doorway there's only out of it, by the nearer side)
		var d: Dictionary = _through.way
		for w in _who:
			if w.still and _now(w).distance_to(at) > 0.9 or (_now(w) - at).dot(_through.dir) < 0.0:
				continue
			if (w.path as Array).any(func(p): return (p as Vector2).distance_to(d.at) < 0.8) and _gone - LEAD < float(_through.mid) - 0.05:
				var back := _gone - LEAD - float(_through.from) + 0.25
				_leave_way()
				doing = AWAY
				_do([["run", -maxf(back, 0.2), DASH]])
				return
		return
	if doing == HOLD or doing == AWAY:
		_safe_for += since
		if _in_the_way():
			_safe_for = 0.0
			if _tucked <= 0.0 or _holds_up > 1.0 or _nearly_on_it():
				_gives_way()
		return
	if doing == ROLL and _steps.is_empty():
		if _flees:
			return
		if _stands_ahead():
			_balks()
		elif _would_meet():
			if not _in_the_way() and not ground.narrow(at) and ground.doorway_by(at, 1.0).is_empty():
				_balked += 1
				_hold()
			else:
				_gives_way()
		return
	if _in_the_way():
		_gives_way()
	elif doing == TAIL or not _goes_after_him():
		_minds_boots()


## He'd walk on if it weren't for the droid: then it needs to be further off.
func _waits_for_it(w: Dictionary) -> bool:
	if w.m == null or w.m.doing != CrewWalk.WALK or w.m.speed > 0.3:
		return false
	var him := _now(w)
	var on := Vector2(sin(w.m.yaw), cos(w.m.yaw))
	if (at - him).dot(on) < 0.0 or (at - him).dot(on) > 1.2 or absf((at - him).cross(on)) > 0.62:
		return false
	for o in _who:
		var to := _now(o) - him
		if o != w and to.dot(on) > 0.0 and to.length() < 1.6:
			return false      # (it's another man he waits for)
	if _holds_up > 0.5:
		w.near = 0.95
		w.still = false
	return true


## Is he about to put his boot on it?
func _nearly_on_it() -> bool:
	return _who.any(func(w): return not w.still and w.path.size() > 1 and (w.path[1] as Vector2).distance_to(at) < minf(0.5, _now(w).distance_to(at)))


## Out of the way, to the nearest spot nobody is coming to. Where there's none
## it goes wherever there's most room, and keeps quite still.
func _gives_way() -> void:
	var was := doing
	_leave_way()
	_tail = {}
	_holds_up = minf(_holds_up, -0.7)
	var step := _way_out()
	if step.is_empty():
		if _who.all(func(w): return w.still or _now(w).distance_to(at) > 2.0):
			if was != THINK:
				_elsewhere()
			return
		if _flee():
			return
		_tucked = 2.5
		step = _way_to_tuck(_who.any(func(w): return _now(w).distance_to(at) < 0.46))
		if step.is_empty():
			if was != HOLD:
				_hold()
			return
	doing = AWAY
	_hurry = true
	_safe_for = 0.0
	_do([step, ["wait", randf_range(0.1, 0.3)]])


## Every spot near by that it could just roll to: [where, the step, how long
## it takes to turn].
func _near_spots() -> Array:
	var out := []
	for i in 16:
		var d := Vector2.RIGHT.rotated(i * TAU / 16.0 + 0.1)
		var face := atan2(d.x, d.y)
		var off := absf(angle_difference(yaw, face))
		# (it backs there if that's quicker than turning round)
		var back := off > PI / 2.0
		var was := 0.0
		for far: float in [0.2, 0.35, 0.55, 0.8, 1.1, 1.5]:
			var p := at + d * far
			if not ground.is_free(p) or not ground.open_line(at + d * was, p):
				break
			was = far
			out.append([p, ["run", -far if back else far, DASH, face + PI if back else face], minf(off, PI - off) / (SPIN * 2.0)])
	return out


func _way_out() -> Array:
	var best := INF
	var step := []
	for e in _near_spots():
		var p: Vector2 = e[0]
		var late := float(e[2]) + absf(e[1][1]) / DASH + 0.3
		var cost := late + (1.2 if ground.narrow(p) else 0.0) + (0.8 if not ground.doorway_by(p, 0.95).is_empty() else 0.0)
		if cost < best and _gets_past(p, e[2]) and _safe(p, late, 0.08):
			best = cost
			step = e[1]
	return step


## Nothing beside it is clear: on ahead of whoever's coming, to the first spot
## further off that is.
func _flee() -> bool:
	var tries := 2
	for far: float in [1.9, 2.6, 3.4, 4.4]:
		for i in 12:
			var p := at + Vector2.RIGHT.rotated(i * TAU / 12.0) * far
			if ground.narrow(p) or not ground.is_free(p) or not ground.doorway_by(p, 0.95).is_empty() or not _safe(p, 1.5, 0.08):
				continue
			tries -= 1
			if _go_to(p) and _gates.is_empty() and _total < far * 1.6 and _clear_of_boots():
				_flees = true
				return true
			_leave_way()
			doing = HOLD
			if tries <= 0:
				return false
	return false


func _clear_of_boots() -> bool:
	for k in range(1, ceili(_total / 0.2)):
		var p := DroidFloor.on(_way, k * 0.2)
		for w in _who:
			var him: Vector2 = w.path[mini(roundi((k * 0.2 / DASH + 0.3) / STEP), w.path.size() - 1)]
			if him.distance_to(p) < minf(0.48, him.distance_to(at)):
				return false
	return true


## `at_boots`: from under somebody's boots first of all, wherever he means to go.
func _way_to_tuck(at_boots: bool) -> Array:
	var best := _room_about(at, at_boots) + (0.05 if at_boots else 0.15)
	var step := []
	for e in _near_spots():
		var p: Vector2 = e[0]
		var room_there := _room_about(p, at_boots) - absf(e[1][1]) * 0.1
		if room_there > best and _who.all(func(w): return _now(w).distance_to(at.lerp(p, 0.5)) > minf(0.44, _now(w).distance_to(at))):
			best = room_there
			step = e[1]
	return step


## How far from everybody's boots it would be there, now or for as long as it
## knows their ways, less where it's in a doorway.
func _room_about(p: Vector2, now: bool) -> float:
	var out := 1.0
	for w in _who:
		for q: Vector2 in [_now(w)] if now else w.path:
			out = minf(out, q.distance_to(p))
	return out - (0.3 if not ground.doorway_by(p, 0.95).is_empty() else 0.0) - (0.15 if ground.narrow(p) else 0.0)


## Does it get there without running into somebody's boots? `turns`: seconds
## till it's facing that way.
func _gets_past(p: Vector2, turns: float) -> bool:
	for k in range(1, 6):
		var q := at.lerp(p, k / 5.0)
		var i := (turns + 0.15 + at.distance_to(q) / DASH) / STEP
		for w in _who:
			var him: Vector2 = w.path[0]
			if not w.still:
				him = (w.path[mini(floori(i), w.path.size() - 1)] as Vector2).lerp(w.path[mini(ceili(i), w.path.size() - 1)], fposmod(i, 1.0))
			if him.distance_to(q) < (0.45 if w.still else 0.60) and him.distance_to(q) < him.distance_to(at):
				return false
	return true


func _hold() -> void:
	doing = HOLD
	_safe_for = 0.0
	_leave_way()
	_do([])


## It stands aside and turns to whoever goes past. Then it's back to what it was at.
func _watch_him() -> void:
	var near := 2.4
	var face := yaw
	for w in _who:
		var to := _now(w) - at
		if not w.still and to.length() < near:
			near = to.length()
			face = atan2(to.x, to.y)
	if absf(angle_difference(yaw, face)) > 0.55 and _clock > _looked_at + 1.4:
		_looked_at = _clock
		_do([["turn", yaw + clampf(angle_difference(yaw, face), -1.2, 1.2)], ["wait", 0.15]])
	if _safe_for < 0.7:
		return
	_safe_for = 0.0
	if _goal != Vector2.INF and _balked < 3 and _safe(_goal) and _go_to(_goal):
		_steps = [["wait", randf_range(0.2, 0.8)]]
	else:
		_elsewhere()


## Boots come down close by: it backs off from them a little. And somebody who
## stops to look at it gets a look back.
func _minds_boots() -> void:
	for w in _who:
		var him := _now(w)
		var to := him - at
		if w.you and w.still and to.length() < 1.9 and _greet_in <= 0.0 and doing in [CLEAN, THINK] and _looks_at_it():
			_greet_in = randf_range(25.0, 50.0)
			var was := yaw
			_do([["wait", 0.2], ["turn", atan2(to.x, to.y)], ["wait", randf_range(0.9, 1.7)], ["run", -0.07, 0.2], ["wait", randf_range(0.3, 0.9)], ["turn", was]])
			return
		if w.still or to.length() > 1.05 or _flinch_in > 0.0 or doing == ROLL:
			continue
		_flinch_in = randf_range(3.0, 7.0)
		var off := angle_difference(yaw, atan2(to.x, to.y))
		var far := (-1.0 if absf(off) < PI / 2.0 else 1.0) * randf_range(0.16, 0.26)
		var p := at + _ahead() * far
		if not ground.is_free(p) or not _safe(p):
			continue
		_hurry = true
		_do([["run", far, 0.8], ["wait", randf_range(0.5, 1.1)]])
		if doing == CLEAN:
			doing = THINK
		return


func _looks_at_it() -> bool:
	var eye: Transform3D = room._walk.eye()
	return (-eye.basis.z).dot(eye.origin.direction_to(global_position + Vector3(0, 0.15, 0))) > 0.93


## Lieutenant Rook has told you: it goes after him, for no reason he can find.
func _goes_after_him() -> bool:
	var m: CrewWalk.Man = room._roam.men.get("rook")
	if _tail_in > 0.0 or m == null or m.rig == null or m.deck != "hub" or m.doing != CrewWalk.WALK or m.leg != "" \
			or m.total - m.gone < 4.0 or m.pos().distance_to(at) > 4.5 or (at - m.pos()).dot(Vector2(sin(m.yaw), cos(m.yaw))) > -0.3:
		return false
	var trail := ground.way(at, m.pos())
	if trail.size() < 2 or DroidFloor.length(trail) > 6.0 or not ground.gates(trail).is_empty():
		return false
	_leave_way()
	_tail_in = randf_range(300.0, 600.0)
	_tail = {"m": m, "left": randf_range(10.0, 20.0), "trail": Array(trail), "again": 0.8}
	doing = TAIL
	_do([["wait", 0.25]])
	return true


## A metre behind him, through doorways too while they're open.
func _follow(dt: float) -> void:
	var m: CrewWalk.Man = _tail.m
	_tail.left -= dt
	var trail: Array = _tail.trail
	var far := INF if m.rig == null else m.pos().distance_to(at)
	_tail.again -= dt
	if _tail.again <= 0.0 and far < INF and far > 0.9:
		_tail.again = 0.8
		trail = Array(ground.way(at, m.pos()))
		_tail.trail = trail
	while trail.size() > 1 and at.distance_to(trail[0]) < LEAD:
		trail.pop_front()
	if trail.is_empty():
		trail.append(at)
	var way := ground.doorway_by(at, 1.5)
	var door: Dictionary = way.get("door", {})
	_asks = door.at if not door.is_empty() and ground.doorway_by(trail[0], 1.1) == way else Vector3.INF
	var in_it := not ground.doorway_by(at, 0.85).is_empty() or ground.narrow(at)
	var gone: bool = m.deck != "hub" or m.leg != "" or not m.doing in [CrewWalk.WALK, CrewWalk.TURN]
	if far > 6.0 or _stuck > 0.5 or (_tail.left <= 0.0 or gone) and not in_it:
		# (it watches him go)
		_drop_all()
		var to := (m.pos() if far < INF else at + _ahead()) - at
		_do([["turn", atan2(to.x, to.y)], ["wait", randf_range(1.0, 2.2)]])
		return
	var to := (trail[0] as Vector2) - at
	_faces = atan2(to.x, to.y)
	_wants = clampf((far - 1.0) * 1.2, 0.3 if in_it else 0.0, 1.2)
	if not door.is_empty() and float(door.get("k", 0.0)) < 0.95 and not in_it and (way.at as Vector2).distance_to(trail[0]) < 0.8:
		_wants = 0.0


# ---------------------------------------------------------------- you, and the crew's side of it

## You stood against it for a while: then you may walk on, and it gets out from
## under you. And if you've just come from somewhere else right on top of it, it
## was never there.
func _mind_you(delta: float) -> void:
	var you := Vector3.INF
	if _you_here():
		you = room._walk.pos
		var d := DroidFloor.flat(you).distance_to(at)
		if d < (0.5 if _you_was == Vector3.INF else 1.2 if _you_was.distance_to(you) > 1.2 else 0.0):
			_lost = true
		_pressed = _pressed + delta if d < 0.5 else 0.0
		_soft = _pressed > 0.4 or _soft and d < 0.7
	_you_was = you


## What you bump into: [[where, how wide]], or nothing.
func body() -> Array:
	return [[at, 0.14]] if visible and not _soft and ground.plan != null and not ground.narrow(at) else []


## It has a door opened for it.
func at_door(p: Vector3) -> bool:
	return _asks != Vector3.INF and _asks.distance_to(p) < 0.1


## How a man on that deck has to mind it (CrewWalk._others). It's narrow: he
## passes closer to it than to another man.
func for_him(m: CrewWalk.Man) -> Array:
	if ground.plan == null or not room._roam.on or m.deck != "hub" or at.distance_to(m.pos()) > 2.6:
		return []
	var on := Vector2(sin(m.yaw), cos(m.yaw))
	var r := Vector2(-on.y, on.x)
	var to := at - m.pos()
	return [[m.pos() + on * to.dot(on) + r * to.dot(r) * 1.4, _ahead() * speed, false, 0.0]]


## And what he walks round when he sets out.
func for_his_way(deck: String) -> Array:
	return [[at, 0.45]] if ground.plan != null and room._roam.on and deck == "hub" and absf(speed) < 0.1 else []


## Where somebody who sits there and sees it roll by looks, or Vector3.INF.
func to_look_at() -> Vector3:
	return position + Vector3(0, 0.18, 0) if visible and absf(speed) > 0.1 else Vector3.INF


## Now and then a man who stands about looks at it, and once in a long while he
## has a word to say.
func _noticed(delta: float) -> void:
	_seen_in -= delta
	_says_in -= delta
	if not _seen_by.is_empty():
		var m: CrewWalk.Man = _seen_by.m
		_seen_by.left -= delta
		var ok: bool = m.rig != null and m.doing == CrewWalk.STAY and m.look == Vector3.INF and m.job == null
		if ok:
			m.eyes = position + Vector3(0, 0.18, 0)
		if not ok or _seen_by.left <= 0.0:
			if ok:
				m.eyes = Vector3.INF
			_seen_by = {}
		return
	if _seen_in > 0.0 or not visible:
		return
	_seen_in = 1.0
	for w in _who:
		var m: CrewWalk.Man = w.m
		if m == null or m.rig == null or m.doing != CrewWalk.STAY or m.held or m.busy or m.job != null or m.look != Vector3.INF or m.place.kind != "stand":
			continue
		var to := at - m.pos()
		if to.length() > 2.6 or to.length() < 0.5 or to.normalized().dot(Vector2(sin(m.yaw), cos(m.yaw))) < 0.25:
			continue
		_seen_in = randf_range(10.0, 30.0)
		_seen_by = {"m": m, "left": randf_range(1.2, 2.4)}
		_says(m)
		return


func _says(m: CrewWalk.Man) -> void:
	if _says_in > 0.0 or not _you_here() or Game.mourning() != "" or room._roam.hurt(m.id) or DroidFloor.flat(room._walk.pos).distance_to(m.pos()) > 5.0:
		return
	var own: Array = SAYS.get(m.id, SAYS[""] if Aboard.is_man(m.id) else [])
	own = own.filter(func(t): return not _said.has(t))
	if own.is_empty() or not room._chat.remark(m.id, own[0]):
		return
	_said[own[0]] = true
	_says_in = TALK_EVERY


# ---------------------------------------------------------------- how it looks and sounds

func _ahead() -> Vector2:
	return Vector2(sin(yaw), cos(yaw))


static func _up(p: Vector2) -> Vector3:
	return Vector3(p.x, 0.0, p.y)


func _where() -> String:
	return CrewLife.room_at(_up(at))


## On its four wheels, over sills and all.
func _lie() -> void:
	var dir := _ahead()
	var right := Vector2(dir.y, -dir.x)
	var h := [_y, _y, _y, _y]
	if ground.map != null:
		for i in 4:
			h[i] = _wheel_on(at + dir * (AXLE if i < 2 else -AXLE) + right * (TRACK if i % 2 == 0 else -TRACK), dir)
	var nose := (float(h[0]) + float(h[1])) / 2.0
	var tail := (float(h[2]) + float(h[3])) / 2.0
	var y := (nose + tail) / 2.0
	_jolt = maxf(_jolt, absf(y - _y) * 90.0) if ground.map != null else 0.0
	_y = y
	position = Vector3(at.x, y, at.y)
	rotation.y = yaw
	var tips := atan((tail - nose) / (2.0 * AXLE))
	var rolls := atan((float(h[0]) + float(h[2]) - float(h[1]) - float(h[3])) / 2.0 / (2.0 * TRACK))
	_body.rotation = Vector3(tips + _nod, 0.0, rolls)
	_body.position.y = absf(_nod) * AXLE
	_shade.position.y = -ShipShade.OVER + 0.009


## How high a wheel stands there: it rolls up an edge before it's on it.
func _wheel_on(p: Vector2, dir: Vector2) -> float:
	var out := -1.0
	for e: float in [-0.02, -0.01, 0.0, 0.01, 0.02]:
		out = maxf(out, ground.map.height(p + dir * e) + sqrt(WHEEL * WHEEL - e * e) - WHEEL)
	return out


## Drawn where you can see it, and lit by the room it's in.
func _show() -> void:
	var where := _where()
	visible = room._roam.room_seen(where)
	if visible:
		_light(where)


func _light(where: String) -> void:
	var l: int = CrewWalk.LIT.get(where, LAYERS)
	if where == "war" and _up(at).dot(RoomDressing.wall_out(RoomDressing.SIDE_WALL)) > RoomDressing.RADIUS - 0.1:
		l = CrewWalk.LIT.hall
	if l == _lit:
		return
	_lit = l
	for v in _body.find_children("*", "VisualInstance3D", true, false):
		(v as VisualInstance3D).layers = l


## Its wheels on the deck, as loud as it's quick. Nothing when it stands.
func _sound(delta: float) -> void:
	if _hum == null:
		return
	var want := clampf(absf(speed) / SPEED + absf(spin) * 0.10, 0.0, 1.6)
	if want < 0.03:
		want = 0.0
	_jolt = move_toward(minf(_jolt, 0.6), 0.0, delta * 2.5)
	_loud = move_toward(_loud, want, delta * 7.0)
	_hum.volume_db = _db + linear_to_db(pow(_loud, 0.8) * (1.0 + _jolt)) if _loud > 0.01 and not Sfx.muted else -80.0
	_hum.pitch_scale = 0.86 + 0.20 * _loud
