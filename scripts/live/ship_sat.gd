class_name ShipSat
extends RefCounted
## What one man does with his hands while he sits, in the scenes aboard
## (ink2.txt): eats his dinner, leaves it, finishes a letter, fills in a form,
## writes in a book on his knee, breaks a ration bar in half, cleans a rifle.
## ShipActs makes one for him and ticks it; his hands are ShipHands'.
##
##   [do dinner ID]           a tray before him on the table, and he eats
##   [do dinner ID left]      the same, and he doesn't touch it
##   [do dinner ID aside]     pushed away to his left, for what he's writing
##   [do dinner ID FROM]      FROM puts the tray he carries down beside him, he draws it before him, and he eats
##   [do dinner ID off]       he stops eating (the tray stays)
##   [do letter ID]           a sheet of paper: he's writing the last line of it
##   [do form ID]             the same with one of Vale's
##   [do margin ID]           his handbook open on his knee, a pencil "?" in the margin
##   [do margin ID write]     he takes his pencil, and answers it              [wait_cue margin]
##   [do halve ID]            a ration bar out of his pocket, broken in two    [wait_cue halve]
##   [do clean ID]            a rifle over his knees and a cloth, the next one beside him
##
## His own frame: x to his left, y up, z ahead. A page has x to the right as he
## reads it, y up out of it, z down towards him.

const OUT := CrewMeal.TRAY_OUT             # how far ahead of him a tray is on the table
const LAP := Vector3(0.0, 0.660, 0.325)
const BITE := 2.3
const BITES := 14.0
const PENCIL := 0.118
const LETTER := ["Dumpling,", "You said nobody reads a", "letter this long. So I", "kept going."]
const LAST := "You can read it now."
const FORM := ["Name", "Number", "Unit", "Last seen"]
const IN_FORM := "With us."
const ANSWER := ["Like", "you", "did."]
const LEAD := Color("4b4a4c")

var acts: ShipActs
var m: LiveMan
var h: ShipHands
var what := ""
var t := 0.0
var things: Array = []                     # nodes of his
var _bowl: Node3D
var _mug: Node3D
var _spoon: Node3D
var _tray: Node3D
var _food := 1.0
var _bite := -1.0
var _wait := 0.8
var _bites := 0
var _spoons := false                       # his right hand is on it
var _page: Node3D
var _pencil: Node3D
var _strokes: Array = []                   # what he writes: page points, in metres
var _long := 0.0                           # how far that is for the pencil, lifts and all
var _at := 0.0
var _pace := 0.040                         # metres of line in a second
var _ink: MeshInstance3D
var _drawn := -1
var _tip := Vector3(-0.05, -0.05, 0.05)    # from his palm to the point of the pencil, in his frame
var _writes := false
var _rest := 0.0
var _said := false
var _bar: Array = []
var _mouth := Vector3.ZERO                 # in his head bone
var _rng := RandomNumberGenerator.new()


func _init(a: ShipActs, man: LiveMan) -> void:
	acts = a
	m = man
	h = ShipHands.of(man)
	_rng.seed = hash(man.id)
	var sk := h.rig.skeleton()
	var i := int(h.rig._bone.get("head", -1))
	if i >= 0:
		var root := h.rig.global_transform.affine_inverse() * sk.global_transform
		_mouth = sk.get_bone_global_rest(i).affine_inverse() * (root.affine_inverse() * CrewMeal.MOUTH)


func cue(called: String, how: String) -> void:
	match called:
		"dinner":
			if how == "off":
				_writes = false
				_spoons = false
				what = "left"
				_on_table("r")
				h.lean = 0.0
				return
			if _tray == null:
				_lay(Vector3(0.36, 0, 0.03) if how == "aside" else Vector3.ZERO)
				if not how in ["", "left", "aside"] and acts.man(how) != null:
					_on_table("l")
					_set_down(acts.man(how))
					return
			what = "left" if how in ["left", "aside"] else "eats"
			h.lean = 8.0 if what == "eats" else 0.0
			if how != "aside":
				_on_table("l", 0.05)
				_on_table("r", 0.05)
		"letter":
			_sheet(LETTER, LAST, 0.0062, Vector2(0.148, 0.205))
		"form":
			_sheet(FORM, IN_FORM, 0.0070, Vector2(0.160, 0.215))
		"margin":
			if how == "write":
				_answers()
			else:
				_book()
		"halve":
			_halve()
		"clean":
			_rifle()


