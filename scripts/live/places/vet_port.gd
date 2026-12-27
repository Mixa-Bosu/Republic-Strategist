extends VetPlace
## The port of Chaleydonia, late evening, and the walk to 1140 Prism Court:
## the pad with the shuttle, the gate, the street, the square, the court. One
## walk without a cut, about 150 metres. (Scene 8.)
##
##   [place vet_port evening]
##   [do permits]            the droid at the gate looks them over, turns them the right way up, gives them back (done, 9 s)
##   [do gate]               the barrier lifts; before that you can't pass (done, 2.6 s)
##   [do hail]               the loudhailer hums and crackles (done, 1.2 s)
##   [do thunder]            light behind the towers, the rumble a second later, dust falls from an awning (done, 4 s)
##   [do dumpling second]    the hawker lifts the lid and hands him one; he bites it, and stands very still (done, 8 s)
##   [do wrap]               and buys another one, in paper, for later (done, 5 s)
##   [do dumpling second wrap]    only that one (done, 6 s)
##   [do look1140]           from now on: done("look1140") when you look straight at the number, or walk up to it, or have stood by the house for 14 s
##
## What stands where is in VetPortTown, who lives there in VetPortLife, the
## business at the cart in VetPortCart.

const PERMIT_SECS := 9.0
const LIFT_SECS := 2.6
const AMBIENT := 1.0
const HORNS := [Vector3(-5.6, 5.1, -48.9), Vector3(5.6, 5.3, -66.3), Vector3(-5.6, 5.2, -88.4), Vector3(15.6, 5.6, -122.6), Vector3(26.5, 5.4, -121.0)]

var town: VetPortTown
var life: VetPortLife
var cart: VetPortCart
var flying: VetPortFly
var ship: Node3D
var _sky: ShaderMaterial
var _haze: Array = []
var _blots: MultiMesh
var _feet: Array = []                # who has a soft shadow under him
var _t := 0.0
var _look_round := 0.0
var _seen_from := Vector3.INF
var _run := {}                       # the cue that is running -> seconds
var _permits: Array = []
var _stack: Node3D
var _to_you := Vector3.ZERO          # where the papers go when you have them
var _armed := false
var _stare := 0.0
var _near_it := 0.0
var _gate_at := -1
var _dust: Array = []
var _sounds: Array = []
var _droid_look := 0.0
var _case: Node3D
var _late: Array = []                # people who come once the place is there: far off, one a frame


func build(_args: Array) -> void:
	town = VetPortTown.new(self, false)
	town.pad()
	town.gate()
	town.street()
	town.square()
	town.court()
	town.finish()
	light = town.root
	VetPortKit.city(self, 1140, Vector2(12, -70), 235.0, VetPortTown.clear())
	_sky = VetPortKit.sky(self, Vector3(-0.35, 0, -1).normalized(), 0.6)
	VetPortKit.motes(self, 420)
	VetPortKit.traffic(self, [[Vector3(-160, 42, -70), Vector3(170, 50, -84), 7], [Vector3(60, 64, 120), Vector3(38, 58, -300), 8], [Vector3(-70, 78, -300), Vector3(-44, 70, 120), 6], [Vector3(190, 34, -150), Vector3(-150, 38, -168), 6]])
	flying = VetPortFly.new()
	add_child(flying)
	_weather()
	_ship()
	_floor()
	_marks()
	_people()
	_cameras()
	_noise()
	RenderingServer.frame_pre_draw.connect(_lamps)


func _exit_tree() -> void:
	if RenderingServer.frame_pre_draw.is_connected(_lamps):
		RenderingServer.frame_pre_draw.disconnect(_lamps)
	for p in _sounds:
		if is_instance_valid(p):
			(p as Node).queue_free()


# ================================================================ air, ship, floor

