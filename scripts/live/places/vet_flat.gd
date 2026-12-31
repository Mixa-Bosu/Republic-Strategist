extends VetPlace
## Ferris Odom's flat behind the very big window, forty floors up: warm in here,
## blue out there. Three chairs, no two the same.
##
##   [place vet_flat tea]     he has you to tea, and then
##   [place vet_flat shot]    right after: the glass on the floor, the wind in the room (VetFloor)
##
## Marks: start (in his doorway) · first, second (on the mat) · door_first,
## door_second (where they stay) · good_chair (you, sitting) · odom · window ·
## kettle · table · shelf · odom_chair (he sits down there by himself) · view
## (nobody goes there: it's what he looks at out of the window)
## Cues, each says done(name) when it has run:
##   feet      the two wipe their feet, the second one twice
##   case      the long case goes down by the door
##   chat on|off  the two have something to say when you talk to them (VetFlatLines)
##   cloaks    they take their cloaks off and lay them over the third chair
##   pour      tea; he brings you a cup
##   cups      the guns out on the plains, and the cups rattle
##   cup       he gets up and moves a cup that didn't need moving
##   shake     his hand isn't steady
##   tin       the tin off the shelf, the docket out of the tin
##   docket    he opens it out and holds it up to the light
##   hole      a small round hole
##   glass     then all of it comes in

const K := preload("res://scripts/veteran/vet_flat_kit.gd")
const HOLD := Vector3(1.10, 0, -2.20)          ## where he stands with the docket, and which way he faces
const HOLD_YAW := 150.0
const FALL_YAW := 121.0                        ## it turns him to his right as he goes down: between the chair and the paper
const PAPER := Vector3(1.29, 1.435, -2.60)     ## the middle of it, held up; the shot goes through here
const PAPER_YAW := 26.0
const LIES := Vector3(0.14, 0.007, -1.46)      ## and where it comes down
const STAND := "gest/idle_neutral"
const EASE := "walk/at_ease_front"
const DIES := "loco/death_front_head"
const SEES := 2400.0                           ## how far you see from up here: the plains, and the night over them
const ON_BACK := 0.050                         ## his back and sleeves are thicker than the clip knows

var state := "tea"
var cloaks := {}              ## id -> the cloak he came in
var cloaks_down := {}         ## and whose is over the chair
var _landing := false          ## the landing itself is outside his door (vet_breach)
var man := {}                  ## id -> VetLiftMan: hands, seats, looks
var legs := {}                 ## id -> VetFieldsMan: walks
var parts := {}
var glass: VetFlatGlass
var docket: VetFlatDocket
var out_there := {}
var wind := 0.0                ## 0 to 1: how much of it is in the room
var _wind_to := 0.0
var _wind_loud: AudioStreamPlayer3D
var _clock := 0.0
var _beat := 0.0
var _stopped := false          ## the clock on the wall has stopped
var _held := {}                ## node -> how it sits in whose hand
var _busy := {}                ## id -> a cue has him
var _gone := {}                ## and who is dead: nothing moves him any more
var _sat := false
var _still := 0.0
var _was := {}
var _was_yaw := 0.0             # (odom's)
var _swing := Vector2(0.012, 0.004)            ## the lamp over the table: how far off straight down, and how fast
var _swing_v := Vector2.ZERO
var _rattle := 0.0
var _cups: Array = []          ## what rattles: [node, where it stands, its number]
var _steam: Array = []
var _guns := 0.0               ## how bright the plains are
var _next_guns := 6.0
var _sheets: Array = []
var _tea := {}
var _smoke := 0.0
var _mark_on_him: MeshInstance3D

signal _went


# ================================================================ the place

func build(args: Array) -> void:
	state = String(args[0]) if not args.is_empty() else "tea"
	var shot := state == "shot"
	out_there = K.city(self, env, rng)
	parts = K.build(self, self, state, rng, not _landing)
	glass = VetFlatGlass.make(self, rng, shot)
	_marks()
	_door()
	_small_things(shot)
	_people(shot)
	camera("corner", Vector3(3.3, 2.5, 2.75), Vector3(-0.15, 0.75, -1.35), 60.0, AABB(Vector3(-3.6, -1, -3.2), Vector3(7.2, 4, 3.6)))
	camera("door", Vector3(-3.1, 2.42, -2.2), Vector3(1.35, 0.8, 1.9), 70.0, AABB(Vector3(-3.6, -1, 0.4), Vector3(7.2, 4, 5.0)))
	camera("shot", Vector3(2.05, 1.40, -1.42), Vector3(1.24, 1.44, -2.62), 56.0)
	light = null
	if shot:
		_after_it()
	else:
		Sfx.loop_at("city_far", parts.moon, -20.0, 8.0, 40.0)


func _marks() -> void:
	mark("start", Vector3(1.3, 0, 2.86), 180)
	mark("first", Vector3(0.86, 0, 2.38), 180)
	mark("second", Vector3(1.76, 0, 2.38), 180)
	mark("door_first", Vector3(0.28, 0, 2.28), 176)
	mark("door_second", Vector3(2.24, 0, 2.24), 192)
	mark("odom", Vector3(1.22, 0, 0.85), 0)
	mark("window", Vector3(1.1, 0, -2.12), 62)
	mark("kettle", Vector3(2.62, 0, 1.02), 90)
	mark("table", Vector3(-0.01, 0, -1.554), 34)
	mark("shelf", Vector3(-2.74, 0, -1.70), -90)
	mark("odom_chair", K.HIS + Vector3(sin(deg_to_rad(K.HIS_YAW)), 0, cos(deg_to_rad(K.HIS_YAW))) * 0.38, K.HIS_YAW)
	mark("hold", HOLD, HOLD_YAW)
	mark("fallen", HOLD + Vector3.UP * ON_BACK, FALL_YAW)
	mark("paper", PAPER, 0)
	mark("view", Vector3(-6, 1.0, -60), 0)
	# (you sit: your eyes are 1.16 over the floor)
	mark("good_chair", K.GOOD + Vector3(-0.02, 1.16 - HubWalk.EYE, 0.02), -139)
	mark("good_eyes", K.GOOD + Vector3(-0.02, 1.16, 0.02), -139)      # [view seat good_eyes sit]
	mark("floor", Vector3(1.60, 0, -0.32), -150)
	mark("low_first", Vector3(0.45, 0, 1.15), 170)
	mark("low_second", Vector3(2.32, 0, 0.12), -150)
	start = "start" if state != "shot" else "floor"


func _people(shot: bool) -> void:
	for role in ["first", "second"]:
		var r := person(role, "low_" + role, {"set": "loco", "gun": true}) if shot else _in_his_cloak(role)
		if not shot:
			_own(role, r, "plain", EASE)
	var o := Odom.make(self)
	o.transform = marks["odom"]
	men["odom"] = o
	_own("odom", o, "easy", STAND)
	legs.odom.pace = 0.95
	legs.odom.step_db = -17.0
	man.odom.breathe(0.7, 16.0, 0.1)
	if shot:
		parts["case"] = K.case_that_opens(self)
	else:
		parts["case"] = VetKit.long_case(self, K.CASE, 90)
		parts.case.name = "Case"
		VetKit.weld(parts.case)


var _case_up := false

## The first one has the long case in his left hand, as he comes in.
func _pick_up_case() -> void:
	_case_up = true
	var m := _have("first")
	m.hand("l", func(): return [m.on_him("pelvis", Vector3(0.385, 0.815, 0.085)), m.way_on_him("pelvis", Vector3(0.20, -1, 0.14)), m.way_on_him("pelvis", Vector3(-1, 0, 0)), 0.85, Vector3(0.6, -0.3, -0.7)], 0.05)
	_held[parts.case] = {"id": "first", "s": "l", "hang": 0.205, "round": PI}       # (what's written on it is on his side)


func _own(id: String, r: TrooperRig, gait: String, stand: String) -> void:
	r.play_anim(stand, 0.0, rng.randf_range(0.0, 4.0))
	legs[id] = VetFieldsMan.new(r)
	man[id] = VetLiftMan.on_rig(r)        # (after his legs: it has the last word)
	legs[id].gait = gait
	legs[id].stand = stand
	(man[id] as VetLiftMan).after.append(_carry.bind(id))
	_was[id] = r.position


## His front door slides, as they all do up here, and shuts by itself.
func _door() -> void:
	var leaf := VetFlatRoom.door_leaf(self)
	leaf.position = K.DOOR + Vector3(1.10 if state != "shot" else 0.0, 0, 0.10)
	parts["door"] = leaf
	_door_open = state != "shot"

var _door_open := true
var _door_k := 1.0

func _doors(delta: float) -> void:
	if _door_open and state != "shot":
		var c := _you()
		if c.z < 1.7 and not _busy.has("first") and _clock > 1.0:
			_door_open = false
			Sfx.play_from("field_door", self, K.DOOR + Vector3(0, 1.2, 0), -14.0)
	var to := 1.0 if _door_open else 0.0
	if state != "shot" and not is_equal_approx(_door_k, to):
		_door_k = move_toward(_door_k, to, delta / 0.9)
		(parts.door as Node3D).position.x = K.DOOR.x + 1.10 * TrooperRig.ease(_door_k)


func _small_things(shot: bool) -> void:
	if shot:
		return
	_steam_from(K.BOILER + Vector3(0, 0.45, 0), 5, 0.085, "kettle")
	# Under the spout: your cup.
	_tea["cup"] = _cup(CREAM, K.CUP, -60, false)
	# On the table: two more, that nobody has asked to move.
	var on := Vector3(0, K.TABLE_TOP, 0)
	_tea["blue"] = _cup(BLUE, K.TABLE + on + Vector3(-0.10, 0, -0.17), 30, true)
	_tea["third"] = _cup(CREAM, K.TABLE + on + Vector3(-0.17, 0, 0.17), 200, true)
	var s := VetFlatThings.sweet(self, K.TABLE + on + Vector3(0.14, 0, 0.06))
	_cups.append([s, s.position, 3.7])
	# His own is on the little table at his right hand.
	_tea["his"] = _cup(BLUE, K.HIS_STOOL + Vector3(0.0, K.HIS_TOP, -0.02), -20, true)
	_tin()

const CREAM := "a99a7c"
const BLUE := "3c5f68"


func _cup(col: String, at: Vector3, yaw: float, full: bool) -> Node3D:
	var n := VetFlatThings.cup(self, at, yaw, col, full)
	_cups.append([n.get_node("On"), Vector3.ZERO, rng.randf() * 9.0])
	return n


