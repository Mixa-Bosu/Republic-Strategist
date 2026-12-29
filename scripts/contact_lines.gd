class_name ContactLines
extends RefCounted
## What is said on the regiment channels (regiment_office.gd, contacts.gd).
## You outrank the commanders, so nobody is ever rude to you, however little he
## knows you: he is only more formal. Each has a personality of his own:
##
##   Bulwark (38th)   cheerful, loves the tanks more than the men
##   Greystar (496th) dry; nothing is ever "that cold"
##   Talon   (91st)   a name and a place, and that's a long talk for him
##   Myre    (50th)   a veteran: has done every rotten job on foot there is and
##                    won't talk about it
##
## Pools go by how he feels about you: "new" (New), "known" (Known), "good"
## (Trusted and up), "bad" (below nothing). chat() walks through a pool in
## order, so nothing comes twice until it has all been said.

## How he stands on the projector, as [clip, seconds from, to] in turn: Bulwark
## with his hands on his hips, Greystar with his behind his back, Talon with
## his arms folded or a hand on his chin, Myre at his ease or with a hand on
## his hip. The two of one man are made on the same idle, so his boots stay
## where they are (PoseFlow). Not gest/idle_happy: it swings both arms round
## behind him every three seconds.
const STANCE := {
	"38": [["walk/akimbo", 14.0, 24.0], ["unarmed_idle", 8.0, 12.0]],
	"496": [["walk/parade", 13.0, 22.0], ["unarmed_idle", 9.0, 14.0]],
	"91": [["walk/folded", 15.0, 26.0], ["walk/chin", 7.0, 11.0]],
	"50": [["gest/idle_neutral", 11.0, 19.0], ["walk/one_hip", 9.0, 15.0]],
}

const DIAL := {
	"38": ["Patching you through to the 38th, sir. If you hear banging, that's normal.", "38th Armoured, sir. He picked up before I'd finished dialling.", "Bulwark's channel, sir. There's an engine running. There's always an engine running."],
	"496": ["Finding the 496th, sir. There's ice on their relay again.", "496th, sir. That noise isn't static. That's their weather.", "Greystar's channel, sir. My console got colder. I'm sure it did."],
	"91": ["91st, sir. They don't say hello. They just start listening.", "Headhunters' channel, sir. It's open. I think it was open already.", "Talon's on, sir. I didn't hear him answer. You never do."],
	"50": ["50th Saberjowl, sir. Bad line. Their antenna's in a tree.", "Putting you through to Commander Myre, sir. He says take your time. He always does.", "50th, sir. That squelching isn't the line."],
}
const DIAL_AGAIN := ["Channel's open, sir.", "One moment, sir. There.", "Got him, sir."]
const DIAL_SILENT := ["Channel's open, sir. I'll see who's there.", "One moment, sir. It's ringing."]
const HUNG_UP := ["He's hung up, sir. Politely. I don't think he'll be calling for a while.", "That was the channel closing, sir. He said goodbye very nicely. I didn't like it."]
const GOING := ["I'll put it on the holotable, sir. I won't tell them.", "Right, sir. If they ask, I heard nothing. You just happened to be passing."]
const NOT_MET := {
	"38": "The 38th Armoured Division, sir. We haven't met them yet. I can't ring a stranger, it's rude.",
	"496": "The 496th Special Environment Battalion, sir. Soi has friends there. We haven't got their channel yet.",
	"91": "The 91st Headhunters Company, sir. We've never worked with them. They don't give their channel to just anybody.",
	"50": "The 50th Saberjowl Regiment, sir. No channel yet. You'd have to meet them down in the mud first.",
	"83": "The 83rd Chemical Warfare Regiment, sir. We haven't met them yet. I'd like to find my gas mask first.",
}
const NOT_MET_SOI := "The 496th Special Environment Battalion, sir. Soi had friends there. We haven't got their channel."
## The same once you know Lieutenant Creed, who gave you no channel.
const NOT_MET_CREED := "The 83rd Chemical Warfare Regiment, sir. Lieutenant Creed's lot. They didn't leave us a channel. I did look."
const SILENT := {
	"38": "Commander Bulwark is in the field, sir. His adjutant sends his respects. He sent them last time too.",
	"496": "The 496th send their regrets, sir. A storm. They were very polite about it.",
	"91": "Channel's open, sir. Nobody's talking. With the 91st that's hard to tell apart.",
	"50": "Commander Myre is out on a long walk, sir. They don't know when he's back. They said it kindly.",
}
const OVERHEARD := {
	"38": "I did hear something, sir. One of their tanks is stuck on {world}, with droids all round her. They haven't asked for us. I thought you'd want to know.",
	"496": "I picked something up, sir. They're holding a ridge on {world} and it's not going well. They didn't ask. But I'm a signaller, I hear things.",
	"91": "One of their scouts got caught on {world}, sir. They won't ask us. I'm not supposed to have heard it.",
	"50": "Sir, the 50th lost a squad on {world}. They're walking back in to find them. They haven't asked for help. They wouldn't.",
}

