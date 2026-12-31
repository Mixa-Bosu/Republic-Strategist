class_name VetFloor
extends VetPart
## On the floor of the flat, a second after the window came in. You are down in
## the glass, in first person. The paper he died for lies in the light; the
## door is behind you; somebody across the street has a rifle.
##
##   begin({})        over({"how": "won", "docket": true, "eyes": bool,
##                          "hurt": {"first": n, "second": n}})
##
## He needs three seconds after a shot, and you hear him ready the next one. If
## you are up near the window when he fires, one of your men pulls you down and
## the bolt is his. It never hits you, whatever you do. What he can't get he
## fires at anyway, and the flat pays for it.
##
## Tests: `pad` plays instead of the keys, `skip()` goes straight to the end.

const K := preload("res://scripts/veteran/vet_flat_kit.gd")
const NEAR := 3.0                ## metres from the window: up here he sees you
const LOW := 0.55                ## your eyes, on hands and knees
const UP := 1.34                 ## and on your feet, bent
const FLAT := 0.27               ## on your stomach
const CRAWL := 0.40              ## times HubWalk's own walk
const HURRY := 1.02
const REACH := 1.25              ## how far you get with a hand
const TAKE_SECS := 0.55
const EYES_SECS := 1.3
const MOST_HURT := 2
const READ_SECS := 3.0           ## how long the paper stays before you
const FIRST_HOME := Vector3(0.45, 0, 1.15)
const SECOND_HOME := Vector3(2.32, 0, 0.12)

var walk := HubWalk.new()
var men := {}                    # role -> VetFloorMan
var gun: VetShooter
var fx: VetDashFx
var solids := VetDashSolids.new()  # (nothing: the bolts are given exact places)
var pad := Callable()            ## a test plays: () -> {"move": Vector2, "turn": Vector2 (pixels), "up": bool, "use": bool}
var clock := 0.0
var log_: Array = []
var docket_got := false
var eyes := false
var hurt := {"first": 0, "second": 0}
var hit_you := 0                 # stays 0
var eye := FLAT
var _roll := 0.55
var _dizzy := 1.0
var _is_up := false
var _use := false
var _used := false
var _held := 0.0
var _what := ""                  # what the key would do now
var _grab := {}
var _last_hit := ""
var _eye_shot := false           # the one that closing his eyes costs you
var _by_him := false             # the second man has come to him too
var _target := {}
var _broken := {}
var _rock := {}                  # the good chair, after it was hit
var _paper := {}
var _said := {}
var _to_say: Array = []
var _low_told := 0.0
var _end := {}
var _crawl := 0.0
var _pistol: Node3D
var _yours: VetHands             # your hands, once it is thrown to you
var _voices := {"first": "", "second": ""}
var _head := Vector3.ZERO        # his

## What he fires at when he can't have anybody: name, where the bolt meets it,
## which way that side faces, what it is made of (worked out against the flat's
## own triangles: ztest/vet_floor_rays).
const THINGS := [
	["lamp", Vector3(-3.017, 1.599, -2.663), Vector3(0.54, 0.05, -0.84), "lamp"],
	["sill", Vector3(1.514, 0.518, -2.847), Vector3(0, 0.95, -0.3), "wood"],
	["shelf", Vector3(-3.149, 1.238, -1.361), Vector3(0.75, 0.6, -0.2), "books"],
	["table", Vector3(-0.460, 0.606, -0.261), Vector3(0.89, -0.17, -0.42), "wood"],
	["third", Vector3(-0.879, 0.569, 0.549), Vector3(0.64, 0.33, -0.69), "cloth"],
	["his", Vector3(-0.641, 0.471, -2.312), Vector3(0.17, 0.95, -0.25), "wood"],
	["floor", Vector3(0.777, 0.0, 1.202), Vector3(0, 1, 0), "wood"],
	["cabinet", Vector3(-1.431, 0.911, 2.380), Vector3(0, 0, -1), "wood"],
	["drawers", Vector3(-2.935, 0.659, 0.570), Vector3(1, 0, 0), "wood"],
	["shelf", Vector3(-3.122, 1.595, -1.651), Vector3(0.75, 0.6, -0.2), "books"],
	["clock", Vector3(-2.522, 0.736, 2.647), Vector3(0, 0, -1), "wood"],
	["floor", Vector3(-1.9, 0.0, -0.6), Vector3(0, 1, 0), "wood"],
	["shelf", Vector3(-3.170, 0.707, -1.641), Vector3(0.71, 0.3, -0.6), "books"],
	["floor", Vector3(0.2, 0.0, 1.9), Vector3(0, 1, 0), "wood"],
]
const GOOD_AT := Vector3(2.239, 0.822, -1.348)          ## ... and the good chair
const GOOD_OUT := Vector3(-0.47, 0.20, -0.86)


# ================================================================ the start

func begin(what := {}) -> void:
	super(what)
	set_up("vet_flat", ["shot"])
	fx = VetDashFx.new().setup(place, cam)
	place.add_child(fx)
	# (drawn once while it is black: see _pistol_on)
	_yours = VetHands.on(cam)
	_yours.have()
	gun = VetShooter.new().setup(solids)
	place.add_child(gun)
	gun.eye = K.far_man()
	gun._star.position = gun.eye
	gun._beam.position = gun.eye
	gun._lamp.position = gun.eye + Vector3(0, 0, 0.8)
	gun.aim_at = _aim
	gun.shot.connect(_shot)
	gun.glint.connect(_glint)
	for role in ["first", "second"]:
		var home: Vector3 = FIRST_HOME if role == "first" else SECOND_HOME
		var r: TrooperRig = place.men[role]
		r.gun_away = true
		var m: VetFloorMan = VetFloorMan.new().setup(r, place, solids, Transform3D(Basis(Vector3.UP, PI * 0.95), home))
		m.on_step = func(p: Vector3, v: float): Sfx.play_from("step_ground", place, p, -15.0 + minf(v, 5.0) * 1.4, 0.1)
		m.goal = home
		m.top = 1.9
		men[role] = m
		_voices[role] = String(Veteran.man(role).get("cast", role))
	walk.walls = place.walls
	walk.boxes = place.boxes
	walk.circles = place.circles
	walk.floor_at = place.floor_at
	var at: Transform3D = place.marks["floor"]
	walk.pos = at.origin
	walk.yaw = _yaw_to(walk.pos, K_lies())
	walk.pitch = -0.02
	walk.tall = FLAT
	cam.fov = 72.0
	_head = (place.man.odom as VetLiftMan).eyes()
	_goals()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_say("first", "SNIPER! Down! Down, down, down!", 0.5)
	_say("second", "Helmet on, sir! Stay under the window!", 3.4)
	hud.fade_in(0.5)
	Sfx.play("ion_crackle", -16.0, 0.0, 0.5)
	gun.wake(4.6)
	_camera(0.0)


