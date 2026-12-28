extends VetPlace
## The port of Chaleydonia, late evening, and the walk to 1140 Prism Court:
## the pad with the shuttle, the way round the gate (behind the tanks, through
## the fence, down the lane), the street, the square, the court. One walk
## without a cut, about 190 metres. (Scene 8.)
##
##   [place vet_port evening]
##   [do permits]            the droid at the gate goes through the docker's papers, turns them the right way up, gives them back (done, 11 s)
##   [do gate]               the bar lifts for the docker and comes down behind him (done when it's up, 3 s)
##   [do way second first]   off round the back: the first of these goes ahead and waves, the other one comes behind (VetWay)
##   [do way_done]           and they're the story's again
##   [do patrol]             three droids come up the street from the square
##   [do walls]              and your two look for a piece of wall near you: marks wall1, wall2 (wall0 is yours)
##   [do chat pad|low|lane|street|court]   what the three say when you talk to them, from here on (VetWayLines)
##   [do hail]               the loudhailer hums and crackles (done, 1.2 s)
##   [do thunder]            light behind the towers, the rumble a second later, dust falls from an awning (done, 4 s)
##   [do dumpling second]    the hawker lifts the lid and hands him one; he bites it, and stands very still (done, 8 s)
##   [do wrap]               and buys another one, in paper, for later (done, 5 s)
##   [do dumpling second wrap]    only that one (done, 6 s)
##   [do look1140]           from now on they look for the number (see `found`)
##
## Things to wait for that aren't a place: marks that come to you when it's so.
##   [wait_near cargo]       you're about to come out from behind the boxes
##   [wait_near lane]        you're through, in the lane behind the houses
##   [wait_near alley]       ... and out in the street
##   [wait_near patrol]      the patrol is near enough to talk about
##   [wait_near passed]      the patrol is past
##   [wait_near n1134]  [wait_near n1138]     you've got as far as that house
##   [wait_near found]       you have looked straight at 1140's number, or walked up to it, or stood about before it
##   [wait_near door]        you're on its steps
##
## Where nobody should see you one of your men fetches you back: the droids on
## the pad (VetWay), the barricade behind 1140, the gate from its other side,
## the patrol if you walk up to it.
##
## What stands where is in VetPortTown (VetWayYard, VetWayCourt), who lives
## there in VetPortLife, the business at the cart in VetPortCart, the one at the
## gate in VetWayGate.

const NOT_THAT_WAY := ["Not that way, sir. We don't want to be seen.", "That's five of them and a lamp, sir. Back this way.", "They've shut the street, sir. We won't ask why.",
	"No further, sir. They've got nothing to do but look.", "Sir. Wrong end of the street."]
const NOT_THE_GATE := ["That's the gate again, sir. From the wrong side.", "We've only just got round them, sir.", "Town's the other way, sir."]
const NOT_THEM := ["Let them by, sir. By the wall.", "Out of the road, sir. Nobody else is standing in it."]
## Free pieces of wall in the street: where he can stand with his back to it.
const WALLS := {-1.0: [-59.3, -65.2, -69.9, -75.6, -79.9, -83.6, -86.6, -100.2], 1.0: [-52.4, -63.4, -65.0, -69.9, -74.4, -79.2, -82.6, -86.3, -94.6, -99.0]}
const AMBIENT := 1.0
const HORNS := [Vector3(-5.6, 5.1, -48.9), Vector3(5.6, 5.3, -66.3), Vector3(-5.6, 5.2, -88.4), Vector3(15.6, 5.6, -122.6), Vector3(26.5, 5.4, -121.0), Vector3(55.4, 5.4, -120.9)]

var town: VetPortTown
var life: VetPortLife
var cart: VetPortCart
var flying: VetPortFly
var way: VetWay
var gate: VetWayGate
var patrol: VetWayPatrol
var _when := {}                      # mark -> () -> bool: it comes to you when that's so
var _met := {}                       # which of them have come
var _pull_at := 0.0
var _said_last := {}
var _droid_line := 0.0               # seconds till what a droid said goes from the screen
var _found := false
var ship: Node3D
var _sky: ShaderMaterial
var _haze: Array = []
var _blots: MultiMesh
var _feet: Array = []                # who has a soft shadow under him
var _t := 0.0
var _look_round := 0.0
var _seen_from := Vector3.INF
var _run := {}                       # the cue that is running -> seconds
var _armed := false
var _stare := 0.0
var _near_it := 0.0
var _dust: Array = []
var _sounds: Array = []
var _late: Array = []                # people who come once the place is there: far off, one a frame


