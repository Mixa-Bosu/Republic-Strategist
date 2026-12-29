class_name ColdAlarms
extends ColdFight
## The yard behind Cold Store Nine, before anybody goes in: two of your men,
## Commander Bulwark and a trooper of his switch off the three alarm posts and
## try the loading door. You are on the bank with binoculars, so every droid
## shows, and you hear them over their helmets (ColdHelmets).
##
## What is only for here:
##   An alarm is switched off at its post, one action. The third one is dark
##   before anybody gets there. With all three off the door wins it.
##   A droid looks one way (sight_cones shows where). It notices whoever is in
##   front of it when the droids' turn comes, up to SEES tiles, but not somebody
##   behind low cover further off than CLOSE. From behind it can be switched
##   off by hand, and nobody hears that.
##   A droid that has noticed somebody runs for the nearest alarm that is still
##   on, one droid at a time. There it needs one more turn: then the alarm is
##   raised and it is lost. Once more from the last post that went off (mark()).
##   Commander Bulwark down: lost as well, and from the beginning.
##   Whoever hears a blaster comes to have a look and then goes back.
##   The patrol never notices anybody. Once the first post is off, or as soon as
##   it has them in front of it, it walks up to them, turns round and goes in by
##   the loading door. Nothing on the screen says why.

## [who says it: "bulwark" or "trooper", the words]
const LINES := {
	"over": ["bulwark", "We're over. Everybody still got both feet? Good."],
	"one": ["trooper", "One's off, sir."],
	"home": ["bulwark", "He looked right at us. Then he went home. Did you see that?"],
	"two": ["bulwark", "Two. I could get used to walking."],
	"dead": ["trooper", "Sir? This one's off already."],
	"on": ["bulwark", "Well, don't put it back ON."],
	"door": ["bulwark", "It isn't locked. I pushed it. It's just a door."],
	"seen": ["bulwark", "That's it, he's seen us. Stop him before he gets to that post!"],
}
const SEES := 7.0              # tiles
const HALF := 1.0              # radians, to each side of where it looks
const CLOSE := 2.5             # tiles: from here on low cover hides nobody
const LOUD := 9.0              # tiles: so far off it hears a blaster
const LOOKS := 2               # turns it is away from its post for that
const STROLL := 4              # tiles the patrol goes in a turn
const BULWARK_HP := 4          # he takes more than the others

var bulwark := {}
var trooper := {}
var off: Array = []            # the posts that are off, in that order
var posted: Array = []         # the droids at posts (units), as ColdMaps.GUARDS has them
var patrol := {}
var runner := {}               # who is on his way to a post now
var raised := -1               # the post somebody got to
var opened := {}               # who tried the door
var _mark := {}                # how it stood when the last post went off
var _told := {}
var _tiles := {}               # uid -> [cell, face, tiles]: what it sees


func heads() -> int:
	return 4


func _set_up() -> void:
	var start: Array = b.deck.deploy
	_mark = args.get("mark", {})
	for k in _mark.get("told", []):
		_told[k] = true
	off = (_mark.get("off", []) as Array).map(func(i): return int(i))
	var who: Array = (args.get("men", []) as Array).slice(0, 2).filter(func(t): return not _was_down(t))
	for i in who.size():
		_mine(who[i], start[i])
	bulwark = _friend(Cold.bulwark(), start[2])
	if not _was_down(Cold.trooper()):
		trooper = _friend(Cold.trooper(), start[3])
	for u in men + [trooper]:
		if not u.is_empty():
			if (_mark.get("fell", []) as Array).any(func(f): return int(f) == int(u.t.uid)):
				u.fell = true
			u.kills = int((_mark.get("kills", {}) as Dictionary).get(str(int(u.t.uid)), 0))
	var gone: Array = (_mark.get("gone", []) as Array).map(func(i): return int(i))
	for i in mini(int(step.guards), ColdMaps.GUARDS.size()):
		if gone.has(i):
			continue
		var g: Dictionary = ColdMaps.GUARDS[i]
		var u := _stands(_guard_kind(i), g.cell, Vector2(g.looks).angle())
		u.post = 20 + i
		u.nr = i
		posted.append(u)
	if not gone.has(-1):
		patrol = _stands("B1", ColdMaps.BEAT[0], Vector2(0, -1).angle())
		patrol.post = 19
		patrol.nr = -1
		patrol.leg = 1
		patrol.strolls = true
	if not _mark.is_empty():
		_gather(ColdMaps.ALARMS[int(_mark.at)])


