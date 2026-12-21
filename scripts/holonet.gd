class_name Holonet
extends RefCounted
## Chime's holonet office (Casper, Dec 18: "move all the propaganda management
## for worlds you control, and all the reputation related stuff ... give all
## of this stuff to PTE Chime"). Commander Minks used to do this from the
## planet panel; now Chime runs it from his console, with a proper office
## screen (holonet_office.gd):
##   - one-off visits on a world you hold (walk the markets, meet the
##     officials, a relief convoy),
##   - holonet campaigns that run for a day on one world (Chime can run 2 at
##     once, 3 once he's a Lance Corporal),
##   - a local voice: someone from the world who speaks for you, so its mood
##     settles at Friendly instead of Calm,
##   - outreach to unclaimed worlds: beam the word before you go, and a
##     sympathetic world (30+) joins in half the time and keeps the goodwill,
##   - the Senate's holonet broadcasts and the requisition trips (senate.gd,
##     envoy.gd) live in the same office.
## World state sits on the planet dictionary (saved with it): campaign,
## voice, calm_until, talk_cd, rep_log.

const WHO := "chime"

## One-off things to do on a world you hold. cd in hours.
const ACTIONS := {
	"markets": {"name": "Walk the markets yourself", "credits": 0, "supplies": 0, "rep": 5, "cd": 6.0, "risky": true, "ship": true,
		"chime": "People like seeing who's in charge, sir. I'll set up the visit and Tessek goes with you. You might get heckled.",
		"done": "You spend the afternoon in the markets of %s, listening."},
	"officials": {"name": "Meet the local officials", "credits": 0, "supplies": 15, "rep": 12, "cd": 24.0,
		"chime": "The governor's office wants a meeting. Bring a crate of supplies for their hospitals and they'll remember it.",
		"done": "The governor of %s shakes your hand for the holonews."},
	"relief": {"name": "Send a relief convoy", "credits": 40, "supplies": 25, "rep": 10, "cd": 24.0, "calm": 24.0,
		"chime": "Food, medpacs, water filters. Nobody sabotages the people who fixed their water. Quiet for a day, at least.",
		"done": "A relief convoy lands on %s. The queues are long and the mood is good. No unrest there for 24 hours."},
}

## Holonet campaigns: a day of work on one world. rep lands a bit at a time.
const CAMPAIGNS := {
	"hearts": {"name": "Hearts and minds", "credits": 90, "rep": 16, "hours": 24.0,
		"about": "+16 reputation over 24 hours.",
		"chime": "Posters, broadcasts, the lads helping out in town. Slow, but it sticks."},
	"volunteers": {"name": "Volunteer drive", "credits": 60, "rep": 6, "hours": 24.0, "supplies": 1,
		"about": "+6 reputation, and the world sends +1 supplies every 30 minutes while it runs.",
		"chime": "We ask people to pitch in. They bring crates to the depot and feel part of it. Hunker says we should ask for caf."},
	"vigilance": {"name": "Stay vigilant", "credits": 70, "rep": 6, "hours": 24.0, "calm": true,
		"about": "+6 reputation, and no sabotage, protests or rebel hires there while it runs.",
		"chime": "Wanted posters for saboteurs, a tip line, patrols where people can see them. Keeps the troublemakers quiet."},
}
const CAMPAIGN_STEP := 3.0 * 3600.0     # the reputation lands in 8 steps
const SLOTS := 2                         # campaigns at once (+1 once he's promoted)

## A local voice: once per world. Its mood drifts up to Friendly, not Calm.
const VOICE := {"credits": 150, "floor": 40}
const VOICES := ["Mira Toll", "Dovan Reik", "Essa Quill", "Baro Venn", "Lisle Durran", "Jory Halde", "Nell Arvo", "Pash Orrin"]

## Outreach to an unclaimed world.
const OUTREACH := {"name": "Beam the word", "credits": 50, "rep": 15, "cd": 12.0, "cap": 60,
	"chime": "We point the holonet at them: what life looks like under the Republic. If they like what they see, they'll open the gates."}
const SYMPATHETIC := 30     # an unclaimed world this keen joins in half the time


# ================================================================ worlds

