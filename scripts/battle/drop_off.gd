class_name DropOff
extends Node3D
## The landing: a ground battle opens with the gunship coming down to hover
## beside the field in her own dust, the detachment jumping out of her door and
## running to their places, and her climbing away. The battle's camera watches
## from low on the ground, then lifts to where the fight is played from. A click
## or a key skips it.
##
## The jump: every man plays the rifle set's own (crouch, launch, tuck, landing:
## assets/anims/loco.res) on this clock, his hips fly the arc a thrown thing
## flies from the sill to the ground, his boots are held to the deck until they
## leave it and to the ground from the moment they meet it, and his run starts at
## the pace his landing leaves him and plays as fast as his feet go. They leave
## four ways (STYLES) and two at a time, one from each half of the door.
##
## The run: three ways of carrying a rifle to their tiles (CARRY), each at its own
## pace, and every one has it up as he stops.
##
## The ride down: six ways (ABOARD: four of them on a strap from her roof, the
## rifle hanging or upright in the other hand), each turned his own way and at his
## own place in his standing clip, and two jump with it in one hand still (SOLO).
##
## So that it doesn't stutter, the ride's loader holds the landing at its start
## behind the white for a few frames and has every part of it drawn once (hold,
## rehearse, release): nothing is drawn for the first time where it is seen.
##
## It runs after the clones' AnimationPlayers, so it can read how each is
## posed this frame. Everything is placed from the clock, so skipping is
## jumping to the end.

signal finished

const BACK := 8.4             ## her middle, metres behind the field's edge
const FLOOR_UP := 0.95        ## how high her bay floor hovers over the ground
const T_DOWN := 2.4           ## seconds until she is down and hovering
const GRAVITY := 9.8
const RUN_SPEED := 5.0        ## metres a second
const RUN_UP := 0.55          ## seconds he takes to get up to his full pace
const BRAKE := 0.7            ## seconds his last strides take to bring him down from it
const BRAKE_LONG := 1.3       ## ... at the most, when he has a turn to make in them
const TURN_EARLY := 2.2       ## and he is slowing this many metres before that turn
const V_END := 0.45           ## what is left of it as his last boot goes down (m/s)
## How they leave her, by the order they go:
##   post   he rides in with a hand on the door post's handle, his rifle in
##          the other, and steps off the sill holding it until his arm is
##          straight (kneeling or crouched, it is out of his reach)
##   hop    down on a knee at the sill with his rifle up, then a standing jump
##   leap   from further back: two or three running steps and off the edge
##   vault  a knee and a hand on the deck, leaning on it, and he drops off
##          beside it
const STYLES := ["post", "hop", "leap", "vault", "leap", "hop", "leap", "hop"]
## How each carries his rifle on the run to his tile:
##   up     at his shoulder, as he would fire it: the short quick steps of a
##          man covering the others
##   port   across his chest in both hands, at a sprint
##   trail  in one hand at his side, his other arm swinging: a plain run (the
##          two who had a hand on her as they left have it in one already)
## Whichever it is, it is up as he stops. The ones who leap off her at a run
## come down with it up, in the short steps they left her deck in. An
## officer's pistol is always up.
const CARRY := ["trail", "port", "up", "trail", "up", "port", "up", "port"]
## ... the clip that is, and how fast he runs with it (metres a second).
const CARRIES := {
	"up": {"clip": "run_forward", "pace": 5.0},
	"port": {"clip": "sprint_forward", "pace": 5.8},
	"trail": {"clip": "act/run", "pace": 4.6},
}
## Which way a trailed rifle points (his own space: its muzzle down and a
## little ahead of him), and how far it swings with his arm.
const TRAIL := Vector3(0.05, -0.9, 0.38)
const TRAIL_SWING := 0.9
## How each rides her down, before his turn to go:
##   post    at the forward door post with a hand on its handle (STYLES)
##   kneel   the first out: on a knee at the sill, rifle up over the ground
##   ready   on his feet, rifle in both hands at his chest
##   easy    on his feet, rifle held low in front of him
##   low     a hand on a strap, the rifle hanging in the other, muzzle at the deck
##   high    a hand on a strap, the rifle upright at his shoulder
## A hand leaves its strap as he sets off, and the rifle comes into both.
const ABOARD := ["post", "kneel", "ready", "low", "high", "low", "easy", "high"]
## What each stands in meanwhile (a man on a strap stands upright, not braced).
const WAITS := {"easy": "hub/rifle_idle", "low": "hub/unarmed_idle", "high": "hub/unarmed_idle"}
## Who goes out with it in the one hand still, his other arm out for balance.
const SOLO := [false, false, false, false, true, false, false, true]
## How far each is turned from square to her door as he waits (degrees, to
## his left), and how far into the standing clip he is: no two alike.
const FACE := [0.0, 0.0, -12.0, 16.0, 9.0, -20.0, 24.0, -7.0]
## A hand on a strap: where the fist is from his feet (his own space: x his
## left, z ahead). The strap hangs from her roof straight above it.
const STRAP_HAND := Vector3(0.28, 1.74, 0.26)
## His gun hand from that shoulder, and which way the rifle points in it.
const LOW_HAND := Vector3(-0.01, -0.5, 0.17)
const LOW_WAY := Vector3(0.03, -0.82, 0.57)
const HIGH_HAND := Vector3(-0.07, -0.2, 0.22)
const HIGH_WAY := Vector3(-0.12, 0.88, 0.45)
## The free arm of a man who jumps with his rifle in one hand: down at his
## side while he is aboard, out from his shoulder in the air.
const FREE_DOWN := Vector3(0.1, -0.5, 0.1)
const FREE_OUT := Vector3(0.28, -0.27, 0.2)
## When each leaves the sill, seconds after she is down: two at a time.
const GO := [0.62, 0.3, 1.05, 1.36, 1.9, 2.12, 2.72, 2.98]
## For each: how hard he pushes off upward and outward (metres a second), how
## much of his running pace he has as his boots come down and how long they
## stay where they landed before he moves off (a man who jumps from a stand
## lands on both feet and stays there while his knees take it; a man who
## leaps lands running), and how fast his landing plays.
const EXITS := {
	"post": {"up": 0.0, "out": 2.2, "carry": 0.03, "stay": 0.12, "down": 0.9},
	"hop": {"up": 1.25, "out": 2.3, "carry": 0.04, "stay": 0.1, "down": 1.0},
	"leap": {"up": 1.5, "out": 3.7, "carry": 0.6, "stay": 0.0, "down": 1.0},
	"vault": {"up": 0.35, "out": 2.5, "carry": 0.03, "stay": 0.12, "down": 0.95},
}
## The clips' own marks, measured on a 1.8 m clone (ztest/clipm): seconds into
## jump_up at which his boots leave what he stands on; seconds into jump_down
## at which they meet the
## ground, and at which he starts up out of it into his run.
const UP_OFF := 0.33
## Its crouch is at its deepest at UP_LOW, and gets there in a tenth of a
## second, which is quicker than a man can fall: that part is played at
## UP_SLOW of its speed. A man who jumps from a stand starts it UP_PREP
## before his boots leave; one who is down on a knee comes up into its
## crouch over KNEE_UP and goes from there.
const UP_LOW := 0.115
const UP_SLOW := 0.3
const UP_PREP := 0.598
const KNEE_UP := 0.2
const DOWN_ON := 0.31
const DOWN_GO := 0.47
## How high his hips are over what he stands on (1.8 m clone): as he leaves it
## off a jump, down on a knee, and as his boots meet the ground.
const HIP_OFF := 0.86
const HIP_STEP := 0.78        ## (as he steps off it at a walk)
## The post man's one step off the edge, in the walk clips: from where its
## feet are as he stands (left ahead) to his right boot swinging out over
## the edge (seconds of clip), and the ground that step covers (1.8 m).
const STEPS := {"walk_forward": [0.38, 0.7], "pistol/walk": [0.24, 0.49]}
const STEP_LONG := 0.55
const HIP_KNEEL := 0.41
const HIP_ON := 0.83
## The run clips' marks (1.8 m clone): how long one is (two strides), the
## ground their feet cover in a second of clip, when each boot strikes it and
## how much of the clip it is then down for, how high his hips are as it
## strikes (a leaper comes down in his run), and the moment his left boot
## reaches out to end the run on (and how far ahead of him its toe is then).
## "flown": a long stride with both boots well off the ground between its
## steps (see _plan_run); for those the boot's whole time down is given, toe
## and all, each boot's own pace over the ground (they were recorded off a
## man, and his two legs are not the same), and how far ahead of him and to
## his left his right toe is as it strikes.
const RUNS := {
	"run_forward": {"cycle": 0.5, "v": 4.6, "left": 0.19, "right": 0.46, "plant": 0.14, "off": 0.34, "hip": 0.79, "stop": 0.18, "toe": 0.68},
	"pistol/run": {"cycle": 0.5, "v": 4.7, "left": 0.16, "right": 0.42, "plant": 0.14, "off": 0.3, "hip": 0.83, "stop": 0.12, "toe": 0.515},
	"sprint_forward": {"cycle": 0.5, "v": 6.75, "left": 0.2, "right": 0.45, "plant": 0.135, "off": 0.29, "hip": 0.83, "stop": 0.18, "toe": 0.544, "flown": true, "vl": 6.77, "vr": 6.49, "toe_r": 0.444, "toe_rx": -0.06},
	"act/run": {"cycle": 0.7, "v": 4.0, "left": 0.255, "right": 0.6, "plant": 0.165, "off": 0.39, "hip": 0.87, "stop": 0.21, "toe": 0.494, "flown": true, "vl": 4.06, "vr": 4.42, "toe_r": 0.474, "toe_rx": -0.08},
}
## A flown stride's time in the air plays at the clip's own speed, and up to
## this much quicker the slower he is going (shorter, quicker steps). Worked
## out this many times a second.
const QUICK := 0.35
const STEP_HZ := 120.0
## A man in a flown run does not end it reaching a boot out of the air: he
## brakes on his right boot and steps through onto his left, his hips coming
## on this far over the right one (metres, 1.8 m) as he goes down on a knee
## or stands. Where the stances have that boot's toe (to his left, ahead):
## it is wider than his run's, so his hips go over to the left as well. His
## last metres are straight at the enemy, so that boot is not turned on.
const LUNGE := 0.25
const LUNGE_STAND := 0.2
const END_TOE_R := {"idle_crouching_aiming": Vector2(-0.207, -0.33), "idle_aiming": Vector2(-0.269, -0.119)}
const RUN_IN := 1.5
## The leg he is standing on folds under him early in that change, and his
## hips go by its boot: so he still has this much pace as it starts (metres a
## second: down on a knee, standing), and the stance comes in evenly.
const LUNGE_V := 1.35
const LUNGE_V_STAND := 1.0
const LUNGE_IN := 1.0
## ... and he sets off from his landing on a boot that is under him: this far
## through its time on the ground, at the least and at the most.
const SET_OFF := [0.15, 0.65]
## Room a running man needs to each side of his line (metres).
const SHOULDERS := 0.45
## No two men on the ground come nearer than this (metres, hips to hips).
const KEEP_OFF := 0.8
## How a man ends his run, by the order they go: down on a knee with his rifle
## up, or standing with it at his shoulder. Both come off the left boot: that
## is where the stance they end in has it (how far ahead its toe is, 1.8 m).
const ENDS := ["kneel", "kneel", "stand", "kneel", "stand", "kneel", "kneel", "stand"]
const END_TOE := {"idle_crouching_aiming": 0.505, "idle_aiming": 0.49, "pistol/kneel": 0.56, "pistol/idle": 0.51}
const END_KNEEL := 0.42       ## seconds from that boot going down to his knee being on the ground
const END_STAND := 0.36
const END_HOLD := 0.08        ## (how slowly his run plays on under the change, so its feet stay where they are)
const RISE := 0.6             ## seconds a kneeling man takes to stand as the camera lifts
## His knees take the landing. The clip's own are not enough (it was recorded
## off a small jump; this one is a metre down, and he meets the ground at
## four or five metres a second): his hips go on down at the speed they
## arrive at and are braked the way a sprung weight is, at their lowest after
## GIVE_TIME seconds, and his knees are bent by whatever that takes.
const GIVE_TIME := 0.17
## A man whose place is in a trench (Mimban) runs at it from behind and goes in
## over the back of it: he pushes off this far short of the middle of his tile
## (metres), this hard upward, and comes down this far short of it. The rest is
## the jump off her sill again, on this clock: he falls, his knees take it, and
## he comes up to the front wall with his rifle over it in PIT_RISE seconds.
const PIT_OFF := BattleView.CELL * 0.5 + 0.4
const PIT_UP := 0.9
const PIT_ON := 0.12
const PIT_RISE := 0.75
## ... and the camera is out in front of the trench by then, so they come at it
## and drop in with her climbing away behind them: tiles from the trench, and
## across from the middle of it (the first of these where nothing is in the way).
const PIT_CAM := [Vector2i(4, 3), Vector2i(4, 4), Vector2i(5, 2), Vector2i(3, 4), Vector2i(5, 4), Vector2i(4, -3), Vector2i(3, 2), Vector2i(3, -4)]
## The ground the walk covers in a second at its own speed.
const WALK_CLIP := 1.85
const KNEEL := 0.62           ## how long before he goes a post or vault man gets down on his knee
## What an officer with a pistol plays instead (the rifle set's jump serves both).
const PISTOL := {"idle": "pistol/idle", "idle_aiming": "pistol/idle", "walk_forward": "pistol/walk", "run_forward": "pistol/run",
	"idle_crouching": "pistol/kneel", "idle_crouching_aiming": "pistol/kneel"}
