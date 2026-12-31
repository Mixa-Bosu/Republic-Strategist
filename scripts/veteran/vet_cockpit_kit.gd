class_name VetCockpitKit
extends Node3D
## The flight deck of the attack shuttle with two seats side by side: his on
## the left, yours on the right. She only has room for one in the hangar scenes
## (AttackShuttle), so this one is made from the very same parts, set wider
## apart: the seat, the stick and the instruments twice, one console between
## them, the walls and the canopy moved out, and room to stand behind the seats.
##
##   var cab := VetCockpitKit.make(self)
##   var man := cab.sit("l", rig)              # a PilotSeat: hands on the stick, boots on the pedals
##   cab.power(1.0); cab.stick(roll, pitch); cab.throttle(k)      # both sticks go together
##   cab.of("l").tap("r", ["Dash2", "Dash3"], t)      # each side is a ShuttleCockpit: see there
##   cab.lean("l", rig, ...)                   # somebody standing behind, a hand on that seat
##
## Same space as the shuttle: nose -z, starboard +x, metres, so she can sit
## inside her own hull (hull()). See which of the two is there: only ever one,
## by where the camera is, just before the picture is drawn.

const HALF := 0.485                                   ## how far each seat is from the middle
const BACK := 0.42                                    ## how much further back the rear wall is
const SEAT := Vector3(0, 3.55, -7.48)                 ## the "Pilot" marker of the one-seater
const FLOOR := 3.42                                   ## the deck behind the seats
const EYE := Vector3(HALF, 4.70, -7.42)               ## your eyes, sat on the right
const HIS_EYE := Vector3(-HALF, 4.76, -7.56)
const BOX := AABB(Vector3(-1.2, 3.3, -9.1), Vector3(2.4, 2.1, 3.4))    ## inside of her
const PARTS := "res://assets/models/vet_cockpit_%s.res"
const DROPS := ["Hull", "Bay", "Nose", "WingR", "WingL", "TurretR", "TurretL", "Ramp", "Legs", "HatchBox", "Key_Hatch", "Belts"]

var cabs := {}                       # "l"/"r" -> ShuttleCockpit
var ship: Node3D                     # her hull, for a camera outside (or null)
var way: VetShuttleWay               # the stair up here from her bay (or null): then both can be drawn
var _as_way := false
var lamp: OmniLight3D                # the one over your heads
var shell: MeshInstance3D
var _shell_mat: StandardMaterial3D
static var _cut := {}                # the parts of her cockpit, sorted (once)


static func make(up: Node3D) -> VetCockpitKit:
	var c := VetCockpitKit.new()
	up.add_child(c)
	c._build()
	return c


func _build() -> void:
	parts()
	for s in ["l", "r"]:
		var st := (load(AttackShuttle.MODEL) as PackedScene).instantiate() as Node3D
		for called: String in DROPS:
			var n := AttackShuttle.part(st, called)
			if n != null:
				n.get_parent().remove_child(n)
				n.free()
		for e in [["Cockpit", _cut.seat], ["Glass", _cut.glass if s == "l" else _cut.none]]:
			var n := AttackShuttle.part(st, e[0]) as MeshInstance3D
			var paint := n.mesh.surface_get_material(0)
			n.mesh = (e[1] as Mesh).duplicate()
			n.mesh.surface_set_material(0, paint)
			n.position = Vector3.ZERO
			if e[0] == "Cockpit":
				_shell_mat = paint.duplicate()
		if s == "l":                               # (his right-hand console is the one between you, and that is your left-hand one)
			var scr := AttackShuttle.part(st, "Screen4") as MeshInstance3D
			scr.position.x += 40.0
		st.position.x = -HALF if s == "l" else HALF
		add_child(st)
		cabs[s] = ShuttleCockpit.on(st)
	(AttackShuttle.part(cabs.l.ship, "Glass") as MeshInstance3D).position.x += HALF
	shell = MeshInstance3D.new()
	shell.name = "Shell"
	shell.mesh = _cut.shell
	shell.set_surface_override_material(0, _shell_mat)
	shell.layers |= ShuttleCockpit.CABIN | ShuttleCockpit.SPILLED
	add_child(shell)
	_fill()
	lamp = OmniLight3D.new()
	lamp.light_color = Color("ffdcae")
	lamp.light_energy = 0.5
	lamp.omni_range = 2.2
	lamp.omni_attenuation = 1.1
	lamp.light_specular = 0.2
	lamp.position = Vector3(0, 4.98, -6.75)
	add_child(lamp)
	power(1.0)


