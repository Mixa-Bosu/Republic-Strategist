class_name Fighter
extends Node
## One man (or droid) on the battle map: where his body is and what it does. The
## rules know him as a dictionary on a tile; this moves the figure the way a
## soldier would. He runs at the speed his legs are going, rounds corners, and
## gets down behind a rock or puts his back to a wall when he arrives. To fire he
## stands up over the rock or steps out from the wall, and goes back when it is
## done.
##
## BattleView makes one for each unit and asks it for things; every ask
## returns how long it will take, because battle.gd waits on those times.
## `view.rules` (battle.gd) answers what is cover and who can see whom.

enum { OPEN, LOW, HIGH }            # out in the open, behind something low, behind something tall

## Metres a second. (The run pack was made for 5.0 m/s and the sprint for
## 7.5 on a man whose hips are a metre up: see NATURAL.)
const SPEED := {"clone": 4.9, "dash": 6.9, "hurt": 3.0, "officer": 4.6, "b1": 4.3, "b1_dash": 5.2, "b2": 3.0, "b2_dash": 3.9, "droideka": 7.0, "droideka_dash": 8.0, "droideka_walk": 2.0}
## How fast each clip's feet go over the ground, for hips a metre up:
## the clip is played faster or slower until they don't slide.
const NATURAL := {"run_forward": 5.02, "sprint_forward": 7.54, "walk_forward": 2.01, "walk_backward": 2.01, "walk_left": 2.01, "walk_right": 2.01,
	"run_backward": 4.4, "run_left": 4.6, "run_right": 4.6, "walk_crouching_forward": 2.13, "walk_crouching_backward": 2.13,
	"walk_crouching_left": 2.13, "walk_crouching_right": 2.13, "hurt/run": 2.42, "hurt/walk": 1.22,
	"act/run": 4.7, "act/walk": 1.95, "run/fire_gun": 4.3,
	"pistol/run": 4.76, "pistol/walk": 2.0, "pistol/walk_back": 2.0, "pistol/strafe": 2.0}
## ... and how much further than that some droids' go, for their hips.
const STRIDES := {"commando": 1.2, "blade": 1.2, "b2": 1.12}
## A man with no weapon (the scientist): the rifle clips would have him carry
## one that isn't there.
const BARE_FOR := {"idle": "gest/idle_neutral", "run_forward": "act/run", "sprint_forward": "act/run", "walk_forward": "act/walk",
	"idle_crouching": "melee/haunches", "idle_crouching_aiming": "melee/haunches", "fight/low": "melee/haunches", "fight/low_l": "melee/haunches"}
const DIRS4 := [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]
const FULL := 40                    # battle.gd's COVER_FULL
const STROLL := 1.9                  # a droid on its beat
const ACCEL := 15.0
const BRAKE := 11.0
const ROLL_ACCEL := 12.0            # (a droideka's wheel)
const ROLL_BRAKE := 9.0
const BODY := 0.30                  # half his width
const WIDE := 0.64                  # ... and a B2's, with an elbow out on either side
const STEP_OUT := 1.02              # how far to the side he steps to clear a wall
const LOW_TURN := 0.98              # how far he sits turned from a crate (radians)
const LEAN := 0.62                  # and how far he shows himself when he is the one shot at
const ALONG := 1.45                 # how far a droid stands turned from a tall thing: its shoulder to it (radians)
const EDGE := 0.38                  # and how far it goes along it, to the side it looks out from (metres)

var view: BattleView
var u: Dictionary
var node: Node3D
var rig: Node3D
var clone := false                  # a clone with the full set of clips
var b2 := false
var boots := false                  # his BodyLayer keeps his feet where he puts them (Boots)
var moves := false                  # it has a skeleton and clips at all
var done := false                   # he is down
var hunkered := false
var held := false                   # in the middle of a move that nothing may cut short
var lets_by := 0.0                  # so long he waits before his next run: somebody is in his way
var waits := false                  # the thing he is behind is about to be blown up: he stays down until it is
var busy_hands := false             # down on a knee with something to do
var eyes_on = null                  # what he is busy with and looks at, whoever is out there: a place (world space), or somebody (a unit)
var free := false                   # he has the free clips (TrooperRig "rescue"); not with a pistol in both hands
var flat := false                   # on his back, or getting up from it
var pace := 1.0                     # how fast he gets about with what he carries (Guns)
var gaze: Gaze                      # what he looks at when nobody wants anything of him
var small := ""                     # a droid's own small move just now (a clip that goes on over how it stands), or ""
var _small_over := ""               # (which stand that was made for,
var _small_left := 0.0              # and for how long yet)
var _shots := 0                     # since he last changed his power pack

## Where he has settled: {kind, dir (tile direction to the cover), side (+1 =
## he'd step out to his left, -1 his right, 0 nowhere), pos, yaw, wall}
var stance := {"kind": OPEN, "dir": Vector2i.ZERO, "side": 0, "wall": false}
var target := {}                    # who he aims at ({} = nobody)
var watch_dir = null                # overwatch: which way he covers (radians on the grid), or null

var _hips := 0.98                   # how high his hips are (metres), for NATURAL
var _clip := ""
var _plan := Vector3.ZERO           # where he will be once everything he was told is done
var at_ease := false           # the fight is over: no cover any more (stands_easy)
var _job := {}:                     # what he is doing: a run or a shift
	set(to):
		if not is_same(to, _job):
			_job.erase("lane")      # (it holds the run that holds it: neither would ever be let go)
		_job = to
var _wheel := 0.0                   # a droideka's turns by the end of what it was told,
var _wheeling := false              # and whether it is to stay a wheel there and go on
var _curled := false                # it lies there as a wheel now, waiting for that
var _wheel_t := 0.0                 # (for how long)
var _yaw := 0.0
var _yaw_v := 0.0                   # (and how fast he is turning, and to where)
var _yaw_to := 0.0
var _till_down := 0.0               # how long he still keeps a long barrel up once it is round
var _ups := false                  # two pistols: he has them up beside his head before he turns with them
var _till_up := 0.0                 # how long he still takes to his feet with it before he aims
var _dug: Trenches                  # the trenches of this field, or null
var _ring: UnitRing                 # what he has on the ground at his feet
var _ring_off := Vector2.ZERO       # ... and how far beside them (_keep_ring)


func setup(of: BattleView, unit: Dictionary, v: Dictionary) -> void:
	view = of
	u = unit
	node = v.node
	rig = v.rig
	name = "Fighter"
	_dug = view.trenches()
	_ring = v.ring
	_plan = node.position
	_yaw = node.rotation.y
	stance.pos = node.position
	stance.yaw = _yaw
	if rig is TrooperRig:
		moves = (rig as TrooperRig).is_animated()
		clone = moves
		if clone and not (rig as TrooperRig).sidearm:
			pace = float(Guns.LIST.get((rig as TrooperRig).gun, {}).get("pace", 1.0))
			free = (rig as TrooperRig).has_clip("rescue/hit_chest")
		boots = clone
	elif rig is DroidRig:
		moves = (rig as DroidRig).is_animated()
		b2 = (rig as DroidRig).kind in ["b2", "droideka"]
		boots = moves and not rig is DroidekaRig and view.prism == null      # (there VetLandingBoots does it for them)
	if moves:
		var sk: Skeleton3D = rig._sk
		var i := sk.find_bone("ValveBiped.Bip01_Pelvis")
		if i != -1:
			_hips = clampf((rig.global_transform.affine_inverse() * sk.global_transform * sk.get_bone_global_rest(i)).origin.y * rig.scale.y, 0.5, 2.0)
			if rig is DroidRig:
				_hips *= float(STRIDES.get((rig as DroidRig).kind, 1.0))
		if rig.body != null:
			rig.body.battles = boots
			gaze = Gaze.new(self)
			# (a droid kneels in a man's clip: its foot behind it needs the ground on the flat as well)
			rig.body.under = view.underfoot if boots and (view.uneven() or not clone) else Callable()
			if clone and view.prism != null:
				# (what he kneels on: the plate over his knee, and the tip of his boot)
				rig.body.pad = Vector2(0.05 if LiveLooks.is_general((rig as TrooperRig).outfit) else 0.11, 0.046)


# ================================================================ where to stand

## The way he'd take cover on his tile, looking at the foes there are.
func plan_stance(cell: Vector2i, facing := INF) -> Dictionary:
	var at := view.cell_pos(cell)
	var out := {"kind": OPEN, "dir": Vector2i.ZERO, "side": 0, "pos": at, "yaw": _yaw if facing == INF else facing, "wall": false}
	var foes := _foes()
	var near := Vector2.ZERO             # towards the nearest one
	var best := INF
	for f in foes:
		var d := Vector2(f.cell - cell)
		if d.length() < best and d.length() > 0.01:
			best = d.length()
			near = d.normalized()
	if watch_dir != null:
		near = Vector2.from_angle(float(watch_dir))
	if near != Vector2.ZERO:
		out.yaw = atan2(near.x, near.y)
	if view.rules != null and view.trenches() != null and view.trenches().has(cell):
		return _dug_in(cell, near, foes, out)
	if view.rules == null or b2 and not clone:
		out.pos = _elbow_room(at)
		if near == Vector2.ZERO:
			out.yaw = _open_yaw(cell, float(out.yaw))
		return out
	if not clone and near == Vector2.ZERO:
		# (A droid on guard who knows of nobody: out in the open, and not with
		# its nose to a rock.)
		out.pos = view.fit(at, at)
		out.yaw = _open_yaw(cell, float(out.yaw))
		return out
	# The side of his cover the danger comes from: every foe pulls, the near
	# ones harder.
	var top := 0.0
	for d: Vector2i in DIRS4:
		var k: int = view.rules.cover_at(cell + d)
		if k <= 0 or view.prism != null and not view.prism.stands_by(cell, d, clone):
			continue
		var score := 0.0
		for f in foes:
			var to := Vector2(f.cell - cell)
			var dot := to.normalized().dot(Vector2(d))
			if dot > 0.25:
				score += dot * (1.4 if k >= FULL else 1.0) / (2.0 + to.length())
		if watch_dir != null:
			score = maxf(0.0, near.dot(Vector2(d))) * 4.0
		if foes.is_empty() and near == Vector2.ZERO:
			score = 0.01 if Vector2(d).dot(Vector2(sin(_yaw), cos(_yaw))) > 0.5 else 0.0
		if score > top:
			top = score
			out.dir = d
			out.wall = k >= FULL
	if top <= 0.0:
		out.pos = view.fit(at, at)
		return out
	var d2 := Vector2(out.dir)
	var tall: bool = out.wall and view.cover_top(cell + out.dir) > 1.45
	out.kind = HIGH if tall else LOW
	var gap: float = view.cover_gap(cell, out.dir)     # from the tile's middle to the face of the thing
	var room := (0.34 if tall else 0.50) if moves else BODY
	if tall and moves and not clone:                             # (its shoulder, and the elbow of the arm that has the gun)
		room = 0.46
	if tall and clone and _made().get("small", false) and view.prism != null:      # (the elbow behind his pistol)
		room = 0.40
	if clone and not tall and _made().get("across", false):      # (a long gun lies between him and it)
		room = 0.64 if _made().has("reach") else 0.57
	elif not clone and not tall and moves and view.prism != null:      # (so does a droid's)
		room = 0.62
	out.pos = view.fit(at, at + Vector3(d2.x, 0.0, d2.y) * clampf(gap - room, -0.3, 0.8))
	var wall_yaw := atan2(d2.x, d2.y)
	if out.wall:
		out.side = _step_side(cell, out.dir, near)
	if tall and moves and not clone:
		# A droid has no way to stand with its back to a wall, and facing the wall it
		# only stares at the rock. So: its shoulder to it, near the edge, looking out.
		var round := int(out.side)
		if round == 0:
			var off := angle_difference(wall_yaw, float(out.yaw))
			round = (1 if off > 0.0 else -1) if absf(off) > 0.12 else (1 if int(u.t.uid) % 2 == 0 else -1)
		else:
			var o := _beside(out.dir, round)
			out.pos = view.fit(at, (out.pos as Vector3) + Vector3(o.x, 0.0, o.y) * EDGE)
		out.turned = float(round)
		out.yaw = wall_yaw + round * ALONG
	elif tall:
		out.yaw = wall_yaw
	else:
		# His shoulder to it, turned the way the foe is: straight on, his
		# rifle's barrel would be in the crate.
		var off := angle_difference(wall_yaw, float(out.yaw))
		var turned := signf(off) if absf(off) > 0.12 else (1.0 if int(u.t.uid) % 2 == 0 else -1.0)
		# (A long gun lies across him, muzzle to his left: he turns that way,
		# along the crate, unless the foe is well round on the other side.)
		if absf(off) < 0.6 and clone and _made().get("across", false):
			turned = 1.0
			# (and with a Z-6 he doesn't change sides for nothing)
			if _made().has("reach") and stance.kind == LOW and stance.dir == out.dir and stance.pos.distance_to(out.pos) < 0.3:
				turned = float(stance.get("turned", 1.0))
		out.turned = turned
		out.yaw = wall_yaw + turned * LOW_TURN
	return out


## The middle of a tile, or a little off it where a wall is so close that a B2
## has an elbow in it.
func _elbow_room(at: Vector3) -> Vector3:
	if view.prism != null and view.solid.touches(at, WIDE - 0.09):
		var p := view.fit(at, at, WIDE - 0.09)
		if not view.solid.touches(p, WIDE - 0.09):
			return p
	return view.fit(at, at)


## Down in a trench: up against the wall the danger is behind, his gun over the
## lip of it (`lip` = that side), or in the middle and turned along it, if that
## is where it comes from. Nobody about: to the side the foe's line is on.
func _dug_in(cell: Vector2i, near: Vector2, foes: Array, out: Dictionary) -> Dictionary:
	var dug := view.trenches()
	var at := view.cell_pos(cell)
	var way := near
	if way == Vector2.ZERO:
		way = Vector2(1.0 if dug.cells[cell] == "ours" else -1.0, 0.0)
	elif watch_dir == null:
		var first: Array = foes.filter(func(f): return is_equal_approx(Vector2(f.cell - cell).normalized().dot(near), 1.0))
		if first.any(func(f): return dug.joined(cell, f.cell)):
			out.pos = view.fit(at, at)
			return out
	var d := _lip_to(cell, way)
	if d == Vector2i.ZERO:
		out.pos = view.fit(at, at)
		return out
	if near == Vector2.ZERO:
		out.yaw = atan2(way.x, way.y)
	out.lip = d
	out.yaw = float(out.yaw) + _own(3) * 0.24
	out.pos = _at_lip(cell, d)
	return out


## The side of his trench he would fire over, that way (ZERO: down the length of it).
func _lip_to(cell: Vector2i, way: Vector2) -> Vector2i:
	var best := Vector2i.ZERO
	var top := 0.4
	for d: Vector2i in view.trenches().lips(cell):
		if way.dot(Vector2(d)) > top:
			top = way.dot(Vector2(d))
			best = d
	return best


const STOOP := [0.05, 0.12, 0.2]    # how far he keeps his head down there while he only looks out (metres), one of these

