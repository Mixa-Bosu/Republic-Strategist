class_name BattlePerks
extends RefCounted
## What the class perks (scripts/perks.gd) and the buttons they give
## (Abilities.UTIL) do in a ground battle. battle.gd makes one of these for
## every fight and asks it at the right moments: when a unit is made, when a
## shot is worked out, when somebody is hurt or moves, when a turn begins and
## ends. What it looks like is in perk_fx.gd (PerkFx).
##
## Notes it keeps on a unit: abils (his buttons), left {ability: uses},
## cool {ability: the round it is ready again}, legs (extra moves, no good for
## anything else), steps (tiles he moved this turn), fired, quick (free uses
## spent this turn), plates, ward, loud, rush, untouch, pinned (on a droid),
## spur (what gives him his extra aim this turn: an officer's perk),
## answered (how often he has fired back this turn), called (somebody has fired along
## with him this turn).

const REMOTE := 4             # tiles a Remote Slicer works from
const SMOKE := -25
const PIN := -40
const TAUNT := 7.0
const QUIET := 3
const JAM := 6.0
const NET := 5.0
const TARGET := 5             # Target Marked: aim for the whole squad
const FURTHER := 2.0          # Range Finder: tiles, against a marked droid
const FRESH_ROUNDS := 3       # Pathfinder
const STATION := 2            # Gunship on Station: every so many rounds, and what it does
const STATION_DMG := 2
const CHAIN := 2
const RATTLED := -15          # Heads Down: aim, for whoever a Heavy has shot at
const HOT := 3                # Barrels Hot: the most it gets to
const WING := 6.0             # Wingman: how near, and what it is worth
const WING_AIM := 10
const SECOND := -15           # One in Each Hand: the aim of the other pistol
const SPEED := [4, 2]         # Speed Kills: tiles moved, damage
const VOICE := 8.0            # Command Voice: tiles (BattleCommand.STEADY aim)
const SPUR := 10              # Lead by Example and Payback: aim for the squad, one turn

## More of what he carries: perk -> [ability, how many].
const MORE := {"inf_bandolier": ["grenade", 1], "ord_satchel": ["detonators", 1], "medic_pouch": ["medkit", 1],
	"sig_loud": ["rally", 1], "barc_wind": ["sprint", 1], "pil_second": ["strafe", 1]}
## Things you can put in a crate (a supply drop brings one more of each).
const CARRIED := ["grenade", "detonators", "rps6", "medkit", "patch", "stun", "bacta", "flare", "smoke", "popper", "rocket", "mine", "sticky",
	"antiarmour", "probe"]
const THROWN := ["grenade", "detonators", "popper", "smoke", "bacta"]
const BACK := 2               # Return Fire: how often in a turn
const EARLY := 0.6            # ...and how long before the other has finished he starts
const BANGS := ["grenade", "detonators", "rps6", "popper", "rocket"]      # what Quick Hands is about

var b                         # battle.gd (untyped: the two scripts know each other)
var fx: PerkFx
var clouds := []              # smoke: [{cells, until (the last round it hangs there)}]
var flares := []              # [{cells}], gone when your next turn begins
var mines := []               # [{cell, by}]
var charges := []             # sticky charges: [{on, by}]
var _sent := 0                # reserves called in
var payback := ""             # Payback: "" = nobody has gone down yet, "due" = it comes next turn, "done"


func _init(battle) -> void:
	b = battle
	fx = PerkFx.new(battle)


func has(u: Dictionary, id: String) -> bool:
	return (u.get("perks", []) as Array).has(id)


## One of yours who is standing and has it, within `reach` tiles of `at`, or {}.
func near(id: String, at: Vector2i, reach: float, but := {}) -> Dictionary:
	for a in b.units:
		if a.hp > 0 and a.side == Game.REPUBLIC and has(a, id) and not is_same(a, but) and _far(a.cell, at) <= reach:
			return a
	return {}


static func _far(a: Vector2i, c: Vector2i) -> float:
	return Vector2(a).distance_to(Vector2(c))


## A droid, whatever its side (not a pirate or one of the Hutts' men).
static func is_droid(u: Dictionary) -> bool:
	return u.t.get("droid", false) and not u.t.get("hutt", false) and (not u.t.get("pirate", false) or String(u.t.name) == "Pirate Droid") \
		and not u.get("thing", false)


## The ones who give the orders: nobody turns or drags those.
func leads(u: Dictionary) -> bool:
	return u.t.get("boss", false) or is_same(u, b.leader) or u.get("kind", "") == "tactical" or String(u.t.get("look", "")) == "officer" \
		or Ranks.order(String(u.t.get("rank", "private"))) <= Ranks.order("sergeant")


# ================================================================ the start

## Did Cider pack everybody a bacta patch for this fight? (Pods; battle.gd
## _begin asks before anybody is on the field.)
var packed := false


## A clone of yours gets what his perks give him (battle.gd _make_unit).
func arm(u: Dictionary, home: bool) -> void:
	u.perks = Perks.owned(u.t)
	for id in u.perks:
		u.hp += int(Perks.HEALTH.get(id, 0))
	if home and has(u, "mp_steadfast"):
		u.hp = ceili(u.hp * 1.5)
	if home and has(u, "mp_home"):
		u.range += 3
		u.move += 1
	if has(u, "medic_stim"):
		u.stims = 1
	if has(u, "riot_plate"):
		u.plates = 2
	if has(u, "cmdo_shield"):
		u.ward = 3
	u.abils = Perks.abilities(u.t)
	if packed and not u.t.get("ally", false) and not "medkit" in u.abils:
		u.abils.append("patch")
	u.util = String(u.abils[0])
	u.cool = {}
	u.left = {}
	for id in u.abils:
		u.left[id] = int(Abilities.info(id).uses)
	for id in u.perks:
		if MORE.has(id) and u.left.has(MORE[id][0]):
			u.left[MORE[id][0]] = int(u.left[MORE[id][0]]) + int(MORE[id][1])
	if u.left.has("rps6") and (has(u, "ord_satchel") or has(u, "inf_bandolier")):
		u.left.rps6 = int(u.left.rps6) + 1
	if has(u, "hvy_back"):
		u.move += 1


## Everyone is on the field: the perks that help the whole squad.
func landed() -> void:
	var medic: Dictionary = b._ally_perk(Game.REPUBLIC, "medic_prep")
	if not medic.is_empty():
		for u in b.alive(Game.REPUBLIC):
			u.hp += 1
			u.max_hp += 1
		b._log_msg("%s: pre-battle check-up, squad +1 health" % medic.t.name)
	var scout: Dictionary = b._ally_perk(Game.REPUBLIC, "rec_path")
	if not scout.is_empty():
		for u in b.alive(Game.REPUBLIC):
			if int(u.move) > 0:
				u.move = int(u.move) + 1
				u.fresh = true
		b._log_msg("%s: scouted ahead, squad +1 move for %d turns" % [scout.t.name, FRESH_ROUNDS])
	var officer: Dictionary = b._ally_perk(Game.REPUBLIC, "off_plan")
	if not officer.is_empty():
		for u in _squad():
			u.ap = 3
		b._log_msg("%s: battle plan, squad 3 actions this turn" % officer.t.name)
	for p in b.alive(Game.REPUBLIC):
		var mate := wingman(p) if has(p, "pil_wing") else {}
		if not mate.is_empty():
			b._log_msg("Wingmen: %s and %s" % [p.t.name, mate.t.name])


## Your men who are up and can act on an officer's word.
func _squad() -> Array:
	return b.alive(Game.REPUBLIC).filter(func(m): return int(m.move) > 0 and not m.get("turret", false) and not m.get("thing", false) \
		and not m.get("vip", false) and not m.t.get("captive", false) and not b.keeps_still(m))


# ================================================================ turns

## `side`'s turn begins. Returns how long it takes to show.
func turn_began(side: String) -> float:
	if side != Game.REPUBLIC:
		return 0.0
	flares.clear()
	clouds = clouds.filter(func(c): return int(c.until) >= b.round_no)
	fx.clear_field(clouds, mines)
	for u in b.units:
		u.erase("pinned")
		u.erase("rattled")
		if has(u, "hvy_hot"):          # (fired from where he stood last turn: one hotter)
			u.hot = mini(HOT, int(u.get("hot", 0)) + 1) if u.get("fired", false) and int(u.get("steps", 0)) == 0 else 0
		u.erase("halt")
		u.erase("cut_off")
		u.erase("held_down")
		if u.side != side or u.hp <= 0:
			continue
		for k in ["steps", "legs", "extra"]:
			u[k] = 0
		for k in ["fired", "slipped", "drove", "loud", "rush", "sprinted", "spur", "wall", "answered", "called"]:
			u.erase(k)
		u.quick = []
		if u.get("third", false) and int(u.ap) > 0:
			u.ap = 3
			b._log_msg("%s: still standing, 3 actions" % u.t.name)
		u.erase("third")
		if u.get("fresh", false) and b.round_no > FRESH_ROUNDS:
			u.fresh = false
			u.move = int(u.move) - 1
	if payback == "due":
		_pay_back()
	return _on_station()