func gone() -> void:
	for n in things:
		if is_instance_valid(n):
			h.drop(n)
			n.queue_free()
	things.clear()
	h.free_up()
	h.lean = 0.0


func _put(n: Node3D) -> Node3D:
	acts.place.add_child(n)
	LiveStage.show_up(n)
	things.append(n)
	return n


## Where he is, stood upright: a table doesn't sway with him.
func _me() -> Transform3D:
	return Transform3D(m.rig.global_transform.basis.orthonormalized(), m.rig.global_position)


func _floor() -> float:
	return acts.stage.floor_y(m.pos())


func tick(delta: float) -> void:
	if m == null or not is_instance_valid(m.rig):
		return
	t += delta
	match what:
		"eats":
			_eat(delta)
	if _pencil != null and _writes:
		_write(delta)


# ---------------------------------------------------------------- his dinner

func _lay(off := Vector3.ZERO) -> void:
	_tray = _put(MessHall.tray())
	_bowl = _put(MessHall.bowl())
	_spoon = _bowl.get_node("Spoon")
	_bowl.remove_child(_spoon)
	_put(_spoon)
	_mug = _put(MessHall.mug())
	var me := _me()
	var at := Transform3D(me.basis, Vector3(0, _floor() + MessHall.TABLE_Y, 0) + Vector3(me.origin.x, 0, me.origin.z) + me.basis * (off + Vector3(0, 0, OUT)))
	_tray.global_transform = at
	_bowl.global_transform = at * Transform3D(Basis.IDENTITY, MessHall.BOWL_AT)
	_mug.global_transform = at * Transform3D(Basis.IDENTITY, MessHall.MUG_AT)
	MessHall.fill(_bowl, _food)
	h.keep(_spoon, _spoon_at)


## Out of another man's hands: he bends down and puts it on the table beside
## the one who sits, on the side he stands; that one draws it before him.
func _set_down(from: LiveMan) -> void:
	var o := ShipHands.of(from)
	var was: Transform3D = from.thing.global_transform.orthonormalized() if from.thing is Node3D and is_instance_valid(from.thing) else from.rig.global_transform * Transform3D(Basis.IDENTITY, Vector3(0, 1.0, 0.36))
	from.carry("off")
	o.takes_over()
	what = "left"
	var home := _tray.global_transform
	var me := _me()
	var side := -1.0 if (me.affine_inverse() * from.rig.global_position).x < 0.0 else 1.0
	var beside := home.translated(me.basis.x * side * 0.35)
	var parts := [_tray, _bowl, _mug]
	var local := parts.map(func(n: Node3D): return home.affine_inverse() * n.global_transform)
	var on := {"at": was, "rests": 0.0}
	var lay := func(x: Transform3D) -> void:
		on.at = x
		for i in 3:
			(parts[i] as Node3D).global_transform = x * (local[i] as Transform3D)
	lay.call(was)
	for k: float in [1.0, -1.0]:
		o.to("l" if k > 0.0 else "r", "tray", func(): return CrewHands.on_tray(from.rig.global_transform.affine_inverse() * (on.at as Transform3D), k, on.rests), 0.01, CrewHands.TRAY_ELBOW)
	o.lean = 24.0
	var looks := [from.look, m.look]
	from.look = beside.origin
	# (out over the table first, then down)
	await acts._go(1.0, func(u: float):
		var x := was.interpolate_with(beside, u)
		x.origin.y = lerpf(was.origin.y, beside.origin.y, smoothstep(0.25, 1.0, u))
		on.rests = smoothstep(0.75, 1.0, u)
		lay.call(x))
	Sfx.play_from("tray", acts.place, beside.origin, -16.0, 0.1, 1.0)
	var pulls := "r" if side < 0.0 else "l"
	h.to(pulls, "rim", func():
		var x := m.rig.global_transform.affine_inverse() * (on.at as Transform3D)
		return [x * Vector3(0.082 if side < 0.0 else -0.165, 0.032, -0.128), x.basis * Vector3(0.0, -0.22, 0.97), x.basis * Vector3(0.0, -1.0, -0.15), 0.25], 0.5, Vector3(1.0, -0.5, -0.3))
	await acts.wait(0.12)
	o.free_up()
	o.lean = 0.0
	from.look = looks[0]
	m.look = home.origin
	await acts.wait(0.45)
	await acts._go(0.75, func(u: float): lay.call(beside.interpolate_with(home, u)))
	m.look = looks[1]
	h.lean = 8.0
	_wait = 0.9
	what = "eats"


