class_name Operation
extends RefCounted
## Missions with several detachments (Casper, Dec 22: "you may have a team whos
## job is to slice the door, then the next det deploys to secure the area and
## the last det deploys to capture the landing docks to prevent him from
## escaping"). One mission is a row of jobs. Each job is a ground battle of its
## own (Mission) with a detachment of its own, and how it goes changes the next
## one. A job that fails doesn't end the mission, it makes the next one harder.
## v0.111 (Casper: "if you dont have enough detachments or decide not to fill it
## for whatever reason, you can still run the mission but your one or two teams
## will be brought from their previous mission via LAAT to the next, and ones who
## were bleeding out are sent back to the medbay and dont come along to the next
## stage"): so every job is always done by somebody (crew).
## v0.120 (Casper: "Yeah keep their wounds."): whoever is flown on lands with the
## health he had left (live.hurt, lack). His gear is topped up aboard, and the
## medkits a medic still had go to whoever needs them most on the way (_patch_up).
##
##   OPS        the missions there are, as a table. A new one is a new row (and
##              a battle kind in Mission.KINDS for a job that isn't there yet)
##   offer(pid) which of them a world has, "" = an ordinary mission
##   teams(pid) who could go; suggest() who would do what; crew() who is flown
##              on to the jobs nobody was given
##   begin()    it starts: `live` is the mission that is on (never saved: the
##              war stands still until it is over)
##   next()     the job that comes now, handover() what the gunship ride shows
##   job_done() a battle is over: who's hurt, and what it does to the next one
##   dice()     the same without playing it
##   finish()   what came of all of it
##   tick()     a commander who got away turns up again somewhere else
##
## A mission: title, icon, main (the job that wins the world), jobs, panel (the
## line on the planet's screen), help, won, failed and aborted (the last card's
## headline), chief (their commander tries to get away), held (how many
## prisoners they have: they go from job to job in live.held and live.free).
##
## A job: id, kind (Mission.KINDS), name, icon, facts (what the plan says about
## it, as stats: [what, how much]), best (who is good at it: that fact turns
## green), foes (how many droids, before the world's own strength), quiet (no
## guns from orbit), again (what the leader says when Command sends his own team
## on to it: one of these, GoLines puts his own words in front), then: what it
## leaves the next job, for "clean", "messy", "lost" and "skip" (nobody was left
## on his feet to do it):
##   title     the headline on the card, state: the few words under its step
##   word      what is waiting for the next team
##   known     the droids know they're coming, and why (Mission.known)
##   rush      more droids on the way in from the first round
##   tank      one of their tanks is there too
##   tank_over one of the 38th's drives over to the jobs that are left
##             (live.armour, until it is knocked out). Armour is theirs, always
##             (Casper, Dec 23), so she only comes once you've met them (tank());
##             before that a truck of supplies does (live.truck: one more of
##             everything they carry, Mission._unload)
##   unmet     what is said and written instead as long as you haven't
##   head      the round their commander comes out, escort: how many with him
##   heard     what this team's leader says over the comm to the next one
##   says      ... and what that means for the next team: one of these, after
##             however their leader starts (GoLines)

const REP := "republic"
const CIS := "cis"

const OPS := {
	"raid": {"title": "Base raid", "icon": "door", "main": "base", "jobs": ["door", "base", "docks"],
		"panel": "Walled base: 1 to 3 detachments",
		"help": "Mission: Base raid\nJobs: Gate breach, Base assault, Dock capture\n1 detachment: any leader, flown from job to job\n2 detachments: Sergeant or higher\n3 detachments: Warrant Officer or higher\nFlown on: wounds stay, utilities refilled",
		"won": "Base captured", "failed": "Raid failed", "aborted": "Raid aborted", "chief": true},
	"prison": {"title": "Prison break", "icon": "lock", "main": "cells", "jobs": ["power", "cells", "lift"], "held": 3,
		"panel": "Prison: 1 to 3 detachments",
		"help": "Mission: Prison break\nJobs: Power cut, Cell block, Extraction\nPrisoners: 3\n1 detachment: any leader, flown from job to job\n2 detachments: Sergeant or higher\n3 detachments: Warrant Officer or higher\nFlown on: wounds stay, utilities refilled",
		"won": "Prison captured", "failed": "Prison break failed", "aborted": "Prison break aborted"},
	"gun": {"title": "Siege gun", "icon": "target", "main": "gun", "jobs": ["shield", "gun", "counter"], "counter": true,
		"panel": "Siege gun: 1 to 3 detachments",
		"help": "Mission: Siege gun\nJobs: Shield assault, Gun demolition, Counterattack\n1 detachment: any leader, flown from job to job\n2 detachments: Sergeant or higher\n3 detachments: Warrant Officer or higher\nFlown on: wounds stay, utilities refilled",
		"won": "Siege gun destroyed", "failed": "Siege gun still standing", "aborted": "Siege gun mission aborted"},
	"city": {"title": "City assault", "icon": "city", "main": "post", "jobs": ["bridge", "streets", "post"], "armour": true,
		"panel": "Occupied city: 1 to 3 detachments",
		"help": "Mission: City assault\nJobs: Bridge capture, Street fight, Command post\nBridge saved: 38th Armoured Division tank, or a supply truck (division not met yet)\n1 detachment: any leader, flown from job to job\n2 detachments: Sergeant or higher\n3 detachments: Warrant Officer or higher\nFlown on: wounds stay, utilities refilled",
		"won": "City captured", "failed": "City assault failed", "aborted": "City assault aborted"},
}

