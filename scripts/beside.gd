class_name Beside
extends RefCounted
## Fights beside another regiment (v0.89). Casper (Dec 22) picked "Fight
## beside them once" for how you meet each one: a call for help, a detachment
## of yours landed beside three of theirs, and if you win their armour is in
## the lockers for good (Regiments.meet). Soi's 496th on Mygeeto (v0.52) was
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
##   done     their armour is in the lockers
##
## Captain Uro comes first (v0.96). Casper: "Uro needs to introduce you to the
## regiment so you can unlock the other regiment skins". INTRO_AFTER turns into
## the hunt he wants a word, and until you've had it nobody but Soi's brothers
## calls. When you've met the last of them his part is done: he goes from a [C]
## to a [CK], and joins your roster (uro_joins).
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
		"wants": "Cpl Soi has been listening to an old frequency all morning. He'd like a word, sir.",
		"goal": "Soi: the 496th are pinned down on Mygeeto. Fly a detachment there and choose Relieve",
		"card": "Soi's brothers of the 496th are pinned down on a ridge.",
		"title": "Relieve the 496th on Mygeeto!",
		"down": "Down beside the 496th on Mygeeto. Piton: \"About time, 77th! They're all round the ridge!\"",
		"holding": "The 496th are still holding on Mygeeto."},
	"38": {"world": "christophsis", "after": 14, "who": "torque", "men": ["hatch", "tread", "gauge"], "along": "beside_38",
		"droids": [["B1", 6], ["B2", 3], ["OOM", 1], ["BX", 2]], "mission": "hold",
		"own": {"landmark": "dead_tank", "title": "Cover the tank crew", "brief": "Keep the droids off the crew until the recovery ship is down.",
			"goal": "Hold the ground by the tank", "zone_name": "Ground by the tank",
			"won": "The recovery ship is down. The 38th are going home, tank and all.", "lost": "They've overrun the crew's position. Fall back!"},
		"call": "38_call", "won": "38_won",
		"wants": "Pte. Bell has a tank crew on the open band, and they're in trouble. He'd like a word, sir.",
		"goal": "Bell: a crew of the 38th are stuck by their tank on Christophsis. Fly a detachment there and choose Relieve",
		"card": "Three of the 38th are stuck beside their dead tank, and a recovery ship is on its way.",
		"title": "Cover the 38th on Christophsis!",
		"down": "Down beside the 38th on Christophsis. Hatch: \"Mind the paint, 77th. What's left of it.\"",
		"holding": "Hatch's crew are still dug in by their tank on Christophsis."},
	"91": {"world": "saleucami", "after": 24, "who": "looker", "men": ["merrick", "mellow", "crash"], "along": "beside_91",
		"droids": [["B1", 6], ["B2", 3], ["OOM", 1], ["DDK", 1]], "mission": "cannon",
		"own": {"first": 10, "title": "Blow their guns", "brief": "The 91st found both guns. Plant a charge on each, then get clear before it blows.",
			"won": "Both guns are gone! The 91st can ride again.", "lost": "The guns are still firing. Pull back!"},
		"call": "91_call", "won": "91_won",
		"wants": "Lt. Looker has riders of another regiment on the net. He'd like a word, sir.",
		"goal": "Looker: the 91st have found two big guns on Saleucami. Fly a detachment there and choose Relieve",
		"card": "Three riders of the 91st have found two big guns, and have nothing left to blow them with.",
		"title": "Blow the guns with the 91st on Saleucami!",
		"down": "Down beside the 91st on Saleucami. Merrick: \"You brought charges. I like you already.\"",
		"holding": "Merrick's riders are still watching those guns on Saleucami."},
	"100": {"world": "umbara", "after": 34, "who": "rook", "men": ["deuce"], "along": "beside_100", "prisoner": "ante",
		"droids": [["B1", 7], ["B2", 2], ["OOM", 1], ["BX", 3]], "mission": "rescue",
		"own": {"first": 12, "title": "Get Ante out", "brief": "Open the cell, cut Ante loose, then get him back to the gunship alive.", "prisoner_name": "Ante",
			"won": "Ante's aboard! Everyone out.", "lost": "We've lost him. Break contact."},
		"call": "100_call", "won": "100_won",
		"wants": "Lt. Rook has had a call from the 100th, and he isn't happy about it. He'd like a word, sir.",
		"goal": "Rook: the droids are holding a man of the 100th on Umbara. Fly a detachment there and choose Relieve",
		"card": "The droids have Private Ante of the 100th in a cell, and Sgt Deuce is going in after him.",
		"title": "Get Ante of the 100th off Umbara!",
		"down": "Down beside Sgt Deuce of the 100th on Umbara. Deuce: \"He's in there. Quietly, if we can.\"",
		"holding": "Deuce is still watching that cell on Umbara."},
	"50": {"world": "utapau", "after": 44, "who": "starrs", "men": ["mixa", "whisk", "bell50"], "along": "beside_50",
		"droids": [["B1", 5], ["B2", 3], ["BX", 1], ["DDK", 1]], "boss": "Tactical droid TX-19", "mission": "general",
		"own": {"title": "Take down TX-19", "brief": "One tactical droid runs every droid here. Bring it down and the rest shut off.",
			"won": "TX-19 is scrap! The droids are shutting off.", "lost": "TX-19 is still standing. Pull back!"},
		"call": "50_call", "won": "50_won",
		"wants": "Cpl Starrs has a sergeant of the 50th on the net. He'd like a word, sir.",
		"goal": "Starrs: the 50th want help with a tactical droid on Utapau. Fly a detachment there and choose Relieve",
		"card": "Three of the 50th have found the tactical droid that runs every droid on Utapau.",
		"title": "Take down TX-19 with the 50th on Utapau!",
		"down": "Down beside the 50th on Utapau. Mixa: \"Clear signal, good company. Let's go and break a droid.\"",
		"holding": "Mixa's team are still watching TX-19 on Utapau."},
}
const GAP := 4                # turns between one call for help and the next
const OPEN := 2               # this many can be waiting for you at once
const INTRO_AFTER := 10       # turns into the hunt: Captain Uro has a word with you
const OWN := ["496"]          # Soi's: nobody has to introduce his brothers
const URO := {"name": "Uro", "num": "CC-7706", "rank": "captain", "role": "", "cast": "uro", "cls": "infantry"}
const RANKS := {"OOM": "sergeant", "BX": "corporal", "DDK": "corporal"}
const MODELS := {"B2": "b2", "BX": "commando", "DDK": "droideka"}
const NAMES := {"B1": "B1-%03d", "B2": "B2-%02d", "OOM": "OOM-%03d", "BX": "Commando BX-%02d", "DDK": "Droideka %02d"}


