class_name Handbooks
extends RefCounted
## Which classes you have, and how you get them (Casper, Dec 22): "by talking
## to hunker for the first time and asking him about being a pilot he can give
## you the handbook he crafted up when he was in pilot school, you can give
## this to the research table in a classes tab and this is how you unlock a
## pilot class, and it's also how you can unlock the 77th pilot skin", and "At
## the start let's have just the basic class of infantry unlocked, people with
## existing classes keep theirs but it means anyone new you bring in from
## kamino can only be that class".
##
##   ask      whoever wrote the book gives it to you when you ask him about it
##            (weave() puts the question into any ordinary talk with him). The
##            91st Headhunters send theirs once you've fought beside them
##   hand in  at Pte Vale's research table, Classes tab: he studies one book at
##            a time, beside the ship projects, for nothing but time
##   known    the crew can train your men in it (Training), and its armour is in
##            the lockers: plain, the 77th's and that of every other regiment
##            you've met
##
## A clone who has a class already keeps it, with its armour. A man who dies
## with his book still on him leaves it in his locker, and you get it anyway.
## State: Game.handbooks {got: {class: turn}, known: {class: turn},
## study: {id, started, ends}} (saved). A book is called by its first class.
##
## Who teaches what is Casper's (Dec 22, his list). The books' titles and
## everybody's words are ours, for him to change. What no book opens is in
## OTHERS: your own memories, and the trades nobody can teach yet.

const FREE := ["infantry"]
## Best of the best: only a clone of this rank or higher can train for these
## ("Only give it to men who've earned their stripes").
const PICKED_MEN := {"arc": "sergeant", "commando": "sergeant"}

