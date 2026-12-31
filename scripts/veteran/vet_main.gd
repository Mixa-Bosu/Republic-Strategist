class_name VetMain
extends VetPart
## The pilot, off the ramp, with a pistol, a respirator on his back and another
## one by its handle. You play him: the way you all sneaked round this evening,
## but straight down the main street, through the droids. The dash (VetDash)
## begins where this ends.
##
##   begin({"filters": [71, 66, 68]})     what is left in the helmets upstairs
##   over({"how": "won", "filters": [..], "downed": n})
##
## WASD: run, the way the camera looks. Mouse: look, left: fire, right: aim.
## Space or Ctrl: behind something, and out from it. What hits him wears off
## when he stays down for a while; too much at once and he goes down for good
## (Ragdoll), they call him from upstairs, and it is again from the last
## checkpoint. The filters run meanwhile, but they never end it here.
##
## The pistol carries as far as a pistol does, and it gets hot: hold the trigger
## and it shuts itself off till the steam is out. The droids hear it: a bolt
## anywhere near them and the whole group is awake, and shoots back.

const RATE := 0.21               # seconds between two bolts
const RANGE := 34.0              # as far as it hits what the sight is on
const WIDE_OF := 0.022           # and how far off it goes past that (radians)
const HEAT := 0.105              # what a bolt puts on it: nine or ten in one go
const COOL_AFTER := 0.4          # seconds after the last one it begins to cool
const COOL := 0.5                # per second
const VENT := 1.8                # too hot: this long it does nothing
const HEARD := 36.0              # a shot wakes who is nearer than this,
const NEAR_THEM := 7.0           # and one that strikes this near to them, from however far
const HURT := 0.3                # one hit; at 1 he is down
const HEAL_AFTER := 2.8
const HEAL := 0.28               # per second
const REACH := 2.6
const FAR := 90.0
const AIR_RATE := 0.075
const AIR_LEAST := [62.0, 57.0, 59.0]     # no lower than this here: the dash needs the rest
const END := Vector2(32.6, -115.2)
const BLUE := Color("5ab4ff")
const RED := Color("ff4a2a")

## Who stands where. [group: how far along the way he has to be before they
## see him, then each: x, z, which way he looks, paint / "boss"]
const GROUPS := [
	{"from": 0.0, "who": [[-1.72, -36.75, 34.0, ""], [1.95, -36.95, -14.0, ""], [-10.6, -31.8, 70.0, "security"], [8.8, -33.0, -40.0, ""]]},
	{"from": 21.0, "who": [[-1.2, -61.8, 10.0, ""], [1.4, -63.2, -8.0, ""], [0.2, -67.6, 0.0, "boss"]]},
	{"from": 43.0, "who": [[2.4, -82.2, 12.0, ""], [-2.6, -89.6, 20.0, "security"], [-0.3, -92.6, -6.0, ""], [3.0, -97.8, 0.0, ""]]},
	{"from": 71.0, "who": [[-3.0, -107.4, 15.0, ""], [5.0, -110.6, -20.0, "boss"], [-5.4, -118.8, 30.0, ""], [8.4, -119.6, -30.0, "security"]]},
	{"from": 97.0, "who": [[41.0, -112.6, -90.0, ""], [43.6, -116.8, -90.0, ""], [47.0, -114.0, -90.0, ""]]},
]
## The checkpoints: how far along, what the place is called, where he starts
## from it (behind the nearest thing), which way he looks, and the first group
## that can still be there.
const PLACES := [
	[0.0, "Landing pad", Vector3(0.0, 0, -13.9), 0.0, 0],
	[25.0, "The gate", Vector3(-7.4, 0, -37.0), -12.0, 0],
	[40.0, "Main street", Vector3(2.5, 0, -51.2), 0.0, 1],
	[60.5, "Lamp square", Vector3(-2.1, 0, -74.2), 0.0, 1],
	[74.0, "Lower street", Vector3(2.5, 0, -87.3), 0.0, 2],
	[90.0, "The market", Vector3(0.6, 0, -103.0), 0.0, 2],
	[106.0, "Prism Court", Vector3(11.0, 0, -111.0), -90.0, 3],
]
## What they say upstairs when he doesn't answer any more. One after the other.
const CALLS := [
	[["second", "Pilot? ...Pilot, say something."], ["first", "Try again."]],
	[["first", "Pilot, come in."], ["second", "Come in. Please come in."]],
	[["first", "The shooting's stopped."], ["second", "That's good, isn't it? ...Pilot?"]],
	[["second", "I can't hear you running any more."], ["first", "Pilot. Answer me."]],
	[["first", "Pilot, how far are you?"], ["second", "...The line's still open."]],
]

