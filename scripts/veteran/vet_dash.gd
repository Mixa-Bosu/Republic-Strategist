class_name VetDash
extends VetPart
## Chapter six: you are the pilot, seen from behind, with a cutter on your belt
## and two respirators over your shoulders. Thirty metres of street, the steps,
## a glass front that is locked, a lobby, and the one with the rifle in a
## window across the street. There is no shooting back.
##
##   begin({"filters": [71, 66, 68]})     what is left in the helmets upstairs
##   over({"how": "won", "filters": [..], "hits": n})
##   reached({"stage": 0 to 2, "filters": [..]})      a checkpoint: begin() takes it as "at"
##
## WASD: run, the way the camera looks. Mouse: look. Space or Ctrl: into cover,
## and out of it. He presses himself against what he runs into by himself.
## The rules: a glint and a whine, then the shot (VetShooter). In the open he is
## hit: twice he rolls back into cover, the third time he falls, they call him
## from upstairs, and it is again from the last checkpoint (street, front, lobby).
## Cover doesn't last: a pillar takes two.

enum {STREET, FRONT, LOBBY}

const REACH := 2.7               # how far off a cover he throws himself at it
const AIR_LOW := [20.0, 15.0, 17.0]      # the filters never go below this: the next scene (two.txt) begins at 19, 14, 16
const AIR_RATE := [0.70, 0.70, 0.71]      # per second, down to AIR_SLOW; then slower and slower
const AIR_SLOW := 26.0
const FIFTY := "I'm on fifty-one. Is that good?"
const DOORS_SECS := 3.0
const DOOR := Vector3(0, 0, 0.9)
## When somebody is really stuck in the lobby: so long without getting any
## nearer to the lift (s), or fallen so often in there.
const STUCK := 35.0
const STUCK_FALLS := 2
const LIFT := Vector3(VetLobbyKit.LIFT_X, 0, -17.35)
const TROLLEY_NEAR := 2.1
const PLACES := ["Prism Court", "The front doors", "The lobby"]      # by stage

var man: VetDashMan
var gun: VetShooter
var fx: VetDashFx
var eye := VetRunCam.new()
var pad := Callable()            ## a test plays: () -> {"move": Vector2, "turn": Vector2, "cover": bool}
var air := [71.0, 66.0, 68.0]
var stage := STREET
var strikes := 0                 # hits since the last checkpoint
var hits := 0                    # hits in all
var opened := false              # the glass is gone
var doors_u := 0.0
var restarts := 0
var clock := 0.0
var log_: Array = []             # what happened, for the test
var _cover_key := false
var _was_key := false
var _last: VetDashCover
var _held := 0.0                 # how long his number has waited for his line
var _gap := 5.0                  # how far the first of them is behind the General
var _air_at := []                # the filters when the last checkpoint was reached
var _busy := true                # a fade: nobody plays
var _kept := {}                  # tag -> its box, whole
var _said := {}
var _near := {}
var _near_for := 0.0
var _goal := ""
var _more := ""
var _missed := 0
var _behind_last := 0.0
var _leaving := false
var _lain := -1.0                # seconds since he fell
var _calls := 0
var _fading := false
var _stuck := 0.0                # seconds in the lobby without getting any further
var _nearest := INF              # ... than this from the lift (m)
var _lost := 0                   # how often he fell in there
var _to_cart := 0.0              # he has a look at it for so long
var quick := DisplayServer.get_name() == "headless"      ## no time lost over what nobody sees


