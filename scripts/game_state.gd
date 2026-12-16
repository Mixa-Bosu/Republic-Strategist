extends Node
## The whole campaign lives here: the galaxy, your ships, buildings, credits
## and turns. Loaded as the "Game" autoload, so any script can read it.
## Saved to user://campaign.save whenever something changes.

signal changed
signal message(text: String)

const REPUBLIC := "republic"   # you
const ALLY := "ally"           # Republic worlds that aren't under your command
const CIS := "cis"
const HUTT := "hutt"             # the Hutt cartels: rich, heavily guarded, rarely expand
const NEUTRAL := ""

const SQUAD_COST := 150
const AI_INCOME_RATE := 0.45
const DOCK_MINUTES := 30.0       # real minutes for one tracker trooper to arrive
const INFIRMARY_MINUTES := 20.0  # real minutes to patch up one wounded trooper
const BUILDINGS := {
	"dock": {"name": "Republic Dock", "cost": 200, "about": "Troopers you add in your clone army tracker ship in here, one every %d minutes." % DOCK_MINUTES},
	"infirmary": {"name": "Infirmary", "cost": 150, "about": "Slot in one wounded trooper. They're back on their feet in %d minutes." % INFIRMARY_MINUTES},
	"factory": {"name": "Ship Factory", "cost": 300, "about": "Builds ARC-170 starfighters: one every 2 hours, up to %d per factory. They fly cover in battles." % FACTORY_MAX},
}
const FACTORY_TURNS := 4
const FACTORY_MAX := 6
const SLOT_COUNT := 5
const HOME := "anaxes"           # where you take command after the tutorial
const SAVE_PATH := "user://campaign.save"

const FACTION_NAME := {REPUBLIC: "Your command", ALLY: "Republic", CIS: "Separatists", HUTT: "Hutt Cartels", NEUTRAL: "Unclaimed"}
const FACTION_COLOR := {
	REPUBLIC: Color("f08a24"),
	ALLY: Color("d64545"),
	CIS: Color("3d82dc"),
	HUTT: Color("a36cd6"),
	NEUTRAL: Color("6b7686"),
}

const RANKS := Ranks.LIST

## Pacing: the war is meant to take a few hours, so things take turns.
const CAPTURE_TURNS := {NEUTRAL: 2, CIS: 3, ALLY: 3, REPUBLIC: 3}   # turns to secure a world
const LANE_SPEED := 200.0        # map units a fleet covers per turn
const ROUTE_SPEED := 320.0       # faster along the big hyperspace routes
const AI_FIRST_OP := 9           # war steps (10 min each) before the first offensive
const AI_OP_GAP := [18, 30]      # steps between offensives: 3-5 hours (shrinks as the war goes on)
const AI_STAGING_TURNS := 6      # steps they mass troops before launching (1 hour of warning)

const MIXOO_START := Vector2(140, 330)   # deep space near Anaxes, where the story begins

# Real time, Clash of Clans style: the war runs on the clock, also while the
# game is closed. One "tick" moves fleets one step and lets the Separatists
# plan; credits come in every 30 minutes.
const TICK_SECONDS := 600.0          # 10 real minutes per war step
const INCOME_SECONDS := 1800.0       # credits every 30 minutes
const MAX_CATCHUP_DAYS := 30.0       # longest absence that is simulated
const PAUSE_COOLDOWN := 7.0 * 86400.0  # one pause a week
const HUTT_GARRISON := 6             # squads guarding each Hutt world
const HUTT_EXPAND_CHANCE := 0.004    # per tick: they almost never expand
const PROMO_LADDER := ["cadet", "private", "lance", "corporal", "sergeant", "warrant", "2lt", "lieutenant", "captain"]
const GENERALS := [
	{"id": "dorn", "name": "General Kalvex Dorn", "home": "geonosis"},
	{"id": "tx94", "name": "Tactical Droid TX-94", "home": "muunilinst"},
	{"id": "vell", "name": "Admiral Rhazz Vell", "home": "serenno"},
	{"id": "sabrax", "name": "Overseer Sabrax", "home": "mustafar"},
]
const GENERAL_BOUNTY := 400
const LOAN_JEDI := [
	{"name": "Jedi Master Oren Talvi", "rank": "jedi-general"},
	{"name": "Jedi Knight Sela Marr", "rank": "jedi-commander"},
	{"name": "Jedi Knight Dov Kesh", "rank": "jedi-commander"},
]
const JEDI_LOAN_SECONDS := 2.0 * 86400.0   # the Council wants them back after 2 days
const STANDING_NAMES := ["Stranger", "Known face", "Trusted", "Partner"]
const HOME_SIEGE_STEPS := 18         # steps to take your home world (3 hours, online only)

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
var json_led := false        # campaign started from a tracker export: your LEGO army only
var next_tick_at := 0.0      # real (unix) time of the next war step
var next_income_at := 0.0    # real time of the next credit drop
var pause_from := 0.0        # pause started (0 = not paused)
var pause_until := 0.0       # pause ends
var pause_ready_at := 0.0    # when the next pause can be used
var hyperdrive := 1.0        # fleet speed multiplier (station upgrade)
var hold := false            # main.gd holds the clock while a battle is being fought
var away := {}               # what happened while you were away (filled by catch_up)
var _quiet := false          # no alert sounds while catching up
var promotions: Array = []   # {name, num, from, to, at}: copy these into your tracker
var last_drop_day := ""      # local date of the last daily supply drop
var drop_streak := 0
var generals_down := {}      # general id -> true once beaten
var standing := 0            # reputation with the station traders
var bounties := {}           # station id -> {target, reward, taken}

