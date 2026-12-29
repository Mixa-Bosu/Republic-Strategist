class_name RidgeFight
extends Mission
## The same ridge again, and this time Lieutenant Rook sits at the set with your
## men out in the three holes (script, part 9). Night, fog, a trench of yours
## and six men a long way in front of it.
##
## Once a turn there is one thing to decide on the set:
##   Listen   the holes stay down. Nobody sees them unless he falls over them
##            (FOUND), and every droid within HEAR tiles of a hole shows, until
##            your next turn: the trench can fire at it as if it were daylight
##   Talk     the holes can move and shoot. They see no further than EYES, the
##            droids see them, and nobody hears a thing
## Until you have picked, a hole's lamp says that something is close to it.
## For HOLD rounds they stay by their holes. Then Rook calls them in, and it is
## over when all six are back in the trench, on their feet or not.
##
##   battle.start_ridge({"trench": [soldiers, Rook the first], "holes": [six soldiers], "hurt": {uid: health he lacks}})
##   ... battle.finished says "ridge", and RidgeFight.out holds {"how": "won" | "lost", "why", "hurt", "down": [uid],
##   "fate": {uid: Downed.fate}, "kills": {uid: n}, "rounds", "foes" (droids down), "back" (how many of the six), "talks", "listens"}
##
## Whoever goes down bleeds (battle.gd). There is an aid post in the trench: it
## counts as the medic, and a man who lies in the trench is seen to. One of the
## six dead: the night is lost, and played again.

const PID := "ridge"
const WORLD := "mimban"
const ROW := {"title": "The ridge", "cols": 23, "rows": 14, "sites": [], "hills": 0, "posts": 4, "trench": "line", "rounds": 99,
	"zone_name": "Trench", "brief": "Objective: Hold the ridge, bring six men back. Must live: Rook",
	"won": "Six men back", "lost": "Ridge lost", "pay": {}}
const HOLES := ["Hole Three", "Hole Four", "Hole Five"]
const AT := [0.2, 0.5, 0.8]    # where they lie across the field
const FAR := [6, 7, 6]         # ... and how many tiles in front of the trench
const WIDE := 2.4              # metres across the lip, halved
const DEEP := 0.95
const HOLD := 5                # rounds before Rook calls them in
const HEAR := 7.0              # tiles from a hole
const EYES := 4.0              # how far a man in one of them sees
const NEAR := 3.0              # a droid this near lights the lamp
const FOUND := 1               # how near a droid has to be to see a man who stays down,
const FOUND_OUT := 2           # ... and if he does it out in the open
const LEASH := 2               # tiles from the hole, until they're called in
const DUG := 25                # aim against a man who stays down
const DRAG := 3                # what it takes out of a man to pull another
const FULL := 6                # that many out, that many back

## By how hard the campaign is: droids at the start, the ones that come while
## you hold and the ones that come after, what it does to their aim, and how much
## more your men can take.
const HARD := {
	"acolyte": {"first": 4, "waves": [2, 1, 2, 1, 1], "late": [1], "aim": -14, "tough": 4},
	"warrior": {"first": 5, "waves": [2, 1, 2, 1, 2], "late": [1], "aim": -7, "tough": 3},
	"master": {"first": 5, "waves": [2, 2, 2, 1, 2], "late": [1], "aim": -5, "tough": 3},
	"lord": {"first": 5, "waves": [2, 2, 3, 2, 2], "late": [2], "aim": -3, "tough": 3},
}
const KINDS_IN := ["OOM", "B1", "B1", "B2", "B1", "B1", "BX", "B1", "B2", "B1"]

