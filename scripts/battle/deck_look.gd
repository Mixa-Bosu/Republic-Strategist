class_name DeckLook
extends RefCounted
## What a boarded ship looks like inside (v0.137): the colour of her walls and
## lamps, what stands in her rooms, and the marks you can stand on. The floor
## plan is DeckPlans, the tiles and the walls are ShipDeck.
##
## Every class has its own look: dark blue for the droid navy's frigates, bare
## green steel in a Recusant, violet in a flagship, a freighter's yellow in a
## Lucrehulk, the cannon's cold light in a Subjugator, and white with red
## stripes in one of ours.

const TILE := ShipDeck.TILE
const MOD := ShipDeck.MOD

## tint: her walls. hall: the lamps along a corridor, in turn. room, big: the
## side rooms and the great ones. air: the light that is everywhere.
## cargo: what stands about for cover (FieldProps.KINDS, or a piece of the
## sci-fi kit). mark: the paint on her floors. craft: what is parked beside
## the shuttle.
const LOOKS := {
	"munificent": {"tint": "9eadcc", "hall": ["ff5a44", "c8d4ff"], "room": "ffc48a", "big": "b8c8ff", "air": "7f8fb4", "metal": "2b303b", "cargo": ["Prop_Crate3", "Prop_Crate4", "Prop_Barrel_Large", "drums"], "mark": "d8b04a", "craft": "vulture"},
	"recusant": {"tint": "8fae9f", "hall": ["ffb14a", "bfe8d0"], "room": "d8ffdc", "big": "b4e6cc", "air": "6f9a8a", "metal": "26332e", "cargo": ["drums", "duct", "Prop_Barrel_Large", "Prop_Crate4"], "mark": "d88a3a", "craft": "vulture"},
	"providence": {"tint": "8d8bb8", "hall": ["9c7bff", "d2c8ff"], "room": "ffb0d0", "big": "b6a8ff", "air": "7d78b0", "metal": "2a2738", "cargo": ["durasteel", "cases", "Prop_Crate3"], "mark": "b48cff", "craft": "vulture"},
	"subjugator": {"tint": "8fa3b4", "hall": ["ff5a44", "9fe8ff"], "room": "ffc48a", "big": "9fd8ff", "air": "6f93ac", "metal": "262d34", "cargo": ["durasteel", "duct", "drums", "Prop_Crate3"], "mark": "7fd8ff", "craft": "vulture"},
	"lucrehulk": {"tint": "c8b288", "hall": ["ffb347", "ffe2b0"], "room": "ffd9a0", "big": "ffdca8", "air": "a8926a", "metal": "3a3222", "cargo": ["cargo", "Prop_Crate3", "Prop_Crate4", "wood", "cart"], "mark": "e0a83a", "craft": "vulture"},
	"venator": {"tint": "d6d8de", "hall": ["ff5a44", "ffffff"], "room": "fff0dc", "big": "f0f4ff", "air": "9aa2b4", "metal": "3a3d44", "cargo": ["cases", "Prop_Crate3", "Prop_Crate4", "cases"], "mark": "c0392f", "craft": "v19_torrent"},
}


static var _field: FieldProps


static func look(d: Dictionary) -> Dictionary:
	return LOOKS.get(String(d.get("ship", "munificent")), LOOKS.munificent)


static func tint(d: Dictionary) -> Color:
	return Color(String(look(d).tint))


## Dark, cold and lit by her own lamps: a ship with the power low.
static func environment(d: Dictionary) -> Environment:
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color("020305")
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(String(look(d).air))
	e.ambient_light_energy = 0.42
	e.tonemap_mode = Environment.TONE_MAPPER_ACES
	e.glow_enabled = true
	e.glow_intensity = 0.9
	return e


static func _box(size: Vector3, col: Color, metal := 0.4, rough := 0.6) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	m.mesh = b
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col
	mat.metallic = metal
	mat.roughness = rough
	m.material_override = mat
	return m


static func _lit(size: Vector3, col: Color, energy := 2.0) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	m.mesh = b
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col
	mat.emission_enabled = true
	mat.emission = col
	mat.emission_energy_multiplier = energy
	m.material_override = mat
	return m


