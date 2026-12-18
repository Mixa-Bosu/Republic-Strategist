class_name Envoy
extends RefCounted
## Requisition by envoy (Casper's design, Dec 18).
## When your first Venator is lost, Commander Minks calls the hub together:
## the company needs another capital ship, High Command won't send one
## unasked, and you're needed at the front. Rook, Hunker and Minks have their
## own jobs and Vale has the research, so Pte Chime (hub-only, never in
## battle, so he can't die) volunteers. A private can't speak for an officer
## of your rank, so Minks field-promotes him to Lance Corporal.
## Chime goes to Coruscant (the Admiralty: warships) or Kamino (the cloners:
## troops, transports, bacta), on Mixoo-1 or on a supply freighter. While he's
## there the requisition office is open: credits, supplies and Senate support
## (senate.gd) buy what the Republic will release. The first Venator after the
## one you lost is a cheap replacement. Orders arrive at that world when
## they're ready (troops go straight to your home garrison). Back home, Chime
## brings the Senate's Information Office with him: holonet broadcasts.
## State lives in Game.envoy (saved).

const WHO := "chime"
const WORLDS := ["coruscant", "kamino"]
const FREIGHTER_LANE := 25.0 * 60.0    # a supply freighter: 25 minutes a lane, both ways

## What each world's requisition office has. need = Senate support you must
## have; cost = support it uses up.
const OFFERS := {
	"coruscant": [
		{"id": "venator", "name": "Venator Star Destroyer", "hull": "venator", "credits": 900, "supplies": 60, "need": 25, "cost": 20, "hours": 8.0,
			"about": "The backbone of the fleet: 40 troopers, heavy guns, three fighter squadrons."},
		{"id": "frigate", "name": "Republic frigate", "hull": "frigate", "credits": 450, "supplies": 30, "need": 15, "cost": 10, "hours": 4.0,
			"about": "A light warship: 12 troopers, quick, two utility slots. Good escort for a Venator."},
		{"id": "command", "name": "Inexpugnable command ship", "hull": "command", "credits": 1600, "supplies": 100, "need": 60, "cost": 40, "hours": 16.0,
			"about": "The toughest hull the Navy has. Only for commanders the Senate trusts."},
		{"id": "shuttle", "name": "Ministry-class shuttle", "hull": "shuttle", "credits": 200, "supplies": 0, "need": 5, "cost": 0, "hours": 1.0,
			"about": "Small, fast and hard to spot. Docks at stations."},
	],
	"kamino": [
		{"id": "squad", "name": "Clone squad", "kind": "squad", "credits": 200, "supplies": 20, "need": 10, "cost": 5, "hours": 3.0, "free_army": true,
			"about": "Six fresh troopers from the Kamino barracks, shipped to your home garrison."},
		{"id": "express", "name": "Express transport", "kind": "express", "credits": 80, "supplies": 0, "need": 5, "cost": 0, "hours": 0.0, "tracker": true,
			"about": "Kamino's fast couriers: every one of your Docks delivers its next clone right now."},
		{"id": "bacta", "name": "Bacta shipment", "kind": "bacta", "credits": 120, "supplies": 0, "need": 5, "cost": 2, "hours": 0.0,
			"about": "A full bacta shipment: every wounded clone of yours is back on his feet."},
		{"id": "dropship", "name": "Republic dropship", "hull": "dropship", "credits": 350, "supplies": 25, "need": 10, "cost": 5, "hours": 3.0,
			"about": "A troop carrier for 16, with a recovery bay that hunts down escape pods."},
	],
}
## A Venator this badly hurt (30% hull or less, where she breaks off an
## attack) calls the council too (Casper, Dec 18).
const WEAK := 0.3
## The ship you lost, replaced: the first Venator after the council.
const REPLACEMENT := {"credits": 400, "supplies": 30, "need": 0, "cost": 0, "hours": 6.0}

const SHIP_NAMES := {
	"venator": ["Resolute", "Steadfast II", "Valiant", "Defiance", "Triumphant", "Dawnbreaker"],
	"frigate": ["Swift Justice", "Lantern", "Keeper", "Brightwater"],
	"command": ["Vigilance", "Aegis", "Iron Resolve"],
	"shuttle": ["Swift Courier", "Quiet Lark", "Grey Wisp"],
	"dropship": ["Lifeline", "Second Chance", "Homeward"],
}