const HELLO := {
	"38": {
		"first": "Commander Bulwark, 38th Armoured Division. A pleasure, sir! You call when you want something flat, and I'll call when I've got something for you.",
		"next_door": "Commander Bulwark, 38th Armoured Division. A pleasure, sir! We're neighbours, I hear. If the ground shakes at night, that's only us, parking.",
		"new": ["General. Good to hear from you. Mind the noise, we're polishing.", "Bulwark here, sir. What can the 38th do for you?"],
		"known": ["Sir! You've caught me under one. Give me a second. There.", "Good to see you, sir. The tanks say hello."],
		"good": ["There you are, sir! I've just told the crews you'd call. They owe me a caf.", "Sir! I've named one after your ship. She pulls to the left."],
		"bad": ["General. Commander Bulwark. I'm at your service, of course.", "Sir. Yes. We're managing, thank you."],
	},
	"496": {
		"first": "Greystar again, General. It's a better line this time. My men are down off that ridge, and they're warm. They don't care for it.",
		"next_door": "Commander Greystar, 496th Special Environment Battalion. You hold the ground next to ours, General. We'll try not to snore. It carries, in the cold.",
		"new": ["Greystar. Good day, General. It's mild here. Only the caf has frozen.", "General. The 496th, at your service."],
		"known": ["Sir. You look warm.", "Good to hear you, sir. The wind's dropped. We can hear each other shiver."],
		"good": ["Sir. I kept a chair by the heater for you. We don't have a heater. It's a good chair.", "Good day, sir. Lovely weather. I can see my hand."],
		"bad": ["General. Greystar. How may I help?", "Good day, General. I'm listening."],
	},
	"91": {
		"first": "Talon. ...Merrick says you're all right.",
		"next_door": "Talon. ...We're next to you. You won't notice.",
		"new": ["Talon.", "General."],
		"known": ["Sir.", "Talon here, sir."],
		"good": ["Sir. ...Good.", "I was about to call, sir. ...I wasn't. But I'd have thought about it."],
		"bad": ["General. Commander Talon, 91st.", "General. I'm listening."],
	},
	"50": {
		"first": "Myre, 50th Saberjowl Regiment. You came down that hole for my men, sir. I won't forget that. That's all I'll say about it.",
		"next_door": "Myre, 50th Saberjowl Regiment. We're dug in down the road from your lot, sir. They've been decent. Lent us a pump.",
		"new": ["Myre, sir. Go ahead.", "General. We're dug in. What do you need?"],
		"known": ["Sir. Pull up a crate.", "Morning, sir. Or whatever it is out there. We can't see the sky."],
		"good": ["Good to hear your voice, sir. The whole dugout stood up. They don't stand up for much.", "Sir. Still raining. Still here."],
		"bad": ["General. Commander Myre. Go ahead.", "Sir. The 50th is ready, as ever."],
	},
}

const IDLE := {
	"38": ["Nothing for you today, sir. We're just driving about. It's wonderful.", "All quiet, sir. The tanks are asleep. Well, parked."],
	"496": ["Nothing at the moment, General. We're watching some snow.", "No work today, sir. The droids have frozen to the road."],
	"91": ["Nothing.", "Not today."],
	"50": ["Nothing right now, sir. We're drying our boots. It's a hobby.", "All quiet. Give it time."],
}