## What stands on a cover tile: cargo by default, a bridge console, a rack
## of folded droids, or the holo-table.
static func make_cover(d: Dictionary, c: Vector2i, rng: RandomNumberGenerator) -> Node3D:
	var kind := String((d.get("cover", {}) as Dictionary).get(c, ""))
	var face: Vector2i = (d.get("faces", {}) as Dictionary).get(c, Vector2i(0, 1))
	if kind != "" and kind != "barrier":
		return cover(kind, rng, face)
	var list: Array = look(d).cargo
	var pick := "durasteel" if kind == "barrier" else String(list[rng.randi() % list.size()])
	if FieldProps.KINDS.has(pick):
		if _field == null:
			_field = FieldProps.new("outpost", rng, Color.WHITE)
		var n := _field.make(pick, false)
		if n != null:
			n.scale *= Vector3(0.94, 1.0, 0.94)
			var root := Node3D.new()
			root.add_child(n)
			root.rotation.y = atan2(face.x, face.y) if kind == "barrier" else (rng.randi() % 4) * PI / 2.0
			return root
	return cover("", rng, face, pick if pick.begins_with("Prop_") else "")


static func cover(kind: String, rng: RandomNumberGenerator, face := Vector2i(0, 1), piece := "") -> Node3D:
	var root := Node3D.new()
	# Cargo is the sci-fi kit's crates and barrels from v0.34 (Quaternius).
	if kind == "":
		var pick: String = piece if piece != "" else ["Prop_Crate3", "Prop_Crate4", "Prop_Barrel_Large", "Prop_Crate3"][rng.randi() % 4]
		var n := EnvProps.kit(pick)
		if n != null and pick == "Prop_Barrel_Large":
			for j in 3:
				var bar := EnvProps.kit(pick) if j > 0 else n
				EnvProps.fit_height(bar, 1.05)
				bar.position = Vector3(cos(j * TAU / 3.0), 0, sin(j * TAU / 3.0)) * 0.32
				root.add_child(bar)
			root.rotation.y = rng.randf() * TAU
			return root
		if n != null:
			EnvProps.fit_height(n, rng.randf_range(0.95, 1.1))
			n.rotation.y = (rng.randi() % 4) * PI / 2 + rng.randf_range(-0.15, 0.15)
			root.free()
			return n
	match kind:
		"none":
			pass           # (it is part of something bigger: see dress())
		"server":
			var bank := ShipKit.prop(root, "servers", "ServerA" if rng.randf() < 0.5 else "ServerB", Vector3.ZERO, atan2(face.x, face.y), Color(1.5, 1.5, 1.6))
			bank.scale = Vector3(0.82, 0.72, 1.0)
			bank.position = -Vector3(face.x, 0, face.y) * 0.4
		"bunk":
			# One of the crew's sleeping pods, like the ones in the bunk room.
			var pod := ShipKit.prop(root, "bunk", "Pod", Vector3(0, 0.14, 0), 0.0, Color(1.7, 1.75, 1.85))
			pod.scale.x = 0.86
			for b in [[Vector3(1.8, 0.14, 0.86), Vector3(0, 0.07, 0), "23262d"], [Vector3(1.42, 0.12, 0.74), Vector3(0.19, 0.356, 0.02), "5d6878"],
					[Vector3(0.28, 0.09, 0.5), Vector3(0.72, 0.46, 0), "b9bfc7"], [Vector3(0.7, 0.03, 0.76), Vector3(-0.17, 0.43, 0.02), "7a2f33" if rng.randf() < 0.3 else "3a4a61"]]:
				var part := _box(b[0], Color(b[2]), 0.0, 0.95)
				part.position = b[1]
				root.add_child(part)
			var lamp := _lit(Vector3(0.42, 0.015, 0.05), Color("ffd9a8"), 1.3)
			lamp.position = Vector3(0.38, 1.09, 0.1)
			root.add_child(lamp)
			for n in root.get_children():
				(n as Node3D).position.z -= 0.25
			root.rotation.y = atan2(face.x, face.y)
		"console":
			var base := _box(Vector3(1.25, 0.85, 0.8), Color("2b303b"), 0.6, 0.45)
			base.position.y = 0.425
			root.add_child(base)
			var screen := _lit(Vector3(1.05, 0.04, 0.55), Color("3fa9ff") if rng.randf() < 0.7 else Color("ff8a3a"), 0.9)
			screen.position = Vector3(0, 0.87, 0)
			screen.rotation_degrees.x = 8
			root.add_child(screen)
			root.rotation.y = rng.randi_range(0, 3) * PI / 2
		"rack":
			# Half of the field's droid rack: two of them, folded up.
			var rack := FieldProps.model("droid_rack", "DroidRack", Color.WHITE)
			if rack != null:
				FieldProps._cut(rack, "droid_rack")
				var rs := EnvProps.size_of(rack)
				rack.scale = Vector3(1.6 / rs.x, 1.75 / rs.y, 0.85 / rs.z)
				rack.position.z = -0.32
				root.add_child(rack)
			var strip := _lit(Vector3(1.3, 0.05, 0.05), Color("ff4a3a"), 1.6)
			strip.position = Vector3(0, 0.06, 0.25)
			root.add_child(strip)
			root.rotation.y = atan2(face.x, face.y)
		"holotable":
			var foot := MeshInstance3D.new()
			var cyl := CylinderMesh.new()
			cyl.top_radius = 0.75
			cyl.bottom_radius = 0.6
			cyl.height = 0.8
			foot.mesh = cyl
			var fm := StandardMaterial3D.new()
			fm.albedo_color = Color("262b35")
			fm.metallic = 0.7
			fm.roughness = 0.4
			foot.material_override = fm
			foot.position.y = 0.4
			root.add_child(foot)
			var disc := MeshInstance3D.new()
			var dm := CylinderMesh.new()
			dm.top_radius = 0.66
			dm.bottom_radius = 0.66
			dm.height = 0.03
			disc.mesh = dm
			var gm := StandardMaterial3D.new()
			gm.albedo_color = Color("3fa9ff")
			gm.emission_enabled = true
			gm.emission = Color("3fa9ff")
			gm.emission_energy_multiplier = 2.5
			disc.material_override = gm
			disc.position.y = 0.82
			root.add_child(disc)
			var holo := MeshInstance3D.new()
			var pm := PrismMesh.new()
			pm.size = Vector3(0.5, 0.9, 0.16)
			holo.mesh = pm
			var hm := StandardMaterial3D.new()
			hm.albedo_color = Color(0.3, 0.75, 1.0, 0.35)
			hm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			hm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			hm.cull_mode = BaseMaterial3D.CULL_DISABLED
			holo.material_override = hm
			holo.rotation_degrees = Vector3(90, 0, 90)
			holo.position.y = 1.25
			root.add_child(holo)
			var lamp := OmniLight3D.new()
			lamp.light_color = Color("5fb8ff")
			lamp.omni_range = 6.0
			lamp.light_energy = 1.2
			lamp.position.y = 1.6
			root.add_child(lamp)
		_:
			var cols := [Color("4a4f3c"), Color("3d4654"), Color("5a4634"), Color("44484f")]
			var w := rng.randf_range(1.05, 1.3)
			var h := rng.randf_range(0.8, 1.05)
			var crate := _box(Vector3(w, h, w), cols[rng.randi() % cols.size()], 0.3, 0.7)
			crate.position.y = h / 2.0
			root.add_child(crate)
			var band := _lit(Vector3(w + 0.02, 0.06, w + 0.02), Color("ffb347"), 0.9)
			band.position.y = h * 0.72
			root.add_child(band)
			if rng.randf() < 0.35:
				var top := _box(Vector3(w * 0.6, h * 0.55, w * 0.6), cols[rng.randi() % cols.size()], 0.3, 0.7)
				top.position.y = h + h * 0.275
				top.rotation.y = rng.randf() * 0.6
				root.add_child(top)
			root.rotation.y = rng.randf_range(-0.2, 0.2)
	return root