func of(side: String) -> ShuttleCockpit:
	return cabs[side]


## Him in one of the two seats, hands on the stick. stays: also when the scene
## has him talk or look round (Keep), for a place that does nothing else with his arms.
func sit(side: String, rig: TrooperRig, throttle_hand := false, stays := false) -> PilotSeat:
	if stays:
		rig.hinged = {"l": true, "r": true}
	var p := (cabs[side] as ShuttleCockpit).seat(rig, throttle_hand)
	if stays:
		Keep.on(rig, p)
	return p


## Your own body in the seat on the right. For your own eyes it has no head and
## no cloak over it, and leans back further than the seat does, as your eyes are
## where the picture wants them: look down and there are your legs, your boots
## on the pedals and your hands on the stick. For a camera in the cockpit it's
## all of you.
const YOURS_BACK := 0.04
const YOURS_LEANS := 17.0          # degrees (moved back instead, your knees go down into the seat)
const YOURS_AHEAD := 0.06          # for a camera: your cloak and its hood have to go between you and the seat
const YOURS_ON: Array[AABB] = [AABB(Vector3(0.235, 3.4, -7.84), Vector3(0.50, 0.60, 0.64)), AABB(Vector3(0.235, 3.9, -7.33), Vector3(0.50, 0.77, 0.17))]    # your seat and its back: your cloak stays out of them
var yours: PilotSeat
var through_eyes := false
var _yours_at := Transform3D.IDENTITY
var _headless: LiveBody.Headless

func sit_you() -> PilotSeat:
	var r := LiveStage.dressed("you", LiveLooks.you())
	r.name = "Yours"
	yours = sit("r", r, false, true)
	_yours_at = r.transform
	_headless = LiveBody.Headless.new()
	_headless.name = "Headless"
	r.skeleton().add_child(_headless)
	your_eyes(true)
	return yours


func your_eyes(yes: bool) -> void:
	var r := yours.rig
	through_eyes = yes
	_headless.active = yes
	if not yes:
		r.skeleton().set_bone_pose_scale(r._bone.head, Vector3.ONE)
	r.transform = _yours_at.translated_local(Vector3(0, 0, -YOURS_BACK if yes else YOURS_AHEAD))
	yours.sway = Vector2(0.0, -YOURS_LEANS if yes else 0.0)
	for c: PonchoCloth in r.find_children("PonchoCloth", "PonchoCloth", true, false):
		c.seat.assign(YOURS_ON.map(func(b: AABB) -> AABB: return r.global_transform.affine_inverse() * global_transform * b))
	for called in ["poncho*", "hood*"]:             # (a hood with no head in it is rags)
		for m: MeshInstance3D in r.find_children(called, "MeshInstance3D", true, false):
			m.visible = not yes


## Your hands in your lap instead of on the stick.
func your_lap() -> void:
	var st: Node3D = of("r").ship
	for s: String in ["l", "r"]:
		var o := 1.0 if s == "l" else -1.0
		yours.hold(s, (st.global_transform.affine_inverse() * yours.rig.global_transform * Transform3D(Basis(Vector3.RIGHT, deg_to_rad(70)), Vector3(o * 0.17, 0.60, 0.22))).orthonormalized())
		yours.loosen[s] = 0.75


func power(k: float) -> void:
	for s in cabs:
		(cabs[s] as ShuttleCockpit).power(k)
	_shell_mat.emission_energy_multiplier = smoothstep(0.0, 0.5, k)


func stick(roll: float, pitch := 0.0) -> void:
	for s in cabs:
		(cabs[s] as ShuttleCockpit).stick(roll, pitch)


func throttle(k: float) -> void:
	for s in cabs:
		(cabs[s] as ShuttleCockpit).throttle(k)


# ================================================================ made from her own parts

## Her parts, cut and set apart: {seat, shell, glass, none}. That takes seconds,
## so it was done once (ztest/vet_cockpit_deck.gd) and lies in PARTS.
static func parts(anew := false) -> Dictionary:
	if anew or (_cut.is_empty() and not ResourceLoader.exists(PARTS % "seat")):
		_sort()
	elif _cut.is_empty():
		for k in ["seat", "shell", "glass", "none"]:
			_cut[k] = load(PARTS % k)
	return _cut


