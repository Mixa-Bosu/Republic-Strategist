class_name CrewTalk
extends Node3D
## What you overhear as you walk the ship: the clones' chats, a line at a time
## in a box over whoever's speaking (OverheadBox), a word to you as you pass, and
## what they say when you walk in on one. CrewChats has the words, CrewWalk the
## men.
##
## A chat starts when the men it needs are together and you're near enough to
## hear it. If none can, two or three of them are sent to meet somewhere near
## you. None comes round again until you've heard all the others.
##
## They talk about the war as well (CrewMood): the fight they're back from, a
## mate in the medbay, the one who isn't coming back. Those chats name no names:
## `roles` says who may have them, and whoever fits is picked.

const EARSHOT := 7.5          # a chat waits for you to be this near
const GONE := 15.0            # and gives up when you're this far off
const TOGETHER := 6.5         # metres between men who are talking
const BETWEEN := Vector2(9.0, 24.0)       # quiet seconds after a chat
const MEET_WAIT := 45.0       # seconds they have to get there
const LIFT_WAIT := 60.0       # and more if one of them has to take the lift
const DISH_WAIT := 40.0       # or fetch himself a meal, or clear one away
const LEFT := 6.0             # seconds you're off somewhere else before they don't bother
const GREET_AT := 2.6         # metres you pass him at
const GREET_AGAIN := 210.0    # seconds till the same man greets you again
const GREET_GAP := 5.0        # and till anybody else does
const SAME_MOVE := 20.0       # nobody makes a gesture somebody made this lately
const WIDE_MOVE := 30.0       # nor swings his arms: people mostly just stand as they talk
const WIDE := ["gest/hands_forward", "gest/happy_hand", "gest/happy_hand2", "gest/dismissing", "gest/cocky", "gest/angry"]
const SMALL := ["gest/acknowledging", "gest/nod", "gest/long_nod", "gest/thoughtful_shake", "gest/look_away", "gest/sarcastic_nod"]
const TOLD := 4               # turns till they'd tell you again what they said about a fight
const ALOOF := ["vale", "sully", "minks", "uro"]   # (men with a way of talking all their own)
const STRAIGHT := ["rook", "vale"]   # nobody has heard these two laugh
const LAUGH_AT := 10.0        # metres: the tables furthest from Stew's hatch hear him too
const LATE := 1.2             # seconds after which it isn't funny any more

var room: Node3D
var crew: CrewWalk
var chat := {}                 # the one going on, or {}
var line_i := 0
var silent := false            # (tests: no chats start by themselves)
var alarmed := false           # red alert: nobody greets you or starts a chat (CrewAlarm)
var at_cards := false         # you're at the card table: only the men you play with talk to you (PlayerCards)
var _box: OverheadBox          # the chat's
var _hi: OverheadBox           # a greeting's
var _gap := 0.0
var _wait := 6.0
var _meet := {}                # {chat, left} while they're on their way to it
var _greeted := {}             # id -> when
var _greet_wait := 3.0
var _yours := false           # ... you, at the moment
var _pilot: CrewBody          # Hunker never walks, but he looks at whoever he talks to
var _moves := {}               # gesture -> when somebody last made it
var _clock := 0.0
var _heard := 0                # lines of this chat you were near enough to read
var _cut := {}                 # the chat you walked in on
var _caught := {}              # who you've caught dancing, and when
var _tick := 0.0
var _laughs := []              # who's about to chuckle: [id, seconds till he does, where the joke came from]
var _laughed := {}             # id -> when he last did


func setup(r: Node3D, c: CrewWalk) -> void:
	room = r
	crew = c
	_box = OverheadBox.new()
	_hi = OverheadBox.new()
	add_child(_box)
	add_child(_hi)


func tick(delta: float) -> void:
	_clock += delta
	if not crew.on or not room.walking or room._lifting:
		if not _box.over or not _hi.over or not chat.is_empty():
			quiet()
		return
	if room._ui_busy():
		_box.visible = false
		_hi.visible = false
		_box._say_on(false)
		_hi._say_on(false)
		return   # (you're talking to one of them)
	if not _cut.is_empty():
		_pick_up()
	var eye: Vector3 = room._camera.global_position
	var here := CrewLife.room_at(room._walk.pos)
	for b: OverheadBox in [_box, _hi]:
		if b.over:
			continue
		if b.rig != null and is_instance_valid(b.rig):
			b.tick(delta, eye, _hears(b.rig))
		else:
			b.hush()      # (he got other armour in the middle of it)
	_laugh(delta)
	if at_cards or alarmed:
		return
	_greet(delta, here)
	if chat.is_empty():
		_wait -= delta
		_tick -= delta
		if _tick <= 0.0 and not silent:
			_tick = 0.5
			_look_for_one(here)
	else:
		_go_on(delta)