func _at_lip(cell: Vector2i, d: Vector2i) -> Vector3:
	var at := view.cell_pos(cell)
	var by := Vector2(TrenchView.along(d)) * (view.lip_aside(cell, d) + _own(1) * 0.07)
	return view.fit(at, at + Vector3(d.x, 0.0, d.y) * ((0.26 if b2 and not clone else 0.34) - absf(_own(2)) * 0.05) + Vector3(by.x, 0.0, by.y))


## Something of his own that never changes, -1 to 1: one number for every k.
func _own(k: int) -> float:
	return float(hash([int(u.t.uid), k]) % 2001) / 1000.0 - 1.0


## The way nearest to `yaw` in which nothing tall stands on the next tile.
func _open_yaw(cell: Vector2i, yaw: float) -> float:
	if view.rules == null:
		return yaw
	for k: float in [0.0, 0.5, -0.5, 1.0, -1.0, 1.57, -1.57, 2.3, -2.3, PI]:
		var way := Vector2(sin(yaw + k), cos(yaw + k))
		var c := cell + Vector2i(roundi(way.x), roundi(way.y))
		if view.rules.cover_at(c) <= 0 or view.cover_top(c) < 1.2:
			return yaw + k
	return yaw


## Which side of a tall thing he would step out to: where there is room, on
## the side of the foe. +1 is his left as he faces it, -1 his right.
func _step_side(cell: Vector2i, d: Vector2i, near: Vector2) -> int:
	var best := 0
	var top := -INF
	for s: int in [1, -1]:
		var o := _beside(d, s)
		if not view.rules.can_stand(cell + o, u):
			continue
		var score := near.dot(Vector2(o)) + 0.01 * float(s)
		if score > top:
			top = score
			best = s
	return best


## The tile direction on his left (+1) or right (-1) when he faces `d`.
static func _beside(d: Vector2i, side: int) -> Vector2i:
	# (On the map x runs right and y runs towards the camera; facing -y his
	# left is -x.)
	return Vector2i(d.y, -d.x) * side


func _foes() -> Array:
	if view.rules == null:
		return []
	var out := []
	if u.get("idle", false):
		return out                 # (a guard who hasn't noticed anybody doesn't stare at them)
	var list: Array = view.rules.units if view.rules.sight == null or u.side == Game.REPUBLIC else view.rules.sight.foes()
	for f in list:
		if f.side != u.side and f.hp > 0 and view.rules.in_sight(f):
			out.append(f)
	return out


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		_planned.erase("lane")
		_job.erase("lane")


# ================================================================ asks

## Along these tiles. going_on: he is only passing (somebody is about to
## shoot at him there). Returns how long it takes, from `delay`.
func move(path: Array, delay := 0.0, dash := false, going_on := false) -> float:
	held = false
	waits = false
	var end: Vector2i = path[-1]
	var from := _plan
	watch_dir = null
	if rig is SharpRig:
		(rig as SharpRig).watch(0.0)
	hunkered = false
	target = {}
	var way := Vector2(end - (path[-2] if path.size() > 1 else end))
	var st := plan_stance(end, atan2(way.x, way.y) if way != Vector2.ZERO else INF)
	if going_on:
		st = {"kind": OPEN, "dir": Vector2i.ZERO, "side": 0, "pos": view.fit(view.cell_pos(end), view.cell_pos(end)), "yaw": float(st.yaw), "wall": false}
	# (a doorway is too narrow to swing round in: he comes in through the middle
	# and leans back against the side of it then)
	var leans := {}
	if view.prism != null and end.y == VetLanding.DOOR.y and clone and st.kind == HIGH:
		leans = st
		st = {"kind": OPEN, "dir": Vector2i.ZERO, "side": 0, "pos": view.fit(view.cell_pos(end), view.cell_pos(end)), "yaw": float(st.yaw), "wall": false}
	var pts := _straighten(from, path, st.pos)
	var curve := _round_off(pts)
	var length := curve.get_baked_length()
	var hurt: bool = clone and (rig as TrooperRig).hurt
	# A droideka scuttles a step or two, and rolls anything further. A walk cut
	# short by overwatch is one roll, not one for each stretch.
	var ball: bool = moves and rig is DroidekaRig and (length > 2.6 or u.get("rolling", false) or going_on or _wheeling)
	var top := _top(dash, ball)
	var strolls: bool = u.get("strolls", false) and not clone and not rig is DroidekaRig      # (on its beat, with nothing on its mind)
	if strolls:
		top = STROLL
	var job := {"do": "run", "curve": curve, "len": length, "top": top, "s": 0.0, "stance": st, "going_on": going_on,
		"clip": _bare("hurt/run" if hurt else ("pistol/run" if clone and (rig as TrooperRig).sidearm else ("walk_forward" if strolls or b2 and not ball else ("sprint_forward" if dash and clone and pace > 0.95 else _runs())))),
		"wall": clone and st.kind == HIGH and length > 1.6, "leans": leans, "ball": ball, "curl": 0.0}
	if clone and _made().get("across", false) and stance.kind == LOW and Guns.stance_of(_clip) == "low":
		job.curl = _gets_up() * 0.8    # (up with it first, and then he goes)
	if lets_by > 0.0 and not ball:
		job.curl = float(job.curl) + lets_by
	lets_by = 0.0
	if ball:
		# It curls up first, unless it is rolling already or nobody sees it yet,
		# and the wheel comes to rest the way it opens from: whole turns.
		var turns := length / (DroidekaRig.AROUND * _hips)
		job.seen = node.visible
		job.curl = 0.0 if _wheeling or not node.visible else DroidekaRig.CURL
		job.from_turn = _wheel if _wheeling else 0.0
		var whole := maxf(ceilf(float(job.from_turn) + 0.2), floorf(float(job.from_turn) + turns))
		if turns / (whole - job.from_turn) > (whole + 1.0 - job.from_turn) / turns:
			whole += 1.0
		job.to_turn = job.from_turn + turns if going_on else whole
		_wheel = job.to_turn
		_wheeling = going_on
	if not _planned.is_empty() and _planned.get("rush", false) and _planned.frame == Engine.get_process_frames() and absf(delay - float(_planned.ends)) < 0.05:
		job.flying = float(_planned.lane.last if _planned.has("lane") else _planned.top)      # (straight on from the stretch before)
	var lane := TrenchRun.of(self, job)
	if lane != null:
		job.lane = lane
	else:
		# (not out of a sprint: he'd lose a third of his speed at one stroke)
		var foe := {}
		if float(job.get("flying", 0.0)) < ChargeRun.TOP + 0.3:
			foe = ChargeRun.at(self, path, from, st.pos, length, job.has("flying") and _planned.has("foe"))
		if not foe.is_empty():
			job.foe = foe
			job.clip = RunFire.CLIP
			job.top = minf(top, ChargeRun.TOP)
	var time := _time_of(job)
	job.time = time
	job.ends = delay + time
	job.frame = Engine.get_process_frames()
	_planned = job
	_plan = st.pos if leans.is_empty() else leans.pos
	if delay > 0.0:
		view.after(delay, func(): _begin(job))
	else:
		_begin(job)
	view.after(delay + 0.1, func(): view.stir(u, 0.55, minf(time, 3.0)))
	return time + (0.12 if going_on else (DroidekaRig.OPEN + 0.05 if ball else 0.3)) + (0.0 if leans.is_empty() else LEANS)


## How fast he runs (metres a second).
func _top(dash: bool, ball := false) -> float:
	var kind := ("hurt" if (rig as TrooperRig).hurt else ("officer" if (rig as TrooperRig).sidearm else ("dash" if dash else "clone"))) if clone else ((("droideka" if ball else "droideka_walk") if rig is DroidekaRig else ("b2" if b2 else "b1")) + ("_dash" if dash and (ball or not rig is DroidekaRig) else ""))
	return float(SPEED[kind] if moves else SPEED.clone) * pace


## About how long he takes to run along these tiles.
func takes(tiles: Array, dash: bool) -> float:
	return 0.1 + tiles.size() * BattleView.CELL / _top(dash) + TrenchRun.longer(self, tiles, _top(dash))


var charging: RunFire               # he fires on the run he is on (ChargeRun)
var _planned := {}                 # the last run he has been told to make


## How long a run takes him.
func _time_of(job: Dictionary) -> float:
	if job.has("lane"):
		return job.lane.plot()
	var time: float = job.curl
	var ds := 0.05
	var s := 0.0
	while s < float(job.len):
		time += minf(ds, float(job.len) - s) / _pace(job, s + ds * 0.5)
		s += ds
	return time


## The last stretch he was given (going_on) ends where somebody fires at him,
## and that one has him in his sights by then: he doesn't slow down for it.
## Missed, he is into the next stretch at the same run. `ready`: how long it
## takes that one; he runs a little slower if he would be there before.
## Returns how much sooner he gets there.
func runs_through(ready := 0.0) -> float:
	if _planned.is_empty() or _planned.ball or not _planned.going_on:
		return 0.0
	var was := float(_planned.time)
	_planned.rush = true
	_planned.time = _time_of(_planned)
	if _planned.has("lane") and float(_planned.time) < ready:
		_planned.lane.stretch(ready)
		_planned.time = ready
	for i in 4:
		if float(_planned.time) < ready - 0.02:
			_planned.top = float(_planned.top) * float(_planned.time) / ready
			_planned.time = _time_of(_planned)
	_planned.ends = float(_planned.ends) - was + float(_planned.time)
	return was - float(_planned.time) + 0.12


const LEANS := 0.55                 # seconds from the middle of a doorway back against its side
## How far short of the end of a run he starts to come to a stand (metres).
const SETTLE := 0.8
## Metres he still goes in the clip that turns his back to a wall, at so many
## seconds of it.
const TO_WALL := [Vector2(1.1, 0.12), Vector2(0.78, 0.25), Vector2(0.68, 0.33), Vector2(0.55, 0.43), Vector2(0.45, 0.53), Vector2(0.38, 0.6), Vector2(0.3, 0.67),
	Vector2(0.235, 0.73), Vector2(0.17, 0.8), Vector2(0.115, 0.87), Vector2(0.08, 0.93), Vector2(0.045, 1.0), Vector2(0.018, 1.07), Vector2(0.0, 1.13)]

## How fast he goes `s` metres into a run.
func _pace(job: Dictionary, s: float) -> float:
	return job.lane.pace(s) if job.has("lane") else _own_pace(job, s)


## ... where the ground is firm and level.
func _own_pace(job: Dictionary, s: float) -> float:
	var left := maxf(0.0, float(job.len) - s)
	if job.ball:
		return maxf(0.5, minf(float(job.top), minf(sqrt(0.25 + 2.0 * ROLL_ACCEL * s), sqrt(0.25 + 2.0 * ROLL_BRAKE * left))))
	if job.has("flying"):
		s += float(job.flying) * float(job.flying) / (2.0 * ACCEL)
	if job.get("rush", false):
		left = 100.0
	if clone and not job.wall:
		# (from a stand and to a stand: nobody is at a run from one frame to the next)
		return maxf(0.3, minf(float(job.top), minf(sqrt(0.09 + 2.0 * ACCEL * s), sqrt(0.09 + 2.0 * BRAKE * left))))
	var arrive := 1.6 if job.wall else 0.9
	var brake := BRAKE
	if job.wall and view.prism != null:      # (indoors he is round before he gets to it, and no leg swings into it)
		arrive = 0.4
		brake = 6.0
	return maxf(0.8, minf(float(job.top), minf(sqrt(0.8 + 2.0 * ACCEL * s), sqrt(arrive * arrive + 2.0 * brake * left))))


## Get a man in his sights: up over his cover, or out past the side of it.
## Returns how long until he can fire.
## `out_at`: where he shows himself instead (lean_out).
## `mark`: the other is still on his way, and this is where he will be when he
## fires (BattleView.catches). His rifle follows him there.
func aim(at: Dictionary, out_at = null, mark := {}) -> float:
	if done:
		return 0.0
	var time := aim_time(at if mark.is_empty() else mark, out_at, not mark.is_empty())
	var spot := fire_spot(at if mark.is_empty() else mark, out_at)
	target = at
	_wheeling = false
	_curled = false
	_plan = spot.pos
	_reach_over(spot.pos, spot.yaw)
	if not _job.is_empty() and _job.do == "shift" and (_job.to as Vector3).distance_to(spot.pos) < 0.05 and not _turns_back():
		_job.yaw1 = spot.yaw
	else:
		var way := Vector2(spot.pos.x - node.position.x, spot.pos.z - node.position.z).length()
		_shift(spot.pos, spot.yaw, _step_time(way, angle_difference(_yaw, spot.yaw), 0.16, 2.9) * (EASY if not mark.is_empty() else 1.0), true)
	if not mark.is_empty() and not _job.is_empty():
		_job.round = angle_difference(float(_job.yaw0), float(_job.yaw1))
	return time


## On overwatch he sees him coming: he takes this much longer over it.
const EASY := 1.2

## An ARC who had only just begun to turn away and look about him is round to his
## man as soon as that takes him, not when that turn would have been over: his
## first bolt went into the deck.
func _turns_back() -> bool:
	return _made().get("two", false) and not bool(_job.aiming)


## How long a step or two take him, `way` metres and `round` radians. Nobody
## spins on the spot: a quarter turn in 0.16 seconds is too snappy. With a Z-6
## at his hip he takes his time over it.
func _step_time(way: float, round: float, least: float, pace: float) -> float:
	var t := least + way / _stride(pace)
	if clone and absf(round) > 0.8 and _made().get("across", false) and Guns.stance_of(_clip) == "low":
		t = maxf(t, 0.36 + absf(round) * 0.36)      # (up with a long gun first)
	return (maxf(t, 0.24 + absf(round) * 0.28) if clone and absf(round) > 0.06 else t) / minf(1.0, self.pace)


## How long aim() would take from where he is now.
func aim_time(at: Dictionary, out_at = null, easy := false) -> float:
	var spot := fire_spot(at, out_at)
	var from := node.position if _job.is_empty() or _job.do == "shift" else _plan
	var way := Vector2(spot.pos.x - from.x, spot.pos.z - from.z).length()
	var time := 0.0
	if not _job.is_empty() and _job.do == "shift" and (_job.to as Vector3).distance_to(spot.pos) < 0.05 and not _turns_back():
		time = maxf(0.0, float(_job.time) - float(_job.t))
	elif way >= 0.05 or absf(angle_difference(_yaw, float(spot.yaw))) >= 0.06:
		time = _step_time(way, angle_difference(_yaw, float(spot.yaw)), 0.16, 2.9) * (EASY if easy else 1.0)
	if clone:       # (the launcher goes on his back first)
		time = maxf(time, (rig as TrooperRig).stowing())
	return time + (raise_time() if _up() < 0.6 else 0.0)


## How long he takes to get his gun up (a Z-6 isn't a pistol).
func raise_time() -> float:
	if clone and (rig as TrooperRig).hold != null:
		return 1.0 / (rig as TrooperRig).body.aim_rate + 0.02
	return 0.2


