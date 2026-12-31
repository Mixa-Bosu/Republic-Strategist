class_name Contacts
extends RefCounted
## The other regiments' commanders and what they think of you.
## Chime puts them on for you at the regiment channels (regiment_office.gd);
## the jobs are in contact_jobs.gd, what everybody says in contact_lines.gd.
##
## How it goes for each regiment:
##   the first fight beside them (beside.gd) opens the channel: meet()
##   every few turns their commander has something for you: offer(reg)
##     command   a fight he wants YOU to lead (row() is its Beside.FIGHTS row)
##     borrow    he takes some of your men for some turns: lend(), then _home()
##     transfer  a corporal of his wants to join you. Scarce
##     favour    he has stopped calling, and he's in trouble. Go anyway
##     joint     from Brothers on, once: a mission of several jobs with them
##   what you do about it moves `rel`, and every step up the ladder (STEPS)
##   gives you something (_reached)
##
## State: Game.contacts = {"v": 1, "<reg>": {...}, "out": [men lent], "aid": reg,
## "next_call": turn}. A regiment's own: rel, best (the highest step reached),
## next (turn from which he may call), offer, n (offers so far), last (job ids),
## moved (corporals over), next_move, aid_at, greeted, chat, silent, joint (the
## turn you did the big one together), next_joint.

## The channels, left to right. The 83rd have one and nobody in PEOPLE to answer
## it, so it stays shut.
const ORDER := ["38", "496", "91", "50", "83"]
const PEOPLE := {"38": "bulwark", "496": "greystar", "91": "talon", "50": "myre"}

## The ladder. The armour is on the middle step.
const STEPS := [[0, "New"], [10, "Known"], [30, "Trusted"], [55, "Allied"], [80, "Brothers"]]
const TRUSTED := 2
const ALLIED := 3
const BROTHERS := 4
const START := 5
const TOP := 100
const FLOOR := -30
const SILENT_AT := -15        ## he stops calling
const BACK_AT := 10           ## where the favour puts you

const WON := 10               ## a fight you led for him
const LOST := -3
const SENT := 3               ## men lent, and again when they come home
const NO := -2
const LATE := -2              ## you never answered
const NOSHOW := -6            ## you said yes and didn't come
const MOVED := 1              ## you took his corporal in

const FIRST := 3              ## turns from the first fight beside them to his first call
const GAP := [5, 8]           ## turns between two offers of one regiment
const APART := 2              ## turns between two calls, whoever calls
const OPEN := 2               ## this many can be waiting for your answer
const STAYS := 10             ## turns an offer stays open, on top of the way there
const LEFT_ABOARD := 4        ## fit men he leaves you when he borrows some
const TRANSFERS := [0, 0, 1, 2, 3]     ## corporals who have come over by each step
const MOVE_GAP := 20
const AID_GAP := 15           ## turns before they can help you out again
const AID_BEST := 8           ## the same once you've done the big one together
const JOINT := {"38": "city", "496": "gun", "91": "raid", "50": "prison"}   ## Operation.OPS
const JOINT_PAY := {"credits": 400, "supplies": 60}
const JOINT_LATER := 20
const SHUT := "No signal yet"  ## under a channel that isn't open
## Fights a tank of theirs can drive into (not the ones where nobody may hear
## you, and not a defence of your own walls).
const TANK_KINDS := ["clear", "hold", "cannon", "general", "rescue", "secure", "docks", "gun", "streets", "post"]
const PAY_MORE := 1.25        ## from Known on

const NAMES := {"38": ["Rivet", "Axle", "Dozer"], "496": ["Sleet", "Tarn", "Flint"], "91": ["Hush", "Stray", "Viper"], "50": ["Bramble", "Fen", "Moss"]}
const TRADES := {"38": ["ordnance", "mp", "infantry"], "496": ["sniper", "medic", "arf"], "91": ["arf", "sniper", "barc"], "50": ["infantry", "medic", "arf"]}

## While the screen is open he says it there himself: _tell() puts it here
## instead of on the radio ([[cast id, line]]).
static var hear = null
static var _said := {}


# ================================================================ who and where

static func state(reg: String) -> Dictionary:
	if not Game.contacts.has(reg):
		Game.contacts[reg] = {"rel": START, "best": 0, "next": 0, "offer": {}, "n": 0, "last": [], "moved": 0, "next_move": 0, "aid_at": 0}
	return Game.contacts[reg]


## Have you met them? (their channel is open)
static func open(reg: String) -> bool:
	return PEOPLE.has(reg) and Game.contacts.has(reg)


static func any_open() -> bool:
	return PEOPLE.keys().any(func(r): return open(r))


static func who(reg: String) -> String:
	return String(PEOPLE.get(reg, ""))


## His regiment's name, in full.
static func unit(reg: String) -> String:
	return Regiments.title(reg)


static func surname(reg: String) -> String:
	return Cast.surname(who(reg))


static func turns(n: int) -> String:
	return "1 turn" if n == 1 else "%d turns" % maxi(0, n)


static func men(n: int) -> String:
	return "1 man" if n == 1 else "%d men" % n


static func said() -> Dictionary:
	return _said


## You've stood beside them: their commander takes your calls from now on.
## quiet = nothing is said about it; next_door = there was no fight, you hold
## the world they're on.
static func meet(reg: String, quiet := false, next_door := false) -> void:
	if open(reg) or not PEOPLE.has(reg):
		return
	var s := state(reg)
	s.next = Game.turn + FIRST
	if next_door:
		s.next_door = true
	if quiet:
		return
	Game._log("Channel open: %s, %s" % [unit(reg), String(Cast.info(who(reg)).name)], "reg_open",
		{"who": Holonet.WHO, "reg": unit(reg), "name": String(Cast.info(who(reg)).name), "chan": reg})
	Game.queue_save()
	Game.changed.emit()


