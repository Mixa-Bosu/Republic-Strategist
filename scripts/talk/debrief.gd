class_name Debrief
extends RefCounted
## What's said at the bottom of a battle report. Commander Minks does the fights
## on the ground, Sergeant Hunker the ones in space and aboard crippled ships.
## They look at how it went before they open their mouths: the dead come first,
## then a beating, then whatever is worth a smile.
##
## {name} a man or ship, {n} how many, {k} kills, {rank} what he was made.

const WON_DEAD := ["We won it, sir. {name} didn't see it. I'll write his line tonight.",
	"The field's ours, and {name}'s gone. I'll go and sit with the others.",
	"There's a bunk empty tonight, sir. {name} was a good one."]
const WON_DEAD_MANY := ["We won, and I've got {n} lines to write tonight. Give me an hour, sir.",
	"That's {n} of ours for one field, sir. Let's make sure it was worth it."]
const LOST_DEAD := ["We lost the field and we lost {name}. Don't carry that by yourself, sir.",
	"{name} held on as long as he could, sir. So did the rest of them."]
const LOST_DEAD_MANY := ["We lost {n} men, sir. The field can wait. They come first tonight.",
	"I don't have the words yet, sir. {n} of them. Ask me tomorrow."]
const LOST_HURT := ["We got beaten, sir. But they're all still breathing, and that's the part I care about.",
	"The field will still be there when they can walk again, sir.",
	"I've had worse days, sir. So have you. We'll get them patched up and go again."]
const LOST_FIT := ["Everyone walked back aboard, sir. I'll take that over the field any day.",
	"No shame in it. Nobody's hurt, and we know what they've got now."]
const LOST_THEM := {"rescue": ["We didn't get him out, sir. That's on all of us, not just you."],
	"escort": ["We'd promised that scientist a ride home. I'll make the call to the family, sir."]}

# (They fell back, and one of ours is still in his cell.)
const LEFT_HIM := ["He'll have heard the gunship leave, sir. We're going back for him.",
	"One of ours is still in that cell. I'd like to be on the next gunship down, sir."]

const WON_FIT := ["Not a scratch on them, sir. I could get used to that.",
	"Everyone home, nobody hurt. Best kind of report there is.",
	"Clean as you like. Rook will say it was too easy. Ignore him."]
# (Nobody down, but it shows: `r.grazed`, in a mission with several jobs.)
const WON_GRAZED := ["Everyone's still on their feet, sir. A few dents in the armour, nothing worse.",
	"Some of them are limping, sir, and swearing they're not."]
const WON_ONE := ["We've got it, sir. I'll look in on {name} before lights out.",
	"Good work. {name} needs the med bay, and he'll tell you he doesn't.",
	"{name} took a hit, but he was telling jokes on the stretcher. He'll be fine."]
const WON_SOME := ["Good work, sir. {n} of them need patching up. I'll do the rounds.",
	"We took some knocks, but they're all coming home. Well done, sir."]
const WON_HARD := ["We did it, but they made us pay. I'll be in the med bay if you need me, sir.",
	"That was close, sir. {n} on stretchers. I'd like the next one quieter."]
const HERO := ["{name} dropped {k} of them, sir. I'd buy him a drink if we had any.",
	"Did you see {name} out there? {k} of them. He'll be unbearable at mess."]
const RANK := ["{name} made {rank} today. About time, sir."]
const WON_KIND := {"cannon": ["Both guns are scrap. The gunship pilots owe you a drink, sir."],
	"rescue": ["{freed}'s eating like he's never seen food before. Good to have him back, sir."],
	"hold": ["They didn't give up that landing zone, sir. Not one step."],
	"general": ["Their general's down. Rook wanted to keep the head. I said no."],
	"relay": ["The relay's still up. Chime says thank you, sir. Twice."],
	"escort": ["The scientist's aboard and hasn't stopped talking. Vale's taking notes."],
	"trench": ["The trench is ours, sir. Nobody's volunteering to clean the boots.",
		"They took it one shell hole at a time, sir. I've never been so proud of anyone that dirty."],
	"line": ["They wanted that trench badly, sir. They didn't get it.",
		"The line held, sir. They'd like a wash, a hot meal and dry socks. In that order."],
	"raid": ["The whole base, and {name} with it. That's a good day's work, sir.",
		"{name} was ten steps from his shuttle, sir. Ten steps. The squad won't stop telling it."],
	"raid_away": ["The base is ours, sir. {name} got off the ground, but he left everything else behind.",
		"{name} slipped away, sir. Let him run. We know what he looks like now."],
	"prison": ["They walked out of there on their own feet, sir. One of them asked if we had any caf.",
		"I've had a look at the men from the cells, sir. Thin, tired, and already asking for a rifle."],
	"prison_lost": ["The prison's ours, sir. The cells are empty, and not the way I wanted."],
	"siege": ["The gun's gone, and they couldn't take the hole back either. Hunker wants a piece of it for the hangar wall, sir.",
		"You could see that blast from up here, sir. The whole bridge crew cheered."],
	"siege_hot": ["The gun's scrap, sir, but they've put fresh droids down next to it. We're not done there."],
	"city": ["People came out to wave at the gunships, sir. First time in a while they had a reason to.",
		"The whole city, sir. Some kid gave one of ours a flower and now he won't take it off his helmet."]}

