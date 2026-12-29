class_name UnitTags
extends Control
## What floats over the men and the droids in a ground battle: health marks,
## what state they're in, and your odds over every droid the picked clone can
## hit (amber = the one under the mouse or lined up). While a shot is lined up
## only the target is marked, with amber brackets and a line to the numbers.

const SHIELD := Color("8fd8ff")      # a droideka's bubble, over its health

var battle: Node
var odds := {}                # uid -> "78%"
var tops := {}                # uid -> how high his tags reach on the screen (KillTalk sits on them)
var _star := UITheme.line_tex("star")     # over the man who leads
var from := Vector2.ZERO      # where the line to the target starts (the aim pane's edge); ZERO = no line


func _init() -> void:
	UITheme.fill(self)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(delta: float) -> void:
	if battle != null and battle.radio != null:
		battle.radio.said += delta
	if is_visible_in_tree():
		queue_redraw()


## [where his head's tag goes, where his feet are] on the screen, or [].
func _spots(u: Dictionary) -> Array:
	var v: Dictionary = battle.view._units.get(u.t.uid, {})
	if v.is_empty() or not (v.label as Node3D).is_visible_in_tree():
		return []
	var cam: Camera3D = battle.view.camera
	var at: Vector3 = (v.node as Node3D).global_position
	if cam.is_position_behind(at) or cam.is_position_behind(at + Vector3.UP):
		return []
	return [battle.view.unit_screen_pos(u), cam.unproject_position(at)]


func _draw() -> void:
	if battle == null or battle.view == null or battle.view.landing():
		return
	tops.clear()
	var aiming: bool = battle.view.aim.picking()
	var hover: Dictionary = battle.unit_at(battle.hover_cell)
	if not aiming:
		_dark()
		if battle.cut_at > 0 and battle.mode == "move":
			var at: Vector3 = battle.view.cell_pos(battle.hover_cell) + Vector3(0, 0.3, 0)
			if not battle.view.camera.is_position_behind(at):
				_text(battle.view.camera.unproject_position(at) + Vector2(0, 34), "In sword range", 14, UITheme.ACCENT)
		_ground()
	for u in battle.units:
		if int(u.hp) <= 0:
			if u.has("down"):
				_down(u)
			continue
		var on: bool = is_same(u, battle.target)
		if aiming and not on:
			continue
		var s := _spots(u)
		if s.is_empty():
			continue
		var head: Vector2 = s[0]
		if not Rect2(Vector2(-300, -300), size + Vector2(600, 600)).has_point(head):
			continue
		var foe: bool = u.side != Game.REPUBLIC
		if on and battle.mode in ["shoot", "util"]:
			_brackets(head, s[1], foe)
		if aiming:
			continue
		var y := head.y
		_health(Vector2(head.x, y), u, foe)
		if battle.chain.leads(u):
			var wide := clampf(int(u.max_hp) * 9.0, 38.0, 72.0)
			draw_circle(Vector2(head.x - wide * 0.5 - 9.0, y), 8.5, Color(0.01, 0.07, 0.13, 0.8))
			draw_texture_rect(_star, Rect2(head.x - wide * 0.5 - 16.0, y - 7.0, 14, 14), false, UITheme.TEXT)
		y -= 7.0
		if u.has("bubble_max"):
			var w := int(u.bubble_max) * 11.0
			HealthBar.paint(self, Rect2(head.x - w * 0.5, y - 9.0, w, 8.0), int(u.bubble), int(u.bubble_max), SHIELD)
			y -= 10.0
		var over := is_same(u, hover)
		if battle.radio != null and battle.radio.carries(u):
			y = _radio(Vector2(head.x, y), u, over)
		if odds.has(u.t.uid):
			_chip(Vector2(head.x, y - 11.0), odds[u.t.uid], on or over, 16)
			y -= 27.0
		var words := _words(u, over)
		for i in words.size():
			var line: Array = words[words.size() - 1 - i]
			_text(Vector2(head.x, y - 3.0), line[0], line[1], line[2])
			y -= 18.0
		tops[u.t.uid] = y
	if not aiming:
		_says()


## Round trenches: what it costs him to go where you point, and what the ground
## there does for him (Battle._tile_says).
func _ground() -> void:
	var at: Vector3 = battle.view.cell_pos(battle.hover_cell) + Vector3(0, 0.3, 0)
	if battle.tile_says.is_empty() or battle.view.camera.is_position_behind(at):
		return
	var p: Vector2 = battle.view.camera.unproject_position(at) + Vector2(0, 52 if battle.noticed_by > 0 else 34)
	for line in battle.tile_says:
		_text(p, line, 13, UITheme.TEXT)
		p.y += 18.0


