extends Node
## The whole campaign lives here: planets, armies, credits and turns.
## Loaded as the "Game" autoload, so any script can read it.

signal changed
signal message(text: String)

const REPUBLIC := "republic"
const CIS := "cis"
const NEUTRAL := ""

const SQUAD_COST := 150
const START_CREDITS := 300
const AI_INCOME_RATE := 0.6

const FACTION_NAME := {REPUBLIC: "Republic", CIS: "Separatists", NEUTRAL: "Neutral"}
const FACTION_COLOR := {
	REPUBLIC: Color("d64545"),
	CIS: Color("3d82dc"),
	NEUTRAL: Color("6b7686"),
}

const RANKS := Ranks.LIST

## Starting galaxy. pos is in map pixels, links are hyperlanes.
const START_PLANETS := [
	{"id": "coruscant", "name": "Coruscant", "pos": Vector2(250, 330), "owner": REPUBLIC, "income": 100, "links": ["kamino", "christophsis", "kashyyyk"]},
	{"id": "kamino", "name": "Kamino", "pos": Vector2(140, 520), "owner": REPUBLIC, "income": 80, "links": ["coruscant", "ryloth"]},
	{"id": "kashyyyk", "name": "Kashyyyk", "pos": Vector2(330, 150), "owner": NEUTRAL, "income": 50, "links": ["coruscant", "felucia", "mygeeto"]},
	{"id": "christophsis", "name": "Christophsis", "pos": Vector2(470, 380), "owner": NEUTRAL, "income": 60, "links": ["coruscant", "felucia", "ryloth", "umbara"]},
	{"id": "ryloth", "name": "Ryloth", "pos": Vector2(410, 590), "owner": NEUTRAL, "income": 50, "links": ["kamino", "christophsis", "utapau"]},
	{"id": "felucia", "name": "Felucia", "pos": Vector2(640, 220), "owner": NEUTRAL, "income": 50, "links": ["kashyyyk", "christophsis", "geonosis"]},
	{"id": "mygeeto", "name": "Mygeeto", "pos": Vector2(720, 90), "owner": CIS, "income": 70, "links": ["kashyyyk", "geonosis"]},
	{"id": "umbara", "name": "Umbara", "pos": Vector2(720, 470), "owner": CIS, "income": 60, "links": ["christophsis", "utapau", "geonosis"]},
	{"id": "utapau", "name": "Utapau", "pos": Vector2(660, 640), "owner": CIS, "income": 60, "links": ["ryloth", "umbara"]},
	{"id": "geonosis", "name": "Geonosis", "pos": Vector2(920, 300), "owner": CIS, "income": 100, "links": ["felucia", "mygeeto", "umbara"]},
]

var turn := 1
var credits := {}
var planets := {}            # id -> Dictionary
var armies: Array = []       # Array of Dictionary
var game_over := ""          # "", REPUBLIC or CIS (the winner)
var army_source := "Sample army"
var flags := {}              # set by story scripts, e.g. flags["opening"]
var _next_id := 1
var _next_uid := 1


func _ready() -> void:
	randomize()
	new_campaign()


# ---------------------------------------------------------------- setup

func new_campaign(player_armies: Array = []) -> void:
	turn = 1
	game_over = ""
	flags.clear()
	credits = {REPUBLIC: START_CREDITS, CIS: START_CREDITS}
	planets.clear()
	for p in START_PLANETS:
		planets[p.id] = p.duplicate(true)
	armies.clear()
	if player_armies.is_empty():
		player_armies = ArmyImport.load_file("res://data/sample_army.json").armies
	# Spread the player's armies over Republic worlds, biggest first.
	var homes := ["coruscant", "kamino"]
	for i in player_armies.size():
		var a: Dictionary = player_armies[i]
		a.planet = homes[i % homes.size()]
		add_army(a, REPUBLIC)
	# Separatist garrisons.
	for pid in ["geonosis", "umbara", "mygeeto", "utapau"]:
		add_army(make_droid_army(1 + randi() % 2), CIS, pid)
	add_army(make_droid_army(1), CIS, "geonosis")
	changed.emit()


func add_army(a: Dictionary, faction: String, planet_id: String = "") -> Dictionary:
	a.id = _next_id
	_next_id += 1
	a.faction = faction
	if planet_id != "":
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
		t.uid = _next_uid
		_next_uid += 1


func make_droid_army(squad_count: int) -> Dictionary:
	var squads := []
	for s in squad_count:
		var troopers := []
		var size := 3 + randi() % 2
		for t in size:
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


