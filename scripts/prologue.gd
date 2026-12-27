class_name Prologue
extends RefCounted
## The opening (Casper's chip story, Dec 21; before that the 5th Fleet
## opening of Dec 18). Used by every new campaign, with or without the
## tracker (Casper: "one story for both").
##
## v0.49: it starts aboard the Bastion. story/chip/opening.txt (who you are,
## the chip, the 77th's rescue, High Command's holocall) -> step "setup": the
## hub opens in the Bastion's hangar and you get set up with the crew until
## you tell Commander Minks to begin -> step "sabotage": story/chip/sabotage.txt
## (the Bastion is lost, the headache and double vision, Cider's scan and the chip's logo, no
## fuel, down to Anaxes) -> step "outpost".
##
## v0.50, Anaxes (Casper: "You then use the comms in the outpost (which can be
## traced), to contact the republic ... You are granted a venator class star
## destroyer and a small ship to come, slip behind enemy lines and give you
## supplies. You are given two troopers which join your team and some fuel and
## supplies, the ship leaves and you board the Mixoo-1 with your team to go
## into the Anaxes space, meet the venator there and take back the space area
## ... After taking back Anaxes space, the separatist take notice, and
## immediately send forces from their closest planet to retaliate, you are
## then introduced to the defensive mechanics"). After the outpost fight the
## hub opens on a checklist: hear Lt. Rook's intel, build on the outpost's
## pad, and have Pte Chime call the Republic on the outpost's tower
## (story/chip/comms.txt, a holocall; the droids trace it and the tower
## burns; how that building can't go wrong: "the outpost's first building")
## -> step "runner": a supply shuttle slips through the blockade, which
## takes RUNNER_TURNS turns -> story/chip/runner.txt (fuel, supplies, Pte
## Halves and Pte Dumpling join; a squad of your own clones in a tracker
## campaign; the shuttle leaves) -> step "skies": Sgt Hunker takes the
## Mixoo-1 up to meet the Venator Steadfast and they take back the sky (the
## space tutorial, his tips on screen) -> "board" the crippled frigate ->
## story/chip/noticed.txt: a retaliation fleet gathers at the nearest
## Separatist world -> step "dig_in": RETALIATE_TURNS turns to build in
## Anaxes' orbit and look at its defence plan -> step "defend": the defence
## tutorial (Hunker's defence tips) -> "free": story/chip/anaxes_free.txt and
## the war's clock starts.
##
## While the opening runs the war waits: no war steps, credit drops,
## directives, Senate moods or holonet campaigns (game_state.gd _process and
## catch_up), and ships stay at Anaxes. Buildings and space battles run.
##
## State lives in Game.prologue (saved): {step, intel, built, called, due,
## runner_at, attack_at, from, plan_seen}. step: rescue -> setup -> sabotage
## -> outpost -> foothold -> runner -> skies -> space -> board -> noticed ->
## dig_in -> defend -> free; {} = over. Until the outpost is taken the game's phase
## is still "tutorial" (main.gd resume_opening picks the scene back up).

const HOME := "anaxes"
## What's left of the droid navy over Anaxes (Rook's intel): one frigate to
## board, two vulture wings and a gun platform.
const BLOCKADE := ["munificent", "vulture", "vulture", "platform"]
## The supply shuttle's load.
const RESUPPLY_SUPPLIES := 60
const RESUPPLY_CREDITS := 150
## Turns the supply shuttle takes to slip through the blockade, and turns
## the Separatists take to come back for Anaxes (Casper, Dec 21: "I still
## want ships and that to take multiple turns to get to other places").
const RUNNER_TURNS := 3
const RETALIATE_TURNS := 4
## What they send: heavier than the blockade.
const RETALIATION := ["recusant", "munificent", "vulture"]
## The space tutorial runs this much faster than the war's clock (Casper,
## Dec 18: "lets let the space battle take only about 5 minutes"). With AUTO
## on, the fight is about 45 minutes of game time, so 10x is four and a half
## minutes on screen. With AUTO off it is nearly twice that, so after
## SPACE_HURRY seconds on screen the clock runs faster and faster
## (space_speed) and it still ends at about five and a half. The SPEED
## button on the battle map takes over from this the moment you press it.
const SPACE_SPEED := 10.0
const SPACE_HURRY := 240.0
const SPACE_TOP_SPEED := 60.0
const SPACE_TARGET := 300.0   # what the battle map's clock counts down from
## Your ships can't drop below this share of their hull in the space
## tutorial (above the 15% where a captain pulls out of the line).
const SPACE_FLOOR := 0.35
## The two troopers who join your team off the supply shuttle (v0.50) in a
## campaign from before v0.164: Casper's recast, Pte Halves (was Vulpes) and
## Pte Dumpling (was Husk), in their own 77th paint (the cast id gives them
## their looks; the bunk room shows them by number). Both are regular troopers
## (Casper, v0.40.1: "hes just a regular trooper"). Since then they get out of
## the Bastion with you (Pods), and the shuttle brings no men.
const NEWCOMERS := [
	{"name": "Halves", "num": "CT-4417", "rank": "private", "role": "", "cast": "halves"},
	{"name": "Dumpling", "num": "CT-6250", "rank": "private", "role": "", "cast": "dumpling"},
]


