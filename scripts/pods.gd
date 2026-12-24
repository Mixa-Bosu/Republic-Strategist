class_name Pods
extends RefCounted
## The night the Bastion was lost, and the seven who weren't aboard the
## Mixoo-1 (Dec 24). Casper: "less clones would be better so you dont just
## think ah well ive got a bunch of clones ... when the venator blew up they
## went to a different escape pod and we learn later that theyre alive, so we
## can go rescue their detachment", and "Soi, Bell, Halves, Dumpling are the
## only survivors with you ... For the escape pods we can make Uro, Marker,
## Plasma and Finch in one and the other Looker, Crowe, the rest And Starrs can
## be on his own so we can find each of the regiments separately".
##
## Three pods, each found by another regiment (Beside):
##   uro     the 50th Saberjowl Regiment, on Utapau
##   looker  the 91st Headhunters Company, on Saleucami
##   starrs  the 83rd, in the middle of the game. Their chapter isn't written
##           yet, so for now he can only be missing
## A pod is "aboard" (the Bastion is still there), "lost" or "home".
##
## The rest of it is how the crew grows again before the next chapter. "Then
## before then you are forced to recruit 2 guys from Kamino": state().kam
##   ""      the opening, on Anaxes
##   ask     Vale has done the duty roster (talk to Vale: "!pod_roster")
##   roster  story/pods/roster.txt. Chime starts on the long-range array
##   array   it's being built (Kamino.ARRAY_HOURS)
##   call    story/pods/kamino.txt: two men are standing there already
##   fetch   any ship to Kamino. The first two are free
##   white   story/pods/plain_white.txt: they come aboard
##   done    (tracker campaigns start here: they don't order from Kamino)
## and one story besides, story/pods/night.txt, the first night on Anaxes.
##
## Campaigns from before this keep their crew: Game.pods is empty there, and
## nobody is ever missing (used()).

const PODS := {
	"uro": {"men": ["uro", "sully", "plasma", "finch"], "reg": "50", "squad": "Captain Uro's squad"},
	"looker": {"men": ["looker", "crowe"], "reg": "91", "squad": "Lieutenant Looker's team"},
	"starrs": {"men": ["starrs"], "reg": "", "squad": "Corporal Starrs"},
}
const MARKER := {"id": "sully", "num": "CT-6604", "rank": "private", "role": ""}
## The four who got out with you. The next chapter is theirs, so nothing kills
## them before it (Cast.tag; Casper, Dec 22: whoever has a mission leading to
## something is a [C] until that part is done).
const WITH_YOU := ["tessek", "torque", "halves", "dumpling"]
const STORIES := {"night": "res://story/pods/night.txt", "roster": "res://story/pods/roster.txt", "call": "res://story/pods/kamino.txt",
	"white": "res://story/pods/plain_white.txt"}
const FIRST_LADS := 2


static func state() -> Dictionary:
	return Game.pods


## Is this a campaign where the pods went? (Not one from before v0.164.)
static func used() -> bool:
	return not Game.pods.is_empty()


## A new campaign: everybody is still aboard the Bastion.
static func setup() -> void:
	Game.pods = {"uro": "aboard", "looker": "aboard", "starrs": "aboard", "kam": "", "due": ""}
	Game.flags.pods = "yes"     # (the stories read it: [jump_if pods yes ...])


static func pod_of(id: String) -> String:
	for p in PODS:
		if id in PODS[p].men:
			return p
	return ""


static func is_lost(pod: String) -> bool:
	return String(Game.pods.get(pod, "")) == "lost"


static func is_home(pod: String) -> bool:
	return not used() or String(Game.pods.get(pod, "")) == "home"


## Nobody knows where he is.
static func missing(id: String) -> bool:
	if Game.pods.is_empty():
		return false
	var p := pod_of(id)
	return p != "" and is_lost(p)


static func all_missing() -> Array:
	var out := []
	for p in PODS:
		if is_lost(p):
			out.append_array(PODS[p].men)
	return out


## Does this line speak of a man who is missing? (Lines from when they were all
## aboard: nobody asks where Finch has put his socks.)
static func names_missing(line: String) -> bool:
	for p in PODS if used() else {}:
		if is_lost(p):
			for id in PODS[p].men:
				if _named(line, id):
					return true
	return false


static var _word := {}


