class_name RollCall
extends RefCounted
## The names of all the men you've lost, read out in the memorial hall. It goes
## dark, and when you see again the men who are free stand down the hall in two
## ranks, their helmets under their arms, and the lamps are down. Minks reads
## from his book, and with every name the lamp over that man's niche comes up.
## Then they salute. Any key ends it. The newest are read last.

enum {DOWN, SETS, UP, READS, LAST, OUT, BACK}

const MOST := 8                # men in the ranks
const SIDE := 1.28             # how far off the middle of the hall they stand
const EACH := [0.62, 2.3]      # seconds a name has, at least and at most
const ALL := 50.0              # ... and all of them together, if there are many
const LONGER := 1.5            # and a line somebody left for him
const LOW := 0.16              # the lamps of the niches before his name is read ...
const ROOM := 0.34             # ... and the hall's own
const YOU := Vector3(1.02, 0, 0.72)            # where you stand, from the rifle
const LOOK := Vector3(-1.0, 1.15, -6.5)       # and what you look at
const HIM := Vector3(-0.95, 0, -1.62)          # the man who reads ...
const TO := Vector3(0.6, 0, -3.7)              # ... and which way he stands
const BEST := "That's all of them, sir."
const STAYS := 3               # so many of them are still there when it's light again

var desk: MemorialDesk
var room: Node3D
var card: RollCard
var reader: CrewWalk.Man
var ranks: Array = []          # the men in them
var men: Array = []            # who is read, the first to fall first
var phase := DOWN
var t := 0.0
var _n := -1                   # whose name it is
var _next := 0.0               # seconds till the one after him
var _up := {}                  # niche -> how long its lamp has been coming up
var _wait: Array = []          # what's still to be done while it's dark
var _book: NamesBook
var _bare := false
var _said := false
var _salutes := false


func _init(d: MemorialDesk) -> void:
	desk = d
	room = d.room
	men = Game.fallen.duplicate()
	men.reverse()
	room._lifting = true
	room._hud.tags.clear()
	room._make_fade()
	card = RollCard.new()
	room._layer.add_child(card)
	room._layer.move_child(card, (room._walk_ui as Control).get_index())
	Sfx.play("ui_click")


# ---------------------------------------------------------------- who is there

static func _free(m: CrewWalk.Man, crew: CrewWalk) -> bool:
	return m.rig != null and m.body != null and m.leg == "" and m.dash == null and not m.busy and not m.held and not m.life.has("works") and not m.life.has("duty") \
		and not crew.hurt(m.id) and not crew.armed(m) and not (m.rest != null and m.rest.hurt)


## Minks, or if he's not aboard Lieutenant Rook, or whoever has the highest rank.
func _pick_reader() -> CrewWalk.Man:
	var crew: CrewWalk = room._roam
	for id in ["minks", "rook"]:
		var m: CrewWalk.Man = crew.men.get(id)
		if m != null and _free(m, crew):
			return m
	var best: CrewWalk.Man = null
	for m: CrewWalk.Man in crew.men.values():
		if _free(m, crew) and (best == null or _rank(m.id) < _rank(best.id)):
			best = m
	return best


static func _rank(id: String) -> int:
	return Ranks.order(String(Aboard.trooper(id).get("rank", "private")))


## Those who come: the crew before your other men, and otherwise whoever.
func _pick_men() -> Array:
	var crew: CrewWalk = room._roam
	var some := []
	for m: CrewWalk.Man in crew.men.values():
		# (Vale keeps to his console, and somebody has the watch)
		if m != reader and _free(m, crew) and m.life.rooms.size() > 1 and not m.life.get("watch", false):
			some.append([randf() + (0.4 if Aboard.is_man(m.id) else 0.0), m])
	some.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	return some.slice(0, MOST).map(func(e: Array) -> CrewWalk.Man: return e[1])


func _spot(off: Vector3) -> Vector3:
	return desk._base() + MemorialRoom.CROSS + off