## Radio lines (Transmissions.line falls back here). {ship}, {world}, {name}.
const LINES := {
	"council": {"minks": ["We've lost the {ship}, sir. Come back to the hub when you can: we need to talk about what comes next.",
		"The {ship} is gone, Commander. I've called the lads together in the hub. We need you there."]},
	"council_hurt": {"minks": ["The {ship} barely made it out, sir. One more fight like that and we lose her. Come back to the hub: we need to talk.",
		"Commander, the {ship} is held together with tape and prayers. I've called the lads to the hub. We need you there."]},
	"envoy_off": {"chime": ["Lance Corporal Chime, on my way to {world}. Still getting used to saying that, sir.",
		"Chime here. Leaving for {world}. I've practised my speech six times. Hunker says it's worse every time."]},
	"envoy_there": {"chime": ["Made it to {world}, sir. The requisition office is open: tell me what we need and I'll make them say yes.",
		"Chime, on {world}. The officers here have very shiny boots. The office is open when you are, sir."]},
	"envoy_home": {"chime": ["Back in the hub, sir. I've brought something back from the Senate too: come and see me when you have a minute.",
		"Lance Corporal Chime, home. Vale says I'm walking differently. I am not."]},
	"envoy_ready": {"chime": ["{name} is ready for you at {world}, sir.", "Good news from {world}: {name} is ready."],
		"*": ["{name} is ready at {world}."]},
	"campaign_done": {"chime": ["{name} on {planet} is wrapped up, sir. People there are talking about us, in a good way.",
		"That's {name} done on {planet}. I've got a slot free if you want another."]},
	"broadcast": {"chime": ["{name} is going out on every channel, sir. Hunker wants a copy.",
		"Holonet's carrying {name} now. I made sure they spelled Dawnbreaker right this time."]},
}


static func state() -> Dictionary:
	if Game.envoy.is_empty():
		Game.envoy = {"council": "", "promoted": false, "state": "home", "orders": [], "trips": 0, "venators": {}}
	return Game.envoy


static func line_pool(kind: String) -> Dictionary:
	return LINES.get(kind, {})


## Requisitions are open (the council has happened).
static func unlocked() -> bool:
	return String(state().council) == "done"


## Chime is off the hub (travelling, at the office, or on the way back).
static func away(id: String) -> bool:
	return id == WHO and String(state().state) != "home"


static func there() -> bool:
	return String(state().state) == "there"


## Where he is: the world id he's at or heading for.
static func dest() -> String:
	return String(state().get("dest", ""))


static func propaganda() -> bool:
	return bool(state().get("propaganda", false))


## Name plate overrides once Chime is promoted (Cast.info uses this).
static func promoted(id: String) -> bool:
	return id == WHO and bool(state().get("promoted", false))


# ================================================================ the clock

static func tick(now: float, paused: bool) -> void:
	if Game.phase != "campaign" or Game.game_over != "":
		return
	var s := state()
	_watch_venators(s)
	if paused:
		return
	_run_orders(s, now)
	match String(s.state):
		"out":
			var a := _carrier(s)
			if int(s.get("ship_id", -1)) >= 0:
				if a.is_empty():
					_stranded(s)
				elif a.planet == s.dest and not Game.in_transit(a):
					_arrive(s)
			elif now >= float(s.get("arrive_at", 0.0)):
				_arrive(s)
		"there":
			var a2 := _carrier(s)
			if int(s.get("ship_id", -1)) >= 0 and not a2.is_empty() and (a2.planet != s.dest or Game.in_transit(a2)):
				s.state = "back"    # Mixoo-1 left: he's aboard
				Game.changed.emit()
		"back":
			var a3 := _carrier(s)
			if int(s.get("ship_id", -1)) >= 0:
				if a3.is_empty():
					_stranded(s)
				elif a3.planet == Game.HOME and not Game.in_transit(a3):
					_home(s)
			elif now >= float(s.get("back_at", 0.0)):
				_home(s)


