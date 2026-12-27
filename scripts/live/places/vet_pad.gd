extends VetPlace
## The same pad, later: floodlights, the barrier up and nobody at it, an alarm
## going, the shuttle warm with her ramp down. Then inside her, and up. (Scene
## 18, and the end of 17.)
##
##   [place vet_pad night]
##   [do up]          the pilot runs for her with you, a few steps ahead, and looks round for you; at the foot of the
##                    ramp he waits if you're far behind. On the ramp there's one shot out of the city (done "hit"). He
##                    stands a moment, looks down at himself, and goes on in (done "past")
##   [do shot]        you're in your seat: he comes up from below, moves the book off his, climbs in, belts up (done
##                    "shot", 9 s after that). Without [do up] before it he turns, goes up and is shot first
##   [do ramp]        it shuts (done, 3 s)
##   [do switches]    his hands go over them, one after the other; her engines rise (done, 5.6 s)
##   [do lift]        she lifts, the port drops away under the glass (done, 10 s)
##   [do slump]       his hands come off the stick, his head goes down, she tips (done, 3.4 s)
##
## Two spots to see it from: `strap`, in her bay, looking out over the ramp
## (for shot and ramp), and `seat_you`, the second seat in her cockpit (for the
## rest). Told from the seat alone it works as well: you hear the shot.
##
## She never moves herself: what she does, the world outside does the other way
## round (_world), so you can sit on a mark. Her cockpit is VetCockpitKit's.

const RAMP_SECS := 2.9
const SWITCH_SECS := 5.6
const LIFT_SECS := 10.0
const SLUMP_SECS := 3.4
const AMBIENT := 0.82
const SHOOTER := Vector3(13.0, 24.0, -92.0)
const GAP := Vector3(-0.07, VetCockpitKit.FLOOR, -6.84)       # where he stands behind the seats
const BOOK_ON_SEAT := Vector3(-0.47, 3.985, -7.42)
const BOOK_AWAY := Vector3(0.02, 4.185, -7.50)

var town: VetPortTown
var cab: VetCockpitKit
var ship: Node3D
var fly := {"pos": Vector3.ZERO, "yaw": 0.0, "pitch": 0.0, "roll": 0.0}
var _world: Node3D
var _sky: ShaderMaterial
var _haze: Array = []
var _blots: MultiMesh
var _t := 0.0
var _look_round := 0.0
var _seen_from := Vector3.INF
var _run := {}
var _alarm: Array = []               # [the light, its turn]
var _sounds: Array = []
var _hum: AudioStreamPlayer
var _low: AudioStreamPlayer
var _open := 1.0                     # her ramp
# --- the pilot
var _p := ""                         # what he is doing now (see _steps)
var _pt := 0.0                       # and for how long
var _way: Array = []                 # the points he still has to walk to
var _v := 0.0
var _foot := 0.0                      # until his next step can be heard
var _every := 0.5
var _told := {}
var _hit := -1.0                     # seconds since the shot, or -1
var _side := 0.0                     # his hand on his side
var _wound: Node3D
var _ember: StandardMaterial3D
var _book: Node3D
var _seat: PilotSeat
var _from := {}                      # how he stood before he climbed into his seat
var _u := 0.0                        # ... and how far he is
var _belt: Array = []
var _belt_t := -1.0
var _power := 0.4


func build(_args: Array) -> void:
	_world = Node3D.new()
	_world.name = "World"
	add_child(_world)
	town = VetPortTown.new(_world, true)
	town.pad()
	town.gate()
	town.street(-72.0)
	town.finish()
	light = town.root
	VetPortKit.city(_world, 1140, Vector2(12, -70), 235.0, VetPortTown.clear())
	_sky = VetPortKit.sky(_world, Vector3(-0.35, 0, -1).normalized(), 0.12)
	VetPortKit.motes(self, 300)
	VetPortKit.traffic(_world, [[Vector3(-160, 42, -70), Vector3(170, 50, -84), 3], [Vector3(60, 64, 120), Vector3(38, 58, -300), 3]])
	_weather()
	cab = VetCockpitKit.make(self)
	ship = cab.hull()
	AttackShuttle.legs(ship, 1.0)
	AttackShuttle.wings(ship, 1.0)
	AttackShuttle.hatch(ship, 1.0)
	_ship_lamps()
	cab.power(_power)
	_floor()
	_marks()
	_people()
	camera("pad", Vector3(-13.5, 5.6, -30.0), Vector3(0.0, 1.6, -13.0), 50.0, AABB(Vector3(-19, -1, -39), Vector3(38, 9, 26.4)))
	camera("ramp", Vector3(4.2, 0.9, -17.4), Vector3(0.0, 1.7, -11.2), 54.0, AABB(Vector3(-3, -1, -15.0), Vector3(6, 4, 4.2)))
	camera("bay", Vector3(0.56, 2.72, -4.3), Vector3(-0.1, 1.7, -10.5), 64.0, AABB(Vector3(-1.2, 0, -10.8), Vector3(2.4, 3.3, 9)))
	camera("dash", Vector3(0.30, 4.80, -8.52), Vector3(-0.36, 4.36, -6.9), 66.0, AABB(Vector3(-1.3, 3.35, -9.2), Vector3(2.6, 2.2, 3.6)))
	_hum = Sfx.loop("room_cockpit", self, -20.0)
	_low = Sfx.loop("engine_deep", self, -17.0)
	_sounds = [_hum, _low]
	var horn := Node3D.new()
	_world.add_child(horn)
	horn.position = Vector3(5.5, 3.2, -38)
	Sfx.loop_at("klaxon", horn, -13.0, 9.0, 90.0)
	RenderingServer.frame_pre_draw.connect(_lamps)


func _exit_tree() -> void:
	if RenderingServer.frame_pre_draw.is_connected(_lamps):
		RenderingServer.frame_pre_draw.disconnect(_lamps)
	for p in _sounds:
		if is_instance_valid(p):
			(p as Node).queue_free()


# ================================================================ the night

