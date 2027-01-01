class_name DialoguePanel
extends Control
## Talking to a story character: a chunky box along the bottom of the screen
## (kept clear of the command room's side panel), their live portrait on the
## left, their name plate, the line, and your replies under it.
## Keys: arrows (or WASD) pick a reply, Enter/Space confirms, 1-9 pick
## directly, Esc leaves. Clicking works too.

signal closed
signal book_taken(id: String)   # one of the crew gave you his handbook (Handbooks)
signal office_requested   # Chime: "Let's see the holonet office."
signal channels_requested # Chime: "Get me one of the regiments."
signal ship_requested(id: int)              # Hunker: "Show me."
signal planet_requested(pid: String)        # Cider: the same
signal tour_requested(id: String)           # the brig's guard: "Lead the way."
signal tremor                              ## the ship shudders ("!tremor" in a talk)
signal line_said(who: String, text: String)   # the clone in the hub talks with his hands

const WIDTH := 880.0
const PIC := 192            # the portrait, in and out of its frame
const ROW := 31.0           # an answer's height: a long list stays low on the screen
const TWO_COLUMNS := 5      # this many short answers stand in two columns

var where_is := Callable()    # the room somebody is in: where_is.call(id) -> String
var call_over := Callable()   # he comes to join in, at a run: call_over.call(id, only_ask) -> bool, false if he can't
var shows_round := Callable() # is he the one who can show you round the brig: shows_round.call(id) -> bool
var _id := ""
var _talk := {}              # the conversation being played ({id, nodes})
var _node := ""
var _lines: Array = []
var _line_i := 0
var _opts: Array = []        # current replies: [text, next, rel]
var _pick := 0
var _line: Speech            # what he is saying: types the words, stops for breath, hums

var _box: PanelContainer
var _pic_holder: Control
var _name: Label
var _sub: Label
var _rel_bar: TextureProgressBar
var _text: RichTextLabel
var _list: GridContainer
var _hello := {}             # id -> his last word as you stopped him
var _gain: Label
var _gain_t := 0.0
var _veil: ColorRect         # over the map or another screen: what's behind steps back
const VEIL := 0.35
var before_you := Callable() # does he stand in the room with you? (main: then the room keeps its light)


func _ready() -> void:
	UITheme.fill(self)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	_veil = ColorRect.new()
	_veil.color = Color(0, 0.01, 0.03, VEIL)
	UITheme.fill(_veil)
	_veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_veil)
	visibility_changed.connect(_veils)      # (before the first frame of a talk is drawn)

	_box = PanelContainer.new()
	_box.anchor_top = 1.0
	_box.anchor_bottom = 1.0
	_box.offset_left = 24
	_box.offset_right = 24 + WIDTH
	# Its foot stays put and it grows upward, however many answers there are:
	# a long list would run off the bottom of the screen otherwise.
	_box.offset_top = -34
	_box.offset_bottom = -34
	_box.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_box.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	add_child(_box)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 18)
	_box.add_child(row)

	# Left: the portrait in a notched Kenney frame.
	var frame := PanelContainer.new()
	frame.add_theme_stylebox_override("panel", UITheme.kpanel(Color(0.16, 0.3, 0.5), 8))
	frame.custom_minimum_size = Vector2(PIC + 16, PIC + 16)
	frame.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	row.add_child(frame)
	_pic_holder = Control.new()
	_pic_holder.custom_minimum_size = Vector2(PIC, PIC)
	frame.add_child(_pic_holder)

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 5)
	UITheme.said_beside(row, 70.0, 14).add_child(col)
	var plate := HBoxContainer.new()
	plate.add_theme_constant_override("separation", 12)
	col.add_child(plate)
	_name = UITheme.label("", 21, UITheme.ORANGE)
	_name.add_theme_font_override("font", UITheme.kfont())
	plate.add_child(_name)
	_gain = UITheme.label("", 14, Color("6fd07a"))
	plate.add_child(_gain)
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	plate.add_child(gap)
	_rel_bar = UITheme.bar("gold", 14)
	_rel_bar.custom_minimum_size.x = 120
	_rel_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_rel_bar.set_meta("help", "Friendship. Changes with your answers.")
	plate.add_child(_rel_bar)
	_sub = UITheme.label("", 14, UITheme.MUTED)
	col.add_child(_sub)
	col.add_child(UITheme.rule())
	_text = RichTextLabel.new()
	_text.bbcode_enabled = true
	_text.fit_content = true
	_text.scroll_active = false
	_text.custom_minimum_size.y = 54
	_text.add_theme_font_size_override("normal_font_size", 16)
	_text.add_theme_font_size_override("italics_font_size", 15)
	_text.mouse_filter = Control.MOUSE_FILTER_PASS
	_text.gui_input.connect(func(ev):
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			_advance())
	col.add_child(_text)
	_list = GridContainer.new()
	_list.add_theme_constant_override("h_separation", 6)
	_list.add_theme_constant_override("v_separation", 4)
	col.add_child(_list)
	var keys := UITheme.label("Arrows: choose   ·   Enter: answer   ·   Esc: leave", 13, Color(UITheme.MUTED, 0.85))
	col.add_child(keys)


