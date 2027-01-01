class_name CrewLife
extends RefCounted
## Who walks where aboard the Mixoo-1 and how. Each has a walk of his own, a
## pace of his own and his own ways of standing about, so that they don't walk in
## sync. CrewWalk moves them; this is only what they're like.

## The walks of tools/bake_walks.gd: metres a second his feet cover at the
## clip's own speed, and how long one round of it lasts (two steps).
const GAITS := {
	"easy": [1.28, 1.08], "march": [1.41, 1.04], "stroll": [1.1, 1.2], "slouch": [1.04, 1.18],
	"jaunty": [1.31, 1.0], "heavy": [1.09, 1.22], "prowl": [1.24, 1.1], "officer": [1.12, 1.16],
	"pad": [1.11, 1.14], "carry": [1.09, 1.1], "waddle": [1.02, 1.04], "stiff": [1.27, 1.06],
	"bounce": [1.32, 0.96], "swagger": [1.08, 1.24], "plain": [1.21, 1.1], "tired": [0.9, 1.3],
	"sore": [0.68, 1.42], "limp": [0.73, 1.36],
}
## The runs of assets/anims/run.res (tools/bake_free.gd), each off another real
## person: metres a second his boots cover at the clip's own speed, how long one
## round of it lasts (two steps), and when in it his left boot lands and leaves
## the deck, and his right (0 to 1). "<name>_gun" is the same with a rifle in
## both hands.
const RUNS := {
	"neat": [3.58, 0.73, 0.00, 0.27, 0.55, 0.77], "steady": [3.93, 0.73, 0.00, 0.27, 0.50, 0.73], "long": [3.68, 0.80, 0.00, 0.29, 0.50, 0.79],
	"easy": [3.11, 0.83, 0.00, 0.28, 0.52, 0.80], "spring": [3.29, 0.83, 0.00, 0.28, 0.48, 0.76], "light": [2.98, 0.80, 0.00, 0.29, 0.58, 0.75],
	"lumber": [2.54, 0.87, 0.00, 0.58, 0.46, 0.04], "low": [4.14, 0.60, 0.00, 0.33, 0.50, 0.83], "dash": [4.49, 0.63, 0.00, 0.32, 0.53, 0.74],
	"pump": [4.33, 0.63, 0.00, 0.32, 0.47, 0.84], "tight": [2.99, 0.77, 0.00, 0.26, 0.43, 0.74], "wary": [3.12, 0.80, 0.00, 0.29, 0.50, 0.75],
	"loose": [2.76, 0.53, 0.00, 0.44, 0.44, 0.94], "roll": [3.24, 0.67, 0.00, 0.25, 0.60, 0.75], "jog": [3.04, 0.73, 0.00, 0.23, 0.55, 0.77],
	"across": [3.12, 0.73, 0.00, 0.41, 0.50, 0.86], "hurry": [2.61, 0.63, 0.00, 0.53, 0.53, 0.05], "stiff": [2.63, 0.53, 0.00, 0.50, 0.44, 0.00],
	"eager": [2.67, 0.67, 0.00, 0.30, 0.45, 0.80], "drive": [4.49, 0.60, 0.00, 0.28, 0.44, 0.78], "brake": [2.72, 0.60, 0.00, 0.44, 0.61, 0.06],
	# (firing as he runs: scripts/battle/run_fire.gd)
	"fire": [4.30, 0.583, 0.843, 0.179, 0.343, 0.679],
}
## Who runs how. They all run as people run who mean it, off the clips that look
## like it, and what's each man's own is small, enough that they don't all run
## the same. Not "low", "dash" and "jog" (bent double), nor "lumber", "stiff",
## "hurry", "loose" and "eager" (a walk with swinging arms). ("pump" is a bent
## one too, but crew_run.gd stands everybody up in his run. Rook has it, and only
## you have "drive".)
## `run` is the clip, `pace` how fast next to the others, `step` his steps next
## to the clip's (more: quicker and shorter ones). The rest is his own on top
## of it (scripts/crew/crew_run.gd), in degrees unless it says otherwise:
## lean (forward, on top of the little that everybody has), sit (metres lower),
## swing (of his arms, times), elbows (out), fold (more bent), fists (how shut
## his hands are, 0 to 1), reach (his arms further ahead), twist and roll (of
## his shoulders), bounce (times), lift (his boots, times), wide (metres), bob
## and chin (of his head; chin down is more), limp (0 to 1, below 0 the right
## leg), port (his rifle higher), heavy (how his boots sound, -1 to 1).
const RUNNERS := {
	# upright and exact, nothing moves that needn't
	"minks": {"run": "neat", "lean": 2.0, "swing": 1.1, "chin": -1.0, "port": 4.0},
	# steady: he could go on like this all day
	"uro": {"run": "steady", "bounce": 0.9, "heavy": 0.2},
	# quick, and into it
	"rook": {"run": "pump", "pace": 1.04, "step": 0.95, "lean": 3.0, "swing": 0.85, "chin": 1.0, "heavy": -0.4, "port": -8.0},
	# (Soi) he has somewhere to be: long legs
	"tessek": {"run": "long", "pace": 1.03, "step": 1.04, "swing": 1.1, "lean": 1.0},
	# (Cider) short steps, his arms close to him
	"pike": {"run": "tight", "pace": 0.98, "step": 1.05, "swing": 0.95, "elbows": -2.0, "fold": -12.0, "chin": 2.0, "lean": 1.0, "heavy": -0.3},
	# (Marker) light on his feet
	"sully": {"run": "light", "pace": 1.02, "bounce": 1.12, "lift": 1.1, "chin": -2.0, "heavy": -0.9, "port": 6.0},
	# loose: his arms go a little further than they need to
	"halves": {"run": "easy", "pace": 0.98, "step": 0.97, "swing": 1.15, "fold": -12.0, "elbows": 5.0, "roll": 1.5, "bob": 1.0, "lift": 1.05},
	# a lot of him: wide elbows, his shoulders roll
	"dumpling": {"run": "roll", "pace": 0.95, "step": 0.98, "elbows": 9.0, "roll": 2.5, "wide": 0.02, "chin": 1.0, "heavy": 1.0},
	# (Bell) off his shoulders
	"torque": {"run": "across", "pace": 0.98, "elbows": 7.0, "roll": 2.0, "twist": 3.0, "heavy": 0.6},
	"chime": {"run": "light", "pace": 1.04, "step": 1.05, "lean": 2.0, "swing": 1.1, "chin": -2.0, "heavy": -0.4},
	# (mostly with a box in his arms)
	"vale": {"run": "wary", "step": 1.05, "fold": 8.0, "elbows": 2.0, "swing": 0.95, "chin": -2.0},
	"hunker": {"run": "steady", "elbows": 6.0, "heavy": 0.4, "roll": 2.0},
	# he's tired, and has been for years
	"plasma": {"run": "wary", "pace": 0.96, "lean": 2.0, "fold": -10.0, "swing": 0.95, "chin": 3.0, "bob": 1.0, "heavy": 0.4},
	"finch": {"run": "spring", "pace": 1.05, "step": 1.03, "bounce": 1.05, "lift": 1.05, "elbows": 4.0, "bob": 1.0, "heavy": -0.5},
	# long easy strides, his chin up
	"looker": {"run": "long", "step": 0.96, "elbows": 4.0, "chin": -2.0, "bounce": 0.95},
	"crowe": {"run": "easy", "pace": 0.97, "lean": 3.0, "chin": 2.0, "elbows": 3.0, "fold": -6.0, "swing": 0.95, "roll": 1.0, "heavy": 0.3},
	"starrs": {"run": "steady", "step": 1.05, "fold": 4.0, "lean": 1.0},
	# older than they are, and a knee that knows it
	"jorgensen": {"run": "across", "pace": 0.94, "step": 1.04, "fold": 6.0, "elbows": 4.0, "lean": 2.0, "limp": -0.25, "heavy": 0.5, "port": 3.0},
	"you": {"run": "drive", "pace": 1.03, "step": 0.97, "lean": -1.0, "swing": 1.1, "fold": -6.0, "chin": -1.0},
}
## Somebody who isn't one of those has one of these, always the same.
const ANYBODY := ["steady", "easy", "roll", "long", "wary", "drive", "across", "tight", "light", "spring", "neat"]
## The wounded walk one of these two ways, always the same one: a hand pressed
## to his ribs, or careful of a leg. (The pack's own sway their arms everywhere.)
const HURT_WALKS := ["sore", "limp"]
const HURT_STANDS := {"sore": "walk/guarding", "limp": "walk/favouring"}

