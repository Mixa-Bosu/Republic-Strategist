class_name BattleReport
extends Control
## The short report after a fight, on the ground or in space. How it went, four
## numbers, every man or ship with how they came out of it, and what you brought
## home. ground(), space(), prize() and stripped() put the words together, open()
## shows them.
##
## A card: {won, title, sub, stats: [[number, word, colour]], rows: [{t or ship,
## name, status, tone, hp (0 to 1, ships), kills, note, best}], gains: [[icon,
## text]], next, say (his word on it, talk/debrief.gd), who (whose: "minks", or
## "hunker" for ships), radio, steps (the jobs of a mission with several
## detachments: Operation.steps()), stop: [words, what to do] for a second button}

signal closed

const WIDE := 640.0       # two men side by side
const WIDER := 860.0      # three, when there are more than MANY
const MANY := 6
const SPEAK := 0.7        # seconds before he says his piece ...
const BREATH := 0.6       # ... and after somebody else has finished talking
const ROW := 50.0
const GUARD := 500        # ms before a key shuts it (you may still be hammering one)

const GS := preload("res://scripts/game_state.gd")   # for its static helpers
const SC := preload("res://scripts/space_combat.gd")

var _pane: PanelContainer
var _done := Callable()
var _at := 0
var _thumbs := ShipThumbs.new()
var _speaker: HoloSpeaker
var _line: Speech
var _wait := 0.0          # until he starts


func _init() -> void:
	UITheme.fill(self)
	mouse_filter = Control.MOUSE_FILTER_STOP
	hide()
	add_child(_thumbs)
	var dim := ColorRect.new()
	dim.color = Color(0.0, 0.03, 0.08, 0.55)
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


## done is called when it is closed; ok is what the button says.
func open(card: Dictionary, ok := "Continue", done := Callable()) -> void:
	for c in _pane.get_children():
		_pane.remove_child(c)
		c.queue_free()
	_hush()
	_done = done
	_at = Time.get_ticks_msec()
	Sfx.play("report_won" if card.won else "report_lost")
	var many: bool = card.rows.size() > MANY or card.has("steps")
	var wide := WIDER if many else WIDE
	var col := VBoxContainer.new()
	col.custom_minimum_size.x = wide
	col.add_theme_constant_override("separation", 14)
	_pane.add_child(col)
	var top := VBoxContainer.new()
	top.add_theme_constant_override("separation", 0)
	col.add_child(top)
	top.add_child(UITheme.title(String(card.title), 32, UITheme.GREEN if card.won else UITheme.ACCENT))
	top.add_child(UITheme.label(String(card.sub), 16, UITheme.MUTED))
	if card.has("steps"):
		col.add_child(_steps(card.steps))
	col.add_child(_stats(card.stats))
	var men: ScrollContainer = null
	if not card.rows.is_empty():
		var grid := GridContainer.new()
		grid.columns = 3 if many else 2
		grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_theme_constant_override("h_separation", 10)
		grid.add_theme_constant_override("v_separation", 6)
		for r in card.rows:
			var row := _Row.new()
			row.setup(r, _thumbs, (wide - 10.0 * (grid.columns - 1)) / grid.columns)
			grid.add_child(row)
		men = ScrollContainer.new()
		men.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		men.custom_minimum_size.y = ceilf(float(card.rows.size()) / grid.columns) * (ROW + 6.0) - 6.0
		men.add_child(grid)
		col.add_child(men)
	if not card.gains.is_empty():
		var got := HFlowContainer.new()       # (short ones share a line)
		got.add_theme_constant_override("h_separation", 26)
		got.add_theme_constant_override("v_separation", 5)
		col.add_child(got)
		for g in card.gains:
			var h := HBoxContainer.new()
			h.add_theme_constant_override("separation", 8)
			var pic := UITheme.line_icon(String(g[0]), 20, UITheme.LINE)
			var long := String(g[1]).length() > 60
			pic.size_flags_vertical = Control.SIZE_SHRINK_BEGIN if long else Control.SIZE_SHRINK_CENTER
			h.add_child(pic)
			var l := UITheme.label(String(g[1]), 16, UITheme.TEXT, long)
			if long:
				l.custom_minimum_size.x = wide - 28.0
			h.add_child(l)
			got.add_child(h)
	if String(card.get("next", "")) != "":
		col.add_child(UITheme.label(String(card.next), 17 if card.has("steps") else 16, UITheme.TEXT if card.has("steps") else UITheme.MUTED, true))
	if String(card.get("say", "")) != "":
		var who := String(card.get("who", "minks"))
		_speaker = HoloSpeaker.new(wide)
		_speaker.who.text = String(Cast.info(who).name)
		_speaker.show_face(who)
		col.add_child(_speaker)
		_line = Speech.type_out(_speaker.text, who, String(card.say), {"radio": bool(card.get("radio", false))})
		_wait = SPEAK
	var b := UITheme.call_to(UITheme.button(ok, close))
	b.custom_minimum_size.y = 46
	if card.has("stop"):
		var foot := HBoxContainer.new()
		foot.add_theme_constant_override("separation", 12)
		col.add_child(foot)
		var no := UITheme.button(String(card.stop[0]), func():
			_done = card.stop[1]
			close())
		no.custom_minimum_size = Vector2(170, 46)
		foot.add_child(no)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		foot.add_child(b)
	else:
		col.add_child(b)
	show()
	move_to_front()
	_pane.modulate.a = 0.0
	create_tween().tween_property(_pane, "modulate:a", 1.0, 0.25)
	# With a big crowd the men scroll, so that the button stays on the screen.
	await get_tree().process_frame
	if men != null and is_instance_valid(men):
		var over := _pane.get_combined_minimum_size().y - (get_viewport_rect().size.y - 24.0)
		if over > 0.0:
			men.custom_minimum_size.y = maxf(ROW * 1.5, men.custom_minimum_size.y - over)