## How high the gun is that he fires with (metres over his boots), the way
## he'd rather have it first.
func guns_up() -> Array:
	if not clone or not _made().has("reach"):
		return [view.GUN_UP]
	return [SHOULDER, HIP] if _in_trench() else [HIP, float(_made().reach)]


func _in_trench() -> bool:
	var dug := view.trenches()
	return dug != null and dug.has(u.cell)


func _made() -> Dictionary:
	return Guns.LIST.get((rig as TrooperRig).gun, {}) if rig is TrooperRig and (rig as TrooperRig).hold != null else {}


## A Z-6 is fired from the hip, so he steps out past the side of what he is
## behind, or it would clip into the rock. Where there is no room beside it he
## heaves it up over the edge. From `pos`, firing the way `yaw`.
func _reach_over(pos: Vector3, yaw: float) -> void:
	if not clone or not _made().has("reach"):
		return
	var top := 0.0
	var h: float = guns_up().max()
	while h > 0.6 and top == 0.0:
		if not _gun_room(pos, Vector3(sin(yaw), 0.0, cos(yaw)), [h]):
			top = h
		h -= 0.04
	# (on the bags of a trench its barrels lie)
	(rig as TrooperRig).hold.clear = top + (0.08 if _in_trench() else 0.14) if top > 0.0 else 0.0
	(rig as TrooperRig).hold.heave = 0.8 if _in_trench() else GunHold.OVER


const HIP := 0.95                   # how high a gun is that is fired from the hip (metres)
const SHOULDER := 1.46              # ... and heaved up over the lip of a trench

## Is there room for a long gun at his right hip, from here, that way?
func _gun_room(pos: Vector3, way: Vector3, high := [0.72, 0.95, 1.12]) -> bool:
	if view.solid == null:
		return true
	var right := Vector3(-way.z, 0.0, way.x)
	for h in high:
		for r in [0.0, 0.2, 0.4]:
			var from := pos + right * float(r) + Vector3(0, float(h), 0)
			if not view.solid.between(from - way * 0.15, from + way * 1.25).is_empty():
				return false
	return true


## Where he can stand to fire past the side of something low, the side of his
## man first.
func _beside_it(d: Vector2i, at: Dictionary) -> Array:
	var out := []
	var here := view.cell_pos(u.cell)
	var to := view.hit_place(at)
	var sides := [1, -1]
	if Vector2(at.cell - u.cell).dot(Vector2(_beside(d, 1))) < 0.0:
		sides = [-1, 1]
	for s: int in sides:
		var o := _beside(d, s)
		if not view.rules.can_stand(u.cell + o, u):
			continue
		for reach in [0.8, STEP_OUT, 1.25, 1.45]:
			var p := here + Vector3(o.x, 0.0, o.y) * float(reach)
			var way := Vector3(to.x - p.x, 0.0, to.z - p.z).normalized()
			if _gun_room(p, way):
				out.append(p)
	return out


## He's done with it: back to his cover.
func stand_down() -> float:
	target = {}
	if done:
		return 0.0
	return settle()


## Is he in the middle of something of his own, or free to do as he's told?
func idle() -> bool:
	return not done and not held and not waits and target.is_empty() and _job.is_empty()


## The fight is over: he gets up out of his cover to the middle of his tile and
## turns that way. Returns how long that takes.
func stands_easy(yaw: float) -> float:
	if done or held or not clone or not moves:
		return 0.0
	at_ease = true
	target = {}
	watch_dir = null
	tube_at = null
	small = ""
	if _made().has("reach"):
		view.after(0.6, func():
			if not done and (rig as TrooperRig).hold != null:
				(rig as TrooperRig).hold.clear = 0.0)
	var to := view.cell_pos(u.cell)
	to = view.fit(to, to)
	stance = {"kind": OPEN, "dir": Vector2i.ZERO, "side": 0, "pos": to, "yaw": yaw, "wall": false}
	_plan = to
	var way := Vector2(to.x - node.position.x, to.z - node.position.z).length()
	var round := absf(angle_difference(_yaw, yaw))
	return _shift(to, yaw, maxf(_step_time(way, round, 0.2, 2.2), 0.5 + round * 0.3), false)


## Into the best stance his tile has (after a move, or when the foes have moved).
func settle() -> float:
	if done or held or waits or _wheeling or _curled or not target.is_empty() or not moves or view.landing() and not view.rising():
		return 0.0
	if at_ease or not _job.is_empty() and _job.do == "run":
		return 0.0
	var st := plan_stance(u.cell)
	if clone and _made().has("reach"):
		view.after(0.6, func():        # (once it's back over the edge)
			if not done and target.is_empty() and (rig as TrooperRig).hold != null:
				(rig as TrooperRig).hold.clear = 0.0)
	var way := Vector2(st.pos.x - node.position.x, st.pos.z - node.position.z).length()
	var same: bool = st.kind == stance.kind and st.dir == stance.dir and st.side == stance.side
	if same and way < 0.06 and absf(angle_difference(float(st.yaw), _yaw)) < 0.3:
		return 0.0
	if same and not _job.is_empty() and _job.do == "shift" and (_job.to as Vector3).distance_to(st.pos) < 0.06:
		return 0.0
	stance = st
	_plan = st.pos
	var round := angle_difference(_yaw, float(st.yaw))
	var time := _step_time(way, round, 0.2, 2.6)
	if clone:      # (nothing hurries him now: the gun comes down and he turns with it)
		time = maxf(time, (0.45 + absf(round) * 0.3 + (0.3 if _made().get("two", false) and _up() > 0.35 else 0.0)) / minf(1.0, pace))      # (two pistols: he stands square to his man, his shoulders have twice as far to go)
		time = maxf(time, (0.3 + way * 0.8) / minf(1.0, pace))
	var late := 0.0
	if _over_it():                 # (up on his feet, and it up over the edge, and then round with it)
		late = _gets_up() * (1.0 if Guns.stance_of(_clip) == "low" else 0.5)
		time += late
	_shift(st.pos, st.yaw, time, false)
	if not _job.is_empty():
		_job.late = late / time
	return time


## Seconds he takes from his knees to his feet with a long gun.
func _gets_up() -> float:
	return 0.45 if _made().has("reach") else 0.25


## How fast he takes a step or two (a droideka's legs are short).
func _stride(pace: float) -> float:
	return 1.6 if rig is DroidekaRig else pace


## Where he would fire at a man from, and which way he'd face: {pos, yaw}
func fire_spot(at: Dictionary, out_at = null) -> Dictionary:
	var pos: Vector3 = out_at if out_at != null else view.shot_line(u, at).from
	var look := view.hit_place(at) - pos
	return {"pos": pos, "yaw": atan2(look.x, look.z)}


## The places he could fire at a man from, the best first (BattleView.shot_line
## takes the first with a clear way to him): up over his cover, round the
## side of it, or a little to one side.
func fire_spots(at: Dictionary) -> Array:
	if is_same(target, at):
		return [_plan]                 # he has him in his sights already
	var st := stance if stance.has("pos") and view.cell_pos(u.cell).distance_to(stance.pos) < 1.0 else plan_stance(u.cell)
	var here := view.cell_pos(u.cell)
	var to := view.hit_place(at) - here
	var way := Vector2(to.x, to.z).normalized()
	var line: Dictionary = view.rules.sight_line(u.cell, at.cell) if view.rules != null else {"ok": true, "from": u.cell}
	var spots := []
	if line.ok and line.from != u.cell:
		# Round the side of it.
		var o: Vector2i = line.from - u.cell
		var ahead := Vector3.ZERO
		for d in DIRS4:
			if view.rules.cover_at(u.cell + d) >= FULL and Vector2(d).dot(way) > 0.3 and d.x * o.x + d.y * o.y == 0 \
					and (view.prism == null or view.prism.stands_by(u.cell, d)):
				ahead = Vector3(d.x, 0.0, d.y) * minf(0.3, maxf(0.0, view.cover_gap(u.cell, d) - 0.4))
				break
		for reach in [STEP_OUT, 1.25, 1.45, 1.65]:
			for k in [1.0, 0.0]:
				spots.append(here + Vector3(o.x, 0.0, o.y) * float(reach) + ahead * float(k))
		return _standing(_roomy(spots, at))
	var pos := here
	var dug := view.trenches()
	if dug != null and dug.has(u.cell) and not dug.joined(u.cell, at.cell):
		var lip := _lip_to(u.cell, way)
		pos = _at_lip(u.cell, lip) if lip != Vector2i.ZERO else here
	elif st.dir != Vector2i.ZERO:
		var along := Vector2(st.dir).dot(way)
		if st.kind == LOW and along > 0.3:
			pos = here.lerp(st.pos, 0.75)                 # he comes up behind it
		elif st.kind == HIGH and along > 0.3:
			# It stands beside the line, not in it: he only has to turn round,
			# clear of its edge.
			var side := way - Vector2(st.dir) * along
			pos = here + Vector3(side.x, 0.0, side.y).normalized() * 0.45 if side.length() > 0.1 else here
		else:
			pos = here.lerp(st.pos, 0.4)
	spots = [pos, here]
	if clone and st.kind == LOW and _made().has("reach") and Vector2(st.dir).dot(way) > 0.2 and view.rules != null:
		spots = _beside_it(st.dir, at) + spots
	var across := Vector3(way.y, 0.0, -way.x)
	for k in [0.3, -0.3, 0.6, -0.6, 0.85, -0.85]:
		spots.append(here + across * float(k))
	return _standing(_roomy(spots, at))


## With a Z-6 at his hip: the places first where nothing stands in the way of
## it, or he would hold it up along the wall he has just come out from behind.
func _roomy(spots: Array, at: Dictionary) -> Array:
	if not clone or not _made().has("reach") or _in_trench():
		return spots
	var to := view.hit_place(at)
	var out := []
	var rest := []
	for p: Vector3 in spots:
		var feet := Vector3(p.x, view.ground_height(p.x, p.z), p.z)
		(out if _gun_room(feet, Vector3(to.x - p.x, 0.0, to.z - p.z).normalized()) else rest).append(p)
	return out + rest


## Those of these places a man can stand on (at least one of them).
func _standing(spots: Array) -> Array:
	for i in spots.size():
		spots[i].y = view.ground_height(spots[i].x, spots[i].z)
	var level: float = view.cell_pos(u.cell).y
	var out := spots.filter(func(p): return absf(p.y - level) < 0.6 and view.has_room(p, u))
	if view.prism != null:
		# (first those where he has no shoulder in a wall)
		var wide := func(p): return not view.solid.touches(p, _wide() - 0.1, 0.95, 1.5)
		out = out.filter(wide) + out.filter(func(p): return not wide.call(p))
	return out if not out.is_empty() else [view.fit(view.cell_pos(u.cell), spots[0])]


## Somebody is about to fire at him from there: if a wall stands between them
## he is caught leaning out past it (or the bolts would go through the wall).
func lean_out(from: Dictionary, delay := 0.0) -> void:
	if done or view.rules == null or not moves or held or waits or not target.is_empty():
		return
	var to: Vector3 = view.shot_line(from, u).to
	if Vector2(to.x - node.position.x, to.z - node.position.z).length() < 0.12:
		return
	if delay > 0.0:
		view.after(delay, func(): lean_out(from))
		return
	aim(from, to)
	view.after(1.6, func():
		if not done and is_same(target, from):
			stand_down())


## The places he may be standing when a shot from `from` gets to him, the
## likeliest first: where he is, or leaning out from behind something.
func hit_spots(from: Dictionary) -> Array:
	if done or view.rules == null or not moves or held or waits:
		return [node.position]
	if not target.is_empty():
		return [_plan]
	if not _job.is_empty() and _job.do == "run":
		return [node.position]
	var line: Dictionary = view.rules.sight_line(from.cell, u.cell)
	var here := view.cell_pos(u.cell)
	var spots := []
	if line.ok and line.to != u.cell:
		var o: Vector2i = line.to - u.cell
		for reach in [LEAN, 0.85, STEP_OUT, 1.25, 1.45, 1.65]:
			spots.append(here + Vector3(o.x, 0.0, o.y) * float(reach))
		return _standing(spots)
	var to := view.cell_pos(from.cell) - here
	var across := Vector3(to.z, 0.0, -to.x).normalized()
	for k in [0.35, -0.35, 0.65, -0.65, 0.85, -0.85]:
		spots.append(here + across * float(k))
	return [node.position] + _standing([here] + spots)


## How tall he is standing now: 1 upright, about 0.6 down behind something.
func tall() -> float:
	if not target.is_empty():
		return 1.0
	if stance.kind == LOW and _job.is_empty() and moves and not b2 and _clip != "idle_aiming":
		return 0.64
	return 1.0


## A hit: he rocks with it.
func rock(push: Vector3, power := 1.0) -> void:
	if moves and rig.body != null:
		rig.body.rock(push, power)


## When a grenade leaves his hand, seconds into "fight/throw", and how fast he does it.
const THROW_AT := 0.92
const THROW_SPEED := 1.35

## He throws something to `to`: up from his cover, a hand to his belt, over
## his head and away. `let_go` is called with the place it leaves his hand.
## Returns how long that takes from now.
func throw(to: Vector3, let_go: Callable) -> float:
	var here := view.cell_pos(u.cell)
	var way := to - here
	var pos := here
	if stance.kind != OPEN:
		pos = here.lerp(stance.pos, 0.3)
		if stance.kind == HIGH and int(stance.side) != 0:
			var o := _beside(stance.dir, int(stance.side))
			if Vector2(way.x, way.z).normalized().dot(Vector2(stance.dir)) > 0.3:
				pos = here + Vector3(o.x, 0, o.y) * STEP_OUT * 0.9
	pos = view.fit(here, pos)
	pos.y = view.ground_height(pos.x, pos.z)
	var dist := Vector2(pos.x - node.position.x, pos.z - node.position.z).length()
	var up := _shift(pos, atan2(to.x - pos.x, to.z - pos.z), 0.18 + dist / 2.8, true)
	stance = {"kind": OPEN, "dir": Vector2i.ZERO, "side": 0, "pos": pos, "yaw": atan2(to.x - pos.x, to.z - pos.z), "wall": false}
	_plan = pos
	held = true
	if clone and _made().get("two", false):       # (his right hand puts its pistol away first)
		up = maxf(up, 0.18) + 0.30
	var arm: bool = clone or rig is DroidRig and DroidRig.THROWS.has((rig as DroidRig).kind)
	var out := up + THROW_AT / THROW_SPEED if arm else up + 0.35
	if clone and _made().get("two", false):
		view.after(maxf(0.0, up * 0.75 - 0.30), func():
			if not done:
				(rig as TrooperRig).swap_hands(true))
	view.after(up * 0.75, func():
		if done or not arm:
			return
		if not clone:
			(rig as DroidRig).throws(THROW_SPEED, 1.7)
			return
		(rig as TrooperRig).swap_hands(true)
		(rig as TrooperRig).gesture("fight/throw", 0.16, THROW_SPEED, 0.0, 1.7))
	view.after(out, func():
		if is_instance_valid(rig) and not done:
			let_go.call(hand("r") if clone else ((rig as DroidRig).left_hand() if arm else rig.muzzle())))
	view.after(out + 0.55, func():
		held = false
		if done:
			return
		if clone:
			(rig as TrooperRig).swap_hands(false)
		settle())
	return out


