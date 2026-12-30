class_name Guns
extends RefCounted
## Every blaster a clone can carry: its model, where a hand goes on it, and how
## he holds it for each way of moving. The holds are worked out by GunHold; the
## DC-15S is not in here, its clips are the rifle pack's own.
##
## Places on a gun are in its own space (barrel along -Z, top up +Y, his right
## +X), in metres for a man of 1.8 m. A hand on it: `at` where the middle of
## the fist is, `fingers` the way from his wrist to his knuckles, `palm` the
## way his palm faces, `curl` how far it is shut, `rest` / `fire` how straight
## his first finger is before and while he aims, `side` the hand it's written
## for (the other one gets it in the mirror).
##
## What firing it does to him: `kick` how hard a shot hits the gun, `rise` and
## `back` how far that takes it (degrees, metres); and for the big ones `shove`
## how far they push all of him back over his boots, `climb` how far the muzzle
## climbs with that (degrees), `brace` how far he bends his knees for it.
##
## A hold: `at` where the grip is from the middle between his shoulders (+X
## his left, +Y up, +Z ahead of his chest), `way` the way the barrel points,
## `up` its top, `elbow` the way the gun hand's elbow goes and `elbow_o` the
## other one's, `both` whether the other hand is on it, `lean` his back's
## share (degrees: forward, round to his left, over to his left).
## "hip" is where a pistol goes by on its way into a holster or out of it.
## `turned`: instead of the second of those, which way his chest faces in the
## end, whatever clip he runs to (degrees to his left).
##
## Two hands on something long, and nothing of him in its way (measured
## frame by frame on all of his clips): `main` and `other` in a hold which of
## its places the hands are on there, `swap` the seconds his gun hand takes to
## get to its one, `by` how a hand lies halfway from one place to another,
## `round` how far it goes over the gun's top on the way, `wing` where his elbow
## goes meanwhile, out of the way of the stock. `girth` the length of the gun
## that keeps off his legs (GunHold._off_his_legs). `lift` how far the muzzle of
## one with a "reach" goes up while he steps past an edge (1 = straight up; and
## how far it rolls over with that, in degrees), "over" the hold for that as he
## gets down behind it, "past" the one as he gets up there with no foe to aim
## at and turns. `look` how far his head goes down to it.
##
## One he feels the weight of (the Z-6 most): `steady` how little it turns with
## his shoulders from one step to the next, `heft` how much of its weight goes
## into his knees as it comes down, `lets` how fast his other hand comes on
## and off it (1 = in a second). In a hold: `out` the least it takes him to get
## out of that one into the next (seconds), `about` where on it that turns it
## (the hand that has it; else its grip), `till` how far one hand has to be
## there before the other lets go. A pat on it: `pats` how far his other hand is
## off it (seconds in the hold, metres), `tips` how that rocks it (degrees),
## `knock` when it lands.
##
## So that nothing stands stiff in his fists: `swing` how far a hold goes with
## his stride (metres), `tip` how far the muzzle does (degrees), `sway` how far
## with his breath, `loose` how softly it comes after his chest there (less =
## later; else the gun's own `follow`), `nod` how far a pistol that is up tips
## over his fist with that, `steady` how little it goes round with his shoulders
## in that hold. `hop` how far his shoulders ride up and down after his body
## (a share of how far that goes; and with his breath), `pump` how far his elbows
## go out with that, and back and forth with his stride. `eases`: standing
## about, he has it a little lower, or tipped a little further, every few
## seconds (how far; 1 = up to 4 cm and 17 degrees), each hand by itself.

const K := 1.8 / 1.42            # the files' own size to a clone's

## The DC-15A: how his right hand lies halfway from its grip to its barrel, and
## how far off the straight line it is there.
const BY_BARREL := {"at": Vector3(-0.040, 0.070, 0.07), "fingers": Vector3(-0.51, -0.81, 0.31), "palm": Vector3(0.25, 0.20, 0.95)}

