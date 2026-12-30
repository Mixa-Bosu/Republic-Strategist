class_name PlayerCards
extends RefCounted
## Your seat at the card table in the mess. Sit down at the long table by the
## counter and three of the men come over for six hands of All Clear. CardHand
## has the rules and their heads, CardTable the cards and the washers, CrewCards
## their hands, CardPanel your buttons. This has you: where you look, what you're
## holding, and what happens when.
##
## The command room asks what you're looking at (`aim`, `tag`), calls `use` on
## E, gives it the mouse and the keys (`input`) and runs `tick`. Nothing here
## counts for a mission, and nobody reminds you of it.

enum {NONE, SIT, WAIT, PLAY, UP}

const REGULARS := ["torque", "rook", "dumpling"]     # from your left to your right
const OTHERS := ["halves", "tessek", "pike"]         # who comes if one of them can't
const HANDS := 6
const START := 12
const SIT_TIME := 1.35
const UP_TIME := 1.0
const EYE := Vector3(-0.81, 0.59, 0.0)       # from the middle of the table top
const LOOK := Vector3(0.34, 0.135, 0.0)
const HIGHER := 0.27           # metres you look up from there while they come in, or they'd have no heads
const FOV := 54.0
const LONGEST := 45.0                         # seconds anybody has to get here
const FILE := 0.3                             # seconds between one man setting off from the door and the next

var room: Node3D
var table: CardTable
var panel: CardPanel
var arms: CardArms             # your own
var phase := NONE
var t := 0.0
var near := 0.0                # how far the view is in at the table: 0 on your feet, 1 sat there
var fov := FOV
var men: Array = []            # ids, from your left to your right
var hand: CardHand
var purse := [0, 0, 0, 0]
var no := 0                    # hands played
var cursor := Vector2.INF      # (a test has no mouse: where it would be)
var _seat := {}
var _from := {}
var _flow: Flow
var _ask: Wait                 # what you're being asked
var _can := ""                 # and which cards you may click: "hand", "pick" or ""
var _over: CardTable.Piece     # the one under the mouse
var _rise := {}                # piece -> how far it's up out of your hand (0 to 1)
var _off := {}                 # and its place in it, from the middle to the right
var _took: CardTable.Piece     # the one you're laying
var _tally := {}               # id -> [hands his habit showed, with his droid down]
var _flows := {}               # id -> washers he's paid you, all told
var _last := {}                # id -> what he said last
var _itch := 0.0               # seconds till one of them can't help himself again
var _eye := EYE                # where your eyes are, where they look, and how fast that changes
var _eye_v := Vector3.ZERO
var _look := LOOK
var _look_v := Vector3.ZERO
var _up := 0.0                 # how much of HIGHER
var _fov_v := 0.0
var _to := Vector3.INF         # somewhere on the table worth leaning in to, and how much
var _to_k := 0.0
var _coming := {}              # id -> {t, tries, sent}: the men on their way
var _leaves := false
var _again := false
var _said := false             # they've said hello
var _was_busy := false


## Something to wait for: so many seconds, a thing to be so, or a word from you.
class Wait:
	signal done(what: Variant)
	var left := 0.0
	var until := Callable()


## What happens at the table, one thing after the other. Its clock only runs
## while you're there; dropped, whatever was still to come never does.
class Flow:
	var waits: Array[Wait] = []

	func secs(n: float) -> Signal:
		var w := Wait.new()
		w.left = n
		waits.append(w)
		return w.done

	func when(it: Callable) -> Signal:
		var w := Wait.new()
		w.until = it
		waits.append(w)
		return w.done

	func later(n: float, what: Callable) -> void:
		secs(n).connect(func(_x): what.call())

	func tick(delta: float) -> void:
		for w in waits.duplicate():
			if w.until.is_valid():
				if not w.until.call():
					continue
			else:
				w.left -= delta
				if w.left > 0.0:
					continue
			waits.erase(w)
			w.done.emit(null)


func _init(r: Node3D) -> void:
	room = r
	var mess: Node3D = room._dressing.get("mess")
	if mess == null or not room._dressing.has("card_seats"):
		return
	table = CardTable.new()
	mess.add_child(table)
	table.position = (room._dressing.card_table as Vector3) + Vector3(0, CardTable.OVER, 0)
	RoomDressing._set_layer(table, RoomDressing.ANNEX_LAYER)


## Are you sat at it, or on your way there or up again?
func sits() -> bool:
	return phase != NONE


## The mouse is yours to point with.
func points() -> bool:
	return phase in [WAIT, PLAY]


# ---------------------------------------------------------------- the empty table

## A game nobody has to play: only once the men walk the ship, and not while
## they mourn.
func open() -> bool:
	return table != null and room._roam.on and not room._roam.closed("mess") and Game.phase == "campaign" and Game.mourning() == ""


## Can he come and sit down?
func _fit(id: String) -> bool:
	var m: CrewWalk.Man = room._roam.men.get(id)
	return m != null and m.rig != null and m.body != null and not m.held and not Cast.gone(id) and not Cast.away(id) and not room._roam.hurt(id)


## Who'd be at the table now, from your left to your right.
func who() -> Array:
	var out := []
	for id in REGULARS:
		if _fit(id):
			out.append(id)
	var spare := OTHERS.filter(func(id): return _fit(id))
	var line := []
	for id in REGULARS:
		if id in out:
			line.append(id)
		elif not spare.is_empty():
			line.append(spare.pop_front())
	return line


func aim(o: Vector3, d: Vector3, best: float, was: String) -> Array:
	if phase != NONE or not open() or was != "":
		return []
	var mid: Vector3 = table.global_transform * Vector3(-0.1, -0.12, 0.0)
	var at := HubWalk.ray_cylinder(o, d, mid, 0.42, 0.3)
	var on := HubWalk.ray_cylinder(o, d, room._dressing.card_seats[0][0], 0.42, 0.55)
	var hit := minf(at if at >= 0.0 else INF, on if on >= 0.0 else INF)
	return ["cards", hit] if hit < best else []


