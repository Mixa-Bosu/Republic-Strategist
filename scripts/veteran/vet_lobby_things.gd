class_name VetLobbyThings
extends RefCounted
## What makes the lobby of 1140 a housing block of the Outer Rim: metal panels
## with round corners on the stone, light let into the pilasters, pipes and
## ducts, doors with a panel beside them, parcel lockers, a drinks machine, a
## holo by the lifts, the droids that belong to the house and somebody's crates.
##
## On a wall everything is built in the wall's own space: x along it, y up, +z
## out into the room. on_wall() gives such a node. The writing under our signs
## (glyphs) is nobody's: strokes on a grid, the same ones for the same seed.

const KIT := preload("res://scripts/veteran/vet_lobby_kit.gd")
const S := preload("res://scripts/veteran/vet_flat_shapes.gd")
const PILASTERS := [-1.6, -5.3, -9.0, -12.7, -16.4]
const BLUE := Color("6fc8ff")
const AMBER := Color("ffb45c")
const GREEN := Color("7dff9a")


static func on_wall(up: Node3D, side: float, z: float, called := "Bay") -> Node3D:
	return KIT._node(up, called, Vector3(side * KIT.W / 2.0, 0, z), -90.0 * side)


## A light with round ends in its dark frame: w wide, h high.
static func lamp(up: Node3D, w: float, h: float, at: Vector3, col: Color, power: float, rot := Vector3.ZERO) -> void:
	S.frame(up, w, h, minf(w, h) * 0.48, 0.022, 0.024, KIT.paint("dark"), at, rot, 3)
	var m := S.plate(up, w + 0.004, h + 0.004, 0.012, minf(w, h) * 0.48, 0.003, KIT.glow(col, power), at, rot, 3)
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## A line of writing nobody here can read: n letters, each h high. Its middle is at `at`.
static func glyphs(up: Node3D, seed: int, n: int, h: float, at: Vector3, mat: Material, rot := Vector3.ZERO) -> MeshInstance3D:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed * 7919
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var k := [0]
	var t := h * 0.17
	var w := h * 0.66
	var step := w + h * 0.3
	var x := -step * n / 2.0 + h * 0.15
	var bar := func(a: Vector2, b: Vector2) -> void:
		var d := (b - a).normalized() * t * 0.5
		var s := Vector2(-d.y, d.x)
		for q: Vector2 in [a - d + s, b + d + s, b + d - s, a - d - s]:
			st.set_normal(Vector3.BACK)
			st.add_vertex(Vector3(q.x, q.y, 0))
		for i in [0, 1, 2, 0, 2, 3]:
			st.add_index(k[0] + i)
		k[0] += 4
	var lines := [
		[[0, 0, 0, 2], [0, 2, 1, 2], [1, 2, 1, 1]], [[0, 2, 1, 2], [1, 2, 0, 0], [0, 0, 1, 0]], [[0, 0, 0, 2], [1, 0, 1, 2], [0, 1, 1, 1]],
		[[0, 0, 1, 0], [1, 0, 1, 2], [0, 1, 0, 2]], [[0, 2, 0, 0], [0, 0, 1, 0], [1, 0, 1, 1]], [[0, 0, 1, 2], [0, 2, 0.45, 1.1]],
		[[0, 2, 1, 2], [0, 1, 1, 1], [0, 0, 1, 0]], [[0.5, 0, 0.5, 2], [0, 2, 1, 2], [0, 0, 0.5, 0]], [[0, 0, 0, 1], [0, 1, 1, 1], [1, 1, 1, 2], [0, 2, 0.2, 2]],
		[[0, 0, 1, 0], [0, 0, 0.5, 2], [1, 0, 0.5, 2]], [[0, 2, 1, 0], [1, 2, 1, 1.4], [0, 0, 0, 0.6]], [[0, 0, 0, 2], [0, 2, 1, 1], [1, 1, 1, 0]]]
	var was := -1
	for i in n:
		if n > 6 and i % 5 == 4 and rng.randf() < 0.6:
			x += step
			continue
		var j := rng.randi() % lines.size()
		if j == was:
			j = (j + 1) % lines.size()
		was = j
		for l in lines[j]:
			bar.call(Vector2(x + l[0] * w, (l[1] - 1.0) * h * 0.42), Vector2(x + l[2] * w, (l[3] - 1.0) * h * 0.42))
		x += step
	var m := MeshInstance3D.new()
	m.mesh = st.commit()
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	up.add_child(m)
	m.rotation_degrees = rot
	m.position = at + m.basis.z * 0.0025            # (clear of what it's written on)
	return m


## The paints of `house` that throw a shadow.
static func paints_that_cast(house: Node3D) -> Dictionary:
	var out := {}
	for m: MeshInstance3D in house.find_children("*", "MeshInstance3D", true, false):
		if m.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF and m.mesh != null:
			for i in m.mesh.get_surface_count():
				out[m.get_active_material(i)] = true
	return out


## Everything under `things` becomes one with the half of the room it stands in,
## paint by paint: a paint the room has too costs nothing more to draw. What has a
## paint of its own and only hangs on a wall throws no shadow (it would be
## drawn once more for each lamp that throws one).
static func join(house: Node3D, things: Node3D, cast: Dictionary) -> void:
	var into := house.global_transform.affine_inverse()
	for m: MeshInstance3D in things.find_children("*", "MeshInstance3D", true, false):
		if m.mesh == null or m.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
			continue
		var paints := range(m.mesh.get_surface_count()).map(func(i: int) -> Material: return m.get_active_material(i))
		if paints.all(func(p: Material) -> bool: return cast.has(p)):
			continue
		var at := (into * m.global_transform) * m.get_aabb()
		var mid := at.get_center()
		if at.position.y > 0.4 or absf(mid.x) > 6.2 or mid.z < -17.8 or mid.z > -0.4:
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if things != house:
		for c in things.get_children():
			c.reparent(house)
		things.queue_free()
	VetKit.weld(house)


# ================================================================ the walls