## Is he in the room with you, or right before you in the doorway?
func _hears(rig: Node3D) -> bool:
	return CrewLife.room_at(rig.global_position) == CrewLife.room_at(room._walk.pos) or rig.global_position.distance_to(room._walk.pos) < 1.6


## Nobody says anything more.
func quiet() -> void:
	_box.hush()
	_hi.hush()
	_laughs.clear()
	_end()


# ---------------------------------------------------------------- a chat

func _look_for_one(here: String) -> void:
	if not _meet.is_empty():
		_meet.left -= 0.5
		var off: bool = here != _meet.where and (here != "hall" or (_meet.at as Vector3).distance_to(room._walk.pos) > EARSHOT)
		_meet.gone = float(_meet.gone) + 0.5 if off else 0.0
		if float(_meet.gone) > LEFT:
			_call_off()   # (you've gone somewhere else)
		elif _can_start(_meet.chat):
			if _ear(_meet.chat):
				start(_meet.chat)
			elif float(_meet.left) < -40.0:
				_call_off()
		elif float(_meet.left) <= 0.0:
			_call_off()
		return
	if _wait > 0.0:
		return
	var fresh := _fresh(here)
	fresh.shuffle()
	var soon := fresh.filter(func(c): return c.get("soon", false) and not (Game.story.get("overheard", {}) as Dictionary).has(c.id))
	soon = soon.filter(func(c): return c.room in ["any", here])
	fresh = soon + fresh.filter(func(c): return not c in soon)
	for c in fresh:
		if _can_start(c) and _ear(c):
			start(c)
			return
	# Nobody's together: some of them meet where you are, and rather men who
	# are about already than ones who have to come up in the lift.
	var some := []
	for c in fresh:
		var where: String = here if c.room == "any" else c.room
		if c.get("walk", false) or where != here or not _can_meet(c, here):
			continue
		var far := 0.0
		for id in speakers(c):
			var at := CrewLife.room_at(body(id).position)
			far += 0.0 if at == where else (1.0 if CrewLife.deck_of(at) == room._deck else 2.0)
		some.append([far if not c in soon else -1.0, c])
	some.sort_custom(func(a, b): return a[0] < b[0])
	for e in some.slice(0, 3):
		if _send(e[1], here):
			return
	_wait = 4.0


## Chats that fit how things are, the ones you haven't heard (as often) first,
## for somebody who's in the room `here`.
func _fresh(here: String) -> Array:
	var tags := CrewMood.tags(crew)
	var heard: Dictionary = Game.story.get("overheard", {})
	# What's on their minds comes first, mostly, where you can hear it, but each
	# of those only once.
	var told: Dictionary = Game.story.get("told", {})
	var hot := []
	for c in CrewChats.all():
		if c.get("when", "") in tags and SoFar.has(c.get("after", "")) and _room_for(c) and Game.turn - int(told.get(c.id, -100)) > TOLD:
			var now := fill_in(c)
			if not now.is_empty() and _names_known(now):
				hot.append(now)
	if here == "memorial":
		# (not the place for just anything)
		hot = hot.filter(func(c): return c.room == here or c.when == "mourn")
	if "mourn" in tags:
		return hot
	var by := hot.filter(func(c): return c.room in ["any", here])
	if not by.is_empty() and randf() < 0.75:
		return by
	var fit := CrewChats.all().filter(func(c): return not c.has("when") and (here != "memorial" or c.room == here) and SoFar.has(c.get("after", "")) and _room_for(c)).map(func(c): return fill_in(c)).filter(func(c): return not c.is_empty() and _names_known(c))
	if fit.is_empty():
		return hot
	var least := {}   # room -> how often you've heard the ones for there
	for c in fit:
		if speakers(c).all(func(id): return _here(id)):
			least[c.room] = mini(least.get(c.room, 1000000), int(heard.get(c.id, 0)))
	return fit.filter(func(c): return int(heard.get(c.id, 0)) <= int(least.get(c.room, 0))) + hot