## Starts the right conversation with someone: their next story chapter if
## one is open, Minks's check-in if it's due, otherwise small talk.
var _speaking := ""
var _trooper := {}   # a plain clone of yours is talking (say_trooper)


## where: "armoury" / "hangar" when you talk to Rook or Hunker in their room.
func open(char_id: String, where := "") -> void:
	if Aboard.is_man(char_id):
		if not Aboard.trooper(char_id).is_empty():
			say_trooper(Aboard.trooper(char_id), MenLines.opener(char_id), where, MenLines.asks(char_id))
		return
	_gain.text = ""
	_gain_t = 0.0
	_trooper = {}
	_id = char_id
	var info := Cast.info(char_id)
	if info.is_empty():
		return
	_speaking = ""
	# A story talk comes first; he tells you who he is as he starts it
	# (otherwise your first talk with anyone is his hello).
	var story_due := Prologue.urgent(char_id) or Pods.urgent(char_id) or ChipStory.urgent(char_id) or SideStories.urgent(char_id) or Kamino.urgent(char_id) or ShipLesson.urgent(char_id) or BedLesson.urgent(char_id)
	if story_due and not Cast.known(char_id):
		Cast.meet([char_id])
	_set_speaker(char_id)
	var plot: Dictionary = Game.next_plot(char_id)
	if Cast.gone(char_id):
		return
	var idle := false   # an ordinary talk: room to ask him about his handbook
	if Greetings.pending(char_id) and not story_due:
		_talk = Handbooks.weave(Greetings.talk(char_id, _joins(Greetings.with(char_id))), char_id)    # your first word with him
	elif Prologue.urgent(char_id):
		_talk = Prologue.talk(char_id)     # the first mission on Anaxes
	elif Pods.urgent(char_id):
		_talk = Pods.talk(char_id)         # Vale's duty roster
	elif ChipStory.urgent(char_id):
		_talk = ChipStory.talk(char_id)    # the chip story after Anaxes
	elif SideStories.urgent(char_id):
		_talk = SideStories.talk(char_id)  # Soi's 496th
	elif Kamino.urgent(char_id):
		_talk = Kamino.talk(char_id)       # Chime's long-range array
	elif ShipLesson.urgent(char_id):
		_talk = ShipLesson.talk(char_id)   # Hunker shows you a ship's own screen
	elif BedLesson.urgent(char_id):
		_talk = BedLesson.talk(char_id)    # Cider shows you the infirmary's beds
	elif Envoy.urgent(char_id):
		_talk = Envoy.talk(char_id)        # the council after a lost Venator, Chime's brief
	elif Game.cast_wounded(char_id):
		# Wounded: still around, and he'll tell you all about it.
		var lines: Array = Talks.HURT.get(char_id, Talks.HURT_ANY)
		_talk = {"id": "chat", "title": "Wounded", "nodes": {"start": {"say": lines,
			"opts": [["\"Get some rest. That's an order.\"", "", 1], [("\"Cider will patch you up.\"" if not Game.cast_dead("pike") else "\"We'll get you patched up.\"") if char_id != "pike" else "\"Physician, heal thyself.\"", "", 0]]}}}
	elif char_id == "minks" and Game.unmourned() != "":
		var gone := Cast.info(Game.unmourned())
		_talk = {"id": "mourn_" + Game.unmourned(), "title": "One of ours", "nodes": Talks.memorial(String(gone.name), String(gone.short))}
	elif not plot.is_empty():
		_talk = plot
		idle = true
	elif char_id == "minks" and Game.has_new_talk("minks"):
		_talk = {"id": "checkin", "title": "Checking in", "nodes": Talks.CHECKIN.nodes}
	elif where != "" and Talks.WORK.has(char_id):
		_talk = _work_talk(where)
		idle = true
	else:
		_talk = _small_talk()
		idle = true
	if idle:
		_talk = _with_tour(Handbooks.weave(_talk, char_id), char_id)
	if char_id == "hunker":
		_talk = CopilotLines.swapped(_talk)      # (you may be sat beside him)
	_refresh_plate()
	visible = true
	move_to_front()
	_go("start")