## Your Venators, every tick: one gone since last time = lost.
static func _watch_venators(s: Dictionary) -> void:
	var now_ids := {}
	for a in Game.armies:
		if a.faction == Game.REPUBLIC and a.get("ship", "") == "venator":
			now_ids[str(a.id)] = String(a.name)
	var before: Dictionary = s.get("venators", {})
	for id in before:
		if not now_ids.has(id):
			_venator_lost(s, String(before[id]))
	if not s.get("seen", false):
		# Saves from before v0.30 that already lost their only Venator.
		s.seen = true
		if now_ids.is_empty() and String(s.council) == "":
			_venator_lost(s, "Steadfast")
	s.venators = now_ids
	# Or one so badly hurt that we nearly lost her.
	if String(s.council) == "":
		for a in Game.armies:
			if a.faction == Game.REPUBLIC and a.get("ship", "") == "venator" and a.has("hull") \
					and float(a.hull) <= SpaceStats.max_hull(a) * WEAK:
				_venator_hurt(s, String(a.name))
				break


static func _venator_lost(s: Dictionary, ship: String) -> void:
	Senate.add(-5, "Lost the %s" % ship)
	if String(s.council) == "":
		s.council = "due"
		s.lost_ship = ship
		s.hurt = false
		Game._log("We lost the %s. Commander Minks wants everyone in the hub." % ship, "council", {"who": "minks", "ship": ship})
		Game.changed.emit()


## Not lost, but nearly: same council, and the Admiralty's cheap Venator is
## a second ship while she's in the dock.
static func _venator_hurt(s: Dictionary, ship: String) -> void:
	s.council = "due"
	s.lost_ship = ship
	s.hurt = true
	Game._log("The %s is badly hurt. Commander Minks wants everyone in the hub." % ship, "council_hurt", {"who": "minks", "ship": ship})
	Game.changed.emit()


## The war was paused: freighters and orders wait too.
static func shift(secs: float) -> void:
	if Game.envoy.is_empty():
		return
	var s: Dictionary = Game.envoy
	for k in ["arrive_at", "back_at"]:
		if s.has(k):
			s[k] = float(s[k]) + secs
	for o in s.get("orders", []):
		o.ready_at = float(o.ready_at) + secs


static func _carrier(s: Dictionary) -> Dictionary:
	return Game.army_by_id(int(s.get("ship_id", -1))) if int(s.get("ship_id", -1)) >= 0 else {}


static func _arrive(s: Dictionary) -> void:
	s.state = "there"
	var w := String(Game.planets[s.dest].name)
	Game._log("L/Cpl Chime has reached %s: the requisition office is open." % w, "envoy_there", {"who": WHO, "world": w, "pid": s.dest})
	Game.changed.emit()


static func _home(s: Dictionary) -> void:
	s.state = "home"
	s.trips = int(s.get("trips", 0)) + 1
	var a := _carrier(s)
	if not a.is_empty():
		a.erase("envoy")
	s.ship_id = -1
	if not bool(s.get("propaganda", false)):
		s.propaganda = true
		s.news = true      # he has the Information Office's brief for you
	Game._log("L/Cpl Chime is back in the hub.", "envoy_home", {"who": WHO})
	Game.changed.emit()


## Mixoo-1 never dies, but just in case: he gets a lift home.
static func _stranded(s: Dictionary) -> void:
	s.ship_id = -1
	s.state = "back"
	s.back_at = Game._now() + 2.0 * 3600.0
	Game._log("L/Cpl Chime lost his ride and is hitching home on a freighter.")


# ================================================================ sending him

## How long the freighter takes from home to this world.
static func freighter_secs(world: String) -> float:
	var r: Dictionary = Game.find_route(Game.HOME, world, true)
	var lanes: int = maxi(1, r.get("path", []).size())
	return lanes * FREIGHTER_LANE


