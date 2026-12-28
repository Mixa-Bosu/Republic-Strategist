class_name RankRules
extends RefCounted
## Who can hold which rank, and how many of them (Casper, Dec 22): "Recruiting
## troopers; they climb ranks but you can only have a maximum of 3 warrant
## officers, 5 sergeants, and 14 corporals. 1 corporal leads a detachment but
## you can have two in them, a sergeant can lead a detachment but usually
## leads bigger missions with two detachments", a warrant officer three. "I
## want you to be able to recruit officers, these guys follow the officer
## ranks, you can have 1 officer every 32 soldiers."
##
## So a rank from corporal to warrant officer is a SEAT. A trooper earns it
## with XP as before, and if every seat is taken he waits in line until one
## opens (somebody moved up, or fell). First in line: the men who brought
## their detachment home after its leader went down (`star`), then whoever has
## the most XP: he keeps earning while he waits.
##
## There are two ladders. Troopers climb to warrant officer and no further.
## Officers are recruited (Officers) and climb from second lieutenant to
## captain. Nobody ever loses a rank he already has: men who join you with one
## keep it, over the limit too, and only new promotions wait.
##
## Under all of that is one more step (Casper, Dec 24): "I want the troopers we
## get from kamino to be unassigned, and theres a rank called PTE as well but
## its just not regimented, so you can get promoted from PTE to PTE, you dont
## get any perks but you get to change them to wear different armour (the
## regiment armour for example)". Such a man is a private with `unassigned` on
## him. He wears plain armour and nothing else, and goes by his number. How long
## (Casper, the same day): "Lets change it so its after 2 battles", "3 if they
## got no kills in one mission". Then he's a private of the 77th, and you give
## him a name and pick his armour (`new_armour` on him until you have:
## PromotionView, CloneNames, Regiments.dress).
##
## The LEGO tracker ignores all of this (Casper: "LEGO Tracker ignores this
## and can do whatever they want"): its clones climb one long ladder with no
## limits, as they always did.
##
## Every number is here. What a leader does in a fight: scripts/battle/command.gd.

const SEATS := {"warrant": 3, "sergeant": 5, "corporal": 14}
const MEN_PER_OFFICER := 32          # one officer for every so many soldiers
const CORPORALS_IN_TEAM := 2         # in one detachment

## How many detachments of one mission he can lead (missions with more than
## one ask can_lead, leader_for and Game.leads).
const LEADS := {"corporal": 1, "sergeant": 2, "warrant": 3}
const OFFICER_LEADS := 4
const NO_LIMIT := 99

const TROOPERS := ["cadet", "private", "lance", "corporal", "sergeant", "warrant"]
const OFFICERS := ["2lt", "lieutenant", "captain"]
const TRACKER := ["cadet", "private", "lance", "corporal", "sergeant", "warrant", "2lt", "lieutenant", "captain"]

## The XP it takes to leave each rank. A ground fight brings a man 2 to 3 (one
## for standing at the end, one for the win, one a droid), so he's a lance
## corporal after 3 fights (never sooner: FIRST_RANK), a corporal after 8, a sergeant after 14 and a
## warrant officer after 22. (Casper, Dec 23: "Also make it harder to rank up
## for each soldier". It was half of that: OLD_NEED.)
const NEED := {"cadet": 5, "private": 8, "lance": 13, "corporal": 19, "sergeant": 25, "warrant": 27, "2lt": 28, "lieutenant": 34}
## A private's first rank takes him this many battles won as well, however many
## droids he got in them. (Casper, Dec 28: "Still confused as to why Dumpling
## gets promoted on the first ground mission we get": he hadn't been in the
## fight for the outpost, and four droids in the next two made him one.)
const FIRST_RANK := 3
const BATTLES := 2                   # an unassigned man joins the regiment after this many...
const BATTLES_QUIET := 3             # ...or this many, if he got nobody in one of them
const OLD_NEED := {"cadet": 3, "private": 5, "lance": 7, "corporal": 9, "sergeant": 11, "warrant": 13, "2lt": 15, "lieutenant": 17}