## A ring on the floor with a name floating over it: stand here.
static func _mark(text: String, col: Color) -> Node3D:
	var root := Node3D.new()
	var ring := MeshInstance3D.new()
	var tor := TorusMesh.new()
	tor.inner_radius = 0.56
	tor.outer_radius = 0.7
	ring.mesh = tor
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col
	mat.emission_enabled = true
	mat.emission = col
	mat.emission_energy_multiplier = 2.2
	ring.material_override = mat
	ring.position.y = 0.06
	ring.name = "Ring"
	root.add_child(ring)
	var l := Label3D.new()
	l.text = text
	l.font = UITheme.font(400)
	l.font_size = 40
	l.pixel_size = 0.011
	l.outline_size = 12
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.modulate = col
	l.position.y = 2.7
	l.name = "Label"
	root.add_child(l)
	return root


## Our attack shuttle where she set them down, at the size the deck's craft
## are, her ramp down towards the room (Casper, Dec 23: "lets make it so it
## stays here so the guys arent stranded. And replace the LAAT model in the
## mission with the shuttle"). Until v0.130 the gunship was parked here.
static func parked_shuttle() -> Node3D:
	var holder := Node3D.new()
	holder.name = "ParkedShuttle"
	var ship := AttackShuttle.create()
	AttackShuttle.wings(ship, 1.0)
	AttackShuttle.hatch(ship, 1.0)
	AttackShuttle.legs(ship, 1.0)
	var k := ShipDeck.SHUTTLE_LONG / (ShipDeck.SHUTTLE_Z.y - ShipDeck.SHUTTLE_Z.x)
	ship.scale = Vector3.ONE * k
	# (her nose is -z: turned to the room, and her middle over the middle of
	# her squares)
	ship.rotation.y = -PI / 2.0
	ship.position = Vector3(-(ShipDeck.SHUTTLE_Z.x + ShipDeck.SHUTTLE_Z.y) / 2.0 * k, 0.0, 0.0)
	holder.add_child(ship)
	return holder