## A line or two from one of the crew in the dialogue box: a radio call, Minks
## keeping the intel closed, and so on.
func say_lines(char_id: String, lines: Array, title := "") -> void:
	var info := Cast.info(char_id)
	if info.is_empty():
		return
	_gain.text = ""
	_gain_t = 0.0
	_id = char_id
	_speaking = ""
	_set_speaker(char_id)
	_talk = {"id": "chat", "title": title, "nodes": {"start": {"say": lines, "opts": [["\"Understood.\"", "", 0]]}}}
	_refresh_plate()
	if title != "":
		_sub.text = "%s  ·  %s" % [info.role, title]
	visible = true
	move_to_front()
	_go("start")


## You've walked in on some of the crew talking (CrewTalk): what they say to
## that, and your answer. "!talk" goes on to talking with him as usual.
func walk_in(char_id: String, talk: Dictionary) -> void:
	var info := Cast.info(char_id)
	if info.is_empty():
		return
	_gain.text = ""
	_gain_t = 0.0
	_trooper = {}
	_id = char_id
	_speaking = ""
	_set_speaker(char_id)
	_talk = talk
	_refresh_plate()
	visible = true
	move_to_front()
	_go("start")


## One of your own clones says a few lines in the box: the medic who runs the
## medbay once Cider's gone, or any man you stop on his way. Not a cast member: no
## friendship bar. asks: what you may ask him, as in Talks.ASK (the 83rd's men:
## MenLines.asks).
func say_trooper(t: Dictionary, lines: Array, where := "", asks := []) -> void:
	_gain.text = ""
	_gain_t = 0.0
	_id = ""
	_trooper = t
	_speaking = "?"
	var rank := String(t.get("rank", "private"))
	var nm := String(t.get("name", "Trooper"))
	_name.text = "%s %s" % [Ranks.info(rank).n, nm]
	_name.add_theme_color_override("font_color", UITheme.TEXT)
	for c in _pic_holder.get_children():
		c.queue_free()
	var photo := Portraits.of(t)
	if photo != null:
		var pic := TextureRect.new()
		pic.texture = photo
		pic.custom_minimum_size = Vector2(PIC, PIC)
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		_pic_holder.add_child(pic)
	else:
		# No photo from the tracker: him as he stands, helmet off or on.
		_pic_holder.add_child(CastPortrait.make_look(TrooperRig.look_for(t), PIC))
	_rel_bar.visible = false
	var trade := String(Cast.info(Aboard.id_of(t)).get("role", "Trooper"))
	_sub.text = "%s  ·  %s" % [trade, where] if where != "" else trade
	var opts := [] if MenLines.grim(Aboard.id_of(t)) else [Casual.option()]
	for i in asks.size():
		opts.append([asks[i][0], "ask%d" % i, 0])
	opts.append(["\"Carry on.\"", "", 0])
	# (back from an answer you hear only the last thing he said again)
	var nodes := {"start": {"say": lines, "opts": opts}, "more": {"say": lines.slice(-1), "opts": opts}}
	for i in asks.size():
		nodes["ask%d" % i] = {"say": asks[i][1], "opts": [["\"Something else...\"", "more", 0], ["\"Thanks.\"", "", 0]]}
	_talk = _with_tour({"id": "chat", "title": where, "nodes": nodes}, Aboard.id_of(t))
	visible = true
	move_to_front()
	_go("start")


