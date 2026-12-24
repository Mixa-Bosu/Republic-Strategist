class_name Perks
extends RefCounted
## Every class's perks (Casper, Dec 22: "Flesh out the perk system for each
## class a little more, improve on the icons and abilities and make them
## rewarding"), and the officers' own (Dec 23: "Officers should have different
## perks in their officer ranks").
##
## A step opens with a rank, whatever he left open before it, and offers two
## perks: he takes ONE of them, so no two medics need be alike.
##   lance corporal, corporal   something that always works
##   sergeant                   a new button on his action bar ("gives")
##   warrant officer            the mastery, the big thing only his class can
##                              do. Two of them, like every step, and each is
##                              another way to play the class
##   second lieutenant          an officer's: what he does for his men
##   lieutenant                 a button, an order nobody else can give
##   captain                    the officers' mastery
## The first four come from his class (TREES), the last three are the same for
## every officer (OFFICER).
##
## In a merged class the first perk of every step comes from the one old class
## and the second from the other: two paths, and he can cross over at any step.
##
## What each perk DOES is in scripts/battle/perk_rules.gd (the ones that
## always work) and scripts/battle/abilities.gd (the buttons). Every icon is
## assets/ui/glass/perks/<perk id>.svg, drawn by tools/perk_icons.py; a perk
## that gives a button wears the button's own icon (glass/battle).

const RANKS := ["lance", "corporal", "sergeant", "warrant", "2lt", "lieutenant", "captain"]
const CLASS_STEPS := 4       # the first ones in RANKS: his class's. The rest: an officer's

## Perks that add to his health, and by how much.
const HEALTH := {"inf_drilled": 2, "pil_suit": 1, "riot_rock": 2, "hvy_back": 1}

