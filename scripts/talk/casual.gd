class_name Casual
extends RefCounted
## "Casual chat", an answer in everybody's talk: he tells you something at random.
## The crew's are in CasualLines, those of your other men in MenLines and
## MiasmaLines.
##
## What you've heard is kept (Game.story.casual.heard): a chat doesn't come round
## again until he has told you every one he has that day, and then the newest
## third of them wait a little longer. The men without a name in the story count
## as one, so no two of them tell you the same thing.
##
## The first chat with one of the crew brings him a little closer (+1), then not
## again for REST turns.

const ASK := "Casual chat"
const REST := 3
const TAG := "+1"
## Aboard the Bastion there is no ship of yours to talk about yet.
const LATER := "(?i)\\b(mixoo|lift|cockpit|hangar|bunks?|stores|washroom|war room|holotable|gunships?|medbay|reactor|stew)\\b"
## How often something that has just happened goes before the rest.
const NEWS := 0.4

static var _later := RegEx.create_from_string(LATER)


## The answer that asks for one.
static func option() -> Array:
	return [ASK, "!casual>casual", 0]


static func _state() -> Dictionary:
	return Game.story.get_or_add("casual", {})


## Would a chat with him count today?
static func pays(id: String) -> bool:
	return id != "" and not Aboard.is_man(id) and Game.turn - int(_state().get("at", {}).get(id, -REST)) >= REST


static func paid(id: String) -> void:
	(_state().get_or_add("at", {}) as Dictionary)[id] = Game.turn


## Everything one of the crew could tell you now: [chats that wait for something
## in the story, the others].
static func pool(id: String) -> Array:
	var lost := Game.mourning()
	if lost != "" and lost != id:
		return [[], CasualLines.HIS_OWN.get(id, CasualLines.MISSING_HIM)]
	var all: Array = CasualLines.MEN.get(id, [])
	return [_open(all.filter(func(l): return l is Dictionary)), _open(all.filter(func(l): return not l is Dictionary))]


static func _open(lines: Array) -> Array:
	var aboard := SoFar.has("lost")
	return SoFar.open(lines).filter(func(say): return CrewTalk._names_known({"say": say}) and (aboard or not say.any(func(w): return _later.search(String(w)) != null)))


## The next one: news now and then, else any you haven't heard. whose: the man,
## or "men" for everybody without a name in the story.
static func pick(whose: String, news: Array, rest: Array) -> Array:
	var all := news + rest
	if all.is_empty():
		return ["..."]
	var heard: Array = (_state().get_or_add("heard", {}) as Dictionary).get_or_add(whose, [])
	var fresh := all.filter(func(l): return not heard.has(key(l)))
	if fresh.is_empty():
		# He's been through the lot: all but the newest third may come again.
		var keys := all.map(key)
		var his := heard.filter(func(k): return keys.has(k))
		for k in his.slice(0, maxi(1, ceili(his.size() * 2.0 / 3.0))):
			heard.erase(k)
		fresh = all.filter(func(l): return not heard.has(key(l)))
	var first := fresh.filter(func(l): return news.has(l))
	var it: Array = (first if not first.is_empty() and randf() < NEWS else fresh).pick_random()
	heard.append(key(it))
	return it


static func key(say: Array) -> int:
	return hash(say[0])


## One of the crew tells you something. there: which of these chats can be had in
## this room (somebody else may have a part in them).
static func say(id: String, there: Callable) -> Array:
	var p := pool(id)
	var it := pick(id, p[0].filter(there), p[1].filter(there))
	var lost := Game.mourning()
	return it if lost == "" else it.map(func(w): return String(w).replace("{name}", Cast.surname(lost)))


## One of your other men does.
static func say_man(id: String) -> Array:
	return MenLines.filled(id, pick("men", [], MenLines.could_say(id)))


# ================================================================ what an answer is worth

## Does this answer count? In a story each question counts once, however often
## you leave it in the middle and come back. In any other talk an answer counts
## once a turn.
static func counts(id: String, talk: Dictionary, node: String, words: String) -> bool:
	var story := String(talk.get("id", "chat"))
	var said: Dictionary = Game.story.get_or_add("answered", {})
	if story == "chat":
		if int(said.get("turn", -1)) != Game.turn:
			said.turn = Game.turn
			said.chat = []
		var what := id + "|" + words
		if said.chat.has(what):
			return false
		said.chat.append(what)
		return true
	var nodes: Array = said.get_or_add("story", {}).get_or_add(story, [])
	if nodes.has(node):
		return false
	nodes.append(node)
	return true


## The story has been told to its end.
static func finished(talk_id: String) -> void:
	Game.story.get("answered", {}).get("story", {}).erase(talk_id)
