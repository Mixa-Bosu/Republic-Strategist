class_name CrewFile
extends RefCounted
## What the crew records show. Everything somebody has to tell, teach or ask of
## you, from wherever it lives (Talks.plot, Handbooks, Beside, SideStories,
## ChipStory, Memories, Kamino), as one list of entries, and the main story the
## same way:
##   kind    "Chapter 2", "Mission", "Handbook"...
##   title   what it's called ("???" while it's locked)
##   state   done
##           now     waiting for you: a new chapter, a call for help (amber)
##           open    there whenever you like: his handbook, a man you haven't met
##           wait    next, but something has to happen first
##           locked  after that
##   tip     what gets it going (now, open and wait)
##   act     what the button does ("" = no button): CrewRecords.act_requested
##   need, have   the friendship it takes and what he has, while that's missing
##   left    the turns still to go, if they can be counted
##   reg     the regiment whose call for help it is (Beside.FIGHTS)
## A new kind of story: a block in list(), and he shows up by himself.

const ORDER := ["minks", "uro", "rook", "hunker", "tessek", "pike", "vale", "chime", "sully", "torque", "looker", "starrs"]

## The main story, chapter by chapter: its picture and the steps it covers
## (Prologue's, then ChipStory's). pics: steps with a picture of their own.
const MAIN := [
	{"title": "Aboard the Bastion", "pic": "bastion_corridor.jpg", "steps": ["rescue", "setup", "sabotage"]},
	{"title": "Boots on Anaxes", "pic": "anaxes_outpost.jpg",
		"steps": ["outpost", "foothold", "runner", "skies", "space", "board", "noticed", "dig_in", "defend", "free"],
		"pics": {"skies": "anaxes_orbit.jpg", "space": "anaxes_orbit.jpg", "board": "anaxes_orbit.jpg",
			"noticed": "anaxes_canyon.jpg", "dig_in": "anaxes_canyon.jpg", "defend": "anaxes_canyon.jpg", "free": "anaxes_canyon.jpg"}},
	{"title": "The full scan", "pic": "mixoo_medbay.jpg", "steps": ["scan", "scanning", "scan_result", "patrols_ask", "patrols"]},
	{"title": "The logo", "pic": "mixoo_command.jpg", "steps": ["hunt", "lead_scene"]},
	{"title": "Three chairs", "pic": "vet_chairs.jpg", "steps": ["lead", "hunker", "hangar", "pilot", "ready", "minks", "flour"]},
	{"title": "1140 Prism Court", "pic": "vet_window.jpg", "steps": ["run"]},
	{"title": "The docket", "pic": "vet_docket.jpg", "steps": ["docket", "stamp"]},
	{"title": "Cold Store Nine", "pic": "cold_camp.jpg", "steps": ["general", "cold", "cold_home"]},
	{"title": "One item, awake", "pic": "cold_signed.jpg", "steps": ["cold_brig", "cold_done"]},
]

## What a chapter's "after" waits for (SoFar), in words.
const AFTER := {"lost": "the Bastion", "outpost": "the outpost on Anaxes", "shuttle": "the supply shuttle", "space": "the first space battle",
	"free": "the defence of Anaxes", "venator": "the first Venator", "array": "the long-range array",
	"fire": "number four gun", "mended": "the Emberwake's shield repairs"}


# ================================================================ who

## Everybody with a story.
static func people() -> Array:
	return ORDER.filter(func(id): return not list(id).is_empty())


## {done, all} over everything he has.
static func count(id: String) -> Dictionary:
	return _count(list(id))


static func _count(entries: Array) -> Dictionary:
	return {"done": entries.filter(func(e): return e.state == "done").size(), "all": entries.size()}


## Where he stands, in a word or two for his card: [words, state], state being
## "now", "new" (you haven't met), "wait", "done" or "dead". ("wait" as well
## for a man who is missing: Pods.)
static func status(id: String) -> Array:
	if Game.cast_dead(id):
		return ["Killed in action", "dead"]
	if Pods.missing(id):
		return ["Missing", "wait"]
	if not Cast.known(id):
		return ["Not met", "new"]
	if Aboard.off(id):
		return [Aboard.where(id), "wait"]      # (on a world's defence, or aboard another ship)
	if Game.has_new_talk(id):
		return [HubAlerts.topic(id), "now"]
	var entries := list(id)
	for e in entries:
		if e.state == "now":
			return [{"Handbook": "Handbook to hand in", "Mission": "Mission open"}.get(e.kind, "Ready"), "now"]
	if entries.all(func(e): return e.state == "done"):
		return ["Complete", "done"]
	for e in entries:
		if e.state == "open":
			return ["Has a handbook", "wait"]
		if e.state == "wait":
			return [String(e.get("short", "Waiting")), "wait"]
	return ["Waiting", "wait"]