## A flat biscuit tin with most of its paint left, and the docket inside.
func _tin() -> void:
	var n := Node3D.new()
	n.name = "Tin"
	add_child(n)
	n.position = K.TIN
	n.rotation_degrees.y = 90
	var red := VetKit.worn(Color("8e3524"), 0.35, 0.7, 0.35, 0.5, 0.0)
	var brass := VetKit.worn(Color("a07a36"), 0.4, 0.6, 0.3, 0.7, 0.0)
	var w := 0.215
	var d := 0.175
	var h := 0.055
	VetKit.box(n, Vector3(w, 0.003, d), Vector3(0, 0.0015, 0), red)
	for s in [-1.0, 1.0]:
		VetKit.box(n, Vector3(w, h, 0.003), Vector3(0, h / 2, s * d / 2), red)
		VetKit.box(n, Vector3(0.003, h, d), Vector3(s * w / 2, h / 2, 0), red)
	var lid := Node3D.new()
	lid.name = "Lid"
	lid.add_to_group("loose")
	n.add_child(lid)
	lid.position = Vector3(0, h, -d / 2)
	VetKit.box(lid, Vector3(w + 0.006, 0.012, d + 0.006), Vector3(0, 0.004, d / 2), red)
	VetKit.box(lid, Vector3(w - 0.05, 0.002, d - 0.05), Vector3(0, 0.0105, d / 2), brass)
	VetKit.box(lid, Vector3(w - 0.07, 0.003, d - 0.07), Vector3(0, 0.0106, d / 2), red)
	VetKit.weld(n)
	VetKit.weld(lid)
	_tea["tin"] = n
	_tea["lid"] = lid
	docket = VetFlatDocket.make(self)
	docket.visible = false


# ================================================================ after the shot

func _after_it() -> void:
	wind = 0.8
	_wind_to = 0.8
	_stopped = true
	var o: TrooperRig = men.odom
	o.transform = marks["fallen"]
	_dead("odom")
	o.play_anim(DIES, 0.0, 0.985)
	o.clip_speed(0.0)
	Odom.face(o).stare = true
	_no_more_standing(0.0)
	docket = VetFlatDocket.make(self)
	docket.open = 1.0
	docket.burn = 1.0
	docket.position = LIES
	docket.basis = Basis(Vector3.UP, deg_to_rad(24)) * Basis(Vector3.RIGHT, deg_to_rad(-90))
	docket.shine(0.16)
	var t: Node3D = parts.table
	# (on the rim of its top and the ends of its feet)
	t.position = Vector3(-0.05, 0.312, -0.42)
	t.rotation_degrees = Vector3(0, 25, 80)
	for e in [[CREAM, Vector3(0.30, 0.037, 0.12)], [BLUE, Vector3(0.75, 0.037, 0.30)], [BLUE, Vector3(-0.42, 0.037, -0.78)]]:
		var c := VetFlatThings.cup(self, e[1], rng.randf() * 360.0, e[0], false)
		c.rotation_degrees.z = 90
	VetFlatThings.sweet(self, Vector3(-0.5, 0.05, -0.35)).rotation_degrees = Vector3(0, 40, 90)
	_throw_sheets(true)
	for how in ["left", "right"]:
		VetFlatCloak.lying(self, _third(), how, _whose("first" if how == "left" else "second"))
	_swing = Vector2(0.16, 0.10)
	_blow()


func _blow() -> void:
	if _wind_loud == null:
		_wind_loud = Sfx.loop_at("wind_snow", parts.moon, -9.0, 9.0, 40.0)


# ================================================================ every frame

## Where you are: the camera, if it's in here.
func _you() -> Vector3:
	var c := get_viewport().get_camera_3d() if is_inside_tree() else null
	if c != null:
		var p := to_local(c.global_position)
		if absf(p.x) < 3.6 and p.z > -3.2 and p.z < 5.2:
			return p
	return (marks.good_chair as Transform3D).origin + Vector3(0, HubWalk.EYE, 0)


var _eye: Camera3D
var _eye_far := 0.0

## Whoever looks out of here sees to the edge of the plains.
func _see_far() -> void:
	var c := get_viewport().get_camera_3d() if is_inside_tree() else null
	if c == null or c.far >= SEES:
		return
	_eye = c
	_eye_far = c.far
	c.far = SEES


func _exit_tree() -> void:
	if is_instance_valid(_eye) and _eye_far > 0.0:
		_eye.far = _eye_far


func tick(delta: float) -> void:
	super(delta)
	_see_far()
	if delta <= 0.0:
		return
	_clock += delta
	if not _case_up and state != "shot" and _clock > 0.1:
		_pick_up_case()
	for id in man:
		_mind(id, delta)
	_went.emit()
	_telling(delta)
	glass.tick(delta)
	if docket != null:
		docket.tick(delta)
	_doors(delta)
	_outside(delta)
	_lamp(delta)
	_rattling(delta)
	_steaming(delta)
	_blowing(delta)
	_ticking(delta)
	(parts.helper as VetFlatHelper).tick(delta, men.odom.position + Vector3(0, 1.5, 0) if _busy.has("odom") else _you())
	if parts.holo.has("turn"):
		(parts.holo.turn as Node3D).rotation.y = _clock * 0.30


## His legs, his hands; and if the story has walked him off, they're his again.
func _mind(id: String, delta: float) -> void:
	var w: VetFieldsMan = legs[id]
	var m: VetLiftMan = man[id]
	var r: TrooperRig = men[id]
	if m.on and not _busy.has(id) and not m._moves and r.position.distance_to(_was[id]) > 0.006:
		m.leave(0.35)
		m.done_with.call_deferred()
		if id == "odom":
			_sat = false
	_mine(id, _busy.has(id) or id == "odom" and _sat)
	if w.body != null and is_instance_valid(w.body):
		# (one of the two has his boots, never both: they'd each take his steps)
		w.body.afloor = m.on and m._feet.l.w.at.x > 0.98 and m._feet.r.w.at.x > 0.98
	w.tick(delta)
	m.tick(delta)
	if id == "odom" and state != "shot" and not _busy.has(id) and not _sat:
		var at: Transform3D = marks["odom_chair"]
		# (there, and done turning)
		var turns := absf(angle_difference(r.rotation.y, _was_yaw)) > 0.15 * delta
		_was_yaw = r.rotation.y
		_still = _still + delta if not turns and r.position.distance_to(_was[id]) < 0.002 and r.position.distance_to(at.origin) < 0.2 else 0.0
		if _still > 0.2:
			_still = 0.0
			_sit_there()
	_was[id] = r.position


var _bodies := {}

## While a cue has him (or he sits), the scene player doesn't tell his boots and
## his back that he only stands there, nor gives him another way of standing.
func _mine(id: String, yes: bool) -> void:
	var stage := get_parent().get_parent() as LiveStage if get_parent() != null else null
	if stage == null or not stage.men.has(id):
		return
	var lm: LiveMan = stage.men[id]
	var w: VetFieldsMan = legs[id]
	if id == "odom":
		# (come to his chair he sits down: no folding his arms before it)
		lm.at_work = lm.rig.position.distance_to((marks["odom_chair"] as Transform3D).origin) < 0.6
	if yes:
		if lm.body != null:
			_bodies[id] = [lm.body, lm.body.after]
			# (the same boots and the same back go on: with new ones he'd start afresh, in one jump)
			lm.body.upright = true
			lm.body.loose = true
			lm.body.after = w._after
			w.body = lm.body
			lm.body = null
			if lm.rig.flow != null:
				lm.rig.flow.minds = false
		lm.stood = maxf(lm.stood, 2.5)
		lm.yaw = lm.rig.rotation.y
	elif lm.body == null and _bodies.has(id):
		if is_instance_valid(_bodies[id][0]):
			lm.body = _bodies[id][0]
			lm.body.after = _bodies[id][1]
		_bodies.erase(id)


func _outside(delta: float) -> void:
	for c in out_there.cars:
		c.t = fposmod(float(c.t) + delta / float(c.secs), 1.0)
		var u: float = 1.0 - c.t if c.back else c.t
		(c.node as Node3D).position = (c.a as Vector3).lerp(c.b, u)
	_next_guns -= delta
	if _next_guns <= 0.0:
		_next_guns = rng.randf_range(5.0, 13.0)
		_guns = maxf(_guns, rng.randf_range(0.35, 0.8))
		if state != "shot" and rng.randf() < 0.5:
			Sfx.play_from("war_far", self, Vector3(-1.5, 1.5, -6), -24.0)
	_guns = maxf(0.0, _guns - delta * 0.85)
	for i in out_there.guns.size():
		var k := _guns * maxf(0.0, sin(_clock * (17.0 + i * 5.0) + i * 2.0)) * (1.0 if i % 2 else 0.7)
		((out_there.guns[i] as MeshInstance3D).material_override as ShaderMaterial).set_shader_parameter("power", 0.10 + k * 1.6)


func _lamp(delta: float) -> void:
	var gust := Vector2(sin(_clock * 1.7) * 0.8 + sin(_clock * 0.61), sin(_clock * 1.1 + 2.0) * 0.4) * wind * 1.7
	_swing_v += (_swing * -14.0 - _swing_v * 0.55 + gust + Vector2(0, wind * 1.6)) * minf(delta, 0.05)
	_swing += _swing_v * minf(delta, 0.05)
	(parts.hang as Node3D).rotation = Vector3(-_swing.y, 0, _swing.x)


func _rattling(delta: float) -> void:
	if _rattle <= 0.0:
		return
	_rattle = maxf(0.0, _rattle - delta / 1.9)
	var k := _rattle * _rattle
	for e in _cups:
		var n: Node3D = e[0]
		if not is_instance_valid(n) or n.get_meta("gone", false):
			continue
		var s: float = e[2]
		var at: Vector3 = e[1]
		n.position = at + Vector3(sin(_clock * 71.0 + s) * 0.0012, absf(sin(_clock * 57.0 + s * 3.0)) * 0.0022, cos(_clock * 63.0 + s) * 0.0012) * k
		n.rotation.x = sin(_clock * 66.0 + s * 2.0) * 0.045 * k
		n.rotation.z = cos(_clock * 59.0 + s) * 0.045 * k


func _steam_from(at: Vector3, n: int, size: float, what: String) -> void:
	for i in n:
		var p := VetKit.puff(self, at, size, Color(0.85, 0.88, 0.92, 0.0), 1.0 + i)
		_steam.append({"node": p, "at": at, "u": float(i) / n, "size": size, "of": what, "k": 1.0})


func _steaming(delta: float) -> void:
	for e in _steam:
		e.u = fposmod(float(e.u) + delta / (2.6 if e.of == "kettle" else 2.0), 1.0)
		var u: float = e.u
		var from: Vector3 = e.at
		if e.of == "cup" and _tea.has("cup"):
			from = (_tea.cup as Node3D).position + Vector3(0, 0.07, 0)
		if e.of == "cup" and glass.broken:
			e.k = maxf(0.0, float(e.k) - delta * 5.0)
		var n: MeshInstance3D = e.node
		var a := smoothstep(0.0, 0.2, u) * (1.0 - smoothstep(0.35, 1.0, u)) * (0.20 if e.of == "kettle" else 0.13) * float(e.k)
		n.visible = a > 0.004
		if not n.visible:
			continue
		var s: float = e.size
		n.position = from + Vector3(sin(u * 5.0 + s * 90.0) * 0.02, u * s * 3.6, cos(u * 4.0) * 0.02) + Vector3(-0.2, 0, 0.5) * wind * u
		n.scale = Vector3.ONE * s * (0.5 + 1.5 * u) / maxf(CineKit.quad().size.x, 0.001)
		(n.material_override as ShaderMaterial).set_shader_parameter("c", Color(0.85, 0.88, 0.92, a))


