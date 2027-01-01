class_name BriefLines
extends RefCounted
## What is said in the briefing (CineBrief), for each mission with three jobs
## (Operation.OPS), and when. WHEN is the moment in the picture a line belongs
## to; a set has its lines in the same order.

## [seconds, who says it, and where his box sits (CineSay): `low` in the
## picture or over him, how far to his right its middle is, and the second it is
## gone by]. Without that a line is down before the picture cuts to something
## else, or, if it runs "on" over the cut, before the next one.
const WHEN := [
	[4.7, "minks", true, 0.0, "on"],     # the men round the map, and it comes up
	[9.0, "minks", true, -230.0],        # his hand goes out low over it
	[12.1, "minks", true, -230.0],       # and across to the tower
	[15.15, "minks", true, -230.0],      # he straightens
	[18.7, "minks", true, -110.0],       # his fist shuts
	[21.9, "you", true, 0.0],            # up to the first man
	[26.1, "you", true, 0.0],            # and to all of them
	[32.6, "two", true, 0.0],
	[35.25, "minks", false, 0.0],        # down at the map
	[38.6, "minks", true, 0.0],          # hands on his hips
	[42.4, "minks", true, 0.0],          # he turns to you
	[45.2, "you", true, 0.0],
	[48.05, "minks", true, 0.0],         # over his shoulder
	[53.2, "one", true, 0.0, 55.4],      # an arm up: aboard (and out of the way when they step up)
	[60.95, "pilot", true, 0.0, 63.3],   # her doors shut; he is done when his own lamps come on
]

const SETS := {
	"raid": [
		"This is their base. High walls, one gate, and one commander inside.",
		"First team slices the gate. Quietly.",
		"Second team goes through it and takes the base.",
		"Third team has the docks. He will run.",
		"He does not get off this world.",
		"{one}, the gate is yours.",
		"If they hear you, the next team pays.",
		"And if it won't open, sir?",
		"Then you knock. Here, where the wall's thinnest.",
		"Do yours clean, and your brothers have an easier day.",
		"Anything to add, General?",
		"Everybody comes back.",
		"You heard the General. I'll be counting.",
		"That's us. Mount up!",
		"Doors shut. Hold on to something.",
	],
	"prison": [
		"A Separatist prison. Three of ours are in there.",
		"First team takes the power station, all three generators.",
		"No power, no locks. Second team gets them out.",
		"Third team holds the landing zone for them.",
		"We don't leave anybody in there.",
		"{one}, you put the lights out.",
		"If they work out why, the cells get harder.",
		"What if the doors stay shut, sir?",
		"Then you go in here and open them by hand.",
		"They've waited a long while for somebody. Let's be the somebody.",
		"Anything to add, General?",
		"Bring them home. And yourselves.",
		"Three more than we send. I'll be counting.",
		"That's us. Mount up!",
		"Doors shut. Three seats kept free.",
	],
	"gun": [
		"Their siege gun. Nothing of ours is safe while it stands.",
		"First team takes the shield. Stops bolts, not men.",
		"Second team puts three charges on the gun.",
		"Third team holds it. They'll want it back.",
		"It fires on nobody else after today.",
		"{one}, the shield is yours.",
		"While it's up, I can't help anybody from orbit.",
		"How long do the charges run, sir?",
		"Long enough to get clear. Not to admire it.",
		"Then dig in. Half their garrison will come and look.",
		"Anything to add, General?",
		"When it goes, I want everybody behind something.",
		"You heard the General. I'll be counting.",
		"That's us. Mount up!",
		"We keep low till that gun's gone.",
	],
	"city": [
		"The city. They've had it long enough.",
		"First team has the bridge. Careful, it's wired.",
		"Second team has the main street. And two tanks.",
		"Third team takes the command post and stays.",
		"When that post falls, the city's ours.",
		"{one}, I want that bridge in one piece.",
		"If it goes down, nothing heavy gets across.",
		"And the tanks, sir?",
		"They keep to this street. Hit them from the side.",
		"There are people living down there. Look before you shoot.",
		"Anything to add, General?",
		"Take it back for them. Then come home.",
		"You heard the General. I'll be counting.",
		"That's us. Mount up!",
		"Doors shut. Hold on to something.",
	],
}

## The story's own: what the Admiral tells the 77th before they come for you.
const CONVOY := [
	"A Separatist convoy. Three warships, and a transport in the middle.",
	"One of our generals is aboard. In stasis.",
	"Right there. That's where you go in.",
	"We're the closest. So it's our job.",
	"They don't get to keep him.",
	"{one}, the General's all yours.",
	"Rook, you've got the hatch. Uro, keep them busy.",
	"How many droids aboard, sir?",
	"Too many to fight. In here, and straight back out.",
	"I know every name in this hangar. I want them all back.",
	"Anything to add, Commander?",
	"Nobody gets left behind. Him included.",
	"Then go and get him.",
	"That's us. Mount up!",
	"Doors shut. Next stop, the Mixoo-1.",
]

const YOU := {"title": "You", "voice": "you"}
const PILOT := {"title": "Pilot", "voice": "clone4"}
const STANDS := 1.25       ## seconds the whole line stands there, at least
const GONE := 0.1          ## and it is down this long before a cut


## What is said before a mission (Operation.live): its own lines, or the ones
## here. [] when it has none.
static func of(live: Dictionary) -> Array:
	return live.get("brief", {}).get("lines", SETS.get(live.kind, []))


## The same by the scene's kind.
static func by_kind(kind: String) -> Array:
	return CONVOY if kind == "convoy" else SETS.get(kind, SETS.raid)


## The lines for CineShot.says. `who`: role -> trooper · `over`: func(role)
## gives the place their box hangs over.
static func all(lines: Array, who: Dictionary, over: Callable) -> Array:
	var out := []
	var one: Dictionary = who.get("one", {})
	for i in WHEN.size():
		var at := float(WHEN[i][0])
		var role := String(WHEN[i][1])
		var till := _cut_after(at) - GONE
		if WHEN[i].size() > 4:
			till = float(WHEN[i][4]) if WHEN[i][4] is float else _cut_after(till + GONE) - GONE
		if i + 1 < WHEN.size():
			till = minf(till, float(WHEN[i + 1][0]))
		var e := {"at": at, "text": String(lines[i]).replace("{one}", CineSay.named(one).get_slice(" ", 1) if one.has("cast") else String(one.get("name", "Sergeant"))), "point": over.bind(role),
			"till": till, "most": till - at - STANDS, "low": WHEN[i][2], "aside": WHEN[i][3]}
		if not WHEN[i][2]:
			e["wide"] = 700.0       # (one long row: there is little room over anybody)
		var t: Dictionary = who.get(role, {})
		if t.has("cast") and not Cast.known(t.cast):
			# (nobody you know by name yet)
			e["by"] = {"title": "Trooper", "voice": Voice.of(t)}
		elif not t.is_empty():
			e["by"] = t
		else:
			match role:
				"you":
					e["by"] = YOU
				"pilot":
					e["by"] = PILOT
					e["radio"] = true
				"minks":
					e["by"] = {"cast": "minks", "name": "Minks", "rank": "commander"}
				_:
					e["by"] = {"title": "Trooper", "voice": "clone1" if role == "one" else "clone3"}
		out.append(e)
	return out


## The second of the first cut after `t`.
static func _cut_after(t: float) -> float:
	for v: Array in CineBrief.VIEWS:
		if float(v[0]) > t + 0.001:
			return float(v[0])
	return CineBrief.LONG
