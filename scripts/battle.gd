extends Control
## XCOM-style grid battle, shown as a tactical holo-display.
##
## Each soldier has 2 action points: moving costs 1, shooting ends the turn.
## Crates give half cover, walls give full cover and block line of sight.
## Click your trooper, then click a blue tile to move or a droid to shoot.

signal finished(planet_id: String, survivors: Dictionary, winner: String)

const COLS := 14
const ROWS := 9
const TILE := 60
const ORIGIN := Vector2(30, 80)
const MAX_DEPLOY := 8
const FLOOR := 0
const CRATE := 1
const WALL := 2

var planet_id := ""
var grid: Array = []          # grid[x][y] -> FLOOR/CRATE/WALL
var units: Array = []         # Array of Dictionary
var reserves := {}            # army id -> troopers that didn't deploy
var selected := {}
var hover_cell := Vector2i(-1, -1)
var player_turn := true
var busy := false
var round_no := 1
var _fx: Array = []           # shot lines and floating text
var _log_lines: Array = []

var _title: Label
var _info: RichTextLabel
var _log: RichTextLabel
var _end_btn: Button
var _heal_btn: Button
var _auto_btn: Button


func _ready() -> void:
	UITheme.fill(self)
	theme = UITheme.build()
	_build_ui()


# ================================================================ setup

func start(pid: String) -> void:
	planet_id = pid
	units.clear()
	reserves.clear()
	selected = {}
	_fx.clear()
	_log_lines.clear()
	round_no = 1
	player_turn = true
	busy = false
	_make_map()
	_deploy(Game.REPUBLIC)
	_deploy(Game.CIS)
	_title.text = "Battle of %s" % Game.planets[pid].name
	_log_msg("Troops on the ground at %s. Your move, Commander." % Game.planets[pid].name)
	show()
	_refresh_ui()


func _make_map() -> void:
	grid = []
	for x in COLS:
		var col := []
		col.resize(ROWS)
		col.fill(FLOOR)
		grid.append(col)
	# Keep the two deploy zones (2 columns each side) clear.
	for i in 16:
		var c := Vector2i(2 + randi() % (COLS - 4), randi() % ROWS)
		grid[c.x][c.y] = CRATE
	for i in 3:
		var c := Vector2i(3 + randi() % (COLS - 6), randi() % (ROWS - 2))
		var vertical := randi() % 2 == 0
		for k in 2 + randi() % 2:
			var w := c + (Vector2i(0, k) if vertical else Vector2i(k, 0))
			if w.x < COLS - 2 and w.y < ROWS:
				grid[w.x][w.y] = WALL


func _deploy(faction: String) -> void:
	var pool := []
	for a in Game.armies_at(planet_id, faction):
		reserves[a.id] = []
		for s in a.squads:
			for t in s.troopers:
				pool.append({"t": t, "army": a.id})
	# Officers first, the rest stay in reserve (and survive the battle).
	pool.sort_custom(func(x, y): return Game.rank_order(x.t.rank) < Game.rank_order(y.t.rank))
	var cells := []
	var xs := [0, 1] if faction == Game.REPUBLIC else [COLS - 1, COLS - 2]
	for x in xs:
		for y in ROWS:
			cells.append(Vector2i(x, y))
	cells.shuffle()
	for i in pool.size():
		if i >= MAX_DEPLOY or i >= cells.size():
			reserves[pool[i].army].append(pool[i].t)
			continue
		units.append(_make_unit(pool[i].t, pool[i].army, faction, cells[i]))


func _make_unit(t: Dictionary, army_id: int, faction: String, cell: Vector2i) -> Dictionary:
	var r := Game.rank_info(t.rank)
	var droid: bool = t.get("droid", false)
	var u := {
		"t": t, "army": army_id, "side": faction, "cell": cell,
		"hp": (3 if droid else 5) + r.hp,
		"aim": (55 if droid else 65) + r.bonus,
		"move": 4 if droid else 5,
		"range": 9,
		"dmg": 2,
		"ap": 2,
		"label": r.short,
		"color": Color(r.c),
	}
	match t.get("role", ""):
		"Sniper":
			u.aim += 12
			u.range = 13
		"Recon", "BARC Trooper":
			u.move += 2
		"ARC Trooper", "Commando":
			u.hp += 2
			u.aim += 5
		"Ordnance Specialist":
			u.dmg += 1
	if t.rank.begins_with("jedi"):
		u.move += 1
	u.max_hp = u.hp
	return u


# ================================================================ rules

