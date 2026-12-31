class_name PonchoCloth
extends Node
## The 83rd's poncho: real cloth over his armour, with his backpack on top of it.
##
## It is one sheet with a hole for his neck, longer behind than in front. The
## sheet is simulated on a net of knots, closer together at the backpack's
## straps. They have weight, keep their distance from each other, stay outside
## his body, his arms, his legs and his pack, and catch the wind he makes by
## moving. The knots are handed to the graphics card in a small picture (`net`),
## and poncho.gdshader lays the fine sheet through them.
##
## Under the pack and its straps the cloth can't move: there the fine sheet lies
## as it was draped on him once, thread by thread, with the straps pulled tight
## (the creases at the straps are in the mesh, see "yoke" in the shader), and it
## turns with the pack. Its edges run smoothly over into the moving part.
##
## The front hangs between his arms, so his hands and his rifle are always
## outside it. It all happens in the rig's own space, after all of the rig's
## skeleton modifiers (see KamaCloth), so he can be carried, turned or put
## somewhere else without the cloth flying off.
##
## The mesh (poncho_sheet.res, tools/bake_poncho.gd) brings its net along as
## meta "net": cols, rows, x and y of every knot on the flat sheet, where each
## lies on a man of 1.8 m as draped, and which of them are held there. Without
## the backpack it is another one (poncho_sheet_bare.res), held at his neck
## alone.
##
## TrooperRig puts it on every rig with "poncho" in its look (`dress`). The
## scarf round his neck is a piece like any other (Bodygroups.ADD_ONS): when
## that shows, so does the sheet.

const VB := "ValveBiped.Bip01_"
const WEIGHT := 0.75             ## kilos a square metre: heavy cloth
const AIR := 0.6                 ## half of the weight of a cubic metre of air
const DRAG := 0.985              ## of its speed it keeps, a sixtieth of a second
const THICK := 0.7               ## how much a knot goes along with its neighbours, a sixtieth of a second (stops it from shivering)
const FASTEST := 1.3             ## metres a second, on him: heavy cloth doesn't get thrown about
const LIES := 0.2                ## of its speed a knot keeps that lies against him
const NARROWER := 0.2            ## the front below his arms, so that it needn't bunch up between them
const FLOOR := 0.02
const SETTLES := 90              ## steps it has had before anyone sees it
const SETTLES_ON := 30           ## the same for the next man, who starts from how the last one's hung
const STILL := 3.0               ## it goes on moving this long after he stopped
const JUMPS := 0.5               ## metres a limb moves in a frame at the most
const BONES := ["Pelvis", "Spine1", "Spine2", "Spine4", "L_UpperArm", "R_UpperArm", "L_Forearm", "R_Forearm", "L_Hand", "R_Hand",
	"L_Finger2", "R_Finger2", "L_Thigh", "R_Thigh", "L_Calf", "R_Calf", "L_Foot", "R_Foot"]

## Boxes with round edges: bone, middle and half size on a man of 1.8 m as he
## stands, how round. "pack" = as his backpack moves.
const BOXES := [
	["Spine4", Vector3(-0.003, 1.340, 0.055), Vector3(0.175, 0.115, 0.152), 0.085],
	["Spine1", Vector3(-0.003, 1.130, 0.0925), Vector3(0.150, 0.130, 0.1325), 0.085],
	["Pelvis", Vector3(-0.003, 0.940, 0.085), Vector3(0.165, 0.110, 0.118), 0.090],
	["pack", Vector3(-0.003, 1.266, -0.186), Vector3(0.136, 0.208, 0.110), 0.030],
]
## The same for a man whose own clothes stand out further than armour does, by
## the poncho he wears (Bodygroups "cloth"): the General's padded jacket and
## his belt buckle.
const HIS_BOXES := {"general": [
	["Spine4", Vector3(-0.003, 1.340, 0.055), Vector3(0.175, 0.115, 0.152), 0.085],
	["Spine1", Vector3(-0.003, 1.115, 0.098), Vector3(0.150, 0.165, 0.138), 0.085],
	["Pelvis", Vector3(-0.003, 0.905, 0.097), Vector3(0.165, 0.150, 0.130), 0.090],
	["pack", Vector3(-0.003, 1.266, -0.186), Vector3(0.136, 0.208, 0.110), 0.030],
]}
## Whose poncho is worn soft: beside his shoulders it folds down over his arms,
## where a stiff one stands off them.
const WORN := ["general"]
const SIDES := 0.40              ## (from here outwards on the flat sheet)

## His limbs as rods that get thinner: from, to, how thick at either end (his
## armour measured on a man of 1.8 m).
const RODS := [
	["L_UpperArm", "L_Forearm", 0.112, 0.066], ["L_Forearm", "L_Hand", 0.066, 0.044], ["L_Hand", "L_Finger2", 0.050, 0.056],
	["R_UpperArm", "R_Forearm", 0.112, 0.066], ["R_Forearm", "R_Hand", 0.066, 0.044], ["R_Hand", "R_Finger2", 0.050, 0.056],
	["L_Thigh", "L_Calf", 0.110, 0.112], ["L_Calf", "L_Foot", 0.108, 0.066],
	["R_Thigh", "R_Calf", 0.110, 0.112], ["R_Calf", "R_Foot", 0.108, 0.066],
]
const BACK := Vector3(-0.003, 1.378, -0.001)   ## his Spine4 and Pelvis as he stands, on the trooper it was all measured on
const HIPS := Vector3(-0.003, 0.911, 0.090)
const ARMS := 6                  ## (the first six are his arms)
const OFF := 0.012               ## the net stays this far off them