## A chat with its roles given to men who are about: "vet" fought in the last
## fight, "home" didn't, "hurt" is the man in the medbay, "mate" anybody, "new"
## a man from Kamino who isn't in the regiment yet, "old" anybody else. {} if
## there aren't enough of them. {place} is where they fought, {dead} whom they
## lost, and {a} what the man in role "a" is called. One of the 83rd ("creed")
## is whoever he goes by aboard; {} if he isn't.
func fill_in(c: Dictionary, who := {}) -> Dictionary:
	var roles: Dictionary = c.get("roles", {})
	var words := {}
	var f := Game.last_fight()
	words["{place}"] = String(f.get("place", ""))
	var dead := Game.mourning()
	if dead != "":
		var full := String(Cast.info(dead).name)
		words["{dead}"] = full.get_slice(" ", full.get_slice_count(" ") - 1)
	var guests := speakers(c).filter(func(id): return id in Cast.MIASMA)
	if roles.is_empty() and guests.is_empty() and not c.has("when"):
		return c
	who = who.duplicate()
	for id in guests:
		who[id] = Aboard.named(id)
		if who[id] == "":
			return {}
	for r in roles:
		if who.has(r):
			continue
		var some := _who_could(String(roles[r]), f).filter(func(id): return not id in who.values() and not id in speakers(c))
		if some.is_empty():
			return {}
		# (rather somebody who's in the room already than one who has to come)
		var where := CrewLife.room_at(room._walk.pos) if c.room == "any" else String(c.room)
		var by := some.filter(func(id): return CrewLife.room_at(body(id).position) == where)
		if not by.is_empty():
			some = by
		who[r] = some.pick_random()
	for r in roles:
		words["{%s}" % r] = Cast.short_of(who[r]).get_slice(" ", 1)
	var said := func(l: String) -> String:
		var by := l.get_slice("|", 0)
		var text := l.substr(by.length() + 1)
		for w in words:
			text = text.replace(w, words[w])
		return String(who.get(by, by)) + "|" + text
	var out := c.duplicate(true)
	out.say = c.say.map(said)
	if c.has("straight"):
		out.straight = c.straight.map(func(id): return who.get(id, id))
	if c.has("cut"):
		out.cut = c.cut.map(said)
		out.again = said.call(c.again)
		for y in out.you:
			y[1] = (y[1] as Array).map(said)
	if roles.values().has("hurt"):
		out.hurt = who[roles.find_key("hurt")]
	return out


func _who_could(role: String, f: Dictionary) -> Array:
	if role == "hurt":
		var id := crew.patient()
		return [id] if id != "" and not _guest(id) else []
	var men: Dictionary = f.get("men", {})
	return crew.men.keys().filter(func(id):
		if id in ALOOF or _guest(id) or not _here(id) or crew.abed(id) != null or not Cast.known(id):
			return false
		match role:
			"mate":
				return true
			"new", "old":
				var number := Aboard.is_man(id) and RankRules.unassigned(Aboard.trooper(id))
				return number == (role == "new") and id != "chime"      # (he has never been out)
		return men.has(id) == (role == "vet"))


## One of the 83rd's six: they talk their own way (MiasmaChats), and aren't
## just anybody.
static func _guest(id: String) -> bool:
	return Aboard.is_man(id) and Cast.id_in(Aboard.trooper(id)) in Cast.MIASMA


## Whoever `id` is, as he stands there: a clone, or Stew behind his counter.
func body(id: String) -> Node3D:
	return room._cook if id == "stew" else room.crew_rig(id)


static func speakers(c: Dictionary) -> Array:
	var out := []
	for l in c.say:
		var id: String = String(l).get_slice("|", 0)
		if not id in out:
			out.append(id)
	return out


func _here(id: String) -> bool:
	return body(id) != null and not Cast.gone(id) and not Cast.away(id) and not Game.cast_wounded(id)


## The same for this chat: a wounded man is up to a word from his bed.
func _able(id: String, c: Dictionary) -> bool:
	if room._brig != null and room._brig.guides(id):
		return false      # (he's showing you round)
	return _here(id) or (c.get("hurt", "") == id and crew.patient() == id)


## Not at the tables, nor about them, while the mess hall is in pieces.
static func _room_for(c: Dictionary) -> bool:
	return Works.open("mess") or not (c.room == "mess" or SoFar.at_table(c.say))


## Nobody says a name before you know it.
static func _names_known(c: Dictionary) -> bool:
	var answers := [c.get("again", "")]
	for y in c.get("you", []):
		answers.append(y[0])
		answers.append_array(y[1])
	for who in Cast.CAST.keys() + Cast.BUNK.keys():
		if Cast.known(who) and (c.has("when") or not Game.cast_dead(who)) and (not Pods.missing(who) or SoFar.about_missing(String(c.get("after", "")))):
			continue   # (and nobody chats about a dead man, or a missing one, as if he were next door)
		var full := String(Cast.info(who).name)
		var called := full.get_slice(" ", full.get_slice_count(" ") - 1)
		for l in c.say + c.get("cut", []) + answers:
			if String(l).contains(called):
				return false
	# (and the 83rd's men are only talked about while they're aboard)
	for who in Cast.MIASMA:
		if Aboard.here(who):
			continue
		var called := String(Cast.info(who).name).get_slice(" ", String(Cast.info(who).name).get_slice_count(" ") - 1)
		for l in c.say + c.get("cut", []) + answers:
			if String(l).contains(called) and RegEx.create_from_string("\\b%s\\b" % called).search(String(l)) != null:
				return false
	return true