func _blowing(delta: float) -> void:
	wind = move_toward(wind, _wind_to, delta * 3.2)
	for c: MeshInstance3D in parts.curtains:
		var m := c.material_override as ShaderMaterial
		m.set_shader_parameter("t", _clock)
		m.set_shader_parameter("wind", 0.015 + wind * (0.62 + 0.2 * sin(_clock * 0.9) + 0.1 * sin(_clock * 2.3)))
	for e in _sheets:
		if e.t >= e.secs:
			continue
		e.t = minf(e.secs, float(e.t) + delta)
		_sheet_at(e)


func _ticking(delta: float) -> void:
	if _stopped:
		return
	_beat += delta
	VetFlatThings.chrono_at(parts.chrono, 26280.0 + _clock)
	if _beat >= 1.0:
		_beat -= 1.0
		Sfx.play_from("ui_tab", self, Vector3(-2.55, 1.7, 2.6), -27.0, 0.02, 0.62)


# ================================================================ sheets of paper that fly

func _throw_sheets(down := false) -> void:
	var q := PlaneMesh.new()
	q.size = Vector2(0.19, 0.26)
	q.subdivide_depth = 5
	var mat := CineKit.shader_mat("shader_type spatial; render_mode cull_disabled; uniform float k = 0.0; void vertex() { VERTEX.y += (VERTEX.z * VERTEX.z * 1.6 + 0.02 * sin(VERTEX.z * 30.0)) * (0.3 + k); } void fragment() { ALBEDO = vec3(0.72, 0.68, 0.58); ROUGHNESS = 0.95; SPECULAR = 0.1; }")
	for i in 11:
		var n := MeshInstance3D.new()
		n.mesh = q
		n.material_override = mat
		add_child(n)
		var from := Vector3(rng.randf_range(-3.0, -2.4), 1.1, rng.randf_range(-0.2, 1.2)) if i % 2 else Vector3(rng.randf_range(2.6, 3.0), 0.8, rng.randf_range(-1.6, -1.1))
		var e := {"node": n, "from": from, "to": Vector3(rng.randf_range(-2.4, 2.4), 0.009 + i * 0.0006, rng.randf_range(-0.6, 2.3)), "high": rng.randf_range(0.5, 1.3), "spin": Vector3(rng.randf_range(-7, 7), rng.randf_range(-6, 6), rng.randf_range(-7, 7)), "yaw": rng.randf() * TAU, "t": 0.0, "secs": rng.randf_range(1.7, 3.4)}
		if down:
			e.t = e.secs
		_sheets.append(e)
		_sheet_at(e)


func _sheet_at(e: Dictionary) -> void:
	var u := float(e.t) / float(e.secs)
	var n: Node3D = e.node
	var k := 1.0 - pow(1.0 - u, 1.6)
	n.position = (e.from as Vector3).lerp(e.to, k)
	n.position.y = lerpf((e.from as Vector3).y, (e.to as Vector3).y, u * u) + float(e.high) * sin(PI * minf(1.0, u * 1.15)) * (1.0 - u)
	n.position.x += sin(u * 11.0 + float(e.yaw)) * 0.22 * (1.0 - u)
	n.rotation = (e.spin as Vector3) * (1.0 - u) * (1.0 - u) + Vector3(0, float(e.yaw), 0)


# ================================================================ hands and what is in them

func _wait(secs: float) -> void:
	var till := _clock + secs
	while _clock < till:
		await _went


func _until(done_yet: Callable, most := 20.0) -> void:
	var till := _clock + most
	while _clock < till and not done_yet.call():
		await _went


## A thing goes with a hand from now on. level: it stays upright.
func _take(thing: Node3D, id: String, s: String, level := true, secs := 0.18) -> void:
	var m: VetLiftMan = man[id]
	var h := _hand(m, s)
	_held[thing] = {"id": id, "s": s, "level": level, "off": h.affine_inverse() * thing.global_transform, "yaw": thing.global_rotation.y - atan2(h.basis.z.x, h.basis.z.z), "tilt": Vector3.ZERO, "u": 0.0, "secs": secs}


func _hand(m: VetLiftMan, s: String) -> Transform3D:
	return Transform3D(m.seen.get(s + "_lie", Basis.IDENTITY), m.palm(s))


## It's put down: it goes the last bit to where it stands by itself.
func _put_down(thing: Node3D, at: Transform3D, secs := 0.2) -> void:
	_held.erase(thing)
	var from := thing.global_transform
	var t := 0.0
	while t < secs:
		await _went
		t += get_process_delta_time()
		thing.global_transform = from.interpolate_with(at, TrooperRig.ease(minf(1.0, t / secs)))
	thing.global_transform = at


func _carry(id: String) -> void:
	for thing: Node3D in _held:
		var e: Dictionary = _held[thing]
		if e.id != id:
			continue
		var h := _hand(man[id], e.s)
		if e.has("hang"):
			var r: TrooperRig = men[id]
			var tip := clampf(r.global_basis.z.normalized().dot(h.basis.z), -0.3, 0.3)
			thing.global_transform = Transform3D(Basis(Vector3.UP, r.global_rotation.y + float(e.round)) * Basis(Vector3.RIGHT, tip * 0.35), h.origin - Vector3(0, float(e.hang), 0))
		elif e.level:
			var at := h * (e.off as Transform3D).origin
			var yaw := atan2(h.basis.z.x, h.basis.z.z) + float(e.yaw)
			var t: Vector3 = e.tilt
			thing.global_transform = Transform3D(Basis(Vector3.UP, yaw) * Basis.from_euler(t), at)
		else:
			thing.global_transform = h * (e.off as Transform3D)


## A hand round a cup, from the side of it. c: says where the middle of the cup
## is now. off: how far the hand still is from it: [out to its side, back
## towards him, up].
func _round(m: VetLiftMan, s: String, c: Callable, grip := 0.62, off := Vector3.ZERO, tilt := -0.18) -> Callable:
	var side := 1.0 if s == "l" else -1.0
	return func() -> Array:
		var p: Vector3 = c.call()
		var f := p - m.on_him("chest", Vector3(side * 0.19, 1.42, 0.0))
		f.y = 0.0
		f = Basis(Vector3.UP, deg_to_rad(-side * 14.0)) * f.normalized()
		var n := Vector3.UP.cross(f) * -side
		var at := p - n * (GRASP + off.x) - f * (0.022 + off.y) + Vector3(0, off.z - 0.022, 0)
		return [at, (f + Vector3(0, tilt, 0)).normalized(), n, grip, Vector3(side * 0.55, -0.85, -0.2)]

const GRASP := 0.045           ## from his palm to the middle of a cup
const NEAR := Vector3(0.045, 0.075, 0.075)     ## where a hand is before it goes round a cup ...
const BY := Vector3(0.016, 0.030, 0.004)       ## ... on its way in, its fingers past it ...
const OFF := Vector3(0.055, 0.085, 0.060)      ## ... and when it has let go of it

## The middle of a cup that stands there.
static func _mid(at: Vector3) -> Vector3:
	return at + Vector3(0, VetFlatThings.CUP_MID, 0)


## His hand comes to the side of the cup, in along it, and shuts.
func _grasp(m: VetLiftMan, s: String, c: Callable, secs := 1.0) -> void:
	m.hand(s, _round(m, s, c, 0.10, NEAR), secs * 0.60)
	await _wait(secs * 0.50)
	m.hand(s, _round(m, s, c, 0.10, BY), secs * 0.30)
	await _wait(secs * 0.25)
	m.hand(s, _round(m, s, c, 0.62), secs * 0.24)
	await _wait(secs * 0.25)


## His fingers open, and only then his hand goes: back the way it came.
func _ungrasp(m: VetLiftMan, s: String, c: Callable) -> void:
	m.hand(s, _round(m, s, c, 0.06, Vector3(0.012, 0.010, 0.0)), 0.20)
	await _wait(0.17)
	m.hand(s, _round(m, s, c, 0.10, OFF), 0.42)
	await _wait(0.34)


## From then on it goes where his hand goes.
func _pick_up(m: VetLiftMan, id: String, s: String, cup: Node3D, secs := 1.0) -> void:
	await _grasp(m, s, func(): return _mid(cup.global_position), secs)
	_take(cup, id, s)


## And down: over where it goes, onto it, and he lets go.
func _set_down(m: VetLiftMan, s: String, cup: Node3D, at: Vector3, yaw: float, secs := 1.1, loud := -19.0) -> void:
	var c := func(): return _mid(at)
	m.hand(s, _round(m, s, c, 0.62, Vector3(0, 0, 0.085)), secs * 0.62)
	await _wait(secs * 0.55)
	m.hand(s, _round(m, s, c), secs * 0.42)
	await _wait(secs * 0.43)
	await _put_down(cup, Transform3D(Basis(Vector3.UP, yaw), at), 0.08)
	Sfx.play_from("spoon_bowl_2", self, at, loud, 0.05, 1.5)
	await _ungrasp(m, s, c)


## He's ours for a cue.
func _have(id: String) -> VetLiftMan:
	_busy[id] = true
	_mine(id, true)
	var m: VetLiftMan = man[id]
	m.take(0.25)
	_settle(id)
	# (the story lets them shift about while they stand; every cue starts from
	# the same way of standing, and nobody walks off before he is in it)
	var w: VetFieldsMan = legs[id]
	if m.rig.anim != w.stand and not (id == "odom" and _sat) and not w.busy():
		m.base(w.stand, 0.5)
		_based[id] = _clock
	return m

var _based := {}


## His place is where he stands now.
func _settle(id: String) -> void:
	var m: VetLiftMan = man[id]
	m._root.jump(m.rig.position)
	m._yaw.jump(Vector3(m.rig.rotation.y, 0, 0))
	m._moves = false
	m._put.origin = Vector3.INF


func _let_go(id: String, secs := 0.6) -> void:
	var m: VetLiftMan = man[id]
	await _boots_home(id)
	m.leave(secs)
	await _wait(secs + 0.05)
	# (his eyes are the last to come back)
	m._w.go(Vector3.ZERO, 0.45)
	await _wait(0.47)
	_settle(id)
	m.done_with()
	_busy.erase(id)
	_was[id] = m.rig.position


## His boots step to where his clip has them, if they aren't there: let go of
## anywhere else, they'd slide.
func _boots_home(id: String) -> void:
	var m: VetLiftMan = man[id]
	if not m.on or m._homes.is_empty():
		return
	var off := 0.0
	for s in ["l", "r"]:
		if m._feet[s].w.at.x < 0.9:
			return
		var h: Array = m._homes[s]
		var to := m.rig.global_transform * (h[0] as Vector3) - (m._feet[s].at as Vector3)
		off = maxf(off, maxf(Vector2(to.x, to.z).length(), 0.13 * absf(angle_difference(m._feet[s].yaw, m.rig.global_rotation.y + float(h[1])))))
	if off < 0.03:
		return
	m._walks = true
	await _until(func(): return not m._walks, 1.2)