## Send Chime. how = "ship" (Mixoo-1) or "freighter".
static func send(world: String, how: String) -> String:
	var s := state()
	if String(s.state) != "home":
		return "Chime is already away."
	if not world in WORLDS:
		return "Chime can only go to Coruscant or Kamino."
	s.dest = world
	s.ship_id = -1
	var wname := String(Game.planets[world].name)
	if how == "ship":
		var m := Game.mixoo_ship()
		if not m.is_empty():
			if m.has("fleet"):
				Game.leave_fleet(m)
			if m.planet == world and not Game.in_transit(m):
				s.ship_id = int(m.id)
				m.envoy = WHO
				s.state = "out"
				_say_off(wname)
				return "Mixoo-1 is already at %s." % wname
			if Game.move_army(m, world):
				s.ship_id = int(m.id)
				m.envoy = WHO
				s.state = "out"
				_say_off(wname)
				return "Mixoo-1 sets course for %s with L/Cpl Chime aboard." % wname
		how = "freighter"
	s.state = "out"
	s.arrive_at = Game._now() + freighter_secs(world)
	_say_off(wname)
	return "L/Cpl Chime boards a supply freighter for %s: about %s." % [wname, Game.duration_text(freighter_secs(world))]


static func _say_off(wname: String) -> void:
	Game._log("L/Cpl Chime is off to %s." % wname, "envoy_off", {"who": WHO, "world": wname})
	Game.queue_save()
	Game.changed.emit()


## Done at the office: Mixoo-1 heads home (or he takes the freighter back).
static func come_home() -> String:
	var s := state()
	if String(s.state) != "there":
		return ""
	var a := _carrier(s)
	if not a.is_empty():
		Game.move_army(a, Game.HOME)
		s.state = "back"
		Game.changed.emit()
		return "Mixoo-1 heads home with L/Cpl Chime."
	s.state = "back"
	s.back_at = Game._now() + freighter_secs(String(s.dest))
	Game.changed.emit()
	return "L/Cpl Chime catches the next freighter home: about %s." % Game.duration_text(freighter_secs(String(s.dest)))


# ================================================================ the office

static func offers(world: String) -> Array:
	var out := []
	for o in OFFERS.get(world, []):
		if o.get("free_army", false) and Game.json_led:
			continue      # a tracker army is your real LEGO clones
		if o.get("tracker", false) and not Game.json_led:
			continue
		var e: Dictionary = o.duplicate()
		if e.get("hull", "") == "venator" and bool(state().get("replacement", true)):
			e.merge(REPLACEMENT, true)
			e.replacement = true
			if bool(state().get("hurt", false)):
				e.about = "A second Venator while the %s is in the dock. The Admiralty does this just once, at a fraction of the price." % String(state().get("lost_ship", "Venator"))
			else:
				e.about = "The Admiralty replaces the %s you lost. Just this once, at a fraction of the price." % String(state().get("lost_ship", "Venator"))
		# Senate standing: Trusted and up pay fewer credits.
		e.full = int(e.credits)
		e.credits = int(round(float(e.credits) * (1.0 - Senate.discount())))
		out.append(e)
	return out


## Why it can't be bought right now ("" = it can).
static func problem(o: Dictionary) -> String:
	if not there():
		return "Chime isn't at the office"
	if Senate.support() < int(o.need):
		return "Needs %d Senate support" % int(o.need)
	if int(Game.credits[Game.REPUBLIC]) < int(o.credits):
		return "Not enough credits"
	if Game.econ.supplies() < int(o.supplies):
		return "Not enough supplies"
	return ""


static func buy(id: String) -> String:
	var s := state()
	var o := {}
	for e in offers(dest()):
		if e.id == id:
			o = e
	if o.is_empty():
		return "Not on offer here."
	var why := problem(o)
	if why != "":
		return why + "."
	if not Game.econ.spend(int(o.credits), int(o.supplies)):
		return "Not enough credits or supplies."
	if int(o.cost) > 0:
		Senate.add(-int(o.cost), "Requisitioned: %s" % o.name)
	if o.get("replacement", false):
		s.replacement = false
	var wname := String(Game.planets[dest()].name)
	match String(o.get("kind", "ship")):
		"bacta":
			var healed := _heal_all()
			return "Bacta shipment delivered: %d clone%s back on their feet." % [healed, "" if healed == 1 else "s"]
		"express":
			return "Kamino's couriers are on it: %d of your Docks deliver their next clone now." % _express()
	var ready := Game._now() + float(o.hours) * 3600.0
	var orders: Array = s.get("orders", [])
	orders.append({"id": o.id, "name": o.name, "hull": o.get("hull", ""), "kind": o.get("kind", "ship"), "at": dest(), "ready_at": ready})
	s.orders = orders
	Game.queue_save()
	Game.changed.emit()
	if o.get("kind", "ship") == "squad":
		return "%s ordered. They ship out to %s in %s." % [o.name, Game.planets[Game.HOME].name, Game.duration_text(float(o.hours) * 3600.0)]
	return "%s ordered. Ready at %s in %s." % [o.name, wname, Game.duration_text(float(o.hours) * 3600.0)]