const LIST := {
	# The DC-17 in both hands: his right high up on the grip, his left closed
	# round it from the other side. (On the bottom of the grip, 2 cm lower, his fist
	# doesn't sit right.)
	"dc17": {"file": "dc17", "small": true, "main": "grip", "burst": {"n": 2, "gap": 0.17}, "sound": ["blaster_pistol", 0.0], "follow": 30.0, "rise": 11.0, "back": 0.035, "raise": 0.34,
		"grip": Vector3(0.0, -0.038, 0.058), "muzzle": Vector3(0.0, 0.022, -0.166),
		"hands": {
			"grip": {"at": Vector3(0.0, -0.038, 0.058), "fingers": Vector3(0.0, -0.36, -0.93), "palm": Vector3(-1.0, 0.0, 0.0), "curl": 1.0, "rest": 0.8, "fire": 0.4},
			"other": {"at": Vector3(-0.024, -0.056, 0.034), "fingers": Vector3(0.42, -0.2, -0.88), "palm": Vector3(0.9, 0.15, 0.42), "side": "l", "curl": 0.72}},
		"elbow": Vector3(-0.55, -0.85, -0.1), "elbow_o": Vector3(0.6, -0.85, -0.05)},
	# The same one in his right hand alone: the other arm is no use to him. It
	# throws that arm about more, and he keeps hold of it however he limps.
	"dc17_one": {"file": "dc17", "small": true, "strapped": true, "main": "grip", "burst": {"n": 1, "gap": 0.3}, "sound": ["blaster_pistol", 0.0], "follow": 24.0, "rise": 17.0, "back": 0.05, "raise": 0.4,
		"grip": Vector3(0.0, -0.038, 0.058), "muzzle": Vector3(0.0, 0.022, -0.166),
		"hands": {
			"grip": {"at": Vector3(0.0, -0.038, 0.058), "fingers": Vector3(0.0, -0.36, -0.93), "palm": Vector3(-1.0, 0.0, 0.0), "curl": 1.0, "rest": 0.8, "fire": 0.4}},
		"elbow": Vector3(-0.6, -0.8, -0.3)},
	# The DC-15A, twice as long as the carbine. (`above`, `fore`: for the old
	# ways of holding a rifle, a rider's in the gunship.)
	"dc15a": {"file": "dc15a", "rifle": true, "across": true, "main": "grip", "burst": {"n": 2, "gap": 0.27, "big": 1.25}, "sound": ["rifle_long", 0.0], "follow": 23.0, "rise": 5.0, "back": 0.045, "time": 0.36, "raise": 0.46, "lets": 3.0, "cheek": Vector3(5.0, 0.0, 15.0),
		"grip": Vector3(0.0, -0.033, 0.1065), "above": 0.071, "fore": [0.25, 0.36], "muzzle": Vector3(0.0, 0.038, -0.88), "girth": [-0.20, -0.75, 0.078, -0.035],
		"hands": {
			"grip": {"at": Vector3(0.0, -0.033, 0.1065), "fingers": Vector3(0.0, -0.3, -0.954), "palm": Vector3(-1.0, 0.0, 0.0), "curl": 1.0, "rest": 0.75, "fire": 0.35, "by": BY_BARREL},
			"other": {"at": Vector3(0.0, 0.006, -0.125), "fingers": Vector3(0.8, 0.0, -0.6), "palm": Vector3(0.0, 1.0, 0.0), "side": "l", "curl": 0.75},
			# (barrel up, his fist is further round it: his forearm goes past the stock)
			"high": {"at": Vector3(0.0, -0.033, 0.1065), "fingers": Vector3(-0.395, -0.497, -0.773), "palm": Vector3(-0.914, 0.122, 0.388), "curl": 1.0, "rest": 0.75, "fire": 0.35, "wing": Vector3(-0.93, 0.15, 0.1), "by": BY_BARREL},
			# (flat on the pack at its right side)
			"pack": {"at": Vector3(0.105, 0.037, -0.07), "fingers": Vector3(0.0, -0.6, 0.8), "palm": Vector3(-1.0, 0.0, 0.0), "side": "l", "curl": 0.35,
				"by": {"at": Vector3(-0.006, 0.043, 0.083), "fingers": Vector3(0.55, -0.35, -0.76), "palm": Vector3(0.57, -0.50, 0.65), "side": "l"}},
			# (round it where it balances, and up under the muzzle)
			"mid": {"at": Vector3(0.0, 0.0, -0.337), "fingers": Vector3(0.70, -0.56, 0.43), "palm": Vector3(0.62, 0.78, 0.0), "curl": 0.8, "rest": 0.9, "fire": 0.9},
			"up": {"at": Vector3(0.0, 0.02, -0.477), "fingers": Vector3(0.77, 0.26, 0.58), "palm": Vector3(-0.32, 0.95, 0.0), "curl": 0.7, "rest": 0.8, "fire": 0.8}},
		"elbow": Vector3(-0.6, -0.8, -0.2), "elbow_o": Vector3(0.45, -0.9, 0.0)},
	# One in each hand.
	"twin": {"file": "dc17", "small": true, "two": true, "main": "grip", "burst": {"n": 4, "gap": 0.115}, "sound": ["blaster_pistol", -1.0], "follow": 30.0, "rise": 14.0, "back": 0.045, "raise": 0.32, "pace": 1.05,
		"grip": Vector3(0.0, -0.038, 0.058), "muzzle": Vector3(0.0, 0.022, -0.166),
		"hands": {
			"grip": {"at": Vector3(0.0, -0.038, 0.058), "fingers": Vector3(0.0, -0.36, -0.93), "palm": Vector3(-1.0, 0.0, 0.0), "curl": 1.0, "rest": 0.8, "fire": 0.4}},
		"elbow": Vector3(-0.6, -0.8, -0.3)},
	# The Z-6: his right hand on the grip behind it, his left on the handle
	# across its top, and all of its weight at his hip.
	"z6": {"file": "z6", "main": "grip", "burst": {"n": 14, "gap": 0.06, "wait": 0.3, "big": 0.9}, "sound": ["z6_shot", 0.0], "one": "z6_one", "follow": 17.0, "damp": 0.7, "kick": 15.0, "rise": 2.6, "back": 0.045, "shove": 0.045, "climb": 4.0, "brace": 0.07, "time": 0.5, "raise": 0.6, "pace": 0.78, "steady": 0.5, "heft": 0.6, "swap": 0.55, "lets": 3.0,
		"grip": Vector3(0.0, 0.034, 0.463), "muzzle": Vector3(0.0, 0.0, -0.80), "spins": "cgi_z6_barrel_smd", "strapped": true, "across": true, "reach": 1.3, "lift": Vector2(0.20, -14.0), "girth": [0.30, -0.78, 0.113, -0.01],
		"hands": {
			"grip": {"at": Vector3(0.0, 0.034, 0.463), "fingers": Vector3(0.08, 0.06, -1.0), "palm": Vector3(-1.0, 0.06, -0.08), "curl": 1.0, "rest": 0.6, "fire": 0.3},
			"other": {"at": Vector3(-0.05, 0.166, -0.012), "fingers": Vector3(0.41, -0.32, -0.86), "palm": Vector3(0.0, -0.94, 0.35), "side": "l", "curl": 1.0},
			# (upright, his fist is over its grip from above; and his right hand
			# alone on the handle on top)
			"under": {"at": Vector3(0.0, 0.034, 0.463), "fingers": Vector3(-0.49, -0.84, 0.23), "palm": Vector3(-0.82, 0.36, -0.45), "curl": 1.0, "rest": 0.9, "fire": 0.9},
			"top": {"at": Vector3(-0.037, 0.166, -0.012), "fingers": Vector3(0.10, 0.01, -1.0), "palm": Vector3(0.0, -1.0, -0.01), "curl": 1.0, "round": 0.05}},
		"elbow": Vector3(-0.5, -0.3, -0.8), "elbow_o": Vector3(0.8, -0.55, -0.1), "over_elbow": Vector3(-0.55, -0.85, -0.45)},
	# The RPS-6 on his right shoulder: a hand on the grip under it, the other
	# under the tube ahead of that.
	"rps6": {"file": "rps6", "main": "grip", "burst": {"n": 1, "gap": 0.1, "big": 1.6}, "sound": ["rocket_launch", 0.0], "follow": 20.0, "damp": 0.7, "kick": 26.0, "kick_k": 200.0, "kick_damp": 16.0, "rise": 12.0, "back": 0.10, "shove": 0.085, "rock": Vector3(-8.0, -7.0, 1.5), "climb": 5.0, "brace": 0.05, "time": 0.45, "raise": 0.5, "cheek": Vector3(0.0, 0.0, -5.0),
		"grip": Vector3(0.0, -0.048, -0.162), "muzzle": Vector3(0.0, 0.035, -0.58),
		"hands": {
			"grip": {"at": Vector3(0.0, -0.048, -0.162), "fingers": Vector3(0.0, -0.17, -0.985), "palm": Vector3(-1.0, 0.0, 0.0), "curl": 1.0, "rest": 0.8, "fire": 0.4},
			# (up on his shoulder his forearm comes to it from below and outside)
			"shoulder": {"at": Vector3(0.0, -0.048, -0.162), "fingers": Vector3(-0.25, 0.17, -0.95), "palm": Vector3(-0.966, -0.13, 0.225), "curl": 1.0, "rest": 0.8, "fire": 0.4},
			"other": {"at": Vector3(0.002, -0.002, -0.34), "fingers": Vector3(0.88, 0.21, -0.43), "palm": Vector3(-0.26, 0.97, -0.05), "side": "l", "curl": 0.3},
			# (across his front that arm comes to it from behind it)
			"across": {"at": Vector3(0.012, -0.004, -0.34), "fingers": Vector3(0.96, 0.26, -0.05), "palm": Vector3(-0.27, 0.95, -0.11), "side": "l", "curl": 0.3}},
		"elbow": Vector3(-0.80, -0.60, 0.05), "elbow_o": Vector3(0.45, -0.9, 0.1)},
}