static func K_lies() -> Vector3:
	return preload("res://scripts/live/places/vet_flat.gd").LIES


static func _yaw_to(a: Vector3, b: Vector3) -> float:
	return atan2(-(b.x - a.x), -(b.z - a.z))


func result() -> Dictionary:
	return {"how": "won", "docket": true, "eyes": eyes, "hurt": hurt.duplicate()}


func skip() -> void:
	_over()


func _over() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	finish(result())


func _note(what: String) -> void:
	log_.append("%.1f %s" % [clock, what])


func _unhandled_input(e: InputEvent) -> void:
	if ended:
		return
	if e is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		if _end.is_empty():
			walk.look((e as InputEventMouseMotion).relative)
	elif e is InputEventMouseButton and e.pressed and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func later() -> Array:
	return super() + [VetDashFx.looks()]


func _process(delta: float) -> void:
	if place == null or ended:
		return
	step(minf(delta, 0.05))


func step(dt: float) -> void:
	if dt <= 0.0:
		return
	clock += dt
	var move := Vector2.ZERO
	var up := false
	if pad.is_valid():
		var d: Dictionary = pad.call()
		if _end.is_empty():
			walk.look(d.get("turn", Vector2.ZERO))
		move = d.get("move", Vector2.ZERO)
		up = d.get("up", false)
		_use = d.get("use", false)
	else:
		move = VetDash.keys()
		up = Input.is_key_pressed(KEY_SHIFT) or Input.is_key_pressed(KEY_SPACE)
		_use = Input.is_physical_key_pressed(KEY_E)
	if clock < 1.0:
		_head = (place.man.odom as VetLiftMan).eyes()
	_speak(dt)
	_you(dt, move, up)
	_hands_of_yours(dt)
	_rule(dt)
	_where(dt)
	for role in men:
		(men[role] as VetFloorMan).threat = gun.state == VetShooter.AIM
		(men[role] as VetFloorMan).tick(dt)
	gun.tick(dt)
	place.tick(dt)
	fx.tick(dt)
	_chair(dt)
	_ending(dt)
	_camera(dt)
	_paper_on(dt)
	_pistol_on(dt)
	_show(dt)
	_used = _use


# ================================================================ you

func _you(dt: float, move: Vector2, up: bool) -> void:
	_dizzy = maxf(0.0, _dizzy - dt / 1.9)
	var held: bool = not _grab.is_empty() and (_grab.stage == "hold" or _grab.stage == "pull" and _grab.t > 0.12)
	_is_up = up and not held and _dizzy < 0.6 and _end.is_empty()
	var to := UP if _is_up else LOW
	if _dizzy > 0.45:
		to = FLAT
	if held:
		to = 0.50
	if not _end.is_empty():
		to = 1.45
	eye = lerpf(eye, to, 1.0 - exp(-(13.0 if held else (6.0 if up else (7.5 if to < eye else 3.2))) * dt))
	var pace := lerpf(CRAWL, HURRY, clampf((eye - LOW) / (UP - LOW), 0.0, 1.0))
	if held or not _end.is_empty():
		move = Vector2.ZERO
	if _what != "" and _held > 0.0:
		move *= 0.15
	pace *= 1.0 - 0.8 * smoothstep(0.3, 1.0, _dizzy)
	walk.tall = eye
	var before := walk.pos
	if walk.step(move, dt * pace) and eye > 1.0:
		Sfx.play_from("step_ground", place, walk.pos, -10.0, 0.08)
	var gone := Vector2(walk.pos.x - before.x, walk.pos.z - before.z).length()
	if eye < 0.9:
		# (hand, knee, hand, knee: glass under them)
		var was := floori(_crawl / 0.42)
		_crawl += gone
		if floori(_crawl / 0.42) != was:
			Sfx.play_from("step_ground", place, walk.pos, -17.0, 0.16, 1.25)
			if _in_glass():
				Sfx.play_from("tray", place, walk.pos, -27.0, 0.25, 2.1)
	var way := 0.55 * smoothstep(0.35, 1.0, _dizzy) + 0.022 * sin(_crawl / 0.42 * PI) * clampf(1.2 - eye, 0.0, 0.65) / 0.65
	if held:
		way = 0.16
	_roll = lerpf(_roll, way, 1.0 - exp(-7.0 * dt))


func _in_glass() -> bool:
	return walk.pos.z < 0.4


## Could he hit you where you are? Up, and too near the window.
func open_() -> bool:
	return eye > 0.95 and walk.pos.z < K.GLASS + NEAR and _end.is_empty()


func _camera(_dt: float) -> void:
	var t := walk.eye()
	t.basis = t.basis * Basis(Vector3.BACK, _roll)
	cam.transform = t * fx.jolt(clock)
	if _held > 0.0 and _what == "eyes":
		# You bend over him.
		var u := TrooperRig.ease(clampf(_held / 0.5, 0.0, 1.0)) * 0.5
		var to := _head + Vector3(0, 0.42, 0) + (walk.pos - _head) * Vector3(1, 0, 1) * 0.35
		cam.position = cam.position.lerp(to, u)


# ---------------------------------------------------------------- E

func _look_at(p: Vector3, wide: float) -> bool:
	return (-cam.global_basis.z).angle_to(p - cam.global_position) < deg_to_rad(wide)


func _hands_of_yours(dt: float) -> void:
	var was := _what
	_what = ""
	if _end.is_empty() and _dizzy < 0.4 and (_grab.is_empty() or _grab.stage in ["run", "let"]):
		var lies := K_lies()
		if not docket_got and _flat(walk.pos, lies) < REACH and _look_at(lies, 48.0):
			_what = "docket"
		elif not eyes and (_paper.is_empty() or _paper.get("gone", false)) and _flat(walk.pos, _head) < REACH + 0.1 and _look_at(_head, 44.0):
			_what = "eyes"
	if _what != was:
		_held = 0.0
	if _what == "" or not _use:
		_held = maxf(0.0, _held - dt * 3.0)
		return
	if _held <= 0.0 and _what == "eyes":
		_note("over him")
		_by_him = true
	_held += dt
	if _what == "docket" and _held >= TAKE_SECS:
		_take_docket()
	elif _what == "eyes" and _held >= EYES_SECS:
		_close_eyes()


static func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


func _take_docket() -> void:
	docket_got = true
	_held = 0.0
	_note("docket")
	var d: Node3D = place.docket
	_paper = {"t": 0.0, "from": d.global_transform}
	Sfx.play("job_cloth", -13.0, 0.05, 1.5)
	Sfx.play("goal_done", -12.0)
	_goals()


func _close_eyes() -> void:
	eyes = true
	_held = 0.0
	_note("eyes")
	Odom.face(place.men.odom).shut = true
	Sfx.play("goal_done", -14.0)
	_goals()
	# It costs one more shot, and soon.
	_eye_shot = true
	if gun.state == VetShooter.REST:
		gun.rest = minf(gun.rest, gun.t + 0.7)