func _can_start(c: Dictionary) -> bool:
	var at := []
	for id in speakers(c):
		var rig: Node3D = body(id)
		if rig == null or not _able(id, c) or not rig.visible:
			return false
		var m: CrewWalk.Man = crew.men.get(id)
		if m != null:
			if m.held or crew.braced(m) or (crew.abed(id) != null and c.get("hurt", "") != id):
				return false
			if c.get("walk", false) != (m.doing == CrewWalk.WALK):
				return false
			if m.doing in [CrewWalk.RISE, CrewWalk.SETTLE, CrewWalk.SERVE]:
				return false
			if (m.meal != null and not m.meal.ready()) or m.job != null:
				return false
		elif c.get("walk", false) or (rig is MessCook and (rig as MessCook).serving()):
			return false
		if c.room != "any" and CrewLife.room_at(rig.position) != c.room:
			return false
		at.append(rig.position)
	for p in at:
		if (p as Vector3).distance_to(at[0]) > (3.2 if c.get("walk", false) else TOGETHER):
			return false
	return true


## Near enough to them to hear, and in the same room or just outside it.
func _ear(c: Dictionary) -> bool:
	var rig: Node3D = body(speakers(c)[0])
	return rig != null and rig.position.distance_to(room._walk.pos) < (EARSHOT if c.room != "hangar" else EARSHOT * 1.6)


func _movable(id: String) -> bool:
	var m: CrewWalk.Man = crew.men.get(id)
	return m != null and m.rig != null and m.doing == CrewWalk.STAY and not m.held and not m.busy and m.rest == null and not crew.braced(m) and not crew._news.get(id, false)


func _can_meet(c: Dictionary, here: String) -> bool:
	var where: String = here if c.room == "any" else c.room
	for id in speakers(c):
		if not _able(id, c):
			return false
		var rig: Node3D = body(id)
		var m: CrewWalk.Man = crew.men.get(id)
		if (CrewLife.room_at(rig.position) != where or (m != null and m.doing != CrewWalk.STAY)) and not _movable(id):
			return false   # (he can't come, or he's only passing through)
	return true


## Off they go, to places near each other.
func _send(c: Dictionary, here: String) -> bool:
	var where: String = here if c.room == "any" else c.room
	var ids := speakers(c)
	# Round whoever can't leave (Chime at his table), or else the first there.
	ids.sort_custom(func(a, b): return int(_movable(a)) * 2 + int(CrewLife.room_at(body(a).position) != where) \
		< int(_movable(b)) * 2 + int(CrewLife.room_at(body(b).position) != where))
	var lead: Node3D = body(ids[0])
	var middle := lead.position
	if CrewLife.room_at(middle) != where:
		var to := crew.free_near(crew.men[ids[0]], where, room._walk.pos, 2.0)
		if to.is_empty() or not crew.go(crew.men[ids[0]], to):
			return false
		middle = to.at
	for i in range(1, ids.size()):
		var rig: Node3D = body(ids[i])
		if CrewLife.room_at(rig.position) == where and rig.position.distance_to(middle) < 4.0:
			continue
		if not _movable(ids[i]):
			if rig.position.distance_to(middle) < TOGETHER:
				continue
			return false
		var to := crew.free_near(crew.men[ids[i]], where, middle, 0.8)
		if to.is_empty() or (to.at as Vector3).distance_to(middle) > TOGETHER - 0.5 or not crew.go(crew.men[ids[i]], to):
			return false
	var lift := false
	var dish := false
	for id in ids:
		if crew.men.has(id):
			var m: CrewWalk.Man = crew.men[id]
			m.busy = true
			dish = dish or m.meal != null or m.job != null or not m.via.is_empty()
			lift = lift or m.deck != m.place.deck
	_meet = {"chat": c, "where": where, "at": middle, "gone": 0.0, "left": MEET_WAIT + (LIFT_WAIT if lift else 0.0) + (DISH_WAIT if dish else 0.0)}
	return true


func _call_off() -> void:
	for id in speakers(_meet.chat):
		if crew.men.has(id):
			(crew.men[id] as CrewWalk.Man).busy = false
	_meet = {}
	_wait = 3.0


func start(c: Dictionary, from := 0) -> void:
	_meet = {}
	chat = c
	line_i = from
	_heard = 0
	for id in speakers(c):
		if crew.men.has(id):
			(crew.men[id] as CrewWalk.Man).busy = true
	_gap = randf_range(0.4, 1.2)
	_box.hush()


func _go_on(delta: float) -> void:
	var far := INF
	for id in speakers(chat):
		var rig: Node3D = body(id)
		if rig == null or not _able(id, chat):
			_end()
			return
		far = minf(far, rig.position.distance_to(room._walk.pos))
	if far > GONE:
		_box.hush()
		_end()
		return
	if not _box.over:
		return
	if not _hi.over and _hi.rig in speakers(chat).map(func(id): return body(id)):
		return   # (one of them is saying hello to you)
	_gap -= delta
	if _gap > 0.0:
		return
	if line_i >= chat.say.size():
		_end()
		return
	if far < OverheadBox.NEAR:
		_heard += 1
	var l := String(chat.say[line_i])
	line_i += 1
	_say(_box, l.get_slice("|", 0), l.get_slice("|", 1), speakers(chat))
	if l.get_slice("|", 2) == "joke":
		_joke(l.get_slice("|", 0), _box, chat.get("straight", []))
	elif line_i < chat.say.size() and String(chat.say[line_i]).ends_with("|joke") and CrewLife.room_at(body(l.get_slice("|", 0)).position) == "mess":
		for id in crew.men:
			# (each for as long as he likes, or all the spoons go down at once)
			_hush(id, _box.line.total + OverheadBox.HOLD + randf_range(1.5, 4.5))
	_gap = randf_range(0.1, 0.5)


