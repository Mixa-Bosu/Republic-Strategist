class_name SearchRescue
extends Mission
## The men of an expedition are pinned down somewhere out here (Ambush). The
## gunship can't tell where, so it lands where it's safe: two of your men and one
## of theirs get out and look. Three places on a long field, the men are at one
## of them, and there can be droids at all three. Near the right one you hear the
## shooting. Once somebody can see them they are yours to command, one of them
## bleeding, and more droids come. Then everybody has to get back to the gunship
## on foot. Who can't walk is dragged, and who is left out there is captured.
##
## battle._begin makes one when the relief it starts has a job with "search"
## (Ambush.row). fates() says what became of everyone, for Ambush.over.

const ROW := {"title": "Search and rescue", "guards": true, "quiet": true, "cols": 32, "rows": 14, "sites": [], "hills": 3, "posts": 5, "places": 3,
	"guard": "places", "zone": "left", "brief": "Objective: Find the ambushed men, bring them back to the gunship", "won": "Rescued", "lost": "Nobody rescued", "pay": {}}

const HEARD := 7.0        # tiles: from here on you hear them shooting
const SEEN := 6.0         # ... they see you, with nothing in between
const NEAR := 3.0         # ... or anyway
const EMPTY := 3.5        # this near to a place with nobody there, and it has been searched
const TIRED := 0.07       # what every round costs them until they're found, of their health
const LATE := 0.1         # ... and every turn you took to get here
const WORST := 0.4
const LOTS_AT := [1, 3]   # rounds after they're found until more droids walk in
const DRAG := 3           # tiles, for one action

## The places: what the sign says, and what lies there ([model, part, x, z, turn]).
const PLACES := [
	["Tank wreck", [["wreck_tx130", "", 0.0, 0.0, 90.0]], Vector3(-0.8, 1.5, 0.0)],
	["Crashed fighter", [["wreck_v19", "V19Hull", -0.5, 0.0, 4.0], ["rubble", "RubbleLow", 2.6, 0.9, 40.0], ["half_supply_cases", "", 2.5, -1.2, 70.0]], Vector3(0.0, 1.2, 0.0)],
	["Ruin", [["broken_wall", "BrokenWall", -1.5, -1.5, 0.0], ["broken_wall", "BrokenWallLow", 1.7, -1.5, 0.0], ["broken_wall", "BrokenWall", 2.5, 0.9, 90.0],
		["rubble", "RubbleHeap", -0.4, 0.6, 20.0], ["rubble", "RubbleLow", -2.5, 1.2, 70.0]], Vector3.ZERO]]

var job := {}
var here := 0                  # the place they are at
var found := false
var heard := false
var at_round := 0              # when they were found
var theirs: Array = []         # their units, once found
var _went := false             # somebody has left the landing zone
var _spots: Array = []         # the nodes of the three places
var _mv: MissionView


static func on(b: Node) -> bool:
	return b != null and b.mission is SearchRescue


func _init(battle: Node) -> void:
	super("clear", battle, true)
	kind = "search"
	info = ROW.duplicate(true)
	guards = true
	job = battle.relief.job


func spec() -> Dictionary:
	var s: Dictionary = info.duplicate(true)
	s.paved = false
	s.landmark = Vector2i.ZERO
	return s


func set_up() -> void:
	zone = map.get("zone", Rect2i())
	_start_foes = b.fighters(CIS).size()
	var order := range(PLACES.size())
	order.shuffle()
	for i in map.gens.size():
		gens.append({"rect": map.gens[i], "name": PLACES[order[i]][0], "what": order[i], "off": false, "dead": true})
	here = randi() % gens.size()


## All of them stand out there from the start.
func first(n: int) -> int:
	strength = n
	return n


## Their health by now, 1 = they have only just been pinned down.
func health() -> float:
	return clampf(1.0 - TIRED * (int(b.round_no) - 1) - LATE * int(job.get("late", 0)), WORST, 1.0)


# ================================================================ the search

## What your men hear and see from where they stand. (Asked after every step.)
func _look_about() -> void:
	if found:
		return
	var up: Array = b.fighters(REP)
	if up.any(func(u): return not zone.has_point(u.cell)):
		_went = true
	for i in gens.size():
		var g: Dictionary = gens[i]
		if g.off:
			continue
		for u in up:
			var far := _off(u.cell, g.rect)
			if i != here:
				if far <= EMPTY:
					g.off = true
					b._log_msg("%s: nobody here. Searched: %d/%d" % [String(g.name), searched(), gens.size()])
					_tell(true, 0.3)
					break
				continue
			if far <= HEARD and not heard:
				heard = true
				b._log_msg("[color=#ffd166]Blaster fire: %s[/color]" % String(g.name).to_lower())
				_volley(0.3)
				_say(u, "Blasters. You hear that? Over there.", 1.2)
			if _sees(u, g.rect):
				_find(u)
				return