signal contact(planet_ids: Array)   # live: your troops met the enemy somewhere


func _ready() -> void:
	randomize()
	new_campaign()
	changed.connect(queue_save)


# ================================================================ setup

func new_campaign(from_tracker: bool = false) -> void:
	phase = "new"
	json_led = from_tracker
	hyperdrive = 1.0
	pause_from = 0.0
	pause_until = 0.0
	pause_ready_at = 0.0
	away = {}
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
	for st in Galaxy.STATIONS:
		var a: Vector2 = planets[st.a].pos
		var b: Vector2 = planets[st.b].pos
		var mid := (a + b) * 0.5 + (b - a).orthogonal().normalized() * 18.0
		planets[st.id] = {"id": st.id, "name": st.name, "pos": mid, "owner": NEUTRAL, "income": 0,
			"kind": "station", "links": [st.a, st.b], "region": Galaxy.region_of(mid)}
		planets[st.a].links.append(st.id)
		planets[st.b].links.append(st.id)
	ai_op = {}
	ai_next_op = AI_FIRST_OP
	intel.clear()
	armies.clear()
	add_army(make_rescue_team(), REPUBLIC, "")
	for pid in planets:
		if planets[pid].owner == CIS:
			add_army(make_droid_army(3 if pid in Galaxy.CAPITALS else 1 + randi() % 2), CIS, pid)
		elif planets[pid].owner == HUTT:
			add_army(make_hutt_army(HUTT_GARRISON), HUTT, pid)
	promotions.clear()
	generals_down.clear()
	bounties.clear()
	standing = 0
	last_drop_day = ""
	drop_streak = 0
	for g in GENERALS:
		var here := armies_at(g.home, CIS)
		if here.is_empty():
			continue
		var staff := {"name": "%s's staff" % g.name, "troopers": [
			{"name": g.name, "rank": "commander", "role": "", "droid": true, "boss": true, "general": g.id},
			{"name": "Super Battle Droid", "rank": "corporal", "role": "", "droid": true},
			{"name": "Super Battle Droid", "rank": "corporal", "role": "", "droid": true}]}
		here[0].squads.append(staff)
		_tag(staff)
	changed.emit()


## Hutt cartel guards: lots of them, and tougher than droids.
func make_hutt_army(squad_count: int) -> Dictionary:
	var squads := []
	for s in squad_count:
		var troopers := []
		for t in 4:
			troopers.append({"name": ["Weequay Enforcer", "Gamorrean Guard", "Nikto Gunner", "Cartel Droid"][t], "rank": "corporal" if t == 0 else "private", "role": "", "droid": true, "hutt": true})
		squads.append({"name": "Cartel Guard %d" % (s + 1), "troopers": troopers})
	return {"name": "Hutt Cartel Guard", "squads": squads}


## Is this world a space station (a shop for small ships)?
func is_station(pid: String) -> bool:
	return planets.has(pid) and planets[pid].get("kind", "") == "station"


## Small ships can dock at stations; Venators can't.
static func is_small_ship(a: Dictionary) -> bool:
	return a.get("ship", "") in ["mixoo", "frigate"]


## Factions you fight: everyone who isn't the Republic.
static func hostile(faction: String) -> bool:
	return faction == CIS or faction == HUTT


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
	p.defence = 2       # Anaxes' shipyard guns: your home doesn't fall to the first raid
	p.slots = []
	for i in SLOT_COUNT:
		p.slots.append({"unlocked": i == 0, "kind": ""})
	var ven := make_venator()
	if json_led:
		var det := _starting_detachment()
		if not det.is_empty():
			ven.squads = [det]
	add_army(ven, REPUBLIC, HOME)
	phase = "campaign"
	var now := _now()
	next_tick_at = now + TICK_SECONDS
	next_income_at = now + INCOME_SECONDS
	changed.emit()


## JSON-led start: one random Detachment from your tracker with at least 4
## troopers boards the Venator. (Biggest unit if none has 4.) They count as
## delivered, so they don't queue at the docks again.
func _starting_detachment() -> Dictionary:
	if tracker_path == "":
		return {}
	var r := ArmyImport.load_troopers(tracker_path)
	if not r.ok:
		return {}
	var by_unit := {}
	for t in r.troopers:
		var uid: String = t.get("unit_id", "")
		if uid == "":
			continue
		if not by_unit.has(uid):
			by_unit[uid] = []
		by_unit[uid].append(t)
	var picks := []
	var biggest := ""
	for uid in by_unit:
		var level: String = str(r.units.get(uid, {}).get("level", "")).to_lower()
		if by_unit[uid].size() >= 4 and (level.contains("detachment") or level.contains("squad")):
			picks.append(uid)
		if biggest == "" or by_unit[uid].size() > by_unit[biggest].size():
			biggest = uid
	var pick: String = picks[randi() % picks.size()] if not picks.is_empty() else biggest
	if pick == "":
		return {}
	var troopers := []
	for t in by_unit[pick]:
		tracker_seen[t.tracker_id] = true
		arrivals = arrivals.filter(func(x): return x.tracker_id != t.tracker_id)
		troopers.append(t.duplicate())
	troopers.sort_custom(func(x, y): return Ranks.order(x.rank) < Ranks.order(y.rank))
	return {"name": str(r.units.get(pick, {}).get("name", "Detachment")), "troopers": troopers}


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


