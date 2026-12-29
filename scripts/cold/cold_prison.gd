class_name ColdPrison
extends ColdFight
## Cold Store Nine from the inside (scene 25): you and your men, from the
## loading hall to the three cell blocks round the foot of the stairs.
##
## What is only for here:
##   A cell block is opened at its lock panel, one action. The third one wins it.
##   It is lost when you are down, or everybody.
##   Bulwark's guns, every round. The droids at half of the posts look towards
##   the front gate until they see or hear somebody, or are shot at.
##   General Renn is on the loudspeakers. He is always right, and when one of
##   yours is about to use a bulkhead he shuts it in front of him: three of
##   them at most, one a round, and never one that leaves anybody without
##   another way round. Each of his lines comes once, and never two in a round.
##   Nothing on the screen says how he knows.

const LINES := {
	"door1": "Not that one, General.",
	"door2": "I'd have picked that one too.",
	"door3": "That one sticks.",
	"stairs": "Left at the stairs. That's it.",
	"cell1": "Oh. That was quick.",
	"cell2": "There were eleven droids in that corridor, General. I counted them. ...I have counted them again.",
	"down": "That's one of yours on the floor.",
	"watch": "You're waiting for him to come round the corner. He won't.",
	"quiet": "That was Commander Bulwark. He's missing the gate on purpose.",
}
## The first of them to find his voice when his bars go up. (Those of the last
## block have theirs in story/cold/cells.txt.)
const FREED := ["Is that the General? That's the General! Everybody look as if we were about to get out by ourselves.",
	"Where did all the droids go? There were loads of them this morning."]
const CAMERAS := "There aren't any cameras in here, sir. I've been looking."
const DOORS := 3               # he shuts at most
const DETOUR := 8             # steps the way round may be longer
const MIDDLE := Vector2i(13, 11)  # the bulkhead between the corridor and the stairs
const HEARS := 2               # steps: a droid that looks the wrong way hears you from there
const BOOMS := [2, 3]          # heavy ones at the start of a round
const HIM := "Renn"

var you := {}
var opened: Array = []         # the blocks that are open, in that order
var _by := {}                  # who opened the last of them
var shut: Array = []           # the doors he has shut
var _told := {}                # his lines that have been said
var _wait: Array = []          # ... and those that wait for the next round
var _line_round := 0           # the last round he said something in
var _shut_round := 0           # ... and the last one he shut a door in
var _door := -1                # the one he is about to shut
var _was := {}                 # uid -> the tile he was on when we last looked
var _heading := {}             # uid -> which way he was going then
var _blood := 0                # everybody's health when the round began


func heads() -> int:
	return clampi((args.get("men", []) as Array).size() + 1, 3, 8)


func _set_up() -> void:
	var start: Array = b.deck.deploy
	var who: Array = (args.get("men", []) as Array).duplicate()
	spare = who.slice(b.MAX_DEPLOY - 1)
	who = who.slice(0, b.MAX_DEPLOY - 1)
	var on_: Array = ColdRise.tiles(start, who.size())
	for i in who.size():
		_mine(who[i], on_[i])
	# You: a pistol, and an order you can give twice. (hero: no record is kept
	# of you.)
	you = b._make_unit({"name": "General", "rank": "commander", "role": "", "cls": "infantry", "uid": -9001, "hero": true, "perks": [],
		"look": LiveLooks.full(LiveLooks.you()) + "|gun=dc17", "style": "careful"}, -3, REP, start[who.size()])
	you.merge({"weapon": "pistol", "range": 7, "abils": ["order_dig"], "left": {"order_dig": 2}, "util": "order_dig"}, true)
	you.max_hp = int(you.max_hp) + int(step.tough[what])
	you.hp = you.max_hp
	b.units.append(you)
	_garrison(["B1", "B1", "B1", "B2", "B1", "OOM"], droid_count(heads()))
	_blood = _all_blood()
	for u in men + [you]:
		_was[u.t.uid] = u.cell