## What's done in the dark, one thing a frame.
func _sets() -> void:
	var crew: CrewWalk = room._roam
	crew.still = true
	room._chat.quiet()
	reader = _pick_reader()
	ranks = _pick_men()
	_wait.append(func() -> void:
		var walk: HubWalk = room._walk
		walk.pos = _spot(YOU)
		walk.vel = Vector3.ZERO
		var d := LOOK - YOU - Vector3(0, HubWalk.EYE, 0)
		walk.yaw = atan2(-d.x, -d.z)
		walk.pitch = atan2(d.y, Vector2(d.x, d.z).length())
		desk.refresh(true)
		MemorialRoom.dim(desk.info, ROOM)
		for n in desk.wall.men.size():
			desk.wall.lamp(n, LOW)
		for m: CrewWalk.Man in crew.men.values():
			# (whoever else is in here)
			if m != reader and not m in ranks and m.rig != null and CrewLife.room_at(m.rig.position) == "memorial":
				crew._put(m, m.post)
		room._apply_view())
	for i in ranks.size():
		_wait.append(_stand.bind(ranks[i], i))
	if reader != null:
		_wait.append(_read_from)


func _stand(m: CrewWalk.Man, i: int) -> void:
	var crew: CrewWalk = room._roam
	var s := 1.0 if i % 2 == 0 else -1.0
	var z := MemorialRoom.FIRST + (MemorialRoom.BAYS - 1 - i / 2) * MemorialRoom.BAY - MemorialRoom.CROSS.z
	crew._put(m, {"name": "the roll call %d" % i, "room": "memorial", "deck": "hangar", "at": _spot(Vector3(s * SIDE, 0, z)), "face": _spot(Vector3(s * 0.35, 0, 0)), "kind": "stand"})
	crew.hat_off(m)
	m.left = INF


## Minks has his book, anybody else the list on his datapad.
func _read_from() -> void:
	var crew: CrewWalk = room._roam
	crew._put(reader, {"name": "the roll call", "room": "memorial", "deck": "hangar", "at": _spot(HIM), "face": _spot(TO), "kind": "stand"})
	reader.left = INF
	_bare = not room.bare_headed(reader.id)
	if _bare:
		reader.rig.wear(false)
	crew._play(reader, "walk/reading", 0.0)
	reader.stood = INF
	if reader.id == "minks":
		_book = NamesBook.new()
		_book.scale = Vector3.ONE * 0.78
		_list(_book)
		if reader.rig.hand_prop(_book) != null:
			RoomDressing._set_layer(_book, MemorialRoom.LAYER)
			crew._hold_pad(reader, false)


## The last of the names, in his hand, over both pages.
func _list(b: NamesBook) -> void:
	var some := men.slice(maxi(0, men.size() - 14))
	for leaf: NamesBook.Leaf in [b.left, b.right]:
		leaf.pencil = false
		leaf.done = []
		for i in 7:
			var k := i + (0 if leaf == b.left else 7)
			if k < some.size():
				for l in [[Ranks.called(some[k]), 112.0, 190.0, 50.0], [String((some[k].get("fell", {}) as Dictionary).get("p", "")), 150.0, 250.0, 29.0]]:
					for st: PackedVector2Array in NamesBook.strokes(l[0], "minks", Vector2(l[1], float(l[2]) + i * 150.0), l[3], 0.3 * (i % 3 - 1)):
						leaf.done.append([st, NamesBook.INK, 5.8 if l[3] > 40.0 else 4.6])
		leaf.changed()


# ---------------------------------------------------------------- as it goes

