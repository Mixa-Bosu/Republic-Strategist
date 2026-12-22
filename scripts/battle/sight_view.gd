class_name SightView
extends Node3D
## What a fight looks like when nobody sees everything (v0.97, FieldSight has
## the rules). Droids are only drawn while one of your men has them in sight;
## one that slips away leaves a red hologram where it was last seen; ground
## nobody can see lies in shade; and where something was heard moving, rings
## run over the ground.
## It goes by where everybody is drawn, not by where the rules have already put
## them: a droid shows as your man comes round the corner.

const SHADE_IN := 5.0          # how fast the shade follows (1 / seconds)
const HOLD := 0.22             # a droid has to be out of sight this long before it goes (seconds)
const GHOST_ROUNDS := 3
const FLASH := 0.7

const FOG := preload("res://scripts/battle/sight_fog.gdshader")
const GHOST := preload("res://scripts/battle/ghost.gdshader")
const RIPPLE := preload("res://scripts/battle/ripple.gdshader")

var view: BattleView
var sight: FieldSight
var ghosts := {}               # uid -> {"node", "cell", "round", "u"}
var _fog: MeshInstance3D
var _mat: ShaderMaterial
var _map: ImageTexture
var _want := PackedByteArray()
var _now := PackedFloat32Array()
var _bytes := PackedByteArray()
var _masks := {}               # [snap id, tile, reach] -> PackedByteArray, or null while it is worked out
var _eyes_key := 0
var _shown := {}               # uid -> true while it is drawn
var _gone := {}                # uid -> seconds it has been out of sight
var _noises: Array = []
var _strength := 0.0
var _lock := Mutex.new()
var _done: Array = []          # finished masks, from the worker
var _jobs: Array = []


func setup(of: BattleView, rules: FieldSight) -> void:
	view = of
	sight = rules
	name = "SightView"
	_fog = MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(2, 2)
	_fog.mesh = q
	_fog.extra_cull_margin = 16384.0
	_fog.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_mat = ShaderMaterial.new()
	_mat.shader = FOG
	_mat.render_priority = -100          # under the tiles, the smoke and the holograms
	_fog.material_override = _mat
	add_child(_fog)
	var n: int = view.cols * view.rows
	_want.resize(n)
	_now.resize(n)
	_bytes.resize(n)
	_map = ImageTexture.create_from_image(Image.create_from_data(view.cols, view.rows, false, Image.FORMAT_R8, _bytes))
	_mat.set_shader_parameter("seen", _map)
	_mat.set_shader_parameter("tiles", Vector2(view.cols, view.rows))
	_mat.set_shader_parameter("cell", BattleView.CELL)
	# From the first frame on only what the men at the landing can see.
	for u in view.rules.units:
		if u.side != Game.REPUBLIC:
			_draw_unit(u, sight.in_sight(u))


func _exit_tree() -> void:
	for id in _jobs:
		WorkerThreadPool.wait_for_task_completion(id)
	_jobs.clear()


# ================================================================ every frame

func _process(delta: float) -> void:
	if not view.visible or view.rules == null or view.rules.sight != sight:
		return
	var men := []
	for m in view.rules.units:
		if m.side == Game.REPUBLIC and m.hp > 0 and not m.get("thing", false):
			var c := drawn_cell(m)
			men.append([c, sight.reach_at(m, c)])
	_droids(men, delta)
	_shade(men, delta)
	_age()


## The tile he is drawn on: the one the rules have him on, unless he is still
## on his way there.
func drawn_cell(u: Dictionary) -> Vector2i:
	var v: Dictionary = view._units.get(u.t.uid, {})
	if v.is_empty() or view.landing():
		return u.cell
	var at: Vector3 = (v.node as Node3D).position
	var home := view.cell_pos(u.cell)
	if Vector2(at.x - home.x, at.z - home.z).length() < BattleView.CELL * 1.35:
		return u.cell
	return tile_at(at)


func tile_at(p: Vector3) -> Vector2i:
	return Vector2i(clampi(roundi(p.x / BattleView.CELL + (view.cols - 1) / 2.0), 0, view.cols - 1),
		clampi(roundi(p.z / BattleView.CELL + (view.rows - 1) / 2.0), 0, view.rows - 1))


