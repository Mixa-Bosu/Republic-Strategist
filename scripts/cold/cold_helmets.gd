class_name ColdHelmets
extends HoloSpeaker
## Commander Bulwark and his man over the helmet comms while they are in the
## yard (ColdAlarms says what and when): a blue bust, a name, the words. Two of
## them can follow each other.
##
## Nothing waits for them. A line that comes while a kill shot has the camera
## keeps until the camera is back, and one that is out of date by then is left
## out (LATE).

const HOLD := 2.0             # seconds a line stays once it is said
const LATE := 9.0
const GAP := 0.35

var battle: Node
var _fight := -1
var _queue: Array = []        # [who (a soldier), words, when (seconds from now), late]
var _line: Speech
var _hold := 0.0
var _wait := 0.0
var _shown := 0.0             # 0..1: how far it has faded in


func _init() -> void:
	super(520.0)
	size_flags_horizontal = Control.SIZE_SHRINK_CENTER


func _ready() -> void:
	extra.add_child(UITheme.label("Helmet comms", 13, UITheme.MUTED))
	hide()


func say(_key: String, by: Dictionary, words: String, delay := 0.0) -> void:
	_fight = int(battle._fight)
	_queue.append([by, words, delay, LATE])


func talking() -> bool:
	return _line != null or not _queue.is_empty()


func _process(delta: float) -> void:
	if battle == null or not battle.visible or int(battle._fight) != _fight or not ColdFight.on(battle):
		if _line != null or visible:
			_quiet()
			_shown = 0.0
			hide()
		_queue.clear()
		return
	for q in _queue:
		q[2] = float(q[2]) - delta
	_wait -= delta
	var clear: bool = not battle.view.landing() and not battle.view.aim.playing()
	if _line != null:
		_shown = minf(1.0, _shown + delta * 6.0)
		_line.tick(delta)
		if not _line.typing():
			_hold -= delta
			if _hold <= 0.0:
				_quiet()
				_wait = GAP
	elif not _queue.is_empty() and float(_queue[0][2]) <= 0.0:
		_queue[0][3] = float(_queue[0][3]) - delta
		if float(_queue[0][3]) <= 0.0:
			_queue.pop_front()
		elif clear and _wait <= 0.0:
			_begin(_queue.pop_front())
	if _line == null and visible:
		_shown = maxf(0.0, _shown - delta * 4.0)
		visible = _shown > 0.0
	modulate.a = smoothstep(0.0, 1.0, _shown)


func _begin(q: Array) -> void:
	var by: Dictionary = q[0]
	var id := String(by.get("id", by.get("cast", "")))
	show_face(id if id != "" else "man%d" % int(by.get("uid", 0)), {} if id != "" else by)
	who.text = "Cmdr. Bulwark" if id == "bulwark" else String(by.name)
	_hold = HOLD
	Sfx.play("call_in", -8.0)
	show()
	_line = Speech.type_out(text, id if id != "" else Voice.of(by), String(q[1]), {"radio": true})


func _quiet() -> void:
	if _line != null:
		_line.stop()
	_line = null