## A B2 at the stairs and a commando by the third block, if there are enough
## of yours to deal with them.
func _kind_for(kinds: Array, post: Dictionary, turn: int, i: int) -> String:
	var n := heads()
	match String(post.room):
		"stairs":
			return "B2" if turn == 0 else "B1"
		"block 3":
			return "BX" if turn == 0 and n >= 5 else ("B2" if turn == 1 and n >= 7 else "B1")
		"block 2":
			return "OOM" if turn == 0 else "B1"
		"block 1":
			return "B2" if turn == 1 and n >= 6 else "B1"
	return "B1" if i >= 0 else String(kinds[0])


func _all_blood() -> int:
	var n := 0
	for u in b.units:
		n += maxi(0, int(u.hp))
	return n


# ================================================================ the rounds

func new_round() -> float:
	var t := 0.0
	# (Nothing has happened yet, or nothing did in the last round.)
	var quiet: bool = _all_blood() == _blood and b.fighters(CIS).all(func(d): return not d.get("awake", false))
	_blood = _all_blood()
	if _shown():
		t = b.view.cold.guns(int(BOOMS[0]) + randi() % (int(BOOMS[1]) - int(BOOMS[0]) + 1))
	if not spare.is_empty():
		t = maxf(t, _join())
	# What he has to say this round, if he hasn't been asked to wait with
	# something that is still so.
	for key in _wait.duplicate():
		if not _still(key):
			_wait.erase(key)
		elif _told.has("door1") or not String(key).begins_with("cell"):
			_wait.erase(key)
			if _renn(key, 0.4):
				return t
	if quiet and _renn("quiet", t + 0.2):
		return t
	# (The stairs and the first door come before this one: that is where they
	# find out how much he knows.)
	if _told.has("stairs") and _told.has("door1") and b.alive(REP).any(func(u): return not (u.ow as Dictionary).is_empty()):
		_renn("watch", 0.6)
	return t


func _still(key: String) -> bool:
	match key:
		"cell1":
			return opened.size() == 1
		"cell2":
			return opened.size() == 2
		"down":
			return men.any(func(m): return int(m.hp) <= 0)
	return true


## Whoever didn't fit runs in from the loading hall as soon as there's room.
func _join() -> float:
	var t := 0.0
	while not spare.is_empty() and b.alive(REP).size() < b.MAX_DEPLOY:
		var free: Array = b.deck.deploy.filter(func(c): return b.walkable(c))
		if free.is_empty():
			break
		var at: Vector2i = free[-1]
		var u := _mine(spare.pop_front(), at)
		_was[u.t.uid] = at
		if _shown():
			t = maxf(t, b.view.arrive(u, Vector2i(1, 11), t))
		b._log_msg("[color=#7dff9a]%s: in from the loading door[/color]" % u.t.name)
	return t


func looks_away(u: Dictionary) -> bool:
	return u.get("away", false) and not u.get("awake", false)


## In front of it, that is towards the gate, it sees as far as any of them.
## Behind its back it only hears somebody who is almost on it.
func catches(d: Dictionary, at: Vector2i) -> bool:
	var v: Vector2i = at - d.cell
	if v.x > 0 and absi(v.y) <= v.x * 2 and Vector2(v).length() <= b.WAKE_SEE and b.line_of_sight(at, d.cell):
		return true
	return b._cheb(at, d.cell) <= HEARS and int(b._walk_field([at]).get(d.cell, 99)) <= HEARS


# ================================================================ General Renn

## He says this over the loudspeakers, `delay` seconds from now. false: not
## this round.
func _renn(key: String, delay := 0.0) -> bool:
	if _told.has(key):
		return false
	if _line_round == int(b.round_no):
		if key in ["cell1", "cell2", "down", "door2", "door3"] and not _wait.has(key):
			_wait.append(key)
		return false
	_told[key] = true
	_line_round = int(b.round_no)
	if _shown():
		b.hud.loud.say(key, String(LINES[key]), delay)
	return true


