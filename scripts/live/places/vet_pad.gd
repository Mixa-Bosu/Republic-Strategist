extends VetPlace
## The same pad, later: floodlights, the barrier up and nobody at it, an alarm
## going, the shuttle warm with her ramp down. Then inside her, and up. (Scene
## 18, and the end of 17.)
##
##   [place vet_pad night]
##   [do up]          the pilot runs for her with you, a few steps ahead, and looks round for you; at the foot of the
##                    ramp he waits if you're far behind. On the ramp there's one shot out of the city (done "hit"). He
##                    stands a moment, looks down at himself, and goes on in (done "past"): a hand on the wall, through
##                    the door beside the benches, up the stair to her flight deck, slowly. He holds on to the seats there
##                    till you have come, moves the book off his, climbs in, belts up (done "shot")
##   [do shut]        your man runs to the button by the ramp and hits it; as it comes up a second shot comes in through
##                    the gap and hits her wall inside: he ducks, the plate it struck hangs by a corner (done, 6 to 8 s).
##                    From then on he comes after you, wherever you go
##   [do sit]         once the pilot sits and you stand behind the seats: round your seat and down into it, in one
##                    movement (done; [view seat eye_you] goes on from there). Your man takes hold1 behind you
##   [do ramp]        it shuts by itself (done, 3 s)
##   [do switches]    his hands go over them, one after the other; her engines rise (done, 5.6 s)
##   [do lift]        she lifts, the port drops away under the glass (done, 10 s)
##   [do slump]       his hands come off the stick, his head goes down, she tips (done, 3.4 s)
##
## You walk all the way (marks ramp_top, stairs, deck): VetShuttleWay is the
## stair between her bay and her flight deck. `seat_you` is the second seat.
##
## She never moves herself: what she does, the world outside does the other way
## round (_world), so you can sit on a mark. Her cockpit is VetCockpitKit's.

const RAMP_SECS := 2.9
const SLOW_RAMP := 3.6                 # with a man at the button and a shot on its way
const SWITCH_SECS := 5.6
const LIFT_SECS := 10.0
const SLUMP_SECS := 3.4
const AMBIENT := 0.82
const SHOOTER := Vector3(13.0, 24.0, -92.0)
const GAP := Vector3(0.03, VetCockpitKit.FLOOR, -6.88)       # where he stands behind the seats
const BOOK_ON_SEAT := Vector3(-0.355, 4.078, -7.372)        # stood in the corner of it, leaning on its back
const GRIP := Vector3(0.285, 4.668, -7.205)        # the top of your seat's back, where a hand holds on
const ELBOW_BACK := Vector3(-0.22, -0.2, -1.0)     # ... and his elbow behind him, not out over that seat
const BOOK_AWAY := Vector3(0.02, 4.185, -7.50)
const BUTTON := Vector3(0.765, 2.33, -8.93)
const LEANS := Vector2(-0.33, -7.28)       # where he stops, his hand on the wall
## Where the second shot can hit her inside: [where, which way that wall faces, where it comes in through the gap].
const HITS := [[Vector3(0.728, 2.30, -7.06), Vector3(-1, 0, 0), Vector3(-0.52, 2.78, -9.60)], [Vector3(-0.728, 2.30, -7.06), Vector3(1, 0, 0), Vector3(0.52, 2.78, -9.60)]]

signal ticked(delta: float)

var town: VetPortTown
var cab: VetCockpitKit
var ship: Node3D
var way: VetShuttleWay
var crew := {}                       # "pilot", "mate" -> VetFieldsMan: who walks them in here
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
var _belt: MultiMeshInstance3D
var _buckle: MeshInstance3D
var _belt_t := -1.0
var _power := 0.4
var _high := false                   # you're on her flight deck, or nearly
var _low_boxes: Array = []
var _high_boxes: Array = []
var _door_to := 0.0                  # the door in the bay, and the one behind the seats: where they're going
var _deck_to := 0.0
var _plates: Array = []              # what the second shot can knock off her walls: [the plate, its hole, its scorch]
var _swing := {}                     # ... and the one it did
var _comes := false                  # your man follows you up
var _sits := {}                      # you, on your way into your seat
var _sat := false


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
	_low_roofs()
	_sky = VetPortKit.sky(_world, Vector3(-0.35, 0, -1).normalized(), 0.12)
	VetPortKit.motes(self, 300)
	VetPortKit.traffic(_world, [[Vector3(-160, 42, -70), Vector3(170, 50, -84), 3], [Vector3(60, 64, 120), Vector3(38, 58, -300), 3]])
	_weather()
	VetPortKit.airy(self, env, _sky, [Vector3(0.024, 0.070, 0.185), Vector3(0.010, 0.030, 0.095), Vector3(0.003, 0.0085, 0.030)])
	_keeps_paint()
	_roofs_out()
	_lies_mist()
	cab = VetCockpitKit.make(self)
	ship = cab.hull()
	AttackShuttle.legs(ship, 1.0)
	AttackShuttle.wings(ship, 1.0)
	AttackShuttle.hatch(ship, 1.0)
	way = VetShuttleWay.make(ship, cab)
	cab.way = way
	_ship_lamps()
	_covers()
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


# ================================================================ the port goes, she stays

## The windows, the dirt and the puddles of the port are painted on by where they
## are in the world, and its air by which way you look. Here the world moves and
## she doesn't, so everything out there has a paint of its own that knows how far
## it has gone (`still`): else the lit windows would slide up the towers as she
## lifts. From above, the feet of the towers stand in the mist (what is under it
## gets the mist's own, _lies_mist; `mist_top`: how high it reaches up a wall).
var _paints: Array[ShaderMaterial] = []

func _keeps_paint() -> void:
	var own := {}
	var at := RegEx.create_from_string("\\b(wp|p|wpos) = \\(MODEL_MATRIX \\* vec4\\(VERTEX, 1\\.0\\)\\)\\.xyz")
	for n: GeometryInstance3D in _world.find_children("*", "GeometryInstance3D", true, false):
		if n.material_override != null:
			n.material_override = _kept(n.material_override, own, at)
		elif n is MeshInstance3D and n.mesh != null:
			for i in n.mesh.get_surface_count():
				var m: Material = n.get_active_material(i)
				var o := _kept(m, own, at)
				if o != m:
					n.set_surface_override_material(i, o)
		elif n is MultiMeshInstance3D and n.multimesh != null and n.multimesh.mesh != null and n.multimesh.mesh.get_surface_count() == 1:
			var m: Material = n.multimesh.mesh.surface_get_material(0)
			var o := _kept(m, own, at)
			if o != m:
				n.material_override = o