## Everything that lies on the two long walls. near, far: the two halves of the
## room (they are joined to it afterwards).
static func walls(near: Node3D, far: Node3D, night: bool) -> void:
	var part := func(z: float) -> Node3D: return near if z > -9.0 else far
	for s in [-1.0, 1.0]:
		for i in PILASTERS.size():
			_pilaster(on_wall(part.call(PILASTERS[i]), s, PILASTERS[i], "Pilaster"), night, i)
		for i in 4:
			var mid: float = (PILASTERS[i] + PILASTERS[i + 1]) / 2.0
			_bay(on_wall(part.call(mid), s, mid), i, s, night)
		# Upstairs: whose doors they are.
		for i in 3:
			var z: float = [-7.15, -10.85, -14.55][i]
			var n := on_wall(part.call(z), s, z, "Upstairs")
			door(n, Vector3(0, KIT.WALK_Y + 0.13, 0), 0.92, 1.98, "door" if i != 1 else "band", 40 + i + int(s) * 5, night, i == 1)
			if (i + int(s)) % 2 == 0:
				_pot(n, Vector3(1.0, KIT.WALK_Y + 0.126, 0.3), i)
		for k in 2:
			_pipes(near if k == 0 else far, s, -0.4 if k == 0 else -9.0, -9.0 if k == 0 else -17.95)
	for k in 2:
		_ceiling(near if k == 0 else far, -4.5 - 9.0 * k, night)
	# Lamps let into the floor, down both sides of the way to the lifts.
	for s in [-1.0, 1.0]:
		for i in 8:
			var z := -2.2 - i * 2.2
			var c: Node3D = part.call(z)
			S.lathe(c, [[0.0, 0.0175], [0.062, 0.0175]], KIT.glow(Color("ffd9a0"), 0.12 if night else 1.5), Vector3(s * 2.2, 0.0, z), 14).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			S.lathe(c, [[0.058, 0.022], [0.092, 0.022], [0.11, 0.0]], KIT.paint("steel"), Vector3(s * 2.2, 0.0, z), 16)


static func _pilaster(n: Node3D, night: bool, i: int) -> void:
	VetKit.box(n, Vector3(0.30, KIT.H, 0.12), Vector3(0, KIT.H / 2.0, 0.06), KIT.paint("pale"))
	S.plate(n, 0.46, 0.36, 0.17, 0.05, 0.02, KIT.paint("dark"), Vector3(0, 0.18, 0))
	S.plate(n, 0.36, 2.34, 0.03, 0.09, 0.012, KIT.paint("dark"), Vector3(0, 1.66, 0.12))
	lamp(n, 0.075, 1.15, Vector3(0, 1.72, 0.15), KIT.WARM, 0.10 if night and i % 2 == 0 else (0.6 if night else 1.15))
	for y in [0.72, 0.8, 0.88]:
		VetKit.box(n, Vector3(0.2, 0.026, 0.012), Vector3(0, y, 0.156), KIT.paint("steel"))
	glyphs(n, 60 + i, 2, 0.075, Vector3(0, 2.62, 0.1535), KIT.paint("trim"))
	# ... and upstairs a smaller one.
	S.plate(n, 0.26, 1.0, 0.025, 0.07, 0.01, KIT.paint("dark"), Vector3(0, 5.2, 0.12))
	lamp(n, 0.05, 0.6, Vector3(0, 5.2, 0.145), KIT.WARM, 0.08 if night else 1.2)