## Up out of his cover with the launcher on his shoulder, to fire it at `to`.
## Returns how long until he can. tube_down() when it has left.
func tube(to: Vector3, at := {}) -> float:
	var me := rig as TrooperRig
	if done or not clone or not me.has_tube():
		return 0.0
	var spot := {"pos": node.position, "yaw": atan2(to.x - node.position.x, to.z - node.position.z)}
	if not at.is_empty():
		spot = fire_spot(at)
	else:
		# (He fires at the ground there: out from behind whatever he is behind.)
		var here := view.cell_pos(u.cell)
		var pos := here if stance.kind == OPEN else here.lerp(stance.pos, 0.25)
		if stance.kind == HIGH and int(stance.side) != 0:
			var o := _beside(stance.dir, int(stance.side))
			if Vector2(to.x - here.x, to.z - here.z).normalized().dot(Vector2(stance.dir)) > 0.3:
				pos = here + Vector3(o.x, 0, o.y) * STEP_OUT * 0.9
		pos = view.fit(here, pos)
		pos.y = view.ground_height(pos.x, pos.z)
		spot = {"pos": pos, "yaw": atan2(to.x - pos.x, to.z - pos.z)}
	held = true
	target = {}
	watch_dir = null
	var out := me.shoulder_tube(true)
	# He takes it off his back where he is safe, and steps out with it.
	var way := Vector2(spot.pos.x - node.position.x, spot.pos.z - node.position.z).length()
	var step := _step_time(way, angle_difference(_yaw, float(spot.yaw)), 0.2, 2.4)
	_plan = spot.pos
	view.after(maxf(0.0, out * 0.72), func():
		if done:
			return
		stance = {"kind": OPEN, "dir": Vector2i.ZERO, "side": 0, "pos": spot.pos, "yaw": spot.yaw, "wall": false}
		_shift(spot.pos, spot.yaw, step, true)
		tube_at = to)
	return maxf(out, out * 0.72 + step) + raise_time()


var tube_at = null                  # what he aims the launcher at (world space), or null


func tube_down() -> void:
	tube_at = null
	if done:
		held = false
		return
	var t := (rig as TrooperRig).shoulder_tube(false)
	view.after(t * 0.6, func():
		held = false
		settle())


## His hand, in world space.
func hand(s: String) -> Vector3:
	if clone:
		return (rig as TrooperRig).bone_pos(s + "_hand")
	return node.position + Vector3(0, 1.2, 0)


## Hands on something for a while: a terminal, a man on the ground (`low`: he
## goes down on a knee to it). Returns how long until he starts on it.
func work(at: Vector3, seconds: float, low := false, from = null, on_man := false) -> float:
	if done or not moves:
		return 0.0
	var way := at - node.position
	var yaw := atan2(way.x, way.z)
	# Within arm's reach of it: a step in, and settle() takes him back.
	var gap := Vector2(way.x, way.z).length() - 0.66
	var spot := node.position
	if gap > 0.1:
		spot += Vector3(way.x, 0, way.z).normalized() * minf(gap, 1.1)
		spot.y = view.ground_height(spot.x, spot.z)
	if from != null:              # (he has been told where to kneel)
		spot = Vector3(from.x, view.ground_height(from.x, from.z), from.z)
		gap = Vector2(spot.x - node.position.x, spot.z - node.position.z).length()
		yaw = atan2(at.x - spot.x, at.z - spot.z)
	var lead := _shift(spot, yaw, 0.35 + maxf(gap, 0.0) * 0.35, false)
	stance = {"kind": OPEN, "dir": Vector2i.ZERO, "side": 0, "pos": spot, "yaw": yaw, "wall": false}
	held = true
	busy_hands = low
	_dress(0.35)
	var b: BodyLayer = rig.body
	# On a wounded man he needs both hands: his rifle goes on its sling.
	var both: bool = (low or on_man) and clone
	var across := Vector3(cos(yaw), 0.0, -sin(yaw)) * 0.07       # (his left)
	# He looks at what his hands are doing, whoever is out there.
	b.look_down = 62.0 if low else 48.0
	eyes_on = at
	var tw := view._tw()
	tw.tween_interval(lead + 0.15)
	tw.tween_method(func(w: float):
		b.hands["l"] = [at + across if both else at, w, 1.0]
		if both:
			b.hands["r"] = [at - across, w, 0.8]
			(rig as TrooperRig).puts_away(w)
		elif clone and not (rig as TrooperRig).sidearm:
			(rig as TrooperRig).one_hand = Vector3(-0.12, -0.72, 0.6)
			(rig as TrooperRig).one_hand_w = w, 0.0, 1.0, 0.3)
	tw.tween_interval(seconds)
	tw.tween_method(func(w: float):
		for s in b.hands:
			b.hands[s][1] = w
		if both:
			(rig as TrooperRig).puts_away(w)
		elif clone:
			(rig as TrooperRig).one_hand_w = w, 1.0, 0.0, 0.3)
	tw.tween_callback(func():
		b.hands.clear()
		b.look_down = BodyLayer.LOOK_PITCH
		eyes_on = null
		held = false
		busy_hands = false
		settle())
	return lead + 0.45


const PATCH_FAR := 0.47              # from his feet to the near side of the man he sees to
const PATCH_AT := 0.8                # when his hand is on the wound, seconds after he has got there
const PATCH_LONG := 1.75

## He sees to a man who is up, or down on one knee: in close beside him, a
## hand on his shoulder, the other from the pouch at his belt to the wound
## with a bacta patch. Returns how long until the patch is on.
func patch(other: Fighter) -> float:
	if done or not clone or other == null or not (other.rig is TrooperRig):
		return 0.0
	var him: Vector3 = other.node.position
	var low: bool = other.stance.kind == LOW and other.moves
	var spot := _place_by(other)
	var gap := Vector2(spot.x - node.position.x, spot.z - node.position.z).length()
	var way := (him - spot) * Vector3(1, 0, 1)
	var yaw := atan2(way.x, way.z)
	var lead := _shift(spot, yaw, 0.35 + gap * 0.35, false)
	stance = {"kind": OPEN, "dir": Vector2i.ZERO, "side": 0, "pos": spot, "yaw": yaw, "wall": false}
	held = true
	busy_hands = low
	_dress(0.35)
	var b: BodyLayer = rig.body
	var me := rig as TrooperRig
	b.look_down = 55.0
	eyes_on = him + Vector3(0, 0.8 if low else 1.2, 0)
	var ahead := way.normalized()
	var left := Vector3(ahead.z, 0.0, -ahead.x)
	var pad := _bacta()
	var tw := view._tw()
	tw.tween_interval(lead)
	tw.tween_method(func(t: float):
		if done or not is_instance_valid(other) or not is_instance_valid(other.rig):
			b.hands.clear()
			pad.visible = false
			return
		var on: TrooperRig = other.rig
		# The near side of him, wherever he has shifted to.
		var top := (on.bone_pos("l_upper") + on.bone_pos("r_upper")) * 0.5
		var hips := on.bone_pos("pelvis")
		var face := on.global_transform.basis.z.normalized()
		var deep := 0.17 + 0.06 * absf(face.cross(ahead).y)
		var off := 1.0 - smoothstep(PATCH_LONG - 0.35, PATCH_LONG, t)
		var rock := 0.012 * sin((t - PATCH_AT) * 9.0) * smoothstep(PATCH_AT, PATCH_AT + 0.2, t) * off
		b.lean_in = smoothstep(0.1, 0.5, t) * off
		me.puts_away(smoothstep(0.0, 0.3, t) * off)
		# (One of them may stand higher, on a ramp: no reaching up or down for him.)
		var mine := me.bone_pos("l_upper").y
		var hold := top - ahead * (deep - 0.015) + left * 0.05 + Vector3(0, 0.085, 0)
		hold.y = clampf(hold.y, mine - 0.12, mine + 0.14)
		b.hands["l"] = [hold, smoothstep(0.05, 0.45, t) * off, 0.0,
			{"fingers": (ahead + Vector3(0, -0.12, 0) - left * 0.2).normalized(), "palm": Vector3(0, -1, 0) + ahead * 0.25, "elbow": Vector3(0.75, -0.55, -0.1), "grip": 0.22}]
		# The pouch on his right hip first, then the wound.
		var belt := me.bone_pos("pelvis") - left * 0.2 + ahead * 0.06 + Vector3(0, 0.03, 0)
		var wound := hips.lerp(top, 0.6) - ahead * (deep + 0.01 - rock) - left * 0.07
		wound.y = clampf(wound.y, mine - 0.27, mine)
		var k := smoothstep(0.42, PATCH_AT, t)
		var at := belt.lerp(wound, k) - ahead * 0.05 * sin(k * PI)
		var palm := (left * 0.8 + Vector3(0, -0.5, 0)).lerp(ahead, k).normalized()
		var fingers := (ahead * 0.4 + Vector3(0, -0.9, 0)).lerp(left * 0.75 + Vector3(0, 0.65, 0), k).normalized()
		b.hands["r"] = [at, smoothstep(0.0, 0.28, t) * off, 0.0,
			{"fingers": fingers, "palm": palm, "elbow": Vector3(-0.85, -0.4, -0.3), "grip": lerpf(0.55, 0.15, k), "item": pad}]
		pad.visible = t > 0.36 and t < PATCH_LONG - 0.35, 0.0, PATCH_LONG, PATCH_LONG)
	tw.tween_callback(_hands_back)
	return lead + PATCH_AT


## He sees to himself: the rifle low in one hand, the other from his pouch to
## his side with a bacta patch, and he looks at what he is doing.
func patch_self() -> float:
	if done or not clone:
		return 0.3
	held = true
	var b: BodyLayer = rig.body
	var me := rig as TrooperRig
	var pad := _bacta()
	b.look_down = 60.0
	var tw := view._tw()
	tw.tween_method(func(t: float):
		if done:
			b.hands.clear()
			pad.visible = false
			return
		var face := node.global_transform.basis.z.normalized()
		var left := Vector3(face.z, 0.0, -face.x)
		var hips := me.bone_pos("pelvis")
		var chest := me.bone_pos("chest")
		var off := 1.0 - smoothstep(1.35, 1.7, t)
		var k := smoothstep(0.4, 0.75, t)
		var belt := hips + left * 0.17 + face * 0.1 + Vector3(0, 0.04, 0)
		var wound := hips.lerp(chest, 0.5) + face * (0.165 + 0.01 * sin((t - 0.75) * 9.0) * k * off) - left * 0.06
		eyes_on = belt.lerp(wound, k) + face * 0.25
		b.hands["l"] = [belt.lerp(wound, k) + face * 0.06 * sin(k * PI), smoothstep(0.0, 0.3, t) * off, 0.0,
			{"fingers": (face * 0.3 + Vector3(0, -0.95, 0)).lerp(-left + Vector3(0, 0.1, 0), k).normalized(), "palm": (-left * 0.7 - face * 0.7).lerp(-face, k).normalized(),
				"elbow": Vector3(0.9, -0.3, 0.1), "grip": lerpf(0.5, 0.15, k), "item": pad}]
		if not me.sidearm:
			me.one_hand = Vector3(-0.12, -0.72, 0.6)
			me.one_hand_w = smoothstep(0.0, 0.25, t) * off
		pad.visible = t > 0.34 and t < 1.35, 0.0, 1.7, 1.7)
	tw.tween_callback(func():
		me.one_hand_w = 0.0
		_hands_back())
	return 0.75


## Back on his feet from where he lies (BattleView.lies), and then to his
## place. Returns how long until he stands.
func get_up(lie: Dictionary) -> float:
	var clip: String = "rescue/up_from_back" if lie.get("back", true) else "rescue/up_from_front"
	if lie.is_empty() or done or not clone or not (rig as TrooperRig).has_clip(clip):
		return 0.0
	held = true
	flat = true
	_job = {}
	# (His hips are LYING metres ahead of the figure's own middle when either
	# clip starts; his head lies behind him in the one and ahead in the other.)
	_yaw = float(lie.head) + (PI if lie.back else -0.17)
	node.rotation.y = _yaw
	var at: Vector3 = (lie.hips as Vector3) - Vector3(sin(_yaw), 0, cos(_yaw)) * LYING
	node.position = Vector3(at.x, view.footing(at.x, at.z), at.z)
	_plan = node.position
	stance = {"kind": OPEN, "dir": Vector2i.ZERO, "side": 0, "pos": node.position, "yaw": _yaw, "wall": false}
	return _rise(clip, 0.0)

const LYING := 0.08
## How far a man gets from where he lay while he gets up (metres, his own space).
const RISE_WAY := {"rescue/up_from_back": Vector3(0.14, 0, 0.72), "rescue/up_from_front": Vector3(-0.1, 0, -1.03)}


## Up from the ground. The clip takes him a step away from where he lay: the
## figure's own middle (and the ring under him) goes along, so that he does not
## slide back to it afterwards.
func _rise(clip: String, blend: float) -> float:
	var me := rig as TrooperRig
	me.gesture(clip, blend, UP_SPEED)
	var time: float = (me._player.current_animation_length - 0.35) / UP_SPEED
	var from := node.position
	var way: Vector3 = RISE_WAY[clip]
	# (When he is done with the clip his figure goes back over the ring in the
	# same moment, and his body doesn't notice: BodyLayer.goes_home.)
	var on_way := [false]
	var tw := view._tw()
	tw.tween_method(func(k: float):
		if done or not flat or on_way[0] and not me.body.goes_home:
			return
		var on := way * smoothstep(0.2, 0.9, k)
		var p := from + Basis(Vector3.UP, _yaw) * on
		node.position = Vector3(p.x, lerpf(view._even_height(p, way.normalized().rotated(Vector3.UP, _yaw) * 0.35), view.footing(p.x, p.z), k), p.z)
		rig.position = Vector3(-on.x, rig.position.y, -on.z)
		if k > 0.15 and not on_way[0] and me.body != null:
			on_way[0] = true
			me.body.goes_home = true, 0.0, 1.0, time)
	tw.tween_callback(func():
		if flat and not done:
			flat = false
			held = false
			settle())
	var last := [Vector3.ZERO]
	tw.tween_interval(0.4)
	tw.tween_callback(func():
		if me.body != null:
			me.body.goes_home = false
		last[0] = rig.position * Vector3(1, 0, 1))
	tw.tween_method(func(k: float):
		if not done and (last[0] as Vector3).length() > 0.001:
			rig.position = (last[0] as Vector3) * k + Vector3(0, rig.position.y, 0), 1.0, 0.0, 0.2)
	return time