## Payback: somebody went down since your last turn, and an officer who takes
## that badly is still on his feet.
func _pay_back() -> void:
	payback = "done"
	var officer: Dictionary = b._ally_perk(Game.REPUBLIC, "off_payback")
	if officer.is_empty():
		return
	for m in _squad():
		if int(m.ap) > 0:
			m.ap = 3
			m.spur = "Payback"
			fx.word(m, "Payback", 0.4)
	b._log_msg("[color=#7dff9a]%s: \"That was one of ours!\" Squad: 3 actions, +%d aim this turn[/color]" % [officer.t.name, SPUR])
	fx.shout(officer)


## Gunship on Station: every second round one of theirs gets it from above.
func _on_station() -> float:
	var pilot: Dictionary = b._ally_perk(Game.REPUBLIC, "pil_station")
	if pilot.is_empty() or b.round_no % STATION != 0 or sky_shut() != "":
		return 0.0
	var foes: Array = b.alive(Game.CIS).filter(func(f): return b.in_sight(f) and not f.get("idle", false) and not f.get("thing", false) and not _under(f.cell))
	if foes.is_empty():
		return 0.0
	foes.sort_custom(func(x, y): return _far(x.cell, pilot.cell) < _far(y.cell, pilot.cell))
	var f: Dictionary = foes[0]
	for o in foes:
		if o.hp <= STATION_DMG:      # (one it can finish off, sooner than the nearest)
			f = o
			break
	var hits := [_hit(pilot, f, STATION_DMG, false)]
	b._log_msg("[color=#6fd0ff]%s: gunship attack, %s hit[/color]" % [pilot.t.name, f.t.name])
	return b.view.strafe([f.cell], hits) if b.animate and b.view else 0.0


## Your turn is over: charges go off, and an ARC who held his fire watches.
func turn_over() -> float:
	var t := 0.0
	var list := charges.duplicate()
	charges.clear()
	for c in list:
		t += _charge_blows(c, t)
	for u in b.alive(Game.REPUBLIC):
		if has(u, "arc_ready") and not b.keeps_still(u) and not u.get("fired", false) and (u.ow as Dictionary).is_empty() and int(u.get("stunned", 0)) == 0:
			u.ow = b.cone_for(u, b.ow_default(u))
			b._log_msg("%s: 1 overwatch shot left" % u.t.name)
			if b.animate and b.view:
				b.view.set_overwatch(u, true, float(u.ow.dir))
	return t


## "" if a gunship can get through, or why not.
func sky_shut() -> String:
	if not b.deck.is_empty() or b.tutorial and not Game.planets.has(b.planet_id):
		return "No air support indoors"
	match String(b.orbit.get("state", "none")):
		"theirs":
			return "Enemy airspace: no air support"
		"contested":
			return "Contested airspace: no air support"
	return ""


# ================================================================ shots

## What perks, smoke and fire do to the aim of a shot: [label, n] each.
## cov: the cover the target has against it.
func aim(u: Dictionary, target: Dictionary, dist: float, out: Array, at: Vector2i, reaction: bool, cov: int, wpn: String) -> void:
	if u.side == Game.REPUBLIC:
		var spot: Dictionary = b._ally_perk(Game.REPUBLIC, "spot_mark")
		if not spot.is_empty() and _far(spot.cell, target.cell) <= float(spot.range) and b.line_of_sight(spot.cell, target.cell):
			out.append(["Target Marked", TARGET])
		if not near("sig_net", at, NET, u).is_empty():
			out.append(["Battle Net", 5])
		if not near("arc_lead", at, 4.0, u).is_empty():
			out.append(["Lead from the Front", 5])
		if has(u, "snip_steady") and int(u.get("steps", 0)) == 0 and at == u.cell and not reaction:
			out.append(["Steady Aim", 15])
		if has(u, "hvy_brace") and _braced(u, at):
			out.append(["Braced", 10])
		if has(u, "inf_shoulder") and b.alive(Game.REPUBLIC).any(func(a): return not is_same(a, u) and _far(a.cell, at) <= 1.5):
			out.append(["Shoulder to Shoulder", 10])
		if has(u, "rec_flank") and cov == 0:
			out.append(["Outflank", 15])
		if has(u, "arc_close") and dist <= 4.0:
			out.append(["Close Assault", 10])
		if has(u, "arf_track") and (int(target.get("marked", 0)) > 0 or target.hp < int(target.max_hp)):
			out.append(["Tracker", 15])
		if has(u, "barc_momentum") and int(u.get("steps", 0)) > 0:
			out.append(["Momentum", mini(15, 3 * int(u.steps))])
		if has(u, "cmdo_alone") and _alone(u, at):
			out.append(["Squad of One", 15])
		if u.has("spur"):
			out.append([String(u.spur), SPUR])
		if winged(u, at):
			out.append(["Wingman", WING_AIM])
		if wpn == "second":
			out.append(["Second pistol", SECOND])
		_skill(out, "Aim skill", Skills.aim(u.t))
		if reaction:
			_skill(out, "Awareness", Skills.watch(u.t))
	else:
		_skill(out, "Reflexes", -Skills.dodge(target.t))
		if winged(target, target.cell):
			out.append(["Wingman", -WING_AIM])
		if not near("sig_jam", at, JAM).is_empty():
			out.append(["Jammed", -10])
	b.chain.aim(u, target, at, out)
	if u.get("pinned", false):
		out.append(["Pinned down", PIN])
	elif u.get("rattled", false):
		out.append(["Heads down", RATTLED])
	var n := int(Abilities.info(wpn).get("aim", 0)) if wpn != "" else 0
	if n != 0:
		out.append([String(Abilities.info(wpn).name), n])
	if in_smoke(target.cell):
		out.append(["Smoke", SMOKE])
	if has(target, "snip_ghost") and dist >= 8.0:
		out.append(["Ghost", -20])
	if has(target, "arf_camo") and dist >= 6.0:
		out.append(["Camouflage", -15])
	if has(target, "arc_evade") and int(target.get("steps", 0)) >= 4:
		out.append(["Hard to Pin", -15])
	if has(target, "cmdo_hard"):
		out.append(["Hard Target", -10])
	if reaction and has(target, "rec_light"):
		out.append(["Light Feet", -25])


## What he learned with the other regiments. Not in the tutorial.
func _skill(out: Array, what: String, n: int) -> void:
	if n != 0 and not b.tutorial:
		out.append([what, n])


## The same for crits.
func crits(u: Dictionary, target: Dictionary, dist: float, out: Array, at: Vector2i) -> void:
	if u.side != Game.REPUBLIC:
		return
	if not near("sig_net", at, NET, u).is_empty():
		out.append(["Battle Net", 5])
	if not near("arc_lead", at, 4.0, u).is_empty():
		out.append(["Lead from the Front", 10])
	if has(u, "arc_close") and dist <= 4.0:
		out.append(["Close Assault", 20])
	if has(u, "cmdo_alone") and _alone(u, at):
		out.append(["Squad of One", 10])
	if has(u, "hvy_brace") and _braced(u, at):
		out.append(["Braced", 15])
	if u.get("rush", false):
		out.append(["Run and Gun", int(Abilities.info("rungun").crit)])
	if winged(u, at):
		out.append(["Wingman", WING_AIM])
	for a in b.alive(Game.REPUBLIC):
		if has(a, "arf_eyes") and _far(a.cell, target.cell) <= 14.0 and b.line_of_sight(a.cell, target.cell):
			out.append(["Eyes of the Legion", 15])
			break


## Who flies with this pilot: the nearest of yours to him, or {}. `who` counts
## as standing at `at` (a shot he is still thinking about).
func wingman(p: Dictionary, who := {}, at := Vector2i.ZERO) -> Dictionary:
	var here: Vector2i = at if is_same(p, who) else p.cell
	var best := {}
	var top := WING + 0.001
	for m in b.units:
		if m.hp <= 0 or m.side != Game.REPUBLIC or is_same(m, p) or not _squad_man(m):
			continue
		var d := _far(at if is_same(m, who) else m.cell, here)
		if d < top:
			top = d
			best = m
	return best


## Is he one half of such a pair?
func winged(u: Dictionary, at: Vector2i) -> bool:
	if u.side != Game.REPUBLIC:
		return false
	for p in b.units:
		if p.hp > 0 and p.side == Game.REPUBLIC and has(p, "pil_wing"):
			var mate := wingman(p, u, at)
			if not mate.is_empty() and (is_same(p, u) or is_same(mate, u)):
				return true
	return false


## He hasn't moved this turn, and fires from where he stands.
func _braced(u: Dictionary, at: Vector2i) -> bool:
	return int(u.get("steps", 0)) == 0 and at == u.cell


## Barrels Hot: what it is worth to him now.
func heat(u: Dictionary) -> int:
	return int(u.get("hot", 0)) if has(u, "hvy_hot") and int(u.get("steps", 0)) == 0 else 0


## He can't be critted, whatever the odds say.
func no_crit(target: Dictionary) -> bool:
	return has(target, "cmdo_hard") or (has(target, "riot_rock") and target.get("shield", false))


