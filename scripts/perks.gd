class_name Perks
extends RefCounted
## Every class's perks (Casper, Dec 22: "Flesh out the perk system for each
## class a little more, improve on the icons and abilities and make them
## rewarding").
##
## Four steps, one for each of the ranks in RANKS. The first three offer two
## perks and he takes ONE of them, so no two medics need be alike; the last
## is the one big thing only his class can do. A step opens with the rank,
## whatever he left open before it.
##   lance corporal, corporal   something that always works
##   sergeant                   a new button on his action bar ("gives")
##   warrant officer            the mastery
##
## What each perk DOES is in scripts/battle/perk_rules.gd (the ones that
## always work) and scripts/battle/abilities.gd (the buttons). Every icon is
## assets/ui/glass/perks/<perk id>.svg, drawn by tools/perk_icons.py; a perk
## that gives a button wears the button's own icon (glass/battle).

const RANKS := ["lance", "corporal", "sergeant", "warrant"]

## Perks that add to his health, and by how much.
const HEALTH := {"inf_drilled": 2, "pil_suit": 1, "riot_rock": 2}

## "gives": the ability (Abilities.UTIL) the perk puts on his action bar.
const TREES := {
	"infantry": [
		[{"id": "inf_drilled", "name": "Drilled", "desc": "Health: +2"},
		{"id": "inf_shoulder", "name": "Shoulder to Shoulder", "desc": "Next to another clone: +10 aim"}],
		[{"id": "inf_fire_move", "name": "Fire and Move", "desc": "After shooting first: 1 move left"},
		{"id": "inf_bandolier", "name": "Bandolier", "desc": "Thermal detonators: +1"}],
		[{"id": "inf_suppress", "name": "Suppressing Fire", "gives": "suppress"},
		{"id": "inf_double", "name": "Double Tap", "gives": "double"}],
		[{"id": "inf_hold", "name": "Hold the Line", "desc": "First time down: stays up, 1 health, 3 actions next turn"}],
	],
	"mp": [
		[{"id": "mp_steadfast", "name": "Steadfast", "desc": "Defending your worlds: +50% health"},
		{"id": "mp_cq", "name": "Close Quarters", "desc": "Within 4 tiles: +1 damage"}],
		[{"id": "mp_bolt", "name": "Restraining Bolt", "desc": "Stun duration: 2 turns"},
		{"id": "mp_home", "name": "Home Territory", "desc": "On your worlds: +3 range, +1 move"}],
		[{"id": "mp_checkpoint", "name": "Checkpoint", "gives": "checkpoint"},
		{"id": "mp_baton", "name": "Stun Baton", "gives": "baton"}],
		[{"id": "mp_nobody", "name": "Nobody Gets Past", "desc": "Overwatch: no aim penalty, a hit stops the droid"}],
	],
	"medic": [
		[{"id": "medic_stim", "name": "Field Stim", "desc": "First medkit: +3 heal, can go over full health"},
		{"id": "medic_prep", "name": "Pre-Battle Check-Up", "desc": "Whole landing party: +1 health, +1 turn to bleed out"}],
		[{"id": "medic_reach", "name": "Bacta Spray", "desc": "Medkit range: 4 tiles"},
		{"id": "medic_pouch", "name": "Deep Pouches", "desc": "Medkits: +1, each heals +1"}],
		[{"id": "medic_revive", "name": "Back on Your Feet", "gives": "revive"},
		{"id": "medic_bacta", "name": "Bacta Bomb", "gives": "bacta"}],
		[{"id": "medic_guardian", "name": "Not on My Watch", "desc": "First clone down: no bleeding out"}],
	],
	"spotter": [
		[{"id": "spot_mark", "name": "Target Marked", "desc": "Squad vs droids in this clone's sight: +5 aim"},
		{"id": "spot_range", "name": "Range Finder", "desc": "Squad vs marked droids: +2 range"}],
		[{"id": "spot_weak", "name": "Weak Points", "desc": "Squad vs marked droids: +1 damage"},
		{"id": "spot_quick", "name": "Quick Eyes", "desc": "First mark each turn: free"}],
		[{"id": "spot_flare", "name": "Flare", "gives": "flare"},
		{"id": "spot_mission", "name": "Fire Mission", "gives": "firemission"}],
		[{"id": "spot_barrage", "name": "Forward Observer", "desc": "Landing on enemy worlds: 2 orbital hits before the battle"}],
	],
	"sniper": [
		[{"id": "snip_steady", "name": "Steady Aim", "desc": "Without moving: +15 aim"},
		{"id": "snip_draw", "name": "Quick Draw", "desc": "Sidearm: +1 damage, first shot each turn free"}],
		[{"id": "snip_deadeye", "name": "Deadeye", "desc": "Hits: 25% chance of double damage"},
		{"id": "snip_ghost", "name": "Ghost", "desc": "Droids 8+ tiles away: -20 aim against this clone"}],
		[{"id": "snip_head", "name": "Headshot", "gives": "headshot"},
		{"id": "snip_zone", "name": "Kill Zone", "gives": "killzone"}],
		[{"id": "snip_one", "name": "One Shot, One Kill", "desc": "Rifle kill: +1 action (2 per turn)"}],
	],
	"signaller": [
		[{"id": "sig_loud", "name": "Loud and Clear", "desc": "Rally uses: 2"},
		{"id": "sig_net", "name": "Battle Net", "desc": "Clones within 5 tiles: +5 aim, +5 crit"}],
		[{"id": "sig_jam", "name": "Jamming Field", "desc": "Droids within 6 tiles: -10 aim"},
		{"id": "sig_remote", "name": "Remote Slicer", "desc": "Slicing range: 4 tiles\nLocks: 1 action"}],
		[{"id": "sig_slice", "name": "Slice Droid", "gives": "slice"},
		{"id": "sig_fallin", "name": "On the Double", "gives": "fallin"}],
		[{"id": "sig_blackout", "name": "Blackout", "gives": "blackout"}],
	],
	"recon": [
		[{"id": "rec_light", "name": "Light Feet", "desc": "Overwatch shots against this clone: -25 aim"},
		{"id": "rec_path", "name": "Pathfinder", "desc": "Whole squad: +1 move, first 3 turns"}],
		[{"id": "rec_flank", "name": "Outflank", "desc": "Droids without cover: +15 aim, +1 damage"},
		{"id": "rec_quiet", "name": "Quiet Step", "desc": "Guard droids notice this clone at 3 tiles"}],
		[{"id": "rec_smoke", "name": "Smoke", "gives": "smoke"},
		{"id": "rec_dart", "name": "Sensor Dart", "gives": "dart"}],
		[{"id": "rec_first", "name": "First Strike", "desc": "First rifle shot: always hits, double damage"}],
	],
	"pilot": [
		[{"id": "pil_suit", "name": "Flight Suit", "desc": "Health: +1\nExplosion damage taken: half"},
		{"id": "pil_long", "name": "Long Pass", "desc": "Strafing run length: 7 tiles"}],
		[{"id": "pil_second", "name": "Second Pass", "desc": "Strafing runs: 2"},
		{"id": "pil_rockets", "name": "Rockets Hot", "desc": "Strafing runs: +1 damage, destroy cover"}],
		[{"id": "pil_supply", "name": "Supply Drop", "gives": "supply"},
		{"id": "pil_dustoff", "name": "Dust-Off", "gives": "dustoff"}],
		[{"id": "pil_station", "name": "Gunship on Station", "desc": "Gunship: 2 damage to a droid every 2nd turn\nNeeds: no enemy air control"}],
	],
	"riot": [
		[{"id": "riot_plate", "name": "Thick Plates", "desc": "First 2 hits: 1 damage each"},
		{"id": "riot_taunt", "name": "Come and Get It", "desc": "Shield up: droids within 7 tiles target this clone"}],
		[{"id": "riot_wall", "name": "Moving Wall", "desc": "Shield up: half cover for adjacent clones"},
		{"id": "riot_quick", "name": "Quick Shield", "desc": "Shield up: costs 1 action"}],
		[{"id": "riot_bash", "name": "Shield Bash", "gives": "bash"},
		{"id": "riot_phalanx", "name": "Phalanx", "gives": "phalanx"}],
		[{"id": "riot_rock", "name": "Immovable", "desc": "Health: +2\nBehind the shield: -1 damage, no crits"}],
	],
	"ordnance": [
		[{"id": "ord_arm", "name": "Strong Arm", "desc": "Throw range: +3"},
		{"id": "ord_satchel", "name": "Full Satchel", "desc": "Thermal detonators: +1"}],
		[{"id": "ord_shaped", "name": "Shaped Charges", "desc": "Explosives vs super battle droids, droidekas, turrets: +2 damage"},
		{"id": "ord_safe", "name": "Danger Close", "desc": "Explosives: no friendly fire"}],
		[{"id": "ord_popper", "name": "Droid Popper", "gives": "popper"},
		{"id": "ord_rocket", "name": "Rocket", "gives": "rocket"}],
		[{"id": "ord_chain", "name": "Chain Reaction", "desc": "Destroyed droids explode: 2 damage to adjacent droids"}],
	],
	"arc": [
		[{"id": "arc_close", "name": "Close Assault", "desc": "Within 4 tiles: +10 aim, +20 crit"},
		{"id": "arc_lead", "name": "Lead from the Front", "desc": "Clones within 4 tiles: +5 aim, +10 crit"}],
		[{"id": "arc_ready", "name": "Ever Ready", "desc": "No shot this turn: automatic overwatch"},
		{"id": "arc_evade", "name": "Hard to Pin", "desc": "After moving 4+ tiles: droids get -15 aim"}],
		[{"id": "arc_run", "name": "Run and Gun", "gives": "rungun"},
		{"id": "arc_fan", "name": "Fan the Pistols", "gives": "fan"}],
		[{"id": "arc_untouch", "name": "Untouchable", "desc": "After a kill: next hit misses"}],
	],
	"arf": [
		[{"id": "arf_camo", "name": "Camouflage", "desc": "Droids 6+ tiles away: -15 aim against this clone"},
		{"id": "arf_track", "name": "Tracker", "desc": "Marked or damaged droids: +15 aim"}],
		[{"id": "arf_ambush", "name": "Ambusher", "desc": "Overwatch: no aim penalty, can crit"},
		{"id": "arf_tell", "name": "Tell-Tale", "desc": "Every hit marks the droid for 1 turn"}],
		[{"id": "arf_probe", "name": "Recon Probe", "gives": "probe"},
		{"id": "arf_mine", "name": "Snare Mine", "gives": "mine"}],
		[{"id": "arf_eyes", "name": "Eyes of the Legion", "desc": "Squad vs droids in this clone's sight: +15 crit"}],
	],
	"barc": [
		[{"id": "barc_momentum", "name": "Momentum", "desc": "Per tile moved: +3 aim (max +15)"},
		{"id": "barc_slip", "name": "Slippery", "desc": "First overwatch shot each turn: misses"}],
		[{"id": "barc_wind", "name": "Second Wind", "desc": "Sprint uses: 2"},
		{"id": "barc_drive", "name": "Drive-By", "desc": "Kill: +1 move (1 per turn)"}],
		[{"id": "barc_cable", "name": "Tow Cable", "gives": "cable"},
		{"id": "barc_sticky", "name": "Sticky Charge", "gives": "sticky"}],
		[{"id": "barc_throttle", "name": "Full Throttle", "desc": "Dash: costs 1 action"}],
	],
	"commando": [
		[{"id": "cmdo_shield", "name": "Katarn Shield", "desc": "Personal shield: absorbs 3 damage per battle"},
		{"id": "cmdo_alone", "name": "Squad of One", "desc": "No clones within 4 tiles: +15 aim, +10 crit"}],
		[{"id": "cmdo_cells", "name": "Hot Cells", "desc": "Damage: +1"},
		{"id": "cmdo_hard", "name": "Hard Target", "desc": "Enemies: -10 aim, no crits against this clone"}],
		[{"id": "cmdo_armour", "name": "Anti-Armour Round", "gives": "antiarmour"},
		{"id": "cmdo_loud", "name": "Go Loud", "gives": "loud"}],
		[{"id": "cmdo_clear", "name": "Clear the Room", "desc": "Shooting: costs 1 action"}],
	],
}

