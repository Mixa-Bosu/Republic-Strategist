class_name UnitTags
extends Control
## What floats over the men and the droids in a ground battle: health marks,
## what state they're in, and your odds over every droid the picked clone can
## hit (amber = the one under the mouse or lined up). While a shot is lined up
## only the target is marked, with amber brackets and a line to the numbers.

const SHIELD := Color("8fd8ff")      # a droideka's bubble, over its health
const HIT_SHOWS := 3.0         # seconds the bar of one of yours stays after his health has changed
const HIS_MARK := Vector2(20, 15)    # the arrow over the man who fires, and how far over his helmet it stands
const HIS_MARK_UP := 5.0

var battle: Node
var odds := {}                # uid -> "78%"
var tops := {}                # uid -> how high his tags reach on the screen (KillTalk sits on them)
var _star := UITheme.line_tex("star")     # over the man who leads
var boxes: Array[Rect2] = []  # what was drawn in this picture, for whatever else wants room (PlaceTags)
var from := Vector2.ZERO      # where the line to the target starts (the aim pane's edge); ZERO = no line
var _unseen := UITheme.line_tex("eye")
var _up := {}                 # uid -> how far his tags are pushed up now, to clear somebody else's
var _dt := 0.0                # seconds since the last picture
var _hp := {}                 # uid -> [his health, how long ago it changed]


func _init() -> void:
	UITheme.fill(self)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(delta: float) -> void:
	if battle != null and battle.radio != null:
		battle.radio.said += delta
	if is_visible_in_tree():
		_dt = delta / maxf(Engine.time_scale, 0.01)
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
	boxes.clear()
	if battle == null or battle.view == null or battle.view.landing():
		return
	tops.clear()
	var aiming: bool = battle.view.aim.picking()
	if aiming:
		_mark_target()
		_mark_him()
		return
	var hover: Dictionary = battle.unit_at(battle.hover_cell)
	_dark()
	if battle.cut_at > 0 and battle.mode == "move":
		var at: Vector3 = battle.view.cell_pos(battle.hover_cell) + Vector3(0, 0.3, 0)
		if not battle.view.camera.is_position_behind(at):
			_text(battle.view.camera.unproject_position(at) + Vector2(0, 34), "In sword range", 14, UITheme.ACCENT)
	_ground()
	var all: Array = []
	var lying: Array = []
	for u in battle.units:
		if int(u.hp) <= 0:
			if u.has("down"):
				lying.append(u)
			continue
		var s := _spots(u)
		if s.is_empty() or not Rect2(Vector2(-300, -300), size + Vector2(600, 600)).has_point(s[0]):
			continue
		if is_same(u, battle.target) and battle.mode in ["shoot", "util"]:
			_brackets(s[0], s[1], u.side != Game.REPUBLIC)
		all.append({"u": u, "at": s[0], "over": is_same(u, hover)})
	# Whoever stands lowest on the screen keeps his place, the ones behind him
	# make room. The one under the mouse goes over them all.
	all.sort_custom(func(a, b): return a.at.y > b.at.y if a.over == b.over else b.over)
	var part := 1.0 - exp(-13.0 * _dt)
	for e in all:
		var bits := _bits(e.u, e.over)
		var box := _box_of(bits, e.at)
		var uid = e.u.t.uid
		var need := 0.0 if e.over else box.position.y - _room(box).position.y
		_up[uid] = lerpf(float(_up.get(uid, need)), need, part)
		e.at.y -= float(_up[uid])
		box.position.y -= float(_up[uid])
		tops[uid] = _stack(bits, e.at)
		if not bits.is_empty():
			boxes.append(box)
	for u in lying:
		_down(u)
	_says()


## That box, moved up until it is clear of what is there already.
func _room(box: Rect2, most := 44.0) -> Rect2:
	var top := box.position.y
	for i in 5:
		var hit := false
		for b in boxes:
			if b.intersects(box):
				box.position.y = b.position.y - box.size.y - 2.0
				hit = true
		if not hit:
			break
	box.position.y = maxf(box.position.y, top - most)
	return box