## Tiles between him and the nearest edge of it.
func _off(c: Vector2i, r: Rect2i) -> float:
	return Vector2(c).distance_to(Vector2(c.clamp(r.position, r.end - Vector2i.ONE)))


func _sees(u: Dictionary, r: Rect2i) -> bool:
	var far := _off(u.cell, r)
	return far <= NEAR or far <= SEEN and _behind(r).slice(0, 3).any(func(c): return b.line_of_sight(u.cell, c))


func searched() -> int:
	return gens.filter(func(g): return g.off).size()


## Where they lie in cover there: the tiles round it, the ones the fewest droids
## can see first.
func _behind(r: Rect2i) -> Array:
	var foes: Array = b.fighters(CIS).filter(func(d): return _off(d.cell, r) <= 10.0)
	var at := {}
	for c in _round(r):
		if b.walkable(c):
			at[c] = foes.filter(func(d): return b.line_of_sight(d.cell, c)).size() * 10.0 + 0.1 * Vector2(c).distance_to(Vector2(r.end))
	var out := at.keys()
	out.sort_custom(func(x, y): return at[x] < at[y])
	return out


## There they are. From now on they do as you say.
func _find(by: Dictionary) -> void:
	found = true
	at_round = int(b.round_no)
	gens[here].off = true
	var r: Rect2i = gens[here].rect
	var cells := _behind(r)
	var k := health()
	var down := _who_is_down()
	for i in mini((job.pinned as Array).size(), cells.size()):
		var m: Dictionary = job.pinned[i]
		var u: Dictionary = b._make_unit(m.t, int(m.army), REP, cells[i])
		u.hp = clampi(roundi(int(u.max_hp) * k * (0.5 if m.t.get("wounded", false) or job.pinned.size() == 1 else 1.0)), 2, int(u.max_hp))
		b.units.append(u)
		theirs.append(u)
		if _shown():
			b.view.arrive(u, cells[i].clamp(r.position, r.end - Vector2i.ONE), 0.15 * i)
	b._log_msg("[color=#7dff9a]Found: %s (%s).[/color] Under your command." % [Ambush.names(Ambush.live()) if not Ambush.live().is_empty() else str(theirs.size()), String(gens[here].name).to_lower()])
	_tell(true, 0.2)
	if down >= 0 and down < theirs.size():
		_goes_down(theirs[down])
	for d in b.fighters(CIS):
		if _off(d.cell, r) <= 8.0:
			d.awake = true
			d.idle = false
	var sides := ["top", "bottom"]
	sides.shuffle()
	for i in LOTS_AT.size():
		if int(job.lots[i]) > 0:
			waves.append({"at": int(b.round_no) + int(LOTS_AT[i]), "n": int(job.lots[i]), "side": sides[i % 2]})
	var up: Array = theirs.filter(func(u): return int(u.hp) > 0)
	if not up.is_empty():
		_say(up[0], "Over here! Man down! We've got a man down!" if up.size() < theirs.size() else "Over here! I'd stopped counting on anybody!", 0.9)
	_say(by, "We've got you. The gunship's back the way we came. Can you walk?", 3.6)


## Which of them has been hit: one it doesn't kill (Downed). -1 = nobody, and a
## man on his own is only hurt.
func _who_is_down() -> int:
	var men: Array = job.pinned.map(func(m): return m.t)
	var with_medic: bool = Downed.medic(b) or Downed.medic_in(men)
	var can := range(men.size()).filter(func(i): return not Downed.kills(men[i], with_medic) and Classes.of(men[i]) != "medic")
	return can.pick_random() if men.size() > 1 and not can.is_empty() else -1


func _goes_down(u: Dictionary) -> void:
	u.hp = 0
	if _shown():
		b.view.die(u, Vector3(randf_range(-0.5, 0.5), 0.2, randf_range(-0.5, 0.5)))
	b._goes_down(u)
	u.fell = true


# ================================================================ the rounds

func new_round() -> float:
	if int(b.round_no) == 2 and not found:
		for u in b.fighters(REP):
			if u.t.get("ally", false):
				_say(u, "They're close. I can't tell you where. Three places worth a look.", 0.8)
	if heard and not found:
		_volley(0.5)
	return super()


func _arrive(w: Dictionary) -> float:
	var t := super(w)
	if not w.get("said", false) and t > 0.0:
		w.said = true
		for u in b.fighters(REP):
			if u.t.get("ally", false):
				_say(u, "More of them! Keep moving, back to the gunship!", t)
				break
	return t


## Everybody of yours who is still out there and can't get home by himself.
func lying() -> Array:
	return b.units.filter(func(u): return u.side == REP and b.lies(u) and not zone.has_point(u.cell))