## What droids say to each other in the fog when they think nobody hears them.
## One of them, or two in turn.
const CHATTER := [
	["Are we lost?", "No. We are waiting.", "What for?", "...To not be lost."],
	["I stepped in something.", "That is the planet."],
	["Did you hear that?", "I hear you.", "Besides me.", "No."],
	["Why do they live in holes?", "They were told to.", "...So were we."],
	["How far is it now?", "You made me lose count.", "Sorry."],
	["It is very quiet.", "Do not say that.", "Why?", "It stops being quiet."],
	["Was that a clone?", "That was mud.", "It had a helmet.", "...Report it as mud."],
	["What is the password?", "There is no password.", "Correct."],
	["My foot unit is wet.", "Which one?", "I cannot see which one."],
	["Can you see me?", "No.", "Then where am I?"],
]
const ALONE := ["Hello?", "Left foot. Right foot. Left foot.", "I am not lost. I am in front.", "...This is not the way.", "Roger roger. ...Nobody said anything."]
const NOTHING := ["Nothing out here, sir.", "All quiet, sir.", "Just fog, sir."]
const TALKS := ["Go ahead.", "Right. Your turn.", "Heads up. Go.", "Off you go."]
const HUSH := ["Hush.", "Nobody talk.", "Heads down.", "Off the key."]
## Before anything happens he asks who is awake.
const ROLL := ["Three, Four, Five. Say something.", "Three. Something, sir.", "Four, sir. It's dark.", "Five. Same dark, sir."]
const COUNT := ["", "That's one.", "That's two.", "Three.", "Four.", "Five.", "Six. ...That's six."]

static var next := {}          # the fight battle._begin is about to make
static var live := false
static var out := {}
static var trial := {}         # a test tries other numbers than HARD's
static var always := ""        # ... and picks this every turn ("talk", "listen", "none"; "hush": listen until they're called in)

var args := {}
var step := {}
var men: Array = []            # everybody of yours
var rook := {}
var holes: Array = []          # [{"name", "at": tile, "cells": [tiles], "men": [units]}]
var choice := ""               # this turn's: "", "talk" or "listen"
var owed := false              # there was somebody to talk to as the turn began
var called_in := false         # they may leave the holes
var talks := 0
var listens := 0
var _in := 0                   # how many were back when Rook last counted
var _said := {}
var _pile: Array = []          # what the droids still have to say


static func on(b: Node) -> bool:
	return b != null and b.mission is RidgeFight


static func start(b: Node, with := {}) -> void:
	next = with.duplicate()
	live = true
	out = {}
	b.tutorial = false
	b.test = false
	b.boarding = {}
	b.relief = {}
	b.help = {}
	b.reserves.clear()
	b.next_mission = ""
	b.next_op = {}
	b.animate = true               # (the last fight may have been auto-resolved: here you pick)
	var row := _row()
	b._begin(WORLD, WORLD, "Mimban", (with.get("trench", []) as Array).map(func(t): return {"t": t, "army": -3}), droids(int(row.first)))


static func stop() -> void:
	live = false
	next = {}


static func _row() -> Dictionary:
	var s: Dictionary = HARD.get(Game.difficulty, HARD.warrior).duplicate(true)
	s.merge(trial, true)
	return s


static func droids(n: int, from := 0) -> Array:
	var got := []
	for i in range(from, from + n):
		var k := String(KINDS_IN[i % KINDS_IN.size()])
		if k == "OOM" and i > 10:
			k = "B1"
		var t := {"name": String(Beside.NAMES[k]) % ((10 + i * 7 % 89) if k in ["B2", "BX"] else (100 + (i * 37) % 800)), "rank": String(Beside.RANKS.get(k, "private")),
			"role": "", "droid": true, "uid": -7900 - i}
		if Beside.MODELS.has(k):
			t.model = Beside.MODELS[k]
		got.append({"t": t, "army": -1})
	return got


func _init(battle: Node) -> void:
	args = next
	next = {}
	super("line", battle, false)
	info = ROW.duplicate(true)
	guards = false
	known = ""
	step = _row()


func spec() -> Dictionary:
	var s: Dictionary = info.duplicate(true)
	s.paved = false
	s.mire = true
	s.armour = false
	s.landmark = Vector2i.ZERO
	return s


func heads() -> int:
	return clampi((args.get("trench", []) as Array).size() + (args.get("holes", []) as Array).size(), 2, 8)


func first(n: int) -> int:
	strength = n
	return n


# ================================================================ setting up