## The same, but nobody waits for it.
func _ease_off(id: String, secs: float) -> void:
	_let_go(id, secs)


## A walk of a few metres on his own legs, his hands stay ours.
func _go(id: String, points: Array, yaw: float, quick := 1.0) -> void:
	var m: VetLiftMan = man[id]
	var w: VetFieldsMan = legs[id]
	if _clock - float(_based.get(id, -9.0)) < 0.5:
		await _wait(0.5 - _clock + float(_based[id]))
	_settle(id)
	await _boots_home(id)
	m.foot_free("l", 0.22)
	m.foot_free("r", 0.22)
	m.walked = true
	w.go(points, deg_to_rad(yaw), quick)
	await _went
	await _until(func(): return not w.busy(), 25.0)
	m.walked = false
	_settle(id)
	m.pin("l", 0.3)
	m.pin("r", 0.3)


static func _dir(yaw: float) -> Vector3:
	return Vector3(sin(deg_to_rad(yaw)), 0, cos(deg_to_rad(yaw)))


## His eyes go over from what he looks at to something else, in their own time.
func _look_over(m: VetLiftMan, to: Callable, secs: float) -> void:
	var from := m._gaze
	var began := _clock
	if not from.is_valid() or m._gaze_w.at.x < 0.5:
		m.look(to, secs)
		return
	m.look(func() -> Vector3:
		var e := TrooperRig.ease(clampf((_clock - began) / secs, 0.0, 1.0))
		return to.call() if e >= 1.0 else (from.call() as Vector3).lerp(to.call(), e), 0.1)


# ================================================================ sitting down, getting up

func _sit_there() -> void:
	_have("odom")
	await _sit()
	_busy.erase("odom")


func _sit() -> void:
	var m: VetLiftMan = man.odom
	var at: Transform3D = marks["odom_chair"]
	if m.rig.position.distance_to(at.origin) > 0.5:
		# (round before it, and back to it a step)
		await _go("odom", [at.origin + at.basis.z * 0.30], K.HIS_YAW, 1.1)
	_sat = true
	m.walk(at.origin, K.HIS_YAW, 0.75)
	await _wait(0.7)
	# (his boots stay by the chair, whatever the clip would do with them)
	m._walks = false
	for q in ["l", "r"]:
		var side := 1.0 if q == "l" else -1.0
		var there := at.origin + at.basis * Vector3(side * 0.115, 0, 0.03 + side * 0.03)
		var now: Vector3 = (m.seen[q + "_foot"] as Transform3D).origin
		var out := absf(angle_difference(m._feet[q].yaw, deg_to_rad(K.HIS_YAW + side * 9.0)))
		if Vector2(now.x - there.x, now.z - there.z).length() > 0.05 or out > 0.22:
			m.foot(q, there, K.HIS_YAW + side * 9.0, 0.3, 0.04)
			await _wait(0.2)
	m.base("sitting_idle", 1.0)
	m.turn("spine", Vector3(26, 0, 0), 0.6)
	m.turn("spine", Vector3(3, 0, 0), 0.75, 0.75)
	m.seat(Vector3(0, 0.575, -0.36), 1.25, 0.08)
	await _wait(0.95)
	Sfx.play_from("job_cloth", self, K.HIS + Vector3(0, 0.5, 0), -14.0)
	await _wait(0.75)


func _rise() -> void:
	var m: VetLiftMan = man.odom
	m.turn("spine", Vector3(30, 0, 0), 0.55)
	await _wait(0.38)
	m.seat(Vector3(0, 0.88, -0.02), 0.95)
	m.base(STAND, 0.9)
	await _wait(0.35)
	m.turn("spine", Vector3.ZERO, 0.8)
	await _wait(0.55)
	m.seat(null, 0.4)
	_sat = false
	await _wait(0.1)
	# (a step away from the chair before he turns anywhere: his heel would catch the leg of it)
	var at: Transform3D = marks["odom_chair"]
	m.walk(at.origin + at.basis.z * 0.31, K.HIS_YAW - 10.0, 0.75)
	await _wait(0.7)


# ================================================================ cues

func cue(what: String, args := []) -> bool:
	if super(what, args):
		return true
	if what == "chat":
		for id in ["first", "second"]:
			if stage != null:
				stage.walkabout.chat(id, VetFlatLines.of(id) if args.is_empty() or String(args[0]) != "off" else "off")
		return true
	if not has_method("_do_" + what):
		return false
	_cue(what, args)
	return true


func _cue(what: String, _args: Array) -> void:
	await call("_do_" + what)
	done.emit(what)


# ---------------------------------------------------------------- their cloaks

func _third() -> Transform3D:
	return Transform3D(Basis(Vector3.UP, deg_to_rad(K.THIRD_YAW)), K.THIRD)


## A man's own cloth, if he has one ("" the regiment's).
func _whose(role: String) -> String:
	var l := VetMen.look(role)
	return String(Bodygroups.decode(l.trim_prefix("clone_unassigned:")).get("cloth", "")) if l.begins_with("clone_unassigned:") else ""


## One of the two as he comes in: the cloak on, all his own kit under it.
func _in_his_cloak(role: String) -> TrooperRig:
	var r := TrooperRig.create(VetMen.TALL, Color.WHITE, VetFlatCloak.look(role), true)
	r.anim_set = "hub"
	add_child(r)
	r.transform = marks[role]
	men[role] = r
	VetMen.dress(r)
	r.slung = 1.0
	r.armed = false      # (his hands don't know about it)
	cloaks[role] = VetFlatCloak.on(r)
	return r


## Off with them, and over the chair nobody sits in.
func _do_cloaks() -> void:
	var c := _third()
	# (the first waits till the other has laid his down: on their ways there
	# and back they'd brush through each other)
	# (each ends up a step off from where it hangs down: it would hang through
	# his shins and lie on his boots)
	_cloak_off("second", 0.0, "right", [Vector3(0.6, 0, 1.49), Vector3(-0.33, 0, 1.36), c * Vector3(-0.517, 0, -1.183)], K.THIRD_YAW + 45.0)
	await _cloak_off("first", 2.5, "left", [Vector3(-0.75, 0, 1.95), c * Vector3(0.439, 0, -1.25)], K.THIRD_YAW + 10.0)


## How the collar goes, from beside his neck over his helmet and down before
## him: his own space, out to that hand's side, up, ahead.
const OVER_HEAD := [Vector3(0.13, 1.50, 0.03), Vector3(0.215, 1.74, 0.05), Vector3(0.185, 1.95, 0.13), Vector3(0.18, 1.80, 0.40), Vector3(0.16, 1.40, 0.44), Vector3(0.13, 1.16, 0.37)]

func _cloak_off(id: String, wait: float, how: String, way: Array, yaw: float) -> void:
	await _wait(wait)
	await _until(func(): return not _busy.has(id), 14.0)
	var c: VetFlatCloak = cloaks.get(id)
	if c == null:
		return
	if id == "first" and cloaks_down.is_empty():
		await _until(func(): return not cloaks_down.is_empty(), 8.0)
	var home := id
	var m := _have(id)
	var r: TrooperRig = men[id]
	cloaks.erase(id)
	m.look(func(): return r.global_transform * Vector3(0, 0.9, 1.0), 0.5)
	# both hands to his collar
	for s in ["l", "r"]:
		m.hand(s, _at_collar.bind(m, c, s), 0.62, Vector3(0.10 if s == "l" else -0.10, 0, 0.10))
	await _wait(0.66)
	# up over his helmet, and down before him
	c.grab()
	Sfx.play_from("job_cloth", self, r.position + Vector3(0, 1.5, 0), -9.0)
	var began := _clock
	var secs := 1.55
	for s in ["l", "r"]:
		m.hand(s, _over_head.bind(m, s, func(): return clampf((_clock - began) / secs, 0.0, 1.0)), 0.36)
	m.turn("chest", Vector3(9, 0, 0), 0.5)
	m.turn("chest", Vector3.ZERO, 0.6, 1.0)
	await _wait(secs * 0.36)
	c.scarf_off()
	await _wait(secs * 0.14)
	c.bare()
	await _wait(secs * 0.32)
	c.bunch(0.42, 0.5)
	await _wait(secs * 0.18)
	m.look_free(0.5)
	# over to the chair with it
	await _go(id, way, yaw, 1.05)
	var chair := _third()
	m.look(func(): return chair * Vector3(0.16 if how == "left" else -0.17, 0.92, -0.47), 0.4)
	m.turn("spine", Vector3(26, 0, 0), 0.6)
	for s in ["l", "r"]:
		m.hand(s, _on_chair.bind(m, chair, how, s), 0.65, Vector3(0, 0.10, 0))
	await _wait(0.28)
	c.lay(chair, how, 0.85)
	cloaks_down[home] = true
	Sfx.play_from("job_cloth", self, chair.origin + Vector3(0, 0.8, 0), -8.0, 0.05, 0.9)
	await _wait(0.95)
	c.queue_free()
	m.let_go("l", 0.7)
	m.let_go("r", 0.75)
	m.turn("spine", Vector3.ZERO, 0.8)
	m.look_free(0.6)
	_back_to_the_door(home)


func _back_to_the_door(id: String) -> void:
	await _wait(0.5)
	var at: Transform3D = marks["door_" + id]
	await _go(id, [Vector3(-0.9, 0, 1.85), at.origin] if id == "first" else [Vector3(0.40, 0, 1.12), at.origin], rad_to_deg(at.basis.get_euler().y), 0.95)
	await _let_go(id, 0.5)


func _at_collar(m: VetLiftMan, c: VetFlatCloak, s: String) -> Array:
	var k := 1.0 if s == "l" else -1.0
	var b := m.rig.global_basis.orthonormalized()
	return [c.collar(s) + b * Vector3(k * 0.012, 0.018, 0.02), b * Vector3(-k * 0.45, 0.10, -0.88), b * Vector3(-k * 0.35, -0.92, -0.10), 0.55, Vector3(k * 0.75, -0.60, 0.35)]


func _over_head(m: VetLiftMan, s: String, u: Callable) -> Array:
	var k := 1.0 if s == "l" else -1.0
	var t: float = TrooperRig.ease(u.call()) * (OVER_HEAD.size() - 1)
	var i := mini(int(t), OVER_HEAD.size() - 2)
	var p := func(j: int) -> Vector3: return OVER_HEAD[clampi(j, 0, OVER_HEAD.size() - 1)]
	var at: Vector3 = (p.call(i) as Vector3).cubic_interpolate(p.call(i + 1), p.call(i - 1), p.call(i + 2), t - i)
	var e := clampf(t / 3.0, 0.0, 1.0)      # (his hands turn over with it)
	var f := Vector3(-0.45, 0.10, -0.88).slerp(Vector3(-0.25, 0.45, 0.86), e).normalized()
	var n := Vector3(-0.35, -0.92, -0.10).slerp(Vector3(-0.95, 0.15, -0.20), e).normalized()
	var b := m.rig.global_basis.orthonormalized()
	var flip := Vector3(k, 1, 1)
	return [m.rig.global_transform * (at * flip), b * (f * flip), b * (n * flip), 0.9, Vector3(k * 0.80, -0.35 - 0.35 * absf(e - 0.5), 0.35)]