## He has finished (ColdSpeaker). One of yours has something to say about it.
func heard(key: String) -> void:
	if key != "stairs" or not _shown():
		return
	var near := up()
	near.sort_custom(func(p, q): return Vector2(p.cell).distance_to(Vector2(you.cell)) < Vector2(q.cell).distance_to(Vector2(you.cell)))
	if near.is_empty():
		return
	var talk: KillTalk = b.hud.talk
	talk._told.push_front({"by": near[0], "id": KillTalk.id_of(near[0].t), "words": CAMERAS, "at": talk._clock + 0.7, "answer": false})


## The bulkheads, and which of them he may still shut.
func _bulkhead(i: int) -> bool:
	return String(b.deck.doors[i].kind) == "D" and String(b.doors[i].state) == "auto"


## May this door shut in front of this man now?
func _shuts(u: Dictionary, i: int) -> bool:
	if shut.size() >= DOORS or _shut_round == int(b.round_no) or shut.is_empty() and _line_round == int(b.round_no) or not _bulkhead(i) or not b.unit_at(b.doors[i].cell).is_empty():
		return false
	if not _told.has("stairs") and (shut.size() == DOORS - 1 or b.doors[i].cell.x <= MIDDLE.x):
		return false             # (he has something to say at the stairs first: the way there stays open)
	return _way_round(u, i)


## With this door shut, can everybody still get everywhere, and he himself
## without walking half way round the building?
func _way_round(u: Dictionary, i: int) -> bool:
	var c: Vector2i = b.doors[i].cell
	var to: Array = _fronts()
	var before := _steps_from(to, u.cell)
	b.grid[c.x][c.y] = 2
	var field: Dictionary = b._walk_field(to)
	var ok: bool = (up() + [you]).all(func(m): return int(m.hp) <= 0 or field.has(m.cell))
	var after := int(field.get(u.cell, 999))
	if ok:
		# (Every block by itself, and the stairs: nothing is cut off.)
		var all: Dictionary = b._walk_field([u.cell])
		ok = to.all(func(p): return all.has(p)) and all.has(ColdMaps.FOOT) and b.deck.deploy.all(func(p): return all.has(p) or b.grid[p.x][p.y] != 0)
	b.grid[c.x][c.y] = 0
	return ok and after <= before + DETOUR


func _steps_from(to: Array, c: Vector2i) -> int:
	return int(b._walk_field(to).get(c, 999))


## The tiles in front of the blocks that are still shut.
func _fronts() -> Array:
	var got := []
	for i in ColdMaps.BLOCKS.size():
		if not opened.has(i):
			got.append(ColdMaps.BLOCKS[i].door + ColdMaps.BLOCKS[i].out)
	return got


func stops_at(u: Dictionary, path: Array) -> int:
	_door = -1
	if u.side != REP or not b.player_turn:
		return -1
	for i in path.size():
		var d := int(b._doors.get(path[i], -1))
		if d >= 0 and _shuts(u, d):
			_door = d
			return i if i <= 1 else i - 1
	return -1


func arrived(_u: Dictionary, t: float) -> float:
	if _door < 0:
		return 0.0
	var i := _door
	_door = -1
	return _slam(i, t)


## Shut, and shut for good.
func _slam(i: int, t: float) -> float:
	var c: Vector2i = b.doors[i].cell
	if not b.unit_at(c).is_empty():
		return 0.0
	shut.append(i)
	_shut_round = int(b.round_no)
	b.doors[i].state = "locked"
	b.grid[c.x][c.y] = 2
	b._log_msg("[color=#ff8a6a]Door locked. Find another way round.[/color]")
	_renn("door%d" % shut.size(), t + 0.75)
	return b.view.cold.slam(i, t) if _shown() else 0.0


## What happens because of where somebody stands. (Asked after every step.)
func _look_about() -> void:
	if men.any(func(m): return int(m.hp) <= 0):
		_renn("down", 1.2)
	if not b.player_turn:
		return
	for u in up() + [you]:
		var from: Vector2i = _was.get(u.t.uid, u.cell)
		if from == u.cell or int(u.hp) <= 0:
			continue
		_was[u.t.uid] = u.cell
		if not _told.has("stairs"):
			_by_the_stairs(u, from)
		_heading[u.t.uid] = u.cell - from
		# He has stopped right before a bulkhead that is on his shortest way.
		for i in b.doors.size():
			var c: Vector2i = b.doors[i].cell
			if not _bulkhead(i) or absi(c.x - u.cell.x) + absi(c.y - u.cell.y) > 1:
				continue
			var field: Dictionary = b._walk_field(_fronts())
			if int(field.get(c, 999)) < int(field.get(u.cell, 999)) and _shuts(u, i):
				_slam(i, 0.0)
				b._refresh_ui()
				break


