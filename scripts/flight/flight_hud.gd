class_name FlightHud
extends VetHud
## What is on the glass while you fly: the goal at the top left as everywhere,
## who is on the radio with his face, droids boxed in, where to aim, shields,
## hull, speed and torpedoes at the bottom.

const BLUE := Color("9fe0ff")
const ICE := Color("eefaff")
const HURT := Color("ff5a4a")
const AMBER := Color("ffc859")
const GOOD := Color("7df0a8")
const SKY := Color("6fc4ee")

var w: FlightWorld
var knows := true                    ## somebody tells you what is behind you (a wing pilot, or Hunker)
var ways: Array = []                 ## where to go: {at: Vector3 or Callable, text}
var bars := true                     ## the ship's own numbers
var sights := true                   ## the gunsight and the boxes
var faces := {}                      ## voice -> him, for a man who isn't in the story (HoloHeads.bust)
var _glass := Control.new()
var _comm: HoloSpeaker
var _aside: Label
var _tag_way := 1.0                  # on which side of the droid's box his name stands
var _tag_off := 0.0
var _said := 0.0
var _shield := 100.0
var _hull := 100.0
var _low_t := 0.0


func _init() -> void:
	super()
	layer = 8                            # (under the pause menu)
	_glass.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_glass.set_anchors_preset(Control.PRESET_FULL_RECT)
	_glass.draw.connect(_on_glass)
	_root.add_child(_glass)
	_root.move_child(_glass, 2)
	_comm = HoloSpeaker.new(430.0)
	_comm.hide()
	_root.add_child(_comm)
	_root.move_child(_comm, _black.get_index())
	_aside = UITheme.label("", 15, UITheme.MUTED)
	_aside.hide()
	_goal_col.add_child(_aside)
	_prompt.offset_top = -78             # (under your ship, not over her)
	_prompt.offset_bottom = -40


func _process(delta: float) -> void:
	super(delta)
	if w == null or w.ship == null:
		return
	_comm.stand_at(Vector2(24, _root.size.y - 112))
	_shield = move_toward(_shield, w.ship.shield / float(w.ship.stats.shield) * 100.0, delta * 160.0)
	_hull = move_toward(_hull, w.ship.hull / float(w.ship.stats.hull) * 100.0, delta * 90.0)
	if _hull < 35.0 and not w.ship.dead:
		_low_t -= delta
		if _low_t < 0.0:
			_low_t = 1.15
			Sfx.play("alarm_low", -14.0)
	_glass.queue_redraw()


## The radio has a face up here.
func _talk(delta: float) -> void:
	if _line == null:
		if _queue.is_empty():
			return
		var e: Array = _queue.pop_front()
		_comm.who.text = String(e[1])
		_comm.show_face(String(e[0]), faces.get(e[0], {}))
		if not _comm.visible:
			Sfx.play("call_in", -12.0)
			_comm.modulate.a = 0.0
			_comm.create_tween().tween_property(_comm, "modulate:a", 1.0, 0.18)
		_comm.visible = true
		_line = Speech.type_out(_comm.text, e[0], e[2], {"radio": true, "max": 7.0})
		_left = HOLD + String(e[2]).length() * 0.012
	else:
		_line.tick(delta)
		if not _line.typing():
			_left -= delta
			if _left <= 0.0:
				_line = null
				_comm.visible = not _queue.is_empty()


func hush() -> void:
	super()
	_comm.visible = false


## One more line under the goal, for something you needn't do ("" = none).
func aside(text := "") -> void:
	_aside.text = text
	_aside.visible = text != ""
	_goal.size = Vector2.ZERO


## Nothing that still waits its turn is worth hearing any more.
func drop_queue() -> void:
	_queue.clear()


# ================================================================ drawing

func _at(p: Vector3) -> Vector2:
	return w.cam.unproject_position(p) / scale.x if not w.cam.is_position_behind(p) else Vector2(-9999, -9999)


func _text(p: Vector2, s: String, px: int, col: Color, align := 0, wide := 320.0) -> void:
	var f := UITheme.font(600)
	var a: HorizontalAlignment = [HORIZONTAL_ALIGNMENT_LEFT, HORIZONTAL_ALIGNMENT_CENTER, HORIZONTAL_ALIGNMENT_RIGHT][align]
	var q := p - Vector2([0.0, wide * 0.5, wide][align], 0)
	_glass.draw_string_outline(f, q, s, a, wide, px, 5, Color(0, 0.03, 0.06, 0.7 * col.a))
	_glass.draw_string(f, q, s, a, wide, px, col)


