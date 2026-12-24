extends SceneTree
## The holsters of a man who carries real DC-17s (an ARC's two, an officer's
## one), off their own mesh in the armour files: assets/models/holsters_dc17.scn.
## (Casper, Dec 24: "editing a bodygroup to have the holsters but no pistols in
## them would also look better because we can then swap to that bodygroup where
## the holster has the pistols in them once he puts them away".)
##
## In the armour files each holster and the pistol in it are one mesh, on one
## sheet, and that pistol is a DC-17 at four fifths of its size: swapped for the
## one out of his hand it would shrink in front of your eyes. So here is
##   holster_open_l, holster_open_r         each holster, empty (their insides
##                     were always there, behind the pistols), a little wider and
##                     deeper so that a whole DC-17 fits: its rails came through
##                     the sides;
##   holster_pistol_l, holster_pistol_r     a DC-17 of the right size home in each.
## Bodygroups puts them on, GunHold shows a pistol there or in his hand.
## The paint of the leather is each regiment's own ("<reg>_clone_attachments.jpg").
## All of it is fixed to his hips: the old one went a sixth with his thigh, and
## shrank by a seventh whenever he crouched. (Holsters lets them swing.)
##   godot --headless --path . -s res://tools/bake_holsters.gd
## Prints where a DC-17 lies in them: GunHold.HOME.

const K := 1.8 / 1.42            # the files' own size to a clone's
const SHEET := 0.45              # what reaches further left than this on the sheet is leather, not pistol
const BONE := "ValveBiped.Bip01_Pelvis"

## His left holster, a man of 1.8 m standing (+X his left, +Y up, +Z ahead):
## its middle, the way a barrel points in it, and the way the top of it faces.
const MIDDLE := Vector3(0.21388, 0.93293, 0.01034)
const BARREL := Vector3(0.26035, -0.96448, 0.04477)
const TOP := Vector3(-0.0805, 0.0245, 0.9964)
## These hang a little lower and further out, their mouths tipped back towards
## his hand (degrees): straight up and down beside his belt, no wrist could put
## a pistol in them.
const LOWER := Vector3(0.006, -0.022, 0.0)
const RAKE := 10.0
## ... and where the DC-17's own middle is from there (its right, top, back).
const PISTOL := Vector3(0.0, -0.0315, 0.0985)

## Its walls from its middle, inside and out, before and after: how wide (either
## way), how deep (to its front and to its back), and the slant at the bottom
## of its back edge, which cut off a muzzle.
const WIDE := [[0.0160, 0.0265], [0.0232, 0.0325]]
const FRONT := [[0.0238, 0.0270], [0.0397, 0.0465], [0.0459, 0.0530]]
const BACK := [[0.0244, 0.0290], [0.0398, 0.0450], [0.0450, 0.0510]]
const SLANT := [[-0.0383, -0.0640], [-0.0394, -0.0660]]


func _init() -> void:
	var man: Node = load("res://assets/models/clone_unassigned_officer.fbx").instantiate()
	var was: MeshInstance3D = man.find_child("holsters_smd", true, false)
	var bones: Skeleton3D = man.find_children("*", "Skeleton3D", true, false)[0]
	var skin := Skin.new()
	skin.add_named_bind(BONE, bones.get_bone_global_rest(bones.find_bone(BONE)).affine_inverse())
	var scene := Node3D.new()
	scene.name = "holsters_dc17"
	for side in [1.0, -1.0]:
		_put(scene, "holster_open_l" if side > 0.0 else "holster_open_r", _leather(was, side), skin)
	for side in [1.0, -1.0]:
		var at := _home(side)
		_put(scene, "holster_pistol_l" if side > 0.0 else "holster_pistol_r", _pistol(at), skin)
		var x := _to_bones() * at
		print("\t\"%s\": Transform3D(%s, %s, %s, %s)," % (["l" if side > 0.0 else "r"] + [x.basis.x, x.basis.y, x.basis.z, x.origin].map(func(e): return var_to_str(e))))
	# (... and for grab_twin in tools/bake_guns.gd: its grip from his hip bone, its barrel and its top, on his right)
	var hips := _to_bones().affine_inverse() * bones.get_bone_global_rest(bones.find_bone(BONE)).origin
	var home := _home(-1.0)
	print("const HOLSTERED := [%s, %s, %s]" % [home * Vector3(0.0, -0.038, 0.058) - hips, -home.basis.z, home.basis.y])
	var out := PackedScene.new()
	out.pack(scene)
	print(ResourceSaver.save(out, "res://assets/models/holsters_dc17.scn", ResourceSaver.FLAG_COMPRESS))
	scene.free()
	man.free()
	quit()


## From his own space (a man of 1.8 m) to the skeleton's in the files.
static func _to_bones() -> Transform3D:
	var k := 0.01 / K
	return Transform3D(Vector3(k, 0, 0), Vector3(0, 0, k), Vector3(0, -k, 0), Vector3.ZERO)


## The holster's own frame: its right, its front (the pistol's top), and up out
## of it. side: 1 his left one, -1 his right one.
static func _frame(side: float) -> Transform3D:
	var m := Vector3(side, 1.0, 1.0)
	return Transform3D(Basis.looking_at(BARREL * m, TOP * m), MIDDLE * m)


## ... and where that goes.
static func _hangs(side: float) -> Transform3D:
	var f := _frame(side)
	return Transform3D(Basis(Vector3.RIGHT, -deg_to_rad(RAKE)) * f.basis, f.origin + LOWER * Vector3(side, 1.0, 1.0))


