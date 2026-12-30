extends Node
## The B1s of the army on the plain (RunArmy, RunMarcher), out of the poses in
## tools/march_moves.gd:
##   assets/anims/droid_march.res     clips for the ones that come close
##   assets/env/march/b1.res          the droid as one mesh of about 2100
##                                    triangles, b1_far.res a coarser one; every
##                                    point belongs to one bone (UV2.x)
##   assets/env/march/b1_way.res      where each bone is at every moment, as a
##                                    picture (two points a bone across: how it
##                                    is turned, where it is; a moment down)
##   assets/env/march/b1_skin.jpg     its paint, pack, head and blaster on one sheet
##   assets/env/march/aat*            the same for the tank, whose turret looks about
##
##   godot --headless --path . res://tools/bake_march.tscn       (then --import; ONLY=tanks for those)

const Moves := preload("res://tools/march_moves.gd")
const Coarser := preload("res://tools/coarser.gd")
const TO := "res://assets/env/march/"
const CLIPS := "res://assets/anims/droid_march.res"
const ROUND := ["across", "slung", "run"]    ## these go round and round: ROWS moments each
const ONCE := ["wake", "off", "off_slung"]
const ROWS := 24
const FPS := 20.0                            ## of the others in the picture
const KEYS := 30.0                           ## a second, in the clips
const TRIS := {"body": 1420, "gun": 250, "pack": 130, "head": 300}
const TRIS_FAR := {"body": 640, "gun": 90, "pack": 56, "head": 120}
const SHEET := 512                           ## a quarter of the sheet

var rig: DroidRig
var moves: Moves


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(TO))
	if OS.get_environment("ONLY") == "tanks":
		_tanks()
		get_tree().quit()
		return
	rig = DroidRig.create(false)
	add_child(rig)
	rig._player.active = false
	rig.body.active = false
	rig.set_process(false)
	moves = Moves.new(rig)
	_clips()
	_droids()
	_tanks()
	get_tree().quit()


# ================================================================ clips

func _clips() -> void:
	var lib := AnimationLibrary.new()
	var sk := rig._sk
	var k := 1.0 / moves._x.basis.get_scale().x
	var chest := sk.find_bone(Moves.VB + "Spine4")
	for clip: String in Moves.CLIPS:
		var secs := float(Moves.CLIPS[clip])
		var a := Animation.new()
		a.length = secs
		a.loop_mode = Animation.LOOP_LINEAR if clip in ROUND else Animation.LOOP_NONE
		var n := roundi(secs * KEYS)
		var turns: Array = []
		var hips := []
		var guns := []
		for f in n + 1:
			moves.pose(clip, secs * f / n)
			turns.append(range(sk.get_bone_count()).map(func(i: int) -> Quaternion: return sk.get_bone_pose_rotation(i)))
			hips.append(sk.get_bone_pose_position(0))
			# (against the bone itself, in its own measure)
			var bone := moves.bone("Spine4")
			guns.append(Transform3D(bone.basis.inverse() * moves.gun_at().basis, bone.basis.inverse() * (moves.gun_at().origin - bone.origin) * k))
		var last := n - 1 if clip in ROUND else n
		for i in sk.get_bone_count():
			var still := range(n + 1).all(func(f: int) -> bool: return (turns[f][i] as Quaternion).angle_to(turns[0][i]) < 0.0004)
			var t := a.add_track(Animation.TYPE_ROTATION_3D)
			a.track_set_path(t, NodePath(".:" + sk.get_bone_name(i)))
			for f in (0 if still else last) + 1:
				a.rotation_track_insert_key(t, secs * f / n, turns[f][i])
		var h := a.add_track(Animation.TYPE_POSITION_3D)
		a.track_set_path(h, NodePath(".:" + sk.get_bone_name(0)))
		var gp := a.add_track(Animation.TYPE_POSITION_3D)
		a.track_set_path(gp, ^"Held/E5")
		var gr := a.add_track(Animation.TYPE_ROTATION_3D)
		a.track_set_path(gr, ^"Held/E5")
		for f in last + 1:
			a.position_track_insert_key(h, secs * f / n, hips[f])
			a.position_track_insert_key(gp, secs * f / n, (guns[f] as Transform3D).origin)
			a.rotation_track_insert_key(gr, secs * f / n, (guns[f] as Transform3D).basis.get_rotation_quaternion())
		lib.add_animation(clip, a)
	ResourceSaver.save(lib, CLIPS, ResourceSaver.FLAG_COMPRESS)
	print("clips ", lib.get_animation_list(), " bone ", chest)


# ================================================================ the droid as one mesh

