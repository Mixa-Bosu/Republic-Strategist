class_name FreeRoam
## A campaign with the whole story behind it, made in one go: every chapter
## finished, the crew aboard, all classes, plans and channels open, and a world
## for each kind of mission. The developer menu starts it.
##
## It is a test campaign (Game.test_campaign) with save slots of its own.
##
## A new chapter or side story needs its last step in _story() or _sides(),
## or it will start in here.

const GS := preload("res://scripts/game_state.gd")

const TURN := 60
const CREDITS := 6000
const SUPPLIES := 900
const FRIENDS := 75                  # friendship with everybody aboard
const SENATE := 85.0

## Worlds that are yours, with what stands on them.
const OURS := {"anaxes": ["infirmary", "lab", "factory"], "bothawui": ["infirmary", "lab"], "naboo": ["lab"]}

## Where each mission is: a kind of Mission, or one with several detachments
## (Operation). The droids hold these worlds, without warships.
const ATTACK := {
	"rescue": "christophsis", "cannon": "ryloth", "hold": "saleucami", "clear": "umbara", "trench": "mimban", "general": "mustafar",
	"city": "cato_neimoidia", "raid": "felucia", "prison": "utapau", "gun": "mygeeto",
}
## The ones on a world of your own: the droids land there.
const DEFEND := {"relay": "naboo", "escort": "bothawui", "line": "mimban"}
const DROID_SQUADS := 2

const BROTHERS := ["38", "91"]       # these two have a joint operation to offer

## The detachments of each Venator: who leads, and a class for each man.
const TEAMS := [
	[["warrant", ["arc", "infantry", "medic", "signaller", "sniper", "heavy", "ordnance", "mp"]],
	["sergeant", ["commando", "infantry", "arf", "barc", "medic", "sniper", "signaller", "heavy"]],
	["sergeant", ["infantry", "infantry", "mp", "ordnance", "medic", "arf", "signaller", "heavy"]]],
	[["sergeant", ["infantry", "mp", "infantry", "arf", "sniper", "medic", "signaller", "heavy"]],
	["sergeant", ["commando", "infantry", "barc", "barc", "medic", "ordnance", "signaller", "infantry"]]],
]
const RANKS := ["", "corporal", "corporal", "lance", "lance", "private", "private", "private"]


## All of it, from nothing.
static func begin() -> void:
	Game.new_campaign(false)
	Game.flags.test_campaign = true
	Game.flags.chapter_name = "Free roam"
	Game.sync_promotions = false
	Game.turn = TURN
	Game.clock = GS.EPOCH + TURN * GS.TICK_SECONDS
	Game.ai_next_op = TURN + 12
	_opening()
	_story()
	_sides()
	_known()
	_crew()
	_ships()
	_worlds()
	Trophies.try_out("all")
	Game.credits[Game.REPUBLIC] = CREDITS
	Game.eco.supplies = SUPPLIES
	Game.senate.clear()
	Senate.state().support = SENATE
	Game.intel.clear()


# ================================================================ the story

## Anaxes is free and the war is on.
static func _opening() -> void:
	Prologue.setup()
	Game.flags.erase("works")
	Game.phase = "tutorial"
	Pods.lose()
	Prologue.outpost_won()
	Prologue.arrivals()
	Prologue.begin_war()
	Game.pods.night = true
	Game.flags.walk = WalkLesson.STEPS.size()
	Game.flags.ship_lesson = ShipLesson.STEPS.size()
	Game.flags.bed_lesson = BedLesson.STEPS.size()
	Game.flags.cockpit_hail = true
	Game.flags.cockpit_seen = true
	Game.flags.thin_skies = true
	Game.flags.boardings = 3
	Game.flags.fights = 12
	Game.flags.missions = ["clear", "hold", "cannon"]


## The main chapters: the chip, Christophsis, Umbara.
static func _story() -> void:
	Game.chip = {"step": "lead", "due": "", "patrol_turns": ChipStory.PATROL_TURNS, "lead_turn": TURN - 30, "patrol_home": true, "propaganda": true, "built": true,
		"memories": {"had": {}, "due": "", "test_at": TURN - 30}}
	for id in Memories.LIST:
		Game.chip.memories.had[id] = TURN - 30
	Game.flags.lift_done = true
	Game.flags.lift_turn = TURN - 20
	ChapterCard.all_shown()
	Game.sides.veteran = {"step": "general", "told": true, "home_turn": TURN - 20}
	Game.sides.cold = {"step": "done", "home_turn": TURN - 10}