var man: VetGunMan
var fx: BattleFx
var bits: VetDashFx
var eye := VetRunCam.new()
var sight: VetMainSight
var quick := DisplayServer.get_name() == "headless"      ## no time lost over what nobody sees
var pad := Callable()            ## a test plays: () -> {"move", "turn", "cover", "fire", "aim"}
var droids: Array[VetMainDroid] = []
var air := [71.0, 66.0, 68.0]
var hurt := 0.0
var at_place := 0                # the last of PLACES he got to
var downed := 0
var shots := 0
var hits := 0                    # on him
var restarts := 0
var clock := 0.0
var log_: Array = []
var _cover_key := false
var _was_key := false
var _fire := false
var _aim := false
var _up_for := 0.0               # how much longer he keeps it up after a shot
var _cool := 0.0
var heat := 0.0                  # 0 to 1: then it shuts itself off
var vent := 0.0                  # ... for this much longer
var _bloom := 0.0                # how much the last bolts have thrown his hand off
var _quiet := 9.0                # seconds since the last bolt
var _steam := 0.0
var _since := 9.0                # seconds since he was hit
var _whistled := 9.0             # ... and since one went by his ear
var _awake := {}                 # group -> the clock when it woke
var _air_at := []
var _busy := true
var _near := {}
var _near_for := 0.0
var _last: VetDashCover
var _said := {}
var _goal := ""
var _more := ""
var _leaving := false
var _soon: Array = []            # [clock, Callable]: what happens when a bolt gets there
var _on: VetMainDroid            # the one the sight is on
var _too_far: VetMainDroid       # ... and one it is on that this pistol doesn't reach
var _dead: Array = []            # who was down already at the last checkpoint: "group:which"
var _down := -1.0                # seconds since he fell
var _calls := 0
var _fading := false
var _fired := false
var _rng := RandomNumberGenerator.new()


func begin(what := {}) -> void:
	super(what)
	_rng.seed = 83
	set_up("vet_street")
	for i in 3:
		air[i] = float((what.get("filters", [71, 66, 68]) as Array)[i])
	var r := VetMen.make(place, "pilot", {"set": "loco", "pack": true, "hoses": false, "flour": 0.3, "gun": true, "pistol": true})
	man = VetGunMan.new()
	man.setup(r, place, place.solids, place.marks.start)
	man.stops = true
	man.load_up(place)
	man.on_step = _step
	place.men["pilot"] = r
	fx = BattleFx.new()
	fx.dust = Color("6d7a8c")
	place.add_child(fx)
	bits = VetDashFx.new().setup(place, cam)
	bits.men = [man]
	place.add_child(bits)
	sight = VetMainSight.new()
	hud.add_child(sight)
	hud.move_child(sight, 0)
	eye.setup(cam, place.solids)
	eye.floor_at = place.floor_at
	_holds()
	var from: Dictionary = what.get("at", {})
	at_place = clampi(int(from.get("place", 0)), 0, PLACES.size() - 1)
	_dead = (from.get("dead", []) as Array).duplicate()
	if from.has("filters"):
		for i in 3:
			air[i] = float(from.filters[i])
	for g in GROUPS.size():
		_stand(g)
	if droids.is_empty():
		var d := DroidRig.create(false, false, false, "b1", "")
		place.add_child(d)
		DroidWreck.cut(d)
		d.queue_free()
	else:
		DroidWreck.cut(droids[0].rig)
	_air_at = air.duplicate()
	_filters()
	man.aim_to = man.pos + Vector3(0, 1.3, -30)
	eye.snap(man)
	if at_place > 0:
		_starts_at()
	_say_goal("Reach 1140 Prism Court", "%d m" % ceili(metres()))
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	hud.fade_in(0.9)
	_busy = false


func skip() -> void:
	_end({"how": "won", "filters": [64, 59, 61], "downed": downed})


func _end(res: Dictionary) -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	finish(res)


## A group of them, each at his post, but for those who are down already.
func _stand(g: int) -> void:
	for i in (GROUPS[g].who as Array).size():
		var e: Array = GROUPS[g].who[i]
		if g < int(PLACES[at_place][4]) or _dead.has("%d:%d" % [g, i]):
			continue
		var d := VetMainDroid.new().setup(place, fx, Vector3(e[0], 0, e[1]), e[2], {"paint": "" if e[3] == "boss" else e[3], "boss": e[3] == "boss"})
		d.group = g
		d.which = i
		d.foe = man
		d.may = _may
		d.taken = _taken
		d.fired.connect(_incoming)
		d.fell.connect(_fell)
		droids.append(d)