func _alone(u: Dictionary, at: Vector2i) -> bool:
	return not b.alive(Game.REPUBLIC).any(func(a): return not is_same(a, u) and not a.get("turret", false) and _far(a.cell, at) <= 4.0)


## Is this tile in the light of a flare?
func lit(c: Vector2i) -> bool:
	return flares.any(func(f): return (f.cells as Array).has(c))


## What cover a man has, once shields beside him and flares are counted.
func cover_of(target: Dictionary, cov: int) -> int:
	if target.side == Game.CIS and lit(target.cell):
		return 0
	if target.side == Game.REPUBLIC and cov < b.COVER_HALF:
		for a in b.alive(Game.REPUBLIC):
			if not is_same(a, target) and a.get("shield", false) and has(a, "riot_wall") and _far(a.cell, target.cell) <= 1.5:
				return b.COVER_HALF
	return cov


func in_smoke(c: Vector2i) -> bool:
	return clouds.any(func(s): return (s.cells as Array).has(c))


## What an overwatch shot loses.
func reaction_aim(w: Dictionary, id := "") -> int:
	return 0 if has(w, "mp_nobody") or has(w, "arf_ambush") or w.get("wall", false) or id == "wall" else int(b.REACTION_AIM)


## His first rifle shot of the fight (First Strike).
func first_strike(u: Dictionary, wpn: String, reaction: bool) -> bool:
	return has(u, "rec_first") and wpn == "" and not reaction and not u.get("struck", false)


## Luck he has made himself: this shot at him misses, whatever the odds.
func dodges(target: Dictionary, reaction: bool) -> bool:
	if reaction and has(target, "barc_slip") and not target.get("slipped", false):
		target.slipped = true
		b._log_msg("%s: resisted" % target.t.name)
		return true
	if target.get("untouch", false):
		target.erase("untouch")
		b._log_msg("%s: no damage taken" % target.t.name)
		return true
	return false


## What his perks put on top of his gun's damage against this one, whatever
## the dice say (the aiming card counts it in).
func more_damage(u: Dictionary, target: Dictionary, cov: int) -> int:
	if u.side != Game.REPUBLIC:
		return 0
	var n := heat(u)
	if has(u, "mp_cq") and _far(u.cell, target.cell) <= 4.0:
		n += 1
	if has(u, "cmdo_cells"):
		n += 1
	if has(u, "hvy_chew") and cov > 0:
		n += 1
	if has(u, "rec_flank") and cov == 0:
		n += 1
	if has(u, "barc_speed") and int(u.get("steps", 0)) >= int(SPEED[0]):
		n += int(SPEED[1])
	if int(target.get("marked", 0)) > 0 and not b._ally_perk(Game.REPUBLIC, "spot_weak").is_empty():
		n += 1
	return n


## More damage for a shot that hit.
func damage(u: Dictionary, target: Dictionary, dmg: int, wpn: String, cov: int, reaction: bool) -> int:
	if u.side != Game.REPUBLIC:
		return dmg
	dmg += more_damage(u, target, cov)
	dmg += int(Abilities.info(wpn).get("more", 0)) if wpn != "" else 0
	if target.get("tank", false) and not u.get("tank", false):
		dmg = maxi(1, dmg - Mission.PLATE)      # (blasters. What goes off with a bang isn't slowed down by it)
	if first_strike(u, wpn, reaction):
		dmg *= 2
		b._log_msg("First strike: %s" % u.t.name)
	elif has(u, "snip_deadeye") and wpn != "pistol" and randf() < 0.25:
		dmg *= 2
		b._log_msg("Deadeye: %s, guaranteed hit" % u.t.name)
	return dmg


## Takes `dmg` off somebody, through whatever protects him. Returns what got
## through; what his shield took is in v.warded, and v.lost_watch says whether
## the hit cost a droid its overwatch.
func hurt(v: Dictionary, dmg: int, blast := false) -> int:
	v.warded = 0
	v.lost_watch = b.off_watch(v)
	if dmg <= 0:
		return 0
	if int(v.get("plates", 0)) > 0:
		v.plates = int(v.plates) - 1
		dmg = mini(dmg, 1)
	if has(v, "riot_rock") and v.get("shield", false):
		dmg = maxi(0, dmg - 1)
	if blast and has(v, "pil_suit"):
		dmg = ceili(dmg * 0.5)
	if int(v.get("ward", 0)) > 0:
		v.warded = mini(int(v.ward), dmg)
		v.ward = int(v.ward) - int(v.warded)
		dmg -= int(v.warded)
	v.hp -= dmg
	if v.hp <= 0 and has(v, "inf_hold") and not v.get("held", false):
		v.held = true
		v.hp = 1
		v.third = true
		b._log_msg("[color=#7dff9a]%s: survives with 1 health[/color]" % v.t.name)
	if v.hp <= 0:
		v.ow = {}
		if payback == "" and v.side == Game.REPUBLIC and _squad_man(v):
			payback = "due"
	return dmg


func _squad_man(v: Dictionary) -> bool:
	return not v.get("turret", false) and not v.get("thing", false) and not v.get("vip", false) and not v.t.get("captive", false)


## One of yours has put an enemy down, however he did it.
func felled(u: Dictionary) -> void:
	if has(u, "off_example") and String(u.get("spur", "")) != "Lead by Example":
		for m in _squad():
			m.spur = "Lead by Example"
		b._log_msg("%s leads by example: squad +%d aim this turn" % [u.t.name, SPUR])
		fx.word(u, "Squad +%d aim" % SPUR, 0.9)


## A shot has been fired. had: the actions he had before it.
func shot_fired(u: Dictionary, target: Dictionary, hit: bool, reaction: bool, wpn: String, had: int) -> void:
	if not reaction:
		u.fired = true
		if wpn == "":
			u.struck = true
	if u.side != Game.REPUBLIC:
		return
	if has(u, "hvy_heads") and target.hp > 0 and not target.get("thing", false):
		target.rattled = true
	if has(u, "hvy_nowhere") and not reaction and target.hp > 0 and not target.get("thing", false) and not target.get("held_down", false):
		target.held_down = true
		b._log_msg("%s: -1 action next turn" % target.t.name)
		if b.animate and b.view:
			fx.word(target, "-1 action", b.view.shot_lands(u, target) + 0.7)
	if has(u, "hvy_chew"):
		_chew(u, target)
	if hit and target.hp > 0:
		if has(u, "arf_tell"):
			target.marked = 1
		if reaction and has(u, "mp_nobody"):
			target.halt = true
	if target.hp <= 0:
		if not reaction:
			felled(u)
		if has(u, "arc_untouch"):
			u.untouch = true
		if not reaction:
			if has(u, "barc_drive") and not u.get("drove", false):
				u.drove = true
				u.legs = int(u.get("legs", 0)) + 1
				b._log_msg("%s: +1 move" % u.t.name)
			if has(u, "snip_one") and wpn != "pistol" and int(u.get("extra", 0)) < 2:
				u.extra = int(u.get("extra", 0)) + 1
				u.ap = int(u.ap) + 1
				b._log_msg("One shot, one kill: %s, +1 action" % u.t.name)
	if not reaction and wpn != "pistol" and had >= 2 and has(u, "inf_fire_move"):
		u.legs = int(u.get("legs", 0)) + 1


## One in Each Hand: who gets the other pistol when he shoots at `target`: the
## one he is likeliest to hit, or {}.
func second_target(u: Dictionary, target: Dictionary, reaction := false, wpn := "") -> Dictionary:
	if reaction or wpn != "" or String(u.get("weapon", "")) != "twin" or not has(u, "arc_both"):
		return {}
	return _likeliest(b.alive(Game.CIS).filter(func(f): return not is_same(f, target) and b.in_sight(f) and not f.get("idle", false)),
		func(f): return b.shot_info(u, f, Vector2i(-99, -99), false, "second"))


## Concentrate Fire: which of yours fires at the droid this man has just shot
## at (the one who is likeliest to hit it), or {}.
func fires_along(u: Dictionary, target: Dictionary, reaction := false) -> Dictionary:
	if reaction or not has(u, "sig_focus") or u.get("called", false):
		return {}
	return _likeliest(b.alive(Game.REPUBLIC).filter(func(m): return not is_same(m, u) and _squad_man(m) and not b.keeps_still(m) and not m.get("unarmed", false) and int(m.get("stunned", 0)) == 0),
		func(m): return b.shot_info(m, target, Vector2i(-99, -99), true))


## The one of these with the best shot (`shot` works it out), or {}.
func _likeliest(list: Array, shot: Callable) -> Dictionary:
	var best := {}
	var top := 0
	for x in list:
		var s: Dictionary = shot.call(x)
		if s.ok and int(s.hit) > top:
			top = int(s.hit)
			best = x
	return best


