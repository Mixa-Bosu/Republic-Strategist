extends Control
## XCOM-style grid battle, shown as a tactical holo-display.
##
## Each soldier has 2 actions. A move costs 1, a dash (twice as far) both. On
## the ground blue is where he can go and still act, yellow is the end of his
## turn. Shooting, overwatch and most utilities end it too. Crates and rocks give half cover, walls full
## cover; cover only counts on the side the shot comes from (flanked = none,
## and a big crit chance). The action bar along the bottom (BattleHud) has
## Shoot, Overwatch, Interact and the class utility (Abilities).
## The rules live here; battle_view.gd draws it all in 3D.

signal finished(planet_id: String, survivors: Dictionary, winner: String)
signal test_finished(winner: String)   # dev menu test battles: nothing is applied to the campaign
## One of your clones, or the 38th's tank (by.tank), has put a droid down.
## delay: seconds from now until you see it fall. how: "shot", "crit", "watch"
## (overwatch), "blast", "melee" (a kick or a shield) or "turret" (a gun turret
## fell, or a droid tank). Never in auto-resolve; a kill by a turret of yours
## has nobody to speak of.
signal pause_requested                  # Esc
signal droid_down(by: Dictionary, droid: Dictionary, delay: float, how: String)

const FIELD_COLS := 14
const FIELD_ROWS := 9
const MAX_DEPLOY := 8
const FLOOR := 0
const CRATE := 1
const WALL := 2

var planet_id := ""
var cols := FIELD_COLS         # the field is 14x9; a ship's deck is much longer
var rows := FIELD_ROWS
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
var layout := ""              # a hand-made map for the next battle ("outpost"); used once
var test := false             # a dev-menu test battle (throwaway clones, no results kept)
var _tutorial_step := 0
var _log_lines: Array = []


# Fire support from orbit. Whoever holds the sky
# alone can shell the ground: you aim yours, theirs is marked a turn ahead.
const STRIKE_CENTRE := 4
const STRIKE_EDGE := 2
var orbit := {}                      # Game.orbit_state when the battle began
var strikes := 0                     # fire support calls you have left
var foe_strikes := 0                 # bombardments their ships have left
var strike_used := false             # one call a round
var incoming := Vector2i(-1, -1)     # where theirs lands when your turn ends

# The action bar. What a click does right now:
#   move      click a tile to go there (yellow = that ends his turn)
#   shoot     a droid is lined up: click it again (or FIRE) to shoot, click another to swap
#   overwatch the cone follows the mouse: click to set it
#   util      one of his own buttons (selected.util) is being aimed: a zone, a
#             line, a tile, a cone, a clone or a droid
#   interact  picking one of several things to use (doors, terminals...)
#   strike    picking where the fleet's fire support lands
var mode := "move"
var target := {}                     # the droid lined up in shoot mode (or for an enemy utility)
var ow_angle := 0.0                  # where the overwatch cone being set points (radians, grid space)
var hud: BattleHud
var aiming: bool:                    # (fire support) kept for the older code paths
	get:
		return mode == "strike"
	set(v):
		if v:
			mode = "strike"
		elif mode == "strike":
			mode = "move"

# Ground compounds (doors, terminals, vaults, turrets) and the things you can
# use on a field or a deck. Doors: {cell, state, vault, out}; state is "auto"
# (opens for anyone next to it), "open" (forced open, stays open) or "locked".
var doors: Array = []
var props: Array = []                # {kind, cell, used, name, ...}: terminals, lockers, captives, consoles
var compound := {}                   # Compound.place() for this field, or {} (with "rects": every building on it)
var mission: Mission = null          # what this fight is about, or null: decks, the tutorial, boarders
var next_mission := ""               # the kind the next _begin makes
var _fight := 0                      # counts them, for whatever still waits in one that was left (_left)
var op := {}                         # the job of a mission with several detachments this fight is (Operation.next), or {}
var next_op := {}                    # ... for the next _begin
var lift := {}                       # tile -> 0..1, how far up a hill it lies (FieldMap)
var ramps := {}                      # ramp tile -> the way up it (FieldMap)
var decks := {}                      # tiles on top of a platform
var trench: Trenches                 # trenches, shell holes and mud (Mimban), or null
var _fixed := {}                     # tiles of the mission's own things: never cleared for a path
var noticed_by := 0                  # guards in sight who would notice him on the tile you point at
var cut_at := 0                      # swords in sight that could reach him there
var tile_says: Array = []            # what going there costs him, and the ground there (where there are trenches)
var rescued: Array = []              # troopers freed from a droid cell this battle
var report := {}              # how the last fight went, for the report after it (BattleReport.ground)
var perks: BattlePerks               # what the class perks do in this fight
var chain := BattleCommand.new(self)         # who leads them, and what he does for them (command.gd)
var aboard: DeckDroids               # the hard ones on a ship: a droideka in a doorway, a vibrosword
var radio := DroidRadio.new(self)    # the droid that calls for help, if one does
var rockets := DroidRocket.new(self) # what their rocket B2s have aimed, and at what
var wits := DroidWits.new(self)      # what droids do besides shooting, and who of them comes
var air := FieldAir.new(self)        # night and bad weather; empty aboard ships and in the tutorial
var sight: FieldSight = null         # who sees what (droids are hidden until spotted), or null: everybody sees everybody
var spoils := {"credits": 0, "supplies": 0, "intel": []}   # what the squad picked up for the campaign
var counted := false                 # a terminal has given away how many droids there are


func _ready() -> void:
	UITheme.fill(self)
	theme = UITheme.build()
	_build_ui()


# ================================================================ setup

func start(pid: String) -> void:
	tutorial = false
	test = false
	boarding = {}
	relief = {}
	reserves.clear()
	next_mission = Mission.for_world(pid)
	DroidKinds.call_up(pid)
	var pool := _helped_pool(pid)
	next_edge = {"armour": true} if help.get("tank", false) else {}
	_begin(pid, pid, "Battle of %s" % Game.planets[pid].name, pool, _enemy_pool(pid))
	_log_msg("Landed on %s. %s" % [Game.planets[pid].name, Mission.brief(mission.info)])
	if not help.is_empty():
		_log_msg("%s." % Contacts.help_text(pid, [mission.kind]))
		Contacts.aid_used()
	if mission.known != "":
		_log_msg("[color=#ff8a6a]Droids alerted:[/color] %s." % mission.known)
	_orbit_setup(pid, "")
	_defence_volley(pid)
	_opening_barrage(pid)


## Your detachment, and the men of another regiment who are with it this time
## (Contacts.help).
func _helped_pool(pid: String) -> Array:
	help = Contacts.help(pid, [Mission.for_world(pid)])
	var spare := []
	var pool := Contacts.beside(_field_pool(pid), help.get("men", []), spare)
	for p in spare:
		reserves[p.army].append(p.t)
	return pool


## One job of a mission with several detachments (Operation): its own team,
## its own droids, and what the job before it left them.
func start_job(job: Dictionary) -> void:
	tutorial = false
	test = job.test
	boarding = {}
	relief = {}
	reserves.clear()
	next_mission = String(job.kind)
	next_op = job
	_begin(String(job.pid), String(job.pid), String(job.title), job.men, job.foes)
	_log_msg("%s. %s" % [String(mission.info.title), Mission.brief(mission.info)])
	if mission.known != "":
		_log_msg("[color=#ff8a6a]Droids alerted:[/color] %s." % mission.known)
	if not mission.armour.is_empty():
		_log_msg("[color=#7dff9a]Support:[/color] 38th Armoured Division, 1 tank")
	elif mission.edge.get("truck", false):
		_log_msg("[color=#7dff9a]Supply truck:[/color] items +1 of each" + (", charges for tanks: 2 each" if not mission.tanks.is_empty() else ""))
	var well := Operation.health(job.men.filter(func(e): return int(e.army) != -3).map(func(e): return e.t))
	if well < 100:
		_log_msg("Wounds from the last job: squad health %d%%" % well)
	if job.quiet:
		# (A gun from orbit isn't quiet. The gunships still need a clear sky.)
		orbit = _orbit_of(String(job.pid), String(job.sky)).merged({"strikes": 0, "foe_strikes": 0}, true)
		_refresh_ui()
		return
	_orbit_setup(String(job.pid), String(job.sky))
	if int(job.strikes) >= 0:
		strikes = mini(strikes, int(job.strikes))      # (what the team before left of the fire support)
	_opening_barrage(String(job.pid))
	_refresh_ui()


## Dev menu test battle: made-up clones of the classes you pick against
## droids, on a world of yours (defence) or theirs (siege).
## Nothing from it is kept: no XP, no wounds, no deaths, no records.
## sky: who holds the orbit for this test ("ours", "theirs", "contested",
## "none"); "" takes the world as it really is.
func start_test(pid: String, rep: Array, cis: Array, sky := "") -> void:
	tutorial = false
	relief = {}
	test = true
	boarding = {}
	reserves.clear()
	var defending := ours(pid)
	next_mission = Mission.force if Mission.force != "" else Mission.pick("defend" if defending else "attack", false, ["", ""], pid)
	_begin(pid, pid, "Test battle: %s (%s)" % [Game.planets[pid].name, "defence" if defending else "siege"], rep, cis)
	_log_msg("Test battle: no XP, no losses. %s" % Mission.brief(mission.info))
	_orbit_setup(pid, sky)
	_opening_barrage(pid)


## Do you hold the world they fight over? (A test fight says so itself.)
func ours(pid: String) -> bool:
	if not Game.planets.has(pid):
		return false
	if test and Mission.force_side != "":
		return Mission.force_side == "defend"
	return Game.planets[pid].owner == Game.REPUBLIC


## The detachment you picked at the gunship for the first fight ("" = everyone).
var first_team := ""


## The Mixoo-1's men who go down to the first fight.
func _first_squads() -> Array:
	var all: Array = Game.mixoo_ship().squads
	var picked := all.filter(func(s): return String(s.name) == first_team and not s.troopers.is_empty())
	if picked.is_empty():
		picked = all.filter(func(s): return not s.get("spare", false) and not s.troopers.is_empty()).slice(0, 1)
	return picked if not picked.is_empty() else all


## The first fight: droids board Mixoo-1. Shows hints step by step.
func start_tutorial() -> void:
	tutorial = true
	relief = {}
	test = false
	reserves.clear()
	var mixoo := Game.mixoo_ship()
	var rep := []
	for s in mixoo.squads:
		for t in s.troopers:
			t.wounded = false
	for s in _first_squads():
		for t in s.troopers:
			rep.append({"t": t, "army": mixoo.id})
	var cis := []
	# Four clones in the first detachment, so the outpost's guard is three B1s
	# and their commander (five for the six of a tracker campaign). The old ship
	# tutorial keeps its six.
	for i in ((3 if mini(rep.size(), TeamSize.limit()) <= 4 else 5) if Prologue.step() == "outpost" else 6):
		cis.append({"t": {"name": "B1-%03d" % (100 + i * 37), "rank": "private", "role": "", "droid": true, "uid": -1 - i}, "army": -1})
	cis.append({"t": {"name": "OOM Commander", "rank": "sergeant", "role": "", "droid": true, "uid": -9}, "army": -1})
	_tutorial_step = 0
	if Prologue.step() == "outpost":
		# The 5th Fleet opening: a droid outpost in the canyons of Anaxes, the
		# survivors of the Bastion against its guard.
		layout = "outpost"
		_begin("tutorial", "outpost", "Capture the droid outpost!", rep, cis)
	else:
		_begin("tutorial", "ship", "Droids aboard Mixoo-1!", rep, cis)
	_hint_next()


## Your side: one detachment on the field, everyone else waits aboard (and
## comes through the battle untouched).
## Pirates storm one of your ships: the crew fights in the corridors.
var boarding := {}
## A fight beside another regiment (beside.gd): {reg, army, squad} of the
## detachment that went down to relieve them, or {}.
var relief := {}
## Another regiment along on a fight of yours (Contacts.help), and what that
## makes different (Mission.edge).
var help := {}
var next_edge := {}

func start_boarding(a: Dictionary, e: Dictionary) -> void:
	tutorial = false
	test = false
	relief = {}
	reserves.clear()
	boarding = e
	var rep := []
	reserves[a.id] = []
	# (The brig's guard stays at the cells, unless there is nobody else.)
	var fit := func(t: Dictionary) -> bool: return not t.get("wounded", false)
	var alone: bool = not a.squads.any(func(sq): return not Brig.guards(sq) and sq.troopers.any(fit))
	for sq in a.squads:
		for t in sq.troopers.filter(fit):
			if Brig.guards(sq) and not alone:
				reserves[a.id].append(t)
			else:
				rep.append({"t": t, "army": a.id})
	var foes := []
	var names := ["Weequay Raider", "Trandoshan Brute", "Nikto Cutthroat", "Klatooinian Gunner", "Rodian Slicer", "Pirate Droid"]
	for i in e.boarders:
		foes.append({"t": {"name": names[i % names.size()], "rank": "corporal" if i == 0 else "private", "role": "",
			"droid": true, "pirate": true, "uid": -100 - i}, "army": -1})
	_begin("boarding", "ship", "Boarders aboard %s!" % a.name, rep, foes)
	_log_msg("Boarders: %s's crew. Objective: Neutralise all hostiles" % e.captain)


## Beside another regiment (Soi's 496th; beside.gd): one detachment of yours
## lands beside three of theirs, and the droids round them. No space battle
## first: the gunship slips past their fleet. Nothing about the world changes,
## win or lose; their men fight under your orders but aren't yours (no XP, no
## records).
## job: a fight their commander asked you to lead (Contacts.row), in place of
## the one you met them in.
func start_relief(reg: String, a: Dictionary, sq: Dictionary, job := {}) -> void:
	var f: Dictionary = Beside.row(reg) if job.is_empty() else job
	tutorial = false
	test = false
	boarding = {}
	reserves.clear()
	relief = {"reg": reg, "army": int(a.id), "squad": String(sq.name)}
	if not job.is_empty():
		relief.job = job
	next_mission = String(f.mission)
	var foes := []
	for t in Beside.droids(reg, f):
		foes.append({"t": t, "army": -1})
	_begin(f.world, f.world, String(f.title), relief_pool(reg, a, sq, job), foes)
	_log_msg(String(f.down))


## The top floor of Prism Court (VetLanding, the Christophsis chapter): args
## {"hurt": {"first": n, "second": n}}. `finished` says "landing", and how it
## went is in `landing`.
var landing := {}

func start_landing(args := {}) -> void:
	VetLanding.start(self, args)


## A fight of Soi's story (SoiFight): "tower", "hold" or "guns". `finished`
## says "soi", and how it went is in SoiFight.out.
func start_soi(which: String, args := {}) -> void:
	SoiFight.start(self, which, args)


## The fights of the hunt for General Renn (ColdFight): "alarms", "prison", "ship".
func start_cold(which: String, args := {}) -> void:
	ColdFight.start(self, which, args)


## The ridge on Mimban, with Lieutenant Rook at the set (RidgeFight).
func start_ridge(args := {}) -> void:
	RidgeFight.start(self, args)


## What the fight beside another regiment is about: its row in Beside.FIGHTS,
## or the job their commander gave you.
func _relief_row() -> Dictionary:
	return relief.job if relief.has("job") else Beside.row(relief.reg)


## Who fights the relief: the detachment's fittest (room left for the three
## who called), then those three. Everyone else of yours stays aboard.
func relief_pool(reg: String, a: Dictionary, sq: Dictionary, job := {}) -> Array:
	var f: Dictionary = Beside.row(reg) if job.is_empty() else job
	if f.has("search"):
		return f.team + [{"t": f.ally, "army": -3}]      # (Ambush: two of yours, and one of theirs)
	var mine := []
	reserves[a.id] = []
	for t in sq.troopers:
		if Works.fit(t):
			mine.append({"t": t, "army": a.id})
		elif Works.busy(t):
			reserves[a.id].append(t)
	mine.sort_custom(func(x, y): return TeamSize.before(x.t, y.t))
	var theirs := Beside.men(reg, f)
	for t in theirs:
		# (The 50th have a Bell too.)
		if mine.any(func(e): return e.t.name == t.name):
			t.name = "%s (%s)" % [t.name, Regiments.said(reg)]
	var guests := _guests(String(f.along))
	if f.has("discs"):
		guests += Soi.comes(mine)      # (it's his)
	var room := mini(TeamSize.limit(), MAX_DEPLOY - theirs.size() - guests.size())
	var rep := guests
	for i in mine.size():
		if i < room:
			rep.append(mine[i])
		else:
			reserves[a.id].append(mine[i].t)
	for t in theirs:
		rep.append({"t": t, "army": -3})
	return rep


## The [C]s of the hub who come along on this mission (Cast.ALONG): under your
## orders, but not off any of your ships.
func _guests(fight: String) -> Array:
	return Cast.along(fight).map(func(t): return {"t": t, "army": -3})


## The men from an escape pod (Pods), in the fight that brings them home.
## They've held out on a piece of high ground here for weeks and they stay on
## it: on overwatch every turn, not under your orders, and the fight isn't lost
## while they stand nor won by them. They were down there already, so they
## don't come out of the gunship (aground: DropOff).
func _place_pod() -> void:
	if relief.is_empty() or relief.has("job") or not _relief_row().has("pod"):
		return
	var men := Pods.guests(String(_relief_row().pod))
	var spots := _pod_ledge(men.size())
	mission.info.guard = String(_relief_row().guard)      # (Mission.goal_state)
	for i in mini(men.size(), spots.size()):
		var u := _make_unit(men[i], -3, Game.REPUBLIC, spots[i])
		u.merge({"holding": true, "aground": true, "move": 0, "ap": 0}, true)
		units.append(u)


## Where they hold: tiles close together with cover from the droids nearest to
## them, high up if there is any height, and well out of reach of a first rush.
## Not where you land, not in a building, and clear of a cannon's blast.
const LEDGE := 2              # how far apart they are at most, from the middle one
const DUG_IN := 20            # aim: they've had weeks to pile things up in front of them
func _pod_ledge(n: int) -> Array:
	var foes := fighters(Game.CIS).map(func(u): return u.cell)
	var starts: Array = mission.map.start
	var off := {}
	for c in compound.get("cells", {}):
		off[c] = true
	for t in mission.map.get("tanks", []):
		for c in FieldMap._cells(t.rect):
			off[c] = true
	var rects: Array = mission.guns.map(func(g): return g.rect)
	var from := func(c: Vector2i, r: Rect2i) -> float: return Vector2(c).distance_to(Vector2(c.clamp(r.position, r.end - Vector2i.ONE)))
	var worth := {}
	var far := {}          # how far the nearest droid is
	for x in cols:
		for y in rows:
			var c := Vector2i(x, y)
			if not walkable(c) or off.has(c) or mission.zone.has_point(c) or rects.any(func(r): return from.call(c, r) <= Mission.BLAST + 1.0):
				continue
			var near := foes.duplicate()
			near.sort_custom(func(a, b): return Vector2(c).distance_squared_to(Vector2(a)) < Vector2(c).distance_squared_to(Vector2(b)))
			var d := Vector2(c).distance_to(Vector2(near[0])) if not near.is_empty() else 9.0
			var home: float = starts.map(func(s): return Vector2(c).distance_to(Vector2(s))).min() if not starts.is_empty() else 9.0
			if home < 5.0 or home > 12.0:
				continue
			var w := float(lift.get(c, 0.0)) * 10.0 - maxf(0.0, 6.5 - d) * 6.0 - maxf(0.0, d - 9.0) * 2.0 - maxf(0.0, 7.0 - home) * 4.0 - maxf(0.0, home - 10.0) * 2.0
			for f in near.slice(0, 3):
				w += cover(c, f) * 0.12
			if not rects.is_empty():
				w -= absf(rects.map(func(r): return from.call(c, r)).min() - 4.5) * 1.5      # ("We live under it.")
			worth[c] = w
			far[c] = d
	# As far from the droids as this field allows, with a view. The rim of the
	# field only where you can see them from your own side (behind the droids'
	# building there's a strip where nobody ever would).
	for least in [6.0, 5.0, 4.0, 3.0, 0.0]:
		for rim in [false, true]:
			var some := {}
			for c in worth:
				if far[c] < least or _overlooks(c) <= 0.25:
					continue
				var seen := starts.any(func(s): return line_of_sight(c, s))
				if (c.x == 0 or c.y == 0 or c.x == cols - 1 or c.y == rows - 1) and not (rim and seen):
					continue
				some[c] = worth[c] + (3.0 if seen else 0.0)
			var got := _huddle(some, n)
			if not got.is_empty():
				return got
	return _huddle(worth, n)


## How much of the ground round a tile you can see from it, 0..1. (A man behind
## a wall is safe there, and no use to anybody.)
func _overlooks(c: Vector2i) -> float:
	var seen := 0
	var all := 0
	for dx in range(-8, 9, 2):
		for dy in range(-8, 9, 2):
			var at := c + Vector2i(dx, dy)
			if Vector2(dx, dy).length() >= 3.0 and walkable(at):
				all += 1
				seen += int(line_of_sight(c, at))
	return seen / maxf(1.0, all)


## The n best of these tiles that lie together, not elbow to elbow: one bomb
## would do for all of them. ([] = there's no room for them)
func _huddle(worth: Dictionary, n: int) -> Array:
	var best := []
	var most := -INF
	for c in worth:
		var here := []
		for dx in range(-LEDGE, LEDGE + 1):
			for dy in range(-LEDGE, LEDGE + 1):
				if worth.has(c + Vector2i(dx, dy)):
					here.append(c + Vector2i(dx, dy))
		here.sort_custom(func(a, b): return worth[a] > worth[b])
		var got := []
		for h in here:
			if got.size() < n and not got.any(func(g): return absi(g.x - h.x) + absi(g.y - h.y) < 2):
				got.append(h)
		if got.size() < n:
			continue
		var sum := 0.0
		for g in got:
			sum += worth[g]
		if sum > most:
			most = sum
			best = got
	return best


## They watch over you: a fresh cone each turn, at the nearest droid.
func _pod_watches() -> void:
	for u in units:
		if u.get("holding", false) and u.hp > 0 and int(u.get("stunned", 0)) <= 0:
			u.ow = cone_for(u, ow_default(u))
			u.ap = 0
			if animate and view:
				view.set_overwatch(u, true, float(u.ow.dir))


## Is every man from the pod still on his feet? (Beside.over)
func pod_unhurt() -> bool:
	return units.all(func(u): return not u.get("holding", false) or u.hp > 0)


## How many clones this fight is made for (TeamSize.share): a detachment, and
## the men of a regiment you come to help. (Whoever comes to help YOU is on top.)
var heads := MAX_DEPLOY
var aside := []              # droids of this world the fight is not about (TeamSize.pick): they go down with the others

func _heads(rep: Array) -> int:
	if not op.is_empty():
		return int(op.get("heads", TeamSize.limit()))
	if test:
		return clampi(rep.size(), TeamSize.START, MAX_DEPLOY)      # (made-up clones: as many as you picked)
	if not relief.is_empty():
		return mini(MAX_DEPLOY, TeamSize.limit() + rep.filter(func(e): return int(e.army) == -3).size())
	return TeamSize.limit()


## Who of these goes down, and who waits aboard: [[go], [stay]]. As many of a
## ship's men as a detachment has room for (TeamSize), and whoever else comes
## along (army -3: other regiments, a [C]); made-up clones (army -1) and a crew
## that is boarded all fight, as far as there's room.
func muster(pool: Array, room := MAX_DEPLOY, most := TeamSize.limit()) -> Array:
	var p := pool.duplicate()
	p.sort_custom(func(x, y): return TeamSize.before(x.t, y.t))
	var out := [[], []]
	var mine := 0
	for e in p:
		var counts: bool = not int(e.army) in [-3, -1] and boarding.is_empty()
		if out[0].size() >= room or counts and mine >= most:
			out[1].append(e)
			continue
		mine += 1 if counts else 0
		out[0].append(e)
	return out


## Who rides the gunship down: the troopers of a pool that will stand on the
## field, officers first.
func party_of(pool: Array) -> Array:
	return muster(pool)[0].map(func(e): return e.t)


## The detachment start(pid) will land.
func drop_party(pid: String) -> Array:
	return party_of(_helped_pool(pid).filter(func(p): return int(p.army) != -3))


## The clones the opening's outpost fight lands.
func tutorial_party() -> Array:
	var pool := []
	for s in _first_squads():
		for t in s.troopers:
			pool.append({"t": t, "army": int(Game.mixoo_ship().id)})
	return party_of(pool)


func _field_pool(pid: String) -> Array:
	var pool := []
	var field := Game.field_squad(pid)
	for a in Game.armies_at(pid, Game.REPUBLIC):
		reserves[a.id] = []
		for s in a.squads:
			for t in s.troopers:
				if t.get("wounded", false):
					continue
				if not field.is_empty() and s == field.squad and not Works.busy(t):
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
## orbit have no part in this: they give fire support calls.)
func _defence_volley(pid: String) -> void:
	var shots := Game.ground_guns(pid) * 2
	var hits := 0
	for k in shots:
		var foes := alive(Game.CIS)
		if foes.is_empty():
			break
		var u: Dictionary = foes[randi() % foes.size()]
		perks.hurt(u, 2, true)
		hits += 1
		if u.hp <= 0 and view != null:
			view.die(u, Vector3(randf_range(-2.4, 2.4), 2.8, randf_range(-2.4, 2.4)), true)     # (shells from the air)
	if hits > 0:
		_log_msg("Planet guns: %d hits on the attackers" % hits)
		_refresh_ui()
		if fighters(Game.CIS).is_empty():
			_check_end(true)


