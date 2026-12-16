extends Node
## The whole campaign lives here: the galaxy, your ships, buildings, credits
## and turns. Loaded as the "Game" autoload, so any script can read it.
## Saved to user://campaign.save whenever something changes.

signal changed
signal message(text: String)

const REPUBLIC := "republic"   # you
const ALLY := "ally"           # Republic worlds that aren't under your command
const CIS := "cis"
const NEUTRAL := ""

const SQUAD_COST := 150
const AI_INCOME_RATE := 0.6
const DOCK_MINUTES := 30.0       # real minutes for one tracker trooper to arrive
const INFIRMARY_MINUTES := 20.0  # real minutes to patch up one wounded trooper
const BUILDINGS := {
	"dock": {"name": "Republic Dock", "cost": 200, "about": "Troopers you add in your clone army tracker ship in here, one every %d minutes." % DOCK_MINUTES},
	"infirmary": {"name": "Infirmary", "cost": 150, "about": "Slot in one wounded trooper. They're back on their feet in %d minutes." % INFIRMARY_MINUTES},
}
const SLOT_COUNT := 5
const HOME := "anaxes"           # where you take command after the tutorial
const SAVE_PATH := "user://campaign.save"

const FACTION_NAME := {REPUBLIC: "Your command", ALLY: "Republic", CIS: "Separatists", NEUTRAL: "Unclaimed"}
const FACTION_COLOR := {
	REPUBLIC: Color("f08a24"),
	ALLY: Color("d64545"),
	CIS: Color("3d82dc"),
	NEUTRAL: Color("6b7686"),
}

const RANKS := Ranks.LIST

const SECTORS := {
	"core": "Core Worlds",
	"wild": "Wild Space",
	"colonies": "Anaxes Sector",
	"mid": "Mid Rim",
	"front": "Outer Rim Front",
	"sep": "Separatist Space",
}

## The galaxy. pos is in map units (about 1600 x 1000), links are hyperlanes.
const GALAXY := [
	{"id": "coruscant", "name": "Coruscant", "pos": Vector2(400, 450), "owner": ALLY, "income": 120, "sector": "core", "links": ["corellia", "alderaan", "anaxes", "kashyyyk"]},
	{"id": "corellia", "name": "Corellia", "pos": Vector2(320, 300), "owner": ALLY, "income": 80, "sector": "core", "links": ["kashyyyk"]},
	{"id": "alderaan", "name": "Alderaan", "pos": Vector2(290, 580), "owner": ALLY, "income": 80, "sector": "core", "links": ["kamino", "anaxes"]},
	{"id": "kamino", "name": "Kamino", "pos": Vector2(130, 840), "owner": ALLY, "income": 80, "sector": "wild", "links": ["ryloth"]},
	{"id": "anaxes", "name": "Anaxes", "pos": Vector2(620, 530), "owner": ALLY, "income": 90, "sector": "colonies", "links": ["christophsis", "ord_mantell"]},
	{"id": "christophsis", "name": "Christophsis", "pos": Vector2(790, 400), "owner": NEUTRAL, "income": 60, "sector": "colonies", "links": ["kashyyyk", "felucia", "umbara", "ord_mantell"]},
	{"id": "ord_mantell", "name": "Ord Mantell", "pos": Vector2(770, 660), "owner": NEUTRAL, "income": 50, "sector": "colonies", "links": ["ryloth", "saleucami"]},
	{"id": "kashyyyk", "name": "Kashyyyk", "pos": Vector2(620, 210), "owner": NEUTRAL, "income": 60, "sector": "mid", "links": ["felucia", "mygeeto"]},
	{"id": "felucia", "name": "Felucia", "pos": Vector2(900, 250), "owner": NEUTRAL, "income": 50, "sector": "mid", "links": ["mygeeto", "umbara"]},
	{"id": "ryloth", "name": "Ryloth", "pos": Vector2(860, 840), "owner": NEUTRAL, "income": 50, "sector": "mid", "links": ["saleucami", "utapau"]},
	{"id": "saleucami", "name": "Saleucami", "pos": Vector2(1050, 660), "owner": CIS, "income": 50, "sector": "front", "links": ["umbara", "geonosis", "utapau"]},
	{"id": "umbara", "name": "Umbara", "pos": Vector2(1080, 430), "owner": CIS, "income": 60, "sector": "front", "links": ["geonosis", "muunilinst"]},
	{"id": "mygeeto", "name": "Mygeeto", "pos": Vector2(1060, 140), "owner": CIS, "income": 70, "sector": "front", "links": ["muunilinst"]},
	{"id": "muunilinst", "name": "Muunilinst", "pos": Vector2(1270, 260), "owner": CIS, "income": 80, "sector": "sep", "links": ["raxus"]},
	{"id": "utapau", "name": "Utapau", "pos": Vector2(1220, 860), "owner": CIS, "income": 60, "sector": "sep", "links": ["geonosis"]},
	{"id": "geonosis", "name": "Geonosis", "pos": Vector2(1360, 570), "owner": CIS, "income": 100, "sector": "sep", "links": ["raxus"]},
	{"id": "raxus", "name": "Raxus", "pos": Vector2(1500, 380), "owner": CIS, "income": 100, "sector": "sep", "links": []},
]
const MIXOO_START := Vector2(560, 760)   # deep space, where the story begins

