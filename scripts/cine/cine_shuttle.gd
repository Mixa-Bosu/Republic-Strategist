class_name CineShuttle
extends RefCounted
## The attack shuttle's scenes (v0.119). Casper, Dec 22: "once you select
## your detachment the alarms will start blaring with the lights in the
## hangar, we cut to the troopers grabbing their weapons off the wall fast
## paced, and then the squad leader rushing them onto the Nu Class shuttle
## as they run on in, grab the handle, and then the squad leader goes in
## behind, closing the door. While this is happening we cut to the pilot
## turning on some buttons that show light in his helmet, cut back to the
## soldiers where we see the squad leader put on his helmet up close, and
## then his hand grab the handle. Cutting back to the pilot as he presses a
## few more buttons, and then the ship begins to take off, we then cut to a
## hangar view as we watch the ship leave, and then one more cut to space
## where we see a side profile view of the ship as it flies through space".
##
##   embark    all of that up to her leaving the hangar: one shot with its
##             own cuts, so that it is one shuttle, one cockpit and the same
##             men from the alarm to the mouth
##   transit   her side on in space, for as long as the fight takes to load
##   land      she sets them down in the prize's hangar (his words for it are
##             over that part)
##
## She stands in the ship's own hangar (CineHangar.stage without the
## gunship), nose to the mouth. Everything the men do is planned in HER
## space (AttackShuttle: nose -z, starboard +x, the deck at 0), and they are
## her children: when she trembles and lifts, they go with her.

## Where she stands in the hangar.
const PARK := Vector3(0.0, 0.0, -1.6)
const MOST := 8                ## of a party, its leader with them, that we see board
const CLONE := CineLaat.CLONE

## ---- the cuts (seconds; the ones after "ramp" move with the party)
const T_RACK := 2.3            ## from the alarm to the rack
const RACK_CLOSE := 1.3        ## ... to the close-up of a carbine leaving its pegs
const RACK_T := 2.55           ## ... and on to the ramp
## The rack: when each of its men starts on his carbine (seconds from the
## cut; the first is at it as we cut), and the turn he comes away with.
const GRABS := [-0.32, 0.0, 0.55, 1.2]
const LEAVES := 1.2            ## how far into "rack_grab" he turns away (it is his from 0.30, in both hands from 0.74)
const RACK_TURN := "board/about_left"
const RACK_TURN_RATE := 1.75   ## (a man in a hurry)
## Up the ramp: the first man's boots are on it this long after the cut, the
## next every so often (no two gaps alike).
const FOOT_FIRST := 2.2
const EVERY := 0.5
const GAPS := [0.0, 0.07, -0.05, 0.09, -0.06, 0.04, 0.0]
## How they run (CineHangar.RUNS, for a clone whose clips are the hub's):
## the pace over the deck, and round onto the ramp.
const RUNS := {
	"port": {"clip": "loco/sprint_forward", "pace": 4.9, "turn": 4.1, "v": 6.75},
	"trail": {"clip": "act/run", "pace": 3.9, "turn": 3.5, "v": 4.0},
}
const CARRY := ["port", "trail", "port", "port", "trail", "port", "trail"]
## Where their way comes round to the ramp (her space): they come along the
## deck from the rack, and curve up onto the ramp over its port edge.
const BEND := Vector2(-2.7, -12.45)
const RAMP_ON := Vector2(-0.05, -11.2)
const RAMP_TOP := -9.15
## In her bay: at a jog to two steps short of his place, two steps, and
## round to face inboard (the turns are recordings: CineHangar.TURNS).
const JOG := "act/run"
const JOG_PER := 1.0 / 3.3
const JOG_V := 1.7             ## the pace he comes off his jog at
const BAY_FROM := 3            ## the first place they fill (1 and 2 are left for the camera)
const BOSS_PLACE := 12
## Their leader, by the foot of the ramp on its starboard side, facing the
## men as they come (CineHangar's "go, go, go!": the same two recordings).
const BOSS_AT := Vector2(1.55, -12.75)
const BOSS_YAW := -84.0
const BOSS_GO := 0.3           ## he goes himself this long after the last man's boots are on the ramp
## His helmet rides under his right arm till he is aboard: its rim's middle
## from his hips, how it is turned there (degrees: nose down, to his right,
## top outboard), and his hand under its chin from that.
const HAT_HIP := Vector3(-0.3, 0.05, 0.05)
const HAT_TURN := Vector3(10.0, -14.0, -8.0)
const HAT_HAND := Vector3(-0.01, 0.05, 0.17)
## The hatch: his hand is on its button this long after he stands at it, it
## takes this long to shut, and we stay this long after.
const PRESS_T := 0.55
const HATCH_T := 2.3
const HATCH_SEEN := 1.8         ## we watch it come up this long, and go to the pilot as it shuts
const HATCH_BEFORE := 0.25     ## we are at the hatch this long before their leader tops the ramp
## The pilot, the helmet, the handle, the pilot again, the bay as she lifts,
## and the hangar as she goes: how long each is on.
const PILOT_1 := 3.7
const HELMET := 2.35
const HANDLE := 1.4
const PILOT_2 := 5.0
const PILOT_2_WIDE := 2.15     ## ... of which his finger close up
const LIFT_AT := 4.15          ## she comes off the deck this far into his second shot
const SWAY := 1.9
const LEAVE := 5.85
const LEAVE_FRONT := 3.35      ## of it from before her nose, till she is over us; the rest from behind her, as she goes
const HOVERS := 1.6            ## she hangs this long in that view before she moves
## The alarm: one turn of a beacon, seconds.
const BEACON_T := 1.5
const RED := Color(1.0, 0.10, 0.05)


static func E(t: float, a: float, b: float) -> float:
	return TrooperRig.ease(t, a, b)


## How high what a boot stands on is, under a point of her space: the deck,
## her ramp (it rises from its edges, so that a man coming onto it from the
## side steps up and not through it), her bay floor.
static func ground(x: float, z: float) -> float:
	if z > -9.3:
		return AttackShuttle.FLOOR if absf(x) < 1.12 else 0.0
	if z < -12.5:
		return 0.0
	return AttackShuttle.floor_at(z) * clampf((0.82 - absf(x)) / 0.22, 0.0, 1.0)


static func _at(x: float, z: float, yaw: float, y := 0.0) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, yaw), Vector3(x, y, z))


## A place of hers as a man's own space there (he faces inboard).
static func place(ship: Node3D, n: int) -> Transform3D:
	var p := AttackShuttle.spot(ship, "Place%d" % n)
	return _at(p.origin.x, p.origin.z, atan2(p.basis.z.x, p.basis.z.z), AttackShuttle.FLOOR)


# ================================================================ the scene's clock

## Everything the men do comes off it (her space).
class Scene extends Node3D:
	var ship: Node3D
	var t := 0.0
	var cut := {}             ## the cuts by name -> second
	var men: Array = []       ## the troopers, in the order they board
	var boss := {}            ## their leader
	var rifles := {}          ## the rack's carbines: slot -> Node3D
	var wall_rifle: Node3D    ## the leader's, in its clip by the hatch
	var hat: Node3D           ## his helmet, loose
	var sway := 0.0           ## how much the men aboard are thrown about (0 parked, 1 flying)
	var flown := 0.0          ## the clock of that
	var landing := false      ## the scene in the prize's bay: `pad` is where she stands there, the men are its children
	var pad: Node3D
	var comms := false        ## we are close on their leader's comlink
	var _was := -1.0
	var _set := false

	func _init() -> void:
		process_priority = 9      # after the men's clips

	func _process(_delta: float) -> void:
		var dt := t - _was if _was >= 0.0 else 0.0
		_was = t
		if landing:
			CineShuttle._land_frame(self, dt)
			return
		if not _set:
			_set = true
			CineShuttle._late(self)
		CineShuttle._frame(self, dt)


## What can only be done once the men are in the tree: the carbines on the
## rack (each where its man's hand will find it), the leader's helmet off.
static func _late(sc: Scene) -> void:
	for m in sc.men:
		if int(m.slot) < 0:
			continue
		var g := TrooperRig.blaster_model(CLONE)
		if g == null:
			continue
		sc.ship.add_child(g)
		g.transform = (m.slot_at as Transform3D) * CineMoves.at_grip(m.rig, CineMoves.note("rack_grab", "rack"))
		sc.rifles[int(m.slot)] = g
	if not sc.boss.is_empty():
		var rig: TrooperRig = sc.boss.rig
		sc.hat = rig.take_off("helmet")
		if sc.hat != null:
			sc.ship.add_child(sc.hat)
			rig.wear(false)


## A clone for the deck: he plays clips (the hub's set, as the shuttle's own
## clips were made on it), his boots held to what he treads on.
static func _actor(t: Dictionary, ship: Node3D, armed := true) -> Dictionary:
	var rig := TrooperRig.create(CLONE, Color.WHITE, TrooperRig.look_for(t), armed)
	rig.anim_set = "hub"
	rig.head_free = 0.0
	for mi in rig.find_children("*", "MeshInstance3D", true, false):
		(mi as MeshInstance3D).extra_cull_margin = 1.5
	ship.add_child(rig)
	var feet := CineSteps.Feet.new(rig, ship)
	feet.ground = Callable(CineShuttle, "ground")
	return {"rig": rig, "feet": feet, "legs": [], "leg": 0, "feet_from": -1.0, "slot": -1}


## The same man as he rides: posed, a hand on his handle (CineLaat's riders).
static func _rider(t: Dictionary, ship: Node3D, n: int, armed := true) -> TrooperRig:
	var rig := TrooperRig.create(CLONE, Color.WHITE, TrooperRig.look_for(t), armed)
	rig.transform = place(ship, n)
	rig.pose = "strap"
	rig.snap_pose()
	for mi in rig.find_children("*", "MeshInstance3D", true, false):
		(mi as MeshInstance3D).extra_cull_margin = 1.5
	rig.visible = false
	ship.add_child(rig)
	return rig


## A stretch at a run along a curve (CineHangar's "path"), on whatever is
## under him there. Its stride goes on from the stretch before (`c_was`: the
## moment of the clip that one ended on).
static func _run_leg(clip: String, per: float, pts: Array, v0: float, v1: float, c_was: float, slow := -1.0) -> Dictionary:
	var leg := {"kind": "path", "clip": clip, "pts": pts, "v0": v0, "v1": v1, "per": per, "y": 0.0, "blend": 0.2, "run": true,
		"slope": Callable(CineShuttle, "ground")}
	if slow >= 0.0:
		leg["slow"] = slow
	CineHangar._measure(leg)
	leg["c1"] = c_was + float(leg.len) * per
	leg["takes"] = CineHangar._takes(leg)
	return leg