func _weather() -> void:
	env.background_color = Color("0a1426")
	env.ambient_light_color = Color("4a648f")
	env.ambient_light_energy = AMBIENT
	env.fog_enabled = true
	env.fog_light_color = Color("1f3c66")
	env.fog_light_energy = 1.0
	env.fog_density = 0.0056
	env.fog_sky_affect = 0.0
	env.glow_bloom = 0.05
	env.tonemap_exposure = 1.5
	# The gas they let into the city lies over the roofs behind the gate, and
	# comes down the street.
	for e in [[AABB(Vector3(-90, 4, -190), Vector3(180, 26, 110)), 110, 26.0, Color("a9b88f"), 0.050], [AABB(Vector3(-16, 0, -92), Vector3(32, 5, 50)), 70, 7.0, Color("a8b790"), 0.045],
		[AABB(Vector3(-20, 0, -40), Vector3(40, 3, 52)), 50, 6.0, Color("7f98b8"), 0.026]]:
		var h := VetHaze.make(_world, e[0], e[1], e[2], e[3], e[4])
		h.flow = Vector3(0.2, 0, 0.55)
		_haze.append(h)
	# The alarm: red lamps that go round, over the booth and on the office.
	for at: Vector3 in [Vector3(5.5, 3.1, -38.0), Vector3(17.6, 4.4, -19.0), Vector3(-6.6, 3.6, -39.0)]:
		var l := VetPortKit.beam(_world, at, at + Vector3(0, -0.25, 1), Color("ff2a14"), 14.0, 34, 30, false, 60)
		l.light_specular = 0.3
		_alarm.append([l, _alarm.size() * 2.1])
		VetPortKit.light(_world, at + Vector3(0, 0.1, 0.0), Color("ff2a14"), 1.6, 4.5, false, 50)
		VetKit.ball(_world, at + Vector3(0, 0.02, 0), 0.10, VetKit.lit(Color("ff3a20"), 3.0), 10)
	VetPortKit.glows(_world, [[Vector3(5.5, 3.12, -38.0), 1.6, Color("ff3018")], [Vector3(17.6, 4.42, -19.0), 1.6, Color("ff3018")], [Vector3(-6.6, 3.62, -39.0), 1.6, Color("ff3018")]])


func _ship_lamps() -> void:
	# (red by the ramp because it's down, and hardly anything further in)
	for e in [[Vector3(0.0, 2.55, -8.85), Color("ff4a22"), 0.85, 2.6], [Vector3(0.45, 2.2, -5.8), Color("ffb478"), 0.9, 4.0]]:
		VetPortKit.light(ship, e[0], e[1], e[2], e[3], false, 30)
	var out := VetPortKit.beam(ship, Vector3(0, 2.75, -8.6), Vector3(0, 0, -12.6), Color("ffb48a"), 1.15, 46, 9.0, true, 40)
	out.light_specular = 0.3
	AttackShuttle.hatch_button(ship, 0.0, 1.0)


func _floor() -> void:
	floor_at = func(p: Vector2) -> float:
		if absf(p.x) < 1.0 and p.y > -12.47 and p.y < -2.0:
			return AttackShuttle.floor_at(p.y)
		return town.floor_at(p)
	for i in town.solids.size():
		if i != town.gate_box:
			solid(town.solids[i][0], town.solids[i][1], town.solids[i][2])
	for e in town.posts:
		post(e[0], e[1])
	# Her nose either side of the ramp, her bay's walls, her hull, her wings.
	for s: float in [-1.0, 1.0]:
		solid(Vector3(s * 1.62, 0, -6.6), Vector3(1.76, 3, 7.6))
		solid(Vector3(s * 1.0, 0, -10.6), Vector3(0.12, 3, 2.6))
	solid(Vector3(0, 0, -2.4), Vector3(4.9, 3, 1.4))
	solid(Vector3(0, 0, 3.5), Vector3(13.4, 3, 10.6))
	walls.append([Vector2(0, 1), 14.6])
	walls.append([Vector2(-1, 0), 18.6])
	walls.append([Vector2(1, 0), 18.6])
	walls.append([Vector2(0, -1), 46.0])


func _marks() -> void:
	mark("start", Vector3(0.0, 0, -36.8), 0.0)
	start = "start"
	mark("mate", Vector3(-1.15, 0, -37.6), 0.0)
	mark("first", Vector3(-1.15, 0, -37.6), 0.0)
	mark("second", Vector3(1.15, 0, -37.9), 0.0)
	mark("pilot", Vector3(0.95, 0, -34.2), 12.0)
	mark("ramp_foot", Vector3(0, 0, -13.4), 0.0)
	mark("ramp_top", Vector3(0, 1.0, -8.6), 0.0)
	mark("strap", Vector3(0.38, 1.0, -7.75), 183.0)
	mark("hold2", Vector3(-0.52, 1.0, -8.95), 128.0)
	mark("seat_you", VetCockpitKit.EYE - Vector3(0, HubWalk.EYE, 0), 180.0)
	mark("eye_you", VetCockpitKit.EYE, 180.0)           # [view seat eye_you]
	mark("hold1", Vector3(0.30, VetCockpitKit.FLOOR, -6.62), 178.0)
	mark("pilot_seat", VetCockpitKit.SEAT + Vector3(-VetCockpitKit.HALF, 0, 0), 180.0)