## A DC-17 in it.
static func _home(side: float) -> Transform3D:
	return _hangs(side) * Transform3D(Basis.IDENTITY, PISTOL)


func _put(scene: Node3D, nm: String, mesh: ArrayMesh, skin: Skin) -> void:
	var it := MeshInstance3D.new()
	it.name = nm
	it.mesh = mesh
	it.skin = skin
	scene.add_child(it)
	it.owner = scene
	print(nm, " ", mesh.surface_get_array_len(0), " points, ", mesh.surface_get_array_index_len(0) / 3, " triangles")


## A wall of it to its new place.
static func _moved(x: float, walls: Array) -> float:
	var near := absf(x)
	for w in walls:
		if absf(near - float(w[0])) < 0.0016:
			return signf(x) * (near + float(w[1]) - float(w[0]))
	return x


## One of the two holsters out of the old mesh, without what is in it. side: 1 his
## left one, -1 his right one.
func _leather(from: MeshInstance3D, which: float) -> ArrayMesh:
	var a := from.mesh.surface_get_arrays(0)
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
	var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	# Which pieces hang together: points in one place are one point.
	var up := range(v.size())
	var top := func(i: int) -> int:
		while int(up[i]) != i:
			up[i] = up[up[i]]
			i = up[i]
		return i
	var seen := {}
	for i in v.size():
		var at := (v[i] * 100.0 * K / 0.0002).round()
		if seen.has(at):
			up[top.call(i)] = top.call(int(seen[at]))
		else:
			seen[at] = i
	for t in range(0, ix.size(), 3):
		up[top.call(ix[t])] = top.call(ix[t + 1])
		up[top.call(ix[t + 1])] = top.call(ix[t + 2])
	var leather := {}
	for i in v.size():
		if uv[i].x < SHEET:
			leather[top.call(i)] = true
	# Its walls moved out, in its own frame; and what a side has turned by, its
	# points' normals turn too.
	var to := _to_bones()
	var now := PackedVector3Array(v)
	for i in v.size():
		var side := 1.0 if v[i].x > 0.0 else -1.0
		var p := _frame(side).affine_inverse() * (to.affine_inverse() * v[i])
		if p.y < 0.0:
			for s in SLANT:
				if absf(p.z - float(s[0])) < 0.0007:
					p.z = s[1]
		p.x = _moved(p.x, WIDE)
		p.y = _moved(p.y, FRONT if p.y > 0.0 else BACK)
		now[i] = to * (_hangs(side) * p)
	var old_way := PackedVector3Array()
	var new_way := PackedVector3Array()
	old_way.resize(v.size())
	new_way.resize(v.size())
	for t in range(0, ix.size(), 3):
		for k in 3:
			old_way[ix[t + k]] += (v[ix[t + 2]] - v[ix[t]]).cross(v[ix[t + 1]] - v[ix[t]])
			new_way[ix[t + k]] += (now[ix[t + 2]] - now[ix[t]]).cross(now[ix[t + 1]] - now[ix[t]])
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for t in range(0, ix.size(), 3):
		if not leather.has(top.call(ix[t])) or v[ix[t]].x * which < 0.0:
			continue
		for k in 3:
			var i := ix[t + k]
			st.set_normal((Quaternion(old_way[i].normalized(), new_way[i].normalized()) * n[i]).normalized())
			st.set_uv(uv[i])
			_on_hips(st)
			st.add_vertex(now[i])
	st.index()
	st.generate_tangents()
	var plain := StandardMaterial3D.new()   # only its name counts: Models.fix_materials finds the paint by it
	plain.resource_name = "clone_attachments"
	st.set_material(plain)
	return st.commit()


## A DC-17 at a clone's size, home in a holster: painted as the one in his hand
## (RoomDressing.weapon), so that nothing changes as the one takes the other's place.
func _pistol(at: Transform3D) -> ArrayMesh:
	var gun: Node3D = load("res://assets/models/dc17.fbx").instantiate()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var to := _to_bones() * at * Transform3D(Basis(Vector3.UP, PI).scaled(Vector3.ONE * K), Vector3.ZERO)
	for mi: MeshInstance3D in gun.find_children("*", "MeshInstance3D", true, false):
		var x := to
		var up: Array[Node3D] = [mi]
		while up[-1] != gun:
			up.append(up[-1].get_parent())
		for i in range(up.size() - 1, -1, -1):
			x = x * up[i].transform
		for s in mi.mesh.get_surface_count():
			var a := mi.mesh.surface_get_arrays(s)
			for i in (a[Mesh.ARRAY_INDEX] as PackedInt32Array):
				st.set_normal((x.basis.orthonormalized() * (a[Mesh.ARRAY_NORMAL][i] as Vector3)).normalized())
				st.set_uv(a[Mesh.ARRAY_TEX_UV][i])
				_on_hips(st)
				st.add_vertex(x * (a[Mesh.ARRAY_VERTEX][i] as Vector3))
	gun.free()
	st.index()
	st.generate_tangents()
	var paint := StandardMaterial3D.new()
	paint.resource_name = "dc17"
	paint.albedo_texture = load("res://assets/models/dc17.jpg")
	paint.roughness = 0.45
	paint.metallic = 0.15
	st.set_material(paint)
	return st.commit()


static func _on_hips(st: SurfaceTool) -> void:
	st.set_bones(PackedInt32Array([0, 0, 0, 0]))
	st.set_weights(PackedFloat32Array([1.0, 0.0, 0.0, 0.0]))