## The paper: up from the floor, before your eyes for as long as it takes to
## see what is left of it, folded, and away.
func _paper_on(dt: float) -> void:
	if _paper.is_empty() or _paper.get("gone", false):
		return
	_paper.t += dt
	# (E again: seen it)
	if _use and not _used and _paper.t > 1.4 and _paper.t < 0.75 + READ_SECS:
		_paper.t = 0.75 + READ_SECS
	var t: float = _paper.t
	var d: VetFlatDocket = place.docket
	var c := cam.global_transform
	_paper.off = move_toward(_paper.get("off", _paper_room(c)), _paper_room(c), dt * 0.5)
	var hold := c * Transform3D(Basis.from_euler(Vector3(-0.10 + 0.012 * sin(clock * 1.3), 0.05 * sin(clock * 0.9), 0.045)), Vector3(0.012, -0.035 + 0.004 * sin(clock * 1.7), -_paper.off))
	var u := TrooperRig.ease(t / 0.75)
	var x: Transform3D = _paper.from
	var mid := x.interpolate_with(hold, u)
	mid.origin += Vector3.UP * 0.10 * sin(u * PI)
	if t > 0.75 + READ_SECS:
		var v := TrooperRig.ease((t - 0.75 - READ_SECS) / 0.9)
		d.open = 1.0 - v
		mid = hold.interpolate_with(c * Transform3D(Basis.from_euler(Vector3(-0.7, 0.3, 0.2)), Vector3(0.16, -0.46, -0.34)), v * v)
		if v >= 1.0:
			_paper.gone = true
			d.visible = false
			_note("paper away")
	d.global_transform = mid
	d.shine(lerpf(0.16, 0.30, u))
	d.dim(lerpf(1.0, 0.42, u))
	d.flap = 0.12 * u


## How far off you hold it: nearer when his head would be in it.
func _paper_room(c: Transform3D) -> float:
	const R := 0.17
	var h := c.affine_inverse() * _head
	var by := Vector2(maxf(absf(h.x) - 0.17, 0.0), maxf(absf(h.y + 0.035) - 0.22, 0.0)).length()
	return 0.44 if by >= R else clampf(-h.z - sqrt(R * R - by * by) - 0.02, 0.25, 0.44)


# ================================================================ the rule

## The whine has begun.
func _glint() -> void:
	_note("glint")
	_target = {}
	for m: VetFloorMan in men.values():
		m.threat = true


func _rule(dt: float) -> void:
	if gun.state == VetShooter.AIM and _grab.is_empty() and open_() and gun.t > 0.5:
		_pull_down()
	if _grab.is_empty():
		return
	var g := _grab
	var m: VetFloorMan = men[g.who]
	g.t += dt
	var in_way := K.far_man() - walk.pos
	in_way.y = 0.0
	in_way = in_way.normalized()
	match g.stage:
		"run":
			# He comes round between you and the window.
			var by := _room_by_you(m, in_way, 0.86)
			m.goal = by
			m.look = cam.global_position
			if _flat(m.pos, by) < 0.62:
				# (and round to you, on the last step)
				m.facing = true
				m.turn_to = walk.pos
			if eye < 0.75 and not open_() and _flat(m.pos, walk.pos) > 0.95:
				# You got down by yourself.
				_note("down in time")
				_let_go()
			elif _flat(m.pos, by) < 0.28 or g.t > 0.85 and _flat(m.pos, walk.pos) < 1.05 or g.t > 1.6:
				g.stage = "pull"
				g.t = 0.0
				m.low = true
				m.goal = null
				m.top = 1.9
				m.want = Vector3.ZERO
				m.turn_to = _beside(m)
				m.bend = true
				m.reach("r", _on_your_shoulder.bind(m, "r"), 0.26)
				m.reach("l", _on_your_shoulder.bind(m, "l"), 0.32)
				g.yaw = walk.yaw
				Sfx.play_from("armour_move", place, walk.pos + Vector3.UP * 0.6, 2.0, 0.08)
				Sfx.play_from("body_fall", place, walk.pos, -7.0, 0.05, 1.2)
				fx.shake = maxf(fx.shake, 0.35)
				_note("pulled down by " + String(g.who))
			# (he waits for his man to be there: it is this one he gets)
			if gun.state == VetShooter.AIM:
				gun.t = minf(gun.t, VetShooter.AIM_SECS - 0.05)
		"pull", "hold":
			# (close enough to have his hands on you)
			var from_you := m.pos - walk.pos
			from_you.y = 0.0
			var by := _room_by_you(m, from_you.normalized() if from_you.length() > 0.2 else in_way, 0.84)
			m.goal = by if _flat(m.pos, by) > 0.07 else null
			if m.goal == null:
				m.want = Vector3.ZERO
			m.turn_to = _beside(m)
			m.facing = true
			m.look = cam.global_position
			# Your head goes round to him.
			if g.stage == "pull" and g.t > 0.12 and g.t < 1.0:
				var h := m.part("head")
				var from := cam.global_position
				var to := _yaw_to(from, h)
				var k := 1.0 - exp(-7.0 * dt)
				walk.yaw += clampf(angle_difference(walk.yaw, to) * k, -4.5 * dt, 4.5 * dt)
				walk.pitch += clampf((clampf(atan2(h.y - from.y - 0.06, _flat(h, from)), -0.2, 0.75) - walk.pitch) * k, -3.0 * dt, 3.0 * dt)
			if gun.state == VetShooter.AIM and g.t < 0.55:
				gun.t = minf(gun.t, VetShooter.AIM_SECS - 0.04)
			if g.stage == "hold" and g.t > 1.15:
				_let_go()
			elif g.stage == "pull" and gun.state != VetShooter.AIM and gun.state != VetShooter.FLYING and g.t > 0.5:
				_let_go()
		"let":
			var again := gun.state == VetShooter.AIM and gun.t > 0.5 and open_()
			if g.t > 0.5 or again:
				_grab = {}
			if again:
				# You're up again, with the whine still going.
				gun.t = minf(gun.t, VetShooter.AIM_SECS - 0.05)
				_pull_down()


## Where he has room at your side: that way if he can, or else the nearest way
## round from there (in a corner he'd end up on top of you).
func _room_by_you(m: VetFloorMan, that_way: Vector3, far: float) -> Vector3:
	for a in [0.0, 0.45, -0.45, 0.9, -0.9, 1.4, -1.4, 1.9, -1.9, 2.5, -2.5]:
		var p := walk.pos + that_way.rotated(Vector3.UP, a) * far
		var q := Vector2(p.x, p.z)
		if m.walk.resolve(q).distance_to(q) < 0.06:
			return p
	return walk.pos + that_way * far


