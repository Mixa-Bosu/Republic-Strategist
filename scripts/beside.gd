class_name Beside
extends RefCounted
## Fights beside another regiment (v0.89). Casper (Dec 22) picked "Fight
## beside them once" for how you meet each one: a call for help, a detachment
## of yours landed beside three of theirs. If you win, their commander takes
## your calls from then on (Contacts), and his armour comes when he trusts you. Soi's 496th on Mygeeto (v0.52) was
## the first, and runs on the same rails. Worlds, words and who asks are ours
## to pick; the regiments and their named men are Casper's own.
##
## Every fight goes through the same steps (state(reg).step):
##   ""       not yet. Due `after` turns into the chip story's hunt
##   ask      `who` wants a word (talk to him: "!side_<reg>")
##   call     story/side/<call>.txt plays: what came over the radio
##   relief   fly a ship with a detachment to `world` and pick RELIEVE in its
##            orders (battle.start_relief). No space battle, and the world
##            stays theirs either way
##   won      story/side/<won>.txt
##   done     you've met: Chime has their commander's channel (the 100th have
##            none, so their armour is in the lockers right away)
##
## Captain Uro comes first (v0.96). Casper: "Uro needs to introduce you to the
## regiment so you can unlock the other regiment skins". INTRO_AFTER turns into
## the hunt he wants a word, and until you've had it nobody but Soi's brothers
## calls. When you've met the last of them his part is done: he goes from a [C]
## to a [CK], and joins your roster (uro_joins).
##
## The men in the escape pods (Dec 24, Pods). Casper: "For the escape pods we
## can make Uro, Marker, Plasma and Finch in one and the other Looker, Crowe
## ... so we can find each of the regiments separately". In a campaign where
## the pods went, nobody introduces anybody (Uro is down there himself), and
## the 50th and the 91st call late, because they've found men of yours:
## POD_ROWS on top of their rows here. row(reg) is what counts today.
##
## A new one: a row here, its men in Cast.ALLIES, two story files, and the
## regiment's armour (Bodygroups).
##   key      where its state lives in Game.sides ("" = "beside_<reg>")
##   men      Cast.ALLIES ids. They fight under your orders but aren't yours:
##            no XP, no records, and nobody loses them for good
##   droids   [name, how many]: "B1", "B2", "OOM" (an officer), "BX", "DDK"
##   boss     the tactical droid that leads them, by name (mission "general")
##   prisoner the one of theirs who sits in the cell (mission "rescue")
##   mission  what the fight is about (Mission.KINDS), "" = the plain old one
##   own      this fight's own title, brief, goal, won and lost for that
##            mission, the wreck it is about (landmark: Mission.LANDMARKS) and
##            how many of the droids are there when you land (first)

