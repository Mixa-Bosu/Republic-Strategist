class_name VetBreachMan
extends VetFieldsMan
## One of the two as they leave the flat with rifles. At the wall by the door
## he has his up close before him, its muzzle at the ceiling and out of the
## way of the door, or he has it as his clip does: then his chest, his muzzle
## and his eyes go round together, and he watches what it points at. His boots
## are VetFieldsMan's.
##
##   m.go([places], yaw)      he walks there (rifle up)
##   m.ready = 1              rifle up close, muzzle high (0: as his clips have it)
##   m.aims(40)               his rifle and his eyes go that far round to his left (degrees)
##   m.looks(-30, 12)         only his head, round and down
##   m.nod()                  that's a yes
##   m.free_hand(true)        his left hand is wanted: his right has the rifle
##   m.dashes([places], yaw, {"run": "drive", "pace": 5.0})
##                            for all he's worth, and down behind what is there
##   m.rises(point)           up over it with his rifle on that; m.down() again
##   m.kicks()                one shot of it
##   m.flinch()               something went off right by his head

const STANDS := "loco/idle"
const AIMING := "loco/idle_aiming"
const GOES := "breach/walk"
const MADE_FOR := 1.65        # metres a second his boots cover in that clip
const LANDS := 0.29           # and how far into it his left one comes down
const EASY := 1.2             # what VetFieldsMan takes a walk it doesn't know for

## Rifle up close: where its grip is from the middle of his chest (x his left,
## y up, z ahead), and which way it points.
const HIGH_AT := Vector3(-0.105, -0.10, 0.245)
const HIGH_WAY := Vector3(0.16, 0.86, 0.48)
const FORE := 0.30            # from the grip to where his left hand has it
const ONE_WAY := Vector3(0.05, 0.90, 0.44)

const CrewRun := preload("res://scripts/crew/crew_run.gd")
const DASH := 10              # (besides VetFieldsMan's own)
const DROPS := 11
const COVER := "loco/idle_crouching"
const OVER_IT := "loco/idle_aiming"        # (on his knee he would shoot the sofa)
const OVER_OFF := Vector2(-16.5, -2.5)      # degrees that clip has it off to a side and down
const OFF := 9.5              # m/s2 he throws himself into it with, less and less of it ...
const LEVELS := 2.5           # ... until he goes as fast as he goes
const STOPS := 7.0            # and what he brakes with
const ROUND_IT := 7.0         # rad/s he turns at as he runs, at most
const LAST_OF_IT := 0.42      # metres before his place that he goes down
const LONGEST := 1.18         # times his clip's own stride
const KNEE_UP := 0.070        # metres his crouch has the knee he is down on too deep: the rest of him stays up by that

var ready := 0.0
var clock := 0.0
var _ready_is := 0.0
var _ready_v := 0.0
var _aim := 0.0
var _aim_is := 0.0
var _aim_v := 0.0
var _head := Vector2.ZERO
var _head_is := Vector2.ZERO
var _head_v := Vector2.ZERO
var _nods := -9.0
var _one := 0.0
var _one_to := 0.0
var _drift := 0.0
var _fore := []               # where his left hand has it (point, fingers, palm, elbow, grip)
var haste := 1.0              # how long he takes to turn on the spot, next to an easy man
var at_what := Vector3.INF    # what he has it on
var _rose := -9.0
var _trim := Vector2.ZERO     # degrees round and down his chest goes for that
var _dash := {}
var _into := 0.0
var _running: Node
var _was := 0.0
var _beat := 0.0
var _v := Vector2.ZERO
var _duck := 0.0
var _duck_v := 0.0
var _duck_k := 0.0
var _duck_to := -1.0
var _aside := 0.0
var _kick := 0.0
var _kick_v := 0.0
var _up := 0.0
var _up_v := 0.0


func _init(r: TrooperRig, ground := Callable()) -> void:
	super(r, ground)
	r.both_hands = true
	gait = "breach"
	pace = 1.45
	stand = STANDS
	step_db = -9.0
	careful = true
	_drift = randf() * 20.0
	_make_walk()
	over = _carries


