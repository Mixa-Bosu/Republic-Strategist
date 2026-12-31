class_name VetShuttleWay
extends Node3D
## The way up from the bay of the attack shuttle to her flight deck: a door in
## the bay's port wall, a steep stair beside the benches, a little hall over
## them, and the door behind the two seats. It's made of her own walls
## (VetShuttleCut): the forward half of the bay once slanted and narrow for the
## stair, and once as it is for the hall.
##
##   var way := VetShuttleWay.make(ship, cab)     ship: AttackShuttle, cab: VetCockpitKit or null (then the hall ends at a shut door)
##   way.door(k)  way.deck_door(k)                0 shut, 1 open
##   way.floor_at(p, high)                        how high the way is at a place; high: whoever asks is upstairs already
##   way.steps_at(p, high)                        the same step by step, for boots
##   way.WAY                                      the middle of it, from the bay to behind the seats
##   way.shows(eye)                               what of her is drawn, for a camera there (her own space)
##
## In her space: nose -z, metres. The stair stands where her outer skin is, so
## that isn't drawn while somebody is in here.

const LOW := 1.0                         # the bay's floor
const UP := 2.42                         # and how much higher the deck is
const FOOT := -5.92                      # the stair's first step ...
const HEAD := -3.52                      # ... and where it ends
const STEPS := 11
const LANE := -1.50                      # its middle
const HALF := 0.40
const TALLER := 1.14                     # the stair's ceiling, times that of the bay
const SOURCE := Vector2(-8.37, -5.80)    # the piece of the bay it's all made of
const DOORWAY := AABB(Vector3(-0.90, 1.004, -6.62), Vector3(0.45, 1.936, 0.70))
const HALL := Vector2(-5.80, -2.46)
const DECK_DOOR := AABB(Vector3(-0.40, 3.424, -6.12), Vector3(0.80, 1.736, 0.25))
const WAY: Array[Vector2] = [Vector2(0.0, -8.0), Vector2(-0.22, -6.95), Vector2(-0.60, -6.36), Vector2(-1.30, -6.27), Vector2(-1.50, -5.85), Vector2(-1.50, -3.65),
	Vector2(-1.38, -3.14), Vector2(-0.72, -3.06), Vector2(-0.12, -3.35), Vector2(0.0, -4.2), Vector2(0.0, -6.2)]
const STAIR := 4                         # the stretch of WAY that is the stair
const OUTER := ["Hull", "Nose", "WingR", "WingL", "TurretR", "TurretL", "Legs"]

static var _made := {}                   # her cut meshes: they're the same every time

var ship: Node3D
var cab: VetCockpitKit
var hatch_shut := false                  ## her ramp is up: nothing of her outside can be seen from in here
var lamps: Array[OmniLight3D] = []
var _leaf: MeshInstance3D
var _deck_leaf: Node3D
var _open := 0.0
var _deck_open := 0.0
var _outer: Array[Node3D] = []


static func make(on: Node3D, with_cab: VetCockpitKit = null) -> VetShuttleWay:
	var w := VetShuttleWay.new()
	w.name = "Way"
	w.ship = on
	w.cab = with_cab
	(with_cab if with_cab != null else on).add_child(w)
	w._build()
	return w


