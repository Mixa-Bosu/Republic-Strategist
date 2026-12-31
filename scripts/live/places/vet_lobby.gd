extends VetPlace
## The lobby of 1140 Prism Court: two storeys high, pillars, benches, planters
## with crystals, a desk with nobody at it, stairs with a chain, two lifts of
## which one works. The street and the front are behind the glass.
##
##   [place vet_lobby evening]    warm and whole, the way you walk in
##   [place vet_lobby night]      after the pilot's run: the glass is in, one
##                                pillar gone, one bitten, a red lamp on the lift
##   (dash)                       the same night before a shot was fired there:
##                                whole, locked, with its street. VetDash builds
##                                that one, and breaks it
##
##   [do lift_open]  [do lift_shut]

const KIT := preload("res://scripts/veteran/vet_lobby_kit.gd")
const STREET := preload("res://scripts/veteran/vet_lobby_street.gd")
const THINGS := preload("res://scripts/veteran/vet_lobby_things.gd")
const LEAF_SECS := 1.15
const SEES := 2400.0             # how far you see from in here: the night stands that far out
const BY_ELBOW := ["bench", "bench2", "planter_l", "planter_r", "planter_m", "planter_n", "desk", "crates", "gonk", "astromech", "holo"]

var state := "evening"
var solids := VetDashSolids.new()
var covers: Array[VetDashCover] = []
var front := {}
var lift := {}
var street := {}
var trolley := {}
var trolley_cover: VetDashCover
var hung: Array = []                 # lamps that flicker: [lamp, its light, how badly]
var red: OmniLight3D
var mouse: Node3D                    # the droid that does its rounds, in the evening
var _steps: Array[Rect2] = []         # what is left of the low wall: you step on it
var _lift_u := 0.0
var _lift_to := 0.0
var _t := 0.0
var _said := true


func build(a: Array) -> void:
	state = String(a[0]) if a.size() > 0 and String(a[0]) in ["evening", "night", "dash"] else "evening"
	var night := state != "evening"
	_sky(night)
	front = VetFront.build(self, {"evening": "evening", "night": "broken", "dash": "night"}[state], false)
	lift = KIT.room(self, night)
	KIT.car(self, night)
	KIT.chain(self, night)
	_things(night)
	street = STREET.build(self, rng, night)
	THINGS.towers_out(self, self)
	_light(night)
	if night:
		_street_things()
	_solid(night)
	floor_at = func(p: Vector2) -> float: return ground(p.x, p.y)
	tread_at = func(p: Vector2) -> float: return tread(p.x, p.y)
	_marks()
	_cams()
	if not night:
		var f := person("first", "first")
		var s := person("second", "second")
		f.play_anim("gest/idle_neutral", 0.0)
		s.play_anim("gest/idle_neutral", 0.0)
		(front.doors as VetFront.Doors).who = [f, s]
	if night:
		Sfx.loop("night_field", self, -14.0)
		Sfx.loop("wind_light", self, -12.0)
	else:
		Sfx.loop("room_hall", self, -10.0)
		Sfx.loop("city_far", self, -16.0)


## How high the floor is: the lobby is 0, the steps go down to the street.
func ground(x: float, z: float) -> float:
	if z <= 0.0:
		return 0.0
	if absf(x) < VetFront.WIDE / 2.0 - 0.3:
		return VetFront.ground_at(z)
	return KIT.STREET_Y


## The same for a boot whose ball is there: on the steps, the one it comes down
## on. Toes that would go into the next one are up on it already.
func tread(x: float, z: float) -> float:
	for r in _steps:
		if r.has_point(Vector2(x, z)):
			return KIT.STREET_Y + 0.25
	return maxf(VetFront.step_at(z - 0.06), KIT.STREET_Y) if z > VetFront.LANDING and absf(x) < VetFront.WIDE / 2.0 - 0.3 else ground(x, z)


