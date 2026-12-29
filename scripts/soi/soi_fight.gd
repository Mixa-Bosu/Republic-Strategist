class_name SoiFight
extends Mission
## The three fights of Soi's story, on the ordinary field:
##   "tower"   Team A was seen: the two of them shoot their way across the yard
##             to the foot of the tower (night, two men)
##   "hold"    Team B and the last three of the 496th hold the command post,
##             droids from three sides and tanks up the streets. Team A lands
##             beside them in round TEAM_A
##   "guns"    the cannons the droids took: get both back at the same time
##
##   battle.start_soi("hold", {"men": [soldiers], "later": [soldiers], "hurt": {uid: health he lacks},
##       "tanks": n, "caught": bool})
##   ... battle.finished says "soi", and SoiFight.out holds {"what", "how": "won" | "lost",
##   "hurt": {uid: health he lacks}, "down": [uid], "fate": {uid: Downed.fate}, "kills": {uid: n},
##   "rounds", "tanks" (destroyed)}
##
## Going down follows the usual rule (Downed). Whoever was stabilised is out
## until the next part. A lost fight is played again, and counts for nobody.
## Whoever doesn't fit on the field (battle.MAX_DEPLOY) comes when there's room.

const PID := "soi"
const WORLD := "mygeeto"
const THREE := ["piton", "drift", "ash"]
const TEAM_A := 4              # the round they land beside you
const TANKS := 3

const ROWS := {
	"tower": {"title": "Tower assault", "cols": 21, "rows": 13, "sites": [{"x": [0.2, 0.62], "plans": ["guard_post", "depot", "signal_station", "relay_L"]}],
		"hills": 1, "posts": 4, "wall": "north", "zone": "docks", "guard": "zone", "zone_name": "Tower",
		"brief": "Objective: Reach the tower", "won": "Tower reached", "lost": "Team A down", "pay": {}},
	"hold": {"title": "Jygat stronghold", "cols": 24, "rows": 17, "sites": [], "hills": 0, "posts": 5, "city": "hold", "guard": "tanks", "quiet": true,
		"rounds": 8, "zone_name": "Command post", "goal": "Hold command post",
		"brief": "Objective: Hold command post", "won": "Droids pushed back", "lost": "Command post lost", "pay": {}},
	"guns": {"title": "Seized cannons", "cols": 23, "rows": 14, "sites": [{"x": [0.25, 0.66], "plans": ["guard_post", "depot", "command_post", "holding_block"]}],
		"hills": 2, "posts": 5, "guns": 2, "guard": "guns",
		"brief": "Objective: Retake both cannons", "won": "Cannons retaken", "lost": "Cannons still in enemy hands", "pay": {}},
}
## By how hard the campaign is: how many droids there are for every man of
## yours (at the start, and what walks in later), and what it does to their aim.
const HARD := {
	"acolyte": {"tower": [1.5, 0.5], "hold": [0.6, 0.8], "guns": [0.8, 0.3], "aim": -10, "tough": 2},
	"warrior": {"tower": [2.0, 0.5], "hold": [0.7, 1.1], "guns": [0.9, 0.4], "aim": -5, "tough": 1},
	"master": {"tower": [2.5, 1.0], "hold": [0.7, 1.15], "guns": [1.0, 0.45], "aim": -3, "tough": 1},
	"lord": {"tower": [3.0, 1.0], "hold": [0.8, 1.3], "guns": [1.1, 0.5], "aim": 0, "tough": 0},
}
const CAUGHT := 1.35           # ... and this many more once they know: more waves of droids if Team A was found

static var next := {}          # the fight battle._begin is about to make
static var hour := ""          # the sky over it: "" the world's own, "night" (FieldAir.at)
static var live := false
static var out := {}

var what := "tower"
var args := {}
var step := {}
var men: Array = []            # yours, and the three (units)
var later: Array = []          # Team A on its way: soldiers
var spare: Array = []          # no room for them yet
var fell := 0                  # tanks destroyed
var _said := {}


