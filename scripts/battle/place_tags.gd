class_name PlaceTags
extends Control
## The names of the things on the field you can use, and of what you are there
## for: small chips of one size over them. A thing nobody is near only has its
## sign; its name comes when one of your men is close to it or it is pointed at.
## They are for the camera high above: down among the men there are none.

const TALL := 12               # canvas units, as all of these
const NEAR := 2                # tiles
const BACK := Color(0.01, 0.07, 0.13, 0.74)

var battle: Node
var tags: UnitTags             # what floats over the units has first call on the room
var _all: Array = []
var _look_again := 0.0
var _backs := {}               # colour -> the box behind a chip
var _icons := {}               # (held here: a picture nobody holds is let go again before it is drawn)
var _open := {}                # a place -> how much of its name is out, 0 to 1
var _font := UITheme.font(600)


func _init() -> void:
	UITheme.fill(self)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(delta: float) -> void:
	if not is_visible_in_tree() or battle == null or battle.view == null:
		return
	_look_again -= delta
	if _look_again <= 0.0:
		_look_again = 0.2
		_all = battle.view.places()
	for p: Dictionary in _all:
		_open[p.id] = move_toward(float(_open.get(p.id, 0.0)), 1.0 if _named(p) else 0.0, delta / 0.18)
	queue_redraw()


func _named(p: Dictionary) -> bool:
	if p.get("goal", false) or p.cell == battle.hover_cell:
		return true
	return not p.get("used", false) and battle.units.any(func(u): return u.side == Game.REPUBLIC and int(u.hp) > 0 and battle._cheb(u.cell, p.cell) <= NEAR)


func _draw() -> void:
	if battle == null or battle.view == null or battle.view.marks_in < 1.0:
		return
	var cam: Camera3D = battle.view.camera
	for p: Dictionary in _all:
		var k := smoothstep(0.0, 1.0, float(_open.get(p.id, 0.0)))
		if p.get("used", false) and k <= 0.0 or cam.is_position_behind(p.at):
			continue
		var icon := _icon(p.icon)
		if icon == null and k <= 0.0:
			continue
		var long := _font.get_string_size(p.text, HORIZONTAL_ALIGNMENT_LEFT, -1, TALL).x
		var sign_ := 17.0 if icon != null else 5.0
		var w := sign_ + (long + 7.0) * k + (3.0 if k < 0.5 else 0.0)
		var at: Vector2 = cam.unproject_position(p.at)
		var box: Rect2 = tags._room(Rect2(at.x - w * 0.5, at.y - 20.0, w, 19.0), 60.0)
		if not Rect2(Vector2.ZERO, size).intersects(box):
			continue
		tags.boxes.append(box)
		var dim := 0.5 if p.get("used", false) else 1.0
		var col := Color(p.col, dim)
		draw_style_box(_back(Color(col, 0.55 * dim)), box)
		if icon != null:
			draw_texture_rect(icon, Rect2(box.position + Vector2(4, 3.5), Vector2(12, 12)), false, col)
		if k > 0.0:
			var ink := Color(p.col).lightened(0.4)
			draw_string(_font, box.position + Vector2(sign_ + 2.0, 14.0), p.text, HORIZONTAL_ALIGNMENT_LEFT, w - sign_ - 3.0, TALL, Color(ink, k * k * dim))


func _icon(id: String) -> Texture2D:
	if id == "":
		return null
	if not _icons.has(id):
		_icons[id] = UITheme.line_tex(id)
	return _icons[id]


func _back(rim: Color) -> StyleBoxFlat:
	if not _backs.has(rim):
		_backs[rim] = UITheme.box(BACK, rim, 5)
	return _backs[rim]
