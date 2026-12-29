class_name DroidSharp
extends RefCounted
## How a sharpshooter droid spends its turn (Casper, Dec 23: "Droids never seem
## to go on overwatch, can we make it so a sharpshooter droid class can go on
## overwatch"). A sure shot it takes. Otherwise it finds itself a place with a
## long view, high up if there is one, gets down on a knee and watches the lane
## your men have to come through. It doesn't go looking for anybody.

const SURE := 72              # a shot this good it takes at once, percent (out in the open, seen from a hill)
const PATIENT := 35           # ... and this one will do when it has watched for a round and nobody came
const BEST := 9.0             # tiles it likes to have between itself and you
const CLOSE := 4.0            # ... and it backs off from anyone nearer than this
const STEPS := 12             # how far along their way to it your men are reckoned with
const TURNS := 32             # directions it weighs up
const ENOUGH := 0.2           # of all it could watch: a lane with less than this isn't worth lying down for


static func act(b: Node, u: Dictionary) -> float:
	if b.sight != null:
		b.sight.droids_look()
	# (It gets up from overwatch when its turn begins: Battle._turn_start.)
	var sure: int = SURE
	if int(u.get("watched", -9)) == int(b.round_no) - 1:
		sure = PATIENT if b.trench == null else TrenchWits.FAIR      # (nobody in a trench is a better shot than that)
	var shot: Dictionary = b._best_target(u, foes(b))
	if int(shot.chance) >= sure:
		b._bark(u, "spot", 0.4)
		return b.shoot(u, shot.target)
	var way := way_in(b, u)
	var to := nest(b, u, way)
	var t := 0.0
	if to != u.cell:
		b._bark(u, "go", 0.4)
		t = b.move_unit(u, to)
		if b._ending or int(u.hp) <= 0 or int(u.ap) <= 0:
			return t
		if b.sight != null:
			b.sight.droids_look()
		way = way_in(b, u)
	# (Somebody may have come into view on the way.)
	shot = b._best_target(u, foes(b))
	var look := lane(b, u.cell, b.cone_for(u, 0.0), way)
	if int(shot.chance) >= sure or int(shot.chance) > 0 and float(look.share) < ENOUGH:
		await b.pause(t)
		b._bark(u, "spot", 0.4)
		return b.shoot(u, shot.target)
	b._bark(u, "ready", 0.6, t)
	u.watched = int(b.round_no)      # (_reaction takes this off again when it has fired)
	return t + b.overwatch(u, float(look.dir), t)


## Your men as far as the droids know. (It is after people: a relay is for the
## others to shoot at.)
static func foes(b: Node) -> Array:
	return (b.sight.foes() if b.sight != null else b.alive(Game.REPUBLIC)).filter(func(m): return not m.get("thing", false))


## The ground your men have to cross to get to it: {tile: how much it counts}.
## From where they are, or were last seen, else from where they landed.
static func way_in(b: Node, u: Dictionary) -> Dictionary:
	var from := []
	if b.sight != null:
		for id in b.sight.known:
			from.append(b.sight.known[id].cell)
	else:
		from = b.alive(Game.REPUBLIC).map(func(m): return m.cell)
	var guess: bool = from.is_empty()
	if guess and b.mission != null:
		var start: Array = b.mission.map.get("start", []).duplicate()
		from = start.slice(0, 3) if start.size() > 3 else start
	var out := {}
	var field: Dictionary = b._walk_field([u.cell])
	for c in from:
		var at: Vector2i = c
		out[at] = float(out.get(at, 0.0)) + (2.0 if not guess else 0.5)
		for i in (STEPS if not guess else 999):
			var next := at
			for d in b.DIRS4:
				if int(field.get(at + d, 9999)) < int(field.get(next, 9999)):
					next = at + d
			if next == at or next == u.cell:
				break
			at = next
			# What lies closer to them they reach sooner.
			var w := lerpf(1.0, 0.35, float(i) / STEPS) if not guess else 0.5
			for x in [at] + b.DIRS4.map(func(d): return at + d):
				if b.passable(x):
					out[x] = maxf(float(out.get(x, 0.0)), w * (1.0 if x == at else 0.5))
	return out