## (Everybody shows: you have the whole yard in front of you.)
func _stands(kind_: String, c: Vector2i, face: float) -> Dictionary:
	var u := _droid(kind_, c)
	u.merge({"awake": false, "idle": true, "away": true, "face": face, "home": [c, face], "shown": 9999}, true)
	return u


func _guard_kind(i: int) -> String:
	match i:
		2:
			return "OOM"
		5, 6:
			return "B2"
	return "B1"


## Bulwark and his man: soldiers of theirs, so nothing is booked on them.
func _friend(t: Dictionary, c: Vector2i) -> Dictionary:
	var u := _mine(t, c)
	men.erase(u)
	if String(t.get("id", "")) == "bulwark":
		u.max_hp = int(u.max_hp) + BULWARK_HP
		u.hp = maxi(3, int(u.hp) + BULWARK_HP)
	return u


func _was_down(t: Dictionary) -> bool:
	return (_mark.get("down", {}) as Dictionary).has(str(int(t.uid)))


## On from a post that is off: they are round it, out of everybody's sight as
## far as there is room.
func _gather(at: Vector2i) -> void:
	var field: Dictionary = b._walk_field(_at_hand(at))
	var free: Array = field.keys().filter(func(c): return b.unit_at(c).is_empty() or b.unit_at(c).side == REP)
	var rank := func(c: Vector2i) -> int: return int(field[c]) + (40 if _in_view(c) else 0)
	free.sort_custom(func(p, q): return rank.call(p) < rank.call(q))
	var all: Array = _ours()
	for i in all.size():
		all[i].cell = free[i]


func _ours() -> Array:
	return (men + [bulwark, trooper]).filter(func(u): return not u.is_empty() and int(u.hp) > 0)


static func _is(u: Dictionary, o: Dictionary) -> bool:
	return not u.is_empty() and is_same(u, o)


# ================================================================ what they see

func looks_away(u: Dictionary) -> bool:
	return u.has("face") and not u.get("awake", false)


func catches(d: Dictionary, at: Vector2i) -> bool:
	var v := Vector2(at - d.cell)
	var far := v.length()
	if far > SEES + 0.01 or far < 0.5 or absf(angle_difference(float(d.face), v.angle())) > HALF + 0.02:
		return false
	return (far <= CLOSE or b.cover(at, d.cell) == 0) and b.line_of_sight(at, d.cell)


## Whom of yours it has in front of it, the nearest first.
func _seen_by(d: Dictionary) -> Array:
	var got := _ours().filter(func(m): return catches(d, m.cell))
	got.sort_custom(func(p, q): return Vector2(p.cell).distance_to(Vector2(d.cell)) < Vector2(q.cell).distance_to(Vector2(d.cell)))
	return got


func _unaware() -> Array:
	return b.alive(CIS).filter(looks_away)


func _in_view(c: Vector2i) -> bool:
	return _unaware().any(func(d): return catches(d, c))