func close() -> void:
	if _line != null:
		_line.stop()
	_trooper = {}
	visible = false
	for c in _pic_holder.get_children():
		c.queue_free()
	closed.emit()


## (The highest-ranking policeman in the brig offers to show you round: BrigTour.)
func _with_tour(talk: Dictionary, id: String) -> Dictionary:
	return BrigTour.weave(talk) if talk.get("id", "") == "chat" and shows_round.is_valid() and shows_round.call(id) else talk


## Rook in the Armoury, Hunker in the Hangar: talk about the room's work.
func _work_talk(where: String) -> Dictionary:
	var lines: Array = SoFar.open(Talks.WORK[_id])
	var asks: Array = Talks.WORK_ASK.get(_id, [])
	var opts := [Casual.option()]
	for i in asks.size():
		opts.append([asks[i][0], "w%d" % i, 0])
	opts.append_array(ShipLesson.ask(_id))
	opts.append_array(BedLesson.ask(_id))
	opts.append(["\"Carry on.\"", "", 0])
	var nodes := {"start": {"say": [_not_again(lines)], "opts": opts}}
	for i in asks.size():
		nodes["w%d" % i] = {"say": asks[i][1], "opts": [["\"Something else...\"", "start", 0], ["\"Thanks.\"", "", 0]],
			"ask": "%s_%s_%d" % [_id, where, i]}
	return {"id": "chat", "title": "In the %s" % where.capitalize(), "nodes": nodes}


## One of these, and not the one he said the last time you stopped him.
func _not_again(lines: Array) -> Variant:
	var others := lines.filter(func(l): return str(l) != _hello.get(_id, ""))
	var it: Variant = (others if not others.is_empty() else lines).pick_random()
	_hello[_id] = str(it)
	return it


func _small_talk() -> Dictionary:
	var chat: Array = SoFar.open(Talks.CHAT.get(_id, []))
	if Cast.BUNK.has(_id):
		chat += Talks.LOCKER_CHAT if Cast.bare.has(_id) and not Cast.eating.has(_id) else Talks.BUNK_CHAT
	elif chat.is_empty():
		chat = ["..."]
	var asks: Array = Talks.ASK.get(_id, []).map(_near_only)
	# On duty in the reactor room, and the cook: their own talk.
	var reactor: bool = _id == "plasma" and Cast.posted.has(_id)
	if reactor:
		chat = Talks.REACTOR_CHAT
		asks = Talks.REACTOR_ASK
	elif _id == "stew":
		chat = SoFar.open(Talks.STEW_CHAT).filter(func(c): return _all_there(c))
		asks = Talks.STEW_ASK.map(_near_only)
	var opts := [Casual.option()]
	var i := 0
	for q in asks:
		if Talks.ask_open(q):
			opts.append([q[0], "ask%d" % i, 0])
		i += 1
	if _id == Holonet.WHO:
		# Chime runs the holonet office: worlds, Senate support, requisitions.
		opts.push_front(["\"Let's see the holonet office.\"", "!office>", 0])
		if Contacts.any_open():
			opts.insert(1, ["\"Get me one of the regiments.\"", "!channels>", 0])
	opts.append_array(ShipLesson.ask(_id))
	opts.append_array(BedLesson.ask(_id))
	opts.append(["\"That's all.\"", "", 0])
	var pick: Variant = _not_again(chat)
	var said: Array = pick if pick is Array else [pick]   # one line, or an exchange
	var first := String(said[0])
	if reactor and not bool(Game.flags.get("plasma_reactor", false)):
		Game.flags["plasma_reactor"] = true
		said = Talks.REACTOR_FIRST
		first = String(said[0])
	elif not _id in ["hunker", "stew"] and not reactor and not Prologue.step() in ["rescue", "setup", "sabotage"] and not bool(Game.flags.get("cockpit_seen", false)):
		first = String(Talks.COCKPIT_NUDGE.get(_id, Talks.COCKPIT_NUDGE_ANY))
	if _id == "sully" and Game.cast_dead("pike"):
		first = Talks.MARKER_QUIET[randi() % Talks.MARKER_QUIET.size()]
		opts = [["\"...I miss him too.\"", "", 1], ["\"Take care, Marker.\"", "", 0]]
	var lost := Game.mourning()
	if lost != "" and lost != _id and not (_id == "sully" and lost == "pike"):
		# Someone fell recently: it's all anyone talks about for a while.
		var m: Array = Talks.MOURN_STEW if _id == "stew" else Talks.MOURN.get(_id, Talks.MOURN_ANY)
		first = String(m[randi() % m.size()]).replace("{name}", String(Cast.info(lost).short))
	if first != String(said[0]):
		said = [first]
	var nodes := {"start": {"say": said, "opts": opts}}
	i = 0
	for q in asks:
		nodes["ask%d" % i] = {"say": q[1], "opts": [["\"Something else...\"", "start", 0], ["\"Thanks.\"", "", 0]], "ask": "%s_%d" % [_id, i]}
		i += 1
	return {"id": "chat", "title": "Small talk", "nodes": nodes}