const JOBS := {
	"door": {"kind": "slice", "name": "Gate breach", "icon": "door", "foes": 6, "quiet": true,
		"facts": [["Objective", "Slice gate lock unseen"], ["Best class", "Signaller (2x speed)"]], "best": "signaller",
		"then": {
			"clean": {"title": "Gate open", "word": "Base: unaware",
				"heard": "Gate's open. They've no idea we're here.",
				"says": ["In quietly, and stay quiet.", "They've left the door open for us.", "Let's not wake anybody.", "Walk in like we own the place."]},
			"messy": {"title": "Gate open, alarm raised", "state": "Alarm raised", "known": "gate alarm", "word": "Base: alerted",
				"heard": "Gate's open, but they heard us. It'll be hot in there.",
				"says": ["Weapons up.", "Fast through that gate. Nobody stops in the doorway.", "They know we're coming. Hit them before they're set."]},
			"lost": {"title": "Gate breach failed", "known": "gate breach failed", "rush": 2, "word": "Base: alerted. Reinforcements: {rush}, round 1",
				"heard": "We couldn't get it open. They know you're coming.",
				"says": ["It's on us now.", "Then we knock.", "They know we're coming. Let them."]},
			"skip": {"known": "gate blown", "rush": 1, "word": "Base: alerted. Reinforcements: {rush}, round 1"}}},
	"base": {"kind": "secure", "name": "Base assault", "icon": "flag", "foes": 9,
		"facts": [["Objective", "Capture all buildings"], ["Priority", "Required for victory"]], "best": "",
		"again": ["The base is ours to take. Check your weapons.", "They want us in the base next.", "Next stop, the base."],
		"then": {
			"clean": {"title": "Base captured", "head": 4, "escort": 2, "word": "Commander arrives: round 4. Guards: {escort}",
				"heard": "The base is ours. He's running for the docks.",
				"says": ["He's ours.", "He doesn't get off this rock.", "Nobody lifts off today.", "Get between him and that shuttle."]},
			"messy": {"title": "Base captured", "state": "Captured late", "head": 3, "escort": 3, "word": "Commander arrives: round 3. Guards: {escort}",
				"heard": "We've got the base. He's halfway to his shuttle, move!",
				"says": ["Go, go!", "Move like you mean it.", "He's got a head start. Take it off him."]},
			"lost": {"title": "Base assault failed", "head": 2, "escort": 4, "rush": 2, "known": "base assault failed", "word": "Docks: alerted. Commander arrives: round 2. Guards: {escort}",
				"heard": "They threw us out. He's making for his shuttle.",
				"says": ["The base can wait. He can't.", "If he gets away, it was all for nothing.", "Stop that shuttle."]}}},
	"docks": {"kind": "docks", "name": "Dock capture", "icon": "ship", "foes": 7,
		"facts": [["Objective", "Eliminate commander"], ["Lift-off", "2 rounds, pad clear"]], "best": "",
		"again": ["He's running for the docks, and we're closest.", "Their commander's going for his shuttle. So are we.", "We've got a shuttle to catch."],
		"then": {
			"clean": {"title": "Commander eliminated"},
			"messy": {"title": "Commander eliminated", "state": "Heavy losses"},
			"lost": {"title": "Commander escaped"}}},

	"power": {"kind": "power", "name": "Power cut", "icon": "bolt", "foes": 9, "quiet": true,
		"facts": [["Objective", "Shut down 3 generators"], ["Best class", "Signaller (no restart)"]], "best": "signaller",
		"then": {
			"clean": {"title": "Power out", "open": true, "dark": true, "word": "Cells: unlocked. Droid sight: -40%. Guards: unaware",
				"heard": "Lights are out. Every cell door just popped open.",
				"says": ["Quiet and quick.", "It's dark in there. Stay close.", "In, find them, out."]},
			"messy": {"title": "Power out, alarm raised", "state": "Alarm raised", "open": true, "dark": true, "known": "power cut", "word": "Cells: unlocked. Droid sight: -40%. Guards: alerted",
				"heard": "Lights are out, but they know why. Watch yourselves.",
				"says": ["They can't see much. Use it.", "Dark, and full of angry droids. Mind the corners.", "Weapons up. Know who you're shooting at."]},
			"lost": {"title": "Power still on", "known": "attack on the power station", "rush": 1, "word": "Cells: locked. Guards: alerted. Reinforcements: {rush}, round 1",
				"heard": "The power's still on. They're all awake in there.",
				"says": ["We do it the loud way.", "Then we open every door by hand.", "Lights on, guns up."]}}},
	"cells": {"kind": "cells", "name": "Cell block", "icon": "lock", "foes": 10,
		"facts": [["Objective", "Free and extract 3 prisoners"], ["Priority", "Required for victory"]], "best": "",
		"again": ["We're going in for the prisoners ourselves.", "The cells are next. Somebody in there is waiting for us.", "Nobody else is close enough to get them out."],
		"then": {
			"clean": {"title": "Prisoners freed: {n}/{of}", "word": "Prisoners at landing zone: {n}. Pursuers: none",
				"heard": "We've got them all. They're on their way to you.",
				"says": ["Nobody touches them.", "Keep that landing zone clear.", "Let's get those men home."]},
			"messy": {"title": "Prisoners freed: {n}/{of}", "state": "Pursued", "rush": 2, "word": "Prisoners at landing zone: {n}. Pursuers: {rush}, round 1",
				"heard": "They're out, and half the prison's behind them.",
				"says": ["Let them through, then shut the door behind them.", "Look before you shoot. The first ones out are ours.", "Nobody lays a claw on them."]},
			"lost": {"title": "Cell block lost", "known": "prison break", "rush": 3, "word": "Prisoners at landing zone: {n}. Pursuers: {rush}, round 1",
				"heard": "We're pinned. One of them ran for it, he's coming your way!",
				"says": ["We get that man home.", "He's had a bad enough day. Go and get him.", "One man, on his own out there. Not for long."]}}},
	"lift": {"kind": "hold", "name": "Extraction", "icon": "ship", "foes": 9,
		"own": {"title": "Extraction", "rounds": 6, "brief": "Objective: Hold landing zone", "goal": "Hold landing zone",
			"won": "Prisoners extracted", "lost": "Landing zone lost", "pay": {"supplies": 30}},
		"facts": [["Objective", "Hold landing zone, 6 rounds"], ["Protect", "Freed prisoners"]], "best": "",
		"again": ["The gunship needs a landing zone, and we're it.", "We hold the landing zone till they're all aboard.", "One landing zone, plenty of droids."],
		"then": {
			"clean": {"title": "Prisoners extracted: {n}/{of}"},
			"messy": {"title": "Prisoners extracted: {n}/{of}", "state": "Prisoners lost"},
			"lost": {"title": "Landing zone lost", "state": "Prisoners recaptured"}}},

	"shield": {"kind": "shield", "name": "Shield assault", "icon": "shield", "foes": 7, "quiet": true,
		"facts": [["Objective", "Destroy shield projector"], ["Shield", "Stops blasters, not soldiers"], ["Best class", "Ordnance (detonators pass)"]], "best": "ordnance",
		"then": {
			"clean": {"title": "Shield down", "word": "Gun: exposed. Guards: unaware",
				"heard": "Shield's down! They think it's a blown fuse.",
				"says": ["Let's go break it.", "That gun's wide open.", "Charges ready. This one goes bang."]},
			"messy": {"title": "Shield down", "state": "Down late", "known": "shield down", "word": "Gun: exposed. Guards: alerted",
				"heard": "Shield's down, but it took us a while. They're waiting for you.",
				"says": ["Shield's down, that's what counts.", "They're ready for us. Be readier.", "Weapons up. Charges last."]},
			"lost": {"title": "Shield still up", "known": "attack on the shield", "rush": 1, "dome": true, "word": "Gun: shielded, no fire support. Guards: alerted. Reinforcements: {rush}, round 1",
				"heard": "We couldn't crack it. That shield's still up.",
				"says": ["Then we walk right through it.", "It stops bolts. It doesn't stop boots.", "Get under it first, shoot second."]},
			"skip": {"known": "attack on the shield", "dome": true, "word": "Gun: shielded, no fire support. Guards: alerted"}}},
	"gun": {"kind": "gun", "name": "Gun demolition", "icon": "bomb", "foes": 9,
		"facts": [["Objective", "Plant 3 charges"], ["Blast", "3 tiles, next turn"], ["Priority", "Required for victory"]], "best": "",
		"again": ["The gun's ours to break. Count your charges.", "Now for the gun itself.", "One big gun, three charges."],
		"then": {
			"clean": {"title": "Gun destroyed", "word": "Hold gun site: 7 rounds. Extra droids: none",
				"heard": "The gun's scrap. Droids are heading your way, dig in!",
				"says": ["Dig in.", "Pick a good rock and get behind it.", "Let them come to us."]},
			"messy": {"title": "Gun destroyed", "state": "Destroyed late", "rush": 2, "word": "Hold gun site: 7 rounds. Extra droids: {rush}, round 1",
				"heard": "The gun's scrap, and half their garrison's heading your way.",
				"says": ["Find some cover, fast.", "Half a garrison. Make every bolt count.", "Everybody pick a crate."]},
			"lost": {"title": "Gun still standing", "known": "attack on the gun", "rush": 3, "standing": true, "word": "Cover retreat: 7 rounds. Extra droids: {rush}, round 1",
				"heard": "It's still standing. We're falling back, cover us!",
				"says": ["Nobody gets left behind.", "We hold till the last of them's out.", "They'd do it for us."]}}},
	"counter": {"kind": "hold", "name": "Counterattack", "icon": "flag", "foes": 8,
		"own": {"title": "Counterattack", "rows": 15, "rounds": 7, "brief": "Objective: Hold gun site", "goal": "Hold gun site", "zone_name": "Gun site", "landmark": "siege_gun",
			"won": "Counterattack beaten", "lost": "Gun site lost", "pay": {"supplies": 30}},
		"facts": [["Objective", "Hold gun site, 7 rounds"], ["If lost", "Droid army lands"]], "best": "",
		"again": ["Droids inbound, and we're all there is.", "They want that gun site. They can't have it.", "Droids on the way. We stay put."],
		"then": {
			"clean": {"title": "Counterattack beaten"},
			"messy": {"title": "Counterattack beaten", "state": "Barely held"},
			"lost": {"title": "Gun site lost"}}},

	"bridge": {"kind": "bridge", "name": "Bridge capture", "icon": "bridge", "foes": 7, "quiet": true,
		"facts": [["Objective", "Disarm 3 charges"], ["Best class", "Ordnance (2x speed)"], ["If saved", "{support}"]], "best": "ordnance",
		"then": {
			"clean": {"title": "Bridge secured", "tank_over": true, "word": "{support}Streets: unaware",
				"heard": "Bridge is ours, not a scratch on it. The 38th are rolling their tank over now.",
				"says": ["We've got a tank.", "Walk beside her, not in front.", "I like a day with a tank in it."],
				"unmet": {"heard": "Bridge is ours, not a scratch on it. There's a truck of charges coming over.",
				"says": ["Take all you can carry.", "Fill your pockets.", "Charges for everyone. Don't be shy."]}},
			"messy": {"title": "Bridge secured, alarm raised", "state": "Alarm raised", "tank_over": true, "known": "bridge captured", "word": "{support}Streets: alerted",
				"heard": "We've got the bridge, but the whole city heard it. The 38th's tank is on its way.",
				"says": ["Stay close to that tank.", "Let her go first.", "Tank in front, us behind."],
				"unmet": {"heard": "We've got the bridge, but the whole city heard it. There's a supply truck on its way.",
				"says": ["Load up, and stay sharp.", "Grab what you can and keep moving.", "Charges first. Then trouble."]}},
			"lost": {"title": "Bridge destroyed", "known": "bridge destroyed", "rush": 2, "word": "{support}Streets: alerted. Reinforcements: {rush}, round 1",
				"heard": "They blew the bridge! The 38th can't get across, you're on your own in there.",
				"says": ["It's on us now.", "On foot, then.", "Just us and the street. Fine."],
				"unmet": {"heard": "They blew the bridge! Nothing's getting across, you're on your own in there."}}}},
	"streets": {"kind": "streets", "name": "Street fight", "icon": "tank", "foes": 6,
		"facts": [["Objective", "Destroy 2 droid tanks"], ["Tank shells", "Marked 1 turn ahead"], ["Best class", "Ordnance (+4 charge damage)"]], "best": "ordnance",
		"again": ["Two tanks in the streets, and we're closest.", "Tanks next. Two of them.", "Somebody has to stop two tanks. Guess who."],
		"then": {
			"clean": {"title": "Streets clear", "word": "{support}Command post: unaware",
				"heard": "Both tanks are burning. Street's yours, right up to the command post.",
				"says": ["Let's finish it.", "Straight up the middle.", "One building left. We take it, we keep it."]},
			"messy": {"title": "Streets clear", "state": "Cleared late", "known": "street fight", "rush": 1, "word": "{support}Command post: alerted. Reinforcements: {rush}, round 1",
				"heard": "Tanks are down. Took us a while, so they'll be dug in.",
				"says": ["They've had time to dig in. Dig them out.", "Watch every window.", "Weapons up, and use the walls."]},
			"lost": {"title": "Streets lost", "known": "street fight", "rush": 2, "tank": true, "word": "{support}Command post: alerted, 1 tank. Reinforcements: {rush}, round 1",
				"heard": "We couldn't stop them! There's a tank heading for the square!",
				"says": ["Eyes on that tank.", "Nobody stands in the open.", "Keep moving. It's slow. We're not."]}}},
	"post": {"kind": "post", "name": "Command post", "icon": "flag", "foes": 9,
		"facts": [["Objective", "Capture command post, 3 rounds"], ["Hold", "More clones than droids in the zone"], ["Priority", "Required for victory"]], "best": "",
		"again": ["The command post is ours to take. Check your weapons.", "Command post next. We take it and we stay in it.", "One building to go."],
		"then": {
			"clean": {"title": "Command post captured"},
			"messy": {"title": "Command post captured", "state": "Heavy losses"},
			"lost": {"title": "Command post lost"}}},
}