func _people() -> void:
	var p := person("pilot", "pilot", {"flour": 0.25})
	CrewBody.on_rig(p)
	p.play_anim("gest/idle_neutral", 0.0)
	var m := person("mate", "mate", {"flour": 0.5, "pack": true, "hoses": true})
	CrewBody.on_rig(m)
	m.play_anim("gest/idle_neutral", 0.0)
	VetPortAfter.on(p, _pilot_does)
	VetPortAfter.on(m, _mate_stays)
	_blots = VetPortKit.blots(self, 2)
	# His book lies on his seat, shut.
	_book = Node3D.new()
	_book.name = "Book"
	cab.add_child(_book)
	var s := VetPortPile.new()
	s.box(Vector3(0.150, 0.026, 0.205), Vector3.ZERO, VetPortKit.paint("d8cfb8", 0.9, 0.0), Vector3.ZERO, 0.002)
	s.box(Vector3(0.158, 0.004, 0.213), Vector3(0.002, 0.0150, 0), VetPortKit.paint("3d5a4a", 0.85, 0.0), Vector3.ZERO, 0.0)
	s.box(Vector3(0.158, 0.004, 0.213), Vector3(0.002, -0.0150, 0), VetPortKit.paint("3d5a4a", 0.85, 0.0), Vector3.ZERO, 0.0)
	s.box(Vector3(0.006, 0.034, 0.213), Vector3(-0.077, 0, 0), VetPortKit.paint("324b3e", 0.85, 0.0), Vector3.ZERO, 0.0)
	s.box(Vector3(0.012, 0.002, 0.050), Vector3(0.03, -0.002, 0.112), VetPortKit.paint("a83a28", 0.8, 0.0), Vector3.ZERO, 0.0)
	s.commit(_book, VetPortKit.own(0.1), true, "Cover")
	VetKit.words(_book, "HOW TO FLY\nAND MOSTLY LAND", Vector3(0.002, 0.0176, 0), 0, 0.00036, Color("e8dcb8"), 48, 0.8).rotation_degrees = Vector3(-90, 0, 0)
	_book.transform = Transform3D(Basis(Vector3.UP, deg_to_rad(14)), BOOK_ON_SEAT)
	# What the shot leaves on him: a black star in his plate, still glowing.
	_wound = Node3D.new()
	add_child(_wound)
	_wound.visible = false
	var q := MeshInstance3D.new()
	var plane := QuadMesh.new()
	plane.size = Vector2(0.17, 0.17)
	q.mesh = plane
	q.material_override = CineKit.shader_mat("shader_type spatial; render_mode blend_mix, unshaded, cull_disabled, depth_draw_never, shadows_disabled; uniform float hot = 1.0; float h(float x) { return fract(sin(x * 91.7) * 4375.5); } void fragment() { vec2 p = UV * 2.0 - 1.0; float r = length(p); float a = atan(p.y, p.x) / TAU + 0.5; float i = floor(a * 11.0); float ray = mix(0.45, 1.0, mix(h(i), h(mod(i + 1.0, 11.0)), fract(a * 11.0))); float d = smoothstep(ray, ray * 0.25, r); float core = smoothstep(0.26, 0.05, r); ALBEDO = mix(vec3(0.012), vec3(1.0, 0.30, 0.06) * 2.6, core * hot); ALPHA = clamp(d * 0.96, 0.0, 1.0); }")
	q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_wound.add_child(q)
	_wound.set_meta("mat", q.material_override)
	for i in 4:
		var strap := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = Vector3(0.042, 0.007, 1.0)
		strap.mesh = b
		var sm := StandardMaterial3D.new()
		sm.albedo_color = Color("b08a2e")
		sm.roughness = 0.9
		strap.material_override = sm
		strap.visible = false
		cab.add_child(strap)
		_belt.append(strap)


# ================================================================ every frame

func in_seat() -> bool:
	var c := get_viewport().get_camera_3d()
	return c != null and VetCockpitKit.BOX.has_point(to_local(c.global_position))


func _lamps() -> void:
	var c := get_viewport().get_camera_3d() if is_inside_tree() else null
	if c == null:
		return
	if _look_round > 0.0 and c.global_position.distance_to(_seen_from) < 2.0:
		return
	_look_round = 0.25
	_seen_from = c.global_position
	town.lamps_near(_world.to_local(c.global_position))
	_under_roof(to_local(c.global_position))


var _roofed := false
const ROOF := AABB(Vector3(-1.1, 0.95, -10.4), Vector3(2.2, 2.2, 8.6))

## The floodlights throw no shadow from afar, so they'd shine through her hull.
## Seen from inside, what is under her roof is left out of their light.
func _under_roof(eye: Vector3) -> void:
	var on := ROOF.has_point(eye)
	if on != _roofed:
		_roofed = on
		for l: Light3D in _world.find_children("*", "Light3D", true, false):
			l.light_cull_mask = 0xFFFFD if on else 0xFFFFF
		for m: GeometryInstance3D in ship.find_children("*", "GeometryInstance3D", true, false):
			m.layers = 2 if on else 1
	for r: Node3D in [men.pilot, men.mate]:
		var under := on and r.position.z > -9.6 and r.position.y > 0.9
		if r.get_meta("under", false) != under:
			r.set_meta("under", under)
			for m: GeometryInstance3D in r.find_children("*", "GeometryInstance3D", true, false):
				m.layers = 2 if under else 1


func tick(delta: float) -> void:
	super(delta)
	_t += delta
	_look_round -= delta
	for h: VetHaze in _haze:
		h.tick(delta)
	for a in _alarm:
		(a[0] as Node3D).rotation = Vector3(deg_to_rad(-9.0), _t * 3.6 + float(a[1]), 0)
	for k: String in _run.keys():
		_run[k] += delta
		call("_go_" + k, float(_run[k]), delta)
	_steps(delta)
	_flies(delta)
	_drift(delta)
	var i := 0
	for r: Node3D in [men.pilot, men.mate]:
		var low := r.position.y < 0.05
		_blots.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(0.95, 1, 0.95) if low else Vector3.ONE * 0.001), Vector3(r.position.x, 0.012, r.position.z)))
		i += 1
	if _open >= 0.99 and _t < 0.2:
		_low.pitch_scale = 0.8


func _finish(what: String) -> void:
	_run.erase(what)
	done.emit(what)


func _tell(what: String) -> void:
	if not _told.has(what):
		_told[what] = true
		done.emit(what)


func cue(what: String, args := []) -> bool:
	if super(what, args):
		return true
	match what:
		"up":
			if _p == "":
				_do("run" if _live() != null else "turn")
		"shot":
			# (you were sat down in the second seat: that is where you look from)
			var stage := get_viewport().get_parent() as LiveStage if is_inside_tree() else null
			if stage != null and stage.view == "seat" and not in_seat():
				stage.set_view("seat", stage.locked, "eye_you")
			if _p in ["", "run", "waits", "up"]:       # (he hasn't been up the ramp yet)
				(men.pilot as Node3D).position = Vector3(0.9, 0, -13.75)
				_do("aboard")
		"ramp":
			_run["ramp"] = 0.0
			Sfx.play_at("ramp_move", ship, 0.0)
		"switches":
			_run["switches"] = 0.0
		"lift":
			_run["lift"] = 0.0
			Sfx.play("shuttle_leave", -7.0)
		"slump":
			_run["slump"] = 0.0
		_:
			return false
	return true


# ================================================================ the pilot