## Where her forward door post's handle is to a hand (her own space), and how
## far aft of it the man holding it stands.
const POST := Vector3(1.04, CineLaat.FLOOR + 1.4, -0.47)
const POST_STAND := 0.47
const LIFT := 2.6             ## how long her climb away is watched
const CAM_RISE := 1.9         ## the camera's lift back to the battle view
## Where the detachment stands in the bay, first out first: (x, z) in her own
## space (nose -Z, starboard +X). They leave by the starboard door.
const SPOTS := [[0.95, 0.4], [0.95, 1.4], [0.42, 0.9], [0.4, 1.9], [-0.12, 0.35], [-0.12, 1.4], [-0.66, 0.9], [-0.66, 1.9]]
const DOOR_X := 1.34
const DOOR_Z := [0.15, 1.65]

var view: Node3D              # the BattleView
var ship: Node3D
var playing := false
var time := 0.0
var length := 0.0
var _men: Array = []          # one per man: see begin()
var _hover := Vector3.ZERO    # where she sits when she is down
var _from := Vector3.ZERO     # where she comes from
var _door := Vector3.ZERO     # the ground under her door sill
var _t_lift := 0.0
var _t_rise := 0.0
var _cam_a := Vector3.ZERO
var _cam_b := Vector3.ZERO
var _pan_to := Vector3.ZERO
var _t_pit := INF             # when it cuts to the trench
var _cam_c := Vector3.ZERO
var _aim_c := Vector3.ZERO
var _dust: Array = []         # [mesh, material, angle, phase, speed]
var _lamp: OmniLight3D
var _dug: Trenches            # the field's trenches, or null
var _wind: AudioStreamPlayer
var _said := {}
## The landing that is playing. LaatLoader holds it behind the white for a
## few frames (hold, rehearse, release).
static var current: DropOff
var held := false             ## waiting at its start: nothing moves, nothing sounds
var _quiet := false           # rehearsing: no sounds, no voices
var _sounding := false
var _kick := Color.WHITE      # the dust a boot kicks up here
var _thick := 0.74            # how much one of her clouds hides at most


func _init() -> void:
	# After the clones' clips have played, so a jump can be laid over them.
	process_priority = 10


## Where she comes down beside a field of cols x rows tiles, for a
## detachment whose places average `mean_z` across it: {x, z} of her middle.
static func zone(cols: int, rows: int, cell: float, mean_z: float) -> Dictionary:
	var hx := cols * cell * 0.5
	var hz := rows * cell * 0.5
	return {"x": -hx - BACK, "z": clampf(mean_z - 0.9, -hz + 3.0, hz - 3.5), "edge": -hx}


## Is p inside the ground she needs clear (her own shadow, the run to the
## field, and where the camera sits)?
static func keep_clear(lz: Dictionary, p: Vector3, margin := 0.0) -> bool:
	if lz.is_empty():
		return false
	return p.x > float(lz.x) - 9.5 - margin and p.x < float(lz.edge) + 0.3 + margin \
		and p.z > float(lz.z) - 10.0 - margin and p.z < float(lz.z) + 11.0 + margin


## The ground to level for her: {c, half} as Terrain's pads have it.
static func pad(lz: Dictionary) -> Dictionary:
	var lo := float(lz.x) - 9.5
	var hi := float(lz.edge) - 0.5
	return {"c": Vector2((lo + hi) * 0.5, float(lz.z) + 0.5), "half": Vector2((hi - lo) * 0.5, 10.5)}


## Start the landing for `units` (the battle's) on `v`'s field. `free` says
## whether a tile can be run across. False if there is nothing to play.
func begin(v: Node3D, units: Array, lz: Dictionary, free: Callable) -> bool:
	view = v
	var model := Models.load_model(CineLaat.MODELS)
	if model == null or lz.is_empty():
		return false
	_dug = view.rules.trench if view.rules != null else null
	if _dug != null:
		# (Nobody runs through a trench, and into his own only at the end.)
		var level := free
		free = func(c: Vector2i) -> bool: return not _dug.has(c) and bool(level.call(c))
	var mine := []
	for u in units:
		if u.side != Game.REPUBLIC or u.get("aground", false):     # (who was down there already)
			continue
		var e: Dictionary = view._units.get(u.t.uid, {})
		if e.is_empty() or not (e.rig is TrooperRig):
			continue
		mine.append({"v": e, "u": u, "at": u.cell, "cell": view.cell_pos(u.cell), "pit": _dug != null and _dug.has(u.cell) and bool(free.call(u.cell + Vector2i.LEFT))})
	if mine.is_empty():
		model.free()
		return false

	ship = Node3D.new()
	ship.add_child(model)
	var n := 0
	for at in CineLaat.NOZZLES:
		n += 1
		ship.add_child(CineKit.engine(at, CineLaat.NOZZLE_R, Color(0.62, 0.84, 1.0), float(n) * 2.3, CineLaat.NOZZLE_FIRE))
	# Her own lights, as on the ride down: by the world's sky.
	CineWeather.lights(ship, CineWeather.look(CineWeather.look_for(String(view.get("_planet")))))
	# The bay's lamp, green: go.
	_lamp = OmniLight3D.new()
	_lamp.position = Vector3(0, CineLaat.ROOF - 0.25, 1.2)
	_lamp.omni_range = 3.6
	_lamp.light_energy = 0.6
	_lamp.light_color = Color(0.3, 1.0, 0.4)
	_lamp.shadow_enabled = false
	ship.add_child(_lamp)
	add_child(ship)

	var sill_x := float(lz.x) + DOOR_X
	var ground: float = view.ground_height(sill_x + 1.6, float(lz.z) + 0.9)
	_hover = Vector3(float(lz.x), ground + FLOOR_UP - CineLaat.FLOOR, float(lz.z))
	_t_lift = INF             # (until the men are planned: she hovers)
	_from = _hover + Vector3(-8.0, 17.0, 34.0)
	_door = Vector3(sill_x, ground, float(lz.z) + 0.9)

	# The ones with the furthest to run jump first.
	mine.sort_custom(func(a, b): return (a.cell as Vector3).distance_squared_to(_door) > (b.cell as Vector3).distance_squared_to(_door))
	# (One or two men: no one rides the door post, they jump.)
	var slots: Array = range(mini(mine.size(), SPOTS.size()))
	if mine.size() < 3:
		slots = [1, 2].slice(0, mine.size())
	var first := float(GO[slots[0]])
	for s in slots:
		first = minf(first, float(GO[s]))
	var last_land := 0.0
	var last_arrive := 0.0
	var mid := Vector3.ZERO
	# They are planned in the order they go. Nobody comes down on a man, runs
	# through one or over the place one is kneeling: a man who would is held
	# at the door a moment longer, or runs round.
	var order: Array = range(slots.size())
	order.sort_custom(func(a, b): return float(GO[slots[a]]) < float(GO[slots[b]]))
	for k in order:
		var m: Dictionary = mine[k]
		m["i"] = k
		var wait := 0.0
		var avoid := {}
		var best := {}
		var best_room := -1.0
		for attempt in 14:
			_plan(m, slots[k], first, wait, float(lz.edge), free, avoid)
			var hit := _meets(m)
			if float(hit.room) > best_room:
				best_room = float(hit.room)
				best = m.duplicate()
			if hit.man == null:
				break
			var other: Dictionary = hit.man
			if float(hit.t) >= float(other.t_arrive) and other.at != m.at and not avoid.has(other.at):
				avoid[other.at] = true
			else:
				wait += 0.15
		if best_room >= 0.0 and float(_meets(m).room) < best_room:
			m.merge(best, true)
		_men.append(m)
	_men.sort_custom(func(a, b): return int(a.i) < int(b.i))
	for m in _men:
		var e: Dictionary = m.v
		last_land = maxf(last_land, float(m.t_land))
		last_arrive = maxf(last_arrive, float(m.t_arrive))
		mid += m.cell as Vector3
		e.label.visible = false
		e.ring.visible = false
	mid /= float(_men.size())
	_hang_straps()
	_t_lift = last_land + 0.3
	_t_rise = maxf(last_land + 0.7, last_arrive - 1.0)
	var pits := _men.filter(func(m): return m.pit)
	if not pits.is_empty():
		var first_in := INF
		for m in pits:
			first_in = minf(first_in, float(m.t_land) + float(m.t_stop))
		_t_pit = maxf(last_land + 0.3, first_in - 1.1)
		_t_rise = maxf(last_arrive - 0.5, _t_pit + 1.2)
		_front_of_trench(pits)
	length = maxf(_t_rise + CAM_RISE, last_arrive + 0.9)
	for m in _men:
		# The kneeling ones stand as the camera lifts, not all at one moment.
		m["t_up"] = maxf(length - RISE - 0.42 + 0.3 * fposmod(float(m.i) * 0.618, 1.0), float(m.t_arrive) + 0.3)

	# The cameras, both on the cleared ground between her and the field:
	# one off her nose to watch her come down, one low in front of her door.
	_cam_a = Vector3(float(lz.x) + 6.6, 0.0, float(lz.z) - 7.2)
	_cam_a.y = view.ground_height(_cam_a.x, _cam_a.z) + 1.3
	_cam_b = Vector3(_door.x + 5.2, 0.0, _lane(_door.x + 5.2))
	_cam_b.y = view.ground_height(_cam_b.x, _cam_b.z) + 0.55
	_pan_to = Vector3(float(lz.edge) + 1.6, ground + 1.0, lerpf(_door.z, mid.z, 0.6))
	_make_dust()
	playing = true
	time = 0.0
	current = self
	_apply(0.0)
	return true