const FIGHTS := {
	"496": {"key": "soi", "world": "mygeeto", "after": 6, "who": "tessek", "men": ["piton", "drift", "ash"], "along": "relief",
		"droids": [["B1", 5], ["B2", 2], ["OOM", 1]], "mission": "",
		"call": "soi_call", "won": "soi_won",
		"wants": "Cpl. Soi has been listening to an old frequency all morning. He'd like a word, sir.",
		"goal": "Soi: help the 496th Special Environment Battalion on Mygeeto (send a detachment, order: Relieve)",
		"card": "Allies: 496th Special Environment Battalion, pinned down on a ridge.",
		"title": "Relieve the 496th Special Environment Battalion: Mygeeto",
		"down": "Landed: Mygeeto, 496th Special Environment Battalion. Piton: \"About time, 77th! They're all round the ridge!\"",
		"holding": "496th Special Environment Battalion on Mygeeto: still holding"},
	"38": {"world": "christophsis", "after": 14, "who": "torque", "men": ["hatch", "tread", "gauge"], "along": "beside_38",
		"droids": [["B1", 6], ["B2", 3], ["OOM", 1], ["BX", 2]], "mission": "hold",
		"own": {"landmark": "dead_tank", "title": "Defend the tank crew", "brief": "Objective: Hold tank position until the recovery ship lands",
			"goal": "Hold tank position", "zone_name": "Tank position",
			"won": "Recovery ship landed. Tank crew and tank: safe.", "lost": "Position overrun. Fall back."},
		"call": "38_call", "won": "38_won",
		"wants": "Pte. Bell has a tank crew on the open band, and they're in trouble. He'd like a word, sir.",
		"goal": "Bell: help the 38th Armoured Division on Christophsis (send a detachment, order: Relieve)",
		"card": "Allies: 3 men of the 38th Armoured Division, tank disabled. Recovery ship: inbound.",
		"title": "Cover the 38th Armoured Division: Christophsis",
		"down": "Landed: Christophsis, 38th Armoured Division. Hatch: \"Mind the paint, 77th. What's left of it.\"",
		"holding": "38th Armoured Division on Christophsis: still holding"},
	"91": {"world": "saleucami", "after": 24, "who": "looker", "men": ["merrick", "mellow", "crash"], "along": "beside_91",
		"droids": [["B1", 6], ["B2", 3], ["OOM", 1], ["DDK", 1]], "mission": "cannon",
		"own": {"first": 10, "title": "Blow their guns", "brief": "Objective: Destroy both cannons with charges",
			"won": "Both guns destroyed", "lost": "Guns still firing. Fall back."},
		"call": "91_call", "won": "91_won",
		"wants": "Lt. Looker has riders of another regiment on the net. He'd like a word, sir.",
		"goal": "Looker: help the 91st Headhunters Company on Saleucami (send a detachment, order: Relieve)",
		"card": "Allies: 3 riders of the 91st Headhunters Company. Targets: 2 heavy guns.",
		"title": "Destroy the guns with the 91st Headhunters Company: Saleucami",
		"down": "Landed: Saleucami, 91st Headhunters Company. Merrick: \"You brought charges. I like you already.\"",
		"holding": "91st Headhunters Company on Saleucami: still watching the guns"},
	"100": {"world": "umbara", "after": 34, "who": "rook", "men": ["deuce"], "along": "beside_100", "prisoner": "ante",
		"droids": [["B1", 7], ["B2", 2], ["OOM", 1], ["BX", 3]], "mission": "rescue",
		"own": {"first": 12, "title": "Get Ante out", "brief": "Objective: Free Ante, extract detachment", "prisoner_name": "Ante",
			"won": "Ante extracted", "lost": "Ante lost. Fall back."},
		"call": "100_call", "won": "100_won",
		"wants": "Lt. Rook has had a call from the 100th Clone Company, and he isn't happy about it. He'd like a word, sir.",
		"goal": "Rook: help the 100th Clone Company on Umbara (send a detachment, order: Relieve)",
		"card": "Prisoner: Pte. Ante, 100th Clone Company. Ally: Sgt. Deuce.",
		"title": "Rescue Pte. Ante, 100th Clone Company: Umbara",
		"down": "Landed: Umbara, 100th Clone Company. Deuce: \"He's in there. Quietly, if we can.\"",
		"holding": "100th Clone Company on Umbara: still watching the cell"},
	"50": {"world": "utapau", "after": 44, "who": "starrs", "men": ["mixa", "whisk", "bell50"], "along": "beside_50",
		"droids": [["B1", 5], ["B2", 3], ["BX", 1], ["DDK", 1]], "boss": "Tactical droid TX-19", "mission": "general",
		"own": {"title": "Take down TX-19", "brief": "Objective: Eliminate TX-19. Result: all other droids shut down",
			"won": "TX-19 destroyed. Droids shutting down.", "lost": "TX-19 still active. Fall back."},
		"call": "50_call", "won": "50_won",
		"wants": "Cpl. Starrs has a sergeant of the 50th Saberjowl Regiment on the net. He'd like a word, sir.",
		"goal": "Starrs: help the 50th Saberjowl Regiment on Utapau (send a detachment, order: Relieve)",
		"card": "Allies: 3 men of the 50th Saberjowl Regiment. Target: tactical droid.",
		"title": "Destroy TX-19 with the 50th Saberjowl Regiment: Utapau",
		"down": "Landed: Utapau, 50th Saberjowl Regiment. Mixa: \"Clear signal, good company. Let's go and break a droid.\"",
		"holding": "50th Saberjowl Regiment on Utapau: still watching TX-19"},
}
## What is different about them once the pods have gone (row).
##   pod    whose they are (Pods.PODS): those men hold a ledge there until you
##          come (battle._place_pod), and go home with you
const POD_ROWS := {
	"50": {"pod": "uro", "who": "chime", "call": "50_tap", "won": "50_home", "along": "",
		"guard": "Protect Uro's team",
		"wants": "Pte. Chime hears something on the old Bastion channel. He'd like a word, sir.",
		"goal": "Chime: bring home Uro's team, Utapau (send a detachment, order: Relieve)",
		"card": "Allies: 3 men of the 50th Saberjowl Regiment. Found: Capt. Uro, Marker, Plasma, Finch. Target: tactical droid.",
		"title": "Bring home Uro's team: Utapau",
		"down": "Landed: Utapau, 50th Saberjowl Regiment. Uro: \"Sir! Over here! We're holding!\"",
		"holding": "Capt. Uro's team on Utapau: still holding, with the 50th Saberjowl Regiment"},
	"91": {"pod": "looker", "who": "chime", "call": "91_tracks", "won": "91_home", "along": "",
		"guard": "Protect Looker's team",
		"wants": "Pte. Chime has riders on the net, and they've found some footprints. He'd like a word, sir.",
		"goal": "Chime: bring home Looker and Crowe, Saleucami (send a detachment, order: Relieve)",
		"card": "Allies: 3 riders of the 91st Headhunters Company. Found: Lt. Looker, Crowe. Targets: 2 heavy guns.",
		"title": "Bring home Looker and Crowe: Saleucami",
		"down": "Landed: Saleucami, 91st Headhunters Company. Looker: \"General! Mind the big gun. We live under it.\"",
		"holding": "Lt. Looker and Crowe on Saleucami: still holding, with the 91st Headhunters Company"},
}
const POD_AFTER := 8          # turns after the hunt's lead until Finch taps
const POD_GAP := 10           # ... and from his team coming home to the footprints
const POD_THANKS := 3         # what it's worth to their commander that nobody from the pod was wounded
const GAP := 4                # turns between one call for help and the next
const OPEN := 2               # this many can be waiting for you at once
const INTRO_AFTER := 10       # turns into the hunt: Captain Uro has a word with you
const OWN := ["496"]          # Soi's: nobody has to introduce his brothers
const URO := {"name": "Uro", "num": "CC-7706", "rank": "captain", "role": "", "cast": "uro", "cls": "infantry"}
const RANKS := {"OOM": "sergeant", "BX": "corporal", "DDK": "corporal"}
const MODELS := {"B2": "b2", "BX": "commando", "DDK": "droideka"}
const NAMES := {"B1": "B1-%03d", "B2": "B2-%02d", "OOM": "OOM-%03d", "BX": "Commando BX-%02d", "DDK": "Droideka %02d"}