# ================================================================ who the rules are for

## Everyone but the clones of the LEGO tracker (and droids, and you).
static func limited(t: Dictionary) -> bool:
	return not Game.json_led and String(t.get("tracker_id", "")) == "" and not t.get("droid", false) and not t.get("hero", false)


## Fresh from Kamino: a private who isn't in the regiment yet.
static func unassigned(t: Dictionary) -> bool:
	return t.get("unassigned", false) and String(t.get("rank", "")) == "private" and limited(t)


## His way into the regiment: [battles he has been in, battles it takes him].
## (A fight nobody counts kills in, `untold`, is never one without: Game.log_fight.)
static func battles(t: Dictionary) -> Array:
	var quiet: bool = t.get("battles", []).any(func(h): return int(h.get("kills", 0)) <= 0 and not h.get("untold", false))
	var need := BATTLES_QUIET if quiet else BATTLES
	return [mini(int(Game.record_of(t).fought), need), need]


## His rank, with the step under a private as one of its own.
static func step(t: Dictionary) -> String:
	return Ranks.UNASSIGNED if unassigned(t) else String(t.get("rank", "private"))


static func is_officer(t: Dictionary) -> bool:
	return Ranks.order(String(t.get("rank", "private"))) < Ranks.order("warrant")


## The ones who are yours but not with you: in escape pods, taken prisoner, or
## on their way home through a dock. They keep their seats and posts.
static func away() -> Array:
	var out := Game.arrivals.duplicate()
	out.append_array(Contacts.away())
	for pid in Game.planets:
		for s in Game.planets[pid].get("slots", []):
			if s.has("current"):
				out.append(s.current)
	for pid in Game.planets:
		for sq in Game.planets[pid].get("captives", []):
			out.append_array(sq.troopers)
	for key in Game.battles:
		if not Game.battles[key].get("test", false):
			for pod in Game.battles[key].get("pods", []):
				out.append_array(pod.troopers)
	return out


## Every man of yours, on all your ships and garrisons.
static func men() -> Array:
	var out := []
	for a in Game.armies:
		if a.faction != Game.REPUBLIC:
			continue
		for sq in a.squads:
			for t in sq.troopers:
				if not t.get("droid", false) and not t.get("hero", false):
					out.append(t)
	return out


# ================================================================ the ladders

static func ladder(t: Dictionary) -> Array:
	# (The second: an officer who went back to warrant officer for a perk, in an old save.)
	if not limited(t) or (not is_officer(t) and Ranks.order(seat_of(t)) < Ranks.order("warrant")):
		return TRACKER
	return OFFICERS if is_officer(t) else TROOPERS


## The rank he is working towards ("" at the top of his ladder).
static func next(t: Dictionary) -> String:
	if unassigned(t):
		return "private"
	var l := ladder(t)
	var i := l.find(String(t.get("rank", "private")))
	return "" if i == -1 or i >= l.size() - 1 else String(l[i + 1])


## One rank down (a perk swapped). A second lieutenant has nothing under him:
## he stays, and starts his XP again.
static func below(t: Dictionary) -> String:
	if limited(t) and String(t.rank) == String(OFFICERS[0]):
		return String(t.rank)
	return Ranks.below(String(t.rank))


## The XP it takes to leave a rank.
static func need(rank: String) -> int:
	return int(NEED.get(rank, NEED.private))


## The XP this man needs for his next rank. Half of it if that's a rank he had
## already and gave up for another perk. (An unassigned man's go towards lance
## corporal: battles() makes him one of the regiment.)
static func need_of(t: Dictionary) -> int:
	if unassigned(t):
		return need("private")
	var n := need(String(t.rank))
	var to := next(t)
	return ceili(n / 2.0) if to != "" and _kept(t, to) else n