## Wait at the start. The white of the ride is still on the screen:
## rehearse() shows it the landing to come, release() lets her come down.
func hold() -> void:
	held = true


## The first drawing of anything is slow (its shader is made then, and that
## was the stutter as she came down and as the first men jumped). So while
## the screen is white, every part of the landing is drawn once: call this
## each frame with 0, 1, 2... and it puts the scene at a moment of the
## landing (her dust up, the bay from the door, men in the air and landing,
## the run, the camera lifting to the battle's own view with the men's names
## and rings) without a sound. False when there is no more to show: it is
## back at its start then.
func rehearse(i: int) -> bool:
	if not playing or not held:
		return false
	var first := length
	for m in _men:
		first = minf(first, float(m.t_land))
	var at := [T_DOWN - 0.3, T_DOWN + 0.5, first + 0.05, first + 0.6, lerpf(first, _t_rise, 0.6),
		_t_rise + CAM_RISE * 0.5, length - 0.05]
	if i > at.size():
		return false
	_quiet = true
	if i < at.size():
		_apply(float(at[i]))
	else:
		_rewind()
	_quiet = false
	return true


## Go: the landing starts from its first frame.
func release() -> void:
	if held:
		held = false
		_rewind()


# Back to the start, with nothing left of a rehearsal.
func _rewind() -> void:
	for m in _men:
		var e: Dictionary = m.v
		m.erase("foot")
		m["lead"] = Vector3.ZERO
		e.label.visible = false
		e.ring.visible = false
	_said.clear()
	time = 0.0
	_apply(0.0)


## The straps in her bay, as on the ride down (CineLaat.Straps keeps each in
## the fist of the man who holds it): one over every place, held or not.
func _hang_straps() -> void:
	var straps := CineLaat.Straps.new()
	straps.ship = ship
	var held := {}
	for m in _men:
		held[int(m.slot)] = true
		if String(m.aboard) in ["low", "high"]:
			var st := CineLaat._strap(straps)
			var hand: Vector3 = m.strap_at
			st["rig"] = (m.v as Dictionary).rig
			st["anchor"] = Vector3(hand.x, CineLaat.ROOF, hand.z)
			st["hand"] = hand
			straps.holds.append(st)
			m["strap"] = st
	for i in SPOTS.size():
		if held.has(i) and String(ABOARD[i]) in ["low", "high"]:
			continue
		if STYLES[i] == "post":
			continue
		var at := Vector3(float(SPOTS[i][0]), 0.0, float(SPOTS[i][1])) + Basis(Vector3.UP, PI / 2 + deg_to_rad(float(FACE[i]))) * STRAP_HAND
		var sp := CineLaat._strap(straps)
		sp["anchor"] = Vector3(at.x, CineLaat.ROOF, at.z)
		sp["phase"] = float(i) * 2.4 + 0.7
		sp["len"] = CineLaat.ROOF - CineLaat.FLOOR - STRAP_HAND.y      # (as long as the ones in a hand)
		straps.spare.append(sp)
	ship.add_child(straps)      # (after us in the tree: it follows their hands)


## One man's part worked out: how he leaves her, where he comes down, his run
## to his tile. `wait` holds him back at the door that long; `avoid` is tiles
## he has to run round (a man is already kneeling there).
func _plan(m: Dictionary, slot: int, first: float, wait: float, edge: float, free: Callable, avoid: Dictionary, plain := false) -> void:
	var e: Dictionary = m.v
	var spot: Array = SPOTS[slot]
	var style: String = STYLES[slot]
	var how: Dictionary = EXITS[style]
	var kh := (e.rig as TrooperRig).height() / 1.8
	m["style"] = style
	m["kh"] = kh
	m["slot"] = slot
	m["spot"] = Vector3(float(spot[0]), CineLaat.FLOOR, float(spot[1]))
	# (An officer has a pistol: he waits as he did.)
	m["aboard"] = String(ABOARD[slot]) if not (e.rig as TrooperRig).sidearm else ("post" if style == "post" else "ready")
	m["solo"] = bool(SOLO[slot]) and not (e.rig as TrooperRig).sidearm and (e.rig as TrooperRig).gun == ""
	m["face"] = deg_to_rad(float(FACE[slot]))
	m["strap_at"] = (m.spot as Vector3) + Basis(Vector3.UP, PI / 2 + float(m.face)) * (STRAP_HAND * kh)
	# (The forward end of the door is kept for the man with a hand on its post.)
	m["sill"] = Vector3(DOOR_X, CineLaat.FLOOR, clampf(float(spot[1]), float(DOOR_Z[0]) + 0.55, float(DOOR_Z[1])))
	if style == "post":
		m["sill"] = Vector3(DOOR_X - 0.04, CineLaat.FLOOR, POST.z + POST_STAND)
		m["spot"] = (m.sill as Vector3) - Vector3(STEP_LONG * kh, 0.0, 0.0)
		m["step"] = STEPS.get(_clip(e.rig, "walk_forward"), STEPS["walk_forward"])
	# No two go in step: each is a few hundredths early or late.
	m["t_out"] = T_DOWN + 0.3 + (float(GO[slot]) - first) + 0.05 * sin(float(slot) * 12.9898 + 4.1) + wait
	m["wait"] = wait
	var t_out: float = m.t_out
	var cell: Vector3 = m.cell
	var out: Vector3 = _ship_at(t_out) * (m.sill as Vector3)
	m["out"] = out
	# Off the sill at `up` metres a second: his hips fall from where they
	# are as he leaves it to where they are as his boots meet the ground.
	# (A leaper's run through her bay is the short-stepped one whatever he
	# carries on the ground: he has a stride or two of deck.)
	var deck_clip := _clip(e.rig, "run_forward")
	var held: String = CARRY[slot]
	if held == "trail":
		# (Nobody trails anything longer or heavier than a carbine.)
		held = {"dc15a": "port", "z6": "up"}.get((e.rig as TrooperRig).gun, held)
	elif held == "up" and (e.rig as TrooperRig).gun == "twin":
		held = "trail"               # (no rifle to turn his shoulders for: see Fighter._runs)
	var run_clip := deck_clip
	var pace := RUN_SPEED
	if not plain and style != "leap" and run_clip == "run_forward" and (e.rig as TrooperRig).has_clip(String(CARRIES[held].clip)):
		run_clip = CARRIES[held].clip
		pace = CARRIES[held].pace
	else:
		held = "up"
	var marks: Dictionary = RUNS.get(run_clip, RUNS["run_forward"])
	var deck: Dictionary = RUNS.get(deck_clip, RUNS["run_forward"])
	m["held"] = held
	m["pace"] = pace
	var up: float = how.up
	var hip_out := (HIP_KNEEL if style == "vault" else (HIP_STEP if style == "post" else HIP_OFF)) * kh
	var reach := float(how.out) * 0.6
	var land := Vector3.ZERO
	var air := 0.5
	for pass_n in 2:
		land = Vector3(out.x + reach, 0.0, out.z + clampf((cell.z - out.z) * 0.14, -0.8, 0.8) * reach / 1.95)
		land.y = view.ground_height(land.x, land.z)
		var fall := maxf(out.y + hip_out - land.y - (float(marks.hip) if style == "leap" else HIP_ON) * kh, 0.05)
		air = (up + sqrt(up * up + 2.0 * GRAVITY * fall)) / GRAVITY
		reach = float(how.out) * air
	m["land"] = land
	m["up"] = up
	m["air"] = air
	m["hip_out"] = out.y + hip_out
	m["t_land"] = t_out + air
	# How fast his hips are coming down as his boots meet the ground (a man
	# who lands running rolls on over his boot, and takes less of it in
	# his knees), and how high they are then.
	m["sink"] = (GRAVITY * air - up) * (0.8 if style == "leap" else 1.0)
	m["h_on"] = (float(marks.hip) if style == "leap" else HIP_ON) * kh
	# His landing clip, timed so that its boots come down when he does.
	var down: float = how.down
	m["down"] = down
	m["t_dn"] = maxf(float(m.t_land) - DOWN_ON / down, t_out + 0.02)
	m["dn_from"] = DOWN_ON - (float(m.t_land) - float(m.t_dn)) * down
	m["t_go"] = float(m.t_land) + (DOWN_GO - DOWN_ON) / down
	if style == "leap":
		m["t_go"] = float(m.t_land) + 0.04
	# Getting to the sill: a leaper comes at a run and does not stop, the
	# others walk up and are there before they go.
	var way := ((m.sill as Vector3) - (m.spot as Vector3)).length()
	m["way"] = way
	if style == "leap":
		m["t_move"] = t_out - 2.0 * way / float(how.out)
		m["t_there"] = t_out
		# (His run is blended in over the deck he covers in his first quarter
		# of a second: he gathers way, he isn't set going.)
		m["up_blend"] = maxf(way * pow(minf(0.25 * float(how.out) / (2.0 * way), 1.0), 2.0) / (float(deck.v) * kh), 0.004)
	elif style == "post":
		m["t_move"] = t_out - (float(m.step[1]) - float(m.step[0]))        # (he rides in at the door, a hand on its post)
		m["t_there"] = t_out
	else:
		var ready := t_out - (UP_PREP if style == "hop" else KNEEL + 0.25)
		if slot < 2:
			ready = minf(ready, T_DOWN - 1.3)     # (the front two are at the door as she comes down)
		m["t_there"] = ready
		m["t_move"] = ready - maxf(way / (WALK_CLIP * 0.85), 0.4)
	var open := func(c: Vector2i) -> bool: return not avoid.has(c) and bool(free.call(c))
	var curve := _route(land, m.at + Vector2i.LEFT if m.pit else m.at, edge, open)
	m["kneels"] = ENDS[slot] == "kneel" and not m.pit
	m["end_clip"] = _clip(e.rig, "idle_crouching_aiming" if m.kneels else "idle_aiming")
	if m.pit or bool(marks.get("flown", false)):
		# Long strides: his last metres are straight at the enemy (see LUNGE)
		# where that keeps him clear of cover, and end where the stance he
		# stops in has his hips. (Straight at his trench as well.)
		var stance: Vector2 = END_TOE_R.get(m.end_clip, Vector2(-0.2, -0.2))
		var n_last := curve.point_count - 1
		var end_at := Vector3(cell.x - PIT_OFF, 0.0, cell.z) if m.pit else Vector3(cell.x, 0.0, cell.z + (float(marks.toe_rx) - stance.x) * kh)
		var room := end_at.distance_to(curve.get_point_position(n_last - 1))
		var was := curve.get_point_in(n_last)
		curve.set_point_position(n_last, end_at)
		for h in [minf(2.4, room * 0.45), minf(1.3, room * 0.4), minf(0.7, room * 0.3)]:
			curve.set_point_in(n_last, Vector3(-h, 0.0, 0.0))
			if _open(curve, open):
				break
			curve.set_point_in(n_last, was)
	m["curve"] = curve
	m["len"] = curve.get_baked_length()
	m["carry"] = float(how.carry)
	m["stay"] = float(how.stay)
	m["run_clip"] = run_clip
	m["deck_clip"] = deck_clip
	m["beat0"] = 1.0 / (float(deck.v) * kh)
	m["run_off"] = float(deck.off)
	# A man with a turn to make in his last strides is slowing for it by then:
	# nobody takes a corner flat out a stride short of where he stops.
	var brake := BRAKE * maxf(pace / RUN_SPEED, 1.0)
	var brake0 := brake
	var whole: float = m.len
	var back := 0.5
	while back < minf(4.0, whole - 1.0):
		var here := curve.sample_baked(whole - back, true)
		var d0 := here - curve.sample_baked(whole - back - 0.6, true)
		var d1 := curve.sample_baked(minf(whole - back + 0.6, whole), true) - here
		if d0.length() > 0.01 and d1.length() > 0.01 and absf(d0.angle_to(d1)) > deg_to_rad(20.0):
			brake = clampf(2.0 * (back + TURN_EARLY) / (pace + V_END), brake0, BRAKE_LONG)
		back += 0.3
	m["brake"] = brake
	if not _plan_run(m, marks):
		# (Too short a run for those strides to come out even: his rifle
		# stays up, and he takes it in the short ones.)
		_plan(m, slot, first, wait, edge, free, avoid, true)
		return
	m["t_arrive"] = float(m.t_land) + float(m.run)
	var ahead := curve.sample_baked(minf(0.8, float(m.len)), true) - curve.sample_baked(0.0, true)
	m["yaw_go"] = atan2(ahead.x, ahead.z) if ahead.length() > 0.05 else PI / 2


