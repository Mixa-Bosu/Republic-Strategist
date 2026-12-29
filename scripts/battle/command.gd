class_name BattleCommand
extends RefCounted
## Who leads the detachment on the field, and what he does for it (Casper,
## Dec 22: the rank system). battle.gd makes one of these for every fight.
##
##   corporal up      the men near him shoot better (STEADY, within NEAR tiles)
##   sergeant         once a battle one man gets another action
##   warrant officer  once a battle everyone who is down gets back up
##   officer          his ship's men get what his style gives (Officers), and
##                    he has an order of his own, twice from lieutenant up
##
## When the leader goes down the next man in line takes over on the spot, with
## whatever his own rank can do. If he then brings everyone home he goes to the
## front of the line for promotion (RankRules.home).
##
## An order is a button like any other (Abilities.UTIL, "order_..."). It costs
## no action, but he has to have one left to shout it.

const STEADY := 5
const NEAR := 4.0
const ORDERS := {"sergeant": "order_move", "warrant": "order_up"}     # an officer's goes by his style
const CHARGE_AIM := 10
const DUG_IN := -15
const PATCH := 2                     # Everybody Up: health for the men still standing

var b                                # battle.gd (untyped: the two scripts know each other)
var boss := {}                       # the unit in charge, or {}
var opened := {}                     # who led when they landed, and his name
var first := ""
var mixed := false                   # men of more than one detachment in this fight
var again: Array = []                # Move It: who goes again (auto-resolve)
var acting := false                  # somebody has taken over from him
var ships := {}                      # army id -> {style: what it gives}


func _init(battle) -> void:
	b = battle


# ================================================================ who

## The orders a man of this rank can shout.
static func orders(t: Dictionary) -> Array:
	var s := Officers.style(t)
	if s != "":
		return [String(Officers.STYLES[s].order)]
	var id := String(ORDERS.get(String(t.get("rank", "")), ""))
	return [id] if id != "" else []


## How often.
static func uses(t: Dictionary) -> int:
	return 2 if Ranks.order(String(t.get("rank", "private"))) <= Ranks.order("lieutenant") else 1


static func steadies(t: Dictionary) -> bool:
	return Ranks.order(String(t.get("rank", "private"))) <= Ranks.order("corporal")


## Who acts in what order when they fight on their own: a sergeant with Move
## It left waits until the others have had their turn, or it's no use to them.
func in_turn(list: Array, side: String) -> Array:
	if side == Game.REPUBLIC and not boss.is_empty() and int((boss.get("left", {}) as Dictionary).get("order_move", 0)) > 0:
		var at := list.find_custom(func(u): return is_same(u, boss))
		if at >= 0:
			list.append(list.pop_at(at))
	return list


func take_again() -> Array:
	var out := again
	again = []
	return out


## This order is still doing its work.
func in_force(u: Dictionary, id: String) -> bool:
	return u.get({"order_charge": "charge", "order_dig": "dug", "order_watch": "sector"}.get(id, ""), false) == true


## Your men on their feet who could lead: your own first, somebody else's
## (a guest, another regiment's) only when none of yours is left.
func _able() -> Array:
	var up: Array = b.units.filter(func(u): return u.side == Game.REPUBLIC and u.hp > 0 and not u.get("turret", false) and not u.get("thing", false) \
		and not u.get("holding", false) and not u.get("vip", false) and not u.t.get("droid", false) and not u.t.get("captive", false))
	var own: Array = up.filter(func(u): return not u.t.get("ally", false))
	return own if not own.is_empty() else up


func _senior() -> Dictionary:
	var best := {}
	for u in _able():
		if u.t.get("hero", false):
			return u
		if best.is_empty() or _weight(u.t) < _weight(best.t):
			best = u
	return best


## The leader you picked for a detachment comes before his men. When more than
## one detachment fights here, rank decides between them.
func _weight(t: Dictionary) -> int:
	return Ranks.order(String(t.get("rank", "private"))) if mixed else Game.seniority(t)


## Everyone is on the field.
func landed() -> void:
	ships.clear()
	for u in b.alive(Game.REPUBLIC):
		var id := int(u.army)
		if ships.has(id):
			continue
		var a := Game.army_by_id(id)
		ships[id] = {}
		for s in Officers.STYLES:
			var n := Officers.bonus(a, s) if not a.is_empty() and not b.test else 0
			if n > 0:
				ships[id][s] = n
	if b.test:
		# (Made-up men aren't on any ship: whoever of them is an officer counts.)
		for u in b.alive(Game.REPUBLIC):
			var s := Officers.style(u.t)
			if s != "":
				ships[int(u.army)] = {s: int(Officers.AMOUNT[s]) * Officers.weight(u.t)}
				break
	acting = false
	again = []
	mixed = false
	var team := {}
	for u in _able():
		var sq := RankRules.team_of(u.t)
		if sq.is_empty():
			continue
		if team.is_empty():
			team = sq
		elif not is_same(team, sq):
			mixed = true
	boss = _senior()
	opened = boss
	first = String(boss.t.name) if not boss.is_empty() else ""
	_give(boss)