## The chat's over: they stay a while, then go their own ways.
func _end() -> void:
	if not chat.is_empty():
		if _heard * 2 >= chat.say.size():
			mark_heard(chat.id)
		# It breaks up the way chats do: one of them turns away first, or just
		# walks off, and the others stand there a while yet, each as long as he
		# likes, so that they don't all turn back at the same time.
		var ids := speakers(chat)
		ids.shuffle()
		var wait := randf_range(1.0, 2.6)
		for i in ids.size():
			var id: String = ids[i]
			var m: CrewWalk.Man = crew.men.get(id)
			if id == "hunker":
				get_tree().create_timer(wait).timeout.connect(func():
					if chat.is_empty() and not _yours:
						_look_over("hunker", Vector3.INF))
			if m != null:
				m.busy = false
				m.left = wait if i == 0 and randf() < 0.6 else maxf(m.left, wait + randf_range(6.0, 30.0))
				if m.look == Vector3.INF and m.look_in > 0.0:
					crew.turn_to(m, Vector3.INF)   # (he never got round to it)
				else:
					# (some never turn back at all: they stay as they are till they go)
					crew.turn_to(m, Vector3.INF, wait if randf() < 0.6 else m.left + 60.0)
				crew.sit_quiet(m)
			wait += randf_range(1.6, 5.0)
	elif not _meet.is_empty():
		_call_off()
	chat = {}
	_wait = randf_range(BETWEEN.x, BETWEEN.y)


func mark_heard(id: String) -> void:
	if not Game.story.has("overheard"):
		Game.story.overheard = {}
	Game.story.overheard[id] = int(Game.story.overheard.get(id, 0)) + 1
	if not Game.story.has("told"):
		Game.story.told = {}
	Game.story.told[id] = Game.turn


## One of them speaks: the box, his hum, his hands; the others look at him.
func _say(box: OverheadBox, id: String, text: String, all: Array) -> void:
	var rig: Node3D = body(id)
	var m: CrewWalk.Man = crew.men.get(id)
	var low: bool = crew.sitting(id) == 1 or (m == null and room._crew.has(id) and room._crew_height(id) < 1.5)
	if rig is TrooperRig:
		CrewFlow.of(rig)      # (before he opens his mouth: his head goes with the words)
	box.say(rig, id, text, 1.98 if rig is MessCook else (1.42 if low else (1.74 if rig.pose == "lean" else 1.86)))
	var bed := crew.abed(id)
	if bed != null:
		box.spot = bed.head() + Vector3(0, 0.34, 0)
	var mine := head_of(id)
	var next := ""
	for o in all:
		var om: CrewWalk.Man = crew.men.get(o)
		if o != id:
			if next == "":
				next = o
			_look_over(o, mine)
			if om != null and (om.look_in <= 0.0 or om.looks == Vector3.INF):
				# (one of them is quicker to look round than the next)
				crew.turn_to(om, mine - Vector3(0, 1.62, 0), randf_range(0.05, 0.35) + (randf_range(0.0, 0.8) if om.look == Vector3.INF else 0.0))
			if om != null and crew.sitting(o) == 1:
				crew.sit_quiet(om)
	if next != "":
		_look_over(id, head_of(next))
	if m != null:
		if next != "":
			crew.turn_to(m, head_of(next) - Vector3(0, 1.62, 0))
		crew.sway(m)
		if low:
			crew.sit_talking(m)
	if rig is MessCook:
		if randf() < 0.6:
			(rig as MessCook).gesture(["nod", "shake", "dismissing"].pick_random())
	elif CrewFlow.of(rig) != null:
		# (whatever his hands are at: CrewFlow knows if it's only his head's)
		if not rig.has_meta("job"):
			var g := _move_for(text)
			if g != "":
				rig.gesture(g)
			elif m != null and m.body != null and not low:
				m.body.has_word(box.line.total)
	elif not crew.nods(id) and (m == null or m.doing == CrewWalk.STAY) and room.can_gesture(rig):
		var g := _move_for(text)
		if g != "":
			rig.gesture(g, 0.35)