## Down onto the back of the chair with both.
func _on_chair(m: VetLiftMan, chair: Transform3D, how: String, s: String) -> Array:
	var k := 1.0 if s == "l" else -1.0
	var b := m.rig.global_basis.orthonormalized()
	var at := chair * Vector3((0.16 if how == "left" else -0.17) + k * 0.11, 0.985, -0.485)
	return [at, b * Vector3(-k * 0.2, -0.15, 0.95), b * Vector3(0, -1, -0.1), 0.35, Vector3(k * 0.7, -0.6, -0.2)]


# ---------------------------------------------------------------- the two at the door

func _do_feet() -> void:
	_wipe("first", 1, 0.0)
	await _wipe("second", 2, 0.2)


func _wipe(id: String, times: int, wait: float) -> void:
	await _wait(wait)
	var m := _have(id)
	var r: TrooperRig = men[id]
	m.look(func(): return r.global_position + r.global_basis.z * 0.45, 0.5)
	m.turn("spine", Vector3(7, 0, 0), 0.5)
	await _wait(0.4)
	for go in times:
		for s in ["r", "l"]:
			var side := 1.0 if s == "l" else -1.0
			m.sink(Vector3(-side * 0.055, -0.018, 0), 0.26)
			await _wait(0.16)
			var home: Vector3 = (m.seen[s + "_foot"] as Transform3D).origin
			home.y = 0.0
			var yaw := rad_to_deg(r.global_rotation.y) + side * 7.0
			var on := r.global_basis.z
			for i in (3 if times == 1 else 2):
				m.foot(s, home + on * 0.10, yaw, 0.18, 0.035, 0.0)
				await _wait(0.18)
				m.foot(s, home - on * 0.09 + Vector3.UP * 0.014, yaw, 0.24, 0.0, 7.0)
				Sfx.play_from(["broom_sweep_1", "broom_sweep_2", "broom_sweep_3"][i % 3], self, home, -15.0, 0.1, 1.25)
				await _wait(0.24)
			m.foot(s, home, yaw - side * 7.0, 0.24, 0.03)
			await _wait(0.2)
		if go == 0 and times > 1:
			m.sink(Vector3.ZERO, 0.3)
			await _wait(0.28)       # (he looks at them. Again.)
	m.sink(Vector3.ZERO, 0.4)
	m.turn("spine", Vector3.ZERO, 0.6)
	m.look(func(): return man.odom.eyes(), 0.6)
	await _wait(0.5)
	if id == "second":
		await _let_go(id, 0.5)
	else:
		_busy.erase(id)


func _do_case() -> void:
	var m := _have("first")
	var c: Node3D = parts.case
	_step_aside()
	m.look_free(0.5)
	# a step on and round (the end of it doesn't sweep through who stands behind
	# him), sideways to the wall, and down with it beside him
	await _go("first", [Vector3(0.80, 0, 1.92), Vector3(0.36, 0, 1.90), Vector3(K.CASE.x + 0.12, 0, K.CASE.z - 0.64)], -90.0, 1.1)
	m.walk(Vector3(K.CASE.x + 0.08, 0, K.CASE.z - 0.42), -90.0, 0.95)
	await _wait(0.80)
	var to := Transform3D(Basis(Vector3.UP, deg_to_rad(90)), K.CASE)
	m.look(K.CASE + Vector3(-0.2, 0, 0), 0.5)
	m.turn("spine", Vector3(20, 0, 9), 0.85)
	m.sink(Vector3(0.02, -0.33, -0.06), 0.9)
	m.hand("l", func(): return [K.CASE + Vector3(0, 0.205, 0), Vector3(-0.1, -1, 0.05), Vector3(0, 0, -1), 0.85, Vector3(0.6, -0.3, -0.7)], 0.9)
	await _wait(0.88)
	await _put_down(c, to, 0.1)
	Sfx.play_from("crate_land", self, K.CASE, -15.0, 0.05, 1.2)
	await _wait(0.12)
	m.let_go("l", 0.7)
	m.sink(Vector3.ZERO, 0.9)
	m.turn("spine", Vector3.ZERO, 0.9)
	m.look_free(0.6)
	await _wait(0.8)
	# (round with his back to it, and off)
	await _go("first", [Vector3(K.CASE.x + 0.36, 0, K.CASE.z - 0.72), marks.door_first.origin], 176.0, 0.9)
	await _let_go("first", 0.5)


func _step_aside() -> void:
	await _wait(0.4)
	_have("second")
	await _go("second", [marks.door_second.origin], 192.0, 0.9)
	await _let_go("second", 0.4)


# ---------------------------------------------------------------- tea

func _do_pour() -> void:
	var m := _have("odom")
	var cup: Node3D = _tea.cup
	var lever: Node3D = parts.lever
	if m.rig.position.distance_to(marks.kettle.origin) > 0.35:
		await _go("odom", [marks.kettle.origin], 90.0, 1.1)
	m.walk(marks.kettle.origin, 90, 0.7)
	m.look(func(): return cup.global_position, 0.5)
	m.turn("spine", Vector3(9, 0, 0), 0.8)
	# his right hand round the cup under the spout, his left on the lever
	m.hand("l", _on_lever, 0.85, Vector3(0.05, 0, 0))
	await _grasp(m, "r", func(): return _mid(cup.global_position), 1.1)
	Sfx.play_from("job_ratchet" if Sfx.has("job_ratchet") else "ui_tab", self, K.BOILER, -22.0, 0.05, 0.8)
	await _pull(lever, 0.0, 0.9, 0.35)
	await _fill(cup)
	await _pull(lever, 0.9, 0.0, 0.3)
	m.let_go("l", 1.0)
	await _wait(0.15)
	# up with it (it's full), and round with it to you
	_take(cup, "odom", "r")
	m.hand("r", _round(m, "r", func(): return Vector3(2.99, 1.075, 1.10)), 0.55)
	await _wait(0.4)
	m.turn("spine", Vector3.ZERO, 0.8)
	m.hand("r", _round(m, "r", func(): return m.on_him("chest", Vector3(-0.07, 1.14, 0.335)), 0.62, Vector3.ZERO, -0.05), 0.75)
	await _wait(0.4)
	m.look(func(): return cup.global_position + m.rig.global_basis.z * 0.5, 0.5)
	await _go("odom", [Vector3(2.15, 0, 0.25), Vector3(1.60, 0, -0.70), Vector3(1.20, 0, -1.20)], 118.0, 1.2)
	m.look(_you, 0.4)
	await _wait(0.5)
	# there's a tray on the chair's arm. It was hers
	var there := K.your_cup()
	m.look(there, 0.5)
	m.walk(Vector3(1.17, 0, -1.27), 118, 0.6)
	m.turn("spine", Vector3(27, 0, -3), 1.1)
	m.turn("chest", Vector3(6, 0, -5), 1.1)
	m.sink(Vector3(0, -0.13, -0.09), 1.1)
	m.hand("l", _on_his_thigh.bind(m), 0.95, Vector3(0.04, 0, 0.06))
	await _wait(0.25)
	await _set_down(m, "r", cup, there, 0.4, 1.3)
	m.let_go("r", 0.95)
	m.let_go("l", 0.8, 0.15)
	m.sink(Vector3.ZERO, 0.9)
	m.turn("chest", Vector3.ZERO, 0.8)
	m.turn("spine", Vector3.ZERO, 0.9)
	m.look(_you, 0.6)
	await _wait(0.75)
	m.walk(marks.window.origin, 62, 1.75)
	await _wait(1.8)
	_ease_off("odom", 0.7)


func _on_lever() -> Array:
	var knob := (parts.lever as Node3D).global_transform * VetFlatThings.LEVER
	var n := Vector3(0.86, -0.50, 0.05).normalized()
	return [knob - n * 0.036 - Vector3(0.01, 0.03, 0), Vector3(0.50, 0.85, 0.10), n, 0.55, Vector3(0.7, -0.7, -0.1)]


func _pull(lever: Node3D, from: float, to: float, secs: float) -> void:
	var began := _clock
	while _clock < began + secs:
		await _went
		lever.rotation.x = lerpf(from, to, TrooperRig.ease(minf(1.0, (_clock - began) / secs)))
	lever.rotation.x = to


## Tea runs out of the spout and rises in the cup.
func _fill(cup: Node3D) -> void:
	var top := K.BOILER + Vector3(K.CUP.x - K.BOILER.x, 0.188, 0)
	var tea := cup.get_node("On/Tea") as Node3D
	var run := VetKit.rod(self, top, K.CUP + Vector3(0, 0.014, 0), 0.0032, _tea_paint())
	run.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var long := top.y - K.CUP.y - 0.014
	Sfx.play_from("water_splash_1", self, K.CUP, -27.0, 0.05, 1.9)
	tea.visible = true
	_steam_from(K.CUP, 5, 0.055, "cup")
	var began := _clock
	var secs := 2.1
	while _clock < began + secs + 0.12:
		var t := _clock - began
		var level := lerpf(0.013, 0.062, minf(1.0, t / secs))
		tea.position.y = level
		tea.scale = Vector3(lerpf(0.80, 1.0, minf(1.0, t / secs)), 1, 0)
		tea.scale.z = tea.scale.x
		# (it falls at first, and breaks off at the end)
		var high := top.y if t < secs else lerpf(top.y, K.CUP.y + level, (t - secs) / 0.12)
		var low := lerpf(top.y, K.CUP.y + level, minf(1.0, t / 0.10))
		run.scale.y = maxf(0.001, (high - low) / long)
		run.position.y = (high + low) * 0.5
		await _went
	tea.position.y = 0.062
	tea.scale = Vector3.ONE
	run.queue_free()


## An old back: when he bends down to something he leans on himself.
func _on_his_thigh(m: VetLiftMan) -> Array:
	return [m.on_him("pelvis", Vector3(0.155, 0.71, 0.195)), m.way_on_him("pelvis", Vector3(-0.15, -1.0, 0.25)), m.way_on_him("pelvis", Vector3(-0.1, -0.2, -1.0)), 0.3, Vector3(0.9, -0.3, -0.3)]


var _tea_mat: StandardMaterial3D

func _tea_paint() -> StandardMaterial3D:
	if _tea_mat == null:
		_tea_mat = StandardMaterial3D.new()
		_tea_mat.albedo_color = Color(0.42, 0.17, 0.04, 0.85)
		_tea_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_tea_mat.roughness = 0.1
	return _tea_mat


## A thing goes from where it is to there, softly (his hand goes along with it).
func _slide(thing: Node3D, to: Transform3D, secs: float) -> void:
	var from := thing.transform
	var from_q := from.basis.get_rotation_quaternion()
	var to_q := to.basis.get_rotation_quaternion()
	var size := from.basis.get_scale()
	var t := 0.0
	var last := _clock
	while t < secs:
		await _went
		t += _clock - last
		last = _clock
		var e := TrooperRig.ease(minf(1.0, t / secs))
		thing.transform = Transform3D(Basis(from_q.slerp(to_q, e)).scaled(size), from.origin.lerp(to.origin, e))


