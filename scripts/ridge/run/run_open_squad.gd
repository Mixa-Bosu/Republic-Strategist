class_name RunOpenSquad
extends RunSquad
## Droids out in the open: there are no corners to stand behind, so they come
## on a few metres at a time, spread out, and get down in the shell holes that
## lie on their way.

const RING := [7.0, 12.0]        ## metres from you, where they want to be
const HOP := 7.0                 ## as far as one goes at a time
const APART := 2.2

var keeps := false               ## they stay where they are (somebody has to stand by the lamp)


func ways() -> RunWays:
	return land.ways_up()


func stand_for(d: RunDroid) -> Dictionary:
	var closer := d.orders == "press"
	d.orders = ""
	var you := Vector2(d.foe.pos.x, d.foe.pos.z)
	var here := Vector2(d.pos.x, d.pos.z)
	if keeps:
		return {}
	if closer:
		var p: Vector3 = last_seen if last_seen != Vector3.INF else d.foe.pos
		return _spot(d, Vector2(p.x, p.z), false)
	var most := HOP + maxf(0.0, here.distance_to(you) - RING[1])
	var best := {}
	var least := INF
	for h: Dictionary in land.dug.holes:
		var c: Vector2 = h.at
		if float(h.r) < 1.5 or float(h.deep) < 0.55 or c.distance_to(here) > most:
			continue
		var off := c.distance_to(you)
		if off < 5.0 or off > RING[1] + 4.0 or _by(c, d):
			continue
		# (a step up from its middle, on your side of it)
		var p := c + (you - c).normalized() * float(h.r) * 0.35
		var k := c.distance_to(here) + absf(off - 9.0) * 0.5 + _rng.randf() * 3.0
		if k < least:
			least = k
			best = _spot(d, p, true)
	if not best.is_empty() and _rng.randf() < 0.75:
		return best
	for i in 8:
		var a := atan2(here.y - you.y, here.x - you.x) + _rng.randf_range(-0.6, 0.6)
		var p := you + Vector2.from_angle(a) * _rng.randf_range(RING[0], RING[1])
		if p.distance_to(here) > most:
			p = here + (p - here).normalized() * most
		if ways().open(ways().square(p)) and not _by(p, d):
			return _spot(d, p, false)
	return best


func _spot(d: RunDroid, p: Vector2, low: bool) -> Dictionary:
	var at_ := Vector3(p.x, land.stands(p.x, p.y, d.pos.y), p.y)
	return {"hide": at_, "out": at_, "low": low, "tile": land.dug.tile(p.x, p.y)}


func _by(p: Vector2, d: RunDroid) -> bool:
	for o: RunDroid in up.droids:
		if o == d or not o.alive():
			continue
		var q: Vector3 = o.stand.get("hide", o.pos)
		if Vector2(q.x, q.z).distance_to(p) < APART:
			return true
	return false