static var _by_id := {}


static func tree(cls: String) -> Array:
	return TREES.get(cls, TREES.infantry)


## A perk by its id, with its class ("cls") and step ("tier") filled in, and
## the words and icon of the button it gives.
static func info(id: String) -> Dictionary:
	if _by_id.is_empty():
		for cls in TREES:
			for tier in TREES[cls].size():
				for p in TREES[cls][tier]:
					var e: Dictionary = p.duplicate()
					e.cls = cls
					e.tier = tier
					e.icon = "perks/" + String(p.id)
					if p.has("gives"):
						var a := Abilities.info(String(p.gives))
						e.icon = "battle/" + String(a.icon)
						e.desc = String(a.desc)
					_by_id[p.id] = e
	return _by_id.get(id, {})


# ---------------------------------------------------------------- a clone's own

## An officer you recruited (Officers) didn't come up through the ranks: the
## ranks that open his steps. The others have all four by the time they're one.
const OFFICER_RANKS := ["2lt", "2lt", "lieutenant", "captain"]


## The rank a step takes, for him.
static func rank_for(t: Dictionary, tier: int) -> String:
	return String(OFFICER_RANKS[tier] if t.get("officer", false) else RANKS[tier])


## His rank opens this many steps.
static func steps(t: Dictionary) -> int:
	return _steps_as(t, String(t.get("rank", "private")))


