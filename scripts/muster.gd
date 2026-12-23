class_name Muster
extends RefCounted
## A ground mission that waits for you at the gunship (Casper, Dec 22: "go to
## the hangar to get the squad ready. This is where you can select the
## squad/detachment to go on the next ground mission"). Two things wait
## there: the first mission, straight after the Bastion is lost, and a
## boarding party you have called for from the prize screen.

## A boarding party called to the hangar: {id (the ship adrift), army,
## squad (the detachment the card had picked)}. Not saved: it is a button you
## pressed a minute ago.
static var prize := {}

## What the cockpit says when you send a boarding party (a draft: Casper
## writes the crew's words. His ask: "make mention that we blasted or hacked
## its blaster doors open so the LAAT can enter"; v0.130: it is the attack
## shuttle that takes a boarding party, so he says "shuttle").
const BOARD_CALL := "We've shot her hangar's blast doors open, sir: a shuttle can fly straight in. Your boarding party's wanted in the hangar."


## What waits: "outpost", "prize" or "".
static func waiting() -> String:
	if Game.phase == "tutorial" and Prologue.step() == "outpost":
		return "outpost"
	if not prize.is_empty():
		var d: Dictionary = Game.derelict_by_id(int(prize.id))
		if d.is_empty() or Game.prize_problem(d) != "":
			prize = {}
		else:
			return "prize"
	return ""


## Where they are going: the pick's heading.
static func where() -> String:
	match waiting():
		"outpost":
			return "Anaxes: the outpost"
		"prize":
			return "Boarding the %s" % String(Game.derelict_by_id(int(prize.id)).get("name", "ship"))
	return ""


## The comlink's line, and the amber tag by the lift.
static func alert() -> String:
	match waiting():
		"outpost":
			return "Gunship ready: hangar"
		"prize":
			return "Boarding party: hangar"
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
	return Game.prize_room(String(Game.derelict_by_id(int(prize.id)).get("deck", "frigate"))) if waiting() == "prize" else TeamSize.limit()


## Who rides in her bay for a detachment: its leader first (he is the one
## who waves the others aboard, whoever he is: Casper, "my squad leader will
## do what soi does"), then the rest, most senior first. The wounded stay
## aboard: if its leader is one of them, the next man leads.
static func riders(sq: Dictionary) -> Array:
	var men: Array = (sq.troopers as Array).filter(func(t): return not t.get("wounded", false))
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