## What a droid's pieces come to lie against, or on, and what a bolt leaves its
## mark on: all that stops a bolt, the round speeders and the cast blocks as they
## are drawn.
func _holds() -> void:
	var hold := Solid.new()
	place.add_child(hold)
	var round_ones := place.find_children("Speeder*", "Node3D", true, false)
	for n: Node3D in round_ones:
		hold.add(n)
	var boxes := []
	var cast := StaticBody3D.new()
	cast.collision_layer = Solid.LAYER
	cast.collision_mask = 0
	hold.add_child(cast)
	for b: VetDashSolids.Box in place.solids.list:
		var at := Vector3(b.xf.origin.x, 0.0, b.xf.origin.z)
		if not b.shot or round_ones.any(func(n: Node3D) -> bool: return n.global_position.distance_to(at) < 0.5):
			continue
		if not b.tag.begins_with("block"):
			boxes.append([b.xf, b.half * 2.0])
			continue
		for part: PackedVector3Array in VetWayCourt.block_parts():
			var hull := ConvexPolygonShape3D.new()
			hull.points = part
			var cs := CollisionShape3D.new()
			cs.shape = hull
			cs.transform = Transform3D(b.xf.basis, at)
			cast.add_child(cs)
	hold.boxes(boxes)


## Where a bolt really ends that was stopped by a box: on what is drawn there.
## [the point, the way that face looks, how big a mark there is room for on it].
func _face(from: Vector3, at: Vector3) -> Array:
	var way := (at - from).normalized()
	var space := place.get_world_3d().direct_space_state
	var h := space.intersect_ray(PhysicsRayQueryParameters3D.create(at - way * minf(0.8, from.distance_to(at)), at + way * 1.2, Solid.LAYER))
	if h.is_empty():
		return [at, -way, 0.0]
	var out: Vector3 = h.normal
	var x := out.cross(Vector3.UP if absf(out.y) < 0.9 else Vector3.RIGHT).normalized()
	var y := x.cross(out)
	var size := 0.4
	while size > 0.1:
		var all := true
		for e: Vector3 in [x + y, x - y, -x + y, -x - y]:
			var p: Vector3 = h.position + e * size * 0.42
			var under := space.intersect_ray(PhysicsRayQueryParameters3D.create(p + out * 0.1, p - out * 0.03, Solid.LAYER))
			all = all and not under.is_empty() and absf((under.position - p).dot(out)) < 0.03
		if all:
			return [h.position, out, size]
		size *= 0.75
	return [h.position, out, 0.0]


# ================================================================ the hand

func _unhandled_input(e: InputEvent) -> void:
	if ended:
		return
	if e is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		eye.turn((e as InputEventMouseMotion).relative * (0.62 if _aim else 1.0))
	elif e is InputEventMouseButton and e.pressed and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _hand() -> Vector2:
	if pad.is_valid():
		var h: Dictionary = pad.call()
		eye.turn(h.get("turn", Vector2.ZERO))
		_cover_key = h.get("cover", false)
		_fire = h.get("fire", false)
		_aim = h.get("aim", false)
		return h.get("move", Vector2.ZERO)
	var mine := Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	_cover_key = Input.is_key_pressed(KEY_SPACE) or Input.is_key_pressed(KEY_CTRL)
	_fire = mine and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
	_aim = mine and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT)
	return VetDash.keys()


# ================================================================ a frame

func later() -> Array:
	return super() + [VetDashFx.looks()]


func _process(delta: float) -> void:
	if place == null or ended:
		return
	step(minf(delta, 0.05))


func step(dt: float) -> void:
	clock += dt
	var h := _hand() if not _busy else Vector2.ZERO
	var pressed := _cover_key and not _was_key
	_was_key = _cover_key
	_cool -= dt
	_since += dt
	_whistled += dt
	_bloom = move_toward(_bloom, 0.0, dt * 2.6)
	_cools(dt)
	if not _busy:
		man.want = eye.flat(h)
		man.eye_right = eye.right() * (-1.0 if eye._side < -0.3 else 1.0)
		_up_for = 0.55 if _fire else _up_for - dt
		man.aiming = (_aim or _up_for > 0.0) and vent <= 0.0
		man.ducks = _whistled < 0.9 or droids.any(func(d: VetMainDroid) -> bool: return d.mode in [VetMainDroid.UP, VetMainDroid.OPEN] and d.pos.distance_to(man.pos) < 48.0)
		_point()
		man.look = man.aim_to
		_take_cover(pressed, dt)
		if _fire and vent > 0.0 and vent < VENT - 0.5 and _cool <= 0.0:
			_cool = 0.4
			Sfx.play_from("switches", place, man.rig.muzzle(), -10.0, 0.05, 1.5)
		elif _fire and _cool <= 0.0 and vent <= 0.0 and man.ready():
			_shoot()
	else:
		man.want = Vector3.ZERO
		man.aiming = false
	man.vents = vent > 0.0
	man.tick(dt)
	if _down >= 0.0:
		_lies(dt, pressed)
	for e in _soon.duplicate():
		if clock >= float(e[0]):
			_soon.erase(e)
			(e[1] as Callable).call()
	for d in droids:
		if d.alive():
			var near := d.pos.distance_to(man.pos) < 52.0 or d.awake()
			d.rig.process_mode = Node.PROCESS_MODE_INHERIT if near else Node.PROCESS_MODE_DISABLED
			if near:
				d.tick(dt)
	_through()
	if not _busy:
		_wakes()
		_breathe(dt)
		_heal(dt)
		_places()
		_words()
		_at_the_end()
	place.tick(dt)
	bits.tick(dt)
	_screen()
	eye.shake = bits.jolt(clock)
	eye.tick(man, dt)
	# (he leans into it a little when he takes aim)
	if man.lifted():
		cam.fov = lerpf(cam.fov, cam.fov - (13.0 if _aim else 3.0), smoothstep(0.0, 1.0, man.rig.body.aim_w))


