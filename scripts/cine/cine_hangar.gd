class_name CineHangar
extends RefCounted
## The hangar scenes (Casper, Dec 22: "we see a shot of the commander of the
## detachment waving the troopers into the screen where they come running
## onto the LAAT and the LAAT takes off out of the ship into the space").
##
## They are filmed in the ship's own hangar: the same room ShipDecks builds
## under the war room, built again in the shot's own world, with the gunship
## the ride uses (CineLaat.gunship) standing where the parked one stands.

## Where she stands in the hangar (her own middle; nose to the mouth, -z).
const PARK := Vector3(ShipDecks.LAAT_AT.x, -ShipDecks.LAAT_LOW + ShipDecks.LAAT_LIFT, ShipDecks.LAAT_AT.z)
## How high her bay floor is over the deck.
const SILL := -ShipDecks.LAAT_LOW + ShipDecks.LAAT_LIFT + CineLaat.FLOOR


## The hangar, in a shot of its own: {root, ship}. outside: "space" or
## "canyon" (the Mixoo-1 sat in the canyon on Anaxes).
static func stage(s: CineShot, party: Array, outside := "space", opts := {}, craft := true) -> Dictionary:
	var info := ShipDecks.build_hangar(s)
	var root: Node3D = info.root
	root.position = Vector3.ZERO
	FlightDeck.dress(info)
	for n in ["ParkedGunship", "FuelHose"]:
		var old := root.find_child(n, false, false)
		if old != null:
			old.queue_free()
	# The room's own light, as the hub has it.
	s.env.background_mode = Environment.BG_COLOR
	s.env.background_color = Color("05070c")
	s.env.ambient_light_color = Color("34435c")
	s.env.ambient_light_energy = 0.9
	s.env.tonemap_mode = Environment.TONE_MAPPER_AGX
	s.env.tonemap_exposure = 1.35
	s.env.glow_intensity = 0.8
	s.env.glow_bloom = 0.05
	s.env.ssao_enabled = true
	s.env.ssao_radius = 0.8
	s.env.ssao_intensity = 2.2
	s.sun.visible = false
	s.fill.visible = false
	s.cam.near = 0.1
	s.cam.far = 4000.0
	# (craft false: the room alone. The attack shuttle's scenes stand their
	# own craft in it: CineShuttle.)
	var ship: Node3D = null
	if craft:
		ship = CineLaat.gunship(party)
		ship.position = PARK
		s.add_child(ship)
		CineKit.throttle(ship, 0.0)
	_outside(s, outside, opts)
	return {"root": root, "ship": ship, "info": info}


const SUN_LAYER := 1 << 17     ## what only the sun outside the mouth shines on (embark)


## What the mouth looks out on.
static func _outside(s: CineShot, outside: String, opts: Dictionary) -> void:
	if outside == "canyon":
		var dome := MeshInstance3D.new()
		var sph := SphereMesh.new()
		sph.radius = 900.0
		sph.height = 1800.0
		sph.radial_segments = 48
		sph.rings = 24
		dome.mesh = sph
		dome.material_override = CineKit.shader_mat(RoomDressing.CANYON_SHADER, {"ahead": Vector3(0.0, 0.0, -1.0), "view": load(RoomDressing.CANYON_VIEW)})
		dome.extra_cull_margin = 2000.0
		s.add_child(dome)
		# Daylight comes in at the mouth.
		s.sun.visible = true
		s.sun.light_color = Color("ffdcb4")
		s.sun.light_energy = 1.6
		s.sun.shadow_enabled = true
		s.sun.directional_shadow_max_distance = 60.0
		s.sun.rotation_degrees = Vector3(-17.0, 150.0, 0.0)
	else:
		CineKit.space_sky(s.env, String(opts.get("sky", "galaxy")), float(opts.get("sky_energy", 0.85)), float(opts.get("sky_turn", 0.0)))
		s.env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR


## ---------------------------------------------------------------- out of doors

## How much dust she throws up from the ground: two clouds of it, as the
## canyon's supply shuttle has them, at her size (how big a puff is, how
## many, how long each lives), and how high she is when it stops.
const WASH := [[4.4, 44, 3.4, Color(0.80, 0.58, 0.42, 0.6)], [2.7, 32, 2.2, Color(0.86, 0.66, 0.50, 0.48)]]
const WASH_OUT := 6.5
const WASH_UNTIL := 9.0
## A world's dust, where it isn't the canyon's sand.
const DUST := {"mygeeto": Color(0.90, 0.93, 0.97, 0.5), "kamino": Color(0.75, 0.80, 0.86, 0.35), "felucia": Color(0.62, 0.58, 0.40, 0.5), "mimban": Color(0.40, 0.36, 0.30, 0.4), "kashyyyk": Color(0.55, 0.47, 0.34, 0.5),
	"umbara": Color(0.34, 0.34, 0.40, 0.5), "mustafar": Color(0.30, 0.25, 0.23, 0.6), "coruscant": Color(0.62, 0.62, 0.64, 0.35), "christophsis": Color(0.70, 0.80, 0.86, 0.45)}


## She stands on the ground of a world, not in the hangar (Casper, Dec 25, of
## the first mission on Anaxes: "can we make it so that the LAAT is on the
## ground and we just load up and do the cutscene from there?"). In the
## shot's own space she stands where she stands in the hangar, and the ground
## is the deck: everything the loading scene knows of her holds.
## look: "canyon" is the camp by the Mixoo-1 on Anaxes, the story's own place
## (CineCamp: its sand levelled under her). Anything else is a world of the
## battle maps, under the sky it has today: see Open.
## {root, ship, land, wash: her dust, also: the other gunships}
static func field(s: CineShot, party: Array, look: String, opts := {}) -> Dictionary:
	var land: LiveLand
	var mid := Vector2.ZERO
	var nose := Vector2(0.0, -1.0)
	var low := 0.0
	var dust: Color = WASH[0][3]
	if look == "canyon":
		var camp = load("res://scripts/cine/cine_camp.gd").new()
		s.add_child(camp)
		camp.build([])
		land = camp
		mid = camp.PAD
		nose = camp.BOW
		low = camp.land(mid.x, mid.y)
	else:
		var open := Open.new()
		s.add_child(open)
		open.build([look, String(opts.get("hour", ""))])
		land = open
		dust = DUST.get(open.key, dust)
	# Her nose is the shot's -z: the place turns under her.
	var turn := atan2(nose.x, -nose.y)
	var b := Basis(Vector3.UP, turn)
	land.transform = Transform3D(b, Vector3(PARK.x, -low, PARK.z) - b * Vector3(mid.x, 0.0, mid.y))
	if land.has_method("stood"):
		land.call("stood")
	# The place's own sky and sun (the sky turned as the place is).
	for c in s.get_children():
		if c is WorldEnvironment:
			(c as WorldEnvironment).environment = land.env
	s.env = land.env
	s.env.sky_rotation = Vector3(0.0, turn, 0.0)
	s.sun.visible = false
	s.fill.visible = false
	s.cam.near = 0.1
	s.cam.far = 4000.0
	var ship := CineLaat.gunship(party)
	ship.position = PARK
	s.add_child(ship)
	# (Out of doors she stands on her skids, as in the camp scene before this
	# one: the hangar's deck has blocks for her, the ground has nothing.)
	LaatSkids.put(ship)
	CineKit.throttle(ship, 0.0)
	# What her engines blow about, from under her.
	var wash := []
	for i in WASH.size():
		var w: CPUParticles3D = land.smoke(Vector3(mid.x, low + 0.25, mid.y), float(WASH[i][0]), Color(dust.r, dust.g, dust.b, dust.a * float(WASH[i][3].a) / float(WASH[0][3].a)),
			int(WASH[i][1]), Vector3(WASH_OUT, 0.0, 0.0), Vector3(2.2, 0.2, 3.4), float(WASH[i][2]))
		w.spread = 180.0
		w.flatness = 0.92
		w.damping_min = 1.2
		w.damping_max = 2.4
		w.preprocess = 0.0
		w.emitting = false
		wash.append(w)
	# The others that go with her (opts.also: how many), off her port side
	# and astern, in a row.
	var also := []
	for i in int(opts.get("also", 0)):
		var other := CineLaat.gunship([])
		other.position = PARK + Vector3(-ALSO_ROW.x * float(i + 1), 0.0, ALSO_ROW.y * float(i + 1))
		s.add_child(other)
		LaatSkids.put(other)
		CineKit.throttle(other, 0.0)
		also.append(other)
	return {"root": land, "ship": ship, "land": land, "wash": wash, "also": also}


## The others stand this far to port of her and this far astern, each of the
## one before, and lift this long after it.
const ALSO_ROW := Vector2(21.0, 9.0)
const ALSO_LATE := 0.45


## Open ground on a world of the battle maps: its own earth and stones under
## its own sky, level where she stands and rolling away from there to low
## hills. build([world or biome, hour]): the hour is a look of MapLook's
## ("" = what the world has today, as the ride down has it).
class Open extends LiveLand:
	var key := "geonosis"
	var _roll := FastNoiseLite.new()

	func land(x: float, z: float) -> float:
		var d := Vector2(x, z).length()
		return _roll.get_noise_2d(x, z) * (1.3 * smoothstep(13.0, 44.0, d) + 30.0 * smoothstep(70.0, 260.0, d))

	func build(args: Array) -> void:
		var world := String(args[0])
		key = Terrain.biome_key(world)
		var hour := String(args[1]) if args.size() > 1 else ""
		if hour == "":
			hour = CineWeather.look_for(world)
		if not MapLook.LOOKS.has(hour):
			hour = "day"
		_roll.seed = 11 + absi(hash(key)) % 97
		_roll.frequency = 0.011
		_roll.fractal_octaves = 4
		sky(key, hour, {}, 85.0)
		sound = "wind_light"
		sound_db = -11.0
		var g := Terrain.ground_material(Terrain.ground_spec(key)).duplicate() as ShaderMaterial
		g.set_shader_parameter("path_wide", 0.0)
		var near := Rect2(-38, -38, 76, 76)
		sheet(lines(-300.0, 300.0, 0.0, 1.9, 1.04, 46.0), lines(-300.0, 300.0, 0.0, 1.9, 1.04, 46.0), g, near.grow(-15.0))
		near_ground(Vector2.ZERO, 38.0, 0.95, g)
		var about := func() -> Vector2:
			var a := rng.randf() * TAU
			return Vector2(sin(a), cos(a)) * (4.0 + 44.0 * sqrt(rng.randf()))
		strew("stones", 500, "ffffff", 0.7, 2.6, about)