static func _named(line: String, id: String) -> bool:
	if not _word.has(id):
		var re := RegEx.new()
		re.compile("(?<![A-Za-z])%s(?![a-z])" % Cast.surname(id))
		_word[id] = re
	return line.contains(Cast.surname(id)) and (_word[id] as RegEx).search(line) != null


## The Bastion is gone, and seven men with it.
static func lose() -> void:
	if not used():
		return
	for p in PODS:
		if String(Game.pods.get(p, "")) == "aboard":
			Game.pods[p] = "lost"
	# (You shouted their names through a door: nobody is "Trooper" after that.)
	Cast.meet(["uro", "sully", "plasma", "finch", "looker", "crowe", "starrs", "tessek", "pike", "torque", "halves", "dumpling", "rook", "hunker"])


## They're back: on your roster again, and in the hub.
static func bring_home(pod: String) -> void:
	if not used() or not is_lost(pod):
		return
	Game.pods[pod] = "home"
	Game.flags[pod + "_back"] = "yes"
	var men := []
	for id in PODS[pod].men:
		if not Game.cast_dead(id) and Game.cast_trooper(id).is_empty():
			men.append(man(id))
	var ship := Prologue.berth(men, String(PODS[pod].squad)) if not men.is_empty() else {}
	if not ship.is_empty():
		var names := men.map(func(t): return String(t.name))
		Game._log("Back aboard %s: %s" % [ship.name, ", ".join(men.map(func(t): return Cast.short_of(String(t.cast))))], "found", {"ship": ship.name, "men": Bodygroups.list_words(names)})
	if pod == "uro":
		# Starrs's book of beeps was in Finch's pocket: for the sixty credits.
		Handbooks.take("signaller", "finch")
	Game.queue_save()
	Game.changed.emit()


## One of them as he stands on the roster.
static func man(id: String) -> Dictionary:
	if id == "uro":
		var u := Beside.URO.duplicate(true)
		u.perks = (Cast.ALONG_PERKS.uro as Array).duplicate()
		return u
	for c in Cast.LOOKERS_TEAM + [MARKER]:
		if c.id == id:
			var t := {"name": Cast.surname(id), "num": c.num, "rank": c.rank, "role": c.role, "cast": id}
			if c.has("cls"):
				t.cls = c.cls
			return t
	return {}


## The men of a pod as they stand on the field where they were found (army -3:
## not yet off any ship of yours).
static func guests(pod: String) -> Array:
	var out := []
	for id in PODS[pod].men:
		if is_lost(pod) and not Game.cast_dead(id):
			var t := man(id)
			t.uid = -3300 - out.size()
			t.ally = true
			t.unit = Cast.COMPANY
			t.pod = true
			out.append(t)
	return out


# ================================================================ who has a part

## Is his chapter still to come? (Cast.has_part)
static func needs(id: String) -> bool:
	return used() and id in WITH_YOU and not bool(Game.flags.get("lift_done", false))


## Bacta patches: Cider packs one for everybody he can't come along with, for
## as long as you've no medic of your own to send.
static func packs() -> bool:
	return used() and Game.armies.all(func(a): return a.faction != Game.REPUBLIC \
		or a.get("squads", []).all(func(s): return s.troopers.all(func(t): return t.get("droid", false) or Classes.of(t) != "medic")))


# ================================================================ the scenes

static func kam() -> String:
	return String(Game.pods.get("kam", ""))


## Two men from Kamino have come aboard (or this campaign never asks for them).
static func manned() -> bool:
	return not used() or kam() == "done"


## The war has begun (Prologue.begin_war).
static func start() -> void:
	if used() and kam() == "":
		Game.pods.kam = "ask" if Kamino.used() else "done"


static func _go(step: String) -> void:
	Game.pods.kam = step
	Game.queue_save()
	Game.changed.emit()


## The scene main.gd should play now ("" = none). One the game was closed in
## the middle of plays again.
static func take_due() -> String:
	if not used():
		return ""
	if night_due():
		return "night"
	return kam() if STORIES.has(kam()) else ""


## The first night on Anaxes, once the outpost is yours.
static func night_due() -> bool:
	return used() and not bool(Game.pods.get("night", false)) and Prologue.step() == "foothold"


static func story_path(what: String) -> String:
	return String(STORIES.get(what, ""))


static func after_story(what: String) -> void:
	match what:
		"night":
			Game.pods.night = true
		"roster":
			_go("array")
			Kamino.start_array()
		"call":
			_go("fetch")
			Kamino.state().waiting = Kamino.waiting() + FIRST_LADS
			Game._log("Ready on Kamino: %d clones, no charge. Send any ship." % FIRST_LADS)
		"white":
			_go("done")
	Game.queue_save()
	Game.changed.emit()