## Whoever walks over what is left of a droid has it go aside under his boots.
func _through() -> void:
	for d in droids:
		if d.alive() or d.pos.distance_to(man.pos) > 60.0:
			continue
		d.aside(man.pos, man.vel)
		for o in droids:
			if o.mode == VetMainDroid.GO:
				d.aside(o.pos, o.vel)


func _step(at: Vector3, speed: float) -> void:
	Sfx.play_from("step_ground", place, at, -13.0 + minf(speed, 5.0) * 1.2, 0.1)
	if randf() < 0.4:
		Sfx.play_from("armour_move", place, at, -20.0, 0.15, 1.1)


# ---------------------------------------------------------------- the pistol

## What the middle of the screen is on.
func _point() -> void:
	var o := cam.global_position
	var way := eye.ahead()
	# (from him on: not what is between the camera and his back)
	var skip := maxf(0.0, (man.pos + Vector3.UP * 1.3 - o).dot(way))
	var from := o + way * skip
	var mine := man.cover.id if man.cover != null else ""
	var most := FAR
	var h: Dictionary = place.solids.ray(from, from + way * FAR, 0.0, mine)
	if not h.is_empty():
		most = float(h.t) * FAR
	if way.y < -0.002:
		most = minf(most, -from.y / way.y)
	_on = null
	_too_far = null
	for d in droids:
		var s := d.struck(from, way, 0.05 + clampf((d.pos.distance_to(man.pos) - 6.0) * 0.006, 0.0, 0.12))
		if s > 0.0 and s < most:
			most = s
			_on = d
	if _on != null and _on.pos.distance_to(man.pos) > RANGE:
		_too_far = _on
		_on = null
	var to := from + way * maxf(most, 2.5)
	man.aim_to = to if man.aim_w() > 0.5 else man.aim_to.lerp(to, 0.5)


func _shoot() -> void:
	_cool = RATE
	_quiet = 0.0
	shots += 1
	_fired = true
	var from := man.rig.muzzle()
	var to := man.aim_to
	var wild := 0.004 + 0.010 * _bloom + 0.012 * clampf(man.speed / VetGunMan.AIM_RUN, 0.0, 1.0) * (0.5 if _aim else 1.0)
	if _on == null:
		if _too_far != null:
			wild = maxf(wild, WIDE_OF)
			_once("far", func(): _tell("pilot", "Too far for a pistol."))
		var a := _rng.randf() * TAU
		var r := sqrt(_rng.randf()) * wild * from.distance_to(to)
		var w := (to - from).normalized()
		var x := w.cross(Vector3.UP).normalized()
		to += (x * cos(a) + x.cross(w) * sin(a)) * r
	_bloom = minf(1.0, _bloom + 0.3)
	heat += HEAT
	man.shot()
	man.rig.body.kick(0.5)
	var way := (to - from).normalized()
	fx.muzzle(from, way, BLUE, 0.9)
	Sfx.play_from("blaster_pistol", place, from, 1.0, 0.04)
	if heat >= 1.0:
		_too_hot()
	bits.shake = maxf(bits.shake, 0.22)
	eye.pitch = minf(VetRunCam.UP, eye.pitch + 0.004)
	_wakes_near(man.pos, HEARD)
	var mine := man.cover.id if man.cover != null else ""
	var d := _on
	if d == null and _too_far != null and _too_far.struck(from, way) > 0.0:
		d = _too_far                   # (a lucky one)
	# What stands in its way after all, from where he holds it.
	var h: Dictionary = place.solids.ray(from, to + way * (0.0 if d != null else 0.3), 0.0, mine)
	if not h.is_empty() and float(h.t) < 0.97:
		_strikes(from, h.at, BLUE)
		_stray(h.at)
		return
	_stray(to)
	if d != null:
		var secs := from.distance_to(to) / BattleFx.SPEED
		if d.mode == VetMainDroid.GO:
			to += d.vel * secs
		fx.bolt(from, to, BLUE, "armour", 0.9)
		_soon.append([clock + secs, func() -> void:
			if d.alive():
				d.hit(to, way)
				sight.hit()])
		return
	if to.y < 0.25 and h.is_empty():
		fx.bolt(from, Vector3(to.x, float(place.floor_at.call(Vector2(to.x, to.z))), to.z), BLUE, "ground", 0.9)
	elif not h.is_empty():
		_strikes(from, h.at, BLUE)
	else:
		fx.bolt(from, to, BLUE, "air", 0.9)


