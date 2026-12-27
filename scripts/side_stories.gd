class_name SideStories
extends RefCounted
## The side stories' front door: what is due, what is said, what plays. Each
## has a script of its own:
##   Emberwake   Sergeant Hunker's, and the Venator in it (Casper, Dec 26)
##   Beside      the fights beside another regiment (v0.89), Soi's 496th first
## They wait until the chip story's hunt has begun (ChipStory step "hunt" or
## later), so the opening and the scan aren't crowded; what Hunker tells you in
## the cockpit doesn't have to.
##
## "CPL Soi: ex-212th, transferred to the 77th after his platoon was disbanded.
## His brothers who went to the 496th are in trouble on the ground. Helping them
## opens links with the 496th." (Casper, Dec 21) What is Soi's alone is that
## link: they share what they see every LINK_TURNS turns once they're relieved.
##
## Game.sides = {"ember": {...}, "soi": {...}, "hunt_turn": n}

const LINK_TURNS := 8          # the 496th send intel this often
const LINK_INTEL := 25         # ... this much on one Separatist world


static func state() -> Dictionary:
	Emberwake.state()
	if not Game.sides.has("soi"):
		Game.sides.soi = {"step": ""}
	return Game.sides


static func soi() -> Dictionary:
	return state().soi


static func soi_step() -> String:
	return String(soi().get("step", ""))


## The chip story's hunt has begun (side stories wait for it).
static func _open() -> bool:
	return ChipStory.step() in ["hunt", "lead_scene", "lead"] and Game.phase == "campaign" and Game.game_over == ""


# ================================================================ timing

## With the war's clock and after every war step.
static func tick() -> void:
	if not _open():
		return
	var s := state()
	if not s.has("hunt_turn"):
		s.hunt_turn = Game.turn
	var into := Game.turn - int(s.hunt_turn)
	Emberwake.tick(into)
	# Soi's 496th, and every other regiment's call for help.
	Beside.tick(into)
	# The 496th's link: intel now and then.
	if soi_step() == "done" and Game.turn >= int(soi().get("next_intel", 0)):
		soi().next_intel = Game.turn + LINK_TURNS
		_link_intel()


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
	return Beside.take_due() if open else ""


static func story_path(what: String) -> String:
	return Beside.story_path(what) if Beside.is_story(what) else String(Emberwake.STORIES.get(what, ""))


## A story has played: the step after it.
static func after_story(what: String) -> void:
	if Emberwake.STORIES.has(what):
		Emberwake.after(what)
	else:
		Beside.after_story(what)
	Game.queue_save()
	Game.changed.emit()


# ================================================================ the 496th's link

## What the 496th see from Mygeeto: intel on a Separatist world.
static func _link_intel() -> void:
	var best := ""
	var bd := INF
	var at: Vector2 = Game.planets[Beside.FIGHTS["496"].world].pos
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
	out.append_array(Beside.objectives())
	out.append_array(Contacts.objectives())     # what you promised another regiment
	return out


static func urgent(id: String) -> bool:
	return Beside.asking("tessek" if id == "soi" else id) != ""


static func talk(id: String) -> Dictionary:
	return Beside.talk("tessek" if id == "soi" else id)


## "side_<regiment>" and "side_intro".
static func act(what: String) -> void:
	Beside.act(what.trim_prefix("side_"))