const ODDS := {"loose": 0.25, "medium": 0.5, "heavy": 1.0}     # how often a world is one of these
const CHIEFS := ["TK-88", "TX-41", "TA-17", "TV-09", "TR-35", "TS-62", "TB-54", "TH-21"]
const BOUNTY := 150            # for a commander who isn't one of the Separatist generals
const KIT := 3                  # health a medkit gives back on the flight to the next job
## How many of a job's droids there are for teams of 4 and 6. (Less than in a
## fight on its own, TeamSize.SHARE: a job has more droids for every clone, and
## there are three of them in a row. Measured: CHANGELOG, "Detachments of 4".)
const SHARE := {4: 0.42, 6: 0.72, 8: 1.0}
const FEWER := 4               # droids less for a team that has lost as many men, and how many there are at least (for eight: _few)
const HOME_AGAIN := [30, 60]   # turns until one who got away turns up somewhere
const CALM := 40               # turns nobody counterattacks a world after a counterattack is beaten
const TALLY := {"clean": "check", "messy": "check", "lost": "x", "skip": "x"}
const STATE := {"clean": "Complete", "messy": "Complete", "lost": "Failed", "skip": "Skipped"}

static var live := {}         # the one that is on, or {}
static var force := ""        # tests: every world has this one
static var level := -1        # tests: how hard the world is held (0 to 3), -1 = as it is


# ================================================================ who has one, and who can go

## Which mission with several detachments pid has ("" = an ordinary one). Made
## up once for a world and kept until it's fought.
static func offer(pid: String) -> String:
	if not Game.planets.has(pid):
		return ""
	var p: Dictionary = Game.planets[pid]
	if p.get("owner", "") != CIS or p.get("kind", "") == "station":
		return ""
	var fights := maxi(int(Game.flags.get("fights", 0)), (Game.flags.get("missions", []) as Array).size())
	if fights < DroidKinds.QUIET:
		return ""
	var op := String(p.get("op", ""))
	var theirs := Contacts.joint_at(pid)
	if theirs != "" and (Contacts.JOINT[theirs] == "raid" or not _general_at(pid)):
		p.op = Contacts.JOINT[theirs]     # (the one you do with another regiment)
	elif force != "":
		p.op = force
	elif not p.get("captives", []).is_empty() or op != "" and (op == String(Game.flags.get("op_last", "")) or op != "raid" and _general_at(pid)):
		p.op = _pick(pid)       # (what has happened since it was made up decides)
	elif not p.has("op"):
		var odds := float(ODDS.get(Game.defence_tier(pid), 0.5))
		var none: bool = int(Game.flags.get("ops", 0)) == 0 and not Game.planets.values().any(func(o): return String(o.get("op", "")) != "")
		if pid in Galaxy.STRONGHOLDS or pid in Galaxy.cis_core_ids() or none:
			odds = 1.0          # (and the first world that could have one has one)
		if Mission.own(pid, "attack") != "":
			odds = 0.0          # (the fight that only this world has goes first)
		p.op = _pick(pid) if randf() < odds else ""
	return String(p.op) if OPS.has(p.op) else ""


## Which one: not the same as last time. A general makes a run for it, so his
## world is a base; and a world that holds men of yours is a prison.
static func _pick(pid: String) -> String:
	if _general_at(pid):
		return "raid"
	if not Game.planets[pid].get("captives", []).is_empty():
		return "prison"
	var pool := OPS.keys().filter(func(k): return k != String(Game.flags.get("op_last", "")))
	return pool.pick_random()


static func _general_at(pid: String) -> bool:
	return Game.enemies_at(pid).any(func(a): return a.squads.any(func(s): return s.troopers.any(func(t): return t.get("boss", false))))


## The detachments at pid with anyone fit to go: [{army, sq, fit, men, boss}],
## the biggest first and the reserves last.
static func teams(pid: String) -> Array:
	var out := []
	for a in Game.armies_at(pid, REP):
		if a.get("interdicted", false):
			continue
		for sq in a.squads:
			# (Of a detachment bigger than there's room for, the rest wait aboard.)
			var men := TeamSize.landing(sq.troopers.filter(func(t): return not t.get("wounded", false)))
			if not men.is_empty():
				out.append({"army": a.id, "sq": sq, "fit": men.size(), "men": men, "boss": Game.leader_of({"troopers": men})})
	out.sort_custom(func(x, y):
		if x.sq.get("spare", false) != y.sq.get("spare", false):
			return y.sq.get("spare", false)
		return Game.team_worth(x.sq) > Game.team_worth(y.sq))
	return out


## The detachments as the rank rules want them: only the men who go down.
static func _going(picked: Array) -> Array:
	return picked.map(func(e): return {"troopers": e.men})