func unit_at(c: Vector2i) -> Dictionary:
	for u in units:
		if u.cell == c and u.hp > 0:
			return u
	return {}


func alive(side: String) -> Array:
	return units.filter(func(u): return u.side == side and u.hp > 0)


func in_bounds(c: Vector2i) -> bool:
	return c.x >= 0 and c.y >= 0 and c.x < COLS and c.y < ROWS


func walkable(c: Vector2i) -> bool:
	return in_bounds(c) and grid[c.x][c.y] == FLOOR and unit_at(c).is_empty()


## Tiles a unit can reach this action (breadth-first search).
func reachable(u: Dictionary) -> Dictionary:
	var dist := {u.cell: 0}
	var queue := [u.cell]
	while not queue.is_empty():
		var c: Vector2i = queue.pop_front()
		for d in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var n: Vector2i = c + d
			if dist.has(n) or not walkable(n) or dist[c] + 1 > u.move:
				continue
			dist[n] = dist[c] + 1
			queue.append(n)
	dist.erase(u.cell)
	return dist


func line_of_sight(a: Vector2i, b: Vector2i) -> bool:
	var steps: int = max(abs(b.x - a.x), abs(b.y - a.y)) * 3
	for i in range(1, steps):
		var p := Vector2(a).lerp(Vector2(b), float(i) / steps)
		var c := Vector2i(roundi(p.x), roundi(p.y))
		if c != a and c != b and grid[c.x][c.y] == WALL:
			return false
	return true


## Cover the target gets against a shot from 'from': 0, 20 (crate) or 40 (wall).
func cover(target: Vector2i, from: Vector2i) -> int:
	var best := 0
	var dir := Vector2(from - target).normalized()
	for d in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
		var n: Vector2i = target + d
		if not in_bounds(n) or grid[n.x][n.y] == FLOOR:
			continue
		if Vector2(d).dot(dir) > 0.3:
			best = max(best, 40 if grid[n.x][n.y] == WALL else 20)
	return best


func hit_chance(u: Dictionary, target: Dictionary) -> int:
	var dist := Vector2(u.cell).distance_to(Vector2(target.cell))
	if dist > u.range or not line_of_sight(u.cell, target.cell):
		return 0
	var c: int = u.aim - int(dist * 2.0) - cover(target.cell, u.cell)
	if dist <= 1.5:
		c += 15  # point blank
	return clampi(c, 5, 95)


func move_unit(u: Dictionary, c: Vector2i) -> void:
	_fx.append({"kind": "trail", "a": _center(u.cell), "b": _center(c), "t": 0.4})
	u.cell = c
	u.ap -= 1


func shoot(u: Dictionary, target: Dictionary) -> void:
	var chance := hit_chance(u, target)
	u.ap = 0
	var who: String = u.t.name
	var col := Color("ff6060") if u.side == Game.CIS else Color("6fd3ff")
	if randi() % 100 < chance:
		var dmg: int = u.dmg + randi() % 2
		target.hp -= dmg
		_fx.append({"kind": "shot", "a": _center(u.cell), "b": _center(target.cell), "t": 0.35, "c": col})
		_fx.append({"kind": "text", "p": _center(target.cell), "text": "-%d" % dmg, "t": 1.0, "c": Color("ff8080")})
		if target.hp <= 0:
			_log_msg("%s drops %s! (%d%%)" % [who, target.t.name, chance])
		else:
			_log_msg("%s hits %s for %d. (%d%%)" % [who, target.t.name, dmg, chance])
	else:
		var miss := _center(target.cell) + Vector2(randf_range(-30, 30), randf_range(-30, 30))
		_fx.append({"kind": "shot", "a": _center(u.cell), "b": miss, "t": 0.35, "c": col})
		_fx.append({"kind": "text", "p": _center(target.cell), "text": "Miss", "t": 1.0, "c": Color("c8d2e0")})
		_log_msg("%s misses %s. (%d%%)" % [who, target.t.name, chance])


func heal(u: Dictionary, target: Dictionary) -> void:
	target.hp = min(target.max_hp, target.hp + 3)
	u.ap = 0
	_fx.append({"kind": "text", "p": _center(target.cell), "text": "+3", "t": 1.0, "c": Color("6fd36f")})
	_log_msg("%s patches up %s." % [u.t.name, target.t.name])


# ================================================================ AI (droids, and auto-resolve)