func _droids() -> void:
	var slots := {}              # bone (-1: the blaster) -> its place in the picture
	var parts := []
	var paint := []
	for m: MeshInstance3D in rig.find_children("*", "MeshInstance3D", true, false):
		if m.mesh == null or not m.is_visible_in_tree():
			continue
		var what: String = "gun" if m.skin == null else ("head" if "head" in m.name else ("pack" if "backpack" in m.name else "body"))
		parts.append([m, 0, what])
		paint.append((m.get_active_material(0) as BaseMaterial3D).albedo_texture)
	for far: bool in [false, true]:
		var out := _one()
		for i in parts.size():
			var m: MeshInstance3D = parts[i][0]
			_cut(m.mesh, 0, (TRIS_FAR if far else TRIS)[parts[i][2]], i, func(v: int, a: Array, per: int) -> Array:
				return _on_bone(m, v, a, per, slots), out)
		_save(out, "b1_far" if far else "b1", {"clips": _rows(), "stride": Moves.WALK * Moves.WALK_SECS, "run": Moves.RUN * Moves.RUN_SECS, "went": _went()})
	_sheet(paint, "b1_skin")
	# where every bone is
	var bones := slots.keys()
	var n := 0
	for r: Array in _rows().values():
		n += int(r[1])
	var img := Image.create_empty(bones.size() * 2, n, false, Image.FORMAT_RGBAH)
	var y := 0
	for clip: String in ROUND + ONCE:
		var many: int = _rows()[clip][1]
		for f in many:
			moves.pose(clip, float(Moves.CLIPS[clip]) * f / (many if clip in ROUND else many - 1))
			for s in bones.size():
				var t: Transform3D = moves.gun_at() if bones[s] == -1 else moves._g[bones[s]]
				_point(img, s, y, t, f > 0)
			y += 1
	ResourceSaver.save(ImageTexture.create_from_image(img), TO + "b1_way.res", ResourceSaver.FLAG_COMPRESS)
	print("bones ", bones.size(), " moments ", n)


## clip -> [its first line in the picture, how many, how long it takes]
func _rows() -> Dictionary:
	var out := {}
	var y := 0
	for clip: String in ROUND + ONCE:
		var n := ROWS if clip in ROUND else ceili(float(Moves.CLIPS[clip]) * FPS) + 1
		out[clip] = [y, n, Moves.CLIPS[clip]]
		y += n
	return out


## How far they have come while they set off, FPS times a second.
func _went() -> Dictionary:
	var out := {}
	for clip: String in ["off", "off_slung"]:
		var n := ceili(float(Moves.CLIPS[clip]) * FPS) + 1
		var a := PackedFloat32Array()
		for f in n:
			a.append(moves.went(clip, float(Moves.CLIPS[clip]) * f / (n - 1)))
		out[clip] = a
	return out


func _point(img: Image, s: int, y: int, t: Transform3D, after: bool) -> void:
	var q := t.basis.get_rotation_quaternion()
	if after:                    # (the short way round from the moment before)
		var was := img.get_pixel(s * 2, y - 1)
		if q.dot(Quaternion(was.r, was.g, was.b, was.a)) < 0.0:
			q = -q
	img.set_pixel(s * 2, y, Color(q.x, q.y, q.z, q.w))
	img.set_pixel(s * 2 + 1, y, Color(t.origin.x, t.origin.y, t.origin.z))


## The bone a point belongs to most, and the point and its normal as that bone has them.
func _on_bone(m: MeshInstance3D, v: int, a: Array, per: int, slots: Dictionary) -> Array:
	var bone := -1
	var x := Transform3D.IDENTITY
	if m.skin != null:
		var most := 0.0
		var b := 0
		for k in per:
			if a[Mesh.ARRAY_WEIGHTS][v * per + k] > most:
				most = a[Mesh.ARRAY_WEIGHTS][v * per + k]
				b = a[Mesh.ARRAY_BONES][v * per + k]
		bone = m.skin.get_bind_bone(b)
		if bone < 0:
			bone = rig._sk.find_bone(m.skin.get_bind_name(b))
		x = moves._rest[bone].affine_inverse() * (moves._x * rig._sk.get_bone_global_rest(bone) * m.skin.get_bind_pose(b))
	if not slots.has(bone):
		slots[bone] = slots.size()
	return [x * (a[Mesh.ARRAY_VERTEX][v] as Vector3), (x.basis * (a[Mesh.ARRAY_NORMAL][v] as Vector3)).normalized(), slots[bone]]


# ================================================================ the tank