## Everybody's own story, and the fights beside the other regiments.
static func _sides() -> void:
	Game.sides.hunt_turn = TURN - 40
	Game.sides.intro = "done"
	Game.sides.soi = {"v": 2, "ask": "told", "met": true, "won": true, "step": "done", "linked": true, "discs": "done", "home_turn": TURN - 15,
		"next_intel": TURN + SideStories.LINK_TURNS}
	Game.sides.ridge = {"v": 1, "step": "over", "near": TURN - 12, "since": TURN - 12}
	Game.sides.wings = Wings.state().merged({"gift": "told", "lesson": true, "next": TURN + 2}, true)
	for reg in Beside.FIGHTS:
		Beside.state(reg).merge({"step": "done", "home_turn": TURN - 15}, true)
	for reg in Regiments.STORY:
		Game.flags[String(Regiments.STORY[reg])] = true
		Regiments.meet(reg, true)
	for reg in Contacts.PEOPLE:
		Contacts.meet(reg, true)
		var c := Contacts.state(reg)
		c.greeted = true
		c.rel = int(Contacts.STEPS[Contacts.BROTHERS if reg in BROTHERS else Contacts.ALLIED][0])
		c.best = Contacts.step(reg)
	# Hunker's Venator, mended.
	Emberwake.prize_taken({"pid": Game.HOME}, "caught")
	Emberwake.state().merge({"v": 2, "fire": "seen", "step": "done"}, true)
	var ship := Emberwake.flies()
	ship.erase("fault")
	ship.erase("hull")
	ship.mended = true
	# The array, the duty roster, Chime's trip to the Senate.
	Game.pods.kam = "done"
	Kamino.state().array = "online"
	Game.envoy = {"council": "done", "promoted": true, "propaganda": true, "seen": true, "news": false, "state": "home", "orders": [], "trips": 1, "venators": {}, "replacement": false}


## What you know: the classes, every research project, and everybody by name.
static func _known() -> void:
	for id in Handbooks.ORDER:
		Handbooks.open(id, true)
	for id in Research.NODES:
		Game.lab_state.done[id] = true
	for mid in Galaxy.MODULES:
		Game.lab_state.known[mid] = true
	Game.met["_all"] = true
	Cast.meet(Greetings.HELLO.keys())
	for id in Talks.PLOT:
		for c in Talks.PLOT[id]:
			Game.story.done[String(c.id)] = true
	for id in Talks.PLOT.keys() + Greetings.HELLO.keys():
		if id != "starrs":
			Game.add_rel(id, maxi(0, FRIENDS - Game.rel(id)))
	Game.story.checkin_at = Game._now() + float(Talks.CHECKIN.every)


# ================================================================ men and ships

## The men of the two escape pods, and the brig's guard.
static func _crew() -> void:
	for pod in ["uro", "looker"]:
		Pods.bring_home(pod)
	var mixoo := Game.mixoo_ship()
	var guard := Game.new_team(mixoo)
	guard.name = "Brig guard"
	guard.duty = Brig.DUTY
	for rank in ["corporal", "private"]:
		_man(guard, rank, "mp")
	for sq in mixoo.squads:
		for t in sq.troopers:
			t.erase("wounded")
			Perks.fill(t)
		Game._tag(sq)


static func _ships() -> void:
	var here: Array = Game.armies_at(Game.HOME, Game.REPUBLIC).filter(func(a): return a.ship == "venator")
	for i in here.size():
		var a: Dictionary = here[i]
		a.squads = []
		for fam in ["turbolaser", "shield"]:
			Game.fittings._put(a, fam, Fittings.levels(fam))
		for row in TEAMS[i]:
			var sq := Game.new_team(a)
			for k in row[1].size():
				_man(sq, String(row[0]) if k == 0 else String(RANKS[k]), String(row[1][k]))
			Game._tag(sq)
		Game.wing_of(a)
	# Two pilots for your own wing.
	for i in 2:
		_man(Game.reserves_of(here[0]), "private", "pilot")
	Game._tag(Game.reserves_of(here[0]))
	# The first two men from Kamino, who have a scene of their own.
	for k in Pods.FIRST_LADS:
		here[0].squads[0].troopers[-1 - k].lad = k + 1
	Game.pods.lads = Pods.FIRST_LADS
	Game.fittings._put(Game.mixoo_ship(), "medbay", 1)
	var small := Game.add_army({"name": "Ministry shuttle Quiet Lark", "ship": "shuttle", "squads": []}, Game.REPUBLIC, Game.HOME)
	small.modules = ["sensors"]


