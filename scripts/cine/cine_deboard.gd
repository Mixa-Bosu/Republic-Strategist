class_name CineDeboard
extends RefCounted
## New men come aboard. The attack shuttle flies in at the hangar's mouth nose
## first and sets down; her hatch comes down, and they walk off her in file,
## fall in on the deck before her and bring their carbines up.
## opts: men (the troopers who came, as the roster has them: at most MOST are
## seen), count (no men given: so many plain ones), planet (the world she
## comes up from, seen outside the mouth).

const PAD := Vector3(0.0, 0.0, -13.0)     ## where she stands (the hangar's space), her nose up the bay
const MOST := 8                ## men we see come off her
const FAR := 62.0              ## metres out she is when we first see her
const FLIES := 3.9             ## seconds from there to over her place
const LOW := 1.3               ## how high she comes in at the mouth: her folded wings clear its lintel
const T_DOWN := 4.7            ## her feet are on the deck
const T_RAMP := 5.2            ## the cut to the deck before her nose
const T_OPEN := 5.5            ## her hatch begins to come down
const HATCH := 1.6             ## ... and takes this long
const GOES := 0.5              ## the first man sets off this long before it is down: it is, as he gets to it
## The world outside the mouth: where its middle is, and how big it is.
const WORLD_AT := Vector3(-200.0, -513.0, -1410.0)
const WORLD_R := 750.0
const WORLD_DAY := Vector3(0.45, 0.5, 0.74)
## How bright the sun is on her out there, and how far out from her place
## (metres) our own hull has shaded her, and has not yet.
const SUNLIT := 1.3
const SHADE := [20.0, 44.0]

## The walk they come down at, the carbine in both hands: how long a step of
## theirs is (metres: the clip's own are 0.56, they step out), its boots'
## times, and the moment of it a man's walk ends on (his left boot has just
## come down before him: the one that is ahead as he stands).
const WALK := "shuttle/walk_rifle"
const STEP := 0.64
const TREADS := {"len": 1.20, "l": [0.58, 1.17], "r": [1.18, 1.76]}
const LAST_STEP := 0.62
const STAND := "rifle_idle"    ## how they stand, in her bay and on the deck
## The part of it in which his head is still: the second of it where that
## begins, and how many seconds of it there are (it goes on over the clip's end).
const QUIET := [6.5, 4.5]
const STILL := [0.15, 0.8, 0.45, 1.0, 0.3, 0.65, 0.05, 0.9]
## He stops on his own feet: the walk leaves him at this pace (m/s) with that
## boot down, he comes to rest over it in this long, and his body goes over
## into the way he stands in about this long. From there his boots are
## CrewBody's, as any man's who stops aboard.
const COMES_V := 0.65
const COMES := 0.5
const SETTLES := 0.45
const HANDS_OVER := 0.07
## They wait in file in her bay (her space: z of the first man), a little to
## either side of her middle, and come down her ramp the same way. Up to
## FEW of them stand a pace apart; more close up, further out to the sides:
## [metres from man to man, how far off her middle, seconds from one setting
## off to the next].
const FILE_Z := -8.5
const FEW := 4
const FILES := [[0.82, 0.2, 0.7], [0.6, 0.3, 0.52]]
const FOOT_Z := -12.7          ## where her ramp has set them on the deck
## The rank they fall in on: how far before her it is, and from man to man.
const RANK_Z := -15.6
const SPACE := 0.92
const OFF := [0.03, -0.04, 0.0, 0.05, -0.02, 0.04, -0.05, 0.01]     ## no rank is dressed to the centimetre: each man's place, metres off the line
const ASKEW := [1.5, -2.0, 0.5, -1.0, 2.0, -0.5, 1.0, -1.5]         ## ... and degrees off square
## A man sets off after the one before him, give or take this; each at his
## own pace (m/s).
const GAPS := [0.0, 0.05, -0.04, 0.06, -0.05, 0.03, 0.0, 0.04]
const PACES := [1.21, 1.19, 1.23, 1.18, 1.2, 1.17, 1.19, 1.16]
## Where each man's eyes go on his way: [seconds after he sets off, how long,
## degrees round, degrees down]. A hangar is new to all of them.
const LOOKS := [
	[[2.9, 1.3, -34.0, -5.0]],
	[[1.7, 1.0, 6.0, -15.0], [4.0, 1.1, 30.0, -3.0]],
	[[3.3, 1.5, 38.0, -4.0]],
	[],
	[[2.2, 0.9, -24.0, -11.0], [4.4, 1.0, 22.0, 0.0]],
	[[3.6, 1.2, -30.0, -2.0]],
	[[1.6, 1.1, 16.0, -13.0]],
	[[3.0, 1.4, 33.0, -5.0]],
]
const LOOK_T := [0.5, 0.65]    ## how long his head takes to get there, and to come back
const ON_RAMP := 7.0           ## degrees his eyes are down on her ramp: he watches his footing
## Once the last of them stands, their carbines come up: the first this long
## after, each man of the rank this much after his neighbour, give or take.
const BRACE_AFTER := 0.55
const BRACE_EVERY := 0.14
const BRACE_OFF := [0.0, 0.06, -0.03, 0.08, 0.02, -0.04, 0.05, 0.0]
const HELD := 2.0              ## we watch them stand so this long


