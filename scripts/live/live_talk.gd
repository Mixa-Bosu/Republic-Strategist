class_name LiveTalk
extends RefCounted
## What you can do in a story scene while your legs are your own: talk to
## somebody, get down low, and be held back by the shoulder.
##
##   [chat first a line | another | the last one]   walk up to him, look at him, E: he
##                                 says the next of them. The last one he says again
##   [chat first off]
##   [talk first LABEL]            the same, but it is a piece of the story: E, and the
##                                 script goes on from LABEL. Only while it stands at a
##                                 [wait_talk], which every such piece ends with again
##   [talk first off]
##   [sneak on|off]                C or Ctrl: down low (place.you_low), and slower
##   [pull first MARK a line]      he has you by the shoulder, takes you back there, and
##                                 says it (from a place's own code: stage.pulled(...))

const REACH := 2.6             # metres
const CALLS := 3.3             # ... and somebody the story has you look for: across a table, too
const AIM := 0.42              # radians he may be off the middle of your view
const DOWN := 1.05             # metres your eyes are off the ground, crouched
const FAR := 7.0               # metres: further than that and it goes dark in between

var stage: LiveStage
var says := {}                 # id -> [lines, which one is next]
var asks := {}                 # id -> the label the story goes on from
var waits := false             # the story stands at a [wait_talk]
var sneak := false
var low := false
var held := {}                 # being pulled back: {man, way: PackedVector2Array, all, gone, secs, t, text, turns}
var _toggle := false
var _was := false
var _at := ""                  # whom E talks to now
var _prompt: PanelContainer
var _row: HBoxContainer
var _said := 0.0               # seconds till he can be talked to again
var _dark: ColorRect


func _init(s: LiveStage) -> void:
	stage = s
	_prompt = PanelContainer.new()
	var smoke := StyleBoxFlat.new()
	smoke.bg_color = Color(0.01, 0.07, 0.13, 0.62)
	smoke.set_corner_radius_all(8)
	smoke.content_margin_left = 10
	smoke.content_margin_right = 14
	smoke.content_margin_top = 6
	smoke.content_margin_bottom = 7
	_prompt.add_theme_stylebox_override("panel", smoke)
	_prompt.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_prompt.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_prompt.offset_top = -184
	_prompt.offset_bottom = -146
	_prompt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_prompt.visible = false
	_row = HBoxContainer.new()
	_row.add_theme_constant_override("separation", 10)
	_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_prompt.add_child(_row)
	s.over.add_child(_prompt)
	_dark = ColorRect.new()
	_dark.color = Color.BLACK
	_dark.modulate.a = 0.0
	_dark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	s.over.add_child(_dark)
	_dark.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


## A new place, or the end: nobody has anything to say.
func clear() -> void:
	says.clear()
	asks.clear()
	waits = false
	sneak = false
	low = false
	_toggle = false
	held = {}
	_at = ""
	_prompt.visible = false
	_dark.modulate.a = 0.0


func chat(id: String, text: String) -> void:
	var k := stage.key(id)
	if text in ["", "off"]:
		says.erase(k)
		return
	says[k] = [Array(text.split("|", false)).map(func(l): return String(l).strip_edges()), 0]


func ask(id: String, label: String) -> void:
	var k := stage.key(id)
	if label in ["", "off"]:
		asks.erase(k)
	else:
		asks[k] = label


## Whom you could talk to now: he stands near, you look at him, and nobody is
## saying anything.
func whom() -> String:
	var who := says.keys() + (asks.keys().filter(func(id): return not says.has(id)) if waits else [])
	if who.is_empty() or not stage.view in ["eyes", "free"] or stage.asking or not held.is_empty() or _said > 0.0:
		return ""
	if stage.typing() or stage.talking():
		return ""
	var eye := stage.you.eye()
	var best := ""
	var least := AIM
	for id in who:
		var m: LiveMan = stage.men.get(id)
		if m == null or not m.rig.visible:
			continue
		var to := m.eyes() + Vector3(0, -0.25, 0) - eye.origin
		var far := CALLS if waits and asks.has(id) else REACH
		if to.length() > far + 0.4 or Vector2(to.x, to.z).length() > far:
			continue
		var off := (-eye.basis.z).angle_to(to)
		if off < least:
			least = off
			best = id
	return best