static func state() -> Dictionary:
	return Game.prologue


static func step() -> String:
	return String(Game.prologue.get("step", ""))


static func active() -> bool:
	return step() != ""


## A new campaign starts here: the opening story, the Bastion, then the outpost.
static func setup() -> void:
	Game.prologue = {"step": "rescue", "intel": false, "built": false, "called": false, "due": ""}
	# The comms scene tells the two campaigns apart ([jump_if tracker yes ...]).
	Game.flags.tracker = "yes" if Game.json_led else "no"
	Game.flags.walk = 0          # Minks shows you how to walk and use things (WalkLesson)
	Pods.setup()


## The outpost is taken: the Mixoo-1 sets down in the canyon, Anaxes is
## yours to build on, and the first mission begins.
static func outpost_won() -> void:
	var mixoo := Game.mixoo_ship()
	mixoo.planet = HOME
	mixoo.erase("space_pos")
	var p: Dictionary = Game.planets[HOME]
	p.owner = Game.REPUBLIC
	p.defence = 0     # the shipyard's guns are the droids' for now (begin_war)
	p.slots = []
	for i in Game.SLOT_COUNT:
		p.slots.append({"unlocked": i == 0, "kind": ""})
	# Vale and Chime stay in the command hub from now on.
	for sq in mixoo.squads:
		sq.troopers = sq.troopers.filter(func(t): return not String(t.get("cast", "")) in Cast.HUB_ONLY)
	Game.tidy_teams()      # (you may have put the two of them in a detachment of their own)
	# Dumpling takes Chime's place (or whoever waited aboard, where there's room).
	var wait: Dictionary = Game.reserves_of(mixoo)
	var men: Array = wait.troopers
	wait.troopers = []
	Game.join_up(mixoo, men)
	Game.tidy_teams()
	Game.phase = "campaign"
	state().step = "foothold"
	Game._log("Outpost captured: Anaxes canyons (Dawnbreaker Company)")
	Game.changed.emit()


## Chime's call got through: the supply shuttle is on her way (RUNNER_TURNS).
static func call_made() -> void:
	var s := state()
	s.step = "runner"
	s.runner_at = Game._now() + RUNNER_TURNS * Game.TICK_SECONDS
	Game._log("Call received by the Republic. Supply shuttle inbound.")
	Game.changed.emit()


## The shuttle is down in the canyon: fuel, supplies and two troopers for
## your team, and the Venator Steadfast waits at the edge of the system.
static func arrivals() -> void:
	var ven := Game.make_venator()
	ven.squads = []
	var mixoo := Game.mixoo_ship()
	if Game.json_led:
		# Tracker campaign: a detachment of your own clones came instead.
		var det: Dictionary = Game._starting_detachment()
		if not det.is_empty():
			ven.squads = [det]
	elif not mixoo.is_empty() and not Pods.used():
		var men := NEWCOMERS.map(func(n): return n.duplicate())
		var teams: Array = mixoo.squads.filter(func(s): return not s.get("spare", false))
		if teams.is_empty():
			mixoo.squads.push_front({"name": "Rescue team", "troopers": []})
		elif teams.all(func(s): return TeamSize.room(s) < men.size()):
			Game.new_team(mixoo)      # (the first four are full up: the two of them are the start of the next)
		Game.join_up(mixoo, men)
	Game.add_army(ven, Game.REPUBLIC, HOME)
	Game.econ.add_supplies(RESUPPLY_SUPPLIES)
	Game.credits[Game.REPUBLIC] += RESUPPLY_CREDITS
	state().step = "skies"
	repaint()
	Game._log("Supply shuttle arrived: %s+%d supplies, +%d credits. Venator Steadfast: waiting at the edge of the system." % ["fuel, " if Pods.used() else "2 troopers, ", RESUPPLY_SUPPLIES, RESUPPLY_CREDITS])
	Game.changed.emit()


## The crew's own paint (Casper, Dec 18: "lets not change their armour until
## after the first mission where we unlock the hub, and talking to them reveals
## they decided to give it a paint over with the resupplies they got to
## commemorate the 5th fleet"). Vale's V, Chime's stripe and Pike's visor frame
## appear from here on (bodygroups.gd reads the flag) and they'll tell you why
## (Talks.PAINT). Two names for one flag: both threads' code may read either.
static func repaint() -> void:
	Game.flags["fifth_repaint"] = true
	Game.flags["memorial_paint"] = "yes"


## The tutorial battle's speed after this many seconds on screen.
static func space_speed(real: float) -> float:
	if real <= SPACE_HURRY:
		return SPACE_SPEED
	return minf(SPACE_SPEED + (real - SPACE_HURRY) / 3.0, SPACE_TOP_SPEED)


