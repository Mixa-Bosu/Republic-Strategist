extends VetPlace
## The lift of 1140 Prism Court: up to the veteran, down again, and then between
## the first floor and the ground with the power cut, gas in the air, and one
## respirator too few (scenes 9, 13 and 16).
##
##   [place vet_lift up]       going up. [do floor 2 40 40] runs the number, [do tune on]
##   [place vet_lift down]     going down, till [do drop]
##   [place vet_lift red]      stuck: red light. More words for a scene that starts later:
##                             "gas" (knee high), "hole", "packs", "worn" (you have yours on)
##
## You stand at the back wall and look at the doors. "first" is on your left,
## "second" on your right. Whoever stays behind sits down on the other one's
## side of the lift, near you, and "wall_you" is the place beside him.
##
## What the men do goes in one line: a cue waits till the one before is done.
## What the lift does (floor, tune, gas, cut) goes on by itself meanwhile.

signal _beat

const Kit := preload("res://scripts/veteran/vet_lift_kit.gd")
const Arms := preload("res://scripts/veteran/vet_lift_arms.gd")
const Roof := preload("res://scripts/veteran/vet_lift_roof.gd")
const FIRST := Vector3(-0.72, 0, -0.45)
const SECOND := Vector3(0.68, 0, -0.43)
const KNEEL_X := 0.64                       # where they kneel by the hole
const KNEEL_Z := -0.50
const KNEELS_IN := 0.06                    # (first that much nearer: his right boot is behind him, on the wall's side)
const KNEEL_YAW := [41.0, -52.0]
const TAKES_AT := Vector3(0.475, 0, -0.27)     # on his knees by the hole, to take what comes up
const TAKES_YAW := -76.0
const PACK_1 := Vector3(0.40, 0, -0.86)
const PACK_2 := Vector3(0.02, 0, -0.68)
const KNEE_HIGH := 0.35                     # the gas's level when it stands at your knees
const ACTS := ["drop", "pry", "roof", "knock", "hole", "pack", "wear", "arm", "offer", "helmets", "sit", "letter", "give",
	"dumpling", "plate", "hand", "lean", "sleep", "open", "rifle", "pat", "strap", "does", "stand"]

var car := {}
var below := {}
var man := {}                   # "first", "second", "pilot" -> VetLiftMan
var packs: Array = []           # the two respirators (VetLiftKit.Pack), and what carries them
var carries: Array = []
const STANDS := Vector3(32, 0, 0)          # how far out from over his boots his knees go
const KNEELS := Vector3(14, 0, 0)
const REST := {"stand": 1.0, "kneel": 0.6, "knees": 0.6, "sit": 0.25}      # how much he shifts about on his own
var how := {"first": "stand", "second": "stand"}      # stand, kneel, knees, sit, plate, asleep
var side := 1.0                 # which wall they sit against: 1 the right one
var lost := ""                  # who stays behind, once it's settled
var mate := ""
var gas_level := 0.0            # 0 to 1: KNEE_HIGH is at your knees
var now := 0.0

var _line: Array = []
var _busy := false
var _red := VetLiftMan.Way.new()            # how red it is (x), how lit the lamp (y)
var _hum: AudioStreamPlayer
var _low: AudioStreamPlayer
var _hiss: Array = []
var _torch_noise: VetTorch
var _groan := 4.5                  # seconds till the floor complains again
var _lamps := {}
var _floor := {"on": false, "a": 2.0, "b": 2.0, "t": 0.0, "secs": 1.0, "now": 2.0, "goes": 0.0, "held": 0.0}
var _tune := false
var _tune_i := 0
var _tune_t := 0.0
var _tune_w := 0.0
var _gas_on := false
var _gas_to := 0.0
var _bank: VetHaze
var _falls: Array = []
var _drain: VetHaze
var _cut := {"on": false, "t": 0.0, "secs": 1.0, "sweep": 0.0, "ring": 0}
var _holed := 0                 # 0 whole, 1 a helmet fits, 2 a man does
var _open_now := 0.0
var _heat := 1.0
var _spark: GPUParticles3D
var _star: MeshInstance3D
var _falling: Array = []
var _doors := VetLiftMan.Way.new()
var _hatch := VetLiftMan.Way.new()
var _view := VetLiftMan.Way.new()
var _view_k := Vector3.ZERO
var _view_v := Vector3.ZERO
var _shaken: Camera3D
var _your_arm: VetLiftMan
var _arm_root := Vector3.ZERO
var _you_wear := false
var _you_tubes := {}
var _you_fit := {"l": 0.0, "r": 0.0}
var _you_at := {"l": Callable(), "r": Callable()}
var _you_held := {"l": 0.0, "r": 0.0}
var _air_noise: AudioStreamPlayer
var _air_w := 0.0
var _eases: Array = []          # numbers on their way: [object, key, from, to, t, secs]
var _paper: MeshInstance3D
var _paper_thing: Kit.Thing
var _pencil: Node3D
var _food: Node3D
var _food_thing: Kit.Thing
var arms: Arms                 # their rifles
var _rifle_thing: Kit.Thing    # the one that ends up in his lap
var _case: Node3D
var _after_shadow := 0.0
var roof: Roof                 # who's cutting through it from above
var _clock := false            # it stands on the glass how long that takes them


# ================================================================ the place

func build(args: Array) -> void:
	var red := "red" in args or args.is_empty()
	# (your back is clear of the rail behind you, as you stand there or walk about; on the way
	# that has them on their knees it's against it, or you'd look over their heads)
	mark("start", Vector3(0, 0, 0.88 if red else 0.74), 180.0)
	mark("first", FIRST, 62.0)
	mark("second", SECOND, -30.0)
	mark("hole", Kit.HOLE + Vector3(0, 0, 0.62), 180.0)
	mark("doors", Vector3(0, 0, -0.70), 180.0)
	mark("roof", Roof.MID, 180.0)
	mark("low", Kit.HOLE + Vector3(0, 0.32, 0), 180.0)
	_seats()
	start = "start"
	camera("corner", Vector3(1.10, 2.36, 1.04), Vector3(-0.22, 0.86, -0.42), 82.0, AABB(Vector3(-1.4, -0.5, -1.4), Vector3(2.8, 3.4, 2.8)))
	camera("floor", Vector3(-0.98, 0.16, 1.02), Vector3(0.22, 0.90, -0.55), 74.0)
	camera("across", Vector3(-1.02, 1.34, 0.86), Vector3(0.70, 0.62, -0.32), 60.0)
	camera("across_left", Vector3(1.02, 1.34, 0.86), Vector3(-0.70, 0.62, -0.32), 60.0)
	camera("tubes", Vector3(0.42, 1.60, 0.86), Vector3(0.46, 1.46, -0.55), 46.0)
	camera("helmets", Vector3(-0.56, 1.60, 0.98), Vector3(-0.58, 1.50, -0.55), 44.0)
	walls = [[Vector2(1, 0), 1.14], [Vector2(-1, 0), 1.14], [Vector2(0, 1), 1.04], [Vector2(0, -1), 1.17]]
	light = Node3D.new()
	light.name = "Lamps"
	add_child(light)
	car = Kit.car(self)
	below = Kit.under(self)
	(below.node as Node3D).visible = false
	_light_up(red)
	_people(args)
	if "up" in args:
		_case = VetKit.long_case(self, Vector3(1.05, 0.137, 0.22), 0)
		VetKit.weld(_case)
	if not up_there(args):
		_voice()
	_gas_up()
	_paper = Kit.letter(self)
	_paper_thing = Kit.Thing.new(_paper)
	_pencil = Kit.pencil(self)
	_food = Kit.dumpling(self)
	_food_thing = Kit.Thing.new(_food)
	_hum = Sfx.loop("lift_ride", self, -60.0)
	_low = Sfx.loop("gen_hum", self, -60.0)
	_red.jump(Vector3(1.0 if red else 0.0, 0.0 if red else 1.0, 0.0))
	_floor.now = 40.0 if "down" in args else (1.0 if "up" in args and not red else 2.0)
	_show_number(str(roundi(_floor.now)))
	if "gas" in args:
		cue("gas", ["on", str(KNEE_HIGH)])
	if "hole" in args or "packs" in args or "open" in args:
		_make_hole(2 if "open" in args else 1)
	if "packs" in args:
		for i in 2:
			_have_pack(i)
			(carries[i] as Kit.Thing).put(_pack_rest(i))
			packs[i].show(true)
	if "worn" in args:
		_you_have_it()
		if not packs.is_empty():
			packs[0].show(false)
	_mood(0.0)
	if not RenderingServer.frame_pre_draw.is_connected(_last_look):
		RenderingServer.frame_pre_draw.connect(_last_look)


func _exit_tree() -> void:
	_steady_view()
	for k in ["lost", "mate"]:
		LiveStage._back.erase(k)
	if stage != null:
		stage.names.erase("droid")
	if stage != null:
		stage.alert = false


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and RenderingServer.frame_pre_draw.is_connected(_last_look):
		RenderingServer.frame_pre_draw.disconnect(_last_look)


## Where they sit down, on this side of the lift.
func _seats() -> void:
	var yaw := -90.0 * side
	var near := "first" if lost == "" or lost == "first" else "second"
	var far := "second" if near == "first" else "first"
	mark("wall_" + near, Vector3(side * 0.90, 0, 0.12), yaw)
	mark("wall_" + far, Vector3(side * 0.82, 0, -0.60), yaw)      # (there's a pack between him and the wall)
	# (sitting down yourself: your eyes come out 0.88 m off the floor)
	mark("wall_you", Vector3(side * 0.90, 0.88 - HubWalk.EYE, 0.84), yaw)
	mark("him", Vector3(side * 0.80, 0.52, 0.02), yaw)       # (his face, once he sits there: [look you him])
	mark("sit_you", Vector3(side * 0.95, 0.90, 0.86), yaw - 16.0 * side)      # (where they are then, for [view seat])
	mark("beside", Vector3(side * 0.60, 0, 0.88), rad_to_deg(atan2(side * 0.3, -0.75)))


func _light_up(red: bool) -> void:
	env.tonemap_exposure = 1.2
	_lamps.main = ShipKit.lamp(light, Vector3(0, Kit.LH - 0.25, -0.25), Kit.WARM, 1.25, 3.7, true)
	_lamps.fill = ShipKit.lamp(light, Vector3(0.2, 1.5, 1.0), Color("c8d4ff"), 0.25, 2.5, false)
	_lamps.red = ShipKit.lamp(light, Vector3(-0.78, 2.25, -0.85), Kit.RED, 3.6, 4.6, true)
	_lamps.back = ShipKit.lamp(light, Vector3(0.45, 1.7, 1.0), Color("ff7a5c"), 0.75, 2.9, false)
	_lamps.hole = ShipKit.spot(light, Kit.HOLE + Vector3(0, -0.42, 0.0), Kit.HOLE + Vector3(0.02, 1, 0), Color("cfe4ff"), 0.0, 31, 3.6)
	_lamps.torch = ShipKit.lamp(light, Kit.HOLE, Color("d4e8ff"), 0.0, 2.6, false)
	_lamps.crack = ShipKit.lamp(light, Vector3(0, 1.3, -1.02), Color("ffe0b0"), 0.0, 1.5, false)
	_lamps.under = ShipKit.lamp(light, Kit.HOLE + Vector3(0.5, -1.2, 0.9), Color("8fb0e0"), 0.0, 3.4, false)
	_lamps.wall = ShipKit.lamp(light, Vector3(-0.10, 1.95, -1.27), Color("ffb088"), 0.0, 1.5, false)
	for k in ["torch", "hole", "crack", "under", "wall"]:
		(_lamps[k] as Light3D).visible = false
	_lamps.main.visible = not red
	_lamps.red.visible = red


## Going up they're in the 83rd's cloaks, as they came in from the street, their
## rifles under the cloth. Coming down they have them in their hands, and once
## there's work for those they lean in the corners.
func _people(args: Array) -> void:
	var up := "up" in args
	for id in ["first", "second"]:
		var r: TrooperRig
		if up:
			r = VetWayCloak.man(self, id, id)
			r.armed = false
			r.play_anim("gest/idle_neutral" if id == "first" else "life/folded", 0.0, 0.0 if id == "first" else 0.4)
		else:
			r = person(id, id, {"pack": true, "gun": true})
			_respirator_on(r, false)
		man[id] = VetLiftMan.on_rig(r)
		(man[id] as VetLiftMan).walls = [Plane(Vector3(-1, 0, 0), -1.2), Plane(Vector3(1, 0, 0), -1.2), Plane(Vector3(0, 0, -1), -1.2)]
	for id in ["first", "second"]:
		(man[id] as VetLiftMan).beside = man["second" if id == "first" else "first"]
	if not up:
		arms = Arms.new(self, ["first", "second"], not "down" in args)
		for id in ["first", "second"]:
			(man[id] as VetLiftMan).base(arms.idle(id), 0.0, 0.0 if id == "first" else 0.7)
	(man.first as VetLiftMan)._phase = 2.0
	if not up:
		var p := Kit.pilot(self, 0.4)
		p.play_anim("gest/idle_neutral", 0.0, 0.0)
		p.position = Vector3(Kit.HOLE.x, -Kit.SHAFT + Kit.CRATE, Kit.HOLE.z + 0.06)
		p.rotation_degrees.y = 180.0
		p.visible = false
		# (nobody sees his shadow down there, and it costs as much as he does)
		for mi: MeshInstance3D in p.find_children("*", "MeshInstance3D", true, false):
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		men["pilot"] = p
		man["pilot"] = VetLiftMan.on_rig(p)


static func up_there(args: Array) -> bool:
	return "up" in args


## Somebody on the roof who's only a voice: a droid, whose lines come from there
## and not over anybody's comms.
func _voice() -> void:
	var n := Node3D.new()
	n.name = "OnTheRoof"
	n.position = Roof.MID + Vector3(0, 0.3, 0)
	n.visible = false
	add_child(n)
	men["droid"] = n
	if stage != null:
		stage.names["droid"] = {"name": "Droid"}


## The one on his back, that he's had all along but that nobody sees yet.
func _respirator_on(r: TrooperRig, yes: bool) -> void:
	for mi: MeshInstance3D in r.find_children("radio_*", "MeshInstance3D", true, false):
		mi.visible = yes and not String(mi.name).begins_with("radio_hoses")


func _gas_up() -> void:
	_bank = VetHaze.make(self, AABB(Vector3(-1.24, 0.0, -1.18), Vector3(2.48, 1.5, 2.36)), 170, 0.62, Color("aab48c"), 0.20)
	_bank.edge = Vector3(0, 0.30, 0)
	_bank.corners = 1.0
	_bank.heavy = 0.5
	_bank.near = Vector2(0.12, 0.55)
	_bank.swirl = 0.16
	_bank.level = 0.0
	_bank.fill = 0.05
	_bank.visible = false
	for g: Vector3 in Kit.GRILLES:
		var s := signf(g.x)
		var f := VetHaze.make(self, AABB(Vector3(g.x - 0.16, 0.0, g.z - 0.36), Vector3(0.32, 2.52, 0.72)), 46, 0.36, Color("c6d0a8"), 0.20)
		f.edge = Vector3(0.0, 0.10, 0.0)
		f.flow = Vector3(0, -0.85, 0)
		f.swirl = 0.05
		f.near = Vector2(0.12, 0.5)
		f.level = 0.0
		f.visible = false
		f.set_meta("side", s)
		_falls.append(f)
	_drain = VetHaze.make(self, AABB(Kit.HOLE + Vector3(-0.17, -1.3, -0.17), Vector3(0.34, 1.42, 0.34)), 34, 0.26, Color("b8c49a"), 0.22)
	_drain.edge = Vector3(0, 0.12, 0)
	_drain.flow = Vector3(0, -0.8, 0)
	_drain.swirl = 0.04
	_drain.level = 0.0
	_drain.visible = false


# ================================================================ every frame

## The scene player that shows this place (none in a test).
func _stage() -> LiveStage:
	return stage


## How a man stands here with nothing in his hands: they hang, or he has his
## weight on one leg, or a hand on his hip. (The others the scene player knows have a forearm across
## his belly, and in here that looks as if his rifle had been left out.)
const EASY := ["gest/weight_shift", "gest/idle_neutral", "unarmed_idle", "walk/one_hip"]
var _easy := {}                  # id -> seconds till he stands another way


## Whoever sits, or is at something here, isn't given another way of standing
## by the scene player meanwhile, and whoever's rifle leans in its corner has one
## of the EASY ones. (Where he looks is still the story's.)
func _keep_clips(delta := 0.0) -> void:
	if stage == null:
		return
	stage.alert = _red.at.x > 0.5
	for id in ["first", "second"]:
		if not stage.men.has(id):
			continue
		var m: LiveMan = stage.men[id]
		# (a man on his knees or the floor stays there: his clip runs out, and that isn't for him to get up)
		m.left_alone = how[id] != "stand" or _busy and (man[id] as VetLiftMan)._held
		m.low = how[id] != "stand"
		if _busy or how[id] != "stand":
			m.stood = maxf(m.stood, 2.5)
		if arms == null or how[id] != "stand" or m.pose != "":
			continue
		if arms.has(id):
			if _easy.has(id):
				_easy.erase(id)
				m.clip = arms.idle(id)
			continue
		m.stood = maxf(m.stood, 2.5)
		_easy[id] = float(_easy.get(id, 0.0)) - delta
		if not m.clip in EASY:
			# (he has just let go of it, or the scene player gave him something else)
			m._play(arms.idle(id), 0.45)
			_easy[id] = randf_range(9.0, 16.0)
		elif float(_easy[id]) < 0.0 and not _busy and m.doing == LiveMan.STAND:
			var at := EASY.find(m.clip)
			m._play(EASY[(at + 1 + randi() % 3) % 4], 1.1)
			_easy[id] = randf_range(9.0, 16.0)


func tick(delta: float) -> void:
	super(delta)
	delta = minf(delta, 0.1)
	now += delta
	_beat.emit()
	_tick_floor(delta)
	_tick_tune(delta)
	_tick_gas(delta)
	_tick_cut(delta)
	_tick_pieces(delta)
	for e in _eases.duplicate():
		e[4] = minf(e[4] + delta, e[5])
		var v := lerpf(e[2], e[3], TrooperRig.ease(e[4] / e[5]))
		if e[0] is Dictionary:
			e[0][e[1]] = v
		else:
			(e[0] as Object).set(e[1], v)
		if e[4] >= e[5]:
			_eases.erase(e)
	_keep_clips(delta)
	for id in ["first", "second"]:
		(man[id] as VetLiftMan).restless = REST.get(how[id], 0.0)
	for id in man:
		(man[id] as VetLiftMan).tick(delta)
	for t: Kit.Thing in carries:
		t.step(delta)
	if arms != null:
		arms.tick(delta)
	if roof != null:
		roof.step(delta)
		if _clock:
			_need_hud()
			hud.clock("Roof", roof.left())
	for p: Kit.Pack in packs:
		p.tick(delta)
	for t in [_paper_thing, _food_thing]:
		if t != null and t.node.visible and t.aim.is_valid():
			t.step(delta)
	if _your_arm != null:
		_tick_arm(delta)
	# The doors and the hatch.
	var d := _doors.step(delta).x
	(car.doors[0] as Node3D).position.x = -d
	(car.doors[1] as Node3D).position.x = d
	var h := _hatch.step(delta)
	(car.hatch as Node3D).position = Kit.HATCH + Vector3(0, h.y, 0)
	(car.hatch as Node3D).rotation = Vector3(h.x, 0, h.z)
	_mood(delta)
	_tick_view(delta)
	_tick_breath(delta)


## The light and the hum, from how red it is and how fast she goes.
func _mood(delta: float) -> void:
	var m := _red.step(delta)
	var red := clampf(m.x, 0.0, 1.0)
	var lit := clampf(m.y, 0.0, 1.0)
	var flick := 1.0 - 0.05 * absf(sin(now * 47.0)) * float(int(now * 3.1) % 7 == 0)
	_lamps.main.light_energy = 1.25 * lit * flick
	_lamps.fill.light_energy = 0.25 * lit
	_lamps.main.visible = lit > 0.01
	_lamps.fill.visible = lit > 0.01
	var pulse := 0.93 + 0.07 * sin(now * 2.1)
	_lamps.red.light_energy = 3.6 * red * pulse
	_lamps.back.light_energy = 0.75 * red
	_lamps.red.visible = red > 0.01
	_lamps.back.visible = red > 0.01
	for paint: ShaderMaterial in car.panel:
		paint.set_shader_parameter("power", 0.05 + lit * flick)
	(car.pressed as Node3D).visible = lit > 0.5
	if red > 0.05 and not car.has("dome_lit"):
		car.dome_lit = VetKit.lit(Kit.RED, 3.0)
	(car.dome as MeshInstance3D).material_override = car.dome_lit if red > 0.05 else car.get("dome_dark", (car.dome as MeshInstance3D).material_override)
	if red > 0.05:
		(car.dome_lit as BaseMaterial3D).emission_energy_multiplier = 3.0 * red * pulse
	elif not car.has("dome_dark"):
		car.dome_dark = (car.dome as MeshInstance3D).material_override
	env.ambient_light_color = Color("1c1f2a").lerp(Color("7a705f"), lit).lerp(Color("5a2420"), red)
	env.ambient_light_energy = lerpf(0.45, 0.55, maxf(lit, red))
	# (the light that only the men get: next to nothing, it's a box with one lamp)
	rim = lerpf(0.10, 0.16, maxf(lit, red))
	rim_col = Color("8fa0c8").lerp(Color("ffe2b8"), lit).lerp(Color("ff8a66"), red)
	((car.number as DotBoard).material_override as ShaderMaterial).set_shader_parameter("room", Color.WHITE.lerp(Color(0.34, 0.16, 0.12), 1.0 - lit))
	var going: float = _floor.goes
	if _hum != null:
		_hum.volume_db = lerpf(-60.0, -15.0, pow(clampf(going, 0.0, 1.0), 0.3)) if going > 0.002 else -80.0
		_hum.pitch_scale = 0.75 + 0.3 * clampf(going, 0.0, 1.0)
	if _low != null:
		_low.volume_db = lerpf(-80.0, -30.0, red)
	# (what falls past the doors onto the wall behind them)
	_lamps.wall.light_energy = 0.55 * smoothstep(0.02, 0.35, _doors.at.x)
	_lamps.wall.visible = _doors.at.x > 0.02
	_lamps.hole.light_energy = 5.5 * _open_now
	_lamps.hole.visible = _open_now > 0.01
	_lamps.under.light_energy = 1.6 * _open_now
	_lamps.under.visible = _open_now > 0.01
	(((below.beam as MeshInstance3D).material_override) as ShaderMaterial).set_shader_parameter("power", 0.13 * _open_now)
	(below.beam as Node3D).visible = _open_now > 0.01


func _tick_view(delta: float) -> void:
	# (in short steps: one long one, on a slow computer, throws the picture away)
	for i in ceili(delta / 0.034):
		var dt := delta / ceili(delta / 0.034)
		_view_v += (_view_k * -190.0 - _view_v * 13.0) * dt
		_view_k += _view_v * dt
	_view.step(delta)
	var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
	if cam != _shaken:
		_steady_view()
	if cam == null:
		return
	var off := _view_k + _view.at
	if off.length() < 0.0004 and _view_v.length() < 0.002:
		if _shaken == cam:
			_steady_view()
		return
	_shaken = cam
	var k := 0.35 if _fixed(cam) else 1.0      # (one that hangs in a corner has no knees)
	cam.v_offset = off.y * k
	cam.h_offset = off.x * k