# ---------------------------------------------------------------- queries

func rank_info(key: String) -> Dictionary:
	return Ranks.info(key)


func rank_order(key: String) -> int:
	return Ranks.order(key)


func armies_at(planet_id: String, faction: String = "") -> Array:
	var out := []
	for a in armies:
		if a.planet == planet_id and (faction == "" or a.faction == faction):
			out.append(a)
	return out


func army_size(a: Dictionary) -> int:
	var n := 0
	for s in a.squads:
		n += s.troopers.size()
	return n


func army_by_id(id: int) -> Dictionary:
	for a in armies:
		if a.id == id:
			return a
	return {}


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


# ---------------------------------------------------------------- player actions

func move_army(a: Dictionary, to_id: String) -> bool:
	if a.moved or not is_linked(a.planet, to_id) or game_over != "":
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
	var squad: Dictionary = make_clone_squad() if faction == REPUBLIC else make_droid_army(1).squads[0]
	if here.is_empty():
		var a := add_army({"name": "Garrison", "squads": [squad]}, faction, planet_id)
		a.moved = true
	else:
		_tag(squad)
		here[0].squads.append(squad)
	changed.emit()
	return true


## Merge every army of one side on a planet into the first one.
func merge_armies(planet_id: String, faction: String) -> void:
	var here := armies_at(planet_id, faction)
	for i in range(1, here.size()):
		here[0].squads.append_array(here[i].squads)
		armies.erase(here[i])
	changed.emit()


# ---------------------------------------------------------------- turns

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
	# The AI spends its credits on its most threatened world.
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
		if not rep.is_empty() and cis.is_empty() and p.owner != REPUBLIC:
			p.owner = REPUBLIC
			message.emit("%s is now Republic space!" % p.name)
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
		# Worlds next to the Republic matter more.
		for l in planets[pid].links:
			if planets[l].owner == REPUBLIC:
				score -= 4
		if score < best_score:
			best_score = score
			best = pid
	return best


## Simple Separatist brain: attack weak neighbours, grab empty worlds.
func _run_ai() -> void:
	for a in armies.duplicate():
		if a.faction != CIS:
			continue
		var strength := army_size(a)
		var home_threat := 0
		for l in planets[a.planet].links:
			for e in armies_at(l, REPUBLIC):
				home_threat += army_size(e)
		var options := []
		for l in planets[a.planet].links:
			var enemy := 0
			for e in armies_at(l, REPUBLIC):
				enemy += army_size(e)
			var p: Dictionary = planets[l]
			var value := 0.0
			if p.owner == CIS and enemy == 0:
				continue
			if enemy > 0:
				value = 10.0 + p.income / 10.0 if strength > enemy * 1.2 else -1.0
			else:
				value = 5.0 + p.income / 20.0
			options.append({"to": l, "value": value})
		# Stay home if the garrison would be left open to a big attack.
		var left_behind := armies_at(a.planet, CIS).size() > 1
		if home_threat > 0 and not left_behind:
			continue
		options.sort_custom(func(x, y): return x.value > y.value)
		if not options.is_empty() and options[0].value > 0 and randf() < 0.7:
			a.planet = options[0].to
			a.moved = true


# ---------------------------------------------------------------- battles

## Apply a battle result. survivors: army id -> Array of surviving trooper dicts.
func apply_battle(planet_id: String, survivors: Dictionary, winner: String) -> void:
	for a in armies_at(planet_id):
		var alive: Array = survivors.get(a.id, [])
		var keep := {}
		for t in alive:
			keep[t.uid] = true
		for s in a.squads:
			s.troopers = s.troopers.filter(func(t): return keep.has(t.uid))
		a.squads = a.squads.filter(func(s): return not s.troopers.is_empty())
		if a.squads.is_empty() or a.faction != winner:
			if a.squads.is_empty():
				armies.erase(a)
			else:
				_retreat(a)
	merge_armies(planet_id, winner)
	changed.emit()


## Losers fall back to a friendly neighbour, or are wiped out if there's none.
func _retreat(a: Dictionary) -> void:
	for l in planets[a.planet].links:
		if planets[l].owner == a.faction:
			a.planet = l
			message.emit("%s fell back to %s." % [a.name, planets[l].name])
			return
	armies.erase(a)
	message.emit("%s was wiped out." % a.name)


## Quick dice-roll battle for players who just want to move on.
func auto_resolve(planet_id: String) -> String:
	var sides := {REPUBLIC: [], CIS: []}
	for a in armies_at(planet_id):
		for s in a.squads:
			for t in s.troopers:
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
