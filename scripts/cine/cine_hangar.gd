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
static func stage(s: CineShot, party: Array, outside := "space", opts := {}) -> Dictionary:
	var info := ShipDecks.build_hangar(s)
	var root: Node3D = info.root
	root.position = Vector3.ZERO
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
	var ship := CineLaat.gunship(party)
	ship.position = PARK
	s.add_child(ship)
	CineKit.throttle(ship, 0.0)
	_outside(s, outside, opts)
	return {"root": root, "ship": ship, "info": info}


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
		dome.material_override = CineKit.shader_mat(RoomDressing.CANYON_SHADER, {"ahead": Vector3(0.0, 0.0, -1.0)})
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


## ---------------------------------------------------------------- the loading scene

## The deck, in the gunship's own space (she stands on it), her door's sill,
## and how high her bay floor is over the deck.
const DECK := -PARK.y
const DOOR_X := 1.34
const FLOOR_UP := CineLaat.FLOOR - DECK
## How each man carries his rifle across the deck, in the order they board
## (Casper, Dec 23: "I want the other troopers to not board with the
## animation like theyre about to shoot, make them board with different
## animations"). Nobody has it up at his shoulder:
##   port   low across his body in both hands, at a sprint
##   trail  in one hand at his side, his other arm swinging: a plain run
const CARRY := ["port", "trail", "trail", "port", "trail", "port", "trail", "port"]
## ... the clip that is, with its marks (1.8 m clone, ztest/clipm): the pace
## he crosses the deck at, the clip's own pace over the ground and how long
## its two strides take, the moments of it his left boot leaves the deck and
## his right boot comes down, how high his hips are at each, how long before
## his last stride he shortens his steps, and how far out from her sill that
## boot is and how far in the other lands.
const CARRIES := {
	"port": {"clip": "sprint_forward", "pace": 5.3, "v": 6.75, "cycle": 0.5, "off": 0.33, "on": 0.45, "hip_off": 0.814, "hip_on": 0.829, "slow": 0.35, "from": 1.42, "to": 0.52},
	"trail": {"clip": "act/run", "pace": 4.3, "v": 4.0, "cycle": 0.7, "off": 0.41, "on": 0.61, "hip_off": 0.883, "hip_on": 0.857, "slow": 0.25, "from": 1.4, "to": 0.48},
}
## They don't jump with both feet: each bounds up into her in his stride,
## off his left boot on the deck and onto his right in her bay. How long
## that stride is in the air, and how fast his knee drives up as he leaves
## the deck (against the clip's even pace; it hangs in the middle, and the
## boot is going back under him at the pace of the deck as it comes down).
const AIR := 0.5
const GRAVITY := 9.8
const KNEE := 1.8
## In her bay he walks (act/walk: his arms his own, the rifle hanging in the
## one hand): the clip's pace over the ground, how long its two steps take,
## and the moment of it his right boot is down ahead of him, as he lands.
const WALK := "act/walk"
const WALK_V := 1.72
const WALK_CYCLE := 1.02
const WALK_ON := 0.87
## The order they board in (places of CineLaat.SPOTS): the far side of the
## bay first, the man by the door last. For each place, the point his way to
## it swings by, once he is in (x, z in her space): he lands going straight
## in (STRAIGHT), and comes to his place from there. (The man by the door
## goes in and comes back round to it, so he ends looking out.)
const ORDER := [6, 3, 5, 7, 4, 1]
const WAYS := {6: Vector2(-0.5, 0.3), 3: Vector2(-0.5, 0.72), 5: Vector2(-0.32, 1.42), 7: Vector2(0.02, 2.22), 4: Vector2(0.3, 1.7), 1: Vector2(0.2, 0.42)}
const STRAIGHT := 0.5
## Seconds between one man's jump and the next (no two gaps alike: each is
## this much more or less), and the first man's jump.
const EVERY := 0.85
const GAPS := [0.0, -0.06, 0.09, -0.08, 0.05, 0.0, -0.05, 0.07]
const FIRST := 3.0
## Getting into his place (Casper: "less clicky about getting into position,
## make it a smooth transition"). Nothing happens all at once, and nothing
## stops dead:
##   - he lands still going (LAND_V), is down to a walk (WALK_PACE) within
##     EASE_T, keeps that, and stops over one last step (STOP_T);
##   - his heading is not tied to the line he walks. He faces the way he
##     goes until he is TURN_AT short of his place and the way he rides from
##     there, and that is evened out over TURN_H seconds either side (up
##     to TURN_LONG times that for a man who comes right about, TURN_FULL
##     and more): he starts to come round a step before he is there, backs
##     the last of it into his place, and is round a moment after. His
##     boots step round with him (a step for half a turn about);
##   - his head goes round first (HEAD_LEADS degrees);
##   - the rifle of a man who had it in both hands is in the one within
##     HANG_T of his landing, well before he gets there;
##   - he stands easy once he is most of the way round, and his hand goes
##     up to his strap over GRAB_T, getting there GRAB_AFTER after he is.
##     It goes up in front of him (GRAB_HUNG, by GRAB_VIA, to the bar).
const LAND_V := 2.6
const WALK_PACE := 1.15
const EASE_T := 0.55
const STOP_T := 0.4
const TURN_AT := 0.12
const TURN_H := 0.62
const TURN_FULL := 0.6 * PI
const TURN_LONG := 1.4
const HEAD_LEADS := 26.0
const HANG_T := 0.5
const SETTLE := 0.5
const GRAB_T := 0.85
const GRAB_AFTER := 0.2
const GRAB_HUNG := Vector3(0.1, -0.56, 0.06)
const GRAB_VIA := Vector3(0.06, -0.2, 0.4)
const GRAB_IN := 0.3
## Where we watch from, and what we look at (her own space): off her beam,
## chest high, her door a little right of the middle and the mouth of the
## hangar away to the right.
const WATCH := Vector3(7.9, DECK + 1.2, 0.45)
const WATCH_AT := Vector3(1.44, DECK + 1.24, 1.13)
const WATCH_FOV := 38.0
## We open closer, on their leader (between the two ways the men come past
## us), and swing to her door as his arm goes out at it: when.
const OPEN := Vector3(5.6, DECK + 1.3, 0.5)
const OPEN_AT := Vector3(2.3, DECK + 1.3, 2.55)
const OPEN_FOV := 30.0
const OPEN_T := [1.75, 3.0]
## How wide of us the men pass as they come in (to our right, to our left).
const PASS := [-1.15, 1.1]
## Where their leader stands on the deck, by her side aft of her door, and
## the way he faces (0 = aft, 90 = out from her side): to the men as they
## come across the deck, her door ahead of him to his left.
const BOSS_AT := Vector2(2.35, 2.95)
const BOSS_YAW := 128.0
## "Go, go, go!" (Casper, Dec 23: "standing there and pointing at the LAAT,
## bringing his arm back and stretching his hand out to give direction
## again"). What he points at: the middle of her door, chest high (her own
## space), and how far over it his arm goes (a rise over a run): the way a
## man points over heads, his hand as high as his helmet.
const GO_AT := Vector3(DOOR_X + 0.15, DECK + 1.45, 0.75)
const GO_RISE := 0.55
## His left arm drawn back: where the hand is from that shoulder, in his own
## space (x his left, y up, z ahead): up by his ear, the forearm upright and
## the elbow out toward the door. And how much further back it goes in the
## moment before he throws it out (a wind-up), and how long that takes.
const GO_BACK := Vector3(0.12, 0.27, 0.0)
const GO_WIND := Vector3(0.0, 0.025, -0.05)
const GO_WIND_T := 0.16
## His arm out: how far from his shoulder the palm is (not quite straight).
const GO_REACH := 0.585
## The hand goes out over the top, like a throw, and comes back underneath:
## how far off the straight line between the two it passes.
const GO_OVER := 0.1
const GO_UNDER := -0.04
## One "go": how long the arm takes out, how long it points, how long back.
const GO_OUT_T := 0.24
const GO_HOLD := 0.2
const GO_BACK_T := 0.32
## His shoulders start each one, this long before his hand does.
const GO_LEAD := 0.08
## No two alike: how far back the arm comes before each (1 = all the way).
const GO_DEEP := [1.0, 0.8, 1.0, 0.62, 0.92, 0.72, 1.0, 0.8, 0.95]
## The first one is for all of them, this long before the first man's own.
const GO_FIRST := 0.85
## How long after the last man's jump he goes himself, and how long after his
## own boots leave the deck we cut.
const BOSS_AFTER := 0.4
## His way round to the front of her door (he passes in front of the man sat
## in it), and the pace he is at as we cut.
const BOSS_BY := Vector2(2.85, 1.5)
const BOSS_TO := Vector2(2.2, 0.45)
const BOSS_V := 3.2
## After the cut: how long until she is gone, when she moves off, how high
## she lifts first (her engines pass under the top of the mouth with half a
## metre to spare), and where we watch her go from (the hangar's own space:
## low by the back wall, off her starboard quarter).
const AWAY := 5.6
const GO := 2.2
const RISE := 0.9
const LEAVE := Vector3(8.4, 1.35, 6.4)