## ---------------------------------------------------------------- the loading scene

## The deck, in the gunship's own space (she stands on it), her door's sill,
## and how high her bay floor is over the deck.
const DECK := -PARK.y
const DOOR_X := 1.34
const FLOOR_UP := CineLaat.FLOOR - DECK
## How a man crosses the deck (Casper, Dec 23: "I want the other troopers to
## not board with the animation like theyre about to shoot"). Nobody has his
## rifle up at his shoulder:
##   port   low across his body in both hands
##   trail  in one hand at his side, his other arm swinging: a plain run
## The clip that is, with its marks (1.8 m clone, ztest/marks): the pace he
## crosses the deck at, the clip's own pace over the ground, how long its two
## strides take, the moment of it each boot comes down, and how long each
## stays down.
const RUNS := {
	"port": {"clip": "sprint_forward", "pace": 4.9, "v": 6.75, "cycle": 0.5, "l": 0.10, "r": 0.35, "down": 0.17},
	"trail": {"clip": "act/run", "pace": 3.9, "v": 4.0, "cycle": 0.7, "l": 0.07, "r": 0.42, "down": 0.3},
}
## The ways aboard (Casper, Dec 23: "instead of doing that little jump onto
## the gunship, have some step up, have some jump differently"). Each is a
## recording of somebody doing it (the "board" library, tools/bake_free.gd),
## and the man goes where that somebody went (CineSteps). Its marks, in
## seconds of the clip and metres from where the clip begins:
##   run    how he carries his rifle up to it
##   rate   how fast it is played
##   from   the moment of it he comes into it, off his run
##   boot   the boot that comes down first in it, and `down` when
##   off    how far ahead of the clip's beginning the boot he leaves the deck
##          from stands, and `out` how far outside her sill that boot is put
##   lift   between which moments his hips go up onto her floor
##   arc    how much of the recording's own rise he keeps (a leap over flat
##          ground goes higher than her door is tall)
##   reach  from which moment, and by how much, the ground he covers is cut
##          short (the same leap is longer than her bay is wide)
##   over   when the next thing takes over, and `on` the boot he stands on then
##   v_in, v_out   the pace of the recording as he comes into it and leaves it
##   slow   how long before it he starts to come down from his run
##   flight between which moments he is off the ground, in a recording that
##          was made for her floor and for the turn after it (their leader's,
##          tools/bake_moves.gd leap_in: he comes round in the air and lands
##          on both feet facing his men). It has its own rise in it, so no
##          `arc` or `reach`; what it is off his place by is put in while he
##          is in the air, and the turn that follows is the rest of the same
##          recording, played as it is.
const WAYS_IN := {
	"leap": {"clip": "board/leap", "run": "port", "rate": 1.15, "from": 0.0, "boot": "r", "down": 0.17, "off": 1.06, "out": 0.55,
		"lift": [0.40, 0.87], "arc": 0.8, "reach": [0.42, 0.74], "over": 0.95, "on": "l", "v_in": 3.0, "v_out": 1.5, "slow": 0.35},
	"leap_2": {"clip": "board/leap_2", "run": "port", "rate": 1.15, "from": 0.0, "boot": "l", "down": 0.27, "off": 1.145, "out": 0.55,
		"lift": [0.45, 0.95], "arc": 0.8, "reach": [0.47, 0.74], "over": 1.02, "on": "r", "v_in": 3.0, "v_out": 1.4, "slow": 0.35},
	"leap_in": {"clip": "board/leap_in", "run": "port", "rate": 1.15, "from": 0.0, "boot": "l", "down": 0.27, "off": 1.145, "out": 0.55,
		"lift": [0.45, 1.0], "arc": 1.0, "over": 1.1, "on": "r", "v_in": 3.0, "v_out": 1.4, "slow": 0.35, "flight": [0.47, 0.98]},
	"step_up": {"clip": "board/step_up", "run": "trail", "rate": 1.9, "from": 0.45, "boot": "r", "down": 0.60, "off": 0.77, "out": 0.47,
		"lift": [1.45, 1.95], "arc": 1.0, "over": 1.78, "on": "l", "v_in": 0.8, "v_out": 0.6, "slow": 0.55},
	"step_up_2": {"clip": "board/step_up_2", "run": "trail", "rate": 1.9, "from": 0.45, "boot": "l", "down": 0.60, "off": 0.735, "out": 0.455,
		"lift": [1.5, 2.05], "arc": 1.0, "over": 1.88, "on": "r", "v_in": 0.8, "v_out": 0.6, "slow": 0.55},
}
## Once he is in he turns to face the way he rides (Casper: "The soldiers
## jump in and turn super weirdly": a walk clip was turned on the spot). The
## turns are recordings too, of a man who walks up, turns about and stops:
## the boot each begins on ("" = from a stand), and the pace it begins at.
const TURNS := {
	"board/about_left": {"on": "r", "v": 0.45},
	"board/about_right": {"on": "l", "v": 0.75},
	"board/turn_left": {"on": "", "v": 0.3},
	"board/turn_right": {"on": "", "v": 0.3},
	"board/land_in": {"on": "", "v": 0.3},
}
const TURN_RATE := 1.4
## Between the two he walks (act/walk: his arms his own, the rifle hanging in
## the one hand), a whole number of steps, so that he comes onto the boot the
## turn begins on. How long one step of the clip takes, the moment of it each
## boot is under him with the other coming through, when each boot comes down
## and how long it stays, and about how long a step he takes in her bay.
const WALK := "act/walk"
const WALK_HALF := 0.51
const WALK_ON := {"l": 0.22, "r": 0.73}
const WALK_LATE := 0.08
const STEP := 0.62
const WALK_PACE := 1.45
const WALK_SINKS := 0.015
## The clips he is slid along a line with, and when their boots are down
## (seconds into the clip: from, to): CineSteps.Feet is told, and holds them.
const TREADS := {
	"act/walk": {"len": 1.02, "l": [0.03, 0.70], "r": [0.50, 1.25]},
	# (these three measured a thirtieth of a second at a time: a boot from just
	# after its heel is down to just before its toe leaves)
	"walk/plain": {"len": 1.10, "l": [1.06, 1.66], "r": [0.52, 1.10]},
	"walk/officer": {"len": 1.16, "l": [1.12, 1.75], "r": [0.54, 1.16]},
	"stride/stern": {"len": 0.93, "l": [0.29, 0.78], "r": [0.74, 1.24]},
	"act/run": {"len": 0.70, "l": [0.07, 0.37], "r": [0.42, 0.72]},
	"sprint_forward": {"len": 0.5, "l": [0.10, 0.27], "r": [0.35, 0.52]},
	"loco/sprint_forward": {"len": 0.5, "l": [0.10, 0.27], "r": [0.35, 0.52]},
	"loco/run_forward": {"len": 0.5, "l": [0.17, 0.36], "r": [0.42, 0.61]},
}
## The order they board in (places of CineLaat.SPOTS): the far side of the
## bay first, the man by the door last. And for each place what its man does:
##   in     the way aboard (WAYS_IN)
##   lane   where along her sill the boot he leaves the deck from is (z)
##   yaw    the way he comes in (degrees; -90 = square to her side)
##   turn   the turn he ends on (TURNS); none = he walks to his place and stops
##   walk   false = he turns where he comes aboard (the man by the door)
##   via    a point his way down the bay swings by (x, z), and `head` the way
##          he is going as he gets to his place (degrees), where the straight
##          way would take him through somebody
##   rate   how fast he does it, where not as fast as the way is given (Casper,
##          Dec 24: "lets make the speeds for these people getting up
##          different for each person")
## No two men of a party of six come aboard the same way.
const ORDER := [7, 5, 3, 6, 4, 1]
const PLANS := {
	6: {"in": "leap", "lane": 0.2, "rate": 1.2},
	3: {"in": "leap", "lane": 0.74, "turn": "board/about_left", "rate": 1.08},
	5: {"in": "leap_2", "lane": 0.66, "yaw": -82.0, "turn": "board/about_left", "rate": 1.22},
	7: {"in": "leap", "lane": 0.84, "yaw": -76.0, "turn": "board/about_left"},
	4: {"in": "step_up", "lane": 0.74, "turn": "board/turn_right", "via": Vector2(0.2, 0.86), "head": 20.0, "rate": 1.7},
	1: {"in": "step_up_2", "lane": 0.62, "turn": "board/about_left", "walk": false, "rate": 1.45},
	# (their leader, last of all and from where he stood by her side: in on
	# the slant through the fore end of her door, clear of the man by it, and
	# round to his left IN THE AIR to land facing them. Casper, Dec 24, on
	# the leap that landed him running on one leg and then turned him on the
	# spot: "his jump is a little high and ... his hips and body all contorts
	# and look a bit weird". A place can also give `reach`, `arc` and `over`
	# where they are not as the way has them, and `turn_rate`, `turn_from`
	# for its turn. See _boss_plan.)
	0: {"in": "leap_in", "lane": 0.4, "yaw": -128.0, "turn": "board/land_in", "walk": false, "turn_rate": 1.0},
}
## Seconds between one man's going up into her and the next's (no two gaps
## alike: each is this much more or less), and the first man's.
const EVERY := 0.74
const AFTER_OTHER := 0.2
const GAPS := [0.0, -0.06, 0.09, -0.08, 0.05, 0.0, -0.05, 0.07]
const FIRST := 2.7
## How far off across the deck they start (metres from her door).
const RUN_FROM := 9.4
## A change in the way he is turned from one stretch of his way to the next
## (a recording leaves him turned as his hips were, the next stretch has him
## turned the way he goes) is taken over this long.
const HEAD_T := 0.45
## Landing: what he was coming down at (m/s, at most GIVE_MOST) is taken up
## by his knees, lowest after GIVE_T seconds.
const GIVE_T := 0.11
const GIVE_MOST := 2.4
## ... and a man still on his way to the height he is handed over at slows
## into it, if he can at this rate (1/s) or less (and at no less than the
## first): faster than that he is landing, and it is his knees again.
const GIVE_W := [7.0, 16.0]
## A recorded turn can be asked for this much more or less than it is (radians).
const TURN_WARP := 0.75
## Getting into his place (Casper: "less clicky about getting into position,
## make it a smooth transition"):
##   - the rifle of a man who had it in both hands is in the one within
##     HANG_T of his landing, well before he gets there;
##   - he stands easy as his turn ends (SETTLE to get into it), and his hand
##     goes up to his strap over GRAB_T, getting there GRAB_AFTER after.
##     It goes up in front of him (GRAB_HUNG, by GRAB_VIA, to the bar).
const HANG_T := 0.5
const DOWN_AFTER := 0.55       ## (a Z-6 goes from upright to low at his side this long after it)
const SETTLE := 0.45
const GRAB_T := 0.85
const GRAB_AFTER := 0.25
const GRAB_HUNG := Vector3(0.1, -0.56, 0.06)
const GRAB_VIA := Vector3(0.06, -0.2, 0.4)
const GRAB_IN := 0.3
const GRAB_FINGERS := [Vector3(0.0, -0.75, 0.66), Vector3(0.0, 0.25, 0.97)]
## Where we watch from, and what we look at (her own space): off her beam,
## chest high, her door a little right of the middle and the mouth of the
## hangar away to the right.
const WATCH := Vector3(7.9, DECK + 1.2, 0.45)
const WATCH_AT := Vector3(1.44, DECK + 1.24, 1.13)
const WATCH_FOV := 38.0
## We open closer, on their leader (between the two ways the men come past
## us), and swing to her door as his arm goes out at it: when.
const OPEN := Vector3(6.4, DECK + 1.3, 0.5)
const OPEN_AT := Vector3(BOSS_AT.x - 0.15, DECK + 1.3, BOSS_AT.y - 0.3)
const OPEN_FOV := 30.0
const OPEN_T := [1.75, 3.0]
## How wide of us the men pass as they come in (to our right, to our left).
const PASS := [-1.15, 1.1]
## Where their leader stands on the deck, by her side aft of her door, and
## the way he faces (0 = aft, 90 = out from her side): to the men as they
## come across the deck, her door away to his left.
## (Where: a stride and a half back along the slant he goes in on, so that
## the run he breaks into, RUN_OFF, ends where his leap begins.)
const BOSS_AT := Vector2(3.03, 2.48)
const BOSS_YAW := 128.0
## "Go, go, go!" (Casper, Dec 23: "standing there and pointing at the LAAT,
## bringing his arm back and stretching his hand out to give direction
## again"). The fifth go at it; what he said of the others is with the move
## itself (tools/bake_moves.gd, direct_on). Of the last: "still doing this
## weird thing with his arm, I want it so that he raises his arm up, his
## fingers outstretch to be flat and he brings it straight out, at the
## gunship and then puts his arm and fingers back to a natural position, his
## other arm with the rifle can be put over his shoulder like hes resting the
## blaster there". So it is that, and nothing more: his hand up beside his
## helmet, flat; straight out at her door and held; down to hang at his side.
## His carbine lies back over his right shoulder the while, and comes down
## off it into his hand before he runs (DIRECT_OFF from his left hand held
## out, both coming down together; DIRECT_OFF_LOW from that hand down
## already). It goes round for as long as they come. A leader with nothing in
## his hands (the attack shuttle's) plays DIRECT_BARE.
const DIRECT := "board/direct_on"
const DIRECT_BARE := "board/direct_bare"
const DIRECT_OFF := "board/direct_off"
const DIRECT_OFF_LOW := "board/direct_off_low"
## We first see him a moment before his hand goes up (this far into the
## move, or up to DIRECT_FIRSTS earlier or later), and he leaves off only with
## his hand held out, coming down or down: the move is played a little slower
## or faster to fit.
const DIRECT_FIRST := 0.05
const DIRECT_FIRSTS := [-0.6, 0.9]
const DIRECT_RATES := [0.84, 1.12]
## How far round his head goes to the man he is waving in (of the way to him).
const BOSS_LOOKS := 0.55
## He goes himself as the last of them turns into his place (BOSS_LEAD
## before that man stands in it), and we stay with him: there is no cut.
## (Casper, Dec 24: "When Soi is done with his animation he runs like a
## little bitch ... it feels like hes not using any of the animations we
## had, plus he pulls his gun down really slowly before he begins moving
## which looks awkward, I think we can fix this by as he starts running he
## puts his gun down. Also at the beginning of his run his legs clip", "his
## blaster seems to be attached to something and is in a fixed position
## rather than moving with him", "I'd like for the scene of the gunship out
## the hanger to be where soi is running, he begins climbing the LAAT and
## the camera zooms out to the position it needs to be in for the LAAT to
## leave the hangar, all while Soi is doing his animation to get into
## position". He was a run clip slid along a line from a stand, his rifle
## brought down first and hung in his fist, and we cut as he got to her
## door.) Now:
##   - he breaks into his run from where his hand is, held out at her door
##     or down (RUN_OFF, RUN_OFF_LOW: a recording of a man doing that, turned
##     to her door as he goes; his carbine comes down off his shoulder into
##     both his hands in his first strides. tools/bake_moves.gd, run_off);
##   - the second stride of it is the first of a leap in through the fore
##     end of her door (PLANS[0]), and he lands, steps round to his left to
##     face his men, and has a hand on his strap like the rest of them;
##   - meanwhile we pull back to where we watch her go from (LEAVE), she
##     starts up as he runs, lifts as he comes round, and is off.
const RUN_OFF := "board/run_off"
const RUN_OFF_LOW := "board/run_off_low"
const BOSS_LEAD := 1.7
## When his left hand has let go of whatever it was at and is on his rifle
## (seconds into RUN_OFF: from, to).
const BOSS_BOTH := [0.3, 0.55]
## His rifle up across his chest as he comes in past the man by her door:
## where his left hand has it (from the middle of his chest: to his left, up,
## ahead), and when (seconds after his leap begins, after his hips go up).
const BOSS_PORT_AT := Vector3(0.1, 0.0, 0.3)
const BOSS_PORT := [0.05, -0.05]
## What is left of his leap as he lands: he is this far short of where he
## turns (metres), coming at such a pace (m/s), and there after so long.
const BOSS_ON := [0.2, 1.0, 0.4]
## The man sat in her door (Casper, Dec 23: "Lets make it so the dude sitting
## down moves over slightly and looks around to see his troopers boarding
## instead of standing there so stiff"). Two clips made for him ("shuttle"
## library): in the first he looks to the men coming, shuffles over toward
## the door he holds, out of their way, and looks round over his shoulder as
## the first of them goes in past him; the second goes on from there, round
## and round: he watches each man come and climb in. The first leaves him
## SEAT_BY to his right of where it began, so he begins that far to the left
## of where he rides. He begins it SEAT_LEAD before the first man goes up.
const SEAT_OVER := "shuttle/seat_over"
const SEAT_WATCH := "shuttle/seat_watch"
const SEAT_BY := 0.16
const SEAT_LEAD := 2.4
## Her going, timed from a little before their leader lands in her (LIFTS
## before; with nobody to wait for, a second into the scene): how long until
## she is gone, when she moves off, how high she lifts first (her engines
## pass under the top of the mouth with half a metre to spare), and where we
## watch her go from (the hangar's own space: low by the back wall, off her
## starboard quarter).
const LIFTS := 0.35
const AWAY := 5.6
const GO := 2.2
const RISE := 0.9
const LEAVE := Vector3(8.4, 1.35, 6.4)
const LEAVE_FOV := 50.0
## We go back to there as he goes in: from his first stride until she is
## moving (seconds after he goes; seconds after she moves off). His
## breaking into the run is seen from where we watched the others.
const PULL_BACK := [0.5, 0.5]
## Her engines start as he runs (seconds after he goes: from, to).
const SPOOL := [0.3, 1.5]
## The same from the ground (Casper, Dec 26, of the gunships on a world: "it
## plays the take off animation but this time its from ground to sky instead
## of hangar to sky"): how long until the picture is lost, how high she
## hangs over her own dust before she goes, how hard she then climbs and
## runs (metres a second, each second), how much of her going we follow with
## our eyes (the rest of it she moves up the picture), and where we watch
## from, off her starboard quarter (her own space where she stood, metres
## over the ground).
const UP_AWAY := 6.2
const SKIDS_UP := [1.5, 3.1]             # her skids come up between these seconds of her lift (she is clear of the ground by the first)
const UP_RISE := 2.3
const UP_CLIMB := 1.9
const UP_RUN := 3.3
const UP_FOLLOW := 0.84
const UP_LEAVE := Vector3(9.9, 1.25, 10.9)
## Out of doors we first see her whole, standing where she stands, from low
## off her starboard bow (the camp and whatever lies beyond her behind her):
## for how long, from where to where we creep in meanwhile, at what, and how
## wide. Then we cut in to their leader as in the hangar.
const UP_WIDE_T := 1.9
const UP_WIDE := [Vector3(12.0, 1.5, -8.5), Vector3(10.9, 1.45, -7.3)]
const UP_WIDE_AT := Vector3(0.5, 2.4, 0.5)
const UP_WIDE_FOV := 44.0


