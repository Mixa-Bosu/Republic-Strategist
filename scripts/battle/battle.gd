extends Control
## XCOM-style grid battle, shown as a tactical holo-display.
##
## Each soldier has 2 action points: moving costs 1, shooting ends the turn.
## Crates give half cover, walls give full cover and block line of sight.
## Click your trooper, then click a blue tile to move or a droid to shoot.
## The rules live here; battle_view.gd draws it all in 3D.

signal finished(planet_id: String, survivors: Dictionary, winner: String)
signal test_finished(winner: String)   # dev menu test battles: nothing is applied to the campaign

const COLS := 14
const ROWS := 9
const MAX_DEPLOY := 8
const FLOOR := 0
const CRATE := 1
const WALL := 2

var planet_id := ""
var grid: Array = []          # grid[x][y] -> FLOOR/CRATE/WALL
var units: Array = []         # Array of Dictionary
var reserves := {}            # army id -> troopers that didn't deploy
var selected := {}
var hover_cell := Vector2i(-1, -1)
var player_turn := true
var busy := false
var round_no := 1
var view: BattleView          # the 3D battlefield (set by main.gd)
var animate := true           # false while auto-resolving
var _ending := false
var tutorial := false
var test := false             # a dev-menu test battle (throwaway clones, no results kept)
var _tutorial_step := 0
var _hint: PanelContainer
var _hint_label: Label
var _log_lines: Array = []

var _title: Label
var _info: RichTextLabel
var _log: RichTextLabel
var _end_btn: Button
var _heal_btn: Button
var _auto_btn: Button
var _strike_btn: Button

# Fire support from orbit (space overhaul part 5). Whoever holds the sky
# alone can shell the ground: you aim yours, theirs is marked a turn ahead.
const STRIKE_CENTRE := 4
const STRIKE_EDGE := 2
var orbit := {}                      # Game.orbit_state when the battle began
var strikes := 0                     # fire support calls you have left
var foe_strikes := 0                 # bombardments their ships have left
var strike_used := false             # one call a round
var aiming := false                  # picking where yours lands
var incoming := Vector2i(-1, -1)     # where theirs lands when your turn ends


func _ready() -> void:
	UITheme.fill(self)
	theme = UITheme.build()
	_build_ui()


# ================================================================ setup

func start(pid: String) -> void:
	tutorial = false
	test = false
	boarding = {}
	reserves.clear()
	_begin(pid, pid, "Battle of %s" % Game.planets[pid].name, _field_pool(pid), _enemy_pool(pid))
	_log_msg("Troops on the ground at %s. Your move, Commander." % Game.planets[pid].name)
	_orbit_setup(pid, "")
	_defence_volley(pid)
	_opening_barrage(pid)


## Dev menu test battle (Casper, round 17): made-up clones of the classes
## you pick against droids, on a world of yours (defence) or theirs (siege).
## Nothing from it is kept: no XP, no wounds, no deaths, no records.
## sky: who holds the orbit for this test ("ours", "theirs", "contested",
## "none"); "" takes the world as it really is.
func start_test(pid: String, rep: Array, cis: Array, sky := "") -> void:
	tutorial = false
	test = true
	boarding = {}
	reserves.clear()
	var defending: bool = Game.planets[pid].owner == Game.REPUBLIC
	_begin(pid, pid, "Test battle: %s (%s)" % [Game.planets[pid].name, "defence" if defending else "siege"], rep, cis)
	_log_msg("Test battle. Nothing that happens here is kept.")
	_orbit_setup(pid, sky)
	_opening_barrage(pid)


## The first fight: droids board Mixoo-1. Shows hints step by step.
func start_tutorial() -> void:
	tutorial = true
	test = false
	reserves.clear()
	var mixoo := Game.mixoo_ship()
	var rep := []
	for s in mixoo.squads:
		for t in s.troopers:
			t.wounded = false
			rep.append({"t": t, "army": mixoo.id})
	var cis := []
	for i in 6:   # no Jedi in the tutorial any more (Casper removed Kaela)
		cis.append({"t": {"name": "B1-%03d" % (100 + i * 37), "rank": "private", "role": "", "droid": true, "uid": -1 - i}, "army": -1})
	cis.append({"t": {"name": "OOM Commander", "rank": "sergeant", "role": "", "droid": true, "uid": -9}, "army": -1})
	_tutorial_step = 0
	_begin("tutorial", "ship", "Droids aboard Mixoo-1!", rep, cis)
	_hint_next()


## Your side: one detachment on the field, everyone else waits aboard (and
## comes through the battle untouched).
## Pirates storm one of your ships: the crew fights in the corridors.
var boarding := {}

func start_boarding(a: Dictionary, e: Dictionary) -> void:
	tutorial = false
	test = false
	reserves.clear()
	boarding = e
	var rep := []
	reserves[a.id] = []
	for sq in a.squads:
		for t in sq.troopers:
			if not t.get("wounded", false):
				rep.append({"t": t, "army": a.id})
	var foes := []
	var names := ["Weequay Raider", "Trandoshan Brute", "Nikto Cutthroat", "Klatooinian Gunner", "Rodian Slicer", "Pirate Droid"]
	for i in e.boarders:
		foes.append({"t": {"name": names[i % names.size()], "rank": "corporal" if i == 0 else "private", "role": "",
			"droid": true, "pirate": true, "uid": -100 - i}, "army": -1})
	_begin("boarding", "ship", "Boarders aboard %s!" % a.name, rep, foes)
	_log_msg("%s's crew is cutting through the hull. Hold the corridors!" % e.captain)


