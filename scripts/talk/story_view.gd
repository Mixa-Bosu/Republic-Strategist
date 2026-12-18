extends Control
## The Story menu: how the war is going, how far the story has come, and a
## row of the story clones, alive on screen (breathing, glancing about).
## Click one and his story panel slides open to his left, pushing the others
## aside: every chapter so far, the one you're on, and what it takes to
## reach the next. On the right: what relationships mean.

signal talk_requested(id: String)

const GS := preload("res://scripts/game_state.gd")   # for its static helpers
const ORDER := ["minks", "rook", "hunker", "tessek", "pike", "sully", "torque", "vale", "chime"]
const CARD_W := 190.0
const PANEL_W := 400.0
const SLIDE := 0.3

var _war: TextureProgressBar
var _war_lbl: Label
var _story: TextureProgressBar
var _story_lbl: Label
var _scroll: ScrollContainer
var _strip: HBoxContainer
var _open_id := ""
var _open_panel: Control
var _cards := {}


func _ready() -> void:
	UITheme.fill(self)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var bg := ColorRect.new()
	bg.color = Color(UITheme.BG, 0.985)
	UITheme.fill(bg)
	add_child(bg)
	var root := VBoxContainer.new()
	UITheme.fill(root)
	root.offset_left = 40
	root.offset_right = -40
	root.offset_top = 24
	root.offset_bottom = -20
	root.add_theme_constant_override("separation", 14)
	add_child(root)

	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 20)
	root.add_child(head)
	head.add_child(UITheme.label("STORY", 34, UITheme.ORANGE))
	head.add_child(UITheme.label(Cast.COMPANY.to_upper() + "  ·  5TH FLEET REGIMENT", 15, UITheme.MUTED))
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(gap)
	head.add_child(UITheme.button("✕ Close", close))

	# The two big numbers: the war, and the story.
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 16)
	root.add_child(top)
	var w := _meter("WAR EFFORT", "Half how much of the galaxy the Republic holds, half the Separatist core worlds you've taken (Geonosis, Raxus, Muunilinst). 100% = the sector is won.", "blue")
	_war = w[0]
	_war_lbl = w[1]
	top.add_child(w[2])
	var s := _meter("STORY", "All the story chapters you've played with your clones, together.", "gold")
	_story = s[0]
	_story_lbl = s[1]
	top.add_child(s[2])

	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 16)
	root.add_child(body)
	_scroll = ScrollContainer.new()
	_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	body.add_child(_scroll)
	_strip = HBoxContainer.new()
	_strip.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_strip.add_theme_constant_override("separation", 12)
	_scroll.add_child(_strip)
	body.add_child(_guide())
	root.add_child(UITheme.label("CLICK SOMEONE FOR THEIR STORY   ·   RIGHT-CLICK ANYTHING: HELP   ·   ESC  BACK", 13, UITheme.MUTED))


func _meter(title: String, help: String, colour: String) -> Array:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UITheme.frame())
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p.set_meta("help", help)
	var col := VBoxContainer.new()
	p.add_child(col)
	var row := HBoxContainer.new()
	col.add_child(row)
	var t := UITheme.label(title, 16, UITheme.MUTED)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(t)
	var n := UITheme.label("", 30, UITheme.TEXT)
	n.add_theme_font_override("font", UITheme.kfont())
	row.add_child(n)
	var b := UITheme.bar(colour, 22)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_child(b)
	return [b, n, p]


func open() -> void:
	show()
	move_to_front()
	_rebuild()


func close() -> void:
	hide()
	_open_id = ""
	_open_panel = null
	for c in _strip.get_children():
		c.queue_free()


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel"):
		if _open_id != "":
			_toggle(_open_id)
		else:
			close()
		get_viewport().set_input_as_handled()


