class_name Directives
extends RefCounted
## Republic High Command directives (Casper picked this, Dec 18).
## Two liaison officers call in by holo-call (Casper: they're not in the hub;
## the HIGH COMMAND button in the top bar opens the channel): Marshal Commander
## Cross (Army, red High Command armour) sets ground goals, Commodore Tallis
## (Navy, blue) space goals. Each offers one directive at a time. Accept it and a real-time clock
## starts. Done in time: credits and supplies (every third in a row with the
## same officer is a commendation, +50%). Out of time: no penalty but a frosty
## call and a longer wait for the next one.
## Progress listens to the radio events (Game._log kinds), so nothing in the
## battle code knows about directives. State lives in Game.directives (saved).

const OFFICERS := {"hc_army": "army", "hc_navy": "navy"}

## Directive kinds. by = who offers it; events = radio kinds that count;
## target = "enemy" picks a Separatist world next to yours (info.planet must
## match); need = how many; hours = deadline; credits / supplies = reward.
const TYPES := {
	"take_world": {"by": "hc_army", "title": "Take {target}", "target": "enemy", "events": ["captured", "captured_core"],
		"need": 1, "hours": 72, "credits": 600, "supplies": 40,
		"brief": "High Command wants {target}. It sits right on your border and the droids use it to stage raids. Take it within {time}."},
	"take_two": {"by": "hc_army", "title": "Push the line", "events": ["captured", "captured_core"],
		"need": 2, "hours": 120, "credits": 900, "supplies": 60,
		"brief": "The Senate wants to see the map move. Take any two Separatist worlds within {time}."},
	"free_pows": {"by": "hc_army", "title": "Bring them home", "events": ["freed"],
		"need": 1, "hours": 96, "credits": 400, "supplies": 30,
		"brief": "Clones are sitting in Separatist holding cells. Free a group of prisoners within {time}. We don't leave our brothers behind."},
	"win_space": {"by": "hc_navy", "title": "Clear the skies over {target}", "target": "enemy", "events": ["space_won"],
		"need": 1, "hours": 72, "credits": 550, "supplies": 40,
		"brief": "The Navy needs the orbit over {target}. Win the space battle there within {time}."},
	"flagship": {"by": "hc_navy", "title": "Break their command", "events": ["flagship_down"],
		"need": 1, "hours": 120, "credits": 800, "supplies": 50,
		"brief": "Separatist fleets fall apart without their flagships. Bring one down within {time}. Any one will do."},
	"hold_skies": {"by": "hc_navy", "title": "Hold the line", "events": ["space_held", "orbit_held"],
		"need": 1, "hours": 96, "credits": 450, "supplies": 30,
		"brief": "Show the Admiralty our fleets can hold what they take. Win and hold an orbit, or beat off a raid on one of ours, within {time}."},
	"intel": {"by": "hc_navy", "title": "Eyes on {target}", "target": "enemy", "events": ["intel_bought", "scouted"],
		"need": 1, "hours": 48, "credits": 300, "supplies": 20,
		"brief": "Naval Intelligence has nothing current on {target}. Scout it, or buy what the Bothans have, within {time}."},
}

const FIRST_OFFER := {"army": 600.0, "navy": 2400.0}   # seconds into the campaign
const AFTER_DONE := 2.0 * 3600.0
const AFTER_DECLINE := 6.0 * 3600.0
const AFTER_FAIL := 12.0 * 3600.0
const STREAK := 3          # every third success in a row: a commendation
const COMMEND := 1.5

## What they say. {title}, {target}, {time}, {credits}, {supplies}, {left}.
const LINES := {
	"directive_offer": {
		"hc_army": ["Commander, Marshal Commander Cross. High Command has a directive for you. Open the High Command channel when you're ready.",
			"Cross here. New orders from High Command, Commander. I'll stay on the channel."],
		"hc_navy": ["Commodore Tallis, Commander. The Admiralty has a directive for you. I'll hold the channel open.",
			"Tallis here. Something for you from the Admiralty, Commander. Call me back when you have a moment."],
	},
	"directive_done": {
		"hc_army": ["\"{title}\" is done. High Command noticed, Commander: {credits} credits and {supplies} supplies are on their way.",
			"Cross here. Directive complete. {credits} credits, {supplies} supplies. That's how it's done."],
		"hc_navy": ["Tallis. \"{title}\" complete. The Admiralty sends {credits} credits and {supplies} supplies. Well flown.",
			"Directive complete, Commander. {credits} credits and {supplies} supplies released to your command."],
	},
	"directive_commend": {
		"hc_army": ["Cross. That's three in a row, Commander. High Command is putting you up for a commendation: {credits} credits and {supplies} supplies."],
		"hc_navy": ["Tallis. Three directives in a row. The Admiralty has noticed you: a commendation, {credits} credits and {supplies} supplies."],
	},
	"directive_failed": {
		"hc_army": ["Cross. The window on \"{title}\" has closed. High Command will remember. Do better next time.",
			"Time's up on \"{title}\", Commander. I'll find something else for you. Eventually."],
		"hc_navy": ["Tallis. \"{title}\" has lapsed. The Admiralty is... disappointed.",
			"The deadline on \"{title}\" has passed, Commander. We'll talk again when I have something new."],
	},
}