func _lips() -> Vector3:
	var sk := h.rig.skeleton()
	var i := int(h.rig._bone.get("head", -1))
	return sk.global_transform * sk.get_bone_global_pose(i) * _mouth


func _spoon_at() -> Transform3D:
	var b := _me().basis
	var bowl := _bowl.global_transform
	var rest := MessHall.SPOON_REST.normalized()
	var lying := bowl * MessHall.spoon_lies()
	if _bite < 0.2:
		return lying
	var round := PI * CrewMeal._ease(_bite, 0.35, 0.8)
	var in_it := bowl * Vector3(0.012 * cos(round) - 0.01, 0.012 + 0.02 * _food + 0.012 * sin(round), 0.012 + 0.03 * sin(round))
	var k := CrewMeal._ease(_bite, 0.75, 1.35) - CrewMeal._ease(_bite, 1.6, 2.2)
	var tip := in_it.lerp(_lips(), k) + b * Vector3(-0.02, 0.03, 0.05) * sin(PI * k)
	var dir := b * rest.slerp(Vector3(-0.6, -0.34, 0.72).normalized(), k)
	return lying.interpolate_with(Transform3D(Basis.looking_at(-dir, Vector3.UP), tip), CrewMeal._ease(_bite, 0.2, 0.55) - CrewMeal._ease(_bite, 1.95, 2.28))


## A hand on the table, beside his tray.
func _on_table(side: String, takes := 0.7) -> void:
	var s := 1.0 if side == "l" else -1.0
	h.to(side, "table", func(): return [Vector3(s * 0.235, _floor() + MessHall.TABLE_Y + 0.04 - m.rig.global_position.y, 0.41), Vector3(-s * 0.72, -0.06, 0.68), Vector3(s * 0.05, -1.0, 0.0), 0.22], takes, Vector3(1.0, -0.35, -0.2))


func _on_spoon() -> Array:
	var x := m.rig.global_transform.affine_inverse() * _spoon_at()
	return [x * Vector3(0.012, 0.012, 0.115), (x.basis * Vector3(-0.25, 0.10, -0.9)).normalized(), Vector3(0.45, -0.75, 0.25).normalized(), 0.62]


func _eat(delta: float) -> void:
	if _wait <= 0.6 and not _spoons:
		_spoons = true
		h.to("r", "spoon", _on_spoon, 0.6, Vector3(0.75, -0.8, -0.35))
	if not h.busy("l"):
		_on_table("l")
	if _bite >= 0.0:
		var was := _bite
		_bite += delta
		if was < 0.8 and _bite >= 0.8:
			_food = maxf(0.0, _food - 1.0 / BITES)
			MessHall.fill(_bowl, _food)
			Sfx.play_from("spoon_bowl_%d" % (1 + _bites % 3), acts.place, _bowl.global_position, -20.0, 0.08, 1.5)
			_bites += 1
		h.lean = 8.0 + (7.0 if _bite > 0.3 and _bite < 2.0 else 0.0)
		if _bite >= BITE:
			_bite = -1.0
			_wait = _rng.randf_range(0.1, 0.5) if _bites % 3 != 0 else _rng.randf_range(1.0, 1.8)
		return
	_wait -= delta
	if _wait <= 0.0 and _food > 0.03:
		_bite = 0.0


# ---------------------------------------------------------------- paper

