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
const AI_INCOME_RATE := 0.45
const DOCK_MINUTES := 30.0       # real minutes for one tracker trooper to arrive
const INFIRMARY_MINUTES := 20.0  # real minutes to patch up one wounded trooper
const BUILDINGS := {
	"dock": {"name": "Republic Dock", "cost": 200, "about": "Troopers you add in your clone army tracker ship in here, one every %d minutes." % DOCK_MINUTES},
	"infirmary": {"name": "Infirmary", "cost": 150, "about": "Slot in one wounded trooper. They're back on their feet in %d minutes." % INFIRMARY_MINUTES},
	"factory": {"name": "Ship Factory", "cost": 300, "about": "Builds ARC-170 starfighters: one every %d turns, up to %d per factory. They fly cover in battles." % [FACTORY_TURNS, FACTORY_MAX]},
}
const FACTORY_TURNS := 4
const FACTORY_MAX := 6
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

## Pacing: the war is meant to take a few hours, so things take turns.
const CAPTURE_TURNS := {NEUTRAL: 2, CIS: 3, ALLY: 3, REPUBLIC: 3}   # turns to secure a world
const LANE_SPEED := 200.0        # map units a fleet covers per turn
const ROUTE_SPEED := 320.0       # faster along the big hyperspace routes
const AI_FIRST_OP := 6           # turn the Separatists start their first offensive
const AI_OP_GAP := [7, 11]       # turns between offensives (shrinks as the war goes on)
const AI_STAGING_TURNS := 3      # turns they mass troops before launching

const MIXOO_START := Vector2(140, 330)   # deep space near Anaxes, where the story begins

var phase := "new"           # new -> tutorial -> travel -> campaign
var turn := 1
var credits := {}
var planets := {}            # id -> Dictionary (copy of Galaxy.PLANETS + links, slots, siege)
var ai_op := {}              # the Separatist offensive being planned, see _run_ai
var ai_next_op := AI_FIRST_OP
var intel: Array = []        # recent intel reports, newest first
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
	credits = {REPUBLIC: 400, CIS: 200}
	planets.clear()
	for p in Galaxy.PLANETS:
		var d: Dictionary = p.duplicate(true)
		d.links = []
		d.region = Galaxy.region_of(p.pos)
		planets[p.id] = d
	for l in Galaxy.lanes():
		planets[l[0]].links.append(l[1])
		planets[l[1]].links.append(l[0])
	ai_op = {}
	ai_next_op = AI_FIRST_OP
	intel.clear()
	armies.clear()
	add_army(make_rescue_team(), REPUBLIC, "")
	for pid in planets:
		if planets[pid].owner == CIS:
			add_army(make_droid_army(3 if pid in Galaxy.CAPITALS else 1 + randi() % 2), CIS, pid)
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
		if a.planet == planet_id and not in_transit(a) and (faction == "" or a.faction == faction):
			out.append(a)
	return out


func in_transit(a: Dictionary) -> bool:
	return not a.get("path", []).is_empty()


## Turns to fly one hyperlane.
func lane_turns(from_id: String, to_id: String) -> int:
	var d: float = planets[from_id].pos.distance_to(planets[to_id].pos)
	var speed := ROUTE_SPEED if Galaxy.route_of(from_id, to_id) != "" else LANE_SPEED
	return maxi(1, ceili(d / speed))


## Fastest way between two worlds: {"path": [next, ..., to], "turns": n}.
func find_route(from_id: String, to_id: String) -> Dictionary:
	if from_id == to_id or not planets.has(from_id) or not planets.has(to_id):
		return {"path": [], "turns": 0}
	var dist := {from_id: 0}
	var prev := {}
	var open := [from_id]
	while not open.is_empty():
		open.sort_custom(func(x, y): return dist[x] < dist[y])
		var cur: String = open.pop_front()
		if cur == to_id:
			break
		for l in planets[cur].links:
			var nd: int = dist[cur] + lane_turns(cur, l)
			if not dist.has(l) or nd < dist[l]:
				dist[l] = nd
				prev[l] = cur
				if not l in open:
					open.append(l)
	if not dist.has(to_id):
		return {"path": [], "turns": 0}
	var path := [to_id]
	while prev[path[0]] != from_id:
		path.push_front(prev[path[0]])
	return {"path": path, "turns": dist[to_id]}


## Total turns left until a moving army arrives.
func eta(a: Dictionary) -> int:
	var path: Array = a.get("path", [])
	if path.is_empty():
		return 0
	var n: int = a.get("hop", 1)
	for i in path.size() - 1:
		n += lane_turns(path[i], path[i + 1])
	return n


## Where a moving army is between two worlds: {"from", "to", "t"} (t = 0..1).
func transit_pos(a: Dictionary) -> Dictionary:
	var path: Array = a.get("path", [])
	if path.is_empty():
		return {}
	var total := lane_turns(a.planet, path[0])
	var done: float = total - a.get("hop", total)
	return {"from": a.planet, "to": path[0], "t": clampf(done / float(total), 0.0, 1.0)}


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