## One of the scenes' clocks: where each man is and what he plays at any
## moment comes off it, in the gunship's own space.
class Boarding extends Node3D:
	var ship: Node3D
	var t := 0.0
	var until := 0.0          ## the cut: after it the men are aboard, as the ride has them
	var cuts := true          ## (false: there is none, the men we watched get in stay)
	var aboard := 1e9         ## when the last of them is in (the man sat in her door has nobody left to watch)
	var boss := {}            ## their leader (he goes himself, once the others are in)
	var unseen := false       ## he is not drawn, we look through his eyes (CineHelmet.cut_in); nor are the men who haven't set out
	var runners: Array = []   ## see CineHangar._plan
	var riders: Array = []    ## the gunship's own men, hidden until the cut
	var sitter: TrooperRig    ## the man sat in her door: he is there all along
	var sit_at := Vector3.ZERO  ## where he rides
	var _was := -1.0

	func _init() -> void:
		process_priority = 9      # after the men's clips, before the straps

	func _process(_delta: float) -> void:
		var dt := t - _was if _was >= 0.0 else 0.0
		_was = t
		var cut := cuts and t >= until
		for r in riders:
			(r as Node3D).visible = cut
		var straps: CineLaat.Straps = ship.get_meta("straps")
		for h in straps.holds:
			h["free"] = not cut
		if not boss.is_empty():
			(boss.rig as Node3D).visible = not cut and not unseen
		for m in runners:
			(m.rig as Node3D).visible = not cut and not unseen and t >= float(m.t_in)
		if sitter != null:
			CineHangar._sitter(self)
		if cut:
			return
		for m in runners:
			if t >= float(m.t_in):
				CineHangar._runner(self, m, dt)
		if not boss.is_empty():
			CineHangar._boss(self, dt)