## It shuts itself off: he holds it away from him, open, and the steam goes.
func _too_hot() -> void:
	heat = 1.0
	vent = VENT
	_steam = 0.0
	_note("too hot")
	Sfx.play_from("gun_vent", place, man.rig.muzzle(), 0.0, 0.04)
	_once("hot", func(): _tell("pilot", "Hot, hot, hot. It needs a second."))


func _cools(dt: float) -> void:
	_quiet += dt
	if vent > 0.0:
		vent -= dt
		heat = clampf(vent / VENT, 0.0, 1.0)
		if vent <= 0.0:
			vent = 0.0
			heat = 0.0
			Sfx.play_from("rifle_check", place, man.rig.muzzle(), -8.0, 0.05, 1.4)
	elif _quiet > COOL_AFTER:
		heat = move_toward(heat, 0.0, COOL * dt)
	_steam -= dt
	if _steam <= 0.0 and man.mode != VetDashMan.DEAD and (vent > 0.35 or heat > 0.62):
		_steam = 0.07 if vent > 0.0 else 0.16
		var k := clampf(vent / VENT, 0.0, 1.0) if vent > 0.0 else 0.25
		fx.puff(man.rig.muzzle() + Vector3.UP * 0.02, 3 if vent > 0.0 else 1, Color(0.86, 0.91, 0.97, 0.16 + 0.34 * k), 0.12 + 0.16 * k, 0.6 + 0.7 * k, 0.7)


func _strikes(from: Vector3, at: Vector3, col: Color) -> void:
	var f := _face(from, at)
	var secs := fx.bolt(from, f[0], col, "trunk", 0.9)
	if f[2] > 0.0:
		_soon.append([clock + secs, func() -> void: fx.mark(f[0], f[1], float(f[2]) * 0.84, col)])


func _fell(d: VetMainDroid) -> void:
	downed += 1
	_note("down %d (%.0f m)" % [downed, d.pos.distance_to(man.pos)])


# ---------------------------------------------------------------- what comes back

## No more than two of them have it up at a time (three from the square on),
## and nobody in the first moment.
func _may(d: VetMainDroid) -> bool:
	if clock < float(_awake.get(d.group, 0.0)) + 1.2 or _busy:
		return false
	var up := 0
	for o in droids:
		if o != d and o.mode in [VetMainDroid.UP, VetMainDroid.OPEN]:
			up += 1
	return up < (3 if gone() > 84.0 else 2)


func _taken(c: VetDashCover, d: VetMainDroid) -> bool:
	for o in droids:
		if o != d and o.alive() and o.cover == c and o.mode in [VetMainDroid.GO, VetMainDroid.HIDE, VetMainDroid.UP]:
			return true
	return false


## One of them has fired. They are bad at it, and worse at somebody who runs.
func _incoming(d: VetMainDroid, from: Vector3) -> void:
	var chest := man.chest() + Vector3.UP * 0.1
	var far := from.distance_to(chest)
	var p := lerpf(0.56, 0.2, clampf((far - 5.0) / 26.0, 0.0, 1.0))
	if man.speed > 3.0:
		p *= 0.55
	if d._burst >= 2:
		p *= 0.5                       # (the first of a burst is to find out where he is)
	if _since < 0.7 or clock < float(_awake.get(d.group, 0.0)) + 2.2 or man.mode in [VetDashMan.THROWN, VetDashMan.ROLL]:
		p = 0.0
	var on_him := _rng.randf() < p and not man.hidden()
	var way := (chest - from).normalized()
	var side := way.cross(Vector3.UP).normalized()
	var to := chest
	if not on_him:
		to += side * _rng.randf_range(0.4, 1.15) * (1.0 if _rng.randf() < 0.5 else -1.0) + Vector3.UP * _rng.randf_range(-0.55, 0.6)
	way = (to - from).normalized()
	var mine := d.cover.id if d.cover != null else ""
	var reach := far if on_him else far + 26.0
	var h: Dictionary = place.solids.ray(from, from + way * reach, 0.0, mine)
	var ground := -from.y / way.y if way.y < -0.001 else INF
	if not h.is_empty() and float(h.t) * reach < ground:
		_strikes(from, h.at, RED)
		_past(from, h.at)
		return
	if on_him:
		var secs := fx.bolt(from, to, RED, "air", 0.9)
		_soon.append([clock + secs, func() -> void:
			# (he may have got out of its way)
			var now := man.chest() + Vector3.UP * 0.1
			if now.distance_to(to) < 0.55 and not man.hidden() and not _busy:
				_hit(from, way)])
		return
	var end := from + way * minf(ground, reach)
	fx.bolt(from, end, RED, "ground" if ground < reach else "air", 0.9)
	_past(from, end)