## gait, pace (m/s), the ways he stands, how much each room draws him, and
## how long he stays (seconds). To the hangar, the reactor and the cockpit
## they ride the lift. Chime (the table) and Hunker (the cockpit) aren't here:
## they keep to their posts. `watch`: he stands watch at his post, with his
## rifle (CrewRifle; that's Soi).
const MEN := {
	"minks": {"gait": "officer", "pace": 1.12, "stands": ["walk/at_ease", "walk/folded", "gest/idle_neutral", "walk/chin"],
		"rooms": {"war": 6.0, "mess": 1.0, "bunk": 0.7, "hangar": 0.5, "cockpit": 0.4}, "stay": [90.0, 200.0], "wakeful": true},
	"vale": {"gait": "stiff", "pace": 1.24, "stands": ["walk/at_ease", "walk/reading", "melee/idle"],
		"rooms": {"war": 1.0}, "stay": [150.0, 300.0]},
	"tessek": {"gait": "stroll", "pace": 1.1, "stands": ["unarmed_idle", "melee/look", "gest/weight_shift", "walk/belt"],
		"rooms": {"war": 4.0, "mess": 2.0, "bunk": 1.0, "med": 0.4, "cockpit": 0.8, "hangar": 1.2}, "jobs": ["guitar", "stretch"], "stay": [60.0, 150.0], "watch": true},
	"uro": {"gait": "march", "pace": 1.4, "stands": ["walk/reading", "melee/look2", "walk/at_ease", "walk/hips"],
		"rooms": {"bunk": 1.0, "lock": 1.0, "med": 1.0, "mess": 1.0, "hangar": 1.0, "range": 1.0, "cockpit": 1.0, "war": 1.4}, "stay": [35.0, 80.0], "rounds": true, "wakeful": true},
	"pike": {"gait": "pad", "pace": 1.12, "stands": ["walk/reading", "gest/idle_neutral", "melee/idle", "walk/chin"],
		"rooms": {"med": 5.0, "mess": 2.0, "war": 0.5, "range": 1.0}, "jobs": ["shoot"], "stay": [70.0, 160.0]},
	"sully": {"gait": "jaunty", "pace": 1.3, "stands": ["gest/idle_happy2", "melee/look", "unarmed_idle", "walk/hips"],
		"rooms": {}, "jobs": ["shoot"], "stay": [70.0, 160.0], "follows": "pike"},
	"rook": {"gait": "prowl", "pace": 1.24, "stands": ["walk/folded", "gest/weight_shift", "melee/look2", "walk/belt"],
		"rooms": {"lock": 4.0, "war": 1.0, "bunk": 1.0, "mess": 0.8, "hangar": 0.6, "range": 2.0}, "jobs": ["push_ups", "jacks", "shoot"], "stay": [90.0, 200.0]},
	"crowe": {"gait": "slouch", "pace": 1.04, "stands": ["gest/idle_neutral", "walk/folded", "melee/look", "walk/belt"],
		"rooms": {"lock": 3.0, "bunk": 1.5, "mess": 1.5, "hangar": 0.8, "range": 1.0}, "jobs": ["push_ups", "guitar", "haul", "shoot"], "stay": [80.0, 180.0]},
	"finch": {"gait": "bounce", "pace": 1.34, "stands": ["gest/idle_happy2", "unarmed_idle", "melee/idle", "walk/hips"],
		"rooms": {"lock": 2.0, "war": 1.5, "mess": 1.5, "bunk": 1.0, "hangar": 1.0, "cockpit": 0.8, "range": 1.2}, "jobs": ["dance", "push_ups", "jacks", "haul", "shoot"], "stay": [40.0, 110.0]},
	"looker": {"gait": "swagger", "pace": 1.06, "stands": ["walk/hips", "melee/look2", "walk/belt", "walk/chin"],
		"rooms": {"lock": 2.5, "hangar": 2.0, "war": 1.2, "mess": 1.0, "med": 0.4, "range": 1.4}, "jobs": ["wipe", "stretch", "haul", "shoot"], "stay": [70.0, 170.0]},
	"starrs": {"gait": "easy", "pace": 1.28, "stands": ["walk/folded", "melee/idle", "gest/weight_shift", "walk/chin"],
		"rooms": {"mess": 2.5, "bunk": 2.0, "war": 2.0, "reactor": 0.8, "hangar": 0.8, "cockpit": 0.4}, "jobs": ["hammer", "guitar", "sweep"], "stay": [70.0, 170.0]},
	"halves": {"gait": "plain", "pace": 1.2, "stands": ["melee/look", "gest/idle_neutral", "unarmed_idle", "walk/folded"],
		"rooms": {"bunk": 3.0, "lock": 1.0, "mess": 1.5, "range": 0.7}, "jobs": ["sweep", "jacks", "push_ups", "shoot"], "stay": [80.0, 180.0]},
	"dumpling": {"gait": "waddle", "pace": 0.98, "stands": ["gest/idle_happy2", "gest/weight_shift", "gest/idle_neutral", "walk/belt"],
		"rooms": {"mess": 5.0, "bunk": 1.5, "range": 0.7}, "jobs": ["sweep", "dance", "stretch", "shoot"], "stay": [100.0, 220.0]},
	"torque": {"gait": "heavy", "pace": 1.08, "stands": ["unarmed_idle", "walk/reading", "gest/weight_shift", "walk/chin"],
		"rooms": {"hangar": 5.0, "reactor": 1.5, "bunk": 0.8, "mess": 0.6}, "jobs": ["fix", "hammer", "haul", "wipe"], "stay": [50.0, 120.0]},
	"plasma": {"gait": "tired", "pace": 0.92, "stands": ["gest/idle_neutral", "melee/look2", "unarmed_idle", "walk/hips"],
		"rooms": {"reactor": 4.0, "hangar": 0.6, "bunk": 0.8, "med": 0.5, "mess": 0.6}, "jobs": ["fix", "wipe"], "stay": [50.0, 130.0]},
}