func _steady_view() -> void:
	if _shaken != null and is_instance_valid(_shaken):
		_shaken.v_offset = 0.0
		_shaken.h_offset = 0.0
	_shaken = null


## Something you feel in your knees.
func _bump(by: Vector3) -> void:
	_view_v += by


## Is this one of the cameras that hang in the lift?
func _fixed(cam: Camera3D) -> bool:
	for k in cams:
		if cam.global_position.distance_to(to_global(cams[k].at)) < 0.02:
			return true
	return false


## Your eyes: the camera, if you're looking out of them; otherwise where you stand.
func _you() -> Transform3D:
	var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
	if cam != null and not _fixed(cam) and cam.global_position.y < 2.2 and AABB(Vector3(-1.3, 0, -1.3), Vector3(2.6, 2.5, 2.6)).has_point(to_local(cam.global_position)):
		return cam.global_transform.orthonormalized()
	if men.has("you") and men.you is Node3D:
		var y: Node3D = men.you
		return Transform3D(y.global_basis.orthonormalized() * Basis(Vector3.UP, PI), y.global_position + Vector3(0, HubWalk.EYE, 0))
	var m: Transform3D = marks.start
	return global_transform * Transform3D(Basis.IDENTITY, m.origin + Vector3(0, HubWalk.EYE, 0))


func _eyes_of_you() -> Vector3:
	return _you().origin


## The number, the light in the crack, the arrow.
func _tick_floor(delta: float) -> void:
	var f := _floor
	var want := 0.0
	if f.on and f.held <= 0.0:
		var u: float = f.t / f.secs
		# (it takes a moment to get going and to come to a stop)
		var ramp := clampf(1.6 / f.secs, 0.02, 0.4)
		want = clampf(u / ramp, 0.0, 1.0) * clampf((1.0 - u) / ramp, 0.0, 1.0) + 0.02
	f.goes = move_toward(f.goes, want, delta * (0.8 if f.held <= 0.0 else 40.0))
	if f.held > 0.0:
		f.held -= delta
	if not f.on:
		return
	if f.held <= 0.0:
		f.t = minf(f.t + delta, f.secs)
	var u: float = f.t / f.secs
	var e := u * u * (3.0 - 2.0 * u) if f.secs < 6.0 else lerpf(u, u * u * (3.0 - 2.0 * u), 0.35)
	f.now = lerpf(f.a, f.b, e)
	_show_number(str(roundi(f.now)))
	((car.crack as MeshInstance3D).material_override as ShaderMaterial).set_shader_parameter("by", fposmod(-f.now, 1.0))
	var by := fposmod(f.now, 1.0)
	var glow := smoothstep(0.55, 0.8, by) * (1.0 - smoothstep(0.85, 1.0, by))
	var k := clampf(f.goes * 1.6, 0.0, 1.0)
	((car.crack as MeshInstance3D).material_override as ShaderMaterial).set_shader_parameter("power", k)
	_lamps.crack.visible = k > 0.02
	_lamps.crack.light_energy = 0.55 * glow * k
	_lamps.crack.position.y = 2.1 - by * 1.6 if f.b > f.a else 0.5 + by * 1.6
	if u >= 1.0:
		f.on = false
		_show_way("")
		_lamps.crack.visible = false
		((car.crack as MeshInstance3D).material_override as ShaderMaterial).set_shader_parameter("power", 0.0)
		done.emit("floor")


func _show_number(n: String) -> void:
	if _floor.get("shows", "") != n:
		_floor.shows = n
		_write_board()


## Which way it goes, beside the number.
func _show_way(to: String) -> void:
	_floor.way = to
	_write_board()


func _write_board() -> void:
	var amber := Color("ffb347")
	(car.number as DotBoard).write([[_floor.get("way", ""), 2, 1, amber, 2], [_floor.get("shows", ""), 2, 1, amber]])


## Notes on a hollow little bell, one at a time, and a low one under them.
func _tick_tune(delta: float) -> void:
	_tune_w = move_toward(_tune_w, 1.0 if _tune and _floor.held <= 0.0 else 0.0, delta * (0.7 if _tune else 1.6))
	if _tune_w <= 0.0 or Sfx.muted or not is_inside_tree():
		return
	_tune_t -= delta
	if _tune_t > 0.0:
		return
	var n: Array = Kit.TUNE[_tune_i % Kit.TUNE.size()]
	var beat := 0.44
	if n[0] > -50:
		_note(n[0], -27.0)
	if _tune_i % 3 == 0:
		_note(Kit.BASS[(_tune_i / 3) % Kit.BASS.size()], -33.0)
	_tune_t += beat * float(n[1])
	_tune_i += 1


func _note(half: int, db: float) -> void:
	var p := AudioStreamPlayer.new()
	p.stream = Kit.bell()
	p.pitch_scale = pow(2.0, half / 12.0)
	p.volume_db = db + linear_to_db(maxf(_tune_w, 0.001))
	add_child(p)
	p.finished.connect(p.queue_free)
	p.play()


func _tick_gas(delta: float) -> void:
	if _gas_on:
		# (a minute to your knees, and slower from there)
		var rate := KNEE_HIGH / 60.0 if gas_level < KNEE_HIGH else 0.10 / 60.0
		gas_level = minf(gas_level + rate * delta, 0.72)
	elif gas_level > 0.0 and _gas_to <= 0.0:
		gas_level = maxf(0.0, gas_level - delta * 0.02)
	var here := gas_level > 0.001
	_bank.visible = here
	if here:
		_bank.level = clampf(gas_level * 5.0 + 0.10, 0.0, 1.0)
		_bank.fill = 0.10 + gas_level * 1.05
		_bank.corners = clampf(1.0 - gas_level * 1.2, 0.35, 1.0)
		_bank.flow = Vector3(0.05 * sin(now * 0.13), 0, 0.04 * cos(now * 0.17))
		_bank.lamp(0, Vector3(-0.78, 2.25, -0.85), Color("ff3a22"), 3.2, 0.85 * _red.at.x)
		_bank.lamp(1, Kit.HOLE + Vector3(0, 0.05, 0), Color("cfe4ff"), 0.8, 1.1 * _open_now + (1.4 if _cut.on else 0.0))
		_bank.tick(delta)
	for f: VetHaze in _falls:
		var k := move_toward(f.level, 1.0 if _gas_on else 0.0, delta * 0.35)
		if k != f.level:
			f.level = k
		f.visible = k > 0.01
		if f.visible:
			f.lamp(0, Vector3(-0.78, 2.25, -0.85), Color("ff3a22"), 2.6, 0.7 * _red.at.x)
			f.tick(delta)
	var d := minf(1.0, gas_level * 4.0) * (1.0 if _holed > 0 else 0.0)
	_drain.level = move_toward(_drain.level, d, delta * 0.8)
	_drain.visible = _drain.level > 0.01
	if _drain.visible:
		_drain.lamp(0, Kit.HOLE + Vector3(0, -0.2, 0), Color("cfe4ff"), 1.3, 0.5)
		_drain.tick(delta)


## The line that comes round through the floor.
func _tick_cut(delta: float) -> void:
	var m: ShaderMaterial = car.floor_mat
	if not _cut.on:
		if _holed == 0 or _heat <= 0.0:
			return
		_heat = maxf(0.0, _heat - delta / 9.0)
		m.set_shader_parameter("heat", _heat if _cut.sweep <= 0.0 else 1.0)
		var rim: Array = below.rims[_holed - 1]
		(rim[1] as StandardMaterial3D).emission_energy_multiplier = 0.35 + 2.4 * _heat * _heat
		(rim[1] as StandardMaterial3D).emission = Color("ff5a1c").lerp(Color("ffb070"), _heat)
		return
	_cut.t = minf(_cut.t + delta, _cut.secs)
	var u: float = _cut.t / _cut.secs
	if _cut.get("goes_on", false):
		_cut.t += delta if _cut.t >= _cut.secs else 0.0
		u = Roof.creep(_cut.t / _cut.secs)
	_cut.sweep = TAU * u + (0.012 * sin(now * 9.0) if u < 1.0 else 0.0)
	m.set_shader_parameter("sweep", _cut.sweep)
	m.set_shader_parameter("heat", 1.0)
	var r: float = [Kit.SMALL, Kit.LARGE][_cut.ring]
	var a: float = _cut.start + _cut.sweep
	var at := Kit.HOLE + Vector3(cos(a) * r, 0.012, sin(a) * r)
	var spit := 0.75 + 0.25 * sin(now * 61.0) * sin(now * 37.0 + 1.0)
	_lamps.torch.position = at + Vector3(0, 0.10, 0)
	_lamps.torch.visible = true
	_lamps.torch.light_energy = (2.4 if _cut.ring == 0 else 1.5) * spit * minf(1.0, _cut.t * 2.0)
	_spark.position = at
	_star.position = at
	_star.visible = true
	((_star.material_override) as ShaderMaterial).set_shader_parameter("power", 0.55 * spit)
	if _torch_noise != null:
		_torch_noise.tick(delta)
	_groan -= delta
	if _groan <= 0.0 and u < 0.97:
		_groan = randf_range(3.4, 5.8) if _cut.ring == 0 else randf_range(10.0, 17.0)
		Sfx.play_from("floor_groan", self, Kit.HOLE, 0.0, 0.07, 1.0, -5.0 if _cut.ring == 0 else -11.0)
	if u >= 1.0:
		_cut.on = false
		_spark.emitting = false
		_star.visible = false
		_lamps.torch.visible = false
		if _torch_noise != null:
			_torch_noise.stop(0.25)
			_torch_noise = null
		done.emit("cut")


## What's left of it in a second and a half, from where he has got to.
func _last_of_cut() -> void:
	var u := clampf(_cut.t / _cut.secs, 0.0, 1.0)
	if _cut.get("goes_on", false):
		u = Roof.creep(_cut.t / _cut.secs)
	_cut.goes_on = false
	if _torch_noise != null:
		_torch_noise.wake()
	_cut.secs = maxf(0.2, minf(1.6, _cut.secs * (1.0 - u))) / maxf(1.0 - u, 0.02)
	_cut.t = u * _cut.secs


## What fell out of the floor falls on.
func _tick_pieces(delta: float) -> void:
	for p in _falling.duplicate():
		p.t += delta
		if p.t < 0.0:
			continue
		var n: Node3D = p.node
		# It sags on one side first, hangs a moment, and goes.
		var sag := TrooperRig.ease(p.t / 0.32) * 0.10
		var fall := maxf(0.0, p.t - 0.34)
		n.position = Kit.HOLE + Vector3(0, -sag * 0.35 - 4.9 * fall * fall, 0)
		n.rotation = (p.way as Vector3) * (sag * 1.5 + fall * 1.9)
		if n.position.y < -Kit.SHAFT + 0.05 or fall > 0.72:
			n.visible = false
			Sfx.play_from("floor_falls", self, Kit.HOLE + Vector3(0, -2.0, 0), 0.0, 0.04, 1.0, 0.0 if not p.late else -4.0)
			_falling.erase(p)


func _tick_breath(delta: float) -> void:
	if not _you_wear:
		return
	_air_w = move_toward(_air_w, 1.0, delta * 0.5)
	if _air_noise == null:
		_air_noise = AudioStreamPlayer.new()
		_air_noise.stream = Kit.breath()
		_air_noise.volume_db = -60.0
		add_child(_air_noise)
		if not Sfx.muted:
			_air_noise.play()
	_air_noise.volume_db = lerpf(-50.0, -19.0, _air_w)


## Last of all, when everybody is posed: the tubes, and what hangs on somebody.
func _last_look() -> void:
	if not is_inside_tree():
		return
	for p: Kit.Pack in packs:
		if p.node.visible or p.worn != null:
			p.lay()
	_lay_yours()


# ================================================================ what the story says

func cue(what: String, args := []) -> bool:
	# (nobody waited for the last ride: [wait_cue floor] is for this one)
	if stage != null:
		stage._done.erase(what)
	if super(what, args):
		if what == "chose" and lost == "":
			_settled()
		return true
	var w: Array = args.map(func(x): return String(x))
	match what:
		"floor":
			_floor.a = float(w[0]) if w.size() > 0 else _floor.now
			_floor.b = float(w[1]) if w.size() > 1 else 40.0
			_floor.secs = maxf(1.0, float(w[2]) if w.size() > 2 else absf(_floor.b - _floor.a) * 0.9)
			_floor.t = 0.0
			_floor.on = true
			_show_way("▲" if _floor.b > _floor.a else "▼")
			Sfx.play("servo_turn", -16.0, 0.0, 0.7)
			return true
		"tune":
			_tune = w.is_empty() or w[0] != "off"
			return true
		"stop":
			_stop(float(w[0]) if not w.is_empty() else 2.0)
			return true
		"gas":
			_gas(w)
			return true
		"cut":
			_start_cut(float(w[0]) if not w.is_empty() else 14.0, w.size() > 1 and w[1] == "on", float(w[2]) if w.size() > 2 else 0.0)
			return true
		"droids":
			_droids(w)
			return true
	if what in ACTS:
		_act(what, w)
		return true
	return false


## One thing at a time: what's asked for while they're still at something waits.
func _act(what: String, args: Array) -> void:
	_line.append([what, args])
	if _busy:
		return
	_busy = true
	while not _line.is_empty():
		var e: Array = _line.pop_front()
		await call("_do_" + String(e[0]), e[1])
		if not is_inside_tree():
			return
		done.emit(e[0])
	_busy = false


func _sleep(secs: float) -> void:
	var until := now + secs - 0.0001
	while now < until:
		await _beat


## A number of something's to a value, eased.
func _to(what: Variant, key: Variant, value: float, secs: float) -> void:
	for e in _eases.duplicate():
		if is_same(e[0], what) and e[1] == key:
			_eases.erase(e)
	var from: float = what[key] if what is Dictionary else (what as Object).get(key)
	_eases.append([what, key, from, value, 0.0, maxf(secs, 0.01)])


# ---------------------------------------------------------------- the lift itself

func _stop(secs: float) -> void:
	_floor.held = secs + 0.9
	_floor.goes = 0.0
	Sfx.play("door_ram", -9.0, 0.0, 0.8)
	Sfx.play("power_down", -12.0, 0.0, 1.1)
	_bump(Vector3(0.1, -1.1, 0))
	_red.go(Vector3(0.0, 0.0, 0), 0.07)
	_red.go(Vector3(0.85, 0.0, 0), 0.16, 0.34)
	var a: VetLiftMan = man.first
	var b: VetLiftMan = man.second
	# One goes a step sideways with it, his arms out. The other one puts a hand on the rail.
	a.take(0.12)
	a.jolt(Vector3(0.20, -1.25, 0.30))
	a.turn("chest", Vector3(10, 0, -4), 0.2)
	a.turn("chest", Vector3.ZERO, 0.9, 0.45)
	a.foot("r", a.rig.global_transform * Vector3(-0.27, 0, 0.10) - Vector3(0, global_position.y, 0), a.yaw_now() - 14.0, 0.28, 0.05)
	for s in ["l", "r"]:
		var o := 1.0 if s == "l" else -1.0
		a.hand(s, func(): return [a.rig.global_transform * Vector3(o * (0.36 if s == "l" else 0.42), 0.98 if s == "l" else 1.08, 0.20), a.rig.global_basis * Vector3(o * 0.5, 0.15, 0.8), Vector3(0, -1, 0.1), 0.08], 0.30 if s == "l" else 0.38, Vector3(o * 0.05, 0.03, 0))
	b.take(0.12)
	await _sleep(0.10)
	b.jolt(Vector3(-0.12, -0.85, 0.10))
	b.turn("chest", Vector3(5, 0, 5), 0.25)
	b.turn("chest", Vector3.ZERO, 0.9, 0.5)
	b.let_go("r", 0.3)
	var rail := _rail(b, 0.10)
	b.hand(rail[0], rail[1], 0.42, Vector3(0, 0.10, 0.06))
	await _sleep(0.65)
	a.look(Vector3(0, 2.3, -1.15), 0.45)
	for s in ["l", "r"]:
		a.let_go(s, 0.9, 0.15 if s == "r" else 0.5)
	await _sleep(0.35)
	b.look(a.eyes, 0.5)
	await _sleep(secs - 0.35)
	_red.go(Vector3(0.0, 1.0, 0), 0.25)
	Sfx.play("power_up", -16.0, 0.0, 1.15)
	_bump(Vector3(0, 0.35, 0))
	a.jolt(Vector3(0, -0.45, 0))
	b.jolt(Vector3(0, -0.25, 0))
	await _sleep(0.7)
	b.let_go(rail[0], 0.8)
	a.walk((marks.first as Transform3D).origin, a.yaw_now(), 0.4)
	await _sleep(0.5)
	a.leave(0.8)
	b.leave(0.8)
	done.emit("stop")
	await _sleep(0.9)
	_all_his(["first", "second"])


func _all_his(ids: Array) -> void:
	for id in ids:
		if how.get(id, "stand") == "stand" and not _busy:
			(man[id] as VetLiftMan).done_with()


## Where he can put his hand on the rail beside him: [the point, fingers, palm, grip, elbow].
func _rail(m: VetLiftMan, z_off := 0.0) -> Array:
	var x := signf(m.rig.position.x)
	var at := Vector3(x * Kit.RAIL, 1.08, clampf(m.rig.position.z + z_off, -0.95, 0.95))
	var s := "l" if m.rig.global_basis.x.x * x > 0.0 else "r"
	# (over it from this side, his elbow hanging under his shoulder)
	return [s, func():
		var way := Vector3(x * 0.80, -0.42, 0) + m.rig.global_basis.z.normalized() * 0.40
		return [to_global(at + Vector3(0, 0.022, 0)), way, Vector3(x * 0.1, -1, 0), 0.75, Vector3(0.45 if s == "l" else -0.45, -0.80, -0.45)]]


func _do_drop(_a: Array) -> void:
	_tune = false
	_floor.on = false
	_floor.goes = 0.0
	((car.crack as MeshInstance3D).material_override as ShaderMaterial).set_shader_parameter("power", 0.0)
	_lamps.crack.visible = false
	_show_way("")
	Sfx.play("lamp_break", -10.0)
	Sfx.play("power_down", -4.0)
	_red.go(Vector3.ZERO, 0.05)
	await _sleep(0.22)
	Sfx.play("door_ram", 0.0, 0.0, 0.62)
	Sfx.play("hull_hit", -5.0, 0.0, 0.8)
	_bump(Vector3(0.35, -3.1, 0))
	# It takes the legs from under the first of them: down on a knee, a hand on
	# the floor, his rifle held up off it. The second one gets the rail.
	var a: VetLiftMan = man.first
	var b: VetLiftMan = man.second
	var at := a.rig.global_transform
	var yaw := a.yaw_now()
	a.take(0.08)
	a.jolt(Vector3(0.2, -2.0, 0.8))
	a.seat(Vector3(0.0, 0.50, 0.02), 0.40)
	a.gun_way = Vector3(-0.28, 0.10, 0.95)
	a.foot("l", at * Vector3(0.13, 0, 0.36), yaw + 8.0, 0.26, 0.05)
	a.foot("r", at * Vector3(-0.13, 0, -0.32), yaw - 10.0, 0.36, 0.03, 56.0)
	a.turn("pelvis", Vector3(10, 0, 0), 0.40)
	a.turn("spine", Vector3(12, 0, 0), 0.42)
	a.turn("chest", Vector3(10, -10, 0), 0.42)
	a.turn("head", Vector3(-16, 0, 0), 0.5)
	a.turn("head", Vector3.ZERO, 0.8, 1.2)
	a.hand("l", func(): return [at * Vector3(0.40, 0.022, 0.42), at.basis * Vector3(0.35, 0, 0.9), Vector3(0, -1, 0), 0.05, Vector3(0.75, 0.35, -0.5)], 0.40, Vector3(0.08, 0.05, 0.08))
	await _sleep(0.07)
	b.take(0.08)
	b.jolt(Vector3(-0.35, -2.2, 0.3))
	b.sink(Vector3(0.05, -0.10, 0.0), 0.30)
	b.gun_way = Vector3(-0.10, -0.30, 0.95)
	b.turn("spine", Vector3(6, 0, 8), 0.30)
	b.turn("chest", Vector3(6, 12, 9), 0.30)
	b.turn("head", Vector3(-6, 0, -6), 0.3)
	var rail := _rail(b, 0.14)
	b.hand(rail[0], rail[1], 0.46, Vector3(0.24, 0.02, 0.24))
	var bt := b.rig.global_transform
	b.foot("r", bt * Vector3(-0.30, 0, 0.12) - Vector3(0, global_position.y, 0), b.yaw_now() - 16.0, 0.30, 0.06)
	_red.go(Vector3(0.75, 0.0, 0), 0.10, 0.04)       # (the red one's on before they've hit the floor)
	await _sleep(0.26)
	Sfx.play_from("body_fall", self, at.origin, -9.0, 0.0, 1.15)
	Sfx.play_from("armour_move", self, at.origin, -5.0)
	Sfx.play_from("hit_metal", self, (rail[1] as Callable).call()[0], -13.0, 0.0, 1.5)
	await _sleep(0.22)
	_red.go(Vector3(1.0, 0.0, 0), 0.12)
	await _sleep(0.30)
	Sfx.play("switches", -8.0, 0.0, 0.7)
	Sfx.play("alert_red", -22.0, 0.0, 0.6)
	_show_number("2")
	# The second one pulls himself up on it, and looks round for the others.
	b.sink(Vector3(0.02, -0.03, 0), 0.8)
	b.turn("spine", Vector3(2, 0, 2), 0.8)
	b.turn("chest", Vector3(2, 0, 2), 0.8)
	b.turn("head", Vector3.ZERO, 0.8)
	b.look(a.eyes, 0.45)
	a.look(Vector3(0, 2.42, -0.3), 0.6)
	a.turn("pelvis", Vector3(4, 0, 0), 0.8)
	a.turn("spine", Vector3(6, 0, 0), 0.8)
	a.turn("chest", Vector3(6, 0, 0), 0.8)
	await _sleep(0.55)
	# The first one gets his hand on his knee, and up.
	a.hand("l", func():
		var k: Vector3 = a.seen.get("l_knee", at * Vector3(0.12, 0.5, 0.4))
		return [k + at.basis * Vector3(0.01, 0.055, -0.04), at.basis * Vector3(-0.35, -0.35, 0.85), Vector3(0, -1, -0.25), 0.35, Vector3(0.85, 0.1, -0.5)], 0.55, Vector3(0.03, 0.10, 0.0))
	await _sleep(0.62)
	a.turn("chest", Vector3(16, 0, 0), 0.5)
	a.turn("spine", Vector3(14, 0, 0), 0.5)
	a.look(b.eyes, 0.6)
	a.seat(Vector3(0.0, 0.80, 0.16), 0.75)
	await _sleep(0.42)
	Sfx.play_from("armour_move", self, at.origin, -10.0)
	b.look(_eyes_of_you, 0.5)
	a.foot("r", at * Vector3(-0.12, 0, 0.16), yaw - 6.0, 0.45, 0.05)
	a.let_go("l", 0.6, 0.18)
	await _sleep(0.32)
	a.seat(null, 0.6)
	a.turn("pelvis", Vector3.ZERO, 0.7)
	a.turn("chest", Vector3.ZERO, 0.8)
	a.turn("spine", Vector3.ZERO, 0.8)
	b.let_go(rail[0], 0.7, 0.1)
	b.sink(Vector3.ZERO, 0.8)
	b.turn("chest", Vector3.ZERO, 0.8)
	b.turn("spine", Vector3.ZERO, 0.8)
	b.walk((marks.second as Transform3D).origin, b.yaw_now(), 0.6)
	await _sleep(0.6)
	a.walk((marks.first as Transform3D).origin, a.yaw_now(), 0.6)
	await _sleep(0.8)
	_leave_them()


