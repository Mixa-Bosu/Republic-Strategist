class_name StandIns
extends RefCounted
## Stand-in ships built from shapes, for the kinds we have no model of yet:
## the Subjugator, the Hutts' ships, the orbital battery, the planetary
## shield projector and the planetary ion cannon. Bow along +Z.

static func build(kind: String, size: float) -> Node3D:
	var root := Node3D.new()
	var hull_col := Color("5b5f66")
	var accent := Color("ff4a3a")
	match kind:
		"hutt_cruiser", "gunship":
			hull_col = Color("6b5a3e")
			accent = Color("b86cff")
		"corsair", "pirate_frigate":
			hull_col = Color("4a3a30")
			accent = Color("ff8a2a")
		"battery":
			hull_col = Color("8a8f96")
			accent = Color("4fa8ff")
		"subjugator":
			hull_col = Color("6a655c")
		"shieldgen":
			hull_col = Color("6e6a62")
			accent = Color("7fd8ff")
		"ioncannon":
			hull_col = Color("7a7f88")
			accent = Color("8fd0ff")
	var mat := Models.mat(hull_col, 0.6, 0.45)
	var glow := Models.glow(accent, 0.9)
	match kind:
		"munificent":
			_box(root, Vector3(size * 0.22, size * 0.16, size), Vector3.ZERO, mat)
			_box(root, Vector3(size * 0.08, size * 0.75, size * 0.22), Vector3(0, 0, -size * 0.1), mat)
			_box(root, Vector3(size * 0.3, size * 0.05, size * 0.12), Vector3(0, 0, size * 0.46), mat)
			_box(root, Vector3(size * 0.04, size * 0.04, size * 0.9), Vector3(0, size * 0.1, 0), glow)
		"providence":
			var w := MeshInstance3D.new()
			var pm := PrismMesh.new()
			pm.size = Vector3(size * 0.45, size, size * 0.18)
			w.mesh = pm
			w.rotation_degrees.x = 90
			w.material_override = mat
			root.add_child(w)
			_box(root, Vector3(size * 0.1, size * 0.22, size * 0.2), Vector3(0, size * 0.14, -size * 0.25), mat)
			_box(root, Vector3(size * 0.3, size * 0.03, size * 0.03), Vector3(0, size * 0.1, -size * 0.35), glow)
		"vulture", "arc170_fake":
			for i in 5:
				var a := float(i) / 5.0 * TAU
				_box(root, Vector3(size * 0.35, size * 0.06, size * 0.18), Vector3(cos(a), 0.1 * i, sin(a)) * size * 0.9, mat)
				_box(root, Vector3(size * 0.08, size * 0.08, size * 0.08), Vector3(cos(a), 0.1 * i + 0.05, sin(a)) * size * 0.9, glow)
		"hutt_cruiser":
			var c := MeshInstance3D.new()
			var cm := CapsuleMesh.new()
			cm.radius = size * 0.2
			cm.height = size
			c.mesh = cm
			c.rotation_degrees.x = 90
			c.material_override = mat
			root.add_child(c)
			_box(root, Vector3(size * 0.6, size * 0.05, size * 0.25), Vector3(0, 0, -size * 0.2), mat)
			_box(root, Vector3(size * 0.05, size * 0.05, size * 0.3), Vector3(0, size * 0.2, 0), glow)
		"subjugator":
			# Stand-in heavy cruiser (until we have a model): a long armoured
			# spine, a hammerhead bow, a tall tower and the great round ion
			# cannon on either side.
			_box(root, Vector3(size * 0.12, size * 0.11, size * 0.94), Vector3.ZERO, mat)
			_box(root, Vector3(size * 0.085, size * 0.17, size * 0.6), Vector3(0, 0, -size * 0.1), mat)
			_box(root, Vector3(size * 0.2, size * 0.07, size * 0.14), Vector3(0, 0, size * 0.43), mat)
			_box(root, Vector3(size * 0.07, size * 0.05, size * 0.12), Vector3(0, -size * 0.02, size * 0.53), mat)
			_box(root, Vector3(size * 0.05, size * 0.19, size * 0.09), Vector3(0, size * 0.15, -size * 0.32), mat)
			_box(root, Vector3(size * 0.15, size * 0.035, size * 0.06), Vector3(0, size * 0.25, -size * 0.31), mat)
			for sx in [-1.0, 1.0]:
				_box(root, Vector3(size * 0.09, size * 0.06, size * 0.3), Vector3(sx * size * 0.09, 0, size * 0.02), mat)
				var dish := MeshInstance3D.new()
				var dm := CylinderMesh.new()
				dm.top_radius = size * 0.13
				dm.bottom_radius = size * 0.16
				dm.height = size * 0.05
				dish.mesh = dm
				dish.rotation_degrees.z = -90.0 * sx
				dish.position = Vector3(sx * size * 0.15, 0, size * 0.05)
				dish.material_override = mat
				root.add_child(dish)
				var eye := MeshInstance3D.new()
				var em := CylinderMesh.new()
				em.top_radius = size * 0.085
				em.bottom_radius = size * 0.085
				em.height = size * 0.056
				eye.mesh = em
				eye.rotation_degrees.z = -90.0 * sx
				eye.position = dish.position
				eye.material_override = Models.glow(Color(0.7, 0.55, 1.0), 0.8)
				root.add_child(eye)
				_box(root, Vector3(size * 0.045, size * 0.05, size * 0.24), Vector3(sx * size * 0.085, 0, -size * 0.4), mat)
		"shieldgen":
			# The planetary shield projector: a hub, a slowly glowing ring and
			# three emitter arms, with a beam down to the planet.
			var hub := MeshInstance3D.new()
			var hc := CylinderMesh.new()
			hc.top_radius = size * 0.14
			hc.bottom_radius = size * 0.2
			hc.height = size * 0.34
			hub.mesh = hc
			hub.material_override = mat
			root.add_child(hub)
			var ring := MeshInstance3D.new()
			var tm := TorusMesh.new()
			tm.inner_radius = size * 0.4
			tm.outer_radius = size * 0.47
			ring.mesh = tm
			ring.material_override = mat
			root.add_child(ring)
			var core := MeshInstance3D.new()
			var cs := SphereMesh.new()
			cs.radius = size * 0.12
			cs.height = size * 0.24
			core.mesh = cs
			core.position.y = size * 0.24
			core.material_override = glow
			root.add_child(core)
			for k in 3:
				var a := TAU * k / 3.0
				var arm := Vector3(cos(a), 0, sin(a))
				_box(root, Vector3(size * 0.05, size * 0.05, size * 0.3), arm * size * 0.3, mat)
				root.get_child(root.get_child_count() - 1).rotation.y = atan2(arm.x, arm.z)
				_box(root, Vector3(size * 0.07, size * 0.07, size * 0.07), arm * size * 0.44 + Vector3(0, size * 0.04, 0), glow)
			var beam := MeshInstance3D.new()
			var bc := CylinderMesh.new()
			bc.top_radius = size * 0.03
			bc.bottom_radius = size * 0.08
			bc.height = size * 9.0
			beam.mesh = bc
			beam.material_override = Models.glow(accent, 0.35)
			beam.name = "beam"   # (the map turns it to point at the planet)
			root.add_child(beam)
		"ioncannon":
			# Stand-in planetary ion cannon: a ball turret in a cradle with a
			# long barrel raised towards the fight (models face +Z).
			var base := MeshInstance3D.new()
			var bc := CylinderMesh.new()
			bc.top_radius = size * 0.3
			bc.bottom_radius = size * 0.42
			bc.height = size * 0.16
			base.mesh = bc
			base.position.y = -size * 0.2
			base.material_override = mat
			root.add_child(base)
			var ball := MeshInstance3D.new()
			var bs := SphereMesh.new()
			bs.radius = size * 0.27
			bs.height = size * 0.54
			ball.mesh = bs
			ball.material_override = mat
			root.add_child(ball)
			var gun := Node3D.new()
			gun.rotation_degrees.x = -24
			root.add_child(gun)
			_box(gun, Vector3(size * 0.1, size * 0.1, size * 0.62), Vector3(0, 0, size * 0.46), mat)
			_box(gun, Vector3(size * 0.15, size * 0.15, size * 0.1), Vector3(0, 0, size * 0.2), mat)
			_box(gun, Vector3(size * 0.06, size * 0.06, size * 0.1), Vector3(0, 0, size * 0.8), glow)
			for sx in [-1.0, 1.0]:
				_box(root, Vector3(size * 0.06, size * 0.3, size * 0.3), Vector3(sx * size * 0.3, -size * 0.06, 0), mat)
				_box(gun, Vector3(size * 0.02, size * 0.02, size * 0.5), Vector3(sx * size * 0.07, 0, size * 0.45), glow)
		"battery":
			var c := MeshInstance3D.new()
			var cy := CylinderMesh.new()
			cy.top_radius = size * 0.4
			cy.bottom_radius = size * 0.5
			cy.height = size * 0.25
			c.mesh = cy
			c.material_override = mat
			root.add_child(c)
			_box(root, Vector3(size * 0.1, size * 0.1, size * 0.6), Vector3(0, size * 0.2, size * 0.2), glow)
		_:
			_box(root, Vector3(size * 0.4, size * 0.12, size), Vector3.ZERO, mat)
			_box(root, Vector3(size * 0.9, size * 0.04, size * 0.25), Vector3(0, 0, -size * 0.2), mat)
			_box(root, Vector3(size * 0.06, size * 0.06, size * 0.3), Vector3(0, size * 0.08, size * 0.3), glow)
	return root


static func _box(root: Node3D, sz: Vector3, pos: Vector3, mat: Material) -> void:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.position = pos
	mi.material_override = mat
	root.add_child(mi)
