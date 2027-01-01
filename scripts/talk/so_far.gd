class_name SoFar
extends RefCounted
## What has happened in this campaign so far, for lines that only make sense
## after something has.
##
## Anything a clone can say may carry an "after": one of the names below, more
## than one of them with spaces between ("lost shuttle": both), and "!" before
## one for "not yet". New lines about something that happens in the story need
## one. ztest/sofar.gd reads out every line at every step.
##
## A plain line that names a man who is missing (Pods) waits by itself until he
## is back. A line ABOUT the missing says so: "missing:finch".

static var _table: RegEx

## The steps of the opening, in order (Prologue).
const STEPS := ["rescue", "setup", "sabotage", "outpost", "foothold", "runner", "skies", "space", "board", "noticed", "dig_in", "defend", "free"]


static func has(what: String) -> bool:
	for w in what.split(" ", false):
		if _is(w.trim_prefix("!")) == w.begins_with("!"):
			return false
	return true


static func _is(what: String) -> bool:
	if what.begins_with("alive:"):
		return not Cast.gone(what.trim_prefix("alive:"))
	if what.begins_with("aboard:"):      # one of the 83rd's men, and he's on the ship with you
		return Aboard.here(what.trim_prefix("aboard:"))
	if what.begins_with("missing:"):
		return Pods.missing(what.trim_prefix("missing:"))
	if what.begins_with("back:"):       # he was missing, and he's back
		return Pods.used() and Pods.is_home(Pods.pod_of(what.trim_prefix("back:"))) and not Game.cast_dead(what.trim_prefix("back:"))
	match what:
		"lost":           # the Bastion's gone, and you're aboard the Mixoo-1
			return _past("sabotage")
		"outpost":        # the first fight, on Anaxes, is won
			return _past("outpost") and Game.phase != "tutorial"
		"shuttle":        # the supply shuttle's been: Halves, Dumpling, the paint
			return bool(Game.flags.get("fifth_repaint", false))
		"space":          # you've fought in space
			return _past("space")
		"pods":           # the night the pods went: a campaign with a small crew
			return Pods.used() and _past("sabotage")
		"lads":           # two men from Kamino have come aboard
			return Pods.used() and Kamino.used() and Pods.manned()
		"lift":           # Christophsis: two went and one of them stayed there
			return Veteran.over()
		"renn":           # the box is open: a general, and his prison on Umbara
			return Veteran.over() and String(Veteran.state().get("step", "")) == "general"
		"renn_caught":    # ... and he's in the brig
			return Cold.over()
		"eye":            # he has told you what the chip is
			return Cold.told()
		"ridge":          # Rook has told you about the ridge on Mimban
			return Ridge.told()
		"ridge_named":    # ... and the five are in Minks's book, and in Vale's report
			return Ridge.corrected()
		"ridge_over":     # ... and he's been back there for a night
			return Ridge.over()
		"free":           # Anaxes is free, the opening's over
			return not Prologue.active()
		"fire":           # Hunker has told you what happened on the gun deck
			return String(Emberwake.state().get("fire", "")) == "seen"
		"named":          # ... and the name of the ship
			return Emberwake.named()
		"unfound":        # nobody has heard of her since
			return Emberwake.step() == "" or Emberwake.old()
		"hunting":        # you're after her
			return Emberwake.hunting()
		"ember":          # she flies for you
			return not Emberwake.flies().is_empty()
		"mended":         # and her shields hold
			return bool(Emberwake.flies().get("mended", false))
		"venator":        # there's a Venator with you
			return Game.armies.any(func(a): return a.faction == Game.REPUBLIC and a.get("ship", "") == "venator")
		"array":          # the Mixoo-1 can call Kamino and Coruscant
			return Kamino.online()
		"won":            # a win they're still talking about
			var f := Game.last_fight()
			return not f.is_empty() and bool(f.won)
		"copilot":        # you're in the seat beside Hunker now
			return PlayerCopilot.taken
		"mess", "range", "brig", "memorial":   # that room is there, and in one piece
			return Works.open(what)
		"fallen":         # you've lost somebody
			return not Game.fallen.is_empty()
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
			if fits(l):
				out.append(l)
		elif has(l.after) and (about_missing(String(l.after)) or fits(l.say)):
			out.append(l.say)
	return out


## Does it leave the dead and the missing out of it, and the cook's stew while
## there's no mess hall? (a line, or an exchange of them)
static func fits(say: Variant) -> bool:
	return not (say if say is Array else [say]).any(func(x): return Pods.names_gone(String(x))) and not (Works.closed("mess") and at_table(say))


## Is it about the mess hall, or what's served there?
static func at_table(say: Variant) -> bool:
	if _table == null:
		_table = RegEx.create_from_string("(?i)\\b(mess|stew|soup)\\b")
	return (say if say is Array else [say]).any(func(x): return _table.search(String(x)) != null)


## Is this gate about one man being dead, missing or back? Then it may name him.
static func about_missing(after: String) -> bool:
	return ["missing:", "back:", "alive:"].any(func(w): return after.contains(w))