func tag() -> Dictionary:
	var n := who().size()
	var out := {"id": "cards", "at": table.global_transform * Vector3(0.12, 0.05, 0.0), "lift": 40.0, "title": "Card table", "sub": "Players aboard: %d of 3" % n, "keys": []}
	if n >= 3:
		out.sub = "All Clear, 6 hands"
		if _reaches():
			out.keys = [["E", "Sit down"]]
		else:
			out.sub = "Your seat: other side"
	return out


## Can you get into your seat from where you stand?
func _reaches() -> bool:
	var s: Array = room._dressing.card_seats[0]
	var ahead: Vector3 = ((s[1] - s[0]) as Vector3) * Vector3(1, 0, 1)
	return ((room._walk.pos as Vector3) - (s[0] as Vector3)).dot(ahead.normalized()) < 0.1


func use() -> void:
	if phase != NONE or not open() or who().size() < 3 or not _reaches():
		return
	var w: HubWalk = room._walk
	var s: Array = room._dressing.card_seats[0]
	_seat = {"at": s[0], "face": s[1]}
	_from = {"pos": w.pos, "yaw": w.yaw, "pitch": w.pitch}
	w.vel = Vector3.ZERO
	phase = SIT
	t = 0.0
	near = 0.0
	fov = FOV
	_eye = EYE
	_look = LOOK + Vector3(0, HIGHER, 0)
	_eye_v = Vector3.ZERO
	_look_v = Vector3.ZERO
	_fov_v = 0.0
	_to_k = 0.0
	_up = 1.0
	_leaves = false
	_again = false
	_said = false
	Sfx.play("armour_move", 0.0, 0.06)
	room._chat.at_cards = true
	room._chat.quiet()
	room._hud.at_table(true)
	table.put_away()
	_flow = Flow.new()
	_call_them()
	_make_panel()
	_make_arms()


# ---------------------------------------------------------------- the men

func _call_them() -> void:
	men = who()
	_coming.clear()
	for i in men.size():
		var m := _man(i + 1)
		m.busy = true
		m.left = 600.0
		_coming[men[i]] = {"t": 0.0, "wait": 0.0, "sent": false, "door": false}


func _man(seat: int) -> CrewWalk.Man:
	return room._roam.men.get(men[seat - 1]) if seat > 0 and seat <= men.size() else null


## What a man does at the table, or null while he isn't sat there.
func _at(seat: int) -> CrewCards:
	var m := _man(seat)
	return m.meal as CrewCards if m != null and m.meal is CrewCards and m.place.get("cards", 0) == seat else null


func _place(seat: int) -> Dictionary:
	var s: Array = room._dressing.card_seats[seat]
	return {"name": "card seat %d" % seat, "room": "mess", "deck": "hub", "at": s[0], "face": s[1], "kind": "eat", "cards": seat}


## Somebody in the room with you walks over; whoever is somewhere else comes in
## at the door: the one for the seat at the far end first, or he'd have to get
## past the others.
func _bring(delta: float) -> void:
	var crew: CrewWalk = room._roam
	for i in range(men.size() - 1, -1, -1):
		var id: String = men[i]
		var c: Dictionary = _coming[id]
		var m := _man(i + 1)
		if m == null or m.rig == null:
			continue
		c.t += delta
		if m.place.has("cards") and int(m.place.cards) == i + 1 and (m.doing != CrewWalk.STAY or m.meal is CrewCards):
			c.sent = true
			continue
		c.wait -= delta
		if c.wait > 0.0:
			continue
		c.wait = 0.4
		if m.leg != "" or m.doing in [CrewWalk.SERVE, CrewWalk.RUN]:
			if c.t < 12.0 or crew.watched(m):
				continue
		var here: bool = CrewLife.room_at(m.rig.position) == "mess"
		if not crew.watched(m) and (not here or m.meal != null or m.bench != null) and not c.sent and not c.door:
			var by := _by_door(m)
			if by.is_empty():
				continue
			crew._put(m, by)
			m.busy = true
			m.left = 600.0
			c.door = true
			if i < men.size() - 1:
				c.wait = FILE * (men.size() - 1 - i)
				continue
		if not crew.go(m, _place(i + 1)) and c.t > LONGEST:
			crew._put(m, _place(i + 1))
			m.busy = true
		c.wait = 1.5
	if t > LONGEST + 15.0 and not _all_here():
		# (whoever that is, he isn't coming)
		room.toast("Card table: players missing")
		_leaves = true


## A spot outside the mess door that you can't see, behind whoever came to stand
## there before, so that they walk in one after the other.
func _by_door(m: CrewWalk.Man) -> Dictionary:
	var crew: CrewWalk = room._roam
	var plan: CrewPaths = crew._plans.get("hub")
	var door: Dictionary = room._dressing.get("mess_door", {})
	if plan == null or door.is_empty():
		return {}
	var at := CrewWalk._flat(door.at)
	var seat := CrewWalk._flat(room._dressing.card_seats[2][0])
	var out := (CrewWalk._flat(RoomDressing.wall_out(RoomDressing.MESS_WALL)) * -1.0).normalized()
	var along := Vector2(-out.y, out.x)
	for step: Vector2 in [Vector2(0.95, 0), Vector2(1.8, 0), Vector2(2.65, 0), Vector2(0.95, 0.95), Vector2(0.95, -0.95), Vector2(0.95, 1.9), Vector2(0.95, -1.9), Vector2(0.95, 2.85), Vector2(0.95, -2.85)]:
		var p := plan.nearest(at + out * step.x + along * step.y)
		if p.distance_to(at) > 4.5 or p.distance_to(seat) < at.distance_to(seat) - 0.2:
			continue
		if crew.men.values().any(func(o: CrewWalk.Man): return o != m and o.rig != null and (o.pos().distance_to(p) < 0.8 or CrewWalk._flat(o.place.at).distance_to(p) < 0.8)):
			continue
		return {"name": "by the mess door", "room": "", "deck": "hub", "at": Vector3(p.x, RoomDressing.floor_at(p), p.y), "face": Vector3(at.x, 0, at.y), "kind": "stand"}
	return {}


func _all_here() -> bool:
	for s in [1, 2, 3]:
		if _at(s) == null or not _at(s).plays():
			return false
	return true