## Lamps, what is parked in the hangar, consoles, the escape pods and the
## marks you can stand on. `laat`: what stands on the "laat" prop's squares,
## on the deck and turned as it should be (parked_shuttle()). Returns
## {"marks": {poi id -> Node3D}, "pods": [hatch lamps]}.
static func dress(d: Dictionary, parent: Node3D, laat: Node3D) -> Dictionary:
	var out := {"marks": {}, "pods": []}
	_lamps(d, parent)
	for r in d.rooms:
		if r.kind in ["hangar", "hold", "ops", "bridge"]:
			_floor(d, parent, r)
	for pr in d.props:
		match String(pr.kind):
			"laat":
				if laat != null:
					laat.position = ShipDeck.tile_pos(d, Vector2(pr.cell))
					parent.add_child(laat)
			"sealed":
				ShipDeck._leaves(d, parent, pr.cell, pr.out, tint(d))
			"console":
				out.marks["console"] = _stand_here(d, parent, pr.cell, "Security console", Color("5fd0ff"))
				_wall_panel(d, parent, pr.cell, pr.face, Color("5fd0ff"))
			"data":
				out.marks["data"] = _stand_here(d, parent, pr.cell, "Ship's computer", Color("5fd0ff"))
				var term: Node3D = EnvProps.named(EnvProps.PROPS.lab, "Terminal")
				if term != null:
					EnvProps.fit_height(term, 1.15)
					term.scale.z *= 0.55      # (it is 0.9 m deep: half of it was in the wall)
					term.position = ShipDeck.tile_pos(d, Vector2(pr.cell) - Vector2(pr.face) * 0.41)
					term.rotation.y = atan2(pr.face.x, pr.face.y)
					parent.add_child(term)
			"helm":
				out.marks["helm"] = _stand_here(d, parent, pr.cell, "Helm", Color("ffd166"))
				var desk := cover("console", RandomNumberGenerator.new())
				desk.rotation.y = PI / 2
				desk.position = ShipDeck.tile_pos(d, Vector2(pr.cell) - Vector2(pr.face) * 0.85)
				desk.scale = Vector3(1.4, 1.0, 0.7)
				parent.add_child(desk)
			"loot":
				out.marks[String(pr.poi)] = _stand_here(d, parent, pr.cell, "Strongbox", Color("7dff9a"))
				var back := -Vector2(pr.face) * 0.56
				var chest: Node3D = EnvProps.kit("Prop_Chest")
				if chest != null:
					EnvProps.fit_width(chest, 0.9)
					chest.rotation.y = atan2(pr.face.x, pr.face.y)
					chest.position = ShipDeck.tile_pos(d, Vector2(pr.cell) + back)
				else:
					chest = _box(Vector3(0.9, 0.5, 0.3), Color("59512f"), 0.6, 0.4)
					chest.position = ShipDeck.tile_pos(d, Vector2(pr.cell) + back) + Vector3(0, 0.25, 0)
				parent.add_child(chest)
			"pods":
				out.pods = _pods(d, parent, pr)
				var cells: Array = pr.cells
				out.marks["pods"] = _stand_here(d, parent, cells[cells.size() / 2], "Escape pods", Color("ff9a3a"))
				out.marks.pods.get_node("Ring").visible = false
			"container":
				_container(d, parent, pr.cells)
			"craft":
				_craft(d, parent, pr.cell, pr.face)
			"optable":
				_op_table(d, parent, pr.cell)
			"cannon":
				_cannon(d, parent, pr.from, pr.to)
	return out