## Where to stand to see to him: near, on the side he comes from, not in
## front of the man's rifle, and where there is room.
func _place_by(other: Fighter) -> Vector3:
	var him: Vector3 = other.node.position
	var way := (node.position - him) * Vector3(1, 0, 1)
	var from := atan2(way.x, way.z)
	var face := other.node.rotation.y
	var best := node.position
	var least := INF
	for i in 16:
		var a := from + TAU * i / 16.0
		var side := absf(sin(a - face))
		var p := him + Vector3(sin(a), 0, cos(a)) * (PATCH_FAR + 0.17 + 0.06 * side)
		p.y = view.ground_height(p.x, p.z)
		var cost := absf(angle_difference(from, a)) + 1.6 * maxf(0.0, cos(a - face) - 0.35)
		if cost >= least or not view.open_ground(p) or view.solid != null and view.solid.touches(p, 0.2):
			continue
		if view.solid != null and not view.solid.between(node.position + Vector3(0, 0.9, 0), p + Vector3(0, 0.9, 0)).is_empty():
			cost += 2.0
			if cost >= least:
				continue
		best = p
		least = cost
	return best


## A bacta patch, for his palm.
func _bacta() -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(0.075, 0.1, 0.014)
	m.mesh = box
	m.material_override = Models.glow(Color("7dffb0"), 0.7)
	m.visible = false
	view._fx.add_child(m)
	view.after(6.0, func(): if is_instance_valid(m): m.queue_free())
	return m


## Whatever his hands were at is over: his rifle back in them.
func _hands_back() -> void:
	if not is_instance_valid(rig):
		return
	var b: BodyLayer = rig.body
	b.hands.clear()
	b.lean_in = 0.0
	b.look_down = BodyLayer.LOOK_PITCH
	if clone:
		(rig as TrooperRig).puts_away(0.0)
	eyes_on = null
	held = false
	busy_hands = false
	settle()


const TEND_CLIP := "life/fixing"
const TEND_FAR := 0.52               # from his feet to the middle of the man on the ground

## Down on a knee over a man on the ground, both hands at work on him.
## `spot`: where to kneel. Returns how long until he is at it, or -1.0.
func tend(at: Vector3, spot: Vector3, seconds: float) -> float:
	if done or not clone or not (rig as TrooperRig).has_clip(TEND_CLIP):
		return -1.0
	var yaw := atan2(at.x - spot.x, at.z - spot.z)
	spot.y = view.ground_height(spot.x, spot.z)
	var gap := Vector2(spot.x - node.position.x, spot.z - node.position.z).length()
	var lead := _shift(spot, yaw, 0.3 + gap * 0.35, false)
	stance = {"kind": OPEN, "dir": Vector2i.ZERO, "side": 0, "pos": spot, "yaw": yaw, "wall": false}
	held = true
	var me := rig as TrooperRig
	rig.body.look_down = 60.0
	eyes_on = at
	var pace := 1.25
	var down := 1.1 / pace
	var tw := view._tw()
	tw.tween_interval(lead)
	tw.tween_callback(func(): if not done: me.gesture(TEND_CLIP, 0.22, pace, 0.1, 1.2 + seconds * pace + 0.3))
	tw.tween_method(func(k: float): me.puts_away(k), 0.0, 1.0, 0.35)
	tw.tween_interval(maxf(0.0, down + seconds - 0.35))
	tw.tween_callback(func(): if not done: me.gesture(TEND_CLIP, 0.25, 1.15, 5.05, 6.1))
	tw.tween_interval(0.55)
	tw.tween_method(func(k: float): me.puts_away(k), 1.0, 0.0, 0.35)
	tw.tween_callback(_hands_back)
	return lead + down


## He looks at something for a while and nowhere else.
func mind(at: Vector3, seconds: float, down := 48.0) -> void:
	if done or not moves or eyes_on != null:
		return
	eyes_on = at
	rig.body.look_down = down
	view.after(seconds, func():
		if is_instance_valid(rig) and eyes_on is Vector3 and at.is_equal_approx(eyes_on):
			eyes_on = null
			rig.body.look_down = BodyLayer.LOOK_PITCH)


## His free arm out at something: a droid he marks, or a man he sends on
## (`wave`). Returns how long it takes.
func point(at: Vector3, wave := false) -> float:
	if done or not clone:
		return 0.4
	var way := at - node.position
	var lead := 0.0
	if absf(angle_difference(_yaw, atan2(way.x, way.z))) > 0.7 or stance.kind == HIGH:
		lead = _shift(node.position, atan2(way.x, way.z), 0.28, false)
		stance = {"kind": OPEN, "dir": Vector2i.ZERO, "side": 0, "pos": node.position, "yaw": atan2(way.x, way.z), "wall": false}
	held = true
	(rig as TrooperRig).points = _made().get("two", false)
	var b: BodyLayer = rig.body
	var tw := view._tw()
	tw.tween_interval(lead)
	tw.tween_method(func(t: float):
		# Up, held, and down again; a wave swings it forward twice.
		var w := smoothstep(0.0, 0.25, t) * (1.0 - smoothstep(0.75, 1.0, t))
		var sh := (rig as TrooperRig).bone_pos("l_upper")
		var dir := (at - sh).normalized()
		if wave:
			dir = (dir + Vector3(0, 0.55 + 0.5 * sin(t * TAU * 2.0), 0)).normalized()
		b.hands["l"] = [sh + dir * 0.52, w, 0.0]
		(rig as TrooperRig).one_hand = Vector3(-0.1, -0.55, 0.8)
		(rig as TrooperRig).one_hand_w = w, 0.0, 1.0, 0.95)
	tw.tween_callback(func():
		b.hands.erase("l")
		(rig as TrooperRig).points = false
		(rig as TrooperRig).one_hand_w = 0.0
		held = false
		settle())
	return lead + 0.8


# ================================================================ the free clips

## He is hit and stays up: it goes through him with the rifle still in both
## hands. False if there is no clip for how he is standing just now.
func take() -> bool:
	if not free or done or held or (not _job.is_empty() and _job.do == "run"):
		return false
	var c := ""
	if not target.is_empty():
		c = "rescue/hit_chest_aim"
	elif stance.kind == LOW and not hunkered:
		c = "rescue/hit_low"
	elif stance.kind == OPEN:
		c = ["rescue/hit_chest", "rescue/hit_head"].pick_random()
	return c != "" and (rig as TrooperRig).gesture(c, 0.07)


const RELOAD_EVERY := 3

## He has fired. Every third time he changes his power pack, once he is back
## behind his cover and nobody wants anything else of him.
func fired() -> void:
	if done or not clone or not free and not (rig as TrooperRig).sidearm:
		return
	_shots += 1
	if _shots < RELOAD_EVERY:
		return
	view.after(0.75, func():
		if done or held or waits or not target.is_empty() or not _job.is_empty() or watch_dir != null or (rig as TrooperRig).is_gesturing():
			return
		var me := rig as TrooperRig
		if me.hold != null and not Guns.LIST[me.gun].get("rifle", false):
			# (Pistols are tipped up and shaken out, a Z-6 is run up and looked over.)
			_shots = 0
			me.hold.show("reload", 1.0)
			view.after(0.4, func(): Sfx.play_at("gun_reload", node, 0.0, 0.03, 1.25 if Guns.LIST[me.gun].get("small", false) else 0.8))
			return
		# (with his back to the wall he stays that way)
		var c := "rescue/reload_low" if stance.kind == LOW else (ClipMix.clip(me._player, _clip, "rescue/reload") if stance.kind == HIGH else "rescue/reload")
		if (rig as TrooperRig).gesture(c, 0.25, 1.15):
			_shots = 0
			view.after(0.55, func(): Sfx.play_at("gun_reload", node, 0.0, 0.03)))


const COOK := "res://assets/anims/droid_cook.res"      # (a B1's clips with empty hands: its head and back are good for any of them)

## Something small while nothing else is going on (Lull): he looks his rifle
## over, a hand to his comlink, a pistol round his finger. A droid nods, shakes
## its head or has a word with the next one. False if there is nothing for him.
func pass_time(rng: RandomNumberGenerator) -> bool:
	if not idle() or not moves or small != "":
		return false
	if not clone:
		return _droid_time(rng)
	var me := rig as TrooperRig
	if me.is_gesturing() or not me.armed or me._tube_out() or me.hurt and stance.kind == OPEN:
		return false
	if me.hold != null:
		var long := rng.randf_range(1.2, 2.0)
		if _made().get("two", false) and stance.kind != LOW and rng.randf() < 0.5:
			me.hold.twirl(1)
			return true
		me.hold.show("reload", long)
		if gaze != null:
			gaze.duck(long)
		return true
	if me.sidearm:
		return false
	var up := "shuttle/check_rifle" if rng.randf() < 0.68 else "shuttle/comm_press"
	var c := up if stance.kind == OPEN and _clip == "idle" else ClipMix.clip(me._player, _clip, up)
	if c == "" or not me.gesture(c, 0.5, rng.randf_range(0.9, 1.05)):
		return false
	if gaze != null:
		gaze.rest(me._gesture_left + 0.1)
	if up == "shuttle/check_rifle":
		view.after(1.6, func():
			if not done and me.is_gesturing() and view.shows(u):
				Sfx.play_at("gun_reload", node, -9.0, 0.05, 1.12))
	return true


func _droid_time(rng: RandomNumberGenerator) -> bool:
	if rig is DroidekaRig or not rig._player.has_animation(_clip) or _hand_busy():
		return false
	var lib: AnimationLibrary = DroidRig._lib(COOK)
	if lib == null:
		return false
	var what: String = ["nod", "shake", "look", "sigh"][rng.randi() % 4]
	var a := lib.get_animation(what)
	small = ClipMix.clip(rig._player, _clip, a, ClipMix.HEAD)
	if small == "":
		return false
	_small_over = _clip
	_small_left = minf(a.length - 0.4, 4.2)
	if gaze != null:
		if what in ["nod", "shake"]:
			var to := gaze.mate()              # (it says something to the next one)
			if not to.is_empty() and rng.randf() < 0.6:
				view.grunt(u, "chat", -8.0, 0.2)
				if rng.randf() < 0.6:
					view.grunt(to, "chat", -8.0, 1.6)
			return true
		gaze.rest(_small_left)
	return true


func _hand_busy() -> bool:
	return rig is RadioRig and (rig as RadioRig).calling or int(u.get("stunned", 0)) > 0


const KICK_AT := 0.8                 # when his boot lands, in seconds of the clip
const KICK_SPEED := 1.3

## He puts his boot to a door. Returns when it lands, or -1.0 if he can't.
func kick(at: Vector3) -> float:
	if not free or done or not (rig as TrooperRig).has_clip("rescue/kick_door"):
		return -1.0
	var way := (at - node.position) * Vector3(1, 0, 1)
	var yaw := atan2(way.x, way.z)
	var gap := way.length() - 0.95
	var spot := node.position + way.normalized() * gap
	spot.y = view.ground_height(spot.x, spot.z)
	var lead := _shift(spot, yaw, 0.3 + absf(gap) * 0.35, false)
	stance = {"kind": OPEN, "dir": Vector2i.ZERO, "side": 0, "pos": spot, "yaw": yaw, "wall": false}
	held = true
	view.after(lead, func(): (rig as TrooperRig).gesture("rescue/kick_door", 0.14, KICK_SPEED))
	view.after(lead + 1.8 / KICK_SPEED, func():
		held = false
		settle())
	return lead + KICK_AT / KICK_SPEED


## One clip from start to end where he stands, and nothing cuts it short.
func perform(clip: String, speed := 1.0) -> float:
	if not free or done or not (rig as TrooperRig).gesture(clip, 0.1, speed):
		return 0.0
	held = true
	var time: float = (rig as TrooperRig)._player.current_animation_length / speed - 0.3
	view.after(time, func():
		held = false
		settle())
	return time


const UP_SPEED := 1.6

