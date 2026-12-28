class_name VetRise
extends Node
## Out of the breach and up into the fight on the landing, in one shot (Casper,
## Dec 28: "Need a better transition from the breach into the fight into
## combat"). The view leaves your eyes in Odom's doorway, goes out over the two
## men behind their cover, round behind their backs so that you see down the
## landing what they're shooting at, and up to where a fight is played from. The
## same men are behind the same furniture and nobody stops shooting.
##
## It can, because the landing out there and the fight's are the same one
## (VetBreachLanding): whatever stands at a place in the scene stands 10.65 m
## and 3.32 m off it in the fight. The fight is built in the black before the
## breach begins and waits out of sight. Then both pictures move as one while
## the scene's goes out over the fight's.
##
##   var r := VetRise.new(main)        in the black: the fight is built
##   await r.go(stage, off)            from what you see now; back when the
##                                     camera is up and the fight is yours
##   r.stop()                          nothing comes of it (the title screen)

const SECS := 3.6              # all of it
const HOLDS := 0.10            # the scene's picture starts to go after so long ...
const GONE := 0.75             # ... and is gone by then
const OUT := Vector3(-9.4, 1.62, 3.0)        # past the door frame first, ...
const ROUND := Vector3(-19.0, 8.0, 10.0)     # ... and round behind their backs,
const DOWN_THERE := Vector3(0.925, -0.342, 0.163)      # looking down the landing over them
# (Both men stay in the picture all the way, and it never turns faster than 70
# degrees a second: worked out, so change one and look at all of it again.)

## The one that waits, for the scene that will want it (vet_breach.gd).
static var waits: VetRise

var main: Node
var view: BattleView
var playing := true            ## BattleView.landing(): no orders yet, no panels
var gone := false              ## the scene's picture is off the screen
var _t := -1.0
var _from := Transform3D.IDENTITY
var _fov := 72.0
var _off := Vector3.ZERO
var _stage: LiveStage
var _still := false            # (Motion: off. The picture changes, the camera doesn't fly.)
var _rings := []               # [ring, its size]: they come in when the men are yours

signal up


func _init(m: Node) -> void:
	name = "VetRise"
	main = m
	view = m.battle.view
	process_mode = Node.PROCESS_MODE_PAUSABLE
	process_priority = -10     # (before the scene and the fight have their turn: one camera for both)


## The fight, built and put away again. `hurt`: as battle.start_landing wants it.
func build(hurt: Dictionary) -> void:
	waits = self
	view.rise = self
	main.battle.start_landing({"hurt": hurt})
	# (what its own opening would still be moving: the camera's way down)
	for t: Tween in view._tweens:
		if t.is_valid():
			t.custom_step(6.0)
	view.camera.global_transform = _end()
	for v: Dictionary in view._units.values():
		_rings.append([v.ring, (v.ring as Node3D).scale])
		(v.ring as Node3D).scale = Vector3.ONE * 0.001
	# It is drawn twice under the black, from both ends, so that nothing has to be
	# got ready when the camera goes.
	if DisplayServer.get_name() != "headless":
		await get_tree().process_frame
		await get_tree().process_frame
		view.camera.global_transform = Transform3D(Basis(Vector3.UP, PI), Vector3(-9.6, 1.45, -0.3))
		await get_tree().process_frame
		await get_tree().process_frame
	if playing and is_inside_tree():
		_put_away(true)


func _put_away(away: bool) -> void:
	for n: Node in [main.battle, view]:
		n.visible = not away
		n.process_mode = Node.PROCESS_MODE_DISABLED if away else Node.PROCESS_MODE_INHERIT


## Up it goes, from where the scene's camera is. `off`: from the scene's
## metres to the fight's.
func go(stage: LiveStage, off: Vector3) -> void:
	_stage = stage
	_off = off
	_from = stage.cam.global_transform.translated(off)
	_fov = stage.cam.fov
	_put_away(false)
	get_viewport().disable_3d = false     # (the scene had the screen to itself: LiveStage)
	main.vn.backdrop(false)
	view.camera.make_current()
	_still = not stage.motion
	_t = 0.0
	_place()
	if view.lull != null:
		# (one of the two, then the other; you, with the camera only just out of your
		# head, last)
		var when := {main.battle.mission.you.t.uid: 2.0}
		var next := 0.65          # (not while the scene still shows through)
		for u: Dictionary in main.battle.alive(Game.REPUBLIC):
			if not when.has(u.t.uid):
				when[u.t.uid] = next
				next += 1.0
		view.lull.blaze(_secs(), when)
	await up