func _build() -> void:
	var bay := AttackShuttle.part(ship, "Bay") as MeshInstance3D
	var paint := bay.mesh.surface_get_material(0)
	if _made.is_empty():
		_cut(bay.mesh, paint, _in_ship(bay))
	bay.mesh = _made.bay
	for called: String in OUTER:
		_outer.append(AttackShuttle.part(ship, called))
	_put(self, _made.way)
	_leaf = _put(self, _made.leaf)
	var pile := VetPortPile.new()
	_trim(pile)
	pile.commit(self, metal(), false, "Trim")
	_deck_leaf = Node3D.new()
	_deck_leaf.name = "DeckLeaf"
	add_child(_deck_leaf)
	if cab != null:
		if not _made.has("shell"):
			_cut_shell()
		cab.shell.mesh = _made.shell
		var l := _put(_deck_leaf, _made.deck_leaf)
		l.set_surface_override_material(0, cab.shell.get_surface_override_material(0))
	var back := VetPortPile.new()
	var grey := VetPortKit.paint("5d6268", 0.62, 0.35)
	back.box(Vector3(0.80, 1.73, 0.022), Vector3(0, 4.29, -5.918), grey, Vector3.ZERO, 0.004)
	for y: float in [3.62, 4.10, 4.62]:
		back.box(Vector3(0.66, 0.05, 0.014), Vector3(0, y, -5.902), VetPortKit.paint("4b5056", 0.6, 0.4), Vector3.ZERO, 0.004)
	back.box(Vector3(0.05, 0.20, 0.03), Vector3(-0.31, 4.36, -5.898), VetPortKit.paint("b08a2e", 0.7, 0.1), Vector3.ZERO, 0.006)
	back.commit(_deck_leaf, metal(), false, "Back")
	for e in [[Vector3(-1.36, 2.72, -6.27), Color("ffc48a"), 0.75, 2.3], [Vector3(-1.45, 4.5, -4.2), Color("ffd2a4"), 0.7, 2.6], [Vector3(0.0, 5.15, -4.1), Color("ffdcb4"), 1.0, 3.2]]:
		lamps.append(VetPortKit.light(self, e[0], e[1], e[2], e[3], false, 30))
	for l in lamps:
		l.light_specular = 0.25
	for m: GeometryInstance3D in find_children("*", "GeometryInstance3D", true, false):
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visible = false
	door(0.0)
	deck_door(0.0)


## Painted metal, rubbed bare here and there, for whatever is made of VetPortPile in here.
static func metal() -> ShaderMaterial:
	return CineKit.shader_mat("shader_type spatial; varying vec3 p; float h(vec3 q) { return fract(sin(dot(q, vec3(12.99, 78.23, 37.72))) * 43758.5); } float n(vec3 q) { vec3 i = floor(q); vec3 f = fract(q); f = f * f * (3.0 - 2.0 * f); return mix(mix(mix(h(i), h(i + vec3(1,0,0)), f.x), mix(h(i + vec3(0,1,0)), h(i + vec3(1,1,0)), f.x), f.y), mix(mix(h(i + vec3(0,0,1)), h(i + vec3(1,0,1)), f.x), mix(h(i + vec3(0,1,1)), h(i + vec3(1,1,1)), f.x), f.y), f.z); } void vertex() { p = VERTEX; } void fragment() { float a = n(p * 5.0) * 0.6 + n(p * 17.0) * 0.4; float s = smoothstep(0.62, 0.80, n(p * vec3(26.0, 60.0, 26.0) + 7.0)); vec3 c = pow(COLOR.rgb, vec3(2.2)); ALBEDO = c * mix(0.78, 1.06, a) * mix(1.0, 0.92, s); ROUGHNESS = clamp(UV.x + 0.12 * (a - 0.5), 0.2, 1.0); METALLIC = UV.y * 0.6; EMISSION = c * UV2.x; }")


func _put(up: Node3D, m: Mesh) -> MeshInstance3D:
	var i := MeshInstance3D.new()
	i.mesh = m
	up.add_child(i)
	return i


## Where a part of her lies, in her own space.
func _in_ship(n: Node3D) -> Transform3D:
	var t := n.transform
	var up := n.get_parent()
	while up != ship and up is Node3D:
		t = (up as Node3D).transform * t
		up = up.get_parent()
	return t