func _weather() -> void:
	env.background_color = Color("16294a")
	env.ambient_light_color = Color("6b8fc4")
	env.ambient_light_energy = AMBIENT
	env.fog_enabled = true
	env.fog_light_color = Color("315a92")
	env.fog_light_energy = 1.0
	env.fog_density = 0.0068
	env.fog_sky_affect = 0.0
	env.glow_bloom = 0.04
	env.tonemap_exposure = 1.6
	# What is left of the day comes from the end of the street, over the roofs.
	var dusk := DirectionalLight3D.new()
	add_child(dusk)
	dusk.look_at_from_position(Vector3(-0.35, 0.95, -0.55), Vector3.ZERO)
	dusk.light_color = Color("8fb0ea")
	dusk.light_energy = 0.42
	dusk.light_specular = 0.15
	dusk.shadow_enabled = false
	# Haze that lies in the street and drifts down it.
	for e in [[AABB(Vector3(-9, 0, -104), Vector3(18, 5, 58)), 60, 6.0, Color("6f9ccc"), 0.030], [AABB(Vector3(-24, 0, -40), Vector3(48, 4, 56)), 60, 7.0, Color("6f94c4"), 0.028],
		[AABB(Vector3(-12, 0, -128), Vector3(74, 5, 26)), 60, 6.5, Color("6f9ccc"), 0.030]]:
		var h := VetHaze.make(self, e[0], e[1], e[2], e[3], e[4])
		h.flow = Vector3(0.12, 0, 0.34)
		_haze.append(h)


func _ship() -> void:
	ship = AttackShuttle.create()
	add_child(ship)
	AttackShuttle.legs(ship, 1.0)
	AttackShuttle.wings(ship, 1.0)
	AttackShuttle.hatch(ship, 1.0)
	AttackShuttle.hatch_button(ship, 0.0, 1.0)
	# Her bay is lit, and it falls out over the ramp.
	VetPortKit.light(ship, Vector3(0, 2.75, -7.2), Color("ffb27a"), 1.5, 4.8, false, 40)
	VetPortKit.beam(ship, Vector3(0, 2.8, -8.6), Vector3(0, 0, -14.0), Color("ffb884"), 2.6, 46, 9.0, true, 40)
	VetPortKit.light(ship, Vector3(0, 2.7, -4.4), Color("ff9a6a"), 0.8, 3.6, false, 30)


func _floor() -> void:
	floor_at = town.floor_at
	for i in town.solids.size():
		if i == town.gate_box:
			_gate_at = boxes.size()
		solid(town.solids[i][0], town.solids[i][1], town.solids[i][2])
	for e in town.posts:
		post(e[0], e[1])
	# The shuttle: her nose and hull, her ramp, her folded wings.
	solid(Vector3(0, 0, -1.7), Vector3(4.9, 3, 16.6))
	solid(Vector3(0, 0, 3.5), Vector3(13.4, 3, 10.6))
	solid(Vector3(0, 0, -11.0), Vector3(1.9, 3, 2.6))
	# And nothing gets past the ends of the map, wherever it is.
	walls.append([Vector2(0, 1), 14.6])
	walls.append([Vector2(-1, 0), 18.6])
	walls.append([Vector2(0, -1), 126.9])
	walls.append([Vector2(1, 0), 62.2])


func _marks() -> void:
	mark("start", Vector3(0.0, 0, -13.6), 180.0)
	start = "start"
	mark("pilot", Vector3(1.55, 0, -12.5), 205.0)
	mark("first", Vector3(-1.5, 0, -12.7), 172.0)
	mark("second", Vector3(-2.6, 0, -13.5), 164.0)
	mark("gate", Vector3(0.1, 0, -34.7), 180.0)
	mark("droid1", Vector3(-1.72, 0, -36.75), 34.0)
	mark("droid2", Vector3(1.95, 0, -36.95), -14.0)
	mark("mast", Vector3(0, 0, -43.4), 180.0)
	mark("woman", Vector3(4.52, 0.12, -59.95), 118.0)
	mark("friend", Vector3(4.9, 0.12, -60.72), -10.0)
	mark("step_man", Vector3(-5.515, 0.12, -61.05), 90.0)
	mark("square", Vector3(0.6, 0, -106.2), 180.0)
	mark("corner", Vector3(6.4, 0, -109.6), 120.0)
	mark("court", Vector3(49.6, 0, VetPortTown.COURT_Z), 90.0)
	mark("door", Vector3(56.4, 0, VetPortTown.COURT_Z), 90.0)
	var c := VetPortKit.put(VetPortTown.CART_AT, VetPortTown.CART_YAW)
	marks["cart"] = c * Transform3D(Basis(Vector3.UP, PI), VetPortCart.BUYER)
	marks["hawker"] = c * Transform3D(Basis.IDENTITY, VetPortCart.SELLER)


# ================================================================ people