## After a load, saves from v0.40 and before: the player's own "Commander
## (You)" trooper leaves the army (Casper: the commander doesn't take part in
## battles), and Husk goes back to a regular trooper if he was the sniper he
## arrived as in v0.40 and hasn't been trained since.
static func sync_roster() -> void:
	for a in Game.armies:
		if a.faction != Game.REPUBLIC:
			continue
		for sq in a.squads:
			sq.troopers = sq.troopers.filter(func(t): return not (t.get("hero", false) and String(t.get("look", "")) == "officer"))
			for t in sq.troopers:
				if String(t.get("num", "")) == "CT-6250" and String(t.get("name", "")) == "Husk" \
						and String(t.get("cls", "")) == "sniper" and t.get("perks", []).is_empty():
					t.erase("cls")
					t.erase("body")
				# (his rank has two words: he was saved as "Corporal" up to v0.79)
				if String(t.get("cast", "")) == "pike" and String(t.get("name", "")) == "Corporal":
					t.name = Cast.surname("pike")
		# (A save from before the outpost, with six in the Rescue team: the two
		# who wait aboard now go to the reserves.)
		for sq in a.squads.duplicate() if Game.phase == "tutorial" else []:
			if TeamSize.over(sq) > 0:
				var out_of_it := ["vale", "sully"]
				var stay: Array = sq.troopers.filter(func(t): return String(t.get("cast", "")) in out_of_it)
				sq.troopers = sq.troopers.filter(func(t): return not String(t.get("cast", "")) in out_of_it)
				Game.reserves_of(a).troopers.append_array(stay)
		a.squads = a.squads.filter(func(sq): return not sq.troopers.is_empty())
	# (Soi was an ARF trooper up to v0.173. He is infantry: Casper, Dec 25. His
	# ARF perks count for nothing now, and he has as many picks again.)
	for t in RankRules.men() + RankRules.away():
		if String(t.get("cast", "")) == "tessek" and String(t.get("role", "")) == "ARF Trooper":
			t.role = ""


## Lt Looker's team reports for duty (Casper, Dec 22: Crowe, Plasma, Starrs,
## Finch and Looker are [CK]): from here on they're troopers like Soi and
## Cider, aboard the Mixoo-1, or the first ship with room for them. Once per
## campaign: whoever falls stays fallen. (Only a campaign from before v0.164:
## since then they were in the escape pods, and Pods.bring_home does it.)
static func second_team() -> void:
	if Pods.used() or Game.flags.has("lookers_team") or Game.phase != "campaign" or active():
		return
	var men := []
	for c in Cast.LOOKERS_TEAM:
		var t := {"name": Cast.surname(String(c.id)), "num": c.num, "rank": c.rank, "role": c.role, "cast": c.id}
		if c.has("cls"):
			t.cls = c.cls
		men.append(t)
	var ship := berth(men, "Looker's team")
	if ship.is_empty():
		return
	Game.flags["lookers_team"] = true
	Game._log("New clones aboard %s: Looker, Starrs, Finch, Plasma, Crowe" % ship.name, "team_ready", {"ship": ship.name})


## A new squad of these men, aboard the Mixoo-1 or the first ship with room for
## them. Returns the ship ({} = you haven't got one).
static func berth(men: Array, squad_name: String) -> Dictionary:
	var ships: Array = [Game.mixoo_ship()] + Game.armies.filter(func(a): return a.faction == Game.REPUBLIC)
	ships = ships.filter(func(a): return not a.is_empty())
	if ships.is_empty():
		return {}
	var roomy := ships.filter(func(a): return Game.army_size(a) + men.size() <= Game.ship_capacity(a))
	var ship: Dictionary = ships[0] if roomy.is_empty() else roomy[0]
	# (More than a detachment has room for: the last of them go where there is.)
	var most := TeamSize.limit()
	var squad := {"name": squad_name, "troopers": men.slice(0, most)}
	Game._tag(squad)
	ship.squads.append(squad)
	Game.join_up(ship, men.slice(most))
	return ship


## After a load: a campaign that is already past the resupply (every save from
## before v0.40 too) has the paint.
static func sync_paint() -> void:
	if Game.phase == "campaign" and not step() in ["outpost", "foothold"]:
		repaint()


## Hunker's go: the blockade is real now, and the space tutorial starts.
## Returns the battle key.
static func start_space() -> String:
	if Game.battles.has(HOME):
		return HOME
	if platform_left():
		state().step = "board"   # (the lesson is behind you already)
		return start_platform()
	var a := _blockade()
	if a.is_empty():
		var ships := []
		for k in BLOCKADE:
			ships.append({"kind": k})
		a = Game.add_army({"name": "Separatist blockade", "squads": [], "ships": ships, "blockade": true}, Game.CIS, HOME)
	# Everyone starts the fight whole (a tutorial is no place for old damage).
	for r in Game.armies_at(HOME, Game.REPUBLIC):
		if r.get("ship", "") != "":
			r.erase("hull")
			r.path = []
	var b: Dictionary = Game.space.start_at(HOME, "defence")
	b.tutorial = true
	b.no_calls = true        # Hunker's tips instead of his calls
	b.no_relief = true
	b.speed = SPACE_SPEED
	b.seen = Game.play_secs
	Game.space.lend_fighters(b)
	Game.space._log(b, "Sgt. Hunker: \"Steadfast, Mixoo-1, weapons free. Let's take back our sky!\"")
	state().step = "space"
	Game.changed.emit()
	return HOME