const CHAT := {
	"38": {
		"new": ["A TX-130 weighs what forty men weigh, sir. And she never asks when lunch is.", "People say we're slow. We're not slow, sir. We're expected."],
		"known": ["I lost a glove in an engine once. She ran better afterwards. We left it in.", "The men wanted a day off, sir. I gave the tanks one. The men can have the next.",
			"Hatch talks to his tank. They all do. I only worry about the ones she answers."],
		"good": ["Between us, sir: I know every tank by her sound. I know most of the men by their complaints.", "I was offered a desk once. It had no engine. I asked where the engine went. They stopped offering.",
			"If I go, sir, put me in the front one. The men can walk behind. They'll need the exercise."],
		"bad": ["The tanks are well, sir. Thank you for asking.", "We're keeping busy, General."],
	},
	"496": {
		"new": ["They ask me if it's cold here, General. No. It's only honest.", "We had a warm day once. There was a report about it."],
		"known": ["A man of mine froze to his rifle. He's fine. He says it saves him picking it up.", "Snow is good company, sir. It doesn't ask questions.",
			"New men bring three blankets. Old men bring one. I bring a book."],
		"good": ["You're one of the few who asks how we are, sir. We're cold. Don't tell anybody.", "The secret is to keep walking, sir. The other secret is soup.",
			"I've been to a beach once. I didn't know what to do with my hands."],
		"bad": ["The weather is acceptable, General.", "We manage well enough. Thank you, General."],
	},
	"91": {
		"new": ["...", "We're working."],
		"known": ["Crash has a new bike. He says hello.", "Red boots. ...So they look down. Then it's late.", "It's quiet here. I like it."],
		"good": ["You don't fill the quiet, sir. That's rare.", "I had a list. It's shorter now.", "Merrick talks enough for all of us. ...Don't tell him to stop."],
		"bad": ["We're working, General.", "Nothing to report, General."],
	},
	"50": {
		"new": ["We walk. Somebody has to.", "It's mud, sir. You get used to it. You don't, but you say you do."],
		"known": ["Young ones ask how long the march is. I tell them it ends. Usually helps.", "The teeth on the helmets are only paint, sir. Droids can't tell. Neither can the new ones.",
			"My boots are older than half my men."],
		"good": ["I've seen a few places, sir. They all had the same mud.", "People ask what it was like. It was long. Then it was over. Then there was another one.",
			"You get down in it with the men, sir. They notice that. So do I."],
		"bad": ["The 50th is in good order, sir.", "Nothing new, General. Still walking."],
	},
}

## accept, no, late (you never answered), won, wreck (won, but their tank is
## gone), lost, left (lost, and the man you came for is still there), noshow
## (you said yes and didn't come), lend, home, hurt (home, but not all in one
## piece), favour.
const REACT := {
	"38": {
		"accept": "Marvellous, sir! I'll tell her you're coming.",
		"no": "Not to worry, sir. We'll go round.",
		"late": "We've managed that job ourselves, sir. It took a bit of paint off.",
		"won": "Not a scratch on her, sir! And the men are fine too, I'm told.",
		"wreck": "You did it, sir. Well done. ...She didn't make it. I'll need a minute. The men are being very kind about it.",
		"lost": "Everybody's out of there, sir. We'll call that one a draw.",
		"left": "He's still in there, sir. We'll get him out, one way or another. I've told his tank he's on leave.",
		"noshow": "We waited for you as long as we could, sir. I had to pull them out.",
		"lend": "Much obliged, sir. I'll have them back with clean hands. No. I'll have them back.",
		"home": "Your men are on their way home, sir. Splendid fellows. One of them hugged a tank.",
		"hurt": "They're coming home, sir, with a few dents. The good kind. They'll mend.",
		"favour": "You came for her without being asked, sir. I've no words. That's rare. Thank you."},
	"496": {
		"accept": "Good. Dress for a breeze, sir.",
		"no": "Understood, General. It'll keep. Everything keeps out here.",
		"late": "That's been dealt with, General. The weather dealt with most of it.",
		"won": "Tidy work, sir. My men are asking if yours want to stay. I said no, for their sake.",
		"lost": "You got everyone off, sir. It'll still be there tomorrow. They usually are.",
		"left": "He's still out there, General. I'll send for him when the wind drops. It never does. So I'll send tonight.",
		"noshow": "We looked out for you, General. We had to come down in the end.",
		"lend": "Thank you, sir. I'll see they get gloves.",
		"home": "Your men are on their way back, General. They've stopped complaining. It took four days.",
		"hurt": "They're coming back, sir. A little frostbite, and one of the droids could aim. My medic's seen to them.",
		"favour": "Nobody asked you to come up there, General. You came all the same. We'll remember that when it's warm. So, always."},
	"91": {
		"accept": "Good.",
		"no": "Understood.",
		"late": "It's done.",
		"won": "Clean. ...Thank you, sir.",
		"lost": "It happens. It'll come back that way.",
		"noshow": "We waited.",
		"lend": "Thank you. ...You'll get back what you lent.",
		"home": "On the way back. Good work. ...I said so. Out loud.",
		"hurt": "On the way back. Hurt. Kept quiet about it, too. ...I liked that.",
		"favour": "You weren't asked. ...I owe you one, sir. I don't owe many."},
	"50": {
		"accept": "Right. Bring spare boots, sir.",
		"no": "Fair enough, sir. We'll walk it.",
		"late": "Already walked it, sir. Don't lose sleep.",
		"won": "That'll do, sir. That'll do nicely.",
		"lost": "Everybody walked out. That's the bit I count.",
		"left": "He's still in there, sir. We'll walk in again tonight. He knows we will.",
		"noshow": "We held on for you a while, sir. Then we moved.",
		"lend": "Thank you, sir. I'll put them in the middle of the line.",
		"home": "Your men are coming home, sir. Wetter than you gave them to me. They did all right.",
		"hurt": "They're coming home, sir. Knocked about a bit. Not one of them dropped his pack.",
		"favour": "You came in after my boys without a word from me. ...I've not had that often, sir. Thank you."},
}

