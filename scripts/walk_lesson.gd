class_name WalkLesson
extends HoloSpeaker
## The controls on foot, taught once per campaign (Casper: no key list on the
## screen, "this can be taught to you"). Commander Minks takes you through
## them on the comm on your first walk; each line goes when you've done it.
## Where you are in it is kept in the campaign (Game.flags.walk).

## what finishes it, what he says
const STEPS := [
	["walk", "Easy, sir. You've been on ice a long while. The mouse turns your head, W, A, S and D move your feet."],
	["use", "There you go. Now come and find me, sir: walk up and press E to talk. Whoever is marked in gold has more of the story for you."],
	["free", "Need your hands for the buttons? Right click lets go of the mouse, and right click again to walk on."],
	["menu", "Last one, sir. Esc brings up the menu, to save or change anything. That's all of it. The ship's yours."],
]
const WALK_FAR := 3.0        # metres on foot before the first line goes
const LAST_LINE := 9.0       # the last one goes by itself

var _step := -1
var _line: Speech
var _far := 0.0
var _left := 0.0


func _init() -> void:
	super(460.0)


func _ready() -> void:
	show_face("minks")
	who.text = "Commander Minks"
	visible = false


## Every frame on foot. busy: a menu or a talk is open, or a scene is about to
## cut in (he doesn't start on a line he can't finish).
func step(delta: float, moved: float, free_mouse: bool, busy: bool) -> void:
	var at := int(Game.flags.get("walk", STEPS.size()))
	visible = at < STEPS.size() and not busy
	if not visible:
		return
	if at != _step:
		_step = at
		_left = LAST_LINE
		_line = Speech.type_out(text, "minks", String(STEPS[at][1]), {"radio": true})
		Sfx.play("call_in", -2.0)
	_line.tick(delta)
	_far += moved
	_left -= delta
	match String(STEPS[at][0]):
		"walk":
			if _far > WALK_FAR:
				_next()
		"free":
			if free_mouse:
				_next()
		"menu":
			if _left <= 0.0:
				_next()


## Something you did: "use" (talked to someone or used something), "menu".
func did(what: String) -> void:
	var at := int(Game.flags.get("walk", STEPS.size()))
	if at < STEPS.size() and STEPS[at][0] == what:
		_next()


func _next() -> void:
	Game.flags.walk = int(Game.flags.get("walk", 0)) + 1
	Game.queue_save()
	if _line != null:
		_line.stop()