func _process(delta: float) -> void:
	if _line == null or not is_visible_in_tree():
		return
	# One at a time: he lets whoever is still talking finish first.
	if _wait > 0.0 and Speech.others(_line):
		_wait = maxf(_wait, BREATH)
		return
	_wait -= delta
	if _wait <= 0.0:
		_line.tick(delta)


func _hush() -> void:
	if _line != null:
		_line.stop()
	_line = null


## Gone without its button: what it would have gone on with is over.
func drop() -> void:
	_done = Callable()
	_hush()
	hide()


func close() -> void:
	if not visible:
		return
	hide()
	_hush()
	var f := _done
	_done = Callable()
	closed.emit()
	if f.is_valid():
		f.call()


func _input(event: InputEvent) -> void:
	if not is_visible_in_tree() or not event is InputEventKey or not event.pressed:
		return
	if event.keycode >= KEY_F1 and event.keycode <= KEY_F12:
		return
	get_viewport().set_input_as_handled()
	if not event.echo and event.keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE, KEY_E, KEY_ESCAPE] and Time.get_ticks_msec() - _at > GUARD:
		Sfx.play("ui_click")
		close()


## The jobs of a mission with several detachments, in a row: how each went, and
## who does the next one.
func _steps(list: Array) -> Control:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	for i in list.size():
		var s: Dictionary = list[i]
		if i > 0:
			h.add_child(UITheme.line_icon("right", 18, UITheme.MUTED))
		var next: bool = s.state == "next"
		var tone: Color = {"clean": UITheme.GREEN, "messy": UITheme.GREEN, "lost": UITheme.ACCENT, "next": UITheme.GOLD}.get(s.state, UITheme.MUTED)
		var p := PanelContainer.new()
		p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		p.add_theme_stylebox_override("panel", UITheme.box(Color(UITheme.AMBER_DEEP, 0.5) if next else Color(UITheme.BLUE_DEEP, 0.45), Color(tone, 0.9 if next else 0.5), 9, 9))
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 9)
		p.add_child(row)
		row.add_child(UITheme.line_icon(String(Operation.TALLY.get(s.state, s.icon)), 22, tone))
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", -3)
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		for l in [UITheme.title(String(s.name), 17, UITheme.AMBER_TEXT if next else UITheme.TEXT), UITheme.label(String(s.word), 14, tone)]:
			l.clip_text = true
			l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			v.add_child(l)
		row.add_child(v)
		h.add_child(p)
	return h


