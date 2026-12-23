class_name ShipRing
extends Control
## The hologram round the ship you picked in a space battle: shields in a
## pale blue arc on her left, hull in a green one on her right. Her abilities are round buttons in a shallow curve
## at the bottom of the screen: they stay put while she moves, so a click or
## a number key always finds them. The space view says who and where.

signal ability(id: String)

const SHIELD := Color("9fe0ff")
const FLAT := 0.68            # the ring lies flat round her, seen from above
const BTN := 54.0

var _who := {}                # {id, shield, hull, foe}; shield < 0 = she has none
var _at := Vector2.ZERO
var _r := 80.0
var _shield := 1.0            # what the arcs show now: they slide to the real value
var _hull := 1.0
var _was := -1
var _row: Control
var _btns := {}               # ability id -> IconButton
var _sig := ""


func _init() -> void:
	UITheme.fill(self)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	_row = Control.new()
	_row.anchor_left = 0.5
	_row.anchor_right = 0.5
	_row.anchor_top = 1
	_row.anchor_bottom = 1
	_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_row)


## Who is picked and where she is on the screen. {} = nobody.
func track(who: Dictionary, at := Vector2.ZERO, radius := 80.0) -> void:
	_who = who
	_at = at
	_r = clampf(radius, 46.0, 190.0)
	if uid() != -1 and uid() != _was:
		_shield = maxf(0.0, float(who.shield))
		_hull = float(who.hull)
	_was = uid()
	queue_redraw()


## Whose arcs these are (-1: nobody's).
func uid() -> int:
	return int(_who.get("id", -1))


## The top of the arcs, where her name goes.
func top() -> float:
	return _at.y - _r * FLAT - 2.0


func _process(delta: float) -> void:
	if _who.is_empty() or not is_visible_in_tree():
		return
	_shield = lerpf(_shield, maxf(0.0, float(_who.shield)), minf(1.0, delta * 6.0))
	_hull = lerpf(_hull, float(_who.hull), minf(1.0, delta * 6.0))
	queue_redraw()


func _curve(from: float, to: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	var n := maxi(3, int(absf(to - from) * 14.0))
	for i in n + 1:
		var a := lerpf(from, to, float(i) / n)
		pts.append(_at + Vector2(cos(a), sin(a) * FLAT) * _r)
	return pts


func _draw() -> void:
	if _who.is_empty():
		return
	var foe: bool = _who.foe
	var gap := 0.36
	var hull_col := UITheme.ACCENT if foe or float(_who.hull) < 0.35 else UITheme.GREEN
	# Both arcs fill from the bottom up, like two tubes.
	var left := [PI * 0.5 + gap, PI * 1.5 - gap]
	var right := [PI * 0.5 - gap, -PI * 0.5 + gap]
	var bars := [[right, _hull, hull_col]]
	if float(_who.shield) >= 0.0:
		bars.append([left, _shield, SHIELD if not foe else Color("ffc7bd")])
	else:
		bars.append([left, _hull, hull_col])
	for b in bars:
		var span: Array = b[0]
		draw_polyline(_curve(span[0], span[1]), Color(0.02, 0.1, 0.18, 0.65), 7.0, true)
		draw_polyline(_curve(span[0], span[1]), Color(b[2], 0.25), 2.0, true)
		if float(b[1]) > 0.01:
			draw_polyline(_curve(span[0], lerpf(span[0], span[1], clampf(b[1], 0.0, 1.0))), b[2], 5.0, true)


## Her abilities (or the group's): [{id, icon, tip, locked, count, active,
## disabled, cooldown, cooldown_text}], in key order.
func set_abilities(list: Array) -> void:
	var sig := ",".join(list.map(func(a): return String(a.id)))
	if sig != _sig:
		_sig = sig
		for c in _row.get_children():
			_row.remove_child(c)
			c.queue_free()
		_btns.clear()
		var n := list.size()
		var step := BTN + (18.0 if n <= 5 else 8.0)
		for i in n:
			var id := String(list[i].id)
			var b := IconButton.new(String(list[i].icon), "", BTN, true)
			b.hotkey = str(i + 1)
			var k := (i - (n - 1) * 0.5) / maxf(1.0, (n - 1) * 0.5)   # -1 .. 1
			b.position = Vector2((i - (n - 1) * 0.5) * step - BTN * 0.5, -108.0 - 26.0 * k * k)
			b.pressed.connect(func(): ability.emit(id))
			_row.add_child(b)
			_btns[id] = b
	for a in list:
		var b: IconButton = _btns[String(a.id)]
		b.tooltip_text = a.tip
		b.locked = a.locked
		b.count = a.count
		b.active = a.active
		b.disabled = a.disabled
		b.cooldown = a.cooldown
		b.cooldown_text = a.cooldown_text


## The ability on number key i (0 = the 1 key), "" if there is none.
func ability_at(i: int) -> String:
	var ids := _btns.keys()
	return String(ids[i]) if i >= 0 and i < ids.size() else ""


## How high the buttons reach from the bottom of the screen (0 = none).
func reach() -> float:
	return 0.0 if _btns.is_empty() else 140.0