## Something to write on before him on the table, most of it written.
func _sheet(lines: Array, last: String, tall: float, size: Vector2) -> void:
	what = "writes"
	var me := _me()
	_page = _put(Node3D.new())
	var turn := Basis(Vector3.UP, 0.16)
	_page.global_transform = Transform3D(me.basis * Basis(Vector3.UP, PI) * turn, Vector3(me.origin.x, _floor() + MessHall.TABLE_Y + 0.002, me.origin.z) + me.basis * Vector3(-0.045, 0, OUT - 0.05))
	var paper := StandardMaterial3D.new()
	paper.albedo_color = Color("dcd3bd")
	paper.roughness = 0.95
	VetKit.box(_page, Vector3(size.x, 0.0014, size.y), Vector3(0, 0, 0), paper)
	LiveStage.show_up(_page)
	var done := []
	var left := -size.x / 2.0 + 0.012
	for i in lines.size():
		done.append_array(_hand(lines[i], Vector3(left, 0.0, -size.y / 2.0 + 0.030 + i * tall * 2.5), tall))
	_mesh(done, LEAD)
	_strokes = _hand(last, Vector3(left, 0.0, -size.y / 2.0 + 0.030 + lines.size() * tall * 2.5), tall)
	_start()
	_at = _long * 0.10
	_pace = 0.020
	_writes = true


## A handbook open on his knee, and what somebody wrote beside the print.
func _book() -> void:
	what = "book"
	_page = _put(Node3D.new())
	var b := VetAboardThings.handbook()
	_page.add_child(b)
	b.position = Vector3(VetAboardThings.WIDE / 2.0, -VetAboardThings.THICK / 2.0, 0)
	VetAboardThings.fold(b, 1.0)
	LiveStage.show_up(_page)
	var lies := Transform3D(Basis(Vector3.UP, PI) * Basis(Vector3.RIGHT, -0.24), LAP)
	h.keep(_page, func() -> Transform3D: return m.rig.global_transform * lies)
	_mesh(_hand("?", _margin(-0.030), 0.017), LEAD)
	h.to("l", "holds", func():
		var x := lies
		return [x * Vector3(-0.155, 0.004, 0.030), Vector3(-0.42, 0.0, 0.90), Vector3(-0.30, -0.95, 0.0), 0.2], 0.8, Vector3(0.95, -0.5, -0.25))
	_lies = lies
	_beside()
	h.lean = 10.0
	m.look = _page.global_position


## His right hand on the book's edge.
func _beside() -> void:
	h.to("r", "rests", func(): return [_lies * Vector3(0.165, 0.002, 0.075), Vector3(0.30, -0.12, 0.93), Vector3(0.35, -0.93, 0.0), 0.35], 0.8, Vector3(0.95, -0.5, -0.25))


## Down the outer edge of the right-hand page.
func _margin(z: float) -> Vector3:
	return Vector3(VetAboardThings.WIDE - 0.050, 0.0, z)


func _answers() -> void:
	if _page == null:
		_book()
	_strokes = []
	for i in ANSWER.size():
		_strokes.append_array(_hand(ANSWER[i], _margin(-0.008 + i * 0.0165) + Vector3(-0.004, 0, 0), 0.0085))
	_start()
	_writes = true
	_rest = 0.8
	h.lean = 11.0


## One line of a hand's strokes on the page.
func _hand(text: String, at: Vector3, tall: float) -> Array:
	var out := []
	for line: PackedVector2Array in BookPages.hand(text, 0.06).strokes:
		var pts := PackedVector3Array()
		for p in line:
			pts.append(at + Vector3(p.x * tall, 0.0011 + _bends(at.x + p.x * tall), p.y * tall))
		out.append(pts)
	return out


## An open book's page isn't flat.
func _bends(x: float) -> float:
	return absf(x) * tan(0.16) + 0.0015 if what == "book" else 0.0


