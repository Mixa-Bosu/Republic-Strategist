class_name ColdSpeaker
extends HoloSpeaker
## General Renn on the loudspeakers of Cold Store Nine, as you hear him in the
## fight (ColdPrison says what and when). No face: a grille whose bars move
## while he talks, his name, and what it comes out of.
##
## Nothing waits for him. A line that comes while a kill shot has the camera
## keeps until the camera is back, and one that is out of date by then is left
## out (LATE).

const WHO := "renn"
const HOLD := 2.4             # seconds a line stays once he's said it
const LATE := 9.0
const BARS := 9
const COLD := Color("cfe4ff")

var battle: Node
var _fight := -1
var _queue: Array = []        # [key, words, when (seconds from now), late]
var _line: Speech
var _key := ""
var _hold := 0.0
var _shown := 0.0             # 0..1: how far it has faded in
var _grille: Control
var _level: Array = []
var _t := 0.0


func _init() -> void:
	super(520.0)
	size_flags_horizontal = Control.SIZE_SHRINK_CENTER


func _ready() -> void:
	show_face("")
	_grille = Control.new()
	_grille.custom_minimum_size = Vector2(62, 62)
	_grille.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_grille.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_grille.draw.connect(_draw_grille)
	add_child(_grille)
	move_child(_grille, 0)
	for i in BARS:
		_level.append(0.0)
	who.text = "Renn"
	who.add_theme_color_override("font_color", COLD)
	var from := UITheme.label("Loudspeaker", 13, UITheme.MUTED)
	extra.add_child(from)
	hide()


## He says it `delay` seconds from now.
func say(key: String, words: String, delay := 0.0) -> void:
	_fight = int(battle._fight)
	_queue.append([key, words, delay, LATE])


func talking() -> bool:
	return _line != null


func _process(delta: float) -> void:
	if battle == null or not battle.visible or int(battle._fight) != _fight or not ColdFight.on(battle):
		if _line != null or visible:
			_quiet(false)
		_queue.clear()
		return
	for q in _queue:
		q[2] = float(q[2]) - delta
	var clear: bool = not battle.view.landing() and not battle.view.aim.playing()
	if _line != null:
		_t += delta
		_shown = minf(1.0, _shown + delta * 6.0)
		_line.tick(delta)
		if not _line.typing():
			_hold -= delta
			if _hold <= 0.0:
				_quiet(true)
	elif visible:
		_shown = maxf(0.0, _shown - delta * 4.0)
		visible = _shown > 0.0
	elif not _queue.is_empty() and float(_queue[0][2]) <= 0.0:
		_queue[0][3] = float(_queue[0][3]) - delta
		if float(_queue[0][3]) <= 0.0 or battle._ending:
			_queue.pop_front()
		elif clear:
			_begin(_queue.pop_front())
	modulate.a = smoothstep(0.0, 1.0, _shown)
	if visible:
		_bars(delta)
		_grille.queue_redraw()


func _begin(q: Array) -> void:
	_key = String(q[0])
	_hold = HOLD
	_shown = 0.0
	Sfx.play("speaker_click" if Sfx.has("speaker_click") else "call_in", -7.0)
	show()
	# (Out of the speakers themselves, wherever the camera is: in the whole hall.)
	_line = Speech.type_out(text, voice(), String(q[1]), {"radio": true})
	if battle.view.cold != null:
		battle.view.cold.speakers(true)


## His own voice, or until he has one the calmest of those that are there.
static func voice() -> String:
	return WHO if not Voice.info(WHO).is_empty() else "odom"


func _quiet(done: bool) -> void:
	if _line != null:
		_line.stop()
	_line = null
	if battle != null and battle.view != null and battle.view.cold != null:
		battle.view.cold.speakers(false)
	if done and ColdFight.on(battle) and battle.mission.has_method("heard"):
		battle.mission.heard(_key)
	elif not done:
		hide()
		_shown = 0.0


## The bars go with what he says: up with a vowel, down in a pause.
func _bars(delta: float) -> void:
	var loud := 0.0
	if _line != null and _line.typing():
		var at: int = clampi(_line.shown(_line._clock), 0, maxi(0, _line.plain.length() - 1))
		var c := _line.plain[at].to_lower() if _line.plain != "" else " "
		loud = 1.0 if "aeiouy".contains(c) else (0.08 if " .,!?".contains(c) else 0.55)
	for i in BARS:
		var mid := 1.0 - absf(i - (BARS - 1) * 0.5) / (BARS * 0.62)
		var want := loud * mid * (0.6 + 0.4 * sin(_t * 23.0 + i * 1.9) * sin(_t * 11.0 + i * 0.7))
		_level[i] = lerpf(_level[i], maxf(0.05, want), 1.0 - exp(-delta * (26.0 if want > _level[i] else 11.0)))


func _draw_grille() -> void:
	var s := _grille.size
	var r := minf(s.x, s.y) * 0.5
	var mid := s * 0.5
	_grille.draw_circle(mid, r, Color(0.02, 0.028, 0.04, 0.92))
	_grille.draw_arc(mid, r - 1.0, 0.0, TAU, 48, Color(UITheme.ACCENT, 0.85), 1.6, true)
	_grille.draw_arc(mid, r - 5.0, 0.0, TAU, 48, Color(COLD, 0.16), 1.0, true)
	var w := (r * 1.42) / BARS
	for i in BARS:
		var x := mid.x + (i - (BARS - 1) * 0.5) * w
		var most := sqrt(maxf(0.0, (r - 9.0) * (r - 9.0) - (x - mid.x) * (x - mid.x)))
		var h: float = maxf(1.6, most * float(_level[i]))
		_grille.draw_line(Vector2(x, mid.y - most), Vector2(x, mid.y + most), Color(COLD, 0.10), 1.4)
		_grille.draw_line(Vector2(x, mid.y - h), Vector2(x, mid.y + h), Color(COLD, 0.95), 2.2)