## "gives": the ability (Abilities.UTIL) the perk puts on his action bar.
const TREES := {
	"infantry": [
		[{"id": "inf_drilled", "name": "Drilled", "desc": "Health: +2"},
		{"id": "inf_shoulder", "name": "Shoulder to Shoulder", "desc": "Next to another clone: +10 aim"}],
		[{"id": "inf_fire_move", "name": "Fire and Move", "desc": "After shooting first: 1 move left"},
		{"id": "inf_bandolier", "name": "Bandolier", "desc": "Thermal detonators or RPS-6 rockets: +1"}],
		[{"id": "inf_suppress", "name": "Suppressing Fire", "gives": "suppress"},
		{"id": "inf_double", "name": "Double Tap", "gives": "double"}],
		[{"id": "inf_hold", "name": "Hold the Line", "desc": "First time down: stays up, 1 health, 3 actions next turn"},
		{"id": "inf_return", "name": "Return Fire", "desc": "Shot at on the enemy turn: fires back (2 per turn)"}],
	],
	"mp": [
		[{"id": "mp_cq", "name": "Close Quarters", "desc": "Within 4 tiles: +1 damage"},
		{"id": "riot_plate", "name": "Thick Plates", "desc": "First 2 hits: 1 damage each"}],
		[{"id": "mp_bolt", "name": "Restraining Bolt", "desc": "Stun duration: 2 turns"},
		{"id": "riot_quick", "name": "Quick Shield", "desc": "Shield up: costs 1 action"}],
		[{"id": "mp_checkpoint", "name": "Checkpoint", "gives": "checkpoint"},
		{"id": "riot_bash", "name": "Shield Bash", "gives": "bash"}],
		[{"id": "mp_nobody", "name": "Nobody Gets Past", "desc": "Overwatch: no aim penalty, a hit stops the droid"},
		{"id": "riot_rock", "name": "Immovable", "desc": "Health: +2\nBehind the shield: -1 damage, no crits"}],
	],
	"medic": [
		[{"id": "medic_stim", "name": "Field Stim", "desc": "First medkit: +3 heal, can go over full health"},
		{"id": "medic_prep", "name": "Pre-Battle Check-Up", "desc": "Whole landing party: +1 health, +1 turn to bleed out"}],
		[{"id": "medic_reach", "name": "Bacta Spray", "desc": "Medkit range: 4 tiles"},
		{"id": "medic_pouch", "name": "Deep Pouches", "desc": "Medkits: +1, each heals +1"}],
		[{"id": "medic_revive", "name": "Back on Your Feet", "gives": "revive"},
		{"id": "medic_bacta", "name": "Bacta Bomb", "gives": "bacta"}],
		[{"id": "medic_guardian", "name": "Not on My Watch", "desc": "First clone down: no bleeding out"},
		{"id": "medic_adrenaline", "name": "Adrenaline", "desc": "Medkits: +1 action for the healed clone"}],
	],
	"sniper": [
		[{"id": "snip_steady", "name": "Steady Aim", "desc": "Without moving: +15 aim"},
		{"id": "rec_path", "name": "Pathfinder", "desc": "Whole squad: +1 move, first 3 turns"}],
		[{"id": "snip_deadeye", "name": "Deadeye", "desc": "Hits: 25% chance of double damage"},
		{"id": "rec_flank", "name": "Outflank", "desc": "Droids without cover: +15 aim, +1 damage"}],
		[{"id": "snip_head", "name": "Headshot", "gives": "headshot"},
		{"id": "rec_smoke", "name": "Smoke", "gives": "smoke"}],
		[{"id": "snip_one", "name": "One Shot, One Kill", "desc": "Rifle kill: +1 action (2 per turn)"},
		{"id": "rec_first", "name": "First Strike", "desc": "First rifle shot: always hits, double damage"}],
	],
	"signaller": [
		[{"id": "sig_loud", "name": "Loud and Clear", "desc": "Rally uses: 2"},
		{"id": "sig_net", "name": "Battle Net", "desc": "Clones within 5 tiles: +5 aim, +5 crit"}],
		[{"id": "sig_jam", "name": "Jamming Field", "desc": "Droids within 6 tiles: -10 aim"},
		{"id": "sig_remote", "name": "Remote Slicer", "desc": "Slicing range: 4 tiles\nLocks: 1 action"}],
		[{"id": "sig_slice", "name": "Slice Droid", "gives": "slice"},
		{"id": "sig_fallin", "name": "On the Double", "gives": "fallin"}],
		[{"id": "sig_blackout", "name": "Blackout", "gives": "blackout"},
		{"id": "sig_focus", "name": "Concentrate Fire", "desc": "First shot each turn: 1 clone in range fires at the same droid"}],
	],
	"pilot": [
		[{"id": "pil_suit", "name": "Flight Suit", "desc": "Health: +1\nExplosion damage taken: half"},
		{"id": "pil_long", "name": "Long Pass", "desc": "Strafing run length: 7 tiles"}],
		[{"id": "pil_second", "name": "Second Pass", "desc": "Strafing runs: 2"},
		{"id": "pil_rockets", "name": "Rockets Hot", "desc": "Strafing runs: +1 damage, destroy cover"}],
		[{"id": "pil_supply", "name": "Supply Drop", "gives": "supply"},
		{"id": "pil_dustoff", "name": "Dust-Off", "gives": "dustoff"}],
		[{"id": "pil_station", "name": "Gunship on Station", "desc": "Gunship: 2 damage to a droid every 2nd turn\nNeeds: no enemy air control"},
		{"id": "pil_wing", "name": "Wingman", "desc": "This clone and the nearest one (6 tiles): +10 aim, +10 crit\nEnemy aim against both: -10"}],
	],
	"ordnance": [
		[{"id": "ord_arm", "name": "Strong Arm", "desc": "Throw range: +3"},
		{"id": "ord_satchel", "name": "Full Satchel", "desc": "Thermal detonators or RPS-6 rockets: +1"}],
		[{"id": "ord_shaped", "name": "Shaped Charges", "desc": "Explosives vs super battle droids, droidekas, turrets: +2 damage"},
		{"id": "ord_safe", "name": "Danger Close", "desc": "Explosives: no friendly fire"}],
		[{"id": "ord_popper", "name": "Droid Popper", "gives": "popper"},
		{"id": "ord_rocket", "name": "Rocket", "gives": "rocket"}],
		[{"id": "ord_chain", "name": "Chain Reaction", "desc": "Destroyed droids explode: 2 damage to adjacent droids"},
		{"id": "ord_quick", "name": "Quick Hands", "desc": "Detonators, rockets, droid poppers: cost 1 action"}],
	],
	"heavy": [
		[{"id": "hvy_brace", "name": "Braced", "desc": "Without moving: +10 aim, +15 crit"},
		{"id": "hvy_back", "name": "Strong Back", "desc": "Move: +1\nHealth: +1"}],
		[{"id": "hvy_heads", "name": "Heads Down", "desc": "Every droid shot at: -15 aim, 1 turn"},
		{"id": "hvy_chew", "name": "Chew Through", "desc": "Droids in cover: +1 damage\nShots destroy the target's half cover"}],
		[{"id": "hvy_sweep", "name": "Sweep", "gives": "sweep"},
		{"id": "hvy_wall", "name": "Wall of Fire", "gives": "wall"}],
		[{"id": "hvy_hot", "name": "Barrels Hot", "desc": "Each turn firing without moving: +1 damage (max +3)"},
		{"id": "hvy_nowhere", "name": "Nowhere to Run", "desc": "Every droid shot at: -1 action next turn"}],
	],
	"arc": [
		[{"id": "arc_close", "name": "Close Assault", "desc": "Within 4 tiles: +10 aim, +20 crit"},
		{"id": "arc_lead", "name": "Lead from the Front", "desc": "Clones within 4 tiles: +5 aim, +10 crit"}],
		[{"id": "arc_ready", "name": "Ever Ready", "desc": "No shot this turn: automatic overwatch"},
		{"id": "arc_evade", "name": "Hard to Pin", "desc": "After moving 4+ tiles: droids get -15 aim"}],
		[{"id": "arc_run", "name": "Run and Gun", "gives": "rungun"},
		{"id": "arc_fan", "name": "Fan the Pistols", "gives": "fan"}],
		[{"id": "arc_untouch", "name": "Untouchable", "desc": "After a kill: next hit misses"},
		{"id": "arc_both", "name": "One in Each Hand", "desc": "Every shot: a second droid gets shot too, -15 aim\nNeeds: two pistols"}],
	],
	"arf": [
		[{"id": "arf_camo", "name": "Camouflage", "desc": "Droids 6+ tiles away: -15 aim against this clone"},
		{"id": "spot_mark", "name": "Target Marked", "desc": "Squad vs droids in this clone's sight: +5 aim"}],
		[{"id": "arf_ambush", "name": "Ambusher", "desc": "Overwatch: no aim penalty, can crit"},
		{"id": "spot_weak", "name": "Weak Points", "desc": "Squad vs marked droids: +1 damage"}],
		[{"id": "arf_mine", "name": "Snare Mine", "gives": "mine"},
		{"id": "spot_mission", "name": "Fire Mission", "gives": "firemission"}],
		[{"id": "arf_eyes", "name": "Eyes of the Legion", "desc": "Squad vs droids in this clone's sight: +15 crit"},
		{"id": "spot_barrage", "name": "Forward Observer", "desc": "Landing on enemy worlds: 2 orbital hits before the battle"}],
	],
	"barc": [
		[{"id": "barc_momentum", "name": "Momentum", "desc": "Per tile moved: +3 aim (max +15)"},
		{"id": "barc_slip", "name": "Slippery", "desc": "First overwatch shot each turn: misses"}],
		[{"id": "barc_wind", "name": "Second Wind", "desc": "Sprint uses: 2"},
		{"id": "barc_drive", "name": "Drive-By", "desc": "Kill: +1 move (1 per turn)"}],
		[{"id": "barc_cable", "name": "Tow Cable", "gives": "cable"},
		{"id": "barc_sticky", "name": "Sticky Charge", "gives": "sticky"}],
		[{"id": "barc_throttle", "name": "Full Throttle", "desc": "Dash: costs 1 action"},
		{"id": "barc_speed", "name": "Speed Kills", "desc": "After moving 4+ tiles: +2 damage"}],
	],
	"commando": [
		[{"id": "cmdo_shield", "name": "Katarn Shield", "desc": "Personal shield: absorbs 3 damage per battle"},
		{"id": "cmdo_alone", "name": "Squad of One", "desc": "No clones within 4 tiles: +15 aim, +10 crit"}],
		[{"id": "cmdo_cells", "name": "Hot Cells", "desc": "Damage: +1"},
		{"id": "cmdo_hard", "name": "Hard Target", "desc": "Enemies: -10 aim, no crits against this clone"}],
		[{"id": "cmdo_armour", "name": "Anti-Armour Round", "gives": "antiarmour"},
		{"id": "cmdo_loud", "name": "Go Loud", "gives": "loud"}],
		[{"id": "cmdo_clear", "name": "Clear the Room", "desc": "Shooting: costs 1 action"},
		{"id": "cmdo_blade", "name": "Vibroblade", "gives": "blade"}],
	],
}