static func _run_orders(s: Dictionary, now: float) -> void:
	var left := []
	for o in s.get("orders", []):
		if now < float(o.ready_at):
			left.append(o)
			continue
		_deliver(o)
	s.orders = left


static func _deliver(o: Dictionary) -> void:
	var wname := String(Game.planets[String(o.at)].name)
	if String(o.kind) == "squad":
		var g := Game._garrison(Game.HOME)
		var sq: Dictionary = Game.make_clone_squad()
		Game._tag(sq)
		g.squads.append(sq)
		Game._log("A fresh clone squad from Kamino has reached %s." % Game.planets[Game.HOME].name, "envoy_ready",
			{"who": WHO, "name": "The clone squad", "world": Game.planets[Game.HOME].name})
	else:
		var names: Array = SHIP_NAMES.get(String(o.hull), ["New Ship"])
		var a := Game.add_army({"name": names[randi() % names.size()], "ship": String(o.hull), "squads": []}, Game.REPUBLIC, String(o.at))
		if String(o.hull) == "dropship":
			a.modules = ["recovery"]
		Game._log("%s (%s) is ready for you at %s." % [a.name, o.name, wname], "envoy_ready", {"who": WHO, "name": a.name, "world": wname, "pid": String(o.at)})
	Game.changed.emit()


static func _heal_all() -> int:
	var healed := 0
	for a in Game.armies:
		if a.faction != Game.REPUBLIC:
			continue
		for sq in a.squads:
			for t in sq.troopers:
				if t.get("wounded", false):
					t.erase("wounded")
					t.erase("in_infirmary")
					healed += 1
	Game.changed.emit()
	return healed


static func _express() -> int:
	var n := 0
	for pid in Game.planets:
		if Game.planets[pid].owner != Game.REPUBLIC:
			continue
		for sl in Game.planets[pid].get("slots", []):
			if sl.get("kind", "") == "dock" and sl.has("ready_at"):
				sl.ready_at = 0.0
				n += 1
	Game._run_buildings()
	Game.changed.emit()
	return n


# ================================================================ talking

## Something new to say (the hub's message icon).
static func has_news(id: String) -> bool:
	var s := state()
	if id == "minks":
		return String(s.council) == "due"
	if id == WHO:
		return bool(s.get("news", false)) and String(s.state) == "home"
	return false


## Takes over this character's conversation right now.
static func urgent(id: String) -> bool:
	return has_news(id)


## (Chime's day job, trips and broadcasts, lives in his holonet office now:
## holonet_office.gd. His small talk has a button for it.)


## The dialogue (Game.has_new_talk / DialoguePanel.open use these).
static func talk(id: String) -> Dictionary:
	if id == "minks" and String(state().council) == "due":
		return _council()
	return _chime()


## What an "!action" option in one of these conversations does.
static func act(what: String) -> String:
	var s := state()
	if what.begins_with("dest_"):
		s.pending = what.trim_prefix("dest_")
		return ""
	if what.begins_with("go_"):
		var out := send(String(s.get("pending", "coruscant")), what.trim_prefix("go_"))
		if String(s.council) == "due":
			s.council = "done"
		Game.queue_save()
		return out
	if what == "promote":
		s.promoted = true
		Game._log("Commander Minks field-promotes Pte Chime to Lance Corporal.")
		Game.queue_save()
		Game.changed.emit()
		return ""
	if what in ["brief", "brief_office"]:
		s.news = false
		Game.queue_save()
		Game.changed.emit()
		return ""
	return ""


static func _how_node() -> Dictionary:
	var m := Game.mixoo_ship()
	var free := m.is_empty()
	return {"say": ["And how does he get there? " + ("Mixoo-1 can take him: quick, but she's off the front until he's back. Or he hitches a ride on a supply freighter: slower, and Mixoo-1 stays with you."
		if not free else "Mixoo-1 isn't free, so it's a supply freighter. Slow, but it gets there.")],
		"opts": ([["\"Take Mixoo-1.\"", "!go_ship>sent", 0]] if not free else []) + [["\"The freighter.\"", "!go_freighter>sent", 0]]}


