class_name RunNooks
extends RefCounted
## The side ways of the mine, as a droid sees them: in the mouth of each it can
## stand a step back in the dark, right beside a way somebody comes along.

const BACK := 1.75                ## metres from the middle of the other way
const NEAR := 5.0                 ## not nearer to him than that
const FAR := 21.0
const HE_GOES := 1.5              ## metres a second he makes on the whole

var all: Array[Dictionary] = []   ## {at, by, gone: metres along the right way, or -1}
var _mine: RunMine


func _init(m: RunMine) -> void:
	_mine = m
	for called: String in m.lines_:
		var pts: PackedVector3Array = m.lines_[called].pts
		var long := RunTimber._long(pts)
		if long < BACK * 2.0:
			continue
		for end: float in [0.0, long]:
			var by: Vector3 = m.along(called, end).at
			var at: Vector3 = m.along(called, absf(end - BACK)).at
			if _meets(called, by) and m.space(Vector2(at.x, at.z)) > 0.3 and m.head_room(at) > RunMineWays.CRAWL:
				var gone := m.gone_by(by)
				var on: Vector3 = m.on_main(gone).at
				all.append({"at": at, "by": by, "gone": gone if on.distance_to(by) < 0.9 else -1.0})


## Does another way go by there?
func _meets(called: String, p: Vector3) -> bool:
	for other: String in _mine.lines_:
		if other == called:
			continue
		var pts: PackedVector3Array = _mine.lines_[other].pts
		for i in pts.size() - 1:
			if Geometry3D.get_closest_point_to_segment(p, pts[i], pts[i + 1]).distance_to(p) < 0.6:
				return true
	return false


## One that he comes by soon, and that something at `from` gets to before him
## without meeting him. he, going: where he is and which way he walks.
func ahead(he: Vector3, going: Vector3, from: Vector3) -> Dictionary:
	var gone := _mine.gone_by(he)
	var right := (_mine.on_main(gone).at as Vector3).distance_to(he) < 2.5
	var some := []
	for n in all:
		var d := he.distance_to(n.by)
		if d < NEAR or d > FAR or from.distance_to(n.at) > 32.0:
			continue
		var on := float(n.gone) - gone if right and float(n.gone) >= 0.0 else -1.0
		if on < 0.0 and going.length() > 0.3 and (n.by - he).normalized().dot(going.normalized()) < 0.2:
			continue
		if _mine.sees(he + Vector3.UP * 1.5, n.at + Vector3.UP * 1.1):
			continue
		some.append([on if on >= NEAR and on < FAR + 6.0 else 40.0 + d, n, maxf(d, on)])
	some.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	for e: Array in some.slice(0, 4):
		var way := _mine.tall_ways.path(Vector2(from.x, from.z), Vector2(e[1].at.x, e[1].at.z))
		if way.is_empty() or RunWays.long(way) / RunHunter.SLINK > float(e[2]) / HE_GOES + 2.0:
			continue
		var meets := false
		for p in way:
			meets = meets or p.distance_to(Vector2(he.x, he.z)) < 3.0
		if not meets:
			return e[1]
	return {}