static var _paints := {}         ## the cloth's materials, with and without the backpack, and whose it is
static var _hung := {}           ## how it hung on the last man it was put on ([mesh, boxes, worn] -> knots), to start the next from

var wind := Vector3.ZERO         ## in the world, metres a second; gusts come by themselves (set_wind)
var seat: Array[AABB] = []       ## what he sits on, in the rig's own space: his cloth lies on it, or hangs down beside it
static var _clock := 0.0
static var _clocked := -1

var _rig: Node3D
var _scarf: MeshInstance3D
var _pack: MeshInstance3D                 # his backpack, on top of it
var _packed := false                      # he has it on right now
var _sk: Skeleton3D
var _mi: MeshInstance3D
var _mat: ShaderMaterial
var _k := 1.0
var _boxes: Array = BOXES                 # his body (BOXES, or his own of HIS_BOXES)
var _worn := false                        # soft from long wear: its sides fall over his arms (WORN)
var _hangs := []                          # whose cloth hangs like his (_hung)
var _bone := {}
var _inv := {}
var _cols := 0
var _rows := 0
var _n := 0
var _p := PackedVector3Array()
var _v := PackedVector3Array()           # metres a second
var _was := PackedVector3Array()
var _lies := PackedVector3Array()        # each knot as draped, in his pack's space
var _held := PackedInt32Array()          # knots that are held
var _is_held := PackedByteArray()
var _ca := PackedInt32Array()            # ties: from, to, how long, how stiff, whose turn it is to give way
var _cb := PackedInt32Array()
var _cl := PackedFloat32Array()
var _cs := PackedFloat32Array()
var _ga := PackedFloat32Array()
var _soft_from := 0                      # from here on only a tie against folding
var _x := PackedFloat32Array()           # each knot on the flat sheet
var _y := PackedFloat32Array()
var _far := PackedFloat32Array()         # how far from the held ones it can get
var _far_of := PackedInt32Array()
var _may := PackedInt32Array()           # what it can ever touch: a bit for each rod, his shoulder, each box
var _pair_i := PackedInt32Array()        # what is close to what right now: knot, thing
var _pair_j := PackedInt32Array()
var _looked := 0
var _over := PackedFloat32Array()        # which side of his arm it belongs on: over it (cos), inside it (sin)
var _within := PackedFloat32Array()
var _near := PackedByteArray()
var _image: Image
var _tex: ImageTexture
var _data := PackedFloat32Array()
var _bytes := PackedByteArray()
var _pack_was := Transform3D.IDENTITY
var _along := PackedFloat32Array()
var _pack_now := Transform3D.IDENTITY    # how his pack has moved from where it is on him as he stands
var _box_in: Array[Transform3D] = []     # his body in this frame
var _box_out: Array[Transform3D] = []
var _box_half := PackedVector3Array()
var _box_round := PackedFloat32Array()
var _rod_a := PackedVector3Array()
var _rod_ab := PackedVector3Array()
var _rod_wide := PackedFloat32Array()    # two each
var _rod_top := PackedVector3Array()     # over an arm; before a leg
var _rod_in := PackedVector3Array()      # inside an arm; behind a leg
var _from: Array[Transform3D] = []       # his boxes and his pack in the frame before, and now
var _to: Array[Transform3D] = []
var _ends_from := PackedVector3Array()   # both ends of every rod, the same
var _ends_to := PackedVector3Array()
var _ahead := Vector3.BACK
var _grav := Vector3.ZERO
var _air := Vector3.ZERO
var bells := PackedVector4Array()         ## his shoulder plates now: middle, how round
var rods := PackedVector4Array()          ## his limbs now: two each, an end and how thick
var _fresh := true
var _settles := 0
var _start := PackedVector3Array()        # how it lies on a man of 1.8 m before that, in his pack's space
var _owed := 0.0
var _stepped := -1
var _turn := -1                           # the frame in which it last had its turn
var _early := -1                          # ... and in which his bones moved before that
var _still := 0.0
var _task := -1
var _new := false
var _ease_by := 0                         # 0 close by, 1 further off, 2 far away or out of sight
var _dt := 0.0
var _spun := Basis.IDENTITY
var _last: Transform3D
var _speed := Vector3.ZERO
var _t := 0.0
var spent := 0.0                          ## microseconds of work in the last frame (for the tests)