func _field_pool(pid: String) -> Array:
	var pool := []
	var field := Game.field_squad(pid)
	for a in Game.armies_at(pid, Game.REPUBLIC):
		reserves[a.id] = []
		for s in a.squads:
			for t in s.troopers:
				if t.get("wounded", false):
					continue
				if not field.is_empty() and s == field.squad:
					pool.append({"t": t, "army": a.id})
				else:
					reserves[a.id].append(t)
	return pool


## Everyone hostile on the ground: droids, and Hutt enforcers if you hit Hutt Space.
func _enemy_pool(pid: String) -> Array:
	var pool := []
	for a in Game.enemies_at(pid):
		reserves[a.id] = []
		for s in a.squads:
			for t in s.troopers:
				pool.append({"t": t, "army": a.id})
	return pool


## The planet's own guns fire on the attackers before you move. (Ships in
## orbit used to add to this; since part 5 they give fire support calls.)
func _defence_volley(pid: String) -> void:
	var shots := Game.ground_guns(pid) * 2
	var hits := 0
	for k in shots:
		var foes := alive(Game.CIS)
		if foes.is_empty():
			break
		var u: Dictionary = foes[randi() % foes.size()]
		u.hp -= 2
		hits += 1
		if u.hp <= 0 and view != null:
			view.die(u)
	if hits > 0:
		_log_msg("The planet's guns open up: %d hits on the attackers." % hits)
		_refresh_ui()
		if alive(Game.CIS).is_empty():
			_check_end(true)


func _begin(pid: String, biome: String, title: String, rep: Array, cis: Array) -> void:
	planet_id = pid
	units.clear()
	selected = {}
	_log_lines.clear()
	round_no = 1
	player_turn = true
	busy = false
	orbit = {}
	strikes = 0
	foe_strikes = 0
	strike_used = false
	aiming = false
	incoming = Vector2i(-1, -1)
	_make_map()
	_deploy(Game.REPUBLIC, rep)
	_deploy(Game.CIS, cis)
	_squad_perks()
	animate = true
	_ending = false
	view.build(biome, grid, units)
	view.show()
	_title.text = title
	_hint.visible = tutorial
	show()
	_refresh_ui()
	# Nobody fit to fight? Then it's over before it starts.
	if alive(Game.REPUBLIC).is_empty() or alive(Game.CIS).is_empty():
		_check_end(true)


## Perks that help the whole deployment.
func _squad_perks() -> void:
	for m in alive(Game.REPUBLIC):
		if _perk(m, "medic_prep"):
			for u in alive(Game.REPUBLIC):
				u.hp += 1
				u.max_hp += 1
			_log_msg("%s checked everyone over before the drop: +1 HP each." % m.t.name)
			break


func _perk(u: Dictionary, id: String) -> bool:
	return u.get("perks", []).has(id)


## A standing friendly with this perk (spotters help the whole squad).
func _ally_perk(side: String, id: String) -> Dictionary:
	for a in alive(side):
		if _perk(a, id):
			return a
	return {}


## Forward Observer: on a siege landing, ships hit the droids before you move.
func _opening_barrage(pid: String) -> void:
	if Game.planets.has(pid) and Game.planets[pid].owner == Game.REPUBLIC:
		return
	var s := _ally_perk(Game.REPUBLIC, "spot_barrage")
	if s.is_empty():
		return
	var hits := 0
	for k in 3:
		var foes := alive(Game.CIS)
		if foes.is_empty():
			break
		var u: Dictionary = foes[randi() % foes.size()]
		u.hp -= 2
		hits += 1
		if u.hp <= 0 and view != null:
			view.die(u)
	_log_msg("%s calls in the fleet: %d orbital hits on the droids." % [s.t.name, hits])
	_refresh_ui()
	if alive(Game.CIS).is_empty():
		_check_end(true)


# ================================================================ fire support from orbit

## Who holds the sky, and what it gives each side for this fight.
func _orbit_setup(pid: String, sky: String) -> void:
	orbit = Game.orbit_state(pid)
	match sky:
		"ours":
			orbit = {"state": "ours", "strikes": 2, "foe_strikes": 0, "shield": false, "short": "SKY: OURS", "line": "We hold the orbit: 2 fire support calls from the fleet."}
		"theirs":
			orbit = {"state": "theirs", "strikes": 0, "foe_strikes": 2, "shield": false, "short": "SKY: THEIRS", "line": "They hold the orbit: expect 2 bombardments from their ships."}
		"contested":
			orbit = {"state": "contested", "strikes": 0, "foe_strikes": 0, "shield": false, "short": "SKY CONTESTED", "line": "The fleets are fighting overhead: no fire support for anyone."}
		"none":
			orbit = {"state": "none", "strikes": 0, "foe_strikes": 0, "shield": false, "short": "", "line": ""}
	strikes = int(orbit.get("strikes", 0))
	foe_strikes = int(orbit.get("foe_strikes", 0))
	if String(orbit.get("line", "")) != "":
		_log_msg(orbit.line)
	if not test:
		# What Hunker's calls in the space battle earned the landing.
		var bonus: Dictionary = Game.take_ground_bonus(pid)
		if int(bonus.strikes) > 0:
			strikes += int(bonus.strikes)
			_log_msg("Hunker kept a battery laid on the landing zone: +%d fire support." % int(bonus.strikes))
		if bonus.strafe:
			_strafing_run()
	_refresh_ui()