var phase := "new"           # new -> tutorial -> travel -> campaign
var turn := 1
var credits := {}
var planets := {}            # id -> Dictionary (copy of GALAXY + slots)
var armies: Array = []       # ships and garrisons, each a Dictionary
var game_over := ""          # "", REPUBLIC or CIS (the winner)
var flags := {}              # set by story scripts
var arrivals: Array = []     # tracker troopers waiting for a dock
var tracker_seen := {}       # tracker trooper id -> true (already queued or delivered)
var tracker_path := ""       # last tracker export the player linked
var _next_id := 1
var _next_uid := 1
var _save_queued := false
var _tick := 0.0


func _ready() -> void:
	randomize()
	new_campaign()
	changed.connect(queue_save)


# ================================================================ setup

func new_campaign() -> void:
	phase = "new"
	turn = 1
	game_over = ""
	flags.clear()
	arrivals.clear()
	tracker_seen.clear()
	credits = {REPUBLIC: 400, CIS: 300}
	planets.clear()
	for p in GALAXY:
		planets[p.id] = p.duplicate(true)
	# Hyperlanes go both ways.
	for pid in planets:
		for l in planets[pid].links:
			if not pid in planets[l].links:
				planets[l].links.append(pid)
	armies.clear()
	add_army(make_rescue_team(), REPUBLIC, "")
	for pid in planets:
		if planets[pid].owner == CIS:
			add_army(make_droid_army(2 if pid in ["geonosis", "raxus"] else 1 + randi() % 2), CIS, pid)
	changed.emit()


## You, the Jedi who rescued you, and the clones aboard Mixoo-1.
func make_rescue_team() -> Dictionary:
	var crew := [
		{"name": "Commander (You)", "rank": "commander", "role": "Augmented", "look": "officer", "hero": true},
		{"name": "Kaela Venn", "rank": "jedi-commander", "role": "Jedi", "look": "jedi", "hero": true},
		{"name": "Brask", "num": "CT-4471", "rank": "sergeant", "role": ""},
		{"name": "Lug", "num": "CT-2219", "rank": "private", "role": ""},
		{"name": "Pike", "num": "CT-8830", "rank": "private", "role": "Medic"},
	]
	return {"name": "Mixoo-1", "ship": "mixoo", "space_pos": MIXOO_START, "squads": [{"name": "Rescue team", "troopers": crew}]}


func make_venator() -> Dictionary:
	var squad := make_clone_squad()
	squad.name = "Anaxes Garrison"
	return {"name": "Venator Steadfast", "ship": "venator", "squads": [squad]}


func add_army(a: Dictionary, faction: String, planet_id: String = "") -> Dictionary:
	a.id = _next_id
	_next_id += 1
	a.faction = faction
	if planet_id != "" or not a.has("planet"):
		a.planet = planet_id
	a.moved = false
	if not a.has("name"):
		a.name = "Army %d" % a.id
	if not a.has("squads"):
		a.squads = []
	for s in a.squads:
		_tag(s)
	armies.append(a)
	return a