static func dress(rig: TrooperRig) -> void:
	if not rig.outfit.contains("poncho=1"):
		return
	var scarf := rig.find_children("poncho_scarf*", "MeshInstance3D", true, false)
	if scarf.is_empty():
		return
	var packs := rig.find_children("radio_pack*", "MeshInstance3D", true, false)
	var mi := MeshInstance3D.new()
	mi.name = "poncho"
	mi.mesh = load("res://assets/models/poncho_sheet%s.res" % ("_bare" if packs.is_empty() else ""))
	var whose := String(Bodygroups.decode(rig.outfit).cloth)
	mi.material_override = paint(not packs.is_empty(), true, whose).duplicate()
	rig.add_child(mi)
	var c := PonchoCloth.new()
	c.name = "PonchoCloth"
	c._scarf = scarf[0]
	c._pack = null if packs.is_empty() else packs[0]
	c._boxes = HIS_BOXES.get(whose, BOXES)
	c._worn = whose in WORN
	if c.wear(rig, rig.skeleton(), mi):
		rig.add_child(c)
	else:
		mi.free()
		c.free()


## Its material: of the sheet (`hangs`), or of the scarf. `whose`: "" the
## regiment's, or a man's own ("moth": torn, patched, with a knitted scarf).
static func paint(packed: bool, hangs: bool, whose := "") -> ShaderMaterial:
	var key := [packed, hangs, whose]
	if not _paints.has(key):
		var m := ShaderMaterial.new()
		var his := "" if whose == "" else "_" + whose
		m.shader = load("res://scripts/battle/poncho.gdshader")
		m.set_shader_parameter("paint", load("res://assets/models/poncho%s%s.png" % [his, "" if packed else "_bare"]))
		m.set_shader_parameter("bumps", load("res://assets/models/poncho%s_n.png" % his))
		m.set_shader_parameter("weave", load("res://assets/models/poncho_weave.png"))
		m.set_shader_parameter("hangs", hangs)
		m.set_shader_parameter("lining", hangs)
		if not hangs:
			m.set_shader_parameter("metres", Vector2(1.16, 0.705))
		_paints[key] = m
	return _paints[key]


func wear(rig: Node3D, sk: Skeleton3D, mi: MeshInstance3D) -> bool:
	if mi.mesh == null or not mi.mesh.has_meta("net"):
		return false
	_rig = rig
	_sk = sk
	_mi = mi
	_mat = mi.material_override
	_hangs = [mi.mesh, _boxes, _worn]
	# (Men are sized with their helmet on: under a low one the same height is a
	# bigger man, up to 3%. So his size comes from his bones.)
	var to_rig := _rig.global_transform.affine_inverse() * _sk.global_transform
	for nm in BONES:
		_bone[nm] = _sk.find_bone(VB + nm)
		if _bone[nm] == -1:
			return false
	var back := (to_rig * _sk.get_bone_global_rest(_bone.Spine4)).origin
	var hips := (to_rig * _sk.get_bone_global_rest(_bone.Pelvis)).origin
	_k = back.distance_to(hips) / BACK.distance_to(HIPS)
	var stands := Transform3D(Basis.IDENTITY, BACK * _k - back) * to_rig
	for nm in BONES:
		_inv[nm] = (stands * _sk.get_bone_global_rest(_bone[nm])).affine_inverse()
	for b: Array in _boxes:
		_box_in.append(Transform3D())
		_box_out.append(Transform3D())
		_box_half.append(((b[2] as Vector3) - Vector3.ONE * float(b[3])) * _k)
		_box_round.append((float(b[3]) + OFF) * _k)
	_from.resize(_boxes.size())
	_to.resize(_boxes.size())
	var m := RODS.size()
	_ends_to.resize(m * 2)
	_rod_a.resize(m)
	_rod_ab.resize(m)
	_rod_top.resize(m)
	_rod_in.resize(m)
	rods.resize(m * 2)
	for r: Array in RODS:
		_rod_wide.append((float(r[2]) + OFF) * _k)
		_rod_wide.append((float(r[3]) + OFF) * _k)
	_weave(mi.mesh.get_meta("net"))
	_image = Image.create_empty(_cols + 2, _rows + 2, false, Image.FORMAT_RGBAF)
	_tex = ImageTexture.create_from_image(_image)
	_data.resize((_cols + 2) * (_rows + 2) * 4)
	_mat.set_shader_parameter("net", _tex)
	_mi.custom_aabb = AABB(Vector3(-1.6, -0.3, -1.6), Vector3(3.2, 2.6, 3.2))
	_t = randf() * 100.0
	_last = _rig.global_transform
	_sk.skeleton_updated.connect(_hang)
	RenderingServer.frame_pre_draw.connect(_show)
	return true


# --- The sheet ---------------------------------------------------------------