const HOLDS := {
	"dc17": {
		# Low ready: before his belly, the muzzle at the ground some steps ahead.
		"rest": {"at": Vector3(-0.035, -0.285, 0.34), "way": Vector3(0.08, -0.62, 0.78)},
		"walk": {"at": Vector3(-0.035, -0.275, 0.335), "way": Vector3(0.10, -0.62, 0.78)},
		# On the run: in close before his chest, both elbows bent, muzzle down
		# and out to his left, clear of his knees.
		"run": {"at": Vector3(-0.05, -0.23, 0.265), "way": Vector3(0.46, -0.60, 0.65)},
		"low": {"at": Vector3(-0.045, -0.23, 0.31), "way": Vector3(0.10, -0.36, 0.93)},
		"wall": {"at": Vector3(-0.07, -0.18, 0.24), "way": Vector3(-0.10, 0.72, 0.69)},
		"reload": {"at": Vector3(-0.06, -0.16, 0.26), "way": Vector3(0.62, 0.55, 0.55), "up": Vector3(-0.6, 1.0, 0.0)},
		"aim": {"at": Vector3(-0.035, 0.055, 0.475), "way": Vector3(0.0, 0.0, 1.0)},
	},
	# One hand on it, low by his right hip; it goes along with that arm.
	"dc17_one": {
		"rest": {"at": Vector3(-0.225, -0.395, 0.215), "way": Vector3(0.10, -0.62, 0.78), "elbow": Vector3(-0.62, -0.42, -0.66), "eases": 0.6, "loose": 15.0},
		"walk": {"at": Vector3(-0.235, -0.385, 0.215), "way": Vector3(0.08, -0.60, 0.79), "elbow": Vector3(-0.62, -0.42, -0.66), "swing": Vector3(0.0, 0.018, 0.075), "tip": -8.0, "loose": 15.0},
		"run": {"at": Vector3(-0.235, -0.335, 0.225), "way": Vector3(0.10, -0.50, 0.86), "elbow": Vector3(-0.62, -0.38, -0.68), "swing": Vector3(0.0, 0.026, 0.085), "tip": -9.0, "loose": 16.0},
		"low": {"at": Vector3(-0.195, -0.235, 0.315), "way": Vector3(0.06, -0.24, 0.97), "elbow": Vector3(-0.60, -0.68, -0.42), "eases": 0.5},
		# (its muzzle up beside his head, his back to a wall)
		"wall": {"at": Vector3(-0.225, -0.040, 0.225), "way": Vector3(0.02, 0.96, 0.26), "up": Vector3(0.0, 0.26, -0.96), "elbow": Vector3(-0.44, -0.89, -0.10), "eases": 0.5},
		"aim": {"at": Vector3(-0.125, 0.015, 0.615), "way": Vector3(0.0, 0.0, 1.0), "elbow": Vector3(-0.55, -0.82, -0.10)},
	},
	"dc15a": {
		"rest": {"at": Vector3(-0.10, -0.27, 0.265), "way": Vector3(0.55, -0.46, 0.70)},
		"walk": {"at": Vector3(-0.095, -0.245, 0.243), "way": Vector3(0.57, -0.42, 0.71)},
		"run": {"at": Vector3(-0.09, -0.25, 0.275), "way": Vector3(0.66, -0.36, 0.66), "swap": 1.0},
		"low": {"at": Vector3(0.01, -0.155, 0.30), "way": Vector3(0.77, 0.0, 0.64), "elbow": Vector3(-0.48, -0.82, -0.32)},
		# (with what he's behind on his left: the barrel past it, not into it)
		"low_r": {"at": Vector3(-0.045, -0.195, 0.315), "way": Vector3(0.46, -0.16, 0.87), "lean": Vector3(0.0, -24.0, 0.0)},
		# Up over the edge of what he gets down behind, or up from.
		"over": {"at": Vector3(-0.025, -0.140, 0.317), "way": Vector3(0.69, 0.52, 0.58), "up": Vector3(-0.09, 0.99, 0.12), "elbow": Vector3(-0.18, -0.84, -0.51), "elbow_o": Vector3(0.29, -0.83, 0.48), "time": 0.26},
		"wall": {"at": Vector3(-0.111, -0.260, 0.276), "way": Vector3(0.476, 0.755, 0.450), "up": Vector3(0.29, 0.94, -0.20), "elbow": Vector3(-0.75, -0.65, 0.13), "elbow_o": Vector3(0.55, -0.80, -0.25), "main": "high"},
		"one": {"at": Vector3(-0.25, -0.40, 0.08), "way": Vector3(-0.05, -0.60, 0.80), "both": 0.0},
		# Out of a gunship, his other hand on her or out for balance: up before
		# his chest in the one, or its muzzle is in the ground before he is.
		"jump": {"at": Vector3(-0.150, -0.235, 0.290), "way": Vector3(0.40, 0.84, 0.36), "up": Vector3(0.31, 0.93, -0.20), "elbow": Vector3(-0.85, -0.48, -0.22), "main": "high", "both": 0.0, "swap": 0.45},
		# Up across his chest, clear of everybody (just off the wall).
		"port": {"at": Vector3(-0.128, -0.274, 0.268), "way": Vector3(0.411, 0.845, 0.342), "up": Vector3(0.31, 0.93, -0.20), "elbow": Vector3(-0.85, -0.48, -0.22), "elbow_o": Vector3(0.39, -0.86, 0.34), "main": "high", "time": 0.6, "swap": 0.45, "out": 0.6},
		# Across him on its side: he looks down at its power pack and knocks it home
		# with his left palm.
		"check": {"at": Vector3(-0.121, -0.305, 0.254), "way": Vector3(0.850, 0.241, 0.468), "up": Vector3(0.55, 0.44, -0.71), "elbow": Vector3(-0.92, -0.35, 0.15), "elbow_o": Vector3(0.69, -0.55, 0.47), "main": "high", "other": "pack", "look": 0.9, "time": 0.62, "out": 0.62, "sway": 1.7,
			"pats": [[0.62, 0.0], [0.82, 0.13], [0.92, -0.003], [1.16, 0.0]], "tips": [[0.66, 0.0], [0.88, 3.0], [0.98, -7.0], [1.22, -1.5], [1.45, 0.0]], "knock": 0.92},
		# Upright at his side, his hand round it where it balances; and stood on
		# its butt by his right boot: it slides down through that hand.
		"trail": {"at": Vector3(-0.303, -0.819, 0.25), "way": Vector3(-0.258, 1.0, 0.292), "up": Vector3(-0.472, 0.0, -0.882), "main": "mid", "both": 0.0, "elbow": Vector3(-0.71, -0.18, 0.68), "time": 0.47, "swap": 0.39, "till": 0.2},
		"stand": {"at": Vector3(-0.38, -1.065, 0.09), "way": Vector3(-0.107, 1.0, -0.143), "up": Vector3(-0.13, 0.0, -0.99), "deck": Vector3(-0.363, 0.005, -0.024), "foot": Vector3(0.0, 0.045, 0.391), "main": "up", "both": 0.0, "elbow": Vector3(-0.52, -0.15, -0.84), "swap": 0.5, "out": 0.7},
		"aim": {"at": Vector3(0.055, -0.045, 0.30), "way": Vector3(0.74, 0.0, 0.67), "elbow": Vector3(-0.85, -0.50, -0.20), "sway": 0.3},
	},
	# Both up, side by side, a fist either side of his chin: that is how a man has
	# a pair of them whatever he does, as Rex and the ARCs in The Clone Wars. They
	# come after his chest on a soft spring and nod over his fists, his shoulders
	# bounce and his elbows go with his legs, so he isn't stiff. The right one is a
	# little higher than the left: no two hands are alike.
	"twin": {
		"rest": {"at": Vector3(-0.246, 0.026, 0.232), "way": Vector3(0.02, 0.985, 0.14), "up": Vector3(0.0, 0.14, -1.0), "elbow": Vector3(-0.42, -0.90, -0.10), "turned": -7.0, "steady": 0.2, "follow": 0.35, "time": 0.44, "out": 0.42,
			"loose": 15.0, "nod": 160.0, "sway": 2.6, "eases": 1.0, "hop": 0.5, "pump": Vector2(3.0, 0.0),
			"left": {"at": Vector3(0.240, -0.022, 0.250), "way": Vector3(-0.01, 0.975, 0.20), "up": Vector3(0.0, 0.20, -1.0), "elbow": Vector3(-0.46, -0.88, -0.08), "mine": true, "time": 0.48,
				"loose": 14.0, "nod": 160.0, "sway": 2.6, "eases": 1.0, "hop": 0.5, "pump": Vector2(3.0, 0.0)}},
		"walk": {"at": Vector3(-0.246, 0.036, 0.234), "way": Vector3(0.01, 0.99, 0.09), "up": Vector3(0.0, 0.09, -1.0), "elbow": Vector3(-0.40, -0.91, -0.10), "turned": -3.0, "steady": 0.3, "follow": 0.3, "time": 0.42, "out": 0.42,
			"swing": Vector3(0.008, 0.012, 0.024), "tip": -3.0, "loose": 15.0, "nod": 170.0, "sway": 2.0, "hop": 0.5, "pump": Vector2(4.0, 0.18),
			"left": {"at": Vector3(0.238, -0.006, 0.250), "way": Vector3(0.0, 0.985, 0.14), "up": Vector3(0.0, 0.14, -1.0), "elbow": Vector3(-0.42, -0.90, -0.10), "mine": true, "time": 0.44,
				"swing": Vector3(0.008, 0.012, 0.024), "tip": -3.0, "loose": 14.5, "nod": 170.0, "sway": 2.0, "hop": 0.5, "pump": Vector2(4.0, 0.18)}},
		"run": {"at": Vector3(-0.245, 0.055, 0.238), "way": Vector3(0.0, 1.0, 0.0), "up": Vector3(0.0, 0.0, -1.0), "elbow": Vector3(-0.35, -0.92, -0.15), "turned": 0.0, "steady": 0.36, "follow": 0.3, "time": 0.42, "out": 0.42,
			"swing": Vector3(0.012, 0.022, 0.040), "tip": -4.0, "loose": 17.0, "nod": 160.0, "sway": 2.0, "hop": 0.55, "pump": Vector2(5.0, 0.27),
			"left": {"at": Vector3(0.237, 0.02, 0.254), "way": Vector3(0.0, 1.0, 0.03), "up": Vector3(0.0, 0.03, -1.0), "elbow": Vector3(-0.35, -0.92, -0.15), "mine": true, "time": 0.42,
				"swing": Vector3(0.012, 0.022, 0.040), "tip": -4.0, "loose": 17.0, "nod": 160.0, "sway": 2.0, "hop": 0.55, "pump": Vector2(5.0, 0.27)}},
		# (Down on his right knee: closer in, his left elbow off the one that is up.)
		"low": {"at": Vector3(-0.236, 0.010, 0.232), "way": Vector3(0.02, 0.985, 0.12), "up": Vector3(0.0, 0.12, -1.0), "elbow": Vector3(-0.46, -0.88, -0.10), "follow": 0.35, "time": 0.42,
			"loose": 15.0, "nod": 160.0, "sway": 2.2, "eases": 0.7, "hop": 0.5, "pump": Vector2(3.0, 0.0),
			"left": {"at": Vector3(0.232, -0.028, 0.250), "way": Vector3(-0.01, 0.98, 0.17), "up": Vector3(0.0, 0.17, -1.0), "elbow": Vector3(-0.56, -0.82, -0.08), "mine": true, "time": 0.46,
				"loose": 14.0, "nod": 160.0, "sway": 2.2, "eases": 0.7, "hop": 0.5, "pump": Vector2(3.0, 0.0)}},
		# (His back to something high: in against his chest.)
		"wall": {"at": Vector3(-0.215, 0.000, 0.205), "way": Vector3(0.0, 0.99, 0.10), "up": Vector3(0.0, 0.10, -1.0), "elbow": Vector3(-0.42, -0.90, -0.05), "follow": 0.35, "sway": 2.2, "eases": 0.6, "hop": 0.5, "nod": 160.0, "loose": 15.0},
		# (On its way to its holster, or out of it: low at his side.)
		"hip": {"at": Vector3(-0.277, -0.412, 0.170), "way": Vector3(0.05, -0.66, 0.75), "elbow": Vector3(-0.55, -0.22, -0.80), "time": 0.36},
		"reload": {"at": Vector3(-0.15, -0.16, 0.25), "way": Vector3(0.30, 0.80, 0.45)},
		"aim": {"at": Vector3(-0.155, -0.02, 0.47), "way": Vector3(0.0, 0.0, 1.0), "sight": Vector3(0.0, 0.0, 1.0)},
	},
	# At his right hip, outside of it and ahead of it, the barrels across to his
	# left. Any closer in and they go through his thighs as he walks and fires. His
	# back leans away from it and turns after it, as a man's does with that much in
	# his arms.
	"z6": {
		"rest": {"at": Vector3(-0.240, -0.369, 0.273), "way": Vector3(0.86, -0.35, 0.37), "up": Vector3(0.07, 0.98, -0.18), "lean": Vector3(-12.0, 2.0, -4.9), "elbow": Vector3(-0.92, -0.01, -0.38), "elbow_o": Vector3(0.23, -0.97, 0.11)},
		"walk": {"at": Vector3(-0.241, -0.314, 0.276), "way": Vector3(0.85, -0.26, 0.46), "up": Vector3(0.07, 0.99, -0.14), "lean": Vector3(-20.3, -27.3, -1.5), "elbow": Vector3(-0.90, -0.31, -0.30), "elbow_o": Vector3(0.93, -0.27, -0.24), "swing": Vector3(0.014, -0.005, -0.011), "tip": -3.3},
		"run": {"at": Vector3(-0.287, -0.321, 0.235), "way": Vector3(0.73, -0.18, 0.66), "up": Vector3(0.21, 0.95, -0.24), "lean": Vector3(-20.9, 0.0, -4.0), "elbow": Vector3(-0.57, 0.29, -0.77), "elbow_o": Vector3(0.12, -0.99, -0.01), "swing": Vector3(-0.007, -0.003, -0.027), "tip": -0.8, "swap": 0.9, "turned": -49.7},
		"low": {"at": Vector3(-0.125, -0.253, 0.252), "way": Vector3(0.87, 0.05, 0.49), "up": Vector3(0.16, 0.95, -0.27), "lean": Vector3(-43.7, 1.3, 0.4), "elbow": Vector3(-0.76, -0.15, -0.64), "elbow_o": Vector3(0.17, -0.74, -0.66)},
		"low_r": {"at": Vector3(-0.111, -0.291, 0.210), "way": Vector3(0.48, 0.31, 0.82), "up": Vector3(0.20, 0.97, -0.10), "lean": Vector3(-11.6, -33.5, -0.5), "elbow": Vector3(-0.34, -0.91, -0.24), "elbow_o": Vector3(0.57, -0.81, 0.13)},
		"wall": {"at": Vector3(-0.185, -0.312, 0.161), "way": Vector3(0.60, 0.05, 0.80), "up": Vector3(0.26, 0.95, -0.19), "elbow": Vector3(-0.65, -0.38, -0.65), "elbow_o": Vector3(0.58, -0.81, -0.09)},
		# Heaved up over the edge of what he gets down behind, or up from.
		"over": {"at": Vector3(-0.096, -0.294, 0.256), "way": Vector3(0.74, 0.25, 0.62), "up": Vector3(0.17, 0.97, -0.19), "lean": Vector3(-24.4, -5.0, -2.2), "elbow": Vector3(-0.64, -0.67, -0.38), "elbow_o": Vector3(0.40, -0.81, -0.43), "time": 0.5},
		# ... and right up, both elbows under it, as he swings it round over that.
		"past": {"at": Vector3(-0.051, -0.270, 0.233), "way": Vector3(0.65, 0.45, 0.61), "up": Vector3(0.22, 0.96, -0.20), "lean": Vector3(-29.3, -4.2, -0.9), "elbow": Vector3(-0.23, -0.95, 0.21), "elbow_o": Vector3(0.51, -0.82, 0.27), "time": 0.5},
		# Upright before his right side, his fist over the grip from above.
		"port": {"at": Vector3(-0.235, -0.426, 0.208), "way": Vector3(0.06, 0.92, 0.39), "up": Vector3(0.345, 0.933, 0.105), "elbow": Vector3(-0.43, 0.21, -0.88), "elbow_o": Vector3(0.81, -0.54, 0.22), "main": "under", "out": 0.85},
		# Low at his side by the handle on top, its muzzle just off the deck; and
		# stood on that by his right boot.
		"trail": {"at": Vector3(-0.423, -0.11, -0.238), "way": Vector3(0.07, -0.93, 0.37), "up": Vector3(-0.11, 0.0, 0.99), "main": "top", "both": 0.0, "elbow": Vector3(-0.74, 0.13, -0.66), "time": 0.8, "swap": 0.85, "till": 0.62, "about": Vector3(-0.037, 0.132, -0.475)},
		"stand": {"at": Vector3(-0.32, -0.16, -0.18), "way": Vector3(-0.058, -1.0, 0.192), "up": Vector3(0.21, 0.0, 0.98), "deck": Vector3(-0.374, 0.005, -0.055), "main": "top", "both": 0.0,
			"elbow": Vector3(-0.95, 0.19, -0.26), "out": 0.75},
		"reload": {"at": Vector3(-0.170, -0.263, 0.285), "way": Vector3(0.78, 0.09, 0.62), "up": Vector3(0.17, 0.96, -0.21), "lean": Vector3(-20.6, -3.8, -1.1), "elbow": Vector3(-0.61, -0.04, -0.79), "elbow_o": Vector3(0.43, -0.90, 0.00)},
		"aim": {"at": Vector3(-0.295, -0.283, 0.307), "way": Vector3(0.78, -0.25, 0.57), "up": Vector3(0.04, 1.00, -0.05), "lean": Vector3(-7.0, -0.5, -3.4), "elbow": Vector3(-0.77, 0.08, -0.64), "elbow_o": Vector3(0.29, -0.61, -0.73), "sway": 0.4},
	},
	"rps6": {
		"rest": {"at": Vector3(-0.195, 0.07, 0.27), "way": Vector3(0.05, 0.10, 1.0), "main": "shoulder"},
		"walk": {"at": Vector3(-0.195, 0.07, 0.27), "way": Vector3(0.05, 0.10, 1.0), "main": "shoulder"},
		"run": {"at": Vector3(-0.20, -0.25, 0.24), "way": Vector3(0.52, -0.56, 0.62), "up": Vector3(0.25, 1.0, 0.15), "both": 1.0, "elbow": Vector3(-0.75, -0.25, -0.60)},
		"low": {"at": Vector3(-0.195, 0.07, 0.27), "way": Vector3(0.05, 0.10, 1.0), "main": "shoulder"},
		"port": {"at": Vector3(-0.18, -0.11, 0.27), "way": Vector3(0.90, 0.02, 0.40), "up": Vector3(-0.03, 1.0, 0.0), "other": "across"},
		"aim": {"at": Vector3(-0.195, 0.07, 0.27), "way": Vector3(0.0, 0.0, 1.0), "main": "shoulder"},
	},
}


