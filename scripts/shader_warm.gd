class_name ShaderWarm
extends Node3D
## Shows the graphics card everything a part will draw, behind the black before
## it begins (v0.226). Casper: "Slows down during Soi's mission where I play as
## the clone, a lot of the third person stuff like the pilot mission too, it
## gets a bit stuttery".
##
## The engine builds a small program for every kind of material in every mix of
## lights, and it builds each one the first time something is drawn that way.
## The picture stands still until it's done. So the first muzzle flash on a
## wall, or the first time a searchlight and a shadow met on a man, was a stop
## of a tenth of a second, and there were dozens in every mission.
##
## Two things against that. A pair of lamps that give no light at all reaches
## everything (_steady), so whether a lamp is near no longer makes a mix of its
## own. And one small square of each kind of material goes through the mixes
## that are left, far off from the place and under lamps of its own. What is
## built once stays in the player's shader cache: the first time takes a few
## seconds (there's a word in the corner), after that hardly any.
## (Not quite everything: the engine takes the eight strongest lamps for a
## thing whether they're in the picture or not. A big piece of ground that
## eight lamps reach can have all eight behind you. Those go through the mixes
## without a lamp as well, see _crowded.)
##
##   var w := ShaderWarm.new()
##   part.add_child(w)               (it goes away with the part)
##   w.set_up(part)                  (before the place is drawn for the first time)
##   await w.run(part, part.cam)
##
## It has to stay for as long as the part does: the engine throws a program
## away with the last material that used it, and an effect's material comes and
## goes with every shot. One of each kind is held here.
##
## NEW EFFECTS: a material that is in the part's tree from the beginning is
## found by itself, hidden or not. One that is made in the middle of play goes
## into VetPart.later() (BattleFx.looks() is there already).

const FAR := Vector3(0.0, 3000.0, 6000.0)   ## where it's done: nothing of the place is lit or seen from there
const SLOW := 0.15                           ## a frame longer than this: fewer at a time
const QUICK := 0.06                          ## ... shorter: more
const WORD_AFTER := 0.7                      ## seconds of black before it says so
const LAMPS := 30                            ## the engine takes 32 lamps of a kind into a picture: a place with more gets no steady one
const CROWD := 7                             ## lamps on one thing (the engine takes 8)
const BIG := 3.0                             ## metres: smaller things have their lamps in the picture with them

var kinds := {}               ## key -> {m: Material, plain, many, shadow, omni8, spot8}
var words := {}               ## the same for what is written or hung in the air: key -> Label3D or Sprite3D
var sprays := {}              ## how particles move: key -> [its material, the key of what they look like]
var secs := 0.0               ## how long it took
var _view: Viewport
var _cam: Camera3D
var _quad: QuadMesh
var _many: MultiMesh
var _lamps := {}
var _steady_omni: OmniLight3D
var _steady_spot: SpotLight3D
var _omnis: Array[AABB] = []
var _spots: Array[AABB] = []
var _word: CanvasLayer
var _label: Label
static var _names: PackedStringArray = []
static var _spray_names: PackedStringArray = []


## Before anything of the place is drawn: the two lamps that give no light.
func set_up(in_there: Node) -> void:
	name = "ShaderWarm"
	process_mode = Node.PROCESS_MODE_ALWAYS
	_steady(in_there)


## Nothing in 3D is drawn while files are read (it's black anyway, and a place
## half lit would only build programs nobody needs). It ends with this, too,
## should the part be left meanwhile.
func blind(on: bool) -> void:
	if on:
		_view = get_viewport()
	if _view != null:
		_view.disable_3d = on
	if not on:
		_view = null


func _exit_tree() -> void:
	blind(false)