func _sky(night: bool) -> void:
	VetKit.night(self, env, KIT.STREET_Y - 0.02, Color("1a2b4c") if night else Color("22406c"))
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_EXPONENTIAL
	env.fog_sky_affect = 0.0
	if night:
		env.ambient_light_color = Color("44566e")
		env.ambient_light_energy = 0.75
		env.fog_light_color = Color("26364c")
		env.fog_density = 0.010
		env.tonemap_exposure = 1.25
	else:
		env.ambient_light_color = Color("8a7a68")
		env.ambient_light_energy = 0.8
		env.fog_light_color = Color("3b5578")
		env.fog_density = 0.004
		env.tonemap_exposure = 1.2


# ================================================================ what is in it

func _things(night: bool) -> void:
	var pillars := []
	for i in 4:
		var p: Vector3 = KIT.PILLARS[i]
		if state == "dash":
			var c := VetDashCover.new().setup("pillar%d" % i, "pillar", p, Vector3(KIT.PILLAR + 0.02, KIT.H, KIT.PILLAR + 0.02), 0.0, 2, false)
			c.margin = 0.3
			for k in 3:
				c.states.append(KIT.pillar(self, p, k, i + 1))
			KIT.rubble(c.states[2], Vector3.ZERO, 1.35, 26, i + 3)
			covers.append(c)
		else:
			var s := 0
			if night:
				s = [1, 0, 0, 2][i]
			pillars.append(KIT.pillar(self, p, s, i + 1, not night))
			if s == 2:
				KIT.rubble(self, p, 1.7, 46, i + 3)
			elif s == 1:
				KIT.rubble(self, p + Vector3(0, 0, 0.5), 1.1, 18, i + 3)
	# The bench in the middle, and two along the walls.
	if state == "dash":
		var b := VetDashCover.new().setup("bench", "bench", Vector3(0.2, 0, -5.8), Vector3(2.16, 1.14, 0.7), 0.0, 1, true)
		b.states.assign([KIT.bench(self, b.at), KIT.bench_broken(self, b.at)])
		covers.append(b)
	elif night:
		KIT.bench_broken(self, Vector3(0.2, 0, -5.8))
	else:
		KIT.bench(self, Vector3(0.2, 0, -5.8))
	KIT.bench(self, Vector3(-5.75, 0, -11.0), 90.0)
	for e in [["planter_l", Vector3(-5.0, 0, -6.2), 0.0, 2], ["planter_r", Vector3(5.0, 0, -5.9), 0.0, 5]]:
		var n := KIT.planter(self, e[1], Vector3(1.6, 0.66, 0.95), e[2], 1.05, e[3])
		if state == "dash":
			var c := VetDashCover.new().setup(e[0], "planter", e[1], Vector3(1.66, 1.1, 1.0), e[2], 2, true)
			var bare := KIT._node(self, "PlanterBroken", e[1])
			KIT.planter(bare, Vector3.ZERO, Vector3(1.6, 0.4, 0.95), 4.0, 0.3, int(e[3]) + 1)
			KIT.rubble(bare, Vector3(0, 0, 0.3), 1.0, 22, int(e[3]))
			c.states.assign([n, bare])
			covers.append(c)
	KIT.planter(self, Vector3(-0.4, 0, -17.35), Vector3(1.1, 0.6, 0.7), 0.0, 1.0, 9)
	KIT.planter(self, Vector3(-5.6, 0, -16.9), Vector3(1.1, 0.6, 0.9), 0.0, 1.5, 11)
	KIT.desk(self, Vector3(4.9, 0, -13.4), night)
	KIT.letterboxes(self, Vector3(-6.45, 0, -14.2), 90.0)
	_house_things(night)
	# The cleaner's trolley: by the letterboxes; at night where somebody left it.
	var at := {"evening": Vector3(-5.6, 0, -8.6), "dash": Vector3(-1.75, 0, -8.9), "night": Vector3(-1.95, 0, -16.29)}[state] as Vector3
	trolley = KIT.trolley(self, at, 90.0 if state == "evening" else 0.0)
	if state != "evening":
		(trolley.tins[-1] as Node3D).visible = false      # (the mop: in the pilot's run it would stand before his face)
	if state == "dash":
		trolley_cover = VetDashCover.new().setup("trolley", "trolley", at, Vector3(0.78, 1.12, 1.06), 0.0, 99, true)
		covers.append(trolley_cover)
	if night:
		if state == "night":
			for t: Node3D in (trolley.tins as Array).slice(0, 4):
				t.visible = false
			KIT.glass_on(self, Vector2(-4.2, -8.6), Vector2(4.2, -0.1), 0.0, 520)
			KIT.glass_on(self, Vector2(-4.0, 0.2), Vector2(4.0, 2.0), 0.0, 60, 4, 0.8)
			for e in [[Vector3(-3, 1.55, -3.0), Vector3(0, 0, 1)], [Vector3(-5.7, 3.02, -18.0), Vector3(0, 0, 1)], [Vector3(-1.0, 0.0, -11.5), Vector3(0, 1, 0)], [Vector3(1.6, 0.0, -9.4), Vector3(0, 1, 0)],
					[Vector3(3.0, 0.6, -7.8), Vector3(0, 0, 1)], [Vector3(-1.2, 0.0, -14.6), Vector3(0, 1, 0)], [Vector3(2.5, 1.9, -18.0), Vector3(0, 0, 1)], [Vector3(-3.0, 2.5, -7.8), Vector3(0, 0, 1)]]:
				var m := KIT.scorch(self, e[0], e[1], rng.randf_range(0.5, 0.95))
				for n: Node3D in pillars:
					if Vector2(n.position.x - e[0].x, n.position.z - e[0].z).length() < 0.6:
						_lay_on(m, n)