## ARC-170s Hunker sent down ahead of the landing.
func _strafing_run() -> void:
	var hits := 0
	for k in 2:
		var foes := alive(Game.CIS)
		if foes.is_empty():
			break
		var u: Dictionary = foes[randi() % foes.size()]
		u.hp -= 2
		hits += 1
		if u.hp <= 0 and view != null:
			view.die(u)
	if hits > 0:
		_log_msg("ARC-170s strafe the droid lines ahead of the landing: %d hits." % hits)
	if alive(Game.CIS).is_empty():
		_check_end(true)


## The tiles a strike centred on c covers.
func strike_cells(c: Vector2i) -> Array:
	var out := []
	for dx in [-1, 0, 1]:
		for dy in [-1, 0, 1]:
			var t := c + Vector2i(dx, dy)
			if in_bounds(t):
				out.append(t)
	return out


## The best place for `side` to drop a strike: most of the other side in the
## zone (the centre counts double), with their own troops counting against.
func _best_zone(side: String) -> Dictionary:
	var best := {"cell": Vector2i(-1, -1), "score": -99}
	for x in COLS:
		for y in ROWS:
			var c := Vector2i(x, y)
			var score := 0
			for t in strike_cells(c):
				var u := unit_at(t)
				if u.is_empty():
					continue
				if u.side == side:
					score -= 3
				else:
					score += 2 if t == c else 1
			if score > int(best.score):
				best = {"cell": c, "score": score}
	return best


## A salvo from orbit lands on the 3x3 around c. It doesn't care whose side
## anyone is on, and it flattens crates (walls stand). Returns how long the
## show takes.
func _strike(c: Vector2i, by: String) -> float:
	var cells := strike_cells(c)
	var hits := []
	var down := {Game.REPUBLIC: 0, Game.CIS: 0}
	var hurt := {Game.REPUBLIC: 0, Game.CIS: 0}
	for t in cells:
		if grid[t.x][t.y] == CRATE:
			grid[t.x][t.y] = FLOOR
			if animate and view:
				view.clear_cover(t)
		var u := unit_at(t)
		if u.is_empty():
			continue
		var dmg: int = STRIKE_CENTRE if t == c else STRIKE_EDGE
		u.hp -= dmg
		hurt[u.side] += 1
		if u.hp <= 0:
			down[u.side] += 1
		hits.append({"u": u, "dmg": dmg, "killed": u.hp <= 0})
	var ours: bool = by == Game.REPUBLIC
	var text := "Fire support lands" if ours else "Their bombardment lands"
	if hits.is_empty():
		text += " on empty ground."
	else:
		var parts := []
		if hurt[Game.CIS] > 0:
			parts.append("%d droid%s hit, %d destroyed" % [hurt[Game.CIS], "" if hurt[Game.CIS] == 1 else "s", down[Game.CIS]])
		if hurt[Game.REPUBLIC] > 0:
			parts.append("[color=#ff8080]%d of ours caught in it, %d down[/color]" % [hurt[Game.REPUBLIC], down[Game.REPUBLIC]])
		text += ": " + ", ".join(parts) + "."
	_log_msg(text)
	if not animate or view == null:
		return 0.0
	return view.strike(c, cells, hits, ours)


## A relief fleet engaged yours overhead while this fight was already on:
## the guns up there have other things to do now, on both sides.
func _sky_check() -> void:
	if test or tutorial or not Game.planets.has(planet_id) or not Game.battles.has(planet_id):
		return
	if String(orbit.get("state", "none")) in ["contested", "none"]:
		return
	orbit = {"state": "contested", "strikes": 0, "foe_strikes": 0, "shield": false, "short": "SKY CONTESTED", "line": ""}
	strikes = 0
	foe_strikes = 0
	aiming = false
	_log_msg("[color=#ffd166]The fleets are fighting overhead now: no more fire support until the sky is settled.[/color]")


func _on_strike() -> void:
	_sky_check()
	if busy or not player_turn or strikes <= 0 or strike_used:
		_refresh_ui()
		return
	aiming = not aiming
	Sfx.play("ui_click")
	_refresh_ui()


func _call_strike(c: Vector2i) -> void:
	aiming = false
	strikes -= 1
	strike_used = true
	_log_msg("Fire mission sent. Shot, over.")
	_play_then_continue(_strike(c, Game.REPUBLIC))


## Their ships range on your men: the zone is marked now and lands when your
## turn ends, so there's one turn to get clear.
func _mark_incoming() -> void:
	if foe_strikes <= 0 or incoming.x >= 0:
		return
	var z := _best_zone(Game.CIS)
	if int(z.score) < 1:
		return
	foe_strikes -= 1
	incoming = z.cell
	_log_msg("[color=#ff6060]INCOMING![/color] Their ships are ranging on the red zone. It lands when your turn ends: get your men clear.")
	if animate:
		Sfx.play("alert", -6.0)


func _make_map() -> void:
	grid = []
	for x in COLS:
		var col := []
		col.resize(ROWS)
		col.fill(FLOOR)
		grid.append(col)
	# Keep the two deploy zones (2 columns each side) clear.
	for i in 16:
		var c := Vector2i(2 + randi() % (COLS - 4), randi() % ROWS)
		grid[c.x][c.y] = CRATE
	for i in 3:
		var c := Vector2i(3 + randi() % (COLS - 6), randi() % (ROWS - 2))
		var vertical := randi() % 2 == 0
		for k in 2 + randi() % 2:
			var w := c + (Vector2i(0, k) if vertical else Vector2i(k, 0))
			if w.x < COLS - 2 and w.y < ROWS:
				grid[w.x][w.y] = WALL