## He has come past the stairs and turned left (or left is where he has to go
## next).
func _by_the_stairs(u: Dictionary, from: Vector2i) -> void:
	var way := _path(from, u.cell)
	var k := -1
	for i in way.size():
		if ColdMaps.STAIRS.grow(2).has_point(way[i]) and (k < 0 or _off(way[i]) < _off(way[k])):
			k = i
	if k < 0:
		return
	var turn: Vector2i = way[k]
	var into: Vector2i = turn - from if turn != from else _heading.get(u.t.uid, Vector2i(1, 0))
	var on_: Vector2i = u.cell - turn
	if on_ == Vector2i.ZERO or into.x * on_.y - into.y * on_.x == 0:
		# (Straight on so far: which way does it go from here?)
		var field: Dictionary = b._walk_field(_fronts())
		var c: Vector2i = u.cell
		for s in 4:
			for d in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
				if int(field.get(c + d, 999)) < int(field.get(c, 999)):
					c += d
					break
		on_ = c - turn
	if into.x * on_.y - into.y * on_.x < 0:
		_renn("stairs", 0.5)


static func _off(c: Vector2i) -> int:
	return absi(c.x - ColdMaps.FOOT.x) + absi(c.y - ColdMaps.FOOT.y)


func _path(a: Vector2i, c: Vector2i) -> Array:
	var field: Dictionary = b._walk_field([c])
	var out_ := [a]
	while out_[-1] != c and out_.size() < 60:
		var at: Vector2i = out_[-1]
		var best := at
		for d in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			if int(field.get(at + d, 999)) < int(field.get(best, 999)):
				best = at + d
		if best == at:
			break
		out_.append(best)
	return out_


# ================================================================ the cells

func options(u: Dictionary) -> Array:
	var got := []
	for i in ColdMaps.BLOCKS.size():
		var c: Vector2i = ColdMaps.BLOCKS[i].door
		if opened.has(i) or b._cheb(u.cell, c) > 1 or not b.in_reach(u.cell, c):
			continue
		got.append({"kind": "mission", "i": i, "act": "off", "label": "Open cell block %d" % (i + 1), "cost": 1, "ok": true, "cell": c,
			"desc": "Prisoners: %d tank crew\nCell blocks open: %d/%d" % [int(ColdMaps.BLOCKS[i].men), opened.size(), ColdMaps.BLOCKS.size()]})
	return got


func use(u: Dictionary, opt: Dictionary) -> float:
	var i := int(opt.i)
	opened.append(i)
	_by = u
	var c: Vector2i = ColdMaps.BLOCKS[i].door
	b.doors[int(b._doors[c])].state = "open"
	b.grid[c.x][c.y] = 0
	b._log_msg("[color=#7dff9a]Cell block %d open. Tank crew freed: %d.[/color]" % [i + 1, int(ColdMaps.BLOCKS[i].men)])
	var t := 0.0
	if _shown() and opened.size() >= ColdMaps.BLOCKS.size():
		return 0.4               # (the last one opens before your eyes: story/cold/cells.txt)
	if _shown():
		t = b.view.cold.open_block(i)
	if opened.size() < ColdMaps.BLOCKS.size():
		_renn("cell%d" % opened.size(), 1.6 + (_freed(i) if _shown() else 0.0))
	return t


## One of the tank crew, to whoever let him out. How long that takes.
func _freed(i: int) -> float:
	var who: Dictionary = b.view.cold.first_out(i)
	if who.is_empty():
		return 0.0
	var words: String = FREED[mini(opened.size(), FREED.size()) - 1]
	b.hud.talk.say(who, "", words, 1.5)
	return 1.2 + words.length() / KillTalk.CPS + KillTalk.HOLD


# ================================================================ how it stands

