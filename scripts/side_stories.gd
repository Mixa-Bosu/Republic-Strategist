class_name SideStories
extends RefCounted
## The side stories' front door: what is due, what is said, what plays. Each
## has a script of its own:
##   Emberwake   Sergeant Hunker's, and the Venator in it
##   Soi         Corporal Soi's, and the 496th on Mygeeto
##   Ridge       Lieutenant Rook's, on Mimban
##   Beside      the fights beside another regiment
## They wait until the chip story's hunt has begun (ChipStory step "hunt" or
## later), so the opening and the scan aren't crowded; what Hunker tells you in
## the cockpit doesn't have to.
##
## What is Soi's alone is the link with the 496th: they share what they see every
## LINK_TURNS turns once Jygat has been held.
##
## Game.sides = {"ember": {...}, "soi": {...}, "ridge": {...}, "hunt_turn": n}

const LINK_TURNS := 8          # the 496th send intel this often
const LINK_INTEL := 25         # ... this much on one Separatist world
const APART := 3               # turns between two things that somebody comes to you about
## Whose story can only wait for you to get to know him, and who notices:
## friendship it takes, turns into the hunt, who says it, what he says, and
## what he adds once the mess is open.
const WORDS := {
	"rook": [Cast.STORY_REL, 14, "minks", "Sir, a word about Rook. Something's on his mind and he won't tell me what.\nTalk to him now and then. He'll grumble. That's how you know it's working.", "He's in the mess most evenings. Pull up a chair."],
	"tessek": [Cast.MISSION_REL, 10, "pike", "Sir, it's Cider. Soi isn't sleeping, and it's nothing I can treat.\nI think he'd tell you, if he knew you a bit better.", "He eats late. Sit with him, if you've got the time."],
}


static func state() -> Dictionary:
	Emberwake.state()
	Soi.state()
	return Game.sides


static func soi() -> Dictionary:
	return state().soi


## The chip story's hunt has begun (side stories wait for it).
static func _open() -> bool:
	return ChipStory.step() in ["hunt", "lead_scene", "lead"] and Game.phase == "campaign" and Game.game_over == ""


# ================================================================ timing

## Turns until somebody else may come to you with something new (0 = now). They
## take turns, so two stories never begin in the same breath.
static func queue() -> int:
	return maxi(0, int(Game.sides.get("next_call", 0)) - Game.turn)


## Somebody has: the next one waits this many turns.
static func called(turns := APART) -> void:
	Game.sides.next_call = maxi(int(Game.sides.get("next_call", 0)), Game.turn + turns)


## With the war's clock and after every war step.
static func tick() -> void:
	Wings.tick()          # your own fighter doesn't wait for the hunt
	if not _open():
		return
	var s := state()
	if not s.has("hunt_turn"):
		s.hunt_turn = Game.turn
	var into := Game.turn - int(s.hunt_turn)
	Emberwake.tick(into)
	# Soi's 496th, and every other regiment's call for help.
	Soi.tick(into)
	Beside.tick(into)
	Ridge.tick()
	_word(into)
	# The 496th's link: intel now and then.
	if Soi.linked() and Game.turn >= int(soi().get("next_intel", 0)):
		soi().next_intel = Game.turn + LINK_TURNS
		_link_intel()


## Somebody tells you, once, whose story waits for nothing but you.
static func _word(into: int) -> void:
	var said: Dictionary = Game.sides.get_or_add("word", {})
	for id in WORDS:
		var w: Array = WORDS[id]
		var begun := Ridge.step() != "" if id == "rook" else Soi.step() != "" or String(Soi.state().get("ask", "")) != ""
		if said.has(id) or begun or Cast.close_enough(id, w[0]):
			continue
		if into < int(w[1]) or queue() > 0 or [id, w[2]].any(func(m): return Cast.gone(m) or Cast.away(m) or Game.cast_wounded(m)):
			continue
		said[id] = Game.turn
		called()
		Game.speak.emit(String(w[2]), String(w[3]) + ("\n" + String(w[4]) if Works.open("mess") else ""), "on the comm")
		return


static func _set_step(s: Dictionary, what: String, due: bool) -> void:
	s.step = what
	if due:
		s.due = what
	Game.changed.emit()


## The story main.gd should play now ("" = none). A scene the game was
## closed in the middle of plays again.
static func take_due() -> String:
	var open := _open()
	var d := Emberwake.due(open)
	if d != "":
		Emberwake.set_flags(d)
		return d
	if open:
		d = Soi.take_due()
	if d != "":
		Soi.set_flags()
		return d
	if open:
		d = Beside.take_due()
		if d == "":
			d = Ridge.take_due()
	return d


static func story_path(what: String) -> String:
	if Soi.STORIES.has(what):
		return Soi.story_path(what)
	if Ridge.STORIES.has(what):
		return Ridge.story_path(what)
	return Beside.story_path(what) if Beside.is_story(what) else String(Emberwake.STORIES.get(what, ""))


## A story has played: the step after it.
static func after_story(what: String) -> void:
	if Emberwake.STORIES.has(what):
		Emberwake.after(what)
	elif Soi.STORIES.has(what):
		Soi.after_story(what)
	elif Ridge.STORIES.has(what):
		Ridge.after_story(what)
	else:
		Beside.after_story(what)
	Game.queue_save()
	Game.changed.emit()


# ================================================================ the 496th's link

## What the 496th see from Mygeeto: intel on a Separatist world.
static func _link_intel() -> void:
	var best := ""
	var bd := INF
	var at: Vector2 = Game.planets[Soi.WORLD].pos
	for pid in Game.planets:
		var p: Dictionary = Game.planets[pid]
		if p.owner != Game.CIS or Game.is_station(pid) or Game.intel_level(pid) >= 100:
			continue
		var d: float = at.distance_to(p.pos)
		if d < bd:
			bd = d
			best = pid
	if best == "":
		return
	var before := Game.intel_level(best)
	Game.scouting[best] = mini(100, before + LINK_INTEL)
	Game._intel_reveals(best, before)
	Game._log("Intel from the 496th Special Environment Battalion: %s, %d%%" % [Game.planets[best].name, Game.intel_level(best)], "link_496", {"planet": Game.planets[best].name})


# ================================================================ the hub

## Lines for the hub checklist, under the chip story's.
static func objectives() -> Array:
	var out := []
	out.append_array(Emberwake.objectives())
	if not (Cold.open() and Cold.step() == ""):
		out.append_array(Brig.objectives())      # (with General Renn to catch it's under the main story)
	out.append_array(Soi.objectives())
	out.append_array(Ridge.objectives())
	out.append_array(Beside.objectives())
	out.append_array(Contacts.objectives())     # what you promised another regiment
	out.append_array(Wings.objectives())
	out.append_array(Works.objectives())
	return out


static func urgent(id: String) -> bool:
	id = "tessek" if id == "soi" else id
	return Soi.asking(id) or Beside.asking(id) != "" or Ridge.asking(id)


static func talk(id: String) -> Dictionary:
	id = "tessek" if id == "soi" else id
	if Soi.asking(id):
		return Soi.talk()
	return Ridge.talk() if Ridge.asking(id) and Beside.asking(id) == "" else Beside.talk(id)     # (a regiment in trouble doesn't wait)


## "side_<regiment>", "side_intro", "side_soi" and "side_ridge".
static func act(what: String) -> void:
	if what == "side_soi":
		Soi.act()
	elif what == "side_ridge":
		Ridge.act()
	else:
		Beside.act(what.trim_prefix("side_"))
