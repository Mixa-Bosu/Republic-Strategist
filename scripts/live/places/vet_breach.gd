extends "res://scripts/live/places/vet_flat.gd"
## Out of the flat (Casper, Dec 25: "when we leave the apartment door, much like
## the Nu class shuttle animation I would like a breaching animation where they
## open the door and walk out rifles pointed up"): the flat as the floor part
## left it, and the real landing outside its door (VetBreachLanding).
##
##   [place vet_breach]
##   [view seat you_eyes only]     your eyes; the place walks you
##   [do go]                       all of it, ten seconds. On the way it says
##                                 done("first_out") and done("second_out")
##
## The two come up to the wall left and right of the door, rifles up. A look, a
## nod. The one by the switch puts his hand on it, the door slides, the other is
## through it with his rifle in his shoulder; you after him, and the last one
## after you. It ends where the fight on the landing begins (VetLanding.START).

const Landing := preload("res://scripts/veteran/vet_breach_landing.gd")
const EYES := 1.57
## Where they come from, and where they stand at the wall.
const FROM_FIRST := Vector3(-0.35, 0, 1.75)
const FROM_SECOND := Vector3(2.62, 0, 1.55)
const WALL_FIRST := Vector3(0.30, 0, 2.52)
const WALL_SECOND := Vector3(2.44, 0, 2.55)
const YOU_AT := Vector3(1.30, 0, 0.92)

# seconds
const NOD := 1.75
const NOD_BACK := 2.2
const HAND := 2.35
const PRESS := 3.0
const FIRST_GOES := 3.35
const YOU_GO := 4.1
const SECOND_GOES := 5.45
const OVER := 10.6

var go := {}                   ## role -> VetBreachMan
var outside := {}
var droids: Array = []         ## [rig, from, to, when he's there]
var _t := -1.0
var _at := {}
var _walked := 0.0
var _you_z := 0.0
var _yaw := 0.0
var _yaw_v := 0.0
var _pitch := 0.0
var _pitch_v := 0.0
var _pistol: Node3D
var _taken := false
var _steps_next := 0.3
var _my_step := 0.0


func _init() -> void:
	super()
	_landing = true


func build(_args: Array) -> void:
	super(["shot"])
	outside = Landing.build(self)
	mark("you_eyes", YOU_AT + Vector3(0, EYES, 0), 0)
	mark("you", YOU_AT, 0)
	start = "you"
	docket.visible = false                    # (it's in your pocket)
	K.case_set(parts.case, 1.0, 1.0)
	for g: Node3D in parts.case.guns:
		g.visible = false                     # (and they have these)
	if Veteran.state().get("eyes", false):
		Odom.face(men.odom).stare = false
	(parts.hall_lamp as Light3D).position = K.DOOR + Vector3(0.1, 2.25, 2.0)
	_droids()
	_you_z = YOU_AT.z


func _people(shot: bool) -> void:
	mark("from_first", FROM_FIRST, 42)
	mark("from_second", FROM_SECOND, 0)
	for role in ["first", "second"]:
		var r := person(role, "from_" + role, {"gun": true})
		r.play_anim(VetBreachMan.STANDS, 0.0, 0.3)
		var m := VetBreachMan.new(r)
		m.ready = 1.0
		m._ready_is = 1.0
		go[role] = m
		legs[role] = m
	var o := Odom.make(self)
	o.transform = marks["odom"]
	men["odom"] = o
	_own("odom", o, "easy", STAND)
	legs.odom.pace = 0.95
	parts["case"] = K.case_that_opens(self)


## Those who are out there when the fight begins (VetLanding.POSTS): the ones on
## the stairs still coming up.
func _droids() -> void:
	for e in [["b1", Vector2i(2, 9), 9.2], ["b1", Vector2i(2, 7), 8.1], ["b1", Vector2i(3, 10), 10.2]]:
		var to := Landing.cell(e[1])
		_droid(e[0], to - Vector3(3.6, 0, 0), to, e[2])
	for c in VetLanding.POSTS.commando:
		_droid("commando", Landing.cell(c), Landing.cell(c), 0.0)
	for c in VetLanding.POSTS.b2:
		_droid("b2", Landing.cell(c), Landing.cell(c), 0.0)


func _droid(kind: String, from: Vector3, to: Vector3, when: float) -> void:
	var d := DroidRig.create(false, false, false, kind)
	add_child(d)
	d.position = from
	d.rotation.y = PI / 2 if to.x < 0.0 else -PI / 2
	droids.append([d, from, to, when])