## A question, with the words of men who are somewhere else left out of the answer.
func _near_only(q: Array) -> Array:
	var out := q.duplicate()
	out[1] = q[1].filter(func(l): return _all_there([l]))
	return out


## Somebody else has a part in this talk: is he "here", or on his way ("runs"),
## or out of it ("")?
func _joins(who: String) -> String:
	if who == "" or not where_is.is_valid() or String(where_is.call(who)) == String(where_is.call(_id)):
		return "here"
	return "runs" if call_over.is_valid() and call_over.call(who, true) else ""


## Is everyone who speaks in these lines near enough to say them? (Starrs can't
## heckle Stew from the bunk room.)
func _all_there(lines: Array) -> bool:
	for l in lines:
		var who := String(l).get_slice("|", 0) if String(l).contains("|") else ""
		if who != "" and where_is.is_valid() and String(where_is.call(who)) != String(where_is.call(_id)):
			return false
	return true


## Who's on the name plate and in the portrait right now.
func _set_speaker(who: String) -> void:
	if who == _speaking or (who == "" and not _trooper.is_empty()):
		return
	_speaking = who
	var info := Cast.info(who)
	_name.text = Cast.name_of(who)
	_name.add_theme_color_override("font_color", Color(info.col))
	for c in _pic_holder.get_children():
		c.queue_free()
	_pic_holder.add_child(CastPortrait.make(who, PIC, true))
	if who == _id:
		_refresh_plate()
	else:
		_sub.text = "%s  ·  chiming in" % info.role


func _refresh_plate() -> void:
	var info := Cast.info(_id)
	_rel_bar.visible = not Aboard.is_man(_id)
	if Aboard.is_man(_id):
		_sub.text = String(info.role)
		return
	var r := Game.rel(_id)
	_rel_bar.value = r
	var what := String(_talk.get("title", ""))
	_sub.text = "%s  ·  %s" % [info.role, Cast.rel_name(r)]   # short and simple


func _go(node: String) -> void:
	if node == "":
		if _talk.get("id", "") != "chat":
			Game.finish_talk(String(_talk.id))
		Game.queue_save()
		close()
		return
	var n: Dictionary = _talk.nodes.get(node, {})
	if n.is_empty():
		close()
		return
	_node = node
	# Asking a lore question the first time: they warm to you a little.
	if n.has("ask"):
		if not Game.story.has("asked"):
			Game.story.asked = {}
		if not Game.story.asked.has(n.ask):
			Game.story.asked[n.ask] = true
			_gain_rel(1)
	elif n.has("casual") and _trooper.is_empty() and Casual.pays(_id):
		Casual.paid(_id)
		_gain_rel(1)
	_lines = n.get("say", [])
	_line_i = 0
	_show_line()


## He's still saying it (the crew aboard move their heads as they talk).
func speaking() -> bool:
	return visible and _line != null and _line.typing()


## Where the box is on the screen, Rect2() when nobody is talking (the view
## keeps whoever you talk to clear of it: TalkView).
func covers() -> Rect2:
	return _box.get_global_rect() if visible else Rect2()