## One of the scenes' clocks: where each man is and what he plays at any
## moment comes off it, in the gunship's own space.
class Boarding extends Node3D:
	var ship: Node3D
	var t := 0.0
	var until := 0.0          ## the cut: after it the men are aboard, as the ride has them
	var boss := {}            ## their leader (a runner too, once the others are in)
	var runners: Array = []   ## see CineHangar._plan
	var riders: Array = []    ## the gunship's own men, hidden until the cut

	func _init() -> void:
		process_priority = 9      # after the men's clips, before the straps

	func _process(_delta: float) -> void:
		var cut := t >= until
		for r in riders:
			(r as Node3D).visible = cut
		var straps: CineLaat.Straps = ship.get_meta("straps")
		for h in straps.holds:
			h["free"] = not cut
		if not boss.is_empty():
			(boss.rig as Node3D).visible = not cut
		for m in runners:
			(m.rig as Node3D).visible = not cut and t >= float(m.t_in)
		if cut:
			return
		for m in runners:
			if t >= float(m.t_in):
				CineHangar._runner(self, m)
		if not boss.is_empty():
			if t < float(boss.t_in):
				CineHangar._boss(self)
			else:
				CineHangar._boss_goes(self)


## A man of the party for the deck: he plays clips, where the gunship's own
## men are posed.
static func _actor(t: Dictionary, ship: Node3D) -> TrooperRig:
	var rig := TrooperRig.create(CineLaat.CLONE, Color.WHITE, TrooperRig.look_for(t))
	rig.anim_set = "loco"
	rig.head_free = 0.0
	for mi in rig.find_children("*", "MeshInstance3D", true, false):
		(mi as MeshInstance3D).extra_cull_margin = 1.5
	ship.add_child(rig)
	return rig


