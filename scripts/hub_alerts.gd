class_name HubAlerts
extends RefCounted
## What wants you aboard, and in which room (the comlink's badges, the amber
## line on foot, the calls at the holotable). Everything has a room it
## belongs to; the ones with a clock running can be answered from anywhere.

const CallPanel := preload("res://scripts/space/call_panel.gd")


## [{id, room, who: crew id or "", text, clock: "3:12" or "", direct: can be
## answered from anywhere}], the most urgent first.
static func list(room_of: Callable) -> Array:
	var out := []
	# A mission that waits at the gunship (Muster): the first of all, or a boarding.
	if Muster.waiting() != "":
		# (A landing's call can be read again from anywhere.)
		out.append(_one("muster", "hangar", Muster.alert(), Contacts.turns(Ambush.turns_left(Ambush.live())) if Muster.waiting() == "rescue" else "", Muster.waiting() == "ground"))
		# (and a landing that has to wait behind a boarding party or a relief)
		if Muster.waiting() != "ground" and not Game.ground_call.is_empty():
			out.append(_one("ground", "hangar", "Ground mission: hangar", "", true))
	if Game.phase != "campaign":
		return _crew(room_of, out)
	var key: String = CallPanel.waiting_key()
	if key != "":
		out.append(_one("call", "cockpit", "Hunker needs a decision", CallPanel.clock(CallPanel.seconds_left(key)), true))
	if Game.reports_waiting > 0:
		out.append(_one("report", "war", "New battle report (Hunker)", "", false))
	if String(Prologue.state().get("due", "")) == "attack":
		out.append(_one("report", "war", "Enemy fleet in orbit", "", false))
	var adrift: Array = Game.derelicts()
	if not adrift.is_empty():
		out.append(_one("prize", "cockpit", "Ships adrift: 1" if adrift.size() == 1 else "Ships adrift: %d" % adrift.size(),
			"" if Game.must_board(adrift[0]) else Prologue.turns_until(float(adrift[0].until)), true))
	for id in Directives.OFFICERS:
		if String(Directives.of(id).state) == "offer":
			out.append(_one("hc", "war", "Call from High Command", "", true, String(id)))
			break
	for a in Game.armies:
		if a.faction == Game.REPUBLIC and Game.needs_orders(a):
			out.append(_one("orders", "war", "%s needs orders" % a.name, "", false))
	if not Game.battles.is_empty():
		out.append(_one("battle", "war", "Space battle in progress", "", false))
	if Officers.open_posts() > 0:
		out.append(_one("officer", "hangar", "Officer post open", "", false))
	if not Game.prisoners().is_empty():
		# (without a brig there's nowhere to go for it: straight to the decision)
		out.append(_one("brig", "brig", ("Memory core %s" if Brig.only_cores() else "Admiral %s") % ("in the brig" if Brig.built() else "aboard"), "", not Brig.built()))
	if not Brig.working() and (Handbooks.known("mp") or not Brig.built()) and (Brig.wanted() or not Brig.held().is_empty()):
		out.append(_one("guard", "brig", Brig.problem(), "", false))
	_crew(room_of, out)
	if Envoy.there():
		out.append(_one("envoy", "war", "Chime: requisition office open", "", false, Holonet.WHO))
	if Contacts.calling() != "":
		out.append(_one("regiment", "war", Contacts.calling(), "", false))
	elif Expeditions.calling() != "":
		out.append(_one("regiment", "war", Expeditions.calling(), "", false))
	if BrigTour.due():
		out.append(_one("tour", "brig", "Guided tour of the brig", "", false, BrigTour.guide(func(id): return room_of.call(id) == "brig")))
	elif Brig.plans_due() and BrigTour.open():
		out.append(_one("plans", "brig", "Brig: plans for the second floor", "", false, BrigTour.guide(func(id): return room_of.call(id) == "brig")))
	if not Prologue.active():
		var books := Handbooks.held()
		if not books.is_empty() and Handbooks.studying() == "":
			out.append(_one("book", "war", "Hand in: %s's handbook" % Handbooks.owner(books[0]), "", false, "vale"))
		if _desk_free():
			out.append(_one("research", "war", "Research: no project", "", false, "vale"))
		# (Once you know how it goes: BedLesson.)
		var ward := BedLesson.place() if Game.flags.has("bed_lesson") else {}
		if not ward.is_empty():
			out.append(_one("beds", "war", "Wounded: %d. Free beds: %s" % [ward.men.size(), Game.planets[ward.pid].name], "", false))
		var fresh := Training.fresh().size()
		if fresh > 0:
			out.append(_one("train", "lockers", "Ready to train: %d" % fresh, "", false))
		var n := _perks()
		if n != "":
			out.append(_one("perks", "lockers", n, "", false))
	return out


static func _one(id: String, room: String, text: String, clock: String, direct: bool, who := "") -> Dictionary:
	return {"id": id, "room": room, "text": text, "clock": clock, "direct": direct, "who": who}


## Crew with a story talk that can't wait for you to stroll past.
static func _crew(room_of: Callable, out: Array) -> Array:
	for id in Cast.CAST.keys() + Cast.BUNK.keys():
		if Directives.is_officer(id):
			continue
		if not (Prologue.urgent(id) or Pods.urgent(id) or ChipStory.urgent(id) or SideStories.urgent(id) or Kamino.urgent(id) or ShipLesson.urgent(id) or BedLesson.urgent(id) or Envoy.has_news(id)):
			continue
		var room := String(room_of.call(id))
		if room == "":
			continue
		var who := Cast.short_of(id) if Cast.known(id) else "Someone"
		out.append(_one("talk:" + id, room, "%s: %s" % [story_of(id), who], "", false, id))
	return out


## Which story goes on when you talk to him: "Main story" (the campaign waits
## for it), "Side story", "Personal story" (his own), "" = nothing new.
## The order is DialoguePanel.open's.
static func story_of(id: String) -> String:
	if Prologue.urgent(id) or Pods.urgent(id) or ChipStory.urgent(id):
		return "Main story"
	if SideStories.urgent(id) or Kamino.urgent(id):
		return "Side story"
	if ShipLesson.urgent(id):
		return "Ship upgrades"
	if BedLesson.urgent(id):
		return "The wounded"
	if Greetings.pending(id):
		return ""
	if Envoy.has_news(id):
		return "Main story" if id == "minks" else "Side story"
	return "Personal story" if Game.has_new_talk(id) else ""


## The same as the line on his tag and his card: "" = nothing to say.
static func topic(id: String) -> String:
	var s := story_of(id)
	if s == "":
		return ""
	return s + (": continue" if s == "Main story" else ": new")


## Is this one of the things you have to walk to for the story to go on?
## (Every deck and room points the way to those.)
static func leads(a: Dictionary) -> bool:
	return String(a.id) == "muster" or String(a.id).begins_with("talk:")


## Nothing on Vale's desk, and something on the tree you could pay for.
static func _desk_free() -> bool:
	if Game.lab == null or not Game.lab.active().is_empty():
		return false
	for id in Research.NODES:
		if Game.lab.research_problem(id) == "":
			return true
	return false


## "Finch has a perk to pick", or "3 clones have perks to pick".
static func _perks() -> String:
	var n := 0
	var who := ""
	for a in Game.armies:
		if a.faction != Game.REPUBLIC:
			continue
		for sq in a.squads:
			for t in sq.troopers:
				if Perks.waiting(t) > 0:
					n += 1
					who = String(t.name)
	if n == 0:
		return ""
	return "%s: perk ready" % who if n == 1 else "Perks ready: %d clones" % n