## A private's battles won, of the ones it takes him to his first rank:
## [2, 3]. [] = nobody asks him for them: he has a rank, or had one, or the
## rules aren't for him.
static func first_steps(t: Dictionary) -> Array:
	if not limited(t) or unassigned(t) or String(t.get("rank", "")) != "private" or t.has("best_rank"):
		return []
	return [mini(int(Game.record_of(t).won), FIRST_RANK), FIRST_RANK]


static func seasoned(t: Dictionary) -> bool:
	var s := first_steps(t)
	return s.is_empty() or s[0] >= s[1]


## He has the XP for his next rank, and a private the battles too (an
## unassigned man: only the battles, or he took over and brought everyone home).
static func earned(t: Dictionary) -> bool:
	if unassigned(t):
		var b := battles(t)
		return t.get("star", false) or b[0] >= b[1]
	return next(t) != "" and int(t.get("xp", 0)) >= need_of(t) and seasoned(t)


## Everybody in a save from before v0.141 is as far along to his next rank as
## he was, and whoever had earned it still has.
static func carry_over() -> void:
	for t in men() + away():
		if int(t.get("xp", 0)) > 0:
			t.xp = int(t.xp) * need_of(t) / int(OLD_NEED.get(String(t.rank), OLD_NEED.private))


# ================================================================ seats

## The seat he takes: his rank's, or the higher one he gave up for another
## perk. That one is kept for him.
static func seat_of(t: Dictionary) -> String:
	var had := String(t.get("best_rank", ""))
	return had if had != "" and Ranks.order(had) < Ranks.order(String(t.rank)) else String(t.rank)


static func held(rank: String) -> Array:
	return (men() + away()).filter(func(t): return limited(t) and seat_of(t) == rank)


## Seats still free at this rank (NO_LIMIT when it has none to count).
static func room(rank: String) -> int:
	return maxi(0, int(SEATS[rank]) - held(rank).size()) if SEATS.has(rank) else NO_LIMIT


## A rank he has held before is his to come back to: no waiting.
static func _kept(t: Dictionary, rank: String) -> bool:
	return Ranks.order(seat_of(t)) <= Ranks.order(rank)


## The men who have earned this rank and wait for a seat, first in line first.
static func line(rank: String) -> Array:
	var out := men().filter(func(t): return limited(t) and next(t) == rank and earned(t) and not _kept(t, rank))
	out.sort_custom(_before)
	return out


static func _before(x: Dictionary, y: Dictionary) -> bool:
	if x.get("star", false) != y.get("star", false):
		return x.get("star", false)
	if int(x.get("xp", 0)) != int(y.get("xp", 0)):
		return int(x.get("xp", 0)) > int(y.get("xp", 0))
	return int(x.get("uid", 0)) < int(y.get("uid", 0))


## He has earned his next rank and there's no seat for him yet.
static func waits(t: Dictionary) -> bool:
	return limited(t) and earned(t) and SEATS.has(next(t)) and not _kept(t, next(t)) and room(next(t)) <= 0


## His place in the line: 1 = the next one up. 0 = he isn't waiting.
static func place(t: Dictionary) -> int:
	if not waits(t):
		return 0
	return line(next(t)).find_custom(func(o): return is_same(o, t)) + 1


static func nth(n: int) -> String:
	return "%d%s" % [n, "th" if n % 100 in [11, 12, 13] else String({1: "st", 2: "nd", 3: "rd"}.get(n % 10, "th"))]


## "waiting for a seat, 2nd in line"
static func wait_words(t: Dictionary) -> String:
	var n := place(t)
	return "waiting for a free rank, %s in line" % ("first" if n == 1 else nth(n)) if n > 0 else ""


# ================================================================ promotions