## How far a man still has to run, `tau` seconds before his last stride.
static func _run_left(m: Dictionary, tau: float) -> float:
	var pace := float(m.how.pace)
	var off := float(m.pace_off)
	var slow := float(m.how.slow)
	if tau <= slow:
		return off * tau + (pace - off) * tau * tau / (2.0 * slow)
	return off * slow + (pace - off) * slow / 2.0 + pace * (tau - slow)


static func _bezier(a: Vector2, b: Vector2, c: Vector2, u: float) -> Vector2:
	return a.lerp(b, u).lerp(b.lerp(c, u), u)


## Plan the men: who runs when, from where, to which place. Returns the cut.
static func _plan(b: Boarding, party: Array, ship: Node3D) -> float:
	var riders: Array = ship.get_meta("rigs")
	var straps: CineLaat.Straps = ship.get_meta("straps")
	var n := mini(party.size(), CineLaat.SPOTS.size())
	var k := 0
	var t_out := FIRST
	var last := FIRST - EVERY
	for place in ORDER:
		if place >= n:
			continue
		var how: Dictionary = CARRIES[CARRY[k % CARRY.size()]]
		var lane := 0.42 + 0.3 * float(k % 2)
		var land := Vector2(DOOR_X - float(how.to), lane)
		var off := Vector2(land.x + float(how.from) + float(how.to), lane)
		# They come past us on both sides, in turn.
		var by := Vector2(WATCH.x, WATCH.z + float(PASS[k % 2]))
		var from := off + (by - off) * (9.4 / (by.x - off.x))
		var m := _man(_actor(party[place], ship), place, riders, straps, from, off, land, how)
		m["held"] = CARRY[k % CARRY.size()]
		m["t_out"] = t_out
		var run := off.distance_to(from)
		m["t_in"] = t_out - (float(how.slow) + (run - _run_left(m, float(how.slow))) / float(how.pace))
		b.runners.append(m)
		last = t_out
		k += 1
		t_out += EVERY + float(GAPS[k % GAPS.size()])
	# Their leader goes after the last of them, from where he stands: round
	# to the front of her door at a run. We cut as he gets there.
	var boss := {"rig": _actor(party[0], ship), "t_in": last + BOSS_AFTER, "calls": []}
	var length := 0.0
	var was := BOSS_AT
	for i in 32:
		var at := _bezier(BOSS_AT, BOSS_BY, BOSS_TO, float(i + 1) / 32.0)
		length += at.distance_to(was)
		was = at
	boss["len"] = length
	# (from a stand: he gets up to his pace evenly over the few strides he has)
	boss["run"] = 2.0 * length / BOSS_V
	for m in b.runners:
		(boss.calls as Array).append(float(m.t_out) - 0.12)
	if not (boss.calls as Array).is_empty():
		(boss.calls as Array).push_front(float(boss.calls[0]) - GO_FIRST)
	b.boss = boss
	return float(boss.t_in) + float(boss.run)