## A man of the party for the deck: he plays clips, where the gunship's own
## men are posed. His boots are held to what he treads on.
static func _actor(t: Dictionary, ship: Node3D) -> Dictionary:
	var rig := TrooperRig.create(CineLaat.CLONE, Color.WHITE, TrooperRig.look_for(t))
	rig.anim_set = "loco"
	rig.head_free = 0.0
	if rig.gun in ["twin", "dc17"]:      # (in their holsters from the first picture on)
		CineMoves.carry(rig, "run")
	for mi in rig.find_children("*", "MeshInstance3D", true, false):
		(mi as MeshInstance3D).extra_cull_margin = 1.5
	ship.add_child(rig)
	if t.get("shutdown_key", false):
		SoiKey.new().on_belt(rig)
	var feet := CineSteps.Feet.new(rig, ship)
	feet.ground = Callable(CineHangar, "_ground")
	return {"rig": rig, "feet": feet, "legs": [], "leg": 0}


## How high what a boot stands on is, under a point of her space: the
## hangar's deck, and her bay floor inside her sill. The last hand's width
## to her sill it rises, so that a boot on its way in comes over her edge
## and not through it (CineSteps.Feet keeps his toes over it too).
static func _ground(x: float, _z: float) -> float:
	return lerpf(CineLaat.FLOOR, DECK, clampf((x - DOOR_X - 0.02) / 0.12, 0.0, 1.0))


static func _at(x: float, z: float, yaw: float, y: float) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, yaw), Vector3(x, y, z))


static func _flat(x: Transform3D) -> Vector2:
	return Vector2(x.origin.x, x.origin.z)


## The way a man placed like that is going (x, z).
static func _ahead(x: Transform3D) -> Vector2:
	return Vector2(x.basis.z.x, x.basis.z.z).normalized()


## ---- the stretches of a man's way. Each is a Dictionary with a `kind`:
##   "clip"   he plays a recording from c0 to c1 at `rate` and goes where it
##            went, from `base` (where its beginning is, in her space)
##   "path"   he is taken along a line (pts: four points of a curve, x and z)
##            from the pace v0 to v1, playing a clip that treads the ground
##            he covers (`per` seconds of it a metre, `c1` the moment of it
##            he ends on)
##   "stand"  he stands at `at`
## and all have t0, when it begins (the next one's t0 ends it).

## A point of a path's curve (u from 0 to 1).
static func _curve(p: Array, u: float) -> Vector2:
	if p.size() == 7:
		# (two such curves end to end: straight on, then round)
		return _curve(p.slice(0, 4), u * 2.0) if u < 0.5 else _curve(p.slice(3, 7), u * 2.0 - 1.0)
	var v := 1.0 - u
	return (p[0] as Vector2) * (v * v * v) + (p[1] as Vector2) * (3.0 * v * v * u) + (p[2] as Vector2) * (3.0 * v * u * u) + (p[3] as Vector2) * (u * u * u)


## Measure a path: its length, and how far along each 32nd of it is.
static func _measure(leg: Dictionary) -> void:
	var table := PackedFloat32Array([0.0])
	var was := _curve(leg.pts, 0.0)
	for i in 32:
		var at := _curve(leg.pts, float(i + 1) / 32.0)
		table.append(table[i] + at.distance_to(was))
		was = at
	leg["table"] = table
	leg["len"] = table[32]


## How long a path takes. Its pace: at v0 until `slow` seconds before its
## end, and evenly from there to v1 (no `slow`: evenly all the way). With a
## `peak`, he gets up to that pace over the first `rise` seconds, keeps it,
## and comes down to v1 over the last `slow`: a man who walks on from a
## near stand and stops again.
static func _takes(leg: Dictionary) -> float:
	var v0 := float(leg.v0)
	var v1 := float(leg.v1)
	var length := float(leg.len)
	if leg.has("peak"):
		var vp := float(leg.peak)
		var up := 0.5 * (v0 + vp) * float(leg.rise)
		var down := 0.5 * (vp + v1) * float(leg.slow)
		if up + down < length:
			return float(leg.rise) + float(leg.slow) + (length - up - down) / vp
		leg.erase("peak")
		leg.erase("slow")
	var slow := float(leg.get("slow", -1.0))
	if slow < 0.0 or 0.5 * (v0 + v1) * slow >= length:
		leg["slow"] = 2.0 * length / (v0 + v1)
		return float(leg.slow)
	return slow + (length - 0.5 * (v0 + v1) * slow) / v0


## How far along a path he is `tau` seconds into it, and how fast: [m, m/s].
static func _gone(leg: Dictionary, tau: float) -> Array:
	var all := float(leg.t1) - float(leg.get("began", leg.t0))
	var slow := minf(float(leg.slow), all)
	var v0 := float(leg.v0)
	var v1 := float(leg.v1)
	tau = clampf(tau, 0.0, all)
	var gone := 0.0
	var vp := v0
	var t0 := 0.0
	if leg.has("peak"):
		vp = float(leg.peak)
		t0 = float(leg.rise)
		if tau <= t0:
			return [v0 * tau + (vp - v0) * tau * tau / (2.0 * t0), v0 + (vp - v0) * tau / t0]
		gone = 0.5 * (v0 + vp) * t0
	if tau <= all - slow:
		return [gone + vp * (tau - t0), vp]
	var u := tau - (all - slow)
	return [gone + vp * (all - slow - t0) + vp * u + (v1 - vp) * u * u / (2.0 * slow), vp + (v1 - vp) * u / slow]


## Where on a path that is, and the way it runs there: [x and z, heading].
static func _along(leg: Dictionary, gone: float) -> Array:
	var table: PackedFloat32Array = leg.table
	gone = clampf(gone, 0.0, float(leg.len))
	var i := 0
	while i < 31 and table[i + 1] < gone:
		i += 1
	var u := (float(i) + (gone - table[i]) / maxf(table[i + 1] - table[i], 0.0001)) / 32.0
	var d := _curve(leg.pts, minf(u + 0.02, 1.0)) - _curve(leg.pts, maxf(u - 0.02, 0.0))
	return [_curve(leg.pts, u), atan2(d.x, d.y)]


## Where a recording has its man `c` seconds into it (her space): where it
## went, cut short and raised as the stretch says, and made to end at `ends`
## if it has one.
static func _clip_at(leg: Dictionary, c: float) -> Transform3D:
	var clip := String(leg.clip)
	var x := CineSteps.root_at(clip, c)
	if leg.has("ends"):
		x = CineSteps.root_to(clip, c, leg.ends, float(leg.warp[0]), float(leg.warp[1]))
	var o := x.origin
	if leg.has("reach"):
		var from := CineSteps.root_at(clip, float(leg.reach[0])).origin
		if c > float(leg.reach[0]):
			o.x = from.x + (o.x - from.x) * float(leg.reach[1])
			o.z = from.z + (o.z - from.z) * float(leg.reach[1])
	if leg.has("comes"):
		# (`comes`: he is still coming in as the recording begins: so far
		# short of it (metres, behind where it has him), at such a pace
		# (m/s), and there after so long. A man does not stop and then
		# reach: his last step in and the reach are one move.)
		var short := float(leg.comes[0])
		var u := clampf((c - float(leg.c0)) / float(leg.rate) / float(leg.comes[2]), 0.0, 1.0)
		var a := clampf(2.0 - float(leg.comes[1]) * float(leg.comes[2]) / short, -0.9, 2.0)
		o.z -= short * (1.0 - u) * (1.0 - u) * (1.0 + a * u)
	o.y *= float(leg.get("arc", 1.0))
	if leg.has("lift"):
		o.y += float(leg.lift[2]) * TrooperRig.ease(c, float(leg.lift[0]), float(leg.lift[1]))
	return (leg.base as Transform3D) * Transform3D(x.basis, o)


## A stretch on a recording.
static func _clip_leg(clip: String, t0: float, rate: float, c0: float, c1: float, base: Transform3D, blend := 0.25) -> Dictionary:
	return {"kind": "clip", "clip": clip, "t0": t0, "t1": t0 + (c1 - c0) / rate, "rate": rate, "c0": c0, "c1": c1, "base": base, "blend": blend}


## A stretch at a walk down her bay, from where he is to where the next thing
## begins: whole steps, so many that he comes onto the boot it begins on
## (`want`; "" = either). `on`: the boot he is on now.
static func _walk_leg(t0: float, from: Transform3D, to: Transform3D, on: String, want: String, v0: float, v1: float, via = null) -> Dictionary:
	var a := _flat(from)
	var d := _flat(to)
	var reach := a.distance_to(d)
	var leg := {"kind": "path", "clip": WALK, "t0": t0, "v0": v0, "v1": v1, "y": CineLaat.FLOOR, "blend": 0.28,
		"pts": [a, (via as Vector2) if via != null else a + _ahead(from) * reach * 0.35, d - _ahead(to) * reach * 0.35, d]}
	_measure(leg)
	var n := maxi(roundi(float(leg.len) / STEP), 1)
	if want != "" and (n % 2 == 0) != (on == want):
		n += 1 if float(leg.len) / STEP > float(n) else -1
	n = maxi(n, 1 if (want == "" or on != want) else 2)
	leg["steps"] = n
	leg["per"] = float(n) * WALK_HALF / float(leg.len)
	leg["c1"] = float(WALK_ON[on]) + float(n) * WALK_HALF + WALK_LATE
	# (a walk of more than two steps: he gets up to a walking pace in it)
	if n > 2 and maxf(v0, v1) < WALK_PACE:
		leg["peak"] = WALK_PACE
		leg["rise"] = 0.45
		leg["slow"] = 0.5
	leg["t1"] = t0 + _takes(leg)
	return leg


## Plan the men: who comes when, from where, how, to which place. Returns
## the cut.
static func _plan(b: Boarding, party: Array, ship: Node3D) -> float:
	var riders: Array = ship.get_meta("rigs")
	var straps: CineLaat.Straps = ship.get_meta("straps")
	var n := mini(party.size(), CineLaat.SPOTS.size())
	var k := 0
	var t_up := FIRST
	var last := 0.0
	var before := ""
	for place in ORDER:
		if place >= n:
			continue
		# (a man who slows to step up is longer on his way across the deck
		# than one who leaps: behind a leaper he comes that much later, or
		# the two would be shoulder to shoulder out there)
		var run := String(WAYS_IN[PLANS[place]["in"]].run)
		if before != "" and run != before:
			t_up += AFTER_OTHER
		before = run
		var m := _actor(party[place], ship)
		_man(m, place, k, t_up, riders[place], straps)
		b.runners.append(m)
		last = maxf(last, float(m.t_set))
		k += 1
		t_up += EVERY + float(GAPS[k % GAPS.size()])
	var boss := _actor(party[0], ship)
	b.boss = boss
	_boss_plan(boss, last, not b.runners.is_empty(), riders[0], straps)
	return float(boss.t_land)


