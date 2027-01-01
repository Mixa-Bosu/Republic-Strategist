class_name ExpeditionBoard
extends Control
## The jobs the other regiments have for a few of your men (Expeditions), on the
## regiment terminal: every open channel's board in one list, and beside it the
## job you picked, who goes, and how likely it is to go well. A team that is away
## and the last results are in the same list.

signal changed                ## a team was sent, or a result was read
signal hangar                 ## "To the gunship" (Ambush)

const WIDE := 384.0
const GAP := 14.0

var _list_pane: GlassPane
var _scroll: ScrollContainer
var _list: VBoxContainer
var _pane: GlassPane
var _col: VBoxContainer
var _on := []                 ## what is picked: ["job", reg, id] / ["team", reg] / ["back", reg, turn]
var _pick := {}               ## uid -> entry of Expeditions.free_men()
var _line: RichTextLabel
var _said: Speech
var _words := ""              ## what he is saying, so a refresh doesn't start him again


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_list_pane = GlassPane.new(0.0, false)
	_list_pane.anchor_bottom = 1
	_list_pane.offset_right = WIDE
	add_child(_list_pane)
	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_list_pane.add_child(_scroll)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 6)
	UITheme.scroll_into(_scroll, _list)
	_pane = GlassPane.new(-0.03, false)
	_pane.anchor_right = 1
	_pane.anchor_bottom = 1
	_pane.offset_left = WIDE + GAP
	add_child(_pane)
	_col = VBoxContainer.new()
	_col.add_theme_constant_override("separation", 8)
	_pane.add_child(_col)
	Sfx.wire_buttons(_list)
	Sfx.wire_buttons(_col)


## On the screen. which = whose jobs first ("" = anybody's); a result you
## haven't seen comes before everything else.
func open(which := "") -> void:
	show()
	Game.contacts.seen_jobs = true
	_on = []
	var new := Expeditions.news(which)
	if new.is_empty() and which == "":
		new = Expeditions.news()
	if not Ambush.live().is_empty() and which in ["", String(Ambush.live().reg)]:
		_select(["team", String(Ambush.live().reg)])
		return
	if not new.is_empty():
		_select(["back", String(new.reg), int(new.turn)])
		return
	for r in _rows():
		if which == "" or String(r[1]) == which:
			_select(r)
			return
	refresh()


func close() -> void:
	if _said != null:
		_said.stop()
	_said = null
	_words = ""
	_on = []
	hide()


func _process(delta: float) -> void:
	if visible and _said != null:
		_said.tick(delta)


## The next row up or down.
func step(by: int) -> void:
	var all := _rows()
	if not all.is_empty():
		_select(all[posmod(all.find(_on) + by, all.size())])


## Everything that can be picked, from the top.
func _rows() -> Array:
	var out := []
	for reg in Contacts.ORDER:
		if not Expeditions.has_board(reg) and Expeditions.team(reg).is_empty():
			continue
		if not Expeditions.team(reg).is_empty():
			out.append(["team", reg])
			continue
		for p in Expeditions.board(reg):
			out.append(["job", reg, String(p.job)])
	for r in Expeditions.results():
		out.append(["back", String(r.reg), int(r.turn)])
	return out


func _select(what: Array) -> void:
	_on = what
	_pick.clear()
	if what[0] == "job":
		for e in Expeditions.best(ExpeditionJobs.find(what[1], what[2])):
			_pick[int(e.t.uid)] = e
	_words = ""
	refresh()


func refresh() -> void:
	if not _on in _rows():
		_on = []
		_pick.clear()
		if not _rows().is_empty():
			_select(_rows()[0])
			return
	var at := _scroll.scroll_vertical
	_fill_list()
	_scroll.set_deferred("scroll_vertical", at)
	_clear(_col)
	if _on.is_empty():
		_col.add_child(UITheme.label("Expeditions: none", 16, UITheme.MUTED))
		return
	match _on[0]:
		"job":
			_fill_job(_on[1], ExpeditionJobs.find(_on[1], _on[2]))
		"team":
			_fill_team(Expeditions.team(_on[1]))
		"back":
			_fill_back(_result())


static func _clear(c: Node) -> void:
	for x in c.get_children():
		c.remove_child(x)
		x.queue_free()


# ================================================================ the list