## A blast throws him on his back, and he picks himself up again. Returns how
## long that takes (0 = he only rocks).
func knock(push: Vector3) -> float:
	if not free or done or held or not (rig as TrooperRig).has_clip("rescue/knocked_back"):
		return 0.0
	var way := (push * Vector3(1, 0, 1)).normalized()
	if way == Vector3.ZERO:
		return 0.0
	var from := node.position
	var to := from
	for i in 6:
		var p := to + way * 0.25
		if not view.open_ground(p):
			break
		to = p
	to = view.step_to(from, to)
	held = true
	waits = false
	flat = true
	target = {}
	view.after(0.4, func(): Sfx.play_at("body_fall", node, -3.0))
	_job = {}
	var yaw0 := _yaw
	var yaw1 := atan2(-way.x, -way.z)     # (he goes over backwards, away from it)
	if view.trenches() != null:
		var lies := view.room_to_lie(["rescue/knocked_back"], to, yaw1)
		to = lies[1]
		yaw1 = lies[2]
	stance = {"kind": OPEN, "dir": Vector2i.ZERO, "side": 0, "pos": to, "yaw": yaw1, "wall": false}
	_plan = to
	var r := rig as TrooperRig
	r.gesture("rescue/knocked_back", 0.05, 1.0, 0.0, 0.63)
	var tw := view._tw()
	tw.tween_method(func(k: float):
		if not flat or done:
			return
		var p := from.lerp(to, k)
		node.position = Vector3(p.x, view.footing(p.x, p.z), p.z)
		_yaw = lerp_angle(yaw0, yaw1, minf(1.0, k * 2.5))
		node.rotation.y = _yaw, 0.0, 1.0, 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	view.after(0.6, func():
		if flat and not done:
			_soil(Vector4(0.1, 0.1, 0.35, 0.35))
			_rise("rescue/up_from_back", 0.05))
	return 0.6 + (4.3 - 0.35) / UP_SPEED


## A blast that doesn't throw him (a man with a pistol, a droid): on his feet he
## takes it like a hit, else it rocks him back and he ducks.
func shaken(push: Vector3) -> void:
	if done or flat:
		return
	var way := push.normalized()
	if clone and not held and not take() and stance.kind == OPEN and _job.is_empty():
		var l := node.global_transform.basis.inverse() * way
		(rig as TrooperRig).gesture("melee/react_gut" if absf(l.x) < absf(l.z) * 0.8 else ("melee/react_left" if l.x < 0.0 else "melee/react_right"), 0.07)
		rock(way, 2.4)
		return
	rock(way, 2.4 if b2 else 5.0)
	if moves and rig.body != null and not b2:
		rig.body.ducks = 0.75


## Turn to face that way for a while (a terminal, a man he patches up).
func face(yaw: float) -> void:
	stance.yaw = yaw


## On overwatch: down over his rifle, covering that way (radians on the grid;
## null = he's off it).
func watch(dir) -> void:
	watch_dir = dir
	if rig is SharpRig:
		(rig as SharpRig).watch(deg_to_rad(float(Abilities.CONE_SHARP[0])) if dir != null else 0.0)
	if dir != null and clone and _made().get("across", false) and not _made().has("reach") and Guns.stance_of(_clip) == "low":
		_till_up = _gets_up()      # (with a Z-6 he stays down there)
	if dir != null and clone and _made().get("two", false) and stance.kind == LOW and _up() > 0.4 and not _ups:
		_ups = true
		view.after(0.3, func():
			_ups = false
			if not done:
				settle())
		return
	settle()


## How fast he goes now, and which way (metres a second).
func going() -> Vector3:
	if _job.is_empty() or _job.do != "run":
		return _carry
	return Vector3(sin(_yaw), 0.0, cos(_yaw)) * _pace(_job, float(_job.s))


## Somebody else has put him where he stands now: he starts from there.
func place() -> void:
	_let_go(0.0)
	_job = {}
	_carry = Vector3.ZERO
	_in_stride = 0.0
	_wheeling = false
	_curled = false
	_yaw = node.rotation.y
	_plan = node.position
	stance = {"kind": OPEN, "dir": Vector2i.ZERO, "side": 0, "pos": node.position, "yaw": _yaw, "wall": false}


## A droid with a launcher for an arm stands up to it and stays turned to `to`
## (its rig brings the tube up). Returns how long it takes to come round.
func braces(to: Vector3) -> float:
	if done or not moves:
		return 0.0
	held = true
	target = {}
	watch_dir = null
	eyes_on = to + Vector3(0, 0.6, 0)
	var here := view.fit(view.cell_pos(u.cell), view.cell_pos(u.cell))
	var yaw := atan2(to.x - here.x, to.z - here.z)
	stance = {"kind": OPEN, "dir": Vector2i.ZERO, "side": 0, "pos": here, "yaw": yaw, "wall": false}
	_plan = here
	var way := Vector2(here.x - node.position.x, here.z - node.position.z).length()
	return _shift(here, yaw, _step_time(way, angle_difference(_yaw, yaw), 0.45, 2.0) + absf(angle_difference(_yaw, yaw)) * 0.25, true)


## ... and is itself again.
func unbraced(wait: float) -> void:
	eyes_on = null
	view.after(wait, func():
		if not done:
			held = false
			settle())


## Nobody is looking: he is simply on that tile now.
func put(c: Vector2i) -> void:
	if done:
		return
	var at := view.cell_pos(c)
	node.position = Vector3(at.x, view.footing(at.x, at.z), at.z)
	place()


## The gunship has set him down: into cover, not all at the same moment.
func landed() -> void:
	place()                 # (nothing he was told while he was still aboard)
	if not moves:
		return
	_dress(0.25)
	view.after(randf_range(0.05, 0.5), settle)


func fall() -> void:
	_let_go(0.0)
	if charging != null:
		charging.reset()
		charging = null
	done = true
	held = false
	waits = false
	target = {}
	tube_at = null
	_job = {}
	if moves and rig.body != null:
		rig.body.aim_at = null
		rig.body.look_at = null


## Put him in his place at once (the battle begins, or the landing is over).
func snap() -> void:
	if done:
		return
	_job = {}
	stance = plan_stance(u.cell)
	node.position = stance.pos
	_yaw = stance.yaw
	node.rotation.y = _yaw
	_plan = stance.pos
	_dress(0.0)


func busy() -> bool:
	return not _job.is_empty()


## How long until he is where he was last sent (0: he is there).
func arrives_in() -> float:
	if _planned.is_empty() or done:
		return 0.0
	if not _planned.has("t"):          # (he hasn't set off yet)
		return float(_planned.time)
	return maxf(0.0, float(_planned.time) - float(_planned.t)) if is_same(_job, _planned) else 0.0


# ================================================================ moving

func _begin(job: Dictionary) -> void:
	if done or not is_instance_valid(node):
		job.erase("lane")
		return
	if clone:
		(rig as TrooperRig).end_gesture()
	target = {}
	flat = false
	if clone and (rig as TrooperRig).hold != null:
		(rig as TrooperRig).hold.clear = 0.0
	# (sent off with his last step still to finish: he goes from where he is, he
	# doesn't hop to where that would have taken him)
	var still: Vector3 = node.position - (job.curve as Curve3D).sample_baked(0.0)
	still.y = 0.0
	job.still = still if (clone and not _job.is_empty() and _job.do == "shift" or _carry != Vector3.ZERO or job.has("flying")) and still.length() < 1.6 else Vector3.ZERO
	_carry = Vector3.ZERO
	_job = job
	_job.t = 0.0
	_curled = false
	if job.ball:
		if float(job.curl) > 0.0:
			(rig as DroidekaRig).spin = -1.0
		elif not job.seen:
			(rig as DroidekaRig).be_rolled()


## A few steps to a place, turning on the way. Returns how long it takes.
func _shift(to: Vector3, yaw: float, time: float, aiming: bool) -> float:
	var from := node.position
	var way := Vector2(to.x - from.x, to.z - from.z).length()
	if way < 0.05 and absf(angle_difference(_yaw, yaw)) < 0.06:
		_job = {}
		_yaw = yaw
		return 0.0
	_job = {"do": "shift", "from": from, "to": to, "yaw0": _yaw, "yaw1": yaw, "t": 0.0, "time": time, "way": way, "aiming": aiming}
	return time


func _process(delta: float) -> void:
	if done or not is_instance_valid(node) or not is_instance_valid(rig):
		return
	if clone and view.landing() and not view.rising():
		if _clip != "":             # the gunship has him until he is down
			_clip = ""
			rig.drive("")
			rig.body.look_at = null
			rig.body.aim_at = null
		return
	if small != "":
		_small_left -= delta
		if _small_left <= 0.0:
			small = ""
	if charging != null and (_in_stride <= 0.0 if _job.is_empty() else _job.do != "run"):
		charging.stop()
		charging = null
	if not _job.is_empty():
		if _job.do == "run":
			_run(delta)
		elif _job.do == "boot":
			_booting(delta)
		elif _job.do == "reel":
			_reeling(delta)
		else:
			_shifting(delta)
	else:
		if _curled:
			_wheel_t += delta
			if _wheel_t > 4.0:         # (something has stopped it)
				_wheeling = false
				_curled = false
		_in_stride -= delta
		if _carry.length() > 0.2:
			node.position += _carry * delta
			node.position.y = view.footing(node.position.x, node.position.z)
			if _in_stride <= 0.0:
				_carry *= exp(-11.0 * delta)
		if _in_stride <= 0.0:
			_dress(0.24)
			if not _curled:
				_face(delta)
		if boots:
			if absf(angle_difference(_yaw, _yaw_to)) > 0.03:
				_stand_at(node.position, _yaw_to)
			else:
				rig.body.stand_at = null
	if clone and _made().get("across", false):
		# (a rifle comes down when he does, not before)
		_till_down = 0.24 if not _made().has("reach") and (_over_it() or _lowers_it()) else _till_down - delta
		_till_up -= delta
		(rig as TrooperRig).muzzle_up = (_past_an_edge() or maxf(_till_down, _till_up) > 0.0 and stance.kind == LOW and target.is_empty()) and (rig as TrooperRig).hold.clear == 0.0
		(rig as TrooperRig).muzzle_high = target.is_empty()
	if _dug != null:
		_keep_ring(delta)
	_eyes()


## Down in a trench his ring lies whole under him, clear of the boards. Where it
## would run into a fire step it hangs level with the top of that, round his shins.
const IN_FRONT := Trenches.CELL * 0.5 - TrenchView.BOARDS
const RING := 0.45                  # metres from the middle of it to a little past its outer edge, down there
func _keep_ring(delta: float) -> void:
	var off := Vector2.ZERO
	var up := 0.0
	var c := _dug.tile(node.position.x, node.position.z)
	if _dug.has(c):
		var at := Vector2(node.position.x, node.position.z) - _dug.mid(c)
		var room := view.trench_room(c)
		for i in 2:
			var lo := RING - maxf(room[i * 2], IN_FRONT)
			var hi := maxf(room[i * 2 + 1], IN_FRONT) - RING
			var to := (lo + hi) * 0.5 if lo > hi else clampf(at[i], lo, hi)
			off[i] = to - at[i]
			if maxf(RING - to - room[i * 2], RING + to - room[i * 2 + 1]) > 0.02:
				up = TrenchView.STEP.y
	_ring_off = _ring_off.move_toward(off, delta * 1.5)
	var by := _ring_off.rotated(node.rotation.y)
	_ring.over = move_toward(_ring.over, up, delta * 1.5)
	_ring.position = Vector3(by.x, 0.05 + _ring.over, by.y)


## Is he getting down behind something, or up from there? A barrel a metre
## long goes up and over it, not through it (the DC-15A). A Z-6 takes longer to
## heave up, and swings over it until he has turned.
func _past_an_edge() -> bool:
	var heavy := _made().has("reach")
	if _job.is_empty():
		return stance.kind == LOW and target.is_empty() and (heavy and absf(_yaw_v) > 0.4 or _over_it())
	if _job.do == "run":
		var left := float(_job.len) - float(_job.s)
		return stance.kind == LOW and float(_job.t) < 0.3 + float(_job.curl) or _job.stance.kind == LOW and not _job.going_on and left < (2.6 if heavy else 2.2) and left > 0.0
	if target.is_empty():
		return stance.kind == LOW and (float(_job.t) < 0.3 or _over_it())
	return stance.kind == LOW and float(_job.t) < float(_job.time) * (0.7 if heavy else 0.55)


## Has a long gun still to swing round over the edge of what he is behind? He is
## on his feet as long as that takes, and only gets down once it lies along it
## (on his knees, most of a Z-6 went through the crate).
func _over_it() -> bool:
	return clone and _made().get("across", false) and stance.kind == LOW and target.is_empty() and absf(angle_difference(_yaw, float(stance.yaw))) > 0.2


## Two pistols are still out over the edge of what he is behind, one in each
## fist: in with them first, and round, then down (they went through the rock
## on his way down).
func _brings_them_in() -> bool:
	return clone and _made().get("two", false) and stance.kind == LOW and target.is_empty() and watch_dir == null and (_up() > 0.3 or not _job.is_empty() and _job.do == "shift" and absf(angle_difference(_yaw, float(stance.yaw))) > 0.5)


## Has he still to lower a rifle that he watched over the edge with? (He gets
## down after it: his knees are quicker, and it went through the crate.)
func _lowers_it() -> bool:
	return clone and _made().get("across", false) and not _made().has("reach") and stance.kind == LOW and target.is_empty() and watch_dir == null and _job.is_empty() and _up() > 0.35


func _run(delta: float) -> void:
	var j := _job
	var pace := _pace(j, float(j.s))
	j.t = float(j.t) + delta
	var lane: TrenchRun = j.get("lane")
	var over := lane.climb(j.t) if lane != null else {}
	if lane != null:
		j.s = lane.at(j.t)
	elif float(j.t) >= float(j.curl):       # (a droideka curls up first, where it stands)
		j.s = minf(float(j.len), float(j.s) + pace * delta)
	if j.ball and float(j.s) > 0.0:
		(rig as DroidekaRig).spin = lerpf(j.from_turn, j.to_turn, float(j.s) / maxf(0.01, float(j.len)))
	var curve: Curve3D = j.curve
	var at := curve.sample_baked(float(j.s), true)
	at += (j.get("still", Vector3.ZERO) as Vector3) * (1.0 - smoothstep(0.0, minf(1.6, float(j.len)), float(j.s)))
	if over.is_empty():
		_steps(at)
	elif lane.lands(over, delta):
		_lands(at, not over.up)
	var left := float(j.len) - float(j.s)
	var ahead := curve.sample_baked(minf(float(j.len), float(j.s) + 0.45), true) - at
	node.position = Vector3(at.x, view.footing(at.x, at.z) if over.is_empty() else lane.height(over), at.z)
	var st: Dictionary = j.stance
	var turns := 1.1 if view.prism != null else 0.95        # (how far off a wall he turns his back to it)
	if not over.is_empty():
		_swing_to(atan2(ahead.x, ahead.z), 14.0, 9.0, delta)
	elif left < (turns if j.wall else ((1.25 if _made().has("reach") else 0.85) if st.kind == LOW and clone and _made().get("across", false) else 0.5)) and not j.going_on:
		if clone and not j.wall:
			_swing_to(float(st.yaw), 8.0, 5.5, delta)
		else:
			_yaw = lerp_angle(_yaw, float(st.yaw), 1.0 - exp(-9.0 * delta))
	elif Vector2(ahead.x, ahead.z).length() > 0.05:
		if clone and _made().get("across", false) and stance.kind == LOW and float(j.t) < float(j.curl) + 0.8:
			_swing_to(atan2(ahead.x, ahead.z) if float(j.t) > float(j.curl) * (0.7 if _made().has("reach") else 1.0) else _yaw, 9.0, 5.0 if _made().has("reach") else 6.5, delta)
		elif clone:
			_swing_to(atan2(ahead.x, ahead.z), 14.0, 9.0, delta)
		else:
			# (a droid gets into its turn too: off a stand it was a third of the way round in one frame)
			if j.ball:
				_yaw = lerp_angle(_yaw, atan2(ahead.x, ahead.z), 1.0 - exp(-13.0 * delta))
			else:
				_swing_to(atan2(ahead.x, ahead.z), 13.0, 7.5, delta)
	node.rotation.y = _yaw
	if j.has("foe") or charging != null:
		ChargeRun.goes(self, j, left)
	if lane != null:
		_hands_off(lane, float(j.t))
	if not over.is_empty():
		_play_at(over.clip, float(over.now), 0.0, 0.14)
	elif j.wall and left < turns:
		# Round and back against it, still carrying his run into the wall.
		var side := "_l" if int(st.side) > 0 else ""
		if view.prism != null:
			# (as far into it as he still has to go, so that its steps come down where they stay)
			j.turned = true
			_play_at("fight/to_wall" + side, _to_wall(left), 1.7, 0.14)
			_stand_at(st.pos, float(st.yaw))
		elif not j.get("turned", false):
			j.turned = true
			_play("fight/to_wall" + side, 1.7, 0.14)
			(rig as TrooperRig)._player.seek(0.25)
	elif clone and not j.going_on and left < SETTLE * clampf(float(j.top) / 5.0, 0.45, 1.0) and float(j.s) > 0.3:
		# His last steps are into the way he'll stand there: the foot in front
		# comes down for good, and the other one up to it.
		var was := stance
		stance = st
		_dress(0.34 if st.kind == LOW else 0.26)
		stance = was
		_stand_at(st.pos, float(st.yaw))
	elif clone and float(j.t) < float(j.curl):
		_play("idle", 1.0, 0.35 if _made().has("reach") else 0.25)
	elif lane != null:
		_legs(j, lane, pace)
	else:
		_play(j.clip, clampf(pace / (float(NATURAL.get(j.clip, 5.0)) * _hips), 0.55, 1.7), 0.2 if clone else 0.16)
	if float(j.s) >= float(j.len) - 0.001 or float(j.t) > float(j.time) + 0.4:
		node.position = st.pos
		stance = st
		_job = {}
		_curled = j.ball and j.going_on
		_wheel_t = 0.0
		if j.get("rush", false):
			# (The next stretch comes now, or he has been hit: he runs out his way.)
			_in_stride = 0.05
			_carry = Vector3(sin(_yaw), 0.0, cos(_yaw)) * pace
			return
		if not (j.get("leans", {}) as Dictionary).is_empty():
			stance = j.leans
			_shift(stance.pos, float(stance.yaw), LEANS, false)
			_stand_at(stance.pos, float(stance.yaw))
			return
		_dress(0.3 if j.wall else 0.2)
		if boots and not j.wall:
			_stand_at(node.position, _yaw if j.going_on else float(st.yaw))


## How many seconds into the clip that turns his back to a wall he is, that far
## from where he'll stand.
func _to_wall(left: float) -> float:
	for i in range(1, TO_WALL.size()):
		var a: Vector2 = TO_WALL[i - 1]
		var b: Vector2 = TO_WALL[i]
		if left >= b.x:
			return remap(minf(left, a.x), a.x, b.x, a.y, b.y)
	return TO_WALL[-1].y


## On his way to a lip or through mud: with the wading clip where it is deep, and
## in step for the climb that comes, so that it is the right boot he goes off.
func _legs(j: Dictionary, lane: TrenchRun, pace: float) -> void:
	var s := float(j.s)
	var wade := wade_clip()
	if wade != null and lane.in_mud(s) and not j.ball:
		_play(_wade, clampf(pace / float(wade.get_meta("speed")), 0.6, 1.5), 0.22)
		return
	var clip: String = j.clip
	var long: float = float(NATURAL.get(clip, 5.0)) * _hips          # metres to a second of the clip
	var next := lane.next(s)
	if _clip != clip and clip in ["run_forward", "walk_forward", "sprint_forward"] and not j.ball:
		var a: Animation = rig._player.get_animation(clip)
		var had := lane.before(s)
		var at := 0.0
		j.gear = 1.0
		if not next.is_empty():
			at = float(next.starts) * a.length - (float(next.s0) - s) / long
		if not had.is_empty() and s - float(had.s1) < 0.4:
			at = float(had.ends) * a.length
			if not next.is_empty():
				# (one stride from the last lip to the next: a little longer or shorter)
				var gone := (float(next.s0) - s) / long / a.length
				var want := fposmod(float(next.starts) - float(had.ends), 1.0)
				want += maxf(0.0, roundf(gone - want))
				j.gear = clampf(want / maxf(0.05, gone), 0.8, 1.3)
		_play_at(clip, fposmod(at, a.length), pace / long, 0.14 if not had.is_empty() else 0.2)
		return
	_play(clip, clampf(pace / long * float(j.get("gear", 1.0)), 0.55, 1.7), 0.2 if clone else 0.16)


## The clip he wades with, or null: a man who limps has none, nor has a droideka.
var _wade := ""
func wade_clip() -> Animation:
	if _wade == "":
		_wade = "none"
		if moves and TrenchRun.clips(rig):
			_wade = "trench/wade_run"
			if clone and (rig as TrooperRig).sidearm:
				_wade = ClipMix.clip((rig as TrooperRig)._player, _wade, "pistol/run")
			if _wade.begins_with("mix/"):
				rig._player.get_animation(_wade).set_meta("speed", rig._player.get_animation("trench/wade_run").get_meta("speed"))
	return rig._player.get_animation(_wade) if _wade != "none" and not (clone and (rig as TrooperRig).hurt) else null


## Over a lip he has his rifle in his right hand alone, muzzle up: it is up
## there before he is at the wall.
const MUZZLE_UP := Vector3(0.10, 0.62, 0.78)
const LETS_GO := 0.16
var _off := 0.0                     # how far his left hand is off it
func _hands_off(lane: TrenchRun, t: float) -> void:
	var e := lane.climb(t, LETS_GO)
	_let_go(0.0 if e.is_empty() or not e.up else maxf(lane.hand(e), TrooperRig.ease(1.0 - float(e.wait) / LETS_GO) * float(float(e.now) < float(e.long) * 0.4)))


func _let_go(w: float) -> void:
	if w == _off:
		return
	_off = w
	if clone:
		(rig as TrooperRig).one_hand = MUZZLE_UP
		(rig as TrooperRig).one_hand_w = w
	elif rig is DroidRig:
		(rig as DroidRig).free_hand = w


## His feet as he goes: a step every so many metres, longer ones the faster he is.
const STRIDE := {"clone": 1.45, "b1": 1.2, "b2": 1.0}
var _tread := 0.0
var _carry := Vector3.ZERO          # ... and how fast he still goes
var _in_stride := 0.0               # between two stretches of one run: seconds left before he comes to a stand

func _steps(to: Vector3) -> void:
	var gone := Vector2(to.x - node.position.x, to.z - node.position.z).length()
	if gone > 1.0 or rig is DroidekaRig and (rig as DroidekaRig).rolled():
		return                      # (put somewhere else; a wheel has a sound of its own)
	_tread += gone
	var kind := "clone" if clone else ("b2" if b2 or rig is DroidekaRig else "b1")
	var fast := gone / maxf(get_process_delta_time(), 0.001)
	if _tread < float(STRIDE[kind]) * (1.0 if fast > 3.2 else 0.62):
		return
	_tread = 0.0
	if not node.is_visible_in_tree():
		return
	var name: String = {"clone": "step_ground", "b1": "step_b1", "b2": "step_b2"}[kind]
	if clone and not view._deck.is_empty() and Sfx.stream("step_crew") != null:
		name = "step_crew"
	var soft := TrenchView.soft(view.trenches(), to.x, to.z) if view.trenches() != null else 0.0
	if soft > 0.4:
		# (There is no sound of a boot in mud: a slow heavy one with a little water in it.)
		Sfx.play_at(name, node, -2.0, 0.08, 0.76)
		Sfx.play_at("water_splash", node, -19.0, 0.18, 1.75)
		_spatter(Vector3(to.x, view.footing(to.x, to.z), to.z), 0.32)
		return
	Sfx.play_at(name, node, 0.0 if fast > 3.2 else -5.0, 0.06)


const MUD := Color("2b2017")

## Mud flies up where he puts his boot down, and some of it stays on him.
func _spatter(at: Vector3, power: float) -> void:
	view.fx.dirt(at + Vector3(randf_range(-0.12, 0.12), 0.05, randf_range(-0.12, 0.12)), 5, power, MUD)
	_soil(Vector4(0.05, 0.015, 0.03, 0.008))


## (legs, knees, splashes, arms)
func _soil(how: Vector4) -> void:
	TrooperMud.add(rig, how)


## Both his boots on the ground again after a lip: heavily down in the trench,
## a step up on top.
func _lands(at: Vector3, down: bool) -> void:
	_tread = 0.0
	if not node.is_visible_in_tree():
		return
	if not clone:
		Sfx.play_at("step_b2" if b2 else "step_b1", node, 3.0 if down else 0.0, 0.05, 0.82 if down else 0.95)
	else:
		Sfx.play_at("boots_land" if down else "step_ground", node, -5.0 if down else 0.0, 0.06)
	var dug := view.trenches()
	if down and dug.mud.has(dug.tile(at.x, at.z)):
		Sfx.play_at("water_splash", node, -12.0, 0.1, 1.4)
		_spatter(Vector3(at.x, view.footing(at.x, at.z), at.z), 0.5)


func _shifting(delta: float) -> void:
	var j := _job
	var aiming: bool = j.aiming
	j.t = float(j.t) + delta
	var x := clampf(float(j.t) / float(j.time), 0.0, 1.0)
	var e := x * x * (3.0 - 2.0 * x)
	var at: Vector3 = (j.from as Vector3).lerp(j.to, e)
	_steps(at)
	node.position = Vector3(at.x, view.footing(at.x, at.z), at.z)
	var was := _yaw
	var late := 0.18 if clone and _made().get("across", false) and aiming and stance.kind == LOW else float(j.get("late", 0.0))       # (a long gun has to be up first, over the edge)
	if j.has("round") and not target.is_empty():
		# (Whom he aims at is on the run: he comes round to where he is by now.)
		var to := view.hit_place(target) - (j.to as Vector3)
		j.round = float(j.round) + angle_difference(float(j.yaw0) + float(j.round), atan2(to.x, to.z))
		j.yaw1 = float(j.yaw0) + float(j.round)
		_yaw = float(j.yaw0) + float(j.round) * TrooperRig.ease(x, late, 0.94 if clone else 0.8)
	else:
		_yaw = lerp_angle(float(j.yaw0), float(j.yaw1), TrooperRig.ease(x, late, 0.94 if clone else 0.8))
	_yaw_v = angle_difference(was, _yaw) / maxf(delta, 0.001)
	node.rotation.y = _yaw
	if clone and stance.kind == LOW and view.prism != null:
		# (his knee goes round past what he is behind)
		var it := Vector3(stance.dir.x, 0.0, stance.dir.y)
		node.position -= it * 0.22 * smoothstep(0.6, 1.0, Vector3(sin(_yaw), 0.0, cos(_yaw)).dot(it)) * smoothstep(0.0, 0.35, x) * (1.0 - smoothstep(0.75, 1.0, x))
	var go := (j.to as Vector3) - (j.from as Vector3)
	if boots:
		_stand_at(j.to, float(j.yaw1))
		if rig.body.boots != null:     # (the faster he has to go, the quicker his steps)
			rig.body.boots.past = 0.4
			rig.body.boots.haste = maxf(rig.body.boots.haste, clampf(float(j.way) / float(j.time), 1.0, 1.6))
	if float(j.way) > (OWN_STEPS if boots else 0.22) and x < (0.72 if clone else 0.86):
		var step := _step_clip(go, float(j.way) / float(j.time))
		_play(step, clampf(float(j.way) / float(j.time) / (float(NATURAL.get(step, 5.0)) * _hips), 0.55, 1.7) if rig is DroidekaRig else 1.0, 0.13)
	else:                          # (with a long gun he gets down when it's round, and up with it not all at once)
		_dress((0.28 if clone and stance.kind == LOW and _made().get("across", false) else 0.16) if aiming or not clone else EASES)
	if x >= 1.0:
		node.position = Vector3(j.to.x, view.footing(j.to.x, j.to.z), j.to.z)
		_job = {}
		_dress(0.16 if aiming or not clone else EASES)


# ================================================================ his boot

## A kick at one right in front of him. The clip was recorded on the spot: his
## hips stay where they are and the boot he stands on goes by under them. Here
## that boot stays on the ground and he goes over it, so he comes in with a step
## of his left, his weight goes over it, and his right goes through.
const BOOT := "melee/kick2"
const BOOT_FROM := 0.22           # where the clip is picked up (seconds into it)
const BOOT_PLANT := 0.4           # his left is down in front of him, his right about to leave the ground
const BOOT_LANDS := 0.7           # his right is home
const BOOT_BACK := 0.96           # ... and on its way down again: he puts it where he stands best
const BOOT_STEP := 0.36           # how long the step takes him (seconds)
const BOOT_PACE := 1.2            # from there on, against the clip
const BOOT_REACH := 1.1           # from his middle to the middle of the other when it lands (metres)
const BOOT_SIDE := 0.06           # his right boot comes in so far to the right of his middle
const BOOT_STRIDE := 0.4          # ... and at most how far (metres)
const BOOT_SPEED := 1.6           # how fast he goes as his left comes down (metres a second)
const BOOT_ENDS := 0.26           # both hands are on his rifle again, seconds after that


## {from, yaw, off: where he sets off from with his left, at: when, plant: where
## he is when it is down, in: when, lands, over: seconds from now}
func boot_plan(at: Dictionary) -> Dictionary:
	var to := view.v_of(at).position
	var go := (to - node.position) * Vector3(1, 0, 1)
	var yaw := atan2(go.x, go.z)
	var facing := Basis(Vector3.UP, yaw).scaled(node.scale)
	var plant := to - facing * (Vector3(-BOOT_SIDE, 0.0, BOOT_REACH) + _boot_way(BOOT_LANDS))
	plant.y = view.footing(plant.x, plant.z)
	var way := (plant - node.position) * Vector3(1, 0, 1)
	var off := plant - way.limit_length(BOOT_STRIDE)
	# (round to it first, up from behind his cover, and a step or two if he is further off)
	var round := absf(angle_difference(_yaw, yaw))
	var far := maxf(0.0, way.length() - BOOT_STRIDE)
	var time := 0.0
	if round > 0.5 or far > 0.06:
		time = 0.1 + maxf(round * 0.24, far * 1.0)
	if stance.kind != OPEN and target.is_empty():
		time = maxf(time, 0.25)
	var lands := time + BOOT_STEP + (BOOT_LANDS - BOOT_PLANT) / BOOT_PACE
	return {"from": node.position, "yaw": yaw, "off": off, "at": time, "plant": plant, "in": time + BOOT_STEP, "lands": lands,
		"over": lands + (BOOT_BACK - BOOT_LANDS) / BOOT_PACE + BOOT_ENDS}


## How far he has gone over the boot he stands on, so far into the clip (his own space).
func _boot_way(t: float) -> Vector3:
	if rig.body.boots == null:
		rig.body.boots = Boots.new(rig)
	return rig.body.boots.passes(BOOT, "l", BOOT_PLANT, t)


func boot(at: Dictionary) -> Dictionary:
	var p := boot_plan(at)
	held = true
	target = at
	_wheeling = false
	_curled = false
	stance = {"kind": OPEN, "dir": Vector2i.ZERO, "side": 0, "pos": p.plant, "yaw": p.yaw, "wall": false}
	_job = p.merged({"do": "boot", "yaw0": _yaw, "t": 0.0, "kicks": false})
	_plan = p.plant
	eyes_on = at
	return p


func boot_over() -> void:
	eyes_on = null
	held = false
	rig.body.kicking = false


func _booting(delta: float) -> void:
	var j := _job
	var me := rig as TrooperRig
	j.t = float(j.t) + delta
	var facing := Basis(Vector3.UP, float(j.yaw)).scaled(node.scale)
	var was := _yaw
	_yaw = lerp_angle(float(j.yaw0), float(j.yaw), TrooperRig.ease(float(j.t), 0.0, maxf(float(j.at) + 0.06, BOOT_STEP * 0.7)))
	_yaw_v = angle_difference(was, _yaw) / maxf(delta, 0.001)
	node.rotation.y = _yaw
	if not j.kicks and float(j.t) >= float(j.at):
		j.kicks = true
		me.gesture(BOOT, BOOT_STEP * 0.9, (BOOT_PLANT - BOOT_FROM) / BOOT_STEP, BOOT_FROM)
		me.body.kicking = true
	var at: Vector3
	if float(j.t) < float(j.at):
		at = _boot_comes(float(j.t))
		_stand_at(_boot_comes(minf(float(j.t) + 0.15, float(j.at))), float(j.yaw))      # (where he'll be as that boot comes down)
		_dress(0.16)
	elif float(j.t) < float(j.in):
		at = _boot_comes(float(j.t))
		_stand_at(j.plant, float(j.yaw))
		if me.plays(BOOT) and float(j.in) - float(j.t) > 0.001:
			me.pace((BOOT_PLANT - me.clip_time()) / (float(j.in) - float(j.t)))
	elif not j.has("rest"):
		me.body.stand_at = null
		var t := BOOT_BACK
		if me.plays(BOOT):
			me.pace(BOOT_PACE)
			t = me.clip_time()
		at = (j.plant as Vector3) + facing * _boot_way(minf(t, BOOT_BACK))
		if t >= BOOT_BACK:
			# (back off it, until his left is where he'd have it to fire)
			me.end_gesture()
			_dress(BOOT_ENDS)
			j.back = at
			j.back_v = facing * (_boot_way(BOOT_BACK) - _boot_way(BOOT_BACK - 0.05)) * (BOOT_PACE / 0.05)
			j.back_t = float(j.t)
			j.rest = (j.plant as Vector3) + facing * rig.body.boots.between("l", BOOT, BOOT_PLANT, _clip)
			_plan = j.rest
			stance.pos = j.rest
	else:
		var y := clampf((float(j.t) - float(j.back_t)) / BOOT_ENDS, 0.0, 1.0)
		at = _between(j.back, j.back_v, j.rest, Vector3.ZERO, y, BOOT_ENDS)
		if y >= 1.0:
			_job = {}
			boot_over()
	node.position = Vector3(at.x, view.footing(at.x, at.z), at.z)


## Where he is, so many seconds into it, until his left is down.
func _boot_comes(t: float) -> Vector3:
	var off: Vector3 = _job.off
	var lead: float = _job.at
	# (he comes by there on his way, if he had to come closer first)
	var by: Vector3 = (off - (_job.from as Vector3)) / (lead * 0.75) if lead > 0.0 else Vector3.ZERO
	if t < lead:
		return _between(_job.from, Vector3.ZERO, off, by, t / lead, lead)
	var step: Vector3 = (_job.plant as Vector3) - off
	return _between(off, by, _job.plant, step.normalized() * minf(BOOT_SPEED, 2.6 * step.length() / BOOT_STEP), (t - lead) / BOOT_STEP, BOOT_STEP)


## Somebody else's boot has sent him back to there: fast at first, his own feet
## after him.
func reel(to: Vector3, time: float) -> void:
	held = true
	stance = {"kind": OPEN, "dir": Vector2i.ZERO, "side": 0, "pos": to, "yaw": _yaw, "wall": false}
	_plan = to
	_job = {"do": "reel", "from": node.position, "to": to, "yaw1": _yaw, "t": 0.0, "time": time, "aiming": false}


func _reeling(delta: float) -> void:
	var j := _job
	j.t = float(j.t) + delta
	var left := 1.0 - minf(1.0, float(j.t) / float(j.time))
	var at := (j.to as Vector3).lerp(j.from, left * left)
	node.position = Vector3(at.x, view.footing(at.x, at.z), at.z)
	if boots:
		_stand_at(j.to, _yaw)
		if rig.body.boots != null:
			rig.body.boots.haste = 1.6
	_dress(0.2)
	if float(j.t) >= float(j.time) + 0.2:
		_job = {}


## From one place to another in `secs`, as fast as that at either end (metres a second).
static func _between(a: Vector3, va: Vector3, b: Vector3, vb: Vector3, x: float, secs: float) -> Vector3:
	var x2 := x * x
	var x3 := x2 * x
	return a + (b - a) * (3.0 * x2 - 2.0 * x3) + va * (secs * (x3 - 2.0 * x2 + x)) + vb * (secs * (x3 - x2))


const EASES := 0.45               # seconds from his sights into the way he stands about

## As far as he goes with steps of his own (Boots), metres: further than that
## a clip walks him.
const OWN_STEPS := 1.25

## Where he'll be standing when he is done: his boots go there.
func _stand_at(to: Vector3, yaw: float) -> void:
	var there := Transform3D(Basis(Vector3.UP, yaw).scaled(node.scale), Vector3(to.x, view.footing(to.x, to.z), to.z))
	rig.body.stand_at = (node.get_parent() as Node3D).global_transform * there * node.global_transform.affine_inverse() * rig.global_transform


## The clip for stepping that way while he faces where he does.
func _step_clip(go: Vector3, pace: float) -> String:
	var l := node.global_transform.basis.orthonormalized().inverse() * go
	var way := "forward" if l.z > absf(l.x) else ("backward" if -l.z > absf(l.x) else ("left" if l.x > 0.0 else "right"))
	if clone and (rig as TrooperRig).sidearm:
		return {"forward": "pistol/walk", "backward": "pistol/walk_back"}.get(way, "pistol/strafe")
	var low: bool = clone and stance.kind == LOW and target.is_empty() and not _made().has("reach")
	var first := ("walk_crouching_" if low else ("run_" if pace > 1.5 and not rig is DroidekaRig else "walk_")) + way
	return _bare(first if rig.has_clip(first) else "walk_forward")


## How he runs: with a rifle, turned to his right for it; with a pistol in each
## hand his shoulders are square, and they go with his legs as if he had none.
func _runs() -> String:
	return "act/run" if clone and _made().get("two", false) and (rig as TrooperRig).has_clip("act/run") else "run_forward"


## The same clip for a man with empty hands.
func _bare(clip: String) -> String:
	if not clone or (rig as TrooperRig).armed:
		return clip
	var c := String(BARE_FOR.get(clip, clip))
	return c if (rig as TrooperRig).has_clip(c) else clip


## Standing still he turns towards where he should face, not all at once.
func _face(delta: float) -> void:
	var want := float(stance.yaw)
	if not target.is_empty():
		var to := view.hit_place(target) - node.position
		if Vector2(to.x, to.z).length() > 0.2:
			want = atan2(to.x, to.z)
	if clone or not rig is DroidekaRig:
		_swing_to(want, 7.5 if clone else 8.0, 4.6 if clone else 5.2, delta)
		return
	var d := angle_difference(_yaw, want)
	if absf(d) > 0.002:
		_yaw += d * (1.0 - exp(-8.0 * delta))
		node.rotation.y = _yaw


## Round to face `want`, with the weight he has: he sets off into the turn,
## slows down out of it and doesn't swing past. `most`: radians a second.
func _swing_to(want: float, quick: float, most: float, delta: float) -> void:
	_yaw_to = want
	var n := maxi(1, ceili(delta / 0.009))
	var dt := delta / n
	for i in n:
		var d := angle_difference(_yaw, want)
		if absf(d) < 0.0015 and absf(_yaw_v) < 0.02:
			_yaw_v = 0.0
			break
		_yaw_v += (d * quick * quick - _yaw_v * 2.0 * quick) * dt
		_yaw_v = clampf(_yaw_v, -most, most)
		_yaw += _yaw_v * dt
	node.rotation.y = _yaw


const HUNKERS := 0.6            # how far a droid bends forward behind its cover (radians)

## The clip for how he is standing.
func _dress(blend: float) -> void:
	if not moves:
		rig.state = TrooperRig.AIM if not target.is_empty() else TrooperRig.IDLE
		return
	if _curled:
		_play("run_forward", 1.0, 0.0)         # still a wheel: it goes on in a moment
		return
	var pistol: bool = clone and (rig as TrooperRig).sidearm
	if clone:
		(rig as TrooperRig).turned = float(stance.get("turned", 1.0))
	if rig.body != null:
		rig.body.stoop = float(STOOP[absi(int(u.t.uid)) % STOOP.size()]) if stance.has("lip") else 0.0
		if not clone:
			rig.body.bows = HUNKERS if hunkered and not b2 and target.is_empty() else 0.0
	var c := "pistol/idle" if pistol else "idle"
	if busy_hands and clone:
		c = "pistol/kneel" if pistol else "idle_crouching"
	elif rig is RadioRig and (rig as RadioRig).calling or hunkered and not clone and not b2 and target.is_empty():
		c = "idle_crouching"
	elif not target.is_empty() or tube_at != null:
		c = "pistol/idle" if pistol else "idle_aiming"
	elif stance.kind == HIGH and clone:
		c = ("fight/pwall" if pistol else ("fight/low" if hunkered else "fight/wall")) + ("_l" if int(stance.side) > 0 else "")
	elif _over_it() or _lowers_it() or _brings_them_in():
		c = "idle"
	elif stance.kind == LOW and not b2:
		if hunkered and clone and not pistol:
			c = "fight/low"
		elif pistol:
			c = "pistol/kneel"
		else:
			c = "idle_crouching_aiming" if watch_dir != null and rig.has_clip("idle_crouching_aiming") else "idle_crouching"
			if watch_dir != null and (clone and _made().get("across", false) or not clone and view.prism != null):
				# (A long gun would be in the crate from down there, and a droid's in
				# a chest of drawers; a Z-6 stays low until there is something to step
				# out for.)
				c = "idle_crouching" if _made().has("reach") else "idle_aiming"
	elif clone and u.get("low", false):       # (down in his hole: RidgeFight)
		c = "pistol/kneel" if pistol else "idle_crouching"
	elif stance.has("lip") and not b2:
		c = "pistol/idle" if pistol else "idle_aiming"
	elif watch_dir != null and not b2:
		c = "pistol/kneel" if pistol else "idle_crouching_aiming"
	elif clone and (rig as TrooperRig).hurt and not pistol:
		c = "hurt/idle"
	if small != "":
		if c == _small_over and _job.is_empty():
			c = small
			blend = maxf(blend, 0.4)
		else:
			small = ""
	_play(_bare(c), 1.0, blend)


func _play(clip: String, speed: float, blend: float) -> void:
	if not moves:
		rig.state = TrooperRig.RUN if ("run" in clip or "sprint" in clip) else (TrooperRig.WALK if "walk" in clip and rig is TrooperRig else rig.state)
		return
	_clip = clip
	rig.drive(clip, speed, blend)


## ... a clip that has to be so many seconds in just now.
func _play_at(clip: String, at: float, speed: float, blend: float) -> void:
	_clip = clip
	if clone:
		(rig as TrooperRig).drive_to(clip, at, speed, blend, 0.0)
		return
	var d := rig as DroidRig
	d.drive(clip, speed, blend)
	if String(d._player.current_animation) != clip:
		d._play_state(blend)
	d._player.speed_scale = speed
	d._player.seek(at, true)


var _eyes_yaw := 0.0                # which way he faced a frame ago

## What he looks at and aims at this frame.
func _eyes() -> void:
	if not moves or rig.body == null:
		return
	var b: BodyLayer = rig.body
	var turned := angle_difference(_eyes_yaw, _yaw)
	_eyes_yaw = _yaw
	if flat:
		b.aim_at = null
		b.look_at = null
		return
	if not target.is_empty() and _job.get("do", "") != "boot":       # (one the shot will kill has no health left by now: he aims at it all the same)
		b.look_at = null
		if clone and (rig as TrooperRig).stowing() > 0.0:
			b.aim_at = null
		elif _job.is_empty() or float(_job.get("t", 0.0)) > float(_job.get("time", 0.0)) * 0.45:
			b.aim_at = view.hit_place(target, u)
		return
	if tube_at != null:
		b.look_at = null
		b.aim_at = tube_at
		return
	b.aim_at = null
	if eyes_on is Vector3 or eyes_on is Dictionary and gaze != null:
		b.look_quick = 9.0
		b.look_stays(turned)
		b.look_at = eyes_on if eyes_on is Vector3 else gaze.face_of(eyes_on)
		return
	if watch_dir != null and stance.kind != HIGH:
		var way := float(watch_dir)
		if clone and stance.kind == LOW and _made().has("reach"):
			b.look_at = node.position + Vector3(cos(way) * 8.0, 1.3, sin(way) * 8.0)
			return
		if clone and _made().get("across", false) and stance.kind == LOW and (_till_up > 0.0 or not _job.is_empty() and float(_job.t) < float(_job.time) * 0.6):
			b.look_at = node.position + Vector3(cos(way) * 8.0, 1.3, sin(way) * 8.0)      # (up on his feet and round first: that barrel would go through the crate)
			return
		if clone and _made().get("two", false) and stance.kind == LOW and (_ups or not _job.is_empty() and absf(angle_difference(_yaw, atan2(cos(way), sin(way)))) > 0.35):
			b.look_at = node.position + Vector3(cos(way) * 8.0, 1.3, sin(way) * 8.0)      # (two pistols: up beside his head while he turns, not through what he's behind)
			return
		if rig is SharpRig:
			way += (rig as SharpRig).sweep(get_process_delta_time())
		b.aim_at = node.position + Vector3(cos(way) * 8.0, 1.1, sin(way) * 8.0)
		return
	if not _job.is_empty() and _job.do == "run":
		b.look_at = null
		return
	b.look_at = gaze.at(get_process_delta_time()) if gaze != null and not (hunkered and not clone) else null


func _up() -> float:
	return rig.body.aim_w if moves and rig.body != null else 1.0


# ================================================================ the way there

## The tiles he walks, pulled straight where nothing stands in between.
func _straighten(from: Vector3, path: Array, last: Vector3) -> Array:
	var all := [from]
	for i in path.size() - 1:
		var mid := view.cell_pos(path[i])
		var wide := _wide()
		all.append(view.fit(mid, mid, wide, false))
		while wide > 0.38 and view.solid != null and view.solid.touches(all[-1], wide):      # (no such room there: as much as there is)
			wide = maxf(0.38, wide - 0.13)
			all[-1] = view.fit(mid, mid, wide, false)
	all.append(last)
	var out := [from]
	var i := 0
	var dug := view.trenches()
	while i < all.size() - 1:
		var j := all.size() - 1
		if dug != null:                      # (over a lip he goes from the middle of one tile to that of the next)
			for k in range(i, all.size() - 1):
				if _low(dug, all[k]) != _low(dug, all[k + 1]):
					j = maxi(k, i + 1)
					break
		while j > i + 1 and not _clear(all[i], all[j]):
			j -= 1
		out.append(all[j])
		i = j
	return out


## How much room he needs to either side on his way (between furniture his
## rifle counts too).
func _wide() -> float:
	if rig is DroidRig and (rig as DroidRig).kind == "b2":
		return WIDE
	return 0.38 if view.prism != null else BODY


static func _low(dug: Trenches, p: Vector3) -> bool:
	return dug.has(dug.tile(p.x, p.z))


func _clear(a: Vector3, b: Vector3) -> bool:
	var n := ceili(Vector2(b.x - a.x, b.z - a.z).length() / 0.2)
	var dug := view.trenches()
	var low := dug != null and _low(dug, a)
	for k in range(1, n):
		var p := a.lerp(b, float(k) / n)
		if dug != null:                      # (in a trench he keeps off its walls, outside of one off its lip)
			for d: Vector2i in DIRS4:
				if _low(dug, p + Vector3(d.x, 0.0, d.y) * BODY) != low:
					return false
		if not view.free_at(p, _wide(), u):
			return false
	return true


## The same way with its corners rounded.
func _round_off(pts: Array) -> Curve3D:
	var c := Curve3D.new()
	c.bake_interval = 0.08
	var dug := view.trenches()
	for i in pts.size():
		var p: Vector3 = pts[i]
		if i == 0 or i == pts.size() - 1:
			c.add_point(p)
			continue
		var a: Vector3 = pts[i - 1] - p
		var b: Vector3 = pts[i + 1] - p
		var r := minf(0.7, minf(a.length(), b.length()) * 0.42)
		if dug != null and (_low(dug, p) != _low(dug, p + a) or _low(dug, p) != _low(dug, p + b)):
			r = minf(r, 0.3)                 # (he is round before he comes to the wall)
		if view.prism != null and view.solid.touches(p + (a.normalized() + b.normalized()) * r * 0.275, _wide()):
			r = minf(r, 0.25)                # (no short cut through a door's frame)
		c.add_point(p + a.normalized() * r, Vector3.ZERO, -a.normalized() * r * 0.6)
		c.add_point(p + b.normalized() * r, -b.normalized() * r * 0.6, Vector3.ZERO)
	return c
