class_name RidgeLongRifle
extends GunHold
## A DC-15A in a trench hardly wider than the rifle is long. A man who holds it as
## he does in the open has half of it in the wall in there: down behind the lip he
## has it upright before him, and on his feet over it. Wherever a board, a post or
## a bag is still in its way, now or in a moment, the muzzle goes up as far as it
## takes. Aiming, he has it a little higher where the lip is high, and brings the
## muzzle down over the bags as he comes up, not through them.
##
##   var it := RidgeLongRifle.in_hands_of(rig)      (null: he has no such rifle)
##   it.tops = RidgeLongRifle.Tops.new(view, area, ground)
##   it.men = [[where, ..], ..]      whom he doesn't run it into either

const BUTT := 0.34               # what has to have room: from here
const MUZZLE := -0.90            # ... to here along it (its own space)
const MOST_FAR := 0.99           # the muzzle, from the grip
const EVERY := 0.095             # ... looked at in so many metres
const BORE := 0.036              # ... and how high in it that is
const SPARE := 0.05              # as near as it comes to anything (metres)
const MOST_UP := 1.46            # as steep as he ever has it (radians)
const MOST_HEAVE := 0.10         # as much higher as he gets it to his shoulder
const SOON: Array[float] = [0.0, 0.14, 0.28]      # seconds: he looks ahead where he'll have it
const THICK := 0.24              # somebody else
const CLOSE := Vector3(0.06, -0.20, -0.42)       # to fire at something right before him: so much to his right, up and ahead
const GIRTH := 0.22              # his chest, from his spine to what he runs up against
const LET_GO := 0.9              # how fast the muzzle comes down again (radians a second)
const DOWN_AT := 0.72            # his shoulders, against how high they are when he stands: he's down behind the lip
const UP_AT := 0.97              # ... and up
## How he has it in there, with nothing in its way: up to the lip on his feet,
## across his chest with the muzzle by his left shoulder on the run, and the
## muzzle up over the lip when he is down behind it, so that it only has to come
## down on them when he gets up. (As Guns.HOLDS.)
const HOW := {
	"rest": {"at": Vector3(-0.095, -0.225, 0.285), "way": Vector3(0.50, -0.02, 0.86), "elbow": Vector3(-0.60, -0.80, -0.20), "elbow_o": Vector3(0.45, -0.90, 0.0), "time": 0.24},
	"walk": {"at": Vector3(-0.095, -0.225, 0.270), "way": Vector3(0.52, 0.06, 0.85), "elbow": Vector3(-0.60, -0.80, -0.20), "elbow_o": Vector3(0.45, -0.90, 0.0), "time": 0.24},
	"run": {"at": Vector3(-0.075, -0.205, 0.300), "way": Vector3(0.62, 0.46, 0.63), "elbow": Vector3(-0.45, -0.80, -0.35), "elbow_o": Vector3(0.38, -0.82, 0.30), "swap": 1.0, "time": 0.24},
	"low": {"at": Vector3(-0.105, -0.250, 0.280), "way": Vector3(0.25, 0.92, 0.33), "elbow": Vector3(-0.72, -0.68, 0.08), "elbow_o": Vector3(0.53, -0.80, -0.18), "time": 0.24},
}
const STEEP := {"at": Vector3(-0.111, -0.262, 0.276), "elbow": Vector3(-0.75, -0.65, 0.13), "elbow_o": Vector3(0.55, -0.80, -0.25)}      # held nearly upright (GunHold's "wall")
## Nothing more to wait for: the muzzle at the ground.
const EASY := {"at": Vector3(-0.100, -0.265, 0.265), "way": Vector3(0.55, -0.44, 0.71), "elbow": Vector3(-0.60, -0.80, -0.20), "elbow_o": Vector3(0.45, -0.90, 0.0), "time": 0.5}
## In his right hand alone, upright beside him: the other one has the handset.
const ONE := {"at": Vector3(-0.215, -0.330, 0.190), "way": Vector3(0.06, 0.96, 0.27), "elbow": Vector3(-0.72, -0.62, -0.30), "elbow_o": Vector3(0.45, -0.90, 0.0)}

