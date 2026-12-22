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
## The clips' marks (1.8 m clone, ztest/clipm; see DropOff): the run's pace
## over the ground and the moment its left boot leaves it, how long a man is
## in the air between the deck and her bay, where his landing clip's boots
## meet the floor and where he comes up out of it, how high his hips are at
## both ends of the jump, and the walk's pace and the moment of it that his
## landing leads into (left boot down ahead of him).
const RUN_V := 4.6
const RUN_OFF := 0.34
const AIR := 0.46
const DOWN_ON := 0.31
const DOWN_GO := 0.47
const HIP_OFF := 0.826
const HIP_ON := 0.84
const WALK_V := 1.85
const WALK_FROM := 0.27
const GRAVITY := 9.8
## They come at a run, and give some of it up as they plant a boot to jump.
const PACE_IN := 4.2
const PACE_OFF := 3.55
const SLOW_IN := 0.25
## How far out from her sill a man's last boot is as he jumps, and how far in
## he comes down.
const JUMP_FROM := 1.15
const JUMP_TO := 0.48
## The order they board in (places of CineLaat.SPOTS): the far side of the
## bay first, the man by the door last. For each place, the point his way to
## it swings by, once he is in (x, z in her space): he lands going straight
## in, and comes to his place from there. (The man by the door goes in and
## comes back round to it, so he ends looking out.)
const ORDER := [6, 3, 5, 7, 4, 1]
const WAYS := {6: Vector2(-0.5, 0.3), 3: Vector2(-0.5, 0.72), 5: Vector2(-0.45, 1.3), 7: Vector2(-0.15, 2.0), 4: Vector2(0.3, 1.7), 1: Vector2(0.2, 0.42)}
const STRAIGHT := 0.5
## Seconds between one man's jump and the next, and the first man's jump.
const EVERY := 0.85
const FIRST := 3.0
## He lands walking: the pace he keeps of his run as his boots come down,
## the pace his steps down the bay average, the least and most time they
## take, and how much of that time he is turning to face the way he rides.
const LAND_V := 2.6
const BAY_V := 1.25
const STEPS_MIN := 0.9
const STEPS_MAX := 1.7
const TURNS := 0.5
## Where we watch from, and what we look at (her own space): off her beam,
## chest high, her door a little right of the middle and the mouth of the
## hangar away to the right.
const WATCH := Vector3(7.9, DECK + 1.2, 0.45)
const WATCH_AT := Vector3(1.44, DECK + 1.24, 1.13)
## How wide of us the men pass as they come in (to our right, to our left).
const PASS := [-1.15, 1.1]
## Where their leader stands on the deck, aft of her door, and the way he
## faces (0 = aft, 90 = out from her side): three quarters to us, open to the
## way the men come.
const BOSS_AT := Vector2(3.0, 2.3)
const BOSS_YAW := 118.0
## His arm, from his left shoulder in his own space (x his left, y up, z
## ahead): out to the men, round, and away to her door at his left.
const WAVE_OUT := Vector3(0.2, 0.2, 0.4)
const WAVE_MID := Vector3(0.4, 0.3, 0.22)
const WAVE_IN := Vector3(0.45, -0.05, 0.08)
## How long after the last man's jump he goes himself, and how long after his
## own boots leave the deck we cut.
const BOSS_AFTER := 0.4
## His way round to the front of her door (he passes in front of the man sat
## in it), and the pace he is at as we cut.
const BOSS_BY := Vector2(2.95, 1.0)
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


## How far a man still has to run, `tau` seconds before he jumps.
static func _run_left(tau: float) -> float:
	if tau <= SLOW_IN:
		return PACE_OFF * tau + (PACE_IN - PACE_OFF) * tau * tau / (2.0 * SLOW_IN)
	return PACE_OFF * SLOW_IN + (PACE_IN - PACE_OFF) * SLOW_IN / 2.0 + PACE_IN * (tau - SLOW_IN)


static func _bezier(a: Vector2, b: Vector2, c: Vector2, u: float) -> Vector2:
	return a.lerp(b, u).lerp(b.lerp(c, u), u)


## Plan the men: who runs when, from where, to which place. Returns the cut.
static func _plan(b: Boarding, party: Array, ship: Node3D) -> float:
	var riders: Array = ship.get_meta("rigs")
	var straps: CineLaat.Straps = ship.get_meta("straps")
	var n := mini(party.size(), CineLaat.SPOTS.size())
	var k := 0
	var last := FIRST - EVERY
	for place in ORDER:
		if place >= n:
			continue
		var lane := 0.42 + 0.3 * float(k % 2)
		var land := Vector2(DOOR_X - JUMP_TO, lane)
		var off := Vector2(land.x + JUMP_FROM + JUMP_TO, lane)
		# They come past us on both sides, in turn.
		var by := Vector2(WATCH.x, WATCH.z + float(PASS[k % 2]))
		var from := off + (by - off) * (9.4 / (by.x - off.x))
		var m := _man(_actor(party[place], ship), place, riders, straps, from, off, land)
		m["t_out"] = FIRST + EVERY * float(k)
		var run := off.distance_to(from)
		m["t_in"] = float(m.t_out) - (SLOW_IN + (run - _run_left(SLOW_IN)) / PACE_IN)
		b.runners.append(m)
		last = float(m.t_out)
		k += 1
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
	b.boss = boss
	return float(boss.t_in) + float(boss.run)


