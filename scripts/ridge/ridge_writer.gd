class_name RidgeWriter
extends RefCounted
## A man on a crate with a board on his knee and a sheet of paper on it. He
## writes, line after line, looks up now and then at whoever is about, and goes
## on; when the sheet is full he reads it over.
##
##   var w := RidgeWriter.new(place, man)      man: VetLiftMan
##   w.sits(where)                 the middle of the crate's top edge under him, +z the way he looks
##   w.looks_up = func(): return point      at what, now and then
##   w.tick(dt)                    before the man's own tick
##   w.gets_up()                   the board and the pencil are gone

const HIPS := Vector3(0, 0.118, 0.03)           ## over what he sits on
const BOARD := Vector3(0.035, 0.245, 0.375)     ## ... and the board on his thighs
const TIPPED := 24.0                            ## degrees, towards him
const HAND := 0.048                             ## metres a second his pencil goes
const LINE_OVER := 0.35                         ## seconds from one line to the next

var man: VetLiftMan
var rig: TrooperRig
var sheet: Node3D
var pencil: Node3D
var looks_up := Callable()
var leg_out := false             ## his left one doesn't bend
var _place: Node3D
var _top := Transform3D.IDENTITY
var _strokes: Array[PackedVector2Array]
var _long: Array[float] = []
var _on := 0                     # which stroke, and how far along it
var _far := 0.0
var _hop := 0.0                  # till he's at the next
var _from := Vector2.ZERO
var _done: Array = []
var _ink: MeshInstance3D         # what's written, and the word he's at
var _word: MeshInstance3D
var _tip := Vector3(-0.05, -0.05, 0.05)       # from his palm to the point, in his own space
var _up := 0.0                   # seconds he goes on looking up
var _next_up := 4.0
var _works := false


func _init(p: Node3D, m: VetLiftMan) -> void:
	_place = p
	man = m
	rig = m.rig


func sits(top: Transform3D) -> void:
	_top = top
	var yaw := top.basis.get_euler().y
	var deg := rad_to_deg(yaw)
	var floor_ := top * Vector3(0, -RidgeMedicKit.seat_high(), 0)
	man.leave(0.01)
	man.done_with()
	rig.position = floor_
	rig.rotation = Vector3(0, yaw, 0)
	rig.end_gesture()
	man.take(0.01)
	man.base("gest/idle_neutral", 0.0)
	man.seat(HIPS + Vector3.UP * RidgeMedicKit.seat_high(), 0.01)
	man.foot("r", floor_ + top.basis * Vector3(-0.13, 0, 0.42), deg - 9.0, 0.01, 0.0)
	man.foot("l", floor_ + top.basis * (Vector3(0.17, 0, 0.74) if leg_out else Vector3(0.15, 0, 0.47)), deg + 11.0, 0.01, 0.0, -24.0 if leg_out else 0.0)
	man.turn("pelvis", Vector3(5, 0, 0), 0.01)
	man.turn("spine", Vector3(13, 0, 0), 0.01)
	man.turn("chest", Vector3(13, 0, 0), 0.01)
	man.breathe(0.6, 14.0, 0.1)
	sheet = RidgeMedicKit.sheet(_place, _place)
	_ink = sheet.get_meta("ink")
	_word = MeshInstance3D.new()
	_word.material_override = _ink.material_override
	sheet.add_child(_word)
	pencil = ShipSat.make_pencil()
	_place.add_child(pencil)
	_strokes = RidgeMedicKit.scrawl()
	for s in _strokes:
		_long.append(CrewPaths.length(s))
	_from = _strokes[0][0]
	_works = true
	_lies()
	man.hand("l", _holds, 0.01)
	man.hand("r", _writes, 0.01)
	man.look(_sees, 0.01)
	man.after.append(_goes_along)


func gets_up() -> void:
	if not _works:
		return
	_works = false
	man.after.erase(_goes_along)
	sheet.queue_free()
	pencil.queue_free()
	man.leave(0.01)
	man.done_with()


## The board on his thighs, wherever he has them.
func _lies() -> void:
	var b := _top.basis.orthonormalized()
	sheet.global_transform = Transform3D(b * Basis(Vector3.RIGHT, -deg_to_rad(TIPPED)) * Basis(Vector3.UP, PI + 0.12), _top * BOARD)


func _on_sheet(p: Vector2, up := 0.0) -> Vector3:
	return sheet.global_transform * Vector3(p.x, 0.0014 + up, p.y)


func _nib() -> Vector3:
	if _on >= _strokes.size():
		return _on_sheet(_from + Vector2(0.03, 0.03), 0.025)
	if _hop > 0.0:
		var secs := _secs_over()
		var u := 1.0 - _hop / secs
		return _on_sheet(_from.lerp(_strokes[_on][0], u), 0.004 + 0.010 * sin(PI * u) * (1.0 if secs > 0.3 else 0.35))
	return _on_sheet(ShipNames.part_of(_strokes[_on], _far)[-1])


func _secs_over() -> float:
	return LINE_OVER if _on > 0 and _strokes[_on][0].y > _from.y + 0.008 else 0.11


## His left hand has the board by its edge, his thumb on top.
func _holds() -> Array:
	var x := sheet.global_transform
	var k := x.basis
	return [x * Vector3(-0.098, -0.016, 0.02), (k * Vector3(0.75, -0.10, -0.65)).normalized(), (k * Vector3(0.10, 1.0, 0.0)).normalized(), 0.35, Vector3(0.8, -0.65, -0.2)]


func _writes() -> Array:
	var b := rig.global_basis.orthonormalized()
	var k := sheet.global_basis
	return [_nib() - b * _tip, (k * Vector3(-0.42, -0.34, -0.84)).normalized(), (k * Vector3(-0.60, -0.78, 0.16)).normalized(), 0.3, Vector3(-0.8, -0.6, -0.15)]


func _sees() -> Vector3:
	if _up > 0.0 and looks_up.is_valid():
		return looks_up.call()
	return _nib()


## (After his arms are laid.)
func _goes_along() -> void:
	PenHand.hold(rig, 1.0)
	var x := PenHand.lies(rig)
	pencil.global_transform = x
	var b := rig.global_basis.orthonormalized()
	_tip = _tip.lerp(b.inverse() * (x.origin - man.palm("r")), 0.3)


func tick(dt: float) -> void:
	if not _works or dt <= 0.0:
		return
	_next_up -= dt
	_up = maxf(0.0, _up - dt)
	if _next_up <= 0.0 and _hop > 0.0:
		_next_up = randf_range(5.0, 9.0)
		_up = randf_range(1.1, 1.8)
	if _up > 0.0 or _on >= _strokes.size():
		return
	if _hop > 0.0:
		_hop = maxf(0.0, _hop - dt)
		return
	_far += HAND * dt
	var s := _strokes[_on]
	if _far < _long[_on]:
		_word.mesh = ShipSat._lines([_flat(ShipNames.part_of(s, _far))])
		return
	_done.append(_flat(s))
	_ink.mesh = ShipSat._lines(_done)
	_word.mesh = null
	_from = s[-1]
	_on += 1
	_far = 0.0
	_hop = _secs_over() if _on < _strokes.size() else 0.0


func _flat(s: PackedVector2Array) -> PackedVector3Array:
	var out := PackedVector3Array()
	for p in s:
		out.append(Vector3(p.x, 0.0016, p.y))
	return out