## Deck plates and paint in one of the big rooms.
static func _floor(d: Dictionary, parent: Node3D, r: Dictionary) -> void:
	var lo := Vector2(r.cells[0])
	var hi := lo
	for c in r.cells:
		lo = lo.min(Vector2(c))
		hi = hi.max(Vector2(c))
	var m := MeshInstance3D.new()
	var q := PlaneMesh.new()
	q.size = (hi - lo + Vector2.ONE) * TILE
	q.subdivide_width = 5
	q.subdivide_depth = 5
	m.mesh = q
	var mat := ShaderMaterial.new()
	mat.shader = load("res://scripts/battle/deck_floor.gdshader")
	mat.set_shader_parameter("paint", load(ShipKit.SKIN + "paint_albedo.jpg"))
	mat.set_shader_parameter("tint", tint(d))
	mat.set_shader_parameter("mark", Color(String(look(d).mark)))
	mat.set_shader_parameter("size", q.size)
	mat.set_shader_parameter("kind", {"hangar": 0, "hold": 2}.get(String(r.kind), 1))
	mat.set_shader_parameter("seed", lo.x * 0.37)
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.position = ShipDeck.tile_pos(d, (lo + hi) / 2.0) + Vector3(0, 0.012, 0)
	parent.add_child(m)


## One of the ship's own craft, parked nose to the room on three tiles by three.
static func _craft(d: Dictionary, parent: Node3D, c: Vector2i, face: Vector2i) -> void:
	var file := "res://assets/models/%s.glb" % String(look(d).craft)
	if not ResourceLoader.exists(file):
		return
	var ship: Node3D = (load(file) as PackedScene).instantiate()
	var root := Node3D.new()
	root.add_child(ship)
	parent.add_child(root)
	var box := AABB()
	var on := false
	for m in ship.find_children("*", "MeshInstance3D", true, false):
		var b: AABB = root.global_transform.affine_inverse() * (m as MeshInstance3D).global_transform * (m as MeshInstance3D).get_aabb()
		box = b if not on else box.merge(b)
		on = true
	var k := 4.6 / maxf(maxf(box.size.x, box.size.z), 0.01)
	ship.transform = Transform3D(Basis.from_scale(Vector3.ONE * k), -Vector3(box.get_center().x, box.position.y, box.get_center().z) * k) * ship.transform
	root.rotation.y = atan2(face.x, face.y)
	root.position = ShipDeck.tile_pos(d, Vector2(c))


static func _stand_here(d: Dictionary, parent: Node3D, c: Vector2i, text: String, col: Color) -> Node3D:
	var m := _mark(text, col)
	m.position = ShipDeck.tile_pos(d, Vector2(c))
	parent.add_child(m)
	return m


static func _lamps(d: Dictionary, parent: Node3D) -> void:
	var l := look(d)
	for e in d.lamps:
		var lamp := OmniLight3D.new()
		match String(e.kind):
			"hall":
				lamp.light_color = Color(String(l.hall[int(e.n) / 2 % 2]))
				lamp.omni_range = 8.0
				lamp.light_energy = 1.35
			"room":
				lamp.light_color = Color(String(l.room))
				lamp.omni_range = 7.0
				lamp.light_energy = 1.2
			"bridge":
				lamp.light_color = Color("ff7a5a")
				lamp.omni_range = 10.0
				lamp.light_energy = 1.25
			_:
				lamp.light_color = Color(String(l.big))
				lamp.omni_range = 11.0
				lamp.light_energy = 1.35
		lamp.position = ShipDeck.tile_pos(d, e.at) + Vector3(0, 3.4, 0)
		parent.add_child(lamp)