func _begin(pid: String, biome: String, title: String, rep: Array, cis: Array, on_deck := {}, for_prize := {}) -> void:
	_fight += 1
	_filmed = -1
	planet_id = pid
	deck = on_deck
	prize = for_prize
	_deck_reset()
	units.clear()
	perks = BattlePerks.new(self)
	perks.packed = Pods.packs()
	chain = BattleCommand.new(self)
	aboard = DeckDroids.new(self)
	radio = DroidRadio.new(self)
	rockets = DroidRocket.new(self)
	wits = DroidWits.new(self)
	selected = {}
	_log_lines.clear()
	round_no = 1
	player_turn = true
	busy = false
	orbit = {}
	strikes = 0
	foe_strikes = 0
	strike_used = false
	mode = "move"
	target = {}
	incoming = Vector2i(-1, -1)
	doors = []
	props = []
	compound = {}
	rescued = []
	spoils = {"credits": 0, "supplies": 0, "intel": []}
	counted = false
	_guard_used = false
	_down_tip = {}
	lift = {}
	ramps = {}
	decks = {}
	trench = null
	_fixed = {}
	mission = null
	sight = null
	op = next_op
	next_op = {}
	air = FieldAir.new(self)
	if next_mission != "" and deck.is_empty() and Game.planets.has(pid) and not Terrain.biome(biome).get("indoor", false):
		if relief.get("job", {}).has("discs"):
			mission = SoiDiscs.new(self)
		elif relief.get("job", {}).has("search"):
			mission = SearchRescue.new(self)
		else:
			mission = Mission.new(next_mission, self, not ours(pid) or not op.is_empty())
		if not relief.is_empty():
			mission.known = String(_relief_row().get("known", "attack already under way"))
			mission.edge = _relief_row().get("edge", {})
		elif not op.is_empty():
			mission.edge = op.edge
			mission.known = String(op.edge.get("known", ""))
		elif test:
			mission.known = Mission.KNOWN_BY.get(next_mission + ("" if mission.attacking else "_ours"), "")
		else:
			mission.known = Mission.expected(pid)
			mission.edge = next_edge
	if pid == VetLanding.PID:
		mission = VetLanding.new(self)
	elif pid == ColdFight.PID:
		mission = ColdFight.begun(self)
	elif not SoiFight.next.is_empty():
		mission = SoiFight.new(self)
	elif not RidgeFight.next.is_empty():
		mission = RidgeFight.new(self)
	else:
		SoiFight.stop()
		RidgeFight.stop()
	next_mission = ""
	next_edge = {}
	heads = _heads(rep) if not (SoiFight.on(self) or ColdFight.on(self) or RidgeFight.on(self)) else mission.heads()
	aside = []
	if mission != null and not relief.is_empty():
		mission.info.merge(_relief_row().get("own", {}), true)
	elif mission != null and not op.is_empty():
		mission.info.merge(op.get("own", {}), true)
	if VetLanding.on(self) or ColdFight.on(self):
		mission.set_up()
	elif mission != null:
		air = FieldAir.new(self, FieldAir.at(pid))
		air.blackout = bool(mission.edge.get("dark", false))
		_make_field()
		_deploy_field(rep, cis)
		_place_turrets()
		mission.set_up()
		_place_pod()
		air.set_up()
		sight = FieldSight.new(self)
		radio.pick(DroidRadio.force == 1 if test else not SoiFight.on(self) and not RidgeFight.on(self) and relief.is_empty() and op.is_empty() and DroidRadio.at(pid))
	elif deck.is_empty():
		_make_map()
		_deploy(Game.REPUBLIC, rep)
		_deploy(Game.CIS, _enough(cis) if not relief.is_empty() else cis)
		_place_turrets()
	else:
		_deck_setup(rep, cis)
	perks.landed()
	chain.landed()
	air.hand_out()
	if sight != null:
		sight.plan_beats()
		sight.note()
	wits.landed()
	animate = true
	_ending = false
	if deck.is_empty():
		view.rules = self
		view.build(biome, grid, units, compound, doors, props)
	else:
		view.rules = self
		view.build_deck(deck, grid, units)
	_pod_watches()
	view.show()
	hud.modulate.a = 1.0      # (left while the last film of the one before was on)
	hud.begin(title)
	if not tutorial:
		hud.lesson("")
		if RidgeFight.on(self):
			hud.lesson("Field radio: one pick per turn. Listen: shows droids near the holes. Talk: holes can move and shoot. Lamp lit: droids close to that hole.")
		elif sight != null and not test and not Game.flags.get("dark_told", false):
			Game.flags["dark_told"] = true
			hud.lesson("Droids stay hidden until a clone spots them. Best sight: ARF, BARC, snipers. Send them first.")
		elif trench != null and not test and not Game.flags.get("trench_told", false):
			Game.flags["trench_told"] = true
			hud.lesson("Trench. Cover: 30 from outside, none from inside. Shell hole: 20. Mud: 2 per tile. Climbing out: +1.")
		elif air.kind != "" and not test and not Game.flags.get("air_told_" + air.kind, false):
			Game.flags["air_told_" + air.kind] = true
			hud.lesson(air.lesson())
		elif mission != null and mission.known != "" and mission.attacking and not test and not Game.flags.get("known_told", false):
			Game.flags["known_told"] = true
			hud.lesson("Droids alerted: %s. No surprise bonus. Find cover first." % mission.known)
		elif mission != null and not mission.dome.is_empty() and not Game.flags.get("dome_told", false):
			Game.flags["dome_told"] = true
			hud.lesson("Energy shield. Stops: blasters, rockets. Lets through: soldiers, detonators. Walk in to fire.")
	show()
	_landing_begin()
	# XCOM-style: your first clone is already in command. (One with somewhere
	# to go: the men in the middle of the group are boxed in at first.)
	var ready := fighters(Game.REPUBLIC).filter(func(m): return int(m.ap) > 0)
	var loose := ready.filter(func(m): return not reachable(m).is_empty())
	if player_turn and not ready.is_empty():
		selected = (ready if loose.is_empty() else loose)[0]
		if not deck.is_empty() or mission != null:
			view.focus(selected.cell)
	_refresh_ui()
	# Nobody fit to fight? Then it's over before it starts.
	if fighters(Game.REPUBLIC).is_empty() or fighters(Game.CIS).is_empty():
		view.skip_landing()
		_check_end(true)


# ================================================================ the landing

var _landing_cover: Control       # over everything while the gunship sets the detachment down
var _landing_hid: Array = []      # [panel, its alpha] for everything hidden meanwhile
var _landing_tw: Tween            # ... and coming back
var _landing_hold: SkipHold

## While the landing plays the screen is the picture's: black bars top and
## bottom, no panels, no orders. Holding a key or the mouse skips it (SkipHold).
func _landing_begin() -> void:
	# A landing that was cut off (a new battle began in mid-air) leaves nothing
	# behind, nor one whose panels were still coming back.
	if _landing_tw != null:
		_landing_tw.kill()
		_landing_tw = null
	for e in _landing_hid:
		if is_instance_valid(e[0]):
			(e[0] as Control).modulate.a = float(e[1])
	_landing_hid = []
	if _landing_cover != null:
		_landing_cover.hide()
	if view == null or not view.landing():
		Sfx.mission_music()     # no landing to watch: the company's theme sinks at once
		return
	busy = true
	if _landing_cover == null:
		_landing_cover = Control.new()
		_landing_cover.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_landing_cover.mouse_filter = Control.MOUSE_FILTER_STOP
		for top in [true, false]:
			var bar := ColorRect.new()
			bar.color = Color.BLACK
			bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
			bar.anchor_right = 1.0
			bar.anchor_top = 0.0 if top else 1.0 - Cinematic.BAR
			bar.anchor_bottom = Cinematic.BAR if top else 1.0
			_landing_cover.add_child(bar)
		_landing_hold = SkipHold.new(true).corner(true, Vector2(40, 14))
		_landing_hold.skipped.connect(func(): view.skip_landing())
		_landing_cover.add_child(_landing_hold)
		add_child(_landing_cover)
		view.landed.connect(_landing_over)
	move_child(_landing_cover, -1)
	for c in _landing_cover.get_children():
		c.visible = not view.rising()      # (that one comes out of a scene that has no bars)
	_landing_hold.reset()
	_landing_cover.modulate.a = 1.0
	_landing_cover.show()
	_landing_hid = []
	for c in get_children():
		if c is Control and c != _landing_cover:
			_landing_hid.append([c, (c as Control).modulate.a])
			(c as Control).modulate.a = 0.0


func _landing_over() -> void:
	busy = false
	Sfx.mission_music()         # they're down: the theme sinks under the fight
	var tw := create_tween().set_parallel(true)
	_landing_tw = tw
	for e in _landing_hid:
		if is_instance_valid(e[0]):
			tw.tween_property(e[0], "modulate:a", float(e[1]), 0.45)
	tw.finished.connect(func(): _landing_hid = [])
	if _landing_cover != null:
		tw.tween_property(_landing_cover, "modulate:a", 0.0, 0.45)
		tw.chain().tween_callback(_landing_cover.hide)
	_refresh_ui()


func _perk(u: Dictionary, id: String) -> bool:
	return u.get("perks", []).has(id)


## A standing friendly with this perk (spotters help the whole squad).
func _ally_perk(side: String, id: String) -> Dictionary:
	for a in alive(side):
		if _perk(a, id):
			return a
	return {}


const BARRAGE := 2           # orbital hits

## Forward Observer: on a siege landing, ships hit the droids before you move.
func _opening_barrage(pid: String) -> void:
	if ours(pid):
		return
	var s := _ally_perk(Game.REPUBLIC, "spot_barrage")
	if s.is_empty():
		return
	var hits := 0
	for k in BARRAGE:
		var foes := alive(Game.CIS)
		if foes.is_empty():
			break
		var u: Dictionary = foes[randi() % foes.size()]
		perks.hurt(u, 2, true)
		hits += 1
		if u.hp <= 0 and view != null:
			view.die(u, Vector3(randf_range(-2.4, 2.4), 2.8, randf_range(-2.4, 2.4)), true)     # (shells from the air)
	_log_msg("%s: fleet fire support. Droids hit: %d." % [s.t.name, hits])
	_refresh_ui()
	if fighters(Game.CIS).is_empty():
		_check_end(true)


# ================================================================ fire support from orbit

## Who holds the sky, and what it gives each side for this fight.
func _orbit_of(pid: String, sky: String) -> Dictionary:
	match sky:
		"ours":
			return {"state": "ours", "strikes": 2, "foe_strikes": 0, "shield": false, "short": "SKY: OURS", "line": "Orbit: ours. Fire support: 2 strikes."}
		"theirs":
			return {"state": "theirs", "strikes": 0, "foe_strikes": 2, "shield": false, "short": "SKY: THEIRS", "line": "Orbit: enemy. Bombardments: 2."}
		"contested":
			return {"state": "contested", "strikes": 0, "foe_strikes": 0, "shield": false, "short": "SKY CONTESTED", "line": "Orbit: contested. No fire support for either side."}
		"none":
			return {"state": "none", "strikes": 0, "foe_strikes": 0, "shield": false, "short": "", "line": ""}
	return Game.orbit_state(pid)


func _orbit_setup(pid: String, sky: String) -> void:
	orbit = _orbit_of(pid, sky)
	strikes = int(orbit.get("strikes", 0))
	foe_strikes = TeamSize.few(int(orbit.get("foe_strikes", 0)), heads)
	if foe_strikes > 0:
		_log_msg("Orbit: enemy. Bombardments: %d." % foe_strikes)
	elif String(orbit.get("line", "")) != "":
		_log_msg(orbit.line)
	if not test:
		# What Hunker's calls in the space battle earned the landing.
		var bonus: Dictionary = Game.take_ground_bonus(pid)
		if int(bonus.strikes) > 0:
			strikes += int(bonus.strikes)
			_log_msg("Fire support from Hunker: +%d" % int(bonus.strikes))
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
		perks.hurt(u, 2, true)
		hits += 1
		if u.hp <= 0 and view != null:
			view.die(u, Vector3(randf_range(-2.4, 2.4), 2.8, randf_range(-2.4, 2.4)), true)     # (shells from the air)
	if hits > 0:
		_log_msg("ARC-170 strafing run. Droids hit: %d." % hits)
	if fighters(Game.CIS).is_empty():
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
	for x in cols:
		for y in rows:
			var c := Vector2i(x, y)
			var score := 0
			for t in strike_cells(c):
				var u := unit_at(t)
				if u.is_empty() or u.side != side and not _reckons_with(side, u):
					continue
				if u.side == side:
					score -= 3
				else:
					score += 2 if t == c else 1
			if score > int(best.score):
				best = {"cell": c, "score": score}
	return best


## Does that side know this one is there (so it can plan by it)?
func _reckons_with(side: String, u: Dictionary) -> bool:
	if sight == null:
		return true
	return in_sight(u) if side == Game.REPUBLIC else sight.foes().any(func(m): return is_same(m, u))


## A salvo from orbit lands on the 3x3 around c. It doesn't care whose side
## anyone is on, and it flattens crates (walls stand). Returns how long the
## show takes.
## gun: the tank or the rocket B2 that fired it, if it isn't from orbit.
func _strike(c: Vector2i, by: String, gun := {}) -> float:
	var cells := strike_cells(c)
	var hits := []
	var down := {Game.REPUBLIC: 0, Game.CIS: 0}
	var hurt := {Game.REPUBLIC: 0, Game.CIS: 0}
	for t in cells:
		if grid[t.x][t.y] == CRATE and not _fixed.has(t) and not props.any(func(p): return p.cell == t):
			grid[t.x][t.y] = FLOOR
			if animate and view:
				view.clear_cover(t)
	for e in in_blast(cells, c):
		var u: Dictionary = e[0]
		if sight != null:
			sight.give_away(u)
		var dmg := perks.hurt(u, blast_dmg(c, e[1], STRIKE_CENTRE, STRIKE_EDGE, true), true)
		hurt[u.side] += 1
		if u.hp <= 0:
			down[u.side] += 1
		hits.append({"u": u, "dmg": dmg, "killed": u.hp <= 0})
	var ours: bool = by == Game.REPUBLIC
	var rocket: bool = gun.get("kind", "") == "rocket"
	var text := "Fire support" if ours else ("Enemy strike" if gun.is_empty() else ("Rocket" if rocket else "Tank shell"))
	if hits.is_empty():
		text += ": no hits."
	else:
		var parts := []
		if hurt[Game.CIS] > 0:
			parts.append("droids hit: %d, destroyed: %d" % [hurt[Game.CIS], down[Game.CIS]])
		if hurt[Game.REPUBLIC] > 0:
			parts.append("[color=#ff8080]clones hit: %d, down: %d[/color]" % [hurt[Game.REPUBLIC], down[Game.REPUBLIC]])
		text += ": " + ", ".join(parts) + "."
	_log_msg(text)
	if not animate or view == null:
		return 0.0
	if rocket:
		return RocketFx.fires(view, gun, c, cells, hits)
	return view.strike(c, cells, hits, ours) if gun.is_empty() else view.goals.tank_fires(gun, c, cells, hits)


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
	_log_msg("[color=#ffd166]Orbit: contested. Fire support stopped.[/color]")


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
	_log_msg("[color=#ff6060]Incoming![/color] Enemy strike on the red zone at the end of your turn. Move out.")


## The droid outpost on Anaxes: a wall with a gate on their side, crates
## and stores to move up through on yours. (Deploy columns stay clear.)
const OUTPOST_CRATES := [Vector2i(2, 4), Vector2i(3, 1), Vector2i(3, 7), Vector2i(5, 3), Vector2i(5, 5), Vector2i(6, 1),
	Vector2i(6, 7), Vector2i(7, 4), Vector2i(8, 2), Vector2i(8, 6), Vector2i(11, 3), Vector2i(11, 5)]
const OUTPOST_WALLS := [Vector2i(10, 0), Vector2i(10, 1), Vector2i(10, 2), Vector2i(10, 6), Vector2i(10, 7), Vector2i(10, 8)]


func _make_map() -> void:
	cols = FIELD_COLS
	rows = FIELD_ROWS
	grid = []
	for x in cols:
		var col := []
		col.resize(rows)
		col.fill(FLOOR)
		grid.append(col)
	var lay := layout
	layout = ""
	if lay == "outpost":
		for c in OUTPOST_CRATES:
			grid[c.x][c.y] = CRATE
		for c in OUTPOST_WALLS:
			grid[c.x][c.y] = WALL
		# The outpost's computer core (Rook pulls his intel from it after the
		# fight) and its storeroom, locked: Chime, the squad's Signaller,
		# can slice it open.
		_build_compound(Compound.place(Compound.OUTPOST_STORE, 11, 6, false, false, "outpost_store"), "loot")
		_add_terminal(OUTPOST_CORE, "core")
		return
	# Keep the two deploy zones (2 columns each side) clear.
	for i in 16:
		var c := Vector2i(2 + randi() % (cols - 4), randi() % rows)
		grid[c.x][c.y] = CRATE
	for i in 3:
		var c := Vector2i(3 + randi() % (cols - 6), randi() % (rows - 2))
		var vertical := randi() % 2 == 0
		for k in 2 + randi() % 2:
			var w := c + (Vector2i(0, k) if vertical else Vector2i(k, 0))
			if w.x < cols - 2 and w.y < rows:
				grid[w.x][w.y] = WALL
	# A droid compound on most fields (not in a ship's corridors).
	var odds := COMPOUND_ODDS
	if test and Compound.force != "":
		odds = 1.0 if Compound.force == "always" else 0.0
	if not Terrain.biome(planet_id if planet_id != "tutorial" else "ship").get("indoor", false) and randf() < odds:
		var rng := RandomNumberGenerator.new()
		rng.randomize()
		var c := Compound.pick(cols, rows, rng)
		for i in 8:
			if not c.is_empty():
				break
			c = Compound.pick(cols, rows, rng)
		if not c.is_empty():
			_build_compound(c, "" if c.vault.x < 0 else ("captive" if rng.randf() < CAPTIVE_ODDS else "loot"))
	_open_ways()


## A mission's field: FieldMap lays it out, the buildings go on it as they do
## on a small field.
func _make_field() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = randi()
	var spec: Dictionary = mission.spec()
	if test and Compound.force == "none" and not mission.kind in ["rescue", "secure", "cells"]:     # (he has to be locked up somewhere)
		spec.sites = []
	elif test and Compound.force_plan != "" and not spec.sites.is_empty():
		spec.sites[0].plans = [Compound.force_plan]
	var m := FieldMap.make(spec, rng)
	for i in (14 if mission.kind in ["secure", "cells"] else 0):
		# (A base with one building isn't much of a base, and a prison needs its cells.)
		if m.sites.size() >= spec.sites.size():
			break
		var other := FieldMap.make(spec, rng)
		if other.sites.size() > m.sites.size():
			m = other
	mission.map = m
	cols = m.cols
	rows = m.rows
	grid = m.grid
	lift = m.lift
	ramps = m.ramps
	trench = m.get("trench")
	for d in m.decks:
		for c in FieldMap._cells(d.top):
			decks[c] = true
	for g in m.guns:
		for c in FieldMap._cells(g):
			_fixed[c] = true
	var own: Array = m.gens + [m.core] + m.tanks.map(func(t): return t.rect)
	if not m.armour.is_empty():
		own.append(m.armour.rect)
	for g in own:
		for c in FieldMap._cells(g):
			_fixed[c] = true
	for c in FieldMap._cells(m.canal):
		if grid[c.x][c.y] == FieldMap.GAP:
			_fixed[c] = true
	if m.relay.x >= 0:
		_fixed[m.relay] = true
	for c in FieldMap._cells(m.landmark):
		_fixed[c] = true
	for i in m.sites.size():
		var c: Dictionary = m.sites[i]
		var vault := ""
		if c.vault.x >= 0:
			if mission.kind == "cells" and i == 0:
				vault = "cells"
			elif mission.kind == "rescue" and i == 0:
				vault = "captive"
			else:
				# (Where the job is to clear the field, or to hold what is yours,
				# nobody is locked up: a prisoner makes it a rescue.)
				vault = "loot" if mission.kind in ["rescue", "cells", "power", "clear"] or not mission.attacking or SoiFight.on(self) or rng.randf() >= CAPTIVE_ODDS or props.any(func(p): return p.kind == "captive") else "captive"
		_build_compound(c, vault)
	if not m.wall.is_empty():
		_build_compound(m.wall, "")
	_open_ways()


## The clones at the landing, together; the droids in groups at their posts
## (or, when they are the ones attacking, along their edge of the field).
func _deploy_field(rep: Array, cis: Array) -> void:
	for p in rep + cis:
		if p.army != -1 and not reserves.has(p.army):
			reserves[p.army] = []
	var cells: Array = mission.map.start.filter(func(c): return walkable(c))
	var who := muster(rep)
	for i in who[0].size():
		if i < cells.size():
			units.append(_make_unit(who[0][i].t, who[0][i].army, Game.REPUBLIC, cells[i]))
		else:
			_hold_back(who[0][i])
	for e in who[1]:
		_hold_back(e)
	cis = _enough(cis)
	cis.append_array(mission.more(cis.size()))
	# Theirs: the general (if any) and the officers first.
	cis.sort_custom(func(x, y):
		if x.t.get("boss", false) != y.t.get("boss", false):
			return x.t.get("boss", false)
		return Game.rank_order(x.t.rank) < Game.rank_order(y.t.rank))
	var n: int = mission.first(cis.size())
	var posts: Array = []
	if mission.kind == "relay" or (mission.kind in ["clear", "hold"] and not mission.guards):
		var line := []
		for x in [cols - 1, cols - 2]:
			for y in rows:
				line.append(Vector2i(x, y))
		line.shuffle()
		posts = [line]
		if mission.kind != "relay":
			posts.append_array(mission.map.posts.slice(0, 2))
	else:
		posts = mission.map.posts.slice(0, clampi(ceili(n / 2.0), 1, mission.map.posts.size()))
	for i in cis.size():
		var at := Vector2i(-1, -1)
		var g := i % maxi(1, posts.size())
		if i < n:
			for k in posts.size():
				g = (i + k) % posts.size()
				for c in posts[g] if trench == null else _dug_posts(posts[g], cis[i].t):
					if walkable(c) and not _in_vault(c) and not mission.map.get("tanks", []).any(func(t): return (t.rect as Rect2i).has_point(c)):
						at = c
						break
				if at.x >= 0:
					break
		if at.x < 0:
			_hold_back(cis[i])
			mission.waiting.append(cis[i])
			continue
		var u := _make_unit(cis[i].t, cis[i].army, Game.CIS, at)
		u.post = g
		u.awake = not mission.guards or mission.known != "" and (g > 0 or not mission.info.has("guard"))
		u.idle = mission.guards and mission.known == ""
		units.append(u)


## The tiles of a post in a trench, for this droid: first the ones with nobody
## right beside them (one detonator would do for both). A droideka is too big
## for a trench: it stands on the ground behind.
func _dug_posts(post: Array, t: Dictionary) -> Array:
	if DroidRig.kind_for(t) == "droideka" and not post.is_empty():
		var at: Vector2i = post[0]
		var near := {at: true}      # (and not shut in behind a wall)
		var queue := [at]
		while not queue.is_empty():
			var c: Vector2i = queue.pop_front()
			for d in DIRS4:
				if not near.has(c + d) and passable(c + d) and can_step(c, c + d):
					near[c + d] = true
					queue.append(c + d)
		var out := near.keys().filter(func(c): return c.x >= at.x and not trench.has(c) and not trench.mud.has(c))
		out.sort_custom(func(a, b): return Vector2(a).distance_squared_to(Vector2(at)) < Vector2(b).distance_squared_to(Vector2(at)))
		return out
	var alone := post.filter(func(c): return not units.any(func(u): return u.side == Game.CIS and _cheb(u.cell, c) <= 1))
	return alone + post.filter(func(c): return not alone.has(c))


## The droids this fight is against. (An operation has shared them out over its
## jobs already.)
func _enough(cis: Array) -> Array:
	if not op.is_empty() or SoiFight.on(self) or RidgeFight.on(self) or SearchRescue.on(self):
		return cis
	var who := TeamSize.pick(cis, heads)
	for e in who[1]:
		_hold_back(e)
		aside.append(e.t)
	return who[0]


## He stays aboard (and comes through the battle untouched).
func _hold_back(p: Dictionary) -> void:
	if not reserves.has(p.army):
		reserves[p.army] = []
	reserves[p.army].append(p.t)


## No field may be cut in two: from your deploy zone there must be a way to
## their deploy zone, to the outside of every compound door, and to a tile
## beside every terminal, locker and prisoner (vault doors count as open:
## a Signaller can slice them). Where there isn't, the cheapest line through
## the scattered crates and walls is cleared (never the compound's own walls).
func _open_ways() -> void:
	var targets := []
	for y in rows:
		targets.append(Vector2i(cols - 1, y))
	for d in doors:
		for k in DIRS4:
			var o: Vector2i = d.cell + k
			if in_bounds(o) and not compound.get("cells", {}).has(o):
				targets.append(o)
	for p in props:
		var near := []
		for dx in [-1, 0, 1]:
			for dy in [-1, 0, 1]:
				var o: Vector2i = p.cell + Vector2i(dx, dy)
				if o != p.cell and in_bounds(o) and grid[o.x][o.y] == FLOOR:
					near.append(o)
		if not near.is_empty():
			targets.append(near[0])
	if mission != null:
		targets.append_array(mission.map.must)
	var cells: Dictionary = compound.get("cells", {})
	var cost := {}
	var prev := {}
	var dq: Array = []
	for y in rows:
		var s := Vector2i(0, y)
		cost[s] = 0 if grid[0][y] == FLOOR else 1
		dq.append(s)
	# 0-1 search: a floor tile is free, a scattered crate or wall costs 1, the
	# compound's walls can't be crossed (its doors can).
	while not dq.is_empty():
		var c: Vector2i = dq.pop_front()
		for k in DIRS4:
			var n: Vector2i = c + k
			if not in_bounds(n):
				continue
			var step := 0
			if _fixed.has(n) or not can_step(c, n):
				continue
			if cells.has(n):
				if String(cells[n]) == "#" or (grid[n.x][n.y] != FLOOR and not _doors.has(n)):
					continue
			elif grid[n.x][n.y] != FLOOR:
				step = 1
			var nc: int = int(cost[c]) + step
			if cost.has(n) and int(cost[n]) <= nc:
				continue
			cost[n] = nc
			prev[n] = c
			if step == 0:
				dq.push_front(n)
			else:
				dq.push_back(n)
	for t in targets:
		if not cost.has(t) or int(cost[t]) == 0:
			continue
		var c: Vector2i = t
		while true:
			if not cells.has(c) and grid[c.x][c.y] != FLOOR:
				grid[c.x][c.y] = FLOOR
			if not prev.has(c):
				break
			c = prev[c]
		# Clearing one line frees what lay behind it: costs along it are 0 now,
		# good enough for the next target (worst case a second line is cut).


const COMPOUND_ODDS := 0.75     # a ground battle with a droid compound on the field
const CAPTIVE_ODDS := 0.4       # a vault holds a captured clone (else a locker of loot)
const TURRET_ODDS := 0.5        # a compound has a droid gun turret
const TURRET_AWAY := 7          # ... this many tiles from where you land
const OUTPOST_CORE := Vector2i(12, 1)


## Lays a compound onto the grid: walls, doors, the terminal and the vault.
## vault: what's locked inside ("loot", "captive" or "").
## A second building on the same field joins the first (compound.rects has
## them all; rect stays the main one's).
func _build_compound(c: Dictionary, vault: String) -> void:
	if compound.is_empty():
		compound = c.duplicate(true)
		compound.rects = [c.rect]
	else:
		compound.cells.merge(c.cells)
		for k in ["doors", "inside", "vault_room"]:
			(compound[k] as Array).append_array(c[k])
		compound.rects.append(c.rect)
	for cell in c.cells:
		if not in_bounds(cell):
			continue
		match String(c.cells[cell]):
			"#":
				grid[cell.x][cell.y] = WALL
			"c":
				grid[cell.x][cell.y] = CRATE
			_:
				grid[cell.x][cell.y] = FLOOR
	for d in c.doors:
		doors.append({"cell": d.cell, "state": "locked" if d.vault else "auto", "vault": d.vault,
			"across_x": Compound.door_across_x(c.cells, d.cell), "gate": d.get("gate", false)})
		# Keep the way in clear: no crate right outside a door.
		for k in DIRS4:
			var o: Vector2i = d.cell + k
			if in_bounds(o) and not c.cells.has(o) and grid[o.x][o.y] != FLOOR and not _fixed.has(o):
				grid[o.x][o.y] = FLOOR
	for i in doors.size():
		_doors[doors[i].cell] = i
	if c.terminal.x >= 0:
		_add_terminal(c.terminal, "compound")
	if c.vault.x >= 0:
		if vault == "loot":
			grid[c.vault.x][c.vault.y] = CRATE
			props.append({"kind": "locker", "cell": c.vault, "used": false, "name": "Supply locker"})
		elif vault == "captive":
			props.append({"kind": "captive", "cell": c.vault, "used": false, "name": "Captured clone", "t": _captive_trooper()})
		elif vault == "cells":
			# (A cell for everyone they hold: Operation.live.held.)
			var held: Array = mission.edge.get("held", [])
			for i in c.vaults.size():
				var t: Dictionary = held[i] if i < held.size() else _captive_trooper()
				props.append({"kind": "captive", "cell": c.vaults[i], "used": false, "name": "Captured clone", "t": t})


## A terminal standing on a tile (half cover; you use it from next to it).
## kind: "compound" (intel, the doors, the turrets) or "core" (the tutorial).
func _add_terminal(c: Vector2i, kind: String) -> void:
	grid[c.x][c.y] = CRATE
	props.append({"kind": "terminal", "term": kind, "cell": c, "used": false,
		"name": "Outpost computer core" if kind == "core" else "Compound terminal"})


## The clone the droids are holding: a made-up trooper of a random class.
## (In a tracker campaign he can't join: he's flown home, see _finish.)
func _captive_trooper() -> Dictionary:
	if not relief.is_empty() and _relief_row().has("prisoner"):
		return Beside.prisoner(relief.reg, _relief_row())   # one of theirs (beside.gd)
	if not test and Game.planets.has(planet_id) and Game.planets[planet_id].has("inmate"):
		return Game.planets[planet_id].inmate.duplicate(true)      # the one you had to leave there
	var classes := ["infantry", "infantry", "infantry", "medic", "arf", "sniper", "signaller", "ordnance", "mp"]
	var cls: String = classes[randi() % classes.size()]
	return {"name": "CT-%04d" % (1000 + randi() % 9000), "rank": ["private", "private", "lance", "corporal"][randi() % 4],
		"role": "", "cls": cls, "uid": -2000 - randi() % 1000,   # a battle-only id; the campaign gives him a real one
		"captive": true}