## A bolt that goes by his ear.
func _past(from: Vector3, to: Vector3) -> void:
	var c := man.chest() + Vector3.UP * 0.3
	var p := Geometry3D.get_closest_point_to_segment(c, from, to)
	if p.distance_to(c) < 1.7:
		_soon.append([clock + from.distance_to(p) / BattleFx.SPEED, func() -> void:
			_whistled = 0.0
			Sfx.play_from("bolt_past", place, p, -6.0, 0.12)])


func _hit(from: Vector3, way: Vector3) -> void:
	hits += 1
	hurt += HURT
	_since = 0.0
	_note("hit %d hurt %.1f" % [hits, hurt])
	fx.impact(man.chest(), way, "body", RED, 0.9)
	hud.hit(0.9)
	bits.shake = 0.8
	if hurt >= 1.0:
		_falls(way)
		return
	if man.rig.body != null:
		man.rig.body.rock(Vector3(way.x, 0, way.z), 0.9)
	man.shove = Vector3(way.x, 0, way.z) * 1.6
	man.sway.breath = 1.0


func _heal(dt: float) -> void:
	if _since > HEAL_AFTER:
		hurt = move_toward(hurt, 0.0, HEAL * dt)


## Down, and he doesn't get up again. They call him from upstairs; then it goes
## on from the last checkpoint.
func _falls(way: Vector3) -> void:
	_busy = true
	restarts += 1
	_note("restart %d" % at_place)
	hud.hush()
	hud.prompt()
	hud.goal("")
	hud.dark(0.0)
	_goal = ""
	vent = 0.0
	heat = 0.0
	sight.show_to = 0.0
	man.aiming = false
	man.dies(Vector3(way.x, 0.0, way.z).normalized() * 2.5 + Vector3.UP * 0.5)
	if quick:
		_reset()
		return
	Sfx.play_from("hit_armour", place, man.pos + Vector3.UP, 3.0, 0.06, 0.85)
	_down = 0.0


## `pressed`: whoever has seen it doesn't have to wait.
func _lies(dt: float, pressed: bool) -> void:
	if _fading:
		return
	var was := _down
	_down += dt
	eye.pitch = lerpf(eye.pitch, -0.42, 1.0 - exp(-3.2 * dt))
	if was < 1.15 and _down >= 1.15:
		for l: Array in CALLS[_calls % CALLS.size()]:
			_tell(l[0], l[1])
		_calls += 1
	if _down > 2.0 and not hud.talking() or _down > 1.15 and (pressed or _fire) or _down > 9.0:
		_fading = true
		await hud.fade_out(0.5)
		if ended:
			return
		hud.hush()
		_down = -1.0
		_fading = false
		_reset()
		hud.fade_in(0.6)
		hud.checkpoint(PLACES[at_place][1])


## As it was at the last checkpoint.
func _reset() -> void:
	hurt = 0.0
	_since = 9.0
	_whistled = 9.0
	_soon.clear()
	fx.clear()
	bits.clear()
	# (who was down by then stays where he lies)
	var lie: Array[VetMainDroid] = []
	for d in droids:
		if d.alive() or not _dead.has("%d:%d" % [d.group, d.which]):
			d.away()
		else:
			lie.append(d)
	droids = lie
	_awake.clear()
	for g in GROUPS.size():
		_stand(g)
	air = _air_at.duplicate()
	_filters()
	_starts_at()
	_busy = false


## At the checkpoint, behind whatever is there.
func _starts_at() -> void:
	var p: Array = PLACES[at_place]
	man.put(Transform3D(Basis(Vector3.UP, PI + deg_to_rad(float(p[3]))), p[2]))
	man.rig.body.hands = {}
	eye.yaw = deg_to_rad(float(p[3]))
	eye.pitch = -0.06
	if at_place > 0:
		var s := _best(3.2)
		if not s.is_empty():
			man.put_in(s)
			_last = man.cover
	man.aim_to = man.pos + Vector3.UP * 1.3 + eye.level() * 20.0
	eye.snap(man)


# ---------------------------------------------------------------- behind something

## Where they fire from, for what is safe: the middle of those who are awake.
func _them() -> Vector3:
	var sum := Vector3.ZERO
	var n := 0.0
	for d in droids:
		if d.alive():
			var w := (1.0 if d.awake() else 0.05) / maxf(4.0, d.pos.distance_to(man.pos))
			sum += d.pos * w
			n += w
	if n <= 0.0:
		return man.pos + eye.level() * 20.0 + Vector3.UP * 1.5
	return sum / n + Vector3.UP * 1.5


## Is any of them on to him?
func _threat() -> bool:
	return droids.any(func(d: VetMainDroid) -> bool: return d.awake() and d.pos.distance_to(man.pos) < 60.0)