func _do_cups() -> void:
	_guns = 1.3
	_next_guns = maxf(_next_guns, 7.0)
	await _wait(0.45)
	Sfx.play_from(["boom_far_1", "boom_far_2"][rng.randi() % 2], self, Vector3(-1.5, 1.5, -6), -7.0)
	await _wait(0.35)
	_guns = maxf(_guns, 0.9)
	_rattle = 1.0
	_swing_v += Vector2(0.05, 0.03)
	for i in 4:
		Sfx.play_from(["spoon_bowl_1", "spoon_bowl_3"][i % 2], self, K.TABLE + Vector3(0, 0.6, 0), -21.0 - i * 3.0, 0.15, 1.7)
		await _wait(0.17)
	await _wait(1.0)


# ---------------------------------------------------------------- his nerves

func _do_cup() -> void:
	await _until(func(): return not _busy.has("odom") and _sat, 6.0)
	var m := _have("odom")
	if not _sat:
		await _sit()
	await _wait(0.35)
	var cup: Node3D = _tea.blue
	m.look(func(): return cup.global_position, 0.4)
	await _rise()
	m.walk(marks.table.origin, 34, 1.3)
	await _wait(0.9)
	var by := cup.position
	m.turn("spine", Vector3(40, 0, -3), 0.95)
	m.turn("chest", Vector3(9, 0, -5), 0.95)
	m.sink(Vector3(0, -0.16, -0.10), 0.95)
	m.hand("l", _on_his_thigh.bind(m), 0.8, Vector3(0.04, 0, 0.06))
	var c := func(): return _mid(cup.global_position)
	await _grasp(m, "r", c, 1.0)
	Sfx.play_from("spoon_bowl_1", self, by, -22.0, 0.05, 1.5)
	await _slide(cup, Transform3D(Basis(Vector3.UP, 1.1), by + Vector3(0.085, 0, 0.05)), 0.6)
	await _wait(0.22)
	await _slide(cup, Transform3D(Basis(Vector3.UP, 0.75), by + Vector3(0.07, 0, 0.045)), 0.35)      # (no. There.)
	await _ungrasp(m, "r", c)
	m.turn("chest", Vector3.ZERO, 0.8)
	m.turn("spine", Vector3.ZERO, 1.0)
	m.sink(Vector3.ZERO, 0.9)
	m.let_go("r", 0.95)
	m.let_go("l", 0.8, 0.1)
	await _wait(0.4)
	m.look_free(0.6)
	m.walk(marks.odom_chair.origin, K.HIS_YAW, 1.25)
	await _wait(1.15)
	await _sit()
	# his own cup, from the little table
	var his: Node3D = _tea.his
	m.look(func(): return his.global_position, 0.4)
	m.turn("chest", Vector3(6, 0, -6), 0.8)
	await _pick_up(m, "odom", "r", his, 1.0)
	m.turn("chest", Vector3.ZERO, 0.9)
	m.hand("r", _round(m, "r", func(): return _mid(_his_place()) + Vector3(0, 0.09, 0)), 0.35)
	await _wait(0.22)
	m.hand("r", _round(m, "r", _before_him.bind(m), 0.62, Vector3.ZERO, -0.05), 0.8)
	await _wait(0.5)
	m.look(_you, 0.5)
	await _wait(0.4)
	_busy.erase("odom")


## Where his own cup stands, and where he holds it.
func _his_place() -> Vector3:
	return K.HIS_STOOL + Vector3(0.0, K.HIS_TOP, -0.02)


func _before_him(m: VetLiftMan) -> Vector3:
	return m.on_him("chest", Vector3(-0.04, 1.17, 0.32))


func _do_shake() -> void:
	var m := _have("odom")
	var his: Node3D = _tea.his
	m.look(func(): return his.global_position, 0.5)
	_shiver(m, 0.0045, 1.5)
	for i in 5:
		Sfx.play_from(["spoon_bowl_3", "spoon_bowl_1"][i % 2], self, his.position, -24.0, 0.2, 2.0)
		await _wait(0.2)
	if _held.has(his):
		m.turn("chest", Vector3(6, 0, -6), 0.8)
		await _set_down(m, "r", his, _his_place(), -0.35, 1.25, -17.0)
		m.turn("chest", Vector3.ZERO, 0.8)
	# one hand over the other, so that you don't see it
	m.hand("r", _in_his_lap.bind(m, "r"), 0.8, Vector3(0, 0.08, 0))
	m.hand("l", _in_his_lap.bind(m, "l"), 0.9, Vector3(0, 0.05, 0))
	await _wait(0.9)
	_shiver(m, 0.0012, 1.2)
	m.look_free(0.7)
	_folded = true
	_busy.erase("odom")


## His hands in his lap, the left one over the right one.
func _in_his_lap(m: VetLiftMan, s: String) -> Array:
	if s == "r":
		return [m.on_him("pelvis", Vector3(-0.02, 0.995, 0.30)), m.way_on_him("pelvis", Vector3(0.7, -0.25, 0.6)), Vector3(0, -1, 0.1), 0.55]
	return [m.on_him("pelvis", Vector3(-0.02, 1.050, 0.30)), m.way_on_him("pelvis", Vector3(-0.7, -0.25, 0.6)), Vector3(0, -1, 0.1), 0.6]


# ---------------------------------------------------------------- what he tells with

var _folded := false           ## his hands lie in his lap: he can talk with them
var _tells := false
var _tells_in := 0.8
var _told := 0

## Sitting there and telling it he doesn't keep still: a hand opens, he leans in,
## he shakes his head, both hands show how big.
func _telling(delta: float) -> void:
	if not _folded or _tells:
		return
	if _busy.has("odom") or not _sat:
		_folded = false
		return
	if VetFolk.face(men.odom).talk <= 0.4:
		return
	_tells_in -= delta
	if _tells_in <= 0.0:
		_tells_in = rng.randf_range(0.9, 2.3)
		_tell(_told % 5)
		_told += 1


func _tell(which: int) -> void:
	_tells = true
	var m: VetLiftMan = man.odom
	match which:
		0, 3:      # his left hand opens towards you
			var far := 0.04 if which == 3 else 0.0
			m.hand("l", func(): return [m.on_him("chest", Vector3(0.21 + far, 1.08 + far, 0.35)), m.way_on_him("chest", Vector3(0.15, 0.22, 0.95)), m.way_on_him("chest", Vector3(-0.35, 0.90, -0.15)), 0.22, Vector3(0.75, -0.65, -0.2)], 0.6, Vector3(0.02, 0.05, 0.02))
			m.turn("chest", Vector3(2, 5, 0), 0.7)
			if await _tells_on(rng.randf_range(1.1, 1.6)):
				m.hand("l", _in_his_lap.bind(m, "l"), 0.8, Vector3(0.02, 0.04, 0))
				m.turn("chest", Vector3.ZERO, 0.9)
				await _tells_on(0.9)
		1:         # he leans in
			m.turn("spine", Vector3(7, -3, 0), 1.0)
			m.turn("chest", Vector3(4, 0, 2), 1.1)
			if await _tells_on(rng.randf_range(2.2, 3.2)):
				m.turn("spine", Vector3.ZERO, 1.4)
				m.turn("chest", Vector3.ZERO, 1.3)
				await _tells_on(1.2)
		2:         # no: his head, and his eyes go down
			m.turn("head", Vector3(5, 9, 0), 0.32)
			if await _tells_on(0.34):
				m.turn("head", Vector3(6, -8, 0), 0.42)
				if await _tells_on(0.44):
					m.turn("head", Vector3(5, 5, 0), 0.40)
					if await _tells_on(0.42):
						m.turn("head", Vector3.ZERO, 0.6)
						await _tells_on(0.5)
		4:         # so big: both hands
			for s in ["l", "r"]:
				var k := 1.0 if s == "l" else -1.0
				m.hand(s, func(): return [m.on_him("chest", Vector3(k * 0.17, 1.09, 0.36)), m.way_on_him("chest", Vector3(-k * 0.05, 0.10, 1.0)), m.way_on_him("chest", Vector3(-k, 0.15, 0.0)), 0.22, Vector3(k * 0.80, -0.6, -0.2)], 0.62 if s == "l" else 0.72, Vector3(k * 0.03, 0.05, 0.02))
			if await _tells_on(1.7):
				m.hand("r", _in_his_lap.bind(m, "r"), 0.75, Vector3(-0.02, 0.05, 0))
				m.hand("l", _in_his_lap.bind(m, "l"), 1.0, Vector3(0.02, 0.07, 0))
				await _tells_on(1.0)
	if _busy.has("odom") or not _sat:
		# (somebody else has him now: only his back is still where this had it)
		m.turn("head", Vector3.ZERO, 0.5)
		if which != 2:
			m.turn("chest", Vector3.ZERO, 0.6)
	_tells = false


## So long, unless a cue takes him first.
func _tells_on(secs: float) -> bool:
	await _until(func(): return _busy.has("odom") or not _sat, secs)
	return not _busy.has("odom") and _sat


func _shiver(m: VetLiftMan, to: float, secs: float) -> void:
	var from := m.shiver
	var t := 0.0
	var last := _clock
	while t < secs:
		await _went
		t += _clock - last
		last = _clock
		m.shiver = lerpf(from, to, minf(1.0, t / secs))


# ---------------------------------------------------------------- the paper