func _deploy(faction: String, pool: Array) -> void:
	for p in pool:
		if p.army != -1 and not reserves.has(p.army):
			reserves[p.army] = []
	# Officers first, the rest stay in reserve (and survive the battle).
	pool.sort_custom(func(x, y): return Game.rank_order(x.t.rank) < Game.rank_order(y.t.rank))
	var cells := []
	var xs := [0, 1] if faction == Game.REPUBLIC else [COLS - 1, COLS - 2]
	for x in xs:
		for y in ROWS:
			cells.append(Vector2i(x, y))
	cells.shuffle()
	for i in pool.size():
		if i >= MAX_DEPLOY or i >= cells.size():
			# (Test battles' made-up units have army -1: give them a reserve too.)
			if not reserves.has(pool[i].army):
				reserves[pool[i].army] = []
			reserves[pool[i].army].append(pool[i].t)
			continue
		units.append(_make_unit(pool[i].t, pool[i].army, faction, cells[i]))


func _make_unit(t: Dictionary, army_id: int, faction: String, cell: Vector2i) -> Dictionary:
	var r := Game.rank_info(t.rank)
	var droid: bool = t.get("droid", false)
	var u := {
		"t": t, "army": army_id, "side": faction, "cell": cell,
		"hp": (3 if droid else 5) + r.hp,
		"aim": (55 if droid else 65) + r.bonus,
		"move": 4 if droid else 5,
		"range": 9,
		"dmg": 2,
		"ap": 2,
		"label": r.short,
		"color": Color(r.c),
	}
	match t.get("role", ""):
		"Sniper":
			u.aim += 12
			u.range = 13
		"Recon", "BARC Trooper":
			u.move += 2
		"ARC Trooper", "Commando":
			u.hp += 2
			u.aim += 5
		"Ordnance Specialist":
			u.dmg += 1
	match t.get("look", ""):
		"jedi":
			# Lightsaber: has to get close, but hits hard and rarely misses.
			u.melee = true
			u.range = 1.6
			u.dmg = 4
			u.aim += 20
			u.move += 2
			u.hp += 3
		"officer":
			u.aim += 10
			u.hp += 2
	u.hp += int(t.get("armour", 0))
	# Class perks (Casper, round 15). Droids have none.
	if faction == Game.REPUBLIC and not droid:
		u.perks = Classes.owned(t)
		var defending: bool = Game.planets.has(planet_id) and Game.planets[planet_id].owner == Game.REPUBLIC
		if u.perks.has("inf_drilled"):
			u.hp += 1
		if defending and u.perks.has("mp_steadfast"):
			u.hp = ceili(u.hp * 1.5)
		if defending and u.perks.has("mp_home"):
			u.range += 3
		if u.perks.has("medic_stim"):
			u.stims = 1
	if t.get("boss", false):
		# A Separatist general: tough, sharp-eyed and hits hard.
		u.hp += 10
		u.aim += 15
		u.dmg += 1
		u.label = "★"
	u.max_hp = u.hp
	return u


# ================================================================ rules

func unit_at(c: Vector2i) -> Dictionary:
	for u in units:
		if u.cell == c and u.hp > 0:
			return u
	return {}


func alive(side: String) -> Array:
	return units.filter(func(u): return u.side == side and u.hp > 0)


func in_bounds(c: Vector2i) -> bool:
	return c.x >= 0 and c.y >= 0 and c.x < COLS and c.y < ROWS


func walkable(c: Vector2i) -> bool:
	return in_bounds(c) and grid[c.x][c.y] == FLOOR and unit_at(c).is_empty()


## Tiles a unit can reach this action (breadth-first search).
func reachable(u: Dictionary) -> Dictionary:
	var dist := {u.cell: 0}
	var queue := [u.cell]
	while not queue.is_empty():
		var c: Vector2i = queue.pop_front()
		for d in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var n: Vector2i = c + d
			if dist.has(n) or not walkable(n) or dist[c] + 1 > u.move:
				continue
			dist[n] = dist[c] + 1
			queue.append(n)
	dist.erase(u.cell)
	return dist


func line_of_sight(a: Vector2i, b: Vector2i) -> bool:
	var steps: int = max(abs(b.x - a.x), abs(b.y - a.y)) * 3
	for i in range(1, steps):
		var p := Vector2(a).lerp(Vector2(b), float(i) / steps)
		var c := Vector2i(roundi(p.x), roundi(p.y))
		if c != a and c != b and grid[c.x][c.y] == WALL:
			return false
	return true


## Cover the target gets against a shot from 'from': 0, 20 (crate) or 40 (wall).
func cover(target: Vector2i, from: Vector2i) -> int:
	var best := 0
	var dir := Vector2(from - target).normalized()
	for d in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
		var n: Vector2i = target + d
		if not in_bounds(n) or grid[n.x][n.y] == FLOOR:
			continue
		if Vector2(d).dot(dir) > 0.3:
			best = max(best, 40 if grid[n.x][n.y] == WALL else 20)
	return best


func hit_chance(u: Dictionary, target: Dictionary) -> int:
	var dist := Vector2(u.cell).distance_to(Vector2(target.cell))
	if dist > u.range or not line_of_sight(u.cell, target.cell):
		return 0
	var range_pen := int(dist * 2.0)
	if u.side == Game.REPUBLIC and not _ally_perk(Game.REPUBLIC, "spot_range").is_empty():
		range_pen = 0
	var c: int = u.aim - range_pen - cover(target.cell, u.cell)
	if dist <= 1.5:
		c += 15  # point blank
	c += _perk_aim(u, target, dist)
	return clampi(c, 5, 95)


