class_name Memories
extends RefCounted
## What comes back to you (v0.96). Casper (Dec 22), on how Military Police is
## unlocked: "This one you unlock by remembering some of your own memories, as
## the story progresses you will have some experimenting done on you which will
## jog old memories, your time as a Coruscant Guard trooper beforehand will
## come back to you and this is how you unlock it", and riot control "same with
## the military police". Asked who does the experiments, he picked "Cider,
## testing the chip".
##
## Each one is a scene, and a class is open the moment it has played
## (Handbooks.OTHERS): you know the trade yourself, so you teach it yourself.
##   guard     right after Cider's full scan: the scanner stirred it up
##   shields   TEST_AFTER turns into the patrols Cider wants to try a small
##             current beside the chip (talk to Cider: "!chip_test")
## The words are ours, short, for Casper to write over: one file per memory.
## More of them: a line here, a story file, and its class in OTHERS.
##
## State: Game.chip.memories {had: {id: turn}, due: id, wait: turn}

const LIST := {
	"guard": {"story": "res://story/chip/memory_guard.txt", "opens": "mp"},
	"shields": {"story": "res://story/chip/memory_shields.txt", "opens": "riot"},
}
const TEST_AFTER := 6


static func _s() -> Dictionary:
	if not Game.chip.has("memories"):
		Game.chip.memories = {"had": {}, "due": ""}
	return Game.chip.memories


static func had(id: String) -> bool:
	return Game.chip.get("memories", {}).get("had", {}).has(id)


## Cider has scanned you: from here on things can come back.
static func scanned() -> bool:
	return ChipStory.step() in ["patrols_ask", "patrols", "hunt", "lead_scene", "lead"]


# ================================================================ timing

## The scan is over: the first one comes by itself.
static func after_scan() -> void:
	if not had("guard"):
		bring("guard")


## With the war's clock (ChipStory.tick): the patrols have been out for a while.
static func tick() -> void:
	if ChipStory.step() in ["hunt", "lead"] and had("guard") and not _s().has("test_at"):
		_s().test_at = Game.turn + TEST_AFTER


## Does Cider want to try something?
static func asking() -> bool:
	return scanned() and had("guard") and not had("shields") and _s().has("test_at") and Game.turn >= int(_s().test_at)


## The story main.gd should play now ("" = none). It stays due until it has
## been seen to the end.
static func due() -> String:
	return "memory_" + String(_s().due) if String(_s().get("due", "")) != "" else ""


static func story_path(what: String) -> String:
	return String(LIST.get(what.trim_prefix("memory_"), {}).get("story", ""))


static func after_story(what: String) -> void:
	var id := what.trim_prefix("memory_")
	_s().due = ""
	_s().had[id] = Game.turn
	var cls := String(LIST[id].opens)
	if not Handbooks.known(cls):
		Handbooks.open(cls)
	tick()


## Who does it: Cider, or (a campaign from before v0.96 that has lost him)
## Pte Plasma, or Commander Minks.
static func doctor() -> String:
	if not Game.cast_dead("pike"):
		return "pike"
	return "minks" if Game.cast_dead("plasma") else "plasma"


static func stand_in() -> Dictionary:
	return {} if doctor() == "pike" else {"pike": doctor(), "cider": doctor()}


## In the Armoury and on the Classes tab, while you haven't got it.
static func hint(id: String) -> String:
	if id == "shields" and asking():
		return "%s wants to try something on the chip. Talk to him." % Cast.short_of(doctor())
	return "You knew this once. It hasn't come back to you yet."


# ================================================================ the talk

static func objective() -> Dictionary:
	return {"text": "%s wants to try something on the chip" % Cast.short_of(doctor()), "done": false, "act": "talk_" + doctor()}


static func talk() -> Dictionary:
	return {"id": "chat", "title": "A small current", "nodes": {
		"start": {"say": ["Sir. That street on Coruscant. I think my scan shook it loose.",
				"I'd like to try it on purpose. A very small current, right beside the chip. You lie still and tell me what you see.",
				"It won't hurt. ...It might hurt a bit."],
			"opts": [["\"Do it.\"", "!chip_test>", 2], ["\"Not today.\"", "wait", 0]]},
		"wait": {"say": ["Whenever you're ready, sir. It's your head."],
			"opts": [["\"I'll come and find you.\"", "", 0]]}}}


static func act() -> void:
	if asking():
		bring("shields")


static func bring(id: String) -> void:
	_s().due = id
	Game.changed.emit()


## A campaign was loaded: one that is past the scan hasn't had its first yet.
static func sync() -> void:
	if scanned() and String(_s().get("due", "")) == "":
		after_scan()