## They're found and there isn't a droid left, nor any on the way: then the
## gunship can come to them after all.
func all_clear() -> bool:
	return found and b.fighters(CIS).is_empty() and waves.all(func(w): return int(w.n) <= 0)


## How many of them are in the landing zone, on their feet or not.
func aboard() -> int:
	return theirs.filter(_is_in).size()


func _is_in(u: Dictionary) -> bool:
	return String(u.get("down", {}).get("out", "")) == "lifted" or (zone.has_point(u.cell) or all_clear()) and (int(u.hp) > 0 or b.lies(u))


func result() -> String:
	_wrecks()
	if over != "":
		return over
	_look_about()
	if leaving:
		over = REP if aboard() > 0 else CIS
	elif all_clear():
		over = _outcome()
		b._log_msg("[color=#7dff9a]Area clear.[/color] Gunship: on its way to you")
	return _outcome()


func _outcome() -> String:
	if over != "":
		return over
	var up: Array = b.fighters(REP)
	if up.is_empty():
		return CIS
	if all_clear():
		return REP if aboard() > 0 else CIS
	if not found or not up.all(func(u): return zone.has_point(u.cell)) or not lying().is_empty():
		return ""
	return REP if aboard() > 0 else CIS


## With everybody who can walk back at the gunship you can go without the rest.
func can_leave() -> bool:
	var up: Array = b.fighters(REP)
	return over == "" and _went and not up.is_empty() and up.all(func(u): return zone.has_point(u.cell)) and (not found or not lying().is_empty())


func leave_words() -> Array:
	if not found:
		return super()
	var who := ", ".join(lying().filter(_held).map(func(u): return String(u.t.name)))
	return ["Lift off", "Left behind: %s. Sure?" % who, "Left behind: %s. Captured." % who]


## Would they get him, if he were left lying there? (The crew of the gunship
## won't leave without a story's man, nor the other regiment without its own.)
func _held(u: Dictionary) -> bool:
	return not u.t.get("ally", false) and not u.t.has("cast")


func last_word(winner: String) -> String:
	if winner == REP:
		return "Rescued: %d of %d" % [aboard(), (job.pinned as Array).size()]
	return "Nobody rescued" if found else "Ambushed men: not found"


func clean(winner: String) -> bool:
	return winner == REP and everybody()


func everybody() -> bool:
	return aboard() == (job.pinned as Array).size() and b.units.filter(func(u): return u.side == REP).all(func(u): return _is_in(u) or String(u.get("down", {}).get("out", "")) == "")


## Half of what the job would have paid, with all of them out.
func pay(spoils: Dictionary) -> void:
	if everybody() and (all_clear() or lying().is_empty()):
		for k in job.own.pay:
			spoils[k] = int(spoils.get(k, 0)) + int(job.own.pay[k])


## {uid: "home" | "hurt" | "dead" | "left"} for every man who was pinned down,
## and for one of yours who was left behind.
func fates() -> Dictionary:
	var out := {}
	for m in job.pinned:
		out[int(m.t.get("uid", 0))] = "left"
	for u in theirs:
		var h := "left"
		if String(u.get("down", {}).get("out", "")) == "dead":
			h = "dead"
		elif over != CIS and _outcome() != CIS and _is_in(u):
			h = "hurt" if int(u.hp) <= 0 else "home"
		out[int(u.t.get("uid", 0))] = h
	if leaving:
		for u in lying():
			if _held(u):
				out[int(u.t.get("uid", 0))] = "left"
	return out


# ================================================================ bringing them back

func options(u: Dictionary) -> Array:
	var out := []
	for m in lying():
		if b._cheb(u.cell, m.cell) > 1:
			continue
		var to := _drag_to(u, m)
		if to.x >= 0:
			out.append({"kind": "down", "who": m, "act": "drag", "to": to, "label": "Drag %s to gunship" % m.t.name, "cost": 1, "ok": true,
				"desc": "Distance: up to %d tiles, towards the gunship" % DRAG})
	return out


## The tile he backs up to with him: the nearest to the gunship, and far enough
## in for the man on the ground to be there too.
func _drag_to(u: Dictionary, m: Dictionary) -> Vector2i:
	var field: Dictionary = b._walk_field(FieldMap._cells(Rect2i(zone.position, Vector2i(1, zone.size.y))))
	var steps: Dictionary = b.reachable(u, DRAG)
	var best := Vector2i(-1, -1)
	var least := int(field.get(m.cell, 999))
	for c in steps:
		if c != m.cell and c != u.cell and int(field.get(c, 999)) < least:
			least = int(field.get(c, 999))
			best = c
	return best


# ================================================================ playing it without you

