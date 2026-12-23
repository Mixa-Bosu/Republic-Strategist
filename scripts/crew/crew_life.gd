class_name CrewLife
extends RefCounted
## Who walks where aboard the Mixoo-1 and how (v0.63). Casper, Dec 22: "the
## clones are NPC's and walk around by themselves to different rooms to do
## different things, some stay in certain areas", and of the first test: "I
## dont like how the clones are in sync when they walk doesnt feel natural".
## So each has a walk of his own, a pace of his own and his own ways of
## standing about. CrewWalk moves them; this is only what they're like.

## The walks of tools/bake_walks.gd: metres a second his feet cover at the
## clip's own speed, and how long one round of it lasts (two steps).
const GAITS := {
	"easy": [1.28, 1.08], "march": [1.41, 1.04], "stroll": [1.1, 1.2], "slouch": [1.04, 1.18],
	"jaunty": [1.31, 1.0], "heavy": [1.09, 1.22], "prowl": [1.24, 1.1], "officer": [1.12, 1.16],
	"pad": [1.11, 1.14], "carry": [1.09, 1.1], "waddle": [1.02, 1.04], "stiff": [1.27, 1.06],
	"bounce": [1.32, 0.96], "swagger": [1.08, 1.24], "plain": [1.21, 1.1], "tired": [0.9, 1.3],
}
const HURT_WALK := "hurt/walk"
const HURT_GAIT := [0.85, 1.6]

## gait, pace (m/s), the ways he stands, how much each room draws him, and
## how long he stays (seconds). To the hangar, the reactor and the cockpit
## they ride the lift (v0.66). Chime (the table) and Hunker (the cockpit)
## aren't here: they keep to their posts. `watch`: he stands watch at his post,
## with his rifle (CrewRifle; Soi since v0.80.1, Cider before him).
const MEN := {
	"minks": {"gait": "officer", "pace": 1.12, "stands": ["walk/at_ease", "walk/folded", "gest/idle_neutral", "walk/chin"],
		"rooms": {"war": 6.0, "mess": 1.0, "bunk": 0.7, "hangar": 0.5, "cockpit": 0.4}, "stay": [90.0, 200.0], "wakeful": true},
	"vale": {"gait": "stiff", "pace": 1.24, "stands": ["walk/at_ease", "walk/reading", "melee/idle"],
		"rooms": {"war": 1.0}, "stay": [150.0, 300.0]},
	"tessek": {"gait": "stroll", "pace": 1.1, "stands": ["unarmed_idle", "melee/look", "gest/weight_shift", "walk/belt"],
		"rooms": {"war": 4.0, "mess": 2.0, "bunk": 1.0, "med": 0.4, "cockpit": 0.8, "hangar": 1.2}, "jobs": ["guitar", "stretch"], "stay": [60.0, 150.0], "watch": true},
	"uro": {"gait": "march", "pace": 1.4, "stands": ["walk/reading", "melee/look2", "walk/at_ease", "walk/hips"],
		"rooms": {"bunk": 1.0, "lock": 1.0, "med": 1.0, "mess": 1.0, "hangar": 1.0, "cockpit": 1.0, "war": 1.4}, "stay": [35.0, 80.0], "rounds": true, "wakeful": true},
	"pike": {"gait": "pad", "pace": 1.12, "stands": ["walk/reading", "gest/idle_neutral", "melee/idle", "walk/chin"],
		"rooms": {"med": 5.0, "mess": 2.0, "war": 0.5}, "stay": [70.0, 160.0]},
	"sully": {"gait": "jaunty", "pace": 1.3, "stands": ["gest/idle_happy2", "melee/look", "unarmed_idle", "walk/hips"],
		"rooms": {}, "stay": [70.0, 160.0], "follows": "pike"},
	"rook": {"gait": "prowl", "pace": 1.24, "stands": ["walk/folded", "gest/weight_shift", "melee/look2", "walk/belt"],
		"rooms": {"lock": 4.0, "war": 1.0, "bunk": 1.0, "mess": 0.8, "hangar": 0.6}, "jobs": ["push_ups", "jacks"], "stay": [90.0, 200.0]},
	"crowe": {"gait": "slouch", "pace": 1.04, "stands": ["gest/idle_neutral", "walk/folded", "melee/look", "walk/belt"],
		"rooms": {"lock": 3.0, "bunk": 1.5, "mess": 1.5, "hangar": 0.8}, "jobs": ["push_ups", "guitar", "haul"], "stay": [80.0, 180.0]},
	"finch": {"gait": "bounce", "pace": 1.34, "stands": ["gest/idle_happy2", "unarmed_idle", "melee/idle", "walk/hips"],
		"rooms": {"lock": 2.0, "war": 1.5, "mess": 1.5, "bunk": 1.0, "hangar": 1.0, "cockpit": 0.8}, "jobs": ["dance", "push_ups", "jacks", "haul"], "stay": [40.0, 110.0]},
	"looker": {"gait": "swagger", "pace": 1.06, "stands": ["walk/hips", "melee/look2", "walk/belt", "walk/chin"],
		"rooms": {"lock": 2.5, "hangar": 2.0, "war": 1.2, "mess": 1.0, "med": 0.4}, "jobs": ["wipe", "stretch", "haul"], "stay": [70.0, 170.0]},
	"starrs": {"gait": "easy", "pace": 1.28, "stands": ["walk/folded", "melee/idle", "gest/weight_shift", "walk/chin"],
		"rooms": {"mess": 2.5, "bunk": 2.0, "war": 2.0, "reactor": 0.8, "hangar": 0.8, "cockpit": 0.4}, "jobs": ["hammer", "guitar", "sweep"], "stay": [70.0, 170.0]},
	"halves": {"gait": "plain", "pace": 1.2, "stands": ["melee/look", "gest/idle_neutral", "unarmed_idle", "walk/folded"],
		"rooms": {"bunk": 3.0, "lock": 1.0, "mess": 1.5}, "jobs": ["sweep", "jacks", "push_ups"], "stay": [80.0, 180.0]},
	"dumpling": {"gait": "waddle", "pace": 0.98, "stands": ["gest/idle_happy2", "gest/weight_shift", "gest/idle_neutral", "walk/belt"],
		"rooms": {"mess": 5.0, "bunk": 1.5}, "jobs": ["sweep", "dance", "stretch"], "stay": [100.0, 220.0]},
	"torque": {"gait": "heavy", "pace": 1.08, "stands": ["unarmed_idle", "walk/reading", "gest/weight_shift", "walk/chin"],
		"rooms": {"hangar": 5.0, "reactor": 1.5, "bunk": 0.8, "mess": 0.6}, "jobs": ["fix", "hammer", "haul", "wipe"], "stay": [50.0, 120.0]},
	"plasma": {"gait": "tired", "pace": 0.92, "stands": ["gest/idle_neutral", "melee/look2", "unarmed_idle", "walk/hips"],
		"rooms": {"reactor": 4.0, "hangar": 0.6, "bunk": 0.8, "med": 0.5, "mess": 0.6}, "jobs": ["fix", "wipe"], "stay": [50.0, 130.0]},
}

