class_name Muster
extends RefCounted
## A ground mission that waits for you at the gunship in the hangar, where you
## pick the squad or detachment that goes. What waits there: the first mission,
## straight after the Bastion is lost; a boarding party you have called for from
## the prize screen; every landing on a world, another regiment's fight that
## you join included; and the gunship that goes to look for the men of an
## expedition who were ambushed (Ambush), with two men instead of a detachment.

## A boarding party called to the hangar: {id (the ship adrift), army,
## squad (the detachment the card had picked)}. Not saved: it is a button you
## pressed a minute ago.
static var prize := {}

## A detachment going down beside another regiment (Beside, Contacts):
## {army: the ship over that world}. Not saved either: the regiment's call
## still stands after a load. (A landing of your own is Game.ground_call,
## which the war waits for, and which is saved.)
static var relief := {}

## With more than one of them waiting: the one you asked for last goes first.
static var last := ""

## What the cockpit says when you send a boarding party: her blast doors are shot
## open, so a shuttle can get in (it is the attack shuttle that takes them).
const BOARD_CALL := "We've shot her hangar's blast doors open, sir: a shuttle can fly straight in. Your boarding party's wanted in the hangar."


## What waits: "outpost", "prize", "ground", "relief", "rescue" or "".
static func waiting() -> String:
	if Game.phase == "tutorial" and Prologue.step() == "outpost":
		return "outpost"
	if last != "" and _live(last):
		return last
	for k in ["prize", "ground", "relief", "rescue"]:
		if _live(k):
			return k
	return ""


static func _live(what: String) -> bool:
	match what:
		"prize":
			if prize.is_empty():
				return false
			var d: Dictionary = Game.derelict_by_id(int(prize.id))
			if d.is_empty() or Game.prize_problem(d) != "":
				prize = {}
				return false
			return true
		"ground":
			return not Game.ground_call.is_empty() and Game.ground_contest(String(Game.ground_call.pid))
		"relief":
			if relief.is_empty():
				return false
			var a: Dictionary = Game.army_by_id(int(relief.army))
			if a.is_empty() or relief_row(a).is_empty() or Beside.party(a).is_empty() or Game.battles.has(a.planet):
				relief = {}
				return false
			return true
		"rescue":
			return not Ambush.live().is_empty()
	return false


## The fight that waits for this ship's men beside another regiment: its row
## in Beside.FIGHTS, or the job their commander gave you (Contacts). {} = none.
static func relief_row(a: Dictionary) -> Dictionary:
	var reg := Beside.here(a)
	if reg != "":
		return Beside.row(reg)
	reg = Contacts.here(a)
	if reg != "":
		return Contacts.row(reg)
	if Soi.here(a):
		return Soi.row()
	return Emberwake.row() if Emberwake.here(a) else {}


## Does a fight on this world start in the hangar? Wherever the men who go
## come down from the ship. (A garrison of yours that is attacked is there
## already: it fights where it stands.)
static func lands(pid: String) -> bool:
	if String(Game.planets.get(pid, {}).get("owner", "")) != Game.REPUBLIC:
		return true
	var f := Game.field_squad(pid)
	return f.is_empty() or f.army.has("ship")


## A landing that can be fought as a mission with several jobs (Operation),
## and that you haven't asked for as an ordinary one: its kind, else "".
static func jobs() -> String:
	if waiting() != "ground" or bool(Game.ground_call.get("alone", false)):
		return ""
	return jobs_at(String(Game.ground_call.pid))


static func jobs_at(pid: String) -> String:
	return Operation.offer(pid) if not Operation.teams(pid).is_empty() else ""


## The craft that takes them: "shuttle" for a boarding party, "gunship" for
## the ground, "" when nothing waits. It has to be the one on the pad
## (Game.pad_craft): you bring it in at the hangar's craft terminal.
static func craft() -> String:
	match waiting():
		"":
			return ""
		"prize":
			return "shuttle"
	return "gunship"


## Is the craft it takes standing on the pad?
static func craft_ready() -> bool:
	return craft() == "" or craft() == Game.pad_craft


static func craft_name(which: String) -> String:
	return "Attack shuttle" if which == "shuttle" else "Gunship"


## Where they are going: the pick's heading.
static func where() -> String:
	match waiting():
		"outpost":
			return "Anaxes: the outpost"
		"prize":
			return "Boarding the %s" % String(Game.derelict_by_id(int(prize.id)).get("name", "ship"))
		"ground":
			var pid := String(Game.ground_call.pid)
			var op := jobs()
			return "%s: %s" % [Game.planets[pid].name, String(Operation.OPS[op].title if op != "" else Mission.KINDS[Mission.for_world(pid)].title)]
		"relief":
			return String(relief_row(Game.army_by_id(int(relief.army))).title)
		"rescue":
			return "Search and rescue: %s" % Ambush.world(Ambush.live())
	return ""


## What is known before they go, as stats, under that heading.
static func facts() -> Array:
	var out := []
	match waiting():
		"ground":
			var pid := String(Game.ground_call.pid)
			out.append("Hostiles: %s" % (str(hostiles(pid)) if Game.knows_ground(pid) else "Unknown"))
			var known := Mission.expected(pid)
			if known != "":
				out.append("Droids: alerted (%s)" % known)
			elif Game.hostile(Game.planets[pid].owner):
				out.append("Droids: not alerted")
			var air := FieldAir.told(pid)
			if air != "":
				out.append(air.trim_suffix("."))
		"relief":
			var f := relief_row(Game.army_by_id(int(relief.army)))
			out.append(String(f.card if f.has("card") else f.own.brief))
		"rescue":
			out.append("Ambushed: %s" % Ambush.names(Ambush.live()))
			out.append("Time left: %s" % Contacts.turns(Ambush.turns_left(Ambush.live())))
	return out


