class_name DeckMap
extends Control
## The ship as a hologram (the Tab menu): her three decks floating over each
## other, drawn from the real floor plans with what stands in the rooms, and
## everybody aboard as a face over the very spot he's standing on. Click a face
## or a room: `picked`.
##
## A room is a flat Button in the shape of its floor (_Room), a face is a round
## one (_Pin). Rooms are drawn once; the faces, their stems and the arrow that
## is you follow the ship every frame.

signal picked(room: String, who: String)      ## who "" = the room itself

const TURN := 0.7            ## how the floor plan is turned on the screen (radians)
const SQUASH := 0.5          ## looked at from 30 degrees up
const RISE := 0.87           ## and what is left of a height, seen from there
const AREA := Rect2(40, 96, 856, 552)       ## no face goes outside of this

## Where a deck's middle is on the screen and how many pixels a metre is. The
## lift is one straight shaft: these keep its three stops in line.
const DECKS := {
	"hangar": {"at": Vector2(444, 556), "k": 6.2},
	"hub": {"at": Vector2(508, 328), "k": 21.0},
	"cockpit": {"at": Vector2(446, 150), "k": 22.0},
}
## The rooms, the furthest first on each deck. push: how far a room is pulled
## off its deck, so that the small ones have air around them. zoom: and how
## much bigger it's drawn than its neighbours (the lockers are 4 m wide, and
## half the crew stands there). tag: where its name goes.
const ROOMS := {
	"hangar": {"deck": "hangar", "tall": 24.0, "push": Vector2.ZERO, "tag": Vector2(664, 566)},
	"reactor": {"deck": "hangar", "tall": 16.0, "push": Vector2(-10, 5), "tag": Vector2(320, 646)},
	"range": {"deck": "hangar", "tall": 11.0, "push": Vector2(-13, 7), "tag": Vector2(112, 610)},
	"brig": {"deck": "hangar", "tall": 13.0, "push": Vector2(13, 7), "tag": Vector2(560, 660)},
	"memorial": {"deck": "hangar", "tall": 11.0, "push": Vector2(-16, 0), "tag": Vector2(172, 546)},
	"bunks": {"deck": "hub", "tall": 26.0, "push": Vector2(0, -14), "tag": Vector2(236, 170)},
	"hall": {"deck": "hub", "tall": 10.0, "push": Vector2.ZERO, "tag": Vector2.ZERO},
	"medbay": {"deck": "hub", "tall": 26.0, "push": Vector2(-14, 2), "tag": Vector2(98, 410)},
	"war": {"deck": "hub", "tall": 30.0, "push": Vector2.ZERO, "tag": Vector2(774, 262)},
	"lockers": {"deck": "hub", "tall": 24.0, "push": Vector2(-4, 34), "zoom": 1.4, "tag": Vector2(246, 480)},
	"mess": {"deck": "hub", "tall": 26.0, "push": Vector2(12, 8), "tag": Vector2(822, 472)},
	"cockpit": {"deck": "cockpit", "tall": 22.0, "push": Vector2.ZERO, "tag": Vector2(622, 138)},
}
const FACE := 40.0           ## a face, when there is room for it
const DOT := 25.0            ## a trooper of yours who isn't in the story
const STEP := 1.0 / 60.0     ## seconds: the faces find their places in even steps, or an uneven frame rate shakes them
const STIR := 1.6            ## seconds a face looks for its place after its man has moved, slower at the end; then it stays put

## What the ship tells, set by whoever opens this:
var where := Callable()      ## id -> [room, Vector3 (metres)], [] = not aboard
var you := Callable()        ## -> the same for you, and your yaw

var _rooms := {}             # id -> _Room
var _pins := {}              # id -> _Pin
var _polys := {}             # id -> PackedVector2Array, the floor in metres (x, z)
var _mids := {}              # id -> its middle, turned as the map is
var _solid := {}             # id -> [[PackedVector2Array, metres high]], what stands in it
var _craft := ""
var _lifts := {}             # deck -> Vector2, the lift's spot in metres
var _floors := {}            # deck -> Control, all that belongs to it
var _shafts: Array[Control] = []
var _names: Control
var _stems: Control
var _faces: Control
var _card: PanelContainer    # who you point at
var _over: Control           # the room or face under the mouse
var _hint := []              # [room, who]: the line in the list you point at
var _shut := false           # the lift is locked
var _todo: Array = []        # faces that still have to be photographed, one a frame (HoloHeads)
var _open := 1.0
var _t := 0.0
var _owed := 0.0             # time the faces have yet to be moved for
var _me := Vector2.ZERO      # where your arrow was when the faces last made way for it


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	for deck in DECKS:
		var c := _layer()
		_floors[deck] = c
		for id in ROOMS:
			if ROOMS[id].deck == deck:
				var r := _Room.new()
				r.map = self
				r.id = id
				r.set_meta("room", id)
				r.pressed.connect(func(): picked.emit(id, ""))
				r.mouse_entered.connect(_point.bind(r))
				r.mouse_exited.connect(_leave.bind(r))
				c.add_child(r)
				UITheme.fill(r)
				_rooms[id] = r
		if deck != "cockpit":
			var shaft := _layer()
			shaft.draw.connect(_draw_shaft.bind(shaft, deck, "hub" if deck == "hangar" else "cockpit"))
			_shafts.append(shaft)
	_names = _layer()
	_stems = _layer()
	_stems.draw.connect(_draw_stems)
	_faces = _layer()
	for id in ROOMS:
		if id != "hall":
			(_rooms[id] as _Room).name_it(_names)
	_card = PanelContainer.new()
	_card.add_theme_stylebox_override("panel", UITheme.frame(Color(0.02, 0.1, 0.18, 0.96), UITheme.LINE, 9))
	_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card.hide()
	add_child(_card)


