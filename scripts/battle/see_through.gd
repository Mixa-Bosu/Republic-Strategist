class_name SeeThrough
extends Node
## What would be in the way of the view over a man's shoulder (AimCam): his
## squadmates who stand nearer to the lens than he does fade out (and those beside
## him of whom only a rifle would be in the picture), and a droid with next to
## nothing of it to see gets its outline drawn over what hides it.

const OUTLINE := preload("res://scripts/battle/outline.gdshader")
const FADES := 0.22            # seconds
const NEARER := 0.2            # metres nearer to the lens than he is
const BESIDE := 2.4            # metres further off than he is: nobody who is out of the picture himself
const CLOSE := 9.0             # metres from the lens to him: further off it is still on its way

var aim: AimCam
var _away := {}                # uid -> {"rig", "k": how much of him is there, "parts"}
var _soft := {}                # uid -> {his material: its copy that can be seen through}
var _line := ShaderMaterial.new()
var _lined: Node3D             # the droid with an outline
var _lit: Array = []           # ... and its meshes
var _on := 0.0


func _init(of: AimCam) -> void:
	aim = of
	process_priority = 21      # (after the camera)
	_line.shader = OUTLINE
	_line.set_shader_parameter("tint", UITheme.GOLD)


func _process(delta: float) -> void:
	var real := delta / maxf(Engine.time_scale, 0.01)
	_men(real)
	_droid(real)


## Everybody there again, at once (a new field, a cut to somewhere else).
func clear() -> void:
	for uid in _away.keys():
		_back(uid)
	_unline()


func forget() -> void:
	clear()
	_soft.clear()


# ================================================================ squadmates

func _men(real: float) -> void:
	var view := aim.view
	var far := -1.0
	var him: Dictionary = view._units.get(aim.who(), {}) if aim.shoulder() else {}
	var lens := view.camera.global_position
	if not him.is_empty() and is_instance_valid(him.node):
		far = lens.distance_to((him.node as Node3D).global_position + Vector3.UP)
		if far > CLOSE:
			far = -1.0
	elif aim.by_the_droid() and not _away.is_empty():
		clear()
		return
	if far < 0.0 and _away.is_empty():
		return
	var took := false
	for uid in view._units if far > 0.0 else {}:
		var v: Dictionary = view._units[uid]
		if took or _away.has(uid) or uid == aim.who() or not is_instance_valid(v.rig) or not v.rig is TrooperRig or v.get("fallen", false) or not (v.node as Node3D).visible:
			continue
		if _in_the_way((v.node as Node3D).global_position + Vector3.UP, lens, far - NEARER):
			_away[uid] = {"rig": v.rig, "k": 1.0, "parts": _parts(uid, v.rig)}
			took = true        # (one a frame: the copies take a moment)
	for uid in _away.keys():
		var a: Dictionary = _away[uid]
		if not is_instance_valid(a.rig):
			_away.erase(uid)
			continue
		var stays: bool = far > 0.0 and uid != aim.who() and _in_the_way((a.rig as Node3D).global_position + Vector3.UP, lens, far, 40.0)
		a.k = move_toward(float(a.k), 0.0 if stays else 1.0, real / FADES)
		if a.k >= 1.0:
			_back(uid)
		else:
			_paint(a)


## at: his belt. far: how far off somebody has to be to stay. edge: so many
## canvas units inside the picture still count as out of it.
func _in_the_way(at: Vector3, lens: Vector3, far: float, edge := 0.0) -> bool:
	var d := lens.distance_to(at)
	if d < far or d > far + BESIDE:
		return d < far
	var cam := aim.view.camera
	var wide := cam.get_viewport().get_visible_rect().size.x
	if cam.is_position_behind(at):
		return true
	var x := cam.unproject_position(at + Vector3(0, 0.3, 0)).x
	return x < edge or x > wide - edge


## [[mesh, its layers, its shadow, [[surface or -1, what it wore there, the copy, its alpha]], can all of it fade]].
func _parts(uid, rig: Node3D) -> Array:
	var out := []
	for m: MeshInstance3D in rig.find_children("*", "MeshInstance3D", true, false):
		if m.mesh == null:
			continue
		var wears := []
		var all := true
		for i: int in [-1] if m.material_override != null else range(m.mesh.get_surface_count()):
			var own := m.material_override if i < 0 else m.get_surface_override_material(i)
			var copy := _copy(uid, m.material_override if i < 0 else m.get_active_material(i))
			if copy == null:
				all = false
			else:
				wears.append([i, own, copy, copy.albedo_color.a])
		out.append([m, m.layers, m.cast_shadow, wears, all])
	return out