## Are they all in their seats, or as good as?
func _nearly_down() -> bool:
	for s in [1, 2, 3]:
		if _at(s) == null or _man(s).bench != null and _man(s).bench.u < 0.6:
			return false
	return true


## Enough of them to begin: all three sat down, and the man who deals has his
## hands free. (The others may still have a pack to put away.)
func _sat_down() -> bool:
	for s in [1, 2, 3]:
		if _at(s) == null or _man(s).doing != CrewWalk.STAY:
			return false
	return _at(2).plays()


func _let_go() -> void:
	var wait := randf_range(0.8, 1.6)
	for i in men.size():
		var m := _man(i + 1)
		if m == null:
			continue
		m.busy = false
		m.left = wait
		wait += randf_range(1.2, 3.5)
		if m.meal is CrewCards:
			m.meal.frozen = false
			m.meal.play("")
			m.meal.look(Vector3.INF)
	men = []


func _name(seat: int) -> String:
	return "You" if seat == 0 else Cast.short_of(men[seat - 1])


func _does(seat: int, what: String, some := {}) -> void:
	var c := _at(seat)
	if c != null:
		c.play(what, some)


## They all look there, one a little after the other.
func _look_all(at: Vector3, but := -1) -> void:
	for s in [1, 2, 3]:
		if s != but and _at(s) != null:
			_at(s).look(at, randf_range(0.05, 0.6))


func _face_of(seat: int) -> Vector3:
	var m := _man(seat)
	return room._camera.global_position if m == null or m.rig == null else m.rig.global_position + Vector3(0, 1.3, 0)


## He says it, if nobody else is saying something.
func _says(seat: int, what: String) -> void:
	if seat < 1:
		return
	var id: String = men[seat - 1]
	var text := CardLines.of(id, what, _last.get(id, ""))
	_last[id] = text
	_tell(id, text)


func _tell(id: String, text: String) -> void:
	room._chat._hi.hush()
	room._chat.remark(id, text)


## Sat this close, a box over his head would be off your screen: it hangs from
## the top of his helmet, clear of what else is up there.
func _hang_words() -> void:
	var box: OverheadBox = room._chat._hi
	if box.over:
		return
	for s in [1, 2, 3]:
		var m := _man(s)
		if m == null or m.rig == null or box.rig != m.rig or _at(s) == null:
			continue
		var cam: Camera3D = room._camera
		var top := m.rig.global_position + m.rig.global_basis.z * 0.12 + Vector3(0, 1.47, 0)
		if cam.is_position_behind(top):
			return
		box.small = 0.80 * tan(deg_to_rad(cam.fov) / 2.0) / tan(deg_to_rad(36.0))
		var size: Vector2 = room.get_viewport().get_visible_rect().size
		var has := box.on_screen(cam).size
		if has.x < 1.0:
			has = Vector2(200, 60)
		var at := cam.unproject_position(top)
		at.y = clampf(at.y, has.y + 20.0, size.y * 0.5)
		var least := 12.0
		var most := size.x - 12.0
		if panel != null and panel.visible:
			var r := panel.corner()
			if at.y - has.y - 14.0 < r.end.y:
				least = r.end.x + 10.0
		for r: Rect2 in room._hud.top_right():
			if at.y - has.y - 14.0 < r.end.y and r.size.x < 300.0:
				most = minf(most, r.position.x - 10.0)
		at.x = clampf(at.x, least + has.x / 2.0, maxf(least + has.x / 2.0, most - has.x / 2.0))
		box.spot = cam.project_position(at, -(cam.global_transform.affine_inverse() * top).z)


func _quiet() -> bool:
	return room._chat._hi.over or room._chat._hi.said()


# ---------------------------------------------------------------- your side of it

func _make_panel() -> void:
	if panel != null:
		panel.queue_free()
	panel = CardPanel.new()
	room._hud.add_child(panel)
	panel.chose.connect(_choose)
	panel.rules_asked.connect(func(): panel.rules("Back to the table"))
	panel.left.connect(func(): _leaves = true)
	panel.sheet_done.connect(_sheet_done)
	panel.visible = false


func _make_arms() -> void:
	if arms == null:
		arms = CardArms.sat(table)


## While the ship gets ready (RoomWarm): your arms over the table, or the first
## sight of them would hold everything up.
func warm(on: bool) -> void:
	if table == null:
		return
	_make_arms()
	arms.below = 0.0 if on else 1.0
	arms.want_below = arms.below
	arms.tick_at(table.global_transform * Transform3D(Basis.looking_at(LOOK - EYE), EYE), FOV, Vector2(1280, 720), 0.0)


func _story() -> Dictionary:
	if not Game.story.has("cards"):
		Game.story.cards = {"sittings": 0, "won": 0, "memory": {}, "seen": {}, "paid": {}, "turn": -1}
	return Game.story.cards


func _sheet_done(what: String) -> void:
	var s := _story()
	if not s.has("rules"):
		s.rules = true
		Game.queue_save()
	if what == "leave":
		_leaves = true
	elif what == "again":
		_again = true


func _choose(what: Variant) -> void:
	if _ask == null:
		return
	var a := _ask
	_ask = null
	_can = ""
	_hover(null)
	for p in table.pieces:
		p.rim_to = 0.0
	panel.buttons([])
	a.done.emit(what)


## Asks you, and waits for the answer.
func _asks() -> Signal:
	_ask = Wait.new()
	return _ask.done


## A click, or a key. True if it was meant for the table.
func input(event: InputEvent) -> bool:
	if not sits():
		return false
	if event is InputEventMouseMotion:
		return true
	if event is InputEventMouseButton:
		if event.pressed and event.button_index == MOUSE_BUTTON_LEFT and points() and _over != null and _can != "" and not panel.over_pane(_mouse()):
			_click(_over)
		return true
	if event is InputEventKey:
		if not event.pressed or event.echo:
			return true
		if points() and panel.key(event.keycode):
			return true
		return event.keycode != KEY_ESCAPE
	return false


func _mouse() -> Vector2:
	return room.get_viewport().get_mouse_position() if cursor == Vector2.INF else cursor