## who: the crew id (gift: the regiment that sends it instead). opens: the classes. hours: study time on the war's clock.
## after: a gate in ready(): until then he answers with `no` and keeps it, and
## the Classes tab says `wait`. vale: what Vale says when you hand it in.
const BOOKS := {
	"pilot": {"who": "hunker", "opens": ["pilot"], "hours": 2.0, "title": "How to Fly, and Mostly Land",
		"about": "Made in pilot school, because theirs was boring. One chapter on flying, eight on landing.",
		"vale": "Chapters two to nine are all called \"Landing\", sir. I'll read them in order.",
		"topic": "being a pilot",
		"ask": "\"What's it like, being a pilot?\"",
		"say": ["Best job in the army, sir! You sit down, and the planet comes to you.",
			"*He digs around behind him and comes up with a battered book, held shut with engine tape.",
			"My handbook. I made it in pilot school, because theirs was boring. Chapter one's flying. Chapters two to nine are landing.",
			"Give it to the research table. Anyone who can read that can fly. Nearly."],
		"reply": "\"I'll keep it in one piece.\""},
	"medic": {"who": "pike", "opens": ["medic"], "hours": 2.0, "title": "Doc Lancet's Field Notes",
		"about": "The Bastion's chief medic wrote it. Cider kept it dry. The corners are scorched.",
		"vale": "Doc Lancet's handwriting is terrible, sir. I'll take great care with it.",
		"topic": "training medics",
		"ask": "\"Could you teach somebody else to be a medic?\"",
		"say": ["I was hoping you'd ask, sir.",
			"*He takes a small notebook out of his kit. The corners are scorched.",
			"Doc Lancet's notes. The Bastion's chief medic. Everything he taught me is in here, and a few things he only wrote down.",
			"Take it to the research table. I'd sleep better if I wasn't the only one who knows it."],
		"reply": "\"You won't be, Cider.\""},
	"sniper": {"who": "sully", "opens": ["sniper"], "hours": 2.0, "title": "Wait",
		"about": "Marker's notebook. Distances, wind, and what he did wrong. That's the whole title.",
		"vale": "It's mostly numbers, sir. I like it very much.",
		"topic": "shooting",
		"ask": "\"Where did you learn to shoot like that?\"",
		"say": ["...Practice, sir.",
			"*He thinks about it. Then he hands you a thin notebook with one word on the cover.",
			"Distances. Wind. What I did wrong.",
			"The research table can copy it. Shooting's easy, sir. It's the waiting."],
		"reply": "\"Thank you, Marker.\""},
	"signaller": {"who": "starrs", "opens": ["signaller"], "hours": 2.0, "title": "If It Beeps",
		"about": "Every call sign, every channel, and what each beep means. Page sixty is a stew stain.",
		"vale": "Page sixty is stuck to page sixty-one, sir. Logged.",
		"topic": "signals",
		"ask": "\"What does it take to be a signaller?\"",
		"say": ["Patience, sir. A good ear. And a big box on your back that everybody leans on.",
			"*He hands you a fat book of codes.",
			"Every call sign, every channel, and what each beep means. If it beeps, it's in there.",
			"Drop it at the research table. Tell Vale that page sixty is a stew stain. It's the clanker's fault."],
		"reply": "\"I'll tell him.\""},
	"recon": {"who": "tessek", "opens": ["recon"], "hours": 3.0, "title": "Scouting, by What's Left of 212th",
		"about": "Hand-drawn maps from Soi's old platoon, with notes down every edge. How to look, and how to come home.",
		"vale": "These maps contradict each other in nine places, sir. I'll find out which nine.",
		"topic": "scouting",
		"ask": "\"What did your scouts do in the 212th?\"",
		"say": ["Went ahead of everyone else, sir, and came back. Coming back's the hard part.",
			"*He hands you a bundle of hand-drawn maps. There are notes down every edge, in a lot of different hands.",
			"My old platoon's. Where to lie, what to look for, when to run. We all added to it.",
			"Let the research table have it, sir. I'd like somebody to use it."],
		"reply": "\"Somebody will.\""},
	"ordnance": {"who": "torque", "opens": ["ordnance"], "hours": 2.0, "title": "What Goes Bang",
		"about": "What goes bang, how big, and how far back to stand. The last few pages are missing.",
		"vale": "It smells of smoke, sir. I'll read it at arm's length.",
		"topic": "explosives",
		"ask": "\"How do you know how much charge to use?\"",
		"say": ["You guess, sir. Then you write down what happened.",
			"*He hands you a notebook. The end of it is missing.",
			"What goes bang, how big, and how far back to stand. Last page is the hatch on your transport.",
			"Don't mind the missing bit, sir. That was research. The table can have the rest."],
		"reply": "\"How far back did you stand?\""},
	"arf": {"gift": "91st", "opens": ["arf", "barc"], "hours": 3.0, "title": "Sit Down, Hold On",
		"about": "The 91st Headhunters' riding manual. Walkers in the front half, speeder bikes in the back.",
		"wait": "The 91st Headhunters teach it. You haven't met them yet.",
		"vale": "There is a squashed bug on page twelve, sir. I have logged it."},
	"arc": {"who": "rook", "opens": ["arc"], "hours": 6.0, "title": "Eleven Hands",
		"about": "Rook's old squad wrote a part each. Eleven kinds of handwriting. He wants it back.",
		"vale": "I'll wear gloves, sir. And I'll give it back to the Lieutenant myself.",
		"topic": "ARC training",
		"after": "rook", "wait": "Lt. Rook isn't ready to talk about it. Get to know him first.",
		"ask": "\"Could you train more ARCs?\"",
		"no": ["You don't train ARCs, sir. You find them.",
			"*He looks like he's about to say something else.",
			"...Ask me again some time. Not today."],
		"say": ["*He doesn't answer. He walks off, and comes back with a book bound in strips of armour.",
			"My squad's. We wrote a part each. Ratchet did engines. Cog did shooting. Eleven kinds of handwriting.",
			"I was going to leave it in my locker till I died.",
			"...Somebody should use it. Only give it to men who've earned their stripes. And sir. I want it back."],
		"reply": "\"You'll have it back, Rook.\""},
}
## Classes no book opens. memory: you knew the trade yourself, before the chip
## (Casper, Dec 22: "your time as a Coruscant Guard trooper beforehand will
## come back to you and this is how you unlock it"), and it's open the moment
## you remember it (memories.gd). none: nobody to learn it from yet (Casper on
## the spotter: "we will find someone else hold on this for now", on the
## commando: "we will have our commandos join later so leave this blank").
const OTHERS := {
	"mp": {"memory": "guard", "opens": ["mp"], "title": "The beat",
		"about": "Coruscant, a long way down, in the rain. How to read a street and move a crowd along."},
	"riot": {"memory": "shields", "opens": ["riot"], "title": "The line",
		"about": "Shields locked edge to edge on the Senate steps. How to stand still while things bounce off."},
	"spotter": {"none": true, "opens": ["spotter"], "title": "Spotter", "about": ""},
	"commando": {"none": true, "opens": ["commando"], "title": "Commando", "about": ""},
}
const ORDER := ["pilot", "medic", "sniper", "signaller", "ordnance", "recon", "arf", "arc", "mp", "riot", "spotter", "commando"]