func set_up() -> void:
	zone = map.get("zone", Rect2i())
	line = map.get("line", {})
	for u in b.units:
		if u.side == REP:
			_mine(u)
		elif not u.get("thing", false):
			u.aim = int(u.aim) + int(step.aim)
	var there: Array = args.get("trench", [])
	for u in men:
		if not there.is_empty() and is_same(u.t, there[0]):
			rook = u
	_dig_holes()
	_at_the_set()
	var six: Array = args.get("holes", [])
	for i in mini(FULL, six.size()):
		var h: Dictionary = holes[i / 2]
		var u: Dictionary = b._make_unit(six[i], -3, REP, h.cells[i % 2])
		_mine(u)
		u.hole = i / 2
		u.leash = h.cells[i % 2]
		b.units.append(u)
		(h.men as Array).append(u)
	var n := int(step.first)
	for i in (step.waves as Array).size():
		waves.append({"at": i + 1, "n": int(step.waves[i]), "side": "flank" if i == 2 else ["right", "right", "right", "top", "bottom"][i % 5]})
	for i in (step.late as Array).size():
		waves.append({"at": HOLD + 1 + i, "n": int(step.late[i]), "side": "right"})
	for w in waves:
		waiting.append_array(droids(int(w.n), n))
		n += int(w.n)
	_start_foes = b.fighters(CIS).size()
	_pile = CHATTER.duplicate()
	_pile.shuffle()
	turn_began(REP)


## One of yours: a bit tougher than he is elsewhere, with the health he came with.
func _mine(u: Dictionary) -> void:
	u.max_hp = int(u.max_hp) + int(step.tough)
	var hurt: Dictionary = args.get("hurt", {})
	var id: Variant = u.t.get("uid", 0)
	u.hp = clampi(int(u.max_hp) - int(hurt.get(id, hurt.get(str(id), 0))), 2, int(u.max_hp))
	men.append(u)


## Three shell holes, each big enough for two, with nothing else near them. The
## other holes that lay there are filled in.
func _dig_holes() -> void:
	var dug: Trenches = b.trench
	var front := {}
	for c in line:
		front[c.y] = maxi(int(front.get(c.y, 0)), c.x)
	for i in 3:
		var y := clampi(roundi(b.rows * float(AT[i])) - 1, 1, b.rows - 4)
		var c := _clear_of(Vector2i(int(front.get(y, 6)) + int(FAR[i]), y))
		var mid := (dug.mid(c) + dug.mid(c + Vector2i.DOWN)) * 0.5
		for h in dug.holes.duplicate():
			if (h.at as Vector2).distance_to(mid) < float(h.r) + WIDE + 0.8:
				dug.holes.erase(h)
				for q in dug.mud.keys():
					if dug.mid(q).distance_to(h.at) < float(h.r) + 0.4:
						dug.mud.erase(q)
		for x in range(-2, 3):
			for z in range(-2, 4):
				var q := c + Vector2i(x, z)
				if b.in_bounds(q) and not dug.has(q):
					b.grid[q.x][q.y] = b.FLOOR
		holes.append({"name": HOLES[i], "at": c, "mid": mid, "cells": [c, c + Vector2i.DOWN], "men": []})
	for h in holes:
		dug.crater(h.at, WIDE, DEEP, Vector2(0, Trenches.CELL * 0.5))
	dug.settle()
	# (Nobody of theirs was standing in one of them as it was dug.)
	for u in b.units:
		if u.side == CIS and holes.any(func(h): return b._cheb(u.cell, h.at) <= 3):
			for c in map.edges.right:
				if b.walkable(c):
					u.cell = c
					break


## The nearest place to this one with no trench right beside it (the old one on
## the flank comes out a long way).
func _clear_of(c: Vector2i) -> Vector2i:
	var best := c
	var far := 99
	for x in range(-2, 5):
		for y in range(-2, 3):
			var q := c + Vector2i(x, y)
			if q.y < 1 or q.y > b.rows - 3 or absi(x) + absi(y) * 2 >= far:
				continue
			if b.trench.cells.keys().all(func(t): return b._cheb(t, q) > 2 and b._cheb(t, q + Vector2i.DOWN) > 2):
				best = q
				far = absi(x) + absi(y) * 2
	return best


## Rook sits where the wires come in: in the middle of the trench.
func _at_the_set() -> void:
	if rook.is_empty():
		return
	var best := Vector2i(-1, -1)
	for c in line:
		if c.x >= 0 and c.y >= 0 and c.y < b.rows and b.trench.lips(c).size() >= 2 and (best.x < 0 or absi(c.y - b.rows / 2) < absi(best.y - b.rows / 2)):
			best = c
	if best.x < 0:
		return
	var there: Dictionary = b.unit_at(best)
	if not there.is_empty() and not is_same(there, rook):
		there.cell = rook.cell
	rook.cell = best
	map.set_at = best


