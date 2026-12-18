class_name SpaceStats
extends RefCounted
## Small helpers about ships that UI scripts can use without the simulator.

static func max_hull(a: Dictionary) -> float:
	var s: Dictionary = preload("res://scripts/space_combat.gd").SHIPS.get(a.get("ship", ""), {"hull": 1000})
	var h := float(s.hull)
	# Hull plating modules (any mark) make her tougher.
	h *= 1.0 + float(Galaxy.module_fx(a.get("modules", [])).get("hull", 0.0))
	return h