func _secs() -> float:
	return GONE + 0.05 if _still else SECS


func going() -> bool:
	return _t >= 0.0 and playing


func _process(delta: float) -> void:
	if not going() or main.vn.visible and main.vn.paused:
		return
	_t += minf(delta, 0.05)
	_place()
	if _t >= GONE and not gone:
		_scene_off()
	if _t >= _secs():
		_arrive()


## A click or the space bar, and it's up there.
func _input(event: InputEvent) -> void:
	if not going() or _t < 0.25:
		return
	if event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT] \
			or event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER]:
		get_viewport().set_input_as_handled()
		skip()


func _place() -> void:
	var at := _end() if _still else way(_t)
	view.camera.global_transform = at
	view.camera.fov = 45.0 if _still else lerpf(_fov, 45.0, _s(_t / (SECS * 0.8)))
	var k := _s((_t - _secs() + 0.6) / 0.6)
	for r in _rings:
		if is_instance_valid(r[0]):
			(r[0] as Node3D).scale = r[1] * maxf(0.001, k)
	if not gone and _stage != null:
		if not _still:
			_stage.flown = {"at": at.translated(-_off), "fov": view.camera.fov}
		main.vn.modulate.a = 1.0 - smoothstep(HOLDS, GONE, _t)


static func _s(k: float) -> float:
	k = clampf(k, 0.0, 1.0)
	return k * k * k * (k * (k * 6.0 - 15.0) + 10.0)


## Where the camera is after t seconds, in the fight's metres.
func way(t: float) -> Transform3D:
	var end := _end()
	var k := clampf(t / SECS, 0.0, 1.0)
	# (off gently, and it settles for longer than it took to get going; it begins
	# to turn a little before it goes)
	var r := _s(pow(k, 0.7))
	k = _s(pow(k, 0.8))
	var at := _bend(_from.origin.lerp(OUT, k), OUT.lerp(ROUND, k), ROUND.lerp(end.origin, k), k)
	var there := Basis.looking_at(DOWN_THERE, Vector3.UP).get_rotation_quaternion()
	var turn := _from.basis.get_rotation_quaternion().slerp(there, r).slerp(there.slerp(end.basis.get_rotation_quaternion(), r), r)
	return Transform3D(Basis(turn), at)


static func _bend(a: Vector3, b: Vector3, c: Vector3, k: float) -> Vector3:
	return a.lerp(b, k).lerp(b.lerp(c, k), k)


## Where the fight is played from.
func _end() -> Transform3D:
	return view.camera_rest()


## The scene goes: from here on it's all the fight's.
func _scene_off() -> void:
	gone = true
	if is_instance_valid(_stage):
		_stage.flown = {}
		if _stage.place != null and _stage.place.has_method("over_and_out"):
			_stage.place.over_and_out()
		_stage.unseen()
	main.vn.modulate.a = 0.0
	main.vn.backdrop(true)                # (for whatever it plays next: nobody sees it now)


## A click: it is there already.
func skip() -> void:
	if going():
		_t = _secs()
		if not gone:
			_scene_off()
		_place()
		_arrive()


func _arrive() -> void:
	playing = false
	view.rise = null
	view.camera.fov = 45.0
	for r in _rings:
		if is_instance_valid(r[0]):
			r[0].scale = r[1]
	if view.lull != null:
		view.lull.blaze(0.0)
	view._overlay.visible = true
	view.fans.visible = true
	view._update_camera()
	view.landed.emit()
	if waits == self:
		waits = null
	up.emit()


## The scene ended without it (somebody skipped it): the fight as it is.
func at_once() -> void:
	if not playing:
		return
	_put_away(false)
	if _t >= 0.0 and not gone:
		_scene_off()
	gone = true
	_t = _secs()
	view.camera.make_current()
	_arrive()


func stop() -> void:
	if waits == self:
		waits = null
	if playing:
		playing = false
		if is_instance_valid(view):
			view.rise = null
			_put_away(false)
			main.battle.hide()
			view.hide()
	if is_instance_valid(main) and main.vn != null:
		main.vn.modulate.a = 1.0
		main.vn.backdrop(true)
	queue_free()