static func state(reg: String) -> Dictionary:
	var key := String(FIGHTS[reg].get("key", "beside_" + reg))
	if not Game.sides.has(key):
		Game.sides[key] = {"step": ""}
	return Game.sides[key]


static func step(reg: String) -> String:
	return String(state(reg).get("step", ""))


## Has Captain Uro introduced you to the other regiments?
static func introduced() -> bool:
	return String(Game.sides.get("intro", "")) == "done"


## Is this man still needed for one of them? (Cast.tag)
static func needs(id: String) -> bool:
	if id == "uro":
		return FIGHTS.keys().any(func(reg): return step(reg) != "done")
	return FIGHTS.keys().any(func(reg): return String(FIGHTS[reg].who) == id and step(reg) != "done")


static func world_name(reg: String) -> String:
	return String(Game.planets.get(String(FIGHTS[reg].world), {}).get("name", "their world"))


static func short(reg: String) -> String:
	return String(Bodygroups.REGS[reg].short)


## Who comes to you about it: him, or Minks if he has fallen or is hurt.
static func asker(reg: String) -> String:
	var who := String(FIGHTS[reg].who)
	return "minks" if Game.cast_dead(who) or Game.cast_wounded(who) else who


# ================================================================ timing

## With the war's clock and after every war step (SideStories.tick). into: how
## many turns the hunt has been on.
static func tick(into: int) -> void:
	if into >= INTRO_AFTER and String(Game.sides.get("intro", "")) == "":
		Game.sides.intro = "ask"
		Game._log("Captain Uro knows men in most of the regiments out here. He'd like a word, sir.", "uro_ask", {})
		Game.changed.emit()
	var waiting := 0
	for reg in FIGHTS:
		if step(reg) in ["ask", "call", "relief"]:
			waiting += 1
	for reg in FIGHTS:
		var f: Dictionary = FIGHTS[reg]
		var s := state(reg)
		if not Game.planets.has(String(f.world)):
			continue
		var ours: bool = Game.planets[f.world].owner == Game.REPUBLIC
		match step(reg):
			"":
				if into < int(f.after) or not (reg in OWN or introduced()):
					continue
				if ours:
					# You hold their world already: they're your neighbours there.
					s.step = "done"
					Game._log("The %s are on %s with your men, and they've come by to say hello." % [short(reg), world_name(reg)])
					_met(reg)
					continue
				if waiting >= OPEN or Game.turn < int(Game.sides.get("next_call", 0)):
					continue
				waiting += 1
				Game.sides.next_call = Game.turn + GAP
				SideStories._set_step(s, "ask", false)
				Game._log(String(f.wants), "%s_ask" % String(f.get("key", reg)), {})
			"relief":
				if ours:
					# You took the whole world: that got them out too.
					SideStories._set_step(s, "won", true)