## Lane steps for one of your ships (the hyperdrive tune-up speeds them up).
func ship_lane_turns(a: Dictionary, from_id: String, to_id: String) -> int:
	var n := lane_turns(from_id, to_id)
	if a.get("faction", "") == REPUBLIC and hyperdrive > 1.0:
		n = maxi(1, ceili(n / hyperdrive))
	return n


## Fastest way between two worlds: {"path": [next, ..., to], "turns": n}.
func find_route(from_id: String, to_id: String, small: bool = true) -> Dictionary:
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
			if is_station(l) and not small:
				continue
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
		n += ship_lane_turns(a, path[i], path[i + 1])
	return n


## Real seconds until a moving army arrives.
func eta_seconds(a: Dictionary) -> float:
	var n := eta(a)
	if n <= 0:
		return 0.0
	return maxf(0.0, next_tick_at - _now()) + (n - 1) * TICK_SECONDS


## "12 min", "2 h 10 min", "3 days".
static func duration_text(sec: float) -> String:
	sec = maxf(0.0, sec)
	if sec < 60.0:
		return "<1 min"
	var m := int(sec / 60.0)
	if m < 60:
		return "%d min" % m
	var h := m / 60
	if h < 48:
		return "%d h %d min" % [h, m % 60] if m % 60 != 0 else "%d h" % h
	return "%d days" % (h / 24)


## Where a moving army is between two worlds: {"from", "to", "t"} (t = 0..1).
func transit_pos(a: Dictionary) -> Dictionary:
	var path: Array = a.get("path", [])
	if path.is_empty():
		return {}
	var total := ship_lane_turns(a, a.planet, path[0])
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
		if not armies_at(pid, REPUBLIC).is_empty() and not enemies_at(pid).is_empty():
			out.append(pid)
	return out


## Separatist and Hutt forces at a world.
func enemies_at(pid: String) -> Array:
	return armies_at(pid).filter(func(a): return hostile(a.faction))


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
	if is_station(to_id) and not is_small_ship(a):
		message.emit("Only small ships can dock at %s." % planets[to_id].name)
		return false
	var start: String = path[0] if not path.is_empty() else a.planet
	var r := find_route(start, to_id, is_small_ship(a))
	if start == to_id:
		r = {"path": []}
	elif r.path.is_empty():
		return false
	if path.is_empty():
		if r.path.is_empty():
			return false
		a.path = r.path
		a.hop = ship_lane_turns(a, a.planet, r.path[0])
	else:
		a.path = [path[0]] + r.path
	changed.emit()
	return true


func cancel_move(a: Dictionary) -> void:
	var path: Array = a.get("path", [])
	if path.is_empty():
		return
	# Still in orbit (hasn't started the lane yet): just stay.
	if a.get("hop", 0) == ship_lane_turns(a, a.planet, path[0]):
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
		var blocked := not enemies_at(a.planet).is_empty() if a.faction == REPUBLIC else not armies_at(a.planet, REPUBLIC).is_empty()
		if blocked and not path.is_empty():
			path.clear()
			if a.faction == REPUBLIC:
				message.emit("%s was stopped by droids at %s!" % [a.name, planets[a.planet].name])
		if not path.is_empty():
			a.hop = ship_lane_turns(a, a.planet, path[0])
		elif a.faction == REPUBLIC:
			message.emit("%s arrived at %s." % [a.name, planets[a.planet].name])


func recruit(planet_id: String, faction: String = REPUBLIC) -> bool:
	if faction == REPUBLIC and json_led:
		return false   # JSON-led: your army is your real LEGO clones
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
	# Refresh pictures (and names) of troopers you already have.
	var by_id := {}
	for t in result.troopers:
		by_id[t.tracker_id] = t
	for ar in armies:
		for sq in ar.squads:
			for t in sq.troopers:
				if t.has("tracker_id") and by_id.has(t.tracker_id) and by_id[t.tracker_id].has("pic"):
					t.pic = by_id[t.tracker_id].pic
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
		catch_up(false)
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
					s.current = _pick_arrival()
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


## Who ships in next: random, but detachment troopers are favoured, most of
## all ones whose detachment already has clones in the field (fill it up).
func _pick_arrival() -> Dictionary:
	var in_field := {}
	for a in armies:
		if a.faction != REPUBLIC:
			continue
		for sq in a.squads:
			if not sq.troopers.is_empty():
				in_field[sq.name] = true
	var weights := []
	var total := 0.0
	for t in arrivals:
		var w := 1.0
		var level: String = t.get("unit_level", "")
		var det: bool = level.contains("detachment") or level.contains("squad")
		if det:
			w = 3.0
		if t.get("unit_name", "") != "" and in_field.has(t.unit_name):
			w = 10.0 if det else 4.0
		weights.append(w)
		total += w
	var roll := randf() * total
	for i in arrivals.size():
		roll -= weights[i]
		if roll <= 0.0:
			return arrivals.pop_at(i)
	return arrivals.pop_back()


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


# ================================================================ the clock

func is_paused() -> bool:
	return pause_from > 0.0


func can_pause() -> bool:
	return not is_paused() and _now() >= pause_ready_at and phase == "campaign" and game_over == ""


