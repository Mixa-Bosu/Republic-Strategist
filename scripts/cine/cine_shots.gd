class_name CineShots
extends RefCounted
## The cutscene shots. Each one builds a CineShot: a small 3D scene and the
## steps that move it. Story scripts play them with [cine name], space battles
## open with a few of them in a row (see Cinematic), and they all take the real
## ships of the moment as options.
##
##   arrival    ships drop out of hyperspace and pull up in front of the camera
##   engines    close behind a capital ship's engines as she heads for the fight
##   flyby      a ship comes past the camera and on towards the planet
##   approach   behind a ship as she runs in on a world
##   ambush     a ship drops out of hyperspace into waiting guns
##   hail       one of our own hangs close ahead, and then her guns open up on us
##   wreck      a capital ship breaks up astern as a small ship runs clear
##   orbit      the fleet at rest over a world that is theirs
##   descent    a ship comes down through the cloud tops
##   drop       the gunship ride down through the clouds (CineLaat)
##
## Every space shot takes: sky (assets/sky name), planet (a world like "naboo",
## a kind like "ocean", or "none"), foes (kinds of the other side's ships).

const JUMP := 0.42   ## seconds a ship takes to drop out of hyperspace
const JUMP_BOOM := 0.6   ## seconds into hyper_in until she slams to a stop
const STORY_SKY := "goldcloud"   ## behind a shot that names no sky: the one over Anaxes, where the story begins


static func names() -> Array:
	return ["arrival", "engines", "flyby", "approach", "ambush", "hail", "wreck", "orbit", "descent", "drop", "embark", "ground_embark", "helmet_on", "helmet_off", "adrift", "breach", "shuttle_embark", "shuttle_transit", "shuttle_land", "shuttle_deboard", "renn_over", "renn_chase", "renn_board", "brief"]


static func make(shot_name: String, opts := {}) -> CineShot:
	match shot_name:
		"arrival":
			return arrival(opts)
		"engines":
			return engines(opts)
		"flyby":
			return flyby(opts)
		"approach":
			return approach(opts)
		"ambush":
			return ambush(opts)
		"hail":
			return hail(opts)
		"wreck":
			return wreck(opts)
		"orbit":
			return orbit(opts)
		"descent":
			return descent(opts)
		"drop":
			return CineLaat.drop(opts)
		"embark":
			return CineHangar.embark(opts)
		"ground_embark":
			# (the same loading scene with the gunship stood on the ground:
			# outside is the ground here, "canyon" or a world)
			var on_ground := opts.duplicate()
			on_ground["ground"] = String(opts.get("outside", "canyon"))
			return CineHangar.embark(on_ground)
		"adrift":
			return CineBreach.adrift(opts)
		"breach":
			return CineBreach.breach(opts)
		"helmet_on":
			return CineHelmet.on(opts)
		"helmet_off":
			return CineHelmet.off(opts)
		"shuttle_embark":
			return CineShuttle.embark(opts)
		"shuttle_transit":
			return CineShuttle.transit(opts)
		"shuttle_land":
			return CineShuttle.land(opts)
		"shuttle_deboard":
			return CineDeboard.make(opts)
		"renn_over":
			return CineRenn.over(opts)
		"renn_chase":
			return CineRenn.chase(opts)
		"renn_board":
			return CineRenn.board(opts)
		"renn_onward":
			return CineRenn.onward(opts)
		"brief":
			return CineBrief.make(opts)
	push_warning("Unknown cutscene shot: " + shot_name)
	return null


## What every space shot starts from: the sky, a sun, and the world below.
## opts: sky (a SpaceSkies name), sky_energy, sky_turn, planet (a world,
## "naboo", or a kind such as "green" or "ocean", see PlanetGlobe; "none" for
## deep space).
static func _space(opts: Dictionary, sun_deg := Vector3(-24, 150, 0)) -> CineShot:
	var s := CineShot.new()
	s.sun.rotation_degrees = sun_deg
	CineKit.space_sky(s.env, String(opts.get("sky", STORY_SKY)), float(opts.get("sky_energy", 0.85)), float(opts.get("sky_turn", 0.0)))
	return s


static func _planet(s: CineShot, opts: Dictionary, at: Vector3, radius: float, day := Vector3.ZERO) -> Node3D:
	var kind := String(opts.get("planet", "green"))
	if kind == "" or kind == "none":
		return null
	var p := PlanetGlobe.make(kind, radius, -at, day if day != Vector3.ZERO else s.sun.transform.basis.z, 6)
	p.position = at
	s.add_child(p)
	s.step(func(_t: float, dt: float): p.drift(dt * 4.0))
	return p


## A ship drops out of hyperspace: a streak from far astern that slams to a
## stop at `mark` at `at` seconds, with a flash, and then cruises on at
## `speed`. The ship faces `yaw` (0 = flying along -Z).
static func _jump(s: CineShot, ship: Node3D, mark: Vector3, yaw: float, at: float, speed: float) -> void:
	var length := float(ship.get_meta("length"))
	var turn := Basis(Vector3.UP, yaw)
	var fwd := turn * Vector3.FORWARD
	var flash := CineKit.glow(length * 2.2, Color(0.72, 0.86, 1.0), 0.0)
	s.add_child(flash)
	var streak := CineKit.glow(length * 0.5, Color(0.8, 0.9, 1.0), 0.0)
	s.add_child(streak)
	# Her running lights come on once she is through, bow first.
	var lamps := ship.get_node_or_null("lamps") as CineKit.Lamps
	if lamps != null:
		lamps.on_at = at + 0.55
	s.step(func(t: float, _dt: float):
		var u := (t - (at - JUMP)) / JUMP
		ship.visible = u > 0.0
		var pos := mark
		var stretch := 1.0
		if u < 1.0:
			var left := pow(1.0 - clampf(u, 0.0, 1.0), 3.0)
			pos = mark - fwd * left * length * 60.0
			stretch = 1.0 + left * 40.0
		else:
			# She overshoots a touch and settles, then runs on.
			var after := t - at
			pos = mark + fwd * (speed * after + length * 0.05 * (1.0 - exp(-after * 3.0)))
		ship.transform = Transform3D(turn.scaled_local(Vector3(1, 1, stretch)), pos)
		CineKit.throttle(ship, 1.0 + 2.5 * CineKit.bump(t, at - JUMP, at - 0.05, at, at + 0.9))
		# (on the far side of her as the camera sees it: through the middle of her it wipes out half of her)
		flash.position = mark + (mark - s.cam.position).normalized() * length * 0.75
		CineKit.set_power(flash, CineKit.bump(t, at - 0.16, at - 0.02, at, at + 0.38) * 1.6)
		# A pinprick of light where she is about to be.
		streak.position = mark - fwd * length * 0.3
		CineKit.set_power(streak, CineKit.bump(t, at - JUMP - 0.35, at - JUMP, at - JUMP + 0.05, at - 0.1) * 1.2))