## The array is up (Kamino.tick).
static func array_up() -> void:
	if kam() == "array":
		_go("call")


## A ship of yours took men aboard at Kamino. True once the first two are here:
## they get a scene, so nobody has to call you about it. (A full ship may bring
## them one at a time.)
static func picked_up(men: Array) -> bool:
	if not used() or kam() != "fetch":
		return false
	var had := int(Game.pods.get("lads", 0))
	for t in men:
		if had < FIRST_LADS:
			had += 1
			t.lad = had
	Game.pods.lads = had
	if had < FIRST_LADS:
		return false
	_go("white")
	return true


## One of the first two ("lad1", "lad2"), for the scene in which they come
## aboard. {} = he's gone.
static func lad(who: String) -> Dictionary:
	var n := int(who.trim_prefix("lad"))
	for a in Game.armies:
		if a.faction == Game.REPUBLIC:
			for sq in a.squads:
				for t in sq.troopers:
					if int(t.get("lad", 0)) == n:
						return t
	return {"name": "Trooper", "rank": "private", "role": "", "cls": "infantry", "reg": "unassigned", "unassigned": true}


## What the homecomings read before they start: who of Halves and Dumpling is
## left to answer for a bunk, and whether there are names in ink in the book.
static func set_flags() -> void:
	var left := ["halves", "dumpling"].filter(func(id): return not Game.cast_dead(id))
	Game.flags.pod_bunks = "both" if left.size() == 2 else ("none" if left.is_empty() else String(left[0]))
	Game.flags.pod_ink = "yes" if Veteran.over() else "no"


## Who says whose lines, for a man who has fallen since.
static func stand_in() -> Dictionary:
	var out := {}
	for e in [["soi", "tessek", ["bell", "chime"]], ["bell", "torque", ["soi", "chime"]], ["halves", "halves", ["dumpling", "chime"]],
			["dumpling", "dumpling", ["halves", "cider"]], ["uro", "uro", ["rook"]], ["finch", "finch", ["cider"]], ["marker", "sully", ["cider"]]]:
		if Game.cast_dead(String(e[1])):
			for w in e[2]:
				if not Game.cast_dead(String(VnBust.ALIAS.get(w, w))):
					out[String(e[1])] = w
					break
	return out


# ================================================================ the hub

static func objectives() -> Array:
	match kam() if used() else "":
		"ask":
			return [{"text": "Talk to %s (duty roster)" % Cast.short_of("vale"), "done": false, "act": "talk_vale"}]
		"array":
			var left := Prologue.turns_until(float(Kamino.state().ready_at))
			return [{"text": "Long-range array: ready in %s" % left, "done": false, "act": "next_turn", "wait": left}]
		"fetch":
			return [{"text": "Pick up %d clones: Kamino (any ship)" % Kamino.waiting(), "done": false, "act": "world_" + Kamino.WORLD}]
	return []


static func urgent(id: String) -> bool:
	return used() and id == "vale" and kam() == "ask"


static func talk(_id: String) -> Dictionary:
	return {"id": "chat", "title": "The duty roster", "nodes": {
		"start": {"say": ["Sir. I have the duty roster on the holotable. It is mostly gaps.",
				"I would like you to see it before I try it a twelfth way."],
			"opts": [["\"Show me, Vale.\"", "!pod_roster>", 1], ["\"In a minute.\"", "wait", 0]]},
		"wait": {"say": ["Yes, sir. The gaps will still be there."],
			"opts": [["\"I'm sure they will.\"", "", 0]]}}}


static func act(what: String) -> void:
	if what == "pod_roster" and kam() == "ask":
		_go("roster")


# ================================================================ a loaded game

static func sync() -> void:
	if not used():
		# A campaign from before v0.164 that is still aboard the Bastion hasn't
		# seen her lost yet: the new crew, then.
		if Game.phase == "tutorial" and Prologue.step() in ["rescue", "setup", "sabotage"]:
			setup()
			var m := Game.mixoo_ship()
			if not m.is_empty():
				m.squads = Game.make_rescue_team().squads
				for sq in m.squads:
					Game._tag(sq)
		return
	if not Prologue.step() in ["rescue", "setup", "sabotage"]:
		lose()
	if not Prologue.active():
		start()
	if kam() == "array" and Kamino.online():
		array_up()