## Every trooper gets a unique uid so battles can tell look-alikes apart.
func _tag(squad: Dictionary) -> void:
	for t in squad.troopers:
		if not t.has("uid"):
			t.uid = _next_uid
			_next_uid += 1


func make_droid_army(squad_count: int) -> Dictionary:
	var squads := []
	for s in squad_count:
		var troopers := []
		for t in 3 + randi() % 2:
			troopers.append({"name": "B1-%03d" % (randi() % 1000), "rank": "private", "role": "", "droid": true})
		if randi() % 3 == 0:
			troopers.append({"name": "OOM Commander", "rank": "sergeant", "role": "", "droid": true})
		squads.append({"name": "Droid Squad %d" % (s + 1), "troopers": troopers})
	return {"name": "Droid Army", "squads": squads}


func make_clone_squad() -> Dictionary:
	var troopers := [{"name": "CT-%04d" % (1000 + randi() % 9000), "rank": "sergeant", "role": ""}]
	for i in 3:
		troopers.append({"name": "CT-%04d" % (1000 + randi() % 9000), "rank": "private", "role": ""})
	return {"name": "Reinforcements", "troopers": troopers}


# ================================================================ story steps

## After the tutorial: Mixoo-1 heads for Anaxes.
func start_travel() -> void:
	phase = "travel"
	changed.emit()


## Mixoo-1 reaches Anaxes: you take temporary command and get a Venator.
func arrive_home() -> void:
	var mixoo := mixoo_ship()
	mixoo.planet = HOME
	mixoo.erase("space_pos")
	var p: Dictionary = planets[HOME]
	p.owner = REPUBLIC
	p.slots = []
	for i in SLOT_COUNT:
		p.slots.append({"unlocked": i == 0, "kind": ""})
	add_army(make_venator(), REPUBLIC, HOME)
	phase = "campaign"
	changed.emit()


func mixoo_ship() -> Dictionary:
	for a in armies:
		if a.get("ship", "") == "mixoo":
			return a
	return {}


# ================================================================ queries

func rank_info(key: String) -> Dictionary:
	return Ranks.info(key)


func rank_order(key: String) -> int:
	return Ranks.order(key)


func armies_at(planet_id: String, faction: String = "") -> Array:
	var out := []
	if planet_id == "":
		return out
	for a in armies:
		if a.planet == planet_id and (faction == "" or a.faction == faction):
			out.append(a)
	return out


func army_size(a: Dictionary) -> int:
	var n := 0
	for s in a.squads:
		n += s.troopers.size()
	return n


func fit_count(a: Dictionary) -> int:
	var n := 0
	for s in a.squads:
		for t in s.troopers:
			if not t.get("wounded", false):
				n += 1
	return n


func army_by_id(id: int) -> Dictionary:
	for a in armies:
		if a.id == id:
			return a
	return {}


func trooper_by_uid(uid: int) -> Dictionary:
	for a in armies:
		for s in a.squads:
			for t in s.troopers:
				if t.uid == uid:
					return t
	return {}


func wounded_at(planet_id: String) -> Array:
	var out := []
	for a in armies_at(planet_id, REPUBLIC):
		for s in a.squads:
			for t in s.troopers:
				if t.get("wounded", false) and not t.get("in_infirmary", false):
					out.append(t)
	return out


func is_linked(from_id: String, to_id: String) -> bool:
	return planets.has(from_id) and to_id in planets[from_id].links


func income_of(faction: String) -> int:
	var total := 0
	for p in planets.values():
		if p.owner == faction:
			total += p.income
	return total


## Planets where both sides have troops: these need a battle.
func contested_planets() -> Array:
	var out := []
	for pid in planets:
		if not armies_at(pid, REPUBLIC).is_empty() and not armies_at(pid, CIS).is_empty():
			out.append(pid)
	return out


# ================================================================ player actions

func move_army(a: Dictionary, to_id: String) -> bool:
	if a.moved or a.planet == "" or not is_linked(a.planet, to_id) or game_over != "" or phase != "campaign":
		return false
	a.planet = to_id
	a.moved = true
	changed.emit()
	return true


