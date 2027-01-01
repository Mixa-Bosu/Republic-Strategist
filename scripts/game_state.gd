extends Node
## The whole campaign lives here: the galaxy, your ships, buildings, credits
## and turns. Loaded as the "Game" autoload, so any script can read it.
## Saved to user://campaign.save whenever something changes.

signal changed
signal message(text: String)
signal speak(who: String, text: String, title: String)   # a line from one of the crew, shown in a dialogue box
signal space_battle(key: String)       # a space battle started (live)
signal space_ended(key: String)        # one is over: space_results[key].report says how it went
signal encounter(e: Dictionary)        # pirates are hailing one of your ships (live)
signal arrived_hostile(army_id: int)   # your ship reached a hostile world and waits for orders
## Your team radios in: kind picks who talks and their lines (see
## talk/transmissions.gd), info fills them in, info.text is the plain version
## for the toast and the intel console. Live only, never while catching up.
signal radio(kind: String, info: Dictionary)

const REPUBLIC := "republic"   # you
const ALLY := "ally"           # Republic worlds that aren't under your command
const CIS := "cis"
const HUTT := "hutt"             # the Hutt cartels: rich, heavily guarded, rarely expand
const PIRATE := "pirate"         # raiders and smugglers: only ever met in space or boarding your ship
const NEUTRAL := ""

const SQUAD_COST := 150
const AI_INCOME_RATE := 0.45
const DOCK_MINUTES := 30.0       # minutes on the war's clock for one tracker trooper to arrive (3 turns)
const INFIRMARY_MINUTES := 20.0  # minutes on the war's clock to patch up one wounded trooper
const BUILDINGS := {
	"dock": {"name": "Republic Dock", "cost": 200, "about": "Tracker figures arrive here. Speed: 1 every 3 turns."},
	"infirmary": {"name": "Infirmary", "cost": 150, "about": "Heals 3 troopers at once (upgraded: 5). Time: %d turns each." % int(INFIRMARY_MINUTES * 60.0 / TICK_SECONDS)},
	"factory": {"name": "Ship Factory", "cost": 300, "about": "Builds ships. With ARC-170 plans: 1 squadron every 2 hours (max %d per factory)." % FACTORY_MAX},
	"ioncannon": {"name": "Planetary Ion Cannon", "cost": 600, "about": "Fires at orbit. Target: 1 attacking capital ship, shields and power off for 1 minute. Reload: 4 minutes. Limit: 1 per world. Needs: research."},
	"lab": {"name": "Research Station", "cost": 350, "about": "Research: +25% speed each (max 4). 1 station: level 2 projects. 2 stations: level 3. Limit: 1 per world."},
}
const FACTORY_TURNS := 4
const FACTORY_MAX := 6
const SLOT_COUNT := 5
const HOME := "anaxes"           # where you take command after the tutorial
const OLD_SAVE_PATH := "user://campaign.save"   # the one real-time save from before v0.48

const FACTION_NAME := {REPUBLIC: "Your command", ALLY: "Republic", CIS: "Separatists", HUTT: "Hutt Cartels", PIRATE: "Pirates", NEUTRAL: "Unclaimed"}
const FACTION_COLOR := {
	REPUBLIC: Color("f08a24"),
	ALLY: Color("d64545"),
	CIS: Color("3d82dc"),
	HUTT: Color("a36cd6"),
	PIRATE: Color("c8643c"),
	NEUTRAL: Color("6b7686"),
}

const RANKS := Ranks.LIST

## Pacing: the war is meant to take a few hours, so things take turns.
const CAPTURE_TURNS := {NEUTRAL: 2, CIS: 3, ALLY: 3, REPUBLIC: 3}   # turns to secure a world
const LANE_SPEED := 200.0        # map units a fleet covers per turn
const ROUTE_SPEED := 320.0       # faster along the big hyperspace routes
const DROID_SPEED := 0.75        # Separatist fleets do this much of that
const DROID_HOLD := 1            # more turns they need to take a world than you would
const AI_FIRST_OP := 9           # war steps (10 min each) before the first offensive
const AI_OP_GAP := [21, 34]      # steps between offensives (shrinks as the war goes on)
const AI_STAGING_TURNS := 6      # steps they mass troops before launching (1 hour of warning)

const MIXOO_START := Vector2(140, 330)   # deep space near Anaxes, where the story begins

# The war's clock (see _now): only while you play. One "tick" (a turn) moves
# fleets one step and lets the Separatists plan; credits come in every 30
# minutes.
const TICK_SECONDS := 600.0          # one turn (war step) is 10 minutes on the war's clock
const INCOME_SECONDS := 1800.0       # credits every 3 turns
const HUTT_GARRISON := 6             # squads guarding each Hutt world
const HUTT_EXPAND_CHANCE := 0.004    # per tick: they almost never expand
const GENERALS := [
	{"id": "dorn", "name": "General Kalvex Dorn", "home": "geonosis"},
	{"id": "tx94", "name": "Tactical Droid TX-94", "home": "muunilinst"},
	{"id": "vell", "name": "Admiral Rhazz Vell", "home": "serenno"},
	{"id": "sabrax", "name": "Overseer Sabrax", "home": "mustafar"},
]
const GENERAL_BOUNTY := 400
const STANDING_NAMES := ["Stranger", "Known face", "Trusted", "Partner"]
const HOME_SIEGE_STEPS := 18         # turns to take your home world (3 hours on the war's clock)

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
var next_tick_at := 0.0      # the war's clock (see _now) at the next war step
var next_income_at := 0.0    # ... and at the next credit drop
var hyperdrive := 1.0        # fleet speed multiplier (station upgrade)
var battles := {}            # live space battles, key -> battle (see space_combat.gd)
var encounters: Array = []   # pirates hailing your ships, waiting for an answer
var fleets := {}             # fleet id -> {"name"}: ships that move together
var scouting := {}           # planet id -> intel 0..100 from scouting runs
var space: RefCounted        # the space battle simulator
var _next_space_id := 1
var _next_fleet := 1
var _space_tick := 0.0
var hold := false            # main.gd holds the clock while a battle is being fought
var in_scene := false        # a story scene is on (no saving in the middle of one)
## A landing that waits for you at the gunship: {pid, alone: as an ordinary
## mission, where it could be one with several jobs}. The war is on hold until
## it has gone down (or the dice have settled it).
var ground_call := {}
var _quiet := false          # no sounds (dice-rolled fights, see auto_resolve)
var promotions: Array = []   # {name, num, from, to, at}: copy these into your tracker
## Pre-game option (difficulty screen): write every promotion of a tracker
## clone to clone-army-promotions.json next to the tracker export, for the
## tracker's "Import promotions" button. promo_feed is that file's list.
var sync_promotions := false
var promo_feed: Array = []
## Regiment per tracker company: company name -> "unassigned" or "77"
## ("_untracked" = clones the tracker doesn't list). Missing = Auto.
var regiments := {}
## Regiments met so far, whose armour is in the lockers (scripts/regiments.gd):
## regiment -> the turn. Plain armour and the 77th's are never in here.
var armour_open := {}
## Classes unlocked through the crew's handbooks (Handbooks): got, known, study.
var handbooks := {}
## The craft on the hangar's pad: "gunship" or "shuttle". You change one for the
## other at the terminal down there (CommandRoom.swap_craft).
var pad_craft := "gunship"
## Secrets you've found round the ship (Finds): id -> {turn, shown}.
var finds := {}
const PROMO_FILE := "clone-army-promotions.json"
var last_drop_day := ""      # the war's day (see day_number) of the last daily supply drop
var generals_down := {}      # general id -> true once beaten
var standing := 0            # reputation with the station traders
var bounties := {}           # station id -> {target, reward, taken}
var story := {}              # story clones: rel{id}, done{talk id}, checkin_at, asked{}, dead{id}
var fallen: Array = []       # clones killed in action (their trooper dicts, with "fell")
var difficulty := "master"   # acolyte, warrior, master, lord (see DIFFICULTY)
var admirals := {}           # admiral id -> "dead" / "captured" (see space/admirals.gd)
var admiral_grudge := {}     # admiral id -> {how, at}: how you beat one who lived (they bring a counter)
var directives := {}         # High Command directives, "army" / "navy" -> state (scripts/directives.gd)
var senate := {}             # Senate support (scripts/senate.gd)
var envoy := {}              # L/Cpl. Chime's requisition trips (scripts/envoy.gd)
var prologue := {}           # the 5th Fleet opening on Anaxes (scripts/prologue.gd); {} = over
var chip := {}               # the chip story after Anaxes (scripts/chip_story.gd)
var sides := {}              # Hunker's and Soi's side stories (scripts/side_stories.gd)
## Whose names you know: everyone is "Trooper" till you've talked to him.
## id -> true; "_all" = every name (saves from before v0.53).
var met := {}
var pods := {}               # the seven in the escape pods, and the two men from Kamino (scripts/pods.gd); {} = a campaign from before that
var kamino := {}             # clones ordered from Kamino through Chime's array (scripts/kamino.gd)
var contacts := {"v": 1}     # the other regiments' commanders, what they think of you and the men you lent them (scripts/contacts.gd)
var officers := {}           # the officers High Command has put up for a post (scripts/officers.gd)
var space_results := {}      # battle key -> how the last space battle there ended (not saved)
var eco := {}                # supplies, parts, loans, upkeep clock (see economy.gd)
var econ                     # the Economy helper (scripts/economy.gd)
var lab_state := {}          # research done and plans held (see workshop.gd)
var lab                      # Pte. Vale's research desk (scripts/workshop.gd)
var fittings: Fittings       # what each ship is fitted with (scripts/fittings.gd)

signal prisoner_taken(id: String)   # an admiral was captured: decide what to do with them
signal hunker_call(key: String)     # Sgt. Hunker needs a decision in this space battle (live)
signal relief_lost(pid: String)     # the orbit over a landing is lost: the troops are pulled out
signal contact(planet_ids: Array)   # live: your troops met the enemy somewhere
signal prologue_event(what: String) # the opening moves on: "comms", "skies", "free" (main.gd plays the scene)


func next_space_id() -> int:
	_next_space_id += 1
	return _next_space_id


func _ready() -> void:
	space = preload("res://scripts/space_combat.gd").new(self)
	econ = preload("res://scripts/economy.gd").new(self)
	lab = preload("res://scripts/workshop.gd").new(self)
	fittings = Fittings.new(self)
	randomize()
	new_campaign()
	changed.connect(queue_save)


# ================================================================ setup

func new_campaign(from_tracker: bool = false) -> void:
	clock = EPOCH
	clock_start = EPOCH
	play_secs = 0.0
	paused = false
	_turn_target = 0
	_clock_target = 0.0
	_autosave_turn = 0
	phase = "new"
	json_led = from_tracker
	hyperdrive = 1.0
	turn = 1
	game_over = ""
	flags.clear()
	arrivals.clear()
	landing_choice.clear()
	tracker_seen.clear()
	credits = {REPUBLIC: 400, CIS: 200}
	eco = preload("res://scripts/economy.gd").fresh()
	lab_state = preload("res://scripts/workshop.gd").fresh()
	story = {"rel": {}, "done": {}, "checkin_at": 0.0, "asked": {}}
	fallen = []
	credits[REPUBLIC] = int(diff().credits)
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
	_difficulty_worlds()
	for pid in planets:
		if planets[pid].owner == CIS:
			add_army(make_droid_army(maxi(1, (3 if pid in Galaxy.STRONGHOLDS else 1 + randi() % 2) + int(diff().squads))), CIS, pid)
		elif planets[pid].owner == HUTT:
			add_army(make_hutt_army(HUTT_GARRISON), HUTT, pid)
	battles.clear()
	encounters.clear()
	fleets.clear()
	scouting.clear()
	for pid in planets:
		if planets[pid].owner == CIS:
			_assign_tier(pid)
		planets[pid].fleet = guard_fleet(pid)
		for e in planets[pid].fleet:
			e.xp = int(diff().enemy_xp)
	_soften_frontier()
	flags.frontier30 = true
	promotions.clear()
	promo_feed.clear()
	regiments.clear()
	armour_open.clear()
	handbooks = {}
	pad_craft = "gunship"
	ground_call = {}
	finds = {}
	generals_down.clear()
	admirals.clear()
	admiral_grudge.clear()
	directives.clear()
	senate.clear()
	envoy.clear()
	prologue = {}
	chip = {}
	sides = {}
	met = {}
	pods = {}
	kamino = {}
	officers = {}
	contacts = {"v": 1}
	space_results.clear()
	bounties.clear()
	standing = 0
	last_drop_day = ""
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
	return a.get("ship", "") in ["mixoo", "frigate", "shuttle", "dropship"]


## Factions you fight: everyone who isn't the Republic.
static func hostile(faction: String) -> bool:
	return faction == CIS or faction == HUTT or faction == PIRATE


## The Dawnbreaker clones aboard Mixoo-1. You command them from the holotable
## and don't fight yourself, so none of them is you (Prologue.sync_roster takes
## the "Commander (You)" trooper out of older saves).
func make_rescue_team() -> Dictionary:
	var crew := []
	var stay := []
	# The story clones (Cast.TUTORIAL): they fight the tutorial for you,
	# as many of them as a detachment has room for.
	for c in Cast.TUTORIAL:
		var t := {"name": Cast.surname(String(c.id)), "num": c.num, "rank": c.rank, "role": c.role, "cast": c.id}
		if c.id in Cast.ABOARD:
			stay.append(t)
		else:
			crew.append(t)
	return {"name": "Mixoo-1", "ship": "mixoo", "space_pos": MIXOO_START, "modules": ["turbolaser_1", "plating_1"],
		"squads": [{"name": "Rescue team", "troopers": crew}, {"name": RESERVES, "spare": true, "troopers": stay}]}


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
			Skills.born(t)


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
	# Vale and Chime stay in the command hub from now on.
	for sq in mixoo.squads:
		sq.troopers = sq.troopers.filter(func(t): return not String(t.get("cast", "")) in Cast.HUB_ONLY)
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
func lane_turns(from_id: String, to_id: String, pace := 1.0) -> int:
	var d: float = planets[from_id].pos.distance_to(planets[to_id].pos)
	var speed := ROUTE_SPEED if Galaxy.route_of(from_id, to_id) != "" else LANE_SPEED
	return maxi(1, ceili(d / (speed * pace)))


## Lane steps for one of your ships (the hyperdrive tune-up speeds them up).
func ship_lane_turns(a: Dictionary, from_id: String, to_id: String) -> int:
	if a.get("faction", "") == REPUBLIC and a.has("fleet"):
		var slowest := 1
		for m in fleet_members(a):
			slowest = maxi(slowest, _own_lane_turns(m, from_id, to_id))
		return slowest
	return _own_lane_turns(a, from_id, to_id)


const SHIP_SPEED := {"mixoo": 1.6, "frigate": 1.3, "venator": 1.0, "shuttle": 2.0, "dropship": 1.4, "command": 0.9}

const WARY := 1.6             # times as long through hostile space

func _own_lane_turns(a: Dictionary, from_id: String, to_id: String) -> int:
	if a.get("faction", "") != REPUBLIC:
		return lane_turns(from_id, to_id, DROID_SPEED if a.get("faction", "") == CIS else 1.0)
	var n := float(lane_turns(from_id, to_id))
	n /= hyperdrive * SHIP_SPEED.get(a.get("ship", ""), 1.0) * (1.25 if ship_has(a, "hyperdrive") else 1.0)
	# Hostile space: you creep through it.
	if hostile(planets[from_id].owner) or hostile(planets[to_id].owner):
		n *= WARY
	return maxi(1, ceili(n))


## Fastest way between two worlds: {"path": [next, ..., to], "turns": n}.
## round = a world nobody gets past (Veteran.blocked). wary: for a ship of
## yours, which creeps through hostile space (_own_lane_turns): round it, if
## that is quicker. (turns: without that, as the lanes are.)
func find_route(from_id: String, to_id: String, small: bool = true, round := "", wary := false) -> Dictionary:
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
			# Big ships keep to the lanes, but can put in at a large outpost.
			if is_station(l) and not small and not (l == to_id and big_docks(l)):
				continue
			if l == round and l != to_id:
				continue
			var nd := float(dist[cur]) + lane_turns(cur, l) * (WARY if wary and (hostile(planets[cur].owner) or hostile(planets[l].owner)) else 1.0)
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
	var turns := lane_turns(from_id, path[0])
	for i in path.size() - 1:
		turns += lane_turns(path[i], path[i + 1])
	return {"path": path, "turns": turns}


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


## "3 turns": how long till a ship arrives, counted in turns.
func eta_text(a: Dictionary) -> String:
	var n := eta(a)
	if n <= 0:
		return "arriving"
	return "1 turn" if n == 1 else "%d turns" % n


## "12 min", "2 h 10 min", "3 days".
static func duration_text(sec: float) -> String:
	sec = maxf(0.0, sec)
	if sec < 60.0:
		return "<1 min"
	var m := int(sec / 60.0)
	if m < 60:
		return "%d min" % m
	var h := floori(m / 60.0)
	if h < 48:
		return "%d h %d min" % [h, m % 60] if m % 60 != 0 else "%d h" % h
	return "%d days" % floori(h / 24.0)


## The same in turns: "1 turn", "18 turns".
static func turns_text(sec: float) -> String:
	var n := maxi(1, ceili(sec / TICK_SECONDS - 0.001))
	return "1 turn" if n == 1 else "%d turns" % n


## Where a moving army is between two worlds: {"from", "to", "t"} (t = 0..1).
func transit_pos(a: Dictionary) -> Dictionary:
	var path: Array = a.get("path", [])
	if path.is_empty():
		return {}
	var total := ship_lane_turns(a, a.planet, path[0])
	var done: float = total - a.get("hop", total)
	# Part of the war step that's running now, so ships glide instead of hopping.
	if not a.get("interdicted", false) and phase == "campaign":
		done += turn_progress()
	return {"from": a.planet, "to": path[0], "t": clampf(done / float(total), 0.0, 1.0)}


func army_size(a: Dictionary) -> int:
	var n := 0
	for s in a.squads:
		n += s.troopers.size()
	return n


## The men who could fight on the ground now: not the wounded, nor the guard in
## the brig, nor whoever is at work on a room (Works).
func fit_count(a: Dictionary) -> int:
	var n := 0
	for s in a.squads:
		if Brig.guards(s):
			continue
		for t in s.troopers:
			if Works.fit(t):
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
			# Your worlds pay more when they like you (world reputation).
			total += int(round(p.income * econ.income_mult(p))) if faction == REPUBLIC and econ else int(p.income)
	return total


## One world's credits every 3 turns, with its reputation applied.
func income_of_world(p: Dictionary) -> int:
	return int(round(p.income * econ.income_mult(p))) if p.owner == REPUBLIC else int(p.income)


## Planets where both sides have troops: these need a battle.
func contested_planets() -> Array:
	var out := []
	for pid in planets:
		if ground_contest(pid):
			out.append(pid)
	return out


## Troops can only meet on the ground once space above is settled, and at a
## hostile world only once you've ordered a siege.
func ground_contest(pid: String) -> bool:
	if is_station(pid):
		return false
	# A relief fleet fighting yours overhead doesn't stop the fight on the
	# ground: every other space battle has to be settled first.
	var overhead: bool = battles.has(pid) and battles[pid].get("ground_on", false)
	if battles.has(pid) and not overhead:
		return false
	var mine := armies_at(pid, REPUBLIC).filter(func(a): return not a.get("interdicted", false))
	var foes := enemies_at(pid).filter(func(a): return a.faction != PIRATE)
	if mine.is_empty() or foes.is_empty():
		return false
	var troops := 0
	for a in mine:
		troops += fit_count(a)
	if troops == 0:
		return false
	if not overhead and not enemy_ships_at(pid).is_empty() and not republic_ships_at(pid).is_empty():
		return false   # a space battle has to settle it first
	if hostile(planets[pid].owner):
		return mine.any(func(a): return a.get("stance", "") == "siege")
	return true


## Separatist and Hutt forces at a world.
func enemies_at(pid: String) -> Array:
	return armies_at(pid).filter(func(a): return hostile(a.faction))


# ================================================================ player actions

## Send an army towards any world. It flies lane by lane, a few turns each.
## Mid-lane it finishes the lane it's on first.
func move_army(a: Dictionary, to_id: String) -> bool:
	if a.planet == "" or game_over != "" or phase != "campaign":
		return false
	if Prologue.active() and to_id != a.planet:
		var st := Prologue.stay_say()
		speak.emit(String(st[0]), String(st[1]), "")
		return false
	if ChipStory.drained(a) and to_id != a.planet:
		var dr := ChipStory.drained_say()
		speak.emit(String(dr[0]), String(dr[1]), "")
		return false
	if Veteran.shut(to_id) and to_id != a.planet:
		message.emit(Veteran.shut_text())
		return false
	var path: Array = a.get("path", [])
	if not path.is_empty() and path[0] == to_id:
		a.path = [to_id]
		changed.emit()
		return true
	if is_station(to_id) and not is_small_ship(a) and not big_docks(to_id):
		message.emit("%s: small ships only. Capital ships need a large outpost: %s." % [planets[to_id].name, big_dock_names()])
		return false
	var start: String = path[0] if not path.is_empty() else a.planet
	var r := find_route(start, to_id, is_small_ship(a), Veteran.blocked(), a.get("faction", "") == REPUBLIC)
	if start == to_id:
		r = {"path": []}
	elif r.path.is_empty():
		message.emit("No open route: %s to %s" % [planets[start].name, planets[to_id].name])
		return false
	var group := fleet_members(a) if a.has("fleet") else [a]
	for m in group:
		if m.planet != a.planet:
			continue
		if not in_transit(m) and battles.has(m.planet) and str(battles[m.planet].get("over", "")) == "":
			# In a fight (a siege, say): they can leave, but need time to
			# regroup and prepare first. They keep fighting until the jump.
			if r.path.is_empty():
				continue
			m.recall = {"at": _now() + REGROUP_SECS, "path": r.path.duplicate(), "to": to_id}
			message.emit("%s: regrouping. Jump to %s in %s." % [m.name, planets[to_id].name, duration_text(REGROUP_SECS)])
			continue
		var mp: Array = m.get("path", [])
		if mp.is_empty():
			if r.path.is_empty():
				continue
			m.path = r.path.duplicate()
			m.hop = ship_lane_turns(m, m.planet, r.path[0])
		else:
			m.path = [mp[0]] + r.path
		m.stance = ""
		for k in ["pending_path", "waiting", "recall"]:
			m.erase(k)
	changed.emit()
	return true


## Could move_army send this ship there? Says and changes nothing.
func can_fly(a: Dictionary, to_id: String) -> bool:
	if a.planet == "" or game_over != "" or phase != "campaign" or Prologue.active() or ChipStory.drained(a) or Veteran.shut(to_id):
		return false
	if is_station(to_id) and not is_small_ship(a) and not big_docks(to_id):
		return false
	var start: String = a.path[0] if in_transit(a) else a.planet
	return start == to_id or not find_route(start, to_id, is_small_ship(a), Veteran.blocked(), true).path.is_empty()


## The way back to Anaxes for a ship of yours at another world: {"turns",
## "hostile" = hostile worlds between}, {} if it can't go there.
func way_home(a: Dictionary) -> Dictionary:
	if in_transit(a) or a.planet == HOME or planets[HOME].owner != REPUBLIC or not can_fly(a, HOME):
		return {}
	var path: Array = find_route(a.planet, HOME, is_small_ship(a), Veteran.blocked(), true).path
	var at: String = a.planet
	var turns := 0
	for pid in path:
		turns += ship_lane_turns(a, at, pid)
		at = pid
	return {"turns": turns, "hostile": path.filter(func(pid): return hostile(planets[pid].owner)).size()}


## Ships pulled out of a battle wait this long before they jump.
const REGROUP_SECS := 15.0 * 60.0


## A ship that finished regrouping leaves the battle and heads off.
func recall_now(a: Dictionary) -> void:
	var rc: Dictionary = a.get("recall", {})
	a.erase("recall")
	if rc.is_empty():
		return
	var path: Array = rc.path.duplicate()
	a.stance = ""
	a.erase("pending_path")
	a.path = path
	if not path.is_empty():
		a.hop = ship_lane_turns(a, a.planet, path[0])
	_report("%s: regrouped, jumped to %s" % [a.name, planets[rc.to].name])


func cancel_move(a: Dictionary) -> void:
	if a.has("recall"):
		a.erase("recall")
		changed.emit()
		return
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
	for a in armies.duplicate():
		var path: Array = a.get("path", [])
		if path.is_empty() or a.get("interdicted", false):
			continue
		a.hop = a.get("hop", 1) - 1
		if a.hop > 0:
			# Pirates may drag a big ship out of hyperspace.
			if a.faction == REPUBLIC and a.has("ship") and not is_small_ship(a):
				_maybe_interdict(a)
			continue
		var from: String = a.planet
		a.planet = path.pop_front()
		if a.faction == REPUBLIC:
			_republic_arrives(a, from, path)
		else:
			_enemy_arrives(a, path)


## Your ship drops out of hyperspace at a world.
func _republic_arrives(a: Dictionary, _from: String, path: Array) -> void:
	var p: Dictionary = planets[a.planet]
	# A space battle is already raging here: warships drop in and join it.
	if battles.has(a.planet) and str(battles[a.planet].get("over", "")) == "" and a.has("ship") \
			and (path.is_empty() or a.get("stance", "") != "pass"):
		path.clear()
		a.erase("pending_path")
		a.stance = "siege" if hostile(p.owner) else ""
		space.join(battles[a.planet], a)
		_report("%s joined the battle over %s" % [a.name, p.name], "joined", {"ship": a.name, "planet": p.name})
		return
	var hostile_here := hostile(p.owner) or not enemy_ships_at(a.planet).is_empty()
	if a.get("stance", "") == "pass" and hostile_here and not path.is_empty():
		_search_check(a)
		a.hop = ship_lane_turns(a, a.planet, path[0])
		return
	if hostile_here and not is_station(a.planet):
		# Hostile world: stop at the edge of the system and wait for orders.
		a.pending_path = path.duplicate()
		path.clear()
		a.stance = ""
		a.erase("waiting")
		_report("%s is holding at %s. Orders: pass through, scout or siege." % [a.name, p.name], "hostile", {"ship": a.name, "planet": p.name})
		if not _quiet:
			arrived_hostile.emit(a.id)
		return
	if not path.is_empty():
		a.hop = ship_lane_turns(a, a.planet, path[0])
		return
	a.stance = ""
	_log("%s arrived at %s." % [a.name, p.name], "arrived", {"ship": a.name, "planet": p.name})
	if is_small_ship(a):
		_maybe_board(a)


## An enemy fleet arrives. If it brings warships and you have ships there, it's a space battle.
func _enemy_arrives(a: Dictionary, path: Array) -> void:
	if a.has("relief"):
		if a.planet == String(a.relief):
			_relief_arrives(a)
		elif not path.is_empty():
			a.hop = ship_lane_turns(a, a.planet, path[0])
		return
	# A world of yours with guns in orbit fights back, ships or no ships.
	# (So do the 496th's ships over Mygeeto, whether you're there or not.)
	var guns: bool = not a.get("ships", []).is_empty() and (orbital_guard(a.planet) or (planets[a.planet].owner == REPUBLIC and not Soi.beside(a.planet).is_empty()))
	if not armies_at(a.planet, REPUBLIC).is_empty():
		path.clear()
		var rep_ships := republic_ships_at(a.planet)
		if rep_ships.is_empty() and guns:
			_begin_space(a.planet, "defence")
		elif not a.get("ships", []).is_empty() and not rep_ships.is_empty():
			# A lone ship may think twice about taking on famous ones.
			if a.squads.size() <= 1 and a.ships.size() <= 1 and fear_at(a.planet) >= 3:
				_report("Lone %s ship fled from your fleet at %s" % [FACTION_NAME[a.faction], planets[a.planet].name])
				_retreat(a)
				return
			_begin_space(a.planet, "defence")
		return
	if guns:
		path.clear()
		_begin_space(a.planet, "defence")
		return
	if not path.is_empty():
		a.hop = ship_lane_turns(a, a.planet, path[0])