## An officer's steps, whatever his class: he looks after the whole squad.
const OFFICER := [
	[{"id": "off_voice", "name": "Command Voice", "desc": "Clones within 8 tiles: +5 aim"},
	{"id": "off_example", "name": "Lead by Example", "desc": "After a kill: whole squad +10 aim this turn"}],
	[{"id": "off_reserves", "name": "Send the Reserves", "gives": "reserves"},
	{"id": "off_again", "name": "Do It Again", "gives": "again"}],
	[{"id": "off_plan", "name": "Battle Plan", "desc": "First turn: whole squad 3 actions"},
	{"id": "off_payback", "name": "Payback", "desc": "First clone down: next turn the squad has 3 actions, +10 aim"}],
]

## Left over from the merge (Dec 23): fourteen perks a pair, room for eight.
## Nobody can take these, but what they do and their icons are still there, so
## one can go back into a tree by moving its line. When Casper is done with
## the classes, whatever is still here can go.
const SHELF := [
	{"id": "mp_steadfast", "name": "Steadfast", "desc": "Defending your worlds: +50% health"},
	{"id": "mp_home", "name": "Home Territory", "desc": "On your worlds: +3 range, +1 move"},
	{"id": "mp_baton", "name": "Stun Baton", "gives": "baton"},
	{"id": "spot_range", "name": "Range Finder", "desc": "Squad vs marked droids: +2 range"},
	{"id": "spot_quick", "name": "Quick Eyes", "desc": "First mark each turn: free"},
	{"id": "spot_flare", "name": "Flare", "gives": "flare"},
	{"id": "snip_draw", "name": "Quick Draw", "desc": "Sidearm: +1 damage, first shot each turn free"},
	{"id": "snip_ghost", "name": "Ghost", "desc": "Droids 8+ tiles away: -20 aim against this clone"},
	{"id": "snip_zone", "name": "Kill Zone", "gives": "killzone"},
	{"id": "rec_light", "name": "Light Feet", "desc": "Overwatch shots against this clone: -25 aim"},
	{"id": "rec_quiet", "name": "Quiet Step", "desc": "Guard droids notice this clone at 3 tiles"},
	{"id": "rec_dart", "name": "Sensor Dart", "gives": "dart"},
	{"id": "riot_taunt", "name": "Come and Get It", "desc": "Shield up: droids within 7 tiles target this clone"},
	{"id": "riot_wall", "name": "Moving Wall", "desc": "Shield up: half cover for adjacent clones"},
	{"id": "riot_phalanx", "name": "Phalanx", "gives": "phalanx"},
	{"id": "arf_track", "name": "Tracker", "desc": "Marked or damaged droids: +15 aim"},
	{"id": "arf_tell", "name": "Tell-Tale", "desc": "Every hit marks the droid for 1 turn"},
	{"id": "arf_probe", "name": "Recon Probe", "gives": "probe"},
]

