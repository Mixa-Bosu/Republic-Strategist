class_name Abilities
extends RefCounted
## The XCOM-style action bar of a ground battle (Casper, Dec 18):
##   1 Shoot      aim at a droid (or click it), swap targets, click again or FIRE
##   2 Overwatch  a cone: the first enemy who moves inside it gets shot
##   3 Interact   doors, terminals, lockers, captives, consoles
##   4 Utility    one per class (Casper: the grenade goes to infantry)
##   5, 6         what his perks added (Casper, Dec 22; scripts/perks.gd "gives")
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
		"desc": "Thrown up to 7 tiles. A 3x3 blast: 3 damage in the middle, 2 around it, your own men included. Blows crates and rocks away."},
	"detonators": {"name": "Thermal Detonators", "short": "Detonators", "icon": "grenade", "uses": 2, "cost": 2, "target": "zone", "range": 8.0,
		"dmg": 4, "edge": 3,
		"desc": "Ordnance carries two, and packs them hot: 4 damage in the middle of the 3x3, 3 around it. Thrown up to 8 tiles. Blows cover away."},
	"medkit": {"name": "Medkit", "icon": "medkit", "uses": 3, "cost": 1, "target": "near", "range": 1.5, "heal": 3,
		"desc": "+3 HP to himself or a clone right next to him. Three per battle. Doesn't end his turn."},
	"mark": {"name": "Mark Target", "short": "Mark", "icon": "mark", "uses": -1, "cost": 1, "target": "enemy", "range": 14.0,
		"desc": "Macrobinoculars on a droid he can see: the squad gets +15 aim and +15 crit chance against it until your next turn. Doesn't end his turn."},
	"pistol": {"name": "Sidearm", "icon": "pistol", "uses": -1, "cost": 1, "target": "enemy", "range": 7.0, "dmg": 2,
		"desc": "A DC-17 hand blaster: 2 damage, deadly up close, poor past 5 tiles. Doesn't end his turn."},
	"rally": {"name": "Rally", "icon": "rally", "uses": 1, "cost": 1, "target": "ally", "range": 10.0,
		"desc": "Comms up: a clone he can see who has already acted gets one more action. Once per battle."},
	"stun": {"name": "Stun Shot", "short": "Stun", "icon": "stun", "uses": 2, "cost": 2, "target": "enemy", "range": 7.0,
		"desc": "A stun round. If it hits, the droid locks up and skips its next turn (and is easier to hit). Two per battle."},
	"shield": {"name": "Shield Up", "short": "Shield", "icon": "shield", "uses": -1, "cost": 2, "target": "self",
		"desc": "Riot shield planted: full cover from every side until his next turn. Ends his turn."},
	"sprint": {"name": "Sprint", "icon": "sprint", "uses": 1, "cost": 0, "target": "self",
		"desc": "+1 action this turn, free. Once per battle."},
	"strafe": {"name": "LAAT Strafing Run", "short": "LAAT Run", "icon": "strafe", "uses": 1, "cost": 2, "target": "line", "dmg": 2,
		"desc": "He talks a gunship onto a line of 5 tiles across the field: 2 damage to everyone on it. Once per battle, and not while they hold the sky."},
	# ---- from the sergeant's step of the perk trees (Casper, Dec 22)
	"suppress": {"name": "Suppressing Fire", "short": "Suppress", "icon": "suppress", "uses": -1, "cool": 2, "cost": 2, "target": "enemy", "range": 0.0, "go": "Pin it",
		"desc": "Pins a droid down until your next turn: -40 aim for it, and he fires if it moves. Ready again after 2 turns."},
	"double": {"name": "Double Tap", "icon": "double", "uses": -1, "cool": 3, "cost": 2, "target": "enemy", "range": 0.0, "go": "Fire twice", "aim": -10,
		"desc": "Two shots at the same droid, each at -10 aim. Ready again after 3 turns."},
	"checkpoint": {"name": "Checkpoint", "icon": "checkpoint", "uses": -1, "cool": 2, "cost": 2, "target": "self", "reach": 6.0, "shots": 2,
		"desc": "He watches every way at once, 6 tiles round: the first two droids to move there get shot. Ready again after 2 turns."},
	"baton": {"name": "Stun Baton", "icon": "baton", "uses": -1, "cool": 2, "cost": 1, "target": "enemy", "range": 1.5, "dmg": 2, "go": "Hit it",
		"desc": "A droid right next to him takes 2 damage and skips its next turn. Never misses, and doesn't end his turn. Ready again after 2 turns."},
	"revive": {"name": "Back on Your Feet", "short": "Revive", "icon": "revive", "uses": 1, "cost": 1, "target": "down", "range": 1.5, "heal": 3, "go": "Get him up",
		"desc": "A clone who's down next to him stands up again with 3 health, fit to fight. Once per battle."},
	"bacta": {"name": "Bacta Bomb", "icon": "bacta", "uses": 1, "cost": 1, "target": "zone", "range": 7.0, "heal": 3, "go": "Throw",
		"desc": "A canister of bacta mist: +3 health to every clone in a 3x3, up to 7 tiles away. Doesn't end his turn. Once per battle."},
	"flare": {"name": "Flare", "icon": "flare", "uses": 2, "cost": 1, "target": "zone", "range": 10.0, "go": "Light it up",
		"desc": "Lights up a 3x3: droids in it can't hide and get nothing from their cover until your next turn. Doesn't end his turn. Two per battle."},
	# ---- everybody has one, at night (FieldAir)
	"torch": {"name": "Hand Flare", "short": "Flare", "icon": "torch", "uses": 1, "cost": 1, "target": "zone", "size": 2, "range": 8.0, "go": "Throw",
		"desc": "Lights up a 5x5 for two turns, up to 8 tiles away. Whoever is in it is seen from as far as by day, and is easier to hit. Doesn't end his turn. Everyone carries one at night."},
	"firemission": {"name": "Fire Mission", "icon": "firemission", "uses": 1, "cost": 2, "target": "zone", "range": 16.0, "dmg": 4, "edge": 2, "go": "Call it in", "open": true,
		"desc": "Walkers behind your lines shell a 3x3: 4 damage in the middle, 2 around it, your own men included. Blows cover away. Once per battle, not aboard a ship."},
	"headshot": {"name": "Headshot", "icon": "headshot", "uses": -1, "cool": 3, "cost": 2, "target": "enemy", "range": 0.0, "go": "Take the shot", "aim": -15, "more": 2,
		"desc": "One careful shot at -15 aim. If it hits it's always a crit, with 2 more damage on top. Ready again after 3 turns."},
	"killzone": {"name": "Kill Zone", "icon": "killzone", "uses": -1, "cool": 4, "cost": 2, "target": "cone", "shots": 3, "go": "Set it",
		"desc": "A cone twice as wide as his overwatch, and he shoots at every droid that moves in it, up to three. Ready again after 4 turns."},
	"slice": {"name": "Slice Droid", "short": "Slice", "icon": "slice", "uses": 1, "cost": 2, "target": "enemy", "range": 8.0, "go": "Slice it",
		"desc": "A droid turns on its own side: it shoots the droid nearest to it, then locks up for a turn. Doesn't work on their leaders. Once per battle."},
	"fallin": {"name": "On the Double", "short": "Double", "icon": "fallin", "uses": 1, "cost": 1, "target": "all", "range": 6.0, "go": "Move out",
		"desc": "Every other clone within 6 tiles gets one more move this turn. Once per battle."},
	"blackout": {"name": "Blackout", "icon": "blackout", "uses": 1, "cost": 1, "target": "all", "range": 99.0, "go": "Cut them off",
		"desc": "He shuts down their comms: every enemy on the field drops its overwatch and has one action less on its next turn. Doesn't end his turn. Once per battle."},
	"smoke": {"name": "Smoke", "icon": "smoke", "uses": 2, "cost": 1, "target": "zone", "range": 7.0, "go": "Throw",
		"desc": "A cloud over a 3x3 for two turns: shots at anyone inside get -25 aim. Doesn't end his turn. Two per battle."},
	"dart": {"name": "Sensor Dart", "short": "Dart", "icon": "dart", "uses": -1, "cool": 3, "cost": 1, "target": "zone", "size": 2, "range": 10.0, "go": "Fire it",
		"desc": "Finds and marks every droid in a 5x5, even one nobody sees: +15 aim and crit chance against them until your next turn. Doesn't end his turn. Ready again after 3 turns."},
	"supply": {"name": "Supply Drop", "icon": "supply", "uses": 1, "cost": 2, "target": "tile", "range": 8.0, "heal": 2, "go": "Drop it", "open": true, "sky": true,
		"desc": "A gunship drops a crate up to 8 tiles away. Every clone next to it heals 2 and gets one more of everything he carries, and the crate is cover from then on. Once per battle, not while they hold the sky."},
	"dustoff": {"name": "Dust-Off", "icon": "dustoff", "uses": 1, "cost": 1, "target": "down", "range": 99.0, "go": "Lift him out", "open": true, "sky": true,
		"desc": "A gunship lifts out a clone who's down, wherever he lies. He's patched up on the way home and isn't even wounded. Once per battle, not while they hold the sky."},
	"bash": {"name": "Shield Bash", "short": "Bash", "icon": "bash", "uses": -1, "cool": 2, "cost": 1, "target": "enemy", "range": 1.5, "dmg": 2, "push": 2, "go": "Hit it",
		"desc": "Knocks a droid right next to him back 2 tiles, out of its cover: 2 damage, and 2 more if it slams into something. Never misses, and doesn't end his turn. Ready again after 2 turns."},
	"phalanx": {"name": "Phalanx", "icon": "phalanx", "uses": 2, "cost": 2, "target": "self",
		"desc": "Shield up for everyone: he and every clone next to him are in full cover from every side until your next turn. Ends his turn. Two per battle."},
	"popper": {"name": "Droid Popper", "short": "Popper", "icon": "popper", "uses": 2, "cost": 2, "target": "zone", "range": 7.0, "go": "Throw",
		"desc": "An electro-pulse grenade: every droid in a 3x3 skips its next turn, and a droideka's shield goes down. Harmless to clones. Two per battle."},
	"rocket": {"name": "Rocket", "icon": "rocket", "uses": 1, "cost": 2, "target": "zone", "range": 13.0, "dmg": 6, "edge": 3, "go": "Fire",
		"desc": "One rocket, up to 13 tiles: 6 damage in the middle of the 3x3, 3 around it, your own men included. Blows cover away. Once per battle."},
	"rungun": {"name": "Run and Gun", "icon": "rungun", "uses": -1, "cool": 3, "cost": 0, "target": "self", "crit": 20,
		"desc": "One more action this turn, free, and +20 crit chance: dash up to them and still shoot. Ready again after 3 turns."},
	"fan": {"name": "Fan the Pistols", "short": "Fan", "icon": "fan", "uses": -1, "cool": 3, "cost": 2, "target": "all", "range": 7.0, "dmg": 2, "shots": 3, "go": "Fire",
		"desc": "A pistol in each hand: a shot at each of the three nearest droids within 7 tiles, 2 damage each. Ready again after 3 turns."},
	"probe": {"name": "Recon Probe", "short": "Probe", "icon": "probe", "uses": 2, "cost": 1, "target": "all", "range": 99.0, "shots": 3, "go": "Send it",
		"desc": "A probe finds and marks the three nearest droids, wherever they are: +15 aim and crit chance against them until your next turn. Doesn't end his turn. Two per battle."},
	"mine": {"name": "Snare Mine", "short": "Mine", "icon": "mine", "uses": 2, "cost": 1, "target": "tile", "range": 5.0, "dmg": 4, "go": "Lay it",
		"desc": "On a free tile up to 5 away. The first droid to step within a tile of it takes 4 damage and stops there. Doesn't end his turn. Two per battle."},
	"cable": {"name": "Tow Cable", "short": "Cable", "icon": "cable", "uses": -1, "cool": 3, "cost": 1, "target": "enemy", "range": 8.0, "pull": 3, "go": "Reel it in",
		"desc": "Hooks a droid up to 8 tiles away and drags it 3 tiles closer, out of its cover. Doesn't work on turrets. Doesn't end his turn. Ready again after 3 turns."},
	"sticky": {"name": "Sticky Charge", "short": "Charge", "icon": "sticky", "uses": 2, "cost": 1, "target": "enemy", "range": 1.5, "dmg": 5, "edge": 2, "go": "Stick it on",
		"desc": "Slaps a charge on a droid right next to him. When your turn ends it goes off: 5 damage to that droid, 2 to everyone beside it. Doesn't end his turn. Two per battle."},
	"antiarmour": {"name": "Anti-Armour Round", "short": "Anti-Armour", "icon": "antiarmour", "uses": 1, "cost": 2, "target": "enemy", "range": 12.0, "dmg": 7, "edge": 2, "go": "Fire",
		"desc": "One round that can't miss: 7 damage to one droid, straight through any shield, 2 to the droids next to it. Once per battle."},
	# ---- what the leader can shout (Casper, Dec 22: the rank system; BattleCommand)
	"order_move": {"name": "Move It", "icon": "order_move", "uses": 1, "cost": 0, "target": "ally", "range": 99.0, "go": "Shout it",
		"desc": "Sergeant's order: one of the others gets one more action, wherever he is. Costs the sergeant nothing. Once per battle."},
	"order_up": {"name": "Everybody Up", "short": "All up", "icon": "order_up", "uses": 1, "cost": 0, "target": "all", "range": 99.0, "heal": 3, "go": "Shout it",
		"desc": "Warrant officer's order: everyone who's down gets back on his feet with 3 health, and the rest get 2 back. Costs him nothing. Once per battle."},
	"order_charge": {"name": "Charge", "icon": "order_charge", "uses": 1, "cost": 0, "target": "all", "range": 99.0, "go": "Shout it",
		"desc": "A bold officer's order: one more move and +10 aim for everyone until the turn ends. Costs him nothing. Once per battle, twice for a lieutenant or higher."},
	"order_dig": {"name": "Dig In", "icon": "order_dig", "uses": 1, "cost": 0, "target": "all", "range": 99.0, "go": "Shout it",
		"desc": "A careful officer's order: -15 aim for anyone who shoots at any of you, until your next turn. Costs him nothing. Once per battle, twice for a lieutenant or higher."},
	"order_kit": {"name": "Resupply", "icon": "order_kit", "uses": 1, "cost": 0, "target": "all", "range": 99.0, "go": "Hand it out",
		"desc": "A thrifty officer always brings spares: everyone gets one more of everything he carries, like detonators and medkits. Costs him nothing. Once per battle, twice for a lieutenant or higher."},
	"order_watch": {"name": "Watch Your Sectors", "short": "Sectors", "icon": "order_watch", "uses": 1, "cost": 0, "target": "all", "range": 99.0, "go": "Shout it",
		"desc": "A teacher's order: everyone goes on overwatch when your turn ends, even the ones who have fired. Costs him nothing. Once per battle, twice for a lieutenant or higher."},
	"loud": {"name": "Go Loud", "icon": "loud", "uses": 1, "cost": 0, "target": "self",
		"desc": "One more action, free, and until the turn ends every shot costs him one action, not all of them. Once per battle."},
}