## Send an army towards any world. It flies lane by lane, a few turns each.
## Mid-lane it finishes the lane it's on first.
func move_army(a: Dictionary, to_id: String) -> bool:
	if a.planet == "" or game_over != "" or phase != "campaign":
		return false
	var path: Array = a.get("path", [])
	if not path.is_empty() and path[0] == to_id:
		a.path = [to_id]
		changed.emit()
		return true
	var start: String = path[0] if not path.is_empty() else a.planet
	var r := find_route(start, to_id)
	if start == to_id:
		r = {"path": []}
	elif r.path.is_empty():
		return false
	if path.is_empty():
		if r.path.is_empty():
			return false
		a.path = r.path
		a.hop = lane_turns(a.planet, r.path[0])
	else:
		a.path = [path[0]] + r.path
	changed.emit()
	return true


func cancel_move(a: Dictionary) -> void:
	var path: Array = a.get("path", [])
	if path.is_empty():
		return
	# Still in orbit (hasn't started the lane yet): just stay.
	if a.get("hop", 0) == lane_turns(a.planet, path[0]):
		a.path = []
	else:
		a.path = [path[0]]
	changed.emit()


## Fleets move one turn along their lanes. Hitting an enemy stops them.
func _advance_fleets() -> void:
	for a in armies:
		var path: Array = a.get("path", [])
		if path.is_empty():
			continue
		a.hop = a.get("hop", 1) - 1
		if a.hop > 0:
			continue
		a.planet = path.pop_front()
		var foe := CIS if a.faction == REPUBLIC else REPUBLIC
		var blocked := not armies_at(a.planet, foe).is_empty()
		if blocked and not path.is_empty():
			path.clear()
			if a.faction == REPUBLIC:
				message.emit("%s was stopped by droids at %s!" % [a.name, planets[a.planet].name])
		if not path.is_empty():
			a.hop = lane_turns(a.planet, path[0])
		elif a.faction == REPUBLIC:
			message.emit("%s arrived at %s." % [a.name, planets[a.planet].name])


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
	_advance_fleets()
	return contested_planets()


## Called once all battles of the turn are fought.
func finish_turn() -> void:
	_update_sieges()
	_run_factories()
	credits[REPUBLIC] += income_of(REPUBLIC)
	# The droid factories run slower, so the player can keep up.
	credits[CIS] += int(income_of(CIS) * AI_INCOME_RATE)
	_ai_recruit()
	turn += 1
	_check_victory()
	changed.emit()


## Ship factories turn out ARC-170s every few turns. (More ship types later.)
func _run_factories() -> void:
	for pid in planets:
		var p: Dictionary = planets[pid]
		if p.owner != REPUBLIC:
			continue
		for s in p.get("slots", []):
			if s.kind != "factory":
				continue
			s.progress = int(s.get("progress", 0)) + 1
			if s.progress >= FACTORY_TURNS and int(s.get("built", 0)) < FACTORY_MAX:
				s.progress = 0
				s.built = int(s.get("built", 0)) + 1
				message.emit("A new ARC-170 squadron rolled out at %s." % p.name)


## ARC-170s parked at a world (built by its factories).
func fighters_at(pid: String) -> int:
	var n := 0
	if not planets.has(pid):
		return 0
	for s in planets[pid].get("slots", []):
		if s.kind == "factory":
			n += int(s.get("built", 0))
	return n


func fighters_total() -> int:
	var n := 0
	for pid in planets:
		if planets[pid].owner == REPUBLIC:
			n += fighters_at(pid)
	return n


## A world changes hands after an army holds it alone for a few turns.
func _update_sieges() -> void:
	for pid in planets:
		var p: Dictionary = planets[pid]
		var rep := armies_at(pid, REPUBLIC)
		var cis := armies_at(pid, CIS)
		var holder := ""
		if not rep.is_empty() and cis.is_empty() and p.owner != REPUBLIC and p.owner != ALLY:
			holder = REPUBLIC
		elif not cis.is_empty() and rep.is_empty() and p.owner != CIS:
			# The Separatists leave the Core alone: your sector is the front line.
			if p.owner != ALLY:
				holder = CIS
		if holder == "":
			p.erase("siege")
			continue
		var sg: Dictionary = p.get("siege", {})
		if sg.get("by", "") != holder:
			sg = {"by": holder, "turns": 0}
		sg.turns += 1
		var need: int = CAPTURE_TURNS.get(p.owner, 3)
		if sg.turns < need:
			p.siege = sg
			if holder == REPUBLIC:
				message.emit("Securing %s: %d/%d turns." % [p.name, sg.turns, need])
			continue
		p.erase("siege")
		p.owner = holder
		if holder == REPUBLIC:
			if not p.has("slots"):
				p.slots = []
				for i in SLOT_COUNT:
					p.slots.append({"unlocked": i == 0, "kind": ""})
			message.emit("%s is now under your command!" % p.name)
		else:
			_report("The Separatists took %s." % p.name)