func build(_args: Array) -> void:
	town = VetPortTown.new(self, false)
	town.pad()
	town.cargo()
	town.gate()
	town.street()
	town.square()
	town.court()
	town.barricade()
	town.finish()
	light = town.root
	VetPortKit.city(self, 1140, Vector2(12, -70), 235.0, VetPortTown.clear())
	_sky = VetPortKit.sky(self, Vector3(-0.35, 0, -1).normalized(), 0.6)
	VetPortKit.motes(self, 420)
	var lanes := [[Vector3(-160, 42, -70), Vector3(170, 50, -84), 7], [Vector3(60, 64, 120), Vector3(38, 58, -300), 8], [Vector3(-70, 78, -300), Vector3(-44, 70, 120), 6], [Vector3(190, 34, -150), Vector3(-150, 38, -168), 6]]
	VetPortKit.traffic(self, lanes)
	Flyby.lanes(self, lanes, 7.0)
	flying = VetPortFly.new()
	add_child(flying)
	_weather()
	_ship()
	_floor()
	_marks()
	_whens()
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
	walls.append([Vector2(1, 0), 71.2])


func _marks() -> void:
	mark("start", Vector3(0.0, 0, -13.6), 180.0)
	start = "start"
	mark("pilot", Vector3(1.55, 0, -12.5), 205.0)
	mark("first", Vector3(-1.5, 0, -12.7), 172.0)
	mark("second", Vector3(-2.6, 0, -13.5), 164.0)
	mark("gate", Vector3(0.1, 0, -34.7), 180.0)
	mark("docker", Vector3(-1.10, 0, -35.86), 215.0)
	mark("look1", Vector3(1.55, 0, -19.35), 180.0)
	mark("look2", Vector3(-1.35, 0, -19.55), 180.0)
	mark("wall1", Vector3(-5.5, 0.12, -59.3), 90.0)
	mark("wall2", Vector3(-5.5, 0.12, -65.2), 90.0)
	mark("town", Vector3(-4.6, 0.12, -53.6), 180.0)
	mark("this_side", Vector3(61.4, 0, -113.2), 250.0)
	for h: Array in VetWayYard.HIDES:
		mark("hide_" + String(h[0]), h[1], h[2])
	mark("droid1", Vector3(-1.72, 0, -36.75), 34.0)
	mark("droid2", Vector3(1.95, 0, -36.95), -14.0)
	mark("mast", Vector3(0, 0, -43.4), 180.0)
	mark("woman", Vector3(4.52, 0.12, -59.95), 118.0)
	mark("friend", Vector3(4.9, 0.12, -60.72), -10.0)
	mark("step_man", Vector3(-5.515, 0.12, -61.05), 90.0)
	mark("square", Vector3(0.6, 0, -106.2), 180.0)
	mark("corner", Vector3(6.4, 0, -109.6), 120.0)
	mark("court", Vector3(36.0, 0, VetPortTown.COURT_Z + 1.0), 90.0)
	mark("front", Vector3(62.1, 0, -116.6), 180.0)
	var c := VetPortKit.put(VetPortTown.CART_AT, VetPortTown.CART_YAW)
	marks["cart"] = c * Transform3D(Basis(Vector3.UP, PI), VetPortCart.BUYER)
	marks["hawker"] = c * Transform3D(Basis.IDENTITY, VetPortCart.SELLER)


# ================================================================ people

func _people() -> void:
	for r in ["pilot", "first", "second"]:
		var man := VetWayCloak.man(self, r, r, {"gun": r != "pilot"})
		CrewBody.on_rig(man).upright = true
		man.play_anim("gest/idle_neutral", 0.0)
		# the shape of his suit throws the same shadow for a third of the price
		# (and what's small on him, or under the cloth, throws none)
		for g: GeometryInstance3D in man.find_children("*", "GeometryInstance3D", true, false):
			var n := String(g.name)
			if ["clone_armor", "body_smd", "radio_hoses", "poncho_scarf"].any(func(b: String) -> bool: return n.begins_with(b)) or n.contains("visor"):
				VetPortTown.no_shadow(g)
			g.lod_bias = 0.6
		_feet.append(man)
	gate = VetWayGate.new(self, town)
	_feet.append_array([men.droid1, men.droid2, gate.docker.rig])
	way = VetWay.new(self, town)
	way.eye = you
	for w in way.droids:
		_feet.append(w)
	patrol = VetWayPatrol.new(self, town)
	patrol.says = func(line: String, i: int) -> void: _droid_says(line, i)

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
	_blots = VetPortKit.blots(self, 48)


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
	camera("front", Vector3(49.4, 3.4, -108.4), Vector3(62.6, 2.0, -119.6), 60.0, AABB(Vector3(40.5, -1, -125), Vector3(32, 12, 19)))


# ================================================================ sounds