## A campaign was loaded. One from before the channels: whoever you've met
## picks up, and his armour stays in your lockers (Regiments.sync).
static func sync() -> void:
	for reg in PEOPLE:
		if Beside.step(reg) == "done" and not open(reg):
			meet(reg, true)
	Game.contacts.v = 1


## Does this campaign give the regiment's armour out by relations? (not in
## one from before: there it came with the first fight)
static func holds_armour(reg: String) -> bool:
	return PEOPLE.has(reg) and Game.contacts.has("v")


# ================================================================ relations

static func rel(reg: String) -> int:
	return int(state(reg).rel) if open(reg) else 0


static func step(reg: String) -> int:
	var out := 0
	for i in STEPS.size():
		if rel(reg) >= int(STEPS[i][0]):
			out = i
	return out


static func silent(reg: String) -> bool:
	return open(reg) and bool(state(reg).get("silent", false))


## The word for it.
static func word(reg: String) -> String:
	if silent(reg):
		return "Silent"
	return "Strained" if rel(reg) < 0 else String(STEPS[step(reg)][1])


## 0 = New, 1 = Brothers, with every step the same length.
static func along(reg: String) -> float:
	var last := STEPS.size() - 1
	var i := step(reg)
	if i >= last:
		return 1.0
	var from := int(STEPS[i][0])
	return (i + clampf((rel(reg) - from) / float(int(STEPS[i + 1][0]) - from), 0.0, 1.0)) / last


## What a step gives.
static func gives(reg: String, i: int) -> String:
	match i:
		1:
			return "+25% mission pay"
		2:
			return "armour" if Game.json_led else "armour, transfers"      # (a LEGO campaign gets its men from the tracker)
		3:
			return "tank support" if reg == "38" else "2 men in a fight"
	return "joint operation"


static func add(reg: String, n: int) -> void:
	if not open(reg) or n == 0:
		return
	var s := state(reg)
	s.rel = clampi(int(s.rel) + n, FLOOR, TOP)
	while int(s.best) < step(reg):
		s.best = int(s.best) + 1
		_reached(reg, int(s.best))
	if int(s.rel) <= SILENT_AT and not silent(reg):
		s.silent = true
		s.offer = {}
		s.next = Game.turn + GAP[0]
		if Game.contacts.get("aid", "") == reg:
			Game.contacts.aid = ""
		_chime("%s: channel silent" % unit(reg), "reg_silent", reg)


## The first time you get there: what comes with it.
static func _reached(reg: String, i: int) -> void:
	# (A campaign from before the channels has his armour already: no crate.)
	var had := i == TRUSTED and Game.armour_open.has(reg)
	_tell(reg, "%s: relations now %s" % [unit(reg), String(STEPS[i][1])], String(ContactLines.CHAT[reg].good[0] if had else ContactLines.STEP_UP[reg][i]))
	if i == TRUSTED:
		state(reg).next_move = Game.turn + GAP[0]
		Regiments.meet(reg, hear != null)


## His own voice: on the radio, or face to face if you have him on.
static func _tell(reg: String, stat: String, line: String) -> void:
	if line == "":
		return
	if hear != null:
		hear.append([who(reg), line])
		Game._log(stat)
	else:
		Game._log(stat, "reg_call", {"who": who(reg), "say": line})


static func _chime(stat: String, kind: String, reg: String, more := {}) -> void:
	# (chan: a click on the call opens his channel. CommandRoom)
	var info := {"who": Holonet.WHO, "reg": Regiments.said(reg), "name": "Commander " + surname(reg), "chan": reg}
	info.merge(more, true)
	if hear != null:
		Game._log(stat)
	else:
		Game._log(stat, kind, info)


# ================================================================ the clock

static func running() -> bool:
	return Game.phase == "campaign" and not Game.game_over and not Prologue.active()


## After every war step (Game._war_step).
static func tick() -> void:
	if not running():
		return
	_home()
	for reg in PEOPLE:
		if open(reg):
			_turn(reg)


static func _turn(reg: String) -> void:
	var s := state(reg)
	var o: Dictionary = s.offer
	if not o.is_empty():
		_watch(reg, s, o)
		return
	if Game.turn < int(s.next) or Game.turn < int(Game.contacts.get("next_call", 0)) or not lent_to(reg).is_empty():
		return
	# (What waits for ever, a favour or the joint operation, takes no place.)
	if not silent(reg) and PEOPLE.keys().filter(func(r): return offer(r).has("ends") and not taken(r)).size() >= OPEN:
		return
	var new := _think_of(reg)
	if new.is_empty():
		s.next = Game.turn + 2
		return
	s.offer = new
	s.n = int(s.n) + 1
	s.seen = false
	Game.contacts.next_call = Game.turn + APART
	_ring(reg)


## Chime tells you somebody is on the line.
static func _ring(reg: String) -> void:
	var o := offer(reg)
	match String(o.kind):
		"joint":
			_chime("%s: joint operation on %s" % [unit(reg), world_name(o)], "reg_joint", reg, {"planet": world_name(o)})
		"favour":
			_chime("Overheard: %s in trouble on %s" % [unit(reg), world_name(o)], "reg_trouble", reg, {"planet": world_name(o)})
		"command":
			_chime("%s: mission on %s" % [unit(reg), world_name(o)], "reg_command", reg, {"planet": world_name(o)})
		"borrow":
			var n := men(int(job(reg).men))
			_chime("%s: %s needed" % [unit(reg), n], "reg_borrow", reg, {"men": n.replace("1 ", "one ").replace("2 ", "two ").replace("3 ", "three ").replace("4 ", "four ")})
		"transfer":
			_chime("%s: transfer request, Cpl. %s" % [unit(reg), o.man.name], "reg_transfer", reg, {"man": o.man.name})
	Game.changed.emit()


