class_name VetBreachLanding
extends RefCounted
## The landing outside Odom's door, seen from his doorway: the very one the
## fight is on a minute later (VetLandingView builds it, its floor, its front
## doors, its windows, everybody's furniture, the stairs and the lift), stood
## where his door opens onto it. From in here it has a ceiling, and its
## windows go all the way up; the battle's camera looks in over the top and
## has neither.

const AT := Vector3(10.65, 0, 3.32)     ## its middle, in the flat
const TOP := 2.75
const V := preload("res://scripts/battle/vet_landing_view.gd")


## A tile of the fight's plan, in the flat's metres.
static func cell(c: Vector2i) -> Vector3:
	return AT + Vector3((c.x - 12.5) * BattleView.CELL, 0, (c.y - 5.5) * BattleView.CELL)


static func build(up: Node3D) -> Dictionary:
	var n := Node3D.new()
	n.name = "Landing"
	up.add_child(n)
	n.position = AT
	# (what its builder wants from a battle: where things go, and which tile is where)
	var v := BattleView.new()
	v.cols = VetLanding.PLAN[0].length()
	v.rows = VetLanding.PLAN.size()
	v._scenery = n
	var l: VetLandingView = V.new()
	l.set_process(false)
	l.v = v
	l.rng.seed = 40
	n.add_child(l)
	l.set_process(false)
	l._paint = _paints()
	l._floors()
	l._back_wall()
	# (his own hall is the flat, his own door slides)
	n.get_child(-1).free()
	l.get_child(-1).free()
	(l._leaves["4002"] as Node).free()
	l._window_side()
	l._piers()
	l._stairs()
	l._lift()
	l._things()
	l._car_lamp.shadow_enabled = false
	_above(n, l)
	_city(n)
	l.v = null
	v.free()
	return {"node": n, "stairs": l._stairs_lamp}


static func _paints() -> Dictionary:
	return {
		"wall": VetKit.worn(Color("8a7a62"), 4.0, 0.45, 0.7, 0.05, 0.2), "low": VetKit.worn(Color("5f5140"), 3.0, 0.5, 0.6, 0.05, 0.2),
		"floor": VetKit.worn(Color("4a4038"), 2.4, 0.6, 0.45, 0.1, 0.0), "wood": VetKit.worn(Color("6a452a"), 1.0, 0.7, 0.5, 0.05, 0.1),
		"dark": VetKit.worn(Color("22252b"), 2.0, 0.6, 0.5, 0.3, 0.1), "steel": VetKit.worn(Color("6e747c"), 2.0, 0.5, 0.4, 0.5, 0.1),
		"brass": VetKit.worn(Color("9a7638"), 2.0, 0.5, 0.3, 0.7, 0.1), "cream": VetKit.worn(Color("7d705c"), 5.2, 0.3, 0.5, 0.2, 0.2),
		"runner": VetKit.worn(Color("54382f"), 0.9, 0.7, 0.95, 0.0, 0.0), "hem": VetKit.worn(Color("3a221d"), 0.9, 0.7, 0.95, 0.0, 0.0),
		"tiles": VetKit.worn(Color("5b5f5a"), 1.2, 0.7, 0.5, 0.1, 0.0), "green": VetKit.worn(Color("6a5f58"), 3.4, 0.5, 0.75, 0.0, 0.2),
		"stone": VetKit.worn(Color("4b4d55"), 3.0, 0.7, 0.8, 0.05, 0.2), "frame": VetKit.worn(Color("5b3a22"), 1.2, 0.6, 0.5, 0.05, 0.1),
	}


## The ceiling, and the street side's walls and window posts up to it.
static func _above(n: Node3D, l: VetLandingView) -> void:
	var left := V.LEFT
	var right := V.RIGHT + 0.3
	var z := V.FRONT
	var ends := [left - 11.0, -9.35, 0.0, 8.5, right]
	for i in 4:
		var c := Node3D.new()
		n.add_child(c)
		l._slab(c, Vector3(ends[i], TOP + 0.02, -0.2), Vector3(ends[i + 1], TOP + 0.12, z + 0.3), "cream")
		# (a beam over every few metres of it)
		var x: float = ceilf(ends[i] / 3.4) * 3.4
		while x < ends[i + 1]:
			l._slab(c, Vector3(x - 0.09, TOP - 0.10, 0.0), Vector3(x + 0.09, TOP + 0.02, z), "frame")
			x += 3.4
		VetKit.weld(c)
	var w := Node3D.new()
	n.add_child(w)
	var from := left
	for i in 3:
		var r: Rect2i = VetLanding.WINDOWS[i]
		var a := V.ex(r.position.x)
		var b := V.ex(r.end.x)
		l._slab(w, Vector3(from, 0.95, z), Vector3(a, TOP + 0.05, z + 0.24), "wall")
		l._slab(w, Vector3(a, TOP - 0.18, z), Vector3(b, TOP + 0.05, z + 0.24), "wall")
		for k in 4:
			var x := lerpf(a, b, k / 3.0)
			l._slab(w, Vector3(x - 0.05, 1.2, z + 0.06), Vector3(x + 0.05, TOP, z + 0.16), "steel")
		l._slab(w, Vector3(a, 1.19, z + 0.07), Vector3(b, 1.23, z + 0.15), "steel")
		from = b
	l._slab(w, Vector3(from, 0.95, z), Vector3(right, TOP + 0.05, z + 0.24), "wall")
	l._slab(w, Vector3(V.ex(12) + 0.16, 0.95, V.ez(10) + 0.2), Vector3(V.ex(13) - 0.14, TOP + 0.05, z), "wall")
	# (and under his doorway, between the one floor and the other)
	l._slab(w, Vector3(-9.95, -0.1, -0.36), Vector3(-8.75, 0.0, 0.02), "stone")
	# (the shut doors: a threshold where they have none, and the dark behind them)
	for x: float in [0.85, 14.45]:
		l._slab(w, Vector3(x - 0.56, -0.1, -0.2), Vector3(x + 0.56, 0.0, 0.0), "stone")
	for x: float in [-16.15, 0.85, 14.45]:
		l._slab(w, Vector3(x - 0.70, -0.1, -0.30), Vector3(x + 0.70, 2.4, -0.22), "dark")
	VetKit.weld(w)


## The towers on that side of the house.
static func _city(n: Node3D) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 91
	var c := Node3D.new()
	n.add_child(c)
	var rows := []
	for i in 34:
		var a := rng.randf_range(-1.2, 1.2)
		var d := lerpf(80.0, 480.0, pow(rng.randf(), 1.1))
		rows.append([sin(a) * d, cos(a) * d, rng.randf_range(5.5, 10.5) * (1.0 + d / 800.0), rng.randf_range(80, 116) if rng.randf() < 0.55 else rng.randf_range(128, 205), 1.7 if d < 170.0 else 2.7])
	VetKit.towers(c, rng, V.FOOT, rows)
	VetKit.weld(c)
	for m in c.find_children("*", "MeshInstance3D", true, false):
		(m as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