## One unit's whole turn: shoot if the odds are fair, otherwise advance to cover.
func ai_act(u: Dictionary) -> void:
	var foes := alive(Game.REPUBLIC if u.side == Game.CIS else Game.CIS)
	if foes.is_empty():
		return
	var best := _best_target(u, foes)
	if best.chance >= 45:
		shoot(u, best.target)
		return
	# Move to the reachable tile that gives the best shot, with cover, closer in.
	var options := reachable(u)
	var best_cell: Vector2i = u.cell
	var best_score := -INF
	for c in options:
		var old: Vector2i = u.cell
		u.cell = c
		var shot := _best_target(u, foes)
		u.cell = old
		var near := INF
		for f in foes:
			near = min(near, Vector2(c).distance_to(Vector2(f.cell)))
		var cov := 0
		for f in foes:
			cov = max(cov, cover(c, f.cell))
		var score: float = shot.chance + cov * 0.6 - near * 2.0
		if score > best_score:
			best_score = score
			best_cell = c
	if best_cell != u.cell:
		move_unit(u, best_cell)
	var after := _best_target(u, foes)
	if after.chance > 0:
		shoot(u, after.target)
	else:
		u.ap = 0


func _best_target(u: Dictionary, foes: Array) -> Dictionary:
	var out := {"chance": 0, "target": {}}
	for f in foes:
		var c := hit_chance(u, f)
		# Prefer finishing off wounded enemies.
		if c > 0 and c + (20 if f.hp <= u.dmg else 0) > out.chance:
			out = {"chance": c, "target": f}
	return out


func _enemy_turn() -> void:
	player_turn = false
	busy = true
	selected = {}
	_refresh_ui()
	for u in alive(Game.CIS):
		u.ap = 2
	for u in alive(Game.CIS):
		if _check_end():
			return
		if u.hp <= 0:
			continue
		ai_act(u)
		queue_redraw()
		await get_tree().create_timer(0.45).timeout
		if not is_inside_tree() or not visible:
			return
	round_no += 1
	for u in alive(Game.REPUBLIC):
		u.ap = 2
	player_turn = true
	busy = false
	if not _check_end():
		_log_msg("Round %d. Your move." % round_no)
	_refresh_ui()


## Let the troopers fight it out on their own, instantly.
func auto_resolve() -> void:
	busy = true
	for i in 60:
		for side in [Game.REPUBLIC, Game.CIS]:
			for u in alive(side):
				u.ap = 2
			for u in alive(side):
				if u.hp > 0:
					ai_act(u)
		if alive(Game.REPUBLIC).is_empty() or alive(Game.CIS).is_empty():
			break
	_check_end(true)


func _check_end(force: bool = false) -> bool:
	var rep := alive(Game.REPUBLIC)
	var cis := alive(Game.CIS)
	var both := not rep.is_empty() and not cis.is_empty()
	if both and not force:
		return false
	var winner := Game.REPUBLIC if cis.is_empty() else Game.CIS
	# A stalemate counts as the defender holding.
	if both:
		winner = Game.REPUBLIC if Game.planets[planet_id].owner == Game.REPUBLIC else Game.CIS
	var survivors := {}
	for k in reserves:
		survivors[k] = reserves[k].duplicate()
	for u in units:
		if u.hp > 0:
			if not survivors.has(u.army):
				survivors[u.army] = []
			survivors[u.army].append(u.t)
	busy = true
	hide()
	finished.emit(planet_id, survivors, winner)
	return true


# ================================================================ input

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var c := _cell_at(event.position)
		if c != hover_cell:
			hover_cell = c
			_refresh_ui()
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_RIGHT:
			selected = {}
			_refresh_ui()
		elif event.button_index == MOUSE_BUTTON_LEFT:
			_click(_cell_at(event.position))


func _click(c: Vector2i) -> void:
	if busy or not player_turn or not in_bounds(c):
		return
	var u := unit_at(c)
	if not u.is_empty() and u.side == Game.REPUBLIC:
		selected = u
	elif not selected.is_empty() and selected.ap > 0:
		if not u.is_empty() and u.side == Game.CIS:
			if hit_chance(selected, u) > 0:
				shoot(selected, u)
		elif reachable(selected).has(c):
			move_unit(selected, c)
		_after_action()
	_refresh_ui()


func _after_action() -> void:
	if _check_end():
		return
	if not selected.is_empty() and selected.ap <= 0:
		selected = {}
		# Hand over to the next trooper who can still act.
		for u in alive(Game.REPUBLIC):
			if u.ap > 0:
				selected = u
				break
	if alive(Game.REPUBLIC).all(func(u): return u.ap <= 0):
		_enemy_turn()