func _stats(list: Array) -> Control:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	for s in list:
		var p := PanelContainer.new()
		p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		p.add_theme_stylebox_override("panel", UITheme.box(Color(UITheme.BLUE_DEEP, 0.45), Color(UITheme.BLUE, 0.45), 9, 8))
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", -4)
		p.add_child(v)
		var n := UITheme.title(str(s[0]), 30, s[2])
		n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(n)
		var w := UITheme.label(String(s[1]), 14, UITheme.MUTED)
		w.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(w)
		h.add_child(p)
	return h


# ================================================================ putting the words together

## What a win is worth to the men aboard (Game._won_together).
const FRIENDS := ["person", "Friendship +1: everyone aboard"]

## r is what battle.gd noted down (Battle.report), read after the campaign has
## settled who lived: {place, won, rounds, foes, foes_left, droids, men: [{t,
## kills, rank, down, ko (a [C] or a man of another regiment who came along: he was only knocked out)}], credits, supplies, intel, freed, what, kind, vip_lost, title,
## lines, test} (what = the mission's name, kind = which one it was, lines =
## more to say: [[icon, text]])
static func ground(r: Dictionary) -> Dictionary:
	var c := _men(r.men)
	var rows: Array = c.rows
	var hurt: int = c.hurt
	var gains := []
	if int(r.get("credits", 0)) > 0:
		gains.append(["credit", "%d credits" % int(r.credits)])
	if int(r.get("supplies", 0)) > 0:
		gains.append(["crate", "%d supplies" % int(r.supplies)])
	if int(r.get("intel", 0)) > 0:
		gains.append(["comm", "Intel on a nearby droid world"])
	for nm in r.get("freed", []):
		gains.append(["person", "Freed: %s" % nm])
	gains.append_array(r.get("lines", []))
	if r.won and not r.get("test", false) and Game.take_bond():
		gains.append(FRIENDS)
	var next := ""
	if r.get("test", false):
		next = "Test battle: nothing saved"
	elif hurt > 0:
		gains.append(_beds(hurt))
	var foe: String = "droids" if r.get("droids", true) else "enemies"
	var sub := String(r.get("what", "")) if String(r.get("what", "")) != "" else "Ground battle"
	if int(r.get("rounds", 0)) > 0:
		sub += ", " + _rounds(int(r.rounds))
	if not r.won and int(r.foes_left) > 0:
		sub += ". Hostiles left: %d %s" % [int(r.foes_left), foe]
	return {"won": r.won, "title": String(r.get("title", "")) if String(r.get("title", "")) != "" else ("Victory on %s" if r.won else "Defeat on %s") % r.place, "sub": sub,
		"stats": [[int(r.foes), "%s destroyed" % foe.capitalize() if r.get("droids", true) else "Enemies defeated", UITheme.TEXT]] + _toll(c),
		"rows": rows, "gains": gains, "next": next}.merged(_said(Debrief.ground(r, rows) if not Game.cast_dead("minks") else "", "minks", rows, r.get("test", false)))


## Who has the last word on it: whoever usually does, or Cider, the first time
## one of yours comes back wounded.
static func _said(words: String, who: String, rows: Array, test := false) -> Dictionary:
	var care := "" if test else Debrief.care(rows)
	return {"say": words, "who": who} if care == "" else {"say": care, "who": "pike", "radio": false}