func _rebuild() -> void:
	_war.value = Game.war_pct() * 100.0
	_war_lbl.text = "%d%%" % int(Game.war_pct() * 100.0)
	_story.value = Game.story_pct() * 100.0
	_story_lbl.text = "%d%%" % int(Game.story_pct() * 100.0)
	for c in _strip.get_children():
		c.queue_free()
	_cards.clear()
	_open_id = ""
	_open_panel = null
	for id in ORDER:
		var card := _card(id)
		_cards[id] = card
		_strip.add_child(card)


# ================================================================ cards

func _card(id: String) -> Control:
	var info := Cast.info(id)
	var dead := Game.cast_dead(id)
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(CARD_W, 0)
	b.set_meta("help", "%s: %s" % [info.name, info.bio])
	b.pressed.connect(_toggle.bind(id))
	var col := VBoxContainer.new()
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_theme_constant_override("separation", 4)
	UITheme.fill(col)
	col.offset_left = 8
	col.offset_top = 8
	col.offset_right = -8
	col.offset_bottom = -8
	b.add_child(col)
	var frame := PanelContainer.new()
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	frame.add_theme_stylebox_override("panel", UITheme.kpanel(Color(0.14, 0.26, 0.44), 4))
	col.add_child(frame)
	# Alive on screen: breathing, glancing round, fidgeting (Casper: the
	# still frames looked off).
	var pic := CastPortrait.make_sized(id, Vector2i(int(CARD_W) - 24, 250), not dead, "body")
	pic.size_flags_vertical = Control.SIZE_EXPAND_FILL
	if dead:
		pic.modulate = Color(0.35, 0.35, 0.4)
	frame.add_child(pic)
	if dead:
		var kia := UITheme.label("KILLED IN ACTION", 13, UITheme.ACCENT)
		kia.mouse_filter = Control.MOUSE_FILTER_IGNORE
		kia.size_flags_vertical = Control.SIZE_SHRINK_END
		kia.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		frame.add_child(kia)
	elif Game.has_new_talk(id):
		var nw := UITheme.label("!  NEW", 12, UITheme.ORANGE)
		nw.mouse_filter = Control.MOUSE_FILTER_IGNORE
		frame.add_child(nw)
	elif Game.cast_wounded(id):
		var hurt := UITheme.label("WOUNDED", 12, UITheme.ACCENT)
		hurt.mouse_filter = Control.MOUSE_FILTER_IGNORE
		frame.add_child(hurt)
	var nm := UITheme.label(String(info.short).to_upper(), 16, Color(info.col) if not dead else UITheme.MUTED)
	nm.add_theme_font_override("font", UITheme.kfont())
	nm.mouse_filter = Control.MOUSE_FILTER_IGNORE
	nm.clip_text = true
	col.add_child(nm)
	var rl := UITheme.label(String(info.role), 12, UITheme.MUTED)
	rl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rl.clip_text = true
	col.add_child(rl)
	var r := Game.rel(id)
	col.add_child(_small(Cast.rel_name(r), r, "gold"))
	col.add_child(_small("Story %d%%" % int(Game.plot_pct(id) * 100.0), Game.plot_pct(id) * 100.0, "blue"))
	return b


func _small(title: String, v: float, colour: String) -> Control:
	var col := VBoxContainer.new()
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_theme_constant_override("separation", 1)
	var l := UITheme.label(title, 11, UITheme.TEXT)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(l)
	var b := UITheme.bar(colour, 12)
	b.value = v
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(b)
	return col


# ================================================================ story panel