## One man's way: across the deck at a run, up into her, down her bay and
## round to face the way he rides. `t_up`: when his hips start up.
static func _man(m: Dictionary, place: int, k: int, t_up: float, rider: Node3D, straps: CineLaat.Straps) -> void:
	var plan: Dictionary = PLANS[place]
	var way: Dictionary = WAYS_IN[plan["in"]]
	var run: Dictionary = RUNS[way.run]
	var to := _at(rider.position.x, rider.position.z, rider.rotation.y, CineLaat.FLOOR)
	var legs: Array = m.legs
	m["place"] = place
	m["held"] = String(way.run)
	m["way"] = String(plan["in"])
	# ---- up into her: the recording, begun so that the boot he leaves the
	# deck from stands `out` off her sill, on his lane
	var clip := String(way.clip)
	var rate := float(plan.get("rate", way.rate))
	var c0 := float(way.from)
	var c1 := float(plan.get("over", way.over))
	var yaw := deg_to_rad(float(plan.get("yaw", -90.0)))
	var boot := Vector2(DOOR_X + float(way.out), float(plan.lane))
	var begins := boot - Vector2(sin(yaw), cos(yaw)) * float(way.off)
	var t_a := t_up - (float(way.lift[0]) - c0) / rate
	var entry := _clip_leg(clip, t_a, rate, c0, c1, _at(begins.x, begins.y, yaw, DECK), 0.18)
	entry["arc"] = float(plan.get("arc", way.get("arc", 1.0)))
	if way.has("reach"):
		entry["reach"] = [way.reach[0], float(plan.get("reach", way.reach[1]))]
	# (what her floor is higher than what the recording ends on)
	entry["lift"] = [way.lift[0], way.lift[1], FLOOR_UP - CineSteps.root_at(clip, minf(maxf(c1, float(way.lift[1])), CineSteps.length(clip))).origin.y * float(entry.arc)]
	if way.has("flight"):
		# (a recording made for her floor: it says itself how far under his
		# standing height it leaves him, down in his knees)
		entry["lift"][2] = FLOOR_UP
	# ---- across the deck to there at a run, past us on one side or the
	# other, square to her side for the last of it
	var first := _clip_at(entry, c0)
	var p3 := _flat(first)
	var by := Vector2(WATCH.x, WATCH.z + float(PASS[k % 2]))
	var far := p3 + (by - p3) * (RUN_FROM / (by.x - p3.x))
	var straight := p3 - _ahead(first) * 1.6
	var across := {"kind": "path", "clip": String(run.clip), "pts": [far, far.lerp(straight, 0.5), straight, p3], "v0": float(run.pace), "v1": float(way.v_in) * rate,
		"slow": float(way.slow), "per": 1.0 / float(run.v), "y": DECK, "blend": 0.0, "run": true}
	_measure(across)
	across["t1"] = t_a
	across["t0"] = t_a - _takes(across)
	# (his stride: the boot the recording begins on is the one coming down)
	across["c1"] = float(run[way.boot]) - (float(way.down) - c0) / rate * float(across.v1) / float(run.v)
	legs.append(across)
	legs.append(entry)
	m["t_in"] = float(across.t0)
	m["t_up"] = t_up
	m["t_land"] = t_a + (float(way.lift[1]) - c0) / rate
	m["feet_from"] = t_a - 0.25
	# ---- down her bay and round. (The way a recording has him turned is
	# the way his hips are turned, which swing with his stride: the way he
	# is GOING as it hands him over is another thing, and the walk starts
	# out along that, his body coming round to it.)
	var here := _clip_at(entry, c1)
	here.origin.y = CineLaat.FLOOR
	var going := (_flat(here) - _flat(_clip_at(entry, c1 - 0.12))).normalized()
	var moving := Transform3D(Basis(Vector3.UP, atan2(going.x, going.y)), here.origin)
	var t := float(entry.t1)
	var on := String(way.on)
	var pace := float(way.v_out) * rate
	if plan.has("turn"):
		var turn := String(plan.turn)
		var how: Dictionary = TURNS[turn]
		var end := CineSteps.root_end(turn)
		var c_t := float(plan.get("turn_from", 0.0))
		if way.has("flight"):
			# (he comes round in the air and lands where the rest of it, the
			# recording's own landing, ends in his place: what the leap is
			# off by is put in while he is off the ground, where nothing of
			# him is on anything)
			var rest := CineSteps.root_at(turn, c_t).affine_inverse() * CineSteps.root_end(turn)
			var lands := (entry.base as Transform3D).affine_inverse() * (to * rest.affine_inverse())
			lands.origin.y = CineSteps.root_end(clip).origin.y
			entry["ends"] = lands
			entry["warp"] = way.flight
			here = _clip_at(entry, c1)
		var round := _clip_leg(turn, t, float(plan.get("turn_rate", TURN_RATE)), c_t, CineSteps.length(turn), here * CineSteps.root_at(turn, c_t).affine_inverse(), 0.3)
		if plan.get("walk", true):
			# (where the turn has to begin, to end in his place)
			var begin := to * end.affine_inverse()
			if plan.has("head"):
				var head := Basis(Vector3.UP, deg_to_rad(float(plan.head)))
				begin = Transform3D(head, to.origin - head * end.origin)
			else:
				# ... and it begins turned the way he comes to it, so that he
				# walks to it in a line and not in an S: what the turn then
				# has too much or too little of is put in as he steps round.
				var own := begin.basis.get_euler().y
				for i in 3:
					var chord := _flat(begin) - _flat(here)
					var head := Basis(Vector3.UP, own + clampf(angle_difference(own, atan2(chord.x, chord.y)), -TURN_WARP, TURN_WARP))
					begin = Transform3D(head, to.origin - head * end.origin)
			begin.origin.y = CineLaat.FLOOR
			var walk := _walk_leg(t, moving, begin, on, String(how.on), pace, float(how.v) * TURN_RATE, plan.get("via"))
			walk["head"] = here.basis.get_euler().y
			legs.append(walk)
			t = float(walk.t1)
			round = _clip_leg(turn, t, TURN_RATE, 0.0, CineSteps.length(turn), begin, 0.3)
		# (what is left over is put in while he is stepping round)
		if not way.has("flight"):
			round["ends"] = (round.base as Transform3D).affine_inverse() * to
			round["warp"] = [maxf(0.25, c_t), CineSteps.length(turn) - 0.35]
		elif not (CineMoves.note(turn, "steps", {}) as Dictionary).is_empty():
			round["up"] = CineMoves.note(turn, "steps", {})
		legs.append(round)
		t = float(round.t1)
	else:
		var walk := _walk_leg(t, moving, to, on, "", pace, 0.3)
		walk["head"] = here.basis.get_euler().y
		legs.append(walk)
		t = float(walk.t1)
	legs.append({"kind": "stand", "clip": "hub/unarmed_idle", "t0": t, "at": to, "phase": 1.9 * float(place), "blend": SETTLE})
	m["t_set"] = t
	for h in straps.holds:
		if int(h.get("spot", -1)) == place:
			m["strap"] = h


## Their leader's: he waves them in until the last of them is turning into
## his place, and goes himself (see RUN_OFF). `last`: when the last man
## stands in his place. Returns nothing: when he goes (t_go), when his leap
## begins (t_a) and the rest are his, as any man's (_man).
static func _boss_plan(m: Dictionary, last: float, waves: bool, rider: Node3D, straps: CineLaat.Straps) -> void:
	var rig: TrooperRig = m.rig
	var here := _at(BOSS_AT.x, BOSS_AT.y, deg_to_rad(BOSS_YAW), DECK)
	# (a carbine goes over his shoulder; anything else he keeps as he stands
	# with it, and has it so before we first see him: set here, its hold
	# takes it at once and does not go over to it as the scene opens)
	var clip := DIRECT if rig.gun == "" else DIRECT_BARE
	if rig.gun != "":
		CineMoves.carry(rig, "direct")
	var t := 1.0
	var rate := 1.0
	var low := true
	# (with nobody to send in he stands there, his hand down, and goes)
	var first := float(CineMoves.note(RUN_OFF_LOW, "from", 4.6)) - t
	if waves:
		t = maxf(last - BOSS_LEAD, 1.0)
		var fit := _direct_fit(clip, t, 0.0, true)
		rate = float(fit[0])
		first = float(fit[1])
		low = bool(fit[2])
	# (It is how he stands from the first frame we have of him: nothing to
	# come to it from. Casper, Dec 24: "Soi's gun flicks up at about 0:04, it
	# needs to start over his shoulder instead of flicking there".)
	var stands := {"kind": "stand", "clip": clip, "t0": -1.0, "at": here, "rate": rate, "phase": first, "blend": 0.0}
	# ---- his way in, as any man's, from where his run ends
	var off := RUN_OFF_LOW if low else RUN_OFF
	var long := CineSteps.length(off)
	var plan: Dictionary = PLANS[0]
	var way: Dictionary = WAYS_IN[plan["in"]]
	var t_a := t + long
	_man(m, 0, 0, t_a + (float(way.lift[0]) - float(way.from)) / float(plan.get("rate", way.rate)), rider, straps)
	var legs: Array = m.legs
	var entry: Dictionary = legs[1]
	# ---- and the run to it: the recording, ending where the leap begins
	var go := _clip_leg(off, t, 1.0, 0.0, long, here, 0.2)
	go["ends"] = here.affine_inverse() * _clip_at(entry, float(entry.c0))
	go["warp"] = [0.15, long]
	# (the boots he stands on stay where they are until the recording lifts them)
	var down := {}
	var stood: Dictionary = CineMoves.note(off, "stands", {})
	for side in stood:
		if not (stood[side] as Array).is_empty() and float(stood[side][0][0]) <= 0.0:
			down[side] = float(stood[side][0][1])
	go["down"] = down
	legs[0] = go
	legs.insert(0, stands)
	# (he does not land and stop: what is left of his leap carries him on
	# into his turn)
	for leg in legs:
		if String(leg.clip) == String(plan.turn) and not plan.get("walk", true) and not way.has("flight"):
			var on := leg.base as Transform3D
			var base := Transform3D(on.basis, on.origin + on.basis.z * float(BOSS_ON[0]))
			leg["ends"] = base.affine_inverse() * (on * (leg.ends as Transform3D))
			leg["base"] = base
			leg["comes"] = BOSS_ON
			leg["down"] = {String(way.on): 0.2}
	m["t_go"] = t
	m["t_a"] = t_a
	m["t_in"] = 0.0
	m["feet_from"] = -1.0
	# (his hand goes up to his strap closer in to his chest than the others':
	# the man by her door has his own elbow up beside it)
	m["grab_via"] = Vector3(-0.02, -0.2, 0.26)
	# (he lands off one leg into a stand: see CineSteps.Feet.eased)
	(m.feet as CineSteps.Feet).eased = true
	# (... and comes round the last of his turn on her floor)
	(m.feet as CineSteps.Feet).turns = true