static func _man(rig: TrooperRig, place: int, riders: Array, straps: CineLaat.Straps, from: Vector2, off: Vector2, land: Vector2, how: Dictionary) -> Dictionary:
	var rider: Node3D = riders[place]
	var to := Vector2(rider.position.x, rider.position.z)
	var m := {"rig": rig, "place": place, "from": from, "off": off, "land": land, "to": to, "by": WAYS.get(place, to), "faces": rider.rotation.y, "how": how}
	m["pace_off"] = (float(how.from) + float(how.to)) / AIR
	m["yaw_in"] = atan2(off.x - from.x, off.y - from.y)
	# (how hard he pushes off: his hips are up on her floor's height as his
	# boot comes down in her)
	m["up"] = (FLOOR_UP + float(how.hip_on) - float(how.hip_off) + 0.5 * GRAVITY * AIR * AIR) / AIR
	# How long his way down the bay is, and how he paces it: the walk he
	# comes down to is slower if he has not far to go.
	var length := 0.0
	var was := land
	for i in 48:
		var at := _way(m, float(i + 1) / 48.0)
		length += at.distance_to(was)
		was = at
	m["len"] = length
	var pace := WALK_PACE
	if 0.5 * (LAND_V + pace) * EASE_T + 0.5 * pace * STOP_T > length:
		pace = maxf((length - 0.5 * LAND_V * EASE_T) / (0.5 * EASE_T + 0.5 * STOP_T), 0.3)
	m["walk"] = pace
	m["cruise"] = maxf(length - 0.5 * (LAND_V + pace) * EASE_T - 0.5 * pace * STOP_T, 0.0) / pace
	m["steps"] = EASE_T + float(m.cruise) + STOP_T
	# His heading, 30 times a second from a moment before he lands: the way he
	# ran in, the way he goes down the bay, then the way he rides, evened out
	# over time (see TURN_H). A man who has to come right about is given longer.
	var raw := PackedFloat32Array()
	var first := Vector2(-1.0, 0.0)
	var about := absf(angle_difference(atan2(first.x, first.y), float(m.faces)))
	var half_t := TURN_H * clampf(about / TURN_FULL, 1.0, TURN_LONG)
	m["turn_h"] = half_t
	var n := int((float(m.steps) + 3.0 * half_t) * 30.0) + 2
	for i in n:
		var tau := -half_t + float(i) / 30.0
		var want := float(m.faces)
		if tau < 0.0:
			want = float(m.yaw_in)
		elif tau < float(m.steps) and length - _gone(m, tau) > TURN_AT:
			var u := _gone(m, tau) / length
			var ahead := _way(m, minf(u + 0.02, 1.0)) - _way(m, maxf(u - 0.02, 0.0))
			want = atan2(ahead.x, ahead.y)
		# (the short way round from where he was facing)
		raw.append(want if i == 0 else raw[i - 1] + angle_difference(raw[i - 1], want))
	var heads := PackedFloat32Array()
	var half := int(half_t * 30.0)
	for i in n:
		var sum := 0.0
		var weight := 0.0
		for j in range(-half, half + 1):
			var w := 1.0 - absf(float(j)) / float(half + 1)
			sum += raw[clampi(i + j, 0, n - 1)] * w
			weight += w
		heads.append(sum / weight)
	m["heads"] = heads
	m["round"] = raw[n - 1] - raw[0]
	for h in straps.holds:
		if int(h.get("spot", -1)) == place:
			m["strap"] = h
	return m


## His way down the bay, from where he lands (u = 0) to his place (1).
static func _way(m: Dictionary, u: float) -> Vector2:
	var a: Vector2 = m.land
	var b: Vector2 = a + Vector2(-STRAIGHT, 0.0)
	var c: Vector2 = m.by
	var d: Vector2 = m.to
	var v := 1.0 - u
	return a * (v * v * v) + b * (3.0 * v * v * u) + c * (3.0 * v * u * u) + d * (u * u * u)


## The way he faces, `tau` seconds after he landed.
static func _heading(m: Dictionary, tau: float) -> float:
	var heads: PackedFloat32Array = m.heads
	var x := clampf((tau + float(m.turn_h)) * 30.0, 0.0, float(heads.size() - 1) - 0.001)
	return lerpf(heads[int(x)], heads[int(x) + 1], x - floorf(x))


## How far along his way he is, `tau` seconds after he landed: he comes
## down from the pace he lands at to a walk, keeps it, and stops over a last
## step.
static func _gone(m: Dictionary, tau: float) -> float:
	var pace := float(m.walk)
	var cruise := float(m.cruise)
	var x := clampf(tau, 0.0, float(m.steps))
	# (the integral of ease(): 2.5 u4 - 3 u5 + u6)
	var u := minf(x / EASE_T, 1.0)
	var gone := pace * minf(x, EASE_T) + (LAND_V - pace) * EASE_T * (u - (2.5 * u * u * u * u - 3.0 * u * u * u * u * u + u * u * u * u * u * u))
	if x > EASE_T:
		gone += pace * minf(x - EASE_T, cruise)
	if x > EASE_T + cruise:
		var w := (x - EASE_T - cruise) / STOP_T
		gone += pace * STOP_T * (w - (2.5 * w * w * w * w - 3.0 * w * w * w * w * w + w * w * w * w * w * w))
	return gone


## Where he is on it then: [place (x, z), how far he has come (metres)].
static func _steps(m: Dictionary, tau: float) -> Array:
	var gone := _gone(m, tau)
	return [_way(m, clampf(gone / maxf(float(m.len), 0.01), 0.0, 1.0)), gone]


