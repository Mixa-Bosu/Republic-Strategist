class_name ColdShip
extends ColdFight
## General Renn's ship, dead in space (scene 27): Rook, Vale and Chime, and
## whoever was still aboard the Mixoo-1 to go with them. You are not there.
##
## A few droids, two of them in the cabin at the way in, all the others
## between them and his chair. It is won when none is left on the bridge and
## somebody stands beside him. One of the three goes down: lost, that moment.

const THREE := {-3210: "Rook", -3211: "Vale", -3212: "Chime"}

var _lost := ""


func _set_up() -> void:
	var start: Array = b.deck.deploy
	var who: Array = (args.get("men", []) as Array).slice(0, b.MAX_DEPLOY)
	for i in who.size():
		_mine(who[i], start[i])
	_garrison([], droid_count(maxi(3, who.size())))


## A commando beside his chair, a second one if there are many of you.
func _kind_for(_kinds: Array, post: Dictionary, turn: int, _i: int) -> String:
	var n := men.size()
	match String(post.room):
		"bridge":
			return "BX" if turn == 0 or turn == 2 and n >= 7 else "B1"
		"door":
			return "OOM" if turn == 0 else "B1"
	return "B1"


func the_three() -> Array:
	return men.filter(func(m): return THREE.has(int(m.t.uid)))


## Droids that are on the bridge, on their feet.
func guard() -> Array:
	return b.fighters(CIS).filter(func(d): return ColdMaps.BRIDGE.has_point(d.cell))


## Who stands beside him.
func beside() -> Dictionary:
	for m in up():
		if b._cheb(m.cell, ColdMaps.CHAIR) <= 1:
			return m
	return {}


func result() -> String:
	for m in the_three():
		if int(m.hp) <= 0:
			_lost = THREE[int(m.t.uid)]
			return CIS
	if up().is_empty():
		return CIS
	return REP if guard().is_empty() and not beside().is_empty() else ""


func why() -> String:
	return "%s down" % _lost if _lost != "" else String(info.lost)


func fallen() -> Dictionary:
	for m in the_three():
		if int(m.hp) <= 0:
			return m
	return {}


func options(_u: Dictionary) -> Array:
	return []


func goal_state() -> Dictionary:
	return {"title": String(info.title), "lines": [Mission._goal("Capture General Renn: bridge", over == REP or b._ending and result() == REP)],
		"stats": ["Must live: Rook, Vale, Chime"], "rounds_left": -1, "warn": ""}


func marks() -> Array:
	return [{"kind": "spot", "cell": ColdMaps.CHAIR, "col": "gold", "text": "General Renn", "up": -0.9}]


# ================================================================ playing it without you

func pull(u: Dictionary) -> Array:
	if u.side != REP:
		return []
	var c := ColdMaps.CHAIR
	return [c + Vector2i.LEFT, c + Vector2i.UP, c + Vector2i.DOWN].filter(func(p): return b.walkable(p) or p == u.cell)


## The three keep behind the others, if there are others.
func taste(u: Dictionary, c: Vector2i) -> float:
	if u.side != REP or not THREE.has(int(u.t.uid)):
		return 0.0
	var s := 0.0
	for f in b.fighters(CIS):
		if f.get("awake", false) and Vector2(f.cell).distance_to(Vector2(c)) <= 12.0 and b.line_of_sight(c, f.cell):
			s -= 10.0 - b.cover(c, f.cell) * 0.2
	return s


func _last_look(won: bool) -> float:
	if won and _shown():
		_caption(last_word(REP), true)
		return b.view.cold.taken(beside())
	return super(won)