static func _council() -> Dictionary:
	var ship := String(state().get("lost_ship", "Steadfast"))
	var n := {}
	var opener := "Sir. We lost the %s. I won't pretty it up: without a capital ship we can't hold the line, let alone push it." % ship
	if bool(state().get("hurt", false)):
		opener = "Sir. The %s nearly didn't come back. She'll be in the dock for days, and one Venator is one bad day from none. We can't hold the line like that." % ship
	n.start = {"say": [opener,
		"rook|And the droids know it. They'll come at us while we're blind.",
		"hunker|Mixoo-1's a good little ship, but she's not stopping a Munificent. Trust me, I've asked her.",
		"High Command won't hand us another Venator because we asked nicely. Someone has to go to Coruscant or Kamino and make our case in person."],
		"opts": [["\"I'll go myself.\"", "you", 0], ["\"Who can we spare?\"", "who", 0]]}
	n.you = {"say": ["With respect, sir: no. Every world we hold is a world you're holding. The front needs you here.",
		"rook|He's right. You leave, the droids notice by morning."], "opts": [["\"Then who?\"", "who", 0]]}
	n.who = {"say": ["Not me: the company doesn't run itself. Rook has the Armoury, Hunker has the hangar, and Vale's buried in research.",
		"vale|I could pause the research, sir. It would set us back days.",
		"chime|...Sir? I'll go. I've stared at that console for weeks. I know the Admiralty's request system better than anyone here.",
		"Chime. You'd be speaking for the Commander, in front of officers twice your rank."],
		"opts": [["\"Chime it is.\"", "!promote>promote", 0], ["\"Are you sure you're up to it, Chime?\"", "sure", 0]]}
	n.sure = {"say": ["chime|No, sir. But I'm sure I'm the one nobody needs here. That has to count for something.",
		"rook|Kid's got a point."], "opts": [["\"Chime it is.\"", "!promote>promote", 0]]}
	n.promote = {"say": ["Then there's a problem. Regulations: a private can't act on behalf of an officer of your rank.",
		"So. Private Chime, step forward.",
		"*Minks takes a lance corporal's chevron from his own kit and presses it onto Chime's armour.",
		"By field promotion: Lance Corporal Chime. Don't make me regret it.",
		"chime|Sir! I won't, sir!",
		"hunker|Look at him. He's going to cry.",
		"chime|I am NOT going to cry.",
		"Where's he going, Commander? Coruscant has the Admiralty: warships, if the Senate backs us. Kamino has the cloners: troops, transports and bacta."],
		"opts": [["\"Coruscant. We need a ship.\"", "!dest_coruscant>how", 0], ["\"Kamino.\"", "!dest_kamino>how", 0]]}
	n.how = _how_node()
	n.sent = {"say": ["Done. Chime: pack light, and say please a lot.",
		"chime|Yes, sir!",
		"One more thing, Commander. The Senate only backs commanders the holonews loves. Every world we claim, every building, every world that likes us makes Chime's job easier.",
		"Keep an eye on our Senate support. It's on the top bar now, and Chime's office has the rest: click it any time."],
		"opts": [["\"Understood.\"", "", 0]]}
	return {"id": "council", "title": "Who do we send?", "nodes": n}


static func _chime() -> Dictionary:
	var n := {}
	n.start = {"say": ["Sir! Before I forget: the Senate's Information Office cornered me on my way out.",
		"They want footage, sir. Victories, freed worlds, happy citizens. The Senate backs commanders the holonews loves, and right now the holonews has never heard of us.",
		"So I said I'd run our holonet broadcasts. From here, on my console. Vale says it's a terrible idea. Vale also asked if he can do the voiceovers.",
		"It's all in the holonet office now: the broadcasts, the worlds, the trips to Coruscant and Kamino. Want to see?"],
		"opts": [["\"Show me.\"", "!brief_office>", 0], ["\"Later. Good work, Lance Corporal.\"", "!brief>", 0]]}
	return {"id": "chat", "title": "Holonet & requisitions", "nodes": n}