func _droids(men: Array, delta: float) -> void:
	sight.snap()
	for u in view.rules.units:
		if u.side == Game.REPUBLIC or u.hp <= 0 or not view._units.has(u.t.uid):
			continue
		var id = u.t.uid
		var c := drawn_cell(u)
		var seen: bool = view.rules._ending or sight.gives_itself_away(u) or men.any(func(m): return Vector2(m[0]).distance_to(Vector2(c)) <= m[1] and sight.sees(m[0], c))
		if seen:
			_gone.erase(id)
			if not _shown.get(id, false):
				_draw_unit(u, true)
				_flash(u)
		elif _shown.get(id, false):
			_gone[id] = float(_gone.get(id, 0.0)) + delta
			if _gone[id] >= HOLD:
				_leave_ghost(u, tile_at((view._units[id].node as Node3D).position))
				_draw_unit(u, false)


func _draw_unit(u: Dictionary, on: bool) -> void:
	_shown[u.t.uid] = on
	view.set_seen(u, on)
	if on:
		_drop_ghost(u.t.uid)


## Somebody new on the field (it walked in from the edge).
func added(u: Dictionary) -> void:
	if u.side != Game.REPUBLIC:
		_draw_unit(u, sight.in_sight(u))


## Shot down, blown up, or the fight is over: it is there for all to see.
func reveal(u: Dictionary) -> void:
	if u.side != Game.REPUBLIC:
		_draw_unit(u, true)


# ================================================================ shade

func _shade(men: Array, delta: float) -> void:
	_lock.lock()
	for d in _done:
		_masks[d[0]] = d[1]
	_done.clear()
	_lock.unlock()
	_jobs = _jobs.filter(func(id):
		if WorkerThreadPool.is_task_completed(id):
			WorkerThreadPool.wait_for_task_completion(id)
			return false
		return true)
	var snap := sight.snap()
	var keys := []
	for m in men:
		keys.append([snap.get_instance_id(), m[0], m[1]])
	var ready := true
	for k in keys:
		if not _masks.has(k):
			_masks[k] = null
			_jobs.append(WorkerThreadPool.add_task(_work.bind(snap, k)))
		if _masks[k] == null:
			ready = false
	var key := hash(keys)
	if ready and key != _eyes_key:
		_eyes_key = key
		_want.fill(0)
		for k in keys:
			var mask: PackedByteArray = _masks[k]
			for i in mask.size():
				if mask[i] > 0:
					_want[i] = 255
		if _masks.size() > 160:
			_masks.clear()
	var goal := 0.0 if view.landing() or view.rules._ending else (0.45 if view.aim.active() else 1.0)
	_strength = move_toward(_strength, goal, delta * 1.6)
	_mat.set_shader_parameter("strength", _strength)
	_fog.visible = _strength > 0.01
	var k := 1.0 - exp(-SHADE_IN * delta)
	var moved := false
	for i in _now.size():
		var to := float(_want[i])
		if absf(_now[i] - to) > 0.6:
			_now[i] += (to - _now[i]) * k
			_bytes[i] = int(_now[i])
			moved = true
		elif _now[i] != to:
			_now[i] = to
			_bytes[i] = int(to)
			moved = true
	if moved:
		_map.update(Image.create_from_data(view.cols, view.rows, false, Image.FORMAT_R8, _flip()))


## The map is kept tile by tile down each column; the picture wants rows.
func _flip() -> PackedByteArray:
	var out := PackedByteArray()
	out.resize(_bytes.size())
	var r: int = view.rows
	var n: int = view.cols
	for x in n:
		for y in r:
			out[y * n + x] = _bytes[x * r + y]
	return out


func _work(snap: FieldSight.Snap, key: Array) -> void:
	var mask := snap.mask(key[1], key[2])
	_lock.lock()
	_done.append([key, mask])
	_lock.unlock()


# ================================================================ ghosts