## Plan the scene: who does what when. Returns the cuts.
static func _plan(sc: Scene, party: Array) -> Dictionary:
	var ship := sc.ship
	var troopers: Array = party.slice(1, MOST)
	# (A leader by himself: nobody is at the rack, so we go from the alarm to her ramp.)
	var racks := 0.0 if troopers.is_empty() else 1.0
	var cut := {"alarm": 0.0, "rack": T_RACK, "rack2": T_RACK + RACK_CLOSE * racks, "ramp": T_RACK + RACK_T * racks}
	var n := troopers.size()
	# The first four have a carbine to take down; any more of them come
	# from further aft with theirs, behind those four.
	var order: Array = range(n)
	var t_foot := float(cut.ramp) + FOOT_FIRST
	var last_foot := t_foot
	var in_slot := Transform3D(Basis.IDENTITY, -PARK)
	for j in order.size():
		var i: int = order[j]
		var m := _actor(troopers[i], ship)
		m["k"] = j
		m["place"] = BAY_FROM + j
		m["carry"] = CARRY[j % CARRY.size()]
		m["ride"] = _rider(troopers[i], ship, int(m.place))
		if i < 4:
			m["grabs"] = i
			m["slot"] = 3 - i
			m["slot_at"] = in_slot * ShipDecks.rack_slot(3 - i)
		t_foot = _trooper(sc, m, cut, t_foot)
		sc.men.append(m)
		last_foot = t_foot
		t_foot += EVERY + float(GAPS[j % GAPS.size()])
	# ---- their leader
	if not party.is_empty():
		var b := _actor(party[0], ship, false)
		b["ride"] = _rider(party[0], ship, BOSS_PLACE)
		sc.boss = b
		_boss(sc, b, cut, last_foot, not sc.men.is_empty())
	else:
		cut["inside"] = float(cut.ramp) + 2.0
		cut["hatch"] = float(cut.inside) + 1.0
		cut["pilot"] = float(cut.inside) + 2.0
	cut["helmet"] = float(cut.pilot) + PILOT_1
	cut["handle"] = float(cut.helmet) + HELMET
	cut["pilot2"] = float(cut.handle) + HANDLE
	cut["lift"] = float(cut.pilot2) + LIFT_AT
	cut["sway"] = float(cut.pilot2) + PILOT_2
	cut["leave"] = float(cut.sway) + SWAY
	cut["end"] = float(cut.leave) + LEAVE
	cut["men"] = sc.men.map(func(m): return m.times)
	if not sc.boss.is_empty():
		_boss_aboard(sc, sc.boss, cut)
	return cut


## One trooper's way: across the deck to the rack as the alarm goes, his
## carbine off the wall, round the nose and up the ramp at a run, down her
## bay and round to face inboard, a hand up to his handle.
static func _trooper(sc: Scene, m: Dictionary, cut: Dictionary, t_foot: float) -> float:
	var ship := sc.ship
	var legs: Array = m.legs
	var run: Dictionary = RUNS[m.carry]
	var k := int(m.k)
	var to := place(ship, int(m.place))
	var port := to.origin.x < 0.0
	# ---- the alarm: across the deck from aft, down her port side, his hands
	# empty, to his slot at the rack (the first of them to the far one)
	var racks := int(m.slot) >= 0
	var start := Vector2(-7.4 - 0.5 * float(k % 2), 1.0 + 0.9 * float(k))
	m["grab_t0"] = -99.0
	m["t_rack_done"] = -99.0
	if racks:
		var S: Transform3D = m.slot_at
		var slot := Vector2(S.origin.x, S.origin.z)
		var grab_t0 := float(cut.rack) + float(GRABS[int(m.grabs)])
		# (down the lane between her and the cargo by the wall, then in)
		var far := Vector2(-7.3, slot.y + 3.9 * (grab_t0 + 0.7) - 2.0)
		var come := _run_leg("act/run", 1.0 / 4.0, [far, Vector2(-7.3, slot.y + 2.6), slot + Vector2(1.9, 0.0), slot], 3.9, 0.7, 0.3 * float(k), 0.4)
		come["t0"] = -1.0
		come["t1"] = grab_t0 - 0.05
		come["began"] = float(come.t1) - float(come.takes)
		legs.append(come)
		# ---- his carbine off the wall
		var grab := CineHangar._clip_leg("shuttle/rack_grab", grab_t0, 1.0, 0.0, LEAVES, S, 0.22)
		legs.append(grab)
		m["grab_t0"] = grab_t0
		# ... and round, away from the wall, to the way he will run
		var aim := BEND - slot
		var round := CineHangar._clip_leg(RACK_TURN, float(grab.t1), RACK_TURN_RATE, 0.0, CineSteps.length(RACK_TURN), S, 0.3)
		round["ends"] = Transform3D(Basis(Vector3.UP, atan2(aim.x, aim.y) - S.basis.get_euler().y), CineSteps.root_end(RACK_TURN).origin)
		round["warp"] = [0.25, CineSteps.length(RACK_TURN) - 0.35]
		legs.append(round)
		m["t_rack_done"] = float(round.t1)
		var ends := CineHangar._clip_at(round, CineSteps.length(RACK_TURN))
		start = Vector2(ends.origin.x, ends.origin.z)
	# ---- round the nose and up the ramp. Three stretches: along the deck
	# to the bend, round and up onto the ramp, up it into her bay. He is on
	# the ramp at t_foot, so each begins that much before.
	var lane := 0.16 * (float(k % 3) - 1.0)
	var bend := BEND + Vector2(0.0, 0.3 * (float((k * 2) % 3) - 1.0))
	var on := RAMP_ON + Vector2(lane, 0.0)
	var top := Vector2((-0.3 if port else 0.3), RAMP_TOP)
	var pace := float(run.pace)
	var turn := float(run.turn)
	var per := 1.0 / float(run.v)
	var reach := start.distance_to(bend)
	var along := _run_leg(String(run.clip), per, [start, start.lerp(bend, 0.35), bend - Vector2(reach * 0.3, 0.0), bend], pace, turn, 0.13 * float(k), 0.5)
	var up_on := _run_leg(String(run.clip), per, [bend, bend + Vector2(1.5, 0.0), on + Vector2(-0.25, -1.3), on], turn, turn, float(along.c1))
	var up := _run_leg(String(run.clip), per, [on, on + Vector2(0.03, 0.7), top - Vector2(0.0, 0.7), top], turn, turn * 0.82, float(up_on.c1), 0.3)
	if racks:
		# (no sooner than he can run there from the rack)
		t_foot = maxf(t_foot, float(m.t_rack_done) + float(along.takes) + float(up_on.takes))
	up_on["t1"] = t_foot
	up_on["t0"] = t_foot - float(up_on.takes)
	along["t1"] = float(up_on.t0)
	along["began"] = float(along.t1) - float(along.takes)
	along["t0"] = maxf(float(along.began), maxf(float(cut.ramp), float(m.t_rack_done)))
	m["from"] = -1.0 if racks else float(along.t0)     # (a man from aft is not seen before the ramp)
	m["times"] = [float(m.grab_t0), float(m.t_rack_done), float(along.began), float(along.t0), float(up_on.t0), t_foot]
	if float(along.began) < float(along.t0):
		along["cut"] = true
	else:
		along["head"] = atan2((BEND - start).x, (BEND - start).y)
	if float(up_on.t0) < float(along.t0):
		# (he is past the bend as we cut to the ramp)
		up_on["began"] = float(up_on.t0)
		up_on["t0"] = float(along.t0)
		up_on["cut"] = true
		legs.append(up_on)
	else:
		legs.append(along)
		legs.append(up_on)
	up["t0"] = t_foot
	up["t1"] = t_foot + float(up.takes)
	legs.append(up)
	m["t_foot"] = t_foot
	m["t_top"] = float(up.t1)
	# ---- her bay: a jog down his side of it, two steps, the turn
	var turn_clip := "board/turn_left" if port else "board/turn_right"
	var how: Dictionary = CineHangar.TURNS[turn_clip]
	var end := CineSteps.root_end(turn_clip)
	var begin := to * end.affine_inverse()
	begin = Transform3D(Basis.IDENTITY, Vector3(to.origin.x, AttackShuttle.FLOOR, begin.origin.z))
	var steps_from := Vector2(to.origin.x, begin.origin.z - 2.0 * CineHangar.STEP)
	var t := float(up.t1)
	var here := _at(top.x, top.y, 0.0, AttackShuttle.FLOOR)
	var v := turn * 0.82
	var c_run := float(up.c1)
	if steps_from.y - top.y > 0.5:
		var jog := _run_leg(String(run.clip), per * (1.25 if String(m.carry) == "port" else 1.1), [top, top + Vector2(0.0, 0.5), steps_from - Vector2(0.0, 0.5), steps_from], v, JOG_V, c_run, 0.6)
		jog["t0"] = t
		jog["t1"] = t + float(jog.takes)
		legs.append(jog)
		t = float(jog.t1)
		here = _at(steps_from.x, steps_from.y, 0.0, AttackShuttle.FLOOR)
		v = JOG_V
		c_run = float(jog.c1)
	# (the boot he comes off his run on)
	var tr: Dictionary = CineHangar.TREADS[String(run.clip)]
	var ph := fposmod(c_run, float(tr.len))
	var boot := "l" if absf(ph - float(tr.l[0])) < absf(ph - float(tr.r[0])) else "r"
	var walk := CineHangar._walk_leg(t, here, begin, boot, String(how.on), v, float(how.v) * CineHangar.TURN_RATE)
	walk["y"] = AttackShuttle.FLOOR
	legs.append(walk)
	t = float(walk.t1)
	var round2 := CineHangar._clip_leg(turn_clip, t, CineHangar.TURN_RATE, 0.0, CineSteps.length(turn_clip), begin, 0.3)
	round2["ends"] = begin.affine_inverse() * to
	round2["warp"] = [0.25, CineSteps.length(turn_clip) - 0.35]
	legs.append(round2)
	t = float(round2.t1)
	legs.append(CineHangar._clip_leg("shuttle/handle_up", t, 1.0, 0.0, CineSteps.length("shuttle/handle_up"), to, 0.3))
	m["t_set"] = t
	m["t_in"] = -1.0
	return t_foot