func begin(what := {}) -> void:
	super(what)
	set_up("vet_lobby", ["dash"])
	for i in 3:
		air[i] = float((what.get("filters", [71, 66, 68]) as Array)[i])
	var r := VetMen.make(place, "pilot", {"set": "loco", "pack": true, "hoses": false, "flour": 0.3, "gun": true, "pistol": true})
	r.carry = "away"                     # (it is on his thigh: a pistol is no use against that rifle)
	man = VetDashMan.new().setup(r, place, place.solids, place.marks.street_from)
	man.load_up(place)
	man.on_step = _step
	place.men["pilot"] = r
	fx = VetDashFx.new().setup(place, cam)
	place.add_child(fx)
	gun = VetShooter.new().setup(place.solids)
	place.add_child(gun)
	gun.aim_at = _aim
	gun.shot.connect(_shot)
	gun.glint.connect(func(): man.threat = true)
	eye.setup(cam, place.solids)
	eye.yaw = deg_to_rad(-90.0)
	var from: Dictionary = what.get("at", {})
	if from.has("filters"):
		for i in 3:
			air[i] = float(from.filters[i])
	stage = clampi(int(from.get("stage", STREET)), STREET, LOBBY)
	if stage == LOBBY:
		opened = true
		_no_glass()
	if stage > STREET:                    # (what they have said on the way here)
		_said = {"six": true, "legs": true}
		if air[1] < 50.0:
			_said.half = true
	_starts_at()
	_air_at = air.duplicate()
	_gap = air[0] - air[1]
	_filters()
	_say_goal("Reach the lift")
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	hud.fade_in(0.8)
	_busy = false


func skip() -> void:
	_end({"how": "won", "filters": [21, 16, 18], "hits": hits})


func _end(res: Dictionary) -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	finish(res)


# ================================================================ the hand

func _unhandled_input(e: InputEvent) -> void:
	if ended:
		return
	if e is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		eye.turn((e as InputEventMouseMotion).relative)
	elif e is InputEventMouseButton and e.pressed and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


## What is held now: [x right, y forward], and the cover key.
func _hand() -> Vector2:
	if pad.is_valid():
		var h: Dictionary = pad.call()
		eye.turn(h.get("turn", Vector2.ZERO))
		_cover_key = h.get("cover", false)
		return h.get("move", Vector2.ZERO)
	_cover_key = Input.is_key_pressed(KEY_SPACE) or Input.is_key_pressed(KEY_CTRL)
	return VetDash.keys()


static func keys() -> Vector2:
	var v := Vector2.ZERO
	v.y += float(Input.is_physical_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP)) - float(Input.is_physical_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN))
	v.x += float(Input.is_physical_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT)) - float(Input.is_physical_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT))
	return v.limit_length(1.0)


# ================================================================ a frame

func later() -> Array:
	return super() + [VetDashFx.looks(), VetFront.shard_mat()]


func _process(delta: float) -> void:
	if place == null or ended:
		return
	step(minf(delta, 0.05))


## A long frame in two steps, so that nobody runs through a wall.
func step(dt: float) -> void:
	clock += dt
	var h := _hand() if not _busy else Vector2.ZERO
	var pressed := _cover_key and not _was_key
	_was_key = _cover_key
	if not _leaving:
		man.want = eye.flat(h) if not _busy else Vector3.ZERO
		man.threat = gun.state == VetShooter.AIM or gun.state == VetShooter.FLYING
		_to_cart -= dt
		man.look = man.pos + Vector3.UP * 1.4 + eye.ahead() * 8.0 if _to_cart <= 0.0 else (place.trolley.node as Node3D).position + Vector3.UP * 0.9
		man.eye_right = eye.right() * (-1.0 if eye._side < -0.3 else 1.0)
		_take_cover(pressed, dt)
		_at_the_door()
		_at_the_lift(dt)
	man.tick(dt)
	if _lain >= 0.0:
		_lies(dt, pressed)
	if not _busy:
		gun.tick(dt)
		_breathe(dt)
		_stages()
		_words(dt)
	place.tick(dt)
	fx.tick(dt)
	_screen()
	eye.shake = fx.jolt(clock)
	eye.tick(man, dt)


func _step(at: Vector3, speed: float) -> void:
	Sfx.play_from("step_ground", place, at, -13.0 + minf(speed, 5.0) * 1.2, 0.1, 1.05 if at.z < 0.0 else 0.95)
	if randf() < 0.4:
		Sfx.play_from("armour_move", place, at, -20.0, 0.15, 1.1)


# ---------------------------------------------------------------- cover

func _covers() -> Array:
	return place.covers.filter(func(c: VetDashCover): return c.stands and c.kind != "trolley" and (c.at.z < 0.0) == (man.pos.z < 0.6 and opened))