## A mark on what is left of a pillar, not on the air where the rest of it was.
func _lay_on(m: MeshInstance3D, n: Node3D) -> void:
	var lay := func() -> void: m.mesh = VetDashFx._skin_of(n, m.global_transform, false)
	if is_node_ready():
		lay.call()
	else:
		ready.connect(lay, CONNECT_ONE_SHOT)


func _house_things(night: bool) -> void:
	THINGS.furnish(self, night)
	if not night and VetProps.PROPS.has("mouse_droid"):
		mouse = THINGS.Mouse.new()
		mouse.name = "MouseDroid"
		add_child(mouse)
		mouse.setup([Vector3(-4.0, 0, -16.2), Vector3(-4.0, 0, -9.9), Vector3(-4.0, 0, -2.2), Vector3(4.0, 0, -2.2), Vector3(4.0, 0, -11.0), Vector3(2.4, 0, -15.6)])





func _street_things() -> void:
	var y: float = KIT.STREET_Y
	var sp: Array = STREET.SPEEDERS
	for i in 2:
		var c := VetDashCover.new().setup("speeder%d" % i, "speeder", sp[i][0], Vector3(3.5, 1.08, 1.26), sp[i][1], 999, true)
		c.states.assign([street.speeders[i]])
		c.margin = 0.45
		covers.append(c)
	for i in 3:
		var at := Vector3(-11.4, y, 7.6 + i * 1.42)
		var c := VetDashCover.new().setup("wall%d" % i, "wall", at, Vector3(0.52, 1.07, 1.4), 0.0, 1, true)
		c.margin = 0.12
		c.states.assign([STREET.wall_bit(self, at, i + 1), STREET.wall_bit_broken(self, at, i + 1)])
		covers.append(c)
	for z in [6.72, 11.32]:
		var end := KIT._node(self, "WallEnd", Vector3(-11.4, y, z))
		VetKit.box(end, Vector3(0.62, 1.2, 0.34), Vector3(0, 0.6, 0), KIT.paint("dark"))
		VetKit.box(end, Vector3(0.72, 0.08, 0.44), Vector3(0, 1.22, 0), KIT.paint("kerb"))
		VetKit.weld(end)
	var k := VetDashCover.new().setup("cart", "cart", Vector3(-5.9, y, 9.6), Vector3(1.82, 1.8, 1.0), 254.0, 1, true)      # (its handle to the street: he sits against the other side)
	var b := VetDashCover.new().setup("skip", "skip", Vector3(-9.3, y, 5.35), Vector3(2.3, 1.2, 1.06), 0.0, 999, true)
	b.margin = 0.3
	b.states.assign([STREET.skip(self, b.at)])
	covers.append(b)
	k.states.assign([STREET.cart(self, k.at, 254.0), STREET.cart_broken(self, k.at, 254.0)])
	covers.append(k)
	# The corner he comes round.
	var corner := KIT._node(self, "Corner", Vector3(-28.4, y, 4.3))
	VetKit.box(corner, Vector3(1.0, 5.2, 2.8), Vector3(0, 2.6, 0), KIT.paint("house"))
	VetKit.box(corner, Vector3(1.16, 0.5, 2.96), Vector3(0, 0.25, 0), KIT.paint("dark"))
	VetKit.box(corner, Vector3(1.2, 0.24, 3.0), Vector3(0, 5.2, 0), KIT.paint("dark"))
	for i in 3:
		VetKit.box(corner, Vector3(1.02, 0.03, 2.82), Vector3(0, 1.4 + i * 1.2, 0), KIT.paint("dark"))
	VetKit.weld(corner)
	var q := VetDashCover.new().setup("corner", "corner", Vector3(-28.4, y, 4.3), Vector3(1.0, 5.2, 2.8), 0.0, 999, false)
	covers.append(q)
	if state == "night":
		for c in covers:
			if c.id in ["wall1", "cart"]:
				c.stands = false
	for c in covers:
		c.show_state()