static func _cut(bay: Mesh, paint: Material, where: Transform3D) -> void:
	var C := VetShuttleCut
	var all := C.lay(C.soup(bay), where)
	var two := C.split(all, DOORWAY)
	_made.bay = C.mesh([C.lay(two[1], where.affine_inverse())], paint)
	_made.leaf = C.mesh([two[0]], paint)
	var hall: PackedFloat32Array = C.split(all, AABB(Vector3(-1.2, 0.9, SOURCE.x), Vector3(2.4, 2.6, SOURCE.y - SOURCE.x)))[0]
	# (its ribs are at both ends, so it closes against whatever is there; without the bars and loops overhead,
	# a man on a stair would have them in his face)
	hall = C.split(hall, AABB(Vector3(-0.34, 2.60, SOURCE.x - 1.0), Vector3(0.68, 0.485, 6.0)))[1]
	var long := SOURCE.y - SOURCE.x
	var run := (HEAD - FOOT) / long
	var stair := Transform3D(Basis(Vector3(HALF / 0.76, 0, 0), Vector3(0, TALLER, 0), Vector3(0, UP / long, run)), Vector3.ZERO)
	stair.origin = Vector3(LANE, 0, FOOT) - stair.basis * Vector3(0, 0, SOURCE.x) - Vector3(0, 0.10 - LOW + TALLER, 0) + Vector3(0, 0, 0)
	var k := (HALL.y - HALL.x) / long
	var over := Transform3D(Basis(Vector3.RIGHT, Vector3.UP, Vector3(0, 0, k)), Vector3(0, UP, HALL.y - SOURCE.y * k))
	# (the hall's port wall is open at the head of the stair)
	var gap := AABB(Vector3(-0.90, LOW + 0.004, DOORWAY.position.z), Vector3(0.45, 1.936, DOORWAY.size.z))
	var end: PackedFloat32Array = C.split(all, AABB(Vector3(-1.2, 0.9, -2.99), Vector3(2.4, 2.6, 0.3)))[0]
	var front := Transform3D(Basis(Vector3.UP, PI), Vector3(0, UP, HALL.x - 2.755))
	var fore: PackedFloat32Array = C.split(C.lay(end, front), AABB(Vector3(-0.47, 3.3, -6.2), Vector3(0.94, 2.02, 0.8)))[1]
	# (nothing of it through the end wall of the landing beside it)
	var aft: PackedFloat32Array = C.split(C.lay(end, Transform3D(Basis.IDENTITY, Vector3(0, UP, HALL.y + 2.755))), AABB(Vector3(-1.3, 3.3, -2.75), Vector3(0.50, 2.8, 0.16)))[1]
	aft = C.split(aft, AABB(Vector3(-0.90, 3.70, -2.72), Vector3(0.21, 0.30, 0.14)))[1]
	# The landings: that same panel of the bay again, on their outer walls and at their ends.
	var panel: PackedFloat32Array = two[0]
	var wide := 1.12 / DOORWAY.size.z
	var deep := (-2.60 - HEAD) / DOORWAY.size.z
	var high := 2.02 / 1.94
	var turned := func(quarter: float, x: float, z: float, dy: float, tall: float) -> PackedFloat32Array:
		# (its middle to (x, z), its face turned a quarter round)
		var b := Basis(Vector3.UP, quarter * PI / 2.0) * Basis.from_scale(Vector3(1, tall, wide))
		return C.lay(panel, Transform3D(b, Vector3(x, LOW + dy, z) - b * Vector3(-0.765, LOW, DOORWAY.get_center().z)))
	var landings := [
		C.lay(panel, Transform3D(Basis.from_scale(Vector3(1, high, 1.02)), Vector3(-1.895 + 0.765, LOW - high, DOORWAY.get_center().z * -0.02))),
		C.lay(panel, Transform3D(Basis.from_scale(Vector3(1, high, deep)), Vector3(-1.895 + 0.765, LOW + UP - high, HEAD - DOORWAY.position.z * deep))),
		turned.call(-1.0, -1.34, -6.615, 0.0, high), turned.call(1.0, -1.34, -2.605, UP, high)]
	_made.way = C.mesh(landings + [C.lay(hall, stair), C.lay(C.split(hall, gap)[1], over), aft, fore], paint)