## One of the runners at the scene's moment b.t.
static func _runner(b: Boarding, m: Dictionary) -> void:
	var t := b.t
	var rig: TrooperRig = m.rig
	var how: Dictionary = m.how
	var clip := String(how.clip)
	var trail := String(m.held) == "trail"
	var t_out := float(m.t_out)
	var t_land := t_out + AIR
	var t_there := t_land + float(m.steps)
	# (how far round he comes to face the way he rides, when he starts to,
	# and when he is round: a small turn is over sooner)
	var round := float(m.round)
	var much := clampf(absf(round) / (0.5 * PI), 0.0, 1.0)
	var turn_h := float(m.turn_h)
	var t_round := t_there - turn_h
	var t_set := t_there + turn_h * much
	var off: Vector2 = m.off
	var land: Vector2 = m.land
	var from: Vector2 = m.from
	var way := (off - from).normalized()
	var at := land
	var yaw := atan2(way.x, way.y)
	var stand := DECK
	rig.state = TrooperRig.IDLE
	if t < t_out:
		# ---- across the deck at a run
		var tau := t_out - t
		var left := _run_left(m, tau)
		var pace := float(m.pace_off) + (float(how.pace) - float(m.pace_off)) * minf(tau / float(how.slow), 1.0)
		at = off - way * left
		rig.drive_to(clip, float(how.off) - left / float(how.v), pace / float(how.v), 0.0, 0.03)
	elif t < t_land:
		# ---- off his left boot and up into her, in his stride: it is a long
		# one, so his legs take their time over it
		var u := (t - t_out) / AIR
		at = off.lerp(land, u)
		stand = DECK if u < 0.5 else CineLaat.FLOOR
		# (his knee drives up as he leaves the deck, and hangs there)
		var span := float(how.on) - float(how.off)
		var s0 := KNEE
		var s1 := float(m.pace_off) / float(how.v) * AIR / span
		var h := s0 * (u * u * u - 2.0 * u * u + u) + (3.0 * u * u - 2.0 * u * u * u) + s1 * (u * u * u - u * u)
		var dh := s0 * (3.0 * u * u - 4.0 * u + 1.0) + 6.0 * u * (1.0 - u) + s1 * (3.0 * u * u - 2.0 * u)
		rig.drive_to(clip, float(how.off) + span * h, span * dh / AIR, 0.0, 0.03)
	else:
		# ---- his right boot comes down on her deck and he walks on down the
		# bay, losing his pace, and steps round to face the way he rides
		stand = CineLaat.FLOOR
		var now := _steps(m, t - t_land)
		at = now[0]
		if t < t_there + 0.45 * turn_h * much:
			# (his boots: the ground he covers, and a step for half a turn about)
			var turned := absf(_heading(m, t - t_land) - _heading(m, 0.0)) / PI * 0.5 * WALK_CYCLE
			var soon := absf(_heading(m, t - t_land + 0.02) - _heading(m, 0.0)) / PI * 0.5 * WALK_CYCLE
			rig.drive_to(WALK, WALK_ON + float(now[1]) / WALK_V + turned, (_gone(m, t - t_land + 0.02) - float(now[1])) / 0.02 / WALK_V + (soon - turned) / 0.02, 0.26, 0.05)
		else:
			rig.drive_to("hub/unarmed_idle", t + 1.9 * float(m.place), 1.0, SETTLE, 0.3)
	# ---- how high he is: his boots on what he stands on, or his hips on their arc
	var X := b.ship.global_transform
	var hips := rig.bone_pos("pelvis").y - rig.global_position.y
	var lift := rig.foot_lift()
	# (At a run both his boots are off the deck between strides: he isn't
	# pulled down onto it then, only kept from going under it.)
	var y := stand - (minf(lift, 0.0) if t < t_out else lift)
	if t >= t_out - 0.03 and t < t_land + 0.04:
		var tau := clampf(t - t_out, 0.0, AIR)
		var arc := DECK + float(how.hip_off) + float(m.up) * tau - 0.5 * GRAVITY * tau * tau
		var flying := TrooperRig.ease(t, t_out - 0.03, t_out + 0.06) * (1.0 - TrooperRig.ease(t, t_land - 0.04, t_land + 0.04))
		y = lerpf(y, arc - hips, flying)
	# ---- the way he faces: he comes down a little across her, and is on his
	# way within a step
	if t >= t_land - turn_h:
		yaw = _heading(m, t - t_land)
	rig.position = Vector3(at.x, y, at.y)
	rig.rotation.y = yaw
	# ---- his rifle. Trailed, it is in the one hand all the way: its muzzle
	# down beside him, swinging with his arm as he runs, and hanging as he
	# walks. The others have it in both hands until they are in her.
	var hang := TrooperRig.ease(t, t_land + 0.05, t_land + 0.05 + HANG_T)
	if trail:
		var reach := rig.global_transform.basis.inverse() * (rig.bone_pos("r_hand") - rig.bone_pos("r_upper"))
		rig.one_hand = (DropOff.TRAIL + Vector3(0.0, 0.0, DropOff.TRAIL_SWING * reach.z)).lerp(DropOff.LOW_WAY, hang)
		rig.one_hand_w = 1.0
	else:
		rig.one_hand = DropOff.LOW_WAY
		rig.one_hand_w = hang
	# ---- his body gives as his boot comes down in her, and his head goes
	# round ahead of him as he turns
	var gives := TrooperRig.ease(t, t_land - 0.06, t_land + 0.1) * (1.0 - TrooperRig.ease(t, t_land + 0.12, t_land + 0.55))
	if gives > 0.0:
		rig.nudge("spine", 6.0 * gives)
		rig.nudge("chest", 4.0 * gives)
	var leads := TrooperRig.ease(t, t_round - 0.25, t_round + 0.2) * (1.0 - TrooperRig.ease(t, t_there - 0.15, t_set - 0.05))
	if leads > 0.0:
		rig.nudge("head", 0.0, HEAD_LEADS * leads * clampf(round / (0.5 * PI), -1.0, 1.0))
	# ---- a hand up to his strap as he comes round
	var t_grab := t_set + GRAB_AFTER
	var grab := TrooperRig.ease(t, t_grab - GRAB_T, t_grab)
	if grab > 0.0 and m.has("strap"):
		var straps: CineLaat.Straps = b.ship.get_meta("straps")
		var bar: Array = straps.free_at(m.strap)
		var B := Basis(Vector3.UP, yaw)
		# (It comes up in front of him, past his chest, and not out sideways:
		# from where it hung, by GRAB_VIA off his shoulder, to the bar.)
		var shoulder := rig.bone_pos("l_upper")
		var hung := shoulder + X.basis * (B * GRAB_HUNG)
		var via := shoulder + X.basis * (B * GRAB_VIA)
		var hand := hung.lerp(via, grab).lerp(via.lerp(X * (bar[0] as Vector3), grab), grab)
		var elbow := Vector3(0.3, -0.8, 0.35).lerp(Vector3(0.85, 0.0, 0.5), grab)
		rig.reach_hand("l", hand, X.basis * Vector3.UP, X.basis * (B * elbow), 1.0, TrooperRig.ease(grab, 0.0, GRAB_IN))