## Freeze the war for hours. Usable once a week; the week starts when the
## pause ends, so no new pause builds up while you're paused.
func pause(hours: float) -> bool:
	if not can_pause() or hours <= 0.0:
		return false
	pause_from = _now()
	pause_until = pause_from + hours * 3600.0
	message.emit("War paused for %s." % duration_text(hours * 3600.0))
	changed.emit()
	return true


func end_pause() -> void:
	if is_paused():
		pause_until = minf(pause_until, _now())
		_settle_pause(_now())
		changed.emit()


## Once a pause is over, push the clock on by however long it lasted.
func _settle_pause(now: float) -> void:
	if not is_paused() or now < pause_until:
		return
	var length := pause_until - pause_from
	next_tick_at += length
	next_income_at += length
	for p in planets.values():
		for sl in p.get("slots", []):
			if sl.has("ready_at"):
				sl.ready_at += length
	pause_ready_at = pause_until + PAUSE_COOLDOWN
	pause_from = 0.0
	pause_until = 0.0
	message.emit("The war is back on.")


func seconds_to_income() -> float:
	return maxf(0.0, next_income_at - _now())


## Runs every war step and credit drop that is due. offline = the game was
## closed (or you're catching up): every fight is auto-resolved and a summary
## lands in `away`. Live: when your troops meet the enemy the clock holds and
## `contact` fires so you can fight it yourself.
func catch_up(offline: bool) -> void:
	if phase != "campaign" or game_over != "" or hold:
		return
	var now := _now()
	_settle_pause(now)
	if is_paused():
		return
	var oldest := now - MAX_CATCHUP_DAYS * 86400.0
	if next_tick_at < oldest:
		next_tick_at = oldest
	if next_income_at < oldest:
		next_income_at = oldest
	var steps := 0
	_quiet = offline
	if offline:
		away = {"since": now - maxf(0.0, now - minf(next_tick_at, next_income_at)), "taken": [], "lost": [],
			"won": 0, "fought": 0, "credits": 0, "promoted": promotions.size()}
	var drop := daily_drop()
	if not drop.is_empty():
		if offline:
			away.drop = drop
		else:
			message.emit("📦 Daily supply drop: +%d credits (day %d streak)." % [drop.gain, drop.streak])
	while game_over == "" and (next_tick_at <= now or next_income_at <= now):
		if next_income_at <= next_tick_at:
			_income_step(offline)
			next_income_at += INCOME_SECONDS
			continue
		next_tick_at += TICK_SECONDS
		steps += 1
		var fights := _war_step()
		if fights.is_empty():
			continue
		if offline:
			for pid in fights:
				var w := auto_resolve(pid)
				away.fought += 1
				if w == REPUBLIC:
					away.won += 1
		else:
			hold = true
			contact.emit(fights)
			break
	_quiet = false
	if offline and planets.has(HOME):
		# Back online: you get at least an hour to save your home world.
		var hs: Dictionary = planets[HOME].get("siege", {})
		if not hs.is_empty():
			hs.turns = mini(hs.turns, HOME_SIEGE_STEPS - 6)
			away["home_siege"] = true
	if offline:
		away.promoted = promotions.size() - int(away.get("promoted", 0))
	if steps > 0 or offline:
		changed.emit()


## One war step: sieges settle, the Separatists (and rarely the Hutts) act,
## fleets move. Returns worlds where your troops meet the enemy.
func _war_step() -> Array:
	_update_sieges()
	_siege_trouble()
	_run_ai()
	_run_hutts()
	_advance_fleets()
	turn += 1
	_check_victory()
	return contested_planets()


func _income_step(offline: bool) -> void:
	var gain := income_of(REPUBLIC)
	credits[REPUBLIC] += gain
	# The droid factories run slower, so you can keep up.
	credits[CIS] += int(income_of(CIS) * AI_INCOME_RATE)
	_run_factories()
	_ai_recruit()
	_end_jedi_loans()
	if offline and away.has("credits"):
		away.credits += gain
	elif not offline:
		message.emit("+%d credits from your worlds." % gain)


## Let a live battle finish, then the clock runs on (catching up anything due).
func release_hold() -> void:
	hold = false
	catch_up(false)


## The Hutts sit tight. Very rarely they lean on an unclaimed neighbour.
func _run_hutts() -> void:
	if randf() > HUTT_EXPAND_CHANCE:
		return
	var options := []
	for pid in planets:
		if planets[pid].owner != HUTT:
			continue
		for l in planets[pid].links:
			if planets[l].owner == NEUTRAL and not is_station(l) and armies_at(l).is_empty():
				options.append([pid, l])
	if options.is_empty():
		return
	var pick: Array = options[randi() % options.size()]
	var here := armies_at(pick[0], HUTT)
	if here.is_empty() or here[0].squads.size() < 3:
		return
	var squad: Dictionary = here[0].squads.pop_back()
	var a := add_army({"name": "Hutt Enforcers", "squads": [squad]}, HUTT, pick[0])
	a.path = [pick[1]]
	a.hop = lane_turns(pick[0], pick[1])
	_report("The Hutts are moving on %s." % planets[pick[1]].name)


## Who's winning: share of the galaxy's income each side holds.
func progress() -> Dictionary:
	var out := {REPUBLIC: 0.0, CIS: 0.0, HUTT: 0.0, NEUTRAL: 0.0}
	var total := 0.0
	for p in planets.values():
		if p.get("kind", "") == "station":
			continue
		var f: String = p.owner
		if f == ALLY:
			f = REPUBLIC
		out[f] = out.get(f, 0.0) + p.income
		total += p.income
	for k in out:
		out[k] = out[k] / maxf(1.0, total)
	return out