## The best place to get behind, no further than `reach`.
func _best(reach: float) -> Dictionary:
	var best := {}
	for c: VetDashCover in _covers():
		var s := c.slot(man.pos, gun.eye, VetDashMan.GAP, true, place.solids)
		if s.is_empty() or float(s.far) > reach:
			continue
		if best.is_empty() or float(s.far) < float(best.far):
			best = s
	return best


func _take_cover(pressed: bool, dt: float) -> void:
	_near = {}
	if man.mode == VetDashMan.COVER or man.mode == VetDashMan.TAKE:
		if man.cover != null and man.mode == VetDashMan.COVER:
			_last = man.cover
			if pressed and man.want.length() > 0.2:
				man.leave(man.want)
		return
	if man.mode == VetDashMan.PUSH:
		if pressed:
			man.let_go()
		return
	if man.mode != VetDashMan.FREE:
		return
	# The trolley.
	if opened and man.pos.z < -7.0 and man.free_for > 0.5:
		var at := VetDashMan.behind(place.trolley.node)
		var far := Vector2(at.x - man.pos.x, at.z - man.pos.z).length()
		if far < TROLLEY_NEAR and man.pos.z < place.trolley.node.position.z + 0.2:
			_near = {"trolley": true}
			if pressed or far < 0.55 and man.vel.length() < 2.0:
				man.hold_on(place.trolley.node, place.trolley_cover)
				_note("trolley")
				Sfx.play_from("hit_metal", place, at + Vector3.UP, -10.0, 0.1, 1.2)
			return
	var s := _best(REACH)
	if s.is_empty():
		_near_for = 0.0
		return
	_near = s
	_near_for += dt
	var into := man.want.dot(-(s.out as Vector3))
	if pressed or float(s.far) < 0.85 and into > 0.5 and man.free_for > (0.45 if s.cover != _last else 1.8) and (man.pos - (s.mid as Vector3)).dot(s.out) > 0.1:
		man.take(s)
		_near = {}


# ---------------------------------------------------------------- the glass front, the lift

func _in_door() -> bool:
	return not opened and absf(man.pos.x) < 1.9 and man.pos.z < 1.75 and man.pos.z > -0.2


func _at_the_door() -> void:
	if opened or not _in_door() or man.mode != VetDashMan.FREE:
		return
	if not _said.has("rattle") and man.pos.z < 0.75:
		_said.rattle = true
		(place.front.doors as VetFront.Doors).rattle()
	if gun.state == VetShooter.AIM and gun.until_shot() < 0.3:
		man.duck(gun.eye)


func _at_the_lift(dt: float) -> void:
	if not opened:
		return
	if man.mode == VetDashMan.PULL:
		man.pull = lerpf(man.pull, 1.0, 1.0 - exp(-4.0 * dt))
		var was := doors_u
		if man.pulls():
			doors_u = minf(1.0, doors_u + dt / DOORS_SECS)
		_doors()
		if floori(was * 4.0) != floori(doors_u * 4.0):
			Sfx.play_from("hull_hit", place, LIFT + Vector3(0, 1, -0.6), -12.0, 0.1, 1.5)
		if doors_u >= 1.0 and not _leaving:
			_leaving = true
			_note("done")
			hud.goal("")
			hud.sniper()
			gun.sleep()
			_finish()
		return
	if man.mode in [VetDashMan.FREE, VetDashMan.PUSH]:
		var d := Vector2(man.pos.x - LIFT.x, man.pos.z - LIFT.z)
		if absf(d.x) < 0.75 and d.y < 0.55:
			man.take_doors(Vector3(LIFT.x, 0.92, -17.97), Vector3.FORWARD)
			_note("lift")


## As far apart as he has them: a hand's width at the end, in heaves.
func _doors() -> void:
	man.gap = 0.13 * smoothstep(0.0, 1.0, doors_u) + 0.006 * sin(doors_u * 19.0) * minf(1.0, doors_u * 6.0) * (1.0 - doors_u)
	var leaves: Array = place.lift.leaves
	for k in leaves.size():
		(leaves[k] as Node3D).position.x = LIFT.x + (VetLobbyKit.LIFT_W / 4.0 + man.gap) * (-1.0 if k == 0 else 1.0)


