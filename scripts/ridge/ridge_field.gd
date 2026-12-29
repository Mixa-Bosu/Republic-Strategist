class_name RidgeField
extends Node3D
## What only the ridge has out on its field (RidgeFight): the set behind the
## trench with its three lamps, the wire on its stakes from there to each of the
## holes, and a field telephone and a few sandbags where it ends.

const CELL := Trenches.CELL
const HIGH := 0.46             # the box the set stands on

var _view: BattleView
var _mission: RidgeFight
var _lamps: Array = []         # RidgeKit.Lamp, Hole Three first


static func build(mv: MissionView, m: RidgeFight) -> RidgeField:
	var f := RidgeField.new()
	f.name = "RidgeField"
	f._view = mv.view
	f._mission = m
	mv.add_child(f)
	if m.map.has("set_at"):
		f._all()
	return f


func _ground(p: Vector2) -> float:
	return _view.ground_height(p.x, p.y)


func _all() -> void:
	var dug: Trenches = _mission.b.trench
	var r := RandomNumberGenerator.new()
	r.seed = 501
	var p := LiveSet.new()         # (a tool box: it knows how to make the pieces, and stands nowhere itself)
	# The set, on an ammunition box on the ground behind the trench, between two
	# tiles, so that the wires cross where nobody stands.
	var at: Vector2i = _mission.map.set_at
	var side := 1 if dug.has(at + Vector2i.DOWN) else -1
	var back := -1
	while dug.has(at + Vector2i(back, 0)) or dug.has(at + Vector2i(back, side)):
		back -= 1
	var edge := dug.mid(at) + Vector2(back * CELL + CELL * 0.5 - 0.52, side * CELL * 0.5)
	var foot := Node3D.new()
	foot.position = Vector3(edge.x, _ground(edge) - 0.03, edge.y)
	foot.rotation.y = -PI * 0.5 + 0.12
	add_child(foot)
	var wood := LiveSet.worn(Color("5b5340"), 0.6, 1.0, 0.9, 0.0, 0.2)
	var dark := LiveSet.worn(Color("2b2a26"), 0.5, 0.9, 0.7, 0.3, 0.0)
	p.box(Vector3(0.74, HIGH, 0.42), Vector3(0, HIGH * 0.5, 0), wood, foot)
	for s: float in [-1.0, 1.0]:
		p.box(Vector3(0.05, HIGH + 0.012, 0.44), Vector3(s * 0.27, HIGH * 0.5, 0), dark, foot)
	var top := Node3D.new()
	top.position.y = HIGH
	foot.add_child(top)
	var got := RidgeKit.radio_set(p, top)
	_lamps = got.lamps
	_lamps.reverse()               # (its face is towards the trench, and there they lie from left to right)
	# A wire to each hole, from the back of the set.
	for i in _mission.holes.size():
		var h: Dictionary = _mission.holes[i]
		var post: Vector3 = foot.transform * Vector3((i - 1) * 0.05, HIGH + 0.12, -0.14)
		var end := _at_the_hole(p, h, r)
		RidgeKit.wire(p, self, _stakes(edge, Vector2(end.x, end.z), r), func(q: Vector2) -> float: return _ground(q), r, post, end)
	p.free()


## Stakes stand where four tiles meet, so nobody walks through one, and not in
## a trench or a hole.
func _stakes(from: Vector2, to: Vector2, r: RandomNumberGenerator) -> PackedVector2Array:
	var dug: Trenches = _mission.b.trench
	var way := PackedVector2Array()
	var n := int(from.distance_to(to) / (CELL * 1.5))
	for i in range(1, n + 1):
		var q := from.lerp(to, i / float(n + 1))
		var c := dug.tile(q.x, q.y)
		var best := Vector2.INF
		for dx in [-0.5, 0.5]:
			for dy in [-0.5, 0.5]:
				var k: Vector2 = dug.mid(c) + Vector2(dx, dy) * CELL
				if (best == Vector2.INF or k.distance_to(q) < best.distance_to(q)) and dug.out_of(k.x, k.y) > 0.4 and k.distance_to(to) > CELL * 0.7 \
						and not (way.size() > 0 and way[-1].distance_to(k) < 0.8):
					best = k
		if best != Vector2.INF:
			way.append(best + Vector2(r.randf_range(-0.08, 0.08), r.randf_range(-0.08, 0.08)))
	return way


## The telephone on the near lip of a hole, and bags on the far one. Returns
## where its wire goes in.
func _at_the_hole(p: LiveSet, h: Dictionary, r: RandomNumberGenerator) -> Vector3:
	var mid: Vector2 = h.mid
	var lip := RidgeFight.WIDE * 0.5
	var at := mid + Vector2(-lip * 1.02, 0.0)
	var n := Node3D.new()
	n.position = Vector3(at.x, _ground(at) + 0.005, at.y)
	n.rotation = Vector3(0.0, PI * 0.5 + r.randf_range(-0.3, 0.3), -0.12)
	add_child(n)
	RidgeKit.field_phone(p, n)
	if TrenchView.has():
		for i in 3:
			var a := (i - 1) * 0.72 + r.randf_range(-0.05, 0.05)
			var q := mid + Vector2(cos(a), sin(a) * 1.25) * (lip + 0.62)
			var m := TrenchView.one(["bags_c", "bags_a", "bags_c"][i])
			m.position = Vector3(q.x, _ground(q) - 0.04, q.y)
			m.rotation = Vector3(r.randf_range(-0.05, 0.05), PI * 0.5 - a, r.randf_range(-0.05, 0.05))
			add_child(m)
	return n.position + Vector3(0, 0.12, 0)


func _process(delta: float) -> void:
	for i in _lamps.size():
		var l: RidgeKit.Lamp = _lamps[i]
		l.want = 1.0 if _mission.lamp(i) else 0.0
		l.tick(delta)