## Droid gun turrets: one by the compound now and then. A turret never moves; a
## terminal can shut it down, or a Signaller can turn it.
func _place_turrets() -> void:
	var odds := 1.0 if test and Compound.force == "always" else TURRET_ODDS
	if compound.is_empty() or randf() >= odds or tutorial or air.blackout or (mission != null and mission.info.get("quiet", false)):
		return
	var spots := []
	var start: Array = mission.map.get("start", []) if mission != null else []
	var xs := {}
	# (In a town the first building is right where you land: any of them does.)
	for r in (compound.rects if mission != null and mission.info.has("city") else [compound.rect]):
		for x in range(maxi(r.position.x - 1, 3), mini(r.end.x + 1, cols - 2)):
			xs[x] = true
	for x in xs:
		for y in rows:
			var c := Vector2i(x, y)
			if not walkable(c) or compound.cells.has(c) or _doors.has(c) or trench != null and (trench.has(c) or trench.mud.has(c)):
				continue
			# (Nor right on top of your men as they land.)
			if start.any(func(s): return _cheb(s, c) < TURRET_AWAY):
				continue
			# Beside a door's way in is no good; beside cover is.
			var near_door := false
			for d in doors:
				if maxi(absi(d.cell.x - c.x), absi(d.cell.y - c.y)) <= 1:
					near_door = true
			if not near_door and _has_cover_near(c):
				spots.append(c)
	if spots.is_empty():
		return
	var at: Vector2i = spots[randi() % spots.size()]
	var t := {"name": "Droid gun turret", "rank": "private", "role": "", "droid": true, "turret": true, "uid": -700 - randi() % 99}
	units.append(_make_unit(t, -1, Game.CIS, at))


func _deploy(faction: String, pool: Array) -> void:
	for p in pool:
		if p.army != -1 and not reserves.has(p.army):
			reserves[p.army] = []
	# Officers first, the rest stay in reserve (and survive the battle).
	if faction == Game.REPUBLIC:
		var who := muster(pool)
		for e in who[1]:
			_hold_back(e)
		pool = who[0]
	else:
		pool.sort_custom(func(x, y): return Game.seniority(x.t) < Game.seniority(y.t))
	var cells := []
	var xs := [0, 1] if faction == Game.REPUBLIC else [cols - 1, cols - 2]
	for x in xs:
		for y in rows:
			var c := Vector2i(x, y)
			if walkable(c) and not _in_vault(c):
				cells.append(c)
	cells.shuffle()
	# A couple of droids hold the compound.
	if faction != Game.REPUBLIC and not compound.is_empty():
		var inside: Array = compound.inside.filter(func(c): return walkable(c))
		inside.shuffle()
		for k in mini(2, inside.size()):
			cells.push_front(inside[k])
	for i in pool.size():
		if i >= MAX_DEPLOY or i >= cells.size():
			_hold_back(pool[i])
			continue
		units.append(_make_unit(pool[i].t, pool[i].army, faction, cells[i]))


func _in_vault(c: Vector2i) -> bool:
	return not compound.is_empty() and (compound.vault_room as Array).has(c)


func _make_unit(t: Dictionary, army_id: int, faction: String, cell: Vector2i) -> Dictionary:
	var r := Game.rank_info(t.rank)
	var droid: bool = t.get("droid", false)
	var u := {
		"t": t, "army": army_id, "side": faction, "cell": cell,
		"hp": (5 if not droid else (DroidKinds.HP if not tutorial else 3)) + r.hp + DroidKinds.lead(t),
		# Clones are good shots, B1s famously aren't.
		"aim": (BASE_AIM_DROID if droid else BASE_AIM_CLONE) + r.bonus,
		"move": 4 if droid else 5,
		"range": 9,
		"dmg": 2,
		"ap": 2,
		"weapon": "rifle",
		"label": r.short,
		"color": Color(r.c),
		"ow": {},
	}
	if not droid:
		var mine := Classes.stats(Classes.of(t))
		for k in ["hp", "aim", "move", "range", "dmg"]:
			u[k] += mine[k] - Classes.PLAIN[k]
		u.weapon = mine.weapon
		# What he carries instead of the carbine.
		var arms: Dictionary = Guns.FIGHTS.get(Guns.carried(t), {})
		if not arms.is_empty():
			u.weapon = arms.weapon
			u.dmg += int(arms.dmg)
			u.range += int(arms.range)
		u.slicer = Abilities.can_slice(t)
	elif DroidRig.kind_for(t) == "b2":
		# Super battle droids: tougher, and steadier on overwatch.
		u.hp += 2
		u.aim += 5
	if droid:
		DroidKinds.arm(u)
	if t.get("turret", false):
		u.hp = TURRET_HP
		u.aim = TURRET_AIM
		u.move = 0
		u.range = 10
		u.dmg = 3
		u.label = "TURRET"
		u.turret = true
	match t.get("look", ""):
		"officer":
			u.aim += 10
			u.hp += 2
	u.hp += int(t.get("armour", 0))
	# Class perks, and his own buttons. Droids have none.
	if faction == Game.REPUBLIC and not droid:
		perks.arm(u, ours(planet_id))
		if not tutorial:
			u.hp += Skills.health(t)
	if t.get("boss", false):
		# A Separatist general: tough, sharp-eyed and hits hard.
		u.hp += 10
		u.aim += 15
		u.dmg += 1
		u.label = "★"
	u.max_hp = u.hp
	# (Flown on from another job of the same mission: his wounds came along.)
	if faction == Game.REPUBLIC and not op.is_empty():
		u.hp = maxi(1, int(u.hp) - Operation.lack(t))
	return u


# ================================================================ rules

func unit_at(c: Vector2i) -> Dictionary:
	for u in units:
		if u.cell == c and u.hp > 0:
			return u
	return {}


## Who a blast over these tiles reaches: [unit, is the middle of it on him],
## each of them once. A tank is hit wherever its hull is.
func in_blast(cells: Array, middle: Vector2i) -> Array:
	var out := []
	for t in cells:
		var u := unit_at(t)
		if u.is_empty():
			u = unit_at(_hull(t))
		if u.is_empty():
			continue
		var k := out.find_custom(func(e): return is_same(e[0], u))
		if k < 0:
			out.append([u, t == middle])
		elif t == middle:
			out[k][1] = true
	if VetLanding.on(self):
		out = out.filter(func(e): return not VetLanding.spares(self, e[0]))
	return out


## The tiles a blast on c gets to. One that goes off down in a trench stays in
## that trench, one out on the ground goes over the heads of whoever is down in
## one (Trenches.apart). above: it comes down out of the sky, and gets everywhere.
func blast_over(c: Vector2i, above := false, size := 1) -> Array:
	var all := Abilities.blast_cells(c, size).filter(func(x): return in_bounds(x))
	return all if trench == null or above else trench.reached(c, all)


## What it takes off somebody it gets to. (Down in a trench it has nowhere to
## go but along it: as bad for everybody there as for the one it lands on.)
func blast_dmg(c: Vector2i, middle: bool, centre: int, edge: int, above := false) -> int:
	return centre if middle or not above and trench != null and trench.has(c) else edge


## Can something that flies flat (a rocket) come down on this tile, fired from
## `from`? Into a trench only along it, or from its lip.
func flies_into(from: Vector2i, c: Vector2i) -> bool:
	return trench == null or not trench.has(c) or trench.joined(from, c) or _cheb(from, c) <= 1


func alive(side: String) -> Array:
	return units.filter(func(u): return u.side == side and u.hp > 0)


## Who still counts for winning: turrets don't (with nobody left to command
## them they power down), nor the men you came for (_place_pod).
func fighters(side: String) -> Array:
	return units.filter(func(u): return u.side == side and u.hp > 0 and not u.get("turret", false) and not u.get("holding", false))


func in_bounds(c: Vector2i) -> bool:
	return c.x >= 0 and c.y >= 0 and c.x < cols and c.y < rows


## Can anyone stand or walk here (ignoring who's on it)? Locked doors bar the way.
func passable(c: Vector2i) -> bool:
	return in_bounds(c) and grid[c.x][c.y] == FLOOR and not (_doors.has(c) and doors[_doors[c]].state == "locked")


func walkable(c: Vector2i) -> bool:
	return passable(c) and unit_at(c).is_empty()


## Tiles a unit can reach, with how many steps each takes (breadth-first).
## (With trenches and mud about: what the way there costs him, path_cost.)
## budget: how far (default: as far as his actions carry him, a dash at most).
func reachable(u: Dictionary, budget := -1) -> Dictionary:
	if budget < 0:
		budget = _legs_left(u)
	if trench != null:
		return _reach_mud(u, budget)
	var dist := {u.cell: 0}
	var queue := [u.cell]
	while not queue.is_empty():
		var c: Vector2i = queue.pop_front()
		for d in DIRS4:
			var n: Vector2i = c + d
			if dist.has(n) or not _way_free(u, n) or dist[c] + 1 > budget or not can_step(c, n):
				continue
			dist[n] = dist[c] + 1
			queue.append(n)
	dist.erase(u.cell)
	return dist


## How far his actions carry him: a dash at most, and the steps he has left.
func _legs_left(u: Dictionary) -> int:
	var budget := int(u.move) * clampi(int(u.ap) + int(u.get("legs", 0)), 0, 2)
	if int(u.ap) > 0 and _perk(u, "barc_throttle"):
		budget = int(u.move) * 2
	return budget + int(u.get("strides", 0))


## The same where one tile costs more than another: mud, and out of a trench.
func _reach_mud(u: Dictionary, budget: int) -> Dictionary:
	var dist := {u.cell: 0}
	var rings := []           # rings[n]: the tiles that lie n away
	for i in budget + 1:
		rings.append([])
	if budget > 0:
		rings[0].append(u.cell)
	for far in budget:
		for c: Vector2i in rings[far]:
			if int(dist[c]) < far:
				continue           # (there was a shorter way)
			for d in DIRS4:
				var n: Vector2i = c + d
				var k: int = far + trench.cost(c, n)
				if k > budget or int(dist.get(n, 999)) <= k or not _way_free(u, n) or not can_step(c, n):
					continue
				dist[n] = k
				rings[k].append(n)
	dist.erase(u.cell)
	return dist


## Movement all of a way (path_to) costs from where he stands: mud is slow, and
## so is climbing out of a trench.
func path_cost(from: Vector2i, path: Array) -> int:
	if trench == null:
		return path.size()
	var n := 0
	for c: Vector2i in path:
		n += trench.cost(from, c)
		from = c
	return n


## Can he walk there as far as anyone knows? A droid you can't see doesn't
## show up as a hole in the tiles he can reach (he goes round it when he sees it).
func _way_free(u: Dictionary, c: Vector2i) -> bool:
	if not passable(c) or u.has("leash") and not mission.lets(u, c):
		return false
	var o := unit_at(c)
	if o.is_empty():
		return true
	return sight != null and animate and player_turn and u.side == Game.REPUBLIC and o.side == Game.CIS and not in_sight(o) and o.get("last_cell", Vector2i(-9, -9)) != c


## Can a man walk straight from one tile to the next? Up and down a platform
## only by its ramps, and onto a ramp only at its foot.
func can_step(a: Vector2i, c: Vector2i) -> bool:
	if decks.is_empty():
		return true
	var ta := decks.has(a)
	var tc := decks.has(c)
	if ta and tc:
		return true
	if ta:
		return ramps.has(c) and c + ramps[c] == a
	if tc:
		return ramps.has(a) and a + ramps[a] == c
	if ramps.has(a) and ramps.has(c):
		return ramps[a] == ramps[c]
	if ramps.has(a):
		return a - ramps[a] == c
	if ramps.has(c):
		return c - ramps[c] == a
	return true


## Actions a move of `steps` costs: 1 inside his move, 2 for a dash. Steps he
## has left from a move he stopped short (strides) are free.
func move_cost(u: Dictionary, steps: int) -> int:
	var more := steps - int(u.get("strides", 0))
	if more <= 0:
		return 0
	return 1 if more <= int(u.move) or _perk(u, "barc_throttle") else 2


## How far he can go of all he can reach (moves) and still have an action or
## some steps left: blue on the ground. Any further is the end of his turn,
## and yellow (also when he has only half a turn left).
func steps_to_spare(u: Dictionary, moves: Dictionary) -> int:
	var most := 0
	for n in range(1, int(moves.values().max() if not moves.is_empty() else 0) + 1):
		var cost := move_cost(u, n)
		if int(u.ap) + int(u.get("legs", 0)) <= cost and (cost > 0 or int(u.get("strides", 0)) <= n):
			break
		most = n
	return most


## Pays for a move: steps he has left first, then a move he was given (legs),
## then his actions. Returns what it took: {steps, cost, legs, ap, strides}.
func _pay_move(u: Dictionary, steps: int, dash: bool) -> Dictionary:
	var cost := move_cost(u, steps)
	var legs := mini(int(u.get("legs", 0)), cost)
	if dash and cost == 1 and int(u.ap) > 0:
		legs = 0        # (Full Throttle: that is an action. The free move stays a short one)
	var bill := {"steps": steps, "cost": cost, "legs": legs, "ap": mini(int(u.ap), cost - legs), "strides": int(u.get("strides", 0))}
	u.legs = int(u.get("legs", 0)) - legs
	u.ap = maxi(0, int(u.ap) - (cost - legs))
	u.strides = maxi(0, int(bill.strides) - steps) if cost == 0 else 0
	return bill


## He stopped after `walked` steps of the move he paid for: an action he
## didn't get to use comes back, and the steps he had left are still his.
func _cut_short(u: Dictionary, bill: Dictionary, walked: int) -> void:
	u.strides = int(bill.strides)
	var cost := move_cost(u, walked)
	var back := int(bill.cost) - cost
	var ap := mini(back, int(bill.ap))
	u.ap = int(u.ap) + ap
	u.legs = int(u.get("legs", 0)) + mini(back - ap, int(bill.legs))
	var paid := int(bill.strides) + cost * int(u.move) * (2 if _perk(u, "barc_throttle") else 1)
	u.strides = clampi(paid - walked, 0, int(bill.steps) - walked)


## Can he still do anything this turn, if only walk?
func can_act(u: Dictionary) -> bool:
	return not u.is_empty() and int(u.get("hp", 0)) > 0 and not u.get("holding", false) and not keeps_still(u) and (int(u.get("ap", 0)) > 0 or int(u.get("legs", 0)) > 0 or _strides_on(u))


## Is he one who keeps still this turn (Mission.quiet)?
func keeps_still(u: Dictionary) -> bool:
	return mission != null and mission.quiet(u)


## Has he steps left that get him anywhere? (One step is none, with mud all round
## him or down in a trench.)
func _strides_on(u: Dictionary) -> bool:
	var n := int(u.get("strides", 0))
	return n > 0 and (trench == null or DIRS4.any(func(d): return trench.cost(u.cell, u.cell + d) <= n and _way_free(u, u.cell + d) and can_step(u.cell, u.cell + d)))


func line_of_sight(a: Vector2i, b: Vector2i) -> bool:
	if not _los_on:
		return _clear_line(a, b)
	var key := Vector4i(a.x, a.y, b.x, b.y)
	if not _los.has(key):
		_los[key] = _clear_line(a, b)
	return _los[key]


# While a unit weighs up where to go nothing on the map changes, and it asks
# about the same lines hundreds of times: they are remembered for that long.
var _los := {}
var _los_on := false


func _clear_line(a: Vector2i, b: Vector2i) -> bool:
	var steps: int = max(abs(b.x - a.x), abs(b.y - a.y)) * 3
	for i in range(1, steps):
		var p := Vector2(a).lerp(Vector2(b), float(i) / steps)
		var c := Vector2i(roundi(p.x), roundi(p.y))
		if c != a and c != b and (grid[c.x][c.y] == WALL or (_doors.has(c) and not door_open(_doors[c]))):
			return false
		# A hill between two men hides them from each other, unless one of
		# them is up high enough to look over it.
		if lift.has(c) and float(lift[c]) - lerpf(lift.get(a, 0.0), lift.get(b, 0.0), float(i) / steps) > HILL_HIDES:
			return false
	return true


## XCOM's step out: the tiles beside him he may lean out to when something tall
## stands between him and `toward`.
func peeks(c: Vector2i, toward: Vector2i) -> Array:
	var out := []
	var way := Vector2(toward - c).normalized()
	for d in DIRS4:
		if cover_at(c + d) < COVER_FULL or Vector2(d).dot(way) <= 0.3:
			continue
		for o in [Vector2i(d.y, d.x), Vector2i(-d.y, -d.x)]:
			if can_stand(c + o) and can_step(c, c + o) and not out.has(c + o) and (trench == null or trench.has(c) == trench.has(c + o)):
				out.append(c + o)
	return out


## Could a man step onto this tile for a moment (nobody else on it)?
func can_stand(c: Vector2i, who := {}) -> bool:
	if not passable(c) or cover_at(c) > 0:
		return false
	var on := unit_at(c)
	return on.is_empty() or (not who.is_empty() and is_same(on, who))


## Can two men on these tiles shoot at each other, and from where: straight,
## or with one or both stepping out from behind something tall. It is the same
## both ways: whoever you can hit can hit you. {ok, from, to}
func sight_line(a: Vector2i, b: Vector2i) -> Dictionary:
	if line_of_sight(a, b):
		return {"ok": true, "from": a, "to": b}
	var pa := peeks(a, b)
	var pb := peeks(b, a)
	for tries in [[pa, [b]], [[a], pb], [pa, pb]]:
		var best := INF
		var out := {}
		for x in tries[0]:
			for y in tries[1]:
				var d := Vector2(x).distance_to(Vector2(y))
				if d < best and line_of_sight(x, y):
					best = d
					out = {"ok": true, "from": x, "to": y}
		if not out.is_empty():
			return out
	return {"ok": false, "from": a, "to": b}


## What a tile gives as cover: 0, 20 (half: crates, rocks, consoles) or 40
## (full: walls, tall rocks, shut doors).
func cover_at(n: Vector2i) -> int:
	if not in_bounds(n):
		return 0
	if _doors.has(n) and not door_open(_doors[n]):
		return COVER_FULL
	match int(grid[n.x][n.y]):
		CRATE:
			return COVER_HALF
		WALL:
			return COVER_FULL
	return 0


## Cover the target gets against a shot from 'from': 0, 20 or 40. Cover only
## counts on the side the shot comes from; step round it and he's flanked.
## (Down in a trench 30, from everybody who isn't in that stretch of it with him.)
func cover(target: Vector2i, from: Vector2i) -> int:
	var best := 0
	if from == target:
		return 0
	var dir := Vector2(from - target).normalized()
	for d in DIRS4:
		var k := cover_at(target + d)
		if k > 0 and Vector2(d).dot(dir) > 0.3:
			best = maxi(best, k)
	return best if trench == null else maxi(best, trench.cover(target, from))


## How aim changes with distance, by weapon (index = tiles, rounded; past the
## end the last value holds). XCOM-style: a rifle is deadly up close, a
## sniper rifle wants room, a sidearm is for close work.
const RANGE_MOD := {
	"rifle": [30, 30, 25, 20, 16, 12, 9, 6, 3, 0, -3, -6, -9, -12],
	"sniper": [-10, -10, -5, 0, 3, 6, 9, 12, 12, 12, 12, 10, 8, 6, 4],
	"pistol": [30, 30, 22, 15, 8, 0, -8, -16, -24],
	# The long rifle wants a few tiles, two pistols none, and the Z-6 is a wall of
	# fire that thins out.
	"dc15a": [0, 0, 6, 12, 14, 14, 13, 12, 10, 8, 6, 3, 0, -3],
	"twin": [38, 38, 34, 27, 20, 12, 5, -3, -11, -20],
	"z6": [22, 22, 24, 22, 18, 13, 8, 2, -4, -10],
}
const CRIT_BASE := {"rifle": 0, "sniper": 10, "pistol": 0, "twin": 15}
const COVER_HALF := 20
const COVER_FULL := 40
const FLANK_CRIT := 40
const CRIT_DMG := 2
const REACTION_AIM := -15
const HIGH_AIM := 15          # shooting down from a hill
const HIGH_BY := 0.55         # how much higher that takes (1 = a hill's whole height)
const HILL_HIDES := 0.6       # how far a hill has to stand over the line between two men to hide them
const BIG_AIM := 20           # a machine as big as a hut
const MARK_AIM := 15
const DIRS4 := [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]
const BASE_AIM_CLONE := 70
const BASE_AIM_DROID := 45
const TURRET_HP := 7
const TURRET_AIM := 55


static func range_mod(weapon: String, dist: float) -> int:
	var t: Array = RANGE_MOD.get(weapon, RANGE_MOD.rifle)
	return int(t[clampi(roundi(dist), 0, t.size() - 1)])


func hit_chance(u: Dictionary, target: Dictionary) -> int:
	return int(shot_info(u, target).hit)


## The whole shot, XCOM-style: the hit and crit chances and every part that
## went into them (shown in the shot panel). from: where the shooter stands
## (his own tile by default); reaction: an overwatch shot.
## {ok, hit, crit, aim: [[label, n]], crits: [[label, n]], cover, flanked, dist}
func shot_info(u: Dictionary, target: Dictionary, from := Vector2i(-99, -99), reaction := false, wpn := "") -> Dictionary:
	var at: Vector2i = u.cell if from.x == -99 else from
	var dist := Vector2(at).distance_to(Vector2(target.cell))
	var out := {"ok": false, "hit": 0, "crit": 0, "aim": [], "crits": [], "cover": 0, "flanked": false, "dist": dist, "why": ""}
	# wpn: one of his buttons that shoots. "fan" is his pistols; the ones
	# with no range of their own are his own weapon, handled another way.
	var weapon := String(u.get("weapon", "rifle"))
	var reach := float(u.range)
	if wpn != "" and float(Abilities.info(wpn).get("range", 0.0)) > 0.0 and wpn != "slice":
		weapon = "pistol" if wpn == "fan" else wpn
		reach = float(Abilities.info(wpn).range)
	elif u.side == Game.REPUBLIC and int(target.get("marked", 0)) > 0 and not _ally_perk(Game.REPUBLIC, "spot_range").is_empty():
		reach += BattlePerks.FURTHER      # (Range Finder)
	if dist > reach:
		out.why = "Out of range"
		return out
	if not sight_line(at, target.cell).ok:
		out.why = "No line of sight"
		return out
	if mission != null and mission.shielded(at, target.cell):
		out.why = "Shield in the way"
		return out
	if air.hides(u, at, target):
		out.why = "Hidden by darkness or weather"
		return out
	var aim: Array = out.aim
	var crits: Array = out.crits
	aim.append(["Aim", int(u.aim)])
	var rm := range_mod(weapon, dist)
	if rm != 0:
		# Named by how far, not by the sign (a sniper gains at long range).
		aim.append(["Point blank" if dist <= 1.5 else ("Close range" if dist <= 4.5 else ("Mid range" if dist <= 8.5 else "Long range")), rm])
	if not lift.is_empty() and float(lift.get(at, 0.0)) - float(lift.get(target.cell, 0.0)) >= HIGH_BY:
		aim.append(["High ground", HIGH_AIM])
	# Cover. Right next to him it only counts half: you can reach over it.
	var cov := cover(target.cell, at)
	if target.get("thing", false):
		cov = 0
		aim.append(["Big target", BIG_AIM])
	cov = perks.cover_of(target, cov)
	var shield: bool = target.get("shield", false)
	if shield:
		cov = COVER_FULL
	var adjacent := maxi(absi(at.x - target.cell.x), absi(at.y - target.cell.y)) <= 1
	if target.has("bubble_max"):
		cov = 0      # (a droideka is too big to hide)
	if cov > 0:
		var pen := cov / 2 if adjacent and not shield else cov
		var nm := "Riot shield" if shield else ("Full cover" if cov >= COVER_FULL else "Half cover")
		if trench != null and not shield and trench.cover(target.cell, at) >= cov:
			nm = "Trench" if trench.has(target.cell) else "Shell hole"
		aim.append([nm + (" (point blank: half)" if pen < cov else ""), -pen])
	if target.get("holding", false):
		aim.append(["Dug in", -DUG_IN])
	elif target.get("low", false):
		aim.append(["Staying down", -RidgeFight.DUG])
	elif target.get("hunker", false) and cov > 0:
		aim.append(["Hunkered down", -DroidWits.HUNKER])
	out.cover = cov
	out.flanked = cov == 0
	if int(target.get("marked", 0)) > 0:
		aim.append(["Marked", MARK_AIM])
	if int(target.get("stunned", 0)) > 0:
		aim.append(["Stunned", 20])
	if (sight != null or ColdFight.on(self)) and target.get("idle", false):
		aim.append(["Target unaware", FieldSight.OFF_GUARD])
	aim.append_array(air.aim(u, at, target, dist))
	perks.aim(u, target, dist, aim, at, reaction, cov, wpn)
	if u.side == Game.CIS and not u.get("turret", false) and units.any(func(a): return a.get("kind", "") == "tactical" and a.hp > 0 and a.side == u.side \
			and not is_same(a, u) and int(a.get("stunned", 0)) == 0 and Vector2(a.cell).distance_to(Vector2(at)) <= DroidKinds.ORDERS_REACH):
		aim.append(["Tactical droid bonus", DroidKinds.ORDERS])
	if reaction:
		var slow := perks.reaction_aim(u)
		if slow != 0:
			aim.append(["Reaction shot", slow])
		if target.get("kind", "") == "commando":
			aim.append(["Fast target", DroidKinds.SLIP])
	var hit := 0
	for p in aim:
		hit += int(p[1])
	if perks.first_strike(u, wpn, reaction) and hit < 100:
		aim.append(["First Strike", 100 - hit])
		hit = 100
	out.hit = clampi(hit, 5, 100)
	out.ok = true
	if not reaction or _perk(u, "arf_ambush"):
		var cb := int(CRIT_BASE.get(weapon, 0))
		if cb > 0:
			crits.append(["Weapon", cb])
		if out.flanked and not target.get("thing", false):
			crits.append(["Flanked" if _has_cover_near(target.cell) else "In the open", FLANK_CRIT])
		if int(target.get("marked", 0)) > 0:
			crits.append(["Marked", MARK_AIM])
		perks.crits(u, target, dist, crits, at)
		if wpn == "headshot":
			crits.append(["Headshot", 100])
		var c := 0
		for p in crits:
			c += int(p[1])
		out.crit = clampi(c, 0, 100) if not perks.no_crit(target) and not (target.get("hunker", false) and cov > 0) else 0
	return out


## Is there any cover next to this tile at all? (Flanked vs in the open.)
func _has_cover_near(c: Vector2i) -> bool:
	if trench != null and (trench.has(c) or trench.dents.has(c)):
		return true
	for d in DIRS4:
		if cover_at(c + d) > 0:
			return true
	return false


## Shortest path to a cell, for walking animations (and the path preview).
func path_to(u: Dictionary, goal: Vector2i, budget := -1) -> Array:
	var dist := reachable(u, budget)
	if not dist.has(goal):
		return []
	var path := [goal]
	var c := goal
	if trench != null:
		while absi(c.x - u.cell.x) + absi(c.y - u.cell.y) > 1 or int(dist[c]) != trench.cost(u.cell, c) or not can_step(u.cell, c):
			for d in DIRS4:
				var n: Vector2i = c + d
				if int(dist.get(n, -9)) == int(dist[c]) - trench.cost(n, c) and can_step(n, c):
					c = n
					break
			path.push_front(c)
		return path
	while dist.get(c, 0) > 1:
		for d in DIRS4:
			var n: Vector2i = c + d
			if dist.get(n, -1) == dist[c] - 1 and can_step(n, c):
				c = n
				break
		path.push_front(c)
	return path


