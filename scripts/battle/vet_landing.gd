class_name VetLanding
extends Mission
## The fight on the top floor of Prism Court (the Christophsis chapter, scene
## 12, "Two of us"): your two men and you, from the flat to the lift. It is a
## mission of its own with a map of its own, so battle.gd plays it like any
## other fight and only asks `VetLanding.on(self)` where this one differs.
##
##   battle.start_landing({"hurt": {"first": 1, "second": 0}})
##   ... battle.finished says "landing", and battle.landing holds
##   {"how": "won" | "lost", "hurt": {first, second}, "down": [roles],
##   "kills": {first, second}, "rounds", "unhurt"}
##   (hurt: the wounds he has when it ends, each a quarter of his health, the
##   ones he came with included; 4 = he is down)
##
## The rules that are only for here:
##   Droids come up the stairs every other round, for as long as it lasts.
##   Somebody across the street watches one window a round. Whoever of your
##   two men stands in line with it when your turn ends is shot at, once.
##   The neighbour's door opens in round 3, or when one of you stands near it:
##   her kitchen comes out by the lift.
##   The lift only leaves with everybody in it, on his feet: if either of your
##   two men goes down it is lost, and VetRun has it played again (Casper, Dec
##   25: "if someone dies you restart the mission where you try to get to the
##   elevator, as we need two troopers in there"). That, and that you live, are
##   objectives of their own, and they say so (Casper, Dec 28).
##   Nobody shoots at YOU, ever. Nothing on the screen says so (it is explained
##   at the very end of the chapter), so nothing here may either.

const PID := "landing"

## The floor, seen from above: the street is at the bottom.
##   # wall   . floor   L the lift   D the neighbour's door   E her other door
##   H where she stands   k K her kitchen   anything else: furniture (PIECES)
const PLAN := [
	"##########################",
	"############kkkkkkkkkk####",
	"############..........####",
	"############H....KK...####",
	"############..........####",
	"#######.#####D#######E####",
	"##...p......#...d...c..###",
	"#........s........m....LL#",
	"#....c.....u.p..t......LL#",
	"#.....b..a........b....###",
	"##..u.......#...a...p..###",
	"##########################",
]
## Other people's furniture, all of it as high as a man's belt or so.
const PIECES := {"p": "planter", "d": "drawers", "s": "sofa", "m": "washer", "c": "crate", "u": "trunks", "t": "table",
	"a": "armchair", "b": "bookcase"}
const FIXED := ["H", "k", "K"]                     # (nothing blows these away)
const LIFT := Rect2i(23, 7, 2, 2)
const STAIRS := Rect2i(1, 7, 1, 3)                 # the head of the stairs: they go down to the left
const WINDOWS := [Rect2i(3, 6, 3, 5), Rect2i(9, 6, 3, 5), Rect2i(16, 6, 3, 5)]      # the tiles in line with each
const DOOR := Vector2i(13, 5)
const BACK_DOOR := Vector2i(21, 5)
const HERS := Vector2i(12, 3)
const START := {"you": Vector2i(7, 5), "first": Vector2i(8, 7), "second": Vector2i(8, 9)}
const WAY_UP := [Vector2i(2, 8), Vector2i(2, 7), Vector2i(2, 9), Vector2i(3, 8), Vector2i(3, 7), Vector2i(3, 9), Vector2i(1, 8), Vector2i(1, 7), Vector2i(1, 9)]
const POSTS := {"b1": [Vector2i(2, 9), Vector2i(2, 7), Vector2i(3, 10)], "commando": [Vector2i(15, 8)], "b2": [Vector2i(20, 7), Vector2i(20, 9)]}

const OPENS := 3               # the round she opens her door in, if nobody came near
const NEAR := 2                # how near that is (tiles)
const WOUND := 0.25            # what each wound from the flat costs him
const NEVER := -1000           # how much a droid wants to shoot at you

## By how hard the campaign is: B1s at the start, how many come up each time
## (the longer you stay, the more) and up to how many at once, what it does to
## their aim, how well the one across the street shoots, the health a B2 has
## more or less, and how much more your two men can take (or TOUGH).
const HARD := {
	"acolyte": {"b1": 1, "waves": [1, 1, 1, 2], "most": 4, "aim": -10, "sniper": 60, "b2": -1, "tough": 4},
	"warrior": {"b1": 1, "waves": [1, 1, 2, 3], "most": 5, "aim": -6, "sniper": 70, "b2": 0, "tough": 3},
	"master": {"b1": 1, "waves": [1, 1, 2, 3], "most": 6, "aim": -8, "sniper": 75, "b2": 0},
	"lord": {"b1": 1, "waves": [1, 2, 2, 3], "most": 6, "aim": -10, "sniper": 80, "b2": -1},
}