func _cut_shell() -> void:
	var two := VetShuttleCut.split(VetShuttleCut.soup(cab.shell.mesh), DECK_DOOR)
	_made.shell = VetShuttleCut.mesh([two[1]], cab.shell.mesh.surface_get_material(0))
	_made.deck_leaf = VetShuttleCut.mesh([two[0]], cab.shell.mesh.surface_get_material(0))


## Steps, landings, frames, rails: what her own walls don't have.
func _trim(s: VetPortPile) -> void:
	var wall := VetPortKit.paint("857f79", 0.66, 0.2)
	var dark := VetPortKit.paint("4d5055", 0.6, 0.3)
	var tread := VetPortKit.paint("56575a", 0.7, 0.3)
	var yellow := VetPortKit.paint("b0862c", 0.75, 0.1)
	var lamp := VetPortKit.paint("ffe0b4", 0.5, 0.0, 1.6)
	var rise := UP / STEPS
	var go := (HEAD - FOOT) / STEPS
	for i in STEPS:
		var top := LOW + rise * (i + 1)
		var z := FOOT + go * (i + 0.5)
		s.box(Vector3(HALF * 2.0 - 0.03, 0.035, go + 0.02), Vector3(LANE, top - 0.0175, z - 0.01), tread, Vector3.ZERO, 0.004)
		s.box(Vector3(HALF * 2.0 - 0.05, rise, 0.014), Vector3(LANE, top - rise * 0.5 - 0.02, z - go * 0.5 + 0.008), dark, Vector3.ZERO, 0.0)
		s.box(Vector3(HALF * 2.0 - 0.10, 0.012, 0.028), Vector3(LANE, top - 0.002, z - go * 0.5 + 0.006), yellow, Vector3.ZERO, 0.003)
	# A board up either side, where the steps meet the walls (the strip of light along the foot of those would show between the steps).
	var up := atan2(UP, HEAD - FOOT)
	var mid_z := (FOOT + HEAD - go) * 0.5
	var mid_y := LOW + rise + (mid_z - FOOT) * tan(up)
	for side: float in [-1.0, 1.0]:
		s.box(Vector3(0.030, 0.21, (HEAD - FOOT - go) / cos(up) + 0.06), Vector3(LANE + side * (HALF - 0.013), mid_y - 0.085 * cos(up), mid_z + 0.085 * sin(up)), dark, Vector3(-rad_to_deg(up), 0, 0), 0.004)
	# The landing at the foot: floor, ceiling, her outer wall, the wall ahead, and the one beside the stair.
	s.box(Vector3(1.16, 0.05, 0.74), Vector3(-1.33, LOW - 0.026, -6.27), tread, Vector3.ZERO, 0.0)
	s.box(Vector3(1.16, 0.06, 0.74), Vector3(-1.34, 2.99, -6.27), wall, Vector3.ZERO, 0.0)
	s.box(Vector3(0.06, 2.1, 0.80), Vector3(-1.965, 2.0, -6.27), wall, Vector3.ZERO, 0.0)
	s.box(Vector3(1.24, 2.1, 0.05), Vector3(-1.38, 2.0, -6.685), wall, Vector3.ZERO, 0.0)
	s.box(Vector3(0.345, 2.1, 0.06), Vector3(-0.9275, 2.0, -5.89), wall, Vector3.ZERO, 0.0)
	s.box(Vector3(0.86, 0.10, 0.06), Vector3(LANE, 3.06, -5.90), wall, Vector3.ZERO, 0.0)
	s.box(Vector3(0.34, 0.03, 0.10), Vector3(-1.34, 2.945, -6.27), lamp, Vector3.ZERO, 0.004)
	# The landing at the head.
	var z0 := HEAD
	var z1 := -2.60
	var mid := (z0 + z1) * 0.5
	s.box(Vector3(1.20, 0.05, z1 - z0 + 0.04), Vector3(-1.32, LOW + UP - 0.026, mid + 0.02), tread, Vector3.ZERO, 0.0)
	s.box(Vector3(1.18, 0.06, z1 - z0 + 0.10), Vector3(-1.33, 5.50, mid), wall, Vector3.ZERO, 0.0)
	s.box(Vector3(0.06, 2.2, z1 - z0 + 0.10), Vector3(-1.965, 4.46, mid), wall, Vector3.ZERO, 0.0)
	s.box(Vector3(1.24, 2.2, 0.06), Vector3(-1.38, 4.46, z1 + 0.07), wall, Vector3.ZERO, 0.0)
	s.box(Vector3(0.345, 2.2, 0.06), Vector3(-0.9275, 4.46, z0 - 0.01), wall, Vector3.ZERO, 0.0)
	s.box(Vector3(0.90, 0.60, 0.05), Vector3(LANE, 5.77, z0 + 0.02), wall, Vector3.ZERO, 0.0)
	s.box(Vector3(0.34, 0.03, 0.10), Vector3(-1.34, 5.455, mid), lamp, Vector3.ZERO, 0.004)
	# A rail up the outer wall, on posts.
	var a := Vector3(LANE - HALF + 0.075, LOW + 0.98, FOOT - 0.10)
	var b := Vector3(a.x, LOW + UP + 0.92, HEAD - 0.02)
	s.rod(a, b, 0.017, yellow, 8)
	s.rod(b, b + Vector3(0, 0, 0.62), 0.017, yellow, 8)
	for u: float in [0.04, 0.35, 0.66, 0.97]:
		var p := a.lerp(b, u)
		s.rod(p, p + Vector3(-0.06, -0.03, 0), 0.010, dark, 6)
	# The frame of the door behind the seats.
	for x: float in [-1.0, 1.0]:
		s.box(Vector3(0.075, 1.90, 0.17), Vector3(x * 0.437, 4.36, -5.845), dark, Vector3.ZERO, 0.006)
	s.box(Vector3(0.95, 0.17, 0.17), Vector3(0, 5.245, -5.845), dark, Vector3.ZERO, 0.006)
	s.box(Vector3(0.80, 0.02, 0.19), Vector3(0, 3.415, -5.855), yellow, Vector3.ZERO, 0.003)
	# What says that there's a door in the wall of the bay: a lamp over it, stripes beside it, its handle.
	s.box(Vector3(0.012, 0.035, 0.24), Vector3(-0.708, 2.972, -6.27), lamp, Vector3(0, 0, 0), 0.003)