## What nobody sees any more, or has only heard: said when you point at it.
func _dark() -> void:
	var eyes: SightView = battle.view.eyes
	if eyes == null or battle.sight == null:
		return
	var cam: Camera3D = battle.view.camera
	for id in eyes.ghosts:
		var g: Dictionary = eyes.ghosts[id]
		if g.cell != battle.hover_cell:
			continue
		var at: Vector3 = g.at + Vector3(0, 2.2, 0)
		if not cam.is_position_behind(at):
			var ago: int = int(battle.round_no) - int(g.round)
			_text(cam.unproject_position(at), "Last seen here" if ago <= 0 else "Last seen: %d turn%s ago" % [ago, "" if ago == 1 else "s"], 14, UITheme.ACCENT)
	if battle.noticed_by > 0 and battle.mode == "move":
		var at: Vector3 = battle.view.cell_pos(battle.hover_cell) + Vector3(0, 0.3, 0)
		if not cam.is_position_behind(at):
			_text(cam.unproject_position(at) + Vector2(0, 34), "Droids will notice", 14, UITheme.ACCENT)
	for n in battle.sight.noises:
		var at: Vector3 = battle.view.cell_pos(n.cell) + Vector3(0, 0.5, 0)
		if not cam.is_position_behind(at):
			_text(cam.unproject_position(at), "Movement", 13, UITheme.ACCENT)


## Your odds of hitting every droid in sight, worked out when something
## changes, not every frame.
func work_out(show: bool) -> void:
	odds.clear()
	var me: Dictionary = battle.selected
	var wpn := ""
	if battle.mode == "util":
		wpn = String(me.get("util", ""))
		show = show and wpn in ["pistol", "stun", "double", "headshot", "fan"]
	if not show or int(me.get("ap", 0)) <= 0 or not battle.mode in ["move", "shoot", "util"]:
		return
	for u in battle.alive(Game.CIS):
		if battle.in_sight(u):
			var info: Dictionary = battle.shot_info(me, u, Vector2i(-99, -99), false, wpn)
			if info.ok:
				odds[u.t.uid] = "%d%%" % int(info.hit)


## [[text, size, colour]]: his name when you point at him, and his state.
func _words(u: Dictionary, over: bool) -> Array:
	var out := []
	var foe: bool = u.side != Game.REPUBLIC
	if over:
		var rank: String = Ranks.named(RankRules.step(u.t)) if not u.t.get("droid", false) and not Ranks.OTHERS.has(String(u.t.name)) else ""
		out.append(["%s%s" % [u.t.name, ", " + rank if rank != "" and foe == false else ""], 15, Color("ffd9d2") if foe else UITheme.TEXT])
		if battle.chain.leads(u):
			out.append(["Leads" if not BattleCommand.steadies(u.t) else "Commander: +%d aim, %d tiles" % [BattleCommand.STEADY, int(BattleCommand.NEAR)], 13, UITheme.LINE])
		out.append(["Aim %d  Move %d" % [int(u.aim), int(u.move)] + ("  Sees %d" % int(battle.sight.reach(u)) if battle.sight != null and not foe else ""), 12, UITheme.MUTED])
		if foe and u.has("kind"):
			if u.has("holds"):
				out.append(["Holds the door", 12, UITheme.MUTED])
			for line in String(DroidKinds.KINDS[u.kind].tip).trim_suffix(".").split(". "):
				out.append([line, 12, UITheme.MUTED])
	elif u.get("vip", false) or u.get("thing", false) or u.get("aground", false):
		# Who you came for, or what you have to keep standing: always named.
		out.append([String(u.t.name), 15, UITheme.GOLD if not foe else UITheme.ACCENT])
	elif u.label == "★":
		out.append([String(u.t.name), 14, UITheme.ACCENT])
	if foe and u.get("idle", false):
		out.append(["Hasn't seen you", 13, UITheme.MUTED])
	var st := String(battle._status_text(u)).trim_prefix(" · ")
	if st != "":
		out.append([st.left(1).to_upper() + st.substr(1), 13, UITheme.GOLD if not foe else UITheme.ACCENT])
	return out


func _health(at: Vector2, u: Dictionary, foe: bool) -> void:
	var most := int(u.max_hp)
	var w := clampf(most * 9.0, 38.0, 72.0)
	var col := UITheme.ACCENT if foe else HealthBar.tone(int(u.hp), most)
	if not foe and not battle.can_act(u) and battle.player_turn:
		col = Color(col, 0.55)
	HealthBar.paint(self, Rect2(at.x - w * 0.5, at.y - 5.0, w, 9.0), int(u.hp), most, col)


