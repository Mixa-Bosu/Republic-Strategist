class_name BattleReport
extends Control
## The short report after a fight, on the ground or in space (Casper: "a short
## battle report after each fight would be good"). How it went, four numbers,
## every man or ship with how they came out of it, and what you brought home.
## ground() and space() put the words together, open() shows them.
##
## A card: {won, title, sub, stats: [[number, word, colour]], rows: [{t or ship,
## name, status, tone, hp (0 to 1, ships), kills, note, best}], gains: [[icon,
## text]], next}

signal closed

const WIDE := 640.0
const ROW := 50.0
const GUARD := 500        # ms before a key shuts it (you may still be hammering one)

const GS := preload("res://scripts/game_state.gd")   # for its static helpers
const SC := preload("res://scripts/space_combat.gd")

var _pane: PanelContainer
var _done := Callable()
var _at := 0
var _thumbs := ShipThumbs.new()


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
func open(card: Dictionary, ok := "Carry on", done := Callable()) -> void:
	for c in _pane.get_children():
		_pane.remove_child(c)
		c.queue_free()
	_done = done
	_at = Time.get_ticks_msec()
	var col := VBoxContainer.new()
	col.custom_minimum_size.x = WIDE
	col.add_theme_constant_override("separation", 14)
	_pane.add_child(col)
	var top := VBoxContainer.new()
	top.add_theme_constant_override("separation", 0)
	col.add_child(top)
	top.add_child(UITheme.title(String(card.title), 32, UITheme.GREEN if card.won else UITheme.ACCENT))
	top.add_child(UITheme.label(String(card.sub), 16, UITheme.MUTED))
	col.add_child(_stats(card.stats))
	if not card.rows.is_empty():
		var grid := GridContainer.new()
		grid.columns = 2
		grid.add_theme_constant_override("h_separation", 10)
		grid.add_theme_constant_override("v_separation", 6)
		for r in card.rows:
			var row := _Row.new()
			row.setup(r, _thumbs)
			grid.add_child(row)
		if card.rows.size() > 12:
			var sc := ScrollContainer.new()
			sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
			sc.custom_minimum_size.y = 6.0 * (ROW + 6.0)
			grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			sc.add_child(grid)
			col.add_child(sc)
		else:
			col.add_child(grid)
	if not card.gains.is_empty():
		var got := VBoxContainer.new()
		got.add_theme_constant_override("separation", 5)
		col.add_child(got)
		for g in card.gains:
			var h := HBoxContainer.new()
			h.add_theme_constant_override("separation", 10)
			var pic := UITheme.line_icon(String(g[0]), 20, UITheme.LINE)
			pic.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
			h.add_child(pic)
			var l := UITheme.label(String(g[1]), 16, UITheme.TEXT, true)
			l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			h.add_child(l)
			got.add_child(h)
	if String(card.get("next", "")) != "":
		col.add_child(UITheme.label(String(card.next), 16, UITheme.MUTED, true))
	var b := UITheme.call_to(UITheme.button(ok, close))
	b.custom_minimum_size.y = 46
	col.add_child(b)
	show()
	move_to_front()
	_pane.modulate.a = 0.0
	create_tween().tween_property(_pane, "modulate:a", 1.0, 0.25)


func close() -> void:
	if not visible:
		return
	hide()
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