## The two piles of crates in the hangar, one of them by the gunship's door.
const PILES := ["the crates", "the crates by the gunship"]

## How a man stands while he talks to somebody or listens (Casper: "it makes
## more sense for them to just stand normally talking"). Nobody has
## gest/idle_happy any more: it swings its arms every three seconds and looks
## like a dance.
const CALM := ["unarmed_idle", "gest/idle_neutral", "gest/weight_shift", "walk/at_ease", "walk/hips", "walk/belt", "walk/folded"]

## At most this many of the hub's clones are walking at once.
const WALKERS := 3


## What he'd get on with there (CrewJob), if anything.
static func jobs_at(life: Dictionary, place: Dictionary) -> Array:
	return (life.get("jobs", []) as Array).filter(func(j): return j in place.get("jobs", []))


## Every place a clone can go: {name, room, deck, at, face, kind}. kind is
## how he is there: "stand", "lean" (his back to a wall), "sit" (a bunk) or
## "eat" (a mess bench), "bunk" and "cot" to lie down in (CrewRest). Some have work to do (`jobs`, and `work`: what he
## faces while he does it), and nobody goes there but to do it. Most of the
## seats and the reactor's places come from the rooms themselves (info.stops).
static func places(hub: Dictionary, decks: Dictionary) -> Array:
	var out := []
	var y := RoomDressing.DAIS_H
	for e in [
			["window left", Vector3(-1.7, 0, -7.0), Vector3(-1.9, 0, -12)],
			["window right", Vector3(1.4, 0, -7.05), Vector3(1.9, 0, -12)],
			["crew bank", Vector3(-6.75, 0, 0.75), Vector3(-9, 0, 0.75)],
			["far console", Vector3(5.0, 0, -5.25), Vector3(6.3, 0, -6.6)],
			["targeting", Vector3(6.75, 0, 0.6), Vector3(9, 0, 0.6)],
			["back racks", Vector3(3.78, 0, 6.26), Vector3(5.0, 0, 7.5)],
			["by the crew bank", Vector3(-6.3, 0, -1.4), Vector3(0, 0, -1.0)],
			["table right", Vector3(1.42, y, 0.95), Vector3.ZERO],
			["table left", Vector3(-1.6, y, 0.6), Vector3.ZERO],
			["table far", Vector3(0.3, y, -1.72), Vector3.ZERO]]:
		out.append({"name": e[0], "room": "war", "deck": "hub", "at": e[1], "face": e[2], "kind": "console" if e[0] in ["crew bank", "far console", "targeting"] else "stand"})
	# The rooms off the corridor, in their own frame (x along, z out).
	for e in [
			["cards by the bunks", "bunk", 0.05, 12.15, -1.5, 12.6, "stand"],
			["cards by the shelf", "bunk", -1.0, 11.55, -1.5, 12.6, "stand"],
			["cards far side", "bunk", -2.45, 11.7, -1.5, 12.6, "stand"],
			["the bunk lockers", "bunk", -3.3, 11.3, -3.13, 10.2, "stand"],
			["the far bench", "bunk", -4.33, 12.15, -5.35, 12.75, "stand"],
			["behind the far bench", "bunk", -6.53, 13.22, -5.35, 12.75, "stand"],
			["the bunk by the post", "bunk", -5.1, RoomDressing.BUNK_Z.x + 0.98, -5.1, 13.0, "sit"],
			["the back bunks", "bunk", -4.3, RoomDressing.BUNK_Z.y - 0.98, -4.3, 12.0, "sit"],
			["the mirror", "lock", 5.55, 11.7, 7.0, 11.9, "stand"],
			["the open lockers", "lock", 5.45, 14.08, 6.6, 14.5, "stand"],
			["the bacta tank", "med", 3.95, 19.45, 4.75, 20.6, "stand"],
			["the second bed", "med", 0.5, 18.6, 0.8, 19.7, "stand"],
			["the foot of the bed", "med", 2.65, 19.5, 1.6, 19.65, "stand"],
			["the near bed's end", "med", 2.35, 18.6, 1.3, 19.65, "stand"],
			["the medicine shelf", "med", 4.1, 18.0, 5.6, 18.4, "stand"],
			["the medbay desk", "med", 3.2, 16.9, 4.6, 16.4, "stand"]]:
		out.append({"name": e[0], "room": e[1], "deck": "hub", "at": annex(float(e[2]), float(e[3])),
			"face": annex(float(e[4]), float(e[5])), "kind": e[6]})
	for e in [
			["the deck by the lockers", "bunk", annex(-0.4, 10.98), annex(-1.8, 10.98), ["push_ups", "jacks", "stretch"]],
			["the guitar", "bunk", annex(0.13, 13.95), annex(0.65, 14.2), ["guitar"], annex(-1.8, 12.3)],
			["the deck by the bench", "lock", annex(5.8, 12.05), annex(5.8, 10.5), ["push_ups", "jacks", "stretch", "dance"]],
			["the broom", "mess", mess(-3.55, 13.0), mess(-4.6, 13.0), ["sweep"], mess(2.0, 13.0)],
			["the back of the mess", "mess", mess(-1.0, 16.95), mess(-1.0, 14.0), ["dance", "stretch"]]]:
		out.append({"name": e[0], "room": e[1], "deck": "hub", "at": e[2], "face": e[3], "kind": "stand", "jobs": e[4], "work": e[5] if e.size() > 5 else e[3]})
	for b in hub.get("beds", []):
		out.append({"name": "bed %d" % out.size(), "room": b.room, "deck": "hub", "at": b.at, "face": b.face, "kind": "bunk" if b.room == "bunk" else "cot",
			"bed": b.bed, "hat": b.hat, "pack": b.pack})
	for s in hub.get("stops", []):
		out.append({"name": "mess %d" % out.size(), "room": "mess", "deck": "hub", "at": s.at, "face": s.face, "kind": "eat" if s.kind == "eat" else "stand"})
	var hangar: Dictionary = decks.get("hangar", {})
	if not hangar.is_empty():
		var hy := float(hangar.y)
		var back := ShipDecks.HG_BACK
		for s in hangar.get("stops", []):
			out.append({"name": "reactor %d" % out.size(), "room": "reactor", "deck": "hangar", "at": s.at, "face": s.face, "kind": "console" if s.kind == "console" else "stand"})
			if s.kind == "work":
				out[-1].merge({"jobs": ["fix"], "work": s.face})
		for e in [
				["under the gunship", Vector3(0.82, hy, -1.9), Vector3(-1.5, hy, -1.9), ["fix"]],
				["the gunship's side", Vector3(-4.0, hy, -1.4), Vector3(-1.5, hy, -1.4), ["fix"]],
				["the end of the fuel cart", Vector3(3.1, hy, -2.33), Vector3(3.1, hy, -3.5), ["hammer"]],
				["the gunship's cheek", Vector3(0.75, hy, -7.9), Vector3(-1.5, hy, -7.9), ["wipe"]],
				["the workbench", Vector3(-14.95, hy, 3.4), Vector3(-16.0, hy, 3.4), ["fix"]],
				[PILES[0], Vector3(11.85, hy, 0.1), Vector3(13.0, hy, 0.1), ["haul"]],
				[PILES[1], Vector3(1.29, hy, -3.95), Vector3(0.0, hy, -3.95), ["haul"]]]:
			out.append({"name": e[0], "room": "hangar", "deck": "hangar", "at": e[1], "face": e[2], "kind": "stand", "jobs": e[3], "work": e[2]})
		for e in [
				["gunship nose", Vector3(-1.5, hy, -11.6), Vector3(-1.5, hy, -8)],
				["gunship door", Vector3(-4.75, hy, -4.5), Vector3(-2, hy, -4.5)],
				["tool cart", Vector3(3.1, hy, -1.75), Vector3(3.1, hy, -3.5)],
				["crates", Vector3(14.6, hy, 1.0), Vector3(16.2, hy, 1.0)],
				["hangar console", Vector3(2.3, hy, back - 1.9), Vector3(2.3, hy, back - 0.7)],
				["hangar mouth", Vector3(4.2, hy, ShipDecks.HG_FRONT + 3.6), Vector3(3.0, hy, ShipDecks.HG_FRONT - 3.0)],
				["the fuel tank", Vector3(12.9, hy, -18.2), Vector3(15.2, hy, -18.6)],
				["the containers", Vector3(-12.6, hy, -25.6), Vector3(-15.0, hy, -26.2)],
				# (and beside each, for whoever comes to talk)
				["by the nose", Vector3(0.1, hy, -11.9), Vector3(-1.2, hy, -8)],
				["by the door", Vector3(-5.0, hy, -2.9), Vector3(-2, hy, -3.4)],
				["by the tool cart", Vector3(1.7, hy, -1.3), Vector3(3.0, hy, -3.2)],
				["by the crates", Vector3(14.3, hy, 2.4), Vector3(16.2, hy, 1.4)],
				["by the console", Vector3(3.8, hy, back - 2.3), Vector3(2.6, hy, back - 0.7)],
				["by the mouth", Vector3(5.7, hy, ShipDecks.HG_FRONT + 4.0), Vector3(4.4, hy, ShipDecks.HG_FRONT - 3.0)],
				["by the fuel tank", Vector3(12.6, hy, -16.7), Vector3(15.2, hy, -18.0)]]:
			out.append({"name": e[0], "room": "hangar", "deck": "hangar", "at": e[1], "face": e[2], "kind": "console" if e[0] == "hangar console" else "stand"})
	var cockpit: Dictionary = decks.get("cockpit", {})
	if not cockpit.is_empty():
		# (nobody sits in the co-pilot's seat)
		var cy := float(cockpit.y)
		for e in [
				["behind Hunker", Vector3(-0.72, cy, -0.62), Vector3(-0.72, cy, -4.0)],
				["behind the empty seat", Vector3(0.78, cy, -0.62), Vector3(0.78, cy, -4.0)],
				["the nav station", Vector3(-1.32, cy, 0.62), Vector3(-2.2, cy, 0.62)],
				["the systems panel", Vector3(1.32, cy, 0.62), Vector3(2.2, cy, 0.62)]]:
			out.append({"name": e[0], "room": "cockpit", "deck": "cockpit", "at": e[1], "face": e[2], "kind": "console" if String(e[0]).begins_with("the ") else "stand"})
	return out