## Their leader's: he waves them round and up until the last is on the ramp,
## then goes himself, up it and to the box by the hatch, and shuts it.
static func _boss(sc: Scene, m: Dictionary, cut: Dictionary, last_foot: float, waves: bool) -> void:
	var legs: Array = m.legs
	var here := _at(BOSS_AT.x, BOSS_AT.y, deg_to_rad(BOSS_YAW))
	var t := 0.0
	var t_go := last_foot + BOSS_GO
	if waves:
		var has := t_go - CineHangar.WAVE_T0
		var more := CineSteps.length(CineHangar.WAVE_MORE)
		var parts := [[CineHangar.WAVE, 0.0, CineHangar.WAVE_A], [CineHangar.WAVE_MORE, 0.0, more]]
		var all := CineHangar.WAVE_A + more
		while all / has < float(CineHangar.WAVE_RATES[0]):
			var again: Array = [CineHangar.WAVE, CineHangar.WAVE_AGAIN, CineHangar.WAVE_A] if parts.size() % 2 == 0 else [CineHangar.WAVE_MORE, 0.0, more]
			parts.append(again)
			all += float(again[2]) - float(again[1])
		var rate := clampf(all / has, float(CineHangar.WAVE_RATES[0]), float(CineHangar.WAVE_RATES[1]))
		t = CineHangar.WAVE_T0
		for p in parts:
			var clip := String(p[0])
			var leg := CineHangar._clip_leg(clip, t, rate, float(p[1]), float(p[2]), here, 0.45)
			leg["reach"] = [float(p[1]), CineHangar.WAVE_GROUND]
			leg["base"] = here * CineHangar._clip_at({"clip": clip, "base": Transform3D.IDENTITY, "reach": leg.reach}, float(p[1])).affine_inverse()
			legs.append(leg)
			here = CineHangar._clip_at(leg, float(p[2]))
			t = float(leg.t1)
		t_go = t
	else:
		legs.append({"kind": "stand", "clip": "unarmed_idle", "t0": 0.0, "at": here, "phase": 1.3, "blend": 0.3})
		t_go = float(cut.ramp) + 1.0
	here.origin.y = 0.0
	# ---- round onto the ramp and up it, at a plain run
	var p := Vector2(here.origin.x, here.origin.z)
	var at_box := AttackShuttle.hatch_place(sc.ship)
	var stop := Vector2(at_box.origin.x, at_box.origin.z)
	var on := Vector2(0.3, -11.6)
	var go := _run_leg("act/run", 1.0 / 3.4, [p, p + Vector2(-0.5, 0.25), on + Vector2(0.25, -0.9), on], 0.5, 3.0, 0.4, -1.0)
	go.erase("slow")
	go["takes"] = CineHangar._takes(go)
	go["t0"] = t_go
	go["t1"] = t_go + float(go.takes)
	go["head"] = here.basis.get_euler().y
	legs.append(go)
	t = float(go.t1)
	var short := stop - Vector2(0.0, 2.0 * CineHangar.STEP + 0.09)
	var up := _run_leg("act/run", 1.0 / 3.4, [on, on + Vector2(0.0, 0.6), short - Vector2(0.0, 0.6), short], 3.0, JOG_V, float(go.c1), 0.5)
	up["t0"] = t
	up["t1"] = t + float(up.takes)
	legs.append(up)
	t = float(up.t1)
	m["t_go"] = t_go
	m["t_top"] = t
	# two steps, and round to face the box (it is to his left)
	var tr: Dictionary = CineHangar.TREADS["act/run"]
	var ph := fposmod(float(up.c1), float(tr.len))
	var boot := "l" if absf(ph - float(tr.l[0])) < absf(ph - float(tr.r[0])) else "r"
	var turn_clip := "board/turn_left"
	var end := CineSteps.root_end(turn_clip)
	var begin := Transform3D(Basis.IDENTITY, Vector3(stop.x, AttackShuttle.FLOOR, (at_box * end.affine_inverse()).origin.z))
	var walk := CineHangar._walk_leg(t, _at(short.x, short.y, 0.0, AttackShuttle.FLOOR), begin, boot, "", JOG_V, 0.42)
	walk["y"] = AttackShuttle.FLOOR
	legs.append(walk)
	t = float(walk.t1)
	var round := CineHangar._clip_leg(turn_clip, t, CineHangar.TURN_RATE, 0.0, CineSteps.length(turn_clip), begin, 0.3)
	round["ends"] = begin.affine_inverse() * at_box
	round["warp"] = [0.25, CineSteps.length(turn_clip) - 0.35]
	legs.append(round)
	t = float(round.t1)
	legs.append({"kind": "stand", "clip": "unarmed_idle", "t0": t, "at": at_box, "phase": 0.4, "blend": 0.4})
	m["t_box"] = t
	m["t_press"] = t - 0.25 + PRESS_T
	m["t_shut"] = float(m.t_press) + 0.2 + HATCH_T
	# We go inside as the last trooper nears the top of the ramp.
	cut["inside"] = maxf(t_go + 0.15, float(cut.ramp) + 2.0)
	# ... and to the hatch as their leader comes in over its sill.
	cut["hatch"] = float(m.t_top) - HATCH_BEFORE
	cut["pilot"] = float(m.t_press) + HATCH_SEEN
	cut["boss"] = [t_go, float(m.t_top), float(m.t_box), float(m.t_press), float(m.t_shut)]


## ... and once the hatch is shut: at his place, his helmet on, a hand up.
static func _boss_aboard(sc: Scene, m: Dictionary, cut: Dictionary) -> void:
	var to := place(sc.ship, BOSS_PLACE)
	var legs: Array = m.legs
	var hat := CineHangar._clip_leg("shuttle/helmet_on", float(cut.helmet), 1.0, 0.12, CineSteps.length("shuttle/helmet_on"), to, 0.0)
	hat["cut"] = true
	legs.append(hat)
	var up := CineHangar._clip_leg("shuttle/handle_up", float(cut.handle) - 0.12, 1.0, 0.0, CineSteps.length("shuttle/handle_up"), to, 0.25)
	legs.append(up)


# ================================================================ a frame of the men

static func _step(sc: Scene, m: Dictionary, dt: float) -> Dictionary:
	var legs: Array = m.legs
	var i := int(m.leg)
	while i + 1 < legs.size() and sc.t >= float(legs[i + 1].t0):
		i += 1
	if i != int(m.leg) and legs[i].get("cut", false):
		# (a cut: he is somewhere else at a stroke)
		m.erase("y")
		m.erase("y_t0")
		m.erase("vy")
		(m.feet as CineSteps.Feet).let_go()
	return CineHangar.move_at(sc.t, m, dt)


static func _frame(sc: Scene, dt: float) -> void:
	var t := sc.t
	var cut := sc.cut
	var aboard: bool = t >= float(cut.pilot)       # the men are riders from the first cut to the pilot on
	var X := sc.ship.global_transform
	for m in sc.men:
		var rig: TrooperRig = m.rig
		rig.visible = not aboard and t >= float(m.get("from", -1.0))
		(m.ride as Node3D).visible = aboard
		if aboard:
			continue
		var leg := _step(sc, m, dt)
		var clip := String(leg.clip)
		# ---- his carbine
		var racks := int(m.slot) >= 0
		var his := true
		if racks and t < float(m.t_rack_done):
			if clip == "shuttle/rack_grab":
				his = CineMoves.rifle(rig, "rack_grab", t - float(m.grab_t0))
			else:
				his = t >= float(m.grab_t0)
				rig.gun_away = not his
		else:
			rig.gun_away = false
		if racks and sc.rifles.has(int(m.slot)):
			(sc.rifles[int(m.slot)] as Node3D).visible = not his
		# In one hand at his side on a plain run, and in her bay.
		var hang := E(t, float(m.t_top) - 0.1, float(m.t_top) + 0.45)
		if String(m.carry) == "trail" and t >= float(cut.ramp):
			var reach := rig.global_transform.basis.inverse() * (rig.bone_pos("r_hand") - rig.bone_pos("r_upper"))
			rig.one_hand = (DropOff.TRAIL + Vector3(0.0, 0.0, DropOff.TRAIL_SWING * reach.z)).lerp(DropOff.LOW_WAY, hang)
			rig.one_hand_w = 1.0
		else:
			rig.one_hand = DropOff.LOW_WAY
			rig.one_hand_w = hang
	if not sc.boss.is_empty():
		_boss_frame(sc, dt)
	if aboard:
		_riders(sc, dt)


## Their leader at the scene's moment.
static func _boss_frame(sc: Scene, dt: float) -> void:
	var t := sc.t
	var cut := sc.cut
	var m := sc.boss
	var rig: TrooperRig = m.rig
	var ride: TrooperRig = m.ride
	var acting: bool = t < float(cut.pilot) or (t >= float(cut.helmet) and t < float(cut.pilot2))
	rig.visible = acting
	ride.visible = t >= float(cut.pilot2)
	if sc.wall_rifle != null:
		sc.wall_rifle.visible = t < float(cut.pilot2)
	if not acting:
		if sc.hat != null:
			sc.hat.visible = false
		return
	var leg := _step(sc, m, dt)
	var clip := String(leg.clip)
	var B := rig.global_transform.basis.orthonormalized()
	var X := sc.ship.global_transform
	if t < float(cut.pilot):
		# ---- his helmet under his right arm, against his hip (the
		# recording waves with both arms: this one has something to hold)
		var k := rig.size()
		var hip: Vector3 = rig.bone_pos("pelvis")
		var rim := hip + B * HAT_HIP * k
		var tilt := B * Basis(Vector3.UP, deg_to_rad(HAT_TURN.y)) * Basis(Vector3.RIGHT, deg_to_rad(HAT_TURN.x)) * Basis(Vector3.BACK, deg_to_rad(HAT_TURN.z))
		rig.reach_hand("r", rim + B * HAT_HAND * k, B * Vector3(0.75, 0.15, 0.65), B * Vector3(-1.0, -0.15, -0.6), 0.45, 1.0)
		if sc.hat != null:
			sc.hat.visible = true
			sc.hat.global_transform = Transform3D(tilt, rim)
		if waves_at(m, t):
			# His eyes on the man coming.
			var seen := _watched(sc, t) - Vector2(rig.position.x, rig.position.z)
			var on := E(t, 0.0, 0.5) * (1.0 - E(t, float(m.t_go) - 0.5, float(m.t_go)))
			var look := rad_to_deg(angle_difference(rig.rotation.y, atan2(seen.x, seen.y)))
			rig.nudge("head", 0.0, clampf(look, -60.0, 60.0) * CineHangar.BOSS_LOOKS * on)
		# ---- the box by the hatch: the flat of his left hand on its button
		var press := E(t, float(m.t_box) - 0.25, float(m.t_press)) * (1.0 - E(t, float(m.t_press) + 0.35, float(m.t_press) + 0.95))
		if press > 0.0:
			var b := AttackShuttle.spot(sc.ship, "Press_Hatch")
			var into := E(t, float(m.t_press) - 0.08, float(m.t_press) + 0.05) * (1.0 - E(t, float(m.t_press) + 0.25, float(m.t_press) + 0.4))
			var at := X * (b.origin + b.basis.y.normalized() * (0.035 - 0.045 * into))
			rig.lay_hand("l", at, X.basis * Vector3(0.0, 1.0, 0.0), X.basis * -b.basis.y.normalized(), B * Vector3(0.4, -0.8, -0.3), 0.12, -1.0, press)
			AttackShuttle.hatch_button(sc.ship, into, E(t, float(m.t_press), float(m.t_press) + 0.1))
			rig.nudge("head", 6.0 * press, 14.0 * press)
		return
	# ---- at his place: his helmet on, and a hand up to his handle
	if clip == "shuttle/helmet_on" and sc.hat != null:
		var done := CineMoves.helmet(rig, sc.hat, t - float(leg.t0) + float(leg.c0))
		sc.hat.visible = not done
		rig.wear(done)
	elif sc.hat != null:
		sc.hat.visible = false
		rig.wear(true)
		rig.head_size(1.0)


static func waves_at(m: Dictionary, t: float) -> bool:
	return t < float(m.t_go)


## Where the man their leader is waving on is (her space).
static func _watched(sc: Scene, t: float) -> Vector2:
	var to := Vector2(-6.0, -12.0)
	var best := 1e9
	for m in sc.men:
		var until := float(m.t_foot) + 0.5 - t
		if until > 0.0 and until < best:
			best = until
			to = Vector2((m.rig as Node3D).position.x, (m.rig as Node3D).position.z)
	return to