## The day he thinks more of you (step 1 to 4).
const STEP_UP := {
	"38": ["", "You know, sir, I'm starting to look forward to your calls.",
		"I've put a crate on a shuttle for you, sir. Our armour. Tan goes with everything. Wear it near a tank, she'll know you.",
		"If you're ever in trouble, sir, call me. I'll send a tank. Not a man. A tank.",
		"There's one job I've been saving, sir. A whole city. I'd not do it with anybody else. I'll call you."],
	"496": ["", "You keep taking my calls, General. Most people say the line froze.",
		"There's a crate coming your way, sir. Our armour. It's the warm kind. I'm joking. There isn't one.",
		"Should you need us, sir, say so. We're used to turning up in bad conditions.",
		"There's a gun I'd like gone, sir. A big one. I kept it for somebody I trust."],
	"91": ["", "You're all right.",
		"There's a crate. Our armour. Don't scuff the boots.",
		"If you need us. Ask.",
		"One name left on the list, sir. I'd like you there."],
	"50": ["", "You've got mud on you, sir. Suits you.",
		"I've sent you some of our armour, sir. It's been washed. That's as good as it gets.",
		"You call, we walk, sir. Day or night.",
		"There's a prison I've wanted open for a long while, sir. I'd be glad of the company."],
}

## The one big mission you do together: what he asks, yes, not now, won, lost.
const JOINT := {
	"38": {"say": "It's {world}, sir. The whole city. My tanks, your men, straight up the high street. I've been polishing for a week. Shall we?",
		"yes": "Wonderful! I'm bringing the good ones, sir. The good tanks. The men are coming too.",
		"no": "It'll keep, sir. So will she. I'll put the sheet back over her.",
		"won": "The city's ours, sir! We drove down the middle of it. Somebody threw flowers. One landed on Duchess. I've never been so proud.",
		"wreck": "The city's ours, sir! We drove down the middle of it. ...Most of us did. They're putting flowers on her now. She'd have liked that.",
		"lost": "Well, sir. Now we know where they park. Whenever you're ready, we'll go again."},
	"496": {"say": "The gun's on {world}, General. It's a big one. It's kept two of my companies in a hole for a month. I'd like to be rid of it, and I'd like you there.",
		"yes": "Good. I've ordered extra soup.",
		"no": "As you like, sir. We'll keep our heads down. We've had practice.",
		"won": "It's gone, sir. My men are standing up straight for the first time in a month. A few of them have found out they're tall.",
		"lost": "We'll try it again when you're ready, sir. The gun isn't going anywhere."},
	"91": {"say": "Last name. He runs a base on {world}. ...I've walked round it nine times. I can't get in alone.",
		"yes": "Thank you, sir.",
		"no": "I'll wait. I'm good at it.",
		"won": "That's the list, sir. ...It's empty. I don't know what to do with the paper.",
		"lost": "Still there. ...So are we."},
	"50": {"say": "The prison's on {world}. I walked past it once, a long time ago. I'd orders to keep walking. I'd like to go back, sir. With you.",
		"yes": "Thank you, sir. I'll tell the old hands. They'll want to come.",
		"no": "It's stood there this long, sir. I can wait.",
		"won": "It's open, sir. ...I went through every cell myself. They're all out. I'm going to sit down for a bit.",
		"lost": "We'll go back, sir. I've done that walk before."},
}