func _check_victory() -> void:
	var caps_left := 0
	for c in Galaxy.CAPITALS:
		if planets[c].owner == CIS:
			caps_left += 1
	var mine := 0
	for p in planets.values():
		if p.owner == REPUBLIC:
			mine += 1
	if caps_left == 0:
		game_over = REPUBLIC
	elif mine == 0 and phase == "campaign":
		game_over = CIS


func capitals_left() -> int:
	var n := 0
	for c in Galaxy.CAPITALS:
		if planets[c].owner == CIS:
			n += 1
	return n


func _report(text: String) -> void:
	intel.push_front({"turn": turn, "text": text})
	Sfx.play("alert", -6.0)
	if intel.size() > 12:
		intel.resize(12)
	message.emit(text)


# ================================================================ Separatist AI

## The Separatists don't grab everything at once. Every so often they plan an
## offensive: pick a target next to their space, mass droids on a world next to
## it for a few turns (you get intel on this), then launch. Otherwise their
## garrisons sit tight and reinforce worlds you threaten.
func _run_ai() -> void:
	if phase != "campaign":
		return
	if ai_op.is_empty():
		if turn >= ai_next_op:
			_plan_offensive()
		return
	var target: Dictionary = planets[ai_op.target]
	if target.owner == CIS:
		_end_op()
		return
	if turn < ai_op.launch:
		return
	# Launch: everything at the staging world flies, except one squad that
	# stays behind as garrison.
	var stage: String = ai_op.staging
	var squads := []
	for a in armies_at(stage, CIS):
		squads.append_array(a.squads)
		armies.erase(a)
	if squads.size() > 1:
		add_army({"name": "Droid Garrison", "squads": [squads.pop_back()]}, CIS, stage)
	if not squads.is_empty():
		var fleet := add_army({"name": "Separatist Fleet", "squads": squads}, CIS, stage)
		fleet.path = [ai_op.target]
		fleet.hop = lane_turns(stage, ai_op.target)
		_report("Separatist fleet launched from %s towards %s! ETA %s." % [
			planets[stage].name, target.name, _turns(fleet.hop)])
	_end_op()


func _plan_offensive() -> void:
	var options := []
	for pid in planets:
		var p: Dictionary = planets[pid]
		if p.owner == CIS or p.owner == ALLY:
			continue
		for l in p.links:
			if planets[l].owner != CIS:
				continue
			var value: float = p.income / 10.0 + randf() * 3.0
			if p.owner == REPUBLIC:
				# Early on they pick on the unclaimed worlds; later they come for you.
				value += 4.0 if turn > 20 else -2.0
			var defenders := 0
			for a in armies_at(pid, REPUBLIC):
				defenders += fit_count(a)
			value -= defenders * 0.5
			options.append({"target": pid, "staging": l, "value": value})
	if options.is_empty():
		ai_next_op = turn + 5
		return
	options.sort_custom(func(x, y): return x.value > y.value)
	var pick: Dictionary = options[0]
	ai_op = {"target": pick.target, "staging": pick.staging, "launch": turn + AI_STAGING_TURNS}
	_report("Intel: droids are massing at %s. They look to be eyeing %s." % [
		planets[pick.staging].name, planets[pick.target].name])


func _end_op() -> void:
	ai_op = {}
	var gap_min: int = maxi(4, AI_OP_GAP[0] - turn / 15)
	var gap_max: int = maxi(gap_min + 1, AI_OP_GAP[1] - turn / 15)
	ai_next_op = turn + randi_range(gap_min, gap_max)


## Droid factories: reinforce the staging world, then worlds you threaten.
func _ai_recruit() -> void:
	var guard := 0
	while credits[CIS] >= SQUAD_COST and guard < 6:
		guard += 1
		var pid := ""
		if not ai_op.is_empty() and planets[ai_op.staging].owner == CIS:
			pid = ai_op.staging
		else:
			pid = _ai_weakest_world()
		if pid == "" or not recruit(pid, CIS):
			break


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
		# Fleets heading here count as a threat too.
		for a in armies:
			if a.faction == REPUBLIC and a.get("path", []).has(pid):
				score -= 6
		if pid in Galaxy.CAPITALS:
			score -= 1
		if score < best_score:
			best_score = score
			best = pid
	return best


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
	a.path = []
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
		"ai_op": ai_op, "ai_next_op": ai_next_op, "intel": intel, "version": 2,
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
	if typeof(data) != TYPE_DICTIONARY or data.get("version", 1) < 2:
		return false   # saves from before the big galaxy don't fit the new map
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
	ai_op = data.get("ai_op", {})
	ai_next_op = data.get("ai_next_op", AI_FIRST_OP)
	intel = data.get("intel", [])
	_run_buildings()
	changed.emit()
	return true


static func _turns(n: int) -> String:
	return "1 turn" if n == 1 else "%d turns" % n