# ================================================================ her doors

func door(k: float) -> void:
	_open = clampf(k, 0.0, 1.0)
	_leaf.position = Vector3(-0.085 * smoothstep(0.0, 0.18, _open), 0, -0.72 * smoothstep(0.12, 1.0, _open))


func deck_door(k: float) -> void:
	_deck_open = clampf(k, 0.0, 1.0)
	_deck_leaf.position = Vector3(0.83 * smoothstep(0.14, 1.0, _deck_open), 0, 0.118 * smoothstep(0.0, 0.20, _deck_open))


func is_open() -> float:
	return _open


func deck_is_open() -> float:
	return _deck_open


# ================================================================ where you walk

## Upstairs: over the benches, or past the stair's last steps.
static func over(p: Vector2) -> bool:
	return p.y > -6.9 and p.y < HALL.y and absf(p.x) < 1.0 or p.x < -0.9 and p.y >= HEAD


static func in_lane(p: Vector2) -> bool:
	return p.x < -1.02 and p.x > -2.0 and p.y > FOOT and p.y < HEAD


func floor_at(p: Vector2, high: bool) -> float:
	if in_lane(p):
		return LOW + UP * clampf((p.y - FOOT) / (HEAD - FOOT) + 0.03, 0.0, 1.0)
	if p.x < -0.80 and p.y >= HEAD:
		return LOW + UP
	return LOW + UP if high else AttackShuttle.floor_at(p.y)