## Each action returns how long its animation takes (0 when not animating).
## Walking into someone's overwatch cone draws a reaction shot at the first
## tile inside it (one shot per overwatch); a mover who goes down stops there.
func move_unit(u: Dictionary, c: Vector2i) -> float:
	var path := path_to(u, c)
	if path.is_empty():
		return 0.0
	var price := path_cost(u.cell, path)
	var dash := price > int(u.move)
	var bill := _pay_move(u, price, dash)
	u.ow = {}
	# (A door shuts in his face, on Umbara: ColdPrison.)
	var halt: int = mission.stops_at(u, path) if ColdFight.on(self) else -1
	if halt >= 0:
		path = path.slice(0, halt)
		price = path_cost(u.cell, path)
		dash = price > int(u.move)
		_cut_short(u, bill, price)
		if path.is_empty():
			return mission.arrived(u, 0.0)
	# Yours, on your orders: he calls out where he first sees a droid nobody had
	# seen, and still goes on to where he was sent.
	var contact := sight.first_contact(u, path) if sight != null and animate and player_turn and u.side == Game.REPUBLIC else {}
	if not contact.is_empty():
		path = _round_them(u, path, bill)
	u.erase("shield")
	# A droideka curls up and rolls: no shield on the way, no shot after it.
	var rolls: bool = u.has("bubble_max") and path.size() > 1
	if rolls:
		u.ap = 0
		u.rolling = true
	var t := 0.0
	var from_i := 0
	_film_ends = 0.0
	var watchers := watchers_of(u) if not VetLanding.spares(self, u) else []
	for i in path.size():
		if watchers.is_empty() and perks.mines.is_empty():
			break
		var cell: Vector2i = path[i]
		var shooters := watchers.filter(func(w): return in_cone(w, cell) and not _waits(w, u, path, i, from_i, dash))
		var mine := perks.mine_near(u, cell)
		if shooters.is_empty() and mine.is_empty():
			continue
		# He gets this far...
		u.cell = cell
		u.steps = int(u.get("steps", 0)) + i + 1 - from_i
		var set_off := t
		if animate:
			t += _show_walk(u, path.slice(from_i, i + 1), t, dash, true)
			_calls_contact(u, contact, from_i, i, set_off, t)
		from_i = i + 1
		# Is everybody ready for him by then? He runs through it, and on if they miss.
		var ready := _ready_for(u, shooters) if animate and mine.is_empty() else INF
		var through := i < path.size() - 1 and (t - set_off) >= ready * HURRY
		if through:
			t -= view.fighter(u).runs_through(ready)
		_runs_on = path[i + 1] - cell if i < path.size() - 1 else Vector2i.ZERO
		for w in shooters:
			watchers.erase(w)
			if u.hp > 0:
				t += _reaction(w, u, t, t - set_off, through)
		if u.hp > 0 and not mine.is_empty():
			t += perks.mine_blows(mine, u, t)
		if u.hp <= 0:
			return t
		if u.get("halt", false):
			# (Nobody Gets Past, a snare mine: he goes no further.)
			u.erase("halt")
			u.erase("rolling")
			u.halted = round_no
			return t
	u.steps = int(u.get("steps", 0)) + path.size() - from_i
	u.cell = path[-1]
	if sight != null and u.side == Game.CIS:
		sight.track(u, path)
	if animate and from_i < path.size():
		var off := t
		t += _show_walk(u, path.slice(from_i), t, dash)
		_calls_contact(u, contact, from_i, path.size() - 1, off, t)
	t = maxf(t, _film_ends)
	u.erase("rolling")
	if not contact.is_empty() and u.hp > 0:
		sight.note()
		var there: Array = contact.who.filter(func(f): return sight.in_sight(f))
		if not there.is_empty():
			t += view.takes_in(u, there, t)
	if halt >= 0 and u.hp > 0:
		t += mission.arrived(u, t)
	if not deck.is_empty() and not animate:
		# Auto-resolve: your men use what they walk onto (consoles, the helm).
		t += _stepped_on(u)
	return t


## The way he really goes on a way he was sent: a droid nobody knew of may stand
## in it, or on the very tile. From where he sees it he goes round it, as far as
## what he paid for carries him, and to the nearest tile if that one is taken.
func _round_them(u: Dictionary, path: Array, bill: Dictionary) -> Array:
	var goal: Vector2i = path[-1]
	var most := path_cost(u.cell, path)
	if int(bill.cost) > 0:
		most = maxi(most, int(bill.strides) + int(bill.cost) * int(u.move) * (2 if _perk(u, "barc_throttle") else 1))
	var out := path.duplicate()
	var i := 0
	while i < out.size():
		sight.passes(u, out[i])
		if out.slice(i + 1).any(func(c): return not _way_free(u, c)):
			out = out.slice(0, i + 1) + _on_from(u, out[i], goal, most - path_cost(u.cell, out.slice(0, i + 1)))
		i += 1
	return out


## From this tile to that one in so many steps, or as near to it as he gets.
func _on_from(u: Dictionary, from: Vector2i, goal: Vector2i, steps: int) -> Array:
	var was: Vector2i = u.cell
	u.cell = from
	var way := reachable(u, steps)
	var to := goal
	if not way.has(goal):
		to = from
		for c: Vector2i in way:
			var nearer := Vector2(c - goal).length() - Vector2(to - goal).length()
			if nearer < -0.01 or nearer < 0.01 and to != from and int(way[c]) < int(way[to]):
				to = c
	var out := path_to(u, to, steps) if to != from else []
	u.cell = was
	return out


## The part of a walk there is to see. A droid only shows on the tiles your
## men have in sight; the rest of its way takes no time at all.
func _show_walk(u: Dictionary, part: Array, t: float, dash: bool, going_on := false) -> float:
	if sight == null or u.side == Game.REPUBLIC:
		return view.move_unit(u, part, t, dash, going_on)
	return view.walk_in_dark(u, part, part.map(func(c): return sight.tile_seen(u, c)), t, dash, going_on)


## "Contact!" One of yours sees something nobody had seen before, on the tile he
## gets to between `off` and `on` (seconds), on his way from the `from`th of them
## to the `to`th.
func _calls_contact(u: Dictionary, contact: Dictionary, from: int, to: int, off: float, on: float) -> void:
	if contact.is_empty() or int(contact.i) < from or int(contact.i) > to:
		return
	var what := {}
	for f in contact.who:
		what[String(f.get("kind", "turret" if f.get("turret", false) else ""))] = f
	var word := "Contact!"
	for k in ["rocket", "droideka", "sharp", "commando", "tactical", "turret"]:
		if what.has(k):
			word = {"droideka": "Droideka!", "rocket": "Rocket droid!", "sharp": "Sniper!", "commando": "Commando droid!", "tactical": "Tactical droid!", "turret": "Gun turret!"}[k]
			break
	var line := "[color=#ff8a6a]Contact![/color] %s spotted %s." % [u.t.name, contact.who[0].t.name if contact.who.size() == 1 else "%d of them" % contact.who.size()]
	var t := lerpf(off, on, (int(contact.i) - from + 0.5) / (to - from + 1))
	view.after(t, func(): _log_msg(line))
	view.contact(u, word, t)


# ================================================================ overwatch (cones)

## Everyone on the other side who is on overwatch.
func watchers_of(u: Dictionary) -> Array:
	return units.filter(func(w): return w.hp > 0 and w.side != u.side and not (w.ow as Dictionary).is_empty() \
		and (not w.ow.has("only") or is_same(w.ow.only, u)) and not wits.holds(w))      # (suppressing fire waits for one droid)


## Is this tile inside w's overwatch cone (in reach, in the arc, in sight)?
func in_cone(w: Dictionary, cell: Vector2i) -> bool:
	var ow: Dictionary = w.ow
	if ow.is_empty() or cell == w.cell:
		return false
	var v := Vector2(cell - w.cell)
	if v.length() > float(ow.range):
		return false
	if absf(angle_difference(float(ow.dir), v.angle())) > float(ow.half) + 0.02:
		return false
	if mission != null and mission.shielded(w.cell, cell):
		return false
	return covers(w.cell, cell)


## By the rules he could fire at him on this tile, but he does it further along
## his way: something sticks out into the way of the bolt here (a rock is not as
## square as its tile), or he isn't out of his cover yet. False if there is no
## better tile. (from_i: where on the path this stretch of it began.)
func _waits(w: Dictionary, u: Dictionary, path: Array, i: int, from_i: int, dash: bool) -> bool:
	if not animate or view == null or i >= path.size() - 1:
		return false
	var f := view.fighter(u)
	var was: Vector2i = u.cell
	var best := -1
	for k in range(i, path.size()):
		if k > i and not in_cone(w, path[k]):
			continue
		u.cell = path[k]
		if not view.catches(w, u).clear:
			continue
		if best < 0:
			best = k
		if f == null or k == path.size() - 1:
			break
		if f.takes(path.slice(from_i, k + 1), dash) >= _ready_for(u, [w]) * HURRY:
			best = k
			break
	u.cell = was
	view.catches({}, {})
	return best > i


## A man on the run is hit without a stop if he takes at least this much of the
## time the other needs for it (he runs that much slower then).
const HURRY := 0.72


## Can a man who waits at `a` shoot at somebody who passes `c`? From where he
## is, or with a step out from behind something tall, as in his own turn. Whoever
## passes doesn't lean out for him, so this is less than sight_line().
func covers(a: Vector2i, c: Vector2i) -> bool:
	if line_of_sight(a, c):
		return true
	for o in peeks(a, c):
		if line_of_sight(o, c):
			return true
	return false


## The cone he would watch, pointing at angle `dir` (radians, grid space).
func cone_for(u: Dictionary, dir: float) -> Dictionary:
	var c: Array = Abilities.cone(u)
	return {"dir": dir, "half": deg_to_rad(float(c[0])), "range": float(u.range) * float(c[1])}


## Can he go on overwatch? (Lightsabers can't.)
func can_overwatch(u: Dictionary) -> bool:
	return u.hp > 0 and int(u.ap) > 0 and not u.get("unarmed", false) and not wits.caught(u)


## Sets his cone and ends his turn. delay: once he has got to where he is going.
func overwatch(u: Dictionary, dir: float, delay := 0.0) -> float:
	if wits.caught(u):
		u.ap = 0
		return 0.0
	u.ow = cone_for(u, dir)
	u.ap = 0
	u.strides = 0
	if u.side == Game.REPUBLIC:
		_log_msg("%s: overwatch." % u.t.name)
	var shows: bool = u.side == Game.CIS and in_sight(u) and not u.get("turret", false)
	var word := "[color=#ff8a6a]%s: overwatch.[/color]" % u.t.name
	if animate and view:
		view.set_overwatch(u, true, dir, delay)
		if shows:
			view.call_out(u, "Overwatch", delay + 0.2)
		if delay > 0.0:
			# (The word and the cone when it has got there, not as it sets off.)
			view.after(delay + 0.05, func():
				if shows:
					_log_msg(word)
				_refresh_ui())
		elif shows:
			_log_msg(word)
	elif shows:
		_log_msg(word)
	return 0.35 if animate else 0.0


## The angle to the nearest foe he can see (or straight across the field).
func ow_default(u: Dictionary) -> float:
	var best := INF
	var dir := 0.0 if u.side == Game.REPUBLIC else PI
	for f in alive(Game.CIS if u.side == Game.REPUBLIC else Game.REPUBLIC):
		if not in_sight(f) or u.side == Game.REPUBLIC and f.get("thing", false):
			continue
		var d := Vector2(u.cell).distance_to(Vector2(f.cell))
		if d < best:
			best = d
			dir = Vector2(f.cell - u.cell).angle()
	return dir


## A droid that is hit loses its overwatch, whatever its armour or its shield
## took off the hit. Your men keep theirs. Returns whether it had any.
func off_watch(u: Dictionary) -> bool:
	if u.side != Game.CIS or (u.get("ow", {}) as Dictionary).is_empty():
		return false
	u.ow = {}
	u.erase("watched")
	if animate and view:
		view.watch_ends(u)
	return true


## An overwatch shot at a mover: the watcher shouts, fires, and his cone is spent.
## since: how long the other has been on his way by then. The watcher sees him
## coming: he gets up or steps out while the other still runs, and fires as he
## gets there. through: the other doesn't slow down for it (Fighter.runs_through).
## Returns how long it takes, from `delay`.
func _reaction(w: Dictionary, u: Dictionary, delay: float, since := 0.0, through := false, did := "moved") -> float:
	# (Kill Zone and Checkpoint have more than one shot in them.)
	if int(w.ow.get("shots", 1)) > 1:
		w.ow.shots = int(w.ow.shots) - 1
	else:
		w.ow = {}
	w.erase("watched")
	_log_msg("[color=#ffd166]Overwatch:[/color] %s fires at %s (%s %s)" % [w.t.name, u.t.name, "it" if u.t.get("droid", false) else "he", did])
	if not animate or view == null:
		return shoot(w, u, true)
	var caught := view.catches(w, u, through)
	var plan := view._shot_plan(w, u)
	var film := _films(w, u, caught)
	var first := 0.2                                       # (the word, or the camera, and then he moves)
	if film:
		first = AimCam.SENTRY_FIRST if not through else clampf(since - plan.land, 0.2, AimCam.SENTRY_FIRST)
	var at := delay - clampf(since - first, -first, plan.land if through else plan.lead)
	view.after(at - first, func(): Sfx.play("overwatch_go"))
	view.call_out(w, "Overwatch", at - first)
	if (w.ow as Dictionary).is_empty():
		view.set_overwatch(w, false, 0.0, at + 1.4)
	_bark(w, "spot", 1.0, at - first)
	var had := int(u.hp) + int(u.get("bubble", 0))
	var t := at - delay + shoot(w, u, true, at)
	view.catches({}, {})
	var wide: bool = u.hp > 0 and int(u.hp) + int(u.get("bubble", 0)) == had
	if film:
		var killed: bool = u.hp <= 0
		view.after(at - first, func(): view.aim.sentry(w, u, caught, first + plan.lead, first + plan.land, killed))
		_film_ends = at + plan.land + AimCam.sentry_seen(killed) + AimCam.OUT_TIME
		if not wide:
			t = maxf(t, _film_ends - delay)
	if wide:                                                 # (he runs on)
		t = 0.0 if through else t - 0.4
	elif u.hp > 0 and not film:
		t -= 0.25
	return t


## A droid is about to fire. Snipers and ARFs who watch the ground it stands on
## are quicker (Classes "watch"). Returns how long that takes.
func _draws_fire(u: Dictionary, delay: float) -> float:
	var t := 0.0
	_runs_on = Vector2i.ZERO
	for w in watchers_of(u):
		if u.hp > 0 and Classes.info(Classes.of(w.t)).get("watch", false) and in_cone(w, u.cell):
			t += _reaction(w, u, delay + t, 0.0, false, "fired")
	return t


## How long until the last of them can hit him on the tile where he is by the
## rules (INF if that is not to be seen, or he doesn't go on legs).
func _ready_for(u: Dictionary, shooters: Array) -> float:
	if u.has("bubble_max") or view.fighter(u) == null or sight != null and u.side == Game.CIS and not sight.tile_seen(u, u.cell):
		return INF
	var out := 0.0
	for w in shooters:
		view.catches(w, u)
		out = maxf(out, view._shot_plan(w, u).land + 0.2)
	view.catches({}, {})
	return out


## Does this one play as a little cutscene (AimCam.sentry)? Now and then, at
## random: only one of your men's, and never two on one turn of the droids.
var film_odds := 0.4
var _filmed := -1             # the round of the last one
var _runs_on := Vector2i.ZERO # which way whoever is on the move goes on from there
var _film_ends := 0.0         # when the one on this move is over, on its clock

func _films(w: Dictionary, u: Dictionary, caught: Dictionary) -> bool:
	if w.side != Game.REPUBLIC or player_turn or _filmed == round_no or not view.aim.kill_shots or not caught.get("clear", false) or view.fighter(w) == null:
		return false
	if sight != null and not sight.tile_seen(u, u.cell):
		return false
	caught.on = Vector3(_runs_on.x, 0.0, _runs_on.y)
	if randf() >= film_odds or not view.aim.sentry_room(w, u, caught):
		return false
	_filmed = round_no
	return true


## A shot, and what comes with it: an ARC's other pistol at a second droid, a
## clone who fires along, a man who fires back (BattlePerks).
## reaction: an overwatch shot (costs the shooter nothing, no crits).
## wpn: the button it comes from ("pistol", "double"...), already paid for.
## delay: how long to wait before the animation; returns how long it takes after that.
func shoot(u: Dictionary, target: Dictionary, reaction := false, delay := 0.0, wpn := "") -> float:
	var first := _draws_fire(u, delay) if u.side == Game.CIS and not reaction else 0.0
	return first + (_fires(u, target, reaction, delay + first, wpn) if u.hp > 0 else 0.0)


func _fires(u: Dictionary, target: Dictionary, reaction: bool, delay: float, wpn: String) -> float:
	var other := perks.second_target(u, target, reaction, wpn)
	var both: bool = not other.is_empty() and animate and view != null and view.at_once(u, target, other)
	var t := _one_shot(u, target, reaction, delay, wpn)
	if not other.is_empty():
		if both:
			t = maxf(t, 0.06 + _one_shot(u, other, false, delay + 0.06, "second"))
			view._units[u.t.uid].erase("pair")
		else:
			t += _one_shot(u, other, false, delay + t, "second")
	return t + perks.answered(u, target, reaction, delay + t)


func _one_shot(u: Dictionary, target: Dictionary, reaction: bool, delay: float, wpn: String) -> float:
	var info := shot_info(u, target, Vector2i(-99, -99), reaction, wpn)
	var chance: int = info.hit
	var had := int(u.ap)
	if not reaction:
		u.strides = 0
		if wpn == "":
			u.ap = 0 if perks.shot_cost(u) == 0 else maxi(0, had - perks.shot_cost(u))
		else:
			had = 2 if wpn != "pistol" else 0      # (a whole turn went into it)
		u.ow = {}
	var who: String = u.t.name
	var hit := randi() % 100 < chance and not perks.dodges(target, reaction)
	var crit := hit and randi() % 100 < int(info.crit)
	var dmg: int = (int(perks.ability(u, wpn).dmg) if wpn in ["pistol", "fan"] else int(u.dmg)) + (randi() % 2 if wpn != "fan" else 0)
	if crit:
		dmg += CRIT_DMG
	if hit:
		dmg = perks.damage(u, target, dmg, wpn, int(info.cover), reaction)
	var tag := "%d%%" % chance + (", CRIT" if crit else "")
	_shot_heard(u, target)
	var soaked := 0
	if sight != null and u.side == Game.CIS:
		sight.give_away(u)
	if hit:
		if sight != null:
			sight.give_away(target)
		soaked = DroidKinds.soak(target, dmg, maxi(absi(u.cell.x - target.cell.x), absi(u.cell.y - target.cell.y)) <= 1)
		dmg = perks.hurt(target, dmg - soaked)
		if target.hp <= 0 and is_same(target, leader):
			u.kills = int(u.get("kills", 0)) + 1
			_leader_caught("%s downed %s (%s)" % [who, target.t.name, tag])
		elif target.hp <= 0:
			u.kills = int(u.get("kills", 0)) + 1
			_log_msg("%s destroyed %s (%s)" % [who, target.t.name, tag])
		elif soaked > 0:
			_log_msg("[color=#8fd0ff]%s: shield hit%s[/color] (%s)" % [target.t.name, ", shield down" if int(target.bubble) <= 0 else "", tag])
		else:
			_log_msg("%s hit %s: %d damage (%s)" % [who, target.t.name, dmg, tag])
		if target.lost_watch and target.hp > 0:
			_log_msg("%s: overwatch lost" % target.t.name)
	else:
		_log_msg("%s missed %s (%d%%)" % [who, target.t.name, chance])
	perks.shot_fired(u, target, hit, reaction, wpn, had)
	if hit and int(target.get("warded", 0)) > 0 and animate:
		perks.fx.word(target, "Shield -%d" % int(target.warded), delay + 0.9)
	if not animate:
		return 0.0
	# The droids' shots are shown to you, not fired off somewhere out of sight.
	if u.side == Game.CIS and in_sight(u):
		view.show_pair(u, target, delay)
	# Fired from the aim view: the camera stays on it, and a kill gets its shot.
	var more := 0.0
	if not reaction and u.side == Game.REPUBLIC:
		more = view.aim.fired(u, target, target.hp <= 0, view.shot_lands(u, target, delay))
	if target.hp <= 0:
		_droid_panic(target, more + delay + 1.5)
		if _speaks(u, target):
			droid_down.emit(u, target, view.shot_lands(u, target, delay), "turret" if target.get("turret", false) \
				else ("melee" if view.close.boots(u, target) else ("watch" if reaction else ("crit" if crit else "shot"))))
	return more + view.shoot(u, target, hit, dmg, target.hp <= 0, crit, delay, false, soaked)


## Is this a kill one of your clones, or the tank's crew, could say something about?
func _speaks(by: Dictionary, fell: Dictionary) -> bool:
	return animate and view != null and not VetLanding.spares(self, by) and (_bleeds(by) or by.side == Game.REPUBLIC and by.get("tank", false)) and fell.side != Game.REPUBLIC and (not fell.get("thing", false) or by.get("tank", false) and fell.get("tank", false))


## Killed by something that isn't a shot (PerkRules._hit): it is told once
## _do() knows how long the whole thing takes to watch.
func note_kill(by: Dictionary, fell: Dictionary, how: String) -> void:
	if not _speaks(by, fell):
		return
	if _felled.is_empty():
		_tell_felled.call_deferred(2.0)
	_felled.append([by, fell, "turret" if fell.get("turret", false) else how])


func _tell_felled(t: float) -> void:
	var all := _felled
	_felled = []
	for k in all:
		droid_down.emit(k[0], k[1], maxf(0.3, t - 0.9), k[2])


## Medkit: +3 health (Field Stim: +3 more on the first, even past full health).
## with: "medkit", or "patch" (the bacta patch Cider packs for everybody).
func heal(u: Dictionary, target: Dictionary, with := "medkit") -> float:
	var n := mini(int(perks.ability(u, with).heal), int(target.max_hp) - int(target.hp))
	target.hp += maxi(0, n)
	if int(u.get("stims", 0)) > 0:
		# Field Stim: 3 more, even past full health. Once a battle.
		u.stims = 0
		target.hp += 3
		n = maxi(0, n) + 3
		_log_msg("Stim: %s to %s. Health: +%d." % [u.t.name, "himself" if is_same(u, target) else target.t.name, n])
	else:
		_log_msg("%s healed %s." % [u.t.name, "himself" if is_same(u, target) else target.t.name])
	if not animate:
		return 0.0
	return perks.fx.spray(u, target, n) if _cheb(u.cell, target.cell) > 1 else view.heal(target, u, n)


# ================================================================ bleeding out
## A clone of yours who drops lies where he fell with u.down = {turns, stable,
## out}. The timer (BLEED_TURNS, more with some perks) runs down at the end of
## each of your turns. A clone next to him (STABILISE_REACH) can Interact to
## stabilise him: he goes home wounded. If the timer runs out he dies. Whoever
## is still bleeding when the fight ends lives, however it ends.
## A man who has been down before is dead at once, without a medic on the team
## (Downed has that rule, and who can't die at all: they are only out cold).
## u.fell stays on whoever has been down in this fight, also when he is back up.
## Auto-resolve: nobody bleeds. The tutorial and test battles book nothing.
const BLEED_TURNS := Downed.TURNS
const BLEED_PERKS := {"medic_prep": 1}   # a perk on anyone deployed gives the whole squad this many more turns
const STABILISE_REACH := 1               # tiles, diagonals count
var _guard_used := false                 # "Not on My Watch" saved someone on the field
var _bled := {"hurt": 0, "dead": 0}      # what it came to in the end (for a boarding's result)
var _down_tip := {}                      # the lesson about going down: {who, before: what stood there}, {} = not up
var _felled: Array = []                  # droids put down by something that isn't a shot: [by, who, how]


## Can this one bleed out (one of yours, flesh and blood)?
func _bleeds(u: Dictionary) -> bool:
	return u.side == Game.REPUBLIC and not u.get("turret", false) and not u.t.get("droid", false)


## Is he down and still losing blood?
func bleeding(u: Dictionary) -> bool:
	if u.hp > 0 or not u.has("down"):
		return false
	return not u.down.stable and String(u.down.out) == ""


## Is he down, bleeding or stable, and still on the field?
func lies(u: Dictionary) -> bool:
	return u.hp <= 0 and u.has("down") and String(u.down.out) == "" and not u.t.get("hero", false)


## How many turns a downed clone has: BLEED_TURNS, plus perks and a careful officer.
func bleed_turns(who := {}) -> int:
	var n: int = BLEED_TURNS + chain.more_turns(who)
	for id in BLEED_PERKS:
		if units.any(func(m): return m.side == Game.REPUBLIC and _perk(m, id)):
			n += int(BLEED_PERKS[id])
	return n


## Whoever has just gone down starts bleeding out. Runs after every step of
## the rules (from _refresh_ui), so it catches every way a clone can drop:
## a shot, a blast, a bombardment, a strafing run. last: the fight is over, and
## its last shot may have hit one more.
func _bleed_sweep(last := false) -> void:
	if _ending and not last:
		return
	for u in units:
		if u.hp <= 0 and not u.has("down") and _bleeds(u):
			_goes_down(u)
			u.fell = true


func _goes_down(u: Dictionary) -> void:
	var who := String(u.t.name)
	u.down = {"turns": 0, "stable": true, "out": ""}
	if u.t.get("hero", false):
		_log_msg("[color=#ff6060]%s is down[/color]" % who)
		return
	if (not Downed.can_die(u.t) or u.get("holding", false) or VetLanding.on(self)) and not tutorial:
		_log_msg("[color=#ff6060]%s is unconscious.[/color] Survives." % who)
		return
	if not tutorial and Downed.kills(u.t, Downed.medic(self), u.get("fell", false)):
		u.down.out = "dead"
		u.down.how = "again"
		_log_msg("[color=#ff6060]KIA: %s.[/color] Down before, no medic on the team." % who)
		if animate and view:
			view.update_down(u)
		return
	if not animate:
		return      # (auto-resolve: somebody gets to him)
	var medic := {} if _guard_used else _ally_perk(Game.REPUBLIC, "medic_guardian")
	if not medic.is_empty():
		# Not on My Watch: the first one doesn't bleed out.
		_guard_used = true
		_log_msg("[color=#7dff9a]%s is down. Stabilised by %s.[/color]" % [who, medic.t.name])
		perks.fx.word(u, "Stable", 0.8)
		return
	u.down.turns = bleed_turns(u)
	u.down.stable = false
	_log_msg("[color=#ff6060]%s is bleeding out. Turns left: %d.[/color]" % [who, int(u.down.turns)])
	if not test and not Game.flags.get("down_told", false):
		Game.flags["down_told"] = true
		_down_tip = {"who": u, "before": hud.told}
		hud.lesson("Down: %s. Turns to stabilise: %d\n3, next to him: stabilise\nDown again, in any battle: killed\nMedic on the team: %d turns, every time" % [who, int(u.down.turns), Downed.TURNS])


## The lesson about the first man who goes down stays up until he is seen to.
func _down_tip_over() -> void:
	if _down_tip.is_empty() or bleeding(_down_tip.who):
		return
	var before := String(_down_tip.before)
	_down_tip = {}
	if tutorial:
		_hint_next()
	else:
		hud.lesson(before)


## The end of your turn: everyone still bleeding loses one.
func _bleed_tick() -> void:
	for u in units:
		if not bleeding(u):
			continue
		u.down.turns = int(u.down.turns) - 1
		if int(u.down.turns) <= 0:
			_bled_out(u)


## Nobody reached him in time.
func _bled_out(u: Dictionary) -> void:
	if tutorial:
		u.down.out = "wounded"
		_log_msg("[color=#ffd166]%s survives, wounded.[/color]" % u.t.name)
	else:
		u.down.out = "dead"
		u.down.how = "bled"
		_log_msg("[color=#ff6060]KIA: %s. Bled out.[/color]" % u.t.name)
	if animate and view:
		view.update_down(u)


## A gunship has taken him off the field (Dust-Off): he's fine.
static func _lifted(u: Dictionary) -> bool:
	return u.has("down") and String(u.down.out) == "lifted"


## Interact, next to a bleeding clone: the bleeding stops.
func _stabilise(u: Dictionary, m: Dictionary) -> float:
	m.down.stable = true
	_log_msg("[color=#7dff9a]%s stabilised %s[/color]" % [u.t.name, m.t.name])
	if animate and view:
		view.update_down(m)
		var t := view.tend(u, m)
		view.call_out(m, "Stable", t - 0.3)
		view.grunt(m, "relief", 0.0, t - 0.2)
		return t
	return 0.0


