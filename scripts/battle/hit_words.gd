class_name HitWords
extends Control
## The words over a man or a droid as something happens to him: "-3", "CRIT -4",
## "Miss", "Overwatch". Drawn on the picture, not in the world, so they are as
## big in a kill shot as from high above, and somebody at the edge of the picture
## still has his inside it.

const TALL := 25               # canvas units (a picture 720 high)
const RISE := 27.0             # canvas units, most of it in the first moments
const LASTS := 1.3             # game seconds: slow motion holds them longer
const FADES := 0.45            # ... the last of that
const POPS := 0.1
const MARGIN := Vector2(40, 40)
const OUT := 120.0             # so far out of the picture it is somebody else's story (from high above; close by, anybody out of it)
const CHEST := 1.1             # metres over his feet
const RIM := Color(0.01, 0.04, 0.08)

var battle: Node
var tags: UnitTags             # a word starts over what floats there already
var _words: Array = []         # {at, text, col, size, w, uid, t}
var _font := UITheme.font(700)


func _init() -> void:
	UITheme.fill(self)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## at: a point in the world. big: 1.0, more for a critical hit.
func add(at: Vector3, text: String, col: Color, big := 1.0) -> void:
	var uid = _whose(at)
	if uid != null:                # (close by, a metre over him would be out of the picture)
		at.y = minf(at.y, battle.view._units[uid].node.global_position.y + 2.05)
	if text.length() < 4:          # (a bare number is soon overlooked)
		big = maxf(big, 1.25)
	var px := roundi(TALL * (1.0 + (big - 1.0) * 0.8))
	_words.append({"at": at, "text": text, "col": col, "size": px, "t": 0.0, "uid": uid,
		"w": _font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x})
	queue_redraw()


func clear() -> void:
	_words.clear()
	queue_redraw()


## Whose tags it has to clear, or null.
func _whose(at: Vector3) -> Variant:
	for uid in battle.view._units:
		var n: Node3D = battle.view._units[uid].node
		if is_instance_valid(n) and Vector2(n.global_position.x - at.x, n.global_position.z - at.z).length() < 0.4:
			return uid
	return null


## Is he in the picture, if only his chest?
func _in_view(uid) -> bool:
	var v: Dictionary = battle.view._units.get(uid, {}) if uid != null else {}
	if v.is_empty() or not is_instance_valid(v.node):
		return false
	var cam: Camera3D = battle.view.camera
	var at: Vector3 = (v.node as Node3D).global_position + Vector3(0, CHEST, 0)
	return not cam.is_position_behind(at) and Rect2(Vector2.ZERO, size).has_point(cam.unproject_position(at))


func _process(delta: float) -> void:
	if _words.is_empty():
		return
	for i in range(_words.size() - 1, -1, -1):
		_words[i].t += delta
		if _words[i].t >= LASTS:
			_words.remove_at(i)
	queue_redraw()


func _draw() -> void:
	var view: BattleView = battle.view
	if _words.is_empty() or view == null or not view.visible:
		return
	var cam := view.camera
	var from_above := not view.aim.active()
	for i in _words.size():
		var w: Dictionary = _words[i]
		w.box = Rect2()
		if cam.is_position_behind(w.at):
			continue
		var p := cam.unproject_position(w.at)
		if not Rect2(Vector2.ZERO, size).grow(OUT if from_above else 0.0).has_point(p) and (from_above or not _in_view(w.uid)):
			continue
		if from_above and w.uid != null and tags.tops.has(w.uid):
			p.y = minf(p.y, float(tags.tops[w.uid]))
		var t: float = w.t
		p.y -= 6.0 + RISE * ease(clampf(t / LASTS, 0.0, 1.0), 0.3)
		p = p.clamp(MARGIN + Vector2(w.w * 0.5, w.size), size - MARGIN - Vector2(w.w * 0.5, 0.0))
		# (Two at one place stand over each other, the older one lower.)
		var box := Rect2(p.x - w.w * 0.5 - 4.0, p.y - w.size, w.w + 8.0, w.size + 2.0)
		for j in i:
			var other: Rect2 = _words[j].get("box", Rect2())
			if other.has_area() and other.intersects(box):
				box.position.y = other.position.y - box.size.y
		w.box = box
		p.y = box.position.y + w.size
		var a := minf(1.0, (LASTS - t) / FADES)
		var k := 1.0 + 0.35 * (1.0 - smoothstep(0.0, POPS, t))
		draw_set_transform(p - Vector2(0, w.size * 0.36), 0.0, Vector2(k, k))
		var o := Vector2(-w.w * 0.5, w.size * 0.36)
		draw_string_outline(_font, o, w.text, HORIZONTAL_ALIGNMENT_LEFT, -1, w.size, 7, Color(RIM, 0.9 * a * a))
		draw_string(_font, o, w.text, HORIZONTAL_ALIGNMENT_LEFT, -1, w.size, Color(w.col, a))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