## A crippled ship was boarded, on her deck or by the dice; read after
## Game.finish_prize has settled who lived. r: battle.report, or just {men}
## when Hunker ran it. title: the ship's. lines: what finish_prize says.
static func prize(r: Dictionary, d: Dictionary, taken: bool, squad: String, lines: Array) -> Dictionary:
	var c := _men(r.men)
	var gains := []
	var leader := ""
	for l in lines:
		var icon := "star"
		for k in PRIZE_ICONS:
			if String(l).contains(k[0]):
				icon = k[1]
				break
		if icon == "":
			continue       # (the men have their own rows)
		if icon == "x":
			leader = "escaped"
		elif icon in ["lock", "droid"]:
			leader = "caught"
		# (Who holds her is in the title already.)
		gains.append([icon, String(l).get_slice(" captured: ", 1) if icon == "credit" else (String(l).get_slice(" not captured. ", 1) if icon == "ship" else String(l))])
	gains.append_array(r.get("lines", []))      # (who took over, who moved up)
	if taken and Game.take_bond():
		gains.append(FRIENDS)
	if c.hurt > 0 and (taken or not Game.must_board(d)):      # (the first one: they're patched up for another go)
		gains.append(_beds(c.hurt))
	var fought: bool = r.has("foes")
	var stats := [[int(r.foes), "Droids destroyed", UITheme.TEXT]] if fought else []
	var place := String(Game.planets[d.pid].name)
	return {"won": taken, "title": ("Captured: %s" if taken else "Boarding failed: %s") % String(d.name),
		"sub": "%s, over %s%s" % [squad, place, ", " + _rounds(int(r.rounds)) if fought and int(r.get("rounds", 0)) > 0 else ""],
		"stats": stats + _toll(c), "rows": c.rows, "gains": gains, "next": "", "radio": true}.merged(
			_said(Debrief.prize(taken, c.rows, leader, String(d.get("leader", {}).get("name", ""))) if Debrief.flier() != "" else "", Debrief.flier(), c.rows), true)


## Salvage crews stripped a crippled ship from outside. got: Game.strip_value.
static func stripped(d: Dictionary, got: Dictionary, plans: String) -> Dictionary:
	var gains := []
	var gone := ""
	if d.has("leader") and String(d.leader.name) != "":
		gone = String(d.leader.name)
		gains.append(["x", "Escaped: %s" % gone])
	if plans != "":
		gains.append(["flask", plans])
	return {"won": true, "title": "Stripped: %s" % String(d.name), "sub": "Location: %s" % Game.planets[d.pid].name,
		"stats": [["+%d" % int(got.credits), "Credits", UITheme.TEXT], ["+%d" % int(got.supplies), "Supplies", UITheme.TEXT]],
		"rows": [], "gains": gains, "next": "", "say": Debrief.stripped(gone) if Debrief.flier() != "" else "", "who": Debrief.flier(), "radio": true}


## The icon for each thing Game.finish_prize can tell ("" = leave it out).
const PRIZE_ICONS := [["Wounded: ", ""], ["In the brig", "lock"], ["captured alive", "lock"], ["memory core", "droid"], ["escaped by pod", "x"], [" captured: ", "credit"],
	["Plans found", "flask"], ["Ship's records", "map"], ["Navigation data", "map"], ["Senate", "star"], [" not captured. ", "ship"]]


static func _rounds(n: int) -> String:
	return "%d round%s" % [n, "" if n == 1 else "s"]


static func _beds(hurt: int) -> Array:
	return ["med", "Wounded: %d. Needs: Infirmary or med bay." % hurt]


static func _toll(c: Dictionary) -> Array:
	return [[c.fit, "Fit", UITheme.GREEN if c.fit > 0 else UITheme.MUTED], [c.hurt, "Wounded", UITheme.ACCENT if c.hurt > 0 else UITheme.MUTED],
		[c.dead, "Killed", UITheme.ACCENT if c.dead > 0 else UITheme.MUTED]]