## The boxes nobody walks or shoots through.
func _solid(night: bool) -> void:
	var w: float = KIT.W / 2.0
	var h: float = KIT.H
	# Walls, ceiling, walkways.
	for s in [-1.0, 1.0]:
		solids.add(Vector3(s * (w + 0.2), 3.0, -9.0), Vector3(0.4, 8.0, 18.4), 0.0, "wall")
		solids.add(Vector3(s * (w - KIT.WALK_W / 2.0), KIT.WALK_Y, -9.8), Vector3(KIT.WALK_W, 0.26, 16.4), 0.0, "walkway", false)
	solids.add(Vector3(0, h + 0.1, -9.0), Vector3(13.0, 0.2, 18.0), 0.0, "ceiling", false)
	solids.add(Vector3(0, -0.2, -9.0), Vector3(13.0, 0.4, 18.4), 0.0, "floor", false)
	# The far wall, with the holes in it that you can go into.
	var x := -w
	for e in [[KIT.LIFT_X, KIT.LIFT_W], [KIT.LIFT2_X, KIT.LIFT_W], [KIT.STAIR_X, KIT.STAIR_W]]:
		var to: float = float(e[0]) - float(e[1]) / 2.0
		solids.add(Vector3((x + to) / 2.0, 3.0, -18.2), Vector3(to - x, 7.0, 0.4), 0.0, "far")
		x = float(e[0]) + float(e[1]) / 2.0
	solids.add(Vector3((x + w) / 2.0, 3.0, -18.2), Vector3(w - x, 7.0, 0.4), 0.0, "far")
	solids.add(Vector3(0, 4.5, -18.2), Vector3(13.0, 4.4, 0.4), 0.0, "far", false)
	solids.add(Vector3(KIT.LIFT_X, 1.2, -18.26), Vector3(KIT.LIFT_W, 2.4, 0.12), 0.0, "lift")
	solids.add(Vector3(KIT.LIFT2_X, 1.2, -18.26), Vector3(KIT.LIFT_W, 2.4, 0.12), 0.0, "lift2")
	solids.add(Vector3(KIT.STAIR_X, 1.2, -18.05), Vector3(KIT.STAIR_W, 2.4, 0.3), 0.0, "stairs")
	# The car's own walls.
	for s in [-1.0, 1.0]:
		solids.add(Vector3(KIT.LIFT_X + s * 1.4, 1.3, -19.56), Vector3(0.3, 2.6, 2.5), 0.0, "car")
	solids.add(Vector3(KIT.LIFT_X, 1.3, -20.9), Vector3(2.8, 2.6, 0.3), 0.0, "car")
	# The front.
	for e in front.solids:
		var at: Vector3 = e[0]
		var size: Vector3 = e[1]
		var pane := size.z < 0.2
		if pane:
			solids.add(Vector3(at.x, 1.9, at.z), Vector3(size.x, 3.8, 0.14), e[2], "glass", true, state != "night")
		elif size.z > 3.0:
			solids.add(Vector3(at.x, -0.2, at.z), Vector3(size.x, 0.84, size.z), e[2], "cheek")
		else:
			solids.add(Vector3(at.x, 4.5, at.z), Vector3(size.x, 9.0, size.z), e[2], "front")
	solids.add(Vector3(0, 6.5, 0), Vector3(8.4, 5.4, 0.5), 0.0, "front", false)
	solids.add(Vector3(0, 5.3, 1.5), Vector3(13.0, 3.7, 3.0), 0.0, "front", false)
	solids.add(Vector3(0, 1.9, 0.0), Vector3(2.1, 3.8, 0.16), 0.0, "door", state != "night", state == "dash")
	# Things.
	for i in 4:
		var p: Vector3 = KIT.PILLARS[i]
		var gone := state == "night" and i == 3
		solids.add(p + Vector3(0, 0.45 if gone else 3.2, 0), Vector3(0.84, 0.9 if gone else 6.4, 0.84), 0.0, "pillar%d" % i)
	solids.add(Vector3(0.2, 0.57 if state != "night" else 0.25, -5.8), Vector3(2.16, 1.14 if state != "night" else 0.5, 0.7), 0.0, "bench")
	solids.add(Vector3(-5.75, 0.55, -11.0), Vector3(0.7, 1.1, 2.16), 0.0, "bench2")
	solids.add(Vector3(-5.0, 0.4, -6.2), Vector3(1.66, 1.0, 1.0), 0.0, "planter_l")
	solids.add(Vector3(5.0, 0.4, -5.9), Vector3(1.66, 1.0, 1.0), 0.0, "planter_r")
	solids.add(Vector3(-0.4, 0.35, -17.35), Vector3(1.16, 0.7, 0.8), 0.0, "planter_m")
	solids.add(Vector3(-5.6, 0.35, -16.9), Vector3(1.16, 0.7, 0.96), 0.0, "planter_n")
	solids.add(Vector3(5.04, 0.57, -13.4), Vector3(1.32, 1.14, 3.1), 0.0, "desk")
	solids.add(Vector3(6.0, 0.5, -13.0), Vector3(0.6, 1.0, 0.7), 0.0, "desk")
	solids.add(Vector3(5.65, 0.5, -14.63), Vector3(0.56, 1.0, 0.52), 0.0, "desk")
	solids.add(Vector3(-6.4, 1.3, -14.2), Vector3(0.36, 1.4, 2.5), 0.0, "boxes")
	solids.add(Vector3(6.1, 1.0, -3.0), Vector3(0.8, 2.0, 1.1), 0.0, "drinks")
	solids.add(Vector3(6.24, 1.0, -10.55), Vector3(0.52, 2.0, 2.14), 0.0, "lockers")
	solids.add(Vector3(-4.05, 0.6, -17.8), Vector3(0.7, 1.2, 0.4), 0.0, "holo")
	for e in THINGS.boxes_of():
		solids.add(e[0], e[1], 0.0, e[2])
	if not night:
		# (whoever walks by has his elbows out under a cloak: he goes round them that much wider)
		for b in solids.list:
			if b.tag in BY_ELBOW or b.tag.begins_with("pillar"):
				b.half += Vector3(0.12, 0.0, 0.12)
	var tp: Vector3 = (trolley.node as Node3D).position
	solids.add(tp + Vector3(0, 0.56, 0), Vector3(0.78, 1.12, 1.06), 0.0 if state != "evening" else 90.0, "trolley")
	if night:
		_street_solids()
	else:
		walls.append([Vector2(0, 1), -0.35])          # you came in, and you're not going out again
	# (one walks clear of what is on the walls at one's feet, and of the cable)
	for s in [-1.0, 1.0]:
		solids.add(Vector3(s * (w - 0.08), 0.5, -9.0), Vector3(0.16, 1, 18.0), 0.0, "side", true, false)
	solids.add(Vector3(-6.3, 0.5, -4.05), Vector3(0.4, 1, 0.35), 0.0, "cable", true, false)
	solids.plan(boxes)