static func _blockade() -> Dictionary:
	for a in Game.armies_at(HOME, Game.CIS):
		if a.get("blockade", false):
			return a
	return {}


## Their ships still over Anaxes (their gun platform doesn't count: it can't
## run, so it is still up there when the lesson is won).
static func _blockade_ships() -> int:
	return _blockade().get("ships", []).filter(func(e): return not Game.space.is_station(e.kind)).size()


## Their gun platform is up there on its own.
static func platform_left() -> bool:
	return not _blockade().is_empty() and _blockade_ships() == 0


## Knocking it out: a fight at the war's own pace, with little to steer
## (Casper: "the one that is not sped up, where you are attacking the gun
## platform"). Hunker says to go and see the crew meanwhile (HunkerTips) and
## calls you back to the table when it is done. Returns the battle key.
static func start_platform() -> String:
	if Game.battles.has(HOME) or not platform_left():
		return HOME if Game.battles.has(HOME) else ""
	for r in Game.armies_at(HOME, Game.REPUBLIC):
		if r.get("ship", "") != "":
			r.path = []
	var b: Dictionary = Game.space.start_at(HOME, "siege")
	_platform_rules(b)
	Game.space._log(b, "Sgt. Hunker: \"That platform can't run, sir. Let's go and switch it off.\"")
	Game.changed.emit()
	return HOME


static func _platform_rules(b: Dictionary) -> void:
	b.lesson = "platform"
	b.goals = {}             # nothing to win but the platform itself
	b.intro_seen = true      # (your ships are up there already: no arrival to show)
	b.floor = SPACE_FLOOR
	b.no_calls = true
	b.no_relief = true
	# It can't come to you: ships told to guard their spot last time go and get it.
	for u in b.units:
		if u.side == Game.REPUBLIC and u.has("army_id"):
			u.doctrine = "nearest"


## Every second while the opening runs (Game._process): moves it on. While the
## clock is paused the hub does it for the steps that don't count turns (MOVES,
## main._prologue_poll), so a loaded game doesn't stand still.
const MOVES := ["foothold", "space", "board", "defend"]


static func tick() -> void:
	var s := state()
	if Game.battles.has(HOME) and platform_left() and not Game.battles[HOME].has("lesson") and not Game.battles[HOME].get("tutorial", false):
		_platform_rules(Game.battles[HOME])   # (a save from before this was a mission)
	match step():
		"runner":
			if Game._now() >= float(s.get("runner_at", 0.0)):
				_set_due("runner")
		"dig_in":
			if Game.battles.has(HOME):
				# Still busy up there (their gun platform): they come a turn
				# after that is over, never on top of it.
				s.attack_at = maxf(float(s.get("attack_at", 0.0)), Game._now() + Game.TICK_SECONDS)
			elif Game._now() >= float(s.get("attack_at", 0.0)):
				_set_due("attack")
		"defend":
			if Game.battles.has(HOME):
				return
			if _retaliation().is_empty() or String(_retaliation().get("planet", "")) != HOME:
				_set_due("free")
			else:
				# They held on (can't really happen: your ships can't go
				# under SPACE_FLOOR). They come again next turn.
				s.step = "dig_in"
				s.attack_at = Game._now() + Game.TICK_SECONDS
				Game.speak.emit("hunker", "They're regrouping, sir. Patch up: they'll come again next turn.", "on the comm")
				Game.changed.emit()
		"foothold":
			if not bool(s.get("built", false)) and home_built():
				s.built = true
				Game.changed.emit()
		"space":
			if Game.battles.has(HOME):
				return
			if _blockade_ships() == 0:
				for d in Game.derelicts(HOME):
					first_prize(d)
				s.step = "board"
				Game.changed.emit()
			else:
				# Somehow they held on (can't really happen: your ships can't
				# go under SPACE_FLOOR). Patch up and go again.
				s.step = "skies"
				Game.speak.emit("hunker", "We got knocked about, sir. Patch up and we go again.", "on the comm")
				Game.changed.emit()
		"board":
			for d in Game.derelicts(HOME):
				if not d.has("first") and int(Game.flags.get("boardings", 0)) == 0:
					first_prize(d)      # (a save from before she had to be boarded)
				# (Everybody hurt: they are seen to, or she would hang there for ever.)
				if Game.must_board(d) and Game.prize_parties(HOME).is_empty():
					if Game.patch_boarders(HOME) > 0:
						Game.speak.emit("hunker", "The medics have patched the lads up, sir. That frigate's still waiting.", "on the comm")
					else:
						d.first = false      # (nobody left to send at all: then she can be stripped)
					Game.changed.emit()
			if Game.derelicts(HOME).is_empty() and _blockade().is_empty() and not Game.battles.has(HOME):
				_set_due("noticed")


## The frigate the space tutorial leaves adrift: the first ship you board, and
## you do it yourself (Game.must_board). Her commander runs her by the book.
static func first_prize(d: Dictionary) -> void:
	d.first = true
	d.habit = "book"
	d.garrison = 1.0         # (how many that is: Game.PRIZE_FIRST)