## The battle's walk with a rifle in the shoulder, with his left boot coming
## down at 0 and as fast as VetFieldsMan takes a strange walk to be.
func _make_walk() -> void:
	if rig._player == null or rig._player.has_animation(GOES) or not rig._player.has_animation("loco/walk_forward"):
		return
	var a := rig._player.get_animation("loco/walk_forward")
	var k := MADE_FOR / EASY
	var b := a.duplicate(true) as Animation
	b.length = a.length * k
	var n := maxi(8, roundi(b.length * 30.0))
	for i in a.get_track_count():
		while b.track_get_key_count(i) > 0:
			b.track_remove_key(i, 0)
		for j in n + 1:
			var t := b.length * j / n
			var from := fposmod(t / k + LANDS * a.length, a.length)
			match a.track_get_type(i):
				Animation.TYPE_ROTATION_3D: b.rotation_track_insert_key(i, t, a.rotation_track_interpolate(i, from))
				Animation.TYPE_POSITION_3D: b.position_track_insert_key(i, t, a.position_track_interpolate(i, from))
				Animation.TYPE_SCALE_3D: b.scale_track_insert_key(i, t, a.scale_track_interpolate(i, from))
	b.loop_mode = Animation.LOOP_LINEAR
	var lib := AnimationLibrary.new()
	lib.add_animation("walk", b)
	rig._player.add_animation_library("breach", lib)


func play(clip: String, blend := 0.5, from := -1.0, k := 1.0) -> void:
	super(GOES if clip == "walk/breach" else clip, blend, from, k)
	rig.anim = clip


func aims(round: float) -> void:
	_aim = round


func looks(round: float, down := 0.0) -> void:
	_head = Vector2(round, down)


func nod() -> void:
	_nods = clock


func free_hand(yes: bool) -> void:
	_one_to = 1.0 if yes else 0.0


## His left hand comes back to it from whatever it was at.
func takes_it(secs := 0.6) -> void:
	free_hand(false)
	hand("l", func(): return _fore, secs, Vector3(0.04, -0.12, 0.20))


# ---------------------------------------------------------------- at a run, and down

## Along these places at a run, and down behind what is at the last of them,
## his back half to it (`into`, radians). how: {run: one of CrewLife.RUNS,
## pace: m/s, and what's his own in it as in CrewLife.RUNNERS}
func dashes(points: Array, into: float, how: Dictionary) -> void:
	own()
	if body == null or not is_instance_valid(body):
		return
	if _running == null or not is_instance_valid(_running):
		_running = CrewRun.on_rig(rig, body)
	_running.way = how
	way = PackedVector2Array([Vector2(rig.position.x, rig.position.z)])
	for p: Vector3 in points:
		way.append(Vector2(p.x, p.z))
	total = CrewPaths.length(way)
	gone = 0.0
	speed = maxf(speed, 0.7)
	_dash = how
	_into = into
	_turn = {}
	at_what = Vector3.INF
	doing = DASH


func _dashing(delta: float) -> void:
	var here := CrewPaths.smooth(way, gone, total)
	var next := CrewPaths.smooth(way, minf(gone + maxf(0.22, speed * 0.12), total), total)
	var dir := (next - here).normalized() if next.distance_to(here) > 0.01 else Vector2(sin(yaw), cos(yaw))
	var want := minf(float(_dash.get("pace", 4.8)), sqrt(2.0 * STOPS * maxf(0.0, total - gone)) + 0.8)
	var soon := maxf(0.5, speed * 0.3)
	var bend := CrewPaths.smooth(way, minf(gone + soon + 0.3, total), total) - CrewPaths.smooth(way, minf(gone + soon, total), total)
	if bend.length() > 0.05:
		want *= 1.0 - 0.3 * clampf(absf(dir.angle_to(bend)) / 1.4, 0.0, 1.0)
	_was = speed
	speed = move_toward(speed, want, (lerpf(OFF, LEVELS, clampf(speed / want, 0.0, 1.0)) if want > speed else STOPS * 1.4) * delta)
	var off := angle_difference(yaw, atan2(dir.x, dir.y))
	_spin += clampf(196.0 * off - 28.0 * _spin, -60.0, 60.0) * minf(delta, 0.04)
	_spin = clampf(_spin, -ROUND_IT, ROUND_IT)
	yaw = wrapf(yaw + _spin * delta, -PI, PI)
	var on := speed * clampf(1.25 - absf(off) / 1.3, 0.25, 1.0)
	gone = minf(gone + on * delta, total)
	_put(CrewPaths.smooth(way, gone, total), delta)
	var run := "%s_gun" % _dash.get("run", "steady")
	var g: Array = CrewLife.RUNS[_dash.get("run", "steady")]
	if rig.anim != "run/" + run:
		_beat = fposmod(float(g[4]) + 0.02, 1.0) if body.left_first() else 0.02
		play("run/" + run, 0.24, _beat)
	var k := maxf(on, 0.5) / float(g[0])
	var rate := clampf(float(_dash.get("step", 1.0)) * pow(k, 0.4), 0.85, 1.55)
	var stride := k / rate
	if stride > LONGEST:
		stride = LONGEST
		rate = k / LONGEST
	body.stride = stride
	rig.clip_speed(rate)
	var u := rig.clip_phase()
	for mark: float in [g[2], g[4]]:
		if fposmod(u - mark, 1.0) < fposmod(_beat - mark, 1.0) and fposmod(u - _beat, 1.0) < 0.5:
			_footfall()
	_beat = u
	if total - gone < LAST_OF_IT:
		_v = dir * speed
		doing = DROPS
		stand = COVER
		play(COVER, 0.42)
		rig.clip_speed(1.0)
		Sfx.play_from("armour_move", rig, rig.global_position + Vector3.UP * 0.5, -5.0, 0.08)