## Goes through her cockpit piece by piece (it is some 400 loose pieces) and
## puts each where it belongs in the wide one.
static func _sort() -> void:
	var ship_ := (load(AttackShuttle.MODEL) as PackedScene).instantiate() as Node3D
	var part := AttackShuttle.part(ship_, "Cockpit") as MeshInstance3D
	var a := part.mesh.surface_get_arrays(0)
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	for i in v.size():
		v[i] += part.position
	a[Mesh.ARRAY_VERTEX] = v
	# which corners are one and the same, and which piece each is of
	var key := {}
	var id := PackedInt32Array()
	id.resize(v.size())
	for i in v.size():
		var k := Vector3i((v[i] * 5000.0).round())
		if not key.has(k):
			key[k] = key.size()
		id[i] = key[k]
	var up := PackedInt32Array()
	up.resize(key.size())
	for i in up.size():
		up[i] = i
	for t in range(0, ix.size(), 3):
		var r := _root(up, id[ix[t]])
		up[_root(up, id[ix[t + 1]])] = r
		up[_root(up, id[ix[t + 2]])] = _root(up, r)
	var box := {}
	var has := {}
	for t in range(0, ix.size(), 3):
		var r := _root(up, id[ix[t]])
		if not box.has(r):
			box[r] = AABB(v[ix[t]], Vector3.ZERO)
			has[r] = []
		for j in 3:
			box[r] = (box[r] as AABB).expand(v[ix[t + j]])
			has[r].append(ix[t + j])
	var bags := {"seat": [], "shell": []}
	for r in box:
		for e in _place_of(box[r]):
			bags["seat" if e[0] == "seat" else "shell"].append([has[r], e[1], e[2]])
	_cut.seat = _put(a, bags.seat)
	_cut.shell = _put(a, bags.shell)
	# the glass, moved out with its frames
	var g := AttackShuttle.part(ship_, "Glass") as MeshInstance3D
	var ga := g.mesh.surface_get_arrays(0)
	var gv: PackedVector3Array = ga[Mesh.ARRAY_VERTEX]
	for i in gv.size():
		gv[i] += g.position
	ga[Mesh.ARRAY_VERTEX] = gv
	_cut.glass = _put(ga, [[ga[Mesh.ARRAY_INDEX], "wide", Vector3.ZERO]])
	_cut.none = _put(ga, [[ga[Mesh.ARRAY_INDEX].slice(0, 3), "gone", Vector3.ZERO]])
	ship_.free()


static func _root(up: PackedInt32Array, x: int) -> int:
	while up[x] != x:
		x = up[x]
	return x


## Where a piece goes, by the box round it: [[which mesh, how, moved by], ...].
static func _place_of(b: AABB) -> Array:
	var lo := b.position
	var hi := b.end
	var mid := b.get_center()
	var side := signf(mid.x) if lo.x > 0.02 or hi.x < -0.02 else 0.0
	var far := maxf(absf(lo.x), absf(hi.x))
	var near := minf(absf(lo.x), absf(hi.x)) if side != 0.0 else 0.0
	var back := Vector3(0, 0, BACK if mid.z > -6.72 else 0.0)
	# the seat, the instruments, the pedals and the box of switches: with each man
	var seat := far < 0.33 and lo.z > -7.97 and hi.z < -7.1 and hi.y < 4.88
	var over := lo.y > 4.86 and lo.z < -7.6 and far < 0.45
	var dash := hi.z < -7.95 and far < 0.475 and not (lo.y > 4.44 and hi.z < -8.4)
	if near > 0.30 and lo.y < 3.5 and hi.z > -8.2:
		dash = false
	if seat or over or dash:
		return [["seat", "", Vector3.ZERO]]
	# the consoles by his elbows: outside both of you, and one between
	if side != 0.0 and near > 0.30 and far < 0.66 and hi.y < 4.215 and lo.z > -8.12 and hi.z < -7.25 and lo.x > -0.65 and hi.x < 0.65:
		var out := [["shell", "", Vector3(side * HALF, 0, 0)]]
		if side < 0.0:
			out.append(["shell", "", Vector3(HALF, 0, 0)])
		return out
	if side != 0.0:
		return [["shell", "", Vector3(side * HALF, 0, 0) + back]]
	if b.size.x > 0.75 or (lo.y > 4.44 and hi.z < -8.4):
		return [["shell", "wide", Vector3.ZERO]]
	return [["shell", "", back]]