## The droid with the radio: that it has one, how long its call still takes,
## and what it says into it. Returns where the next line goes.
func _radio(at: Vector2, _u: Dictionary, over: bool) -> float:
	var r: DroidRadio = battle.radio
	if r.on_air():
		_chip(at - Vector2(0, 12), r.word(), false, 15, UITheme.ACCENT)
		return at.y - 29.0
	if not over:
		_text(at - Vector2(0, 4), "Radio", 13, UITheme.ACCENT)
		return at.y - 20.0
	return at.y


## What a droid says into its radio, letter by letter, for as long as it takes to read.
func _says() -> void:
	var r: DroidRadio = battle.radio
	if r == null or r.says == "" or r.who.is_empty():
		return
	var t := r.said - 0.35
	var stay := r.says.length() * 0.035 + 1.6
	if t < 0.0 or t > stay:
		return
	var s := _spots(r.who)
	if s.is_empty():
		return
	var text := r.says.left(int(t / 0.035) + 1)
	var f := UITheme.font(600)
	var w := f.get_string_size(r.says, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x + 24.0
	var box := Rect2(clampf(s[0].x - w * 0.5, 8.0, maxf(8.0, size.x - w - 8.0)), maxf(8.0, s[0].y - 86.0), w, 32.0)
	var fade := minf(1.0, (stay - t) / 0.3)
	var sb := UITheme.box(Color(UITheme.PANEL, 0.94 * fade), Color(UITheme.ACCENT, fade), 7)
	sb.set_border_width_all(1)
	draw_style_box(sb, box)
	draw_string(f, Vector2(box.position.x + 12.0, box.end.y - 10.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(UITheme.TEXT, fade))


## One of yours on the ground: how long he has, or that he's safe.
func _down(u: Dictionary) -> void:
	var d: Dictionary = u.down
	var v: Dictionary = battle.view._units.get(u.t.uid, {})
	if v.is_empty() or not v.get("lying", false) or String(d.out) in ["dead", "lifted"] or battle.view.aim.picking():
		return
	var s := _spots(u)
	if s.is_empty():
		return
	var at := Vector2(s[1].x, lerpf(s[0].y, s[1].y, 0.55))
	if String(d.out) == "wounded":
		_text(at, "Wounded", 14, UITheme.MUTED)
	elif d.stable:
		_text(at, "Stable", 15, UITheme.GREEN)
	else:
		var last: bool = int(d.turns) <= 1
		_chip(at - Vector2(0, 8), "Bleeding, last turn" if last else "Bleeding, %d turns" % int(d.turns), false, 15, UITheme.ACCENT)


func _chip(at: Vector2, text: String, hot: bool, fs: int, edge := UITheme.LINE) -> void:
	var f := UITheme.font(700)
	var w := f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + 14.0
	var r := Rect2(at - Vector2(w, fs + 8.0) * 0.5, Vector2(w, fs + 8.0))
	var sb := UITheme.box(Color(UITheme.PANEL, 0.92), UITheme.GOLD if hot else edge, 6)
	sb.set_border_width_all(2)
	draw_style_box(sb, r)
	draw_string(f, Vector2(r.position.x, r.end.y - 6.5), text, HORIZONTAL_ALIGNMENT_CENTER, w, fs, UITheme.AMBER_TEXT if hot else UITheme.TEXT)


func _text(at: Vector2, text: String, fs: int, col: Color) -> void:
	var f := UITheme.font(600)
	var w := f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var p := at - Vector2(w * 0.5, 0)
	draw_style_box(UITheme.box(Color(0.01, 0.07, 0.13, 0.66), Color.TRANSPARENT, 5), Rect2(p.x - 6.0, p.y - fs + 0.5, w + 12.0, fs + 4.0))
	draw_string(f, p, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)


func _brackets(head: Vector2, feet: Vector2, foe: bool) -> void:
	var tall := maxf(feet.y - head.y, 40.0)
	var r := Rect2(head.x - tall * 0.3, head.y, tall * 0.6, tall * 1.04)
	var col := UITheme.GOLD if foe else UITheme.GREEN
	var arm := clampf(tall * 0.16, 9.0, 34.0)
	for c in [[r.position, 1, 1], [Vector2(r.end.x, r.position.y), -1, 1], [r.end, -1, -1], [Vector2(r.position.x, r.end.y), 1, -1]]:
		var p: Vector2 = c[0]
		draw_polyline(PackedVector2Array([p + Vector2(arm * c[1], 0), p, p + Vector2(0, arm * c[2])]), col, 2.5)
	if from != Vector2.ZERO and r.position.x > from.x + 24.0:
		var to := Vector2(r.position.x - 6.0, r.position.y + r.size.y * 0.4)
		draw_line(from, to, col, 1.5, true)
		draw_circle(to, 3.5, col, true, -1.0, true)