func act(u: Dictionary) -> float:
	if u.get("thing", false) or u.side == CIS or not found:
		return -1.0
	var near: Array = b.fighters(CIS).filter(func(d): return d.get("awake", true) and Vector2(d.cell).distance_to(Vector2(u.cell)) <= float(u.range) and b.line_of_sight(u.cell, d.cell))
	if not near.is_empty():
		return -1.0
	for m in lying():
		if b._cheb(u.cell, m.cell) <= 1 and _hauls(u, m):
			while int(u.ap) > 0 and int(u.hp) > 0 and not zone.has_point(m.cell):
				var to := _drag_to(u, m)
				if to.x < 0:
					break
				await b.pause(b.interact(u, {"kind": "down", "who": m, "act": "drag", "to": to, "label": "", "cost": 1, "ok": true}))
			return 0.0 if int(u.ap) <= 0 else -1.0
	return -1.0


## One man is enough for each of them: whoever is nearest to him.
func _hauls(u: Dictionary, m: Dictionary) -> bool:
	return not b.fighters(REP).any(func(o): return not is_same(o, u) and Vector2(o.cell).distance_to(Vector2(m.cell)) < Vector2(u.cell).distance_to(Vector2(m.cell)))


func pull(u: Dictionary) -> Array:
	if u.side != REP:
		return []
	if found:
		for m in lying():
			if _hauls(u, m):
				return _beside(m.cell)
		return FieldMap._cells(zone).filter(func(c): return b.walkable(c) or c == u.cell)
	if heard:
		return _round(gens[here].rect)
	var go := {}
	for g in gens:
		if not g.off and (go.is_empty() or (g.rect as Rect2i).position.x < (go.rect as Rect2i).position.x):
			go = g
	return _round(go.rect) if not go.is_empty() else []


func taste(u: Dictionary, c: Vector2i) -> float:
	if u.side != REP:
		return 0.0
	if found:
		if lying().any(func(m): return _hauls(u, m)):
			return 0.0
		return 16.0 if zone.has_point(c) else -0.9 * c.x
	return -10.0 * b.alive(CIS).filter(func(d): return b.in_sight(d) and not d.get("awake", true) and b.notices(d, u, c)).size()


# ================================================================ what you are shown

func goal_state() -> Dictionary:
	var s := super()
	var men: int = (job.pinned as Array).size()
	s.stats = []
	if not found:
		s.lines = [Mission._line("Search places", searched(), gens.size()), Mission._goal("Find the ambushed men", false), Mission._goal("Reach extraction", false)]
		s.stats.append("Ambushed: %d" % men)
		s.stats.append("Their health: %d%%" % roundi(health() * 100))
		if heard:
			s.warn = "Blaster fire: %s" % String(gens[here].name).to_lower()
		return s
	var all: Array = b.units.filter(func(u): return u.side == REP and String(u.get("down", {}).get("out", "")) != "dead")
	s.lines = [Mission._goal("Find the ambushed men", true), Mission._line("Reach extraction", all.filter(_is_in).size(), maxi(1, all.size()))]
	s.stats.append("All droids destroyed: pickup here")
	return s


func marks() -> Array:
	var got := super()
	if found:
		got.append({"kind": "zone", "rect": zone, "col": "blue", "text": "Extraction"})
		return got
	for i in gens.size():
		if not gens[i].off:
			var near: bool = heard and i == here
			got.append({"kind": "gun", "rect": gens[i].rect, "col": "red" if near else "gold", "text": String(gens[i].name) + (": blaster fire" if near else "")})
	return got


func _shown() -> bool:
	return b.animate and b.view != null


func _say(u: Dictionary, words: String, wait := 0.4) -> void:
	if _shown():
		b.hud.talk.say(u, KillTalk.id_of(u.t), words, wait)


## The shooting, from where they are.
func _volley(wait: float) -> void:
	if not _shown() or here >= _spots.size():
		return
	var at: Node3D = _spots[here]
	var t := wait
	for i in randi_range(5, 8):
		var ours := i % 3 == 0
		b.view.after(t, func(): Sfx.play_at("blaster_clone" if ours else "blaster_light", at, -7.0, 0.12))
		t += randf_range(0.09, 0.45)


# ================================================================ the picture

func dress(mv: MissionView) -> void:
	_mv = mv
	for g in gens:
		var n := Node3D.new()
		mv.add_child(n)
		n.position = mv._mid(g.rect)
		var row: Array = PLACES[g.what]
		for it in row[1]:
			var p := FieldProps.model(String(it[0]), String(it[1]), Color.WHITE)
			if p != null:
				p.position = Vector3(it[2], -0.04, it[3])
				p.rotation.y = deg_to_rad(it[4])
				n.add_child(p)
		mv.view.scar(n.position, 3.4, "scorch")
		if row[2] != Vector3.ZERO:
			mv.view.fx.smoke_over(n, row[2])
		_spots.append(n)


func solids() -> Array:
	return _spots