static func on(b: Node) -> bool:
	return b != null and b.mission is SoiFight


## The fight begins (battle.start_soi).
static func start(b: Node, which: String, with := {}) -> void:
	next = with.duplicate()
	next.what = which
	hour = "night" if which == "tower" else ""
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
	var all: Array = with.get("men", []).duplicate()
	if which != "tower":
		all = with.get("three", three()) + all
	var room: int = b.MAX_DEPLOY - (with.get("later", []).size() if which == "hold" else 0)
	next.spare = all.slice(room)
	next.all = all.slice(0, room)
	next.heads = all.size() + with.get("later", []).size() * 0.5
	b._begin(WORLD, WORLD, String(ROWS[which].title), next.all.map(func(t): return {"t": t, "army": -3}), droids(which, next))
	if live and which != "tower":
		b._log_msg("Landed: Mygeeto, 496th Special Environment Battalion.")


## Is a fight of his on? (FieldAir.at asks for the sky.) Any other fight ends it.
static func stop() -> void:
	live = false
	hour = ""
	next = {}


static func three() -> Array:
	return Beside.men("496")


static func _row() -> Dictionary:
	return HARD.get(Game.difficulty, HARD.warrior)


## How many of them, and of what kind.
static func droids(which: String, with: Dictionary) -> Array:
	var k: Array = _row()[which]
	var heads := float(with.heads)
	var worse := CAUGHT if with.get("caught", false) and which == "hold" else 1.0
	var n := maxi(3, roundi(heads * (float(k[0]) + float(k[1])) * worse))
	var kinds := {"tower": ["B1", "B1", "B1", "OOM", "B1", "B2", "B1", "B1"], "hold": ["OOM", "B1", "B2", "B1", "B1", "B1", "BX", "B1", "B2", "B1"],
		"guns": ["OOM", "B1", "B2", "B1", "BX", "B1", "B1", "B2", "B1", "B1"]}
	var out_ := []
	for i in n:
		var kind := String(kinds[which][i % 8 if which == "tower" else i % 10])
		if kind == "OOM" and i > 10:
			kind = "B1"
		var t := {"name": String(Beside.NAMES[kind]) % ((10 + i) if kind in ["B2", "BX"] else (100 + (i * 37) % 800)), "rank": String(Beside.RANKS.get(kind, "private")), "role": "", "droid": true, "uid": -7000 - i}
		if Beside.MODELS.has(kind):
			t.model = Beside.MODELS[kind]
		out_.append({"t": t, "army": -1})
	return out_


func _init(battle: Node) -> void:
	args = next
	what = String(args.what)
	super("hold" if what == "hold" else "clear", battle, true)
	kind = "hold" if what == "hold" else "soi_" + what
	info = ROWS[what].duplicate(true)
	guards = what != "hold"
	step = _row()
	later = (args.get("later", []) as Array).duplicate()
	spare = (args.get("spare", []) as Array).duplicate()
	known = "they know you're here"
	next = {}


func spec() -> Dictionary:
	var s: Dictionary = info.duplicate(true)
	s.paved = false
	s.landmark = Vector2i.ZERO
	s.tanks = clampi(int(args.get("tanks", TANKS)), 0, TANKS)
	return s


## How many clones the numbers are for (battle.heads).
func heads() -> int:
	return clampi(ceili(float(args.heads)), 2, 8)


func first(n: int) -> int:
	strength = n
	var k: Array = step[what]
	return clampi(roundi(n * float(k[0]) / (float(k[0]) + float(k[1]))), mini(n, 3), n)


