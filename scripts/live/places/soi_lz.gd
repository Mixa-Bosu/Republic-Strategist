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
##   [do pack A B]      those two walk to the case with the detonators: the one
##                      with the pack (Soi.packed) turns his back, the other
##                      puts them into it (PackUp). done("packing") when he
##                      starts, done("packed") when the lid is shut
##   [do key X]         he has the droids' shutdown key in his fist (SoiHandOver);
##   [do key X shows]   he lays it on his palm, done("shown"); [do key X gives Y]:
##                      Y takes it, done("given"); [do key X belt]: Y hangs it on
##                      his belt, done("hung")
##
## Words: two = the second gunship stands here already, and the case is open.

const ONE := Vector3(-8.6, 0.0, -2.6)          ## where the first gunship stands, and which way her nose is
const ONE_YAW := 197.0
const TWO := Vector3(9.0, 0.0, -2.2)
const TWO_YAW := 166.0
const CRATE := Vector3(0.0, 0.0, 0.2)
const CASE := Vector3(-3.92, 0.0, 2.56)        ## the detonators: a case on a crate, its long side to who takes them out
const CASE_YAW := -90.0
const CRATE_H := 0.68
const GIVES := Vector3(-3.95, 0.0, 2.03)       ## who takes them out, and the way he faces
const GIVES_YAW := 54.0
const HAS := Vector3(-3.35, 0.0, 1.98)         ## who has them put in his pack
const HAS_YAW := 92.0
const KEY_A := Vector2(-3.15, 0.78)
const KEY_B := Vector2(-2.19, 0.66)

var one: SoiFlier
var two: SoiFlier
var holo: SoiHolo
var _clock := 0.0
var _far: Array = []              # flashes over the city: [mesh, light]
var _flash := 0.0
var _bang := 3.0
var _charges: Array = []          # in the case, the nearest first
var _lid: Node3D
var _packs: Array = []            # PackUp
var _words: Array = []
var _key: SoiHandOver


func build(args: Array) -> void:
	_words = args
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
	mark("crate_n", on(-0.12, -1.6), 3.0)
	mark("crate_ne", on(0.8, -1.02), -28.0)
	mark("crate_w", on(-1.75, -0.35), 70.0)
	mark("crate_e", on(1.75, -0.25), -72.0)
	mark("crate_nw", on(-1.6, -1.55), 40.0)
	mark("crate_far", on(1.9, -2.1), -40.0)
	mark("crate_sw", on(-1.7, 1.0), 118.0)
	mark("crate_se", on(1.8, 1.05), -122.0)
	mark("holo", CRATE + Vector3(0, 1.45, 0))
	# What they were at before the call: on watch, sat on a crate, by the ship.
	mark("guard", on(-3.2, -5.6), 186.0)
	mark("guard2", on(5.0, -4.6), 150.0)
	mark("sit", on(3.35, 2.75), 205.0)
	mark("door1", on(-5.05, -4.2), 62.0)
	mark("drums", on(-1.25, 3.3), 196.0)
	mark("tank", on(4.35, -6.5), 206.0)
	mark("walk1", on(-4.4, 0.4), 60.0)
	mark("walk2", on(4.2, -0.6), -80.0)
	# The case, the doors, and in at them.
	mark("case_a", on(GIVES.x, GIVES.z), GIVES_YAW)
	mark("case_b", on(HAS.x, HAS.z), HAS_YAW)
	mark("case_by", on(HAS.x + 1.3, HAS.z + 0.42), -104.0)
	mark("case_call", on(HAS.x + 1.3, HAS.z + 0.42), 165.0)
	# The shutdown key: who gets it, who brings it, and who looks on.
	mark("key_a", on(KEY_A.x, KEY_A.y), 97.0)
	mark("key_b", on(KEY_B.x, KEY_B.y), -83.0)
	mark("key_c", on(-4.3, -0.35), 74.0)
	mark("key_go", on(-0.9, -0.95), 60.0)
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
	camera("over", Vector3(-4.7, 1.95, 4.75), Vector3(-1.35, 1.2, 0.6), 50.0)
	camera("case", Vector3(-4.25, 1.95, 4.75), Vector3(-3.3, 1.12, 1.98), 42.0)
	camera("key", Vector3(-2.74, 1.62, 2.12), Vector3(-2.70, 1.33, 0.72), 54.0)
	camera("key_near", Vector3(-2.80, 1.44, 1.38), Vector3(-2.49, 0.96, 0.67), 36.0)
	(cams.key_near as Dictionary)["thing"] = true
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
	_case("two" in _words)