func _corners(p: Vector2, r: float, col: Color, wide := 2.0) -> void:
	var l := r * 0.42
	for sx in [-1.0, 1.0]:
		for sy in [-1.0, 1.0]:
			var k := p + Vector2(sx, sy) * r
			_glass.draw_polyline(PackedVector2Array([k - Vector2(sx * l, 0), k, k - Vector2(0, sy * l)]), col, wide, true)


func _meter(p: Vector2, wide: float, high: float, k: float, col: Color) -> void:
	_glass.draw_rect(Rect2(p, Vector2(wide, high)), Color(0.02, 0.1, 0.18, 0.72))
	_glass.draw_rect(Rect2(p, Vector2(wide * clampf(k, 0, 1), high)), col)
	_glass.draw_rect(Rect2(p, Vector2(wide, high)), Color(BLUE, 0.45), false, 1.0)


## An arrow at the edge of the view towards something outside it.
func _edge_arrow(p: Vector3, col: Color, px: float, words := "") -> void:
	var mid := _root.size * 0.5
	var l: Vector3 = w.cam.global_transform.affine_inverse() * p
	var d := Vector2(l.x, -l.y)
	d = d.normalized() if d.length() > 0.001 else Vector2.DOWN
	var q := mid + d * minf(mid.x, mid.y) * 0.74
	var n := d.orthogonal()
	_glass.draw_colored_polygon(PackedVector2Array([q + d * px, q - d * px * 0.5 + n * px * 0.65, q - d * px * 0.2, q - d * px * 0.5 - n * px * 0.65]), col)
	if words != "":
		_text(q - d * px * 2.2 + Vector2(0, 5), words, 14, col, 1)


func _far(p: Vector3) -> String:
	return "%d m" % int(roundf(p.distance_to(w.ship.position)) * 10.0)


func _on_glass() -> void:
	if w == null or w.ship == null or w.cam == null or _black.color.a >= 0.999:
		return
	if sights and not w.cam.held:
		_places()
		_ships()
		_droids()
		_lock_marks()
		_sight()
	if bars:
		_numbers()


func _seen(p: Vector2) -> bool:
	return Rect2(Vector2.ONE * 36.0, _root.size - Vector2.ONE * 72.0).has_point(p)


func _places() -> void:
	for e in ways:
		var at: Vector3 = e.at.call() if e.at is Callable else e.at
		var p := _at(at)
		if _seen(p):
			var r := 11.0 + sin(_t * 3.0) * 1.5
			_glass.draw_polyline(PackedVector2Array([p + Vector2(0, -r), p + Vector2(r, 0), p + Vector2(0, r), p + Vector2(-r, 0), p + Vector2(0, -r)]), AMBER, 2.5, true)
			_text(p + Vector2(0, -r - 9), String(e.text), 15, AMBER, 1)
			_text(p + Vector2(0, r + 19), _far(at), 14, AMBER, 1)
		else:
			_edge_arrow(at, AMBER, 15.0, String(e.text))


func _ships() -> void:
	for f in w.friends:
		var p := _at(f.node.position + Vector3.UP * float(f.size) * 0.24)
		if _seen(p) and f.node.visible and f.get("shown", true):
			_text(p + Vector2(0, -12), f.name, 14, BLUE, 1)
			if f.hp < f.max:
				_meter(p + Vector2(-30, -7), 60, 5, f.hp / f.max, GOOD if f.hp > f.max * 0.4 else HURT)
	if w.mate != null and w.mate.alive() and w.mate.node.visible:
		var p := _at(w.mate.pos + Vector3.UP * 1.1)
		if _seen(p) and w.mate.pos.distance_to(w.cam.position) > 7.0:
			if w.tail_on:
				p = _beside_tail(p)
			_text(p + Vector2(0, -8), w.mate.tag, 14, Color(BLUE, 0.85), 1)
			if w.mate.hp < w.mate.full * 0.98 or w.tail_on:
				_meter(p + Vector2(-22, -4), 44, 4, w.mate.hp / w.mate.full, GOOD if w.mate.hp > w.mate.full * 0.4 else HURT)