## The two piles of crates in the hangar, one of them by the gunship's door.
const PILES := ["the crates", "the crates by the gunship"]
## The gunship's flank as whoever wipes it has it before him: how many metres
## ahead of him its skin is, x to his left and u over 1.25 m up: the factors of
## 1, x, u, x*x, x*u and u*u.
const FLANK := [0.518, -0.09, 0.52, 0.23, -0.537, 0.426]

## How a man stands while he talks to somebody or listens. Not gest/idle_happy:
## it swings its arms every three seconds and looks like a dance. (And not with
## his hands behind his back: he has none to talk with then, and stands there
## for a whole chat like a post.)
const CALM := ["unarmed_idle", "gest/idle_neutral", "gest/weight_shift", "walk/hips", "walk/belt", "walk/folded"]
## And in the memorial hall.
const QUIET := ["gest/idle_neutral", "walk/at_ease", "walk/folded", "unarmed_idle"]

## At most this many of the hub's clones are walking at once: more of them on
## a full ship.
const WALKERS := 3

static func walkers(men: int) -> int:
	return WALKERS + clampi((men - 12) / 5, 0, 2)


## How he runs. `taken`: the runs of whoever is about, for a man who has none
## of his own.
static func runner(id: String, taken := []) -> Dictionary:
	if RUNNERS.has(id):
		return RUNNERS[id]
	var h := absi(hash(id))
	var i := h % ANYBODY.size()
	for k in ANYBODY.size():
		if not ANYBODY[(i + k) % ANYBODY.size()] in taken:
			i = (i + k) % ANYBODY.size()
			break
	# (and nobody of the same build does it quite like the next man)
	var part := func(k: int) -> float: return float((h >> (k * 5)) % 32) / 15.5 - 1.0
	return {"run": ANYBODY[i], "pace": 1.0 + 0.05 * part.call(1), "step": 1.0 + 0.05 * part.call(2), "lean": 3.0 * part.call(3),
		"elbows": 5.0 + 6.0 * part.call(4), "swing": 1.0 + 0.15 * part.call(5), "roll": 1.5 + 1.5 * part.call(2), "port": 7.0 * part.call(3)}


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
			["the bunk by the post", "bunk", -5.34, RoomDressing.BUNK_Z.x + 0.5 + RoomDressing.BUNK_SEAT, -5.34, 13.0, "sit"],
			["the back bunks", "bunk", -4.57, RoomDressing.BUNK_Z.y - 0.5 - RoomDressing.BUNK_SEAT, -4.57, 12.0, "sit"],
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
	# (a man at his star jumps reaches 0.91 m to either side, at his push-ups
	# 1.02 m ahead and 0.83 behind: any nearer and he clips into the lockers)
	for e in [
			["the deck by the bunks", "bunk", annex(-3.4, 13.4), annex(0.0, 13.4), ["push_ups", "jacks", "stretch"]],
			["the guitar", "bunk", annex(0.13, 13.95), annex(0.65, 14.2), ["guitar"], annex(-1.8, 12.3)],
			["the deck by the bench", "lock", annex(5.8, 12.05), annex(5.8, 10.5), ["push_ups", "stretch", "dance"]],
			["the deck behind the bench", "lock", annex(5.8, 12.85), annex(4.0, 12.85), ["jacks", "stretch"]],
			["the broom", "mess", mess(-3.84, 13.0), mess(-4.6, 13.0), ["sweep"], mess(2.0, 13.0)],
			["the back of the mess", "mess", mess(-1.0, 16.95), mess(-1.0, 14.0), ["dance", "stretch"]]]:
		out.append({"name": e[0], "room": e[1], "deck": "hub", "at": e[2], "face": e[3], "kind": "stand", "jobs": e[4], "work": e[5] if e.size() > 5 else e[3]})
	for b in hub.get("beds", []):
		out.append({"name": "bed %d" % out.size(), "room": b.room, "deck": "hub", "at": b.at, "face": b.face, "kind": "bunk" if b.room == "bunk" else "cot",
			"bed": b.bed, "hat": b.hat, "pack": b.pack})
	out.append_array(works_places(decks))
	for s in hub.get("stops", []):
		out.append({"name": "mess %d" % out.size(), "room": "mess", "deck": "hub", "at": s.at, "face": s.face, "kind": "eat" if s.kind == "eat" else "stand"})
	var hangar: Dictionary = decks.get("hangar", {})
	if not hangar.is_empty():
		var hy := float(hangar.y)
		var back := ShipDecks.HG_BACK
		for s in hangar.get("stops", []):
			out.append({"name": "reactor %d" % out.size(), "room": "reactor", "deck": "hangar", "at": s.at, "face": s.face, "kind": "console" if s.kind == "console" else "stand"})
			if s.kind == "work":
				out[-1].merge({"jobs": ["fix"], "work": s.face, "seam": Vector3(0, 0.565, 0.87), "run": 0.015})      # (where a post holds the lower rail)
		# (what a torch or a cloth is on is just as far ahead of each of them as his
		# arm reaches: CrewJob has the seam and the skin in his own frame)
		for e in [
				["under the gunship", Vector3(0.97, hy, -2.85), Vector3(-1.5, hy, -2.85), ["fix"], {"seam": Vector3(0, 0.43, 0.875)}],      # its door's sill, clear of the hose
				["the gunship's side", Vector3(-4.1, hy, -1.4), Vector3(-1.5, hy, -1.4), ["fix"], {}],
				["the end of the fuel cart", Vector3(3.44, hy, -2.08), Vector3(3.44, hy, -3.5), ["hammer"], {"rest": Vector3(0.35, 0.94, 0.64)}],      # at the corner of its hatch that stands up
				["the gunship's flank", Vector3(0.7, hy, -0.5), Vector3(-1.5, hy, -0.5), ["wipe"], {"skin": FLANK}],
				["the store cart", Vector3(-14.93, hy, 1.5), Vector3(-16.0, hy, 1.5), ["fix"], {}],
				[PILES[0], Vector3(11.85, hy, 0.1), Vector3(13.0, hy, 0.1), ["haul"], {}],
				[PILES[1], Vector3(1.29, hy, -3.95), Vector3(0.0, hy, -3.95), ["haul"], {}]]:
			out.append({"name": e[0], "room": "hangar", "deck": "hangar", "at": e[1], "face": e[2], "kind": "stand", "jobs": e[3], "work": e[2]}.merged(e[4]))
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
				["by the fuel tank", Vector3(12.6, hy, -16.7), Vector3(15.2, hy, -18.0)],
				["the tool board", Vector3(-10.05, hy, back - 1.62), Vector3(-10.25, hy, back)],
				["by the tool board", Vector3(-8.85, hy, back - 1.75), Vector3(-9.2, hy, back)]]:
			out.append({"name": e[0], "room": "hangar", "deck": "hangar", "at": e[1], "face": e[2], "kind": "console" if e[0] == "hangar console" else "stand"})
		for s in hangar.get("range_stops", []):
			out.append((s as Dictionary).merged({"room": "range", "deck": "hangar"}))
		out.append_array(hangar.get("brig_stops", []))
		out.append_array(hangar.get("memorial_stops", []))
	var cockpit: Dictionary = decks.get("cockpit", {})
	if not cockpit.is_empty():
		# (none of them sits in the co-pilot's seat)
		var cy := float(cockpit.y)
		for e in [
				["behind Hunker", Vector3(-0.72, cy, -0.55), Vector3(-0.72, cy, -4.0)],
				["behind the empty seat", Vector3(0.78, cy, -0.62), Vector3(0.78, cy, -4.0)],
				["the nav station", Vector3(-1.32, cy, 0.62), Vector3(-2.2, cy, 0.62)],
				["the systems panel", Vector3(1.32, cy, 0.62), Vector3(2.2, cy, 0.62)]]:
			out.append({"name": e[0], "room": "cockpit", "deck": "cockpit", "at": e[1], "face": e[2], "kind": "console" if String(e[0]).begins_with("the ") else "stand"})
	return out


