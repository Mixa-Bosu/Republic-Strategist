class_name WindowDock
extends RefCounted
## The Bastion's hangar outside the Mixoo-1's windows, while she lies in her
## berth: the far wall with its ribs and lamps, in the war room's own space.

const AWAY := 22.0            ## the wall before the war room's window, from the middle of the room
const MESS_AWAY := 31.0       ## ... and the one before the mess hall's


## all_round: for somebody who walks about and looks out sideways (and out of the
## mess). Without it, what a story's camera sees.
static func make(all_round := true) -> Node3D:
	var root := Node3D.new()
	root.name = "Dock"
	_side(root, Transform3D(Basis.IDENTITY, Vector3(0, 0, -AWAY)), [-7.0, 6.0])
	if all_round:
		_side(root, Transform3D(Basis(Vector3.UP, -PI / 2.0), Vector3(MESS_AWAY, 0, 0)), [-4.0, 9.0])
		_side(root, Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(-23.0, 0, 0)), [])
		# (the corner between the first two)
		_lump(root, [[Vector3(9, 18, 0.6), Vector3(27.0, 3, -AWAY - 0.3)]], LiveSet.worn(Color("5b626d"), 3.4, 0.4, 0.6, 0.25, 0.0))
	return root


static func _side(root: Node3D, at: Transform3D, lamps: Array) -> void:
	var dock := Node3D.new()
	dock.transform = at
	root.add_child(dock)
	var wall := LiveSet.worn(Color("5b626d"), 3.4, 0.4, 0.6, 0.25, 0.0)
	var steel := LiveSet.worn(Color("454b55"), 2.2, 0.9, 0.5, 0.4, 0.0)
	var ribs := []
	for i in 6:
		var x := -16.5 + 6.6 * i
		ribs.append([Vector3(1.1, 18, 1.1), Vector3(x, 3, 0.4)])
		ribs.append([Vector3(1.5, 1.0, 1.7), Vector3(x, 5.6, 0.5)])
		LampKit.put(dock, Transform3D(Basis.IDENTITY, Vector3(x, 2.6, 0.95)), LampKit.upright(3.0, Color("cfe0ff"), 1.7))
	_lump(dock, [[Vector3(46, 18, 0.6), Vector3(0, 3, -0.3)], [Vector3(46, 0.6, 9.0), Vector3(0, -5.4, 4.0)]], wall)
	# (the beams go on over the ship)
	_lump(dock, ribs + [[Vector3(46, 0.7, 0.8), Vector3(0, 5.6, 0.2)], [Vector3(46, 0.35, 1.3), Vector3(0, -0.6, 0.6)], [Vector3(46, 0.08, 0.08), Vector3(0, 0.4, 1.2)], [Vector3(46, 0.08, 0.08), Vector3(0, -0.05, 1.2)],
			[Vector3(0.5, 0.5, 20.0), Vector3(-3.3, 8.6, 9.7)], [Vector3(0.5, 0.5, 20.0), Vector3(9.9, 8.6, 9.7)]], steel)
	_lump(dock, [[Vector3(46, 0.4, 20.0), Vector3(0, 11.6, 9.7)]], wall)
	_lump(dock, [[Vector3(46, 0.22, 0.05), Vector3(0, -0.6, 1.28)]], LiveSet.hazard(0.5, Color("a87a1c")))
	for x in lamps:
		ShipKit.lamp(dock, Vector3(x, 4.2, 5.0), Color("c6d6f4"), 5.0, 13.0, false).set_meta("own", true)


static func _lump(up: Node3D, parts: Array, mat: Material) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for p in parts:
		st.append_from(ShipKit.box(p[0]), 0, Transform3D(Basis.IDENTITY, p[1]))
	var n := MeshInstance3D.new()
	n.mesh = st.commit()
	n.material_override = mat
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	up.add_child(n)