static func _set_due(what: String) -> void:
	var s := state()
	if String(s.get("due", "")) == what:
		return
	s.due = what
	if what == "free":
		s.step = "free"
	elif what == "noticed":
		s.step = "noticed"
		if String(s.get("from", "")) == "":
			s.from = nearest_enemy()
		if Game.planets.has(String(s.from)):
			Game.flags["retaliate_from"] = Game.planets[String(s.from)].name
	Game.queue_save()
	Game.prologue_event.emit(what)


## main.gd takes the next scene that is due ("comms", "free" or ""), once
## nothing covers the hub.
static func take_due() -> String:
	var s := state()
	var d := String(s.get("due", ""))
	s.due = ""
	if d == "":
		# The game was closed during the scene: play it again.
		if step() == "free":
			d = "free"
		elif step() == "sabotage":
			d = "sabotage"
		elif step() == "noticed":
			d = "noticed"
		elif step() == "foothold" and bool(s.get("called", false)):
			d = "comms"
	return d


## A scene of the opening is about to cut in (main's poll starts it).
static func scene_due() -> bool:
	return active() and String(state().get("due", "")) != "" and String(state().due) != "attack"


## Anaxes is free: the war begins (and the clocks start now).
static func begin_war() -> void:
	var p: Dictionary = Game.planets[HOME]
	p.defence = 2       # Anaxes' shipyard guns: your home doesn't fall to the first raid
	var a := _blockade()
	if not a.is_empty():
		Game.armies.erase(a)
	for r in Game.armies_at(HOME, Game.REPUBLIC):
		if r.get("ship", "") != "":
			r.erase("hull")   # the Steadfast's yard crews patch everyone up
	Game.prologue = {}
	second_team()
	ChipStory.start()   # Cider's full scan comes next (v0.51)
	Pods.start()        # ...and Vale's duty roster (v0.164)
	var now := Game._now()
	Game.next_tick_at = now + Game.TICK_SECONDS
	Game.next_income_at = now + Game.INCOME_SECONDS
	Game.story.checkin_at = now + 3600.0
	Game._log("Anaxes captured. The Outer Rim campaign begins.")
	Game.changed.emit()


## The retaliation (v0.50): the story has played, a fleet gathers at the
## nearest Separatist world and comes for Anaxes in RETALIATE_TURNS turns.
static func dig_in() -> void:
	var s := state()
	var from := String(s.get("from", ""))
	if from == "":
		from = nearest_enemy()
		s.from = from
	if from != "":
		Game.flags["retaliate_from"] = Game.planets[from].name
	if _retaliation().is_empty() and from != "":
		var ships := []
		for k in RETALIATION:
			ships.append({"kind": k})
		Game.add_army({"name": "Retaliation fleet", "squads": [], "ships": ships, "retaliation": true}, Game.CIS, from)
	s.step = "dig_in"
	s.attack_at = Game._now() + RETALIATE_TURNS * Game.TICK_SECONDS
	if from != "":
		Game._log("Separatist fleet gathering at %s. Target: Anaxes." % Game.planets[from].name)
	Game.changed.emit()


## The Separatist world closest to Anaxes (where the retaliation comes from).
static func nearest_enemy() -> String:
	var home: Vector2 = Game.planets[HOME].pos
	var best := ""
	var best_d := INF
	for pid in Game.planets:
		var p: Dictionary = Game.planets[pid]
		if p.owner != Game.CIS or Game.is_station(pid):
			continue
		var d: float = (p.pos as Vector2).distance_to(home)
		if d < best_d:
			best_d = d
			best = pid
	return best


static func _retaliation() -> Dictionary:
	for a in Game.armies:
		if a.faction == Game.CIS and a.get("retaliation", false):
			return a
	return {}


## The retaliation fleet is over Anaxes: the defence tutorial. Returns the
## battle key.
static func start_defence() -> String:
	if Game.battles.has(HOME):
		if step() == "defend":
			return HOME
		state().attack_at = Game._now() + Game.TICK_SECONDS   # one fight at a time
		return ""
	# Nobody went for their gun platform: the shipyard's batteries did.
	if platform_left():
		Game.armies.erase(_blockade())
		Game._log("Droid gun platform destroyed by the Anaxes batteries")
	var a := _retaliation()
	if a.is_empty():
		dig_in()
		a = _retaliation()
	if a.is_empty():
		return ""
	a.planet = HOME
	a.path = []
	a.erase("hop")
	for r in Game.armies_at(HOME, Game.REPUBLIC):
		if r.get("ship", "") != "":
			r.erase("hull")
			r.path = []
	var b: Dictionary = Game.space.start_at(HOME, "defence")
	b.tutorial = true
	b.lesson = "defence"
	b.no_calls = true
	b.no_relief = true
	b.speed = SPACE_SPEED
	b.seen = Game.play_secs
	Game.space._log(b, "Sgt. Hunker: \"Here they come, sir. Hold the line!\"")
	state().step = "defend"
	Game.changed.emit()
	return HOME


## You opened Anaxes' defence plan (the dig-in checklist).
static func saw_plan() -> void:
	var s := state()
	if step() in ["dig_in", "defend"] and not bool(s.get("plan_seen", false)):
		s.plan_seen = true
		Game.changed.emit()