func _do(what: String) -> void:
	_p = what
	_pt = 0.0
	var r: TrooperRig = men.pilot
	match what:
		"run":
			var lm := _live()
			lm.go([Vector3(0.75, 0, -21.0), FOOT], null, true)
			lm.wait = 0.0
		"waits":
			_waited = 0.0
		"up":
			_live().go([Vector3(0.12, 0, -12.7), Vector3(0.05, 0, -8.6)], null, true)
		"turn":
			# (first round to the ramp, on the spot, and then up it)
			var to := Vector3(0.9, 0, -13.75) - r.position
			_round = [r.rotation.y, angle_difference(r.rotation.y, atan2(to.x, to.z)), 0.0]
			_round[2] = 0.45 + 0.55 * absf(_round[1]) / (PI / 2.0)
			r.play_anim("gest/idle_neutral", 0.45)
			for c in r.skeleton().get_children():
				if c is CrewBody:
					(c as CrewBody).turn(_round[1], _round[2])
		"aboard":
			_go_to([Vector3(0.9, 0, -13.75), Vector3(0.10, 0, -12.9), Vector3(0.05, 0, -10.75)], "walk/march", 1.42)
		"hit":
			_shoot()
			r.play_anim("rescue/hit_chest", 0.12, 0.0)
			r.clip_speed(1.0)
		"stand":
			r.play_anim("gest/idle_neutral", 0.45)
		"in":
			_go_to([Vector3(0.14, 0, -9.3), Vector3(-0.10, 0, -8.3), Vector3(-0.30, 0, -7.3), Vector3(-0.20, 0, -5.4), Vector3(0.0, 0, -3.9)], "walk/heavy", 1.18)
		"below":
			r.play_anim("gest/idle_neutral", 0.3)
		"climb":
			r.position = Vector3(-0.20, 1.75, -6.30)
			r.rotation.y = PI
			r.play_anim("walk/heavy", 0.0)
			for i in 3:
				get_tree().create_timer(0.02 + 0.33 * i).timeout.connect(func(): Sfx.play_at("step_deck_%d" % (1 + i), cab, -4.0))
		"book":
			r.play_anim("gest/idle_neutral", 0.4)
		"over":
			_climb_in()
		"belt":
			_belt_t = 0.0
		"flies":
			pass


func _go_to(points: Array, clip: String, v: float) -> void:
	_way = points
	_v = v
	_now_v = 0.0
	var r: TrooperRig = men.pilot
	r.play_anim(clip, 0.35)
	var g: Array = CrewLife.GAITS[clip.get_slice("/", 1)]
	var k := v / (float(g[0]) * r.size())
	_pace = [float(g[0]) * r.size(), k]
	_every = float(g[1]) / k / 2.0
	_foot = _every * 0.5


## One step further on his way. True when he's there.
func _walks(delta: float) -> bool:
	var r: TrooperRig = men.pilot
	if _way.is_empty():
		return true
	var to: Vector3 = _way[0]
	var d := (to - r.position) * Vector3(1, 0, 1)
	_now_v = move_toward(_now_v, _v, 2.6 * delta)
	r.clip_speed(clampf(_now_v / float(_pace[0]), 0.3, 2.0))
	var go := _now_v * delta
	while d.length() < 0.28 and _way.size() > 1:
		_way.pop_front()
		to = _way[0]
		d = (to - r.position) * Vector3(1, 0, 1)
	if d.length() <= go:
		r.position = Vector3(to.x, r.position.y, to.z)
		_way.clear()
		return true
	r.rotation.y = lerp_angle(r.rotation.y, atan2(d.x, d.z), 1.0 - exp(-6.5 * delta))
	var ahead := Vector3(sin(r.rotation.y), 0, cos(r.rotation.y)).lerp(d.normalized(), 0.6).normalized()
	r.position += ahead * go
	_foot += delta
	if _foot > _every:
		_foot = 0.0
		Sfx.play_at("step_deck_%d" % (1 + randi() % 3) if r.position.z > -12.4 else "step_ground_%d" % (1 + randi() % 3), r, -3.0)
	r.position.y = lerpf(r.position.y, _under(r), 1.0 - exp(-16.0 * delta))
	return false


## The lower of the two places his boots go to.
func _under(r: TrooperRig) -> float:
	var on := r.basis.z
	return minf(_ground(r.position - on * 0.16), _ground(r.position + on * 0.22))


func _ground(p: Vector3) -> float:
	return float(floor_at.call(Vector2(p.x, p.z)))


func _steps(delta: float) -> void:
	if _p == "":
		return
	var r: TrooperRig = men.pilot
	_pt += delta
	if _hit >= 0.0:
		_hit += delta
	_boots(r)
	match _p:
		"run", "waits", "up":
			_runs_with_you(delta)
		"turn":
			var u := clampf(_pt / float(_round[2]), 0.0, 1.0)
			r.rotation.y = float(_round[0]) + float(_round[1]) * u * u * (3.0 - 2.0 * u)
			if u >= 0.92:
				_do("aboard")
		"aboard":
			if _walks(delta):
				_do("hit")
		"hit":
			# (it throws him half a step up the ramp, or he runs on into it)
			r.position.z += _shove * delta * (1.0 - VetPortAfter.ease_(_pt, 0.05, 0.5))
			r.position.y = lerpf(r.position.y, _under(r), 1.0 - exp(-16.0 * delta))
			if _pt > 0.55:
				_tell("hit")
				_do("stand")
		"stand":
			if _pt > (1.1 if in_seat() else 3.1):
				_do("in")
		"in":
			var there := _walks(delta)
			if r.position.z > -6.2:
				_tell("past")
			if there or in_seat() and r.position.z > -8.6:
				_tell("past")
				_do("below")
		"below":
			if _pt > 0.4 and in_seat() or _pt > 14.0:
				_do("climb")
		"climb":
			var u := VetPortAfter.ease_(_pt, 0.0, 1.05)
			r.position = VetPortAfter.bow(Vector3(-0.20, 1.75, -6.30), Vector3(-0.18, 3.55, -6.32), GAP, u)
			r.clip_speed(0.9 * (1.0 - VetPortAfter.ease_(_pt, 0.7, 1.05)) + 0.1)
			if _pt > 1.05:
				_do("book")
		"book":
			if _pt > 3.0:
				_do("over")
		"over":
			_u = clampf(_pt / 1.9, 0.0, 1.0)
			if _pt > 1.95:
				_do("belt")
		"belt":
			_belt_t += delta
			if _pt > 2.0:
				_tell("shot")
				_do("flies")


const FOOT := Vector3(0.45, 0, -14.1)    # where he'd wait for you
const HIT_AT := -11.25                   # on the ramp, and he's in the light
var _waited := 0.0
var _shove := 0.34
var _glance := 1.2                       # seconds till he looks round for you

func _live() -> LiveMan:
	return stage.men.get("pilot") if stage != null else null


