class_name DeckComms
extends HoloSpeaker
## Pte. Vale on the comm during your first boarding (Casper, Dec 23: "Would
## also be good to have Vale on comms during the first boarding mission to tell
## you that the consoles are a good source for getting things"). He sees what
## the squad's helmets see: he says his piece as you start, names each console
## as somebody gets near it, and logs what you do with it. By the book, as ever.
##
## Nothing waits for him, and he waits for you: not a word over a kill shot, a
## landing or the droids' turn. Only on the ship that has to be boarded
## (Battle.by_hand). The words are drafts: Casper writes the crew's.

const WHO := "vale"
const NEAR := 6               # steps from a console when he brings it up
const HOLD := 2.6             # seconds a line stays once he's said it
const GAP := 0.8              # ... and a breath before the next

## What he says as you arrive, the first time and on another try.
const START := [
	"Vale here, sir. I'm on your comms for this one. The consoles on that ship are a good source for getting things: credits, intel, where the droids are. Regulations say search every one."]
const AGAIN := ["Vale again, sir. The consoles are where you left them. I kept your place in the checklist."]
## Somebody is near one (poi id, "loot" for any strongbox).
const SEES := {
	"data": "That's the ship's computer, sir. It copies its records to us, or shows you every droid aboard. It only does one of the two. I have complained.",
	"console": "That's a security console, sir. It locks the escape pods, so their commander has to stay for the paperwork.",
	"loot": "There's a strongbox in there, sir. Whatever is inside is ours under article nine.",
	"helm": "That's the helm, sir. One man on it and every droid aboard shuts down.",
}
## Somebody has used it.
const DONE := {
	"records": "Records received, sir. Eleven thousand pages, none of them numbered. I'll start tonight.",
	"track": "Every droid aboard is on your display, sir. It won't last, so please be prompt.",
	"console": "Pods locked, sir. Their commander will have to do the override by hand.",
	"loot": "Strongbox logged, sir. Thank you for not keeping any of it.",
}

var battle: Node
var _fight := -1              # the battle he's talking about
var _said := {}               # what he has said in it
var _queue: Array = []        # [key, words]: what he still has to say
var _line: Speech
var _wait := 0.0
var _hold := 0.0
var _look := 0.0              # he looks round for consoles now and then, not every frame


func _init() -> void:
	super(520.0)
	size_flags_horizontal = Control.SIZE_SHRINK_CENTER


func _ready() -> void:
	show_face(WHO)
	who.text = String(Cast.info(WHO).name)
	hide()


func _process(delta: float) -> void:
	if battle == null or not battle.visible or not battle.by_hand() or battle._ending:
		if _line != null or visible:
			_quiet()
		_fight = -1
		return
	if int(battle._fight) != _fight:
		_begin()
	var clear: bool = not battle.view.landing() and not battle.view.aim.playing() and (battle.hud.talk.by as Dictionary).is_empty()
	_look -= delta
	if clear and _look <= 0.0:
		_look = 0.25
		_look_round()
	if _line != null:
		# (Half way through he waits as well: the rest comes when it's quiet.)
		if _line.typing() and (not clear or not battle.player_turn):
			visible = battle.player_turn
			return
		show()
		_line.tick(delta)
		if _line.typing():
			return
		_hold -= delta
		if _hold <= 0.0:
			_quiet()
			_wait = GAP
		return
	_wait -= delta
	if _wait > 0.0 or _queue.is_empty() or not clear or not battle.player_turn:
		return
	var next: Array = _queue.pop_front()
	# (It has been used by now: no need to say what it is.)
	if SEES.has(next[0]) and _used(next[0]):
		return
	Sfx.play("call_in", -6.0)
	show()
	_hold = HOLD
	_line = Speech.type_out(text, WHO, String(next[1]), {"radio": true})


func _begin() -> void:
	_quiet()
	_fight = int(battle._fight)
	_said = {}
	_queue = []
	_wait = 1.2
	var again: bool = int(battle.prize.get("tried", 0)) > 0
	_say("start", (AGAIN if again else START)[0])


func _quiet() -> void:
	if _line != null:
		_line.stop()
	_line = null
	hide()


func _say(key: String, words: String) -> void:
	if _said.has(key):
		return
	_said[key] = true
	_queue.append([key, words])


## What is within reach of somebody, and what has been used since.
func _look_round() -> void:
	if String(battle.data_used) != "":
		_say("done_data", DONE[String(battle.data_used)])
	if battle.console_used and battle.leader_state in ["wipe", "run", "pod", "cornered"]:
		_say("done_console", DONE.console)
	if int(battle.loot_found) > 0:
		_say("done_loot", DONE.loot)
	if not _queue.is_empty():
		return
	var men: Array = battle.alive(Game.REPUBLIC)
	if men.is_empty():
		return
	var steps: Dictionary = battle._walk_field(men.map(func(u): return u.cell))
	for id in battle.deck.poi:
		var at = battle.deck.poi[id]
		var key := kind_of(String(id))
		if at is Vector2i and SEES.has(key) and not _said.has(key) and not _used(key) and int(steps.get(at, 99)) <= NEAR:
			_say(key, SEES[key])
			return


static func kind_of(id: String) -> String:
	return "loot" if id.begins_with("loot") else id


func _used(key: String) -> bool:
	match key:
		"data":
			return String(battle.data_used) != "" or battle.prize.get("records", false)
		"console":
			# (With nobody in command to keep aboard there is nothing to say.)
			return battle.console_used or not battle.leader_state in ["wipe", "run", "pod", "cornered"]
		"loot":
			return int(battle.loot_found) > 0
		"helm":
			return battle.helm_taken
	return false