## Where a stretch has its man at the scene's moment t (her space, his
## height on what he stands on), playing its clip. Feet are told which boots
## a treading clip has down (`down`).
static func _pose(rig: TrooperRig, leg: Dictionary, t: float, down: Dictionary, m := {}) -> Transform3D:
	rig.state = TrooperRig.IDLE
	var clip := String(leg.clip)
	var blend := float(leg.get("blend", 0.25))
	match String(leg.kind):
		"clip":
			var rate := float(leg.rate)
			var want := clampf(float(leg.c0) + (t - float(leg.t0)) * rate, float(leg.c0), float(leg.c1))
			rig.drive_to(clip, want, rate, blend, 0.07)
			# (`down`: a boot that stays where the stretch before put it for
			# so long into this one, whatever the clips going over do)
			if leg.has("down"):
				for s in leg.down:
					if t - float(leg.t0) < float(leg.down[s]):
						down[s] = true
			# (`up`: a boot the recording steps with between two moments of
			# it, too small a step for its speed to say so)
			if leg.has("up"):
				for s in leg.up:
					if want >= float(leg.up[s][0]) and want < float(leg.up[s][1]):
						down[s] = false
			# (he is where the recording was at the moment of it he is showing)
			return _clip_at(leg, clampf(rig.clip_time(), float(leg.c0), float(leg.c1)) if rig.playing() == clip else want)
		"path":
			# (`began`: he was on this stretch before we saw him on it, a cut)
			var gone := _gone(leg, t - float(leg.get("began", leg.t0)))
			var per := float(leg.per)
			var c := float(leg.c1) - (float(leg.len) - float(gone[0])) * per
			if leg.has("per1"):
				# (`per1`: his strides get shorter, or longer, along it: so
				# much of the clip a metre at its end, `per` at its beginning.
				# A man slowing out of a run keeps his feet going as fast and
				# covers less ground with each stride.)
				var along := float(gone[0]) / float(leg.len)
				var by := float(leg.per1) - float(leg.per)
				c = float(leg.c1) - float(leg.len) * (float(leg.per) * (1.0 - along) + by * 0.5 * (1.0 - along * along))
				per = float(leg.per) + by * along
			rig.drive_to(clip, c, float(gone[1]) * per, blend, 0.03)
			# (`treads`: this stretch's own word on when the clip's boots are down)
			if leg.has("treads") or TREADS.has(clip):
				var tr: Dictionary = leg.treads if leg.has("treads") else TREADS[clip]
				var ph := fposmod(c, float(tr.len))
				for s in ["l", "r"]:
					down[s] = (ph >= float(tr[s][0]) and ph <= float(tr[s][1])) or (ph + float(tr.len) >= float(tr[s][0]) and ph + float(tr.len) <= float(tr[s][1]))
			var where := _along(leg, float(gone[0]))
			var head := float(where[1])
			if leg.has("head"):
				head = lerp_angle(float(leg.head), head, TrooperRig.ease(t - float(leg.t0), 0.0, float(leg.get("head_t", HEAD_T))))
			# (At a run both his boots are off the deck between strides: he is
			# not pulled down onto it then, only kept from going under it.)
			# At a walk a boot comes down on its heel, its toe still in the
			# air, as the other leaves: no more than WALK_SINKS of that is
			# taken for the clip floating (the boots are held to her floor
			# anyway), or he would duck at every other step.
			var lift := rig.foot_lift()
			# (`slope`: what he treads on is not level, a ramp: its height where he is)
			var floor_y := float((leg.slope as Callable).call((where[0] as Vector2).x, (where[0] as Vector2).y)) if leg.has("slope") else float(leg.y)
			var sink := minf(lift, 0.0) if leg.get("run", false) else minf(lift, WALK_SINKS)
			# (`calm`: what his clip is off the deck by does not jump, it
			# changes no faster than this (m/s). One clip going over to
			# another can have a boot under the deck for a frame, and he was
			# heaved up by as much for that frame.)
			if m.has("calm"):
				var since := t - float(m.get("sink_t", -9.0))
				if since >= 0.0 and since < 0.2:
					sink = move_toward(float(m.sink), sink, float(m.calm) * since)
				m["sink"] = sink
				m["sink_t"] = t
			return _at((where[0] as Vector2).x, (where[0] as Vector2).y, head, floor_y - sink)
	rig.drive_to(clip, t * float(leg.get("rate", 1.0)) + float(leg.get("phase", 0.0)), float(leg.get("rate", 1.0)), blend, 0.3)
	var at: Transform3D = leg.at
	return Transform3D(at.basis, at.origin - Vector3(0.0, rig.foot_lift(), 0.0))


## Put a man where his way has him at the scene's moment b.t, playing what
## it has him play, his boots held to what they tread on. Returns the
## stretch he is on.
static func _move(b: Boarding, m: Dictionary, dt: float) -> Dictionary:
	return move_at(b.t, m, dt)


## The same by the clock alone (the attack shuttle's scenes, CineShuttle).
static func move_at(t: float, m: Dictionary, dt: float) -> Dictionary:
	var rig: TrooperRig = m.rig
	var legs: Array = m.legs
	var i := int(m.leg)
	while i + 1 < legs.size() and t >= float(legs[i + 1].t0):
		i += 1
	if i != int(m.leg) and m.has("y"):
		m["y_t0"] = float(m.get("t_was", t))
		m["y_was"] = float(m.y)
		m["y_v0"] = clampf(float(m.get("vy", 0.0)), -GIVE_MOST, GIVE_MOST)
		m.erase("y_w")
	m["leg"] = i
	var leg: Dictionary = legs[i]
	var down := {}
	var pose := _pose(rig, leg, t, down, m)
	var y := pose.origin.y
	if m.has("y_t0"):
		# A man still coming down, or still going up, as one stretch hands
		# him to the next does not stop dead: what he is off by, and how
		# fast he was going, die away as a damped spring's would. Coming
		# down onto her floor, his knees take it and he comes up again;
		# still rising on a step, he slows into standing.
		if not m.has("y_w"):
			var off := float(m.y_was) - y
			m["y_d0"] = off
			var gets := absf(float(m.y_v0) / off) if off * float(m.y_v0) < -0.0001 else 1e9
			m["y_w"] = maxf(gets, GIVE_W[0]) if gets < GIVE_W[1] else 1.0 / GIVE_T
		var since := t - float(m.y_t0)
		var w := float(m.y_w)
		y += (float(m.y_d0) + (float(m.y_v0) + w * float(m.y_d0)) * since) * exp(-w * since)
		if since > 1.5:
			m.erase("y_t0")
	if dt > 0.0 and m.has("y"):
		m["vy"] = (y - float(m.y)) / dt
	m["y"] = y
	m["t_was"] = t
	rig.position = Vector3(pose.origin.x, y, pose.origin.z)
	rig.rotation.y = pose.basis.get_euler().y
	m["at"] = _flat(pose)
	var feet: CineSteps.Feet = m.feet
	feet.on = t >= float(m.feet_from) and t < float(m.get("feet_to", 1e9))
	feet.frame(dt, down)
	return leg


## One of the runners at the scene's moment b.t.
static func _runner(b: Boarding, m: Dictionary, dt: float) -> void:
	var t := b.t
	var rig: TrooperRig = m.rig
	_move(b, m, dt)
	var t_land := float(m.t_land)
	var t_set := float(m.t_set)
	# ---- anything longer or heavier than a carbine is in both hands all the
	# way across, up before him as he goes in, and stood on her floor by his
	# boots; an ARC's pistols stay in their holsters
	if rig.gun != "":
		var how := "run"
		if t >= t_set - 0.3:
			how = "stand"
		elif t >= t_land + DOWN_AFTER:
			how = "down"
		elif t >= float(m.t_up) - 0.35:
			how = "close"
		CineMoves.carry(rig, how)
	# ---- his rifle. Trailed, it is in the one hand all the way: its muzzle
	# down beside him, swinging with his arm as he runs, and hanging once he
	# is in her. The others have it in both hands until they are in her.
	var hang := TrooperRig.ease(t, t_land + 0.05, t_land + 0.05 + HANG_T)
	if String(m.held) == "trail":
		var reach := rig.global_transform.basis.inverse() * (rig.bone_pos("r_hand") - rig.bone_pos("r_upper"))
		rig.one_hand = (DropOff.TRAIL + Vector3(0.0, 0.0, DropOff.TRAIL_SWING * reach.z)).lerp(DropOff.LOW_WAY, hang)
		rig.one_hand_w = 1.0
	else:
		rig.one_hand = DropOff.LOW_WAY
		rig.one_hand_w = hang
	if rig.gun != "":
		rig.one_hand_w = 0.0
	# ---- a hand up to his strap as he comes round
	var t_grab := t_set + GRAB_AFTER
	var grab := TrooperRig.ease(t, t_grab - GRAB_T, t_grab)
	if grab > 0.0 and m.has("strap"):
		var X := b.ship.global_transform
		var straps: CineLaat.Straps = b.ship.get_meta("straps")
		var bar: Array = straps.free_at(m.strap)
		var B := Basis(Vector3.UP, rig.rotation.y)
		# (It comes up in front of him, past his chest, and not out sideways:
		# from where it hung, by GRAB_VIA off his shoulder, to the bar.)
		var shoulder := rig.bone_pos("l_upper")
		var hung := shoulder + X.basis * (B * GRAB_HUNG)
		var via := shoulder + X.basis * (B * (m.get("grab_via", GRAB_VIA) as Vector3))
		var hand := hung.lerp(via, grab).lerp(via.lerp(X * (bar[0] as Vector3), grab), grab)
		var elbow := Vector3(0.3, -0.8, 0.35).lerp(Vector3(0.85, 0.0, 0.5), grab)
		# (His fingers go the way his hand does: down and forward as it leaves
		# his side, forward as it comes up past his chest, up as it closes on
		# the bar. Held up all the way, his wrist was bent right back at the
		# start of it: 119 degrees on their leader, measured.)
		var low := (X.basis * (B * GRAB_FINGERS[0])).normalized()
		var mid := (X.basis * (B * GRAB_FINGERS[1])).normalized()
		var fingers := low.slerp(mid, grab).slerp(mid.slerp(X.basis * Vector3.UP, grab), grab)
		rig.reach_hand("l", hand, fingers, X.basis * (B * elbow), 1.0, TrooperRig.ease(grab, 0.0, GRAB_IN))


