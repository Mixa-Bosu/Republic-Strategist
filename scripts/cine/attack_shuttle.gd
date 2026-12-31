class_name AttackShuttle
extends RefCounted
## The Republic attack shuttle (Nu class) that carries boarding parties:
## what her hinged parts are called and how far each one turns.
##
## Nose -z, starboard +x, metres; y = 0 is the deck she stands on. The file is
## saved parked: legs down, wings up, hatch open. Everything here takes 0..1.

const MODEL := "res://assets/models/attack_shuttle.glb"
## Her bay floor over the deck, and how high she stands with her wings up.
const FLOOR := 1.0
const TALL := 9.8
const RED_LAMP := Color(1.0, 0.16, 0.08)
const AMBER_LAMP := Color(1.0, 0.74, 0.36)
## Turned from "flying" (0) to "parked" (1), degrees.
const RAMP := -95.63
const RAMP_TIP := -180.0
const WING := 110.0
const WING_TIP := 130.0
const LEGS := 1.02


## `lamps`: with the fittings on her bay's walls (without: only her own mesh).
static func create(lamps := true) -> Node3D:
	var ship := (load(MODEL) as PackedScene).instantiate() as Node3D
	ShuttleCockpit.hide_in(ship)
	_jambs_back(ship)
	if lamps:
		_amber_lamps(ship)
	return ship


## The inner corners of her hatch's frame, as the file has them (starboard), and
## where the bay's side wall is there: they stand up to 6 cm out of it, a dark wedge.
const JAMBS := [[Vector3(0.6986, 2.8011, -9.6647), 0.734], [Vector3(0.775, 2.343, -9.573), 0.847], [Vector3(0.706, 2.709, -9.646), 0.757], [Vector3(0.691, 2.795, -9.663), 0.737], [Vector3(0.775, 2.786, -9.2), 0.80]]
## The wall bends here, between two of them: the frame gets a corner of its own.
const JAMB_BEND := Vector3(0.844, 2.3, -9.5643)
static var _nose: ArrayMesh          # her nose's mesh with those corners back in the wall

static func _jambs_back(ship: Node3D) -> void:
	var nose := part(ship, "Nose") as MeshInstance3D
	if nose == null or nose.mesh == null:
		return
	if _nose == null:
		_nose = ArrayMesh.new()
		for i in nose.mesh.get_surface_count():
			var a := nose.mesh.surface_get_arrays(i)
			_jamb_bend(a, nose.position)
			var at: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			for k in at.size():
				var v := at[k] + nose.position
				for j in JAMBS:
					if Vector3(absf(v.x), v.y, v.z).distance_to(j[0]) < 0.004:
						at[k].x = float(j[1]) * signf(v.x) - nose.position.x
			a[Mesh.ARRAY_VERTEX] = at
			_nose.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
			_nose.surface_set_material(i, nose.mesh.surface_get_material(i))
	nose.mesh = _nose


## The two long faces of the frame's side (between its upper corner, the one above
## the bend, the one below it and its foot) become three round the bend.
static func _jamb_bend(a: Array, off: Vector3) -> void:
	var up: Vector3 = JAMBS[2][0]
	var by: Vector3 = JAMBS[1][0]
	var low := Vector3(0.855, 1.791, -9.462)
	var foot := Vector3(0.978, 1.124, -9.328)
	var at: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var index: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	for side: float in [1.0, -1.0]:
		var bend := -1
		for t in range(0, index.size() - 2, 3):
			var who := {}                    # which corner of this face is which
			for c in 3:
				var v := at[index[t + c]] + off
				for name: String in {"up": up, "by": by, "low": low, "foot": foot}:
					var p: Vector3 = {"up": up, "by": by, "low": low, "foot": foot}[name]
					if v.x * side > 0.0 and Vector3(absf(v.x), v.y, v.z).distance_to(p) < 0.004:
						who[name] = t + c
			if who.size() < 3 or not who.has("foot") or not who.has("up"):
				continue
			if bend == -1:
				bend = at.size()
				_twin(a, index[who.up], Vector3(JAMB_BEND.x * side, JAMB_BEND.y, JAMB_BEND.z) - off)
				at = a[Mesh.ARRAY_VERTEX]
			if who.has("by"):
				for c in 3:                  # the face over the bend
					index.append(bend if t + c == who.foot else index[t + c])
			index[who.up] = bend
	a[Mesh.ARRAY_INDEX] = index