func _weave(net: Dictionary) -> void:
	_cols = net.cols
	_rows = net.rows
	_n = _cols * _rows
	_p.resize(_n)
	_v.resize(_n)
	_was.resize(_n)
	_lies.resize(_n)
	_x.resize(_n)
	_y.resize(_n)
	_is_held.resize(_n)
	_near.resize(_n)
	_far.resize(_n)
	_far_of.resize(_n)
	_may.resize(_n)
	_over.resize(_n)
	_within.resize(_n)
	for i in _n:
		_x[i] = net.x[i] * _k * (1.0 - NARROWER * smoothstep(-0.12, -0.40, net.y[i]))
		_y[i] = net.y[i] * _k
		_lies[i] = net.lies[i] * _k
		_may[i] = _touches(net.x[i], net.y[i])
		var y: float = net.y[i]
		# Over his arm near the line of his shoulders, inside it further down
		# the front, outside it further down his back.
		var phi := clampf(-y / 0.26, -1.0, 1.0) * 1.35
		_over[i] = cos(phi)
		_within[i] = sin(phi)
	_held = net.held
	for i in _held:
		_is_held[i] = 1
	var middle := 0                       # (the row over his shoulders)
	for r in _rows:
		if absf(_y[r * _cols]) < absf(_y[middle * _cols]):
			middle = r
	# Ties to the neighbours, across the squares, and over one knot (against folding).
	var tie := func(a: int, b: int, s: float) -> void:
		if _is_held[a] == 1 and _is_held[b] == 1:
			return
		_ca.append(a)
		_cb.append(b)
		_cl.append(Vector2(_x[a] - _x[b], _y[a] - _y[b]).length())
		_cs.append(s)
		_ga.append(0.0 if _is_held[a] == 1 else (1.0 if _is_held[b] == 1 else 0.5))
	var order := range(_rows)             # (from the neck outwards, so that a pull runs all the way down)
	order.sort_custom(func(a: int, b: int) -> bool: return absi(a - middle) < absi(b - middle))
	for row: int in order:
		for c in _cols:
			var i := row * _cols + c
			if c < _cols - 1:
				tie.call(i, i + 1, 1.0)
			if row < _rows - 1:
				tie.call(i, i + _cols, 1.0)
	_soft_from = _ca.size()
	for r in _rows:
		for c in _cols:
			var i := r * _cols + c
			var soft := _worn and maxf(absf(net.x[i]), absf(net.x[mini(i + 1, _n - 1)])) > SIDES
			if c < _cols - 1 and r < _rows - 1:
				tie.call(i, i + _cols + 1, 0.05 if soft else 0.30)
				tie.call(i + 1, i + _cols, 0.05 if soft else 0.30)
			if c < _cols - 2 and not (_worn and (c < 2 or c > _cols - 5)):
				tie.call(i, i + 2, -0.12)      # (below nought: only when it's folded shorter than that)
			if r < _rows - 2 and not soft:
				tie.call(i, i + _cols * 2, -0.12)
	for i in _n:
		var best := INF
		for h in _held:
			var d := Vector2(_x[i] - _x[h], _y[i] - _y[h]).length()
			if d < best:
				best = d
				_far_of[i] = h
		_far[i] = best * 1.03
		_along.append(lerpf(0.85, 0.3, clampf(best / _k / 0.7, 0.0, 1.0)))


## What a knot can touch, by where it is on the flat sheet (its far corner
## never gets to his other shoulder).
const BELL := 10
const FIRST_BOX := 11

func _touches(x: float, y: float) -> int:
	var ax := absf(x)
	var may := 1 << FIRST_BOX | 1 << (FIRST_BOX + 1) | 1 << (FIRST_BOX + 2)
	if y > -0.05 and ax < 0.45:
		may |= 1 << (FIRST_BOX + 3)
	if ax < 0.40 and absf(y) < 0.36:
		may |= 1 << BELL
	var side := 0 if x > 0.0 else 3
	if y > -0.86 and y < 0.80:
		if ax > 0.12:
			may |= (1 if absf(y) < 0.62 else 0) << side | 1 << (side + 1) | 1 << (side + 2)
		if y < -0.20 and ax < 0.40:      # (down the front both his hands get at it)
			may |= 1 << 1 | 1 << 2 | 1 << 4 | 1 << 5
	if absf(y) > 0.40:
		if x > -0.30:
			may |= 1 << 6 | 1 << 7
		if x < 0.30:
			may |= 1 << 8 | 1 << 9
	return may


# --- Wearing it --------------------------------------------------------------

## His pose for this frame is done: let the cloth follow it. The work itself is
## done beside the game, on whatever processor core is free, and picked up just
## before the frame is drawn: a whole squad of them costs hardly more than one.
func _hang() -> void:
	if _scarf != null:
		_mi.visible = _scarf.visible
		_mi.layers = _scarf.layers
		_packed = _pack != null and _pack.visible
	if not is_inside_tree() or not _mi.is_visible_in_tree():
		_done()
		_fresh = true
		return
	var frame := Engine.get_process_frames()
	if frame == _stepped:
		return
	# (A clip that a click begins is on his bones at once, before anybody has had
	# his turn in this frame: his own pose is still to come, and that one counts.)
	var last := _early
	_early = -1 if _turn == frame else frame
	if _early == frame and last != frame - 1 and not _fresh:
		return
	_follow()


func _follow() -> void:
	_stepped = Engine.get_process_frames()
	_done()
	_still = 0.0
	_look()
	_go()


