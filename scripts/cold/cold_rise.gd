class_name ColdRise
extends VetRise
## Out of your eyes between the shelves and up into the fight for Cold Store
## Nine, in one shot (VetRise does the same out of the breach on Christophsis).
## The inner door opens, the view goes up over your men, the shelves over them
## go, and round to where a fight is played from. Your men stand in the fight
## where they stood in the scene, and go up to the door while you go up.
##
## The hall of the scene lies along the fight's, its inner door is the middle
## bulkhead: MAP turns the one into the other. (The shelves don't match: the
## scene's go up to the ceiling. So the one goes over into the other while the
## camera is still between them, looking down on the men and the floor.)

const LONG_WAY := 4.8          # all of it
const FADES := 0.35            # the scene's picture starts to go after so long ...
const FADED := 1.35            # ... and is gone by then
const NEARER := 3.0            # metres: so much nearer to the door than in the scene
const AFTER_YOU := Vector3(-6.5, 5.0, 0.0)     # up and back from your eyes first, ...
const AROUND := Vector3(-22.0, 13.0, 9.5)      # ... then round to your right,
const DOWN_AT := Vector3(0.73, -0.68, 0.02)    # looking down on their backs and the door
const BULKHEAD := Vector2i(10, 11)
const NEAR_HEAD := 1.5         # metres: nobody sees you from inside your helmet

## Where m1 to m8 stand at the end of story/cold/in.txt (x, z of ColdHall's marks).
const STOOD := [Vector2(-1.5, 11.0), Vector2(-1.05, 13.2), Vector2(1.99, 5.96), Vector2(1.25, 14.6), Vector2(-1.99, 8.75), Vector2(-0.75, 4.3), Vector2(1.35, 11.0), Vector2(1.0, 8.3)]

static var MAP := Transform3D(Basis(Vector3(0, 0, -1), Vector3.UP, Vector3(1, 0, 0)),
	Vector3((BULKHEAD.x - 16.0) * BattleView.CELL - ColdHall.LONG + NEARER, 0.0, 0.0))

var _held := {}                # the door that is still open from the scene


func build(with: Dictionary) -> void:
	waits = self
	view.rise = self
	main.battle.start_cold("prison", with)
	for t: Tween in view._tweens:
		if t.is_valid():
			t.custom_step(6.0)
	view.camera.global_transform = _end()
	for v: Dictionary in view._units.values():
		_rings.append([v.ring, (v.ring as Node3D).scale])
		(v.ring as Node3D).scale = Vector3.ONE * 0.001
	for e: Dictionary in view.cold.doors:
		if e.cell == BULKHEAD:
			_held = e
			e.held = true
			e.want = 1.0
			e.open = 1.0
	# (drawn twice under the black, from both ends: nothing to get ready later)
	if DisplayServer.get_name() != "headless":
		await get_tree().process_frame
		await get_tree().process_frame
		view.camera.global_transform = MAP * Transform3D(Basis(Vector3.UP, PI), Vector3(0.1, 1.7, 10.0))
		await get_tree().process_frame
		await get_tree().process_frame
	if playing and is_inside_tree():
		_put_away(true)


func go(stage: LiveStage, _off_ := Vector3.ZERO) -> void:
	_stage = stage
	_from = MAP * stage.cam.global_transform
	_fov = stage.cam.fov
	_put_away(false)
	get_viewport().disable_3d = false     # (the scene had the screen to itself: LiveStage)
	main.vn.backdrop(false)
	view.camera.make_current()
	_still = not stage.motion
	_t = 0.0
	_men()
	_place()
	await up


func _secs() -> float:
	return FADED + 0.05 if _still else LONG_WAY


func _process(delta: float) -> void:
	if not going() or main.vn.visible and main.vn.paused:
		return
	_t += minf(delta, 0.05)
	_place()
	if _t >= FADED and not gone:
		_scene_off()
	if _t >= _secs():
		_arrive()