## The scene's clock and its men (CineShuttle's, for what that has for them).
class Arrival extends CineShuttle.Scene:
	func _process(_delta: float) -> void:
		var dt := t - _was if _was >= 0.0 else 0.0
		_was = t
		CineDeboard._frame(self, dt)
		CineShuttle._under_frame(self)


static func E(t: float, a: float, b: float) -> float:
	return TrooperRig.ease(t, a, b)


## So many men nobody has named: what the tests and the list of scenes show.
static func _plain(n: int) -> Array:
	var out := []
	for i in n:
		out.append({"name": "CT-%d" % (6100 + 37 * i), "rank": "private", "role": "", "cls": "infantry", "reg": "unassigned", "unassigned": true, "uid": 7300 + i})
	return out


## Who does what when (her space as she stands). Returns the cuts.
static func _plan(sc: Arrival, men: Array) -> Dictionary:
	var n := mini(men.size(), MOST)
	var half := float(TREADS.len) * 0.5
	var file: Array = FILES[0 if n <= FEW else 1]
	var t_go := T_OPEN + HATCH - GOES
	var all_in := t_go
	for k in n:
		var m := CineShuttle._actor(men[k], sc.pad)
		# The first two off take the ends of the rank, the next two stand
		# inside them, and so on: nobody has to walk round anybody.
		var side := 1.0 if k % 2 == 0 else -1.0
		var j := (n - 1 - k / 2) if k % 2 == 0 else (k - 1) / 2
		var slot := Vector2((float(j) - float(n - 1) * 0.5) * SPACE, RANK_Z + float(OFF[k % OFF.size()]))
		var yaw := PI + deg_to_rad(float(ASKEW[k % ASKEW.size()]))
		var p0 := Vector2(float(file[1]) * side * 0.8, FILE_Z + float(file[0]) * float(k))
		var p3 := Vector2(float(file[1]) * side, FOOT_Z)
		var reach := p3.distance_to(slot)
		# (the walk ends short of his place by what he still comes on as he stops)
		var way := Vector2(sin(yaw), cos(yaw))
		var short := 0.5 * COMES_V * COMES
		var ends := slot - way * short
		var pts := [p0, p0.lerp(p3, 0.33), p0.lerp(p3, 0.67), p3,
			p3 + Vector2(0.0, -0.4 * reach), ends - way * 0.35 * reach, ends]
		var seen := T_RAMP - 0.1
		var waits := {"kind": "stand", "clip": STAND, "t0": 0.0, "at": CineShuttle._at(p0.x, p0.y, PI, AttackShuttle.FLOOR), "blend": 0.0}
		waits.merge(_quiet(seen, t_go - seen, float(STILL[k % STILL.size()])))
		var walk := {"kind": "path", "clip": WALK, "t0": t_go, "v0": 0.25, "v1": COMES_V, "peak": float(PACES[k % PACES.size()]), "rise": 0.6, "slow": 0.45,
			"y": 0.0, "pts": pts, "treads": TREADS, "slope": Callable(CineShuttle, "rise"), "blend": CineShuttle.BLEND_T}
		CineHangar._measure(walk)
		# (whole steps: he sets off as a boot is about to leave the deck)
		var steps := maxi(roundi(float(walk.len) / STEP), 2)
		walk["steps"] = steps
		walk["per"] = float(steps) * half / float(walk.len)
		walk["c1"] = float(TREADS.len) * 20.0 + LAST_STEP
		walk["t1"] = t_go + CineHangar._takes(walk)
		# (he stands the way the walk brought him in: no turn as he stops)
		var faces := float(CineHangar._along(walk, float(walk.len))[1])
		var stands := {"kind": "stand", "clip": STAND, "t0": float(walk.t1), "at": CineShuttle._at(slot.x, slot.y, faces), "blend": SETTLES,
			"comes": [short, Vector3(way.x, 0.0, way.y), COMES]}
		m.legs = [waits, walk, stands]
		m["k"] = k
		m["j"] = j
		m["from"] = t_go
		m["halt"] = float(walk.t1)
		m["feet_to"] = float(walk.t1)
		m["looks"] = LOOKS[k % LOOKS.size()]
		m["braced"] = false
		sc.men.append(m)
		all_in = maxf(all_in, float(walk.t1))
		t_go += float(file[2]) + float(GAPS[(k + 1) % GAPS.size()])
	var last := all_in
	for m in sc.men:
		m["brace"] = all_in + BRACE_AFTER + BRACE_EVERY * float(m.j) + float(BRACE_OFF[int(m.k) % BRACE_OFF.size()])
		last = maxf(last, float(m.brace))
	var end := last + GunBrace.UP + HELD
	for m in sc.men:
		(m.legs[2] as Dictionary).merge(_quiet(float(m.halt), end - float(m.halt), float(STILL[(int(m.k) + 3) % STILL.size()])))
	return {"ramp": T_RAMP, "open": T_OPEN, "rank": all_in - 1.4, "braces": all_in + BRACE_AFTER, "end": end}