## Where small ships and fighter wings sit round the lead of an arriving
## fleet, in lead-ship lengths (starboard and above her deck, in view).
const ESCORT_SLOTS := [Vector3(0.42, 0.06, 0.52), Vector3(0.58, 0.15, 0.22), Vector3(0.3, 0.2, 0.86),
	Vector3(0.74, 0.03, 0.7), Vector3(0.2, 0.24, 0.45), Vector3(0.66, 0.22, 1.0)]
const MAX_FLEET := 16   ## ships one shot will draw

## Ships drop out of hyperspace and pull up in front of the camera, the
## biggest one first, with the world they came for below them.
## opts: ships (kinds, lead first: the whole fleet), planet, sky.
static func arrival(opts := {}) -> CineShot:
	# (the sun off her port quarter, not behind the camera: with a side in the
	# dark she has a shape, and her tower stands out from her deck)
	var o := opts.duplicate()
	if not o.has("sky"):
		o["sky_turn"] = 165.0      # (this camera looks straight at the brightest cloud of STORY_SKY)
	var s := _space(o, Vector3(-27, 288, 0))
	s.length = 7.0
	var kinds: Array = opts.get("ships", ["venator"])
	var lead := CineKit.ship(String(kinds[0]))
	var L := float(lead.get_meta("length"))
	s.add_child(lead)
	var at := 1.3
	_jump(s, lead, Vector3.ZERO, 0.0, at, L * 0.07)
	# The rest of the fleet, all of it. Small ships and fighter wings close in
	# round the lead; the other big ships run back off her starboard quarter in a
	# staggered line, each further off than the last, so the whole fleet is in the
	# frame from off her port bow.
	var rest: Array = kinds.slice(1, MAX_FLEET)
	var gap := minf(0.4, 2.8 / maxf(1.0, float(rest.size())))
	var back := Vector3(sin(deg_to_rad(40.0)), 0, cos(deg_to_rad(40.0)))
	var across := Vector3(back.z, 0, -back.x)
	var run := 0.0
	var prev := L
	var bigs := 0
	var smalls := 0
	s.sounds = [[at - JUMP_BOOM, "hyper_in", 0.0], [at + 0.9, "cruiser_pass", -4.0]]
	for n in rest.size():
		var e := CineKit.ship(String(rest[n]))
		var el := float(e.get_meta("length"))
		s.add_child(e)
		var mark := Vector3.ZERO
		if el > L * 0.45:
			run += (prev + el) * 0.42 + L * 0.1
			var side := 1.0 if bigs % 2 == 0 else -1.0
			mark = back * run + across * side * (L * 0.12 + el * 0.22) + Vector3(0, L * 0.05 * float(bigs % 3) - el * 0.02, 0)
			prev = el
			bigs += 1
		else:
			var slot: Vector3 = ESCORT_SLOTS[smalls % ESCORT_SLOTS.size()]
			mark = slot * L * (1.0 + 0.5 * float(smalls / ESCORT_SLOTS.size())) - Vector3(0, 0, el * 0.5)
			smalls += 1
		_jump(s, e, mark, 0.0, at + gap * float(n + 1), L * 0.07)
		if n < 4:
			s.sounds.append([at + gap * float(n + 1) - JUMP_BOOM, "hyper_in", -7.0 - 1.5 * n])
	# (the planet has more of the day than that sun gives it: it went by black)
	_planet(s, opts, Vector3(-L * 3.0, -L * 10.6, L * 7.0), L * 10.0, Basis.from_euler(Vector3(deg_to_rad(-32.0), deg_to_rad(238.0), 0.0)).z)
	# Off her port bow and a little above the deck, looking back at her:
	# higher and further out the more big ships there are behind her.
	var wide := minf(float(bigs), 6.0)
	var eye := Vector3(-L * (0.52 + 0.06 * wide), L * (0.13 + 0.075 * wide), -L * (0.98 + 0.12 * wide))
	# ... and looking further back into the fleet, so its tail is in the frame.
	var deep := back * run * 0.3 + Vector3(0, L * 0.02 * wide, 0)
	s.step(func(t: float, _dt: float):
		var k := CineKit.ramp(t, 0.0, s.length)
		var aim := (Vector3(L * 0.06, -L * 0.02, -L * 0.02) + deep).lerp(lead.position + Vector3(0, 0, -L * 0.05) + deep, CineKit.ramp(t, at, at + 2.5))
		# Once she has pulled up, the camera goes along with her (the shot
		# can sit behind a whole conversation).
		var along := Vector3(0, 0, -L * 0.07 * maxf(t - s.length, 0.0))
		s.look(eye + Vector3(L * 0.05, -L * 0.035, L * 0.03) * k + along, aim, -5.0 + 2.0 * k)
		s.cam.fov = lerpf(43.0, 39.0, k)
		s.shake = 0.6 * CineKit.bump(t, at - 0.1, at + 0.02, at + 0.1, at + 1.1))
	return s


## Close behind a capital ship's engines as she heads for the fight, with
## her escorts beside her.
## opts: ships (kinds, lead first), planet, sky, foes (kinds waiting ahead).
static func engines(opts := {}) -> CineShot:
	var s := _space(opts, Vector3(-35, 60, 0))
	s.length = 5.5
	var kinds: Array = opts.get("ships", ["venator"])
	var lead := CineKit.ship(String(kinds[0]))
	var L := float(lead.get_meta("length"))
	s.add_child(lead)
	var others: Array = []
	var bigs := 0
	var smalls := 0
	for i in range(1, mini(kinds.size(), 9)):
		var e := CineKit.ship(String(kinds[i]))
		var el := float(e.get_meta("length"))
		s.add_child(e)
		if el > L * 0.45:
			# Another capital ship: out ahead on a flank, where we can see her.
			var side := 1.0 if bigs % 2 == 0 else -1.0
			var row := float(bigs / 2)
			others.append([e, Vector3(side * L * (0.62 + 0.5 * row), L * (0.05 + 0.06 * row), -L * (1.15 + 0.6 * row))])
			bigs += 1
		else:
			smalls += 1
			var side := 1.0 if smalls % 2 == 1 else -1.0
			var row := float((smalls + 1) / 2)
			others.append([e, Vector3(side * (L * 0.34 + el * 0.6) * row, -L * 0.02 * row, -L * 0.3 + L * 0.22 * row)])
	_planet(s, opts, Vector3(-L * 9.0, -L * 7.0, -L * 34.0), L * 16.0)
	_foes(s, opts.get("foes", []), Vector3(-L * 1.0, L * 0.3, -L * 9.0), L)
	var speed := L * 0.16
	s.sounds = [[0.0, "cruiser_pass", -3.0]]
	s.step(func(t: float, _dt: float):
		lead.position = Vector3(0, 0, -speed * t)
		for o in others:
			(o[0] as Node3D).position = (o[1] as Vector3) + Vector3(0, 0, -speed * 1.04 * t)
		var eye := Vector3(L * 0.2, -L * 0.115, L * 0.7 - speed * (0.55 * minf(t, s.length) + maxf(t - s.length, 0.0)))
		s.look(eye, lead.position + Vector3(-L * 0.02, -L * 0.03, L * 0.2), 3.0)
		s.cam.fov = 46.0)
	return s