## Where his boots are on the ground at `t`, or null while he is still aboard
## or well up in the air. (Near enough: for keeping the men off each other.)
func _where(m: Dictionary, t: float) -> Variant:
	var t_land: float = m.t_land
	if t < t_land - 0.2:
		return null
	if t < t_land:
		var u := (t - float(m.t_out)) / float(m.air)
		var p: Vector3 = (m.out as Vector3).lerp(m.land, u)
		return Vector3(p.x, 0.0, p.z)
	var since := t - t_land
	if since >= float(m.t_stop):
		var c: Vector3 = m.cell
		return Vector3(c.x, 0.0, c.z)
	return (m.curve as Curve3D).sample_baked(minf(_run_at(m, since).x, float(m.d_run)), true)


## Does he get too close to a man already planned? The nearest he comes to
## one (`room`, metres), and the first he comes within KEEP_OFF of, and when.
func _meets(m: Dictionary) -> Dictionary:
	var out := {"man": null, "t": 0.0, "room": INF}
	var t := float(m.t_land) - 0.2
	var until := float(m.t_arrive) + 0.1
	for other in _men:
		until = maxf(until, float(other.t_arrive) + 0.1)
	while t < until:
		var p: Variant = _where(m, t)
		if p != null:
			for other in _men:
				var q: Variant = _where(other, t)
				if q == null:
					continue
				var d := (p as Vector3).distance_to(q)
				if d < float(out.room):
					out.room = d
				if d < KEEP_OFF and out.man == null:
					out.man = other
					out.t = t
		t += 0.04
	return out


## His run from where he lands to his tile: in from the edge along a free
## row, round whatever cover stands on the first tiles.
func _route(land: Vector3, to: Vector2i, edge: float, free: Callable) -> Curve3D:
	# Breadth first from his tile back to any free tile of the first column.
	var came := {to: to}
	var queue: Array[Vector2i] = [to]
	var entry := Vector2i(-1, -1)
	while not queue.is_empty():
		var c: Vector2i = queue.pop_front()
		if c.x == 0:
			entry = c
			break
		for d in [Vector2i(-1, 0), Vector2i(0, -1), Vector2i(0, 1), Vector2i(1, 0)]:
			var nb: Vector2i = c + d
			if nb.x < 0 or nb.x > 9 or came.has(nb) or not free.call(nb):
				continue
			came[nb] = c
			queue.append(nb)
	var pts: Array[Vector3] = [land]
	if entry.x == 0:
		var first: Vector3 = view.cell_pos(entry)
		pts.append(Vector3(edge - 1.1, 0.0, first.z))
		var c := entry
		while c != to:
			pts.append(view.cell_pos(c))
			c = came[c]
	pts.append(view.cell_pos(to))
	# A man doesn't run from tile to tile and square his corners: he runs
	# straight for the furthest point of his way he has a clear line to.
	# (Where he does have to turn he turns as little as he can: any point
	# of his way will do for it, not only the middles of its tiles.)
	var fine: Array[Vector3] = [pts[0]]
	for k in range(1, pts.size()):
		var steps := maxi(int(ceil(pts[k - 1].distance_to(pts[k]) / 0.6)), 1)
		for q in range(1, steps + 1):
			fine.append(pts[k - 1].lerp(pts[k], float(q) / steps))
	var way: Array[Vector3] = [fine[0]]
	var i := 0
	while i < fine.size() - 1:
		var j := fine.size() - 1
		while j > i + 1 and not _clear(fine[i], fine[j], free):
			j -= 1
		way.append(fine[j])
		i = j
	# (And the same looking back from his tile, which takes the last of the
	# slack out of it.)
	var k2 := way.size() - 1
	while k2 > 1:
		var back := k2 - 2
		while back > 0 and _clear(way[back - 1], way[k2], free):
			back -= 1
		if _clear(way[back], way[k2], free):
			for drop_n in k2 - back - 1:
				way.remove_at(back + 1)
			k2 = back
		else:
			k2 -= 1
	# (Drawn tight, like a line pulled round the cover in his way.)
	for pass_n in 10:
		var moved := false
		for k in range(1, way.size() - 1):
			var mid := (way[k - 1] + way[k + 1]) * 0.5
			for f in [0.5, 0.25, 0.1]:
				var c2 := way[k].lerp(mid, f)
				if c2.distance_to(way[k]) > 0.04 and _clear(way[k - 1], c2, free) and _clear(c2, way[k + 1], free):
					way[k] = c2
					moved = true
					break
		if not moved:
			break
	var k3 := 1
	while k3 < way.size() - 1:
		if _clear(way[k3 - 1], way[k3 + 1], free):
			way.remove_at(k3)
		else:
			k3 += 1
	# A turn he can't get out of he takes as wide as the ground lets him:
	# he starts it early and comes out of it late.
	var wide: Array[Vector3] = [way[0]]
	for k in range(1, way.size() - 1):
		var c := way[k]
		var a := way[k - 1]
		var b := way[k + 1]
		var room_a := c.distance_to(a) * 0.5
		var room_b := c.distance_to(b) * (0.75 if k == way.size() - 2 else 0.5)
		var cut := false
		for r in [3.0, 2.4, 1.8, 1.3, 0.9, 0.6]:
			var ra := minf(r, room_a)
			var rb := minf(r, room_b)
			if minf(ra, rb) < 0.5:
				break
			var from := c + (a - c).normalized() * ra
			var to_b := c + (b - c).normalized() * rb
			if _clear(from, to_b, free):
				wide.append(from)
				wide.append(to_b)
				cut = true
				break
		if not cut:
			wide.append(c)
	wide.append(way[way.size() - 1])
	var curve := Curve3D.new()
	for p in wide:
		curve.add_point(Vector3(p.x, 0.0, p.z))
	var last := curve.point_count - 1
	for k in curve.point_count:
		var here := curve.get_point_position(k)
		var a := curve.get_point_position(maxi(k - 1, 0))
		var b := curve.get_point_position(mini(k + 1, last))
		# (He rounds a corner he has to take, but not so wide that it takes
		# him off his clear line.)
		var room := minf(here.distance_to(a) if k > 0 else INF, here.distance_to(b) if k < last else INF)
		var d := (b - a) * 0.24
		d = d.limit_length(minf(room * 0.34, 1.5))
		if k == 0:
			d = Vector3(minf(1.2, room * 0.4), 0, 0)
		curve.set_point_in(k, -d)
		curve.set_point_out(k, d)
	return curve


## Is the end of a route clear, as it curves in: its last three metres?
func _open(curve: Curve3D, free: Callable) -> bool:
	var whole := curve.get_baked_length()
	var d := maxf(whole - 3.0, 0.0)
	var a := curve.sample_baked(d, true)
	while d < whole:
		d = minf(d + 0.3, whole)
		var b := curve.sample_baked(d, true)
		if not _clear(a, b, free):
			return false
		a = b
	return true


## Can he run straight from `a` to `b`: is every tile his shoulders pass over
## free? (Off the near edge of the field is the landing ground: all free.)
func _clear(a: Vector3, b: Vector3, free: Callable) -> bool:
	var along := Vector3(b.x - a.x, 0.0, b.z - a.z)
	var n := int(ceil(along.length() / 0.3))
	if n == 0:
		return true
	var side := Vector3(-along.z, 0.0, along.x).normalized() * SHOULDERS
	for k in n + 1:
		var p := a.lerp(b, float(k) / n)
		for s in [-1.0, 0.0, 1.0]:
			var q: Vector3 = p + side * s
			var c := Vector2i(roundi(q.x / BattleView.CELL + (int(view.cols) - 1) / 2.0), roundi(q.z / BattleView.CELL + (int(view.rows) - 1) / 2.0))
			if c.x >= 0 and not free.call(c):
				return false
	return true


## Where the camera stands to see them drop into their trench.
func _front_of_trench(pits: Array) -> void:
	var mid := Vector3.ZERO
	for m in pits:
		mid += (m.cell as Vector3) / pits.size()
	var c := Vector2i(roundi(mid.x / BattleView.CELL + (int(view.cols) - 1) / 2.0), roundi(mid.z / BattleView.CELL + (int(view.rows) - 1) / 2.0))
	var at: Vector2i = c + PIT_CAM[0]
	for off in PIT_CAM:
		var near := range(9).map(func(k): return c + off + Vector2i(k % 3 - 1, k / 3 - 1))
		if near.all(func(q): return bool(view._run_free(q)) and not _dug.has(q)):
			at = c + off
			break
	_cam_c = view.cell_pos(at)
	_cam_c.y += 1.9
	_aim_c = mid + Vector3(-1.2, 1.0, signf(at.y - c.y) * -0.6)


## A place across the run for the low camera where nobody runs over it.
func _lane(x: float) -> float:
	var lanes := []
	for m in _men:
		var curve: Curve3D = m.curve
		var best := INF
		var z := _door.z
		for k in 24:
			var p := curve.sample_baked(float(m.len) * k / 23.0)
			if absf(p.x - x) < best:
				best = absf(p.x - x)
				z = p.z
		lanes.append(z)
	var pick := _door.z + 2.0
	var score := -INF
	for k in range(-7, 8):
		var z := _door.z + k * 0.5
		var room := 1.6
		for l in lanes:
			room = minf(room, absf(z - float(l)))
		var s := room - absf(float(k) - 4.0) * 0.04
		if s > score:
			score = s
			pick = z
	return pick