## The fight is over: how each of yours came out of it goes into his file
## (Downed.fate, Downed.book).
func _bleed_resolve(where: String) -> void:
	_bled = {"hurt": 0, "dead": 0}
	if test or tutorial:
		return
	for u in units:
		if not _bleeds(u) or u.t.get("ally", false) or u.t.get("captive", false):
			continue
		var how := Downed.fate(u)
		if how == "wounded":
			_bled.hurt += 1
		elif how == "dead":
			_bled.dead += 1
		Downed.book(u.t, how, where)


## It's over: nobody out there is bleeding any more.
func _bleed_stops() -> void:
	var some := false
	for u in units:
		if bleeding(u):
			some = true
			u.down.stable = true
			if animate and view:
				view.update_down(u)
	if some:
		_log_msg("[color=#7dff9a]All bleeding clones stabilised by the medics[/color]")


# ================================================================ interact

func _cheb(a: Vector2i, b: Vector2i) -> int:
	return maxi(absi(a.x - b.x), absi(a.y - b.y))


## Next to each other with nothing in between: not across the corner of a room.
func in_reach(a: Vector2i, c: Vector2i) -> bool:
	if _cheb(a, c) > 1:
		return false
	if a.x == c.x or a.y == c.y:
		return true
	return [Vector2i(a.x, c.y), Vector2i(c.x, a.y)].any(func(k): return grid[k.x][k.y] != WALL and not (_doors.has(k) and not door_open(_doors[k])))


## Everything he could use from where he stands, for the Interact button:
## [{kind, i, act, label, desc, cost, ok, why}]. Doors next to him, and
## terminals, lockers, captives and consoles next to him or under him.
func interactions(u: Dictionary) -> Array:
	var out := []
	if u.is_empty() or u.side != Game.REPUBLIC or u.hp <= 0 or u.get("turret", false):
		return out
	# (A Remote Slicer does locks and terminals from where he is.)
	var far := BattlePerks.REMOTE if _perk(u, "sig_remote") else 1
	for i in doors.size():
		var d: Dictionary = doors[i]
		if _cheb(u.cell, d.cell) > (far if String(d.state) == "locked" else 1) or d.cell == u.cell:
			continue
		if d.get("blown", false) or d.get("gate", false):
			continue             # (the base's gate is the mission's own: Mission.options)
		var what := "vault door" if d.vault else "door"
		match String(d.state):
			"auto":
				out.append({"kind": "door", "i": i, "act": "force", "label": "Force %s open" % what, "cost": 1, "ok": true,
					"desc": "Door stays open. Open line of sight."})
			"open":
				out.append({"kind": "door", "i": i, "act": "release", "label": "Reset %s" % what, "cost": 1, "ok": true,
					"desc": "Door closes on its own. Blocks line of sight."})
			"locked":
				var ok: bool = u.get("slicer", false)
				out.append({"kind": "door", "i": i, "act": "slice", "label": "Slice lock" if d.vault else "Slice door", "cost": 2 if far == 1 else 1, "ok": ok,
					"desc": "Cost: full turn\nDoor: stays open" if far == 1 else "Cost: 1 action\nDoor: stays open",
					"why": "" if ok else "Needs: Signaller"})
	for i in props.size():
		var p: Dictionary = props[i]
		if p.used or _cheb(u.cell, p.cell) > (far if String(p.kind) == "terminal" else 1):
			continue
		if String(p.kind) in ["captive", "locker"] and not in_reach(u.cell, p.cell):
			continue             # (nobody is freed through the wall of a cell that is still shut)
		match String(p.kind):
			"terminal":
				out.append_array(_terminal_options(u, i))
			"locker":
				out.append({"kind": "prop", "i": i, "act": "loot", "label": "Open supply locker", "cost": 1, "ok": true,
					"desc": "Loot: kept after the mission"})
			"captive":
				out.append({"kind": "prop", "i": i, "act": "free", "label": "Free prisoner", "cost": 1, "ok": true,
					"desc": "Joins your squad next turn. Health: %s" % ("half." if mission == null or mission.kind != "cells" else "%d." % Mission.CELL_HP)})
			"poi":
				var id := String(p.poi)
				if id == "console" and not aboard.shielded().is_empty():
					out.append({"kind": "poi", "i": i, "act": "drain", "label": "Disable droideka shield", "cost": 1, "ok": true,
						"desc": "Shield: off for good\nConsole: single use"})
				if id == "data":
					if not prize.get("records", false):      # (not copied on an earlier try)
						out.append({"kind": "poi", "i": i, "act": "records", "label": "Copy records", "cost": 1, "ok": true,
							"desc": "Credits: +%d. Intel: +%d%%\nKept, also if you fall back\nComputer: single use" % [Game.PRIZE_RECORDS.credits, Game.PRIZE_RECORDS.intel]})
					out.append({"kind": "poi", "i": i, "act": "track", "label": "Track droids", "cost": 1, "ok": true,
						"desc": "Shows every droid aboard: %d rounds\nComputer: single use" % TRACK_ROUNDS})
					continue
				var lbl: String = {"console": "Lock escape pods", "helm": "Take helm"}.get(id, "Open strongbox")
				var dsc: String = {"console": "Delays the escape of their leader\nConsole: single use",
					"helm": "Shuts down every droid aboard"}.get(id, "Loot: kept after the mission")
				out.append({"kind": "poi", "i": i, "act": id, "label": lbl, "cost": 1, "ok": true, "desc": dsc})
	if mission != null and not u.get("unarmed", false):
		out.append_array(mission.options(u))
		out.append_array(air.options(u))
	# A clone bleeding out within reach.
	for m in units:
		if bleeding(m) and _cheb(u.cell, m.cell) <= STABILISE_REACH:
			out.append({"kind": "down", "who": m, "act": "stabilise", "label": "Stabilise %s" % m.t.name, "cost": 1, "ok": true,
				"desc": "Stops the bleeding\nAfter the battle: wounded"})
			var to := drag_spot(u, m) if not RidgeFight.on(self) else Vector2i(-1, -1)      # (there he goes to the trench)
			if to.x >= 0:
				out.append({"kind": "down", "who": m, "act": "drag", "to": to, "label": "Drag %s to cover" % m.t.name, "cost": 1, "ok": true,
					"desc": "Distance: up to %d tiles, into cover\nStill needs stabilising" % DRAG})
	return out


const DRAG := 2              # tiles a man can be pulled in one go

## Where u would pull a bleeding man to: the best covered tile a step or two
## away, if it is clearly safer than where he is now. (-1, -1) if there's none.
func drag_spot(u: Dictionary, m: Dictionary) -> Vector2i:
	var foes := alive(Game.CIS).filter(func(f): return in_sight(f) and not f.get("thing", false))
	if foes.is_empty() or u.get("unarmed", false):
		return Vector2i(-1, -1)
	var risk := func(c: Vector2i) -> float:
		var r := 0.0
		for f in foes:
			if Vector2(f.cell).distance_to(Vector2(c)) <= float(f.range) + 4.0 and sight_line(f.cell, c).ok:
				r += 60.0 - cover(c, f.cell)
		return r
	# (Nobody hauls a wounded man up out of a trench. Down into one he does.)
	if trench != null and trench.climbs(m.cell, u.cell) > 0:
		return Vector2i(-1, -1)
	var now: float = risk.call(u.cell)
	var best := Vector2i(-1, -1)
	var low := now - 15.0
	var dist := reachable(u, DRAG)
	for c in dist:
		if c == u.cell or c == m.cell or trench != null and trench.climbs(u.cell, c) > 0:
			continue
		if trench != null and trench.has(c):
			var way := path_to(u, c, DRAG)
			if not trench.has(way[-2] if way.size() > 1 else u.cell):
				continue      # (he would leave the man lying on the lip behind him)
		var r: float = risk.call(c) + 2.0 * int(dist[c])
		if r < low:
			low = r
			best = c
	return best


## He pulls a bleeding man along behind him. Droids on overwatch fire at him
## as they would at anyone who moves past them.
func _drag(u: Dictionary, m: Dictionary, c: Vector2i) -> float:
	var path := path_to(u, c, DRAG if not VetLanding.on(self) and not RidgeFight.on(self) and not SearchRescue.on(self) else VetLanding.DRAG)
	if path.is_empty():
		return 0.0
	var shooters := []
	for i in path.size() if not VetLanding.spares(self, u) else 0:
		shooters = watchers_of(u).filter(func(w): return in_cone(w, path[i]))
		if not shooters.is_empty():
			path = path.slice(0, i + 1)
			break
	u.erase("shield")
	var all := [m.cell, u.cell] + path
	_log_msg("[color=#7dff9a]%s dragged %s %s[/color]" % [u.t.name, m.t.name, "towards the lift" if VetLanding.on(self) else ("towards the trench" if RidgeFight.on(self) else ("into cover" if not SearchRescue.on(self) else "along"))])
	u.cell = path[-1]
	m.cell = all[-2]
	var t := 0.0
	if animate and view:
		t = view.drag(u, m, all)
	for w in shooters:
		if u.hp > 0:
			t += _reaction(w, u, t, t)
	return t


## What a terminal offers (one choice per terminal).
func _terminal_options(u: Dictionary, i: int) -> Array:
	var p: Dictionary = props[i]
	var out := []
	if String(p.term) == "core":
		out.append({"kind": "term", "i": i, "act": "core", "label": "Take computer core", "cost": 1, "ok": true,
			"desc": "Outpost data for Lt. Rook\nShows: hostiles left"})
		return out
	out.append({"kind": "term", "i": i, "act": "intel", "label": "Download intel", "cost": 1, "ok": true,
		"desc": "Intel: +%d%% on the nearest Separatist world\nShows: hostiles left" % TERMINAL_INTEL})
	var plain := doors.filter(func(d): return not d.vault)
	if not plain.is_empty():
		out.append({"kind": "term", "i": i, "act": "doors_open", "label": "Open all doors", "cost": 1, "ok": true,
			"desc": "Doors: open for both sides"})
		out.append({"kind": "term", "i": i, "act": "doors_lock", "label": "Lock all doors", "cost": 1, "ok": true,
			"desc": "Doors: locked for both sides\nSignallers can still open them"})
	if sight != null:
		out.append({"kind": "term", "i": i, "act": "cameras", "label": "Use their cameras", "cost": 1, "ok": true,
			"desc": "Shows all droids until the end of your next turn"})
	if air.lamps.any(air.burns):
		out.append({"kind": "term", "i": i, "act": "lights", "label": "Cut lights", "cost": 1, "ok": true,
			"desc": "Lamps: off for the whole mission\nNoise: none"})
	if radio.state in ["ready", "calling"]:
		out.append({"kind": "term", "i": i, "act": "jam", "label": "Jam radio", "cost": 1, "ok": true,
			"desc": "Droid distress calls: blocked for the whole mission"})
	var turrets := units.filter(_their_gun)
	if not turrets.is_empty():
		out.append({"kind": "term", "i": i, "act": "turret_off", "label": "Shut down turret", "cost": 1, "ok": true,
			"desc": "Turret: off for the whole mission"})
		var ok: bool = u.get("slicer", false)
		out.append({"kind": "term", "i": i, "act": "turret_turn", "label": "Hack turret", "cost": 2, "ok": ok,
			"desc": "Turret fights for you. Can't move.\nCost: full turn",
			"why": "" if ok else "Needs: Signaller"})
	return out


const TERMINAL_INTEL := 25   # shown in the option; Game.battle_spoils applies its own copy


## Uses one of interactions(u). Returns how long the animation takes.
func interact(u: Dictionary, opt: Dictionary) -> float:
	if not opt.get("ok", true) or int(u.ap) < int(opt.cost):
		return -1.0
	u.ap = maxi(0, int(u.ap) - int(opt.cost))
	u.ow = {}
	u.strides = 0
	var t := 0.4 if animate else 0.0
	var who: String = u.t.name
	if animate and view:
		if opt.kind != "down" and opt.act != "lamp_shot":
			var at: Vector2i = opt.cell if opt.has("cell") else (doors[opt.i].cell if opt.kind == "door" else props[opt.i].cell)
			t = view.use_at(u, at, String(opt.act)) if _cheb(u.cell, at) <= 1 or opt.has("cell") else perks.fx.remote(u, at)
		if not BattleView.WORK.has(opt.act) and opt.act != "force":      # (those have a sound of their own: use_at)
			Sfx.play("ui_click")
	match String(opt.act):
		"stabilise":
			t += _stabilise(u, opt.who)
		"drag":
			t += _drag(u, opt.who, opt.to)
		"plant", "breach", "cut", "blow", "off", "wreck", "charge", "disarm", "sticky", "take", "discs":
			t += mission.use(u, opt)
		"lamp_off", "lamp_shot":
			t += air.use(u, opt)
		"lights":
			props[opt.i].used = true
			air.cut()
			_log_msg("[color=#7dff9a]%s cut the lights[/color]" % who)
		"force":
			doors[opt.i].state = "open"
			_log_msg("%s opened a door (stays open)" % who)
		"release":
			doors[opt.i].state = "auto"
			_log_msg("%s reset a door" % who)
		"slice":
			var d: Dictionary = doors[opt.i]
			d.state = "open"
			if d.vault:
				_log_msg("[color=#7dff9a]%s opened the vault[/color] %s" % [who, _vault_line()])
			else:
				_log_msg("[color=#7dff9a]%s opened a door[/color]" % who)
			t += 0.4 if animate else 0.0
		"loot":
			t += _open_locker(u, props[opt.i])
		"free":
			t += _free_captive(u, props[opt.i])
		"core":
			props[opt.i].used = true
			spoils.intel.append("core")
			counted = true
			_log_msg("[color=#7dff9a]%s took the computer core[/color]" % who)
		"intel":
			props[opt.i].used = true
			spoils.intel.append("terminal")
			counted = true
			_log_msg("[color=#7dff9a]%s downloaded intel: +%d%% on the nearest Separatist world[/color]" % [who, TERMINAL_INTEL])
		"doors_open", "doors_lock":
			props[opt.i].used = true
			var lock: bool = opt.act == "doors_lock"
			for d in doors:
				if not d.vault:
					d.state = "locked" if lock else "open"
			_log_msg("%s %s." % [who, "locked all doors" if lock else "opened all doors"])
		"cameras":
			props[opt.i].used = true
			counted = true
			for d in alive(Game.CIS):
				d.shown = maxi(int(d.get("shown", -1)), round_no + 1)
			_log_msg("[color=#7dff9a]%s hacked the cameras. All droids visible until the end of your next turn.[/color]" % who)
		"jam":
			props[opt.i].used = true
			radio.jam()
			_log_msg("[color=#7dff9a]%s jammed their radio[/color]" % who)
		"turret_off":
			props[opt.i].used = true
			for tu in units:
				if _their_gun(tu):
					tu.hp = 0
					tu.ow = {}
					if animate and view:
						view.die(tu)
			_log_msg("[color=#7dff9a]%s shut down the turret[/color]" % who)
		"turret_turn":
			props[opt.i].used = true
			for tu in units:
				if _their_gun(tu):
					tu.side = Game.REPUBLIC
					tu.ow = {}
					tu.ap = 0
					tu.aim = BASE_AIM_CLONE - 5
					tu.label = "OURS"
					tu.color = Color("6fd0ff")
					if animate and view:
						view.set_side(tu, Game.REPUBLIC)
			_log_msg("[color=#7dff9a]%s hacked the turret[/color]" % who)
		_:
			# A console, the helm or a strongbox aboard their ship.
			t += _use_poi(u, String(opt.act))
	_hint_event("interact")
	return t


func _vault_line() -> String:
	for p in props:
		if not p.used and _in_vault(p.cell):
			return "Inside: a prisoner." if p.kind == "captive" else "Inside: supply locker."
	return ""


## A supply locker: credits and supplies for the campaign, and sometimes spare
## kit for whoever opens it (one more use of his utility).
func _open_locker(u: Dictionary, p: Dictionary) -> float:
	p.used = true
	var parts := []
	if not tutorial and not test:
		var cr := 60 + randi() % 81
		var sup := 15 + randi() % 21
		spoils.credits += cr
		spoils.supplies += sup
		parts.append("+%d credits, +%d supplies" % [cr, sup])
	if tutorial or randf() < 0.5:
		var kit: Array = perks.abils(u).filter(func(id): return perks.left(u, id) >= 0 and not String(id).begins_with("order_"))
		if not kit.is_empty():
			u.left[kit[0]] = perks.left(u, kit[0]) + 1
			parts.append("%s: +1 %s" % [u.t.name, Abilities.info(kit[0]).name])
	_log_msg("[color=#7dff9a]%s opened the locker: %s[/color]" % [u.t.name, ", ".join(parts) if not parts.is_empty() else "empty"])
	if animate and view:
		view.prop_used(props.find(p))
	return 0.3 if animate else 0.0


## The prisoner joins the fight: half his health, no actions until your next turn.
func _free_captive(u: Dictionary, p: Dictionary) -> float:
	p.used = true
	var t: Dictionary = p.t
	# (He joins you, also when a man of another regiment opened the cell.)
	var ours: Array = units.filter(func(o): return o.side == Game.REPUBLIC and int(o.army) >= 0)
	var m := _make_unit(t, int(ours[0].army) if int(u.army) < 0 and not ours.is_empty() else int(u.army), Game.REPUBLIC, p.cell)
	m.hp = maxi(2, int(m.max_hp) / 2)
	m.ap = 0
	units.append(m)
	rescued.append(t)
	if mission != null:
		mission.freed(m)
	_log_msg("[color=#7dff9a]%s freed %s.[/color] Joins the fight next turn." % [u.t.name, t.name])
	if animate and view:
		view.free_captive(props.find(p), m, u)
	return 0.5 if animate else 0.0


# ================================================================ his own buttons (Abilities, BattlePerks)

## Can he use this one now? {ok, why}  (id: "" = the one he has picked.)
func util_state(u: Dictionary, id := "") -> Dictionary:
	return perks.state(u, String(u.get("util", "")) if id == "" else id)


## Who it can be used on (for the ones that need somebody).
func util_targets(u: Dictionary, id := "") -> Array:
	return perks.targets(u, String(u.get("util", "")) if id == "" else id)


## Can a zone, line or tile be aimed at this tile?
func util_cell_ok(u: Dictionary, c: Vector2i, id := "") -> bool:
	return perks.cell_ok(u, String(u.get("util", "")) if id == "" else id, c)


## The tiles it would hit, aimed at c.
func util_cells(u: Dictionary, c: Vector2i, id := "") -> Array:
	return perks.cells(u, String(u.get("util", "")) if id == "" else id, c)


## Uses it. what: a unit, a tile (zone, line, tile), an angle (cone) or
## nothing. Returns how long the animation takes, or -1 if it can't.
func use_util(u: Dictionary, what = null, id := "") -> float:
	if id != "" and id in perks.abils(u):
		u.util = id
	if not util_state(u).ok:
		return -1.0
	id = String(u.util)
	var info := perks.ability(u, id)
	var who: String = u.t.name
	perks.spend(u, id)
	var t := 0.0
	match id:
		"grenade", "detonators":
			t = _blast(u, what, int(info.dmg), int(info.edge))
		"medkit":
			t = heal(u, what)
			perks.adrenaline(u, what)
		"patch":
			t = heal(u, what, id)
		"mark":
			what.marked = 1
			_log_msg("[color=#ffd166]%s marked %s: +%d aim and crit until your next turn[/color]" % [who, what.t.name, MARK_AIM])
			if animate and view:
				t = view.point_out(u, what)
				view.after(0.35, func(): Sfx.play_at("target_ping", view.v_of(what), 0.0, 0.0))
				view.call_out(what, "Marked", 0.35)
		"pistol":
			t = shoot(u, what, false, 0.0, "pistol")
		"rally":
			what.ap = int(what.ap) + 1
			_log_msg("[color=#7dff9a]%s: \"%s, you're up!\" Actions: +1[/color]" % [who, what.t.name])
			if animate and view:
				t = view.point_out(u, what, true)
				view.call_out(what, "Rallied", 0.35)
				view.grunt(u, "go")
				view.grunt(what, "ready", 0.0, 0.6)
		"stun":
			var sh := shot_info(u, what, Vector2i(-99, -99), false, "stun")
			var hit := randi() % 100 < int(sh.hit)
			if hit:
				what.stunned = perks.stun_turns(u)
				what.ow = {}
				DroidKinds.pop(what)
				_log_msg("[color=#8fd0ff]%s stunned %s. Skips: next %s. (%d%%)[/color]" % [who, what.t.name, "turn" if int(what.stunned) == 1 else "two turns", sh.hit])
				if animate and view:
					view.call_out(what, "Stunned")
			else:
				_log_msg("%s: stun missed %s (%d%%)" % [who, what.t.name, sh.hit])
			if animate and view:
				t = view.shoot(u, what, hit, 0, false, false, 0.0, true)
		"shield":
			u.shield = true
			_log_msg("%s: riot shield up. Full cover until next turn." % who)
			if animate and view:
				view.call_out(u, "Shield up")
				Sfx.play_at("shield_raise", view.v_of(u))
				view.grunt(u, "heave")
				view.gesture(u, "melee/block", 1.3)
			t = 0.3 if animate else 0.0
		"sprint":
			u.ap = int(u.ap) + 1
			u.sprinted = true
			_log_msg("%s sprints: +1 action" % who)
			if animate and view:
				view.call_out(u, "Sprint")
				view.grunt(u, "go")
		"strafe":
			t = _strafe(u, util_cells(u, what), int(info.dmg))
		_:
			t = perks.use(u, id, what)
	_hint_event("util")
	return t if animate else 0.0


## A thermal detonator: the 3x3 around c. Hurts everyone in it, blows crates
## and rocks away (not walls, terminals or lockers).
func _blast(u: Dictionary, c: Vector2i, centre: int, edge: int) -> float:
	var hits := perks.explode(u, c, centre, edge)
	_log_msg("%s: thermal detonator. %s" % [u.t.name, perks.tally(hits)])
	if not animate or view == null:
		return 0.0
	return view.grenade(u, c, [], hits)


## A droid gun turret that still works (their projector isn't one).
func _their_gun(t: Dictionary) -> bool:
	return t.hp > 0 and t.get("turret", false) and not t.get("thing", false) and t.side == Game.CIS


## A LAAT strafes a row: everyone on those tiles takes the damage.
func _strafe(u: Dictionary, cells: Array, dmg: int) -> float:
	var hits := []
	for x in cells:
		if mission != null and mission.under(x):
			continue           # (the shield is over it)
		if _perk(u, "pil_rockets") and grid[x.x][x.y] == CRATE and not _fixed.has(x) and not props.any(func(p): return p.cell == x):
			grid[x.x][x.y] = FLOOR
			if animate and view:
				view.clear_cover(x)
	for e in in_blast(cells.filter(func(x): return mission == null or not mission.under(x)), Vector2i(-1, -1)):
		hits.append(perks._hit(u, e[0], dmg, false))
		heard(u, e[0].cell)
	_log_msg("[color=#6fd0ff]%s: LAAT strike. \"Cleared hot!\"[/color] Droids hit: %d" % [u.t.name, hits.size()])
	if not animate or view == null:
		return 0.0
	return view.strafe(cells, hits)


# ================================================================ AI (droids, and auto-resolve)

## One unit's whole turn: shoot if the odds are fair, otherwise advance to
## cover, then shoot, or (officers, B2s, turrets and your own men) go on
## overwatch towards the nearest foe if there's nothing to shoot.
## Returns how long the animations take.
func ai_act(u: Dictionary) -> float:
	var t: float = await _ai_once(u)
	# One of yours whose shot didn't take his whole turn goes again.
	for i in 3:
		if u.side != Game.REPUBLIC or u.get("turret", false) or _ending or u.hp <= 0 or int(u.ap) <= 0 or alive(Game.CIS).is_empty() and (mission == null or mission.relief_in() < 0):
			break
		await pause(t)
		t = await _ai_once(u)
	return t


func _ai_once(u: Dictionary) -> float:
	wits.look(u)
	if aboard.leads(u):
		return await aboard.act(u)
	var call: float = await radio.act(u)
	if call >= 0.0:
		return call
	if u.get("kind", "") == "sharp":
		return await DroidSharp.act(self, u)
	var rocket: float = await rockets.act(u)
	if rocket >= 0.0:
		return rocket
	if u.side == Game.REPUBLIC and rockets.in_zone(u.cell):
		var clear := rockets.way_out(u)
		if clear != u.cell:
			await pause(move_unit(u, clear))
			if _ending or u.hp <= 0 or int(u.ap) <= 0:
				return 0.0
	if u.get("lurks", false):
		sight.droids_look()
		return wits.lies_low(u)
	var goals := []
	if mission != null:
		var mt: float = await mission.act(u)
		if mt >= 0.0 or _ending or u.hp <= 0 or int(u.ap) <= 0:
			return maxf(mt, 0.0)
		goals = mission.pull(u)
	# (Whoever has a trench to hold doesn't go looking for anybody.)
	var stays: bool = trench != null and TrenchWits.holds(self, u, goals)
	var foes := alive(Game.REPUBLIC if u.side == Game.CIS else Game.CIS)
	if sight != null and not foes.is_empty():
		# Nobody goes by what he can't know.
		if u.side == Game.CIS:
			sight.droids_look()
			foes = wits.picks(u, sight.foes())
		else:
			foes = sight.our_foes()
		if foes.is_empty() and goals.is_empty() and not stays:
			goals = sight.hunt(u) if u.side == Game.CIS else sight.our_hunt(u)
	if foes.is_empty() and stays:
		return TrenchWits.wait(self, u)
	if foes.is_empty() and goals.is_empty():
		return 0.0
	# (Whoever has just met your men gets under cover, and that is it.)
	var startled := wits.caught(u)
	if u.side == Game.CIS and not startled:
		var off := wits.falls_back(u, foes)
		if off >= 0.0:
			return off
	if startled and u.side == Game.CIS and trench == null and not u.has("bubble_max") and not u.get("turret", false):
		_bark(u, "go", 0.45)
		return wits.scrambles(u, foes)
	var best := _best_target(u, foes) if not startled else {"chance": 0, "target": {}}
	# Your own men use what they carry, when it is worth more than a shot.
	if not perks.abils(u).is_empty():
		for i in 3:
			var done := perks.ai(u, foes, best)
			if done < 0.0:
				break
			foes = foes.filter(func(f): return f.hp > 0)
			if u.hp <= 0 or int(u.ap) <= 0 or foes.is_empty():
				return done
			await pause(done)
			best = _best_target(u, foes)
	# (A droideka would rather stand and fire: rolling costs it the shot.)
	var wheels: bool = u.has("bubble_max")
	var sure := 30 if wheels else 45
	if trench != null and not startled:
		sure = TrenchWits.sure(self, u, foes, stays)
		if stays and TrenchWits.sits(self, u, foes) and best.chance <= 0:
			return TrenchWits.wait(self, u)
		if TrenchWits.storms(self, u, stays):
			sure = 101
			var into := TrenchWits.leap(self, u, foes)
			if into.x >= 0:
				_bark(u, "go", 0.7)
				return move_unit(u, into)
	if best.chance >= sure or (u.get("turret", false) and best.chance > 0):
		var other := wits.instead(u, int(best.chance), foes)
		if other >= 0.0:
			return other
		_bark(u, "spot", 0.4)
		return shoot(u, best.target)
	var smart := _smart(u)
	if u.get("turret", false):
		_bark(u, "ready", 0.8)
		return overwatch(u, ow_default(u))
	# Aboard a ship "closer" means by the corridors, not through the walls.
	var field := {}
	if not deck.is_empty():
		var from := []
		if u.side == Game.REPUBLIC:
			# Your men on their own: go for what they can see or hear, and
			# otherwise for the console and the helm.
			for f in foes:
				if f.get("awake", false) or in_sight(f):
					from.append(f.cell)
			from.append_array(_objectives())
			from.append_array(goals)
		else:
			for f in foes:
				from.append(f.cell)
		field = _walk_field(from)
	elif mission != null:
		# On a mission's field: to what the mission is about, else to the
		# nearest foe, round the buildings either way.
		if goals.is_empty():
			for f in foes:
				goals.append_array(mission._round(f.rect) if f.has("rect") else [f.cell])
		field = _walk_field(goals)
	# Move to the reachable tile that gives the best shot, with cover, closer in.
	var options := reachable(u, int(u.move)) if trench == null else {}
	var cones := watchers_of(u).filter(func(w): return _reckons_with(u.side, w))
	var best_cell: Vector2i = u.cell
	var best_score := -INF
	_los.clear()
	_los_on = true
	for c in options:
		var old: Vector2i = u.cell
		u.cell = c
		var shot := _best_target(u, foes)
		u.cell = old
		var near := INF
		if not field.is_empty():
			near = float(field.get(c, 999))
		else:
			for f in foes:
				near = min(near, Vector2(c).distance_to(Vector2(f.cell)))
		var cov := 0
		for f in foes:
			# Aboard, cover only counts against someone who could shoot at you there.
			if deck.is_empty() or (Vector2(c).distance_to(Vector2(f.cell)) <= SIGHT and line_of_sight(c, f.cell)):
				cov = max(cov, cover(c, f.cell))
		var score: float = shot.chance + cov * 0.6 - near * 2.0
		if wheels and startled:
			score = -near * 0.2
		elif wheels:
			# Cover is nothing to it, and anyone beside it is inside its shield.
			score = shot.chance - near * 2.0 - (45.0 if near <= 2.0 else 0.0)
		elif u.get("kind", "") == "tactical":
			# It leads from behind.
			score = shot.chance * 0.6 + cov - absf(near - 7.0) * 3.0
		if mission != null:
			score += mission.taste(u, c)
		if rockets.in_zone(c):
			score -= 80.0
		if smart:
			# The clever ones keep out of overwatch cones they can see.
			for w in cones:
				if in_cone(w, c):
					score -= 30.0
		if score > best_score:
			best_score = score
			best_cell = c
	if trench != null:
		best_cell = TrenchWits.tile(self, u, foes, field, cones, stays)
	_los_on = false
	var time := 0.0
	if best_cell != u.cell:
		_bark(u, "go", 0.45)
		time += move_unit(u, best_cell)
	if _ending or u.hp <= 0:
		return time
	if (wheels or perks.one_action(u)) and int(u.ap) <= 0:
		return time
	if startled:
		u.ap = 0
		return time
	if sight != null:
		# He sees more (or less) from where he stands now.
		if u.side == Game.CIS:
			sight.droids_look()
			foes = wits.picks(u, sight.foes())
		else:
			foes = sight.our_foes()
	foes = foes.filter(func(f): return f.hp > 0)
	wits.look(u)
	if wits.caught(u):
		await pause(time)
		return wits.scrambles(u, foes)
	var after := _best_target(u, foes)
	if trench != null and int(u.get("halted", -1)) != round_no and TrenchWits.hurries(self, u, stays, int(after.chance)):
		var on := TrenchWits.tile(self, u, foes, field, cones, stays)
		if on != u.cell:
			await pause(time)
			return move_unit(u, on)
	if after.chance > 0:
		if animate and time > 0:
			# Let the walk finish before the shot starts.
			await get_tree().create_timer(time).timeout
		var other := wits.instead(u, int(after.chance), foes)
		if other >= 0.0:
			return other
		_bark(u, "spot", 0.4)
		time = shoot(u, after.target)
	elif u.side == Game.REPUBLIC and best_cell != u.cell and mission != null and mission.relief_in() >= 0:
		return time      # (nobody to watch for: he goes on to the cell)
	elif smart and can_overwatch(u):
		_bark(u, "ready", 0.8, time)
		time += overwatch(u, ow_default(u))
	else:
		u.ap = 0
	return time