## Anything built in Anaxes' orbit slots (the dig-in checklist).
static func orbit_built() -> bool:
	return Game.orbitals(HOME).any(func(o): return String(o.get("kind", "")) != "")


# ---------------------------------------------------------------- the outpost's first building
## Casper (Dec 23): "I build some stuff on the orbit when I needed to build on
## the surface of anaxes to progress, can you make it so its guided so this
## mistake doesnt happen to anyone else". No credits come in during the opening,
## so whoever spent his on satellites could never pay for the building the story
## waits for. Now: the droids hold the orbit until their fleet is beaten
## (orbit_shut), the checklist names the building and the planet screen points
## at it (build_goal), and scrap from the outpost pays what you're short of
## (Game.build_cost and build_supplies).

## A building stands on Anaxes' surface. (Looked at there and then: the clock
## may be paused, and tick() only runs with it.)
static func home_built() -> bool:
	return bool(state().get("built", false)) or Game.planets[HOME].get("slots", []).any(func(sl): return String(sl.get("kind", "")) != "")


## What the checklist asks for: a dock for the figures of a tracker campaign,
## else beds. (Any building on the surface does.)
static func first_building() -> String:
	return "dock" if Game.json_led else "infirmary"


## Nothing can be built in this world's orbit yet: the droid fleet is up there.
static func orbit_shut(pid: String) -> bool:
	return pid == HOME and step() in ["outpost", "foothold", "runner", "skies", "space"]


## The outpost's scrap pays what you can't for this one.
static func salvages(pid: String, kind: String) -> bool:
	return pid == HOME and step() == "foothold" and kind == first_building() and not home_built()


## Can you pay for satellites or mines? (If not, nobody asks you to.)
static func orbit_payable() -> bool:
	return ["sat", "mines"].any(func(k): return Game.credits[Game.REPUBLIC] >= Game.orbital_cost(HOME, k) and Game.econ.supplies() >= int(Orbitals.info(k).supplies))


## What the planet screen points at for the checklist: {tab, kinds, text}, {}
## when there's nothing to build here for it.
static func build_goal(pid: String) -> Dictionary:
	if pid != HOME:
		return {}
	if step() == "foothold" and not home_built():
		return {"tab": "surface", "kinds": [first_building()], "text": "Goal: %s" % Game.BUILDINGS[first_building()].name}
	if step() == "dig_in" and not orbit_built() and orbit_payable():
		return {"tab": "orbit", "kinds": ["sat", "mines"], "text": "Goal: satellites or mines"}
	return {}


## The opening is waiting on something turns away: the supply shuttle
## (runner) or the Separatist fleet (dig_in). NEXT TURN works then.
static func waiting() -> bool:
	return step() in ["runner", "dig_in"] and _wait_at() > 0.0


## How far into the current turn of that wait the clock is (the clock bar).
static func wait_progress() -> float:
	var at := _wait_at()
	if at <= 0.0 or not waiting():
		return 0.0
	var left := at - Game._now()
	if left <= 0.0:
		return 1.0
	return 1.0 - fposmod(left, Game.TICK_SECONDS) / Game.TICK_SECONDS if fposmod(left, Game.TICK_SECONDS) > 0.0 else 0.0


static func _wait_at() -> float:
	match step():
		"runner":
			return float(state().get("runner_at", 0.0))
		"dig_in":
			return float(state().get("attack_at", 0.0))
	return 0.0


## Turns until a time on the war's clock, for the checklist.
static func turns_until(at: float) -> String:
	var n := maxi(1, int(ceil((at - Game._now()) / Game.TICK_SECONDS)))
	return "1 turn" if n == 1 else "%d turns" % n


## Why a ship can't leave yet (Game.move_army).
## Who says why the ships stay put, and what (v0.54: in a dialogue box).
static func stay_say() -> Array:
	if step() in ["rescue", "setup", "sabotage"]:
		return ["hunker", "We're parked in the Bastion's hangar, sir. Nobody's flying anywhere till the Admiral says so."]
	if step() in ["outpost", "foothold", "runner"]:
		return ["hunker", "Not a drop of fuel for a jump, sir. We're not going anywhere till help comes."]
	if step() in ["noticed", "dig_in", "defend"]:
		return ["minks", "They're coming for Anaxes, sir. We hold it first."]
	return ["minks", "Anaxes first, sir. Then the rest of the galaxy."]