# ================================================================ who carries what

## The blasters by name. weapon: how a fight counts it (Battle RANGE_MOD,
## CRIT_BASE; Abilities.CONE). dmg, range: on top of his own. perk: the project
## of Pte Vale's that opens it. The DC-15A is bought man by man (GearShop
## "gun_dc15a"); two pistols come with the ARC class and the Z-6 with the Heavy
## class. In the lockers "dc15s" is the carbine, picked; in a look it is "".
const NAMES := {"": "DC-15S carbine", "dc15s": "DC-15S carbine", "dc15a": "DC-15A rifle", "twin": "Two DC-17 pistols", "z6": "Z-6 rotary cannon", "dc17": "DC-17 pistol"}
const SHORT := {"": "DC-15S", "dc15s": "DC-15S", "dc15a": "DC-15A", "twin": "Two DC-17s", "z6": "Z-6", "rps6": "RPS-6", "dc17": "DC-17"}
const FIGHTS := {
	"dc15a": {"weapon": "dc15a", "dmg": 1, "range": 2},
	"twin": {"weapon": "twin", "dmg": 0, "range": 0},
	"z6": {"weapon": "z6", "dmg": 0, "range": 0},
}
const PERKS := {"dc15a": "gun_dc15a", "z6": "gun_z6", "rps6": "gun_rps6"}
## Whose hands are full, or whose own weapon is the class.
const OWN_ONLY := ["sniper", "pilot", "barc"]