## His pose stands still (nobody moves his bones any more): the cloth hangs out.
func _process(delta: float) -> void:
	_turn = Engine.get_process_frames()
	if _early != -1 and _early < _turn:       # (nothing came after it: then that was his pose)
		_early = -1
		if _mi.is_visible_in_tree():
			_follow()
		return
	if _fresh or _still > STILL or Engine.get_process_frames() - _stepped < 2 or not _mi.is_visible_in_tree():
		return
	_still += delta
	_done()
	_go()


func _go() -> void:
	_dt = minf(get_process_delta_time(), 0.1)
	var now := _rig.global_transform
	if _dt > 0.0:
		var v := (now.origin - _last.origin) / _dt
		if v.length() > 9.0:
			v = Vector3.ZERO                # (put somewhere else, or aboard something that flies)
		_speed = _speed.lerp(v, 1.0 - exp(-_dt * 12.0))
	var turn := now.basis.orthonormalized().inverse()
	_spun = turn * _last.basis.orthonormalized()
	_last = now
	for j in _ends_from.size():                # (another pose from one frame to the next: laid on again)
		_fresh = _fresh or _ends_to[j].distance_to(_ends_from[j]) > JUMPS * _k
	if _fresh:
		_settles = SETTLES_ON if _hung.has(_hangs) else SETTLES
		_start = _hung[_hangs].duplicate() if _hung.has(_hangs) else (_mi.mesh.get_meta("net").lies as PackedVector3Array).duplicate()
	_t += _dt
	_grav = turn * Vector3.DOWN * 9.8
	_air = turn * (_blows(now.origin) - _speed)
	# Far away, or behind you: fewer and rougher steps.
	_ease_by = 0
	var cam := get_viewport().get_camera_3d()
	if cam != null:
		var far := cam.global_position.distance_to(now.origin) * tan(deg_to_rad(cam.fov * 0.5)) * 2.0
		var mid := now * Vector3(0.0, _k, 0.0)      # (half of him in the picture's edge is still in it)
		mid = mid.move_toward(cam.global_position - cam.global_basis.z * cam.global_position.distance_to(mid), 0.9 * _k)
		_ease_by = 2 if far > 42.0 or (far > 4.0 and not cam.is_position_in_frustum(mid)) else (1 if far > 15.0 else 0)
	_task = WorkerThreadPool.add_task(_work, true, "poncho")


## The wind on him right now. Gusts and lulls come over the ground with the wind,
## so men who stand apart get them one after another; and round every man it
## swirls in its own way, at his own time (`_t` starts anywhere).
func _blows(at: Vector3) -> Vector3:
	var hard := wind.length()
	if hard < 0.05:
		return Vector3.ZERO
	if Engine.get_process_frames() != _clocked:
		_clocked = Engine.get_process_frames()
		_clock += _dt
	var dir := wind / hard
	var aside := Vector3(dir.z, 0.0, -dir.x)
	var g := _clock - (at.dot(dir) + at.dot(aside) * 0.35) / maxf(hard * 0.6, 0.8)
	var gust := 0.5 + 0.5 * sin(g * 0.83 + 1.9 * sin(g * 0.31))
	gust = 0.45 + 0.75 * gust * gust + 0.12 * sin(g * 2.9 + 1.3 * sin(g * 1.1))
	var own := 0.16 * sin(_t * 3.7 + 1.6 * sin(_t * 0.9)) + 0.11 * sin(_t * 6.1 + 2.1 * sin(_t * 1.3))
	var veer := 0.30 * sin(_t * 0.67) + 0.22 * sin(_t * 1.9 + 1.2 * sin(_t * 0.5))
	return (dir * cos(veer) + aside * sin(veer) + Vector3.UP * (0.10 + 0.22 * own)) * hard * maxf(gust + own, 0.1)


## The air round everybody (a man who's further off gets his gust later). About
## 1.5 stirs the edges, 3 lifts them, 5 throws the cloth about.
static func set_wind(under: Node, blows: Vector3) -> void:
	for c in under.find_children("PonchoCloth", "PonchoCloth", true, false):
		(c as PonchoCloth).wind = blows


## Beside the game: nothing in here may ask the scene for anything.
func _work() -> void:
	var t0 := Time.get_ticks_usec()
	if _fresh:
		_fresh = false
		_remember()
		_body(1.0)
		_lay()
		for i in _settles:
			_step(1.0 / 60.0, 0.90, 3)
		if _settles == SETTLES:             # (the next man's hangs the same way to begin with)
			var home := _pack_now.affine_inverse()
			for i in _n:
				_start[i] = home * _p[i] / _k
		_owed = randf() / 33.0              # (so that a whole squad's don't all fall in one frame)
	else:
		if _spun.get_euler().length() < 1.0:       # he turns, the cloth comes round after him
			for i in _n:
				_p[i] = _p[i].lerp(_spun * _p[i], 0.55)
				_v[i] = _spun * _v[i]
		_owed = minf(_owed + _dt, 0.1)
		if _owed > [1.0 / 90.0, 1.0 / 33.0, 1.0 / 16.0][_ease_by]:
			# (small steps when he moves fast, so that no leg gets past the cloth.
			# Not so for his arms: those would sweep it along with them)
			var far := 0.0
			for j in _ends_to.size():
				far = maxf(far, _ends_to[j].distance_squared_to(_ends_from[j]) * (1.0 if j < ARMS * 2 else 2.8))
			var n := clampi(maxi(ceili(_owed * 45.0), ceili(sqrt(far) / (0.050 * _k))), 1, [6, 2, 1][_ease_by])
			for i in n:
				_body(float(i + 1) / n)
				_step(_owed / n, DRAG, 3 if n == 1 and _ease_by == 0 else 2)
			_owed = 0.0
			_remember()
		else:
			_body(1.0)
	_lay_out()
	spent = float(Time.get_ticks_usec() - t0)