func _click(p: CardTable.Piece) -> void:
	if _can == "hand":
		_took = p
		_choose("droid" if p.droid else "trooper")
	elif _can == "pick" and p.card != null:
		_choose(p.card)


## What the mouse is over: a card of yours, or one of theirs you may turn over.
func _point() -> void:
	if _can == "" or panel.over_pane(_mouse()) or not room.get_window().has_focus() and cursor == Vector2.INF:
		_hover(null)
		return
	var cam: Camera3D = room._camera
	var inv := table.global_transform.affine_inverse()
	var m := _mouse()
	var o := inv * cam.project_ray_origin(m)
	var d := inv.basis * cam.project_ray_normal(m)
	var some: Array = table.stacks[0] if _can == "hand" else hand.left.map(func(c): return table.piece_of(c))
	var it: CardTable.Piece = null
	if _can == "hand":
		# (where it would lie without the mouse on it, or it'd slip away from under it)
		_level = true
		it = table.under(o, d, some)
		_level = false
		if it == null and _over != null:
			it = table.under(o, d, [_over])
	else:
		it = table.under(o, d, some)
	_hover(it)


var _level := false

func _hover(p: CardTable.Piece) -> void:
	if p == _over:
		return
	if _over != null and _can == "pick":
		_over.gold = false
	_over = p
	_to_k = 0.0
	if p == null:
		return
	if _can == "hand":
		Sfx.play("ui_hover")
	elif _can == "pick":
		p.gold = true
		_to = p.home.at + Vector3(0.18, 0.22, 0.0)
		_to_k = 0.34
		Sfx.play("ui_hover")
		if hand.reach(p.card):
			# (a hand comes near it, and he can't help himself)
			_flow.later(0.26, func():
				if _over == p and _can == "pick":
					_habit(p.seat))
		_at(p.seat).look(room._camera.global_position, 0.1)


# ---------------------------------------------------------------- a frame of it

## True while you're sat there (you don't walk).
func tick(delta: float) -> bool:
	if table == null:
		return false
	if phase == NONE:
		if _tidies > 0.0:
			_tidies -= delta
			table.tick(delta)
		return false
	if not room.walking or room._lifting or room._deck != "hub" or (phase in [WAIT, PLAY] and _strayed()):
		clear()
		return false
	var busy: bool = room._ui_busy() or panel.sheet_open()
	panel.visible = points() and not room._ui_busy()
	for s in [1, 2, 3]:
		if _at(s) != null:
			_at(s).frozen = busy
	t += delta if not busy or phase != WAIT else 0.0
	var w: HubWalk = room._walk
	w._stride *= exp(-8.0 * delta)
	match phase:
		SIT:
			near = TrooperRig.ease(t / SIT_TIME)
			_bring(delta)
			if t >= SIT_TIME:
				near = 1.0
				phase = WAIT
				t = 0.0
				_sat()
		WAIT:
			_bring(delta)
			var here := [1, 2, 3].filter(func(s): return _at(s) != null).size()
			panel.prompt("Players: %d of 3" % here, "On their way over" if here < 3 else "")
			if _sat_down() and not panel.sheet_open():
				phase = PLAY
				t = 0.0
				_sitting()
		PLAY:
			if not busy and not _all_there():
				# (one of them has been called away)
				room.toast("Card table: game called off")
				_leaves = true
		UP:
			near = 1.0 - TrooperRig.ease(t / UP_TIME)
			if t >= UP_TIME:
				_done()
				return false
	if _leaves and points():
		_get_up()
	if not busy:
		_flow.tick(delta)
		_itching(delta)
	if points():
		_point()
	_view(delta)
	_hang_words()
	if not busy:
		_raise(delta)
	arms.tick_at(room.eyes(), lerpf(room.WALK_FOV, fov, near), room.get_viewport().get_visible_rect().size, 0.0 if busy else delta)
	table.tick(0.0 if busy else delta)      # (your cards stay in your hand, wherever you look)
	_plates(delta)
	return true


func _all_there() -> bool:
	for s in [1, 2, 3]:
		if _at(s) == null or _man(s).rig == null or _man(s).doing != CrewWalk.STAY or room._roam.hurt(men[s - 1]):
			return false
	return true


## Have you been put somewhere else (the Tab menu)?
func _strayed() -> bool:
	return (room._walk.pos as Vector3).distance_to(_you_at()) > 0.8


func _you_at() -> Vector3:
	var p: Vector3 = table.global_transform * EYE
	return Vector3(p.x, 0.0, p.z)


## Down over the bench, and then your eyes go where the game is.
func _view(delta: float) -> void:
	var w: HubWalk = room._walk
	var to_eye := EYE
	var to_look := LOOK
	var to_fov := FOV
	if points() and room.get_viewport() != null and not panel.sheet_open():
		var size: Vector2 = room.get_viewport().get_visible_rect().size
		var m := ((_mouse() / size) * 2.0 - Vector2.ONE).clamp(-Vector2.ONE, Vector2.ONE)
		to_look += Vector3(0.0, -m.y * 0.045, m.x * 0.13)
	if _to_k > 0.0:
		to_look = to_look.lerp(_to, _to_k)
		to_eye = to_eye.lerp(_to, _to_k * 0.32)
		to_fov -= 16.0 * _to_k
	var on := _spring(_eye, _eye_v, to_eye, delta)
	_eye = on[0]
	_eye_v = on[1]
	_up = lerpf(_up, 0.0 if phase == PLAY or _nearly_down() else 1.0, 1.0 - exp(-1.7 * delta))
	to_look.y += HIGHER * _up
	on = _spring(_look, _look_v, to_look, delta)
	_look = on[0]
	_look_v = on[1]
	on = _spring(Vector3(fov, 0, 0), Vector3(_fov_v, 0, 0), Vector3(to_fov, 0, 0), delta)
	fov = on[0].x
	_fov_v = on[1].x
	var eye: Vector3 = table.global_transform * _eye
	var d: Vector3 = (table.global_transform * _look - eye).normalized()
	var yaw := atan2(-d.x, -d.z)
	var pitch := asin(clampf(d.y, -1.0, 1.0))
	if phase == SIT:
		var u := clampf(t / SIT_TIME, 0.0, 1.0)
		var k := TrooperRig.ease(minf(1.0, u * 1.15))
		w.pos = (_from.pos as Vector3).lerp(Vector3(eye.x, 0.0, eye.z), k)
		w.tall = lerpf(HubWalk.EYE, eye.y, TrooperRig.ease(maxf(0.0, u * 1.35 - 0.35))) + 0.05 * sin(PI * minf(1.0, u * 1.6))
		w.yaw = lerp_angle(_from.yaw, yaw, near)
		w.pitch = lerpf(_from.pitch, pitch, near)
	elif phase == UP:
		var k := 1.0 - near
		w.pos = (_from.pos as Vector3).lerp(_from.to, k)
		w.tall = lerpf(_from.tall, HubWalk.EYE, TrooperRig.ease(t / (UP_TIME * 0.85)))
		w.pitch = lerpf(_from.pitch, -0.12, k)
	else:
		w.pos = Vector3(eye.x, 0.0, eye.z)
		w.tall = eye.y
		w.yaw = yaw
		w.pitch = pitch