## Everyone who can move up does, the highest ranks first: a corporal who
## makes sergeant leaves a seat for the next lance corporal. Returns {up:
## [[man, the rank he had]], wait: [men who earned a rank and found no seat]}.
static func settle() -> Dictionary:
	var out := {"up": [], "wait": []}
	if Game.json_led:
		return out
	for t in join_up():
		out.up.append([t, Ranks.UNASSIGNED])
	for l in [OFFICERS, TROOPERS]:
		for i in range(l.size() - 1, -1, -1):
			var rank := String(l[i])
			var able := men().filter(func(t): return limited(t) and next(t) == rank and earned(t))
			able.sort_custom(_before)
			for t in able:
				if not _kept(t, rank) and room(rank) <= 0:
					if String(t.get("due", "")) != rank:
						t.due = rank
						out.wait.append(t)
					continue
				var was := String(t.rank)
				Game.promote(t)
				out.up.append([t, was])
	for t in out.wait:
		var to := String(Ranks.info(next(t)).n).to_lower()
		Game._log("%s qualifies for %s. Seats: %d, all taken. Status: %s." % [t.name, to, SEATS[next(t)], wait_words(t)])
	return out


## The unassigned men who have earned it are the regiment's from now on.
## Returns them. (On his feet at the end of a battle or not, it counts:
## Game.log_fight writes it down, this follows once it's known who lived.)
static func join_up() -> Array:
	var out := men().filter(func(t): return unassigned(t) and earned(t))
	for t in out:
		Game.promote(t)
	return out


## The ones who have joined and are waiting for their name and their armour.
static func newcomers() -> Array:
	return men().filter(func(t): return t.get("new_armour", false))


## They have both now (PromotionView): the crew hears what they're called.
static func welcome(list: Array) -> void:
	if list.is_empty():
		return
	var who := Bodygroups.list_words(list.map(func(t): return String(t.name)))
	var many := list.size() > 1
	Game._log("Joined: %s, %s" % [who, Regiments.title(Regiments.HOME)], "regimented",
		{"men": who, "n": list.size(), "have": "have" if many else "has", "them": "them" if many else "him"})


## He goes to the front of the line, and has earned what he's in line for (a
## private gets it when he has the battles: seasoned).
static func commend(t: Dictionary) -> void:
	if next(t) == "":
		return
	t.star = true
	if not unassigned(t):
		t.xp = maxi(int(t.get("xp", 0)), need_of(t))


## A fight is over and the campaign has settled who lived (main.gd, just
## before the report): whoever took over and brought everyone home goes to the
## front of the line, and then the seats are filled. r = Battle.report, and
## what there is to say about it goes in r.lines.
static func home(r: Dictionary) -> void:
	if r.get("test", false) or Game.json_led and not r.has("acting"):
		return
	join_up()
	var say := []
	var lost: bool = r.get("men", []).any(func(m): return m.get("dead", false) or Game.fallen.any(func(f): return is_same(f, m.t)))
	var act: Dictionary = r.get("acting", {})
	if not act.is_empty():
		var who: Dictionary = act.t
		if lost or act.get("down", false) or who.get("ally", false):
			say.append(["star", "Acting Commander: %s (replaced %s)" % [who.name, act.after]])
		else:
			var to := next(who)
			var up := String(Ranks.info(to).n).to_lower() if not unassigned(who) else "private, %s" % Regiments.title(Regiments.HOME)
			commend(who)
			var then := "" if to == "" else ". Promotion earned: %s" % up
			if to != "" and not seasoned(who):
				then += ". Battles won: %d of %d" % first_steps(who)
			say.append(["star", "Acting Commander: %s (replaced %s), no losses%s" % [who.name, act.after, then]])
			if not limited(who) and to != "":
				Game.promote(who)
	_aboard_learn(r)
	var got := settle()
	for t in got.wait:
		say.append(["lock", "Promotion waiting: %s to %s, %s in line" % [t.name, String(Ranks.info(next(t)).n).to_lower(), "first" if place(t) == 1 else nth(place(t))]])
	for e in got.up:
		if not r.get("men", []).any(func(m): return is_same(m.t, e[0])):
			say.append(["up", "Promoted: %s to %s" % [e[0].name, String(Ranks.info(String(e[0].rank)).n).to_lower()] if e[1] != Ranks.UNASSIGNED
				else "Joined: %s, %s" % [e[0].name, Regiments.title(Regiments.HOME)]])
	for e in got.up:
		if String(e[0].rank) == "corporal":
			var sq := team_of(e[0])
			if crowded(sq) > 0:
				say.append(["person", "%s: %d corporals, limit %d. Move one: Squad management" % [sq.name, CORPORALS_IN_TEAM + crowded(sq), CORPORALS_IN_TEAM]])
	if not say.is_empty():
		r.lines = r.get("lines", []) + say