func _layer() -> Control:
	var c := Control.new()
	UITheme.fill(c)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(c)
	return c


## ship: {annex, mess: Transform3D; boxes: deck -> what you can walk into
## there, but for the craft on the pad; lifts: deck -> Vector3; craft:
## "gunship", "shuttle" or "" (the pad is empty)}. The ship as she is now.
func build(ship: Dictionary) -> void:
	_craft = String(ship.craft)
	_lifts = {}
	for deck in DECKS:
		var l: Vector3 = ship.lifts[deck]
		_lifts[deck] = Vector2(l.x, l.z)
	_polys = plans(ship.annex, ship.mess)
	_solid = {}
	for id in _polys:
		_solid[id] = []
		var mid := Vector2.ZERO
		for p in _polys[id]:
			mid += (p as Vector2).rotated(TURN) / _polys[id].size()
		_mids[id] = mid
	for deck in ship.boxes:
		for b in ship.boxes[deck]:
			if b.size() < 4 or b[2] == -INF:       # (what stands on the brig's second floor isn't on it)
				_stand(deck, b[0], b[1])
	_solid.war.append([_round(Vector2.ZERO, 1.75, 16), 0.95])                  # the holotable
	for id in _solid:
		(_solid[id] as Array).sort_custom(func(a, b): return _deep(a[0]) < _deep(b[0]))
	for id in _rooms:
		(_rooms[id] as _Room).shape()


## The floors, each as its inside walls run, in metres on its deck.
static func plans(annex: Transform3D, mess: Transform3D) -> Dictionary:
	var rect := func(xf: Transform3D, x: Vector2, z: Vector2) -> PackedVector2Array:
		var out := PackedVector2Array()
		for c in [Vector3(x.x, 0, z.x), Vector3(x.y, 0, z.x), Vector3(x.y, 0, z.y), Vector3(x.x, 0, z.y)]:
			var w: Vector3 = xf * (c as Vector3)
			out.append(Vector2(w.x, w.z))
		return out
	var war := PackedVector2Array()
	for i in 8:
		var a := (i + 0.5) * TAU / 8.0
		war.append(Vector2(-sin(a), -cos(a)) * RoomDressing.RADIUS / cos(PI / 8.0))
	var flat := Transform3D.IDENTITY
	return {
		"war": war,
		"medbay": rect.call(annex, RoomDressing.MED_X, RoomDressing.MED_Z),
		"bunks": rect.call(annex, RoomDressing.BUNK_X, RoomDressing.BUNK_Z),
		"lockers": rect.call(annex, RoomDressing.LOCK_X, RoomDressing.LOCK_Z),
		"hall": rect.call(annex, RoomDressing.HALL_X, Vector2(RoomDressing.RADIUS, RoomDressing.MED_Z.x)),
		"mess": rect.call(mess, MessHall.X, MessHall.Z),
		"hangar": rect.call(flat, Vector2(-ShipDecks.HG_HALF_W, ShipDecks.HG_HALF_W), Vector2(ShipDecks.HG_FRONT, ShipDecks.HG_BACK)),
		"reactor": rect.call(flat, ReactorRoom.X, ReactorRoom.Z),
		"range": rect.call(flat, RangeRoom.X, Vector2(RangeRoom.Z0, RangeRoom.END)),
		"brig": _brig(),
		"memorial": rect.call(flat, Vector2(MemorialRoom.DOOR_X - MemorialRoom.HALF, MemorialRoom.DOOR_X + MemorialRoom.HALF), Vector2(MemorialRoom.Z0, MemorialRoom.BACK)),
		"cockpit": rect.call(flat, Vector2(-ShipDecks.HALF_W, ShipDecks.HALF_W), Vector2(ShipDecks.FRONT, ShipDecks.BACK)),
	}


## The brig's: its passage, the round room and the cells round it.
static func _brig() -> PackedVector2Array:
	var mid := Vector2(BrigRoom.MID.x, BrigRoom.MID.z)
	var r := BrigRoom.R
	var out := PackedVector2Array()
	var put := func(a: float, x: float, z: float) -> void:
		var t := deg_to_rad(a)
		out.append(mid + Vector2(sin(t), cos(t)) * z + Vector2(cos(t), -sin(t)) * x)
	put.call(180.0, -BrigRoom.HALF, BrigRoom.MID.z - BrigRoom.Z0)
	put.call(180.0, BrigRoom.HALF, BrigRoom.MID.z - BrigRoom.Z0)
	put.call(180.0, BrigRoom.HALF, r)
	for i in range(BrigRoom.ANGLES.size() - 1, -1, -1):
		for c in [[-1.0, r], [-1.0, r + BrigKit.FRONT + BrigKit.CELL_D], [1.0, r + BrigKit.FRONT + BrigKit.CELL_D], [1.0, r]]:
			put.call(BrigRoom.ANGLES[i], c[0] * BrigKit.CELL_W / 2.0, c[1])
	put.call(180.0, -BrigRoom.HALF, r)
	return out