func result() -> String:
	_look_about()
	if int(you.hp) <= 0 or up().is_empty() and spare.is_empty():
		return CIS
	return REP if opened.size() >= ColdMaps.BLOCKS.size() else ""


## The last lock: the story goes on right there, with his hand still on it.
func _last_look(won: bool) -> float:
	if not won or opened.is_empty():
		return super(won)
	var at: Vector3 = b.view.cell_pos(ColdMaps.BLOCKS[opened[-1]].door)
	b.view.cold.glide(at + Vector3(0, 0.6, 0), 38.0, 8.0, 2.1)
	_goes_dark(1.2, 0.75)
	return 2.05


func _and_out() -> void:
	out.open = opened.duplicate()
	out.by = int(_by.t.uid) if not _by.is_empty() else 0
	out.you = {"t": you.t, "down": int(you.hp) <= 0}


func why() -> String:
	return "General down" if int(you.hp) <= 0 else String(info.lost)


func fallen() -> Dictionary:
	return you if int(you.hp) <= 0 else {}


func goal_state() -> Dictionary:
	var s := {"title": String(info.title), "lines": [Mission._line("Free the tank crews", opened.size(), ColdMaps.BLOCKS.size()), Mission._goal("Capture General Renn: office, upstairs", false)],
		"stats": [], "rounds_left": -1, "warn": ""}
	var n: int = b.fighters(CIS).filter(looks_away).size()
	if n > 0:
		s.stats.append("Droids facing the gate: %d" % n)
	if not shut.is_empty():
		s.stats.append("Doors locked: %d" % shut.size())
	if not spare.is_empty():
		s.stats.append("Reserves: %d" % spare.size())
	return s


func marks() -> Array:
	var got := []
	for i in ColdMaps.BLOCKS.size():
		if not opened.has(i):
			got.append({"kind": "spot", "cell": ColdMaps.BLOCKS[i].door, "col": "gold", "text": "Cell block %d" % (i + 1), "up": 0.4})
	return got


# ================================================================ playing it without you

## (Two groups: one goes round by the north, the other by the south, and
## whoever is done first takes the last block.)
func pull(u: Dictionary) -> Array:
	if u.side != REP:
		return []
	var to := _fronts()
	var all := up()
	if all.size() >= 4 and to.size() >= 2:
		var mine: int = 0 if all.find_custom(func(m): return is_same(m, u)) % 2 == 0 else 1
		var front: Vector2i = ColdMaps.BLOCKS[mine].door + ColdMaps.BLOCKS[mine].out
		if to.has(front):
			return [front]
	return to


## (You stay a few steps behind them, out of the line of fire.)
func act(u: Dictionary) -> float:
	if not is_same(u, you):
		return await super(u)
	if up().is_empty():
		return await super(u)
	var field: Dictionary = b._walk_field(_fronts())
	var lead: Dictionary = up().reduce(func(p, q): return p if int(field.get(p.cell, 999)) <= int(field.get(q.cell, 999)) else q)
	var far: Dictionary = b._walk_field([lead.cell])
	var steps: Dictionary = b.reachable(u, int(u.move))
	steps[u.cell] = 0
	var best: Vector2i = u.cell
	var top := INF
	for c in steps:
		var s: float = absf(float(far.get(c, 99)) - 4.0)
		for f in b.fighters(CIS):
			if f.get("awake", false) and Vector2(f.cell).distance_to(Vector2(c)) <= 12.0 and b.line_of_sight(c, f.cell):
				s += 6.0 - b.cover(c, f.cell) * 0.08
		if s < top:
			top = s
			best = c
	if best != u.cell:
		await b.pause(b.move_unit(u, best))
	if int(u.hp) <= 0 or int(u.ap) <= 0:
		return 0.0
	var shot: Dictionary = b._best_target(u, b.fighters(CIS))
	if int(shot.chance) >= 40:
		return b.shoot(u, shot.target)
	u.ap = 0
	return 0.0


## The droids would rather shoot at somebody else.
func prize(_u: Dictionary, f: Dictionary) -> int:
	return -12 if is_same(f, you) else 0