## The whole crew and the main story together, 0 to 1.
static func total() -> float:
	var done: int = main_step()
	var all := MAIN.size()
	for id in people():
		var c := count(id)
		done += int(c.done)
		all += int(c.all)
	return float(done) / maxf(1.0, all)


# ================================================================ the main story

## The step the main story is at, whoever's it is.
static func _main_at() -> String:
	var at := Prologue.step() if Prologue.active() else ChipStory.step()
	if at == "lead" and Veteran.step() != "":
		at = Veteran.step()
		if at == "general" and Cold.over():
			at = "cold_" + Cold.step()
	return at


## Which chapter of MAIN you're in.
static func main_step() -> int:
	var i := _with(_main_at())
	if i >= 0:
		return i
	return _with("scan") if Game.phase == "campaign" else 0


static func _with(at: String) -> int:
	for i in MAIN.size():
		if at in MAIN[i].steps:
			return i
	return -1


## The number of the chapter that has this step in it.
static func chapter_with(at: String) -> int:
	return _with(at) + 1


static func main_pic() -> String:
	var ch: Dictionary = MAIN[main_step()]
	return String(ch.get("pics", {}).get(_main_at(), ch.pic))


## The main story's chapters as entries; the one you're in has the hub's own
## checklist under it ("goals": Prologue.objectives' rows).
static func main_list() -> Array:
	var out := []
	var at := main_step()
	for i in MAIN.size():
		var e := {"kind": "Chapter %d" % (i + 1), "title": MAIN[i].title, "state": "done" if i < at else ("now" if i == at else "locked"), "tip": "", "act": ""}
		if i > at:
			e.title = "???"
		elif i == at:
			e.goals = Prologue.objectives() if Prologue.active() else ChipStory.objectives()
			if e.goals.is_empty():
				e.tip = "Next scene: starts by itself"
		out.append(e)
	return out


# ================================================================ one man's

static func list(id: String) -> Array:
	var out := _all(id)
	if not Cast.known(id):       # (a stranger: how much there is, not what)
		for e in out:
			if e.state != "done":
				e.merge({"title": "???", "state": "locked", "tip": "", "act": ""}, true)
	elif Pods.missing(id):       # (his story waits until he's found; a book of his can be with you)
		var first := true
		for e in out:
			if e.state == "done" or e.kind == "Handbook" and (e.state == "now" or e.get("short", "") == "Being read"):
				continue
			e.merge({"title": "???", "state": "wait" if first else "locked", "tip": GONE if first else "", "act": "", "short": "Missing"}, true)
			first = false
	return out


const GONE := "Missing since the Bastion"
const OWN_STORY := "Opens after: his personal story"
const NEXT := "Opens next turn"

static func _all(id: String) -> Array:
	var out := _pod(id) + _chapters(id)
	match id:
		"pike":
			out += _cider()
		"hunker":
			out.append(_ember())
		"chime":
			if Kamino.used():
				out.append(_array())
		"uro" when not Pods.used():
			out += _uro()
	out += _missions(id)
	if id == "rook":
		out.append(_ridge())
	out += _book(id)
	return out


## The one thing to say about him that isn't in his list: you haven't met,
## or he has something new to talk about. {} = nothing.
static func headline(id: String) -> Dictionary:
	if Cast.gone(id):
		return {}
	if not Cast.known(id):
		return {"kind": "First talk", "title": "Say hello", "state": "open", "tip": "Not met yet", "act": "talk_" + id}
	if Game.has_new_talk(id) and list(id).all(func(e): return e.state != "now" or e.kind == "Handbook"):
		return {"kind": "Talk", "title": HubAlerts.topic(id), "state": "now", "tip": "Ready to talk", "act": "talk_" + id}
	return {}


static func _entry(kind: String, title: String, state: String, tip := "", act := "", short := "") -> Dictionary:
	var opened := state in ["now", "open"]
	var e := {"kind": kind, "title": title if opened or state == "done" else "???", "state": state, "tip": tip if state != "done" else "", "act": act if opened else ""}
	if short != "":
		e.short = short
	return e