var tops: Tops
var men: Array = []              ## who else is about there: [[where (Vector2), ..], ..]
var at_ease := false             ## it's quiet: the muzzle to the ground, if there is room for that
var one_hand := false            ## he has something else for his left one
var up_by := 0.0                 ## how much further up than he would have it the muzzle is (radians)
var heave_by := 0.0              ## how much higher he has it to his shoulder
var _has := {}                   # the hold he has it in just now
var _way := Vector3.BACK         # where it points in that (against his chest)
var _keeps := 0.0                # as far up as it has to be, and how fast it's going there
var _up_v := 0.0
var _heave_v := 0.0
var _stands := 0.0               # how high his shoulders are when he stands
var _was := Transform3D.IDENTITY
var _goes := Vector3.ZERO        # his chest: metres a second, and how fast he turns
var _spins := 0.0
var _aims_was := 0.0
var _starts := 0.0               # how far it is up on what he aims at, after `w`
var _on_it := 0.0
var _lifts := false              # it is on its way to his shoulder, or there
var _near := 0.0                 # ... and drawn in, under his arm: what he aims at is right before him
var _one := 0.0                  # ... in his right hand alone, 0 to 1
var _under := 0.0                # ... and lower: there is a roof
var _in_close := 0.0             # ... nearer to him than he would: there is a wall


static func in_hands_of(r: TrooperRig) -> RidgeLongRifle:
	if r.hold == null or r.hold.what != "dc15a":
		return null
	var it := RidgeLongRifle.new(r, "dc15a")
	it.guns = r.hold.guns
	r.hold = it
	it.setup()
	return it


func _hold(side: String, which := stance) -> Dictionary:
	return _has if which == stance and not _has.is_empty() else super(side, which)


func _carry(g: Held, h: Dictionary, f: Transform3D, dt: float, w: float, aim: Vector3) -> void:
	if tops == null or _is_led(g) or dt <= 0.0:
		_has = {}
		super(g, h, f, dt, w, aim)
		return
	var here := rig.global_transform * f
	_moves(here, dt)
	var up := maxf(0.0, here.origin.y - rig.global_position.y) / rig.size()
	_stands = maxf(_stands, up)
	var deep := 1.0 if _goes_low() else smoothstep(UP_AT, DOWN_AT, up / _stands)
	# Up to his shoulder; and as soon as he lets it down again, how he carries it.
	var lifts := w > 0.02 and w >= _aims_was - 0.001
	_aims_was = w
	_one = move_toward(_one, 1.0 if one_hand else 0.0, dt / 0.45) if not _fresh else float(one_hand)
	var own := (Guns.HOLDS[what] as Dictionary).aim as Dictionary if lifts else _carried(deep)
	var line := (rig.global_basis.orthonormalized() * aim).normalized()
	own = own.duplicate()
	if lifts:
		own.way = (here.basis.orthonormalized().inverse() * line).normalized()
		own.time = 0.30
		if not _lifts:               # (from wherever the muzzle is)
			var now := rig.global_basis.orthonormalized() * -g.now.basis.z.normalized()
			_keeps = maxf(up_by, asin(clampf(now.y, -1.0, 1.0)) - asin(clampf(line.y, -1.0, 1.0)))
			up_by = _keeps
			_up_v = 0.0
	_lifts = lifts
	_drawn_in(own, line if lifts else Vector3.ZERO, here, dt)
	_has = _with_room(own, line if lifts else Vector3.ZERO, here, dt)
	# (neither at once: he takes it up, and it comes down with him)
	_starts = lerpf(_starts, w, 1.0 - exp(-24.0 * dt)) if not _fresh else w
	_on_it = lerpf(_on_it, _starts, 1.0 - exp(-24.0 * dt)) if not _fresh else w
	if lifts:
		aim = _tipped(aim, up_by)
	elif _on_it > 0.0:
		aim = aim.slerp((f.basis.orthonormalized() * _way).normalized(), smoothstep(0.0, 0.5, 1.0 - _on_it)).normalized()
	super(g, _has, f, dt, _on_it if _on_it > 0.002 else 0.0, aim)


## How fast it goes where he goes (metres a second).
func goes() -> Vector3:
	return _goes