## Which class opens a kit and a paint, whatever the regiment. A kit that
## isn't here is open to everyone (the trooper's).
const KIT_CLASS := {"arc": ["arc"], "arf": ["arf", "recon"], "barc": ["barc"], "pilot": ["pilot"], "engineer": ["ordnance"],
	"heavy": ["riot"], "specops": ["commando"], "para": ["commando"]}
const PAINT_CLASS := {"medic": "medic", "arc": "arc"}


static func _s() -> Dictionary:
	var s: Dictionary = Game.handbooks
	for k in ["got", "known", "study"]:
		if not s.has(k):
			s[k] = {}
	return s


# ================================================================ what you have

## Is this class unlocked?
static func known(cls: String) -> bool:
	return cls in FREE or _s().known.has(cls)


## Every unlocked class, in the usual order.
static func known_list() -> Array:
	return Classes.ORDER.filter(func(c): return known(c))


## What opens a class: a line of BOOKS or of OTHERS ("" = none needed).
static func way_of(cls: String) -> String:
	for id in ORDER:
		if cls in info(id).opens:
			return id
	return ""


static func info(id: String) -> Dictionary:
	return BOOKS.get(id, OTHERS.get(id, {}))


## The book that opens a class ("" = no book does).
static func book_of(cls: String) -> String:
	var id := way_of(cls)
	return id if BOOKS.has(id) else ""


## Whose book it is: "Sgt Hunker", "the 91st".
static func owner(id: String) -> String:
	var b: Dictionary = BOOKS[id]
	return "the " + String(b.gift) if b.has("gift") else Cast.short_of(b.who)


## You have the book, and it hasn't been handed in.
static func holding(id: String) -> bool:
	return _s().got.has(id) and not done(id) and studying() != id


static func done(id: String) -> bool:
	return info(id).opens.all(func(c): return known(c))


static func held() -> Array:
	return ORDER.filter(func(id): return holding(id))


## Is he high enough for it? (ARC and Commando)
static func rank_ok(t: Dictionary, cls: String) -> bool:
	return not PICKED_MEN.has(cls) or Ranks.order(String(t.get("rank", "private"))) <= Ranks.order(String(PICKED_MEN[cls]))


# ================================================================ armour

## May he wear this kit? Yes once its class is open, or if it's his own class.
static func kit_ok(kit: String, t: Dictionary) -> bool:
	var need: Array = KIT_CLASS.get(Bodygroups.base_kit(kit), [])
	return need.is_empty() or need.any(func(c): return known(c)) or Classes.of(t) in need


## The kit he gets for a pick: this one, or the trooper's of the same regiment.
static func kit(picked: String, t: Dictionary) -> String:
	if kit_ok(picked, t):
		return picked
	var reg := Bodygroups.reg_of(picked)
	return "trooper" if reg == "" else reg + "_trooper"


static func paint_ok(marks: String, t: Dictionary) -> bool:
	return not PAINT_CLASS.has(marks) or known(PAINT_CLASS[marks]) or Classes.of(t) == PAINT_CLASS[marks]


