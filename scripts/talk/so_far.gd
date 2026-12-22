class_name SoFar
extends RefCounted
## What has happened in this campaign so far, for lines that only make sense
## after something has (Casper, Dec 22: "He also says good call at the outpost
## but I have just started the campaign ... make sure some dialogue stays
## locked until certain events are done").
##
## Anything a clone can say may carry an "after": one of the names below, more
## than one of them with spaces between ("lost shuttle": both), and "!" before
## one for "not yet". New lines about something that happens in the story need
## one. ztest/sofar.gd reads out every line at every step.

## The steps of the opening, in order (Prologue).
const STEPS := ["rescue", "setup", "sabotage", "outpost", "foothold", "runner", "skies", "space", "board", "noticed", "dig_in", "defend", "free"]


static func has(what: String) -> bool:
	for w in what.split(" ", false):
		if _is(w.trim_prefix("!")) == w.begins_with("!"):
			return false
	return true


static func _is(what: String) -> bool:
	if what.begins_with("alive:"):
		return not Game.cast_dead(what.trim_prefix("alive:"))
	match what:
		"lost":           # the Bastion's gone, and you're aboard the Mixoo-1
			return _past("sabotage")
		"outpost":        # the first fight, on Anaxes, is won
			return _past("outpost") and Game.phase != "tutorial"
		"shuttle":        # the supply shuttle's been: Halves, Dumpling, the paint
			return bool(Game.flags.get("fifth_repaint", false))
		"space":          # you've fought in space
			return _past("space")
		"free":           # Anaxes is free, the opening's over
			return not Prologue.active()
		"venator":        # there's a Venator with you
			return Game.armies.any(func(a): return a.faction == Game.REPUBLIC and a.get("ship", "") == "venator")
		"array":          # the Mixoo-1 can call Kamino and Coruscant
			return Kamino.online()
		"won":            # a win they're still talking about
			var f := Game.last_fight()
			return not f.is_empty() and bool(f.won)
		"hurt":           # somebody's wounded
			return Game.armies.any(func(a): return a.faction == Game.REPUBLIC and a.get("squads", []).any(func(s): return s.troopers.any(func(t): return t.get("wounded", false))))
	push_error("SoFar: nothing is called \"%s\"" % what)
	return true


static func _past(step: String) -> bool:
	return not Prologue.active() or STEPS.find(Prologue.step()) > STEPS.find(step)


## The lines of a list that may be said now. A line that has to wait is
## {"after": ..., "say": the line}; the others are just themselves.
static func open(lines: Array) -> Array:
	var out := []
	for l in lines:
		if not l is Dictionary:
			out.append(l)
		elif has(l.after):
			out.append(l.say)
	return out