static var _by_id := {}


## A class's four steps ("officer": the officers' three).
static func tree(cls: String) -> Array:
	return OFFICER if cls == "officer" else TREES.get(Classes.now(cls), TREES.infantry)


## The officers' three steps, in the same shape as a class's.
static func officer_tree() -> Array:
	return OFFICER


## Every step there is for him: his class's four, and an officer's three.
static func steps_of(t: Dictionary) -> Array:
	return tree(Classes.of(t)) + (OFFICER if steps(t) > CLASS_STEPS or RankRules.is_officer(t) else [])


## What a step of his offers: his class's, and an officer's after that.
static func step(t: Dictionary, tier: int) -> Array:
	return tree(Classes.of(t))[tier] if tier < CLASS_STEPS else OFFICER[tier - CLASS_STEPS]


## Does this step end a tree? Then its perks are masteries.
static func is_mastery(tier: int) -> bool:
	return tier == CLASS_STEPS - 1 or tier == RANKS.size() - 1


## "Sniper", "Officer": whose perk it is.
static func owner(id: String) -> String:
	var cls := String(info(id).get("cls", ""))
	return "Officer" if cls == "officer" else String(Classes.info(cls).name)


## The colour of its hexagon.
static func colour(cls: String) -> Color:
	return UITheme.BLUE if cls == "officer" else Color(Classes.info(cls).col)