func _do_tin() -> void:
	var m := _have("odom")
	var tin: Node3D = _tea.tin
	var lid: Node3D = _tea.lid
	_shiver(m, 0.0008, 1.0)
	m.let_go("l", 0.6)
	m.let_go("r", 0.6)
	if _sat:
		await _rise()
	m.look_free(0.4)
	await _go("odom", [Vector3(0.05, 0, -1.70), Vector3(-0.20, 0, -1.24), Vector3(-0.8, 0, -1.02), Vector3(-1.6, 0, -1.22), Vector3(-2.3, 0, -1.60), marks.shelf.origin], -90.0, 1.3)
	m.look(func(): return tin.global_position, 0.3)
	# a hand on either side of it, out it comes, and his left one goes under it
	var beside := func(): return [tin.global_transform * Vector3(-0.112, 0.045, 0.05), Vector3(-0.95, 0.1, 0.0), Vector3(0, 0, -1), 0.2, Vector3(0.6, -0.7, -0.2)]
	m.hand("l", beside, 0.75, Vector3(0.08, 0.10, 0.05))
	m.hand("r", func(): return [tin.global_transform * Vector3(0.112, 0.045, 0.05), Vector3(-0.95, 0.1, 0.0), Vector3(0, 0, 1), 0.2, Vector3(-0.6, -0.7, -0.2)], 0.75, Vector3(-0.08, 0.10, -0.05))
	await _wait(0.8)
	Sfx.play_from("tray", self, K.TIN, -19.0, 0.05, 1.7)
	var chest := func() -> Transform3D: return Transform3D(Basis(Vector3.UP, m.rig.global_rotation.y + PI), m.rig.global_transform * Vector3(0.03, 1.10, 0.33))
	_slide_to(tin, chest, 0.75)
	await _wait(0.32)
	m.hand("l", func(): return [tin.global_transform * Vector3(-0.05, 0.004, 0.09), Vector3(-0.95, 0.1, -0.1), Vector3(0, 1, 0), 0.3, Vector3(0.5, -0.8, -0.2)], 0.42, Vector3(0.05, -0.05, 0.05))
	await _wait(0.43)
	# the lid
	m.hand("r", func(): return [lid.global_transform * Vector3(0.05, 0.016, 0.165), (lid.global_basis * Vector3(-0.3, 0.05, -0.9)).normalized(), (lid.global_basis * Vector3(0, -1, 0.1)).normalized(), 0.35, Vector3(-0.7, -0.5, -0.1)], 0.45, Vector3(0, 0.05, 0))
	await _wait(0.5)
	Sfx.play_from("locker_open", self, tin.position, -20.0, 0.05, 1.8)
	docket.visible = true
	docket.open = 0.0
	docket.transform = tin.transform * _in_tin()
	var t := 0.0
	var last := _clock
	while t < 0.55:
		await _went
		t += _clock - last
		last = _clock
		lid.rotation.x = -deg_to_rad(112) * TrooperRig.ease(minf(1.0, t / 0.55))
	m.look(func(): return docket.global_position, 0.3)
	# the docket
	m.hand("r", func(): return [docket.global_transform * Vector3(0.10, 0.0, -0.004), (tin.global_basis * Vector3(-0.45, -0.8, -0.45)).normalized(), (tin.global_basis * Vector3(-0.75, -0.6, 0.0)).normalized(), 0.5, Vector3(-0.95, 0.1, -0.1)], 0.5, Vector3(0, 0.06, 0))
	await _wait(0.55)
	Sfx.play_from("job_cloth", self, tin.position, -18.0, 0.1, 1.6)
	var up := func() -> Transform3D: return Transform3D(Basis(Vector3.UP, m.rig.global_rotation.y + PI) * Basis(Vector3.RIGHT, deg_to_rad(-38)), m.rig.global_transform * Vector3(-0.12, 1.22, 0.32))
	await _slide_to(docket, up, 0.55)
	_paper = up
	# the tin goes back, open
	m.look(func(): return tin.global_position, 0.3)
	m.hand("l", beside, 0.4, Vector3(0.05, -0.05, 0.05))
	await _slide(tin, Transform3D(Basis(Vector3.UP, deg_to_rad(90)), K.TIN), 0.65)
	Sfx.play_from("tray", self, K.TIN, -21.0, 0.05, 1.7)
	m.let_go("l", 0.5)
	m.look(func(): return docket.global_position, 0.4)
	await _wait(0.2)


var _paper := Callable()        ## where the docket is while he has it


## Folded, the docket lies on its back in the tin.
func _in_tin() -> Transform3D:
	return Transform3D(Basis(Vector3.RIGHT, deg_to_rad(-90)), Vector3(-0.08, 0.012, 0.0))


## The same as _slide, to something that moves itself.
func _slide_to(thing: Node3D, to: Callable, secs: float) -> void:
	var from := thing.global_transform
	var q := from.basis.orthonormalized().get_rotation_quaternion()
	var t := 0.0
	var last := _clock
	while t < secs:
		await _went
		t += _clock - last
		last = _clock
		var e := TrooperRig.ease(minf(1.0, t / secs))
		var b: Transform3D = to.call()
		thing.global_transform = Transform3D(Basis(q.slerp(b.basis.orthonormalized().get_rotation_quaternion(), e)), from.origin.lerp(b.origin, e))


## His hands on the two sides of the sheet: fingers behind it, thumbs before it.
func _on_paper(s: String) -> Array:
	var x := docket.global_transform
	var side := 1.0 if s == "r" else -1.0
	var wide := lerpf(0.02, 0.135, smoothstep(0.0, 0.5, docket.open)) if s == "l" else 0.135
	var at := x * Vector3(side * wide, -0.075, -0.014)
	return [at, (x.basis * Vector3(-side * 0.62, 0.78, 0.0)).normalized(), x.basis.z, 0.22, Vector3(-side * 0.55, -0.85, -0.05), 0.55]


func _do_docket() -> void:
	var m := _have("odom")
	if docket == null or not docket.visible:
		docket.visible = true
	var hold := func() -> Transform3D:
		return Transform3D(Basis(Vector3.UP, m.rig.global_rotation.y + PI) * Basis(Vector3.RIGHT, deg_to_rad(-34)), m.rig.global_transform * Vector3(0.0, 1.20, 0.36))
	m.hand("r", _on_paper.bind("r"), 0.6)
	m.hand("l", _on_paper.bind("l"), 0.8, Vector3(0.09, 0.02, 0.13))
	m.look(func(): return docket.global_position, 0.4)
	_paper_on(hold, 0.8)
	_unfold(0.75, 2.6)
	await _go("odom", [Vector3(-2.2, 0, -1.55), Vector3(-1.5, 0, -1.16), Vector3(-0.8, 0, -1.02), Vector3(-0.22, 0, -1.26), Vector3(0.35, 0, -1.92), HOLD], HOLD_YAW, 1.35)
	# up to the light
	var held := func() -> Transform3D:
		return Transform3D(Basis(Vector3.UP, deg_to_rad(PAPER_YAW)) * Basis(Vector3.RIGHT, deg_to_rad(-4)), PAPER)
	_paper_on(held, 1.15)
	m.turn("head", Vector3(-4, 0, 0), 0.9)
	var t := 0.0
	var last := _clock
	while t < 1.1:
		await _went
		t += _clock - last
		last = _clock
		docket.shine(lerpf(0.10, 0.34, t / 1.1))
	await _wait(0.25)


var _paper_job := 0

## The sheet goes to where `to` says and stays there, whatever he does.
func _paper_on(to: Callable, secs: float) -> void:
	_paper_job += 1
	var mine := _paper_job
	await _slide_to(docket, to, secs)
	while mine == _paper_job and is_instance_valid(docket):
		var x: Transform3D = to.call()
		var c := _clock
		docket.global_transform = x * Transform3D(Basis.from_euler(Vector3(sin(c * 1.9) * 0.010, sin(c * 1.3) * 0.012, sin(c * 1.6) * 0.008)), Vector3(sin(c * 13.1) * 0.0006, sin(c * 11.3) * 0.0008, 0))
		await _went


func _unfold(wait: float, secs: float) -> void:
	await _wait(wait)
	Sfx.play_from("job_cloth", self, docket.position, -15.0, 0.1, 1.5)
	var t := 0.0
	var last := _clock
	while t < secs:
		await _went
		t += _clock - last
		last = _clock
		var u := minf(1.0, t / secs)
		docket.open = 0.55 * TrooperRig.ease(minf(1.0, u / 0.48)) + 0.45 * TrooperRig.ease(clampf((u - 0.52) / 0.48, 0.0, 1.0))


# ---------------------------------------------------------------- the most important second and a half

func _do_hole() -> void:
	var m := _have("odom")
	_stopped = true                      # (you notice the clock now that it isn't there)
	glass.hole()
	Sfx.play_from("lamp_green", self, K.HOLE, -4.0, 0.0, 2.4)
	Sfx.play_from("shell_in", self, K.HOLE, -14.0, 0.0, 1.9)
	_streak()
	_burning()
	# It has gone through him as well. It takes him a moment.
	m.jolt(Vector3(0.05, 0.02, 0.30))
	m.turn("chest", Vector3(-5, 0, 0), 0.10)
	m.turn("chest", Vector3(4, 0, 0), 0.9, 0.16)
	Odom.face(m.rig).stare = true
	m.idle = false
	_burn_mark(m)
	_give(m)
	await _wait(0.40)
	_look_over(m, func(): return docket.global_transform * VetFlatDocket.burn_at(), 0.4)      # he looks at the paper
	await _wait(1.0)
	_look_over(m, _you, 0.75)                                            # he looks at you
	m.turn("spine", Vector3(2, -14, 0), 0.95)
	m.turn("chest", Vector3(3, -17, 0), 0.95)
	m.breathe(0.1, 8.0, 0.8)
	await _wait(1.2)


## The sheet comes down a little as his arms forget it.
func _give(m: VetLiftMan) -> void:
	await _wait(0.03)
	var from := docket.global_transform
	var t := 0.0
	_paper_on(func() -> Transform3D:
		var e := smoothstep(1.3, 2.6, t)
		var kick := exp(-t * 6.0) * sin(t * 26.0) * 0.012
		return Transform3D(Basis(Vector3.RIGHT, -0.16 * e) * from.basis, from.origin + Vector3(-0.015 * e, -0.085 * e + kick * 0.3, 0.02 * e + kick)), 0.05)
	var last := _clock
	while t < 3.0 and not glass.broken:
		await _went
		t += _clock - last
		last = _clock
	m.idle = false


## Nothing you'd swear to: a line in the air, and it's gone.
func _streak() -> void:
	var b := VetKit.bolt(self, K.HOLE - K.SHOT * 2.4, K.HOLE + K.SHOT * 0.78, Color("ff5a3a"), 0.006)
	await _wait(0.034)
	b.queue_free()


func _burning() -> void:
	var t := 0.0
	var last := _clock
	var puffs := []
	for i in 9:
		puffs.append(VetKit.puff(self, PAPER, 0.05, Color(0.7, 0.72, 0.76, 0.0), 1.0 + i))
	while t < 4.0 and not glass.broken:
		await _went
		t += _clock - last
		last = _clock
		docket.burn = clampf(0.12 * smoothstep(0.0, 0.05, t) + 0.88 * (1.0 - pow(1.0 - clampf((t - 0.05) / 1.7, 0.0, 1.0), 2.2)), 0.001, 1.0)
		docket.glow = smoothstep(0.0, 0.1, t) * (1.0 - 0.75 * smoothstep(1.2, 3.2, t)) * (0.85 + 0.15 * sin(t * 23.0))
		var from := docket.global_transform * (VetFlatDocket.burn_at() + Vector3(0, 0.05, 0.01))
		for i in puffs.size():
			var u := fposmod(t * 0.75 + float(i) / puffs.size(), 1.0)
			var p: MeshInstance3D = puffs[i]
			p.global_position = from + Vector3(sin(u * 6.0 + i) * 0.02 - 0.02 * u, u * 0.42, 0.03 * u)
			p.scale = Vector3.ONE * (0.035 + 0.13 * u) / maxf(CineKit.quad().size.x, 0.001)
			(p.material_override as ShaderMaterial).set_shader_parameter("c", Color(0.66, 0.70, 0.76, 0.34 * smoothstep(0.0, 0.15, u) * (1.0 - u) * smoothstep(0.05, 0.5, t)))
	for p in puffs:
		p.queue_free()