## A ship comes out of the distance, passes close by the camera and runs on
## towards the planet, the camera turning to follow her.
## opts: ship, planet, sky, with (kinds flying behind her), behind (a big
## ship she comes out from in front of), foes.
static func flyby(opts := {}) -> CineShot:
	var s := _space(opts, Vector3(-22, -40, 0))
	s.length = 6.0
	var ship := CineKit.ship(String(opts.get("ship", "mixoo")))
	var L := float(ship.get_meta("length"))
	s.add_child(ship)
	var wing: Array = []
	var n := 0
	for k in opts.get("with", []):
		var e := CineKit.ship(String(k))
		var el := float(e.get_meta("length"))
		s.add_child(e)
		n += 1
		var side := 1.0 if n % 2 == 1 else -1.0
		wing.append([e, Vector3(side * (L * 1.6 + el * 0.55), L * 0.5 + el * 0.08, L * 2.5 + el * 0.5 + L * n)])
	# The big ship she is flying out ahead of, filling the far end of the view.
	var back: Node3D = null
	var back_at := Vector3.ZERO
	if String(opts.get("behind", "")) != "":
		back = CineKit.ship(String(opts.behind))
		var bl := float(back.get_meta("length"))
		s.add_child(back)
		back_at = Vector3(-L * 2.2 - bl * 0.12, -L * 1.0, L * 3.0 + bl * 0.55)
		back.rotation.z = deg_to_rad(-3.0)
	# She flies along -Z; the planet is ahead of her and off to the left.
	_planet(s, opts, Vector3(-L * 60.0, -L * 26.0, -L * 150.0), L * 70.0)
	_foes(s, opts.get("foes", []), Vector3(-L * 14.0, L * 2.0, -L * 60.0), L * 6.0)
	var speed := L * 1.5
	var z0 := L * 5.2
	var eye := Vector3(L * 1.15, -L * 0.3, 0.0)
	s.sounds = [[1.9, "laat_pass", -3.0]]
	s.step(func(t: float, _dt: float):
		ship.position = Vector3(0, sin(t * 0.7) * L * 0.01, z0 - speed * t)
		ship.rotation.z = deg_to_rad(4.0 * sin(t * 0.6 + 0.5))
		for w in wing:
			(w[0] as Node3D).position = (w[1] as Vector3) + Vector3(0, 0, z0 - speed * 0.92 * t)
		if back != null:
			back.position = back_at + Vector3(0, 0, -speed * 0.22 * t)
		s.look(eye, ship.position + Vector3(0, 0, -L * 0.08), -6.0 + 3.0 * CineKit.ramp(t, 0.0, s.length))
		s.cam.fov = lerpf(50.0, 30.0, CineKit.ramp(t, 3.0, 6.5))
		s.shake = 0.35 * CineKit.bump(t, 2.6, 3.4, 3.6, 4.6))
	return s


## Behind and above a ship as she runs in on a world.
## opts: ship, planet, sky, foes (kinds on picket round the planet).
static func approach(opts := {}) -> CineShot:
	var s := _space(opts, Vector3(-18, 118, 0))
	s.length = 6.5
	var ship := CineKit.ship(String(opts.get("ship", "mixoo")))
	var L := float(ship.get_meta("length"))
	s.add_child(ship)
	_planet(s, opts, Vector3(L * 12.0, -L * 22.0, -L * 120.0), L * 62.0)
	_foes(s, opts.get("foes", []), Vector3(L * 4.0, L * 1.0, -L * 46.0), L * 7.0)
	var speed := L * 0.55
	s.step(func(t: float, _dt: float):
		ship.position = Vector3(sin(t * 0.5) * L * 0.05, 0, -speed * t)
		ship.rotation.z = deg_to_rad(-7.0 * sin(t * 0.5))
		ship.rotation.y = deg_to_rad(-2.0 * cos(t * 0.5))
		var k := CineKit.ramp(t, 0.0, s.length)
		var eye := ship.position + Vector3(lerpf(-L * 0.9, -L * 0.45, k), lerpf(L * 0.5, L * 0.3, k), lerpf(L * 2.1, L * 1.5, k))
		s.look(eye, ship.position + Vector3(L * 0.5, -L * 0.1, -L * 3.0), 5.0)
		s.cam.fov = 42.0)
	return s


## The other side, waiting: their ships in a loose line round `centre`,
## `spread` apart, bows towards +Z (towards the ships the shot is about).
static func _foes(s: CineShot, kinds: Array, centre: Vector3, spread: float) -> Array:
	var out: Array = []
	var n := 0
	for k in kinds:
		var e := CineKit.ship(String(k))
		var el := float(e.get_meta("length"))
		var big := el > 20.0
		var side := -1.0 if n % 2 == 0 else 1.0
		var row := float((n + 1) / 2)
		e.position = centre + Vector3(side * spread * (0.55 * row + 0.1), spread * 0.12 * sin(n * 2.1), -spread * 0.3 * row + spread * 0.2 * cos(n * 1.3)) * (1.0 if big else 0.6)
		e.rotation.y = PI + deg_to_rad(12.0 * sin(n * 1.7))
		s.add_child(e)
		out.append(e)
		n += 1
		if n >= 9:
			break
	return out


## A place on `ship`'s plating that looks towards `at`, for a bolt to leave from
## (both in the shot's space).
static func _gun(ship: Node3D, at: Vector3, rng: RandomNumberGenerator) -> Vector3:
	# (ShipSkin's points have the bow along +Z, a ship here along -Z)
	var x := ship.transform * Transform3D(Basis(Vector3.UP, PI).scaled(Vector3.ONE * float(ship.get_meta("length"))), Vector3.ZERO)
	var toward := (x.affine_inverse() * at).normalized()
	var best := x.origin
	var most := -9.0
	var list := ShipSkin.points(String(ship.get_meta("kind")))
	for i in (12 if not list.is_empty() else 0):
		var p: Array = list[rng.randi() % list.size()]
		var faces := (p[1] as Vector3).dot(toward) + rng.randf() * 0.3
		if faces > most:
			most = faces
			best = x * (p[0] as Vector3)
	return best