## Where whoever has been put on a job (Works) works at it: `works`, which one.
## Nobody else goes there. (A torch wants what it's on 0.87 m ahead of him. A hammer
## comes down 0.61 m ahead, 0.97 up, to his left: `rest` is where his other hand lies.)
static func works_places(decks: Dictionary) -> Array:
	var out := []
	for e in [
			["the trestles", mess(3.42, 9.38), mess(3.42, 10.6), ["hammer"], {"rest": Vector3(0.35, 0.973, 0.64)}],
			["the drinks machine", mess(2.25, 16.1), mess(3.6, 16.1), ["fix"], {}],
			["the broken table", mess(2.07, 10.8), mess(0.8, 10.8), ["fix"], {"seam": Vector3(0, 0.42, 0.87), "run": 0.03}],
			["the bench on its side", mess(-1.18, 10.83), mess(-2.4, 10.83), ["fix"], {"seam": Vector3(0, 0.32, 0.87), "run": 0.03}],
			["the sweepings", mess(-3.84, 13.0), mess(-4.6, 13.0), ["sweep"], {"work": mess(2.0, 13.0)}],
			["the back of the wreck", mess(-1.0, 16.95), mess(-1.0, 12.9), [], {}]]:
		out.append({"works": "mess", "name": e[0], "room": "mess", "deck": "hub", "at": e[1], "face": e[2], "kind": "stand", "jobs": e[3], "work": e[2]}.merged(e[4], true))
	if decks.has("hangar"):
		var y := float(decks.hangar.y)
		var wall := RangeRoom.BACK
		var x := RangeRoom.DOOR_X
		for e in [
				["the range door's left", Vector3(x - 0.72, y, wall - 1.15), ["fix"], {}],
				["the range's trestles", Vector3(x + 0.28, y, wall - 1.38), ["hammer"], {"rest": Vector3(0.35, 0.973, 0.64)}],
				["the range's plates", Vector3(-8.35, y, wall - 1.17), ["fix"], {}],
				["the bin of wrecks", Vector3(-4.22, y, wall - 1.98), ["fix"], {"seam": Vector3(0, 0.33, 0.87)}],
				["before the range door", Vector3(x - 0.1, y, wall - 1.95), [], {}]]:
			out.append({"works": "range", "name": e[0], "room": "reactor", "deck": "hangar", "at": e[1], "face": Vector3(e[1].x, y, wall), "kind": "stand", "jobs": e[2], "work": Vector3(e[1].x, y, wall)}.merged(e[3]))
		wall = ShipDecks.HG_BACK
		x = BrigRoom.DOOR_X
		for e in [
				["the brig's plates", Vector3(x - 1.65, y, wall - 1.24), ["fix"], {}],
				["the brig's door", Vector3(x - 0.60, y, wall - 1.36), ["fix"], {"seam": Vector3(0, 0.77, 0.87)}],
				["the brig's wedges", Vector3(x + 0.30, y, wall - 1.08), ["hammer"], {}],
				["the stack of plates", Vector3(x + 2.65, y, wall - 2.46), ["fix"], {"seam": Vector3(0, 0.33, 0.87)}],
				["before the brig", Vector3(x - 0.2, y, wall - 3.3), [], {}]]:
			out.append({"works": "brig", "name": e[0], "room": "hangar", "deck": "hangar", "at": e[1], "face": Vector3(e[1].x, y, wall), "kind": "stand", "jobs": e[2], "work": Vector3(e[1].x, y, wall)}.merged(e[3]))
		x = MemorialRoom.DOOR_X
		for e in [
				["the hall's door", Vector3(x + 0.95, y, wall - 1.305), ["fix"], {"seam": Vector3(0, 0.81, 0.87)}],
				["the hall's name plates", Vector3(WorksSite.SET_OUT.x - 0.30, y, WorksSite.SET_OUT.z - 0.67), ["hammer"], {"rest": Vector3(0.35, 0.973, 0.64)}],
				["the hall's niches", Vector3(x - 1.62, y, WorksSite.NICHES.z - 1.12), ["fix"], {"seam": Vector3(0, 0.60, 0.87)}],
				["before the hall", Vector3(x + 0.2, y, wall - 3.1), [], {}]]:
			out.append({"works": "memorial", "name": e[0], "room": "hangar", "deck": "hangar", "at": e[1], "face": Vector3(e[1].x, y, wall), "kind": "stand", "jobs": e[2], "work": Vector3(e[1].x, y, wall)}.merged(e[3]))
	# (a place without a job is for looking at it)
	for p in out:
		if (p.jobs as Array).is_empty():
			p.erase("jobs")
	return out