## What a shot brings about, once it has been fired: a clone who fires along,
## or the man they shot at who fires back. delay: when the shot is over (he is
## up while the first one still lowers his gun). Returns how much longer it
## takes.
func answered(u: Dictionary, target: Dictionary, reaction: bool, delay: float) -> float:
	if reaction or u.hp <= 0 or target.hp <= 0:
		return 0.0
	var at := maxf(0.0, delay - EARLY)
	if u.side == Game.REPUBLIC:
		var mate := fires_along(u, target)
		if mate.is_empty():
			return 0.0
		u.called = true
		b._log_msg("[color=#7dff9a]%s: \"Same one, %s!\"[/color]" % [u.t.name, mate.t.name])
		fx.word(mate, "Fires along", at)
		return maxf(0.0, b.shoot(mate, target, true, at) - EARLY)
	if has(target, "inf_return") and int(target.get("answered", 0)) < BACK and int(target.get("stunned", 0)) == 0 and not b.keeps_still(target) and b.in_sight(u) \
			and b.shot_info(target, u, Vector2i(-99, -99), true).ok:
		target.answered = int(target.get("answered", 0)) + 1
		b._log_msg("[color=#7dff9a]%s fires back[/color]" % target.t.name)
		fx.word(target, "Return fire", at)
		return maxf(0.0, b.shoot(target, u, true, at) - EARLY)
	return 0.0


## Has this droid one action less this turn? (Blackout, which also cuts it off
## from the others, or Nowhere to Run)
func one_action(u: Dictionary) -> bool:
	return u.get("cut_off", false) or u.get("held_down", false)


## Adrenaline: whoever gets a medkit is good for one more thing this turn.
func adrenaline(u: Dictionary, m: Dictionary) -> void:
	if not has(u, "medic_adrenaline") or int(m.move) <= 0 or int(m.get("stunned", 0)) > 0:
		return
	m.ap = int(m.ap) + 1
	b._log_msg("[color=#7dff9a]%s: +1 action[/color]" % m.t.name)
	fx.word(m, "+1 action", 1.5)


## Chew Through: the crate or barrel between them doesn't survive it.
func _chew(u: Dictionary, target: Dictionary) -> void:
	var way := Vector2(u.cell - target.cell).normalized()
	for d in b.DIRS4:
		var c: Vector2i = target.cell + d
		if Vector2(d).dot(way) > 0.3 and b.in_bounds(c) and b.grid[c.x][c.y] == b.CRATE and not b._fixed.has(c) and not b.props.any(func(p): return p.cell == c):
			b.grid[c.x][c.y] = b.FLOOR
			b._log_msg("%s: cover destroyed" % u.t.name)
			if b.animate and b.view:
				b.view.after(b.view.shot_lands(u, target), func(): b.view.clear_cover(c))


## What a shot with his own weapon costs: 0 = everything he has left.
func shot_cost(u: Dictionary) -> int:
	return 1 if has(u, "cmdo_clear") or u.get("loud", false) else 0


## One hit from something that isn't a shot, with what it does to the shield
## and the kill put down to whoever did it. An entry for BattleView._blown.
func _hit(u: Dictionary, v: Dictionary, dmg: int, blast := true, how := "blast") -> Dictionary:
	var was: bool = v.hp > 0
	if b.sight != null:
		b.sight.give_away(v)
	var soaked: int = 0 if blast else DroidKinds.soak(v, dmg, false)
	var got := hurt(v, dmg - soaked, blast)
	if was and v.hp <= 0 and not u.is_empty() and v.side != u.side:
		u.kills = int(u.get("kills", 0)) + 1
		if is_same(v, b.leader):
			b._leader_caught("%s downed %s" % [u.t.name, v.t.name])      # (a detonator gets him as well as a shot)
		b.note_kill(u, v, how)
		if u.side == Game.REPUBLIC:
			felled(u)
	return {"u": v, "dmg": got, "soaked": soaked + int(v.warded), "killed": v.hp <= 0, "lost": v.lost_watch}


## An explosion over a 3x3: everyone in it is hurt, crates and rocks go (cover),
## droids near enough wake up. Returns the hits, chain reactions included.
## o: {cover: false = it leaves cover standing, alone: true = only the middle
## tile and droids beside it, above: true = it comes down out of the sky}
func explode(u: Dictionary, c: Vector2i, centre: int, edge: int, o := {}) -> Array:
	var hits := []
	var safe := has(u, "ord_safe")
	var above := bool(o.get("above", false))
	var open: Array = b.blast_over(c, above).filter(func(x): return not (b.mission != null and b.mission.shielded(c, x)))
	for x in open:
		if o.get("cover", true) and b.grid[x.x][x.y] == b.CRATE and not b._fixed.has(x) and not b.props.any(func(p): return p.cell == x):
			b.grid[x.x][x.y] = b.FLOOR
			if b.animate and b.view:
				b.view.clear_cover(x)
	for e in b.in_blast(open, c):
		var v: Dictionary = e[0]
		if (safe and v.side == u.side) or (o.get("alone", false) and v.side == u.side):
			continue
		var dmg: int = b.blast_dmg(c, e[1], centre, edge, above)
		if dmg <= 0:
			continue
		if has(u, "ord_shaped") and DroidKinds.armoured(v):
			dmg += 2
		hits.append(_hit(u, v, dmg))
	if has(u, "ord_chain"):
		var i := 0
		while i < hits.size():
			var h: Dictionary = hits[i]
			i += 1
			if not h.killed or not is_droid(h.u) or h.u.get("chained", false):
				continue
			h.u.chained = true
			for f in b.alive(Game.CIS):
				if _far(f.cell, h.u.cell) <= 1.5 and not _apart(h.u.cell, f.cell):
					hits.append(_hit(u, f, CHAIN))
	b.heard(u, c)
	return hits


## Is there a trench's earth wall between something that goes off on one tile and
## whoever stands on the other?
func _apart(burst: Vector2i, at: Vector2i) -> bool:
	return b.trench != null and b.trench.apart(burst, at)


## "3 hit, 1 droid down. 1 of ours caught in it."
func tally(hits: Array) -> String:
	var who := {}
	for h in hits:
		who[h.u.t.uid] = h.u
	var down: int = who.values().filter(func(v): return v.hp <= 0 and v.side == Game.CIS).size()
	var ours: int = who.values().filter(func(v): return v.side == Game.REPUBLIC).size()
	var lost := hits.filter(func(h): return h.get("lost", false) and h.u.hp > 0).size()
	return "%d hit, %d droid%s destroyed.%s%s" % [who.size(), down, "" if down == 1 else "s",
		" Overwatch lost: %d." % lost if lost > 0 else "",
		" [color=#ff8080]Friendly fire: %d hit.[/color]" % ours if ours > 0 else ""]


# ================================================================ moving

## A mine this one sets off by standing on that tile, or {}.
func mine_near(u: Dictionary, c: Vector2i) -> Dictionary:
	if u.side != Game.CIS:
		return {}
	for m in mines:
		if maxi(absi(m.cell.x - c.x), absi(m.cell.y - c.y)) <= 1 and not _apart(m.cell, c):
			return m
	return {}


## It goes off under him, and he goes no further.
func mine_blows(m: Dictionary, u: Dictionary, delay: float) -> float:
	mines.erase(m)
	var h := _hit(m.by, u, int(Abilities.info("mine").dmg))
	if u.hp > 0:
		u.halt = true
	b._log_msg("[color=#ffd166]%s: hit %s's snare mine, %d damage%s[/color]" % [u.t.name, m.by.t.name, int(h.dmg), "" if u.hp > 0 else ", destroyed"])
	return fx.mine_blows(m, [h], delay)


func _charge_blows(c: Dictionary, delay: float) -> float:
	var on: Dictionary = c.on
	var a := Abilities.info("sticky")
	var hits := explode(c.by, on.cell, int(a.dmg), int(a.edge), {"cover": false})
	b._log_msg("[color=#ffd166]%s: charge detonated.[/color] %s" % [c.by.t.name, tally(hits)])
	return fx.charge_blows(c, hits, delay)


# ================================================================ his buttons

func abils(u: Dictionary) -> Array:
	if u.is_empty() or u.side != Game.REPUBLIC or u.get("turret", false) or u.get("unarmed", false):
		return []
	return u.get("abils", [])


## An ability as he does it: his perks change the numbers.
func ability(u: Dictionary, id: String) -> Dictionary:
	var a := Abilities.info(id)
	if a.is_empty() or (u.get("perks", []) as Array).is_empty():
		return a
	a = a.duplicate()
	if id in THROWN and has(u, "ord_arm"):
		a.range += 3.0
	if id in BANGS and has(u, "ord_quick"):
		a.cost = 1
	match id:
		"medkit":
			if has(u, "medic_reach"):
				a.range = 4.0
			if has(u, "medic_pouch"):
				a.heal += 1
		"pistol":
			if has(u, "snip_draw"):
				a.dmg += 1
				if not "pistol" in u.get("quick", []):
					a.cost = 0
		"mark":
			if has(u, "spot_quick") and not "mark" in u.get("quick", []):
				a.cost = 0
		"shield":
			if has(u, "riot_quick"):
				a.cost = 1
		"strafe":
			if has(u, "pil_rockets"):
				a.dmg += 1
		"antiarmour":
			if shot_cost(u) == 1:
				a.cost = 1
	return a