func recruit(planet_id: String, faction: String = REPUBLIC) -> bool:
	if faction == REPUBLIC:
		# Nobody is recruited on the spot: new clones come from Kamino through
		# Chime's long-range array (kamino.gd), or from your tracker's docks in
		# a tracker campaign.
		return false
	var cost := squad_cost(faction)
	if credits[faction] < cost or planets[planet_id].owner != faction:
		return false
	credits[faction] -= cost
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
	if not s.unlocked or s.kind != "" or build_problem(planet_id, kind) != "":
		return false
	econ.use_part(econ.BUILDING_PARTS.get(kind, ""))
	econ.spend(build_cost(planet_id, kind), build_supplies(planet_id, kind))
	p.slots[slot] = {"unlocked": true, "kind": kind, "cond": 100.0}
	_log("%s built on %s." % [BUILDINGS[kind].name, p.name], "built", {"building": BUILDINGS[kind].name, "planet": p.name})
	ChipStory.note("built")
	_run_buildings()
	changed.emit()
	return true


## Does what a button asks for and lets you hear how it went: paid for,
## something gained, or nothing doing. Gives back what `what` gives back.
func deal(what: Callable, nothing := "ui_refused") -> Variant:
	var purse := func() -> Array: return [int(credits[REPUBLIC]), int(econ.supplies())]
	var had: Array = purse.call()
	var said: Variant = what.call()
	var now: Array = purse.call()
	if now[0] < had[0] or (now[1] < had[1] and now[0] == had[0]):
		Sfx.play("credits_spent")
	else:
		Sfx.play("ui_confirm" if now != had else nothing)
	return said


## Credits a building costs on this world (cheaper where they like you; the
## outpost's first one takes no more than you have, see Prologue.salvages).
func build_cost(planet_id: String, kind: String) -> int:
	var n: int = econ.price(BUILDINGS[kind].cost, planets[planet_id])
	return clampi(int(credits[REPUBLIC]), 0, n) if Prologue.salvages(planet_id, kind) else n


## ... and supplies.
func build_supplies(planet_id: String, kind: String) -> int:
	var n: int = econ.BUILD_SUPPLIES.get(kind, 0)
	return clampi(econ.supplies(), 0, n) if Prologue.salvages(planet_id, kind) else n


## What the outpost's scrap pays of it: [credits, supplies].
func build_salvage(planet_id: String, kind: String) -> Array:
	return [econ.price(BUILDINGS[kind].cost, planets[planet_id]) - build_cost(planet_id, kind),
		int(econ.BUILD_SUPPLIES.get(kind, 0)) - build_supplies(planet_id, kind)]


## Why you can't build this right now ("" = you can).
func build_problem(planet_id: String, kind: String) -> String:
	var need_s := build_supplies(planet_id, kind)
	if credits[REPUBLIC] < build_cost(planet_id, kind):
		return "Not enough credits."
	if econ.supplies() < need_s:
		return "Needs %d supplies." % need_s
	var part: String = econ.BUILDING_PARTS.get(kind, "")
	if part != "" and econ.parts_of(part) <= 0:
		return "Needs: %s (%s)" % [econ.PARTS[part].name, econ.PARTS[part].brand]
	if kind == "dock" and not json_led:
		return "Docks: tracker campaigns only. New clones come from Kamino."
	if kind == "lab" and planets[planet_id].get("slots", []).any(func(sl): return sl.kind == "lab"):
		return "Limit: 1 Research Station per world"
	if kind == "ioncannon":
		if not lab.has_perk("orb_cannon"):
			return "Needs research: %s." % Research.perk_project("orb_cannon")
		if planets[planet_id].get("slots", []).any(func(sl): return sl.kind == "ioncannon"):
			return "Limit: 1 Planetary Ion Cannon per world"
	return ""


# ================================================================ orbital defences
## Built on a world like its other structures, for supplies and credits. The
## types and their numbers are in scripts/space/orbitals.gd.

## A world's orbital defences. Yours: Orbitals.SLOTS slots, {} = empty, else
## {kind, hull (0-1), ready_at}. A Separatist world's: [{kind, hull}], rolled
## from its defence tier. Nobody else has any.
func orbitals(pid: String) -> Array:
	var p: Dictionary = planets.get(pid, {})
	if p.is_empty() or p.get("kind", "") == "station":
		return []
	if p.owner == REPUBLIC:
		if p.get("orbitals_of", "") != REPUBLIC or not p.has("orbitals"):
			p.orbitals = Orbitals.fresh()
			p.orbitals_of = REPUBLIC
		return p.orbitals
	if p.owner == CIS:
		if p.get("orbitals_of", "") != CIS or not p.has("orbitals"):
			roll_orbitals(pid)
		return p.orbitals
	return []


func roll_orbitals(pid: String) -> void:
	var p: Dictionary = planets[pid]
	p.orbitals = Orbitals.roll_enemy(String(p.get("tier", "medium")), pid in Galaxy.cis_core_ids(), pid in Galaxy.STRONGHOLDS, _tier_extra())
	p.orbitals_of = CIS


## Built and assembled: it fights.
func orbital_ready(o: Dictionary) -> bool:
	return o.get("kind", "") != "" and _now() >= float(o.get("ready_at", 0.0))


func orbital_seconds_left(o: Dictionary) -> float:
	return maxf(0.0, float(o.get("ready_at", 0.0)) - _now())


func orbital_cost(pid: String, kind: String) -> int:
	return econ.price(int(Orbitals.info(kind).cost), planets[pid])


## Assembly time (research: construction crews halve it).
func orbital_minutes(kind: String) -> float:
	return float(Orbitals.info(kind).minutes) * (0.5 if lab.has_perk("orb_crews") else 1.0)


## Why you can't build this over that world right now ("" = you can).
func orbital_problem(pid: String, kind: String) -> String:
	if Prologue.orbit_shut(pid):
		return "Orbit held by droids"
	var t: Dictionary = Orbitals.info(kind)
	var need: String = t.get("needs", "")
	if need != "" and not lab.has_perk(need):
		return "Needs research: %s." % Research.perk_project(need)
	if t.get("one", false) and orbitals(pid).any(func(o): return o.get("kind", "") == kind):
		return "Limit: 1 per world"
	if battles.has(pid):
		return "Not available during a battle in orbit"
	if credits[REPUBLIC] < orbital_cost(pid, kind):
		return "Not enough credits."
	if econ.supplies() < int(t.supplies):
		return "Needs %d supplies." % int(t.supplies)
	return ""


func build_orbital(pid: String, slot: int, kind: String) -> bool:
	var p: Dictionary = planets[pid]
	var list := orbitals(pid)
	if p.owner != REPUBLIC or slot < 0 or slot >= list.size() or not list[slot].is_empty() or orbital_problem(pid, kind) != "":
		return false
	var t: Dictionary = Orbitals.info(kind)
	econ.spend(orbital_cost(pid, kind), int(t.supplies))
	var mins := orbital_minutes(kind)
	list[slot] = {"kind": kind, "hull": 1.0, "ready_at": _now() + mins * 60.0, "building": true}
	_log("Building %s over %s. Ready in %s." % [String(t.name).to_lower(), p.name, duration_text(mins * 60.0)])
	ChipStory.note("built")
	changed.emit()
	return true


## Take one down: half its supplies come back (less if it's shot up).
func scrap_orbital(pid: String, slot: int) -> int:
	var list := orbitals(pid)
	if planets[pid].owner != REPUBLIC or slot < 0 or slot >= list.size() or list[slot].is_empty() or battles.has(pid):
		return -1
	var o: Dictionary = list[slot]
	var back := int(round(int(Orbitals.info(o.kind).supplies) * Orbitals.SCRAP_BACK * clampf(float(o.get("hull", 1.0)), 0.0, 1.0)))
	econ.add_supplies(back)
	list[slot] = {}
	changed.emit()
	return back


## Does this world have guns of its own that can fight off ships (ready
## satellites, mines or platforms, or surface batteries)?
func orbital_guard(pid: String) -> bool:
	var p: Dictionary = planets[pid]
	if p.owner != REPUBLIC:
		return false
	if int(p.get("defence", 0)) > 0:
		return true
	return orbitals(pid).any(func(o): return orbital_ready(o) and o.kind in Orbitals.ARMED)


## Supplies a day your orbital defences over this world cost.
func orbital_upkeep(p: Dictionary) -> int:
	if p.get("owner", "") != REPUBLIC or p.get("orbitals_of", "") != REPUBLIC:
		return 0
	var n := 0
	for o in p.get("orbitals", []):
		if o.get("kind", "") != "":
			n += int(Orbitals.info(o.kind).upkeep)
	return n


## Assembly crews finish. (Runs with the buildings.)
func _run_orbitals(now: float) -> bool:
	var did := false
	for pid in planets:
		var p: Dictionary = planets[pid]
		if p.owner != REPUBLIC or p.get("orbitals_of", "") != REPUBLIC:
			continue
		for o in p.get("orbitals", []):
			if o.get("building", false) and now >= float(o.get("ready_at", 0.0)):
				o.erase("building")
				var nm := String(Orbitals.info(o.kind).name)
				_log("Ready: %s over %s" % [nm, p.name], "orbital_ready", {"what": nm.to_lower(), "planet": p.name})
				did = true
	return did


## Repair crews patch damaged platforms between battles (every income step).
func _repair_orbitals() -> void:
	var rate := Orbitals.REPAIR_PER_STEP * (2.0 if lab.has_perk("orb_crews") else 1.0)
	for pid in planets:
		var p: Dictionary = planets[pid]
		if p.owner != REPUBLIC or p.get("orbitals_of", "") != REPUBLIC or battles.has(pid):
			continue
		for o in p.get("orbitals", []):
			if o.get("kind", "") != "" and float(o.get("hull", 1.0)) < 1.0:
				o.hull = minf(1.0, float(o.get("hull", 1.0)) + rate)


## A battle over a world is over: write the platforms' damage back and strike
## off the ones that were destroyed (yours and theirs).
func orbitals_after(b: Dictionary) -> void:
	var p: Dictionary = planets.get(b.pid, {})
	if p.is_empty() or b.get("test", false):
		return
	var mine: bool = p.owner == REPUBLIC
	var list: Array = orbitals(b.pid)
	var lost := []
	var dead := {}
	for u in b.units:
		if mine and u.has("build_slot") and u.hull <= 0.0:
			var s: Dictionary = p.slots[int(u.build_slot)]
			if s.get("kind", "") == "ioncannon":
				s.broken = true
				s.cond = 0.0
				lost.append("Planetary Ion Cannon")
		if not u.has("orb_slot") or int(u.orb_slot) >= list.size() or (u.side == REPUBLIC) != mine:
			continue
		var i := int(u.orb_slot)
		if list[i].is_empty():
			continue
		if u.hull <= 0.0:
			dead[i] = true
			if mine:
				lost.append(String(Orbitals.info(list[i].kind).name).to_lower())
		else:
			list[i].hull = clampf(u.hull / maxf(1.0, u.max_hull), 0.05, 1.0)
	if mine:
		for i in dead:
			list[i] = {}
		if not lost.is_empty():
			_report("Orbital defences lost over %s: %s" % [p.name, ", ".join(lost)], "orbital_lost", {"what": ", ".join(lost), "planet": p.name})
	elif p.owner == CIS and not dead.is_empty():
		var keep := []
		for i in list.size():
			if not dead.has(i):
				keep.append(list[i])
		p.orbitals = keep


## Put a wounded trooper in an infirmary bed.
const INFIRMARY_UPGRADE := 200

func infirmary_beds(s: Dictionary) -> int:
	return 5 if int(s.get("level", 1)) >= 2 else 3


func infirmary_patients(s: Dictionary) -> Array:
	if s.has("patient"):   # older saves had one bed
		s.patients = [{"uid": s.patient, "ready_at": s.get("ready_at", _now())}]
		s.erase("patient")
	if not s.has("patients"):
		s.patients = []
	return s.patients


func admit(planet_id: String, slot: int, uid: int) -> bool:
	var s: Dictionary = planets[planet_id].slots[slot]
	var t := trooper_by_uid(uid)
	if s.kind != "infirmary" or t.is_empty() or infirmary_patients(s).size() >= infirmary_beds(s):
		return false
	t.in_infirmary = true
	s.patients.append({"uid": uid, "ready_at": _now() + INFIRMARY_MINUTES * 60.0})
	changed.emit()
	return true


func upgrade_infirmary(planet_id: String, slot: int) -> bool:
	var s: Dictionary = planets[planet_id].slots[slot]
	if s.kind != "infirmary" or int(s.get("level", 1)) >= 2 or credits[REPUBLIC] < INFIRMARY_UPGRADE:
		return false
	if not econ.use_part("medical_suite"):
		message.emit("Upgrade needs: %s" % econ.PARTS.medical_suite.name)
		return false
	credits[REPUBLIC] -= INFIRMARY_UPGRADE
	s.level = 2
	message.emit("Infirmary upgraded: %s, 5 beds" % planets[planet_id].name)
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
	# Refresh pictures (and names) of troopers you already have, and their
	# unit chain (a "50th" anywhere in it puts him in the 50th's armour).
	var by_id := {}
	for t in result.troopers:
		by_id[t.tracker_id] = t
	for ar in armies:
		for sq in ar.squads:
			for t in sq.troopers:
				if t.has("tracker_id") and by_id.has(t.tracker_id) and by_id[t.tracker_id].has("pic"):
					t.pic = by_id[t.tracker_id].pic
				if t.has("tracker_id") and by_id.has(t.tracker_id):
					t.unit_path = String(by_id[t.tracker_id].get("unit_path", ""))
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


# ================================================================ the war's clock

## The war isn't real time. It has a clock of its own: game seconds, saved with
## the campaign, that only move while you are playing and haven't paused.
## Everything that waits counts on it (turns, credit drops, docks, trips, space
## battles), so a pause freezes all of it, and nothing happens while the game is
## closed. One turn (a war step) is TICK_SECONDS on this clock; SPEEDS says how
## many game seconds pass per real second at each speed.
const EPOCH := 1000000.0      ## the clock when a campaign starts (Day 1, 06:00)
const DAY_START := 6.0 * 3600.0
const SPEEDS := [0.0, 10.0, 40.0, 120.0, 360.0]   ## game seconds per real second
const SPEED_NAMES := ["Paused", "Slow", "Normal", "Fast", "Fastest"]
const NEXT_TURN_SPEED := 4    ## "Next turn" runs at this speed, then pauses
## Autosave every this many turns (and at every story beat, see Saves).
const AUTOSAVE_TURNS := 6

static var clock := EPOCH     ## the war's clock, in game seconds
static var clock_start := EPOCH   ## where this campaign's Day 1 began
## Real seconds of play while a space battle could run. Test battles and the
## space tutorial keep time on this (they run at their own pace, not the war's).
static var play_secs := 0.0
var speed := 2                ## the speed you picked (1-4); kept while paused
var paused := false
## main.gd: true while a screen the war must wait for is up (a story scene,
## a ground battle, the title, a conversation...).
var screen_blocked := Callable()
## The same for space battles. They carry on while you talk to the crew or look
## something up aboard, when the war itself waits.
var fight_blocked := Callable()
## Battle reports waiting for you at the holotable (main.gd, HubAlerts).
var reports_waiting := 0
var _turn_target := 0         ## "Next turn": pause once `turn` reaches this
## ... or, in the opening on Anaxes (no war turns yet), once the clock reaches
## this: the shuttle and the Separatist fleet are turns away.
var _clock_target := 0.0
var _turn_speed := 0          ## ... and go back to this speed
var _autosave_turn := 0       ## the turn of the last timed autosave
var _clock_tick := 0.0
signal clock_changed          ## paused, resumed or a new speed (top bars)


static func _now() -> float:
	return clock


## Does the war's clock move this frame?
func clock_running() -> bool:
	if phase != "campaign" or game_over != "" or paused or hold:
		return false
	return not (screen_blocked.is_valid() and bool(screen_blocked.call()))


## Do the space battles move this frame? Whenever the war does, and behind a
## conversation or a screen of the ship too.
func fights_running() -> bool:
	if clock_running():
		return true
	if phase != "campaign" or game_over != "" or paused or hold or not fight_blocked.is_valid():
		return false
	return not bool(fight_blocked.call())


func is_paused() -> bool:
	return paused


func set_paused(on: bool) -> void:
	if paused == on:
		return
	paused = on
	if not on:
		_turn_target = 0 if _turn_target <= turn else _turn_target
	clock_changed.emit()
	changed.emit()


## A landing waits at the gunship: time doesn't go on before that.
func _landing_first() -> bool:
	if ground_call.is_empty():
		return false
	message.emit("First: ground mission. Gunship: hangar.")
	return true


func toggle_pause() -> void:
	if paused and _landing_first():
		return
	Sfx.play("clock_pause")
	if running_next_turn():
		_end_next_turn()
		set_paused(true)
		return
	set_paused(not paused)


## Pick a speed (1-4). Picking one also unpauses.
func set_speed(k: int) -> void:
	k = clampi(k, 1, SPEEDS.size() - 1)
	if paused and _landing_first():
		return
	if running_next_turn():
		_end_next_turn()
	speed = k
	paused = false
	clock_changed.emit()
	changed.emit()


## One step faster or slower (the + and - keys).
func nudge_speed(by: int) -> void:
	set_speed(speed + by)


## "Next turn": run the clock fast to the next turn, then pause there.
func next_turn() -> void:
	if phase != "campaign" or not can_next_turn():
		return
	if not running_next_turn():
		_turn_speed = speed
	if Prologue.active():
		_clock_target = clock + TICK_SECONDS
	else:
		_turn_target = turn + 1
	speed = NEXT_TURN_SPEED
	paused = false
	clock_changed.emit()


func running_next_turn() -> bool:
	return _turn_target > 0 or _clock_target > 0.0


## The opening only has turns to skip while you wait on something (the
## supply shuttle, the Separatist fleet).
func can_next_turn() -> bool:
	return game_over == "" and ground_call.is_empty() and (not Prologue.active() or Prologue.waiting())


func _end_next_turn() -> void:
	if not running_next_turn():
		return
	_turn_target = 0
	_clock_target = 0.0
	if _turn_speed > 0:
		speed = _turn_speed
	_turn_speed = 0


## Something needs you (a ship waiting for orders, a hail, a space battle):
## the war stops so you can deal with it.
func auto_pause(why := "") -> void:
	if phase != "campaign" or Prologue.active():
		return
	_end_next_turn()
	if not paused:
		paused = true
		clock_changed.emit()
		if why != "":
			message.emit("⏸ Paused: %s" % why)
		changed.emit()


func speed_name() -> String:
	return SPEED_NAMES[0 if paused else speed]


## The war's day (1 = the day the campaign began).
static func day_number(at := NAN) -> int:
	var t := clock if is_nan(at) else at
	return floori((t - clock_start + DAY_START) / 86400.0) + 1


## "DAY 3 · 14:20"
static func day_text(at := NAN) -> String:
	var t := clock if is_nan(at) else at
	var into := fposmod(t - clock_start + DAY_START, 86400.0)
	return "Day %d · %02d:%02d" % [day_number(t), floori(into / 3600.0), floori(fmod(into, 3600.0) / 60.0)]


## How far into the current turn the clock is (0..1).
func turn_progress() -> float:
	return clampf(1.0 - (next_tick_at - _now()) / TICK_SECONDS, 0.0, 1.0)


## Developer: move the clock on by `secs` at once (dev menu skips).
func skip_clock(secs: float) -> void:
	clock += maxf(0.0, secs)


func _process(delta: float) -> void:
	var run := clock_running()
	var fights := run or (not battles.is_empty() and fights_running())
	if fights:
		play_secs += delta
		space.count_time(delta, float(SPEEDS[speed]), run)
	if run:
		clock += delta * float(SPEEDS[speed])
		if Prologue.active() and not Prologue.waiting():
			_no_turns(delta * float(SPEEDS[speed]))
		if _clock_target > 0.0 and clock >= _clock_target:
			# The opening's NEXT TURN: one turn on, then stop (Prologue
			# sees the new time before the pause).
			clock = _clock_target
			_end_next_turn()
			paused = true
			if Prologue.active():
				Prologue.tick()
			clock_changed.emit()
	_space_tick += delta
	if _space_tick >= 0.25 and not battles.is_empty() and phase == "campaign":
		_space_tick = 0.0
		if fights:
			space.advance_all(_now())
	_clock_tick += delta
	if _clock_tick >= 0.25:
		_clock_tick = 0.0
		if run:
			if _run_buildings():
				changed.emit()
			if Prologue.active():
				Prologue.tick()
			else:
				catch_up()
				ChipStory.tick()
				SideStories.tick()
				Directives.tick(_now(), false)
				Senate.tick(_now(), false)
				Envoy.tick(_now(), false)
				Holonet.tick(_now(), false)
				Kamino.tick(_now())
	if _save_queued:
		_save_queued = false
		save_game()


## The opening only has turns while it waits for a ship. The rest of the time
## the clock runs for the fights and the med bay, and work aboard that is
## counted in turns stands still.
func _no_turns(secs: float) -> void:
	lab.put_off(secs)
	Handbooks.put_off(secs)
	Works.put_off(secs)


## Docks hand out arrivals, infirmaries discharge patients. True if anything changed.
func _run_buildings() -> bool:
	var did := false
	var now := _now()
	for pid in planets:
		var p: Dictionary = planets[pid]
		if p.owner != REPUBLIC:
			continue
		for s in p.get("slots", []):
			if s.get("broken", false):
				continue   # no upkeep paid: it stopped working
			if s.kind == "dock":
				if s.has("current") and now >= s.ready_at:
					_deliver(pid, s.current)
					s.erase("current")
					did = true
				if not s.has("current") and not arrivals.is_empty():
					s.current = _pick_arrival()
					s.ready_at = now + DOCK_MINUTES * 60.0
					did = true
			elif s.kind == "infirmary":
				for pt in infirmary_patients(s).duplicate():
					if now < float(pt.ready_at):
						continue
					var t := trooper_by_uid(pt.uid)
					if not t.is_empty():
						t.wounded = false
						t.in_infirmary = false
						_log("Healed: %s (infirmary, %s)" % [t.name, p.name], "healed", {"name": t.name, "planet": p.name})
					s.patients.erase(pt)
					did = true
	if _run_orbitals(now):
		did = true
	if _run_ships(now):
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
	_log("Arrived: %s, %s dock" % [t.name, planets[planet_id].name], "delivered",
		{"name": t.name, "planet": planets[planet_id].name, "ship": army.name})


func seconds_left(s: Dictionary) -> int:
	return maxi(0, int(s.get("ready_at", 0.0) - _now()))


# ================================================================ turns

func seconds_to_income() -> float:
	return maxf(0.0, next_income_at - _now())


## Runs every war step (turn) and credit drop that is due on the war's clock.
## When your troops meet the enemy the clock holds and `contact` fires so you
## can fight it yourself.
func catch_up() -> void:
	# The war waits while the opening on Anaxes plays out (Prologue).
	if phase != "campaign" or game_over != "" or hold or Prologue.active():
		return
	var now := _now()
	var steps := 0
	var drop := daily_drop()
	if not drop.is_empty():
		message.emit("📦 Daily supply drop: +%d credits, +%d supplies" % [drop.gain, drop.supplies])
	while game_over == "" and (next_tick_at <= now or next_income_at <= now):
		if next_income_at <= next_tick_at:
			_income_step()
			next_income_at += INCOME_SECONDS
			continue
		space.advance_all(next_tick_at)
		next_tick_at += TICK_SECONDS
		steps += 1
		var fights := _war_step()
		if _turn_target > 0 and turn >= _turn_target:
			_end_next_turn()
			paused = true
			clock_changed.emit()
		if turn - _autosave_turn >= AUTOSAVE_TURNS:
			_autosave_turn = turn
			Saves.autosave("Turn %d" % turn)
		if not fights.is_empty():
			hold = true
			contact.emit(fights)
			break
		if paused:
			break
	if steps > 0:
		changed.emit()


## One war step: sieges settle, the Separatists (and rarely the Hutts) act,
## fleets move. Returns worlds where your troops meet the enemy.
func _war_step() -> Array:
	_update_sieges()
	_tick_tiers()
	_siege_trouble()
	_run_scouting()
	_run_holding()
	_run_patrols()
	_run_counter_attacks()
	_run_reliefs()
	_run_shield_cuts()
	_run_prizes()
	_run_ai()
	_run_hutts()
	_advance_fleets()
	turn += 1
	RankRules.settle()      # (a seat somebody left open since)
	Officers.tick()
	Operation.tick()
	ChipStory.tick()
	SideStories.tick()
	Contacts.tick()
	_check_victory()
	return contested_planets()


func _income_step() -> void:
	var gain := income_of(REPUBLIC)
	credits[REPUBLIC] += gain
	# The droid factories run slower, so you can keep up. Without the Banking
	# Clan on Muunilinst they get a quarter less.
	credits[CIS] += int(income_of(CIS) * float(diff().ai_income) * (1.0 if core_held("muunilinst") else 0.75))
	_run_factories()
	_ai_recruit()
	_repair_ships()
	econ.income_step(false)
	message.emit("Income: +%d credits from your worlds" % gain)


