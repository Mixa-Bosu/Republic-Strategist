class_name ColdShip
extends ColdFight
## General Renn's ship, dead in space (scene 27): Rook, Vale and Chime, and
## whoever was still aboard the Mixoo-1 to go with them. You are not there.
##
## A few droids, two of them in the cabin at the way in, all the others
## between them and his chair. It is won when none is left on the bridge and
## somebody stands beside him. One of the three goes down: lost, that moment.

const THREE := {-3210: "Rook", -3211: "Vale", -3212: "Chime"}

const DARK := 1.1                # seconds the lights take to go down when he is taken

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
	# (it's over: no pointer over his head any more)
	if over == REP or b._ending and result() == REP:
		return []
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


## Taken: the panels go, the picture sinks to his chair, the lights go down, and
## the next one (story/cold/bridge) comes up out of the same dark. It's black
## when battle.finished says so: ColdRun's own black sheet takes over from there.
func _last_look(won: bool) -> float:
	if not won or not _shown():
		return super(won)
	_caption(last_word(REP), true)
	var words := b.hud.get_child(-1) as Control
	words.reparent(b)
	var out_ := b.create_tween()
	out_.tween_property(b.hud, "modulate:a", 0.0, 0.5)
	var secs: float = b.view.cold.taken(beside())
	var dark := ColorRect.new()
	dark.name = "Dark"
	dark.color = Color(0, 0, 0, 0)
	dark.mouse_filter = Control.MOUSE_FILTER_STOP
	b.add_child(dark)
	UITheme.fill(dark)
	var t := dark.create_tween()
	t.tween_interval(secs - DARK - 0.1)
	t.tween_property(dark, "color:a", 1.0, DARK).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	t.parallel().tween_property(words, "modulate:a", 0.0, DARK * 0.7)
	t.tween_interval(0.5)
	var hud: Control = b.hud          # (what is on the battle's own page has to be as it was for the next one)
	t.tween_callback(func():
		hud.modulate.a = 1.0
		dark.queue_free())
	return secs