## He goes down a little turned to his left, so that the knee he has up comes
## down beside you and not between your face and his.
func _beside(m: VetFloorMan) -> Vector3:
	return m.pos + (walk.pos - m.pos).normalized().rotated(Vector3.UP, 0.44)


## The nearer one, or the one who has had less of it.
func _pull_down() -> void:
	var best := ""
	var least := INF
	for role in men:
		var m: VetFloorMan = men[role]
		if m.mode != VetDashMan.FREE:
			continue
		var c := _flat(m.pos, walk.pos) + 2.2 * float(hurt[role])
		if c < least:
			least = c
			best = role
	if best == "":
		return
	_grab = {"who": best, "stage": "run", "t": 0.0}
	var m: VetFloorMan = men[best]
	m.low = false
	m.top = 4.6
	_note("up: %s runs" % best)
	Sfx.play_from("armour_move", place, m.pos + Vector3.UP, 0.0, 0.08)


func _let_go() -> void:
	var m: VetFloorMan = men[_grab.who]
	m.let_hand("r", 0.45)
	if _last_hit == _grab.who and _grab.stage == "hold":
		m.nurse(4.5)
	else:
		m.let_hand("l", 0.35)
	m.low = true
	m.top = 1.9
	m.bend = false
	m.facing = false
	_grab.stage = "let"
	_grab.t = 0.0
	_low_told = 3.0


## His hand on you: where your shoulder would be, just under your eyes.
func _on_your_shoulder(m: VetFloorMan, s: String) -> Array:
	var you := walk.pos + Vector3.UP * (eye - 0.10)
	var to := you - m.pos
	to.y = 0.0
	to = to.normalized()
	var p := you - to * 0.20 + m.right() * (0.12 if s == "r" else -0.12) + Vector3.UP * (0.04 if s == "l" else -0.02)
	# (as far as his arm goes)
	var sh := m.part(s + "_upper")
	p = sh + (p - sh).limit_length(0.57)
	return [p, (to + Vector3.DOWN * 0.45).normalized(), (Vector3.DOWN * 0.9 + to * 0.35).normalized(), 0.55, (m.right() * (0.8 if s == "r" else -0.8) + Vector3.DOWN * 0.4).normalized()]


# ================================================================ where they are

func _where(_dt: float) -> void:
	if not _end.is_empty():
		return
	for role in men:
		var m: VetFloorMan = men[role]
		if not _grab.is_empty() and _grab.who == role and _grab.stage != "let":
			continue
		var home := FIRST_HOME if role == "first" else SECOND_HOME
		if docket_got and _paper.get("gone", false):
			home = Vector3(-0.10, 0, 1.62) if role == "first" else Vector3(2.34, 0, 1.42)
		if role == "second" and _by_him and (not eyes or _eye_shot or clock < float(_said.get("thanks", 0.0)) + 2.0):
			home = _head + Vector3(0.62, 0, 0.42)
			home.y = 0.0
		# (not where you are)
		var off := home - walk.pos
		off.y = 0.0
		if off.length() < 1.05:
			home = walk.pos + (off.normalized() if off.length() > 0.05 else Vector3.BACK) * 1.05
		if m.goal == null or _flat(m.goal, home) > 0.12:
			m.goal = home
		var aim := gun.state == VetShooter.AIM
		if role == "second" and _by_him and not eyes:
			m.look = _head + Vector3.UP * 0.1
			m.turn_to = _head
		elif aim:
			m.look = K.HOLE + Vector3(0, 0.3, 0)
			m.turn_to = K.HOLE
		else:
			m.look = cam.global_position
			m.turn_to = walk.pos.lerp(K.HOLE, 0.35)


# ================================================================ the shot

func _aim() -> Vector3:
	if not _grab.is_empty() and _grab.stage in ["pull", "hold"]:
		return _his_back(men[_grab.who])
	if _eye_shot:
		return GOOD_AT
	# (you may have crept into its way since: then it's something else)
	if not _target.is_empty() and gun.state == VetShooter.AIM and _past_you(_target.at):
		_target = {}
	if _target.is_empty():
		_target = _next()
	return _target.at


func _his_back(m: VetFloorMan) -> Vector3:
	return m.part("chest") - m.fore() * 0.13 + m.right() * 0.13 + Vector3.UP * 0.07


## The nearest thing to you that is still whole, with nobody in the way of it.
func _next() -> Dictionary:
	var best := {}
	var least := INF
	for again in 2:
		for i in THINGS.size():
			var e: Array = THINGS[i]
			if _broken.has(i) and again == 0:
				continue
			var p: Vector3 = e[1]
			if _past_you(p):
				continue
			var clear := true
			for m: VetFloorMan in men.values():
				clear = clear and _by(p, m.pos + Vector3.UP * 0.8) > 0.55
			if not clear:
				continue
			var d := _flat(p, walk.pos) + (0.0 if _look_at(p, 52.0) else 1.8)
			if d < least:
				least = d
				best = {"i": i, "at": p, "out": (e[2] as Vector3).normalized(), "tag": e[0], "what": e[3]}
		if not best.is_empty():
			return best
	# (you're in the way of all of it: whatever you're least in the way of)
	var most := -INF
	for i in THINGS.size():
		var room := _room_for_you(THINGS[i][1])
		if room > most:
			most = room
			best = {"i": i, "at": THINGS[i][1], "out": (THINGS[i][2] as Vector3).normalized(), "tag": THINGS[i][0], "what": THINGS[i][3]}
	return best


## Would a bolt to `at` go past close to you, low as you are, or standing up
## and moving on while it's on its way (more than half a second)?
func _past_you(at: Vector3) -> bool:
	return _room_for_you(at) < 0.0


## How much further than it must it stays from you (metres).
func _room_for_you(at: Vector3) -> float:
	var least := INF
	for ahead in [0.0, 0.3, 0.6]:
		var here := walk.pos + Vector3(walk.vel.x, 0, walk.vel.z) * float(ahead)
		for e in [[eye, 0.72], [0.4, 0.6], [1.34, 0.65]]:
			least = minf(least, _by(at, here + Vector3.UP * float(e[0])) - float(e[1]))
	return least


## How near a bolt on its way to `at` goes past p.
func _by(at: Vector3, p: Vector3) -> float:
	var a := gun.eye
	var u := clampf((p - a).dot(at - a) / (at - a).length_squared(), 0.0, 1.0)
	return p.distance_to(a.lerp(at, u))