func _finish() -> void:
	Sfx.play_from("lift_doors", place, LIFT + Vector3(0, 1, -0.6), -2.0, 0.0, 0.8)
	if DisplayServer.get_name() != "headless":
		await hud.fade_out(0.45)
	_end({"how": "won", "filters": air.map(func(a): return ceili(a)), "hits": hits})


# ---------------------------------------------------------------- the shot

func _aim() -> Vector3:
	if _in_door():
		return Vector3(clampf(man.pos.x, -0.9, 0.9), 1.62, -0.1)
	return man.chest()


func _shot(hit: Dictionary) -> void:
	man.threat = false
	var tag := String(hit.tag)
	var at: Vector3 = hit.at
	var out: Vector3 = hit.out
	if not opened and tag in ["door", "glass"]:
		if _in_door():
			_glass()
			return
		fx.strike(at, out, "none", 0.6)
		return
	if tag == "" and man.hidden():
		# (a corner of him showed: it is the cover that gets it)
		var c := man.cover
		var way := gun.eye - c.at
		way.y = 0.0
		tag = c.id
		out = way.normalized()
		at = c.at + out * minf(c.size.x, c.size.z) * 0.5 + Vector3.UP * minf(c.size.y * 0.7, 1.3)
	if tag == "":
		_hit()
		return
	_missed += 1
	var c := _cover_of(tag)
	var what := "stone"
	if c != null:
		what = {"speeder": "metal", "cart": "metal", "trolley": "metal", "skip": "metal"}.get(c.kind, "stone")
	fx.strike(at, out, what)
	Sfx.play_from("bolt_past", place, man.pos + Vector3.UP * 1.6, -2.0, 0.1)
	_note("strike " + tag)
	if man.rig.body != null and man.hidden():
		man.rig.body.rock(Vector3(-out.x, 0, -out.z), 0.35)
	if c == null:
		return
	if c.kind == "trolley":
		_trolley_hit(out)
		return
	c.hits -= 1
	if c.hits > 0:
		c.show_state()
		return
	c.stands = false
	_down(c, -out)


func _cover_of(tag: String) -> VetDashCover:
	for c: VetDashCover in place.covers:
		if c.id == tag and c.stands:
			return c
	return null


## It has had enough.
func _down(c: VetDashCover, away: Vector3) -> void:
	_note("down " + c.id)
	for b in place.solids.list:
		if b.tag == c.id:
			_kept[c.id] = b
	place.fell(c.id)
	var his := man.cover == c and man.mode in [VetDashMan.COVER, VetDashMan.TAKE]
	c.show_state()
	if c.kind == "pillar":
		fx.pillar(c.at, away)
		var r: Node3D = c.states[-1].find_child("Rubble*", false, false)
		if r != null:
			r.visible = false
			get_tree().create_timer(0.55, false).timeout.connect(func(): r.visible = true)
	else:
		fx.smash(c.at, c.size, c.yaw, [VetLobbyKit.paint("wood"), VetLobbyKit.paint("steel")] if c.kind == "cart" else [VetLobbyKit.paint("pale"), VetLobbyKit.paint("broken")])
	if his:
		var o: Vector3 = man.slot.get("out", away)
		man.leave(o * 0.9)
		man.shove = o * 3.0
		if man.rig.body != null:
			man.rig.body.rock(o, 0.9)
		hud.hit(0.35)


func _trolley_hit(out: Vector3) -> void:
	var n: Node3D = place.trolley.node
	man.shove = -out * 1.6 * Vector3(1, 0, 1)
	var left := (place.trolley.tins as Array).filter(func(t): return t.visible and t.get_parent() == n)
	for i in mini(2, left.size()):
		var tin: Node3D = left[i]
		var at := tin.global_transform
		tin.reparent(fx, true)
		tin.global_transform = at
		fx._bits.append({"n": tin, "v": -out * randf_range(1.0, 2.6) + Vector3(randf_range(-2, 2), randf_range(2.0, 3.6), 0), "w": Vector3(randf_range(-9, 9), 3, randf_range(-9, 9)), "s": Vector3.ONE, "h": 0.05, "rest": false, "wait": 0.0})
	Sfx.play_from("hammer_metal", place, n.position + Vector3.UP, 0.0, 0.1, 0.8)