## How many he has left (-1: as many as he likes).
func left(u: Dictionary, id: String) -> int:
	return int((u.get("left", {}) as Dictionary).get(id, -1))


## Turns until it is ready again.
func wait(u: Dictionary, id: String) -> int:
	return maxi(0, int((u.get("cool", {}) as Dictionary).get(id, 0)) - b.round_no)


## Can he do it now? {ok, why}
func state(u: Dictionary, id: String) -> Dictionary:
	if id == "" or not id in abils(u):
		return {"ok": false, "why": ""}
	var a := ability(u, id)
	if left(u, id) == 0:
		return {"ok": false, "why": "Uses left: 0"}
	var w := wait(u, id)
	if w > 0:
		return {"ok": false, "why": "Cooldown: 1 turn" if w == 1 else "Cooldown: %d turns" % w}
	if int(u.ap) < maxi(1, int(a.cost)):
		return {"ok": false, "why": "Actions left: 0" if int(u.ap) <= 0 else "Needs: %d actions" % int(a.cost)}
	if a.get("still", false) and int(u.get("steps", 0)) > 0:
		return {"ok": false, "why": "Moved this turn"}
	if a.get("open", false) and not b.deck.is_empty():
		return {"ok": false, "why": "Outdoors only"}
	if id == "strafe" or a.get("sky", false):
		var shut := sky_shut()
		if shut != "":
			return {"ok": false, "why": shut}
	if id == "sprint" and u.get("sprinted", false):
		return {"ok": false, "why": "Used this turn"}
	if b.chain.in_force(u, id):
		return {"ok": false, "why": "Order already active"}
	if String(a.target) in ["near", "ally", "enemy", "down", "all"] and targets(u, id).is_empty():
		return {"ok": false, "why": {"medkit": "No wounded in range", "patch": "No wounded in range", "rally": "No target in sight",
			"revive": "No downed clone in range", "dustoff": "No clones down", "fallin": "No clones within 6 tiles",
			"probe": "All droids are marked", "again": "No one in sight has used an ability", "order_move": "Everyone has full actions", "order_up": "No one is down or wounded",
			"order_kit": "No items to refill", "antiarmour": "No one in range" if b.trench == null else "No target outside a trench"}.get(id, "No one in range")}
	return {"ok": true, "why": ""}


## Who it can be used on, or (target "all") whom it will reach.
func targets(u: Dictionary, id: String) -> Array:
	if id.begins_with("order_"):
		return b.chain.targets(u, id)
	var a := ability(u, id)
	var out := []
	var reach := float(a.get("range", 0.0))
	match String(a.get("target", "")):
		"near":
			for m in b.alive(Game.REPUBLIC):
				var close: bool = b._cheb(m.cell, u.cell) <= 1 or (reach > 1.5 and _far(m.cell, u.cell) <= reach and b.line_of_sight(u.cell, m.cell))
				if close and not m.get("turret", false) and not m.get("thing", false) and (m.hp < m.max_hp or int(u.get("stims", 0)) > 0):
					out.append(m)
		"ally" when id == "again":
			for m in _squad():
				if not is_same(m, u) and not spent(m).is_empty() and _far(m.cell, u.cell) <= reach and b.line_of_sight(u.cell, m.cell):
					out.append(m)
		"ally":
			for m in b.alive(Game.REPUBLIC):
				if not is_same(m, u) and not m.get("turret", false) and not m.get("thing", false) and not m.get("holding", false) and not b.keeps_still(m) and int(m.ap) < 2 and int(m.get("stunned", 0)) == 0 \
						and _far(m.cell, u.cell) <= reach and b.line_of_sight(u.cell, m.cell):
					out.append(m)
		"enemy":
			for f in b.alive(Game.CIS):
				if not b.in_sight(f) or not _can_hit(u, f, id, reach):
					continue
				out.append(f)
			out.sort_custom(func(x, y): return _far(x.cell, u.cell) < _far(y.cell, u.cell))
		"down":
			for m in b.units:
				if b.lies(m) and m.side == Game.REPUBLIC and (reach > 50.0 or b._cheb(m.cell, u.cell) <= 1 and b.unit_at(m.cell).is_empty()):
					out.append(m)
		"all":
			match id:
				"fallin":
					for m in b.alive(Game.REPUBLIC):
						if not is_same(m, u) and int(m.move) > 0 and not b.keeps_still(m) and not m.get("turret", false) and not m.get("thing", false) and int(m.get("stunned", 0)) == 0 \
								and _far(m.cell, u.cell) <= reach:
							out.append(m)
				"fan":
					out = b.alive(Game.CIS).filter(func(f): return b.in_sight(f) and b.shot_info(u, f, Vector2i(-99, -99), false, "fan").ok)
				"probe":
					out = b.alive(Game.CIS).filter(func(f): return int(f.get("marked", 0)) == 0 and not f.get("thing", false))
				"blackout":
					out = b.alive(Game.CIS).filter(func(f): return not f.get("thing", false))
			if id != "fallin":
				out.sort_custom(func(x, y): return _far(x.cell, u.cell) < _far(y.cell, u.cell))
				out = out.slice(0, int(a.get("shots", 99)))
	return out


## Do It Again: which of his buttons he'd get back.
func spent(m: Dictionary) -> Array:
	return _own(m).filter(func(k): return wait(m, k) > 0 or (left(m, k) >= 0 and left(m, k) < _full(m, k)))


## His own buttons: not an order, and not the flare everybody carries at night.
func _own(m: Dictionary) -> Array:
	return abils(m).filter(func(k): return k != "torch" and k != "again" and not String(k).begins_with("order_"))


## How many of these he landed with.
func _full(m: Dictionary, id: String) -> int:
	var n := int(Abilities.info(id).uses)
	for p in m.perks:
		if MORE.has(p) and MORE[p][0] == id:
			n += int(MORE[p][1])
	return n


func _can_hit(u: Dictionary, f: Dictionary, id: String, reach: float) -> bool:
	var d := _far(f.cell, u.cell)
	match id:
		"suppress", "double", "headshot":
			return b.shot_info(u, f, Vector2i(-99, -99), false, id if id != "suppress" else "").ok and (id != "suppress" or not f.get("thing", false))
		"baton", "bash", "sticky", "blade":
			# (A charge goes anywhere on a tank's hull.)
			var near: bool = (f.rect as Rect2i).grow(1).has_point(u.cell) if id == "sticky" and f.has("rect") else b._cheb(f.cell, u.cell) <= 1
			return near and not (id == "bash" and f.get("thing", false)) and not (id == "blade" and f.get("tank", false)) \
				and not (id == "sticky" and charges.any(func(c): return is_same(c.on, f)))
		"slice":
			return d <= reach and is_droid(f) and not leads(f) and b.line_of_sight(u.cell, f.cell) and not _nearest_to(f).is_empty()
		"cable":
			return d <= reach and d > 1.5 and int(f.move) > 0 and not f.get("turret", false) and not f.get("thing", false) and b.line_of_sight(u.cell, f.cell) \
				and not _drag_path(f, u.cell, int(Abilities.info("cable").pull)).is_empty()
		"antiarmour":
			var line: Dictionary = b.sight_line(u.cell, f.cell)
			return d <= reach and line.ok and b.flies_into(line.from, f.cell)
		"mark":
			return d <= reach and int(f.get("marked", 0)) <= 0 and b.line_of_sight(u.cell, f.cell)
	# (A stun round and a sidearm: shots like any other.)
	return d <= reach and b.line_of_sight(u.cell, f.cell) and not (b.mission != null and b.mission.shielded(u.cell, f.cell)) \
		and not (id == "stun" and f.get("thing", false))


## Under their energy shield, where nothing from above gets to (Mission.dome).
func _under(c: Vector2i) -> bool:
	return b.mission != null and b.mission.under(c)


## The droid a sliced one would turn on: the nearest it can see, or {}.
func _nearest_to(f: Dictionary) -> Dictionary:
	var best := {}
	for o in b.alive(Game.CIS):
		if is_same(o, f) or not b.sight_line(f.cell, o.cell).ok or _far(o.cell, f.cell) > float(f.range) or b.mission != null and b.mission.shielded(f.cell, o.cell):
			continue
		if best.is_empty() or _far(o.cell, f.cell) < _far(best.cell, f.cell):
			best = o
	return best


## Can he aim it at this tile (zones, lines, single tiles)?
func cell_ok(u: Dictionary, id: String, c: Vector2i) -> bool:
	if not b.in_bounds(c):
		return false
	var a := ability(u, id)
	match String(a.get("target", "")):
		"zone":
			if b.mission != null and (id in ["rocket", "rps6"] and b.mission.shielded(u.cell, c) or id == "firemission" and b.mission.under(c)):
				return false
			if _far(c, u.cell) > float(a.range) or not id in ["rocket", "rps6"]:
				return _far(c, u.cell) <= float(a.range)
			var line: Dictionary = b.sight_line(u.cell, c)
			return c != u.cell and line.ok and b.flies_into(line.from, c)
		"line":
			return not cells(u, id, c).is_empty()
		"tile":
			return _far(c, u.cell) <= float(a.range) and b.walkable(c) and not mines.any(func(m): return m.cell == c) \
				and not b._doors.has(c) and not b.ramps.has(c) and (b.deck.is_empty() or b.line_of_sight(u.cell, c)) \
				and not (id == "supply" and b.trench != null and (b.trench.has(c) or b.trench.mud.has(c)))
	return false