func _place() -> void:
	var at := _end() if _still else way(_t)
	view.camera.global_transform = at
	view.camera.fov = 45.0 if _still else lerpf(_fov, 45.0, _s(_t / (LONG_WAY * 0.8)))
	var k := _s((_t - _secs() + 0.6) / 0.6)
	for r in _rings:
		if is_instance_valid(r[0]):
			(r[0] as Node3D).scale = r[1] * maxf(0.001, k)
	var me: Dictionary = view._units.get(main.battle.mission.you.t.uid, {})
	if not me.is_empty():
		(me.rig as Node3D).visible = _still or _t >= FADED or at.origin.distance_to((me.node as Node3D).global_position + Vector3(0, 1.7, 0)) > NEAR_HEAD
	if not gone and _stage != null:
		if not _still:
			_stage.flown = {"at": MAP.affine_inverse() * at, "fov": view.camera.fov}
		main.vn.modulate.a = 1.0 - smoothstep(FADES, FADED, _t)


## Where the camera is after t seconds, in the fight's metres.
func way(t: float) -> Transform3D:
	var end := _end()
	var k := clampf(t / LONG_WAY, 0.0, 1.0)
	var r := smoothstep(0.0, 1.0, pow(k, 0.85))      # (the fastest of it is some 70 degrees a second)
	k = _s(pow(k, 0.78))
	var a := _from.origin
	var b := a + AFTER_YOU
	var at := _bend(a.lerp(b, k), b.lerp(AROUND, k), AROUND.lerp(end.origin, k), k)
	var there := Basis.looking_at(DOWN_AT, Vector3.UP).get_rotation_quaternion()
	var turn := _from.basis.get_rotation_quaternion().slerp(there, r).slerp(there.slerp(end.basis.get_rotation_quaternion(), r), r)
	return Transform3D(Basis(turn), at)


## Which of these tiles each of them begins on, so that nobody has to go back or
## across the others to get there (ColdPrison).
static func tiles(start: Array, n: int) -> Array:
	var got := start.slice(0, n)
	var far := func(i: int, c: Vector2i) -> float:
		if i >= STOOD.size():
			return 0.0
		var at := MAP * Vector3(STOOD[i].x, 0.0, STOOD[i].y)
		var d := Vector2((c.x - 15.5) * BattleView.CELL - at.x, (c.y - 11.0) * BattleView.CELL - at.z)
		return d.length_squared() * (1.0 if d.x >= 0.0 else 2.5)
	var better := true
	while better:
		better = false
		for i in n:
			for j in range(i + 1, n):
				if far.call(i, got[j]) + far.call(j, got[i]) + 0.01 < far.call(i, got[i]) + far.call(j, got[j]):
					var c: Vector2i = got[i]
					got[i] = got[j]
					got[j] = c
					better = true
	return got


## They are where the scene has them, and go on from there to where they start
## from: whoever is furthest forward first, and no two of them together.
func _men() -> void:
	var there := {}
	var men := Cold.squad()
	for i in men.size():
		there[men[i].uid] = "m%d" % (i + 1)
	there[main.battle.mission.you.t.uid] = "you"
	var all := []
	for u: Dictionary in main.battle.alive(Game.REPUBLIC):
		var f: Fighter = view.fighter(u)
		var id: String = there.get(u.t.uid, "")
		if f == null or id == "" or _stage.out(id) or not _stage.has_man(id):
			continue
		var m: LiveMan = _stage.men[_stage.key(id)]
		var at := MAP * m.rig.global_transform
		f.node.position = Vector3(at.origin.x, f.node.position.y, at.origin.z)
		f.node.rotation.y = atan2(at.basis.z.x, at.basis.z.z)
		f.place()
		f._dress(0.0)
		all.append([at.origin.x, u, f])
	all.sort_custom(func(p, q): return p[0] > q[0])
	var late := FADES + 0.35
	for e in all:
		(e[2] as Fighter).move([e[1].cell], late)
		late += randf_range(0.22, 0.42)


func _arrive() -> void:
	var me: Dictionary = view._units.get(main.battle.mission.you.t.uid, {})
	if not me.is_empty():
		(me.rig as Node3D).visible = true
	# (and then it shuts by itself)
	_held.erase("held")
	super()