## He runs a few steps ahead of you, as fast as you make him: when you fall
## back he slows and looks over his shoulder. The scene player's own runner has
## him till the shot does.
func _runs_with_you(delta: float) -> void:
	var lm := _live()
	var r: TrooperRig = men.pilot
	var you := stage.you_at()
	var behind := Vector2(r.position.x, r.position.z).distance_to(you) if r.position.z > you.y else -Vector2(r.position.x, r.position.z).distance_to(you)
	lm.pace = clampf(3.0 + (3.4 - behind) * 0.55, 2.0, 4.4)
	_glance -= delta
	if _glance < 0.0:
		# (a look over his shoulder, and ahead again)
		var looks := lm.look == null
		stage.look("pilot", "you" if looks else "off")
		_glance = (1.5 if behind > 5.0 else 0.95) if looks else randf_range(1.5, 2.6)
	match _p:
		"run":
			if lm.total - lm.gone < 1.7 and behind < 7.5:
				_do("up")
			elif lm.arrived:
				lm.face(Vector3(you.x, 0, you.y))
				stage.look("pilot", "you")
				_glance = 9.0
				_do("waits")
		"waits":
			_waited += delta
			_glance = 9.0
			if _waited > 1.6 and _waited - delta <= 1.6:
				stage.aside("pilot", "Come on, sir!")
			if behind < 5.0 or _waited > 16.0:
				stage.look("pilot", "off")
				_do("up")
		"up":
			if r.position.z > HIT_AT:
				_shove = clampf(lm.speed, 0.34, 2.6)
				_do("hit")


var _round := [0.0, 0.0, 1.0]        # his turn to the ramp: from where, how far, how long
var _now_v := 0.0
var _pace := [1.0, 1.0]
var _lift := [0.0, 0.0]

## What his boots do meanwhile. The scene player took him in as a man who stands
## about: he is ours until he sits.
func _boots(r: TrooperRig) -> void:
	var stage := get_viewport().get_parent() as LiveStage if is_inside_tree() else null
	if _p in ["run", "waits", "up"]:
		return
	if stage != null and stage.men.has("pilot"):
		(stage.men["pilot"] as LiveMan).free = true
	var b: CrewBody = null
	for c in r.skeleton().get_children():
		if c is CrewBody:
			b = c
	if b == null:
		return
	b.active = _seat == null
	b.walking = _p in ["aboard", "in"] and not _way.is_empty()
	b.afloor = _p in ["climb", "over"]
	b.upright = _p in ["turn", "stand", "below"]
	b.gaze = Vector3.INF
	b.runs_on = []


## From the street, at the back of him: a crack, a line of light, sparks.
func _shoot() -> void:
	_hit = 0.0
	var r: TrooperRig = men.pilot
	var at := r.position + r.basis * (Vector3(0.20, 1.20, -0.02) * r.size())
	var way := (at - SHOOTER).normalized()
	_flash = {"t": 0.0, "at": at, "way": way, "bolt": VetKit.bolt(self, at - way * 3.4, at, Color("ff4a24"), 0.024),
		"star": VetKit.star(self, at, 1.1, Color("ffb070")), "light": VetPortKit.light(self, at + Vector3(0.12, 0.05, 0.1), Color("ff9a50"), 0.0, 4.5, false, 60)}
	_flash.star.visible = false
	_flash.size = _flash.star.scale.x
	Sfx.play_at("bolt_past_1", r, 0.0)
	Sfx.play("blaster_sniper", 1.0, 0.0, 0.9, 0.22)       # (the light is here before the sound)
	_flies(0.0)


var _flash := {}
const BOLT_SECS := 0.11
const BURN_SECS := 0.42

## The bolt, and what it does where it lands, by the same clock as he.
func _flies(delta: float) -> void:
	if _flash.is_empty():
		return
	var was: float = _flash.t
	_flash.t += delta
	var t: float = _flash.t
	var at: Vector3 = _flash.at
	var way: Vector3 = _flash.way
	(_flash.bolt as Node3D).position = way * lerpf(-52.0, 3.0, t / BOLT_SECS)
	(_flash.bolt as Node3D).visible = t < BOLT_SECS
	if was < BOLT_SECS * 0.8 and t >= BOLT_SECS * 0.8:
		_flash.star.visible = true
		VetKit.sparks(self, at, (-way + Vector3(0.5, 0.5, 0.9)).normalized(), 46, 3.2, 0.8)
		VetKit.sparks(self, at, Vector3(0.3, -0.6, 0.5), 26, 1.6, 0.9)
		Sfx.play_at("hit_armour_2", men.pilot, 3.0)
		for i in 5:
			var p := VetKit.puff(self, at + Vector3(0.02 * i, 0.03 * i, 0), 0.16 + 0.06 * i, Color(0.62, 0.64, 0.70, 0.30), i * 40.0)
			var tp := create_tween()
			tp.tween_interval(0.08 * i)
			tp.tween_property(p, "position", p.position + Vector3(0.1, 0.5 + 0.12 * i, 0.12), 1.6).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
			tp.parallel().tween_method(func(a: float): (p.material_override as ShaderMaterial).set_shader_parameter("c", Color(0.62, 0.64, 0.70, a)), 0.30, 0.0, 1.6)
			tp.tween_callback(p.queue_free)
	var k := clampf((t - BOLT_SECS * 0.8) / BURN_SECS, 0.0, 1.0)
	(_flash.star as Node3D).scale = Vector3.ONE * float(_flash.size) * maxf(0.02, 1.0 - k * k)
	(_flash.light as OmniLight3D).light_energy = 3.4 * (1.0 - k) * (1.0 - k) if _flash.star.visible else 0.0
	if k >= 1.0:
		for n in ["bolt", "star", "light"]:
			(_flash[n] as Node).queue_free()
		_flash = {}