func _people() -> void:
	for r in ["pilot", "first", "second"]:
		var man := person(r, r, {"flour": 0.42})
		CrewBody.on_rig(man).upright = true
		man.play_anim("gest/idle_neutral", 0.0)
		# the shape of his suit throws the same shadow for a third of the price
		for g in man.find_children("clone_armor*", "GeometryInstance3D", true, false):
			VetPortTown.no_shadow(g)
		_feet.append(man)
	_case = VetPortCase.give(men.first)
	for i in 2:
		var d := DroidRig.create(false)
		add_child(d)
		d.transform = marks["droid%d" % (i + 1)]
		men["droid%d" % (i + 1)] = d
		circles.append([Vector2(d.position.x, d.position.z), 0.34])
		_feet.append(d)
	(men.droid1 as DroidRig)._gun.visible = false
	_papers()
	VetPortAfter.on(men.droid1, _droid_reads)

	life = VetPortLife.new(self, town)
	life.others = [men.first, men.second]
	for e in [["woman", "woman"], ["friend", "friend"], ["step_man", "step"], ["hawker", "hawker"]]:
		var at: Transform3D = marks[e[0]]
		var r := VetFolk.kind(self, at.origin, rad_to_deg(at.basis.get_euler().y), e[1])
		men[e[0]] = r
	var talk := [["life/talking", 4.0, 8.0], ["life/listening", 5.0, 9.0], ["gest/idle_neutral", 6.0, 9.0], ["gest/weight_shift", 9.0, 9.0]]
	var w := life.adopt(men.woman)
	var f := life.adopt(men.friend)
	VetPortLife.pair(w, f)
	life.does(w, [["life/talking", 5.0, 9.0], ["gest/idle_neutral", 4.0, 7.0], ["life/listening", 5.0, 8.0]])
	life.does(f, [["life/listening", 6.0, 10.0], ["gest/weight_shift", 9.0, 9.0], ["life/talking", 3.0, 5.0]])
	var s := life.adopt(men.step_man)
	VetPortLife.seat(men.step_man, (marks["step_man"] as Transform3D).origin, 90.0, 0.40)
	marks["step_man"].origin = (men.step_man as Node3D).position
	s.sits = true
	life.does(s, [["sitting_idle", 12.0, 20.0]])
	s.circle[1] = 0.2
	var h := life.adopt(men.hawker, 0.3)
	life.does(h, [["gest/idle_neutral", 7.0, 11.0], ["gest/weight_shift", 9.0, 9.0]])
	life.story = {"woman": w, "friend": f, "step_man": s, "hawker": h}
	cart = VetPortCart.new(self, town, h)
	_crowd(talk)
	for m in life.men:
		_feet.append(m.rig)
	_blots = VetPortKit.blots(self, 40)