## Towards `to` without a jerk: [where it is, how fast it goes].
static func _spring(at: Vector3, v: Vector3, to: Vector3, delta: float, pull := 5.5) -> Array:
	var off := at - to
	var b := v + off * pull
	var left := exp(-pull * delta)
	return [to + (off + b * delta) * left, (v - b * pull * delta) * left]


## How wide the view is (the command room asks).
func wide(walk: float) -> float:
	return lerpf(walk, fov, near)


## A card in your hand, as the table has it.
func _held(p: CardTable.Piece) -> CardTable.Pose:
	return arms.pose_of(arms.card(float(_off.get(p, 0.0)), 0.0 if _level else 0.022 * float(_rise.get(p, 0.0))))


## They close up as one goes, and the one under the mouse stands out.
func _raise(delta: float) -> void:
	arms.low = lerpf(arms.low, 0.0 if _can == "hand" else 1.0, 1.0 - exp(-5.0 * delta))
	var mine: Array = table.stacks[0]
	for i in mine.size():
		var p: CardTable.Piece = mine[i]
		var off := i - (mine.size() - 1) / 2.0
		_off[p] = lerpf(float(_off.get(p, off)), off, 1.0 - exp(-9.0 * delta))
		_rise[p] = lerpf(float(_rise.get(p, 0.0)), 1.0 if p == _over and _can == "hand" else 0.0, 1.0 - exp(-14.0 * delta))


## Everybody's plate stands just behind his washers.
func _plates(delta: float) -> void:
	if not panel.visible:
		return
	var cam: Camera3D = room._camera
	var at := {}
	var edge := {}
	for s in men.size() + 1:
		if s > 0 and (_at(s) == null or _man(s).rig == null) or s == 0 and phase != PLAY:
			continue
		var pile: Vector2 = CardTable.SPOT[s].pile
		var p := Vector3(pile.x + 0.074, 0.0, pile.y)
		if cam.is_position_behind(table.global_transform * p):
			continue
		var id: String = "you" if s == 0 else men[s - 1]
		at[id] = cam.unproject_position(table.global_transform * p)
		if s in [1, 3]:
			p.z = CardTable.SPOT[s].stack.y + signf(pile.y) * 0.070
			edge[id] = cam.unproject_position(table.global_transform * p).x
	panel.hang(at, edge, room._chat.on_screen(cam) + arms.covers(cam), room._hud.top_right(), delta)


# ---------------------------------------------------------------- a sitting

func _sat() -> void:
	panel.count("Hands: %d" % HANDS)
	panel.seat([["you", "You"]] + men.map(func(id): return [id, Cast.short_of(id)]))
	if not _story().has("rules"):
		panel.rules("Deal me in")


## From the first washer to the last hand. (Its waits are _flow's: when you get
## up in the middle of it, the rest of it never comes.)
func _sitting() -> void:
	purse = [START, START, START, START]
	no = 0
	_tally = {}
	_flows = {}
	for id in men:
		_tally[id] = [0, 0]
		_flows[id] = 0
	for s in 4:
		_washers(s)
		_plate(s).says("")
	panel.count("Hand 1 of %d" % HANDS)
	panel.prompt("")
	await _flow.secs(0.25)
	if not _said:
		_hellos()
	Sfx.play("washer", -3.0, 0.05)
	table.hand_out()
	await _flow.secs(0.5)      # (the last of them land while the cards are gathered in)
	while no < HANDS:
		panel.count("Hand %d of %d" % [no + 1, HANDS])
		await _one_hand()
		no += 1
	_ended()


func _plate(seat: int) -> CardPanel.Plate:
	return panel.plates["you" if seat == 0 else men[seat - 1]]


func _washers(seat: int) -> void:
	_plate(seat).washers(purse[seat])


func _hellos() -> void:
	_said = true
	var new: bool = int(_story().sittings) == 0
	var line := [1, 2, 3]
	if not new:
		line.shuffle()
		line = line.slice(0, 1)
	for s in line:
		await _flow.when(_quiet)
		_says(s, "hello" if new else "back")
		await _flow.secs(0.5)