## The first mission's checklist in the hub: [{text, done, act}] where act
## is "" or one of talk_rook, talk_chime, talk_hunker, open_home, open_orbit,
## watch, platform, prizes.
static func objectives() -> Array:
	var s := state()
	var st := step()
	if st == "setup":
		# Minks first, and only him (Casper, Dec 23: "Make it so the first
		# person you are told to talk to is Minks instead of everyone"). The
		# crew is on the list once you've told him you'd like to meet them.
		if not bool(s.get("briefed", false)):
			return [{"text": "Talk to Commander Minks", "done": false, "act": "talk_minks"}]
		# (Stew the cook only comes aboard with the Mixoo-1.)
		var ids := Greetings.HELLO.keys().filter(func(id): return (Pods.used() or Cast.info(String(id)).get("joins", "") == "") and not Cast.STAFF.has(id))
		var met := ids.filter(func(id): return Cast.known(String(id))).size()
		return [{"text": "Commander Minks: start the search", "done": false, "act": "talk_minks"},
			{"text": "Optional: meet the crew (%d/%d)" % [met, ids.size()], "done": met >= ids.size(), "act": ""}]
	if st == "outpost":
		# The Mixoo-1 is down in the canyon: the gunship waits in her hangar
		# (v0.105.1; Casper: "go to the hangar to get the squad ready").
		return [{"text": "Hangar: send Cpl. Soi's team to the outpost", "done": false, "act": "hangar"}]
	if st in ["", "rescue", "sabotage", "free", "noticed"]:
		return []
	if st in ["dig_in", "defend"]:
		# The defence lesson (v0.50).
		var from := String(s.get("from", ""))
		var where: String = Game.planets[from].name if Game.planets.has(from) else "their nearest world"
		var d := [{"text": "Anaxes: check the defence plan", "done": bool(s.get("plan_seen", false)), "act": "defence_plan"}]
		if orbit_built() or (orbit_payable() and st == "dig_in"):
			d.push_front({"text": "Anaxes orbit: build satellites or mines (at the holotable)", "done": orbit_built(), "act": "open_orbit"})
		if st == "defend":
			# First thing on the list: nothing else can wait for it.
			d.push_front({"text": "Defend Anaxes. Enemy fleet: from %s." % where, "done": false, "act": "watch"})
			return d
		if _platform_goal():
			d.append({"text": "Destroy the gun platform", "done": false, "act": "platform"})
		if String(s.get("due", "")) == "attack":
			d.push_front({"text": "Enemy fleet over Anaxes (at the holotable)", "done": false, "act": ""})
		elif Game.battles.has(HOME):
			# (It waits until the fight for the platform is over: tick().)
			d.append({"text": "Enemy fleet inbound from %s" % where, "done": false, "act": ""})
		else:
			var left := turns_until(float(s.get("attack_at", 0.0)))
			d.append({"text": "Enemy fleet from %s: arrives in %s" % [where, left], "done": false, "act": "next_turn", "wait": left})
		return d
	var out := [
		{"text": "Talk to Lt. Rook: outpost computer core", "done": bool(s.intel), "act": "talk_rook"},
		{"text": "Anaxes surface: build %s (at the holotable)" % ("a Republic Dock" if first_building() == "dock" else "an Infirmary"), "done": home_built(), "act": "open_home"},
	]
	var ready: bool = bool(s.intel) and home_built()
	out.append({"text": "Pte. Chime: call the Republic (risk: droids trace the call)" if ready else "Next: call the Republic",
		"done": bool(s.called), "act": "talk_chime" if ready else ""})
	if st == "foothold":
		return out
	if st == "runner":
		var left := turns_until(float(s.get("runner_at", 0.0)))
		out.append({"text": "Supply shuttle: %s" % left, "done": false, "act": "next_turn", "wait": left})
		return out
	out.append({"text": "Supply shuttle arrived. %s" % ("Fuel: full." if Pods.used() else "Troopers: +2."), "done": true, "act": ""})
	out.append({"text": "Cockpit: talk to Sgt. Hunker (retake the orbit)" if st == "skies" else "Retake the orbit (Mixoo-1 and the Steadfast)", "done": st == "board", "act": "talk_hunker" if st == "skies" else ("watch" if st == "space" else "")})

	if st == "board":
		if not Game.derelicts(HOME).is_empty():
			out.append({"text": "Board the crippled frigate", "done": false, "act": "prizes"})
		if _platform_goal():
			out.append({"text": "Destroy the gun platform", "done": false, "act": "platform"})
	return out


## Their platform is still up, or the fight for it is on.
static func _platform_goal() -> bool:
	return platform_left() or (Game.battles.has(HOME) and String(Game.battles[HOME].get("lesson", "")) == "platform")


static func title() -> String:
	if step() == "setup":
		return "Aboard the Bastion"
	if step() in ["dig_in", "defend"]:
		return "Hold Anaxes"
	return "First mission · Anaxes"


# ================================================================ talks

## Takes over this character's conversation right now.
static func urgent(id: String) -> bool:
	var s := state()
	match step():
		"setup":
			return id == "minks"
		"foothold":
			if id == "rook":
				return not bool(s.intel)
			if id == "chime":
				return bool(s.intel) and home_built() and not bool(s.called)
		"skies":
			return id == "hunker"
	return false


static func talk(id: String) -> Dictionary:
	if step() == "setup":
		return _setup_talk(id)
	match id:
		"rook":
			return _rook()
		"chime":
			return _chime()
		"hunker":
			return _hunker()
	return {}


## What an "!pro_..." option does.
static func act(what: String) -> void:
	var s := state()
	match what:
		"pro_intel":
			s.intel = true
		"pro_call":
			s.called = true
			_set_due("comms")
		"pro_skies":
			_set_due("skies")
		"pro_wait":
			s.briefed = true
		"pro_begin":
			s.step = "sabotage"
			_set_due("sabotage")
	Game.queue_save()
	Game.changed.emit()