## Whoever is in charge of the whole mission: the senior of their commanders.
static func head_of(picked: Array) -> Dictionary:
	return RankRules.leader_for(_going(picked))


## As many detachments as anybody there can lead (a sergeant two, a warrant
## officer three: RankRules).
static func most(all: Array) -> int:
	return all.reduce(func(n, e): return maxi(n, Game.leads(e.boss)), 0)


## The detachments a plan sends, each of them once.
static func sent(plan: Dictionary) -> Array:
	var out := []
	for id in plan:
		if not out.any(func(e): return is_same(e, plan[id])):
			out.append(plan[id])
	return out


## "" = they can go, or what is wrong. plan: {job id: one of teams()}.
static func problem(_kind: String, plan: Dictionary) -> String:
	return "Detachments: 0 assigned" if plan.is_empty() else RankRules.mission_problem(_going(sent(plan)))


## Who does which job, the ones nobody was given included: {job id: {team,
## own (you gave it to them), from (the job they are flown in from, "" = they
## come fresh off the ship)}}. The team that has had the longest rest goes.
static func crew(kind: String, plan: Dictionary) -> Dictionary:
	var out := {}
	if plan.is_empty():
		return out
	var jobs: Array = OPS[kind].jobs
	for id in plan:
		out[id] = {"team": plan[id], "own": true, "from": ""}
	for i in jobs.size():
		if out.has(jobs[i]):
			continue
		var best := {}
		var most_rest := -1
		for e in sent(plan):
			var rest := 99
			for k in jobs.size():
				if out.has(jobs[k]) and is_same(out[jobs[k]].team, e):
					rest = mini(rest, absi(k - i))
			if rest > most_rest or rest == most_rest and int(e.fit) > int(best.fit):
				best = e
				most_rest = rest
		out[jobs[i]] = {"team": best, "own": false, "from": ""}
	for i in jobs.size():
		for k in i:
			if is_same(out[jobs[k]].team, out[jobs[i]].team):
				out[jobs[i]].from = jobs[k]
	return out


## Who would do what: the biggest detachment takes the main job, whoever is
## good at another one gets that. As many as anyone here can lead: they are
## flown on to the jobs that are left.
static func suggest(kind: String, all: Array) -> Dictionary:
	var op: Dictionary = OPS[kind]
	var left: Array = all.filter(func(e): return not e.sq.get("spare", false))
	if left.is_empty():
		left = all.duplicate()
	var plan := {}
	var room := clampi(most(left), 1, op.jobs.size())
	# A specialist first, as long as somebody else can take the main job.
	for id in op.jobs:
		var good: Array = left.filter(func(e): return good_at(e, id))
		if id != op.main and not good.is_empty() and left.size() > 1 and plan.size() < room - 1:
			plan[id] = good[-1]
			left.erase(good[-1])
	if not left.is_empty():
		plan[op.main] = left.pop_front()
	for id in op.jobs:
		if not plan.has(id) and not left.is_empty() and plan.size() < room:
			plan[id] = left.pop_front()
	return plan


static func good_at(e: Dictionary, id: String) -> bool:
	match String(JOBS[id].best):
		"signaller":
			return e.men.any(func(t): return Abilities.can_slice(t))
		"ordnance":
			return e.men.any(func(t): return Classes.of(t) == "ordnance")
	return false


## Do they expect you? "" = no.
static func expected(pid: String) -> String:
	var p: Dictionary = Game.planets[pid]
	if p.get("beat_us", false):
		return "previous attack"
	if String(Game.orbit_state(pid).get("state", "")) == "theirs":
		return "enemy ships in orbit"
	return ""


# ================================================================ it starts

## plan: {job id: {army, sq, men}}. how: {test, sky} for the dev menu.
static func begin(pid: String, kind: String, plan: Dictionary, how := {}) -> void:
	var op: Dictionary = OPS[kind]
	var test := bool(how.get("test", false))
	live = {"pid": pid, "kind": kind, "test": test, "heads": _heads(sent(plan), test), "sky": String(how.get("sky", "")), "known": "" if test else expected(pid),
		"jobs": [], "at": -1, "strikes": -1, "men": [], "foes": 0, "off": false, "chief": {}, "bounty": 0,
		"armour": false, "truck": false, "teams": sent(plan), "out": [], "hurt": [], "held": _prisoners(pid, int(op.get("held", 0)), test), "free": []}
	var who := crew(kind, plan)
	for id in op.jobs:
		live.jobs.append({"id": id, "foes": [], "went": ""})
		_give(live.jobs[-1], who[id].team)
	live.help = {} if test else Contacts.help(pid, op.jobs.map(func(id): return JOBS[id].kind))
	if not live.help.is_empty() and not live.help.joint:
		Contacts.aid_used()
	_call_droids()


## Men of another regiment who are along, as many as are still on their feet
## (Contacts.help).
static func _helpers() -> Array:
	return live.help.get("men", []).filter(func(t): return not live.out.any(func(o): return is_same(o, t)))


## This team does that job, with everyone of theirs who is still on his feet.
static func _give(j: Dictionary, e: Dictionary) -> void:
	j.team = e
	j.army = int(e.army)
	j.sq = e.sq
	j.men = _fit(e)
	j.boss = Game.leader_of({"troopers": j.men})


## Who of a team can still go: whoever went down is on his way to the medbay.
static func _fit(e: Dictionary) -> Array:
	return (e.men as Array).filter(func(t): return not t.get("wounded", false) and not (live.out as Array).any(func(o): return is_same(o, t)))


## The health a man lost on the jobs before this one: he takes it with him to
## the next (battle.gd _make_unit).
static func lack(t: Dictionary) -> int:
	for h in live.get("hurt", []):
		if is_same(h.t, t):
			return int(h.lack)
	return 0


## This is what a man has left after a job, out of how much.
static func _note(t: Dictionary, hp: int, most: int) -> void:
	live.hurt = live.hurt.filter(func(h): return not is_same(h.t, t))
	live.hurt.append({"t": t, "lack": clampi(most - hp, 0, most - 1), "of": most})


## The way to the next job: the medkits that are left go to whoever is worst
## off. Returns how many were used.
static func _patch_up(j: Dictionary, kits: int) -> int:
	var men := _fit(j.team) + _helpers()
	var used := 0
	while used < kits:
		var worst := {}
		for h in live.hurt:
			if int(h.lack) > int(worst.get("lack", 0)) and men.any(func(t): return is_same(t, h.t)):
				worst = h
		if worst.is_empty():
			break
		worst.lack = maxi(0, int(worst.lack) - KIT)
		used += 1
	return used


## How well a team is, in percent (100 = fresh off the ship).
static func health(men: Array) -> int:
	var left := 0.0
	var most := 0.0
	for t in men:
		var of := 6
		for h in live.get("hurt", []):
			if is_same(h.t, t):
				of = int(h.of)
				left -= int(h.lack)
		left += of
		most += of
	return 100 if most <= 0.0 else roundi(100.0 * left / most)


## After every job: who is left for the ones to come. A team with nobody on his
## feet can't be flown on: another one goes, or the job isn't done.
static func _muster() -> void:
	for i in range(int(live.at) + 1, live.jobs.size()):
		var j: Dictionary = live.jobs[i]
		if j.went != "":
			continue
		if _fit(j.team).is_empty():
			var able: Array = live.teams.filter(func(e): return not _fit(e).is_empty())
			able.sort_custom(func(x, y): return _fit(x).size() > _fit(y).size())
			if able.is_empty():
				j.went = "skip"
				continue
			_give(j, able[0])
		else:
			_give(j, j.team)


## The job this team did last before job i ({} = they come fresh off the ship).
static func _last_of(i: int) -> Dictionary:
	for k in range(i - 1, -1, -1):
		if live.jobs[k].went != "skip" and is_same(live.jobs[k].team, live.jobs[i].team):
			return live.jobs[k]
	return {}