## Open (or close) someone's story panel. It slides open to their left and
## pushes everyone else aside.
func _toggle(id: String) -> void:
	var was := _open_id
	if _open_panel and is_instance_valid(_open_panel):
		var old := _open_panel
		_open_panel = null
		_open_id = ""
		var tw := create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
		tw.tween_property(old, "custom_minimum_size:x", 0.0, SLIDE * 0.7)
		tw.tween_callback(old.queue_free)
	if was == id:
		return
	var card: Control = _cards[id]
	# The panel has a fixed width; a clipping holder grows around it, so the
	# panel slides out from behind the card instead of popping in (Casper,
	# round 18: a container can't shrink below its contents).
	var p := Control.new()
	p.clip_contents = true
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.custom_minimum_size.x = 0.0
	var inner := _story_panel(id)
	inner.anchor_left = 1.0
	inner.anchor_right = 1.0
	inner.anchor_bottom = 1.0
	inner.offset_left = -PANEL_W
	p.add_child(inner)
	_strip.add_child(p)
	_strip.move_child(p, card.get_index())
	_open_panel = p
	_open_id = id
	var tw2 := create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw2.tween_property(p, "custom_minimum_size:x", PANEL_W, SLIDE)
	tw2.tween_callback(func():
		if is_instance_valid(p):
			_scroll.ensure_control_visible(p)
			_scroll.ensure_control_visible(card))
	Sfx.play("text_blip")


func _story_panel(id: String) -> Control:
	var info := Cast.info(id)
	var p := PanelContainer.new()
	p.clip_contents = true
	p.add_theme_stylebox_override("panel", UITheme.frame(Color(0.012, 0.03, 0.06, 0.97), Color(info.col), 14))
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	p.add_child(scroll)
	var col := VBoxContainer.new()
	col.custom_minimum_size.x = PANEL_W - 34   # fixed width: text doesn't reflow while it slides
	col.add_theme_constant_override("separation", 8)
	scroll.add_child(col)
	var nm := UITheme.label(String(info.name).to_upper(), 22, Color(info.col))
	nm.add_theme_font_override("font", UITheme.kfont())
	col.add_child(nm)
	col.add_child(UITheme.label(String(info.bio), 13, UITheme.MUTED, true))
	var plot: Array = Talks.PLOT.get(id, [])
	var done := 0
	for c in plot:
		if Game.story.get("done", {}).has(c.id):
			done += 1
	var pr := HBoxContainer.new()
	col.add_child(pr)
	var pl := UITheme.label("STORYLINE", 13, UITheme.TEXT)
	pl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pr.add_child(pl)
	pr.add_child(UITheme.label("%d / %d chapters  ·  %d%%" % [done, plot.size(), int(Game.plot_pct(id) * 100.0)], 13, UITheme.GOLD))
	var bar := UITheme.bar("blue", 14)
	bar.value = Game.plot_pct(id) * 100.0
	col.add_child(bar)
	# Every chapter: done, current (with how to get it going), locked.
	var dead := Game.cast_dead(id)
	for i in plot.size():
		var c: Dictionary = plot[i]
		var is_done: bool = Game.story.get("done", {}).has(c.id)
		var current := not is_done and i == done
		var row := PanelContainer.new()
		var border: Color = Color(UITheme.ORANGE) if current and not dead else Color(UITheme.LINE, 0.35)
		row.add_theme_stylebox_override("panel", UITheme.box(Color(0.03, 0.07, 0.13, 0.9 if current else 0.5), border, 4, 8))
		col.add_child(row)
		var rc := VBoxContainer.new()
		rc.add_theme_constant_override("separation", 3)
		row.add_child(rc)
		var title := ""
		var tcol := UITheme.TEXT
		if is_done:
			title = "✓  CHAPTER %d  ·  %s" % [i + 1, c.title]
			tcol = Color("6fd18b")
		elif current:
			title = "▸  CHAPTER %d  ·  %s" % [i + 1, c.title]
			tcol = UITheme.ORANGE
		else:
			title = "CHAPTER %d  ·  ???" % (i + 1)
			tcol = UITheme.MUTED
		rc.add_child(UITheme.label(title, 14, tcol))
		if current:
			rc.add_child(UITheme.label(_tip(id, c), 13, UITheme.TEXT, true))
	if plot.is_empty():
		col.add_child(UITheme.label("No storyline yet.", 13, UITheme.MUTED))
	elif done >= plot.size():
		col.add_child(UITheme.label("Story complete. He'll still talk to you.", 13, Color("6fd18b"), true))
	# Talking happens from here now, not by clicking the card.
	if dead:
		var gone := Game.fallen.filter(func(t): return String(t.get("cast", "")) == id)
		var where: String = gone[0].fell.p if not gone.is_empty() else "in battle"
		col.add_child(UITheme.label("Killed in action at %s. His story ends here." % where, 14, UITheme.ACCENT, true))
	else:
		var tb := UITheme.button("Talk to %s" % info.short, func(): talk_requested.emit(id))
		tb.set_meta("help", "Start a conversation. If a chapter is ready, that's what you'll talk about.")
		col.add_child(tb)
	return p