## Who is being watched in at a moment: where the man about to board is (x,
## z in her space). Eyes go to the next man as each one goes up.
static func _watched(b: Boarding, t: float) -> Vector2:
	var to := Vector2.ZERO
	var w := 0.0
	for i in b.runners.size():
		var m: Dictionary = b.runners[i]
		# (each man has their eyes from when the man before goes up until he
		# is in himself)
		var mine := TrooperRig.ease(t, float(b.runners[i - 1].t_up) + 0.15, float(b.runners[i - 1].t_up) + 0.6) if i > 0 else 1.0
		var gone := TrooperRig.ease(t, float(m.t_up) + 0.15, float(m.t_up) + 0.6) if i < b.runners.size() - 1 else 0.0
		var k := mine * (1.0 - gone)
		var at: Vector2 = m.get("at", (m.legs[0].pts[0] as Vector2))
		if t < float(m.t_in):
			at = m.legs[0].pts[0]
		to += at * k
		w += k
	return to / maxf(w, 0.001)


## A leader's stretches by a door: he sends them in, and is ready to go
## himself at `t_go`. `t_seen`: when the camera first has him. `armed`: his
## carbine is over his shoulder, and comes down off it before `t_go`.
static func directs(here: Transform3D, t_go: float, t_seen := 0.0, armed := true) -> Array:
	var clip := DIRECT if armed else DIRECT_BARE
	var t_off := t_go - (CineSteps.length(DIRECT_OFF) if armed else 0.0)
	var fit := _direct_fit(clip, t_off, t_seen, armed)
	var legs := [{"kind": "stand", "clip": clip, "t0": -1.0, "at": here, "rate": float(fit[0]), "phase": float(fit[1]), "blend": 0.3}]
	if armed:
		legs.append({"kind": "stand", "clip": DIRECT_OFF_LOW if fit[2] else DIRECT_OFF, "t0": t_off, "at": here, "rate": 1.0, "phase": -t_off, "blend": 0.25})
	return legs


## How the sending-in is played to leave off at `t_off` with his hand down,
## or (`held_too`) held out at the door: [how fast, how far into it he is at
## the scene's beginning (a stand stretch's "phase"), true = his hand is
## down]. The nearest to its own pace, and to our first sight of him as
## planned (`t_seen`), that does.
static func _direct_fit(clip: String, t_off: float, t_seen: float, held_too: bool) -> Array:
	var long := CineSteps.length(clip)
	var rest: Array = CineMoves.note(clip, "rest", [2.9, 4.95])
	var held: Array = CineMoves.note(clip, "held", [1.78, 2.65])
	var ends := [[float(rest[0]), float(rest[1]), true]]
	if held_too:
		ends.append([float(held[0]), float(held[1]), false])
	var rate := 1.0
	var first := DIRECT_FIRST
	var low := true
	var least := 1e9
	for k in 51:
		var f := lerpf(float(DIRECT_FIRSTS[0]), float(DIRECT_FIRSTS[1]), k / 50.0)
		for j in 57:
			var r := lerpf(float(DIRECT_RATES[0]), float(DIRECT_RATES[1]), j / 56.0)
			var cost := absf(r - 1.0) * 5.0 + absf(f - DIRECT_FIRST)
			if cost >= least:
				continue
			var at := fposmod(f + (t_off - t_seen) * r, long)
			for e in ends:
				if (at >= float(e[0]) and at <= float(e[1])) or (at + long >= float(e[0]) and at + long <= float(e[1])):
					least = cost
					rate = r
					first = f
					low = bool(e[2])
	return [rate, first - t_seen * rate, low]


## Their leader, whoever he is: on the deck by her door, and from his leap
## on one of the men getting in.
static func _boss(b: Boarding, dt: float) -> void:
	var t := b.t
	var m := b.boss
	var rig: TrooperRig = m.rig
	if t >= float(m.t_a):
		_runner(b, m, dt)
		# He comes in past the man by her door, with a hand's width to spare
		# if his rifle is low across him as he runs with it (his left hand
		# was 12 cm off that man's thigh, measured). It comes up across his
		# chest for the squeeze through, and down again as he lands.
		var up := TrooperRig.ease(t, float(m.t_a) + BOSS_PORT[0], float(m.t_up) + BOSS_PORT[1]) * (1.0 - TrooperRig.ease(t, float(m.t_land) - 0.05, float(m.t_land) + 0.3))
		if up > 0.0 and rig.gun == "":
			var B := rig.global_transform.basis.orthonormalized()
			rig.reach_hand("l", rig.bone_pos("chest") + B * BOSS_PORT_AT * rig.size(), B * Vector3(0.35, 0.5, 0.79).normalized(), Vector3(0.5, -0.8, 0.1), 1.0, up)
			rig.regrip()
		return
	var leg := _move(b, m, dt)
	var clip := String(leg.clip)
	var at := t * float(leg.get("rate", 1.0)) + float(leg.get("phase", 0.0))
	var runs := String(leg.kind) == "clip"
	if runs:
		at = clampf(rig.clip_time(), 0.0, float(leg.c1)) if rig.playing() == clip else (t - float(leg.t0)) * float(leg.rate)
	# His left hand is his own as he sends them in, and on his rifle from
	# his second stride.
	rig.one_hand = DropOff.LOW_WAY
	rig.one_hand_w = 1.0 - TrooperRig.ease(at, float(BOSS_BOTH[0]), float(BOSS_BOTH[1])) if runs else 1.0
	if rig.gun != "":
		# (Not a carbine: in its own hold, his left hand free for them until he goes.)
		CineMoves.carry(rig, "run" if runs else "direct")
		rig.one_hand_w = 0.0 if runs else 1.0
	else:
		# It lies back over his right shoulder as he sends them in, and comes
		# down into both his hands as he pushes off: the move says where.
		CineMoves.rifle(rig, clip, at, -1.0, 0.3, not m.has("led"))
		m["led"] = true
	if not runs and not b.runners.is_empty():
		# His eyes: on the man coming (to his left is +), on top of the
		# move's own glances at her door.
		var seen := _watched(b, t) - (m.at as Vector2)
		var on := TrooperRig.ease(t, 0.0, 0.5) * (1.0 - TrooperRig.ease(t, float(m.t_go) - 0.5, float(m.t_go)))
		var look := rad_to_deg(angle_difference(rig.rotation.y, atan2(seen.x, seen.y)))
		rig.nudge("head", 0.0, clampf(look, -60.0, 60.0) * BOSS_LOOKS * on)


## The man sat in her door, at the scene's moment b.t: he shuffles over and
## watches them in (SEAT_OVER, then SEAT_WATCH). Once they are all in
## (b.aboard), or after the cut, he sits as he rides. (His right hand on the
## door and the rifle on his lap are CineLaat.DoorSeat's, on top of whatever
## he plays.)
const SEAT_BACK := 0.6
static func _sitter(b: Boarding) -> void:
	var rig := b.sitter
	if b.runners.is_empty() or not rig.has_clip(SEAT_OVER) or not rig.has_clip(SEAT_WATCH):
		return
	var t := b.t
	var from := float(b.runners[0].t_up) - SEAT_LEAD
	var over := CineSteps.length(SEAT_OVER)
	var want := "sitting_idle"
	var at := -1.0
	var cut := b.cuts and t >= b.until
	if not cut and t < b.aboard and t >= from:
		want = SEAT_OVER if t < from + over else SEAT_WATCH
		at = (t - from) / over if want == SEAT_OVER else fposmod(t - from - over, CineSteps.length(SEAT_WATCH)) / CineSteps.length(SEAT_WATCH)
	if String(rig.anim) != want:
		rig.play_anim(want, 0.0 if cut else (SEAT_BACK if t >= b.aboard else 0.3), at)
	# (his left is the gunship's nose side: that is where he begins. The
	# shuffle is in the clips: going back to how he rides, he is put where
	# they left him as they go out.)
	var by := 0.0 if cut else SEAT_BY * (1.0 - TrooperRig.ease(t, b.aboard, b.aboard + SEAT_BACK))
	rig.position = b.sit_at + rig.transform.basis.x.normalized() * by


## Where a gunship is as she leaves the ground: `tb` seconds after the last
## man is nearly in (she hangs over her dust from 0.8, and goes at GO), in
## the shot's space, for one that stood at PARK. which: 0 is ours; the others
## rock and bank their own way.
static func _lift_off(tb: float, which: float) -> Transform3D:
	var go := maxf(tb - GO, 0.0)
	var up := TrooperRig.ease(tb, 0.8, GO + 0.9)
	var hover := up * (1.0 - TrooperRig.ease(go, 0.3, 1.6))
	var ph := which * 1.7
	var climb := maxf(go - 0.35, 0.0)
	var at := PARK + Vector3(0.06 * sin(tb * 1.9 + ph) * hover,
		UP_RISE * up + 0.05 * sin(tb * 2.6 + 1.0 + ph) * hover + UP_CLIMB * climb * climb * TrooperRig.ease(go, 0.35, 1.5),
		-UP_RUN * go * go * TrooperRig.ease(go, 0.0, 0.9))
	# (her nose goes down as she gathers way and comes up again as she climbs)
	var nose := -6.5 * TrooperRig.ease(go, 0.0, 0.9) * (1.0 - 1.9 * TrooperRig.ease(go, 1.3, 3.2)) + 0.8 * sin(tb * 2.2 + ph) * hover
	var roll := 1.2 * sin(tb * 1.7 + 0.5 + ph) * hover
	return Transform3D(Basis.from_euler(Vector3(deg_to_rad(nose), 0.0, deg_to_rad(roll))), at)


## Her skids (LaatSkids) come up under her belly once she is off the ground:
## `tb` as _lift_off has it. In the air she is as she is in the ride.
static func _skids_up(ship: Node3D, tb: float) -> void:
	var skids := ship.get_node_or_null("Skids") as Node3D
	if skids == null:
		return
	var up := TrooperRig.ease(tb, float(SKIDS_UP[0]), float(SKIDS_UP[1]))
	skids.visible = up < 0.999
	# (drawn up towards her belly, and flat against it at the last)
	skids.scale = Vector3(1.0, 1.0 - 0.94 * up, 1.0)
	skids.position.y = LaatSkids.BELLY * 0.94 * up + 0.05 * up