## After his clip has run: where the shot hurts, what he does with the book,
## how he gets into his seat.
func _pilot_does(delta: float) -> void:
	var A := VetPortAfter
	var r: TrooperRig = men.pilot
	var g := r.global_transform
	var k := r.size()
	if _p in ["turn", "aboard", "hit", "stand", "in"] and r.position.z < -6.0:
		A.treads(r, _lift, func(p: Vector3) -> float: return _ground(to_local(p)), delta)
	if _hit >= 0.0:
		_wound_on(r)
	# He looks down at himself, puts his glove on it, looks at the glove.
	if _hit >= 0.0 and _seat == null:
		var jolt := A.hump(_hit - 0.08, 0.0, 0.11, 0.14, 0.8)
		VetPortAfter.turn(r, "chest", 15.0 * jolt, 16.0 * jolt)
		VetPortAfter.turn(r, "head", -10.0 * A.hump(_hit - 0.08, 0.02, 0.14, 0.2, 0.75))
		var down := A.hump(_hit, 0.9, 1.4, 3.1, 3.7)
		VetPortAfter.turn(r, "chest", 6.0 * down, 8.0 * down)
		VetPortAfter.turn(r, "head", 40.0 * down, 20.0 * A.hump(_hit, 0.9, 1.4, 2.1, 2.5) + 9.0 * down + 9.0 * sin(_hit * 7.5) * A.hump(_hit, 2.7, 2.85, 3.2, 3.4))
		_side = A.hump(_hit, 0.55, 1.05, 2.0, 2.4) + A.ease_(_hit, 3.0, 3.5) * 1.0
		var see := A.hump(_hit, 2.05, 2.45, 2.95, 3.35)
		var flank := _flank(r)
		if see > 0.0:
			flank[0] = (flank[0] as Vector3).lerp(g * (Vector3(0.10, 1.20, 0.33) * k), see)
			flank[1] = (flank[1] as Vector3).lerp(g.basis * Vector3(-0.35, 0.85, 0.2), see).normalized()
			flank[2] = (flank[2] as Vector3).lerp(g.basis * Vector3(-0.15, 0.3, -1.0), see).normalized()
		A.hand(r, "l", flank[0], flank[1], flank[2], Vector3(0.7, -0.8, -0.45), 0.3, clampf(maxf(_side, see), 0.0, 1.0))
	if _p == "climb":
		VetPortAfter.turn(r, "chest", 12.0 * A.ease_(_pt, 0.3, 1.0))
	elif _p == "book":
		_reads_no_book(r)
		_as_he_was = []
		for i in r._sk.get_bone_count():
			_as_he_was.append(r._sk.get_bone_pose_rotation(i))
	elif _p in ["over", "belt", "flies"] and _seat != null:
		_into_seat(r)


## [where, fingers, palm] of his left hand on the hole in his side.
func _flank(r: TrooperRig) -> Array:
	var x := r.bone_moved("chest")
	var k := r.size()
	return [x * (Vector3(0.125, 1.175, 0.150) * k), x.basis * Vector3(-0.86, 0.12, 0.42).normalized(), x.basis * Vector3(-0.46, 0.0, -0.89).normalized()]


func _wound_on(r: TrooperRig) -> void:
	_wound.visible = true
	var x := r.bone_moved("chest")
	var k := r.size()
	var n := Vector3(0.80, 0.02, 0.60).normalized()
	var at := Vector3(0.158, 1.175, 0.108) * k
	var side := Vector3.UP.cross(n).normalized()
	_wound.global_transform = x * Transform3D(Basis(side, n.cross(side), n), at)
	(_wound.get_meta("mat") as ShaderMaterial).set_shader_parameter("hot", exp(-_hit * 0.8))


## The book: off the seat with his left hand, onto the box between the seats.
func _reads_no_book(r: TrooperRig) -> void:
	var A := VetPortAfter
	var t := _pt
	var w := A.hump(t, 0.25, 0.95, 2.35, 2.9)
	var feet := {"l": r.bone_pos("l_foot"), "r": r.bone_pos("r_foot")}
	VetPortAfter.turn(r, "pelvis", 15.0 * w)
	VetPortAfter.turn(r, "spine", 13.0 * w, 9.0 * A.hump(t, 0.2, 0.9, 1.3, 2.0))
	VetPortAfter.turn(r, "chest", 12.0 * w + 9.0 * (1.0 - w), 9.0 * A.hump(t, 0.2, 0.9, 1.3, 2.0))
	VetPortAfter.turn(r, "head", 8.0 * w - 4.0, 12.0 * A.hump(t, 0.2, 0.9, 1.3, 2.0) - 8.0 * A.hump(t, 1.5, 2.0, 2.3, 2.7))
	for s in feet:
		r.put_foot(s, feet[s], clampf(A.hump(t, 0.0, 0.4, 2.7, 3.0), 0.0, 1.0))
	var u := A.ease_(t, 1.15, 2.15)
	var x := Transform3D(Basis(Vector3.UP, deg_to_rad(lerpf(14.0, -12.0, u))), A.bow(BOOK_ON_SEAT, Vector3(-0.24, 4.52, -7.36), BOOK_AWAY, u))
	x.basis = x.basis * Basis(Vector3.BACK, deg_to_rad(16.0 * sin(PI * u)))
	_book.transform = x
	var b := cab.global_transform * x
	A.hand(r, "l", b * Vector3(0.015, 0.024, 0.055), b.basis * Vector3(0.10, -0.1, -1.0).normalized(), b.basis * Vector3(0, -1, 0), Vector3(0.9, 0.1, -0.4), 0.45, w)
	# (his other hand holds on to the back of your seat)
	A.hand(r, "r", cab.global_transform * Vector3(0.27, 4.62, -7.18), cab.global_basis * Vector3(0.1, 0.35, -0.94), cab.global_basis * Vector3(0, -1, 0.1), Vector3(-1, -0.5, -0.25), 0.45, A.hump(t, 0.1, 0.7, 2.5, 3.0))


## His weight on the two seat backs, his legs over the box, down into his seat.
func _climb_in() -> void:
	var r: TrooperRig = men.pilot
	_from = {"at": r.global_transform, "bones": _as_he_was, "model": r._model.position}
	_seat = cab.sit("l", r)
	men["pilot"] = r
	_u = 0.0
	_into_seat(r)
	Sfx.play_at("armour_move_2", cab, -4.0)


var _as_he_was: Array = []            # how he stood before that, bone by bone