## Aim bonuses and penalties from perks.
func _perk_aim(u: Dictionary, target: Dictionary, dist: float) -> int:
	var c := 0
	if u.side == Game.REPUBLIC:
		var spot := _ally_perk(Game.REPUBLIC, "spot_mark")
		if not spot.is_empty() and line_of_sight(spot.cell, target.cell) \
				and Vector2(spot.cell).distance_to(Vector2(target.cell)) <= spot.range:
			c += 10
		if _perk(u, "snip_steady") and u.ap >= 2:
			c += 15
		if _perk(u, "inf_shoulder"):
			for a in alive(Game.REPUBLIC):
				if a != u and Vector2(a.cell).distance_to(Vector2(u.cell)) <= 1.5:
					c += 10
					break
	if _perk(target, "snip_ghost") and dist >= 8.0:
		c -= 20
	return c


## Shortest path to a cell, for walking animations.
func path_to(u: Dictionary, goal: Vector2i) -> Array:
	var dist := reachable(u)
	if not dist.has(goal):
		return []
	var path := [goal]
	var c := goal
	while dist.get(c, 0) > 1:
		for d in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var n: Vector2i = c + d
			if dist.get(n, -1) == dist[c] - 1:
				c = n
				break
		path.push_front(c)
	return path


## Each action returns how long its animation takes (0 when not animating).
func move_unit(u: Dictionary, c: Vector2i) -> float:
	var path := path_to(u, c)
	u.cell = c
	u.ap -= 1
	return view.move_unit(u, path) if animate else 0.0


func shoot(u: Dictionary, target: Dictionary) -> float:
	var chance := hit_chance(u, target)
	u.ap = 0
	var who: String = u.t.name
	var hit := randi() % 100 < chance
	var dmg: int = u.dmg + randi() % 2
	if _perk(u, "mp_cq") and Vector2(u.cell).distance_to(Vector2(target.cell)) <= 4.0:
		dmg = ceili(dmg * 1.25)
	if hit and _perk(u, "snip_deadeye") and randf() < 0.25:
		dmg *= 2
		_log_msg("Deadeye! %s lines up the perfect shot." % who)
	if hit:
		target.hp -= dmg
		if target.hp <= 0 and _perk(target, "inf_hold") and not target.get("held", false):
			target.held = true
			target.hp = 1
			_log_msg("%s takes the hit and holds the line!" % target.t.name)
		if target.hp <= 0:
			u.kills = int(u.get("kills", 0)) + 1
			_log_msg("%s drops %s! (%d%%)" % [who, target.t.name, chance])
		else:
			_log_msg("%s hits %s for %d. (%d%%)" % [who, target.t.name, dmg, chance])
	else:
		_log_msg("%s misses %s. (%d%%)" % [who, target.t.name, chance])
	if not animate:
		return 0.0
	if u.get("melee", false):
		return view.slash(u, target, hit, dmg, target.hp <= 0)
	return view.shoot(u, target, hit, dmg, target.hp <= 0)


func heal(u: Dictionary, target: Dictionary) -> float:
	target.hp = min(target.max_hp, target.hp + 3)
	if int(u.get("stims", 0)) > 0:
		# Field Stim: 3 more, even past full health. Once a battle.
		u.stims = 0
		target.hp += 3
		_log_msg("%s jabs a stim into %s: +6 HP." % [u.t.name, target.t.name])
	else:
		_log_msg("%s patches up %s." % [u.t.name, target.t.name])
	u.ap = 0
	return view.heal(target) if animate else 0.0


# ================================================================ AI (droids, and auto-resolve)

## One unit's whole turn: shoot if the odds are fair, otherwise advance to cover.
## Returns how long the animations take.
func ai_act(u: Dictionary) -> float:
	var foes := alive(Game.REPUBLIC if u.side == Game.CIS else Game.CIS)
	if foes.is_empty():
		return 0.0
	var best := _best_target(u, foes)
	if best.chance >= 45:
		return shoot(u, best.target)
	# Move to the reachable tile that gives the best shot, with cover, closer in.
	var options := reachable(u)
	var best_cell: Vector2i = u.cell
	var best_score := -INF
	for c in options:
		var old: Vector2i = u.cell
		u.cell = c
		var shot := _best_target(u, foes)
		u.cell = old
		var near := INF
		for f in foes:
			near = min(near, Vector2(c).distance_to(Vector2(f.cell)))
		var cov := 0
		for f in foes:
			cov = max(cov, cover(c, f.cell))
		var score: float = shot.chance + cov * 0.6 - near * 2.0
		if score > best_score:
			best_score = score
			best_cell = c
	var time := 0.0
	if best_cell != u.cell:
		time += move_unit(u, best_cell)
	var after := _best_target(u, foes)
	if after.chance > 0:
		if animate and time > 0:
			# Let the walk finish before the shot starts.
			await get_tree().create_timer(time).timeout
		time = shoot(u, after.target)
	else:
		u.ap = 0
	return time


func _best_target(u: Dictionary, foes: Array) -> Dictionary:
	var out := {"chance": 0, "target": {}}
	for f in foes:
		var c := hit_chance(u, f)
		# Prefer finishing off wounded enemies.
		if c > 0 and c + (20 if f.hp <= u.dmg else 0) > out.chance:
			out = {"chance": c, "target": f}
	return out


