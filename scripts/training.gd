class_name Training
extends RefCounted
## Men learn their class aboard. Infantry is the only class at the start:
## everybody new from Kamino arrives as infantry and takes a few turns to learn
## another. Men who already have a class keep it.
##
##   which    any class you've unlocked (Handbooks); clones without a tracker
##            role only
##   when     once he's in a regiment: the unassigned men from Kamino join the
##            77th first. ARC and Commando from Sergeant (Handbooks.rank_ok)
##   how many LIMITS of each class, and as much infantry as you like. Whoever
##            has a class keeps it, over the limit too. Only the next one waits
##            until somebody switches or falls. A man who is learning it has his
##            place already. The LEGO tracker's clones have no limits
##   who      whoever wrote the handbook teaches it. If he's dead or in a bed
##            they learn from the book alone, which takes half as long again.
##            What you remember yourself (Memories) you teach yourself, and
##            the 91st's book is meant to be learned from
##            Two of them wrote about sniping (Marker and Soi): either can
##            teach it, and with both books read they do it together (BOTH)
##   how long TURNS, on the war's clock. He keeps his old class until then:
##            he can fight, travel and be promoted in the meantime
##   after    he knows it for good: he can go back to infantry at any time, and
##            to all that he has learned while there's a place, for nothing
##
## State on the clone himself (saved with him): `learn` {cls, started, ends}
## and `knows` [classes].

const BASIC_TURNS := 4
const TURNS := {"arf": 6, "barc": 6, "arc": 12, "commando": 12}
const BOTH := 3              # two teachers
const FROM_THE_BOOK := 1.5

## The most men you can have in a class.
const LIMITS := {"mp": 8, "medic": 6, "sniper": 6, "signaller": 6, "pilot": 8, "ordnance": 6, "heavy": 4, "arc": 4, "arf": 6, "barc": 4, "commando": 4}


## Is there anything but infantry to train for?
static func any_open() -> bool:
	return Handbooks.known_list().size() > Handbooks.FREE.size()


## Men with nothing but infantry behind them, who can start today and weren't on
## the list the last time you were at the lockers (`offered`).
static func fresh() -> Array:
	var had := counts()
	var shut_now := Handbooks.known_list().filter(func(c): return int(had.get(c, 0)) >= limit(c) and full(c))
	return RankRules.men().filter(func(t): return not t.has("offered") and String(t.get("cast", "")) == "" and Classes.can_pick(t) and Classes.of(t) in Handbooks.FREE \
		and t.get("knows", []).is_empty() and not t.has("learn") and not t.get("wounded", false) and Brig.leave_problem(t) == "" and not Works.busy(t) \
		and open_to(t).any(func(c): return not RankRules.limited(t) or not c in shut_now)) if any_open() else []


# ================================================================ how many

## The most men this class can have (RankRules.NO_LIMIT: as many as you like).
static func limit(cls: String) -> int:
	return int(LIMITS.get(Classes.now(cls), RankRules.NO_LIMIT)) if not Game.json_led else RankRules.NO_LIMIT


## How many men each class has: {class: men}. Whoever is learning another one
## counts in both until he's done.
static func counts() -> Dictionary:
	var out := {}
	for t in RankRules.men() + RankRules.away():
		if not RankRules.limited(t):
			continue
		var own := Classes.of(t)
		out[own] = int(out.get(own, 0)) + 1
		var next := learning(t)
		if next != "" and next != own:
			out[next] = int(out.get(next, 0)) + 1
	return out


static func held(cls: String) -> int:
	return int(counts().get(Classes.now(cls), 0))


## No place left in this class? (Christophsis can't start without a pilot: if all
## of yours are crew, or away, you can have one more.)
static func full(cls: String) -> bool:
	return limit(cls) < RankRules.NO_LIMIT and held(cls) >= limit(cls) and not (cls == "pilot" and Veteran.needs_pilot())


## No place left for him?
static func shut(t: Dictionary, cls: String) -> bool:
	return RankRules.limited(t) and full(cls)


## "Class full: 6/6"
static func full_words(cls: String) -> String:
	return "Class full: %d/%d" % [held(cls), limit(cls)]


# ================================================================ what he can be

## The classes he can switch to right now: his own, infantry, all he has learned.
static func ready(t: Dictionary) -> Array:
	var knows: Array = t.get("knows", []).map(func(c): return Classes.now(c))
	return Classes.ORDER.filter(func(c): return c == Classes.of(t) or c in Handbooks.FREE or c in knows)