func _into_seat(r: TrooperRig) -> void:
	var A := VetPortAfter
	if _u < 1.0:
		var sk := r._sk
		var there := (r.get_parent() as Node3D).global_transform * AttackShuttle.spot(cab.of("l").ship, "Pilot").orthonormalized()
		var a: Transform3D = _from.at
		var over := cab.global_transform * Vector3(-0.13, VetCockpitKit.FLOOR + 0.40, -7.12)
		var u := A.ease_(_u, 0.0, 1.0)
		var x := a.interpolate_with(there, u)
		x.origin = A.bow(a.origin, over, there.origin, u)
		x.basis = Basis(Vector3.UP, deg_to_rad(-16.0 * sin(PI * u))) * x.basis
		r.global_transform = x
		r._model.position = (_from.model as Vector3).lerp(PilotSeat.HIPS, A.ease_(_u, 0.3, 1.0))
		var k := A.ease_(_u, 0.08, 0.92)
		var bones: Array = _from.bones
		for i in bones.size():
			sk.set_bone_pose_rotation(i, (bones[i] as Quaternion).slerp(sk.get_bone_pose_rotation(i), k))
		var hold := 1.0 - A.ease_(_u, 0.45, 0.75)
		A.hand(r, "r", cab.global_transform * Vector3(0.27, 4.62, -7.18), cab.global_basis * Vector3(0.1, 0.35, -0.94), cab.global_basis * Vector3(0, -1, 0.1), Vector3(-1, -0.5, -0.25), 0.45, hold * A.ease_(_u, 0.0, 0.2))
	else:
		r.transform = AttackShuttle.spot(cab.of("l").ship, "Pilot").orthonormalized()
	if _belt_t >= 0.0:
		_straps(r)
	# In his seat his left hand stays on his side, until he needs it.
	if _p in ["belt", "flies"] and _side > 0.0:
		var f := _flank(r)
		A.hand(r, "l", f[0], f[1], f[2], Vector3(1, -0.5, -0.45), 0.3, _side)


## Two straps from over his shoulders down to the buckle, pulled by his hands.
func _straps(r: TrooperRig) -> void:
	var A := VetPortAfter
	var t := _belt_t
	var pull := A.ease_(t, 0.55, 1.25)
	var x := r.bone_moved("chest")
	var k := r.size()
	_side = A.ease_(t, 1.55, 2.1) if _p == "belt" or _side > 0.0 and not _run.has("switches") and not _told.has("switches") else _side
	for i in 2:
		var s := 1.0 if i == 0 else -1.0
		var top := x * (Vector3(s * 0.115, 1.435, -0.02) * k)
		var front := x * (Vector3(s * 0.105, 1.30, 0.178) * k)
		var low := x * (Vector3(s * 0.035, 0.985, 0.176) * k)
		var end := top.lerp(front, minf(pull * 2.2, 1.0)) if pull < 0.45 else front.lerp(low, (pull - 0.45) / 0.55)
		var on := t > 0.5
		_strap(_belt[i * 2], top, front if pull > 0.45 else end, r.global_basis.z, on)
		_strap(_belt[i * 2 + 1], front, end, r.global_basis.z, on and pull > 0.47)
		var w := A.hump(t, 0.0, 0.5, 1.35, 1.8)
		if w > 0.0:
			# (not up behind his shoulder: his arm doesn't fold that far)
			var grip := (x * (Vector3(s * 0.150, 1.325, 0.215) * k)).lerp(low + r.global_basis.z * 0.02, A.ease_(t, 0.6, 1.25))
			A.hand(r, "l" if i == 0 else "r", grip, (r.global_basis * Vector3(-s * 0.5, 0.75, -0.3)).normalized(), (r.global_basis * Vector3(-s * 0.2, 0.0, -1.0)).normalized(), Vector3(s * 0.8, -1.0, -0.1), 0.6, w)
	if t > 1.3 and not _told.has("click"):
		_told["click"] = true
		Sfx.play_at("module_fit", cab, -5.0)


func _strap(m: MeshInstance3D, a: Vector3, b: Vector3, out: Vector3, on: bool) -> void:
	var d := b - a
	m.visible = on and d.length() > 0.01
	if not m.visible:
		return
	var z := d.normalized()
	var y := (out - z * z.dot(out)).normalized()
	m.global_transform = Transform3D(Basis(y.cross(z), y, z * d.length()), (a + b) / 2.0)


# ================================================================ the man behind you

var _mate_w := 0.0

## Whoever walks him to his hold can't know that there are two decks: in the
## cockpit he stands on hers, one hand on the back of your seat.
func _mate_stays(delta: float) -> void:
	var r: TrooperRig = men.mate
	var h: Vector3 = (marks["hold1"] as Transform3D).origin
	var flat := Vector2(r.position.x - h.x, r.position.z - h.z).length()
	if flat < 0.35 and in_seat() and absf(r.position.y - h.y) > 0.02:
		r.position.y = h.y
	_mate_w = move_toward(_mate_w, 0.0 if flat > 0.12 or r.position.y < 3.0 else 1.0, delta / 1.5)
	if _mate_w <= 0.0:
		return
	var g := cab.global_basis
	var w := smoothstep(0.0, 1.0, _mate_w)
	VetPortAfter.turn(r, "spine", 7.0 * w)
	VetPortAfter.turn(r, "chest", 8.0 * w)
	VetPortAfter.turn(r, "head", -10.0 * w)
	VetPortAfter.hand_there(r, "l", cab.global_transform * Vector3(0.24, 4.60, -7.19), g * Vector3(0.0, 0.35, -0.94), g * Vector3(0, -1, 0.1), Vector3(1, -0.6, -0.25), 0.45, w)


# ================================================================ her

func _go_ramp(t: float, _delta: float) -> void:
	_open = 1.0 - VetPortAfter.ease_(t, 0.1, RAMP_SECS - 0.4)
	AttackShuttle.hatch(ship, _open)
	_low.volume_db = lerpf(-17.0, -21.0, 1.0 - _open)
	if t > RAMP_SECS - 0.45 and not _told.has("thud"):
		_told["thud"] = true
		Sfx.play_at("ramp_thud_1", ship, 0.0)
	if t > RAMP_SECS:
		_finish("ramp")