## Hub small talk when there's nothing to offer.
const IDLE := {
	"hc_army": ["Nothing from High Command right now, Commander. When there is, you'll hear it from me first.",
		"The General Staff argues about maps all day. I'd rather be out there with your lads.",
		"Your Lt. Rook has opinions about High Command. He's not wrong about all of them."],
	"hc_navy": ["The Admiralty is quiet today. Enjoy it, Commander.",
		"Your Sgt Hunker asked me if he could borrow a Venator. I said no. He asked again.",
		"Every ship you keep flying is one the Navy doesn't have to build. Remember that."],
}


static func is_officer(id: String) -> bool:
	return OFFICERS.has(id)


## One officer's state: {state: "idle" | "offer" | "active", type, target, pid,
## have, need, ends_at, next_at, streak, done, failed}.
static func of(id: String) -> Dictionary:
	var side: String = OFFICERS[id]
	if not Game.directives.has(side):
		Game.directives[side] = {"state": "idle", "next_at": Game._now() + float(FIRST_OFFER[side]),
			"streak": 0, "done": 0, "failed": 0}
	return Game.directives[side]


## Something for you from this officer (the hub tag shows the message icon).
static func has_news(id: String) -> bool:
	return is_officer(id) and String(of(id).state) == "offer"


## Called every second by Game: offers and deadlines. Nothing moves while the
## war is paused; when the pause ends Game._settle_pause calls shift().
static func tick(now: float, paused: bool) -> void:
	if Game.phase != "campaign" or paused or Game.game_over != "":
		return
	for id in OFFICERS:
		var d := of(id)
		if d.state == "idle" and now >= float(d.next_at):
			_offer(id, d)
		elif d.state == "active" and now >= float(d.ends_at):
			_fail(id, d)


## The war was paused for `secs`: every clock waits that long too.
static func shift(secs: float) -> void:
	for side in Game.directives:
		var d: Dictionary = Game.directives[side]
		if d.has("ends_at"):
			d.ends_at = float(d.ends_at) + secs
		if d.has("next_at"):
			d.next_at = float(d.next_at) + secs


static func _offer(id: String, d: Dictionary) -> void:
	var kinds := []
	for k in TYPES:
		if TYPES[k].by == id and String(d.get("last_type", "")) != k:
			kinds.append(k)
	kinds.shuffle()
	for k in kinds:
		var target := ""
		if TYPES[k].get("target", "") == "enemy":
			target = _pick_target(k == "take_world")
			if target == "":
				continue
		d.state = "offer"
		d.type = k
		d.pid = target
		d.target = String(Game.planets[target].name) if target != "" else ""
		d.have = 0
		d.need = int(TYPES[k].need)
		Game._log("%s has a High Command directive for you: %s." % [String(Cast.info(id).name), title(d)],
			"directive_offer", {"who": id, "title": title(d)})
		Game.changed.emit()
		return
	d.next_at = Game._now() + 3600.0   # nothing fits right now: ask again in an hour


## A Separatist world on your border (next to one of yours).
static func _pick_target(skip_core: bool) -> String:
	var out := []
	for pid in Game.planets:
		var p: Dictionary = Game.planets[pid]
		if p.get("kind", "") == "station" or p.owner != Game.CIS:
			continue
		if skip_core and (pid in Galaxy.cis_core_ids() or pid in Galaxy.STRONGHOLDS):
			continue
		for l in p.get("links", []):
			if Game.planets.has(l) and Game.planets[l].owner == Game.REPUBLIC:
				out.append(pid)
				break
	return out[randi() % out.size()] if not out.is_empty() else ""


## Seconds left on an accepted directive (frozen while the war is paused).
static func time_left(d: Dictionary) -> int:
	var now := float(Game.pause_from) if Game.is_paused() else Game._now()
	return maxi(0, int(float(d.get("ends_at", 0.0)) - now))


## Their score card for the dialogue name plate.
static func record(id: String) -> String:
	var d := of(id)
	var bits := ["%d done" % int(d.get("done", 0))]
	if int(d.get("failed", 0)) > 0:
		bits.append("%d failed" % int(d.failed))
	if int(d.get("streak", 0)) > 0:
		bits.append("%d in a row" % int(d.streak))
	return ", ".join(bits)


static func title(d: Dictionary) -> String:
	return String(TYPES.get(String(d.get("type", "")), {}).get("title", "")).replace("{target}", String(d.get("target", "")))


static func brief(d: Dictionary) -> String:
	var t: Dictionary = TYPES.get(String(d.get("type", "")), {})
	return String(t.get("brief", "")).replace("{target}", String(d.get("target", ""))).replace("{time}", Game.duration_text(int(t.get("hours", 0)) * 3600))


## The reward for finishing it now (commendation included).
static func reward(d: Dictionary) -> Array:
	var t: Dictionary = TYPES.get(String(d.get("type", "")), {})
	var k := COMMEND if (int(d.get("streak", 0)) + 1) % STREAK == 0 else 1.0
	return [int(round(int(t.get("credits", 0)) * k)), int(round(int(t.get("supplies", 0)) * k))]