## While a shot is lined up only the droid is marked.
func _mark_target() -> void:
	var u: Dictionary = battle.target
	if u.is_empty() or int(u.hp) <= 0 or not battle.mode in ["shoot", "util"]:
		return
	var s := _spots(u)
	if not s.is_empty():
		_brackets(s[0], s[1], u.side != Game.REPUBLIC)


## The one who fires: a small gold arrow over his helmet.
func _mark_him() -> void:
	var a: float = battle.view.aim.marks_him()
	var at: Vector3 = battle.view.aim.his_head()
	if a <= 0.0 or at == Vector3.INF or battle.view.camera.is_position_behind(at):
		return
	var p: Vector2 = battle.view.camera.unproject_position(at) - Vector2(0, HIS_MARK.y + HIS_MARK_UP)
	var w := HIS_MARK.x * 0.5
	var arrow := PackedVector2Array([p + Vector2(-w, 0), p + Vector2(0, HIS_MARK.y * 0.32), p + Vector2(w, 0), p + Vector2(0, HIS_MARK.y)])
	draw_colored_polygon(arrow, Color(UITheme.GOLD, a))
	arrow.append(arrow[0])
	draw_polyline(arrow, Color(0.01, 0.07, 0.13, 0.8 * a), 1.5, true)


## Does he need his bar? One of yours who is whole has none until he is picked,
## pointed at, aimed at or was just hit: the squad pane shows them all.
func _needs_bar(u: Dictionary, over: bool) -> bool:
	if u.side != Game.REPUBLIC or not u.t.has("uid") or u.get("thing", false) or u.get("vip", false) or u.get("turret", false):
		return true
	var was: Array = _hp.get_or_add(u.t.uid, [int(u.hp), HIT_SHOWS])
	was[1] = 0.0 if was[0] != int(u.hp) else float(was[1]) + _dt
	was[0] = int(u.hp)
	return int(u.hp) < int(u.max_hp) or over or is_same(u, battle.selected) or is_same(u, battle.target) or was[1] < HIT_SHOWS


## What floats over a unit, from his head up: [[what, how high, how wide, ...]].
func _bits(u: Dictionary, over: bool) -> Array:
	var out := []
	var foe: bool = u.side != Game.REPUBLIC
	var idle: bool = foe and u.get("idle", false)
	var star: bool = battle.chain.leads(u)
	var most := int(u.max_hp)
	var w := clampf(most * 7.0, 28.0, 56.0)
	w = clampf(w, 22.0, maxf(22.0, _tile_wide(u) * 0.8))
	if _needs_bar(u, over):
		out.append(["bar", 9.0, w + (18.0 if star else 0.0) + (20.0 if idle else 0.0), u, foe, w, star, idle])
	elif star:
		out.append(["star", 16.0, 16.0])
	if u.has("bubble_max"):
		out.append(["bubble", 8.0, w, u])
	if battle.radio != null and battle.radio.carries(u):
		if battle.radio.on_air():
			out.append(["chip", 29.0, 70.0, battle.radio.word(), false, 15, UITheme.ACCENT])
		elif not over:
			out.append(["text", 19.0, 40.0, "Radio", 13, UITheme.ACCENT])
	if odds.has(u.t.uid):
		out.append(["chip", 27.0, 48.0, odds[u.t.uid], over or is_same(u, battle.target), 16, UITheme.LINE])
	var words := _words(u, over)
	words.reverse()
	for l in words:
		out.append(["text", 18.0, UITheme.font(600).get_string_size(l[0], HORIZONTAL_ALIGNMENT_LEFT, -1, l[1]).x + 12.0, l[0], l[1], l[2]])
	return out


func _box_of(bits: Array, at: Vector2) -> Rect2:
	var w := 0.0
	var h := 0.0
	for b in bits:
		w = maxf(w, b[2])
		h += b[1]
	return Rect2(at.x - w * 0.5, at.y - h + 4.0, w, h)