## Each class's utility (Casper, Dec 18: infantry gets the grenade, the rest
## as proposed).
const FOR_CLASS := {
	"infantry": "grenade", "ordnance": "detonators", "medic": "medkit", "spotter": "mark", "sniper": "pistol",
	"signaller": "rally", "mp": "stun", "riot": "shield", "recon": "sprint", "arf": "sprint", "barc": "sprint",
	"pilot": "strafe", "arc": "grenade", "commando": "grenade",
}

## Slicing locked doors and taking over turrets: Signallers, and anyone the
## tracker calls a slicer, engineer or tech.
static func can_slice(t: Dictionary) -> bool:
	if Classes.of(t) == "signaller":
		return true
	var role := String(t.get("role", "")).to_lower()
	return "slicer" in role or "engineer" in role or "tech" in role


static func for_trooper(t: Dictionary) -> String:
	return String(FOR_CLASS.get(Classes.of(t), "grenade"))


static func info(id: String) -> Dictionary:
	return UTIL.get(id, {})


## Overwatch cone by weapon: half-angle in degrees and reach (x his range).
const CONE := {"rifle": [20.0, 0.75], "sniper": [12.0, 1.0], "pistol": [22.0, 0.75]}
## Casper, Dec 21: "make the overwatch cones considerably smaller for those
## not recon or spotter or anything like that". The scouts keep the wide
## watch (80 degrees, their whole range); so does a gun turret, which can't
## move. Everyone else, droids too, watches a narrow lane.
const CONE_WIDE := [40.0, 1.0]
const SCOUTS := ["recon", "spotter", "arf", "barc"]


## The cone a unit watches: [half-angle in degrees, reach as a share of his range].
static func cone(u: Dictionary) -> Array:
	var t: Dictionary = u.get("t", {})
	if u.get("turret", false) or (not t.get("droid", false) and Classes.of(t) in SCOUTS):
		return CONE_WIDE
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