## The men aboard, each with a hand on his handle: thrown about as the
## gunship's are (CineLaat.ride works out how each man takes it), as much
## as she is moving.
static func _riders(sc: Scene, _dt: float) -> void:
	var ship := sc.ship
	var straps: CineLaat.Straps = ship.get_meta("straps")
	var keep := ship.transform
	CineLaat.ride(ship, sc.flown)
	ship.transform = keep
	var X := ship.global_transform
	var k := sc.sway
	for h in straps.holds:
		var rig: TrooperRig = h.rig
		rig.ride *= k
		rig.bend = rig.bend * lerpf(0.35, 1.0, k)
		rig.twist *= lerpf(0.4, 1.0, k)
		rig.arm_sway *= k
		# His fist stays round his handle: what it is off by is put right
		# on the hand he is asked for, a little a frame.
		var loop: Vector3 = X * AttackShuttle.spot(ship, "Loop%d" % int(h.n)).origin
		var g: Array = rig.grip_of(rig.off_hand())
		var want: Vector3 = X * (h.hand as Vector3)
		if not g.is_empty() and rig.visible:
			var miss: Vector3 = loop - (g[0] as Vector3)
			h["hand"] = (h.hand as Vector3) + X.basis.inverse() * miss.limit_length(0.2) * 0.8
			want = X * (h.hand as Vector3)
		rig.hand_targets = [want]


# ================================================================ the stage

## Who rides on which of her handles (they are fixed to her roof: nothing
## hangs, so nothing is moved here).
class Handles extends CineLaat.Straps:
	func _process(_delta: float) -> void:
		pass


## What a cut wants lit: the hangar's four roof lamps (forward pair, aft
## pair), the mouth's blue, the two beacons, her bay's four lamps and the
## lamp over the rack. (The renderer takes eight lamps an object: no cut has
## more than that reaching any one thing.)
const MIX := {
	"alarm": {"fore": 0.6, "aft": 0.6, "mouth": 1.0, "red": 1.0, "bay": [0.0, 0.0, 0.0, 1.0], "rack": 1.0},
	"rack": {"fore": 0.6, "aft": 0.0, "mouth": 1.0, "red": 1.0, "bay": [0.0, 0.0, 0.0, 0.0], "rack": 1.0},
	"ramp": {"fore": 0.6, "aft": 0.0, "mouth": 1.0, "red": 1.0, "bay": [0.0, 0.0, 1.0, 1.0], "rack": 0.0},
	"inside": {"fore": 0.5, "aft": 0.0, "mouth": 1.0, "red": 1.0, "bay": [1.0, 1.0, 1.0, 1.0], "rack": 0.0},
	"pilot": {"fore": 0.5, "aft": 0.0, "mouth": 1.0, "red": 0.55, "bay": [0.0, 0.0, 0.0, 0.0], "rack": 0.0},
	"bay": {"fore": 0.0, "aft": 0.0, "mouth": 0.0, "red": 0.0, "bay": [1.0, 1.0, 1.0, 1.0], "rack": 0.0},
	"leave": {"fore": 0.6, "aft": 0.6, "mouth": 1.0, "red": 1.0, "bay": [0.0, 0.0, 0.0, 0.0], "rack": 0.0},
}


## The hangar with her standing in it: {root, ship, lights}.
static func stage(s: CineShot, outside := "space", opts := {}) -> Dictionary:
	var st := CineHangar.stage(s, [], outside, opts, false)
	var root: Node3D = st.root
	# The gunship's pad goes, and the rack's own carbines (the men's are put
	# there, each where its man's hand will find it).
	for n in root.get_children():
		if String(n.name).begins_with("PadLine") or String(n.name).begins_with("PadBlock"):
			n.queue_free()
	var rack: Node3D = root.find_child("ArmsRack", false, false)
	if rack != null:
		for n in rack.get_children():
			if String(n.name).begins_with("RackRifle"):
				n.queue_free()
	var cart: Node3D = root.find_child("FuelCart", false, false)
	if cart != null:
		cart.position = Vector3(9.3, 0.0, -6.4)
		cart.rotation.y = 0.12
	s.env.ambient_light_energy = 0.62
	# ---- the room's lamps, by what they are
	var lights := {"fore": [], "aft": [], "mouth": [], "red": [], "bay": [], "rack": [], "glow": []}
	for n in root.get_children():
		if not (n is OmniLight3D):
			continue
		var l := n as OmniLight3D
		l.set_meta("full", l.light_energy)
		if l.position.y > ShipDecks.HG_H - 2.0:
			(lights.fore if l.position.z < -5.0 else lights.aft).append(l)
		elif l.position.z < ShipDecks.HG_FRONT + 3.0:
			lights.mouth.append(l)
		else:
			l.visible = false
	# ---- her
	var ship := AttackShuttle.create()
	ship.name = "shuttle"
	ship.position = PARK
	s.add_child(ship)
	AttackShuttle.wings(ship, 1.0)     # folded up, as she stands on a deck
	var engines := []
	for i in 6:
		var e := CineKit.engine(AttackShuttle.spot(ship, "Engine%d" % (i + 1)).origin, 0.2, Color(0.62, 0.84, 1.0), float(i) * 2.3)
		ship.add_child(e)
		engines.append(e)
	for i in 4:
		var o := OmniLight3D.new()
		o.light_color = Color(1.0, 0.93, 0.82)
		o.light_energy = 0.55
		o.omni_range = 3.2
		o.position = AttackShuttle.spot(ship, "Lamp%d" % (i + 1)).origin
		o.set_meta("full", 0.55)
		ship.add_child(o)
		lights.bay.append(o)
	# ---- the alarm: a beacon on each wall, forward, a red beam going round
	var beacons := []
	for e in [[Vector3(-10.5, 6.3, -9.5), 0.0], [Vector3(10.5, 6.3, -4.0), 2.4]]:
		var hub := Node3D.new()
		hub.position = e[0]
		root.add_child(hub)
		var beam := SpotLight3D.new()
		beam.light_color = RED
		beam.light_energy = 9.0
		beam.spot_range = 22.0
		beam.spot_angle = 36.0
		beam.spot_angle_attenuation = 0.8
		beam.spot_attenuation = 0.6
		beam.rotation_degrees = Vector3(-18.0, 0.0, 0.0)
		beam.set_meta("full", 9.0)
		hub.add_child(beam)
		var lens := CineKit.glow(0.9, RED, 1.0, 1.0)
		lens.position = Vector3(0.0, 0.0, -0.25)
		hub.add_child(lens)
		var cap := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.13
		cm.bottom_radius = 0.16
		cm.height = 0.24
		cap.mesh = cm
		cap.material_override = RoomDressing._emit(RED, 1.6)
		hub.add_child(cap)
		lights.red.append(beam)
		lights.glow.append(lens)
		beacons.append([hub, float(e[1])])
	# ... and a lamp over the rack
	var over := SpotLight3D.new()
	over.light_color = Color("e4ecff")
	over.light_energy = 3.0
	over.spot_range = 4.2
	over.spot_angle = 48.0
	var from := ShipDecks.RACK_AT + Vector3(1.5, 3.3, 0.0)
	over.transform = Transform3D(Basis.looking_at(ShipDecks.RACK_AT + Vector3(0.2, 1.2, 0.0) - from, Vector3.UP), from)
	over.set_meta("full", 3.0)
	root.add_child(over)
	lights.rack.append(over)
	# The handles the men ride on are hers (CineLaat.ride moves the men).
	var straps := Handles.new()
	straps.ship = ship
	ship.add_child(straps)
	ship.set_meta("straps", straps)
	return {"root": root, "ship": ship, "lights": lights, "engines": engines, "beacons": beacons}


static func _mix(lights: Dictionary, called: String, alarm := 1.0) -> void:
	var mix: Dictionary = MIX[called]
	for key in ["fore", "aft", "mouth", "red", "rack"]:
		for l in lights[key]:
			var k := float(mix[key]) * (alarm if key == "red" else 1.0)
			(l as Light3D).visible = k > 0.001
			(l as Light3D).light_energy = float((l as Light3D).get_meta("full")) * k
	for i in (lights.bay as Array).size():
		var l: Light3D = lights.bay[i]
		l.visible = float(mix.bay[i]) > 0.001
		l.light_energy = float(l.get_meta("full")) * float(mix.bay[i])
	for g in lights.glow:
		(g as Node3D).visible = float(mix.red) > 0.001


static func _engines(engines: Array, power: float) -> void:
	for e in engines:
		(e as Node3D).visible = power > 0.001
		for part in (e as Node).get_children():
			var mat := (part as MeshInstance3D).material_override as ShaderMaterial
			if mat:
				mat.set_shader_parameter("power", power)


# ================================================================ the boarding

