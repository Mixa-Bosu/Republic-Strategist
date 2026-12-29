class_name LiveBox
extends Control
## What somebody says in a scene that plays in real time (LiveStage), in a
## small box over his head: the look of the ones the crew talk in aboard
## (OverheadBox). It's drawn on the screen and not in the room, so you can read
## it from a camera in the far corner as well as from a step away, and when he
## is out of the picture it stays at the edge he's behind.

const WIDE := 340.0
const EDGE := 16.0
static var taken: Array[Rect2] = [Rect2(), Rect2()]  # corners of the picture with something else in them (the goal, the card that explains V)
const OVER := 13.0           # how far over the point it hangs
const OVER_HEAD := 0.26      # metres from the middle of his head up to that point
const BOBS := 0.06           # metres his head goes up and down as he walks: more than that and he gets up, or goes down
const HOLD := 1.15           # seconds a line stays once he's said it ...
const HOLD_LETTER := 0.013   # ... and this much more for every letter
const CPS := 32.0
## Where it can hang: over his head, over it but off to the right or the left,
## beside it, level with his face or higher up, or under his chin when they stand
## shoulder to shoulder. The first is best, as long as it covers nobody's face.
enum { OVER_HIM, OVER_R, OVER_L, BESIDE_R, BESIDE_L, HIGH_R, HIGH_L, UNDER }
const DEAR := [0.0, 12.0, 12.0, 26.0, 26.0, 30.0, 30.0, 44.0]

var man: LiveMan             # whose it is
var line: Speech
var t := 0.0                 # seconds since all his words are out
var over := true
var stays := 0.0
var on_air := false          # he's a hologram: it sounds like one
var hold := 1.0              # how much of that he takes ([pace])
var _box: PanelContainer
var _name: Label
var _words: Label
var _tip := Vector2.ZERO
var _at := Vector2.INF       # where it is now: it glides after him
var _fade := 0.0
var _off := false            # he's out of the picture
var _tall := 1.98
var _head := Vector3.INF     # from his boots to the middle of his head, without the bobbing of his steps
var _spot := -1              # where it hangs: SPOTS, or -1 for not known yet
var _along := 0.0            # out of the picture: how far along the edge from where he is
var _from := Vector3.INF     # where the camera was
var _look := 0.0             # seconds until it looks for a better one
var _new := 0                # frames until its words have settled in it (it's far too tall in the first)


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_box = PanelContainer.new()
	_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_box.add_theme_stylebox_override("panel", UITheme.speech_box(11))
	add_child(_box)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 0)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_box.add_child(col)
	_name = UITheme.title("", 15)
	col.add_child(_name)
	_words = UITheme.label("", 20, UITheme.TEXT, true)
	col.add_child(_words)
	draw.connect(_draw_tip)
	visible = false