## The best place it can get to and still have an action left to watch from.
static func nest(b: Node, u: Dictionary, way: Dictionary) -> Vector2i:
	var options: Dictionary = b.reachable(u, int(u.move)) if int(u.ap) > 1 else {}
	options[u.cell] = 0
	var men := foes(b)
	var cones: Array = b.watchers_of(u).filter(func(w): return b._reckons_with(u.side, w))
	var all := 0.0
	for c in way:
		all += float(way[c])
	# (Coming at your trench with nobody worth a shot, it goes along with the others.)
	if b.trench != null and b.mission != null and not b.mission.guards and int(b._best_target(u, men).chance) < TrenchWits.FAIR:
		var goals: Array = b.mission.pull(u)
		var on: Dictionary = b._walk_field(goals if not goals.is_empty() else b.mission.map.get("start", []))
		for c in options.keys():
			if c != u.cell and int(on.get(c, 999)) > int(on.get(u.cell, 999)) - TrenchWits.GAIN:
				options.erase(c)
		if options.size() > 1:
			options.erase(u.cell)
	var best: Vector2i = u.cell
	var top := -INF
	b._los.clear()
	b._los_on = true
	for c in options:
		var seen := 0.0
		for w in way:
			if Vector2(c).distance_to(Vector2(w)) <= float(u.range) and b.covers(c, w):
				seen += float(way[w])
		var s := 60.0 * seen / maxf(all, 0.01) + 14.0 * float(b.lift.get(c, 0.0)) - float(options[c]) * 0.8
		var near := INF
		for f in men:
			var d := Vector2(c).distance_to(Vector2(f.cell))
			near = minf(near, d)
			if b.line_of_sight(c, f.cell):
				s += float(b.cover(c, f.cell)) * 0.5
		if near < INF:
			s -= absf(near - BEST) * 1.5 + (25.0 if near < CLOSE else 0.0)
		else:
			# Nobody in sight: with its back to something, and something in front.
			var back: int = b.DIRS4.map(func(d): return b.cover_at(c + d)).max()
			if b.trench != null and (b.trench.has(c) or b.trench.dents.has(c)):
				back = maxi(back, Trenches.COVER if b.trench.has(c) else Trenches.DENT_COVER)
			s += 0.25 * back
		for w in cones:
			if b.in_cone(w, c):
				s -= 30.0
		if s > top:
			top = s
			best = c
	b._los_on = false
	return best


## Which way to watch from c: {dir, share: how much of it all the cone takes in}.
static func lane(b: Node, c: Vector2i, cone: Dictionary, way: Dictionary) -> Dictionary:
	var spots := []
	var all := 0.0
	for w in way:
		all += float(way[w])
		var to := Vector2(w - c)
		if w != c and to.length() <= float(cone.range) and b.covers(c, w):
			spots.append([to.angle(), float(way[w])])
	var out := {"dir": PI, "share": 0.0}
	if spots.is_empty():
		# Nothing of it can be seen from here: the way the men are, or came from.
		var mid := Vector2.ZERO
		for w in way:
			mid += Vector2(w) * float(way[w]) / maxf(all, 0.01)
		if not way.is_empty():
			out.dir = (mid - Vector2(c)).angle()
		return out
	for i in TURNS:
		var dir := TAU * i / TURNS
		var got := 0.0
		var lean := 0.0
		for s in spots:
			var off := absf(angle_difference(dir, float(s[0])))
			if off <= float(cone.half):
				got += float(s[1])
				lean += off * float(s[1])
		got -= lean * 0.15        # (the middle of it on them, not the edge)
		if got / maxf(all, 0.01) > float(out.share):
			out = {"dir": dir, "share": got / maxf(all, 0.01)}
	return out