## The frame is about to be drawn: the cloth as it is now.
func _show() -> void:
	_done()
	if not _new:
		return
	_new = false
	_image.set_data(_cols + 2, _rows + 2, false, Image.FORMAT_RGBAF, _bytes)
	_tex.update(_image)
	_mat.set_shader_parameter("bells", bells)
	_mat.set_shader_parameter("rods", rods)
	_mat.set_shader_parameter("rod_top", _rod_top)
	_mat.set_shader_parameter("rod_in", _rod_in)
	_mat.set_shader_parameter("yoke", _pack_now.scaled_local(Vector3.ONE * _k))


## Waits for the work on it.
func _done() -> void:
	if _task != -1:
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1
		_new = true
		if _settles == SETTLES and not _hung.has(_hangs):
			_hung[_hangs] = _start


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		_done()


## First laid on: the way it was draped.
func _lay() -> void:
	_pack_was = _pack_now
	for i in _n:
		var p := _pack_now * (_start[i] * _k)
		p.y = maxf(p.y, FLOOR * _k)
		_p[i] = p
		_was[i] = p
		_v[i] = Vector3.ZERO


## Where he is in this frame.
func _look() -> void:
	var to_rig := _rig.global_transform.affine_inverse() * _sk.global_transform
	var at := {}
	for nm in _bone:
		at[nm] = to_rig * _sk.get_bone_global_pose(_bone[nm])
	# His pack hangs half on his chest, half on the bone under it.
	var pack := ((at.Spine2 as Transform3D) * (_inv.Spine2 as Transform3D)).interpolate_with((at.Spine4 as Transform3D) * (_inv.Spine4 as Transform3D), 0.5)
	for j in _boxes.size():
		var b: String = _boxes[j][0]
		_to[j] = pack if b == "pack" else (at[b] as Transform3D) * (_inv[b] as Transform3D)
	for j in RODS.size():
		_ends_to[j * 2] = at[RODS[j][0]].origin
		_ends_to[j * 2 + 1] = at[RODS[j][1]].origin


func _remember() -> void:
	for j in _to.size():
		_from[j] = _to[j]
	_ends_from = _ends_to.duplicate()


## What the cloth lies on, boxes and rods, that far between the last frame and this one.
func _body(on: float) -> void:
	for j in _boxes.size():
		var turn := _to[j] if on >= 1.0 else _from[j].interpolate_with(_to[j], on)
		if j == 3:
			_pack_now = turn
		elif j == 2:
			_ahead = turn.basis.z.normalized()
		_box_out[j] = turn * Transform3D(Basis.IDENTITY, (_boxes[j][1] as Vector3) * _k)
		_box_in[j] = _box_out[j].affine_inverse()
	for j in RODS.size():
		var a := _ends_from[j * 2].lerp(_ends_to[j * 2], on)
		var b := _ends_from[j * 2 + 1].lerp(_ends_to[j * 2 + 1], on)
		var along := (b - a).normalized()
		_rod_a[j] = a
		_rod_ab[j] = b - a
		rods[j * 2] = Vector4(a.x, a.y, a.z, float(RODS[j][2]) * _k)
		rods[j * 2 + 1] = Vector4(b.x, b.y, b.z, float(RODS[j][3]) * _k)
		if j < ARMS:
			var out := 1.0 if j < 3 else -1.0
			var top := Vector3(out * 0.8, 0.6, 0.0)
			top = (top - along * top.dot(along)).normalized()
			_rod_top[j] = top
			_rod_in[j] = along.cross(top) * out
		else:                                    # (out of a leg that is raised: up, off it)
			var fore := _ahead + Vector3.UP * 0.5
			var aft := -_ahead + Vector3.UP * 0.5
			_rod_top[j] = (fore - along * fore.dot(along)).normalized()
			_rod_in[j] = (aft - along * aft.dot(along)).normalized()
	bells.clear()
	for j in [0, 3]:
		bells.append(Vector4(_rod_a[j].x, _rod_a[j].y, _rod_a[j].z, 0.118 * _k))