static var _rows := {}

## This regiment's row in this campaign.
static func row(reg: String) -> Dictionary:
	if not Pods.used() or not POD_ROWS.has(reg):
		return FIGHTS[reg]
	if not _rows.has(reg):
		var r: Dictionary = FIGHTS[reg].duplicate(true)
		r.merge(POD_ROWS[reg], true)
		r.make_read_only()
		_rows[reg] = r
	return _rows[reg]


static func state(reg: String) -> Dictionary:
	var key := String(FIGHTS[reg].get("key", "beside_" + reg))
	if not Game.sides.has(key):
		Game.sides[key] = {"step": ""}
	return Game.sides[key]


static func step(reg: String) -> String:
	return String(state(reg).get("step", ""))


## Has Captain Uro introduced you to the other regiments? (Nobody has to in a
## campaign where he's missing.)
static func introduced() -> bool:
	return Pods.used() or String(Game.sides.get("intro", "")) == "done"


## Is this man still needed for one of them? (Cast.tag)
static func needs(id: String) -> bool:
	if id == "uro" and not Pods.used():
		return FIGHTS.keys().any(func(reg): return step(reg) != "done")
	return FIGHTS.keys().any(func(reg): return String(row(reg).who) == id and step(reg) != "done")


static func world_name(reg: String) -> String:
	return String(Game.planets.get(String(FIGHTS[reg].world), {}).get("name", "their world"))


## Who comes to you about it: him, or Minks if he has fallen or is hurt.
static func asker(reg: String) -> String:
	var who := String(row(reg).who)
	return "minks" if Cast.gone(who) or Game.cast_wounded(who) else who


# ================================================================ timing