static func _wall_panel(d: Dictionary, parent: Node3D, cell: Vector2i, face: Vector2i, col: Color) -> void:
	var root := Node3D.new()
	root.position = ShipDeck.tile_pos(d, Vector2(cell) - Vector2(face) * 0.47)
	root.rotation.y = atan2(face.x, face.y)
	parent.add_child(root)
	var base := _box(Vector3(1.2, 1.1, 0.3), Color(String(look(d).metal)), 0.6, 0.45)
	base.position.y = 0.55
	root.add_child(base)
	# (Leaning back, so it can be read from above.)
	var back := _box(Vector3(1.2, 0.62, 0.1), Color(String(look(d).metal)), 0.6, 0.45)
	back.position = Vector3(0, 1.3, -0.02)
	back.rotation_degrees.x = -24
	root.add_child(back)
	for k in [-1, 0, 1]:
		var screen := _lit(Vector3(0.34, 0.44 if k == 0 else 0.3, 0.02), col if k == 0 else col.darkened(0.35), 0.55)
		screen.position = back.position + back.basis * Vector3(k * 0.38, 0, 0.06)
		screen.rotation_degrees.x = -24
		root.add_child(screen)
	var keys := _box(Vector3(1.1, 0.05, 0.3), Color("1a1f27"), 0.3, 0.6)
	keys.position = Vector3(0, 1.02, 0.2)
	keys.rotation_degrees.x = 14
	root.add_child(keys)


## The hatches of the escape pods along a wall. Returns them: their lamps say
## whether a pod is still there.
static func _pods(d: Dictionary, parent: Node3D, pr: Dictionary) -> Array:
	var out := []
	for c in pr.cells:
		var hatch := MeshInstance3D.new()
		var cyl := CylinderMesh.new()
		cyl.top_radius = 0.55
		cyl.bottom_radius = 0.55
		cyl.height = 0.12
		hatch.mesh = cyl
		var hm := StandardMaterial3D.new()
		hm.albedo_color = Color("ff9a3a")
		hm.emission_enabled = true
		hm.emission = Color("ff9a3a")
		hm.emission_energy_multiplier = 2.0
		hatch.material_override = hm
		hatch.rotation = Vector3(PI / 2.0, atan2(pr.face.x, pr.face.y), 0.0)
		hatch.position = ShipDeck.tile_pos(d, Vector2(c) - Vector2(pr.face) * 0.58) + Vector3(0, 0.75, 0)
		parent.add_child(hatch)
		out.append(hatch)
	return out


## A container in the hold, two tiles long or three, higher than a man.
static func _container(d: Dictionary, parent: Node3D, cells: Array) -> void:
	var long: bool = cells.size() > 2
	var shades := ["a8987a", "8a5a44", "6f7a86", "9a8a4e", "7c6a58"]
	var c: Vector2i = cells[0]
	var n := FieldProps.model("full_container" if long else "full_container_short", "", Color(String(shades[posmod(c.x * 7 + c.y * 3, shades.size())])).lightened(0.35))
	var mid := (Vector2(cells[0]) + Vector2(cells[-1])) / 2.0
	if n == null:
		n = _box(Vector3(cells.size() * TILE - 0.1, 1.8, 1.55), Color("6b5a3c"), 0.3, 0.7)
		n.position.y = 0.9
	else:
		var s := EnvProps.size_of(n)
		n.scale = Vector3((cells.size() * TILE - 0.12) / s.x, 1.85 / s.y, 1.58 / s.z)
	n.position += ShipDeck.tile_pos(d, mid)
	parent.add_child(n)