## One more corner in a mesh, like corner `i` in all but its place.
static func _twin(a: Array, i: int, at: Vector3) -> void:
	var n: int = (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
	for k in a.size():
		if a[k] == null or k == Mesh.ARRAY_INDEX:
			continue
		var each: int = a[k].size() / n
		for e in each:
			a[k].append(a[k][i * each + e])
	a[Mesh.ARRAY_VERTEX][n] = at


## The amber lamp on either wall by the hatch: a housing with a glass in it,
## over the lit block of her own mesh (7 cm wide, 3 cm out of the plate).
static func _amber_lamps(ship: Node3D) -> void:
	var lamp := LampKit.lamp(Vector2(0.115, 0.125), [[Vector2.ZERO, Vector2(0.050, 0.060)]], AMBER_LAMP, 1.5, {"paint": Color("74767a"), "high": 0.046, "lens_round": 0.012, "round": 0.016, "screw_in": 0.013, "throw": 0.14, "edge": Vector2(0.075, 0.2)})
	for sx in [-1.0, 1.0]:
		var out := Vector3(-sx, 0, 0)
		LampKit.put(ship, Transform3D(Basis(Vector3.UP.cross(out), Vector3.UP, out), Vector3(sx * 0.741, 2.335, -8.13)), lamp).name = "AmberLamp"


static func part(ship: Node3D, called: String) -> Node3D:
	return ship.find_child(called, true, false) as Node3D


## The hatch: 0 shut, 1 down on the deck. It falls most of the way
## first (the foot would hit her nose), then the foot flips out and it lands.
static func hatch(ship: Node3D, open: float) -> void:
	var t := clampf(open, 0.0, 1.0)
	part(ship, "Ramp").rotation.x = deg_to_rad(RAMP) * smoothstep(0.0, 1.0, t)
	part(ship, "RampTip").rotation.x = deg_to_rad(RAMP_TIP) * smoothstep(0.55, 0.92, t)


## The wings: 0 spread for flight, 1 folded up. Spread, they reach 6.4 m below
## the deck line: only open them once she is clear of the ship.
static func wings(ship: Node3D, up: float) -> void:
	var t := clampf(up, 0.0, 1.0)
	for s in [["WingR", "WingTipR", 1.0], ["WingL", "WingTipL", -1.0]]:
		part(ship, s[0]).rotation.z = deg_to_rad(WING) * float(s[2]) * smoothstep(0.0, 0.85, t)
		part(ship, s[1]).rotation.z = deg_to_rad(WING_TIP) * float(s[2]) * smoothstep(0.3, 1.0, t)


## The landing legs: 0 drawn up into the belly, 1 down.
static func legs(ship: Node3D, down: float) -> void:
	part(ship, "Legs").position.y = -LEGS * smoothstep(0.0, 1.0, clampf(down, 0.0, 1.0))


## A marker's place and facing in the shuttle's own space: "Place1".."Place12"
## (standing, +z the way the man faces, from the back of the bay forward),
## "Loop1".."Loop12" (the handle each of them holds),
## "Seat1".."Seat6", "RampFoot", "RampTop", "CamInside", "Engine1".."Engine6",
## "Lamp1".."Lamp4". Of the cockpit: "Pilot", "Press_<button>" (+y out of it),
## "GripL", "GripR", "GripT", "PedalL", "PedalR" (see ShuttleCockpit).
static func spot(ship: Node3D, called: String) -> Transform3D:
	var n := part(ship, called)
	var t := n.transform
	var up := n.get_parent()
	while up != ship and up is Node3D:           # (the grips hang on the stick, the stick on the ship)
		t = (up as Node3D).transform * t
		up = up.get_parent()
	return t


## How high the ground is under a boot at `z` (shuttle space, near the middle
## line) with the hatch down: the deck, the ramp, her bay floor.
static func floor_at(z: float) -> float:
	if z < -9.29:
		return clampf(remap(z, -12.47, -9.29, 0.0, 0.94), 0.0, 0.94)
	return lerpf(0.94, FLOOR, smoothstep(-9.29, -9.05, z))


## Puts his free hand on the loop over "Place<n>" (rig.pose = "strap"). Call it
## every frame he hangs on: hand_targets moves his wrist, so this corrects
## until the fist itself is round the handle (settles in 3 or 4 frames).
static func hold(rig: TrooperRig, ship: Node3D, n: int) -> void:
	var loop: Vector3 = ship.global_transform * spot(ship, "Loop%d" % n).origin
	var g: Array = rig.grip_of(rig.off_hand())
	if rig.hand_targets.is_empty() or g.is_empty():
		rig.hand_targets = [loop]
		return
	var miss: Vector3 = loop - (g[0] as Vector3)
	rig.hand_targets = [(rig.hand_targets[0] as Vector3) + miss.limit_length(0.2) * 0.8]


## Where a man stands to shut the hatch from inside, facing its button.
static func hatch_place(ship: Node3D) -> Transform3D:
	var b := spot(ship, "Press_Hatch").origin
	return Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(b.x - 0.52, FLOOR, b.z + 0.16))


## The big red button by the hatch, on the starboard wall of the bay
## (marker "Press_Hatch"): how far it is pushed in, 0..1, and whether it is lit.
## A man standing at hatch_place() reaches it, best with his left hand:
##   rig.pose = "act"; rig.act.o_tip = ship.global_transform * AttackShuttle.spot(ship, "Press_Hatch").origin
static func hatch_button(ship: Node3D, pushed: float, lit := 0.0) -> void:
	var n := part(ship, "Key_Hatch") as MeshInstance3D
	if not n.has_meta("home"):
		n.set_meta("home", n.position)
		var m := n.mesh.surface_get_material(0).duplicate() as StandardMaterial3D
		m.emission_enabled = true
		m.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
		m.emission_texture = m.albedo_texture
		m.emission = RED_LAMP
		n.set_surface_override_material(0, m)
	n.position = (n.get_meta("home") as Vector3) - spot(ship, "Press_Hatch").basis.y.normalized() * 0.010 * clampf(pushed, 0.0, 1.0)
	(n.get_surface_override_material(0) as StandardMaterial3D).emission_energy_multiplier = 2.4 * clampf(lit, 0.0, 1.0)