static func _steps_as(t: Dictionary, rank: String) -> int:
	if not t.get("officer", false):
		return steps_at(rank)
	return OFFICER_RANKS.filter(func(r): return Ranks.order(rank) <= Ranks.order(r)).size()


static func steps_at(rank: String) -> int:
	var order := Ranks.order(rank)
	var n := 0
	for r in RANKS:
		if order <= Ranks.order(r):
			n += 1
	return n


## What he took at this step, or "".
static func taken(t: Dictionary, tier: int) -> String:
	var cls := Classes.of(t)
	for id in t.get("perks", []):
		var p := info(String(id))
		if not p.is_empty() and p.cls == cls and int(p.tier) == tier:
			return String(id)
	return ""


## Every perk he has in the class he is now (switching class keeps the others
## for if he switches back). One a step: a save from when a class had three in
## a row can hold two at the first step, and the second goes back to him as a
## free pick.
static func owned(t: Dictionary) -> Array:
	var out := []
	for tier in RANKS.size():
		var id := taken(t, tier)
		if id != "":
			out.append(id)
	return out


## How a perk stands for him: "owned", "open" (he can take it now), "passed"
## (he took the other one) or "rank" (needs a higher rank).
static func state(t: Dictionary, id: String) -> String:
	var p := info(id)
	if p.is_empty() or p.cls != Classes.of(t):
		return "rank"
	var got := taken(t, int(p.tier))
	if got == id:
		return "owned"
	if got != "":
		return "passed"
	return "open" if int(p.tier) < steps(t) and not t.has("fell") else "rank"