## Everybody who isn't in the story. They are all past the gate, so they come
## one a frame while the picture fades in; building twenty people at once is a
## second and a half.
func _crowd(talk: Array) -> void:
	_late = [
		func(): life.stander("per", Vector3(-5.28, 0, -62.62), 74.0, [["gest/idle_neutral", 6.0, 9.0], ["gest/weight_shift", 9.0, 9.0]]).stares = true,
		func(): life.sitter("old", Vector3(-5.36, 0, -57.15), 90.0, 0.42),
		func(): life.stander("girl", Vector3(-5.05, 0, -72.2), -96.0, [["gest/idle_happy", 5.0, 8.0], ["life/listening", 4.0, 7.0], ["walk/chin", 6.0, 9.0]]),
		func(): VetPortLife.pair(life.stander("youth", Vector3(-4.9, 0, -73.05), -62.0, talk), life.men[-2]),
		func(): life.sitter("singer", Vector3(-5.12, 0, -92.32), -90.0, 0.66),
		func(): VetPortLife.pair(life.sitter("docker", Vector3(-5.12, 0, -93.44), -72.0, 0.66, [["sitting_talking", 8.0, 14.0], ["sitting_idle", 4.0, 7.0]]), life.men[-2]),
		func(): life.stander("miner3", Vector3(-8.7, 0, -118.2), 62.0, talk),
		func(): VetPortLife.pair(life.stander("docker", Vector3(-7.75, 0, -117.7), -118.0, [["life/listening", 5.0, 9.0], ["gest/idle_neutral", 6.0, 9.0], ["life/talking", 4.0, 6.0]]), life.men[-2]),
		func(): life.sweeper("sweeper", Vector3(4.4, 0, -118.6), 150.0),
		func(): life.sitter("nurse", Vector3(-3.565, 0, -114.463), 128.0, 0.42),
		func(): life.stander("old", Vector3(40.0, 0, -120.6), 20.0, talk)]
	# Those who are on their way: two miners going home along both pavements,
	# a clerk and a nurse the other way, two round the square and the court.
	var round_ := [Vector3(-4.28, 0, -101.6), Vector3(-4.28, 0, -86.0), Vector3(-4.28, 0, -68.0), Vector3(-4.28, 0, -50.4), Vector3(0, 0, -48.4), Vector3(4.28, 0, -51.2), Vector3(4.24, 0, -70.0), Vector3(4.28, 0, -88.0), Vector3(4.28, 0, -101.4), Vector3(0, 0, -102.8)]
	var other := round_.duplicate()
	other.reverse()
	var far := [Vector3(-5.0, 0, -109.6), Vector3(4.6, 0, -115.4), Vector3(11.0, 0, -116.6), Vector3(17.2, 0, -112.8), Vector3(20.4, 0, -108.6), Vector3(34.0, 0, -108.5), Vector3(44.6, 0, -108.6), Vector3(49.4, 0, -111.6), Vector3(49.6, 0, -116.8), Vector3(47.0, 0, -119.5), Vector3(34.0, 0, -119.6), Vector3(18.8, 0, -119.4), Vector3(9.0, 0, -121.4), Vector3(3.8, 0, -123.8), Vector3(-6.4, 0, -119.4)]
	var pair := [null]
	_late.append_array([
		func(): pair[0] = life.walker("miner", round_, "tired", 0.92, 0.10, null, 0.0, -0.18),
		func(): life.walker("miner2", round_, "heavy", 0.92, 0.0, pair[0], 1.3, -0.42),
		func(): life.walker("clerk", other, "stiff", 1.28, 0.30, null, 0.0, -0.32),
		func(): life.walker("nurse", other, "pad", 1.08, 0.80, null, 0.0, -0.32),
		func(): life.walker("girl", far, "jaunty", 1.24, 0.45),
		func(): life.walker("youth", far, "slouch", 1.05, 0.92)])


# ================================================================ the cameras of the old games

func _cameras() -> void:
	camera("ramp", Vector3(-9.2, 5.4, -24.6), Vector3(0.4, 1.4, -11.6), 52.0, AABB(Vector3(-19, -1, -20), Vector3(38, 9, 36)))
	camera("gate", Vector3(7.4, 4.9, -27.6), Vector3(-1.2, 1.4, -38.4), 56.0, AABB(Vector3(-19, -1, -38.0), Vector3(38, 9, 18)))
	camera("mast", Vector3(-5.4, 5.6, -52.6), Vector3(1.2, 1.9, -42.0), 62.0, AABB(Vector3(-7, -1, -48.6), Vector3(14, 9, 10.6)))
	camera("street", Vector3(5.3, 4.7, -47.0), Vector3(-1.4, 1.0, -59.0), 56.0, AABB(Vector3(-7, -1, -64.0), Vector3(14, 9, 15.4)))
	camera("shops", Vector3(-5.3, 4.6, -63.6), Vector3(1.6, 1.0, -75.6), 58.0, AABB(Vector3(-7, -1, -80.0), Vector3(14, 9, 16.0)))
	camera("tea", Vector3(5.3, 4.6, -80.2), Vector3(-2.2, 1.2, -92.6), 58.0, AABB(Vector3(-7, -1, -104.0), Vector3(14, 9, 24.0)))
	camera("square", Vector3(-8.6, 6.0, -124.8), Vector3(4.6, 0.6, -110.6), 58.0, AABB(Vector3(-11, -1, -128), Vector3(27.5, 9, 24)))
	camera("cart", Vector3(3.2, 2.7, -110.6), Vector3(9.6, 1.25, -107.6), 48.0, AABB(Vector3(6.2, -1, -111.0), Vector3(6.4, 5, 6.0)))
	camera("court", Vector3(18.4, 5.8, -120.6), Vector3(44.0, 2.4, -113.2), 54.0, AABB(Vector3(16.5, -1, -122), Vector3(24, 9, 16)))
	camera("front", Vector3(41.4, 1.0, -119.2), Vector3(59.6, 4.9, -113.4), 58.0, AABB(Vector3(40.5, -1, -122), Vector3(24, 12, 16)))