func _shot(hit: Dictionary) -> void:
	var at: Vector3 = hit.at
	var out: Vector3 = hit.out
	Sfx.play_from("bolt_past", place, walk.pos + Vector3.UP * 0.9, 2.0, 0.1)
	if not _grab.is_empty() and _grab.stage in ["pull", "hold"]:
		_hit_him(at, out)
	elif _eye_shot:
		_eye_shot = false
		_note("the good chair")
		_last_hit = "chair"
		_breaks("cloth", "good", GOOD_AT, GOOD_OUT.normalized())
		_rock = {"t": 0.0, "way": -out}
		hud.hit(0.18)
		var m: VetFloorMan = men.second
		if m.mode == VetDashMan.FREE and _by_him:
			m.cower()
		_say("second", "...Thank you, sir.", 1.7, "thanks")
	else:
		if _target.is_empty():
			_target = _next()
		_broken[int(_target.i)] = true
		_last_hit = String(_target.tag)
		_note("hits " + _last_hit)
		_breaks(_target.what, _target.tag, _target.at, _target.out)
		if _flat(at, walk.pos) < 2.2:
			hud.hit(0.12)
	_target = {}


func _hit_him(at: Vector3, out: Vector3) -> void:
	var role: String = _grab.who
	var m: VetFloorMan = men[role]
	_grab.stage = "hold"
	_grab.t = 0.0
	if int(hurt[role]) < MOST_HURT:
		hurt[role] = int(hurt[role]) + 1
	_last_hit = role
	_note("hit %s" % role)
	fx.strike(at, out, "none", 1.0)
	fx.flash(at + out * 0.2, 9.0, 0.3)
	Sfx.play_from("hit_armour", place, at, 5.0, 0.05)
	Sfx.play("hit", -4.0, 0.05)
	hud.hit(0.55)
	hud.radio(_voices[role], Veteran.name_of(role), "Ah!", true)
	var push := -out
	push.y = 0.0
	m.rig.body.rock(push.normalized(), 1.35)
	for i in 5:
		fx.puff(at + out * 0.08, 0.35 + 0.1 * i, 0.4, Vector3.UP * (0.35 + 0.1 * i) + out * 0.2, 1.8 + 0.3 * i, Color(0.35, 0.36, 0.4))
	# A black star on his back plate, for good.
	var s := VetLobbyKit.scorch(place, at, out, 0.30, 1.0)
	_stick(s, m.rig)


## Hang something on his back where it is now.
func _stick(n: Node3D, r: TrooperRig) -> void:
	var b := BoneAttachment3D.new()
	b.bone_idx = r._bone.chest
	r._sk.add_child(b)
	n.reparent(b, true)


func _breaks(what: String, tag: String, at: Vector3, out: Vector3) -> void:
	match what:
		"lamp":
			fx.strike(at, out, "none", 0.8)
			Sfx.play_from("lamp_break", place, at, 2.0, 0.05)
			(place.parts.corner_lamp as Light3D).visible = false
			_bits(at, out, [_mat("d9c08a", 0.7), _mat("f0e2bd", 0.7)], 14, 0.02, 0.06, 0.25)
		"books":
			fx.strike(at, out, "none", 0.7)
			Sfx.play_from("cover_smash", place, at, 0.0, 0.08, 1.1)
			var m := [_mat("6d3430", 0.8), _mat("2f4a55", 0.8), _mat("7a6a3a", 0.8), _mat("d8cfb8", 0.9), _mat("cfc6b0", 0.9)]
			for i in 6:
				_bit(at + fx._ball() * 0.12, out, m[i % 3], Vector3(0.13, 0.028, 0.18), 0.8)
			for i in 16:
				_bit(at + fx._ball() * 0.12, out, m[3 + i % 2], Vector3(randf_range(0.05, 0.13), 0.002, randf_range(0.06, 0.17)), 1.25)
			_dust(at, out, Color("cfc4a8"))
		"cloth":
			fx.strike(at, out, "none", 0.8)
			Sfx.play_from("cover_smash", place, at, -2.0, 0.08, 1.15)
			_burn(at, out, 0.30, place.parts.good if tag == "good" else place)
			_bits(at, out, [_mat("5a2c1c", 0.6), _mat("cfc3a4", 1.0), _mat("e0d6bd", 1.0)], 20, 0.015, 0.05, 0.6)
			_dust(at, out, Color("d8ceb4"))
		_:
			fx.strike(at, out, "none", 0.9)
			Sfx.play_from("cover_smash", place, at, 1.0, 0.08, 0.95)
			_burn(at, out, 0.42, place.parts.table if tag == "table" else place)
			for i in 18:
				# (splinters)
				_bit(at + out * 0.03 + fx._ball() * 0.05, out, _mat("6b3d22" if i % 3 else "c08a55", 0.7), Vector3(randf_range(0.05, 0.17), randf_range(0.004, 0.012), randf_range(0.008, 0.022)), 1.0)
			_dust(at, out, Color("a88a68"))
	fx.shake = maxf(fx.shake, 0.34)
	if tag == "table":
		_rock_table(K.SHOT)


var _mats := {}

func _mat(col: String, rough: float) -> Material:
	if not _mats.has(col):
		_mats[col] = VetKit.worn(Color(col), 6.0, rough, 0.2, 0.0, 0.0)
	return _mats[col]


func _bits(at: Vector3, out: Vector3, mats: Array, many: int, lo: float, hi: float, speed: float) -> void:
	for i in many:
		var k := randf_range(lo, hi)
		_bit(at + fx._ball() * 0.06, out, mats[i % mats.size()], Vector3(k * 1.3, k * 0.6, k), speed)


static var _unit: BoxMesh

func _bit(at: Vector3, out: Vector3, mat: Material, size: Vector3, speed: float) -> void:
	if _unit == null:
		_unit = BoxMesh.new()
		_unit.size = Vector3.ONE
	var v := (out + fx._ball() * 0.75).normalized() * randf_range(0.8, 3.2) * speed + Vector3.UP * randf_range(0.4, 2.0)
	fx.bit(_unit, mat, at, size, v, fx._ball() * 12.0, size.y * 0.5 + 0.003, 0.0, fx._ball() * PI)


func _dust(at: Vector3, out: Vector3, col: Color) -> void:
	for i in 5:
		fx.puff(at + out * 0.08 + fx._ball() * 0.08, randf_range(0.35, 0.8), 0.45, out * randf_range(0.2, 0.9) + fx._ball() * 0.3 + Vector3.UP * 0.15, 1.8, col)


func _burn(at: Vector3, out: Vector3, size: float, on: Node3D) -> void:
	var m := VetLobbyKit.scorch(place, at, out, size, 1.0)
	if on != place:
		m.reparent(on, true)
	fx._marks.append({"n": m, "t": 0.0})


func _rock_table(out: Vector3) -> void:
	var t: Node3D = place.parts.table
	var to := t.position + out * Vector3(1, 0, 1) * 0.16
	var tw := create_tween().set_parallel()
	tw.tween_property(t, "position", to, 0.28).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tw.tween_property(t, "rotation_degrees:y", t.rotation_degrees.y + 9.0, 0.32).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)