## With something so near before him that it would be at the end of his barrel or
## past it, he has the stock back under his arm. (`line`: where he aims, or zero;
## then whoever is that near will do, so that it's there when he turns on him.)
func _drawn_in(own: Dictionary, line: Vector3, here: Transform3D, dt: float) -> void:
	var by := 0.0
	var flat := Vector2(line.x, line.z).normalized()
	for m: Array in men:
		var o: Vector2 = (m[0] as Vector2) - Vector2(here.origin.x, here.origin.z)
		var far := o.length()
		if line != Vector3.ZERO:
			if o.dot(flat) <= 0.0 or absf(o.cross(flat)) > THICK * 1.8:
				continue
			far = o.dot(flat)
		by = maxf(by, 1.66 - far)
	_near = lerpf(_near, clampf(by / 0.52, 0.0, 1.0), 1.0 - exp(-14.0 * dt)) if not _fresh else 0.0
	if _near > 0.001 and line != Vector3.ZERO:
		var k := TrooperRig.ease(_near)
		var way: Vector3 = own.way
		own.at = (own.at as Vector3) + (way.cross(Vector3.UP).normalized() * CLOSE.x + Vector3.UP * CLOSE.y + way * CLOSE.z) * k
		own.elbow = ((own.get("elbow", Guns.LIST[what].elbow) as Vector3).normalized()).slerp(Vector3(-0.45, -0.55, -0.70).normalized(), k)


## He gets down, or is: his clip says so before his shoulders do.
func _goes_low() -> bool:
	return stance == "low" or rig._player != null and Guns.stance_of(String(rig._player.current_animation)) == "low"


## How fast his chest goes, and turns.
func _moves(here: Transform3D, dt: float) -> void:
	var soft := 1.0 - exp(-14.0 * dt)
	if _fresh or _was.origin.distance_to(here.origin) > 0.5:
		_goes = Vector3.ZERO
		_spins = 0.0
	else:
		_goes = _goes.lerp((here.origin - _was.origin) / dt, soft)
		var a := _was.basis.z
		var b := here.basis.z
		_spins = lerpf(_spins, angle_difference(atan2(a.x, a.z), atan2(b.x, b.z)) / dt, soft)
	_was = here


# ================================================================ over his arm

## The hold for how far down he is: from the one he has on his feet to upright.
## And with something else in his left hand, over to his right.
func _carried(deep: float) -> Dictionary:
	var a: Dictionary = HOW[stance] if HOW.has(stance) and stance != "low" else HOW.rest
	if at_ease and stance == "rest":
		a = EASY
	return _mixed(_mixed(a, HOW.low, deep), ONE, TrooperRig.ease(_one))


static func _mixed(a: Dictionary, b: Dictionary, k: float) -> Dictionary:
	if k <= 0.0:
		return a
	var out := a.duplicate()
	out.at = (a.at as Vector3).lerp(b.at, k)
	for one: String in ["way", "elbow", "elbow_o"]:
		out[one] = (a[one] as Vector3).normalized().slerp((b[one] as Vector3).normalized(), k)
	return out


## The hold, with the muzzle as far up as it has to be there, now and in a moment.
## `line`: he aims along that (the world).
func _with_room(own: Dictionary, line: Vector3, here: Transform3D, dt: float) -> Dictionary:
	var size := rig.size()
	var up := 0.0
	var heave := 0.0
	var close := 0.0
	var far := 1.0 + Vector2(_goes.x, _goes.z).length() * 0.22      # (the faster he goes, the further ahead)
	var most := INF if line == Vector3.ZERO else _gets(here.origin, SOON[-1] * far)      # (aiming, no further up than it takes)
	for s: float in SOON:
		var t := s * far
		var f := Transform3D(Basis(Vector3.UP, clampf(_spins * t, -0.9, 0.9)) * here.basis, here.origin + _goes * minf(t, most))
		var way: Vector3 = line if line != Vector3.ZERO else (f.basis * (own.way as Vector3)).normalized()
		var need := _rises(f * ((own.at as Vector3) * size), way, line != Vector3.ZERO)
		heave = maxf(heave, need.y)
		up = maxf(up, need.x)
		close = maxf(close, need.z)
	_in_close = lerpf(_in_close, close if line == Vector3.ZERO else 0.0, 1.0 - exp(-10.0 * dt))
	_keeps = maxf(up, move_toward(_keeps, up, LET_GO * dt * (3.0 if line != Vector3.ZERO else 1.0)))
	_settles(_keeps, heave, dt)
	var out := own.duplicate()
	_way = here.basis.orthonormalized().inverse() * _tipped((here.basis * (own.way as Vector3)).normalized(), up_by)
	out.way = _way
	out.erase("up")
	var steep := asin(clampf(_way.y, -1.0, 1.0))
	if line == Vector3.ZERO:
		var k := smoothstep(0.35, 1.0, steep) * (1.0 - TrooperRig.ease(_one))
		out.at = (own.at as Vector3).lerp(STEEP.at, k)
		out.at.x -= 0.055 * smoothstep(1.18, MOST_UP, steep) * k      # (beside his face, not before it)
		out.elbow = (own.elbow as Vector3).normalized().slerp((STEEP.elbow as Vector3).normalized(), k)
		out.elbow_o = (own.elbow_o as Vector3).normalized().slerp((STEEP.elbow_o as Vector3).normalized(), k)
		out.at += Vector3(0.02, 0.01, -0.085) * _in_close
		# (off his shoulder the muzzle goes up first, and then it all comes down)
		out.at.y += 0.12 * _on_it
	out.at.y += heave_by / size
	if line == Vector3.ZERO:         # (not into the sheet over the set)
		var ends := _tipped((here.basis * (own.way as Vector3)).normalized(), _keeps)
		var tip := here * ((out.at as Vector3) * size) + ends * ((MOST_FAR + 0.04) * size)
		_under = lerpf(_under, clampf(tip.y - tops.over(tip.x, tip.z), 0.0, 0.28), 1.0 - exp(-12.0 * dt))
		out.at.y -= _under / size
	# (barrel up, his fist is further round the grip)
	var hands: Dictionary = Guns.LIST[what].hands
	out.hand = _between(hands.grip, hands.high, smoothstep(0.30, 1.0, steep), false)
	return out