func _street_solids() -> void:
	var y: float = KIT.STREET_Y
	solids.add(Vector3(-10.0, y - 0.2, 10.5), Vector3(52.0, 0.4, 16.0), 0.0, "floor", false)
	solids.add(Vector3(-10.0, 5.0, STREET.FAR_Z + 1.0), Vector3(54.0, 14.0, 2.0), 0.0, "far_houses", true, false)
	solids.add(Vector3(-21.0, 2.0, 1.71), Vector3(29.0, 6.0, 3.02), 0.0, "near_houses")
	solids.add(Vector3(11.4, 2.0, 1.71), Vector3(9.4, 6.0, 3.02), 0.0, "near_houses")
	walls.append([Vector2(-1, 0), 32.6])
	walls.append([Vector2(1, 0), 9.6])
	walls.append([Vector2(0, 1), 14.4])
	for c in covers:
		if c.kind in ["speeder", "wall", "cart", "corner", "skip"]:
			var size := c.size if c.stands else Vector3(c.size.x, 0.5, c.size.z)
			solids.add(c.at + Vector3(0, size.y / 2.0, 0), size, rad_to_deg(c.yaw), c.id)
	for z in [6.72, 11.32]:
		solids.add(Vector3(-11.4, y + 0.6, z), Vector3(0.62, 1.24, 0.34), 0.0, "wallend")
	solids.add(Vector3(-10.76, y + 0.28, 5.33), Vector3(0.5, 0.56, 0.8), 0.0, "bags")
	solids.add(Vector3(6.0, y + 0.55, 12.6), Vector3(3.6, 1.1, 2.6), 178.0, "parked")
	solids.add(Vector3(-31.8, y + 0.5, 12.7), Vector3(3.3, 1.0, 2.2), 3.0, "parked")
	for e in [[-26.5, 6.7], [-8.4, 6.7], [7.4, 6.7], [-31.5, 14.2], [-15.5, 14.2], [2.5, 14.2]]:
		solids.add(Vector3(e[0], y + 1.3, e[1]), Vector3(0.2, 2.6, 0.2), 0.0, "post", true, false)