## The good chair goes back on its hind legs, comes down again, and stands.
func _chair(dt: float) -> void:
	if _rock.is_empty():
		return
	_rock.t += dt
	var t: float = _rock.t
	var c: Node3D = place.parts.good
	if not _rock.has("from"):
		_rock.from = c.transform
	var way: Vector3 = _rock.way
	way.y = 0.0
	way = way.normalized()
	var a := 0.0
	if t < 0.62:
		a = 0.27 * sin(PI * t / 0.62)
	elif t < 0.86:
		a = 0.06 * sin(PI * (t - 0.62) / 0.24)
	if t >= 0.62 and not _rock.get("down", false):
		_rock.down = true
		Sfx.play_from("crate_land", place, c.position, -8.0, 0.05, 1.3)
	var from: Transform3D = _rock.from
	# (over the edge of its feet that is away from the rifle)
	var pin := from.origin + way * 0.30
	var slide := way * 0.12 * TrooperRig.ease(t / 0.4)
	var turn := Basis(Vector3.UP.cross(way).normalized(), a)
	c.transform = Transform3D(turn * from.basis, pin + turn * (from.origin - pin) + slide)
	if t > 1.0:
		_rock = {}


# ================================================================ what they say

func _say(role: String, text: String, after := 0.0, key := "") -> void:
	_to_say.append([clock + after, role, text, key])


func _speak(_dt: float) -> void:
	if not _to_say.is_empty() and clock >= float(_to_say[0][0]):
		var e: Array = _to_say.pop_front()
		hud.radio(_voices[e[1]], Veteran.name_of(e[1]), e[2])
		_note("%s: %s" % [e[1], e[2]])
		if e[3] != "":
			_said[e[3]] = clock
	# On your way to the door, and his eyes still open.
	if docket_got and not eyes and not _said.has("tea") and _end.is_empty() and _paper.get("gone", false) and walk.pos.z > 0.35:
		_said.tea = clock
		_say("first", "He made us tea.")
		_say("second", "I know he did. Come on.", 2.4)


func _goals() -> void:
	hud.goals([["Get the docket", docket_got], ["Get to the door", not _end.is_empty()], ["Required: General alive", not _end.is_empty()], ["Required: Both men alive", not _end.is_empty()], ["Optional: Close his eyes", eyes]])


func _show(dt: float) -> void:
	_low_told = maxf(0.0, _low_told - dt)
	if not _end.is_empty():
		hud.sniper()
		hud.prompt()
		return
	match gun.state:
		VetShooter.AIM, VetShooter.FLYING:
			hud.sniper("STAY LOW", 1.0 - clampf(gun.t / VetShooter.AIM_SECS, 0.0, 1.0) if gun.state == VetShooter.AIM else 0.0, "", UITheme.ACCENT)
		VetShooter.REST:
			if gun.shots == 0:
				hud.sniper()
			else:
				hud.sniper("MOVE", gun.rest_left() / VetShooter.REST_SECS, "%.1f s" % gun.rest_left(), UITheme.GREEN)
		_:
			hud.sniper()
	if _what == "docket":
		hud.prompt("E", "Take the docket")
	elif _what == "eyes":
		hud.prompt("E", "Close his eyes")
	elif _low_told > 0.0 and open_():
		hud.prompt("", "Stay low")
	else:
		hud.prompt()


# ================================================================ the door

const DOOR_YOU := Vector3(1.28, 0, 1.30)
const DOOR_FIRST := Vector3(-0.36, 0, 1.93)
const AT_CASE := Vector3(-0.30, 0, 2.31)
const DOOR_SECOND := Vector3(0.80, 0, 2.22)
const BY_DOOR := Vector3(2.10, 0, 2.10)      ## and the way round you to it,
const BY_LEFT := Vector3(0.58, 0, 1.30)      ## on either side
const FLIES := 0.62            ## seconds the pistol is in the air to you
const REACH_FOR := 0.40        ## and how long before it's there your hands come up

func _ending(dt: float) -> void:
	if _end.is_empty():
		if not docket_got or not _grab.is_empty() or not _to_say.is_empty() or _dizzy > 0.0:
			return
		if walk.pos.z < 1.25 or _flat(walk.pos, Vector3(1.3, 0, 2.2)) > 1.5:
			return
		if eyes and (_eye_shot or not _said.has("thanks") or clock < float(_said.thanks) + 1.5):
			return
		if not eyes and (not _said.has("tea") or clock < float(_said.tea) + 4.6):
			return
		_end = {"t": 0.0, "at": 0, "from": walk.pos}
		_note("at the door")
		gun.sleep()
		_goals()
		men.first.top = 1.7
		men.second.top = 1.7
		men.first.goal = DOOR_FIRST
		for m: VetFloorMan in men.values():
			m.low = false
			m.let_hand("l", 0.3)
			m.let_hand("r", 0.3)
		men.second.turn_to = K.DOOR + Vector3(0.1, 0, 0.3)
		men.first.turn_to = K.CASE
	var e := _end
	e.t += dt
	var t: float = e.t
	walk.pos = (e.from as Vector3).lerp(DOOR_YOU, TrooperRig.ease(t / 1.6))
	_past_to_door(t)
	_steps(t)
	var first: VetFloorMan = men.first
	var second: VetFloorMan = men.second
	var look := second.part("head").lerp(K.DOOR + Vector3(0, 1.3, 0), 0.35)
	if t > 3.9:
		look = first.part("head") + Vector3(0.1, -0.1, 0)
	if t > 6.0:
		look = second.part("head") + Vector3(-0.35, -0.2, 0)
	if t > 9.3:
		look = K.CASE + Vector3(0.12, 0.42, -0.2)
	if t > 11.7:
		look = second.part("chest").lerp(first.part("head"), 0.45)
	if t > 13.0:
		look = first.part("head") + Vector3(0.25, -0.12, 0)
	if t > 14.6:
		look = K.DOOR + Vector3(0, 1.15, 0)
	_turn_head(look, dt)
	if t > 0.7 and _once("a"):
		_say("second", "Droids on the landing. I can hear them, sir. A lot of them.")
	if t > 4.0 and _once("b"):
		_say("first", "Already? He's only just...")
	if t > 6.2 and _once("c"):
		_say("second", "They came in after us. They've had as long as it takes to make tea.")
	first.look = K.DOOR + Vector3(0, 1.4, 0) if t < 8.6 else K.CASE
	second.look = cam.global_position if t > 1.0 and t < 3.4 or t > 6.4 and t < 8.8 else K.DOOR + Vector3(0, 1.4, 0)
	_case(t)
	if t > 16.4 and _once("dark"):
		_go_dark()


## The second man goes to the door past you and not through you: when you have
## stepped back out of his way, or round behind you if that isn't enough.
func _past_to_door(t: float) -> void:
	if _end.has("goes"):
		return
	var m: VetFloorMan = men.second
	var clear := 9.0
	for at: Vector3 in [walk.pos, DOOR_YOU]:
		var you := Vector2(at.x, at.z)
		clear = minf(clear, you.distance_to(Geometry2D.get_closest_point_to_segment(you, Vector2(m.pos.x, m.pos.z), Vector2(DOOR_SECOND.x, DOOR_SECOND.z))))
	if clear > 0.55:
		m.goal = DOOR_SECOND
		_end.goes = true
	elif t > 1.7:
		m.goal = BY_LEFT if m.pos.x < walk.pos.x else BY_DOOR