## A droid speaks up now and then: what, how often, and how far off.
func _bark(u: Dictionary, family: String, chance := 1.0, delay := 0.0) -> void:
	if animate and view and u.side == Game.CIS and randf() < chance:
		view.grunt(u, family, 0.0, delay)


## The droids' turn starts with their officer giving an order and a B1 saying
## the droid for "yes, sir". With no officer left they mutter among themselves.
func _droid_orders() -> void:
	if not animate or view == null:
		return
	var here := alive(Game.CIS).filter(func(u): return not u.get("turret", false) and not u.get("idle", false) and in_sight(u))
	var ranks := here.filter(func(u): return String(u.t.get("rank", "private")) != "private")
	var line := here.filter(func(u): return String(u.t.get("rank", "private")) == "private")
	if ranks.is_empty():
		if not line.is_empty():
			_bark(line.pick_random(), "chat", 0.6)
		return
	_bark(ranks.pick_random(), "order")
	if not line.is_empty():
		_bark(line.pick_random(), "go", 0.8, 0.8)


## One of theirs just fell: whoever stood beside him takes it badly.
func _droid_panic(dead: Dictionary, delay: float) -> void:
	if dead.side != Game.CIS or dead.get("turret", false):
		return
	for u in alive(Game.CIS):
		if not u.get("turret", false) and Vector2(u.cell).distance_to(Vector2(dead.cell)) <= 4.0:
			_bark(u, "panic", 0.5, delay)
			return


## Droids who think: anything above a plain B1 (officers, B2s, turrets).
## Your own men always do.
func _smart(u: Dictionary) -> bool:
	return u.side == Game.REPUBLIC or String(u.t.get("rank", "private")) != "private" \
		or DroidRig.kind_for(u.t) == "b2" or u.has("kind") or u.get("turret", false)


func _best_target(u: Dictionary, foes: Array) -> Dictionary:
	var out := {"chance": 0, "target": {}}
	if wits.holds(u):
		return out
	var top := 0
	for f in foes:
		if wits.too_far(u, f):
			continue
		var c := hit_chance(u, f)
		if c <= 0:
			continue
		# Prefer finishing off wounded enemies, and whoever the mission is about.
		var worth: int = c + (20 if f.hp <= u.dmg else 0) + (mission.prize(u, f) if mission != null else 0)
		if f.get("shield", false) and _perk(f, "riot_taunt") and Vector2(f.cell).distance_to(Vector2(u.cell)) <= BattlePerks.TAUNT:
			worth += 100     # (Come and Get It)
		if DroidKinds.shielded(f):
			worth = maxi(1, worth - 6 * int(f.bubble))      # (better somebody it hurts, unless the shield is nearly gone)
		if f.get("holding", false):
			worth = maxi(1, worth / 2)      # (they've been shooting at that ledge for weeks: you are the news)
		if worth > top:
			top = worth
			out = {"chance": c, "target": f}
	return out


## A side's turn begins: its overwatch and shields drop, actions come back,
## stunned droids sit it out, and the marks it put on the other side fade.
## Returns how long it takes to show (a gunship on station).
func _turn_start(side: String) -> float:
	if side == Game.CIS:
		radio.check()
		rockets.check()
	chain.check()
	chain.turn_began(side)
	for u in units:
		if u.hp <= 0:
			continue
		if u.side != side:
			if side == Game.REPUBLIC:
				u.marked = 0
			continue
		u.ow = {}
		u.strides = 0
		u.erase("shield")
		DroidKinds.recharge(u)
		u.ap = 2 if not u.get("thing", false) else 0
		if int(u.get("stunned", 0)) > 0:
			u.stunned = int(u.stunned) - 1
			u.ap = 0
			_log_msg("[color=#8fd0ff]%s is stunned: turn skipped[/color]" % u.t.name)
		elif perks.one_action(u):
			u.ap = mini(int(u.ap), 1)      # (Blackout)
		if animate and view and not u.get("holding", false):
			view.set_overwatch(u, false)
	var wait := perks.turn_began(side)
	wits.turn_began(side)
	if mission != null:
		mission.turn_began(side)
	if side == Game.REPUBLIC:
		_pod_watches()
	return wait


func _enemy_turn() -> void:
	var fight := _fight
	_hint_event("end")
	_taught_it()
	if _down_tip.is_empty():
		hud.lesson("")       # (you have had a turn to read it)
	_bleed_tick()
	player_turn = false
	busy = true
	selected = {}
	mode = "move"
	target = {}
	chain.turn_over()
	if animate:
		Sfx.play("turn_droids")
	var over := perks.turn_over()
	_refresh_ui()
	if over > 0.0:
		await get_tree().create_timer(over + 0.2).timeout
		_refresh_ui()
		if _left(fight) or _check_end():
			return
	if incoming.x >= 0:
		var zone := incoming
		incoming = Vector2i(-1, -1)
		var bt := _strike(zone, Game.CIS)
		_refresh_ui()
		await get_tree().create_timer(bt + 0.3).timeout
		if _left(fight) or _check_end():
			return
	if mission != null and not mission.shells.is_empty():
		var st := mission.shells_land()
		_refresh_ui()
		await get_tree().create_timer(st + 0.3).timeout
		if _left(fight) or _check_end():
			return
	if not rockets.live().is_empty():
		var rt := rockets.land()
		_refresh_ui()
		await get_tree().create_timer(rt + 0.2).timeout
		if _left(fight) or _check_end():
			return
	_turn_start(Game.CIS)
	_droid_orders()
	if sight != null:
		sight.noises.clear()
		view.hear_noises()
	_refresh_ui()
	var began := Time.get_ticks_msec()
	if not deck.is_empty():
		var lt: float = await _leader_turn()
		_refresh_ui()
		if lt > 0.0:
			await get_tree().create_timer(lt + 0.2).timeout
		if _left(fight) or _check_end():
			return
	for u in alive(Game.CIS):
		if _left(fight) or _check_end():
			return
		if u.hp <= 0 or u.ap <= 0:
			continue
		var t := 0.0
		if ColdFight.on(self):
			t = await mission.droid_turn(u)
			if t >= 0.0:
				_refresh_ui()
				if t > 0.0:
					await get_tree().create_timer(t + 0.2).timeout
				if _left(fight) or _check_end():
					return
				continue
			t = 0.0
		if _posted() and not _awake(u):
			if not u.has("beat"):
				continue
			t = await _unseen_turn(u, sight.walk)
			_refresh_ui()
			if t > 0.0:
				await get_tree().create_timer(t + 0.2).timeout
			if _left(fight):
				return
			continue
		var dark := sight != null and not in_sight(u)
		if in_sight(u):
			var wait := view.way_to(u)
			view.follow(u)
			await get_tree().create_timer(wait).timeout
			if _left(fight):
				return
		if u.get("guard", false) and leader_state in ["run", "pod"]:
			t = await _guard_act(u)
		elif dark:
			t = await _unseen_turn(u, ai_act)
		else:
			t = await ai_act(u)
		_refresh_ui()
		if not dark or t > 0.0:
			await get_tree().create_timer(t + 0.2).timeout
		if _left(fight):
			return
	if _check_end():
		return
	if sight != null:
		view.hear_noises()
		# (A turn nobody saw anything of still takes a moment.)
		if Time.get_ticks_msec() - began < 1100:
			await get_tree().create_timer(1.1).timeout
			if _left(fight):
				return
	if mission != null:
		await pause(mission.droids_done())
		_refresh_ui()
		if _left(fight) or _check_end():
			return
	round_no += 1
	_look_round()
	if mission != null:
		await pause(mission.new_round())
		_refresh_ui()
		if _left(fight) or _check_end():
			return
	var early := _turn_start(Game.REPUBLIC)
	view.unfollow()
	if early > 0.0:
		_refresh_ui()
		await pause(early + 0.2)
		if _left(fight) or _check_end():
			return
	player_turn = true
	busy = false
	strike_used = false
	_log_msg("Round %d: your turn" % round_no)
	if animate:
		Sfx.play("turn_yours")
	_sky_check()
	_mark_incoming()
	if selected.is_empty():
		_select_next()
	_refresh_ui()


## The turn of a droid nobody has in sight: no camera and no waiting, unless
## it comes out where it can be seen. What it did may still be heard.
func _unseen_turn(u: Dictionary, what: Callable) -> float:
	var was: Vector2i = u.cell
	var t: float = await what.call(u)
	if t <= 0.0:
		await get_tree().process_frame      # (a dozen of them thinking in one frame is a hitch)
	if u.hp > 0 and u.cell != was and not in_sight(u):
		sight.moved_unseen(u)
	return t


## Your turn begins: who is in sight, and a hint if nobody has seen anybody
## for a while.
func _look_round() -> void:
	if sight == null:
		return
	for line: String in [air.new_round(), sight.new_round()]:
		if line != "":
			_log_msg("[color=#ffd166]%s[/color]" % line)


## Let what is being shown play out (nothing to wait for in auto-resolve).
func pause(t: float) -> void:
	if animate and t > 0.0:
		await get_tree().create_timer(t).timeout


## Has the fight been decided (auto-resolve asks after every man)?
func _decided() -> bool:
	if mission != null:
		return mission.result() != ""
	return fighters(Game.REPUBLIC).is_empty() or fighters(Game.CIS).is_empty()


## Let the troopers fight it out on their own, instantly.
func auto_resolve() -> void:
	if by_hand() or VetLanding.by_hand(self):
		return
	busy = true
	animate = false
	mode = "move"
	target = {}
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
		if _decided():
			break
		for side in [Game.REPUBLIC, Game.CIS]:
			if side == Game.CIS and mission != null and not mission.shells.is_empty():
				mission.shells_land()
				if _decided():
					break
			if side == Game.CIS and not rockets.live().is_empty():
				rockets.land()
				if _decided():
					break
			_bleed_sweep()
			_turn_start(side)
			if side == Game.CIS and not deck.is_empty():
				await _leader_turn()
			for u in chain.in_turn(alive(side), side):
				if _ending:
					return
				if u.hp <= 0 or u.ap <= 0:
					continue
				if side == Game.CIS and ColdFight.on(self) and await mission.droid_turn(u) >= 0.0:
					if _decided():
						break
					continue
				if side == Game.CIS and _posted() and not _awake(u):
					if u.has("beat"):
						sight.walk(u)
					continue
				if mission != null and _decided():
					break
				if u.get("guard", false) and leader_state in ["run", "pod"]:
					await _guard_act(u)
				else:
					await ai_act(u)
			if side == Game.REPUBLIC:
				# (Move It: he goes again, though his turn had passed.)
				for u in chain.take_again():
					if u.hp > 0 and int(u.ap) > 0 and not _ending:
						await ai_act(u)
				if _ending:
					return
				chain.turn_over()
				perks.turn_over()
			if sight != null:
				sight.note()
		if _ending:
			return
		if mission != null and not _decided():
			mission.droids_done()
		if _decided():
			break
		round_no += 1
		_look_round()
		if mission != null:
			mission.new_round()
	_check_end(true)


## Is that fight over, or was it left in the middle (a save loaded)?
func _left(fight: int) -> bool:
	return not visible or fight != _fight


## A save was loaded, or the title screen asked for, in the middle of this: it
## never ends, and nothing comes of it.
func drop() -> void:
	boarding = {}
	SoiFight.stop()
	ColdFight.stop()
	RidgeFight.stop()
	if not visible:
		return
	_ending = true
	busy = true
	aiming = false
	hide()
	view.hide()
	view.aim.reset()


## How the fight stands, for the pause menu: BattleHud.goals() and the heads.
func standing() -> Dictionary:
	var out: Dictionary = hud.goals()
	out.log = not _log_lines.is_empty()
	var men := units.filter(func(u): return u.side == Game.REPUBLIC and not u.get("turret", false) and not u.get("thing", false))
	out.merge({"place": hud.place(), "round": round_no, "up": men.filter(func(u): return u.hp > 0).size(), "down": men.filter(func(u): return u.hp <= 0).size(),
		"wrecked": units.filter(func(u): return u.side != Game.REPUBLIC and u.hp <= 0 and not u.get("thing", false)).size()})
	return out


## The fleet lost the orbit overhead while this fight was on: the
## landing force breaks contact and is lifted out. It counts as a lost
## fight; anyone already down is wounded.
func pull_out() -> void:
	if not visible or _ending or tutorial or test or SoiFight.on(self) or RidgeFight.on(self) or not Game.planets.has(planet_id):
		return
	_ending = true
	busy = true
	aiming = false
	if not op.is_empty():
		Operation.live.off = true
	_log_msg("[color=#ff6060]Orbit lost. Emergency extraction: all squads.[/color]")
	_finish(Game.CIS)


## True if the battle is over (it then wraps up on its own).
func _check_end(force: bool = false) -> bool:
	var rep := fighters(Game.REPUBLIC)
	var cis := fighters(Game.CIS)
	var both := not rep.is_empty() and not cis.is_empty()
	var winner := Game.REPUBLIC if cis.is_empty() else Game.CIS
	if mission != null:
		# The mission decides (and if it is cut short, nobody has won it).
		winner = mission.result()
		if winner == "" and not force:
			return false
		both = winner == ""
	elif both and not force:
		return false
	power_down(mission != null and mission.kind == "general" and winner == Game.REPUBLIC)
	# (With every droid gone somebody just switches the projector off.)
	if mission != null and winner == Game.REPUBLIC and not mission.core.is_empty() and int(mission.core.hp) > 0:
		mission.core.hp = 0
		if animate and view and not _ending:
			view.die(mission.core)
	# A stalemate counts as the defender holding.
	if both:
		winner = Game.REPUBLIC if ours(planet_id) else Game.CIS
	if _ending:
		return true
	_ending = true
	busy = true
	_finish(winner)
	return true


## Turrets with nobody left to command them power down (and with their general
## gone, so do the droids: all).
func power_down(all := false) -> void:
	var none := fighters(Game.CIS).is_empty()
	for u in units:
		if u.hp > 0 and not u.get("thing", false) and u.side == Game.CIS and (all or (none and u.get("turret", false))) \
				or (u.hp > 0 and mission == null and u.get("turret", false)):
			u.hp = 0
			u.ow = {}
			if animate and view and not _ending:
				view.die(u)


func _finish(winner: String) -> void:
	if VetLanding.on(self) or SoiFight.on(self) or ColdFight.on(self) or RidgeFight.on(self):
		mission.wrap_up(winner)
		return
	var fight := _fight
	if not deck.is_empty():
		_log_msg("[b]%s[/b]" % ("Ship captured" if winner == Game.REPUBLIC else ("Withdrawn. Ship still in enemy hands." if withdrew else "Boarding failed")))
	elif mission != null:
		_log_msg("[b]%s[/b]" % mission.last_word(winner))
	else:
		_log_msg("[b]%s[/b]" % ("Victory! All hostiles neutralised." if winner == Game.REPUBLIC else "Defeat"))
	if not tutorial:
		_bleed_sweep(true)
		_bleed_stops()
	var longer := 0.0
	if animate and view and mission != null and winner == Game.REPUBLIC:
		longer = view.pick_up()
	var film := winner == Game.REPUBLIC and longer == 0.0 and _seen_out()      # (no gunship)
	if animate and view and winner == Game.REPUBLIC:
		if not film:
			view.cheer(units)
		if not tutorial and op.get("last", true):        # (the opening's fight goes straight into its story scene, a job into the next one)
			Sfx.victory_music()
	elif animate and view:
		view.gloat(units)
	_refresh_ui()
	if film:
		film = await _won_film(fight)
		if _left(fight):
			return
		if not film:
			view.cheer(units)
	if animate and not film:
		await get_tree().create_timer(2.2 + longer).timeout
		if _left(fight):
			return      # (dropped)
		hud.modulate.a = 1.0
	_note_report(winner)
	if test:
		test = false
		hide()
		view.hide()
		test_finished.emit(winner)
		return
	if not tutorial:
		# Experience: 1 for fighting, +1 for a win, +1 per kill.
		for u in units:
			if u.side == Game.REPUBLIC and not u.get("turret", false) and not u.t.get("ally", false):
				# (Nobody moves up before the campaign knows who lived: RankRules.home.)
				Game.award_xp(u.t, (1 if u.hp > 0 else 0) + (1 if winner == Game.REPUBLIC and u.hp > 0 else 0) + int(u.get("kills", 0)) + chain.lesson(u), true)
		if mission != null and winner == Game.REPUBLIC:
			mission.pay(spoils)
		_bring_home()
	if mission != null and not test and relief.is_empty() and op.is_empty():
		if winner == Game.CIS and mission.attacking:
			Game.planets[planet_id].beat_us = true
		else:
			Game.planets[planet_id].erase("beat_us")
		Mission.done_at(planet_id)
		_still_in_there(winner)
	# (They left him in there and nobody guards him: their reinforcements do.)
	var landed := 0
	if mission != null and mission.leaving and fighters(Game.CIS).is_empty():
		landed = clampi(roundi(mission.strength / 4.0), 1, 3)
	# Service records: every clone who fought gets this battle on his record.
	var where: String = planet_id if prize.is_empty() else "ship:the " + String(prize.get("name", "Separatist ship"))
	for u in units:
		if u.side == Game.REPUBLIC and not u.get("turret", false) and not u.t.get("captive", false) and not u.t.get("ally", false):
			Game.log_fight(u.t, where, winner == Game.REPUBLIC, int(u.get("kills", 0)), u.hp <= 0 and not tutorial and not _lifted(u))
	if winner == Game.REPUBLIC and prize.is_empty() and boarding.is_empty():
		Works.salvage(planet_id)
	if not tutorial:
		Trophies.fought(units, winner == Game.REPUBLIC, mission != null)
	# (Each of the droids you fought stood for more than one: with them gone,
	# so are the ones who weren't on the field at all.)
	var gone: Array = aside if winner == Game.REPUBLIC else []
	var survivors := {}
	for k in reserves:
		survivors[k] = reserves[k].filter(func(t): return not gone.any(func(o): return is_same(o, t)))
	for u in units:
		if (u.hp > 0 or _lifted(u)) and not u.get("turret", false) and not u.t.get("captive", false):
			if not survivors.has(u.army):
				survivors[u.army] = []
			survivors[u.army].append(u.t)
	_bleed_resolve(where)
	survivors["_booked"] = true
	if landed > 0:
		survivors["_landed"] = landed
	hide()
	view.hide()
	if tutorial:
		# Everyone walks away from the tutorial.
		for u in units:
			u.t.erase("wounded")
	finished.emit("relief" if not relief.is_empty() else planet_id, survivors, winner)


## Does the camera come down to the men who won it (WonCam)? Not where a story
## scene follows or the next job is waiting.
func _seen_out() -> bool:
	return animate and view != null and not tutorial and op.get("last", true)


## The last of them is down and that will be all: the camera needn't go home. Not
## in a fight that has an ending of its own, or where a gunship comes for them.
func won_next() -> bool:
	if VetLanding.on(self) or SoiFight.on(self) or ColdFight.on(self) or RidgeFight.on(self) or view.goals != null and view.goals.comes_down():
		return false
	return _seen_out() and (fighters(Game.CIS).is_empty() if mission == null else mission._outcome() == Game.REPUBLIC and not mission._locked_up())


## It does. False if there was no room for it.
func _won_film(fight: int) -> bool:
	while not _left(fight) and not view.aim.over():      # (the last one still falls)
		await get_tree().process_frame
	if _left(fight):
		return false
	var end := WonCam.new(view)
	hud.add_child(end)
	var words := "Area clear"
	if not deck.is_empty():
		words = "Ship captured"
	elif mission != null:
		words = mission.last_word(Game.REPUBLIC)
	var there := end.begin(units, words, Game.place_name(planet_id) if Game.planets.has(planet_id) else "")
	if there:
		await end.over
	end.queue_free()
	return there


## What the report after the fight needs, noted down while everyone is still
## here (their ranks too, from before this fight's experience).
func _note_report(winner: String) -> void:
	var foes := units.filter(func(u): return u.side != Game.REPUBLIC and not u.get("turret", false) and not u.get("thing", false))
	var got := spoils.duplicate(true)
	if mission != null and winner == Game.REPUBLIC:
		mission.pay(got)
	var place := String(Game.planets[planet_id].name) if Game.planets.has(planet_id) else ""
	report = {"won": winner == Game.REPUBLIC, "place": place, "rounds": round_no, "test": test, "men": [], "freed": [],
		"foes": foes.filter(func(u): return u.hp <= 0).size(), "foes_left": foes.filter(func(u): return u.hp > 0).size(),
		"droids": foes.all(func(u): return u.t.get("droid", false)),
		"credits": int(got.credits), "supplies": int(got.supplies), "intel": (got.intel as Array).size(), "title": "", "lines": [], "what": "", "kind": "", "vip_lost": false}
	if not chain.note().is_empty():
		report.acting = chain.note()
	if mission != null:
		report.what = String(mission.info.title)
		report.kind = String(mission.kind)
		report.vip_lost = not mission.vip.is_empty() and int(mission.vip.hp) <= 0
		report.left = mission.leaving
		if mission.kind != "clear":
			report.lines.append(["flag", mission.last_word(winner)])
	for u in units:
		if u.side != Game.REPUBLIC or u.get("turret", false) or u.get("thing", false) or u.get("vip", false) and not u.t.get("captive", false) or u.t.get("extra", false):
			continue
		if u.t.get("captive", false):
			if _got_out(u):
				report.freed.append(String(u.t.name))
			continue
		report.men.append({"t": u.t, "army": int(u.army), "kills": int(u.get("kills", 0)), "rank": RankRules.step(u.t), "down": u.hp <= 0 and not _lifted(u),
			"dead": test and u.has("down") and String(u.down.out) == "dead", "how": String(u.get("down", {}).get("how", "")), "ko": u.t.get("ally", false)})   # (a guest: his own regiment sees to him)


## A prisoner nobody got to is still in his cell: the next fight there is
## about him. (Once he's out, or dead, it's anybody's again.)
func _still_in_there(winner: String) -> void:
	var p: Dictionary = Game.planets[planet_id]
	p.erase("inmate")
	if winner == Game.REPUBLIC or not mission.attacking or not mission._locked_up():
		return
	Mission.make(planet_id, "rescue")
	p.inmate = props.filter(func(o): return o.kind == "captive" and not o.used)[0].t.duplicate(true)


## On his feet, or down and still alive when it was over: whoever is bleeding
## out when a mission ends lives.
func _got_out(u: Dictionary) -> bool:
	return u.hp > 0 or u.has("down") and String(u.down.out) != "dead"


## The campaign side of what the squad did on the field: lockers, terminals
## and the prisoners they freed (if those are still standing).
func _bring_home() -> void:
	if test or tutorial or not deck.is_empty() or not Game.planets.has(planet_id):
		return
	var freed := []
	var army_id := -1
	for u in units:
		if u.side == Game.REPUBLIC and u.t.get("captive", false) and _got_out(u) and not u.t.get("ally", false) and not Operation.keeps(u.t):
			freed.append(u.t)
			army_id = int(u.army)
	var squad_name := ""
	var a := Game.army_by_id(army_id)
	if not a.is_empty():
		var deployed := {}
		for u in units:
			deployed[u.t.get("uid", -1)] = true
		for sq in a.squads:
			if (sq.troopers as Array).any(func(t): return deployed.has(t.get("uid", -2))):
				squad_name = String(sq.name)
				break
	if freed.is_empty() and int(spoils.credits) == 0 and int(spoils.supplies) == 0 and (spoils.intel as Array).is_empty():
		return
	Game.battle_spoils(planet_id, spoils, freed, army_id, squad_name)


# ================================================================ boarding their ship

## A boarding action is fought on a ShipDeck instead of the open field: one
## long map with doors, a garrison that wakes up room by room, and their
## leader, who wipes the computers and then makes for the escape pods.
## Take the helm on the bridge and every droid aboard shuts down.
const POD_LOCK := 3           # rounds their leader needs at the hatch to override the security lock
const POD_LOCK_TECH := 5      # ... when an engineer or slicer set it
const WAKE_HEAR := 5          # droids hear your men this many tiles off (walking distance)
const WAKE_SEE := 10.0        # ... or see them this far
const FIELD_SEE := 8.0        # ... and on open ground, droids standing guard see them this far
const SHOT_HEARD := 5.0       # ... and hear a shot fired or landing this near
const SIGHT := 14.0           # how far your men make out droids aboard
const TRACK_ROUNDS := 3       # the ship's computer shows every droid this long, this round included
const GREEN_AIM := {"acolyte": 10, "warrior": 10, "master": 5, "lord": 5}      # your first boardings: whatever crippled her shook her droids up too
const LEADER_HP := {"frigate": 8, "capital": 10, "super": 12}
const GARRISON_NAMES := ["B1-%03d", "OOM-%03d", "B2-%02d"]   # line droid, post officer, bridge guard (a B2 super battle droid)