# ================================================================ sounds

func _noise() -> void:
	_sounds = [Sfx.loop("city_far", self, -15.0), Sfx.loop("wind_ash", self, -25.0)]
	Sfx.loop_at("gen_hum", _spot(Vector3(5.5, 1.2, -38)), -16.0, 2.0, 12.0)
	Sfx.loop_at("engine_deep", _spot(Vector3(0, 2.0, 5)), -20.0, 4.0, 30.0)
	Sfx.loop_at("pot_boil", _spot(VetPortTown.CART_AT + Vector3(0, 1.2, 0)), -9.0, 1.4, 11.0)
	Sfx.loop_at("room_mess", _spot(Vector3(-6.6, 1.5, -93.6)), -15.0, 2.0, 15.0)
	Sfx.loop_at("holo_hum", _spot(Vector3(0, 8.0, -42)), -16.0, 4.0, 24.0)


func _spot(at: Vector3) -> Node3D:
	var n := Node3D.new()
	add_child(n)
	n.position = at
	return n


# ================================================================ every frame

func tick(delta: float) -> void:
	super(delta)
	_t += delta
	if not _late.is_empty():
		var before := life.men.size()
		(_late.pop_front() as Callable).call()
		for m in life.men.slice(before):
			_feet.append(m.rig)
	for h: VetHaze in _haze:
		h.tick(delta)
	life.tick(delta)
	flying.tick(delta)
	cart.tick(delta)
	_look_round -= delta
	for k: String in _run.keys():
		_run[k] += delta
		call("_go_" + k, float(_run[k]), delta)
	for i in _feet.size():
		var r: Node3D = _feet[i]
		var y := town.floor_at(Vector2(r.position.x, r.position.z)) if r.position.y < 0.8 else r.position.y
		_blots.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(0.95, 1, 0.95)), Vector3(r.position.x, y + 0.012, r.position.z)))
	if _armed:
		_look_for_it(delta)


## Which lamps burn and which throw shadows goes by where the picture is taken
## from (just before it is: a camera that cuts would see it change).
func _lamps() -> void:
	if not is_inside_tree():
		return
	var at := to_global(you().origin)
	if _look_round > 0.0 and at.distance_to(_seen_from) < 2.0:
		return
	_look_round = 0.25
	_seen_from = at
	town.lamps_near(at)


func _finish(what: String) -> void:
	_run.erase(what)
	done.emit(what)


func you() -> Transform3D:
	var c := get_viewport().get_camera_3d()
	return global_transform.affine_inverse() * c.global_transform if c != null else marks[start]


func cue(what: String, args := []) -> bool:
	if super(what, args):
		return true
	match what:
		"permits":
			_run["permits"] = 0.0
		"gate":
			_run["gate"] = 0.0
			Sfx.play_at("servo_turn", _spot(Vector3(3.36, 1.1, -38)), 0.0, 0.0, 0.8)
		"thunder":
			_run["thunder"] = 0.0
		"hail":
			_run["hail"] = 0.0
		"dumpling":
			var who := "second"
			for a in args:
				if men.has(String(a)):
					who = String(a)
			cart.serve(men[who], "wrap" if "wrap" in args else "eat")
		"wrap":
			cart.serve(null, "more")
		"look1140":
			_armed = true
			_stare = 0.0
			_near_it = 0.0
		_:
			return false
	return true


## You look straight at the number, from less than 25 metres.
func _look_for_it(delta: float) -> void:
	var e := you()
	var h := Transform3D(Basis(Vector3.UP, deg_to_rad(-90)), VetPortTown.HOUSE)
	var o := h.affine_inverse() * e.origin
	var d := h.basis.inverse() * -e.basis.z
	var hit := false
	if d.z < -0.05 and o.z > 0.5:
		var at := o + d * (o.z - 0.3) / -d.z
		hit = absf(at.x) < 3.9 and absf(at.y - VetFront.NUMBER_Y) < 2.1 and Vector2(o.x, o.z).length() < 25.0
	_stare = _stare + delta if hit else 0.0
	_near_it += delta if o.z < 22.0 else 0.0
	# (and whoever walks right up to the house has found it, wherever he looks: the door is no wall)
	if Vector2(o.x, o.z).length() < 9.0: _near_it = 99.0
	# (whoever looks at everything but the number is told after a while all the same)
	if _stare > 0.3 or _near_it > 14.0:
		_armed = false
		done.emit("look1140")