## Between two pilasters: panels low down, over them a field in a frame.
static func _bay(n: Node3D, i: int, s: float, night: bool) -> void:
	var skin := KIT.paint("panel")
	for k in 2:
		var x := -0.83 + k * 1.66
		S.plate(n, 1.6, 0.68, 0.035, 0.12, 0.014, skin, Vector3(x, 0.72, 0))
		if (i * 2 + k + int(s)) % 3 == 0:
			for j in 5:
				VetKit.box(n, Vector3(0.62, 0.022, 0.02), Vector3(x, 0.56 + j * 0.075, 0.04), KIT.paint("dark"))
		else:
			VetKit.box(n, Vector3(1.24, 0.012, 0.006), Vector3(x, 0.72, 0.037), KIT.paint("dark"))
	S.frame(n, 3.06, 1.44, 0.3, 0.05, 0.032, KIT.paint("dark"), Vector3(0, 1.98, 0))
	S.plate(n, 3.06, 1.44, 0.014, 0.3, 0.004, KIT.paint("field"), Vector3(0, 1.98, 0))
	if i == 0:
		# (the first bay upstairs has no door in it: a window onto a shaft)
		S.frame(n, 1.7, 0.9, 0.2, 0.06, 0.05, KIT.paint("dark"), Vector3(0, 5.0, 0))
		S.plate(n, 1.7, 0.9, 0.012, 0.2, 0.004, KIT.glow(Color("e8b878"), 0.03 if night else 0.42), Vector3(0, 5.0, 0)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for k in 6:
			VetKit.box(n, Vector3(0.03, 0.9, 0.03), Vector3(-0.7 + k * 0.28, 5.0, 0.03), KIT.paint("dark"))


## Two pipes and a tray of cables under the walkway.
static func _pipes(up: Node3D, s: float, a: float, b: float) -> void:
	var x: float = s * (KIT.W / 2.0)
	VetKit.rod(up, Vector3(x - s * 0.24, 3.02, a), Vector3(x - s * 0.24, 3.02, b), 0.055, KIT.paint("pipe"))
	VetKit.rod(up, Vector3(x - s * 0.24, 2.89, a), Vector3(x - s * 0.24, 2.89, b), 0.026, KIT.paint("steel"))
	VetKit.box(up, Vector3(0.24, 0.05, a - b), Vector3(x - s * 0.52, 3.08, (a + b) / 2.0), KIT.paint("dark"))
	for z in PILASTERS:
		var f: float = z
		if f < a and f > b:
			VetKit.box(up, Vector3(0.62, 0.035, 0.05), Vector3(x - s * 0.42, 3.115, f), KIT.paint("steel"))
			VetKit.box(up, Vector3(0.05, 0.3, 0.05), Vector3(x - s * 0.15, 2.96, f), KIT.paint("steel"))
			S.lathe(up, [[0.06, 0.05], [0.078, 0.05], [0.078, -0.05], [0.06, -0.05]], KIT.paint("dark"), Vector3(x - s * 0.24, 3.02, f - 0.6), 14).rotation_degrees.x = 90


## The ceiling: ribs, a duct down each side with a grating in it now and then.
static func _ceiling(up: Node3D, mid: float, night: bool) -> void:
	var h: float = KIT.H
	for i in 4:
		VetKit.box(up, Vector3(KIT.W, 0.05, 0.14), Vector3(0, h - 0.025, mid + 3.3 - i * 2.2), KIT.paint("stone"))
	for s in [-1.0, 1.0]:
		VetKit.rod(up, Vector3(s * 3.95, h - 0.34, mid + 4.4), Vector3(s * 3.95, h - 0.34, mid - 4.45), 0.24, KIT.paint("panel"))
		for i in 4:
			var z := mid + 3.3 - i * 2.2
			S.lathe(up, [[0.24, 0.05], [0.268, 0.05], [0.268, -0.05], [0.24, -0.05]], KIT.paint("dark"), Vector3(s * 3.95, h - 0.34, z), 18).rotation_degrees.x = 90
			VetKit.box(up, Vector3(0.05, 0.14, 0.05), Vector3(s * 3.95, h - 0.07, z), KIT.paint("steel"))
		for i in 2:
			var z := mid + 1.1 - i * 4.4 + 1.1
			VetKit.box(up, Vector3(0.34, 0.03, 0.7), Vector3(s * 3.95, h - 0.585, z), KIT.paint("dark"))
			for j in 5:
				VetKit.box(up, Vector3(0.28, 0.02, 0.05), Vector3(s * 3.95, h - 0.605, z - 0.24 + j * 0.12), KIT.paint("steel"), Vector3(24, 0, 0))
	# A ring of light on three rods, between the long ones.
	for z in ([-6.4] if mid > -9.0 else [-11.6]):
		var y := h - 0.62
		if night:
			S.hoop(up, 0.78, 0.045, KIT.glow(Color("ffe2b4"), 0.05), Vector3(0, y, z), Vector3.ZERO, 32).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		else:
			var ring := RangeKit.Heap.new([])
			LampKit.hoop(ring, Transform3D(Basis(Vector3.RIGHT, Vector3.BACK, Vector3.DOWN), Vector3(0, y + 0.02, z)), 0.78, Color("ffeccc"), 1.5, {"wide": 0.06, "each": 0.40, "throw": 0.0, "high": 0.04})
			ring.done(up)
		S.lathe(up, [[0.72, 0.09], [0.86, 0.09], [0.88, 0.02], [0.84, 0.0]], KIT.paint("trim"), Vector3(0, y + 0.02, z), 32, true)
		for k in 3:
			var d := Vector3(sin(TAU * k / 3.0), 0, cos(TAU * k / 3.0))
			VetKit.rod(up, Vector3(0, y + 0.08, z) + d * 0.79, Vector3(0, h, z) + d * 0.2, 0.009, KIT.paint("steel"))


## A door with round corners in a deep frame, and the panel that opens it.
## at: the middle of its sill.
static func door(n: Node3D, at: Vector3, w: float, h: float, skin: String, seed: int, night: bool, shut := false) -> void:
	var mid := at + Vector3(0, h / 2.0 + 0.02, 0)
	var c := w * 0.24
	S.frame(n, w, h, c, 0.15, 0.10, KIT.paint("dark"), mid)
	S.frame(n, w + 0.12, h + 0.12, c + 0.06, 0.035, 0.115, KIT.paint("trim"), mid)
	S.plate(n, w + 0.01, h + 0.01, 0.03, c, 0.006, KIT.paint(skin), mid)
	VetKit.box(n, Vector3(0.012, h - 0.1, 0.006), mid + Vector3(0, 0, 0.0315), KIT.paint("void"))
	for s in [-1.0, 1.0]:
		S.plate(n, w * 0.30, h * 0.34, 0.012, 0.05, 0.005, KIT.paint("panel"), mid + Vector3(s * w * 0.235, h * 0.19, 0.03))
		S.plate(n, w * 0.30, h * 0.30, 0.012, 0.05, 0.005, KIT.paint("panel"), mid + Vector3(s * w * 0.235, -h * 0.22, 0.03))
	lamp(n, 0.3, 0.035, mid + Vector3(0, h / 2.0 + 0.2, 0.0), KIT.RED if shut else KIT.WARM, 0.1 if night else 1.4)
	var p := mid + Vector3(w / 2.0 + 0.34, 0.12, 0.0)
	S.plate(n, 0.17, 0.32, 0.05, 0.035, 0.012, KIT.paint("dark"), p)
	S.plate(n, 0.11, 0.07, 0.006, 0.012, 0.002, KIT.glow(BLUE, 0.05 if night else 0.8), p + Vector3(0, 0.085, 0.05)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for k in 6:
		VetKit.box(n, Vector3(0.024, 0.024, 0.01), p + Vector3(-0.034 + (k % 3) * 0.034, -0.02 - (k / 3) * 0.04, 0.052), KIT.paint("steel"))
	glyphs(n, seed, 2, 0.06, p + Vector3(0, -0.215, 0.004), KIT.paint("paper"))


static func _pot(n: Node3D, at: Vector3, i: int) -> void:
	VetProps.put(n, ["plant_mid", "plant_small", "plant_mid"][i % 3], at, i * 70.0)


# ================================================================ things of the house

## Lockers for parcels: four rows, some big, a lamp on each; a screen in the
## middle. 2.1 wide, 1.95 high, 0.46 deep. Gives back the lamps that blink.
static func lockers(up: Node3D, side: float, z: float, night: bool) -> Node3D:
	var n := on_wall(up, side, z, "Lockers")
	S.plate(n, 2.1, 1.95, 0.42, 0.10, 0.03, KIT.paint("dark"), Vector3(0, 0.985, 0))
	VetKit.box(n, Vector3(2.0, 0.09, 0.36), Vector3(0, 0.045, 0.18), KIT.paint("void"))
	var rng := RandomNumberGenerator.new()
	rng.seed = 91
	for col in 4:
		var x: float = [-0.79, -0.31, 0.17, 0.72][col]
		var w: float = [0.44, 0.44, 0.44, 0.56][col]
		var rows: Array = [[0.40, 0.40, 0.40, 0.40], [0.82, 0.40, 0.40], [0.26, 0.26, 0.26, 0.40, 0.40], [0.62, 0.62, 0.40]][col]
		var y := 0.16
		for r in rows.size():
			var h: float = rows[r]
			var mid := Vector3(x, y + h / 2.0, 0.42)
			var skin: String = "door" if (col * 3 + r) % 5 else "band"
			S.plate(n, w - 0.02, h - 0.02, 0.022, 0.035, 0.008, KIT.paint(skin), mid)
			S.plate(n, 0.09, 0.03, 0.01, 0.012, 0.003, KIT.paint("void"), mid + Vector3(w * 0.26, -h * 0.5 + 0.075, 0.022))
			var col_: Color = [GREEN, GREEN, AMBER, KIT.RED, GREEN][rng.randi() % 5]
			S.plate(n, 0.045, 0.014, 0.006, 0.006, 0.002, KIT.glow(col_, 0.06 if night else 1.5), mid + Vector3(-w * 0.5 + 0.07, h * 0.5 - 0.045, 0.022)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			glyphs(n, 200 + col * 9 + r, 2, 0.032, mid + Vector3(w * 0.5 - 0.085, h * 0.5 - 0.045, 0.0235), KIT.paint("paper"))
			y += h + 0.012
	# Its hood, with the lamp under it.
	S.plate(n, 2.14, 0.14, 0.50, 0.03, 0.02, KIT.paint("band"), Vector3(0, 1.97, 0))
	glyphs(n, 77, 9, 0.07, Vector3(-0.42, 1.97, 0.5015), KIT.paint("paper"))
	VetKit.words(n, "PARCELS", Vector3(0.62, 1.97, 0.504), 0, 0.0016, Color("d9d2be"), 56)
	if not night:
		KIT.lamp_row(n, Vector3(1.9, 0.012, 0.03), Vector3(0, 1.893, 0.47), Vector3.DOWN, Color("ffeccc"), 1.5, 0.95)
	VetKit.weld(n)
	return n


## Something hot, something cold, something blue: it takes your coin. 1.06 wide.
static func vendor(up: Node3D, side: float, z: float, night: bool) -> Node3D:
	var n := on_wall(up, side, z, "DrinksMachine")
	S.pillow(n, Vector3(1.06, 1.92, 0.68), 0.09, KIT.paint("band"), Vector3(0, 1.02, 0.36))
	S.plate(n, 1.0, 0.12, 0.64, 0.03, 0.01, KIT.paint("dark"), Vector3(0, 0.062, 0.02))
	# The window, its shelves and what stands on them.
	S.frame(n, 0.56, 1.06, 0.09, 0.045, 0.035, KIT.paint("dark"), Vector3(-0.17, 1.24, 0.70))
	S.plate(n, 0.565, 1.065, 0.006, 0.09, 0.002, KIT.glow(Color("fff0d0"), 0.04 if night else 0.62), Vector3(-0.17, 1.24, 0.70)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var tin := ["can_blue", "can_red", "can_pale"]
	for r in 4:
		VetKit.box(n, Vector3(0.55, 0.012, 0.03), Vector3(-0.17, 0.80 + r * 0.235, 0.722), KIT.paint("steel"))
		for i in 5:
			if (r * 5 + i) % 9 == 4:
				continue
			S.lathe(n, [[0.0, 0.15], [0.026, 0.15], [0.036, 0.135], [0.036, 0.012], [0.028, 0.0]], KIT.paint(tin[(r + i / 2) % 3]), Vector3(-0.39 + i * 0.11, 0.807 + r * 0.235, 0.742), 8)
	# The side with the buttons, the slot, the flap.
	S.plate(n, 0.26, 1.06, 0.02, 0.05, 0.008, KIT.paint("dark"), Vector3(0.335, 1.24, 0.70))
	S.plate(n, 0.19, 0.12, 0.008, 0.02, 0.002, KIT.glow(BLUE, 0.05 if night else 0.9), Vector3(0.335, 1.64, 0.72)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for k in 9:
		S.lathe(n, [[0.0, 0.012], [0.016, 0.012], [0.02, 0.0]], KIT.glow([AMBER, GREEN, BLUE][k / 3], 0.04 if night else 0.7) if k % 4 == 0 else KIT.paint("steel"), Vector3(0.27 + (k % 3) * 0.065, 1.48 - (k / 3) * 0.07, 0.72), 10).rotation_degrees.x = 90
	S.plate(n, 0.10, 0.02, 0.012, 0.006, 0.003, KIT.paint("steel"), Vector3(0.335, 1.18, 0.72))
	S.plate(n, 0.13, 0.13, 0.01, 0.03, 0.004, KIT.paint("steel"), Vector3(0.335, 0.92, 0.72))
	S.plate(n, 0.62, 0.22, 0.02, 0.04, 0.008, KIT.paint("dark"), Vector3(-0.17, 0.42, 0.70))
	S.plate(n, 0.54, 0.14, 0.008, 0.03, 0.003, KIT.paint("void"), Vector3(-0.17, 0.42, 0.72))
	glyphs(n, 311, 5, 0.10, Vector3(0, 1.88, 0.7015), KIT.glow(AMBER, 0.05 if night else 1.2))
	glyphs(n, 312, 3, 0.045, Vector3(0.335, 0.80, 0.7215), KIT.paint("paper"))
	# Its pipe and its cable, up to the others.
	VetKit.rod(n, Vector3(0.40, 1.9, 0.16), Vector3(0.40, 2.92, 0.16), 0.022, KIT.paint("steel"))
	VetKit.weld(n)
	return n


## The office behind the desk: a door, keys on their hooks, a chart of who pays.
static func office(up: Node3D, side: float, night: bool) -> Node3D:
	var n := on_wall(up, side, -14.55, "Office")
	door(n, Vector3(0.62, 0.0, 0.038), 0.96, 2.06, "door", 15, night)
	VetKit.words(n, "HOUSING", Vector3(0.62, 2.45, 0.02), 0, 0.0016, Color("b08a4c"), 56)
	# forty hooks, not many keys left
	S.plate(n, 1.1, 0.86, 0.05, 0.05, 0.012, KIT.paint("dark"), Vector3(-0.92, 1.86, 0))
	var rng := RandomNumberGenerator.new()
	rng.seed = 40
	for r in 4:
		for i in 10:
			var at := Vector3(-1.37 + i * 0.1, 2.18 - r * 0.2, 0.05)
			VetKit.box(n, Vector3(0.012, 0.012, 0.03), at + Vector3(0, 0, 0.015), KIT.paint("steel"))
			if rng.randf() < 0.55:
				S.plate(n, 0.034, 0.075, 0.006, 0.012, 0.002, KIT.paint("trim" if rng.randf() < 0.6 else "paper"), at + Vector3(0, -0.045, 0.014))
	VetKit.weld(n)
	return n


## Somebody's map of the trams: lines with round corners, a lamp where you are.
static func tram_map(up: Node3D, side: float, z: float, night: bool) -> Node3D:
	var n := on_wall(up, side, z, "TramMap")
	var at := Vector3(0, 1.94, 0.014)
	S.plate(n, 2.3, 1.08, 0.035, 0.16, 0.012, KIT.paint("dark"), at)
	S.frame(n, 2.18, 0.96, 0.12, 0.018, 0.012, KIT.paint("trim"), at + Vector3(0, 0, 0.035))
	var lines := [[BLUE, [[-1.0, 0.2], [-0.6, 0.2], [-0.25, -0.12], [0.45, -0.12], [0.8, 0.2], [1.0, 0.2]]], [AMBER, [[-1.0, -0.3], [-0.5, -0.3], [-0.1, 0.1], [-0.1, 0.4]]],
		[Color("d9d2be"), [[-0.7, 0.4], [-0.7, 0.0], [-0.4, -0.3], [0.55, -0.3], [0.9, 0.04], [0.9, 0.4]]]]
	for li in lines.size():
		var l: Array = lines[li]
		var o := at + Vector3(0, 0, 0.040 + li * 0.0035)            # (where two lines cross, one lies on the other)
		var m := KIT.glow(l[0], 0.06 if night else 0.75)
		var p: Array = l[1]
		for i in p.size() - 1:
			var a := Vector3(p[i][0], p[i][1], 0)
			var b := Vector3(p[i + 1][0], p[i + 1][1], 0)
			var d := b - a
			VetKit.box(n, Vector3(d.length() + 0.012, 0.016, 0.004), o + (a + b) / 2.0, m, Vector3(0, 0, rad_to_deg(atan2(d.y, d.x)))).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for i in range(1, p.size()):
			S.lathe(n, [[0.0, 0.009], [0.016, 0.009], [0.022, 0.0]], KIT.paint("paper"), o + Vector3(p[i][0], p[i][1], 0), 10).rotation_degrees.x = 90
			glyphs(n, int(p[i][0] * 50) + 90, 3, 0.028, o + Vector3(p[i][0], p[i][1] + 0.05, 0.001), KIT.paint("paper"))
	S.lathe(n, [[0.0, 0.024], [0.03, 0.024], [0.036, 0.0]], KIT.glow(KIT.RED, 0.06 if night else 2.0), at + Vector3(0.45, -0.12, 0.040), 14).rotation_degrees.x = 90
	VetKit.weld(n)
	return n


## The house's mark over the lifts: a cut stone in six sides, light behind it.
static func mark_(up: Node3D, at: Vector3, r: float, night: bool) -> void:
	var ring := func(k: float, deep: float, wide: float, mat: Material, z: float) -> void:
		for i in 6:
			var a := Vector3(sin(TAU * i / 6.0), cos(TAU * i / 6.0), 0) * k
			var b := Vector3(sin(TAU * (i + 1) / 6.0), cos(TAU * (i + 1) / 6.0), 0) * k
			var d := b - a
			VetKit.box(up, Vector3(d.length() + wide * 0.56, wide, deep), at + (a + b) / 2.0 + Vector3(0, 0, z + deep / 2.0), mat, Vector3(0, 0, rad_to_deg(atan2(d.y, d.x))))
	ring.call(r, 0.07, 0.09, KIT.paint("trim"), 0.0)
	ring.call(r * 0.86, 0.03, 0.03, KIT.glow(BLUE, 0.06 if night else 1.1), 0.0)
	ring.call(r * 0.74, 0.055, 0.05, KIT.paint("dark"), 0.0)
	# the stone: six facets, no two in the same light
	for i in 6:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var a := Vector3(sin(TAU * i / 6.0), cos(TAU * i / 6.0), 0) * r * 0.62
		var b := Vector3(sin(TAU * (i + 1) / 6.0), cos(TAU * (i + 1) / 6.0), 0) * r * 0.62
		var top := Vector3(r * 0.08, r * 0.14, 0.13)
		a.z = 0.02
		b.z = 0.02
		var nrm := (b - a).cross(top - a).normalized()
		if nrm.z < 0.0:
			nrm = -nrm
		for v in [a, top, b]:
			st.set_normal(nrm)
			st.set_color(Color.WHITE)
			st.add_vertex(at + v)
		for v in [a, b, top]:
			st.set_normal(nrm)
			st.set_color(Color.WHITE)
			st.add_vertex(at + v)
		st.index()
		var m := MeshInstance3D.new()
		m.mesh = st.commit()
		m.material_override = KIT.paint(["gem", "gem2", "gem3"][i % 3])
		up.add_child(m)


## The holo by the lifts, on a shelf on the far wall: the house, forty floors of
## it, and the one you're on. Its light comes and goes.
static func holo(up: Node3D, at: Vector3, night: bool) -> Node3D:
	var n := KIT._node(up, "Holo", at)
	var c := KIT._node(n, "Case")
	S.plate(c, 0.92, 2.0, 0.05, 0.16, 0.015, KIT.paint("dark"), Vector3(0, 1.36, 0))
	S.frame(c, 0.78, 1.84, 0.11, 0.02, 0.02, KIT.paint("trim"), Vector3(0, 1.36, 0.05))
	S.plate(c, 0.62, 0.62, 0.012, 0.05, 0.004, KIT.paint("panel"), Vector3(0, 0.74, 0.05))
	# the shelf it stands in, half round
	S.lathe(c, [[0.0, 0.10], [0.27, 0.10], [0.30, 0.08], [0.30, 0.03], [0.24, -0.02], [0.12, -0.16], [0.0, -0.18]], KIT.paint("dark"), Vector3(0, 0.98, 0.05), 28, false, -90.0, 90.0)
	S.lathe(c, [[0.20, 0.106], [0.232, 0.106]], KIT.glow(BLUE, 0.05 if night else 2.0), Vector3(0, 0.98, 0.05), 28, false, -90.0, 90.0)
	S.lathe(c, [[0.0, 0.112], [0.09, 0.112], [0.10, 0.10]], KIT.paint("steel"), Vector3(0, 0.98, 0.17), 16)
	glyphs(c, 501, 6, 0.05, Vector3(0, 0.90, 0.0635), KIT.paint("paper"))
	for k in 4:
		S.plate(c, 0.07, 0.03, 0.008, 0.01, 0.003, KIT.glow([GREEN, AMBER, BLUE, BLUE][k], 0.05 if night else 0.9), Vector3(-0.15 + k * 0.1, 0.62, 0.062)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	VetKit.weld(c)
	if night:
		return n
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var k := [0]
	var bar := func(a: Vector3, b: Vector3, t: float, power: float) -> void:
		# (a strip that shows from every side: two of them crossed)
		var d := (b - a).normalized()
		for u: Vector3 in [Vector3.RIGHT, Vector3.UP, Vector3.BACK]:
			if absf(u.dot(d)) > 0.8:
				continue
			var s := (u - d * u.dot(d)).normalized() * t * 0.5
			for v in [a - s, b - s, b + s, a + s]:
				st.set_color(Color(power, power, power))
				st.add_vertex(v)
			for i in [0, 1, 2, 0, 2, 3]:
				st.add_index(k[0] + i)
			k[0] += 4
	var sides := 6
	for f in 21:
		var y := f * 0.036
		var r := 0.085 * (1.0 if f < 15 else 1.0 - 0.10 * (f - 14))
		for i in sides:
			var a := Vector3(sin(TAU * i / sides) * r, y, cos(TAU * i / sides) * r)
			var b := Vector3(sin(TAU * (i + 1) / sides) * r, y, cos(TAU * (i + 1) / sides) * r)
			bar.call(a, b, 0.006 if f != 1 else 0.02, 0.55 if f != 1 else 1.6)
	for i in sides:
		var d := Vector3(sin(TAU * i / sides), 0, cos(TAU * i / sides))
		bar.call(d * 0.085, d * 0.085 + Vector3(0, 0.504, 0), 0.005, 0.8)
		bar.call(d * 0.085 + Vector3(0, 0.504, 0), d * 0.034 + Vector3(0, 0.72, 0), 0.005, 0.8)
	for i in 3:
		var p := Vector3(sin(i * 2.1 + 0.5) * 0.13, 0, cos(i * 2.1 + 0.5) * 0.09)
		for j in 4:
			var d := Vector3(sin(TAU * j / 4.0), 0, cos(TAU * j / 4.0)) * 0.035
			var e := Vector3(sin(TAU * (j + 1) / 4.0), 0, cos(TAU * (j + 1) / 4.0)) * 0.035
			var tall := 0.16 + 0.07 * i
			bar.call(p + d, p + d + Vector3(0, tall, 0), 0.004, 0.4)
			bar.call(p + d + Vector3(0, tall, 0), p + e + Vector3(0, tall, 0), 0.004, 0.5)
			bar.call(p + d, p + e, 0.004, 0.4)
	var m := MeshInstance3D.new()
	m.name = "House"
	m.mesh = st.commit()
	m.material_override = CineKit.shader_mat(HOLO, {})
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(m)
	m.position = Vector3(0, 1.12, 0.17)
	# What it says, and says again.
	var w := glyphs(n, 520, 8, 0.05, Vector3(0, 2.0, 0.17), CineKit.shader_mat(HOLO, {"spin": 0.0, "power": 1.1}))
	w.name = "Says"
	var t := VetKit.words(n, "PRISM COURT", Vector3(0, 2.09, 0.17), 0, 0.0015, Color(0.45, 0.8, 1.0, 0.9), 56, 1.3)
	t.name = "Name"
	return n


const HOLO := "shader_type spatial; render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled; uniform float spin = 0.35; uniform float power = 1.0; varying float y; varying float c; float h(float x) { return fract(sin(x * 91.7) * 4375.5); } void vertex() { float a = TIME * spin; VERTEX.xz = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * VERTEX.xz; float slip = step(0.985, h(floor(TIME * 9.0) + floor(VERTEX.y * 14.0))); VERTEX.x += slip * 0.03; y = VERTEX.y; c = spin > 0.0 ? COLOR.r : 1.0; } void fragment() { float line = 0.72 + 0.28 * sin(y * 700.0 - TIME * 9.0); float band = 1.0 + 0.5 * smoothstep(0.93, 1.0, sin(y * 3.0 - TIME * 1.3)); float go = 0.86 + 0.14 * h(floor(TIME * 17.0)); go *= 1.0 - 0.6 * step(0.988, h(floor(TIME * 11.0) + 3.0)); ALBEDO = vec3(0.30, 0.66, 1.0) * c * power * line * band * go; }"


## The far wall: panels beside the lifts, the house's mark, a light over each door.
static func far_wall(up: Node3D, night: bool) -> void:
	var n := KIT._node(up, "FarWall", Vector3(0, 0, -KIT.L))
	for e in [[-5.72, 1.4], [-3.55, 0.72 - 0.1]]:
		S.plate(n, e[1], 0.68, 0.035, 0.12, 0.014, KIT.paint("panel"), Vector3(e[0], 0.72, 0))
	for e in [[-5.72, 1.4]]:
		S.frame(n, e[1], 1.44, 0.26, 0.05, 0.032, KIT.paint("dark"), Vector3(e[0], 1.98, 0))
		S.plate(n, e[1], 1.44, 0.014, 0.26, 0.004, KIT.paint("field"), Vector3(e[0], 1.98, 0.006))
	mark_(n, Vector3(-0.4, 4.72, 0.015), 0.92, night)
	for x in [-3.4, 2.6]:
		# two long lamps either side of it
		lamp(n, 0.07, 1.7, Vector3(x, 4.72, 0.015), KIT.WARM, 0.08 if night else 1.5)
		S.frame(n, 0.5, 2.0, 0.2, 0.04, 0.03, KIT.paint("dark"), Vector3(x, 4.72, 0))
	glyphs(n, 1140, 14, 0.13, Vector3(-0.4, 3.24 + 0.42, 0.016), KIT.paint("trim"))
	VetKit.box(n, Vector3(12.9, 0.06, 0.05), Vector3(0, 3.42, 0.025), KIT.paint("trim"))
	# the line on the floor that brings you to the one that works
	for k in 3:
		var c := KIT._node(n, "Arrow", Vector3(KIT.LIFT_X, 0.0, 1.5 + k * 0.55))
		for s in [-1.0, 1.0]:
			VetKit.box(c, Vector3(0.27, 0.009, 0.05), Vector3(s * 0.088, 0.0045, 0.10), KIT.glow(AMBER, 0.05 if night else 0.85), Vector3(0, s * -42.0, 0)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	VetKit.weld(n)


## The inside of the wall the doors are in (the front's own stone is outside
## stone, in the street's light): clad like the rest, warm air over the doors,
## the hour. Turned round, so that +z looks into the hall.
static func front_wall(up: Node3D, night: bool) -> void:
	var n := KIT._node(up, "InnerWall", Vector3(0, 0, -0.25), 180.0)
	var g: float = VetFront.GLASS_W
	var gh: float = VetFront.GLASS_H
	var w: float = KIT.W / 2.0 - g
	for s in [-1.0, 1.0]:
		var x: float = s * (g + w / 2.0)
		VetKit.box(n, Vector3(w, KIT.H, 0.05), Vector3(x, KIT.H / 2.0, 0.025), KIT.paint("stone"))
		S.plate(n, w - 0.5, 0.68, 0.035, 0.12, 0.014, KIT.paint("panel"), Vector3(x + s * 0.06, 0.72, 0.05))
		S.frame(n, w - 0.6, 1.44, 0.26, 0.05, 0.032, KIT.paint("dark"), Vector3(x + s * 0.06, 1.98, 0.05))
		S.plate(n, w - 0.6, 1.44, 0.014, 0.26, 0.004, KIT.paint("field"), Vector3(x + s * 0.06, 1.98, 0.05))
		VetKit.box(n, Vector3(w, 0.22, 0.03), Vector3(x, 0.11, 0.065), KIT.paint("dark"))
		# a post beside the glass, with its light
		S.plate(n, 0.26, gh + 0.2, 0.12, 0.05, 0.02, KIT.paint("dark"), Vector3(s * (g + 0.12), (gh + 0.2) / 2.0, 0.05))
		lamp(n, 0.06, 2.0, Vector3(s * (g + 0.12), 2.0, 0.17), KIT.WARM, 0.08 if night else 1.15)
		VetKit.box(n, Vector3(0.03, 2.2, 0.02), Vector3(s * 2.9, 5.2, 0.06), KIT.paint("dark"))
	VetKit.box(n, Vector3(g * 2.0, KIT.H - gh, 0.05), Vector3(0, gh + (KIT.H - gh) / 2.0, 0.025), KIT.paint("stone"))
	S.plate(n, g * 2.0 + 0.5, 0.16, 0.10, 0.04, 0.02, KIT.paint("dark"), Vector3(0, gh + 0.02, 0.05))
	# warm air over the doors
	S.pillow(n, Vector3(2.7, 0.34, 0.36), 0.07, KIT.paint("band"), Vector3(0, gh + 0.32, 0.22))
	for i in 7:
		VetKit.box(n, Vector3(2.4, 0.016, 0.02), Vector3(0, gh + 0.21 + i * 0.036, 0.402), KIT.paint("dark"))
	glyphs(n, 808, 12, 0.12, Vector3(0, 4.62, 0.0515), KIT.paint("trim"))
	# ten hours to a round here
	var at := Vector3(0, 5.42, 0.05)
	S.lathe(n, [[0.0, 0.05], [0.44, 0.05], [0.5, 0.07], [0.54, 0.05], [0.54, 0.0]], KIT.paint("dark"), at, 36).rotation_degrees.x = 90
	for i in 10:
		var a := TAU * i / 10.0
		VetKit.box(n, Vector3(0.018, 0.075, 0.008), at + Vector3(sin(a) * 0.37, cos(a) * 0.37, 0.054), KIT.glow(KIT.WARM, 0.06 if night else 1.1), Vector3(0, 0, -rad_to_deg(a))).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for e in [[0.22, 0.026, 262.0, 0.062], [0.32, 0.016, 108.0, 0.068]]:
		var a := deg_to_rad(e[2])
		VetKit.box(n, Vector3(e[1], e[0], 0.006), at + Vector3(sin(a) * e[0] * 0.42, cos(a) * e[0] * 0.42, e[3]), KIT.paint("paper"), Vector3(0, 0, -e[2]))
	for m: Node in n.find_children("*", "GeometryInstance3D", true, false):
		(m as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	VetKit.weld(n)


# ================================================================ whose things they are

## A droid or a crate that may not be there yet (the models come from another
## hand): nothing instead of a grey box.
static func put(up: Node3D, name: String, at: Vector3, yaw := 0.0, k := 1.0) -> Node3D:
	if not VetProps.PROPS.has(name):
		return null
	return VetProps.put(up, name, at, yaw, k)


## The house's gonk by the wall, plugged in for the night.
static func gonk_dock(up: Node3D, side: float, z: float, night: bool) -> Node3D:
	var n := on_wall(up, side, z, "Dock")
	S.plate(n, 0.46, 0.72, 0.09, 0.07, 0.02, KIT.paint("band"), Vector3(0.62, 1.56, 0.014))
	lamp(n, 0.05, 0.3, Vector3(0.48, 1.6, 0.104), GREEN, 0.05 if night else 1.4)
	S.lathe(n, [[0.0, 0.05], [0.045, 0.05], [0.055, 0.0]], KIT.paint("dark"), Vector3(0.68, 1.42, 0.104), 16).rotation_degrees.x = 90
	glyphs(n, 610, 3, 0.045, Vector3(0.68, 1.78, 0.1055), KIT.paint("dark"))
	VetKit.cable(n, [Vector3(0.68, 1.42, 0.14), Vector3(0.70, 1.02, 0.30), Vector3(0.52, 0.74, 0.40), Vector3(0.18, 0.80, 0.48)], 0.016, KIT.paint("rubber"))
	VetKit.weld(n)
	put(n, "gonk", Vector3(0, 0, 0.52), 0.0)
	return n


## The droid that has been at the dead lift for a week: his hatch in the wall is
## open, he's plugged in.
static func mender(up: Node3D, at: Vector3, night: bool) -> Node3D:
	var n := KIT._node(up, "Mender", at)
	S.plate(n, 0.62, 0.74, 0.02, 0.07, 0.006, KIT.paint("void"), Vector3(0.05, 1.12, 0))
	S.frame(n, 0.62, 0.74, 0.07, 0.05, 0.04, KIT.paint("steel"), Vector3(0.05, 1.12, 0))
	for i in 6:
		var x := -0.18 + i * 0.09
		VetKit.cable(n, [Vector3(x, 1.42, 0.03), Vector3(x + 0.02 * (i % 3 - 1), 1.12, 0.055), Vector3(x + 0.03, 0.8, 0.03)], 0.009, KIT.paint(["can_red", "rubber", "can_blue", "trim", "rubber", "can_pale"][i]))
	for k in 3:
		S.plate(n, 0.10, 0.10, 0.03, 0.015, 0.006, KIT.paint("panel"), Vector3(-0.13 + k * 0.17, 0.94 + (k % 2) * 0.2, 0.02))
		KIT.lightbox(n, Vector3(0.014, 0.014, 0.008), Vector3(-0.16 + k * 0.17, 0.965 + (k % 2) * 0.2, 0.053), [KIT.RED, AMBER, GREEN][k], 0.06 if night else 2.2)
	# its lid leans on the wall
	S.plate(n, 0.66, 0.78, 0.018, 0.07, 0.006, KIT.paint("door"), Vector3(0.12, 0.39, 0.16), Vector3(-9, 0, 0))
	VetKit.weld(n)
	put(n, "astromech_b", Vector3(-0.30, 0, 0.78), 160.0)
	var c := KIT._node(n, "Lead")
	VetKit.cable(c, [Vector3(-0.02, 0.98, 0.05), Vector3(0.10, 0.62, 0.30), Vector3(-0.02, 0.50, 0.52), Vector3(-0.16, 0.62, 0.60)], 0.014, KIT.paint("rubber"))
	VetKit.weld(c)
	return n


## Somebody moves out, or in: his crates by the wall till his lift comes.
static func movers(up: Node3D, at: Vector3) -> Node3D:
	var n := KIT._node(up, "Movers", at)
	put(n, "crate_orange", Vector3(0.12, 0, -0.02), 90.0)
	put(n, "crate_orange", Vector3(0.14, 0.62, -0.05), 82.0)
	put(n, "crate_orange", Vector3(0.12, 0, 0.72), 270.0)
	VetProps.put(n, "crate_tote", Vector3(0.12, 0.622, 0.74), 96.0)
	VetProps.put(n, "hand_truck", Vector3(-0.62, 0, 0.36), -80.0)
	return n


## What the house has against its walls: lockers, drinks, the office, the holo,
## its droids, and the crates of somebody who moves. Out of everybody's way.
static func furnish(up: Node3D, night: bool) -> void:
	# (each half then goes into that half of the room, paint by paint: they'd be a
	# hundred meshes else)
	var near: Node3D = KIT._node(up, "ThingsNear", Vector3.ZERO)
	front_wall(near, night)
	KIT.board(near, Vector3(6.486, 1.72, -7.5), -90.0, ["CURFEW 22:00", "KEEP YOUR DOOR SHUT", "PERMITS: FLOOR 2", "THE CONFEDERACY", "THANKS YOU", "FOR YOUR SILENCE"])
	KIT.board(near, Vector3(-6.486, 1.72, -7.15), 90.0, ["PRISM COURT", "HOUSING OFFICE", "WATER OFF:", "DAYS 2  4  6", "NO COOKING", "ON THE LANDINGS"])
	gonk_dock(near, -1.0, -3.5, night)
	vendor(near, 1.0, -3.0, night)
	movers(near, Vector3(5.95, 0, -8.55))
	var far: Node3D = KIT._node(up, "ThingsFar", Vector3.ZERO)
	far_wall(far, night)
	tram_map(far, -1.0, -10.85, night)
	lockers(far, 1.0, -10.55, night)
	office(far, 1.0, night)
	holo(far, Vector3(-4.05, 0, -KIT.L), night)
	mender(far, Vector3(2.76, 0, -KIT.L), night)
	for e in [["Near", near], ["Far", far]]:
		var half := up.get_node(String(e[0])) as Node3D
		join(half, e[1], paints_that_cast(half))


## The tower on top of the front stands with its foot in our ceiling, and those
## of the houses beside it lean in: from the street you'd not see it, in here
## blue bits of them hung over the pillars. Inside our walls they start over the roof.
static func towers_out(town: Node3D, house: Node3D) -> void:
	var hall := AABB(Vector3(-7.4, 0.0, -19.0), Vector3(14.8, KIT.H + 0.2, 18.8))
	for m: MeshInstance3D in town.find_children("Tower*", "MeshInstance3D", true, false) + town.find_children("Solid*", "MeshInstance3D", true, false):
		# (and the floor over the porch, that reached in under our ceiling)
		var foot := 0.0 if String(m.name).begins_with("Tower") else 6.0
		var xf := house.global_transform.affine_inverse() * m.global_transform
		if not (xf * m.get_aabb()).intersects(hall):
			continue
		var back := xf.affine_inverse()
		var whole := ArrayMesh.new()
		for s in m.mesh.get_surface_count():
			var arr := m.mesh.surface_get_arrays(s)
			var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			for i in v.size():
				var p := xf * v[i]
				if p.y > foot and p.y < hall.end.y and p.z < -0.3 and p.z > -26.0 and absf(p.x) < 16.0:
					v[i] = back * Vector3(p.x, hall.end.y + 0.05, p.z)
			arr[Mesh.ARRAY_VERTEX] = v
			whole.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
			whole.surface_set_material(s, m.mesh.surface_get_material(s))
		m.mesh = whole


## The boxes for whoever walks there: [middle, size, name].
static func boxes_of() -> Array:
	return [[Vector3(-6.0, 0.55, -3.5), Vector3(0.6, 1.1, 0.7), "gonk"], [Vector3(2.46, 0.55, -17.22), Vector3(0.75, 1.1, 0.75), "astromech"],
		[Vector3(5.98, 0.62, -8.18), Vector3(0.9, 1.24, 1.44), "crates"]]


## A mouse droid with rounds to do: along its line, there and back; it stops for
## boots. walk: [points]. Somebody calls tick(delta, [who is about, in its space]).
class Mouse:
	extends Node3D
	var line: Array = []
	var _i := 1
	var _v := 0.0
	var _wait := 1.5
	var _t := 0.0
	var _body: Node3D

	func setup(points: Array) -> void:
		line = points
		position = line[0]
		_body = VetProps.put(self, "mouse_droid", Vector3.ZERO)

	func tick(delta: float, about: Array) -> void:
		_t += delta
		var to: Vector3 = line[_i] - position
		to.y = 0.0
		var far := to.length()
		var want := 1.25 if _wait <= 0.0 else 0.0
		_wait = maxf(0.0, _wait - delta)
		var way := to / maxf(far, 0.001)
		for p: Vector3 in about:
			var d := p - position
			d.y = 0.0
			if d.length() < 1.5 and d.normalized().dot(way) > 0.2:
				want = 0.0
		if far < 0.5:
			want = minf(want, 0.35)
		var turn := wrapf(atan2(way.x, way.z) - rotation.y, -PI, PI)
		if absf(turn) > 0.35:
			want = 0.0
		if _wait <= 0.0:
			rotation.y += clampf(turn, -3.2 * delta, 3.2 * delta)
		_v = move_toward(_v, want, delta * 2.4)
		position += way * minf(_v * delta, far)
		_body.position.y = 0.0015 * sin(_t * 31.0) * _v
		if far < 0.05:
			_i = (_i + 1) % line.size()
			if randf() < 0.4:
				_wait = randf_range(0.6, 2.4)