## The chosen pieces as one mesh. how "wide": stretched from the middle and to the back.
static func _put(a: Array, rows: Array) -> ArrayMesh:
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var t: PackedFloat32Array = a[Mesh.ARRAY_TANGENT] if a[Mesh.ARRAY_TANGENT] != null else PackedFloat32Array()
	var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
	var v2 := PackedVector3Array()
	var n2 := PackedVector3Array()
	var t2 := PackedFloat32Array()
	var uv2 := PackedVector2Array()
	for row in rows:
		var by: Vector3 = row[2]
		for i: int in row[0]:
			var p := v[i]
			match String(row[1]):
				"wide":
					p.x = p.x * (0.18 + HALF) / 0.18 if absf(p.x) < 0.18 else p.x + signf(p.x) * HALF
					p.z += BACK * clampf(remap(p.z, -6.8, -6.5, 0.0, 1.0), 0.0, 1.0)
				"gone":
					p = Vector3(0, 4, -8)
			v2.append(p + by)
			n2.append(n[i])
			uv2.append(uv[i])
			if not t.is_empty():
				t2.append_array(t.slice(i * 4, i * 4 + 4))
	var out := []
	out.resize(Mesh.ARRAY_MAX)
	out[Mesh.ARRAY_VERTEX] = v2
	out[Mesh.ARRAY_NORMAL] = n2
	out[Mesh.ARRAY_TEX_UV] = uv2
	if not t2.is_empty():
		out[Mesh.ARRAY_TANGENT] = t2
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, out)
	return m


## What the wide one needs besides: dark plates behind the two boards and in
## the corners of the footwell, where the one-seater had her own nose, and a post
## under the gap between the boards, over the cut ends of what they stood on.
## [size, middle]; the sideways ones go on both sides.
const PLATES := [[Vector3(0.60, 0.42, 0.02), Vector3(0, 4.28, -8.236)], [Vector3(1.90, 0.44, 0.012), Vector3(0, 4.18, -8.50)],
	[Vector3(0.022, 0.145, 0.052), Vector3(0.906, 4.3325, -8.083)], [Vector3(0.10, 0.10, 0.012), Vector3(0.757, 4.43, -8.215)], [Vector3(0.17, 0.80, 0.012), Vector3(0.905, 3.80, -8.836)],
	[Vector3(0.27, 0.65, 0.17), Vector3(-0.065, 3.887, -8.155)], [Vector3(0.40, 0.60, 0.145), Vector3(0, 3.86, -8.1475)]]


func _fill() -> void:
	for e in PLATES:
		for side in ([1.0, -1.0] if e[1].x > 0.0 else [1.0]):
			VetKit.box(self, e[0], e[1] * Vector3(side, 1, 1), _plain(Color("26292e")))
	# The beam the switches over your heads hang on goes on from his to yours, and
	# the cables off it end in a box under the ceiling.
	var beam := MeshInstance3D.new()
	beam.mesh = _beam()
	beam.material_override = _shell_mat
	add_child(beam)
	VetKit.box(self, Vector3(0.23, 0.052, 0.066), Vector3(0, 5.146, -6.874), _plain(Color("62666d")))
	VetKit.box(self, Vector3(0.27, 0.010, 0.090), Vector3(0, 5.176, -6.872), _plain(Color("50545a")))
	for n in get_children():
		if n is MeshInstance3D:
			n.layers |= ShuttleCockpit.CABIN | ShuttleCockpit.SPILLED


