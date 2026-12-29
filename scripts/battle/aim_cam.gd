class_name AimCam
extends Node
## Ground battles: the over-the-shoulder aim view and the kill shot.
##
##   aim(u, target, grid)   he turns and aims; the camera eases in over his shoulder
##   release()              back to the tactical view
##   fired(u, target, killed, death_at)
##                          the shot goes off from the aim view; a kill cuts to
##                          the droid in slow motion. Returns the extra seconds
##                          the action takes.
##   duel(u, who, land, secs, killed)
##                          close combat: in beside the two of them until it is
##                          over
##   launch(u, ...)         a man with the RPS-6: him, and then where it lands
##   sentry(u, who, ...)    an overwatch shot: him as he steps out, then the droid
##   watch(u, secs)         in front of one droid that is up to something
##                          (DroidRadio's call for help)
##   skip()                 a click or a key ends the kill shot at once
##   pick(screen)           the unit under the mouse while the camera is down here
##
## THE CAMERA NEVER SITS INSIDE ANYTHING. Every spot it may take is tested by
## blocked(): the ground, the grid's walls and crates at their real heights,
## every unit standing, and the box of every piece of scenery near the field.
## A spot also needs a clear line to the man it frames and nothing looming
## right in front of the lens. Over the shoulder it tries the right shoulder,
## the left, closer, higher, then a crane shot from above, and takes the one
## with the droid and the man who fires best to see and nobody before them
## (_views); the way in and out is tested too (a blocked way becomes a hard
## cut). If no spot passes, the tactical camera simply stays where it is.

enum { OFF, IN, HOLD, SHOT, KILL, OUT, DUEL, LENT }

const FOV_TACTICAL := 45.0
const FOV_AIM := 47.0          # the widest lens of the aim view (degrees up and down)...
const FOV_LONG := 21.0         # ... and the longest
const FOV_KILL := 44.0
const LENS := 0.34             # nothing comes closer to the lens than this (metres)
const AIM_AT := Vector2(0.48, 0.36)    # where the droid sits on screen in a tank's aim view (the odds stand on the left)
## ... and in a man's: he stands on the other side of it, clear of the odds.
const HE_LEFT := {"droid": Vector2(0.56, 0.37), "him": Vector2(0.3, 0.43)}      # "him": from where to where his helmet may be, across
const HE_RIGHT := {"droid": Vector2(0.45, 0.37), "him": Vector2(0.6, 0.82)}
const HIS_HEAD := Vector2(0.16, 0.68)  # ... and up and down
const DROID_TALL := 0.25       # of the height of the picture: the lens is as long as that takes
const WELL_SEEN := 4           # so many clear spots are looked at before it takes the best
const OTHER_SIDE := 0.8        # a view over his other shoulder has to be so much better: the camera would swing round him
## Points on a droid, [to the side, up] in metres, for how much of it shows (_shows).
const BODY := [Vector2(-0.17, 0.45), Vector2(0.17, 0.45), Vector2(-0.17, 0.9), Vector2(0.17, 0.9), Vector2(-0.18, 1.3), Vector2(0.18, 1.3), Vector2(0.0, 1.65)]
const HARDLY := 0.2            # with less of it to see its outline is drawn over what hides it
const KILL_AT := Vector2(0.37, 0.41)   # ...and in the kill shot
const IN_TIME := 0.75
const OUT_TIME := 0.8
const SWAP_TIME := 0.6
const ROUND_MOST := 4.2        # radians: further round him than this is a cut
const TURN_TIME := 0.42
const HELMET := Vector3(0.0, 1.62, 0.04)    # the middle of it on a man at rest (metres), and from there to the top
const HELMET_HIGH := 0.17
## Over the shoulder: [metres to his right, metres behind him, height, how much
## it is wanted less than the first ones]. Each is tried on his left as well. A
## long lens wants to stand further back; the near ones are for tight places.
const SPOTS := [
	[0.8, 4.2, 1.95, 0.0], [0.72, 3.3, 1.88, 0.0], [1.0, 5.2, 2.05, 0.05], [0.68, 2.3, 1.76, 0.1], [1.25, 4.0, 1.95, 0.1], [1.1, 3.0, 1.85, 0.15],
	[0.58, 1.5, 1.8, 0.35], [1.7, 3.9, 2.0, 0.2], [1.9, 3.3, 1.9, 0.25], [2.3, 5.0, 2.1, 0.3],
	[0.8, 4.0, 2.5, 0.2], [1.1, 5.0, 2.8, 0.3], [1.6, 4.4, 2.6, 0.35], [0.7, 2.8, 2.4, 0.35], [0.5, 1.7, 2.4, 0.6],
	[0.4, 1.1, 2.75, 0.9], [0.5, 1.5, 3.4, 1.1], [0.45, 0.7, 4.1, 1.4], [0.5, 2.6, 4.7, 1.4], [0.4, 0.5, 5.4, 1.6],
]
const OVER_LIP := 0.24         # so much higher behind a man who stands in a trench
## ... and behind a tank of yours: over its turret.
const TANK_SPOTS := [
	[2.2, 6.2, 4.0], [-2.2, 6.2, 4.0], [0.9, 6.0, 4.6], [-0.9, 6.0, 4.6], [2.8, 4.6, 4.6], [-2.8, 4.6, 4.6], [0.4, 4.6, 5.6], [0.4, 3.0, 6.4],
]
## The kill shot, round the droid: [degrees off the line of fire, metres out, height].
const KILL_SPOTS := [
	[32.0, 3.7, 1.45], [-32.0, 3.7, 1.45], [55.0, 3.5, 1.5], [-55.0, 3.5, 1.5],
	[32.0, 2.9, 1.9], [-32.0, 2.9, 1.9], [80.0, 3.3, 1.6], [-80.0, 3.3, 1.6],
	[40.0, 3.4, 2.6], [-40.0, 3.4, 2.6], [120.0, 3.3, 1.7], [-120.0, 3.3, 1.7],
]
## Beside two men at close quarters: [degrees off the line between them, metres
## out from the middle, height]. Across them first, then more from behind one.
const DUEL_SPOTS := [
	[90.0, 3.1, 1.35], [-90.0, 3.1, 1.35], [65.0, 3.2, 1.45], [-65.0, 3.2, 1.45], [115.0, 3.2, 1.45], [-115.0, 3.2, 1.45],
	[90.0, 2.5, 1.7], [-90.0, 2.5, 1.7], [45.0, 3.2, 1.8], [-45.0, 3.2, 1.8], [135.0, 3.2, 1.8], [-135.0, 3.2, 1.8],
	[84.0, 3.4, 2.3], [-84.0, 3.4, 2.3], [84.0, 2.8, 2.7], [-84.0, 2.8, 2.7], [90.0, 2.2, 3.4], [-90.0, 2.2, 3.4],
]
const DUEL_AT := Vector2(0.5, 0.46)
## In front of one of them: [degrees round from the way he faces (+ = his left),
## metres out, height].
const WATCH_SPOTS := [
	[38.0, 3.5, 1.25], [62.0, 3.5, 1.3], [15.0, 3.6, 1.3], [-20.0, 3.6, 1.3], [88.0, 3.4, 1.4], [-50.0, 3.5, 1.4],
	[115.0, 3.4, 1.5], [-85.0, 3.4, 1.5], [150.0, 3.4, 1.6], [-125.0, 3.4, 1.6], [45.0, 3.2, 2.3], [-45.0, 3.2, 2.3],
	[90.0, 3.0, 2.6], [-90.0, 3.0, 2.6], [170.0, 3.0, 2.6], [30.0, 2.4, 3.2], [-60.0, 2.4, 3.2],
]
const DUEL_IN := 0.32
## A man firing a launcher off his shoulder (launch()), as WATCH_SPOTS: first
## in front of him while he shoulders it, his right front first because the
## tube is on his right shoulder...
const LAUNCH_SPOTS := [
	[-32.0, 2.7, 1.5], [-55.0, 2.8, 1.55], [-14.0, 2.9, 1.45], [30.0, 2.8, 1.5], [55.0, 2.9, 1.55],
	[-80.0, 2.9, 1.6], [80.0, 2.9, 1.6], [-35.0, 2.6, 2.3], [35.0, 2.6, 2.3], [-110.0, 3.0, 1.7], [110.0, 3.0, 1.7], [0.0, 2.4, 3.0],
]
## ...and then a cut to see it land. Out in the field beside its way if it
## goes far: [metres to the side of its way (+ = his left), metres short of
## where it lands, height over the ground there].
## Above head height first: over the crates, and what is hit is all in view.
const LAUNCH_HIT := [
	[2.4, 7.0, 3.6], [-2.4, 7.0, 3.6], [1.4, 8.0, 4.2], [-1.4, 8.0, 4.2], [4.0, 5.5, 3.8], [-4.0, 5.5, 3.8],
	[1.7, 8.0, 2.6], [-1.7, 8.0, 2.6], [0.0, 6.5, 5.2], [3.0, 6.0, 5.6], [-3.0, 6.0, 5.6],
]
const LAUNCH_HIT_FROM := 9.0     # metres from him to where it lands: nearer than this it is seen from behind him
const LAUNCH_HIT_ROOM := 2.6     # metres up and down round that place the view out in the field takes in
const LAUNCH_HIT_FOV := Vector2(28.0, 50.0)
## Behind him, over his left shoulder first (as WATCH_SPOTS).
const LAUNCH_AFTER := [
	[155.0, 2.7, 2.0], [-158.0, 2.9, 2.1], [140.0, 2.9, 2.0], [172.0, 3.0, 2.3], [-140.0, 3.0, 2.1],
	[160.0, 2.3, 2.7], [-160.0, 2.3, 2.7], [125.0, 3.0, 2.2], [-125.0, 3.0, 2.2], [180.0, 2.0, 3.3],
]
const LAUNCH_PUSH := 0.45        # metres the camera closes on him while he takes aim
const LAUNCH_IN := 0.55          # seconds for the camera to come in on him
const LAUNCH_CUT := 0.12         # game seconds after it leaves the tube: the cut to behind him
const LAUNCH_SEEN := 0.4         # ... and after it lands the camera starts home (it is home as his turn ends)
const LAUNCH_STAYS := 0.4        # no room behind him: it stays in front of him this long after it leaves
const LAUNCH_AT := Vector2(0.45, 0.31)    # where the place it lands on sits on screen from behind him
const LAUNCH_ROOM := 4.5         # metres up and down round that place the view from behind takes in
const LAUNCH_FOV := Vector2(36.0, 52.0)
## An overwatch shot that is shown up close (sentry()), in game seconds.
const SENTRY_FIRST := 0.4        # the camera is on its way to him before he moves
const SENTRY_AT := Vector2(0.5, 0.57)    # where the droid's chest sits on screen: room for the number over its head
const SENTRY_CUT := 0.07         # his first bolt is out of the barrel: the cut to the droid
const SENTRY_SEEN := 0.55        # it stays there this long after the hit (or the miss)...
const SENTRY_KILLED := 1.25      # ... or until what is left of it is on the ground
## The kill shot's clock, in game seconds either side of the moment the droid
## is hit (death_at): the cut to the droid, slow motion until just after the
## hit, back up to full speed, then home.
const KILL_CUT := -0.36
const KILL_SLOW := 0.4
const KILL_SLOW_END := 0.08
const KILL_FULL := 0.42
const KILL_HOME := 1.5
const LAST_STAYS := 1.0        # seconds more by the last droid of a won fight, for whoever has the camera next
const SHOT_HOME := 1.0         # a shot that doesn't kill: the camera starts home after this