func _one_hand() -> void:
	hand = CardHand.new([CardHand.YOU] + men, no % 4, _story().memory)
	for s in 4:
		_plate(s).says("")
	panel.turn_of("")
	panel.prompt("")
	_look_all(Vector3.INF)
	# Everything in to the man in the middle, a shuffle, and three each.
	var mine: Array = table.laid[0]
	if arms.want_below == 0.0 and not mine.is_empty():
		_sweep(mine)
		await _flow.secs(CardArms.SHOVES - 0.08)
	var secs := table.gather(0.42 if arms.want_below == 0.0 else 0.0)
	arms.want_below = 1.0
	_does(2, "gather", {"secs": secs + 0.35})
	if no > 0:
		_does(1, "push")
		_does(3, "push")
	Sfx.play("card_slide", -4.0, 0.05)
	await _flow.secs(secs + 0.2)
	secs = table.shuffle()
	_does(2, "shuffle", {"secs": secs + 0.15})
	_flow.later(0.3, Sfx.play.bind("card_shuffle", -2.0, 0.04))
	await _flow.secs(secs + 0.1)
	_rise.clear()
	_off.clear()
	secs = table.deal([false, false, true], _held)
	_does(2, "deal", {"secs": secs + 0.35})
	for i in 12:
		_flow.later(0.05 + i * CardTable.FLICK, Sfx.play.bind("card_slide", -9.0, 0.09))
	_flow.later(secs - 0.05, func():
		arms.low = 0.0
		arms.want_below = 0.0
		Sfx.play("card_fan", -5.0, 0.04))
	await _flow.secs(secs + 0.35)
	await _flow.when(_all_here)
	var after := 0.1
	for s in [1, 3, 2]:
		_flow.later(after + randf_range(0.0, 0.25) + (0.4 if s == 2 else 0.0), _does.bind(s, "peek"))
		after += randf_range(0.25, 0.7)
	await _flow.secs(1.1 if no % 4 != 0 else 0.5)
	# And then whatever CardHand says.
	while true:
		var e := hand.next()
		if e.is_empty():
			if hand.wants == "":
				break
			hand.answer(await _your_turn(hand.wants))
			continue
		match String(e.kind):
			"lay": await _laid(e)
			"turn": await _turn(int(e.by))
			"call": await _called(int(e.by), int(e.n))
			"pass": await _passed(int(e.by), bool(e.forced))
			"turning": await _turning(int(e.by))
			"flip": await _flipped(e)
			"over":
				await _hand_over()
				break


## The ones you've laid, pushed on to the man who has the pack.
func _sweep(mine: Array) -> void:
	var at := Vector3.ZERO
	for p: CardTable.Piece in mine:
		at += p.home.at / mine.size()
	arms.shove(at - Vector3(0.03, 0, 0), Vector3(CardTable.DEAL.x, 0, CardTable.DEAL.y))


func _your_turn(wants: String) -> Signal:
	panel.turn_of("you")
	_look_all(room._camera.global_position)
	_itch = randf_range(3.0, 5.0)
	if wants == "pick":
		_can = "pick"
		for c in hand.left:
			table.piece_of(c).rim_to = 1.0
		panel.prompt("Turn over: %d of theirs" % hand.need)
		return _asks()
	var mine: Array = hand.hand[0]
	var lays := []
	if wants != "raise":
		_can = "hand"
		if mine[0] > 0:
			lays.append(["trooper", "Lay a trooper", "", false])
		if mine[1] > 0:
			lays.append(["droid", "Lay the droid", "", false])
	var down := "Their cards on the table: %d" % hand.others(0)
	var mine_down := "Your droid: down" if hand.has_droid(0) else ""
	match wants:
		"first":
			panel.prompt("Lay a card face down")
			panel.buttons(lays)
		"turn":
			panel.prompt("Lay one more, or call", down, mine_down)
			panel.buttons([["bid", "Call 1", "Turn over 1 of theirs", true]] + lays)
		"raise":
			var n := hand.bid + 1
			panel.prompt("%s calls %d" % [_name(hand.top), hand.bid], down, mine_down)
			panel.buttons([["bid", "Call %d" % n, "Turn over %d of theirs" % n, true], ["pass", "Pass", "", false]])
	return _asks()


func _habit(seat: int) -> void:
	var c := _at(seat)
	if c != null and c.move in ["", "peek"]:
		c.play("habit")


## While you think it over, one of them can't keep still.
func _itching(delta: float) -> void:
	if _ask == null or hand == null:
		return
	_itch -= delta
	if _itch > 0.0:
		return
	_itch = randf_range(5.5, 7.5)
	var some := [1, 2, 3].filter(func(s): return hand.shown[s])
	if not some.is_empty():
		_habit(some.pick_random())


func _turn(by: int) -> void:
	panel.turn_of("you" if by == 0 else men[by - 1])
	if by == 0:
		await _flow.secs(0.15)
		return
	panel.prompt("%s's turn" % _name(by))
	_look_all(_face_of(by), by)
	_at(by).look(table.global_transform * Vector3(0.1, 0, 0), 0.0)
	await _flow.secs(randf_range(0.7, 1.5))


func _laid(e: Dictionary) -> void:
	var by: int = e.by
	var card: CardHand.Card = e.card
	if by == 0:
		panel.prompt("")
		var p := _took
		_took = null
		if p == null or p.droid != card.droid or not p in table.stacks[0]:
			for q: CardTable.Piece in table.stacks[0]:
				if q.droid == card.droid:
					p = q
		var off := float(_off.get(p, 0.0))
		var up := 0.022 * float(_rise.get(p, 0.0))
		table.take(0, card, p)
		var secs := arms.lay(p, off, up, table.rests(0)[p])
		Sfx.play("card_slide", -5.0, 0.06)
		_flow.later(secs, Sfx.play.bind("card_place", -3.0, 0.06))
		await _flow.secs(secs + 0.12)
	else:
		_plate(by).says("")
		if table.stacks[by].is_empty():
			return
		var p: CardTable.Piece = table.stacks[by].back()
		_does(by, "lay", {"card": p})
		_flow.later(CrewCards.TAKES, func():
			table.take(by, card)
			_settle(by, 0.46, 0.006)
			Sfx.play("card_slide", -6.0, 0.07))
		_flow.later(CrewCards.TAKES + 0.44, Sfx.play.bind("card_place", -7.0, 0.07))
		var h := hand
		if hand.shown[by]:
			_flow.later(randf_range(1.7, 3.0), func():
				if h == hand and not h.wants == "pick" and h.result.is_empty() and hand.top != by:
					_habit(by))
		await _flow.secs(randf_range(0.45, 0.8) if e.first else 1.2)


func _settle(seat: int, secs: float, arc: float) -> void:
	var to := table.rests(seat)
	for p: CardTable.Piece in to:
		p.go(to[p], secs, arc if p == table.laid[seat].back() else 0.0)