## The six, wherever they are now.
func six() -> Array:
	return men.filter(func(u): return u.has("hole"))


## Back in the trench, on his feet or not.
func is_back(u: Dictionary) -> bool:
	return line.has(u.cell) or b._lifted(u)      # (or a gunship has fetched him)


func back() -> int:
	return six().filter(is_back).size()


## The ones the wire goes to: out there, and awake.
func listeners() -> Array:
	return six().filter(func(u): return int(u.hp) > 0 and not is_back(u))


# ================================================================ the set

## Does it still have to be decided this turn?
func asks() -> bool:
	return owed and choice == "" and over == "" and not listeners().is_empty()


## Out there with nobody telling him to go: he keeps still, whatever anybody shouts.
func quiet(u: Dictionary) -> bool:
	return choice != "talk" and u.has("wire_ap") and int(u.hp) > 0 and not is_back(u)


## A side's turn begins (battle._turn_start): yours starts with nobody out there
## doing anything until you say so. Say nothing, and the line is open: they hear.
func turn_began(side: String) -> void:
	if side != REP:
		if asks() and b.animate:
			decide("listen")
		return
	choice = ""
	for u in six():
		if is_back(u):
			_is_home(u)
			continue
		u.wire_ap = int(u.ap) if int(u.hp) > 0 else 0
		u.ap = 0
		u.legs = 0
		u.strides = 0
	owed = not listeners().is_empty()
	if not b.animate:
		decide(_would_pick())


func _is_home(u: Dictionary) -> void:
	for k in ["leash", "low", "wire_ap"]:
		u.erase(k)


## Talk or Listen, once a turn. Returns whether it was taken.
func decide(what: String) -> bool:
	if not asks() or not what in ["talk", "listen"]:
		return false
	choice = what
	if what == "talk":
		talks += 1
		for u in listeners():
			# (only what was put aside: whoever steps out of the trench has had his)
			u.ap = maxi(int(u.ap), int(u.get("wire_ap", 0)))
			u.erase("low")
		b._log_msg("[color=#7dff9a]Talk.[/color] Holes can act.")
	else:
		listens += 1
		for u in listeners():
			if quiet(u):
				u.ap = 0
				u.legs = 0
				u.strides = 0
			u.low = true
			if b.sight != null and not b.alive(CIS).any(func(d): return not hidden(u, d)):
				b.sight.known.erase(u.t.uid)      # (they lose him in the dark)
		b._log_msg("[color=#7dff9a]Listen.[/color] Droids near the holes: %d" % heard().size())
	if b.sight != null:
		b.sight.note()
	if _shown():
		_show_pick()
	return true


## The droids that are heard now.
func heard() -> Array:
	return b.alive(CIS).filter(func(d): return hears(d.cell))


## Does somebody out there hear a droid on this tile?
func hears(c: Vector2i) -> bool:
	return choice == "listen" and listeners().any(func(u): return Vector2(u.cell).distance_to(Vector2(c)) <= HEAR)


## This droid doesn't see him: he stays down, and it isn't close enough.
func hidden(m: Dictionary, d: Dictionary) -> bool:
	if not m.get("low", false) or int(m.hp) <= 0:
		return false
	var c: Vector2i = m.cell
	return b._cheb(c, d.cell) > (FOUND if b.trench.dents.has(c) else FOUND_OUT)


## How far one of yours sees here (FieldSight.reach_at), or -1: as far as anywhere.
func eyes(u: Dictionary, c: Vector2i) -> float:
	if not u.has("hole") or line.has(c) or u.side != REP:
		return -1.0
	return EYES if choice == "talk" or not u.has("wire_ap") else 1.5


## The lamp on the set: somebody in that hole would like to say something.
func lamp(i: int) -> bool:
	if i >= holes.size():
		return false
	return (holes[i].men as Array).any(func(u): return int(u.hp) > 0 and not is_back(u) \
		and b.alive(CIS).any(func(d): return Vector2(d.cell).distance_to(Vector2(u.cell)) <= NEAR))