## His orders go on his action bar.
func _give(u: Dictionary) -> void:
	if u.is_empty() or not u.has("abils"):
		return
	for id in orders(u.t):
		if not id in u.abils:
			u.abils.append(id)
			if not u.left.has(id):      # (he may have led before, and shouted it)
				u.left[id] = uses(u.t)


## Is he the one in charge?
func leads(u: Dictionary) -> bool:
	return not boss.is_empty() and is_same(u, boss)


## After every step of the rules: has the leader gone down?
func check() -> void:
	if boss.is_empty() or boss.hp > 0 or b._ending:
		return
	var was := boss
	var next := _senior()
	if next.is_empty():
		return
	boss = next
	acting = not is_same(boss, opened)      # (back on his feet, and in charge again)
	for id in orders(was.t):
		(was.abils as Array).erase(id)      # (if he gets up again he fights on as one of the men)
	_give(boss)
	b._log_msg("[color=#ffd166]%s is down. New commander: %s[/color]" % [was.t.name, boss.t.name])
	b.perks.fx.word(boss, "Taking over", 0.6)
	if b.animate and b.view:
		b.view.grunt(boss, "go", 0.0, 0.7)


## For the report: who took over, and is he still on his feet? {} if nobody had to.
func note() -> Dictionary:
	if not acting or boss.is_empty():
		return {}
	return {"t": boss.t, "after": first, "down": boss.hp <= 0}


# ================================================================ what he does without a word

## Your side attacks: a world that isn't yours, or their ship.
func attacking() -> bool:
	if not b.deck.is_empty():
		return true
	if b.mission != null:
		return b.mission.attacking
	return Game.planets.has(b.planet_id) and Game.planets[b.planet_id].owner != Game.REPUBLIC


func from_ship(u: Dictionary, style: String) -> int:
	return int((ships.get(int(u.get("army", -99)), {}) as Dictionary).get(style, 0))


## Who steadies a man standing there ("" = nobody): the leader from close by,
## an officer with Command Voice from twice as far, whoever leads.
func _steadied(u: Dictionary, at: Vector2i) -> String:
	if not boss.is_empty() and boss.hp > 0 and not is_same(u, boss) and steadies(boss.t) and Vector2(boss.cell).distance_to(Vector2(at)) <= NEAR:
		return String(boss.t.name)
	var o: Dictionary = b.perks.near("off_voice", at, BattlePerks.VOICE, u)
	return "" if o.is_empty() else String(o.t.name)


## [label, n] for everything a leader does to this shot.
func aim(u: Dictionary, target: Dictionary, at: Vector2i, out: Array) -> void:
	if u.side == Game.REPUBLIC:
		if u.get("turret", false) or u.get("thing", false):
			return
		var by := _steadied(u, at)
		if by != "":
			out.append(["Steadied by %s" % by, STEADY])
		if u.get("charge", false):
			out.append(["Charge", CHARGE_AIM])
		var n := from_ship(u, "bold")
		if n > 0 and attacking():
			out.append(["Bold officer", n])
	if target.get("dug", false):
		out.append(["Dug in", DUG_IN])


## More turns to reach a man who's down.
func more_turns(u: Dictionary) -> int:
	return from_ship(u, "careful")


## More XP from this fight.
func lesson(u: Dictionary) -> int:
	return from_ship(u, "teacher") if u.hp > 0 else 0


# ================================================================ turns

func turn_began(side: String) -> void:
	again = []
	for u in b.units:
		if side == Game.REPUBLIC:
			u.erase("dug")
		else:
			u.erase("charge")


## Your turn is over: Watch Your Sectors.
func turn_over() -> void:
	for u in b.alive(Game.REPUBLIC):
		if not u.get("sector", false):
			continue
		u.erase("sector")
		if (u.ow as Dictionary).is_empty() and int(u.get("stunned", 0)) == 0 and not b.keeps_still(u):
			u.ow = b.cone_for(u, b.ow_default(u))
			if b.animate and b.view:
				b.view.set_overwatch(u, true, float(u.ow.dir))


# ================================================================ orders

func _men(but := {}) -> Array:
	return b.alive(Game.REPUBLIC).filter(func(m): return not is_same(m, but) and not b.keeps_still(m) and not m.get("turret", false) and not m.get("thing", false) \
		and not m.get("vip", false) and not m.t.get("captive", false))


## The clones on the ground who could be got up again.
func fallen() -> Array:
	return b.units.filter(func(m): return m.hp <= 0 and b._bleeds(m) and not m.get("vip", false) and not m.t.get("captive", false) \
		and (not m.has("down") or String(m.down.out) == ""))