## How long he can go on like that before he comes up against something himself.
func _gets(from: Vector3, secs: float) -> float:
	var on := Vector3(_goes.x, 0.0, _goes.z)
	var fast := on.length()
	if fast < 0.3:
		return secs
	var foot := rig.global_position.y
	var n := ceili(fast * secs / 0.1)
	for i in range(1, n + 1):
		var t := secs * i / n
		var p := from + on * t + on / fast * GIRTH
		if tops.at(p.x, p.z) > foot + 0.5:
			return secs * (i - 1) / n
	return secs


## How far up the muzzle has to go for all of it to be over what stands there, how
## much higher he has to have it, and whether even that isn't enough (x, y, z).
func _rises(grip: Vector3, way: Vector3, heaves: bool) -> Vector3:
	if _blocked(grip, way, not heaves) <= 0.0:
		return Vector3.ZERO
	var most := MOST_UP - asin(clampf(way.y, -1.0, 1.0))
	for i in range(1, 6 if heaves else 0):
		if _blocked(grip + Vector3.UP * MOST_HEAVE * i / 5.0, way, false) <= 0.0:
			return Vector3(0.0, MOST_HEAVE * i / 5.0, 0.0)
	var under := 0.0
	for i in range(1, 13):
		var a := most * i / 12.0
		if _blocked(grip, _tipped(way, a), not heaves) <= 0.0:
			for k in 2:
				var m := (under + a) * 0.5
				if _blocked(grip, _tipped(way, m), not heaves) <= 0.0:
					a = m
				else:
					under = m
			return Vector3(a, MOST_HEAVE if heaves else 0.0, 0.0)
		under = a
	return Vector3(most, MOST_HEAVE if heaves else 0.0, 1.0)


## A way, with its far end so much further up (never past straight up).
static func _tipped(way: Vector3, by: float) -> Vector3:
	var left := way.angle_to(Vector3.UP)
	return way if absf(by) < 0.0001 or left < 0.001 else way.slerp(Vector3.UP, clampf(by / left, -1.0, 1.0)).normalized()


## How much of it is in something, held like that. (What he aims at is no wall.)
func _blocked(grip: Vector3, way: Vector3, carried: bool) -> float:
	var size := rig.size()
	var side := way.cross(Vector3.UP).normalized()
	var up := side.cross(way)
	var g: Vector3 = Guns.LIST[what].grip
	var from := grip + up * ((BORE - g.y) * size) + way * ((g.z - BUTT) * size)
	var by := way * (EVERY * size)
	var out := 0.0
	for i in int((BUTT - MUZZLE) / EVERY) + 1:
		var p := from + by * i
		out += maxf(tops.at(p.x, p.z) + SPARE - p.y, 0.0)
		if carried:
			for m: Array in men:
				out += maxf(THICK - (m[0] as Vector2).distance_to(Vector2(p.x, p.z)), 0.0)
	return out