## May he go there? Until they're called in they stay by their holes.
func lets(u: Dictionary, c: Vector2i) -> bool:
	return called_in or not u.has("leash") or b._cheb(c, u.leash) <= LEASH \
		or b._cheb(u.cell, u.leash) > LEASH      # (dragged off and got up again)


# ================================================================ the rounds

func new_round() -> float:
	held += 1
	if held == HOLD and not called_in:
		called_in = true
		b._log_msg("[color=#7dff9a]Recall: all holes back to the trench[/color]")
		_say(rook, "All holes. Come home." if not six().is_empty() else "", 0.5)
		if _shown():
			Sfx.play("goal_done")
			b.hud.lesson("Recall: all six men back to the trench. Holes move on Talk only. Man down: stabilise, then drag to the trench.")
	return 0.0


func droids_done() -> float:
	if _inside(CIS) > _inside(REP):
		slip += 1
		b._log_msg("[color=#ff6060]Enemy holds the trench.[/color] %s" % ("Lost next round unless cleared." if slip < SLIP else ""))
		if slip >= SLIP:
			over = CIS
	else:
		slip = 0
	var t := 0.0
	var w := _next_wave()
	if not w.is_empty() and over == "":
		t = _arrive(w)
	return t


func _shown() -> bool:
	return b.animate and b.view != null and b.visible


func _outcome() -> String:
	if over != "":
		return over
	if not rook.is_empty() and int(rook.hp) <= 0 or b.fighters(REP).is_empty() or six().any(_dead):
		return CIS
	if back() >= six().size():
		return REP
	if called_in and b.fighters(CIS).is_empty() and not more_coming():
		return REP                 # (nobody left to stop them walking home)
	return ""


func result() -> String:
	b._bleed_sweep()
	for u in men:
		if b.bleeding(u) and is_back(u):
			u.down.stable = true
			b._log_msg("[color=#7dff9a]%s: at the aid post[/color]" % u.t.name)
	_counts()
	return _outcome()


func _dead(u: Dictionary) -> bool:
	return String(u.get("down", {}).get("out", "")) == "dead"


func aid_post() -> bool:
	return true


## Rook counts them in.
func _counts() -> void:
	var n := back()
	if n > _in:
		if n < FULL:
			b._log_msg("[color=#7dff9a]Men back: %d/%d[/color]" % [n, six().size()])
		_in = n
		for u in six():
			if is_back(u):
				_is_home(u)
		_say(rook, COUNT[clampi(n, 0, COUNT.size() - 1)], 0.9)


func last_word(winner: String) -> String:
	if winner == REP:
		return String(info.won) if back() >= six().size() else "Ridge held"
	if six().any(_dead):
		return "Man lost"
	return "Rook is down" if not rook.is_empty() and int(rook.hp) <= 0 else String(info.lost)


func alarm(_why := "") -> void:
	pass


func can_leave() -> bool:
	return false


func _stays() -> bool:
	return false


func pay(_spoils: Dictionary) -> void:
	pass


func clean(_winner: String) -> bool:
	return false


# ================================================================ fetching a man

func options(u: Dictionary) -> Array:
	var got := []
	for m in six():
		if int(m.hp) > 0 or is_back(m) or is_same(m, u) or b._cheb(u.cell, m.cell) > 1:
			continue
		var to := _drag_to(u, m)
		if to.x >= 0:
			got.append({"kind": "down", "who": m, "act": "drag", "to": to, "label": "Drag %s" % m.t.name, "cost": 1, "ok": true,
				"desc": "Direction: the trench\nDistance: %d movement" % DRAG})
	return got


## The tile he backs up to with him, so that the man on the ground ends up as
## near to the trench as can be, and best of all in it.
func _drag_to(u: Dictionary, m: Dictionary) -> Vector2i:
	var field: Dictionary = b._walk_field(line.keys())
	var now := int(field.get(m.cell, 999))
	var best := Vector2i(-1, -1)
	var top := now * 10
	var steps: Dictionary = b.reachable(u, DRAG)
	for c in steps:
		if c == m.cell:
			continue
		var path: Array = b.path_to(u, c, DRAG)
		if path.is_empty() or b.trench.has(u.cell) and path.any(func(q): return not b.trench.has(q)):
			continue               # (nobody hauls a man up out of a trench)
		var lies: Vector2i = path[-2] if path.size() > 1 else u.cell
		var s := int(field.get(lies, 999)) * 10 + (0 if line.has(c) else int(field.get(c, 999)))
		if s < top:
			top = s
			best = c
	return best


