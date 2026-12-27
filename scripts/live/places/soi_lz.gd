extends SoiLand
## [place soi_lz]: where the gunship set your men down on Mygeeto, that same
## evening. Snow, crystals, one of the droids' tanks still smoking from the
## fight, and Jygat a long way off to the north, where the guns light up the
## clouds. South is where we look from (+z).
##
##   [do lands]         a second gunship comes in and sets down on the right
##                      (args: the trooper names she has aboard come out of
##                      [put soi aboard], see _lands). done("lands")
##   [do away one|two]  she lifts off and goes north
##   [do holo ID...]    the projector on the crate: those men; [do holo] = nobody
##   [do map WHAT]      the plan: all, city, army, array, guns, hub, off
##   [do case]          the case with the detonators is opened
##   [do take ID]       he takes his out of it (he has to stand at case_a or case_b)
##
## Words: two = the second gunship stands here already.

const ONE := Vector3(-8.6, 0.0, -2.6)          ## where the first gunship stands, and which way her nose is
const ONE_YAW := 197.0
const TWO := Vector3(9.0, 0.0, -2.2)
const TWO_YAW := 166.0
const CRATE := Vector3(0.0, 0.0, 0.2)
const CASE := Vector3(-3.5, 0.0, 2.5)

var one: SoiFlier
var two: SoiFlier
var holo: SoiHolo
var _clock := 0.0
var _far: Array = []              # flashes over the city: [mesh, light]
var _flash := 0.0
var _bang := 3.0
var _charges: Array = []          # in the case
var _lid: Node3D
var _given := {}                  # id -> [charge, seconds, rig]
var _open := -1.0


func build(args: Array) -> void:
	bright = 1.05
	flat = Vector2(20.0, 16.0)
	sky(WORLD, "dusk", {"sun": "ffb27a", "sun_e": 1.7, "pitch": -13.0, "yaw": 52.0, "ambient": 0.9, "fill": "9db4e8", "exposure": 1.0, "glow": 0.55}, 60.0)
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_EXPONENTIAL
	env.fog_density = 0.0035
	env.fog_light_color = Color("7d7f9e")
	env.fog_sky_affect = 0.0
	rim = 0.9
	rim_col = Color("ffc79a")
	sound = "wind_snow"
	sound_db = -11.0
	var r := RandomNumberGenerator.new()
	r.seed = 77
	snowfield(45.0, 1.0)
	country(r, Vector2(17, 13), func(p: Vector3, rr := 0.0) -> bool: return Vector2(p.x, p.z - 6.0).length() > 19.0 + rr and not (absf(p.x + 2.0) < 17.0 + rr and p.z < -10.0))
	_gap()
	_city(r)
	_things(r)
	one = SoiFlier.put(self, ONE, ONE_YAW)
	two = SoiFlier.put(self, TWO, TWO_YAW)
	two.ship.visible = "two" in args
	holo = SoiHolo.on(self, CRATE + Vector3(0, 0.72, 0))
	snowing("snow", 0.3)
	settled()
	one.solid()
	two.solid()
	solids.plan(boxes)
	_where()


func land(x: float, z: float) -> float:
	# (level where the gunships stand; it falls away to the north, so that the
	# city lies under the sky)
	return super(x, z) - 9.0 * smoothstep(20.0, 90.0, -z)


# ================================================================ where everybody is