var deck := {}                # ShipDeck.plan(), or {} on an ordinary field
var prize := {}               # the drifting ship being boarded (a Game derelict)
var prize_party := {}         # who went aboard: {army, squad} (for the campaign)
var _droids_start := 0        # droids aboard when the fight began
var leader := {}              # their leader's unit
var leader_state := ""        # wipe / run / pod / cornered / caught / escaped
var leader_wait := 0          # rounds of wiping left
var leader_round := 0         # the round he was caught or got away
var pods_locked := 0
var console_used := false
var data_used := ""           # the ship's computer: "records" copied, or "track": where every droid is
var loot_found := 0
var helm_taken := false
var withdrew := false
var _doors := {}              # tile -> index in deck.doors
var _poi_done := {}


func _deck_reset() -> void:
	leader = {}
	_droids_start = 0
	leader_state = ""
	leader_wait = 0
	leader_round = 0
	pods_locked = 0
	console_used = false
	data_used = ""
	loot_found = 0
	helm_taken = false
	withdrew = false
	_doors = {}
	_poi_done = {}


## Storm a crippled ship. d: the drifting ship (see Game's "prizes"), a: the
## fleet the detachment comes from, squad: the detachment that goes.
func start_prize(d: Dictionary, a: Dictionary, squad: Dictionary) -> void:
	tutorial = false
	relief = {}
	test = false
	boarding = {}
	reserves.clear()
	reserves[a.id] = []
	var rep := []
	for t in squad.troopers:
		if Works.fit(t):
			rep.append({"t": t, "army": a.id})
	rep.append_array(_guests(String(d.get("story", ""))))
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var plan := deck_plan(d)
	_begin("prize", "ship", "Boarding the %s" % d.name, rep, garrison(plan, d, rng), plan, d)
	prize_party = {"army": int(a.id), "squad": String(squad.name)}
	_prize_brief()


## The inside of this ship (ShipDeck.of: the boarding card shows the same one).
func deck_plan(d: Dictionary) -> Dictionary:
	return ShipDeck.of(d)


## Dev menu: a boarding action with made-up clones. Nothing is kept. ship: a
## class of DeckPlans.SHIPS, or a deck size. habit: "" = whatever comes. first:
## as if it were the first of the campaign (Game.must_board).
func start_prize_test(ship: String, rep: Array, organic: bool, strength := 1.0, green := false, habit := "", first := false) -> void:
	tutorial = false
	relief = {}
	test = true
	boarding = {}
	reserves.clear()
	var kind := DeckPlans.kind_of(ship)
	var d := {"name": "Test Prize", "kind": kind, "deck": String(DeckPlans.SHIPS[kind].deck), "garrison": strength, "test": true, "green": green,
		"seed": randi() & 0x3fffffff, "habit": "book" if first else habit, "first": first, "men": rep.size(), "leader": {"name": "Captain Vel Sarrow" if organic else "Tactical droid TX-88", "droid": not organic}}
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var plan := deck_plan(d)
	_begin("prize", "ship", "Test boarding: %s" % kind.capitalize(), rep, garrison(plan, d, rng), plan, d)
	_log_msg("Test boarding: no XP, no losses")
	_prize_brief()


func _prize_brief() -> void:
	if leader.is_empty():
		return
	_log_msg("Landed in the hangar. %s: on the bridge, wiping the computers. After that: %s for the escape pods." % [
		leader.t.name, "it heads" if leader.t.get("droid", false) else "they run"])
	var line := aboard.warning()
	if line != "":
		_log_msg("[color=#ffd166]%s[/color]" % line)
		if not Game.flags.get("deck_told", false) and not test:
			Game.flags["deck_told"] = true
			hud.lesson(line)
	_log_msg("[color=#8796ab]Options: capture %s, take the helm (shuts down droids), or lock the pods (security console).[/color]" % (
		"it" if leader.t.get("droid", false) else "them"))
	_refresh_ui()