func steps_at(p: Vector2, high: bool) -> float:
	if in_lane(p):
		return LOW + UP / STEPS * clampf(floorf((p.y - FOOT) / (HEAD - FOOT) * STEPS) + 1.0, 0.0, STEPS)
	return floor_at(p, high)


## What is solid, for HubWalk: [middle, size], for somebody down there or upstairs.
static func solids(high: bool) -> Array:
	var out := [
		[Vector3(-2.12, 0, -4.6), Vector3(0.44, 3, 4.6)],                        # her outer wall
		[Vector3(-1.45, 0, -6.86), Vector3(1.42, 3, 0.48)],                      # ahead of the first landing
		[Vector3(-1.45, 0, -2.40), Vector3(1.42, 3, 0.40)]]                      # and behind the second
	if not high:
		out.append([Vector3(-0.91, 0, -4.30), Vector3(0.34, 3, 3.14)])           # between the stair and the benches
		return out
	out.append([Vector3(-0.91, 0, -4.74), Vector3(0.34, 3, 2.34)])
	out.append([Vector3(1.0, 0, -4.2), Vector3(0.5, 3, 4.0)])                    # the hall
	out.append([Vector3(0, 0, -2.26), Vector3(2.4, 3, 0.4)])
	out.append([Vector3(0.96, 0, -5.90), Vector3(1.04, 3, 0.22)])                # the door behind the seats
	out.append([Vector3(1.35, 0, -6.6), Vector3(0.5, 3, 1.4)])
	out.append([Vector3(-0.81, 0, -5.90), Vector3(0.74, 3, 0.22)])               # (thin on this side: the foot of the stair is right behind it)
	out.append([Vector3(-1.14, 0, -6.6), Vector3(0.08, 3, 1.4)])
	out.append([Vector3(0, 0, -7.4), Vector3(2.4, 3, 0.9)])                      # and the seats themselves
	return out


## How far along WAY a place is (metres), for somebody down in the bay or upstairs:
## its two ends lie one above the other.
static func along(p: Vector2, high: bool) -> float:
	var best := INF
	var at := 0.0
	var gone := 0.0
	for i in WAY.size() - 1:
		var q := Geometry2D.get_closest_point_to_segment(p, WAY[i], WAY[i + 1])
		if q.distance_to(p) < best and (i >= STAIR if high else i <= STAIR):
			best = q.distance_to(p)
			at = gone + WAY[i].distance_to(q)
		gone += WAY[i].distance_to(WAY[i + 1])
	return at


# ================================================================ what is drawn

const BAY := AABB(Vector3(-1.1, 0.95, -9.5), Vector3(2.2, 2.4, 6.8))
const PASSAGE := AABB(Vector3(-1.95, 0.95, -6.65), Vector3(1.20, 4.6, 4.2))
const OVER := AABB(Vector3(-0.95, 3.35, -5.95), Vector3(1.9, 2.3, 3.6))


func has(eye: Vector3) -> bool:
	return PASSAGE.has_point(eye) or OVER.has_point(eye)


## True if this has settled what is drawn, false if her deck may see to it as ever.
func shows(eye: Vector3) -> bool:
	var deck := cab != null and VetCockpitKit.BOX.has_point(eye)
	var here := BAY.has_point(eye) or has(eye) or deck and _deck_open > 0.005
	visible = here and (_open > 0.005 or eye.y > 3.3 or PASSAGE.has_point(eye))
	var out := not here or not hatch_shut and eye.z < -8.0
	for n in _outer:
		if n.visible != out:
			n.visible = out
	if not here:
		return false
	ship.visible = true
	if cab != null:
		var see := eye.y > 3.0 and _deck_open > 0.005
		for c in cab.get_children():
			if c != ship and c != self and c is Node3D:
				(c as Node3D).visible = see
	return true
