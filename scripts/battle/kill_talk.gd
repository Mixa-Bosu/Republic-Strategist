class_name KillTalk
extends Control
## A clone puts a droid down and says something about it, in a small dialogue
## box over his head, like in the hub. The words are in KillLines: the story
## clones have their own, everyone else shares a pile.
##
## The hub's boxes hang in the room (OverheadBox); from up here nobody could
## read those, so this one is drawn on the screen, always the same size, on
## top of whatever UnitTags shows over him.
##
## Nobody and nothing waits for it. It keeps out of the kill shot's and the
## sword fight's cameras and says it when they come back up. One man talks at a
## time; whoever drops a droid while someone else is talking has his turn if it's
## soon.
##
## The 38th's tank crew talk the same way, from inside their tank (tell()):
## when they land with you, when they hit something, when she is hit. So can
## somebody who is there without being in the fight (say()).

const LATE := 0.35            # seconds from the droid going down to the first word
const WAIT := 5.0             # after this long nobody remembers what it was about
const HOLD := 1.5             # how long it stays once he's said it
const CPS := 34.0
const WIDE := 230.0
const CARRIES := 16.0         # (Speech's unit: heard from the battle camera)
const EDGE := 12.0            # from the edge of the screen

## What he did comes before who fell, and both before the lines that always
## fit: this often, if he has a line for it.
const APT := 0.6

var battle: Node
var tags: UnitTags
var around: Array[Control] = []     # panels his box moves out from under
var by := {}                  # who's talking ({}: nobody)
var _next := {}               # who's next: {by, droid, how, n, at}
var _told: Array = []         # what the tank crew still have to say: {by, id, words, at, answer (to the line before it)}
var _crew := {}               # their tank, and what they've told you about it: {u, low, lost}
var _clock := 0.0
var _t := 0.0
var _line: Speech
var _box: PanelContainer
var _name: Label
var _words: Label
var _tip := Vector2.ZERO

static var _said := {}        # id -> what he's said already, so he starts over only when he's out


func _init() -> void:
	UITheme.fill(self)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_box = PanelContainer.new()
	_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_box.add_theme_stylebox_override("panel", UITheme.speech_box(8))
	add_child(_box)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", -2)
	_box.add_child(col)
	_name = UITheme.title("", 13)
	col.add_child(_name)
	_words = UITheme.label("", 16, UITheme.TEXT, true)
	_words.visible_characters_behavior = TextServer.VC_CHARS_AFTER_SHAPING
	col.add_child(_words)
	_box.draw.connect(_draw_tip)
	_box.hide()


## Battle.droid_down.
func fell(who: Dictionary, droid: Dictionary, delay: float, how: String) -> void:
	if who.get("tank", false):
		tell(who, "tank" if droid.get("tank", false) else "kill", delay + LATE)
		return
	if not _next.is_empty() and is_same(_next.by, who) and _next.told == Engine.get_process_frames():
		_next.n += 1          # one blast, more than one droid
		return
	_next = {"by": who, "droid": droid, "how": how, "n": 1, "at": _clock + delay + LATE, "told": Engine.get_process_frames()}


## The crew of a tank of ours say something (a list of KillLines.TANK).
func tell(tank: Dictionary, what: String, delay: float) -> void:
	if what == "kill" and not _told.is_empty():
		return                # (they're still on about something else)
	var at := _clock + delay
	var answer := false
	for l in _pick_one(KillLines.TANK[what], _said.get_or_add("tank_" + what, [])):
		_told.append({"by": tank, "id": l[0], "words": l[1], "at": at, "answer": answer})
		answer = true


## Somebody has these words for you, `delay` seconds from now: one of the units,
## or {node (his rig), called, t} for a man who isn't one.
func say(who: Dictionary, id: String, words: String, delay := 0.0) -> void:
	_told.append({"by": who, "id": id, "words": words, "at": _clock + delay, "answer": false})