var view: BattleView
var kill_shots := true         # (a switch for later: an options menu)
var see: SeeThrough            # whoever and whatever is in the way of the view over his shoulder
var redraw: Callable           # the battle's 2D labels follow the camera while it moves
var spot := -1                 # which of SPOTS the last aim took (-1: none was clear)
var kill_spot := -1            # ...and which of KILL_SPOTS the last kill shot took

var _state := OFF
var _u := {}                   # the pair asked for (kept while the mode lasts, room or no room)
var _target := {}
var _aimer := {}               # who is holding his aim stance for us
var _no_room := false          # no clear spot for this pair: the tactical camera stays
var _grid: Array = []
var _from := {}                # the pose it leaves: {pos, quat, fov}
var _to := {}                  # the pose it goes to
var _bend := Vector3.ZERO      # the middle of the way (a curve's control point)
var _round := {}               # going round the shooter instead: {axis, a0, a1, r0, r1, y0, y1}
var _t := 0.0                  # seconds into the move (real time)
var _dur := 0.0
var _clock := 0.0              # real seconds in this state
var _g := 0.0                  # game seconds since the trigger was pulled
var _death := 0.0              # when the droid is hit, on that clock
var _cut_done := false
var _ends := 0.0               # a duel: when the camera goes home
var _mortal := false           # ... and whether somebody dies of it
var _film := false             # it is on its way home from something that was shown without the panes
var _alone := false            # one droid, not two men: watch()
var _tube := false             # one man and his launcher: launch()
var _eye: Node3D               # ... whom the camera keeps its eye on while he steps out
var _goes := {}                # ... and after the cut (sentry()) whom it follows once he is hit: down, or on his way
var _head_of: TrooperRig       # whose helmet that mark is over, and where the top of it is
var _top := Vector3.INF
var _side := 0.0               # over which of his shoulders it looks (1.0: the right one, 0.0: neither yet)
var _then := {}                # ... and the view from behind him it cuts to: {at, pose, drift, ends}
var _bare: Array = []          # ... and whose tags and rings are away until then
var _kill_pose := {}           # where the kill shot looks from
var _kill_drift := Vector3.ZERO
var _turn := {}                # the shooter turning to face: {node, from, to, t}
var _boxes: Array = []         # scenery boxes near the field (built once a battle)
var _boxed := false
var _looked := -1              # the frame _look_round last looked in, and what it found:
var _crowd: Array = []         # [who, where his feet are, how high he ends, how wide he is]
var _tanks: Array = []         # [which, its box]
var _hid := {}                 # the shooter's view entry while his name tag is hidden


func _ready() -> void:
	process_priority = 20      # after the rigs and the view have moved things
	see = SeeThrough.new(self)
	add_child(see)


## Is the camera down here (so the tactical camera must stand down)?
func active() -> bool:
	return _state != OFF


## Is it down among the men (or on its way there)? The marks on the ground are
## away then; they come back as it gets home.
func away() -> bool:
	return _state != OFF and not (_state == OUT and _t >= _dur - 0.25)


## On the way home from a film, how much of the panes is there again: they wait
## until the camera is most of the way up (0 to 1).
func panes() -> float:
	if _state != OUT or not _film:
		return 1.0
	return smoothstep(_dur * 0.55, _dur * 0.55 + 0.25, _t)


## Is this the view over his shoulder (not the kill shot by the droid, not a film)?
func shoulder() -> bool:
	return _state in [IN, HOLD, SHOT] or (_state == KILL and not _cut_done)


## Has the camera cut to the droid (or is this a film)?
func by_the_droid() -> bool:
	return playing() and not shoulder()


## The uid of the man who aims, or null.
func who() -> Variant:
	return _u.t.uid if not _u.is_empty() else null


## What he aims at, if there is next to nothing of it to see.
func hidden_one() -> Node3D:
	if not shoulder() or float(_to.get("seen", 1.0)) >= HARDLY or _target.is_empty():
		return null
	var v: Dictionary = view._units.get(_target.t.uid, {})
	return v.rig if not v.is_empty() and is_instance_valid(v.rig) and not v.get("fallen", false) else null


## How plainly the man who fires is marked (0 to 1): as the camera gets to him,
## until he has fired.
func marks_him() -> float:
	if _state == IN:
		return 1.0 if _side != 0.0 and not _round.is_empty() else smoothstep(_dur * 0.6, _dur, _t)
	if _state == HOLD:
		return 1.0
	return 1.0 - smoothstep(0.0, 0.2, _g) if _state in [SHOT, KILL] and not _cut_done else 0.0


## The top of his helmet, in the world, or Vector3.INF (a tank has no mark).
func his_head() -> Vector3:
	return _top if is_instance_valid(_head_of) else Vector3.INF


## His head goes down to his sights after his skeleton is posed: it is asked
## where that is as soon as it has been moved.
func _watch_head(rig: Node3D) -> void:
	if is_instance_valid(_head_of):
		if _head_of == rig:
			return
		_head_of._sk.skeleton_updated.disconnect(_head_moved)
	_head_of = rig as TrooperRig
	_top = Vector3.INF
	if _head_of != null and _head_of._sk != null:
		_head_of._sk.skeleton_updated.connect(_head_moved)
	else:
		_head_of = null


func _head_moved() -> void:
	_top = _head_of.bone_moved("head") * HELMET + Vector3(0.0, HELMET_HIGH, 0.0)


## Is a shot playing (nothing may take the camera away meanwhile)?
func playing() -> bool:
	return _state in [SHOT, KILL, DUEL, LENT]


func cinematic() -> bool:
	return _state in [KILL, LENT] or watching() or (_state == DUEL and _tube)


## In front of one droid that is up to something (watch)?
func watching() -> bool:
	return _state == DUEL and _alone


## Is what was to be seen over? (It may stay by it a little yet, _stays_on.)
func over() -> bool:
	return not playing() or _state == KILL and _g - _death >= KILL_HOME or _state == DUEL and _g >= _ends


## With the last droid down the camera waits there for whoever has it next: it
## doesn't climb home first.
func _stays_on() -> float:
	return LAST_STAYS if view.rules != null and view.rules.won_next() else 0.0


## Somebody else has the camera from here to the end of the fight (WonCam).
func lend() -> void:
	reset()
	_state = LENT