func set_up() -> void:
	zone = map.get("zone", Rect2i())
	for u in b.units:
		if u.side == REP:
			_mine(u)
		elif not u.get("thing", false):
			u.aim = int(u.aim) + int(step.aim)
	var left: int = waiting.size()
	match what:
		"hold":
			var last := hold_for() - 2
			var sides := ["right", "top", "right", "bottom", "right", "top", "bottom"]
			for r in range(1, last + 1):
				var n := ceili(left / float(last + 1 - r))
				left -= n
				if n > 0:
					waves.append({"at": r, "n": n, "side": sides[(r - 1) % sides.size()]})
			_add_tanks()
		"tower":
			for i in left:
				waves.append({"at": 2 + i * 2, "n": 1, "side": "left" if i % 2 == 1 else "bottom"})
		"guns":
			for r in map.guns:
				guns.append({"rect": r, "name": "Cannon %d" % (guns.size() + 1), "set": -1, "blown": false})
				gens.append({"rect": r, "name": "Cannon %d" % (gens.size() + 1), "off": false, "dead": false})
			var w := ceili(left / 2.0)
			waves.append({"at": 3, "n": w, "side": ["top", "bottom"].pick_random()})
			waves.append({"at": 5, "n": left - w, "side": "right"})


## One of yours: a bit tougher than he is elsewhere, with the health he came with.
func _mine(u: Dictionary) -> void:
	u.max_hp = int(u.max_hp) + int(step.tough) + (2 if what == "tower" else 0)
	u.hp = clampi(int(u.max_hp) - int((args.get("hurt", {}) as Dictionary).get(u.t.get("uid", 0), 0)), 2, int(u.max_hp))
	men.append(u)


# ================================================================ the rounds

func new_round() -> float:
	var t := super()
	if what == "hold" and int(b.round_no) >= TEAM_A and not later.is_empty():
		t = maxf(t, _team_a())
	elif not spare.is_empty():
		t = maxf(t, _join(spare, "left"))
	return t


## They land behind the post and run in.
func _team_a() -> float:
	var who := later
	later = []
	var one: Dictionary = who[0]
	var t := _join(who, "left")
	b._log_msg("[color=#7dff9a]Team A landed[/color]")
	_say(one, "Array's down! Budge up, we're coming in!")
	if _shown():
		Sfx.play("laat_pass", -3.0)
	spare.append_array(who)        # (whoever had no room yet)
	return t


## Men of ours run in from one side, as many as there is room for.
func _join(who: Array, side: String) -> float:
	var t := 0.0
	var room: int = b.MAX_DEPLOY - b.fighters(REP).size()
	var tiles: Array = map.edges.get(side, []).filter(func(c): return b.walkable(c))
	tiles.sort_custom(func(p, q): return absi(p.y - zone.get_center().y) < absi(q.y - zone.get_center().y))
	var n := 0
	while not who.is_empty() and n < room and not tiles.is_empty():
		var at: Vector2i = tiles.pop_front()
		var u: Dictionary = b._make_unit(who.pop_front(), -3, REP, at)
		_mine(u)
		b.units.append(u)
		if _shown():
			t = maxf(t, b.view.arrive(u, at + Vector2i.LEFT * 3, n * 0.4))
		n += 1
	return t


func _shown() -> bool:
	return b.animate and b.view != null


## Nobody asks twice for the same alarm here, and nobody locks anything.
func alarm(_why := "") -> void:
	if loud:
		return
	loud = true
	for u in b.alive(CIS):
		u.awake = true
		u.idle = false


func droids_done() -> float:
	if what != "guns" and what != "tower":
		return super()
	loud = true
	var w := _next_wave()
	var t := 0.0
	if not w.is_empty() and over == "":
		t = _arrive(w)
	return t


## Radio talk over the fight: one of the men says something.
func _say(t: Dictionary, words: String, wait := 0.4) -> void:
	if not _shown():
		return
	var u: Array = men.filter(func(m): return is_same(m.t, t) and int(m.hp) > 0)
	if u.is_empty():
		return
	var talk: KillTalk = b.hud.talk
	talk._told.append({"by": u[0], "id": KillTalk.id_of(t), "words": words, "at": talk._clock + wait, "answer": false})