## A ship drops out of hyperspace straight into the guns of a waiting line:
## the red fire starts the moment she arrives, and she starts to burn.
## opts: ship, foes, sky, planet (none by default: deep space).
static func ambush(opts := {}) -> CineShot:
	var o := opts.duplicate()
	if not o.has("planet"):
		o["planet"] = "none"
	var s := _space(o, Vector3(-30, 205, 0))
	s.length = 6.0
	var ship := CineKit.ship(String(o.get("ship", "corvette")))
	var L := float(ship.get_meta("length"))
	s.add_child(ship)
	var at := 1.0
	_jump(s, ship, Vector3.ZERO, 0.0, at, L * 0.07)
	_planet(s, o, Vector3(L * 30.0, -L * 40.0, -L * 90.0), L * 40.0)
	var kinds: Array = o.get("foes", ["munificent", "munificent", "recusant"])
	var line := _foes(s, kinds, Vector3(-L * 1.2, L * 0.5, -L * 7.5), L * 5.5)
	if line.size() > 2:
		# (in line with the others the third lies behind the first, for this camera: she stands further off and higher)
		(line[2] as Node3D).position = Vector3(-8.4, 3.0, -11.7) * L
		(line[2] as Node3D).rotation.y = deg_to_rad(160.0)
	var bolts := CineKit.Bolts.new()
	s.add_child(bolts)
	var blasts := CineKit.Blasts.new()
	s.add_child(blasts)
	var rng := RandomNumberGenerator.new()
	rng.seed = 12
	var red := Color(1.0, 0.22, 0.16)
	var n := 0
	for f: Node3D in line:
		for k in 7:
			n += 1
			var from := _gun(f, Vector3.ZERO, rng)
			var hit := rng.randf() < 0.4
			var to := Vector3(rng.randf_range(-0.2, 0.2), rng.randf_range(-0.08, 0.1), rng.randf_range(-0.4, 0.4)) * L
			if not hit:
				# A miss goes by her and on past the camera.
				to = Vector3(rng.randf_range(-2.5, 2.5), rng.randf_range(-1.2, 1.6), rng.randf_range(2.0, 6.0)) * L
			bolts.add(from, to + Vector3(0, 0, -L * 0.4), at + 0.25 + rng.randf() * 1.6, L * 14.0, red, L * (0.055 if hit else 0.036), rng.randf_range(1.1, 2.2), L * 0.5 if hit else 0.0)
	for b in [[1.9, Vector3(0.1, 0.05, 0.2), 0.7], [3.1, Vector3(-0.12, 0.02, -0.15), 0.9], [4.4, Vector3(0.05, 0.08, 0.3), 1.2]]:
		blasts.add((b[1] as Vector3) * L, float(b[0]), L * float(b[2]))
	s.sounds = [[at - JUMP_BOOM, "hyper_in", -1.0], [1.9, "boom_big", -14.0], [3.1, "boom_big", -13.0], [4.4, "boom_big", -11.0]]
	s.step(func(t: float, _dt: float):
		bolts.gone = ship.position if t >= at else Vector3.ZERO
		blasts.position = bolts.gone
		bolts.frame(t)
		blasts.frame(t)
		var k := CineKit.ramp(t, 0.0, s.length)
		# Over her starboard quarter, looking past her at the line. (Until
		# she has arrived, the camera waits where she will be.)
		var here := ship.position if t >= at else Vector3.ZERO
		var eye := here + Vector3(L * lerpf(0.75, 0.6, k), L * lerpf(0.42, 0.3, k), L * lerpf(2.0, 1.55, k))
		s.look(eye, here + Vector3(-L * 0.5, L * 0.22, -L * 3.0), 6.0)
		s.cam.fov = 44.0
		s.shake = 0.7 * CineKit.bump(t, at - 0.1, at + 0.02, at + 0.1, at + 0.9) + 0.5 * (CineKit.bump(t, 1.85, 1.95, 2.0, 2.6) + CineKit.bump(t, 3.05, 3.15, 3.2, 3.9) + CineKit.bump(t, 4.35, 4.45, 4.5, 5.4)))
	return s


## One of our own, close ahead where a friend should be: she fills the view,
## in the light, coming slowly on. Then her guns open up on us, when the
## story says so (its [flash ...]: CineShot.cue) or `fires` seconds in, and go
## on for as long as the shot is up: bolts past us on every side, and the
## ships beside us going up. (A flyby won't do for this: in deep space a ship
## going away is as big as a thumbnail, and the screen reads as black.)
## opts: ship, sky, planet (none by default), fires (seconds until she opens
## fire by herself; 0 = only when told).
const HAIL_BLUE := Color(0.38, 0.62, 1.0)
static func hail(opts := {}) -> CineShot:
	var o := opts.duplicate()
	if not o.has("planet"):
		o["planet"] = "none"
	if not o.has("sky_energy"):
		o["sky_energy"] = 1.25
	# (the sun to our right and a little beyond her: it rakes along her side and
	# her decks, and her bow comes at us out of the dark)
	var s := _space(o, Vector3(-30.0, 112.0, 0.0))
	s.sun.light_energy = 2.1
	s.fill.light_energy = 0.6
	s.env.ambient_light_energy = 0.42
	s.length = 6.0
	var ship := CineKit.ship(String(o.get("ship", "venator")))
	var L := float(ship.get_meta("length"))
	s.add_child(ship)
	_planet(s, o, Vector3(-L * 30.0, -L * 34.0, -L * 90.0), L * 40.0)
	var bolts := CineKit.Bolts.new()
	s.add_child(bolts)
	var blasts := CineKit.Blasts.new()
	s.add_child(blasts)
	var fires := float(o.get("fires", 0.0))
	var st := {"armed": false, "t0": -1.0}
	var rng := RandomNumberGenerator.new()
	rng.seed = 41
	# She comes on bow first, a little across us, and a little under.
	var yaw := PI - deg_to_rad(31.0)
	var way := Vector3(-sin(yaw), 0.0, -cos(yaw))
	var from := Vector3(L * 0.2, -L * 0.07, -L * 1.0)
	s.step(func(t: float, _dt: float):
		# (she never stops coming: slower and slower, as close as fills the view)
		var gone := L * 0.2 * (1.0 - exp(-t / 9.0))
		ship.position = from + way * gone + Vector3(0.0, L * 0.004 * sin(t * 0.5), 0.0)
		ship.rotation = Vector3(deg_to_rad(1.5), yaw + deg_to_rad(2.5 * sin(t * 0.21)), deg_to_rad(-5.0 + 1.2 * sin(t * 0.33 + 1.0)))
		if st.t0 < 0.0 and (s.cues.has("flash") or (fires > 0.0 and t >= fires)):
			st.t0 = float(s.cues.get("flash", t))
		if st.t0 >= 0.0 and not st.armed:
			st.armed = true
			var X := ship.transform
			# Her batteries along both sides of her tower: each fires again and
			# again. Most go by us, close; a few find the ships at our side.
			for k in 44:
				var gun := X * (Vector3(rng.randf_range(-0.09, 0.09), rng.randf_range(0.03, 0.07), rng.randf_range(-0.28, 0.2)) * L)
				var past := Vector3(rng.randf_range(-0.32, 0.32), rng.randf_range(-0.2, 0.2), rng.randf_range(0.5, 1.1)) * L
				if absf(past.x) < 0.06 * L and absf(past.y) < 0.05 * L:
					past.x += 0.1 * L
				bolts.add(gun, past, float(st.t0) + 0.05 + rng.randf() * 2.4, L * rng.randf_range(1.5, 2.1), HAIL_BLUE, L * 0.0075, rng.randf_range(1.9, 3.3))
			for b in [[0.75, Vector3(-0.15, -0.05, -0.45), 0.1], [1.9, Vector3(0.2, -0.02, -0.5), 0.08], [3.3, Vector3(-0.07, -0.01, -0.6), 0.12], [5.2, Vector3(0.13, -0.09, -0.4), 0.09]]:
				blasts.add((b[1] as Vector3) * L, float(st.t0) + float(b[0]), L * float(b[2]))
				s.sounds.append([float(st.t0) + float(b[0]), "boom_big", -15.0])
			s.sounds.append([float(st.t0) + 0.1, "turbolaser", -11.0])
			s.sounds.append([float(st.t0) + 1.3, "turbolaser", -13.0])
			s.sounds.append([float(st.t0) + 2.6, "turbolaser", -12.0])
		bolts.frame(t)
		blasts.frame(t)
		# Our own cockpit's eye: all but still, on her.
		var eye := Vector3(L * 0.012 * sin(t * 0.37), L * 0.008 * sin(t * 0.29 + 2.0), 0.0)
		# (She sits in the upper two thirds of the picture: a story's lines are
		# along the bottom of it.)
		s.look(eye, ship.position + Vector3(0.0, -L * 0.1, 0.0), -3.0 + 1.5 * sin(t * 0.17))
		s.cam.fov = 38.0
		var since := t - float(st.t0) if st.t0 >= 0.0 else -1.0
		s.shake = 0.0
		if since >= 0.0:
			s.shake = 0.25 + 0.6 * (CineKit.bump(since, 0.7, 0.8, 0.9, 1.6) + CineKit.bump(since, 1.85, 1.95, 2.0, 2.7) + CineKit.bump(since, 3.25, 3.35, 3.4, 4.1) + CineKit.bump(since, 5.15, 5.25, 5.3, 6.0)))
	return s