## Every man and how he came out of it: {rows, fit, hurt, dead}.
static func _men(men: Array) -> Dictionary:
	var fit := 0
	var hurt := 0
	var dead := 0
	var rows := []
	var best := 0
	for m in men:
		best = maxi(best, int(m.kills))
	for m in men:
		var t: Dictionary = m.t
		var row := {"t": t, "name": String(t.name), "kills": int(m.kills), "status": "Fit", "tone": UITheme.GREEN, "note": "",
			"best": best > 0 and int(m.kills) == best and rows.all(func(o): return not o.best)}
		if m.get("dead", false) or Game.fallen.any(func(f): return is_same(f, t)):
			row.status = "Killed"
			row.tone = UITheme.ACCENT
			row.note = String({"again": "Down before, no medic", "bled": "Not stabilised in time"}.get(m.get("how", t.get("fell", {}).get("how", "")), ""))
			dead += 1
		elif m.get("ko", false) and m.get("down", false):
			row.status = "Knocked out"
			row.tone = UITheme.MUTED
		elif t.get("wounded", false) or m.get("down", false):
			row.status = "Wounded"
			row.tone = UITheme.ACCENT
			hurt += 1
		else:
			fit += 1
		if row.status != "Killed" and RankRules.step(t) != String(m.rank):
			row.note = "Now %s" % Game.rank_info(String(t.rank)).n
			if String(m.rank) == Ranks.UNASSIGNED and String(t.rank) == "private":
				row.note = "Joined: %s" % Regiments.title(Regiments.HOME)
			row.was = String(m.rank)     # (PromotionView: he may have armour or a perk to pick)
		elif row.status != "Killed" and RankRules.unassigned(t):
			var last: Dictionary = t.battles[-1] if not t.get("battles", []).is_empty() else {}
			var none: bool = int(m.kills) <= 0 and not last.get("untold", false)
			row.note = "%s: battle %d of %d" % (["No kills" if none else "Unassigned"] + RankRules.battles(t))
		elif row.status != "Killed" and RankRules.waits(t):
			row.note = "Waiting for a free rank"
		elif row.status != "Killed" and not RankRules.seasoned(t) and int(t.get("xp", 0)) >= RankRules.need_of(t):
			row.note = "Next rank: %d of %d battles won" % RankRules.first_steps(t)      # (he has the XP)
		rows.append(row)
	return {"rows": rows, "fit": fit, "hurt": hurt, "dead": dead}


## A space battle b that has just ended (space_combat.gd calls this while the
## ships are still there); result: won, lines, award, salvage.
static func space(b: Dictionary, result: Dictionary) -> Dictionary:
	var rows := []
	var beaten := 0
	var lost := 0
	var shot := 0
	var craft := 0
	for u in b.units:
		var mine: bool = u.side == Game.REPUBLIC
		var st: Dictionary = SC.stats(u.kind)
		if SC.is_squadron(u):
			var gone: int = int(u.get("craft_max", 0)) - ceili(float(u.get("craft_max", 0)) * clampf(float(u.hull) / maxf(1.0, float(u.max_hull)), 0.0, 1.0))
			if mine:
				craft += gone
			else:
				shot += gone
			continue
		if float(st.get("speed", 0.0)) <= 0.0:
			if u.has("ship_slot") and u.hull <= 0.0:
				beaten += 1    # (their gun platform over Anaxes was all there was)
			continue       # (platforms and mines)
		if not mine:
			beaten += 1 if u.hull <= 0.0 or u.get("crippled", false) or u.get("disabled", false) else 0
			continue
		var left := clampf(float(u.hull) / maxf(1.0, float(u.max_hull)), 0.0, 1.0)
		var row := {"ship": String(u.kind), "name": String(u.name), "kills": int(u.get("kills", 0)), "hp": left, "status": "%d%% hull" % ceili(left * 100.0),
			"tone": UITheme.GREEN if left > 0.5 else UITheme.ACCENT, "best": false, "note": ""}
		if u.hull <= 0.0 or u.get("crippled", false) and not result.won:
			row.status = "Lost"
			row.tone = UITheme.ACCENT
			row.hp = 0.0
			lost += 0 if u.has("ally") else 1
		elif u.get("crippled", false) or u.get("disabled", false):
			row.status = "Disabled"
			row.tone = UITheme.ACCENT
		elif u.gone:
			row.status = "Pulled out"
			row.tone = UITheme.MUTED
		if u.has("ally"):
			row.note = "Ally: " + Regiments.title(String(u.ally)).get_slice(" ", 0)      # ("Ally: 496th": there isn't room for more)
		if String(result.get("award", "")) == String(u.name):
			row.best = true
			row.note = "Best ship"
		rows.append(row)
	var gains := []
	var pay: Array = result.get("salvage", [0, 0])
	if int(pay[0]) > 0 or int(pay[1]) > 0:
		gains.append(["wrench", "Salvage: %d credits, %d supplies" % [int(pay[0]), int(pay[1])]])
	for l in result.get("lines", []):
		if not String(l).begins_with("Ship of the battle"):
			gains.append(["star", String(l)])
	var next := ""
	if b.get("test", false):
		next = "Test battle: nothing saved"
	elif String(b.get("lesson", "")) == "platform":
		next = "Anaxes orbit: ours" if result.won else "Gun platform still active"
	elif b.kind == "siege":
		next = "Orbit: ours. Next: land troops." if result.won else "Fleet falling back for repairs"
	elif not Emberwake.her(b).is_empty():
		next = "Next: board the Emberwake" if result.won else "Emberwake: still at Kuat"
	elif b.kind == "defence":
		next = "Enemy fleet retreating" if result.won else "Enemy troops landing"
	var place := String(b.label).trim_prefix("Test · ")
	return {"won": result.won, "title": ("Space battle won: %s" if result.won else "Space battle lost: %s") % place if b.kind != "pirate" else ("Pirates defeated" if result.won else "Pirates won"),
		"sub": "Duration: %s" % GS.duration_text(maxf(60.0, float(b.get("real", 0.0)) if b.has("real") else float(b.last) - float(b.started))),
		"stats": [[beaten, "Ships destroyed", UITheme.TEXT], [lost, "Ships lost", UITheme.ACCENT if lost > 0 else UITheme.MUTED],
			[shot, "Fighters shot down", UITheme.TEXT], [craft, "Fighters lost", UITheme.ACCENT if craft > 0 else UITheme.MUTED]],
		"rows": rows, "gains": gains, "next": next, "say": Debrief.space(String(b.kind), result.won, rows) if Debrief.flier() != "" else "", "who": Debrief.flier(), "radio": true}