func _enemy_turn() -> void:
	_hint_event("end")
	player_turn = false
	busy = true
	selected = {}
	aiming = false
	_refresh_ui()
	if incoming.x >= 0:
		var zone := incoming
		incoming = Vector2i(-1, -1)
		var bt := _strike(zone, Game.CIS)
		_refresh_ui()
		await get_tree().create_timer(bt + 0.3).timeout
		if not visible or _check_end():
			return
	for u in alive(Game.CIS):
		u.ap = 2
	for u in alive(Game.CIS):
		if not visible or _check_end():
			return
		if u.hp <= 0:
			continue
		var t: float = await ai_act(u)
		_refresh_ui()
		await get_tree().create_timer(t + 0.2).timeout
		if not visible:
			return
	if _check_end():
		return
	round_no += 1
	for u in alive(Game.REPUBLIC):
		u.ap = 2
	player_turn = true
	busy = false
	strike_used = false
	_log_msg("Round %d. Your move." % round_no)
	_sky_check()
	_mark_incoming()
	_refresh_ui()


## Let the troopers fight it out on their own, instantly.
func auto_resolve() -> void:
	busy = true
	animate = false
	aiming = false
	for i in 60:
		# Whoever holds the sky uses it, one salvo a round, where it pays.
		if incoming.x >= 0:
			var zone := incoming
			incoming = Vector2i(-1, -1)
			_strike(zone, Game.CIS)
		elif foe_strikes > 0:
			var fz := _best_zone(Game.CIS)
			if int(fz.score) >= 2:
				foe_strikes -= 1
				_strike(fz.cell, Game.CIS)
		if strikes > 0:
			var mz := _best_zone(Game.REPUBLIC)
			if int(mz.score) >= 2:
				strikes -= 1
				_strike(mz.cell, Game.REPUBLIC)
		if alive(Game.REPUBLIC).is_empty() or alive(Game.CIS).is_empty():
			break
		for side in [Game.REPUBLIC, Game.CIS]:
			for u in alive(side):
				u.ap = 2
			for u in alive(side):
				if u.hp > 0:
					await ai_act(u)
		if alive(Game.REPUBLIC).is_empty() or alive(Game.CIS).is_empty():
			break
	_check_end(true)


## The fleet lost the orbit overhead while this fight was on (part 5): the
## landing force breaks contact and is lifted out. It counts as a lost
## fight; anyone already down is wounded.
func pull_out() -> void:
	if not visible or _ending or tutorial or test or not Game.planets.has(planet_id):
		return
	_ending = true
	busy = true
	aiming = false
	for u in units:
		if u.side == Game.REPUBLIC and u.hp <= 0 and not u.t.get("hero", false):
			u.t.wounded = true
			u.t.scarred = true
	_log_msg("[color=#ff6060]The fleet has lost the orbit. Break contact: the gunships are coming in to lift you out![/color]")
	_finish(Game.CIS)


## True if the battle is over (it then wraps up on its own).
func _check_end(force: bool = false) -> bool:
	var rep := alive(Game.REPUBLIC)
	var cis := alive(Game.CIS)
	var both := not rep.is_empty() and not cis.is_empty()
	if both and not force:
		return false
	var winner := Game.REPUBLIC if cis.is_empty() else Game.CIS
	# A stalemate counts as the defender holding.
	if both:
		winner = Game.REPUBLIC if Game.planets.has(planet_id) and Game.planets[planet_id].owner == Game.REPUBLIC else Game.CIS
	if _ending:
		return true
	_ending = true
	busy = true
	_finish(winner)
	return true


func _finish(winner: String) -> void:
	_log_msg("[b]%s[/b]" % ("Victory! The droids are scrap." if winner == Game.REPUBLIC else "We've lost this one, Commander."))
	_refresh_ui()
	if animate:
		await get_tree().create_timer(2.2).timeout
	if test:
		test = false
		hide()
		view.hide()
		test_finished.emit(winner)
		return
	if not tutorial:
		# Experience: 1 for fighting, +1 for a win, +1 per kill.
		for u in units:
			if u.side == Game.REPUBLIC:
				Game.award_xp(u.t, (1 if u.hp > 0 else 0) + (1 if winner == Game.REPUBLIC and u.hp > 0 else 0) + int(u.get("kills", 0)))
	# Service records: every clone who fought gets this battle on his record.
	for u in units:
		if u.side == Game.REPUBLIC:
			Game.log_fight(u.t, planet_id, winner == Game.REPUBLIC, int(u.get("kills", 0)), u.hp <= 0 and not tutorial)
	var survivors := {}
	for k in reserves:
		survivors[k] = reserves[k].duplicate()
	for u in units:
		if u.hp > 0:
			if not survivors.has(u.army):
				survivors[u.army] = []
			survivors[u.army].append(u.t)
	# Medic perk "Not on My Watch": tell the campaign which armies it covers.
	var guard := {}
	for u in units:
		if u.side == Game.REPUBLIC and _perk(u, "medic_guardian"):
			guard[u.army] = true
	if not guard.is_empty():
		survivors["_guard"] = guard
	hide()
	view.hide()
	if tutorial:
		# Everyone walks away from the tutorial.
		for u in units:
			u.t.erase("wounded")
	finished.emit(planet_id, survivors, winner)


# ================================================================ tutorial hints