func _step(dt: float, keep60: float, rounds: int) -> void:
	# What he does with his trunk takes the cloth along, most of it near his neck.
	var moved := _pack_now * _pack_was.affine_inverse()
	_pack_was = _pack_now
	var hub := _box_out[0].origin
	var lift := moved * hub - hub          # (and all of it when he gets up or down fast)
	var fast := smoothstep(1.0 * _k, 2.2 * _k, lift.length() / dt) * 0.8
	for i in _n:
		var p := _p[i].lerp(moved * _p[i], _along[i])
		_p[i] = p + lift * (fast * (1.0 - _along[i]))
	var keep := pow(keep60, dt * 60.0)
	var thick := 1.0 - pow(1.0 - THICK, dt * 60.0)
	var push := AIR / WEIGHT * dt
	var fall := _grav * dt
	# Its own weight, its own speed (a little of its neighbours'), and the air on it.
	for r in _rows:
		var up := _cols if r < _rows - 1 else 0
		var dn := _cols if r > 0 else 0
		for c in _cols:
			var i := r * _cols + c
			var now := _p[i]
			_was[i] = now
			if _is_held[i] == 1:
				continue
			var rt := i + (1 if c < _cols - 1 else 0)
			var lt := i - (1 if c > 0 else 0)
			var v := _v[i]
			v = (v + ((_v[rt] + _v[lt] + _v[i + up] + _v[i - dn]) * 0.25 - v) * thick) * keep + fall
			var n := (_p[rt] - _was[lt]).cross(_p[i + up] - _was[i - dn])
			var l := n.length()
			if l > 0.000001:
				n /= l
				var h := (_air - v).dot(n)
				v += n * clampf(h * absf(h) * push, -0.5 * absf(h), 0.5 * absf(h))
			_near[i] = 0
			_p[i] = now + v * dt
	for i in _held:
		_p[i] = _pack_now * _lies[i]
	if _looked <= 0:
		_find_near()
		_looked = 2
	_looked -= 1
	for go in rounds:
		_tie(0, _soft_from)
		if go == 0:
			_tie(_soft_from, _ca.size())
		# Never further from his neck than the cloth is long.
		for i in (_n if go == rounds - 1 else 0):
			if _is_held[i] == 1:
				continue
			var from := _p[_far_of[i]]
			var d := _p[i] - from
			var l := d.length()
			if l > _far[i]:
				_p[i] = from + d * (_far[i] / l)
		if go > 0 or rounds < 3:
			_keep_off()
	var per := 1.0 / dt
	for i in _n:
		var v := (_p[i] - _was[i]) * per
		if _near[i] == 2:                 # what it lies against holds it
			v *= LIES
		var l := v.length()
		if l > FASTEST * _k:
			v *= FASTEST * _k / l
		_v[i] = v


func _tie(from: int, to: int) -> void:
	for t in range(from, to):
		var a := _ca[t]
		var b := _cb[t]
		var d := _p[b] - _p[a]
		var l := d.length()
		var s := _cs[t]
		var off := l - _cl[t]
		if s < 0.0:
			off = l - _cl[t] * 0.86
			if off > 0.0:
				continue
			s = -s
		if l < 0.00001:
			continue
		d *= off / l * s
		var g := _ga[t]
		_p[a] += d * g
		_p[b] -= d * (1.0 - g)


## Which knots are close to what, for this step and the next.
func _find_near() -> void:
	var more := 0.075 * _k
	_pair_i.clear()
	_pair_j.clear()
	for i in _n:
		if _is_held[i] == 1:
			continue
		var p := _p[i]
		var may := _may[i]
		for j in FIRST_BOX + (4 if _packed else 3):
			if may & (1 << j) == 0:
				continue
			if j < BELL:
				var ab := _rod_ab[j]
				var o := p - _rod_a[j]
				o -= ab * clampf(o.dot(ab) / ab.length_squared(), 0.0, 1.0)
				var wide := maxf(_rod_wide[j * 2], _rod_wide[j * 2 + 1]) + more
				if j < ARMS:
					wide *= 1.0 + 0.9 * float(j % 3 != 2)       # (also those that are past it, on the wrong side)
				if o.length_squared() > wide * wide:
					continue
			elif j > BELL:
				var q := _box_in[j - FIRST_BOX] * p
				var half := _box_half[j - FIRST_BOX]
				var wide := _box_round[j - FIRST_BOX] + more
				if (q - q.clamp(-half, half)).length_squared() > wide * wide:
					continue
			_pair_i.append(i)
			_pair_j.append(j)