## That material as one that can be seen through, or null (a shader of its own).
func _copy(uid, of: Material) -> BaseMaterial3D:
	if not of is BaseMaterial3D:
		return null
	var his: Dictionary = _soft.get_or_add(uid, {})
	if not his.has(of):
		var c := of.duplicate() as BaseMaterial3D
		if c.transparency != BaseMaterial3D.TRANSPARENCY_ALPHA:
			c.albedo_color.a = 1.0
		c.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		c.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_ALWAYS      # (or his far side shows through him)
		his[of] = c
	var copy: BaseMaterial3D = his[of]
	copy.albedo_color.a = (of as BaseMaterial3D).albedo_color.a if (of as BaseMaterial3D).transparency == BaseMaterial3D.TRANSPARENCY_ALPHA else 1.0
	return copy


func _paint(a: Dictionary) -> void:
	var k: float = a.k
	for p: Array in a.parts:
		var m: MeshInstance3D = p[0]
		if not is_instance_valid(m):
			continue
		m.layers = p[1] if k > (0.0 if p[4] else 0.5) else 0
		m.cast_shadow = p[2] if k > 0.5 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for w: Array in p[3]:
			(w[2] as BaseMaterial3D).albedo_color.a = float(w[3]) * k
			_wear(m, w[0], w[2])
	_mud(a.rig, k)


func _back(uid) -> void:
	var a: Dictionary = _away[uid]
	_away.erase(uid)
	if not is_instance_valid(a.rig):
		return
	for p: Array in a.parts:
		var m: MeshInstance3D = p[0]
		if not is_instance_valid(m):
			continue
		m.layers = p[1]
		m.cast_shadow = p[2]
		for w: Array in p[3]:
			if (m.material_override if w[0] < 0 else m.get_surface_override_material(w[0])) == w[2]:
				_wear(m, w[0], w[1])
	_mud(a.rig, 1.0)


func _wear(m: MeshInstance3D, i: int, what: Material) -> void:
	if i < 0:
		m.material_override = what
	elif i < m.get_surface_override_material_count():
		m.set_surface_override_material(i, what)


## The mud on him is a coat of its own (TrooperMud).
func _mud(rig: Node3D, k: float) -> void:
	if not rig.has_meta("mud"):
		return
	for m in rig.get_meta("mud_on", []):
		if is_instance_valid(m):
			m.set_instance_shader_parameter("mud", (rig.get_meta("mud") as Vector4) * k)


## One of each of the paints they will need, to be drawn once out of sight (UnitRing.warm).
func paints() -> Array:
	var out: Array = [_line]
	var seen := {}
	if DisplayServer.get_name() == "headless":
		return out
	for uid in aim.view._units:
		var rig: Node3D = aim.view._units[uid].rig
		if not rig is TrooperRig:
			continue
		for m: MeshInstance3D in rig.find_children("*", "MeshInstance3D", true, false):
			for i in m.mesh.get_surface_count() if m.mesh != null else 0:
				var of := m.get_active_material(i)
				if of != null and not seen.has(of):
					seen[of] = true
					var c := _copy(uid, of)
					if c != null:
						out.append(c)
	return out


# ================================================================ the droid

func _droid(real: float) -> void:
	var want := aim.hidden_one()
	if want == null and _lined == null:
		return
	if want != _lined or not is_instance_valid(_lined):
		_on = move_toward(_on, 0.0, real / 0.12)
		if _on > 0.0 and is_instance_valid(_lined):
			_line.set_shader_parameter("shown", _on)
			return
		_unline()
		_lined = want
		for m: MeshInstance3D in want.find_children("*", "MeshInstance3D", true, false) if want != null else []:
			var own := m.get_active_material(0) as BaseMaterial3D if m.mesh != null and m.mesh.get_surface_count() > 0 else null
			if own != null and own.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED and m.material_overlay == null:
				m.material_overlay = _line
				_lit.append(m)
	_on = move_toward(_on, 1.0, real / FADES)
	_line.set_shader_parameter("shown", _on)


func _unline() -> void:
	for m in _lit:
		if is_instance_valid(m) and m.material_overlay == _line:
			m.material_overlay = null
	_lit.clear()
	_lined = null
	_on = 0.0