func _on_heal() -> void:
	if selected.is_empty() or selected.ap <= 0:
		return
	var best := {}
	for u in alive(Game.REPUBLIC):
		if u.hp < u.max_hp and Vector2(u.cell).distance_to(Vector2(selected.cell)) <= 1.5:
			if best.is_empty() or u.hp < best.hp:
				best = u
	if best.is_empty():
		_log_msg("Nobody nearby needs patching up.")
		return
	heal(selected, best)
	_after_action()
	_refresh_ui()


func _unhandled_key_input(event: InputEvent) -> void:
	if not visible or not event.pressed:
		return
	if event is InputEventKey and event.keycode == KEY_TAB and player_turn and not busy:
		var mine := alive(Game.REPUBLIC).filter(func(u): return u.ap > 0)
		if not mine.is_empty():
			var i := mine.find(selected)
			selected = mine[(i + 1) % mine.size()]
			_refresh_ui()
		get_viewport().set_input_as_handled()


func _cell_at(p: Vector2) -> Vector2i:
	var c := (p - ORIGIN) / TILE
	return Vector2i(floori(c.x), floori(c.y))


func _center(c: Vector2i) -> Vector2:
	return ORIGIN + Vector2(c) * TILE + Vector2(TILE, TILE) / 2


# ================================================================ drawing

func _process(delta: float) -> void:
	if not visible:
		return
	for f in _fx:
		f.t -= delta
	_fx = _fx.filter(func(f): return f.t > 0)
	queue_redraw()


func _draw() -> void:
	var font := ThemeDB.fallback_font
	var holo := Color(0.35, 0.75, 1.0)
	draw_rect(Rect2(Vector2.ZERO, size), Color("05080e"))
	var board := Rect2(ORIGIN, Vector2(COLS, ROWS) * TILE)
	draw_rect(board.grow(6), Color(holo, 0.05))
	draw_rect(board.grow(6), Color(holo, 0.5), false, 1.5)

	var moves := {}
	if player_turn and not selected.is_empty() and selected.ap > 0:
		moves = reachable(selected)

	for x in COLS:
		for y in ROWS:
			var c := Vector2i(x, y)
			var r := Rect2(ORIGIN + Vector2(c) * TILE, Vector2(TILE, TILE)).grow(-1)
			var t: int = grid[x][y]
			if t == WALL:
				draw_rect(r, Color(holo, 0.45))
				draw_rect(r, holo, false, 2.0)
			elif t == CRATE:
				draw_rect(r.grow(-10), Color(holo, 0.22))
				draw_rect(r.grow(-10), Color(holo, 0.8), false, 1.5)
			else:
				draw_rect(r, Color(holo, 0.035))
				if moves.has(c):
					draw_rect(r, Color(holo, 0.20))
			if c == hover_cell:
				draw_rect(r, Color(1, 1, 1, 0.6), false, 1.5)

	for u in units:
		if u.hp > 0:
			_draw_unit(u, font)

	# Hit chance preview
	if player_turn and not selected.is_empty() and selected.ap > 0:
		var target := unit_at(hover_cell)
		if not target.is_empty() and target.side == Game.CIS:
			var ch := hit_chance(selected, target)
			var text := "%d%%" % ch if ch > 0 else "No shot"
			var p := _center(hover_cell) + Vector2(-20, -TILE * 0.62)
			draw_line(_center(selected.cell), _center(hover_cell), Color(1, 0.4, 0.4, 0.5), 1.5)
			draw_string(font, p, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, UITheme.GOLD)

	for f in _fx:
		match f.kind:
			"shot":
				draw_line(f.a, f.b, Color(f.c, f.t * 3.0), 3.0)
			"trail":
				draw_line(f.a, f.b, Color(holo, f.t), 2.0)
			"text":
				var p: Vector2 = f.p + Vector2(-14, -20 - (1.0 - f.t) * 26)
				draw_string(font, p, f.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(f.c, f.t))