## All of it, then the camera goes back to where it was. in_there: the node to
## look through; eye: the camera it will be seen with (its sky and fog count).
func run(in_there: Node, eye: Camera3D, later := []) -> void:
	var t0 := Time.get_ticks_usec()
	look(in_there)
	_omnis.clear()              # (what comes later is nowhere yet)
	_spots.clear()
	for x in later:
		if x is Material:
			_take(x, false, false)
		elif x is Array:
			_take(x[0], x[1], x[2])
		elif x is Node:
			look(x)
			(x as Node).queue_free()
	if DisplayServer.get_name() == "headless":
		return
	var todo: Array = _squares()
	_cam = Camera3D.new()
	_cam.near = 0.05
	_cam.far = 60.0
	_cam.environment = eye.environment
	_cam.attributes = eye.attributes
	_cam.position = FAR
	add_child(_cam)
	_cam.make_current()
	# [mix, what goes through it]
	var rounds: Array = []
	var all := 0
	for mix: Array in _mixes(in_there):
		var them := todo.filter(func(e): return (mix[0] or not _steady_omni or e[1].get("omni8", false)) and (mix[1] or not _steady_spot or e[1].get("spot8", false)))
		if not them.is_empty():
			rounds.append([mix, them.map(func(e): return e[0])])
			all += them.size()
	var once := _once()
	var at_once := 4
	var done := 0
	for e in rounds:
		_light(e[0])
		var them: Array = e[1]
		var i := 0
		while i < them.size():
			var lot: Array = them.slice(i, i + at_once)
			for n in lot:
				n.show()
			var a := Time.get_ticks_usec()
			await get_tree().process_frame      # (drawn at the end of this one...)
			await get_tree().process_frame
			if not is_inside_tree():
				return
			var took := (Time.get_ticks_usec() - a) / 2e6
			for n in lot:
				n.hide()
			i += lot.size()
			done += lot.size()
			at_once = maxi(1, at_once >> 1) if took > SLOW else (mini(64, at_once * 2) if took < QUICK else at_once)
			_say((Time.get_ticks_usec() - t0) / 1e6, float(done) / all)
		for n in once:
			n.queue_free()
		once.clear()
	for e in todo:
		e[0].queue_free()
	for l in _lamps.values():
		l.queue_free()
	_lamps.clear()
	_cam.queue_free()
	if _word != null:
		_word.queue_free()
	for l in [_steady_omni, _steady_spot]:
		if l != null:
			l.show()
	if is_instance_valid(eye):
		eye.make_current()
	secs = (Time.get_ticks_usec() - t0) / 1e6


# ------------------------------------------------------- what there is to draw

## Every kind there is in `from`, itself included.
func look(from: Node) -> void:
	for n: GeometryInstance3D in ([from] if from is GeometryInstance3D else []) + from.find_children("*", "GeometryInstance3D", true, false):
		if n is Label3D or n is Sprite3D:
			_take_word(n)
			continue
		var shade := n.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var crowd := _crowded(n)
		var many := false
		var meshes: Array = []
		if n is MeshInstance3D:
			meshes = [(n as MeshInstance3D).mesh]
		elif n is MultiMeshInstance3D:
			many = true
			var mm := (n as MultiMeshInstance3D).multimesh
			meshes = [mm.mesh] if mm != null else []
		elif n is CPUParticles3D:
			many = true
			meshes = [(n as CPUParticles3D).mesh]
		elif n is GPUParticles3D:
			many = true
			for i in (n as GPUParticles3D).draw_passes:
				meshes.append((n as GPUParticles3D).get_draw_pass_mesh(i))
		if n is GPUParticles3D:
			_take_spray(n)
		if n.material_override != null:
			_take(n.material_override, many, shade, crowd)
		if n.material_overlay != null:
			_take(n.material_overlay, many, false, crowd)
		if n.material_override != null:
			continue
		for m: Mesh in meshes:
			if m == null:
				continue
			for i in m.get_surface_count():
				var mat: Material = m.surface_get_material(i)
				if n is MeshInstance3D and (n as MeshInstance3D).get_surface_override_material_count() > i and (n as MeshInstance3D).get_surface_override_material(i) != null:
					mat = (n as MeshInstance3D).get_surface_override_material(i)
				if mat != null:
					_take(mat, many, shade, crowd)


func _take(m: Material, many: bool, shade: bool, crowd := 0) -> void:
	if m == null:
		return
	var key := _key(m)
	if key == "":
		return
	if not kinds.has(key):
		var one := m
		if m is BaseMaterial3D:
			# (its switches alone: its pictures don't count, and would only stay in
			# memory. duplicate() is no use for it, it leaves emission_enabled out.)
			one = ORMMaterial3D.new() if m is ORMMaterial3D else StandardMaterial3D.new()
			for p in _names:
				one.set(p, m.get(p))
		kinds[key] = {"m": one, "plain": false, "many": false, "shadow": false, "omni8": false, "spot8": false}
	var k: Dictionary = kinds[key]
	k["many" if many else "plain"] = true
	k.shadow = k.shadow or shade
	k.omni8 = k.omni8 or crowd & 1
	k.spot8 = k.spot8 or crowd & 2
	if m.next_pass != null:
		_take(m.next_pass, many, shade, crowd)