# ================================================================ the gate

func _papers() -> void:
	_stack = Node3D.new()
	_stack.name = "Permits"
	add_child(_stack)
	var s := VetPortPile.new()
	var blue := VetPortKit.paint("8fb4cc", 0.7)
	for i in 3:
		var y := -0.0022 * i
		s.box(Vector3(0.15, 0.215, 0.0016), Vector3(0.004 * i, 0.003 * i, y), VetPortKit.PAPER if i else VetPortKit.paint("e9e2cd", 0.8), Vector3(0, 0, i * 1.6), 0.0)
	# (the back is what you see of them: a crest, a bar, a line that says which way is up)
	s.box(Vector3(0.13, 0.024, 0.0006), Vector3(0, 0.084, -0.0058), VetPortKit.paint("2f5f86", 0.7), Vector3.ZERO, 0.0)
	s.box(Vector3(0.05, 0.062, 0.0006), Vector3(-0.036, 0.022, 0.0012), blue, Vector3.ZERO, 0.0)
	for i in 5:
		s.box(Vector3(0.056 if i % 2 else 0.044, 0.004, 0.0006), Vector3(0.035, 0.044 - i * 0.011, 0.0012), VetPortKit.DARK, Vector3.ZERO, 0.0)
	s.box(Vector3(0.13, 0.02, 0.0006), Vector3(0, 0.084, 0.0012), VetPortKit.paint("2f5f86", 0.7), Vector3.ZERO, 0.0)
	s.commit(_stack, VetPortKit.own(0.05), true, "Papers")
	VetKit.words(_stack, "PERMIT", Vector3(0, 0.02, -0.0062), 180, 0.00055, Color("26475f"), 48, 0.8)
	VetKit.words(_stack, "3", Vector3(0, -0.055, -0.0062), 180, 0.0009, Color("a83a28"), 48, 0.8)
	_stack.visible = false


func _go_permits(t: float, _delta: float) -> void:
	if t > PERMIT_SECS:
		_stack.visible = false
		_finish("permits")


