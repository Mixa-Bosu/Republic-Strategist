class_name Directives
extends RefCounted
## Republic High Command directives (Casper picked this, Dec 18).
## Two liaison officers call in by holo-call (Casper: they're not in the hub;
## the HIGH COMMAND button in the top bar opens the channel): General Cross
## (Army, red High Command armour) sets ground goals, Commodore Tallis
## (Navy, blue) space goals. Each offers one directive at a time. Accept it and a real-time clock
## starts. Done in time: credits and supplies (every third in a row with the
## same officer is a commendation, +50%). Out of time: no penalty but a frosty
## call and a longer wait for the next one.
## Progress listens to the radio events (Game._log kinds), so hardly anything in
## the battle code knows about directives (only "rescued": freed on a mission,
## which has no radio line of its own). State lives in Game.directives (saved).
##
## An order can always be done (v0.124.1, "can it be done?" below): it's only
## offered when it can, an offer that went stale makes room for another one, and
## doing it some other way than by the book counts too.

const OFFICERS := {"hc_army": "army", "hc_navy": "navy"}

## Directive kinds. by = who offers it; events = radio kinds that count;
## target = "enemy" picks a Separatist world next to yours (info.planet must
## match); need = how many; hours = deadline; credits / supplies = reward.
const TYPES := {
	"take_world": {"by": "hc_army", "title": "Capture {target}", "target": "enemy", "events": ["captured", "captured_core"],
		"need": 1, "hours": 72, "credits": 600, "supplies": 40,
		"brief": "High Command wants {target}. It sits right on your border and the droids use it to stage raids. Take it within {time}."},
	"take_two": {"by": "hc_army", "title": "Capture 2 worlds", "events": ["captured", "captured_core"],
		"need": 2, "hours": 120, "credits": 900, "supplies": 60,
		"brief": "The Senate wants to see the map move. Take any two Separatist worlds within {time}."},
	"free_pows": {"by": "hc_army", "title": "Free prisoners", "events": ["freed", "rescued"],
		"need": 1, "hours": 96, "credits": 400, "supplies": 30,
		"brief": "Clones are sitting in Separatist holding cells. Free a group of prisoners within {time}. The closest ones we know of are on {lead}. We don't leave our brothers behind."},
	"win_space": {"by": "hc_navy", "title": "Win the orbit: {target}", "target": "enemy", "events": ["space_won"],
		"need": 1, "hours": 72, "credits": 550, "supplies": 40,
		"brief": "The Navy needs the orbit over {target}. Win the space battle there within {time}."},
	"flagship": {"by": "hc_navy", "title": "Destroy a flagship", "events": ["flagship_down", "ember_down"],
		"need": 1, "hours": 120, "credits": 800, "supplies": 50,
		"brief": "Separatist fleets fall apart without their flagships. Bring one down within {time}. Any one will do."},
	"hold_skies": {"by": "hc_navy", "title": "Hold an orbit", "events": ["space_held", "orbit_held", "space_won"],
		"need": 1, "hours": 96, "credits": 450, "supplies": 30,
		"brief": "Show the Admiralty our fleets can hold what they take. Win and hold an orbit, or beat off a raid on one of ours, within {time}."},
	"intel": {"by": "hc_navy", "title": "Get intel: {target}", "target": "enemy", "events": ["intel_bought", "scouted"],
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
		"hc_army": ["General Cross here. High Command has a directive for you. Open the High Command channel when you're ready.",
			"Cross here. New orders from High Command, General. I'll stay on the channel."],
		"hc_navy": ["Commodore Tallis, General. The Admiralty has a directive for you. I'll hold the channel open.",
			"Tallis here. Something for you from the Admiralty, General. Call me back when you have a moment."],
	},
	"directive_done": {
		"hc_army": ["\"{title}\" is done. High Command noticed, General: {credits} credits and {supplies} supplies are on their way.",
			"Cross here. Directive complete. {credits} credits, {supplies} supplies. That's how it's done."],
		"hc_navy": ["Tallis. \"{title}\" complete. The Admiralty sends {credits} credits and {supplies} supplies. Well flown.",
			"Directive complete, General. {credits} credits and {supplies} supplies released to your command."],
	},
	"directive_commend": {
		"hc_army": ["Cross. That's three in a row, General. High Command is putting you up for a commendation: {credits} credits and {supplies} supplies."],
		"hc_navy": ["Tallis. Three directives in a row. The Admiralty has noticed you: a commendation, {credits} credits and {supplies} supplies."],
	},
	"directive_failed": {
		"hc_army": ["Cross. The window on \"{title}\" has closed. High Command will remember. Do better next time.",
			"Time's up on \"{title}\", General. I'll find something else for you. Eventually."],
		"hc_navy": ["Tallis. \"{title}\" has lapsed. The Admiralty is... disappointed.",
			"The deadline on \"{title}\" has passed, General. We'll talk again when I have something new."],
	},
}