## Everybody who stands goes back to standing by himself.
func _leave_them() -> void:
	for id in ["first", "second"]:
		if how[id] == "stand":
			(man[id] as VetLiftMan).leave(0.7)


func _do_pry(_a: Array) -> void:
	var m: VetLiftMan = man.second
	var o: VetLiftMan = man.first
	await _up("second")
	o.take()
	o.look(func(): return to_global(Vector3(0, 1.3, -1.2)), 0.6)
	if arms != null:
		await arms.lean("second")
	m.look(Vector3(0, 1.25, -1.2), 0.4)
	m.walk(Vector3(0.02, 0, -0.64), 180.0, 0.95)
	await _sleep(0.55)
	# His hands come up beside him and out in front, clear of his chest, and only
	# then in to the crack: back to back, one over the other, palms out.
	var g := {"in": 0.0}           # how far his fingers are in it
	for s in ["l", "r"]:
		var out := 1.0 if s == "l" else -1.0
		m.hand(s, func():
			var x := m.rig.global_transform
			return [x * Vector3(out * 0.27, 1.20 if out > 0.0 else 1.10, 0.36), x.basis * Vector3(-out * 0.25, 0.30, 0.90), x.basis * Vector3(-out * 0.75, -0.65, 0.1), 0.18, Vector3(out * 0.95, -0.45, -0.15)], 0.50 if s == "l" else 0.58, Vector3(out * 0.08, 0.0, 0.05))
	await _sleep(0.44)
	var edge := func(s: float, y: float) -> Array:
		var x: float = s * (_doors.at.x + 0.004)
		return [to_global(Vector3(x - s * 0.014, y, lerpf(-1.085, -1.150, float(g.in)))), Vector3(s * lerpf(0.10, 0.42, float(g.in)), 0.06, -0.92), Vector3(s, 0, -0.18), lerpf(0.10, 0.34, float(g.in)), Vector3(-s * 0.95, -0.42, -0.10)]
	m.hand("l", func(): return edge.call(-1.0, 1.36), 0.52, Vector3(0.0, 0.02, 0.0))
	m.hand("r", func(): return edge.call(1.0, 1.15), 0.60, Vector3(0.0, 0.02, 0.0))
	m.turn("chest", Vector3(5, 0, 0), 0.6)
	await _sleep(0.66)
	# They don't want to. Then they do.
	_to(g, "in", 1.0, 0.45)
	m.foot("r", m.rig.global_transform * Vector3(-0.19, 0, -0.15), m.yaw_now() - 14.0, 0.34, 0.04)
	m.turn("chest", Vector3(10, 7, 0), 0.45)
	m.turn("spine", Vector3(5, 0, 0), 0.45)
	m.sink(Vector3(0, -0.075, -0.03), 0.45)
	m.shiver = 0.003
	_doors.go(Vector3(0.018, 0, 0), 0.5)
	Sfx.play_from("ramp_move", self, Vector3(0, 1.2, -1.2), -14.0, 0.0, 1.35)
	await _sleep(0.65)
	m.shiver = 0.0
	Sfx.play_from("lift_doors", self, Vector3(0, 1.2, -1.2), -4.0, 0.0, 0.75)
	# (his chest goes with it: into the one leaf, then into the other)
	_doors.go(Vector3(0.40, 0, 0), 0.95)
	m.turn("chest", Vector3(6, -9, 0), 0.45)
	m.turn("chest", Vector3(-1, 0, 0), 0.55, 0.45)
	m.turn("spine", Vector3(2, 0, 0), 0.8, 0.2)
	m.sink(Vector3(0, -0.035, 0.03), 0.7, 0.25)
	await _sleep(0.95)
	Sfx.play_from("door_ram", self, Vector3(0, 1.2, -1.2), -14.0, 0.0, 1.2)
	# A bare wall. He leans to it, up and down.
	m.look(Vector3(0.05, 1.95, -1.45), 0.45)
	o.walk(Vector3(-0.74, 0, -0.34), 138.0, 0.9)
	o.look(Vector3(0, 1.4, -1.45), 0.4)
	await _sleep(0.8)
	m.look(Vector3(0, 0.5, -1.4), 0.6)
	m.turn("chest", Vector3(7, 0, 0), 0.7)
	await _sleep(0.8)
	m.look(o.eyes, 0.5)
	o.look(m.eyes, 0.6)
	m.turn("chest", Vector3.ZERO, 0.6)
	await _sleep(0.35)
	# Off the leaves with his hands, and down to his sides on the outside.
	_down_beside(m, "r", 0.0)
	_down_beside(m, "l", 0.14)
	_doors.go(Vector3.ZERO, 1.25, 0.34)
	m.turn("spine", Vector3.ZERO, 0.6)
	m.sink(Vector3.ZERO, 0.6)
	await _sleep(0.52)
	# (his rifle stays in its corner: he needs both hands for the wrist set next)
	_home("second")
	_home("first")
	Sfx.play_from("lift_doors", self, Vector3(0, 1.2, -1.2), -9.0, 0.0, 0.9)
	await _sleep(1.05)
	Sfx.play_from("door_close", self, Vector3(0, 1.2, -1.2), -8.0, 0.0, 0.85)
	_bump(Vector3(0, -0.15, 0))
	await _sleep(0.75)
	_home("second")
	await _sleep(0.9)
	_leave_them()


## An arm that was out before him goes down past his side, not across him, and is his clip's again.
func _down_beside(m: VetLiftMan, s: String, wait := 0.0, secs := 0.46) -> void:
	if wait > 0.0:
		await _sleep(wait)
	var o := 1.0 if s == "l" else -1.0
	m.hand(s, func():
		var b := m.rig.global_basis
		return [m.rig.global_transform * Vector3(o * 0.325, 0.85, 0.11), b * Vector3(-o * 0.05, -0.92, 0.32), b * Vector3(-o, -0.1, 0.1), 0.25, Vector3(o * 0.8, -0.3, -0.6)], secs, Vector3(o * 0.05, 0.0, 0.03))
	await _sleep(secs * 0.8)
	m.let_go(s, 0.45)


## Back to his own spot.
func _home(id: String, secs := 1.3) -> void:
	var m: VetLiftMan = man[id]
	var t: Transform3D = marks[id]
	var yaw := rad_to_deg(t.basis.get_euler().y)
	m.walk(t.origin, yaw, secs)
	m.look(_eyes_of_you if id == "second" else (man.second as VetLiftMan).eyes, 0.7)


func _do_roof(_a: Array) -> void:
	for i in 2:
		_land(i)
		for id in ["first", "second"]:
			var m: VetLiftMan = man[id]
			if how[id] == "stand" or how[id] == "kneel":
				if i == 0:
					m.take(0.12)
				m.jolt(Vector3(0, -1.5 if i == 0 else -0.8, 0) * (1.0 if how[id] == "stand" else 0.4))
				m.look(to_global(Kit.HATCH + Vector3(0.1 * i, 0.2, 0)), 0.32 if id == "first" else 0.42)
				m.turn("chest", Vector3(-7 - 3 * i, 0, 0), 0.5, 0.1)
		if i == 0:
			# (one of them puts a hand up without thinking)
			var f: VetLiftMan = man.first
			if how.first == "stand" and (arms == null or not arms.has("first")):
				var up := func(): return [f.rig.global_transform * Vector3(0.24, 1.70, 0.30), Vector3(0.1, 1, -0.1), f.rig.global_basis * Vector3(0, 0.4, 1), 0.1]
				f.hand("l", up, 0.45, Vector3(0.05, 0, 0.10))
				f.let_go("l", 1.1, 2.3)
			await _sleep(1.55)
	await _sleep(1.7)
	for id in ["first", "second"]:
		var m: VetLiftMan = man[id]
		m.turn("chest", Vector3.ZERO, 0.8)
		m.look((man.second as VetLiftMan).eyes if id == "first" else _eyes_of_you, 0.6)
	await _sleep(0.9)
	_leave_them()


## Something heavy comes down on the hatch, and something of the roof with it.
func _land(i: int) -> void:
	var at := to_global(Kit.HATCH)
	Sfx.play_from("crate_land", self, at, 3.0 - 2.0 * i, 0.0, 0.62 + 0.1 * i)
	Sfx.play_from("hull_hit", self, at, -4.0 - 3.0 * i, 0.0, 0.8)
	_bump(Vector3(0.15 - 0.3 * i, -1.7 + 0.5 * i, 0))
	var way := 1.0 if i == 0 else -1.0
	_hatch.go(Vector3(0.028 * way, -0.030, 0.035 * way), 0.045)
	_hatch.go(Vector3(0.008 * way, -0.012 - 0.004 * i, 0.014 * way), 0.35, 0.05)
	_dust(Kit.HATCH + Vector3(0, -0.03, 0), 46 - 14 * i, Vector2(0.62, 0.70))
	if i == 1:
		_dust(Vector3(0.2, 2.5, -0.4), 16, Vector2(1.6, 1.4))


# ---------------------------------------------------------------- they want in

## [do droids land]        boots on the roof, and they know you're in here
## [do droids cut 120]     they start cutting: that many seconds, on the glass too
## [do droids cut 120 60]  they have been at it for 60 of them
## [do droids clock off]   not on the glass any more (they go on)
## [do droids stop]        the torch goes out
func _droids(w: Array) -> void:
	match String(w[0]) if not w.is_empty() else "land":
		"land":
			for id in ["first", "second"]:
				if how[id] in ["stand", "kneel", "knees"]:
					var m: VetLiftMan = man[id]
					m.take()
					m.look(_up_there.bind(id), 0.35 if id == "first" else 0.5)
			for i in 3:
				var at := Roof.MID + Vector3(0.35 - 0.4 * i, 0.10, 0.25 * (i % 2))
				Sfx.play_from("crate_land", self, at, -3.0 - 2.0 * i, 0.0, 0.7 + 0.1 * i)
				Sfx.play_from("step_b1", self, at, 2.0, 0.05, 0.75)
				_bump(Vector3(0.10 - 0.1 * i, -0.8 + 0.2 * i, 0))
				_dust(at + Vector3(0, -0.15, 0), 26 - 6 * i, Vector2(0.7, 0.4))
				await _sleep(0.55 + 0.12 * i)
				if not is_inside_tree():
					return
			done.emit("droids")
		"cut":
			if roof == null:
				roof = Roof.new()
				add_child(roof)
			roof.begin(float(w[1]) if w.size() > 1 else 120.0, float(w[2]) if w.size() > 2 else 0.0)
			_clock = true
		"clock":
			_clock = w.size() > 1 and w[1] == "on"
			if hud != null and not _clock:
				hud.clock()
		"stop":
			if roof != null:
				roof.stop()


## Where a man looks who has them over his head: up there for the most part,
## now and then at the other one, or at how far the pilot has got.
func _up_there(id: String) -> Vector3:
	var u := fposmod(now - (0.0 if id == "first" else 4.3), 9.6 if id == "first" else 8.2)
	if u > 3.4 and u < 4.7:
		return (man["second" if id == "first" else "first"] as VetLiftMan).eyes()
	if u > 7.0 and u < 8.1:
		return to_global(Kit.HOLE)
	return to_global(Roof.MID + Vector3(0.16 * sin(now * 0.7 + (0.0 if id == "first" else 2.0)), 0.1, 0.1))


func _dust(at: Vector3, n: int, wide: Vector2) -> void:
	var p := GPUParticles3D.new()
	p.amount = n
	p.lifetime = 2.6
	p.one_shot = true
	p.explosiveness = 0.86
	p.visibility_aabb = AABB(Vector3(-2, -3, -2), Vector3(4, 4, 4))
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	m.emission_box_extents = Vector3(wide.x * 0.5, 0.005, wide.y * 0.5)
	m.direction = Vector3.DOWN
	m.spread = 25.0
	m.initial_velocity_min = 0.05
	m.initial_velocity_max = 0.5
	m.gravity = Vector3(0, -0.9, 0)
	m.damping_min = 0.3
	m.damping_max = 0.9
	m.scale_min = 0.5
	m.scale_max = 1.7
	p.process_material = m
	var q := QuadMesh.new()
	q.size = Vector2.ONE * 0.075
	var sm := StandardMaterial3D.new()
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	sm.billboard_keep_scale = true
	sm.albedo_texture = VetKit.puff_tex()
	sm.albedo_color = Color(0.55, 0.40, 0.34, 0.30)
	q.material = sm
	p.draw_pass_1 = q
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.finished.connect(p.queue_free)
	add_child(p)
	p.position = at
	p.restart()
	# ... and the grit in it.
	var g := VetKit.sparks(self, at, Vector3.DOWN, n / 2, 0.5, 0.75, Color(0.22, 0.17, 0.15))
	(g.process_material as ParticleProcessMaterial).emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	(g.process_material as ParticleProcessMaterial).emission_box_extents = m.emission_box_extents


func _gas(w: Array) -> void:
	var off: bool = not w.is_empty() and w[0] == "off"
	if off:
		_gas_on = false
		_gas_to = 0.0
	else:
		if not _gas_on:
			Sfx.play("gas_burst", -14.0, 0.0, 0.8)
		_gas_on = true
	if w.size() > 1:
		gas_level = clampf(float(w[1]), 0.0, 1.0)
		_gas_to = gas_level
		for f: VetHaze in _falls:
			f.level = 0.0 if off else 1.0
		if off:
			_gas_on = false
	if _gas_on and _hiss.is_empty():
		for g: Vector3 in Kit.GRILLES:
			var at := Node3D.new()
			add_child(at)
			at.position = g
			var p := Sfx.loop_at("radio_static", at, -22.0, 2.0, 12.0)
			if p != null:
				p.pitch_scale = 0.62
			_hiss.append(at)
	elif not _gas_on:
		for at: Node in _hiss:
			for p in at.get_children():
				Sfx.fade_out(p, 1.2)
		_hiss.clear()


# ---------------------------------------------------------------- the floor

## on: he keeps at it till the story has the floor open ([do open]).
func _start_cut(secs: float, goes_on := false, gone := 0.0) -> void:
	if _cut.on:
		return
	if _holed >= 2:
		done.emit("cut")
		return
	_cut.ring = _holed
	_cut.secs = maxf(2.0, secs)
	_cut.t = gone
	_cut.goes_on = goes_on
	_cut.start = 0.5 if _holed == 0 else -0.6
	_cut.on = true
	var m: ShaderMaterial = car.floor_mat
	m.set_shader_parameter("ring", [Kit.SMALL, Kit.LARGE][_cut.ring])
	m.set_shader_parameter("start", _cut.start)
	if _spark == null:
		_spark = VetKit.spark_jet(self, Kit.HOLE, Vector3.UP, 70, 1.9, 0.5)
		(_spark.process_material as ParticleProcessMaterial).spread = 55.0
		_star = VetKit.star(self, Kit.HOLE, 0.42, Color("cfe4ff"), false)
	_spark.emitting = true
	# The first time nobody says a word: there is only this. The second time they talk over it.
	_torch_noise = VetTorch.new("torch_below", _spark, -4.0 if _holed == 0 else -9.0, 0.0 if _holed == 0 else 4.0, _holed > 0)
	if gone <= 0.0:
		Sfx.play_from("torch_strike", self, Kit.HOLE, 0.0, 0.04, 1.0, -4.0)
	_groan = 4.5 if _holed == 0 else 12.0
	if how.first == "stand" and how.second == "stand" and _holed == 0 and not _busy:
		_watch_cut()


## They step back from it and look.
func _watch_cut() -> void:
	for id in ["first", "second"]:
		var m: VetLiftMan = man[id]
		var s := -1.0 if id == "first" else 1.0
		m.take()
		m.look(func(): return to_global(_star.position), 0.4)
		m.walk(Vector3(s * 0.80, 0, -0.52), -62.0 * s, 0.9)
		m.turn("chest", Vector3(9, 0, 0), 0.9)


func _make_hole(k: int) -> void:
	_holed = k
	_open_now = 1.0
	_heat = 0.15
	var m: ShaderMaterial = car.floor_mat
	m.set_shader_parameter("gone", [Kit.SMALL, Kit.LARGE][k - 1])
	m.set_shader_parameter("scorch", 1.0)
	m.set_shader_parameter("sweep", 0.0)
	m.set_shader_parameter("heat", _heat)
	(below.node as Node3D).visible = true
	for i in 2:
		(below.rims[i][0] as Node3D).visible = i == k - 1
	var p: VetLiftMan = man.pilot
	p.rig.visible = true
	circles = [[Vector2(Kit.HOLE.x, Kit.HOLE.z), 0.10 if k == 1 else 0.30]]
	(_drain.material_override as ShaderMaterial)
	if k == 2:
		_drain.scale = Vector3(1.7, 1, 1.7)
		_drain.position = Kit.HOLE + Vector3(-0.29, -1.3, -0.29)
		((_lamps.hole) as SpotLight3D).spot_angle = 42.0
		(below.beam as Node3D).scale = Vector3(1.75, 1, 1.75)


func _do_hole(_a: Array) -> void:
	if _holed > 0:
		return
	if _cut.on:
		_cut.t = maxf(_cut.t, _cut.secs - 0.6)
		while _cut.on:
			await _beat
	var p: VetLiftMan = man.pilot
	p.take(0.05)
	p.sink(Vector3(0, -0.50, 0), 0.05)
	p.look(to_global(Kit.HOLE + Vector3(0, 0.8, 0.1)), 0.1)
	_piece_goes(below.plug, Vector3(1.0, 0.1, 0.35))
	_make_hole(1)
	_heat = 1.0
	_open_now = 0.0
	_to(self, "_open_now", 1.0, 0.8)
	_bump(Vector3(0, -0.25, 0))
	await _sleep(0.6)
	var b: VetLiftMan = man.second
	var a: VetLiftMan = man.first
	a.take()
	a.look(to_global(Kit.HOLE + Vector3(0, -0.4, 0)), 0.5)
	await _knees("second", TAKES_AT, TAKES_YAW)
	b.look(to_global(Kit.HOLE + Vector3(0, -0.5, 0)), 0.5)
	b.turn("chest", Vector3(14, 0, 0), 0.7)
	b.turn("spine", Vector3(10, 0, 0), 0.7)
	await _sleep(0.6)


func _piece_goes(n: Node3D, way: Vector3, late := 0.0) -> void:
	n.visible = true
	n.position = Kit.HOLE
	n.rotation = Vector3.ZERO
	_falling.append({"node": n, "t": -late, "way": way, "late": late > 0.0})
	if late <= 0.0:
		Sfx.play_from("floor_gives", self, Kit.HOLE, 0.0, 0.04, 1.0, -1.5)


## Three knocks from below, and three back.
func _do_knock(a: Array) -> void:
	var id := String(a[0]) if not a.is_empty() and man.has(a[0]) else "second"
	var m: VetLiftMan = man[id]
	var o: VetLiftMan = man["first" if id == "second" else "second"]
	for i in 3:
		Sfx.play_from("hammer_metal", self, Kit.HOLE + Vector3(0, -0.1, 0), -2.0, 0.03, 0.72)
		_bump(Vector3(0, 0.10, 0))
		if i == 0:
			for x: VetLiftMan in [m, o]:
				x.take()
				x.look(to_global(Kit.HOLE), 0.35)
		await _sleep(0.42)
	await _sleep(0.55)
	m.look(o.eyes, 0.4)
	o.look(m.eyes, 0.4)
	await _sleep(0.7)
	await _kneel(id)
	var s := "r"
	var at := Kit.HOLE + Vector3(signf(m.rig.position.x) * 0.17, 0, -0.02)
	var hit := {"y": 0.13}
	m.look(func(): return to_global(at), 0.4)
	o.look(func(): return to_global(at), 0.6)
	# (with his knuckles)
	m.hand(s, func(): return [to_global(at + Vector3(0, 0.055 + float(hit.y), 0)), m.rig.global_basis * Vector3(0.25, -0.55, 0.75), m.rig.global_basis * Vector3(0, 0.75, 0.6), 0.95], 0.6, Vector3(0, 0.05, 0.05))
	await _sleep(0.75)
	for i in 3:
		_to(hit, "y", 0.0, 0.13)
		await _sleep(0.13)
		Sfx.play_from("hammer_metal", self, at, -5.0, 0.03, 1.15)
		_to(hit, "y", 0.10, 0.17)
		await _sleep(0.27)
	m.let_go(s, 0.7)
	await _sleep(0.5)


## Down on one knee by the hole, looking at it.
func _kneel(id: String, yaw := INF) -> void:
	var m: VetLiftMan = man[id]
	if how[id] == "kneel":
		return
	if how[id] != "stand":
		await _up(id)
	var s := -1.0 if id == "first" else 1.0
	var to := Vector3(KNEEL_X if s > 0.0 else KNEELS_IN - KNEEL_X, 0, KNEEL_Z)
	var way := float(KNEEL_YAW[1 if s > 0.0 else 0]) if yaw == INF else yaw
	m.turn("chest", Vector3.ZERO, 0.6)
	m.turn("spine", Vector3.ZERO, 0.6)
	if m.rig.position.distance_to(to) > 0.05 or absf(wrapf(m.yaw_now() - way, -180, 180)) > 6.0:
		m.walk(to, way, clampf(m.rig.position.distance_to(to) * 1.6, 0.7, 1.6))
		await _sleep(clampf(m.rig.position.distance_to(to) * 1.6, 0.7, 1.6) + 0.30)
	await _stands(m)
	m._walks = false
	m.base("life/kneel", 0.30, 0.0, 1.2)
	m.foot_free("l", 0.28, 0.16)
	m.foot_free("r", 0.35, 0.95)
	how[id] = "kneel"
	await _sleep(1.55)
	Sfx.play_from("armour_move", self, m.rig.position, -14.0)
	await _sleep(0.55)


## On his feet again, from whatever he's down on.
func _up(id: String) -> void:
	var m: VetLiftMan = man[id]
	m.take()
	var was: String = how[id]
	if was == "stand":
		return
	how[id] = "stand"
	if was == "knees":
		await _rises(m)
		return
	for s in ["l", "r"]:
		m.let_go(s, 0.6)
	for k in ["spine", "chest", "head", "pelvis"]:
		m.turn(k, Vector3.ZERO, 0.7)
	if was == "kneel" or was == "plate":
		m.seat(null, 0.6)
		m.foot_free("l", 0.3)
		m.foot_free("r", 0.3)
		m.rig.play_part("life/kneel", 0.05, 2.35, 0.35, -1.35)
		await _sleep(1.45)
		m.pin("l", 0.25)
		m.pin("r", 0.25)
		await _sleep(0.12)
		m.base(arms.idle(id), 0.6)
		m.walk(m.rig.position, m.yaw_now(), 0.3)
		await _sleep(0.35)
	else:
		m.base("rescue/up_from_back", 0.7, 1.35 / 4.3, 1.25)
		m.seat(null, 0.7)
		m.foot_free("l", 0.6)
		m.foot_free("r", 0.6)
		await _sleep(1.95)
		m.pin("l", 0.3)
		m.pin("r", 0.3)
		m.base(arms.idle(id), 0.8)
		m.walk(m.rig.position, m.yaw_now(), 0.5)
		await _sleep(0.6)