## The papers in the droid's hand, and the hand under them. He gets them from
## you, reads them upside down, turns them round, reads them again and gives
## them back.
func _droid_reads(delta: float) -> void:
	var d: DroidRig = men.droid1
	var t := float(_run.get("permits", -1.0))
	if d._sk == null:
		return
	# (his clip has him stand sideways, for a rifle he hasn't got)
	var spine := d._sk.find_bone("ValveBiped.Bip01_Spine")
	if spine != -1:
		var here := d.global_transform.affine_inverse() * d._sk.global_transform
		var across := here.basis * (d._sk.get_bone_global_pose(d._arm_l[0]).origin - d._sk.get_bone_global_pose(d._arm_r[0]).origin)
		var off := atan2(-across.z, across.x)
		var b := d._sk.get_bone_global_pose(spine).basis.orthonormalized()
		var up := (here.basis.inverse() * Vector3.UP).normalized()
		BodyLayer._set_global(d._sk, spine, (Basis(up, -off * 0.85) * b).get_rotation_quaternion())
	if t < 0.0:
		return
	var A := VetPortAfter
	var inv := d.global_transform.affine_inverse() * global_transform
	var y := you()
	var yours := inv * (y.origin - y.basis.z * 0.42 - y.basis.y * 0.52 + y.basis.x * 0.12)
	# (you're a step away: the papers come across the last bit by themselves)
	var give := Vector3(clampf(yours.x * 0.35, -0.22, 0.22), 1.16, 0.56)
	var read := Vector3(-0.035, 1.30, 0.37)
	var got := A.ease_(t, 0.35, 0.95)
	var up := A.ease_(t, 1.0, 1.8) * (1.0 - A.ease_(t, 7.0, 7.7))
	var gone := A.ease_(t, 8.0, 8.55)
	var at := give.lerp(read, up)
	at.y += 0.006 * sin(t * 2.3) * up
	var tip := lerpf(-52.0, -14.0, up)
	var spin := 180.0 * (1.0 - A.ease_(t, 3.7, 5.2))        # upside down until then
	var lean := 5.0 * sin(t * 1.3) * up
	var face := Basis(Vector3.UP, PI) * Basis(Vector3.RIGHT, deg_to_rad(tip))
	var card := Transform3D(face * Basis(Vector3.BACK, deg_to_rad(spin + lean)), at)
	var held := card
	if got < 1.0 or gone > 0.0:
		var k := (1.0 - got) if got < 1.0 else gone
		card = Transform3D(card.basis.slerp(inv.basis * y.basis * Basis(Vector3.RIGHT, deg_to_rad(-60)), k), card.origin.lerp(yours, k) + Vector3(0, 0.05 * sin(PI * k), 0))
	_stack.visible = t > 0.35 and t < 8.52
	_stack.global_transform = d.global_transform * card
	# His right hand holds the edge that is down when he gets them, and goes
	# round with it; his left one takes over at the bottom.
	var to_rig := d.global_transform.affine_inverse() * d._sk.global_transform
	var w := A.ease_(t, 0.0, 0.7) * (1.0 - A.ease_(t, 8.3, 9.0))
	var a := deg_to_rad(180.0 - spin)
	var rim := face * Vector3(sin(a) * -0.085, -cos(a) * 0.112, 0.0)
	var n := face * Vector3(0, 0, -1)                       # towards you
	var free_r := Vector3(-0.24, 1.0, 0.2)
	var r_at := free_r.lerp(held.origin + rim, w)
	_droid_hand(d, to_rig, "R", r_at, (n * 0.25 - rim.normalized() * 0.9 + Vector3(0.25, 0, 0)).normalized(), n, w)
	var l_w := A.ease_(t, 4.5, 5.3) * (1.0 - A.ease_(t, 8.1, 8.8))
	var l_near := A.ease_(t, 2.9, 3.6) * (1.0 - A.ease_(t, 8.1, 8.8))
	var l_edge := face * Vector3(0.082, -0.03 - 0.075 * l_w, 0.0)
	var free_l := Vector3(0.24, 0.98, 0.16)
	_droid_hand(d, to_rig, "L", free_l.lerp(held.origin + l_edge, l_near), (n * 0.25 + Vector3(-0.6, 0.55, 0)).normalized(), n, w)
	# He looks from the one line to the next, puts his head on one side, and
	# shows it to the other one.
	var head := d._sk.find_bone("ValveBiped.Bip01_Head1")
	if head != -1:
		var nod := 14.0 * up + 4.0 * sin(t * 1.9) * up
		var side := 13.0 * A.hump(t, 2.6, 3.2, 4.4, 5.0) - 9.0 * A.hump(t, 5.6, 6.1, 6.6, 7.0)
		var q := Quaternion(Vector3.RIGHT, deg_to_rad(nod)) * Quaternion(Vector3.BACK, deg_to_rad(side))
		var g := to_rig * d._sk.get_bone_global_pose(head)
		BodyLayer._set_global(d._sk, head, (to_rig.basis.orthonormalized().inverse() * Basis(q) * g.basis.orthonormalized()).get_rotation_quaternion())


func _droid_hand(d: DroidRig, to_rig: Transform3D, s: String, at: Vector3, fingers: Vector3, back: Vector3, w: float) -> void:
	if w <= 0.001:
		return
	var arm: Array = d._arm_r if s == "R" else d._arm_l
	var hand := d._hand_r if s == "R" else d._hand_l
	var keep := {}
	for i in [arm[0], arm[1], hand]:
		keep[i] = d._sk.get_bone_pose_rotation(i)
	d._grasp(to_rig, arm, hand, at, Basis(fingers, back, Vector3.ZERO), s, [[30.0, 70.0, 95.0], [34.0, 76.0, 100.0]])
	if w < 0.999:
		for i in keep:
			d._sk.set_bone_pose_rotation(i, (keep[i] as Quaternion).slerp(d._sk.get_bone_pose_rotation(i), w))