static func team_of(t: Dictionary) -> Dictionary:
	for a in Game.armies:
		for sq in a.squads:
			if sq.troopers.any(func(m): return is_same(m, t)):
				return sq
	return {}


## An officer who stayed aboard learns from a win of his men too.
static func _aboard_learn(r: Dictionary) -> void:
	if not r.get("won", false):
		return
	var seen := {}
	for m in r.get("men", []):
		var a := Game.army_by_id(int(m.get("army", -1)))
		if a.is_empty() or seen.has(a.id):
			continue
		seen[a.id] = true
		for t in Officers.aboard(a):
			if not r.men.any(func(o): return is_same(o.t, t)):
				t.xp = int(t.get("xp", 0)) + 1


# ================================================================ detachments and missions

## Why he can't be put in this detachment ("" = he can).
static func team_problem(t: Dictionary, sq: Dictionary) -> String:
	if TeamSize.room(sq) <= 0 and not sq.get("troopers", []).any(func(m): return is_same(m, t)):
		return "%s: full, %d/%d" % [sq.name, sq.troopers.size(), TeamSize.limit()]
	return corporal_problem(t, sq)


static func corporal_problem(t: Dictionary, sq: Dictionary) -> String:
	if sq.get("spare", false) or not limited(t) or String(t.rank) != "corporal":
		return ""
	var n: int = sq.get("troopers", []).filter(func(m): return String(m.rank) == "corporal" and not is_same(m, t)).size()
	return "%s: %d corporals already, limit %d" % [sq.name, n, CORPORALS_IN_TEAM] if n >= CORPORALS_IN_TEAM else ""


## Corporals too many in this detachment: somebody in it was promoted.
static func crowded(sq: Dictionary) -> int:
	if sq.get("spare", false):
		return 0
	return maxi(0, sq.get("troopers", []).filter(func(m): return String(m.rank) == "corporal" and limited(m)).size() - CORPORALS_IN_TEAM)


## How many detachments he can lead in one mission. (A man without a rank can
## still lead the one he's in.)
static func leads(t: Dictionary) -> int:
	if not limited(t):
		return NO_LIMIT
	return OFFICER_LEADS if is_officer(t) else int(LEADS.get(String(t.get("rank", "")), 1))


## Who has the whole mission when these detachments go together: the senior of
## their leaders ({} = nobody in them).
static func leader_for(teams: Array) -> Dictionary:
	var best := {}
	for sq in teams:
		var t: Dictionary = Game.leader_of(sq)
		if not t.is_empty() and (best.is_empty() or Ranks.order(String(t.rank)) < Ranks.order(String(best.rank))):
			best = t
	return best


## Why these detachments can't go on one mission ("" = they can).
static func mission_problem(teams: Array) -> String:
	var t := leader_for(teams)
	if t.is_empty() or leads(t) >= teams.size():
		return ""
	return "%d detachments, leader needed: %s" % [teams.size(), "a sergeant" if teams.size() == 2 else ("warrant officer or officer" if teams.size() == 3 else "an officer")]


## What a leader of this rank gives his men in a fight, as a stat.
static func gives(t: Dictionary) -> String:
	var rank := String(t.get("rank", "private"))
	if Ranks.order(rank) > Ranks.order("corporal"):
		return "None (corporal and up)"
	var out := "+%d aim (4 tiles)" % BattleCommand.STEADY
	for id in BattleCommand.orders(t):
		out += ", %s" % Abilities.info(id).name + (" x%d" % BattleCommand.uses(t) if BattleCommand.uses(t) > 1 else "")
	return out