## Both of them have to be on their feet at the end, so they can take more
## here than anywhere else.
const TOUGH := 2

static var args := {}          # what start_landing was given
static var trial := {}         # a test tries other numbers than HARD's
static var player := Callable()     # a test plays your side: func(this, unit) -> seconds. (Without it there is no auto-resolve here.)

var you := {}
var men := {}                  # role -> unit
var aimed := -1                # the window he watches this round (-1: none)
var open := false              # her door
var step := {}                 # what HARD says today
var _told := {}                # what has been said already
var _waves := 0                # how often they have come up
var _shots := 0                # how many times he has fired


static func on(b: Node) -> bool:
	return b != null and b.mission is VetLanding


## The fight begins (battle.start_landing).
static func start(b: Node, with: Dictionary) -> void:
	args = with
	b.tutorial = false
	b.test = false
	b.boarding = {}
	b.relief = {}
	b.reserves.clear()
	b.next_mission = ""
	b.next_op = {}
	b.landing = {}
	b._begin(PID, PID, "Prism Court", [], [])


## Is this you, and does nobody shoot at you here?
static func spares(b: Node, u: Dictionary) -> bool:
	return on(b) and is_same(u, b.mission.you)


## Nobody fights this one for you (but a test may).
static func by_hand(b: Node) -> bool:
	return on(b) and not player.is_valid()


## The trooper who is "first" or "second" today, with everything a unit needs.
static func trooper(role: String) -> Dictionary:
	var t := Veteran.man(role)
	if t.has("uid") and t.has("name") and t.has("rank"):
		return t
	var id := String(t.get("cast", ""))
	var own: Dictionary = Game.cast_trooper(id) if id != "" else {}
	if not own.is_empty():
		return own
	if id != "":
		return Cast.guest(id)
	t = t.duplicate(true)
	t.merge({"name": role.capitalize(), "rank": "private", "role": "", "uid": -9020 - role.length()})
	return t


func _init(battle: Node) -> void:
	super("clear", battle, true)
	kind = PID
	info = {"title": "Prism Court", "won": "Lift reached", "lost": "Man down", "pay": {}, "brief": "Objective: Reach the lift"}
	guards = false
	step = HARD.get(Game.difficulty, HARD.warrior).duplicate()
	step.merge(trial, true)


# ================================================================ setting up

## The floor and everybody on it.
func set_up() -> void:
	b.cols = PLAN[0].length()
	b.rows = PLAN.size()
	b.grid = []
	for x in b.cols:
		var col := []
		for y in b.rows:
			var k: String = PLAN[y][x]
			col.append(2 if k in ["#", "D", "E"] else (0 if k in [".", "L"] else 1))
			if k in FIXED:
				b._fixed[Vector2i(x, y)] = true
		b.grid.append(col)
	# (A shut door is a wall to anyone who works out a way, too: _open.)
	b.doors = [{"cell": DOOR, "state": "locked", "vault": false, "gate": true}, {"cell": BACK_DOOR, "state": "locked", "vault": false, "gate": true}]
	b._doors = {DOOR: 0, BACK_DOOR: 1}
	map = {"start": START.values(), "must": [], "posts": [], "zone": LIFT, "edges": [], "guns": [], "gens": [], "core": Rect2i(), "tanks": [], "armour": {},
		"plates": [], "wall": {}, "canal": Rect2i(), "landmark": Rect2i(), "mounds": [], "decks": [], "sites": [], "relay": Vector2i(-1, -1),
		"bridge": Rect2i(), "catwalk": Rect2i(), "cols": b.cols, "rows": b.rows, "grid": b.grid, "lift": {}, "ramps": {}, "dome": {}, "gate": Vector2i(-1, -1)}
	zone = LIFT
	b.heads = 3
	for role in ["first", "second"]:
		var u: Dictionary = b._make_unit(trooper(role), -3, REP, START[role])
		var hurt := clampi(int(args.get("hurt", {}).get(role, 0)), 0, 3)
		u.max_hp = int(u.max_hp) + int(step.get("tough", TOUGH))
		u.hp = maxi(1, roundi(int(u.max_hp) * (1.0 - WOUND * hurt)))
		u.role_here = role
		u.came_with = int(u.hp)
		men[role] = u
		b.units.append(u)
	# You: as you came, a pistol out of the long case, and one order that
	# you can give twice. (hero: he leads, and no record is kept of him.)
	you = b._make_unit({"name": "General", "rank": "commander", "role": "", "cls": "infantry", "uid": -9001, "hero": true, "perks": [],
		"look": LiveLooks.full(LiveLooks.you()) + "|gun=dc17", "style": "careful"}, -3, REP, START.you)
	you.merge({"weapon": "pistol", "range": 7, "abils": ["order_dig"], "left": {"order_dig": 2}, "util": "order_dig"}, true)
	b.units.append(you)
	for c in POSTS.b1.slice(0, int(step.b1)):
		_droid("b1", c)
	_droid("commando", POSTS.commando[0])
	for c in POSTS.b2:
		_droid("b2", c)
	strength = 5