const BOARD_WON := ["Off our ship, every last one of them. Nicely done, sir."]
const BOARD_LOST := ["They got what they came for, sir. Next time we'll be waiting at the door."]

const SKY_WON := ["Every ship home, sir. Hunker's already telling it like he did it all himself.",
	"The whole fleet's still flying. You're getting good at this, sir."]
const SKY_WON_HURT := ["The {name}'s held together by paint and swearing, sir. Let's get her to a dock."]
const SKY_WON_LOST := ["The sky's ours, but the {name} is gone. She had a good crew.",
	"We won, sir. I'm still waiting to hear who got off the {name}."]
const SKY_WON_LOST_MANY := ["We won, and we lost {n} ships doing it. I don't want to do that sum again, sir."]
const SKY_BEST := ["The {name} did most of the work up there. Her crew should hear it from you, sir."]
const SKY_LOST := ["We broke off in one piece, sir. We can fix ships."]
const SKY_LOST_SHIPS := ["We lost the {name}, sir. We're picking up everyone we can reach.",
	"Come away from the table, sir. There's nothing more you can do for the {name} from here."]
const SKY_LOST_MANY := ["We lost {n} ships, sir. We're still picking up pods. I'll come to you when we have names."]
const PIRATES_WON := ["Pirates. They'll think twice before they try us again."]
const PIRATES_LOST := ["Beaten by pirates. Let's not tell Rook, sir."]

# Hunker's. (Minks has the SKY_ lines above for when Hunker is gone.)
const FLY_WON := ["Every ship home, sir! I'd do a victory roll, but Minks has banned those.",
	"That's how it's done, sir. Nobody tell Rook I closed my eyes for some of it.",
	"Clean sweep! There's a rattle in my cockpit, but it was there before we left."]
const FLY_WON_HURT := ["The {name}'s got more holes than my socks, sir. She'll fly. Just don't sneeze near her.",
	"The {name} needs a dock, sir. I can hear her rattling from here."]
const FLY_WON_LOST := ["We got them, sir. We lost the {name} doing it. I'm going to need a minute.",
	"Sky's ours, but the {name} isn't coming home with us. I knew her pilots, sir."]
const FLY_WON_LOST_MANY := ["We won, sir, and there are {n} gaps in the formation. I haven't got a joke for that."]
const FLY_BEST := ["The {name} did the heavy lifting up there, sir. I'd buy her a drink if I knew where to pour it."]
const FLY_LOST := ["Every ship we took out, we brought back, sir. I've had worse days. Shorter ones, too."]
const FLY_LOST_SHIPS := ["The {name}'s gone, sir. I'm out looking for pods now. I'll call when I've got names."]
const FLY_LOST_MANY := ["That's {n} ships, sir. I'm not landing till we've checked every pod."]
const RAID_WON := ["Pirates, sir. All shouting, no flying. They won't be back this week."]
const RAID_LOST := ["Beaten by pirates. If anyone asks, sir, there were fifty of them."]
const PRIZE_WON := ["She's ours, sir! Dibs on the pilot's chair.",
	"One warship, hardly used, sir. Well, used. And a bit on fire.",
	"I've parked her, sir. Don't look too hard at the paint on her left side."]
const PRIZE_CAUGHT := ["She's ours, sir, and I've got {name} in the back of the shuttle. Not a fan of my flying."]
const PRIZE_FLED := ["She's ours, sir. {name} got to a pod before we did. I'd have given chase, but somebody had to hold the door."]
const PRIZE_DEAD := ["She's ours, sir, but {name} didn't make it off her. I'm bringing him home myself."]
const PRIZE_DEAD_MANY := ["She's ours, sir. {n} of ours didn't make it off her. I'll fly slow."]
const PRIZE_LOST := ["They threw us out, sir. Rude. She's still drifting if you want another go.",
	"Too many droids in too small a corridor, sir. There are fewer of them now, though."]