## A new field: forget everything.
func reset() -> void:
	if _state in [KILL, DUEL]:
		Engine.time_scale = 1.0
	_state = OFF
	_u = {}
	_target = {}
	_aimer = {}
	_no_room = false
	_boxes = []
	_boxed = false
	_side = 0.0
	_watch_head(null)
	see.clear()
	_turn = {}
	_hid = {}
	_bare = []
	_tube = false
	_eye = null
	_goes = {}
	_then = {}


func _exit_tree() -> void:
	if _state in [KILL, DUEL]:
		Engine.time_scale = 1.0


## Is the mouse pointing at units (not at tiles on the ground) right now?
func picking() -> bool:
	return _state in [IN, HOLD, SHOT, KILL]


## Is he still turning to face his target? (The shot must not snap him round.)
func turning(n: Node3D) -> bool:
	return not _turn.is_empty() and _turn.node == n


# ================================================================ aiming in

## He turns to the droid and aims; the camera eases in over his shoulder.
## Calling it again for the same pair does nothing; another droid swings the
## camera round him. Returns false if no spot was clear (the tactical camera
## stays).
func aim(u: Dictionary, target: Dictionary, grid: Array) -> bool:
	if view == null or playing() or u.is_empty() or target.is_empty():
		return false
	if is_same(u, _u) and is_same(target, _target) and (_no_room or _state in [IN, HOLD]):
		return not _no_room
	var v: Dictionary = view._units.get(u.t.uid, {})
	var tv: Dictionary = view._units.get(target.t.uid, {})
	if v.is_empty() or tv.is_empty():
		return false
	var same_man := _state in [IN, HOLD] and is_same(u, _u)
	if not _aimer.is_empty() and not is_same(u, _aimer):
		_rest_aimer()
	_looked = -1
	_grid = grid
	_u = u
	_target = target
	_aimer = u
	if not same_man:
		_side = 0.0
	# The stance first: that happens whether or not the camera finds room.
	# (Up over his cover or out past it, see Fighter.)
	var f := view.fighter(u)
	if f != null:
		f.aim(target)
	elif v.rig is CityView.TankRig:
		(v.rig as CityView.TankRig).aim_at((tv.node as Node3D).global_position)      # (it turns on its own)
	else:
		var dir: Vector3 = tv.node.position - v.node.position
		_turn = {"node": v.node, "from": v.node.rotation.y, "to": atan2(dir.x, dir.z), "t": 0.0}
		v.rig.state = TrooperRig.AIM
	var pose := _shoulder(u, target)
	_no_room = pose.is_empty()
	if _no_room:
		_show_label()
		if _state in [IN, HOLD]:
			_go_home()
		return false
	_hide_label(v)
	_watch_head(v.rig)
	_side = pose.get("side", 0.0)
	_from = _now()
	_to = pose
	_t = 0.0
	_clock = 0.0
	_round = {}
	if same_man:
		_dur = SWAP_TIME
		_plan_round(view.fire_place(u, target))
	else:
		_dur = IN_TIME
		_plan_way()
		Sfx.play("aim_in")
	_state = IN
	return true


## Back to the tactical view (he lowers his rifle).
func release() -> void:
	if playing():
		return
	_film = false
	_rest_aimer()
	_show_label()
	_u = {}
	_target = {}
	_no_room = false
	if _state in [IN, HOLD]:
		_go_home()


func _rest_aimer() -> void:
	if not _aimer.is_empty() and view._units.has(_aimer.t.uid):
		view._rest(_aimer)
	_aimer = {}


func _go_home() -> void:
	_watch_head(null)
	_from = _now()
	_to = _tactical()
	_t = 0.0
	_dur = OUT_TIME
	_round = {}
	_plan_way()
	_state = OUT


## The shot is over: the pair is spent (the shot's own animation rests him).
func _spent() -> void:
	_film = cinematic()
	_show_label()
	_tube = false
	_eye = null
	_goes = {}
	_then = {}
	_u = {}
	_target = {}
	_aimer = {}
	_no_room = false
	_go_home()


## His own name tag would sit in the middle of the shot.
func _hide_label(v: Dictionary) -> void:
	_show_label()
	_hid = v
	(v.label as Node3D).visible = false


func _show_label() -> void:
	for b in _bare:
		if is_instance_valid(b[1]) and not b[0].get("fallen", false):
			(b[1] as Node3D).visible = true
	_bare = []
	if not _hid.is_empty() and is_instance_valid(_hid.label) and not _hid.get("fallen", false):
		(_hid.label as Node3D).visible = true
	_hid = {}


# ================================================================ the shot

## The trigger is pulled from the aim view. killed: this shot drops the droid
## (the kill shot plays). death_at: when the droid is hit, in seconds from now.
## Returns how much longer than usual the action takes.
func fired(u: Dictionary, target: Dictionary, killed: bool, death_at: float) -> float:
	if not _state in [IN, HOLD] or not is_same(u, _u) or not is_same(target, _target):
		return 0.0
	_g = 0.0
	_clock = 0.0
	_death = death_at
	_cut_done = false
	_kill_pose = _kill_view(u, target) if killed and kill_shots else {}
	if killed and kill_shots:
		_state = KILL
		return maxf(0.0, death_at + KILL_HOME + 0.45 - 1.3)
	_state = SHOT
	return 0.0


## In close: across the two of them from where he will stand when it lands.
## land: when that is; secs: when it is all over (game seconds from now). False
## if there is no clear spot: the tactical camera stays where it is.
func duel(u: Dictionary, who: Dictionary, a: Vector3, land: float, secs: float, killed: bool) -> bool:
	if _state != OFF or not kill_shots or view.landing():
		return false
	_grid = view._grid
	var b: Vector3 = view.v_of(who).position
	var line := (a - b) * Vector3(1, 0, 1)
	if line.length() < 0.05:
		return false
	line = line.normalized()
	var mid := (a + b) * 0.5
	# (A killing blow comes out of the air: a little more room for that.)
	var wide := 1.22 if killed else 1.0
	var look := mid + Vector3(0.0, 1.05 if killed else 0.95, 0.0)
	var skip_ := {u.t.uid: true, who.t.uid: true}
	# (The side the tactical camera is on already, if it is as good as the other.)
	var here := (view.camera.global_position - mid).dot(line.rotated(Vector3.UP, PI * 0.5)) >= 0.0
	for s: Array in DUEL_SPOTS:
		var ang := deg_to_rad(float(s[0])) * (1.0 if here else -1.0)
		var out := line.rotated(Vector3.UP, ang)
		var pos: Vector3 = mid + out * float(s[1]) * wide + Vector3(0.0, float(s[2]), 0.0)
		if not _spot_ok(pos, look, look, skip_) or not _sees(pos, look, true):
			continue
		var side := out.cross(Vector3.UP) * (-1.0 if ang > 0.0 else 1.0)
		_kill_drift = side * 0.35
		if blocked(pos + _kill_drift, LENS, skip_):
			_kill_drift = Vector3.ZERO
		_from = _now()
		_to = _pose(pos, look, FOV_KILL, DUEL_AT)
		_bend = (_from.pos as Vector3).lerp(pos, 0.5) + Vector3.UP * 0.6
		_round = {}
		_t = 0.0
		_dur = DUEL_IN
		_g = 0.0
		_clock = 0.0
		_death = land
		_ends = secs
		_mortal = killed
		_state = DUEL
		_alone = false
		_tube = false
		for one in [u, who]:
			var v: Dictionary = view._units[one.t.uid]
			for n in [v.label, v.ring]:
				if is_instance_valid(n) and (n as Node3D).visible:
					(n as Node3D).visible = false
					_bare.append([v, n])
		return true
	return false


## In front of one droid for `secs`, near enough to see what it is doing. False
## if there is no clear spot.
func watch(u: Dictionary, secs: float) -> bool:
	if _state != OFF or not kill_shots or view.landing():
		return false
	_grid = view._grid
	var v: Dictionary = view._units[u.t.uid]
	var n: Node3D = v.node
	var front := n.global_basis.z * Vector3(1, 0, 1)
	front = front.normalized() if front.length() > 0.05 else Vector3.BACK
	var look := n.global_position + Vector3(0, 1.4, 0)
	var skip_ := {u.t.uid: true}
	# (All of it in the clear, or if there is no such spot, the middle of it.)
	for i in WATCH_SPOTS.size() * 2:
		var s: Array = WATCH_SPOTS[i % WATCH_SPOTS.size()]
		var out := front.rotated(Vector3.UP, deg_to_rad(float(s[0])))
		var pos := n.global_position + out * float(s[1]) + Vector3(0, float(s[2]), 0)
		if not _spot_ok(pos, look, look, skip_) or not _sees(pos, look, true):
			continue
		var wide := out.cross(Vector3.UP) * 0.75
		if i < WATCH_SPOTS.size() and not (_sees(pos, look + wide - Vector3(0, 0.5, 0), true) and _sees(pos, look - wide - Vector3(0, 0.5, 0), true)):
			continue
		_kill_drift = out.cross(Vector3.UP) * 0.3
		if blocked(pos + _kill_drift, LENS, skip_):
			_kill_drift = Vector3.ZERO
		_from = _now()
		_to = _pose(pos, look, FOV_KILL, DUEL_AT)
		_bend = (_from.pos as Vector3).lerp(pos, 0.5) + Vector3.UP * 0.6
		_round = {}
		_t = 0.0
		_dur = 0.55
		_g = 0.0
		_clock = 0.0
		_death = INF                  # (nothing lands: no slow motion)
		_ends = secs
		_mortal = false
		_state = DUEL
		_alone = true
		_tube = false
		if is_instance_valid(v.ring) and (v.ring as Node3D).visible:
			(v.ring as Node3D).visible = false
			_bare.append([v, v.ring])
		return true
	return false