static func _man(rig: TrooperRig, place: int, riders: Array, straps: CineLaat.Straps, from: Vector2, off: Vector2, land: Vector2) -> Dictionary:
	var rider: Node3D = riders[place]
	var to := Vector2(rider.position.x, rider.position.z)
	var m := {"rig": rig, "place": place, "from": from, "off": off, "land": land, "to": to, "by": WAYS.get(place, to), "faces": rider.rotation.y}
	# How long his way down the bay is, and how long he takes over it.
	var length := 0.0
	var was := land
	for i in 32:
		var at := _way(m, float(i + 1) / 32.0)
		length += at.distance_to(was)
		was = at
	m["len"] = length
	m["steps"] = clampf(length / BAY_V, STEPS_MIN, STEPS_MAX)
	# (the pace he lands at: no more than he can lose by the time he is there)
	m["v0"] = minf(LAND_V, 2.6 * length / float(m.steps))
	# (how hard he jumps: his hips are up on her floor's height when he lands)
	m["up"] = (FLOOR_UP + HIP_ON - HIP_OFF + 0.5 * GRAVITY * AIR * AIR) / AIR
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


## Where he is on it `tau` seconds after he landed: [place (x, z), the way
## he faces, how far through his walk's clip he is (seconds)]. He lands at a
## good pace and loses it evenly over his steps.
static func _steps(m: Dictionary, tau: float) -> Array:
	var whole := float(m.steps)
	var length := float(m.len)
	var v0 := float(m.v0)
	var x := clampf(tau, 0.0, whole)
	var a := (3.0 * length - 2.0 * v0 * whole) / (whole * whole)
	var b := (v0 * whole - 2.0 * length) / (whole * whole * whole)
	var gone := v0 * x + a * x * x + b * x * x * x
	var u := clampf(gone / maxf(length, 0.01), 0.0, 1.0)
	var ahead := _way(m, minf(u + 0.03, 1.0)) - _way(m, maxf(u - 0.03, 0.0))
	var yaw := atan2(ahead.x, ahead.y)
	# He turns to face the way he rides over the last of it, with a step
	# more if that is a long way round.
	var round := angle_difference(yaw, float(m.faces))
	var turn := TrooperRig.ease(x, whole * (1.0 - TURNS), whole)
	return [_way(m, u), yaw + round * turn, WALK_FROM + gone / WALK_V + 0.5 * turn * absf(round) / PI]


## One of the runners at the scene's moment b.t.
static func _runner(b: Boarding, m: Dictionary) -> void:
	var t := b.t
	var rig: TrooperRig = m.rig
	var t_out := float(m.t_out)
	var t_land := t_out + AIR
	var t_there := t_land + float(m.steps)
	var off: Vector2 = m.off
	var land: Vector2 = m.land
	var from: Vector2 = m.from
	var way := (off - from).normalized()
	var at := land
	var yaw := atan2(way.x, way.y)
	var stand := DECK
	var single := 0.0           # his rifle in the one hand
	rig.state = TrooperRig.IDLE
	if t < t_out:
		# ---- across the deck at a run
		var tau := t_out - t
		var left := _run_left(tau)
		var pace := PACE_OFF + (PACE_IN - PACE_OFF) * minf(tau / SLOW_IN, 1.0)
		at = off - way * left
		rig.drive_to("run_forward", RUN_OFF - left / RUN_V, pace / RUN_V, 0.0, 0.03)
	elif t < t_land:
		# ---- off his left boot, up and in
		var u := (t - t_out) / AIR
		at = off.lerp(land, u)
		stand = DECK if u < 0.5 else CineLaat.FLOOR
		var t_dn := t_land - DOWN_ON
		if t < t_dn:
			rig.drive_to("jump_loop", t - t_out, 1.0, 0.12)
		else:
			rig.drive_to("jump_down", t - t_dn, 1.0, 0.12)
	else:
		# ---- down on her deck walking, and on down the bay to his place
		stand = CineLaat.FLOOR
		var now := _steps(m, t - t_land)
		at = now[0]
		yaw = lerp_angle(yaw, float(now[1]), TrooperRig.ease(t, t_land, t_land + 0.3))
		if t < t_there:
			var next := _steps(m, t - t_land + 0.02)
			rig.drive_to("walk_forward", float(now[2]), (float(next[2]) - float(now[2])) / 0.02, 0.16, 0.05)
		else:
			rig.drive("hub/unarmed_idle", 1.0, 0.35)
		single = TrooperRig.ease(t, t_there - 0.25, t_there + 0.3)
	# ---- how high he is: his boots on what he stands on, or his hips on their arc
	var X := b.ship.global_transform
	var hips := rig.bone_pos("pelvis").y - rig.global_position.y
	var lift := rig.foot_lift()
	# (At a run both his boots are off the deck between strides: he isn't
	# pulled down onto it then, only kept from going under it.)
	var y := stand - (minf(lift, 0.0) if t < t_out else lift)
	if t >= t_out - 0.03 and t < t_land + 0.04:
		var tau := clampf(t - t_out, 0.0, AIR)
		var arc := DECK + HIP_OFF + float(m.up) * tau - 0.5 * GRAVITY * tau * tau
		var flying := TrooperRig.ease(t, t_out - 0.03, t_out + 0.06) * (1.0 - TrooperRig.ease(t, t_land - 0.04, t_land + 0.04))
		y = lerpf(y, arc - hips, flying)
	rig.position = Vector3(at.x, y, at.y)
	rig.rotation.y = yaw
	rig.one_hand = DropOff.LOW_WAY
	rig.one_hand_w = single
	# ---- a hand up to his strap as he gets there
	var grab := TrooperRig.ease(t, t_there - 0.35, t_there + 0.3)
	if grab > 0.0 and m.has("strap"):
		var straps: CineLaat.Straps = b.ship.get_meta("straps")
		var bar: Array = straps.free_at(m.strap)
		var B := Basis(Vector3.UP, yaw)
		rig.reach_hand("l", X * (bar[0] as Vector3), X.basis * Vector3.UP, X.basis * (B * Vector3(0.85, 0.0, 0.5)), 1.0, grab)