## The boarding sequence. opts: party (troopers, their leader first),
## outside ("space" or "canyon").
static func embark(opts := {}) -> CineShot:
	var s := CineShot.new()
	s.holds = false
	var party: Array = opts.get("party", [])
	var st := stage(s, String(opts.get("outside", "space")), opts)
	var ship: Node3D = st.ship
	var lights: Dictionary = st.lights
	var engines: Array = st.engines
	var sc := Scene.new()
	sc.ship = ship
	var cut := _plan(sc, party)
	sc.cut = cut
	ship.add_child(sc)
	s.length = float(cut.end)
	s.set_meta("cuts", cut)
	# Their handles, as they ride.
	var straps: CineLaat.Straps = ship.get_meta("straps")
	for m in sc.men + ([sc.boss] if not sc.boss.is_empty() else []):
		var n := int(m.get("place", BOSS_PLACE))
		straps.holds.append({"rig": m.ride, "n": n, "hand": AttackShuttle.spot(ship, "Loop%d" % n).origin, "head": 0.0})
	# The leader's carbine waits in its clip on the wall by the hatch.
	var gun := TrooperRig.blaster_model(CLONE)
	if gun != null and not sc.boss.is_empty():
		gun.transform = Transform3D(Basis(Vector3(0, 0, -1), Vector3(-1, 0, 0), Vector3(0, -1, 0)), Vector3(0.99, 2.25, -7.75))
		ship.add_child(gun)
		sc.wall_rifle = gun
	# ---- the pilot
	var cab := ShuttleCockpit.on(ship)
	var flier := TrooperRig.create(CLONE, Color.WHITE, TrooperRig.look_for({"role": "Pilot", "rank": "private", "reg": "77", "name": "CT-7712", "uid": 912}), false)
	var crew := {"seat": null}     # (he is sat once she is in the picture)
	var taps_1 := ["Over4", "Over5", "Over6"]
	var taps_2 := ["Dash2", "Dash3"]
	_sounds(s, sc)
	var P := PARK
	s.cam.near = 0.05
	s.step(func(t: float, dt: float):
		sc.t = t
		if crew.seat == null:
			crew.seat = cab.seat(flier)
		var seat: PilotSeat = crew.seat
		var X := ship.global_transform
		var p1 := float(cut.pilot)
		var p2 := float(cut.pilot2)
		var lift := float(cut.lift)
		var leave := float(cut.leave)
		# ---- the hatch
		var shut := 0.0
		if not sc.boss.is_empty():
			shut = E(t, float(sc.boss.t_press) + 0.2, float(sc.boss.t_shut))
		elif t >= p1:
			shut = 1.0
		AttackShuttle.hatch(ship, 1.0 - shut)
		# ---- her engines run up, she comes off the deck, her legs go up, and out
		var run_up := 0.25 * E(t, p1 - 0.4, p1 + 0.6) + 0.35 * E(t, p1 + 1.0, p1 + 4.0) + 0.9 * E(t, lift - 1.1, lift + 0.2) - 0.6 * E(t, lift + 1.2, lift + 2.6)
		var up := 0.42 * E(t, lift, lift + 1.7) + 0.58 * E(t, leave - 0.3, leave + 1.5)
		var jolt := CineLaat._ring(t - lift + 0.05, 0.8, 0.3) if t > lift - 0.05 else 0.0
		var go := maxf(t - leave - HOVERS, 0.0)
		var out := 2.0 * go * go * E(go, 0.0, 0.9)
		var hover := up * (1.0 - E(go, 0.3, 1.6))
		ship.position = P + Vector3(0.03 * sin(t * 1.9) * hover, 0.55 * up + run_up * 0.0016 * sin(t * 41.0) - 0.02 * jolt + 0.03 * sin(t * 2.6 + 1.0) * hover, -out)
		ship.rotation = Vector3(deg_to_rad(0.05 * run_up * sin(t * 33.0) + 0.9 * jolt - 1.3 * up * (1.0 - E(go, 0.0, 1.0)) - 2.4 * E(go, 0.0, 1.2)),
			0.0, deg_to_rad(run_up * (0.10 * sin(t * 5.3) + 0.07 * sin(t * 29.0)) + 1.4 * hover * sin((t - lift) * 1.1)))
		AttackShuttle.legs(ship, 1.0 - E(t, leave - 0.2, leave + 1.5))
		_engines(engines, 0.5 * E(t, p1 + 0.3, p1 + 2.0) + 0.35 * E(t, lift - 1.0, lift + 0.3) + 0.4 * E(go, 0.0, 1.2))
		sc.sway = 0.16 + 0.84 * E(t, lift - 0.15, lift + 0.5)
		sc.flown += dt * CineLaat.PACE
		X = ship.global_transform
		# ---- the alarm
		for b in st.beacons:
			(b[0] as Node3D).rotation.y = t * TAU / BEACON_T + float(b[1])
		# ---- the cockpit
		cab.power(E(t, p1 + 0.3, p1 + 2.0) if t < p1 + 2.0 else 1.0)
		seat.sway = Vector2.ZERO
		cab.tap("l", taps_1, t - (p1 + 0.5), 0.6)
		cab.tap("r", taps_2, t - (p2 + 0.15), 0.6)
		cab.to_throttle(clampf((t - (p2 + 2.45)) / 0.75, 0.0, 1.0))
		cab.throttle(float(CineLaat._track(t - p2, [[3.2, 0.0], [3.5, 0.12], [3.75, 0.12], [4.5, 1.0]])))
		cab.stick(0.12 * CineLaat._drift(t * 0.9, 3.0) * E(t, lift - 0.8, lift + 0.6), float(CineLaat._track(t - lift, [[-0.2, 0.0], [0.8, 0.9], [2.2, 0.6]])))
		var d1 := CineLaat._drift(t * 0.45, 1.0)
		var d2 := CineLaat._drift(t * 0.4, 2.0)
		var d3 := CineLaat._drift(t * 0.5, 4.0)
		var a1 := t - p1
		var a2 := t - p2
		var lean := 5.0 * E(t, lift - 1.0, lift - 0.1) * (1.0 - E(t, lift, lift + 0.4)) - 4.0 * E(t, lift, lift + 0.4) * (1.0 - 0.5 * E(t, lift + 1.2, lift + 2.6))
		seat.sway = Vector2(0.9 * d1 - 3.0 * E(a1, 0.55, 1.05) * (1.0 - E(a1, 2.55, 3.15)) - 3.0 * E(a2, 2.45, 3.1), 0.9 * d2 + lean)
		seat.sway += Vector2(-0.35 * rad_to_deg(ship.rotation.z), 1.2 * CineLaat._took(t - lift - 0.03, 0.16, 0.2))
		flier.chest_turn = 1.5 * d3 - 6.0 * E(a1, 0.55, 1.05) * (1.0 - E(a1, 2.65, 3.25))
		if t < p2:
			flier.head_nod = 1.2 * d2 + float(CineLaat._track(a1, [[0.0, 13.0], [0.7, 13.0], [1.2, -13.0], [2.5, -14.0], [3.15, 6.0]]))
			flier.head_turn = 1.5 * d1 + float(CineLaat._track(a1, [[0.0, -4.0], [0.75, -4.0], [1.25, 3.0], [1.75, 5.0], [2.45, 9.0], [3.15, -2.0]]))
		else:
			flier.head_nod = 1.2 * d2 + float(CineLaat._track(a2, [[0.0, 8.0], [0.3, 8.0], [0.8, 15.0], [2.2, 15.0], [2.6, 13.0], [3.2, 17.0], [3.7, 6.0], [4.0, 0.0], [4.25, 11.0], [4.6, -1.0], [5.5, -4.0]]))
			flier.head_turn = 1.5 * d1 + float(CineLaat._track(a2, [[0.0, -4.0], [2.2, -5.0], [2.85, 22.0], [3.5, 22.0], [4.1, 0.0], [5.0, 0.0]]))
		flier.head_tilt = 1.0 * d3 + 0.25 * rad_to_deg(ship.rotation.z)
		# ---- the cut we are on: its light and its camera
		s.shake = 0.0
		s.cam.near = 0.05
		var bob := Vector3(0.002 * sin(t * 0.9), 0.004 * sin(t * 1.1), 0.0)
		var alarm := 1.0
		if t < float(cut.rack):
			# The hangar from high on its starboard side, forward: the beacons
			# going round, her standing with her hatch down, the men running
			# for the rack on the far wall.
			_mix(lights, "alarm")
			var u := t / float(cut.rack)
			s.cam.fov = lerpf(54.0, 50.0, u)
			s.look(Vector3(9.3, 5.6, -13.6).lerp(Vector3(8.7, 5.2, -13.8), u), Vector3(-3.0, 1.8, -7.1))
		elif t < float(cut.rack2):
			# The rack, from forward of it: the men in at a run, hands on
			# carbines.
			_mix(lights, "rack")
			var u := (t - float(cut.rack)) / RACK_CLOSE
			s.cam.fov = 45.0
			s.look(Vector3(-8.6, 1.7, -14.6).lerp(Vector3(-8.75, 1.68, -14.45), u), Vector3(-10.7, 1.35, -12.2))
		elif t < float(cut.ramp):
			# Close, along the board from its other end: the last carbine
			# comes off its pegs.
			_mix(lights, "rack")
			var u := (t - float(cut.rack2)) / (RACK_T - RACK_CLOSE)
			s.cam.fov = 50.0
			s.look(Vector3(-10.5, 1.5, -10.75).lerp(Vector3(-10.49, 1.49, -10.8), u), Vector3(-10.68, 1.4, -11.26))
		elif t < float(cut.inside):
			# By the foot of the ramp: their leader waving them round and up.
			_mix(lights, "ramp")
			var u := (t - float(cut.ramp)) / (float(cut.inside) - float(cut.ramp))
			s.cam.fov = 46.0
			s.look(X * Vector3(-3.9, 1.3, -13.75).lerp(Vector3(-3.5, 1.4, -13.9), u), X * Vector3(0.35, 1.3, -11.3))
		elif t < float(cut.hatch):
			# From the back of her bay, looking out of the hatch: the last
			# men in, turning to their places, hands up to their handles.
			_mix(lights, "inside")
			var u := (t - float(cut.inside)) / (float(cut.hatch) - float(cut.inside))
			s.cam.fov = 62.0
			s.look(X * (Vector3(0.0, 2.42, -3.05).lerp(Vector3(0.0, 2.4, -3.3), u) + bob), X * Vector3(0.05, 2.0, -9.0))
		elif t < p1:
			# By the hatch: their leader in over the sill, the flat of his
			# hand on the button, and the hatch comes up behind him.
			_mix(lights, "inside")
			var u := (t - float(cut.hatch)) / (p1 - float(cut.hatch))
			s.cam.fov = 44.0
			s.look(X * (Vector3(0.02, 2.72, -7.5).lerp(Vector3(0.08, 2.74, -7.62), u) + bob), X * Vector3(0.62, 2.28, -8.95))
		elif t < float(cut.helmet):
			# The pilot: buttons over his head, their light in his visor.
			_mix(lights, "pilot")
			var u := (t - p1) / PILOT_1
			s.cam.fov = 35.0
			s.shake = 0.05
			s.look(X * (Vector3(0.40, 4.675, -8.20).lerp(Vector3(0.355, 4.68, -8.145), u) + bob), X * Vector3(-0.035, 4.80, -7.67).lerp(Vector3(-0.03, 4.797, -7.67), u), -3.0 + 0.4 * sin(t * 0.7))
		elif t < float(cut.handle):
			# Their leader's helmet goes on.
			_mix(lights, "bay")
			var u := (t - float(cut.helmet)) / HELMET
			s.cam.fov = 36.0
			s.shake = 0.04
			s.look(X * (Vector3(-0.62, 2.63, -7.52).lerp(Vector3(-0.56, 2.64, -7.46), u) + bob), X * Vector3(0.40, 2.6, -7.05))
		elif t < p2:
			# ... and his hand closes on his handle.
			_mix(lights, "bay")
			var u := (t - float(cut.handle)) / HANDLE
			s.cam.fov = 32.0
			s.shake = 0.04
			s.look(X * (Vector3(-0.38, 2.42, -7.38).lerp(Vector3(-0.34, 2.44, -7.34), u) + bob), X * Vector3(0.2, 2.68, -6.8))
		elif t < p2 + PILOT_2_WIDE:
			# The pilot's finger on the buttons under his screens.
			_mix(lights, "pilot")
			var u := (t - p2) / PILOT_2_WIDE
			s.cam.fov = 33.0
			s.shake = 0.06
			s.look(X * (Vector3(-0.305, 4.365, -8.0).lerp(Vector3(-0.29, 4.365, -8.0), u) + bob), X * Vector3(-0.035, 4.355, -8.05), -2.0)
		elif t < float(cut.sway):
			# Over his shoulder: his hand to the throttle, and she lifts.
			_mix(lights, "pilot")
			var u := (t - p2 - PILOT_2_WIDE) / (PILOT_2 - PILOT_2_WIDE)
			s.cam.fov = 35.0
			s.shake = 0.06 + 0.10 * clampf(run_up - 0.6, 0.0, 1.0)
			s.look(X * (Vector3(-0.43, 4.98, -7.27).lerp(Vector3(-0.385, 4.96, -7.33), u) + bob), X * Vector3(-0.12, 4.29, -7.99).lerp(Vector3(-0.18, 4.22, -7.92), E(u, 0.0, 0.5)), 2.0 + rad_to_deg(ship.rotation.z) * 0.7)
		elif t < leave:
			# Her bay as she comes off the deck: the men on their handles.
			_mix(lights, "bay")
			var u := (t - float(cut.sway)) / SWAY
			s.cam.fov = 56.0
			s.shake = 0.12
			s.look(X * (Vector3(0.04, 2.34, -3.2).lerp(Vector3(0.04, 2.32, -3.35), u) + bob), X * Vector3(0.0, 2.1, -8.5), rad_to_deg(ship.rotation.z) * 0.6)
		elif t < leave + LEAVE_FRONT:
			# The hangar, low before her nose: she hangs over the deck, her
			# legs going up.
			_mix(lights, "leave")
			var u := (t - leave) / LEAVE_FRONT
			s.cam.fov = 65.0
			s.shake = 0.1 + 0.25 * E(go, 0.9, 1.7)
			s.look(Vector3(4.6, 0.6, -15.0).lerp(Vector3(4.5, 0.62, -14.9), u), ship.position + Vector3(0.0, 3.1, -7.9))
		else:
			# ... and from behind her, as she goes out through the mouth.
			_mix(lights, "leave")
			var u := (t - leave - LEAVE_FRONT) / (LEAVE - LEAVE_FRONT)
			s.cam.fov = 50.0
			s.shake = 0.1 * (1.0 - E(go, 0.6, 2.4))
			var aim := (ship.position + Vector3(0.0, 3.2, 2.0)).lerp(Vector3(0.0, 3.6, ShipDecks.HG_FRONT - 8.0), E(u, 0.25, 1.0))
			s.look(Vector3(6.6, 2.0, 7.6).lerp(Vector3(6.0, 2.2, 6.6), u), aim)
		if alarm < 1.0:
			_mix(lights, "pilot", alarm))
	return s