# ================================================================ every frame

func tick(delta: float) -> void:
	_mine_now()
	super(delta)
	if delta <= 0.0:
		return
	if _t >= 0.0:
		_t += delta
		_plan()
	for role in go:
		(go[role] as VetBreachMan).tick(delta)
	_you_walk(delta)
	_them(delta)


## The two are ours, not the scene player's.
func _mine_now() -> void:
	if _taken or stage == null or not stage.men.has("first"):
		return
	_taken = true
	for role in go:
		_mine(role, true)
		(stage.men[role] as LiveMan).free = true
	_dead("odom")                             # (the scene player has him only now: he'd have got up for it)
	_pistol = Guns.model("dc17")
	if _pistol != null:
		stage.cam.add_child(_pistol)
		LiveStage.show_up(_pistol)


func _exit_tree() -> void:
	if _pistol != null and is_instance_valid(_pistol):
		_pistol.queue_free()


func _do_go() -> void:
	_t = 0.0
	await _until(func(): return _t >= OVER, OVER + 5.0)


func _once(k: String, when: float) -> bool:
	if _at.has(k) or _t < when:
		return false
	_at[k] = true
	return true


func _plan() -> void:
	var first: VetBreachMan = go.first
	var second: VetBreachMan = go.second
	if _once("up", 0.05):
		first.go([Vector3(0.0, 0, 2.30), WALL_FIRST], deg_to_rad(86))
		second.go([Vector3(2.60, 0, 2.1), WALL_SECOND], deg_to_rad(-86))
	# a look, a nod, and the same back
	if _once("sees", 1.25):
		first.looks(-4, 2)
		second.looks(4, 0)
	if _once("nod", NOD):
		second.nod()
	if _once("nod_back", NOD_BACK):
		first.nod()
	if _once("hand", HAND):
		second.free_hand(true)
		second.looks(52, 8)
		second.hand("l", _on_switch, 0.62, Vector3(0, 0.02, -0.05))
	if _once("press", PRESS):
		Sfx.play_from("ui_tab", self, K.PANEL, -4.0, 0.03, 0.8)
		Sfx.play_from("field_door", self, K.DOOR + Vector3(0, 1.2, 0), -5.0, 0.03, 1.15)
	(parts.door as Node3D).position.x = K.DOOR.x + 1.10 * TrooperRig.ease((_t - PRESS - 0.08) / 0.5)
	if _once("off", PRESS + 0.4):
		second.takes_it(0.8)
		second.looks(0, 0)
	if _once("on", PRESS + 1.3):
		second.let_go("l", 0.2)
	# out: his rifle comes down into his shoulder as he goes
	if _once("first", FIRST_GOES):
		first.ready = 0.0
		first.eye = 0.75
		first.go([Vector3(0.88, 0, 2.62), Vector3(1.26, 0, 3.25), Vector3(1.62, 0, 4.25), Vector3(2.45, 0, 5.35), Landing.cell(VetLanding.START.first) + Vector3(-0.2, 0, -0.1)], deg_to_rad(68))
	if _once("first_r", FIRST_GOES + 1.35):
		done.emit("first_out")
		first.aims(-44)
	if _once("first_l", FIRST_GOES + 2.35):
		first.aims(30)
	if _once("first_on", FIRST_GOES + 4.0):
		first.stand = VetBreachMan.AIMING
		first.aims(12)
	if _once("second", SECOND_GOES):
		second.ready = 0.0
		second.eye = 0.85
		second.go([Vector3(1.90, 0, 2.62), Vector3(1.46, 0, 3.12), Vector3(1.95, 0, 4.1), Vector3(2.12, 0, 6.2), Vector3(2.2, 0, 8.0), Landing.cell(VetLanding.START.second)], deg_to_rad(-70))
	if _once("second_l", SECOND_GOES + 1.5):
		second.aims(34)
	if _once("second_r", SECOND_GOES + 2.5):
		done.emit("second_out")
		second.aims(-50)


## His left hand on the switch: flat, its fingers up.
func _on_switch() -> Array:
	var m: VetBreachMan = go.second
	var in_ := 0.012 * TrooperRig.ease((_t - PRESS + 0.12) / 0.1) * (1.0 - TrooperRig.ease((_t - PRESS - 0.1) / 0.2))
	return [K.PANEL + Vector3(0.0, -0.05, -0.062 + in_), Vector3(-0.35, 0.9, 0.12), Vector3(0, 0, 1), m.rig.global_basis.inverse() * Vector3(0.75, -0.6, -0.4), 0.12]