## "the 77th's pilot armour" for the messages: what opens with a book.
static func armour_words(id: String) -> String:
	match id:
		"medic":
			return "the 77th's medic paint"
		"mp":
			return "the 77th's Military Police paint"
		"arc":
			return "the 77th's ARC armour"
		"recon":
			return "the 77th's ARF armour"
		"arf":
			return "the 77th's ARF and BARC armour"
		"pilot":
			return "the 77th's pilot armour"
		"ordnance":
			return "the 77th's engineer armour"
		"riot":
			return "the 77th's heavy armour"
		"commando":
			return "the 77th's spec ops and paratrooper armour"
	return ""


# ================================================================ getting a book

## Is he willing to part with it yet? (after)
static func ready(id: String) -> bool:
	match String(BOOKS[id].get("after", "")):
		"rook":
			# Once he has told you about the eleven men he lost (Talks "Eleven names").
			return Game.story.get("done", {}).has("rook_2")
	return true


## The book this man still has to give ("" = none).
static func from(who: String) -> String:
	for id in BOOKS:
		if String(BOOKS[id].get("who", "")) == who and not _s().got.has(id) and not done(id):
			return id
	return ""


## Aboard the Mixoo-1 (they had other things on their minds before that).
static func _aboard() -> bool:
	return Game.phase == "campaign" and not Prologue.step() in ["rescue", "setup", "sabotage"]


## Puts the question into an ordinary talk with whoever has a book: his hello,
## his own story, small talk. It stands wherever the talk could end. One who
## hasn't told you his name yet isn't asked.
static func weave(talk: Dictionary, who: String) -> Dictionary:
	var id := from(who)
	if id == "" or not _aboard() or Game.cast_dead(who) or Game.cast_wounded(who):
		return talk
	var hello: Dictionary = Greetings.HELLO.get(who, {})
	if hello.has("held") and not Cast.known(who) and not Game.met.has("~" + who):
		return talk
	var b: Dictionary = BOOKS[id]
	var out := talk.duplicate(true)
	var small: bool = String(out.get("id", "")) == "chat"
	for n in out.nodes:
		var opts: Array = out.nodes[n].get("opts", [])
		var ends := not opts.is_empty() and opts.all(func(o): return String(o[1]) == "")
		if ends or (small and n == "start"):
			# (before "That's all.", after a reply that is all there is)
			opts.insert(opts.size() if opts.size() == 1 and ends else maxi(0, opts.size() - 1), [b.ask, "book", 0])
			out.nodes[n].opts = opts
	if ready(id):
		out.nodes["book"] = {"say": b.say, "opts": [[b.reply, "!book_" + id + ">", 3]]}
	else:
		out.nodes["book"] = {"say": b.no, "opts": [["\"I'll ask again.\"", "", 0]]}
	return out


static func take(id: String) -> void:
	if not BOOKS.has(id) or _s().got.has(id) or done(id):
		return
	_s().got[id] = Game.turn
	if BOOKS[id].has("gift"):
		Game._log("The %s sent their handbook along, \"%s\". Take it to the research table." % [BOOKS[id].gift, BOOKS[id].title])
	else:
		Game._log("%s gave you his handbook, \"%s\". Take it to the research table." % [Cast.short_of(BOOKS[id].who), BOOKS[id].title])
	Game.queue_save()
	Game.changed.emit()


## He's gone, and you never asked him: it was in his locker.
static func _from_lockers() -> bool:
	for id in BOOKS:
		var who := String(BOOKS[id].get("who", ""))
		if who != "" and not _s().got.has(id) and not done(id) and Game.cast_dead(who):
			_s().got[id] = Game.turn
			Game._report("%s's handbook was in his locker: \"%s\". The research table can still use it." % [Cast.info(who).short, BOOKS[id].title],
				"book_left", {"name": String(Cast.info(who).short), "book": String(BOOKS[id].title)})
			return true
	return false


# ================================================================ the research table