## There, and stopping there: it never swings past.
func _settles(up: float, heave: float, dt: float) -> void:
	const QUICK := 18.0              # ... up; and down over the bags again
	const CALM := 13.0
	if _fresh:
		up_by = up
		heave_by = heave
		_up_v = 0.0
		_heave_v = 0.0
	var n := maxi(1, ceili(dt / 0.012))
	var d := dt / n
	for i in n:
		var o := QUICK if up > up_by else CALM
		_up_v += ((up - up_by) * o * o - _up_v * 2.0 * o) * d
		up_by += _up_v * d
		_heave_v += ((heave - heave_by) * QUICK * QUICK - _heave_v * 2.0 * QUICK) * d
		heave_by += _heave_v * d


# ================================================================ what stands along the trench

## How high the boards, the posts and the bags of a trench stand, and the ground
## where there are none of them, every five centimetres of it.
class Tops:
	const FINE := 0.05
	const NONE := -99.0          # nobody has looked there

	var from := Vector2.ZERO
	var wide := Vector2i.ZERO
	var high := PackedFloat32Array()
	var roof: VetDashSolids.Box          ## a sheet over some of it, or null

	func _init(view: TrenchView, area: Rect2, ground: Callable) -> void:
		from = area.position
		wide = Vector2i((area.size / FINE / 2.0).ceil()) * 2
		high.resize(wide.x * wide.y)
		for j in range(0, wide.y, 2):
			for i in range(0, wide.x, 2):
				var y: float = ground.call(from.x + (i + 1) * FINE, from.y + (j + 1) * FINE)
				for k: int in [0, 1, wide.x, wide.x + 1]:
					high[j * wide.x + i + k] = y
		for piece: String in view._lots:
			if piece.begins_with("duck") or piece.begins_with("wire"):
				continue
			var cells := _seen_from_above(TrenchView.mesh(piece))
			for t: Transform3D in view._lots[piece]:
				if not area.grow(1.5).has_point(Vector2(t.origin.x, t.origin.z)):
					continue
				for c: Vector2i in cells:
					var p := t * Vector3((c.x + 0.5) * FINE, cells[c], (c.y + 0.5) * FINE)
					_stands(p)

	## Something else that stands there: its middle, and its size.
	func box(at_: Vector3, size: Vector3) -> void:
		var n := Vector2i((Vector2(size.x, size.z) / FINE).ceil())
		for i in n.x + 1:
			for j in n.y + 1:
				_stands(at_ + Vector3((float(i) / n.x - 0.5) * size.x, size.y * 0.5, (float(j) / n.y - 0.5) * size.z))

	func at(x: float, z: float) -> float:
		var i := int((x - from.x) / FINE)
		var j := int((z - from.y) / FINE)
		return high[j * wide.x + i] if i >= 0 and j >= 0 and i < wide.x and j < wide.y else NONE

	## The underside of the roof there.
	func over(x: float, z: float) -> float:
		if roof == null:
			return INF
		var o := Vector3(x, roof.xf.origin.y, z) - roof.xf.origin
		var n := roof.xf.basis.y
		return roof.xf.origin.y - (n.x * o.x + n.z * o.z) / n.y - 0.15 if absf(o.x) < roof.half.x + 0.05 and absf(o.z) < roof.half.z + 0.05 else INF

	func _stands(p: Vector3) -> void:
		var a := (Vector2(p.x, p.z) - from) / FINE - Vector2(0.5, 0.5)
		var c := Vector2i(a.floor())
		for i in 2:
			for j in 2:
				var x := c.x + i
				var y := c.y + j
				if x >= 0 and y >= 0 and x < wide.x and y < wide.y:
					high[y * wide.x + x] = maxf(high[y * wide.x + x], p.y)

	## A piece as one sees it from above: how high it is, cell by cell.
	static func _seen_from_above(m: Mesh) -> Dictionary:
		var out := {}
		if m == null:
			return out
		var f := m.get_faces()
		for i in range(0, f.size(), 3):
			var box_ := AABB(f[i], Vector3.ZERO).expand(f[i + 1]).expand(f[i + 2])
			var a := Vector2i(floori(box_.position.x / FINE), floori(box_.position.z / FINE))
			var b := Vector2i(floori(box_.end.x / FINE), floori(box_.end.z / FINE))
			for x in range(a.x, b.x + 1):
				for z in range(a.y, b.y + 1):
					var c := Vector2i(x, z)
					if box_.end.y > float(out.get(c, NONE)):
						out[c] = box_.end.y
		return out