func _best(reach: float, them := _them()) -> Dictionary:
	var best := {}
	for c: VetDashCover in place.covers:
		if c.at.distance_to(man.pos) > reach + 6.0:
			continue
		var s := c.slot(man.pos, them, man.room_for(c.low), true, place.solids, man.walk)
		if s.is_empty() or float(s.far) > reach or not man.has_end(s):
			continue
		if best.is_empty() or float(s.far) < float(best.far):
			best = s
	return best


func _take_cover(pressed: bool, dt: float) -> void:
	_near = {}
	if man.mode == VetDashMan.COVER or man.mode == VetDashMan.TAKE:
		if man.cover != null and man.mode == VetDashMan.COVER:
			_last = man.cover
			if pressed and not man.aiming:
				man.leave(man.want)
		return
	if man.mode != VetDashMan.FREE:
		return
	var s := _best(REACH)
	if s.is_empty():
		_near_for = 0.0
		return
	_near = s
	_near_for += dt
	var into := man.want.dot(-(s.out as Vector3))
	if pressed or _threat() and not man.aiming and float(s.far) < 0.7 and into > 0.6 and man.free_for > (0.6 if s.cover != _last else 1.8) and (man.pos - (s.mid as Vector3)).dot(s.out) > 0.1:
		man.take(s)
		_near = {}


# ---------------------------------------------------------------- how far he is

## Metres along the way: down the street, and then to the right.
func gone() -> float:
	if man.pos.z > -106.0:
		return -13.9 - man.pos.z
	return 92.1 + maxf(0.0, man.pos.x)


func metres() -> float:
	var door := Vector2(VetPortTown.HOUSE.x, -116.0)
	if man.pos.z > -106.0:
		return maxf(0.0, man.pos.z + 110.0) + door.x + 6.0
	return Vector2(man.pos.x, man.pos.z).distance_to(door)


func _wakes() -> void:
	for g in GROUPS.size():
		if _awake.has(g):
			continue
		if gone() < float(GROUPS[g].from) or g == 0 and clock < 1.6 and shots == 0:
			continue
		_wake(g)


func _wake(g: int) -> void:
	_awake[g] = clock
	_note("group %d" % g)
	var k := 0
	for d in droids:
		if d.group == g:
			d.wake(0.1 + 0.32 * k + _rng.randf() * 0.2)
			k += 1


## They hear it, or it goes by their ears: all of that group.
func _wakes_near(at: Vector3, far: float) -> void:
	for d in droids:
		if d.mode == VetMainDroid.POST and not _awake.has(d.group) and Vector2(d.pos.x - at.x, d.pos.z - at.z).length() < far:
			_note("heard")
			_wake(d.group)


## Where a bolt ends they look up. (But one that misses somebody here doesn't
## bring the next street down on him as well.)
func _stray(at: Vector3) -> void:
	if _too_far != null or not droids.any(func(d: VetMainDroid) -> bool: return d.awake()):
		_wakes_near(at, NEAR_THEM)


## The next checkpoint: he is there, and nobody he has left behind him is
## still up (or he has run on past them).
func _places() -> void:
	for i in range(PLACES.size() - 1, at_place, -1):
		var past := gone() - float(PLACES[i][0])
		if past < 0.0 or past < 11.0 and (_since < 1.5 or droids.any(func(d: VetMainDroid) -> bool: return d.awake() and d.pos.distance_to(man.pos) < 24.0)):
			continue
		at_place = i
		_keeps()
		_note("place %d" % i)
		hud.checkpoint(PLACES[i][1])
		return


func _keeps() -> void:
	_air_at = air.duplicate()
	_dead.clear()
	for g in GROUPS.size():
		for i in (GROUPS[g].who as Array).size():
			if not droids.any(func(d: VetMainDroid) -> bool: return d.group == g and d.which == i and d.alive()):
				_dead.append("%d:%d" % [g, i])
	reached.emit({"place": at_place, "dead": _dead.duplicate(), "filters": _air_at.duplicate()})


## He is at the end of the street and there's nobody left on it.
func _at_the_end() -> void:
	if _leaving or man.pos.z > -106.0 or man.pos.x < END.x - 1.0 or _left() > 0:
		return
	_leaving = true
	_busy = true
	_note("done")
	hud.goal("")
	hud.prompt()
	hud.dark(0.0)
	sight.show_to = 0.0
	_finish()


## How many of the last ones are up.
func _left() -> int:
	var last := GROUPS.size() - 1
	return droids.filter(func(d: VetMainDroid) -> bool: return d.group == last and d.alive()).size()