## Out of his body, his arms and his legs, and off the floor.
func _keep_off() -> void:
	var bell := 0.125 * _k
	var give := 0.03 * _k
	for n in _pair_i.size():
		var i := _pair_i[n]
		var j := _pair_j[n]
		var p := _p[i]
		if j < BELL:
			var ab := _rod_ab[j]
			var o := p - _rod_a[j]
			var t := clampf(o.dot(ab) / ab.length_squared(), 0.0, 1.0)
			o -= ab * t
			if j < ARMS:
				var wide := lerpf(_rod_wide[j * 2], _rod_wide[j * 2 + 1], minf(t * 1.6, 1.0) if j % 3 == 0 else t)
				var l := o.length_squared()
				if l < wide * wide:
					p += _way_out(o, (_rod_top[j] * _over[i] + _rod_in[j] * _within[i]) * wide, wide, give)
				elif l < wide * wide * 9.0:           # (past it, on the wrong side: back)
					var home := _rod_top[j] * _over[i] + _rod_in[j] * _within[i]
					var high := o.dot(home)
					if high >= 0.0:
						continue
					var beside := (o - home * high).length_squared() / (wide * wide)
					if beside >= 1.0:
						continue
					_p[i] = p + home * (give * 0.6 * (1.0 - beside) * minf(-high / wide, 1.0))
					continue
				else:
					continue
			else:                                # his legs: the front stays ahead of them, the back behind
				var wide := lerpf(_rod_wide[j * 2], _rod_wide[j * 2 + 1], t)
				if o.length_squared() >= wide * wide:
					continue
				p += _way_out(o, (_rod_top[j] if _y[i] < 0.0 else _rod_in[j]) * wide, wide, give * 0.6)
		elif j == BELL:                          # the bell on his shoulder, whichever way his arm goes
			var o := p - _rod_a[0 if _x[i] > 0.0 else 3]
			var l := o.length_squared()
			if l >= bell * bell or l < 0.0001:
				continue
			p += o * (bell / sqrt(l) - 1.0)
		else:                                    # his chest, belly and hips, and his pack
			var b := j - FIRST_BOX
			var q := _box_in[b] * p
			var half := _box_half[b]
			var round := _box_round[b]
			var o := q.clamp(-half, half)
			var d := q - o
			var l := d.length_squared()
			if l >= round * round:
				continue
			if l > 0.0000001:
				q = o + d * (round / sqrt(l))
			elif b == 3:                         # (right inside his pack: out sideways, or from under it)
				if absf(_x[i]) > 0.17 * _k:
					q.x = signf(_x[i]) * (half.x + round)
				else:
					q.z = half.z + round
			else:                               # (right inside: out by the side it belongs to)
				q.z = (half.z + round) if _y[i] < 0.0 else -(half.z + round)
			p = _box_out[b] * q
		_near[i] = 2
		_p[i] = p
	var ground := FLOOR * _k
	for i in _n:
		if _p[i].y < ground:
			_p[i].y = ground
			_near[i] = 2
	for b in seat:
		for i in _n:
			if _is_held[i] == 0 and b.has_point(_p[i]):
				_p[i] = _off_seat(b, _p[i])
				_near[i] = 2


## Out of a seat the nearest way, but rather up or to the front than aside, and
## never out behind it or under it.
static func _off_seat(b: AABB, p: Vector3) -> Vector3:
	var up := b.end.y - p.y
	var front := b.end.z - p.z
	var aside := minf(p.x - b.position.x, b.end.x - p.x)
	if aside < 0.4 * minf(up, front):
		p.x = b.position.x if p.x < b.get_center().x else b.end.x
	elif up < front:
		p.y = b.end.y
	else:
		p.z = b.end.z
	return p


## Out of a rod: straight out when it's only just in it, and the deeper it is
## the more towards the side it belongs on (`home`, as long as the rod is wide).
func _way_out(o: Vector3, home: Vector3, wide: float, give: float) -> Vector3:
	var way := o + home
	var l := way.length()
	way = way / l if l > 0.0001 else home / wide
	var high := o.dot(way)
	var need := sqrt(maxf(high * high - o.length_squared() + wide * wide, 0.0)) - high
	return way * minf(need, give)


# --- Onto the graphics card --------------------------------------------------

## Its knots as a picture.
func _lay_out() -> void:
	var w := _cols + 2
	var more := _owed                      # (between two steps: on the way it was going)
	for r in _rows:
		for c in _cols:
			var i := r * _cols + c
			var p := _p[i]
			# The sheet runs near its knots, not through them: aim a little past.
			var bend := Vector3.ZERO
			if c > 0 and c < _cols - 1:
				bend += _p[i - 1] + _p[i + 1] - p * 2.0
			if r > 0 and r < _rows - 1:
				bend += _p[i - _cols] + _p[i + _cols] - p * 2.0
			p += _v[i] * more - bend / 6.0
			var j := ((r + 1) * w + c + 1) * 4
			_data[j] = p.x
			_data[j + 1] = p.y
			_data[j + 2] = p.z
	# A rim of knots outside it, straight on.
	for r in range(1, _rows + 1):
		_rim((r * w) * 4, (r * w + 1) * 4, (r * w + 2) * 4)
		_rim((r * w + w - 1) * 4, (r * w + w - 2) * 4, (r * w + w - 3) * 4)
	for c in w:
		_rim(c * 4, (w + c) * 4, (w * 2 + c) * 4)
		_rim(((_rows + 1) * w + c) * 4, (_rows * w + c) * 4, ((_rows - 1) * w + c) * 4)
	_bytes = _data.to_byte_array()


func _rim(to: int, a: int, b: int) -> void:
	for k in 3:
		_data[to + k] = _data[a + k] * 2.0 - _data[b + k]


## The knots as they lie, for the renderer.
func knots() -> PackedFloat32Array:
	return _data