## The mist itself, over the streets all round the port: thicker the higher you are.
const MIST := "shader_type spatial; render_mode blend_mix, unshaded, depth_draw_never, shadows_disabled;" + VetPortKit.AIR + "
uniform sampler2D noise : filter_linear_mipmap, repeat_enable; uniform mat4 still = mat4(1.0);
varying vec3 off; varying vec2 p;
void vertex() { p = VERTEX.xz; off = mat3(still) * ((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz - CAMERA_POSITION_WORLD); }
void fragment() {
	vec2 q = max(abs(p - vec2(0.0, -40.0)) - vec2(22.0, 66.0), 0.0);
	float n = texture(noise, p * 0.0031 + TIME * 0.0012).r * 0.6 + texture(noise, p * 0.0103 - TIME * 0.002).r * 0.4;
	float thin = smoothstep(0.40, 0.66, n);
	// (the lamps of the streets under it shine through, where it's thin most of all)
	vec2 g = (abs(fract((p + vec2(3.0, 11.0)) / vec2(47.0, 39.0)) - 0.5)) * vec2(47.0, 39.0);
	vec2 k = (fract(p.yx / 13.0) - 0.5) * 13.0; vec2 run = sin(p.yx * 0.045 + TIME * vec2(0.5, -0.4) + floor((p + vec2(3.0, 11.0)) / vec2(47.0, 39.0)) * 2.4);
	float on = exp(-g.x * g.x / 26.0) * (0.45 + 0.55 * exp(-k.x * k.x / 7.0)) + exp(-g.y * g.y / 26.0) * (0.45 + 0.55 * exp(-k.y * k.y / 7.0));
	on += 0.5 * (exp(-g.x * g.x / 9.0) * smoothstep(0.7, 1.0, run.x) + exp(-g.y * g.y / 9.0) * smoothstep(0.7, 1.0, run.y));
	vec3 lamps = vec3(1.0, 0.56, 0.26) * on * (0.030 + 0.085 * thin) * exp(-length(off) * 0.009);
	// (as the sky and the towers get it)
	ALBEDO = vec3(0.0); FOG = vec4(air(normalize(off)) * (1.0 - 0.42 * thin) + lamps, 1.0);
	ALPHA = smoothstep(5.5, 19.0, (still * vec4(CAMERA_POSITION_WORLD, 1.0)).y) * smoothstep(1.0, 13.0, length(q)) * (1.0 - exp(-length(off) * 0.035)) * 0.98;
}"

func _lies_mist() -> void:
	var m := MeshInstance3D.new()
	var flat := PlaneMesh.new()
	flat.size = Vector2.ONE * 3400.0
	m.mesh = flat
	m.position.y = 1.6
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var paint := CineKit.shader_mat(MIST)
	paint.render_priority = -20
	for k in ["low", "mid", "high", "glow", "west", "noise"]:
		paint.set_shader_parameter(k, _sky.get_shader_parameter(k))
	m.material_override = paint
	_paints.append(paint)
	_world.add_child(m)


## Low houses where no tower stands (VetPortTown.CROSSING): from above there
## would be nothing but mist on both sides of the port.
var _roofs: Array[MeshInstance3D] = []

func _low_roofs() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 418
	var keep := VetPortTown.clear().filter(func(k: Rect2) -> bool: return k.size.x < 60.0)
	var heaps := {}
	for ix in range(-13, 14):
		for iz in range(-11, 6):
			var p := Vector2(ix * 11.5, iz * 11.5 - 14.0) + Vector2(rng.randf_range(-2.6, 2.6), rng.randf_range(-2.6, 2.6))
			var r := rng.randf_range(3.8, 6.4)
			var h := rng.randf_range(6.0, 12.5)
			var sides := 5 + rng.randi() % 3
			if keep.any(func(k: Rect2) -> bool: return k.grow(r * 1.16 + 3.0).has_point(p)):
				continue
			var key := Vector2i(floori(p.x / 75.0), floori(p.y / 75.0))
			if not heaps.has(key):
				heaps[key] = VetPortPile.new()
			(heaps[key] as VetPortPile).tower(rng, Vector3(p.x, 0, p.y), r, h, sides, 0.04)
	for key in heaps:
		_roofs.append((heaps[key] as VetPortPile).commit(_world, VetPortKit.city_mat(1.0), false, "Roofs"))


## They are lower than the towers' feet are deep in it: their roofs stand out of it.
func _roofs_out() -> void:
	var paint := _roofs[0].material_override.duplicate() as ShaderMaterial
	paint.set_shader_parameter("mist_top", 13.0)
	_paints.append(paint)
	for r in _roofs:
		r.material_override = paint


func _kept(m: Material, own: Dictionary, at: RegEx) -> Material:
	if not m is ShaderMaterial or m.shader == null:
		return m
	if own.has(m):
		return own[m]
	own[m] = m
	var code: String = m.shader.code
	var to := at.sub(code, "$1 = (still * MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz", true) \
		.replace("off = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz - CAMERA_POSITION_WORLD", "off = mat3(still) * ((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz - CAMERA_POSITION_WORLD)")
	if to == code:
		return m
	to = to.replace("mat3(MODEL_MATRIX) * NORMAL", "mat3(still) * mat3(MODEL_MATRIX) * NORMAL") \
		.replace("wp - CAMERA_POSITION_WORLD", "wp - (still * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz") \
		.replace("CAMERA_POSITION_WORLD - p", "(still * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz - p") \
		.replace("VIEW_MATRIX * vec4(N, 0.0)", "VIEW_MATRIX * vec4(transpose(mat3(still)) * N, 0.0)") \
		.replace("1.0 - exp(-length(off) * thick)", "max(1.0 - exp(-length(off) * thick), step(1.6, p.y) * (1.0 - smoothstep(1.0, mist_top, p.y)) * smoothstep(1.0, 13.0, length(max(abs(p.xz - vec2(0.0, -40.0)) - vec2(22.0, 66.0), 0.0))) * (1.0 - exp(-length(off) * 0.035)) * smoothstep(5.5, 19.0, (still * vec4(CAMERA_POSITION_WORLD, 1.0)).y))")
	var i := to.find("void vertex()")
	var o := m.duplicate() as ShaderMaterial
	o.shader = CineKit.shader(to.insert(i, "uniform mat4 still = mat4(1.0); uniform float mist_top = 34.0;\n"))
	o.set_shader_parameter("still", Transform3D.IDENTITY)
	own[m] = o
	_paints.append(o)
	return o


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
	# (red by the ramp because it's down, and hardly anything further in; up
	# under the ceiling, or whoever walks in has a lamp in his helmet)
	for e in [[Vector3(0.0, 2.95, -9.12), Color("ff4a22"), 0.95, 2.9], [Vector3(0.45, 2.2, -5.8), Color("ffb478"), 0.9, 4.0]]:
		_bay_lamp = VetPortKit.light(ship, e[0], e[1], e[2], e[3], false, 30)
	var out := VetPortKit.beam(ship, Vector3(0, 3.0, -8.75), Vector3(0, 0, -12.6), Color("ffb48a"), 1.15, 46, 9.0, true, 40)
	out.light_specular = 0.3
	AttackShuttle.hatch_button(ship, 0.0, 1.0)


func _floor() -> void:
	floor_at = func(p: Vector2) -> float: return _floor_for(p, _high)
	for i in town.solids.size():
		if i != town.gate_box:
			solid(town.solids[i][0], town.solids[i][1], town.solids[i][2])
	for e in town.posts:
		post(e[0], e[1])
	# Her nose either side of the ramp, her bay's walls (with the door to the stair in the left one), her hull, her wings.
	solid(Vector3(1.62, 0, -6.6), Vector3(1.76, 3, 7.6))
	solid(Vector3(-1.62, 0, -8.54), Vector3(1.76, 3, 3.72))
	for s: float in [-1.0, 1.0]:
		solid(Vector3(s * 1.0, 0, -10.6), Vector3(0.12, 3, 2.6))
	solid(Vector3(0, 0, -2.4), Vector3(4.9, 3, 1.4))
	solid(Vector3(0, 0, 3.5), Vector3(13.4, 3, 10.6))
	walls.append([Vector2(0, 1), 14.6])
	walls.append([Vector2(-1, 0), 18.6])
	walls.append([Vector2(1, 0), 18.6])
	walls.append([Vector2(0, -1), 46.0])
	for high: bool in [false, true]:
		var was := boxes.size()
		for e in VetShuttleWay.solids(high):
			solid(e[0], e[1])
		if high:
			_high_boxes = boxes.slice(was)
			boxes.resize(was)
		else:
			_low_boxes = boxes.duplicate()
			boxes.resize(was)
	boxes.append_array(_low_boxes.slice(boxes.size()))


## How high it is there, for somebody down in the bay or upstairs already.
func _floor_for(p: Vector2, high: bool) -> float:
	if high or p.x < -0.74 and p.x > -2.0 and p.y > -6.7 and p.y < -2.6:
		return way.floor_at(p, high)
	if absf(p.x) < 1.0 and p.y > -12.47 and p.y < -2.0:
		return AttackShuttle.floor_at(p.y)
	return town.floor_at(p)


## The same for his boots: the steps of the stair one by one.
func _treads(p: Vector2, r: Node3D) -> float:
	var high := r.position.y > 2.3
	return way.steps_at(p, high) if VetShuttleWay.in_lane(p) else _floor_for(p, high)


## The stair takes you from one floor to the other, and each has its own walls.
func _upstairs() -> void:
	if stage == null or stage.you == null:
		return
	var y := stage.you.pos.y
	# (early on the way up: from the third step on everything ahead of you is up there)
	var high := y > (1.36 if _high else 1.6) and stage.view != "seat"
	if high != _high and stage.view in ["free", "eyes"]:
		_high = high
		boxes.clear()
		boxes.append_array(_high_boxes if high else _low_boxes)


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
	mark("stair_door", Vector3(-1.0, 1.0, -6.27), 0.0)
	mark("aisle", Vector3(-0.06, 1.0, -4.75), 180.0)      # (from here you see him at the button, the ramp and the wall that is hit)
	mark("hold2", Vector3(-0.52, 1.0, -8.95), 128.0)
	mark("seat_you", VetCockpitKit.EYE - Vector3(0, HubWalk.EYE, 0), 180.0)
	mark("eye_you", VetCockpitKit.EYE, 180.0)           # [view seat eye_you]
	mark("hold1", Vector3(0.30, VetCockpitKit.FLOOR, -6.62), 178.0)
	mark("button", Vector3(0.235, 1.0, -8.80), 90.0)
	mark("stairs", Vector3(-1.50, VetCockpitKit.FLOOR, -3.1), 0.0)
	# (over to her right: nearness is asked in plan, and from the stair this must still be far)
	mark("deck", Vector3(0.62, VetCockpitKit.FLOOR, -6.42), 180.0)
	mark("pilot_seat", VetCockpitKit.SEAT + Vector3(-VetCockpitKit.HALF, 0, 0), 180.0)


func _people() -> void:
	var p := person("pilot", "pilot", {"flour": 0.25, "bare": true})
	p.play_anim("gest/idle_neutral", 0.0)
	var m := person("mate", "mate", {"flour": 0.5, "pack": true, "hoses": true})
	m.play_anim("gest/idle_neutral", 0.0)
	for e in [["pilot", p, "sore", 0.98], ["mate", m, "march", 1.25]]:
		var man: TrooperRig = e[1]
		var c := VetFieldsMan.new(man, func(q: Vector2) -> float: return _floor_for(q, man.position.y > 2.3))
		c.gait = e[2]
		c.pace = e[3]
		c.careful = true
		crew[e[0]] = c
	# (you, once you sit: your legs, and your hands in your lap)
	cab.sit_you()
	cab.your_lap()
	cab.yours.rig.visible = false
	(crew.pilot as VetFieldsMan).over = _bent_over
	VetPortAfter.on(p, _pilot_does)
	VetPortAfter.on(m, _mate_stays)
	_blots = VetPortKit.blots(self, 2)
	# His book stands on his seat, shut.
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
	_book.transform = Transform3D(Basis(Vector3.RIGHT, deg_to_rad(-78.0)), BOOK_ON_SEAT)
	# What the shot leaves on him: a black star in his plate, still glowing.
	_wound = Node3D.new()
	add_child(_wound)
	_wound.visible = false
	var q := MeshInstance3D.new()
	q.mesh = _wrapped()
	q.material_override = CineKit.shader_mat("shader_type spatial; render_mode blend_mix, unshaded, cull_disabled, depth_draw_never, shadows_disabled; uniform float hot = 1.0; float h(float x) { return fract(sin(x * 91.7) * 4375.5); } void fragment() { vec2 p = UV * 2.0 - 1.0; float r = length(p); float a = atan(p.y, p.x) / TAU + 0.5; float i = floor(a * 11.0); float ray = mix(0.45, 1.0, mix(h(i), h(mod(i + 1.0, 11.0)), fract(a * 11.0))); float d = smoothstep(ray, ray * 0.25, r); float core = smoothstep(0.26, 0.05, r); ALBEDO = mix(vec3(0.012), vec3(1.0, 0.30, 0.06) * 2.6, core * hot); ALPHA = clamp(d * 0.96, 0.0, 1.0); }")
	q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_wound.add_child(q)
	_wound.set_meta("mat", q.material_override)
	var b := BoxMesh.new()
	b.size = Vector3(0.042, 0.007, 1.0)
	b.material = CineKit.shader_mat(WEBBING, {"col": Color("b08a2e"), "weave": load("res://assets/models/poncho_weave.png")})
	_belt = MultiMeshInstance3D.new()
	_belt.multimesh = MultiMesh.new()
	_belt.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	_belt.multimesh.mesh = b
	_belt.multimesh.instance_count = 2 * (STRAP.size() - 1)
	_belt.custom_aabb = AABB(Vector3(-1.2, 3.4, -8.6), Vector3(1.2, 1.7, 1.7))
	_belt.visible = false
	cab.add_child(_belt)
	_buckle = VetKit.box(cab, Vector3(0.096, 0.046, 0.014), Vector3.ZERO, VetKit.worn(Color("5a5e60"), 0.3, 0.5, 0.45, 0.6, 0.0))
	_buckle.visible = false
	for n: GeometryInstance3D in [_belt, _buckle]:
		n.layers = 2 | ShuttleCockpit.CABIN | ShuttleCockpit.SPILLED      # (under her roof, as he is)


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
	var on := ROOF.has_point(eye) or way.has(eye) or way.visible
	if on != _roofed:
		_roofed = on
		for l: Light3D in _world.find_children("*", "Light3D", true, false):
			l.light_cull_mask = 0xFFFFD if on else 0xFFFFF
		for m: GeometryInstance3D in ship.find_children("*", "GeometryInstance3D", true, false):
			m.layers = m.layers & ~3 | (2 if on else 1)
	for r: Node3D in [men.pilot, men.mate, cab.yours.rig]:
		var under := on and r.position.z > -9.6 and r.position.y > 0.9
		if r.get_meta("under", false) != under:
			r.set_meta("under", under)
			for m: GeometryInstance3D in r.find_children("*", "GeometryInstance3D", true, false):
				m.layers = m.layers & ~3 | (2 if under else 1)


func tick(delta: float) -> void:
	super(delta)
	_t += delta
	_upstairs()
	for id: String in crew:
		if _led.has(id):
			_ours(id)
			(crew[id] as VetFieldsMan).tick(delta)
	for e in [[_door_to, way.is_open(), way.door, 1.0], [_deck_to, way.deck_is_open(), way.deck_door, 1.2]]:
		if absf(float(e[0]) - float(e[1])) > 0.0001:
			(e[2] as Callable).call(move_toward(e[1], e[0], delta / float(e[3])))
	_hangs(delta)
	_glide(delta)
	ticked.emit(delta)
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
			if _p in ["", "run", "waits", "up"]:       # (he hasn't been up the ramp yet)
				(men.pilot as Node3D).position = Vector3(0.9, 0, -13.75)
				_do("aboard")
		"ramp":
			_ramp_secs = RAMP_SECS
			_run["ramp"] = 0.0
			Sfx.play_at("ramp_move", ship, 0.0)
		"shut":
			_shut()
		"sit":
			_sit()
		"doors":                       # (to look at the stair without anybody in it: ztest/place.tscn)
			_door_to = 1.0
			_deck_to = 1.0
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
			var m := _lead("pilot")
			m.speed = 0.0
			m.go([Vector2(0.12, -9.4), Vector2(-0.10, -8.3), LEANS], 0.20)
		"leans":
			var m := _lead("pilot")
			m.bow(14.0, 0.8)
			m.hand("r", func() -> Array: return [Vector3(-0.738, 2.36, -6.98), Vector3(0, 0.88, 0.47), Vector3(-1, 0, 0), Vector3(-0.5, -0.8, -0.35), 0.12], 0.5, Vector3(0.05, 0.05, 0))
			_door_to = 1.0
			Sfx.play_at("door_open", way, -6.0)
		"goes":
			var m := _lead("pilot")
			m.let_go("r", 0.6)
			m.bow(0.0, 0.8)
			m.go(VetShuttleWay.WAY.slice(2, 10) + [Vector2(-0.02, -5.6), Vector2(GAP.x, GAP.z)], PI)
		"holds":
			var m := _lead("pilot")
			m.hand("r", func() -> Array: return [cab.global_transform * GRIP, Vector3(0.1, 0.17, -0.98), Vector3(0, -0.985, -0.17), Vector3(-1, -0.5, -0.25), 0.5], 0.7)
			m.bow(12.0, 0.8)
		"book":
			# (his right hand stays where it holds on till he sits: _reads_no_book, _into_seat)
			_led.erase("pilot")
			(crew.pilot as VetFieldsMan).bow(0.0, 0.7)
			if r.anim != "gest/idle_neutral":
				r.play_anim("gest/idle_neutral", 0.5)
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
			if _pt > 3.1:
				_do("in")
		"in":
			if r.position.z > -8.9:
				_tell("past")
			if not (crew.pilot as VetFieldsMan).busy():
				_do("leans")
		"leans":
			if _pt > 1.7:
				_do("goes")
		"goes":
			_his_way(r)
			if not (crew.pilot as VetFieldsMan).busy():
				_do("holds")
		"holds":
			# (he gets his breath back till you've come up, and see him sit down)
			var near := stage != null and _high      # (as your head comes up the stair)
			if _pt > 0.6 and near or _pt > 26.0:
				_do("book")
		"book":
			if _pt > 3.0:
				_do("over")
		"over":
			_u = clampf(_pt / CLIMB_SECS, 0.0, 1.0)
			if _pt > CLIMB_SECS + 0.05:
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
	if _led.has("pilot"):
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
	b.walking = _p == "aboard" and not _way.is_empty()
	b.afloor = _p == "over"
	b.upright = _p in ["turn", "stand", "book"]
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
	if _p in ["turn", "aboard", "hit", "stand"] and r.position.z < -6.0:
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
	if _p == "book":
		_reads_no_book(r)
		_as_he_was = []
		for i in r._sk.get_bone_count():
			_as_he_was.append(r._sk.get_bone_pose_rotation(i))
		var in_ := cab.global_transform.affine_inverse()
		_stood = {"hips": in_ * r.bone_pos("pelvis"), "l": in_ * r.bone_pos("l_foot"), "r": in_ * r.bone_pos("r_foot")}
	elif _p in ["over", "belt", "flies"] and _seat != null:
		_into_seat(r)


## Bent over the hole in his side, and his head goes down when he stops. (Before
## his hands get their places: on the rail, on the wall, on the back of your seat.)
func _bent_over(_delta: float) -> void:
	if not _p in ["in", "leans", "goes", "holds", "book"]:
		return
	var A := VetPortAfter
	var r: TrooperRig = men.pilot
	var stops := A.ease_(_pt, 0.0, 0.6) if _p in ["leans", "holds"] else 1.0 - A.ease_(_pt, 0.0, 0.8) if _p == "goes" else 1.0 if _p == "book" else 0.0
	var from := A.ease_(_pt, 0.0, 1.2) if _p == "in" else 1.0 - A.ease_(_pt, 0.0, 0.6) if _p == "book" else 1.0
	VetPortAfter.turn(r, "spine", 5.0 * from, 0.0, (-4.0 + 9.0 * stops * (1.0 if _p == "leans" else 0.3)) * from)
	VetPortAfter.turn(r, "chest", (8.0 + 6.0 * stops) * from, 5.0 * from, -5.0 * from)
	VetPortAfter.turn(r, "head", (6.0 + 20.0 * stops) * from + 2.0 * sin(_t * 1.9), 0.0, 3.0 * from)


## [where, fingers, palm] of his left hand on the hole in his side.
func _flank(r: TrooperRig) -> Array:
	var x := r.bone_moved("chest")
	var k := r.size()
	return [x * (Vector3(0.125, 1.175, 0.150) * k), x.basis * Vector3(-0.86, 0.12, 0.42).normalized(), x.basis * Vector3(-0.46, 0.0, -0.89).normalized()]


func _wound_on(r: TrooperRig) -> void:
	_wound.visible = true
	_wound.global_transform = r.bone_moved("chest") * Transform3D(Basis.from_scale(Vector3.ONE * r.size()), Vector3.ZERO)
	(_wound.get_meta("mat") as ShaderMaterial).set_shader_parameter("hot", exp(-_hit * 0.8))


## A patch 17 cm each way that goes round his left side as his plates do: how
## far they are from the middle of him, every seven degrees from 36 on.
func _wrapped() -> ArrayMesh:
	var far: Array[float] = [0.188, 0.186, 0.184, 0.184, 0.180, 0.172, 0.160, 0.146, 0.132]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in far.size() - 1:
		for c: Vector2i in [Vector2i(0, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(0, 0), Vector2i(1, 1), Vector2i(1, 0)]:
			var a := deg_to_rad(36.0 + 7.0 * (i + c.x))
			st.set_uv(Vector2((i + c.x) / (far.size() - 1.0), 1.0 - c.y))
			st.add_vertex(Vector3(sin(a) * far[i + c.x], 1.09 + 0.17 * c.y, 0.03 + cos(a) * far[i + c.x]))
	return st.commit()


## The book: out of the corner of the seat with his left hand, over the seat's
## shoulder, and onto the box between the two. He stays bent to climb in after it.
func _reads_no_book(r: TrooperRig) -> void:
	var A := VetPortAfter
	var t := _pt
	var w := A.hump(t, 0.25, 0.95, 2.35, 2.9)
	var low := maxf(w, 0.62 * A.ease_(t, 0.25, 0.95))
	var feet := {"l": r.bone_pos("l_foot"), "r": r.bone_pos("r_foot")}
	# (out of the way he held himself till now: _bent_over)
	var now := A.ease_(t, 0.0, 0.6)
	VetPortAfter.turn(r, "pelvis", 20.0 * low + 8.0 * w, 0.0, -6.0 * w)
	# (with the shoulder he reaches with ahead, that's how he fits between the two)
	VetPortAfter.turn(r, "spine", 16.0 * low + 5.0 * w, -17.0 * w, -4.0 * w)
	VetPortAfter.turn(r, "chest", 15.0 * low + 5.0 * w + 9.0 * (1.0 - low) * now, -17.0 * w)
	VetPortAfter.turn(r, "head", 8.0 * w - 4.0 * now, 22.0 * w + 12.0 * A.hump(t, 0.2, 0.9, 1.3, 2.0))
	for s in feet:
		r.put_foot(s, feet[s], A.ease_(t, 0.0, 0.4))
	var u := A.ease_(t, 1.15, 2.15)
	var lay := Basis(Vector3.RIGHT, deg_to_rad(-78.0)).get_rotation_quaternion().slerp(Quaternion(Vector3.UP, deg_to_rad(-12.0)), A.ease_(u, 0.15, 0.95))
	var x := Transform3D(Basis(lay), A.bow(BOOK_ON_SEAT, Vector3(-0.22, 4.60, -7.50), BOOK_AWAY, u))
	_book.transform = x
	var b := cab.global_transform * x
	# (in before him, straight ahead between the two seats and only then back to it, and
	# out again over the box: that way his elbow is clear of both)
	var out := cab.global_transform * Vector3(-0.04, 4.40, -7.40).lerp(Vector3(-0.10, 4.42, -7.80), A.ease_(t, 0.2, 0.8))
	var at := (b * Vector3(0.015, 0.024, 0.055)).lerp(out, 1.0 - A.ease_(t, 0.70, 1.15))
	at = at.lerp(cab.global_transform * Vector3(0.08, 4.36, -7.60), A.ease_(t, 2.08, 2.40)).lerp(cab.global_transform * Vector3(-0.10, 4.60, -7.10), A.ease_(t, 2.45, 2.95))
	var held := A.hump(t, 0.75, 1.15, 2.15, 2.6)
	var fingers := (cab.global_basis * Vector3(0.05, -0.35, -0.95)).lerp(b.basis * Vector3(0.10 + 0.9 * A.ease_(t, 1.2, 1.9), -0.1, -1.0), held).normalized()
	var palm := (cab.global_basis * (Vector3(0.35, -0.9, 0.2) if t < 1.6 else Vector3(0.4, -0.6, -0.6))).lerp(b.basis * Vector3(0, -1, 0), held).normalized()
	var elbow: Vector3 = r.global_basis.orthonormalized().inverse() * (cab.global_basis * _between(REACH, t))
	A.hand(r, "l", at, fingers, palm, elbow, 0.45, A.hump(t, 0.0, 0.4, 2.55, 3.0))
	# (his other hand goes from the back of your seat onto the box, for as long as he's down there)
	var props := A.hump(t, 0.15, 0.85, 2.4, 3.0)
	var on := A.bow(GRIP, Vector3(0.16, 4.62, -7.36), Vector3(0.125, 4.158, -7.36), props)
	A.hand(r, "r", cab.global_transform * on, cab.global_basis * Vector3(0.1, 0.17, -0.98).lerp(Vector3(0.45, 0.0, -0.9), props).normalized(), cab.global_basis * Vector3(0, -0.985, -0.17), Vector3(-1, -0.5, -0.25).lerp(ELBOW_BACK, A.ease_(t, 0.0, 0.3)), 0.5 - 0.4 * props, 1.0)


## Which way his left elbow goes meanwhile, and when (her own directions, as in CLIMB): behind him first, then
## through the gap, over his seat with the book, and back the same way.
const REACH := [[0.0, null, Vector3(-0.5, -0.8, 0.5)], [0.25, null, Vector3(-0.1, -1, 0.4)], [0.45, null, Vector3(-0.3, -1, 0.2)], [0.65, null, Vector3(-0.6, -0.8, -0.1)], [0.9, null, Vector3(-0.8, 0, -0.6)],
	[1.2, null, Vector3(-0.5, 0.4, -1)], [1.7, null, Vector3(-0.7, 0.6, -1)], [1.95, null, Vector3(-1, -0.2, -0.8)], [2.1, null, Vector3(-0.9, -0.5, -0.5)], [2.25, null, Vector3(-0.4, -1, -0.5)],
	[2.4, null, Vector3(-0.1, -1, 0)], [2.6, null, Vector3(0, -1, 0.4)], [2.8, null, Vector3(-0.2, -0.8, 1)], [3.0, null, Vector3(-0.8, -0.4, 1)]]


## A high step onto his seat, one hand on the back of yours, his other leg over
## the box after it, and down.
func _climb_in() -> void:
	var r: TrooperRig = men.pilot
	_from = {"at": r.global_transform, "bones": _as_he_was, "model": r._model.position}
	_seat = cab.sit("l", r)
	men["pilot"] = r
	_u = 0.0
	_into_seat(r)
	Sfx.play_at("armour_move_2", cab, -4.0)


const CLIMB_SECS := 2.9
## Where he goes meanwhile (her own metres), and when: [how far on (0 to 1),
## where, and a third thing]. First from where it is, after the last to where his
## seat has it. "hips", and how much further he bends (degrees); his ankles "l"
## and "r", and which way the knee goes; his right palm "hand", and his elbow.
## His left hand stays on his side: only that "elbow", out and over his seat.
## Both his legs go between the box and his own seat: there is room for a leg.
const CLIMB := {
	"hips": [[0.0, null, 0.0], [0.26, Vector3(-0.02, 4.33, -6.963), 0.0], [0.40, Vector3(-0.008, 4.457, -7.278), 8.8], [0.52, Vector3(-0.013, 4.475, -7.388), 21.0], [0.64, Vector3(-0.258, 4.304, -7.462), 12.9], [0.76, Vector3(-0.466, 4.163, -7.466), 2.3]],
	"l": [[0.0, null, Vector3(0, 0, -1)], [0.03, null, Vector3(-0.39, -0.89, -1)], [0.10, Vector3(-0.215, 3.656, -7.111), Vector3(-0.19, 0.16, -1)], [0.18, Vector3(-0.2, 3.95, -7.377), Vector3(-0.23, 0.91, -1)], [0.28, Vector3(-0.36, 4.095, -7.62), Vector3(-0.17, 0.41, -1)], [0.56, Vector3(-0.36, 4.095, -7.62), Vector3(-0.5, 0.58, -1)], [0.65, Vector3(-0.245, 4.037, -7.845), Vector3(-0.64, 1, -0.89)], [0.74, Vector3(-0.239, 3.817, -7.948), Vector3(0.22, 0.35, -1)], [0.82, Vector3(-0.52, 3.7, -8.05), Vector3(0.57, 0.13, -1)]],
	"r": [[0.0, null, Vector3(0, 0, -1)], [0.30, null, Vector3(0.16, 1, -0.69)], [0.38, Vector3(-0.043, 3.734, -6.807), Vector3(-0.1, 0.98, -1)], [0.46, Vector3(-0.148, 4.025, -6.902), Vector3(-0.91, -0.4, -1)], [0.54, Vector3(-0.179, 4.249, -7.245), Vector3(-0.03, 0, -1)], [0.62, Vector3(-0.229, 4.108, -7.539), Vector3(0, 0.49, -1)], [0.71, Vector3(-0.199, 3.957, -7.838), Vector3(0.01, 1, -0.49)], [0.82, Vector3(-0.25, 3.85, -7.98), Vector3(0.08, 1, -0.16)]],
	"hand": [[0.0, null, Vector3(0.22, -0.2, 1.0)], [0.10, null, Vector3(0.3, -0.6, 0.75)], [0.16, null, Vector3(0.7, -1, 0.5)], [0.27, Vector3(-0.072, 4.47, -7.208), Vector3(0.6, -1, -0.3)], [0.38, Vector3(-0.18, 4.67, -7.662), Vector3(1.34, -2.82, 1.33)], [0.49, Vector3(-0.117, 4.729, -7.886), Vector3(1.42, -1.93, 0.32)], [0.62, Vector3(-0.163, 4.578, -7.942), Vector3(1.62, -1.23, -0.49)], [0.76, Vector3(-0.24, 4.4, -7.925), Vector3(0.9, 0.77, 2.59)]],
	"elbow": [[0.0, null, Vector3(-0.7, -0.4, 0.83)], [0.07, null, Vector3(-1, 0.02, 0.45)], [0.14, null, Vector3(-1, 0.3, 0.3)], [0.26, null, Vector3(-1, 0.66, 0.21)], [0.33, null, Vector3(-1, 1, 0.35)], [0.375, null, Vector3(-1, 0.9, 0.25)], [0.45, null, Vector3(-1, 0.4, -0.2)], [0.57, null, Vector3(-1, 0.33, -0.1)], [0.70, null, Vector3(-1, 0, 0.08)], [0.85, null, Vector3(-1, -0.5, 0.45)]],
}
var _as_he_was: Array = []            # how he stood before that, bone by bone
var _stood := {}                      # ... and where his hips and ankles were


## Smoothly through the places in `keys`, each at its own time.
static func _through(keys: Array, first: Vector3, u: float) -> Vector3:
	var at := func(i: int) -> Vector3: return first if keys[i][1] == null else keys[i][1]
	var n := keys.size()
	if u >= float(keys[n - 1][0]):
		return at.call(n - 1)
	var i := 0
	while u >= float(keys[i + 1][0]):
		i += 1
	var a: Vector3 = at.call(i)
	var b: Vector3 = at.call(i + 1)
	var secs := float(keys[i + 1][0]) - float(keys[i][0])
	var slope := func(k: int) -> Vector3:
		if k <= 0 or k >= n - 1 or at.call(k) == at.call(k - 1) or at.call(k) == at.call(k + 1):
			return Vector3.ZERO
		return (at.call(k + 1) - at.call(k - 1)) / (float(keys[k + 1][0]) - float(keys[k - 1][0]))
	return _hermite(a, b, slope.call(i) * secs, slope.call(i + 1) * secs, (u - float(keys[i][0])) / secs)


## The third thing in those keys, from one to the next.
static func _between(keys: Array, u: float) -> Variant:
	var i := 0
	while i < keys.size() - 2 and u >= float(keys[i + 1][0]):
		i += 1
	return lerp(keys[i][2], keys[i + 1][2], clampf((u - float(keys[i][0])) / (float(keys[i + 1][0]) - float(keys[i][0])), 0.0, 1.0))


static func _hermite(a: Vector3, b: Vector3, va: Vector3, vb: Vector3, u: float) -> Vector3:
	var u2 := u * u
	var u3 := u2 * u
	return a * (2.0 * u3 - 3.0 * u2 + 1.0) + va * (u3 - 2.0 * u2 + u) + b * (3.0 * u2 - 2.0 * u3) + vb * (u3 - u2)


func _into_seat(r: TrooperRig) -> void:
	var A := VetPortAfter
	# (he talks with his head only: his hands are busy)
	if r.flow != null and not r.flow._laid.is_empty() and not r.flow.head_only():
		r.flow.cut()
	if _u < 1.0:
		var sk := r._sk
		var there := (r.get_parent() as Node3D).global_transform * AttackShuttle.spot(cab.of("l").ship, "Pilot").orthonormalized()
		var a: Transform3D = _from.at
		var x := a.interpolate_with(there, A.ease_(_u, 0.0, 1.0))
		x.basis = Basis(Vector3.UP, deg_to_rad(-16.0 * sin(PI * _u))) * x.basis
		r.global_transform = x
		r._model.position = (_from.model as Vector3).lerp(PilotSeat.HIPS, A.ease_(_u, 0.3, 1.0))
		var k := A.ease_(_u, 0.12, 0.95)
		var bones: Array = _from.bones
		for i in bones.size():
			sk.set_bone_pose_rotation(i, (bones[i] as Quaternion).slerp(sk.get_bone_pose_rotation(i), k))
		var bent := A.hump(_u, 0.0, 0.3, 0.55, 0.85)
		var more: float = _between(CLIMB.hips, _u)
		VetPortAfter.turn(r, "spine", 23.0 * bent + 0.55 * more)
		VetPortAfter.turn(r, "chest", 20.0 * bent + 0.45 * more)
		VetPortAfter.turn(r, "head", -18.0 * bent - 0.45 * more)
		# His hips and his boots by the way they go.
		var g := cab.global_transform
		var own := 1.0 - A.ease_(_u, 0.74, 0.97)
		r.global_position += (g * _through(CLIMB.hips, _stood.hips, _u) - r.bone_pos("pelvis")) * own
		for s: String in ["l", "r"]:
			r.put_foot(s, g * _through(CLIMB[s], _stood[s], _u), 1.0 - A.ease_(_u, 0.78 if s == "l" else 0.79, 0.98), null, g.basis * _between(CLIMB[s], _u))
		# (his hand comes off your seat, down through the gap ahead of him, and holds on over the instruments)
		var ahead := A.ease_(_u, 0.14, 0.30)
		A.hand(r, "r", g * _through(CLIMB.hand, GRIP, _u), g.basis * Vector3(0.1, 0.17, -0.98).lerp(Vector3(-0.15, -0.1, -0.98), ahead).normalized(), g.basis * Vector3(0, -0.985, -0.17).lerp(Vector3(-1, 0.1, 0), A.hump(_u, 0.13, 0.20, 0.27, 0.40)).normalized(), r.global_basis.orthonormalized().inverse() * (g.basis * _between(CLIMB.hand, _u)), 0.5 - 0.3 * ahead, 1.0 - A.ease_(_u, 0.66, 0.80))
		if _side > 0.0:
			var f := _flank(r)
			A.hand(r, "l", f[0], f[1], f[2], r.global_basis.orthonormalized().inverse() * (g.basis * _between(CLIMB.elbow, _u)), 0.3, _side * (1.0 - A.ease_(_u, 0.75, 1.0)))
	else:
		r.transform = AttackShuttle.spot(cab.of("l").ship, "Pilot").orthonormalized()
	if _belt_t >= 0.0:
		_straps(r)
	# In his seat his left hand stays on his side, until he needs it.
	if _p in ["belt", "flies"] and _side > 0.0:
		var f := _flank(r)
		A.hand(r, "l", f[0], f[1], f[2], Vector3(1, -0.5, -0.45), 0.3, _side)


## Woven strap: threads, a seam along both edges, a little worn.
const WEBBING := "shader_type spatial;
uniform vec4 col : source_color; uniform sampler2D weave : repeat_enable, filter_linear_mipmap_anisotropic;
varying vec2 m;
void vertex() { m = vec2(VERTEX.x, VERTEX.z * length(MODEL_MATRIX[2].xyz)); }
void fragment() {
	vec4 w = texture(weave, m / 0.036); float x = abs(m.x);
	float seam = smoothstep(0.0012, 0.0004, abs(x - 0.0165)) * step(0.35, fract(m.y / 0.0055));
	float worn = texture(weave, m / 0.31).a;
	ALBEDO = col.rgb * mix(0.55, 1.3, w.a) * mix(0.8, 1.15, worn) * (1.0 - 0.35 * smoothstep(0.0170, 0.0205, x)) * (1.0 - 0.45 * seam);
	NORMAL_MAP = w.rgb; NORMAL_MAP_DEPTH = 0.8; ROUGHNESS = 0.92; SPECULAR = 0.25;
}"

## Where a strap lies on his plates, from behind his shoulder down to his belt.
## The last three go with his hips, the others with his chest. x is outwards.
const STRAP: Array[Vector3] = [Vector3(0.100, 1.440, -0.075), Vector3(0.100, 1.503, -0.010), Vector3(0.100, 1.504, 0.040), Vector3(0.100, 1.474, 0.096), Vector3(0.100, 1.424, 0.143), Vector3(0.098, 1.385, 0.166), Vector3(0.096, 1.338, 0.194), Vector3(0.092, 1.275, 0.201), Vector3(0.084, 1.205, 0.206), Vector3(0.072, 1.135, 0.207), Vector3(0.058, 1.070, 0.207), Vector3(0.046, 1.010, 0.203), Vector3(0.036, 0.965, 0.207)]


## Two straps from over his shoulders down to the buckle, pulled by his hands.
func _straps(r: TrooperRig) -> void:
	var A := VetPortAfter
	var t := _belt_t
	var x := r.bone_moved("chest")
	var hips := r.bone_moved("pelvis")
	var k := r.size()
	var last := STRAP.size() - 1
	_side = A.ease_(t, 1.55, 2.1) if _p == "belt" or _side > 0.0 and not _run.has("switches") and not _told.has("switches") else _side
	# How far down it is: out from behind him into his hand, and then with the hand.
	var tip := 6.2 * A.ease_(t, 0.25, 0.5) + (last - 6.2) * A.ease_(t, 0.6, 1.25)
	_belt.visible = tip > 0.01
	# (it shuts between his hands)
	_buckle.visible = t > 1.2
	_buckle.global_transform = hips * Transform3D(Basis.from_scale(Vector3.ONE * k), Vector3(0, 0.970, 0.211) * k)
	var here := _belt.global_transform.affine_inverse()
	for i in 2:
		var s := 1.0 if i == 0 else -1.0
		var line: Array[Vector3] = []
		for j in STRAP.size():
			line.append((hips if j > last - 3 else x) * (STRAP[j] * Vector3(s, 1, 1) * k))
		for j in last:
			var out := x.basis * (Vector3(0, 0.95, 0.3) if j < 3 else Vector3(s * 0.55, 0.3 if j == 3 else 0.0, 0.83))
			_belt.multimesh.set_instance_transform(i * last + j, here * _strap(line[j], line[j].lerp(line[j + 1], clampf(tip - j, 0.0, 1.0)), out))
		var w := A.hump(t, 0.0, 0.5, 1.35, 1.8)
		if w > 0.0:
			# (not up behind his shoulder: his arm doesn't fold that far)
			var grip := (x * (Vector3(s * 0.150, 1.325, 0.215) * k)).lerp(line[last] + r.global_basis.z * 0.02, A.ease_(t, 0.6, 1.25))
			A.hand(r, "l" if i == 0 else "r", grip, (r.global_basis * Vector3(-s * 0.5, 0.75, -0.3)).normalized(), (r.global_basis * Vector3(-s * 0.2, 0.0, -1.0)).normalized(), Vector3(s * 0.8, -1.0, -0.1), 0.6, w)
	if t > 1.3 and not _told.has("click"):
		_told["click"] = true
		Sfx.play_at("module_fit", cab, -5.0)


## A piece of strap from a to b, its flat side to `out`; nothing if there's no length.
func _strap(a: Vector3, b: Vector3, out: Vector3) -> Transform3D:
	var d := b - a
	if d.length() < 0.0005:
		return Transform3D(Basis.from_scale(Vector3.ONE * 0.00001), a)
	var z := d.normalized()
	var y := (out - z * z.dot(out)).normalized()
	return Transform3D(Basis(y.cross(z), y, z * (d.length() + 0.004)), (a + b) / 2.0)


# ================================================================ the man behind you

var _mate_w := 0.0

## In the cockpit he stands on her deck, one hand on the back of your seat.
func _mate_stays(delta: float) -> void:
	var r: TrooperRig = men.mate
	var h: Vector3 = (marks["hold1"] as Transform3D).origin
	var flat := Vector2(r.position.x - h.x, r.position.z - h.z).length()
	if flat < 0.35 and in_seat() and not _led.has("mate") and absf(r.position.y - h.y) > 0.02:
		r.position.y = h.y
	_mate_w = move_toward(_mate_w, 0.0 if flat > 0.12 or r.position.y < 3.0 else 1.0, delta / 1.5)
	if _mate_w <= 0.0:
		return
	var g := cab.global_basis
	var w := smoothstep(0.0, 1.0, _mate_w)
	VetPortAfter.turn(r, "spine", 7.0 * w)
	VetPortAfter.turn(r, "chest", 8.0 * w)
	VetPortAfter.turn(r, "head", -10.0 * w)
	VetPortAfter.hand_there(r, "l", cab.global_transform * GRIP, g * Vector3(0.0, 0.17, -0.985), g * Vector3(0, -0.985, -0.17), Vector3(1, -0.6, -0.25), 0.5, w)


# ================================================================ her

func _go_ramp(t: float, _delta: float) -> void:
	_open = 1.0 - VetPortAfter.ease_(t, 0.1, _ramp_secs - 0.4)
	AttackShuttle.hatch(ship, _open)
	_low.volume_db = lerpf(-17.0, -21.0, 1.0 - _open)
	if t > _ramp_secs - 0.45 and not _told.has("thud"):
		_told["thud"] = true
		way.hatch_shut = true
		Sfx.play_at("ramp_thud_1", ship, 0.0)
	if t > _ramp_secs:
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
			# (his elbow comes in to his side: there is a console beside him)
			_seat.elbows[s] = lerpf(0.55, 0.0, late)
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
	# (and she slows before the next tower, however long the mate's words stay up)
	var goes := 1.0 - A.ease_(s, 6.0, 8.8)
	# Up and a little back with her nose down, so that the whole port lies under
	# the glass; then round to the right, over the roofs. And when nobody holds
	# her: her nose goes down again, back to where she came from.
	fly.yaw = deg_to_rad(-64.0) * A.ease_(t, 5.6, 11.0) + deg_to_rad(82.0) * tip
	var ahead := Vector3(-sin(fly.yaw), 0, -cos(fly.yaw))
	var v := -4.4 * A.hump(t, 1.6, 3.2, 5.0, 6.6) + 2.2 * A.ease_(t, 7.5, 12.0) * (1.0 + 2.4 * tip)
	fly.pos += ahead * v * goes * delta + Vector3(0, (2.0 * A.ease_(t, 0.3, 1.6) + 6.0 * A.ease_(t, 1.6, 3.6)) * (1.0 - 0.94 * A.ease_(t, 7.5, 11.5)) - 9.5 * tip * goes * A.ease_(s, 1.0, 7.0), 0) * delta
	fly.roll = deg_to_rad(-9.0) * A.hump(t, 5.4, 7.0, 8.8, 11.2) + deg_to_rad(36.0) * tip + deg_to_rad(0.8) * sin(t * 1.3) * A.ease_(t, 0.2, 1.0)
	fly.pitch = deg_to_rad(3.0) * A.hump(t, 0.4, 1.2, 1.6, 2.6) - deg_to_rad(25.0) * A.hump(t, 1.8, 3.6, 5.4, 7.6) - deg_to_rad(3.0) * A.ease_(t, 7.0, 9.0) - deg_to_rad(31.0) * tip
	if not _run.has("slump"):
		cab.stick(-0.55 * A.hump(t, 5.2, 6.4, 8.6, 10.6), 0.35 * A.hump(t, 0.2, 0.8, 1.4, 2.0) - 0.4 * A.hump(t, 1.8, 2.6, 4.2, 5.6))
	var rot := Basis(Vector3.UP, fly.yaw) * Basis(Vector3.RIGHT, fly.pitch) * Basis(Vector3.BACK, fly.roll)
	# (she turns round her middle, which is where you sit, not under her)
	var mid := Vector3(0, 4.0, -5.0)
	var x := Transform3D(rot, mid + (fly.pos as Vector3)) * Transform3D(Basis.IDENTITY, -mid)
	_world.transform = x.affine_inverse()
	var still := global_transform * x * global_transform.affine_inverse()
	for m in _paints:
		m.set_shader_parameter("still", still)


var _air_time := 0.0


# ================================================================ the way in: the hatch shut by hand, the shot that
# comes in through it, and the walk up to the cockpit

var _led := {}                       # who of them his VetFieldsMan moves now
var _ramp_secs := RAMP_SECS

func _secs(t: float) -> void:
	while t > 0.0:
		t -= await ticked


## From now on he is moved from here, from where and as he stands.
func _lead(id: String) -> VetFieldsMan:
	var m: VetFieldsMan = crew[id]
	if not _led.has(id):
		_led[id] = true
		var r := m.rig
		var old: CrewBody = null
		for c in r.skeleton().get_children():
			if c is CrewBody:
				old = c
		var goes_on := false
		if stage != null and stage.men.has(id):
			var lm: LiveMan = stage.men[id]
			goes_on = not lm.free and old != null
			lm.free = true
			lm.boss = null
			m.speed = lm.speed
		# (if the scene player had him till now, his boots and his back go on as they were)
		m.body = old if goes_on else CrewBody.on_rig(r, old)
		m.body.runs_on = []
		m.body.lands = 0.0
		m.body.still = false
		m.body.afloor = false
		m.body.gaze = Vector3.INF
		m.body.upright = true
		m.body.loose = true
		m.body.after = m._after
		m.own()
		m.yaw = r.rotation.y
		m._last = r.transform
		m.body.floor_at = func(p: Vector2) -> float: return _treads(p, r)
		m.body.climbs = 0.9
	return m


## The scene player leaves him alone, and he's in your way only on the floor
## you're on.
func _ours(id: String) -> void:
	if stage == null or not stage.men.has(id):
		return
	var lm: LiveMan = stage.men[id]
	lm.free = true
	lm.boss = stage.me if absf(lm.rig.position.y - stage.you.pos.y) > 1.3 else null


## What he does with his right hand on the stair, and the doors that open before him.
func _his_way(r: TrooperRig) -> void:
	var m: VetFieldsMan = crew.pilot
	var on := VetShuttleWay.in_lane(Vector2(r.position.x, r.position.z)) and r.position.z < VetShuttleWay.HEAD - 0.25
	if on and not _told.has("rail"):
		_told["rail"] = true
		m.pace = 0.80
		m.hand("r", _rail.bind(r), 0.55)
	elif not on and _told.has("rail") and not _told.has("railed"):
		_told["railed"] = true
		m.pace = 0.98
		m.let_go("r", 0.6)
	if r.position.y > 3.2 and r.position.z < -4.3 and r.position.x > -0.5:
		if _deck_to < 1.0:
			_deck_to = 1.0
			Sfx.play_at("door_open", cab, -6.0)
	_ducks(m, r)


## The rail beside him, a little ahead: his fist slides up it.
func _rail(r: TrooperRig) -> Array:
	var z := clampf(r.position.z + 0.20, VetShuttleWay.FOOT - 0.08, VetShuttleWay.HEAD)
	var y := remap(z, VetShuttleWay.FOOT - 0.10, VetShuttleWay.HEAD - 0.02, 1.98, 4.34)
	return [Vector3(-1.815, y + 0.022, z), Vector3(-0.15, 0.66, 0.74), Vector3(-0.35, -0.70, 0.60), Vector3(-0.75, -0.5, -0.4), 0.75]


## The door behind the seats is lower than a man in a helmet.
func _ducks(m: VetFieldsMan, r: TrooperRig) -> void:
	var under := r.position.y > 3.2 and absf(r.position.z + 5.75) < 0.62 and absf(r.position.x) < 0.5
	if under != m.has_meta("ducks"):
		if under:
			m.set_meta("ducks", true)
		else:
			m.remove_meta("ducks")
		m.bow(20.0 if under else 0.0, 0.45)
		m.turn_bone("head", Vector3(12.0 if under else 0.0, 0, 0), 0.4)


## Your man at the button, and the shot that comes in as the ramp goes up.
func _shut() -> void:
	var r: TrooperRig = men.mate
	var at: Transform3D = marks.button
	if stage != null:
		var lm: LiveMan = stage.men.mate
		var foot := Vector3(at.origin.x * 0.4, 0, -12.3)
		lm.boss = null
		# (you go in ahead of him: he starts when he won't run into your back)
		var t := 0.0
		while t < 2.5 and stage.you.pos.z > r.position.z and stage.you.pos.z < at.origin.z + 0.9 - 0.45 * (at.origin.z - r.position.z):
			t += await ticked
		lm.go([foot, at.origin] if r.position.z < -13.0 else [at.origin], PI / 2.0, true)
		t = 0.0
		while t < 7.0 and not lm.arrived:
			t += await ticked
	var m := _lead("mate")
	if r.position.distance_to(at.origin) > 0.12:
		m.pace = 1.8
		m.go([Vector2(at.origin.x, at.origin.z)], PI / 2.0)
		while m.busy():
			await ticked
	m.pace = 1.25
	m.play("gest/idle_neutral", 0.3)
	# Up with his left hand, on it with the flat of it, all his shoulder behind it.
	m.look(BUTTON)
	m.turn_bone("chest", Vector3(-3, -12, 0), 0.22)
	m.hand("l", func() -> Array: return [Vector3(0.56, 2.46, -8.90), Vector3(0.45, 0.85, 0.1), Vector3(0.9, -0.3, 0), Vector3(0.7, -0.5, -0.4), 0.15], 0.30)
	await _secs(0.30)
	m.turn_bone("chest", Vector3(6, 16, 0), 0.13)
	m.hand("l", func() -> Array: return [BUTTON + Vector3(-0.012, 0, 0), Vector3(0.25, 0.95, 0.05), Vector3(1, 0, 0), Vector3(0.6, -0.7, -0.3), 0.10], 0.13)
	await _secs(0.13)
	Sfx.play_at("hit_metal_1", men.mate, -8.0, 0.0, 1.3)
	Sfx.play_at("switches_2", men.mate, 0.0)
	AttackShuttle.hatch_button(ship, 1.0, 1.0)
	await _secs(0.14)
	_ramp_secs = SLOW_RAMP
	_run["ramp"] = 0.0
	Sfx.play_at("ramp_move", ship, 0.0)
	AttackShuttle.hatch_button(ship, 0.0, 1.0)
	m.let_go("l", 0.45)
	m.turn_bone("chest", Vector3.ZERO, 0.5)
	# He looks out over it as it comes up.
	m.look(Vector3(-0.3, 2.4, -14.0))
	m.turn_bone("spine", Vector3(0, 10, 0), 0.5)
	await _secs(1.15)
	_second_shot()
	await _secs(0.07)
	# Down, his arm over his head, away from the gap.
	m.look(Vector3.INF)
	m.play("loco/idle_crouching", 0.36)
	m.bow(26.0, 0.30)
	m.turn_bone("spine", Vector3(0, -8, 0), 0.30)
	m.turn_bone("head", Vector3(18, -10, 0), 0.22)
	m.hand("l", _over_head.bind(r), 0.40)
	_shies(m, Vector2(0.13, -8.67), deg_to_rad(66.0), 0.38)
	await _secs(1.05)
	m.let_go("l", 0.8)
	m.bow(6.0, 0.6)
	m.turn_bone("head", Vector3.ZERO, 0.5)
	m.look(_hit_at)
	await _secs(0.45)
	m.play("gest/idle_neutral", 0.55)
	m.turn_bone("spine", Vector3.ZERO, 0.6)
	m.bow(0.0, 0.6)
	while _run.has("ramp"):
		await ticked
	await _secs(0.35)
	AttackShuttle.hatch_button(ship, 0.0, 0.35)
	m.look(Vector3.INF)
	_comes = true
	done.emit("shut")
	_follows()


## Half a step back from the gap as he goes down, and round a little: the arms
## the ramp hangs on swing in just where his knee would be.
func _shies(m: VetFieldsMan, to: Vector2, yaw: float, secs: float) -> void:
	var r := m.rig
	var from := Vector2(r.position.x, r.position.z)
	var was := m.yaw
	var t := 0.0
	while t < secs:
		t += await ticked
		var u := smoothstep(0.0, 1.0, t / secs)
		var p := from.lerp(to, u)
		r.position = Vector3(p.x, r.position.y, p.y)
		m.yaw = lerp_angle(was, yaw, u)
		r.rotation.y = m.yaw


func _over_head(r: TrooperRig) -> Array:
	var h := r.bone_moved("head")
	var g := r.global_basis.orthonormalized()
	var top := r.bone_pos("head") + Vector3(0, 0.23, 0) + g.z * 0.03 + g.x * 0.05
	return [top if h.is_finite() else r.position, (-g.x * 0.8 + g.z * 0.3 + Vector3(0, 0.15, 0)).normalized(), Vector3(0, -1, 0), Vector3(0.8, 0.0, 0.8), 0.2]


## He stays a few steps behind you and stops when you stop.
func _follows() -> void:
	var m: VetFieldsMan = crew.mate
	var r: TrooperRig = men.mate
	var W := VetShuttleWay
	while _comes:
		await ticked
		if stage == null:
			return
		_ducks(m, r)
		var y := stage.you.pos
		var mine := W.along(Vector2(r.position.x, r.position.z), r.position.y > 1.5)
		var yours := W.along(Vector2(y.x, y.z), _high)
		if not _high and y.x > -0.8:               # (you're still down in the bay: as far as its door)
			yours = clampf(y.z + 8.0, 0.0, 1.5)
		var seated := _sat or not _sits.is_empty()
		if seated and mine > W.along(Vector2(0, -4.6), true) - 0.05 or seated and not m.busy() and mine > W.along(Vector2(-0.12, -3.35), true) - 0.05:
			break
		if m.busy():
			if yours - mine < 1.05 and not seated:
				m.go([])
				m.play("gest/idle_neutral", 0.45)
				m.speed = 0.0
		elif yours - mine > 1.75 or seated:
			var on: Array = []
			var gone := 0.0
			for i in range(1, W.WAY.size()):
				gone += W.WAY[i - 1].distance_to(W.WAY[i])
				if gone > mine + 0.25:
					on.append(W.WAY[i])
			if on.size() > 1:
				on.pop_back()
			if not on.is_empty():
				m.go(on)
	# To his place behind you, and the door slides shut after him.
	var h: Transform3D = marks.hold1
	m.go([Vector2(0.0, -5.0), Vector2(0.10, -6.1), Vector2(h.origin.x, h.origin.z)], deg_to_rad(178.0))
	while m.busy():
		_ducks(m, r)
		await ticked
	_ducks(m, r)
	_deck_to = 0.0
	Sfx.play_at("door_close", cab, -8.0)
	await _secs(1.3)
	_door_to = 0.0


# ================================================================ the second shot

## The two small covers on her walls that it can knock off: under each a hole
## with wires in it, and the scorch it leaves.
func _covers() -> void:
	for e in HITS:
		var at: Vector3 = e[0]
		var n: Vector3 = e[1]
		var up := Node3D.new()
		ship.add_child(up)
		up.transform = Transform3D(Basis(Vector3.UP.cross(n), Vector3.UP, n), at)
		var hole := VetPortPile.new()
		var dark := VetPortKit.paint("08090a", 0.9, 0.0)
		hole.box(Vector3(0.24, 0.17, 0.004), Vector3(0, 0, -0.004), dark, Vector3.ZERO, 0.0)
		for w in [[-0.07, 0.03, "a03020"], [-0.02, -0.03, "2c5a8a"], [0.05, 0.02, "b08a2e"], [0.08, -0.04, "787c80"]]:
			hole.cable([Vector3(w[0], w[1], -0.004), Vector3(w[0] + 0.01, w[1] - 0.01, 0.030), Vector3(w[0] + 0.03, w[1] - 0.09, 0.042)], 0.0045, VetPortKit.paint(w[2], 0.6, 0.1))
		var wires := hole.commit(up, VetShuttleWay.metal(), false, "Hole")
		wires.visible = false
		var scorch := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(0.52, 0.46)
		scorch.mesh = q
		scorch.material_override = (_wound_mat()).duplicate()
		scorch.position = Vector3(0.03, 0.02, 0.0015)
		scorch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		scorch.visible = false
		up.add_child(scorch)
		# (it hangs by its upper corner afterwards)
		var hinge := Node3D.new()
		hinge.position = Vector3(-0.145, 0.105, 0.006)
		up.add_child(hinge)
		var plate := VetPortPile.new()
		var grey := VetPortKit.paint("8b8378", 0.62, 0.3)
		plate.box(Vector3(0.31, 0.23, 0.010), Vector3(0.145, -0.105, 0), grey, Vector3.ZERO, 0.004)
		plate.box(Vector3(0.20, 0.025, 0.004), Vector3(0.145, -0.045, 0.006), VetPortKit.paint("b0862c", 0.8, 0.1), Vector3.ZERO, 0.001)
		for c in [Vector2(0.0, 0.0), Vector2(0.29, 0.0), Vector2(0.0, -0.21), Vector2(0.29, -0.21)]:
			plate.ball(Vector3(c.x, c.y, 0.006), Vector3(0.007, 0.007, 0.004), VetPortKit.paint("4c5055", 0.4, 0.7), 6)
		plate.commit(hinge, VetShuttleWay.metal(), false, "Plate")
		_plates.append([hinge, up, scorch, wires])


var _hit_at := Vector3.ZERO

func _wound_mat() -> ShaderMaterial:
	return CineKit.shader_mat("shader_type spatial; render_mode blend_mix, unshaded, cull_disabled, depth_draw_never, shadows_disabled; uniform float hot = 1.0; float h(float x) { return fract(sin(x * 91.7) * 4375.5); } void fragment() { vec2 p = UV * 2.0 - 1.0; float r = length(p); float a = atan(p.y, p.x) / TAU + 0.5; float i = floor(a * 17.0); float ray = mix(0.45, 1.0, mix(h(i), h(mod(i + 1.0, 17.0)), fract(a * 17.0))); float d = smoothstep(ray, ray * 0.2, r); float core = smoothstep(0.34, 0.04, r); ALBEDO = mix(vec3(0.010), vec3(1.0, 0.28, 0.05) * 3.0, core * hot); ALPHA = clamp(d * 0.9, 0.0, 1.0); }")


## In through what is left of the gap, past everybody, into her wall.
func _second_shot() -> void:
	# (whichever of the two has nobody in its way)
	var best := 0
	var most := -1.0
	var heads: Array = [men.mate.position + Vector3(0, 1.6, 0), men.pilot.position + Vector3(0, 1.6, 0)]
	if stage != null:
		heads.append(stage.you.pos + Vector3(0, 1.57, 0))
	for i in HITS.size():
		var least := INF
		for h: Vector3 in heads:
			least = minf(least, (Geometry3D.get_closest_point_to_segment(h, HITS[i][0], HITS[i][2]) - h).length())
		if least > most + 0.05:
			most = least
			best = i
	var at: Vector3 = HITS[best][0]
	var n: Vector3 = HITS[best][1]
	var on := (at - (HITS[best][2] as Vector3)).normalized()
	_hit_at = at
	var bolt := VetKit.bolt(self, at - on * 3.4, at, Color("ff4a24"), 0.024)
	bolt.position = -on * 40.0
	Sfx.play("blaster_sniper", 0.0, 0.0, 0.94, 0.16)
	Sfx.play_at("bolt_past_2", ship, 2.0)
	var t := 0.0
	while t < 0.10:
		t += await ticked
		bolt.position = -on * lerpf(34.0, 0.0, minf(t / 0.10, 1.0))
	bolt.queue_free()
	Sfx.play("hull_hit_2", 0.0)
	Sfx.play("hit_metal_3", 2.0)
	Sfx.play_at("sparks_2", _plates[best][1], 0.0)
	if stage != null:
		stage.shake(9.0, 0.5)
	var star := VetKit.star(self, at + n * 0.06, 1.3, Color("ffb070"))
	var size := star.scale.x
	var flash := VetPortKit.light(ship, at + n * 0.28, Color("ff9a50"), 5.0, 4.5, false, 60)
	for e in [[n * 0.7 + Vector3(0, 0.5, -0.5), 60, 4.2, 0.8], [n + Vector3(0, -0.4, 0.4), 40, 2.6, 0.9], [n * 0.3 + Vector3(0, 0.2, 1.0), 30, 5.0, 0.6]]:
		VetCockpitKit.sparks(ship, at + n * 0.03, (e[0] as Vector3).normalized(), e[1], e[2], e[3])
	(_plates[best][2] as Node3D).visible = true
	(_plates[best][3] as Node3D).visible = true
	_swing = {"on": _plates[best], "t": 0.0, "a": 0.0, "v": 9.0, "out": 0.0, "n": n}
	for i in 5:
		var p := VetKit.puff(ship, at + n * (0.10 + 0.02 * i) + Vector3(0, 0.03 * i, 0), 0.18 + 0.07 * i, Color(0.46, 0.46, 0.48, 0.34), i * 40.0)
		var tp := create_tween()
		tp.tween_property(p, "position", p.position + n * 0.18 + Vector3(0, 0.42 + 0.08 * i, 0.10 * i), 2.4).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
		tp.parallel().tween_method(func(a: float): (p.material_override as ShaderMaterial).set_shader_parameter("c", Color(0.46, 0.46, 0.48, a)), 0.34, 0.0, 2.4)
		tp.tween_callback(p.queue_free)
	t = 0.0
	while t < 0.5:
		t += await ticked
		var k := clampf(t / 0.42, 0.0, 1.0)
		star.scale = Vector3.ONE * size * maxf(0.02, 1.0 - k * k)
		flash.light_energy = 5.0 * (1.0 - k) * (1.0 - k)
	star.queue_free()
	flash.queue_free()
	# The wires go on spitting for a while.
	for wait: float in [0.5, 0.35, 1.3, 2.2, 4.0]:
		await _secs(wait)
		VetCockpitKit.sparks(ship, at + n * 0.05 + Vector3(0, -0.05, 0.04), (n + Vector3(0, -0.6, 0)).normalized(), 16, 1.4, 0.7)
		Sfx.play_at("sparks_%d" % (1 + randi() % 3), _plates[best][1], -8.0)


## The plate swings on the one screw it has left; the scorch cools; the lamp there stutters.
func _hangs(delta: float) -> void:
	if _swing.is_empty():
		return
	_swing.t += delta
	var t: float = _swing.t
	var hinge: Node3D = _swing.on[0]
	# (down round its corner: it hangs with its long side near upright)
	var dt := minf(delta, 0.03)
	_swing.v += (-46.0 * (float(_swing.a) - deg_to_rad(62.0)) - 2.3 * float(_swing.v)) * dt
	_swing.a += float(_swing.v) * dt
	hinge.rotation = Vector3(deg_to_rad(-9.0) * exp(-t * 1.2) - deg_to_rad(4.0), 0, -float(_swing.a))
	((_swing.on[2] as MeshInstance3D).material_override as ShaderMaterial).set_shader_parameter("hot", exp(-t * 0.55))
	if _bay_lamp != null:
		var on := 1.0
		if t < 1.5:
			on = 0.15 if fmod(t * 9.0 + sin(t * 31.0), 1.0) < 0.55 else 0.9
		_bay_lamp.light_energy = _bay_power * on * lerpf(1.0, 0.7, clampf(t, 0.0, 1.0))


var _bay_lamp: OmniLight3D
var _bay_power := 0.9


# ================================================================ you, into your seat

func _sit() -> void:
	var t := 0.0
	# (as he lets himself down into his seat you come past the back of yours)
	while not (_p in ["belt", "flies"] or _p == "over" and _pt > 1.1 or t > 40.0):
		t += await ticked
	# (the way there may have been waited for down in the bay, right under it: up here, behind the seats, is what counts)
	t = 0.0
	while stage != null and stage.view != "room" and not (_high and absf(stage.you.pos.x) < 1.2 and stage.you.pos.z < (-5.2 if t < 1.2 else -4.2)):
		t = t + await ticked if _high else 0.0 * await ticked
	await _secs(0.35)
	if stage == null or stage.view == "room":
		done.emit("sit")
		return
	_sits = {"t": 0.0, "from": stage.cam.transform, "fov": stage.cam.fov}
	stage.viewed.connect(func(mode: String) -> void:
		if mode == "seat":
			_sat = true
			_sits = {}
			cab.yours.rig.visible = true
			stage.flown = {}, CONNECT_ONE_SHOT)
	Sfx.play_at("armour_move_1", cab, -7.0)
	while float(_sits.get("t", 9.0)) < SIT_SECS:
		await ticked
	Sfx.play_at("module_fit", cab, -12.0)
	done.emit("sit")


const SIT_SECS := 2.7

## Past the back of your seat on its inner side, over the box between them,
## round, and down.
func _glide(delta: float) -> void:
	if _sits.is_empty() or stage == null:
		return
	_sits.t = minf(SIT_SECS, float(_sits.t) + delta)
	var A := VetPortAfter
	var t: float = _sits.t / SIT_SECS
	var a: Transform3D = _sits.from
	var pts: Array[Vector3] = [a.origin, Vector3(0.07, 4.97, -6.72), Vector3(0.05, 4.95, -7.18), Vector3(0.20, 4.92, -7.40), VetCockpitKit.EYE]
	var when: Array[float] = [0.0, 0.26, 0.52, 0.70, 1.0]
	var u := t
	var i := 0
	while i < 3 and u > when[i + 1]:
		i += 1
	var k := (u - when[i]) / (when[i + 1] - when[i])
	var tang := func(j: int) -> Vector3:
		if j == 0 or j == 4:
			return Vector3.ZERO
		return (pts[j + 1] - pts[j - 1]) / (when[j + 1] - when[j - 1])
	var span := when[i + 1] - when[i]
	var k2 := k * k
	var k3 := k2 * k
	var at: Vector3 = pts[i] * (2.0 * k3 - 3.0 * k2 + 1.0) + tang.call(i) * span * (k3 - 2.0 * k2 + k) + pts[i + 1] * (3.0 * k2 - 2.0 * k3) + tang.call(i + 1) * span * (k3 - k2)
	# (your weight goes into the seat, and it gives a little)
	at.y -= 0.035 * A.hump(t, 0.80, 0.90, 0.92, 1.0)
	var e := a.basis.get_euler()
	var turn := A.ease_(t, 0.0, 0.42)
	var yaw := lerp_angle(e.y, 0.0, turn) - deg_to_rad(20.0) * A.hump(t, 0.25, 0.48, 0.55, 0.85)
	var pitch := lerpf(e.x, 0.0, turn) - deg_to_rad(24.0) * A.hump(t, 0.10, 0.40, 0.55, 0.95)
	var roll := deg_to_rad(-4.0) * A.hump(t, 0.35, 0.55, 0.62, 0.9)
	stage.flown = {"at": Transform3D(Basis.from_euler(Vector3(pitch, yaw, roll)), at), "fov": lerpf(_sits.fov, stage.FOV_EYES, t)}