func sight_cones() -> Array:
	var got := []
	for d in _unaware():
		var had: Array = _tiles.get(d.t.uid, [])
		if had.is_empty() or had[0] != d.cell or not is_equal_approx(float(had[1]), float(d.face)):
			var tiles := []
			var r := ceili(SEES)
			for x in range(d.cell.x - r, d.cell.x + r + 1):
				for y in range(d.cell.y - r, d.cell.y + r + 1):
					var c := Vector2i(x, y)
					if b.in_bounds(c) and int(b.grid[x][y]) == ColdMaps.FLOOR and catches(d, c):
						tiles.append(c)
			had = [d.cell, float(d.face), tiles]
			_tiles[d.t.uid] = had
		got.append({"uid": "sees%d" % int(d.t.uid), "cell": d.cell, "dir": float(d.face), "half": HALF, "range": SEES + 0.4, "ours": false, "preview": false, "sees": true, "tiles": had[2]})
	return got


## A blaster, or something louder: whoever is near enough goes and looks.
func noise(c: Vector2i) -> bool:
	for d in posted:
		if int(d.hp) > 0 and looks_away(d) and Vector2(d.cell).distance_to(Vector2(c)) <= LOUD:
			d.look = {"at": c, "left": LOOKS}
	return true


# ================================================================ the droids' turn

func droid_turn(u: Dictionary) -> float:
	if _is(patrol, u) and looks_away(u):
		return await _strolls(u)
	if _is(runner, u):
		return await _runs(u, 2)
	if looks_away(u):
		if _seen_by(u).is_empty():
			if not u.has("look"):
				return 0.0
			var t := _goes_looking(u)
			if _seen_by(u).is_empty():
				return t
			await b.pause(t)
		_notices(u)
	if not u.get("counted", false):
		u.counted = true
		if runner.is_empty() and _nearest_on(u) >= 0:
			runner = u
			_says("seen", 0.5)
			return await _runs(u, 1)
	return -1.0


func _notices(u: Dictionary) -> void:
	b._wake_post(u)
	if _shown():
		b.view.call_out(u, "Spotted us")
		Sfx.play("contact")


## The nearest post that is still on, from where it stands (-1: none).
func _nearest_on(u: Dictionary) -> int:
	var best := -1
	var top := 999
	for i in ColdMaps.ALARMS.size():
		if off.has(i) or i == ColdMaps.DARK:
			continue
		var n := int(b._walk_field(_at_hand(ColdMaps.ALARMS[i])).get(u.cell, 999))
		if n < top:
			top = n
			best = i
	return best


## The tiles somebody works a post from.
func _at_hand(c: Vector2i) -> Array:
	return [c + Vector2i(0, 1), c + Vector2i(1, 0), c + Vector2i(-1, 0), c + Vector2i(0, -1)].filter(func(n): return b.in_bounds(n) and int(b.grid[n.x][n.y]) == ColdMaps.FLOOR)


## As far as `acts` actions carry it towards the post, or its hand on it.
func _runs(u: Dictionary, acts: int) -> float:
	var i := _nearest_on(u)
	if i < 0:
		runner = {}
		return -1.0
	var at: Vector2i = ColdMaps.ALARMS[i]
	if u.get("there", -1) == i and b._cheb(u.cell, at) <= 1:
		raised = i
		u.ap = 0
		b._log_msg("[color=#ff6060]Alarm raised[/color]")
		if not _shown():
			return 0.0
		b.view.face_cell(u, at)
		return maxf(1.2, b.view.cold.alarm(i))
	var field: Dictionary = b._walk_field(_at_hand(at))
	var steps: Dictionary = b.reachable(u, int(u.move) * acts)
	var best: Vector2i = u.cell
	for c in steps:
		if int(field.get(c, 999)) < int(field.get(best, 999)):
			best = c
	var t := 0.0
	if best != u.cell:
		t = b.move_unit(u, best)
	u.ap = 0
	if int(u.hp) > 0 and int(field.get(u.cell, 999)) == 0:
		u.there = i
		b._log_msg("[color=#ff8a6a]Droid at alarm %d[/color]" % (i + 1))
		if _shown():
			var fight: int = b._fight
			b.view.after(t, func():
				if not b._left(fight) and int(u.hp) > 0:
					b.view.face_cell(u, at)
					b.view.call_out(u, "At the alarm"))
	return t