## The story to play now ("" = none), like SideStories.take_due.
static func take_due() -> String:
	for reg in FIGHTS:
		var s := state(reg)
		var d := String(s.get("due", ""))
		if d != "":
			s.due = ""
			return String(FIGHTS[reg].get(d, ""))
	return ""


static func is_story(what: String) -> bool:
	return FIGHTS.values().any(func(f): return what in [f.call, f.won])


## If the man who picked up the call has fallen since, Chime was at the desk:
## he says those lines in the story {who: who instead}.
static func stand_in(what: String) -> Dictionary:
	for reg in FIGHTS:
		if what in [FIGHTS[reg].call, FIGHTS[reg].won] and Game.cast_dead(String(FIGHTS[reg].who)):
			return {String(FIGHTS[reg].who): "chime"}
	return {}


## A story has played: the step after it.
static func after_story(what: String) -> void:
	for reg in FIGHTS:
		var f: Dictionary = FIGHTS[reg]
		if what == String(f.call):
			state(reg).step = "relief"
			Game._log("%s Fly a ship with a detachment to %s and choose Relieve in its orders." % [f.card, world_name(reg)])
		elif what == String(f.won):
			state(reg).step = "done"
			_met(reg)


static func _met(reg: String) -> void:
	Game.flags[String(Regiments.STORY[reg])] = true
	if reg == "496":
		state(reg).next_intel = Game.turn + 2   # (SideStories._link_intel)
	Regiments.meet(reg)
	if reg == "91":
		Handbooks.take("arf")   # (Casper: ARF and BARC "will be learned from the headhunters")
	uro_joins()


## Everybody he knows, you know: Captain Uro is one of the men you can send
## now, and can lose. Aboard the first ship with room for him.
static func uro_joins() -> void:
	if Game.phase != "campaign" or Cast.tag("uro") != "CK" or Game.cast_dead("uro") or not Game.cast_trooper("uro").is_empty():
		return
	var t := URO.duplicate(true)
	t.perks = (Cast.ALONG_PERKS.uro as Array).duplicate()
	var ship := Prologue.berth([t], "Captain Uro")
	if ship.is_empty():
		return
	Game._log("Captain Uro has introduced you to everyone he knows. From now on he goes down with your men, aboard %s." % ship.name, "uro_ready", {"ship": ship.name})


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


## Why it can't go now ("" = it can).
static func problem(a: Dictionary) -> String:
	var reg := here(a)
	if reg != "" and party(a).is_empty():
		return "Nobody fit to fight aboard. The %s need a detachment on the ground." % short(reg)
	return ""


## The detachment that goes down: the fittest one aboard this ship (or its
## fleet at that world). {army, squad}, or {}.
static func party(a: Dictionary) -> Dictionary:
	var best := {}
	var best_n := 0
	for m in Game.fleet_members(a):
		if String(m.get("planet", "")) != String(a.get("planet", "")) or Game.in_transit(m):
			continue
		for sq in m.get("squads", []):
			var n := 0
			for t in sq.troopers:
				if not t.get("wounded", false):
					n += 1
			if n > best_n:
				best_n = n
				best = {"army": m, "squad": sq}
	return best


## What the RELIEVE card says for this ship.
static func card(a: Dictionary) -> String:
	var f: Dictionary = FIGHTS[here(a)]
	var p := party(a)
	var who := String(p.squad.name) if not p.is_empty() else "A detachment"
	return ("%s A gunship slips past their fleet: %s lands beside them. No space battle. %s" % [f.card, who, Cast.along_line(String(f.along))]).strip_edges()


## Their men, as battle units.
static func men(reg: String) -> Array:
	var out := []
	for id in FIGHTS[reg].men:
		out.append(_man(reg, id, -3000 - out.size()))
	return out


static func _man(reg: String, id: String, uid: int) -> Dictionary:
	var ci := Cast.info(id)
	var body: Dictionary = (ci.get("body", {}) as Dictionary).duplicate()
	body.armour = String(ci.kit)
	return {"name": Cast.surname(id), "rank": String(ci.rank), "role": "", "cls": String(ci.get("cls", "infantry")),
		"body": body, "uid": uid, "ally": true, "unit": short(reg), "id": id}


## The man of theirs in the droids' cell (battle.gd _captive_trooper).
static func prisoner(reg: String) -> Dictionary:
	var t := _man(reg, String(FIGHTS[reg].prisoner), -3050)
	t.captive = true
	return t