static func _plain(col: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.albedo_texture = load(VetKit.GRIME)
	m.uv1_triplanar = true
	m.uv1_scale = Vector3.ONE * 0.8
	m.roughness = 0.75
	return m


const BEAM := AABB(Vector3(-0.33, 4.955, -7.792), Vector3(0.66, 0.095, 0.130))      ## in the one-seater

## That beam, from the one-seater's own: as long as the gap in the middle, and a
## hair thinner than the two it goes into.
func _beam() -> ArrayMesh:
	var a: Array = (_cut.seat as Mesh).surface_get_arrays(0)
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
	var out := []
	out.resize(Mesh.ARRAY_MAX)
	var v2 := PackedVector3Array()
	var n2 := PackedVector3Array()
	var uv2 := PackedVector2Array()
	var mid := BEAM.get_center()
	const SHORT := 0.60
	for t in range(0, v.size(), 3):
		if not (BEAM.has_point(v[t]) and BEAM.has_point(v[t + 1]) and BEAM.has_point(v[t + 2])):
			continue
		if maxf(absf(v[t].x), maxf(absf(v[t + 1].x), absf(v[t + 2].x))) < 0.29:
			continue                     # (what hangs on it)
		for j in 3:
			var p := v[t + j]
			v2.append(Vector3(p.x * SHORT, mid.y + (p.y - mid.y) * 0.97, mid.z + (p.z - mid.z) * 0.97))
			n2.append(a[Mesh.ARRAY_NORMAL][t + j])
			uv2.append(uv[t + j])
	out[Mesh.ARRAY_VERTEX] = v2
	out[Mesh.ARRAY_NORMAL] = n2
	out[Mesh.ARRAY_TEX_UV] = uv2
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, out)
	return m


# ================================================================ her from outside

## Her hull round this deck, for a camera that is outside. Either that or the
## deck is there, never both: the deck is wider than her nose.
func hull() -> Node3D:
	if ship == null:
		ship = AttackShuttle.create()
		add_child(ship)
		AttackShuttle.wings(ship, 0.0)
		AttackShuttle.legs(ship, 0.0)
		AttackShuttle.hatch(ship, 0.0)
		for i in 6:
			var e := CineKit.engine(AttackShuttle.spot(ship, "Engine%d" % (i + 1)).origin, 0.2, Color(0.62, 0.84, 1.0), float(i) * 2.3)
			e.name = "fire%d" % (i + 1)
			ship.add_child(e)
		ship.visible = false
		RenderingServer.frame_pre_draw.connect(_in_or_out)
	return ship


## Her engines from outside: i 1 to 6 (odd ones to starboard), k 0 out, 1 burning.
func fire(i: int, k: float) -> void:
	if ship == null:
		return
	var e := ship.get_node_or_null("fire%d" % i)
	if e != null:
		(e as Node3D).visible = k > 0.01
		for m: MeshInstance3D in e.get_children():
			(m.material_override as ShaderMaterial).set_shader_parameter("power", k)


func _in_or_out() -> void:
	if ship == null or not is_inside_tree():
		return
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var eye := global_transform.affine_inverse() * cam.global_position
	if way != null and way.shows(eye):          # (somebody is in her, on his way up here)
		_as_way = true
		return
	var inside := BOX.has_point(eye)
	if ship.visible == inside or _as_way:
		_as_way = false
		ship.visible = not inside
		for c in get_children():
			if c != ship and c != way and c is Node3D:
				(c as Node3D).visible = inside


# ================================================================ men who stand behind the seats

## Somebody behind the seats, leaning in: `at` where he stands (his middle,
## the deck at y = FLOOR), `bent` degrees forward, `hands` where each of his
## hands lies: "l"/"r" -> [the point, the way his fingers go, the way his palm
## faces, his elbow, how far it's shut], or "thigh" for his own.
func lean(rig: TrooperRig, at: Vector3, yaw: float, bent: float, hands: Dictionary) -> Lean:
	if rig.get_parent() == null:
		add_child(rig)
	rig.global_transform = global_transform * Transform3D(Basis(Vector3.UP, deg_to_rad(yaw)), at)
	var l := Lean.new()
	l.rig = rig
	l.space = self
	l.bent = bent
	l.hands = hands
	l.home = rig.position
	rig.add_child(l)
	Keep.on(rig, l)
	return l