## Something came down: what you walk round is less than it was. What is left of
## the low wall you step over, with your boots on top of it.
func fell(tag: String) -> void:
	var was: Array = solids.list.filter(func(b): return b.tag == tag)
	solids.drop(tag)
	if not was.is_empty():
		var b: VetDashSolids.Box = was[0]
		var foot := b.xf.origin.y - b.half.y
		var tall := 0.75 if tag.begins_with("pillar") else 0.34
		solids.add(Vector3(b.xf.origin.x, foot + tall / 2.0, b.xf.origin.z), Vector3(b.half.x * 1.9, tall, b.half.z * 1.9), rad_to_deg(b.xf.basis.get_euler().y), tag + "_stump", not tag.begins_with("wall"))
		if tag.begins_with("wall"):
			_steps.append(Rect2(b.xf.origin.x - 0.36, b.xf.origin.z - 0.78, 0.72, 1.56))
	solids.plan(boxes)


# ================================================================ light

func _light(night: bool) -> void:
	light = Node3D.new()
	add_child(light)
	# What is outside is on a layer of its own: the lamps that shine in through
	# the glass would paint a circle on the stone round it.
	for up: Node3D in [front.node] + get_children().filter(func(n): return n.name.begins_with("Street") or n.name.begins_with("Shop") or n.name.begins_with("Across")):
		for m in up.find_children("*", "GeometryInstance3D", true, false):
			(m as GeometryInstance3D).layers = 2
	for at: Vector3 in street.lamps:
		var l := ShipKit.lamp(light, at, Color("a9dcff"), 3.4 if night else 3.0, 11.0, false)
		l.omni_attenuation = 1.1
	if night:
		# The moon, and the street's own light through the front.
		var moon := DirectionalLight3D.new()
		light.add_child(moon)
		moon.look_at_from_position(Vector3(-9.0, 15.0, 17.0), Vector3.ZERO)
		moon.light_color = Color("86a8e0")
		moon.light_energy = 0.85
		moon.light_specular = 0.6
		moon.shadow_enabled = true
		moon.shadow_bias = 0.05
		moon.shadow_normal_bias = 1.6
		moon.shadow_blur = 1.2
		moon.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
		moon.directional_shadow_max_distance = 26.0
		var sp := ShipKit.spot(light, Vector3(2.4, 7.4, 13.5), Vector3(-0.4, 0.0, -6.0), Color("9cc2f4"), 7.0, 27, 40.0, true)
		sp.spot_attenuation = 0.35
		sp.shadow_bias = 0.10
		sp.shadow_normal_bias = 2.0
		sp.distance_fade_enabled = false
		sp.light_cull_mask = 1
		for x in [-3.4, 4.4]:
			ShipKit.spot(light, Vector3(x, 5.2, 5.2), Vector3(x * 0.35, 0, -9.0), Color("9cc2f4"), 3.6, 30, 26.0).light_cull_mask = 1
		for z in [-5.3, -12.7]:
			for s in [-1.0, 1.0]:
				var l := ShipKit.lamp(light, Vector3(s * 5.25, 2.5, z), KIT.WARM, 2.3, 5.6, false)
				hung.append([l, 2.3, 0.0 if z > -9.0 or s < 0.0 else 1.0])
		red = ShipKit.lamp(light, Vector3(KIT.LIFT_X, 1.7, -17.1), KIT.RED, 6.0, 7.5, false)
	else:
		for z in [-4.4, -13.2]:
			var l := ShipKit.spot(light, Vector3(0, 6.2, z), Vector3(0, 0, z - 0.4), Color("ffd6a0"), 7.5, 74, 14.0, z > -9.0)
			l.shadow_blur = 2.4
			l.spot_attenuation = 0.6
			ShipKit.lamp(light, Vector3(0, 4.6, z), Color("ffd6a0"), 2.4, 12.0, false)
			for s in [-1.0, 1.0]:
				ShipKit.lamp(light, Vector3(s * 5.2, 2.6, z - 1.0), Color("ffc27c"), 3.6, 6.4, false)
		ShipKit.lamp(light, Vector3(KIT.LIFT_X, 2.0, -19.2), Color("ffe4b8"), 2.4, 3.6, false)
		ShipKit.lamp(light, Vector3(4.6, 1.75, -12.3), Color("ffd59a"), 1.4, 2.6, false)
		ShipKit.spot(light, Vector3(0, 6.0, 7.0), Vector3(0, 0, -4.0), Color("6fa8f0"), 3.0, 34, 18.0).light_cull_mask = 1