# ================================================================ playing it without you

## What the computer would do at the set: they listen while the droids come up,
## and go when one is close enough to hit. Called in, they come.
func _would_pick() -> String:
	if always == "hush" and not listeners().is_empty():
		return "talk" if called_in else "listen"
	if always != "":
		return always
	var up := listeners()
	if up.is_empty():
		return ""
	var near := 0
	for u in up:
		if b.alive(CIS).any(func(d): return Vector2(d.cell).distance_to(Vector2(u.cell)) <= EYES):
			near += 1
	if called_in:
		return "talk"
	return "talk" if near >= 1 else "listen"


func act(u: Dictionary) -> float:
	if u.side != REP or u.get("thing", false):
		return -1.0
	if u.has("hole") and not is_back(u):
		return await _comes_in(u) if called_in else -1.0
	# Whoever is next to a man on the ground, or can get to him, brings him in.
	var lost := six().filter(func(m): return int(m.hp) <= 0 and not is_back(m))
	if lost.is_empty() or not is_same(u, _fetcher(lost)):
		return -1.0
	return await _fetch(u, lost)


## One man goes, not Rook if it can be helped, and only when it isn't madness.
func _fetcher(lost: Array) -> Dictionary:
	var up: Array = men.filter(func(m): return int(m.hp) > 0 and is_back(m) and not is_same(m, rook))
	if not called_in or up.is_empty():
		return {}
	up.sort_custom(func(p, q): return b._cheb(p.cell, lost[0].cell) < b._cheb(q.cell, lost[0].cell))
	return up[0]


func _fetch(u: Dictionary, lost: Array) -> float:
	for i in 3:
		if int(u.ap) <= 0 or int(u.hp) <= 0 or result() != "":
			return 0.0
		var pick_: Array = options(u)
		if not pick_.is_empty():
			await b.pause(b.interact(u, pick_[0]))
			continue
		var field: Dictionary = b._walk_field([lost[0].cell])
		var steps: Dictionary = b.reachable(u, int(u.move))
		var best: Vector2i = u.cell
		for c in steps:
			if int(field.get(c, 999)) < int(field.get(best, 999)):
				best = c
		if best == u.cell:
			return -1.0
		await b.pause(b.move_unit(u, best))
	return 0.0


## Home, with the man beside him if he is down.
func _comes_in(u: Dictionary) -> float:
	for i in 3:
		if int(u.ap) <= 0 or int(u.hp) <= 0 or is_back(u):
			return 0.0
		var pick_: Array = options(u)
		if not pick_.is_empty():
			await b.pause(b.interact(u, pick_[0]))
			continue
		var field: Dictionary = b._walk_field(line.keys())
		var steps: Dictionary = b.reachable(u)
		var best: Vector2i = u.cell
		for c in steps:
			if int(field.get(c, 999)) < int(field.get(best, 999)):
				best = c
		if best == u.cell:
			return -1.0
		await b.pause(b.move_unit(u, best))
	return 0.0


func pull(u: Dictionary) -> Array:
	if u.side == REP and u.has("hole") and not is_back(u):
		return line.keys() if called_in else holes[int(u.hole)].cells
	return super(u)


func taste(u: Dictionary, c: Vector2i) -> float:
	if u.side == REP and u.has("hole") and not is_back(u) and not called_in:
		return 20.0 if b.trench.dents.has(c) else -10.0
	return super(u, c)


# ================================================================ what you are shown

func goal_state() -> Dictionary:
	var lines := [Mission._goal("Hold the ridge", called_in)]
	if called_in or back() > 0:
		lines.append(Mission._line("Bring men back", back(), maxi(1, six().size())))
	lines.append(Mission.must("Rook alive", over == REP, not rook.is_empty() and int(rook.hp) <= 0))
	var warn := ""
	if slip > 0:
		warn = "Trench overrun. Lost at end of turn."
	return {"title": String(info.title), "lines": lines, "stats": [], "rounds_left": -1 if called_in else HOLD - held, "warn": warn}