func _draw_unit(u: Dictionary, font: Font) -> void:
	var c := _center(u.cell)
	var side_col: Color = Game.FACTION_COLOR[u.side]
	var droid: bool = u.t.get("droid", false)
	if is_same(u, selected):
		draw_arc(c, TILE * 0.44, 0, TAU, 32, UITheme.GOLD, 3.0)
	if droid:
		var pts := PackedVector2Array([c + Vector2(0, -20), c + Vector2(17, 14), c + Vector2(-17, 14)])
		draw_colored_polygon(pts, Color("b98a4b"))
		draw_polyline(pts + PackedVector2Array([pts[0]]), side_col, 2.0)
	else:
		draw_circle(c, 18, Color("e8ecf2"))
		draw_arc(c, 18, 0, TAU, 24, side_col, 3.0)
		draw_rect(Rect2(c + Vector2(-9, -4), Vector2(18, 4)), Color("0b0f17"))
		draw_rect(Rect2(c + Vector2(-2, -4), Vector2(4, 10)), Color("0b0f17"))
	# Rank tag (Privates get none, like in the tracker)
	if u.label != "":
		var w := font.get_string_size(u.label, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x + 8
		var tag := Rect2(c + Vector2(-w / 2, -TILE / 2 + 1), Vector2(w, 14))
		draw_rect(tag, Color("0b0f17"))
		draw_rect(tag, u.color, false, 1.0)
		draw_string(font, tag.position + Vector2(4, 11), u.label, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, u.color)
	# Health pips
	var pip_w := 5.0
	var total_w: float = u.max_hp * (pip_w + 1)
	for i in u.max_hp:
		var p := c + Vector2(-total_w / 2 + i * (pip_w + 1), TILE / 2 - 9)
		draw_rect(Rect2(p, Vector2(pip_w, 4)), Color("43b05c") if i < u.hp else Color("2a3850"))
	# Faded when out of actions
	if u.side == Game.REPUBLIC and u.ap <= 0 and player_turn:
		draw_circle(c, 20, Color(0, 0, 0, 0.45))


# ================================================================ UI

func _build_ui() -> void:
	_title = UITheme.label("", 24, UITheme.GOLD)
	_title.position = Vector2(30, 24)
	_title.size = Vector2(800, 36)
	add_child(_title)

	var side := PanelContainer.new()
	side.anchor_left = 1
	side.anchor_right = 1
	side.anchor_bottom = 1
	side.offset_left = -400
	side.offset_right = -14
	side.offset_top = 70
	side.offset_bottom = -14
	add_child(side)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	side.add_child(col)
	_info = RichTextLabel.new()
	_info.bbcode_enabled = true
	_info.fit_content = true
	_info.custom_minimum_size = Vector2(0, 150)
	col.add_child(_info)
	var buttons := HBoxContainer.new()
	col.add_child(buttons)
	_heal_btn = UITheme.button("Heal ✚", _on_heal)
	buttons.add_child(_heal_btn)
	_end_btn = UITheme.button("End turn", func():
		if player_turn and not busy:
			_enemy_turn())
	buttons.add_child(_end_btn)
	_auto_btn = UITheme.button("Auto-resolve", func():
		if not busy:
			auto_resolve())
	buttons.add_child(_auto_btn)
	_log = RichTextLabel.new()
	_log.bbcode_enabled = true
	_log.scroll_following = true
	_log.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_log.add_theme_font_size_override("normal_font_size", 13)
	col.add_child(_log)
	var help := UITheme.label("Click a trooper, then a blue tile to move or a droid to shoot. Tab = next trooper, right-click = deselect.", 12, UITheme.MUTED, true)
	col.add_child(help)


func _log_msg(text: String) -> void:
	_log_lines.append(text)
	if _log_lines.size() > 60:
		_log_lines.pop_front()
	if _log:
		_log.text = "\n".join(_log_lines)


func _refresh_ui() -> void:
	if _info == null:
		return
	var lines := ["[b]Round %d[/b] · %s" % [round_no, "Your turn" if player_turn else "[color=#ff6060]Droids moving…[/color]"]]
	lines.append("Clones %d  ·  Droids %d" % [alive(Game.REPUBLIC).size(), alive(Game.CIS).size()])
	var show_u := selected
	var h := unit_at(hover_cell)
	if not h.is_empty():
		show_u = h
	if not show_u.is_empty():
		var r := Game.rank_info(show_u.t.rank)
		lines.append("")
		lines.append("[b]%s[/b]  [color=#%s]%s[/color]" % [show_u.t.name, r.c, r.n if not show_u.t.get("droid", false) else ""])
		if show_u.t.get("role", "") != "":
			lines.append("[color=#8796ab]%s[/color]" % show_u.t.role)
		lines.append("HP %d/%d · Aim %d · Move %d · AP %d" % [show_u.hp, show_u.max_hp, show_u.aim, show_u.move, show_u.ap])
	_info.text = "\n".join(lines)
	var can_act := player_turn and not busy
	_end_btn.disabled = not can_act
	_auto_btn.disabled = busy
	_heal_btn.visible = not selected.is_empty() and selected.t.get("role", "") == "Medic"
	_heal_btn.disabled = not can_act or selected.is_empty() or selected.ap <= 0
	queue_redraw()
