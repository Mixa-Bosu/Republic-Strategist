class_name ShipLesson
extends HoloSpeaker
## Sgt. Hunker talks you through a ship's own screen, once. He asks once Anaxes
## is free and there's money for a fitting; he puts the ship up himself and
## stays on the comm while you do it: the three fittings, buying one, the lock
## on level 2, repairs, her name. Each line goes when you've done it. You can
## ask him for it again later.
## Where you are in it is kept in the campaign (Game.flags.ship_lesson).

const WHO := "hunker"
const STEPS := ["three", "slot", "buy", "level", "health", "name"]
const AGAIN := 3              # "Not right now": he asks again this many turns later
const WIDE := 560.0
const FOOT := 24.0            # how far off the bottom of the page he is

const CLICK := {
	"util": "Click Special. That's everything that isn't shooting or getting shot.",
	"def": "Click Defence. That's what keeps the outside outside.",
	"off": "Click Weapons. That's the bit that goes bang. My favourite bit.",
}
const BUY := {
	"util": "Pick one and pay for it. I'd have the med bay. One wounded man at a time, and he's fit again while we fly.",
	"def": "Pick one and pay for it. Shields soak it up, plating takes it on the chin. Better hers than yours.",
	"off": "Pick one and pay for it. Turbolasers for everything, ion for shields, flak for fighters. You can't go wrong. I have, but you can't.",
}
const NAMES := {"util": "Special", "def": "Defence", "off": "Weapons"}

var _at := -1                 # the step he's on (-1 = he hasn't started)
var _for := -1                # which ship he said it about
var _slot := ""               # the fitting this step is about
var _had := ""                # what was in it when he said so
var _line: Speech
var _ok: Button
var _t := 0.0


# ================================================================ his talk

## The ship he'd show you: the Mixoo-1, else the first that can be fitted out.
static func ship() -> Dictionary:
	var best := {}
	for a in Game.armies:
		if not Game.fittings.takes(a) or Game.ship_fighting(a):
			continue
		if a.ship == "mixoo":
			return a
		if best.is_empty():
			best = a
	return best


static func urgent(id: String) -> bool:
	if id != WHO or Game.flags.has("ship_lesson") or Game.phase != "campaign" or not SoFar.has("free"):
		return false
	if Cast.gone(id) or Game.cast_wounded(id) or Greetings.pending(id) or Game.turn < int(Game.flags.get("ship_later", 0)):
		return false
	var a := ship()
	return not a.is_empty() and Fittings.SLOTS.any(func(s): return can_buy(a, s))


## Is there something for this slot she hasn't got and you can pay for?
static func can_buy(a: Dictionary, slot: String) -> bool:
	return Game.fittings.choices(a, slot).any(func(f): return Game.fittings.offer(a, f).act == "buy" and Game.fittings.problem(a, f) == "")


static func talk(_id: String) -> Dictionary:
	var hole: bool = _empty(ship()) != ""
	var n := {}
	n.start = {"say": (["Sir! Good timing. The shooting's stopped, there's money in the box, and I've got a ship with a hole in her.",
		"*He holds up both hands.* A slot, sir! An empty slot. Nobody panic."] if hole else
		["Sir! Good timing. The shooting's stopped, there's money in the box, and I've got a ship that wants something nice."]) + [
		"You can bolt things onto a ship. Bigger guns, thicker skin, a bed for whoever I flew too close to something. Nobody's ever walked you through it, have they?"],
		"opts": [["\"Show me.\"", "!ship_show>", 2], ["\"I know my way around a ship.\"", "!ship_skip>skip", 0], ["\"Not right now.\"", "!ship_later>", 0]]}
	n.skip = {"say": ["Course you do. You had a whole fleet once, and I once parked on a senator.",
		"If it ever slips your mind, just ask me."],
		"opts": [["\"Carry on, Sergeant.\"", "", 0]]}
	return {"id": "chat", "title": "A hole in the ship", "nodes": n}


## Any other time you talk to him: an answer that starts it again.
static func ask(id: String) -> Array:
	if id != WHO or not (Game.flags.has("ship_lesson") or Game.flags.has("ship_later")) or ship().is_empty():
		return []
	return [["\"Show me how to fit out a ship.\"", "!ship_show>", 0]]


static func act(what: String) -> void:
	if what == "ship_later":
		Game.flags.ship_later = Game.turn + AGAIN      # (his other talks go on meanwhile)
	else:
		Game.flags.ship_lesson = 0 if what == "ship_show" else STEPS.size()
	Game.queue_save()
	Game.changed.emit()


## The first of her slots with nothing in it ("" = she's full).
static func _empty(a: Dictionary) -> String:
	for s in ["util", "def", "off"]:
		if not a.is_empty() and Game.fittings.fitted(a, s) == "":
			return s
	return ""


# ================================================================ on the ship's screen

func _init() -> void:
	super(WIDE)


func _ready() -> void:
	show_face(WHO)
	who.text = "Sgt. Hunker"
	_ok = UITheme.call_to(UITheme.button("Got it", _next))
	_ok.focus_mode = Control.FOCUS_NONE
	extra.add_child(_ok)
	hide()