## Let a live battle finish, then the clock runs on (catching up anything due).
func release_hold() -> void:
	hold = false
	catch_up()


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
	_report("Hutt attack force heading for %s" % planets[pick[1]].name)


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
		return "Dock a small ship here first"
	var item: Dictionary = {}
	for it in Galaxy.SHOP:
		if it.id == item_id:
			item = it
	if item.is_empty() or credits[REPUBLIC] < item.cost:
		return "Not enough credits."
	if standing < int(item.get("standing", 0)):
		return "Trader standing too low. Raise it: bounties."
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
				return "Wounded aboard: none"
			text = "Healed with bacta: %d troopers" % n
		"slicer":
			if ai_op.is_empty():
				_plan_offensive()
				if ai_op.is_empty():
					return "Slicer: no new intel"
				text = "Slicer intel: next droid target is %s" % planets[ai_op.target].name
			else:
				text = "Slicer intel: droids at %s. Target: %s. Launch in %s." % [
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
				return "Everyone aboard already has it"
			text = "Prototype armour: %d troopers, +1 health" % n
		"hyperdrive":
			if hyperdrive > 1.0:
				return "Hyperdrives already tuned"
			hyperdrive = 1.25
			text = "Hyperdrives tuned: ship speed +25%"
		"turbolaser", "shield":
			var pid := _closest_owned(station_id)
			if pid == "":
				return "No worlds to defend"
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


## What a detachment is worth in a fight, to compare them: the men who would
## land, and what rank they are. (The reserves only go if there's nobody else,
## and the brig's guard never does.)
func team_worth(sq: Dictionary) -> int:
	if Brig.guards(sq):
		return 0
	var men := TeamSize.landing(sq.get("troopers", []).filter(func(t): return Works.fit(t)))
	if sq.get("spare", false):
		return mini(men.size(), 1)
	return men.reduce(func(n, t): return n + 1000 - 10 * rank_order(String(t.get("rank", "private"))), 0)


## Only one detachment fights at a time: the one that can land the most men.
func field_squad(pid: String) -> Dictionary:
	# The detachment you picked to land goes first.
	var pick: Dictionary = landing_choice.get(pid, {})
	if not pick.is_empty():
		var a := army_by_id(pick.army)
		if not a.is_empty() and a.planet == pid and not in_transit(a):
			for sq in a.squads:
				if sq.name == pick.squad and not Brig.guards(sq) and sq.troopers.any(func(t): return Works.fit(t)):
					return {"army": a, "squad": sq}
	# On one of your worlds, its patrol answers first.
	if planets.has(pid) and planets[pid].owner == REPUBLIC:
		var pat := patrol_of(pid)
		if not pat.is_empty() and pat.squad.troopers.any(func(t): return not t.get("wounded", false)):
			return pat
	var best := {}
	var best_n := 0
	for a in armies_at(pid, REPUBLIC):
		for sq in a.squads:
			var n := team_worth(sq)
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
			if s.kind != "factory" or s.get("broken", false):
				continue
			var job: Dictionary = s.get("job", {})
			if not job.is_empty() and _now() >= float(job.ready_at):
				s.erase("job")
				_launch_hull(pid, job.hull)
			if not lab.flies("arc170"):
				continue   # (nobody has the plans yet)
			s.progress = int(s.get("progress", 0)) + 1
			if s.progress >= FACTORY_TURNS and int(s.get("built", 0)) < FACTORY_MAX:
				s.progress = 0
				s.built = int(s.get("built", 0)) + 1
				_log("New ARC-170 squadron: %s" % p.name, "fighters", {"planet": p.name})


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
func siege_need(pid: String, by := REPUBLIC) -> int:
	var p: Dictionary = planets[pid]
	if pid == HOME and p.owner == REPUBLIC:
		return HOME_SIEGE_STEPS
	if p.owner == HUTT:
		return 6
	if by != REPUBLIC:
		return int(CAPTURE_TURNS.get(p.owner, 3)) + (DROID_HOLD if by == CIS else 0)
	if p.owner == NEUTRAL and (Senate.sympathy() or Holonet.sympathetic(p)):
		return 1   # Chime's "Call to the Outer Rim" or his outreach: they want to join
	return CAPTURE_TURNS.get(p.owner, 3)


## Real seconds until your troops take this world, or -1 if they aren't on it.
## Counts from the next war step, so it ticks down live.
func capture_seconds_left(pid: String) -> float:
	var p: Dictionary = planets.get(pid, {})
	if p.is_empty() or p.get("kind", "") == "station" or p.owner == REPUBLIC or p.owner == ALLY:
		return -1.0
	var rep := armies_at(pid, REPUBLIC)
	if rep.is_empty():
		return -1.0
	if hostile(p.owner) and not rep.any(func(a): return a.get("stance", "") == "siege"):
		return -1.0
	if battles.has(pid) or not enemies_at(pid).is_empty():
		return -1.0   # win the space battle (and the ground) first
	var sg: Dictionary = p.get("siege", {})
	var done: int = sg.turns if sg.get("by", "") == REPUBLIC else 0
	var to_next := maxf(0.0, next_tick_at - _now())
	return to_next + maxf(0.0, siege_need(pid) - done - 1) * TICK_SECONDS


## Seconds until an enemy siege takes this world (-1 if none).
func enemy_siege_seconds_left(pid: String) -> float:
	var sg: Dictionary = planets[pid].get("siege", {})
	if sg.is_empty() or sg.by == REPUBLIC:
		return -1.0
	return maxf(0.0, next_tick_at - _now()) + maxf(0.0, siege_need(pid, String(sg.by)) - sg.turns - 1) * TICK_SECONDS


static func clock_text(sec: float) -> String:
	if sec < 3600.0:
		return "%d:%02d" % [floori(sec / 60.0), int(sec) % 60]
	return duration_text(sec)


## While you're taking a world it can still bite back: droid holdouts crawl
## out of hiding, or the neighbours send a counter-attack.
func _siege_trouble() -> void:
	for pid in planets:
		var p: Dictionary = planets[pid]
		if p.get("kind", "") == "station" or p.owner == REPUBLIC or p.owner == ALLY:
			continue
		var sg: Dictionary = p.get("siege", {})
		if sg.get("by", "") != REPUBLIC or not enemies_at(pid).is_empty() or int(p.get("calm", 0)) > int(turn):
			continue           # (calm: their counterattack has just been beaten, Operation)
		if p.owner == HUTT:
			if randf() < 0.18:
				add_army(make_hutt_army(1), HUTT, pid)
				_report("Hutt thugs attacking your troops on %s" % p.name)
			continue
		if p.owner == CIS and randf() < 0.15:
			var a := add_army(make_droid_army(1), CIS, pid)
			a.name = "Droid Holdouts"
			_report("Droid ambush on %s" % p.name, "ambush", {"planet": p.name})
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
				_launch(c, [pid])
				_report("Counter-attack from %s on %s" % [planets[l].name, p.name], "counter", {"staging": planets[l].name, "planet": p.name})
				break


func _update_sieges() -> void:
	for pid in planets:
		var p: Dictionary = planets[pid]
		if p.get("kind", "") == "station":
			continue
		var rep := armies_at(pid, REPUBLIC)
		var foes := enemies_at(pid).filter(func(a): return a.faction != PIRATE)
		if hostile(p.owner) and not battles.has(pid) and rep.any(func(a): return a.get("stance", "") == "siege") and not enemy_ships_at(pid).is_empty():
			# Warships over a world you're besieging, and nobody shooting: the
			# siege stood still for good, without a word.
			_begin_space(pid, "siege")
			continue
		var holder := ""
		var can_take := not hostile(p.owner) or rep.any(func(a): return a.get("stance", "") == "siege")
		if not rep.is_empty() and foes.is_empty() and p.owner != REPUBLIC and p.owner != ALLY and can_take \
				and enemy_ships_at(pid).is_empty() and not battles.has(pid):
			holder = REPUBLIC
		elif not foes.is_empty() and rep.is_empty() and p.owner != foes[0].faction and not battles.has(pid):
			# (No siege clock while the space battle is still being fought.)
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
			# A space battle overhead puts it on hold too.
			if (rep.is_empty() or foes.is_empty() or p.get("siege", {}).get("by", "") == "") and not battles.has(pid):
				p.erase("siege")
			continue
		var sg: Dictionary = p.get("siege", {})
		if sg.get("by", "") != holder:
			sg = {"by": holder, "turns": 0}
		sg.turns += 1
		var need := siege_need(pid, holder)
		if sg.turns < need:
			p.siege = sg
			if holder == REPUBLIC:
				message.emit("Securing %s: %s to go." % [p.name, duration_text(capture_seconds_left(pid))])
			continue
		p.erase("siege")
		var was: String = p.owner
		p.owner = holder
		landing_choice.erase(pid)      # (whoever you picked to take it: its patrol answers from now on)
		if holder == REPUBLIC:
			p.taken_at = _now()   # Chime's liberation reels look for these
			if not p.has("slots"):
				p.slots = []
				for i in SLOT_COUNT:
					p.slots.append({"unlocked": i == 0, "kind": ""})
			if pid in Galaxy.cis_core_ids():
				var role := String(Galaxy.core_info(pid).short)
				_report("%s captured. Enemy loses: %s. Core worlds left: %d." % [p.name, role, core_left()],
					"captured_core", {"planet": p.name, "role": role, "left": core_left()})
			else:
				_log("%s captured" % p.name, "captured", {"planet": p.name, "was": was})
			_liberated(pid)
			for a in rep:
				a.stance = ""
			if int(p.get("calm", 0)) <= int(turn):      # (one they have just lost there: Operation._settle_ground)
				_plan_counter_attack(pid)
		else:
			if holder == CIS:
				# Freshly taken: they haven't dug in yet.
				_set_tier(pid, "loose", "captured", randf_range(36.0, 60.0))
				p.fleet = []
			if was == REPUBLIC:
				_report("The %s took %s." % [FACTION_NAME[holder], p.name], "lost", {"planet": p.name})
			else:
				_report("The %s took %s." % [FACTION_NAME[holder], p.name])


func _check_victory() -> void:
	var mine := 0
	for p in planets.values():
		if p.owner == REPUBLIC:
			mine += 1
	if core_left() == 0:
		game_over = REPUBLIC
	elif mine == 0 and phase == "campaign":
		game_over = CIS


## Separatist core worlds they still hold (take them all to win).
func core_left() -> int:
	var n := 0
	for id in Galaxy.cis_core_ids():
		if core_held(id):
			n += 1
	return n


## Do the Separatists still hold this core world?
func core_held(id: String) -> bool:
	return planets.has(id) and planets[id].owner == CIS


## Droid squads cost more once Geonosis's foundries are gone.
func squad_cost(faction: String) -> int:
	if faction == CIS and not core_held("geonosis"):
		return int(SQUAD_COST * 1.5)
	return SQUAD_COST


const INTEL_KEEP := 30            # lines kept in the intel console


## Something worth knowing: into the intel console.
## kind (optional) lets one of your team radio it in (see the radio signal).
func _report(text: String, kind := "", info := {}) -> void:
	_log(text, kind, info)


## A line in the intel console (arrivals and the like).
func _log(text: String, kind := "", info := {}) -> void:
	intel.push_front({"turn": turn, "at": _now(), "text": text, "kind": kind})
	if intel.size() > INTEL_KEEP:
		intel.resize(INTEL_KEEP)
	var d: Dictionary = info.duplicate()
	d.text = text
	if kind != "" and not d.has("pid"):
		d.pid = _radio_pid(d)
	if kind != "" and _quiet:
		# While you were away: kept for the catch-up transmissions.
		missed_radio.append({"kind": kind, "info": d})
		if missed_radio.size() > 40:
			missed_radio.pop_front()
	elif kind != "" and not radio.get_connections().is_empty():
		radio.emit(kind, d)
	else:
		message.emit(text)
	if kind != "":
		Directives.on_event(kind, d)   # High Command directives count these (after the event's own call)
		Senate.on_event(kind, d)       # ...and so does the Senate (envoy round)


## Which world a radio message is about (for clicking it to fly there).
func _radio_pid(info: Dictionary) -> String:
	for k in ["planet", "target", "staging"]:
		var nm := String(info.get(k, ""))
		for pid in planets:
			if nm != "" and planets[pid].name == nm:
				return pid
	var ship := String(info.get("ship", ""))
	for a in armies:
		if ship != "" and a.name == ship and a.faction == REPUBLIC:
			return a.planet if not in_transit(a) else String(a.path[-1])
	return ""


## Radio messages from while you were away, oldest first. Taking them
## clears the list (the command room plays them as catch-up transmissions).
var missed_radio: Array = []


func take_missed_radio() -> Array:
	var out := missed_radio
	missed_radio = []
	return out


# ---------------------------------------------------------------- intel

const INTEL_COST := 150          # Bothan spies: +50% intel on a world
const INTEL_STEP := 50


## Do you know what's on the ground here? Your own and allied worlds, worlds
## where your troops stand, or 25%+ intel (scouting or bought).
func knows_ground(pid: String) -> bool:
	var p: Dictionary = planets.get(pid, {})
	if p.is_empty() or p.owner == REPUBLIC or p.owner == ALLY:
		return true
	if intel_level(pid) >= 25:
		return true
	return armies_at(pid, REPUBLIC).any(func(a): return not a.has("ship") and not in_transit(a))


## Can you see their warships? 50%+ intel, or one of your ships is there
## (warships in orbit are hard to miss), or you're fighting them.
func knows_ships(pid: String) -> bool:
	var p: Dictionary = planets.get(pid, {})
	if p.is_empty() or p.owner == REPUBLIC or p.owner == ALLY:
		return true
	if intel_level(pid) >= 50 or battles.has(pid):
		return true
	return armies_at(pid, REPUBLIC).any(func(a): return a.has("ship") and not in_transit(a))


func intel_cost(pid: String) -> int:
	return INTEL_COST * (2 if pid in Galaxy.STRONGHOLDS else 1)


## Buy intel from a Bothan spy network: +50% on that world, right away.
func buy_intel(pid: String) -> String:
	if intel_level(pid) >= 100:
		return "Intel already complete: %s" % planets[pid].name
	var cost := intel_cost(pid)
	if credits[REPUBLIC] < cost:
		return "Not enough credits. Price: %d" % cost
	credits[REPUBLIC] -= cost
	var before := intel_level(pid)
	scouting[pid] = mini(100, intel_level(pid) + INTEL_STEP)
	_intel_reveals(pid, before)
	_log("Intel bought: %s, now %d%%" % [planets[pid].name, intel_level(pid)], "intel_bought",
		{"planet": planets[pid].name, "pct": intel_level(pid)})
	changed.emit()
	return "Intel on %s: %d%%" % [planets[pid].name, intel_level(pid)]


## Wait: the ship holds at the system edge without nagging you; it stops
## flashing until you give it orders.
func hold_position(a: Dictionary) -> String:
	var group := fleet_members(a).filter(func(m): return m.planet == a.planet and not in_transit(m)) if a.has("fleet") else [a]
	for m in group:
		m.waiting = true
	_log("%s is holding at %s" % [a.name, planets[a.planet].name], "wait", {"ship": a.name, "planet": planets[a.planet].name})
	changed.emit()
	return "%s: waiting for orders" % a.name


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
		if a.has("story"):
			continue   # the Emberwake keeps her station
		squads.append_array(a.squads)
		armies.erase(a)
	if squads.size() > 1:
		add_army({"name": "Droid Garrison", "squads": [squads.pop_back()]}, CIS, stage)
	if not squads.is_empty():
		# The staging world's own warships go with the offensive, leaving it
		# loosely defended for a day.
		var escort := [{"kind": "munificent"}, {"kind": "vulture"}]
		var home_fleet: Array = planets[stage].get("fleet", [])
		var taken := 0
		for e in home_fleet.duplicate():
			if taken >= 3 or e.get("flag", false) and home_fleet.size() > 2:
				continue
			if e.kind in ["providence", "munificent", "recusant"] or (taken < 2 and randf() < 0.5):
				home_fleet.erase(e)
				escort.append(e)
				taken += 1
		if taken > 0 and stage not in Galaxy.cis_core_ids() and stage not in Galaxy.STRONGHOLDS:
			_set_tier(stage, "loose", "drawn_away", randf_range(18.0, 30.0))
			planets[stage].fleet = home_fleet
		var fleet := add_army({"name": "Separatist Fleet", "squads": squads,
			"ships": escort}, CIS, stage)
		_maybe_general_leads(fleet)
		var due := _turns(_launch(fleet, [ai_op.target]))
		_report("Separatist fleet launched from %s. Target: %s. ETA: %s." % [
			planets[stage].name, target.name, due], "launch",
			{"staging": planets[stage].name, "target": target.name, "eta": due})
	_end_op()


## Sends a droid fleet on its way in the middle of a war step, which moves it
## once straight after. It is on the map for a turn at least. Returns the turns
## until it arrives.
func _launch(f: Dictionary, path: Array) -> int:
	f.path = path
	f.hop = maxi(2, ship_lane_turns(f, f.planet, path[0]))
	return eta(f) - 1


func _plan_offensive() -> void:
	var options := []
	for pid in planets:
		var p: Dictionary = planets[pid]
		if p.owner == CIS or p.owner == ALLY or p.owner == HUTT or p.get("kind", "") == "station" or int(p.get("calm", 0)) > int(turn):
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
	_report("Intel: droids gathering at %s. Likely target: %s." % [
		planets[pick.staging].name, planets[pick.target].name], "massing",
		{"staging": planets[pick.staging].name, "target": planets[pick.target].name})


func _end_op() -> void:
	ai_op = {}
	# One step shorter per day of war, never under 2 hours.
	var gap_min: int = maxi(14, AI_OP_GAP[0] - floori(turn / 144.0))
	var gap_max: int = maxi(gap_min + 4, AI_OP_GAP[1] - floori(turn / 144.0))
	# Without their Parliament on Raxus, offensives take longer to plan.
	var slow := 1.0 if core_held("raxus") else 1.5
	ai_next_op = turn + int(randi_range(gap_min, gap_max) * float(diff().op_gap) * slow)


## Droid factories: reinforce the staging world, then worlds you threaten.
func _ai_recruit() -> void:
	var guard := 0
	while credits[CIS] >= squad_cost(CIS) and guard < 6:
		guard += 1
		var pid := ""
		if not ai_op.is_empty() and planets[ai_op.staging].owner == CIS and not _beaten_at(ai_op.staging):
			pid = ai_op.staging
		else:
			pid = _ai_weakest_world()
		if pid == "" or not recruit(pid, CIS):
			break


## Your men have beaten every droid on pid and are taking it: nothing new is
## built there under their noses. Getting it back takes a relief fleet.
func _beaten_at(pid: String) -> bool:
	return enemies_at(pid).is_empty() and not armies_at(pid, REPUBLIC).is_empty()


func _ai_weakest_world() -> String:
	var best := ""
	var best_score := INF
	for pid in planets:
		if planets[pid].owner != CIS or _beaten_at(pid):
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
		if pid in Galaxy.STRONGHOLDS:
			score -= 1
		if score < best_score:
			best_score = score
			best = pid
	return best


# ================================================================ battles

## Apply a battle result. survivors: army id -> Array of trooper dicts still standing,
## and "_booked" when battle.gd has written down already how your men came out of it.
## Your troopers who fell: Downed.toll. Droids that fall are scrap.
func apply_battle(planet_id: String, survivors: Dictionary, winner: String) -> void:
	if String(planets.get(planet_id, {}).get("owner", "")) == REPUBLIC:
		landing_choice.erase(planet_id)      # (picked for this fight, not for every one on a world of yours)
	for a in armies_at(planet_id):
		var alive: Array = survivors.get(a.id, [])
		var keep := {}
		for t in alive:
			keep[t.uid] = true
		if a.faction == REPUBLIC:
			if not survivors.has("_booked"):
				for s in a.squads.duplicate():
					var men: Array = s.troopers
					Downed.toll(men, alive, Downed.medic_in(men), planet_id)
			a.squads = a.squads.filter(func(s): return not s.troopers.is_empty())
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
	if winner == REPUBLIC:
		_pay_bounties(planet_id)
	elif int(survivors.get("_landed", 0)) > 0 and enemies_at(planet_id).is_empty():
		# (Your men left a prisoner there: the droids they ran from hold it now.)
		add_army(make_droid_army(int(survivors["_landed"])), CIS, planet_id)
		_log("Droid army landed: %s" % planets[planet_id].name)
	changed.emit()


## One detachment comes back from its job in a mission with several
## (Operation): the same rule for the men who went down, for this team alone.
func squad_home(army_id: int, sq: Dictionary, up: Array, with_medic: bool, planet_id: String) -> void:
	Downed.toll(sq.troopers, up, with_medic, planet_id)
	var a := army_by_id(army_id)
	if not a.is_empty():
		a.squads = a.squads.filter(func(s): return not s.troopers.is_empty())
	changed.emit()


## Droids that were shot in one of its jobs are off the world for good.
func droids_gone(pid: String, down: Array) -> void:
	for a in enemies_at(pid):
		for s in a.squads:
			s.troopers = s.troopers.filter(func(t): return not down.any(func(d): return is_same(d, t)))
		a.squads = a.squads.filter(func(s): return not s.troopers.is_empty())
		if a.squads.is_empty():
			armies.erase(a)


## A squad joins an army that is somewhere already.
func enlist(a: Dictionary, sq: Dictionary) -> void:
	_tag(sq)
	a.squads.append(sq)
	changed.emit()


## What a ground squad brought home: intel from compound terminals, credits and
## supplies from droid lockers, and clones freed from droid cells. In a tracker
## campaign your army is your real figures, so a freed clone is flown home
## instead and High Command pays for him.
const RESCUE_BOUNTY := 120
const TERMINAL_INTEL := 25

func battle_spoils(pid: String, spoils: Dictionary, rescued: Array, army_id: int, squad_name: String) -> void:
	if not planets.has(pid):
		return
	var where: String = planets[pid].name
	var cr := int(spoils.get("credits", 0))
	var sup := int(spoils.get("supplies", 0))
	if cr > 0:
		credits[REPUBLIC] += cr
	if sup > 0:
		econ.add_supplies(sup)
	if cr > 0 or sup > 0:
		_log("Loot from %s: +%d credits, +%d supplies" % [where, cr, sup])
	for k in (spoils.get("intel", []) as Array).size():
		var w := nearest_cis_world(pid)
		if w == "":
			break
		var before := intel_level(w)
		scouting[w] = mini(100, before + TERMINAL_INTEL)
		_intel_reveals(w, before)
		_log("Intel from a droid terminal on %s: %s, now %d%%" % [where, planets[w].name, intel_level(w)])
	for t in rescued:
		t.erase("captive")
		t.erase("uid")
		if json_led:
			credits[REPUBLIC] += RESCUE_BOUNTY
			_log("Freed: %s, prisoner on %s. Going home to Kamino. Reward: +%d credits." % [t.name, where, RESCUE_BOUNTY])
			continue
		var a := army_by_id(army_id)
		if a.is_empty() or a.squads.is_empty():
			continue
		var sq: Dictionary = a.squads[0]
		for s2 in a.squads:
			if String(s2.name) == squad_name:
				sq = s2
		t.wounded = true   # he was a prisoner: the infirmary first
		if RankRules.team_problem(t, sq) != "":
			sq = reserves_of(a)      # (the men who got him out are a full detachment)
		sq.troopers.append(t)
		_tag(sq)
		_log("Freed: %s, prisoner on %s. Now in %s." % [t.name, where, sq.name])
	if not rescued.is_empty():
		Directives.on_event("rescued", {"planet": where})
	changed.emit()


## How likely a pilot who is shot down is killed rather than wounded (only once
## he's been wounded before: the first time is always just a wound).
const KIA_WON := 0.15
const KIA_LOST := 0.35


## A clone killed in a ground fight (Downed.book): off his squad and onto the
## memorial.
func bled_out(t: Dictionary, planet_id: String) -> void:
	if Cast.safe(t):
		t.wounded = true
		return
	for a in armies:
		if a.faction != REPUBLIC:
			continue
		for s in a.get("squads", []):
			for i in (s.troopers as Array).size():
				if is_same(s.troopers[i], t):
					s.troopers.remove_at(i)
					_killed(t, planet_id)
					a.squads = a.squads.filter(func(q): return not q.troopers.is_empty())
					changed.emit()
					return
	if Ambush.fell(t):
		_killed(t, planet_id)
		changed.emit()


## ... and for one who was away with another regiment (Expeditions): he is in no
## detachment, and it wasn't in the last fight of his record.
func lost_away(t: Dictionary, planet_id: String) -> void:
	_killed(t, planet_id, false)
	changed.emit()


## A clone fell in battle: off the roster, onto the memorial. Story clones
## leave the hub for good.
func _killed(t: Dictionary, planet_id: String, fighting := true) -> void:
	t.erase("wounded")
	t.fell = {"at": _now(), "p": place_name(planet_id), "turn": turn}
	var hist: Array = t.get("battles", [])
	if fighting and not hist.is_empty():
		hist[-1].kia = true
	fallen.push_front(t)
	var cid := String(t.get("cast", ""))
	if cid != "":
		if not story.has("dead"):
			story.dead = {}
		story.dead[cid] = _now()
	message.emit("KIA: %s, on %s" % [t.name, place_name(planet_id)])
	if sync_promotions and String(t.get("tracker_id", "")) != "" and not t.get("game_only", false):
		write_promo_file()


func place_name(planet_id: String) -> String:
	if planet_id.begins_with("ship:"):
		return planet_id.substr(5)   # a fight aboard a ship that was boarded
	return String(planets[planet_id].name) if planets.has(planet_id) else "Mixoo-1"


## One line in a clone's service record: the battles he's been part of are his
## backstory. kills -1 = nobody counted them (in a fighter, or a boarding the
## dice decided).
func log_fight(t: Dictionary, planet_id: String, won: bool, kills: int, downed: bool) -> void:
	if t.get("droid", false) or t.get("hero", false):
		return
	if not t.has("battles"):
		t.battles = []
	t.battles.append({"p": place_name(planet_id), "won": won, "kills": maxi(0, kills), "hurt": downed, "at": _now()})
	if kills < 0:
		t.battles[-1].untold = true
	var f := _note_fight(place_name(planet_id), won)
	f.men[Aboard.id_of(t)] = maxi(0, kills)
	if t.battles.size() > 40:
		# The oldest fights are only kept as numbers.
		var past := record_of({"past": t.get("past", {}), "battles": [t.battles[0]]})
		t.battles.pop_front()
		t.past = past


## The last fight anybody aboard was in, which is what they talk about in the
## mess hall afterwards (CrewMood): {turn, place, won, men: {who, as
## Aboard.id_of has it: his kills}, space: true}.
const FIGHT_TALK := 2         # turns till they've talked it over

func _note_fight(place: String, won: bool) -> Dictionary:
	var f: Dictionary = story.get("fight", {})
	if f.is_empty() or int(f.turn) != turn or String(f.place) != place or bool(f.won) != won:
		f = {"turn": turn, "place": place, "won": won, "men": {}}
		story.fight = f
		if won:
			_won_together()
	return f


## A win brings everybody aboard a little closer to you, once a turn.
func _won_together() -> void:
	if int(story.get("bond", -1)) == turn:
		return
	story.bond = turn
	story.bond_new = true
	for id in Cast.HUB + Cast.BUNK.keys():
		if Cast.known(id) and not Cast.gone(id) and not Cast.away(id):
			add_rel(id, 1)


## Did a win this turn do that, and no report has said so yet? (Asking is
## telling: the next one hears no.)
func take_bond() -> bool:
	var fresh: bool = story.erase("bond_new")
	return fresh and int(story.get("bond", -1)) == turn


## That fight, while it's still fresh, or {}.
func last_fight() -> Dictionary:
	var f: Dictionary = story.get("fight", {})
	return f if not f.is_empty() and turn - int(f.turn) <= FIGHT_TALK else {}


## A clone's service in numbers: {first, fought, won, kills}.
func record_of(t: Dictionary) -> Dictionary:
	var out: Dictionary = t.get("past", {}).duplicate()
	out.merge({"first": "", "fought": 0, "won": 0, "kills": 0})
	for h in t.get("battles", []):
		if out.first == "":
			out.first = String(h.p)
		out.fought = int(out.fought) + 1
		out.won = int(out.won) + (1 if h.won else 0)
		out.kills = int(out.kills) + int(h.get("kills", 0))
	return out


## Is a story clone dead / wounded? (hub, dialogue, Story menu)
func cast_dead(id: String) -> bool:
	return story.get("dead", {}).has(id)


## How long the others mourn a fallen story clone: twelve turns on the war's
## clock.
const MOURN_SECS := 12.0 * TICK_SECONDS


## The story clone the company is mourning right now, or "".
func mourning() -> String:
	var best := ""
	var at := 0.0
	for id in story.get("dead", {}):
		var t := float(story.dead[id])
		if t > at and _now() - t < MOURN_SECS:
			best = id
			at = t
	return best


## Minks wants a word after a death (once per fallen clone).
func unmourned() -> String:
	var id := mourning()
	if id != "" and not story.get("done", {}).has("mourn_" + id):
		return id
	return ""


func cast_trooper(id: String) -> Dictionary:
	if Aboard.is_man(id):
		return Aboard.trooper(id)
	for a in armies:
		if a.faction != REPUBLIC:
			continue
		for sq in a.squads:
			for t in sq.troopers:
				if String(t.get("cast", "")) == id:
					return t
	return {}


func cast_wounded(id: String) -> bool:
	return cast_trooper(id).get("wounded", false)


## Losers fall back to a friendly neighbour, or are lost if there's none.
func _retreat(a: Dictionary) -> void:
	a.path = []
	for l in planets[a.planet].links:
		if is_station(l):
			continue
		if planets[l].owner == a.faction or (a.faction == REPUBLIC and planets[l].owner == ALLY):
			a.planet = l
			message.emit("%s: retreated to %s" % [a.name, planets[l].name])
			return
	if a.faction == REPUBLIC:
		# Your ships always limp home rather than vanish.
		a.planet = HOME
		message.emit("%s: damaged, returned to %s" % [a.name, planets[HOME].name])
		return
	armies.erase(a)
	message.emit("%s: destroyed" % a.name)


## The men of a detachment who go down when it lands ({army, squad}: field_squad).
func landing_team(field: Dictionary) -> Array:
	return [] if field.is_empty() else TeamSize.landing(field.squad.troopers.filter(func(t): return Works.fit(t)))


## Quick dice-roll battle (also used for every fight while you're away).
## Your side fields one detachment; the world's defences and Venators in
## orbit fire on the attackers first.
func auto_resolve(planet_id: String) -> String:
	var sides := {REPUBLIC: [], CIS: []}
	var field := field_squad(planet_id)
	var fought := []
	var aside := []         # droids this fight isn't about (TeamSize.pick), as [{t, army}]
	if not field.is_empty():
		# (With another regiment along, as many of yours as in a battle, and theirs.)
		var kinds := [Mission.for_world(planet_id)]
		var help := Contacts.help(planet_id, kinds)
		for t in landing_team(field).slice(0, Muster.seats(planet_id, kinds)):
			fought.append(t)
			sides[REPUBLIC].append({"t": t, "army": field.army.id, "hp": 3 + rank_info(t.rank).hp + int(t.get("armour", 0))})
		for t in help.get("men", []):
			sides[REPUBLIC].append({"t": t, "army": -3, "hp": 3 + rank_info(t.rank).hp})
		if help.get("tank", false):
			sides[REPUBLIC].append({"t": {"rank": "sergeant"}, "army": -3, "hp": 10})
		if not help.is_empty():
			Contacts.aid_used()
	var ours: Array = sides[REPUBLIC].duplicate()     # (who got how many)
	var foes_here := []
	for a in enemies_at(planet_id):
		for sq in a.squads:
			for t in sq.troopers:
				foes_here.append({"t": t, "army": a.id})
	if not fought.is_empty():
		var who := TeamSize.pick(foes_here)
		foes_here = who[0]
		aside = who[1]
	for e in foes_here:
		var tough := 2 if e.t.get("hutt", false) else 0
		if e.t.get("boss", false):
			tough = 10
		sides[CIS].append({"t": e.t, "army": e.army, "hp": 3 + tough + rank_info(e.t.rank).hp + DroidKinds.lead(e.t)})
	# Ground guns first, then whoever holds the sky: each fire
	# support call is worth three hits, on either side.
	var sky := orbit_state(planet_id)
	var bonus := take_ground_bonus(planet_id)
	var rain := {CIS: ground_guns(planet_id) * 2 + (int(sky.strikes) + int(bonus.strikes)) * STRIKE_HITS + (2 if bonus.strafe else 0),
		REPUBLIC: TeamSize.few(int(sky.foe_strikes) * STRIKE_HITS)}
	for f in rain:
		for k in int(rain[f]):
			if sides[f].is_empty():
				break
			var target: Dictionary = sides[f][randi() % sides[f].size()]
			target.hp -= 2
			if target.hp <= 0:
				sides[f].erase(target)
	while not sides[REPUBLIC].is_empty() and not sides[CIS].is_empty():
		for f in [REPUBLIC, CIS]:
			var foes: Array = sides[CIS if f == REPUBLIC else REPUBLIC]
			for u in sides[f]:
				if foes.is_empty():
					break
				var aim: int = (65 + (Officers.bonus(field.army, "bold") if planets[planet_id].owner != REPUBLIC else 0) if f == REPUBLIC else 55) + rank_info(u.t.rank).bonus
				if randi() % 100 < aim - 15:
					var target: Dictionary = foes[randi() % foes.size()]
					target.hp -= 2
					if target.hp <= 0:
						foes.erase(target)
						u.kills = int(u.get("kills", 0)) + 1
	var winner := REPUBLIC
	if not sides[CIS].is_empty():
		var foes := enemies_at(planet_id)
		winner = foes[0].faction if not foes.is_empty() else CIS
	# Everyone who stood on the field and made it learned something.
	if not field.is_empty():
		for u in sides[REPUBLIC].filter(func(o): return int(o.army) != -3):
			award_xp(u.t, (2 if sides[CIS].is_empty() else 1) + Officers.bonus(field.army, "teacher"), true)
		var still_up: Array = sides[REPUBLIC].map(func(u): return u.t)
		for t in fought:
			var he: Dictionary = ours[ours.find_custom(func(u): return is_same(u.t, t))]
			log_fight(t, planet_id, sides[CIS].is_empty(), int(he.get("kills", 0)), not still_up.has(t))
		if sides[CIS].is_empty():
			Works.salvage(planet_id)
	var survivors := {}
	for f in sides:
		for u in sides[f]:
			if int(u.army) == -3:
				continue           # (another regiment's: they go home to it)
			if not survivors.has(u.army):
				survivors[u.army] = []
			survivors[u.army].append(u.t)
	# (The droids who weren't in it: gone with the others, or still there.)
	if not sides[CIS].is_empty():
		for e in aside:
			if not survivors.has(e.army):
				survivors[e.army] = []
			survivors[e.army].append(e.t)
	# Whoever stayed off the field comes through untouched.
	for a in armies_at(planet_id, REPUBLIC):
		for sq in a.squads:
			for t in sq.troopers:
				if not t.get("wounded", false) and not fought.any(func(o): return is_same(o, t)):
					if not survivors.has(a.id):
						survivors[a.id] = []
					survivors[a.id].append(t)
	if winner == REPUBLIC and hostile(planets[planet_id].owner) and String(planets[planet_id].get("mission", "")) == "rescue":
		Directives.on_event("rescued", {"planet": planets[planet_id].name})   # (that's what the fight was about)
	apply_battle(planet_id, survivors, winner)
	return winner


# ================================================================ difficulty

## The four difficulties. Shown on the difficulty screen; every number here is
## listed there too.
const DIFFICULTY := {
	"acolyte": {"name": "Acolyte", "tag": "Easy", "credits": 600, "squads": -1, "extra_worlds": 0, "ai_income": 0.3,
		"op_gap": 1.4, "enemy_xp": 0, "pirates": 0.6,
		"about": "Enemy: slow, few troops. Good first campaign."},
	"warrior": {"name": "Warrior", "tag": "Medium", "credits": 400, "squads": 0, "extra_worlds": 0, "ai_income": 0.45,
		"op_gap": 1.0, "enemy_xp": 0, "pirates": 1.0,
		"about": "Enemy: standard garrisons and income"},
	"master": {"name": "Master", "tag": "Hard", "credits": 300, "squads": 1, "extra_worlds": 3, "ai_income": 0.6,
		"op_gap": 0.8, "enemy_xp": 6, "pirates": 1.2,
		"about": "Enemy: more worlds, experienced crews"},
	"lord": {"name": "Lord", "tag": "Extra hard", "credits": 200, "squads": 2, "extra_worlds": 6, "ai_income": 0.8,
		"op_gap": 0.6, "enemy_xp": 15, "pirates": 1.5,
		"about": "Enemy: fortress worlds, veteran fleets"},
}


func diff() -> Dictionary:
	return DIFFICULTY.get(difficulty, DIFFICULTY.warrior)


## Plain-language list of what a difficulty changes (for the select screen).
static func difficulty_details(id: String) -> Array:
	var d: Dictionary = DIFFICULTY[id]
	var out := []
	out.append("Starting credits: %d" % d.credits)
	out.append("Droid garrisons: %s" % ("1 squad smaller" if d.squads < 0 else ("normal" if d.squads == 0 else "+%d squad%s each" % [d.squads, "" if d.squads == 1 else "s"])))
	out.append("Extra Separatist worlds: %s" % ("normal" if d.extra_worlds == 0 else "+%d" % d.extra_worlds))
	out.append("Separatist income: %d%%" % int(d.ai_income * 100))
	out.append("Time between offensives: %s" % ("normal" if d.op_gap == 1.0 else ("+%d%%" % roundi((d.op_gap - 1.0) * 100) if d.op_gap > 1.0 else "-%d%%" % roundi((1.0 - d.op_gap) * 100))))
	out.append("Enemy ship crews: %s" % ["Green", "Green", "Green", "Green", "Green", "Green", "Blooded", "Blooded", "Blooded", "Blooded", "Blooded", "Blooded", "Blooded", "Blooded", "Blooded", "Veteran"][mini(d.enemy_xp, 15)])
	out.append("Pirate raids: %s" % ("normal" if d.pirates == 1.0 else ("-%d%%" % roundi((1.0 - d.pirates) * 100) if d.pirates < 1.0 else "+%d%%" % roundi((d.pirates - 1.0) * 100))))
	return out


## Harder wars start with the Separatists holding more neutral worlds next to theirs.
func _difficulty_worlds() -> void:
	var n := int(diff().extra_worlds)
	var tries := 0
	while n > 0 and tries < 200:
		tries += 1
		var cands := []
		for pid in planets:
			var p: Dictionary = planets[pid]
			if p.owner != NEUTRAL or p.get("kind", "") == "station" or pid == HOME or HOME in p.links:
				continue
			for l in p.links:
				if planets.has(l) and planets[l].owner == CIS:
					cands.append(pid)
					break
		if cands.is_empty():
			return
		planets[cands[randi() % cands.size()]].owner = CIS
		n -= 1


# ================================================================ story clones

func rel(id: String) -> int:
	return int(story.get("rel", {}).get(id, Cast.info(id).get("start_rel", 0)))


func add_rel(id: String, n: int) -> void:
	if not story.has("rel"):
		story.rel = {}
	story.rel[id] = clampi(rel(id) + n, 0, 100)


## The next chapter of someone's storyline that is open now, or {}.
func next_plot(id: String) -> Dictionary:
	if Aboard.off(id) or cast_wounded(id):
		return {}      # (on a world's defence, or in the medbay: when he's back)
	for c in Talks.plot(id):
		if story.get("done", {}).has(c.id):
			continue
		if String(story.get("early", "")) == c.id:
			return c   # (the dev menu wants it now)
		if not SoFar.has(String(c.get("after", ""))):
			continue   # not till that's happened
		if turn >= plot_turn(id, c) and rel(id) >= int(c.rel):
			return c
		return {}
	return {}


## The turn this chapter of his can open: its own, and a few after the last one
## he told you. (One without a turn follows what happens, whenever that is.)
const PLOT_REST := 4

func plot_turn(id: String, c: Dictionary) -> int:
	if int(c.turn) == 0 or not (story.get("told_at", {}) as Dictionary).has(id):
		return int(c.turn)
	return maxi(int(c.turn), int(story.told_at[id]) + PLOT_REST)


## Something new to talk about? (shows the "!" on their message icon)
func has_new_talk(id: String) -> bool:
	if Greetings.pending(id) or Prologue.urgent(id) or Pods.urgent(id) or ChipStory.urgent(id) or SideStories.urgent(id) or Kamino.urgent(id) or ShipLesson.urgent(id) or BedLesson.urgent(id):
		return true
	if Directives.is_officer(id):
		return Directives.has_news(id)
	if Envoy.has_news(id):
		return true
	if not next_plot(id).is_empty():
		return true
	if id == "minks" and unmourned() != "":
		return true
	return id == "minks" and phase == "campaign" and _now() >= float(story.get("checkin_at", 0.0))


func finish_talk(talk_id: String) -> void:
	if not story.has("done"):
		story.done = {}
	if talk_id == "checkin":
		story.checkin_at = _now() + float(Talks.CHECKIN.every)
	else:
		story.done[talk_id] = true
		for id in Talks.PLOT:
			if (Talks.PLOT[id] as Array).any(func(c): return c.id == talk_id):
				(story.get_or_add("told_at", {}) as Dictionary)[id] = turn
		Emberwake.told(talk_id)
	Casual.finished(talk_id)
	queue_save()


## How the war is going: half the share of the galaxy you hold, half the
## Separatist core worlds taken.
func war_pct() -> float:
	var share: float = progress().get(REPUBLIC, 0.0)
	var taken := float(Galaxy.CIS_CORE.size() - core_left()) / Galaxy.CIS_CORE.size()
	return clampf(0.5 * share + 0.5 * taken, 0.0, 1.0)


# ================================================================ save / load

func queue_save() -> void:
	_save_queued = true


## A campaign FreeRoam has made, with the story behind it. It has save slots of
## its own (Saves).
func test_campaign() -> bool:
	return flags.has("test_campaign")


## Writes the campaign to the "last played" slot (Saves.RESUME): Continue on
## the title screen picks it up. Autosaves and your own saves are other slots
## (scripts/saves.gd).
func save_game() -> void:
	if phase == "new":
		return
	Saves.write(Saves.RESUME, save_data())


func save_data() -> Dictionary:
	return {
		"phase": phase, "turn": turn, "credits": credits, "planets": planets, "armies": armies,
		"game_over": game_over, "flags": flags, "arrivals": arrivals, "tracker_seen": tracker_seen,
		"tracker_path": tracker_path, "next_id": _next_id, "next_uid": _next_uid,
		"ai_op": ai_op, "ai_next_op": ai_next_op, "intel": intel, "version": SAVE_VERSION, "pieces": Regiments.PIECES,
		"json_led": json_led, "next_tick_at": next_tick_at, "next_income_at": next_income_at,
		"clock": clock, "clock_start": clock_start, "play_secs": play_secs,
		"speed": _turn_speed if running_next_turn() and _turn_speed > 0 else speed,     # (not the rush to the next turn)
		"autosave_turn": _autosave_turn,
		"hyperdrive": hyperdrive, "promotions": promotions, "last_drop_day": last_drop_day,
		"generals_down": generals_down, "standing": standing, "bounties": bounties,
		"battles": _saved_battles(), "encounters": encounters, "fleets": fleets, "scouting": scouting,
		"next_space_id": _next_space_id, "next_fleet": _next_fleet, "eco": eco,
		"story": story, "difficulty": difficulty, "fallen": fallen,
		"sync_promotions": sync_promotions, "promo_feed": promo_feed, "regiments": regiments, "armour_open": armour_open, "handbooks": handbooks, "pad_craft": pad_craft, "ground_call": ground_call, "finds": finds, "admirals": admirals,
		"admiral_grudge": admiral_grudge, "directives": directives, "lab": lab_state,
		"senate": senate, "envoy": envoy, "prologue": prologue, "kamino": kamino, "chip": chip,
		"sides": sides, "pods": pods,
		"met": met, "officers": officers, "contacts": contacts, "pace": PACE,
	}


## Saving by hand waits while a fight on the ground is being played out.
func can_save() -> bool:
	return save_block() == ""


func save_block() -> String:
	if phase == "new":
		return "Start a campaign first."
	if in_scene:
		return "Finish the scene first"
	if hold and ground_call.is_empty():
		return "Finish the battle first"
	return ""


## v4: the war's own clock. Saves from before v0.48 ran on real time.
const SAVE_VERSION := 4
## 2: ranks, ships and worlds take longer. A save from before v0.141 is carried
## over to these numbers once (_carry_pace).
const PACE := 2


func has_save() -> bool:
	return not Saves.newest().is_empty()


## Continue: the newest save of any kind.
func load_game() -> bool:
	var newest := Saves.newest()
	if newest.is_empty():
		return false
	return load_slot(String(newest.slot))


func load_slot(slot: String) -> bool:
	var data = Saves.read(slot)
	if typeof(data) != TYPE_DICTIONARY:
		return false
	return load_data(data)


## There are no Jedi in the game. An old save may have one on loan, or a Jedi
## figure from the tracker: they go home.
func _drop_jedi() -> void:
	var is_one := func(t): return String(t.get("look", "")) == "jedi" or t.has("loan_until") or String(t.get("rank", "")).begins_with("jedi")
	for a in armies:
		for sq in a.squads.duplicate():
			var before: int = sq.troopers.size()
			sq.troopers = sq.troopers.filter(func(t): return not is_one.call(t))
			if sq.troopers.is_empty() and before > 0:
				a.squads.erase(sq)
	arrivals = arrivals.filter(func(t): return not is_one.call(t))


## Why this save can't be loaded ("" = it can).
static func save_problem(data) -> String:
	if typeof(data) != TYPE_DICTIONARY:
		return "File can't be read"
	if int(data.get("version", 1)) < SAVE_VERSION:
		return "Campaign from before v0.48. Not compatible. Start a new campaign."
	return ""


func load_data(data) -> bool:
	if save_problem(data) != "":
		return false
	Regiments.carry_over(data)
	clock = float(data.get("clock", EPOCH))
	clock_start = float(data.get("clock_start", EPOCH))
	play_secs = float(data.get("play_secs", 0.0))
	speed = clampi(int(data.get("speed", 2)), 1, SPEEDS.size() - 1)
	# A loaded campaign waits for you: press play (or Space) when you're ready.
	paused = true
	_turn_target = 0
	_clock_target = 0.0
	_autosave_turn = int(data.get("autosave_turn", data.get("turn", 0)))
	phase = data.phase
	turn = data.turn
	landing_choice.clear()
	credits = data.credits
	planets = data.planets
	armies = data.armies
	game_over = data.game_over
	flags = data.flags
	arrivals = data.arrivals
	_drop_jedi()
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
	hyperdrive = data.get("hyperdrive", 1.0)
	promotions = data.get("promotions", [])
	last_drop_day = data.get("last_drop_day", "")
	generals_down = data.get("generals_down", {})
	standing = data.get("standing", 0)
	bounties = data.get("bounties", {})
	battles = data.get("battles", {})
	encounters = data.get("encounters", [])
	fleets = data.get("fleets", {})
	scouting = data.get("scouting", {})
	_next_space_id = data.get("next_space_id", 1)
	_next_fleet = data.get("next_fleet", 1)
	eco = data.get("eco", preload("res://scripts/economy.gd").fresh())
	story = data.get("story", {"rel": {}, "done": {}, "checkin_at": 0.0, "asked": {}})
	fallen = data.get("fallen", [])
	# In old saves Pte Chime is called Winks: carry them over.
	for k in ["rel", "dead"]:
		if story.get(k, {}).has("winks"):
			story[k]["chime"] = story[k]["winks"]
			story[k].erase("winks")
	for k in story.get("done", {}).keys():
		if String(k).begins_with("winks_"):
			story.done[String(k).replace("winks_", "chime_")] = true
	# (saves from before v0.93 noted deaths by the clock on the wall: long since mourned)
	for k in story.get("dead", {}):
		if float(story.dead[k]) > clock:
			story.dead[k] = clock - MOURN_SECS
	difficulty = data.get("difficulty", "warrior")
	sync_promotions = bool(data.get("sync_promotions", false))
	promo_feed = data.get("promo_feed", [])
	regiments = data.get("regiments", {})
	armour_open = data.get("armour_open", {})
	handbooks = data.get("handbooks", {})
	pad_craft = "shuttle" if String(data.get("pad_craft", "")) == "shuttle" else "gunship"
	finds = data.get("finds", {})
	admirals = data.get("admirals", {})
	admiral_grudge = data.get("admiral_grudge", {})
	directives = data.get("directives", {})
	senate = data.get("senate", {})
	envoy = data.get("envoy", {})
	prologue = data.get("prologue", {})
	chip = data.get("chip", {})
	sides = data.get("sides", {})
	met = data.get("met", {"_all": true})
	pods = data.get("pods", {})
	kamino = data.get("kamino", {})
	officers = data.get("officers", {})
	contacts = data.get("contacts", {})
	# (Before anybody is put in a detachment: how many fit in one is research.)
	lab_state = data.get("lab", {})
	if not data.has("lab"):
		_rename_old_modules()
	if int(data.get("pace", 1)) < PACE:
		_carry_pace()
	_new_worlds()               # (before anything below tells the screens to draw the galaxy)
	Prologue.sync_paint()
	Prologue.sync_roster()
	Pods.sync()
	_sync_prizes()
	Prologue.second_team()
	ChipStory.sync()
	Regiments.sync()
	Handbooks.sync()
	Perks.sync_all()
	Finds.sync()
	Emberwake.sync()
	Soi.sync()
	Beside.sync()
	Works.sync()
	Veteran.sync()
	Contacts.sync()
	fittings.migrate()
	lab.sync_fighters()
	_thin_skies()
	space_results.clear()
	for pid in planets:
		# Saves from before v0.22: give Separatist worlds a tier and a fresh
		# fleet for it (unless a battle is being fought there).
		if planets[pid].owner == CIS and not planets[pid].has("tier"):
			_assign_tier(pid)
			if not battles.has(pid):
				planets[pid].fleet = guard_fleet(pid)
		if not planets[pid].has("fleet"):
			planets[pid].fleet = guard_fleet(pid)
	# Saves from before v0.30: thin out the frontier once (see _soften_frontier).
	if not flags.get("frontier30", false):
		flags.frontier30 = true
		if _soften_frontier() > 0:
			_log("Intel: the nearest Separatist worlds are lightly defended")
	_bring_in_stranded()
	# (Saved while a landing was waiting at the gunship: it still is.)
	ground_call = data.get("ground_call", {})
	if not ground_call.is_empty() and not ground_contest(String(ground_call.get("pid", ""))):
		ground_call = {}
	hold = not ground_call.is_empty()
	_run_buildings()
	Trophies.sync(true)
	changed.emit()
	return true


## A campaign from before v0.141: nobody loses what he has earned.
func _carry_pace() -> void:
	RankRules.carry_over()
	for a in armies:
		if a.has("rep"):
			a.rep = carry_ship_rep(int(a.rep))
	if planets.has(HOME) and not planets[HOME].has("rep"):
		planets[HOME].rep0 = econ.OLD_HOME_REP


static func _turns(n: int) -> String:
	return duration_text(n * TICK_SECONDS)


# ================================================================ veterans, supply drops, generals, bounties

## Battle experience. Enough of it and a trooper goes up a rank, if there's a
## seat for him there (RankRules: how many of each rank you can have). later:
## not before the campaign has settled who lived through this fight
## (RankRules.home does it then). The LEGO tracker's clones have no limits and
## go up at once.
func award_xp(t: Dictionary, n: int, later := false) -> void:
	if t.get("droid", false) or t.get("hero", false) or n <= 0:
		return
	t.xp = int(t.get("xp", 0)) + n
	if not RankRules.limited(t):
		if RankRules.earned(t):
			promote(t)
	elif not later:
		RankRules.settle()


## One rank up, for a man who has earned it.
func promote(t: Dictionary) -> void:
	var to := RankRules.next(t)
	if to == "":
		return
	var old := RankRules.step(t)
	var joins := RankRules.unassigned(t)      # (from private to private of the regiment: RankRules.join_up tells)
	if not joins:                             # (what he learned till now counts towards lance corporal)
		t.xp = maxi(0, int(t.get("xp", 0)) - RankRules.need_of(t))
	GearShop.issue(t)        # (a new rank brings no attachments)
	var kit_before := Bodygroups.of(t)
	t.rank = to
	t.erase("due")
	t.erase("star")
	if joins:
		t.erase("unassigned")
		t.new_armour = true
	if RankRules.limited(t) and RankRules.next(t) != "":
		# (Whatever he learned while he waited counts, but not for two ranks.)
		t.xp = mini(int(t.get("xp", 0)), RankRules.need_of(t) - 1)
	if not joins:
		_kit_issued(t, kit_before)
	promotions.push_front({"name": t.name, "num": t.get("num", ""), "from": old, "to": t.rank,
		"tracker_id": t.get("tracker_id", ""), "at": _now()})
	# (A rank he has held before is no news for the tracker: see demote.)
	var news: bool = Ranks.order(String(t.rank)) < Ranks.order(String(t.get("best_rank", old)))
	if news:
		t.erase("best_rank")
	if news and sync_promotions and String(t.get("tracker_id", "")) != "":
		promo_feed.append(promotions[0].duplicate())
		if promo_feed.size() > 500:
			promo_feed.pop_front()
		write_promo_file()
	if not _quiet and not joins:
		message.emit("⭐ %s promoted to %s!" % [t.name, rank_info(t.rank).n])


## New rank, new kit: when a promotion adds something to his armour (rank paint;
## attachments only in a LEGO campaign: GearShop), Rook says so from the Armoury,
## or the story clone radios in about it himself.
func _kit_issued(t: Dictionary, before: Dictionary) -> void:
	if not TrooperRig.look_for(t).begins_with("clone_unassigned:"):
		return
	var gear := Bodygroups.gained(before, Bodygroups.of(t))
	if gear.is_empty():
		return
	var words := Bodygroups.list_words(gear)
	var info := {"name": String(t.name), "rank": rank_info(t.rank).n, "gear": words}
	var kind := "kit"
	if String(t.get("cast", "")) != "":
		kind = "kit_self"
		info.who = String(t.cast)
	_log("New kit: %s, %s (promoted to %s)" % [t.name, words, rank_info(t.rank).n], kind, info)


## One rank down, and he starts earning the next one from nothing (a perk
## swapped in the Armoury). Not a private: there is nothing under him.
func demote(t: Dictionary) -> void:
	if Ranks.order(String(t.rank)) >= Ranks.order("private"):
		return
	var down := RankRules.below(t)
	t.xp = 0
	t.erase("due")
	t.erase("star")
	if down == String(t.rank):
		_log("%s: perks reset, rank now %s" % [t.name, String(rank_info(t.rank).n).to_lower()])
		return
	if not t.has("best_rank"):
		t.best_rank = String(t.rank)      # (his seat is kept for him)
	GearShop.issue(t)
	t.rank = down
	_log("%s: back to %s, new perk choice" % [t.name, String(rank_info(t.rank).n).to_lower()])


## The rank a clone is working towards: [rank id, xp, xp needed], or [] at the
## top. An unassigned man: battles, not XP.
func next_rank(t: Dictionary) -> Array:
	var to := RankRules.next(t)
	if RankRules.unassigned(t):
		return [to] + RankRules.battles(t)
	return [] if to == "" else [to, mini(int(t.get("xp", 0)), RankRules.need_of(t)), RankRules.need_of(t)]


func xp_progress(t: Dictionary) -> String:
	var nx := next_rank(t)
	if RankRules.unassigned(t):
		return "Battles: %d of %d" % [nx[1], nx[2]]
	if nx.is_empty() or RankRules.waits(t):
		return "" if nx.is_empty() else "Waiting for a free rank"
	var won := RankRules.first_steps(t)
	return "XP %d/%d" % [nx[1], nx[2]] + ("" if won.is_empty() else ", battles won %d/%d" % won)


## Where the promotions file goes: beside the tracker export (so it's in the
## same folder you just downloaded it to), else the game's own data folder.
func promo_file_path() -> String:
	if tracker_path != "" and DirAccess.dir_exists_absolute(tracker_path.get_base_dir()):
		return tracker_path.get_base_dir().path_join(PROMO_FILE)
	return ProjectSettings.globalize_path("user://" + PROMO_FILE)


## Rewrites the whole file (the tracker skips promotions it already has).
func write_promo_file() -> bool:
	var list := []
	for p in promo_feed:
		list.append({"tracker_id": p.tracker_id, "name": p.name, "num": p.num,
			"from": p.from, "to": p.to, "at": int(p.at)})
	var f := FileAccess.open(promo_file_path(), FileAccess.WRITE)
	if f == null:
		return false
	# The fallen too: the tracker marks them KIA.
	var kia := []
	for t in fallen:
		if String(t.get("tracker_id", "")) != "" and not t.get("game_only", false):
			kia.append({"tracker_id": t.tracker_id, "name": t.name, "num": t.get("num", ""),
				"at": int(t.get("fell", {}).get("at", 0)), "place": String(t.get("fell", {}).get("p", ""))})
	f.store_string(JSON.stringify({"v": 2, "app": "republic-strategist", "promotions": list, "fallen": kia}, " "))
	return true


## Promotions as text you can paste next to your tracker.
func promotions_text() -> String:
	var lines := []
	for p in promotions:
		var who: String = p.name if p.num == "" else "%s %s" % [p.num, p.name]
		lines.append("%s: %s -> %s" % [who, Ranks.named(p.from), Ranks.named(p.to)])
	return "\n".join(lines)


## Once per day on the war's clock: High Command's supply drop.
const DROP_CREDITS := 150
const DROP_SUPPLIES := 15

func daily_drop() -> Dictionary:
	if phase != "campaign" or game_over != "":
		return {}
	var today := str(day_number())
	if today == last_drop_day:
		return {}
	var first := last_drop_day == ""
	last_drop_day = today
	if first:
		return {}   # the day the war begins: the first drop comes tomorrow
	credits[REPUBLIC] += DROP_CREDITS
	econ.add_supplies(DROP_SUPPLIES)
	queue_save()
	return {"gain": DROP_CREDITS, "supplies": DROP_SUPPLIES}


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
					_report("⚠ Enemy commander: %s" % t.name)
					return


func _general_down(t: Dictionary) -> int:
	generals_down[t.get("general", t.name)] = true
	var pay := int(t.get("bounty", GENERAL_BOUNTY))      # (an ordinary droid commander is worth less: Operation)
	credits[REPUBLIC] += pay
	_report("%s eliminated. Bounty: +%d credits." % [t.name, pay], "general", {"general": t.name})
	return pay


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
		return "Dock a small ship here first"
	var b := bounty_at(station_id)
	if b.is_empty():
		return "Bounties: none right now"
	b.taken = true
	changed.emit()
	return "Bounty accepted: clear %s. Reward: %d credits." % [planets[b.target].name, b.reward]


func _pay_bounties(planet_id: String) -> void:
	for st in bounties.keys():
		var b: Dictionary = bounties[st]
		if b.taken and b.target == planet_id and armies_at(planet_id, CIS).is_empty():
			credits[REPUBLIC] += b.reward
			standing = mini(standing + 1, STANDING_NAMES.size() - 1)
			bounties.erase(st)
			_report("Bounty paid at %s: +%d credits. Trader standing: %s." % [
				planets[st].name, b.reward, standing_name()])


# ================================================================ space: ships, stances, fleets

const DETECT := {"mixoo": 0.6, "frigate": 1.0, "venator": 2.0, "shuttle": 0.4, "dropship": 0.9, "command": 2.4}
## What a ship's name takes. A battle won is +3 (SHIP_REP_WIN), so Respected is
## nine of them, a few less for a ship that boards and does most of the work.
## OLD_REP_LEVELS is what saves from before v0.141 count by.
const REP_LEVELS := [0, 9, 27, 54, 90]
const OLD_REP_LEVELS := [0, 6, 15, 30, 50]
const SHIP_REP_WIN := 3
const REP_NAMES := ["Unknown", "Known", "Respected", "Feared", "Legendary"]
const PIRATE_CAPTAINS := ["Captain Vrask Toll", "Mirra 'Knife' Dace", "Old Gorran", "Zev Kallow", "Tessa Brine", "Hask the Weequay"]
var landing_choice := {}     # planet id -> {"army": id, "squad": name}: who lands next


func republic_ships_at(pid: String) -> Array:
	return armies_at(pid, REPUBLIC).filter(func(a): return a.has("ship") and not a.get("interdicted", false))


## Warships the enemy has at a world: the world's own guard ships, plus fleets in orbit.
func enemy_ships_at(pid: String) -> Array:
	var out := []
	if hostile(planets[pid].owner):
		out.append_array(planets[pid].get("fleet", []))
	for a in enemies_at(pid):
		out.append_array(a.get("ships", []))
	return out


## The guard ships a world starts with. Separatist worlds roll theirs from
## their defence tier (see space/defence_tiers.gd). The Hutts are very well
## defended.
func guard_fleet(pid: String) -> Array:
	var p: Dictionary = planets[pid]
	if p.get("kind", "") == "station":
		return []
	match p.owner:
		CIS:
			if not p.has("tier"):
				_assign_tier(pid)
			return _roll_guard(pid)
		HUTT:
			return [{"kind": "hutt_cruiser", "flag": true}, {"kind": "hutt_cruiser"}, {"kind": "hutt_cruiser"}, {"kind": "gunship"}, {"kind": "gunship"}]
	return []


# ---------------------------------------------------------------- defence tiers

## Loose, Medium or Heavy. Only Separatist worlds have one.
func defence_tier(pid: String) -> String:
	var p: Dictionary = planets.get(pid, {})
	if p.get("owner", "") != CIS:
		return "heavy" if p.get("owner", "") == HUTT else ""
	return String(p.get("tier", "medium"))


## Why it's at that tier (only shown with the intel to know it).
func tier_reason(pid: String) -> String:
	return String(DefenceTiers.REASONS.get(planets.get(pid, {}).get("tier_why", ""), ""))


func _assign_tier(pid: String) -> void:
	var p: Dictionary = planets[pid]
	if pid in Galaxy.cis_core_ids():
		_set_tier(pid, "heavy", "core")
	elif pid in Galaxy.STRONGHOLDS:
		_set_tier(pid, "heavy", "fortress")
	elif randf() < 0.3:
		# Some worlds are still being fortified when the war reaches you.
		_set_tier(pid, "loose", "thin", randf_range(24.0, 72.0))
	else:
		_set_tier(pid, "medium", "far" if p.pos.distance_to(Vector2(700, 0)) > 600.0 else "building")


## Changes a world's tier (for `hours`, then it firms up to medium) and
## rolls the fleet it's aiming for. The ships themselves arrive over time.
func _set_tier(pid: String, tier: String, why: String, hours := 0.0) -> void:
	var p: Dictionary = planets[pid]
	p.tier = tier
	p.tier_why = why
	if hours > 0.0:
		p.tier_until = _now() + hours * 3600.0
	else:
		p.erase("tier_until")
	p.fleet_plan = DefenceTiers.roll_fleet(tier, pid in Galaxy.cis_core_ids(), pid in Galaxy.STRONGHOLDS, _tier_extra())
	p.planet_shield = DefenceTiers.roll_shield(tier)
	# Orbital defences come with the tier. A freshly taken world has none yet,
	# and a fleet drawn away leaves its platforms where they are.
	if why == "captured":
		p.orbitals = []
		p.orbitals_of = CIS
	elif why != "drawn_away" or p.get("orbitals_of", "") != CIS:
		roll_orbitals(pid)


## The opening of a campaign: Separatist worlds within two jumps of Republic
## space are frontier posts, thinly held for the first days (hours of game
## time, by difficulty), so your first fleet has something it can take.
## After that they firm up like any other loose world.
const FRONTIER_HOURS := {"acolyte": [144.0, 216.0], "warrior": [96.0, 144.0], "master": [48.0, 96.0], "lord": [24.0, 48.0]}
const FRONTIER_JUMPS := 2


## Separatist worlds within `jumps` lanes of anything the Republic holds
## (a trade station on the way doesn't count as a jump). Never core worlds
## or fortresses.
func frontier_worlds(jumps := FRONTIER_JUMPS) -> Array:
	var dist := {}
	var todo := []
	for pid in planets:
		# (Your home world counts from the first minute, before you've landed.)
		if planets[pid].owner == REPUBLIC or pid == HOME:
			dist[pid] = 0
			todo.append(pid)
	var out := []
	while not todo.is_empty():
		var at: String = todo.pop_front()
		for l in planets[at].links:
			if not planets.has(l) or dist.has(l):
				continue
			var q: Dictionary = planets[l]
			var d: int = int(dist[at]) + (0 if q.get("kind", "") == "station" else 1)
			if d > jumps:
				continue
			dist[l] = d
			if q.owner == CIS and not (l in Galaxy.cis_core_ids()) and not (l in Galaxy.STRONGHOLDS):
				out.append(l)
			todo.append(l)
	return out


## Thins out the frontier (see FRONTIER_HOURS). Worlds with a battle on,
## heavy ones, and ones that are loose for a reason of their own are left as
## they are. Returns how many it changed.
func _soften_frontier() -> int:
	var n := 0
	for pid in frontier_worlds():
		var p: Dictionary = planets[pid]
		if battles.has(pid) or p.get("tier", "") == "heavy" or p.get("tier_why", "") in ["frontier", "captured", "drawn_away"]:
			continue
		_make_frontier(pid)
		n += 1
	return n


func _make_frontier(pid: String) -> void:
	var span: Array = FRONTIER_HOURS.get(difficulty, FRONTIER_HOURS.warrior)
	var p: Dictionary = planets[pid]
	_set_tier(pid, "loose", "frontier", randf_range(float(span[0]), float(span[1])))
	# A frontier post never rates a capital ship: frigates and small fry only.
	var plan: Array = p.fleet_plan.filter(func(e): return not (e.kind in DefenceTiers.CAPITALS))
	if not plan.is_empty() and not plan.any(func(e): return e.get("flag", false)):
		for e in plan:
			if e.kind in DefenceTiers.MEDIUMS:
				e.flag = true
				break
	if plan.is_empty():
		plan = [{"kind": "gunboat"}, {"kind": "vulture"}]
	p.fleet_plan = plan
	p.fleet = _roll_guard(pid)


## A save from before v0.101: the guard fleets over Separatist worlds come down
## to what a new campaign has. Once, and never under a battle.
func _thin_skies() -> void:
	if flags.get("thin_skies", false):
		return
	flags["thin_skies"] = true
	for pid in planets:
		var p: Dictionary = planets[pid]
		if p.owner != CIS or battles.has(pid) or not p.has("tier"):
			continue
		for k in ["fleet_plan", "fleet"]:
			if p.has(k):
				p[k] = DefenceTiers.thin(String(p.tier), p[k], _tier_extra())


## Worlds the galaxy got after this campaign began (Mimban, if that was before
## v0.236) come into it with their lanes and their garrison. The Separatists' if
## they hold a world next door, else nobody's: no droids turn up behind your
## lines.
func _new_worlds() -> void:
	var new := []
	for p in Galaxy.PLANETS:
		if planets.has(p.id):
			continue
		var d: Dictionary = p.duplicate(true)
		d.links = []
		d.region = Galaxy.region_of(p.pos)
		planets[p.id] = d
		new.append(p.id)
	if new.is_empty():
		return
	for l in Galaxy.lanes():
		if (l[0] in new or l[1] in new) and planets.has(l[0]) and planets.has(l[1]):
			for way in [[l[0], l[1]], [l[1], l[0]]]:
				if not way[1] in planets[way[0]].links:
					planets[way[0]].links.append(way[1])
	for pid in new:
		var p: Dictionary = planets[pid]
		if p.owner != CIS:
			continue
		if not p.links.any(func(l): return planets[l].owner == CIS):
			p.owner = NEUTRAL
			continue
		add_army(make_droid_army(maxi(1, 1 + randi() % 2 + int(diff().squads))), CIS, pid)
		_assign_tier(pid)
		p.fleet = guard_fleet(pid)
		if pid in frontier_worlds():
			_make_frontier(pid)      # (as it would have been from the start)
		_log("Intel: Separatist garrison on %s" % p.name)


func _tier_extra() -> int:
	match difficulty:
		"acolyte":
			return -1
		"lord":
			return 1
	return 0


## A world's full guard fleet, as planned for its tier (with veteran crews
## on harder wars).
func _roll_guard(pid: String) -> Array:
	var out := []
	for e in planets[pid].get("fleet_plan", []):
		var d: Dictionary = e.duplicate()
		d.xp = int(diff().enemy_xp)
		out.append(d)
	return out


## The admiral leading a heavy Separatist world's fleet: the world's own if still
## about, otherwise one sent out from the reserve. {} if there is nobody left to
## send.
func admiral_at(pid: String) -> Dictionary:
	var p: Dictionary = planets.get(pid, {})
	if p.get("owner", "") != CIS or defence_tier(pid) != "heavy":
		return {}
	var id := String(p.get("admiral", ""))
	if id != "" and not admirals.has(id):
		return Admirals.by_id(id)
	var taken := {}
	for q in planets.values():
		if q.owner == CIS and String(q.get("admiral", "")) != "":
			taken[q.admiral] = true
	var pick: Dictionary = Admirals.home_of(pid)
	if pick.is_empty() or admirals.has(pick.id) or taken.has(pick.id):
		pick = {}
		for a in Admirals.LIST:
			if not admirals.has(a.id) and not taken.has(a.id) and (a.home == "" or planets.get(a.home, {}).get("owner", "") != CIS):
				pick = a
				break
	p.admiral = pick.get("id", "")
	return pick


## What happened to an admiral after a space battle: dead, captured or fled.
## how = the way you won, which one who lives will remember.
func admiral_fate(id: String, fate: String, b: Dictionary, how := "") -> void:
	var adm: Dictionary = Admirals.by_id(id)
	if adm.is_empty() or b.get("test", false):
		return
	if how != "" and fate != "dead":
		admiral_grudge[id] = {"how": how, "at": b.label}
	match fate:
		"dead":
			admirals[id] = "dead"
			admiral_grudge.erase(id)
			credits[REPUBLIC] += Admirals.BOUNTY
			_report("Admiral killed: %s, over %s. Bounty: +%d credits." % [adm.name, b.label, Admirals.BOUNTY], "admiral_down", {"admiral": adm.name, "planet": b.label})
		"captured":
			admirals[id] = "captured"
			credits[REPUBLIC] += Admirals.CAPTURE_BOUNTY
			_report("Admiral captured: %s, over %s. +%d credits." % [adm.name, b.label, Admirals.CAPTURE_BOUNTY], "admiral_taken", {"admiral": adm.name, "planet": b.label})
			prisoner_taken.emit(id)
		"fled":
			_report("Admiral escaped: %s, from %s" % [adm.name, b.label], "admiral_fled", {"admiral": adm.name, "planet": b.label})


## Admirals sitting in your brig, waiting for you to decide.
func prisoners() -> Array:
	var out := []
	for a in Admirals.LIST:
		if admirals.get(a.id, "") == "captured":
			out.append(a.id)
	return out


## The worlds a prisoner can tell Intelligence about: their core worlds and
## fortresses first, then whatever you know least about (Brig.worlds: how many).
func intel_worlds(droid: bool) -> Array:
	var worlds := planets.keys().filter(func(pid): return planets[pid].owner == CIS and intel_level(pid) < 100)
	worlds.sort_custom(func(x, y):
		var hx: bool = defence_tier(x) == "heavy"
		var hy: bool = defence_tier(y) == "heavy"
		if hx != hy:
			return hx
		return intel_level(x) < intel_level(y))
	return worlds.slice(0, Brig.worlds(droid))


## Hand a prisoner to Republic Intelligence: everything about the first of those
## worlds, and a good deal about the others.
func prisoner_intel(id: String) -> String:
	var adm: Dictionary = Admirals.by_id(id)
	if adm.is_empty() or admirals.get(id, "") != "captured":
		return ""
	admirals[id] = "handed"
	admiral_grudge.erase(id)
	var names := []
	var worlds := intel_worlds(adm.droid)
	for i in worlds.size():
		var pid: String = worlds[i]
		var before := intel_level(pid)
		scouting[pid] = 100 if i == 0 else mini(100, before + 50)
		_intel_reveals(pid, before)
		names.append("%s %d%%" % [planets[pid].name, intel_level(pid)])
	var got := ", ".join(names) if not names.is_empty() else "nothing new"
	var text := "Republic Intelligence %s %s. Intel: %s." % ["searched the memory core of" if adm.droid else "questioned", adm.name, got]
	_log(text, "prisoner_intel", {"admiral": adm.name, "worlds": got})
	changed.emit()
	return text


## Sell a prisoner back through the Hutts. Good money, but they return to
## the war, and they remember how you beat them.
func prisoner_ransom(id: String) -> String:
	var adm: Dictionary = Admirals.by_id(id)
	if adm.is_empty() or admirals.get(id, "") != "captured":
		return ""
	var sum: int = Admirals.RANSOM_DROID if adm.droid else Admirals.RANSOM
	credits[REPUBLIC] += sum
	admirals.erase(id)
	_back_to_post(id)
	Brig.ransomed(id)
	if not admiral_grudge.has(id):
		admiral_grudge[id] = {"how": "guns", "at": "your brig"}
	var text := "Ransom: +%d credits. %s returns to the Separatists." % [sum, adm.name]
	_log(text, "prisoner_ransom", {"admiral": adm.name, "credits": sum})
	changed.emit()
	return text


## The world he leads the fleet over, "" = none.
func post_of(id: String) -> String:
	for pid in planets:
		if planets[pid].owner == CIS and String(planets[pid].get("admiral", "")) == id and defence_tier(pid) == "heavy":
			return pid
	return ""


## They give him a fleet again: over his own world, or over one nobody leads.
## Otherwise he waits in the reserve (admiral_at).
func _back_to_post(id: String) -> void:
	if post_of(id) != "":
		return
	var theirs := planets.keys().filter(func(pid): return planets[pid].owner == CIS and defence_tier(pid) == "heavy" and not battles.has(pid))
	var home := String(Admirals.by_id(id).home)
	if home in theirs:
		planets[home].admiral = id
		return
	for pid in theirs:
		if admiral_at(pid).is_empty():
			planets[pid].admiral = id
		if post_of(id) != "":
			return


# ---------------------------------------------------------------- dedicated squadrons

## What this carrier can fly today: the types Pte Vale has the plans for
## (and, for Y-wings, the bay to load them in).
func fighter_kinds(a: Dictionary) -> Array:
	var out := []
	for k in space.CARRIERS.get(a.get("ship", ""), {}).get("types", []):
		var needs := String(space.SQUADRONS[k].get("needs", ""))
		if lab.flies(k) and (needs == "" or ship_has(a, needs)):
			out.append(k)
	return out


## A carrier's own squadron: {kind, name, xp, battles, kills, pilots[uid]}.
## Made the first time it's asked for. Empty for ships without a flight deck,
## and for every ship until you have unlocked a fighter.
func wing_of(a: Dictionary) -> Dictionary:
	var car: Dictionary = space.CARRIERS.get(a.get("ship", ""), {})
	if car.is_empty() or a.get("faction", REPUBLIC) != REPUBLIC:
		return {}
	var can := fighter_kinds(a)
	if can.is_empty():
		return {}
	if a.has("wing") and not a.wing.kind in can:
		a.wing.kind = can[0]
	if not a.has("wing"):
		var names: Array = space.WING_NAMES
		var used := {}
		for o in armies:
			if o.has("wing"):
				used[o.wing.name] = true
		var nm := ""
		for n in names:
			if not used.has("%s Squadron" % n):
				nm = "%s Squadron" % n
				break
		if nm == "":
			nm = "%s Squadron %d" % [names[int(a.id) % names.size()], int(a.id)]
		a.wing = {"kind": car.ready if car.get("ready", "") in can else can[0], "name": nm, "xp": 0, "battles": 0, "kills": 0, "pilots": []}
	return a.wing


## The clones assigned to this ship's squadron who are aboard her right now.
## fit_only: leave out the wounded (they don't fly).
func wing_pilots(a: Dictionary, fit_only := false) -> Array:
	var w: Dictionary = a.get("wing", {})
	var out := []
	if w.is_empty():
		return out
	for sq in a.squads:
		for t in sq.troopers:
			if int(t.uid) in w.pilots and not (fit_only and (not Works.fit(t) or t.get("in_infirmary", false))):
				out.append(t)
	return out


## Pilot clones aboard this ship who aren't in her squadron yet.
func pilot_candidates(a: Dictionary) -> Array:
	var w := wing_of(a)
	var out := []
	if w.is_empty():
		return out
	for sq in a.squads:
		if Brig.guards(sq):
			continue
		for t in sq.troopers:
			if Classes.of(t) == "pilot" and not t.get("hero", false) and not Works.busy(t) and not int(t.uid) in w.pilots:
				out.append(t)
	return out


func wing_seats(a: Dictionary) -> int:
	var w := wing_of(a)
	return int(space.SHIPS[w.kind].craft) if not w.is_empty() else 0


func assign_pilot(a: Dictionary, uid: int) -> String:
	var w := wing_of(a)
	if w.is_empty():
		return ""
	# Tidy up anyone who has left the ship or the army.
	var aboard := wing_pilots(a).map(func(t): return int(t.uid))
	w.pilots = aboard
	if uid in w.pilots:
		return ""
	if w.pilots.size() >= wing_seats(a):
		return "%s: all pilots assigned" % w.name
	var t := trooper_by_uid(uid)
	if t.is_empty():
		return ""
	w.pilots.append(uid)
	changed.emit()
	return "%s now flies with %s." % [t.name, w.name]


func unassign_pilot(a: Dictionary, uid: int) -> void:
	var w: Dictionary = a.get("wing", {})
	if w.is_empty():
		return
	w.pilots.erase(uid)
	changed.emit()


func set_wing_kind(a: Dictionary, kind: String) -> String:
	var w := wing_of(a)
	var car: Dictionary = space.CARRIERS.get(a.get("ship", ""), {})
	if w.is_empty() or not kind in car.get("types", []):
		return ""
	if not lab.flies(kind):
		return "Needs: plans for those fighters"
	var sq: Dictionary = space.SQUADRONS[kind]
	if sq.has("needs") and not ship_has(a, sq.needs):
		return "Needs: %s" % Galaxy.module_name(sq.needs).to_lower()
	for bk in battles:
		for u in battles[bk].units:
			if int(u.get("army_id", -1)) == int(a.id) and u.side == REPUBLIC:
				return "Not available during a battle"
	w.kind = kind
	var seats: int = int(space.SHIPS[kind].craft)
	while w.pilots.size() > seats:
		w.pilots.pop_back()
	changed.emit()
	return "%s now flies %ss." % [w.name, sq.short]


func rename_wing(a: Dictionary, new_name: String, callsign := "") -> void:
	var w := wing_of(a)
	new_name = new_name.strip_edges()
	if w.is_empty() or new_name == "":
		return
	w.name = new_name
	callsign = callsign.strip_edges().replace("\"", "")
	if w.has("callsign") and callsign != "":
		w.callsign = callsign
	changed.emit()


## A dedicated squadron that has made Ace earns a callsign (once). Returns
## the new callsign, or "" if nothing changed.
func wing_callsign_check(a: Dictionary) -> String:
	var w: Dictionary = a.get("wing", {})
	if w.is_empty() or w.has("callsign") or space.wing_level(int(w.get("xp", 0))) < space.WING_RANKS.size() - 1:
		return ""
	var used := {}
	for o in armies:
		if o.has("wing") and o.wing.has("callsign"):
			used[o.wing.callsign] = true
	var free: Array = space.WING_CALLSIGNS.filter(func(c): return not used.has(c))
	if free.is_empty():
		free = space.WING_CALLSIGNS
	w.callsign = free[randi() % free.size()]
	_report("Ace squadron: %s. New callsign: \"%s\"." % [w.name, w.callsign], "wing_callsign",
		{"squadron": w.name, "callsign": w.callsign, "ship": a.name})
	return w.callsign


## After a battle: the pilots who flew earn XP. Anyone shot down is only wounded
## the first time, after that he can die
## (15% won / 35% lost, halved with a med bay aboard).
## shot = the share of the squadron's craft that were lost. Returns lines
## for the result panel.
func wing_after(a: Dictionary, uids: Array, shot: float, won: bool, b: Dictionary) -> Array:
	var lines := []
	var w: Dictionary = a.get("wing", {})
	var odds := (KIA_WON if won else KIA_LOST) * (0.5 if ship_has(a, "medbay") else 1.0)
	var pid: String = b.get("pid", "")
	var flew := 0
	for uid in uids:
		var t := trooper_by_uid(int(uid))
		if t.is_empty():
			continue
		flew += 1
		var down := randf() < shot
		log_fight(t, pid, won, -1, down)
		if down:
			if not t.get("hero", false) and not Cast.safe(t) and t.get("scarred", false) and randf() < odds:
				for o in armies:
					for sq in o.squads:
						sq.troopers.erase(t)
					o.squads = o.squads.filter(func(sq): return not sq.troopers.is_empty())
				w.get("pilots", []).erase(int(uid))
				_killed(t, pid)
				lines.append("Killed: %s, shot down over %s" % [t.name, b.label])
				continue
			t.wounded = true
			t.scarred = true
			lines.append("Wounded: %s, shot down" % t.name)
		award_xp(t, 1 + (1 if won else 0), true)      # (promotions: when the pods are down, SpaceCombat._finish)
	if flew > 0:
		lines.push_front("Pilots flown: %d, with %s. XP: +%d each." % [flew, w.get("name", "the squadron"), 1 + (1 if won else 0)])
	return lines


## Loose worlds firm up once their time is up; their new ships trickle in.
func _tick_tiers() -> void:
	for pid in planets:
		var p: Dictionary = planets[pid]
		if p.owner != CIS or not p.has("tier_until") or _now() < float(p.tier_until):
			continue
		_set_tier(pid, "medium", "building")
		if not battles.has(pid) and knows_ships(pid):
			_log("Intel: Separatist reinforcements on %s. No longer lightly defended." % p.name, "", {"planet": p.name})


## Ships that fled a lost battle regroup at the nearest Separatist world.
func regroup_fleet(from_pid: String, ships: Array) -> void:
	var best := ""
	var bd := INF
	for pid in planets:
		var p: Dictionary = planets[pid]
		if pid == from_pid or p.owner != CIS or battles.has(pid):
			continue
		var d: float = p.pos.distance_to(planets[from_pid].pos)
		if d < bd:
			bd = d
			best = pid
	if best == "":
		return
	for e in ships:
		e.erase("flag")
		planets[best].fleet.append(e)


func _begin_space(pid: String, kind: String, only_army: Dictionary = {}) -> void:
	if battles.has(pid):
		return
	var b: Dictionary = space.start_at(pid, kind, only_army)
	var ours := republic_ships_at(pid)
	_report("⚔ Space battle over %s!" % planets[pid].name, "battle",
		{"planet": planets[pid].name, "ship": ours[0].name if not ours.is_empty() else ("the orbital defences" if planets[pid].owner == REPUBLIC else "the fleet")})
	if not _quiet:
		space_battle.emit(b.key)
	changed.emit()


## Battles to write to the save (developer test battles are never kept).
func _saved_battles() -> Dictionary:
	var out := {}
	for k in battles:
		if not battles[k].get("test", false):
			out[k] = battles[k]
	return out


func _bond_line(b: Dictionary) -> void:
	if space_results.has(b.key) and take_bond():
		space_results[b.key].report.gains.append(BattleReport.FRIENDS)


func space_battle_over(b: Dictionary, won: bool) -> void:
	if b.get("test", false):
		changed.emit()
		return
	if b.kind == "pirate":
		var a := army_by_id(b.get("army_id", -1))
		if not a.is_empty():
			a.erase("interdicted")
		if won:
			var loot := 120 + randi() % 120
			credits[REPUBLIC] += loot
			_report("Pirates defeated. Salvage: +%d credits." % loot)
			if space_results.has(b.key):
				space_results[b.key].report.gains.push_front(["credit", "+%d credits from the wrecks" % loot])
			_won_together()
			_bond_line(b)
		else:
			_report("Defeat: pirates won in deep space")
		changed.emit()
		return
	var pname: String = planets[b.pid].name
	_note_fight(pname, won).space = true
	if won:
		_bond_line(b)
	if b.kind == "relief":
		_relief_over(b, won)
		changed.emit()
		return
	if won:
		if hostile(planets[b.pid].owner):
			_report("Orbit won: %s. Next: land troops, one detachment at a time." % pname, "space_won", {"planet": pname})
			_orbit_won(b)
		else:
			_report("Orbit held: %s" % pname, "space_held", {"planet": pname})
	else:
		if planets[b.pid].owner == REPUBLIC:
			_report("Orbit lost: %s. Enemy troops landing." % pname, "space_lost", {"planet": pname})
		elif b.get("broke_off", false):
			_report("Attack broken off: %s. Fleet falling back for repairs." % pname, "space_lost", {"planet": pname})
		else:
			_report("Space battle lost: %s" % pname, "space_lost", {"planet": pname})
	Emberwake.fought(b, won)
	changed.emit()


## Escape pods come down somewhere: friendly worlds take them in, the enemy
## captures them (until you liberate the world), neutral locals send them home.
func pods_landed(b: Dictionary, pod: Dictionary) -> void:
	var pid: String = b.pid if b.pid != "" else b.get("pod_dest", HOME)
	var p: Dictionary = planets[pid]
	var sq := pod_squad(pod)
	if p.owner == REPUBLIC or p.owner == ALLY:
		take_squad(_garrison(pid), sq)
		_report("Escape pods from %s: landed safely on %s" % [pod.squad, p.name])
	elif hostile(p.owner):
		if not p.has("captives"):
			p.captives = []
		p.captives.append(sq)
		_report("Escape pods from %s: %d troopers captured on %s. Capture the world to free them." % [pod.squad, pod.troopers.size(), p.name])
	elif not json_led and _closest_owned(pid) != "":
		# (Only tracker campaigns have docks to come home through.)
		var to := _closest_owned(pid)
		take_squad(_garrison(to), sq)
		_report("Escape pods on %s: %s crew rescued, flown to %s" % [p.name, pod.squad, planets[to].name])
	else:
		for t in pod.troopers:
			arrivals.append(t)
		_report("Escape pods on %s: %s crew rescued. Return: through the docks." % [p.name, pod.squad])


## Saves from before v0.109: men the locals sent home by way of docks, in a
## campaign that can't build any. They turn up at a garrison after all.
func _bring_in_stranded() -> void:
	if json_led:
		return
	var men := arrivals.filter(func(t): return String(t.get("tracker_id", "")) == "")
	var to := _closest_owned(HOME)
	if men.is_empty() or to == "":
		return
	arrivals = arrivals.filter(func(t): return String(t.get("tracker_id", "")) != "")
	reserves_of(_garrison(to)).troopers.append_array(men)
	_log("Rescued from escape pods: %d men, now on %s" % [men.size(), planets[to].name])


func _garrison(pid: String) -> Dictionary:
	for a in armies_at(pid, REPUBLIC):
		if not a.has("ship"):
			return a
	return add_army({"name": "%s Garrison" % planets[pid].name, "squads": []}, REPUBLIC, pid)


func _liberated(pid: String) -> void:
	var p: Dictionary = planets[pid]
	if p.get("captives", []).is_empty():
		return
	var g := _garrison(pid)
	var n := 0
	for sq in p.captives:
		take_squad(g, sq)
		n += sq.troopers.size()
	p.captives = []
	_report("Prisoners freed: %d, on %s" % [n, p.name], "freed", {"planet": p.name, "n": n})


func nearest_world(a: Dictionary) -> String:
	var tp := transit_pos(a)
	if tp.is_empty():
		return a.planet
	return tp.to if tp.t > 0.5 else tp.from


## A beaten ship falls back to your closest world.
func ship_retreat(a: Dictionary) -> void:
	a.stance = ""
	a.erase("pending_path")
	a.erase("interdicted")
	var home := _closest_owned(a.planet)
	if home == "" or home == a.planet:
		a.path = []
		return
	var r := find_route(a.planet, home, is_small_ship(a), Veteran.blocked(), a.get("faction", "") == REPUBLIC)
	a.path = r.path
	if not r.path.is_empty():
		a.hop = ship_lane_turns(a, a.planet, r.path[0])
	_report("%s: falling back to %s" % [a.name, planets[home].name])


func _repair_ships() -> void:
	_repair_orbitals()
	for a in armies:
		if a.faction != REPUBLIC or not a.has("ship") or not a.has("hull") or in_transit(a) or a.has("repair"):
			continue
		if not planets.has(a.planet) or battles.has(a.planet) or planets[a.planet].owner != REPUBLIC:
			continue
		var mx: float = SpaceStats.max_hull(a)
		if float(a.hull) >= mx:
			continue
		if has_dry_dock(a.planet):
			a.hull = minf(mx, a.hull + mx * REPAIR_DOCK)
			if float(a.hull) >= mx:
				_log("%s: repaired at %s, hull full" % [a.name, planets[a.planet].name], "ship_repaired", {"ship": a.name, "planet": planets[a.planet].name})
		elif float(a.hull) < mx * REPAIR_FIELD_CAP:
			a.hull = minf(mx * REPAIR_FIELD_CAP, a.hull + mx * REPAIR_FIELD)
	# Separatist yards slowly rebuild their worlds' guard ships, towards what
	# the world's tier calls for (the flagship first).
	for pid in planets:
		var p: Dictionary = planets[pid]
		if p.owner != CIS or battles.has(pid) or randf() > 0.12:
			continue
		if armies_at(pid, REPUBLIC).any(func(a): return a.get("stance", "") == "siege"):
			continue   # (not under the guns of the ships that beat them)
		var want := _roll_guard(pid)
		var have: Array = p.get("fleet", [])
		for e in want:
			var n_want := want.filter(func(x): return x.kind == e.kind).size()
			var n_have := have.filter(func(x): return x.kind == e.kind).size()
			if n_have < n_want:
				if e.get("flag", false) and have.any(func(x): return x.get("flag", false)):
					e.erase("flag")
				have.append(e)
				break
		p.fleet = have


# ---------------------------------------------------------------- repairs
# Ships get repaired at your own docks, for free, or at a trade outpost, for
# credits. Over your other worlds the crew patches things up slowly, or you pay
# there too.

const REPAIR_FIELD := 0.04     # hull per war step over a world of yours with no dock
const REPAIR_FIELD_CAP := 0.5  # ...and the crew can't patch her past this
const REPAIR_RUSH_COST := 2.0  # a rush job at an outpost: double the price,
const REPAIR_RUSH_TIME := 0.5  # half the time
const REPAIR_DOCK := 0.2       # hull per war step in your own dry dock
## Credits and minutes for a whole hull at an outpost (you pay for what's missing).
const REPAIR_PRICE := {"shuttle": 90, "dropship": 120, "mixoo": 140, "frigate": 260, "venator": 480, "command": 700}
const REPAIR_MINUTES := {"shuttle": 15, "dropship": 15, "mixoo": 20, "frigate": 30, "venator": 45, "command": 60}
const REPAIR_STANDING := 0.1   # off the price per level of standing with the traders


## A world of yours with a working Republic Dock or Ship Factory (your home
## yards always count).
func has_dry_dock(pid: String) -> bool:
	if not planets.has(pid) or is_station(pid) or planets[pid].owner != REPUBLIC:
		return false
	if pid == HOME:
		return true
	return planets[pid].get("slots", []).any(func(sl): return sl.kind in ["dock", "factory"] and not sl.get("broken", false))


## A trade outpost big enough to take any ship, capitals too.
func big_docks(pid: String) -> bool:
	return is_station(pid) and pid in Galaxy.BIG_DOCKS


func big_dock_names() -> String:
	var out := []
	for id in Galaxy.BIG_DOCKS:
		if planets.has(id):
			out.append(String(planets[id].name))
	return ", ".join(out)


## 0..1: how much of the hull is gone.
func hull_missing(a: Dictionary) -> float:
	var mx: float = SpaceStats.max_hull(a)
	return clampf(1.0 - float(a.get("hull", mx)) / mx, 0.0, 1.0)


## What an outpost would charge to make this ship whole, and how long it
## takes. A rush job costs double and takes half as long.
func repair_quote(a: Dictionary, rush := false) -> Dictionary:
	var miss := hull_missing(a)
	var off := 1.0 - REPAIR_STANDING * float(standing)
	var cost := maxi(10, int(ceil(miss * float(REPAIR_PRICE.get(a.get("ship", ""), 300)) * off / 5.0)) * 5)
	var secs := maxf(120.0, miss * float(REPAIR_MINUTES.get(a.get("ship", ""), 30)) * 60.0)
	if rush:
		cost = int(cost * REPAIR_RUSH_COST)
		secs = maxf(60.0, secs * REPAIR_RUSH_TIME)
	return {"cost": cost, "seconds": secs}


## Why this ship can't buy repairs right now ("" if it can).
func repair_problem(a: Dictionary, rush := false) -> String:
	if a.has("repair"):
		return "Already in the yard"
	if hull_missing(a) < 0.005:
		return "Hull: 100%"
	if in_transit(a) or not planets.has(a.planet):
		return "Dock the ship first"
	if has_dry_dock(a.planet):
		return "Already in repair at your dock. Cost: free."
	if ship_fighting(a) or battles.has(a.planet):
		return "Not available during a battle"
	if not is_station(a.planet) and planets[a.planet].owner != REPUBLIC:
		return "No yard here. Repairs: your worlds or an outpost."
	if credits[REPUBLIC] < int(repair_quote(a, rush).cost):
		return "Not enough credits (%d)" % int(repair_quote(a, rush).cost)
	return ""


## Pay to have the ship repaired: at an outpost, or over any world you hold
## (your own docks do it for nothing). She has to stay docked; if she leaves
## early she keeps what was done, but the fee is gone.
func buy_repair(a: Dictionary, rush := false) -> String:
	var why := repair_problem(a, rush)
	if why != "":
		return why
	var q := repair_quote(a, rush)
	credits[REPUBLIC] -= int(q.cost)
	a.repair = {"at": a.planet, "from": float(a.hull), "start": _now(), "until": _now() + float(q.seconds), "cost": int(q.cost), "rush": rush}
	_log("%s: in the yard at %s%s. Cost: %d credits. Ready in %s." % [a.name, planets[a.planet].name, ", rush job" if rush else "", int(q.cost), duration_text(float(q.seconds))], "repair_bought", {"ship": a.name, "planet": planets[a.planet].name})
	changed.emit()
	return "%s: in the yard%s. Ready in %s." % [a.name, ", rush job" if rush else "", duration_text(float(q.seconds))]


## One line for the ship screens: where she stands on repairs ("" if whole).
func repair_line(a: Dictionary) -> String:
	if not a.has("ship"):
		return ""
	if a.has("repair"):
		return "In the yard. Ready in: %s" % duration_text(maxf(0.0, float(a.repair.until) - _now()))
	var miss := hull_missing(a)
	if miss < 0.005:
		return ""
	if in_transit(a) or not planets.has(a.planet):
		return "Damaged. Repairs: after arrival."
	if ship_fighting(a) or battles.has(a.planet):
		return "Damaged. No repairs during a battle."
	if has_dry_dock(a.planet):
		return "Repairs: free, at your dock. Time: %s." % duration_text(int(ceil(miss / REPAIR_DOCK)) * TICK_SECONDS)
	if is_station(a.planet) or planets[a.planet].owner == REPUBLIC:
		var q := repair_quote(a)
		return "Damaged. Cost: %d credits. Time: %s. Free at your own docks." % [int(q.cost), duration_text(float(q.seconds))]
	return "Damaged. Repairs: your worlds or an outpost."


## Paid repairs run on the real clock (also while you're away).
func _run_repair(a: Dictionary, now: float) -> bool:
	if not a.has("repair"):
		return false
	var job: Dictionary = a.repair
	var mx: float = SpaceStats.max_hull(a)
	var f := clampf((now - float(job.start)) / maxf(1.0, float(job.until) - float(job.start)), 0.0, 1.0)
	if a.planet != String(job.at) or in_transit(a):
		a.erase("repair")
		return true
	a.hull = maxf(float(a.get("hull", mx)), lerpf(float(job.from), mx, f))
	if f < 1.0:
		return false
	a.hull = mx
	a.erase("repair")
	_log("%s: repaired at %s, hull full" % [a.name, planets[job.at].name], "ship_repaired", {"ship": a.name, "planet": planets[job.at].name})
	return true


# ---------------------------------------------------------------- reputation

func ship_rep_level(a: Dictionary) -> int:
	var lvl := 0
	for i in REP_LEVELS.size():
		if int(a.get("rep", 0)) >= REP_LEVELS[i]:
			lvl = i
	return lvl


func ship_rep_name(a: Dictionary) -> String:
	return REP_NAMES[ship_rep_level(a)]


## A ship in a save from before v0.141 keeps the level she had, and is as far
## along to the next one as she was.
static func carry_ship_rep(rep: int) -> int:
	var top := OLD_REP_LEVELS.size() - 1
	for i in range(top, -1, -1):
		var over := rep - int(OLD_REP_LEVELS[i])
		if i == top and over >= 0:
			return int(REP_LEVELS[i]) + over
		if over >= 0:
			return int(REP_LEVELS[i]) + over * (int(REP_LEVELS[i + 1]) - int(REP_LEVELS[i])) / (int(OLD_REP_LEVELS[i + 1]) - int(OLD_REP_LEVELS[i]))
	return rep


func ship_rep_gain(a: Dictionary, n: int) -> void:
	var before := ship_rep_level(a)
	a.rep = int(a.get("rep", 0)) + n
	if ship_rep_level(a) > before:
		_report("Reputation: %s is now %s" % [a.name, ship_rep_name(a)], "ship_rep", {"ship": a.name, "rep": ship_rep_name(a)})


## How scary your ships at a world are, summed.
func fear_at(pid: String) -> int:
	var n := 0
	for a in republic_ships_at(pid):
		n += ship_rep_level(a)
	return n


func ship_has(a: Dictionary, module: String) -> bool:
	return module in a.get("modules", [])


# ---------------------------------------------------------------- stances

## What your ship does at a hostile world: "pass", "scout" or "siege".
func set_stance(a: Dictionary, stance: String) -> String:
	var pid: String = a.planet
	var group := fleet_members(a).filter(func(m): return m.planet == pid and not in_transit(m)) if a.has("fleet") else [a]
	for m in group:
		m.erase("waiting")
	match stance:
		"pass":
			var onward: Array = a.get("pending_path", [])
			if onward.is_empty():
				return "Click a destination, then Pass through"
			for m in group:
				m.stance = "pass"
				m.path = onward.duplicate()
				m.hop = ship_lane_turns(m, pid, onward[0])
				m.erase("pending_path")
				_search_check(m)
			changed.emit()
			return "Passing through %s. Slow in hostile space." % planets[pid].name
		"scout":
			if not is_small_ship(a) or group.size() > 1:
				return "Scouting needs a single small ship"
			a.stance = "scout"
			a.scout_since = _now()
			changed.emit()
			return "%s: scouting %s. Intel and detection risk grow each turn." % [a.name, planets[pid].name]
		"siege":
			for m in group:
				m.stance = "siege"
				m.erase("pending_path")
			if not enemy_ships_at(pid).is_empty():
				_begin_space(pid, "siege")
				return "Stage 1: space battle over %s" % planets[pid].name
			changed.emit()
			return "Enemy warships: none at %s. Stage 2: land troops." % planets[pid].name
	return ""


func awaiting_orders(a: Dictionary) -> bool:
	return a.faction == REPUBLIC and a.has("ship") and not in_transit(a) and a.get("stance", "") == "" \
		and planets.has(a.planet) and (hostile(planets[a.planet].owner) or not enemy_ships_at(a.planet).is_empty()) \
		and not is_station(a.planet) and not battles.has(a.planet) \
		and not (Prologue.active() and a.planet == HOME)   # (what is up there is on the opening's checklist)


## Awaiting orders and not told to Wait: flashes, and clicking it opens the
## orders menu.
func needs_orders(a: Dictionary) -> bool:
	return awaiting_orders(a) and not a.get("waiting", false)


func detectability(a: Dictionary) -> float:
	var d: float = DETECT.get(a.get("ship", ""), 1.0)
	if ship_has(a, "baffles"):
		d *= 0.55
	return d


func cloaked(a: Dictionary) -> bool:
	return float(a.get("cloak_until", 0.0)) > _now()


## Passing through: a ship with lots of upgrades draws a customs patrol.
func _search_check(a: Dictionary) -> void:
	var mods: Array = a.get("modules", [])
	if mods.size() < 2 or cloaked(a):
		return
	if randf() > 0.3 * detectability(a):
		return
	a.hop = int(a.get("hop", 1)) + 6
	var text := "%s searched at %s. Delay: 1 hour." % [a.name, planets[a.planet].name]
	if not ship_has(a, "smuggler_hold") and randf() < 0.5:
		text += " Lost: %s." % Galaxy.module_name(fittings.confiscate(a)).to_lower()
	_report(text)


func intel_level(pid: String) -> int:
	return int(scouting.get(pid, 0))


## The Separatist world nearest this one (not itself), "" if none is left.
func nearest_cis_world(from_pid: String) -> String:
	var best := ""
	var bd := INF
	var at: Vector2 = planets[from_pid].pos if planets.has(from_pid) else planets[HOME].pos
	for pid in planets:
		var p: Dictionary = planets[pid]
		if p.owner != CIS or pid == from_pid or p.get("kind", "") == "station" or Veteran.shut(pid):
			continue
		var d: float = at.distance_to(p.pos)
		if d < bd:
			bd = d
			best = pid
	return best


## Crossing 50% intel on a loosely held world: your scouts tell you it's soft.
func _intel_reveals(pid: String, before: int) -> void:
	if before < 50 and intel_level(pid) >= 50 and defence_tier(pid) == "loose":
		_report("Intel: %s is lightly defended. %s" % [planets[pid].name, tier_reason(pid)], "loose_found",
			{"planet": planets[pid].name, "why": tier_reason(pid)})


func _run_scouting() -> void:
	for a in armies.duplicate():
		if a.get("stance", "") != "scout" or in_transit(a):
			continue
		var pid: String = a.planet
		var before := intel_level(pid)
		scouting[pid] = mini(100, before + 10)
		_intel_reveals(pid, before)
		if before < 100 and intel_level(pid) >= 100:
			_report("Scouting complete: %s. Weak spots found: +15%% damage in space." % planets[pid].name, "scouted", {"planet": planets[pid].name, "ship": a.name})
		if cloaked(a):
			continue
		var risk := 0.02 * detectability(a) * (1.0 + intel_level(pid) / 50.0)
		if randf() < risk:
			a.stance = ""
			_report("%s was detected at %s" % [a.name, planets[pid].name], "spotted", {"ship": a.name, "planet": planets[pid].name})
			if not enemy_ships_at(pid).is_empty():
				_begin_space(pid, "scout", a)
			else:
				ship_retreat(a)


## Ships waiting at the edge of a hostile system can be found.
func _run_holding() -> void:
	for a in armies:
		if not awaiting_orders(a) or cloaked(a):
			continue
		if randf() < 0.015 * detectability(a) and not enemy_ships_at(a.planet).is_empty():
			_report("%s was detected at %s" % [a.name, planets[a.planet].name])
			_begin_space(a.planet, "clash")


# ---------------------------------------------------------------- fleets

func fleet_members(a: Dictionary) -> Array:
	if not a.has("fleet"):
		return [a]
	return armies.filter(func(m): return m.get("fleet", -1) == a.fleet)


## Group every ship of yours at this world into one fleet.
## The formation a group of ships starts a battle in (their fleet's, if any).
func fleet_formation(list: Array) -> String:
	for a in list:
		var fid: int = a.get("fleet", -1)
		if fid != -1 and fleets.has(str(fid)):
			return fleets[str(fid)].get("formation", "line")
	return "line"


func set_fleet_formation(a: Dictionary, f: String) -> void:
	var fid: int = a.get("fleet", -1)
	if fid != -1 and fleets.has(str(fid)):
		fleets[str(fid)].formation = f
		queue_save()


## How a ship picks targets on its own in space battles (Galaxy.DOCTRINES).
func set_doctrine(a: Dictionary, d: String) -> void:
	a.doctrine = d
	for b in battles.values():
		for u in b.units:
			if u.get("army_id", -1) == a.id:
				u.doctrine = d
	queue_save()
	changed.emit()


## The defence plan for one of your worlds: formation, hand-placed ship
## positions (map units, by army id) and what the orbital batteries shoot.
func defence_plan(pid: String) -> Dictionary:
	var p: Dictionary = planets[pid]
	if not p.has("defence_plan"):
		p.defence_plan = {"formation": "line", "layout": {}, "battery_doctrine": "nearest"}
	return p.defence_plan


func form_fleet(a: Dictionary) -> String:
	if in_transit(a):
		return "Fleets can only be formed in orbit"
	var here := republic_ships_at(a.planet).filter(func(m): return not in_transit(m))
	if here.size() < 2:
		return "Needs: 2 ships at the same world"
	var fid: int = a.get("fleet", -1)
	if fid == -1:
		fid = _next_fleet
		_next_fleet += 1
		fleets[str(fid)] = {"name": "Fleet %d" % fid}
	for m in here:
		m.fleet = fid
	changed.emit()
	return "%s formed with %d ships." % [fleet_name(a), here.size()]


func leave_fleet(a: Dictionary) -> void:
	var fid = a.get("fleet", -1)
	a.erase("fleet")
	var left := armies.filter(func(m): return m.get("fleet", -2) == fid)
	if left.size() < 2:
		for m in left:
			m.erase("fleet")
		fleets.erase(str(fid))
	changed.emit()


func fleet_name(a: Dictionary) -> String:
	if not a.has("fleet"):
		return ""
	return fleets.get(str(a.fleet), {}).get("name", "Fleet")


# ---------------------------------------------------------------- stage 3: counter-attacks

func _plan_counter_attack(pid: String) -> void:
	planets[pid].counter_at = _now() + randf_range(3600.0, 3.0 * 3600.0) * Soi.wait_for(pid)


func _run_counter_attacks() -> void:
	for pid in planets:
		var p: Dictionary = planets[pid]
		if not p.has("counter_at") or _now() < float(p.counter_at):
			continue
		p.erase("counter_at")
		if p.owner != REPUBLIC:
			continue
		var from := ""
		for l in p.links:
			if planets[l].owner == CIS:
				from = l
				break
		if from == "":
			continue
		var droids := make_droid_army(2)
		var f := add_army({"name": "Counter-attack Fleet", "squads": droids.squads,
			"ships": Soi.they_send(pid, [{"kind": "munificent"}, {"kind": "vulture"}])}, CIS, from)
		if Soi.never_let_go(pid):
			_plan_counter_attack(pid)
		var due := _launch(f, [pid])
		_report("Stage 3: counter-attack on %s, from %s. ETA: %s." % [p.name, planets[from].name, _turns(due)], "counter", {"planet": p.name, "staging": planets[from].name})


# ---------------------------------------------------------------- orbital support

## Bombardment from orbit, for either side: warships alone over a world give
## their side fire support calls in the ground battle. A space battle
## overhead means nobody gets any.
const STRIKE_WEIGHT := {"venator": 1.0, "command": 1.0, "frigate": 0.5, "mixoo": 0.5}
const STRIKE_CLS := {"capital": 1.0, "medium": 0.5}
const STRIKE_MAX := 3
const STRIKE_HITS := 3          # what one call is worth in a dice battle
## A planetary shield that outlived the space battle keeps your guns off the
## surface until the fleet cuts a hole in it.
const SHIELD_CUT_SECS := {"medium": 2700.0, "heavy": 5400.0}


## The planet's own guns (turbolasers and shields you installed).
func ground_guns(pid: String) -> int:
	if not planets.has(pid) or planets[pid].owner != REPUBLIC:
		return 0
	return int(planets[pid].get("defence", 0))


## Who holds the sky over a world, and what that's worth on the ground.
## state: ours, theirs, contested (a space battle overhead) or none.
func orbit_state(pid: String) -> Dictionary:
	var out := {"state": "none", "strikes": 0, "foe_strikes": 0, "shield": false, "shield_left": 0.0, "line": "", "short": ""}
	if not planets.has(pid) or is_station(pid):
		return out
	var p: Dictionary = planets[pid]
	var ours := 0.0
	for a in republic_ships_at(pid):
		ours += float(STRIKE_WEIGHT.get(a.get("ship", ""), 0.0))
	var theirs := 0.0
	for e in enemy_ships_at(pid):
		theirs += float(STRIKE_CLS.get(space.cls_of(e.kind), 0.0))
	if battles.has(pid) or (ours > 0.0 and theirs > 0.0):
		out.state = "contested"
		out.short = "Orbit: contested"
		out.line = "Orbit: contested. No fire support for either side."
	elif ours > 0.0:
		out.state = "ours"
		out.short = "Orbit: ours"
		out.strikes = mini(STRIKE_MAX, ceili(ours))
		if hostile(p.owner) and p.get("planet_shield", false):
			out.shield = true
			out.strikes = 0
			out.shield_left = maxf(0.0, float(p.get("shield_cut_at", _now())) - _now())
			out.line = "Orbit: ours. Planetary shield: up. Fire support in: %s." % duration_text(out.shield_left)
		else:
			out.line = "Orbit: ours. Fire support: %d strike%s." % [out.strikes, "" if out.strikes == 1 else "s"]
	elif theirs > 0.0:
		out.state = "theirs"
		out.short = "Orbit: enemy"
		out.foe_strikes = mini(STRIKE_MAX, ceili(theirs))
		out.line = "Orbit: enemy. Bombardments: %d." % TeamSize.few(int(out.foe_strikes))      # (as many as come down on one detachment)
	return out


## Extras Hunker's calls earned for the next ground fight here (an extra
## fire support call, a strafing run). Taken once.
func take_ground_bonus(pid: String) -> Dictionary:
	var out := {"strikes": 0, "strafe": false}
	if not planets.has(pid):
		return out
	var p: Dictionary = planets[pid]
	out.strikes = int(p.get("strike_bonus", 0))
	out.strafe = bool(p.get("strafe", false))
	p.erase("strike_bonus")
	p.erase("strafe")
	return out


## You won the space stage over a hostile world: the shield (if it's still
## standing) starts to come down, and the Separatists may send help.
func _orbit_won(b: Dictionary) -> void:
	var p: Dictionary = planets[b.pid]
	if b.get("goals", {}).get("shield_down", false):
		p.planet_shield = false
		p.erase("shield_cut_at")
	elif p.get("planet_shield", false):
		var secs: float = SHIELD_CUT_SECS.get(String(b.get("tier", "")), 2700.0)
		p.shield_cut_at = _now() + secs
		_log("%s: planetary shield up. Fire support in: %s." % [p.name, duration_text(secs)])
	_plan_relief(b.pid)


func _run_shield_cuts() -> void:
	for pid in planets:
		var p: Dictionary = planets[pid]
		if not p.has("shield_cut_at"):
			continue
		if not hostile(p.owner) or not p.get("planet_shield", false):
			p.erase("shield_cut_at")
			continue
		var sky := orbit_state(pid)
		if sky.state == "contested":
			continue
		if sky.state != "ours":
			p.erase("shield_cut_at")   # the fleet left: the shield closes up again
			continue
		if _now() >= float(p.shield_cut_at):
			p.planet_shield = false
			p.erase("shield_cut_at")
			_log("Planetary shield down: %s. Fire support available." % p.name, "shield_cut", {"planet": p.name})


# ---------------------------------------------------------------- relief fleets

## Relief fleets. After you win the space stage, a nearby Separatist world may
## send ships to take the orbit back. The ground fight carries on underneath.
const RELIEF_ODDS := {"loose": 0.35, "medium": 0.65, "heavy": 0.9}
const RELIEF_SHIPS := {"loose": 2, "medium": 3, "heavy": 4}
const RELIEF_DELAY := [1200.0, 3000.0]
const PULL_OUT_WOUNDS := 0.25


## The Separatist world a relief fleet would come from: a neighbour first,
## otherwise the closest one.
func relief_source(pid: String) -> String:
	var best := ""
	var bd := INF
	for l in planets[pid].links:
		var q: Dictionary = planets[l]
		if q.owner != CIS or is_station(l) or battles.has(l):
			continue
		var d: float = q.pos.distance_to(planets[pid].pos)
		if d < bd:
			bd = d
			best = l
	if best != "":
		return best
	for other in planets:
		var q: Dictionary = planets[other]
		if other == pid or q.owner != CIS or is_station(other) or battles.has(other):
			continue
		var d: float = q.pos.distance_to(planets[pid].pos)
		if d < bd and not find_route(other, pid, false).path.is_empty():
			bd = d
			best = other
	return best


func _plan_relief(pid: String, force := false) -> bool:
	var p: Dictionary = planets[pid]
	if p.owner != CIS or (p.has("relief") and not force):
		return false
	var tier := defence_tier(pid)
	if not force:
		# The thin frontier posts of a campaign's first days get no help.
		if p.get("tier_why", "") == "frontier" or randf() > float(RELIEF_ODDS.get(tier, 0.5)):
			p.relief = {"done": true}
			return false
	if relief_source(pid) == "":
		return false
	p.relief = {"at": _now() + (0.0 if force else randf_range(RELIEF_DELAY[0], RELIEF_DELAY[1])), "tier": tier}
	return true


## The ships a relief fleet takes: spare guard ships of the staging world
## (never its flagship), topped up from the yards if it has none to give.
func _relief_ships(from: String, tier: String) -> Array:
	var want: int = int(RELIEF_SHIPS.get(tier, 2))
	var src: Array = planets[from].get("fleet", [])
	var spare := src.filter(func(e): return not e.get("flag", false))
	spare.sort_custom(func(x, y): return float(space.stats(x.kind).size) > float(space.stats(y.kind).size))
	var out := []
	for e in spare:
		if out.size() >= want:
			break
		out.append(e)
		src.erase(e)
	if not out.any(func(e): return space.is_big(e.kind)):
		out.push_front({"kind": "munificent"})
	if out.size() < 2:
		out.append({"kind": "vulture"})
	if tier == "heavy" and out.size() < want:
		out.append({"kind": "recusant"})
	for e in out:
		e.erase("flag")
	out[0].flag = true
	return out


func _run_reliefs() -> void:
	for pid in planets:
		var p: Dictionary = planets[pid]
		if not p.has("relief"):
			continue
		# The siege is over one way or the other: forget it (a fleet that's
		# already on its way still arrives).
		if p.owner != CIS or armies_at(pid, REPUBLIC).is_empty():
			if not p.relief.has("army") or army_by_id(int(p.relief.army)).is_empty():
				p.erase("relief")
			continue
		if not p.relief.has("at") or _now() < float(p.relief.at):
			continue
		_launch_relief(pid)


## Sends the relief fleet on its way. now = it drops out of hyperspace at
## once (developer menu). Returns "" or why it couldn't.
func _launch_relief(pid: String, now := false) -> String:
	var p: Dictionary = planets[pid]
	var from := relief_source(pid)
	if from == "":
		p.relief = {"done": true}
		return "No Separatist world can reach %s" % p.name
	var tier := String(p.get("relief", {}).get("tier", defence_tier(pid)))
	var f := add_army({"name": "Relief Fleet", "squads": [], "ships": _relief_ships(from, tier), "relief": pid}, CIS, from)
	p.relief = {"army": f.id, "from": from}
	if now:
		f.planet = pid
		_relief_arrives(f)
		return ""
	var due := _turns(_launch(f, find_route(from, pid, false).path))
	_report("Separatist relief fleet: %s to %s. ETA: %s." % [planets[from].name, p.name, due],
		"relief", {"planet": p.name, "staging": planets[from].name, "eta": due})
	return ""


## The relief fleet drops out of hyperspace. Its ships join the world's
## guard; if yours are in orbit, they fight for it.
func _relief_arrives(a: Dictionary) -> void:
	var pid: String = a.planet
	var p: Dictionary = planets[pid]
	armies.erase(a)
	var from := String(p.get("relief", {}).get("from", ""))
	if p.owner != CIS:
		# Too late: the world has fallen. They go back where they came from.
		if from != "" and planets[from].owner == CIS:
			for e in a.ships:
				e.erase("flag")
				planets[from].fleet.append(e)
		p.erase("relief")
		_log("Separatist relief fleet turned back from %s" % p.name)
		return
	if not p.has("fleet"):
		p.fleet = []
	if p.fleet.any(func(e): return e.get("flag", false)):
		for e in a.ships:
			e.erase("flag")
	p.fleet.append_array(a.ships)
	p.relief = {"done": true, "from": from}
	if republic_ships_at(pid).is_empty() or battles.has(pid):
		return
	var b: Dictionary = space.start_at(pid, "relief")
	_report("⚔ Relief fleet arrived. Space battle over %s. Ground troops: no fire support." % p.name, "battle",
		{"planet": p.name, "ship": republic_ships_at(pid)[0].name})
	if not _quiet:
		space_battle.emit(b.key)
	changed.emit()


## How a relief battle ended. Won: the sky stays yours. Lost: the fleet is
## driven off and the landing force comes out with it, under fire.
func _relief_over(b: Dictionary, won: bool) -> void:
	var p: Dictionary = planets[b.pid]
	if won:
		_report("Relief fleet defeated over %s. Orbit: ours." % p.name, "space_held", {"planet": p.name})
		return
	var ground := enemies_at(b.pid).any(func(a): return army_size(a) > 0)
	var hurt := 0
	for t in _landing_squad(b):
		if t.get("wounded", false) or t.get("hero", false):
			continue
		if randf() < (PULL_OUT_WOUNDS if ground else PULL_OUT_WOUNDS * 0.4):
			t.wounded = true
			t.scarred = true
			hurt += 1
	p.erase("siege")
	p.erase("shield_cut_at")
	landing_choice.erase(b.pid)
	_prizes_retaken(b.pid)
	_report("Orbit lost: %s. Landing force evacuated. Wounded: %d." % [p.name, hurt], "relief_lost", {"planet": p.name, "n": hurt})
	relief_lost.emit(b.pid)


## The detachment that was on the ground when a relief battle was lost: the
## one you picked to land, otherwise the biggest fit one that was there.
func _landing_squad(b: Dictionary) -> Array:
	var pick: Dictionary = landing_choice.get(b.pid, {})
	var best := {}
	var most := 0
	for u in b.units:
		if u.side != REPUBLIC or not u.has("army_id"):
			continue
		var a := army_by_id(int(u.army_id))
		if a.is_empty():
			continue
		for sq in a.squads:
			if not pick.is_empty() and int(pick.army) == int(a.id) and String(pick.squad) == String(sq.name):
				return landing_team({"squad": sq})
			var worth := team_worth(sq)
			if worth > most:
				most = worth
				best = {"squad": sq}
	return landing_team(best)


# ---------------------------------------------------------------- pirates

func _pirate_odds(a: Dictionary, base: float) -> float:
	# A famous ship scares off the small fry: raids get rarer (but nastier).
	return base * maxf(0.2, 1.0 - 0.2 * ship_rep_level(a)) * (0.5 if ship_has(a, "sensors") else 1.0) * float(diff().pirates)


func _maybe_interdict(a: Dictionary) -> void:
	if randf() > _pirate_odds(a, 0.012):
		return
	a.interdicted = true
	_new_encounter(a, "interdict")


func _maybe_board(a: Dictionary) -> void:
	if randf() > _pirate_odds(a, 0.07):
		return
	_new_encounter(a, "board")


func _new_encounter(a: Dictionary, kind: String) -> void:
	var lvl := ship_rep_level(a)
	var ships := ["corsair"]
	for i in lvl:
		ships.append("pirate_frigate" if i % 2 == 0 else "corsair")
	var e := {"id": next_space_id(), "army_id": a.id, "kind": kind,
		"captain": PIRATE_CAPTAINS[randi() % PIRATE_CAPTAINS.size()], "ships": ships,
		"boarders": 4 + lvl * 2, "toll": 150 + 60 * lvl + randi() % 80, "mood": 0, "talks": 0, "at": _now(),
		"xp": [0, 4, 10, 20, 34][mini(lvl, 4)] + randi() % 5}   # famous ships draw seasoned crews
	encounters.append(e)
	_report("%s: call from %s, open channel" % [a.name, e.captain])
	if not _quiet:
		encounter.emit(e)


func encounter_by_id(id: int) -> Dictionary:
	for e in encounters:
		if e.id == id:
			return e
	return {}


func _end_encounter(e: Dictionary) -> void:
	encounters.erase(e)
	var a := army_by_id(e.army_id)
	if not a.is_empty():
		a.erase("interdicted")
	changed.emit()


func pay_toll(e: Dictionary) -> String:
	if credits[REPUBLIC] < e.toll:
		return "Not enough credits: %d" % e.toll
	credits[REPUBLIC] -= e.toll
	_end_encounter(e)
	return "%s takes the %d credits. \"Pleasure doing business, Republic.\"" % [e.captain, e.toll]


## Talking: bluff, haggle or threaten. Returns {"text", "done", "fight"}.
func talk(e: Dictionary, how: String) -> Dictionary:
	e.talks += 1
	var a := army_by_id(e.army_id)
	var rep := ship_rep_level(a) if not a.is_empty() else 0
	var roll := randf()
	match how:
		"haggle":
			if roll < 0.55:
				e.toll = int(e.toll * 0.6)
				return {"text": "\"Fine, fine. %d and we never saw each other.\"" % e.toll, "done": false}
			e.toll = int(e.toll * 1.2)
			return {"text": "\"Haggling with a gun to your head? Price just went up: %d.\"" % e.toll, "done": false}
		"threaten":
			if roll < 0.2 + 0.15 * rep:
				_end_encounter(e)
				return {"text": "There's a long pause. \"...Not worth it. Move along.\" The raiders peel away.", "done": true}
			return {"text": "\"Big words from a little ship. Let's see them.\"", "done": true, "fight": true}
		"bluff":
			if roll < 0.35:
				_end_encounter(e)
				return {"text": "\"A Republic battle group right behind you? ...We're leaving.\" It worked!", "done": true}
			e.toll = int(e.toll * 1.3)
			return {"text": "\"Nice try. Your sensor ghost isn't fooling anyone. %d credits.\"" % e.toll, "done": e.talks >= 3, "fight": e.talks >= 3}
	return {"text": "", "done": false}


## Fight it out: interdictions become a space battle; boardings a fight aboard.
func fight_pirates(e: Dictionary) -> String:
	var a := army_by_id(e.army_id)
	encounters.erase(e)
	if a.is_empty():
		return ""
	if e.kind == "interdict":
		var b: Dictionary = space.start_pirates(a, e)
		if not _quiet:
			space_battle.emit(b.key)
		changed.emit()
		return b.key
	return "board"


## The crew fought off (or lost to) boarders.
func finish_boarding(e: Dictionary, won: bool) -> void:
	var a := army_by_id(e.army_id)
	if a.is_empty():
		return
	if won:
		var loot := 80 + randi() % 120
		credits[REPUBLIC] += loot
		ship_rep_gain(a, 2)
		_report("Boarders repelled: %s. Loot: +%d credits." % [a.name, loot])
	else:
		var take := mini(credits[REPUBLIC], e.toll * 2)
		credits[REPUBLIC] -= take
		_report("%s overrun by pirates. Lost: %d credits." % [a.name, take])
	a.erase("interdicted")
	changed.emit()


# ================================================================ prizes: boarding crippled ships

## A big Separatist ship that is crippled in a battle you win stays adrift over
## the world. For a few hours you can send a detachment aboard to take her and
## whoever commands her (a fight on her deck, see battle.gd), let Hunker run the
## boarding by the dice, or strip her from outside.
## A ship you take is towed home and sold to the Republic: triple salvage, a
## schematic, intel on the nearest Separatist world, and Senate support. No ship
## joins your fleet from it.
signal prize_adrift(pid: String)          # a ship was left adrift (the hub shows its PRIZES button)

const PRIZE_SECS := 4.0 * 3600.0          # how long she drifts before her droids get her under way
const PRIZE_DECK := {"munificent": "frigate", "recusant": "frigate", "providence": "capital", "subjugator": "super", "lucrehulk": "super",
	"venator": "capital"}   # (only the Emberwake: no other Venator flies for them)
const PRIZE_PARTY := {"frigate": 8, "capital": 10, "super": 12}      # the boarding party PRIZE_CREW is made for (prize_room: how many go in)
const PRIZE_CREW := {"frigate": 15.0, "capital": 18.0, "super": 23.0}   # droids aboard at full strength
const PRIZE_SENATE := {"frigate": 4, "capital": 7, "super": 10}      # Senate support for the hull
const PRIZE_INTEL := {"frigate": 25, "capital": 35, "super": 50}     # intel on the nearest Separatist world
const PRIZE_SPREAD := {"frigate": 1.0, "capital": 0.8, "super": 0.7}      # the dice: how much of her crew you meet at a time
const PRIZE_CATCH := {"frigate": 0.5, "capital": 0.4, "super": 0.2}   # the dice: catching the leader once she's taken
const PRIZE_CREDITS := 240                # per point of ship size (stripping her gives 80)
const PRIZE_SUPPLIES := 36                # (stripping gives 12)
const PRIZE_LOOT := 150                   # credits per strongbox found aboard
const PRIZE_RECORDS := {"credits": 100, "intel": 15}   # the ship's computer, records copied: yours whoever wins, if anybody gets out
const PRIZE_BOUNTY := 200                 # for a captain or tactical droid who isn't a named admiral
const PRIZE_AUTO_ODDS := 0.6              # Hunker only boards on his own with odds this good
## Made-up names (not canon): the Separatists name ships like ledgers.
const PRIZE_NAMES := ["Iron Tithe", "Ledger of Ruin", "Quiet Dividend", "Ninth Collateral", "Lawful Seizure", "Compound Interest",
	"Foreclosure", "Guild's Patience", "Cold Arithmetic", "Writ of Passage", "Margin Call", "Unpaid Debt", "Silent Partner",
	"Hostile Tender", "Final Audit", "Bonded Cargo", "Open Account", "Sum of Parts", "Dead Reckoner", "Price of Peace"]
## Your first boardings are easier: the share of her crew still working, by how
## many ships you have taken so far, and by difficulty.
const PRIZE_EASE := [0.55, 0.7, 0.85]
const PRIZE_DIFF := {"acolyte": 0.8, "warrior": 0.9, "master": 1.0, "lord": 1.1}
## The first ship you ever board, by difficulty: this many droids for a
## detachment of four, her commander included.
const PRIZE_FIRST := {"acolyte": 6.0, "warrior": 7.0, "master": 9.0, "lord": 10.0}
const PRIZE_GREEN := 2                    # ... and for this many she has one B2, and nothing nastier


## Can this kind of ship be boarded at all? Frigates and capital ships of the
## droid navy only.
func prize_kind(kind: String) -> bool:
	return PRIZE_DECK.has(kind)


## Leave a crippled ship adrift over the world of battle b. admiral: the id
## of the named admiral aboard, if she was their flagship. how: how the space
## battle was won (an admiral who escapes remembers).
func add_derelict(b: Dictionary, u: Dictionary, admiral := "", how := "") -> Dictionary:
	var p: Dictionary = planets[b.pid]
	var deck := String(PRIZE_DECK.get(u.kind, "frigate"))
	flags.prize_n = int(flags.get("prize_n", 0)) + 1
	var used := []
	for o in derelicts():
		used.append(o.name)
	var names: Array = PRIZE_NAMES.filter(func(n): return not used.has(n))
	if names.is_empty():
		names = PRIZE_NAMES
	var d := {"id": int(flags.prize_n), "pid": b.pid, "kind": u.kind, "class": String(space.stats(u.kind).name),
		"name": String(names[randi() % names.size()]), "deck": deck, "size": float(space.stats(u.kind).size),
		"flag": u.get("flag", false), "admiral": admiral, "how": how, "garrison": randf_range(0.75, 1.0),
		"until": _now() + PRIZE_SECS, "tried": 0, "seed": randi() & 0x3fffffff}      # (seed: her map, see DeckPlans)
	var adm: Dictionary = Admirals.by_id(admiral)
	if not adm.is_empty():
		d.leader = {"name": String(adm.name), "droid": bool(adm.droid)}
	else:
		d.leader = _tactical_droid()
	if String(u.get("story", "")) != "":
		Emberwake.dress_prize(d)   # Hunker's
	d.habit = DeckPlans.habit(d)
	if d.habit == "bridge" and prize_green(d):
		d.habit = "book"         # (one heavy at the bridge is enough on your first two)
	if not p.has("derelicts"):
		p.derelicts = []
	p.derelicts.append(d)
	return d


## Whoever commands a ship with no named admiral aboard is a tactical droid.
func _tactical_droid() -> Dictionary:
	return {"name": "Tactical droid T%s-%02d" % [["X", "A", "J"][randi() % 3], randi_range(10, 99)], "droid": true}


## Ships from an older save get theirs too.
func _sync_prizes() -> void:
	for d in derelicts():
		if d.has("leader") and not d.leader.get("droid", true) and String(d.get("admiral", "")) == "" and not d.has("story"):
			d.leader = _tactical_droid()


## How many of a detachment go aboard a ship this size: all it has room for
## (TeamSize). The big detachments of a tracker campaign: PRIZE_PARTY.
func prize_room(deck: String) -> int:
	return int(PRIZE_PARTY.get(deck, 8)) if json_led else TeamSize.limit()


## PRIZE_CREW is the crew for a boarding party of eight or more. A smaller
## detachment meets this part of it. Fitted to fights by the computer with new
## clones (25 to 40 a number): four men take her about 8 times in 10 and lose 1
## or 2 on the way, six the same, eight nearly always.
const PRIZE_SHARE := {4: {"frigate": 0.86, "capital": 0.82, "super": 0.7}, 6: {"frigate": 0.95, "capital": 1.0, "super": 0.87}}

func prize_share(deck: String) -> float:
	return float(PRIZE_SHARE.get(prize_room(deck), {}).get(deck, 1.0))


## How many droids are left aboard, as a share of a full crew.
func prize_strength(d: Dictionary) -> float:
	var g := float(d.get("garrison", 1.0))
	if d.get("test", false):
		return g
	var n := int(flags.get("boardings", 0))
	var gentle: float = 1.0 if d.has("story") or n >= PRIZE_EASE.size() else float(PRIZE_EASE[n])
	return g * minf(prize_share(String(d.get("deck", "frigate"))), gentle) * (1.0 if d.has("story") else float(PRIZE_DIFF.get(difficulty, 1.0)))


## ... and as a number: the bridge guard is always at its post.
func prize_crew(d: Dictionary) -> float:
	if must_board(d):
		# (A LEGO campaign goes in with eight, but the ships after this one start
		# gentle: only a little more.)
		return maxf(4.0, float(PRIZE_FIRST.get(difficulty, 9.0)) * (1.0 if prize_room("frigate") <= TeamSize.START else 1.1) * float(d.get("garrison", 1.0)))
	# (Never fewer than the guard, two more and whoever commands her: Battle.garrison.)
	var least := prize_guards(d) + (3.0 if d.has("leader") and not d.get("leader_gone", false) else 2.0)
	return maxf(least, prize_guards(d) + (float(PRIZE_CREW[String(d.get("deck", "frigate"))]) - 2.0) * prize_strength(d) * (DeckPlans.FULL if DeckPlans.habit(d) == "full" else 1.0))


## B2s at the bridge: two, one for a detachment of four and on your first boardings.
func prize_guards(d: Dictionary) -> float:
	return 1.0 if prize_green(d) else float(TeamSize.few(2, mini(TeamSize.MOST, prize_heads(d))))


## How many clones come aboard her (d.men: a test with made-up ones).
func prize_heads(d: Dictionary) -> int:
	return int(d.men) if d.has("men") else prize_room(String(d.get("deck", "frigate")))


## Only four of them: the B2 at the bridge is an ordinary one, and there are
## fewer of the hard ones (DeckDroids).
func prize_small(d: Dictionary) -> bool:
	return prize_heads(d) <= TeamSize.START


## Is this one of your first boardings?
func prize_green(d: Dictionary) -> bool:
	return d.get("green", false) or (not d.get("test", false) and not d.has("story") and int(flags.get("boardings", 0)) < PRIZE_GREEN)


## The first ship of the campaign, over Anaxes (Prologue.first_prize): she has
## to be boarded, and by you. Nobody strips her, the dice don't take her and
## she doesn't drift off.
func must_board(d: Dictionary) -> bool:
	return d.get("first", false)


## Nobody left over there who can go aboard her: Hunker's medics see to them
## (a fight you have to win can't be shut because everyone is in a bunk).
## Returns how many are back on their feet.
func patch_boarders(pid: String) -> int:
	var n := 0
	for a in armies_at(pid, REPUBLIC):
		for sq in a.get("squads", []):
			for t in sq.troopers:
				if t.get("wounded", false):
					t.erase("wounded")
					t.erase("in_infirmary")
					n += 1
		a.erase("medbay")
	for s in planets[pid].get("slots", []):
		if String(s.kind) == "infirmary":
			infirmary_patients(s).clear()
	return n


## Ships adrift: over one world, or everywhere (soonest gone first).
func derelicts(pid := "") -> Array:
	var out := []
	for k in planets:
		if pid == "" or k == pid:
			out.append_array(planets[k].get("derelicts", []))
	out.sort_custom(func(x, y): return float(x.until) < float(y.until))
	return out


func derelict_by_id(id: int) -> Dictionary:
	for d in derelicts():
		if int(d.id) == id:
			return d
	return {}


## "the Munificent frigate Iron Tithe"
func prize_title(d: Dictionary) -> String:
	return "%s %s" % [String(d.get("class", "ship")), String(d.get("name", ""))]


func prize_left(d: Dictionary) -> float:
	return maxf(0.0, float(d.get("until", 0.0)) - _now())


func _prize_gone(d: Dictionary) -> void:
	var p: Dictionary = planets.get(String(d.get("pid", "")), {})
	if p.has("derelicts"):
		p.derelicts.erase(d)
		if p.derelicts.is_empty():
			p.erase("derelicts")
	changed.emit()


## Detachments that could go aboard a ship adrift over pid, best first:
## [{army, squad, fit, power}].
func prize_parties(pid: String) -> Array:
	var out := []
	for a in armies_at(pid, REPUBLIC):
		for sq in a.get("squads", []):
			if Brig.guards(sq):
				continue
			var men: Array = sq.troopers.filter(func(t): return Works.fit(t))
			if not json_led:
				men = TeamSize.landing(men)
			if not men.is_empty():
				out.append({"army": a, "squad": sq, "fit": men.size(), "power": men.reduce(func(n, t): return n + _prize_man(t), 0.0)})
	# (the reserves last: they go if you say so)
	out.sort_custom(func(x, y):
		if x.squad.get("spare", false) != y.squad.get("spare", false):
			return y.squad.get("spare", false)
		return float(x.power) > float(y.power))
	return out


## What one man is worth in a corridor fight, for the dice (a corporal = 1).
func _prize_man(t: Dictionary) -> float:
	var r: Dictionary = rank_info(String(t.rank))
	var v := (5.0 + float(r.hp)) / 5.0 * (65.0 + float(r.bonus)) / 68.0
	return v * float({"arc": 1.4, "commando": 1.4, "ordnance": 1.25, "heavy": 1.2, "sniper": 1.1}.get(Classes.of(t), 1.0))


## Why nobody can go aboard right now ("" if someone can). Whoever is to be
## taken alive over there needs a cell to go to.
func prize_problem(d: Dictionary) -> String:
	var pid := String(d.pid)
	if battles.has(pid):
		return "Space battle over %s. Gunships can't land." % planets[pid].name
	if Brig.catch_on(d) and not Brig.working():
		return Brig.problem()
	if prize_parties(pid).is_empty():
		return "No detachment ready in orbit of %s%s" % [planets[pid].name, "" if Works.hands() == 0 else ". Troopers at work: %d" % Works.hands()]
	return ""


## The men of a detachment who'd go aboard: the fit ones, in the order they
## land anywhere, as many as there's room for.
func prize_men(d: Dictionary, sq: Dictionary) -> Array:
	var men: Array = sq.troopers.filter(func(t): return Works.fit(t))
	men.sort_custom(TeamSize.before)
	return men.slice(0, prize_room(String(d.get("deck", "frigate"))))


## What she's worth if you take her: {credits, supplies, senate}.
func prize_worth(d: Dictionary) -> Dictionary:
	return {"credits": int(PRIZE_CREDITS * float(d.size)), "supplies": int(PRIZE_SUPPLIES * float(d.size)),
		"senate": 0 if d.has("story") else int(PRIZE_SENATE[String(d.get("deck", "frigate"))])}


## Hunker's read of a boarding by this detachment: {take, catch, down, word, text}.
## take: odds of taking the ship. catch: odds of also getting her leader.
## down: share of the party likely to be hit doing it.
func prize_odds(d: Dictionary, sq: Dictionary) -> Dictionary:
	var deck := String(d.get("deck", "frigate"))
	var men := prize_men(d, sq)
	var power := 0.0
	var fast := false
	var tech := false
	for t in men:
		power += _prize_man(t)
		var role := String(t.get("role", "")).to_lower()
		fast = fast or Classes.of(t) in FieldSight.SCOUT_CLASSES
		tech = tech or "engineer" in role or "slicer" in role or "tech" in role or "comms" in role
	var need: float = prize_crew(d)
	# Fitted to the real fight (AI on both sides, 14 to 24 boardings a point):
	# about 2 men to 5 droids is nearly safe, 1 to 3 is a coin toss, 1 to 4 is 1 in 4.
	# (On a big ship they stand further apart: you meet fewer of them at a time.)
	var ratio: float = power / maxf(1.0, need * float(PRIZE_SPREAD.get(deck, 1.0)))
	var take := clampf(0.05 + (ratio - 0.195) * 4.1, 0.05, 0.95)
	var catch := 0.0
	if d.has("leader") and not d.get("leader_gone", false):
		catch = clampf(float(PRIZE_CATCH[deck]) + (0.1 if fast else 0.0) + (0.1 if tech else 0.0), 0.0, 0.8)
	var down := clampf(0.35 + (0.415 - ratio) * 3.45, 0.2, 0.95)
	var word := "good" if take >= 0.75 else ("fair" if take >= 0.5 else ("poor" if take >= 0.3 else "bad"))
	return {"take": take, "catch": catch, "down": down, "word": word, "men": men.size(),
		"text": "Squad: %d. Droids: about %d. Success: %d%%" % [men.size(), int(round(need)), int(round(take * 100.0))]}


## The nearest Separatist world you don't know everything about yet ("" if
## there is none): where a captured nav computer or a prisoner helps.
func _prize_intel_world(from_pid: String) -> String:
	var best := ""
	var bd := INF
	var at: Vector2 = planets[from_pid].pos
	for pid in planets:
		var p: Dictionary = planets[pid]
		if p.owner != CIS or pid == from_pid or p.get("kind", "") == "station" or intel_level(pid) >= 100:
			continue
		var dist: float = at.distance_to(p.pos)
		if dist < bd:
			bd = dist
			best = pid
	return best


## What stripping her from outside is worth (the old salvage).
func strip_value(d: Dictionary) -> Dictionary:
	return {"credits": int(80 * float(d.size)), "supplies": int(12 * float(d.size))}


## Salvage crews strip her from outside. Quick and safe, and whoever was
## aboard is long gone by the time they cut their way in.
func strip_prize(d: Dictionary, by_hunker := false) -> String:
	if derelict_by_id(int(d.id)).is_empty() or d.has("story") or must_board(d):
		return ""   # (nobody strips the Emberwake: Hunker wants her whole. Nor the first of all.)
	var v := strip_value(d)
	credits[REPUBLIC] += int(v.credits)
	econ.add_supplies(int(v.supplies))
	var pname: String = planets[d.pid].name
	var text := "%s %s over %s: +%d credits, +%d supplies." % ["Stripped by Hunker's crews:" if by_hunker else "Stripped",
		prize_title(d), pname, int(v.credits), int(v.supplies)]
	if lab.has_perk("salvage") and randf() < 0.3:
		var found: String = lab.salvage_plans()
		if found != "":
			text += " Plans found: %s." % Galaxy.module_name(found).to_lower()
	# Hunker only radios it in when he did it himself; your own order is just logged.
	if by_hunker:
		_report(text, "prize_stripped", {"ship": prize_title(d), "planet": pname, "credits": int(v.credits)})
	else:
		_log(text)
	_leader_slips(d, "before the salvage crews got in")
	_prize_gone(d)
	return text


## Her leader is gone: an admiral lives to fight again (with a grudge).
func _leader_slips(d: Dictionary, when: String) -> void:
	if not d.has("leader") or d.get("leader_gone", false):
		return
	d.leader_gone = true
	var id := String(d.get("admiral", ""))
	if id != "" and admirals.get(id, "") != "dead" and admirals.get(id, "") != "captured":
		admiral_fate(id, "fled", {"label": planets[d.pid].name}, String(d.get("how", "")))
	elif id == "":
		_log("Escaped: %s, %s." % [String(d.leader.name), when])


## The Separatists have her back, or she got under way on her own.
func _prize_lost(d: Dictionary, why: String) -> void:
	if d.has("story"):
		_prize_gone(d)
		Emberwake.prize_lost(d)   # (to be fought again)
		return
	var pname: String = planets[d.pid].name
	_report(why % [prize_title(d), pname], "prize_lost", {"ship": prize_title(d), "planet": pname})
	_leader_slips(d, "with the ship")
	_prize_gone(d)


## Every war step: ships nobody is watching are lost, and when a ship's time
## is up Hunker deals with her so she isn't wasted (strip, or board by the
## dice if you gave that standing order and the odds are good).
func _run_prizes() -> void:
	for d in derelicts():
		var pid := String(d.pid)
		if battles.has(pid):
			continue   # fleets fighting around her: nobody goes near
		if must_board(d):
			continue   # (she waits for you)
		var p: Dictionary = planets[pid]
		var watched: bool = not republic_ships_at(pid).is_empty()
		if not watched and p.owner != REPUBLIC:
			_prize_lost(d, "%s left unguarded over %s. The droids jumped her out.")
			continue
		if eco.get("prize_board", false) and not d.get("auto_tried", false) and not (Brig.catch_on(d) and not Brig.working()):
			d.auto_tried = true
			# (Nobody goes on a standing order who would be killed if he goes down.)
			var parties := prize_parties(pid).filter(func(p): return Downed.at_risk(prize_men(d, p.squad)).is_empty())
			if not parties.is_empty() and float(prize_odds(d, parties[0].squad).take) >= PRIZE_AUTO_ODDS:
				board_prize_dice(d, parties[0].army, parties[0].squad, true)
				continue
		if _now() >= float(d.until):
			if d.has("story"):
				d.until = _now() + PRIZE_SECS   # Hunker's men keep her from getting under way
				continue
			strip_prize(d, true)


## A relief fleet took the orbit back: everything adrift there is theirs again.
func _prizes_retaken(pid: String) -> void:
	for d in derelicts(pid):
		_prize_lost(d, "The Separatists towed the %s away from %s")


## The dice version of a boarding (AUTO-BOARD, or Hunker on your standing
## order). Returns what happened, as lines.
func board_prize_dice(d: Dictionary, a: Dictionary, sq: Dictionary, by_hunker := false) -> Array:
	if must_board(d):
		return []
	var odds := prize_odds(d, sq)
	var men := prize_men(d, sq)
	var taken: bool = randf() < float(odds.take)
	var who := "aboard"
	if d.has("leader") and not d.get("leader_gone", false):
		if taken:
			who = "caught" if randf() < float(odds.catch) else "escaped"
		elif randf() < 0.5:
			who = "escaped"
	var standing := {}
	var p_down: float = float(odds.down) if taken else maxf(0.75, float(odds.down))
	for t in men:
		if t.get("hero", false) or randf() >= p_down:
			standing[t.uid] = true
	if taken and standing.is_empty() and not men.is_empty():
		standing[men[0].uid] = true   # somebody had to be standing to take her
	# Everyone who didn't go in is untouched.
	for t in sq.troopers:
		if not men.has(t):
			standing[t.uid] = true
	for t in men:
		award_xp(t, (1 if standing.has(t.uid) else 0) + (1 if taken and standing.has(t.uid) else 0), true)
		log_fight(t, "ship:the " + String(d.name), taken, -1, not standing.has(t.uid))
	var lines := finish_prize(d, a, sq, standing, {"taken": taken, "leader": who, "loot": 0, "left": 0.5, "dice": true, "by_hunker": by_hunker})
	RankRules.settle()
	return lines


## A boarding is over (fought on her deck or rolled). standing: uid -> true
## for everyone of the detachment still on his feet. res: battle.prize_result().
## Applies the ground rule to the men who went down, then the rewards.
## Returns the lines for the result screen.
func finish_prize(d: Dictionary, a: Dictionary, sq: Dictionary, standing: Dictionary, res: Dictionary) -> Array:
	var lines := []
	var pid := String(d.pid)
	var pname: String = planets[pid].name
	var title := prize_title(d)
	var taken: bool = res.get("taken", false)
	# ---- the men (battle.gd has seen to them already if it was fought on her deck)
	var toll := {"hurt": [], "dead": []}
	if res.get("dice", false):
		toll = Downed.toll(sq.troopers, sq.troopers.filter(func(t): return standing.has(t.uid)), Downed.medic_in(prize_men(d, sq)), "ship:the " + String(d.name))
	if a.has("squads"):
		a.squads = a.squads.filter(func(s): return not s.troopers.is_empty())
	var hurt: int = toll.hurt.size() + int(res.get("hurt", 0))
	var lost: int = toll.dead.size() + int(res.get("dead", 0))
	if hurt > 0 or lost > 0:
		lines.append("Wounded: %d%s" % [hurt, ", killed: %d" % lost if lost > 0 else ""])
	# ---- their leader
	var who := String(res.get("leader", "aboard"))
	var has_leader: bool = d.has("leader") and not d.get("leader_gone", false)
	var adm_id := String(d.get("admiral", ""))
	if has_leader and who == "caught":
		d.leader_gone = true
		d.caught = true
		if adm_id != "":
			admiral_fate(adm_id, "captured", {"label": pname})
			lines.append("In the brig: %s. +%d credits." % [String(d.leader.name), Admirals.CAPTURE_BOUNTY])
		else:
			credits[REPUBLIC] += PRIZE_BOUNTY
			var near := _prize_intel_world(pid)
			var extra := ""
			if near != "":
				var before := intel_level(near)
				scouting[near] = mini(100, before + 15)
				_intel_reveals(near, before)
				extra = " Intel: %s, now %d%%." % [planets[near].name, intel_level(near)]
			lines.append("%s: %s. +%d credits.%s" % [String(d.leader.name),
				"destroyed, memory core recovered" if d.leader.droid else "captured alive", PRIZE_BOUNTY, extra])
	elif has_leader and who == "escaped":
		lines.append("%s escaped by pod" % String(d.leader.name))
		_leader_slips(d, "by escape pod")
	# ---- what they copied off her computer
	if res.get("records", false) and not d.get("records", false):
		d.records = true      # (once: another try finds the computer empty)
		credits[REPUBLIC] += int(PRIZE_RECORDS.credits)
		var file := _prize_intel_world(pid)
		var knew := ""
		if file != "":
			var had := intel_level(file)
			scouting[file] = mini(100, had + int(PRIZE_RECORDS.intel))
			_intel_reveals(file, had)
			knew = " Intel: %s, now %d%%." % [planets[file].name, intel_level(file)]
		lines.append("Ship's records: +%d credits.%s" % [int(PRIZE_RECORDS.credits), knew])
	# ---- the ship
	if taken:
		if not res.get("dice", false):
			flags["boardings"] = int(flags.get("boardings", 0)) + 1
		var cr := int(PRIZE_CREDITS * float(d.size)) + PRIZE_LOOT * int(res.get("loot", 0))
		var sup := int(PRIZE_SUPPLIES * float(d.size))
		credits[REPUBLIC] += cr
		econ.add_supplies(sup)
		lines.append("%s captured: +%d credits, +%d supplies" % [title, cr, sup])
		var found: String = lab.salvage_plans()
		if found != "":
			lines.append("Plans found: %s" % Galaxy.module_name(found).to_lower())
		var near2 := _prize_intel_world(pid)
		if near2 != "":
			var before2 := intel_level(near2)
			scouting[near2] = mini(100, before2 + int(PRIZE_INTEL[String(d.deck)]))
			_intel_reveals(near2, before2)
			lines.append("Navigation data: %s, intel %d%%" % [planets[near2].name, intel_level(near2)])
		var sen: int = int(PRIZE_SENATE[String(d.deck)])
		if d.has("story"):
			# Hunker's Emberwake: she joins the 77th, nobody sells her.
			sen = 0
			if has_leader and who == "aboard":
				_leader_slips(d, "before the prize crew got in")
				who = "escaped"
			lines.append_array(Emberwake.prize_taken(d, who))
		else:
			Senate.add(sen, "Captured the %s" % String(d.name))
			lines.append("Hull sold to the Republic. Senate support: +%d." % sen)
		ship_rep_gain(a, 2)
		if has_leader and who == "aboard":
			_leader_slips(d, "before the prize crew got in")
		var told := "%s captured the %s over %s: +%d credits%s" % [String(sq.name), title, pname, cr, ", +%d Senate support" % sen if sen > 0 else ""]
		if res.get("by_hunker", false):
			_report(told, "prize_taken", {"ship": title, "planet": pname, "squad": String(sq.name), "credits": cr})
		else:
			_log(told)
		_prize_gone(d)
	else:
		d.tried = int(d.get("tried", 0)) + 1
		# What the party shot up stays shot up for the next try.
		d.garrison = maxf(0.25, float(d.get("garrison", 1.0)) * (0.5 + 0.5 * clampf(float(res.get("left", 1.0)), 0.0, 1.0)))
		if must_board(d):
			# (She isn't going anywhere, and neither are they.)
			patch_boarders(pid)
			lines.append("%s not captured. Squad patched up. Time limit: none." % title)
		else:
			lines.append("%s not captured. Drifts off in %s." % [title, Prologue.turns_until(float(d.until))])
		var told2 := "Boarding failed: %s, over %s.%s" % [title, pname, " Squad back aboard." if res.get("withdrew", false) else ""]
		if res.get("by_hunker", false):
			_report(told2, "prize_failed", {"ship": title, "planet": pname, "squad": String(sq.name)})
		else:
			_log(told2)
	changed.emit()
	return lines


# ================================================================ ship screen: modules, crew, paint, med bay

const SHIP_CAPACITY := {"mixoo": 12, "frigate": 12, "venator": 40, "shuttle": 6, "dropship": 16, "command": 30}

## Hulls your Ship Factories can lay down (ARC-170s keep coming on their own).
const HULLS := {
	"shuttle": {"name": "Ministry-class shuttle", "cost": 300, "hours": 2.0, "about": "Small, very fast, hard to detect. Docks at stations. Best scout."},
	"dropship": {"name": "Republic dropship", "cost": 450, "hours": 3.0, "about": "Troop carrier. Berths: 16. Recovery bay: collects escape pods."},
	"venator": {"name": "Venator Star Destroyer", "cost": 1400, "hours": 12.0, "about": "Capital ship. Berths: 40. Heavy guns. Squadrons: 3."},
	"command": {"name": "Inexpugnable command ship", "cost": 2200, "hours": 20.0, "about": "Command ship. Strongest hull. Improves fire of the whole fleet."},
}
const MEDBAY_SECONDS := 3600.0
const PAINTS := {
	"": {"name": "Republic grey", "col": Color(0, 0, 0, 0)},
	"red": {"name": "Republic red", "col": Color(0.75, 0.15, 0.12, 0.35)},
	"blue": {"name": "501st blue", "col": Color(0.15, 0.35, 0.85, 0.35)},
	"gold": {"name": "327th gold", "col": Color(0.85, 0.65, 0.15, 0.35)},
	"orange": {"name": "212th orange", "col": Color(0.9, 0.45, 0.1, 0.35)},
	"green": {"name": "41st green", "col": Color(0.25, 0.55, 0.25, 0.35)},
	"black": {"name": "Black ops", "col": Color(0.05, 0.05, 0.07, 0.55)},
}


func ship_capacity(a: Dictionary) -> int:
	return SHIP_CAPACITY.get(a.get("ship", ""), 999) + (8 if ship_has(a, "troop_bay") else 0)


## Everything this ship's fittings do in a space battle (see Galaxy.MODULES),
## with what research adds to every ship.
func ship_fx(a: Dictionary) -> Dictionary:
	var fx := Galaxy.module_fx(a.get("modules", []))
	if lab.has_perk("power_routing"):
		fx["regen"] = float(fx.get("regen", 1.0)) * 1.15
	var more := (0.05 if lab.has_perk("reactor_1") else 0.0) + (0.05 if lab.has_perk("reactor_2") else 0.0)
	if more > 0.0:
		fx["dmg"] = float(fx.get("dmg", 0.0)) + more
	if lab.has_perk("reactor_2"):
		fx["shield"] = float(fx.get("shield", 0.0)) + 0.05
	if a.get("mended", false):
		fx["shield"] = float(fx.get("shield", 0.0)) + Emberwake.MENDED      # Hunker's own work (the Emberwake)
	return fx


## Is this ship in a space battle that's still going?
func ship_fighting(a: Dictionary) -> bool:
	for key in battles:
		var b: Dictionary = battles[key]
		if str(b.get("over", "")) == "" and b.get("units", []).any(func(u): return int(u.get("army_id", -1)) == int(a.id) and not u.get("gone", false)):
			return true
	return false


## Saves with the old module names: they become the new ones
## (Fittings.migrate does the rest).
func _rename_old_modules() -> void:
	lab_state = {}
	for a in armies:
		if a.faction != REPUBLIC or not a.has("ship"):
			continue
		var frac := 1.0
		if a.has("hull"):
			var old_max: float = float(space.stats(a.ship).hull) * (1.3 if "plating" in a.get("modules", []) else 1.0)
			frac = clampf(float(a.hull) / maxf(1.0, old_max), 0.0, 1.0)
		a.modules = a.get("modules", []).map(func(id): return Galaxy.OLD_MODULES.get(id, id))
		for o in a.get("orders", []):
			o.id = Galaxy.OLD_MODULES.get(o.id, o.id)
		if a.has("hull"):
			a.hull = SpaceStats.max_hull(a) * frac


func paint_ship(a: Dictionary, key: String) -> void:
	a.paint = key
	changed.emit()


func rename_ship(a: Dictionary, new_name: String) -> void:
	new_name = new_name.strip_edges()
	if new_name != "":
		a.name = new_name
		changed.emit()


# ================================================================ patrols
## One detachment at a time can patrol a world of yours: the first to answer when
## droids land, and best with Military Police in it.
## The patrol walks out of its ship into the world's garrison (an army with
## no ship) and the planet names it (p.patrol). Each turn on the streets it
## catches some of the trouble an unhappy world makes before it starts (more
## with Military Police), the people warm to it a little, and it asks about
## the chip's logo (ChipStory). When droids land, it fights first.
const PATROL_CATCH := 0.45       # chance a patrol stops a bit of trouble ...
const PATROL_CATCH_MP := 0.15    # ... and this more per fit Military Police
const PATROL_CATCH_MAX := 0.9
const PATROL_REP_EVERY := 8      # turns between +1 reputation; 2 fewer per MP (4 at least)
const PATROL_REP_LEAST := 4
const PATROL_REP_CAP := 40       # patrols alone lift a world to Friendly, not past it


## The detachment patrolling a world: {army, squad}, or {}.
func patrol_of(pid: String) -> Dictionary:
	if not planets.has(pid):
		return {}
	var name := String(planets[pid].get("patrol", ""))
	if name == "":
		return {}
	for a in armies_at(pid, REPUBLIC):
		if a.has("ship") or in_transit(a):
			continue
		for sq in a.squads:
			if String(sq.name) == name:
				return {"army": a, "squad": sq}
	return {}


## Turns between +1 reputation with this patrol on the streets.
func patrol_rep_every(sq: Dictionary) -> int:
	return maxi(PATROL_REP_LEAST, PATROL_REP_EVERY - 2 * patrol_mps(sq))


## Fit Military Police in a detachment.
func patrol_mps(sq: Dictionary) -> int:
	var n := 0
	for t in sq.get("troopers", []):
		if not t.get("wounded", false) and Classes.of(t) == "mp":
			n += 1
	return n


func patrol_catch(sq: Dictionary) -> float:
	return minf(PATROL_CATCH_MAX, PATROL_CATCH + PATROL_CATCH_MP * patrol_mps(sq))


## swap: the world's patrol is about to stand down for this one.
func patrol_problem(pid: String, a: Dictionary, sq: Dictionary, swap := false) -> String:
	if phase != "campaign" or Prologue.active():
		return "Not available in the first mission"
	if not planets.has(pid) or planets[pid].owner != REPUBLIC or is_station(pid):
		return "Your own worlds only"
	if a.is_empty() or a.planet != pid or in_transit(a):
		return "%s: not at %s" % [a.get("name", "They"), planets[pid].name]
	if sq.get("spare", false):
		return "Reserves: not a detachment"
	if Brig.guards(sq):
		return "%s: on guard in the brig" % sq.name
	if Works.holds(sq) != "":
		return Works.holds(sq)
	if not sq.get("troopers", []).any(func(t): return not t.get("wounded", false)):
		return "%s: no fit troopers" % sq.get("name", "that detachment")
	var cur := patrol_of(pid)
	if not swap and not cur.is_empty() and cur.squad != sq:
		return "%s already patrols %s. Limit: 1 per world." % [cur.squad.name, planets[pid].name]
	if not enemies_at(pid).is_empty():
		return "Not available: droids on the ground"
	return ""


## Send a detachment to patrol the world it's at. Returns what happened.
func set_patrol(pid: String, a: Dictionary, sq: Dictionary) -> String:
	var why := patrol_problem(pid, a, sq)
	if why != "":
		return why + "."
	var p: Dictionary = planets[pid]
	var g := _garrison(pid)
	if a != g:
		a.squads.erase(sq)
		g.squads.append(sq)
	if String(p.get("patrol", "")) != String(sq.name):
		p.patrol = sq.name
		p.patrol_turns = 0
	_log("Patrol: %s on %s. First to fight in a droid landing." % [sq.name, p.name], "patrol", {"planet": p.name, "squad": sq.name})
	if pid == HOME:
		ChipStory.note("patrol_home")
	queue_save()
	changed.emit()
	return "%s: patrolling %s" % [sq.name, p.name]


## The patrol comes off the streets. It stays in the world's garrison, or
## goes back aboard `to` (a ship at the world with room).
func end_patrol(pid: String, to: Dictionary = {}) -> String:
	var pat := patrol_of(pid)
	planets[pid].erase("patrol")
	planets[pid].erase("patrol_turns")
	if pat.is_empty():
		changed.emit()
		return ""
	var line := "%s: patrol ended on %s" % [pat.squad.name, planets[pid].name]
	if not to.is_empty():
		var moved := move_squad(pat.army, pat.squad, to)
		line += " " + moved
	queue_save()
	changed.emit()
	return line


## Every turn, each patrol walks its beat.
func _run_patrols() -> void:
	for pid in planets:
		var p: Dictionary = planets[pid]
		if not p.has("patrol"):
			continue
		var pat := patrol_of(pid)
		if p.owner != REPUBLIC or pat.is_empty():
			_log("Patrol lost: %s" % p.name, "patrol", {"planet": p.name})
			p.erase("patrol")
			p.erase("patrol_turns")
			continue
		if not pat.squad.troopers.any(func(t): return not t.get("wounded", false)):
			continue   # everyone's in the infirmary: nobody walks
		p.patrol_turns = int(p.get("patrol_turns", 0)) + 1
		if int(p.patrol_turns) % patrol_rep_every(pat.squad) == 0 and econ.rep(p) < PATROL_REP_CAP:
			econ.add_rep(p, 1, "Patrol in the streets")
		ChipStory.patrol_turn(pid)


## Move a detachment between ships (or the garrison) at the same world.
func move_squad(from: Dictionary, sq: Dictionary, to: Dictionary) -> String:
	if from.planet != to.planet or in_transit(from) or in_transit(to):
		return "Both must be at the same world"
	if Brig.guards(sq):
		return "%s: on guard in the brig" % sq.name
	if Works.holds(sq) != "":
		return Works.holds(sq)
	if army_size(to) + sq.troopers.size() > ship_capacity(to):
		return "%s doesn't have room (%d/%d)." % [to.name, army_size(to), ship_capacity(to)]
	from.squads.erase(sq)
	take_squad(to, sq)
	Expeditions.team_moved(int(from.id), String(sq.name), int(to.id), String(reserves_of(to).name if sq.get("spare", false) else sq.name))
	changed.emit()
	return "%s moved to %s." % [sq.name, to.name]


# ================================================================ detachments
# A detachment is one of a ship's (or a garrison's) squads. Its leader is the
# man you picked (t.lead), or else the highest rank in it. You make them up at a
# terminal in the hangar. Whoever isn't in one waits in the ship's "Reserves"
# (sq.spare), which works like any other squad, so nobody gets lost.

const RESERVES := "Reserves"
const TEAM_NAMES := ["Aurek team", "Besh team", "Cresh team", "Dorn team", "Esk team", "Forn team", "Grek team", "Herf team"]
const TEAM_NAME_MAX := 24


## Who leads a detachment ({} if it's empty).
func leader_of(sq: Dictionary) -> Dictionary:
	var best := {}
	for t in sq.get("troopers", []):
		if t.get("hero", false) and t.get("look", "") == "officer":
			return t   # wherever you are, you're in charge
		if best.is_empty() or TeamSize.before(t, best):
			best = t
	return best


## The order men go in: the leader you picked, then by rank. (A private without
## a regiment comes after the ones who have one.)
func seniority(t: Dictionary) -> int:
	return -1 if t.get("lead", false) else rank_order(String(t.get("rank", "private"))) + (1 if RankRules.unassigned(t) else 0)


## How many detachments he can lead in one mission.
func leads(t: Dictionary) -> int:
	return RankRules.leads(t)


func set_leader(sq: Dictionary, t: Dictionary) -> void:
	for m in sq.troopers:
		m.erase("lead")
	t.lead = true
	queue_save()
	changed.emit()


func _team_called(a: Dictionary, name: String) -> bool:
	return a.squads.any(func(s): return String(s.name).to_lower() == name.to_lower())


## A new, empty detachment.
func new_team(a: Dictionary) -> Dictionary:
	var name := ""
	for n in TEAM_NAMES:
		if name == "" and not armies.any(func(o): return o.faction == REPUBLIC and _team_called(o, n)):
			name = n
	var k: int = a.squads.size() + 1
	while name == "" or _team_called(a, name):
		name = "Team %d" % k
		k += 1
	var sq := {"name": name, "troopers": []}
	a.squads.append(sq)
	_reserves_last(a)
	return sq


## The men aboard who aren't in a detachment.
func reserves_of(a: Dictionary) -> Dictionary:
	for s in a.squads:
		if s.get("spare", false):
			return s
	# (a tracker unit may be called that already)
	var sq := {"name": RESERVES if not _team_called(a, RESERVES) else "Spare men", "spare": true, "troopers": []}
	a.squads.append(sq)
	return sq


## A whole detachment comes aboard (or into a garrison). There's one lot of
## reserves on every ship: more of them join it.
func take_squad(a: Dictionary, sq: Dictionary) -> void:
	if sq.get("spare", false):
		reserves_of(a).troopers.append_array(sq.troopers)
	else:
		a.squads.append(sq)
	_reserves_last(a)


## The men out of an escape pod, as the detachment they were.
func pod_squad(pod: Dictionary) -> Dictionary:
	var sq := {"name": pod.squad, "phase": pod.get("phase", ""), "troopers": pod.troopers}
	if pod.get("spare", false):
		sq.spare = true
	return sq


## Men who join you: the first detachment of this ship with room for each (not
## the brig's guard), or else the reserves.
func join_up(a: Dictionary, men: Array) -> void:
	for t in men:
		var to := {}
		for s in a.squads:
			if to.is_empty() and not s.get("spare", false) and not Brig.guards(s) and RankRules.team_problem(t, s) == "":
				to = s
		if to.is_empty():
			to = reserves_of(a)
		to.troopers.append(t)
		_tag(to)
	_reserves_last(a)


func _reserves_last(a: Dictionary) -> void:
	var at: int = a.squads.find_custom(func(s): return s.get("spare", false))
	if at >= 0:
		a.squads.append(a.squads.pop_at(at))


## A new name for a detachment. "" = done, else why not.
func rename_team(a: Dictionary, sq: Dictionary, to: String) -> String:
	var name := to.strip_edges().left(TEAM_NAME_MAX)
	if name == "" or name == String(sq.name):
		return ""
	if name.to_lower() != String(sq.name).to_lower() and _team_called(a, name):
		return "Name already in use"
	# Everything that knows a detachment by its name.
	var was := String(sq.name)
	if not a.has("ship") and planets.has(a.planet) and String(planets[a.planet].get("patrol", "")) == was:
		planets[a.planet].patrol = name
	for pid in landing_choice:
		if int(landing_choice[pid].army) == int(a.id) and String(landing_choice[pid].squad) == was:
			landing_choice[pid].squad = name
	if not Muster.prize.is_empty() and int(Muster.prize.army) == int(a.id) and String(Muster.prize.squad) == was:
		Muster.prize.squad = name
	Expeditions.team_moved(int(a.id), was, int(a.id), name)
	sq.name = name
	queue_save()
	changed.emit()
	return ""


## Put a man in a detachment, his own ship's or another's at the same world.
## "" = done, else why not.
func move_man(t: Dictionary, to: Dictionary, sq: Dictionary) -> String:
	for a in armies:
		if a.faction != REPUBLIC:
			continue
		for s in a.squads:
			var at: int = s.troopers.find_custom(func(m): return is_same(m, t))
			if at < 0:
				continue
			if is_same(s, sq):
				return ""
			var no := RankRules.team_problem(t, sq)
			if no == "":
				no = Brig.leave_problem(t)
			if no != "":
				return no
			if Brig.guards(sq) and Works.busy(t):
				return Works.words(t)
			if not is_same(a, to):
				var why := ferry_problem(a, to)
				if why != "":
					return why
				if t.get("in_infirmary", false):
					return "%s is in the infirmary" % t.name
				if army_size(to) + 1 > ship_capacity(to):
					return "%s is full." % to.name
			s.troopers.remove_at(at)
			t.erase("lead")
			sq.troopers.append(t)
			queue_save()
			changed.emit()
			return ""
	return "No longer in your army"


## Two men change places: one out of this detachment (`to` is its ship), one
## out of any other or the reserves. The way into a full one. "" = done, else
## why not.
func swap_men(mine: Dictionary, theirs: Dictionary, to: Dictionary, sq: Dictionary) -> String:
	var here: int = sq.troopers.find_custom(func(m): return is_same(m, mine))
	for a in armies:
		if a.faction != REPUBLIC or here < 0:
			continue
		for s in a.squads:
			var at: int = s.troopers.find_custom(func(m): return is_same(m, theirs))
			if at < 0:
				continue
			if is_same(s, sq):
				return ""
			for e in [[theirs, sq, mine], [mine, s, theirs]]:
				var left: Dictionary = (e[1] as Dictionary).duplicate()
				left.troopers = e[1].troopers.filter(func(m): return not is_same(m, e[2]))
				var no := RankRules.corporal_problem(e[0], left)
				if no == "" and Brig.guards(e[1]):
					no = Works.words(e[0])
				if no == "":
					no = Brig.leave_problem(e[2], e[0])
				if no != "":
					return no
			if not is_same(a, to):
				var why := ferry_problem(a, to)
				if why != "":
					return why
				for t in [mine, theirs]:
					if t.get("in_infirmary", false):
						return "%s is in the infirmary" % t.name
			mine.erase("lead")
			theirs.erase("lead")
			sq.troopers[here] = theirs
			s.troopers[at] = mine
			queue_save()
			changed.emit()
			return ""
	return "No longer in your army"


## Why men can't cross between two ships right now ("" = they can).
func ferry_problem(from: Dictionary, to: Dictionary) -> String:
	if in_transit(from) or in_transit(to) or from.get("planet", "") != to.get("planet", "") or not planets.has(to.get("planet", "")):
		return "Both ships must be at the same world"
	if battles.has(to.planet):
		return "Not available during a space battle"
	return ""


## The detachment is broken up: its men wait in the reserves. (The brig's guard
## has to be relieved first.)
func disband(a: Dictionary, sq: Dictionary) -> void:
	if sq.get("spare", false) or Brig.guards(sq):
		return
	var spare := reserves_of(a)
	for t in sq.troopers:
		t.erase("lead")
	spare.troopers.append_array(sq.troopers)
	sq.troopers = []
	tidy_teams()


## Detachments nobody is in any more go, and a patrol with them.
func tidy_teams() -> void:
	for a in armies:
		if a.faction != REPUBLIC:
			continue
		for s in a.squads:
			if s.troopers.is_empty() and not a.has("ship") and planets.has(a.planet) and String(planets[a.planet].get("patrol", "")) == String(s.name):
				planets[a.planet].erase("patrol")
				planets[a.planet].erase("patrol_turns")
		a.squads = a.squads.filter(func(s): return not s.troopers.is_empty())
		_reserves_last(a)
	queue_save()
	changed.emit()


## Research, yard jobs, and med bays patching people up. True if anything changed.
func _run_ships(now: float) -> bool:
	var did := false
	if lab.tick(now):
		did = true
	if Handbooks.tick(now):
		did = true
	if Training.tick(now):
		did = true
	if Works.tick(now):
		did = true
	for a in armies:
		if a.faction != REPUBLIC:
			continue
		if _run_repair(a, now):
			did = true
		if not ship_has(a, "medbay") or ChipStory.drained(a):
			continue   # (Cider's full scan has all the Mixoo-1's power)
		var bay: Dictionary = a.get("medbay", {})
		if not bay.is_empty() and now >= float(bay.ready_at):
			var t := trooper_by_uid(bay.uid)
			if not t.is_empty():
				t.wounded = false
				_log("%s's med bay: healed %s" % [a.name, t.name], "healed", {"name": t.name, "ship": a.name, "planet": planets[a.planet].name if planets.has(a.planet) else a.name})
			a.medbay = {}
			did = true
			bay = {}
		if bay.is_empty():
			for sq in a.squads:
				for t in sq.troopers:
					if bay.is_empty() and t.get("wounded", false) and not t.get("in_infirmary", false):
						bay = {"uid": t.uid, "ready_at": now + MEDBAY_SECONDS}
			if not bay.is_empty():
				a.medbay = bay
				did = true
	return did



## Lay down a new hull at a Ship Factory. One at a time per factory.
func order_hull(pid: String, slot: int, hull: String) -> String:
	var s: Dictionary = planets[pid].slots[slot]
	var h: Dictionary = HULLS.get(hull, {})
	if s.kind != "factory" or h.is_empty():
		return ""
	if s.has("job"):
		return "Factory busy"
	if credits[REPUBLIC] < h.cost:
		return "Not enough credits."
	credits[REPUBLIC] -= h.cost
	s.job = {"hull": hull, "ready_at": _now() + h.hours * 3600.0}
	changed.emit()
	return "Building %s at %s. Ready in %s." % [h.name, planets[pid].name, duration_text(h.hours * 3600.0)]


const HULL_NAMES := {
	"shuttle": ["Swift Courier", "Quiet Lark", "Grey Wisp", "Long Shadow"],
	"dropship": ["Lifeline", "Second Chance", "Ironside", "Homeward"],
	"venator": ["Resolute", "Steadfast II", "Valiant", "Defiance", "Triumphant"],
	"command": ["Vigilance", "Aegis", "Iron Resolve"],
}

func _launch_hull(pid: String, hull: String) -> void:
	var names: Array = HULL_NAMES.get(hull, ["New Ship"])
	var a := add_army({"name": names[randi() % names.size()], "ship": hull, "squads": []}, REPUBLIC, pid)
	if hull == "dropship":
		a.modules = ["recovery"]
	_report("New ship from %s: %s, %s" % [a.name, planets[pid].name, HULLS[hull].name], "new_ship", {"ship": a.name, "planet": planets[pid].name, "hull": HULLS[hull].name})


## The fastest small ships can't defend themselves much: but Venators carry fighters.
func can_ability(a_kind: String) -> Array:
	return Galaxy.abilities_of(a_kind)