## The tiles it would cover, aimed there.
func cells(u: Dictionary, id: String, c: Vector2i) -> Array:
	var a := ability(u, id)
	var raw := [c]
	match String(a.get("target", "")):
		"zone":
			raw = b.blast_over(c, not id in BANGS, int(a.get("size", 1)))
		"line":
			raw = Abilities.strafe_cells(c, 3 if has(u, "pil_long") else 2).filter(func(x): return not _under(x))
		"tile":
			if id == "mine":
				raw = b.blast_over(c)
	return raw.filter(func(x): return b.in_bounds(x))


## The cone of a button that has one, pointing at `dir`: a wide watch (Kill
## Zone, Wall of Fire), or what a Sweep reaches.
func cone_of(u: Dictionary, id: String, dir: float) -> Dictionary:
	var o: Dictionary = b.cone_for(u, dir)
	var a := Abilities.info(id)
	if a.has("half"):
		o.half = deg_to_rad(float(a.half))
		o.range = float(u.range)
	else:
		o.half = float(o.half) * 2.0
	o.shots = int(a.get("shots", 0))
	return o


## The droids a Sweep that way would shoot at, from one side to the other.
func swept(u: Dictionary, dir: float) -> Array:
	var o := cone_of(u, "sweep", dir)
	var out: Array = b.alive(Game.CIS).filter(func(f): return b.in_sight(f) and absf(angle_difference(dir, Vector2(f.cell - u.cell).angle())) <= float(o.half) + 0.001 \
		and b.shot_info(u, f, Vector2i(-99, -99), false, "sweep").ok)
	out.sort_custom(func(x, y): return angle_difference(dir, Vector2(x.cell - u.cell).angle()) < angle_difference(dir, Vector2(y.cell - u.cell).angle()))
	return out


## Is there any use in it, that way? (A Sweep at nobody is a turn gone.)
func cone_ok(u: Dictionary, id: String, dir: float) -> bool:
	return id != "sweep" or not swept(u, dir).is_empty()


func _sweep(u: Dictionary, dir: float) -> float:
	var t := 0.0
	var end := 0.0
	var list := swept(u, dir)
	b._log_msg("%s: sweep, %d droid%s" % [u.t.name, list.size(), "" if list.size() == 1 else "s"])
	for i in list.size():
		var plan := {}
		if b.animate and b.view:       # (one long burst, from the one to the next)
			b.view.burst(u, {"n": 8} if i == 0 else {"n": 8, "wait": 0.0, "lead": 0.24})
			plan = b.view._shot_plan(u, list[i])
			end = b.view.shot_lands(u, list[i], t)
		b.shoot(u, list[i], false, t, "sweep")
		if not plan.is_empty():
			t += float(plan.lead) + float(plan.gap) * int(plan.n)
	if b.animate and b.view:
		b.view.burst(u, {})
	return end + 0.75


## Pays for it: one use, its cooldown and its actions.
func spend(u: Dictionary, id: String) -> void:
	var a := ability(u, id)
	if left(u, id) > 0:
		u.left[id] = left(u, id) - 1
	if int(a.get("cool", 0)) > 0:
		u.cool[id] = b.round_no + int(a.cool)
	var cost := int(a.cost)
	u.ap = 0 if cost >= 2 else maxi(0, int(u.ap) - cost)
	if cost > 0:
		u.ow = {}
		u.strides = 0
	if not u.has("quick"):
		u.quick = []
	u.quick.append(id)


## The buttons from the perk trees. what: a unit, a tile, an angle (cone) or
## nothing. battle.gd use_util has already made sure of it and paid for it.
## Returns how long it takes to show.
func use(u: Dictionary, id: String, what) -> float:
	if id.begins_with("order_"):
		return b.chain.use(u, id, what)
	var a := ability(u, id)
	var who: String = u.t.name
	match id:
		"suppress":
			what.pinned = true
			u.ow = {"dir": Vector2(what.cell - u.cell).angle(), "half": PI, "range": float(u.range), "only": what}
			u.fired = true
			b._shot_heard(u, what)
			b._log_msg("[color=#ffd166]%s: suppressing %s, %d aim, shot at if it moves[/color]" % [who, what.t.name, PIN])
			return fx.pin(u, what)
		"double":
			var t: float = b.shoot(u, what, false, 0.0, "double")
			if what.hp > 0:
				t += b.shoot(u, what, false, t, "double")
			return t
		"headshot":
			return b.shoot(u, what, false, 0.0, "headshot")
		"checkpoint":
			u.ow = {"dir": 0.0, "half": PI, "range": float(a.reach), "shots": int(a.shots)}
			b._log_msg("%s: checkpoint, 2 overwatch shots" % who)
			return fx.call_self(u, "Checkpoint", b.ow_default(u))
		"killzone", "wall":
			u.ow = cone_of(u, id, float(what))
			u.wall = id == "wall"
			b._log_msg("%s: wide overwatch, 3 shots" % who)
			return fx.call_self(u, String(a.name), float(what))
		"sweep":
			return _sweep(u, float(what))
		"baton":
			var h := _hit(u, what, int(a.dmg), true, "melee")
			b.heard(u, what.cell)
			_stun(u, what)
			b._log_msg("[color=#8fd0ff]%s: baton on %s, %d damage%s[/color]" % [who, what.t.name, int(h.dmg), ", stunned" if what.hp > 0 else ", destroyed"])
			return fx.baton(u, what, h)
		"blade":
			var h := _hit(u, what, int(a.dmg), true, "melee")
			b.heard(u, what.cell)
			if h.killed:
				u.ap = int(u.ap) + 1
			b._log_msg("%s: vibroblade on %s, %d damage%s" % [who, what.t.name, int(h.dmg), ", destroyed: +1 action" if h.killed else ""])
			return fx.blade(u, what, h)
		"bash":
			return _bash(u, what, a)
		"cable":
			var path := _drag_path(what, u.cell, int(a.pull))
			what.cell = path[-1]
			what.ow = {}
			b.heard(u, what.cell)
			b._log_msg("%s: pulled %s %d tile%s closer" % [who, what.t.name, path.size(), "" if path.size() == 1 else "s"])
			return fx.cable(u, what, path)
		"revive":
			what.erase("down")
			what.hp = mini(int(a.heal), int(what.max_hp))
			what.ap = 0
			b._log_msg("[color=#7dff9a]%s: revived %s[/color]" % [who, what.t.name])
			return fx.revive(u, what)
		"dustoff":
			what.down.stable = true
			what.down.out = "lifted"
			b._log_msg("[color=#7dff9a]%s: evacuated by gunship[/color]" % what.t.name)
			return fx.dustoff(u, what)
		"bacta":
			var helped := []
			for x in cells(u, id, what):
				var m: Dictionary = b.unit_at(x)
				if not m.is_empty() and m.side == Game.REPUBLIC and not m.get("turret", false) and not m.get("thing", false):
					var n := mini(int(a.heal), int(m.max_hp) - int(m.hp))
					if n > 0:
						m.hp += n
						helped.append([m, n])
			b._log_msg("[color=#7dff9a]%s: bacta bomb, %d clone%s healed[/color]" % [who, helped.size(), "" if helped.size() == 1 else "s"])
			return fx.bacta(u, what, helped)
		"flare":
			flares.append({"cells": cells(u, id, what)})
			b._log_msg("[color=#ffd166]%s: flare, no enemy cover in the area, 1 turn[/color]" % who)
			return fx.flare(u, what)
		"torch":
			b.air.throw(cells(u, id, what), what)
			b._log_msg("%s: hand flare, area lit for 2 turns" % who)
			return b.view.lights.flare(u, b.air.flares[-1]) if b.animate and b.view and b.view.lights != null else 0.0
		"smoke":
			clouds.append({"cells": cells(u, id, what), "until": b.round_no + 1})
			b._log_msg("%s: smoke, %d aim against anyone inside, 2 turns" % [who, SMOKE])
			return fx.smoke(u, what, clouds[-1])
		"dart", "probe":
			var found: Array = targets(u, id) if id == "probe" else []
			if id == "dart":
				for x in cells(u, id, what):
					var f: Dictionary = b.unit_at(x)
					if not f.is_empty() and f.side == Game.CIS:
						found.append(f)
			for f in found:
				f.marked = 1
			b._log_msg("[color=#ffd166]%s: %d droid%s marked, +%d aim and crit, 1 turn[/color]" % [who, found.size(), "" if found.size() == 1 else "s", int(b.MARK_AIM)])
			return fx.dart(u, what, found) if id == "dart" else fx.probe(u, found)
		"popper":
			var zapped := []
			for x in cells(u, id, what):
				var f: Dictionary = b.unit_at(x)
				if not f.is_empty() and f.side == Game.CIS and is_droid(f):
					_stun(u, f)
					zapped.append(f)
			b.heard(u, what)
			b._log_msg("[color=#8fd0ff]%s: droid popper, %d droid%s stunned[/color]" % [who, zapped.size(), "" if zapped.size() == 1 else "s"])
			return fx.popper(u, what, zapped)
		"rocket", "rps6":
			var hits := explode(u, what, int(a.dmg), int(a.edge))
			b._log_msg("%s: rocket. %s" % [who, tally(hits)])
			return fx.rocket(u, what, hits)
		"antiarmour":
			var hits := [_hit(u, what, int(a.dmg))]
			for f in b.alive(Game.CIS):
				if not is_same(f, what) and _far(f.cell, what.cell) <= 1.5 and not _apart(what.cell, f.cell):
					hits.append(_hit(u, f, int(a.edge)))
			u.fired = true
			b.heard(u, what.cell)
			b._log_msg("%s: anti-armour round on %s, %s" % [who, what.t.name, tally(hits)])
			return fx.rocket(u, what.cell, hits, true)
		"firemission":
			var hits := explode(u, what, int(a.dmg), int(a.edge), {"above": true})
			b._log_msg("%s: artillery strike. %s" % [who, tally(hits)])
			return fx.shells(u, what, cells(u, id, what), hits)
		"blackout":
			var list := targets(u, id)
			for f in list:
				f.ow = {}
				f.cut_off = true
			b._log_msg("[color=#8fd0ff]%s: enemy comms down, -1 action for %d droids next turn[/color]" % [who, list.size()])
			return fx.blackout(u, list)
		"slice":
			var foe := _nearest_to(what)
			b._log_msg("[color=#8fd0ff]%s: hacked %s[/color]" % [who, what.t.name])
			var t := fx.sliced(u, what)
			var kills := int(what.get("kills", 0))
			if not foe.is_empty():
				t += b.shoot(what, foe, false, t, "slice")
			u.kills = int(u.get("kills", 0)) + int(what.get("kills", 0)) - kills
			what.kills = kills
			_stun(u, what)
			return t
		"fallin":
			for m in targets(u, id):
				m.legs = int(m.get("legs", 0)) + 1
				fx.word(m, "Move")
			b._log_msg("[color=#7dff9a]%s: \"On the double!\" Nearby clones: +1 move.[/color]" % who)
			return fx.shout(u)
		"supply":
			b.grid[what.x][what.y] = b.CRATE
			for m in b.alive(Game.REPUBLIC):
				if b._cheb(m.cell, what) <= 1 and not m.get("turret", false) and not m.get("thing", false):
					m.hp = mini(int(m.max_hp), int(m.hp) + int(a.heal))
					for k in m.get("left", {}):
						if k in CARRIED:
							m.left[k] = int(m.left[k]) + 1
					fx.word(m, "Resupplied", 2.4)
			b._log_msg("[color=#7dff9a]%s: supply crate dropped[/color]" % who)
			return fx.supply(u, what)
		"mine":
			mines.append({"cell": what, "by": u})
			b._log_msg("%s placed a snare mine" % who)
			return fx.lay_mine(u, mines[-1])
		"sticky":
			charges.append({"on": what, "by": u})
			b.heard(u, what.cell)
			b._log_msg("[color=#ffd166]%s: charge set on %s, detonates at end of turn[/color]" % [who, what.t.name])
			return fx.stick(u, charges[-1])
		"fan":
			var t := 0.0
			var list := targets(u, id)
			# With a pistol in each hand, the first two at the same time.
			var both: bool = b.animate and b.view != null and list.size() > 1 and b.view.at_once(u, list[0], list[1])
			for i in list.size():
				if list[i].hp > 0:
					var took: float = b.shoot(u, list[i], false, t + (0.06 if both and i == 1 else 0.0), "fan")
					if both and i == 0:
						continue
					t += took * 0.7
			if both:
				b.view._units[u.t.uid].erase("pair")
			return t + 0.3
		"phalanx":
			for m in b.alive(Game.REPUBLIC):
				if _far(m.cell, u.cell) <= 1.5 and not m.get("turret", false) and not m.get("thing", false):
					m.shield = true
			b._log_msg("%s: \"On me!\" Adjacent clones: full cover." % who)
			return fx.shield_up(u)
		"reserves":
			return _reserves(u, int(a.men))
		"again":
			for k in _own(what):
				what.cool.erase(k)
				if left(what, k) >= 0:
					what.left[k] = maxi(left(what, k), _full(what, k))
			what.erase("sprinted")
			b._log_msg("[color=#7dff9a]%s: \"%s, do that again!\" Abilities: all ready[/color]" % [who, what.t.name])
			return fx.again(u, what)
		"rungun":
			u.ap = int(u.ap) + 1
			u.rush = true
			b._log_msg("%s: +1 action, +%d crit" % [who, int(a.crit)])
			return fx.go(u, "Run and gun")
		"loud":
			u.ap = int(u.ap) + 1
			u.loud = true
			b._log_msg("%s: +1 action, shots cost 1 action" % who)
			return fx.go(u, "Going loud")
	return 0.0