# ================================================================ stations

## Your small ship docked at this station, or {}.
func docked_ship(station_id: String) -> Dictionary:
	for a in armies_at(station_id, REPUBLIC):
		if is_small_ship(a):
			return a
	return {}


func buy(station_id: String, item_id: String) -> String:
	var ship := docked_ship(station_id)
	if ship.is_empty():
		return "Dock a small ship here first."
	var item: Dictionary = {}
	for it in Galaxy.SHOP:
		if it.id == item_id:
			item = it
	if item.is_empty() or credits[REPUBLIC] < item.cost:
		return "Not enough credits."
	if standing < int(item.get("standing", 0)):
		return "The traders don't know you well enough yet. Run their bounties."
	var text := ""
	match item_id:
		"bacta":
			var n := 0
			for sq in ship.squads:
				for t in sq.troopers:
					if t.get("wounded", false):
						t.wounded = false
						n += 1
			if n == 0:
				return "Nobody aboard needs bacta."
			text = "%d troopers patched up with bacta." % n
		"slicer":
			if ai_op.is_empty():
				_plan_offensive()
				if ai_op.is_empty():
					return "The slicer found nothing worth paying for."
				text = "Slicer intel: they're going for %s." % planets[ai_op.target].name
			else:
				text = "Slicer intel: droids massing at %s, target %s, launch in %s." % [
					planets[ai_op.staging].name, planets[ai_op.target].name,
					duration_text(maxi(0, ai_op.launch - turn) * TICK_SECONDS)]
		"armour":
			var n := 0
			for sq in ship.squads:
				for t in sq.troopers:
					if not t.get("hero", false) and int(t.get("armour", 0)) == 0:
						t.armour = 1
						n += 1
			if n == 0:
				return "Everyone aboard already wears it."
			text = "%d troopers fitted with prototype armour (+1 health)." % n
		"hyperdrive":
			if hyperdrive > 1.0:
				return "Your hyperdrives are already tuned."
			hyperdrive = 1.25
			text = "Hyperdrives tuned: your ships fly 25% faster."
		"turbolaser", "shield":
			var pid := _closest_owned(station_id)
			if pid == "":
				return "You don't hold any worlds to defend."
			planets[pid].defence = int(planets[pid].get("defence", 0)) + (1 if item_id == "turbolaser" else 2)
			text = "%s installed on %s (defence %d)." % [item.name, planets[pid].name, planets[pid].defence]
	credits[REPUBLIC] -= item.cost
	message.emit(text)
	changed.emit()
	return text


func _closest_owned(from_id: String) -> String:
	var best := ""
	var best_d := INF
	for pid in planets:
		if planets[pid].owner != REPUBLIC:
			continue
		var d: float = planets[pid].pos.distance_to(planets[from_id].pos)
		if d < best_d:
			best_d = d
			best = pid
	return best


## How hard a world hits back: bought defences plus Venators in orbit.
func defence_of(pid: String) -> int:
	var n := int(planets[pid].get("defence", 0))
	for a in armies_at(pid, REPUBLIC):
		if a.get("ship", "") == "venator":
			n += 1
	return n


## Only one detachment fights at a time: the one with the most fit troopers.
func field_squad(pid: String) -> Dictionary:
	var best := {}
	var best_n := 0
	for a in armies_at(pid, REPUBLIC):
		for sq in a.squads:
			var n := 0
			for t in sq.troopers:
				if not t.get("wounded", false):
					n += 1
			if n > best_n:
				best_n = n
				best = {"army": a, "squad": sq}
	return best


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
## War steps a side must hold a world alone to take it.
func siege_need(pid: String) -> int:
	var p: Dictionary = planets[pid]
	if pid == HOME and p.owner == REPUBLIC:
		return HOME_SIEGE_STEPS
	if p.owner == HUTT:
		return 6
	return CAPTURE_TURNS.get(p.owner, 3)


## Real seconds until your troops take this world, or -1 if they aren't on it.
## Counts from the next war step, so it ticks down live.
func capture_seconds_left(pid: String) -> float:
	var p: Dictionary = planets.get(pid, {})
	if p.is_empty() or p.get("kind", "") == "station" or p.owner == REPUBLIC or p.owner == ALLY:
		return -1.0
	if armies_at(pid, REPUBLIC).is_empty():
		return -1.0
	var sg: Dictionary = p.get("siege", {})
	var done: int = sg.turns if sg.get("by", "") == REPUBLIC else 0
	var to_next := maxf(0.0, next_tick_at - _now())
	if is_paused():
		to_next = maxf(0.0, next_tick_at - pause_from)
	return to_next + maxf(0.0, siege_need(pid) - done - 1) * TICK_SECONDS


## Seconds until an enemy siege takes this world (-1 if none).
func enemy_siege_seconds_left(pid: String) -> float:
	var sg: Dictionary = planets[pid].get("siege", {})
	if sg.is_empty() or sg.by == REPUBLIC:
		return -1.0
	return maxf(0.0, next_tick_at - _now()) + maxf(0.0, siege_need(pid) - sg.turns - 1) * TICK_SECONDS


static func clock_text(sec: float) -> String:
	if sec < 3600.0:
		return "%d:%02d" % [int(sec) / 60, int(sec) % 60]
	return duration_text(sec)