## The droids round them.
static func droids(reg: String) -> Array:
	var out := []
	for s in FIGHTS[reg].droids:
		var kind := String(s[0])
		for k in int(s[1]):
			var n := out.size()
			var t := {"name": String(NAMES[kind]) % ((10 + n) if kind in ["B2", "BX"] else (100 + n * 13)), "rank": String(RANKS.get(kind, "private")),
				"role": "", "droid": true, "uid": -3100 - n}
			if MODELS.has(kind):
				t.model = MODELS[kind]
			out.append(t)
	if FIGHTS[reg].has("boss"):
		out.append({"name": String(FIGHTS[reg].boss), "rank": "lieutenant", "role": "", "droid": true, "model": "tactical", "boss": true, "uid": -3199})
	return out


## The fight is over (main.gd).
static func over(reg: String, won: bool) -> void:
	if step(reg) != "relief":
		return
	var s := state(reg)
	if won:
		SideStories._set_step(s, "won", true)
	else:
		s.tries = int(s.get("tries", 0)) + 1
		Game._log("The relief force pulled back to the ship. %s Try again when you're ready." % FIGHTS[reg].holding)
	Game.changed.emit()


# ================================================================ the hub

## Lines for the hub checklist. "act": who to talk to, or the world to show.
static func objectives() -> Array:
	var out := []
	if String(Game.sides.get("intro", "")) == "ask":
		out.append({"text": "%s wants a word" % (Cast.short_of("uro") if Cast.known("uro") else "One of the crew"), "done": false, "act": "talk_uro"})
	for reg in FIGHTS:
		match step(reg):
			"ask":
				var who := asker(reg)
				out.append({"text": "%s wants a word" % (Cast.short_of(who) if Cast.known(who) else "One of the crew"), "done": false, "act": "talk_" + who})
			"relief":
				out.append({"text": String(FIGHTS[reg].goal), "done": false, "act": "world_" + String(FIGHTS[reg].world)})
	return out


## The regiment this man has come to you about ("" = none, "intro" = Captain
## Uro, about all of them).
static func asking(id: String) -> String:
	if id == "uro" and String(Game.sides.get("intro", "")) == "ask":
		return "intro"
	for reg in FIGHTS:
		if step(reg) == "ask" and asker(reg) == id:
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
	var t: Dictionary = ASKS.get(reg, {}) if id == String(FIGHTS[reg].who) else {}
	if t.is_empty():
		t = {"title": "A call from the %s" % short(reg), "say": ["Sir. We've picked up a call for help. The %s, on %s." % [short(reg), world_name(reg)], "You'll want to hear it."],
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
		"They know me. I've stood in the mud with most of them. The 38th. The 91st. The 100th. The 50th.",
		"Let me put a word in for you. When one of them is in trouble, he'll call us."],
	"done": ["I'll send word round today, sir.",
		"Stand beside a regiment once and they don't forget it. You'll have their armour in your lockers before they've washed it."],
	"wait": ["Yes, sir. They'll keep. They're stubborn."]}

## What each of them says when he comes to you about it.
const ASKS := {
	"496": {"title": "Soi's brothers", "say": ["Sir. Sorry. I've had the old 212th frequency on all morning, and I've just heard my brothers on it.",
			"The lads who went to the 496th. They're on Mygeeto, and they're in trouble. Pinned down on a ridge, sir.",
			"Can I play you what they sent?"],
		"wait": ["Yes, sir. They've held this long. They'll hold a bit longer."]},
	"38": {"title": "The 38th's tank", "say": ["Sir. I've had a tank crew on the open band for an hour. 38th Armoured. They've been arguing about an engine.",
			"They're losing the argument. And there are droids coming.",
			"You should hear it, sir."],
		"wait": ["Right, sir. They're not going anywhere. That's sort of the problem."]},
	"91": {"title": "Riders on Saleucami", "say": ["Commander. I've had riders on the net all morning. You can hear the engines behind them. Lovely.",
			"The 91st, on Saleucami. They've found something they can't outrun.",
			"You should hear this."],
		"wait": ["Of course, Commander. They ride fast. They can wait fast."]},
	"100": {"title": "The 100th's man", "say": ["The 100th called in. Zero Company. They're on Umbara.",
			"The droids have one of theirs.",
			"Listen to it, sir."],
		"wait": ["Don't take long."]},
	"50": {"title": "A clear signal", "say": ["Sir! Got a minute? I've a sergeant of the 50th on the net, all the way from Utapau. Clear as anything.",
			"He'd like some company down there. He's being very polite about it.",
			"Shall I play it?"],
		"wait": ["I'll keep the line warm, sir."]},
}


## "side_<reg>" from a talk: play what they sent.
static func act(reg: String) -> void:
	if reg == "intro":
		Game.sides.intro = "done"
		Game._log("Captain Uro has put in a word for you with the 38th, the 91st, the 100th and the 50th.")
		Game.queue_save()
		Game.changed.emit()
		return
	if step(reg) == "ask":
		SideStories._set_step(state(reg), "call", true)