## From both knees: a boot under him, a hand on that knee, and up. `back`: how
## much farther back than usual he does it, for somebody who sits before him.
func _rises(m: VetLiftMan, s := "l", back := 0.0) -> void:
	var here := m.rig.global_transform
	var yaw := m.yaw_now()
	var o := 1.0 if s == "l" else -1.0
	var other := "r" if s == "l" else "l"
	m.gives = 1.0
	m.splay.go(STANDS, 1.5)
	m.turn("pelvis", Vector3(4, 0, 0), 0.5)
	m.seat(Vector3(0, 0.52, -0.02 - back), 0.5)
	m.foot(s, here * Vector3(o * 0.13, 0, 0.16 - back), yaw + 6.0 * o, 0.50, 0.09)
	m.let_go(other, 0.6)
	await _sleep(0.30)
	m.hand(s, func():
		var k: Vector3 = m.seen.get(s + "_knee", here * Vector3(o * 0.12, 0.5, 0.3))
		return [k + here.basis * Vector3(o * 0.01, 0.055, -0.04), here.basis * Vector3(-o * 0.35, -0.35, 0.85), Vector3(0, -1, -0.25), 0.35, Vector3(o * 0.85, 0.1, -0.5)], 0.45, Vector3(o * 0.03, 0.06, 0.0))
	await _sleep(0.34)
	m.turn("chest", Vector3(14, 0, 0), 0.45)
	m.turn("spine", Vector3(13, 0, 0), 0.45)
	m.seat(Vector3(0.0, 0.80, 0.08 - back), 0.70)
	await _sleep(0.40)
	Sfx.play_from("armour_move", self, m.rig.position, -12.0)
	# (well up off the floor: it comes from on its toes, and they went through it)
	m.foot(other, here * Vector3(-o * 0.12, 0, 0.04 - back * 0.5), yaw - 6.0 * o, 0.46, 0.12)
	m.let_go(s, 0.55, 0.15)
	await _sleep(0.32)
	m.seat(null, 0.55)
	for k in ["pelvis", "spine", "chest", "head"]:
		m.turn(k, Vector3.ZERO, 0.7)
	await _sleep(0.55)
	m.walk(m.rig.position, m.yaw_now(), 0.3)
	await _sleep(0.2)


# ---------------------------------------------------------------- the packs

func _have_pack(i: int) -> Kit.Pack:
	while packs.size() <= i:
		var p := Kit.pack(self)
		p.show(false)
		p.tuck = 1.0
		for s in ["l", "r"]:
			p.fold[s] = 1.0
		packs.append(p)
		carries.append(Kit.Thing.new(p.node))
	return packs[i]


func _pack_rest(i: int) -> Transform3D:
	var at: Vector3 = [PACK_1, PACK_2][i]
	return global_transform * Transform3D(Basis(Vector3.UP, deg_to_rad([228.0, 214.0][i])), at + Vector3(0, 0.0, 0.0))


## A palm on the side of a pack, as he has it before him: whichever way it's turned.
func _on_pack(m: VetLiftMan, i: int, s: String, high := 0.27, grip := 0.30) -> Callable:
	var t: Kit.Thing = carries[i]
	return func():
		var out := m.rig.global_basis.x.normalized() * (1.0 if s == "l" else -1.0)
		var x := t.now
		var wide := absf(out.dot(x.basis.x.normalized())) * 0.136 + absf(out.dot(x.basis.z.normalized())) * 0.120
		var mid := x * Vector3(0, high, -0.115)
		var ahead := m.rig.global_basis.z.normalized()
		return [mid + out * wide, (ahead * 0.85 + Vector3(0, -0.15, 0) - out * 0.2).normalized(), -out, grip, Vector3(0.75 if s == "l" else -0.75, -0.65, -0.25)]


## A palm under a pack, his fingers towards what he holds it out to.
func _under_pack(m: VetLiftMan, i: int, s: String) -> Callable:
	var t: Kit.Thing = carries[i]
	var out := 1.0 if s == "l" else -1.0
	return func():
		var b := m.rig.global_basis
		return [t.now * Vector3(0, -0.012, -0.125) + b * Vector3(out * 0.082, 0, 0), b * Vector3(-out * 0.10, 0.12, 0.98), Vector3(0, 1, 0), 0.14, Vector3(out * 0.90, -0.60, -0.20)]


## A fist round the grip on its top, the pack hanging from it.
func _by_grip(m: VetLiftMan, i: int, s: String) -> Callable:
	var t: Kit.Thing = carries[i]
	var out := 1.0 if s == "l" else -1.0
	return func():
		var b := m.rig.global_basis
		var over := t.now.basis.z.normalized()
		return [t.now * Vector3(0, 0.452, -0.115), (over + Vector3(0, -0.45, 0)).normalized(), Vector3(0, -1, 0) - over * 0.4, 0.72, Vector3(out * 0.90, -0.10, -0.40)]


## The pilot pushes one up through the hole, straight up the middle of it, out
## of his own way. Second is on his knees over it: he has it by its sides, up
## it goes till it's clear of the edge, then to his chest, and by the grip on
## its top he sets it down beside him.
func _do_pack(a: Array) -> void:
	var i := clampi(int(a[0]) - 1 if not a.is_empty() else 0, 0, 1)
	if _holed == 0:
		await _do_hole([])
	var pk := _have_pack(i)
	var t: Kit.Thing = carries[i]
	var p: VetLiftMan = man.pilot
	var m: VetLiftMan = man.second
	var o: VetLiftMan = man.first
	if how.second != "knees":
		await _knees("second", TAKES_AT, TAKES_YAW)
	# (over his head there isn't room for that and for him: he stands back from under it)
	var under: Vector3 = p.rig.position
	p.take(0.2)
	p.walk(Vector3(Kit.HOLE.x, under.y, Kit.HOLE.z + 0.36), 180.0, 0.6)
	p.look(to_global(Kit.HOLE + Vector3(0, 0.6, 0.05)), 0.4)
	m.look(to_global(Kit.HOLE + Vector3(0, -0.4, 0)), 0.5)
	await _sleep(0.62)
	# It comes up out of the dark on his two hands: as far as they go.
	var lift := {"y": -1.20, "turn": 1.0, "z": 0.114}
	var on_hands := func():
		return global_transform * Transform3D(Basis(Vector3.UP, deg_to_rad(TAKES_YAW + 9.0 * float(lift.turn))), Kit.HOLE + Vector3(0.0, float(lift.y), 0.0)) * Transform3D(Basis.IDENTITY, Vector3(0, 0, float(lift.z)))
	t.put(on_hands.call())
	t.aim = on_hands
	pk.show(true)
	for s in ["l", "r"]:
		var out := 1.0 if s == "l" else -1.0
		p.hand(s, func():
			var x := t.now
			return [x * Vector3(0, -0.012, -0.115) + Vector3(-out * 0.085, 0, 0.02), Vector3(0, 0.25, -0.95), Vector3(0, 1, 0), 0.12, Vector3(out * 0.9, -0.5, 0.1)], 0.50, Vector3(out * 0.12, 0, 0.10))
	_to(lift, "y", -0.085, 1.75)
	_to(lift, "turn", 0.0, 1.75)
	Sfx.play_from("drag_body", self, Kit.HOLE, -7.0, 0.0, 1.25)
	m.look(func(): return t.now * Vector3(0, 0.30, -0.1), 0.5)
	o.take()
	o.look(func(): return t.now * Vector3(0, 0.30, 0), 0.6)
	# He's on his way down to it before it's there, his hands apart for it.
	m.gives = 0.45
	m.turn("pelvis", Vector3(10, 0, 0), 0.9)
	m.turn("spine", Vector3(9, 0, 0), 0.9)
	m.turn("chest", Vector3(8, 0, 0), 0.9)
	for s in ["l", "r"]:
		var out := 1.0 if s == "l" else -1.0
		m.hand(s, func(): return [m.rig.global_transform * Vector3(out * 0.27, 0.42, 0.40), m.rig.global_basis * Vector3(-out * 0.1, -0.25, 0.95), m.rig.global_basis * Vector3(-out, -0.1, 0.1), 0.12, Vector3(out * 0.95, -0.35, -0.35)], 0.8 if s == "l" else 0.92, Vector3(out * 0.05, 0.10, 0.02))
	await _sleep(1.30)
	Sfx.play_from("hit_metal", self, Kit.HOLE, -17.0, 0.0, 1.3)
	# (its belt sticks out in front at the bottom: that has to come through the middle)
	_to(lift, "z", 0.015, 0.45)
	# Both his hands to it, and he has it by the sides.
	m.seat(Vector3(0, 0.44, 0.0), 0.7)
	m.turn("pelvis", Vector3(18, 0, 0), 0.7)
	m.turn("spine", Vector3(15, 0, 0), 0.7)
	m.turn("chest", Vector3(11, 0, 0), 0.7)
	m.hand("l", _on_pack(m, i, "l", 0.29, 0.34), 0.55, Vector3(0.05, 0.0, 0.0))
	m.hand("r", _on_pack(m, i, "r", 0.27, 0.34), 0.62, Vector3(-0.05, 0.0, 0.0))
	await _sleep(0.68)
	Sfx.play_from("rack_grab", self, Kit.HOLE, -13.0, 0.0, 0.9)
	await _sleep(0.10)
	# Up, with his back in it: first it has to be out of the hole.
	Sfx.play_from("drag_body", self, Kit.HOLE, -10.0, 0.0, 1.45)
	_to(lift, "y", 0.27, 0.95)
	p.let_go("l", 0.7, 0.12)
	p.let_go("r", 0.7, 0.18)
	m.seat(Vector3(0, 0.47, -0.05), 1.1)
	m.turn("pelvis", Vector3(8, 0, 0), 1.2)
	m.turn("spine", Vector3(6, 0, 0), 1.2)
	m.turn("chest", Vector3(5, 0, 0), 1.2)
	await _sleep(0.76)
	# Then to his chest.
	var his := {"y": 0.42, "z": 0.500, "turn": 0.0, "x": 0.0, "tip": 0.0}
	var before := func() -> Transform3D:
		return m.rig.global_transform * Transform3D(Basis(Vector3.UP, deg_to_rad(float(his.turn))) * Basis(Vector3.RIGHT, deg_to_rad(float(his.tip))), Vector3(float(his.x), float(his.y), float(his.z)))
	t.go(before, 0.80, Vector3(0, 0.03, 0))
	m.turn("pelvis", Vector3(3, 0, 0), 0.8)
	m.turn("spine", Vector3(0, 0, 0), 0.8)
	m.turn("chest", Vector3(-3, 0, 0), 0.8)
	p.walk(under, 180.0, 0.9)
	await _sleep(0.85)
	Sfx.play_from("armour_move", self, m.rig.position + Vector3(0, 0.8, 0), -14.0)
	# Round to his right with it before him ...
	_to(his, "x", -0.30, 0.65)
	_to(his, "z", 0.46, 0.65)
	_to(his, "y", 0.40, 0.65)
	_to(his, "turn", -38.0, 0.65)
	m.turn("pelvis", Vector3(3, -8, 0), 0.7)
	m.turn("spine", Vector3(4, -13, 0), 0.7)
	m.turn("chest", Vector3(4, -16, 0), 0.7)
	m.look(to_global(_pack_rest(i).origin), 0.5)
	await _sleep(0.32)
	# ... his right hand over to the grip on its top, and down at his side.
	m.hand("r", _by_grip(m, i, "r"), 0.38, Vector3(-0.05, 0.08, 0.0))
	await _sleep(0.42)
	var rest := _pack_rest(i)
	m.hand("l", func(): return [m.rig.global_transform * Vector3(0.10, 0.50, 0.40), m.rig.global_basis * Vector3(-0.35, -0.3, 0.88), m.rig.global_basis * Vector3(-0.6, -0.8, 0), 0.2, Vector3(0.95, -0.35, -0.2)], 0.45, Vector3(0.05, 0.05, 0.03))
	t.go(func(): return rest, 1.05, Vector3(0, 0.10, 0))
	m.gives = 0.9
	m.turn("pelvis", Vector3(9, -14, 0), 1.0)
	m.turn("spine", Vector3(14, -18, 0), 1.0)
	m.turn("chest", Vector3(12, -22 if i == 0 else -12, 0), 1.0)
	m.seat(Vector3(0, 0.44, -0.02), 1.0)
	await _sleep(1.0)
	Sfx.play_from("crate_land", self, t.now.origin, -15.0, 0.0, 1.35)
	await _sleep(0.16)
	m.gives = 1.0
	m.look(to_global(Kit.HOLE + Vector3(0, -0.3, 0)), 0.5)
	m.seat(Vector3(0, 0.46, -0.05), 0.8)
	for k in ["pelvis", "spine", "chest"]:
		m.turn(k, Vector3(3, 0, 0), 0.9)
	_on_thighs(m, 0.75)
	o.look(m.eyes, 0.5)
	p.leave(0.5)
	await _sleep(0.60)


## Hands on his thighs, a man on his knees who waits for what's next.
func _on_thighs(m: VetLiftMan, secs := 0.7) -> void:
	for s in ["l", "r"]:
		var o := 1.0 if s == "l" else -1.0
		m.hand(s, func():
			var k: Vector3 = m.seen.get(s + "_knee", m.rig.global_position)
			var h: Vector3 = m.seen.get(s + "_hip", m.rig.global_position + Vector3(0, 0.5, 0))
			var b := m.rig.global_basis
			return [h.lerp(k, 0.62) + b * Vector3(o * 0.02, 0.080, 0.012), ((k - h).normalized() + b * Vector3(-o * 0.45, 0, 0)).normalized(), b * Vector3(-o * 0.10, -1, -0.15), 0.22, Vector3(o * 0.95, -0.2, -0.4)], secs if s == "l" else secs + 0.12, Vector3(o * 0.03, 0.05, 0.03))


## Down on both knees at a place, one after the other.
func _knees(id: String, root: Vector3, yaw: float) -> void:
	var m: VetLiftMan = man[id]
	if how[id] == "knees":
		m.shift(root, yaw, 0.6)
		return
	if how[id] != "stand":
		await _up(id)
	if arms != null and arms.has(id):
		await arms.lean(id)
	for k in ["pelvis", "spine", "chest"]:
		m.turn(k, Vector3.ZERO, 0.6)
	var secs := clampf(m.rig.position.distance_to(root) * 1.6, 0.6, 1.5)
	m.walk(root, yaw, secs)
	await _sleep(secs + 0.15)
	await _stands(m)
	m._walks = false
	how[id] = "knees"
	m.splay.go(KNEELS, 0.4)
	var here := global_transform * Transform3D(Basis(Vector3.UP, deg_to_rad(yaw)), root)
	m.foot("r", here * Vector3(-0.12, 0, -0.37), yaw - 7.0, 0.52, 0.04, 56.0)
	m.seat(Vector3(0, 0.55, -0.04), 0.72)
	m.turn("chest", Vector3(9, 0, 0), 0.6)
	m.turn("spine", Vector3(6, 0, 0), 0.6)
	await _sleep(0.58)
	Sfx.play_from("armour_move", self, m.rig.position, -12.0)
	m.foot("l", here * Vector3(0.12, 0, -0.39), yaw + 7.0, 0.50, 0.04, 56.0)
	m.seat(Vector3(0, 0.46, -0.05), 0.6)
	_on_thighs(m, 0.7)
	await _sleep(0.62)
	Sfx.play_from("body_fall", self, m.rig.position, -22.0, 0.0, 1.3)


## The mesh he had on him all along takes over from the one that was carried.
func _on_his_back(id: String, i: int) -> void:
	var m: VetLiftMan = man[id]
	_respirator_on(m.rig, true)
	packs[i].node.visible = false


# ---------------------------------------------------------------- yours

## In front of you, a little to a side: where a man stands who's busy with you.
func _before_you(far := 0.60, aside := 0.0) -> Vector3:
	var y := to_local(_eyes_of_you())
	var to := Vector3(0, 0, -0.3) - Vector3(y.x, 0, y.z)
	to.y = 0.0
	var way := to.normalized() if to.length() > 0.2 else Vector3(0, 0, -1)
	return Vector3(y.x, 0, y.z) + way * far + way.cross(Vector3.UP) * -aside


func _do_wear(a: Array) -> void:
	var who := String(a[0]) if not a.is_empty() else "you"
	if who == "you":
		await _wear_you()
	else:
		await _wear(who)


func _wear_you() -> void:
	var pk := _have_pack(0)
	var t: Kit.Thing = carries[0]
	if not pk.node.visible:
		t.put(_pack_rest(0))
		pk.show(true)
	var m: VetLiftMan = man.second
	var o: VetLiftMan = man.first
	await _up("second")
	# He has it up and is in front of you before you can argue.
	m.look(func(): return t.now * Vector3(0, 0.3, 0), 0.35)
	var by := t.now.origin
	by = to_local(by)
	var from := Vector3(clampf(by.x + 0.16, -0.7, 0.80), 0, by.z + 0.42)
	m.walk(from, rad_to_deg(atan2(by.x - from.x, by.z - from.z)), 0.75)
	await _sleep(0.45)
	m.hand("l", _on_pack(m, 0, "l"), 0.6, Vector3(0, 0, 0.05))
	m.hand("r", _on_pack(m, 0, "r"), 0.6, Vector3(0, 0, 0.05))
	m.sink(Vector3(0, -0.34, -0.06), 0.6)
	m.turn("chest", Vector3(26, 0, 0), 0.6)
	m.turn("spine", Vector3(18, 0, 0), 0.6)
	await _sleep(0.68)
	Sfx.play_from("rack_grab", self, by, -10.0, 0.0, 0.85)
	# (up clear of him first, and to his chest once that's out of the way)
	var near := {"y": 0.84, "z": 0.45}
	var held := func():
		return m.rig.global_transform * Transform3D(Basis(Vector3.UP, PI), Vector3(0, float(near.y), float(near.z)))
	t.go(held, 0.75, Vector3(0, 0.05, 0))
	_to(near, "y", 0.93, 0.95)
	_to(near, "z", 0.29, 0.95)
	m.sink(Vector3.ZERO, 0.7)
	m.turn("chest", Vector3(-4, 0, 0), 0.7)
	m.turn("spine", Vector3.ZERO, 0.7)
	await _sleep(0.40)
	m.look(_eyes_of_you, 0.5)
	o.take()
	o.look(_eyes_of_you, 0.6)
	var spot := _before_you(0.53, 0.03)
	var y := to_local(_eyes_of_you())
	m.walk(Vector3(lerpf(m.rig.position.x, spot.x, 0.5) + 0.32, 0, lerpf(m.rig.position.z, spot.z, 0.45)), 6.0, 0.8)
	await _sleep(0.50)
	m.walk(spot, rad_to_deg(atan2(y.x - spot.x, y.z - spot.z)), 0.85)
	await _sleep(0.70)
	# Round you with it, over your shoulder and out of your sight.
	var behind := func():
		var e := _you()
		var flat := Vector3(spot.x - y.x, 0, spot.z - y.z).normalized()
		return Transform3D(Basis.looking_at(-flat, Vector3.UP), e.origin - flat * 0.10 + Vector3(0, -0.55, 0))
	t.go(behind, 0.95, Vector3(0.44, 0.10, 0))
	m.look(_eyes_of_you, 0.3)
	m.turn("chest", Vector3(4, 0, 0), 0.6)
	# (his hands go round your neck with it, as far as they go)
	var round_you := func(out: float, at: Vector3, fingers: Vector3, palm: Vector3) -> Array:
		var e := _you()
		var flat := Basis(Vector3.UP, atan2(-e.basis.z.x, -e.basis.z.z) + PI)
		return [e.origin + flat * Vector3(out * at.x, at.y, at.z), flat * Vector3(out * fingers.x, fingers.y, fingers.z), flat * Vector3(out * palm.x, palm.y, palm.z), 0.45, Vector3(0.9 * out, -0.35, 0.0)]
	m.hand("r", round_you.bind(-1.0, Vector3(0.22, -0.20, -0.06), Vector3(-0.2, 0.1, 0.9), Vector3(-0.9, -0.2, 0.0)), 0.55)
	m.hand("l", round_you.bind(1.0, Vector3(0.22, -0.20, -0.06), Vector3(-0.2, 0.1, 0.9), Vector3(-0.9, -0.2, 0.0)), 0.62)
	await _sleep(0.72)
	pk.show(false)
	Sfx.play("job_cloth", -10.0)
	Sfx.play("shell_in", -8.0, 0.0, 0.8)
	_bump(Vector3(0, -0.45, 0))
	# They come back from behind you with a tube each. Left. Right.
	for s in ["l", "r"]:
		_you_tube(s)
	await _sleep(0.12)
	for s in ["l", "r"]:
		var hs := "r" if s == "l" else "l"
		var out := -1.0 if s == "l" else 1.0
		_you_at[s] = func():
			var l: Basis = m.seen.get(hs + "_lie", Basis.IDENTITY)
			return [m.palm(hs) + l.z * 0.035 - l.y * 0.022, l.z]
		_you_held[s] = 1.0
		(_you_tubes[s] as Node3D).visible = true
		m.hand(hs, round_you.bind(out, Vector3(0.235, -0.150, -0.215), Vector3(-0.35, 0.25, 0.75), Vector3(-0.85, 0.1, -0.4)), 0.50 if s == "l" else 0.66)
	await _sleep(0.55)
	for s in ["l", "r"]:
		var hs := "r" if s == "l" else "l"
		var out := -1.0 if s == "l" else 1.0
		m.look(func(): return _you() * Vector3(out * 0.10, -0.10, 0), 0.3)
		await _sleep(0.16)
		m.hand(hs, round_you.bind(out, Vector3(0.165, -0.145, -0.150), Vector3(-0.35, 0.05, 0.92), Vector3(-0.9, 0.15, -0.2)), 0.42)
		await _sleep(0.44)
		_click(_you() * Vector3(out * 0.12, -0.1, 0.0), out)
		_you_fit[s] = 0.0
		_to(_you_fit, s, 1.0, 0.16)
		_to(_you_held, s, 0.0, 0.16)
		_bump(Vector3(0.16 * -out, -0.10, 0))
		await _sleep(0.24)
		m.let_go(hs, 0.9)
	m.look(_eyes_of_you, 0.4)
	_you_wear = true
	m.turn("chest", Vector3.ZERO, 0.8)
	await _sleep(0.55)
	m.look(_eyes_of_you, 0.4)
	m.turn("head", Vector3(9, 0, 0), 0.28)
	m.turn("head", Vector3.ZERO, 0.4, 0.3)
	await _sleep(0.5)
	m.walk(Vector3(0.50, 0, 0.14), -10.0, 0.8)
	await _sleep(0.5)
	_home("second", 1.0)
	await _sleep(1.0)
	_leave_them()


func _click(at: Vector3, _side := 0.0) -> void:
	Sfx.play_from("shell_in", self, at, -3.0, 0.03, 1.5)
	Sfx.play_from("module_fit", self, at, -9.0, 0.03, 1.35)