## He's waiting for an answer, or for you to turn up.
static func _watch(reg: String, s: Dictionary, o: Dictionary) -> void:
	var was := bool(o.get("taken", false))
	if o.has("pid"):
		var p: Dictionary = Game.planets.get(o.pid, {})
		if p.is_empty() or p.owner == Game.REPUBLIC:
			# You took the whole world: that settles it.
			s.offer = {}
			_rest(reg)
			if not p.is_empty():
				if String(o.kind) == "favour":
					_forgive(reg)
				elif String(o.kind) == "joint":
					if was:
						_joint_done(reg)      # (it fell without the plan: still the two of you)
				elif was:
					add(reg, roundi(WON * 0.5))
					_tell(reg, "%s: %s no longer needed" % [unit(reg), String(job_of(reg, o).title)], ContactLines.react(reg, "won"))
			return
	if not o.has("ends") or Game.turn < int(o.ends):
		return
	s.offer = {}
	_rest(reg)
	if String(o.kind) == "transfer":
		s.next_move = Game.turn + MOVE_GAP
		_tell(reg, "%s: transfer request over" % unit(reg), String(ContactLines.TRANSFER_NO[reg]))
	else:
		_tell(reg, "%s: offer over" % unit(reg), ContactLines.react(reg, "noshow" if was else "late"))
	add(reg, NOSHOW if was else LATE)


static func _rest(reg: String) -> void:
	state(reg).next = Game.turn + randi_range(GAP[0], GAP[1])


# ================================================================ what he has for you

static func offer(reg: String) -> Dictionary:
	return state(reg).offer if open(reg) else {}


static func taken(reg: String) -> bool:
	return bool(offer(reg).get("taken", false))


## Something he needs an answer to.
static func has_work(reg: String) -> bool:
	return open(reg) and not offer(reg).is_empty() and not taken(reg)


## Whose channel to open first: whoever is calling, then one with work on it,
## else the first you know.
static func first() -> String:
	if ringing() != "":
		return ringing()
	for reg in ORDER:
		if has_work(reg):
			return reg
	for reg in ORDER:
		if open(reg):
			return reg
	return ORDER[0]


## You have heard him out: Chime stops mentioning it.
static func seen(reg: String) -> void:
	if open(reg):
		state(reg).seen = true
		state(reg).greeted = true


## Somebody whose offer you haven't heard yet ("" = nobody). HubAlerts.
static func ringing() -> String:
	if not running():
		return ""
	for reg in PEOPLE:
		if has_work(reg) and not state(reg).get("seen", false):
			return reg
	return ""


## The same in words, for the hub ("" = nobody). A silent one doesn't call:
## Chime has overheard something.
static func calling() -> String:
	var reg := ringing()
	if reg == "":
		return ""
	return "Chime overheard the %s" % unit(reg) if silent(reg) else "Commander %s is calling" % surname(reg)


static func job_of(reg: String, o: Dictionary) -> Dictionary:
	match String(o.get("kind", "")):
		"command":
			return ContactJobs.command(reg, String(o.job))
		"favour":
			return ContactJobs.FAVOUR[reg]
		"borrow":
			return ContactJobs.borrow(reg, String(o.job))
	return {}


static func job(reg: String) -> Dictionary:
	return job_of(reg, offer(reg))


static func world_name(o: Dictionary) -> String:
	return String(Game.planets.get(String(o.get("pid", "")), {}).get("name", "their world"))


static func words(o: Dictionary) -> Dictionary:
	return {"world": world_name(o), "boss": String(o.get("boss", "The droid"))}


static func _think_of(reg: String) -> Dictionary:
	var s := state(reg)
	if silent(reg):
		return _fight(reg, "favour", ContactJobs.FAVOUR[reg])
	if step(reg) >= BROTHERS and not s.has("joint") and Game.turn >= int(s.get("next_joint", 0)):
		var pid := _world(reg, false, true)
		if pid != "":
			return {"kind": "joint", "job": "joint", "pid": pid}
	if int(s.moved) < int(TRANSFERS[step(reg)]) and Game.turn >= int(s.next_move) and not Game.json_led:
		return {"kind": "transfer", "man": _corporal(reg), "ends": Game.turn + STAYS}
	# The first thing he asks is a fight. After that it's either, and seldom
	# the same twice running.
	var want := "command"
	if int(s.n) > 0:
		want = "borrow" if randf() < (0.65 if String(s.get("kind", "")) == "command" else 0.35) else "command"
	for kind in ([want, "command", "borrow"] if want == "borrow" else ["command", "borrow"]):
		var o := _command(reg) if kind == "command" else _borrow(reg)
		if not o.is_empty():
			s.kind = kind
			s.last.append(String(o.job))
			while s.last.size() > 2:
				s.last.pop_front()
			return o
	return {}


## The jobs he has, the ones you've just done last.
static func _fresh(reg: String, all: Array) -> Array:
	var out := all.duplicate()
	out.shuffle()
	var s := state(reg)
	out.sort_custom(func(a, b): return s.last.find(String(a.id)) < s.last.find(String(b.id)))
	return out


static func _command(reg: String) -> Dictionary:
	for j in _fresh(reg, ContactJobs.COMMAND[reg]):
		var o := _fight(reg, "command", j)
		if not o.is_empty():
			return o
	return {}


static func _fight(reg: String, kind: String, j: Dictionary) -> Dictionary:
	var pid := _world(reg, bool(j.get("wet", false)))
	if pid == "":
		return {}
	var o := {"kind": kind, "job": String(j.id), "pid": pid}
	if j.get("boss", false):
		o.boss = String(ContactJobs.BOSSES[randi() % ContactJobs.BOSSES.size()])
	o.droids = _droids(j, pid)
	if kind != "favour":
		o.ends = Game.turn + way(pid) + STAYS
	return o


static func _borrow(reg: String) -> Dictionary:
	var fit := lendable().size() - LEFT_ABOARD
	for r in PEOPLE:           # (another of them may be asking already)
		if String(offer(r).get("kind", "")) == "borrow":
			fit -= int(job(r).men)
	for j in _fresh(reg, ContactJobs.BORROW[reg]):
		if int(j.men) <= fit:
			return {"kind": "borrow", "job": String(j.id), "ends": Game.turn + STAYS}
	return {}