## It has heard something: there, a look round, and back again.
func _goes_looking(u: Dictionary) -> float:
	var look: Dictionary = u.look
	var back: bool = int(look.left) <= 0
	var to: Vector2i = u.home[0] if back else look.at
	look.left = int(look.left) - 1
	var field: Dictionary = b._walk_field([to])
	var steps: Dictionary = b.reachable(u, int(u.move))
	var best: Vector2i = u.cell
	for c in steps:
		var n := int(field.get(c, 999))
		if n < int(field.get(best, 999)) and (back or n >= 2):
			best = c
	var t := 0.0
	var from: Vector2i = u.cell
	if best != u.cell:
		t = b.move_unit(u, best)
	u.ap = 0
	if back and u.cell == u.home[0]:
		u.face = float(u.home[1])
		u.erase("look")
	else:
		var way := Vector2(to - u.cell) if u.cell != to else Vector2(u.cell - from)
		u.face = way.angle() if way != Vector2.ZERO else float(u.face)
	_turns(u, t)
	return t


## Its body goes the way its eyes do, `t` seconds from now.
func _turns(u: Dictionary, t := 0.0) -> void:
	if not _shown():
		return
	var to: Vector2i = u.cell + Vector2i((Vector2.from_angle(float(u.face)) * 3.0).round())
	b.view.after(t, func():
		if int(u.hp) > 0 and b.view._units.has(u.t.uid):
			b.view.face_cell(u, to))


# ================================================================ the patrol

func _strolls(u: Dictionary) -> float:
	if u.get("going", false):
		return await _leaves(u)
	if not off.is_empty() or not _seen_by(u).is_empty():
		return await _walks_up(u)
	# (Round and round, a few steps every turn.)
	var to: Vector2i = ColdMaps.BEAT[int(u.leg)]
	if u.cell == to:
		u.leg = (int(u.leg) + 1) % ColdMaps.BEAT.size()
		to = ColdMaps.BEAT[int(u.leg)]
	return _steps(u, to, STROLL)


## So many tiles nearer to there. It looks where it goes.
func _steps(u: Dictionary, to: Vector2i, n: int) -> float:
	u.ap = 2
	var path: Array = b.path_to(u, to, 60) if b.walkable(to) else []
	var field: Dictionary = b._walk_field([to])
	var best: Vector2i = u.cell
	var steps: Dictionary = b.reachable(u, n)
	for c in steps:
		if int(field.get(c, 999)) < int(field.get(best, 999)):
			best = c
	if not path.is_empty() and path.size() <= n:
		best = path[-1]
	if best == u.cell:
		u.ap = 0
		return 0.0
	path = b.path_to(u, best)
	var last: Vector2i = path[-2] if path.size() > 1 else u.cell
	var t: float = b.move_unit(u, best)
	u.ap = 0
	if u.cell != last:
		u.face = Vector2(u.cell - last).angle()
	_turns(u, t)
	return t


## Up to them, a good long look, and round it turns.
func _walks_up(u: Dictionary) -> float:
	u.going = true
	var near := _ours()
	var field: Dictionary = b._walk_field(near.map(func(m): return m.cell))
	var steps: Dictionary = b.reachable(u, 12)
	steps[u.cell] = 0
	var best: Vector2i = u.cell
	var top := INF
	for c in steps:
		var seen := near.any(func(m): return b.line_of_sight(c, m.cell))
		var s: float = absf(float(field.get(c, 99)) - 4.0) * 3.0 + float(steps[c]) * 0.2 + (0.0 if seen else 30.0)
		if s < top:
			top = s
			best = c
	u.erase("strolls")            # (with something on its mind it walks faster)
	var t := _steps(u, best, 12)
	if int(u.hp) <= 0 or not looks_away(u):
		return t
	var him: Dictionary = near.reduce(func(p, q): return p if Vector2(p.cell).distance_to(Vector2(u.cell)) <= Vector2(q.cell).distance_to(Vector2(u.cell)) else q)
	u.face = Vector2(him.cell - u.cell).angle()
	_turns(u, t)
	await b.pause(t + 1.7)
	if int(u.hp) <= 0:
		return 0.0
	u.face = Vector2(ColdMaps.SILL - u.cell).angle()
	_turns(u)
	await b.pause(0.5)
	u.strolls = true
	_says("home", 0.9)
	return _steps(u, ColdMaps.SILL, STROLL)