## 1: so many lamps reach it that the steady one may not be among its eight.
## 2: the same with spots. 3: both.
func _crowded(n: GeometryInstance3D) -> int:
	if _omnis.size() < CROWD and _spots.size() < CROWD or not n.is_inside_tree():
		return 0
	var box := n.global_transform * (n.custom_aabb if n.custom_aabb != AABB() else n.get_aabb())
	if box.get_longest_axis_size() < BIG:
		return 0
	box = box.grow(n.extra_cull_margin)
	var out := 0
	for e in [[_omnis, 1], [_spots, 2]]:
		var on := 0
		for b: AABB in e[0]:
			if b.intersects(box):
				on += 1
		if on >= CROWD:
			out |= e[1]
	return out


func _take_word(n: GeometryInstance3D) -> void:
	var key := str([n.get_class(), n.shaded, n.double_sided, n.no_depth_test, n.fixed_size, n.alpha_cut, n.billboard, n.texture_filter, n.alpha_antialiasing_mode])
	if words.has(key):
		return
	var one: GeometryInstance3D = n.duplicate(0)
	if one is Label3D:
		one.text = "A"
	one.pixel_size = 0.001
	one.transform = Transform3D.IDENTITY
	words[key] = one
	one.visible = false
	add_child(one)


func _take_spray(n: GPUParticles3D) -> void:
	var m := n.process_material
	if m == null:
		return
	var key := ""
	if m is ShaderMaterial:
		key = _key(m)
	else:
		if _spray_names.is_empty():
			for p in ParticleProcessMaterial.new().get_property_list():
				if p.usage & PROPERTY_USAGE_STORAGE and p.type in [TYPE_BOOL, TYPE_INT, TYPE_OBJECT] and not p.name in ["render_priority", "resource_local_to_scene", "script", "next_pass"]:
					_spray_names.append(p.name)
		var v := []
		for p in _spray_names:
			var x: Variant = m.get(p)
			v.append(x != null if x == null or x is Object else x)
		key = str(v)
	if not sprays.has(key):
		var looks: Material = n.material_override
		if looks == null and n.draw_pass_1 != null and n.draw_pass_1.get_surface_count() > 0:
			looks = n.draw_pass_1.surface_get_material(0)
		sprays[key] = [m, _key(looks) if looks != null else ""]


## What decides which program it needs: its switches, not its colours.
static func _key(m: Material) -> String:
	if m is ShaderMaterial:
		var s := (m as ShaderMaterial).shader
		return "s%d" % s.get_rid().get_id() if s != null else ""
	if not m is BaseMaterial3D:
		return ""
	if _names.is_empty():
		for p in StandardMaterial3D.new().get_property_list():
			if p.type in [TYPE_BOOL, TYPE_INT] and p.usage & PROPERTY_USAGE_STORAGE and not p.name in ["render_priority", "resource_local_to_scene"]:
				_names.append(p.name)
		_names.append("alpha_antialiasing_mode")
	var v := [m is ORMMaterial3D]
	for p in _names:
		v.append(m.get(p))
	return str(v)


## [the square, its kind]
func _squares() -> Array:
	_quad = QuadMesh.new()
	_quad.size = Vector2.ONE * 0.1
	_many = MultiMesh.new()
	_many.transform_format = MultiMesh.TRANSFORM_3D
	_many.use_colors = true
	_many.use_custom_data = true
	_many.mesh = _quad
	_many.instance_count = 1
	_many.set_instance_transform(0, Transform3D.IDENTITY)
	var out: Array = []
	for k in kinds.values():
		for many in [false, true]:
			if not k["many" if many else "plain"]:
				continue
			var g: GeometryInstance3D
			if many:
				g = MultiMeshInstance3D.new()
				(g as MultiMeshInstance3D).multimesh = _many
			else:
				g = MeshInstance3D.new()
				(g as MeshInstance3D).mesh = _quad
			g.material_override = k.m
			g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if k.shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			g.custom_aabb = AABB(Vector3.ONE * -0.3, Vector3.ONE * 0.6)
			g.visible = false
			add_child(g)
			g.position = _spot(out.size())
			out.append([g, k])
	for g: GeometryInstance3D in words.values():
		g.position = _spot(out.size())
		out.append([g, {}])
	return out


func _spot(i: int) -> Vector3:
	return FAR + Vector3((i % 16 - 7.5) * 0.12, (i / 16 % 10 - 4.5) * 0.12, -4.0)


## Particles have to fly for a moment, in one light only.
func _once() -> Array:
	var out: Array = []
	for e in sprays.values():
		if not kinds.has(e[1]):
			continue
		var g := GPUParticles3D.new()
		g.amount = 2
		g.process_material = e[0]
		g.draw_pass_1 = _quad
		g.material_override = kinds[e[1]].m
		g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(g)
		g.position = _spot(out.size())
		out.append(g)
	return out


