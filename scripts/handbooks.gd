class_name Handbooks
extends RefCounted
## Which classes you have, and how you get them. You start with infantry only,
## and every new man from Kamino is infantry until he is trained in a class that
## is unlocked. Most of them you unlock with a handbook that somebody aboard wrote.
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
## Some books are called by a class that is part of another one
## (Classes.MERGED): Soi's "recon" opens Sniper, like Marker's, and your second
## memory, "riot", is about Military Police like the first. Whichever comes
## first opens the class. The other still has something to give: the armour that
## came with it, and with both snipers' teachers the lessons are shorter
## (Training.turns).
##
## What no book opens is in OTHERS: your own memories, and the trades nobody can
## teach yet.

const FREE := ["infantry"]
## Nobody is trained before his first stripe. Best of the best: ARC and Commando
## take a higher rank ("Only give it to men who've earned their stripes").
const FIRST_STRIPE := "lance"
const PICKED_MEN := {"arc": "sergeant", "commando": "sergeant"}

## who: the crew id (gift: the regiment that sends it instead). opens: the classes. hours: study time on the war's clock.
## after: a gate in ready(): until then he answers with `no` and keeps it, and
## the Classes tab says `wait`. vale: what Vale says when you hand it in.
const BOOKS := {
	"pilot": {"who": "hunker", "opens": ["pilot"], "hours": 2.0, "title": "How to Fly, and Mostly Land",
		"about": "Topics: flying, landing",
		"vale": "Chapters two to nine are all called \"Landing\", sir. I'll read them in order.",
		"topic": "being a pilot",
		"ask": "\"What's it like, being a pilot?\"",
		"say": ["Best job in the army, sir! You sit down, and the planet comes to you.",
			"*He digs around behind him and comes up with a battered book, held shut with engine tape.",
			"My handbook. I made it in pilot school, because theirs was boring. Chapter one's flying. Chapters two to nine are landing.",
			"Give it to the research table. Anyone who can read that can fly. Nearly."],
		"reply": "\"I'll keep it in one piece.\""},
	"medic": {"who": "pike", "opens": ["medic"], "hours": 3.0, "title": "Doc Lancet's Field Notes",
		"about": "Topics: field medicine",
		"vale": "Doc Lancet's handwriting is terrible, sir. I'll take great care with it.",
		"topic": "training medics",
		"ask": "\"Could you teach somebody else to be a medic?\"",
		"say": ["I was hoping you'd ask, sir.",
			"*He takes a small notebook out of his kit. The corners are scorched.",
			"Doc Lancet's notes. The Bastion's chief medic. Everything he taught me is in here, and a few things he only wrote down.",
			"Take it to the research table. I'd sleep better if I wasn't the only one who knows it."],
		"reply": "\"You won't be, Cider.\""},
	"sniper": {"who": "sully", "opens": ["sniper"], "hours": 3.0, "title": "Wait", "part": "rifle",
		"about": "Topics: range, wind, mistakes",
		"vale": "It's mostly numbers, sir. I like it very much.",
		"topic": "shooting",
		"ask": "\"Where did you learn to shoot like that?\"",
		"say": ["...Practice, sir.",
			"*He thinks about it. Then he hands you a thin notebook with one word on the cover.",
			"Distances. Wind. What I did wrong.",
			"The research table can copy it. Shooting's easy, sir. It's the waiting."],
		"reply": "\"Thank you, Marker.\""},
	"signaller": {"who": "starrs", "opens": ["signaller"], "hours": 3.0, "title": "If It Beeps",
		"about": "Topics: channels, call signs, codes",
		"vale": "Page sixty is stuck to page sixty-one, sir. Logged.",
		"topic": "signals",
		"ask": "\"What does it take to be a signaller?\"",
		"say": ["Patience, sir. A good ear. And a big box on your back that everybody leans on.",
			"*He hands you a fat book of codes.",
			"Every call sign, every channel, and what each beep means. If it beeps, it's in there.",
			"Drop it at the research table. Tell Vale that page sixty is a stew stain. It's the clanker's fault."],
		"reply": "\"I'll tell him.\""},
	"recon": {"who": "tessek", "opens": ["recon"], "hours": 4.0, "title": "Scouting, by What's Left of 212th", "part": "scouting",
		"about": "Topics: scouting, map reading",
		"vale": "These maps contradict each other in nine places, sir. I'll find out which nine.",
		"topic": "scouting",
		"ask": "\"What did your scouts do in the 212th?\"",
		"say": ["Went ahead of everyone else, sir, and came back. Coming back's the hard part.",
			"*He hands you a bundle of hand-drawn maps. There are notes down every edge, in a lot of different hands.",
			"My old platoon's. Where to lie, what to look for, when to run. We all added to it.",
			"Let the research table have it, sir. I'd like somebody to use it."],
		"reply": "\"Somebody will.\""},
	"ordnance": {"who": "torque", "opens": ["ordnance"], "hours": 3.0, "title": "What Goes Bang",
		"about": "Topics: charges, safe distance",
		"vale": "It smells of smoke, sir. I'll read it at arm's length.",
		"topic": "explosives",
		"ask": "\"How do you know how much charge to use?\"",
		"say": ["You guess, sir. Then you write down what happened.",
			"*He hands you a notebook. The end of it is missing.",
			"What goes bang, how big, and how far back to stand. Last page is the hatch on your transport.",
			"Don't mind the missing bit, sir. That was research. The table can have the rest."],
		"reply": "\"How far back did you stand?\""},
	"arf": {"gift": "91", "opens": ["arf", "barc"], "hours": 4.0, "title": "Sit Down, Hold On",
		"about": "Topics: walkers, speeder bikes",
		"wait": "From the 91st Headhunters Company (not met yet)",
		"vale": "There is a squashed bug on page twelve, sir. I have logged it."},
	"arc": {"who": "rook", "opens": ["arc"], "hours": 8.0, "title": "Eleven Hands",
		"about": "Topics: ARC training. By: Rook's old squad",
		"vale": "I'll wear gloves, sir. And I'll give it back to the Lieutenant myself.",
		"topic": "ARC training",
		"after": "rook", "wait": "Needs a better friendship with Lt. Rook",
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
## Classes no book opens. memory: you knew the trade yourself, from your time as
## a Coruscant Guard trooper before the chip, and it's open the moment you
## remember it (memories.gd). tryouts: no book, a commando squad leader runs them
## aboard, and he's the teacher from then on; locked until he is here. Whoever
## builds the squad's arrival calls open("commando") once the first Tryouts are
## run, and gives the row his "who", which puts his name in the training lines.
## project: a project at Vale's desk opens it (the Heavy comes with the Z-6).
const OTHERS := {
	"mp": {"memory": "guard", "opens": ["mp"], "title": "The beat", "part": "patrol",
		"about": "Memory: Coruscant Guard patrols"},
	"riot": {"memory": "shields", "opens": ["riot"], "title": "The line", "part": "shields",
		"about": "Memory: the Senate shield line"},
	"heavy": {"project": "g_z6", "opens": ["heavy"], "title": "The Z-6",
		"about": "Research project: Z-6 rotary cannon"},
	"commando": {"tryouts": true, "opens": ["commando"], "title": "Tryouts", "about": "Run by: commando squad leader"},
}
const ORDER := ["pilot", "medic", "sniper", "recon", "signaller", "ordnance", "arf", "arc", "mp", "riot", "heavy", "commando"]

## Which class opens a kit and a paint, whatever the regiment. A kit that
## isn't here is open to everyone (the trooper's).
const KIT_CLASS := {"arc": ["arc"], "arf": ["arf", "recon"], "barc": ["barc"], "pilot": ["pilot"], "engineer": ["ordnance"],
	"heavy": ["riot", "heavy"], "specops": ["commando"], "para": ["commando"], "commando": ["commando"]}
const PAINT_CLASS := {"medic": "medic", "arc": "arc", "arcoff": "arc"}


static func _s() -> Dictionary:
	var s: Dictionary = Game.handbooks
	for k in ["got", "known", "study"]:
		if not s.has(k):
			s[k] = {}
	return s


# ================================================================ what you have

## Is this class unlocked? (Asked for a class that was merged into another, it
## answers for that half's own book or memory: its armour goes by it.)
static func known(cls: String) -> bool:
	return cls in FREE or _s().known.has(cls) or Classes.MERGED.keys().any(func(m): return Classes.MERGED[m].into == cls and _s().known.has(m))


## Every unlocked class, in the usual order.
static func known_list() -> Array:
	return Classes.ORDER.filter(func(c): return known(c))


## What opens a class: lines of BOOKS or of OTHERS, any one of them will do.
static func ways_of(cls: String) -> Array:
	return ORDER.filter(func(id): return info(id).opens.any(func(c): return Classes.now(c) == Classes.now(cls)))


## The first of them ("" = none needed).
static func way_of(cls: String) -> String:
	var ways := ways_of(cls)
	return "" if ways.is_empty() else String(ways[0])


static func info(id: String) -> Dictionary:
	return BOOKS.get(id, OTHERS.get(id, {}))


## The book that opens a class ("" = no book does).
static func book_of(cls: String) -> String:
	var id := way_of(cls)
	return id if BOOKS.has(id) else ""


## Whose book it is: "Sgt Hunker", "the 91st Headhunters Company".
static func owner(id: String) -> String:
	var b: Dictionary = BOOKS[id]
	return "the " + Regiments.title(b.gift) if b.has("gift") else Cast.short_of(b.who)


## You have the book, and it hasn't been handed in.
static func holding(id: String) -> bool:
	return _s().got.has(id) and not done(id) and studying() != id


static func done(id: String) -> bool:
	return info(id).opens.all(func(c): return _s().known.has(c))


static func held() -> Array:
	return ORDER.filter(func(id): return holding(id))


## The lowest rank that can train for it.
static func rank_for(cls: String) -> String:
	return String(PICKED_MEN.get(cls, FIRST_STRIPE))


## Is he high enough for it?
static func rank_ok(t: Dictionary, cls: String) -> bool:
	return cls in FREE or Ranks.order(String(t.get("rank", "private"))) <= Ranks.order(rank_for(cls))


## What the pages say about it: "Lance Corporal", "Lance Corporal (battles won: 1/3)".
static func rank_words(cls: String, t := {}) -> String:
	var out := String(Ranks.info(rank_for(cls)).n)
	if t.is_empty() or PICKED_MEN.has(cls) or not RankRules.limited(t) or String(t.get("rank", "")) != "private" or t.has("best_rank"):
		return out
	return "%s (battles won: %d/%d)" % [out, mini(int(Game.record_of(t).won), RankRules.FIRST_RANK), RankRules.FIRST_RANK]


# ================================================================ armour

## The classes any one of which opens this kit: the skin's own if it is made
## for one (REGS "class": the Sharpshooter's a sniper), else its model's.
static func kit_classes(id: String) -> Array:
	return Bodygroups.REGS.get(Bodygroups.reg_of(id), {}).get("class", KIT_CLASS.get(Bodygroups.base_kit(id), []))


## May he wear this kit? Yes once its class is open, or if it's his own class.
## A skin you found aboard (Finds) waits for the class itself, whoever he is.
static func kit_ok(kit: String, t: Dictionary) -> bool:
	var need := kit_classes(kit)
	return need.is_empty() or need.any(func(c): return known(c)) \
		or ((Classes.of(t) in need or Classes.was(t) in need) and not Bodygroups.REGS.get(Bodygroups.reg_of(kit), {}).has("find"))


## The kit he gets for a pick: this one, or the trooper's of the same regiment
## (the 77th's if that one waits for a class too).
static func kit(picked: String, t: Dictionary) -> String:
	if kit_ok(picked, t):
		return picked
	var reg := Bodygroups.reg_of(picked)
	if reg == "":
		return "trooper"
	return reg + "_trooper" if kit_ok(reg + "_trooper", t) else Regiments.STAND_IN + "_trooper"


static func paint_ok(marks: String, t: Dictionary) -> bool:
	return not PAINT_CLASS.has(marks) or known(PAINT_CLASS[marks]) or Classes.of(t) == PAINT_CLASS[marks]


## What opens with a book: the armour's (or paint's) name. All of it is the
## 77th's at first.
const ARMOUR_WORDS := {"medic": "medic paint", "mp": "Military Police paint", "arc": "ARC", "recon": "ARF", "arf": "ARF and BARC", "pilot": "pilot",
	"ordnance": "engineer", "riot": "heavy", "heavy": "heavy", "commando": "commando, spec ops and paratrooper"}


## The same for the messages: "ARC (77th Expeditionary Fleet)" ("" = none).
static func armour_words(id: String) -> String:
	return "%s (%s)" % [ARMOUR_WORDS[id], Regiments.title("77")] if ARMOUR_WORDS.has(id) else ""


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
		if String(BOOKS[id].get("who", "")) == who and not _s().got.has(id) and not done(id) and not Pods.missing(who):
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
	if id == "" or not _aboard() or Cast.gone(who) or Game.cast_wounded(who):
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


## by: who hands it over, if it isn't the man who wrote it (Finch had Starrs's).
static func take(id: String, by := "") -> void:
	if not BOOKS.has(id) or _s().got.has(id) or done(id):
		return
	_s().got[id] = Game.turn
	if BOOKS[id].has("gift"):
		Game._log("New handbook from the %s: \"%s\". Hand in: research table." % [Regiments.title(BOOKS[id].gift), BOOKS[id].title])
	else:
		Game._log("New handbook from %s: \"%s\". Hand in: research table." % [Cast.short_of(by if by != "" else String(BOOKS[id].who)), BOOKS[id].title])
	Game.queue_save()
	Game.changed.emit()


## He's gone, and you never asked him: it was in his locker.
static func _from_lockers() -> bool:
	for id in BOOKS:
		var who := String(BOOKS[id].get("who", ""))
		if who != "" and not _s().got.has(id) and not done(id) and Game.cast_dead(who):
			_s().got[id] = Game.turn
			Game._report("Handbook from %s's locker: \"%s\". Hand in: research table." % [Cast.info(who).short, BOOKS[id].title],
				"book_left", {"name": String(Cast.info(who).short), "book": String(BOOKS[id].title)})
			return true
	return false


# ================================================================ the research table

static func studying() -> String:
	return String(_s().study.get("id", ""))


## Whole turns: research stations make it shorter.
static func study_seconds(id: String) -> float:
	return ceilf(float(BOOKS[id].hours) * 3600.0 / Game.lab.speed() / Game.TICK_SECONDS) * Game.TICK_SECONDS


## Time goes by that doesn't count (the opening).
static func put_off(secs: float) -> void:
	var s: Dictionary = _s().study
	if not s.is_empty():
		s.started = float(s.started) + secs
		s.ends = float(s.ends) + secs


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
		return "Status: Vale is reading it"
	if not _s().got.has(id):
		return _how(id)
	if studying() != "":
		return "Vale is busy with \"%s\"" % BOOKS[studying()].title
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
	if known(cls):
		return ""
	var ways := ways_of(cls)
	for id in ways:
		if BOOKS.has(id) and (holding(id) or studying() == id):
			return _how(id)
	# (Two teachers: "Ask Pte. Marker about shooting, or Cpl. Soi about scouting.")
	var ask := ways.filter(func(id): return _askable(id)).map(func(id): return "%s about %s" % [Cast.short_of(BOOKS[id].who), BOOKS[id].topic])
	if not ask.is_empty():
		return "Ask %s." % ", or ".join(ask)
	var rest := ways.filter(func(id): return not done(id))
	return "" if rest.is_empty() else _how(rest[0])


static func _askable(id: String) -> bool:
	return BOOKS.has(id) and BOOKS[id].has("who") and Cast.known(BOOKS[id].who) and ready(id) and not Pods.missing(BOOKS[id].who)


## Where this book or memory is to be had.
static func _how(id: String) -> String:
	if OTHERS.has(id):
		if OTHERS[id].has("project"):
			return "Research: %s" % Research.NODES[OTHERS[id].project].name
		return Memories.hint(String(OTHERS[id].memory)) if OTHERS[id].has("memory") else "Tryouts: run by a commando squad leader (not met yet)"
	var b: Dictionary = BOOKS[id]
	if holding(id):
		return "Handbook ready. Hand in: research table"
	if studying() == id:
		return "Status: Vale is reading it"
	if b.has("gift"):
		return String(b.wait)
	if Pods.missing(b.who):
		return "Teacher missing: %s" % Cast.short_of(b.who)
	if not Cast.known(b.who):
		return "Teacher aboard: ask the crew"
	return "Ask %s about %s." % [Cast.short_of(b.who), b.topic] if ready(id) else String(b.wait)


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


## The same on the Classes tab, where two books on one class lie side by side:
## "Sniper: rifle", "Sniper: scouting".
static func entry(id: String) -> String:
	return "%s: %s" % [names(id), info(id).part] if info(id).has("part") else names(id)


## What it opens besides a class, or instead of one you had already.
static func extras(id: String) -> Array:
	var out := []
	if BOOKS.has(id) and ways_of(Classes.now(id)).size() > 1:
		out.append("Training with both teachers: %d turns" % Training.BOTH)
	if armour_words(id) != "":
		out.append("Armour in the lockers: %s" % armour_words(id))
	return out


## A project of Vale's is done: does a class come with it? (His report says so.)
static func project_done(node: String) -> void:
	for id in OTHERS:
		if String(OTHERS[id].get("project", "")) == node and not done(id):
			open(id, true)


## The class is yours.
static func open(id: String, quiet := false) -> void:
	var had: bool = info(id).opens.all(func(c): return known(Classes.now(c)))
	for c in info(id).opens:
		_s().known[c] = _s().known.get(c, Game.turn)
	if BOOKS.has(id):
		_s().got[id] = _s().got.get(id, Game.turn)
	if quiet:
		return
	var wear := armour_words(id)
	var what := "Armour in the lockers: %s." % wear if wear != "" else "Training: ask the crew."
	if had:
		# (the second book, or memory, of a class you can already train)
		what = ". ".join(extras(id)) + "."
		Game._report("%s: %s. %s" % ["Remembered" if OTHERS.has(id) else "Handbook read", String(info(id).title), what],
			"class_more_back" if OTHERS.has(id) else "class_more", {"cls": names(id), "book": String(info(id).title), "what": what})
		return
	if OTHERS.has(id):
		# (nobody to read it: it's in your own head)
		Game._report("Class unlocked: %s. %s" % [names(id), what], "class_back", {"cls": names(id), "what": what})
		return
	Game._report("Class unlocked: %s. %s" % [names(id), what], "class_open", {"cls": names(id), "book": String(BOOKS[id].title), "what": what})


## A campaign was loaded. In saves from before v0.96 Finch, Vale, Crowe, Looker
## and Uro have books of their own: whoever handed one of those over keeps what
## was in it.
static func sync() -> void:
	var old: String = studying()
	if old != "" and not BOOKS.has(old):
		_s().study = {}
	for id in _s().got.keys():
		if BOOKS.has(id):
			continue
		_s().got.erase(id)
		if (Classes.CLASSES.has(id) or Classes.MERGED.has(id)) and not _s().known.has(id):
			_s().known[id] = Game.turn
	for id in OTHERS:
		if OTHERS[id].has("project") and Game.lab.is_done(OTHERS[id].project):
			project_done(OTHERS[id].project)
	if Game.flags.get(String(Regiments.STORY["91"]), false):
		take("arf")   # (you met them before they had a book to send)