## The case with the detonators: painted metal with ribs, two rows of them in
## black foam, on a crate, so that nobody has to go down in the snow for them.
func _case(opened: bool) -> void:
	var y := land(CASE.x, CASE.z)
	var skin := worn(Color("59625c"), 0.5, 0.55, 0.45, 0.35, 0.0)
	var wood := worn(Color("8b949c"), 0.7, 0.8, 0.6, 0.2, 0.5)
	var dark := Models.mat(Color("20242a"), 0.4, 0.6)
	var foam := Models.mat(Color("101215"), 0.0, 1.0)
	var all := Node3D.new()
	all.name = "Case"
	all.transform = Transform3D(Basis(Vector3.UP, deg_to_rad(CASE_YAW)), Vector3(CASE.x, y, CASE.z))
	add_child(all)
	# (z: away from who takes them out. The hinge is on the far side from us.)
	for e in [[Vector3(0.54, CRATE_H - 0.02, 0.84), Vector3(0, CRATE_H * 0.5 - 0.01, 0), wood], [Vector3(0.58, 0.05, 0.88), Vector3(0, 0.05, 0), dark], [Vector3(0.58, 0.05, 0.88), Vector3(0, CRATE_H - 0.07, 0), dark]]:
		box(e[0], e[1], e[2], all)
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			box(Vector3(0.05, CRATE_H, 0.05), Vector3(0.268 * sx, CRATE_H * 0.5, 0.418 * sz), dark, all)
	var it := Node3D.new()
	it.position = Vector3(0, CRATE_H, 0)
	all.add_child(it)
	for e in [[Vector3(0.44, 0.03, 0.70), Vector3(0, 0.015, 0), skin], [Vector3(0.025, 0.24, 0.70), Vector3(0.21, 0.12, 0), skin], [Vector3(0.025, 0.24, 0.70), Vector3(-0.21, 0.12, 0), skin],
			[Vector3(0.40, 0.24, 0.025), Vector3(0, 0.12, 0.34), skin], [Vector3(0.40, 0.24, 0.025), Vector3(0, 0.12, -0.34), skin], [Vector3(0.39, 0.15, 0.65), Vector3(0, 0.1, 0), foam],
			[Vector3(0.02, 0.25, 0.05), Vector3(-0.228, 0.125, -0.22), dark], [Vector3(0.02, 0.25, 0.05), Vector3(-0.228, 0.125, 0.22), dark], [Vector3(0.03, 0.035, 0.12), Vector3(-0.234, 0.15, 0), dark],
			[Vector3(0.004, 0.05, 0.10), Vector3(-0.225, 0.07, 0.0), Models.mat(Color("d6a63a"), 0.1, 0.7)]]:
		box(e[0], e[1], e[2], it)
	_lid = Node3D.new()
	_lid.position = Vector3(0.222, 0.245, 0)
	it.add_child(_lid)
	for e in [[Vector3(0.45, 0.03, 0.71), Vector3(-0.215, 0.045, 0), skin], [Vector3(0.02, 0.05, 0.71), Vector3(-0.43, 0.022, 0), skin], [Vector3(0.02, 0.05, 0.71), Vector3(0.0, 0.022, 0), skin],
			[Vector3(0.43, 0.05, 0.02), Vector3(-0.215, 0.022, 0.345), skin], [Vector3(0.43, 0.05, 0.02), Vector3(-0.215, 0.022, -0.345), skin], [Vector3(0.40, 0.01, 0.66), Vector3(-0.215, 0.026, 0), foam],
			[Vector3(0.45, 0.012, 0.05), Vector3(-0.215, 0.064, -0.22), dark], [Vector3(0.45, 0.012, 0.05), Vector3(-0.215, 0.064, 0.22), dark]]:
		box(e[0], e[1], e[2], _lid)
	if opened:
		_lid.rotation_degrees.z = -263.0        # (all the way over: it hangs down the far side of the crate)
	# Four for the tower and three to spare, on edge in three rows, their backs to
	# him: the nearest to the pack go first. Two places are empty.
	for e in [[0, 0], [1, 0], [0, 1], [1, 1], [2, 0], [0, 2], [1, 2]]:
		var c := SoiKit.charge(0.82)
		c.position = Vector3(-0.125 + 0.125 * int(e[0]), 0.19, -0.205 + 0.205 * int(e[1]))
		c.rotation_degrees = Vector3(0, -90, 0)
		it.add_child(c)
		_charges.append(c)
	solid(Vector3(CASE.x, y, CASE.z), Vector3(0.58, 0.8, 0.88), CASE_YAW)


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
		"pack":
			_pack_up(String(args[0]), String(args[1]) if args.size() > 1 else "")
		"key":
			_the_key(String(args[0]), String(args[1]) if args.size() > 1 else "", String(args[2]) if args.size() > 2 else "")
		_:
			return false
	return true