## The one with the rifle says hello, and it misses: he gets down behind the
## next best thing and says who it is. From there he goes on (VetDash). It
## mustn't look like he dies here.
func _finish() -> void:
	if not quick:
		var from := Vector3(VetPortTown.HOUSE.x - 6.0, 13.0, -106.0)
		var whine := AudioStreamPlayer.new()
		whine.stream = VetShooter.whine()
		whine.volume_db = -10.0
		add_child(whine)
		whine.play()
		await _wait(0.75)
		if ended:
			return
		_from_above(from, man.pos + Vector3(1.7, 0.0, 0.6), "stone")
		var s := _best(9.0, from)
		if s.is_empty():
			man.duck(from)
		else:
			man.take(s)
		await _wait(0.45)
		hud.radio("pilot", "Pilot", "Sniper! Of course there's a sniper.", true)
		await _wait(1.35)
		if ended:
			return
		if man.cover != null:
			_from_above(from, man.cover.at + Vector3(0.0, man.cover.size.y, 0.0), "metal")
		await _wait(1.5)
		if ended:
			return
		await hud.fade_out(0.6)
	_end({"how": "won", "filters": air.map(func(a): return ceili(a)), "downed": downed})


func _wait(secs: float) -> void:
	await get_tree().create_timer(secs, false).timeout


func _from_above(from: Vector3, to: Vector3, what: String) -> void:
	var f := _face(from, to) if what != "stone" else [to, Vector3.UP, 0.0]
	fx.bolt(from, f[0], VetShooter.RED, "ground" if what == "stone" else "trunk", 1.8)
	Sfx.play_from("blaster_sniper", place, from, 2.0)
	_soon.append([clock + 0.12, func() -> void:
		bits.strike(f[0], Vector3.UP, what if what == "stone" else "none", 1.0)
		if f[2] > 0.0:
			fx.mark(f[0], f[1], float(f[2]) * 0.84, VetShooter.RED)
		bits.shake = 1.0])


# ---------------------------------------------------------------- what is on the glass

func _breathe(dt: float) -> void:
	for i in 3:
		air[i] = maxf(minf(AIR_LEAST[i], air[i]), air[i] - AIR_RATE * (1.0 + 0.12 * i) * dt)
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
	sight.show_to = 1.0 if man.lifted() else (0.55 if not _busy else 0.0)
	sight.on = _on != null and not _busy
	sight.far = "%d m" % roundi(_too_far.pos.distance_to(man.pos)) if _too_far != null and not _busy else ""
	sight.heat = heat
	sight.hot = vent > 0.0
	sight.spread = clampf(_bloom * 0.6 + 0.5 * clampf(man.speed / VetGunMan.AIM_RUN, 0.0, 1.0), 0.0, 1.0) * (0.55 if _aim else 1.0)
	if _busy:
		if not _leaving:
			hud.prompt()
		return
	if man.pos.z < -106.0 and man.pos.x > END.x - 6.0 and _left() > 0:
		_say_goal("Clear Prism Court", "1 droid" if _left() == 1 else "%d droids" % _left())
	else:
		_say_goal("Reach 1140 Prism Court", "%d m" % ceili(metres()))
	hud.dark(clampf(hurt, 0.0, 1.0) * 0.75)
	if not _fired and clock > 2.4:
		hud.prompt("Click", "Fire")
	elif man.mode == VetDashMan.FREE and not _near.is_empty() and _near_for > 0.12 and not man.aiming:
		hud.prompt("SPACE", "Cover")
	elif clock < 2.4:
		hud.prompt("WASD", "Run")
	else:
		hud.prompt()


# ---------------------------------------------------------------- what is said

func _tell(who: String, text: String, now := false) -> void:
	match who:
		"pilot":
			hud.radio("pilot", "Pilot", text, now)
		"droid1", "droid2":
			hud.radio(who, "Droid", text, now)
		_:
			hud.radio(String(Veteran.man(who).get("cast", who)), "%s (radio)" % Veteran.name_of(who), text, now)


func _words() -> void:
	if clock > 1.7:
		_once("gun", func():
			_tell("droid1", "He has a gun!")
			_tell("droid2", "We have guns."))
	if downed >= 2:
		_once("round", func(): _tell("pilot", "You all went round the back. I'm going down the middle."))
	if _awake.has(1) and clock > float(_awake[1]) + 0.5:
		_once("curfew", func():
			_tell("droid1", "Halt! It is past curfew!")
			_tell("pilot", "I'm nearly home."))
	if gone() > 58.0 and not hud.talking():
		_once("how", func():
			_tell("first", "Is that shooting?")
			_tell("pilot", "It's a busy street."))
	if _awake.has(3) and clock > float(_awake[3]) + 1.0:
		_once("many", func():
			_tell("droid2", "There were more of us.")
			_tell("droid1", "Do not tell him that!"))


func _once(key: String, what: Callable) -> void:
	if not _said.has(key):
		_said[key] = true
		what.call()


func _note(what: String) -> void:
	log_.append("%.1f %s" % [clock, what])