const HINTS := [
	["select", "Click one of your people to take command of them. The gold ring shows who's selected."],
	["move", "Blue tiles show where they can go. Click one to move. Rocks and crates next to you are cover, so stop beside them."],
	["shoot", "Point at a droid to see your hit chance, then click to fire."],
	["end", "Each soldier has 2 actions: moving uses 1, attacking ends their turn. Press End turn when you're done and the droids will move."],
	["", "That's the basics, Commander. Clear the corridor! Tab jumps to the next soldier. WASD and Q/E move the camera."],
]


func _hint_next() -> void:
	if not tutorial or _tutorial_step >= HINTS.size():
		_hint.visible = false
		return
	_hint.visible = true
	_hint_label.text = HINTS[_tutorial_step][1]


func _hint_event(kind: String) -> void:
	if not tutorial or _tutorial_step >= HINTS.size():
		return
	if HINTS[_tutorial_step][0] == kind:
		_tutorial_step += 1
		_hint_next()
		if _tutorial_step == HINTS.size() - 1:
			get_tree().create_timer(9.0).timeout.connect(func():
				if _tutorial_step == HINTS.size() - 1:
					_tutorial_step += 1
					_hint_next())


# ================================================================ input

func _gui_input(event: InputEvent) -> void:
	if view.camera_input(event):
		accept_event()
		return
	if event is InputEventMouseMotion:
		var c := view.screen_to_cell(event.position)
		if c != hover_cell:
			hover_cell = c
			_refresh_ui()
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_RIGHT:
			if aiming:
				aiming = false
			else:
				selected = {}
			_refresh_ui()
		elif event.button_index == MOUSE_BUTTON_LEFT:
			_click(view.screen_to_cell(event.position))


func _click(c: Vector2i) -> void:
	if busy or not player_turn or not in_bounds(c):
		return
	if aiming:
		_call_strike(c)
		return
	var u := unit_at(c)
	if not u.is_empty() and u.side == Game.REPUBLIC:
		selected = u
		_hint_event("select")
		_refresh_ui()
		return
	if selected.is_empty() or selected.ap <= 0:
		return
	var t := -1.0
	if not u.is_empty() and u.side == Game.CIS:
		if hit_chance(selected, u) > 0:
			t = shoot(selected, u)
			_hint_event("shoot")
	elif reachable(selected).has(c):
		t = move_unit(selected, c)
		_hint_event("move")
	if t >= 0:
		_play_then_continue(t)


func _play_then_continue(t: float) -> void:
	busy = true
	_refresh_ui()
	await get_tree().create_timer(t).timeout
	busy = false
	_after_action()
	_refresh_ui()


func _after_action() -> void:
	if _check_end():
		return
	if not selected.is_empty() and selected.ap <= 0:
		selected = {}
		# Hand over to the next trooper who can still act.
		for u in alive(Game.REPUBLIC):
			if u.ap > 0:
				selected = u
				break
	if alive(Game.REPUBLIC).all(func(u): return u.ap <= 0):
		_enemy_turn()


func _on_heal() -> void:
	if busy or selected.is_empty() or selected.ap <= 0:
		return
	var best := {}
	for u in alive(Game.REPUBLIC):
		var stim := int(selected.get("stims", 0)) > 0
		if (u.hp < u.max_hp or stim) and Vector2(u.cell).distance_to(Vector2(selected.cell)) <= 1.5:
			if best.is_empty() or u.hp < best.hp:
				best = u
	if best.is_empty():
		_log_msg("Nobody nearby needs patching up.")
		return
	_play_then_continue(heal(selected, best))


func _unhandled_key_input(event: InputEvent) -> void:
	if not visible or not event.pressed:
		return
	if event is InputEventKey and event.keycode == KEY_TAB and player_turn and not busy:
		var mine := alive(Game.REPUBLIC).filter(func(u): return u.ap > 0)
		if not mine.is_empty():
			var i := mine.find(selected)
			selected = mine[(i + 1) % mine.size()]
			_refresh_ui()
		get_viewport().set_input_as_handled()


# ================================================================ hit chance label

func _draw() -> void:
	if not player_turn or busy or aiming or selected.is_empty() or selected.ap <= 0:
		return
	var target := unit_at(hover_cell)
	if target.is_empty() or target.side != Game.CIS:
		return
	var ch := hit_chance(selected, target)
	var text := "%d%%" % ch if ch > 0 else "No shot"
	var font := UITheme.font(400)
	var p := view.unit_screen_pos(target) + Vector2(-24, -10)
	draw_string_outline(font, p, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 26, 8, Color.BLACK)
	draw_string(font, p, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 26, UITheme.GOLD)


# ================================================================ UI