## How far out his arm is at a moment (0 drawn back, 1 pointing): once for
## all of them, then once for each man, just as he gets to her. Between two
## he does not always bring it all the way back (GO_DEEP).
static func _go(calls: Array, t: float) -> float:
	var u := 0.0
	var deep := 1.0
	for k in calls.size():
		var c := float(calls[k])
		u = maxf(u, TrooperRig.ease(t, c - GO_OUT_T, c) * (1.0 - TrooperRig.ease(t, c + GO_HOLD, c + GO_HOLD + GO_BACK_T)))
		# (which one is next is settled while the arm is all the way out)
		if k > 0 and t > float(calls[k - 1]) + 0.5 * GO_HOLD:
			deep = float(GO_DEEP[k % GO_DEEP.size()])
	return lerpf(1.0 - deep, 1.0, u)


## The wind-up: 1 in the moment before a throw, 0 the rest of the time.
static func _wind(calls: Array, t: float) -> float:
	var w := 0.0
	for c: float in calls:
		var a := c - GO_OUT_T
		w = maxf(w, TrooperRig.ease(t, a - GO_WIND_T, a) * (1.0 - TrooperRig.ease(t, a, a + 0.5 * GO_OUT_T)))
	return w


## Where a runner is at a moment (x, z in her space), from the far side of
## the deck to her bay.
static func _where(m: Dictionary, t: float) -> Vector2:
	var off: Vector2 = m.off
	var t_out := float(m.t_out)
	if t < t_out:
		return off - ((off - (m.from as Vector2)).normalized()) * _run_left(m, t_out - t)
	if t < t_out + AIR:
		return off.lerp(m.land, (t - t_out) / AIR)
	return _steps(m, t - t_out - AIR)[0]


## Who their leader is watching at a moment: the way to the man about to
## board (x, z in her space, from where he stands). His eyes go to the next
## man as each one jumps.
static func _watched(b: Boarding, t: float) -> Vector2:
	var to := Vector2.ZERO
	var w := 0.0
	for m in b.runners:
		# (each man has his eyes from the jump of the man before to his own)
		var mine := TrooperRig.ease(t, float(m.t_out) - EVERY - 0.1, float(m.t_out) - EVERY + 0.25) if m != b.runners[0] else 1.0
		var gone := TrooperRig.ease(t, float(m.t_out) - 0.1, float(m.t_out) + 0.25) if m != b.runners[b.runners.size() - 1] else 0.0
		var k := mine * (1.0 - gone)
		to += (_where(m, maxf(t, float(m.t_in))) - BOSS_AT) * k
		w += k
	return to / maxf(w, 0.001)