## Turns for the nearest of your ships to get there.
static func way(pid: String) -> int:
	var best := 999
	for a in Game.armies:
		if a.faction != Game.REPUBLIC or not a.has("ship"):
			continue
		var from := String(a.planet)
		best = mini(best, int(Game.find_route(from, pid, Game.is_small_ship(a), Veteran.blocked(), true).turns))
	return best if best < 999 else 0


## A Separatist world that suits them, not too far off ("" = none).
## big = for a mission of several jobs: not a general's world, nor one that
## holds men of yours (Operation picks those itself).
static func _world(reg: String, wet: bool, big := false) -> String:
	var busy := {}
	for f in Beside.FIGHTS:
		if Beside.step(f) != "done":
			busy[String(Beside.FIGHTS[f].world)] = true
	for r in PEOPLE:
		if offer(r).has("pid"):
			busy[String(offer(r).pid)] = true
	var likes: Array = ContactJobs.WET if wet else ContactJobs.LIKES.get(reg, [])
	var best := ""
	var best_n := INF
	for pid in Game.planets:
		var p: Dictionary = Game.planets[pid]
		if p.owner != Game.CIS or Game.is_station(pid) or busy.has(pid) or Veteran.shut(pid) or Game.battles.has(pid):
			continue
		var suits: bool = likes.is_empty() or Terrain.biome_key(pid) in likes
		if wet and not suits:
			continue
		if reg == "496" and not big and FieldAir.can(pid, "storm") == "":
			continue
		if big and (not p.get("captives", []).is_empty() or Operation._general_at(pid)):
			continue
		var n := way(pid) + randf() * 3.0 + (0.0 if suits else 6.0)
		if pid in Galaxy.cis_core_ids() or pid in Galaxy.STRONGHOLDS:
			n += 5.0
		if n < best_n:
			best_n = n
			best = pid
	return best


## Who is waiting there: [[kind, how many], ...] as in Beside.FIGHTS.
static func _droids(j: Dictionary, pid: String) -> Array:
	var level := DroidKinds.level_for(pid)
	var n := maxi(6, 9 + int(j.foes) + level + int(Game.diff().squads) + (3 if j.get("tank", false) else 0))
	var out := [["OOM", 1]]
	if level >= 2:
		out.append(["DDK", 1])
	if level >= 1:
		out.append(["BX", level])
	out.append(["B2", maxi(1, n / 4)])
	for k in out:
		n -= int(k[1])
	out.append(["B1", maxi(2, n)])
	return out


static func droids(reg: String) -> int:
	var n := 1 if offer(reg).has("boss") else 0
	for k in offer(reg).get("droids", []):
		n += int(k[1])
	# (As many as Battle puts in front of a detachment of yours and them.)
	return TeamSize.droids(n, mini(TeamSize.MOST, TeamSize.limit() + (job(reg).get("men", []) as Array).size()))


# ================================================================ your answer

## A button on his card. Whatever is said about it lands in `hear`.
static func act(reg: String, what: String) -> void:
	var o := offer(reg)
	var s := state(reg)
	match what:
		"accept":
			if o.is_empty() or taken(reg):
				return
			if String(o.kind) == "transfer":
				_take_in(reg, o)
				return
			o.taken = true
			if o.has("ends"):
				o.ends = maxi(int(o.ends), Game.turn + way(o.pid) + STAYS)
			var stat := "Accepted: %s, %s" % [o_title(reg, o), world_name(o)]
			if String(o.kind) == "favour":
				# (He isn't on the line: only Chime knows you're going.)
				Game._log(stat)
				if hear != null:
					hear.append([Holonet.WHO, ContactLines.going()])
			else:
				_tell(reg, stat, String(ContactLines.JOINT[reg].yes) if String(o.kind) == "joint" else ContactLines.react(reg, "accept"))
		"decline":
			if o.is_empty() or taken(reg) or String(o.kind) == "favour":
				return
			s.offer = {}
			_rest(reg)
			if String(o.kind) == "transfer":
				s.next_move = Game.turn + MOVE_GAP
				_tell(reg, "%s: transfer declined" % unit(reg), String(ContactLines.TRANSFER_NO[reg]))
			elif String(o.kind) == "joint":
				_later(reg)
			else:
				_tell(reg, "%s: declined" % unit(reg), ContactLines.react(reg, "no"))
				add(reg, NO)
		"cancel":
			if not taken(reg):
				return
			if String(o.kind) == "favour":
				o.erase("taken")
			elif String(o.kind) == "joint":
				_later(reg)
			else:
				s.offer = {}
				_rest(reg)
				_tell(reg, "%s: mission cancelled" % unit(reg), ContactLines.react(reg, "no"))
				add(reg, NOSHOW)
		"aid":
			call_aid(reg)
	Game.queue_save()
	Game.changed.emit()


# ================================================================ men lent out

static func out() -> Array:
	if not Game.contacts.has("out"):
		Game.contacts.out = []
	return Game.contacts.out


## Every man who is with another regiment now (RankRules.away).
static func away() -> Array:
	var men := []
	for g in Game.contacts.get("out", []):
		for m in g.men:
			men.append(m.t)
	return men


## The group that is with this regiment ({} = none).
static func lent_to(reg: String) -> Dictionary:
	for g in Game.contacts.get("out", []):
		if String(g.reg) == reg:
			return g
	return {}


## Who could go: [{t, army, squad}], the best for the job first. Not the
## wounded, the story's own men, the pilots of a squadron or whoever is on a
## world's defence, and nobody off a ship that is in a battle.
static func lendable(j := {}) -> Array:
	var all := []
	for a in Game.armies:
		if a.faction != Game.REPUBLIC or not a.has("ship") or busy(a):
			continue
		var fly: Array = a.get("wing", {}).get("pilots", [])
		for sq in a.squads:
			if Brig.guards(sq):
				continue
			for t in sq.troopers:
				if not Works.fit(t) or t.get("in_infirmary", false) or t.get("hero", false) or t.has("learn") \
						or String(t.get("cast", "")) != "" or int(t.get("uid", 0)) in fly:
					continue
				all.append({"t": t, "army": a, "squad": sq})
	if not j.is_empty():
		all.sort_custom(func(x, y):
			var gx := good(j, x.t)
			if gx != good(j, y.t):
				return gx
			return Game.seniority(x.t) > Game.seniority(y.t))
	return all