## Where she is hit in "wreck", on the side the camera sees: [where, in her
## lengths, the way that faces, how big the hole is, when].
const WOUNDS := [
	[Vector3(-0.054, -0.037, 0.399), Vector3(-0.83, 0.56, 0.03), 0.015, 0.15], [Vector3(-0.097, -0.052, -0.214), Vector3(-0.22, 0.97, -0.06), 0.017, 0.55],
	[Vector3(-0.189, -0.045, 0.251), Vector3(-0.97, 0.24, 0.02), 0.013, 0.95], [Vector3(-0.072, -0.006, 0.267), Vector3(-0.90, 0.44, -0.07), 0.018, 1.25],
	[Vector3(-0.115, -0.078, -0.146), Vector3(-0.97, 0.0, 0.24), 0.011, 1.50], [Vector3(-0.045, 0.043, 0.191), Vector3(-0.93, 0.37, -0.06), 0.014, 1.75],
	[Vector3(-0.126, -0.051, -0.104), Vector3(-0.22, 0.97, -0.06), 0.022, 1.95], [Vector3(-0.132, -0.041, 0.104), Vector3(-0.95, 0.22, -0.24), 0.019, 2.15],
	[Vector3(-0.138, -0.073, -0.034), Vector3(-0.97, 0.0, -0.23), 0.015, 2.30], [Vector3(-0.119, -0.073, 0.027), Vector3(-0.91, 0.0, 0.41), 0.020, 2.45],
	[Vector3(-0.104, -0.078, 0.364), Vector3(-0.63, -0.77, -0.09), 0.012, 3.60], [Vector3(-0.060, -0.066, -0.330), Vector3(-0.30, 0.95, 0.0), 0.010, 4.80],
]