## The standing clip has him look away to one side once in each round of it. A
## man in file, or in the rank, stands through the rest of it (QUIET), slowed
## if he stands for longer than that lasts: the stretch's `rate` and `phase`
## for one who stands from `from` for `secs`. where (0-1): how far into the
## quiet part he begins when there is more of it than he needs, so that no two
## of them sway together.
static func _quiet(from: float, secs: float, where: float) -> Dictionary:
	var rate := minf(1.0, float(QUIET[1]) / maxf(secs, 0.1))
	var begins := float(QUIET[0]) + where * (float(QUIET[1]) - secs * rate)
	return {"rate": rate, "phase": begins - from * rate}


## When a man on a path has `gone` metres of it behind him (seconds of the scene).
static func _when(leg: Dictionary, gone: float) -> float:
	var a := 0.0
	var b := float(leg.t1) - float(leg.t0)
	for i in 18:
		var mid := (a + b) * 0.5
		if float(CineHangar._gone(leg, mid)[0]) < gone:
			a = mid
		else:
			b = mid
	return float(leg.t0) + b


## The men, each frame: where they are, where they look, their carbines.
static func _frame(sc: Arrival, dt: float) -> void:
	var t := sc.t
	for m in sc.men:
		var rig: TrooperRig = m.rig
		# (until she is down they are in her, and she is not where they stand)
		rig.visible = t >= T_RAMP - 0.1
		if not rig.visible:
			continue
		# (his boots are CrewBody's a moment before he stops: it finds them
		# where they are held, and keeps the one that is down there)
		if not m.has("body") and t >= float(m.halt) - HANDS_OVER:
			m["body"] = ParadeMoves.on_rig(rig).body
		var leg := CineShuttle._step(sc, m, dt)
		CineMoves.carry(rig, "")
		var a := t - float(m.from)
		var round := 2.5 * CineLaat._drift(t * 0.31, 2.0 + 1.3 * float(m.k))
		var down := 1.5 * CineLaat._drift(t * 0.27, 7.0 + 1.9 * float(m.k))
		if String(leg.kind) == "path":
			var z: float = (m.at as Vector2).y
			down += ON_RAMP * smoothstep(-8.4, -9.4, z) * (1.0 - smoothstep(-11.6, -13.0, z))
		for g in m.looks:
			var k := E(a, float(g[0]), float(g[0]) + float(LOOK_T[0])) * (1.0 - E(a, float(g[0]) + float(g[1]), float(g[0]) + float(g[1]) + float(LOOK_T[1])))
			round += float(g[2]) * k
			down += float(g[3]) * k
		# (eyes front as he comes to his place, and from there on)
		var front := 1.0 - E(t, float(m.halt) - 1.2, float(m.halt) - 0.4)
		CineShuttle._prowls(rig, round * front, down * front, 0.25, 0.0)
		if not bool(m.braced) and t >= float(m.brace):
			m["braced"] = true
			ParadeMoves.on_rig(rig).brace(60.0)