## Hub small talk when there's nothing to offer.
const IDLE := {
	"hc_army": ["Nothing from High Command right now, General. When there is, you'll hear it from me first.",
		"The General Staff argues about maps all day. I'd rather be out there with your lads.",
		"Your Lt. Rook has opinions about High Command. He's not wrong about all of them."],
	"hc_navy": ["The Admiralty is quiet today. Enjoy it, General.",
		"Your Sgt. Hunker asked me if he could borrow a Venator. I said no. He asked again.",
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
		_check(id, d)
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
			target = _pick_target(k)
			if target == "":
				continue
		elif not _fits(k):
			continue
		d.state = "offer"
		d.type = k
		d.pid = target
		d.target = String(Game.planets[target].name) if target != "" else ""
		d.have = 0
		d.need = int(TYPES[k].need)
		Game._log("High Command directive (%s): %s" % [String(Cast.info(id).name), title(d)],
			"directive_offer", {"who": id, "title": title(d)})
		Game.changed.emit()
		return
	d.next_at = Game._now() + 3600.0   # nothing fits right now: ask again in an hour


## A Separatist world on your border (next to one of yours) where this order
## can be done.
static func _pick_target(k: String) -> String:
	var out := []
	for pid in _worlds(true):
		if k == "take_world" and (pid in Galaxy.cis_core_ids() or pid in Galaxy.STRONGHOLDS):
			continue
		if _fits(k, pid):
			out.append(pid)
	return out[randi() % out.size()] if not out.is_empty() else ""


# ================================================================ can it be done?

## The Separatists' worlds; near = only the ones next to yours.
static func _worlds(near := false) -> Array:
	return Game.planets.keys().filter(func(pid):
		var p: Dictionary = Game.planets[pid]
		if p.get("kind", "") == "station" or p.owner != Game.CIS or Veteran.shut(pid):
			return false
		return not near or p.get("links", []).any(func(l): return Game.planets.has(l) and Game.planets[l].owner == Game.REPUBLIC))


## Can this order be done now (at this world)? Asked before it's offered, and
## while the offer waits for you.
static func _fits(k: String, pid := "") -> bool:
	if TYPES[k].get("target", "") == "enemy" and (not Game.planets.has(pid) or Game.planets[pid].owner != Game.CIS):
		return false   # (you've taken it since, say)
	if Veteran.shut(pid):
		return false
	match k:
		"take_two":
			return _worlds().size() >= int(TYPES[k].need)
		"free_pows":
			# (The very first fight is the plain one: Mission.pick.)
			return _prison() != "" and not (Game.flags.get("missions", []) as Array).is_empty()
		"win_space":
			return not Game.enemy_ships_at(pid).is_empty()   # (nobody up there, no battle)
		"flagship":
			return _worlds().any(func(w): return Game.enemy_ships_at(w).any(func(e): return Game.space.is_big(String(e.kind))))
		"hold_skies":
			return _worlds().any(func(w): return not Game.enemy_ships_at(w).is_empty())
		"intel":
			return Game.intel_level(pid) < 100
	return true


## Accepted, and what they asked for is so, by whichever way it came about: the
## world is yours, you know all there is to know, nobody is left up there but
## the ships you're besieging it with.
static func _is_so(d: Dictionary) -> bool:
	var pid := String(d.get("pid", ""))
	if pid == "" or not Game.planets.has(pid):
		return false
	if Game.planets[pid].owner == Game.REPUBLIC:
		return true
	match String(d.type):
		"win_space":
			return Game.enemy_ships_at(pid).is_empty() and not Game.battles.has(pid) \
				and Game.republic_ships_at(pid).any(func(a): return a.get("stance", "") == "siege")
		"intel":
			return Game.intel_level(pid) >= 100
	return false


## Every second, and when you open the channel (the war may be paused): a stale
## offer goes back, an order that's done some other way counts, and one nobody
## could do any more is called off without a mark on your record.
static func _check(id: String, d: Dictionary) -> void:
	match String(d.state):
		"offer":
			if not _fits(String(d.type), String(d.get("pid", ""))):
				d.state = "idle"
				d.next_at = Game._now()
				_offer(id, d)
		"active":
			if _is_so(d):
				_done(id, d)
			elif d.type == "free_pows" and _prison(true) == "" or Veteran.shut(String(d.get("pid", ""))):
				d.state = "idle"
				d.last_type = d.type
				d.next_at = Game._now() + AFTER_DONE
				Game._log("Directive withdrawn: %s. No penalty." % title(d))
				Game.changed.emit()


## A world where the droids hold prisoners: men of yours, a prison, or a mission
## to get one out. The easiest one, next to yours if there is one. If there's
## none at all: the world that gets one once you've accepted (`make`), so there
## is always somebody to free. "" = no droids on the ground anywhere.
static func _prison(make := false) -> String:
	for near in [true, false]:
		var held := _worlds(near).filter(_holds_some)
		if not held.is_empty():
			var pid := _easiest(held)
			if make and not Game.planets[pid].has("op") and Game.planets[pid].get("captives", []).is_empty():
				_make_prison(pid)   # (a big mission made up for it now would take the prisoner's place)
			return pid
	for near in [true, false]:
		var free := _worlds(near).filter(func(pid): return _droids_on(pid) and not Operation._general_at(pid) and not Game.ground_contest(pid) \
			and String(Operation.live.get("pid", "")) != pid)
		if not free.is_empty():
			var pid := _easiest(free)
			if make:
				_make_prison(pid)
			return pid
	return ""


## Are there prisoners on pid, and will they still be there when you land?
## (Operation.offer and Mission.for_world make up something else for a general,
## and never the same big mission twice in a row.)
static func _holds_some(pid: String) -> bool:
	var p: Dictionary = Game.planets[pid]
	if not p.get("captives", []).is_empty():
		return true
	if not _droids_on(pid) or Operation._general_at(pid):
		return false
	match String(p.get("op", "")):
		"prison":
			return String(Game.flags.get("op_last", "")) != "prison"
		"":
			return String(p.get("mission", "")) == "rescue"
	return false


## The next fight at pid is about prisoners. A world with a big mission (every
## fortress has one) gets a prison break, the others the ordinary rescue.
static func _make_prison(pid: String) -> void:
	var p: Dictionary = Game.planets[pid]
	if String(p.get("mission", "")) != "rescue" and Operation.offer(pid) != "" and String(Game.flags.get("op_last", "")) != "prison":
		p.op = "prison"
		return
	p.op = ""
	p.op_after = true   # (one is made up for it again after this fight: Mission.done_at)
	if String(p.get("mission", "")) != "rescue":
		Mission.make(pid, "rescue")


## Not a big mission's world and not a fortress, if we can help it.
static func _easiest(pids: Array) -> String:
	var cost := func(pid: String) -> int:
		return (4 if String(Game.planets[pid].get("op", "")) != "" else 0) + (2 if pid in Galaxy.cis_core_ids() or pid in Galaxy.STRONGHOLDS else 0) \
			+ (0 if Game.defence_tier(pid) == "loose" else 1)
	return pids.reduce(func(a, b): return b if cost.call(b) < cost.call(a) else a)


static func _droids_on(pid: String) -> bool:
	return Game.enemies_at(pid).any(func(a): return a.faction == Game.CIS and not (a.get("squads", []) as Array).is_empty())


## Seconds left on an accepted directive (frozen while the war is paused).
static func time_left(d: Dictionary) -> int:
	var now := Game._now()
	return maxi(0, int(float(d.get("ends_at", 0.0)) - now))


static func title(d: Dictionary) -> String:
	return String(TYPES.get(String(d.get("type", "")), {}).get("title", "")).replace("{target}", String(d.get("target", "")))


static func brief(d: Dictionary) -> String:
	var t: Dictionary = TYPES.get(String(d.get("type", "")), {})
	return String(t.get("brief", "")).replace("{lead}", _lead(d)).replace("{target}", String(d.get("target", ""))).replace("{time}", Game.duration_text(int(t.get("hours", 0)) * 3600))


## Where the prisoners are, for General Cross.
static func _lead(d: Dictionary) -> String:
	var pid := _prison() if String(d.get("type", "")) == "free_pows" else ""
	return String(Game.planets[pid].name) if pid != "" else "the other side of the front"


## The reward for finishing it now (commendation included).
static func reward(d: Dictionary) -> Array:
	var t: Dictionary = TYPES.get(String(d.get("type", "")), {})
	var k := COMMEND if (int(d.get("streak", 0)) + 1) % STREAK == 0 else 1.0
	return [int(round(int(t.get("credits", 0)) * k)), int(round(int(t.get("supplies", 0)) * k))]


## What the player picked on the call: accept / decline / abandon.
static func act(id: String, what: String) -> void:
	var d := of(id)
	match what:
		"accept":
			if d.state != "offer":
				return
			d.state = "active"
			d.ends_at = Game._now() + float(TYPES[d.type].hours) * 3600.0
			if d.type == "free_pows":
				_prison(true)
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


## "5 days", "4 days 23 h": counted in hours, so a new order doesn't lose a
## whole day the second you take it.
static func left_text(d: Dictionary) -> String:
	var t := time_left(d)
	if t < 48.0 * 3600.0:
		return Game.duration_text(t)
	var h := ceili(t / 3600.0)
	return "%d days" % (h / 24) if h % 24 == 0 else "%d days %d h" % [h / 24, h % 24]


# ================================================================ the call (HighCommandView)

## You've got him on the line: is his order still one that can be done?
static func look_again(id: String) -> void:
	_check(id, of(id))


## What he says: "" as he comes on, else his answer to what you did ("accept",
## "decline", "abandon"; "sure" = you want to call it off, he makes certain).
static func says(id: String, what := "") -> String:
	var d := of(id)
	match what:
		"accept":
			return "Good. The clock is running: %s." % Game.duration_text(int(TYPES[d.type].hours) * 3600)
		"decline":
			return "Understood. I'll have something else for you in a few hours."
		"sure":
			return "Then say so now and I'll tell High Command. It counts as a failed directive."
		"abandon":
			return "Very well. High Command will be told."
	match String(d.state):
		"offer":
			return brief(d)
		"active":
			var prog := "" if int(d.need) <= 1 else " %d of %d so far." % [int(d.get("have", 0)), int(d.need)]
			if d.type == "free_pows":
				prog = " The closest ones we know of are on %s." % _lead(d)
			return "\"%s\": %s left.%s%s" % [title(d), left_text(d), prog, " The clock is stopped while the war is paused." if Game.is_paused() else ""]
	var idle: Array = IDLE[id]
	return idle[randi() % idle.size()]


## The world an order is about ("" = any will do).
static func world_of(d: Dictionary) -> String:
	if not String(d.get("state", "")) in ["offer", "active"]:
		return ""
	var pid := _prison() if String(d.get("type", "")) == "free_pows" else String(d.get("pid", ""))
	return pid if Game.planets.has(pid) else ""


## The lines on his order's card: [what, how much, colour?].
static func card(id: String) -> Array:
	var d := of(id)
	var out := []
	var pid := world_of(d)
	if pid != "":
		out.append(["World", String(Game.planets[pid].name)])
	if d.state == "active":
		if int(d.need) > 1:
			out.append(["Progress", "%d/%d" % [int(d.get("have", 0)), int(d.need)]])
		out.append(["Time left", left_text(d)])
	elif d.state == "offer":
		out.append(["Time limit", Game.duration_text(int(TYPES[d.type].hours) * 3600)])
	if d.state != "idle":
		var r := reward(d)
		out.append(["Pay", "%d credits, %d supplies" % [r[0], r[1]], UITheme.GREEN])
	out.append(["Done", str(int(d.get("done", 0)))])
	if int(d.get("failed", 0)) > 0:
		out.append(["Failed", str(int(d.failed))])
	return out


## Radio lines for directive kinds (Transmissions.line falls back here).
static func line_pool(kind: String) -> Dictionary:
	return LINES.get(kind, {})