## A capital ship breaks up astern while a small ship runs clear of her,
## towards the camera and away past it.
## opts: ship (the one that gets away), wreck (the one that doesn't), sky, planet.
static func wreck(opts := {}) -> CineShot:
	var o := opts.duplicate()
	if not o.has("planet"):
		o["planet"] = "none"
	var s := _space(o, Vector3(-25, 150, 0))
	s.length = 7.0
	var big := CineKit.ship(String(o.get("wreck", "venator")))
	var W := float(big.get_meta("length"))
	s.add_child(big)
	big.position = Vector3(-W * 0.12, -W * 0.05, -W * 1.05)
	big.rotation_degrees = Vector3(4, 62, -8)
	# Her lights stutter and go out as the fires spread.
	var big_lamps := big.get_node_or_null("lamps") as CineKit.Lamps
	if big_lamps != null:
		big_lamps.off_at = 1.5
	var ship := CineKit.ship(String(o.get("ship", "mixoo")))
	var L := float(ship.get_meta("length"))
	s.add_child(ship)
	_planet(s, o, Vector3(W * 3.0, -W * 5.0, -W * 9.0), W * 4.5)
	var blasts := CineKit.Blasts.new()
	big.add_child(blasts)
	# Her hull, ready to break in two just before her tower, and the holes that
	# are blown in it, on the side we see.
	var end_at := 2.6
	var split := CineBreak.of(big, 0.045, WOUNDS.map(func(w): return [w[0], w[2], w[3]]))
	var after: Array = []                # what blows up once she has broken: on the bow, on the stern
	var flames: Array = []               # ... and what burns on each of them
	for i in 2:
		var more := CineKit.Blasts.new()
		var fire := CineFire.new(50 + i)
		for n: Node3D in [more, fire]:
			(big if split == null else (split.bow if i == 0 else split.stern)).add_child(n)
			if split != null:
				n.position.z = -0.045 * W
		after.append(more)
		flames.append(fire)
	var rng := RandomNumberGenerator.new()
	rng.seed = 31
	# She goes from the reactor outwards: small fires first, then the big one.
	var booms: Array = []
	var to_us := big.transform.basis.inverse() * -big.position.normalized()
	var ball := CineFire.new(77)
	big.add_child(ball)
	for i in WOUNDS.size():
		var w: Array = WOUNDS[i]
		var at: Vector3 = (w[0] as Vector3) * W
		var out: Vector3 = w[1]
		var r := float(w[2]) * W
		(blasts if float(w[3]) < end_at else after[0 if at.z < 0.045 * W else 1] as CineKit.Blasts).add(at + out * r, float(w[3]), r * 5.0)
		# What went up there goes on burning, low over its hole, on whichever half
		# it is on; from the worst of them her smoke streams off aft.
		var fire: CineFire = flames[0 if at.z < 0.045 * W else 1]
		fire.burn(at + out * r * 0.3, r * rng.randf_range(4.0, 6.0), out, float(w[3]) + 0.2, 1.7, 14, Vector3(0, 0.25, 1.0))
		if i % 2 == 1:
			fire.fume(at + out * r, r * 5.0, out * 0.5 + Vector3(-0.1, 0.35, 0.9), float(w[3]) + 0.3, 5.0, 8)
		if i % 3 == 0:
			booms.append([float(w[3]), "boom_far", -8.0 + i * 0.4])
	# The big one. It bursts out of the crack all the way round her and so goes
	# up as a fan across her, not as a ball in front of her: you see her break.
	var crack := Vector3(0, -0.045, 0.045) * W
	for i in 110:
		var a := TAU * (i + rng.randf()) / 110.0
		var k := rng.randf()
		var round_ := Vector3(cos(a), sin(a), 0.0)
		var front := maxf(round_.dot(to_us), 0.0)          # (less of it, and sooner gone, on our side)
		ball.puff(crack + round_ * Vector3(0.10, 0.045, 0) * W, W * lerpf(0.190, 0.075, k) * (1.0 - 0.5 * front), end_at + 0.22 * k * rng.randf(), rng.randf_range(1.7, 3.6) * (1.0 - 0.4 * front),
			lerpf(0.94, 0.8, k), rng.randf_range(0.6, 0.85), (round_ + Vector3(0, 0.12, rng.randfn() * 0.16)) * W * lerpf(0.07, 0.40, k * k))
	for i in 26:                         # (it rolls away along her as well, both ways)
		var way := 1.0 if i % 2 == 0 else -1.0
		var k := rng.randf()
		ball.puff(Vector3(rng.randf_range(-0.11, 0.06), rng.randf_range(-0.05, 0.0), 0.045 + way * 0.03) * W, W * rng.randf_range(0.05, 0.10), end_at + 0.1 + 0.5 * k, rng.randf_range(1.2, 2.4), 0.95, 0.6, Vector3(rng.randf_range(-0.3, 0.2), 0.45, way * rng.randf_range(0.5, 1.6)) * W * 0.09)
	for i in 16:                         # (what is left of it hangs over the wreck, lit by what burns there)
		var a := lerpf(0.1, PI - 0.1, rng.randf())
		ball.puff(crack + Vector3(cos(a) * 0.06, 0.05 + 0.03 * sin(a), rng.randf_range(-0.05, 0.05)) * W, W * rng.randf_range(0.16, 0.27), end_at + rng.randf_range(0.4, 1.4), rng.randf_range(9.0, 15.0), 0.45, 0.92, Vector3(cos(a) * 0.5, 0.35 + sin(a) * 0.6, rng.randf_range(-0.2, 0.5)) * W * 0.055)
	for i in 8:                          # (and what it throws clear burns all the way)
		var way := (ball.way() * Vector3(1, 1, 0.55) + Vector3(0, 0.25, 0) + to_us * 0.2).normalized()
		ball.trail(crack + way * 0.05 * W, way * W * rng.randf_range(0.07, 0.17), W * rng.randf_range(0.012, 0.030), end_at + 0.05, rng.randf_range(2.2, 3.6))
	var flash := CineKit.glow(W * 0.62, Color(1.0, 0.62, 0.32), 0.0)
	flash.position = crack + to_us * 0.30 * W
	big.add_child(flash)
	# Its light on what is left of her, and on the ship that got away.
	var blaze := OmniLight3D.new()
	blaze.light_color = Color(1.0, 0.56, 0.26)
	blaze.omni_range = W * 1.3
	blaze.omni_attenuation = 1.1
	blaze.position = Vector3(0, 0.05, 0.045) * W + to_us * 0.17 * W
	blaze.light_energy = 0.0
	big.add_child(blaze)
	booms.append([end_at, "boom_ship", 0.0])
	s.sounds = booms
	# What is left of her: torn plates, broken frames and bent spars out of the
	# break. Much of it is small and hangs about her; some of it is as big as a
	# house, and comes away slowly.
	var scrap := CineScrap.new(12)
	big.add_child(scrap)
	for i in 170:
		var way := (scrap.way() * Vector3(1.0, 0.8, 0.45)).normalized()
		var k := rng.randf()
		scrap.piece(Vector3(rng.randf_range(-0.1, 0.1), rng.randf_range(-0.09, 0.0), 0.045 + rng.randf_range(-0.05, 0.05)) * W, way * W * lerpf(0.008, 0.11, k * k), W * scrap.some_size(0.007, 0.034 * (1.3 - k)), lerpf(0.35, 1.8, rng.randf()))
	for i in 26:
		var a := TAU * (i + rng.randf()) / 26.0
		var way := Vector3(cos(a), sin(a), rng.randfn() * 0.35)
		scrap.piece(crack + way * Vector3(0.09, 0.04, 0.05) * W, way * W * rng.randf_range(0.009, 0.040), W * rng.randf_range(0.026, 0.075), rng.randf_range(0.15, 0.6))
	for i in 90:                         # (and sparks among it, a good while)
		var way := (ball.way() + to_us * 0.2).normalized()
		ball.puff(crack + way * 0.03 * W, W * rng.randf_range(0.0022, 0.0045), end_at + rng.randf() * 0.4, rng.randf_range(3.0, 11.0), 0.95, 0.0, way * W * rng.randf_range(0.03, 0.2), 0.6)
	# After the break she burns, for as long as the scene stays on her: out of
	# both ends of the wound, and more blasts as her magazines go.
	for i in 2:
		var way := 1.0 if i == 0 else -1.0
		for k in 6:
			var x := lerpf(-0.10, 0.08, k / 5.0)
			(flames[i] as CineFire).burn(Vector3(x, rng.randf_range(-0.085, -0.03), 0.045 - way * rng.randf_range(0.005, 0.03)) * W, W * rng.randf_range(0.045, 0.085), Vector3(x * 5.0, 0.3, way * 0.7), end_at + 0.2, 1.9, 13, Vector3(0, 0.8, 0.3))
		(flames[i] as CineFire).fume(Vector3(-0.02, -0.02, 0.045 - way * 0.02) * W, W * 0.17, Vector3(-0.1, 0.7, 0.75), end_at + 0.8, 7.0, 10)
	for i in 14:
		var w: Array = WOUNDS[rng.randi() % WOUNDS.size()]
		var where := (w[0] as Vector3) + (w[1] as Vector3) * 0.01 + Vector3(0, 0, rng.randf_range(-0.03, 0.03))
		(after[0 if where.z < 0.045 else 1] as CineKit.Blasts).add(where * W, end_at + 0.9 + i * 1.7 + rng.randf(), W * rng.randf_range(0.08, 0.16))
	var start := big.position + big.transform.basis * Vector3(0.0, -0.04 * W, -0.2 * W)
	for f: CineFire in [blasts.fire, after[0].fire, after[1].fire, ball] + flames:
		f.towards = to_us
		f.lit_from(s.sun_dir())
	s.veil = Color(1.0, 0.80, 0.58)      # (what the picture is lost in for a blink: her fire, not a cloud)
	s.step(func(t: float, _dt: float):
		blasts.frame(t)
		ball.frame(t)
		for i in 2:
			(after[i] as CineKit.Blasts).frame(t)
			(flames[i] as CineFire).frame(t)
		var broke := maxf(t - end_at, 0.0)
		if split != null:
			split.frame(broke, t)
		# Her back breaks: she rolls away slowly and goes dark.
		big.rotation_degrees = Vector3(4.0 + broke * 1.2, 62.0 + t * 0.6, -8.0 - broke * 2.0)
		CineKit.throttle(big, clampf(1.0 - t / 1.2, 0.0, 1.0))
		scrap.frame(t - end_at)
		CineKit.set_power(flash, CineKit.bump(t, end_at - 0.03, end_at + 0.03, end_at + 0.05, end_at + 0.32) * 0.8)
		var flick := 0.85 + 0.15 * sin(t * 11.0) * sin(t * 4.3 + 1.0)
		blaze.light_energy = 1.1 * CineKit.ramp(t, 0.2, end_at) * flick + 5.5 * CineKit.bump(t, end_at - 0.03, end_at + 0.06, end_at + 0.25, end_at + 2.4) + 0.7 * CineKit.ramp(broke, 0.0, 1.0) * flick
		# The small ship: out of her hangar, down from under her into the open
		# (up against her side it looked stuck in the wreck), at us, and past.
		var run := CineKit.ramp(t, 0.0, 5.2)
		var by := Vector3(L * 0.5, -L * 0.2, L * 3.0)
		ship.position = start.bezier_interpolate(Vector3(-0.10, -0.20, -0.62) * W, Vector3(-0.02, -0.16, -0.30) * W, by, pow(t / 5.2, 1.25)) if t < 5.2 else by + Vector3(0, 0, (t - 5.2) * L * 3.0)
		ship.rotation = Vector3(0, PI + deg_to_rad(-6.0), deg_to_rad(10.0 * sin(t * 1.1)))
		CineKit.throttle(ship, 1.8)
		# The camera goes with the small ship a little, then stays on the wreck.
		s.look(Vector3(L * 1.4, L * 0.3, L * 1.2), big.position.lerp(ship.position, 0.4 * (1.0 - CineKit.ramp(t, 3.0, 4.8))) + Vector3(0.04, -0.05, 0.0) * W * CineKit.ramp(t, 5.0, 13.0), -4.0 + 3.0 * run)
		# (close on her: she fills the picture. It gives way as her halves drift apart)
		s.cam.fov = lerpf(29.0, 33.0, run) + 6.0 * CineKit.ramp(t, 6.0, 15.0)
		s.white = CineKit.bump(t, end_at - 0.03, end_at + 0.04, end_at + 0.06, end_at + 0.35) * 0.04
		s.shake = 0.2 + 1.0 * CineKit.bump(t, end_at, end_at + 0.1, end_at + 0.3, end_at + 2.2))
	return s