## Somebody tells a joke over dinner: one or two of the men chuckle when he's
## done, never both at once. First the ones he told it to, then the other
## tables, and there whoever laughed longest ago, so it isn't the same two every
## time.
func _joke(teller: String, box: OverheadBox, straight: Array) -> void:
	var at: Vector3 = body(teller).position
	if Game.mourning() != "" or CrewLife.room_at(at) != "mess":
		return
	var some := crew.men.keys().filter(func(id): return id != teller and not id in straight and not id in STRAIGHT and _may_laugh(id, at))
	some.shuffle()
	some.sort_custom(func(a, b): return float(_laughed.get(a, -INF)) < float(_laughed.get(b, -INF)))
	var own := speakers(chat) if box == _box and not chat.is_empty() else []
	some = some.filter(func(id): return id in own) + some.filter(func(id): return not id in own)
	some = some.slice(0, 1 if randf() < 0.35 else 2)
	var wait := box.line.total + randf_range(0.15, 0.4)
	for id in some:
		_hush(id, wait + 2.5)
		_laughs.append([id, wait, at])
		wait += randf_range(0.45, 0.9)


## (Developer menu) A joke told in the mess right away, so you can see who
## laughs: "" if nobody's there to tell one, or else who has it.
func try_joke() -> String:
	var some := CrewChats.all().filter(func(c): return c.room == "mess" and (c.say as Array).any(func(l): return String(l).ends_with("|joke"))) \
		.map(func(c): return fill_in(c)).filter(func(c): return not c.is_empty() and speakers(c).all(func(id): return _here(id)))
	if some.is_empty():
		return ""
	var c: Dictionary = some.pick_random()
	quiet()
	# (and two more at the tables, for a joke the other one doesn't laugh at)
	var more := crew.men.keys().filter(func(id): return not id in speakers(c) and not id in STRAIGHT and _here(id) and crew.men[id].rig != null)
	more.shuffle()
	for id in speakers(c) + more.slice(0, 2):
		if crew.men.has(id) and not (crew.sitting(id) == 1 and crew.room_of(id) == "mess"):
			var seats := crew._free_places(crew.men[id], "mess").filter(func(p): return p.kind == "eat")
			if seats.is_empty():
				return ""
			seats.sort_custom(func(a, b): return (a.at as Vector3).distance_to(room._cook.position) < (b.at as Vector3).distance_to(room._cook.position))
			crew._put(crew.men[id], seats[0])
	start(c)
	return " and ".join(speakers(c).map(func(id): return Cast.short_of(id)))


## No spoon at his mouth when the joke comes.
func _hush(id: String, secs: float) -> void:
	var m: CrewWalk.Man = crew.men[id]
	if m.meal != null:
		m.meal.hushed = secs


func _may_laugh(id: String, at: Vector3) -> bool:
	var m: CrewWalk.Man = crew.men[id]
	return m.rig != null and is_instance_valid(m.body) and m.rig.is_visible_in_tree() and _here(id) and not m.held and not speaking(id) \
		and m.doing == CrewWalk.STAY and m.job == null and m.rest == null and (m.meal == null or m.meal.ready()) \
		and CrewLife.room_at(m.rig.position) == "mess" and m.rig.position.distance_to(at) < LAUGH_AT


func _laugh(delta: float) -> void:
	for e in _laughs.duplicate():
		e[1] -= delta
		if e[1] > 0.0:
			continue
		var m: CrewWalk.Man = crew.men.get(e[0])
		if e[1] < -LATE or m == null or m.rig == null or not is_instance_valid(m.body) or not m.rig.is_visible_in_tree() \
				or m.doing != CrewWalk.STAY or m.held:
			_laughs.erase(e)
			continue
		if speaking(e[0]) or (m.meal != null and m.meal.mouth_full()):
			continue      # (he swallows first, or says good morning to you)
		_laughs.erase(e)
		_laughed[e[0]] = _clock
		for o in _laughs:   # (nobody else in the same moment, if this one had to swallow first)
			o[1] = maxf(o[1], randf_range(0.45, 0.8))
		if not m.busy:    # (at another table: he looks over)
			crew.turn_to(m, e[2])
			crew.turn_to(m, Vector3.INF, randf_range(2.0, 3.5))
		m.body.chuckle()
		Voice.grunt(e[0], "chuckle", {"at": m.rig, "unit": 4.0, "db": -3.0})


## Where his face is, near enough.
func head_of(id: String) -> Vector3:
	var bed := crew.abed(id)
	return bed.head() if bed != null else body(id).position + Vector3(0, 1.62, 0)


## You've woken him.
func mumble(id: String) -> void:
	if not _hi.over:
		return
	_greeted[id] = _clock
	_greet_wait = GREET_GAP
	_say(_hi, id, CrewChats.ASLEEP.pick_random(), [])


## You talk to him yourself. (The others turn to you by CrewWalk.)
func face_you(id: String) -> void:
	if id == "hunker":
		_yours = true
		_look_over(id, room._walk.pos + Vector3(0, room._walk.tall, 0))


