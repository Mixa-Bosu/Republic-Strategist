class_name OfficerPick
extends Control
## The three officers High Command has for an open post (Casper, Dec 22: "I
## want you to be able to recruit officers"). They stand on the projector, a
## card under each: his style, what his ship gets from it and the order he can
## shout in a fight. Click one, then recruit him. A page of the Squad
## management terminal (army_screen.gd); the rules are in Officers.

signal done(t: Dictionary)            ## he's aboard ({} = changed your mind)

const CARD := 312.0
const GAP := 18.0

var _stage: TeamStage
var _title: Label
var _sub: Label
var _cards: HBoxContainer
var _go: Button
var _why: Label
var _one := {}                        ## the one you clicked
var _ship := {}


func _ready() -> void:
	UITheme.fill(self)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title = UITheme.title("Pick an officer", 32)
	_title.anchor_right = 1
	_title.offset_top = 20
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_title)
	_sub = UITheme.label("", 16, UITheme.MUTED)
	_sub.anchor_right = 1
	_sub.offset_top = 64
	_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_sub)
	_stage = TeamStage.new()
	_stage.anchor_left = 0.5
	_stage.anchor_right = 0.5
	_stage.anchor_bottom = 1
	var half := CARD * 1.5 + GAP
	_stage.offset_left = -half - 40
	_stage.offset_right = half + 40
	_stage.offset_top = 44
	_stage.offset_bottom = -346
	add_child(_stage)
	_stage.picked.connect(func(t: Dictionary):
		if not t.is_empty():
			Sfx.play("ui_click")
			_choose(t))
	_stage.resized.connect(_spread)
	_cards = HBoxContainer.new()
	_cards.alignment = BoxContainer.ALIGNMENT_CENTER
	_cards.add_theme_constant_override("separation", int(GAP))
	_cards.anchor_right = 1
	_cards.anchor_top = 1
	_cards.anchor_bottom = 1
	_cards.offset_top = -338
	_cards.offset_bottom = -148
	_cards.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_cards)
	var bar := VBoxContainer.new()
	bar.anchor_left = 0.5
	bar.anchor_right = 0.5
	bar.anchor_top = 1
	bar.anchor_bottom = 1
	bar.offset_left = -260
	bar.offset_right = 260
	bar.offset_top = -138
	bar.offset_bottom = -70
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.add_theme_constant_override("separation", 3)
	add_child(bar)
	_go = UITheme.icon_button("credit", "", _recruit)
	_go.name = "Go"
	_go.custom_minimum_size = Vector2(250, 42)
	_go.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	bar.add_child(_go)
	_why = UITheme.label("", 15, UITheme.MUTED)
	_why.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	bar.add_child(_why)
	Sfx.wire_buttons(_cards)
	Sfx.wire_buttons(bar)
	visibility_changed.connect(func(): _stage.wake(is_visible_in_tree()))


## As far apart as their cards are.
func _spread() -> void:
	# (the stage shows 2 x 1.42 m from top to bottom, see TeamStage.show_men)
	_stage.apart = maxf(TeamStage.APART, (CARD + GAP) * 2.93 / maxf(1.0, _stage.size.y))


## a = the ship the terminal shows.
func open(a: Dictionary) -> void:
	_ship = a
	_one = {}
	show()
	refresh()


func refresh() -> void:
	if Officers.open_posts() <= 0:
		done.emit({})
		return
	# (Hers may be full by now, or she's gone: a space battle goes on while you read.)
	var mine := Game.armies.filter(func(o): return o.faction == Game.REPUBLIC)
	_ship = Officers.ship_for(_ship if mine.any(func(o): return is_same(o, _ship)) else {}, mine)
	var men := Officers.pool()
	if not men.any(func(t): return is_same(t, _one)):
		_one = {}
	_spread()
	_stage.wake(true)
	_stage.show_men(men, false)
	_stage.chosen = _one
	for c in _cards.get_children():
		_cards.remove_child(c)
		c.queue_free()
	for t in men:
		_cards.add_child(_card(t))
	var why := Officers.problem(_ship)
	_sub.text = "He waits in the reserves of %s, and you can put him in any detachment." % _ship.get("name", "your ship") if not _ship.is_empty() else ""
	_go.disabled = why != "" or _one.is_empty()
	_go.text = "%s, %d credits" % ["Recruit %s" % _one.name if not _one.is_empty() else "Recruit", Officers.COST]
	UITheme.call_to(_go, not _go.disabled)
	_why.text = why if why != "" else ("Click the one you want." if _one.is_empty() else "")
	_why.add_theme_color_override("font_color", UITheme.ACCENT if why != "" else UITheme.MUTED)


func _choose(t: Dictionary) -> void:
	_one = t
	refresh()


func _recruit() -> void:
	var t := _one
	var why := Officers.recruit(t, _ship)
	if why != "":
		refresh()
		return
	Sfx.play("ui_confirm")
	done.emit(t)


func _card(t: Dictionary) -> Button:
	var s: Dictionary = Officers.info(Officers.style(t))
	var on := is_same(t, _one)
	var b := Button.new()
	b.name = "Card_" + Officers.style(t)
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(CARD, 190)
	UITheme.call_to(b, on)
	b.pressed.connect(func(): _choose(t))
	var col := VBoxContainer.new()
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_theme_constant_override("separation", 3)
	UITheme.fill(col)
	col.offset_left = 14
	col.offset_right = -12
	col.offset_top = 9
	b.add_child(col)
	col.add_child(UITheme.title(String(s.name), 22, UITheme.AMBER_TEXT if on else UITheme.TEXT))
	col.add_child(UITheme.label(String(s.about), 16, UITheme.MUTED))
	for e in [["person", "Always", Officers.ship_words(t)], [String(s.icon), String(Abilities.info(String(s.order)).name) + ", once a battle", String(s.shout)]]:
		var row := HBoxContainer.new()
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_theme_constant_override("separation", 9)
		col.add_child(row)
		var pic := UITheme.line_icon(e[0], 22, UITheme.TEXT)
		pic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(pic)
		var two := VBoxContainer.new()
		two.mouse_filter = Control.MOUSE_FILTER_IGNORE
		two.add_theme_constant_override("separation", -5)
		row.add_child(two)
		two.add_child(UITheme.label(e[1], 14, UITheme.MUTED))
		two.add_child(UITheme.label(e[2], 16))
	return b