func _droids() -> void:
	for m in w.marks:
		if not m.alive or not m.get("shown", true):
			continue
		var at: Vector3 = m.spot.call()
		var p := _at(at)
		if _seen(p):
			var d := at.distance_to(w.ship.position)
			var r := clampf(620.0 * float(m.r) / 1.6 / d, 12.0, 70.0)
			_corners(p, r, Color(HURT, 0.9), 2.0)
			_text(p + Vector2(0, -r - 9), m.name, 14, HURT, 1)
			if m.hp < m.max:
				_meter(p + Vector2(-24, r + 6), 48, 5, m.hp / m.max, HURT)
			else:
				_text(p + Vector2(0, r + 18), _far(at), 14, HURT, 1)
			if m.has("vel") and d < 120.0:
				var q := _at(w.mark_lead(m))
				if q.distance_to(p) > 4.0:
					_glass.draw_arc(q, 7.0, 0, TAU, 20, AMBER, 2.0, true)
					_glass.draw_line(p, q, Color(AMBER, 0.35), 1.0, true)
		else:
			_edge_arrow(at, HURT, 14.0)
	var n := 0
	for f in w.foes:
		if not f.awake() or f == w.target or f == w.tail and w.tail_on:
			continue
		var p := _at(f.pos)
		var d := f.pos.distance_to(w.ship.position)
		if _seen(p):
			if d < 170.0:
				_corners(p, clampf(270.0 / d, 6.0, 26.0), Color(HURT, 0.8 if d < 90.0 else 0.45), 1.5)
			else:
				_glass.draw_circle(p, 2.5, Color(HURT, 0.55))
		elif knows and d < 120.0 and n < 5:
			n += 1
			_edge_arrow(f.pos, Color(HURT, 0.85), 11.0)
	var f := w.target
	if f != null and f.awake():
		var p := _at(f.pos)
		var d := f.pos.distance_to(w.ship.position)
		if _seen(p):
			var r := clampf(430.0 / d, 15.0, 46.0)
			_corners(p, r, AMBER if w.hit_mark < 0.5 else Color.WHITE, 2.5)
			if f == w.tail and w.tail_on:
				_behind_mate(p, r)
				_text(p + Vector2(0, r + 19), _far(f.pos), 14, AMBER, 1)
			else:
				_text(p + Vector2(r + 8, 4), _far(f.pos), 14, AMBER)
			if d < 120.0:
				var q := _at(w.lead(f))
				_glass.draw_arc(q, 7.0, 0, TAU, 20, AMBER, 2.0, true)
				_glass.draw_line(p, q, Color(AMBER, 0.35), 1.0, true)
		else:
			_edge_arrow(f.pos, AMBER, 15.0, w.mate.tag if f == w.tail and w.tail_on else "")
	if w.tail_on and w.tail != f:
		var p := _at(w.tail.pos)
		var beat := Color(HURT, 0.7 + 0.3 * sin(_t * 8.0))
		if _seen(p):
			var r := _tail_box()
			_corners(p, r, beat, 2.5)
			_behind_mate(p, r)
		else:
			_edge_arrow(w.tail.pos, beat, 16.0, w.mate.tag)
	# Somebody shoots at you: from there.
	if w.danger_t > 0.0 and not w.ship.dead:
		var l: Vector3 = w.cam.global_transform.affine_inverse() * w.danger
		var d := Vector2(l.x, -l.y if l.z < 0.0 else maxf(-l.y, 0.0) + absf(l.z) * 0.6)
		if d.length() > 0.001 and not _seen(_at(w.danger)):
			var a := d.angle()
			_glass.draw_arc(_root.size * 0.5, 118.0, a - 0.32, a + 0.32, 18, Color(HURT, minf(1.0, w.danger_t * 1.6)), 5.0, true)


## Where his name goes with a droid behind him: beside its box and never on it,
## or his bar would read as the droid's.
func _beside_tail(p: Vector2) -> Vector2:
	var off := p - _at(w.tail.pos)
	var free := _tail_box() + 84.0
	if absf(off.x) > 30.0:
		_tag_way = signf(off.x)
	var want := 0.0
	if absf(off.x) < free and absf(off.y) < free - 40.0:
		want = _tag_way * free - off.x
	_tag_off = lerpf(_tag_off, want, 1.0 - exp(-get_process_delta_time() * 9.0))
	return p + Vector2(_tag_off, 0.0)