func let_go() -> void:
	if _yours:
		_yours = false
		if chat.is_empty() or not "hunker" in speakers(chat):
			_look_over("hunker", Vector3.INF)      # (else he's back in the chat you walked in on)


func _look_over(id: String, at: Vector3) -> void:
	if id != "hunker":
		return
	var rig: Node3D = body(id)
	if rig == null:
		return
	if _pilot == null or not is_instance_valid(_pilot) or _pilot.rig != rig:
		_pilot = CrewBody.on_rig(rig)
	if _pilot != null:
		_pilot.still = true
		_pilot.gaze = at
		_pilot.sat = at != Vector3.INF      # (nobody turns him to you: he looks round over his shoulder)
		if rig is TrooperRig and rig.flow != null:
			rig.flow.minds = at != Vector3.INF      # (and his clip doesn't look away over it)


## Hands for the words, never the move somebody made a moment ago.
func _move_for(text: String) -> String:
	var g := GesturePick.for_line(text)
	if g in WIDE and _clock - float(_moves.get("wide", -100.0)) < WIDE_MOVE or _clock - float(_moves.get(g, -100.0)) < SAME_MOVE:
		var other := SMALL.filter(func(o): return _clock - float(_moves.get(o, -100.0)) >= SAME_MOVE)
		g = other.pick_random() if not other.is_empty() and randf() < 0.6 else ""
	if g != "":
		_moves[g] = _clock
		if g in WIDE:
			_moves["wide"] = _clock
	return g


# ---------------------------------------------------------------- you walk past

func _greet(delta: float, here: String) -> void:
	_greet_wait -= delta
	if _greet_wait > 0.0 or not _hi.over:
		return
	var you: Vector3 = room._walk.pos
	var moving: bool = Vector2(room._walk.vel.x, room._walk.vel.z).length() > 0.5
	var who := ""
	var near := GREET_AT
	for id in CrewChats.GREET.keys() + crew.men.keys().filter(Aboard.is_man):
		var rig: Node3D = body(id)
		if rig == null or not rig.visible or not _here_even_hurt(id) or Greetings.pending(id) or (room._brig != null and room._brig.guides(id)):
			continue
		if crew.abed(id) != null and crew.abed(id).asleep():
			continue
		var to := rig.position - you
		var d := Vector2(to.x, to.z).length()
		if absf(to.y) > 2.0 or d >= near or d < 0.3 or CrewLife.room_at(rig.position) != here:
			continue
		var m: CrewWalk.Man = crew.men.get(id)
		if not moving and (m == null or m.doing != CrewWalk.WALK):
			continue
		if to.normalized().dot(room._walk.forward()) < 0.35:
			continue   # (you wouldn't see it)
		if _clock - float(_greeted.get(id, -1000.0)) < GREET_AGAIN:
			continue
		near = d
		who = id
	if who == "":
		return
	var talking: bool = not chat.is_empty() and who in speakers(chat)
	if talking and not _box.over:
		return   # (he lets the other one finish)
	_greeted[who] = _clock
	_greet_wait = GREET_GAP
	var m: CrewWalk.Man = crew.men.get(who)
	if here == "memorial":
		if m != null and m.body != null:
			m.body.nod()      # (nobody calls out in there)
		return
	_say(_hi, who, CrewChats.NOD.pick_random() if talking else hello(who), [])
	if m != null and m.moves != null and m.moves.raised():
		pass      # (his head follows you as it is)
	elif m != null and m.doing == CrewWalk.STAY and not talking:
		m.look = you
		crew.turn_to(m, Vector3.INF, randf_range(2.6, 4.5))
		_eats_on(who)
	elif who == "hunker" and not talking:
		_look_over(who, you + Vector3(0, room._walk.tall, 0))
		get_tree().create_timer(3.5).timeout.connect(func():
			if chat.is_empty() and not _yours:
				_look_over(who, Vector3.INF))


## He says something to you, if he can: a word over your dinner (PlayerMeal).
func remark(id: String, text: String) -> bool:
	if silent or not crew.on or body(id) == null or not _here(id) or speaking(id):
		return false
	_greeted[id] = _clock
	_greet_wait = GREET_GAP
	_say(_hi, id, text.trim_suffix("|joke"), [])
	if text.ends_with("|joke"):
		_joke(id, _hi, [])
	_eats_on(id)
	return true


## You're in his way, or you've got out of it (CrewAsk). False if he can't say
## it now: he's in a chat, or somebody else is talking to you.
func ask_you(id: String, text: String) -> bool:
	if silent or at_cards or not crew.on or body(id) == null or not _here_even_hurt(id) or not _hi.over or speaking(id) or not _hears(body(id)):
		return false
	_greeted[id] = _clock
	_greet_wait = GREET_GAP
	_say(_hi, id, text, [])
	return true