func _noise() -> void:
	_sounds = [Sfx.loop("city_far", self, -15.0), Sfx.loop("wind_ash", self, -25.0), Sfx.loop("sky_traffic", self, -6.0)]
	Sfx.loop_at("gen_hum", _spot(Vector3(5.5, 1.2, -38)), -16.0, 2.0, 12.0)
	Sfx.loop_at("engine_deep", _spot(Vector3(0, 2.0, 5)), -20.0, 4.0, 30.0)
	Sfx.loop_at("cart_steam", _spot(VetPortTown.CART_AT + Vector3(0, 1.3, 0)), -7.0, 1.4, 12.0)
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
	gate.tick(delta)
	if way != null:
		way.tick(delta)
	patrol.tick(delta, you().origin)
	_far_off()
	_too_near()
	_marks_come()
	_not_there(delta)
	if _droid_line > 0.0 and stage != null:
		_droid_line -= delta
		if _droid_line <= 0.0 and (stage as LiveStage)._line != (stage as LiveStage)._strip:
			(stage as LiveStage)._strip_on = false
	if stage != null and (stage as LiveStage).walkabout.sneak:
		VetWayLow.of(stage as LiveStage)
	_look_round -= delta
	for k: String in _run.keys():
		_run[k] += delta
		call("_go_" + k, float(_run[k]), delta)
	for i in _feet.size():
		if not is_instance_valid(_feet[i]):
			continue
		var r: Node3D = _feet[i]
		var y := town.floor_at(Vector2(r.position.x, r.position.z)) if r.position.y < 0.8 else r.position.y
		_blots.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(0.95, 1, 0.95)), Vector3(r.position.x, y + 0.012, r.position.z)))
	if _armed:
		_look_for_it(delta)


## They go the way you went, so where you turned back on yourself one of them can
## end up where you stand: he steps aside.
func _too_near() -> void:
	var s := stage as LiveStage
	if s == null or not s.view in ["eyes", "free"] or s.me == null or s.me.speed > 0.15 or not s.walkabout.held.is_empty():
		return
	for id in ["first", "second"]:
		var m: LiveMan = s.men.get(id)
		if m == null or m.boss != s.me:
			continue
		var by := m.pos() - s.you_at()
		if by.length() < 0.75 and by.length() > 0.01:
			var f := s.you.forward()
			var right := Vector2(cos(s.you.yaw), -sin(s.you.yaw))
			by = by.normalized()
			s._make_way(Vector2(by.dot(right), by.dot(Vector2(f.x, f.z))), 0.0)
			return


## The pilot and the two at the gate stand still when you're a street away.
func _far_off() -> void:
	var eye := you().origin
	for id in ["pilot", "droid1", "droid2"]:
		var r: Node3D = men[id]
		var d := r.position.distance_to(eye)
		var awake := d < (34.0 if r.process_mode == Node.PROCESS_MODE_DISABLED else 38.0)
		if awake != (r.process_mode != Node.PROCESS_MODE_DISABLED):
			r.process_mode = Node.PROCESS_MODE_INHERIT if awake else Node.PROCESS_MODE_DISABLED
		if id != "pilot":
			r.visible = d < 60.0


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
		"permits", "gate":
			gate.start(what)
		"way":
			way.go(String(args[0]) if args.size() > 0 else "second", String(args[1]) if args.size() > 1 else "first")
		"way_done":
			way.let_go()
		"patrol":
			patrol.start(1.0 if you().origin.x < 0.0 else -1.0)
			for w in patrol.droids:
				_feet.append(w)
		"walls":
			_walls_near()
		"chat":
			if stage != null:
				for id in ["pilot", "first", "second"]:
					(stage as LiveStage).walkabout.chat(id, VetWayLines.of(id, String(args[0]) if args.size() > 0 else "pad"))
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


## You look straight at the number from less than fifteen metres. It is one of
## many, and no bigger: from further off nobody can say that it was this one.
func _look_for_it(delta: float) -> void:
	var e := you()
	var o := e.origin - VetPortTown.HOUSE
	var d := -e.basis.z
	var hit := false
	var near := Vector2(o.x, o.z).length()
	if d.z < -0.05 and o.z > VetFront.ROW + 0.5:
		var at := o + d * (o.z - VetFront.ROW) / -d.z
		hit = absf(at.x) < 1.6 and absf(at.y - VetFront.NUMBER_Y) < 1.2 and near < 15.0
	_stare = _stare + delta if hit else 0.0
	_near_it += delta if near < 14.0 else 0.0
	# (and whoever walks right up to the house has found it, wherever he looks)
	if near < 7.6 or (absf(o.x) < 6.0 and o.z < 5.6): _near_it = 99.0
	# (whoever stands about before it and looks at everything else is told after a while)
	if _stare > 0.3 or _near_it > 9.0:
		_armed = false
		_found = true
		done.emit("look1140")