## Something you can walk into: in the room whose floor its middle is on. The
## walls themselves stand on no floor, and what is as good as in one is left out.
func _stand(deck: String, xf: Transform2D, half: Vector2) -> void:
	var quad := PackedVector2Array()
	for c in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		quad.append(xf * (c * half))
	for id in _polys:
		if ROOMS[id].deck != deck or not Geometry2D.is_point_in_polygon(xf.origin, _polys[id]):
			continue
		var ins := Geometry2D.intersect_polygons(quad, _polys[id])       # (no corner of it through a wall)
		if ins.is_empty():
			return
		var big := half.x * half.y
		var high := 0.6
		if id in ["hangar", "reactor"]:
			high = 1.6 if big > 1.0 else 1.0
		elif id in ["range", "brig", "memorial"]:
			high = 1.0
		elif minf(half.x, half.y) < 0.3 and maxf(half.x, half.y) < 0.4:
			high = 0.9
		_solid[id].append([ins[0], high])
		return


static func _round(at: Vector2, r: float, n: int) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in n:
		out.append(at + Vector2.from_angle(TAU * i / n) * r)
	return out


## How far down the screen it comes: what is drawn later.
static func _deep(poly: PackedVector2Array) -> float:
	var far := -INF
	for p in poly:
		far = maxf(far, p.rotated(TURN).y)
	return far


## A spot on a room's floor (metres, x and z), so many metres up, on the map.
func at(room: String, p: Vector2, up := 0.0) -> Vector2:
	var r: Dictionary = ROOMS[room]
	var d: Dictionary = DECKS[r.deck]
	var q := p.rotated(TURN)
	if r.has("zoom"):
		var mid := _mids.get(room, Vector2.ZERO) as Vector2
		q = mid + (q - mid) * float(r.zoom)
	return (d.at as Vector2) + (r.push as Vector2) + Vector2(q.x, q.y * SQUASH - up * RISE) * float(d.k)


## The middle of a room's floor.
func middle(room: String) -> Vector2:
	var sum := Vector2.ZERO
	for p in (_rooms[room] as _Room).floor_:
		sum += p
	return sum / maxf(1.0, (_rooms[room] as _Room).floor_.size())


# ================================================================ what is on it

## rooms: id -> {open, here, sub, count}. people: [{id, name, known, rank, role,
## look, crew, wants, star, hurt, topic}]. Whoever is on it already keeps his face and
## his spot, so a click never misses because somebody else came in.
func show_all(rooms: Dictionary, people: Array, shut: bool) -> void:
	if shut != _shut:
		_shut = shut
		for s in _shafts:
			s.queue_redraw()
	for id in _rooms:
		(_rooms[id] as _Room).say(rooms.get(id, {"open": id == "hall", "here": false, "sub": "", "count": 0}))
	var there := {}
	for p in people:
		there[p.id] = true
		if not _pins.has(p.id):
			var pin := _Pin.new()
			pin.map = self
			pin.who = p
			pin.set_meta("who", p.id)
			pin.pressed.connect(func():
				if shut(pin.room):
					Sfx.play("ui_refused")
				else:
					picked.emit("", String(p.id)))
			pin.mouse_entered.connect(_point.bind(pin))
			pin.mouse_exited.connect(_leave.bind(pin))
			_faces.add_child(pin)
			_pins[p.id] = pin
		(_pins[p.id] as _Pin).say(p)
	for id in _pins.keys():
		if not there.has(id):
			if _over == _pins[id]:
				_leave(_pins[id])
			_pins[id].queue_free()
			_pins.erase(id)
	if _over is _Pin:
		_fill_card(_over)


## Straight to where everybody belongs, and the decks unfold.
func unfold() -> void:
	_open = 0.0
	_over = null
	_card.hide()
	_hint = []
	for id in _pins:
		(_pins[id] as _Pin).fresh = true
	_step(0.0)
	for i in 40:
		_push_apart()
	for id in _pins:
		(_pins[id] as _Pin).was = (_pins[id] as _Pin).rest
	var tw := create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_method(_unfold, 0.0, 1.0, 0.34)
	_unfold(0.0)


func _unfold(k: float) -> void:
	_open = k
	for deck in _floors:
		var c: Control = _floors[deck]
		c.position.y = (DECKS.hub.at.y - DECKS[deck].at.y) * (1.0 - k) * 0.55
		c.modulate.a = clampf(k * 1.6, 0.0, 1.0)
	for s in _shafts:
		s.modulate.a = clampf(k * 3.0 - 2.0, 0.0, 1.0)
	for c in [_names, _stems, _faces]:
		(c as Control).modulate.a = clampf(k * 2.5 - 1.5, 0.0, 1.0)


## The room and the face a line in the list is about ("" = none).
func hint(room := "", who := "") -> void:
	_hint = [room, who] if room != "" or who != "" else []
	for id in _rooms:
		(_rooms[id] as _Room).lit = not _hint.is_empty() and id == room
		_rooms[id].queue_redraw()