func _where() -> void:
	start = "crate_n"
	mark("crate_n", on(-0.55, -1.35), 12.0)
	mark("crate_ne", on(0.65, -1.3), -18.0)
	mark("crate_w", on(-1.75, -0.35), 70.0)
	mark("crate_e", on(1.75, -0.25), -72.0)
	mark("crate_nw", on(-1.6, -1.55), 40.0)
	mark("crate_far", on(1.75, -1.65), -42.0)
	mark("crate_sw", on(-1.7, 1.0), 118.0)
	mark("crate_se", on(1.8, 1.05), -122.0)
	mark("holo", CRATE + Vector3(0, 1.45, 0))
	# What they were at before the call: on watch, sat on a crate, by the ship.
	mark("guard", on(-3.2, -5.6), 186.0)
	mark("guard2", on(5.0, -4.6), 150.0)
	mark("sit", on(3.35, 2.75), 205.0)
	mark("door1", on(-5.75, -1.9), 78.0)
	mark("drums", on(-2.7, 3.7), 150.0)
	mark("tank", on(3.4, -7.4), 200.0)
	mark("walk1", on(-4.4, 0.4), 60.0)
	mark("walk2", on(4.2, -0.6), -80.0)
	# The case, the doors, and in at them.
	mark("case_a", on(CASE.x + 0.1, CASE.z - 0.72), 0.0)
	mark("case_b", on(CASE.x + 0.95, CASE.z - 0.1), -80.0)
	mark("case_by", on(CASE.x - 0.95, CASE.z - 0.35), 62.0)
	one.marks("one", Vector3(0, 0, 1.5))
	two.marks("two", Vector3(0, 0, 1.5))
	camera("wide", Vector3(0.9, 2.85, 9.6), Vector3(-0.2, 1.25, -2.0), 52.0)
	camera("talk", Vector3(1.9, 1.95, 4.9), Vector3(-0.05, 1.32, -0.4), 47.0)
	camera("talk_w", Vector3(-2.9, 1.85, 4.3), Vector3(0.25, 1.3, -0.5), 47.0)
	camera("first", Vector3(-2.1, 1.62, 2.5), Vector3(-4.5, 1.12, 0.25), 44.0)
	camera("holo", Vector3(0.75, 1.62, 3.0), Vector3(0.0, 1.28, 0.1), 40.0)
	camera("plan", Vector3(-0.3, 2.3, 2.45), Vector3(0.05, 1.22, 0.1), 44.0)
	(cams.plan as Dictionary)["thing"] = true
	camera("lands", Vector3(-2.4, 1.35, 7.4), Vector3(7.4, 4.0, -4.0), 62.0)
	camera("door2", Vector3(2.6, 1.6, 3.6), Vector3(6.9, 1.35, -1.6), 44.0)
	camera("door1", Vector3(-2.4, 1.75, 3.9), Vector3(-6.4, 1.3, -1.8), 50.0)
	camera("case", Vector3(-2.35, 1.72, 4.75), Vector3(-3.38, 0.92, 2.0), 46.0)
	camera("north", Vector3(1.6, 1.9, 3.4), Vector3(-1.2, 2.4, -14.0), 50.0)


# ================================================================ what stands here

func _things(r: RandomNumberGenerator) -> void:
	var cold := Color("ccd4de")
	thing("half_supply_cases", CRATE.x, CRATE.z, 4.0, 0.78, 1.0, cold)
	thing("half_ammo_crates", 3.6, 2.9, -28.0, 0.8, 1.0, cold)
	thing("half_supply_cases", -2.3, 4.2, 40.0, 0.8, 1.0, cold)
	stand(EnvProps.named("field/floodlights.glb", "StandDouble"), -2.9, -2.6, 118.0, 1.0, 0.4)
	lamp_at(Vector3(-2.7, 2.1, -2.4), Color("ffd9ae"), 2.6, 8.0, 0.0)
	# The tank they stopped here, and what came with it.
	wreck_of(3.6, -11.0, 28.0)
	plume(Vector3(3.9, 1.6, -11.4), 13.0, 1.5, Color(0.10, 0.095, 0.10), 34, 0.7)
	fire(Vector3(4.3, 1.5, -10.7), 0.55, 6.0, 2.0)
	for e in [[-0.8, -8.6, 30.0], [1.2, -7.4, 200.0], [6.6, -8.2, 100.0], [-3.8, -10.2, 260.0]]:
		wreck(r.randi() % WRECKS.size(), e[0], e[1], e[2], "snow", true)
	# The case: painted metal with ribs, the charges in black foam. It opens away
	# from us.
	var y := land(CASE.x, CASE.z)
	var skin := worn(Color("59625c"), 0.5, 0.55, 0.45, 0.35, 0.0)
	var dark := Models.mat(Color("20242a"), 0.4, 0.6)
	var foam := Models.mat(Color("101215"), 0.0, 1.0)
	var at := CASE + Vector3(0, y, 0)
	for e in [[Vector3(0.70, 0.03, 0.44), Vector3(0, 0.015, 0), skin], [Vector3(0.70, 0.24, 0.025), Vector3(0, 0.12, 0.21), skin], [Vector3(0.70, 0.24, 0.025), Vector3(0, 0.12, -0.21), skin],
			[Vector3(0.025, 0.24, 0.40), Vector3(0.34, 0.12, 0), skin], [Vector3(0.025, 0.24, 0.40), Vector3(-0.34, 0.12, 0), skin], [Vector3(0.65, 0.15, 0.39), Vector3(0, 0.1, 0), foam],
			[Vector3(0.05, 0.25, 0.02), Vector3(-0.22, 0.125, 0.228), dark], [Vector3(0.05, 0.25, 0.02), Vector3(0.22, 0.125, 0.228), dark], [Vector3(0.12, 0.035, 0.03), Vector3(0, 0.15, 0.234), dark],
			[Vector3(0.10, 0.05, 0.004), Vector3(0.0, 0.07, 0.225), Models.mat(Color("d6a63a"), 0.1, 0.7)]]:
		box(e[0], at + (e[1] as Vector3), e[2])
	_lid = Node3D.new()
	_lid.position = at + Vector3(0, 0.245, -0.21)
	add_child(_lid)
	for e in [[Vector3(0.71, 0.03, 0.45), Vector3(0, 0.045, 0.215), skin], [Vector3(0.71, 0.05, 0.02), Vector3(0, 0.022, 0.43), skin], [Vector3(0.71, 0.05, 0.02), Vector3(0, 0.022, 0.0), skin],
			[Vector3(0.02, 0.05, 0.43), Vector3(0.345, 0.022, 0.215), skin], [Vector3(0.02, 0.05, 0.43), Vector3(-0.345, 0.022, 0.215), skin], [Vector3(0.66, 0.01, 0.40), Vector3(0, 0.026, 0.215), foam],
			[Vector3(0.05, 0.012, 0.45), Vector3(-0.22, 0.064, 0.215), dark], [Vector3(0.05, 0.012, 0.45), Vector3(0.22, 0.064, 0.215), dark]]:
		box(e[0], e[1], e[2], _lid)
	for i in 4:
		var c := SoiKit.charge(0.9)
		c.position = at + Vector3(-0.22 + 0.147 * i, 0.19, 0.0)
		c.rotation_degrees = Vector3(0, 90, 0)
		add_child(c)
		_charges.append(c)