func _tanks() -> void:
	var t := EnvProps.scene_part("field/aat.glb", "aat")
	add_child(t)
	var out := _one()
	var paint := []
	var who := t.find_children("*", "MeshInstance3D", true, false)
	for i in who.size():
		var m: MeshInstance3D = who[i]
		for s in m.mesh.get_surface_count():
			var tex := (m.get_active_material(s) as BaseMaterial3D).albedo_texture
			if not tex in paint:
				paint.append(tex)
			_cut(m.mesh, s, [2600, 360, 360][s] if i == 0 else [560, 320][i - 1], paint.find(tex), func(v: int, a: Array, _per: int) -> Array:
				return [a[Mesh.ARRAY_VERTEX][v], a[Mesh.ARRAY_NORMAL][v], i], out)
	var lamp := RunArmy.lamp_box()
	for side: float in [1.0, -1.0]:
		_cut(lamp, 0, 9999, paint.find(((who[1] as MeshInstance3D).get_active_material(0) as BaseMaterial3D).albedo_texture), func(v: int, a: Array, _per: int) -> Array:
			return [(a[Mesh.ARRAY_VERTEX][v] as Vector3) + RunArmy.LAMP * Vector3(side, 1, 1), a[Mesh.ARRAY_NORMAL][v], 0], out)
	_save(out, "aat", {"round": 14.6})
	_sheet(paint, "aat_skin")
	# it floats, and its turret looks from side to side
	var img := Image.create_empty(6, ROWS, false, Image.FORMAT_RGBAH)
	for f in ROWS:
		var a := TAU * f / ROWS
		var hull := Transform3D(Basis.from_euler(Vector3(0.010 * sin(a * 2.0), 0, 0.012 * sin(a + 1.0))), Vector3(0, 0.035 * sin(a * 3.0), 0))
		var turret := hull * Transform3D(Basis(Vector3.UP, 0.30 * sin(a)), (who[1] as Node3D).position)
		var gun := turret * Transform3D(Basis(Vector3.RIGHT, 0.03 * sin(a * 2.0)), (who[2] as Node3D).position)
		for s in 3:
			_point(img, s, f, [hull, turret, gun][s], f > 0)
	ResourceSaver.save(ImageTexture.create_from_image(img), TO + "aat_way.res", ResourceSaver.FLAG_COMPRESS)
	t.queue_free()


# ================================================================ meshes

func _one() -> Array:
	var out := []
	out.resize(Mesh.ARRAY_MAX)
	out[Mesh.ARRAY_VERTEX] = PackedVector3Array()
	out[Mesh.ARRAY_NORMAL] = PackedVector3Array()
	out[Mesh.ARRAY_TEX_UV] = PackedVector2Array()
	out[Mesh.ARRAY_TEX_UV2] = PackedVector2Array()
	out[Mesh.ARRAY_INDEX] = PackedInt32Array()
	return out


## A surface with about that many triangles, put with the others.
## place: its quarter of the sheet; at: a point -> [where, its normal, its bone]
func _cut(mesh: Mesh, s: int, most: int, place: int, at: Callable, out: Array) -> void:
	var a := mesh.surface_get_arrays(s)
	var idx := Coarser.new(a).to(most)
	print(mesh.resource_name, " ", mesh.get_faces().size() / 3, " -> ", idx.size() / 3)
	var bones: PackedInt32Array = a[Mesh.ARRAY_BONES] if a[Mesh.ARRAY_BONES] != null else PackedInt32Array()
	var per := bones.size() / (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
	var quarter := Vector2(place % 2, place / 2) * 0.5
	var new_ := {}
	for i in idx:
		if not new_.has(i):
			var p: Array = at.call(i, a, per)
			new_[i] = out[Mesh.ARRAY_VERTEX].size()
			out[Mesh.ARRAY_VERTEX].append(p[0])
			out[Mesh.ARRAY_NORMAL].append(p[1])
			out[Mesh.ARRAY_TEX_UV].append(quarter + (a[Mesh.ARRAY_TEX_UV][i] as Vector2).clamp(Vector2.ONE * 0.004, Vector2.ONE * 0.996) * 0.5)
			out[Mesh.ARRAY_TEX_UV2].append(Vector2(p[2], 0))
		out[Mesh.ARRAY_INDEX].append(new_[i])


func _save(arrays: Array, called: String, about: Dictionary) -> void:
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	for k: String in about:
		out.set_meta(k, about[k])
	ResourceSaver.save(out, TO + called + ".res", ResourceSaver.FLAG_COMPRESS)
	print(called, " points ", arrays[Mesh.ARRAY_VERTEX].size(), " faces ", arrays[Mesh.ARRAY_INDEX].size() / 3)


## Up to four paints on one sheet.
func _sheet(paint: Array, called: String) -> void:
	var out := Image.create_empty(SHEET * 2, SHEET * 2, false, Image.FORMAT_RGB8)
	for i in paint.size():
		var img := (paint[i] as Texture2D).get_image()
		if img.is_compressed():
			img.decompress()
		img.convert(Image.FORMAT_RGB8)
		img.resize(SHEET, SHEET, Image.INTERPOLATE_LANCZOS)
		out.blit_rect(img, Rect2i(0, 0, SHEET, SHEET), Vector2i(i % 2, i / 2) * SHEET)
	out.save_jpg(TO + called + ".jpg", 0.9)