class Lean:
	extends Node
	## Keeps a man bent forward over a seat, his hands on it and his boots where
	## they are, whatever his clip does, and lets him sway with her. Somebody who
	## walks him away has him: he lets go by himself.
	var rig: TrooperRig
	var space: Node3D
	var hands := {}
	var bent := 20.0
	var home := Vector3.ZERO
	var w := 1.0
	var sway := Vector2.ZERO          ## degrees: x over to his right, y forward
	var look := Vector2.ZERO          ## degrees: x to his left, y down
	var gazes := false                ## the scene has him look at somebody: then he doesn't look about by himself
	var _own := 1.0
	var _clip := ""                   # how he stands, and where in it he is
	var _clip_t := 0.0
	var _feet := {}

	func _init() -> void:
		process_priority = 10

	func _process(delta: float) -> void:
		if rig == null or not rig._ready_done:
			return
		w = move_toward(w, 0.0 if rig.position.distance_to(home) > 0.06 else 1.0, delta * 2.5)
		var k := smoothstep(0.0, 1.0, w)
		if k <= 0.0:
			return
		_stands()
		_own = lerpf(_own, 0.0 if gazes else 1.0, 1.0 - exp(-2.5 * delta))
		var see := look * _own
		var x := space.global_transform
		if _feet.is_empty():
			for s in ["l", "r"]:
				_feet[s] = [x.affine_inverse() * rig.bone_pos(s + "_foot"), x.basis.orthonormalized().inverse() * rig.bone_basis(s + "_foot")]
		rig.nudge("pelvis", (bent * 0.42 + sway.y * 0.4) * k, 0.0, sway.x * 0.4 * k)
		rig.nudge("spine", (bent * 0.36 + sway.y * 0.3) * k, see.x * 0.15 * k, sway.x * 0.3 * k)
		rig.nudge("chest", (bent * 0.30 + sway.y * 0.3) * k, see.x * 0.2 * k, sway.x * 0.3 * k)
		rig.nudge("head", (see.y - bent * 0.56 - sway.y * 0.7) * k, see.x * 0.65 * k, -sway.x * 0.6 * k)
		for s in _feet:      # (his boots stay flat: bent at the hips, their toes would go through the deck)
			rig.put_foot(s, x * (_feet[s][0] as Vector3), k, x.basis.orthonormalized() * (_feet[s][1] as Basis))
		lay()

	## His hands, where they belong.
	func lay() -> void:
		var k := smoothstep(0.0, 1.0, w)
		var x := space.global_transform
		for s in hands:
			if hands[s] is String:
				_on_thigh(s, k)
				continue
			var h: Array = hands[s]
			var b := x.basis.orthonormalized()
			VetCockpitKit.hand_on(rig, s, x * (h[0] as Vector3), b * (h[1] as Vector3), b * (h[2] as Vector3), h[3] if h.size() > 3 else Vector3.ZERO, h[4] if h.size() > 4 else 0.45, k)

	## The scene gives a man who stands about another stance now and then: not one who leans.
	func _stands() -> void:
		var p := rig._player
		if p == null:
			return
		if _clip == "":
			_clip = rig.anim
		elif rig.anim != _clip or p.assigned_animation != _clip:
			rig.anim = _clip
			p.play(_clip, 0.0)
			p.seek(_clip_t, true)
			if rig.flow != null:
				rig.flow.cut()
		_clip_t = p.current_animation_position

	## Leaning on his own leg, the fingers down and inwards.
	func _on_thigh(s: String, k: float) -> void:
		var hip := rig.bone_pos(s + "_thigh")
		var along := (rig.bone_pos(s + "_calf") - hip).normalized()
		var me := rig.global_basis.orthonormalized()
		var side := 1.0 if s == "l" else -1.0
		var out := (me.z + me.x * side * 0.35)
		out = (out - along * out.dot(along)).normalized()
		VetCockpitKit.hand_on(rig, s, hip + along * 0.17 + out * 0.130, along * 0.85 - me.x * side * 0.5, -out, Vector3(side * 0.9, -0.1, -0.5), 0.18, k)


## A palm laid on something (as TrooperRig.lay_hand), the elbow bent the way
## it is hinged, and half of the hand's turn taken by the forearm.
static func hand_on(rig: TrooperRig, s: String, at: Vector3, fingers: Vector3, palm: Vector3, elbow := Vector3.ZERO, grip := 0.45, weight := 1.0) -> void:
	if weight <= 0.001:
		return
	rig.hinged[s] = true
	var keep := rig._arm_as_is(s) if weight < 0.999 else {}
	rig.lay_hand(s, at, fingers, palm, elbow, grip)
	var low: int = rig._fingers.get(s + "_pinky", -1)
	if low != -1:
		var fi: int = rig._bone[s + "_fore"]
		var hi: int = rig._bone[s + "_hand"]
		var thumb := rig._bone_global(rig._fingers[s + "_index"]).origin - rig._bone_global(low).origin
		thumb = rig._bone_global(fi).basis.orthonormalized().inverse() * thumb
		var roll := Quaternion(Vector3.RIGHT, Vector3.DOWN.signed_angle_to(Vector3(0.0, thumb.y, thumb.z), Vector3.RIGHT) * 0.5)
		rig._sk.set_bone_pose_rotation(fi, rig._sk.get_bone_pose_rotation(fi) * roll)
		rig._sk.set_bone_pose_rotation(hi, roll.inverse() * rig._sk.get_bone_pose_rotation(hi))
	for i in keep:
		rig._sk.set_bone_pose_rotation(i, (keep[i] as Quaternion).slerp(rig._sk.get_bone_pose_rotation(i), weight))