func _tail_box() -> float:
	return clampf(430.0 / w.tail.pos.distance_to(w.ship.position), 15.0, 46.0)


## The droid that is after your wing pilot, r wide on the glass: whose tail it
## is on, and a line to him.
func _behind_mate(p: Vector2, r: float) -> void:
	_text(p + Vector2(0, -r - 9), "Tailing %s" % w.mate.tag, 14, HURT, 1)
	var q := _at(w.mate.pos)
	if _seen(q) and q.distance_to(p) > r + 14.0:
		var way := (q - p).normalized()
		_glass.draw_dashed_line(p + way * (r + 4.0), q - way * 10.0, Color(HURT, 0.45), 1.5, 7.0, true, true)


func _lock_marks() -> void:
	if w.locked == null or w.lock <= 0.0:
		return
	var p := _at(w.spot_of(w.locked))
	if not _seen(p):
		return
	var k := clampf(w.lock, 0.0, 1.0)
	var col := AMBER if k < 1.0 else HURT
	var r := lerpf(90.0, 28.0, k)
	var a := _t * 1.5 * (1.0 - k)
	for i in 4:
		var u := Vector2.RIGHT.rotated(a + PI * 0.25 + i * PI * 0.5)
		var v := u.orthogonal()
		_glass.draw_line(p + u * r + v * 9, p + u * r - v * 9, col, 3.0, true)
		_glass.draw_line(p + u * r, p + u * (r - 8), col, 3.0, true)
	_text(p + Vector2(0, 52 + 40 * (1 - k)), "Locked" if k >= 1.0 else "Locking", 15, col, 1)


func _sight() -> void:
	if w.ship.dead:
		return
	var g := _at(w.ship.position + w.ship.fwd() * 90.0)
	var mid := _at(w.ship.position + w.ship.aim() * 90.0)
	_glass.draw_arc(mid, 3.0, 0, TAU, 12, Color(1, 1, 1, 0.9), 1.5, true)
	var hot: Color = Color(BLUE, 0.95).lerp(HURT, clampf((w.ship.heat - 0.6) * 2.5, 0, 1))
	if w.ship.hot:
		hot = Color(HURT, 0.55 + 0.45 * sin(_t * 18.0))
	_glass.draw_arc(g, 17.0, -0.55, 0.55, 12, hot, 2.0, true)
	_glass.draw_arc(g, 17.0, PI - 0.55, PI + 0.55, 12, hot, 2.0, true)
	if w.ship.heat > 0.02:
		_glass.draw_arc(g, 23.0, PI * 0.5 - 0.7, PI * 0.5 - 0.7 + 1.4 * w.ship.heat, 16, Color(hot, 0.85), 3.0, true)
	for i in 2:
		var m: float = [w.hit_mark, w.kill_mark][i]
		if m > 0.0:
			var col: Color = Color(1, 1, 1, m) if i == 0 else Color(HURT, m)
			for s in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
				_glass.draw_line(g + s * (8 + i * 3), g + s * (14 + i * 6), col, 2.0 + i, true)


func _numbers() -> void:
	var s := w.ship
	var high := _root.size.y
	var left := Vector2(28, high - 66)
	_text(left + Vector2(0, -7), "Shields: %d%%" % ceili(_shield), 15, BLUE if _shield > 0.5 else HURT)
	_meter(left, 220, 9, _shield / 100.0, SKY)
	_text(left + Vector2(0, 31), "Hull: %d%%" % ceili(_hull), 15, BLUE if _hull > 35.0 else HURT)
	_meter(left + Vector2(92, 22), 128, 9, _hull / 100.0, GOOD if _hull > 35.0 else HURT)
	var right := Vector2(_root.size.x - 28, high - 66)
	_text(right + Vector2(0, -7), "Speed: %d m/s" % int(s.speed * 10.0), 15, BLUE, 2)
	_meter(right + Vector2(-220, 0), 220, 9, s.energy, AMBER if s.boosting() else (Color(HURT, 0.8) if s.tired else SKY))
	_text(right + Vector2(-220, 31), "Torpedoes: %d" % w.torpedoes, 15, BLUE if w.torpedoes > 0 else HURT)
	if s.hot:
		_text(right + Vector2(0, 31), "Guns too hot", 15, HURT, 2)