## The glass goes, all of it at once.
func _glass() -> void:
	opened = true
	_note("glass")
	_missed += 1
	(place.front.doors as VetFront.Doors).smash()
	var n := VetLobbyKit.glass_on(place, Vector2(-4.2, -8.6), Vector2(4.2, -0.1), 0.0, 520)
	n.visible = false
	var o := VetLobbyKit.glass_on(place, Vector2(-4.0, 0.2), Vector2(4.0, 2.0), 0.0, 60, 4, 0.8)
	get_tree().create_timer(0.7, false).timeout.connect(func(): n.visible = true)
	o.visible = true
	_no_glass()
	fx.glass(Vector3(0, 0, 0), 4.1, 3.7)
	hud.flash(Color(1.0, 0.86, 0.8), 0.35, 0.5)
	hud.hit(0.25)


## The front with nothing left in it.
func _no_glass() -> void:
	var f: Dictionary = place.front
	(f.doors as VetFront.Doors).gone = true
	for g in f.glass:
		(g as Node3D).visible = false
	VetFront._teeth(f.node, fx._rng)
	place.solids.drop("door")
	for b in place.solids.list:
		if b.tag == "glass":
			b.shot = false
	place.solids.plan(place.boxes)


func _hit() -> void:
	hits += 1
	strikes += 1
	_note("hit %d" % strikes)
	fx.strike(man.chest() + Vector3.UP * 0.1, (gun.eye - man.pos).normalized(), "none", 0.7)
	Sfx.play_from("hit_armour", place, man.pos + Vector3.UP, 4.0, 0.06, 0.85)
	hud.hit(1.0)
	hud.flash(Color(1.0, 0.5, 0.4), 0.3, 0.45)
	fx.shake = 1.0
	var s := {} if strikes >= 3 else _refuge()
	if man.mode == VetDashMan.PUSH:
		man.trolley = null
	if s.is_empty():
		_falls()
	else:
		man.thrown(gun.eye, s)


## Where he rolls to: the last cover if it still stands, or the nearest one.
func _refuge() -> Dictionary:
	if _last != null and _last.stands and _covers().has(_last):
		var s := _last.slot(man.pos, gun.eye, VetDashMan.GAP, true, place.solids)
		if not s.is_empty() and float(s.far) < 12.0:
			return s
	return _best(12.0)


## The third time he doesn't get up again. They call him from upstairs; then it
## goes on from the last checkpoint.
func _falls() -> void:
	_busy = true
	restarts += 1
	_note("restart %d" % stage)
	_stuck = 0.0
	if stage == LOBBY:
		_lost += 1
	gun.sleep()
	hud.hush()
	hud.goal("")
	hud.sniper()
	hud.dark(0.0)
	hud.prompt()
	_goal = ""
	var way := man.pos - gun.eye
	man.dies(Vector3(way.x, 0.0, way.z).normalized() * 3.4 + Vector3.UP * 0.6)
	if quick:
		_reset()
		return
	_lain = 0.0


## `pressed`: whoever has seen it doesn't have to wait.
func _lies(dt: float, pressed: bool) -> void:
	if _fading:
		return
	var was := _lain
	_lain += dt
	eye.pitch = lerpf(eye.pitch, -0.42, 1.0 - exp(-3.2 * dt))
	if was < 1.15 and _lain >= 1.15:
		for l: Array in VetMain.CALLS[_calls % VetMain.CALLS.size()]:
			_tell(l[0], l[1])
		_calls += 1
	if _lain > 2.0 and not hud.talking() or _lain > 1.15 and pressed or _lain > 9.0:
		_fading = true
		await hud.fade_out(0.5)
		if ended:
			return
		hud.hush()
		_lain = -1.0
		_fading = false
		_reset()
		hud.fade_in(0.6)
		hud.checkpoint(PLACES[stage])


func _reset() -> void:
	strikes = 0
	doors_u = 0.0
	_doors()
	fx.clear()
	for c: VetDashCover in place.covers:
		if not c.stands and _kept.has(c.id):
			place.solids.drop(c.id + "_stump")
			place.solids.list.append(_kept[c.id])
		c.mend()
	place.solids.plan(place.boxes)
	air = _air_at.duplicate()
	_filters()
	var t: Node3D = place.trolley.node
	t.position = Vector3(-1.75, 0, -8.9)
	t.rotation.y = 0.0
	place.trolley_cover.at = t.position
	place.trolley_cover.yaw = 0.0
	place.solids.shift("trolley", t.position, 0.0)
	place.solids.plan(place.boxes)
	_starts_at()
	gun.wake(2.4)
	_busy = false