## Their leader on the deck by her door, whoever he is: he points them into
## her, draws his arm back by his ear and throws it out again for each man.
## His shoulders turn into each throw and lead it, and he watches each man
## in: his head follows them from the deck to her door.
static func _boss(b: Boarding) -> void:
	var t := b.t
	var m := b.boss
	var rig: TrooperRig = m.rig
	var X := b.ship.global_transform
	rig.state = TrooperRig.IDLE
	rig.drive_to("hub/unarmed_idle", t + 1.3, 1.0, 0.3, 0.2)
	var yaw := deg_to_rad(BOSS_YAW)
	rig.position = Vector3(BOSS_AT.x, DECK - rig.foot_lift(), BOSS_AT.y)
	rig.rotation.y = yaw
	rig.one_hand = DropOff.LOW_WAY
	rig.one_hand_w = 1.0
	var calls: Array = m.calls
	if calls.is_empty():
		return
	var first := float(calls[0])
	var last := float(calls[calls.size() - 1])
	# His arm comes up as he sees them coming, and down as he goes himself.
	var up := TrooperRig.ease(t, first - GO_OUT_T - 0.7, first - GO_OUT_T - 0.15) * (1.0 - TrooperRig.ease(t, last + GO_HOLD, float(m.t_in) + 0.1))
	var u := _go(calls, t)
	var going := _go(calls, t + 0.012) >= u
	var lead := _go(calls, t + GO_LEAD)
	var wind := _wind(calls, t + GO_LEAD)
	# His eyes: on the man coming (to his left is +).
	var seen := _watched(b, t)
	var look := clampf(rad_to_deg(angle_difference(yaw, atan2(seen.x, seen.y))), -50.0, 70.0) * up
	# His body: back and round to his right as he winds up, round to his
	# left and into it as his arm goes out.
	var turn := (-5.0 - 6.0 * wind + 19.0 * lead) * up
	rig.nudge("spine", (-1.0 - 2.0 * wind + 4.0 * lead) * up, 0.45 * turn, 2.0 * lead * up)
	rig.nudge("chest", (-1.0 - 2.0 * wind + 5.0 * lead) * up, 0.55 * turn, 3.0 * lead * up)
	rig.nudge("head", 0.0, 0.8 * look - 0.6 * turn)
	var B := X.basis * Basis(Vector3.UP, yaw)
	var sh := rig.bone_pos("l_upper")
	var to: Vector3 = X * GO_AT - sh
	var flat := Vector3(to.x, 0.0, to.z).normalized()
	var way := (flat + Vector3.UP * GO_RISE).normalized()
	var inward := flat.cross(Vector3.UP)       # (to the right of the way he points)
	var back := sh + B * (GO_BACK + GO_WIND * wind)
	var out := sh + way * GO_REACH
	var hand := back.lerp(out, u) + Vector3.UP * ((GO_OVER if going else GO_UNDER) * 4.0 * u * (1.0 - u))
	# The hand is open and flat the whole way: drawn back, its fingers are up
	# and laid back a little, its palm to the door; thrown out, its fingers
	# are at the door and its palm down and a little in.
	var snap := TrooperRig.ease(u, 0.15, 0.9)
	var fingers := (Vector3.UP - flat * (0.3 + 0.25 * wind) + inward * 0.1).lerp(way, snap).normalized()
	var palm := (flat + inward * 0.45).lerp(Vector3.DOWN + inward * 0.45 + flat * 0.25, snap).normalized()
	# (his elbow: out toward the door and level with his shoulder as he draws
	# back, under his arm as it straightens)
	var elbow := Vector3(0.75, -0.2, 0.35).lerp(Vector3(0.25, -1.0, -0.2), TrooperRig.ease(u, 0.0, 0.8))
	rig.lay_hand("l", hand, fingers, palm, elbow, -0.3, -1.0, up)


## ... and goes himself: his arm comes down, he turns to her and runs.
static func _boss_goes(b: Boarding) -> void:
	var m := b.boss
	var rig: TrooperRig = m.rig
	var gone_t := clampf(b.t - float(m.t_in), 0.0, float(m.run))
	var gone := 0.5 * BOSS_V / float(m.run) * gone_t * gone_t
	var u := gone / float(m.len)
	var at := _bezier(BOSS_AT, BOSS_BY, BOSS_TO, u)
	var ahead := _bezier(BOSS_AT, BOSS_BY, BOSS_TO, minf(u + 0.03, 1.0)) - _bezier(BOSS_AT, BOSS_BY, BOSS_TO, maxf(u - 0.03, 0.0))
	rig.state = TrooperRig.IDLE
	# (a plain run, his rifle in the hand it hangs in. His first stride is
	# off his right boot: the left leg comes through.)
	var run: Dictionary = CARRIES["trail"]
	rig.drive_to(String(run.clip), gone / float(run.v), BOSS_V * gone_t / float(m.run) / float(run.v), 0.3, 0.03)
	rig.position = Vector3(at.x, DECK - minf(rig.foot_lift(), 0.0), at.y)
	rig.rotation.y = lerp_angle(deg_to_rad(BOSS_YAW), atan2(ahead.x, ahead.y), TrooperRig.ease(gone_t, 0.0, 0.5))
	var reach := rig.global_transform.basis.inverse() * (rig.bone_pos("r_hand") - rig.bone_pos("r_upper"))
	rig.one_hand = DropOff.LOW_WAY.lerp(DropOff.TRAIL + Vector3(0.0, 0.0, DropOff.TRAIL_SWING * reach.z), TrooperRig.ease(gone_t, 0.0, 0.4))
	rig.one_hand_w = 1.0


