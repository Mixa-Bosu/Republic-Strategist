class_name CrewGuard
extends RefCounted
## The Military Police aboard, who usually carry their rifle in the hub.
##
## Nobody is one to begin with: it goes by the class a clone has now, so the
## room makes his rig with a rifle the day he's trained (`carries`) and
## without one if he goes back to being something else.
##
## He has it in both hands wherever he stands and wherever he walks
## (CrewRifle), with his back to the wall and his eyes on the room. To eat,
## sit down, work or lie down he hangs it up on the way, on the rack that's
## least of a detour, and he takes it from there afterwards. It never goes on
## his back. Most of the time (HOLDS) he goes where he can keep hold of it.
##
## The racks are the war room's, the locker room's and the hangar's
## (`info.pegs`). They're full of spare carbines; for every man of the police
## one peg on each is kept free.

const HOLDS := 0.8             # how often he'd rather stay on his feet with it
const ROOM := 1.1              # metres he wants before him, or he doesn't stand watch there
const FAR := 6.0               # further than that is far enough

var walk: CrewWalk
var pegs: Array = []           # {node, at, stop, rack, by: whose it is now}
var _many := -1
var _faces := {}               # where he stands -> what he looks at there, or INF


func _init(w: CrewWalk, hub: Dictionary, decks: Dictionary) -> void:
	walk = w
	for p in hub.get("pegs", []) + (decks.get("hangar", {}) as Dictionary).get("pegs", []):
		p.by = ""
		pegs.append(p)


## Does he go about the ship with a rifle?
static func carries(t: Dictionary) -> bool:
	return not t.is_empty() and Classes.of(t) == "mp"


## (Soi's on watch as well, but only by the war room's rack.)
static func is_one(m: CrewWalk.Man) -> bool:
	return m.rifle != null and not m.life.get("watch", false)


# ---------------------------------------------------------------- where he stands

## The place as he'd have it: his back to whatever is there to look at, and
## his rifle in his hands. The place itself if he can't stand watch there.
func at(m: CrewWalk.Man, p: Dictionary) -> Dictionary:
	if p.has("guard") and not p.has("watch") and is_one(m):
		# (on the brig's platform: their commander, if he's one of them)
		return p.merged({"watch": true, "kind": "stand"}, true)
	if not walk.on or p.is_empty() or p.has("watch") or p.has("guard") or not is_one(m):
		return p
	var face := _outlook(p)
	if face == Vector3.INF:
		return p
	var mine := p.duplicate()
	mine.face = face
	mine.watch = true
	return mine


## What he looks at there: down the longest open stretch.
func _outlook(p: Dictionary) -> Vector3:
	if p.kind != "stand" or p.has("jobs") or p.has("bed"):
		return Vector3.INF
	if _faces.has(p.at):
		return _faces[p.at]
	var plan: CrewPaths = walk._plans[p.deck]
	var from := Vector2(p.at.x, p.at.z)
	var open := []
	for k in 24:
		var way := Vector2.from_angle(TAU * k / 24.0)
		var d := 0.0
		while d < FAR and plan.is_free(from + way * (d + 0.25)):
			d += 0.25
		open.append(d)
	var best := -1
	var most := 0.0
	for k in 24:
		if minf(open[k], minf(open[(k + 1) % 24], open[(k + 23) % 24])) < ROOM:
			continue
		var sum := 0.0
		for j in range(-4, 5):
			sum += open[posmod(k + j, 24)]
		if sum > most:
			most = sum
			best = k
	var face := Vector3.INF
	if best >= 0:
		var way := Vector2.from_angle(TAU * best / 24.0) * 3.0
		face = p.at + Vector3(way.x, 0, way.y)
	_faces[p.at] = face
	return face


## Of the places he might go, the ones where he keeps it, more often than not.
func rather(m: CrewWalk.Man, some: Array, holds := true) -> Array:
	if not holds or not is_one(m):
		return some
	var few := some.filter(func(p): return at(m, p).has("watch"))
	return few if not few.is_empty() else some