## At the checkpoint, behind whatever is there.
func _starts_at() -> void:
	match stage:
		STREET:
			man.put(place.marks.street_from)
			eye.yaw = deg_to_rad(-90.0)
		FRONT:
			man.put(Transform3D(Basis(Vector3.UP, deg_to_rad(90.0)), Vector3(-7.4, VetLobbyKit.STREET_Y, 9.0)))
			eye.yaw = deg_to_rad(-75.0)
		LOBBY:
			man.put(Transform3D(Basis(Vector3.UP, PI), Vector3(-5.4, 0, -3.4)))      # (beside the glass: the wall hides him, and there is room for the camera)
			eye.yaw = deg_to_rad(-20.0)
	eye.pitch = -0.08
	if stage == LOBBY:
		eye.snap(man)
	else:
		_settle()


## A start, or a new start: he is behind something already.
func _settle() -> void:
	var s := _best(2.6)
	if not s.is_empty():
		man.put_in(s)
		_last = man.cover
	eye.snap(man)


# ---------------------------------------------------------------- how far he is

func _stages() -> void:
	if gun.state == VetShooter.OFF and restarts == 0 and not _leaving and (man.pos.x > -27.4 or clock > 9.0):
		gun.wake(0.35 if stage == STREET else 2.4)
	var now := stage
	if opened and man.pos.z < -0.5:
		now = LOBBY
	elif stage == STREET and man.pos.x > -8.6:
		now = FRONT
	if now > stage:
		stage = now
		strikes = 0
		_air_at = air.duplicate()
		_note("stage %d" % stage)
		hud.checkpoint(PLACES[stage])
		reached.emit({"stage": stage, "filters": _air_at.duplicate()})


## Metres to the lift, the way he has to go.
func metres() -> float:
	var l := Vector2(LIFT.x, LIFT.z)
	var p := Vector2(man.pos.x, man.pos.z)
	if man.pos.z < 0.0:
		return p.distance_to(l)
	return p.distance_to(Vector2(0, 0)) + l.length()


func _breathe(dt: float) -> void:
	for i in 3:
		var a: float = air[i]
		var k := 1.0 if a > AIR_SLOW else maxf(0.1, pow((a - AIR_LOW[i]) / (AIR_SLOW - AIR_LOW[i]), 1.2) * 0.9 + 0.1)
		if i == 1 and Veteran.is_man("first", "halves"):
			# He says a number: it stands still until he has said it, and then
			# makes up for that.
			if a <= 51.2 and _held < 8.0 and (not _said.has("half") or hud._queue.any(func(e): return e[2] == FIFTY)):
				k = 0.06
				_held += dt
			elif air[0] - a < _gap:
				k *= 1.7
		air[i] = maxf(AIR_LOW[i], a - AIR_RATE[i] * k * dt)
	_filters()


func _filters() -> void:
	hud.filters([["General", air[0]], [Veteran.name_of("first"), air[1]], [Veteran.name_of("second"), air[2]]])


func _say_goal(text: String, more := "") -> void:
	if text == _goal and more == _more:
		return
	_goal = text
	_more = more
	hud.goal(text, more)