func _go_gate(t: float, _delta: float) -> void:
	var u := VetPortAfter.ease_(t, 0.15, LIFT_SECS - 0.25)
	# (it bounces once on its stop)
	var k := u + 0.012 * sin((t - LIFT_SECS + 0.3) * 16.0) * exp(-(t - LIFT_SECS + 0.3) * 6.0) * float(t > LIFT_SECS - 0.3)
	town.raise_arm(k)
	if u > 0.62 and _gate_at >= 0:
		boxes[_gate_at] = [Transform2D(0.0, Vector2(9999, 9999)), Vector2.ZERO]
		_gate_at = -1
	if t > LIFT_SECS + 0.5:
		town.raise_arm(1.0)
		_finish("gate")


# ================================================================ guns, a long way off

func _go_thunder(t: float, delta: float) -> void:
	var A := VetPortAfter
	var k := A.hump(t, 0.0, 0.07, 0.1, 0.34) * 0.8 + A.hump(t, 0.36, 0.42, 0.46, 0.95) + A.hump(t, 1.5, 1.58, 1.62, 2.0) * 0.45
	VetPortKit.flash(k, Vector3(-0.35, 0.15, -1).normalized())
	_sky.set_shader_parameter("flash", k)
	env.ambient_light_energy = AMBIENT * (1.0 + 0.16 * k)
	town.hum(A.hump(t, 1.1, 1.5, 2.2, 3.6))
	if t >= 1.0 and t - delta < 1.0:
		Sfx.play("boom_far_1", -3.0, 0.0, 0.7)
		Sfx.play("thunder_far_1", -8.0, 0.0, 0.8)
	if t >= 1.25 and t - delta < 1.25:
		_dust_falls()
		Sfx.play_at("bay_rattle_1", _spot(_awning()), -10.0)
	if t >= 2.5 and t - delta < 2.5:
		Sfx.play("boom_far_2", -8.0, 0.0, 0.62)
	if t > 4.0:
		town.hum(0.0)
		_finish("thunder")


## The awning nearest to you.
func _awning() -> Vector3:
	var best: Vector3 = town.dust_at
	var from := you().origin
	for a: Vector3 in [Vector3(4.75, 2.45, -50.6), Vector3(-4.75, 2.45, -73.4), Vector3(4.75, 2.45, -100.6), Vector3(11.0, 2.4, -105.2)]:
		if a.distance_to(from) < best.distance_to(from):
			best = a
	return best


func _dust_falls() -> void:
	var at := _awning()
	var p := GPUParticles3D.new()
	p.amount = 90
	p.lifetime = 3.2
	p.one_shot = true
	p.explosiveness = 0.72
	p.visibility_aabb = AABB(Vector3(-5, -4, -5), Vector3(10, 8, 10))
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	m.emission_box_extents = Vector3(0.7, 0.05, 2.6) if absf(at.x) < 6.0 else Vector3(2.6, 0.05, 0.7)
	m.direction = Vector3.DOWN
	m.spread = 24.0
	m.initial_velocity_min = 0.1
	m.initial_velocity_max = 0.5
	m.gravity = Vector3(0.05, -0.62, 0.1)
	m.damping_min = 0.1
	m.damping_max = 0.3
	m.scale_min = 0.5
	m.scale_max = 1.5
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 0.12, 0.6, 1.0])
	fade.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, 1), Color(1, 1, 1, 0.5), Color(1, 1, 1, 0)])
	var g := GradientTexture1D.new()
	g.gradient = fade
	m.color_ramp = g
	p.process_material = m
	var q := QuadMesh.new()
	q.size = Vector2(0.34, 0.34)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.vertex_color_use_as_albedo = true
	mat.albedo_texture = VetKit.puff_tex()
	mat.albedo_color = Color(0.66, 0.72, 0.80, 0.16)
	q.material = mat
	p.draw_pass_1 = q
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(p)
	p.position = at
	p.finished.connect(p.queue_free)
	p.restart()


# ================================================================ the loudhailer

func _go_hail(t: float, delta: float) -> void:
	if t - delta <= 0.0:
		var best: Vector3 = HORNS[0]
		for h: Vector3 in HORNS:
			if h.distance_to(you().origin) < best.distance_to(you().origin):
				best = h
		var n := _spot(best)
		Sfx.play_at("radio_open", n, 4.0, 0.0, 0.7)
		var p := Sfx.loop_at("radio_static", n, -8.0, 6.0, 50.0)
		if p != null:
			get_tree().create_timer(5.5).timeout.connect(func():
				if is_instance_valid(p):
					Sfx.fade_out(p, 1.2))
	if t > 1.2:
		_finish("hail")