## While you're taking a world it can still bite back: droid holdouts crawl
## out of hiding, or the neighbours send a counter-attack.
func _siege_trouble() -> void:
	for pid in planets:
		var p: Dictionary = planets[pid]
		if p.get("kind", "") == "station" or p.owner == REPUBLIC or p.owner == ALLY:
			continue
		var sg: Dictionary = p.get("siege", {})
		if sg.get("by", "") != REPUBLIC or not enemies_at(pid).is_empty():
			continue
		if p.owner == HUTT:
			if randf() < 0.18:
				add_army(make_hutt_army(1), HUTT, pid)
				_report("Hutt cartel thugs hit your troops on %s!" % p.name)
			continue
		if p.owner == CIS and randf() < 0.15:
			var a := add_army(make_droid_army(1), CIS, pid)
			a.name = "Droid Holdouts"
			_report("Droid holdouts ambush your troops on %s!" % p.name)
			continue
		if randf() < 0.10:
			for l in p.links:
				if is_station(l) or planets[l].owner != CIS:
					continue
				var here := armies_at(l, CIS)
				if here.is_empty() or here[0].squads.size() < 2:
					continue
				var squad: Dictionary = here[0].squads.pop_back()
				var c := add_army({"name": "Counter-attack", "squads": [squad]}, CIS, l)
				c.path = [pid]
				c.hop = lane_turns(l, pid)
				_report("Droids from %s are counter-attacking %s!" % [planets[l].name, p.name])
				break


func _update_sieges() -> void:
	for pid in planets:
		var p: Dictionary = planets[pid]
		if p.get("kind", "") == "station":
			continue
		var rep := armies_at(pid, REPUBLIC)
		var foes := enemies_at(pid)
		var holder := ""
		if not rep.is_empty() and foes.is_empty() and p.owner != REPUBLIC and p.owner != ALLY:
			holder = REPUBLIC
		elif not foes.is_empty() and rep.is_empty() and p.owner != foes[0].faction:
			# The Separatists leave the Core alone: your sector is the front line.
			# A world one side holds can't be taken while the other side guards it.
			var f: String = foes[0].faction
			var guarded := false
			for a in foes:
				if a.faction != f:
					guarded = true
			if p.owner != ALLY and not guarded:
				holder = f
		if holder == "":
			# Fighting on the ground pauses a siege; it only ends when the
			# besiegers are gone.
			if rep.is_empty() or foes.is_empty() or p.get("siege", {}).get("by", "") == "":
				p.erase("siege")
			continue
		var sg: Dictionary = p.get("siege", {})
		if sg.get("by", "") != holder:
			sg = {"by": holder, "turns": 0}
		sg.turns += 1
		var need := siege_need(pid)
		if pid == HOME and p.owner == REPUBLIC:
			# Anaxes is a fortress: 3 hours of siege, and it never falls while
			# you're away. The garrison holds out until you log back in.
			if _quiet:
				sg.turns = mini(sg.turns, need - 1)
		if sg.turns < need:
			p.siege = sg
			if holder == REPUBLIC:
				message.emit("Securing %s: %s to go." % [p.name, duration_text(capture_seconds_left(pid))])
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
			_report("The %s took %s." % [FACTION_NAME[holder], p.name])
			if away.has("taken") and holder == CIS:
				away.taken.append(p.name)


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
	intel.push_front({"turn": turn, "at": _now(), "text": text})
	if not _quiet:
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
		_maybe_general_leads(fleet)
		fleet.path = [ai_op.target]
		fleet.hop = lane_turns(stage, ai_op.target)
		_report("Separatist fleet launched from %s towards %s! ETA %s." % [
			planets[stage].name, target.name, _turns(fleet.hop)])
	_end_op()


func _plan_offensive() -> void:
	var options := []
	for pid in planets:
		var p: Dictionary = planets[pid]
		if p.owner == CIS or p.owner == ALLY or p.owner == HUTT or p.get("kind", "") == "station":
			continue
		for l in p.links:
			if planets[l].owner != CIS:
				continue
			var value: float = p.income / 10.0 + randf() * 3.0
			if p.owner == REPUBLIC:
				# Early on they pick on the unclaimed worlds; later they come for you.
				value += 4.0 if turn > 72 else -2.0
			var defenders := 0
			for a in armies_at(pid, REPUBLIC):
				defenders += fit_count(a)
			value -= defenders * 0.5
			options.append({"target": pid, "staging": l, "value": value})
	if options.is_empty():
		ai_next_op = turn + 12
		return
	options.sort_custom(func(x, y): return x.value > y.value)
	var pick: Dictionary = options[0]
	ai_op = {"target": pick.target, "staging": pick.staging, "launch": turn + AI_STAGING_TURNS}
	_report("Intel: droids are massing at %s. They look to be eyeing %s." % [
		planets[pick.staging].name, planets[pick.target].name])


func _end_op() -> void:
	ai_op = {}
	# One step shorter per day of war, never under 2 hours.
	var gap_min: int = maxi(12, AI_OP_GAP[0] - turn / 144)
	var gap_max: int = maxi(gap_min + 4, AI_OP_GAP[1] - turn / 144)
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
				for t in s.troopers:
					if t.get("boss", false) and not keep.has(t.uid):
						_general_down(t)
				s.troopers = s.troopers.filter(func(t): return keep.has(t.uid))
			a.squads = a.squads.filter(func(s): return not s.troopers.is_empty())
			if a.squads.is_empty():
				armies.erase(a)
				continue
		var won: bool = a.faction == winner or (winner != REPUBLIC and hostile(a.faction))
		if not won:
			_retreat(a)
	if winner != REPUBLIC and away.has("lost"):
		away.lost.append(planets[planet_id].name)
	if winner == REPUBLIC:
		_pay_bounties(planet_id)
	changed.emit()