## The trench and the last hole: the men out there stand clear of the field radio.
func first_look() -> Array:
	return [rook.cell if not rook.is_empty() else map.start[0], holes[2].at]


func marks() -> Array:
	var got := [{"kind": "trench", "cells": line.keys(), "col": "red" if slip > 0 or _inside(CIS) > _inside(REP) else "blue", "text": "Your trench"}]
	for h in holes:
		if (h.men as Array).any(func(u): return not is_back(u)):
			got.append({"kind": "spot", "cell": h.at, "col": "gold" if lamp(holes.find(h)) else "blue", "text": String(h.name), "up": -0.5})
	return got


# ================================================================ the picture

func dress(mv: MissionView) -> void:
	RidgeField.build(mv, self)
	mv.view.after(1.6, func():
		if choice == "" and held <= 1:
			_say(rook, ROLL[0], 0.0)
			for i in holes.size():
				if not (holes[i].men as Array).is_empty():
					_say(holes[i].men[0], ROLL[i + 1], 0.35, true))


## What the pick looks and sounds like: Rook on the wire, the men going down or
## getting up, and what the droids have to say.
func _show_pick() -> void:
	Sfx.play("ui_click", -6.0, 0.05, 0.7)
	Sfx.play("radio_open", -10.0, 0.05)
	for u in listeners():
		var f: Fighter = b.view.fighter(u)
		if f != null:
			f._dress(0.35)
	if choice == "talk":
		_say(rook, ("Now. Come on." if called_in else String(TALKS[talks % TALKS.size()])), 0.1)
		return
	_say(rook, String(HUSH[listens % HUSH.size()]), 0.1)
	var near := heard().filter(func(d): return not d.get("turret", false))
	if near.is_empty():
		var up := listeners()
		if not up.is_empty():
			_say(up[randi() % up.size()], String(NOTHING[listens % NOTHING.size()]), 1.6)
		return
	near.shuffle()
	for d in near:
		var by: Array = near.filter(func(o): return not is_same(o, d) and b._cheb(o.cell, d.cell) <= 5)
		if not by.is_empty() and not _pile.is_empty():
			var l: Array = _pile.pop_back()
			for i in l.size():
				_say(d if i % 2 == 0 else by[0], String(l[i]), 1.4, i > 0)
			return
	_say(near[0], String(ALONE[listens % ALONE.size()]), 1.4)


## Somebody says something over his head. answer: straight after the one before.
func _say(u: Dictionary, words: String, wait := 0.4, answer := false) -> void:
	if not _shown() or u.is_empty() or words == "" or int(u.hp) <= 0:
		return
	var talk: KillTalk = b.hud.talk
	talk._told.append({"by": u, "id": KillTalk.id_of(u.t) if u.side == REP else "", "words": words, "at": talk._clock + wait, "answer": answer})


# ================================================================ the end

func wrap_up(winner: String) -> void:
	b._log_msg("[b]%s[/b]" % last_word(winner))
	b._bleed_stops()
	var won := winner == REP
	out = {"how": "won" if won else "lost", "why": "" if won else last_word(winner), "hurt": {}, "down": [], "fate": {}, "kills": {}, "rounds": int(b.round_no),
		"foes": b.units.filter(func(u): return u.side == CIS and int(u.hp) <= 0).size(), "back": back(), "talks": talks, "listens": listens}
	for u in men:
		var id: Variant = u.t.get("uid", 0)
		out.hurt[id] = maxi(0, int(u.max_hp) - maxi(0, int(u.hp))) if not b._lifted(u) else 0
		out.kills[id] = int(u.get("kills", 0))
		out.fate[id] = Downed.fate(u)
		if int(u.hp) <= 0 and not b._lifted(u):
			out.down.append(id)
	b._refresh_ui()
	var fight: int = b._fight
	if _shown():
		if won:
			b.view.cheer(b.units)
			if not rook.is_empty():
				b.view.look_at_place(b.view.cell_pos(rook.cell), 15.0, 32.0)
		else:
			b.view.gloat(b.units)
		await b.get_tree().create_timer(3.4 if won else 2.4).timeout
		if b._left(fight):
			return
	stop()
	b.hide()
	if b.view != null:
		b.view.hide()
	b.finished.emit(PID, {}, winner)
