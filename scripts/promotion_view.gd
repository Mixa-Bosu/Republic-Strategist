class_name PromotionView
extends Control
## The moment after a fight when a clone moves up a rank: who he is, the old
## badge and the new one, what it gives him, and the two perks he can choose
## from (Perks). One man at a time, after the battle report. "Later" leaves the
## choice on his Class tab in the Armoury. A man who has just joined the
## regiment has no perk to pick: he gets his name and his armour here
## (ArmourPick), and there's no "Later" on that page.

signal closed

const GUARD := 500       # ms before a key counts (you may still be shutting the report)
const CARD := 330.0

var _men := []           # [[trooper, the rank he had]] still to come
var _of := 0
var _done := Callable()
var _at := 0
var _pane: PanelContainer
var _cards: Array[PerkCard] = []
var _armour: ArmourPick        # (a man joining the regiment)
var _busy := false
var _named := []               # the men who got their names, till the crew hears of it


func _init() -> void:
	UITheme.fill(self)
	mouse_filter = Control.MOUSE_FILTER_STOP
	hide()
	var dim := ColorRect.new()
	dim.color = Color(0.0, 0.03, 0.08, 0.6)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UITheme.fill(dim)
	add_child(dim)
	var mid := CenterContainer.new()
	mid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UITheme.fill(mid)
	add_child(mid)
	_pane = PanelContainer.new()
	_pane.add_theme_stylebox_override("panel", UITheme.frame(Color(UITheme.PANEL, 0.94), UITheme.LINE, 24))
	mid.add_child(_pane)


## Everyone in a battle report who came out of it with a new rank and armour or
## a perk to pick. The men who joined the regiment first, together.
static func from_report(card: Dictionary) -> Array:
	var out := []
	var joined := []
	for r in card.get("rows", []):
		if not r.has("t") or not r.has("was") or r.status == "Killed":
			continue
		var was := String(r.was)
		if was == Ranks.UNASSIGNED:
			if r.t.get("new_armour", false):
				joined.append([r.t, was])
			was = "private"
		if Perks.waiting(r.t) > 0:
			out.append([r.t, was])
	return joined + out


## men is from_report's list; done is called when the last one has chosen (or
## straight away if there is nobody).
func open(men: Array, done := Callable()) -> void:
	_men = men.duplicate()
	_of = men.size()
	_done = done
	_next()


## Shut it, whoever is still waiting (the game goes to the title or loads).
func drop() -> void:
	_men.clear()
	_named.clear()
	_done = Callable()
	_armour = null
	hide()


func _next() -> void:
	_busy = false
	if not _named.is_empty() and (_men.is_empty() or _men[0][1] != Ranks.UNASSIGNED):
		RankRules.welcome(_named)
		_named = []
	if _men.is_empty():
		hide()
		var f := _done
		_done = Callable()
		closed.emit()
		if f.is_valid():
			f.call()
		return
	_show(_men[0][0], _men[0][1])


func _show(t: Dictionary, was: String) -> void:
	for c in _pane.get_children():
		_pane.remove_child(c)
		c.queue_free()
	_cards = []
	_armour = null
	_at = Time.get_ticks_msec()
	Sfx.play("promotion")
	var tier := 0
	while tier < Perks.RANKS.size() - 1 and Perks.taken(t, tier) != "":
		tier += 1
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 14)
	_pane.add_child(col)
	# ---- who, and from what to what
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 18)
	col.add_child(top)
	var pic := HoloHeads.bust(t, 104)
	pic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top.add_child(pic)
	var words := VBoxContainer.new()
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	words.add_theme_constant_override("separation", 0)
	top.add_child(words)
	var now := Ranks.info(String(t.rank))
	var old := Ranks.info(was)
	words.add_child(UITheme.label("Promoted", 16, UITheme.MUTED))
	if was == Ranks.UNASSIGNED:
		_joined(t, col, top, words)
		return
	words.add_child(UITheme.title("%s %s" % [now.n, t.name], 32))
	# (what he did for it: Casper, Dec 28, was "still confused as to why")
	var rec := Game.record_of(t)
	words.add_child(UITheme.label("Battles won: %d. Kills: %d" % [rec.won, rec.kills], 16, UITheme.TEXT))
	var got := []
	if int(now.hp) > int(old.hp):
		got.append("+%d health" % (int(now.hp) - int(old.hp)))
	if int(now.bonus) > int(old.bonus):
		got.append("+%d aim" % (int(now.bonus) - int(old.bonus)))
	var before := t.duplicate(true)
	before.rank = was
	got.append_array(Bodygroups.gained(Bodygroups.of(before), Bodygroups.of(t)))
	if not got.is_empty():
		words.add_child(UITheme.label("Unlocked: %s" % Bodygroups.list_words(got), 16, UITheme.TEXT))
	var badges := HBoxContainer.new()
	badges.add_theme_constant_override("separation", 10)
	badges.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top.add_child(badges)
	if Ranks.icon(was) != null:
		var o := Ranks.badge(was, 40)
		o.modulate.a = 0.45
		o.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		badges.add_child(o)
		badges.add_child(UITheme.line_icon("right", 18, UITheme.MUTED))
	if Ranks.icon(String(t.rank)) != null:
		var n := Ranks.badge(String(t.rank), 64)
		n.pivot_offset = Vector2(32, 32)
		badges.add_child(n)
		n.scale = Vector2(1.7, 1.7)
		n.modulate = Color(2.2, 2.2, 2.2, 0.0)
		var tw := n.create_tween().set_parallel()
		tw.tween_property(n, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).set_delay(0.2)
		tw.tween_property(n, "modulate", Color.WHITE, 0.4).set_delay(0.2)
	# ---- the choice
	var pair := Perks.step(t, tier)
	var whose := Perks.owner(String(pair[0].id))
	var what := "%s mastery" % whose if Perks.is_mastery(tier) else "%s perks" % whose
	col.add_child(UITheme.label("%s: choose one" % what if pair.size() > 1 else what, 16, UITheme.GOLD))
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 14)
	col.add_child(row)
	for k in pair.size():
		if k > 0:
			var o := UITheme.label("or", 18, UITheme.MUTED)
			o.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			row.add_child(o)
		var c := PerkCard.make(String(pair[k].id), t, true)
		c.custom_minimum_size.x = CARD if pair.size() > 1 else CARD * 1.5
		c.taken.connect(_take.bind(t))
		row.add_child(c)
		_cards.append(c)
	_foot(col, "Or later: lockers, his Class tab")