## The little cutscene of a man firing a launcher off his shoulder. The camera
## comes in on him while he takes it off his back, and keeps its eye on him as
## he steps out to `from`, where he fires from. Time runs slow for a moment as
## it leaves the tube, `fires` game seconds from now. Then a cut: from behind
## him it is seen to land on `toward` at `lands`, and the camera goes home.
## False if there is no clear spot by him (the tactical camera stays).
func launch(u: Dictionary, toward: Vector3, from: Vector3, fires: float, lands: float) -> bool:
	if _state != OFF or not kill_shots or view.landing():
		return false
	var by := _launch_spot(u, toward, from)
	if by.is_empty():
		return false
	var v: Dictionary = view._units[u.t.uid]
	_kill_drift = by.drift
	_from = _now()
	_to = _pose(by.pos, by.now, FOV_KILL, DUEL_AT)
	_bend = (_from.pos as Vector3).lerp(by.pos, 0.5) + Vector3.UP * 0.6
	_round = {}
	_t = 0.0
	_dur = LAUNCH_IN
	_g = 0.0
	_clock = 0.0
	_death = fires                # (time runs slow as it leaves)
	_ends = fires + LAUNCH_STAYS
	_mortal = false
	_state = DUEL
	_alone = false
	_tube = true
	_eye = v.node
	_then = _launch_after(by.front, toward, from, fires, lands, {u.t.uid: true})
	_strip(v)
	return true


## His tag and his ring are away while the camera is on him.
func _strip(v: Dictionary) -> void:
	for x in [v.label, v.ring]:
		if is_instance_valid(x) and (x as Node3D).visible:
			(x as Node3D).visible = false
			_bare.append([v, x])


## Where the camera stands by a man who steps out to `from` to fire at
## `toward`: {pos, now: what it looks at first, front, drift}, or {}.
func _launch_spot(u: Dictionary, toward: Vector3, from: Vector3) -> Dictionary:
	_grid = view._grid
	var n: Node3D = view._units[u.t.uid].node
	var front := (toward - from) * Vector3(1, 0, 1)
	front = front.normalized() if front.length() > 0.05 else Vector3.BACK
	var up := Vector3(0, 1.4, 0)
	var look := from + up
	var now := n.global_position + up
	var skip_ := {u.t.uid: true}
	# All of him in the clear, where he is and where he will stand. If there
	# is no such spot the middle of him at both, and then where he fires from.
	var many := LAUNCH_SPOTS.size()
	for i in many * 3:
		var s: Array = LAUNCH_SPOTS[i % many]
		var out := front.rotated(Vector3.UP, deg_to_rad(float(s[0])))
		var pos := from + out * float(s[1]) + Vector3(0, float(s[2]), 0)
		if not _spot_ok(pos, look, look, skip_) or not _sees(pos, look, true):
			continue
		if i < many * 2 and not _sees(pos, now, true):
			continue
		var wide := out.cross(Vector3.UP) * 0.75
		if i < many and not (_sees(pos, look + wide - Vector3(0, 0.5, 0), true) and _sees(pos, look - wide - Vector3(0, 0.5, 0), true)):
			continue
		return {"pos": pos, "now": now, "front": front, "drift": -out * LAUNCH_PUSH}
	return {}


## The little cutscene of an overwatch shot, played at random (Battle._films has
## the odds). launch() for a rifle: the camera comes in on him and goes with him
## as he steps out of his cover, and as his first bolt leaves it cuts to the
## droid that is hit. caught: BattleView.catches. False if there is no room.
func sentry(u: Dictionary, who: Dictionary, caught: Dictionary, fires: float, lands: float, killed: bool) -> bool:
	if u.hp <= 0 or not launch(u, (caught.to as Vector3) + Vector3(0, 1.0, 0), caught.from, fires, lands):
		return false
	var seen := _sentry_after(who, caught)
	if not seen.is_empty():
		_then = {"at": fires + SENTRY_CUT, "pose": seen.pose, "drift": seen.drift}
		_strip(view._units[who.t.uid])
	elif _then.is_empty():
		_ends = lands + sentry_seen(killed)
		return true
	_then.lands = lands
	_then.mortal = killed
	_then.who = view._units[who.t.uid]
	_then.ends = lands + sentry_seen(killed)
	return true


## Is there room for it?
func sentry_room(u: Dictionary, who: Dictionary, caught: Dictionary) -> bool:
	return not view.landing() and not _launch_spot(u, (caught.to as Vector3) + Vector3(0, 1.0, 0), caught.from).is_empty() \
		and not _sentry_after(who, caught).is_empty()


## How long it stays on the droid once it is hit (game seconds).
static func sentry_seen(killed: bool) -> float:
	return SENTRY_KILLED if killed else SENTRY_SEEN


## By the droid, where he has it in his sights: {pose, drift}, or {}.
func _sentry_after(who: Dictionary, caught: Dictionary) -> Dictionary:
	_grid = view._grid
	var b: Vector3 = caught.to
	var back := ((caught.from as Vector3) - b) * Vector3(1, 0, 1)
	if back.length() < 0.05:
		return {}
	back = back.normalized()
	var look := b + Vector3(0, 1.0, 0)
	var skip_ := {who.t.uid: true}
	var on: Vector3 = caught.get("on", Vector3.ZERO)      # (which way it runs on: not into the lens)
	for s: Array in KILL_SPOTS:
		var ang := deg_to_rad(float(s[0]))
		var out := back.rotated(Vector3.UP, ang)
		var pos: Vector3 = b + out * float(s[1]) + Vector3(0, float(s[2]), 0)
		var off := (out * float(s[1])).cross(on).length()
		if on != Vector3.ZERO and out.dot(on) > 0.0 and off < 1.6:
			continue
		if not _spot_ok(pos, look, look, skip_) or not _sees(pos, look, true):
			continue
		var drift := out.cross(Vector3.UP) * (-0.4 if ang > 0.0 else 0.4)
		if blocked(pos + drift, LENS, skip_) or blocked(pos + drift * 0.5, LENS, skip_):
			drift = Vector3.ZERO
		return {"pose": _pose(pos, look, FOV_KILL, SENTRY_AT), "drift": drift}
	return {}


## The view launch() cuts to as it leaves, to see it land: out in the field
## beside its way, or from behind him if it doesn't go far. {} if there is no
## room for either.
func _launch_after(front: Vector3, toward: Vector3, from: Vector3, fires: float, lands: float, skip_: Dictionary) -> Dictionary:
	var look := toward + Vector3(0, 0.6, 0)
	var far := ((toward - from) * Vector3(1, 0, 1)).length()
	var spots: Array = []
	if far >= LAUNCH_HIT_FROM:
		var left := front.rotated(Vector3.UP, PI * 0.5)
		for s: Array in LAUNCH_HIT:
			var at := toward - front * float(s[1]) + left * float(s[0])
			spots.append(Vector3(at.x, view.ground_height(at.x, at.z) + float(s[2]), at.z))
	var field := spots.size()
	for s: Array in LAUNCH_AFTER:
		spots.append(from + front.rotated(Vector3.UP, deg_to_rad(float(s[0]))) * float(s[1]) + Vector3(0, float(s[2]), 0))
	# (The place and a way to both sides of it in the clear, over the crates
	# too. If there is no such spot, the place itself over the walls will do.)
	for i in spots.size() * 2:
		var k := i % spots.size()
		var pos: Vector3 = spots[k]
		var ahead := (look - pos).normalized()
		if not _spot_ok(pos, look, pos + ahead * 1.6, skip_) or not _sees(pos, look, i < spots.size()):
			continue
		var wide := ahead.cross(Vector3.UP).normalized() * 1.4
		if i < spots.size() and not (_sees(pos, look + wide, true) and _sees(pos, look - wide, true)):
			continue
		# (Near, it takes in the blast and what is round it; far, it looks closer.)
		var d := maxf(pos.distance_to(look), 1.0)
		var fov := clampf(rad_to_deg(2.0 * atan(LAUNCH_ROOM / d)), LAUNCH_FOV.x, LAUNCH_FOV.y)
		if k < field:
			fov = clampf(rad_to_deg(2.0 * atan(LAUNCH_HIT_ROOM / d)), LAUNCH_HIT_FOV.x, LAUNCH_HIT_FOV.y)
		# (It goes a little way after the rocket.)
		var drift := ahead * 0.5
		if blocked(pos + drift, LENS, skip_):
			drift = Vector3.ZERO
		return {"at": fires + LAUNCH_CUT, "pose": _pose(pos, look, fov, DUEL_AT if k < field else LAUNCH_AT),
			"drift": drift, "ends": lands + LAUNCH_SEEN, "field": k < field}
	return {}