## Every frame while the page is open. view: the ShipView.
func step(delta: float, view: Control) -> void:
	var at := int(Game.flags.get("ship_lesson", STEPS.size()))
	if at >= STEPS.size() or view._sheet != "":
		if at < STEPS.size() and STEPS[at] == "name" and view._sheet == "her":
			_next()              # (you've found it)
		if visible:
			_hush()
		return
	var a: Dictionary = view._ship()
	if a.is_empty() or not Game.fittings.takes(a):
		if visible:
			_hush()
		return
	if at != _at or int(a.id) != _for or not visible:
		if not _say(STEPS[at], a, view):
			_next()              # nothing to show on this one
			return
		_at = at
		_for = int(a.id)
	_t += delta
	_line.tick(delta)
	match STEPS[at]:
		"slot":
			if view._open == _slot:
				_next()
		"buy":
			if Game.fittings.fitted(a, _slot) != _had:
				_next()
	var l: float = view._left.get_global_rect().end.x
	var r: float = view._right.get_global_rect().position.x
	stand_at(Vector2((l + r - WIDE) * 0.5, view.size.y - FOOT))
	_mark = _around(STEPS[at], view)
	queue_redraw()


## False = there's nothing to say about this one on this ship.
func _say(what: String, a: Dictionary, view: Control) -> bool:
	var words := ""
	var button := "Got it"
	match what:
		"three":
			words = "There she is. On the right, that's all she carries: a weapon, a defence and a special. One of each. I asked for two. I was told to sit down."
		"slot":
			_slot = _wanted(a)
			if view._open == _slot:
				return false
			words = CLICK[_slot]
			button = ""
		"buy":
			_slot = view._open
			_had = Game.fittings.fitted(a, _slot)
			if not can_buy(a, _slot):
				words = "Bit short today, sir. Come back when there's money in the box. What you buy stays bought, so you can swap back and forth for free."
			elif _had == "":
				words = BUY[_slot] + " Swapping back later is free."
				button = "Not now"
			else:
				words = "She's full up, so anything new goes in where the old one was. What you've paid for stays yours, sir. Swapping back is free."
		"level":
			_slot = _locked(a, view._open)
			if _slot == "":
				return false
			words = "%sSee the padlock? The next level takes plans, and plans take %s. Click the lock and you're at %s desk. Don't touch the pens." % [
				"Now click %s. " % NAMES[_slot] if view._open != _slot else "",
				"research" if Cast.gone("vale") else "Vale", "the research" if Cast.gone("vale") else "his"]
		"health":
			words = "Left side: how much ship you've got left, and who's aboard. She comes home with holes in her, the repair button turns up right there. Costs credits. So does a new ship."
		"name":
			words = "Last one. Click her name. New name, new paint, and how she fights when you're not looking. That's the lot, sir. Lesson's free. The guns aren't."
	_ok.text = button
	_ok.visible = button != ""
	if button == "Got it":
		UITheme.call_to(_ok)
	else:
		UITheme.call_to(_ok, false)
	_line = Speech.type_out(text, WHO, words, {"radio": true})
	Sfx.play("call_in", -4.0)
	_t = 0.0
	show()
	return true


## The slot worth opening: an empty one you can fill, an empty one, any.
func _wanted(a: Dictionary) -> String:
	for s in ["util", "def", "off"]:
		if Game.fittings.fitted(a, s) == "" and can_buy(a, s):
			return s
	for s in ["util", "def", "off"]:
		if can_buy(a, s):
			return s
	return "util"


## A slot whose fitting waits on research for its next level: the open one if
## it can be.
func _locked(a: Dictionary, open_now: String) -> String:
	for s in [open_now, "off", "def", "util"]:
		var fam := Fittings.family_of(Game.fittings.fitted(a, s))
		if fam != "" and Game.fittings.offer(a, fam).act == "ask":
			return s
	return ""


func _next() -> void:
	Game.flags.ship_lesson = int(Game.flags.get("ship_lesson", 0)) + 1
	Game.queue_save()
	if _line != null:
		_line.stop()
	if int(Game.flags.ship_lesson) >= STEPS.size():
		_hush()


func _hush() -> void:
	if _line != null:
		_line.stop()
	_at = -1
	hide()


## You went to Vale's desk from the lock (ShipView.research_requested).
func went_to_vale() -> void:
	if visible and _at == STEPS.find("level"):
		_next()


# ---------------------------------------------------------------- the light round what he means

var _mark := Rect2()


func _around(what: String, view: Control) -> Rect2:
	match what:
		"three", "buy":
			var c: Control = view._right if what == "three" else view._panes.get(_slot)
			return c.get_global_rect() if is_instance_valid(c) else Rect2()
		"slot", "level":
			var pane: Control = view._panes.get(_slot)
			if not is_instance_valid(pane):
				return Rect2()
			if what == "level" and view._open == _slot:
				for b in pane.find_children("*", "Button", true, false):
					if b.has_meta("lock") and Game.fittings.in_use(view._ship(), b.get_meta("lock")):
						return b.get_global_rect()
			return pane.get_global_rect()
		"health":
			return view._left.get_global_rect()
		"name":
			return view._name.get_global_rect()
	return Rect2()


func _draw() -> void:
	light(self, _mark, _t)


## A gold frame round mark (on the screen), and a ring that goes out from it.
static func light(on: Control, mark: Rect2, t: float) -> void:
	if not mark.has_area():
		return
	var at := Rect2(mark.position - on.global_position, mark.size)
	var still := UITheme.box(Color(0, 0, 0, 0), Color(UITheme.GOLD, 0.85), 14)
	still.set_border_width_all(2)
	on.draw_style_box(still, at.grow(5.0))
	var k := fposmod(t * 0.7, 1.0)
	var ring := UITheme.box(Color(0, 0, 0, 0), Color(UITheme.GOLD, 0.8 * (1.0 - k)), 16)
	ring.set_border_width_all(2)
	on.draw_style_box(ring, at.grow(5.0 + 12.0 * k))