## One clone of the regiment, who knows his class and every other his rank allows.
static func _man(sq: Dictionary, rank: String, cls: String) -> void:
	var t := {"name": CloneNames.roll(), "num": CloneNames.number(), "rank": rank, "role": "", "cls": cls, "reg": Regiments.HOME, "kamino": true}
	t.knows = Classes.ORDER.filter(func(c): return c == cls or Handbooks.rank_ok(t, c))
	Perks.fill(t)
	sq.troopers.append(t)      # (one by one: names and numbers look at who is aboard)


# ================================================================ the galaxy

static func _worlds() -> void:
	for pid in OURS:
		Game.planets[pid].owner = Game.REPUBLIC
		Game.planets[pid].slots = _slots(OURS[pid])
	for kind in ATTACK:
		lay_out(kind)
	Game.sides.wings.had = Wings._worlds()


static func _slots(kinds: Array) -> Array:
	var out := []
	for i in GS.SLOT_COUNT:
		out.append({"unlocked": true, "kind": kinds[i], "cond": 100.0} if i < kinds.size() else {"unlocked": true, "kind": ""})
	return out


static func world_of(kind: String) -> String:
	return String(DEFEND[kind] if DEFEND.has(kind) else ATTACK[kind])


static func title_of(kind: String) -> String:
	return String(Operation.OPS[kind].title if Operation.OPS.has(kind) else Mission.KINDS[kind].title)


## This mission waits on its world from now on, whoever holds that now.
static func lay_out(kind: String) -> void:
	var pid := world_of(kind)
	var p: Dictionary = Game.planets[pid]
	for a in Game.enemies_at(pid):
		Game.armies.erase(a)
	var droids := Game.add_army(Game.make_droid_army(DROID_SQUADS), Game.CIS, pid)
	for k in ["siege", "patrol", "beat_us"]:
		p.erase(k)
	if DEFEND.has(kind):
		if p.owner != Game.REPUBLIC:
			p.owner = Game.REPUBLIC
			p.slots = _slots([])
		droids.name = "Droid raiders"
	else:
		p.owner = Game.CIS
		Game._set_tier(pid, "loose", "thin")
		p.fleet_plan = []
		p.fleet = []
		p.orbitals = []
		p.erase("planet_shield")
		Game.scouting[pid] = 100
		var joint := Contacts.joint_at(pid)
		if joint != "":
			Contacts.state(joint).offer = {}      # (it would take this one's place: Operation.offer)
		if String(Game.flags.get("op_last", "")) == kind:
			Game.flags.op_last = ""      # (or it would be another one: Operation.offer)
	if kind == "general":
		for g in GS.GENERALS:
			if g.home == pid:
				Game.generals_down.erase(g.id)
				droids.squads.append({"name": "%s's staff" % g.name, "troopers": [
					{"name": g.name, "rank": "commander", "role": "", "droid": true, "boss": true, "general": g.id},
					{"name": "Super Battle Droid", "rank": "corporal", "role": "", "droid": true},
					{"name": "Super Battle Droid", "rank": "corporal", "role": "", "droid": true}]})
				Game._tag(droids.squads[-1])
	if Operation.OPS.has(kind):
		p.op = kind
		p.erase("mission")
	else:
		p.op = ""
		Mission.make(pid, kind)


## A Venator with fit men over the world of this mission, ready to land. "" =
## done, else why not.
static func send(kind: String) -> String:
	var pid := world_of(kind)
	if Game.battles.has(pid):
		return "Space battle at %s" % Game.planets[pid].name
	if kind != "prison" and not Game.planets[pid].get("captives", []).is_empty():
		return "Clones captured at %s: prison break first" % Game.planets[pid].name
	var free := Game.armies.filter(func(a): return a.faction == Game.REPUBLIC and a.get("ship", "") == "venator" \
		and Game.fit_count(a) > 0 and not Game.battles.has(a.planet) and not Game.ship_fighting(a) and not a.get("interdicted", false))
	if free.is_empty():
		return "No Venator with fit men"
	var ship: Dictionary = free[0]
	lay_out(kind)
	if ship.has("fleet"):
		Game.leave_fleet(ship)
	ship.planet = pid
	ship.path = []
	for k in ["stance", "waiting", "pending_path", "hop"]:
		ship.erase(k)
	if ATTACK.has(kind):
		ship.stance = "siege"
	return ""