func _one(id: String) -> Dictionary:
	for m in men:
		if String(m.t.get("id", "")) == id and int(m.hp) > 0:
			return m.t
	return {}


## What they say as it goes on, each thing once.
func _talk() -> void:
	if not _shown():
		return
	var now := int(b.round_no)
	var lines := {
		"hold": [["h1", now == 1, "piton", "Here they come. Nobody fires till I do."], ["h2", now == 2 and tanks.any(func(t): return int(t.hp) > 0), "drift", "Tanks. I count %d. Watch the red ground." % tanks.filter(func(t): return int(t.hp) > 0).size()],
			["h3", now == 3, "ash", "Keep your heads down! I'm running out of bandages!"], ["h6", now == 6, "piton", "They're thinning out. Hold on to it!"]],
		"guns": [["g1", now == 1, "drift", "Two of our own cannons, and tin all over them. Rude."], ["g2", gens.any(func(g): return g.off), "piton", "That's one back! Stay on it, or they'll have it again."]],
	}
	for l in lines.get(what, []):
		if l[1] and not _said.has(l[0]):
			_said[l[0]] = true
			var t := _one(l[2])
			if not t.is_empty():
				_say(t, l[3], 1.2)


# ================================================================ who has won

func _outcome() -> String:
	if over != "":
		return over
	var up: Array = b.fighters(REP)
	if up.is_empty() and later.is_empty():
		return CIS
	if b.fighters(CIS).is_empty() and not more_coming() and not tanks.any(func(t): return int(t.hp) > 0):
		return REP                 # (nobody left to stop them)
	match what:
		"tower":
			return REP if up.all(func(u): return zone.has_point(u.cell)) else ""
		"guns":
			return REP if gens.all(func(g): return g.off) else ""
	return ""


func result() -> String:
	_wrecks()
	_talk()
	fell = tanks.filter(func(t): return int(t.hp) <= 0).size()
	return _outcome()


func _switch(i: int, off: bool, _dead := false, _wrecked := false) -> void:
	gens[i].off = off
	_tell(off)
	if _shown():
		_paint_gun(i, off)


# ================================================================ what your men can do

func options(u: Dictionary) -> Array:
	if what != "guns":
		return super(u)
	var got := []
	for i in gens.size():
		var g: Dictionary = gens[i]
		if g.off or not _by_gun(u.cell, g) or over != "":
			continue
		var held_by: Array = b.fighters(CIS).filter(func(d): return _by_gun(d.cell, g))
		got.append({"kind": "mission", "i": i, "act": "take", "label": "Retake %s" % String(g.name).to_lower(), "cost": 1, "ok": held_by.is_empty(), "cell": _nearest_cell(u.cell, g.rect),
			"desc": "Goal: both cannons at the same time\nRisk: droids can take it back", "why": "Droids beside it"})
	return got


func use(u: Dictionary, opt: Dictionary) -> float:
	if String(opt.act) != "take":
		return super(u, opt)
	b._log_msg("[color=#7dff9a]%s retook %s.[/color]" % [u.t.name, String(gens[opt.i].name).to_lower()])
	_switch(opt.i, true)
	return 0.3 if b.animate else 0.0


# ================================================================ playing it without you

func act(u: Dictionary) -> float:
	if u.get("thing", false):
		return 0.0
	if what != "guns":
		return await super(u)
	if u.side == REP:
		return await _take_act(u)
	return await _back_act(u)


