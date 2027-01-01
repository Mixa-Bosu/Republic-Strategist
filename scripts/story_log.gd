class_name StoryLog
extends RefCounted
## Every story that isn't over yet, one row each, with the next step in it: the
## main story, and whoever still has something to tell or ask of you. The words
## are the crew records' (CrewFile). Nothing is named before you've heard of it.
## Shown on the crew records (StoryPage), and the next few at the holotable.
##
## A row:
##   who     whose it is ("" = the main story)
##   kind    "Chapter 2", "Mission"...
##   title   "" while it's a secret
##   group   now      it waits for you
##           soon     it opens by itself, or when he knows you better
##           later    something else has to happen first
##   step    the next step
##   act     what its button does ("" = no button)
##   need, have    the friendship it takes and what he has, while that's missing
##   left    the turns still to go, if they can be counted
##   wait    about how many turns it's off
##   also    the other thing he has for you, in a line
##   done, all     how much of it you've heard

## The men in the escape pods: whoever led one stands for the call that brings
## him home (Beside.POD_ROWS).
const PODS := {"50": "uro", "91": "looker"}


static func rows() -> Array:
	var out := []
	for id in CrewFile.people():
		if Game.cast_dead(id):
			out += _left_behind(id)
			continue
		var all := []
		for e in CrewFile.list(id):
			if e.state == "done" or e.kind == "Handbook":
				continue
			var reg := String(e.get("reg", ""))
			if reg != "" and Beside.FIGHTS[reg].has("story"):
				continue      # (the main story's: its own chapter says so)
			if Pods.used() and PODS.has(reg) and Beside.step(reg) != "":
				if e.state != "locked":
					var r := _row(PODS[reg], e)
					if r.act.begins_with("talk_"):
						r.step = "Talk to %s" % Cast.short_of(r.act.trim_prefix("talk_"))
					out.append(r)
			elif e.state != "locked" and not Pods.missing(id):
				all.append(e)
		if Pods.missing(id):
			continue
		var first := CrewFile.headline(id)
		if not first.is_empty():
			all.push_front(first)
		all.sort_custom(func(a, b): return _rank(a) < _rank(b))
		if not all.is_empty():
			out.append(_row(id, all[0], all[1] if all.size() > 1 else {}))
	# (Minks speaks up for a man who can't: that's the same talk, once.)
	out = out.filter(func(r): return r.kind != "Talk" or not out.any(func(o): return o.who != r.who and o.act == r.act))
	out.sort_custom(func(a, b): return _order(a) < _order(b))
	return out


## What a man who has fallen was in the middle of: the others finish it.
static func _left_behind(id: String) -> Array:
	var all := CrewFile.list(id).filter(func(e): return goes_on(id, e))
	return [_row(id, all[0])] if not all.is_empty() else []


## Does this entry of a man who has fallen still go on without him? (Soi's
## discs don't: they were his own errand.)
static func goes_on(id: String, e: Dictionary) -> bool:
	return e.kind == "Mission" and e.state == "now" and (id != "tessek" or Soi.entry().state == "now")


## Where a row goes: what waits for you, a mission first, then by how soon.
## The same for two of them: as the men stand in the records.
static func _order(r: Dictionary) -> int:
	var n := 1000
	if r.group == "now":
		n = 0 if r.kind == "Mission" else 1
	elif r.group == "soon":
		n = 10 + int(r.wait)
	return n * 100 + CrewFile.ORDER.find(r.who)


## Which of his comes first: what waits for you (a mission before a talk), then
## whatever opens soonest.
static func _rank(e: Dictionary) -> int:
	if e.state in ["now", "open"]:
		return 0 if e.kind in ["Mission", "First talk"] else 1
	if _near(e):
		return 10 + _wait(e)
	return 1001 if String(e.tip) == CrewFile.OWN_STORY else 1000


## Does it open by itself, or as soon as he knows you better?
static func _near(e: Dictionary) -> bool:
	return e.has("left") or e.has("need") or String(e.get("short", "")) in ["Call incoming", "In a few turns"] or String(e.tip) == CrewFile.NEXT


## Roughly how many turns something is off: a point of friendship is about one.
static func _wait(e: Dictionary) -> int:
	return maxi(int(e.get("left", 0)), int(e.get("need", 0)) - int(e.get("have", 0)))


static func _row(id: String, e: Dictionary, other := {}) -> Dictionary:
	var c := CrewFile.count(id)
	var r := {"who": id, "kind": String(e.kind), "title": "" if e.title == "???" else String(e.title).trim_suffix(": new"), "step": step_of(e), "act": String(e.act),
		"group": "now" if e.state in ["now", "open"] else ("soon" if _near(e) else "later"),
		"left": int(e.get("left", 0)), "wait": _wait(e), "need": int(e.get("need", 0)), "have": int(e.get("have", 0)), "also": "", "done": int(c.done), "all": int(c.all)}
	if not other.is_empty() and String(other.tip) != CrewFile.OWN_STORY and step_of(other) != r.step:
		var what := String(other.kind if other.title == "???" or other.kind != "Project" else other.title)
		var step := low(step_of(other).get_slice(" (", 0).get_slice(". ", 0))
		r.also = "%s %s" % [what, step] if step.begins_with("in ") else "%s: %s" % [what, step]
	return r


## The next step in a few words.
static func step_of(e: Dictionary) -> String:
	if e.has("need"):
		return "Friendship: %d/%d" % [int(e.have), int(e.need)] + (", earliest in %s" % turns(int(e.left)) if e.has("left") else "")
	var tip := String(e.tip).get_slice("\n", 0)
	return "In " + tip.trim_prefix("Opens in ") if e.has("left") and tip.begins_with("Opens in ") else tip


static func turns(n: int) -> String:
	return "1 turn" if n == 1 else "%d turns" % n


## The same after a name and a colon: "friendship 12/20", "being built, 1 turn left".
static func low(s: String) -> String:
	s = s.left(1).to_lower() + s.substr(1)
	for word in ["friendship", "after", "needs", "waits for"]:
		s = s.replace(word + ": ", word + " ")
	return s.replace(": ", ", ")


## The chapter of the main story you're in: {kind, title, pic, goals (what's
## still open), step ("" = look at the goals)}.
static func main_row() -> Dictionary:
	var at := CrewFile.main_step()
	var e: Dictionary = CrewFile.main_list()[at]
	return {"kind": "Chapter %d of %d" % [at + 1, CrewFile.MAIN.size()], "title": String(e.title), "pic": CrewFile.main_pic(),
		"goals": e.get("goals", []).filter(func(g): return not g.done), "step": String(e.tip)}


## Who is missing, and no lead on him yet.
static func missing() -> Array:
	var led := PODS.keys().filter(func(reg): return Beside.step(reg) != "").map(func(reg): return PODS[reg])
	return CrewFile.ORDER.filter(func(id): return Pods.missing(id) and not id in led)


## The next ones, for the holotable: ["Hunker: in 3 turns", "Rook: friendship 12/20"].
static func coming(most := 2) -> Array:
	return rows().filter(func(r): return r.group == "soon" and r.kind != "Project").slice(0, most).map(func(r): return "%s: %s" % [Cast.surname(r.who), low(String(r.step).get_slice(",", 0))])