# ================================================================ you

## Between them: you wait two steps back, and go when the first one is through.
func _you_walk(delta: float) -> void:
	if stage == null or stage.view != "seat":
		return
	var to := YOU_AT.z
	var speed := 0.0
	if _t > YOU_GO:
		var u := _t - YOU_GO
		var was := _you_z
		_you_z = move_toward(_you_z, 4.05, 1.18 * TrooperRig.ease(u / 0.7) * TrooperRig.ease((4.05 - _you_z) / 0.55 + 0.12) * delta)
		speed = (_you_z - was) / maxf(delta, 0.001)
		to = _you_z
	_walked += speed * delta
	_my_step += speed * delta
	if _my_step > 0.68:
		_my_step = 0.0
		Sfx.play_from("step_ground", self, Vector3(YOU_AT.x, 0.1, to), -11.0, 0.08)
	# where you look
	var look := Vector3(1.32, 1.42, 3.0)
	if _t > SECOND_GOES - 0.9:
		look = Vector3(1.9, 1.35, 7.0)
	if _t > SECOND_GOES + 0.7:
		look = Vector3(1.25, 1.35, 8.0)
	if _t > SECOND_GOES + 2.6:
		look = Vector3(-0.6, 1.3, 8.0)
	# (out of the doorway you step to the right of it: he has to get by)
	var eyes := Vector3(YOU_AT.x - 0.42 * TrooperRig.ease((to - 2.95) / 1.05), EYES, to)
	var d := look - eyes
	var yaw := atan2(d.x, d.z)
	var pitch := -atan2(d.y, Vector2(d.x, d.z).length())
	var dt := minf(delta, 0.05)
	_yaw_v += (angle_difference(_yaw, yaw) * 9.0 - _yaw_v * 6.0) * dt
	_yaw += _yaw_v * dt
	_pitch_v += ((pitch - _pitch) * 9.0 - _pitch_v * 6.0) * dt
	_pitch += _pitch_v * dt
	var k := clampf(speed / 1.2, 0.0, 1.0) if stage.motion else 0.0
	var phase := _walked / 0.68 * PI
	eyes += Vector3(0.012 * sin(phase), 0.016 * absf(sin(phase)) - 0.008, 0) * k
	stage._seat = Transform3D(Basis.from_euler(Vector3(_pitch, _yaw, 0.0)), eyes)
	if _pistol != null:
		var bob := Vector3(0.002 * sin(_clock * 1.1) + 0.006 * sin(phase) * k, 0.003 * sin(_clock * 1.9) - 0.007 * absf(cos(phase)) * k, 0)
		_pistol.transform = Transform3D(Basis.from_euler(Vector3(0.05, 0.10, -0.03)), VetFloor.RACK + bob)


## Metal feet out there: louder once the door is open. Then they've seen you.
func _them(delta: float) -> void:
	var t := maxf(_t, 0.0)
	_steps_next -= delta
	if _steps_next <= 0.0 and t < 9.5:
		_steps_next = rng.randf_range(0.14, 0.28)
		Sfx.play_from("step_b1", self, Vector3(lerpf(-9.0, -6.5, rng.randf()), 0.2, rng.randf_range(6.0, 10.0)), -8.0 if t < PRESS else -2.0, 0.12)
	for e in droids:
		var d: DroidRig = e[0]
		var from: Vector3 = e[1]
		var to: Vector3 = e[2]
		var there: float = e[3]
		if from.is_equal_approx(to):
			d.state = DroidRig.AIM if t > PRESS + 1.9 else DroidRig.IDLE
			continue
		var gone := clampf((t - there) * 1.25 + from.distance_to(to), -2.0, from.distance_to(to))
		d.position = from + (to - from).normalized() * maxf(gone, 0.0)
		# (up the last of the stairs)
		d.position.y = minf(0.0, (d.position.x + 9.75) * 0.53)
		d.drive("walk_forward" if t < there else "idle_aiming", 0.85 if t < there else 1.0, 0.3)
		var way := atan2(YOU_AT.x - d.position.x, 5.0 - d.position.z)
		d.rotation.y = lerp_angle(PI / 2, way, TrooperRig.ease((t - there + 0.6) / 0.8))
