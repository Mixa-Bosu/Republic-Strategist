class_name RidgeNames
extends ShipNames
## Minks with his book open at a new page, and Rook says five names. They go in
## in ink, one at a time: nobody is going to rub these out.
##
##   [do five ID]          the page is empty, his pen waits over it
##   [do five ID NAME]     he writes that one down                  [wait_cue five]
##   [do five ID number]   his pen beside the first of them, where a number goes
##   [do five ID off]      the book's put away

const FROM := Vector2(108, 191)
const STEP := 150.0
const TALL := 54.0
const NUMBER := 540.0                # how far across the page a number begins

var _next := 0


func _init(a: ShipActs, man: LiveMan) -> void:
	super(a, man)
	book.left.done = []
	book.left.changed()
	_nib = book.spot(FROM + Vector2(20, 0), 0.03)


func cue(how: String, _who := "") -> void:
	if how == "number":
		_waits()
	elif how != "":
		_writes(how.capitalize())


func _writes(called: String) -> void:
	var run := _begin()
	var at := FROM + Vector2(0, STEP * _next)
	_next += 1
	var tilt: float = [-0.4, 0.3, -0.2, 0.5, -0.3][(_next - 1) % 5]
	var lines := NamesBook.strokes(called, "minks", at, TALL, tilt)
	var from := _nib
	var to := book.spot((lines[0] as PackedVector2Array)[0], 0.004)
	if not await _during(run, 0.28, func(u: float) -> void: _nib = from.lerp(to, smoothstep(0.0, 1.0, u))):
		return
	_scratches(2.2)
	var was: Vector2 = (lines[0] as PackedVector2Array)[0]
	for s: PackedVector2Array in lines:
		var hop := was.distance_to(s[0])
		if hop > 1.0 and not await _during(run, clampf(hop / 1500.0, 0.012, 0.3), func(u: float) -> void: _nib = book.spot(was.lerp(s[0], u), 0.008 * sin(PI * u))):
			return
		var far := CrewPaths.length(s)
		if not await _during(run, maxf(far / 760.0, 0.02), func(u: float) -> void:
				var cut := part_of(s, u * far)
				_nib = book.spot(cut[-1])
				book.right.now = [cut, NamesBook.INK, 6.0]
				book.right.changed()):
			return
		book.right.done.append([s, NamesBook.INK, 6.0])
		book.right.now = []
		was = s[-1]
	book.right.changed()
	acts.place.done.emit("five")
	var up := _nib
	if await _during(run, 0.35, func(u: float) -> void: _nib = up + Vector3(0.01, 0.02, 0.01) * u):
		busy = false
		h.lean = LEANS


func _waits() -> void:
	var run := _begin()
	var from := _nib
	var to := book.spot(Vector2(NUMBER, FROM.y - 10.0), 0.012)
	if await _during(run, 0.7, func(u: float) -> void: _nib = from.lerp(to, smoothstep(0.0, 1.0, u)) + Vector3(0, 0.015 * sin(PI * u), 0)):
		busy = false
	acts.place.done.emit("five")