## His own story (Talks.plot), chapter by chapter.
static func _chapters(id: String) -> Array:
	var out := []
	var ready: Dictionary = Game.next_plot(id)
	var next := true
	var n := 0
	for c in Talks.plot(id):
		if c.id == "hunker_mended" and Emberwake.lost() and not Game.story.get("done", {}).has(c.id):
			continue      # (the ship he'd show you is gone)
		n += 1
		var kind := "Chapter %d" % n
		if Game.story.get("done", {}).has(c.id):
			out.append(_entry(kind, c.title, "done"))
		elif String(ready.get("id", "")) == String(c.id):
			out.append(_entry(kind, c.title, "now", "Ready to talk", "talk_" + id))
			next = false
		elif next:
			out.append(_chapter_waits(id, c, _entry(kind, c.title, "wait")))
			next = false
		else:
			out.append(_entry(kind, c.title, "locked"))
	return out


## Why a chapter isn't open yet, written into its entry.
static func _chapter_waits(id: String, c: Dictionary, e: Dictionary) -> Dictionary:
	if Aboard.off(id):
		return _says(e, Aboard.where(id), Aboard.where(id))
	var after := String(c.get("after", ""))
	if not SoFar.has(after):
		for what in after.split(" ", false):
			if not SoFar.has(what):
				after = what       # (the first of them that hasn't happened)
				break
		return _says(e, "Opens after: %s" % AFTER.get(after, "the main story"), "After %s" % AFTER.get(after, "the main story"))
	var left := Game.plot_turn(id, c) - Game.turn
	if left > 0:
		e.left = left
	if not Cast.close_enough(id, int(c.rel)):
		return _friend_first(e, id, int(c.rel))
	if left <= 0 and Game.cast_wounded(id):
		return _says(e, "Waits for: %s, wounded" % Cast.surname(id), "Wounded")
	return _says(e, "Opens in %s" % _turns(maxi(1, left)), "In %s" % _turns(maxi(1, left)))


static func _says(e: Dictionary, tip: String, short: String) -> Dictionary:
	e.tip = tip
	e.short = short
	return e


## An entry that is over on this turn: the turns left go into its tip.
static func _counted(e: Dictionary, at: int) -> Dictionary:
	e.left = maxi(1, at - Game.turn)
	e.tip = String(e.tip) % _turns(int(e.left))
	return e


## The same entry for a man who doesn't know you well enough yet.
static func _friend_first(e: Dictionary, id: String, need: int) -> Dictionary:
	e.need = need
	e.have = Game.rel(id)
	return _says(e, _friend_waits(id, need), "Needs friendship")


## He doesn't know you well enough yet: how far off he is, and what helps.
## "" = he does (Cast.close_enough).
static func _friend_waits(id: String, need: int) -> String:
	if Cast.close_enough(id, need):
		return ""
	var left := questions(id)
	return "Friendship needed: %d. Now: %d\n%s" % [need, Game.rel(id), "New questions to ask: %d (+1 each)" % left if left > 0 else friendly()]


## What makes friendship grow, in a line.
static func friendly() -> String:
	return "Goes up with: kind answers, casual chat, won battles%s" % (", dinner and cards" if Works.open("mess") else "")


## How many of his questions you haven't asked yet (each is +1 the first time).
static func questions(id: String) -> int:
	var asked: Dictionary = Game.story.get("asked", {})
	var asks: Array = Talks.ASK.get(id, [])
	var n := 0
	for i in asks.size():
		if Talks.ask_open(asks[i]) and not asked.has("%s_%d" % [id, i]):
			n += 1
	return n


static func _turns(n: int) -> String:
	return "1 turn" if n == 1 else "%d turns" % n


## The handbook he wrote (Handbooks).
static func _book(id: String) -> Array:
	for b in Handbooks.BOOKS:
		if String(Handbooks.BOOKS[b].get("who", "")) != id:
			continue
		var kind := "Handbook"
		var title := "%s class" % Handbooks.names(b)
		if Handbooks.done(b):
			return [_entry(kind, title, "done")]
		if Handbooks.holding(b):
			return [_entry(kind, title, "now", "Hand in: research table", "research")]
		if Handbooks.studying() == b:
			return [_shown(_entry(kind, title, "wait", "At the research table: %s left" % Game.turns_text(Handbooks.study_left()), "", "Being read"), title)]
		if Game.phase != "campaign" or Prologue.step() in ["rescue", "setup", "sabotage"]:
			return [_shown(_entry(kind, title, "wait", "Opens after: the outpost on Anaxes", "", "After the outpost"), title)]
		if not Handbooks.ready(b):
			return [_shown(_entry(kind, title, "wait", "Needs: chapter 2", "", "Needs a chapter"), title)]
		return [_entry(kind, title, "open", "Ask about: %s" % Handbooks.BOOKS[b].topic, "talk_" + id)]
	return []