## To the nearest cannon that isn't ours, and on to it.
func _take_act(u: Dictionary) -> float:
	var steps: Dictionary = b.reachable(u, int(u.move))
	steps[u.cell] = 0
	var best := Vector2i(-1, -1)
	for g in gens:
		if g.off or b.fighters(CIS).any(func(d): return _by_gun(d.cell, g)):
			continue
		for c in steps:
			if _by_gun(c, g) and (best.x < 0 or int(steps[c]) < int(steps[best])):
				best = c
	if best.x < 0 or int(u.ap) < (1 if best == u.cell else 2):
		return -1.0
	if best != u.cell:
		await b.pause(b.move_unit(u, best))
		if u.hp <= 0:
			return 0.0
	var pick: Array = options(u).filter(func(o): return o.ok)
	if pick.is_empty():
		return -1.0
	await b.pause(b.interact(u, pick[0]))
	return -1.0 if int(u.ap) > 0 and over == "" else 0.0


## Theirs: back to a cannon nobody of ours stands beside.
func _back_act(u: Dictionary) -> float:
	if u.get("turret", false):
		return -1.0
	for i in gens.size():
		var g: Dictionary = gens[i]
		if not g.off or _watched(g):
			continue
		var steps: Dictionary = b.reachable(u, int(u.move))
		steps[u.cell] = 0
		var best := Vector2i(-1, -1)
		for c in steps:
			if _by_gun(c, g) and (best.x < 0 or int(steps[c]) < int(steps[best])):
				best = c
		if best.x < 0:
			continue
		if best != u.cell:
			await b.pause(b.move_unit(u, best))
		if u.hp <= 0 or not _by_gun(u.cell, g):
			return 0.0
		u.ap = 0
		b._log_msg("[color=#ff6060]%s took %s back[/color]" % [u.t.name, String(g.name).to_lower()])
		_switch(i, false)
		return 0.5 if b.animate else 0.0
	return -1.0


func pull(u: Dictionary) -> Array:
	match what:
		"tower":
			return FieldMap._cells(zone).filter(func(c): return b.walkable(c)) if u.side == REP else []
		"guns":
			var got := []
			for g in gens:
				if u.side == REP and (not g.off or not _watched(g)) or u.side == CIS and g.off and not _watched(g):
					got.append_array(_round(g.rect))
			return got
	return super(u)


func taste(u: Dictionary, c: Vector2i) -> float:
	match what:
		"tower":
			return 24.0 if u.side == REP and zone.has_point(c) else 0.0
		"guns":
			return 14.0 if u.side == REP and gens.any(func(g): return g.off and _by_gun(c, g) and not b.fighters(REP).any(func(o): return not is_same(o, u) and _by_gun(o.cell, g))) else 0.0
	return super(u, c)


# ================================================================ what you are shown

func goal_state() -> Dictionary:
	var s := super()
	match what:
		"tower":
			var up: Array = b.fighters(REP)
			s.lines = [Mission._line("Reach the tower", up.filter(func(u): return zone.has_point(u.cell)).size(), maxi(1, up.size()))]
		"guns":
			s.lines = [Mission._line("Retake cannons", gens.filter(func(g): return g.off).size(), gens.size())]
		"hold":
			if not tanks.is_empty():
				var l := Mission._line("Optional: Destroy tanks", tanks.filter(func(t): return int(t.hp) <= 0).size(), tanks.size())
				l.extra = true
				s.lines.append(l)
			if not later.is_empty():
				s.stats.append("Team A: round %d" % TEAM_A)
	if not spare.is_empty():
		s.stats.append("Reserves: %d" % spare.size())
	return s


func marks() -> Array:
	var got := super()
	match what:
		"tower":
			got.append({"kind": "zone", "rect": zone, "col": "blue", "text": "Tower"})
		"guns":
			for g in gens:
				got.append({"kind": "gun", "rect": g.rect, "col": "blue" if g.off else "gold", "text": String(g.name)})
	return got


func can_leave() -> bool:
	return false


func _stays() -> bool:
	return false


func pay(_spoils: Dictionary) -> void:
	pass


# ================================================================ the picture

var _mv: MissionView
const OURS := Color("6fd0ff")
const THEIRS := Color("ff4a38")