## Home, and the door shuts behind it.
func _leaves(u: Dictionary) -> float:
	var t := 0.0
	if u.cell != ColdMaps.SILL:
		t = _steps(u, ColdMaps.SILL, STROLL * 2)
	if int(u.hp) <= 0 or u.cell != ColdMaps.SILL:
		return t
	b.units.erase(u)
	patrol = {}
	if _shown():
		t += b.view.cold.goes_in(u, t)
	return t


# ================================================================ over the helmets

func _says(key: String, delay := 0.0) -> void:
	if _told.has(key):
		return
	_told[key] = true
	if not _shown():
		return
	var who: String = LINES[key][0]
	var by := bulwark
	if who == "trooper":
		# (If he is down, whoever did it says it.)
		by = trooper if not trooper.is_empty() and int(trooper.hp) > 0 else (_last if not _last.is_empty() else bulwark)
	b.hud.helmets.say(key, by.t, String(LINES[key][1]), delay)


## The picture is up: they are over the wall (ColdYardView).
func first_words() -> void:
	_says("over", 1.2)


# ================================================================ what they do there

var _last := {}                # who was at the last post

func options(u: Dictionary) -> Array:
	var got := []
	for i in ColdMaps.ALARMS.size():
		var c: Vector2i = ColdMaps.ALARMS[i]
		if not off.has(i) and b._cheb(u.cell, c) <= 1 and b.in_reach(u.cell, c):
			got.append({"kind": "mission", "do": "alarm", "i": i, "act": "off", "label": "Switch off alarm %d" % (i + 1), "cost": 1, "ok": true, "cell": c, "desc": "Alarms off: %d/%d" % [off.size(), ColdMaps.ALARMS.size()]})
	if u.cell == ColdMaps.SILL or b._cheb(u.cell, ColdMaps.SILL) <= 1 and u.cell.y == ColdMaps.SILL.y:
		var left := ColdMaps.ALARMS.size() - off.size()
		var o := {"kind": "mission", "do": "door", "i": 0, "act": "off", "label": "Try the loading door", "cost": 1, "ok": left == 0, "cell": ColdMaps.SILL + Vector2i(0, -1), "desc": "Alarms on: %d" % left}
		if left > 0:
			o.why = "Alarms on: %d" % left
		got.append(o)
	for d in _unaware():
		if b._cheb(u.cell, d.cell) <= 1 and b.in_reach(u.cell, d.cell) and not catches(d, u.cell):
			got.append({"kind": "mission", "do": "droid", "i": int(d.t.uid), "act": "off", "label": "Switch off %s" % d.t.name, "cost": 1, "ok": true, "cell": d.cell, "desc": "From behind. Noise: none"})
	return got


func use(u: Dictionary, opt: Dictionary) -> float:
	_last = u
	match String(opt.do):
		"alarm":
			return _off(u, int(opt.i))
		"door":
			opened = u
			b._log_msg("[color=#7dff9a]Loading door: open[/color]")
			_says("door", 0.5)
			return b.view.cold.goes_open() if _shown() else 0.0
	for d in _unaware():
		if int(d.t.uid) == int(opt.i):
			d.hp = 0
			u.kills = int(u.get("kills", 0)) + 1
			b._log_msg("[color=#7dff9a]%s switched off %s[/color]" % [u.t.name, d.t.name])
			if _shown():
				b.view.die(d)
				return 0.7
	return 0.0