## Losers fall back to a friendly neighbour, or are lost if there's none.
func _retreat(a: Dictionary) -> void:
	a.path = []
	for l in planets[a.planet].links:
		if is_station(l):
			continue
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


## Quick dice-roll battle (also used for every fight while you're away).
## Your side fields one detachment; the world's defences and Venators in
## orbit fire on the attackers first.
func auto_resolve(planet_id: String) -> String:
	var sides := {REPUBLIC: [], CIS: []}
	var field := field_squad(planet_id)
	if not field.is_empty():
		for t in field.squad.troopers:
			if not t.get("wounded", false):
				sides[REPUBLIC].append({"t": t, "army": field.army.id, "hp": 3 + rank_info(t.rank).hp + int(t.get("armour", 0)) + (3 if t.get("look", "") == "jedi" else 0)})
	for a in enemies_at(planet_id):
		for sq in a.squads:
			for t in sq.troopers:
				var tough := 2 if t.get("hutt", false) else 0
				if t.get("boss", false):
					tough = 10
				sides[CIS].append({"t": t, "army": a.id, "hp": 3 + tough + rank_info(t.rank).hp})
	for k in defence_of(planet_id) * 2:
		if sides[CIS].is_empty():
			break
		var target: Dictionary = sides[CIS][randi() % sides[CIS].size()]
		target.hp -= 2
		if target.hp <= 0:
			sides[CIS].erase(target)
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
	var winner := REPUBLIC
	if not sides[CIS].is_empty():
		var foes := enemies_at(planet_id)
		winner = foes[0].faction if not foes.is_empty() else CIS
	# Everyone who stood on the field and made it learned something.
	if not field.is_empty():
		for u in sides[REPUBLIC]:
			award_xp(u.t, 2 if sides[CIS].is_empty() else 1)
	var survivors := {}
	for f in sides:
		for u in sides[f]:
			if not survivors.has(u.army):
				survivors[u.army] = []
			survivors[u.army].append(u.t)
	# Squads that stayed off the field come through untouched.
	for a in armies_at(planet_id, REPUBLIC):
		for sq in a.squads:
			if not field.is_empty() and sq == field.squad:
				continue
			for t in sq.troopers:
				if not t.get("wounded", false):
					if not survivors.has(a.id):
						survivors[a.id] = []
					survivors[a.id].append(t)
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
		"ai_op": ai_op, "ai_next_op": ai_next_op, "intel": intel, "version": 3,
		"json_led": json_led, "next_tick_at": next_tick_at, "next_income_at": next_income_at,
		"pause_from": pause_from, "pause_until": pause_until, "pause_ready_at": pause_ready_at,
		"hyperdrive": hyperdrive, "promotions": promotions, "last_drop_day": last_drop_day,
		"drop_streak": drop_streak, "generals_down": generals_down, "standing": standing, "bounties": bounties,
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
	if typeof(data) != TYPE_DICTIONARY or data.get("version", 1) < 3:
		return false   # saves from before the real-time war don't fit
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
	json_led = data.get("json_led", false)
	next_tick_at = data.get("next_tick_at", _now())
	next_income_at = data.get("next_income_at", _now())
	pause_from = data.get("pause_from", 0.0)
	pause_until = data.get("pause_until", 0.0)
	pause_ready_at = data.get("pause_ready_at", 0.0)
	hyperdrive = data.get("hyperdrive", 1.0)
	promotions = data.get("promotions", [])
	last_drop_day = data.get("last_drop_day", "")
	drop_streak = data.get("drop_streak", 0)
	generals_down = data.get("generals_down", {})
	standing = data.get("standing", 0)
	bounties = data.get("bounties", {})
	hold = false
	_run_buildings()
	changed.emit()
	return true


static func _turns(n: int) -> String:
	return duration_text(n * TICK_SECONDS)


# ================================================================ veterans, supply drops, generals, bounties

func _promo_need(rank: String) -> int:
	return 3 + 2 * maxi(0, PROMO_LADDER.find(rank))


## Battle experience. Enough of it and a trooper goes up a rank (up to Captain).
func award_xp(t: Dictionary, n: int) -> void:
	if t.get("droid", false) or t.get("hero", false) or n <= 0:
		return
	t.xp = int(t.get("xp", 0)) + n
	var i := PROMO_LADDER.find(t.rank)
	if i == -1 or i >= PROMO_LADDER.size() - 1:
		return
	if t.xp < _promo_need(t.rank):
		return
	t.xp -= _promo_need(t.rank)
	var old: String = t.rank
	t.rank = PROMO_LADDER[i + 1]
	promotions.push_front({"name": t.name, "num": t.get("num", ""), "from": old, "to": t.rank,
		"tracker_id": t.get("tracker_id", ""), "at": _now()})
	if not _quiet:
		message.emit("⭐ %s promoted to %s!" % [t.name, rank_info(t.rank).n])


func xp_progress(t: Dictionary) -> String:
	var i := PROMO_LADDER.find(t.rank)
	if i == -1 or i >= PROMO_LADDER.size() - 1:
		return ""
	return "XP %d/%d" % [int(t.get("xp", 0)), _promo_need(t.rank)]