static func _rook() -> Dictionary:
	var n := {}
	n.start = {"say": ["Sir. Their computer core was half wiped. Droids are sloppy about backups.",
		"Deployment orders. This lot landed four days ago. Four. They've barely unpacked.",
		"And their navy over Anaxes? One Munificent frigate, two vulture wings and a gun platform. That's the whole blockade.",
		"I looked for that mark on your chip too, sir. The eye. Nothing. Whoever made it doesn't sign their work for droids."],
		"opts": [["\"Then we show them somebody's coming.\"", "!pro_intel>show", 2], ["\"Could we take them with what we have?\"", "!pro_intel>what", 0]]}
	n.show = {"say": ["That's the idea, sir. But not with the Mixoo-1 alone. She's a frigate with a cough.",
		"We need a real ship. This outpost has a long-range tower, though. Droid kit, but it reaches.",
		"Chime's the one to make it work. Get us dug in here first, though. One building, down on the surface. The orbit's still theirs. Then talk to him."],
		"opts": [["\"Good work, Lieutenant.\"", "", 1]]}
	n.what = {"say": ["With the Mixoo-1? She'd last a minute. Two, if Hunker's feeling lucky.",
		"We need a real ship. This outpost has a long-range tower, though. Droid kit, but it reaches.",
		"Chime's the one to make it work. Get us dug in here first, though. One building, down on the surface. The orbit's still theirs. Then talk to him."],
		"opts": [["\"Understood.\"", "", 0]]}
	return {"id": "chat", "title": "Rook's intel", "nodes": n}


static func _chime() -> Dictionary:
	var n := {}
	n.start = {"say": ["Sir! Rook says we need a ship. I've been poking at the outpost's comms tower.",
		"It's droid kit, but it's long-range. With some coaxing it'll reach a Republic relay, and I can put the call on the Mixoo-1's holotable.",
		"One problem. The moment we transmit, the droids can trace it back here. Their towers are built to fry themselves when that happens, too.",
		"vale|Which is why the request must be correctly formatted.",
		"...So it's one call, and they'll know exactly where we are. Ready when you are, sir."],
		"opts": [["\"Make the call, Chime.\"", "!pro_call>", 1], ["\"Not yet.\"", "", 0]]}
	return {"id": "chat", "title": "The comms tower", "nodes": n}


static func _hunker() -> Dictionary:
	var n := {}
	n.start = {"say": ["Sir! Tanks are full, the Steadfast's waiting at the edge of the system, and I'm ready. I was born ready. Well. Decanted ready.",
		"We take the Mixoo-1 up with the whole team aboard, meet the Steadfast on the way, and hit the blockade together.",
		"One Venator and our little frigate against a Munificent, two vulture wings and a gun platform.",
		"I'll be on the comm the whole way, so if you've never fought a space battle, don't worry. I'll talk you through it."],
		"opts": [["\"Board the Mixoo-1. Let's take back our sky.\"", "!pro_skies>", 2], ["\"Give me a minute first.\"", "", 0]]}
	return {"id": "chat", "title": "Take back the sky", "nodes": n}


# ================================================================ aboard the Bastion (v0.49)

## Aboard the Bastion (v0.49) only Minks's talk moves the story on. The
## crew's hellos are Greetings' (v0.53: they're all "Trooper" till then).
static func _setup_talk(id: String) -> Dictionary:
	return _minks_setup() if id == "minks" else {}


static func _minks_setup() -> Dictionary:
	var n := {}
	# He answers before the scene cuts in (Casper, Dec 23: "the commander Minks
	# textbox doesn't get to finish what he's saying before it cuts to the
	# cutscene"): it starts when you've read this and pressed on.
	n.go = {"say": ["Thank you, sir. Rook has the convoy's flight logs open. You'll hear what's in them the moment I do.",
		"!tremor",
		"*The deck shivers under your boots. He looks down at it, then at you.* ...Did you feel that, sir?"],
		"opts": [["\"I felt it.\"", "!pro_begin>", 0]]}
	n.start = {"say": ["Sir. The Admiral's given us a corner of the Bastion's intelligence section, and Rook's already filling it with star charts.",
		"About that, sir. Command's orders: you don't see the intel yet. Not till we know what that chip does. Just in case.",
		"I don't like it either. You'll hear what we find from me, every word of it.",
		"We start with the convoy. Where it came from, who crewed it, who signed for you. Then we pull the thread.",
		"Whenever you're ready, sir, say the word and we begin."],
		"opts": [["\"Let's begin, Commander.\"", "go", 2], ["\"Give me a few minutes with the crew first.\"", "!pro_wait>wait", 0]]}
	if bool(state().get("briefed", false)):
		n.start = {"say": ["There you are, sir. Say the word and we begin."], "opts": [["\"Let's begin, Commander.\"", "go", 2], ["\"A few more minutes.\"", "", 0]]}
	n.wait = {"say": ["Take your time, sir. They'd like that. Most of them have never met a general who wasn't a hologram.",
		"And, ah. I may have told them a few stories about you on the way in. Long flight. Sorry, sir."],
		"opts": [["\"I won't be long.\"", "", 0]]}
	return {"id": "chat", "title": "Where the search starts", "nodes": n}