## Has Pte Vale worked it out yet?
static func open(key: String) -> bool:
	return not PERKS.has(key) or (Game.lab != null and Game.lab.has_perk(PERKS[key]))


## What his class puts in his hands ("" the carbine; an officer's pistol is up
## to whoever shows him).
static func standard(t: Dictionary) -> String:
	return {"arc": "twin", "heavy": "z6"}.get(Classes.of(t), "")


## All he could pick in the lockers, the ones still shut among them.
static func choices(t: Dictionary) -> Array:
	var cls := Classes.of(t)
	if cls == "arc":
		return ["twin", "dc15s", "dc15a"]
	if cls == "heavy":
		return ["z6"]
	if cls in OWN_ONLY or String(t.get("rank", "")) in OFFICERS:
		return []
	return ["dc15s", "dc15a"]


## What he carries, as a look says it ("" the carbine).
static func carried(t: Dictionary) -> String:
	if t.get("droid", false):
		return ""
	var pick := String(t.get("body", {}).get("gun", ""))
	if pick == "" or not pick in choices(t) or not open(pick):
		pick = standard(t)
	return "" if pick == "dc15s" else pick


## An officer goes by his pistol.
const OFFICERS := ["2lt", "lieutenant", "captain", "major", "commander", "marshal"]


## The RPS-6 on his back is for an ordnance man only, in place of his grenade.
static func tube_ok(t: Dictionary) -> bool:
	return Classes.of(t) == "ordnance" or String(Cast.info(String(t.get("cast", ""))).get("body", {}).get("back", "")) == "rocket"