## As many as one detachment is up against there.
static func hostiles(pid: String) -> int:
	var n := 0
	for a in Game.enemies_at(pid):
		n += Game.army_size(a)
	return TeamSize.droids(n)


## The comlink's line, and the amber tag by the lift.
static func alert() -> String:
	match waiting():
		"outpost":
			return "Gunship ready: hangar"
		"prize":
			return "Boarding party: hangar"
		"ground":
			return "Ground mission: hangar"
		"relief":
			return "Relief mission: hangar"
		"rescue":
			return "Rescue mission: hangar"
	return ""


## The detachments you can send, the one already picked first: [{sq, army}].
static func teams() -> Array:
	var out := []
	match waiting():
		"outpost":
			var ship: Dictionary = Game.mixoo_ship()
			for sq in ship.get("squads", []):
				if not (sq.troopers as Array).is_empty() and not sq.get("spare", false):
					out.append({"sq": sq, "army": ship})
			# (the reserves go only when there is nobody else)
			if out.is_empty():
				for sq in ship.get("squads", []):
					if not (sq.troopers as Array).is_empty():
						out.append({"sq": sq, "army": ship})
		"prize":
			var d: Dictionary = Game.derelict_by_id(int(prize.id))
			for p in Game.prize_parties(String(d.pid)):
				var e := {"sq": p.squad, "army": p.army}
				if int(p.army.id) == int(prize.army) and String(p.squad.name) == String(prize.squad):
					out.push_front(e)
				else:
					out.append(e)
		"ground":
			# (The one that would go by itself first: your pick, or the best of them.)
			var pid := String(Game.ground_call.pid)
			var field := Game.field_squad(pid)
			var ours: bool = Game.planets[pid].owner == Game.REPUBLIC
			for e in Operation.teams(pid):
				if ours and not Game.army_by_id(int(e.army)).has("ship"):
					continue            # (the garrison: it doesn't go aboard up here)
				if not field.is_empty() and is_same(e.sq, field.squad):
					out.push_front({"sq": e.sq, "army": field.army})
				else:
					out.append({"sq": e.sq, "army": Game.army_by_id(int(e.army))})
		"relief":
			for e in relief_teams(Game.army_by_id(int(relief.army))):
				if int(e.army.id) == int(relief.get("from", -1)) and String(e.sq.name) == String(relief.get("squad", "")):
					out.push_front(e)
				else:
					out.append(e)
	return out


## This detachment is the one the pick opens on (you were just seeing to it on
## the detachment screen). Nothing changes when it isn't one that can go.
static func picked(army_id: int, squad_name: String) -> void:
	if not teams().any(func(e): return int(e.army.id) == army_id and String(e.sq.name) == squad_name):
		return
	match waiting():
		"prize":
			prize.army = army_id
			prize.squad = squad_name
		"ground":
			Game.landing_choice[String(Game.ground_call.pid)] = {"army": army_id, "squad": squad_name}
		"relief":
			relief["from"] = army_id
			relief["squad"] = squad_name


## Everyone fit aboard that ship, or aboard her fleet at that world, who can
## go down beside another regiment: the best of them first (Beside.party).
static func relief_teams(a: Dictionary) -> Array:
	var out := []
	for m in Game.fleet_members(a):
		if String(m.get("planet", "")) != String(a.get("planet", "")) or Game.in_transit(m):
			continue
		for sq in m.get("squads", []):
			if Game.team_worth(sq) > 0:
				out.append({"sq": sq, "army": m})
	out.sort_custom(func(x, y): return Game.team_worth(x.sq) > Game.team_worth(y.sq))
	return out


## More than one way to go: another detachment, or men in the reserves you
## could take along.
static func choice() -> bool:
	var all := teams()
	return all.size() > 1 or all.any(func(e): return TeamSize.room(e.sq) > 0) \
		and Game.mixoo_ship().get("squads", []).any(func(sq): return sq.get("spare", false) and not (sq.troopers as Array).is_empty())


## How many of a detachment there's room for on what's waiting: TeamSize, or a
## boarding party (Game.prize_room).
static func room() -> int:
	match waiting():
		"prize":
			return Game.prize_room(String(Game.derelict_by_id(int(prize.id)).get("deck", "frigate")))
		"ground":
			return seats(String(Game.ground_call.pid), [Mission.for_world(String(Game.ground_call.pid))])
		"relief":
			var f := relief_row(Game.army_by_id(int(relief.army)))
			return mini(TeamSize.limit(), TeamSize.MOST - (f.men as Array).size() - Cast.along(String(f.along)).size())
	return TeamSize.limit()


## How many of yours go down on a landing there: men of another regiment who
## come along (Contacts.help) take places. kinds: the missions it is made of.
static func seats(pid: String, kinds: Array) -> int:
	return mini(TeamSize.limit(), TeamSize.MOST - (Contacts.help(pid, kinds).get("men", []) as Array).size())


## Who rides in her bay for a detachment: its leader first (he is the one who
## waves the others aboard, whoever he is), then the rest, most senior first.
## The wounded stay aboard: if its leader is one of them, the next man leads.
static func riders(sq: Dictionary) -> Array:
	var men: Array = (sq.troopers as Array).filter(func(t): return Works.fit(t))
	men.sort_custom(TeamSize.before)
	# (As many as there's room for: the rest of a bigger one wait aboard.)
	men = men.slice(0, room())
	var boss: Dictionary = Game.leader_of(sq)
	for i in men.size():
		if is_same(men[i], boss):
			men.remove_at(i)
			men.push_front(boss)
			break
	return men