## Can a camera there see that point over the walls?
func clear_to(pos: Vector3, point: Vector3) -> bool:
	_grid = view._grid
	return not blocked(pos, LENS) and _sees(pos, point, true)


func _duel_step(real: float) -> void:
	# (launch(): its eye stays on him as he steps out, and then the cut.)
	if _eye != null and is_instance_valid(_eye):
		_to.look = (_to.look as Vector3).lerp(_eye.global_position + Vector3(0, 1.4, 0), 1.0 - exp(-real * 5.0))
	if not _then.is_empty() and _g >= float(_then.at):
		_to = _then.pose
		_kill_drift = _then.drift
		_ends = float(_then.ends)
		if _then.has("lands"):
			_death = _then.lands          # (sentry(): slow again as it is hit)
			_mortal = _then.mortal
			_goes = _then.who
		_eye = null
		_then = {}
		_t = _dur
		_clock = _dur
	if not _goes.is_empty() and _g > _death + 0.05:
		_to.look = (_to.look as Vector3).lerp(_where(_goes), 1.0 - exp(-real * 2.6))
	if _t < _dur:
		_move(real)
	else:
		var p := _to.duplicate()
		p.pos = (p.pos as Vector3) + _kill_drift * TrooperRig.ease(_clock, _dur, _dur + 2.4)
		p.quat = _looking(p.pos as Vector3, p.look as Vector3, float(p.fov), p.at as Vector2)
		_put(_alive(p, _clock, 0.5))
	# Slow for a moment as it lands, longer if it is the last of him.
	var at := _g - _death
	var slow := KILL_SLOW if _mortal else 0.55
	if at < -0.16 or at > KILL_FULL:
		Engine.time_scale = 1.0
	elif at < 0.06:
		if _mortal and Engine.time_scale == 1.0:
			Sfx.play("kill_slow")
		Engine.time_scale = slow
	else:
		Engine.time_scale = lerpf(slow, 1.0, TrooperRig.ease(at, 0.06, KILL_FULL))
	if _g >= _ends:
		Engine.time_scale = 1.0
		if _g >= _ends + _stays_on():
			_spent()


## Where he is now to look at, or the biggest piece of him.
func _where(v: Dictionary) -> Vector3:
	var wreck = v.get("wreck")
	if wreck != null and is_instance_valid(wreck) and is_instance_valid(wreck.body()):
		return (wreck.body() as Node3D).global_position + Vector3(0, 0.45, 0)
	var rag = v.get("rag")
	if is_instance_valid(rag):
		return (rag as Ragdoll).middle() + Vector3(0, 0.25, 0)
	return (v.node as Node3D).global_position + Vector3(0, 1.0, 0) if is_instance_valid(v.node) else _to.look


## A click or a key during the kill shot: straight home.
func skip() -> void:
	if not _state in [KILL, DUEL]:
		return
	Engine.time_scale = 1.0
	_spent()
	_dur = minf(_dur, 0.4)


# ================================================================ every frame

func _process(delta: float) -> void:
	if view == null or _state == OFF:
		return
	if not view.visible:
		reset()
		return
	var real := delta / maxf(Engine.time_scale, 0.01)
	_clock += real
	_turn_step(real)
	if redraw.is_valid():
		redraw.call()
	match _state:
		IN:
			_move(real)
			if _t >= _dur:
				_state = HOLD
				_clock = 0.0
		HOLD:
			_put(_alive(_to, _clock))
		SHOT:
			_g += delta
			if _t < _dur:
				_move(real)
			else:
				_put(_alive(_to, _clock))
			if _g >= SHOT_HOME:
				_spent()
		KILL:
			_g += delta
			_kill_step(real)
		DUEL:
			_g += delta
			_duel_step(real)
		OUT:
			_to = _tactical()
			_move(real)
			if _t >= _dur:
				_state = OFF
				view._update_camera()


func _kill_step(real: float) -> void:
	var at := _g - _death        # seconds from the hit
	if at < KILL_CUT or _kill_pose.is_empty():
		# Still over his shoulder: a slow push in as he fires. (And if there
		# was no clear spot by the droid, the whole kill plays from here.)
		if _t < _dur:
			_move(real)
		else:
			var push := TrooperRig.ease(_g, 0.0, maxf(_death, 0.3))
			var p: Dictionary = _alive(_to, _clock)
			var fwd: Vector3 = -Basis(p.quat as Quaternion).z
			p.pos = (p.pos as Vector3) + fwd * 0.22 * push
			p.fov = float(p.fov) * (1.0 - 0.065 * push)
			_put(p)
	else:
		if not _cut_done:
			_cut_done = true
			_clock = 0.0
		var p2 := _kill_pose.duplicate()
		var drift := TrooperRig.ease(_clock, 0.0, 3.2)
		p2.pos = (p2.pos as Vector3) + _kill_drift * drift
		p2.quat = _looking(p2.pos as Vector3, _kill_pose.look as Vector3, FOV_KILL, KILL_AT)
		_put(_alive(p2, _clock, 0.5))
	# Slow motion round the hit, eased back up to full speed.
	if at < KILL_CUT:
		Engine.time_scale = 1.0
	elif at < KILL_SLOW_END:
		if Engine.time_scale == 1.0:
			Sfx.play("kill_slow")
		Engine.time_scale = KILL_SLOW
	else:
		Engine.time_scale = lerpf(KILL_SLOW, 1.0, TrooperRig.ease(at, KILL_SLOW_END, KILL_FULL))
	if at >= KILL_HOME:
		Engine.time_scale = 1.0
		if at >= KILL_HOME + _stays_on():
			_spent()


## The shooter turns to face his target like a man, not a turntable.
func _turn_step(real: float) -> void:
	if _turn.is_empty():
		return
	var n: Node3D = _turn.node
	if not is_instance_valid(n):
		_turn = {}
		return
	_turn.t = float(_turn.t) + real
	n.rotation.y = lerp_angle(float(_turn.from), float(_turn.to), TrooperRig.ease(float(_turn.t), 0.0, TURN_TIME))
	if float(_turn.t) >= TURN_TIME:
		_turn = {}


func _move(real: float) -> void:
	_t = minf(_t + real, _dur)
	var e := 1.0 if _dur <= 0.0 else TrooperRig.ease(_t, 0.0, _dur)
	var pos: Vector3
	if not _round.is_empty():
		var a := lerpf(float(_round.a0), float(_round.a1), e)
		var r := lerpf(float(_round.r0), float(_round.r1), e)
		var axis: Vector3 = _round.axis
		pos = Vector3(axis.x + sin(a) * r, lerpf(float(_round.y0), float(_round.y1), e), axis.z + cos(a) * r)
	else:
		var a0: Vector3 = _from.pos
		var a1: Vector3 = _to.pos
		pos = a0.lerp(_bend, e).lerp(_bend.lerp(a1, e), e)
	# It keeps looking at the action all the way: the point it looks at and
	# where that sits on screen move across, not the camera's angles.
	var look: Vector3 = (_from.look as Vector3).lerp(_to.look as Vector3, e)
	var at: Vector2 = (_from.at as Vector2).lerp(_to.at as Vector2, e)
	var fov := lerpf(float(_from.fov), float(_to.fov), e)
	_put({"pos": pos, "quat": _looking(pos, look, fov, at), "fov": fov})


func _put(p: Dictionary) -> void:
	var cam := view.camera
	cam.global_transform = Transform3D(Basis(p.quat as Quaternion), p.pos as Vector3)
	cam.fov = float(p.fov)


## A held camera is never dead still: a breath of sway, far smaller than the
## clearance it was given.
func _alive(p: Dictionary, t: float, amount := 1.0) -> Dictionary:
	var out := p.duplicate()
	var b := Basis(p.quat as Quaternion)
	out.pos = (p.pos as Vector3) + (b.x * 0.012 * sin(t * 0.9) + b.y * 0.008 * sin(t * 1.3 + 1.0)) * amount
	return out


## The camera as it is this moment, as a pose (what it looks at: the point
## its middle falls on at about chest height, or 10 m ahead).
func _now() -> Dictionary:
	var cam := view.camera
	var fwd := -cam.global_transform.basis.z
	var d := clampf((cam.global_position.y - 1.0) / maxf(-fwd.y, 0.05), 2.0, 60.0) if fwd.y < 0.0 else 10.0
	return {"pos": cam.global_position, "quat": cam.global_transform.basis.get_rotation_quaternion(), "fov": cam.fov,
		"look": cam.global_position + fwd * d, "at": Vector2(0.5, 0.5)}