func say(his: LiveMan, voice: String, shown: String, colour: Color, text: String, high := 1.98) -> void:
	hush()
	man = his
	_tall = high
	_head = Vector3.INF
	_name.text = shown
	_name.visible = shown != ""
	_name.add_theme_color_override("font_color", colour.lerp(UITheme.TEXT, 0.25))
	# (your own voice is in your ears, also while the picture is on another deck)
	line = Speech.type_out(_words, voice, text, {"cps": CPS, "at": his.rig if voice != "you" else null, "unit": 14.0, "radio": on_air})
	_words.text = line.plain
	_words.visible_characters = 0
	stays = HOLD + line.plain.length() * HOLD_LETTER
	var f := _words.get_theme_font("font")
	var w := f.get_multiline_string_size(line.plain, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x + 6.0
	_words.custom_minimum_size.x = w if w <= WIDE else clampf(w * 0.56, 200.0, WIDE)
	t = 0.0
	over = false
	_at = Vector2.INF
	_spot = -1
	_along = 0.0
	_look = 0.0
	_new = 3
	_fade = 0.0
	modulate.a = 0.0         # (tick puts it over his head first: it showed in the corner for a frame)
	visible = true


func typing() -> bool:
	return not over and line != null and line.typing()


## A click: all his words at once, and another one moves on.
func hurry() -> void:
	if typing():
		line.finish()
	else:
		t = stays


func hush() -> void:
	if line != null:
		line.stop()
	line = null
	over = true
	visible = false


## One frame. `cam` looks into the place, `shown` is how big its picture is
## on the screen, `heads` where everybody else's head is in it (z: how big).
func tick(delta: float, cam: Camera3D, shown: Vector2, picture: Vector2, heads := PackedVector3Array()) -> void:
	if over:
		if visible:
			_fade = move_toward(_fade, 0.0, delta / 0.2)
			modulate.a = _fade
			visible = _fade > 0.0
		return
	if man == null or man.rig == null or not is_instance_valid(man.rig):
		hush()
		return
	if line.typing():
		line.tick(delta)
	else:
		t += delta
	_fade = move_toward(_fade, 1.0, delta / 0.14)
	modulate.a = _fade
	if cam.global_position.distance_to(_from) > 1.5:
		# (another camera: a new spot at once, he's somewhere else in the picture)
		_at = Vector2.INF
		_head = Vector3.INF
		_spot = -1
		_along = 0.0
		_look = 0.0
	_from = cam.global_position
	if _new > 0:
		# (not shown until then: a long line's box stood there as tall as the screen for a moment)
		_new -= 1
		_fade = 0.0
		modulate.a = 0.0
		_at = Vector2.INF
		_head = Vector3.INF
		_spot = -1
		_look = 0.0
	var head := man.rig.global_position + Vector3(0, _tall, 0)
	if man.man != null and man.man.skeleton() != null:
		# (wherever it is: he kneels, sits, leans over something)
		var now := man.head() - man.rig.global_position
		var by := maxf(0.0, now.distance_to(_head) - BOBS) if _head != Vector3.INF else 0.0
		_head = now if _head == Vector3.INF else _head.lerp(now, 1.0 - exp(-(4.0 + 60.0 * by) * delta))
		if by > BOBS and _spot >= 0:
			_look = maxf(_look, 0.2)       # (it stays on the side of him it's on till he's there)
		head = man.rig.global_position + _head + Vector3(0, OVER_HEAD, 0)
	elif man.pose != "":
		# (he lies there: over his head, not over his belt)
		var e := man.eyes()
		if Vector2(e.x - man.rig.position.x, e.z - man.rig.position.z).length() > 0.45:
			head += Vector3(e.x - man.rig.position.x, 0.0, e.z - man.rig.position.z)
	var on := cam.global_transform.affine_inverse() * head
	var behind := on.z > -0.15
	var p := cam.unproject_position(head) * shown / picture
	if behind:
		# (over the edge he's nearest to, low down)
		p = Vector2(shown.x + 400.0 if on.x > 0.0 else -400.0, shown.y * 0.5)
	_box.reset_size()
	var s := _box.size
	var m := shown.y / 2.0 / tan(deg_to_rad(cam.fov * 0.5)) / maxf(0.2, -on.z)      # how many pixels a metre is
	var face := p + Vector2(0, OVER_HEAD * m)
	_off = behind or not Rect2(Vector2.ZERO, shown).grow(-14.0 if _off else 6.0).has_point(face)
	var to: Vector2
	if _off:
		# (he's out of the picture: at the edge he's behind, up or down it to
		# where nobody stands)
		_spot = -1
		var side := p.x < 0.0 or p.x > shown.x
		_look -= delta
		if _look <= 0.0:
			_look = 0.35
			var best := 0.0
			var least := INF
			for d: float in [0.0, -90.0, 90.0, -180.0, 180.0, -270.0, 270.0]:
				var c := absf(d) * 0.1 + _faces(Rect2(_at_edge(p, s, shown, side, d), s), heads)
				if c < least - 0.5:
					least = c
					best = d
			if absf(_along) * 0.1 + _faces(Rect2(_at_edge(p, s, shown, side, _along), s), heads) > least + (45.0 if _at != Vector2.INF else 0.0):
				_along = best
		to = _at_edge(p, s, shown, side, _along)
	else:
		# Nobody's face behind it: his own in a close look at him, where there's no
		# room over his head, or theirs when he says a lot and they stand round him.
		_look -= delta
		if _look <= 0.0:
			_look = 0.35
			var best := OVER_HIM
			var least := INF
			for i in DEAR.size():
				var c := _cost(i, p, face, m, s, shown, heads)
				if c < least - 0.5:
					least = c
					best = i
			if _spot == -1 or _cost(_spot, p, face, m, s, shown, heads) > least + 45.0:
				_spot = best
		to = _hang(_spot, p, face, m, s, shown)
		if _spot >= BESIDE_R:
			p = face
	_at = to if _at == Vector2.INF or _at.distance_to(to) > 460.0 else _at.lerp(to, 1.0 - exp(-(16.0 if _at.distance_to(to) < 60.0 else 9.0) * delta))
	_box.position = _at.round()
	_tip = p
	queue_redraw()


## Its corner in that spot. `p` is over his head, `face` in the middle of it,
## `m` how many pixels a metre is there.
func _hang(spot: int, p: Vector2, face: Vector2, m: float, s: Vector2, shown: Vector2) -> Vector2:
	var at := Vector2(p.x - s.x * 0.5, p.y - OVER - s.y)
	match spot:
		OVER_R: at.x = p.x - 34.0
		OVER_L: at.x = p.x + 34.0 - s.x
		BESIDE_R: at = Vector2(face.x + 0.21 * m + 16.0, face.y - s.y * 0.6)
		BESIDE_L: at = Vector2(face.x - 0.21 * m - 16.0 - s.x, face.y - s.y * 0.6)
		HIGH_R: at = Vector2(face.x + 0.21 * m + 16.0, face.y - s.y * 0.95)
		HIGH_L: at = Vector2(face.x - 0.21 * m - 16.0 - s.x, face.y - s.y * 0.95)
		UNDER: at.y = face.y + 0.3 * m + 16.0
	return _inside(at, s, shown)


func _at_edge(p: Vector2, s: Vector2, shown: Vector2, side: bool, along: float) -> Vector2:
	return _inside(_inside(Vector2(p.x - s.x * 0.5, p.y - OVER - s.y), s, shown) + (Vector2(0, along) if side else Vector2(along, 0)), s, shown)


func _inside(at: Vector2, s: Vector2, shown: Vector2) -> Vector2:
	at = Vector2(clampf(at.x, EDGE, maxf(EDGE, shown.x - s.x - EDGE)), clampf(at.y, 62.0, maxf(62.0, shown.y - s.y - 90.0)))
	for r in taken:
		if r.has_area() and Rect2(at, s).intersects(r):
			# (beside it or below, whichever is nearer)
			if r.end.x - at.x < r.end.y - at.y:
				at.x = r.end.x
			else:
				at.y = r.end.y
	return at


func _faces(r: Rect2, heads: PackedVector3Array) -> float:
	var c := 0.0
	for h in heads:
		if h.z > 7.0 and r.grow(h.z * 0.85 + 4.0).has_point(Vector2(h.x, h.y)):
			c += 60.0 + minf(h.z, 60.0) * 2.0
	return c


## How bad a spot is: over somebody's face, worse for a face that's near, and
## worst for his own.
func _cost(spot: int, p: Vector2, face: Vector2, m: float, s: Vector2, shown: Vector2, heads: PackedVector3Array) -> float:
	var r := Rect2(_hang(spot, p, face, m, s, shown), s)
	var c: float = DEAR[spot]
	if r.grow(0.13 * m).has_point(face):
		c += 400.0
	return c + _faces(r, heads)


## Is he done, and has it been up long enough to read?
func done() -> bool:
	return over or (not typing() and t >= stays * hold)


## The little point under it, at whoever is talking. At the edge it points
## out of the picture, his way.
func _draw_tip() -> void:
	if _box.size.x < 20.0:
		return
	var r := Rect2(_box.position, _box.size)
	# (his head is over the top of the picture, or under it: it points there)
	var level := _off and _tip.x > 0.0 and _tip.x < size.x
	if _off and not level or not _off and _spot >= BESIDE_R and _spot != UNDER:
		var left := _tip.x < r.get_center().x if _off else _spot == BESIDE_R or _spot == HIGH_R
		var x := r.position.x if left else r.end.x
		var d := -1.0 if left else 1.0
		var y := r.get_center().y if _off else clampf(_tip.y, r.position.y + 18.0, r.end.y - 18.0)
		draw_colored_polygon(PackedVector2Array([Vector2(x, y - 9), Vector2(x, y + 9), Vector2(x + 12.0 * d, y)]), UITheme.LINE)
		return
	var x := clampf(_tip.x, r.position.x + 18.0, r.end.x - 18.0)
	var up := -1.0 if level and _tip.y < r.position.y or not _off and _spot == UNDER else 1.0
	var y := r.position.y + 1.0 if up < 0.0 else r.end.y - 1.0
	draw_colored_polygon(PackedVector2Array([Vector2(x - 9, y), Vector2(x + 9, y), Vector2(x, y + 13 * up)]), UITheme.LINE)
	draw_colored_polygon(PackedVector2Array([Vector2(x - 6.5, y - 1.5 * up), Vector2(x + 6.5, y - 1.5 * up), Vector2(x, y + 9.5 * up)]), Color(UITheme.PANEL, 1.0))
