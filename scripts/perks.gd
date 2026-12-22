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
		[{"id": "inf_drilled", "name": "Drilled", "desc": "+2 health. Kamino's training sticks."},
		{"id": "inf_shoulder", "name": "Shoulder to Shoulder", "desc": "+10 aim while another clone stands right next to him."}],
		[{"id": "inf_fire_move", "name": "Fire and Move", "desc": "If his first action is a shot, he still has one move left after it."},
		{"id": "inf_bandolier", "name": "Bandolier", "desc": "One more thermal detonator in every battle."}],
		[{"id": "inf_suppress", "name": "Suppressing Fire", "gives": "suppress"},
		{"id": "inf_double", "name": "Double Tap", "gives": "double"}],
		[{"id": "inf_hold", "name": "Hold the Line", "desc": "The first time he'd go down in a battle he stays up with 1 health, and he gets a third action on his next turn."}],
	],
	"mp": [
		[{"id": "mp_steadfast", "name": "Steadfast", "desc": "+50% health when he defends one of your own worlds."},
		{"id": "mp_cq", "name": "Close Quarters", "desc": "+1 damage against droids within 4 tiles."}],
		[{"id": "mp_bolt", "name": "Restraining Bolt", "desc": "A droid he stuns stays locked up for two turns, not one."},
		{"id": "mp_home", "name": "Home Territory", "desc": "On your own worlds: +3 range and +1 move. He knows every corner."}],
		[{"id": "mp_checkpoint", "name": "Checkpoint", "gives": "checkpoint"},
		{"id": "mp_baton", "name": "Stun Baton", "gives": "baton"}],
		[{"id": "mp_nobody", "name": "Nobody Gets Past", "desc": "His overwatch shots lose no aim, and a droid he hits with one stops dead where it is."}],
	],
	"medic": [
		[{"id": "medic_stim", "name": "Field Stim", "desc": "His first medkit in a battle heals 3 more, even past full health."},
		{"id": "medic_prep", "name": "Pre-Battle Check-Up", "desc": "Everyone who lands with him starts with +1 health and takes a turn longer to bleed out."}],
		[{"id": "medic_reach", "name": "Bacta Spray", "desc": "His medkit reaches a clone up to 4 tiles away, as long as he can see him."},
		{"id": "medic_pouch", "name": "Deep Pouches", "desc": "One more medkit, and every one of them heals 1 more."}],
		[{"id": "medic_revive", "name": "Back on Your Feet", "gives": "revive"},
		{"id": "medic_bacta", "name": "Bacta Bomb", "gives": "bacta"}],
		[{"id": "medic_guardian", "name": "Not on My Watch", "desc": "The first clone to go down in a battle is stable at once: he won't bleed out."}],
	],
	"spotter": [
		[{"id": "spot_mark", "name": "Target Marked", "desc": "The whole squad gets +5 aim against any droid he can see."},
		{"id": "spot_range", "name": "Range Finder", "desc": "The squad can shoot at a marked droid from 2 tiles further away."}],
		[{"id": "spot_weak", "name": "Weak Points", "desc": "Every shot at a marked droid does 1 more damage."},
		{"id": "spot_quick", "name": "Quick Eyes", "desc": "His first mark each turn costs no action."}],
		[{"id": "spot_flare", "name": "Flare", "gives": "flare"},
		{"id": "spot_mission", "name": "Fire Mission", "gives": "firemission"}],
		[{"id": "spot_barrage", "name": "Forward Observer", "desc": "When you land on their worlds he calls in your ships first: 2 orbital hits on the droids before the fight starts."}],
	],
	"sniper": [
		[{"id": "snip_steady", "name": "Steady Aim", "desc": "+15 aim if he hasn't moved this turn."},
		{"id": "snip_draw", "name": "Quick Draw", "desc": "His sidearm does 1 more damage, and the first shot with it each turn costs no action."}],
		[{"id": "snip_deadeye", "name": "Deadeye", "desc": "One hit in four does double damage."},
		{"id": "snip_ghost", "name": "Ghost", "desc": "Droids 8 or more tiles away get -20 aim against him."}],
		[{"id": "snip_head", "name": "Headshot", "gives": "headshot"},
		{"id": "snip_zone", "name": "Kill Zone", "gives": "killzone"}],
		[{"id": "snip_one", "name": "One Shot, One Kill", "desc": "Dropping a droid with his rifle gives him an action back. Twice a turn at most."}],
	],
	"signaller": [
		[{"id": "sig_loud", "name": "Loud and Clear", "desc": "He can rally twice in a battle."},
		{"id": "sig_net", "name": "Battle Net", "desc": "Clones within 5 tiles of him get +5 aim and +5 crit chance."}],
		[{"id": "sig_jam", "name": "Jamming Field", "desc": "Droids within 6 tiles of him get -10 aim. Their orders come through as noise."},
		{"id": "sig_remote", "name": "Remote Slicer", "desc": "He slices terminals and locked doors from up to 4 tiles away, and a lock only takes him one action."}],
		[{"id": "sig_slice", "name": "Slice Droid", "gives": "slice"},
		{"id": "sig_fallin", "name": "On the Double", "gives": "fallin"}],
		[{"id": "sig_blackout", "name": "Blackout", "gives": "blackout"}],
	],
	"recon": [
		[{"id": "rec_light", "name": "Light Feet", "desc": "Overwatch shots at him get -25 aim."},
		{"id": "rec_path", "name": "Pathfinder", "desc": "The whole squad gets +1 move for the first three turns."}],
		[{"id": "rec_flank", "name": "Outflank", "desc": "+15 aim and +1 damage against a droid with no cover from him."},
		{"id": "rec_quiet", "name": "Quiet Step", "desc": "Droids on guard only notice him from 3 tiles away. His shots still wake them."}],
		[{"id": "rec_smoke", "name": "Smoke", "gives": "smoke"},
		{"id": "rec_dart", "name": "Sensor Dart", "gives": "dart"}],
		[{"id": "rec_first", "name": "First Strike", "desc": "His first rifle shot in every battle can't miss and does double damage."}],
	],
	"pilot": [
		[{"id": "pil_suit", "name": "Flight Suit", "desc": "+1 health, and explosions only do him half their damage."},
		{"id": "pil_long", "name": "Long Pass", "desc": "His strafing run rakes 7 tiles, not 5."}],
		[{"id": "pil_second", "name": "Second Pass", "desc": "He can call two strafing runs in a battle."},
		{"id": "pil_rockets", "name": "Rockets Hot", "desc": "His strafing runs do 1 more damage and blow cover away."}],
		[{"id": "pil_supply", "name": "Supply Drop", "gives": "supply"},
		{"id": "pil_dustoff", "name": "Dust-Off", "gives": "dustoff"}],
		[{"id": "pil_station", "name": "Gunship on Station", "desc": "His gunship stays overhead: every second turn it hits a droid for 2, unless they hold the sky."}],
	],
	"riot": [
		[{"id": "riot_plate", "name": "Thick Plates", "desc": "The first two hits he takes in a battle only do 1 damage each."},
		{"id": "riot_taunt", "name": "Come and Get It", "desc": "While his shield is up, droids within 7 tiles go for him first."}],
		[{"id": "riot_wall", "name": "Moving Wall", "desc": "While his shield is up, clones right next to him count as behind half cover."},
		{"id": "riot_quick", "name": "Quick Shield", "desc": "Raising the shield only takes one action, so he can still shoot from behind it."}],
		[{"id": "riot_bash", "name": "Shield Bash", "gives": "bash"},
		{"id": "riot_phalanx", "name": "Phalanx", "gives": "phalanx"}],
		[{"id": "riot_rock", "name": "Immovable", "desc": "+2 health. Behind his shield every hit does 1 less and none of them crit."}],
	],
	"ordnance": [
		[{"id": "ord_arm", "name": "Strong Arm", "desc": "+3 range on everything he throws."},
		{"id": "ord_satchel", "name": "Full Satchel", "desc": "One more thermal detonator in every battle."}],
		[{"id": "ord_shaped", "name": "Shaped Charges", "desc": "His explosions do 2 more to super battle droids, droidekas and turrets."},
		{"id": "ord_safe", "name": "Danger Close", "desc": "His explosions never hurt your own men."}],
		[{"id": "ord_popper", "name": "Droid Popper", "gives": "popper"},
		{"id": "ord_rocket", "name": "Rocket", "gives": "rocket"}],
		[{"id": "ord_chain", "name": "Chain Reaction", "desc": "A droid his explosions destroy goes up as well: 2 damage to every droid next to it."}],
	],
	"arc": [
		[{"id": "arc_close", "name": "Close Assault", "desc": "+10 aim and +20 crit chance within 4 tiles."},
		{"id": "arc_lead", "name": "Lead from the Front", "desc": "Clones within 4 tiles of him get +5 aim and +10 crit chance."}],
		[{"id": "arc_ready", "name": "Ever Ready", "desc": "If he hasn't fired by the end of your turn, he goes on overwatch by himself, whatever he did."},
		{"id": "arc_evade", "name": "Hard to Pin", "desc": "Moved 4 tiles or more this turn? Droids get -15 aim against him until your next one."}],
		[{"id": "arc_run", "name": "Run and Gun", "gives": "rungun"},
		{"id": "arc_fan", "name": "Fan the Pistols", "gives": "fan"}],
		[{"id": "arc_untouch", "name": "Untouchable", "desc": "When he drops a droid, the next shot that would hit him misses."}],
	],
	"arf": [
		[{"id": "arf_camo", "name": "Camouflage", "desc": "Droids 6 or more tiles away get -15 aim against him."},
		{"id": "arf_track", "name": "Tracker", "desc": "+15 aim against a droid that is marked or already damaged."}],
		[{"id": "arf_ambush", "name": "Ambusher", "desc": "His overwatch shots lose no aim and can crit."},
		{"id": "arf_tell", "name": "Tell-Tale", "desc": "Every droid he hits is marked for the squad until your next turn."}],
		[{"id": "arf_probe", "name": "Recon Probe", "gives": "probe"},
		{"id": "arf_mine", "name": "Snare Mine", "gives": "mine"}],
		[{"id": "arf_eyes", "name": "Eyes of the Legion", "desc": "The whole squad gets +15 crit chance against every droid he can see."}],
	],
	"barc": [
		[{"id": "barc_momentum", "name": "Momentum", "desc": "+3 aim for every tile he has moved this turn, up to +15."},
		{"id": "barc_slip", "name": "Slippery", "desc": "The first overwatch shot at him each turn always misses."}],
		[{"id": "barc_wind", "name": "Second Wind", "desc": "He can sprint twice in a battle."},
		{"id": "barc_drive", "name": "Drive-By", "desc": "Dropping a droid gives him one more move. Once a turn."}],
		[{"id": "barc_cable", "name": "Tow Cable", "gives": "cable"},
		{"id": "barc_sticky", "name": "Sticky Charge", "gives": "sticky"}],
		[{"id": "barc_throttle", "name": "Full Throttle", "desc": "A dash only costs him one action."}],
	],
	"commando": [
		[{"id": "cmdo_shield", "name": "Katarn Shield", "desc": "A personal shield takes the first 3 damage in every battle."},
		{"id": "cmdo_alone", "name": "Squad of One", "desc": "+15 aim and +10 crit chance while no other clone is within 4 tiles."}],
		[{"id": "cmdo_cells", "name": "Hot Cells", "desc": "Every shot does 1 more damage."},
		{"id": "cmdo_hard", "name": "Hard Target", "desc": "Shots at him get -10 aim and never crit."}],
		[{"id": "cmdo_armour", "name": "Anti-Armour Round", "gives": "antiarmour"},
		{"id": "cmdo_loud", "name": "Go Loud", "gives": "loud"}],
		[{"id": "cmdo_clear", "name": "Clear the Room", "desc": "Shooting costs him one action, not the whole turn."}],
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
		return "Not one he can swap to."
	if t.has("fell"):
		return "He's gone."
	var cost := swap_cost(t)
	if int(Game.credits[Game.REPUBLIC]) < cost:
		return "A swap costs %d credits. You have %d." % [cost, int(Game.credits[Game.REPUBLIC])]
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