func recruit(planet_id: String, faction: String = REPUBLIC) -> bool:
	if credits[faction] < SQUAD_COST or planets[planet_id].owner != faction:
		return false
	credits[faction] -= SQUAD_COST
	var here := armies_at(planet_id, faction)
	# Fresh clones board the biggest ship in orbit.
	here.sort_custom(func(x, y): return x.get("ship", "") == "venator" and y.get("ship", "") != "venator")
	var squad: Dictionary = make_clone_squad() if faction == REPUBLIC else make_droid_army(1).squads[0]
	_tag(squad)
	if here.is_empty():
		var a := add_army({"name": "Garrison", "squads": [squad]}, faction, planet_id)
		a.moved = true
	else:
		here[0].squads.append(squad)
	changed.emit()
	return true


func build(planet_id: String, slot: int, kind: String) -> bool:
	var p: Dictionary = planets[planet_id]
	if p.owner != REPUBLIC or not p.has("slots") or slot >= p.slots.size():
		return false
	var s: Dictionary = p.slots[slot]
	if not s.unlocked or s.kind != "" or credits[REPUBLIC] < BUILDINGS[kind].cost:
		return false
	credits[REPUBLIC] -= BUILDINGS[kind].cost
	p.slots[slot] = {"unlocked": true, "kind": kind}
	message.emit("%s built on %s." % [BUILDINGS[kind].name, p.name])
	_run_buildings()
	changed.emit()
	return true


## Put a wounded trooper in an infirmary bed.
func admit(planet_id: String, slot: int, uid: int) -> bool:
	var s: Dictionary = planets[planet_id].slots[slot]
	var t := trooper_by_uid(uid)
	if s.kind != "infirmary" or s.has("patient") or t.is_empty():
		return false
	t.in_infirmary = true
	s.patient = uid
	s.ready_at = _now() + INFIRMARY_MINUTES * 60.0
	changed.emit()
	return true


# ================================================================ tracker link

## Reads a tracker export. New troopers join the dock queue.
func sync_tracker(path: String) -> Dictionary:
	var result := ArmyImport.load_troopers(path)
	if not result.ok:
		return result
	tracker_path = path
	var added := 0
	for t in result.troopers:
		if tracker_seen.has(t.tracker_id):
			continue
		tracker_seen[t.tracker_id] = true
		arrivals.append(t)
		added += 1
	_run_buildings()
	changed.emit()
	return {"ok": true, "added": added, "total": result.troopers.size()}


func dock_count() -> int:
	var n := 0
	for p in planets.values():
		for s in p.get("slots", []):
			if s.kind == "dock":
				n += 1
	return n


# ================================================================ real-time buildings

func _process(delta: float) -> void:
	_tick += delta
	if _tick >= 1.0:
		_tick = 0.0
		if _run_buildings():
			changed.emit()
	if _save_queued:
		_save_queued = false
		save_game()


static func _now() -> float:
	return Time.get_unix_time_from_system()


## Docks hand out arrivals, infirmaries discharge patients. True if anything changed.
func _run_buildings() -> bool:
	var did := false
	var now := _now()
	for pid in planets:
		var p: Dictionary = planets[pid]
		if p.owner != REPUBLIC:
			continue
		for s in p.get("slots", []):
			if s.kind == "dock":
				if s.has("current") and now >= s.ready_at:
					_deliver(pid, s.current)
					s.erase("current")
					did = true
				if not s.has("current") and not arrivals.is_empty():
					s.current = arrivals.pop_front()
					s.ready_at = now + DOCK_MINUTES * 60.0
					did = true
			elif s.kind == "infirmary" and s.has("patient") and now >= s.ready_at:
				var t := trooper_by_uid(s.patient)
				if not t.is_empty():
					t.wounded = false
					t.in_infirmary = false
					message.emit("%s is back on their feet." % t.name)
				s.erase("patient")
				did = true
	return did


