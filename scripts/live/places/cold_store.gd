extends LiveSet
## Inside Cold Store Nine, General Renn's prison on Umbara (scene 25). Three
## rooms, one at a time:
##
##   [place cold_store door]     the bay with the loading door, and the hall behind it (ColdHall)
##   [place cold_store cells]    the last cell block, with some of the 38th's crews in it (ColdCells)
##   [place cold_store office]   his office under the roof, at the top of the stairs (ColdOffice)
##
## In all of them Bulwark's guns go on at the front: a boom through the walls
## now and then, dust, and the lamps dip. They wait while somebody talks.
##
##   [do boom 0.8]               one now, so near (0 to 1)
##   [do guns off]               no more by themselves ([do guns on])
##   [do settled]                everybody is in the pose he was given, now: at the start, before the picture comes
##   [do brisk 1.35]             your men walk at so many metres a second ([do brisk 0]: each at his own)
##   [do lamps m1 m2]            the lamps on their blasters, on
##   [do speaker on|off]         his loudspeaker clicks, its lamp comes on. While he is in
##                               the place as "renn" his lines come from there ("Renn: ...")
##   door: [do stack]            a camera draws in on them where they wait at the door (ColdStack)
##         [do go]               m1 opens it, they go in, the camera after them ([wait_cue in]: it is your eyes now)
##         [do open]             the loading door slides open ([wait_cue open]; [do wide]: it stands open)
##         [do gate]             the inner door opens on the corridor
##         [do up]               the view goes up into the fight that waits (ColdRise; [wait_cue up]), or it gets dark
##   cells, office: see their files

const HEARD := ["boom_far_1", "boom_far_2"]

var room: RefCounted
var _guns := true
var _next := 4.2                # seconds to the next one
var _shots := 0
var _late: Array = []           # [seconds, how near]: seen first, felt after
var _soon: Array = []           # [seconds, what]


func build(args: Array) -> void:
	# (you are in every one of these, whatever the list of names says)
	if stage != null and stage.names.has("you") and stage.names["you"] == null:
		stage.names.erase("you")
	rng.seed = 909
	env.background_color = Color("030408")
	env.ambient_light_color = Color("38506f")
	env.ambient_light_energy = 0.55
	env.tonemap_exposure = 1.35
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_EXPONENTIAL
	env.fog_light_color = Color("101a2a")
	env.fog_density = 0.016
	env.fog_sky_affect = 0.0
	rim = 0.62
	rim_col = Color("b4ccff")
	sound = "room_reactor"
	sound_db = -17.0
	match String(args[0]) if not args.is_empty() else "door":
		"cells":
			room = load("res://scripts/cold/cold_rooms_cells.gd").new(self)
		"office":
			room = load("res://scripts/cold/cold_rooms_office.gd").new(self)
		_:
			room = ColdHall.new(self)
	room.build()
	if is_inside_tree():
		Sfx.loop("war_far", self, -19.0)


## Nobody sees or hears it any more (VetRise).
func over_and_out() -> void:
	visible = false
	_guns = false


func tick(dt: float) -> void:
	t += dt
	if _guns:
		_next -= dt
		if _next <= 0.0:
			if stage != null and stage.typing():
				_next = 0.7
			else:
				_next = rng.randf_range(5.0, 8.5)
				boom(rng.randf_range(0.15, 0.5))
	for e in _late.duplicate():
		e[0] -= dt
		if e[0] <= 0.0:
			_late.erase(e)
			_felt(e[1])
	for e in _soon.duplicate():
		e[0] -= dt
		if e[0] <= 0.0:
			_soon.erase(e)
			(e[1] as Callable).call()
	room.tick(dt)


## The same a little later.
func later(secs: float, what: Callable) -> void:
	_soon.append([secs, what])


## A salvo at the front gate. You see it before you feel it.
func boom(k: float) -> void:
	if room.has_method("flash"):
		room.flash(k)
	_late.append([0.32, k])


func _felt(k: float) -> void:
	_shots += 1
	Sfx.play_from(HEARD[_shots % HEARD.size()], self, Vector3(0, 6, 60), lerpf(-9.0, -5.0, k), 0.06, lerpf(0.92, 0.78, k), -5.0)
	if k > 0.45:
		Sfx.play_from("hull_quake_%d" % (1 + _shots % 2), self, Vector3(0, 8, 14), -16.0, 0.05, 1.0, -9.0)
	if stage != null:
		stage.shake(0.5 + 2.4 * k, 0.5 + 0.7 * k)
	room.hit(k)


func cue(what: String, args := []) -> bool:
	match what:
		"boom":
			boom(clampf(float(args[0]) if not args.is_empty() else 0.6, 0.0, 1.0))
			return true
		"guns":
			_guns = args.is_empty() or String(args[0]) != "off"
			_next = maxf(_next, 1.0)
			return true
		"brisk":
			brisk(float(args[0]) if not args.is_empty() else 0.0)
			return true
		"settled":
			ColdRooms.settled(stage)
			return true
		"lamps":
			for id in args:
				if stage != null and not stage.out(String(id)) and stage.has_man(String(id)):
					var l := GunLamp.on(stage.men[stage.key(String(id))].man, {"angle": 9.5, "reach": 10.0, "power": 0.9})
					if l != null:
						# (a clear edge to it, and nearly as bright far off as near: a pool, not a glow.
						# The bay has these lamps in its paint)
						l.light.spot_angle_attenuation = 2.6
						l.light.spot_attenuation = 0.35
						l.light.light_cull_mask &= ~ColdBay.LAYER
			return true
	return room.cue(what, args)


# ================================================================ hands

## A man's hands, for what none of his clips knows (ShipHands). Null: he isn't
## here this time.
func hands_of(id: String) -> ShipHands:
	if stage == null or stage.out(id) or not stage.has_man(id):
		return null
	return ShipHands.of(stage.men[stage.key(id)])


## A place for his hand, given as the room has it: [the point, which way his
## fingers lie, which way his palm looks, how far it is shut] as his own body does.
func his_way(r: Node3D, at: Vector3, fingers: Vector3, palm: Vector3, shut: float) -> Array:
	var me := (global_transform.affine_inverse() * r.global_transform).orthonormalized().affine_inverse()
	return [me * at, (me.basis * fingers).normalized(), (me.basis * palm).normalized(), shut]


## Your men walk at this pace while they're in here (they have rifles in both
## hands, and go slower by themselves than you do).
func brisk(k: float) -> void:
	if stage == null:
		return
	for i in 8:
		var id := "m%d" % (i + 1)
		if not stage.out(id) and stage.has_man(id):
			(stage.men[stage.key(id)] as LiveMan).pace = k * (0.95 + 0.03 * ((i * 5) % 4)) if k > 0.0 else 0.0