func wreck_of(x: float, z: float, yaw: float) -> void:
	var n := EnvProps.named("field/wreck_aat.glb", "wreck_aat")
	if n != null:
		snowed(stand(n, x, z, yaw, 1.0, 1.0), 0.35)


## The mountains stand back to the north: that is where the city is.
func _gap() -> void:
	var m := get_node_or_null("Country") as MeshInstance3D
	if m == null:
		return
	var arr := (m.mesh as ArrayMesh).surface_get_arrays(0)
	var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	for i in vs.size():
		var v := vs[i]
		var far := smoothstep(44.0, 90.0, -v.z)
		if far <= 0.0:
			continue
		var off := absf(v.x + 12.0) - 0.36 * absf(v.z)
		var k := far * (1.0 - smoothstep(-22.0, 26.0, off + 9.0 * sin(v.z * 0.05)))
		vs[i].y = lerpf(v.y, minf(v.y, -13.0 + 0.06 * v.y), k)
	arr[Mesh.ARRAY_VERTEX] = vs
	var raw := ArrayMesh.new()
	raw.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var st := SurfaceTool.new()
	st.create_from(raw, 0)
	st.generate_normals()
	m.mesh = st.commit()


## Jygat, some kilometres off: towers in the haze with a few lights on, smoke,
## and the droids' guns flashing behind them.
func _city(r: RandomNumberGenerator) -> void:
	var up := Node3D.new()
	add_child(up)
	var dark := StandardMaterial3D.new()
	dark.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dark.albedo_color = Color("4a4a66")
	dark.disable_fog = true
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var lit := SurfaceTool.new()
	lit.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 46:
		var x := r.randfn(-14.0, 42.0)
		var z := -250.0 - r.randf() * 70.0
		var h := maxf(9.0, 58.0 * exp(-pow((x + 14.0) / 46.0, 2.0)) * r.randf_range(0.45, 1.0)) + r.randf() * 7.0
		var s := Vector3(r.randf_range(6.0, 13.0), h, r.randf_range(6.0, 12.0))
		var b := BoxMesh.new()
		b.size = s
		var at := Transform3D(Basis(Vector3.UP, r.randf_range(-0.2, 0.2)), Vector3(x, -20.0 + h * 0.5, z))
		st.append_from(b, 0, at)
		if r.randf() < 0.5:
			b = BoxMesh.new()
			b.size = Vector3(s.x * 0.55, h * 0.24, s.z * 0.55)
			st.append_from(b, 0, at * Transform3D(Basis.IDENTITY, Vector3(0, h * 0.6, 0)))
		for k in r.randi_range(1, 5):
			var q := BoxMesh.new()
			q.size = Vector3(r.randf_range(0.5, 1.7), 0.5, 0.2)
			lit.append_from(q, 0, at * Transform3D(Basis.IDENTITY, Vector3(r.randf_range(-0.4, 0.4) * s.x, r.randf_range(-0.1, 0.42) * h, s.z * 0.5 + 0.1)))
	for e in [[st, dark], [lit, Models.glow(Color("ffc27a"), 1.6)]]:
		var m := MeshInstance3D.new()
		m.mesh = (e[0] as SurfaceTool).commit()
		m.material_override = e[1]
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		up.add_child(m)
	for e in [[-34.0, -236.0, 80.0, 9.0], [6.0, -244.0, 100.0, 12.0], [36.0, -240.0, 62.0, 7.0]]:
		plume(Vector3(e[0], -14.0, e[1]), e[2], e[3], Color(0.12, 0.115, 0.13), 26, 0.55)
	# Flashes: soft discs behind the towers.
	var tex := GradientTexture2D.new()
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.set_color(1, Color(1, 1, 1, 0))
	g.add_point(0.35, Color(1, 1, 1, 0.35))
	tex.gradient = g
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	for i in 3:
		var m := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2.ONE * 84.0
		m.mesh = q
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.albedo_texture = tex
		mat.albedo_color = Color(1.0, 0.62, 0.4, 0.0)
		mat.disable_fog = true
		m.material_override = mat
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.position = Vector3([-46.0, -4.0, 34.0][i], 12.0, -345.0)
		up.add_child(m)
		_far.append([mat, 0.0])