static func take(t: Dictionary, id: String) -> bool:
	if state(t, id) != "open":
		return false
	if not t.has("perks"):
		t.perks = []
	t.perks.append(id)
	return true


## Steps he has the rank for and hasn't picked yet.
static func waiting(t: Dictionary) -> int:
	if t.has("fell") or t.get("droid", false) or t.get("hero", false):
		return 0
	var n := 0
	for tier in steps(t):
		if taken(t, tier) == "":
			n += 1
	return n


## The next rank that opens a step for him ("" when he has them all).
static func next_rank(t: Dictionary) -> String:
	var n := steps(t)
	return rank_for(t, n) if n < RANKS.size() else ""


# ---- changing his mind (Casper, Dec 22: "Credits and they go down a rank")

const SWAP_COST := 50        # credits for every step his rank opens


static func swap_cost(t: Dictionary) -> int:
	return SWAP_COST * maxi(1, steps(t))


## Can he swap to this perk, the one he passed on? "" if so, or why not.
static func swap_shut(t: Dictionary, id: String) -> String:
	if state(t, id) != "passed" or t.get("droid", false) or t.get("hero", false):
		return "Not available for a swap"
	if t.has("fell"):
		return "He's gone."
	var cost := swap_cost(t)
	if int(Game.credits[Game.REPUBLIC]) < cost:
		return "Swap: %d credits. You have %d" % [cost, int(Game.credits[Game.REPUBLIC])]
	return ""


## What he can't do any more a rank lower: the perks of the steps it shuts.
static func swap_loses(t: Dictionary) -> Array:
	var left := _steps_as(t, RankRules.below(t))
	var out := []
	for tier in range(left, RANKS.size()):
		var id := taken(t, tier)
		if id != "":
			out.append(id)
	return out


## The other perk of the pair for the one he has. It costs credits and a rank.
## What came with that rank goes too: he picks again when he has earned it back
## (this very perk, if it was the top one).
static func swap(t: Dictionary, id: String) -> bool:
	if swap_shut(t, id) != "" or not Game.econ.spend(swap_cost(t), 0):
		return false
	t.perks.erase(taken(t, int(info(id).tier)))
	Game.demote(t)
	var left := steps(t)
	t.perks = t.perks.filter(func(x): return info(String(x)).is_empty() or int(info(String(x)).tier) < left)
	take(t, id)
	return true


## Picks for a clone nobody chose for (a test battle, a guest): the first of
## each pair, or the one `lean` asks for (0 or 1).
static func fill(t: Dictionary, lean := 0) -> void:
	for tier in steps(t):
		if taken(t, tier) == "":
			var pair: Array = tree(Classes.of(t))[tier]
			take(t, String(pair[mini(lean, pair.size() - 1)].id))


## His buttons in a battle: the class's own, then what his perks give.
static func abilities(t: Dictionary) -> Array:
	var out := [Abilities.for_trooper(t)]
	for id in owned(t):
		var p := info(id)
		if p.has("gives"):
			out.append(String(p.gives))
	return out