## One more of them on this tile.
func _droid(what: String, c: Vector2i) -> Dictionary:
	_made += 1
	var t := {"name": "B1-%03d" % (100 + randi() % 800), "rank": "private", "role": "", "droid": true, "uid": -9100 - _made}
	if what == "commando":
		DroidKinds.become(t, "commando")
	elif what == "b2":
		t.merge({"name": "B2-%02d" % (10 + randi() % 80), "model": "b2"}, true)
	var u: Dictionary = b._make_unit(t, -1, CIS, c)
	u.aim = int(u.aim) + int(step.aim)
	u.dmg = maxi(1, int(u.dmg) + int(step.get("dmg", 0)))
	if what == "b2":
		u.hp = maxi(1, int(u.hp) + int(step.b2))
		u.max_hp = u.hp
	b.units.append(u)
	return u


# ================================================================ the rounds

## Before your turn: more of them on the stairs, a window he watches, her door.
func new_round() -> float:
	var t := 0.0
	if int(b.round_no) % 2 == 0:
		t = _come_up()
	if int(b.round_no) >= OPENS and not open:
		t += _open(t)
	_make_room()
	return t + _watch(t)


## Whoever stands in the lift's doorway steps back, so that the next man fits in.
func _make_room() -> void:
	for u in up() + [you]:
		var back: Vector2i = u.cell + Vector2i.RIGHT
		if u.cell.x == LIFT.position.x and LIFT.has_point(u.cell) and b.walkable(back):
			u.cell = back
			if _shown():
				b.view.prism.step_back(u)


func droids_done() -> float:
	return 0.0


## The next lot up the stairs. Returns how long it takes to see.
func _come_up() -> float:
	var n := mini(int(step.waves[mini(_waves, step.waves.size() - 1)]), int(step.most) - b.fighters(CIS).size())
	_waves += 1
	var t := 0.0
	var came := 0
	for c in WAY_UP:
		if came >= n:
			break
		if not b.walkable(c):
			continue
		var u := _droid("b1", c)
		if _shown():
			t = maxf(t, b.view.prism.come_up(u, came * 0.65))
		came += 1
	if came > 0:
		b._log_msg("[color=#ff8a6a]%d more up the stairs[/color]" % came)
		if _shown():
			Sfx.play("alert_red", -6.0)
	return t


## He picks a window: where your men are, or will want to be next.
func _watch(wait := 0.0) -> float:
	shells.clear()
	aimed = -1
	var best := 0.0
	for i in WINDOWS.size():
		var r: Rect2i = WINDOWS[i]
		var score := randf() * 1.6
		for m in up():
			if r.has_point(m.cell):
				score += 2.0
			elif m.cell.x < r.position.x and r.position.x - m.cell.x <= 5:
				score += 1.4
		if score > best and score > 1.0:
			best = score
			aimed = i
	if aimed >= 0:
		shells = [{"window": aimed}]
	if not _shown():
		return 0.0
	b.view.after(wait, func(): b.view.prism.watched(aimed))
	return 0.5 if aimed >= 0 else 0.0


## Your turn is over: he fires, at one of your two men and nobody else.
func shells_land() -> float:
	var i := aimed
	shells.clear()
	aimed = -1
	var there := up().filter(func(m): return in_line(i, m.cell))
	if there.is_empty():
		if _shown():
			b.view.prism.watched(-1)
		return 0.0
	var m: Dictionary = there.pick_random()
	var hit := randi() % 100 < int(step.sniper)
	var dmg := 0
	_shots += 1
	if hit:
		dmg = b.perks.hurt(m, 2 + randi() % 2)
		b._log_msg("[color=#ff6060]Sniper[/color] hit %s: %d damage" % [m.t.name, dmg])
	else:
		b._log_msg("[color=#ff6060]Sniper[/color] missed %s" % m.t.name)
	if not _shown():
		return 0.0
	return b.view.prism.sniper(i, m, hit, dmg, int(m.hp) <= 0)