## The bottom row: how many are still to come, and "Later" (help "": none).
func _foot(col: VBoxContainer, help: String) -> void:
	var foot := HBoxContainer.new()
	col.add_child(foot)
	var left := UITheme.label("%d of %d" % [_of - _men.size() + 1, _of] if _of > 1 else "", 15, UITheme.MUTED)
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	foot.add_child(left)
	if help != "":
		var later := UITheme.button("Later", _later)
		later.focus_mode = Control.FOCUS_NONE
		later.set_meta("help", help)
		foot.add_child(later)
	show()
	move_to_front()
	_pane.modulate.a = 0.0
	create_tween().tween_property(_pane, "modulate:a", 1.0, 0.25)


## From private to private of the 77th: no perk, but a name and his own armour.
func _joined(t: Dictionary, col: VBoxContainer, top: HBoxContainer, words: VBoxContainer) -> void:
	var rank := String(Ranks.info(String(t.rank)).n)      # (private, unless he has moved up since)
	var who := UITheme.title("%s %s" % [rank, t.name], 32)
	words.add_child(who)
	words.add_child(UITheme.label("Regiment: %s" % Regiments.title(Regiments.HOME), 17, UITheme.TEXT))
	var rec := Game.record_of(t)
	words.add_child(UITheme.label("Battles: %d. Kills: %d. First: %s" % [rec.fought, rec.kills, rec.first], 15, UITheme.MUTED))
	top.get_child(0).queue_free()       # (he stands there himself)
	_armour = ArmourPick.make(t, _men.slice(1).filter(func(m): return m[1] == Ranks.UNASSIGNED).size())
	_armour.chosen.connect(_dress)
	_armour.called.connect(func(text: String): who.text = "%s %s" % [rank, text if text != "" else String(t.name)])
	col.add_child(_armour)
	_foot(col, "")
	_armour.write()


func _dress(reg: String, all: bool, called: String) -> void:
	if _busy:
		return
	_busy = true
	Sfx.play("perk_pick")
	while not _men.is_empty() and _men[0][1] == Ranks.UNASSIGNED:
		var t: Dictionary = _men.pop_front()[0]
		if called == "" and not CloneNames.has_name(t):      # (the others, if they come along)
			called = CloneNames.roll()
		CloneNames.give(t, called)
		called = ""
		Regiments.dress(t, reg if reg in Regiments.choices(t) else Regiments.HOME)
		_named.append(t)
		if not all:
			break
	Game.changed.emit()
	var tw := create_tween()
	tw.tween_interval(0.35)
	tw.tween_callback(_next)


func _take(id: String, t: Dictionary) -> void:
	if _busy or not Perks.take(t, id):
		return
	_busy = true
	Sfx.play("perk_pick")
	Game.queue_save()
	Game.changed.emit()
	for c in _cards:
		if String(c.perk.id) == id:
			c.settle()
		else:
			c.create_tween().tween_property(c, "modulate:a", 0.12, 0.25)
	var tw := create_tween()
	tw.tween_interval(0.9)
	tw.tween_callback(func():
		# A man who jumped two steps at once (an old save) picks again.
		if Perks.waiting(t) > 0:
			_men[0][1] = String(t.rank)
		else:
			_men.pop_front()
		_next())


func _later() -> void:
	if _busy:
		return
	Sfx.play("ui_click")
	_men.pop_front()
	_next()


func _input(event: InputEvent) -> void:
	if not is_visible_in_tree() or not event is InputEventKey or not event.pressed:
		return
	if event.keycode >= KEY_F1 and event.keycode <= KEY_F12:
		return
	var early: bool = Time.get_ticks_msec() - _at < GUARD
	if _armour != null and not early and not _busy and event.keycode not in [KEY_UP, KEY_DOWN, KEY_ENTER, KEY_KP_ENTER, KEY_ESCAPE, KEY_TAB]:
		_armour.write()
		return         # (it goes into his name)
	get_viewport().set_input_as_handled()
	if event.echo or early:
		return
	if _armour == null:
		if event.keycode == KEY_ESCAPE:
			_later()
	elif not _busy:
		match event.keycode:
			KEY_UP:
				_armour.step(-1)
			KEY_DOWN:
				_armour.step(1)
			KEY_TAB:
				_armour.roll()
			KEY_ENTER, KEY_KP_ENTER:
				_armour.take()