## In a space battle, or over a world where one is on: nobody gets off or on.
static func busy(a: Dictionary) -> bool:
	return Game.battles.has(a.planet) and not Game.in_transit(a) or Game.ship_fighting(a)


static func good(j: Dictionary, t: Dictionary) -> bool:
	return Classes.of(t) in j.get("best", [])


## The odds that he comes home hurt.
static func risk(j: Dictionary, t: Dictionary) -> float:
	return float(j.risk) * (0.5 if good(j, t) else 1.0)


## Off they go. picked = entries of lendable().
static func lend(reg: String, picked: Array) -> String:
	var j := job(reg)
	if String(offer(reg).get("kind", "")) != "borrow" or picked.size() != int(j.men):
		return "Men needed: %d" % int(j.get("men", 0))
	var free := lendable()      # (a battle can have started while you were picking)
	for e in picked:
		if not free.any(func(f): return is_same(f.t, e.t) and is_same(f.squad, e.squad)):
			return "%s: not available" % e.t.name
	var gone := []
	for e in picked:
		e.of = e.squad.troopers.size()
	for e in picked:
		e.squad.troopers.erase(e.t)
		e.t.erase("lead")
		gone.append({"t": e.t, "army": int(e.army.id), "squad": String(e.squad.name), "of": int(e.of)})
	out().append({"reg": reg, "job": String(j.id), "back": Game.turn + int(j.turns), "men": gone})
	Game.tidy_teams()
	state(reg).offer = {}
	_rest(reg)
	state(reg).next = Game.turn + int(j.turns) + GAP[0]
	_tell(reg, "On loan: %s, %s, %d turns" % [", ".join(gone.map(func(m): return String(m.t.name))), unit(reg), int(j.turns)], ContactLines.react(reg, "lend"))
	add(reg, SENT)
	Game.queue_save()
	Game.changed.emit()
	return ""


static func _home() -> void:
	for g in out().duplicate():
		if Game.turn < int(g.back):
			continue
		var j := ContactJobs.borrow(String(g.reg), String(g.job))
		if not g.has("hurt"):
			g.hurt = []            # (in the group: they can come home in two parts)
		var hurt: Array = g.hurt
		for m in g.men.duplicate():
			var a := Game.army_by_id(int(m.army))
			if not a.is_empty() and busy(a):
				continue           # (the shuttle can't put down in the middle of a battle)
			Game.award_xp(m.t, ContactJobs.lesson(j), true)
			if randf() < risk(j, m.t):
				m.t.wounded = true
				m.t.scarred = true
				hurt.append(String(m.t.name))
			_put_back(m)
			g.men.erase(m)
		if not g.men.is_empty():
			continue
		out().erase(g)
		RankRules.settle()
		var stat := "Back from the %s. Experience: +%d." % [unit(g.reg), ContactJobs.lesson(j)]
		if not hurt.is_empty():
			stat += " Wounded: %s." % ", ".join(hurt)
		_tell(g.reg, stat, ContactLines.react(g.reg, "home" if hurt.is_empty() else "hurt"))
		add(g.reg, SENT)
		Game.queue_save()
		Game.changed.emit()


## Back in his own detachment, else with his ship's reserves, else in the
## reserves of whoever has a bunk. (Never a detachment of its own: they go by
## their names, and two groups can come home with nowhere to go.)
static func _put_back(m: Dictionary) -> void:
	var a := Game.army_by_id(int(m.army))
	if a.is_empty() or a.faction != Game.REPUBLIC or Game.army_size(a) >= Game.ship_capacity(a):
		a = bunk()
		if a.is_empty():
			a = Game.mixoo_ship()      # (somebody strings up a hammock)
		if a.is_empty():
			Prologue.berth([m.t], "Back from loan")
			return
	for sq in a.squads if int(a.id) == int(m.army) else []:
		# (A detachment from before there was a limit is as big again as it was.)
		var full: bool = TeamSize.room(sq) <= 0 and sq.troopers.size() >= int(m.get("of", 0))
		if String(sq.name) == String(m.squad) and not full and RankRules.corporal_problem(m.t, sq) == "":
			sq.troopers.append(m.t)
			return
	Game.reserves_of(a).troopers.append(m.t)
	Game._reserves_last(a)


## A detachment was renamed or moved to another ship: its men on loan still
## find it (Game.rename_team, Game.move_squad).
static func team_moved(army_id: int, was: String, to_army: int, to: String) -> void:
	for g in Game.contacts.get("out", []):
		for m in g.men:
			if int(m.army) == army_id and String(m.squad) == was:
				m.army = to_army
				m.squad = to


# ================================================================ a man of theirs for good

static func _corporal(reg: String) -> Dictionary:
	var used := {}
	for t in RankRules.men() + RankRules.away() + Game.fallen:
		used[String(t.name)] = true
	var name := ""
	for n in NAMES[reg]:
		if name == "" and not used.has(n):
			name = n
	var num := "CT-%04d" % (1000 + randi() % 9000)
	# (The next trade on their list that you have a place for.)
	var trades: Array = TRADES[reg]
	var from := int(state(reg).moved) % trades.size()
	var had := Training.counts()
	for t in waiting():
		had[t.cls] = int(had.get(t.cls, 0)) + 1
	var able := (trades.slice(from) + trades.slice(0, from)).filter(func(c): return int(had.get(c, 0)) < Training.limit(c))
	var cls := String(able[0]) if not able.is_empty() else "infantry"
	var t := {"name": name if name != "" else num, "num": num, "rank": "corporal", "role": "", "cls": cls, "reg": reg, "from": reg}
	t.body = {"armour": _kit(reg, cls)}
	return t