## Where it went into his coat: a small black ring, hot for a second.
func _burn_mark(m: VetLiftMan) -> void:
	var sk := m.rig.skeleton()
	var on := BoneAttachment3D.new()
	sk.add_child(on)
	on.bone_name = sk.get_bone_name(int(m.rig._bone.chest))
	var q := MeshInstance3D.new()
	var s := QuadMesh.new()
	s.size = Vector2(0.07, 0.07)
	q.mesh = s
	q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	q.material_override = CineKit.shader_mat("shader_type spatial; render_mode blend_mix, depth_draw_never, cull_disabled; uniform float hot = 1.0; void fragment() { float r = length(UV - 0.5) * 2.0; float n = 0.12 * sin(atan(UV.y - 0.5, UV.x - 0.5) * 7.0); ALBEDO = vec3(0.012); ROUGHNESS = 1.0; EMISSION = vec3(1.0, 0.3, 0.05) * hot * smoothstep(0.55, 0.3, r + n) * smoothstep(0.1, 0.3, r) * 2.0; ALPHA = 0.94 * smoothstep(1.0, 0.45, r + n); }")
	on.add_child(q)
	# (on the front of his coat, a hand under his collar, on the right)
	q.global_transform = Transform3D(m.rig.global_basis.orthonormalized() * Basis(Vector3.RIGHT, deg_to_rad(-6)), m.on_him("chest", Vector3(-0.045, 1.27, 0.152)))
	_mark_on_him = q
	var t := 0.0
	var last := _clock
	while t < 3.0:
		await _went
		t += _clock - last
		last = _clock
		(q.material_override as ShaderMaterial).set_shader_parameter("hot", 1.0 - smoothstep(0.4, 2.6, t))


func _do_glass() -> void:
	var m: VetLiftMan = man.odom
	_busy["odom"] = true
	glass.burst()
	_stopped = true
	Sfx.play_from("lamp_break", self, K.HOLE, 4.0, 0.0, 0.62)
	Sfx.play_from("lamp_break", self, Vector3(-0.6, 1.5, -3), 2.0, 0.0, 0.85)
	Sfx.play_from("cover_smash_1", self, K.HOLE, -3.0, 0.0, 1.35)
	_wind_to = 1.0
	_blow()
	_swing_v += Vector2(0.9, 2.6)
	_rattle = 1.0
	_throw_sheets()
	_topple()
	_fall(m)
	_docket_flies()
	await _wait(0.28)
	Sfx.play_from("lamp_break", self, Vector3(-2.4, 0.2, -1.8), -1.0, 0.0, 1.15)
	await _wait(0.42)
	(parts.corner_lamp as OmniLight3D).light_energy = 0.0
	for i in 5:
		Sfx.play_from("spoon_bowl_%d" % (1 + i % 3), self, Vector3(rng.randf_range(-1.5, 2.0), 0.1, rng.randf_range(-2.0, 0.5)), -12.0, 0.3, 2.1)
		await _wait(0.09)
	# and last of all, what did it
	Sfx.play_from("rifle_long", self, K.HOLE - K.SHOT * 9.0, 3.0, 0.0, 0.8)
	Sfx.play_from("boom_far_2", self, K.HOLE - K.SHOT * 7.0, -2.0, 0.0, 0.9)
	await _wait(0.85)


func _fall(m: VetLiftMan) -> void:
	# (his hands forget the sheet where they are: they don't fly off after it)
	for s in ["l", "r"]:
		var a: Array = m._hands[s].aim.call() if m.holds(s) else []
		if not a.is_empty():
			var x := m.moved("chest").affine_inverse()
			m._hands[s].aim = func() -> Array:
				var c := m.moved("chest")
				return [c * (x * (a[0] as Vector3)), c.basis * (x.basis * a[1]), c.basis * (x.basis * a[2]), a[3], a[4]]
	_dead("odom")
	m.let_go("l", 0.78)
	m.let_go("r", 0.88)
	m.look_free(0.35)
	m.turn("head", Vector3.ZERO, 0.4)
	m.turn("spine", Vector3.ZERO, 0.6)
	m.turn("chest", Vector3.ZERO, 0.6)
	_no_more_standing()
	m.rig.play_anim(DIES, 0.26, 0.15)
	m.rig.clip_speed(1.16)
	# it turns him, and his boots go along with him for a step or two; then they don't
	m.walk(HOLD, FALL_YAW, 0.6)
	await _wait(0.45)
	m._walks = false
	_onto_his_back(m)
	m.after.append(_boots_up.bind(m.rig))
	m.foot_free("l", 0.4)
	m.foot_free("r", 0.4)
	await _wait(0.80)
	Sfx.play_from("body_fall_1", self, HOLD + Vector3(-0.2, 0, 0.5), -5.0)
	# (as long as his clip has left, and there he stays)
	await _until(func(): return m.rig.clip_left() < 0.05, 2.5)
	m.rig.clip_speed(0.0)
	# (no done_with() here: as that lets go of him his back comes up off the floor and
	# goes round once, half a second, just as the picture goes dark)


## The clip has his hip and his back in the floor, and bounces him off it: so much
## higher or lower he goes, by how far into it he is.
const DOWN := [[1.16, 0.0], [1.36, 0.108], [1.49, 0.156], [1.64, 0.045], [1.85, -0.021], [2.1, -0.002], [2.30, 0.010], [2.62, ON_BACK]]

func _onto_his_back(m: VetLiftMan) -> void:
	var o := m.rig
	var from := o.position.y
	Odom.face(o).live.floor_at = global_position.y + 0.008
	while o.anim == DIES:
		# (where the clip will be in this picture)
		var u := o.clip_time() + get_process_delta_time() * o._player.get_playing_speed()
		var up: float = DOWN[-1][1]
		for i in DOWN.size():
			if u < float(DOWN[i][0]):
				up = 0.0 if i == 0 else lerpf(DOWN[i - 1][1], DOWN[i][1], smoothstep(DOWN[i - 1][0], DOWN[i][0], u))
				break
		if u > float(DOWN[0][0]):
			m._moves = false               # (he's done turning)
			o.position.y = from + up
			_was["odom"] = o.position      # (it isn't the story that moves him)
		if u >= float(DOWN[-1][0]) or o.clip_left() < 0.03 or o.clip_left() == INF:
			return
		await _went


## And no toe and no heel of his in it, as his boots come off it.
func _boots_up(o: TrooperRig) -> void:
	var sk := o.skeleton()
	for s in ["l", "r"]:
		var foot: int = o._bone[s + "_foot"]
		var leg: Dictionary = o._leg[s]
		var x := sk.global_transform * sk.get_bone_global_pose(foot)
		var turned := x.basis.orthonormalized() * (o._to_model.basis * sk.get_bone_global_rest(foot).basis).orthonormalized().inverse()
		var low := 0.0
		for z: float in [(leg.toe as Vector3).z + 0.085, (leg.ankle as Vector3).z - 0.07]:
			low = minf(low, (x.origin + turned * (Vector3((leg.toe as Vector3).x, 0, z) - (leg.ankle as Vector3))).y - global_position.y)
		if low < -0.002:
			o.put_foot(s, x.origin + Vector3(0, -low, 0))


## He won't get up again: the scene player, who gives a man who has stood long
## enough another way of standing, has no more to say about him.
func _dead(id: String) -> void:
	_gone[id] = true
	var stage := get_parent().get_parent() as LiveStage if get_parent() != null else null
	if stage != null and stage.men.has(id):
		var lm: LiveMan = stage.men[id]
		lm.pose = DIES
		lm.looks = Vector3.INF
		lm.stood = INF


## He's off his feet for good: nothing holds his back up straight, or his boots
## to the floor, from here on. His clip has him, and he doesn't breathe.
func _no_more_standing(secs := 0.4) -> void:
	(man.odom as VetLiftMan).breathe(0.0, 8.0, 0.2)
	var b: CrewBody = (legs.odom as VetFieldsMan).body
	if b == null or not is_instance_valid(b):
		return
	b.upright = false
	b.loose = false
	var began := _clock
	while _clock - began < secs:
		await _went
		b.influence = 1.0 - TrooperRig.ease(minf(1.0, (_clock - began) / secs))
	b.influence = 0.0
	b.active = false


func _docket_flies() -> void:
	_paper_job += 1
	var from := docket.global_transform
	var q := from.basis.get_rotation_quaternion()
	var end := Transform3D(Basis(Vector3.UP, deg_to_rad(24)) * Basis(Vector3.RIGHT, deg_to_rad(-90)), LIES)
	var end_q := end.basis.get_rotation_quaternion()
	docket.flap = 1.0
	var t := 0.0
	var last := _clock
	while t < 2.3:
		await _went
		t += _clock - last
		last = _clock
		var u := minf(1.0, t / 2.3)
		var e := 1.0 - pow(1.0 - u, 2.0)
		var at := from.origin.lerp(end.origin, e)
		at.y = lerpf(from.origin.y, end.origin.y, u * u) + 0.42 * sin(PI * u) * (1.0 - u * 0.5)
		at += Vector3(sin(u * 9.0) * 0.16, 0, 0.55 * sin(PI * u)) * (1.0 - u)
		var spin := Basis.from_euler(Vector3(-5.0 * (1.0 - u) * u, 4.0 * sin(u * 5.0) * (1.0 - u), 2.6 * sin(u * 7.0) * (1.0 - u) * minf(1.0, u * 5.0)))
		docket.global_transform = Transform3D(spin * Basis(q.slerp(end_q, TrooperRig.ease(u))), at)
		docket.flap = (1.0 - u) * minf(1.0, t * 8.0)
		docket.shine(lerpf(0.34, 0.16, u))


## The cups on the sill and the table go where the glass goes.
func _topple() -> void:
	for e in [[_tea.get("cup"), Vector3(-0.5, 0.02, 1.6), 0.0, 0.0], [_tea.get("blue"), Vector3(-0.15, 0.03, 0.9), 0.12, 0.0], [_tea.get("third"), Vector3(-0.3, 0.03, 0.7), 0.16, 0.0], [_tea.get("his"), Vector3(-0.3, 0.03, 0.8), 0.10, 0.0]]:
		if e[0] != null:
			_thrown(e[0], e[1], e[2])


func _thrown(n: Node3D, by: Vector3, late: float) -> void:
	await _wait(late)
	_held.erase(n)
	var on := n.get_node_or_null("On") as Node3D
	if on != null:
		on.set_meta("gone", true)
	var v := Vector3(by.x, 1.1, by.z) * rng.randf_range(0.9, 1.2)
	var spin := Vector3(rng.randf_range(-9, 9), rng.randf_range(-5, 5), rng.randf_range(-9, 9))
	var t := 0.0
	var last := _clock
	while n.position.y > 0.03 and t < 2.0:
		await _went
		var d := _clock - last
		last = _clock
		t += d
		v.y -= 9.8 * d
		n.position += v * d
		n.rotation += spin * d
	n.position.y = 0.03
	n.rotation.x = snappedf(n.rotation.x, PI)
	Sfx.play_from("lamp_break", self, n.position, -14.0, 0.2, 1.9)