# ================================================================ what the scene asks for

func cue(what: String, args := []) -> bool:
	match what:
		"lands":
			if two.ship.visible:
				done.emit.call_deferred("lands")
			else:
				two.ship.visible = true
				two.lands()
		"away":
			(two if "two" in args else one).away()
		"holo":
			holo.say(args)
		"map":
			holo.map(String(args[0]) if not args.is_empty() else "all")
		"case":
			_open = 0.0
			Sfx.play_at("charge_set", _lid, -9.0)
		"take":
			_take(String(args[0]))
		_:
			return false
	return true


## He goes down to the case, has one in his hand, and hangs it on his belt.
func _take(id: String) -> void:
	var rig := figure(id)
	if rig == null or stage == null:
		return
	stage.men[stage.key(id)].once("rescue/pick_up", 1.15)
	_given[id] = {"t": 0.0, "rig": rig, "it": null}


func _hand_over(dt: float) -> void:
	for id in _given.keys():
		var g: Dictionary = _given[id]
		var rig: TrooperRig = g.rig if is_instance_valid(g.rig) else null
		if rig == null:
			_given.erase(id)
			continue
		g.t += dt
		if g.it == null and g.t > 0.95:
			for i in range(_charges.size() - 1, -1, -1):
				if _charges[i].visible:
					_charges[i].visible = false
					break
			g.it = rig.hand_prop(SoiKit.charge(0.9), "l", 0.03)
			if g.it == null:
				_given.erase(id)
				continue
			LiveStage.show_up(g.it)
			Sfx.play_at("charge_set", rig, -12.0)
		if g.it == null or g.t < 1.75:
			continue
		# From his hand onto his belt, at the left hip (his rifle is in the other).
		var it: Node3D = g.it
		if not g.has("from"):
			g.from = it.global_transform.orthonormalized()
			it.reparent(rig)
		var own := rig.global_transform.orthonormalized()
		var belt := Transform3D(own.basis * Basis(Vector3.UP, 0.5 * PI), rig.bone_at("pelvis") + own.basis * Vector3(0.185, 0.02, 0.05))
		var k := smoothstep(1.75, 2.1, float(g.t))
		it.global_transform = Transform3D(Basis((g.from as Transform3D).basis.get_rotation_quaternion().slerp(belt.basis.get_rotation_quaternion(), k)), (g.from as Transform3D).origin.lerp(belt.origin, k))


func tick(dt: float) -> void:
	super(dt)
	_clock += dt
	for f: SoiFlier in [one, two]:
		var is_ := f.tick(dt)
		if is_ != "":
			done.emit(is_)
	if _open >= 0.0 and _open < 1.0:
		_open = minf(1.0, _open + dt / 0.6)
		_lid.rotation.x = deg_to_rad(-104.0) * TrooperRig.ease(_open, 0.0, 1.0)
	_hand_over(dt)
	# Their guns, far away.
	_bang -= dt
	if _bang <= 0.0:
		_bang = randf_range(1.2, 5.0)
		var f: Array = _far.pick_random()
		f[1] = randf_range(0.5, 1.0)
		if randf() < 0.5:
			var late := get_tree().create_timer(1.3) if is_inside_tree() else null
			if late != null:
				late.timeout.connect(func(): Sfx.play("boom_far_%d" % (1 + randi() % 2), -19.0))
	for f in _far:
		f[1] = maxf(0.0, float(f[1]) - dt * 2.2)
		(f[0] as StandardMaterial3D).albedo_color.a = float(f[1]) * (0.75 + 0.25 * sin(_clock * 47.0))