## A camera at pos with `look` showing at the screen point `at` (0..1 across
## and down). The battle's panels cover the right and the bottom of the
## screen, so the picture is composed in what is left of it.
func _pose(pos: Vector3, look: Vector3, fov: float, at := Vector2(0.5, 0.5)) -> Dictionary:
	return {"pos": pos, "quat": _looking(pos, look, fov, at), "fov": fov, "look": look, "at": at}


func _looking(pos: Vector3, look: Vector3, fov: float, at: Vector2) -> Quaternion:
	var b := Transform3D.IDENTITY.looking_at(look - pos, Vector3.UP).basis
	var size := view.get_viewport().get_visible_rect().size
	var half := tan(deg_to_rad(fov) * 0.5)
	var yaw := -atan((0.5 - at.x) * 2.0 * half * size.x / maxf(size.y, 1.0))
	var pitch := -atan((0.5 - at.y) * 2.0 * half)
	b = b * Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, pitch)
	return b.get_rotation_quaternion()


func _tactical() -> Dictionary:
	var pitch := deg_to_rad(view._cam_pitch)
	var dir := Vector3(sin(view._cam_yaw) * cos(pitch), sin(pitch), cos(view._cam_yaw) * cos(pitch))
	return _pose(view._cam_target + dir * view._cam_dist, view._cam_target, FOV_TACTICAL)


# ================================================================ where it may stand

## The best clear spot over his shoulder, or {} if there is none.
func _shoulder(u: Dictionary, target: Dictionary) -> Dictionary:
	var a := view.fire_place(u, target)
	var b := view.stand_place(target, u)
	var fwd := Vector3(b.x - a.x, 0.0, b.z - a.z)
	if fwd.length() < 0.05:
		return {}
	fwd = fwd.normalized()
	if _tank(u) != null:
		return _over_turret(u, target, b, fwd)
	if not _boxed:
		_box_up()
	# (Only the scenery round the two of them is asked about.)
	var all := _boxes
	var room := AABB(a - fwd * 6.0, Vector3.ZERO).expand(b).grow(4.0)
	_boxes = all.filter(func(o: AABB): return o.intersects(room))
	var pose := _over_shoulder(u, target, a, b, fwd)
	_boxes = all
	return pose


func _over_shoulder(u: Dictionary, target: Dictionary, a: Vector3, b: Vector3, fwd: Vector3) -> Dictionary:
	var skip := {u.t.uid: true}
	var chest := b + Vector3(0.0, 1.2 if not view.behind_lip(target, u) else BattleView.HEAD_UP, 0.0)
	var dug := view.trenches()
	var lift := OVER_LIP if dug != null and dug.has(u.cell) else 0.0
	var head := a + Vector3(0.0, 1.6, 0.0)
	var tries := _views(a, b, fwd, lift, chest, _in_the_way(u, target, a, b))
	spot = -1
	var best := {}
	var least := INF
	var good := 0
	for t: Dictionary in tries:
		if t.cost >= least or good >= WELL_SEEN:
			break                      # (they come cheapest first)
		if not _spot_ok(t.pos, t.look, head, skip):
			continue
		var cost: float = t.cost
		var seen := _shows(t.pos, target)
		cost += (1.0 - seen) * 1.2
		if seen > 0.0 and _sees(t.pos, chest):
			good += 1
		else:
			cost += 2.5
		if cost < least:
			least = cost
			best = t
			best.seen = seen
	if best.is_empty():
		return {}
	spot = best.i
	var pose := _pose(best.pos, best.look, best.fov, best.at)
	pose.side = best.side
	pose.seen = best.seen
	return pose


## How much of the droid shows from there, past everything as it is drawn (0 to 1).
func _shows(pos: Vector3, target: Dictionary) -> float:
	if view.solid == null:
		return 1.0
	var at: Vector3 = (view._units[target.t.uid].node as Node3D).position
	var f := view.fighter(target)
	var tall := f.tall() if f != null else 1.0
	var side := (at - pos).cross(Vector3.UP).normalized()
	var n := 0
	for p: Vector2 in BODY:
		if view.solid.between(pos, at + side * p.x + Vector3(0.0, p.y * tall, 0.0)).is_empty():
			n += 1
	return float(n) / BODY.size()


## Every view over his shoulders there is, the ones that show most first:
## {i, pos, look, fov, at, cost}. Only what is in the picture counts here, not
## whether a camera has room there.
func _views(a: Vector3, b: Vector3, fwd: Vector3, lift: float, chest: Vector3, others: Array) -> Array:
	var right := fwd.cross(Vector3.UP)
	var look := chest + Vector3(0.0, 0.05, 0.0)
	var size := view.get_viewport().get_visible_rect().size
	var wide := size.x / maxf(size.y, 1.0)
	var out := []
	for i in SPOTS.size():
		var s: Array = SPOTS[i]
		for side: float in [1.0, -1.0]:
			var pos: Vector3 = a + right * float(s[0]) * side - fwd * float(s[1]) + Vector3(0.0, float(s[2]) + lift, 0.0)
			var where: Dictionary = HE_LEFT if side > 0.0 else HE_RIGHT
			var away := pos.distance_to(b)
			var fov := clampf(rad_to_deg(2.0 * atan(BattleView.UNIT_HEIGHT / DROID_TALL * 0.5 / away)), FOV_LONG, FOV_AIM)
			# The longest lens that still has his helmet in the picture where it should be.
			var at: Vector2 = where.droid
			var lens := {}
			var off := 0.0
			for k: float in [0.0, 0.33, 0.67, 1.0]:
				var f := lerpf(fov, FOV_AIM, k)
				at = where.droid
				lens = _lens(pos, look, f, at, wide)
				var h := _seen_at(lens, a + Vector3(0.0, 1.6, 0.0))
				if h.y > HIS_HEAD.y:       # (from higher up: tipped down until he is in it)
					at.y = maxf(0.16, at.y - (h.y - HIS_HEAD.y))
					lens = _lens(pos, look, f, at, wide)
					h = _seen_at(lens, a + Vector3(0.0, 1.6, 0.0))
				off = maxf(0.0, maxf(where.him.x - h.x, h.x - where.him.y)) + maxf(0.0, maxf(HIS_HEAD.x - h.y, h.y - HIS_HEAD.y))
				fov = f
				if off < 0.015:
					break
			var cost := float(s[3]) + off * 7.0
			if _side == 0.0:
				cost += 0.0 if side > 0.0 else 0.12
			elif side != _side:
				cost += OTHER_SIDE
			var droid := _box_at(lens, b, BattleView.UNIT_HEIGHT, 0.35)
			var him := _box_at(lens, a + Vector3(0.0, 0.8, 0.0), 1.0, 0.3)
			cost += maxf(0.0, 0.22 - droid.size.y) * 6.0 + _share(him, droid) * 5.0
			for o: Array in others:
				var box := _box_at(lens, o[0], o[1], 0.36)
				if not box.has_area():
					continue
				var gap := pos.distance_to(o[0])
				if o[2] and gap < pos.distance_to(a) - SeeThrough.NEARER:
					continue           # (he fades out)
				if gap < away - 0.3:
					cost += _share(box, droid) * 6.0
				if gap < pos.distance_to(a) - 0.2:
					cost += _share(box, him) * 4.0
				cost += box.intersection(Rect2(0, 0, 1, 1)).get_area() * 3.0
			out.append({"i": i, "side": side, "pos": pos, "look": look, "fov": fov, "at": at, "cost": cost})
	out.sort_custom(func(x, y): return x.cost < y.cost)
	return out


## Everybody else who could be before one of the two, seen from behind the man
## at a: [[where his feet are, how tall he stands, is he one of yours]].
func _in_the_way(u: Dictionary, target: Dictionary, a: Vector3, b: Vector3) -> Array:
	var out := []
	var way := Vector2(b.x - a.x, b.z - a.z)
	var long := way.length()
	way /= long
	for uid in view._units:
		if uid == u.t.uid or uid == target.t.uid:
			continue
		var v: Dictionary = view._units[uid]
		if v.get("fallen", false) or not is_instance_valid(v.node) or not (v.node as Node3D).visible:
			continue
		var at: Vector3 = (v.node as Node3D).position
		var off := Vector2(at.x - a.x, at.z - a.z)
		var on := off.dot(way)
		if on > long + 0.5 or on < -5.6 or absf(off.cross(way)) > 3.6:
			continue
		var f: Fighter = v.get("fighter")
		out.append([at, BattleView.UNIT_HEIGHT * (f.tall() if f != null else 1.0), v.rig is TrooperRig])
	return out


## A camera, for _seen_at: what is in its picture is worked out without moving
## the real one.
func _lens(pos: Vector3, look: Vector3, fov: float, at: Vector2, wide: float) -> Dictionary:
	return {"to": Transform3D(Basis(_looking(pos, look, fov, at)), pos).affine_inverse(), "half": tan(deg_to_rad(fov) * 0.5), "wide": wide}