## The same entry with its name showing though it isn't open.
static func _shown(e: Dictionary, title: String) -> Dictionary:
	e.title = title
	return e


## The man who led an escape pod (Pods): bringing him home is his first entry.
static func _pod(id: String) -> Array:
	if not Pods.used() or not Pods.PODS.has(id):
		return []
	return [_entry("Mission", "Bring home %s" % {"uro": "Uro's team", "looker": "Looker and Crowe", "starrs": "Starrs"}[id], "done" if Pods.is_home(id) else "locked")]


## The calls for help he brings you (Beside.FIGHTS).
static func _missions(id: String) -> Array:
	var out := []
	for reg in Beside.FIGHTS:
		var f: Dictionary = Beside.row(reg)
		if String(f.who) != id:
			continue
		if reg == "496":
			out.append_array(_soi(String(f.title)))
			continue
		match Beside.step(reg):
			"done", "won":
				out.append(_entry("Mission", f.title, "done"))
			"ask":
				var who := Beside.asker(reg)
				out.append(_entry("Mission", f.title, "now", "Ready to talk" if who == id else "Talk to %s" % Cast.short_of(who), "talk_" + who))
			"call":
				out.append(_shown(_entry("Mission", f.title, "wait", "Call incoming", "", "Call incoming"), f.title))
			"relief":
				out.append(_entry("Mission", f.title, "now", "Fly a detachment to %s. Order: Relieve" % Beside.world_name(reg), Beside.way(reg)))
			_ when f.has("story") and Cold.ready and Cold.open() and not Cold.over():
				# (The main story is there: its own goal, and what it waits for.)
				var goal: Dictionary = Cold.objectives()[0]
				if String(goal.act) != "":
					out.append(_entry("Mission", f.title, "now", "Main story, chapter %d" % chapter_with("cold"), goal.act))
				else:
					out.append(_shown(_entry("Mission", f.title, "wait", Cold.problem(), "", "Mission later"), f.title))
			_ when f.has("story"):
				out.append(_entry("Mission", f.title, "locked", "Opens in the main story, chapter %d" % chapter_with("cold"), "", "Mission later"))
			_:
				var e := _entry("Mission", f.title, "wait")
				var why := _hunt_waits(int(f.after), e) if not f.has("pod") else _pod_waits(reg, e)
				if why == "" and not (reg in Beside.OWN or Beside.introduced()):
					why = "Needs: introductions from %s" % Cast.short_of("uro")
				if Cast.close_enough(id, int(f.get("rel", 0))):
					out.append(_says(e, why if why != "" else "Opens soon. One call at a time", "Mission later"))
				else:
					out.append(_friend_first(e, id, int(f.rel)))
		out[-1].reg = reg
	return out


## Corporal Soi's own story (Soi), and what comes after it.
static func _soi(title: String) -> Array:
	var e := Soi.entry()
	var out := []
	if e.state == "done":
		out.append(_entry("Mission", title, "done"))
		match String(Soi.state().get("discs", "")):
			"open":
				var hurt := Game.cast_wounded("tessek")
				var ship := not Soi.ship_there().is_empty()
				if hurt:
					out.append(_shown(_entry("Mission", "2 Platoon's discs", "wait", "Waits for: Soi, wounded", "", "Soi: wounded"), "2 Platoon's discs"))
				else:
					out.append(_entry("Mission", "2 Platoon's discs", "now", "Land on Umbara" if ship else "Reach Umbara", "soi_discs" if ship else "world_" + Soi.UMBARA))
			"won", "done":
				out.append(_entry("Mission", "2 Platoon's discs", "done"))
	elif e.state == "now":
		out.append(_entry("Mission", title, "now", e.line, e.act))
	else:
		var w := _entry("Mission", "", "wait")
		var why := _hunt_waits(Soi.AFTER, w)
		if why != "" and not w.has("left"):
			out.append(_says(w, why, "Mission later"))
		elif not Cast.close_enough("tessek", Cast.MISSION_REL):
			out.append(_friend_first(w, "tessek", Cast.MISSION_REL))
		elif Game.cast_wounded("tessek"):
			w.erase("left")
			out.append(_says(w, "Waits for: Soi, wounded", "Soi: wounded"))
		else:
			out.append(_says(w, why if why != "" else NEXT, "Mission later"))
	return out