## The loading scene. opts: party (troopers, most senior first), outside
## ("space" or "canyon": what the hangar's mouth looks out on), or ground (she
## stands out of doors: "canyon" is the camp on Anaxes, anything else a world
## of the battle maps, see `field`) with also (how many more gunships go with
## her), hour (a look of MapLook's for that world, "" = today's) and helmet
## (true: their leader puts his helmet on first, through his own eyes).
static func embark(opts := {}) -> CineShot:
	var s := CineShot.new()
	s.holds = false
	var party: Array = opts.get("party", [])
	# (opts.ground: she stands out of doors on that ground, see `field`)
	var ground := String(opts.get("ground", ""))
	var st := field(s, party, ground, opts) if ground != "" else stage(s, party, String(opts.get("outside", "space")), opts)
	var ship: Node3D = st.ship
	var tread := "step_ground" if ground != "" else "step_deck"
	# (the cart that fuels her is out of the men's way, by the wall)
	var cart: Node3D = (st.root as Node3D).find_child("FuelCart", false, false) if ground == "" else null
	if cart != null:
		cart.position = Vector3(8.4, 0.0, -9.2)
		cart.rotation.y = 0.25
	var b := Boarding.new()
	b.ship = ship
	var riders: Array = ship.get_meta("rigs")
	for i in riders.size():
		if i != 2:
			b.riders.append(riders[i])
		else:
			b.sitter = riders[i]
			b.sit_at = (riders[i] as Node3D).position
	# (No cut: the men we watch get in are the men she leaves with, and her
	# own riders stay out of sight.)
	b.cuts = false
	var t_go := 0.0
	var cut := 1.0
	if not party.is_empty():
		cut = _plan(b, party, ship) - LIFTS
		t_go = float(b.boss.t_go)
		b.aboard = float(b.boss.t_land)
	b.until = cut
	ship.add_child(b)
	ship.move_child(b, (ship.get_meta("straps") as Node).get_index())
	s.length = cut + (UP_AWAY if ground != "" else AWAY)
	var engines := []
	for e in ship.get_children():
		if "engine" in String(e.name):
			engines.append(e)
	var others: Array = st.get("also", [])
	var others_burn := []
	for o in others:
		for e in (o as Node).get_children():
			if "engine" in String(e.name):
				others_burn.append(e)
	# Boots: each man's last strides across the deck, his coming aboard (a
	# leap lands with both boots' weight, a step up is two treads), and a
	# step or two in her bay.
	for m in b.runners:
		var run: Dictionary = RUNS[m.held]
		var stride := 0.5 * float(run.cycle) * float(run.v) / float(run.pace)
		var t_a := float(m.legs[1].t0)
		for k in 7:
			var at := t_a - 0.1 - stride * float(k)
			if at > float(m.t_in) + 0.3:
				s.sounds.append([at, tread, 0.0 - 0.8 * float(k)])
		if String(m.held) == "port":
			s.sounds.append([float(m.t_land), "boots_land", -3.0])
		else:
			s.sounds.append([float(m.t_up) - 0.12, "step_deck", 3.0])
			s.sounds.append([float(m.t_land), "step_deck", 4.0])
		for k in 2:
			s.sounds.append([float(m.t_land) + 0.42 + 0.4 * float(k), "step_deck", -1.0 - 2.0 * float(k)])
	if not b.boss.is_empty():
		# (their leader's: the strides of his run as the recording treads
		# them, the boot he leaps from, his landing, and his step round)
		var m: Dictionary = b.boss
		var trod: Dictionary = CineMoves.note(String(m.legs[1].clip), "stands", {})
		for side in trod:
			for span in trod[side]:
				if float(span[0]) > 0.0:
					s.sounds.append([t_go + float(span[0]), tread, 1.0])
		var way: Dictionary = WAYS_IN[m.way]
		s.sounds.append([float(m.t_a) + (float(way.down) - float(way.from)) / float(m.legs[2].rate), "step_deck", 2.0])
		s.sounds.append([float(m.t_land), "boots_land", -2.0])
		s.sounds.append([float(m.t_land) + 0.5, "step_deck", -2.0])
	# She starts up as he runs for her (with nobody to wait for, as she lifts).
	var spool := [t_go + float(SPOOL[0]), t_go + float(SPOOL[1])] if not party.is_empty() else [cut + 0.1, cut + 1.3]
	s.sounds.append([float(spool[0]) + 0.05, "laat_start", 0.0])
	s.beds = [[0.0, -1.0, "room_hangar", -3.0, 0.8]]
	if ground != "":
		var land: LivePlace = st.land
		s.beds = [[0.0, -1.0, land.sound, land.sound_db + 5.0, 0.8]] if land.sound != "" else []
	s.sounds.append([cut + GO - 0.3, "laat_pass", -4.0])
	# Out past the mouth she comes into the sun: on her and on nothing else (the
	# room is lit by its own lamps). She was a black shape on black there.
	var sunlit := ground == "" and String(opts.get("outside", "space")) != "canyon"
	if sunlit:
		s.sun.light_color = Color(1.0, 0.97, 0.92)
		s.sun.rotation_degrees = Vector3(-3.0, -44.0, 0.0)     # (low: her stern leans in under her)
		s.sun.light_cull_mask = SUN_LAYER
		for m in ship.find_children("*", "VisualInstance3D", true, false):
			(m as VisualInstance3D).layers |= SUN_LAYER
	# We go back to where we watch her leave from as he goes in.
	var back := [t_go + float(PULL_BACK[0]), cut + GO + float(PULL_BACK[1])] if not party.is_empty() else [cut - 0.5, cut + 0.5]
	s.step(func(t: float, _dt: float):
		b.t = t
		var tb := t - cut
		for e in engines:
			(e as Node3D).visible = t > float(spool[0])
			for part in (e as Node).get_children():
				var mat := (part as MeshInstance3D).material_override as ShaderMaterial
				if mat:
					mat.set_shader_parameter("power", 0.75 * TrooperRig.ease(t, float(spool[0]), float(spool[1])) + 0.25 * TrooperRig.ease(tb, GO, GO + 1.0))
		var go := maxf(tb - GO, 0.0)
		var wide := TrooperRig.ease(t, float(OPEN_T[0]), float(OPEN_T[1]))
		var away := TrooperRig.ease(t, float(back[0]), float(back[1]))
		var eye := PARK + OPEN.lerp(WATCH, wide)
		var aim := PARK + OPEN_AT.lerp(WATCH_AT, wide)
		if ground != "":
			# ---- she lifts out of her own dust, puts her nose down and
			# climbs away over the land
			(st.land as LivePlace).tick(_dt)
			ship.transform = _lift_off(tb, 0.0)
			_skids_up(ship, tb)
			for w: CPUParticles3D in st.wash:
				w.emitting = t > float(spool[0]) + 0.5 and ship.position.y - PARK.y < WASH_UNTIL
			for i in others.size():
				(others[i] as Node3D).transform = _lift_off(tb - ALSO_LATE * float(i + 1), float(i + 1)).translated(Vector3(-ALSO_ROW.x, 0.0, ALSO_ROW.y) * float(i + 1))
				_skids_up(others[i], tb - ALSO_LATE * float(i + 1))
			for e in others_burn:
				(e as Node3D).visible = t > float(spool[0])
			s.shake = 0.12 * TrooperRig.ease(t, float(spool[0]) + 0.2, float(spool[1])) * (1.0 - TrooperRig.ease(go, 0.8, 2.6))
			var gone := ship.position - PARK
			var out_g := PARK + Vector3(0.0, 0.6, 0.0) + gone * UP_FOLLOW
			var stood := Vector3(PARK.x, 0.0, PARK.z)
			if t < UP_WIDE_T:
				s.cam.fov = UP_WIDE_FOV
				s.look(stood + (UP_WIDE[0] as Vector3).lerp(UP_WIDE[1], t / UP_WIDE_T), stood + UP_WIDE_AT)
				return
			s.cam.fov = lerpf(lerpf(OPEN_FOV, WATCH_FOV, wide), LEAVE_FOV, away)
			s.look(eye.lerp(stood + UP_LEAVE + Vector3(-0.4, 0.1, -0.3) * TrooperRig.ease(tb, 0.0, UP_AWAY), away), aim.lerp(out_g, away))
			return
		# ---- she lifts off her blocks, and goes out through the mouth
		var up := TrooperRig.ease(tb, 0.8, GO + 0.5)
		var run := 4.2 * go * go * TrooperRig.ease(go, 0.0, 0.8)
		var hover := up * (1.0 - TrooperRig.ease(go, 0.2, 1.2))
		ship.position = PARK + Vector3(-PARK.x * TrooperRig.ease(go, 0.0, 1.7) + 0.05 * sin(tb * 1.9) * hover,
			RISE * up + 0.04 * sin(tb * 2.6 + 1.0) * hover + 0.55 * maxf(go - 1.8, 0.0) * maxf(go - 1.8, 0.0), -run)
		ship.rotation = Vector3(deg_to_rad(-5.0 * TrooperRig.ease(go, 0.0, 0.8) * (1.0 - 0.6 * TrooperRig.ease(go, 1.4, 3.0)) + 0.7 * sin(tb * 2.2) * hover),
			0.0, deg_to_rad(1.1 * sin(tb * 1.7 + 0.5) * hover))
		if sunlit:
			var lit := smoothstep(ShipDecks.HG_FRONT + 7.0, ShipDecks.HG_FRONT - 5.0, ship.position.z)
			s.sun.visible = lit > 0.0
			s.sun.light_energy = 1.8 * lit
		s.shake = 0.1 * TrooperRig.ease(t, float(spool[0]) + 0.2, float(spool[1])) * (1.0 - TrooperRig.ease(go, 0.6, 2.2))
		# ---- we open on their leader, swing to her door as his arm goes out
		# at it, and go back to her quarter as he gets in himself
		var out := (ship.position + Vector3(0.0, 0.6, 0.0)).lerp(Vector3(0.0, 3.3, ShipDecks.HG_FRONT), TrooperRig.ease(go, 0.5, 2.6))
		s.cam.fov = lerpf(lerpf(OPEN_FOV, WATCH_FOV, wide), LEAVE_FOV, away)
		s.look(eye.lerp(LEAVE + Vector3(-0.5, 0.1, -0.4) * TrooperRig.ease(tb, 0.0, AWAY), away), aim.lerp(out, away)))
	# (opts.helmet, out of doors: it begins with their leader putting his
	# helmet on where he stands by her door, seen through his eyes. Then we
	# see her whole, and the men come.)
	if opts.get("helmet", false) and ground != "" and not b.boss.is_empty():
		CineHelmet.cut_in(s, party[0], 0.0, b.boss.rig, func(on: bool): b.unseen = on)
	return s