func _once(k: String) -> bool:
	if _end.has(k):
		return false
	_end[k] = true
	return true


func _turn_head(to: Vector3, dt: float) -> void:
	var from := walk.pos + Vector3.UP * eye
	var d := to - from
	var yaw := atan2(-d.x, -d.z)
	var pitch := atan2(d.y, Vector2(d.x, d.z).length())
	_end.vy = float(_end.get("vy", 0.0)) + (angle_difference(walk.yaw, yaw) * 30.0 - 11.0 * float(_end.get("vy", 0.0))) * dt
	_end.vp = float(_end.get("vp", 0.0)) + ((pitch - walk.pitch) * 30.0 - 11.0 * float(_end.get("vp", 0.0))) * dt
	walk.yaw += float(_end.vy) * dt
	walk.pitch += float(_end.vp) * dt


## Metal feet on the stairs and along the landing, more of them all the time.
func _steps(t: float) -> void:
	var next := float(_end.get("next", 0.2))
	if t < next:
		return
	var near := clampf(t / 15.0, 0.0, 1.0)
	_end.next = t + lerpf(0.34, 0.13, near) * randf_range(0.8, 1.2)
	Sfx.play_from("step_b1", place, K.DOOR + Vector3(randf_range(-1.5, 2.5), 0.2, lerpf(5.0, 1.2, near)), lerpf(-15.0, -3.0, near), 0.12)
	if randf() < 0.045:
		Sfx.play_from("droid_radio_answer", place, K.DOOR + Vector3(0.6, 1.4, lerpf(4.0, 1.0, near)), lerpf(-16.0, -7.0, near), 0.08)


const KICK := 9.5
const LIFTS := [0.45, 0.72, 0.60]      ## how long he takes to bring each of the three up out of the case

## He kicks the long case open, throws his brother a rifle, and you a pistol.
func _case(t: float) -> void:
	var c: Dictionary = place.parts.case
	var first: VetFloorMan = men.first
	var second: VetFloorMan = men.second
	if t > KICK - 0.62 and _once("kick"):
		first.rig.gesture("rescue/kick_door", 0.16, 1.25)
	if t > KICK and _once("bang"):
		Sfx.play_from("door_ram", place, K.CASE, 0.0, 0.05, 1.35)
		Sfx.play_from("locker_open", place, K.CASE, 0.0, 0.05)
		fx.shake = maxf(fx.shake, 0.3)
		fx.puff(K.CASE + Vector3(0, 0.1, -0.2), 0.8, 0.4, Vector3(0, 0.3, -0.3), 1.6)
	var u := t - KICK
	var tip := 1.0 - pow(1.0 - clampf(u / 0.30, 0.0, 1.0), 2.0) if u > 0.0 else 0.0
	var lid := clampf((u - 0.12) / 0.45, 0.0, 1.0)
	lid = lid * lid * (1.0 + 0.0) if lid < 1.0 else 1.0 - 0.06 * exp(-(u - 0.57) * 7.0) * absf(sin((u - 0.57) * 13.0))
	K.case_set(c, tip, lid)
	if u > 0.42 and _once("closer"):
		first.goal = AT_CASE
	if u > 0.55 and _once("kneel"):
		first.squat_to = 0.40
		first.bend = true
		first.reach("r", _at_gun.bind(first, 0), 0.82)
	if u > 1.38 and _once("up"):
		_lift_gun(0, first)
		first.squat_to = 0.62
	if u > 1.35 and _once("ready"):
		second.turn_to = first.pos
		second.reach("r", _catch.bind(second, "r"), 0.4)
		second.reach("l", _catch.bind(second, "l"), 0.4)
	if u > 1.85 and _once("throw"):
		_throw(second)
	if u > 2.30 and _once("pistol"):
		first.squat_to = 0.40
		first.reach("r", _at_gun.bind(first, 2), 0.55)
	if u > 2.85 and _once("pistol2"):
		_lift_gun(2, first)
		first.squat_to = 0.60
	if u > 3.50 and _once("toss"):
		_toss()
	if u > 3.90 and _once("own"):
		first.squat_to = 0.40
		first.reach("r", _at_gun.bind(first, 1), 0.75)
	if u > 4.65 and _once("own2"):
		_lift_gun(1, first)
		first.squat_to = 0.9
		first.squat_rate = 0.8
	if u > 5.35 and _once("own3"):
		_end.in_hand = -1
		_arm(first, _guns()[1])
		first.squat_to = -1.0
		first.bend = false
	_fly_on(t)


func _guns() -> Array:
	return place.parts.case.guns


## His hand on what lies in the case, or on what he has just taken out of it.
func _at_gun(m: VetFloorMan, i: int) -> Array:
	var g: Node3D = _guns()[i]
	var f := m.fore()
	# lying there
	var lies := [g.global_position + Vector3.UP * 0.05, (f * 0.8 + Vector3.DOWN * 0.7).normalized(), (Vector3.DOWN + f * 0.1).normalized(), 0.75, (m.right() * 0.8 - f * 0.3).normalized()]
	var thrown := int(_end.get("thrown", -1)) == i
	if _end.get("in_hand", -1) != i and not thrown and not (i == 1 and m.armed):
		return lies
	# up in his hand
	var k := TrooperRig.ease((float(_end.t) - float(_end.lift_t)) / float(LIFTS[i]))
	var held := [m.part("r_upper") + f * 0.36 + Vector3.DOWN * 0.26 + m.right() * 0.06, (f + Vector3.DOWN * 0.3).normalized(), (-m.right() * 0.7 + Vector3.DOWN * 0.5).normalized(), 0.9, (m.right() * 0.7 + Vector3.DOWN * 0.6).normalized()]
	if not thrown:
		lies[0] = _end.lift_from
		return VetFloorMan._between(lies, held, k)
	# It has left his hand, and the hand goes on after it a little.
	var way: Vector3 = _end.thrown_way
	var u := TrooperRig.ease((float(_end.t) - float(_end.thrown_t)) / 0.30)
	held[0] = m.rig.global_transform * (_end.thrown_at as Vector3)
	# (somebody behind him: it goes round to him as far as an arm does)
	var go := f.rotated(Vector3.UP, clampf(f.signed_angle_to(way, Vector3.UP), -1.15, 1.15))
	var on := [(held[0] as Vector3) + go * 0.24 + Vector3.UP * 0.10, (go + Vector3.UP * 0.2).normalized(), (-m.right() * 0.75 + Vector3.UP * 0.25).normalized(), 0.05, held[4]]
	return VetFloorMan._between(held, on, u)