## Who stands where: the world's own droids over the jobs somebody does, and
## made-up ones where that isn't enough. Its general, if it has one, is the
## commander who runs for the docks.
static func _call_droids() -> void:
	var pid: String = live.pid
	var real := []
	if not live.test:
		for a in Game.enemies_at(pid):
			for sq in a.squads:
				for t in sq.troopers:
					if t.get("boss", false) and live.chief.is_empty():
						live.chief = {"t": t, "army": a.id}
					else:
						real.append({"t": t, "army": a.id})
	if live.chief.is_empty() and OPS[live.kind].get("chief", false):
		live.chief = {"t": _new_chief(), "army": -1}
	real.shuffle()
	var hard := _hard(pid, live.test)
	var on: Array = live.jobs.filter(func(j): return j.went == "")
	var many := _shares(on.map(func(j): return [j.id, j.men.size()]), real.size(), hard, int(live.heads))
	for j in on:
		j.want = many[j.id]
		j.crewed = j.men.size()
	while not real.is_empty():
		var short: Dictionary = on[0]
		for j in on:
			if float(j.foes.size()) / int(j.want) < float(short.foes.size()) / int(short.want):
				short = j
		if short.foes.size() >= int(short.want):
			break
		short.foes.append(real.pop_back())
	var n := 0
	for j in on:
		var squads := []
		var lack: int = int(j.want) - j.foes.size()
		while lack > 0:
			for sq in Game.make_droid_army(1).squads:
				sq.troopers = sq.troopers.slice(0, lack)
				lack -= sq.troopers.size()
				squads.append(sq)
		DroidKinds.mix(squads, hard)
		for sq in squads:
			for t in sq.troopers:
				n += 1
				t.uid = -6300 - n
				j.foes.append({"t": t, "army": -1})


static func _hard(pid: String, test: bool) -> int:
	return level if level >= 0 else (1 if test else DroidKinds.level_for(pid))


## How many men a detachment on this mission has room for (made-up ones: as big
## as you made them).
static func _heads(teams_: Array, test: bool) -> int:
	return clampi(teams_.reduce(func(n, e): return maxi(n, e.men.size()), 0), TeamSize.START, TeamSize.MOST) if test else TeamSize.limit()


## The numbers in here are for eight clones: this many it is for this mission.
static func _few(n: int, least := 1) -> int:
	return TeamSize.few(n, int(live.get("heads", TeamSize.MOST)), least)


## How many droids each job gets: {job id: n}. jobs: [[id, how many of ours]].
## JOBS.foes are for six, a full eight meet two more; a team that isn't full
## meets up to two less (heads: _heads).
static func _shares(jobs: Array, real: int, hard: int, heads: int) -> Dictionary:
	var out := {}
	for j in jobs:
		# (Eight, as it always was: up to four less for a team that is short of men.)
		out[j[0]] = int(JOBS[j[0]].foes) + 2 + hard + (clampi(int(j[1]) - heads, -4, 0) if heads == TeamSize.MOST else 0)
	var sum: int = out.values().reduce(func(n, x): return n + x, 0)
	# (A world that is full of droids has more of them everywhere.)
	var more := clampf(float(real) / maxf(1.0, sum), 1.0, 1.5)
	for j in jobs:
		out[j[0]] = maxi(TeamSize.LEAST, roundi(int(out[j[0]]) * more * float(SHARE[heads] if SHARE.has(heads) else (SHARE[heads - 1] + SHARE[heads + 1]) / 2.0)) + (0 if heads == TeamSize.MOST else clampi(int(j[1]) - heads, -2, 0)))
	return out


## The same for the plan, before anyone goes down ({} = no intel on them).
static func hostiles(pid: String, plan: Dictionary, test := false) -> Dictionary:
	if not test and not Game.knows_ground(pid):
		return {}
	var real := 0
	if not test:
		for a in Game.enemies_at(pid):
			for sq in a.squads:
				real += sq.troopers.filter(func(t): return not t.get("boss", false)).size()
	return _shares(plan.keys().map(func(id): return [id, plan[id].men.size()]), real, _hard(pid, test), _heads(plan.values(), test))


static func _new_chief() -> Dictionary:
	var taken: Array = Game.flags.get("runaways", []).map(func(r): return String(r.t.name))
	for a in Game.armies:
		for sq in a.get("squads", []):
			for t in sq.troopers:
				if t.get("boss", false):
					taken.append(String(t.name))
	var free := CHIEFS.map(func(c): return "Tactical droid " + c).filter(func(c): return not c in taken)
	return {"name": free.pick_random() if not free.is_empty() else "Tactical droid T-%02d" % (10 + randi() % 90), "rank": "commander", "role": "",
		"droid": true, "model": "tactical", "boss": true, "bounty": BOUNTY, "uid": -6300}


static func chief_name() -> String:
	return String(live.chief.t.name).replace("Tactical droid ", "")


static func job(id: String) -> Dictionary:
	for j in live.jobs:
		if j.id == id:
			return j
	return {}


# ================================================================ from one job to the next

## Does the 38th send one of their tanks? Not before you know them, nor when
## Commander Bulwark isn't talking to you. (A test battle always has her.)
static func tank(test: bool) -> bool:
	return test or (Contacts.open("38") or Regiments.unlocked("38")) and not Contacts.silent("38")


## What the plan says about a job, as [what, how much].
static func facts(id: String, test: bool) -> Array:
	return JOBS[id].facts.map(func(f): return [f[0], String(f[1]).format({"support": "38th Armoured Division tank" if tank(test) else "Supply truck"})])


## How a job went, and everything that comes of it: one of its `then` rows.
static func _then(id: String, went: String) -> Dictionary:
	var row: Dictionary = JOBS[id].then.get(went, {}).duplicate()
	if row.has("unmet") and not tank(live.test):
		row.merge(row.unmet, true)
	# (More droids, and his guards: as many as this mission is made for.)
	for k in ["rush", "escort"]:
		if row.has(k):
			row[k] = _few(int(row[k]))
	if row.has("word"):
		row.word = String(row.word).format({"rush": row.get("rush", 0), "escort": row.get("escort", 0)})
	return row


## What the job before leaves this one: one of its `then` rows, or {}.
static func _left_by(i: int) -> Dictionary:
	if i <= 0:
		return {}
	var was: Dictionary = live.jobs[i - 1]
	return _then(was.id, String(was.went))


## The next job somebody does ({} = that was the last one).
static func coming() -> int:
	if live.is_empty() or live.off:
		return -1
	for i in range(int(live.at) + 1, live.jobs.size()):
		if live.jobs[i].went == "":
			return i
	return -1


## On to it. What battle.start_job wants to know: {pid, id, kind, title, men,
## foes, edge, quiet, last, test, sky, strikes}.
static func next() -> Dictionary:
	var i := coming()
	if i < 0:
		return {}
	live.at = i
	var j: Dictionary = live.jobs[i]
	var d: Dictionary = JOBS[j.id]
	var on: Array = live.jobs.filter(func(o): return o.went != "skip")
	var edge := _left_by(i).duplicate()
	if live.known != "" and not edge.has("known"):
		if Mission.KINDS[d.kind].get("quiet", false):
			edge.alert = 1       # (they expect somebody: a round less before the alarm)
		elif i == 0:
			edge.known = live.known
	if not live.chief.is_empty():
		edge.chief = live.chief.t
	# (A team that has lost men on the way here isn't up against as many.)
	var most := _few(FEWER)
	var fewer := clampi(int(j.crewed) - j.men.size(), 0, most)
	j.foes = j.foes.slice(0, maxi(mini(j.foes.size(), maxi(most, TeamSize.LEAST)), j.foes.size() - fewer))
	edge.armour = live.armour or live.help.get("tank", false) and d.kind in Contacts.TANK_KINDS
	edge.truck = live.truck
	# (No guns from orbit where they would be heard, or can't get through.)
	live.hush = bool(d.get("quiet", false)) or bool(edge.get("dome", false))
	edge.held = live.held
	edge.freed = live.free
	return {"pid": live.pid, "id": j.id, "kind": d.kind, "test": live.test, "sky": live.sky, "own": d.get("own", {}), "quiet": live.hush, "last": coming() < 0, "strikes": live.strikes, "heads": live.heads,
		"title": "%s %d/%d: %s" % [OPS[live.kind].title, on.find(j) + 1, on.size(), d.name],
		"men": Contacts.beside(j.men.map(func(t): return {"t": t, "army": j.army}), _helpers()), "foes": j.foes, "edge": edge}