func _deliver(planet_id: String, t: Dictionary) -> void:
	var here := armies_at(planet_id, REPUBLIC)
	here.sort_custom(func(x, y): return x.get("ship", "") == "venator" and y.get("ship", "") != "venator")
	var squad_name: String = t.get("unit_name", "") if t.get("unit_name", "") != "" else "New arrivals"
	var army: Dictionary
	if here.is_empty():
		army = add_army({"name": "Garrison", "squads": []}, REPUBLIC, planet_id)
	else:
		army = here[0]
	var squad: Dictionary = {}
	for s in army.squads:
		if s.name == squad_name:
			squad = s
	if squad.is_empty():
		squad = {"name": squad_name, "phase": t.get("phase", ""), "troopers": []}
		army.squads.append(squad)
	squad.troopers.append(t.duplicate())
	_tag(squad)
	message.emit("%s has arrived at %s! 🚀" % [t.name, planets[planet_id].name])


func seconds_left(s: Dictionary) -> int:
	return maxi(0, int(s.get("ready_at", 0.0) - _now()))


# ================================================================ turns

## Called when the player presses End turn. Returns planets that need a battle.
func end_player_turn() -> Array:
	_run_ai()
	return contested_planets()


## Called once all battles of the turn are fought.
func finish_turn() -> void:
	_capture_planets()
	credits[REPUBLIC] += income_of(REPUBLIC)
	# The droid factories run a bit slower, so the player can keep up.
	credits[CIS] += int(income_of(CIS) * AI_INCOME_RATE)
	while credits[CIS] >= SQUAD_COST:
		var pid := _ai_weakest_world()
		if pid == "" or not recruit(pid, CIS):
			break
	for a in armies:
		a.moved = false
	turn += 1
	_check_victory()
	changed.emit()


func _capture_planets() -> void:
	for pid in planets:
		var rep := armies_at(pid, REPUBLIC)
		var cis := armies_at(pid, CIS)
		var p: Dictionary = planets[pid]
		if not rep.is_empty() and cis.is_empty() and p.owner != REPUBLIC and p.owner != ALLY:
			p.owner = REPUBLIC
			if not p.has("slots"):
				p.slots = []
				for i in SLOT_COUNT:
					p.slots.append({"unlocked": i == 0, "kind": ""})
			message.emit("%s is now under your command!" % p.name)
		elif not cis.is_empty() and rep.is_empty() and p.owner != CIS:
			p.owner = CIS
			message.emit("The Separatists took %s." % p.name)


func _check_victory() -> void:
	var owned := {REPUBLIC: 0, CIS: 0}
	for p in planets.values():
		if owned.has(p.owner):
			owned[p.owner] += 1
	var rep_armies := armies.filter(func(a): return a.faction == REPUBLIC)
	var cis_armies := armies.filter(func(a): return a.faction == CIS)
	if owned[CIS] == 0 and cis_armies.is_empty():
		game_over = REPUBLIC
	elif owned[REPUBLIC] == 0 and rep_armies.is_empty():
		game_over = CIS


func _ai_weakest_world() -> String:
	var best := ""
	var best_score := INF
	for pid in planets:
		if planets[pid].owner != CIS:
			continue
		var score := 0.0
		for a in armies_at(pid, CIS):
			score += army_size(a)
		for l in planets[pid].links:
			if planets[l].owner == REPUBLIC:
				score -= 4
		if score < best_score:
			best_score = score
			best = pid
	return best


## Simple Separatist brain: attack weak neighbours, grab empty worlds.
## It leaves allied Republic worlds alone; your sector is the front line.
func _run_ai() -> void:
	if phase != "campaign":
		return
	for a in armies.duplicate():
		if a.faction != CIS:
			continue
		var strength := army_size(a)
		var home_threat := 0
		for l in planets[a.planet].links:
			for e in armies_at(l, REPUBLIC):
				home_threat += fit_count(e)
		var options := []
		for l in planets[a.planet].links:
			var p: Dictionary = planets[l]
			if p.owner == ALLY:
				continue
			var enemy := 0
			for e in armies_at(l, REPUBLIC):
				enemy += fit_count(e)
			var value := 0.0
			if p.owner == CIS and enemy == 0:
				continue
			if enemy > 0:
				value = 10.0 + p.income / 10.0 if strength > enemy * 1.2 else -1.0
			else:
				value = 5.0 + p.income / 20.0
			options.append({"to": l, "value": value})
		var left_behind := armies_at(a.planet, CIS).size() > 1
		if home_threat > 0 and not left_behind:
			continue
		options.sort_custom(func(x, y): return x.value > y.value)
		if not options.is_empty() and options[0].value > 0 and randf() < 0.5:
			a.planet = options[0].to
			a.moved = true