func _screen() -> void:
	if _leaving or _lain >= 0.0 or _busy and restarts == 0:
		return
	if man.mode == VetDashMan.PULL:
		_say_goal("Open the lift doors", "%d%%" % int(doors_u * 100.0))
	elif not opened and man.pos.z < 5.0 and absf(man.pos.x) < 4.5:
		_say_goal("Stand by the glass", "%d m" % ceili(maxf(0.0, Vector2(man.pos.x, man.pos.z - 1.0).length() - 0.7)))
	else:
		_say_goal("Reach the lift", "%d m" % ceili(metres()))
	# The rifle: green while he can't fire, red when he is about to.
	match gun.state:
		VetShooter.REST:
			var left := gun.rest_left()
			if gun.shots == 0 and gun.rest < 1.0:
				hud.sniper()
			else:
				hud.sniper("RUN", clampf(left / VetShooter.REST_SECS, 0.0, 1.0), "%.1f s" % left, UITheme.GREEN)
		VetShooter.AIM:
			var left := gun.until_shot()
			if left > 0.45:
				hud.sniper("WAIT", left / VetShooter.AIM_SECS, "%.1f s" % left, UITheme.GOLD)
			else:
				hud.sniper("NOW", 1.0, "", UITheme.ACCENT)
		VetShooter.FLYING:
			hud.sniper("NOW", 1.0, "", UITheme.ACCENT)
		_:
			hud.sniper()
	var open_ := not man.hidden() and not _busy
	hud.dark((0.45 if open_ else 0.2) * smoothstep(0.1, 1.0, gun.t / VetShooter.AIM_SECS) if gun.state == VetShooter.AIM else 0.0)
	if _busy or man.mode == VetDashMan.THROWN or man.mode == VetDashMan.ROLL:
		hud.prompt()
	elif _near.has("trolley"):
		hud.prompt("SPACE", "Push the cart")
	elif not _near.is_empty() and _near_for > 0.12:
		hud.prompt("SPACE", "Cover")
	elif clock < 7.0 and man.pos.x < -27.5:
		hud.prompt("WASD", "Run")
	else:
		hud.prompt()


# ---------------------------------------------------------------- what is said

func _tell(who: String, text: String) -> void:
	match who:
		"pilot":
			hud.radio("pilot", "Pilot", text)
		_:
			hud.radio(String(Veteran.man(who).get("cast", who)), "%s (radio)" % Veteran.name_of(who), text)


## Each line at its place. The two upstairs say theirs only if it's them.
func _words(dt: float) -> void:
	var ha := Veteran.is_man("first", "halves")
	var du := Veteran.is_man("second", "dumpling")
	if gun.shots > 0 and gun.state == VetShooter.REST and gun.t > 0.5:
		_once("six", func(): _tell("pilot", "Chapter six. \"If somebody's shooting at you, land somewhere else.\" ...I'm trying, Sergeant."))
	if _said.has("six") and (man.pos.x > -20.0 or stage > STREET) and du:
		_once("legs", func():
			_tell("second", "Are you running? It sounds like you're running.")
			_tell("pilot", "Just stretching my legs! Where are all the droids?")
			_tell("second", "Up top, looking for us. It's forty floors of stairs.")
			_tell("pilot", "The one with the rifle isn't. He's come down."))
	if ha and air[1] <= 51.4:
		_once("half", func():
			_tell("first", FIFTY)
			if du:
				_tell("second", "It's more than half.")
				_tell("first", "I like half."))
	_behind_last = _behind_last + dt if man.mode == VetDashMan.COVER and man.cover != null and man.cover.id in ["pillar2", "pillar3"] else 0.0
	_the_cart(dt)
	if _behind_last > 0.5 and not hud.talking():
		_once("last", func(): _tell("pilot", "Go on, then. You've missed four times. What's one more?"))


## The cart is there to be found: not a word about it (Casper: "lets remove the
## dialogue and only add it if the player looks really stuck"). Somebody who
## doesn't get any further for a long time, or falls in there again, hears it once.
func _the_cart(dt: float) -> void:
	if stage != LOBBY or _busy or _said.has("cart"):
		return
	if man.mode == VetDashMan.PUSH or man.mode == VetDashMan.PULL:
		_stuck = 0.0
		return
	if metres() < _nearest - 1.5:
		_nearest = metres()
		_stuck = 0.0
	_stuck += dt
	if (_stuck > STUCK or _lost >= STUCK_FALLS and _stuck > 1.5) and man.mode != VetDashMan.THROWN and man.mode != VetDashMan.ROLL and not hud.talking():
		_once("cart", func(): _tell("pilot", "The cleaner's cart. Steel sides. ...I could push that in front of me."))
		_note("hint")
		_to_cart = 2.2


func _once(key: String, what: Callable) -> void:
	if not _said.has(key):
		_said[key] = true
		what.call()


func _note(what: String) -> void:
	log_.append("%.1f %s" % [clock, what])