# ================================================================ marks that come to you, and where you shouldn't be

func _whens() -> void:
	_when = {
		"cargo": func(p: Vector3) -> bool: return p.z < -16.9 or absf(p.x) > 7.5,
		"lane": func(_p: Vector3) -> bool: return way == null or way.done,
		"alley": func(p: Vector3) -> bool: return p.x > -7.6 and p.z < -48.0,
		"patrol": func(p: Vector3) -> bool: return patrol.over or patrol.walking and (patrol.near(p) < 19.0 or patrol.droids[0].position.z > p.z - 10.0),
		"passed": func(p: Vector3) -> bool: return patrol.over or patrol.walking and patrol.droids[-1].position.z > p.z + 6.0,
		"n1134": func(p: Vector3) -> bool: return p.x > 26.5 and p.z < -100.0,
		"n1138": func(p: Vector3) -> bool: return p.x > 45.0 and p.z < -100.0,
		"found": func(_p: Vector3) -> bool: return _found,
		"door": func(p: Vector3) -> bool: return absf(p.x - VetPortTown.HOUSE.x) < 6.0 and p.z < VetPortTown.HOUSE.z + 4.0}
	# (till then they are where you'd be when it's so, or a little past it)
	for e in [["cargo", 0.35, -18.9], ["lane", -14.55, -49.0], ["alley", -5.0, -55.6], ["patrol", -4.4, -190.0], ["passed", -4.4, -190.0], ["n1134", 29.4, -113.0], ["n1138", 47.6, -113.0], ["found", 62.1, -118.4], ["door", 62.1, -121.6]]:
		marks[e[0]] = Transform3D(Basis.IDENTITY, Vector3(e[1], 0, e[2]))


func _marks_come() -> void:
	var p := Vector3(you().origin.x, 0, you().origin.z)
	if stage != null:
		if not (stage as LiveStage).view in ["eyes", "free"]:
			return
		var feet: Vector2 = (stage as LiveStage).you_at()
		p = Vector3(feet.x, 0, feet.y)
	for k: String in _when:
		if not _met.has(k) and (_when[k] as Callable).call(p):
			_met[k] = true
		if _met.has(k):
			marks[k] = Transform3D(Basis.IDENTITY, p)


## One of your two, to fetch you back: whoever is with you.
func _by() -> String:
	if stage != null:
		for id in ["first", "second"]:
			var m: LiveMan = (stage as LiveStage).men.get(id)
			if m != null and m.boss == (stage as LiveStage).me:
				return id
	return "first"


## Another line than the one before.
func _one_of(lines: Array) -> String:
	var key: int = lines.hash()
	var i := randi() % lines.size()
	if _said_last.get(key, -1) == i:
		i = (i + 1) % lines.size()
	_said_last[key] = i
	return lines[i]


func _not_there(delta: float) -> void:
	_pull_at = maxf(0.0, _pull_at - delta)
	if stage == null or _pull_at > 0.0 or not (stage as LiveStage).walkabout.held.is_empty():
		return
	var p := you().origin
	if p.x > 66.4:
		_pull_at = 3.0
		(stage as LiveStage).pulled(_by(), "this_side", _one_of(NOT_THAT_WAY))
	elif absf(p.x) < 6.7 and p.z > -46.8 and p.z < -38.0:
		_pull_at = 3.0
		(stage as LiveStage).pulled(_by(), "town", _one_of(NOT_THE_GATE))
	elif patrol.walking and absf(p.x) < 3.3 and p.z < -47.0 and p.z > -104.0 and patrol.near(p) < 9.0:
		_pull_at = 3.0
		(stage as LiveStage).pulled(_by(), "wall0", _one_of(NOT_THEM))


## Where the three of you can stand by a wall, nearest first. (And they pass on
## the other side of the street.)
func _walls_near() -> void:
	var p := you().origin
	var side := -1.0 if p.x < 0.0 else 1.0
	patrol.over_to(-side)
	var all: Array = (WALLS[side] as Array).duplicate()
	all.sort_custom(func(a: float, b: float) -> bool: return absf(a - p.z) < absf(b - p.z))
	for i in 3:
		marks["wall%d" % [1, 2, 0][i]] = Transform3D(Basis(Vector3.UP, -side * PI / 2.0), Vector3(side * (5.45 if i < 2 else 5.2), VetPortTown.PAVE, all[i]))


## Said by one of them, over there. (It goes again by itself, whoever talks on.)
func _droid_says(line: String, _i := 0) -> void:
	if stage != null and not (stage as LiveStage).talking():
		_droid_line = 1.8 + line.length() / 18.0
		(stage as LiveStage)._strip_say("droid1" if _i % 2 == 0 else "droid2", line, false, "Droid", Color("#b98a4b"))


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