## A perk by its id, with its class ("cls", "officer" for an officer's) and
## step ("tier", its place in RANKS) filled in, and the words and icon of the
## button it gives.
static func info(id: String) -> Dictionary:
	if _by_id.is_empty():
		for cls in TREES:
			_index(TREES[cls], cls, 0)
		_index(OFFICER, "officer", CLASS_STEPS)
	return _by_id.get(id, {})


static func _index(steps_of: Array, cls: String, from: int) -> void:
	for i in steps_of.size():
		for p in steps_of[i]:
			var e: Dictionary = p.duplicate()
			e.cls = cls
			e.tier = from + i
			e.icon = "perks/" + String(p.id)
			if p.has("gives"):
				var a := Abilities.info(String(p.gives))
				e.icon = "battle/" + String(a.icon)
				e.desc = String(a.desc)
			_by_id[p.id] = e


# ---------------------------------------------------------------- a clone's own

## His rank opens this many steps.
static func steps(t: Dictionary) -> int:
	return steps_at(String(t.get("rank", "private")))


static func steps_at(rank: String) -> int:
	var order := Ranks.order(rank)
	return RANKS.filter(func(r): return order <= Ranks.order(r)).size()


## What he took at this step, or "".
static func taken(t: Dictionary, tier: int) -> String:
	var from := Classes.of(t) if tier < CLASS_STEPS else "officer"
	for id in t.get("perks", []):
		var p := info(String(id))
		if not p.is_empty() and p.cls == from and int(p.tier) == tier:
			return String(id)
	return ""


## Every perk he has in the class he is now, and as an officer (switching class
## keeps the others for if he switches back). One a step: a save from when a
## class had three in a row can hold two at the first step, and the second goes
## back to him as a free pick.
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
	if p.is_empty() or not p.cls in [Classes.of(t), "officer"]:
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


## The next rank that opens a step for him ("" when he has them all, or can't
## climb that far: RankRules.ladder).
static func next_rank(t: Dictionary) -> String:
	var n := steps(t)
	if n >= RANKS.size() or not RANKS[n] in RankRules.ladder(t):
		return ""
	return RANKS[n]


## The halves of the merged classes, by how their perks' ids begin.
const HALVES := {"mp": "mp_", "riot": "riot_", "arf": "arf_", "spotter": "spot_", "sniper": "snip_", "recon": "rec_"}


## A campaign was loaded: a man from before the merge can have perks of both
## halves (he was in one, then in the other). What he took in the one he was in
## last stays his. The other half's, and the ones that didn't make it into the
## merged tree, come back to him as free picks.
static func sync(t: Dictionary) -> void:
	var had: Array = t.get("perks", [])
	if had.is_empty():
		return
	var half: String = HALVES.get(Classes.named(t), "-")
	var first := had.filter(func(x): return String(x).begins_with(half))
	var seen := {}
	t.perks = []
	for x in first + had.filter(func(x): return not x in first):
		var p := info(String(x))
		var at := "%s %d" % [p.get("cls", ""), int(p.get("tier", 0))]
		if not p.is_empty() and not seen.has(at):
			seen[at] = true
			t.perks.append(x)


## Everyone there is, wherever they are.
static func sync_all() -> void:
	for t in RankRules.men() + RankRules.away() + Game.officers.get("pool", []):
		sync(t)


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
	var left := steps_at(RankRules.below(t))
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
			var pair := step(t, tier)
			take(t, String(pair[mini(lean, pair.size() - 1)].id))


## His buttons in a battle: the class's own, then what his perks give.
static func abilities(t: Dictionary) -> Array:
	var out := Abilities.class_buttons(Classes.of(t)).duplicate()
	# (A launcher on his back takes the place of his detonators; Bell's of his one.)
	for k in ["detonators", "grenade"]:
		if k in out and String(Bodygroups.of(t).back) == "rocket":
			out[out.find(k)] = "rps6"
	for id in owned(t):
		var p := info(id)
		if p.has("gives"):
			out.append(String(p.gives))
	return out