## His post while he's one of them: where it was if he stood there anyway, or
## else a place to stand in the same room. He takes it up when you aren't
## looking, and gives it back the same way.
func mind(m: CrewWalk.Man) -> void:
	var yes := is_one(m)
	if yes == m.post.has("home") or m.doing != CrewWalk.STAY:
		return
	var there := m.place == m.post
	if there and (m.held or m.busy or m.job != null or walk.watched(m)):
		return
	m.post = _post(m) if yes else m.post.home
	if there:
		walk._put(m, m.post)


func _post(m: CrewWalk.Man) -> Dictionary:
	var home := m.post
	if home.has("guard"):
		return home.merged({"home": home, "watch": true}, true)      # (on duty in the brig: he stands where he's put)
	var to := home
	if _outlook(home) == Vector3.INF:
		var some := walk.places.filter(func(p): return p.room == home.room and _outlook(p) != Vector3.INF and not walk.somebodys(p, m) and not walk._shut(p))
		some.sort_custom(func(a, b): return (a.at as Vector3).distance_to(home.at) < (b.at as Vector3).distance_to(home.at))
		if some.is_empty():
			return home.merged({"home": home})
		to = some[0]
	return home.merged({"home": home, "at": to.at, "face": _outlook(to), "kind": "stand", "watch": true,
		"anim": CrewRifle.WATCH, "cycle": [], "turn": 0.0}, true)


# ---------------------------------------------------------------- the racks

## The rifle that goes with his new rig, if it has one.
func rifle_for(m: CrewWalk.Man, rig: TrooperRig) -> CrewRifle:
	if m.life.get("watch", false):
		return CrewRifle.on_rig(rig, m.rifle, walk.room._dressing.get("watch_peg", {})) if rig.armed else null
	if not rig.armed or pegs.is_empty():
		let_go(m)
		return null
	if m.rifle != null:
		return CrewRifle.on_rig(rig, m.rifle, m.rifle.peg)
	# (his first: it's on the rack, waiting for him)
	var at: Vector3 = rig.position if m.post.is_empty() else m.last.origin
	return CrewRifle.on_rig(rig, null, _nearest(m, at, "hub" if absf(at.y) < 20.0 else ("hangar" if at.y < 0.0 else "cockpit"), {}))


## He's off the ship, or it's no longer his.
func let_go(m: CrewWalk.Man) -> void:
	for p in pegs:
		if p.by == m.id:
			p.by = ""
	_many = -1


## The peg he'll hang it on, going from where he is to `to`.
func rack_for(m: CrewWalk.Man, to: Dictionary) -> void:
	if is_one(m) and m.rifle.has:
		m.rifle.peg = _nearest(m, m.rig.position, m.deck, to)


## The free peg that's least out of his way. It's his until he takes another.
func _nearest(m: CrewWalk.Man, from: Vector3, deck: String, to: Dictionary) -> Dictionary:
	tick()
	var best := {}
	var least := INF
	for p in pegs:
		if not p.free or not p.by in ["", m.id]:
			continue
		var d := 0.0
		if p.stop.deck == deck:
			d += from.distance_to(p.stop.at)
		elif p.stop.deck != to.get("deck", ""):
			d += 100.0
		if p.stop.deck == to.get("deck", ""):
			d += (to.at as Vector3).distance_to(p.stop.at)
		elif p.stop.deck != deck:
			d += 100.0
		if d < least:
			least = d
			best = p
	if best.is_empty():
		return m.rifle.peg if m.rifle != null else pegs[0]
	for p in pegs:
		if p.by == m.id:
			p.by = ""
	best.by = m.id
	return best


## A free peg on every rack for each of them, spare rifles on the rest.
func tick() -> void:
	var n := 0
	for id in walk.men:
		var r: TrooperRig = walk.men[id].rig if is_instance_valid(walk.men[id].rig) else null
		if r != null and r.armed and not walk.men[id].life.get("watch", false):
			n += 1
	if n == _many:
		return
	_many = n
	var on_rack := {}
	for p in pegs:
		on_rack[p.rack] = int(on_rack.get(p.rack, 0)) + 1
		p.free = on_rack[p.rack] <= n or p.by != ""
		if p.by == "":
			(p.node as Node3D).visible = not p.free