static func hurt_way(id: String) -> String:
	return HURT_WALKS[posmod(hash(id), HURT_WALKS.size())]


static func hurt_stand(id: String) -> String:
	return HURT_STANDS[hurt_way(id)]


## A point in the corridor's rooms: `x` along its wall, `z` out from the
## middle of the war room.
static func annex(x: float, z: float) -> Vector3:
	return RoomDressing.wall_along(RoomDressing.SIDE_WALL) * x + RoomDressing.wall_out(RoomDressing.SIDE_WALL) * z


## And one in the mess hall, the same way.
static func mess(x: float, z: float) -> Vector3:
	return RoomDressing.wall_along(RoomDressing.MESS_WALL) * x + RoomDressing.wall_out(RoomDressing.MESS_WALL) * z


## Where the two who always sit there have their place while it's a wreck:
## Starrs tells his story in the bunk room, and Dumpling looks at the shutter.
static func no_table(spot: Dictionary) -> Dictionary:
	var there := {"starrs": [annex(-2.45, 11.7), annex(-1.5, 12.6), "gest/idle_neutral"], "dumpling": [mess(2.95, 10.3), mess(4.1, 11.9), "walk/hips"]}
	if not there.has(spot.who):
		return spot
	var e: Array = there[spot.who]
	return {"who": spot.who, "room": "stands", "at": e[0], "face": e[1], "anim": e[2]}


static func deck_of(where: String) -> String:
	return {"cockpit": "cockpit", "hangar": "hangar", "reactor": "hangar", "range": "hangar", "brig": "hangar", "memorial": "hangar"}.get(where, "hub")


## Which room a point is in: "war", "hall", "bunk", "lock", "med", "mess",
## "hangar", "reactor", "range", "brig", "memorial" or "cockpit".
static func room_at(p: Vector3) -> String:
	if p.y > 20.0:
		return "cockpit"
	if p.y < -20.0:
		if BrigRoom.has(p):
			return "brig"
		if MemorialRoom.has(p):
			return "memorial"
		if p.z > RangeRoom.BACK + 0.2:
			return "range"
		return "reactor" if p.z > ShipDecks.HG_BACK and p.x < ReactorRoom.X.y + 0.3 else "hangar"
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