func _make_dust() -> void:
	var b: Dictionary = Terrain.biome(view._planet)
	var ground := Color(String((b.ground as Array)[1]))
	var sun := Color(String(b.get("sun", "ffffff")))
	var lit := ground.lerp(sun, 0.35)
	var shade := ground.darkened(0.3)
	# (Off wet ground it is spray: paler, and the colour of the air.)
	var g: Dictionary = Terrain.GROUND.get(Terrain.biome_key(view._planet), {})
	var wet := clampf(maxf(float(g.get("mire", 0.0)), float(g.get("wet", 0.0))), 0.0, 1.0)
	var grey := lit.get_luminance()
	var pale := maxf(grey, 0.68)
	lit = lit.lerp(Color(pale, pale, pale), 0.7 * wet)
	shade = shade.lerp(Color(grey, grey, grey) * 0.6, 0.7 * wet)
	_thick = lerpf(0.74, 0.68, wet)
	_kick = Color(lit.r, lit.g, lit.b, 0.5)
	# (And all of it takes the light there is: a puff by itself, BattleFx.light.
	# Dry dust only how much of it: the sun's colour is in it already.)
	var light: Color = view.fx.light
	var top := minf(maxf(light.r, maxf(light.g, light.b)), 1.0)
	light = Color(top, top, top).lerp(light, wet)
	lit *= light
	shade *= light
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var tex := CineLaat.noise()
	for i in 44:
		var m := MeshInstance3D.new()
		m.mesh = CineKit.quad()
		var mat := CineKit.shader_mat(CineLaat.PUFF_SHADER, {"noise": tex, "seed": Vector2(rng.randf(), rng.randf()),
			"alpha": 0.0, "near": 2.4, "lit": lit, "shade": shade})
		m.material_override = mat
		m.extra_cull_margin = 12.0
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(m)
		_dust.append([m, mat, rng.randf() * TAU, rng.randf(), rng.randf_range(0.75, 1.25)])


func _process(delta: float) -> void:
	if not playing or held:
		return
	if not _sounding:
		_sounding = true
		Sfx.play("laat_pass", -3.0 + Sfx.duck(true))
		_wind = Sfx.loop("laat_out", self, -30.0)
	time += minf(delta, 0.05)
	if time >= length:
		_finish()
		return
	_apply(time)


func skip() -> void:
	if playing:
		_finish()


static func _ease(u: float, from: float, to: float) -> float:
	return smoothstep(0.0, 1.0, clampf((u - from) / maxf(to - from, 0.0001), 0.0, 1.0))


## The run from his landing to his tile, worked out once. His boots stay
## where they came down for `stay` seconds, he moves off at `carry` of his
## pace and is up to it RUN_UP later (gathering way as a man does, not as a
## cart is pushed), his last strides brake him (BRAKE) and the last of them
## puts his left boot down ahead of him: on that he goes down on his knee, or
## brings his other foot up and stands. His run clip is played by the ground
## he has covered, not by the clock, so a boot that is down stays where it is
## at any pace, and counted back from that last boot, so it is the left.
func _plan_run(m: Dictionary, marks: Dictionary) -> bool:
	var kh: float = m.kh
	var end := END_KNEEL if m.kneels else END_STAND
	var reach := maxf(float(marks.toe) - float(END_TOE.get(m.end_clip, 0.5)), 0.05) * kh    # how far his hips come on over that boot
	var v_end := minf(V_END, 1.1 * reach / end)
	var stop: float = marks.stop
	var flown := bool(marks.get("flown", false))
	var aside := 0.0
	m["last"] = 0.0
	if flown:
		reach = (LUNGE if m.kneels else LUNGE_STAND) * kh
		v_end = (LUNGE_V if m.kneels else LUNGE_V_STAND) * kh
		# (His right boot is where the stance has it once his hips have come
		# on that far: so this is how far through its time down he stops.)
		var stance: Vector2 = END_TOE_R.get(m.end_clip, Vector2(-0.2, -0.2))
		var gone := (float(marks.toe_r) - stance.y - reach / kh) / float(marks.vr)
		stop = float(marks.right) + clampf(gone, 0.1 * float(marks.plant), 0.9 * float(marks.plant))
		aside = (float(marks.toe_rx) - stance.x) * kh
		m["last"] = float(marks.vr) * (stop - float(marks.right)) * kh       # the ground he covers on that boot
	m["over"] = Vector3(reach, 0.0, -aside)
	if m.pit:
		# (No stopping: off his left boot and over the edge, as fast as the
		# fall gives him time to get to the middle of his tile.)
		var cell: Vector3 = m.cell
		m["pit_hip"] = view.ground_height(cell.x - PIT_OFF, cell.z) + float(marks.hip) * kh
		var fall := maxf(float(m.pit_hip) - cell.y - HIP_ON * kh, 0.05)
		m["pit_air"] = (PIT_UP + sqrt(PIT_UP * PIT_UP + 2.0 * GRAVITY * fall)) / GRAVITY
		reach = 0.04
		v_end = (PIT_OFF - PIT_ON) / float(m.pit_air)
		end = float(m.pit_air) + PIT_RISE
		stop = float(marks.left) + 0.8 * float(marks.plant)
		m["last"] = 0.0
		m["over"] = Vector3(PIT_OFF + reach, 0.0, 0.0)
	var d_run := maxf(float(m.len) - reach, 0.0)
	var cv := float(m.carry) * float(m.pace)
	var stay: float = m.stay
	var top: float = m.pace
	var brake: float = m.brake
	var fixed := cv * stay + RUN_UP * (cv + top) * 0.5 + brake * (top + v_end) * 0.5
	var cruise := 0.0
	var fit := 1.0
	if d_run >= fixed:
		cruise = (d_run - fixed) / top
	else:
		# (No room to get up to it: as fast as the ground there is allows.)
		top = maxf((d_run - cv * stay - RUN_UP * cv * 0.5 - brake * v_end * 0.5) / ((RUN_UP + brake) * 0.5), v_end)
		fit = d_run / maxf(cv * stay + RUN_UP * (cv + top) * 0.5 + brake * (top + v_end) * 0.5, 0.01)
	m["top"] = top
	m["fit"] = fit
	m["v_end"] = v_end
	m["reach"] = reach
	m["d_run"] = d_run
	m["t_brake"] = stay + RUN_UP + cruise
	m["t_stop"] = stay + RUN_UP + cruise + brake
	m["end"] = end
	m["run"] = float(m.t_stop) + end
	# His feet: seconds of clip for each metre, and where in it he lands. A
	# leaper lands on a boot's strike, so his stride is let out or taken in a
	# little to fit a whole number of them into the ground he has.
	var v_clip := float(marks.v) * kh
	var beat := 1.0
	var cycle: float = marks.cycle
	m["cycle"] = cycle
	m["plant"] = float(marks.plant)
	m["boot"] = ""
	if m.style == "leap" and d_run > 2.0:
		var steps := d_run / v_clip
		var off := INF
		for side in ["l", "r"]:
			var strike := float(marks.left if side == "l" else marks.right)
			var want := fposmod((stop if m.pit else float(marks.stop)) - strike, cycle)
			var n := roundf((steps - want) / cycle)
			var b := (want + cycle * n) / steps
			if absf(b - 1.0) < off and b > 0.8 and b < 1.25:
				off = absf(b - 1.0)
				beat = b
				m["boot"] = side
	m["beat"] = beat / v_clip
	m["fitb"] = beat
	m["strikes"] = [float(marks.left), float(marks.right)]
	m["run_stop"] = stop
	# (That boot is down for `plant` of the clip: until he has covered this
	# much ground.)
	m["t_off"] = 0.0
	m["lead"] = Vector3.ZERO
	if m.boot != "":
		var since := 0.0
		while since < 0.6 and _run_at(m, since).x / v_clip < float(marks.plant) + 0.01:
			since += 0.01
		m["t_off"] = since
	# A sprint or a plain run has long strides, both boots off the ground for
	# a good part of each. Played by the ground covered alone, a man getting
	# under way would hang in the air between his first steps: so only a boot
	# that is down is played by the ground under it, and the time between
	# boots by the clock. Counted back from his last boot, as the others are,
	# and that time in the air let out or taken in a little until he sets
	# off from his landing on a boot that is under him.
	m["steps"] = PackedFloat64Array()
	if flown:
		var n := int(ceil((float(m.t_stop) - stay) * STEP_HZ))
		var speeds := PackedFloat64Array()
		speeds.resize(n + 1)
		for j in range(1, n + 1):
			speeds[j] = _run_at(m, maxf(float(m.t_stop) - (float(j) - 0.5) / STEP_HZ, 0.0)).y
		var left: float = marks.left
		var right: float = marks.right
		var plant: float = marks.plant
		var beat_l := 1.0 / (float(marks.vl) * kh * STEP_HZ)
		var beat_r := 1.0 / (float(marks.vr) * kh * STEP_HZ)
		var pace: float = m.pace
		var tab := PackedFloat64Array()
		tab.resize(n + 1)
		var found := false
		for attempt in 21:
			# (1, then a little either side of it, further each time.)
			var k := 1.0 + 0.03 * float((attempt + 1) / 2) * (1.0 if attempt % 2 == 1 else -1.0)
			var ph := stop
			tab[0] = ph
			for j in range(1, n + 1):
				var v := speeds[j]
				if fposmod(ph - left, cycle) < plant:
					ph -= v * beat_l
				elif fposmod(ph - right, cycle) < plant:
					ph -= v * beat_r
				else:
					ph -= k * (1.0 + QUICK * (1.0 - clampf(v / pace, 0.0, 1.0))) / STEP_HZ
				tab[j] = ph
			var dl := fposmod(ph - left, cycle) / plant
			var dr := fposmod(ph - right, cycle) / plant
			if (dl >= float(SET_OFF[0]) and dl <= float(SET_OFF[1])) or (dr >= float(SET_OFF[0]) and dr <= float(SET_OFF[1])):
				found = true
				m["flight"] = k
				break
		if not found:
			return false
		m["steps"] = tab
	# (A change of clip takes as long as the clip it changes to is slow: his
	# run is blended in over the clip he plays in the first fifth of a second
	# of it.)
	var go := float(m.t_go) - float(m.t_land)
	if flown:
		m["go_blend"] = maxf(_steps_at(m, go + 0.22).x - _steps_at(m, go).x, 0.004)
	else:
		m["go_blend"] = maxf((_run_at(m, go + 0.22).x - _run_at(m, go).x) * float(m.beat), 0.004)
	return true


## Where a flown run's clip is `since` seconds after landing, and how fast it
## is playing: (seconds of clip, clip seconds a second).
static func _steps_at(m: Dictionary, since: float) -> Vector2:
	var tab: PackedFloat64Array = m.steps
	var x := clampf((float(m.t_stop) - since) * STEP_HZ, 0.0, float(tab.size()) - 1.001)
	var j := int(x)
	return Vector2(lerpf(tab[j], tab[j + 1], x - float(j)), (tab[j] - tab[j + 1]) * STEP_HZ)


## A leaper's stride is let out or taken in to fit his ground, but a boot
## that is down has to go back under him at the pace of the ground or it
## skates: so all of the change is made while both his boots are in the air,
## as a runner lengthens a stride. `lin` is where the clip would be with the
## change spread evenly; this gives where it is, and how fast against that.
static func _stride(m: Dictionary, lin: float) -> Vector2:
	var b: float = m.fitb
	if absf(b - 1.0) < 0.004:
		return Vector2(lin, 1.0)
	var strikes: Array = m.strikes
	var cycle: float = m.cycle
	var l := lin - fposmod(lin - float(strikes[0]), cycle)
	var r := lin - fposmod(lin - float(strikes[1]), cycle)
	var from := maxf(l, r)                          # the boot that struck last
	var h := minf(l, r) + cycle - from              # ... until the other does
	var u := lin - from
	var down := minf(float(m.plant), h * 0.65)
	if u < down * b:
		return Vector2(from + u / b, 1.0 / b)
	var k := (h - down) / maxf(h - down * b, 0.01)
	return Vector2(from + down + (u - down * b) * k, k)