func talk() -> bool:
	if _at == "":
		return false
	var m: LiveMan = stage.men[_at]
	m.hears(stage.you.eye().origin, 0.0)
	if waits and asks.has(_at):
		var label := String(asks[_at])
		_at = ""
		_prompt.visible = false
		waits = false
		stage.talked.emit(label)
		return true
	var e: Array = says[_at]
	var lines: Array = e[0]
	stage.aside(_at, String(lines[mini(e[1], lines.size() - 1)]))
	e[1] = mini(int(e[1]) + 1, lines.size() - 1) if int(e[1]) < lines.size() - 1 else lines.size() - 1
	_said = 1.2 + String(lines[mini(e[1], lines.size() - 1)]).length() / 30.0
	return true


func key_pressed(e: InputEventKey) -> bool:
	if e.keycode == KEY_E and _at != "":
		return talk()
	if e.keycode == KEY_C and sneak and stage.view in ["eyes", "free"]:
		_toggle = not _toggle
		return true
	return false


## Every frame you're on your feet: how fast you may go, and the keys, or
## nothing while somebody has you by the shoulder.
func keys(k: Vector2, delta: float) -> Vector2:
	low = sneak and (_toggle or Input.is_key_pressed(KEY_CTRL)) and held.is_empty()
	stage.place.you_low = low
	stage.you.tall = lerpf(stage.you.tall, DOWN if low else HubWalk.EYE, 1.0 - exp(-9.0 * delta))
	if held.is_empty():
		return k
	return Vector2.ZERO


func tick(delta: float) -> void:
	_said = maxf(0.0, _said - delta)
	var now := whom()
	if now != _at:
		_at = now
		for c in _row.get_children():
			_row.remove_child(c)
			c.queue_free()
		if now != "":
			_row.add_child(UITheme.key_cap("E"))
			var l := UITheme.label("Talk to %s" % stage._display(now)[0], 19)
			l.add_theme_font_override("font", UITheme.font(600))
			_row.add_child(l)
			_prompt.size = Vector2.ZERO
	_prompt.visible = _at != ""
	if not held.is_empty():
		_pull(delta)


# ================================================================ by the shoulder

## He takes you back to that mark (a name, or "x,z"), and says it there.
func pulled(id: String, mark: String, text := "") -> void:
	if not held.is_empty() or not stage.view in ["eyes", "free"]:
		return
	var m: LiveMan = stage.men.get(stage.key(id))
	if m == null:
		return
	var to := stage.spot(mark)
	var here := Vector2(stage.you.pos.x, stage.you.pos.z)
	var goal := Vector2(to.origin.x, to.origin.z)
	var way := PackedVector2Array([here])
	way.append_array(stage.way(here, goal, stage.me))
	if way.size() < 2 or way[way.size() - 1].distance_to(goal) > 0.6:
		way.append(goal)
	var all := 0.0
	for i in way.size() - 1:
		all += way[i].distance_to(way[i + 1])
	var follows := m.boss == stage.me
	m.stay()
	held = {"man": m, "id": id, "way": way, "all": all, "secs": clampf(all / 2.1, 0.8, 2.6), "t": 0.0, "text": text, "follows": follows, "yaw": stage.you.yaw, "dark": all > FAR}
	# (he comes from behind you: out of your sight he is there at once)
	var back := Vector2(sin(stage.you.yaw), cos(stage.you.yaw))
	var at := here + back * 0.72 + Vector2(back.y, -back.x) * 0.3
	if (m.pos() - here).normalized().dot(-back) < 0.3 or m.pos().distance_to(here) > 3.0:
		m.put(Transform3D(Basis(Vector3.UP, atan2(-back.x, -back.y)), Vector3(at.x, stage.floor_y(at), at.y)))
	var from := m.pos() - here
	held["dir"] = from.normalized() if from.length() > 0.2 else back      # (where he is, seen from you)
	held["at"] = m.pos()
	m.backs = 0.0
	stage._aside.erase(m)
	Sfx.play("armour_move_1", -6.0)
	stage.shake(0.9, 0.35)