## For the gunship ride (LaatLoader.handover, agreed with its thread). Call it
## after next(): the first job is an ordinary ride, the others start as the
## leader shuts his commlink.
static func handover() -> Dictionary:
	var i := int(live.at)
	var here: Dictionary = live.jobs[i]
	# (Every team has one gunship, however many jobs it still has to do.)
	var later := []
	for j in live.jobs.slice(i + 1):
		if j.went == "" and not is_same(j.team, here.team) and not later.any(func(o): return is_same(o.team, j.team)):
			later.append(j)
	var out := {"from": "", "says": "", "heard": "", "heard_from": {}, "went": "clean", "ships": 1 + later.size(), "others": later.map(func(j): return j.men)}
	var before: Array = live.jobs.slice(0, i).filter(func(j): return j.went != "skip")
	if before.is_empty():
		return out
	var was: Dictionary = before[-1]
	var row := _then(was.id, was.went)
	out.from = "comlink"
	out.went = {"clean": "clean", "messy": "loud"}.get(was.went, "lost")
	if is_same(was.team, here.team):
		out.says = GoLines.pick(here.boss, "again", JOBS[here.id].get("again", []))     # (nobody to hear from: it's Command that sends them on)
		return out
	out.says = GoLines.pick(here.boss, String(was.went), row.get("says", []))
	out.heard_from = was.get("caller", {})
	if not out.heard_from.is_empty():
		out.heard = String(row.get("heard", ""))
	return out


## A battle of ours is over. Call it before the report card is made.
static func job_done(b, winner: String) -> void:
	var j: Dictionary = live.jobs[live.at]
	# (Anyone who didn't fit on the field is on his feet too.)
	var fallen: Array = b.units.filter(func(u): return u.side == REP and u.hp <= 0)
	live.out.append_array(fallen.map(func(u): return u.t))      # (the ones who were lifted out alive are in the medbay too)
	var down: Array = fallen.filter(func(u): return not b._lifted(u)).map(func(u): return u.t)
	var up: Array = j.men.filter(func(t): return not down.any(func(d): return is_same(d, t)))
	var kits := 0
	for u in b.units:
		if u.side == REP and int(u.hp) > 0 and (j.men + _helpers()).any(func(t): return is_same(t, u.t)):
			_note(u.t, int(u.hp), int(u.max_hp))
			kits += maxi(0, int(u.get("left", {}).get("medkit", 0)))
	j.kits = kits
	j.guard = b.units.any(func(u): return u.side == REP and b._perk(u, "medic_guardian")) and not b._guard_used
	var fell: Array = b.units.filter(func(u): return u.side == CIS and u.hp <= 0 and int(u.army) >= 0).map(func(u): return u.t)
	if not live.hush:
		live.strikes = int(b.strikes)
	if b.mission != null and not b.mission.boss.is_empty():
		live.caught = int(b.mission.boss.hp) <= 0
	if not live.held.is_empty():
		var out: Array = b.mission.free.filter(func(u): return int(u.hp) > 0).map(func(u): return u.t)
		var dead: Array = b.mission.free.filter(func(u): return int(u.hp) <= 0).map(func(u): return u.t)
		_free_men(j.id, out, winner == REP, dead)
		b.report.freed = []
	if b.mission != null and not b.mission.armour.is_empty() and int(b.mission.armour.hp) <= 0:
		live.armour = false
		live.wreck = true
	# (Gone, or no way across for her: whoever of the 38th called her.)
	if live.get("wreck", false) or j.id == "bridge" and winner != REP:
		if live.help.has("tank"):
			live.help.tank = false
	_settle(j, ("clean" if b.mission.clean(winner) else "messy") if winner == REP else "lost", up, fell, b.report)
	if live.off:
		call_off()              # (the gunships had to pull them all out)
	if coming() < 0:
		j.report.lines = []     # (the last card says itself what became of their commander)


static func _settle(j: Dictionary, went: String, up: Array, fell: Array, report: Dictionary) -> void:
	j.went = went
	j.report = report
	if _then(j.id, went).get("tank_over", false):
		live.armour = tank(live.test)
		live.truck = not live.armour
	live.foes += int(report.get("foes", 0))
	if not live.test:
		# (The ones who weren't on this job haven't come to any harm.)
		var away: Array = j.sq.troopers.filter(func(t): return not j.men.any(func(m): return is_same(m, t)))
		Game.squad_home(int(j.army), j.sq, up + away, went != "lost", live.pid, j.get("guard", false))
		Game.droids_gone(live.pid, fell)
	for m in report.get("men", []):
		_add_up(m)
	var fit: Array = up.filter(func(t): return not t.get("wounded", false) and j.men.has(t))
	j.caller = Game.leader_of({"troopers": fit})
	_muster()
	# (Whoever is flown on: also a team that has to step in for the one that is
	# down now. The others are seen to in the medbay.)
	for o in live.jobs:
		if int(o.get("kits", 0)) > 0 and live.jobs.any(func(n): return n.went == "" and is_same(n.team, o.team)):
			j.used = int(j.get("used", 0)) + _patch_up(o, int(o.kits))
			o.kits = 0


## One line for every man on the last card, however many jobs he did.
static func _add_up(m: Dictionary) -> void:
	for o in live.men:
		if is_same(o.t, m.t):
			o.kills = int(o.kills) + int(m.kills)
			for k in ["down", "dead", "ko"]:
				if m.get(k, false):
					o[k] = true
			return
	live.men.append(m.duplicate())


## Who of the prisoners is out after this job. From a lost cell block one of
## them still makes a run for it; a lost landing zone gives them all back.
static func _free_men(id: String, out: Array, ok: bool, dead := []) -> void:
	if id == "cells":
		if not ok and out.is_empty():
			out = live.held.filter(func(t): return not dead.any(func(d): return is_same(d, t))).slice(0, 1)
		live.free = out
		if out.is_empty():
			# (Nobody left to fly out: no landing zone to hold.)
			for j in live.jobs.slice(int(live.at) + 1):
				j.went = "skip"
	elif id == "lift":
		live.free = out if ok else []


## Is he one of the prisoners this mission is about? (battle.gd: he isn't home
## before the last job is done.)
static func keeps(t: Dictionary) -> bool:
	return not live.is_empty() and live.held.any(func(h): return is_same(h, t))


## The ones in the cells: men of yours they took (escape pods that came down
## there), and clones of other regiments.
static func _prisoners(pid: String, n: int, test: bool) -> Array:
	var out := []
	if n > 0 and not test:
		for sq in Game.planets[pid].get("captives", []):
			for t in sq.troopers:
				if out.size() < n:
					t.captive = true
					out.append(t)
	while out.size() < n:
		out.append({"name": "CT-%04d" % randi_range(1000, 9999), "rank": ["private", "private", "lance", "corporal"].pick_random(), "role": "",
			"cls": ["infantry", "infantry", "infantry", "medic", "arf", "signaller", "sniper", "mp"].pick_random(), "uid": -6400 - out.size(), "captive": true})
	return out


## The numbers in a card's words.
static func _say(words: String) -> String:
	return words.format({"n": live.free.size(), "of": live.held.size(), "support": "Support: %s. " % ("38th Armoured Division, 1 tank" if live.armour else ("supply truck" if live.truck else "none"))})


## You call it off between two jobs: whoever hasn't gone yet stays aboard.
static func call_off() -> void:
	live.off = true
	for j in live.jobs:
		if j.went == "":
			j.went = "skip"


static func won() -> bool:
	return job(OPS[live.kind].main).went in ["clean", "messy"]


# ================================================================ without playing it