## The corporals who are waiting for your answer: their names are taken
## (Kamino.fresh_clone).
static func waiting() -> Array:
	return PEOPLE.keys().filter(func(r): return offer(r).has("man")).map(func(r): return offer(r).man)


## The regiment's own kit for his class, whatever your men wear now.
static func _kit(reg: String, cls: String) -> String:
	var id := "%s_%s" % [reg, String(Bodygroups.CLASS_KIT.get(cls, "trooper"))]
	return id if Bodygroups.kits().has(id) else reg + "_trooper"


## Where he'd sleep ({} = no bunk free on any ship).
static func bunk() -> Dictionary:
	var ships: Array = [Game.mixoo_ship()] + Game.armies.filter(func(a): return a.faction == Game.REPUBLIC and a.has("ship"))
	for a in ships:
		if not a.is_empty() and Game.army_size(a) < Game.ship_capacity(a) and not Game.battles.has(a.planet) and not Game.ship_fighting(a):
			return a
	return {}


static func _take_in(reg: String, o: Dictionary) -> void:
	var a := bunk()
	if a.is_empty():
		return
	var s := state(reg)
	var t: Dictionary = o.man
	GearShop.issue(t)          # (what he stands in is his; the rest you buy him)
	var sq: Dictionary = Game.reserves_of(a)
	sq.troopers.append(t)
	Game._tag(sq)
	Game._reserves_last(a)
	s.offer = {}
	s.moved = int(s.moved) + 1
	s.next_move = Game.turn + MOVE_GAP
	_rest(reg)
	_tell(reg, "Transferred: Cpl. %s, %s, aboard %s" % [t.name, unit(reg), a.name], String(ContactLines.TRANSFER_YES[reg]))
	add(reg, MOVED)


# ================================================================ help in a fight of yours

## Can you call on them?
static func aid_ready(reg: String) -> bool:
	return open(reg) and not silent(reg) and step(reg) >= ALLIED and Game.turn >= int(state(reg).aid_at)


## Who stands ready to come along to your next ground battle ("" = nobody).
static func aid() -> String:
	var reg := String(Game.contacts.get("aid", ""))
	return reg if reg != "" and aid_ready(reg) else ""


## Ask for them, or tell them to stand down.
static func call_aid(reg: String) -> void:
	if aid() == reg:
		Game.contacts.aid = ""
	elif aid_ready(reg):
		Game.contacts.aid = reg
		_tell(reg, "Support ready: %s, next ground battle" % unit(reg), String(ContactLines.SUPPORT[reg]))


## They've been.
static func aid_used() -> void:
	var reg := aid()
	if reg != "":
		state(reg).aid_at = Game.turn + (AID_BEST if state(reg).has("joint") else AID_GAP)
		Game.contacts.aid = ""


static func aid_text(reg: String) -> String:
	if aid() == reg:
		return "next battle"
	var left := int(state(reg).aid_at) - int(Game.turn)
	return "ready" if left <= 0 else turns(left)


## Who of theirs is with you when you land there ({} = nobody): {reg, men:
## [troopers], tank, joint}. Two men, the 38th a tank; on the big mission you do
## together three men, and the tank. kinds = the Mission.KINDS of the fights.
static func help(pid: String, kinds: Array) -> Dictionary:
	var big := joint_at(pid)
	var reg := big if big != "" else aid()
	if reg == "":
		return {}
	if big == "" and reg == "38" and "bridge" in kinds:
		return {}              # (their tank comes to a city anyway: keep the call for another day)
	var out := {"reg": reg, "joint": big != "", "men": [], "tank": reg == "38" and kinds.any(func(k): return k in TANK_KINDS) and Game.planets[pid].owner != Game.REPUBLIC}
	if big != "" or reg != "38":
		for id in (Beside.FIGHTS[reg].men as Array).slice(0, 3 if big != "" else 2):
			out.men.append(Beside._man(reg, id, -3300 - out.men.size()))
	return out if out.tank or not out.men.is_empty() else {}


## A detachment and the men of theirs who are with it, as the battle wants
## them: as many of yours as land together (TeamSize), and eight in all, so
## yours make room, the lowest ranks first. spare: whoever of yours has to stay
## behind lands in here.
static func beside(mine: Array, men: Array, spare := []) -> Array:
	if men.is_empty():
		return mine
	var out := mine.duplicate()
	out.sort_custom(func(x, y): return TeamSize.before(x.t, y.t))
	var room := mini(TeamSize.limit(), TeamSize.MOST - men.size())
	spare.append_array(out.slice(room))
	return out.slice(0, room) + men.map(func(t): return {"t": t, "army": -3})


## The same in a few words, for the screens before you land ("" = nobody).
static func help_text(pid: String, kinds: Array) -> String:
	var h := help(pid, kinds)
	if h.is_empty():
		return ""
	var what := []
	if not h.men.is_empty():
		what.append(men(h.men.size()))
	if h.tank:
		what.append("1 TX-130")
	return "Support: %s, %s" % [unit(h.reg), ", ".join(what)]


# ================================================================ the big one, together

## The regiment you do a mission with on this world ("" = none). Operation.offer
## makes sure the mission is theirs.
static func joint_at(pid: String) -> String:
	for reg in PEOPLE:
		if taken(reg) and String(offer(reg).kind) == "joint" and String(offer(reg).pid) == pid:
			return reg
	return ""


## Not now: he asks again some other day, and nobody minds.
static func _later(reg: String) -> void:
	var s := state(reg)
	s.offer = {}
	s.next_joint = Game.turn + JOINT_LATER
	_rest(reg)
	_tell(reg, "%s: joint operation later" % unit(reg), String(ContactLines.JOINT[reg].no))