## What it takes to get the current chapter going.
func _tip(id: String, c: Dictionary) -> String:
	var info := Cast.info(id)
	if Game.cast_dead(id):
		return "He fell before this chapter."
	if not Game.next_plot(id).is_empty():
		return "Ready now: interact with %s." % info.name
	var need: int = int(c.rel)
	if Game.rel(id) < need:
		return "Needs a better relationship: %s (%d, you're at %d). Talk with him, ask him things, pick answers he'll like." % [Cast.rel_name(need), need, Game.rel(id)]
	var wait := float(int(c.turn) - Game.turn) * Game.TICK_SECONDS
	if Game.phase != "campaign":
		return "Opens once you've taken command at Anaxes."
	return "Opens later in the war: about %s from now. Then interact with %s." % [GS.duration_text(maxf(wait, 60.0)), info.name]


# ================================================================ the guide

## Right-hand side: what relationships do and how they grow.
func _guide() -> Control:
	var p := PanelContainer.new()
	p.custom_minimum_size.x = 290
	p.add_theme_stylebox_override("panel", UITheme.frame(Color(0.012, 0.03, 0.06, 0.9), UITheme.LINE, 14))
	p.set_meta("help", "How relationships work with your story clones.")
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	p.add_child(scroll)
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 8)
	scroll.add_child(col)
	var t := UITheme.label("RELATIONSHIPS", 18, UITheme.ORANGE)
	t.add_theme_font_override("font", UITheme.kfont())
	col.add_child(t)
	col.add_child(UITheme.label("How much a clone trusts you, 0 to 100. Each storyline chapter needs a certain level before he'll open up.", 13, UITheme.TEXT, true))
	var about := {
		"Stranger": "Knows your rank, not you. Short answers.",
		"Acquaintance": "Talks about more than the war. Early chapters open.",
		"Trusted": "Tells you things he tells no one else. Later chapters open.",
		"Brother-in-arms": "Would follow you anywhere. The last chapters.",
	}
	for i in Cast.REL_NAMES.size():
		var e: Array = Cast.REL_NAMES[i]
		var hi: int = int(Cast.REL_NAMES[i + 1][0]) - 1 if i + 1 < Cast.REL_NAMES.size() else 100
		var box := VBoxContainer.new()
		box.add_theme_constant_override("separation", 1)
		col.add_child(box)
		var row := HBoxContainer.new()
		box.add_child(row)
		var n := UITheme.label(String(e[1]).to_upper(), 13, UITheme.GOLD)
		n.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(n)
		row.add_child(UITheme.label("%d-%d" % [e[0], hi], 12, UITheme.MUTED))
		var b := UITheme.bar("gold", 8)
		b.value = 100.0 * float(hi) / 100.0
		box.add_child(b)
		box.add_child(UITheme.label(String(about.get(e[1], "")), 12, UITheme.MUTED, true))
	var h := UITheme.label("HOW IT GROWS", 14, UITheme.BLUE)
	h.add_theme_font_override("font", UITheme.kfont())
	col.add_child(h)
	for line in ["Pick your replies: kind, honest answers raise it, cold ones can lower it.",
			"Ask each question once for +1.",
			"Finish chapters: most end with a boost.",
			"Minks checks in on you every 6 hours. Let him."]:
		col.add_child(UITheme.label("▸ " + line, 12, UITheme.TEXT, true))
	return p