## The fleet at rest over a world that is theirs: seen from above and
## behind, the planet filling the frame below.
## opts: ships (kinds, lead first), planet, sky.
static func orbit(opts := {}) -> CineShot:
	var s := _space(opts, Vector3(-40, 105, 0))
	s.length = 8.0
	var kinds: Array = opts.get("ships", ["venator", "mixoo"])
	var lead := CineKit.ship(String(kinds[0]))
	var L := float(lead.get_meta("length"))
	s.add_child(lead)
	var others: Array = []
	for i in range(1, mini(kinds.size(), 6)):
		var e := CineKit.ship(String(kinds[i]))
		var el := float(e.get_meta("length"))
		s.add_child(e)
		var side := 1.0 if i % 2 == 1 else -1.0
		var row := float((i + 1) / 2)
		others.append([e, Vector3(side * (L * 0.32 + el * 0.8) * row, L * 0.05 * row, -L * 0.25 + L * 0.3 * row)])
	_planet(s, opts, Vector3(L * 2.0, -L * 12.6, -L * 6.0), L * 12.0)
	var speed := L * 0.03
	s.step(func(t: float, _dt: float):
		lead.position = Vector3(0, 0, -speed * t)
		CineKit.throttle(lead, 0.6)
		for o in others:
			(o[0] as Node3D).position = (o[1] as Vector3) + Vector3(0, 0, -speed * t)
			CineKit.throttle(o[0], 0.6)
		var k := CineKit.ramp(t, 0.0, 30.0)
		var eye := Vector3(L * lerpf(-0.75, -0.55, k), L * lerpf(0.62, 0.5, k), L * lerpf(1.25, 1.05, k)) + lead.position
		s.look(eye, lead.position + Vector3(L * 0.1, -L * 0.1, -L * 0.35), -4.0)
		s.cam.fov = 40.0)
	return s


## A ship comes down through the cloud tops in daylight, trailing vapour.
## opts: ship.
static func descent(opts := {}) -> CineShot:
	var s := CineShot.new()
	s.length = 7.0
	var sky_mat := CineLaat.sky(s)
	var clouds := CineLaat.Clouds.new(4.0)
	s.add_child(clouds)
	var kind := String(opts.get("ship", "mixoo"))
	# (Real size here, in metres: the clouds are.)
	var ship := CineKit.ship(kind, float(CineKit.info(kind).metres))
	var L := float(ship.get_meta("length"))
	s.add_child(ship)
	s.cam.far = 20000.0
	# The sun off her starboard side and a little of the clouds' light from
	# below: one flank lit, her belly in the shade.
	s.sun.rotation_degrees = Vector3(-34.0, 58.0, 0.0)
	s.sun.light_energy = 0.85              # (a white hull loses its plate lines above that)
	s.sun.shadow_enabled = true
	s.sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	s.sun.directional_shadow_max_distance = L * 3.6
	s.sun.shadow_bias = 0.05
	s.sun.shadow_normal_bias = 1.5
	sky_mat.set_shader_parameter("sun_to", s.sun.transform.basis.z)
	s.env.ambient_light_energy = 0.38
	s.fill.rotation_degrees = Vector3(70.0, 20.0, 0.0)
	s.fill.light_color = Color(0.86, 0.91, 1.0)
	s.fill.light_energy = 0.22
	s.sounds = [[0.6, "cruiser_pass", -3.0]]
	s.step(func(t: float, _dt: float):
		clouds.frame(t * 240.0)
		var k := CineKit.ramp(t, 0.0, s.length)
		ship.position = Vector3(0, L * 0.02 * sin(t * 0.8), 0)
		ship.rotation = Vector3(deg_to_rad(-7.0 + 1.5 * sin(t * 0.6)), 0, deg_to_rad(5.0 * sin(t * 0.45 + 1.0)))
		CineKit.throttle(ship, 1.3)
		# She comes out of the white ahead of us and goes by overhead.
		var eye := Vector3(L * lerpf(0.9, 0.55, k), -L * lerpf(0.34, 0.2, k), -L * lerpf(2.5, 0.2, pow(k, 0.8)))
		s.look(eye, ship.position + Vector3(0, L * 0.03, -L * 0.1), 4.0 - 6.0 * k)
		s.cam.fov = lerpf(34.0, 50.0, k)
		CineLaat.set_cloud(s, sky_mat, 0.3 * (1.0 - CineKit.ramp(t, 0.0, 2.4)))
		# (a ship this size is seen from much further off: once she is out of it the haze is thin)
		s.env.fog_density *= lerpf(0.3, 0.1, CineKit.ramp(t, 0.6, 2.4))
		s.shake = 0.15 + 0.3 * CineKit.bump(t, 3.5, 5.0, 5.5, 7.0))
	return s


# ---------------------------------------------------------------- real fleets