## What a look says he carries (Bodygroups "gun"): "" his DC-15S.
static func in_look(look: String) -> String:
	var i := look.find("|gun=")
	if i == -1:
		return ""
	var g := look.substr(i + 5).get_slice("|", 0)
	return g if LIST.has(g) else ""


## The same look with a DC-15S in his hands: on watch aboard and on the title
## screen, where what they do with a rifle is made for that one.
static func plain(look: String) -> String:
	var g := in_look(look)
	return look if g == "" else look.replace("|gun=" + g, "|gun=")


## Which of its holds goes with a clip.
static func stance_of(clip: String) -> String:
	if "crouch" in clip or "kneel" in clip or "low" in clip or "haunches" in clip or "knee" in clip or "sneak" in clip:
		return "low"
	if "wall" in clip or "cover" in clip:
		return "wall"
	if "run" in clip or "sprint" in clip:
		return "run"
	if "walk" in clip or "strafe" in clip or clip.begins_with("stride/"):
		return "walk"
	return "rest"


## One of them at a man of 1.8 m's size, barrel along -Z. Null if its file
## is missing.
static func model(key: String, paint := "") -> Node3D:
	var file := String(LIST[key].file)
	if file == "rps6":
		return launcher(paint)
	var it := RoomDressing.weapon(file)
	if it != null:
		it.get_child(0).rotation.y = PI
	return it


## An RPS-6 off his back, in his regiment's paint.
static func launcher(paint := "unassigned_rps6") -> Node3D:
	var m: Node3D = (load("res://assets/models/rps6.glb") as PackedScene).instantiate()
	var tex := "res://assets/models/%s.jpg" % paint
	if not ResourceLoader.exists(tex):
		tex = "res://assets/models/unassigned_rps6.jpg"
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = load(tex)
	mat.roughness = 0.55
	mat.metallic = 0.15
	for mi in m.find_children("*", "MeshInstance3D", true, false):
		(mi as MeshInstance3D).material_override = mat
	m.scale = Vector3.ONE * K
	m.rotation.y = PI
	var holder := Node3D.new()
	holder.add_child(m)
	return holder