## Draws them up from `at`; returns where they end.
func _stack(bits: Array, at: Vector2) -> float:
	for b in bits:
		var mid := Vector2(at.x, at.y - float(b[1]) * 0.5 + 4.0)
		match b[0]:
			"bar":
				_health(mid, b[3], b[4], b[5])
				if b[6]:
					_star_at(mid - Vector2(b[5] * 0.5 + 9.0, 0))
				if b[7]:
					_no_idea(mid + Vector2(b[5] * 0.5 + 10.0, 0))
			"star":
				_star_at(mid)
			"bubble":
				HealthBar.paint(self, Rect2(mid.x - b[2] * 0.5, mid.y - 3.0, b[2], 6.0), int(b[3].bubble), int(b[3].bubble_max), SHIELD)
			"chip":
				_chip(mid, b[3], b[4], b[5], b[6])
			"text":
				_text(mid + Vector2(0, 5), b[3], b[4], b[5])
		at.y -= float(b[1])
	return at.y


func _star_at(at: Vector2) -> void:
	draw_circle(at, 7.5, Color(0.01, 0.07, 0.13, 0.8))
	draw_texture_rect(_star, Rect2(at - Vector2(6, 6), Vector2(12, 12)), false, UITheme.TEXT)


## It hasn't seen you: an eye, crossed out.
func _no_idea(at: Vector2) -> void:
	draw_circle(at, 8.0, Color(0.01, 0.07, 0.13, 0.8))
	draw_texture_rect(_unseen, Rect2(at - Vector2(6.5, 6.5), Vector2(13, 13)), false, UITheme.MUTED)
	draw_line(at + Vector2(-5, 5), at + Vector2(5, -5), UITheme.TEXT, 1.5, true)


## How wide a tile is on the screen where he stands.
func _tile_wide(u: Dictionary) -> float:
	var cam: Camera3D = battle.view.camera
	var at: Vector3 = battle.view._units[u.t.uid].node.global_position
	return cam.unproject_position(at).distance_to(cam.unproject_position(at + cam.global_transform.basis.x * BattleView.CELL))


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
	if foe and over and u.get("idle", false):
		out.append(["Hasn't seen you", 13, UITheme.MUTED])
	var st := String(battle._status_text(u)).trim_prefix(" · ")
	if st != "":
		out.append([st.left(1).to_upper() + st.substr(1), 13, UITheme.GOLD if not foe else UITheme.ACCENT])
	return out


func _health(at: Vector2, u: Dictionary, foe: bool, w: float) -> void:
	var most := int(u.max_hp)
	var col := UITheme.ACCENT if foe else HealthBar.tone(int(u.hp), most)
	if not foe and not battle.can_act(u) and battle.player_turn:
		col = Color(col, 0.55)
	HealthBar.paint(self, Rect2(at.x - w * 0.5, at.y - 3.0, w, 6.0), int(u.hp), most, col)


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
	var half := 34.0 if d.stable or String(d.out) == "wounded" else 60.0
	var box := _room(Rect2(at - Vector2(half, 20), Vector2(half * 2.0, 24)))
	at.y = box.position.y + 20.0
	boxes.append(box)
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
	var tall := maxf(feet.y - head.y, 26.0)
	var half := maxf(tall * (0.29 if tall > 26.0 else 0.4), 13.0)
	var r := Rect2(lerpf(head.x, feet.x, 0.5) - half, head.y, half * 2.0, tall * 1.03)
	var col := UITheme.GOLD if foe else UITheme.GREEN
	var arm := clampf(tall * 0.13, 7.0, 26.0)
	for c in [[r.position, 1, 1], [Vector2(r.end.x, r.position.y), -1, 1], [r.end, -1, -1], [Vector2(r.position.x, r.end.y), 1, -1]]:
		var p: Vector2 = c[0]
		draw_polyline(PackedVector2Array([p + Vector2(arm * c[1], 0), p, p + Vector2(0, arm * c[2])]), col, 2.5)
	if from != Vector2.ZERO and r.position.x > from.x + 24.0:
		var to := Vector2(r.position.x - 6.0, r.position.y + r.size.y * 0.4)
		draw_line(from, to, col, 1.5, true)
		draw_circle(to, 3.5, col, true, -1.0, true)