## Send the Reserves: men who were waiting aboard run in from where you landed.
## They act from your next turn. Nobody you know by name: they go back to the
## ship's reserves when it's over, and aren't in the report.
func _reserves(u: Dictionary, n: int) -> float:
	var t := 0.0
	var got := []
	for e in _way_in(u, n):
		_sent += 1
		var man := {"name": "CT-%04d" % (1000 + randi() % 9000), "rank": "private", "role": "", "cls": "infantry",
			"reg": "77", "uid": -7300 - _sent, "ally": true, "extra": true}
		var m: Dictionary = b._make_unit(man, -3, Game.REPUBLIC, e[0])
		m.ap = 0
		b.units.append(m)
		got.append([m, e[1]])
	b._log_msg("[color=#7dff9a]%s: \"Send them in!\" Reserves: %d clones[/color]" % [u.t.name, got.size()])
	t = fx.reserves(u, got)
	if b.sight != null:
		b.sight.note()
	return t


## Where they come in: [[tile, the tile he comes from]], by the gunship (or the
## shuttle, aboard a ship), else as near to the man who called them as it goes.
func _way_in(u: Dictionary, n: int) -> Array:
	var free := func(c): return b.in_bounds(c) and b.walkable(c) and b.unit_at(c).is_empty() and not b._doors.has(c) \
		and not mines.any(func(m): return m.cell == c)
	var spots: Array = b.deck.deploy if not b.deck.is_empty() else (b.mission.map.get("start", []) if b.mission != null else [])
	spots = spots.filter(free)
	if spots.size() < n:
		spots = []
		for x in b.cols:
			for y in b.rows:
				if free.call(Vector2i(x, y)):
					spots.append(Vector2i(x, y))
	spots.sort_custom(func(x, y): return _far(x, u.cell) < _far(y, u.cell))
	var out := []
	for c in spots.slice(0, n):
		var from: Vector2i = c
		for d in [Vector2i.LEFT, Vector2i.UP, Vector2i.DOWN, Vector2i.RIGHT]:
			if (not b.in_bounds(c + d) or b.walkable(c + d)) and (not b.in_bounds(c + d * 2) or b.walkable(c + d * 2)):
				from = c + d * 2
				break
		out.append([c, from])
	return out


## It skips its next turn (two of them, if a man with Restraining Bolt did it).
func _stun(u: Dictionary, f: Dictionary) -> void:
	f.stunned = stun_turns(u)
	f.ow = {}
	DroidKinds.pop(f)


func stun_turns(u: Dictionary) -> int:
	return 2 if has(u, "mp_bolt") else 1


## The way a droid goes when it is hauled towards a tile: at most n tiles,
## never onto somebody or through anything. (Up out of a trench takes one more.)
func _drag_path(f: Dictionary, to: Vector2i, n: int) -> Array:
	var out := []
	var at: Vector2i = f.cell
	for i in n:
		var best := at
		for d in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var c: Vector2i = at + d
			if _far(c, to) < _far(best, to) - 0.01 and c != to and b.walkable(c) and b.can_step(at, c):
				best = c
		if b.trench != null and b.trench.climbs(at, best) > 0:
			n -= 1
		if best == at or out.size() >= n:
			break
		at = best
		out.append(at)
	return out


## Shield Bash: back two tiles, away from him. Whatever stops it hurts it more
## (the wall of a trench too, from the inside).
func _bash(u: Dictionary, f: Dictionary, a: Dictionary) -> float:
	var way: Vector2i = f.cell - u.cell
	var path := []
	var slam := false
	if int(f.move) > 0 and not f.get("turret", false):
		var at: Vector2i = f.cell
		for i in int(a.push):
			var c := at + way
			if not b.walkable(c) or (way.x != 0 and way.y != 0 and not (b.passable(at + Vector2i(way.x, 0)) or b.passable(at + Vector2i(0, way.y)))) \
					or (way.x == 0 or way.y == 0) and not b.can_step(at, c) or b.trench != null and b.trench.climbs(at, c) > 0:
				slam = true
				break
			at = c
			path.append(at)
	else:
		slam = true
	if not path.is_empty():
		f.cell = path[-1]
		f.ow = {}
	var h := _hit(u, f, int(a.dmg) * (2 if slam else 1), true, "melee")
	b.heard(u, f.cell)
	b._log_msg("%s: shield bash on %s, %d damage%s" % [u.t.name, f.t.name, int(h.dmg), ", impact" if slam else ""])
	return fx.bash(u, f, path, h)


