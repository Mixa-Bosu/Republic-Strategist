class_name BedLesson
extends HoloSpeaker
## Cider shows you how a wounded man gets a bed, once. He asks the first time
## there's a hurt man and a free infirmary bed at the same world, opens that
## world's screen himself and stays on the comm: the infirmary's pad, Admit,
## how long it takes. Each line goes when you've done it. With wounded aboard
## and no bed where they are he only tells you where to take them.
## You can ask him for it again later. If he's dead, whoever does his job
## (Memories.doctor).
## Where you are in it is kept in the campaign (Game.flags.bed_lesson).

const STEPS := ["pad", "admit", "rest", "ship"]
const AGAIN := 2              # "Not right now": he asks again this many turns later
const WIDE := 560.0
const UNDER := 170.0          # he stands over the planet, this far down the page

var _at := -1                 # the step he's on (-1 = he hasn't started)
var _in := 0                  # men in bed when he said so
var _line: Speech
var _ok: Button
var _t := 0.0
var _mark := Rect2()


# ================================================================ where the beds are

## The infirmaries that work: [{pid, slot, free}].
static func _wards() -> Array:
	var out := []
	for pid in Game.planets:
		if Game.planets[pid].owner != Game.REPUBLIC:
			continue
		var slots: Array = Game.planets[pid].get("slots", [])
		for i in slots.size():
			if slots[i].kind == "infirmary" and not slots[i].get("broken", false):
				out.append({"pid": pid, "slot": i, "free": Game.infirmary_beds(slots[i]) - Game.infirmary_patients(slots[i]).size()})
	return out


## A world with a hurt man and a bed for him: {pid, slot, men}. {} = none.
static func place() -> Dictionary:
	for w in _wards():
		var men: Array = Game.wounded_at(w.pid)
		if w.free > 0 and not men.is_empty():
			return {"pid": w.pid, "slot": w.slot, "men": men}
	return {}


## Everybody hurt who isn't in a bed yet.
static func hurt() -> Array:
	return RankRules.men().filter(func(t): return t.get("wounded", false) and not t.get("in_infirmary", false))


## The opening's fleets come first.
static func _quiet() -> bool:
	return not Prologue.active() or Prologue.step() in ["foothold", "runner", "dig_in"]


# ================================================================ his talk

static func urgent(id: String) -> bool:
	if Game.phase != "campaign" or Game.flags.has("bed_lesson") or id != Memories.doctor() or not _quiet():
		return false
	if Cast.gone(id) or Game.cast_wounded(id) or Greetings.pending(id) or Game.turn < int(Game.flags.get("bed_later", 0)):
		return false
	if not place().is_empty():
		return true
	return not Prologue.active() and not Game.flags.has("bed_told") and not hurt().is_empty()


static func talk(_id: String) -> Dictionary:
	var n := {}
	var at := place()
	if at.is_empty():
		n.start = {"say": _where_to(), "opts": [["\"We'll get them there.\"", "!bed_told>", 2]]}
		return {"id": "chat", "title": "The wounded", "nodes": n}
	var first := String(at.men[0].name)
	n.start = {"say": ["Sir. A word about the wounded.",
		("%s is hurt, and he's telling everybody he's fine. He isn't." % first) if at.men.size() == 1 else ("%d of ours are hurt. %s says he's fine. He isn't." % [at.men.size(), first]),
		"There's a free bed in the infirmary on %s, but nobody gets into it until you sign him in. Shall I show you how?" % Game.planets[at.pid].name],
		"opts": [["\"Show me.\"", "!bed_show>", 2], ["\"I know how it works.\"", "!bed_skip>skip", 0], ["\"Not right now.\"", "!bed_later>", 0]]}
	n.skip = {"say": ["Good. Then I'll stop following you round with a clipboard.", "If it slips your mind, ask me. He won't."],
		"opts": [["\"Thanks, %s.\"" % Cast.surname(Memories.doctor()), "", 0]]}
	return {"id": "chat", "title": "The wounded", "nodes": n}


static func _where_to() -> Array:
	var men := hurt()
	var out := ["Sir. %s" % ("%s is hurt, and there's no bed for him here." % men[0].name if men.size() == 1 else "%d of ours are hurt, and there are no beds for them here." % men.size())]
	var wards := _wards()
	if wards.is_empty():
		out.append("We need an infirmary. Any world of ours with a free pad will do.")
	else:
		out.append("There's an infirmary on %s. Their ship has to be there before I can put anybody in it." % Game.planets[wards[0].pid].name)
	out.append("Come and find me when we've got them to a bed, and I'll show you the rest.")
	return out


## Any other time you talk to him: an answer that starts it again.
static func ask(id: String) -> Array:
	if id != Memories.doctor() or not (Game.flags.has("bed_lesson") or Game.flags.has("bed_later")) or place().is_empty():
		return []
	return [["\"Show me how to get a man into a bed.\"", "!bed_show>", 0]]