## What only stands here (MissionView.build).
func dress(mv: MissionView) -> void:
	_mv = mv
	match what:
		"tower":
			var foot: Vector3 = mv._mid(map.landmark)
			foot.y = mv.view.cell_pos((map.landmark as Rect2i).get_center()).y
			SoiKit.tower_foot(mv, foot, -PI * 0.5)
			mv.view.after(0.05, _wears_key)
		"hold":
			mv.city.post_state(CAPTURE, CAPTURE)
			_dummies(mv)
		"guns":
			for i in gens.size():
				_paint_gun(i, false)


## Whoever had the shutdown key still has it on his belt.
func _wears_key() -> void:
	var two := Soi.team("a")
	for u in men:
		if not two.is_empty() and int(u.t.get("uid", -1)) == int(two[0].get("uid", -2)) and b.view.fighter(u) != null:
			SoiKey.new().on_belt(b.view.fighter(u).rig)


## The ring of light round a cannon: whose it is.
func _paint_gun(i: int, ours: bool) -> void:
	if _mv == null or i >= _mv._guns.size():
		return
	var g: Dictionary = _mv._guns[i]
	if not g.has("ring"):
		var ring := MeshInstance3D.new()
		var tor := TorusMesh.new()
		tor.inner_radius = 1.52
		tor.outer_radius = 1.6
		tor.rings = 40
		tor.ring_segments = 6
		ring.mesh = tor
		ring.position.y = 0.34
		ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		(g.node as Node3D).add_child(ring)
		g.ring = ring
	(g.ring as MeshInstance3D).material_override = Models.glow(OURS if ours else THEIRS, 2.4)


## Piton's army: helmets on poles behind the barricades, all round the square.
func _dummies(mv: MissionView) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 496
	var got := 0
	for c in FieldMap._cells((zone as Rect2i).grow(4)):
		if got >= 9 or c.x < 1 or c.y < 1 or c.x >= b.cols - 1 or c.y >= b.rows - 1 or b.grid[c.x][c.y] != FieldMap.CRATE or zone.has_point(c):
			continue
		if map.tanks.any(func(t): return (t.rect as Rect2i).grow(1).has_point(c)) or rng.randf() < 0.3:
			continue
		var d := SoiKit.dummy(mv, rng)
		d.position = mv.view.cell_pos(c) + Vector3(rng.randf_range(-0.3, 0.1), 0.0, rng.randf_range(-0.3, 0.3))
		d.rotation.y = PI * 0.5 + rng.randf_range(-0.6, 0.6)
		got += 1


# ================================================================ the end

## No report and nothing on the map: how they are goes back to SoiRun.
func wrap_up(winner: String) -> void:
	b._log_msg("[b]%s[/b]" % last_word(winner))
	b._bleed_sweep(true)
	b._bleed_stops()
	var won := winner == REP
	out = {"what": what, "how": "won" if won else "lost", "hurt": {}, "down": [], "fate": {}, "kills": {}, "rounds": int(b.round_no), "tanks": fell,
		"foes": b.units.filter(func(u): return u.side == CIS and not u.get("turret", false) and not u.get("thing", false) and int(u.hp) <= 0).size()}
	for u in men:
		var id: Variant = u.t.get("uid", 0)
		out.hurt[id] = maxi(0, int(u.max_hp) - maxi(0, int(u.hp)))
		out.kills[id] = int(u.get("kills", 0))
		out.fate[id] = Downed.fate(u)
		if int(u.hp) <= 0:
			out.down.append(id)
	b._refresh_ui()
	var fight: int = b._fight
	if _shown():
		if won:
			b.view.cheer(b.units)
			if what == "hold":
				b.view.look_at_place(_mv._mid(zone), 17.0, 30.0)
		else:
			b.view.gloat(b.units)
		await b.get_tree().create_timer(2.6 if won else 2.2).timeout
		if b._left(fight):
			return
	stop()
	b.hide()
	if b.view != null:
		b.view.hide()
	b.finished.emit(PID, {}, winner)