## What is heard: the alarm, boots, carbines off their pegs, the hatch, her
## engines.
static func _sounds(s: CineShot, sc: Scene) -> void:
	var cut := sc.cut
	var t := 0.0
	while t < float(cut.pilot) - 0.4:
		s.sounds.append([t, "hangar_alarm", -9.0 if t < float(cut.inside) else -13.0])
		t += 1.8
	while t < float(cut.end) - 1.0:
		# (through her hull, once the hatch is shut)
		s.sounds.append([t, "hangar_alarm", -26.0 if t < float(cut.leave) else -15.0])
		t += 1.8
	for m in sc.men:
		if float(m.grab_t0) > 0.0:
			s.sounds.append([float(m.grab_t0) + 0.3, "gear_click", -9.0])
		for k in 5:
			s.sounds.append([float(m.t_foot) - 0.5 + 0.21 * float(k), "step", -13.0 - 0.8 * float(k)])
	if not sc.boss.is_empty():
		for k in 4:
			s.sounds.append([float(sc.boss.t_top) - 0.9 + 0.3 * float(k), "step", -13.0])
		s.sounds.append([float(sc.boss.t_press), "gear_click", -8.0])
		s.sounds.append([float(sc.boss.t_press) + 0.2, "door", -8.0])
		s.sounds.append([float(sc.boss.t_shut) - 0.05, "boots_land", -9.0])
	s.sounds.append([float(cut.pilot) + 0.6, "console_beeps", -12.0])
	s.sounds.append([float(cut.helmet) + 1.3, "gear_click", -10.0])
	s.sounds.append([float(cut.handle) + 0.5, "gear_click", -14.0])
	s.sounds.append([float(cut.pilot2) + 0.4, "console_beeps", -12.0])
	s.sounds.append([float(cut.pilot2) + 2.6, "gunship_ride", -9.0])
	s.sounds.append([float(cut.leave) + 0.6, "laat_pass", -4.0])


# ================================================================ the crossing

const TRANSIT := 6.0           ## seconds of the crossing, at the least (the fight is read behind it: it stays as long as that takes)
const DUST := 90               ## streaks going by her
const DUST_BOX := Vector3(70.0, 44.0, 260.0)


## The crossing: her side, wings coming down, the prize burning far beyond
## her. It goes on as long as it is left on screen. opts: kind (the prize's
## model), planet, sky.
static func transit(opts := {}) -> CineShot:
	var o := opts.duplicate()
	var s := CineShots._space(o, Vector3(-24, 128, 0))
	s.length = TRANSIT
	s.cam.near = 0.3
	var rng := RandomNumberGenerator.new()
	rng.seed = 414
	# ---- where she is bound, and the world under it all
	var kind := String(o.get("kind", "munificent"))
	var W := float(CineKit.info(kind).metres)
	var big := CineKit.ship(kind, W, false)
	s.add_child(big)
	CineBreach._dead(big, -10.0)
	var burn := CineBreach._burn(big, W, rng, CineBreach._hull(big), 1.0, 9, 60)
	for i in 5:
		CineBreach._pop(burn, rng, 1.2 + 2.3 * i + rng.randf(), rng.randf_range(0.04, 0.08))
	big.rotation_degrees = Vector3(-5, 38, 9)
	CineShots._planet(s, o, Vector3(-W * 3.2, -W * 4.3, -W * 2.2), W * 3.8)
	# ---- her
	var ship := AttackShuttle.create()
	ship.name = "shuttle"
	s.add_child(ship)
	AttackShuttle.hatch(ship, 0.0)
	AttackShuttle.legs(ship, 0.0)
	var engines := []
	var tails := []
	for i in 6:
		var at := AttackShuttle.spot(ship, "Engine%d" % (i + 1)).origin
		var e := CineKit.engine(at, 0.2, Color(0.62, 0.84, 1.0), float(i) * 2.3)
		ship.add_child(e)
		engines.append(e)
		var tail := CineKit.glow(1.5, Color(0.62, 0.84, 1.0), 1.1, 0.8)
		tail.position = at + Vector3(0, 0, 0.35)
		ship.add_child(tail)
		tails.append(tail)
	var cab := ShuttleCockpit.on(ship)
	var flier := TrooperRig.create(CLONE, Color.WHITE, TrooperRig.look_for({"role": "Pilot", "rank": "private", "reg": "77", "name": "CT-7712", "uid": 912}), false)
	var crew := {"seat": null}
	# ---- what goes by her: the only thing out here that says how fast
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var bm := BoxMesh.new()
	bm.size = Vector3(0.035, 0.035, 1.0)
	mm.mesh = bm
	mm.instance_count = DUST
	var dust := MultiMeshInstance3D.new()
	dust.multimesh = mm
	var dm := StandardMaterial3D.new()
	dm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	dm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	dm.albedo_color = Color(0.72, 0.82, 1.0, 0.32)
	dust.material_override = dm
	dust.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	dust.extra_cull_margin = 400.0
	s.add_child(dust)
	var motes := []
	for i in DUST:
		motes.append([Vector3(rng.randf_range(-0.5, 0.5) * DUST_BOX.x + 8.0, rng.randf_range(-0.5, 0.5) * DUST_BOX.y, rng.randf() * DUST_BOX.z), rng.randf_range(0.7, 1.5), rng.randf_range(1.6, 4.5)])
	s.sounds = [[0.0, "gunship_ride", -8.0], [0.5, "gear_click", -16.0], [2.6, "explosion", -24.0]]
	s.step(func(t: float, _dt: float):
		if crew.seat == null:
			crew.seat = cab.seat(flier)
		var seat: PilotSeat = crew.seat
		CineBreach._burn_frame(burn, t)
		# Her wings come down as she clears the ship, and she settles on her way.
		AttackShuttle.wings(ship, 1.0 - E(t, 0.5, 3.1))
		_engines(engines, 1.15 + 0.08 * sin(t * 7.0))
		for tail in tails:
			CineKit.set_power(tail, 1.0 + 0.12 * sin(t * 9.0 + 1.0))
		ship.position = Vector3(0.0, 0.22 * sin(t * 0.7) + 0.1 * sin(t * 1.9 + 1.0), 0.0)
		ship.rotation = Vector3(deg_to_rad(0.5 * sin(t * 0.6 + 0.5)), deg_to_rad(0.4 * sin(t * 0.43)), deg_to_rad(1.6 * sin(t * 0.52 + 0.8) + 2.2 * (1.0 - E(t, 0.0, 3.5))))
		cab.power(1.0)
		cab.to_throttle(1.0)
		cab.throttle(1.0)
		cab.stick(0.1 * CineLaat._drift(t * 0.8, 3.0), 0.5)
		seat.sway = Vector2(0.8 * CineLaat._drift(t * 0.45, 1.0), 0.8 * CineLaat._drift(t * 0.4, 2.0))
		flier.head_turn = 3.0 * CineLaat._drift(t * 0.3, 5.0)
		# The prize comes round her bow, ever slower: we are never past it.
		var near := 1.0 - exp(-t / 9.0)
		big.position = Vector3(-W * 1.75, W * 0.34, -W * (1.45 - 0.5 * near))
		big.rotation_degrees = Vector3(-5, 38.0 - 9.0 * near, 9)
		for i in DUST:
			var m: Array = motes[i]
			var p: Vector3 = m[0]
			var z := fposmod(p.z + 95.0 * float(m[1]) * t, DUST_BOX.z) - DUST_BOX.z * 0.5
			mm.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3(1.0, 1.0, float(m[2]))), Vector3(p.x, p.y, z)))
		# From off her starboard side: she comes up into the middle of the
		# picture and stays there.
		var come := E(t, 0.0, 5.0)
		var back := 1.0 - exp(-t / 14.0)
		var eye := Vector3(lerpf(50.0, 45.0, back), lerpf(3.4, 5.6, back) + 0.15 * sin(t * 0.33), lerpf(3.0, 9.5, back))
		s.cam.fov = lerpf(31.0, 29.0, back)
		s.shake = 0.05
		s.look(eye, Vector3(0.0, 0.9, lerpf(-9.0, -0.6, come)), 1.2 * sin(t * 0.27)))
	return s


# ================================================================ the landing

## Casper, Dec 22: "once it is done loading, I want another scene where the
## ship lands in the enemy bay, we cut to the pilot pressing a button, and
## then we cut to the rear side of the shuttle where the door opens, the
## clones rush out and assume defensive positions, and the squad leader
## begins to walk, we cut to the squad leader inspecting his weapon up close
## like the LAAT shot, then picking up the pace as he runs out to his squad,
## press his comms and the shuttle flies off, then we cut to combat." (And,
## asked which door: "Nose ramp".)
##
## She comes in through the prize's torn blast doors (CineBreach's bay) and
## stands nose down the bay. The men are planned in the space of where she
## stands (`pad`: the same as her own while she is down), so that she can
## leave without them.
const LAND_AT := Vector3(1.0, 0.0, -4.0)
const L_IN := 5.0              ## she comes in and sets down: her legs are on the deck at L_DOWN
const L_DOWN := 4.2
const L_PILOT := 1.75          ## the pilot's button
const L_HATCH := 1.6           ## her hatch comes down in this
const L_FIRST := 0.1           ## the first man is at its sill this long after it is down
const L_EVERY := 0.42
const L_RUNS := 4.14           ## how fast they come out (the pace "run_to_knee" is entered at)
const L_BOSS := 0.9            ## their leader is on his way this long after the last man is at the sill
const L_WALKS := 2.4           ## ... at a walk this long before he looks his carbine over
const L_PRESS := 0.35          ## into the close-up of his comlink, his hand comes up
const L_LIFT := 1.25           ## ... and she comes off the deck (his fingers are on it by then)
const L_COMMS := 2.75
const L_AWAY := 3.7            ## watching her go
## Where they go down on a knee: an arc before her ramp (degrees off her
## nose, metres from the ramp's foot). Its middle is their leader's.
const COVER := [[-34.0, 9.6], [19.0, 9.4], [-60.0, 9.0], [50.0, 9.4], [-18.0, 6.6], [72.0, 8.6], [-82.0, 8.2]]
const KNEE := "shuttle/run_to_knee"