## How she is doing, for the crew to talk about.
func _watch_tank() -> void:
	var a: Dictionary = battle.mission.armour if battle.mission != null else {}
	if a.is_empty() or battle.view.landing():
		return
	if not is_same(_crew.get("u"), a):
		_crew = {"u": a, "low": false, "lost": false}
		if int(battle.round_no) <= 1:
			tell(a, "here", 1.2)
	elif int(a.hp) <= 0 and not _crew.lost:
		_crew.lost = true
		_told.clear()
		tell(a, "lost", 1.6)
	elif int(a.hp) > 0 and int(a.hp) * 2 <= int(a.max_hp) and not _crew.low:
		_crew.low = true
		tell(a, "low", 1.4)


## Nobody says anything any more (a new battle).
func clear() -> void:
	_next = {}
	_told = []
	_crew = {}
	_stop()


func _process(delta: float) -> void:
	_clock += delta
	if battle == null or battle.view == null or not is_visible_in_tree():
		if battle == null or not battle.visible:
			clear()
		return
	_watch_tank()
	var answer: bool = by.is_empty() and not _told.is_empty() and _told[0].answer
	if not _next.is_empty() and _clock >= float(_next.at) and not answer:
		if _clock > float(_next.at) + WAIT or not _up(_next.by):
			_next = {}
		elif by.is_empty() and not battle.view.aim.playing():
			_say()
	elif not _told.is_empty() and by.is_empty() and _clock >= float(_told[0].at) and not battle.view.aim.playing():
		var l: Dictionary = _told.pop_front()
		if _up(l.by):
			_speak(l.by, l.id, l.words)
	if by.is_empty():
		return
	_t += delta
	var stay := _line.total + HOLD + minf(1.0, _line.plain.length() * 0.012)
	if _t >= stay or not _up(by):
		_stop()
		return
	var n := _line.at(_t)
	_words.visible_characters = n if n < _line.plain.length() else -1
	_place()
	_box.modulate.a = clampf(minf(_t / 0.12, (stay - _t) / 0.25), 0.0, 1.0)


## Is he still on his feet, where you can see him?
func _up(u: Dictionary) -> bool:
	if u.has("node"):
		return is_instance_valid(u.node) and (u.node as Node3D).is_visible_in_tree()
	var v: Dictionary = battle.view._units.get(u.t.uid, {})
	return (int(u.hp) > 0 or u.get("tank", false)) and not v.is_empty() and is_instance_valid(v.node) and (v.node as Node3D).visible


func _say() -> void:
	var u: Dictionary = _next.by
	var id := id_of(u.t)
	var dug: Trenches = battle.trench
	var text := pick(id, about(u, _next.droid, _next.how, _next.n) + (["trench"] if dug != null and dug.has(u.cell) and not dug.has(_next.droid.cell) else []))
	_next = {}
	if text != "":
		_speak(u, id, text)