## The last step of it: he goes down as he comes round to his place.
func _dropping(delta: float) -> void:
	var dt := minf(delta, 0.04)
	var goal := way[way.size() - 1]
	var here := Vector2(rig.position.x, rig.position.z)
	_v += ((goal - here) * 64.0 - _v * 16.0) * dt
	_spin += (angle_difference(yaw, _into) * 56.0 - _spin * 15.0) * dt
	yaw = wrapf(yaw + _spin * dt, -PI, PI)
	_put(here + _v * dt, delta)
	speed = _v.length()
	if here.distance_to(goal) < 0.012 and speed < 0.05 and absf(angle_difference(yaw, _into)) < 0.02:
		speed = 0.0
		_spin = 0.0
		doing = STAY


## Is he down behind something?
func covered() -> bool:
	return doing == DROPS or stand == COVER and doing != DASH


## Up over what he's behind, his rifle on that.
func rises(at_: Vector3) -> void:
	at_what = at_
	_rose = clock
	stand = OVER_IT
	play(OVER_IT, 0.28)
	haste = 0.6
	face(atan2(at_.x - rig.position.x, at_.z - rig.position.z))


func down() -> void:
	at_what = Vector3.INF
	stand = COVER
	play(COVER, 0.22)
	haste = 0.55
	face(_into)


func kicks() -> void:
	_kick_v += 48.0


func flinch(k := 1.0, aside := 0.0, secs := 0.3) -> void:
	_duck_k = k
	_duck_to = clock + secs
	_aside = aside


func _face_to(want: float) -> void:
	super(want)
	if haste != 1.0:
		_turn.secs = float(_turn.secs) * haste
		if body != null and is_instance_valid(body):
			body.turn(float(_turn.by), float(_turn.secs))


func tick(delta: float) -> void:
	clock += delta
	var dt := minf(delta, 0.05)
	rig.position.y -= _up
	_duck_v += (((_duck_k if clock < _duck_to else 0.0) - _duck) * 150.0 - _duck_v * 23.0) * dt
	_duck += _duck_v * dt
	_kick_v += (-_kick * 420.0 - _kick_v * 34.0) * dt
	_kick += _kick_v * dt
	_ready_v += ((ready - _ready_is) * 49.0 - _ready_v * 14.0) * dt
	_ready_is += _ready_v * dt
	_aim_v += ((_aim - _aim_is) * 25.0 - _aim_v * 10.0) * dt
	_aim_is += _aim_v * dt
	_head_v += ((_head - _head_is) * 64.0 - _head_v * 16.0) * dt
	_head_is += _head_v * dt
	_one = move_toward(_one, _one_to, dt * 2.0)
	if doing == DASH and delta > 0.0:
		_dashing(delta)
	elif doing == DROPS and delta > 0.0:
		_dropping(delta)
	super(delta)
	_up_v += (((KNEE_UP if stand == COVER and doing != DASH else 0.0) - _up) * 64.0 - _up_v * 16.0) * dt
	_up += _up_v * dt
	rig.position.y += _up
	if body == null or not is_instance_valid(body) or delta <= 0.0:
		return
	if not body.floor_at.is_valid():
		# (his boots stay down as the rest of him comes up)
		body.floor_at = func(_p: Vector2) -> float: return rig.global_position.y - _up
	# (VetFieldsMan knows neither of the two)
	var runs := doing == DASH
	if runs:
		body.walking = true
		body.in_step = false
		body.runs_on = (CrewLife.RUNS[_dash.get("run", "steady")] as Array).slice(2)
	elif not body.runs_on.is_empty():
		body.runs_on = []
	if doing == DROPS:
		body.walking = false
	body.upright = not (runs or stand in [COVER, OVER_IT])
	if _running != null and is_instance_valid(_running):
		_running.on = runs
		_running.push = clampf((speed - _was) / maxf(delta, 0.001), -6.0, 6.0) if runs else 0.0
		_running.bend = _spin * speed if runs else 0.0
		_running.speed = speed