## Where he is along it `since` seconds after landing, and how fast he is
## going: (metres, metres a second).
static func _run_at(m: Dictionary, since: float) -> Vector2:
	var cv := float(m.carry) * float(m.pace)
	var stay: float = m.stay
	var top: float = m.top
	var fit: float = m.fit
	var v_end: float = m.v_end
	var t_brake: float = m.t_brake
	var t_stop: float = m.t_stop
	if since < stay:
		return Vector2(cv * since, cv) * fit
	var d := cv * stay
	if since < stay + RUN_UP:
		var s := (since - stay) / RUN_UP
		return Vector2(d + RUN_UP * (cv * s + (top - cv) * (s * s * s - 0.5 * s * s * s * s)), cv + (top - cv) * (3.0 * s * s - 2.0 * s * s * s)) * fit
	d += RUN_UP * (cv + top) * 0.5
	if since < t_brake:
		return Vector2(d + top * (since - stay - RUN_UP), top) * fit
	d += top * (t_brake - stay - RUN_UP)
	if since < t_stop:
		var brake: float = m.brake
		var s := (since - t_brake) / brake
		return Vector2(d + brake * (top * s + (v_end - top) * (s * s * s - 0.5 * s * s * s * s)), top + (v_end - top) * (3.0 * s * s - 2.0 * s * s * s)) * fit
	var u := clampf((since - t_stop) / float(m.end), 0.0, 1.0)
	var a := v_end * float(m.end) / float(m.reach)
	return Vector2(float(m.d_run) + float(m.reach) * _settle(u, a), float(m.reach) * _settle_rate(u, a) / float(m.end))


## The last of it, 0 to 1 as u goes 0 to 1: it starts at `a` times its mean
## speed (what his run has left) and eases to a stop. His hips come on over
## his boot by this, and the stance he ends in is blended in by it, so the
## boot does not move.
static func _settle(u: float, a: float) -> float:
	return a * (u * u * u - 2.0 * u * u + u) + 3.0 * u * u - 2.0 * u * u * u


static func _settle_rate(u: float, a: float) -> float:
	return a * (3.0 * u * u - 4.0 * u + 1.0) + 6.0 * u * (1.0 - u)


## Where she is at `t`: down out of the sky, hovering, away.
func _ship_at(t: float) -> Transform3D:
	var bob := Vector3(0.04 * sin(t * 1.3), 0.07 * sin(t * 2.1) + 0.03 * sin(t * 3.7 + 1.0), 0.0)
	var pitch := 0.0
	var roll := 1.3 * sin(t * 1.3 + 0.5)
	var at := _hover
	if t < T_DOWN:
		var u := 1.0 - pow(1.0 - t / T_DOWN, 2.6)
		at = _from.lerp(_hover, u)
		at.y = lerpf(_from.y, _hover.y, 1.0 - pow(1.0 - t / T_DOWN, 2.0))
		pitch = 13.0 * sin(clampf(t / T_DOWN, 0.0, 1.0) * PI) * (1.0 - 0.5 * t / T_DOWN)     # nose up as she brakes
		roll += 5.0 * (1.0 - u)
	elif t >= _t_lift:
		var w := (t - _t_lift) / LIFT
		at = _hover + Vector3(-6.0 * w * w, 17.0 * pow(w, 1.9), -46.0 * pow(w, 2.3))
		pitch = lerpf(0.0, -9.0, _ease(w, 0.05, 0.5))
		roll += -16.0 * _ease(w, 0.15, 0.8)
	return Transform3D(Basis.from_euler(Vector3(deg_to_rad(pitch), 0.0, deg_to_rad(roll))), at + bob)


func _apply(t: float) -> void:
	# ---- the gunship
	var X := _ship_at(t)
	ship.transform = X
	CineWeather.lights_frame(ship, t)
	if not _said.has("lift") and t >= _t_lift:
		_said["lift"] = true
		if not _quiet:
			Sfx.play("laat_pass", -6.0 + Sfx.duck(true))

	# ---- the detachment
	for m in _men:
		_man(m, t, X)

	# ---- her dust
	var low := clampf(1.0 - (ship.position.y - _hover.y) / 9.0, 0.0, 1.0)
	low = low * low * _ease(t, 0.5, 1.6)
	if _wind != null:
		_wind.volume_db = lerpf(-28.0, -4.0, clampf(1.0 - (ship.position.y - _hover.y) / 16.0, 0.0, 1.0)) + Sfx.duck()
	var under := Vector3(ship.position.x, _door.y, ship.position.z + 1.0)
	for d in _dust:
		var mesh: MeshInstance3D = d[0]
		var life := fposmod(t * 0.4 * float(d[4]) + float(d[3]), 1.0)
		var out := 2.0 + 10.5 * (1.0 - pow(1.0 - life, 1.7))
		var ang: float = d[2]
		# It rolls out along the ground from under her and lifts as it thins.
		mesh.position = under + Vector3(cos(ang) * out, 0.25 + 1.7 * life * life + 0.5 * float(d[3]), sin(ang) * out * 1.15)
		var size := 2.4 + 6.5 * life
		mesh.scale = Vector3(size, size * 0.6, 1.0)
		(d[1] as ShaderMaterial).set_shader_parameter("alpha", _thick * low * sin(life * PI))
		if view.mire != null and low > 0.0:
			(d[1] as ShaderMaterial).set_shader_parameter("veil", view.mire.veil(view.camera.global_position, mesh.global_position))

	# ---- the camera
	var cam: Camera3D = view.camera
	var cut := T_DOWN - 0.25
	var door_at := Vector3(_door.x - 0.2, _door.y + FLOOR_UP + 1.15, _door.z)
	var shake := 0.012 * low
	var rattle := Vector3(sin(t * 31.0) + sin(t * 17.3), sin(t * 27.0) + sin(t * 13.1), 0.0) * shake
	if t < cut:
		cam.fov = lerpf(46.0, 40.0, t / cut)
		var eye := _cam_a + Vector3(0.0, 0.0, 0.6) * (t / cut)
		cam.look_at_from_position(eye, ship.position + Vector3(0.6, -1.1, 0.4) + rattle * 6.0, Vector3.UP)
	else:
		var pan := _ease(t, T_DOWN + 0.6, maxf(minf(_t_rise, _t_pit + 1.5), T_DOWN + 1.2)) * 0.62
		var eye := _cam_b
		var aim := door_at.lerp(_pan_to, pan)
		var fov := 54.0
		if t >= _t_pit:
			var on := (t - _t_pit) / maxf(_t_rise - _t_pit, 0.1)
			eye = _cam_c + Vector3(0.0, 0.25, -0.5) * on
			aim = _aim_c
			fov = 48.0
		if t >= _t_rise:
			var w := _ease(t, _t_rise, _t_rise + CAM_RISE)
			var home := _home()
			var low_y := eye.y
			eye = eye.lerp(home, w)
			eye.y = lerpf(low_y, home.y, pow(w, 0.8))
			aim = aim.lerp(view._cam_target, w)
			fov = lerpf(fov, 45.0, w)
		cam.fov = fov
		cam.look_at_from_position(eye, aim + rattle * 4.0, Vector3.UP)


## The clip a man plays for `name`: an officer has his pistol's.
static func _clip(rig: TrooperRig, name: String) -> String:
	if rig.sidearm and PISTOL.has(name) and rig.has_clip(PISTOL[name]):
		return PISTOL[name]
	return name