## False once it's all over.
func tick(delta: float) -> bool:
	t += delta
	Sfx.talk_over()
	if room._ui_busy() and phase < OUT:
		_to(OUT)
	card.visible = not room._ui_busy()
	match phase:
		DOWN:
			room._fade.modulate.a = minf(1.0, t / 0.7)
			if t >= 0.75:
				_sets()
				_to(SETS)
		SETS:
			if not _wait.is_empty():
				(_wait.pop_front() as Callable).call()
				t = 0.0
			elif t > 0.5:
				_to(UP)
		UP:
			room._fade.modulate.a = 1.0 - smoothstep(0.0, 1.6, t)
			if t > 2.6:
				_to(READS)
		READS:
			_reads(delta)
		LAST:
			_last()
		OUT:
			room._fade.modulate.a = maxf(room._fade.modulate.a, minf(1.0, t / 0.6))
			if t > 0.7:
				_puts_back()
				_to(BACK)
		BACK:
			room._fade.modulate.a = 1.0 - smoothstep(0.15, 1.1, t)
			if t > 1.1:
				_done()
				return false
	_lamps(delta)
	card.tick(delta)
	return true


func _to(p: int) -> void:
	phase = p
	t = 0.0


func _lamps(delta: float) -> void:
	for n: int in _up.keys():
		_up[n] += delta
		var k := minf(1.0, float(_up[n]) / 0.7)
		desk.wall.lamp(n, lerpf(LOW, 1.0, TrooperRig.ease(k)))
		if k >= 1.0:
			_up.erase(n)


func _reads(delta: float) -> void:
	_next -= delta
	if _next > 0.0:
		return
	_n += 1
	if _n >= men.size():
		_to(LAST)
		return
	var who: Dictionary = men[_n]
	var secs := clampf(ALL / men.size(), EACH[0], EACH[1])
	var line := MemorialDesk.epitaph(who)
	_next = secs + (LONGER if line != "" else 0.0)
	card.name_him(who, line, reader, secs)
	var niche := desk.wall.niche_of(_n)
	if niche >= 0 and niche < desk.wall.men.size():
		_up[niche] = 0.0
		Sfx.play_from("switches_%d" % (1 + _n % 3), desk.info.memorial, MemorialRoom.niche(niche).origin, -19.0, 0.06)


func _last() -> void:
	if not _salutes and t > 1.2:
		_salutes = true
		for m: CrewWalk.Man in ranks:
			if m.moves != null and m.moves.has_hat():
				m.moves.salute(2.4, 1.0, randf_range(0.0, 0.32))
	if t > 1.2 and card.up():
		card.away()
	if not _said and t > 5.2:
		_said = true
		if reader != null:
			card.say(BEST, reader)
	if t > (7.9 if reader != null else 5.4):
		_to(OUT)


func input(event: InputEvent) -> bool:
	if event is InputEventMouseMotion:
		return false                # (you may look round)
	var press: bool = event is InputEventMouseButton and event.pressed or event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_E, KEY_ESCAPE, KEY_SPACE, KEY_ENTER]
	if press and phase in [UP, READS, LAST]:
		_to(OUT)
		card.away()
	return true


# ---------------------------------------------------------------- and after it

## In the dark again: the lamps up, most of them gone back to where they belong,
## and the last few on their way in a moment.
func _puts_back() -> void:
	var crew: CrewWalk = room._roam
	crew.still = false
	_up.clear()
	if desk.wall != null:
		for n in desk.wall.men.size():
			desk.wall.lamp(n, 1.0)
	MemorialRoom.dim(desk.info, 1.0)
	if is_instance_valid(_book):
		_book.get_parent().queue_free()
	var after := 4.0
	for m: CrewWalk.Man in ranks + ([reader] if reader != null else []):
		if m.rig == null or not is_instance_valid(m.rig):
			continue
		if m == reader and _bare:
			m.rig.wear(true)
		if ranks.find(m) >= STAYS:
			crew._put(m, m.post)
			m.left = randf_range(20.0, 90.0)
			continue
		m.left = after
		after += randf_range(5.0, 11.0)
		if m == reader:
			crew._play(m, "walk/at_ease", 0.0)


func _done() -> void:
	card.queue_free()
	room._lifting = false
	room._fade.hide()


## At once: another campaign, or you aren't here any more.
func over() -> void:
	if phase in [SETS, UP, READS, LAST, OUT]:
		_puts_back()
	_done()