func _fill_list() -> void:
	_clear(_list)
	for reg in Contacts.ORDER:
		var g := Expeditions.team(reg)
		if not Expeditions.has_board(reg) and g.is_empty():
			continue
		_head(Contacts.unit(reg))
		if not g.is_empty():
			var j := Expeditions.job_of(g)
			var b := _row(["team", reg], String(j.icon), String(j.title), "Men: %s" % ", ".join(g.men.map(func(m): return String(m.t.name))))
			if g.has("trap"):
				_right(b, "Ambushed", "%s left" % Contacts.turns(Expeditions.turns_left(g)), UITheme.ACCENT)
			else:
				_right(b, "Back in", Contacts.turns(Expeditions.turns_left(g)))
			continue
		if Expeditions.board(reg).is_empty():
			_list.add_child(UITheme.label("Jobs: none", 15, UITheme.MUTED))
		for p in Expeditions.board(reg):
			var j := ExpeditionJobs.find(reg, String(p.job))
			var b := _row(["job", reg, String(p.job)], String(j.icon), String(j.title), "%s, %s" % [Contacts.men(int(j.men)), Contacts.turns(int(j.turns))])
			if j.has("need"):
				_right(b, "Needs", String(Classes.info(String(j.need)).name))
	if not Expeditions.results().is_empty():
		_head("Results")
	for r in Expeditions.results():
		var j := ExpeditionJobs.find(String(r.reg), String(r.job))
		var b := _row(["back", String(r.reg), int(r.turn)], "check" if _good(r) else ("lock" if String(r.get("trap", "")) == "taken" else "x"), String(j.title), Contacts.unit(String(r.reg)))
		var bad: bool = r.men.any(func(m): return m.dead or m.get("taken", false))
		_right(b, "", Expeditions.verdict(r), UITheme.ACCENT if bad else (UITheme.GREEN if _good(r) else UITheme.MUTED))
		UITheme.badge(b, not r.seen)


static func _good(r: Dictionary) -> bool:
	return r.won or String(r.get("trap", "")) == "saved"


func _head(text: String) -> void:
	if _list.get_child_count() > 0:
		var gap := Control.new()
		gap.custom_minimum_size.y = 2
		_list.add_child(gap)
	_list.add_child(UITheme.title(text, 17, UITheme.MUTED))


func _row(what: Array, icon: String, title: String, under: String) -> Button:
	var on := what == _on
	var b := Button.new()
	b.name = "_".join(what.map(func(x): return str(x)))
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size.y = 50
	UITheme.call_to(b, on)
	var row := HBoxContainer.new()
	row.name = "Row"
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 11)
	UITheme.fill(row)
	row.offset_left = 12
	row.offset_right = -12
	b.add_child(row)
	row.add_child(UITheme.line_icon(icon, 24, UITheme.GOLD if on else UITheme.LINE))
	var col := VBoxContainer.new()
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", -5)
	row.add_child(col)
	col.add_child(UITheme.title(title, 18, UITheme.AMBER_TEXT if on else UITheme.TEXT))
	col.add_child(_cut(UITheme.label(under, 14, UITheme.MUTED)))
	b.pressed.connect(_select.bind(what))
	_list.add_child(b)
	return b


func _right(b: Button, small: String, text: String, col := UITheme.TEXT) -> void:
	var c := VBoxContainer.new()
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.alignment = BoxContainer.ALIGNMENT_CENTER
	c.add_theme_constant_override("separation", -5)
	for l in ([UITheme.label(small, 14, UITheme.MUTED)] if small != "" else []) + [UITheme.label(text, 15, col)]:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		c.add_child(l)
	b.get_node("Row").add_child(c)


static func _cut(l: Label) -> Label:
	l.clip_text = true
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	return l


# ================================================================ the job you picked