## Lieutenant Rook's own story (Ridge).
static func _ridge() -> Dictionary:
	var e := Ridge.entry()
	if e.state == "wait" and Ridge.step() == "" and SideStories._open() and not Cast.close_enough("rook", Cast.STORY_REL):
		return _friend_first(_entry("Mission", "", "wait"), "rook", Cast.STORY_REL)
	var out := _entry("Mission", Ridge.TITLE, e.state, String(e.get("line", "")), String(e.get("act", "")), String(e.get("short", "")))
	if e.has("left"):
		_says(out, _opens(int(e.left), out), "In a few turns")
	elif e.state == "wait" and Ridge.step() == "" and not ChipStory.step() in ["hunt", "lead_scene", "lead"]:
		_says(out, _hunt_waits(0), "Mission later")
	# (once he has begun, its name stays there)
	return _shown(out, Ridge.TITLE) if Ridge.step() in ["ready", "run", "told", "done", "asks", "night"] else out


## The same for the men in the escape pods (Beside._time).
static func _pod_waits(reg: String, e := {}) -> String:
	if not Veteran.over():
		return "Opens in the main story, chapter %d" % chapter_with("docket")
	if reg != "50" and Beside.step("50") != "done":
		return "Opens after: another call"
	var left := int(Game.flags.get("lift_turn", Game.turn)) + Veteran.AFTER if reg == "50" else int(Beside.state("50").get("home_turn", Game.turn)) + Beside.POD_GAP
	if left > Game.turn:
		e.left = left - Game.turn
	return "Opens in %s" % _turns(left - Game.turn) if left > Game.turn else ""


## What the side stories wait for: the hunt for the logo, then this many turns
## of it, and whoever came to you last. "" = nothing any more.
static func _hunt_waits(after: int, e := {}) -> String:
	if not ChipStory.step() in ["hunt", "lead_scene", "lead"]:
		return "Opens in the main story, chapter %d" % chapter_with("hunt")
	return _opens(after - (Game.turn - int(Game.sides.get("hunt_turn", Game.turn))), e)


## "Opens in 5 turns", or "Earliest in" while somebody else's story has just
## begun: the next one to open makes the others wait again. "" = now.
static func _opens(left: int, e: Dictionary) -> String:
	var others := SideStories.queue()
	if maxi(left, others) <= 0:
		return ""
	e.left = maxi(left, others)
	return "%s in %s" % ["Opens" if left >= others else "Earliest", _turns(int(e.left))]


## Captain Uro: he introduces you to the other regiments, then you meet them.
static func _uro() -> Array:
	var intro := String(Game.sides.get("intro", ""))
	var out := []
	if intro == "done":
		out.append(_entry("Chapter 1", "The other regiments", "done"))
	elif intro == "ask":
		out.append(_entry("Chapter 1", "The other regiments", "now", "Ready to talk", "talk_uro"))
	else:
		var e := _entry("Chapter 1", "", "wait")
		var why := _hunt_waits(Beside.INTRO_AFTER, e)
		out.append(_says(e, why if why != "" else NEXT, "Later"))
	var met := Beside.FIGHTS.keys().filter(func(reg): return Beside.step(reg) in ["won", "done"]).size()
	var all := Beside.FIGHTS.size()
	if met >= all:
		out.append(_entry("Chapter 2", "Meet all %d regiments" % all, "done"))
	elif intro == "done":
		out.append(_shown(_entry("Chapter 2", "", "wait", "Regiments met: %d/%d. Answer their calls for help" % [met, all], "", "Met: %d/%d" % [met, all]), "Meet all %d regiments" % all))
	else:
		out.append(_entry("Chapter 2", "", "locked"))
	return out