func _start() -> void:
	_pencil = _put(make_pencil())
	_ink = MeshInstance3D.new()
	_ink.material_override = _lead(LEAD)
	_page.add_child(_ink)
	LiveStage.show_up(_ink)
	_long = 0.0
	var was: Vector3 = _strokes[0][0]
	for s: PackedVector3Array in _strokes:
		_long += was.distance_to(s[0]) * 0.6
		for i in s.size() - 1:
			_long += s[i].distance_to(s[i + 1])
		was = s[s.size() - 1]
	h.keep(_pencil, _pencil_at)
	h.pen["r"] = 1.0
	h.to("r", "pencil", _writing, 0.8, Vector3(0.85, -0.55, -0.25))
	if what != "book":
		h.to("l", "sheet", func():
			var x := m.rig.global_transform.affine_inverse() * _page.global_transform
			return [x * Vector3(-0.068, 0.012, 0.075), Vector3(-0.55, -0.10, 0.83), Vector3(0.12, -0.99, 0.0), 0.12], 0.7, Vector3(0.95, -0.45, -0.25))
		h.lean = 15.0
	m.look = _page.global_position


static func make_pencil() -> Node3D:
	var n := Node3D.new()
	n.name = "Pencil"
	VetKit.lathe(n, [[0.0003, 0.0], [0.0009, 0.004]], Models.mat(Color("2b2a2c"), 0.0, 0.8), Vector3.ZERO, 8)
	VetKit.lathe(n, [[0.0009, 0.004], [0.0034, 0.018]], Models.mat(Color("b98f5e"), 0.0, 0.9), Vector3.ZERO, 8)
	VetKit.lathe(n, [[0.0036, 0.018], [0.0037, PENCIL - 0.012]], Models.mat(Color("3d5a70"), 0.0, 0.6), Vector3.ZERO, 8)
	VetKit.lathe(n, [[0.0038, PENCIL - 0.012], [0.0038, PENCIL], [0.0, PENCIL]], Models.mat(Color("9aa0a6"), 0.7, 0.4), Vector3.ZERO, 8)
	return n


## Where the point is, on the page: along the strokes, and up between them.
func _nib() -> Vector3:
	var left := _at
	var was: Vector3 = _strokes[0][0]
	for s: PackedVector3Array in _strokes:
		var hop := was.distance_to(s[0]) * 0.6
		if left < hop:
			var k := left / maxf(hop, 0.00001)
			return was.lerp(s[0], k) + Vector3(0, sin(PI * k) * 0.0025, 0)
		left -= hop
		for i in s.size() - 1:
			var d := s[i].distance_to(s[i + 1])
			if left < d:
				return s[i].lerp(s[i + 1], left / maxf(d, 0.00001))
			left -= d
		was = s[s.size() - 1]
	return was + Vector3(0.012, 0.012, 0.004)


func _write(delta: float) -> void:
	if _rest > 0.0:
		_rest -= delta
	elif _at <= 0.0 and _far > 0.03:
		pass                                # (his hand isn't there yet)
	elif _at < _long:
		var was := _at
		_at = minf(_long, _at + _pace * delta)
		# (he stops to think, now and then)
		if what != "book" and floorf(_at / 0.075) > floorf(was / 0.075):
			_rest = _rng.randf_range(0.25, 0.9)
		_ink_so_far()
	elif not _said:
		_said = true
		acts.place.done.emit("margin" if what == "book" else "write")
		h.lean = 7.0
		if what == "book":
			_beside()


func _ink_so_far() -> void:
	var n := int(_at / 0.0006)
	if n == _drawn:
		return
	_drawn = n
	var left := _at
	var out := []
	var was: Vector3 = _strokes[0][0]
	for s: PackedVector3Array in _strokes:
		left -= was.distance_to(s[0]) * 0.6
		if left <= 0.0:
			break
		var pts := PackedVector3Array([s[0]])
		for i in s.size() - 1:
			var d := s[i].distance_to(s[i + 1])
			if left < d:
				pts.append(s[i].lerp(s[i + 1], maxf(left, 0.0) / maxf(d, 0.00001)))
				left = 0.0
				break
			pts.append(s[i + 1])
			left -= d
		out.append(pts)
		was = s[s.size() - 1]
		if left <= 0.0:
			break
	_ink.mesh = _lines(out)


func _mesh(strokes: Array, col: Color) -> void:
	var n := MeshInstance3D.new()
	n.mesh = _lines(strokes)
	n.material_override = _lead(col)
	_page.add_child(n)
	LiveStage.show_up(n)


static func _lead(col: Color) -> StandardMaterial3D:
	var a := StandardMaterial3D.new()
	a.albedo_color = col
	a.roughness = 0.7
	a.cull_mode = BaseMaterial3D.CULL_DISABLED
	return a