func _called(by: int, n: int) -> void:
	for s in 4:
		if not hand.out[s]:
			_plate(s).says("")
	if by == 0:
		panel.prompt("")
		if hand.empty(0) and n == 1:
			panel.prompt("Out of cards: you call 1")
			await _flow.secs(0.8)
		arms.knock()
		await _flow.secs(CardArms.KNOCKS[0])
		Sfx.play("knuckles", -1.0, 0.05)
		await _flow.secs(CardArms.KNOCKS[1] - CardArms.KNOCKS[0])
		Sfx.play("knuckles", 0.0, 0.05)
		_plate(0).says("Called %d" % n)
		await _flow.secs(0.45)
		return
	_look_all(_face_of(by), by)
	_does(by, "call")
	await _flow.secs(0.62)
	_plate(by).says("Called %d" % n)
	_tell(men[by - 1], CardLines.call_of(men[by - 1], n))
	await _flow.secs(0.3)
	await _flow.when(_quiet)
	await _flow.secs(0.45)


func _passed(by: int, forced: bool) -> void:
	_plate(by).says("Out" if forced else "Passed", true)
	if forced:
		return
	if by == 0:
		panel.prompt("")
		await _flow.secs(0.25)
		return
	_does(by, "pass")
	await _flow.secs(0.25)
	_says(by, "pass")
	await _flow.secs(0.3)
	await _flow.when(_quiet)
	await _flow.secs(0.35)


func _turning(by: int) -> void:
	panel.turn_of("you" if by == 0 else men[by - 1])
	_plate(by).says("Called %d" % hand.bid)
	panel.prompt("Your own cards first" if by == 0 else "%s: his own cards first" % _name(by))
	_look_all(_face_of(by), by)
	await _flow.secs(1.0)


## A card turned over: its man takes it up, shows it round, and puts it down on
## its back.
func _flipped(e: Dictionary) -> void:
	var by: int = e.by
	var card: CardHand.Card = e.card
	var whose := card.by
	var p := table.piece_of(card)
	var mine := whose == by
	if not mine:
		panel.prompt("%s's card" % _name(whose) if by == 0 else "%s turns over: %s" % [_name(by), "yours" if whose == 0 else "%s's" % _name(whose)])
	_look_all(table.global_transform * (p.home.at + Vector3(0, 0.1, 0)), whose)
	_to = p.home.at + Vector3(0.05, 0.12, 0.0)
	_to_k = 0.18
	var holds := 1.0 if card.droid else 0.45
	if whose == 0:
		Sfx.play("card_slide", -6.0, 0.06)
		var secs := arms.turn_over(p, holds)
		_flow.later(secs - 0.05, Sfx.play.bind("card_place", -4.0, 0.06))
		await _flow.secs(secs + (0.1 if not card.droid else -0.35))
	else:
		var secs := CrewCards.TAKES + 0.5 + holds + 0.42
		_does(whose, "show", {"card": p, "secs": secs + 0.5})
		var up := Vector3(0.27, 0.165, lerpf(p.home.at.z, CardTable.SPOT[whose].laid.y * 0.92, 0.35))
		var down := CardTable.turned(p)
		_flow.later(CrewCards.TAKES - 0.04, func():
			Sfx.play("card_slide", -6.0, 0.06)
			p.go(CardTable.shown(up), 0.5, 0.0)
			p.go(down, 0.44, 0.012, holds))
		_flow.later(secs - 0.05, Sfx.play.bind("card_place", -5.0, 0.06))
		await _flow.secs(secs - (0.45 if card.droid else 0.0))
	_to_k = 0.0
	if card.droid:
		return
	var left := int(e.left)
	if not mine and left > 0:
		panel.prompt("Clear. To go: %d" % left if by == 0 else "%s: %d to go" % [_name(by), left])
	elif mine and by != 0 and left >= 0:
		panel.prompt("%s turns over: %d of the others'" % [_name(by), hand.bid])
	await _flow.secs(0.45 if by != 0 else 0.1)


func _hand_over() -> void:
	var r := hand.result
	var top: int = r.top
	var own: int = r.owner
	var them := [1, 2, 3]
	panel.turn_of("")
	match String(r.out):
		"clear":
			if top > 0:
				_does(top, "win")
				_says(top, "clear")
			else:
				var s: int = them.pick_random()
				_does(s, "lose")
				_says(s, "paid")
		"own":
			if top > 0:
				_does(top, "lose")
				_says(top, "own")
			else:
				_says(them.pick_random(), "yours")
		_:
			if top > 0:
				_does(top, "lose")
			if own > 0:
				_does(own, "win")
				_says(own, "trap")
				_laughs(own, top)
			else:
				_says(top, "hit")
	var head := ""
	var paid := ""
	match String(r.out):
		"clear":
			head = "All clear" if top == 0 else "%s: all clear" % _name(top)
			paid = "Washers from every man: %d" % CardHand.PAY.win if top == 0 else "Washers from everyone, you too: %d" % CardHand.PAY.win
		"own":
			head = "Your own droid" if top == 0 else "%s: his own droid" % _name(top)
			paid = "Washers to every man: 1" if top == 0 else "Washers to everyone, you too: 1"
		_:
			head = "%s's droid" % _name(own) if top == 0 else "%s found %s droid" % [_name(top), "your" if own == 0 else "%s's" % _name(own)]
			paid = "Washers to %s: %d" % ["you" if own == 0 else _name(own), CardHand.PAY.trap]
	panel.prompt(head, paid)
	_look_all(Vector3.INF)
	await _flow.secs(0.8)
	await _pay(r)
	await _flow.secs(table.show_rest() + 0.25)
	var rows := []
	for s in them:
		var id: String = men[s - 1]
		var gave := hand.gave_away(s)
		if gave:
			_tally[id][0] += 1
			if hand.has_droid(s):
				_tally[id][1] += 1
		rows.append([id, CrewCards.HABIT.get(id, "") if gave else "Kept still", gave])
	panel.recap(rows)
	panel.buttons([["next", "Next hand" if no + 1 < HANDS else "See result", "", true]])
	await _asks()
	panel.prompt("")