static func mine() -> Array:
	var out := []
	for pid in Game.planets:
		var p: Dictionary = Game.planets[pid]
		if p.owner == Game.REPUBLIC and p.get("kind", "") != "station":
			out.append(pid)
	return out


static func unclaimed() -> Array:
	var out := []
	for pid in Game.planets:
		var p: Dictionary = Game.planets[pid]
		if p.owner == Game.NEUTRAL and p.get("kind", "") != "station":
			out.append(pid)
	return out


static func wait(p: Dictionary, id: String) -> float:
	return maxf(0.0, float(p.get("talk_cd", {}).get(id, 0.0)) - Game._now())


static func _cool(p: Dictionary, id: String, hours: float) -> void:
	if not p.has("talk_cd"):
		p.talk_cd = {}
	p.talk_cd[id] = Game._now() + hours * 3600.0


## Why this can't be done right now ("" = it can).
static func action_problem(pid: String, id: String) -> String:
	var p: Dictionary = Game.planets[pid]
	var t: Dictionary = ACTIONS[id]
	if p.owner != Game.REPUBLIC:
		return "Only worlds under your command"
	if wait(p, id) > 0.0:
		return "Again in %s" % Game.duration_text(wait(p, id))
	if t.get("ship", false) and Game.republic_ships_at(pid).is_empty():
		return "Needs one of your ships in orbit"
	if int(Game.credits[Game.REPUBLIC]) < Game.econ.price(int(t.credits), p) or Game.econ.supplies() < int(t.supplies):
		return "Not enough credits or supplies"
	return ""


## Do one of the one-off actions. Returns what happened.
static func act(pid: String, id: String) -> String:
	var why := action_problem(pid, id)
	if why != "":
		return why + "."
	var p: Dictionary = Game.planets[pid]
	var t: Dictionary = ACTIONS[id]
	if not Game.econ.spend(Game.econ.price(int(t.credits), p), int(t.supplies)):
		return "Not enough credits or supplies."
	_cool(p, id, float(t.cd))
	var gain := int(t.rep)
	var line: String = t.done % p.name
	if t.get("risky", false):
		var roll := randf()
		if roll < 0.2:
			gain = -2
			line += " Someone throws a ration bar at you. Not everyone's convinced."
		elif roll > 0.8:
			gain = 12
			line += " A crowd gathers and cheers. Word spreads fast."
	if t.has("calm"):
		p.calm_until = maxf(float(p.get("calm_until", 0.0)), Game._now() + float(t.calm) * 3600.0)
	Game.econ.add_rep(p, gain, t.name)
	ChipStory.note("propaganda")
	Game.queue_save()
	Game.changed.emit()
	return "%s Reputation %s%d (%s)." % [line, "+" if gain >= 0 else "", gain, Game.econ.rep_name(p)]


# ================================================================ campaigns

static func slots() -> int:
	return SLOTS + (1 if Envoy.promoted(WHO) else 0)


static func running() -> Array:
	var out := []
	for pid in Game.planets:
		if not Game.planets[pid].get("campaign", {}).is_empty():
			out.append(pid)
	return out


static func campaign_of(p: Dictionary) -> Dictionary:
	return p.get("campaign", {})


static func campaign_problem(pid: String, id: String) -> String:
	var p: Dictionary = Game.planets[pid]
	var c: Dictionary = CAMPAIGNS[id]
	if p.owner != Game.REPUBLIC:
		return "Only worlds under your command"
	if not campaign_of(p).is_empty():
		return "A campaign is already running here"
	if running().size() >= slots():
		return "Chime is running %d already (his limit)" % slots()
	if int(Game.credits[Game.REPUBLIC]) < Game.econ.price(int(c.credits), p):
		return "Not enough credits"
	return ""


static func start_campaign(pid: String, id: String) -> String:
	var why := campaign_problem(pid, id)
	if why != "":
		return why + "."
	var p: Dictionary = Game.planets[pid]
	var c: Dictionary = CAMPAIGNS[id]
	if not Game.econ.spend(Game.econ.price(int(c.credits), p), 0):
		return "Not enough credits."
	var now := Game._now()
	p.campaign = {"id": id, "until": now + float(c.hours) * 3600.0, "next_at": now + CAMPAIGN_STEP, "left": int(c.rep), "got": 0}
	ChipStory.note("propaganda")
	Game.queue_save()
	Game.changed.emit()
	return "%s starts on %s. It runs for %s." % [c.name, p.name, Game.duration_text(float(c.hours) * 3600.0)]