static func _land_plan(sc: Scene, party: Array) -> Dictionary:
	var pad := sc.pad
	var cut := {"in": 0.0, "pilot": L_IN, "ramp": L_IN + L_PILOT}
	var t_open := float(cut.ramp) + 0.15
	cut["open"] = t_open
	var foot3 := AttackShuttle.spot(sc.ship, "RampFoot").origin
	var foot := Vector2(foot3.x, foot3.z)
	var sprint := "loco/sprint_forward"
	var stride := float(CineHangar.TREADS[sprint].len)
	var enter := float(CineMoves.note("run_to_knee", "enter"))
	var knee_len := CineSteps.length(KNEE)
	var knee_to := CineSteps.root_end(KNEE)
	var per := 1.0 / 4.1
	var t_top := t_open + L_HATCH + L_FIRST
	var last := t_top
	var troopers: Array = party.slice(1, MOST)
	for j in troopers.size():
		var m := _actor(troopers[j], pad)
		var a := deg_to_rad(float(COVER[j % COVER.size()][0]))
		var dir := Vector2(sin(a), -cos(a))
		var spot := foot + dir * float(COVER[j % COVER.size()][1])
		var q := spot - dir * knee_to.origin.z
		var lane := 0.3 if j % 2 == 0 else -0.3
		var from := Vector2(lane, -4.6)
		# Down her bay and her ramp at a run, and round to where he goes down.
		var run := _run_leg(sprint, per, [from, Vector2(lane, -11.8), q - dir * 2.4, q], L_RUNS, L_RUNS, 0.0)
		# (his stride comes out where the stop begins)
		run["c1"] = enter + ceilf((float(run.len) * per - enter) / stride) * stride
		run["blend"] = 0.0
		var at_sill := t_top + L_EVERY * float(j)
		run["t0"] = at_sill - (RAMP_TOP - from.y) / -L_RUNS
		run["t1"] = float(run.t0) + float(run.takes)
		m.legs.append(run)
		var base := _at(q.x, q.y, atan2(dir.x, dir.y))
		var knee := CineHangar._clip_leg(KNEE, float(run.t1), 1.0, 0.0, knee_len, base, 0.05)
		m.legs.append(knee)
		var down := base * knee_to
		m.legs.append({"kind": "stand", "clip": "loco/idle_crouching", "t0": float(knee.t1), "at": _at(down.origin.x, down.origin.z, atan2(dir.x, dir.y)), "phase": 0.37 * float(j), "blend": 0.2})
		m["from"] = float(run.t0)
		m["t_knee"] = float(knee.t0)
		sc.men.append(m)
		last = at_sill
	# ---- their leader: down the ramp at a walk, his carbine looked over,
	# then at a run out to them, and down on a knee among them
	if party.is_empty():
		cut["check"] = last + 2.0
		cut["run"] = float(cut.check) + 0.1
		cut["comms"] = float(cut.run) + 2.0
	else:
		var m := _actor(party[0], pad)
		var easy := float(CineMoves.note("walk_rifle", "speed"))
		var t := last + L_BOSS
		var p0 := Vector2(0.05, -7.5)
		var p1 := p0 + Vector2(0.0, -easy * L_WALKS)
		var walk := _run_leg("shuttle/walk_rifle", 1.0 / easy, [p0, p0.lerp(p1, 0.33), p0.lerp(p1, 0.67), p1], easy, easy, 0.0)
		walk["run"] = false
		walk["blend"] = 0.0
		walk["t0"] = t
		walk["t1"] = t + L_WALKS
		m.legs.append(walk)
		m["from"] = t
		t += L_WALKS
		var looks := CineSteps.length("shuttle/check_walk")
		var p2 := p1 + Vector2(0.0, -easy * looks)
		var check := _run_leg("shuttle/check_walk", 1.0 / easy, [p1, p1.lerp(p2, 0.33), p1.lerp(p2, 0.67), p2], easy, easy, 0.0)
		check["run"] = false
		check["blend"] = 0.05
		check["c1"] = looks
		check["t0"] = t
		check["t1"] = t + looks
		m.legs.append(check)
		m["t_check"] = t
		cut["check"] = t - 0.15
		t += looks
		cut["run"] = t - 0.3
		var w2r := "shuttle/walk_to_run"
		var base := _at(p2.x, p2.y, PI)
		var off := CineHangar._clip_leg(w2r, t, 1.0, 0.0, CineSteps.length(w2r), base, 0.0)
		m.legs.append(off)
		t = float(off.t1)
		var p3 := (base * CineSteps.root_end(w2r)).origin
		var leave := float(CineMoves.note("walk_to_run", "leave"))
		var strides := fposmod(enter - leave, stride)
		var p4 := Vector2(p3.x, p3.z - strides / per)
		var run := _run_leg(sprint, per, [Vector2(p3.x, p3.z), Vector2(p3.x, p3.z).lerp(p4, 0.33), Vector2(p3.x, p3.z).lerp(p4, 0.67), p4], 4.1, 4.1, leave)
		run["blend"] = 0.0
		run["t0"] = t
		run["t1"] = t + float(run.takes)
		m.legs.append(run)
		t = float(run.t1)
		var kb := _at(p4.x, p4.y, PI)
		var knee := CineHangar._clip_leg(KNEE, t, 1.0, 0.0, knee_len, kb, 0.05)
		m.legs.append(knee)
		t = float(knee.t1)
		var down := kb * knee_to
		var there := _at(down.origin.x, down.origin.z, PI)
		m.legs.append({"kind": "stand", "clip": "loco/idle_crouching", "t0": t, "at": there, "phase": 0.0, "blend": 0.2})
		cut["comms"] = t + 0.25
		# (The close-up is of him on his feet, let down to where his head was:
		# the press is a standing man's, and nothing below his chest is seen.)
		var press := CineHangar._clip_leg("shuttle/comm_press", float(cut.comms) + L_PRESS, 1.0, 0.0, CineSteps.length("shuttle/comm_press"), there, 0.0)
		m.legs.append(press)
		m.legs.append({"kind": "stand", "clip": "loco/idle_crouching", "t0": float(press.t1), "at": there, "phase": 0.0, "blend": 0.0})
		m["at"] = there
		sc.boss = m
	cut["lift"] = float(cut.comms) + L_LIFT
	cut["away"] = float(cut.comms) + L_PRESS + CineSteps.length("shuttle/comm_press") if not sc.boss.is_empty() else float(cut.comms) + L_COMMS
	cut["end"] = float(cut.away) + L_AWAY
	return cut


## The men of the landing at the scene's moment.
static func _land_frame(sc: Scene, dt: float) -> void:
	var t := sc.t
	for m in sc.men:
		var rig: TrooperRig = m.rig
		rig.visible = t >= float(m.from)
		if rig.visible:
			_step(sc, m, dt)
	var m := sc.boss
	if m.is_empty():
		return
	var rig: TrooperRig = m.rig
	rig.visible = t >= float(m.from)
	if not rig.visible:
		return
	var leg := _step(sc, m, dt)
	var clip := String(leg.clip)
	if clip == "shuttle/check_walk":
		CineMoves.rifle(rig, "check_walk", t - float(leg.t0))
	var inv := sc.pad.global_transform.affine_inverse()
	var pressing := clip == "shuttle/comm_press"
	# (A clip asked for now is on him the frame after: the close-up comes
	# and goes with it, a frame behind the stretch.)
	sc.comms = bool(m.get("pressed", false))
	m["pressed"] = pressing
	if sc.comms:
		if not m.has("drop"):
			m["drop"] = float(m.get("head_y", 1.2)) - (inv * rig.bone_pos("head")).y
		rig.position.y += float(m.drop)
		rig.one_hand = DropOff.LOW_WAY
		rig.one_hand_w = 1.0
	else:
		rig.one_hand_w = 0.0
		if not pressing:
			m["head_y"] = (inv * rig.bone_pos("head")).y


