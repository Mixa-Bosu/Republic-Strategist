class_name SoiPick
extends VetPick
## "2 soldiers are to go on one mission and the rest on another" (Casper): who
## climbs the tower. VetPick's page (the way to Christophsis) with your men on
## Mygeeto on it; everybody you don't pick is Team B.

const NEED := 2
## What each kind of man says about it.
const LINES := {
	"infantry": ["Up there. Right.", "Two of us. I've had worse odds. Not much worse.", "I'll try not to look down."],
	"sniper": ["Quiet, I can do.", "I'd sooner shoot it. But I'll climb it."],
	"medic": ["If anybody falls off, it had better not be me.", "Somebody should bring bandages."],
	"heavy": ["Sneaking. Me. ...Yes, sir.", "I'll leave the big one with Team B."],
	"ordnance": ["Did somebody say charges?", "I'll carry the charges. No, really. I'll carry them."],
	"signaller": ["An array that size? I'd like to see it before it goes."],
	"mp": ["Nobody gets past me. So I know how it's done."],
	"pilot": ["I'm used to being higher up than that, sir."],
	"arc": ["Finally."],
	"arf": ["I'll find us a way through."],
	"barc": ["No speeder? ...No speeder."],
	"commando": ["Two is plenty."],
}
const SOI := ["I'd like to go, sir. They're waiting on that tower.", "They've waited long enough, sir."]

var men: Array = []


func _ready() -> void:
	super()
	_foot.get_child(0).hide()          # ("Not yet": they're on the ice already)


## who: everybody who could go.
func choose(who: Array) -> void:
	men = who
	chosen.clear()
	_queue.clear()
	_say_nothing()
	_fill()
	show()


func _leave() -> void:
	if chosen.size() != NEED:
		Sfx.play("ui_refused")
		return
	Sfx.play("ui_confirm")
	_say_nothing()
	hide()
	picked.emit(chosen[0], chosen[1])


func close() -> void:
	pass


## (Esc is the pause menu here: SoiRun.)
func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and (event as InputEventKey).keycode == KEY_ESCAPE:
		return
	super(event)


func _fill() -> void:
	for c in _pane.get_children():
		_pane.remove_child(c)
		c.queue_free()
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	_pane.add_child(col)
	var names := VBoxContainer.new()
	names.add_theme_constant_override("separation", -2)
	col.add_child(names)
	names.add_child(UITheme.title("Team A: the tower", 24))
	names.add_child(UITheme.label("Goal: destroy the communications array", 15, UITheme.GOLD))
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	col.add_child(scroll)
	_list = VBoxContainer.new()
	_list.add_theme_constant_override("separation", 6)
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_list)
	_free = men
	for i in men.size():
		_list.add_child(_row(men[i], i, men[i] in chosen))
	var rest := men.filter(func(t): return not t in chosen)
	names.add_child(UITheme.label("Team B: %d, with 3 men of the 496th. Goal: hold the city" % rest.size(), 14, UITheme.MUTED))
	Sfx.wire_buttons(_pane)
	_tally()


func _tally() -> void:
	_count.text = "Picked: %d of %d" % [chosen.size(), NEED]
	_go.disabled = chosen.size() != NEED


func _answer(t: Dictionary) -> Array:
	if String(t.get("cast", "")) == "tessek":
		return [[t, SOI[chosen.size() - 1]]]
	var kind := Classes.of(t)
	var lines: Array = LINES.get(kind, LINES.infantry)
	return [[t, lines[int(t.get("uid", 0)) % lines.size()]]]