# ------------------------------------------------------------------ the lights

## A lamp and a spot that shine on everything with no light in them. The engine
## keeps the eight strongest lamps for a thing, so where there are more than
## that, these are the first to go and nothing gets darker.
func _steady(in_there: Node) -> void:
	for l: Light3D in in_there.find_children("*", "Light3D", true, false):
		if not l is OmniLight3D and not l is SpotLight3D:
			continue
		var r: float = l.omni_range if l is OmniLight3D else l.spot_range
		var w := r if l is OmniLight3D else r * tan(deg_to_rad(minf(l.spot_angle, 89.0)))
		var box := l.global_transform * (AABB(Vector3.ONE * -r, Vector3.ONE * r * 2.0) if l is OmniLight3D else AABB(Vector3(-w, -w, -r), Vector3(w * 2.0, w * 2.0, r)))
		(_omnis if l is OmniLight3D else _spots).append(box)
	if _omnis.size() <= LAMPS:
		_steady_omni = OmniLight3D.new()
		_steady_omni.omni_range = 8000.0
		_steady_omni.light_energy = 0.0
		add_child(_steady_omni)
	if _spots.size() <= LAMPS:
		_steady_spot = SpotLight3D.new()
		_steady_spot.spot_range = 8000.0
		_steady_spot.spot_angle = 80.0
		_steady_spot.light_energy = 0.0
		add_child(_steady_spot)
		_steady_spot.transform = Transform3D(Basis(Vector3.RIGHT, -PI / 2), Vector3(0, 4000, 0))


## The mixes this place can have: [lamps without a shadow, spots without one,
## what throws the first shadow: "" (or the moon), "omni", "spot"].
func _mixes(in_there: Node) -> Array:
	var omni := false
	var spot := false
	var first := [""]
	for l: Light3D in in_there.find_children("*", "Light3D", true, false):
		if l is DirectionalLight3D:
			continue
		var throws := LampShadows.throws(l)
		var bare := not throws or l.is_in_group(LampShadows.GROUP)      # (that one is switched off from far away)
		var what := "omni" if l is OmniLight3D else "spot"
		if bare and what == "omni":
			omni = true
		elif bare:
			spot = true
		if throws and not what in first:
			first.append(what)
	first.sort()
	var out: Array = []
	for f in first:
		for s in ([true, false] if _steady_spot or spot else [false]):
			for o in ([true, false] if _steady_omni or omni else [false]):
				out.append([o, s, f, first.has("spot")])
	return out


func _lamp(called: String, kind: String, shadow: bool) -> Light3D:
	if _lamps.has(called):
		return _lamps[called]
	var l: Light3D
	if kind == "omni":
		l = OmniLight3D.new()
		(l as OmniLight3D).omni_range = 7.0
	else:
		l = SpotLight3D.new()
		(l as SpotLight3D).spot_range = 9.0
		(l as SpotLight3D).spot_angle = 50.0
	l.shadow_enabled = shadow
	l.light_energy = 0.4
	add_child(l)
	l.position = FAR + Vector3(0.0, 0.0, -1.5)
	_lamps[called] = l
	return l


func _light(mix: Array) -> void:
	var on := {"o": mix[0], "s": mix[1], "so": mix[2] == "omni", "so2": mix[2] == "omni",
		"ss": mix[2] == "spot" or (mix[2] == "omni" and mix[3]), "ss2": mix[2] == "spot" or (mix[2] == "omni" and mix[3])}
	for k in on:
		if on[k] or _lamps.has(k):
			_lamp(k, "omni" if k in ["o", "so", "so2"] else "spot", k.length() > 1).visible = on[k]
	if _steady_omni != null:
		_steady_omni.visible = mix[0]
	if _steady_spot != null:
		_steady_spot.visible = mix[1]


# -------------------------------------------------------------------- the word

func _say(after: float, k: float) -> void:
	if after < WORD_AFTER:
		return
	if _word == null:
		_word = CanvasLayer.new()
		_word.layer = 45               # (over the black, the part's own as well: VetPart.hud)
		add_child(_word)
		_label = UITheme.label("", 17, UITheme.MUTED)
		_label.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
		_label.grow_horizontal = Control.GROW_DIRECTION_BEGIN
		_label.grow_vertical = Control.GROW_DIRECTION_BEGIN
		_label.offset_right = -36
		_label.offset_bottom = -28
		_word.add_child(_label)
	_label.text = "Loading: %d%%" % int(k * 100.0)