## The landing in the prize's hangar. opts: party (their leader first), kind,
## ship (ours, far off through the doorway), planet, sky.
static func land(opts := {}) -> CineShot:
	var o := opts.duplicate()
	var s := CineShots._space(o, Vector3(-24, 128, 0))
	s.holds = false
	var rng := RandomNumberGenerator.new()
	rng.seed = 78
	var bay := CineBreach._hangar(s, rng)
	var root: Node3D = bay.root
	var zf := -CineBreach.BAY.z * 0.5
	s.sun.light_energy = 0.0
	s.fill.light_energy = 0.04
	s.env.ambient_light_energy = 0.3
	var ours_kind := String(o.get("ship", "mixoo"))
	var ours := CineKit.ship(ours_kind, float(CineKit.info(ours_kind).metres))
	ours.position = CineBreach.SET_AT + Vector3(-190.0, 95.0, zf - 1500.0)
	ours.rotation_degrees = Vector3(0, 62, 0)
	s.add_child(ours)
	# What the blast threw down the bay is cleared from where she sets down
	# and where they run.
	for c in root.get_children():
		var mi := c as MeshInstance3D
		if mi == null or not (mi.mesh is BoxMesh):
			continue
		var size := (mi.mesh as BoxMesh).size
		if maxf(size.x, size.z) < 2.0 and size.y > 0.045 and mi.position.y < 1.0 and absf(mi.position.x - LAND_AT.x) < 8.5 \
				and mi.position.z > LAND_AT.z - 11.5 and mi.position.z < LAND_AT.z + 30.0:
			mi.visible = false
	# ---- her, and where she stands
	var pad := Node3D.new()
	pad.name = "pad"
	pad.transform = Transform3D(Basis(Vector3.UP, PI), LAND_AT)
	root.add_child(pad)
	var ship := AttackShuttle.create()
	ship.name = "shuttle"
	root.add_child(ship)
	var engines := []
	for i in 6:
		var e := CineKit.engine(AttackShuttle.spot(ship, "Engine%d" % (i + 1)).origin, 0.2, Color(0.62, 0.84, 1.0), float(i) * 2.3)
		ship.add_child(e)
		engines.append(e)
	var lamps := []
	for i in 4:
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.93, 0.82)
		l.light_energy = 0.55
		l.omni_range = 3.2
		l.position = AttackShuttle.spot(ship, "Lamp%d" % (i + 1)).origin
		ship.add_child(l)
		lamps.append(l)
	# Her landing lights, and what falls out of her hatch onto the deck.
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
	var sc := Scene.new()
	sc.ship = ship
	sc.landing = true
	sc.pad = pad
	pad.add_child(sc)
	var cut := _land_plan(sc, o.get("party", []))
	sc.cut = cut
	s.length = float(cut.end)
	s.set_meta("cuts", cut)
	var cab := ShuttleCockpit.on(ship)
	var flier := TrooperRig.create(CLONE, Color.WHITE, TrooperRig.look_for({"role": "Pilot", "rank": "private", "reg": "77", "name": "CT-7712", "uid": 912}), false)
	var crew := {"seat": null}
	var down := Transform3D(Basis(Vector3.UP, PI), LAND_AT)
	var lift := float(cut.lift)
	# ---- what is heard
	s.sounds = [[0.0, "laat_pass", -5.0], [1.2, "gunship_ride", -8.0], [L_DOWN - 0.05, "boots_land", -3.0], [float(cut.pilot) + 0.45, "console_beeps", -12.0],
		[float(cut.open), "door", -7.0], [float(cut.open) + L_HATCH - 0.05, "boots_land", -8.0], [lift - 0.75, "radio_open", -9.0], [lift, "gunship_ride", -7.0],
		[float(cut.away) + 0.8, "laat_pass", -3.0]]
	for m in sc.men:
		for k in 6:
			s.sounds.append([float(m.from) + 1.0 + 0.2 * float(k), "step", -12.0 - float(k)])
		s.sounds.append([float(m.t_knee) + 1.2, "gear_click", -13.0])
	if not sc.boss.is_empty():
		s.sounds.append([float(sc.boss.t_check) + float(CineMoves.note("check_walk", "tug")), "gear_click", -7.0])
	s.cam.near = 0.05
	s.step(func(t: float, _dt: float):
		sc.t = t
		if crew.seat == null:
			crew.seat = cab.seat(flier)
		var seat: PilotSeat = crew.seat
		# ---- the bay: its fires, its failing lamps, sparks off the door frame
		for f in bay.fires:
			var p := 0.7 + 0.3 * sin(t * 8.0 + float(f[2])) * sin(t * 2.7 + float(f[2]) * 2.0)
			CineKit.set_power(f[0], p)
			(f[1] as OmniLight3D).light_energy = 1.1 * p
		for l in bay.lamps:
			((l[0] as MeshInstance3D).material_override as StandardMaterial3D).albedo_color = Color(0.55, 0.75, 1.0) * (1.5 if fposmod(sin(t * 31.0 + float(l[1])) * 43758.5, 1.0) > 0.3 else 0.1)
		var mm: MultiMesh = bay.mm
		for i in (bay.falls as Array).size():
			var f: Array = bay.falls[i]
			var age := fposmod(t + float(f[1]), float(f[2]))
			var size := 1.0 - age / float(f[2])
			mm.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * size), (f[0] as Vector3) + (f[3] as Vector3) * age + Vector3(0, -1.7 * age * age, 0)))
		CineKit.throttle(ours, 0.4)
		# ---- her: in through the doors, down; and off again when he calls
		var at := down
		var power := 0.0
		if t < lift:
			var far := 95.0 * pow(1.0 - clampf(t / 3.5, 0.0, 1.0), 2.2)
			var high := 6.0 - 3.0 * E(t, 1.7, 3.0) - 3.0 * E(t, 2.9, L_DOWN)
			var jolt := CineLaat._ring(t - L_DOWN, 0.7, 0.28) if t > L_DOWN else 0.0
			var hang := E(t, 2.2, 3.2) * (1.0 - E(t, L_DOWN - 0.4, L_DOWN))
			at = Transform3D(Basis(Vector3.UP, PI) * Basis(Vector3.RIGHT, deg_to_rad(-4.0 * (1.0 - E(t, 0.6, 3.4)) + 1.6 * hang - 0.7 * jolt)) * Basis(Vector3.BACK, deg_to_rad(1.6 * hang * sin(t * 1.7))),
				LAND_AT + Vector3(0.12 * hang * sin(t * 1.3), high - 0.035 * jolt, -far))
			AttackShuttle.wings(ship, E(t, 1.8, 3.7))
			AttackShuttle.legs(ship, E(t, 2.0, 3.5))
			power = 1.15 - 0.55 * E(t, 1.0, 3.2) - 0.45 * E(t, L_DOWN, L_DOWN + 1.2) + 0.3 * E(t, lift - 0.9, lift)
		else:
			var u := t - lift
			var go := maxf(u - 2.3, 0.0)
			var jolt := CineLaat._ring(u, 0.7, 0.28)
			at = Transform3D(Basis(Vector3.UP, PI + PI * E(u, 0.8, 3.3)) * Basis(Vector3.RIGHT, deg_to_rad(-1.5 * E(u, 0.0, 1.0) - 3.0 * E(go, 0.0, 1.0) + 0.6 * jolt)) * Basis(Vector3.BACK, deg_to_rad(-7.0 * sin(PI * E(u, 0.8, 3.3)))),
				LAND_AT + Vector3(0.0, 3.2 * E(u, 0.0, 1.7) + 2.6 * E(u, 1.5, 3.1), -6.5 * go * go * E(go, 0.0, 0.8)))
			AttackShuttle.wings(ship, 1.0 - E(u, 1.1, 3.1))
			AttackShuttle.legs(ship, 1.0 - E(u, 0.7, 2.2))
			power = 0.55 + 0.45 * E(u, -0.1, 0.5) + 0.3 * E(go, 0.0, 1.0)
		ship.transform = at
		_engines(engines, power)
		var open := E(t, float(cut.open), float(cut.open) + L_HATCH) * (1.0 - E(t, lift - 2.4, lift - 0.9))
		AttackShuttle.hatch(ship, open)
		spill.light_energy = 5.0 * open
		for b in beams:
			(b[0] as SpotLight3D).light_energy = 2.0
		# ---- her pilot: his eyes on the deck coming up, a button, his hands off
		cab.power(1.0)
		var a2 := t - float(cut.pilot)
		cab.tap("r", ["Dash3"], a2 - 0.3, 0.6)
		var flies := (1.0 - E(t, L_DOWN + 0.2, L_DOWN + 0.7)) + E(t, lift - 0.5, lift)
		cab.to_throttle(clampf(flies, 0.0, 1.0))
		cab.throttle(clampf(power - 0.3, 0.0, 1.0))
		cab.stick(0.1 * CineLaat._drift(t * 0.9, 3.0) * flies, 0.3 * flies)
		seat.sway = Vector2(0.9 * CineLaat._drift(t * 0.45, 1.0), 0.9 * CineLaat._drift(t * 0.4, 2.0))
		flier.head_nod = 1.2 * CineLaat._drift(t * 0.4, 2.0) + float(CineLaat._track(a2, [[0.0, 2.0], [0.25, 12.0], [1.2, 14.0], [1.7, 4.0]]))
		flier.head_turn = 1.5 * CineLaat._drift(t * 0.45, 1.0) + float(CineLaat._track(a2, [[0.0, 0.0], [0.3, -5.0], [1.2, -5.0], [1.7, 0.0]]))
		# ---- the cut we are on
		var X := ship.global_transform
		var D := pad.global_transform
		var R := root.global_transform
		var inside := t >= float(cut.ramp) or t < float(cut.pilot)
		for l in lamps:
			(l as Light3D).visible = t >= float(cut.ramp)
		s.shake = 0.0
		s.cam.near = 0.05
		if t < float(cut.pilot):
			# Low on the prize's deck: the torn doors, and her coming in
			# through them and down.
			var u := t / L_IN
			s.cam.fov = lerpf(50.0, 56.0, u)
			s.shake = 0.25 * E(t, 1.4, 3.0) * (1.0 - E(t, L_DOWN, L_DOWN + 0.6)) + 0.5 * CineLaat._took(t - L_DOWN, 0.1, 0.5)
			var aim := (R * Vector3(0.0, 6.0, zf)).lerp(X * Vector3(0.0, 3.0, -4.0), E(t, 0.2, 2.6))
			s.look(R * Vector3(-12.5, 1.25, 17.0).lerp(Vector3(-12.0, 1.3, 16.4), u), aim, 2.0 * (1.0 - u))
		elif t < float(cut.ramp):
			# The pilot's finger on the button under his screens.
			var u := a2 / L_PILOT
			s.cam.fov = 33.0
			s.shake = 0.03
			s.look(X * Vector3(-0.305, 4.365, -8.0).lerp(Vector3(-0.29, 4.365, -8.0), u), X * Vector3(-0.035, 4.355, -8.05), -2.0)
		elif t < float(cut.check):
			# From out on the deck, where they are bound: her hatch comes
			# down, and they come out of it at a run and go down round us.
			var u := (t - float(cut.ramp)) / (float(cut.check) - float(cut.ramp))
			s.cam.fov = 50.0
			s.look(D * Vector3(7.6, 1.45, -25.8).lerp(Vector3(6.9, 1.35, -26.6), u), D * Vector3(0.3, 1.7, -14.5).lerp(Vector3(0.5, 1.5, -15.5), u))
		elif t < float(cut.run):
			# Close: their leader down the ramp at a walk, his carbine
			# looked over as he comes.
			var B: Transform3D = sc.boss.rig.global_transform
			var u := (t - float(cut.check)) / (float(cut.run) - float(cut.check))
			s.cam.fov = 36.0
			s.look(B * Vector3(lerpf(0.62, 0.5, u), 1.38, lerpf(1.95, 1.75, u)), B * Vector3(0.02, 1.27, 0.25), -1.5)
		elif not sc.comms and t < float(cut.away):
			# From out beyond his men, down at their height: he comes out to
			# them at a run, straight at us, and goes down among them.
			var u := (t - float(cut.run)) / (float(cut.comms) - float(cut.run))
			var he: Vector3 = sc.boss.rig.global_transform.origin if not sc.boss.is_empty() else D * Vector3(0.0, 0.0, -18.0)
			s.cam.fov = lerpf(46.0, 42.0, u)
			s.look(D * Vector3(-1.5, 0.8, -25.2).lerp(Vector3(-1.42, 0.83, -25.05), u), he + Vector3(0.0, lerpf(1.15, 0.9, E(u, 0.55, 0.95)), 0.0))
		elif sc.comms:
			# Close on him: two fingers to the side of his helmet, and behind
			# him she comes off the deck.
			var H: Vector3 = sc.boss.rig.bone_pos("head")
			var u := clampf((t - float(cut.comms)) / L_COMMS, 0.0, 1.0)
			var B: Transform3D = sc.boss.rig.global_transform
			s.cam.fov = 34.0
			s.shake = 0.1 * E(t, lift - 0.2, lift + 0.6)
			s.look(H + B.basis * Vector3(lerpf(0.5, 0.42, u), 0.02, lerpf(1.28, 1.2, u)), H + B.basis * Vector3(-0.02, 0.06, 0.0), 1.5)
		else:
			# From among them: she turns in the air over the deck and goes
			# out the way she came.
			var u := (t - float(cut.away)) / L_AWAY
			s.cam.fov = 50.0
			s.shake = 0.12 * (1.0 - u)
			s.look(D * Vector3(5.6, 0.95, -27.4).lerp(Vector3(5.2, 1.0, -27.0), u), (X * Vector3(0.0, 2.0, 0.0)).lerp(R * Vector3(0.0, 6.5, zf - 10.0), E(u, 0.45, 1.0))))
	return s