## One man at `t`: where he is, what he plays, what his hands are on.
func _man(m: Dictionary, t: float, X: Transform3D) -> void:
	var e: Dictionary = m.v
	var node: Node3D = e.node
	var rig: TrooperRig = e.rig
	var style: String = m.style
	var t_out: float = m.t_out
	var t_land: float = m.t_land
	var t_move: float = m.t_move
	var t_there: float = m.t_there
	var t_over := t_land + float(m.t_stop)      # (off his last boot: onto his knee, or into his trench)
	var down: float = m.down
	var yaw := PI / 2            # facing out of her door, and the enemy
	var p: Vector3
	var stand := 0.0             # what his boots are on
	var pin := 1.0               # how firmly his lower boot is held to it
	var sunk := 0.0              # how far his knees have given under him (metres)
	rig.state = TrooperRig.IDLE
	# A hand on the door post or the deck: on as he gets down, off as he
	# drops away from it. His rifle is in the other hand a moment before
	# that hand leaves it, and until it is back.
	var hold := 0.0
	var single := 0.0
	var twist := 0.0             # (the vault man's turn toward the hand he has down)
	if style == "post":
		hold = 1.0 - TrooperRig.ease(t, t_out - 0.04, t_out + 0.14)
		single = 1.0 - TrooperRig.ease(t, t_out + 0.12, t_out + 0.4)
	elif style == "vault":
		hold = TrooperRig.ease(t, t_out - 0.5, t_out - 0.24) * (1.0 - TrooperRig.ease(t, t_out - 0.02, t_out + 0.14))
		twist = TrooperRig.ease(t, t_out - 0.55, t_out - 0.2) * (1.0 - TrooperRig.ease(t, t_out - 0.05, t_out + 0.32))
		single = TrooperRig.ease(t, t_out - KNEEL, t_out - 0.42) * (1.0 - TrooperRig.ease(t, t_out + 0.14, t_out + 0.4))

	if t < t_out:
		# ---- aboard
		var at: Vector3 = m.sill
		if t < t_move:
			at = m.spot
			var waits := String(WAITS.get(m.aboard, "idle"))
			rig.drive_to(waits if rig.has_clip(waits) else _clip(rig, "idle"), t + 0.3 + 1.37 * float(m.slot), 1.0, 0.3, 0.2)
		elif style == "leap":
			# From a stand to the pace he leaves at, and off the edge without a check.
			var u := (t - t_move) / maxf(t_out - t_move, 0.01)
			at = (m.spot as Vector3).lerp(m.sill, u * u)
			var pace := 2.0 * float(m.way) * u / maxf(t_out - t_move, 0.01)
			# His strides are counted back from the edge: his left boot comes
			# down a stride short of it, and he goes off that boot, at a run.
			var left := float(m.way) * (1.0 - u * u)
			rig.drive_to(m.deck_clip, float(m.run_off) - left * float(m.beat0), maxf(pace * float(m.beat0), 0.02), float(m.up_blend), 0.03)
		elif style == "post":
			# One step to the edge, and the next is into the air: his left
			# boot stays where it stood, his right swings out over the sill.
			var u := (t - t_move) / (t_out - t_move)
			at = (m.spot as Vector3).lerp(m.sill, pow(u, 1.25))
			rig.drive_to(_clip(rig, "walk_forward"), float(m.step[1]) - (t_out - t), 1.0, 0.1)
		elif t < t_there:
			var u := TrooperRig.ease(t, t_move, t_there)
			at = (m.spot as Vector3).lerp(m.sill, u)
			rig.drive(_clip(rig, "walk_forward"), clampf(float(m.way) / (t_there - t_move) / WALK_CLIP * 1.25, 0.6, 1.5), 0.2)
		elif style == "hop":
			var left := t_out - t                  # seconds until his boots leave
			var up := UP_OFF - UP_LOW              # (the push itself, at the clip's own speed)
			if t_out - UP_PREP - t_there > 0.5:
				# He has been waiting at the sill on a knee with his rifle up:
				# up into the crouch, and away.
				if left > up + KNEE_UP:
					rig.drive(_clip(rig, "idle_crouching_aiming"), 1.0, 0.3)
					rig.state = TrooperRig.CROUCH_AIM
				elif left > up:
					# (The crouch is all but held while he comes up into it,
					# slowly at first: a man does not leave his knee at speed.)
					var slow := 0.015 / KNEE_UP
					var on := 1.0 - (left - up) / KNEE_UP
					rig.drive_to("jump_up", UP_LOW - (left - up) * slow, slow * (0.3 + 1.4 * on), KNEE_UP * slow, 0.02)
				else:
					rig.drive_to("jump_up", UP_OFF - left, 1.0, 0.1)
			elif left > UP_PREP:
				rig.drive(_clip(rig, "idle_aiming"), 1.0, 0.2)
			elif left > up:
				rig.drive_to("jump_up", maxf(UP_LOW - (left - up) * UP_SLOW, 0.0), UP_SLOW, 0.12 * UP_SLOW, 0.03)      # down into his crouch
			else:
				rig.drive_to("jump_up", UP_OFF - left, 1.0, 0.1)
		else:
			# Vault: down on a knee at the edge before he goes.
			rig.drive(_clip(rig, "idle_crouching") if t >= t_out - KNEEL else _clip(rig, "idle"), 1.0, 0.38)
		if style == "vault":
			yaw += 0.42 * twist               # turned to the hand he has down
		# (Waiting, no two stand square to her door.)
		yaw += float(m.face) * (1.0 - TrooperRig.ease(t, t_move - 0.5, t_move + 0.15))
		if style == "leap":
			# (Running, his boots are both off her deck for a moment in each stride.)
			pin = 1.0 - TrooperRig.ease(t, t_move, t_move + 0.2) * (1.0 - TrooperRig.ease(t, t_out - 0.2, t_out - 0.08))
		p = X * at
		stand = p.y
	elif t < t_land:
		# ---- in the air: out and down, legs drawn up, then reaching for the ground
		var u := (t - t_out) / float(m.air)
		p = (m.out as Vector3).lerp(m.land, u)
		stand = (m.out as Vector3).y if u < 0.5 else (m.land as Vector3).y
		if style == "leap" and t >= t_land - 0.14:
			# He comes down in his stride: a boot strikes as he lands.
			var lands := _run_at(m, 0.0)
			var rate := lands.y * float(m.beat)
			var st := _stride(m, float(m.run_stop) - float(m.d_run) * float(m.beat) + (t - t_land) * rate)
			rig.drive_to(m.run_clip, st.x, rate * st.y, 0.13 * rate)
		elif style != "leap" and t >= float(m.t_dn):
			rig.drive_to("jump_down", float(m.dn_from) + (t - float(m.t_dn)) * down, down, 0.13)
		elif style == "hop" and t < t_out + 0.12:
			rig.drive_to("jump_up", UP_OFF + (t - t_out), 1.0, 0.1)
		else:
			rig.drive_to("jump_loop", t - t_out, 1.0, 0.14)
		yaw = lerp_angle(yaw + (0.42 * twist if style == "vault" else 0.0), float(m.yaw_go), 0.4 * TrooperRig.ease(u, 0.15, 1.0))
	elif m.pit and t >= t_over:
		# ---- over the edge of his trench, down into it, and up to the front wall
		var since := t - t_over
		var air: float = m.pit_air
		var cell: Vector3 = m.cell
		var off := cell - Vector3(PIT_OFF, 0.0, 0.0)
		var on := cell - Vector3(PIT_ON, 0.0, 0.0)
		p = off.lerp(on, since / air) if since < air else on.lerp(cell, TrooperRig.ease(since, air, air + PIT_RISE))
		stand = view.ground_height(off.x, off.z) if since < air * 0.5 else cell.y
		pin = 0.0 if since < air * 0.5 else 1.0
		if since < air - DOWN_ON:
			rig.drive_to("jump_loop", since, 1.0, 0.12)
		elif since < air + DOWN_GO - DOWN_ON:
			rig.drive_to("jump_down", since - air + DOWN_ON, 1.0, 0.13)
		elif t < length - 0.4:
			rig.drive(m.end_clip, 1.0, 0.4)
			rig.state = TrooperRig.AIM
		else:
			rig.drive("")
		if since >= air:
			sunk = _knees(rig, pin, HIP_ON * float(m.kh), GRAVITY * air - PIT_UP, since - air)
			if not _said.has("pit%d" % int(m.i)):
				_said["pit%d" % int(m.i)] = true
				if not _quiet:
					Sfx.play_at("boots_land", node, -6.0 + Sfx.duck(true, true), 0.1)
					view.fx.puff(p + Vector3(0.0, 0.08, 0.0), 5, _kick, 0.45, 0.9, 0.7)
		if t >= float(m.t_arrive):
			e.label.visible = t >= _t_rise
			e.ring.visible = t >= _t_rise
	else:
		# ---- down: his knees take it, and he comes up out of it into his run
		var since := t - t_land
		var curve: Curve3D = m.curve
		var came := lerp_angle(PI / 2, float(m.yaw_go), 0.4)
		var t_stop := t_land + float(m.t_stop)
		var ra := _run_at(m, since)
		var run := ra.x
		p = curve.sample_baked(minf(run, float(m.d_run)), true)
		# He ends it facing the enemy: his last strides bring him round, and
		# his hips come on over his last boot that way.
		var square := TrooperRig.ease(t, t_stop - BRAKE, t_stop)       # (in his last strides, however long he has been slowing)
		var short: Vector3 = (m.cell as Vector3) - (m.over as Vector3)
		if float(m.last) > 0.0:
			# (Long strides: he is square to them by the time his last boot
			# strikes, and it is not turned on.)
			var into := float(m.d_run) - float(m.last)
			square = TrooperRig.ease(run, into - RUN_IN, into)
		p = p.lerp(p + short - curve.sample_baked(float(m.d_run), true), square)
		var dir := curve.sample_baked(minf(run + 0.9, float(m.len)), true) - curve.sample_baked(maxf(run - 0.5, 0.0), true)
		if dir.length() > 0.01:
			yaw = lerp_angle(came, atan2(dir.x, dir.z), TrooperRig.ease(since, float(m.stay), float(m.stay) + 0.5))
		else:
			yaw = came
		yaw = lerp_angle(yaw, PI / 2, square)
		if t < t_stop:
			if style != "leap" and t < float(m.t_go):
				rig.drive_to("jump_down", float(m.dn_from) + (t - float(m.t_dn)) * down, down, 0.13)
			else:
				# (A leaper's hips have come on over his first boot as his knee
				# gave: he is that far ahead of his run, and gives it back over
				# the next strides, his feet keeping to the ground he covers.)
				if (m.steps as PackedFloat64Array).size() > 0:
					var st := _steps_at(m, since)
					rig.drive_to(m.run_clip, st.x, maxf(st.y, 0.02), float(m.go_blend), 0.03)
				else:
					var back := (m.lead as Vector3).length() * TrooperRig.ease(since, float(m.t_off), float(m.t_off) + 0.6)
					var st := _stride(m, float(m.run_stop) - (float(m.d_run) - run + back) * float(m.beat))
					rig.drive_to(m.run_clip, st.x, maxf(ra.y * float(m.beat) * st.y, 0.02), float(m.go_blend), 0.03)
		else:
			var u := (t - t_stop) / float(m.end)
			p = short + (m.over as Vector3) * _settle(clampf(u, 0.0, 1.0), float(m.v_end) * float(m.end) / float(m.reach))
			var t_up: float = m.t_up
			if t < t_up or not m.kneels:
				# Off his last boot: down on a knee with his rifle up, or his
				# other foot brought up and standing. (His run all but stops
				# under the change, or its feet would go on running.)
				var rate := END_HOLD * maxf(_settle_rate(u, LUNGE_IN if float(m.last) > 0.0 else float(m.v_end) * float(m.end) / float(m.reach)), 0.06) if u < 1.0 else 1.0
				if t < length - 0.4:
					rig.drive(m.end_clip, rate, END_HOLD * float(m.end))
					rig.state = TrooperRig.CROUCH_AIM if m.kneels else TrooperRig.AIM
				else:
					rig.drive("")
			else:
				# Up off his knee as the camera lifts.
				var w := (t - t_up) / RISE
				if w < 1.0:
					rig.drive(_clip(rig, "idle"), END_HOLD * maxf(6.0 * w * (1.0 - w), 0.06), END_HOLD * RISE)
				else:
					rig.drive("")
			if t >= float(m.t_arrive):
				# His name and ring wait until the camera lifts off the ground.
				e.label.visible = t >= _t_rise
				e.ring.visible = t >= _t_rise
		p.y = view.ground_height(p.x, p.z)
		stand = p.y
		pin = maxf(1.0 - TrooperRig.ease(t, float(m.t_go), float(m.t_go) + 0.3), TrooperRig.ease(t, t_stop + 0.08, t_stop + 0.3))
		var was := [rig.bone_pos("l_toe"), rig.bone_pos("r_toe")]
		sunk = _knees(rig, pin, float(m.h_on), float(m.sink), since)
		if sunk != 0.0:
			# A leaper's knee gives on a boot that is out ahead of him, which
			# draws it back under him: his hips go on over it instead, and it
			# stays where it came down.
			if m.boot != "" and since < float(m.t_off):
				var k := 0 if m.boot == "l" else 1
				var moved: Vector3 = rig.bone_pos(m.boot + "_toe") - (was[k] as Vector3)
				m["lead"] = Vector3(-moved.x, 0.0, -moved.z)
		if m.boot != "":
			p += (m.lead as Vector3) * (1.0 - TrooperRig.ease(since, float(m.t_off), float(m.t_off) + 0.6))
		if not _said.has(int(m.i)):
			_said[int(m.i)] = true
			if _quiet:
				# (A rehearsal: a speck of the dust, so that has been drawn too.)
				view.fx.puff(p + Vector3(0.0, 0.08, 0.0), 1, _kick, 0.03, 0.1, 0.15)
			else:
				Sfx.play_at("boots_land", node, -5.0 + Sfx.duck(true, true), 0.08)
				view.fx.puff(p + Vector3(0.0, 0.08, 0.0), 9, _kick, 0.55, 1.3, 0.9)
				if style == "leap" or int(m.i) % 3 == 1:
					view.grunt(m.u, "heave", -5.0)

	# A long-striding man ends on his right boot (see LUNGE): it stays where
	# it is, and his hips go wherever that takes them as the stance comes in,
	# until the last of it brings him onto his tile.
	if float(m.last) > 0.0 and t >= t_land + float(m.t_stop) and t < float(m.t_up):
		var toe := node.global_transform.affine_inverse() * rig.bone_pos("r_toe")
		var turned := Basis(Vector3.UP, yaw) * Vector3(toe.x, 0.0, toe.z)
		if not m.has("foot"):
			m["foot"] = Vector3(p.x, 0.0, p.z) + turned
		var u := (t - t_land - float(m.t_stop)) / float(m.end)
		var held: Vector3 = (m.foot as Vector3) - turned
		var home: Vector3 = m.cell
		# (The change of clip shows a frame late: he is eased onto it.)
		var on := TrooperRig.ease(u, 0.0, 0.2)
		var w := TrooperRig.ease(u, 0.35, 1.0)
		p.x = lerpf(lerpf(p.x, held.x, on), home.x, w)
		p.z = lerpf(lerpf(p.z, held.z, on), home.z, w)

	# ---- how high he is: his boots on what he stands on, or his hips on their arc
	var hips := rig.bone_pos("pelvis").y - rig.global_position.y      # as he is posed this frame
	var lift := rig.foot_lift() - sunk
	p.y = stand - lift * pin - minf(lift, 0.0) * (1.0 - pin) - sunk       # (and never under it)
	p.y = _flown(p.y, hips, t - t_out, float(m.air), float(m.hip_out), float(m.up))
	if m.pit:
		p.y = _flown(p.y, hips, t - t_over, float(m.pit_air), float(m.pit_hip), PIT_UP)
	node.position = p
	node.rotation.y = yaw

	# ---- his hands and his eyes
	var way := Vector3(0.04, -0.1, 1.0)
	var B := Basis(Vector3.UP, yaw)       # his own space (x his left, z ahead) in the world's
	var kh := float(m.kh)
	var ab := String(m.aboard)
	var grab := 0.0              # his left hand on a strap
	var arm := 0.0               # his gun arm where the hold has it, not the clip
	var free := 0.0              # his left arm his own (the rifle is in the other hand)
	var out := 0.0               # ... and thrown out for balance (in the air)
	var held_on := single        # (his other hand on her, not on a strap)
	if ab == "low" or ab == "high":
		# He rides her down on a strap. His hand leaves it as he sets off,
		# and the rifle comes into both, unless he keeps it in the one.
		var let := t_move - 0.12
		grab = 1.0 - TrooperRig.ease(t, let - 0.34, let)
		if m.solo:
			var back := t_land + (0.05 if style == "leap" else 0.14)
			arm = 1.0 - TrooperRig.ease(t, back, back + 0.34)
			single = maxf(single, arm)
			free = (1.0 - grab) * (1.0 - TrooperRig.ease(t, back, back + 0.3))
			out = TrooperRig.ease(t, t_out - 0.22, t_out + 0.08)
			way = HIGH_WAY if ab == "high" else LOW_WAY
		elif m.held == "trail":
			# (It stays in that hand all the way: see below.)
			arm = 1.0 - TrooperRig.ease(t, let - 0.1, let + 0.3)
			single = maxf(single, 1.0 - TrooperRig.ease(t, t_out - KNEEL, t_out - 0.42) if style == "vault" else 1.0)
			way = way.lerp(LOW_WAY if ab == "low" else HIGH_WAY, arm)
		else:
			arm = 1.0 - TrooperRig.ease(t, let - 0.2, let + 0.22)
			single = maxf(single, 1.0 - TrooperRig.ease(t, let - 0.06, let + 0.3))
			way = HIGH_WAY if ab == "high" else LOW_WAY
		if ab == "low" and not m.solo:
			arm = 0.0      # (the clip he stands in has that arm hanging already)
		if m.has("strap"):
			(m.strap as Dictionary)["free"] = grab < 0.96
	if m.held == "trail":
		# His rifle stays in the one hand from the door to his last boot:
		# its muzzle goes down beside him as he drops, it swings with his
		# arm as he runs, and it comes up into both as he stops.
		var t_stop := t_land + float(m.t_stop)
		if t > t_out:
			single = 1.0 - TrooperRig.ease(t, t_stop + 0.06, t_stop + 0.06 + float(m.end))
		elif style == "hop" or style == "leap":
			single = TrooperRig.ease(t, t_out - 0.3, t_out)
		var reach := node.global_transform.basis.inverse() * (rig.bone_pos("r_hand") - rig.bone_pos("r_upper"))
		way = way.lerp(TRAIL + Vector3(0.0, 0.0, TRAIL_SWING * reach.z), TrooperRig.ease(t, t_out + 0.08, t_land + 0.2))
	if rig.gun != "" and not rig.sidearm:
		_bears(m, rig, ab, grab, t)
		single = held_on
		arm = 0.0
	rig.one_hand = way
	rig.one_hand_w = single
	if grab > 0.0:
		rig.reach_hand("l", X * (m.strap_at as Vector3), X.basis * Vector3.UP, B * Vector3(0.85, 0.0, 0.5), 1.0, grab)
	if arm > 0.0:
		var hand: Vector3 = (HIGH_HAND if ab == "high" else LOW_HAND) * kh
		var fingers: Vector3 = Vector3(-0.04, 0.8, 0.6) if ab == "high" else Vector3(0.04, -0.8, 0.6)
		var elbow: Vector3 = Vector3(-0.25, -0.9, -0.35) if ab == "high" else Vector3(-0.3, -0.4, -0.85)
		rig.reach_hand("r", rig.bone_pos("r_upper") + B * hand, B * fingers, B * elbow, 1.0, arm)
		rig.regrip()
	if free > 0.0:
		rig.reach_hand("l", rig.bone_pos("l_upper") + B * FREE_DOWN.lerp(FREE_OUT, out) * kh,
			B * Vector3(0.2, -1.0, 0.25).lerp(Vector3(0.9, -0.25, 0.3), out), B * Vector3(0.5, -0.4, -0.75), 0.35, free)
	if hold > 0.0:
		if style == "post":
			rig.reach_hand("l", X * POST, Vector3(0.25, 1.0, 0.0), Vector3(0.0, -0.6, -0.7), 0.8, hold)
		else:
			# (He leans over the hand he has on her deck: kneeling upright,
			# it does not reach.)
			rig.nudge("spine", 30.0 * hold, 0.0, -15.0 * hold)
			rig.nudge("chest", 25.0 * hold, 0.0, -12.0 * hold)
			rig.nudge("head", -32.0 * hold)
			rig.reach_hand("l", X * ((m.sill as Vector3) + Vector3(0.0, 0.05, -0.3)), Vector3(0.75, 0.0, -0.65), Vector3(-0.6, 0.5, -0.5), 0.15, hold)
	if rig.body != null:
		# He watches the ground he is going to, from the sill until he is on it.
		rig.body.look_at = (m.land as Vector3) + Vector3(0.6, 0.2, 0.0) if t > t_out - 1.1 and t < t_land - 0.05 else null


