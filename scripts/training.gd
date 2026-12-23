class_name Training
extends RefCounted
## Men learn their class aboard. Casper, Dec 22: "At the start let's have just
## the basic class of infantry unlocked, people with existing classes keep
## theirs but it means anyone new you bring in from kamino can only be that
## class", and, asked how they get another one, he picked "All infantry, train
## aboard": they always arrive as infantry and take a few turns to learn.
##
##   which    any class you've unlocked (Handbooks), ARC and Commando only
##            from Sergeant up; clones without a tracker role only
##   who      whoever wrote the handbook teaches it. If he's dead or in a bed
##            they learn from the book alone, which takes half as long again.
##            What you remember yourself (Memories) you teach yourself, and
##            the 91st's book is meant to be learned from
##   how long TURNS, on the war's clock. He keeps his old class until then:
##            he can fight, travel and be promoted in the meantime
##   after    he knows it for good: he can switch between infantry and all
##            that he has learned at any time, for nothing
##
## State on the clone himself (saved with him): `learn` {cls, started, ends}
## and `knows` [classes].

const BASIC_TURNS := 4
const TURNS := {"recon": 6, "arf": 6, "barc": 6, "arc": 12, "commando": 12}
const FROM_THE_BOOK := 1.5


## Is there anything but infantry to train for?
static func any_open() -> bool:
	return Handbooks.known_list().size() > Handbooks.FREE.size()


## Fresh off the ship from Kamino, and you haven't been to the lockers since.
static func fresh() -> int:
	return int(Game.kamino.get("fresh", 0)) if any_open() else 0


# ================================================================ what he can be

## The classes he can switch to right now: his own, infantry, all he has learned.
static func ready(t: Dictionary) -> Array:
	var knows: Array = t.get("knows", [])
	return Classes.ORDER.filter(func(c): return c == Classes.of(t) or c in Handbooks.FREE or c in knows)


## The classes somebody could teach him.
static func open_to(t: Dictionary) -> Array:
	var has := ready(t)
	return Handbooks.known_list().filter(func(c): return not c in has and Handbooks.rank_ok(t, c))


## Unlocked, but he hasn't got the rank for it yet.
static func too_junior(t: Dictionary) -> Array:
	return Handbooks.known_list().filter(func(c): return not c in ready(t) and not Handbooks.rank_ok(t, c))


static func set_class(t: Dictionary, cls: String) -> void:
	var was := Classes.of(t)
	GearShop.issue(t)    # (a new class brings the armour, not the attachments)
	if not was in Handbooks.FREE:
		_knows(t, was)   # (he can always go back)
	t.cls = cls


static func _knows(t: Dictionary, cls: String) -> void:
	if not t.has("knows"):
		t.knows = []
	if not cls in t.knows:
		t.knows.append(cls)


# ================================================================ lessons

## Which of the crew wrote the book on it ("" = none of them did).
static func author(cls: String) -> String:
	return String(Handbooks.info(Handbooks.way_of(cls)).get("who", ""))


## Who can teach it today ("" = nobody, they have to learn from the book).
static func teacher(cls: String) -> String:
	var who := author(cls)
	return "" if who == "" or Game.cast_dead(who) or Game.cast_wounded(who) else who


static func turns(cls: String) -> int:
	var n := int(TURNS.get(cls, BASIC_TURNS))
	return n if author(cls) == "" or teacher(cls) != "" else ceili(n * FROM_THE_BOOK)


## "4 turns with Sgt Hunker"
static func terms(cls: String) -> String:
	return "%d turns %s" % [turns(cls), with_whom(cls)]


## "with Sgt Hunker", or what's left when he can't
static func with_whom(cls: String) -> String:
	var way := Handbooks.info(Handbooks.way_of(cls))
	if way.has("memory"):
		return "with you"
	if way.has("gift"):
		return "with the handbook of the %s" % Regiments.title(way.gift)
	var who := teacher(cls)
	return "with the handbook" if who == "" else "with " + (Cast.short_of(who) if Cast.known(who) else "a crew member")


## "" = he has started.
static func start(t: Dictionary, cls: String) -> String:
	if not Classes.can_pick(t):
		return "Class set by the tracker"
	if not cls in open_to(t):
		return Handbooks.hint(cls) if not Handbooks.known(cls) else "Not available for this clone"
	var now := Game._now()
	t.learn = {"cls": cls, "started": now, "ends": now + turns(cls) * Game.TICK_SECONDS}
	Game._log("Training: %s as %s, %s" % [t.name, Classes.info(cls).name, terms(cls)])
	Game.queue_save()
	Game.changed.emit()
	return ""


static func stop(t: Dictionary) -> void:
	t.erase("learn")
	Game.queue_save()
	Game.changed.emit()


## The class he's learning ("" = none).
static func learning(t: Dictionary) -> String:
	return String(t.get("learn", {}).get("cls", ""))


static func turns_left(t: Dictionary) -> int:
	return maxi(1, ceili((float(t.learn.ends) - Game._now()) / Game.TICK_SECONDS)) if t.has("learn") else 0


static func frac(t: Dictionary) -> float:
	if not t.has("learn"):
		return 0.0
	return clampf((Game._now() - float(t.learn.started)) / maxf(1.0, float(t.learn.ends) - float(t.learn.started)), 0.0, 1.0)


## "3 turns left", "1 turn left"
static func left_words(t: Dictionary) -> String:
	var n := turns_left(t)
	return "%d turn%s left" % [n, "" if n == 1 else "s"]


## Everyone who has finished. True if anything changed.
static func tick(now: float) -> bool:
	if Game.phase != "campaign":
		return false
	var out := {}   # (class -> names: one call for men who finish together)
	for a in Game.armies:
		if a.faction != Game.REPUBLIC:
			continue
		for s in a.squads:
			for t in s.troopers:
				if not t.has("learn") or now < float(t.learn.ends):
					continue
				var cls := learning(t)
				t.erase("learn")
				set_class(t, cls)
				_knows(t, cls)
				if not out.has(cls):
					out[cls] = []
				out[cls].append(String(t.name))
	for cls in out:
		var names: Array = out[cls]
		var many := names.size() > 1
		var who := names[0] as String if not many else ", ".join(names.slice(0, -1)) + " and " + String(names[-1])
		var kind := String(Classes.info(cls).name)
		Game._report("Training done: %s, %s" % [who, kind], "trained", {"who": teacher(cls), "men": who,
			"have": "have" if many else "has", "are": "are" if many else "is", "cls": kind})
	return not out.is_empty()