static func studying() -> String:
	return String(_s().study.get("id", ""))


static func study_seconds(id: String) -> float:
	return float(BOOKS[id].hours) * 3600.0 / Game.lab.speed()


static func study_left() -> float:
	return maxf(0.0, float(_s().study.get("ends", 0.0)) - Game._now()) if studying() != "" else 0.0


static func study_frac() -> float:
	var s: Dictionary = _s().study
	if s.is_empty():
		return 0.0
	return clampf((Game._now() - float(s.started)) / maxf(1.0, float(s.ends) - float(s.started)), 0.0, 1.0)


## Why it can't be handed in right now ("" = it can).
static func problem(id: String) -> String:
	if done(id):
		return "Already unlocked."
	if studying() == id:
		return "Vale is reading it."
	if not _s().got.has(id):
		return hint(info(id).opens.filter(func(c): return not known(c))[0])
	if studying() != "":
		return "Vale is still reading \"%s\". One book at a time." % BOOKS[studying()].title
	return ""


## Onto the table. "" = Vale has started on it, else why not.
static func hand_in(id: String) -> String:
	var why := problem(id)
	if why != "":
		return why
	var now := Game._now()
	_s().study = {"id": id, "started": now, "ends": now + study_seconds(id)}
	Game.queue_save()
	Game.changed.emit()
	return ""


## How to get a class you don't have, in one line.
static func hint(cls: String) -> String:
	var id := way_of(cls)
	if id == "" or known(cls):
		return ""
	if OTHERS.has(id):
		if OTHERS[id].has("memory"):
			return Memories.hint(String(OTHERS[id].memory))
		return "Nobody aboard can teach it yet."
	var b: Dictionary = BOOKS[id]
	if holding(id):
		return "You have the handbook. Hand it in at the research table."
	if studying() == id:
		return "Vale is reading the handbook."
	if b.has("gift"):
		return String(b.wait)
	if not Cast.known(b.who):
		return "Somebody aboard can teach it. Talk to the crew."
	if not ready(id):
		return String(b.wait)
	return "Ask %s about %s." % [Cast.short_of(b.who), b.topic]


## Finished reading, or a dead man's locker. True if anything changed.
static func tick(now: float) -> bool:
	if Game.phase != "campaign":
		return false
	var id := studying()
	if id != "" and now >= float(_s().study.ends):
		_s().study = {}
		open(id)
		return true
	return _aboard() and _from_lockers()


static func names(id: String) -> String:
	return " and ".join(info(id).opens.map(func(c): return String(Classes.info(c).name)))


## The class is yours.
static func open(id: String, quiet := false) -> void:
	for c in info(id).opens:
		_s().known[c] = _s().known.get(c, Game.turn)
	if BOOKS.has(id):
		_s().got[id] = _s().got.get(id, Game.turn)
	if quiet:
		return
	var wear := armour_words(id)
	var what := (wear.substr(0, 1).to_upper() + wear.substr(1) + " is in the lockers.") if wear != "" else "The crew can train your men in it now."
	if OTHERS.has(id):
		# (nobody to read it: it's in your own head)
		Game._report("Class unlocked: %s. %s" % [names(id), what], "class_back", {"cls": names(id), "what": what})
		return
	Game._report("Class unlocked: %s. %s" % [names(id), what], "class_open", {"cls": names(id), "book": String(BOOKS[id].title), "what": what})


## A campaign was loaded. Until v0.96 Finch, Vale, Crowe, Looker and Uro had
## books of their own: whoever handed one of those over keeps what was in it.
static func sync() -> void:
	var old: String = studying()
	if old != "" and not BOOKS.has(old):
		_s().study = {}
	for id in _s().got.keys():
		if BOOKS.has(id):
			continue
		_s().got.erase(id)
		if Classes.CLASSES.has(id) and not known(id):
			_s().known[id] = Game.turn
	if Game.flags.get(String(Regiments.STORY["91"]), false):
		take("arf")   # (you met them before they had a book to send)