## The classes somebody could teach him.
static func open_to(t: Dictionary) -> Array:
	var has := ready(t)
	return Handbooks.known_list().filter(func(c): return not c in has and Handbooks.rank_ok(t, c))


## Unlocked, but he hasn't got the rank for it yet, or no regiment.
static func too_junior(t: Dictionary) -> Array:
	return Handbooks.known_list().filter(func(c): return not c in ready(t) and not Handbooks.rank_ok(t, c))


static func set_class(t: Dictionary, cls: String) -> void:
	var was := Classes.of(t)
	GearShop.issue(t)    # (a new class brings the armour, not the attachments)
	if not was in Handbooks.FREE:
		_knows(t, was)   # (he can go back: switch_to)
	t.cls = cls


## What he should know before he leaves his class: there are more men in it than
## the limit, so he can't come back. ". No way back to ARC: 6/4", or "".
static func last_chance(t: Dictionary) -> String:
	var own := Classes.of(t)
	return ". No way back to %s: %d/%d" % [Classes.info(own).short, held(own), limit(own)] if RankRules.limited(t) and held(own) > limit(own) else ""


## Back to infantry, or to a class he has learned. "" = done, else why not.
static func switch_to(t: Dictionary, cls: String) -> String:
	if Brig.leave_problem(t) != "":
		return Brig.leave_problem(t)
	if shut(t, cls):
		return full_words(cls)
	set_class(t, cls)
	Game.queue_save()
	return ""


static func _knows(t: Dictionary, cls: String) -> void:
	if not t.has("knows"):
		t.knows = []
	if not cls in t.knows:
		t.knows.append(cls)


# ================================================================ lessons

## The crew whose book on it is on Vale's shelf (all who wrote one, if you
## haven't got any of them: a class you had from the start).
static func authors(cls: String) -> Array:
	var ways := Handbooks.ways_of(cls).filter(func(id): return Handbooks.info(id).has("who"))
	var read := ways.filter(func(id): return Handbooks.done(id))
	return (read if not read.is_empty() else ways).map(func(id): return String(Handbooks.info(id).who))


## Which of them can teach it today (none: they have to learn from the book).
static func teachers(cls: String) -> Array:
	return authors(cls).filter(func(who): return not Cast.gone(who) and not Game.cast_wounded(who))


## The one who tells you about it ("" = nobody).
static func teacher(cls: String) -> String:
	var all := teachers(cls)
	return "" if all.is_empty() else String(all[0])


static func turns(cls: String) -> int:
	var n := int(TURNS.get(cls, BASIC_TURNS))
	if authors(cls).is_empty():
		return n
	var all := teachers(cls).size()
	return ceili(n * FROM_THE_BOOK) if all == 0 else (BOTH if all > 1 else n)


## "4 turns with Sgt Hunker"
static func terms(cls: String) -> String:
	return "%d turns %s" % [turns(cls), with_whom(cls)]


## "with Sgt Hunker", "with Pte. Marker and Cpl. Soi", or what's left when he can't
static func with_whom(cls: String) -> String:
	var way := Handbooks.info(Handbooks.way_of(cls))
	if way.has("memory"):
		return "with you"
	if way.has("project"):
		return "with the manual"
	if way.has("gift"):
		return "with the handbook of the %s" % Regiments.title(way.gift)
	var who := teachers(cls)
	if who.is_empty():
		return "with the commando squad leader" if way.has("tryouts") else "with the handbook"
	var names := who.filter(func(w): return Cast.known(w)).map(func(w): return Cast.short_of(w))
	return "with " + (" and ".join(names) if not names.is_empty() else "a crew member")


## "" = he has started.
static func start(t: Dictionary, cls: String) -> String:
	if not Classes.can_pick(t):
		return "Class set by the tracker"
	if Brig.leave_problem(t) != "":
		return Brig.leave_problem(t)
	if Works.busy(t):
		return Works.words(t)
	if cls in too_junior(t):
		return Handbooks.rank_words(cls, t)
	if not cls in open_to(t):
		return Handbooks.hint(cls) if not Handbooks.known(cls) else "Not available for this clone"
	if shut(t, cls):
		return full_words(cls)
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
	return Classes.now(String(t.get("learn", {}).get("cls", "")))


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
				if Brig.leave_problem(t) == "":
					set_class(t, cls)      # (one of the brig's two last police learns it, and stays what he is)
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