const PRIZE_LOST_DEAD := ["We had to leave her, sir, and we left with {n} fewer than we took in. Give me an hour before we try again."]
const PRIZE_STRIPPED := ["All packed up, sir. It's not stealing if they left it floating.",
	"Cutters are done, sir. I kept a door handle. For luck."]
const STRIPPED_FLED := ["All packed up, sir. {name} was long gone by the time we got the lid off."]
# ... and Minks for him.
const PRIZE_WON_M := ["She's ours, sir. Hunker would have called dibs on the pilot's chair."]
const PRIZE_LOST_M := ["They held on to her, sir. We'll look at it again when everyone's patched up."]
const STRIPPED_M := ["The cutters are done, sir. It's not much, but nobody got hurt for it."]

const HERO_KILLS := 4         # this many and he gets a mention
const WORDS := ["none", "one", "two", "three", "four", "five", "six", "seven", "eight", "nine", "ten", "eleven", "twelve"]

static var _said := []        # what they said lately, so they don't repeat themselves


## r: battle.report. rows: the card's (name, status, kills, note, t).
static func ground(r: Dictionary, rows: Array) -> String:
	var dead := _names(rows, "Killed")
	var hurt := _names(rows, "Wounded")
	var kind := String(r.get("kind", ""))
	var aboard := kind == "boarding"
	if kind == "ridge":
		return "Six out, six back, sir. Rook counted them himself."
	if dead.is_empty() and aboard and (not r.won or hurt.size() * 2 < rows.size()):
		return _say(BOARD_WON if r.won else BOARD_LOST)
	if dead.size() > 0:
		var lines: Array = (WON_DEAD if dead.size() == 1 else WON_DEAD_MANY) if r.won else (LOST_DEAD if dead.size() == 1 else LOST_DEAD_MANY)
		if aboard:
			lines = _no_field(lines)
		return _say(lines, dead[0], dead.size())
	if not r.won:
		if r.get("left", false):
			return _say(LEFT_HIM)
		if r.get("vip_lost", false) and LOST_THEM.has(kind):
			return _say(LOST_THEM[kind])
		return _say(LOST_HURT if hurt.size() > 0 else [LOST_FIT[0]] if r.get("grazed", false) else LOST_FIT)
	if hurt.size() > 2 and hurt.size() * 2 >= rows.size():
		return _say(WON_HARD, "", hurt.size())
	# Nothing to be sad about: one of the things worth a word.
	var pick := []
	if hurt.is_empty():
		pick.append(func(): return _say(WON_GRAZED if r.get("grazed", false) else WON_FIT))
	elif hurt.size() == 1:
		pick.append(func(): return _say(WON_ONE, hurt[0]))
	else:
		pick.append(func(): return _say(WON_SOME, "", hurt.size()))
	if WON_KIND.has(kind) and (kind != "rescue" or not r.get("freed", []).is_empty()):
		pick.append(func(): return _say(WON_KIND[kind], String(r.get("name", ""))).replace("{freed}", String((r.get("freed", []) + [""])[0])))
	for row in rows:
		if row.best and int(row.kills) >= HERO_KILLS:
			pick.append(func(): return _say(HERO, row.name, 0, {"k": int(row.kills)}))
		if String(row.note).begins_with("Now "):
			pick.append(func(): return _say(RANK, row.name, 0, {"rank": String(row.note).trim_prefix("Now ")}))
	return pick.pick_random().call()


## Cider, the first time one of yours comes back wounded who can die (Downed):
## what it means, and where medics come from. "" = not now. Said once.
const CARE := {
	"book": "{name} will be up again, sir. Next time he goes down he's gone, unless there's a medic with him. Ask me for my handbook, and we'll train one.",
	"soon": "{name} will be up again, sir. Next time he goes down he's gone, unless there's a medic with him. Don't let them leave without one.",
}

static func care(rows: Array) -> String:
	if Game.flags.get("medic_told", false) or Cast.gone("pike") or Pods.missing("pike") or Game.cast_wounded("pike") or not _names(rows, "Killed").is_empty():
		return ""
	var hurt := rows.filter(func(row): return row.status == "Wounded" and Downed.before(row.t) and Downed.can_die(row.t))
	if hurt.is_empty():
		return ""
	Game.flags["medic_told"] = true
	return String(CARE["book" if Handbooks.from("pike") == "medic" else "soon"]).replace("{name}", String(hurt[0].name))


## Who does the talking about ships: Hunker, Minks if he's gone, "" if both are.
static func flier() -> String:
	return "hunker" if not Game.cast_dead("hunker") else ("minks" if not Game.cast_dead("minks") else "")