static func in_line(window: int, c: Vector2i) -> bool:
	return window >= 0 and (WINDOWS[window] as Rect2i).has_point(c)


## (He is no tank: battle.gd's red squares are not for him, see VetLandingView.)
func incoming() -> Array:
	return []


func in_shell(c: Vector2i) -> bool:
	return in_line(aimed, c)


## Her door opens, and the one by the lift with it.
func _open(wait := 0.0) -> float:
	if open:
		return 0.0
	open = true
	for d in b.doors:
		d.state = "open"
		b.grid[d.cell.x][d.cell.y] = 0
	b._log_msg("[color=#7dff9a]4003: door open. Kitchen leads to the lift.[/color]")
	if not _shown():
		return 0.0
	b.view.after(wait, func(): b.view.prism.let_in())
	return 2.6


# ================================================================ who does what

## Your men on their feet, without you.
func up() -> Array:
	return men.values().filter(func(m): return int(m.hp) > 0)


func down() -> Array:
	return men.values().filter(func(m): return int(m.hp) <= 0)


## Is this being shown, or is the computer playing it?
func _shown() -> bool:
	return b.animate and b.view != null and b.view.prism != null


## What a unit does on its own: droids do what droids do (pull and prize say
## after whom), and your side only plays itself in a test.
func act(u: Dictionary) -> float:
	return float(player.call(self, u)) if u.side == REP and player.is_valid() else -1.0


func _cells_of(r: Rect2i) -> Array:
	var out := []
	for x in range(r.position.x, r.end.x):
		for y in range(r.position.y, r.end.y):
			out.append(Vector2i(x, y))
	return out


## Droids go after your men; you are only in the way. Yours go to the lift.
func pull(u: Dictionary) -> Array:
	if u.side == REP:
		var free := _cells_of(LIFT).filter(func(c): return b.walkable(c))
		return free if not free.is_empty() else _cells_of(LIFT)
	return up().map(func(m): return m.cell)


func taste(u: Dictionary, c: Vector2i) -> float:
	if u.side == REP:
		return (-60.0 if in_line(aimed, c) and not is_same(u, you) else 0.0) + (12.0 if LIFT.has_point(c) else 0.0)
	return 0.0


## Nobody shoots at you.
func prize(_u: Dictionary, f: Dictionary) -> int:
	return NEVER if is_same(f, you) else 0


# ================================================================ a man down

## Whoever stands by a man who is down can take him along.
func options(u: Dictionary) -> Array:
	var out := []
	for m in down():
		if not m.has("down") and b.animate or b._cheb(u.cell, m.cell) > 1:
			continue
		var to := _drag_to(u, m)
		if to.x >= 0:
			out.append({"kind": "down", "who": m, "act": "drag", "to": to, "label": "Drag %s" % m.t.name, "cost": 1, "ok": true,
				"desc": "Distance: up to %d tiles, to the lift" % DRAG})
	return out


const DRAG := 3                # tiles, for one action

## The tile he backs up to with him: the nearest to the lift, and far enough in
## for the man on the ground to be in it too.
func _drag_to(u: Dictionary, m: Dictionary) -> Vector2i:
	if LIFT.has_point(m.cell):
		return Vector2i(-1, -1)
	var field: Dictionary = b._walk_field([LIFT.end - Vector2i(1, 1), LIFT.end - Vector2i(1, 2)])
	var steps: Dictionary = b.reachable(u, DRAG)
	var best := Vector2i(-1, -1)
	var top := int(field.get(m.cell, 999)) * 2.0
	for c in steps:
		if c == m.cell:
			continue
		var s := int(field.get(c, 999)) * 2.0 - (0.5 if not in_line(aimed, c) else 0.0)
		if s < top:
			top = s
			best = c
	return best


# ================================================================ how it stands

## Everybody who isn't in the lift yet, standing or not.
func _missing() -> Array:
	return ([you] + men.values()).filter(func(u): return not LIFT.has_point(u.cell))


func result() -> String:
	_look_about()
	if not down().is_empty() or int(you.hp) <= 0:
		return CIS
	return REP if _missing().is_empty() else ""