## The mission is over (Operation.finish). kind = the mission it was: a general
## who fled there can have made it a base raid. wreck = they lost their tank.
## [[icon, line]] for the card.
static func joint_over(pid: String, won: bool, kind := "", wreck := false) -> Array:
	var reg := joint_at(pid)
	if reg == "":
		return []
	if not won:
		_tell(reg, "%s: %s still Separatist" % [unit(reg), world_name(offer(reg))], String(ContactLines.JOINT[reg].lost))
		return [["comm", "Joint operation: open, try again"]]
	_joint_done(reg, String(JOINT[reg]) if kind == "" else kind, wreck)
	return [["comm", "%s: +%d credits, +%d supplies" % [unit(reg), JOINT_PAY.credits, JOINT_PAY.supplies]], ["comm", "Support: every %s" % turns(AID_BEST)]]


static func _joint_done(reg: String, kind := "", wreck := false) -> void:
	var s := state(reg)
	var line := String(ContactLines.JOINT[reg].won) if kind == String(JOINT[reg]) else ContactLines.react(reg, "won")
	if wreck:
		line = String(ContactLines.JOINT[reg].get("wreck", line))
	s.offer = {}
	s.joint = Game.turn
	_rest(reg)
	Game.credits[Game.REPUBLIC] += int(JOINT_PAY.credits)
	Game.econ.add_supplies(int(JOINT_PAY.supplies))
	_tell(reg, "%s: joint operation won. Credits: +%d. Supplies: +%d. Support: every %s." % [unit(reg), JOINT_PAY.credits, JOINT_PAY.supplies, turns(AID_BEST)], line)
	add(reg, WON)


# ================================================================ the fight he asked for

## The regiment whose job is at this ship's world ("" = none). Not the joint
## operation: that is ordered like any other siege (joint_at).
static func here(a: Dictionary) -> String:
	for reg in PEOPLE:
		if taken(reg) and String(offer(reg).kind) in ["command", "favour"] and String(offer(reg).pid) == String(a.get("planet", "")) and not Game.in_transit(a):
			return reg
	return ""


## The ship of yours that is there with men to land ({} = none).
static func ship_there(reg: String) -> Dictionary:
	var pid := String(offer(reg).get("pid", ""))
	for a in Game.armies_at(pid, Game.REPUBLIC) if pid != "" else []:
		if a.has("ship") and not Beside.party(a).is_empty():
			return a
	return {}


static func problem(a: Dictionary) -> String:
	if Beside.party(a).is_empty():
		return "Fit soldiers aboard: 0"
	return "Not available: space battle" if Game.battles.has(a.planet) else ""


## The same row Beside.FIGHTS has, for battle.start_relief.
static func row(reg: String) -> Dictionary:
	var o := offer(reg)
	var j := job(reg)
	var w := words(o)
	var own: Dictionary = (j.own as Dictionary).duplicate(true)
	for k in ["title", "brief", "won", "lost"]:
		own[k] = String(own[k]).format(w)
	own.pay = pay(reg)
	var out := {"world": String(o.pid), "title": "%s: %s" % [own.title, w.world], "mission": String(j.mission), "along": "", "men": j.men, "own": own,
		"droids": o.droids, "known": "" if j.get("quiet", false) else "attack already under way", "edge": {}, "storm": j.get("storm", false),
		"down": "Landed: %s, %s" % [w.world, unit(reg)], "contact": true}
	if j.get("tank", false):
		out.edge.armour = true
	if j.has("captive"):
		out.prisoner = String(j.captive)
	if o.has("boss"):
		out.boss = "Tactical droid %s" % o.boss
	return out


static func pay(reg: String) -> Dictionary:
	var out: Dictionary = (job(reg).own.pay as Dictionary).duplicate()
	if step(reg) >= 1:
		for k in out:
			out[k] = roundi(int(out[k]) * PAY_MORE / 5.0) * 5
	return out


## What the order's card says (OrdersMenu).
static func order_card(a: Dictionary) -> String:
	var reg := here(a)
	var j := job(reg)
	return "%s: %s. Enemies: %d. Detachment: your pick, at the gunship. Space battle: none." % [unit(reg), String(j.title), droids(reg)]


## The fight is over (main.gd). wreck = the tank they sent was lost. [[icon,
## line]] for the report.
static func over(reg: String, won: bool, wreck := false) -> Array:
	var o := offer(reg)
	if o.is_empty():
		return []
	var before := rel(reg)
	if String(o.kind) == "favour":
		if won:
			state(reg).offer = {}
			_rest(reg)
			_forgive(reg)
		else:
			o.erase("taken")   # (still silent, and they're still stuck there)
			_chime("%s: still in trouble on %s" % [unit(reg), world_name(o)], "reg_still", reg, {"planet": world_name(o)})
	else:
		var how := "won" if won else "lost"
		if won and wreck:
			how = "wreck"
		elif not won and job(reg).has("captive"):
			how = "left"
		state(reg).offer = {}
		_rest(reg)
		_tell(reg, "%s: %s" % [unit(reg), String(o_title(reg, o)) + (" done" if won else " failed")], ContactLines.react(reg, how))
		add(reg, WON if won else LOST)
	Game.changed.emit()
	return [["comm", "%s: relations %+d, %s" % [unit(reg), rel(reg) - before, word(reg)]]]


static func o_title(reg: String, o: Dictionary) -> String:
	if String(o.get("kind", "")) == "joint":
		return "Joint operation"
	return String(job_of(reg, o).get("title", "Mission"))


## One big favour, and it's all right again (relations can go bad enough that
## they stop talking).
static func _forgive(reg: String) -> void:
	var s := state(reg)
	s.silent = false
	s.rel = maxi(int(s.rel), BACK_AT - 1)
	_tell(reg, "%s: channel open again" % unit(reg), ContactLines.react(reg, "favour"))
	add(reg, 1)


# ================================================================ what the screens say

