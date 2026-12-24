class_name Abilities
extends RefCounted
## The XCOM-style action bar of a ground battle (Casper, Dec 18):
##   1 Shoot      aim at a droid (or click it), swap targets, click again or FIRE
##   2 Overwatch  a cone: the first enemy who moves inside it gets shot
##   3 Interact   doors, terminals, lockers, captives, consoles
##   4 Utility    his class's (Casper: the grenade goes to infantry). The
##                classes that were merged have two
##   the next     what his perks added (Casper, Dec 22; scripts/perks.gd "gives")
##   the last     the leader's order (scripts/battle/command.gd)
## Every number a player sees in the bar comes from here or battle.gd.

## cost: actions it takes (2 = the whole turn). uses: per battle (-1 = no limit).
## cool: turns before he can do it again (0 = straight away).
## target: "zone" (a square you aim, "size" tiles out from the middle, 1 =
## 3x3), "line" (a strafing run), "ally" (a clone you can see, or next to him
## for "near"), "enemy" (a droid in sight), "down" (a clone bleeding out),
## "tile" (one free tile), "cone" (aimed like overwatch), "all" (everyone it
## reaches at once: see BattlePerks.targets), "self".
## go: the word on the amber button.
const UTIL := {
	"grenade": {"name": "Thermal Detonator", "short": "Detonator", "icon": "grenade", "uses": 1, "cost": 2, "target": "zone", "range": 7.0,
		"dmg": 3, "edge": 2,
		"desc": "Damage: 3 (edge 2)\nArea: 3x3, hits allies\nRange: 7 tiles\nDestroys cover"},
	"detonators": {"name": "Thermal Detonators", "short": "Detonators", "icon": "grenade", "uses": 2, "cost": 2, "target": "zone", "range": 8.0,
		"dmg": 4, "edge": 3,
		"desc": "Damage: 4 (edge 3)\nArea: 3x3, hits allies\nRange: 8 tiles\nUses: 2\nDestroys cover"},
	# (Casper, Dec 23: an RPS-6 "ina utility slot for a trooper (can be carried
	# by ordinance only so it replaces the grenade)": whoever has it on his back)
	"rps6": {"name": "RPS-6 Launcher", "short": "RPS-6", "icon": "rps6", "uses": 2, "cost": 2, "target": "zone", "range": 13.0, "dmg": 5, "edge": 3, "go": "Fire", "still": true,
		"desc": "Damage: 5 (edge 3)\nArea: 3x3, hits allies\nRange: 13 tiles\nUses: 2\nNot after moving\nDestroys cover"},
	"medkit": {"name": "Medkit", "icon": "medkit", "uses": 3, "cost": 1, "target": "near", "range": 1.5, "heal": 3,
		"desc": "Heal: 3\nRange: self or next tile\nUses: 3\nCost: 1 action"},
	# (Cider's, one for every man, while you've no medic of your own to send: Pods.packs)
	"patch": {"name": "Bacta Patch", "short": "Patch", "icon": "medkit", "uses": 1, "cost": 1, "target": "near", "range": 1.5, "heal": 2, "go": "Heal",
		"desc": "Heal: 2\nRange: self or next tile\nUses: 1\nCost: 1 action\nFrom: L/Cpl. Cider"},
	"mark": {"name": "Mark Target", "short": "Mark", "icon": "mark", "uses": -1, "cost": 1, "target": "enemy", "range": 14.0,
		"desc": "Squad vs target: +15 aim, +15 crit\nDuration: 1 turn\nCost: 1 action"},
	"pistol": {"name": "Sidearm", "icon": "pistol", "uses": -1, "cost": 1, "target": "enemy", "range": 7.0, "dmg": 2,
		"desc": "Damage: 2\nBest range: under 5 tiles\nCost: 1 action"},
	"rally": {"name": "Rally", "icon": "rally", "uses": 1, "cost": 1, "target": "ally", "range": 10.0,
		"desc": "Target: 1 clone in sight\nEffect: +1 action\nUses: 1"},
	"stun": {"name": "Stun Shot", "short": "Stun", "icon": "stun", "uses": 2, "cost": 2, "target": "enemy", "range": 7.0,
		"desc": "Effect: target skips 1 turn, easier to hit\nUses: 2"},
	"shield": {"name": "Shield Up", "short": "Shield", "icon": "shield", "uses": -1, "cost": 2, "target": "self",
		"desc": "Effect: full cover, all sides, 1 turn\nCost: full turn"},
	"sprint": {"name": "Sprint", "icon": "sprint", "uses": 1, "cost": 0, "target": "self",
		"desc": "Effect: +1 action\nCost: free\nUses: 1"},
	"strafe": {"name": "LAAT Strafing Run", "short": "LAAT Run", "icon": "strafe", "uses": 1, "cost": 2, "target": "line", "dmg": 2,
		"desc": "Damage: 2\nArea: line of 5 tiles, hits allies\nUses: 1\nNeeds: no enemy air control"},
	# ---- from the sergeant's step of the perk trees (Casper, Dec 22)
	"suppress": {"name": "Suppressing Fire", "short": "Suppress", "icon": "suppress", "uses": -1, "cool": 2, "cost": 2, "target": "enemy", "range": 0.0, "go": "Suppress",
		"desc": "Target: -40 aim, shot at if it moves\nDuration: 1 turn\nCooldown: 2 turns"},
	"double": {"name": "Double Tap", "icon": "double", "uses": -1, "cool": 3, "cost": 2, "target": "enemy", "range": 0.0, "go": "Fire twice", "aim": -10,
		"desc": "Shots: 2, same target\nAim: -10 each\nCooldown: 3 turns"},
	"checkpoint": {"name": "Checkpoint", "icon": "checkpoint", "uses": -1, "cool": 2, "cost": 2, "target": "self", "reach": 6.0, "shots": 2,
		"desc": "Overwatch: all directions, 6 tiles\nShots: 2\nCooldown: 2 turns"},
	"baton": {"name": "Stun Baton", "icon": "baton", "uses": -1, "cool": 2, "cost": 1, "target": "enemy", "range": 1.5, "dmg": 2, "go": "Strike",
		"desc": "Damage: 2, always hits\nEffect: target skips 1 turn\nRange: next tile\nCost: 1 action\nCooldown: 2 turns"},
	"revive": {"name": "Back on Your Feet", "short": "Revive", "icon": "revive", "uses": 1, "cost": 1, "target": "down", "range": 1.5, "heal": 3, "go": "Revive",
		"desc": "Revives: 1 downed clone, 3 health\nRange: next tile\nUses: 1"},
	"bacta": {"name": "Bacta Bomb", "icon": "bacta", "uses": 1, "cost": 1, "target": "zone", "range": 7.0, "heal": 3, "go": "Throw",
		"desc": "Heal: 3\nArea: 3x3\nRange: 7 tiles\nCost: 1 action\nUses: 1"},
	"flare": {"name": "Flare", "icon": "flare", "uses": 2, "cost": 1, "target": "zone", "range": 10.0, "go": "Throw",
		"desc": "Effect: no enemy cover in the area\nArea: 3x3\nDuration: 1 turn\nCost: 1 action\nUses: 2"},
	# ---- everybody has one, at night (FieldAir)
	"torch": {"name": "Hand Flare", "short": "Flare", "icon": "torch", "uses": 1, "cost": 1, "target": "zone", "size": 2, "range": 8.0, "go": "Throw",
		"desc": "Effect: lights up the area\nArea: 5x5\nRange: 8 tiles\nDuration: 2 turns\nCost: 1 action"},
	"firemission": {"name": "Fire Mission", "icon": "firemission", "uses": 1, "cost": 2, "target": "zone", "range": 16.0, "dmg": 4, "edge": 2, "go": "Call strike", "open": true,
		"desc": "Damage: 4 (edge 2)\nArea: 3x3, hits allies\nDestroys cover\nUses: 1\nNot aboard ships"},
	"headshot": {"name": "Headshot", "icon": "headshot", "uses": -1, "cool": 3, "cost": 2, "target": "enemy", "range": 0.0, "go": "Fire", "aim": -15, "more": 2,
		"desc": "Damage: critical hit +2\nAim: -15\nCooldown: 3 turns"},
	"killzone": {"name": "Kill Zone", "icon": "killzone", "uses": -1, "cool": 4, "cost": 2, "target": "cone", "shots": 3, "go": "Confirm",
		"desc": "Overwatch: double-width cone\nShots: up to 3\nCooldown: 4 turns"},
	"slice": {"name": "Slice Droid", "short": "Slice", "icon": "slice", "uses": 1, "cost": 2, "target": "enemy", "range": 8.0, "go": "Slice",
		"desc": "Effect: droid shoots its nearest ally, then skips 1 turn\nNot on leaders\nUses: 1"},
	"fallin": {"name": "On the Double", "short": "Double", "icon": "fallin", "uses": 1, "cost": 1, "target": "all", "range": 6.0, "go": "Move out",
		"desc": "Effect: +1 move\nTargets: clones within 6 tiles\nUses: 1"},
	"blackout": {"name": "Blackout", "icon": "blackout", "uses": 1, "cost": 1, "target": "all", "range": 99.0, "go": "Jam",
		"desc": "All enemies: overwatch cancelled, -1 action next turn\nCost: 1 action\nUses: 1"},
	"smoke": {"name": "Smoke", "icon": "smoke", "uses": 2, "cost": 1, "target": "zone", "range": 7.0, "go": "Throw",
		"desc": "Effect: -25 aim against anyone inside\nArea: 3x3\nDuration: 2 turns\nCost: 1 action\nUses: 2"},
	"dart": {"name": "Sensor Dart", "short": "Dart", "icon": "dart", "uses": -1, "cool": 3, "cost": 1, "target": "zone", "size": 2, "range": 10.0, "go": "Fire",
		"desc": "Effect: finds and marks droids (+15 aim, +15 crit)\nArea: 5x5\nDuration: 1 turn\nCost: 1 action\nCooldown: 3 turns"},
	"supply": {"name": "Supply Drop", "icon": "supply", "uses": 1, "cost": 2, "target": "tile", "range": 8.0, "heal": 2, "go": "Drop", "open": true, "sky": true,
		"desc": "Heal: 2\nItems: +1 of each\nTargets: clones next to the crate\nRange: 8 tiles\nUses: 1\nNeeds: no enemy air control"},
	"dustoff": {"name": "Dust-Off", "icon": "dustoff", "uses": 1, "cost": 1, "target": "down", "range": 99.0, "go": "Evacuate", "open": true, "sky": true,
		"desc": "Evacuates 1 downed clone, no wound\nRange: whole map\nUses: 1\nNeeds: no enemy air control"},
	"bash": {"name": "Shield Bash", "short": "Bash", "icon": "bash", "uses": -1, "cool": 2, "cost": 1, "target": "enemy", "range": 1.5, "dmg": 2, "push": 2, "go": "Strike",
		"desc": "Damage: 2 (+2 on impact), always hits\nKnockback: 2 tiles\nRange: next tile\nCost: 1 action\nCooldown: 2 turns"},
	"phalanx": {"name": "Phalanx", "icon": "phalanx", "uses": 2, "cost": 2, "target": "self",
		"desc": "Effect: full cover, self and adjacent clones\nDuration: 1 turn\nCost: full turn\nUses: 2"},
	"popper": {"name": "Droid Popper", "short": "Popper", "icon": "popper", "uses": 2, "cost": 2, "target": "zone", "range": 7.0, "go": "Throw",
		"desc": "Effect: droids skip 1 turn, shields down\nArea: 3x3, clones unaffected\nUses: 2"},
	"rocket": {"name": "Rocket", "icon": "rocket", "uses": 1, "cost": 2, "target": "zone", "range": 13.0, "dmg": 6, "edge": 3, "go": "Fire",
		"desc": "Damage: 6 (edge 3)\nArea: 3x3, hits allies\nRange: 13 tiles\nDestroys cover\nUses: 1"},
	"rungun": {"name": "Run and Gun", "icon": "rungun", "uses": -1, "cool": 3, "cost": 0, "target": "self", "crit": 20,
		"desc": "Effect: +1 action, +20 crit\nCost: free\nCooldown: 3 turns"},
	"fan": {"name": "Fan the Pistols", "short": "Fan", "icon": "fan", "uses": -1, "cool": 3, "cost": 2, "target": "all", "range": 7.0, "dmg": 2, "shots": 3, "go": "Fire",
		"desc": "Damage: 2 per shot\nTargets: 3 nearest droids, 7 tiles\nCooldown: 3 turns"},
	"probe": {"name": "Recon Probe", "short": "Probe", "icon": "probe", "uses": 2, "cost": 1, "target": "all", "range": 99.0, "shots": 3, "go": "Launch",
		"desc": "Marks: 3 nearest droids (+15 aim, +15 crit)\nRange: whole map\nDuration: 1 turn\nCost: 1 action\nUses: 2"},
	"mine": {"name": "Snare Mine", "short": "Mine", "icon": "mine", "uses": 2, "cost": 1, "target": "tile", "range": 5.0, "dmg": 4, "go": "Place",
		"desc": "Damage: 4, stops the target\nTrigger: first droid within 1 tile\nRange: 5 tiles\nCost: 1 action\nUses: 2"},
	"cable": {"name": "Tow Cable", "short": "Cable", "icon": "cable", "uses": -1, "cool": 3, "cost": 1, "target": "enemy", "range": 8.0, "pull": 3, "go": "Pull",
		"desc": "Pulls: 1 droid, 3 tiles closer\nRange: 8 tiles\nNot on turrets\nCost: 1 action\nCooldown: 3 turns"},
	"sticky": {"name": "Sticky Charge", "short": "Charge", "icon": "sticky", "uses": 2, "cost": 1, "target": "enemy", "range": 1.5, "dmg": 5, "edge": 2, "go": "Attach",
		"desc": "Damage: 5 (edge 2), at end of turn\nRange: next tile\nCost: 1 action\nUses: 2"},
	"antiarmour": {"name": "Anti-Armour Round", "short": "Anti-Armour", "icon": "antiarmour", "uses": 1, "cost": 2, "target": "enemy", "range": 12.0, "dmg": 7, "edge": 2, "go": "Fire",
		"desc": "Damage: 7 (edge 2), always hits\nIgnores shields\nUses: 1"},
	# ---- a commando's mastery: the blade in the back of his gauntlet
	"blade": {"name": "Vibroblade", "short": "Blade", "icon": "blade", "uses": -1, "cost": 1, "target": "enemy", "range": 1.5, "dmg": 5, "go": "Strike",
		"desc": "Damage: 5, always hits\nRange: next tile\nCost: 1 action\nKill: +1 action"},
	# ---- a Heavy's, with the Z-6 (v0.150)
	"sweep": {"name": "Sweep", "icon": "sweep", "uses": -1, "cool": 3, "cost": 2, "target": "cone", "aim": -10, "half": 32.0, "go": "Fire",
		"desc": "Shots: 1 at every droid in the cone\nCone: 64 degrees, full range\nAim: -10\nCooldown: 3 turns"},
	"wall": {"name": "Wall of Fire", "short": "Wall", "icon": "wall", "uses": -1, "cool": 4, "cost": 2, "target": "cone", "shots": 3, "go": "Confirm",
		"desc": "Overwatch: double-width cone\nShots: up to 3\nAim: no overwatch penalty\nCooldown: 4 turns"},
	# ---- an officer's, from the lieutenant's step (Casper, Dec 23)
	"reserves": {"name": "Send the Reserves", "short": "Reserves", "icon": "reserves", "uses": 1, "cost": 2, "target": "self", "men": 2, "go": "Call them in",
		"desc": "Arrive: 2 clones, at the landing zone\nCost: full turn\nUses: 1"},
	"again": {"name": "Do It Again", "short": "Again", "icon": "again", "uses": 1, "cost": 1, "target": "ally", "range": 10.0, "go": "Give order",
		"desc": "Target: 1 clone in sight\nEffect: all abilities ready again, full uses\nCost: 1 action\nUses: 1"},
	# ---- what the leader can shout (Casper, Dec 22: the rank system; BattleCommand)
	"order_move": {"name": "Move It", "icon": "order_move", "uses": 1, "cost": 0, "target": "ally", "range": 99.0, "go": "Give order",
		"desc": "Target: 1 clone, any range\nEffect: +1 action\nCost: free\nUses: 1"},
	"order_up": {"name": "Everybody Up", "short": "All up", "icon": "order_up", "uses": 1, "cost": 0, "target": "all", "range": 99.0, "heal": 3, "go": "Give order",
		"desc": "Downed clones: up, 3 health\nOthers: heal 2\nCost: free\nUses: 1"},
	"order_charge": {"name": "Charge", "icon": "order_charge", "uses": 1, "cost": 0, "target": "all", "range": 99.0, "go": "Give order",
		"desc": "Everyone: +1 move, +10 aim\nDuration: this turn\nCost: free\nUses: 1 (Lieutenant and up: 2)"},
	"order_dig": {"name": "Dig In", "icon": "order_dig", "uses": 1, "cost": 0, "target": "all", "range": 99.0, "go": "Give order",
		"desc": "Enemies: -15 aim\nDuration: 1 turn\nCost: free\nUses: 1 (Lieutenant and up: 2)"},
	"order_kit": {"name": "Resupply", "icon": "order_kit", "uses": 1, "cost": 0, "target": "all", "range": 99.0, "go": "Hand out",
		"desc": "Everyone: +1 of each item\nCost: free\nUses: 1 (Lieutenant and up: 2)"},
	"order_watch": {"name": "Watch Your Sectors", "short": "Sectors", "icon": "order_watch", "uses": 1, "cost": 0, "target": "all", "range": 99.0, "go": "Give order",
		"desc": "Everyone: overwatch at end of turn, even after firing\nCost: free\nUses: 1 (Lieutenant and up: 2)"},
	"loud": {"name": "Go Loud", "icon": "loud", "uses": 1, "cost": 0, "target": "self",
		"desc": "Effect: +1 action, shots cost 1 action this turn\nCost: free\nUses: 1"},
}