## His knees give under him, `since` seconds after he came down at `sink`
## metres a second: his hips are no higher than a weight that was caught on a
## spring would be. Returns how far that lowered them.
static func _knees(rig: TrooperRig, pin: float, h_on: float, sink: float, since: float) -> float:
	var lift0 := rig.foot_lift()
	var natural := rig.bone_pos("pelvis").y - rig.global_position.y - lift0 * pin - minf(lift0, 0.0) * (1.0 - pin)
	# (Once they have taken it they are his own again, as high as his run
	# carries them.)
	var need := natural - (h_on + 0.2 * TrooperRig.ease(since, 0.3, 1.1) - sink * since * exp(-since / GIVE_TIME))
	if need <= 0.004 or since >= 1.5:
		return 0.0
	var sunk := 0.0
	var lo := 0.0
	var hi := 80.0
	for n in 9:
		var give := (lo + hi) * 0.5
		for side in ["l", "r"]:
			rig.nudge(side + "_thigh", -give)
			rig.nudge(side + "_calf", 2.0 * give)
			rig.nudge(side + "_foot", -give)
		rig.nudge("spine", 0.3 * give)
		rig.nudge("chest", 0.15 * give)
		rig.nudge("head", -0.3 * give)
		sunk = rig.foot_lift() - lift0
		if sunk < need:
			lo = give
		else:
			hi = give
	return sunk


## How high he is, `since` seconds after his boots left the ground for a jump
## of `air` seconds: his hips (`hips` over his own feet) fly the arc from
## `high`, and `y` is where he would be on his feet.
static func _flown(y: float, hips: float, since: float, air: float, high: float, up: float) -> float:
	if since < -0.03 or since >= air + 0.04:
		return y
	var tau := clampf(since, 0.0, air)
	var flying := TrooperRig.ease(since, -0.03, 0.06) * (1.0 - TrooperRig.ease(since, air - 0.04, air + 0.04))
	return lerpf(y, high + up * tau - 0.5 * GRAVITY * tau * tau - hips, flying)


## Anything but a carbine rides her down as the man on a strap can have it: a Z-6
## or a DC-15A stood on her deck by his boot, two pistols in their holsters. As he
## sets off it comes into both hands; an ARC draws as he lets go of her.
func _bears(m: Dictionary, rig: TrooperRig, ab: String, grab: float, t: float) -> void:
	if rig.gun == "twin":
		# (An ARC with no hand on her as he goes out has them up before his
		# chest from there until he is down: low before him, they went through
		# his knees as he got up and as he landed.)
		var strap: bool = ab in ["low", "high"]
		var up_from := float(m.t_move) if strap else float(m.t_out) - (1.1 if ab == "kneel" else 0.6)
		var runs := "run" if t > float(m.t_land) and t < float(m.t_land) + float(m.t_stop) - 0.12 else ""
		if m.style in ["post", "vault"]:
			rig.carry = "away" if t < float(m.t_land) + 0.05 else runs
		elif strap and t < up_from:
			rig.carry = "away"
		else:
			rig.carry = "wall" if t > up_from and t < float(m.t_land) + 0.25 else runs
	elif ab in ["low", "high"] and grab > 0.75:
		rig.carry = "stand"
	else:
		rig.carry = "jump" if rig.gun == "dc15a" and rig.one_hand_w > 0.3 else ""
	# (A Z-6 goes up as he drops, or gets down with a hand on her deck: his
	# knees come up where its barrels were. And over his first stride.)
	rig.muzzle_up = rig.gun == "z6" and t > float(m.t_out) - (0.7 if m.style == "vault" else 0.35) and t < float(m.t_land) + 0.6
	rig.muzzle_high = rig.muzzle_up and m.style == "vault" and t < float(m.t_out)      # (bent over that hand it would point at the ground)


## Where the battle is played from (the view's own camera place).
func _home() -> Vector3:
	var pitch := deg_to_rad(float(view._cam_pitch))
	var yaw: float = view._cam_yaw
	return view._cam_target + Vector3(sin(yaw) * cos(pitch), sin(pitch), cos(yaw) * cos(pitch)) * float(view._cam_dist)


## Everyone at his place, she is gone, the camera is the battle's again.
func _finish() -> void:
	if not playing:
		return
	playing = false
	for m in _men:
		var e: Dictionary = m.v
		if not is_instance_valid(e.node):
			continue
		(e.node as Node3D).position = m.cell
		(e.node as Node3D).rotation.y = PI / 2
		(e.rig as TrooperRig).state = TrooperRig.IDLE
		(e.rig as TrooperRig).drive("")
		(e.rig as TrooperRig).one_hand_w = 0.0
		(e.rig as TrooperRig).carry = ""
		(e.rig as TrooperRig).muzzle_up = false
		if (e.rig as TrooperRig).body != null:
			(e.rig as TrooperRig).body.look_at = null
		e.label.visible = true
		e.ring.visible = true
	_men.clear()
	held = false
	if current == self:
		current = null
	view.camera.fov = 45.0
	view._update_camera()
	finished.emit()
	queue_free()