func _show_line() -> void:
	var line: String = _lines[_line_i] if _line_i < _lines.size() else ""
	# "!met chime vale": from here on you know their names.
	# "!tremor": the ship shudders as the next line comes.
	# "!run dumpling": he sets off, to join in (Greetings "runs").
	while (line.begins_with("!met ") or line.begins_with("!run ") or line == "!tremor") and _line_i < _lines.size() - 1:
		if line == "!tremor":
			tremor.emit()
		elif line.begins_with("!run "):
			if call_over.is_valid():
				call_over.call(line.substr(5), false)
		else:
			Cast.meet(Array(line.substr(5).split(" ", false)))
			_speaking = ""
		_line_i += 1
		line = _lines[_line_i]
	var who := _id
	var words := line
	if line.begins_with("*"):
		# What he does, in italics; "*He nods.* Yes, sir." goes on to what he says.
		var act := line.substr(1)
		var says := ""
		if act.contains("*"):
			says = act.get_slice("*", 1)
			act = act.get_slice("*", 0)
		words = "[i][color=#9fb4d0]%s[/color][/i]%s" % [act, says]
		if says.strip_edges() != "":
			_set_speaker(_id)
			line_said.emit(_id, says.strip_edges())
	elif line.contains("|") and not Cast.info(line.get_slice("|", 0)).is_empty():
		# Someone else chimes in: their name and face take the plate.
		who = line.get_slice("|", 0)
		words = line.get_slice("|", 1)
		_set_speaker(who)
		line_said.emit(_speaking, words)
	else:
		_set_speaker(_id)
		line_said.emit(_id, line)
	if who == "" and not _trooper.is_empty():
		who = Voice.of(_trooper)
	_line = Speech.type_out(_text, who, words)
	Sfx.play("text_blip", -8.0)
	var last := _line_i >= _lines.size() - 1
	_opts = _talk.nodes[_node].get("opts", []) if last else [["▸ Continue", "__next", 0]]
	if last and _opts.is_empty():
		_opts = [["▸ Leave", "", 0]]
	_pick = 0
	_build_opts()


## Somebody tells you something at random (Casual), and there is more where that
## came from.
func _chat() -> Dictionary:
	var man := not _trooper.is_empty()
	var said := Casual.say_man(Aboard.id_of(_trooper)) if man else Casual.say(_id, _all_there)
	var opts := [["\"Tell me another.\"", "!casual>casual", 0], ["\"Something else...\"", "more" if man else "start", 0], ["\"Carry on.\"", "", 0]]
	if man and _talk.nodes.more.opts.size() <= 2:
		opts.remove_at(1)      # (there is nothing else to ask him)
	return {"say": said, "casual": true, "opts": opts}


func _build_opts() -> void:
	for c in _list.get_children():
		_list.remove_child(c)
		c.queue_free()
	_list.columns = 1
	for i in _opts.size():
		var o: Array = _opts[i]
		var words := String(o[0]).trim_prefix("*")
		var on: bool = words.begins_with("▸ ")      # (not an answer: on to his next line, or out)
		var b := AnswerRow.make(0 if on else i + 1, words.trim_prefix("▸ "), "", "", "right" if on else "")
		b.custom_minimum_size.y = ROW
		if String(o[1]) == Casual.option()[1] and _trooper.is_empty() and Casual.pays(_id):
			b.tag(Casual.TAG)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.mouse_entered.connect(func():
			_pick = i
			_mark())
		b.pressed.connect(func(): _choose(i))
		_list.add_child(b)
	if _opts.size() >= TWO_COLUMNS:
		var half := (WIDTH - PIC - 16.0 - 18.0 - 28.0 - 6.0) * 0.5
		if _list.get_children().all(func(b): return (b as AnswerRow).need <= half):
			_list.columns = 2
	_mark()


func _mark() -> void:
	for i in _list.get_child_count():
		(_list.get_child(i) as AnswerRow).mark(i == _pick)