## A campaign's running effects (economy.gd asks).
static func campaign_supplies(p: Dictionary) -> int:
	var c := campaign_of(p)
	return int(CAMPAIGNS.get(String(c.get("id", "")), {}).get("supplies", 0)) if not c.is_empty() else 0


## No unrest on this world right now (relief convoy, Stay vigilant).
static func calm(p: Dictionary) -> bool:
	if Game._now() < float(p.get("calm_until", 0.0)):
		return true
	var c := campaign_of(p)
	return not c.is_empty() and CAMPAIGNS.get(String(c.id), {}).get("calm", false)


## Every second: campaign steps and endings.
static func tick(now: float, paused: bool) -> void:
	if Game.phase != "campaign" or paused or Game.game_over != "":
		return
	for pid in Game.planets:
		var p: Dictionary = Game.planets[pid]
		var c := campaign_of(p)
		if c.is_empty():
			continue
		var info: Dictionary = CAMPAIGNS.get(String(c.id), {})
		if p.owner != Game.REPUBLIC or info.is_empty():
			p.erase("campaign")      # the world fell: the campaign's off
			continue
		var steps := int(round(float(info.hours) * 3600.0 / CAMPAIGN_STEP))
		var per := maxi(1, int(ceil(float(info.rep) / float(maxi(1, steps)))))
		while now >= float(c.next_at) and int(c.left) > 0:
			var n := mini(per, int(c.left))
			c.left = int(c.left) - n
			c.got = int(c.get("got", 0)) + n
			c.next_at = float(c.next_at) + CAMPAIGN_STEP
			Game.econ.add_rep(p, n, String(info.name))
		if now >= float(c.until):
			if int(c.left) > 0:
				Game.econ.add_rep(p, int(c.left), String(info.name))
				c.got = int(c.get("got", 0)) + int(c.left)
			p.erase("campaign")
			Game._log("%s on %s has wrapped up: reputation +%d (%s)." % [info.name, p.name, int(c.got), Game.econ.rep_name(p)],
				"campaign_done", {"who": WHO, "name": info.name, "planet": p.name, "pid": pid})
			Game.changed.emit()


## The war was paused: campaigns wait too.
static func shift(secs: float) -> void:
	for p in Game.planets.values():
		var c: Dictionary = p.get("campaign", {})
		if not c.is_empty():
			c.until = float(c.until) + secs
			c.next_at = float(c.next_at) + secs
		if p.has("calm_until"):
			p.calm_until = float(p.calm_until) + secs


# ================================================================ local voice

static func voice_name(pid: String) -> String:
	return VOICES[absi(hash(pid)) % VOICES.size()]


static func voice_problem(pid: String) -> String:
	var p: Dictionary = Game.planets[pid]
	if p.owner != Game.REPUBLIC:
		return "Only worlds under your command"
	if p.get("voice", false):
		return "Already speaks for you"
	if Game.econ.rep(p) < -20:
		return "Nobody here will speak for us yet (needs Uneasy or better)"
	if int(Game.credits[Game.REPUBLIC]) < int(VOICE.credits):
		return "Not enough credits"
	return ""


static func hire_voice(pid: String) -> String:
	var why := voice_problem(pid)
	if why != "":
		return why + "."
	if not Game.econ.spend(int(VOICE.credits), 0):
		return "Not enough credits."
	var p: Dictionary = Game.planets[pid]
	p.voice = true
	Game.econ.add_rep(p, 3, "%s speaks for you" % voice_name(pid))
	ChipStory.note("propaganda")
	Game.queue_save()
	Game.changed.emit()
	return "%s will speak for the Republic on %s. Its mood will settle at Friendly from now on." % [voice_name(pid), p.name]


# ================================================================ outreach

## An unclaimed world that wants to join: half the time to claim.
static func sympathetic(p: Dictionary) -> bool:
	return p.owner == Game.NEUTRAL and Game.econ.rep(p) >= SYMPATHETIC