## It was here a moment ago: what your men saw last stays, as a hologram.
func _leave_ghost(u: Dictionary, c: Vector2i) -> void:
	_drop_ghost(u.t.uid)
	var v: Dictionary = view._units[u.t.uid]
	var holder := Node3D.new()
	add_child(holder)
	var mat := _holo(0.0, 0.10)
	for mi in (v.rig as Node3D).find_children("*", "MeshInstance3D", true, false):
		if not (mi as MeshInstance3D).is_visible_in_tree() or mi.mesh == null:
			continue
		var skinned: bool = mi.skin != null and mi.get_node_or_null(mi.skeleton) is Skeleton3D
		if skinned and (mi.get_skin_reference() == null or DisplayServer.get_name() == "headless"):
			continue
		var copy := MeshInstance3D.new()
		copy.mesh = mi.bake_mesh_from_current_skeleton_pose() if skinned else mi.mesh
		copy.material_override = mat
		copy.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		holder.add_child(copy)
		copy.global_transform = mi.global_transform
	ghosts[u.t.uid] = {"node": holder, "at": (v.node as Node3D).position, "cell": c, "round": int(view.rules.round_no), "u": u, "mat": mat}
	create_tween().tween_method(func(p: float): mat.set_shader_parameter("power", p), 0.0, 1.0, 0.25)


func _holo(power: float, body: float) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = GHOST
	mat.set_shader_parameter("power", power)
	mat.set_shader_parameter("body", body)
	return mat


func _drop_ghost(id) -> void:
	if not ghosts.has(id):
		return
	var g: Dictionary = ghosts[id]
	ghosts.erase(id)
	var mat: ShaderMaterial = g.mat
	var tw := create_tween()
	tw.tween_method(func(p: float): mat.set_shader_parameter("power", p), 1.0, 0.0, 0.3)
	tw.tween_callback((g.node as Node3D).queue_free)


## A ghost goes when one of your men can see that nothing stands there any
## more, when it is too long ago, and when the droid is scrap.
func _age() -> void:
	for id in ghosts.keys():
		var g: Dictionary = ghosts[id]
		var old: bool = int(view.rules.round_no) - int(g.round) >= GHOST_ROUNDS
		if old or int(g.u.hp) <= 0 or view.rules._ending or (g.u.cell != g.cell and sight.tile_seen({}, g.cell)):
			_drop_ghost(id)


# ================================================================ spotted, heard

## It has just come into sight: a flash of red over it and a ring at its feet.
func _flash(u: Dictionary) -> void:
	if view.landing() or view.rules._ending:
		return
	var v: Dictionary = view._units[u.t.uid]
	var mat := _holo(1.6, 0.35)
	var list := (v.rig as Node3D).find_children("*", "MeshInstance3D", true, false)
	for mi in list:
		(mi as MeshInstance3D).material_overlay = mat
	var tw := create_tween()
	tw.tween_method(func(p: float): mat.set_shader_parameter("power", p), 1.6, 0.0, FLASH)
	tw.tween_callback(func():
		for mi in list:
			if is_instance_valid(mi) and mi.material_overlay == mat:
				mi.material_overlay = null)
	var ring := _ripple((v.node as Node3D).position, 3.0, 0.0)
	var rm: ShaderMaterial = ring.material_override
	var t2 := create_tween()
	t2.tween_method(func(p: float): rm.set_shader_parameter("once", p), 0.0, 1.0, 0.8)
	t2.tween_callback(ring.queue_free)


func _ripple(at: Vector3, wide: float, once: float) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var p := PlaneMesh.new()
	p.size = Vector2(wide, wide)
	mi.mesh = p
	var m := ShaderMaterial.new()
	m.shader = RIPPLE
	m.set_shader_parameter("once", once)
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	mi.position = at + Vector3(0, 0.12, 0)
	return mi


## The droids have moved: rings where your men heard something.
func hear() -> void:
	hush()
	for n in sight.noises:
		var ring := _ripple(view.cell_pos(n.cell), 4.2, -1.0)
		_noises.append(ring)
		if n.t.get("droid", false):
			# They talk among themselves out there.
			Voice.grunt(Voice.of(n.t), "chat", {"at": ring, "db": -7.0, "shift": Voice.offset(n.t)})


func hush() -> void:
	for n in _noises:
		if is_instance_valid(n):
			n.queue_free()
	_noises.clear()