static func make(opts := {}) -> CineShot:
	var s := CineShot.new()
	s.holds = false
	var o := opts.duplicate()
	o["rack_full"] = true
	var men: Array = o.get("men", [])
	if men.is_empty():
		men = _plain(int(o.get("count", 4)))
	var st := CineShuttle.stage(s, "space", o)
	var root: Node3D = st.root
	var ship: Node3D = st.ship
	var lights: Dictionary = st.lights
	var engines: Array = st.engines
	var world := String(o.get("planet", "kamino"))
	CineShots._planet(s, {"planet": world}, WORLD_AT, WORLD_R, WORLD_DAY)
	# An ordinary watch: the roof lamps as they always are, nothing red.
	for b in st.beacons:
		(b[0] as Node3D).visible = false
	for key in ["far", "fore", "aft", "mouth", "rack"]:
		for l in lights[key]:
			(l as Light3D).visible = true
			(l as Light3D).light_energy = float((l as Light3D).get_meta("full")) * (1.0 if key in ["mouth", "rack"] else 0.8)
	for key in ["red", "glow"]:
		for l in lights[key]:
			(l as Node3D).visible = false
	# ---- where she stands, and the men on it
	var down := Transform3D(Basis(Vector3.UP, PI), PAD)
	var pad := Node3D.new()
	pad.name = "pad"
	pad.transform = down
	root.add_child(pad)
	(st.under as Node3D).transform = down
	var sc := Arrival.new()
	sc.ship = ship
	sc.pad = pad
	pad.add_child(sc)
	var cut := _plan(sc, men)
	sc.cut = cut
	CineShuttle._under(sc, root)
	s.length = float(cut.end)
	s.set_meta("cuts", cut)
	# Out beyond the mouth she is in the sun the world's day side is in: on
	# her and on nothing else (the room is lit by its own lamps).
	s.sun.visible = true
	s.sun.shadow_enabled = false
	s.sun.light_color = Color(0.93, 0.96, 1.0)
	s.sun.basis = Basis.looking_at(-WORLD_DAY.normalized(), Vector3.UP)
	s.sun.light_cull_mask = CineHangar.SUN_LAYER
	for v in ship.find_children("*", "VisualInstance3D", true, false):
		(v as VisualInstance3D).layers |= CineHangar.SUN_LAYER
	# ---- her landing lights, and what falls out of her hatch onto the deck
	var beams := []
	for side: float in [-1.0, 1.0]:
		var beam := SpotLight3D.new()
		beam.position = Vector3(1.9 * side, 1.5, -8.6)
		beam.rotation_degrees = Vector3(-8.0, -5.0 * side, 0.0)
		beam.spot_range = 34.0
		beam.spot_angle = 22.0
		beam.spot_attenuation = 1.1
		beam.light_color = Color(0.85, 0.93, 1.0)
		ship.add_child(beam)
		var lens := CineKit.glow(0.7, Color(0.85, 0.93, 1.0), 1.4, 1.0)
		lens.position = beam.position + Vector3(0, 0, -0.12)
		ship.add_child(lens)
		beams.append([beam, lens])
	var spill := SpotLight3D.new()
	spill.position = Vector3(0.0, 2.75, -6.6)
	spill.rotation_degrees = Vector3(-16.0, 0.0, 0.0)
	spill.spot_range = 20.0
	spill.spot_angle = 34.0
	spill.light_color = Color(1.0, 0.92, 0.8)
	spill.light_energy = 0.0
	ship.add_child(spill)
	# ---- her pilot
	var cab := ShuttleCockpit.on(ship)
	var flier := TrooperRig.create(CineShuttle.CLONE, Color.WHITE, TrooperRig.look_for({"role": "Pilot", "rank": "private", "reg": "77", "name": "CT-7712", "uid": 912}), false)
	var crew := {"seat": null}
	# ---- what is heard
	s.sounds = [[0.0, "shuttle_land", 0.0], [T_DOWN - 0.05, "ramp_thud", 3.0],
		[T_OPEN - 0.25, "ramp_move", 0.0], [T_OPEN + HATCH - 0.05, "ramp_thud", 0.0]]
	s.beds = [[0.0, -1.0, "room_hangar", -5.0, 0.8]]
	var half := float(TREADS.len) * 0.5
	for m in sc.men:
		var walk: Dictionary = m.legs[1]
		# (a boot comes down every half of the walk's round, the last of them
		# as it ends: on her ramp it rings)
		for i in int(walk.steps):
			var gone := float(walk.len) - (float(i) * half + LAST_STEP - float(TREADS.l[0])) / float(walk.per)
			if gone < 0.0:
				break
			var at: Vector2 = CineHangar._along(walk, gone)[0]
			s.sounds.append([_when(walk, gone), "step_deck", (-3.0 if at.y > FOOT_Z else -9.0) - 1.5 * float(i % 3)])
		s.sounds.append([float(m.halt) + 0.1, "armour_move", -6.0])
		s.sounds.append([float(m.brace) + 0.45, "armour_move", -3.0])
	s.cam.near = 0.05
	s.step(func(t: float, _dt: float):
		sc.t = t
		if crew.seat == null:
			crew.seat = cab.seat(flier)
		var seat: PilotSeat = crew.seat
		# ---- her: wings up before the mouth, in under its lintel low over
		# the deck, a moment hanging over her place, and down.
		var far := FAR * pow(1.0 - clampf(t / FLIES, 0.0, 1.0), 2.2)
		var high := LOW + 1.8 * (1.0 - E(t, 0.0, 1.2)) - LOW * E(t, FLIES - 1.0, T_DOWN)
		var jolt := CineLaat._ring(t - T_DOWN, 0.7, 0.28) if t > T_DOWN else 0.0
		var hang := E(t, FLIES - 1.6, FLIES - 0.5) * (1.0 - E(t, T_DOWN - 0.4, T_DOWN))
		ship.transform = Transform3D(Basis(Vector3.UP, PI) * Basis(Vector3.RIGHT, deg_to_rad(-2.5 * (1.0 - E(t, 0.6, FLIES - 0.8)) + 1.6 * hang - 0.7 * jolt)) * Basis(Vector3.BACK, deg_to_rad(1.2 * hang * sin(t * 1.7))),
			PAD + Vector3(0.1 * hang * sin(t * 1.3), high - 0.035 * jolt, -far))
		s.sun.light_energy = SUNLIT * smoothstep(SHADE[0], SHADE[1], far)
		AttackShuttle.wings(ship, 0.35 + 0.65 * E(t, 0.0, 1.0))
		AttackShuttle.legs(ship, E(t, 1.7, 3.5))
		ShipDecks.shade_of(st.under, E(t, FLIES - 1.6, T_DOWN))
		var power := 1.15 - 0.55 * E(t, 1.2, 3.6) - 0.48 * E(t, T_DOWN, T_DOWN + 1.6)
		CineShuttle._engines(engines, power)
		var open := E(t, T_OPEN, T_OPEN + HATCH)
		AttackShuttle.hatch(ship, open)
		spill.light_energy = 5.0 * open
		for l in lights.bay:
			(l as Light3D).visible = t >= T_RAMP
			(l as Light3D).light_energy = float((l as Light3D).get_meta("full"))
		for b in beams:
			(b[0] as SpotLight3D).light_energy = 2.0 * (1.0 - 0.6 * E(t, T_DOWN + 0.6, T_DOWN + 1.8))
		# ---- her pilot: his eyes on the deck coming up, his hands off as she stands
		cab.power(1.0)
		var flies := 1.0 - E(t, T_DOWN + 0.2, T_DOWN + 0.7)
		cab.to_throttle(clampf(flies, 0.0, 1.0))
		cab.throttle(clampf(power - 0.3, 0.0, 1.0))
		cab.stick(0.1 * CineLaat._drift(t * 0.9, 3.0) * flies, 0.3 * flies)
		seat.sway = Vector2(0.9 * CineLaat._drift(t * 0.45, 1.0), 0.9 * CineLaat._drift(t * 0.4, 2.0) + seat.sway.y)
		flier.head_nod = 1.2 * CineLaat._drift(t * 0.4, 2.0) + 6.0 * E(t, 2.2, 3.8) * flies
		flier.head_turn = 1.5 * CineLaat._drift(t * 0.45, 1.0)
		# ---- the cut we are on
		var X := ship.global_transform
		var D := pad.global_transform
		s.shake = 0.0
		if t < T_RAMP:
			# Low on the deck, up the bay from her place: the mouth, the
			# world outside it, and her coming in through it and down.
			var u := t / T_RAMP
			s.cam.fov = lerpf(50.0, 54.0, u)
			s.shake = 0.2 * E(t, 1.3, 2.8) * (1.0 - E(t, T_DOWN, T_DOWN + 0.6)) + 0.4 * CineLaat._took(t - T_DOWN, 0.1, 0.5)
			var aim := (D * Vector3(0.0, 5.0, 21.0)).lerp(X * Vector3(0.0, 3.0, -4.0), E(t, 0.1, 2.3))
			s.look(D * Vector3(9.0, 1.25, -20.5).lerp(Vector3(8.6, 1.3, -20.0), u), aim, 1.5 * (1.0 - u))
		elif t < float(cut.rank):
			# Out on the deck before her nose, to one side: her hatch comes
			# down with the light behind it, and they come down it and out
			# to their places as we give ground.
			var back := E(t, T_OPEN + HATCH + 0.6, float(cut.rank))
			s.cam.fov = lerpf(42.0, 44.0, back)
			s.look(D * Vector3(5.2, 1.4, -17.2).lerp(Vector3(6.4, 1.25, -19.6), back), D * Vector3(0.2, 1.6, -11.4).lerp(Vector3(0.3, 1.25, -14.6), back))
		else:
			# Where you stand before them: the rank, their carbines coming
			# up one after another, and behind them all she stands with her
			# hatch down.
			var u := (t - float(cut.rank)) / (float(cut.end) - float(cut.rank))
			s.cam.fov = lerpf(40.0, 38.5, u)
			s.look(D * Vector3(-1.9, 1.5, -21.3).lerp(Vector3(-1.6, 1.5, -20.7), u), D * Vector3(-0.35, 1.3, -15.6)))
	return s