# ================================================================ marks and cameras

func _marks() -> void:
	mark("start", Vector3(0, 0, -1.3), 180)
	mark("first", Vector3(-0.95, 0, -0.75), 180)
	mark("second", Vector3(0.95, 0, -0.75), 180)
	mark("middle", Vector3(-1.5, 0, -7.4), 180)
	mark("desk", Vector3(3.75, 0, -13.2), 90)
	mark("stairs", Vector3(KIT.STAIR_X - 0.4, 0, -17.0), 180)
	mark("lift", Vector3(KIT.LIFT_X, 0, -16.7), 180)
	mark("lift_first", Vector3(KIT.LIFT_X - 1.0, 0, -16.0), 160)
	mark("lift_second", Vector3(KIT.LIFT_X + 1.05, 0, -15.9), 200)
	mark("car", Vector3(KIT.LIFT_X, 0, -20.2), 0)
	mark("car_first", Vector3(KIT.LIFT_X - 0.72, 0, -19.4), 12)
	mark("car_second", Vector3(KIT.LIFT_X + 0.72, 0, -19.4), -12)
	mark("street", Vector3(0, KIT.STREET_Y, 8.0), 180)
	mark("street_from", Vector3(-29.6, KIT.STREET_Y, 4.9), 90)
	start = "start"