# ================================================================ battles

## Apply a battle result. survivors: army id -> Array of trooper dicts still standing.
## Your troopers who fell are wounded, not lost: patch them up in an Infirmary.
## Droids that fall are scrap.
func apply_battle(planet_id: String, survivors: Dictionary, winner: String) -> void:
	for a in armies_at(planet_id):
		var alive: Array = survivors.get(a.id, [])
		var keep := {}
		for t in alive:
			keep[t.uid] = true
		if a.faction == REPUBLIC:
			for s in a.squads:
				for t in s.troopers:
					if not keep.has(t.uid):
						t.wounded = true
		else:
			for s in a.squads:
				s.troopers = s.troopers.filter(func(t): return keep.has(t.uid))
			a.squads = a.squads.filter(func(s): return not s.troopers.is_empty())
			if a.squads.is_empty():
				armies.erase(a)
				continue
		if a.faction != winner:
			_retreat(a)
	changed.emit()


## Losers fall back to a friendly neighbour, or are lost if there's none.
func _retreat(a: Dictionary) -> void:
	for l in planets[a.planet].links:
		if planets[l].owner == a.faction or (a.faction == REPUBLIC and planets[l].owner == ALLY):
			a.planet = l
			message.emit("%s fell back to %s." % [a.name, planets[l].name])
			return
	if a.faction == REPUBLIC:
		# Your ships always limp home rather than vanish.
		a.planet = HOME
		message.emit("%s limped back to %s." % [a.name, planets[HOME].name])
		return
	armies.erase(a)
	message.emit("%s was wiped out." % a.name)


## Quick dice-roll battle for players who just want to move on.
func auto_resolve(planet_id: String) -> String:
	var sides := {REPUBLIC: [], CIS: []}
	for a in armies_at(planet_id):
		for s in a.squads:
			for t in s.troopers:
				if not t.get("wounded", false):
					sides[a.faction].append({"t": t, "army": a.id, "hp": 3 + rank_info(t.rank).hp})
	while not sides[REPUBLIC].is_empty() and not sides[CIS].is_empty():
		for f in [REPUBLIC, CIS]:
			var foes: Array = sides[CIS if f == REPUBLIC else REPUBLIC]
			for u in sides[f]:
				if foes.is_empty():
					break
				var aim: int = (65 if f == REPUBLIC else 55) + rank_info(u.t.rank).bonus
				if randi() % 100 < aim - 15:
					var target: Dictionary = foes[randi() % foes.size()]
					target.hp -= 2
					if target.hp <= 0:
						foes.erase(target)
	var winner := REPUBLIC if sides[CIS].is_empty() else CIS
	var survivors := {}
	for f in sides:
		for u in sides[f]:
			if not survivors.has(u.army):
				survivors[u.army] = []
			survivors[u.army].append(u.t)
	apply_battle(planet_id, survivors, winner)
	return winner


# ================================================================ save / load

func queue_save() -> void:
	_save_queued = true


func save_game() -> void:
	if phase == "new":
		return
	var data := {
		"phase": phase, "turn": turn, "credits": credits, "planets": planets, "armies": armies,
		"game_over": game_over, "flags": flags, "arrivals": arrivals, "tracker_seen": tracker_seen,
		"tracker_path": tracker_path, "next_id": _next_id, "next_uid": _next_uid,
	}
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f:
		f.store_string(var_to_str(data))


func has_save() -> bool:
	return FileAccess.file_exists(SAVE_PATH)


func load_game() -> bool:
	if not has_save():
		return false
	var data = str_to_var(FileAccess.get_file_as_string(SAVE_PATH))
	if typeof(data) != TYPE_DICTIONARY:
		return false
	phase = data.phase
	turn = data.turn
	credits = data.credits
	planets = data.planets
	armies = data.armies
	game_over = data.game_over
	flags = data.flags
	arrivals = data.arrivals
	tracker_seen = data.tracker_seen
	tracker_path = data.tracker_path
	_next_id = data.next_id
	_next_uid = data.next_uid
	_run_buildings()
	changed.emit()
	return true