func _speak(u: Dictionary, id: String, text: String) -> void:
	by = u
	var info := Cast.info(id)
	_name.text = String(info.get("short", u.get("called", Ranks.called(by.t))))
	_name.add_theme_color_override("font_color", Color(String(info.get("col", "bfe6ff"))).lerp(UITheme.TEXT, 0.25))
	_line = Speech.new(id if id != "" else Voice.of(by.t), text, {"cps": CPS, "at": _body(), "unit": CARRIES})
	_words.text = _line.plain
	_words.visible_characters = 0
	var w := _words.get_theme_font("font").get_string_size(_line.plain, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x + 4.0
	_words.autowrap_mode = TextServer.AUTOWRAP_OFF if w <= WIDE else TextServer.AUTOWRAP_WORD_SMART
	_words.custom_minimum_size.x = w if w <= WIDE else clampf(w * 0.56, 150.0, WIDE)
	_t = 0.0
	_place()
	_box.modulate.a = 0.0
	_box.show()


func _stop() -> void:
	if _line != null:
		_line.stop()
	_line = null
	by = {}
	_box.hide()


func _body() -> Node3D:
	return by.node if by.has("node") else battle.view._units[by.t.uid].node


## Over his head and his tags. Out of the picture, he's only heard.
func _place() -> void:
	var view: BattleView = battle.view
	var at := _body().global_position + Vector3.UP
	_box.visible = not view.camera.is_position_behind(at)
	if not _box.visible:
		return
	var head := view.unit_screen_pos(by) if not by.has("node") else view.camera.unproject_position((by.node as TrooperRig).bone_pos("head") + Vector3(0, 0.34, 0))
	_box.visible = Rect2(Vector2.ZERO, size).grow(30.0).has_point(head)
	_tip = Vector2(head.x, minf(head.y - 4.0, float(tags.tops.get(by.t.uid, head.y)) - 2.0))
	_box.reset_size()         # (a wrapped label knows its height a frame late)
	var s := _box.size
	var r := Rect2(clampf(_tip.x - s.x * 0.5, EDGE, maxf(EDGE, size.x - s.x - EDGE)), maxf(EDGE, _tip.y - 11.0 - s.y), s.x, s.y)
	for p in around:
		var q := p.get_global_rect().grow(6.0)
		if p.is_visible_in_tree() and q.intersects(r):
			r.position.x = q.end.x if r.get_center().x > q.get_center().x or q.position.x < s.x + EDGE else q.position.x - s.x
	_box.position = r.position.round()
	_box.queue_redraw()


## The little point under it, at whoever is talking.
func _draw_tip() -> void:
	var s := _box.size
	var x := clampf(_tip.x - _box.position.x, 18.0, s.x - 18.0)
	_box.draw_colored_polygon(PackedVector2Array([Vector2(x - 8, s.y - 1), Vector2(x + 8, s.y - 1), Vector2(x, s.y + 10)]), UITheme.LINE)
	_box.draw_colored_polygon(PackedVector2Array([Vector2(x - 5.5, s.y - 2.5), Vector2(x + 5.5, s.y - 2.5), Vector2(x, s.y + 6.5)]), Color(UITheme.PANEL, 1.0))


# ------------------------------------------------------------------ the words

## Which row of KillLines is his ("": he's one of the many).
static func id_of(t: Dictionary) -> String:
	var id := Cast.id_in(t)
	if id == "":
		id = String(t.get("id", ""))
	return id if KillLines.LINES.has(id) else ""


## Which lists fit what he just did, the most telling first.
static func about(u: Dictionary, droid: Dictionary, how: String, n := 1) -> Array:
	var out := []
	if n == 2:
		out.append("two")
	if n > 1:
		out.append("many")
	if how == "turret":
		out.append("turret")
	elif how in ["crit", "watch", "blast", "melee"]:
		out.append(how)
	var kind := "" if how == "turret" else DroidRig.kind_for(droid.t)
	if kind == "blade":
		kind = "commando"
	if kind in ["b2", "rocket", "droideka", "tactical", "commando", "sharp"]:
		out.append(kind)
	if int(u.hp) * 3 <= int(u.max_hp):
		out.append("hurt")
	if int(u.get("kills", 0)) >= 3:
		out.append("again")
	# The Hutts' and the pirates' men aren't machines.
	if how != "turret" and (droid.t.get("droid", false) and Voice.of(droid.t) != "clone3"):
		out.append("droid")
	return out


static func pick(id: String, fits: Array) -> String:
	var row: Dictionary = KillLines.LINES[id] if id != "" else KillLines.ANY
	var had: Array = _said.get_or_add(id, [])
	for f in fits:
		if f == "droid" or not row.has(f) or randf() > APT:
			continue
		var left := SoFar.open(row[f]).filter(func(l): return not l in had)
		if not left.is_empty():
			return _pick(left, had)
	var all: Array = SoFar.open(row.any + (row.get("droid", []) if "droid" in fits else []))
	var fresh := all.filter(func(l): return not l in had)
	if fresh.is_empty():
		had.clear()
		fresh = all
	return _pick(fresh, had)


## One of them he hasn't said yet, or any once he's said them all.
static func _pick_one(from: Array, had: Array) -> Array:
	var left := from.filter(func(l): return not l in had)
	if left.is_empty():
		had.clear()
		left = from
	had.append(left.pick_random())
	return had[-1]


static func _pick(from: Array, had: Array) -> String:
	var l: String = from.pick_random()
	had.append(l)
	return l