## The loading scene. opts: party (troopers, most senior first), outside
## ("space" or "canyon").
static func embark(opts := {}) -> CineShot:
	var s := CineShot.new()
	s.holds = false
	var party: Array = opts.get("party", [])
	var st := stage(s, party, String(opts.get("outside", "space")), opts)
	var ship: Node3D = st.ship
	# (the cart that fuels her is out of the men's way, by the wall)
	var cart: Node3D = (st.root as Node3D).find_child("FuelCart", false, false)
	if cart != null:
		cart.position = Vector3(8.4, 0.0, -9.2)
		cart.rotation.y = 0.25
	var b := Boarding.new()
	b.ship = ship
	var riders: Array = ship.get_meta("rigs")
	for i in riders.size():
		if i != 2:
			b.riders.append(riders[i])
	var cut := 1.0
	if not party.is_empty():
		cut = _plan(b, party, ship)
	b.until = cut
	ship.add_child(b)
	ship.move_child(b, (ship.get_meta("straps") as Node).get_index())
	s.length = cut + AWAY
	var engines := []
	for e in ship.get_children():
		if "engine" in String(e.name):
			engines.append(e)
	# Boots: each man's last strides across the deck (a stride every
	# quarter second or so at their pace), and his landing in her bay.
	for m in b.runners:
		var how: Dictionary = m.how
		var stride := 0.5 * float(how.cycle) * float(how.v) / float(how.pace)
		for k in 7:
			var at := float(m.t_out) - 0.3 * float(how.cycle) * float(how.v) / float(m.pace_off) - stride * float(k)
			if at > float(m.t_in) + 0.3:
				s.sounds.append([at, "step", -15.0 - 0.8 * float(k)])
		s.sounds.append([float(m.t_out) + AIR, "boots_land", -11.0])
	if not b.boss.is_empty():
		for k in 3:
			s.sounds.append([cut - 0.12 - 0.3 * float(k), "step", -15.0])
	s.sounds.append([cut + 0.15, "gunship_ride", -8.0])
	s.sounds.append([cut + GO - 0.3, "laat_pass", -4.0])
	s.step(func(t: float, _dt: float):
		b.t = t
		var tb := t - cut
		for e in engines:
			(e as Node3D).visible = tb > 0.0
			for part in (e as Node).get_children():
				var mat := (part as MeshInstance3D).material_override as ShaderMaterial
				if mat:
					mat.set_shader_parameter("power", 0.75 * TrooperRig.ease(tb, 0.1, 1.3) + 0.25 * TrooperRig.ease(tb, GO, GO + 1.0))
		if tb < 0.0:
			var back := TrooperRig.ease(t, float(OPEN_T[0]), float(OPEN_T[1]))
			s.cam.fov = lerpf(OPEN_FOV, WATCH_FOV, back)
			s.look(PARK + OPEN.lerp(WATCH, back), PARK + OPEN_AT.lerp(WATCH_AT, back))
			return
		# ---- she lifts off her blocks, and goes out through the mouth
		var go := maxf(tb - GO, 0.0)
		var up := TrooperRig.ease(tb, 0.8, GO + 0.5)
		var run := 4.2 * go * go * TrooperRig.ease(go, 0.0, 0.8)
		var hover := up * (1.0 - TrooperRig.ease(go, 0.2, 1.2))
		ship.position = PARK + Vector3(-PARK.x * TrooperRig.ease(go, 0.0, 1.7) + 0.05 * sin(tb * 1.9) * hover,
			RISE * up + 0.04 * sin(tb * 2.6 + 1.0) * hover + 0.55 * maxf(go - 1.8, 0.0) * maxf(go - 1.8, 0.0), -run)
		ship.rotation = Vector3(deg_to_rad(-5.0 * TrooperRig.ease(go, 0.0, 0.8) * (1.0 - 0.6 * TrooperRig.ease(go, 1.4, 3.0)) + 0.7 * sin(tb * 2.2) * hover),
			0.0, deg_to_rad(1.1 * sin(tb * 1.7 + 0.5) * hover))
		s.shake = 0.1 * TrooperRig.ease(tb, 0.3, 1.2) * (1.0 - TrooperRig.ease(go, 0.6, 2.2))
		s.cam.fov = 50.0
		var aim := (ship.position + Vector3(0.0, 0.6, 0.0)).lerp(Vector3(0.0, 3.3, ShipDecks.HG_FRONT), TrooperRig.ease(go, 0.5, 2.6))
		s.look(LEAVE + Vector3(-0.5, 0.1, -0.4) * TrooperRig.ease(tb, 0.0, AWAY), aim))
	return s