func _cams() -> void:
	var see: Variant = "first" if state == "evening" else Vector3(0, 1.0, -8.0)
	camera("front", Vector3(5.7, 3.0, -0.7), see if state == "evening" else Vector3(-1.4, 0.9, -4.6), 62, AABB(Vector3(-7, -1, -7.6), Vector3(14, 8, 9)))
	camera("middle", Vector3(-5.9, 4.95, -14.6), see if state == "evening" else Vector3(0.6, 0.8, -8.6), 58, AABB(Vector3(-7, -1, -12.6), Vector3(14, 8, 5)))
	camera("lifts", Vector3(5.8, 2.95, -10.9), see if state == "evening" else Vector3(-1.7, 1.0, -17.4), 56, AABB(Vector3(-7, -1, -18.2), Vector3(14, 8, 5.6)))
	camera("car", Vector3(KIT.LIFT_X - 1.05, 2.35, -20.55), Vector3(KIT.LIFT_X + 0.35, 1.1, -18.3), 74, AABB(Vector3(-3.3, -1, -21), Vector3(2.8, 4, 2.8)))
	camera("wide", Vector3(0.66, 2.02, -1.4), Vector3(-0.3, 1.35, -10.0), 66)
	if state != "evening":
		camera("street", Vector3(-31.6, 3.4, 12.6), Vector3(-14.0, 0.0, 8.0), 60, AABB(Vector3(-34, -2, 5), Vector3(46, 8, 14)))


# ================================================================ its own life

var _eye: Camera3D
var _eye_far := 0.0

## Whoever looks out of the front sees the sky over the street.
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
	_t += delta
	if _lift_u != _lift_to:
		_lift_u = move_toward(_lift_u, _lift_to, delta / LEAF_SECS)
		var u := TrooperRig.ease(_lift_u) * (KIT.LIFT_W / 2.0 - 0.04)
		var leaves: Array = lift.leaves
		for k in leaves.size():
			var s := -1.0 if k == 0 else 1.0
			(leaves[k] as Node3D).position.x = KIT.LIFT_X + s * (KIT.LIFT_W / 4.0 + u)
		if _lift_u == _lift_to and not _said:
			_said = true
			done.emit("lift_open" if _lift_to > 0.5 else "lift_shut")
	if mouse != null:
		var about: Array = men.values().map(func(r): return r.position)
		var eye := get_viewport().get_camera_3d()
		if eye != null:
			about.append(to_local(eye.global_position))
		mouse.tick(delta, about)
	for e in hung:
		if float(e[2]) > 0.0:
			var k := 1.0 if sin(_t * 1.7) + sin(_t * 4.1 + 1.0) > -1.1 else 0.25 + 0.5 * absf(sin(_t * 31.0))
			(e[0] as OmniLight3D).light_energy = float(e[1]) * lerpf(1.0, k, float(e[2]))
	if red != null:
		red.light_energy = 6.0 + sin(_t * 2.4) * 0.8


func cue(what: String, args := []) -> bool:
	if super(what, args):
		return true
	match what:
		"lift_open":
			Sfx.play_from("target_ping", self, Vector3(KIT.LIFT_X, 2.6, -17.8), -6.0, 0.0, 0.8)
			Sfx.play_from("lift_doors", self, Vector3(KIT.LIFT_X, 1.2, -18.0), -2.0)
			_lift_to = 1.0
			_said = false
			solids.drop("lift")
			solids.plan(boxes)
			return true
		"lift_shut":
			Sfx.play_from("lift_doors", self, Vector3(KIT.LIFT_X, 1.2, -18.0), -2.0, 0.02, 0.92)
			_lift_to = 0.0
			_said = false
			if not solids.list.any(func(b): return b.tag == "lift"):
				solids.add(Vector3(KIT.LIFT_X, 1.2, -18.26), Vector3(KIT.LIFT_W, 2.4, 0.12), 0.0, "lift")
				solids.plan(boxes)
			return true
	return false