## The dice for the job that comes now.
static func dice() -> void:
	var set_up := next()
	if set_up.is_empty():
		return
	var j: Dictionary = live.jobs[live.at]
	var edge: Dictionary = set_up.edge
	# (The same men as in a battle: another regiment's take places of yours, and
	# whoever has to stay aboard for them comes to no harm.)
	var ours := []
	for e in set_up.men:
		var full: int = 3 + int(Game.rank_info(String(e.t.rank)).hp) + int(e.t.get("armour", 0))
		ours.append({"t": e.t, "hp": maxi(1, full - lack(e.t)), "of": full})
	var going: Array = set_up.men.filter(func(e): return int(e.army) != -3).map(func(e): return e.t)
	var theirs_too: Array = set_up.men.filter(func(e): return int(e.army) == -3).map(func(e): return e.t)
	var theirs: Array = j.foes.map(func(e): return {"t": e.t, "army": e.army, "hp": 3 + int(Game.rank_info(String(e.t.rank)).hp) + DroidKinds.lead(e.t)})
	for k in int(edge.get("rush", 0)):
		theirs.append({"t": {"rank": "private"}, "army": -1, "hp": 3})
	var many := theirs.size()
	var lucky := 55
	if edge.get("known", "") != "" or int(edge.get("alert", 0)) > 0:
		lucky -= 30
	if good_at(j, j.id):
		lucky += 25
	if edge.get("armour", false):
		lucky += 15
	if edge.get("truck", false):
		lucky += 8
	if edge.get("tank", false):
		lucky -= 15
	if not live.help.is_empty():
		lucky += 12
	var sure := randi() % 100 < lucky
	var before := ours.size()
	var fell := []
	var kills := {}
	# (Whoever has the jump on the other side shoots first.)
	var order := [REP, CIS] if edge.get("known", "") == "" else [CIS, REP]
	for r in 12:
		for side in order:
			var foes: Array = theirs if side == REP else ours
			for u in (ours if side == REP else theirs):
				if foes.is_empty():
					break
				var aim: int = (60 if side == REP else 20) + int(Game.rank_info(String(u.t.rank)).bonus)
				if randi() % 100 < aim:
					var hit: Dictionary = foes.pick_random()
					hit.hp -= 2
					if hit.hp <= 0:
						foes.erase(hit)
						if side == REP:
							kills[u.t.uid] = int(kills.get(u.t.uid, 0)) + 1
							fell.append(hit)
		if ours.is_empty() or theirs.is_empty() or sure and JOBS[j.id].get("quiet", false) and r >= 1:
			break
	var ok := not ours.is_empty() and (theirs.is_empty() or sure)
	if j.id == "docks":
		live.caught = ok
	if j.id == "cells":
		_free_men("cells", live.held.slice(0, live.held.size() - (0 if sure else randi() % 2)) if ok else [], ok)
	var lost_one := false
	if j.id == "lift":
		lost_one = live.free.size() > 1 and not sure and randi() % 2 == 0
		_free_men("lift", live.free.slice(0, live.free.size() - (1 if lost_one else 0)), ok)
	var up: Array = ours.map(func(u): return u.t)
	for u in ours:
		_note(u.t, int(u.hp), int(u.of))
	j.kits = 2 * ours.filter(func(u): return Classes.of(u.t) == "medic").size()
	live.out.append_array((going + theirs_too).filter(func(t): return not up.has(t)))
	var went := "lost" if not ok else ("clean" if sure and ours.size() * 3 >= before * 2 else "messy")
	if j.id == "lift" and ok:
		went = "messy" if lost_one else "clean"      # (it's about the prisoners: Mission.clean)
	var men: Array = going.map(func(t): return {"t": t, "kills": int(kills.get(t.uid, 0)), "rank": RankRules.step(t), "down": not up.has(t), "army": j.army})
	var pay: Dictionary = set_up.own.get("pay", Mission.KINDS[set_up.kind].pay)
	if not live.test:
		for t in going:
			if up.has(t):
				Game.award_xp(t, (2 if ok else 1) + int(kills.get(t.uid, 0)), true)
			Game.log_fight(t, live.pid, ok, int(kills.get(t.uid, 0)), not up.has(t))
		if ok:
			Game.battle_spoils(live.pid, pay.merged({"intel": []}), [], int(j.army), String(j.sq.get("name", "")))
	_settle(j, went, j.men.filter(func(t): return up.has(t) or not going.has(t)), fell.filter(func(u): return int(u.army) >= 0).map(func(u): return u.t),
		{"won": ok, "place": Game.planets[live.pid].name, "foes": many - theirs.size(), "foes_left": theirs.size(), "droids": true, "men": men, "kind": set_up.kind,
			"credits": int(pay.get("credits", 0)) if ok else 0, "supplies": int(pay.get("supplies", 0)) if ok else 0})


# ================================================================ the cards

## The jobs as the row of steps on a card: [{icon, name, word, state}], state is
## "clean", "messy", "lost", "skip", "next" or "later".
static func steps() -> Array:
	var out := []
	var now := coming()
	for i in live.jobs.size():
		var j: Dictionary = live.jobs[i]
		var s := String(j.went)
		if s == "":
			s = "next" if i == now else "later"
		out.append({"icon": JOBS[j.id].icon, "name": JOBS[j.id].name, "state": s,
			"word": _say(String(_then(j.id, s).get("state", STATE.get(s, j.sq.get("name", "")))))})
	return out


## The card between two jobs: who's hurt, and what is waiting for the next team.
static func between() -> Dictionary:
	var j: Dictionary = live.jobs[live.at]
	j.report.grazed = health(j.men) < 100 or int(j.get("used", 0)) > 0
	var card := BattleReport.ground(j.report)
	var row := _then(j.id, j.went)
	card.title = _say(String(row.title))
	card.sub = "%s: %s, %s" % [OPS[live.kind].title, Game.planets[live.pid].name, String(j.sq.get("name", ""))]
	card.steps = steps()
	j.told = true
	card.gains = card.gains.filter(func(g): return not g[0] in ["flag", "med"])
	var hurt: int = j.men.filter(func(t): return live.out.any(func(o): return is_same(o, t))).size()
	if int(j.get("used", 0)) > 0:
		card.gains.push_front(["med", "Medkits used aboard: %d" % int(j.used)])
	if hurt > 0:
		card.gains.push_front(["med", "Medbay: %d" % hurt])
	var i := coming()
	if i >= 0:
		var n: Dictionary = live.jobs[i]
		var from := _last_of(i)
		card.next = "Next up: %s%s. %s" % [n.sq.get("name", ""), " (%d/%d men, health %d%%, LAAT from: %s)" % [n.men.size(), n.team.men.size(), health(n.men), JOBS[from.id].name] if not from.is_empty() else "",
			_say(String(_left_by(i).get("word", "")))]
	return card


## What the button to the next job says, and the one that calls it off.
static func go_word() -> String:
	return "Deploy %s" % live.jobs[coming()].sq.get("name", "next detachment")


static func stop_word() -> String:
	if won() and not live.free.is_empty():
		return "End mission (extract %d of %d)" % [_unheld(), live.free.size()]
	if won() and OPS[live.kind].get("counter", false):
		return "End mission (droids land)"
	return "End mission" if won() else "Abort mission"


## With nobody to hold the landing zone only half of the prisoners get away.
static func _unheld() -> int:
	return live.free.size() / 2