## One man or ship.
class _Row extends Control:
	var r := {}
	var _pic: TextureRect
	var _thumbs: ShipThumbs
	var _aim := UITheme.line_tex("aim")      # (held here, or it's gone before it is painted)

	func setup(row: Dictionary, thumbs: ShipThumbs, wide: float) -> void:
		r = row
		custom_minimum_size = Vector2(wide, ROW)
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		var out: bool = r.status in ["Killed", "Lost"]
		if r.has("t"):
			_pic = HoloHeads.bust(r.t, 44, HoloHeads.DOWN if out else (HoloHeads.HURT if r.status in ["Wounded", "Down"] else HoloHeads.BLUE))
			_pic.position = Vector2(6, 3)
			_pic.size = Vector2(44, 44)
		else:
			_pic = TextureRect.new()
			_pic.texture = thumbs.holo(String(r.ship))
			_pic.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
			_pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			_pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			_pic.position = Vector2(4, 5)
			_pic.size = Vector2(58, 40)
			_pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_pic.modulate = HoloHeads.DOWN if out else HoloHeads.BLUE
			_thumbs = thumbs
		add_child(_pic)

	## (A ship's picture is taken the first time it's asked for.)
	func _process(_delta: float) -> void:
		if _thumbs != null and _pic.texture == null:
			_pic.texture = _thumbs.holo(String(r.ship))

	func _draw() -> void:
		draw_style_box(UITheme.box(Color(UITheme.PANEL, 0.55), Color(UITheme.LINE, 0.8 if r.best else 0.28), 9), Rect2(Vector2.ZERO, size))
		var x := _pic.position.x + _pic.size.x + 9.0
		var f := UITheme.font(600)
		var right := size.x - 12.0
		if int(r.kills) > 0:
			var n := str(r.kills)
			var w := UITheme.font(700).get_string_size(n, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x
			draw_string(UITheme.font(700), Vector2(right - w, 32), n, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, UITheme.TEXT)
			draw_texture_rect(_aim, Rect2(right - w - 23.0, 16, 18, 18), false, UITheme.MUTED)
			right -= w + 32.0
		draw_string(f, Vector2(x, 21), String(r.name), HORIZONTAL_ALIGNMENT_LEFT, right - x, 17, UITheme.TEXT)
		var s := String(r.status)
		draw_string(f, Vector2(x, 40), s, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, r.tone)
		var note := String(r.note) if r.note != "" else ("Most kills" if r.best and r.has("t") else "")
		if note != "":
			var at := x + f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x + 10.0
			draw_string(f, Vector2(at, 40), note, HORIZONTAL_ALIGNMENT_LEFT, right - at, 14, UITheme.LINE)