## Is it time for this one? The men in the pods are heard of after everything
## else that has to happen first: the hunt's lead (ChipStory), and Looker after
## Uro.
static func _time(reg: String, into: int) -> bool:
	if not row(reg).has("pod"):
		return into >= int(FIGHTS[reg].after) and (reg in OWN or introduced())
	if not Pods.is_lost(String(row(reg).pod)):
		return false
	if reg == "50":
		return ChipStory.step() == "lead" and Game.turn >= int(ChipStory.state().get("lead_turn", Game.turn)) + POD_AFTER
	return step("50") == "done" and Game.turn >= int(state("50").get("home_turn", Game.turn)) + POD_GAP


## With the war's clock and after every war step (SideStories.tick). into: how
## many turns the hunt has been on.
static func tick(into: int) -> void:
	if into >= INTRO_AFTER and String(Game.sides.get("intro", "")) == "" and not Pods.used():
		Game.sides.intro = "ask"
		Game._log("Captain Uro knows men in most of the regiments out here. He'd like a word, sir.", "uro_ask", {})
		Game.changed.emit()
	var waiting := 0
	for reg in FIGHTS:
		if step(reg) in ["ask", "call", "relief"] and not row(reg).has("pod"):
			waiting += 1
	for reg in FIGHTS:
		var f := row(reg)
		var s := state(reg)
		if not Game.planets.has(String(f.world)):
			continue
		var ours: bool = Game.planets[f.world].owner == Game.REPUBLIC
		match step(reg):
			"":
				if not _time(reg, into):
					continue
				# (Men of yours are down there: that isn't over because you hold
				# the world. What the droids have left there is where they are.)
				if ours and not f.has("pod"):
					# You hold their world already: they're your neighbours there.
					s.step = "done"
					Game._log("Visiting: %s, on %s" % [Regiments.title(reg), world_name(reg)])
					_met(reg, true)
					continue
				# (Nor do they wait behind the others' calls.)
				if not f.has("pod"):
					if waiting >= OPEN or Game.turn < int(Game.sides.get("next_call", 0)):
						continue
					waiting += 1
				elif Envoy.away(String(f.who)):
					continue      # (Chime has to be aboard to hear them)
				Game.sides.next_call = Game.turn + GAP
				SideStories._set_step(s, "ask", false)
				Game._log(String(f.wants), "%s_ask" % String(f.get("key", reg)), {})
			"relief":
				if ours and not f.has("pod"):
					# You took the whole world: that got them out too.
					SideStories._set_step(s, "won", true)


## Whose world is it on the day the call plays? (the story reads it)
static func _whose(reg: String) -> void:
	Game.flags[reg + "_ours"] = "yes" if Game.planets.get(String(FIGHTS[reg].world), {}).get("owner", "") == Game.REPUBLIC else "no"


## The story to play now ("" = none), like SideStories.take_due.
static func take_due() -> String:
	for reg in FIGHTS:
		var s := state(reg)
		var d := String(s.get("due", ""))
		if d == "" and step(reg) in ["call", "won"]:
			d = step(reg)   # (the game was saved in the middle of it)
		if d != "":
			s.due = ""
			return String(row(reg).get(d, ""))
	return ""


static func is_story(what: String) -> bool:
	return FIGHTS.keys().any(func(reg): return what in [row(reg).call, row(reg).won])


## Its file.
static func story_path(what: String) -> String:
	return "res://story/%s/%s.txt" % ["pods" if FIGHTS.keys().any(func(reg): return row(reg).has("pod") and what in [row(reg).call, row(reg).won]) else "side", what]


## If the man who picked up the call has fallen since, Chime was at the desk:
## he says those lines in the story {who: who instead}.
static func stand_in(what: String) -> Dictionary:
	var out := Pods.stand_in() if Pods.used() else {}
	for reg in FIGHTS:
		if what in [row(reg).call, row(reg).won] and Game.cast_dead(String(row(reg).who)):
			out[String(row(reg).who)] = "chime"
	return out


## A story has played: the step after it.
static func after_story(what: String) -> void:
	for reg in FIGHTS:
		var f := row(reg)
		if what == String(f.call):
			state(reg).step = "relief"
			Game._log("%s Send a detachment to %s, order Relieve." % [f.card, world_name(reg)])
		elif what == String(f.won):
			state(reg).step = "done"
			state(reg).home_turn = Game.turn
			_met(reg)
			if f.has("pod"):
				Pods.bring_home(String(f.pod))
				if reg == "50":
					Contacts.state(reg).greeted = true      # (Myre has just told you who he is)
				if state(reg).get("unhurt", false):
					Contacts.add(reg, POD_THANKS)
					Game._log("%s: trust +%d. Nobody from the pod was wounded." % [Regiments.title(reg), POD_THANKS])