const TRANSFER := {
	"38": "I've a corporal who'd like to join you, sir. {name}. He says your ship has better food. I can't argue. She'll miss him, his tank. I'll manage.",
	"496": "{name}, one of my corporals, asks for a transfer. He says he'd like to feel his feet again. I'd call that soft, General, but he's good.",
	"91": "{name}. Corporal. He asked. ...He's the best I've got this year. Look after him.",
	"50": "Corporal {name} would like to come over to you, sir. He's done his miles. I'd not let him go to anybody else.",
}
const TRANSFER_YES := {
	"38": "Splendid. He'll be with you shortly. Don't let him near your walls with a spanner.",
	"496": "Good. Keep him warm, sir. He's not used to it, but he'll learn.",
	"91": "Good. ...He doesn't talk much. For one of us.",
	"50": "He's packed already, sir. He packed last week.",
}
const TRANSFER_NO := {
	"38": "Quite all right, sir. The tank will be delighted.",
	"496": "As you like, General. He'll put his gloves back on.",
	"91": "Understood.",
	"50": "Fair enough, sir. I'm not sorry to keep him.",
}
const SUPPORT := {
	"38": "A tank! You want a tank! Sir, I thought you'd never ask. She'll be there when you land.",
	"496": "Two of mine will meet you when you land, sir. Whatever the weather. Especially then.",
	"91": "Two. They're already on their way.",
	"50": "Two of my old hands will walk in with you, sir. They've got their boots on.",
}


static func _mood(reg: String) -> String:
	if Contacts.rel(reg) < 0:
		return "bad"
	return ["new", "known", "good"][mini(Contacts.step(reg), 2)]


## One of a pool, not the one that came last.
static func _one(pool: Array, key: String) -> String:
	if pool.is_empty():
		return ""
	var last: Dictionary = Contacts.said()
	var at := randi() % pool.size()
	if pool.size() > 1 and int(last.get(key, -1)) == at:
		at = (at + 1) % pool.size()
	last[key] = at
	return String(pool[at])


static func stance(reg: String) -> Array:
	return STANCE.get(reg, [["unarmed_idle", 12.0, 20.0]])


## Chime, on a channel nobody can answer.
static func no_contact(reg: String) -> String:
	if reg == "496" and Game.cast_dead("tessek"):
		return NOT_MET_SOI
	return NOT_MET_CREED if reg == "83" and Cast.miasma_met() else String(NOT_MET[reg])


## Chime, while he's getting the man on. again: you had him a moment ago.
static func dialling(reg: String, again := false) -> String:
	if Contacts.silent(reg):
		return _one(DIAL_SILENT, "silent")
	return _one(DIAL_AGAIN, "again") if again else _one(DIAL[reg], "dial" + reg)


## The channel is open and the commander isn't there: what Chime has, and what
## he overheard.
static func silent(reg: String) -> Array:
	var out := [String(SILENT[reg])]
	var o := Contacts.offer(reg)
	if String(o.get("kind", "")) == "favour":
		out.append(String(OVERHEARD[reg]).format({"world": Contacts.world_name(o)}))
	return out


## Chime, when it has just been one "no" too many (Contacts.SILENT_AT).
static func hung_up() -> String:
	return _one(HUNG_UP, "hung_up")


## Chime, when you're going there without being asked.
static func going() -> String:
	return _one(GOING, "going")


static func greeting(reg: String) -> String:
	var s := Contacts.state(reg)
	if not s.get("greeted", false):
		return String(HELLO[reg].next_door if s.get("next_door", false) else HELLO[reg].first)
	return _one(HELLO[reg][_mood(reg)], "hello" + reg)


## What he says about the work he has ("" = he has none).
static func offer(reg: String) -> String:
	var o := Contacts.offer(reg)
	if o.is_empty():
		return ""
	match String(o.kind):
		"transfer":
			return String(TRANSFER[reg]).format({"name": o.man.name})
		"joint":
			return String(JOINT[reg].say).format(Contacts.words(o))
	return String(Contacts.job(reg).say).format(Contacts.words(o))


static func idle(reg: String) -> String:
	return _one(IDLE[reg], "idle" + reg)


static func chat(reg: String) -> String:
	var mood := _mood(reg)
	var pool: Array = CHAT[reg][mood].duplicate()
	if mood == "good":
		pool.append_array(CHAT[reg].known)
	var s := Contacts.state(reg)
	var at := int(s.get("chat", 0))
	s.chat = at + 1
	return String(pool[at % pool.size()])


static func react(reg: String, what: String) -> String:
	return String(REACT[reg].get(what, ""))