## The two of them to the case. Whoever has the pack turns his back to the other
## one; the other one sets off first, or he'd have to squeeze past him.
func _pack_up(a: String, b: String) -> void:
	var two: Array = []
	for id in [a, b]:
		var m: LiveMan = stage.men.get(stage.key(id)) if stage != null and id != "" else null
		if m != null and m.man != null:
			two.append(m)
	if two.size() < 2:
		# (one man alone goes there all the same: the key comes to him from there)
		var off := Vector3(HAS.x - CASE.x, 0, HAS.z - CASE.z).normalized() * 0.4      # (his rifle clear of it)
		for m: LiveMan in two:
			m.go([on(HAS.x + off.x, HAS.z + off.z)], atan2(-off.x, -off.z))
		done.emit.call_deferred("packing")
		done.emit.call_deferred("packed")
		return
	var has: LiveMan = two[1] if not _has_bag(two[0]) and _has_bag(two[1]) else two[0]
	var gives: LiveMan = two[1] if has == two[0] else two[0]
	for e in [[gives, "case_a", 0.0], [has, "case_b", 1.0]]:
		var m: LiveMan = e[0]
		var x: Transform3D = marks[e[1]]
		m.go([x.origin], atan2(x.basis.z.x, x.basis.z.z))
		m.wait = e[2]
	var p := PackUp.new(self, gives, has, _charges.duplicate(), CASE + Vector3(0, CRATE_H + 0.2, 0))
	p.began.connect(func(): done.emit("packing"))
	p.over.connect(func():
		done.emit("packed")
		# (a step back, so that his rifle comes up clear of the case)
		if gives.doing == LiveMan.STAND and is_instance_valid(gives.rig):
			gives.look = null
			gives.go([on(GIVES.x - 0.26, GIVES.z - 0.36)], deg_to_rad(80.0)))
	_packs.append(p)


## The key goes from one hand to another.
func _the_key(id: String, what: String, to: String) -> void:
	var m: LiveMan = stage.men.get(stage.key(id)) if stage != null else null
	if what == "":
		if m != null and m.man != null and _key == null:
			_key = SoiHandOver.new(self, m)
			m.man.on_back = m.man.can_sling()         # (his rifle on his back: he needs both hands)
			_key.shown.connect(func(): done.emit("shown"))
			_key.given.connect(func(): done.emit("given"))
			_key.hung.connect(func(): done.emit("hung"))
		return
	if _key == null:
		done.emit.call_deferred({"shows": "shown", "gives": "given"}.get(what, "hung"))
		return
	match what:
		"shows":
			_key.shows()
		"gives":
			_key.gives(stage.men.get(stage.key(to)))
		"belt":
			_key.belts()


## (Soi.carrier for a man who stands here.)
func _has_bag(m: LiveMan) -> bool:
	var o: String = m.rig.outfit
	return o.begins_with("clone_unassigned:") and String(Bodygroups.decode(o.trim_prefix("clone_unassigned:")).get("back", "none")) in Soi.BAGS


func tick(dt: float) -> void:
	super(dt)
	_clock += dt
	for f: SoiFlier in [one, two]:
		var is_ := f.tick(dt)
		if is_ != "":
			done.emit(is_)
	for p: PackUp in _packs.duplicate():
		if not p.ended:
			p.tick(dt)
		elif not p.arms_again(dt):
			_packs.erase(p)
	if _key != null:
		_key.tick(dt)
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