# ================================================================ your men on their own (auto-resolve)

## What he does with his buttons when nobody is telling him: one thing that is
## clearly worth it, or -1.0. best is his best shot {chance, target}.
func ai(u: Dictionary, foes: Array, best: Dictionary) -> float:
	for id in abils(u):
		if not state(u, id).ok:
			continue
		var what = _ai_pick(u, id, foes, best)
		if what != null:
			return b.use_util(u, what if not what is bool else null, id)
	return _ai_closes_in(u, foes)


## A man with a blade walks up to a droid it would finish, if he has the
## actions for both: the kill gives him one back. Returns how long the walk
## takes, or -1: not now.
func _ai_closes_in(u: Dictionary, foes: Array) -> float:
	if not "blade" in abils(u) or int(u.ap) < 2:
		return -1.0
	var a := ability(u, "blade")
	var at := Vector2i(-1, -1)
	var least := INF
	var ways: Dictionary = b.reachable(u, int(u.move))
	for c in ways:
		if not foes.any(func(f): return f.hp <= int(a.dmg) and b._cheb(f.cell, c) <= 1 and not f.get("tank", false) and not f.get("thing", false)):
			continue
		# (Where the fewest of the others can shoot him, then the shortest way.)
		var eyes := foes.filter(func(f): return b.line_of_sight(f.cell, c)).size()
		if eyes * 100.0 + float(ways[c]) < least:
			least = eyes * 100.0 + float(ways[c])
			at = c
	return b.move_unit(u, at) if at.x >= 0 else -1.0


## The target or tile he'd use it on (true for himself), or null: not now.
func _ai_pick(u: Dictionary, id: String, foes: Array, best: Dictionary):
	if id.begins_with("order_"):
		return b.chain.ai_pick(u, id, foes, best)
	var a := ability(u, id)
	var shot: bool = best.chance >= 45
	var full: bool = int(u.ap) >= 2
	match id:
		"grenade", "detonators", "rocket", "rps6", "firemission":
			return _ai_zone(u, id, int(a.dmg), int(a.edge), 3.5 if int(a.cost) >= 2 else 2.5)
		"popper":
			return _ai_zone(u, id, 0, 0, 2.0)
		"strafe":
			var top := 1
			var at = null
			for f in foes:
				var n := 0
				for x in cells(u, id, f.cell):
					var v: Dictionary = b.unit_at(x)
					if not v.is_empty():
						n += 1 if v.side == Game.CIS else -2
				if n > top:
					top = n
					at = f.cell
			return at
		"medkit", "patch":
			var low = null
			for m in targets(u, id):
				if int(m.max_hp) - int(m.hp) >= mini(3, int(a.heal)) and (low == null or m.hp < low.hp):
					low = m
			return low
		"bacta":
			for m in b.alive(Game.REPUBLIC):
				if cell_ok(u, id, m.cell) and cells(u, id, m.cell).filter(func(x):
						var v: Dictionary = b.unit_at(x)
						return not v.is_empty() and v.side == Game.REPUBLIC and int(v.max_hp) - int(v.hp) >= 2).size() >= 2:
					return m.cell
		"mark":
			if best.chance > 0 and (full or int(a.cost) == 0) and int(best.target.get("marked", 0)) == 0 and best.target.hp > 2 and targets(u, id).has(best.target):
				return best.target
		"pistol":
			if full or int(a.cost) == 0:
				for f in targets(u, id):
					if int(b.shot_info(u, f, Vector2i(-99, -99), false, "pistol").hit) >= 65:
						return f
		"rally":
			for m in targets(u, id):
				if int(m.ap) == 0 and b._best_target(m, foes).chance >= 55:
					return m
		"stun":
			for f in targets(u, id):
				if f.hp >= 4 and int(f.get("stunned", 0)) == 0 and int(b.shot_info(u, f, Vector2i(-99, -99), false, "stun").hit) >= 60:
					return f
		"suppress":
			if not shot and best.chance > 0 and targets(u, id).has(best.target):
				return best.target
		"double":
			if best.chance >= 60 and best.target.hp > 2 and targets(u, id).has(best.target):
				return best.target
		"headshot":
			if best.chance >= 60 and best.target.hp >= 3 and targets(u, id).has(best.target):
				return best.target
		"baton", "bash", "blade":
			var list := targets(u, id)
			if id == "blade":
				for f in list:
					if f.hp <= int(a.dmg):
						return f
			return list[0] if not list.is_empty() else null
		"sticky":
			for f in targets(u, id):
				if f.hp >= 3:
					return f
		"cable":
			for f in targets(u, id):
				if full and b.cover(f.cell, u.cell) > 0:
					return f
		"antiarmour":
			for f in targets(u, id):
				if f.hp >= 5 or DroidKinds.shielded(f):
					return f
		"slice":
			for f in targets(u, id):
				if f.hp >= 3 and int(f.get("stunned", 0)) == 0:
					return f
		"fan":
			if targets(u, id).size() >= 2:
				return true
		"probe", "dart":
			if full and shot and foes.size() >= 2:
				return true if id == "probe" else (best.target.cell if cell_ok(u, id, best.target.cell) else null)
		"flare":
			if full and best.chance > 0 and cover_of(best.target, b.cover(best.target.cell, u.cell)) >= b.COVER_HALF and cell_ok(u, id, best.target.cell):
				return best.target.cell
		"smoke":
			if full and not shot and _seen_by(u, foes) >= 2:
				return u.cell
		"shield", "phalanx":
			if not shot and _seen_by(u, foes) >= 2:
				return true
		"sweep":
			var way := Vector2(best.target.cell - u.cell).angle() if best.chance > 0 else 0.0
			if best.chance > 0 and swept(u, way).size() >= 2:
				return way
		"checkpoint", "killzone", "wall":
			var far := float(a.reach) + 2.0 if id == "checkpoint" else 9.0
			if not shot and foes.any(func(f): return _far(f.cell, u.cell) <= far):
				return true if id == "checkpoint" else b.ow_default(u)
		"sprint", "rungun":
			if not shot and full:
				return true
		"loud":
			if shot and full:
				return true
		"reserves":
			if foes.size() >= 3 and not shot:
				return true
		"again":
			# (worth his word: a man who still has his turn, and explosives or his big shot to give again)
			var top := 1
			var who = null
			for m in targets(u, id):
				var worth := 0
				for k in spent(m):
					if left(m, k) == 0 or wait(m, k) > 0:
						worth += 2 if Abilities.info(k).has("dmg") or k in ["headshot", "double", "medkit", "revive"] else 1
				if worth > top and int(m.ap) == 2:
					top = worth
					who = m
			return who
		"revive", "dustoff":
			for m in targets(u, id):
				if id == "revive" or b.bleeding(m) and int(m.down.turns) <= 1:
					return m
		"fallin":
			if targets(u, id).size() >= 3 and not shot:
				return true
		"blackout":
			if foes.filter(func(f): return b.in_sight(f)).size() >= 3:
				return true
		"supply":
			for m in b.alive(Game.REPUBLIC):
				if int(m.max_hp) - int(m.hp) >= 3:
					for d in b.DIRS4:
						if cell_ok(u, id, m.cell + d):
							return m.cell + d
	return null


func _seen_by(u: Dictionary, foes: Array) -> int:
	return foes.filter(func(f): return _far(f.cell, u.cell) <= float(f.range) and b.sight_line(f.cell, u.cell).ok).size()


## The best place to throw something, if it is good enough.
func _ai_zone(u: Dictionary, id: String, centre: int, edge: int, enough: float):
	var top := enough
	var at = null
	var tried := {}
	for f in b.alive(Game.CIS):
		if not b.in_sight(f):
			continue
		for c in Abilities.blast_cells(f.cell):
			if tried.has(c) or not cell_ok(u, id, c):
				continue
			tried[c] = true
			var score := 0.0
			for x in cells(u, id, c):
				var v: Dictionary = b.unit_at(x)
				if v.is_empty():
					continue
				if id == "popper":
					if v.side == Game.CIS and is_droid(v) and int(v.get("stunned", 0)) == 0:
						score += 1.0 + (1.0 if v.hp >= 5 else 0.0)
					continue
				var dmg: int = b.blast_dmg(c, x == c, centre, edge, id == "firemission")
				if v.side == Game.CIS:
					score += mini(dmg, int(v.hp)) + (1.0 if dmg >= v.hp else 0.0)
				elif not has(u, "ord_safe"):
					score -= 2.5 * dmg
			if score >= top:
				top = score + 0.01
				at = c
	return at