## The kinds of your ships at a world, biggest first (for [cine ... ships=fleet]).
static func fleet_kinds(pid: String) -> Array:
	var kinds: Array = []
	for a in Game.republic_ships_at(pid):
		var k := String(a.get("ship", ""))
		if CineKit.SHIPS.has(k):
			kinds.append(k)
	kinds.sort_custom(func(x, y): return CineKit.length_of(x) > CineKit.length_of(y))
	return kinds if not kinds.is_empty() else ["venator"]


## Who is in one wave of a battle (the ships that came together; see
## SpaceCombat._tag_waves): its ships' kinds, biggest first, and names, its
## fighter wings, and the enemy's ships for the background.
static func wave_cast(b: Dictionary, wave: int) -> Dictionary:
	var ours: Array = []
	var wings: Array = []
	var foes: Array = []
	var wave_of := {}
	for u in b.get("units", []):
		if String(u.side) == Game.REPUBLIC and u.has("army_id") and not u.has("wing"):
			wave_of[int(u.army_id)] = int(u.get("wave", 0))
	for u in b.get("units", []):
		if u.get("gone", false) or float(u.get("hull", 0.0)) <= 0.0:
			continue
		var kind := String(u.kind)
		if not CineKit.SHIPS.has(kind):
			continue
		var cls := String(u.get("cls", ""))
		if String(u.side) == Game.REPUBLIC:
			# A squadron flies with the ship that launched it.
			var w := int(u.get("wave", wave_of.get(int(u.get("wing", -1)), 0)))
			if w != wave:
				continue
			if cls == "fighter":
				wings.append(kind)
			elif cls != "station":
				ours.append([kind, String(u.get("name", ""))])
		elif cls != "fighter":
			foes.append(kind)
	ours.sort_custom(func(x, y): return CineKit.length_of(x[0]) > CineKit.length_of(y[0]))
	foes.sort_custom(func(x, y): return CineKit.length_of(x) > CineKit.length_of(y))
	return {"ships": ours.map(func(e): return e[0]), "names": ours.map(func(e): return e[1]), "wings": wings, "foes": foes}


## The waves of a battle that still have a ship in the fight and whose
## cutscene hasn't played yet, first come first.
static func unseen_waves(b: Dictionary) -> Array:
	var seen := {}
	for w in b.get("waves_seen", []):
		seen[int(w)] = true
	if b.get("intro_seen", false):
		seen[0] = true
	var out: Array = []
	for u in b.get("units", []):
		if String(u.side) != Game.REPUBLIC or u.get("gone", false) or float(u.get("hull", 0.0)) <= 0.0 or u.has("wing"):
			continue
		if not CineKit.SHIPS.has(String(u.kind)) or String(u.get("cls", "")) == "station":
			continue
		var w := int(u.get("wave", 0))
		if not seen.has(w) and not out.has(w):
			out.append(w)
	out.sort()
	return out


## Note that these waves' cutscenes have played (or were skipped).
static func mark_seen(b: Dictionary, waves: Array) -> void:
	var seen: Array = b.get("waves_seen", [])
	for w in waves:
		if int(w) == 0:
			b["intro_seen"] = true
		if not seen.any(func(x): return int(x) == int(w)):
			seen.append(int(w))
	b["waves_seen"] = seen


static func _names(list: Array) -> String:
	var shown: Array = list.slice(0, 4)
	var text := "  ·  ".join(shown)
	return text if list.size() <= 4 else "%s  ·  +%d more" % [text, list.size() - 4]


## The cutscene one wave of a battle gets. A list of {shot, opts, secs,
## title, sub} for Cinematic; empty when the wave has nothing to show.
##   wave 0, the fleet that opened the battle: the whole fleet drops out of
##     hyperspace, the second ship comes past, and we ride in behind the
##     engines towards their line;
##   any other wave (a ship or a fleet that came separately): its own
##     arrival, every ship of it, and nobody else.
static func wave_scenes(b: Dictionary, wave: int) -> Array:
	var cast := wave_cast(b, wave)
	var ours: Array = cast.ships
	var wings: Array = cast.wings
	if ours.is_empty() and (wave != 0 or wings.is_empty()):
		return []
	var where := String(b.get("pid", ""))
	var base := {"sky": SpaceSkies.pick(where if where != "" else String(b.get("key", ""))),
		"planet": where if b.get("planet", false) else "none",
		"foes": (cast.foes as Array).slice(0, 6)}
	var seq: Array = []
	var group: Array = ours.slice(0, MAX_FLEET - 3) + wings.slice(0, 3 if ours.size() < 3 else 2)
	var first := base.duplicate()
	first["ships"] = group
	# A bigger fleet takes longer to arrive, so we stay on it longer.
	var stay := 6.8 + minf(0.25 * maxf(0.0, float(ours.size() - 3)), 2.2)
	var place := String(b.get("label", ""))
	if wave != 0:
		# Came separately: just her (or just that fleet) dropping in.
		var title := String(cast.names[0]) if ours.size() == 1 else "%d ships" % ours.size()
		for w in b.get("waves", []):
			if int(w.id) == wave and int(w.get("fleet", -1)) != -1 and ours.size() > 1:
				title = String(Game.fleets.get(str(int(w.fleet)), {}).get("name", title))
			elif int(w.id) == wave and w.has("title"):
				title = String(w.title)          # (another regiment's ships: Soi.allies)
		seq.append({"shot": "arrival", "opts": first, "secs": stay - (1.4 if ours.size() == 1 else 0.6), "dip": true,
			"title": title, "sub": ("Joining the battle over %s" % place) if b.get("planet", false) else "Joining the battle"})
		return seq
	seq.append({"shot": "arrival", "opts": first, "secs": stay,
		"title": ("Battle over %s" % place) if b.get("planet", false) and not b.get("test", false) else place, "sub": _names(cast.names)})
	# The second ship (the Mixoo-1 if she's there) gets a pass of her own.
	var second := ""
	if ours.size() > 1:
		second = "mixoo" if ours.slice(1).has("mixoo") else String(ours[1])
	elif not ours.is_empty() and not wings.is_empty():
		second = String(wings[0])
	if second != "":
		var pass_by := base.duplicate()
		pass_by["ship"] = second
		pass_by["with"] = wings.slice(0, 2) if ours.size() > 1 else wings.slice(1, 3)
		if not ours.is_empty() and String(ours[0]) != second and CineKit.length_of(String(ours[0])) > CineKit.length_of(second) * 2.0:
			pass_by["behind"] = String(ours[0])
		seq.append({"shot": "flyby", "opts": pass_by, "secs": 4.8})
	var last := base.duplicate()
	if ours.is_empty() or CineKit.length_of(String(group[0])) < 40.0:
		last["ship"] = String(group[0])
		seq.append({"shot": "approach", "opts": last, "secs": 4.2})
	else:
		last["ships"] = ours
		seq.append({"shot": "engines", "opts": last, "secs": 4.2})
	return seq


## The opening of a space battle (wave 0).
static func battle_intro(b: Dictionary) -> Array:
	return wave_scenes(b, 0)