## r is what battle.gd noted down (Battle.report), read after the campaign has
## settled who lived: {place, won, rounds, foes, foes_left, droids, men: [{t,
## kills, rank}], credits, supplies, intel, freed, what, title, lines, test}
## (what = the mission's name, lines = more to say: [[icon, text]])
static func ground(r: Dictionary) -> Dictionary:
	var fit := 0
	var hurt := 0
	var dead := 0
	var rows := []
	var best := 0
	for m in r.men:
		best = maxi(best, int(m.kills))
	for m in r.men:
		var t: Dictionary = m.t
		var row := {"t": t, "name": String(t.name), "kills": int(m.kills), "status": "Fit", "tone": UITheme.GREEN, "note": "",
			"best": best > 0 and int(m.kills) == best and rows.all(func(o): return not o.best)}
		if m.get("dead", false) or Game.fallen.any(func(f): return is_same(f, t)):
			row.status = "Killed"
			row.tone = UITheme.ACCENT
			dead += 1
		elif t.get("wounded", false) or m.get("down", false):
			row.status = "Wounded"
			row.tone = UITheme.ACCENT
			hurt += 1
		else:
			fit += 1
		if String(t.rank) != String(m.rank):
			row.note = "Now %s" % Game.rank_info(String(t.rank)).n
		rows.append(row)
	var gains := []
	if int(r.get("credits", 0)) > 0:
		gains.append(["credit", "%d credits" % int(r.credits)])
	if int(r.get("supplies", 0)) > 0:
		gains.append(["crate", "%d supplies" % int(r.supplies)])
	if int(r.get("intel", 0)) > 0:
		gains.append(["comm", "Intel on a droid world nearby"])
	for nm in r.get("freed", []):
		gains.append(["person", "%s is free" % nm])
	gains.append_array(r.get("lines", []))
	var next := ""
	if r.get("test", false):
		next = "A test battle. Nothing is kept."
	elif hurt > 0:
		next = "%s to a med bay or an Infirmary." % ("The wounded need to get" if hurt > 1 else "The wounded man needs to get")
	var foe: String = "droids" if r.get("droids", true) else "enemies"
	var sub := String(r.get("what", "")) if String(r.get("what", "")) != "" else "Ground battle"
	if int(r.get("rounds", 0)) > 0:
		sub += ", %d round%s" % [int(r.rounds), "" if int(r.rounds) == 1 else "s"]
	if not r.won and int(r.foes_left) > 0:
		sub += ". %d %s still hold the field" % [int(r.foes_left), foe]
	return {"won": r.won, "title": String(r.get("title", "")) if String(r.get("title", "")) != "" else ("Victory on %s" if r.won else "Beaten on %s") % r.place, "sub": sub,
		"stats": [[int(r.foes), "%s destroyed" % foe.capitalize() if r.get("droids", true) else "Enemies down", UITheme.TEXT],
			[fit, "Fit", UITheme.GREEN if fit > 0 else UITheme.MUTED], [hurt, "Wounded", UITheme.ACCENT if hurt > 0 else UITheme.MUTED],
			[dead, "Killed", UITheme.ACCENT if dead > 0 else UITheme.MUTED]],
		"rows": rows, "gains": gains, "next": next}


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
			lost += 1
		elif u.get("crippled", false) or u.get("disabled", false):
			row.status = "Crippled"
			row.tone = UITheme.ACCENT
		elif u.gone:
			row.status = "Pulled out"
			row.tone = UITheme.MUTED
		if String(result.get("award", "")) == String(u.name):
			row.best = true
			row.note = "Ship of the battle"
		rows.append(row)
	var gains := []
	var pay: Array = result.get("salvage", [0, 0])
	if int(pay[0]) > 0 or int(pay[1]) > 0:
		gains.append(["wrench", "Salvage: %d credits and %d supplies" % [int(pay[0]), int(pay[1])]])
	for l in result.get("lines", []):
		if not String(l).begins_with("Ship of the battle"):
			gains.append(["star", String(l)])
	var next := ""
	if b.get("test", false):
		next = "A test battle. Nothing is kept."
	elif b.kind == "siege":
		next = "The sky is ours. Now land your troops." if result.won else "The survivors are falling back for repairs."
	elif b.kind == "defence":
		next = "They're running." if result.won else "Their troops are landing."
	var place := String(b.label).trim_prefix("Test · ")
	return {"won": result.won, "title": ("Space battle won over %s" if result.won else "Space battle lost over %s") % place if b.kind != "pirate" else ("Pirates driven off" if result.won else "The pirates won"),
		"sub": "Fought for %s" % GS.duration_text(maxf(60.0, float(b.last) - float(b.started))),
		"stats": [[beaten, "Ships beaten", UITheme.TEXT], [lost, "Ships lost", UITheme.ACCENT if lost > 0 else UITheme.MUTED],
			[shot, "Fighters shot down", UITheme.TEXT], [craft, "Fighters lost", UITheme.ACCENT if craft > 0 else UITheme.MUTED]],
		"rows": rows, "gains": gains, "next": next}


## One man or ship.
class _Row extends Control:
	var r := {}
	var _pic: TextureRect
	var _thumbs: ShipThumbs
	var _aim := UITheme.line_tex("aim")      # (held here, or it's gone before it is painted)

	func setup(row: Dictionary, thumbs: ShipThumbs) -> void:
		r = row
		custom_minimum_size = Vector2((WIDE - 10.0) * 0.5, ROW)
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		var out: bool = r.status in ["Killed", "Lost"]
		if r.has("t"):
			_pic = HoloHeads.bust(r.t, 44, HoloHeads.DOWN if out else (HoloHeads.HURT if r.status == "Wounded" else HoloHeads.BLUE))
			_pic.position = Vector2(6, 3)
			_pic.size = Vector2(44, 44)
		else:
			_pic = TextureRect.new()
			_pic.texture = thumbs.holo(String(r.ship))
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