func _choose(i: int) -> void:
	if _line != null and _line.typing():
		_line.finish()   # first press finishes the line
		return
	if i < 0 or i >= _opts.size():
		return
	var o: Array = _opts[i]
	Sfx.play("ui_click")
	if String(o[1]) == "__next":
		_line_i += 1
		_show_line()
		return
	if int(o[2]) != 0 and Casual.counts(_id, _talk, _node, String(o[0])):
		_gain_rel(int(o[2]))
	var next := String(o[1])
	if next.begins_with("!"):
		# An action first ("!accept>ok"), then the node after ">" (High
		# Command, the envoy). A "result" node shows what the action said.
		var what := next.substr(1).get_slice(">", 0)
		next = next.get_slice(">", 1)
		if what == "talk":
			open(_id)
			return
		if what == "casual":
			_talk.nodes["casual"] = _chat()
		if what.begins_with("book_"):
			Handbooks.take(what.trim_prefix("book_"))
			book_taken.emit(what.trim_prefix("book_"))
		elif what.begins_with("pro_"):
			Prologue.act(what)
		elif what.begins_with("chip_"):
			ChipStory.act(what)
		elif what.begins_with("pod_"):
			Pods.act(what)
		elif what.begins_with("vet_"):
			Veteran.act(what)
		elif what.begins_with("side_"):
			SideStories.act(what)
		elif what.begins_with("kam_"):
			var said := Kamino.act(what)
			if next == "result" and said != "":
				_talk.nodes["result"] = {"say": [said], "opts": [["\"Good work.\"", "", 0]]}
		elif what == "ship_show":
			ShipLesson.act(what)
			_go(next)
			var a := ShipLesson.ship()
			if not a.is_empty():
				ship_requested.emit(int(a.id))
			return
		elif what.begins_with("ship_"):
			ShipLesson.act(what)
		elif what == "bed_show":
			BedLesson.act(what)
			_go(next)
			var at := BedLesson.place()
			if not at.is_empty():
				planet_requested.emit(String(at.pid))
			return
		elif what.begins_with("bed_"):
			BedLesson.act(what)
		elif what == "brig_tour":
			var who := _id if _trooper.is_empty() else Aboard.id_of(_trooper)
			_go(next)
			tour_requested.emit(who)
			return
		elif what == "brig_plans":
			Brig.go_ahead()
		elif what == "channels":
			_go(next)
			channels_requested.emit()
			return
		elif what.ends_with("office"):
			Envoy.act(what)
			_go(next)
			office_requested.emit()
			return
		else:
			var res := Envoy.act(what)
			if next == "result" and res != "":
				_talk.nodes["result"] = {"say": [res], "opts": [["\"Good work.\"", "", 0]]}
			elif next == "sent" and res != "" and _talk.nodes.has("sent"):
				var n: Dictionary = _talk.nodes["sent"].duplicate(true)
				n.say = ["*" + res] + Array(n.say)
				_talk.nodes["sent"] = n
	_go(next)


## The next answer that way. Off the end of a column: on to the other one.
func _step(by: int) -> void:
	var n := _opts.size()
	var to := _pick + by
	if absi(by) == 1:
		to = posmod(to, n)
	elif to >= n:
		to = (_pick % by + 1) % by       # the top of the next column
	elif to < 0:
		var col := posmod(_pick - 1, -by)   # the foot of the one before
		to = col
		while to - by < n:
			to -= by
	_pick = clampi(to, 0, n - 1)
	_mark()


func _advance() -> void:
	_choose(_pick)


func _gain_rel(n: int) -> void:
	if Aboard.is_man(_id):
		return
	Game.add_rel(_id, n)
	_gain.text = ("+%d" % n if n > 0 else "%d" % n) + " " + Cast.short_of(_id)
	_gain.add_theme_color_override("font_color", Color("6fd07a") if n > 0 else UITheme.ACCENT)
	_gain_t = 2.0
	_refresh_plate()


func _veils() -> void:
	_veil.visible = not (before_you.is_valid() and before_you.call())


func _process(delta: float) -> void:
	if not visible:
		return
	_veils()
	if _line != null:
		_line.tick(delta)
	if _gain_t > 0.0:
		_gain_t -= delta
		if _gain_t <= 0.0:
			_gain.text = ""


func _unhandled_input(event: InputEvent) -> void:
	if not visible or not (event is InputEventKey) or not event.pressed:
		return
	match event.keycode:
		KEY_UP, KEY_W:
			_step(-_list.columns)
		KEY_DOWN, KEY_S:
			_step(_list.columns)
		KEY_LEFT, KEY_A:
			_step(-1)
		KEY_RIGHT, KEY_D:
			_step(1)
		KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
			_advance()
		KEY_ESCAPE:
			close()
		KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6, KEY_7, KEY_8, KEY_9:
			var i: int = event.keycode - KEY_1
			if i < _opts.size():
				_pick = i
				_mark()
				_choose(i)
		_:
			return
	get_viewport().set_input_as_handled()