## He tells you something, whoever else was about to say a word (BrigTour): his
## box, to see how far he is.
func tell(id: String, text: String) -> OverheadBox:
	_hi.hush()
	_greeted[id] = _clock
	_greet_wait = maxf(_greet_wait, 12.0)
	if chat.is_empty():
		_wait = maxf(_wait, 12.0)
	_say(_hi, id, text, [])
	return _hi


## A man at the table goes back to his stew when he's said it.
func _eats_on(id: String) -> void:
	get_tree().create_timer(randf_range(4.0, 6.0)).timeout.connect(func():
		var m: CrewWalk.Man = crew.men.get(id)
		if m != null and not (id in speakers(chat) if not chat.is_empty() else false):
			crew.sit_quiet(m))


## You've walked in on him dancing.
func caught(id: String) -> void:
	if _clock - float(_caught.get(id, -1000.0)) < 30.0 or body(id) == null:
		return
	_caught[id] = _clock
	_greeted[id] = _clock
	_greet_wait = GREET_GAP
	_hi.hush()
	_say(_hi, id, CrewChats.CAUGHT.pick_random(), [])


func _here_even_hurt(id: String) -> bool:
	return not Cast.gone(id) and not Cast.away(id)


## His hello today: by how he is, then by how well he knows you.
func hello(id: String) -> String:
	if Aboard.is_man(id) and crew.abed(id) == null and not MenLines.own(id).is_empty():
		return MenLines.hello(id)      # (he has a word of his own for every day)
	if Game.cast_wounded(id):
		return (CrewChats.GREET_HURT if crew.abed(id) == null else CrewChats.GREET_BED).pick_random()
	if Game.mourning() != "":
		return CrewChats.GREET_SAD.pick_random()
	var m: CrewWalk.Man = crew.men.get(id)
	if m != null and m.job != null and CrewChats.AT_WORK.has(m.job.kind) and randf() < 0.8:
		return CrewChats.AT_WORK[m.job.kind].pick_random()
	if Aboard.is_man(id):
		return MenLines.hello(id)
	var by: Array = CrewChats.GREET[id]
	var r := Game.rel(id)
	var lines: Array = SoFar.open(by[0 if r < 15 else (1 if r < 50 else 2)])      # (nothing to a man who isn't there)
	return (lines if not lines.is_empty() else by[0]).pick_random()


## Is there a box over his head (so his tag keeps out of its way)?
func speaking(id: String) -> bool:
	var rig: Node3D = body(id)
	return rig != null and ((_box.visible and _box.rig == rig) or (_hi.visible and _hi.rig == rig))


## Where their words are on the screen: the room's tags keep off them.
func on_screen(cam: Camera3D) -> Array[Rect2]:
	var out: Array[Rect2] = []
	for b: OverheadBox in [_box, _hi]:
		var r := b.on_screen(cam)
		if r.has_area():
			out.append(r)
	return out


# ---------------------------------------------------------------- you walk in on one

## The talk that opens if you press E on `id` now: {} unless he's in the
## middle of a chat. {title, nodes} as DialoguePanel plays them.
func cut_in(id: String) -> Dictionary:
	if chat.is_empty() or not id in speakers(chat) or not chat.has("cut") or line_i == 0:
		return {}
	if Game.has_new_talk(id):
		return {}   # (what he has to tell you comes first)
	var c := chat
	var seen: Dictionary = Game.story.get("cut_in", {})
	_cut = {"chat": c, "from": line_i}
	_box.hush()
	_hi.hush()
	_laughs.clear()
	mark_heard(c.id)
	chat = {}
	var asks := [["\"Something else...\"", "!talk>", 0]]
	if seen.has(c.id):
		return {"id": "chat", "title": "Overheard", "nodes": {"start": {"say": [c.again], "opts": [["\"Carry on.\"", "", 0]] + asks}}}
	if not Game.story.has("cut_in"):
		Game.story.cut_in = {}
	Game.story.cut_in[c.id] = true
	var nodes := {"start": {"say": c.cut, "opts": []}}
	var i := 0
	for y in c.you:
		nodes.start.opts.append([y[0], "you%d" % i, y[2]])
		nodes["you%d" % i] = {"say": y[1], "opts": [["\"Carry on.\"", "", 0]] + asks}
		i += 1
	nodes.start.opts.append(asks[0])
	return {"id": "chat", "title": "Overheard", "nodes": nodes}


## You've left them to it: "Anyway...", and the rest of what they were saying.
func _pick_up() -> void:
	var c: Dictionary = _cut.chat
	var from := int(_cut.from)
	_cut = {}
	var here := speakers(c).all(func(id): return body(id) != null and _able(id, c))
	if not here or from >= c.say.size():
		chat = c
		_heard = 0
		_end()
		return
	start(c, from)
	var next := String(c.say[from]).get_slice("|", 0)
	_gap = 0.6
	_say(_box, next, CrewChats.ANYWAY.pick_random(), speakers(c))