## Lines for the hub checklist.
static func objectives() -> Array:
	var list := []
	for reg in PEOPLE:
		var o := offer(reg)
		if taken(reg) and o.has("pid"):
			var there := String(o.kind) != "joint" and not ship_there(reg).is_empty()
			var ends := " (%s)" % turns(maxi(0, int(o.ends) - int(Game.turn))) if o.has("ends") else ""
			list.append({"text": "%s on %s%s" % [o_title(reg, o), world_name(o), ends], "done": false, "act": "regiment_" + reg if there else "world_" + String(o.pid)})
	return list


static func idle_line(reg: String) -> String:
	var g := lent_to(reg)
	if not g.is_empty():
		return "On loan: %s\nBack: %s" % [", ".join(g.men.map(func(m): return String(m.t.name))), turns(maxi(1, int(g.back) - int(Game.turn)))]
	return "Work: none\nWay back: 1 favour" if silent(reg) else "Work: none"


## The card on the right: {icon, title, type, facts: [[what, how much, colour?]],
## acts: [{id, icon, text, hot?, off?}]}.
static func card(reg: String) -> Dictionary:
	var o := offer(reg)
	var j := job(reg)
	match String(o.get("kind", "")):
		"command", "favour":
			return _fight_card(reg, o, j)
		"joint":
			return _joint_card(reg, o)
		"borrow":
			return {"icon": j.icon, "title": j.title, "type": "Men to borrow", "facts": [
				["Men", str(int(j.men))], ["Away", turns(int(j.turns))],
				["Best", ", ".join((j.best as Array).slice(0, 2).map(func(c): return String(Classes.info(c).name)))],
				["Risk", "%d%% wounded" % roundi(float(j.risk) * 100)], ["Experience", "+%d each" % ContactJobs.lesson(j)],
				["Relations", "%+d" % (SENT * 2), UITheme.GREEN], ["Answer in", turns(int(o.ends) - int(Game.turn))]],
				"acts": [{"id": "pick", "icon": "person", "text": "Pick men", "hot": true}, {"id": "decline", "icon": "x", "text": "Decline"}]}
		"transfer":
			var bed := bunk()
			return {"icon": "person", "title": "Cpl. %s" % o.man.name, "type": "Transfer request", "facts": [
				["Class", String(Classes.info(String(o.man.cls)).name)], ["Perks", "2 to pick"], ["Armour", unit(reg)],
				["Berth", String(bed.name) if not bed.is_empty() else "none free", UITheme.TEXT if not bed.is_empty() else UITheme.ACCENT],
				["Answer in", turns(int(o.ends) - int(Game.turn))]],
				"acts": [{"id": "accept", "icon": "check", "text": "Accept", "hot": true, "off": bed.is_empty()}, {"id": "decline", "icon": "x", "text": "Decline"}]}
	return {}


static func _joint_card(reg: String, o: Dictionary) -> Dictionary:
	var now := Operation.offer(o.pid) if taken(reg) else ""       # (a general who fled there makes it a raid)
	var op: Dictionary = Operation.OPS[now if now != "" else String(JOINT[reg])]
	var acts := [{"id": "world", "icon": "planet", "text": "Show world", "hot": true}, {"id": "cancel", "icon": "x", "text": "Later"}]
	if not taken(reg):
		acts = [{"id": "accept", "icon": "check", "text": "Accept", "hot": true}, {"id": "decline", "icon": "x", "text": "Later"}]
	return {"icon": op.icon, "title": "Joint operation", "type": op.title, "facts": [
		["World", world_name(o)], ["Travel", turns(way(o.pid)) if way(o.pid) > 0 else "none"],
		["Jobs", str(op.jobs.size())], ["Your side", "1 to 3 detachments"],
		["Allies", "3 men, TX-130" if reg == "38" else "3 men"],
		["Pay", "%d credits, %d supplies" % [JOINT_PAY.credits, JOINT_PAY.supplies]],
		["Support", "every %s" % turns(AID_BEST), UITheme.GREEN], ["Deadline", "none"]], "acts": acts}


static func _fight_card(reg: String, o: Dictionary, j: Dictionary) -> Dictionary:
	var facts := [["World", world_name(o)], ["Travel", turns(way(o.pid)) if way(o.pid) > 0 else "none"]]
	if o.has("boss"):
		facts.append(["Target", "Droid " + String(o.boss)])
	facts.append(["Enemies", "%d droids" % droids(reg)])
	facts.append(["Allies", "%s%s" % [", ".join((j.men as Array).map(func(id): return Cast.surname(id))), ", TX-130" if j.get("tank", false) else ""]])
	if j.get("storm", false):
		facts.append(["Weather", String(FieldAir.KINDS.get(FieldAir.can(o.pid, "storm"), {}).get("name", "Storm"))])
	var p := pay(reg)
	var pays := []
	if p.has("credits"):
		pays.append("%d credits" % int(p.credits))
	if p.has("supplies"):
		pays.append("%d supplies" % int(p.supplies))
	if not pays.is_empty():
		facts.append(["Pay", ", ".join(pays)])
	facts.append(["Relations", "%+d" % WON if String(o.kind) != "favour" else "Known", UITheme.GREEN])
	if o.has("ends"):
		facts.append(["Deadline", turns(maxi(0, int(o.ends) - int(Game.turn)))])
	var acts := []
	if not taken(reg):
		acts = [{"id": "accept", "icon": "check", "text": "Accept", "hot": true}]
		if String(o.kind) != "favour":
			acts.append({"id": "decline", "icon": "x", "text": "Decline"})
	else:
		var there := not ship_there(reg).is_empty()
		acts = [{"id": "land", "icon": "ship", "text": "Land", "hot": true, "off": Game.battles.has(o.pid)} if there else {"id": "world", "icon": "planet", "text": "Show world", "hot": true},
			{"id": "cancel", "icon": "x", "text": "Cancel"}]
	return {"icon": j.icon, "title": j.title, "type": "Favour" if String(o.kind) == "favour" else "Mission to command", "facts": facts, "acts": acts}