## Where a point is in its picture (0..1 across and down); z: metres before it.
static func _seen_at(lens: Dictionary, p: Vector3) -> Vector3:
	var q: Vector3 = lens.to * p
	var deep := maxf(-q.z, 0.05)
	return Vector3(0.5 + 0.5 * q.x / (deep * lens.half * lens.wide), 0.5 - 0.5 * q.y / (deep * lens.half), -q.z)


## The room somebody takes up in its picture: feet, how tall, half how wide (metres).
static func _box_at(lens: Dictionary, feet: Vector3, tall: float, half: float) -> Rect2:
	var low := _seen_at(lens, feet)
	var top := _seen_at(lens, feet + Vector3(0.0, tall, 0.0))
	if low.z < 0.2 or top.z < 0.2:
		return Rect2()
	var w: float = half / (low.z * lens.half * lens.wide) * 0.5
	return Rect2(minf(low.x, top.x) - w, top.y, absf(low.x - top.x) + w * 2.0, maxf(0.0, low.y - top.y))


## How much of `of` the first one covers.
static func _share(a: Rect2, of: Rect2) -> float:
	return a.intersection(of).get_area() / maxf(of.get_area(), 0.0001)


## Behind one of your tanks: over its turret.
func _over_turret(u: Dictionary, target: Dictionary, b: Vector3, fwd: Vector3) -> Dictionary:
	var right := fwd.cross(Vector3.UP)
	var a := _tank(u).middle()
	var head := a + Vector3(0.0, 2.9, 0.0)
	var chest := b + Vector3(0.0, 1.2 if not view.behind_lip(target, u) else BattleView.HEAD_UP, 0.0)
	var look := chest + Vector3(0.0, 0.25, 0.0)
	var second := {}
	var second_i := -1
	spot = -1
	for i in TANK_SPOTS.size():
		var s: Array = TANK_SPOTS[i]
		var pos: Vector3 = a + right * float(s[0]) - fwd * float(s[1]) + Vector3(0.0, float(s[2]), 0.0)
		if not _spot_ok(pos, look, head, {u.t.uid: true}):
			continue
		var p := _pose(pos, look, FOV_AIM, _framing(pos, look, head))
		if _sees(pos, chest):
			spot = i
			return p
		if second.is_empty():
			second = p
			second_i = i
	spot = second_i
	return second


## Where the droid goes on screen so that the shooter's helmet is in the
## picture too: from his shoulder that is AIM_AT; from higher up the camera
## tips down until his helmet shows above the action bar.
func _framing(pos: Vector3, look: Vector3, head: Vector3) -> Vector2:
	var half := tan(deg_to_rad(FOV_AIM) * 0.5)
	var to_head := atan2(head.y - pos.y, Vector2(head.x - pos.x, head.z - pos.z).length())
	var to_look := atan2(look.y - pos.y, Vector2(look.x - pos.x, look.z - pos.z).length())
	var pitch := to_head + atan((0.6 - 0.5) * 2.0 * half)      # his helmet 60% of the way down
	var y := 0.5 - tan(to_look - pitch) / (2.0 * half)
	return Vector2(AIM_AT.x, clampf(y, 0.1, AIM_AT.y))


## The kill shot's spot by the droid (and which way it drifts), or {}.
func _kill_view(u: Dictionary, target: Dictionary) -> Dictionary:
	var a := view.fire_place(u, target)
	var b := view.stand_place(target, u)
	var back := Vector3(a.x - b.x, 0.0, a.z - b.z)
	if back.length() < 0.05:
		return {}
	back = back.normalized()
	var look := b + Vector3(0.0, 1.05, 0.0)
	var lift := 0.0
	if view.behind_lip(target, u):      # (over the lip, and down at him in there)
		look = b + Vector3(0.0, BattleView.HEAD_UP - 0.1, 0.0)
		lift = 0.95
	var skip := {target.t.uid: true}
	var far := 1.0
	if _tank(target) != null:       # (from further off: it is seven metres long)
		b = _tank(target).middle()
		look = b + Vector3(0.0, 1.5, 0.0)
		far = 2.4
	kill_spot = -1
	var tries := []
	for i in KILL_SPOTS.size():
		var s: Array = KILL_SPOTS[i]
		var ang := deg_to_rad(float(s[0]))
		var out := back.rotated(Vector3.UP, ang)
		var pos: Vector3 = b + out * float(s[1]) * far + Vector3(0.0, float(s[2]) * (far * 0.5 + 0.5) + lift, 0.0)
		tries.append([i * 0.03 + _crowded(pos, look, b, target.t.uid), i, ang, out, pos])
	tries.sort_custom(func(x, y): return x[0] < y[0])
	for t: Array in tries:
		var i: int = t[1]
		var ang: float = t[2]
		var out: Vector3 = t[3]
		var pos: Vector3 = t[4]
		if not _spot_ok(pos, look, look, skip) or not _sees(pos, look, true):
			continue
		# It drifts a little further round the droid while it falls, if
		# there is room that way.
		var side := out.cross(Vector3.UP) * (-1.0 if ang > 0.0 else 1.0)
		_kill_drift = side * 0.4
		if blocked(pos + _kill_drift, LENS, skip) or blocked(pos + _kill_drift * 0.5, LENS, skip):
			_kill_drift = Vector3.ZERO
		kill_spot = i
		return _pose(pos, look, FOV_KILL, KILL_AT)
	return {}


## How much the others are in the way of a kill shot from there: 0 = nobody
## else in the picture.
func _crowded(pos: Vector3, look: Vector3, b: Vector3, who) -> float:
	var size := view.get_viewport().get_visible_rect().size
	var lens := _lens(pos, look, FOV_KILL, KILL_AT, size.x / maxf(size.y, 1.0))
	var falls := _box_at(lens, b, BattleView.UNIT_HEIGHT, 0.6)
	var sum := 0.0
	_look_round()
	for o: Array in _crowd:
		if o[0] == who or b.distance_squared_to(o[1]) > 49.0:
			continue
		var box := _box_at(lens, o[1], BattleView.UNIT_HEIGHT, 0.36)
		sum += box.intersection(Rect2(0, 0, 1, 1)).get_area() * 1.5
		if pos.distance_to(o[1]) < pos.distance_to(b) + 0.3:
			sum += _share(box, falls) * 2.0
	return sum


## A spot is good when the lens is clear, nothing looms right in front of it
## and nothing stands between it and the man it frames.
func _spot_ok(pos: Vector3, look: Vector3, subject: Vector3, skip: Dictionary) -> bool:
	if blocked(pos, LENS, skip):
		return false
	var ahead := (look - pos).normalized()
	for i in 4:
		if blocked(pos + ahead * (0.35 + 0.3 * i), 0.24, skip):
			return false
	var to := subject - pos
	var n := maxi(2, ceili(to.length() / 0.3))
	for i in range(1, n):
		var p := pos + to * (float(i) / n)
		if p.distance_to(subject) < 0.55:
			break
		if blocked(p, 0.14, skip):
			return false
	return true


## Can it see that point over the walls in between? strict: over crates,
## rocks and scenery too (the kill shot is about the droid). Units don't
## count: someone in the way is part of the picture.
func _sees(pos: Vector3, point: Vector3, strict := false) -> bool:
	var to := point - pos
	var skip := {}
	for w in [_u, _target]:
		if not (w as Dictionary).is_empty():
			skip[w.t.uid] = true
	var n := maxi(2, ceili(to.length() / 0.4))
	for i in range(1, n):
		var p := pos + to * (float(i) / n)
		if p.distance_to(point) < 0.9:
			break
		if _hits_field(p, 0.3 if strict else 0.1, strict) or (strict and _hits_scenery(p, 0.2)) or _hits_tank(p, 0.0, skip):
			return false
	if strict and view.trenches() != null and to.length() > 0.9:
		return view.solid.between(pos, point - to.normalized() * 0.9).is_empty()
	return true


func _tank(u: Dictionary) -> CityView.TankRig:
	var v: Dictionary = view._units.get(u.t.uid, {}) if not u.is_empty() else {}
	return v.rig as CityView.TankRig if not v.is_empty() and is_instance_valid(v.rig) and v.rig is CityView.TankRig else null


## In one of the tanks on the field (a wreck is as big)?
func _hits_tank(p: Vector3, r: float, skip := {}) -> bool:
	_look_round()
	for t: Array in _tanks:
		if not skip.has(t[0]) and (t[1] as AABB).grow(r).has_point(p):
			return true
	return false


## Who stands on the field, and where: looked up once a frame, a spot is asked
## about a hundred times.
func _look_round() -> void:
	var now := Engine.get_process_frames()
	if now == _looked:
		return
	_looked = now
	_crowd.clear()
	_tanks.clear()
	for uid in view._units:
		var v: Dictionary = view._units[uid]
		var there := is_instance_valid(v.rig)
		if there and v.rig is CityView.TankRig:
			_tanks.append([uid, (v.rig as CityView.TankRig).box()])
		if v.get("fallen", false) or not is_instance_valid(v.node) or not (v.node as Node3D).visible:
			continue
		var k: float = (v.rig as Node3D).scale.y if there else 1.0
		var wide: bool = there and v.rig is MissionView.ProjectorRig
		var at: Vector3 = (v.node as Node3D).position
		_crowd.append([uid, at, at.y + (4.4 if wide else 2.3 * k), 2.3 if wide else 0.5 * k])


