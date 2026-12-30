class_name RunLipSquad
extends RunSquad
## Droids up on the ground along both sides of a trench: each has a place at its
## edge from which it fires down at you, steps back from there where you can't
## see it, and goes on to the next one as you wade along below.

const NEAR_ := 2.2
const MOST := 11.0

var posts: Array = []            ## [at the edge, behind it]: Vector2 each


func ways() -> RunWays:
	return land.ways_up()


func stand_for(d: RunDroid) -> Dictionary:
	d.orders = ""
	var him := Vector2(d.foe.pos.x, d.foe.pos.z)
	var here := Vector2(d.pos.x, d.pos.z)
	var best := {}
	var least := INF
	for e: Array in posts:
		var a: Vector2 = e[0]
		var far := a.distance_to(him)
		if far < NEAR_ or far > MOST or _by(a, d):
			continue
		# (it stays on its side of the trench)
		if land.ways_up().path(here, e[1]).size() > here.distance_to(e[1]) / RunWays.WIDE * 1.8 + 4.0:
			continue
		var k := here.distance_to(a) * 0.7 + absf(far - 5.0) + _rng.randf() * 2.5
		if k < least:
			least = k
			best = {"hide": _on(e[1]), "out": _on(a), "low": false, "tile": land.dug.tile(a.x, a.y)}
	return best


func _on(p: Vector2) -> Vector3:
	return Vector3(p.x, land.top(p.x, p.y), p.y)


func _by(p: Vector2, d: RunDroid) -> bool:
	for o: RunDroid in up.droids:
		if o == d or not o.alive() or o.stand.is_empty():
			continue
		var q: Vector3 = o.stand.out
		if Vector2(q.x, q.z).distance_to(p) < 1.5:
			return true
	return false