## Who an order reaches (Abilities: target "ally" or "all").
func targets(u: Dictionary, id: String) -> Array:
	match id:
		"order_move":
			return _men(u).filter(func(m): return int(m.ap) < 2 and int(m.move) > 0 and int(m.get("stunned", 0)) == 0)
		"order_up":
			return fallen() + _men().filter(func(m): return m.hp < m.max_hp)
		"order_kit":
			return _men().filter(func(m): return (m.get("left", {}) as Dictionary).keys().any(func(k): return k in BattlePerks.CARRIED))
	return _men()


## Shouts it. battle.gd use_util has already made sure he can. Returns how
## long it takes to show.
func use(u: Dictionary, id: String, what) -> float:
	var who := String(u.t.name)
	var fx: PerkFx = b.perks.fx
	match id:
		"order_move":
			what.ap = int(what.ap) + 1
			again.append(what)
			b._log_msg("[color=#7dff9a]%s: \"%s, move it!\" Actions: +1[/color]" % [who, what.t.name])
			fx.word(what, "One more", 0.35)
			if b.animate and b.view:
				b.view.grunt(u, "go")
				return b.view.point_out(u, what, true)
			return 0.0
		"order_up":
			var up := fallen()
			for m in _men():
				var n := mini(PATCH, int(m.max_hp) - int(m.hp))
				if n > 0:
					m.hp = int(m.hp) + n
					fx.word(m, "+%d" % n, 0.5)
			var t := fx.shout(u)
			var got := 0
			for m in up:
				var at: Vector2i = _room(m.cell)
				if at.x < 0:
					continue      # (nowhere to stand)
				m.cell = at
				m.erase("down")
				m.hp = mini(int(Abilities.info(id).heal), int(m.max_hp))
				m.ap = 0
				got += 1
				t = maxf(t, fx.back_up(u, m, 0.4 + 0.35 * got))
			b._log_msg("[color=#7dff9a]%s: \"Everybody up!\" %s[/color]" % [who, "Back in the fight: %d." % got if got > 0 else "Suppression and fear: removed."])
			return t
		"order_charge":
			for m in _men().filter(func(x): return not x.get("holding", false)):
				m.charge = true
				m.legs = int(m.get("legs", 0)) + 1
				if not is_same(m, u):
					fx.word(m, "Charge", 0.3)
			b._log_msg("[color=#7dff9a]%s: \"Charge!\" Squad: +1 move, +%d aim this turn[/color]" % [who, CHARGE_AIM])
			return fx.shout(u)
		"order_dig":
			for m in _men():
				m.dug = true
				if not is_same(m, u):
					fx.word(m, "Dug in", 0.3)
			b._log_msg("[color=#7dff9a]%s: \"Dig in!\" Enemy aim: %d until next turn[/color]" % [who, DUG_IN])
			return fx.shout(u)
		"order_kit":
			for m in targets(u, id):
				for k in m.left:
					if k in BattlePerks.CARRIED:
						m.left[k] = int(m.left[k]) + 1
				fx.word(m, "Resupplied", 0.3)
			b._log_msg("[color=#7dff9a]%s: \"Take the spares!\" Items: +1 of each[/color]" % who)
			return fx.go(u, "Resupply")
		"order_watch":
			for m in _men():
				m.sector = true
				if not is_same(m, u):
					fx.word(m, "Watching", 0.3)
			b._log_msg("[color=#7dff9a]%s: \"Watch your sectors!\" Squad: overwatch at end of turn[/color]" % who)
			return fx.shout(u)
	return 0.0


## The tile he fell on, or a free one right beside it.
func _room(c: Vector2i) -> Vector2i:
	if b.unit_at(c).is_empty():
		return c
	for d in Abilities.blast_cells(c):
		if b.in_bounds(d) and b.walkable(d) and not b._doors.has(d):
			return d
	return Vector2i(-1, -1)


# ================================================================ your men on their own (auto-resolve)

func ai_pick(u: Dictionary, id: String, foes: Array, best: Dictionary):
	var near: int = foes.filter(func(f): return Vector2(f.cell).distance_to(Vector2(u.cell)) <= 9.0).size()
	match id:
		"order_move":
			for m in targets(u, id):
				if int(m.ap) == 0 and b._best_target(m, foes).chance >= 55:
					return m
		"order_up":
			if fallen().size() >= 1 or targets(u, id).size() >= 4:
				return true
		"order_charge":
			if best.chance > 0 or near >= 2:
				return true
		"order_dig", "order_watch":
			if near >= 3:
				return true
		"order_kit":
			if targets(u, id).filter(func(m): return m.left.keys().any(func(k): return k in BattlePerks.CARRIED and int(m.left[k]) == 0)).size() >= 2:
				return true
	return null