func _go_switches(t: float, _delta: float) -> void:
	var A := VetPortAfter
	var his := cab.of("l")
	if _seat == null:
		if t > SWITCH_SECS:
			_told["switches"] = true
			_finish("switches")
		return
	# The five over his head, then the board before him; his left goes from his side to the throttle.
	his.tap("r", ["Over1", "Over2", "Over4"], t - 0.1, 0.42)
	his.tap("r", ["Dash2", "Dash3", "Dash5"], t - 2.75, 0.42)
	_side = 1.0 - A.ease_(t, 2.2, 3.0)
	his.to_throttle(A.ease_(t, 2.6, 3.5))
	for i in 3:
		var mine := cab.of("r")
		mine.key(["Over1", "Over2", "Over4"][i], 1.0 if t > 0.65 + 0.42 * i else 0.0)
	_power = lerpf(0.4, 1.0, A.ease_(t, 0.8, 3.2))
	cab.power(_power)
	cab.throttle(0.25 * A.ease_(t, 3.6, SWITCH_SECS))
	_low.volume_db = lerpf(-21.0, -10.0, A.ease_(t, 1.0, SWITCH_SECS))
	_low.pitch_scale = lerpf(0.8, 1.05, A.ease_(t, 1.0, SWITCH_SECS))
	if t > 0.9 and not _told.has("start"):
		_told["start"] = true
		Sfx.play("shuttle_start", -7.0)
	(men.pilot as TrooperRig).head_nod = -14.0 * A.hump(t, 0.1, 0.5, 1.6, 2.2) + 16.0 * A.hump(t, 2.6, 3.0, 4.2, 4.9)
	if t > SWITCH_SECS:
		_told["switches"] = true
		_finish("switches")


func _go_lift(t: float, _delta: float) -> void:
	var A := VetPortAfter
	AttackShuttle.legs(ship, 1.0 - A.ease_(t, 1.6, 3.4))
	AttackShuttle.wings(ship, 1.0 - A.ease_(t, 2.4, 5.4))
	cab.throttle(0.25 + 0.6 * A.ease_(t, 0.2, 3.0))
	_low.volume_db = lerpf(-10.0, -7.0, A.ease_(t, 0.0, 2.0))
	_low.pitch_scale = lerpf(1.05, 1.25, A.ease_(t, 0.0, 6.0))
	(men.pilot as TrooperRig).head_turn = 9.0 * A.hump(t, 1.8, 2.8, 4.4, 5.4) - 18.0 * A.hump(t, 5.4, 6.4, 8.4, 9.6)
	if t > LIFT_SECS:
		_finish("lift")


func _go_slump(t: float, _delta: float) -> void:
	var A := VetPortAfter
	if _seat != null:
		var r: TrooperRig = men.pilot
		var off := A.ease_(t, 0.15, 1.5)
		var inv := cab.of("l").ship.global_transform.affine_inverse()
		if not _from.has("grips"):
			_from["grips"] = {"l": inv * _seat._where(_seat.grips.l), "r": inv * _seat._where(_seat.grips.r)}
		for s: String in ["l", "r"]:
			var a: Transform3D = _from.grips[s]
			var o := 1.0 if s == "l" else -1.0
			var lap := (inv * r.global_transform * Transform3D(Basis(Vector3.RIGHT, deg_to_rad(70)), Vector3(o * 0.17, 0.60, 0.22))).orthonormalized()
			var late := A.ease_(t, 0.15 if s == "r" else 0.55, 1.35 if s == "r" else 1.75)
			var x := a.orthonormalized().interpolate_with(lap, late)
			x.origin += Vector3(-0.0, 0.05, 0.05) * sin(PI * late)
			_seat.hold(s, x)
			_seat.loosen[s] = 0.75 * late
		r.head_nod = 44.0 * A.ease_(t, 0.5, 2.1)
		r.head_tilt = 12.0 * A.ease_(t, 0.8, 2.4)
		_seat.sway = Vector2(-7.0, 17.0) * A.ease_(t, 0.6, 2.7)
		cab.stick(-0.75 * off, -0.6 * off)
	if t > 1.6 and not _told.has("warn"):
		_told["warn"] = true
		var p := Sfx.loop("alarm_low", self, -9.0)
		if p != null:
			_sounds.append(p)
	if t > SLUMP_SECS and not _told.has("slump"):
		_told["slump"] = true
		done.emit("slump")


## Where she is and how she lies, and the world the other way round. It goes on
## after the cues have ended: she is in the air.
func _drift(delta: float) -> void:
	if not _run.has("lift") and not _told.has("up"):
		return
	_told["up"] = true
	var A := VetPortAfter
	_air_time += delta
	var t := _air_time
	var s := float(_run.get("slump", 0.0))
	var tip := A.ease_(s, 0.5, 5.4)
	# Up and a little back with her nose down, so that the whole port lies under
	# the glass; then round to the right, over the roofs. And when nobody holds
	# her: her nose goes down again, back to where she came from.
	fly.yaw = deg_to_rad(-64.0) * A.ease_(t, 5.6, 11.0) + deg_to_rad(82.0) * tip
	var ahead := Vector3(-sin(fly.yaw), 0, -cos(fly.yaw))
	var v := -4.4 * A.hump(t, 1.6, 3.2, 5.0, 6.6) + 2.2 * A.ease_(t, 7.5, 12.0) * (1.0 + 2.4 * tip)
	fly.pos += ahead * v * delta + Vector3(0, (2.0 * A.ease_(t, 0.3, 1.6) + 6.0 * A.ease_(t, 1.6, 3.6)) * (1.0 - 0.94 * A.ease_(t, 7.5, 11.5)) - 9.5 * tip * A.ease_(s, 1.0, 7.0), 0) * delta
	fly.roll = deg_to_rad(-9.0) * A.hump(t, 5.4, 7.0, 8.8, 11.2) + deg_to_rad(36.0) * tip + deg_to_rad(0.8) * sin(t * 1.3) * A.ease_(t, 0.2, 1.0)
	fly.pitch = deg_to_rad(3.0) * A.hump(t, 0.4, 1.2, 1.6, 2.6) - deg_to_rad(25.0) * A.hump(t, 1.8, 3.6, 5.4, 7.6) - deg_to_rad(3.0) * A.ease_(t, 7.0, 9.0) - deg_to_rad(31.0) * tip
	if not _run.has("slump"):
		cab.stick(-0.55 * A.hump(t, 5.2, 6.4, 8.6, 10.6), 0.35 * A.hump(t, 0.2, 0.8, 1.4, 2.0) - 0.4 * A.hump(t, 1.8, 2.6, 4.2, 5.6))
	var rot := Basis(Vector3.UP, fly.yaw) * Basis(Vector3.RIGHT, fly.pitch) * Basis(Vector3.BACK, fly.roll)
	# (she turns round her middle, which is where you sit, not under her)
	var mid := Vector3(0, 4.0, -5.0)
	var x := Transform3D(rot, mid + (fly.pos as Vector3)) * Transform3D(Basis.IDENTITY, -mid)
	_world.transform = x.affine_inverse()


var _air_time := 0.0