## What the player picked in the dialogue: accept / decline / abandon.
static func act(id: String, what: String) -> void:
	var d := of(id)
	match what:
		"accept":
			if d.state != "offer":
				return
			d.state = "active"
			d.ends_at = Game._now() + float(TYPES[d.type].hours) * 3600.0
			Game._log("Directive accepted: %s (%s)." % [title(d), Game.duration_text(int(TYPES[d.type].hours) * 3600)])
		"decline":
			if d.state != "offer":
				return
			d.state = "idle"
			d.last_type = d.type
			d.next_at = Game._now() + AFTER_DECLINE
		"abandon":
			if d.state == "active":
				_fail(id, d)
	Game.queue_save()
	Game.changed.emit()


## A radio event (Game._log kind + info): does it move an active directive?
static func on_event(kind: String, info: Dictionary) -> void:
	if Game.directives.is_empty() or kind.begins_with("directive"):
		return
	for id in OFFICERS:
		var d := of(id)
		if d.state != "active":
			continue
		var t: Dictionary = TYPES.get(String(d.type), {})
		if not kind in t.get("events", []):
			continue
		if String(d.get("target", "")) != "" and String(info.get("planet", "")) != String(d.target):
			continue
		d.have = int(d.get("have", 0)) + 1
		if int(d.have) >= int(d.need):
			_done(id, d)


static func _done(id: String, d: Dictionary) -> void:
	var r := reward(d)
	d.streak = int(d.get("streak", 0)) + 1
	d.done = int(d.get("done", 0)) + 1
	var commend := int(d.streak) % STREAK == 0
	Game.credits[Game.REPUBLIC] = int(Game.credits[Game.REPUBLIC]) + r[0]
	Game.econ.add_supplies(r[1])
	var name := title(d)
	d.state = "idle"
	d.last_type = d.type
	d.next_at = Game._now() + AFTER_DONE
	Game._report("Directive complete: %s. +%d credits, +%d supplies%s." % [name, r[0], r[1], " (commendation)" if commend else ""],
		"directive_commend" if commend else "directive_done", {"who": id, "title": name, "credits": r[0], "supplies": r[1]})
	Game.changed.emit()


static func _fail(id: String, d: Dictionary) -> void:
	var name := title(d)
	d.state = "idle"
	d.streak = 0
	d.failed = int(d.get("failed", 0)) + 1
	d.last_type = d.type
	d.next_at = Game._now() + AFTER_FAIL
	Game._report("Directive failed: %s." % name, "directive_failed", {"who": id, "title": name})
	Game.changed.emit()


## Their conversation in the hub, by state. Options whose target starts with
## "!" run act() first ("!accept>ok" = accept, then node "ok").
static func talk(id: String) -> Dictionary:
	var d := of(id)
	var nodes := {}
	match String(d.state):
		"offer":
			var r := reward(d)
			nodes.start = {"say": [brief(d)], "opts": [
				["\"Consider it done.\"", "!accept>ok", 0],
				["\"What does High Command offer for it?\"", "reward", 0],
				["\"Not now.\"", "!decline>later", 0]]}
			nodes.reward = {"say": ["%d credits and %d supplies when it's done.%s" % [r[0], r[1],
				" Do it and it's your third in a row: that's a commendation." if (int(d.get("streak", 0)) + 1) % STREAK == 0 else ""]],
				"opts": [["\"Consider it done.\"", "!accept>ok", 0], ["\"Not now.\"", "!decline>later", 0]]}
			nodes.ok = {"say": ["Good. The clock is running: %s." % Game.duration_text(int(TYPES[d.type].hours) * 3600)], "opts": [["\"Dismissed.\"", "", 0]]}
			nodes.later = {"say": ["Understood. I'll have something else for you in a few hours."], "opts": [["\"Thank you.\"", "", 0]]}
		"active":
			var left := time_left(d)
			var prog := "" if int(d.need) <= 1 else " %d of %d so far." % [int(d.get("have", 0)), int(d.need)]
			var held := " The clock is stopped while the war is paused." if Game.is_paused() else ""
			nodes.start = {"say": ["\"%s\": %s left.%s%s" % [title(d), Game.duration_text(left), prog, held]], "opts": [
				["\"We're on it.\"", "", 0],
				["\"We can't do this one.\"", "giveup", 0]]}
			nodes.giveup = {"say": ["Then say so now and I'll tell High Command. It counts as a failed directive."],
				"opts": [["\"Call it off.\"", "!abandon>", 0], ["\"No, we'll manage.\"", "", 0]]}
		_:
			var idle: Array = IDLE[id]
			nodes.start = {"say": [idle[randi() % idle.size()]], "opts": [["\"Carry on.\"", "", 0]]}
	return {"id": "chat", "title": "High Command", "nodes": nodes}


## Radio lines for directive kinds (Transmissions.line falls back here).
static func line_pool(kind: String) -> Dictionary:
	return LINES.get(kind, {})