## Sergeant Hunker's cursed Venator (Emberwake). Her name isn't said here before
## he has said it.
static func _ember() -> Dictionary:
	var title := "Recover the Emberwake"
	match Emberwake.step():
		"won", "done":
			return _entry("Mission", title, "done")
		"refit":
			if Emberwake.lost():
				return _entry("Mission", title, "done")
			return _counted(_shown(_entry("Mission", title, "wait", "Shield repairs: %s left", "", "Shield repairs"), title), int(Emberwake.state().get("refit_at", 0)))
		"news", "carida_call", "relay_won", "yards":
			return _shown(_entry("Mission", title, "wait", "Call incoming", "", "Call incoming"), title)
		"carida":
			return _entry("Mission", title, "now", "Ask on Carida. Needed: any ship", "world_" + Emberwake.CARIDA)
		"relay":
			return _entry("Mission", title, "now", "Shut down the droid relay on Chandrila. Needed: a detachment", "world_" + Emberwake.CHANDRILA if Emberwake.ship_there().is_empty() else "ember_relay")
		"kuat":
			return _entry("Mission", title, "now", "Find the ship at Kuat. Needed: warships, a boarding party", "world_" + Emberwake.KUAT if Emberwake.warships().is_empty() else "ember_yards")
		"fight":
			return _entry("Mission", title, "now", "Disable the ship over %s" % Emberwake.where(), "world_" + String(Emberwake.state().get("pid", Emberwake.KUAT)))
		"adrift":
			return _entry("Mission", title, "now", "Board the ship over %s. Capture the captain" % Emberwake.where(), "prizes")
	if not Emberwake.named():
		return _entry("Mission", "", "wait", OWN_STORY, "", "Mission later")
	var e := _entry("Mission", title, "wait")
	var into := Game.turn - int(Game.sides.get("hunt_turn", Game.turn))
	var left := Emberwake.left(into)
	var why := _hunt_waits(into + left, e)
	if Emberwake.needs() != "":
		e.erase("left")
		why = Emberwake.needs()
	return _says(e, why if why != "" else NEXT, "Mission later")


## Chime's long-range array (Kamino).
static func _array() -> Dictionary:
	var title := "Long-range array"
	match Kamino.array():
		"online":
			return _entry("Project", title, "done")
		"building":
			var left := float(Kamino.state().ready_at) - Game._now()
			var e := _shown(_entry("Project", title, "wait", "Being built: %s left" % Game.turns_text(left), "", "Being built"), title)
			e.left = maxi(1, ceili(left / Game.TICK_SECONDS))
			return e
		"offered":
			return _entry("Project", title, "now", "Ready to talk. Cost: %d credits, %d supplies" % [Kamino.ARRAY_CREDITS, Kamino.ARRAY_SUPPLIES], "talk_chime")
	if Pods.used():
		if Pods.kam() == "ask":
			return _entry("Project", title, "now", "Talk to %s (duty roster)" % Cast.short_of("vale"), "talk_vale")
		return _shown(_entry("Project", title, "wait", "Opens after: the defence of Anaxes", "", "After Anaxes"), title)
	return _shown(_entry("Project", title, "wait", "Hold %d worlds. Now: %d" % [Kamino.OFFER_WORLDS, Kamino._worlds_held()] if Game.phase == "campaign" and not Prologue.active() else "Opens after: the defence of Anaxes",
		"", "Hold %d worlds" % Kamino.OFFER_WORLDS), title)


## Cider and the chip: the scan, and what he shakes loose (Memories).
static func _cider() -> Array:
	var out := []
	var at := ChipStory.step()
	if at == "scan":
		out.append(_entry("The chip", "The full scan", "now", "Ready to talk. Scan time: %s, the Mixoo-1 stays put" % _turns(ChipStory.SCAN_TURNS), "talk_pike"))
	elif at in ["scanning", "scan_result"]:
		out.append(_counted(_shown(_entry("The chip", "The full scan", "wait", "Results in %s", "", "Scanning"), "The full scan"), int(ChipStory.state().get("scan_turn", 0))))
	elif Memories.scanned() or at == "lead":
		out.append(_entry("The chip", "The full scan", "done"))
	else:
		out.append(_entry("The chip", "The full scan", "wait", "Opens after: the defence of Anaxes", "", "After Anaxes"))
	if Memories.had("guard"):
		out.append(_entry("Memory", "Coruscant Guard", "done"))
	else:
		out.append(_entry("Memory", "", "locked"))
	if Memories.had("shields"):
		out.append(_entry("Memory", "The shield line", "done"))
	elif Memories.asking():
		out.append(_entry("Memory", "Chip test", "now", "Ready to talk" if Memories.doctor() == "pike" else "Talk to %s" % Cast.short_of(Memories.doctor()), "talk_" + Memories.doctor()))
	elif Memories.had("guard") and Game.chip.get("memories", {}).has("test_at"):
		out.append(_counted(_entry("Memory", "", "wait", "Opens in %s", "", "Memory later"), int(Game.chip.memories.test_at)))
	else:
		out.append(_entry("Memory", "", "locked"))
	return out