func _build_ui() -> void:
	_hint = PanelContainer.new()
	_hint.anchor_left = 0.5
	_hint.anchor_right = 0.5
	_hint.offset_left = -390
	_hint.offset_right = 180
	_hint.offset_top = 70
	_hint.add_theme_stylebox_override("panel", UITheme.box(Color(UITheme.PANEL, 0.94), UITheme.ORANGE, 10, 14))
	_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hint.visible = false
	add_child(_hint)
	_hint_label = UITheme.label("", 16, UITheme.TEXT, true)
	_hint_label.custom_minimum_size = Vector2(540, 0)
	_hint.add_child(_hint_label)

	_title = UITheme.label("", 24, UITheme.GOLD)
	_title.position = Vector2(30, 24)
	_title.size = Vector2(800, 36)
	add_child(_title)

	var side := PanelContainer.new()
	side.anchor_left = 1
	side.anchor_right = 1
	side.anchor_bottom = 1
	side.offset_left = -330
	side.offset_right = -14
	side.offset_top = 70
	side.offset_bottom = -14
	add_child(side)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	side.add_child(col)
	_info = RichTextLabel.new()
	_info.bbcode_enabled = true
	_info.fit_content = true
	_info.custom_minimum_size = Vector2(0, 150)
	col.add_child(_info)
	var buttons := HBoxContainer.new()
	col.add_child(buttons)
	_heal_btn = UITheme.button("Heal ✚", _on_heal)
	buttons.add_child(_heal_btn)
	_end_btn = UITheme.button("End turn", func():
		if player_turn and not busy:
			_enemy_turn())
	buttons.add_child(_end_btn)
	_auto_btn = UITheme.button("Auto-resolve", func():
		if not busy:
			auto_resolve())
	buttons.add_child(_auto_btn)
	_strike_btn = UITheme.button("Fire support", _on_strike)
	_strike_btn.tooltip_text = "The fleet in orbit shells a 3x3 zone you pick. Centre %d damage, edges %d, your own men included. It flattens crates. One call a round." % [STRIKE_CENTRE, STRIKE_EDGE]
	_strike_btn.visible = false
	col.add_child(_strike_btn)
	_log = RichTextLabel.new()
	_log.bbcode_enabled = true
	_log.scroll_following = true
	_log.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_log.add_theme_font_size_override("normal_font_size", 13)
	col.add_child(_log)
	var help := UITheme.label("Click a trooper, then a blue tile to move or a droid to shoot. Tab = next trooper, right-click = deselect.", 12, UITheme.MUTED, true)
	col.add_child(help)


func _log_msg(text: String) -> void:
	_log_lines.append(text)
	if _log_lines.size() > 60:
		_log_lines.pop_front()
	if _log:
		_log.text = "\n".join(_log_lines)


func _refresh_ui() -> void:
	if _info == null:
		return
	var lines := ["[b]Round %d[/b] · %s" % [round_no, "Your turn" if player_turn else "[color=#ff6060]Droids moving…[/color]"]]
	lines.append("Clones %d  ·  Enemies %d" % [alive(Game.REPUBLIC).size(), alive(Game.CIS).size()])
	match String(orbit.get("state", "none")):
		"ours":
			if orbit.get("shield", false) and strikes <= 0:
				lines.append("[color=#6fd0ff]SKY: OURS[/color] · [color=#8796ab]their shield blocks the guns[/color]")
			else:
				lines.append("[color=#6fd0ff]SKY: OURS[/color] · fire support %d" % strikes)
		"theirs":
			lines.append("[color=#ff6060]SKY: THEIRS[/color] · bombardments left %d" % (foe_strikes + (1 if incoming.x >= 0 else 0)))
		"contested":
			lines.append("[color=#ffd166]SKY CONTESTED[/color] · no fire support")
		_:
			if strikes > 0:
				lines.append("[color=#6fd0ff]Fire support %d[/color]" % strikes)
	if aiming:
		lines.append("[color=#ffb347]Pick the centre of the strike: 3x3 tiles, your own men too. Right-click to cancel.[/color]")
	elif incoming.x >= 0 and player_turn:
		lines.append("[color=#ff6060]INCOMING on the red zone when your turn ends.[/color]")
	var show_u := selected
	var h := unit_at(hover_cell)
	if not h.is_empty():
		show_u = h
	if not show_u.is_empty():
		var r := Game.rank_info(show_u.t.rank)
		lines.append("")
		lines.append("[b]%s[/b]  [color=#%s]%s[/color]" % [show_u.t.name, r.c, r.n if not show_u.t.get("droid", false) else ""])
		if show_u.t.get("role", "") != "":
			lines.append("[color=#8796ab]%s[/color]" % show_u.t.role)
		lines.append("HP %d/%d · Aim %d · Move %d · AP %d" % [show_u.hp, show_u.max_hp, show_u.aim, show_u.move, show_u.ap])
	_info.text = "\n".join(lines)
	var can_act := player_turn and not busy
	_end_btn.disabled = not can_act
	_auto_btn.disabled = busy
	_heal_btn.visible = not selected.is_empty() and selected.t.get("role", "") == "Medic"
	_heal_btn.disabled = not can_act or selected.is_empty() or selected.ap <= 0
	_strike_btn.visible = strikes > 0 or (orbit.get("state", "") == "ours" and orbit.get("shield", false))
	_strike_btn.disabled = not can_act or strikes <= 0 or strike_used
	_strike_btn.text = "Cancel fire support" if aiming else ("Fire support (%d)" % strikes if strikes > 0 else "Fire support: shield in the way")
	if strikes > 0 and strike_used and not aiming:
		_strike_btn.text = "Fire support (%d) · next round" % strikes
	if view and visible:
		var moves := {}
		var aim_from := Vector2i(-1, -1)
		if can_act and not aiming and not selected.is_empty() and selected.ap > 0:
			moves = reachable(selected)
			if not h.is_empty() and h.side == Game.CIS:
				aim_from = selected.cell
		var zone: Array = strike_cells(hover_cell) if aiming and can_act and in_bounds(hover_cell) else []
		var danger: Array = strike_cells(incoming) if incoming.x >= 0 else []
		view.draw_overlay(moves, hover_cell if can_act else Vector2i(-1, -1), aim_from, hover_cell, zone, danger)
		for u in units:
			if u.hp > 0:
				view.update_unit(u, is_same(u, selected))
	queue_redraw()