## A deck you can't get to: the lift is locked.
func shut(room: String) -> bool:
	return room != "" and not bool((_rooms[room] as _Room).info.open)


func pin_of(id: String) -> Button:
	return _pins.get(id)


func room_of(id: String) -> Button:
	return _rooms.get(id)


# ================================================================ under the mouse

func _point(c: Control) -> void:
	_over = c
	c.queue_redraw()
	if c is _Pin:
		_fill_card(c)
		c.z_index = 1


func _leave(c: Control) -> void:
	c.queue_redraw()
	c.z_index = 0
	if _over == c:
		_over = null
		_card.hide()


func _fill_card(pin: _Pin) -> void:
	for c in _card.get_children():
		_card.remove_child(c)
		c.queue_free()
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", -2)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card.add_child(col)
	var p := pin.who
	col.add_child(UITheme.title(String(p.name), 18, UITheme.AMBER_TEXT if p.wants else UITheme.TEXT))
	for l in [String(p.role), String(p.topic), "Wounded" if p.hurt else ""]:
		if l != "":
			col.add_child(UITheme.label(l, 14, UITheme.ACCENT if l == "Wounded" else (UITheme.AMBER_TEXT if p.wants and l == p.topic else UITheme.MUTED)))
	for c in col.get_children():
		(c as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card.reset_size()
	_card.show()


# ================================================================ every frame

func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_t += delta
	while not _todo.is_empty():
		var pin = _todo.pop_front()
		if is_instance_valid(pin) and not pin.is_queued_for_deletion():
			pin.picture()
			break
	_owed = minf(_owed + delta, STEP * 6.0)
	while _owed >= STEP:
		_owed -= STEP
		for id in _pins:
			(_pins[id] as _Pin).was = (_pins[id] as _Pin).rest
		_step(STEP)
		for i in 3:
			_push_apart()
		for id in _pins:
			(_pins[id] as _Pin).cool()
	for id in _pins:
		(_pins[id] as _Pin).settle(_owed / STEP)
	if _card.visible and _over is _Pin:
		var pin: _Pin = _over
		var s := _card.size
		_card.position = Vector2(clampf(pin.spot.x - s.x * 0.5, 8.0, size.x - s.x - 8.0), pin.spot.y - pin.px * 0.5 - s.y - 8.0)
		if _card.position.y < 6.0:
			_card.position.y = pin.spot.y + pin.px * 0.5 + 22.0
	_stems.queue_redraw()


## Where everybody stands now, and the face over it.
func _step(delta: float) -> void:
	var crowd := {}        # room -> pixels all its faces want
	for id in _pins:
		var pin: _Pin = _pins[id]
		var w: Array = where.call(id) if where.is_valid() else []
		if w.is_empty() or not ROOMS.has(w[0]):
			continue
		pin.room = w[0]
		var to := at(pin.room, Vector2(w[1].x, w[1].z))
		pin.foot = to if pin.fresh else pin.foot.lerp(to, 1.0 - exp(-delta * 11.0))
		crowd[pin.room] = float(crowd.get(pin.room, 0.0)) + pin.wide() * pin.wide() * 1.15
	for id in _pins:
		var pin: _Pin = _pins[id]
		var k := 1.0
		if crowd.has(pin.room):
			k = clampf(sqrt((_rooms[pin.room] as _Room).space / float(crowd[pin.room])), 0.6, 1.0)
		pin.tight = k if pin.fresh else lerpf(pin.tight, k, 1.0 - exp(-delta * 6.0))
		pin.px = (FACE if pin.who.crew else DOT) * pin.tight
		var home := pin.foot + Vector2(0, -pin.px * 0.5 - 13.0 * pin.tight)
		pin.rest = home if pin.fresh else pin.rest.lerp(home, 1.0 - exp(-delta * 7.0))
		if pin.fresh:
			pin.was = home
		if pin.fresh or home.distance_to(pin.home) > 0.5:
			pin.home = home
			pin.stir = STIR
		pin.fresh = false


## No face over another, none over a room's name.
func _push_apart() -> void:
	var all := _pins.values()
	for i in all.size():
		var a: _Pin = all[i]
		for j in range(i + 1, all.size()):
			var b: _Pin = all[j]
			var d := a.rest - b.rest
			var need := (a.wide() + b.wide()) * 0.5
			if absf(d.x) >= need or absf(d.y) >= need * 1.2:
				continue
			var e := Vector2(d.x, d.y / 1.16)
			var far := e.length()
			if far >= need:
				continue
			var way := e / far if far > 0.5 else Vector2.from_angle(float(i * 7 + j) * 1.3)
			var by := Vector2(way.x, way.y * 1.16) * (need - far) * 0.5
			a.rest += by
			b.rest -= by
			# (whoever is still on the move wakes the one he bumps into)
			a.stir = maxf(a.stir, b.stir - 0.1)
			b.stir = maxf(b.stir, a.stir - 0.1)
	var me := _me_at()
	if me.distance_to(_me) > 0.5:
		_me = me
		_wake()
	for a: _Pin in all:
		var off := a.rest - me
		var need := a.wide() * 0.5 + 9.0
		if off.length() < need:
			a.rest += (off.normalized() if off.length() > 0.5 else Vector2.UP) * (need - off.length())
		for id in _rooms:
			var tag := (_rooms[id] as _Room).tag
			var zone := tag.grow(a.px * 0.5)
			if tag.has_area() and zone.has_point(a.rest):
				# (to its very edge: a push past it, and it creeps back in and is pushed again)
				var edge := zone.end.y if a.rest.y > zone.get_center().y else zone.position.y
				a.rest.y = move_toward(a.rest.y, edge, maxf(5.0, absf(edge - a.rest.y) * 0.6))
		a.rest = a.rest.clamp(AREA.position + Vector2(24, 24), AREA.end - Vector2(24, 34))


## Something else than a man has moved: everybody looks for his place again.
func _wake() -> void:
	for id in _pins:
		(_pins[id] as _Pin).stir = STIR


## The arrow that is you, on the map (far off it when you're at the table).
func _me_at() -> Vector2:
	var me: Array = you.call() if you.is_valid() else []
	return at(me[0], Vector2(me[1].x, me[1].z)) if not me.is_empty() and ROOMS.has(me[0]) else Vector2(-999, -999)


func _draw_stems() -> void:
	for id in _pins:
		var pin: _Pin = _pins[id]
		var col := UITheme.GOLD if pin.who.wants else UITheme.LINE
		var on: bool = pin == _over or (_hint.size() == 2 and _hint[1] == id)
		_stems.draw_line(pin.foot, pin.spot + (pin.foot - pin.spot).limit_length(pin.px * 0.4), Color(col, 1.0 if on else 0.55), 2.0 if on else 1.3, true)
		_stems.draw_set_transform(pin.foot, 0.0, Vector2(1, SQUASH))
		_stems.draw_circle(Vector2.ZERO, 4.0 if pin.who.crew else 3.0, Color(col, 0.95))
		if on or pin.who.wants:
			var k := fmod(_t * 0.7, 1.0)
			_stems.draw_arc(Vector2.ZERO, 5.0 + k * 15.0, 0, TAU, 28, Color(col, (1.0 - k) * 0.8), 2.0, true)
		_stems.draw_set_transform(Vector2.ZERO)
	# You: the white arrow, pointing where you look.
	var me: Array = you.call() if you.is_valid() else []
	if me.is_empty() or not ROOMS.has(me[0]):
		return
	var p := Vector2(me[1].x, me[1].z)
	var ahead := Vector2(-sin(float(me[2])), -cos(float(me[2])))
	var k := float(DECKS[ROOMS[me[0]].deck].k)
	var tip := PackedVector2Array()
	for c in [ahead * 13.0, -ahead * 8.0 + ahead.orthogonal() * 8.0, -ahead * 4.0, -ahead * 8.0 - ahead.orthogonal() * 8.0]:
		tip.append(at(me[0], p + (c as Vector2) / k))
	var mid := at(me[0], p)
	var beat := fmod(_t * 0.7, 1.0)
	_stems.draw_set_transform(mid, 0.0, Vector2(1, SQUASH))
	_stems.draw_arc(Vector2.ZERO, 10.0 + beat * 16.0, 0, TAU, 32, Color(1, 1, 1, (1.0 - beat) * 0.7), 2.0, true)
	_stems.draw_set_transform(Vector2.ZERO)
	_stems.draw_colored_polygon(tip, Color.WHITE)
	tip.append(tip[0])
	_stems.draw_polyline(tip, Color(0.02, 0.12, 0.2, 0.9), 1.5, true)


## The lift between two decks: one beam of light, from stop to stop.
func _draw_shaft(c: Control, low: String, high: String) -> void:
	if _lifts.is_empty():
		return
	var main := {"hangar": "hangar", "hub": "war", "cockpit": "cockpit"}
	var a := at(main[low], _lifts[low])
	var b := at(main[high], _lifts[high])
	var col := UITheme.ACCENT if _shut else UITheme.LINE
	var w := 9.0
	c.draw_polygon(PackedVector2Array([a + Vector2(-w, 0), a + Vector2(w, 0), b + Vector2(w, 0), b + Vector2(-w, 0)]),
		PackedColorArray([Color(col, 0.34), Color(col, 0.34), Color(col, 0.12), Color(col, 0.12)]))
	for x in [-w, w]:
		c.draw_line(a + Vector2(x, 0), b + Vector2(x, 0), Color(col, 0.45), 1.2, true)
	c.draw_set_transform(a, 0.0, Vector2(1, SQUASH))
	c.draw_circle(Vector2.ZERO, w, Color(col, 0.5))
	c.draw_arc(Vector2.ZERO, w, 0, TAU, 28, Color(col, 0.95), 1.6, true)
	c.draw_set_transform(Vector2.ZERO)


# ================================================================ a room

class _Room extends Button:
	var map: DeckMap
	var id := ""
	var floor_ := PackedVector2Array()       # on the map
	var space := 1.0                         # how much of the map its faces can have
	var tag := Rect2()                       # its name
	var info := {"open": true, "here": false, "sub": "", "count": 0}
	var lit := false                         # the list points at it
	var _name: Label
	var _sub: Label
	var _count: PanelContainer
	var _lock: TextureRect

	func _init() -> void:
		focus_mode = Control.FOCUS_NONE
		for st in ["normal", "hover", "pressed", "disabled", "focus", "hover_pressed"]:
			add_theme_stylebox_override(st, StyleBoxEmpty.new())

	func _has_point(p: Vector2) -> bool:
		return Geometry2D.is_point_in_polygon(p, floor_) or tag.grow(4.0).has_point(p)

	func shape() -> void:
		floor_ = PackedVector2Array()
		for p in map._polys[id]:
			floor_.append(map.at(id, p))
		var area := 0.0
		for i in floor_.size():
			area += floor_[i].cross(floor_[(i + 1) % floor_.size()])
		# (faces float over the floor's far edge, and a little past the sides)
		space = absf(area) * 0.5 * 1.15 + 5200.0
		queue_redraw()

	func name_it(to: Control) -> void:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		_lock = UITheme.line_icon("lock", 15, UITheme.MUTED)
		row.add_child(_lock)
		_name = UITheme.title(String(Comlink.NAMES[id]), 18)
		row.add_child(_name)
		_count = UITheme.key_cap("1", UITheme.GOLD, 12)
		_count.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(_count)
		_sub = UITheme.label("", 13, UITheme.MUTED)
		_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var col := VBoxContainer.new()
		col.add_theme_constant_override("separation", -3)
		col.add_child(row)
		col.add_child(_sub)
		to.add_child(col)
		for c in [col, row, _lock, _name, _count, _count.get_child(0), _sub]:
			(c as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
		for l in [_name, _sub]:
			(l as Label).add_theme_color_override("font_outline_color", Color(0, 0.05, 0.1, 0.9))
			(l as Label).add_theme_constant_override("outline_size", 5)

	func say(r: Dictionary) -> void:
		info = r
		disabled = not r.open or id == "hall"
		mouse_filter = Control.MOUSE_FILTER_IGNORE if id == "hall" else Control.MOUSE_FILTER_STOP
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if r.open else Control.CURSOR_ARROW
		if _name == null:
			return
		_lock.visible = not r.open
		_name.add_theme_color_override("font_color", Color.WHITE if r.here else (UITheme.TEXT if r.open else UITheme.MUTED))
		_sub.text = String(r.sub)
		_sub.add_theme_color_override("font_color", Color.WHITE if r.here else UITheme.MUTED)
		_count.visible = int(r.count) > 0
		(_count.get_child(0) as Label).text = str(int(r.count))
		var col: Control = _name.get_parent().get_parent()
		col.reset_size()
		col.position = (ROOMS[id].tag as Vector2) - Vector2(col.size.x * 0.5, 0.0)
		var now := Rect2(col.position, col.size)
		if not now.is_equal_approx(tag):
			tag = now
			map._wake()
		queue_redraw()

	func _draw() -> void:
		var n := floor_.size()
		if n < 3:
			return
		var on := (map._over == self or lit) and not disabled
		var here: bool = info.here
		var k := 1.0 if info.open else 0.45
		var line := Color(Color.WHITE if here or on else UITheme.LINE, k)
		var tall: float = ROOMS[id].tall
		var up := Vector2(0, -tall)
		var shine := PackedVector2Array(floor_)
		shine.append(floor_[0])
		draw_polyline(shine, Color(line, 0.10 * k), 11.0, true)
		draw_colored_polygon(floor_, Color(0.17, 0.48, 0.64, 0.88) if here else (Color(0.2, 0.58, 0.8, 0.72) if on else Color(0.05, 0.27, 0.44, 0.78 * k)))
		_grid(k)
		# The far walls, what stands in the room, and the near walls as a line.
		for i in n:
			if _far(i):
				_wall(floor_[i], floor_[(i + 1) % n], up, line, 0.30 * k)
		for s in map._solid[id]:
			_block(s[0], s[1], k)
		if id == "hangar":
			_ship()
		elif id == "war":
			_holo()
		elif id == "reactor":
			_core()
		for i in n:
			if not _far(i):
				_wall(floor_[i], floor_[(i + 1) % n], up * 0.55, line, 0.13 * k)
		draw_polyline(shine, line, 2.6 if here or on else 1.8, true)

	## Is this wall behind the room, as you look at it?
	func _far(i: int) -> bool:
		var a := floor_[i]
		var b := floor_[(i + 1) % floor_.size()]
		return (a + b).y * 0.5 < map.middle(id).y

	func _wall(a: Vector2, b: Vector2, up: Vector2, col: Color, deep: float) -> void:
		var low := Color(UITheme.LINE, deep)
		var high := Color(UITheme.LINE, deep * 0.12)
		draw_polygon(PackedVector2Array([a, b, b + up, a + up]), PackedColorArray([low, low, high, high]))
		draw_line(a + up, b + up, Color(col, col.a * 0.42), 1.0, true)
		draw_line(a, a + up, Color(col, col.a * 0.34), 1.0, true)
		draw_line(b, b + up, Color(col, col.a * 0.34), 1.0, true)

	## Floor plates, faintly: every two metres (four in the hangar).
	func _grid(k: float) -> void:
		var by := 4.0 if ROOMS[id].deck == "hangar" else 2.0
		var poly: PackedVector2Array = map._polys[id]
		var box := Rect2(poly[0], Vector2.ZERO)
		for p in poly:
			box = box.expand(p)
		var lines := []
		var x := ceilf(box.position.x / by) * by
		while x < box.end.x:
			lines.append(PackedVector2Array([Vector2(x, box.position.y - 1), Vector2(x, box.end.y + 1)]))
			x += by
		var y := ceilf(box.position.y / by) * by
		while y < box.end.y:
			lines.append(PackedVector2Array([Vector2(box.position.x - 1, y), Vector2(box.end.x + 1, y)]))
			y += by
		for l in lines:
			for q in Geometry2D.intersect_polyline_with_polygon(l, poly):
				if q.size() > 1:
					draw_line(map.at(id, q[0]), map.at(id, q[-1]), Color(UITheme.LINE, 0.10 * k), 1.0, true)

	func _block(poly: PackedVector2Array, high: float, k := 1.0, up := 0.0) -> void:
		var low := PackedVector2Array()
		var top := PackedVector2Array()
		var mid := Vector2.ZERO
		for p in poly:
			low.append(map.at(id, p, up))
			top.append(map.at(id, p, up + high))
			mid += low[-1] / poly.size()
		var n := low.size()
		for i in n:
			var j := (i + 1) % n
			if (low[i].y + low[j].y) * 0.5 > mid.y:
				draw_colored_polygon(PackedVector2Array([low[i], low[j], top[j], top[i]]), Color(0.10, 0.42, 0.62, 0.8 * k))
				draw_line(low[i], top[i], Color(UITheme.LINE, 0.3 * k), 1.0, true)
				draw_line(low[j], top[j], Color(UITheme.LINE, 0.3 * k), 1.0, true)
		draw_colored_polygon(top, Color(0.24, 0.62, 0.84, 0.72 * k))
		top.append(top[0])
		draw_polyline(top, Color(UITheme.LINE, 0.62 * k), 1.0, true)

	## The gunship on her pad, or the attack shuttle with her wings folded up.
	func _ship() -> void:
		var poly := func(pts: Array, o: Vector2) -> PackedVector2Array:
			var out := PackedVector2Array()
			for p in pts:
				out.append(o + (p as Vector2))
			return out
		if map._craft == "gunship":
			var o := Vector2(ShipDecks.LAAT_AT.x, ShipDecks.LAAT_AT.z)
			_block(poly.call([Vector2(-0.5, 9.0), Vector2(-0.5, 3.0), Vector2(0.5, 3.0), Vector2(0.5, 9.0)], o), 0.8, 1.0, 1.9)
			_block(poly.call([Vector2(-1.9, 3.4), Vector2(-1.9, -3.2), Vector2(-1.0, -5.9), Vector2(1.0, -5.9), Vector2(1.9, -3.2), Vector2(1.9, 3.4)], o), 2.0, 1.0, 0.5)
			_block(poly.call([Vector2(-8.6, 1.5), Vector2(-8.6, 0.1), Vector2(-1.9, -1.7), Vector2(1.9, -1.7), Vector2(8.6, 0.1), Vector2(8.6, 1.5), Vector2(1.9, 2.3), Vector2(-1.9, 2.3)], o), 0.35, 1.0, 3.0)
			for x in [-1.35, 1.35]:
				_block(poly.call([Vector2(x - 0.65, 3.6), Vector2(x - 0.65, -2.8), Vector2(x + 0.65, -2.8), Vector2(x + 0.65, 3.6)], o), 0.8, 1.0, 3.4)

		elif map._craft == "shuttle":
			var o := Vector2(ShipDecks.SHUTTLE_AT.x, ShipDecks.SHUTTLE_AT.z)
			_block(poly.call([Vector2(-4.6, 6.9), Vector2(-4.6, 0.4), Vector2(-4.1, 0.4), Vector2(-4.1, 6.9)], o), 6.6, 0.9, 2.6)
			_block(poly.call([Vector2(-4.4, 8.6), Vector2(-5.4, 1.0), Vector2(-2.2, -5.4), Vector2(2.2, -5.4), Vector2(5.4, 1.0), Vector2(4.4, 8.6)], o), 2.2, 1.0, 0.8)
			_block(poly.call([Vector2(-1.7, -5.4), Vector2(-1.3, -10.2), Vector2(1.3, -10.2), Vector2(1.7, -5.4)], o), 1.7, 1.0, 1.0)
			_block(poly.call([Vector2(4.1, 6.9), Vector2(4.1, 0.4), Vector2(4.6, 0.4), Vector2(4.6, 6.9)], o), 6.6, 0.9, 2.6)

	func _holo() -> void:
		var c := map.at(id, Vector2.ZERO, 0.95)
		draw_set_transform(c, 0.0, Vector2(1, SQUASH))
		draw_arc(Vector2.ZERO, 24.0, 0, TAU, 40, Color(UITheme.LINE, 0.8), 1.5, true)
		draw_set_transform(Vector2.ZERO)
		var g := c + Vector2(0, -17)
		draw_colored_polygon(PackedVector2Array([c + Vector2(-20, 0), c + Vector2(20, 0), g + Vector2(11, 0), g + Vector2(-11, 0)]), Color(UITheme.LINE, 0.12))
		draw_circle(g, 11.0, Color(UITheme.LINE, 0.22))
		draw_arc(g, 11.0, 0, TAU, 32, Color(UITheme.LINE, 0.95), 1.3, true)
		for s in [0.35, 0.75]:
			draw_set_transform(g, 0.0, Vector2(s, 1.0))
			draw_arc(Vector2.ZERO, 11.0, 0, TAU, 28, Color(UITheme.LINE, 0.4), 1.0, true)
		draw_set_transform(g, 0.0, Vector2(1.0, 0.35))
		draw_arc(Vector2.ZERO, 11.0, 0, TAU, 28, Color(UITheme.LINE, 0.4), 1.0, true)
		draw_set_transform(Vector2.ZERO)

	func _core() -> void:
		var c := map.at(id, Vector2(ReactorRoom.CORE.x, ReactorRoom.CORE.z), 1.6)
		draw_line(c, c + Vector2(0, -22), Color(UITheme.LINE, 0.25), 13.0)
		draw_line(c, c + Vector2(0, -22), Color(0.9, 1.0, 1.0, 0.8), 4.0)


# ================================================================ a face

class _Pin extends Button:
	var map: DeckMap
	var who := {}
	var room := ""
	var foot := Vector2.ZERO        # where he stands, on the map
	var rest := Vector2.ZERO        # where his face has its place, after the last step
	var was := Vector2.ZERO         # and after the one before
	var spot := Vector2.ZERO        # his face as it's drawn, between the two
	var home := Vector2.ZERO        # right over his feet, when he last moved
	var stir := 0.0                 # seconds he may still shift
	var px := FACE
	var tight := 1.0                # smaller where it's crowded
	var fresh := true
	var _pic: TextureRect
	var _look := ""
	var _name: Label
	var _star: TextureRect
	var _hurt: TextureRect

	func _init() -> void:
		focus_mode = Control.FOCUS_NONE
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		for st in ["normal", "hover", "pressed", "disabled", "focus", "hover_pressed"]:
			add_theme_stylebox_override(st, StyleBoxEmpty.new())

	func _ready() -> void:
		_name = UITheme.title("", 13)
		_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_name.add_theme_color_override("font_outline_color", Color(0, 0.05, 0.1, 0.95))
		_name.add_theme_constant_override("outline_size", 5)
		_name.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_name)
		_star = UITheme.line_icon("star", 15, UITheme.LINE)
		_hurt = UITheme.line_icon("med", 14, UITheme.ACCENT)
		for c in [_star, _hurt]:
			(c as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
			add_child(c)
		if not who.is_empty():
			say(who)

	func say(p: Dictionary) -> void:
		who = p
		if _name == null:
			return
		var look := str([p.id, p.rank, p.look])
		if look != _look:
			_look = look
			if HoloHeads.has(p.look):
				picture()
			else:
				map._todo.append(self)
		if _pic != null:
			_pic.modulate = HoloHeads.HURT if p.hurt else HoloHeads.BLUE
		_name.text = String(p.name).get_slice(" ", String(p.name).get_slice_count(" ") - 1)
		_name.add_theme_color_override("font_color", UITheme.AMBER_TEXT if p.wants else UITheme.TEXT)
		_star.visible = p.star and not p.wants
		_hurt.visible = p.hurt
		queue_redraw()

	func picture() -> void:
		if _pic != null:
			_pic.queue_free()
		_pic = HoloHeads.bust(who.look, int(FACE), HoloHeads.HURT if who.hurt else HoloHeads.BLUE)
		_pic.custom_minimum_size = Vector2.ZERO
		add_child(_pic)
		move_child(_pic, 0)

	## Room he takes up, with his name under him.
	func wide() -> float:
		return (47.0 if who.crew else 29.0) * tight

	func _has_point(p: Vector2) -> bool:
		return p.distance_to(size * 0.5) < px * 0.5 + 3.0

	## In a crowd the pushing never comes out even: let it die down.
	func cool() -> void:
		rest = was.lerp(rest, clampf(stir / 0.8, 0.0, 1.0))
		stir = maxf(0.0, stir - STEP)

	func settle(k := 1.0) -> void:
		spot = was.lerp(rest, k)
		var big := px * (1.14 if map._over == self else 1.0)
		if absf(size.x - big) > 0.01:
			size = Vector2(big, big)
			queue_redraw()
		position = spot - size * 0.5
		if _pic != null:
			_pic.position = size * 0.05
			_pic.size = size * 0.9
		modulate.a = 0.45 if map.shut(room) else 1.0
		_name.visible = who.crew and (who.known or who.wants) and tight > 0.8 and map._over != self
		_name.size.x = 80.0
		_name.position = Vector2(size.x * 0.5 - 40.0, size.y - 3.0)
		_star.position = Vector2(size.x - 9.0, -4.0)
		_hurt.position = Vector2(-5.0, -4.0)

	func _draw() -> void:
		var c := size * 0.5
		var r := size.x * 0.5
		var on := map._over == self
		var col := UITheme.GOLD if who.wants else (Color.WHITE if on else UITheme.BLUE)
		draw_circle(c, r, Color(0, 0.04, 0.08, 0.5))
		draw_circle(c, r - 0.5, Color(0.36, 0.24, 0.03, 0.97) if who.wants else (Color(0.1, 0.4, 0.6, 0.97) if on else Color(0.03, 0.17, 0.29, 0.95)))
		draw_arc(c, r - 0.8, 0, TAU, 40, col, 2.0 if on or who.wants else 1.4, true)