func _fill_job(reg: String, j: Dictionary) -> void:
	var post: Array = Expeditions.board(reg).filter(func(p): return String(p.job) == String(j.id))
	_speaker(reg, String(j.say))
	_title(String(j.icon), String(j.title), Expeditions.world_name(String(post[0].get("pid", ""))))
	var men := _pick.values().map(func(e): return e.t)
	var got := Expeditions.loot(reg, j, men)
	var facts := [["clock", "Away", Contacts.turns(int(j.turns))], ["crate" if got.has("supplies") else "credit", "Pay", Expeditions.loot_text(got)]]
	if String(j.find) != "":
		facts.append([String(Expeditions.FINDS[j.find].icon), String(Expeditions.FINDS[j.find].name), "%d%%" % roundi(Expeditions.find_odds(j, men) * 100)])
	_facts(facts)
	_trains(j)

	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 14)
	_col.add_child(head)
	var h := UITheme.title("Men: %d of %d" % [men.size(), int(j.men)], 18, UITheme.TEXT if men.size() == int(j.men) else UITheme.AMBER_TEXT)
	h.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(h)
	var risky := men.filter(func(t): return Expeditions.deadly(t, men)).size()
	if risky > 0:
		var r := UITheme.label("No medic. Can be killed: %d" % risky, 15, UITheme.ACCENT)
		r.name = "Risky"
		head.add_child(r)
	if j.has("need"):
		var has := Expeditions.has_need(j, men)
		var n := HBoxContainer.new()
		n.add_theme_constant_override("separation", 5)
		n.add_child(UITheme.line_icon("done" if has else "todo", 17, UITheme.GREEN if has else UITheme.ACCENT))
		n.add_child(UITheme.label("Needs: %s" % String(Classes.info(String(j.need)).name), 15, UITheme.GREEN if has else UITheme.ACCENT))
		head.add_child(n)
	var scroll := ScrollContainer.new()
	scroll.name = "Men"
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_col.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 4)
	UITheme.scroll_into(scroll, list)
	var odds := Expeditions.chance(j, men)
	var all := Expeditions.free_men(j)
	for e in all:
		list.add_child(_man(j, e, men, int(odds.total)))
	if all.is_empty():
		list.add_child(UITheme.label("Men free: 0", 16, UITheme.MUTED))
	_odds(odds)
	var send := UITheme.icon_button("check", "Send", _send)
	send.name = "Send"
	send.custom_minimum_size.y = 44
	send.disabled = men.size() != int(j.men) or not Expeditions.has_need(j, men)
	UITheme.call_to(send, not send.disabled)
	_col.add_child(send)


## His head and what he says about it.
func _speaker(reg: String, line: String, high := 84.0) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	_col.add_child(row)
	var pic := HoloHeads.bust({"cast": Contacts.who(reg)}, 66)
	pic.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	row.add_child(pic)
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 0)
	row.add_child(col)
	col.add_child(UITheme.title(Cast.short_of(Contacts.who(reg)), 15, UITheme.MUTED))
	_line = RichTextLabel.new()
	_line.bbcode_enabled = true
	_line.scroll_active = false
	_line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_line.custom_minimum_size.y = high
	_line.add_theme_font_size_override("normal_font_size", 16)
	_line.add_theme_constant_override("line_separation", -6)
	col.add_child(_line)
	if line == _words:
		if _said != null:
			_said.stop()
		_said = null
		_line.text = line
		return
	_words = line
	_said = Speech.type_out(_line, Contacts.who(reg), line, {"radio": true, "max": 6.0})


func _title(icon: String, text: String, under: String) -> void:
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 9)
	_col.add_child(top)
	top.add_child(UITheme.line_icon(icon, 26, UITheme.LINE))
	var t := UITheme.title(text, 22)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(t)
	top.add_child(UITheme.line_icon("planet", 17, UITheme.MUTED))
	top.add_child(UITheme.label(under, 15, UITheme.MUTED))


func _facts(list: Array) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	_col.add_child(row)
	for f in list:
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 5)
		h.add_child(UITheme.line_icon(f[0], 17, UITheme.LINE))
		h.add_child(UITheme.label(f[1] + ":", 15, UITheme.MUTED))
		h.add_child(UITheme.label(f[2], 15, f[3] if f.size() > 3 else UITheme.TEXT))
		row.add_child(h)


func _trains(j: Dictionary) -> void:
	_facts(j.train.keys().map(func(id): return [String(Skills.INFO[id].icon), Skills.title(id), "+%d" % int(j.train[id])]))