## Somebody had another man's droid: his friends enjoy it.
func _laughs(own: int, top: int) -> void:
	for s in [1, 2, 3]:
		if s != own and s != top and not men[s - 1] in CrewTalk.STRAIGHT and randf() < 0.55:
			_flow.later(randf_range(0.9, 1.7), func():
				if _man(s) != null and _man(s).body != null:
					_man(s).body.chuckle()
					Voice.grunt(men[s - 1], "chuckle", {"at": _man(s).rig, "unit": 4.0, "db": -3.0}))


## Who pays whom: one washer at a time, off his pile and onto the other's.
func _pay(r: Dictionary) -> void:
	var list := []             # [from, to] for every washer
	var top: int = r.top
	match String(r.out):
		"clear":
			for s in 4:
				if s != top:
					for i in CardHand.PAY.win:
						list.append([s, top])
		"own":
			for s in 4:
				if s != top:
					list.append([top, s])
		_:
			for i in CardHand.PAY.trap:
				list.append([top, r.owner])
	var gives := {}
	var wait := 0.3
	for e in list:
		if e[0] == 0 and not gives.has(0):
			gives[0] = true
			arms.shove(CardTable.washer_at(0, 0, 1) + Vector3(-0.01, 0, 0), Vector3(CardTable.SPOT[e[1]].pile.x, 0.0, CardTable.SPOT[e[1]].pile.y) if r.out != "own" else Vector3(0.2, 0, 0.1))
			wait = maxf(wait, CardArms.SHOVES)
		if e[0] > 0 and not gives.has(e[0]):
			gives[e[0]] = true
			_flow.later(maxf(0.0, wait - 0.3), _does.bind(e[0], "pay", {"to": Vector3(CardTable.SPOT[e[1]].pile.x, 0.0, CardTable.SPOT[e[1]].pile.y)}))
		table.pay(e[0], e[1], wait, func():
			purse[e[0]] -= 1
			purse[e[1]] += 1
			if e[1] == 0:
				_flows[men[e[0] - 1]] += 1
			elif e[0] == 0:
				_flows[men[e[1] - 1]] -= 1
			_washers(e[0])
			_washers(e[1]), e[0] == 0)
		wait += 0.13 if e[0] > 0 else 0.03
	await _flow.secs(wait + 0.5)
	for s in 4:
		table.purse[s] = maxi(purse[s], 0)
	table._stale = true


func _ended() -> void:
	var s := _story()
	var line := [0, 1, 2, 3]
	line.sort_custom(func(a, b): return purse[a] > purse[b] or purse[a] == purse[b] and a < b)
	var won: bool = purse[0] == purse[line[0]]
	s.sittings = int(s.sittings) + 1
	if won:
		s.won = int(s.won) + 1
	var rows := []
	for i in line:
		var note := ""
		if i == 0:
			note = "Won: %d of %d" % [int(s.won), int(s.sittings)]
		else:
			var id: String = men[i - 1]
			var saw: Array = _tally[id]
			var all: Array = s.seen.get(id, [0, 0])
			s.seen[id] = [int(all[0]) + saw[0], int(all[1]) + saw[1]]
			s.paid[id] = int(s.paid.get(id, 0)) + int(_flows[id])
			note = "%s: %d. Droid down: %d" % [CrewCards.HABIT.get(id, ""), saw[0], saw[1]] if saw[0] > 0 else "Kept still"
		rows.append([_name(i), purse[i], note, i == 0])
	# A game together, once a turn: they like you a little better for it.
	if int(s.get("turn", -1)) != Game.turn:
		s.turn = Game.turn
		for id in men:
			Game.add_rel(id, 1)
		room.toast("Cards with %s, %s and %s: friendship up" % men.map(func(id): return Cast.short_of(id)))
	Game.queue_save()
	panel.turn_of("")
	panel.prompt("")
	_again = false
	panel.ended("You win" if won else "%s wins" % _name(line[0]), "Washers: %s to %s" % [START, purse[0]] if purse[0] >= 0 else "Washers: %d to IOU %d" % [START, -purse[0]], rows)
	await _flow.when(func(): return _again)
	var secs := maxf(table.gather(0.42 if arms.want_below == 0.0 else 0.0), table.hand_in())
	arms.want_below = 1.0
	_does(2, "gather", {"secs": secs})
	await _flow.secs(secs + 0.2)
	_sitting()


# ---------------------------------------------------------------- up again

func _get_up() -> void:
	var w: HubWalk = room._walk
	var some := [1, 2, 3].filter(func(s): return _at(s) != null and _at(s).plays())
	if phase == PLAY and not some.is_empty():
		_says(some.pick_random(), "bye")
	_flow = Flow.new()         # (whatever was still to come at the table isn't)
	_ask = null
	_can = ""
	_hover(null)
	hand = null
	panel.wipe()
	panel.visible = false
	arms.stop()                # (it lets go of a card before that's tidied away)
	table.tidy()
	_tidies = 3.0
	var ahead: Vector3 = (((_seat.face - _seat.at) as Vector3) * Vector3(1, 0, 1)).normalized()
	room._walk_obstacles()
	var p := w.resolve(Vector2(_seat.at.x, _seat.at.z) - Vector2(ahead.x, ahead.z) * 0.62)
	_from = {"pos": w.pos, "to": Vector3(p.x, 0.0, p.y), "tall": w.tall, "pitch": w.pitch}
	_let_go()
	phase = UP
	t = 0.0
	Sfx.play("armour_move", 0.0, 0.06)


var _tidies := 0.0             # seconds till the last washer is back in the middle


func _done() -> void:
	phase = NONE
	near = 0.0
	room._walk.tall = HubWalk.EYE
	room._walk.vel = Vector3.ZERO
	_gone()


func _gone() -> void:
	if panel != null and is_instance_valid(panel):
		panel.queue_free()
	panel = null
	_flow = null
	_ask = null
	_can = ""
	_over = null
	hand = null
	_leaves = false
	room._chat.at_cards = false
	room._hud.at_table(false)


## It's over at once: you're somewhere else.
func clear() -> void:
	if phase == NONE:
		return
	_let_go()
	phase = NONE
	near = 0.0
	if room._walk.tall < HubWalk.EYE:
		room._walk.tall = HubWalk.EYE
	table.put_away()
	if arms != null:
		arms.stop(true)
	_gone()