func _off(_u: Dictionary, i: int) -> float:
	off.append(i)
	var live := off.filter(func(k): return k != ColdMaps.DARK).size()
	b._log_msg("[color=#7dff9a]Alarm %d off[/color]" % (i + 1))
	if int(runner.get("there", -1)) == i:
		runner.erase("there")
	if i == ColdMaps.DARK:
		_says("dead", 0.5)
		_says("on", 1.2)
	else:
		_says("one" if live == 1 else "two", 0.5)
	mark(i)
	return b.view.cold.post_off(i) if _shown() else 0.0


## Where it goes on from, if the alarm is raised after this.
func mark(at: int) -> Dictionary:
	var gone: Array = (_mark.get("gone", []) as Array).duplicate()
	for d in posted:
		if int(d.hp) <= 0 and not gone.has(int(d.nr)):
			gone.append(int(d.nr))
	if (patrol.is_empty() or int(patrol.hp) <= 0 or patrol.get("going", false)) and not gone.has(-1):
		gone.append(-1)
	var m := {"at": at, "off": off.duplicate(), "gone": gone, "hurt": {}, "down": (_mark.get("down", {}) as Dictionary).duplicate(), "fell": (_mark.get("fell", []) as Array).duplicate(), "kills": (_mark.get("kills", {}) as Dictionary).duplicate(), "told": _told.keys()}
	for u in men + [bulwark, trooper]:
		if u.is_empty():
			continue
		var id := int(u.t.uid)
		m.hurt[str(id)] = maxi(0, int(u.max_hp) - maxi(0, int(u.hp)))
		m.kills[str(id)] = int(u.get("kills", 0))
		var how := Downed.fate(u)
		if how in ["wounded", "dead"]:
			m.down[str(id)] = how
		elif how == "up" and not m.fell.has(id):
			m.fell.append(id)
	_mark = m
	return m


# ================================================================ how it stands

func result() -> String:
	if raised >= 0 or int(bulwark.hp) <= 0:
		return CIS
	return REP if not opened.is_empty() else ""


func why() -> String:
	return "Alarm raised" if raised >= 0 else "Commander Bulwark down"


func fallen() -> Dictionary:
	return bulwark if int(bulwark.hp) <= 0 else {}


func _and_out() -> void:
	out.off = off.duplicate()
	# (Bulwark down: nothing of it counts, they start on the bank again.)
	out.mark = _mark if raised >= 0 else {}
	if not trooper.is_empty() and int(trooper.hp) <= 0:
		out.fates[int(trooper.t.uid)] = Downed.fate(trooper)
	for id in _mark.get("down", {}):
		out.fates[int(id)] = String(_mark.down[id])
		if (args.get("men", []) as Array).any(func(t): return int(t.uid) == int(id)):
			out.down.append(int(id))
			out.kills[int(id)] = int((_mark.kills as Dictionary).get(str(id), 0))


func _last_look(won: bool) -> float:
	if not won:
		return super(won)
	_caption(last_word(REP), true)
	b.view.cold.glide(b.view.cell_pos(ColdMaps.SILL) + Vector3(0, 0.6, 0), 40.0, 11.0, 2.0)
	_goes_dark(3.9, 0.7)
	return 4.7


func goal_state() -> Dictionary:
	var all := ColdMaps.ALARMS.size()
	var s := {"title": String(info.title), "lines": [Mission._line("Disable alarms", off.size(), all)], "stats": ["Must live: Commander Bulwark"], "rounds_left": -1, "warn": ""}
	if off.size() >= all:
		s.lines.append(Mission._goal("Try the loading door", not opened.is_empty()))
	var n: int = b.fighters(CIS).filter(func(d): return d.get("awake", false)).size()
	if n > 0:
		s.stats.append("Droids alerted: %d" % n)
	if not runner.is_empty() and int(runner.hp) > 0:
		var i := _nearest_on(runner)
		if i >= 0:
			s.warn = "Droid at alarm %d: raised next turn" % (i + 1) if int(runner.get("there", -1)) == i else "Droid running to alarm %d" % (i + 1)
	return s