## The same for a battle in space; rows: the ships.
static func space(kind: String, won: bool, rows: Array) -> String:
	if flier() == "hunker":
		return _flown(kind, won, rows)
	var lost := _names(rows, "Lost")
	if kind == "pirate" and (won and lost.is_empty() or not won):
		return _say(PIRATES_WON if won else PIRATES_LOST)
	if not won:
		if lost.is_empty():
			return _say(SKY_LOST)
		return _say(SKY_LOST_SHIPS if lost.size() == 1 else SKY_LOST_MANY, lost[0], lost.size())
	if not lost.is_empty():
		return _say(SKY_WON_LOST if lost.size() == 1 else SKY_WON_LOST_MANY, lost[0], lost.size())
	for row in rows:
		if row.status == "Crippled" or float(row.get("hp", 1.0)) < 0.35:
			return _say(SKY_WON_HURT, row.name)
	var best := rows.filter(func(row): return row.best)
	if not best.is_empty() and randf() < 0.5:
		return _say(SKY_BEST, best[0].name)
	return _say(SKY_WON)


## Hunker on a battle he flew in.
static func _flown(kind: String, won: bool, rows: Array) -> String:
	var lost := _names(rows, "Lost")
	if kind == "pirate" and (won and lost.is_empty() or not won):
		return _say(RAID_WON if won else RAID_LOST)
	if not won:
		if lost.is_empty():
			return _say(FLY_LOST)
		return _say(FLY_LOST_SHIPS if lost.size() == 1 else FLY_LOST_MANY, lost[0], lost.size())
	if not lost.is_empty():
		return _say(FLY_WON_LOST if lost.size() == 1 else FLY_WON_LOST_MANY, lost[0], lost.size())
	for row in rows:
		if row.status == "Crippled" or float(row.get("hp", 1.0)) < 0.35:
			return _say(FLY_WON_HURT, row.name)
	var best := rows.filter(func(row): return row.best)
	if not best.is_empty() and randf() < 0.4:
		return _say(FLY_BEST, best[0].name)
	return _say(FLY_WON)


## A crippled ship was boarded. leader: "caught", "escaped" or ""; name: his.
static func prize(taken: bool, rows: Array, leader: String, name: String) -> String:
	var dead := _names(rows, "Killed")
	if flier() == "minks":
		if not dead.is_empty():
			return _say(_no_field((WON_DEAD if dead.size() == 1 else WON_DEAD_MANY) if taken else (LOST_DEAD if dead.size() == 1 else LOST_DEAD_MANY)), dead[0], dead.size())
		return _say(PRIZE_WON_M if taken else PRIZE_LOST_M)
	if not taken:
		return _say(PRIZE_LOST if dead.is_empty() else PRIZE_LOST_DEAD, "", dead.size())
	if not dead.is_empty():
		return _say(PRIZE_DEAD if dead.size() == 1 else PRIZE_DEAD_MANY, dead[0], dead.size())
	if leader == "caught":
		return _say(PRIZE_CAUGHT, name)
	if leader == "escaped" and randf() < 0.6:
		return _say(PRIZE_FLED, name)
	return _say(PRIZE_WON)


## Salvage crews took her apart from outside. name: her leader, if one got away.
static func stripped(name: String) -> String:
	if flier() == "minks":
		return _say(STRIPPED_M)
	return _say(STRIPPED_FLED, name) if name != "" and randf() < 0.5 else _say(PRIZE_STRIPPED)


## (No field to speak of aboard a ship.)
static func _no_field(lines: Array) -> Array:
	return lines.filter(func(l): return not l.contains("field"))


## "three", or "Three" at the head of a sentence.
static func count(n: int, first := false) -> String:
	var w: String = WORDS[n] if n < WORDS.size() else str(n)
	return w.capitalize() if first else w


static func _names(rows: Array, status: String) -> Array:
	return rows.filter(func(r): return r.status == status).map(func(r): return String(r.name))


static func _say(lines: Array, name := "", n := 0, more := {}) -> String:
	var fresh := lines.filter(func(l): return not l in _said)
	var l: String = (fresh if not fresh.is_empty() else lines).pick_random()
	_said.append(l)
	if _said.size() > 12:
		_said.pop_front()
	return _fill(l, {"name": name, "n": n}.merged(more))


## Numbers in words, with a capital where a sentence starts.
static func _fill(l: String, with: Dictionary) -> String:
	for k in with:
		var tag := "{%s}" % k
		while l.contains(tag):
			var at := l.find(tag)
			var v := String(with[k]) if with[k] is String else count(int(with[k]), at == 0 or l.substr(at - 2, 2) in [". ", "? ", "! "])
			l = l.substr(0, at) + v + l.substr(at + tag.length())
	return l