## Sparks in here: VetKit's are made to be seen from across a street, these fly
## past your face.
static func sparks(up: Node3D, at: Vector3, way: Vector3, n := 40, speed := 2.4, life := 0.6) -> GPUParticles3D:
	var p := VetKit.sparks(up, at, way, n, speed, life)
	var b := BoxMesh.new()
	b.size = Vector3(0.0022, 0.024, 0.0022)
	b.material = VetKit.lit(Color("ffc07a"), 3.2)
	p.draw_pass_1 = b
	var m := p.process_material as ParticleProcessMaterial
	var thin := Curve.new()
	for q in [[0.0, 1.0], [0.6, 0.75], [1.0, 0.0]]:
		thin.add_point(Vector2(q[0], q[1]))
	var t := CurveTexture.new()
	t.curve = thin
	m.scale_curve = t
	p.layers = 1 | ShuttleCockpit.CABIN
	return p


class Keep:
	extends SkeletonModifier3D
	## A scene that names a man takes him over (LiveMan): it has him stand, shift
	## his weight and plant his boots. One who sits here, or leans on a seat,
	## keeps his hips, his boots and his hands: only his head is the scene's.
	var rig: TrooperRig
	var by: Node                      ## the PilotSeat or the Lean that has him
	var again: Array[Callable] = []   ## what else lays a hand of his

	static func of(r: TrooperRig) -> Keep:
		for c in r.skeleton().get_children() if r.skeleton() != null else []:
			if c is Keep and not c.is_queued_for_deletion():
				return c
		return null

	static func on(r: TrooperRig, who: Node) -> void:
		var sk := r.skeleton()
		if sk == null:
			r.ready.connect(func(): on(r, who), CONNECT_ONE_SHOT)
			return
		for c in sk.get_children():
			if c is Keep:
				c.queue_free()
		var k := Keep.new()
		k.rig = r
		k.by = who
		sk.add_child(k)
		sk.move_child(k, 0)            # before the scene's own

	func _process_modification_with_delta(_delta: float) -> void:
		var has := is_instance_valid(by) and by.is_inside_tree()
		var sits := by is PilotSeat if has else false
		if has and by is Lean and (by as Lean).w <= 0.0:
			return
		if rig._player != null and rig._player.active == sits:
			rig._player.active = not sits          # (no standing clip under somebody who sits)
		if not has:
			return
		if rig.flow != null:
			if sits:
				rig.flow._waits = false
				rig.flow._going = false
			if not rig.flow._laid.is_empty() and not rig.flow.head_only():
				rig.flow.cut()                     # (he talks with his head: his hands are busy)
		for c in get_skeleton().get_children():
			if c is CrewBody:
				if not c.has_meta("kept"):
					c.set_meta("kept", true)
					var theirs: Callable = (c as CrewBody).after
					(c as CrewBody).after = func(d: float) -> void:
						_hands_back()
						if theirs.is_valid():
							theirs.call(d)
				if not sits:
					(by as Lean).gazes = (c as CrewBody).gaze != Vector3.INF
				c.still = true
				c.afloor = true
				c.upright = false
				c.loose = false

	## He looked round at somebody and his shoulders went with it: his hands stay.
	func _hands_back() -> void:
		if not is_instance_valid(by) or not by.is_inside_tree():
			return
		if by is Lean:
			if (by as Lean).w > 0.0:
				(by as Lean).lay()
			return
		var p := by as PilotSeat
		for s in p.grips:
			p._hand(s, p._where(p.grips[s]))
		for a in again:
			if a.is_valid():
				a.call()