static func _met(reg: String, next_door := false) -> void:
	Game.flags[String(Regiments.STORY[reg])] = true
	if reg == "496":
		state(reg).next_intel = Game.turn + 2   # (SideStories._link_intel)
	# Four of them have a commander on Chime's channels now, and he sends the
	# armour when he trusts you (Contacts). The 100th hand it over right away.
	if Contacts.PEOPLE.has(reg):
		Contacts.meet(reg, false, next_door)
	else:
		Regiments.meet(reg)
	if reg == "91":
		Handbooks.take("arf")   # (Casper: ARF and BARC "will be learned from the headhunters")
	uro_joins()


## Everybody he knows, you know: Captain Uro is one of the men you can send
## now, and can lose. Aboard the first ship with room for him.
static func uro_joins() -> void:
	if Pods.used():
		return      # (he comes home with his own team: Pods.bring_home)
	if Game.phase != "campaign" or Cast.tag("uro") != "CK" or Game.cast_dead("uro") or not Game.cast_trooper("uro").is_empty():
		return
	var t := URO.duplicate(true)
	t.perks = (Cast.ALONG_PERKS.uro as Array).duplicate()
	var ship := Prologue.berth([t], "Captain Uro")
	if ship.is_empty():
		return
	Game._log("Captain Uro now joins your ground missions. Ship: %s." % ship.name, "uro_ready", {"ship": ship.name})


## A campaign was loaded: in one from before v0.96 the calls had already begun.
static func sync() -> void:
	if not introduced() and FIGHTS.keys().any(func(reg): return not reg in OWN and step(reg) != ""):
		Game.sides.intro = "done"
	uro_joins()


# ================================================================ the fight

## Which regiment a ship here can relieve ("" = none). OrdersMenu's RELIEVE.
static func here(a: Dictionary) -> String:
	for reg in FIGHTS:
		if step(reg) == "relief" and String(a.get("planet", "")) == String(FIGHTS[reg].world):
			return reg
	return ""


## The ship of yours that is there with men to land ({} = none).
static func ship_there(reg: String) -> Dictionary:
	var pid := String(FIGHTS[reg].world)
	if step(reg) != "relief" or Game.battles.has(pid):
		return {}
	for a in Game.armies_at(pid, Game.REPUBLIC):
		if a.has("ship") and not Game.in_transit(a) and not party(a).is_empty():
			return a
	return {}


## Where the button on a checklist goes: down there once you have a ship over
## them, else to the world on the map. (Over a world of your own nobody asks
## for orders, so this and the ship's own panel are the ways to land.)
static func way(reg: String) -> String:
	return "relieve_" + reg if not ship_there(reg).is_empty() else "world_" + String(FIGHTS[reg].world)


## Why it can't go now ("" = it can).
static func problem(a: Dictionary) -> String:
	var reg := here(a)
	if reg != "" and party(a).is_empty():
		return "Fit soldiers aboard: 0. A detachment is needed for the %s." % Regiments.title(reg)
	return ""


## The detachment that goes down: the best one aboard this ship (or its fleet
## at that world, Game.team_worth). {army, squad}, or {}.
static func party(a: Dictionary) -> Dictionary:
	var best := {}
	var best_n := 0
	for m in Game.fleet_members(a):
		if String(m.get("planet", "")) != String(a.get("planet", "")) or Game.in_transit(m):
			continue
		for sq in m.get("squads", []):
			var n: int = Game.team_worth(sq)
			if n > best_n:
				best_n = n
				best = {"army": m, "squad": sq}
	return best


## What the RELIEVE card says for this ship.
static func card(a: Dictionary) -> String:
	var f := row(here(a))
	return ("%s Detachment: your pick, at the gunship. Space battle: none. %s" % [f.card, Cast.along_line(String(f.along))]).strip_edges()


## Their men, as battle units. f = another fight's row (Contacts.row), else
## the one you met them in.
static func men(reg: String, f := {}) -> Array:
	var out := []
	for id in (row(reg) if f.is_empty() else f).men:
		out.append(_man(reg, id, -3000 - out.size()))
	return out