## Lines on a page, as thin flat strips.
static func _lines(strokes: Array) -> ArrayMesh:
	var v := PackedVector3Array()
	var nn := PackedVector3Array()
	for s: PackedVector3Array in strokes:
		for i in s.size() - 1:
			var way := s[i + 1] - s[i]
			if way.length() < 0.00001:
				continue
			way = way.normalized()
			var side := way.cross(Vector3.UP).normalized() * 0.00042
			var a := s[i] - way * 0.0002
			var b := s[i + 1] + way * 0.0002
			for p in [a - side, b - side, b + side, a - side, b + side, a + side]:
				v.append(p)
				nn.append(Vector3.UP)
	var mesh := ArrayMesh.new()
	if v.is_empty():
		return mesh
	var ar := []
	ar.resize(Mesh.ARRAY_MAX)
	ar[Mesh.ARRAY_VERTEX] = v
	ar[Mesh.ARRAY_NORMAL] = nn
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, ar)
	return mesh


## His hand, so that the pencil in it is on the line.
func _writing() -> Array:
	var x := m.rig.global_transform.affine_inverse() * _page.global_transform
	var nib := x * _nib()
	if _said:
		nib += Vector3(0, 0.012, 0)
	# (his hand glides along, his fingers do the small of it)
	_slow = nib if _slow == Vector3.INF else _slow.lerp(nib, 0.12)
	return [_slow - _tip, Vector3(0.42, -0.38, 0.82), Vector3(0.62, -0.74, -0.08), 0.6]


var _slow := Vector3.INF
var _far := 1.0                            # the pencil from where it is to write
var _lies := Transform3D.IDENTITY          # the book on his knee


## In his fingers, and its point on the line.
func _pencil_at() -> Transform3D:
	var held := PenHand.lies(h.rig)
	_tip = _tip.lerp(m.rig.global_transform.basis.orthonormalized().inverse() * (held.origin - h.rig.palm_point("r")), 0.2)
	var nib := _page.global_transform * _nib()
	_far = nib.distance_to(held.origin)
	var on := 1.0 - smoothstep(0.02, 0.07, _far)
	var tip := held.origin.lerp(nib, on)
	return PenHand.along(tip, held * Vector3(0, 0.07, 0) - tip)


# ---------------------------------------------------------------- half of it each

func _head() -> Vector3:
	return m.rig.global_transform.affine_inverse() * h.rig.bone_pos("head")


func _halve() -> void:
	what = "halves"
	h.lean = 4.0
	h.to("r", "pocket", func(): return [_head() * Vector3(0.6, 1, 0.6) + Vector3(0.105, -0.345, 0.165), Vector3(0.86, -0.42, 0.1), Vector3(0.0, 0.1, -1.0), 0.35], 0.75, Vector3(0.75, -0.75, -0.1))
	await acts.wait(1.05)
	for s in [1.0, -1.0]:
		var n := _put(_half())
		_bar.append(n)
	var before := func() -> Transform3D:
		return m.rig.global_transform * Transform3D(Basis(Vector3.RIGHT, 0.5), _head() * Vector3(0.6, 1, 0.5) + Vector3(0, -0.235, 0.28))
	var gap := [0.0, 0.0]
	var half_at := func(s: float) -> Transform3D:
		return (before.call() as Transform3D) * Transform3D(Basis(Vector3.BACK, -s * float(gap[1])), Vector3(s * (0.036 + float(gap[0])), 0, 0))
	# (out of his pocket in one piece, in his right hand)
	var palm := func() -> Transform3D: return h.palm("r") * Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(0.0, 0.016, 0.055))
	for i in 2:
		var s: float = [1.0, -1.0][i]
		h.keep(_bar[i], func() -> Transform3D: return (palm.call() as Transform3D) * Transform3D(Basis.IDENTITY, Vector3(s * 0.036, 0, 0)))
	Sfx.play_from("job_cloth", acts.place, m.rig.global_position + Vector3.UP, -10.0, 0.1, 1.0)
	await acts.wait(0.15)
	var inv := func() -> Transform3D: return m.rig.global_transform.affine_inverse()
	for i in 2:
		var s: float = [1.0, -1.0][i]
		h.to("l" if s > 0.0 else "r", "bar", func():
			var x: Transform3D = (inv.call() as Transform3D) * (half_at.call(s) as Transform3D)
			return [x * Vector3(s * 0.020, -0.012, -0.022), (x.basis * Vector3(-s * 0.50, 0.16, 0.85)).normalized(), (x.basis * Vector3(-s * 0.86, 0.42, -0.30)).normalized(), 0.46], 0.85, Vector3(0.9, -0.8, -0.2))
	await acts.wait(0.35)
	for i in 2:
		var s: float = [1.0, -1.0][i]
		h.keep(_bar[i], func() -> Transform3D: return half_at.call(s), Transform3D.IDENTITY, 0.55)
	m.look = (before.call() as Transform3D).origin
	await acts.wait(1.35)
	# snap
	var from := acts.t
	Sfx.play_from("tray", acts.place, m.rig.global_position + Vector3.UP, -26.0, 0.1, 2.4)
	while acts.t < from + 0.9:
		var u := acts.t - from
		gap[1] = 0.55 * CrewMeal._ease(u, 0.0, 0.18) - 0.38 * CrewMeal._ease(u, 0.3, 0.85)
		gap[0] = 0.012 * CrewMeal._ease(u, 0.10, 0.2) + 0.052 * CrewMeal._ease(u, 0.22, 0.85)
		await acts.ticked
	acts.place.done.emit("halve")