## Is a ball of radius r at p touching anything: the ground, a wall or crate
## on the grid, a standing unit (skip: uids left out), or scenery?
func blocked(p: Vector3, r: float, skip := {}) -> bool:
	if p.y - r < view.ground_height(p.x, p.z) + 0.15:
		return true
	if _hits_field(p, r, true) or _hits_tank(p, r, skip):
		return true
	if view.trenches() != null and view.solid.touches(p, r, -r, r):
		return true                      # (the earth beside a trench, the bags on its lip)
	_look_round()
	for o: Array in _crowd:
		if p.y - r <= float(o[2]) and Vector2(p.x - o[1].x, p.z - o[1].z).length() < float(o[3]) + r and not skip.has(o[0]):
			return true
	return _hits_scenery(p, r)


## The grid: walls at the height they were built (compound walls, the cut
## walls of a ship's deck), crates and rocks at about chest height.
func _hits_field(p: Vector3, r: float, crates: bool) -> bool:
	if _grid.is_empty():
		return false
	var cell := BattleView.CELL
	var gx := p.x / cell + (view.cols - 1) / 2.0
	var gz := p.z / cell + (view.rows - 1) / 2.0
	var reach := r / cell + 0.5
	for cx in range(floori(gx - reach), ceili(gx + reach) + 1):
		for cz in range(floori(gz - reach), ceili(gz + reach) + 1):
			if cx < 0 or cz < 0 or cx >= view.cols or cz >= view.rows:
				continue
			var kind := int(_grid[cx][cz])
			if kind == 0 or (kind == 1 and not crates):
				continue
			var c := Vector2i(cx, cz)
			var top := _cell_top(c, kind)
			var mid := view.cell_pos(c)
			if p.y - r > mid.y + top:
				continue
			var dx := maxf(absf(p.x - mid.x) - cell * 0.5, 0.0)
			var dz := maxf(absf(p.z - mid.z) - cell * 0.5, 0.0)
			if dx * dx + dz * dz < r * r:
				return true
	return false


func _cell_top(c: Vector2i, kind: int) -> float:
	if kind == 1:
		return 1.25 if view._cover.has(c) else 0.0
	if not view._deck.is_empty():
		return ShipDeck.CUT + 0.05
	if view._compound_cells.has(c):
		return view._wall_h(view._compound_cells, c) + 0.1
	return 3.2


func _hits_scenery(p: Vector3, r: float) -> bool:
	if not _boxed:
		_box_up()
	for b in _boxes:
		var box: AABB = b
		if box.grow(r).has_point(p):
			return true
	return false


## The box of every piece of scenery that could be near a camera: cover,
## rocks, plants, props, buildings, the gunship. Left out: anything flat
## (floor plates, decals), anything that spans most of the field (the ground,
## merged walls: the grid answers for those) and anything tagged aim_skip.
func _box_up() -> void:
	_boxed = true
	_boxes = []
	if view._scenery == null or not is_instance_valid(view._scenery):
		return
	var half := Vector2(view.cols, view.rows) * BattleView.CELL * 0.5
	var field := half.x * half.y * 4.0
	var found := []
	_collect(view._scenery, found)
	for f in found:
		var box: AABB = f
		if box.size.y < 0.3 or box.size.x * box.size.z > field * 0.45:
			continue
		if box.position.x > half.x + 8.0 or box.end.x < -half.x - 8.0 or box.position.z > half.y + 8.0 or box.end.z < -half.y - 8.0:
			continue
		_boxes.append(box)


func _collect(n: Node, out: Array) -> void:
	if n.has_meta("aim_skip") or (n is Node3D and not (n as Node3D).visible):
		return
	if n is MeshInstance3D and (n as MeshInstance3D).mesh != null:
		var mi := n as MeshInstance3D
		var box: AABB = mi.global_transform * mi.get_aabb()
		# A ship's deck is built from whole room modules drawn with the roof
		# and upper walls sliced away: their boxes say nothing useful, and
		# the grid already knows where the (cut) walls and the crates are.
		var mat: Material = mi.material_override
		if mat == null and mi.mesh.get_surface_count() > 0:
			mat = mi.get_active_material(0)
		if not (mat is ShaderMaterial and (mat as ShaderMaterial).get_shader_parameter("cut") != null):
			out.append(box)
	for c in n.get_children():
		_collect(c, out)


# ================================================================ the way there

## The curve from where the camera is to where it is going: a gentle arc
## that comes down on the spot from above. Tested along its length; if
## something is in the way it arcs higher, and failing that it cuts.
func _plan_way() -> void:
	var a: Vector3 = _from.pos
	var b: Vector3 = _to.pos
	var span := a.distance_to(b)
	for lift in [0.12, 0.3, 0.55]:
		_bend = a.lerp(b, 0.5) + Vector3(0.0, span * float(lift), 0.0)
		if _way_clear(a, b):
			return
	# No clear way: a hard cut.
	_bend = a.lerp(b, 0.5)
	_dur = 0.0


func _way_clear(a: Vector3, b: Vector3) -> bool:
	# A test every 30 cm or so: nothing on a battlefield is thinner than that.
	var n := clampi(ceili((a.distance_to(_bend) + _bend.distance_to(b)) / 0.3), 16, 120)
	for i in range(1, n):
		var e := float(i) / n
		var p := a.lerp(_bend, e).lerp(_bend.lerp(b, e), e)
		if blocked(p, LENS * 0.8):
			return false
	return true


## Another droid: the camera swings round the shooter (never through him),
## the short way if it is clear, else the long way (up to ROUND_MOST), else a cut.
func _plan_round(axis: Vector3) -> void:
	var a: Vector3 = _from.pos
	var b: Vector3 = _to.pos
	var a0 := atan2(a.x - axis.x, a.z - axis.z)
	var a1 := atan2(b.x - axis.x, b.z - axis.z)
	var short := a0 + angle_difference(a0, a1)
	var long := short - signf(short - a0) * TAU if absf(short - a0) > 0.01 else short
	var r0 := Vector2(a.x - axis.x, a.z - axis.z).length()
	var r1 := Vector2(b.x - axis.x, b.z - axis.z).length()
	for to in [short, long] if absf(long - a0) < ROUND_MOST else [short]:
		_round = {"axis": axis, "a0": a0, "a1": float(to), "r0": r0, "r1": r1, "y0": a.y, "y1": b.y}
		var clear := true
		var steps := clampi(ceili(absf(float(to) - a0) * maxf(r0, r1) / 0.3), 16, 120)
		for i in range(1, steps):
			var e := float(i) / steps
			var ang := lerpf(a0, float(to), e)
			var r := lerpf(r0, r1, e)
			if blocked(Vector3(axis.x + sin(ang) * r, lerpf(a.y, b.y, e), axis.z + cos(ang) * r), LENS * 0.8):
				clear = false
				break
		if clear:
			if not is_equal_approx(float(to), short):
				_dur = SWAP_TIME * 1.5
			return
	_round = {}
	_bend = a.lerp(b, 0.5)
	_dur = 0.0


# ================================================================ pointing at things

## The unit under the mouse while the camera is down here (its tile), or
## (-1, -1). The tactical view picks tiles off the ground; from behind a
## shoulder that would pick the tile behind whatever you point at.
func pick(screen: Vector2) -> Vector2i:
	var cam := view.camera
	var best := Vector2i(-1, -1)
	var best_score := INF
	for uid in view._units:
		var v: Dictionary = view._units[uid]
		if v.get("fallen", false) or not is_instance_valid(v.node) or not (v.node as Node3D).visible:
			continue
		if not _u.is_empty() and uid == _u.t.uid:
			continue      # (the man whose shoulder this is fills half the screen)
		var at: Vector3 = (v.node as Node3D).global_position
		if cam.is_position_behind(at + Vector3(0.0, 1.0, 0.0)):
			continue
		var feet := cam.unproject_position(at)
		var top := cam.unproject_position(at + Vector3(0.0, 2.0, 0.0))
		var wide := maxf(absf(feet.y - top.y) * 0.28, 14.0)
		var off := absf(screen.x - (feet.x + top.x) * 0.5) / wide
		if screen.y < top.y - 8.0 or screen.y > feet.y + 8.0 or off > 1.0:
			continue
		# Droids first: down here you are choosing what to shoot. Then
		# whoever's middle the mouse is nearest to.
		var score := off + (0.0 if not v.rig is TrooperRig else 2.0)
		if score < best_score:
			best_score = score
			best = Vector2i(roundi(at.x / BattleView.CELL + (view.cols - 1) / 2.0), roundi(at.z / BattleView.CELL + (view.rows - 1) / 2.0))
	return best