func _pull(delta: float) -> void:
	var m: LiveMan = held.man
	var you := stage.you
	held.t += delta
	var u := clampf(float(held.t) / float(held.secs), 0.0, 1.0)
	if u < 1.0:
		var k := u * u * (3.0 - 2.0 * u)
		var was := you.pos
		var p := _on(held.way, k * float(held.all))
		if held.dark:
			_dark.modulate.a = clampf(1.0 - absf(u - 0.5) * 3.6 + 0.6, 0.0, 1.0)
			p = held.way[0].lerp(held.way[1], minf(1.0, 1.2 / maxf(0.1, held.way[0].distance_to(held.way[1]))) * smoothstep(0.0, 0.5, u)) if u < 0.5 else _on(held.way, float(held.all))
		you.pos = Vector3(p.x, stage.floor_y(p), p.y)
		you.vel = (you.pos - was) / maxf(delta, 0.001) if not held.dark else Vector3.ZERO
		you.pitch = lerpf(you.pitch, -0.05, 1.0 - exp(-5.0 * delta))
		_backs_off(m, p, k * float(held.all) if not held.dark else (0.0 if u < 0.5 else float(held.all)), was.distance_to(you.pos) > 1.0, delta)
		return
	_dark.modulate.a = move_toward(_dark.modulate.a, 0.0, delta * 3.0)
	if not held.has("said"):
		held["said"] = true
		you.vel = Vector3.ZERO
		m.backs_done()
		m.hears(you.eye().origin, 0.0)
		if String(held.text) != "":
			stage.aside(held.id, held.text)
	# and you look round at him
	var to := m.eyes() - you.eye().origin
	var want := atan2(-to.x, -to.z)
	you.yaw = lerp_angle(you.yaw, want, 1.0 - exp(-7.0 * delta))
	if float(held.t) > float(held.secs) + 0.9:
		if held.follows:
			stage.follow(held.id, "you")
		held = {}
		_dark.modulate.a = 0.0


## He goes ahead of you on the way there, backwards, his face to you, wherever
## you look meanwhile. `there`: at a stroke (it was dark).
func _backs_off(m: LiveMan, p: Vector2, s: float, there: bool, delta: float) -> void:
	var on := _on(held.way, minf(s + 0.8, float(held.all))) - _on(held.way, maxf(0.0, minf(s + 0.8, float(held.all)) - 0.8))
	var dir: Vector2 = held.dir
	if on.length() > 0.05:
		dir = on.normalized() if there else dir.rotated(clampf(dir.angle_to(on), -3.0 * delta, 3.0 * delta))
	held.dir = dir
	# (out of the walls and off the others: his own circle would push him away from himself)
	var was: Vector2 = held.at
	var rings := stage.you.circles
	stage.you.circles = rings.filter(func(c: Array) -> bool: return (c[0] as Vector2).distance_to(was) > 0.25)
	var want := stage.you.resolve(p + dir * 0.72 + Vector2(dir.y, -dir.x) * 0.3)
	stage.you.circles = rings
	var at := want if there else was.move_toward(want, 4.2 * delta)
	held.at = at
	m.rig.position = Vector3(at.x, stage.floor_y(at), at.y)
	m.rig.rotation.y = rotate_toward(m.rig.rotation.y, atan2(-dir.x, -dir.y), TAU if there else 7.0 * delta)
	if not there:
		m.backs = lerpf(m.backs, was.distance_to(at) / maxf(delta, 0.001), 1.0 - exp(-14.0 * delta))


static func _on(way: PackedVector2Array, s: float) -> Vector2:
	for i in way.size() - 1:
		var d := way[i].distance_to(way[i + 1])
		if s <= d and d > 0.0001:
			return way[i].lerp(way[i + 1], s / d)
		s -= d
	return way[way.size() - 1]