## Half a ration bar: the wrapper torn open, the end of it broken.
static func _half() -> Node3D:
	var n := Node3D.new()
	n.name = "Half"
	var foil := Models.mat(Color("c3c9cf"), 0.5, 0.35)
	var oats := Models.mat(Color("8a6238"), 0.0, 0.9)
	var a := Node3D.new()
	n.add_child(a)
	a.scale = Vector3.ONE * 1.2
	RoomDressing._box(a, Vector3(0.050, 0.018, 0.040), Vector3(0.010, 0, 0), foil)
	RoomDressing._box(a, Vector3(0.020, 0.0155, 0.036), Vector3(-0.024, 0, 0), oats)
	return n


# ---------------------------------------------------------------- a rifle, and then another

func _rifle() -> void:
	what = "cleans"
	h.lean = 13.0
	var gun := _put(RoomDressing.weapon("dc15a"))
	var next := _put(RoomDressing.weapon("dc15s"))
	next.global_transform = m.rig.global_transform * Transform3D(Basis(Vector3.UP, -PI / 2.0 + 0.25) * Basis(Vector3.BACK, PI / 2.0), Vector3(0.52, 0.485, -0.02))
	var rag := _put(Node3D.new())
	VetKit.box(rag, Vector3(0.075, 0.012, 0.095), Vector3.ZERO, LiveSet.worn(Color("a59b83"), 0.5, 0.7, 0.95, 0.0, 0.0), Vector3(6, 10, 4))
	LiveStage.show_up(rag)
	var over := Transform3D(Basis(Vector3.UP, -PI / 2.0) * Basis(Vector3.BACK, PI / 2.0 - 0.25), Vector3(0.02, 0.715, 0.27))
	h.keep(gun, func() -> Transform3D: return m.rig.global_transform * over)
	h.to("l", "gun", func(): return [Vector3(0.26, 0.70, 0.27), Vector3(-0.2, 0.1, 0.95), Vector3(0.0, 1.0, 0.0), 0.6], 0.7, Vector3(0.9, -0.8, -0.3))
	h.to("r", "rag", func():
		var u := sin(t * 2.6) * (0.10 + 0.03 * sin(t * 0.7))
		return [Vector3(-0.10 + u, 0.752, 0.275), Vector3(0.55, -0.1, 0.83), Vector3(0.0, -1.0, 0.0), 0.35], 0.7, Vector3(0.95, -0.55, -0.3))
	h.keep(rag, "r", Transform3D(Basis.IDENTITY, Vector3(0, 0.008, 0.03)))
	m.look = m.rig.global_transform * Vector3(-0.05, 0.72, 0.28)