func _man(j: Dictionary, e: Dictionary, men: Array, odds: int) -> Button:
	var t: Dictionary = e.t
	var on: bool = _pick.has(int(t.uid))
	var hurt: bool = t.get("wounded", false)
	var b := Button.new()
	b.name = "Man%d" % int(t.uid)
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size.y = 44
	UITheme.call_to(b, on)
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 8)
	UITheme.fill(row)
	row.offset_left = 10
	row.offset_right = -10
	b.add_child(row)
	row.add_child(UITheme.line_icon("done" if on else "todo", 18, UITheme.GOLD if on else UITheme.MUTED))
	var col := VBoxContainer.new()
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", -5)
	row.add_child(col)
	var who := HBoxContainer.new()
	who.mouse_filter = Control.MOUSE_FILTER_IGNORE
	who.add_theme_constant_override("separation", 5)
	who.add_child(UITheme.title(String(t.name), 17, UITheme.AMBER_TEXT if on else UITheme.TEXT))
	if Ranks.icon(String(t.rank)) != null:
		who.add_child(Ranks.badge(String(t.rank), 18))
	if Downed.before(t):
		who.add_child(UITheme.line_icon("scar", 17, UITheme.ACCENT if hurt else UITheme.GOLD))
	for id in j.train:
		if Skills.level(t, id) > 0:
			who.add_child(UITheme.line_icon(String(Skills.INFO[id].icon), 15, UITheme.LINE))
			who.add_child(UITheme.label(str(Skills.level(t, id)), 14, UITheme.LINE))
	col.add_child(who)
	var cls := String(Classes.info(Classes.of(t)).name)
	col.add_child(_cut(UITheme.label("%s%s, %s" % ["Wounded, " if hurt else "", cls if hurt == false else cls.to_lower(), String(e.army.name)], 14,
		UITheme.ACCENT if hurt else (UITheme.GREEN if Expeditions.good(j, t) else UITheme.MUTED))))
	# (A medic only helps a man who goes with him, so it's reckoned with him in.)
	var team := men if on else men + [t]
	var dies := Expeditions.deadly(t, team)
	row.add_child(UITheme.label("%s %d%%" % ["Killed" if dies else "Wounded", roundi(Expeditions.risk(j, t, odds) * 100)], 15, UITheme.ACCENT if dies else UITheme.MUTED))
	b.pressed.connect(func():
		if on:
			_pick.erase(int(t.uid))
		else:
			if _pick.size() >= int(j.men):
				_pick.erase(_pick.keys()[0])
			_pick[int(t.uid)] = e
		var at: int = (_col.get_node("Men") as ScrollContainer).scroll_vertical
		refresh()
		(_col.get_node("Men") as ScrollContainer).set_deferred("scroll_vertical", at))
	return b


## How likely it is, and what that is made of.
func _odds(c: Dictionary) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	_col.add_child(row)
	var n := int(c.total)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", -6)
	row.add_child(col)
	col.add_child(UITheme.label("Success", 14, UITheme.MUTED))
	var big := UITheme.title("%d%%" % n, 30, UITheme.GREEN if n >= 75 else (UITheme.TEXT if n >= 50 else UITheme.ACCENT))
	big.name = "Odds"
	col.add_child(big)
	var rest := HFlowContainer.new()
	rest.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rest.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	rest.add_theme_constant_override("h_separation", 14)
	rest.add_theme_constant_override("v_separation", -2)
	row.add_child(rest)
	for r in c.rows:
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 5)
		h.add_child(UITheme.label(String(r[0]), 14, UITheme.MUTED))
		h.add_child(UITheme.label("%d%%" % int(r[1]) if r == c.rows[0] else "%+d%%" % int(r[1]), 14, UITheme.ACCENT if int(r[1]) < 0 else UITheme.TEXT))
		rest.add_child(h)


func _send() -> void:
	var reg := String(_on[1])
	Contacts.hear = []
	var wrong := Expeditions.send(reg, String(_on[2]), _pick.values())
	var said: Array = Contacts.hear
	Contacts.hear = null
	if wrong != "":
		refresh()
		return
	_on = ["team", reg]
	_pick.clear()
	Expeditions.team(reg).say = String(said[0][1]) if not said.is_empty() else ""
	refresh()
	changed.emit()


# ================================================================ out there, and back