## Promotions as text you can paste next to your tracker.
func promotions_text() -> String:
	var lines := []
	for p in promotions:
		var who: String = p.name if p.num == "" else "%s %s" % [p.num, p.name]
		lines.append("%s: %s -> %s" % [who, rank_info(p.from).n, rank_info(p.to).n])
	return "\n".join(lines)


static func _local_day(unix: float) -> String:
	var bias: int = Time.get_time_zone_from_system().get("bias", 0)
	return Time.get_date_string_from_unix_time(int(unix) + bias * 60)


## Once per (local) day: a supply drop. Log in on days in a row for more.
func daily_drop() -> Dictionary:
	if phase != "campaign" or game_over != "":
		return {}
	var now := _now()
	var today := _local_day(now)
	if today == last_drop_day:
		return {}
	drop_streak = mini(drop_streak + 1, 7) if last_drop_day == _local_day(now - 86400.0) else 1
	last_drop_day = today
	var gain := 100 + 50 * drop_streak
	credits[REPUBLIC] += gain
	queue_save()
	return {"gain": gain, "streak": drop_streak}


func general_alive(id: String) -> bool:
	return not generals_down.has(id)


## Now and then a Separatist general takes the field with an offensive.
func _maybe_general_leads(fleet: Dictionary) -> void:
	if turn < 144 or randf() > 0.25:
		return
	for a in armies:
		if a.faction != CIS or a == fleet:
			continue
		for sq in a.squads:
			for t in sq.troopers:
				if t.get("boss", false):
					a.squads.erase(sq)
					fleet.squads.append(sq)
					if a.squads.is_empty():
						armies.erase(a)
					_report("⚠ %s is leading this attack personally." % t.name)
					return


func _general_down(t: Dictionary) -> void:
	generals_down[t.get("general", t.name)] = true
	credits[REPUBLIC] += GENERAL_BOUNTY
	_report("%s has fallen! The Republic pays a %d credit bounty." % [t.name, GENERAL_BOUNTY])
	_lend_jedi()


## The Republic can't spare many Jedi. After a general falls the Council may
## lend you one for two days, and only ever one at a time.
func _lend_jedi() -> void:
	for a in armies:
		for sq in a.squads:
			for t in sq.troopers:
				if t.has("loan_until"):
					return
	if randf() > 0.5:
		return
	var pick: Dictionary = LOAN_JEDI[randi() % LOAN_JEDI.size()]
	var ven := {}
	for a in armies:
		if a.faction == REPUBLIC and a.get("ship", "") == "venator" and not a.squads.is_empty():
			ven = a
			break
	if ven.is_empty():
		return
	var squad: Dictionary = ven.squads[0]
	squad.troopers.append({"name": pick.name, "rank": pick.rank, "role": "Jedi", "look": "jedi", "hero": true,
		"loan_until": _now() + JEDI_LOAN_SECONDS})
	_tag(squad)
	_report("The Jedi Council sends %s to join %s for two days." % [pick.name, squad.name])


func _end_jedi_loans() -> void:
	var now := _now()
	for a in armies:
		for sq in a.squads:
			for t in sq.troopers.duplicate():
				if t.has("loan_until") and now >= float(t.loan_until):
					sq.troopers.erase(t)
					_report("%s has been recalled to Coruscant." % t.name)


func standing_name() -> String:
	return STANDING_NAMES[clampi(standing, 0, STANDING_NAMES.size() - 1)]


## The job on a station's bounty board: clear the enemy off a nearby world.
func bounty_at(station_id: String) -> Dictionary:
	var b: Dictionary = bounties.get(station_id, {})
	if not b.is_empty() and not enemies_at(b.target).is_empty():
		return b
	# Find enemy troops within 3 jumps (not the Hutts: the traders work for them).
	var seen := {station_id: 0}
	var queue := [station_id]
	var options := []
	while not queue.is_empty():
		var pid: String = queue.pop_front()
		if seen[pid] >= 3:
			continue
		for l in planets[pid].links:
			if seen.has(l):
				continue
			seen[l] = seen[pid] + 1
			queue.append(l)
			if not armies_at(l, CIS).is_empty() and planets[l].owner != HUTT:
				options.append(l)
	if options.is_empty():
		bounties.erase(station_id)
		return {}
	var target: String = options[randi() % options.size()]
	b = {"target": target, "reward": 150 + 60 * int(seen[target]), "taken": false}
	bounties[station_id] = b
	return b


func take_bounty(station_id: String) -> String:
	if docked_ship(station_id).is_empty():
		return "Dock a small ship here first."
	var b := bounty_at(station_id)
	if b.is_empty():
		return "No work on the board right now."
	b.taken = true
	changed.emit()
	return "Bounty taken: clear the droids off %s for %d credits." % [planets[b.target].name, b.reward]


func _pay_bounties(planet_id: String) -> void:
	for st in bounties.keys():
		var b: Dictionary = bounties[st]
		if b.taken and b.target == planet_id and armies_at(planet_id, CIS).is_empty():
			credits[REPUBLIC] += b.reward
			standing = mini(standing + 1, STANDING_NAMES.size() - 1)
			bounties.erase(st)
			_report("Bounty paid at %s: +%d credits. The traders now see you as: %s." % [
				planets[st].name, b.reward, standing_name()])