## A point in the corridor's rooms: `x` along its wall, `z` out from the
## middle of the war room.
static func annex(x: float, z: float) -> Vector3:
	return RoomDressing.wall_along(RoomDressing.SIDE_WALL) * x + RoomDressing.wall_out(RoomDressing.SIDE_WALL) * z


## And one in the mess hall, the same way.
static func mess(x: float, z: float) -> Vector3:
	return RoomDressing.wall_along(RoomDressing.MESS_WALL) * x + RoomDressing.wall_out(RoomDressing.MESS_WALL) * z


static func deck_of(where: String) -> String:
	return {"cockpit": "cockpit", "hangar": "hangar", "reactor": "hangar"}.get(where, "hub")


## Which room a point is in: "war", "hall", "bunk", "lock", "med", "mess",
## "hangar", "reactor" or "cockpit".
static func room_at(p: Vector3) -> String:
	if p.y > 20.0:
		return "cockpit"
	if p.y < -20.0:
		return "reactor" if p.z > ShipDecks.HG_BACK else "hangar"
	var out := p.dot(RoomDressing.wall_out(RoomDressing.SIDE_WALL))
	if out > RoomDressing.HALL_END:
		return "med"
	if out > RoomDressing.RADIUS:
		var x := p.dot(RoomDressing.wall_along(RoomDressing.SIDE_WALL))
		if x < RoomDressing.HALL_X.x:
			return "bunk"
		return "lock" if x > RoomDressing.HALL_X.y else "hall"
	if p.dot(RoomDressing.wall_out(RoomDressing.MESS_WALL)) > RoomDressing.RADIUS:
		return "mess"
	return "war"