## Their leader on the deck by her door: he calls them on, waves each of
## them past him and in, and his head goes with them.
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
	# His arm comes up as he sees them coming, and stays up until the last
	# of them is by. One sweep of it for each man: out to him as he comes,
	# round and away to the door as he goes by. (And one before any of them
	# is near: come on.)
	var first := float(calls[0])
	var up := TrooperRig.ease(t, first - 2.45, first - 1.95) * (1.0 - TrooperRig.ease(t, float(m.t_in) - 0.42, float(m.t_in) + 0.06))
	var sweep := TrooperRig.ease(t, first - 1.75, first - 1.4) * (1.0 - TrooperRig.ease(t, first - 1.32, first - 0.86))
	for c in calls:
		sweep = maxf(sweep, TrooperRig.ease(t, float(c) - 0.26, float(c) + 0.1) * (1.0 - TrooperRig.ease(t, float(c) + 0.16, float(c) + 0.6)))
	var B := Basis(Vector3.UP, yaw)
	var hand := WAVE_OUT.lerp(WAVE_IN, sweep) + (WAVE_MID - WAVE_OUT.lerp(WAVE_IN, 0.5)) * 4.0 * sweep * (1.0 - sweep)
	# His shoulders go with it, and he looks to the men, then to the door.
	rig.nudge("spine", 0.0, (-7.0 + 19.0 * sweep) * up, 3.0 * sweep * up)
	rig.nudge("chest", 2.0 * up, (-7.0 + 19.0 * sweep) * up, 2.0 * sweep * up)
	rig.nudge("head", 0.0, (-10.0 + 50.0 * sweep) * up)
	var to := rig.bone_pos("l_upper") + X.basis * (B * hand)
	var fingers := (X.basis * (B * Vector3(0.1, 1.0, 0.3).lerp(hand + Vector3(0.0, 0.1, 0.0), TrooperRig.ease(sweep, 0.1, 0.8)))).normalized()
	rig.reach_hand("l", to, fingers, X.basis * (B * Vector3(0.5, -0.8, -0.2)), 0.0, up)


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
	# (his first stride is off his right boot: the left leg comes through)
	rig.drive_to("run_forward", 0.46 + gone / RUN_V, BOSS_V * gone_t / float(m.run) / RUN_V, 0.3, 0.03)
	rig.position = Vector3(at.x, DECK - minf(rig.foot_lift(), 0.0), at.y)
	rig.rotation.y = lerp_angle(deg_to_rad(BOSS_YAW), atan2(ahead.x, ahead.y), TrooperRig.ease(gone_t, 0.0, 0.5))
	rig.one_hand = DropOff.LOW_WAY
	rig.one_hand_w = 1.0 - TrooperRig.ease(gone_t, 0.05, 0.4)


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
	var stride := 0.25 * RUN_V / PACE_IN
	for m in b.runners:
		for k in 7:
			var at := float(m.t_out) - (RUN_OFF - 0.19) * RUN_V / PACE_OFF - stride * float(k)
			if at > float(m.t_in) + 0.3:
				s.sounds.append([at, "step", -15.0 - 0.8 * float(k)])
		s.sounds.append([float(m.t_out) + AIR, "boots_land", -9.0])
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
			s.cam.fov = 38.0
			s.look(PARK + WATCH, PARK + WATCH_AT)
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