func _you_tube(s: String) -> void:
	if not _you_tubes.has(s):
		_you_tubes[s] = Kit.tube(self, 0.0165)
		(_you_tubes[s] as Node3D).visible = false
		# (you throw no shadow, so they don't either)
		(_you_tubes[s] as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _you_have_it() -> void:
	for s in ["l", "r"]:
		_you_tube(s)
		_you_fit[s] = 1.0
		(_you_tubes[s] as Node3D).visible = true
	_you_wear = true


## Your own two tubes, at the edge of what you see: from behind you, round, and
## into your helmet under your chin.
func _lay_yours() -> void:
	if _you_tubes.is_empty():
		return
	var cam := get_viewport().get_camera_3d()
	var mine := cam != null and not _fixed(cam)
	for s in _you_tubes:
		var n: MeshInstance3D = _you_tubes[s]
		var on: bool = _you_fit[s] > 0.0 or _you_held[s] > 0.0
		n.visible = mine and on
		if not n.visible:
			continue
		var out := -1.0 if s == "l" else 1.0
		var e := cam.global_transform.orthonormalized() * Transform3D(Basis.IDENTITY, Vector3(cam.h_offset, cam.v_offset, 0) * 0.5)
		var line := []
		for q: Vector3 in [Vector3(0.150, -0.02, 0.10), Vector3(0.176, 0.000, 0.03), Vector3(0.192, -0.012, -0.03), Vector3(0.196, -0.036, -0.085), Vector3(0.186, -0.066, -0.128), Vector3(0.166, -0.096, -0.158), Vector3(0.140, -0.122, -0.170), Vector3(0.112, -0.143, -0.166), Vector3(0.086, -0.158, -0.150)]:
			line.append(e * Vector3(q.x * out, q.y, q.z))
		var h: float = _you_held[s]
		if h > 0.0 and (_you_at[s] as Callable).is_valid():
			var to: Array = (_you_at[s] as Callable).call()
			var a: Vector3 = line[0]
			var b: Vector3 = to[0]
			for i in 9:
				line[i] = (line[i] as Vector3).lerp(a.bezier_interpolate(a + e.basis * Vector3(out * 0.10, 0.03, -0.10), b - (to[1] as Vector3) * 0.10, b, i / 8.0), h)
		(n.material_override as ShaderMaterial).set_shader_parameter("p", PackedVector3Array(line))


# ---------------------------------------------------------------- his

## The other one puts it on him: turns him round, lifts it on, turns him back,
## left tube, right tube, and holds them till they click.
func _wear(who: String) -> void:
	if not who in ["first", "second"]:
		return
	mate = who
	lost = "second" if who == "first" else "first"
	var i := 1
	var pk := _have_pack(i)
	var t: Kit.Thing = carries[i]
	if not pk.node.visible:
		t.put(_pack_rest(i))
		pk.show(true)
	var w: VetLiftMan = man[mate]
	var g: VetLiftMan = man[lost]
	# (nobody sets off before he's up: his boots slid along with him)
	var up := {"yes": false}
	var gets_up := func() -> void:
		await _up(mate)
		up.yes = true
	gets_up.call()
	await _up(lost)
	await _sleep(0.05)
	# The one who's to wear it goes to a side by himself, the other one to the pack.
	var ws := signf(w.rig.position.x) if absf(w.rig.position.x) > 0.1 else (1.0 if mate == "second" else -1.0)
	var gs := signf(g.rig.position.x) if absf(g.rig.position.x) > 0.1 else -ws
	if ws == gs and absf(w.rig.position.x) < absf(g.rig.position.x):
		ws = -gs
		while not up.yes:
			await _beat
		await _go(mate, [Vector3(gs * 0.30, 0, 0.36), Vector3(ws * 0.34, 0, 0.34)], Vector3(ws * 0.74, 0, -0.52), -90.0 * ws)
	side = ws
	_seats()
	var wx := ws * 0.74
	var z := -0.56
	w.look(g.eyes, 0.4)
	var to_his_side := func() -> void:
		while not up.yes:
			await _beat
		w.walk(Vector3(wx, 0, z), -90.0 * ws, 0.8)
	to_his_side.call()
	var gx := gs * 0.42
	g.look(func(): return t.now * Vector3(0, 0.3, 0), 0.4)
	g.walk(Vector3(gx, 0, z - 0.06), -90.0 * gs, 0.8)
	await _sleep(0.62)
	g.sink(Vector3(0, -0.36, -0.08), 0.6)
	g.turn("chest", Vector3(24, 0, 0), 0.6)
	g.turn("spine", Vector3(20, 0, 0), 0.6)
	g.hand("l", _on_pack(g, i, "l"), 0.62, Vector3(0.06, 0, 0.05))
	g.hand("r", _on_pack(g, i, "r"), 0.62, Vector3(-0.06, 0, 0.05))
	await _sleep(0.70)
	Sfx.play_from("rack_grab", self, t.now.origin, -10.0, 0.0, 0.85)
	var held := func():
		return g.rig.global_transform * Transform3D(Basis.IDENTITY, Vector3(0, 0.86, 0.47))
	t.go(held, 0.90, Vector3(0, 0.03, 0))
	g.sink(Vector3.ZERO, 0.85)
	g.turn("chest", Vector3(-5, 0, 0), 0.85)
	g.turn("spine", Vector3(-2, 0, 0), 0.85)
	w.turn("head", Vector3(0, 14, 0), 0.3)
	w.turn("head", Vector3(0, -12, 0), 0.35, 0.3)
	w.turn("head", Vector3.ZERO, 0.35, 0.65)
	await _sleep(0.75)
	g.look(w.eyes, 0.4)
	# (as far from him as it takes to have it between them)
	var by := func(far: float, secs: float) -> void: g.walk(Vector3(wx - ws * far, 0, z), 90.0 * ws, secs)
	by.call(0.94, 1.1 if gs == ws else 0.85)
	await _sleep(0.75 if gs == ws else 0.45)
	# A nod at it, and the other one turns his back to him.
	g.turn("head", Vector3(11, 0, 0), 0.22)
	g.turn("head", Vector3.ZERO, 0.35, 0.24)
	await _sleep(0.30)
	w.look_free(0.4)
	w.walk(Vector3(wx, 0, z), 90.0 * ws, 1.05)
	w.turn("chest", Vector3(5, 0, 0), 0.6)
	Sfx.play_from("armour_move", self, w.rig.position, -8.0)
	for s in ["l", "r"]:
		g.hand(s, _under_pack(g, i, s), 0.60 if s == "l" else 0.50, Vector3(0.05 if s == "l" else -0.05, -0.03, 0))
	# (not before he's right round: it would swing out to the side after his back)
	await _sleep(1.15)
	await _put_on(g, w, i, ws, by)
	# He turns him back round.
	w.walk(Vector3(wx, 0, z), -90.0 * ws, 1.05)
	w.look(g.eyes, 0.8)
	await _sleep(0.85)
	by.call(0.53, 0.5)
	await _sleep(0.35)
	# Left tube. Right tube.
	for s in ["l", "r"]:
		await _tube_in(g, w, pk, s)
	await _sleep(0.55)
	for s in ["l", "r"]:
		_down_beside(g, s, 0.0 if s == "r" else 0.15, 0.75)
	g.turn("chest", Vector3.ZERO, 0.8)
	how[lost] = "stand"
	_named()
	await _sleep(0.5)


## Onto his back like any rucksack: he reaches back for it, one arm through a
## strap, it swings round to the other side, the other arm, up, and it sits.
## The arm that's away from you goes first.
func _put_on(g: VetLiftMan, w: VetLiftMan, i: int, ws: float, by: Callable) -> void:
	var pk: Kit.Pack = packs[i]
	var t: Kit.Thing = carries[i]
	var a := "l" if ws > 0.0 else "r"
	var c := "r" if a == "l" else "l"
	var f := 1.0 if a == "l" else -1.0
	pk.worn = w
	if not w.after.has(_settle):
		w.after.append(_settle)
	# Where it is, off from where it's worn, and how far round the first shoulder it has swung.
	var d := {"x": f * 0.02, "y": -0.24, "z": -0.42, "round": 0.0}
	var on := func() -> Transform3D:
		var pin := Vector3(f * 0.17, 1.40, 0.0)
		var chest := w.rig.bone_moved("chest")
		return chest * Transform3D(Basis(Vector3.UP, -f * deg_to_rad(float(d.round))), pin + Vector3(float(d.x), float(d.y), float(d.z))) * Transform3D(Basis.IDENTITY, pk.off - pin)
	# A hand back to where the strap is held out for it, and out in front on that strap once it's through.
	var back := func(o: float, y: float) -> Array:
		var x := w.rig.global_transform
		return [x * Vector3(o * 0.255, y, -0.335), x.basis * Vector3(-o * 0.04, -0.42, -0.90), x.basis * Vector3(-o, 0.05, -0.05), 0.16, Vector3(o * 0.80, 0.35, -0.10)]
	var on_strap := func(o: float) -> Array:
		return [w.on_him("chest", Vector3(o * 0.118, 1.315, 0.190)), w.way_on_him("chest", Vector3(-o * 0.80, 0.50, 0.10)), w.way_on_him("chest", Vector3(-o * 0.10, -0.05, -1.0)), 0.62, Vector3(o * 0.95, -0.55, -0.10)]
	var ready := func(s: String, secs: float) -> void:
		_to(pk.fold, s, 0.0, secs)
		pk.loop[s] = 1.0
	# The first arm.
	w.turn("chest", Vector3(9, f * 9, 0), 0.6)
	w.turn("head", Vector3(8, f * 34, 0), 0.5)
	t.go(on, 0.80)
	ready.call(a, 0.55)
	_to(pk, "tuck", 0.0, 0.8)
	w.hand(a, back.bind(f, 1.08), 0.72, Vector3(f * 0.10, 0.02, -0.02))
	await _sleep(0.72)
	by.call(0.76, 0.9)
	_to(d, "z", -0.13, 0.85)
	_to(d, "y", -0.065, 0.85)
	_to(d, "round", 26.0, 0.85)
	Sfx.play_from("job_cloth", self, w.rig.position + Vector3(0, 1.3, 0), -9.0)
	await _sleep(0.50)
	ready.call(c, 0.35)
	w.turn("head", Vector3(8, -f * 34, 0), 0.6)
	w.turn("chest", Vector3(9, -f * 8, 0), 0.7)
	w.hand(a, func(): return [w.rig.global_transform * Vector3(f * 0.43, 1.16, 0.02), w.rig.global_basis * Vector3(f * 0.15, -0.70, 0.70), w.rig.global_basis * Vector3(-f, -0.2, 0), 0.25, Vector3(f * 0.9, 0.1, -0.5)], 0.42, Vector3(f * 0.05, 0, 0))
	_to(pk.loop, a, 0.0, 0.85)
	await _sleep(0.38)
	w.hand(a, on_strap.bind(f), 0.52, Vector3(f * 0.04, 0, 0.09))
	# The second one.
	w.hand(c, back.bind(-f, 1.17), 0.62, Vector3(-f * 0.10, 0.02, -0.02))
	await _sleep(0.66)
	_to(pk, "drape", 1.0, 0.75)
	by.call(0.64, 0.8)
	_to(d, "round", 0.0, 0.75)
	_to(d, "x", 0.0, 0.75)
	_to(d, "z", -0.035, 0.75)
	_to(d, "y", -0.045, 0.75)
	Sfx.play_from("job_cloth", self, w.rig.position + Vector3(0, 1.3, 0), -9.0, 0.0, 0.92)
	await _sleep(0.30)
	w.hand(c, func(): return [w.rig.global_transform * Vector3(-f * 0.43, 1.16, 0.02), w.rig.global_basis * Vector3(-f * 0.15, -0.70, 0.70), w.rig.global_basis * Vector3(f, -0.2, 0), 0.25, Vector3(-f * 0.9, 0.1, -0.5)], 0.42, Vector3(-f * 0.05, 0, 0))
	w.turn("head", Vector3(4, 0, 0), 0.6)
	w.turn("chest", Vector3(12, 0, 0), 0.5)
	_to(pk.loop, c, 0.0, 0.75)
	await _sleep(0.38)
	w.hand(c, on_strap.bind(-f), 0.48, Vector3(-f * 0.04, 0, 0.09))
	await _sleep(0.30)
	# Up, and it sits: it goes the last bit with a jerk of his shoulders.
	w.jolt(Vector3(0, 0.45, 0))
	_to(d, "z", 0.0, 0.24)
	_to(d, "y", 0.0, 0.24)
	await _sleep(0.24)
	w.jolt(Vector3(0, -0.75, 0))
	w.turn("chest", Vector3(1, 0, 0), 0.5)
	Sfx.play_from("armour_swap", self, w.rig.position + Vector3(0, 1.2, 0), -4.0)
	await _sleep(0.05)
	_on_his_back(mate, i)
	# The straps: the other one's hands on his shoulders, his own pull them down.
	for s in ["l", "r"]:
		var out := 1.0 if s == "l" else -1.0
		g.hand(s, func(): return [w.on_him("chest", Vector3(out * 0.125, 1.520, -0.02)), Vector3(ws * 0.9, 0.1, 0), Vector3(0, -1, 0), 0.25, Vector3(out * 0.85, -0.5, -0.2)], 0.72, Vector3(out * 0.06, 0.05, -0.05))
		w.hand(s, func(): return [w.on_him("chest", Vector3(out * 0.128, 1.255, 0.185)), w.way_on_him("chest", Vector3(-out * 0.70, 0.60, 0.10)), w.way_on_him("chest", Vector3(-out * 0.10, -0.05, -1.0)), 0.7, Vector3(out * 0.95, -0.55, -0.10)], 0.40, Vector3(0, 0, 0.02))
	await _sleep(0.74)
	Sfx.play_from("job_cloth", self, w.rig.position + Vector3(0, 1.4, 0), -8.0)
	w.turn("spine", Vector3(-4, 0, 0), 0.2)
	w.turn("spine", Vector3.ZERO, 0.4, 0.2)
	await _sleep(0.36)
	for s in ["l", "r"]:
		_down_beside(g, s, 0.0 if s == "l" else 0.10, 0.72)
		_down_beside(w, s, 0.0 if s == a else 0.12, 0.60)
	await _sleep(0.25)


## So that a pack is where his back is this frame, not the last.
func _settle() -> void:
	for t: Kit.Thing in carries:
		t.place()


## One tube into his helmet. g has it in the hand on that side.
func _tube_in(g: VetLiftMan, w: VetLiftMan, pk: Kit.Pack, s: String) -> void:
	var hs := "r" if s == "l" else "l"
	var out := 1.0 if s == "l" else -1.0
	var ahead := g.rig.global_basis.z.normalized()
	# (his palm beside it, his fingers along it)
	var loose := func():
		var e: Vector3 = pk.pts[s][8] if pk.pts.has(s) else w.on_him("chest", Vector3(out * 0.12, 1.33, 0.15))
		var o := w.way_on_him("chest", Vector3(out, 0, 0.3))
		return [e + o * 0.022 - ahead * 0.03 + Vector3(0, 0.02, 0), (ahead * 0.7 + Vector3(0, 0.6, 0) - o * 0.2).normalized(), -o, 0.45, Vector3(0.8 * (-out), -0.6, -0.1)]
	g.look(func(): return w.on_him("head", Vector3(out * 0.08, 1.50, 0.16)), 0.35)
	g.hand(hs, loose, 0.70, Vector3(0, 0, 0.06))
	g.turn("chest", Vector3(5, 0, 0), 0.6)
	await _sleep(0.70)
	pk.held[s] = func():
		var l: Basis = g.seen.get(hs + "_lie", Basis.IDENTITY)
		return [g.palm(hs) + l.z * 0.030 - l.y * 0.022, l.z]
	if not pk.held_w.has(s):
		pk.held_w[s] = 0.0
	_to(pk.held_w, s, 1.0, 0.12)
	await _sleep(0.10)
	var home := func():
		var p := w.on_him("head", Vector3(out * 0.092, 1.480, 0.200))
		var in_ := w.way_on_him("head", Vector3(-out * 0.35, 0.05, -1.0))
		var o := w.way_on_him("head", Vector3(out, -0.1, 0.25))
		return [p - in_ * 0.030 + o * 0.022, in_, -o, 0.5, Vector3(0.85 * (-out), -0.55, -0.1)]
	g.hand(hs, home, 0.62, Vector3(-out * 0.05, 0.03, -0.05))
	await _sleep(0.64)
	_click(w.on_him("head", Vector3(out * 0.09, 1.48, 0.19)))
	_to(pk.fit, s, 1.0, 0.14)
	_to(pk.held_w, s, 0.0, 0.14)
	pk.glow(s, 1.0)
	w.turn("head", Vector3(-3, -4 * out, 0), 0.10)
	w.turn("head", Vector3.ZERO, 0.45, 0.12)
	await _sleep(0.55)
	pk.glow(s, 0.0)


## He goes somewhere by way of some places, looking where he goes.
func _go(id: String, by: Array, to: Vector3, yaw: float) -> void:
	var m: VetLiftMan = man[id]
	var far := 0.0
	var from := m.rig.position
	for p: Vector3 in by + [to]:
		far += p.distance_to(from)
		from = p
	var secs := maxf(0.85, 0.55 + far * 1.2 + absf(wrapf(yaw - m.yaw_now(), -180.0, 180.0)) / 180.0 * 0.45)
	m.walk_by(by + [to], yaw, secs)
	await _sleep(secs + 0.15)


## Until his boots are under him.
func _stands(m: VetLiftMan) -> void:
	var till := now + 1.0
	while now < till and (m._walks or m._feet.l.up() or m._feet.r.up()):
		await _beat


## Second comes round to his brother, and they put their helmets together.
func _do_helmets(_a: Array) -> void:
	var a: VetLiftMan = man.first
	var b: VetLiftMan = man.second
	_up("first")
	await _up("second")
	var c := Vector3(-0.58, 0, -0.54)
	var k := 0.225
	a.look(b.eyes, 0.5)
	b.look(a.eyes, 0.5)
	a.walk(c + Vector3(k + 0.02, 0, 0), -90.0, 1.3)
	await _sleep(0.3)
	# (round the front of the hole: that's all the floor there is)
	var way := func():
		await _sleep(0.9)
		a.walk(c + Vector3(k, 0, 0), -90.0, 0.9)
	way.call()
	await _go("second", [Vector3(0.40, 0, 0.32), Vector3(-0.42, 0, 0.30), Vector3(-0.86, 0, -0.10)], c - Vector3(k, 0, 0), 90.0)
	# Hands first.
	var hold := func(m: VetLiftMan, o: VetLiftMan, s: String, at: Vector3, palm: Vector3) -> void:
		m.hand(s, func():
			var ahead := m.rig.global_basis.z.normalized()
			return [o.on_him("chest", at), (ahead * 0.8 + Vector3(0, 0.35, 0)).normalized(), o.way_on_him("chest", palm), 0.45, Vector3(0.8 if s == "l" else -0.8, -0.6, -0.2)], 0.8, Vector3(0, 0.03, 0.02))
	hold.call(b, a, "r", Vector3(0.265, 1.30, 0.02), Vector3(-1, 0, 0))
	hold.call(b, a, "l", Vector3(-0.265, 1.30, 0.02), Vector3(1, 0, 0))
	await _sleep(0.35)
	hold.call(a, b, "l", Vector3(-0.275, 1.12, 0.03), Vector3(1, 0, 0))
	hold.call(a, b, "r", Vector3(0.275, 1.12, 0.03), Vector3(-1, 0, 0))
	await _sleep(0.6)
	for m: VetLiftMan in [a, b]:
		m.look_free(0.9)
		m.turn("chest", Vector3(7, 0, 0), 1.1)
		m.turn("head", Vector3(17, 0, 0), 1.1)
		m.turn("spine", Vector3(2, 0, 0), 1.1)
		m.breathe(1.2, 11, 1.5)
	# (brow to brow: each finds the other's, wherever his clip has him swaying)
	var till := now + 4.0
	var by := {a: Vector3.ZERO, b: Vector3.ZERO}
	var began := now
	var touched := false
	while now < till:
		var far := TrooperRig.ease(minf(1.0, (now - began) / 1.2))
		for m: VetLiftMan in [a, b]:
			var want := to_global(c + Vector3(0.060 if m == a else -0.060, 1.60, 0.0))
			var off := m.rig.global_basis.orthonormalized().inverse() * (want - m.eyes())
			off.y *= 0.5
			by[m] = (by[m] as Vector3) + off * 0.10 * far
			by[m] = (by[m] as Vector3).limit_length(0.22)
			m._sink.jump(by[m])
		if not touched and far >= 1.0 and a.eyes().distance_to(b.eyes()) < 0.14:
			touched = true
			Sfx.play_from("hit_armour", self, c + Vector3(0, 1.6, 0), -17.0, 0.0, 0.8)
		await _beat
	for m: VetLiftMan in [a, b]:
		m.sink(Vector3.ZERO, 1.0)
	for m: VetLiftMan in [a, b]:
		m.turn("chest", Vector3.ZERO, 0.9)
		m.turn("head", Vector3.ZERO, 0.8)
		m.turn("spine", Vector3.ZERO, 0.9)
		m.let_go("l", 0.8, 0.2)
		m.let_go("r", 0.8, 0.3)
	a.look(b.eyes, 0.8)
	b.look(a.eyes, 0.8)
	await _sleep(0.9)


## An arm goes through, and a head. Not his shoulders.
func _do_arm(_a: Array) -> void:
	var m: VetLiftMan = man.first
	var o: VetLiftMan = man.second
	if _holed == 0:
		await _do_hole([])
	await _kneel("first", 74.0)
	var p: VetLiftMan = man.pilot
	p.take()
	p.sink(Vector3(0, -0.55, 0), 0.8)
	o.take()
	o.look(m.eyes, 0.5)
	m.look(to_global(Kit.HOLE + Vector3(0, -0.3, 0)), 0.4)
	# Down on both knees, a hand on the edge, the other one down the hole.
	var yaw := 80.0
	var root := Vector3(-0.45, 0, -0.26)
	var b := Basis(Vector3.UP, deg_to_rad(yaw))
	var bow := func(k: float, twist: float, secs: float) -> void:
		m.turn("pelvis", Vector3(46.0 * k, 0, 0), secs)
		m.turn("spine", Vector3(32.0 * k, twist * 0.4, 0), secs)
		m.turn("chest", Vector3(26.0 * k, twist * 0.6, 0), secs)
	m.gives = 0.0
	m.shift(root, yaw, 0.9)
	m.foot("r", root + b * Vector3(-0.12, 0.0, -0.44), yaw - 8.0, 0.7, 0.02, 58.0)
	m.foot("l", root + b * Vector3(0.13, 0.0, -0.42), yaw + 8.0, 0.8, 0.05, 58.0)
	m.seat(Vector3(0.0, 0.52, 0.0), 0.9)
	bow.call(0.70, 0.0, 1.0)
	m.hand("l", func(): return [to_global(Kit.HOLE + Vector3(-0.08, 0.014, -0.275)), Vector3(0.9, 0, 0.1), Vector3(0, -1, 0), 0.05, Vector3(0.8, 0.5, 0)], 0.8, Vector3(0, 0.04, 0.05))
	m.hand("r", func(): return [to_global(Kit.HOLE + Vector3(-0.16, 0.05, 0.10)), Vector3(0.8, -0.3, 0), Vector3(0, -1, 0), 0.1, Vector3(-0.8, 0.5, 0)], 0.8, Vector3(0, 0.04, 0.05))
	await _sleep(1.0)
	m.look(to_global(Kit.HOLE + Vector3(0.1, -0.6, -0.1)), 0.5)
	m.hand("r", func(): return [to_global(Kit.HOLE + Vector3(0.02, -0.27, 0.05)), Vector3(0.15, -1, 0), Vector3(0, 0, -1), 0.1, Vector3(-0.8, 0.6, 0)], 0.8, Vector3(0, 0.05, 0.03))
	bow.call(1.0, 16.0, 0.9)
	m.seat(Vector3(0.0, 0.47, 0.05), 0.9)
	Sfx.play_from("armour_move", self, m.rig.position, -8.0)
	await _sleep(1.0)
	# (as far as it goes, and round: is there anything to hold on to?)
	var far := {"a": 0.0}
	m.hand("r", func(): return [to_global(Kit.HOLE + Vector3(0.05 * cos(float(far.a)), -0.30, 0.08 * sin(float(far.a)))), Vector3(0.15, -1, 0), Vector3(0, 0, -1), 0.25, Vector3(-0.8, 0.6, 0)], 0.35)
	_to(far, "a", 4.0, 0.9)
	await _sleep(0.85)
	# His arm out again, and his head in.
	bow.call(0.85, 0.0, 0.7)
	m.hand("r", func(): return [to_global(Kit.HOLE + Vector3(-0.06, 0.014, 0.285)), Vector3(0.9, 0, -0.1), Vector3(0, -1, 0), 0.05, Vector3(-0.8, 0.5, 0)], 0.75, Vector3(0, 0.16, -0.05))
	await _sleep(0.65)
	m.look_free(0.6)
	m.seat(Vector3(0.0, 0.46, 0.10), 0.95)
	bow.call(1.30, 0.0, 1.0)
	m.turn("head", Vector3(26, 0, 0), 0.8)
	await _sleep(1.0)
	Sfx.play_from("hit_armour", self, Kit.HOLE, -10.0, 0.0, 0.9)
	m.seat(Vector3(0.0, 0.415, 0.11), 0.30)
	bow.call(1.36, 14.0, 0.35)
	await _sleep(0.42)
	bow.call(1.36, -16.0, 0.45)
	Sfx.play_from("armour_move", self, Kit.HOLE, -8.0)
	await _sleep(0.55)
	# It isn't going to.
	m.seat(Vector3(0.0, 0.50, -0.02), 0.9)
	bow.call(0.35, 0.0, 0.9)
	m.turn("head", Vector3.ZERO, 0.8)
	await _sleep(0.5)
	m.let_go("r", 0.7)
	m.let_go("l", 0.8, 0.1)
	m.look(o.eyes, 0.5)
	await _sleep(0.5)
	# Back on the one knee.
	var home := Vector3(KNEELS_IN - KNEEL_X, 0, KNEEL_Z)
	m.shift(home, KNEEL_YAW[0], 0.9)
	m.foot("l", home + Basis(Vector3.UP, deg_to_rad(KNEEL_YAW[0])) * Vector3(0.12, 0, 0.34), KNEEL_YAW[0] + 4.0, 0.8, 0.05)
	m.foot_free("r", 0.8)
	m.gives = 1.0
	m.seat(null, 0.8)
	for k in ["pelvis", "spine", "chest"]:
		m.turn(k, Vector3.ZERO, 0.9)
	await _sleep(0.85)
	m.foot_free("l", 0.4)
	how.first = "kneel"
	p.sink(Vector3(0, -0.34, 0), 0.8)
	await _sleep(0.2)


## They both look at you.
func _do_offer(_a: Array) -> void:
	var a: VetLiftMan = man.first
	var b: VetLiftMan = man.second
	if how.first != "kneel":
		_kneel("first")
		await _sleep(0.35)
	if not how.second in ["kneel", "knees"]:
		await _kneel("second")
	while how.first != "kneel":
		await _beat
	for m: VetLiftMan in [a, b]:
		m.take()
		m.turn("chest", Vector3(4, 0, 0), 0.8)
		m.turn("spine", Vector3.ZERO, 0.8)
	b.look(a.eyes, 0.5)
	a.look(func(): return to_global(PACK_2 + Vector3(0, 0.4, 0)), 0.5)
	await _sleep(0.9)
	b.look(_eyes_of_you, 0.7)
	await _sleep(0.35)
	a.look(_eyes_of_you, 0.7)
	await _sleep(0.9)


# ---------------------------------------------------------------- down by the wall

## "Lost" and "Mate" are two of the men who stand here, and nobody else: whoever
## the story calls that is one of them. (The scene player makes a new man for a
## name it doesn't know, and there was one standing by the back wall.)
func _named() -> void:
	men["lost"] = men[lost]
	men["mate"] = men[mate]
	if stage == null:
		return
	stage.key("lost")
	LiveStage._back["lost"] = lost
	LiveStage._back["mate"] = mate
	stage.names["lost"] = stage.names.get(lost, "lost")
	stage.names["mate"] = stage.names.get(mate, "mate")


func _settled() -> void:
	if lost != "":
		return
	var s: String = Veteran.state().get("lost", "first")
	lost = s if s in ["first", "second"] else "first"
	mate = "second" if lost == "first" else "first"
	side = 1.0 if mate == "second" else -1.0
	_named()
	_seats()


func _do_stand(a: Array) -> void:
	for id in (a if not a.is_empty() else ["first", "second"]):
		if man.has(id):
			await _up(id)
	_leave_them()


## The one without sits down with his back to the wall, the other one beside him.
func _do_sit(_a: Array) -> void:
	_settled()
	if how[lost] == "sit":
		return
	var l: VetLiftMan = man[lost]
	var m: VetLiftMan = man[mate]
	_up(mate)
	await _up(lost)
	m.look(l.eyes, 0.5)
	l.look(to_global((marks["wall_" + lost] as Transform3D).origin + Vector3(0, 0.6, 0)), 0.5)
	var to: Transform3D = marks["wall_" + lost]
	var by := []
	if signf(l.rig.position.x) != side:
		by.append(Vector3(side * 0.1, 0, -0.80))
	if l.rig.position.z < -0.35:
		by.append(Vector3(side * 0.50, 0, -0.24))
	# (his brother steps out of his way first, into the corner by the doors)
	m.walk(Vector3(side * 0.68, 0, -0.74), rad_to_deg(atan2(-side * 0.4, 0.9)), 0.8)
	await _sleep(0.40)
	await _go(lost, by, to.origin, rad_to_deg(to.basis.get_euler().y))
	_down(lost)
	await _sleep(1.15)
	m.look(l.eyes, 0.4)
	var tm: Transform3D = marks["wall_" + mate]
	m.walk(tm.origin, rad_to_deg(tm.basis.get_euler().y), 1.1)
	await _sleep(1.25)
	await _down(mate)
	m.look(l.eyes, 0.7)
	l.look(m.eyes, 0.9)
	await _sleep(0.5)


## Down along the wall: his knees give, and he sits with his back to it. The
## one who stays goes down it with his shoulders, his hands on his legs, and gets
## one leg out before him; his brother has a pack behind him, puts a hand on the
## floor first and pulls both his knees up.
func _down(id: String) -> void:
	var m: VetLiftMan = man[id]
	var his: bool = id == lost
	how[id] = "sit"
	await _stands(m)
	var me := m.rig.global_transform
	var door := _near(false)                        # the hand towards the doors
	var out := 1.0 if door == "l" else -1.0
	var you_ := _near(true)
	m._walks = false
	m.look(func(): return m.rig.global_transform * Vector3(0, 0.1, 0.9), 0.5)
	m.foot(you_, me * Vector3(-out * 0.12, 0, 0.36 if his else 0.24), m.yaw_now() - 8.0 * out, 0.42, 0.045)
	await _sleep(0.30)
	m.foot(door, me * Vector3(out * 0.11, 0, 0.34 if his else 0.30), m.yaw_now() + 7.0 * out, 0.42, 0.045)
	var hips: Vector3 = SITS.lost if his else SITS.mate
	# (his shoulders stay clear of the rail till he's under it, and his brother what's on his back)
	m.seat(Vector3(0, 0.78, hips.z + (0.12 if his else 0.15)), 0.55)
	m.turn("chest", Vector3(9, 0, 0), 0.5)
	if his:
		# (he leans on that leg as his knees give)
		m.hand(door, _on_leg(m, door), 0.62, Vector3(out * 0.04, 0.02, 0.05))
	await _sleep(0.36)
	if not his:
		# (his hand goes for the floor, on his brother's side, before the rest of him gets there)
		m.hand(you_, func(): return [m.rig.global_transform * Vector3(-out * 0.36, 0.03, -0.02), m.rig.global_basis * Vector3(-out * 0.45, -0.1, 0.8), Vector3(0, -1, 0), 0.08, Vector3(-out * 0.8, 0.25, -0.5)], 1.05, Vector3(-out * 0.08, 0.03, 0.03))
	m.seat(Vector3(0, hips.y, hips.z + (0.09 if his else 0.11)), 1.35 if his else 1.15)
	m.turn("chest", Vector3(13 if his else 15, 0, 0), 0.6)
	m.turn("spine", Vector3(7 if his else 12, 0, 0), 0.6)
	await _sleep(0.25)
	m.base("life/on_floor", 0.95, 0.0, 0.0)
	if not his:
		_rest_hands(id, [door], 0.75)
	if his:
		# (and his other hand's on his other leg)
		_rest_hands(id, [you_], 0.7)
		Sfx.play_from("job_cloth", self, m.rig.position + Vector3(side * 0.2, 0.9, 0), -14.0, 0.0, 0.7)
		await _sleep(0.32)
		# (his shoulders are under the rail: they find the wall)
		m.turn("pelvis", Vector3(-3, 0, 0), 0.75)
		m.turn("spine", Vector3(-4, 0, 0), 0.75)
		m.turn("chest", Vector3(1, 0, 0), 0.75)
		m.look(func(): return m.rig.global_transform * Vector3(0, 0.25, 1.1), 0.5)
		await _sleep(0.23)
	else:
		await _sleep(0.55)
	await _sleep(0.46)
	Sfx.play_from("body_fall", self, m.rig.position, -16.0, 0.0, 1.1)
	Sfx.play_from("armour_move", self, m.rig.position, -9.0)
	_sat_back(id, 1.0)
	await _sleep(0.35)
	# (his goes over his knee, his brother's comes up off the floor)
	_rest_hands(id, [door if his else you_], 0.8, 0.05 if his else 0.12)
	await _sleep(0.75)


const SITS := {"lost": Vector3(0, 0.118, -0.135), "mate": Vector3(0, 0.125, -0.105)}      # where their hips are, sitting (their own space)

## How his back and his legs are when he sits there and nothing's asked of him.
func _sat_back(id: String, secs: float) -> void:
	var m: VetLiftMan = man[id]
	var door := _near(false)
	var you_ := _near(true)
	var out := 1.0 if door == "l" else -1.0
	var here := global_transform * (marks["wall_" + id] as Transform3D)
	var yaw := m.yaw_now()
	m.splay.go(STANDS, secs)
	_leans_back(id, secs)
	m.seat(SITS.lost if id == lost else SITS.mate, secs)
	if id == lost:
		# (short of the hole, also once it's a man wide)
		m.foot(door, here * Vector3(out * 0.13, 0, 0.27), yaw - 4.0 * out, 0.5, 0.02)
		m.foot(you_, here * Vector3(-out * 0.17, 0.0, 0.63), yaw - 16.0 * out, 0.9, 0.03, -34.0)
	else:
		m.foot(you_, here * Vector3(-out * 0.13, 0, 0.26), yaw + 5.0 * out, 0.5, 0.02)
		m.foot(door, here * Vector3(out * 0.15, 0, 0.37), yaw + 10.0 * out, 0.6, 0.02)


## His back as he sits there: the one who stays against the wall, his brother
## (there's a pack between him and it) a little round, and turned to him.
func _leans_back(id: String, secs: float) -> void:
	var m: VetLiftMan = man[id]
	if how[id] != "sit":
		for k in ["pelvis", "spine", "chest", "head"]:
			m.turn(k, Vector3.ZERO, secs)
		return
	var out := 1.0 if _near(false) == "l" else -1.0
	if id == lost:
		m.turn("pelvis", Vector3(-7, 0, 0), secs)
		m.turn("spine", Vector3(-9, 0, 0), secs)
		m.turn("chest", Vector3(-5, 0, 0), secs)
		m.turn("head", Vector3(5, 0, 0), secs)
	else:
		m.turn("pelvis", Vector3(-3, 0, 0), secs)
		m.turn("spine", Vector3(2, -6.0 * out, 0), secs)
		m.turn("chest", Vector3(5, -9.0 * out, 0), secs)
		m.turn("head", Vector3.ZERO, secs)


## Sitting, nothing in his hands. The one who stays: his forearm over the knee
## that's up, his other hand on his thigh. His brother: a hand on each
## of his knees.
func _rest_hands(id: String, which := ["l", "r"], secs := 0.8, over := 0.05) -> void:
	var m: VetLiftMan = man[id]
	var door := _near(false)
	for s in which:
		var o := 1.0 if s == "l" else -1.0
		var aim: Callable
		if id == lost:
			if s == door:
				aim = func():
					var k: Vector3 = m.seen.get(s + "_knee", m.rig.global_position)
					var b := m.rig.global_basis
					return [k + b * Vector3(-o * 0.025, 0.080, 0.050), b * Vector3(-o * 0.30, -0.58, 0.76), b * Vector3(-o * 0.15, -0.80, -0.50), 0.32, Vector3(o * 0.95, -0.25, 0.0)]
			else:
				aim = _on_leg(m, s)
		else:
			aim = func():
				var k: Vector3 = m.seen.get(s + "_knee", m.rig.global_position)
				var b := m.rig.global_basis
				if s == door:
					return [k + b * Vector3(-o * 0.015, 0.082, 0.045), b * Vector3(-o * 0.38, -0.50, 0.80), b * Vector3(-o * 0.1, -0.85, -0.5), 0.36, Vector3(o * 0.90, -0.45, -0.05)]
				return [k + b * Vector3(o * 0.005, 0.086, 0.005), b * Vector3(-o * 0.22, -0.18, 0.96), b * Vector3(0, -1, -0.2), 0.22, Vector3(o * 0.90, -0.45, -0.05)]
		m.hand(s, aim, secs, Vector3(0, over, 0.02))


## A palm on top of his own leg, nearer the knee than the hip.
func _on_leg(m: VetLiftMan, s: String) -> Callable:
	var o := 1.0 if s == "l" else -1.0
	return func():
		var k: Vector3 = m.seen.get(s + "_knee", m.rig.global_position)
		var h: Vector3 = m.seen.get(s + "_hip", m.rig.global_position + Vector3(0, 0.5, 0))
		var b := m.rig.global_basis
		return [h.lerp(k, 0.60) + b * Vector3(o * 0.018, 0.086, 0), ((k - h).normalized() + b * Vector3(-o * 0.42, 0, 0)).normalized(), b * Vector3(-o * 0.10, -1, -0.1), 0.24, Vector3(o * 0.95, -0.25, 0.35)]


## Whoever is asked for sits, if he doesn't yet.
func _need_sit() -> void:
	_settled()
	if how[lost] in ["stand", "kneel"]:
		await _do_sit([])


func _near(s_near := true) -> String:
	# (the hand towards you, or the one towards the doors)
	return ("l" if side > 0.0 else "r") if s_near else ("r" if side > 0.0 else "l")


# ---------------------------------------------------------------- the letter

## He goes through his pockets. The first one. The second one. The third.
func _do_letter(_a: Array) -> void:
	await _need_sit()
	var l: VetLiftMan = man[lost]
	var m: VetLiftMan = man[mate]
	m.look(l.eyes, 0.6)
	var pat := func(s: String, at: Vector3, palm: Vector3) -> Callable:
		return func(): return [l.on_him("pelvis", at), l.way_on_him("pelvis", Vector3(0, -0.75, 0.45)), l.way_on_him("pelvis", palm), 0.35, Vector3(0.95 if s == "l" else -0.95, -0.1, 0.35)]
	# One: on his right hip.
	l.look(func(): return l.on_him("pelvis", Vector3(-0.16, 1.0, 0.25)), 0.4)
	l.turn("chest", Vector3(1, -6, 0), 0.5)
	l.hand("r", pat.call("r", Vector3(-0.200, 0.985, 0.060), Vector3(0.90, 0, -0.40)), 0.55, Vector3(-0.10, 0.10, 0.02))
	await _sleep(0.7)
	_rummage(l, "r")
	await _sleep(0.75)
	# Two: the left.
	l.look(func(): return l.on_him("pelvis", Vector3(0.16, 1.0, 0.25)), 0.4)
	l.turn("chest", Vector3(1, 7, 0), 0.5)
	l.hand("l", pat.call("l", Vector3(0.200, 0.985, 0.060), Vector3(-0.90, 0, -0.40)), 0.5, Vector3(0.10, 0.08, 0.02))
	_rest_hands(lost, ["r"], 0.8, 0.14)
	await _sleep(0.65)
	_rummage(l, "l")
	await _sleep(0.75)
	# Three: behind his chest plate. There.
	l.turn("chest", Vector3(0, 0, 0), 0.5)
	l.look(func(): return l.on_him("chest", Vector3(0.05, 1.20, 0.30)), 0.4)
	l.hand("r", func(): return [l.on_him("chest", Vector3(0.020, 1.385, 0.182)), l.way_on_him("chest", Vector3(0.90, -0.26, -0.28)), l.way_on_him("chest", Vector3(0, 0.1, -1)), 0.3, Vector3(-0.70, 0.45, 0.50)], 0.6, Vector3(0, 0.12, 0.06))
	await _sleep(0.62)
	_rummage(l, "r")
	await _sleep(0.5)
	_paper.visible = true
	var mat: ShaderMaterial = _paper.material_override
	mat.set_shader_parameter("open", 0.0)
	mat.set_shader_parameter("wrote", 0.0)
	_paper_thing.now = _in_fingers(l, "r")
	_paper_thing.aim = func(): return _in_fingers(l, "r")
	_paper_thing._t = 1.0
	Sfx.play_from("job_cloth", self, l.rig.position + Vector3(0, 1, 0), -12.0, 0.0, 1.5)
	# He opens it on his knee.
	var kn := _near(false)
	var on_knee := func() -> Transform3D:
		var k: Vector3 = l.seen.get(kn + "_knee", Vector3.ZERO)
		var b := l.rig.global_basis.orthonormalized()
		var o := 1.0 if kn == "l" else -1.0
		return Transform3D(b * Basis(Vector3.RIGHT, deg_to_rad(28.0)) * Basis(Vector3.UP, PI + 0.12 * o), k + b * Vector3(-o * 0.01, 0.108, -0.055))
	var by_its_edge := func(): return [_paper_thing_place(on_knee) * Vector3(0.050, 0.012, 0.050), l.rig.global_basis * Vector3(0.25, -0.35, 0.9), Vector3(0, -1, 0), 0.3, Vector3(-0.95, -0.25, 0.1)]
	l.hand("r", by_its_edge, 0.7, Vector3(0, 0.05, 0.06))
	l.hand("l", func(): return [_paper_thing_place(on_knee) * Vector3(-0.060, 0.010, -0.02), l.rig.global_basis * Vector3(-0.35, -0.3, 0.85), Vector3(0, -1, 0), 0.22, Vector3(0.9, -0.2, 0.35)], 0.8, Vector3(0, 0.12, 0.05))
	l.look(func(): return _paper_thing.now.origin, 0.5)
	await _sleep(0.45)
	_paper_thing.go(on_knee, 0.5)
	await _sleep(0.35)
	var op := {"k": 0.0}
	_to(op, "k", 1.0, 0.8)
	Sfx.play_from("job_cloth", self, l.rig.position + Vector3(0, 0.6, 0.0), -13.0, 0.0, 1.8)
	var till := now + 0.85
	while now < till:
		mat.set_shader_parameter("open", op.k)
		await _beat
	mat.set_shader_parameter("open", 1.0)
	# A pencil, from the pouch at his side.
	l.hand("r", pat.call("r", Vector3(-0.200, 0.985, 0.060), Vector3(0.90, 0, -0.40)), 0.5, Vector3(-0.10, 0.10, 0.0))
	await _sleep(0.6)
	_pencil.visible = true
	var hook := func(): _pencil_in(l)
	l.after.append(hook)
	var nib := {"u": 0.0, "row": 0.0, "off": 0.03}
	var write := func():
		var x := _paper_thing.now
		var u: float = nib.u
		var at := x * Vector3(-0.050 + 0.085 * u, 0.0, 0.052 + 0.011 * float(nib.row))
		at += x.basis.y * (float(nib.off) + 0.0015 * sin(now * 31.0)) + x.basis.z * 0.0022 * sin(now * 38.0 + 1.0)
		# (from the nib up to his hand)
		var b := l.rig.global_basis.orthonormalized()
		return [at + b * Vector3(-0.030, 0.046, -0.040), b * Vector3(0.34, -0.42, 0.84), b * Vector3(0.40, -0.86, -0.10), 0.62, Vector3(-0.72, -0.68, -0.15)]
	# (over his thigh with it, not through it)
	l.hand("r", write, 0.6, Vector3(-0.10, 0.10, 0.0))
	l.turn("chest", Vector3(12, 0, 0), 0.7)
	l.turn("head", Vector3(5, 0, 0), 0.7)
	await _sleep(0.65)
	for row in 2:
		nib.row = float(row)
		_to(nib, "off", 0.0, 0.10)
		_to(nib, "u", 1.0 if row == 0 else 0.62, 1.55 if row == 0 else 1.1)
		var stop := now + (1.6 if row == 0 else 1.15)
		var tick_ := 0.0
		while now < stop:
			mat.set_shader_parameter("wrote", (row + nib.u) * 0.5)
			if now > tick_:
				Sfx.play_from("step_ground", self, l.rig.position + Vector3(0, 0.5, 0), -40.0, 0.1, 2.6)
				tick_ = now + 0.16
			await _beat
		_to(nib, "off", 0.028, 0.14)
		await _sleep(0.12)
		if row == 0:
			_to(nib, "u", 0.0, 0.26)
			await _sleep(0.20)
	mat.set_shader_parameter("wrote", 1.0)
	# He reads it over, and that's it.
	await _sleep(0.5)
	l.hand("r", pat.call("r", Vector3(-0.200, 0.985, 0.060), Vector3(0.90, 0, -0.40)), 0.55, Vector3(-0.10, 0.10, 0.0))
	await _sleep(0.55)
	l.after.erase(hook)
	_pencil.visible = false
	# (and he has the letter in both hands again)
	l.hand("r", by_its_edge, 0.7, Vector3(-0.04, 0.10, 0.0))
	_leans_back(lost, 0.9)
	var fold := {"k": 1.0}
	_to(fold, "k", 0.25, 0.7)
	till = now + 0.75
	while now < till:
		mat.set_shader_parameter("open", fold.k)
		await _beat


func _paper_thing_place(c: Callable) -> Transform3D:
	return c.call()


func _rummage(m: VetLiftMan, s: String) -> void:
	Sfx.play_from("job_cloth", self, m.rig.position + Vector3(0, 0.9, 0), -11.0, 0.1, 1.3)
	m.shiver = 0.010
	m.turn("head", Vector3(5, 0, 0), 0.3)
	m.turn("head", Vector3.ZERO, 0.4, 0.35)
	await _sleep(0.42)
	m.shiver = 0.0
	if s == "":
		return


## Between his thumb and his fingers.
func _in_fingers(m: VetLiftMan, s: String) -> Transform3D:
	var l: Basis = m.seen.get(s + "_lie", Basis.IDENTITY)
	return Transform3D(l * Basis(Vector3.RIGHT, deg_to_rad(12.0)), m.palm(s) + l.z * 0.095 - l.y * 0.012)


func _pencil_in(m: VetLiftMan) -> void:
	var l: Basis = m.seen.get("r_lie", Basis.IDENTITY)
	var tip := _paper_thing.now
	var hand := m.palm("r") + l.z * 0.055 - l.y * 0.006
	# (it leans back over the web of his thumb)
	var up := (l.y * 0.55 - l.z * 0.55 + tip.basis.y * 0.4).normalized()
	var x := up.cross(l.x).normalized()
	_pencil.global_transform = Transform3D(Basis(x, up, x.cross(up)), hand - up * 0.030)


## He holds it out, and his brother has it.
func _do_give(_a: Array) -> void:
	await _need_sit()
	var l: VetLiftMan = man[lost]
	var m: VetLiftMan = man[mate]
	if not _paper.visible:
		_paper.visible = true
		(_paper.material_override as ShaderMaterial).set_shader_parameter("open", 0.25)
		(_paper.material_override as ShaderMaterial).set_shader_parameter("wrote", 1.0)
		_paper_thing.put(_in_fingers(l, "l"))
	var ls := _near(false)          # the hand towards his brother
	var ms := _near(true)           # and his towards him
	l.look(m.eyes, 0.5)
	m.look(func(): return _paper_thing.now.origin, 0.5)
	var o := 1.0 if ls == "l" else -1.0
	l.hand(ls, func(): return [_paper_thing.now * Vector3(0.0, -0.004, 0.05), l.rig.global_basis * Vector3(o * 0.35, 0.05, 0.9), Vector3(0, 1, 0), 0.35, Vector3(o * 0.9, -0.5, -0.2)], 0.45, Vector3(0, 0.02, 0.03))
	await _sleep(0.45)
	var mid := func() -> Transform3D:
		# (over their knees, where the two of them meet)
		var c := ((l.seen.get(ls + "_knee", l.rig.global_position) as Vector3) + (m.seen.get(ms + "_knee", m.rig.global_position) as Vector3)) * 0.5
		return Transform3D(l.rig.global_basis.orthonormalized() * Basis(Vector3.UP, o * 1.1) * Basis(Vector3.RIGHT, deg_to_rad(-12)), c + l.rig.global_basis.orthonormalized() * Vector3(0, 0.150, -0.02))
	_paper_thing.go(mid, 0.9, Vector3(0, 0.05, 0))
	_rest_hands(lost, [ms], 0.8, 0.10)
	l.turn("chest", Vector3(4, 14 * o, 0), 0.8)
	await _sleep(0.75)
	m.hand(ms, func(): return [_paper_thing.now * Vector3(0.0, 0.012, -0.055), m.rig.global_basis * Vector3(o * -0.7, -0.05, 0.7), Vector3(0, -1, 0), 0.4, Vector3(-o * 0.9, -0.5, -0.2)], 0.7, Vector3(0, 0.05, 0.03))
	m.turn("chest", Vector3(4, -10 * o, 0), 0.7)
	await _sleep(1.0)
	# (they've both got hold of it, for a moment)
	m.look(l.eyes, 0.5)
	await _sleep(0.55)
	_rest_hands(lost, [ls], 0.8)
	var his := func() -> Transform3D:
		var c := m.on_him("chest", Vector3(-o * 0.04, 1.60, 0.25))
		return Transform3D(m.rig.global_basis.orthonormalized() * Basis(Vector3.UP, PI) * Basis(Vector3.RIGHT, deg_to_rad(-38)), c)
	_paper_thing.go(his, 0.9, Vector3(0, 0.03, 0))
	_leans_back(mate, 0.8)
	_leans_back(lost, 0.8)
	m.look(func(): return _paper_thing.now.origin, 0.6)
	await _sleep(1.0)
	l.look(m.eyes, 0.5)


# ---------------------------------------------------------------- something warm

func _do_dumpling(_a: Array) -> void:
	_settled()
	var l: VetLiftMan = man[lost]
	var m: VetLiftMan = man[mate]
	l.take()
	m.take()
	var sat: bool = how[lost] == "sit"
	if not sat and l.rig.position.distance_to(m.rig.position) > 0.62:
		await _need_sit()
		sat = true
	# Whichever hand has his brother on that side.
	var to_m := l.rig.global_transform.affine_inverse() * m.rig.global_position
	var ls := "r" if not sat else _near(false)
	var other := "l" if ls == "r" else "r"
	var o := 1.0 if ls == "l" else -1.0
	var ms := ("l" if m.rig.global_transform.affine_inverse() * l.rig.global_position != Vector3.ZERO and not sat else _near(true))
	var mo := 1.0 if ms == "l" else -1.0
	# Out of the pouch on his belt.
	l.look(func(): return l.on_him("pelvis", Vector3(o * 0.16, 1.0, 0.25)), 0.4)
	m.look(l.eyes, 0.5)
	# (sitting, the one at his side: his legs are before the others)
	var pouch := Vector3(o * 0.150, 0.985, 0.130) if not sat else Vector3(o * 0.200, 0.985, 0.060)
	l.hand(ls, func(): return [l.on_him("pelvis", pouch), l.way_on_him("pelvis", Vector3(0, -0.75, 0.45)), l.way_on_him("pelvis", Vector3(-o * (0.9 if sat else 0.3), 0, -0.4 if sat else -1.0)), 0.45, Vector3(o * 0.9, -0.1, 0.35 if sat else -0.4)], 0.6, Vector3(o * (0.10 if sat else 0.03), 0.10 if sat else 0.03, 0.05))
	await _sleep(0.65)
	_rummage(l, ls)
	await _sleep(0.55)
	_food.visible = true
	var in_hand := func(x: VetLiftMan, s: String) -> Transform3D:
		var b: Basis = x.seen.get(s + "_lie", Basis.IDENTITY)
		return Transform3D(Basis(b.x, -b.y, -b.z), x.palm(s) - b.y * 0.036 + b.z * 0.030)
	_food_thing.now = in_hand.call(l, ls)
	_food_thing.aim = func(): return in_hand.call(l, ls)
	_food_thing._t = 1.0
	# He looks at it on his palm. It's still warm.
	var before := Vector3(o * 0.05, 1.10 if not sat else 1.36, 0.34)
	l.hand(ls, func(): return [l.on_him("chest", before), l.rig.global_basis * Vector3(-o * 0.55, 0.05, 0.8), Vector3(0, 1, 0), 0.38, Vector3(o * 0.9, -0.6, -0.1)], 0.7, Vector3(0, 0.02, 0.05) if not sat else Vector3(o * 0.08, 0.12, 0.0))
	l.look(func(): return _food_thing.now.origin, 0.5)
	await _sleep(1.05)
	l.look(m.eyes, 0.5)
	await _sleep(0.35)
	# His brother doesn't take it. So he takes his brother's hand.
	var mid := func() -> Vector3:
		var a := l.on_him("chest", Vector3(0, 1.36, 0.34))
		var b := m.on_him("chest", Vector3(0, 1.36, 0.34))
		if not sat:
			return (l.on_him("chest", Vector3(0, 1.12, 0.05)) + m.on_him("chest", Vector3(0, 1.12, 0.05))) * 0.5
		return (a + b) * 0.5
	l.turn("chest", Vector3(4, 16 * o if sat else 0.0, 0), 0.8)
	m.turn("chest", Vector3(4, 12 * mo if sat else 0.0, 0), 1.0)
	l.hand(ls, func(): return [mid.call() + Vector3(0, 0.02, 0) - l.rig.global_basis.z * (0.05 if not sat else -0.02), l.rig.global_basis * Vector3(o * 0.45 if sat else -o * 0.2, 0.0, 0.8), Vector3(0, 1, 0), 0.38, Vector3(o * 0.9, -0.6, -0.1)], 0.8, Vector3(0, 0.04, 0.03))
	await _sleep(0.35)
	m.hand(ms, func(): return [mid.call() + Vector3(0, -0.055, 0), m.rig.global_basis * Vector3(mo * 0.45 if sat else -mo * 0.2, 0.0, 0.8), Vector3(0, 1, 0), 0.10, Vector3(mo * 0.9, -0.6, -0.1)], 0.8, Vector3(0, 0.02, 0.02))
	m.look(func(): return _food_thing.now.origin, 0.5)
	await _sleep(0.85)
	# Into it, and his fingers round it.
	_food_thing.go(func(): return in_hand.call(m, ms), 0.45)
	var shut := {"k": 0.10}
	m.hand(ms, func(): return [mid.call() + Vector3(0, -0.045, 0), m.rig.global_basis * Vector3(mo * 0.45 if sat else -mo * 0.2, 0.0, 0.8), Vector3(0, 1, 0), float(shut.k), Vector3(mo * 0.9, -0.6, -0.1)], 0.4)
	l.hand(ls, func(): return [m.palm(ms) + Vector3(0, 0.075, 0) + m.rig.global_basis.z * 0.02, l.rig.global_basis * Vector3(o * 0.6 if sat else 0.0, -0.1, 0.8), Vector3(0, -1, 0), 0.42, Vector3(o * 0.9, -0.5, -0.1)], 0.55, Vector3(0, 0.07, 0))
	l.hand(other, func(): return [m.palm(ms) + Vector3(0, -0.045, 0) + m.rig.global_basis.z * 0.0, l.rig.global_basis * Vector3(o * 0.7 if sat else 0.0, 0.05, 0.75), Vector3(0, 1, 0), 0.42, Vector3(-o * 0.9, -0.6, 0.1)], 0.7, Vector3(0, 0.02, 0.03))
	await _sleep(0.55)
	_to(shut, "k", 0.62, 0.8)
	Sfx.play_from("job_cloth", self, m.rig.position + Vector3(0, 0.8, 0), -14.0, 0.0, 1.9)
	await _sleep(1.0)
	l.look(m.eyes, 0.5)
	m.look(l.eyes, 0.7)
	await _sleep(1.1)
	for s in [ls, other]:
		if sat:
			_rest_hands(lost, [s], 0.9)
		else:
			l.let_go(s, 0.9)
	_leans_back(lost, 0.9)
	_leans_back(mate, 0.9)
	if sat:
		# (the back of his hand on his knee)
		m.hand(ms, func():
			var k: Vector3 = m.seen.get(ms + "_knee", m.rig.global_position)
			return [k + m.rig.global_basis * Vector3(-mo * 0.015, 0.108, 0.020), m.rig.global_basis * Vector3(-mo * 0.32, 0.0, 0.94), Vector3(0, 0.95, -0.2), 0.62, Vector3(mo * 0.92, -0.35, -0.05)], 0.9, Vector3(0, 0.05, 0.0))
	else:
		m.hand(ms, func(): return [m.on_him("chest", Vector3(mo * 0.06, 1.13, 0.25)), m.rig.global_basis * Vector3(-mo * 0.6, 0.1, 0.75), Vector3(0, 0.95, -0.2), 0.62, Vector3(mo * 0.9, -0.6, -0.1)], 0.9)
	if to_m == Vector3.ZERO:
		return
	await _sleep(0.6)


## He pats his left pocket, twice.
func _do_pat(_a: Array) -> void:
	await _need_sit()
	var l: VetLiftMan = man[lost]
	var tap := {"y": 0.05}
	l.look(func(): return l.on_him("pelvis", Vector3(0.16, 1.0, 0.2)), 0.5)
	l.hand("l", func(): return [l.on_him("pelvis", Vector3(0.200, 0.985, 0.060)) + l.way_on_him("pelvis", Vector3(1, 0, 0.4)) * float(tap.y), l.way_on_him("pelvis", Vector3(-0.1, -0.75, 0.45)), l.way_on_him("pelvis", Vector3(-0.90, 0, -0.40)), 0.2, Vector3(0.95, -0.1, 0.35)], 0.6, Vector3(0.10, 0.10, 0.02))
	await _sleep(0.65)
	for i in 2:
		_to(tap, "y", 0.0, 0.16)
		await _sleep(0.16)
		Sfx.play_from("hit_armour", self, l.rig.position + Vector3(0, 0.3, 0), -20.0, 0.0, 1.4)
		_to(tap, "y", 0.05, 0.2)
		await _sleep(0.26)
	l.look(_eyes_of_you, 0.5)
	_rest_hands(lost, ["l"], 0.8)
	await _sleep(0.7)


## What a man from Kamino does then, by which of them he is (VetLines, "does").
func _do_does(_a: Array) -> void:
	await _need_sit()
	var l: VetLiftMan = man[lost]
	match VetLines.kind("lost"):
		"new":
			await _do_strap([])
		"old":
			# (down with a sigh, his head back against the wall: a long day)
			l.look_free(0.9)
			l.turn("head", Vector3(-10, 0, 0), 1.0)
			l.turn("chest", Vector3(-1, 0, 0), 0.7)
			l.breathe(1.6, 11, 0.5)
			await _sleep(1.5)
			_leans_back(lost, 1.0)
			l.breathe(0.9, 13, 1.5)
			l.look(_eyes_of_you, 0.8)
			await _sleep(0.9)
		_:
			# (he looks for something to say, up there, and down there, and at you)
			l.look(to_global(Roof.MID), 0.6)
			await _sleep(1.1)
			l.look(to_global(Kit.HOLE), 0.7)
			await _sleep(1.0)
			l.look(_eyes_of_you, 0.6)
			await _sleep(0.8)


## He holds his rifle out to you, by the strap.
func _do_strap(_a: Array) -> void:
	await _need_sit()
	var l: VetLiftMan = man[lost]
	var g := _his_rifle()
	if g == null:
		return
	var s := _near(true)
	var o := 1.0 if s == "l" else -1.0
	_rifle_thing = _lap_rifle()
	var lap := func() -> Transform3D: return _in_lap(l)
	_rifle_thing.go(lap, 1.1, Vector3(0, 0.25, 0))
	for h in ["l", "r"]:
		_on_rifle(l, h, 0.9)
	l.look(func(): return _rifle_thing.now.origin, 0.4)
	await _sleep(1.3)
	l.look(_eyes_of_you, 0.6)
	var out := func() -> Transform3D:
		var y := _eyes_of_you()
		var c := l.on_him("chest", Vector3(o * 0.10, 1.18, 0.25))
		var d := (y - c)
		d.y = 0.0
		return Transform3D(Basis.looking_at(Vector3(0.15, -1, 0.1).normalized(), d.normalized()), c + d.normalized() * 0.26 + Vector3(0, -0.10, 0))
	_rifle_thing.go(out, 1.1, Vector3(0, 0.08, 0))
	l.hand(s, func(): return [_rifle_thing.now * Vector3(0, 0.05, 0.04), l.rig.global_basis * Vector3(o * 0.4, 0.25, 0.8), Vector3(0, -0.4, 0) + l.rig.global_basis * Vector3(-o * 0.7, 0, 0), 0.8, Vector3(o * 0.9, -0.5, -0.2)], 0.8)
	_rest_hands(lost, ["l" if s == "r" else "r"], 0.9)
	await _sleep(1.6)


# ---------------------------------------------------------------- the plate, a hand, a shoulder

## On his knees, he holds the edge of the cut plate up for the one below.
func _do_plate(_a: Array) -> void:
	_settled()
	var l: VetLiftMan = man[lost]
	if how[lost] == "plate":
		return
	if _holed == 0:
		_make_hole(1)
	var root := Vector3(side * 0.66, 0, -0.09)
	var yaw := -90.0 * side - 5.0 * side
	if how[lost] == "sit":
		how[lost] = "plate"
		await _off_the_wall(l, root, yaw)
	else:
		await _up(lost)
		await _go(lost, [], root, yaw)
		l.look(to_global(Kit.HOLE), 0.4)
		await _stands(l)
		l._walks = false
		l.base("life/kneel", 0.30, 0.0, 1.2)
		l.foot_free("l", 0.28, 0.16)
		l.foot_free("r", 0.35, 0.95)
		how[lost] = "plate"
		await _sleep(1.45)
		# (and down on the other knee: his boots stay clear of the hole)
		l.splay.go(KNEELS, 0.4)
		var here := l.rig.global_transform
		l.foot("l", here * Vector3(0.12, 0, -0.42) - Vector3(0, global_position.y, 0), l.yaw_now() + 5.0, 0.75, 0.04, 56.0)
		l.foot("r", here * Vector3(-0.12, 0, -0.44) - Vector3(0, global_position.y, 0), l.yaw_now() - 5.0, 0.5, 0.01, 56.0)
	l.seat(Vector3(0, 0.47, -0.02), 0.9)
	l.turn("pelvis", Vector3(14, 0, 0), 0.9)
	l.turn("chest", Vector3(20, 0, 0), 0.9)
	l.turn("spine", Vector3(18, 0, 0), 0.9)
	var strain := {"y": 0.0}
	for s in ["l", "r"]:
		var o := 1.0 if s == "l" else -1.0
		l.hand(s, func():
			var b := l.rig.global_basis.orthonormalized()
			var edge := Kit.HOLE - b * Vector3(0, 0, Kit.SMALL - 0.028) + b * Vector3(o * 0.105, 0, 0)
			return [to_global(edge + Vector3(0, -0.052 + float(strain.y), 0)), b * Vector3(-o * 0.12, -0.10, 0.98), Vector3(0, 1, 0) - b.z * 0.3, 0.62, Vector3(o * 0.9, 0.1, -0.4)], 0.8, Vector3(0, 0.08, 0.06))
	await _sleep(0.9)
	Sfx.play_from("ramp_move", self, Kit.HOLE, -16.0, 0.0, 1.6)
	_to(strain, "y", 0.010, 0.5)
	l.seat(Vector3(0, 0.45, -0.09), 0.7)
	l.turn("chest", Vector3(14, 0, 0), 0.7)
	l.shiver = 0.0025
	l.breathe(1.5, 24, 1.0)
	await _sleep(1.0)


## From where he sits with his back to the wall onto both his knees, a bit
## further from it: his boots come in under him, a hand on the floor lifts him
## over them, and one knee goes down before the other. If he's to face another
## way than that he turns round on them.
func _off_the_wall(m: VetLiftMan, root: Vector3, yaw: float) -> void:
	var sat := m.yaw_now()
	var turn := wrapf(yaw - sat, -180.0, 180.0)
	var ahead := yaw if absf(turn) < 40.0 else sat
	var half := sat + wrapf(ahead - sat, -180.0, 180.0) * 0.5
	var here := Transform3D(Basis(Vector3.UP, deg_to_rad(sat)), m.rig.position)
	var there := Transform3D(Basis(Vector3.UP, deg_to_rad(ahead)), root)
	var first := _near(false)
	var other := _near(true)
	var o := 1.0 if first == "l" else -1.0
	m.look(to_global(Kit.HOLE + Vector3(0, 0.1, 0)), 0.5)
	m.splay.go(KNEELS, 0.7)
	m.turn("head", Vector3.ZERO, 0.6)
	m.turn("pelvis", Vector3(10, 0, 0), 0.7)
	m.turn("spine", Vector3(17, 0, 0), 0.7)
	m.turn("chest", Vector3(16, 0, 0), 0.7)
	# (one hand on his knee, all the way up; the other pushes him off the floor)
	m.hand(first, func():
		var k: Vector3 = m.seen.get(first + "_knee", m.rig.global_position)
		var b := m.rig.global_basis
		return [k + b * Vector3(o * 0.01, 0.075, -0.02), b * Vector3(-o * 0.35, -0.35, 0.85), Vector3(0, -1, -0.25), 0.35, Vector3(o * 0.85, 0.1, -0.2)], 0.5, Vector3(0, 0.05, 0.02))
	m.hand(other, func(): return [m.rig.global_transform * Vector3(-o * 0.36, 0.03, 0.02), m.rig.global_basis * Vector3(-o * 0.45, -0.1, 0.8), Vector3(0, -1, 0), 0.08, Vector3(-o * 0.8, 0.25, 0.1)], 0.55, Vector3(-o * 0.06, 0.05, 0))
	m.foot(first, here * Vector3(o * 0.12, 0, 0.27), sat + 8.0 * o, 0.45, 0.04)
	await _sleep(0.32)
	m.foot(other, here * Vector3(-o * 0.13, 0, 0.29), sat - 8.0 * o, 0.48, 0.05)
	await _sleep(0.34)
	Sfx.play_from("armour_move", self, m.rig.position, -11.0)
	# Up over them.
	var up := Transform3D(Basis(Vector3.UP, deg_to_rad(half)), root).affine_inverse() * (here * Vector3(0, 0, 0.27))
	m.shift(root, half, 0.85)
	m.seat(Vector3(up.x, 0.43, up.z), 0.85)
	await _sleep(0.50)
	m.let_go(other, 0.6)
	await _sleep(0.25)
	# One knee, and the other.
	m.base("life/kneel", 0.9, 2.3, 0.0)
	m.shift(root, ahead, 1.05)
	m.foot(other, there * Vector3(-o * 0.12, 0, -0.43), ahead - 5.0 * o, 0.62, 0.05, 56.0)
	m.seat(Vector3(0, 0.48, 0.0), 0.8)
	await _sleep(0.52)
	Sfx.play_from("armour_move", self, m.rig.position, -14.0)
	m.foot(first, there * Vector3(o * 0.12, 0, -0.42), ahead + 5.0 * o, 0.62, 0.05, 56.0)
	m.let_go(first, 0.6)
	await _sleep(0.40)
	if ahead == yaw:
		return
	m.turn("spine", Vector3(8, 0, 0), 0.7)
	m.turn("chest", Vector3(8, signf(turn) * 14.0, 0), 0.4)
	await _sleep(0.14)
	m.shift(root, yaw, 0.95)
	m.turn("chest", Vector3(6, 0, 0), 0.6, 0.35)
	there = Transform3D(Basis(Vector3.UP, deg_to_rad(yaw)), root)
	for s in (["r", "l"] if turn > 0.0 else ["l", "r"]):
		var so := 1.0 if s == "l" else -1.0
		m.foot(s, there * Vector3(so * 0.12, 0, -0.43), yaw + 5.0 * so, 0.60, 0.04, 56.0)
		await _sleep(0.26)
	await _sleep(0.42)


## Your hand on his shoulder. He pats it, twice, as if you're the one who needs it.
func _do_hand(_a: Array) -> void:
	await _need_sit()
	var l: VetLiftMan = man[lost]
	var m: VetLiftMan = man[mate]
	var sh := _near(true)                 # the shoulder towards you
	var o := 1.0 if sh == "l" else -1.0
	var on := func(): return l.on_him("chest", Vector3(o * 0.205, 1.468, 0.035))
	var reach := (on.call() as Vector3).distance_to(_eyes_of_you()) < 1.15
	var whose := _your_arm
	var with := "r"
	if reach:
		_have_arm()
		whose = _your_arm
		_your_arm.rig.visible = true
		_place_arm(on.call(), 1.0)
		await _beat
		_your_arm.hand("r", func():
			var way := (on.call() as Vector3) - _your_arm.rig.bone_pos("r_upper")
			way.y = -0.12
			return [on.call(), way.normalized() + l.way_on_him("chest", Vector3(-o * 0.35, 0, 0)), l.way_on_him("chest", Vector3(0, -1, -0.05)), 0.32, Vector3(-0.7, -0.7, 0)], 0.05)
		_to(self, "_arm_in", 1.0, 0.95)
		await _sleep(0.9)
	else:
		# (you're too far off: then it's his brother who does it, from his other side)
		sh = _near(false)
		o = 1.0 if sh == "l" else -1.0
		on = func(): return l.on_him("chest", Vector3(o * 0.200, 1.468, 0.030))
		whose = m
		with = _near(true)
		var mo := 1.0 if with == "l" else -1.0
		m.look(l.eyes, 0.5)
		m.turn("chest", Vector3(4, 10.0 * mo, 0), 0.8)
		m.hand(with, func(): return [on.call(), (m.rig.global_basis * Vector3(mo * 0.9, 0.05, 0.10)).normalized(), l.way_on_him("chest", Vector3(0, -1, -0.05)), 0.32, Vector3(mo * 0.6, -0.7, 0.2)], 0.9, Vector3(0, 0.08, 0.08))
		await _sleep(0.85)
	l.turn("chest", Vector3(-3, 0, 2.0 * o), 0.25)
	Sfx.play_from("hit_armour", self, l.rig.position + Vector3(0, 0.7, 0), -19.0, 0.0, 1.1)
	l.look(_eyes_of_you if reach else m.eyes, 0.6)
	await _sleep(0.8)
	var ps := "r" if sh == "l" else "l"
	var tap := {"y": 0.055}
	l.hand(ps, func():
		var p: Vector3 = whose.palm(with)
		return [p + l.way_on_him("chest", Vector3(0, 1, 0.15)) * (0.047 + float(tap.y)), l.way_on_him("chest", Vector3(o * 0.95, 0.10, -0.25)), l.way_on_him("chest", Vector3(0, -1, -0.1)), 0.22, Vector3(-o * 0.6, -0.2, 0.8)], 0.75, Vector3(0, 0.02, 0.09))
	await _sleep(0.8)
	for i in 2:
		_to(tap, "y", 0.0, 0.15)
		await _sleep(0.15)
		Sfx.play_from("hit_armour", self, l.rig.position + Vector3(0, 0.7, 0), -21.0, 0.0, 1.35)
		if i == 0:
			_to(tap, "y", 0.045, 0.19)
			await _sleep(0.24)
	await _sleep(0.95)
	_rest_hands(lost, [ps], 1.0)
	l.look_free(1.2)
	_leans_back(lost, 0.8)
	await _sleep(0.6)
	if reach:
		_to(self, "_arm_in", 0.0, 1.1)
		await _sleep(1.1)
		_your_arm.rig.visible = false
	else:
		_rest_hands(mate, [with], 1.0)
		_leans_back(mate, 0.9)
		await _sleep(0.6)


var _arm_in := 0.0

func _have_arm() -> void:
	if _your_arm != null:
		return
	var r := Kit.arm(self, "r")
	r.rotation_order = EULER_ORDER_YXZ
	_your_arm = VetLiftMan.on_rig(r)
	_your_arm.idle = false
	_your_arm.on = true
	_your_arm._w.jump(Vector3.RIGHT)
	r.visible = false
	man["you"] = _your_arm


## Your shoulder's below your eyes and to the right, and leans after what you
## reach for. Out of sight (k = 0) your arm hangs at your side.
func _place_arm(to: Vector3, k: float) -> void:
	var e := _you()
	var d := to - e.origin
	var flat := Vector3(d.x, 0, d.z).normalized()
	var right := flat.cross(Vector3.UP).normalized()
	var sh := e.origin + Vector3(0, -0.27, 0) + right * 0.17 - flat * 0.04
	var far := sh.distance_to(to)
	sh += (to - sh).normalized() * maxf(0.0, far - 0.60) * k
	sh += Vector3(0, -0.45, 0) * (1.0 - k) - flat * 0.25 * (1.0 - k)
	_arm_root = sh
	var r := _your_arm.rig
	r.global_basis = Basis(Vector3.UP, atan2(flat.x, flat.z))
	r.global_position = sh - r.global_basis * Vector3(-0.182, 1.404, 0.032)


func _tick_arm(_delta: float) -> void:
	if not _your_arm.rig.visible:
		return
	var l: VetLiftMan = man[lost]
	var o := 1.0 if _near(true) == "l" else -1.0
	_place_arm(l.on_him("chest", Vector3(o * 0.205, 1.468, 0.035)), _arm_in)
	(_your_arm._hands.r as VetLiftMan.Hand).w.jump(Vector3(1.0 if _arm_in > 0.0 else 0.0, 0, 0))
	# (on its way: short of the shoulder, and over it)
	(_your_arm._hands.r as VetLiftMan.Hand).off.jump(_your_arm.rig.global_basis.inverse() * Vector3(0, 0.02 - 0.30 * (1.0 - _arm_in) + 0.10 * sin(_arm_in * PI), 0) + Vector3(0, 0, -0.30 * (1.0 - _arm_in)))


## He leans his shoulder on yours, like a man on a bench.
func _do_lean(_a: Array) -> void:
	await _need_sit()
	var l: VetLiftMan = man[lost]
	var o := 1.0 if _near(true) == "l" else -1.0
	l.look_free(1.2)
	l.turn("pelvis", Vector3(-7, 0, 3.0 * o), 1.6)
	l.turn("spine", Vector3(-10, 0, 5.0 * o), 1.6)
	l.turn("chest", Vector3(-5, -2.0 * o, 5.0 * o), 1.6)
	l.turn("head", Vector3(-4, 6.0 * o, 9.0 * o), 1.9, 0.25)
	await _sleep(1.35)
	Sfx.play_from("armour_move", self, l.rig.position + Vector3(0, 0.6, 0), -13.0)
	_view.go(Vector3(0.018 * (-o) * (1.0 if side > 0 else 1.0), -0.006, 0), 0.6)
	_view.go(Vector3.ZERO, 1.6, 0.9)
	l.breathe(0.9, 10, 2.0)
	await _sleep(1.2)


## His breath goes. The wall has his back: his head goes over to one side
## against it, he slides down it a little, and he's still.
func _do_sleep(_a: Array) -> void:
	_settled()
	var l: VetLiftMan = man[lost]
	var m: VetLiftMan = man[mate]
	if how[lost] == "asleep":
		return
	l.shiver = 0.0
	var to: Transform3D = marks["wall_" + lost]
	if how[lost] == "plate":
		# He lets go of it, and sits back against the wall: a boot before him, the other one, and down.
		how[lost] = "sit"
		var first := _near(false)
		var last := _near(true)
		var by := 1.0 if first == "l" else -1.0
		var here := l.rig.global_transform
		var yaw := l.yaw_now()
		for s in ["l", "r"]:
			l.let_go(s, 0.7)
		l.turn("pelvis", Vector3(5, 0, 0), 0.8)
		l.turn("spine", Vector3(9, 0, 0), 0.8)
		l.turn("chest", Vector3(9, 0, 0), 0.8)
		l.seat(Vector3(0, 0.47, 0.05), 0.5)
		l.foot(first, here * Vector3(by * 0.13, 0, 0.18), yaw + 6.0 * by, 0.60, 0.08)
		await _sleep(0.46)
		l.foot(last, here * Vector3(-by * 0.13, 0, 0.21), yaw - 6.0 * by, 0.60, 0.08)
		l.seat(Vector3(0, 0.41, 0.03), 0.6)
		await _sleep(0.48)
		l.shift(to.origin, rad_to_deg(to.basis.get_euler().y), 1.15)
		l.seat(SITS.lost, 1.2)
		l.base("life/on_floor", 1.1, 0.0, 0.0)
		await _sleep(0.50)
		_sat_back(lost, 1.1)
		await _sleep(0.75)
		_rest_hands(lost)
		await _sleep(0.9)
	elif how[lost] != "sit":
		await _need_sit()
	how[lost] = "asleep"
	var o := 1.0 if _near(true) == "l" else -1.0       # over towards you
	l.breathe(1.1, 7, 0.8)
	l.look_free(1.8)
	l.idle = false
	m.look(l.eyes, 0.8)
	# The back of his head finds the wall.
	l.turn("pelvis", Vector3(-7, 0, 0), 1.8)
	l.turn("spine", Vector3(-8, 0, 0), 1.8)
	l.turn("chest", Vector3(-2, 0, 0), 1.8)
	l.turn("head", Vector3(7, 0, 0), 1.7)       # (his helmet against it, not his chin in the air: his neck isn't that long)
	await _sleep(1.5)
	l.breathe(0.55, 5, 2.0)
	await _sleep(1.0)
	# (one more, and he lets it go)
	l.breathe(1.0, 8, 0.5)
	await _sleep(0.9)
	l.breathe(0.0, 4, 2.2)
	# The hand on his thigh opens, and slides off it to the floor.
	var s := _near(true)
	var so := 1.0 if s == "l" else -1.0
	var slip := {"k": 0.24}
	l.hand(s, func():
		var k: Vector3 = l.seen.get(s + "_knee", Vector3.ZERO)
		var h: Vector3 = l.seen.get(s + "_hip", l.rig.global_position + Vector3(0, 0.5, 0))
		var b := l.rig.global_basis
		return [h.lerp(k, 0.52) + b * Vector3(so * 0.045, 0.070, 0), ((k - h).normalized() + b * Vector3(so * 0.1, 0, 0)).normalized(), b * Vector3(-so * 0.35, -0.95, -0.1), float(slip.k), Vector3(so * 0.95, -0.25, 0.3)], 1.0)
	_to(slip, "k", 0.05, 1.0)
	await _sleep(0.55)
	# His head goes over, and the rest of him after it, a hand's breadth down the wall.
	l.turn("head", Vector3(35, 5 * o, 17 * o), 2.3)
	await _sleep(0.55)
	l.seat(Vector3(-o * 0.03, 0.105, 0.015), 2.3)
	l.turn("pelvis", Vector3(-28, 0, 3 * o), 2.3)
	l.turn("spine", Vector3(-11, 0, 5 * o), 2.3)
	l.turn("chest", Vector3(1, 0, 5 * o), 2.3)
	Sfx.play_from("armour_move", self, l.rig.position + Vector3(side * 0.2, 0.7, 0), -15.0, 0.0, 0.8)
	Sfx.play_from("job_cloth", self, l.rig.position + Vector3(side * 0.2, 0.7, 0), -15.0, 0.0, 0.7)
	var yaw := l.yaw_now()
	var here := global_transform * to
	l.foot(s, here * Vector3(so * 0.19, 0.0, 0.70), yaw + 30.0 * so, 2.0, 0.0, -34.0)
	await _sleep(0.35)
	# (beside him, clear of the leg that has gone out to that side)
	l.hand(s, func():
		var b := l.rig.global_basis
		return [l.rig.global_transform * Vector3(so * 0.45, 0.045, 0.03), b * Vector3(so * 0.62, -0.05, 0.70), b * Vector3(so * 0.25, 0.95, 0.0), 0.06, Vector3(so * 0.9, 0.1, 0.05)], 1.2, Vector3(so * 0.12, 0.05, -0.03))
	await _sleep(1.05)
	Sfx.play_from("hit_armour", self, l.rig.position + Vector3(0, 0.05, 0), -20.0, 0.0, 0.85)
	# (the arm on his knee goes slack too, and slips down into his lap)
	var d := _near(false)
	var dn := -so
	l.hand(d, func(): return [l.on_him("pelvis", Vector3(dn * 0.045, 1.015, 0.175)), l.way_on_him("pelvis", Vector3(-dn * 0.80, -0.25, 0.45)), l.way_on_him("pelvis", Vector3(-dn * 0.1, -0.15, -1)), 0.16, Vector3(dn * 0.9, -0.5, 0.0)], 1.1, Vector3(0, 0.02, 0.05))
	await _sleep(1.6)


## The floor opens.
func _do_open(_a: Array) -> void:
	_settled()
	if _holed >= 2:
		return
	if _holed == 0:
		_make_hole(1)
	if not _cut.on and _cut.sweep < TAU * 0.99 or _cut.ring == 0:
		if not _cut.on:
			_start_cut(3.0)
		_last_of_cut()
	elif _cut.on:
		_last_of_cut()
	while _cut.on:
		await _beat
	var p: VetLiftMan = man.pilot
	_make_hole(2)
	_heat = 1.0
	_piece_goes(below.halves[0], Vector3(-0.6, 0.0, 0.8))
	_piece_goes(below.halves[1], Vector3(0.7, 0.1, -0.7), 0.22)
	_open_now = 0.6
	_to(self, "_open_now", 1.7, 0.7)
	Sfx.play_from("door_ram", self, Kit.HOLE, -8.0, 0.0, 0.8, -8.0)
	_bump(Vector3(0.1, -0.9, 0))
	var m: VetLiftMan = man[mate]
	m.look(to_global(Kit.HOLE), 0.35)
	p.take(0.1)
	p.sink(Vector3(0, -0.45, 0), 0.1)
	await _sleep(1.1)
	# Two gloves on the edge, and then his helmet.
	for s in ["l", "r"]:
		var o := 1.0 if s == "l" else -1.0
		# (he faces the back wall: his left is towards +x... whichever: out from his middle)
		p.hand(s, func():
			var b := p.rig.global_basis.orthonormalized()
			return [to_global(Kit.HOLE + Vector3(0, 0.012, 0)) + b * Vector3(o * 0.23, 0, Kit.LARGE - 0.02), b * Vector3(-o * 0.10, -0.05, 1), Vector3(0, -1, 0), 0.30, Vector3(o * 0.9, -0.4, 0)], 0.75 if s == "l" else 0.95, Vector3(0, 0.12, 0))
	p.look(func(): return m.eyes(), 0.5)
	p.sink(Vector3(0, 0.02, 0.10), 0.9)
	await _sleep(0.75)
	Sfx.play_from("hit_metal", self, Kit.HOLE, -14.0, 0.0, 1.4)
	p.shift(p.rig.position + Vector3(0, 0.20, 0), p.yaw_now(), 0.9)
	await _sleep(1.0)
	p.look(func(): return (man[lost] as VetLiftMan).eyes(), 0.6)
	await _sleep(0.9)


# ---------------------------------------------------------------- his rifle

## The one nearest to him: it's in the corner on this side.
func _his_rifle() -> Node3D:
	if arms == null:
		return null
	var who := "second" if side > 0.0 else "first"
	return (arms.loose[who] as Kit.Thing).node if arms.loose.has(who) else null


func _lap_rifle() -> Kit.Thing:
	return arms.loose["second" if side > 0.0 else "first"]


## Across his lap: the barrel past the knee that's towards you.
func _in_lap(l: VetLiftMan) -> Transform3D:
	var b := l.rig.global_basis.orthonormalized()
	var o := 1.0 if _near(true) == "l" else -1.0
	var way := (b * Vector3(o * 0.95, 0.10, 0.22)).normalized()
	return Transform3D(Basis.looking_at(way, (b * Vector3(0, 0.75, 0.6)).normalized()), l.on_him("pelvis", Vector3(-o * 0.07, 1.035, 0.325)))


func _on_rifle(m: VetLiftMan, s: String, secs := 0.6) -> void:
	var o := 1.0 if s == "l" else -1.0
	var fore := o == (1.0 if _near(true) == "l" else -1.0)
	m.hand(s, func():
		var x := _rifle_thing.now
		var at := x * (Vector3(0, 0.02, -0.24) if fore else Vector3(0, 0.0, 0.05))
		var up := x.basis.y.normalized()
		return [at + up * 0.034, m.rig.global_basis * Vector3(-o * 0.35, -0.45, 0.8), -up, 0.6, Vector3(o * 0.45, -0.7, -0.6)], secs, Vector3(0, 0.05, 0.02))


## He lays the rifle back in his brother's hands and sets his helmet straight.
func _do_rifle(_a: Array) -> void:
	_settled()
	var l: VetLiftMan = man[lost]
	var m: VetLiftMan = man[mate]
	if how[lost] != "asleep":
		await _do_sleep([])
	var g := _his_rifle()
	if g == null:
		return
	if _food.visible or _paper.visible:
		# (what he was given goes away first)
		var s := _near(true)
		m.hand(s, func(): return [m.on_him("chest", Vector3(0.03, 1.20, 0.17)), m.way_on_him("chest", Vector3(-0.3, 0.4, -0.3)), m.way_on_him("chest", Vector3(0, 0, -1)), 0.5], 0.6)
		if _paper.visible:
			_paper_thing.go(func(): return m.moved("chest") * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0.03, 1.20, 0.13)), 0.6)
		if _food.visible:
			_food_thing.go(func(): return m.moved("chest") * Transform3D(Basis.IDENTITY, Vector3(0.03, 1.12, 0.10)), 0.6)
		await _sleep(0.62)
		_paper.visible = false
		_food.visible = false
	# Off the wall and round on his knees, to face him.
	var root := Vector3(side * 0.75, 0, -0.50)
	var yaw := rad_to_deg(atan2(l.rig.position.x - root.x, l.rig.position.z - root.z + 0.05))
	var round := Basis(Vector3.UP, deg_to_rad(yaw))
	if how[mate] == "sit":
		how[mate] = "kneel"
		await _off_the_wall(m, root, yaw)
		m.look(l.eyes, 0.5)
	else:
		for s in ["l", "r"]:
			m.let_go(s, 0.7)
		how[mate] = "kneel"
		m.look(l.eyes, 0.5)
		m.turn("chest", Vector3(16, 0, 0), 0.6)
		m.turn("spine", Vector3(8, 0, 0), 0.6)
		m.shift(root, yaw, 1.25)
		m.seat(Vector3(0.0, 0.52, -0.02), 1.0)
		var near_ := "l" if side > 0.0 else "r"
		for s in ["l", "r"]:
			var o := 1.0 if s == "l" else -1.0
			m.foot(s, root + round * Vector3(o * 0.12, 0, -0.43), yaw + 5.0 * o, 0.80 if s == near_ else 1.05, 0.05, 56.0)
		m.base("life/kneel", 1.0, 2.3, 0.0)
		await _sleep(1.2)
	m.turn("chest", Vector3(2, 0, 0), 0.6)
	m.turn("spine", Vector3.ZERO, 0.6)
	m.seat(Vector3(0.0, 0.47, -0.08), 0.6)
	await _sleep(0.15)
	# His brother's rifle, from the corner behind him.
	_rifle_thing = _lap_rifle()
	_rifle_thing.put(g.global_transform)
	var gs := "l" if side > 0.0 else "r"
	var go := 1.0 if gs == "l" else -1.0
	# (which hand has the corner on its side)
	if (m.rig.global_transform.affine_inverse() * g.global_position).x * go < 0.0:
		gs = "r" if gs == "l" else "l"
		go = -go
	m.look(func(): return _rifle_thing.now.origin, 0.5)
	m.turn("chest", Vector3(4, 34 * go, 0), 0.7)
	m.turn("spine", Vector3(0, 22 * go, 0), 0.7)
	m.hand(gs, func():
		var x := _rifle_thing.now
		return [x * Vector3(0, 0.03, -0.17), (x.origin - m.rig.bone_pos(gs + "_upper")).normalized() + Vector3(0, 0.2, 0), -x.basis.y.normalized(), 0.75, Vector3(go * 0.8, -0.4, -0.3)], 0.8, Vector3(go * 0.08, 0.05, 0))
	await _sleep(0.85)
	Sfx.play_from("rack_grab", self, g.position, -14.0, 0.0, 0.9)
	var mine := func() -> Transform3D:
		var b := m.rig.global_basis.orthonormalized()
		return Transform3D(Basis.looking_at((b * Vector3(-go * 0.9, 0.25, 0.2)).normalized(), Vector3.UP), m.on_him("chest", Vector3(0.0, 1.10, 0.36)))
	# (round his side with it, not through him)
	_rifle_thing.go(mine, 1.05, m.rig.global_basis.orthonormalized() * Vector3(go * 0.28, 0.08, 0.13))
	m.turn("chest", Vector3(4, 0, 0), 0.9)
	m.turn("spine", Vector3.ZERO, 0.9)
	await _sleep(0.45)
	var fs := "r" if gs == "l" else "l"
	# (his other hand waits for it before his chest: it comes round from behind him)
	var got := {"u": 0.0}
	m.hand(fs, func():
		var x := (mine.call() as Transform3D).interpolate_with(_rifle_thing.now, float(got.u))
		return [x * Vector3(0, 0.0, 0.10) - Vector3(0, 0.03, 0), m.rig.global_basis * Vector3(0, 0.1, 0.95), Vector3(0, 1, 0), 0.55], 0.6, Vector3(0, 0, 0.10))
	await _sleep(0.50)
	_to(got, "u", 1.0, 0.25)
	await _sleep(0.25)
	m.look(l.eyes, 0.5)
	await _sleep(0.4)
	# Into his lap.
	# (he goes down onto his heels with it, and that's near enough: his back needn't do it all)
	m.gives = 0.55
	# (the weight of it draws him off the wall a little: his helmet leans on it, not in it)
	var lo := 1.0 if _near(true) == "l" else -1.0
	l.gives = 0.0
	l.turn("spine", Vector3(-7, 0, 5 * lo), 1.6)
	_rifle_thing.go(func(): return _in_lap(l), 1.2, Vector3(0, 0.08, 0))
	m.seat(Vector3(0.0, 0.375, -0.10), 1.2)
	m.turn("pelvis", Vector3(12, 0, 0), 1.2)
	m.turn("chest", Vector3(14, 0, 0), 1.1)
	m.turn("spine", Vector3(12, 0, 0), 1.1)
	m.look(func(): return _rifle_thing.now.origin, 0.6)
	await _sleep(1.15)
	Sfx.play_from("rifle_check", self, l.rig.position + Vector3(0, 0.3, 0), -16.0, 0.0, 0.8)
	# One of his hands on it, then the other: his brother lifts them there.
	for s in [_near(true), _near(false)]:
		var hs := "r" if (m.rig.global_transform.affine_inverse() * (l.palm(s) as Vector3)).x < 0.0 else "l"
		var ho := 1.0 if hs == "l" else -1.0
		m.hand(hs, func(): return [l.palm(s) + Vector3(0, 0.05, 0) - m.rig.global_basis.z * 0.02, m.rig.global_basis * Vector3(-ho * 0.2, -0.3, 0.9), Vector3(0, -1, 0), 0.5, Vector3(ho * 0.9, -0.5, -0.2)], 0.55, Vector3(0, 0.15, 0))
		await _sleep(0.55)
		_on_rifle(l, s, 0.95)
		await _sleep(0.95)
	# And his helmet, straight.
	m.look(func(): return l.eyes(), 0.6)
	# (the hand on the wall's side at his ear, its elbow down: there's no room for it beside him; the other
	# one round his chin: it doesn't reach as far as his other ear)
	var by := signf((l.rig.global_transform.affine_inverse() * m.rig.global_position).x)
	for s in ["l", "r"]:
		var o := 1.0 if s == "l" else -1.0
		if o * side < 0.0:
			m.hand(s, func(): return [l.on_him("head", Vector3(by * 0.035, 1.500, 0.190)), l.way_on_him("head", Vector3(-by * 0.90, 0.22, 0.10)), l.way_on_him("head", Vector3(0, 0.30, -0.95)), 0.30, Vector3(o * 0.9, -0.5, 0.0)], 0.8, Vector3(o * 0.06, 0.05, 0))
		else:
			m.hand(s, func(): return [l.on_him("head", Vector3(by * 0.128, 1.60, 0.055)), l.way_on_him("head", Vector3(0, 0.25, -0.9)), l.way_on_him("head", Vector3(-by, 0, 0)), 0.18, Vector3(o * 0.1, -1.0, 0.1)], 0.8, Vector3(o * 0.06, 0.05, 0))
	await _sleep(1.0)
	# (straight, and it leans on the wall by itself then)
	l.turn("head", Vector3(9, 3 * lo, 5 * lo), 1.3)
	l.turn("spine", Vector3(-1.5, 0, 5 * lo), 1.4)
	Sfx.play_from("armour_move", self, l.rig.position + Vector3(0, 0.9, 0), -16.0)
	await _sleep(1.9)
	m.turn("head", Vector3(12, 0, 0), 0.8)
	await _sleep(1.1)
	for s in ["l", "r"]:
		m.let_go(s, 0.9, 0.0 if s == "l" else 0.2)
	m.turn("head", Vector3.ZERO, 0.8)
	m.turn("pelvis", Vector3.ZERO, 1.0)
	m.turn("chest", Vector3(4, 0, 0), 0.9)
	m.turn("spine", Vector3.ZERO, 0.9)
	await _sleep(0.35)
	# (the boot on the wall's side first, well back: his brother's knee and his arm are there)
	m.take()
	how[mate] = "stand"
	m.base(arms.idle(mate), 1.6)
	await _rises(m, "l" if side > 0.0 else "r", 0.14)
	# His own, out of the other corner.
	if arms != null and not arms.has(mate):
		var whose := "first" if side > 0.0 else "second"
		await arms.fetch(mate, whose, [Vector3(side * 0.30, 0, -0.86)])
		var spot := Vector3(-side * 0.66, 0, -0.66)
		m.look(_eyes_of_you, 0.6)
		m.walk(spot, rad_to_deg(atan2(-spot.x, 0.9 - spot.z)), 0.9)
	m.look(_eyes_of_you, 0.7)
	await _sleep(0.8)