static func act(what: String) -> void:
	match what:
		"bed_later":
			Game.flags.bed_later = Game.turn + AGAIN
		"bed_told":
			Game.flags.bed_told = true
		_:
			Game.flags.bed_lesson = 0 if what == "bed_show" else STEPS.size()
	Game.queue_save()
	Game.changed.emit()


# ================================================================ on the planet's screen

func _init() -> void:
	super(WIDE)


func _ready() -> void:
	_ok = UITheme.call_to(UITheme.button("Got it", _press))
	_ok.focus_mode = Control.FOCUS_NONE
	extra.add_child(_ok)
	hide()


## Every frame while the page is open. view: the PlanetView.
func step(delta: float, view: Control) -> void:
	var at := int(Game.flags.get("bed_lesson", STEPS.size()))
	if at >= STEPS.size():
		if visible:
			_hush()
		return
	var pad := _pad(view)
	if pad < 0:
		if visible:
			_hush()
		return
	if at != _at or not visible:
		if not _say(STEPS[at], view, pad):
			_next()              # nothing to show on this one
			return
		_at = at
	_t += delta
	_line.tick(delta)
	match STEPS[at]:
		"pad":
			if view._tab == "surface" and view._slot == pad:
				_next()
		"admit":
			if _beds(view, pad) > _in:
				_next()
	var l: float = view._left.get_global_rect().end.x
	var r: float = view._right.get_global_rect().position.x
	stand_at(Vector2((l + r - WIDE) * 0.5, UNDER))
	_mark = _around(STEPS[at], view, pad)
	queue_redraw()


## The infirmary of the world on the screen (-1 = none that works).
func _pad(view: Control) -> int:
	for w in _wards():
		if w.pid == view.planet_id:
			return w.slot
	return -1


func _beds(view: Control, pad: int) -> int:
	return Game.infirmary_patients(Game.planets[view.planet_id].slots[pad]).size()


## False = there's nothing to say about this one here.
func _say(what: String, view: Control, pad: int) -> bool:
	var words := ""
	var button := "Got it"
	var men := Game.wounded_at(view.planet_id)
	match what:
		"pad":
			if view._tab == "surface" and view._slot == pad:
				return false
			words = "That's everything we've built on %s. Click the infirmary." % Game.planets[view.planet_id].name
			button = ""
		"admit":
			_in = _beds(view, pad)
			if men.is_empty() or _in >= Game.infirmary_beds(Game.planets[view.planet_id].slots[pad]):
				return false
			words = "Beds on top, and under them everybody who needs one. Click Admit %s, before he walks off again." % men[0].name
			button = "Not now"
		"rest":
			var turns := ceili(Game.INFIRMARY_MINUTES * 60.0 / Game.TICK_SECONDS)
			words = "That's all it is. %d turns and he's fit to fight.%s Next time, bring their ship to the infirmary's world first, then sign them in here." % [turns,
				" There are %d more waiting." % men.size() if men.size() > 1 else (" %s is still waiting." % men[0].name if men.size() == 1 else "")]
		"ship":
			words = "One more thing. The Mixoo-1's med bay takes one wounded man at a time, all by itself. It's slower, but it flies." if Game.ship_has(Game.mixoo_ship(), "medbay") \
				else "One more thing. A ship can have a med bay of her own. It takes one wounded man at a time, all by itself. It's a Special on the ship's screen."
	var who_id := Memories.doctor()
	show_face(who_id)
	who.text = Cast.short_of(who_id)
	_ok.text = button
	_ok.visible = button != ""
	UITheme.call_to(_ok, button == "Got it")
	_line = Speech.type_out(text, who_id, words, {"radio": true})
	Sfx.play("call_in", -4.0)
	_t = 0.0
	show()
	return true


## "Got it", or "Not now" while he waits for you to admit somebody: that's the end of it.
func _press() -> void:
	if STEPS[_at] == "admit":
		Game.flags.bed_lesson = STEPS.size() - 1
	_next()


func _next() -> void:
	Game.flags.bed_lesson = int(Game.flags.get("bed_lesson", 0)) + 1
	Game.queue_save()
	if _line != null:
		_line.stop()
	if int(Game.flags.bed_lesson) >= STEPS.size():
		_hush()


func _hush() -> void:
	if _line != null:
		_line.stop()
	_at = -1
	hide()


# ---------------------------------------------------------------- the light round what he means

func _around(what: String, view: Control, pad: int) -> Rect2:
	match what:
		"pad":
			var b: Control = view.pad_button(pad)
			return b.get_global_rect() if b != null else Rect2()
		"admit":
			var c: Control = view.admit_button()
			return c.get_global_rect() if c != null else Rect2()
	return Rect2()


func _draw() -> void:
	ShipLesson.light(self, _mark, _t)