## The droids still aboard, post by post, and their leader on the bridge: as
## many as her card says (Game.prize_crew). Each entry is a pool entry with
## the tile it starts on.
func garrison(plan: Dictionary, d: Dictionary, rng: RandomNumberGenerator) -> Array:
	var out := []
	var green: bool = Game.prize_green(d)      # (one of your first: one B2 and no officers)
	plan.green = green
	# (Nobody in command any more: he got away on an earlier try.)
	var led: bool = d.has("leader") and not d.get("leader_gone", false)
	var most := maxi(1, roundi(Game.prize_crew(d)) - 2 - (1 if led else 0))
	var heavies := func(post: Dictionary) -> int:      # (posts are made for two; "Guards the bridge" has one more)
		return mini(clampi(int(Game.prize_guards(d)) + int(post.n) - 2, 1, 1 if green else most), post.cells.size())
	var guards := 0
	var worth := 0.0
	for post in plan.posts:
		if post.get("guard", false):
			guards += heavies.call(post)
		else:
			worth += float(post.n)
	var left := maxi(2, roundi(Game.prize_crew(d)) - guards - (1 if led else 0))
	var each := float(left) / maxf(1.0, worth)
	var due := rng.randf()
	# (Any order but the ship's own, or the same end of her is always short.)
	var order := range(plan.posts.size())
	for i in range(order.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var o: int = order[i]
		order[i] = order[j]
		order[j] = o
	var n := 0
	for turn in 2:
		for i in order:
			var post: Dictionary = plan.posts[i]
			var guard: bool = post.get("guard", false)
			var taken := out.filter(func(e): return int(e.post) == i).map(func(e): return e.cell)
			var cells: Array = post.cells.filter(func(c): return not taken.has(c))
			for k in range(cells.size() - 1, 0, -1):
				var j := rng.randi_range(0, k)
				var tmp: Vector2i = cells[k]
				cells[k] = cells[j]
				cells[j] = tmp
			var count := 0
			if guard:
				count = 0 if turn > 0 else int(heavies.call(post))
			elif turn > 0:
				count = mini(left, mini(1, cells.size()))      # (whoever is still without a post)
			else:
				due += float(post.n) * each
				count = mini(mini(int(due), left), cells.size())
				due -= int(due)
			if not guard:
				left -= count
			for k in count:
				n += 1
				var officer: bool = guard or (k == 0 and turn == 0 and String(post.room) == "barracks")
				var nm: String = GARRISON_NAMES[2 if guard else (1 if officer else 0)] % (rng.randi_range(10, 99) if guard else rng.randi_range(100, 999))
				var dt := {"name": nm, "rank": "sergeant" if officer and not green else "private", "role": "", "droid": true, "uid": -1 - n}
				if guard:
					dt.model = "b2"   # a B2 guards the bridge
				elif not officer and String(plan.habit) != "full" and n % int({"capital": 7, "super": 5}.get(String(plan.size), 1000)) == 0:
					DroidKinds.become(dt, "commando")      # (the big ships carry a few)
				out.append({"t": dt, "army": -1, "cell": cells[k], "post": i, "guard": guard})
	DeckDroids.post(plan, d, rng, out)
	if not led:
		return out
	var who: Dictionary = d.get("leader", {})
	var is_droid: bool = who.get("droid", true)
	var lt := {"name": String(who.get("name", "Tactical droid")), "rank": "sergeant", "role": "", "droid": is_droid, "uid": -900, "leader": true}
	if not is_droid:
		lt.look = "officer"
	out.append({"t": lt, "army": -1, "cell": plan.leader, "post": -1, "leader": true})
	return out


## Puts both sides on the deck: your men by the gunship, theirs at their posts.
func _deck_setup(rep: Array, cis: Array) -> void:
	cols = int(deck.cols)
	rows = int(deck.rows)
	grid = deck.grid
	# (Tiles of something bigger, the operations table or the helm's desk: no
	# blast clears those.)
	for c in deck.cover:
		if String(deck.cover[c]) == "none":
			_fixed[c] = true
	_doors = ShipDeck.door_map(deck)
	doors = []
	for dd in deck.doors:
		doors.append({"cell": dd.cell, "state": "auto", "vault": false})
	# The deck's consoles, the helm and the strongboxes: used with Interact
	# (standing on them or next to them).
	for id in deck.poi:
		var at = deck.poi[id]
		if at is Vector2i:
			props.append({"kind": "poi", "poi": id, "cell": at, "used": false,
				"name": {"console": "Security console", "helm": "The helm", "data": "Ship's computer"}.get(id, "Strongbox")})
	leader_wait = int(deck.get("wait", 2)) + (1 if deck.get("green", false) or cis.any(func(e): return e.has("holds")) else 0)      # (he counts on that door)
	for p in rep:
		if p.army != -1 and not reserves.has(p.army):
			reserves[p.army] = []
	var cells: Array = deck.deploy.duplicate()
	cells.shuffle()
	# Nearest a door of the hangar first: nobody wants to start behind the shuttle.
	var gate := (Vector2(deck.exits[0]) + Vector2(deck.exits[-1])) / 2.0
	cells.sort_custom(func(x, y): return Vector2(x).distance_to(gate) < Vector2(y).distance_to(gate))
	var room := Game.prize_room(String(deck.get("size", "frigate")))
	var who := muster(rep, maxi(MAX_DEPLOY, int(Game.PRIZE_PARTY.get(String(deck.get("size", "frigate")), MAX_DEPLOY))), room)
	for i in who[0].size():
		if i >= cells.size():
			_hold_back(who[0][i])
			continue
		units.append(_make_unit(who[0][i].t, who[0][i].army, Game.REPUBLIC, cells[i]))
	for e in who[1]:
		_hold_back(e)
	for e in cis:
		var u := _make_unit(e.t, -1, Game.CIS, e.cell)
		u.post = int(e.get("post", -1))
		u.awake = false
		if e.has("holds"):
			DeckDroids.settle_in(u, e.holds)
		if e.get("guard", false):
			u.guard = true
			if not deck.get("green", false) and not Game.prize_small(prize):
				u.hp += 2
				u.max_hp = u.hp
				u.aim += 5
		if not e.get("leader", false):
			_droids_start += 1
		if e.get("leader", false):
			u.hp = int(LEADER_HP.get(String(deck.size), 7)) - (2 if deck.get("green", false) else 0)
			u.max_hp = u.hp
			u.move = 3
			u.aim = 50 if deck.get("green", false) else 60
			u.label = "★"
			u.color = Color("ffd166")
			leader = u
			leader_state = "wipe"
		if deck.get("green", false):
			u.aim -= int(GREEN_AIM.get(Game.difficulty, 5))
		units.append(u)


## Is this door standing open? Doors open for anyone next to them.
func door_open(i: int) -> bool:
	var d: Dictionary = doors[i]
	match String(d.state):
		"open":
			return true
		"locked":
			return false
	var c: Vector2i = d.cell
	for u in units:
		if u.hp > 0 and maxi(absi(u.cell.x - c.x), absi(u.cell.y - c.y)) <= 1:
			return true
	return false


## Walking distance from the nearest of `from` to every tile it can reach
## (other units don't block: this is for finding the way, not for moving).
func _walk_field(from: Array) -> Dictionary:
	return _step_field(from) if trench == null else _mud_field(from)


## ... with mud and climbing reckoned in: what it costs to get from each tile to
## the nearest of `from`, not the other way about.
func _mud_field(from: Array) -> Dictionary:
	var dist := {}
	var rings := []           # the tiles that lie n away, for the next few n: no step costs more
	for i in Trenches.MUD + Trenches.CLIMB + 1:
		rings.append([])
	for c in from:
		dist[c] = 0
		rings[0].append(c)
	var left := from.size()
	var far := 0
	while left > 0:
		var ring: Array = rings[far % rings.size()]
		rings[far % rings.size()] = []
		left -= ring.size()
		for c: Vector2i in ring:
			if int(dist[c]) < far:
				continue
			for d in DIRS4:
				var n: Vector2i = c + d
				var k: int = far + trench.cost(n, c)
				if int(dist.get(n, 999)) <= k or not in_bounds(n) or grid[n.x][n.y] != FLOOR or not can_step(n, c):
					continue
				dist[n] = k
				rings[k % rings.size()].append(n)
				left += 1
		far += 1
	return dist


## Steps from the nearest of `from`, whatever lies on the ground: how far a
## sound has to go.
func _step_field(from: Array) -> Dictionary:
	var dist := {}
	var queue := []
	for c in from:
		dist[c] = 0
		queue.append(c)
	var head := 0
	while head < queue.size():
		var c: Vector2i = queue[head]
		head += 1
		for d in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var n: Vector2i = c + d
			if dist.has(n) or not in_bounds(n) or grid[n.x][n.y] != FLOOR or not can_step(c, n):
				continue
			dist[n] = int(dist[c]) + 1
			queue.append(n)
	return dist


## A droid stands at its post until your men come close, are seen, or it is
## shot at. Then its whole post wakes with it.
func _awake(u: Dictionary) -> bool:
	if u.get("awake", false) or u.side != Game.CIS:
		return true
	var mine := alive(Game.REPUBLIC)
	if mine.is_empty():
		return false
	if ColdFight.on(self) and mission.looks_away(u):
		if not mine.any(func(m): return mission.catches(u, m.cell)):
			return false
		_wake_post(u)
		return true
	# (A man with Quiet Step gets three tiles from them before they notice.)
	for m in mine:
		if _perk(m, "rec_quiet") and _cheb(m.cell, u.cell) <= BattlePerks.QUIET and line_of_sight(m.cell, u.cell):
			_wake_post(u)
			return true
	mine = mine.filter(func(m): return not _perk(m, "rec_quiet"))
	if mine.is_empty():
		return false
	var from := []
	for m in mine:
		from.append(m.cell)
	if int(_step_field(from).get(u.cell, 999)) <= air.carry(WAKE_HEAR):
		_wake_post(u)
		return true
	for m in mine:
		if Vector2(m.cell).distance_to(Vector2(u.cell)) + Skills.quiet(m.t) <= (WAKE_SEE if not deck.is_empty() else air.notice(FIELD_SEE, m.cell)) and line_of_sight(m.cell, u.cell):
			_wake_post(u)
			return true
	return false


## Would this guard notice him on that tile when the droids' turn comes?
func notices(d: Dictionary, m: Dictionary, at: Vector2i) -> bool:
	if ColdFight.on(self) and mission.looks_away(d):
		return mission.catches(d, at)
	if _perk(m, "rec_quiet"):
		return _cheb(at, d.cell) <= BattlePerks.QUIET and line_of_sight(at, d.cell)
	return Vector2(at).distance_to(Vector2(d.cell)) + Skills.quiet(m.t) <= (WAKE_SEE if not deck.is_empty() else air.notice(FIELD_SEE, at)) and line_of_sight(at, d.cell) \
		or int(_step_field([at]).get(d.cell, 999)) <= air.carry(WAKE_HEAR)


var _spotted_at := -10000

func _wake_post(u: Dictionary) -> void:
	if u.side != Game.CIS or u.get("awake", false):
		return
	u.awake = true
	u.idle = false
	wits.woke(u)
	_bark(u, "spot", 1.0, 0.3)
	# (Once, if several groups notice at the same moment.)
	if deck.is_empty() and animate and view and in_sight(u) and Time.get_ticks_msec() - _spotted_at > 900:
		_spotted_at = Time.get_ticks_msec()
		view.call_out(u, "Spotted us")
	var post: int = int(u.get("post", -1))
	if post < 0:
		return
	for o in alive(Game.CIS):
		if int(o.get("post", -2)) == post:
			o.awake = true
			o.idle = false
			wits.woke(o)


## Do the droids stand at posts here (aboard a ship, and on missions where
## you come to them)?
func _posted() -> bool:
	return not deck.is_empty() or (mission != null and mission.guards)


## A shot wakes whoever it is aimed at; on open ground everyone near enough
## to either end of it hears it too.
func _shot_heard(u: Dictionary, target_: Dictionary) -> void:
	if sight != null and u.side == Game.REPUBLIC and alive(Game.CIS).any(func(o): return is_same(o, target_) \
			or o.get("awake", true) and Vector2(o.cell).distance_to(Vector2(u.cell)) <= air.carry(SHOT_HEARD) * 2.0):
		sight.hear_of(u)      # (whoever he shoots at knows where it came from)
	if not _posted():
		return
	_wake_post(target_)
	if ColdFight.on(self):
		mission.noise(u.cell)
	if not deck.is_empty():
		return
	for o in alive(Game.CIS):
		if not o.get("awake", false) and minf(Vector2(o.cell).distance_to(Vector2(target_.cell)), Vector2(o.cell).distance_to(Vector2(u.cell))) <= air.carry(SHOT_HEARD):
			_wake_post(o)
			wits.overheard(o)


## Something went off (or came down) on this tile: droids near it wake up.
func heard(_u: Dictionary, c: Vector2i) -> void:
	if not _posted() or ColdFight.on(self) and mission.noise(c):
		return
	for o in alive(Game.CIS):
		if not o.get("awake", false) and Vector2(o.cell).distance_to(Vector2(c)) <= air.carry(SHOT_HEARD) and (deck.is_empty() or line_of_sight(o.cell, c)):
			_wake_post(o)
			wits.overheard(o)


## What the goal pane shows ({}: nothing but clearing them out).
func goal_state() -> Dictionary:
	return mission.goal_state() if mission != null else {}


## Do you know how many of them there are? (If not, the goal pane says
## "Unknown".) On your own ground and ships, on a prize (her card counts them),
## with 25% intel on the world as on the landing screen, or once a terminal in
## the field has told you.
func foes_known() -> bool:
	if not deck.is_empty() or not boarding.is_empty() or planet_id == "ship" or counted:
		return true
	if mission != null and mission.area_clear() or _ending and fighters(Game.CIS).is_empty():
		return true          # (it has just been said that none are left)
	return Game.planets.has(planet_id) and Game.knows_ground(planet_id)


## Can your men see this unit right now? (Droids behind shut doors and round
## corners are not drawn; their leader is tracked by the gunship's scanner.)
func in_sight(u: Dictionary) -> bool:
	if u.side == Game.REPUBLIC or is_same(u, leader):
		return true
	if sight != null:
		return sight.in_sight(u)
	if deck.is_empty() or int(u.get("shown", -1)) >= round_no:
		return true
	for m in alive(Game.REPUBLIC):
		if Vector2(m.cell).distance_to(Vector2(u.cell)) <= SIGHT and line_of_sight(m.cell, u.cell):
			return true
	return false


## The quickest way from a to any of goals, as a list of tiles (without a).
## Your men block the way; their own don't.
func _route(a: Vector2i, goals: Array) -> Array:
	var prev := {a: a}
	var queue := [a]
	var head := 0
	var found := Vector2i(-1, -1)
	while head < queue.size() and found.x < 0:
		var c: Vector2i = queue[head]
		head += 1
		for d in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var n: Vector2i = c + d
			if prev.has(n) or not in_bounds(n) or grid[n.x][n.y] != FLOOR:
				continue
			var o := unit_at(n)
			if not o.is_empty() and o.side == Game.REPUBLIC:
				continue
			prev[n] = c
			if goals.has(n) and o.is_empty():
				found = n
				break
			queue.append(n)
	if found.x < 0:
		return []
	var path := [found]
	while prev[path[0]] != a:
		path.push_front(prev[path[0]])
	return path


## Rounds until the leader is away, if nobody stops him (0 = no way out).
func leader_eta() -> int:
	if leader.is_empty() or leader.hp <= 0 or not leader_state in ["wipe", "run", "pod", "cornered"]:
		return 0
	var pods: Array = deck.poi.get("pods", [])
	var steps := 0
	if not pods.has(leader.cell):
		var path := _route(leader.cell, pods)
		if path.is_empty():
			return 0
		steps = ceili(float(path.size()) / float(leader.move))
	return leader_wait + steps + 1 + pods_locked


## Their leader's move. Wipes the computers, then walks to the pods with his
## guards; one more round at the hatch and he's gone.
func _leader_turn() -> float:
	if leader.is_empty() or leader.hp <= 0 or leader_state in ["caught", "escaped"]:
		return 0.0
	var u := leader
	var name_: String = u.t.name
	var pods: Array = deck.poi.get("pods", [])
	if leader_state == "wipe":
		# A clone on the bridge ends the wiping early: time to go.
		leader_wait -= 1
		var seen := false
		for m in alive(Game.REPUBLIC):
			if Vector2(m.cell).distance_to(Vector2(u.cell)) <= WAKE_SEE and line_of_sight(m.cell, u.cell):
				seen = true
		if leader_wait > 0 and not seen:
			u.ap = 0
			return 0.0
		leader_wait = 0
		leader_state = "run"
		_log_msg("[color=#ff6060]%s left the bridge. Heading for the escape pods.[/color]" % name_)
		if animate:
			view.focus(u.cell, true)
		for g in alive(Game.CIS):
			if g.get("guard", false):
				g.awake = true
	if pods.has(u.cell):
		if pods_locked > 0:
			# The security lock: he has to override it at the hatch, round by round.
			leader_state = "pod"
			u.ap = 0
			pods_locked -= 1
			if pods_locked > 0:
				_log_msg("%s: overriding the pod lock. Left: %d round%s." % [name_, pods_locked, "" if pods_locked == 1 else "s"])
			else:
				_log_msg("[color=#ff6060]%s: pod open. Launch: next round.[/color]" % name_)
			return 0.0
		if leader_state == "pod":
			return _leader_escapes()
		leader_state = "pod"
		u.ap = 0
		_log_msg("[color=#ff6060]%s: in an escape pod. Launch: next round.[/color]" % name_)
		return 0.0
	var path := _route(u.cell, pods)
	if path.is_empty():
		# No way through your men: fight it out where he stands.
		if leader_state != "cornered":
			_log_msg("[color=#ffd166]%s: cut off from the pods[/color]" % name_)
		leader_state = "cornered"
		var t0: float = await ai_act(u)
		u.ap = 0
		return t0
	leader_state = "run"
	# As far as his legs carry him, stopping short of a tile someone is on.
	var stop := -1
	for i in mini(int(u.move), path.size()):
		if unit_at(path[i]).is_empty():
			stop = i
	var time := 0.0
	if stop >= 0:
		var walked: Array = path.slice(0, stop + 1)
		u.cell = walked[-1]
		if animate:
			time = view.move_unit(u, walked)
	u.ap = 0
	if pods.has(u.cell):
		leader_state = "pod"
		if pods_locked > 0:
			_log_msg("[color=#ffd166]%s: at the locked pods. Override: %d round%s.[/color]" % [name_, pods_locked, "" if pods_locked == 1 else "s"])
		else:
			_log_msg("[color=#ff6060]%s: in an escape pod. Launch: next round.[/color]" % name_)
	return time


func _leader_escapes() -> float:
	var u := leader
	leader_state = "escaped"
	leader_round = round_no
	u.hp = 0
	u.escaped = true
	_log_msg("[color=#ff6060]Escaped by pod: %s[/color]" % u.t.name)
	if animate:
		return view.escape(u)
	return 0.0


func _leader_caught(text: String) -> void:
	if leader_state == "caught":
		return
	leader_state = "caught"
	leader_round = round_no
	var droid: bool = leader.t.get("droid", false)
	_log_msg("[color=#7dff9a]%s %s[/color]" % [text, "destroyed. Memory core recovered." if droid else "captured alive"])
	if animate:
		Sfx.play("goal_done")


## A guard keeps close to the leader on the way to the pods, and shoots
## whatever it can from there.
func _guard_act(u: Dictionary) -> float:
	wits.look(u)
	var foes := alive(Game.REPUBLIC)
	if foes.is_empty() or leader.is_empty() or leader.hp <= 0:
		return await ai_act(u)
	var best := _best_target(u, foes)
	if best.chance >= 55:
		return shoot(u, best.target)
	var options := reachable(u)
	var best_cell: Vector2i = u.cell
	var best_score := -Vector2(u.cell).distance_to(Vector2(leader.cell)) * 3.0
	for c in options:
		var old: Vector2i = u.cell
		u.cell = c
		var shot := _best_target(u, foes)
		u.cell = old
		var score: float = -Vector2(c).distance_to(Vector2(leader.cell)) * 3.0 + float(shot.chance) * 0.3
		if (deck.poi.get("pods", []) as Array).has(c):
			score -= 20.0   # leave the hatches for the boss
		if score > best_score:
			best_score = score
			best_cell = c
	_los_on = false
	var time := 0.0
	if best_cell != u.cell:
		time += move_unit(u, best_cell)
		if perks.one_action(u) and int(u.ap) <= 0:
			return time
	var after := _best_target(u, foes)
	if after.chance > 0:
		if animate and time > 0:
			await get_tree().create_timer(time).timeout
		time = shoot(u, after.target)
	else:
		u.ap = 0
	return time


## One of your men ends a move on something worth standing on.
func _stepped_on(u: Dictionary) -> float:
	if u.side != Game.REPUBLIC or u.hp <= 0:
		return 0.0
	for id in deck.poi:
		var at = deck.poi[id]
		if not (at is Vector2i) or at != u.cell or _poi_done.has(id):
			continue
		return _use_poi(u, id)
	return 0.0


## A clone uses a console, the helm or a strongbox aboard their ship.
func _use_poi(u: Dictionary, id: String) -> float:
	# (On their own your men take the droideka's shield first: it is in the way.)
	var drains: bool = id == "drain" or id == "console" and not animate and not aboard.shielded().is_empty()
	if id == "drain":
		id = "console"
	# (Whoever walks onto the computer's mark on his own copies the records.)
	var asks := "track" if id == "track" or prize.get("records", false) else "records"
	if id in ["records", "track"]:
		id = "data"
	if _poi_done.has(id):
		return 0.0
	_poi_done[id] = true
	for p in props:
		if String(p.get("poi", "")) == id:
			p.used = true
	if animate and view:
		view.poi_used(id)
	if drains:
		console_used = true
		aboard.drain(u.t.name)
		if animate:
			Sfx.play("hack_done")
	elif id == "console":
		var role := String(u.t.get("role", "")).to_lower()
		var tech: bool = "comms" in role or bool(u.get("slicer", false))
		pods_locked = POD_LOCK_TECH if tech else POD_LOCK
		console_used = true
		_log_msg("[color=#7dff9a]%s locked the escape pods. Override: %d rounds.[/color]%s" % [u.t.name, pods_locked, " A specialist's touch." if tech else ""])
		if animate:
			Sfx.play("hack_done")
	elif id == "data":
		data_used = asks
		if asks == "track":
			for o in alive(Game.CIS):
				o.shown = maxi(int(o.get("shown", -1)), round_no + TRACK_ROUNDS - 1)
			_log_msg("[color=#7dff9a]%s opened the ship's computer. All droids visible: %d rounds.[/color]" % [u.t.name, TRACK_ROUNDS])
		else:
			_log_msg("[color=#7dff9a]%s copied the ship's records. Credits: +%d. Intel: +%d%%.[/color]" % [u.t.name, Game.PRIZE_RECORDS.credits, Game.PRIZE_RECORDS.intel])
	elif id == "helm":
		return _take_helm(u)
	elif String(id).begins_with("loot"):
		loot_found += 1
		_log_msg("[color=#7dff9a]%s opened a strongbox. Loot secured.[/color]" % u.t.name)
	return 0.0


## A clone at the helm: the droid control signal is cut, every droid aboard
## drops, and whoever was leading them has nowhere left to go.
func _take_helm(u: Dictionary) -> float:
	helm_taken = true
	_log_msg("[color=#7dff9a]%s took the helm. All droids shut down.[/color]" % u.t.name)
	var time := 0.0
	for o in alive(Game.CIS):
		if is_same(o, leader):
			continue
		o.hp = 0
		if animate and view:
			view.die(o)
			time = 1.2
	if not leader.is_empty() and leader.hp > 0 and leader_state != "escaped":
		leader.hp = 0
		_leader_caught("%s has no way out" % leader.t.name)
		if animate and view:
			view.die(leader)
	return time


## Give it up and get back to the shuttle (she stays on the deck). Whoever is
## standing gets out; a leader already in binders comes along.
func _on_withdraw() -> void:
	if busy or not player_turn or _ending or ColdFight.on(self):
		return
	if deck.is_empty():
		if mission != null and mission.can_leave():
			# They go without the man in the cell: the mission is lost.
			mission.leaving = true
			_check_end()
		return
	withdrew = true
	_ending = true
	busy = true
	_log_msg("[color=#ffd166]Withdrawing to the shuttle[/color]")
	_finish(Game.CIS)


## Where your men head when nobody is shooting at them (auto-resolve).
func _objectives() -> Array:
	var out := []
	if not console_used and deck.poi.has("console") and leader_state in ["wipe", "run", "pod", "cornered"]:
		out.append(deck.poi.console)
	if not helm_taken and deck.poi.has("helm"):
		out.append(deck.poi.helm)
	# He's running: somebody get to the pod bay door.
	if leader_state in ["run", "pod"] and deck.has("pod_door"):
		out.append(deck.pod_door)
	return out


## The optional steps aboard a prize. (Locking the pods is how you catch him,
## not a goal: that one is on the console and in Vale's lines.)
func prize_steps() -> Array:
	var out := []
	if not leader.is_empty() and leader_state != "escaped":
		out.append(Mission.optional("Capture %s" % Mission._short(leader.t.name), leader_state == "caught"))
	if deck.poi.has("data"):
		out.append(Mission.optional("Search ship's computer", data_used != ""))
	if deck.poi.has("helm"):
		out.append(Mission.optional("Take helm", helm_taken))
	return out


## The goal pane during a boarding: where their leader is.
func _prize_lines() -> Array:
	var out := []
	if not leader.is_empty():
		var nm := Mission._short(leader.t.name)
		var eta := leader_eta()
		match leader_state:
			"wipe":
				out.append("[color=#ffd166]%s:[/color] wiping computers, %s" % [nm, Mission._rounds(leader_wait)])
			"run":
				out.append("[color=#ff6060]%s: running to the pods%s[/color]" % [nm, ", " + Mission._rounds(eta) if eta > 0 else ""])
			"pod":
				out.append("[color=#ff6060]%s: at the pods%s[/color]" % [nm, ", locked %s" % Mission._rounds(pods_locked) if pods_locked > 0 else ". Launch: next round"])
			"cornered":
				out.append("[color=#ffd166]%s: cut off from the pods[/color]" % nm)
			"escaped":
				out.append("[color=#8796ab]Escaped: %s[/color]" % nm)
	if pods_locked > 0 and leader_state != "pod":
		out.append("[color=#6fd0ff]Escape pods: locked, %s[/color]" % Mission._rounds(pods_locked))
	return out


## Your first boarding is yours to fight: the computer doesn't take it over
## (no auto-resolve).
func by_hand() -> bool:
	return not deck.is_empty() and Game.must_board(prize)


## How the boarding ended, for the campaign: was the ship taken, what became
## of their leader, and what was picked up on the way.
func prize_result() -> Dictionary:
	var standing := not alive(Game.REPUBLIC).is_empty()
	var taken: bool = standing and not withdrew and alive(Game.CIS).is_empty()
	var who := "aboard"
	if leader_state == "escaped":
		who = "escaped"
	elif leader_state == "caught" and standing:
		who = "caught"
	var droids := 0
	for u in alive(Game.CIS):
		if not is_same(u, leader):
			droids += 1
	return {"taken": taken, "leader": who, "loot": loot_found if standing else 0, "helm": helm_taken, "console": console_used,
		"records": data_used == "records" and standing,
		"withdrew": withdrew, "rounds": round_no, "hurt": int(_bled.hurt), "dead": int(_bled.dead), "left": float(droids) / float(maxi(1, _droids_start))}


# ================================================================ tutorial hints

## [event that moves it on, text, soft]. A soft hint also moves on when the
## turn ends (so nobody is stuck on it). The action bar is taught here.
## The controls, one box at a time, on the first turn you ever play: [what moves
## it on, the words, is it one an ended turn may skip].
const HINTS := [
	["move", "Click a blue tile: move, 1 action left\nYellow tile: move, turn over\nNext clone: Tab\nCamera: WASD, Q and E", false],
	["shoot", "Click a droid, or 1: aim\n1 again: fire", false],
	["overwatch", "2: overwatch. Shoots the first droid in the cone", true],
	["interact", "Storeroom: locked. Chime at the door, 3: open", true],
	["util", "4: class ability\nBell: RPS-6. Riflemen: thermal detonator", true],
	["end", "End turn: bottom right\nRed cones: droids on overwatch", false],
]
const TAUGHT := "user://ui.cfg"           # ... and that you have played it, in whatever campaign
static var _taught := -1                  # 1: you have, 0: not yet, -1: not looked up


## Is this the first turn of a fight this player has ever had? The controls are
## on the screen for it, and never again (the help library has them).
func teaching() -> bool:
	if _taught < 0:
		var prefs := ConfigFile.new()
		_taught = int(prefs.load(TAUGHT) == OK and bool(prefs.get_value("battle", "first_turn", false)))
	return tutorial and _taught == 0 and round_no <= 1


func _taught_it() -> void:
	if not teaching():
		return
	_taught = 1
	var prefs := ConfigFile.new()
	prefs.load(TAUGHT)
	prefs.set_value("battle", "first_turn", true)
	prefs.save(TAUGHT)
	_hint_next()


func _hint_next() -> void:
	if not _down_tip.is_empty():
		return                   # (first things first)
	if not teaching() or _tutorial_step >= HINTS.size():
		hud.lesson("")
		return
	if String(HINTS[_tutorial_step][0]) == "interact" and not alive(Game.REPUBLIC).any(func(u): return u.get("slicer", false)):
		_tutorial_step += 1      # (Chime stayed aboard: nobody here can open that lock)
	var words := String(HINTS[_tutorial_step][1])
	if String(HINTS[_tutorial_step][0]) == "util" and not perks.packed:
		words = "4: class ability\nCider: medkit. Bell: RPS-6. Riflemen: thermal detonator"   # (a campaign from before v0.164)
	hud.lesson(words)


func _hint_event(kind: String) -> void:
	if not teaching() or _tutorial_step >= HINTS.size():
		return
	var h: Array = HINTS[_tutorial_step]
	if String(h[0]) == kind or (kind == "end" and bool(h[2])):
		_tutorial_step += 1
		# Several soft hints in a row: an ended turn skips them all.
		while kind == "end" and _tutorial_step < HINTS.size() and bool(HINTS[_tutorial_step][2]):
			_tutorial_step += 1
		if kind == "end" and _tutorial_step < HINTS.size() and String(HINTS[_tutorial_step][0]) == "end":
			_tutorial_step += 1
		_hint_next()


# ================================================================ input

func _input(event: InputEvent) -> void:
	if _landing_cover != null and _landing_cover.is_visible_in_tree() and view.landing() and not view.rising() and _landing_hold.feed(event):
		get_viewport().set_input_as_handled()


func _gui_input(event: InputEvent) -> void:
	if view.aim.cinematic():
		# A click ends the kill shot.
		if event is InputEventMouseButton and event.pressed:
			view.aim.skip()
			accept_event()
		return
	if view.camera_input(event):
		accept_event()
		return
	if event is InputEventMouseMotion:
		var c := view.screen_to_cell(event.position)
		if not selected.is_empty() and (mode == "overwatch" or mode == "util" and String(Abilities.info(String(selected.get("util", ""))).get("target", "")) == "cone"):
			var g := view.screen_to_grid(event.position)
			var a := (g - Vector2(selected.cell)).angle()
			if g.distance_to(Vector2(selected.cell)) > 0.3 and absf(angle_difference(a, ow_angle)) > 0.01:
				ow_angle = a
				hover_cell = c
				_refresh_ui()
				return
		if mode in ["move", "shoot"]:
			c = _hull(c, true)
		if c != hover_cell:
			hover_cell = c
			_refresh_ui()
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_RIGHT:
			if mode != "move":
				cancel_mode()
			else:
				selected = {}
			_refresh_ui()
		elif event.button_index == MOUSE_BUTTON_LEFT:
			_click(view.screen_to_cell(event.position))


## A tank fills a dozen tiles, and any of them is the tank to the mouse: the
## tile it counts as standing on. core: the same for the shield projector.
func _hull(c: Vector2i, core := false) -> Vector2i:
	if mission != null:
		if core and not mission.core.is_empty() and int(mission.core.hp) > 0 and (mission.map.core as Rect2i).has_point(c):
			return mission.core.cell
		for t in mission.tanks + ([mission.armour] if not mission.armour.is_empty() else []):
			if int(t.hp) > 0 and (t.rect as Rect2i).has_point(c):
				return t.cell
	return c


func _click(c: Vector2i) -> void:
	if busy or not player_turn or not in_bounds(c):
		return
	var u := unit_at(c)
	if u.is_empty():
		u = unit_at(_hull(c, true))
	match mode:
		"strike":
			_call_strike(c)
			return
		"overwatch":
			if not selected.is_empty():
				_hint_event("overwatch")
				_do(overwatch(selected, ow_angle))
			return
		"util":
			_click_util(c, u)
			return
		"shoot":
			if not u.is_empty() and u.side == Game.CIS and in_sight(u):
				if is_same(u, target):
					fire()
				elif shot_info(selected, u).ok:
					target = u
					_pick_sound()
					_refresh_ui()
			elif not u.is_empty() and u.side == Game.REPUBLIC:
				select(u)
			return
	# Move mode.
	if not u.is_empty() and u.side == Game.REPUBLIC:
		select(u)
		return
	if not can_act(selected):
		return
	if not u.is_empty() and u.side == Game.CIS and int(selected.ap) > 0:
		# Clicking a droid lines up the shot (it doesn't fire yet).
		if in_sight(u) and shot_info(selected, u).ok:
			begin_shoot(u)
		return
	if selected.get("turret", false):
		return
	if reachable(selected).has(c):
		_hint_event("move")
		if randf() < 0.75:
			view.grunt(selected, "go")
		_do(move_unit(selected, c))


func _click_util(c: Vector2i, u: Dictionary) -> void:
	if selected.is_empty():
		return
	var kind := String(Abilities.info(String(selected.get("util", ""))).get("target", ""))
	match kind:
		"zone", "line", "tile":
			if util_cell_ok(selected, c):
				_do(use_util(selected, c))
			return
		"cone":
			if perks.cone_ok(selected, String(selected.util), ow_angle):
				_do(use_util(selected, ow_angle))
			return
		"all":
			if util_targets(selected).any(func(f): return f.cell == c):
				_do(use_util(selected))
			return
		"down":
			for m in util_targets(selected):
				if m.cell == c:
					u = m
	if u.is_empty():
		return
	if util_targets(selected).has(u):
		if is_same(u, target):
			fire()
		else:
			target = u
			_pick_sound()
			_refresh_ui()
	elif u.side == Game.REPUBLIC and kind == "enemy":
		select(u)


## After an action: back to moving, then play it out.
func _do(t: float) -> void:
	if t < 0.0:
		return
	_tell_felled(t)
	mode = "move"
	target = {}
	_play_then_continue(t)


## A man or a target is picked out.
func _pick_sound() -> void:
	Sfx.play("select_man")


func select(u: Dictionary) -> void:
	if u.get("holding", false):
		# (Not under your orders: _place_pod.)
		if view and player_turn:
			view.grunt(u, "ready")
			view.call_out(u, "Holding position")
		return
	if view and player_turn and not is_same(u, selected):
		view.grunt(u, "ready")      # "Sir?" without the words
		if Sfx.stream("select_man") != null:
			_pick_sound()
	selected = u
	mode = "move"
	target = {}
	_hint_event("select")
	if not deck.is_empty() or mission != null:
		view.focus(u.cell)
	_refresh_ui()


func _select_next() -> void:
	var mine := alive(Game.REPUBLIC).filter(func(m): return can_act(m))
	if mine.is_empty():
		return
	var i := mine.find(selected)
	select(mine[(i + 1) % mine.size()])


func cancel_mode() -> void:
	mode = "move"
	target = {}
	if hud:
		hud.close_menu()
	_refresh_ui()


# ---------------------------------------------------------------- the bar's buttons

## The droids he could shoot right now, best odds first.
func shootable(u: Dictionary) -> Array:
	if u.is_empty() or int(u.ap) <= 0:
		return []
	var out := []
	for f in alive(Game.CIS if u.side == Game.REPUBLIC else Game.REPUBLIC):
		if in_sight(f) and shot_info(u, f).ok:
			out.append(f)
	out.sort_custom(func(a, b): return hit_chance(u, a) > hit_chance(u, b))
	return out


## Shoot (1): line up the best shot, or the droid given.
func begin_shoot(t := {}) -> void:
	if busy or not player_turn or selected.is_empty():
		return
	var list := shootable(selected)
	if list.is_empty():
		return
	mode = "shoot"
	target = t if not t.is_empty() and list.has(t) else list[0]
	Sfx.play("ui_click")
	if not deck.is_empty():
		view.focus(target.cell)
	_refresh_ui()


## FIRE (or a second click on the target): shoot, or use the utility on it.
func fire() -> void:
	if busy or not player_turn or selected.is_empty() or target.is_empty():
		return
	if mode == "shoot":
		_hint_event("shoot")
		_do(shoot(selected, target))
	elif mode == "util":
		_do(use_util(selected, target))


## Tab in shoot mode: the next droid in reach.
func next_target(step := 1) -> void:
	var list: Array = shootable(selected) if mode == "shoot" else util_targets(selected)
	if list.is_empty():
		return
	var i := list.find(target)
	target = list[(i + step + list.size()) % list.size()]
	if not deck.is_empty():
		view.focus(target.cell)
	_pick_sound()
	_refresh_ui()


## Overwatch (2): the cone follows the mouse; a click (or Enter) sets it.
func begin_overwatch() -> void:
	if busy or not player_turn or selected.is_empty() or not can_overwatch(selected):
		return
	if mode == "overwatch":
		_hint_event("overwatch")
		_do(overwatch(selected, ow_angle))
		return
	mode = "overwatch"
	target = {}
	ow_angle = ow_default(selected)
	Sfx.play("ui_click")
	_refresh_ui()


## Interact (3): one thing in reach is used at once; several open a menu.
func begin_interact() -> void:
	if busy or not player_turn or selected.is_empty():
		return
	var opts := interactions(selected)
	if opts.is_empty():
		return
	var usable := opts.filter(func(o): return o.ok and int(selected.ap) >= int(o.cost))
	if opts.size() == 1 and usable.size() == 1 and opts[0].kind in ["door", "down"]:
		do_interact(opts[0])
		return
	mode = "interact"
	target = {}
	hud.open_menu(opts, int(selected.ap))
	_refresh_ui()


func do_interact(opt: Dictionary) -> void:
	if busy or selected.is_empty():
		return
	hud.close_menu()
	_do(interact(selected, opt))
	if mode == "interact":
		mode = "move"


## His own buttons (4, 5, 6): the ones for himself happen at once, the rest
## are aimed.
func begin_util(slot := 0) -> void:
	if busy or not player_turn or selected.is_empty():
		return
	var ids := perks.abils(selected)
	if slot >= ids.size() or not util_state(selected, ids[slot]).ok:
		return
	selected.util = ids[slot]
	var kind := String(Abilities.info(String(selected.util)).get("target", ""))
	if kind == "self":
		var t := use_util(selected)
		if String(selected.util) in ["sprint", "rungun", "loud"]:
			Sfx.play("ui_click")
			_refresh_ui()
			return
		_do(t)
		return
	mode = "util"
	target = {}
	if kind == "cone":
		ow_angle = ow_default(selected)
	if kind in ["ally", "near", "enemy", "down"]:
		var list := util_targets(selected)
		if not list.is_empty():
			target = list[0]
	Sfx.play("ui_click")
	_refresh_ui()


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
	radio.check()
	rockets.check()
	if not selected.is_empty() and not can_act(selected):
		selected = {}
		# Hand over to the next clone who can still act.
		for u in alive(Game.REPUBLIC):
			if can_act(u):
				selected = u
				break
	if alive(Game.REPUBLIC).all(func(u): return not can_act(u)) and not (mission != null and mission.asks()):
		_enemy_turn()


## Talk or Listen, on the set in the trench (RidgeFight).
func radio_pick(what: String) -> void:
	if not RidgeFight.on(self) or not player_turn or busy or not mission.decide(what):
		return
	cancel_mode()
	if not can_act(selected):
		for u in mission.listeners() + alive(Game.REPUBLIC):
			if can_act(u):
				select(u)
				break
	_refresh_ui()
	if alive(Game.REPUBLIC).all(func(u): return not can_act(u)):
		_after_action()            # (everybody else is done: the turn is over)


func _unhandled_key_input(event: InputEvent) -> void:
	if not visible or not event.pressed or not event is InputEventKey:
		return
	if view.landing():
		if view.rising() and not event.echo:
			view.skip_landing()
		get_viewport().set_input_as_handled()      # (nothing else happens until they are down)
		return
	if view.aim.cinematic():
		if not event.echo:
			view.aim.skip()
		get_viewport().set_input_as_handled()
		return
	var k: int = event.keycode
	var free := player_turn and not busy
	match k:
		KEY_TAB:
			if free and mode in ["shoot", "util"] and not target.is_empty():
				next_target(-1 if event.shift_pressed else 1)
			elif free:
				_select_next()
		KEY_1:
			if free and mode == "shoot":
				fire()              # 1 lines it up, 1 again fires
			elif free:
				begin_shoot()
		KEY_2:
			if free:
				begin_overwatch()
		KEY_3:
			if free:
				begin_interact()
		KEY_4, KEY_5, KEY_6, KEY_7, KEY_8, KEY_9:
			var ids := perks.abils(selected)
			if free and mode == "util" and ids.find(selected.util) == k - KEY_4:
				hud._go_pressed()      # the same key again does it
			elif free:
				if mode != "move":
					cancel_mode()
				begin_util(k - KEY_4)
		KEY_L when not RidgeFight.on(self):
			hud.show_log(not hud.log_up())
		KEY_T, KEY_L:
			if not free or not RidgeFight.on(self):
				return
			radio_pick("talk" if k == KEY_T else "listen")
		KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
			if free and mode == "util":
				hud._go_pressed()
			elif free and mode == "shoot":
				fire()
			elif free and mode == "overwatch":
				begin_overwatch()
		KEY_ESCAPE:
			if hud.log_up():
				hud.show_log(false)
			elif mode != "move" and free:
				cancel_mode()
			else:
				pause_requested.emit()
		KEY_F:
			if not deck.is_empty() and not leader.is_empty() and leader.hp > 0:
				# F: find their leader (the gunship's scanner keeps track of him).
				view.focus(leader.cell, true)
			else:
				return
		_:
			return
	get_viewport().set_input_as_handled()


# ================================================================ UI

func _build_ui() -> void:
	hud = BattleHud.new()
	hud.battle = self
	add_child(hud)


func _log_msg(text: String) -> void:
	_log_lines.append(text)
	if _log_lines.size() > 60:
		_log_lines.pop_front()
	if hud:
		hud.say(text, _log_lines)


func _refresh_ui() -> void:
	if hud == null:
		return
	_bleed_sweep()
	_down_tip_over()
	chain.check()
	var can_act := player_turn and not busy
	hud.refresh()
	if view and visible:
		view.draw_overlay(_overlay(can_act))
		if mission != null:
			view.set_goals(mission.marks())
		for u in units:
			if u.hp > 0:
				view.update_unit(u, is_same(u, selected))
			elif u.has("down"):
				view.update_down(u)
		if not doors.is_empty():
			var open := []
			var states := []
			for i in doors.size():
				open.append(door_open(i))
				states.append(String(doors[i].state))
			view.set_doors(open, states)
		if not deck.is_empty():
			view.set_pods_locked(pods_locked > 0)
			for u in units:
				if u.hp > 0 and u.side == Game.CIS:
					view.set_seen(u, in_sight(u))
		_aim_sync()


## The aim view follows the mode: with a shot lined up the trooper aims and
## the camera sits over his shoulder; anything else sends it home.
func _aim_sync() -> void:
	if not animate:
		return
	if mode == "shoot" and player_turn and not busy and not selected.is_empty() and not target.is_empty() \
			and int(target.hp) > 0 and int(selected.hp) > 0 and (not selected.get("turret", false) or selected.get("tank", false)):
		view.aim.aim(selected, target, grid)
	else:
		view.aim.release()


## Everything the 3D overlay shows this moment (see BattleView.draw_overlay).
func _overlay(can_act: bool) -> Dictionary:
	var o := {"hover": hover_cell if can_act else Vector2i(-1, -1), "cones": [], "moves": {}, "move": 0,
		"path": [], "shields": {}, "trip": [], "aim": [], "zone": [], "zone_col": "orange", "danger": [], "marks": [], "picks": []}
	var me := selected
	var active := can_act and self.can_act(me)
	noticed_by = 0
	cut_at = 0
	tile_says = []
	# Every cone on the field, yours blue, theirs red.
	for w in units:
		if w.hp > 0 and not (w.ow as Dictionary).is_empty() and not w.ow.has("only") and (w.side == Game.REPUBLIC or in_sight(w)):
			var cd := _cone_draw(w, w.ow, w.side == Game.REPUBLIC, false)
			# Your own men's cones stay in the background until you point at
			# the man or set another: six of them at once hid the ground.
			cd.quiet = w.side == Game.REPUBLIC and hover_cell != w.cell and mode != "overwatch"
			o.cones.append(cd)
	if ColdFight.on(self):
		o.cones.append_array(mission.sight_cones())
	if incoming.x >= 0:
		o.danger = strike_cells(incoming)
	if mission != null:
		for sh in mission.incoming():
			o.danger = o.danger + strike_cells(sh.cell)
	o.danger = o.danger + rockets.red()
	if not active:
		return o
	match mode:
		"move":
			if not me.get("turret", false):
				o.moves = reachable(me)
				o.move = steps_to_spare(me, o.moves)
				tile_says = _tile_says(me, o.moves, hover_cell)
				if o.moves.has(hover_cell):
					o.path = path_to(me, hover_cell)
					o.shields = _shields(hover_cell)
					var foes := watchers_of(me).filter(func(w): return in_sight(w))
					for c in o.path:
						for w in foes:
							if in_cone(w, c):
								o.trip.append(c)
								break
					# Guards who don't know he's here, but would from there.
					o.notice = []
					if _posted() and not o.path.is_empty():
						for d in alive(Game.CIS):
							if d.get("idle", false) and in_sight(d) and notices(d, me, hover_cell):
								o.notice.append(d.cell)
						noticed_by = o.notice.size()
					# A sword that could be on him there before he moves again.
					if not deck.is_empty() and not o.path.is_empty() and not ColdFight.on(self):
						o.notice = aboard.in_reach(hover_cell, me)
						cut_at = o.notice.size()
			var hh := unit_at(hover_cell)
			if not hh.is_empty() and hh.side == Game.CIS and in_sight(hh) and int(me.ap) > 0:
				o.aim = [me.cell, hh.cell]
		"shoot":
			if not target.is_empty():
				o.aim = [me.cell, target.cell]
				o.picks = [target.cell]
		"overwatch":
			o.cones.append(_cone_draw(me, cone_for(me, ow_angle), true, true))
		"util":
			var kind := String(Abilities.info(String(me.util)).get("target", ""))
			var info := perks.ability(me, String(me.util))
			if kind == "cone":
				o.cones.append(_cone_draw(me, perks.cone_of(me, String(me.util), ow_angle), true, true))
				if String(me.util) == "sweep":
					o.picks = perks.swept(me, ow_angle).map(func(f): return f.cell)
			elif kind in ["zone", "line", "tile"]:
				if util_cell_ok(me, hover_cell):
					o.zone = util_cells(me, hover_cell)
				if kind != "line" and float(info.range) < 30.0:
					o.ring = [me.cell, float(info.range)]
				# Orange hurts whoever is in it; blue doesn't.
				o.zone_col = "orange" if kind == "zone" and info.has("dmg") else "blue"
			else:
				for x in util_targets(me):
					o.marks.append(x.cell)
				if not target.is_empty():
					o.picks = [target.cell]
					if kind == "enemy":
						o.aim = [me.cell, target.cell]
		"strike":
			if in_bounds(hover_cell):
				o.zone = strike_cells(hover_cell)
	return o


## A cone for the overlay: where it is and which tiles it covers.
func _cone_draw(w: Dictionary, ow: Dictionary, ours: bool, preview: bool) -> Dictionary:
	var tiles := []
	var fake := w.duplicate()
	fake.ow = ow
	var r := ceili(float(ow.range))
	for x in range(w.cell.x - r, w.cell.x + r + 1):
		for y in range(w.cell.y - r, w.cell.y + r + 1):
			var c := Vector2i(x, y)
			if in_bounds(c) and in_cone(fake, c):
				tiles.append(c)
	return {"uid": w.t.uid, "cell": w.cell, "dir": ow.dir, "half": ow.half, "range": ow.range, "ours": ours, "preview": preview, "tiles": tiles}


## The cover a tile would give, side by side: {direction: 20/30/40}.
func _shields(c: Vector2i) -> Dictionary:
	var out := {}
	for d in DIRS4:
		var k := cover_at(c + d)
		if k > 0:
			out[d] = k
	if trench != null:
		for d in trench.lips(c) if trench.has(c) else (DIRS4 if trench.dents.has(c) else []):
			out[d] = maxi(int(out.get(d, 0)), Trenches.COVER if trench.has(c) else Trenches.DENT_COVER)
	return out


## What there is to know about a tile he points at, "Label: value" (UnitTags):
## what going there costs him, and what kind of ground it is. moves: reachable().
func _tile_says(u: Dictionary, moves: Dictionary, c: Vector2i) -> Array:
	var out := []
	if trench == null or not in_bounds(c):
		return out
	if moves.has(c):
		out.append("Move: %d of %d" % [int(moves[c]), _legs_left(u)])
	if trench.has(c):
		out.append("Trench: cover %d" % Trenches.COVER)
	elif trench.dents.has(c):
		out.append("Shell hole: cover %d" % Trenches.DENT_COVER)
	if trench.mud.has(c):
		out.append("Mud: %d per tile" % Trenches.MUD)
	return out


## OW / MARKED / STUNNED / SHIELD for a unit.
func _status_text(u: Dictionary) -> String:
	var bits := []
	if int(u.get("strides", 0)) > 0 and not busy:
		bits.append("%d step%s left" % [int(u.strides), "" if int(u.strides) == 1 else "s"])
	if not (u.get("ow", {}) as Dictionary).is_empty() and (view == null or not view.fans.waits(u.t.uid)):
		bits.append("on overwatch")
	if rockets.aims(u):
		bits.append("rocket ready")
	if int(u.get("marked", 0)) > 0:
		bits.append("marked")
	if int(u.get("stunned", 0)) > 0:
		bits.append("stunned")
	if u.get("shield", false):
		bits.append("shield up")
	if u.get("hunker", false):
		bits.append("hunkered down")
	if u.get("pinned", false):
		bits.append("pinned down")
	if perks.one_action(u):
		bits.append("1 action")
	if u.get("untouch", false):
		bits.append("untouchable")
	if perks.winged(u, u.cell):
		bits.append("wingman")
	if int(u.get("ward", 0)) > 0:
		bits.append("shield %d" % int(u.ward))
	if perks.in_smoke(u.cell):
		bits.append("in smoke")
	if perks.charges.any(func(c): return is_same(c.on, u)):
		bits.append("charge on it")
	return "" if bits.is_empty() else " · " + ", ".join(bits)


## The optional steps on a field without a mission of its own (the outpost).
func compound_steps() -> Array:
	var out := []
	for p in props:
		if p.kind == "terminal":
			out.append(Mission.optional("Slice computer core" if p.term == "core" else "Slice terminal", p.used))
	if doors.any(func(d): return d.vault):
		out.append(Mission.optional("Open vault" if _vault_open() else "Open vault (Signaller)", _vault_open()))
	if _vault_open():
		for p in props:
			if p.kind == "captive":
				out.append(Mission.optional("Free prisoner", p.used))
	return out


func _compound_lines() -> Array:
	var out := []
	if units.any(func(u): return u.hp > 0 and u.get("turret", false) and u.side == Game.CIS):
		out.append("[color=#ff8a6a]Enemy turret active[/color]")
	return out


func _vault_open() -> bool:
	return doors.any(func(d): return d.vault and d.state != "locked")
