class_name RunStory
extends RefCounted
## What Rook has with him on his way to command: the pages he has read, who
## came along, what is left of the charges in the mine. It lies in the saved
## game (Ridge.state().run), and every part of the run asks here.
##
##   papers   the ones he has read, in the order he found them
##   epsilon  "" (never came near him), "heard" (the tapping, and walked on),
##            "with" (he's coming along) or "dead" (he came along, and died)
##   charges  which of the six in the mine are gone
##   spade, rifle, armour   what happened to him on the way (bools)
##   map      he has it in his belt, his own line on it (RunPapers)

const PAPERS := ["pad", "door", "first", "scrap", "order", "last", "list"]
const CHARGES := 6

static var _spare := {}          # nothing is saved: a test, or the F10 menu


static func state() -> Dictionary:
	var s: Dictionary = Ridge.state().get_or_add("run", {}) if Ridge.step() != "" else _spare
	s.get_or_add("papers", [])
	s.get_or_add("charges", [])
	s.get_or_add("epsilon", "")
	return s


## A new run: nothing found yet.
static func fresh() -> void:
	_spare = {}
	if Ridge.step() != "":
		Ridge.state().run = {}


static func papers() -> Array:
	return state().papers


static func has(which: String) -> bool:
	return which in papers()


static func found(which: String) -> void:
	if not has(which):
		papers().append(which)
		_kept()


static func epsilon() -> String:
	return String(state().epsilon)


static func epsilon_is(how: String) -> void:
	state().epsilon = how
	_kept()


static func with_epsilon() -> bool:
	return epsilon() == "with"


## A charge in the mine is gone, whoever set it off.
static func charge_gone(which: String) -> void:
	if not which in state().charges:
		state().charges.append(which)
		_kept()


static func charges() -> int:
	return (state().charges as Array).size()


## Does he know how many there are, and to look for the rags?
static func knows_charges() -> bool:
	return has("list") or with_epsilon()


static func sergeant_hurt() -> bool:
	return String(Ridge.got("trench", "sgt", "fine")) == "hurt"


## Anything else that has to be remembered.
static func put(what: String, how: Variant) -> void:
	state()[what] = how
	_kept()


static func get_of(what: String, other: Variant = null) -> Variant:
	return state().get(what, other)


## All of it, for a checkpoint, and back again.
static func copy() -> Dictionary:
	return state().duplicate(true)


static func back_to(was: Dictionary) -> void:
	var s := state()
	var read: Array = (s.papers as Array).duplicate()
	var map: bool = s.get("map", false)
	s.clear()
	s.merge(was.duplicate(true))
	# (what he has read, he has read)
	for p: String in read:
		if not p in s.papers:
			s.papers.append(p)
	if map:
		s.map = true
	_kept()


static func _kept() -> void:
	if Ridge.step() != "":
		Game.queue_save()