static func _man(reg: String, id: String, uid: int) -> Dictionary:
	var ci := Cast.info(id)
	var body: Dictionary = (ci.get("body", {}) as Dictionary).duplicate()
	body.armour = String(ci.kit)
	return {"name": Cast.surname(id), "rank": String(ci.rank), "role": "", "cls": String(ci.get("cls", "infantry")),
		"body": body, "uid": uid, "ally": true, "unit": Regiments.title(reg), "id": id}


## The man of theirs in the droids' cell (battle.gd _captive_trooper).
static func prisoner(reg: String, f := {}) -> Dictionary:
	var t := _man(reg, String((row(reg) if f.is_empty() else f).prisoner), -3050)
	t.captive = true
	return t


## The droids round them.
static func droids(reg: String, f := {}) -> Array:
	if f.is_empty():
		f = row(reg)
	var out := []
	for s in f.droids:
		var kind := String(s[0])
		for k in int(s[1]):
			var n := out.size()
			var t := {"name": String(NAMES[kind]) % ((10 + n) if kind in ["B2", "BX"] else (100 + n * 13)), "rank": String(RANKS.get(kind, "private")),
				"role": "", "droid": true, "uid": -3100 - n}
			if MODELS.has(kind):
				t.model = MODELS[kind]
			out.append(t)
	if f.has("boss"):
		out.append({"name": String(f.boss), "rank": "lieutenant", "role": "", "droid": true, "model": "tactical", "boss": true, "uid": -3199})
	return out


## The fight is over (main.gd). unhurt: nobody from the pod went down in it.
static func over(reg: String, won: bool, unhurt := false) -> void:
	if step(reg) != "relief":
		return
	var s := state(reg)
	if won:
		s.unhurt = unhurt
		SideStories._set_step(s, "won", true)
	else:
		s.tries = int(s.get("tries", 0)) + 1
		Game._log("Relief force back aboard. %s. Can be tried again." % row(reg).holding)
	Game.changed.emit()


# ================================================================ the hub

## Lines for the hub checklist. "act": who to talk to, or the world to show.
static func objectives() -> Array:
	var out := []
	if String(Game.sides.get("intro", "")) == "ask":
		out.append({"text": "Talk to %s" % (Cast.short_of("uro") if Cast.known("uro") else "a crew member"), "done": false, "act": "talk_uro"})
	for reg in FIGHTS:
		match step(reg):
			"ask" when not _off(reg):
				var who := asker(reg)
				out.append({"text": "Talk to %s" % (Cast.short_of(who) if Cast.known(who) else "a crew member"), "done": false, "act": "talk_" + who})
			"relief":
				out.append({"text": String(row(reg).goal), "done": false, "act": way(reg)})
	return out


## He's off the ship (Chime, as your envoy): it waits until he's back.
static func _off(reg: String) -> bool:
	return Envoy.away(asker(reg))


## The regiment this man has come to you about ("" = none, "intro" = Captain
## Uro, about all of them).
static func asking(id: String) -> String:
	if id == "uro" and String(Game.sides.get("intro", "")) == "ask":
		return "intro"
	for reg in FIGHTS:
		if step(reg) == "ask" and asker(reg) == id and not _off(reg):
			return reg
	return ""


static func talk(id: String) -> Dictionary:
	var reg := asking(id)
	if reg == "intro":
		return {"id": "chat", "title": String(INTRO.title), "nodes": {
			"start": {"say": INTRO.say, "opts": [["\"Introduce us, Captain.\"", "!side_intro>done", 2], ["\"Another time.\"", "wait", 0]]},
			"done": {"say": INTRO.done, "opts": [["\"We will.\"", "", 0]]},
			"wait": {"say": INTRO.wait, "opts": [["\"Soon.\"", "", 0]]}}}
	var name := Cast.surname(id)
	var t: Dictionary = (POD_ASKS if row(reg).has("pod") else ASKS).get(reg, {}) if id == String(row(reg).who) else {}
	if t.is_empty():
		t = {"title": "A call from the %s" % Regiments.title(reg), "say": ["Sir. We've picked up a call for help. The %s, on %s." % [Regiments.title(reg), world_name(reg)], "You'll want to hear it."],
			"wait": ["Yes, sir. I'll keep the channel open."]}
	var n := {}
	n.start = {"say": t.say, "opts": [["\"Play it, %s.\"" % name, "!side_%s>" % reg, 2], ["\"In a moment.\"" if id == "minks" else "\"In a moment, %s.\"" % _rank_word(id), "wait", 0]]}
	n.wait = {"say": t.wait, "opts": [["\"I won't keep you waiting.\"", "", 0]]}
	return {"id": "chat", "title": String(t.title), "nodes": n}