func marks() -> Array:
	var got := []
	var to := _nearest_on(runner) if not runner.is_empty() and int(runner.hp) > 0 else -1
	for i in ColdMaps.ALARMS.size():
		if not off.has(i):
			got.append({"kind": "spot", "cell": ColdMaps.ALARMS[i], "col": "red" if i == to else "gold", "text": "Alarm %d" % (i + 1), "up": 0.4})
	if off.size() >= ColdMaps.ALARMS.size() and opened.is_empty():
		got.append({"kind": "spot", "cell": ColdMaps.SILL, "col": "gold", "text": "Loading door", "up": 0.4})
	return got


# ================================================================ playing it without you

## (In twos: each pair has a post of its own as long as there are two.)
func pull(u: Dictionary) -> Array:
	if u.side != REP:
		return []
	var on_ := range(ColdMaps.ALARMS.size()).filter(func(i): return not off.has(i))
	if on_.is_empty():
		return [ColdMaps.SILL]
	return _at_hand(ColdMaps.ALARMS[on_[0]])


## Steps to there, and what is in front of a droid counts for a lot of them.
func _quiet_field(to: Array) -> Dictionary:
	var bad := {}
	for e in sight_cones():
		for c in e.tiles:
			bad[c] = true
	var dist := {}
	var open := to.duplicate()
	for c in to:
		dist[c] = 0
	while not open.is_empty():
		var next_ := []
		for c: Vector2i in open:
			for d in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
				var n: Vector2i = c + d
				if not b.in_bounds(n) or int(b.grid[n.x][n.y]) != ColdMaps.FLOOR:
					continue
				var k: int = int(dist[c]) + (9 if bad.has(n) else 1)
				if k < int(dist.get(n, 9999)):
					dist[n] = k
					next_.append(n)
		open = next_
	return dist


func act(u: Dictionary) -> float:
	if u.side != REP or u.get("thing", false):
		return -1.0
	var can: Array = options(u).filter(func(o): return o.ok and int(o.cost) <= int(u.ap))
	if not can.is_empty():
		await b.pause(b.interact(u, can[0]))
		return -1.0 if int(u.ap) > 0 and result() == "" and _hot(u) else 0.0
	if _hot(u):
		return -1.0
	var bad := {}
	for e in sight_cones():
		for c in e.tiles:
			bad[c] = true
	var steps: Dictionary = b.reachable(u)
	# Somebody's back within reach of him?
	var to: Array = []
	for d in _unaware():
		if _is(patrol, d):
			continue
		for x in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var c: Vector2i = d.cell + x
			if int(steps.get(c, 99)) <= int(u.move) and not bad.has(c):
				to.append(c)
	var field := _quiet_field(to if not to.is_empty() else pull(u))
	var best: Vector2i = u.cell
	for c in steps:
		if not bad.has(c) and int(field.get(c, 9999)) < int(field.get(best, 9999)) + (999 if bad.has(best) else 0):
			best = c
	if best == u.cell:
		u.ap = 0
		return 0.0
	await b.pause(b.move_unit(u, best))
	if int(u.ap) <= 0 or int(u.hp) <= 0 or result() != "":
		return 0.0
	for o in options(u):
		if o.ok and int(o.cost) <= int(u.ap):
			await b.pause(b.interact(u, o))
			return 0.0
	if _hot(u):
		return -1.0
	u.ap = 0
	return 0.0


func _hot(u: Dictionary) -> bool:
	return b.fighters(CIS).any(func(f): return f.get("awake", false) and int(b.shot_info(u, f).get("hit", 0)) > 0 and b.shot_info(u, f).ok)


## The one who runs, before anybody else, and nobody who hasn't noticed them.
func prize(u: Dictionary, f: Dictionary) -> int:
	if u.side != REP:
		return -15 if _is(bulwark, f) else 0
	if looks_away(f):
		return -200
	return 60 if _is(runner, f) else 0