func _lift_gun(i: int, m: VetFloorMan) -> void:
	var g: Node3D = _guns()[i]
	_end.in_hand = i
	_end.lift_t = _end.t
	_end.lift_from = g.global_position + Vector3.UP * 0.05
	g.reparent(place, true)
	_end.grip = (m.rig.global_transform.affine_inverse() * g.global_transform)
	_end.grip_off = g.global_position - _hand_at(m)
	Sfx.play_from("rack_grab", place, g.global_position, -3.0, 0.06)


func _hand_at(m: VetFloorMan) -> Vector3:
	return m.part("r_palm")


## Where the second man's hands wait for it, and then have it.
func _catch(m: VetFloorMan, s: String) -> Array:
	var f := m.fore()
	var k := 1.0 if s == "r" else -1.0
	var p := m.part(s + "_upper") + f * (0.44 if s == "l" else 0.36) + Vector3.DOWN * (0.16 if s == "l" else 0.26) - m.right() * (0.05 * k)
	return [p, (f + Vector3.UP * 0.35).normalized(), (-m.right() * k * 0.8 + Vector3.UP * 0.4).normalized(), 0.25, (m.right() * k * 0.6 + Vector3.DOWN).normalized()]


func _thrown(i: int, to: Vector3) -> void:
	var m: VetFloorMan = men.first
	var way := to - m.pos
	way.y = 0.0
	_end.in_hand = -1
	_end.thrown = i
	_end.thrown_t = _end.t
	_end.thrown_way = way.normalized()
	_end.thrown_at = m._own.r.now[0] if m._own.has("r") else m.rig.to_local(m.part("r_palm"))


func _throw(to: VetFloorMan) -> void:
	var g: Node3D = _guns()[0]
	_thrown(0, to.pos)
	_end.fly = {"g": g, "t0": _end.t, "from": g.global_transform, "to": to, "secs": 0.52}
	Sfx.play_from("broom_sweep", place, g.global_position, -8.0, 0.06, 1.6)


func _toss() -> void:
	var g: Node3D = _guns()[2]
	_thrown(2, walk.pos)
	_pistol = g
	_end.toss = {"t": 0.0, "from": g.global_transform}
	Sfx.play_from("broom_sweep", place, g.global_position, -10.0, 0.06, 1.9)


func _fly_on(t: float) -> void:
	var i := int(_end.get("in_hand", -1))
	if i >= 0:
		# It hangs in his hand, and comes upright as he lifts it.
		var g: Node3D = _guns()[i]
		var m: VetFloorMan = men.first
		var k := TrooperRig.ease((t - float(_end.lift_t)) / float(LIFTS[i]))
		var lying: Transform3D = m.rig.global_transform * (_end.grip as Transform3D)
		var held := Basis.looking_at((m.fore() * 0.6 - m.right() * 0.7 + Vector3.UP * 0.35).normalized(), Vector3.UP)
		g.global_transform = Transform3D(Basis(lying.basis.get_rotation_quaternion().slerp(held.get_rotation_quaternion(), k)), _hand_at(m) + (_end.grip_off as Vector3) * (1.0 - k) + held.y * -0.0)
	if _end.has("fly"):
		var f: Dictionary = _end.fly
		var m: VetFloorMan = f.to
		var u := clampf((t - float(f.t0)) / float(f.secs), 0.0, 1.0)
		var a: Transform3D = f.from
		var mid := m.pos + m.fore() * 0.46 + Vector3.UP * 1.14
		var held := Basis.looking_at((m.fore() * 0.5 - m.right() * 0.3 + Vector3.UP * 0.9).normalized(), Vector3.UP.cross(m.right()))
		var p := a.origin.lerp(mid, u) + Vector3.UP * 0.34 * 4.0 * u * (1.0 - u)
		(f.g as Node3D).global_transform = Transform3D(Basis(a.basis.get_rotation_quaternion().slerp(held.get_rotation_quaternion(), TrooperRig.ease(u))), p)
		if u >= 1.0:
			_end.erase("fly")
			_arm(m, f.g)
	for c in _end.get("caught", []):
		# (from where he got it into the hold his arms are still coming up to)
		var over := clock - float(c[2])
		if over < 0.7:
			c[0].rig.gun_lead((c[1] as Transform3D).interpolate_with(c[0].rig.gun_held(), TrooperRig.ease(over, 0.1, 0.7)), true)


## It is his now: from where it is into his hands as he holds a rifle.
func _arm(m: VetFloorMan, g: Node3D) -> void:
	if m.rig.gun_node() == null:
		return
	var at := g.global_transform
	g.visible = false
	m.armed = true
	m.rig.gun_away = false
	var here := m.rig.global_transform.affine_inverse() * at
	m.rig.gun_lead(here, true)
	_end.get_or_add("caught", []).append([m, here, clock])
	m.let_hand("r", 0.45)
	m.let_hand("l", 0.7)
	m.turn_to = K.DOOR if m == men.second else m.pos + Vector3(0.25, 0, 1.0)
	Sfx.play_from("rack_grab", place, at.origin, 0.0, 0.05)
	Sfx.play_from("rifle_check", place, at.origin, -2.0, 0.05)


func _pistol_on(dt: float) -> void:
	if _pistol == null or not _end.has("toss"):
		if _yours.shown and clock > 0.05:
			_yours.clear()
		return
	var f: Dictionary = _end.toss
	f.t += dt
	var u := clampf(float(f.t) / FLIES, 0.0, 1.0)
	if f.t >= FLIES - REACH_FOR and not f.has("hands"):
		f.hands = true
		_yours.reach()
	_yours.follow(dt)
	if f.has("got"):
		if f.t >= FLIES + 0.45 and not f.has("check"):
			f.check = true
			Sfx.play("rifle_check", -4.0, 0.05, 1.15)
		return
	var a: Transform3D = f.from
	var to := _yours.wants() if f.has("hands") else cam.global_transform * Transform3D(Basis.IDENTITY, VetHands.CATCH_AT)
	# (it goes for where they'll be, and only at the end for just how they are)
	var p := a.origin.lerp((cam.global_transform * VetHands.CATCH_AT).lerp(to.origin, smoothstep(0.6, 1.0, u)), u) + Vector3.UP * 0.22 * 4.0 * u * (1.0 - u)
	_pistol.global_transform = Transform3D(Basis(a.basis.get_rotation_quaternion().slerp(to.basis.get_rotation_quaternion(), u)), p)
	if u >= 1.0:
		f.got = true
		_pistol.visible = false
		_yours.caught()
		Sfx.play("rack_grab", 0.0, 0.05, 1.2)
		_note("pistol")


func _go_dark() -> void:
	_note("dark")
	if DisplayServer.get_name() != "headless":
		await hud.fade_out(0.55)
	_over()