static func _rank_word(id: String) -> String:
	return String(Ranks.info(String(Cast.info(id).get("rank", "private"))).get("n", "Trooper"))


## Captain Uro, before any of them calls (but Soi's brothers).
const INTRO := {"title": "Introductions",
	"say": ["Commander. The 77th is new. Nobody out here knows us yet.",
		"They know me. I've stood in the mud with most of them. The 38th Armoured Division. The 91st Headhunters Company. The 100th Clone Company. The 50th Saberjowl Regiment.",
		"Let me put a word in for you. When one of them is in trouble, he'll call us."],
	"done": ["I'll send word round today, sir.",
		"Stand beside a regiment once and they don't forget it. Their commander picks up when you call. Do it a few times, and he'll send you their armour."],
	"wait": ["Yes, sir. They'll keep. They're stubborn."]}

## What Chime says about the men from the pods.
const POD_ASKS := {
	"50": {"title": "The old channel", "say": ["Sir! Have you got five minutes? It's always five minutes.",
			"I listen to the old Bastion channel every night. There's never anybody on it. I just think somebody should.",
			"Tonight it's TAPPING, sir!"],
		"wait": ["Yes, sir! I'll write down what it taps. So far it's mostly taps."]},
	"91": {"title": "Some footprints", "say": ["Sir! There's a new voice on the net, with engines behind it. The 91st Headhunters Company. They ride things.",
			"They want to know if anybody's lost an officer.",
			"WE'VE lost an officer!"],
		"wait": ["I'll ask them to keep following, sir. They sound like they enjoy it."]},
}

## What each of them says when he comes to you about it.
const ASKS := {
	"496": {"title": "Soi's brothers", "say": ["Sir. Sorry. I've had the old 212th frequency on all morning, and I've just heard my brothers on it.",
			"The lads who went to the 496th Special Environment Battalion. They're on Mygeeto, and they're in trouble. Pinned down on a ridge, sir.",
			"Can I play you what they sent?"],
		"wait": ["Yes, sir. They've held this long. They'll hold a bit longer."]},
	"38": {"title": "38th Armoured Division: a tank in trouble", "say": ["Sir. I've had a tank crew on the open band for an hour. 38th Armoured Division. They've been arguing about an engine.",
			"They're losing the argument. And there are droids coming.",
			"You should hear it, sir."],
		"wait": ["Right, sir. They're not going anywhere. That's sort of the problem."]},
	"91": {"title": "Riders on Saleucami", "say": ["Commander. I've had riders on the net all morning. You can hear the engines behind them. Lovely.",
			"The 91st Headhunters Company, on Saleucami. They've found something they can't outrun.",
			"You should hear this."],
		"wait": ["Of course, Commander. They ride fast. They can wait fast."]},
	"100": {"title": "100th Clone Company: a man missing", "say": ["The 100th Clone Company called in. Zero Company, they call themselves. They're on Umbara.",
			"The droids have one of theirs.",
			"Listen to it, sir."],
		"wait": ["Don't take long."]},
	"50": {"title": "A clear signal", "say": ["Sir! Got a minute? I've a sergeant of the 50th Saberjowl Regiment on the net, all the way from Utapau. Clear as anything.",
			"He'd like some company down there. He's being very polite about it.",
			"Shall I play it?"],
		"wait": ["I'll keep the line warm, sir."]},
}


## "side_<reg>" from a talk: play what they sent.
static func act(reg: String) -> void:
	if reg == "intro":
		Game.sides.intro = "done"
		Game._log("Capt. Uro contacted: %s" % ", ".join(FIGHTS.keys().filter(func(r): return not r in OWN).map(Regiments.title)))
		Game.queue_save()
		Game.changed.emit()
		return
	if step(reg) == "ask":
		_whose(reg)
		SideStories._set_step(state(reg), "call", true)