## After his clip has posed him.
func _carries(_delta: float) -> void:
	var t := clock + _drift
	# (nobody holds one dead still)
	var round := _aim_is + 1.6 * sin(t * 0.9) + 0.8 * sin(t * 1.7 + 1.0)
	var n := clock - _nods
	var down := 15.0 * sin(PI * clampf(n / 0.42, 0.0, 1.0)) if n < 0.42 else 0.0
	down += _head_is.y + 0.6 * sin(t * 1.3)
	round += _trim.x
	# (all at once: a bone nudged twice in a frame only keeps the second)
	var body_ := round * 0.85
	var rest := round + _head_is.x - body_
	rig.nudge("chest", 11.0 * _duck + _trim.y - 3.4 * _kick, body_ + _aside * 0.4 * _duck)
	rig.nudge("neck", down * 0.35, rest * 0.4)
	rig.nudge("head", down * 0.65 + 13.0 * _duck + 1.6 * _kick - _trim.y * 0.6, rest * 0.6 + _aside * 0.6 * _duck)
	_holds_high()
	rig.regrip()
	_on_it(minf(_delta, 0.05))


## His rifle on what he wants to hit: what his clip is off by comes out of his
## chest. And the shot, up through it.
func _on_it(dt: float) -> void:
	var gun: Node3D = rig._gun
	if gun == null:
		return
	if at_what != Vector3.INF and rig.anim == OVER_IT:
		var way_ := at_what - rig.muzzle()
		var goes := -gun.global_basis.z
		var want := Vector2(rad_to_deg(angle_difference(atan2(goes.x, goes.z), atan2(way_.x, way_.z))),
				rad_to_deg(atan2(goes.y, Vector2(goes.x, goes.z).length()) - atan2(way_.y, Vector2(way_.x, way_.z).length())))
		# (till he's up and round he takes what it will be, more or less)
		if doing == FACE or clock - _rose < 0.3:
			_trim = _trim.lerp(OVER_OFF, 1.0 - exp(-10.0 * dt))
		else:
			_trim += want.limit_length(30.0) * minf(1.0, 9.0 * dt)
		_trim = _trim.clamp(Vector2(-34, -16), Vector2(34, 16))
	else:
		_trim = _trim.lerp(Vector2.ZERO, 1.0 - exp(-8.0 * dt))
	if absf(_kick) > 0.004:
		gun.position += gun.basis.z.normalized() * 0.03 * _kick


## Is it on that by now?
func on_it() -> bool:
	if at_what == Vector3.INF or rig._gun == null or doing == FACE:
		return false
	return (-(rig._gun as Node3D).global_basis.z).angle_to(at_what - rig.muzzle()) < 0.09


## Both hands up with it before his chest; or his right alone.
func _holds_high() -> void:
	var w := clampf(_ready_is, 0.0, 1.0)
	rig.one_hand_w = 0.0
	if w <= 0.002 or rig.gun != "":
		return
	var b := rig.global_transform.basis.orthonormalized()
	var chest := (rig.bone_pos("l_upper") + rig.bone_pos("r_upper")) * 0.5
	var one := TrooperRig.ease(_one)
	var way := (b * HIGH_WAY.lerp(ONE_WAY, one)).normalized()
	var gun := Basis.looking_at(way, b * Vector3(0.1, 0.35, -0.9))
	var grip := chest + b * (HIGH_AT + Vector3(0, 0.004 * sin((clock + _drift) * 1.4), 0))
	rig.lay_hand("r", grip, gun * TrooperRig.GRIP_FINGERS, gun * Vector3(-1, 0, 0), Vector3(-0.75, -0.62, -0.2), 0.95, -1.0, w)
	var fore := grip + way * FORE + gun * Vector3(0, -0.02, 0)
	_fore = [fore, gun * Vector3(0.80, 0.0, -0.6), gun * Vector3(0.25, 0.97, 0), Vector3(0.75, -0.62, 0.1), 0.8]
	if one < 0.999:
		rig.lay_hand("l", fore, gun * Vector3(0.80, 0.0, -0.6), gun * Vector3(0.25, 0.97, 0), Vector3(0.75, -0.62, 0.1), 0.8, -1.0, w * (1.0 - one))
	rig.one_hand = b.inverse() * way
	rig.one_hand_w = w * one
	rig.regrip()