## What happens because of where somebody stands. (Asked after every step.)
func _look_about() -> void:
	var all := up() + [you]
	if not open and all.any(func(u): return b._cheb(u.cell, DOOR) <= NEAR and u.cell.y > DOOR.y):
		_open()
	if not _shown():
		return
	if not _told.has("start"):
		_told.start = true
		_talk([["first", "halves", "Two of us. How many of them?"], ["second", "dumpling", "More."]], 1.4)
	if not _told.has("lift") and all.any(func(u): return u.cell.x >= LIFT.position.x - 3 and u.cell.y > DOOR.y):
		_told.lift = true
		_talk([["first", "halves", "It's here! It's open. ...Why's it open?"], ["second", "dumpling", "Don't ask it. Get in."]], 0.2)


## The two of them say something, one after the other: [[role, who has to be
## it, words]]. Left out if it isn't him, or he's down.
func _talk(lines: Array, wait := 0.0) -> void:
	var talk: KillTalk = b.hud.talk
	var answer := false
	for l in lines:
		var u: Dictionary = men[l[0]]
		if int(u.hp) <= 0 or String(l[1]) != "" and not Veteran.is_man(l[0], l[1]):
			continue
		talk._told.append({"by": u, "id": KillTalk.id_of(u.t), "words": l[2], "at": talk._clock + wait, "answer": answer})
		answer = true


## (Only the men who came along can thank her.)
func thank_her() -> void:
	if Veteran.is_man("second", "dumpling"):
		_talk([["second", "dumpling", "Thank you, ma'am. Something smells lovely."]])
	else:
		_talk([["second", "", "Thank you, ma'am."]])


func goal_state() -> Dictionary:
	var of := 1 + men.size()
	var won: bool = b._ending and result() == REP
	return {"title": "Prism Court", "lines": [Mission._line("Reach the lift", of - _missing().size(), of), Mission.must("General alive", won, int(you.hp) <= 0)]
			+ men.values().map(func(m): return Mission.must("%s alive" % m.t.name, won, int(m.hp) <= 0)) + [Mission.optional("Nobody wounded", won and _unhurt())],
		"stats": ["Stairs: more every 2 rounds"], "rounds_left": -1, "warn": "Sniper. Red zone: hit at the end of your turn" if aimed >= 0 and b.player_turn else ""}


## Nobody has lost any more blood than he came with.
func _unhurt() -> bool:
	return men.values().all(func(m): return int(m.hp) >= int(m.came_with))


func marks() -> Array:
	return [{"kind": "zone", "rect": LIFT, "col": "blue", "text": "Lift"}]


func last_word(winner: String) -> String:
	if winner == REP:
		return String(info.won)
	var who := down()
	if int(you.hp) <= 0:
		return "General down"
	return "%s is down" % who[0].t.name if who.size() == 1 else "Both men down"


func pay(_spoils: Dictionary) -> void:
	pass


func can_leave() -> bool:
	return false


func relief_in() -> int:
	return -1


func area_clear() -> bool:
	return false


func more_coming() -> bool:
	return true


# ================================================================ the end

## How many quarters of his health are gone (4: he is down).
static func wounds(m: Dictionary) -> int:
	if int(m.hp) <= 0:
		return 4
	return clampi(ceili((int(m.max_hp) - int(m.hp)) / (WOUND * int(m.max_hp)) - 0.01), 0, 3)


## It is over: the lift shuts, or the picture stays on them for a moment. No
## report, no experience, nothing on the map changes. (The kills and the fight
## go on their records when the chapter is over: Veteran.come_home.)
func wrap_up(winner: String) -> void:
	b._log_msg("[b]%s[/b]" % last_word(winner))
	var won := winner == REP
	b.landing = {"how": "won" if won else "lost", "hurt": {"first": wounds(men.first), "second": wounds(men.second)}, "down": men.keys().filter(func(r): return int(men[r].hp) <= 0),
		"kills": {"first": int(men.first.get("kills", 0)), "second": int(men.second.get("kills", 0))}, "rounds": int(b.round_no), "unhurt": won and _unhurt()}
	b._refresh_ui()
	var fight: int = b._fight
	if _shown():
		var t := 2.4
		if won:
			t = b.view.prism.lift_off()
		await b.get_tree().create_timer(t).timeout
		if b._left(fight):
			return
	b.hide()
	if b.view != null:
		b.view.hide()
	b.finished.emit(PID, {}, winner)