static func outreach_problem(pid: String) -> String:
	var p: Dictionary = Game.planets[pid]
	if p.owner != Game.NEUTRAL:
		return "Only unclaimed worlds"
	if wait(p, "outreach") > 0.0:
		return "Again in %s" % Game.duration_text(wait(p, "outreach"))
	if Game.econ.rep(p) >= int(OUTREACH.cap):
		return "They've heard all we can tell them: go and claim it"
	if int(Game.credits[Game.REPUBLIC]) < int(OUTREACH.credits):
		return "Not enough credits"
	return ""


static func outreach(pid: String) -> String:
	var why := outreach_problem(pid)
	if why != "":
		return why + "."
	if not Game.econ.spend(int(OUTREACH.credits), 0):
		return "Not enough credits."
	var p: Dictionary = Game.planets[pid]
	_cool(p, "outreach", float(OUTREACH.cd))
	var was := sympathetic(p)
	var gain := mini(int(OUTREACH.rep), int(OUTREACH.cap) - Game.econ.rep(p))
	Game.econ.add_rep(p, gain, OUTREACH.name)
	ChipStory.note("propaganda")
	Game.queue_save()
	Game.changed.emit()
	var out := "The holonet reaches %s: opinion of the Republic %+d (%s)." % [p.name, gain, Game.econ.rep_name(p)]
	if sympathetic(p) and not was:
		out += " They're sympathetic now: claim it in half the time, and they'll stay friendly."
	return out


# ================================================================ reading

## What a world's mood does, for the office and the planet views.
static func effects(p: Dictionary) -> Array:
	var E = Game.econ
	var out := []
	var inc: float = E.income_mult(p)
	var cost: float = E.cost_mult(p)
	out.append(["INCOME", "×%.2f" % inc, Color("6fd07a") if inc > 1.0 else (UITheme.ACCENT if inc < 1.0 else UITheme.TEXT)])
	out.append(["PRICES", "×%.2f" % cost, Color("6fd07a") if cost < 1.0 else (UITheme.ACCENT if cost > 1.0 else UITheme.TEXT)])
	out.append(["SUPPLIES", "+%d every 30 min" % E.supply_of(p), UITheme.TEXT])
	var m: float = Senate.MOOD.get(E.rep_name(p), 0.0)
	out.append(["SENATE", ("%+.1f support every 6 h" % m) if m != 0.0 else "No effect", Color("6fd07a") if m > 0.0 else (UITheme.ACCENT if m < 0.0 else UITheme.MUTED)])
	var r: int = E.rep(p)
	var unrest := "None"
	var ucol := UITheme.MUTED
	if calm(p):
		unrest = "Calm for now (Chime's work)"
	elif r <= -50:
		unrest = "Sabotage, and rebels may hire droids"
		ucol = UITheme.ACCENT
	elif r <= -20:
		unrest = "Sabotage and protests"
		ucol = UITheme.GOLD
	out.append(["UNREST", unrest, ucol])
	if r >= 60:
		out.append(["GIFTS", "Merchants sometimes send credits", Color("6fd07a")])
	return out


## A short line from Chime about a world's mood.
static func opener(p: Dictionary) -> String:
	var r: int = Game.econ.rep(p)
	if p.owner == Game.NEUTRAL:
		if r >= SYMPATHETIC:
			return "They want to join, sir. Get a ship there and it's ours twice as fast."
		if r > 0:
			return "They've heard of us. They're curious, not convinced."
		return "Nobody there has heard of Dawnbreaker Company. Yet."
	if r >= 70:
		return "They love us down there, sir. The lads get free caf in every cantina."
	if r >= 40:
		return "Friendly. A bit more and they'll be loyal."
	if r >= 10:
		return "Calm enough. Nobody's cheering yet."
	if r > -20:
		return "Uneasy. They don't know what we want from them."
	if r > -50:
		return "They don't trust us. Prices are creeping up and there's talk of trouble."
	return "This one's close to rebellion, sir. Someone's been paying droid mercs. We need to fix it, fast."


## Something for the top bar / side tab: a campaign finished and nothing
## is running while a slot is free, etc. Kept simple: Chime has news.
static func attention() -> bool:
	return Envoy.has_news(WHO) or Envoy.there()