## The table in the operations room: the war, in light, over a round desk.
static func _op_table(d: Dictionary, parent: Node3D, cell: Vector2i) -> void:
	var root := Node3D.new()
	root.position = ShipDeck.tile_pos(d, Vector2(cell))
	parent.add_child(root)
	var l := look(d)
	for e in [[2.3, 2.05, 0.8, 0.4, String(l.metal)], [2.42, 2.42, 0.12, 0.86, String(l.metal)]]:
		var m := MeshInstance3D.new()
		var cyl := CylinderMesh.new()
		cyl.top_radius = e[0]
		cyl.bottom_radius = e[1]
		cyl.height = e[2]
		cyl.radial_segments = 24
		m.mesh = cyl
		m.material_override = ShipKit.metal(Color(String(e[4])).lightened(0.08), 0.7, 0.4)
		m.position.y = e[3]
		root.add_child(m)
	var col := Color("7fb8ff")
	var disc := MeshInstance3D.new()
	var dm := CylinderMesh.new()
	dm.top_radius = 1.95
	dm.bottom_radius = 1.95
	dm.height = 0.03
	disc.mesh = dm
	var gm := StandardMaterial3D.new()
	gm.albedo_color = Color("16345c")
	gm.emission_enabled = true
	gm.emission = Color("2f7fe0")
	gm.emission_energy_multiplier = 0.9
	disc.material_override = gm
	disc.position.y = 0.94
	root.add_child(disc)
	var holo := Node3D.new()
	holo.name = "Holo"
	holo.position.y = 1.95
	root.add_child(holo)
	var ball := SphereMesh.new()
	ball.radius = 0.62
	ball.height = 1.24
	ball.radial_segments = 20
	ball.rings = 10
	_holo(holo, ball, Vector3.ZERO, Vector3.ZERO, Color(col, 0.28))
	for r in [0.95, 1.35, 1.75]:
		var ring := TorusMesh.new()
		ring.inner_radius = r - 0.012
		ring.outer_radius = r + 0.012
		_holo(holo, ring, Vector3.ZERO, Vector3(0.18, 0, 0.1), Color(col, 0.7))
	var rng := RandomNumberGenerator.new()
	rng.seed = cell.x * 31 + cell.y
	for i in 9:
		var ship := PrismMesh.new()
		ship.size = Vector3(0.16, 0.34, 0.07)
		var a := rng.randf() * TAU
		var far := [0.95, 1.35, 1.75][i % 3] as float
		_holo(holo, ship, Vector3(cos(a) * far, sin(a) * 0.12, sin(a) * far), Vector3(PI / 2.0, -a, 0), Color("ff6a50", 0.85) if i % 3 != 1 else Color(col, 0.85))
	var lamp := OmniLight3D.new()
	lamp.light_color = col
	lamp.omni_range = 8.0
	lamp.light_energy = 1.6
	lamp.position.y = 2.0
	root.add_child(lamp)


static func _holo(parent: Node3D, mesh: Mesh, at: Vector3, turn: Vector3, col: Color) -> void:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.position = at
	m.rotation = turn
	parent.add_child(m)


## The ion cannon's barrel along the middle of the ship, from module a to b:
## as thick as the shaft it lies in, with the coils round it still charged.
static func _cannon(d: Dictionary, parent: Node3D, a: Vector2i, b: Vector2i) -> void:
	var from := ShipDeck.tile_pos(d, Vector2(a * MOD) + Vector2(-0.9, 1))
	var to := ShipDeck.tile_pos(d, Vector2(b * MOD) + Vector2(2.9, 1))
	var root := Node3D.new()
	root.name = "Cannon"
	root.position = (from + to) / 2.0
	parent.add_child(root)
	var long := to.x - from.x
	var l := look(d)
	var metal := ShipKit.metal(Color(String(l.metal)).lightened(0.12), 0.75, 0.42)
	var dark := ShipKit.metal(Color("12161b"), 0.6, 0.6)
	var rod := func(r: float, len: float, x: float, mat: Material) -> void:
		var m := MeshInstance3D.new()
		var cyl := CylinderMesh.new()
		cyl.top_radius = r
		cyl.bottom_radius = r
		cyl.height = len
		cyl.radial_segments = 28
		m.mesh = cyl
		m.material_override = mat
		m.rotation.z = PI / 2.0
		m.position = Vector3(x, 0.75, 0)
		root.add_child(m)
	var glow := StandardMaterial3D.new()
	glow.albedo_color = Color("9fefff")
	glow.emission_enabled = true
	glow.emission = Color("4fd8ff")
	glow.emission_energy_multiplier = 2.6
	# (In pieces, one a coil: the renderer lights a mesh with eight lamps at most.)
	var n := maxi(3, int(long / 3.4))
	for i in n:
		var x := -long / 2.0 + long * (i + 0.5) / n
		var tray := _box(Vector3(long / n, 0.1, TILE * 4.0), Color("0b0e12"), 0.4, 0.8)
		tray.position = Vector3(x, -0.02, 0)
		root.add_child(tray)
		rod.call(1.35, long / n, x, metal)
		rod.call(1.75, 0.55, x - 0.45, dark)
		rod.call(1.6, 0.35, x, glow)
		rod.call(1.75, 0.55, x + 0.45, dark)
		if i % 2 == 0:
			var lamp := OmniLight3D.new()
			lamp.light_color = Color("6fe0ff")
			lamp.omni_range = 9.0
			lamp.light_energy = 1.3
			lamp.position = Vector3(x, 3.2, 0)
			root.add_child(lamp)