## Each class's own buttons (Casper, Dec 18: infantry gets the grenade, the rest
## as proposed). A merged class has one from each half.
const FOR_CLASS := {
	"infantry": ["grenade"], "ordnance": ["detonators"], "medic": ["medkit"], "sniper": ["pistol", "sprint"],
	"signaller": ["rally"], "mp": ["stun", "shield"], "arf": ["mark", "sprint"], "barc": ["sprint"],
	"pilot": ["strafe"], "arc": ["grenade"], "commando": ["grenade"], "heavy": ["suppress"],
}

## Slicing locked doors and taking over turrets: Signallers, and anyone the
## tracker calls a slicer, engineer or tech.
static func can_slice(t: Dictionary) -> bool:
	if Classes.of(t) == "signaller":
		return true
	var role := String(t.get("role", "")).to_lower()
	return "slicer" in role or "engineer" in role or "tech" in role


static func class_buttons(cls: String) -> Array:
	return FOR_CLASS.get(Classes.now(cls), ["grenade"])


static func info(id: String) -> Dictionary:
	return UTIL.get(id, {})


## Overwatch cone by weapon: half-angle in degrees and reach (x his range).
const CONE := {"rifle": [20.0, 0.75], "sniper": [12.0, 1.0], "pistol": [22.0, 0.75], "dc15a": [16.0, 0.85], "twin": [26.0, 0.6], "z6": [28.0, 0.75]}
## Casper, Dec 21: "make the overwatch cones considerably smaller for those
## not recon or spotter or anything like that". The scouts keep the wide
## watch (80 degrees, their whole range); so does a gun turret, which can't
## move. Everyone else, droids too, watches a narrow lane.
const CONE_WIDE := [40.0, 1.0]
const CONE_SHARP := [15.0, 1.0]        # a sharpshooter droid's: a long lane
const SCOUTS := ["arf", "barc"]


## The cone a unit watches: [half-angle in degrees, reach as a share of his range].
static func cone(u: Dictionary) -> Array:
	var t: Dictionary = u.get("t", {})
	if u.get("turret", false) or (not t.get("droid", false) and Classes.of(t) in SCOUTS):
		return CONE_WIDE
	if u.get("kind", "") == "sharp":
		return CONE_SHARP
	return CONE.get(String(u.get("weapon", "rifle")), CONE.rifle)


## The square a grenade lands on (3x3; size 2 = 5x5).
static func blast_cells(c: Vector2i, size := 1) -> Array:
	var out := []
	for dx in range(-size, size + 1):
		for dy in range(-size, size + 1):
			out.append(c + Vector2i(dx, dy))
	return out


## The 5 tiles a strafing run covers: across the field (the gunship comes in
## from the flank, along a row). half 3 = 7 tiles.
static func strafe_cells(c: Vector2i, half := 2) -> Array:
	var out := []
	for dx in range(-half, half + 1):
		out.append(c + Vector2i(dx, 0))
	return out