func _fill_team(g: Dictionary) -> void:
	var reg := String(g.reg)
	var j := Expeditions.job_of(g)
	_speaker(reg, String(g.get("say", j.say)), 132.0 if g.has("trap") else 84.0)
	_title(String(j.icon), String(j.title), Expeditions.world_name(String(g.get("pid", ""))))
	if g.has("trap"):
		_fill_trap(g)
		return
	_facts([["clock", "Back in", Contacts.turns(Expeditions.turns_left(g))], ["check", "Success", "%d%%" % int(g.get("odds", j.odds))]])
	_trains(j)
	_col.add_child(UITheme.title("Men: %d" % g.men.size(), 18))
	for m in g.men:
		_name(m.t, "", UITheme.MUTED)


## They're pinned down somewhere on that world (Ambush).
func _fill_trap(g: Dictionary) -> void:
	_col.add_child(UITheme.title("Ambushed", 26, UITheme.ACCENT))
	_facts([["clock", "Time left", Contacts.turns(Expeditions.turns_left(g)), UITheme.ACCENT], ["map", "Position", "unknown"], ["lock", "No rescue", "captured"]])
	_col.add_child(UITheme.title("Men: %d" % g.men.size(), 18))
	for m in g.men:
		_name(m.t, "", UITheme.MUTED)
	var their := Ambush.ally(String(g.reg))
	_facts([["person", "Gunship", "2 of your men"], ["helmet", Contacts.unit(String(g.reg)), "1 %s" % String(Classes.info(String(their.cls)).name)]])
	var gap := Control.new()
	gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_col.add_child(gap)
	var go := UITheme.call_to(UITheme.icon_button("up", "To the gunship", func(): hangar.emit()))
	go.name = "Hangar"
	go.custom_minimum_size.y = 44
	_col.add_child(go)


## One man in a list nobody picks from.
func _name(t: Dictionary, note: String, col: Color) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 9)
	_col.add_child(row)
	row.add_child(HoloHeads.bust(t, 38))
	row.add_child(UITheme.title(Ranks.called(t), 17))
	var cls := UITheme.label(String(Classes.info(Classes.of(t)).name), 15, UITheme.MUTED)
	cls.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(cls)
	if note != "":
		row.add_child(UITheme.label(note, 15, col))


func _result() -> Dictionary:
	for r in Expeditions.results():
		if String(r.reg) == String(_on[1]) and int(r.turn) == int(_on[2]):
			return r
	return {}


func _fill_back(r: Dictionary) -> void:
	var reg := String(r.reg)
	var j := ExpeditionJobs.find(reg, String(r.job))
	_speaker(reg, String(r.line))
	_title(String(j.icon), String(j.title), Expeditions.world_name(String(r.get("pid", ""))))
	_col.add_child(UITheme.title(Expeditions.verdict(r), 26, UITheme.GREEN if _good(r) else UITheme.ACCENT))
	var facts := []
	for k in ["credits", "supplies"]:
		if int(r.loot.get(k, 0)) > 0:
			facts.append(["credit" if k == "credits" else "crate", k.capitalize(), "+%d" % int(r.loot[k])])
	if not facts.is_empty():
		_facts(facts)
	if not r.find.is_empty():
		var found := String(r.find.text).split(": ")
		_facts([[String(Expeditions.FINDS[r.find.kind].icon), found[0], found[-1]]])
	_col.add_child(UITheme.title("Men: %d" % r.men.size(), 18))
	for m in r.men:
		_back(m)
	if not r.seen:
		r.seen = true
		Game.queue_save()
		changed.emit.call_deferred()


## Who came home, or didn't, and what he is better at now.
func _back(m: Dictionary) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 9)
	_col.add_child(row)
	var t := Expeditions.find_man(int(m.uid))
	if not t.is_empty():
		row.add_child(HoloHeads.bust(t, 38, HoloHeads.DOWN if m.dead else (HoloHeads.HURT if m.hurt else HoloHeads.BLUE)))
	var who := UITheme.title(String(m.name), 17, UITheme.MUTED if m.dead else UITheme.TEXT)
	who.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(who)
	for id in m.up:
		row.add_child(UITheme.line_icon(String(Skills.INFO[id].icon), 17, UITheme.GREEN))
		row.add_child(UITheme.label("%s %d" % [Skills.title(id), int(m.up[id])], 15, UITheme.GREEN))
	if m.hurt or m.dead or m.get("taken", false):
		row.add_child(UITheme.label("Killed" if m.dead else ("Captured" if m.get("taken", false) else "Wounded"), 15, UITheme.ACCENT))
