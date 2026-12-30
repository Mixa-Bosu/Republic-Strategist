class_name ChargeRun
extends RefCounted
## A man with a DC-15S who runs at a droid fires at it as he goes (RunFire).
## Like the idle fire (Lull) it doesn't touch the rules: nothing is hit by it.
##
## Under a leader's Charge order he does it on a shorter way, and faster.
##
##   ChargeRun.at(fighter, path, from, to, length)   whom he fires at on that run, or {}
##   ChargeRun.goes(fighter, job, left)              each frame of it (Fighter.charging)

const TOP := 5.0                    # metres a second at most: his legs don't go faster in that clip
const LONG := [4.2, 2.6]            # metres of way at least: on his own, and under the order
const AHEAD := [55.0, 66.0]         # degrees off his way at most
const REACH := 15.0                 # tiles
const SETS_OFF := 0.2               # metres into it he starts to fire
const LAST := 1.2                   # and metres before the end he stops
const ROOM := 0.6                   # metres from his line of fire to the next of his own men, at least
const NEAR := 5.0                   # nothing solid in it for so many metres
const GAPS := [0.6, 0.42]           # so much of the time he takes elsewhere between two shots: a run is over soon
const LOUD := -4.0                  # dB, against a shot that counts


## `goes_on`: he has fired on the stretch before, and this one goes straight on from it.
static func at(f: Fighter, path: Array, from: Vector3, to: Vector3, length: float, goes_on := false) -> Dictionary:
	if not f.clone or f.done or (f.rig as TrooperRig).hurt or not RunFire.can(f.rig) or f.view.rules == null or not f.view.shows(f.u):
		return {}
	# (as long as no droid knows of any of them they keep quiet)
	var sight: FieldSight = f.view.rules.sight
	if sight != null and sight.known.is_empty():
		return {}
	var told := int(f.u.get("charge", false))
	if length < LONG[told] and not goes_on:
		return {}
	var way := Vector2(to.x - from.x, to.z - from.z)
	var mid: Vector2i = path[path.size() / 2]
	var best := {}
	var near := INF
	for o: Dictionary in f._foes():
		var him: Fighter = f.view.fighter(o)
		if him == null or him.done or not f.view.shows(o) or VetLanding.spares(f.view.rules, o):
			continue
		var there := Vector2(him.node.position.x - to.x, him.node.position.z - to.z)
		var far := there.length()
		if far > REACH * BattleView.CELL or far < BattleView.CELL or absf(rad_to_deg(way.angle_to(there))) > AHEAD[told]:
			continue
		# (droids aboard a ship are awake or not: there is no FieldSight there)
		if o.get("idle", false) or sight == null and not o.get("awake", true) or not f.view.rules.sight_line(mid, o.cell).ok:
			continue
		if far < near:
			near = far
			best = o
	return best


static func goes(f: Fighter, job: Dictionary, left: float) -> void:
	var foe: Dictionary = job.get("foe", {})
	var him: Fighter = f.view.fighter(foe) if not foe.is_empty() else null
	if him == null or him.done or left < LAST and not job.going_on:
		if f.charging != null:
			f.charging.stop()
			f.charging = null
		return
	if f.charging == null:
		if float(job.s) < SETS_OFF:
			return
		f.charging = RunFire.on_rig(f.rig)
		f.charging.loud = LOUD
		if not f.charging.fired.has_connections():
			f.charging.fired.connect(_past.bind(f))
	var gun := f.charging
	job.fires_at = him
	gun.fx = f.view.fx
	gun.target = him.node
	gun.gaps = GAPS[int(f.u.get("charge", false))]
	gun.lands = func(muzzle: Vector3) -> Array: return _lands(f, foe, muzzle)
	gun.clear = func(muzzle: Vector3, to: Vector3) -> bool: return _free(f, muzzle, to)
	if not gun.on:
		gun.start(him.node, 0.0)


## Where a shot of his ends that goes past the droid, and in what.
static func _lands(f: Fighter, foe: Dictionary, muzzle: Vector3) -> Array:
	var miss: Array = f.view._miss_place(f.u, foe, muzzle)
	var goals: MissionView = f.view.goals
	if goals != null and goals.stops(muzzle, miss[0]):
		var skin := goals.skin(muzzle, miss[0])
		f.view.after(muzzle.distance_to(skin) / BattleFx.SPEED, goals.shield_hit.bind(skin))
		return [skin, "shield"]
	return miss


static func _free(f: Fighter, from: Vector3, to: Vector3) -> bool:
	if f.view.goals != null and f.view.goals.stops(from, to):
		return false
	for m: Dictionary in f.view.rules.alive(f.u.side):
		var mate: Fighter = f.view.fighter(m)
		if mate == null or mate == f:
			continue
		var at := Vector2(mate.node.position.x, mate.node.position.z)
		if Geometry2D.get_closest_point_to_segment(at, Vector2(from.x, from.z), Vector2(to.x, to.z)).distance_to(at) < ROOM:
			return false
	return f.view.solid == null or f.view.solid.between(from, from + (to - from).limit_length(NEAR)).is_empty()


## It has gone by him: he ducks.
static func _past(from: Vector3, _to: Vector3, secs: float, f: Fighter) -> void:
	var him: Fighter = f._job.get("fires_at") if is_instance_valid(f) else null
	if him == null or not is_instance_valid(him):
		return
	f.view.after(secs, func():
		if is_instance_valid(him) and not him.done and him.idle() and him.gaze != null:
			Sfx.play_at("bolt_past", him.node, LOUD, 0.08)
			him.gaze.duck(randf_range(0.5, 1.0))
			him.rock((him.node.position - from).normalized(), 0.45))