## It's over: the world changes hands (or doesn't), and what became of their
## commander or the prisoners. Returns the card for all of it.
static func finish() -> Dictionary:
	var pid: String = live.pid
	var op: Dictionary = OPS[live.kind]
	var place := String(Game.planets[pid].name)
	var ok := won()
	var out: bool = live.off and job(op.main).went == "skip"      # (called off before the job that counts)
	var lines := []
	var kind := ""               # (what Minks has to say about it: Debrief.WON_KIND)
	var name := ""
	if op.get("chief", false):
		var caught := _settle_chief(ok, lines)
		name = chief_name()
		if ok:
			kind = "raid" if caught else "raid_away"
	if not live.held.is_empty():
		_settle_prisoners(lines)
		if ok:
			kind = "prison" if not live.free.is_empty() else "prison_lost"
	var held_on: bool = op.get("counter", false) and job("counter").went in ["clean", "messy"]
	if op.get("counter", false) and ok:
		kind = "siege" if held_on else "siege_hot"
	if op.get("armour", false) and ok:
		kind = "city"
	if not live.test:
		lines.append_array(Contacts.joint_over(pid, ok, live.kind, live.get("wreck", false)))
		var p: Dictionary = Game.planets[pid]
		var keep := {}
		for a in Game.armies_at(pid):
			keep[a.id] = []
			for sq in a.squads:
				if a.faction == REP or not ok:
					keep[a.id].append_array(sq.troopers)
		p.erase("op")
		p.mission = JOBS[op.main].kind
		Mission.done_at(pid)
		Game.flags["ops"] = int(Game.flags.get("ops", 0)) + 1
		Game.flags["op_last"] = live.kind
		Game.apply_battle(pid, keep, REP if ok else CIS)
		if ok:
			p.erase("beat_us")
		elif not held_on:
			p.beat_us = true
		if op.get("counter", false) and ok:
			_settle_ground(pid, held_on)
	if op.get("counter", false) and not out:
		if ok:
			lines.append(["check", "Droid counterattacks: none for %d turns" % CALM] if held_on else ["droid", "Droid army landed: %s" % place])
		elif held_on:
			lines.append(["check", "Retreat covered"])
	var spoils := {"credits": 0, "supplies": 0}
	for j in live.jobs:
		if not j.get("told", false):       # (who took over, who moved up: RankRules.home)
			lines.append_array(j.get("report", {}).get("lines", []))
		for k in spoils:
			spoils[k] += int(j.get("report", {}).get(k, 0))
	var card := BattleReport.ground({"won": ok, "place": place, "foes": live.foes, "foes_left": 0, "droids": true, "men": live.men, "test": live.test, "lines": lines, "grazed": not live.hurt.is_empty(),
		"credits": spoils.credits, "supplies": spoils.supplies, "kind": kind, "name": name,
		"title": "%s: %s" % [op.won if ok else (op.aborted if out else op.failed), place]})
	card.steps = steps()
	card.sub = op.title
	live = {}
	return card


## The ground they fought for afterwards: nobody comes back for it for a while,
## or a droid army is on it already and has to be beaten again.
static func _settle_ground(pid: String, held_on: bool) -> void:
	if held_on:
		Game.planets[pid].calm = int(Game.turn) + CALM
		return
	var a := Game.add_army(Game.make_droid_army(1), CIS, pid)
	a.name = "Counter-attack"
	Game.planets[pid].op = ""      # (an ordinary fight this time, against the ones who landed)
	Game._report("Droid army landed: %s" % Game.planets[pid].name, "counter", {"planet": Game.planets[pid].name})


## Their commander: caught, away, or still in charge. True if he was caught.
static func _settle_chief(ok: bool, lines: Array) -> bool:
	var caught: bool = live.get("caught", false) and job("docks").get("went", "skip") != "skip"
	var chief: Dictionary = live.chief.t
	if not live.test:
		if caught:
			Game.droids_gone(live.pid, [chief])
			live.bounty = Game._general_down(chief)
		elif ok:
			if int(live.chief.army) >= 0:
				Game.droids_gone(live.pid, [chief])
			_got_away(chief, live.pid)
	if caught:
		lines.append(["star", "%s eliminated%s" % [chief_name(), ": +%d credits" % int(live.bounty) if int(live.bounty) > 0 else ""]])
	elif ok:
		lines.append(["ship", "%s escaped" % chief_name()])
	return caught


## The prisoners who made it join you (in a tracker campaign strangers are
## flown home instead: Game.battle_spoils).
static func _settle_prisoners(lines: Array) -> void:
	if job("lift").went == "skip":
		live.free = live.free.slice(0, _unheld())
	if live.held.size() > 0 and job(OPS[live.kind].main).went != "skip":
		lines.append(["person" if not live.free.is_empty() else "x", "Prisoners extracted: %d/%d" % [live.free.size(), live.held.size()]])
	if live.test:
		return
	var home := {}
	for e in live.teams:
		if home.is_empty() or e.sq.troopers.size() < home.sq.troopers.size():
			home = e
	var a := Game.army_by_id(int(home.army))
	var p: Dictionary = Game.planets[live.pid]
	var back := []               # your own, by name
	var joined := {}             # {detachment: how many strangers}
	for t in live.held:
		var ours: bool = p.get("captives", []).any(func(sq): return sq.troopers.any(func(o): return is_same(o, t)))
		t.erase("captive")
		if not live.free.any(func(f): return is_same(f, t)):
			continue
		if not ours:
			var where := _room_for(a, home.sq, t)
			Game.battle_spoils(live.pid, {}, [t], int(home.army), where)
			joined[where] = int(joined.get(where, 0)) + 1
			continue
		back.append(String(t.name))
		for sq in p.captives:
			sq.troopers = sq.troopers.filter(func(o): return not is_same(o, t))
		p.captives = p.captives.filter(func(sq): return not sq.troopers.is_empty())
		if not a.is_empty():
			t.erase("lead")
			var to := _room_for(a, home.sq, t)
			for sq in a.squads:
				if String(sq.name) == to:
					sq.troopers.append(t)
					Game._log("Prisoner returned: %s, %s (held on %s)" % [t.name, to, p.name])
					break
	if not back.is_empty():
		lines.append(["star", "Returned: %s" % ", ".join(back)])
		Directives.on_event("rescued", {"planet": p.name})   # (the strangers count in Game.battle_spoils)
	for sq in joined:
		if Game.json_led:
			lines.append(["credit", "Rescue bounty: %d credits" % (int(joined[sq]) * Game.RESCUE_BOUNTY)])
		elif sq != "":
			lines.append(["star", "Joined %s: %d" % [sq, joined[sq]]])


## The name of the detachment a freed man goes to: this one if it has room.
static func _room_for(a: Dictionary, sq: Dictionary, t: Dictionary) -> String:
	if a.is_empty():
		return ""
	if a.squads.any(func(s): return is_same(s, sq)) and RankRules.team_problem(t, sq) == "":
		return String(sq.name)
	return String(Game.reserves_of(a).name)


# ================================================================ the one who got away

static func _got_away(t: Dictionary, pid: String) -> void:
	t.fled = int(t.get("fled", 0)) + 1
	t.erase("home")
	if not Game.flags.has("runaways"):
		Game.flags["runaways"] = []
	Game.flags.runaways.append({"t": t, "from": pid, "due": int(Game.turn) + randi_range(HOME_AGAIN[0], HOME_AGAIN[1])})


## Every turn: one whose time has come takes over another droid world. It is a
## base raid again, and he is the one running for the shuttle.
static func tick() -> void:
	var away: Array = Game.flags.get("runaways", [])
	for r in away.duplicate():
		if int(r.due) > int(Game.turn):
			continue
		var pid := _new_post(String(r.from))
		if pid == "":
			r.due = int(Game.turn) + 10
			continue
		away.erase(r)
		var guard: Array = Game.make_droid_army(1).squads[0].troopers.slice(0, 3)
		var sq := {"name": "%s's guard" % String(r.t.name).replace("Tactical droid ", ""), "troopers": [r.t] + guard}
		r.t.erase("uid")
		Game.enlist(Game.armies_at(pid, CIS)[0], sq)
		var p: Dictionary = Game.planets[pid]
		p.op = "raid"
		p.erase("mission")
		Game._report("%s sighted on %s. Last seen: %s." % [r.t.name, p.name, Game.planets[r.from].name], "runaway", {"name": r.t.name, "from": Game.planets[r.from].name, "planet": p.name, "pid": pid})


## The droid world with troops on it, and no general yet, nearest to ours.
static func _new_post(from: String) -> String:
	var best := ""
	var far := INF
	for pid in Game.planets:
		var p: Dictionary = Game.planets[pid]
		if pid == from or Contacts.joint_at(pid) != "" or p.get("owner", "") != CIS or p.get("kind", "") == "station" or Game.battles.has(pid) or not Game.armies_at(pid, REP).is_empty():
			continue
		var here := Game.armies_at(pid, CIS)
		if here.is_empty() or here.any(func(a): return a.squads.any(func(s): return s.troopers.any(func(t): return t.get("boss", false)))):
			continue
		var d := INF
		for o in Game.planets.values():
			if o.get("owner", "") == REP:
				d = minf(d, (o.pos as Vector2).distance_to(p.pos))
		if d < far or best == "":
			far = d
			best = pid
	return best
