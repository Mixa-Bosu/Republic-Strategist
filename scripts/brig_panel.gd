extends Control
## The brig (Casper, v0.23.1): a captured Separatist admiral, and what you
## do with them. Lt. Rook makes the report.
##  * Republic Intelligence: everything about the Separatist world they know
##    best, and a good deal about two more. They never come back.
##  * Ransom through the Hutts: credits now, but they go back to the war and
##    they remember how you beat them.

var _id := ""
var _who: Label
var _sub: Label
var _line: Label
var _buttons: HBoxContainer


func _ready() -> void:
	UITheme.fill(self)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.6)
	UITheme.fill(dim)
	add_child(dim)
	var box := PanelContainer.new()
	box.anchor_left = 0.5
	box.anchor_right = 0.5
	box.anchor_top = 0.5
	box.anchor_bottom = 0.5
	box.offset_left = -360
	box.offset_right = 360
	box.offset_top = -190
	box.offset_bottom = 190
	box.add_theme_stylebox_override("panel", UITheme.box(Color(0.02, 0.025, 0.035, 0.97), UITheme.GOLD, 0, 18))
	add_child(box)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	box.add_child(col)
	col.add_child(UITheme.label("THE BRIG · PRISONER OF WAR", 14, UITheme.GOLD))
	_who = UITheme.label("", 24, UITheme.ORANGE)
	col.add_child(_who)
	_sub = UITheme.label("", 13, UITheme.MUTED, true)
	col.add_child(_sub)
	_line = UITheme.label("", 16, UITheme.TEXT, true)
	_line.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(_line)
	col.add_child(UITheme.label("Intelligence: full intel on the Separatist core world or fortress you know least about, and +50% on two more. The prisoner never returns.\nRansom: credits now, but the admiral goes back to the war with a counter to the way you beat them.", 12, UITheme.MUTED, true))
	_buttons = HBoxContainer.new()
	_buttons.add_theme_constant_override("separation", 8)
	col.add_child(_buttons)


## Opens on the first prisoner still waiting. False if the brig is empty.
func open() -> bool:
	var list: Array = Game.prisoners()
	if list.is_empty():
		hide()
		return false
	_id = list[0]
	var adm: Dictionary = Admirals.by_id(_id)
	var tr: Dictionary = Admirals.TRAITS[adm.trait]
	_who.text = adm.name
	_sub.text = "%s  ·  %s%s" % [adm.who, tr.name, ("  ·  %d more in the brig" % (list.size() - 1)) if list.size() > 1 else ""]
	var ransom: int = Admirals.RANSOM_DROID if adm.droid else Admirals.RANSOM
	if Game.cast_dead("rook"):
		_line.text = "%s is in the brig, Commander. Republic Intelligence wants %s. The Hutts have sent word too: they will pay %d credits to broker a ransom." % [
			adm.name, "the memory core" if adm.droid else "the prisoner", ransom]
	elif adm.droid:
		_line.text = "Lt. Rook: \"We pulled %s's memory core out of the wreck, sir. Intelligence can strip it for everything it knows about their worlds. Or the Hutts' slicers will pay %d credits for it and sell it straight back to the Separatists. Your call. You know mine.\"" % [adm.short, ransom]
	else:
		_line.text = "Lt. Rook: \"%s is in the brig, sir. Intelligence will get everything about their worlds out of this one. Or the Hutts will broker a ransom: %d credits, and we get to fight the same admiral twice. Your call. You know mine.\"" % [adm.short, ransom]
	for c in _buttons.get_children():
		c.queue_free()
	var ib := UITheme.button("Hand to Intelligence", func(): _done(Game.prisoner_intel(_id)))
	ib.tooltip_text = "Full intel on the Separatist core world or fortress you know least about, and +50% on two more. The prisoner never returns to the war."
	_buttons.add_child(ib)
	var rb := UITheme.button("Ransom · +%d credits" % ransom, func(): _done(Game.prisoner_ransom(_id)))
	rb.tooltip_text = "The Hutts pay you %d credits. The admiral goes back to the Separatists and will bring a counter to the way you beat them." % ransom
	_buttons.add_child(rb)
	var lb := UITheme.button("Decide later", hide)
	lb.tooltip_text = "Leave them in the brig. The Brig button in the top bar brings you back here."
	_buttons.add_child(lb)
	show()
	move_to_front()
	Sfx.play("ui_confirm")
	return true


func _done(text: String) -> void:
	if text != "":
		Game.message.emit(text)
	if not open():
		hide()


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel"):
		hide()
		get_viewport().set_input_as_handled()
