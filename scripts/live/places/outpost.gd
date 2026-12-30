extends LiveLand
## The droids' outpost on Anaxes, minutes after the fight for it: a computer
## core in a walled yard, a comms mast, fuel tanks, a pad out past the wall.
## B1s lie where they fell and one of their tanks burns outside.
##
## [place outpost]           (its comms room looks out on it: outpost_comms builds
##                           it once more outside the window, with the word "far")
## Cues: droid        the last of them, on its feet and spitting sparks
##       droid down [ID]   it goes (ID: he shoots it)     [wait_cue droid]
##       (a man can [charge] at "droid" as long as it stands)
##       hatch        smoke comes up out of the hatch by the tanks (a grenade has gone down it)
##       push ID [off]  he has his shoulder to a crate, from crate_a to crate_b   [wait_cue push]

const WORLD := "geonosis"
const FLAT := Vector2(19.0, 15.0)
const INNER := Vector2(14.5, 12.0)
const HIGH := 2.75                 # the core's walls
const DOOR := Vector2(1.0, -6.0)
const MAST := Vector2(-8.4, -6.6)
const HATCH := Vector2(5.6, -1.3)
const CABINET := Vector2(-4.55, -5.4)
const PAD := Vector2(24.5, -7.0)
const CRATE := [Vector2(9.6, 1.5), Vector2(4.6, 1.15)]     # it goes from there to there
const PUSH := 1.53                 # his feet behind the middle of it, and how far to his left that is
const ASIDE := 0.24
const TREADS := 0.2                # metres a second the clip's boots go
const PUSHES := 0.27               # and what he does
const TALL := 1.24                 # how high it is: he leans on the side of it, not on its top
const LAST := Vector2(1.6, -2.6)   # where the last droid stands

var _noise := FastNoiseLite.new()
var _ground_mat: ShaderMaterial
var _quiet := false
var _droid: DroidRig
var _droid_t := -1.0
var _down: Node3D
var _fx := BattleFx.new()
var _reel := 0.0
var _core: OmniLight3D
var _hatch_smoke: CPUParticles3D
var _lid: Node3D
var _load: Node3D                  # the crate he pushes, and he himself
var _load_box: Array = []
var _pusher: LiveMan
var _push_t := 0.0
var _scrape: DragSound               # ... over the ground
var _push_k := 0.0


func land(x: float, z: float) -> float:
	return Terrain.height(_noise, x, z, FLAT)


## The command post has a floor of its own, and a sill.
func _floor(p: Vector2) -> float:
	return maxf(lie(p.x, p.y), 0.065 if p.x > -1.6 and p.x < 3.42 and p.y < -5.05 and p.y > -10.0 else 0.0)


func build(args: Array) -> void:
	floor_at = _floor
	var far := "far" in args
	_quiet = far
	add_child(_fx)
	_fx.dust = Color("b07a56")
	_fx.floor_at = func(x: float, z: float) -> float: return _floor(Vector2(x, z))
	_noise.seed = 77
	_noise.frequency = 0.035
	_noise.fractal_octaves = 4
	_noise.set_meta("pads", [{"c": Vector2(0, -8), "half": Vector2(6, 4), "level": 0.0, "ease": 3.0}, {"c": PAD, "half": Vector2(8, 9), "level": 0.1, "ease": 6.0},
		{"c": Vector2(9.5, -5), "half": Vector2(4, 4), "level": 0.0, "ease": 3.0}])
	sky(WORLD, "day", {"pitch": -40.0, "yaw": 58.0, "sun_e": 1.5, "ambient": 0.68, "fog": [40.0, 260.0, 0.6]}, 75.0)
	if far:
		sun.rotation_degrees.x = -27.0
	rim = 0.25
	rim_col = Color("ffe9cc")
	sound = "wind_light"
	sound_db = -9.0
	_land()
	_core_house()
	_mast()
	_tanks()
	_walls()
	_yard()
	_fallen_ones()
	_burning()
	_marks()
	_cameras()


func _free(p: Vector3, r := 0.0) -> bool:
	return not (absf(p.x) < INNER.x + r and absf(p.z) < INNER.y + r) and Vector2(p.x, p.z).distance_to(PAD) > 11.0 + r and not (absf(p.x) < 4.0 + r and p.z > 0.0)


func _land() -> void:
	var g := Terrain.build_ground(_noise, FLAT, Terrain.BIOMES[WORLD], WORLD)
	_ground_mat = Terrain.ground_material(Terrain.ground_spec(WORLD)).duplicate()
	_ground_mat.set_shader_parameter("path_wide", 0.0)
	g.material_override = _ground_mat
	g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(g)
	scarred(_ground_mat)
	var r := RandomNumberGenerator.new()
	r.seed = 21
	MapLand.build(self, WORLD, _noise, FLAT, INNER, r, _free, 58.0)
	_ridge(r)


## Behind the pad stood one scanned cliff, seen square on: a board with a
## straight top and a cut at either end. It goes, and the ridge there is built
## up instead: broad tables of the same rock one behind another, no two as high
## or as far off, pillars worn loose from them, and what fell off at their feet.
func _ridge(r: RandomNumberGenerator) -> void:
	for n in get_children():
		if n is MeshInstance3D and (n as Node3D).position.distance_to(Vector3(47.6, -2.2, -9.6)) < 2.0:
			n.queue_free()
	# [style, x, z, how high, how wide against that]
	for e in [["butte", 55.0, -20.5, 14.5, 1.0], ["butte", 51.5, -8.0, 10.5, 1.15], ["butte", 59.0, -1.5, 16.0, 0.8], ["butte", 53.0, 6.5, 9.0, 1.1], ["butte", 45.8, -26.5, 9.5, 1.0], ["butte", 47.0, -15.2, 6.4, 1.1],
			["hoodoo", 44.2, -9.8, 9.8, 1.25], ["hoodoo", 45.6, -20.8, 12.6, 1.1], ["hoodoo", 43.6, -1.6, 6.6, 1.35], ["hoodoo", 47.8, 2.4, 13.4, 1.05], ["hoodoo", 41.8, -23.4, 6.2, 1.3], ["hoodoo", 42.6, 6.8, 7.4, 1.2],
			["butte", 41.8, -5.4, 2.0, 1.5], ["butte", 41.0, -13.6, 2.6, 1.3], ["butte", 41.6, 2.6, 2.2, 1.4], ["butte", 40.4, -18.8, 1.7, 1.5]]:
		var rock := MapLand.spire(WORLD, e[0], e[3], r)
		rock.scale *= Vector3(e[4], 1.0, e[4])
		rock.position = Vector3(e[1], Terrain.height(_noise, e[1], e[2], FLAT) - 0.5 - float(e[3]) * 0.05, e[2])
		rock.rotation += Vector3(r.randf_range(-0.05, 0.05), 0.0, r.randf_range(-0.05, 0.05))
		rock.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(rock)


# ---------------------------------------------------------------- the buildings

## The core: Rook is in there with their computer. A door you can see into.
func _core_house() -> void:
	var k := CompoundKit.Kit.new()
	var wall := CompoundKit.mat(COMPOUND, "wall")
	var trim := CompoundKit.mat(COMPOUND, "trim")
	var plate := CompoundKit.mat(COMPOUND, "floor")
	var dark := Models.mat(Color("1b1a18"), 0.3, 0.8)
	var west := -5.8
	var east := 5.8
	var back := -11.4
	rampart(k, Vector2(west, DOOR.y), Vector2(DOOR.x - 1.05, DOOR.y), HIGH, Vector3.BACK)
	rampart(k, Vector2(DOOR.x + 1.05, DOOR.y), Vector2(east, DOOR.y), HIGH, Vector3.BACK)
	rampart(k, Vector2(west, DOOR.y), Vector2(west, back), HIGH, Vector3.LEFT, [false, true])
	rampart(k, Vector2(east, DOOR.y), Vector2(east, back), HIGH, Vector3.RIGHT, [false, true])
	rampart(k, Vector2(west, back), Vector2(east, back), HIGH, Vector3.FORWARD, [false, false])
	# Over the door, and the roof with its lip.
	k.level(0.0, HIGH)
	k.box(trim, Vector3(DOOR.x, HIGH - 0.12, DOOR.y), Vector3(2.1, 0.5, 0.5), 0.7)
	k.lamp(CompoundKit.AMBER, Vector3(DOOR.x, HIGH - 0.2, DOOR.y + 0.27), Vector3(1.1, 0.07, 0.03), Vector3.BACK, 1.4, {"edge": Vector2(1.0, 0.16)})
	k.box(trim, Vector3(0, HIGH + 0.06, (DOOR.y + back) * 0.5), Vector3(east - west + 0.3, 0.16, DOOR.y - back + 0.3), 0.6)
	k.box(trim, Vector3(DOOR.x, HIGH + 0.02, DOOR.y + 0.75), Vector3(2.5, 0.08, 1.2), 0.9, Basis(Vector3.RIGHT, deg_to_rad(8.0)))
	for s in [-1.0, 1.0]:
		k.pipe(dark, Vector3(DOOR.x + s * 1.1, HIGH - 0.55, DOOR.y + 0.3), Vector3(DOOR.x + s * 1.1, HIGH - 0.06, DOOR.y + 1.2), 0.035)
	# What you see of the inside: a floor, a back wall of their machines.
	k.box(plate, Vector3(DOOR.x, 0.02, -7.9), Vector3(5.0, 0.08, 4.2))
	k.box(trim, Vector3(DOOR.x, 0.03, DOOR.y + 0.45), Vector3(2.0, 0.08, 0.9), 0.9)
	k.box(dark, Vector3(DOOR.x, 1.4, -10.0), Vector3(5.0, 2.8, 0.1))
	k.box(dark, Vector3(DOOR.x - 2.45, 1.4, -8.0), Vector3(0.1, 2.8, 4.2))
	k.box(dark, Vector3(DOOR.x + 2.45, 1.4, -8.0), Vector3(0.1, 2.8, 4.2))
	k.commit(self)
	for i in 3:
		var t := ShipKit.prop(self, "servers", ["ServerA", "ServerB"][i % 2], Vector3(DOOR.x - 1.5 + i * 1.3, 0.05, -9.5), 0.0, Color("8a7a68"))
		if t != null and i == 1:
			t.position.z += 0.1
	for i in 2:
		var s := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(0.95, 0.5)
		s.mesh = q
		s.material_override = CineKit.shader_mat(SCREEN, {"col": Vector3(0.3, 0.8, 1.0) if i == 0 else Vector3(1.0, 0.55, 0.2), "seed": i * 3.0})
		s.position = Vector3(DOOR.x - 0.75 + i * 1.3, 1.75, -9.05)
		add_child(s)
	_core = ShipKit.lamp(self, Vector3(DOOR.x, 1.9, -8.2), Color("6fc4ff"), 2.6, 4.6, false)
	# Up on the roof.
	var top := HIGH + 0.14
	for e in [["ducts/Cooler", -3.6, -7.4, 0.0, 1.2], ["ducts/Intake", -1.4, -8.4, 90.0, 1.0], ["ducts/DuctLong", 3.4, -8.0, 0.0, 0.9]]:
		var n := FieldProps.model(String(e[0]).get_slice("/", 0), String(e[0]).get_slice("/", 1), Color("d8b8a0"))
		n.position = Vector3(e[1], top, e[2])
		n.rotation_degrees.y = e[3]
		n.scale *= float(e[4])
		add_child(n)
	rod(Vector3(4.9, top, -6.7), Vector3(4.9, top + 3.4, -6.7), 0.03, worn(Color("6a665e"), 1.0, 0.8, 0.6, 0.3, 0.0))
	rod(Vector3(4.6, top, -6.9), Vector3(4.6, top + 2.2, -6.9), 0.022, worn(Color("6a665e"), 1.0, 0.8, 0.6, 0.3, 0.0))


## The comms mast on its slab, with the box Chime is after.
func _mast() -> void:
	var t := EnvProps.prop("pylon", "Tower")
	if t != null:
		EnvProps.fit_width(t, 1.9)
		t.position = on(MAST.x, MAST.y, -0.6)
		t.rotation_degrees.y = 30.0
		add_child(t)
	post(on(MAST.x, MAST.y), 1.0)
	var k := CompoundKit.Kit.new()
	var trim := CompoundKit.mat(COMPOUND, "trim")
	var wall := CompoundKit.mat(COMPOUND, "deck")
	var y := lie(MAST.x, MAST.y)
	k.level(y, y + 0.5)
	k.box(wall, Vector3(MAST.x, y + 0.08, MAST.y), Vector3(3.6, 0.4, 3.2), 0.4)
	k.box(trim, Vector3(MAST.x, y + 0.3, MAST.y), Vector3(3.7, 0.08, 3.3), 0.9)
	k.commit(self)
	# (against the front wall, its doors to the yard: whoever works at it kneels
	# clear of the building)
	stand(FieldProps.model("cabinets", "CabinetWide", Color("d0b4a0")), CABINET.x, CABINET.y, 0.0, 1.25)
	var c := worn(Color("191817"), 0.8, 0.5, 0.7, 0.1, 0.0)
	for i in 3:
		cable([Vector3(CABINET.x - 0.5, y + 1.0 - i * 0.2, CABINET.y), Vector3(CABINET.x - 1.2, y + 0.25, CABINET.y - 0.1 + i * 0.1), Vector3(MAST.x + 1.9, y + 0.35, MAST.y + 0.7 + i * 0.1), Vector3(MAST.x + 0.7, y + 0.45, MAST.y + 0.3 + i * 0.1)], 0.028, c)
	cable([Vector3(MAST.x + 0.3, 5.6, MAST.y), Vector3(-6.4, 3.9, -7.2), Vector3(-4.6, HIGH + 0.2, -7.6)], 0.03, c)


func _tanks() -> void:
	var dust := Color("e8c4aa")
	thing("full_fuel_tank", 8.4, -5.0, 0.0, 1.15, 1.0, dust)
	thing("full_fuel_tank", 12.0, -5.0, 0.0, 1.15, 1.0, dust)
	thing("full_silo", 6.9, -7.6, 0.0, 1.35, 1.0, dust)
	thing("pipes/Bank", 10.2, -3.5, 0.0, 0.9, 0.9, dust)
	thing("pipes/Valve", 7.4, -3.7, 0.0, 1.2, 0.8, dust)
	thing("half_drums", 12.3, -1.6, 82.0, 1.0, 1.0, dust)
	var gen := thing("workshop/Generator", -2.7, -4.95, 12.0, 1.25, 1.0, dust)
	if not _quiet:
		Sfx.loop_at("gen_hum", gen, -8.0, 3.0, 26.0)
	thing("generator", -12.2, -9.6, 40.0, 0.9, 0.9, Color("c8a48c"))
	# The hatch in the ground, with its lid thrown back.
	var steel := CompoundKit.mat(COMPOUND, "trim")
	var y := lie(HATCH.x, HATCH.y)
	var k := CompoundKit.Kit.new()
	k.level(y, y + 0.3)
	for s in [-1.0, 1.0]:
		k.box(steel, Vector3(HATCH.x + s * 0.55, y + 0.05, HATCH.y), Vector3(0.16, 0.24, 1.26), 0.9)
		k.box(steel, Vector3(HATCH.x, y + 0.05, HATCH.y + s * 0.55), Vector3(1.26, 0.24, 0.16), 0.9)
	k.commit(self)
	box(Vector3(1.0, 0.04, 1.0), Vector3(HATCH.x, y + 0.03, HATCH.y), Models.mat(Color("060606"), 0.0, 1.0))
	_lid = Node3D.new()
	_lid.position = Vector3(HATCH.x, y + 0.16, HATCH.y - 0.6)
	_lid.rotation_degrees.x = -112.0
	add_child(_lid)
	box(Vector3(1.1, 0.07, 1.1), Vector3(0, 0, 0.55), worn(Color("8a6a54"), 1.4, 0.9, 0.7, 0.3, 0.0), _lid)
	rod(Vector3(-0.2, 0.09, 0.9), Vector3(0.2, 0.09, 0.9), 0.02, worn(Color("2c2a28"), 1.0, 0.6, 0.6, 0.3, 0.0), _lid)
	post(on(HATCH.x, HATCH.y), 0.6)
	_hatch_smoke = smoke(on(HATCH.x, HATCH.y, 0.3), 0.8, Color(0.62, 0.58, 0.54, 0.4), 16, Vector3(0.2, 0.75, -0.05), Vector3(0.25, 0.05, 0.25), 4.5)
	_hatch_smoke.emitting = false
	_hatch_smoke.preprocess = 0.0


func _walls() -> void:
	var k := CompoundKit.Kit.new()
	# (tall behind the mast and the tanks, breast high round the yard)
	rampart(k, Vector2(-14.3, -10.2), Vector2(-5.8, -10.2), 2.3, Vector3.BACK)
	rampart(k, Vector2(5.8, -9.4), Vector2(14.3, -9.4), 2.3, Vector3.BACK)
	rampart(k, Vector2(14.3, -9.4), Vector2(14.3, -2.6), 1.15, Vector3.LEFT, [false, true])
	rampart(k, Vector2(14.3, 4.2), Vector2(14.3, 9.2), 1.15, Vector3.LEFT)
	rampart(k, Vector2(-14.3, -10.2), Vector2(-14.3, -0.6), 1.15, Vector3.RIGHT, [false, true])
	rampart(k, Vector2(-14.3, 5.2), Vector2(-14.3, 10.2), 1.15, Vector3.RIGHT)
	rampart(k, Vector2(-14.3, 10.2), Vector2(-3.6, 10.2), 1.15, Vector3.FORWARD, [false, true])
	rampart(k, Vector2(5.0, 9.2), Vector2(14.3, 9.2), 1.15, Vector3.FORWARD, [true, false])
	k.commit(self)
	# Where the 77th came through.
	var rub := Color("d8a890")
	thing("broken_wall/BrokenWallLow", -14.2, 2.4, 90.0, 0.95, 0.7, rub)
	thing("rubble/RubbleLow", -12.6, 1.6, 30.0, 1.0, 0.0, rub)
	for e in [[Vector2(-3.6, 11.4), 0.0], [Vector2(5.0, 10.4), 0.0]]:
		stand(FieldProps.model("lamp_post", "LampPost", Color("c8b0a0")), e[0].x, e[0].y, e[1], 1.0, 0.6)
	# The world stops here for whoever walks.
	walls = [[Vector2(-1, 0), 17.0], [Vector2(1, 0), 17.0], [Vector2(0, -1), 13.0], [Vector2(0, 1), 17.0]]


## The lamp on the beacon: a case of dark red glass, in rings, in an iron frame,
## and the small hot bulb you see through it from wherever you stand.
const LANTERN := "
shader_type spatial;
varying vec3 p;
varying flat vec3 eye;
void vertex() {
	p = VERTEX;
	eye = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz;
}
void fragment() {
	vec3 to = vec3(0.125, 4.12, -0.205) - p;
	float off = length(cross(to, normalize(p - eye)));
	vec2 side = step(vec2(0.212), abs(to.xz));
	float iron = max(side.x * side.y, step(0.43, abs(to.y)));
	float ring = 0.5 + 0.5 * cos(p.y * 74.0);
	float bulb = exp(-off * off / 0.0042);
	float lit = exp(-off * off / 0.05);
	ALBEDO = mix(vec3(0.15, 0.010, 0.007) * (0.5 + 0.5 * ring), vec3(0.05, 0.048, 0.046), iron);
	ROUGHNESS = mix(0.3, 0.7, iron);
	SPECULAR = 0.35;
	EMISSION = (vec3(0.42, 0.016, 0.006) * lit * (0.55 + 0.45 * ring) + vec3(1.9, 0.62, 0.28) * bulb) * (1.0 - iron);
}
"

func _light_up(beacon: Node3D) -> void:
	var glass := CineKit.shader_mat(LANTERN, {})
	for m: MeshInstance3D in beacon.find_children("*", "MeshInstance3D", true, false):
		for i in m.mesh.get_surface_count():
			if m.mesh.surface_get_material(i) != null and m.mesh.surface_get_material(i).resource_name.begins_with("Lantern"):
				m.set_surface_override_material(i, glass)


func _yard() -> void:
	var d := Color("e8ccb4")
	thing("full_crate_stack", -11.6, -3.4, 90.0, 0.95, 1.0, d)
	thing("half_cargo_crate", -8.8, 7.4, 8.0, 0.95, 1.0, d)
	thing("half_supply_cases", 11.2, 5.4, -70.0, 1.0, 1.0, d)
	thing("half_sandbags_2t", -2.2, 7.6, 6.0, 1.0, 1.0, Color("f0c8a4"))
	thing("half_sandbags_2t", 6.4, 6.4, -14.0, 1.0, 1.0, Color("f0c8a4"))
	thing("half_durasteel", -7.4, 1.6, 78.0, 1.0, 1.0, d)
	thing("half_ammo_crates", -5.4, 8.7, 4.0, 0.9, 1.0, d)
	thing("landing_pad", PAD.x, PAD.y, 90.0, 1.0, 0.0, Color("d8b49c"))
	_light_up(thing("beacon/Beacon", PAD.x - 5.5, PAD.y + 6.4, 0.0, 0.9, 0.0, Color("e0c4b0")))
	thing("workshop/HandTruck", 10.9, 4.2, 140.0, 1.0, 0.0, d)
	# (this one is on its way somewhere: push)
	_load = ShipKit.prop(self, "crate", "Crate", on(CRATE[0].x, CRATE[0].y, -0.02), 0.0, Color("dcc4a8"))
	var size := EnvProps.size_of(_load) if _load != null else Vector3.ONE
	if _load == null:
		_load = Node3D.new()
		add_child(_load)
	_load.scale = Vector3(1.2 / size.x, TALL / size.y, 1.2 / size.z)
	_load.rotation.y = (CRATE[1] - CRATE[0]).angle_to(Vector2.RIGHT)
	solid(_load.position, Vector3(1.2, 1, 1.2), rad_to_deg(_load.rotation.y))
	_load_box = boxes[-1]
	blown_dust(Vector3(0, 0.6, 0), Vector3(15, 0.4, 11), Color(0.80, 0.56, 0.40, 0.13), 16, 5.0)


## Where they fell.
func _fallen_ones() -> void:
	var at := [[0, -1.9, 0.2, 40.0], [1, 4.2, 2.9, 160.0], [3, -4.0, 5.0, 250.0], [4, 2.7, -4.2, 300.0], [6, 8.0, -1.8, 90.0], [2, -8.6, -0.8, 10.0],
		[5, 9.0, 3.6, 200.0], [1, -10.4, 4.6, 70.0], [0, 11.8, 7.0, 330.0], [3, 0.4, 5.9, 120.0]]
	for i in at.size():
		var e: Array = at[i]
		wreck(e[0], e[1], e[2], e[3], ["geonosis", "", "geonosis", "security"][i % 4])
	seed(5)
	for e in [[-1.6, 0.6, 2.6], [4.6, 2.6, 2.2], [2.4, -4.0, 1.8], [HATCH.x, HATCH.y, 2.6], [-8.4, -0.4, 3.2], [9.0, 3.9, 3.4], [0.6, 5.6, 1.9], [-11.0, 3.4, 4.6], [-4.4, 4.6, 1.8]]:
		scars.stamp(Vector3(e[0], 0, e[1]), e[2], "scorch", -1, false)
	for e in [[-9.6, 1.9, 3.0], [6.8, 4.2, 2.4], [-1.2, 10.2, 3.2], [-6.6, 8.6, 2.0], [16.8, 1.0, 5.0], [-17.0, 7.0, 6.0]]:
		scars.stamp(Vector3(e[0], 0, e[1]), e[2], "crater", -1, false)
	for i in 5:
		scars.stamp(Vector3(-20.0 + i * 2.9, 0, 12.6), 3.6, "treads", 0, false)
	scars._tex.update(scars._img)


## One of their tanks outside the wall, and what burns behind the core.
func _burning() -> void:
	var a := stand(FieldProps.model("wreck_aat", "wreck_aat", Color("8a6c58")), -19.6, -3.4, 128.0, 1.0, 0.9, 0.25)
	if a != null:
		plume(a.position + Vector3(0.2, 1.7, 0.2), 26.0, 2.3, Color(0.05, 0.045, 0.045), 46, 0.85)
		fire(a.position + Vector3(0.3, 1.5, 0.4), 1.5, 7.0, 3.0)
	plume(Vector3(8.6, 0.6, -13.4), 20.0, 1.7, Color(0.09, 0.08, 0.08), 34, 0.7)


# ---------------------------------------------------------------- where men stand, and what sees them

func _marks() -> void:
	start = "path"
	for e in [["path", 0.6, 13.6, 180.0], ["path2", 1.7, 14.6, 180.0], ["gate", 0.8, 8.6, 180.0], ["yard", 0.7, 2.4, 195.0], ["yard2", 1.9, 3.3, 200.0], ["mid", 1.2, -0.4, 10.0], ["mid2", 1.7, 0.7, 340.0],
			["door", 1.0, -5.2, 0.0], ["door_in", 1.0, -7.8, 0.0], ["step", 1.4, -3.6, 0.0], ["mast", CABINET.x - 0.05, CABINET.y + 1.05, 180.0], ["tank", 8.0, -3.3, 180.0], ["valve", 7.3, -3.0, 180.0],
			["hatch", 5.4, 0.3, 170.0], ["hatch2", 6.6, -0.4, 215.0], ["crate_a", 10.9, 1.6, 266.0], ["crate_b", 5.9, 1.24, 266.0], ["rubble", -11.8, 2.6, 270.0],
			["wreck", -1.3, 0.9, 210.0], ["wall_e", 13.3, 0.2, 100.0], ["wall_e2", 12.9, 1.6, 100.0], ["wall_e3", 11.3, 1.95, 80.0], ["scrape", 9.2, 2.9, 200.0], ["aim", 0.4, -0.2, 160.0]]:
		mark(e[0], Vector3(e[1], _floor(Vector2(e[1], e[2])), e[2]), e[3])


func _cameras() -> void:
	camera("yard", Vector3(-6.4, 3.0, 6.6), Vector3(1.4, 0.9, -1.6), 50.0, AABB(Vector3(-9, -1, -5.6), Vector3(16, 4, 12)))
	camera("gate", Vector3(-3.2, 2.9, 4.6), "lead", 52.0, AABB(Vector3(-4, -1, 6.4), Vector3(9, 4, 12)))
	camera("close", Vector3(-1.9, 1.65, 3.2), Vector3(1.6, 1.35, 0.2), 46.0)
	camera("tanks", Vector3(3.6, 2.6, -0.6), Vector3(8.6, 0.95, -4.0), 50.0, AABB(Vector3(7, -1, -9), Vector3(8, 4, 11)))
	camera("mast", Vector3(-3.0, 2.3, -2.2), Vector3(-6.6, 1.5, -6.2), 54.0, AABB(Vector3(-14, -1, -10), Vector3(5, 4, 9)))
	camera("vista", Vector3(10.3, 2.2, 4.2), Vector3(18.0, 1.4, -4.0), 48.0)
	camera("wall", Vector3(17.6, 2.0, -1.4), Vector3(11.4, 1.35, 1.0), 48.0)
	camera("last", Vector3(-2.3, 1.62, 0.5), Vector3(1.5, 1.1, -1.8), 50.0)
	camera("wide", Vector3(-12.0, 4.4, 12.6), Vector3(2.0, 1.6, -4.0), 52.0)


# ---------------------------------------------------------------- what it does

func cue(what: String, args := []) -> bool:
	match what:
		"droid":
			if args.size() > 0 and String(args[0]) == "down":
				_shot(String(args[1]) if args.size() > 1 else "")
			else:
				_last_one()
			return true
		"hatch":
			_hatch_smoke.emitting = true
			Sfx.play_at("boom_grenade", _hatch_smoke, -8.0, 0.1)
			_fx.flash(on(HATCH.x, HATCH.y, 0.5), Color("ffb066"), 5.0, 5.0, 0.25)
			_fx.dirt(on(HATCH.x, HATCH.y, 0.2), 10, 0.7)
			var up := smoke(on(HATCH.x, HATCH.y, 0.4), 1.3, Color(0.5, 0.45, 0.4, 0.6), 9, Vector3(0.1, 2.4, 0), Vector3(0.2, 0.1, 0.2), 1.6)
			up.one_shot = true
			up.explosiveness = 0.9
			up.preprocess = 0.0
			up.restart()
			return true
		"push":
			_leave_it()
			if args.size() > 0 and not "off" in args and stage != null and stage.has_man(String(args[0])):
				_pusher = stage.men[stage.key(String(args[0]))]
			return true
	return false


## His hands on the side of it, his weight behind them, and it goes as fast as
## his boots do. Once it stands still, he lets go.
func _pushing(delta: float) -> void:
	if _pusher == null:
		return
	if not is_instance_valid(_pusher.rig) or _pusher.pose != "life/push_crate":
		_leave_it()
		return
	var far: float = CRATE[0].distance_to(CRATE[1])
	var way: Vector2 = (CRATE[1] - CRATE[0]).normalized()
	_push_t += delta
	var v := PUSHES * smoothstep(0.0, 1.2, _push_t) * clampf((1.0 - _push_k) * far / 0.25, 0.12, 1.0)
	_push_k = minf(_push_k + delta * v / far, 1.0)
	var p: Vector2 = CRATE[0].lerp(CRATE[1], _push_k)
	_load.position = on(p.x, p.y, -0.02)
	_load.rotation.x = 0.004 * sin(_push_t * 9.0) * v / PUSHES
	_load_box[0] = Transform2D((_load_box[0] as Transform2D).get_rotation(), p)
	if _scrape == null:
		_scrape = DragSound.new(_load, -6.0)
	_scrape.slide(v / PUSHES * 1.2, delta)
	var left := Vector2(way.y, -way.x)
	var q := p - way * PUSH - left * ASIDE
	_pusher.rig.position = on(q.x, q.y)
	_pusher.yaw = atan2(way.x, way.y)
	_pusher.rig.rotation = Vector3(0, _pusher.yaw, 0)
	_pusher.man.clip_speed(v / TREADS)
	var face := PUSH - 0.6 - 0.035
	for side in ["l", "r"]:
		var out := 1.0 if side == "l" else -1.0
		_pusher._arms.on(side, "crate", [Vector3(ASIDE + out * 0.2, 1.06 if side == "l" else 1.09, face), Vector3(out * 0.12, 1.0, 0.1).normalized(), Vector3(0, 0, 1), 0.1], 0.3)
	if _push_k >= 1.0:
		var m := _pusher
		_leave_it()
		m.holds("")
		done.emit("push")


func _leave_it() -> void:
	if _scrape != null:
		_scrape.stop()
	if _pusher != null and is_instance_valid(_pusher.rig):
		_pusher._arms.free_up()
		_pusher.man.clip_speed(1.0)
	_pusher = null


func _last_one() -> void:
	if _droid != null:
		if not _droid.visible:
			# (another one, where the last one fell)
			_droid.visible = true
			if _down != null and is_instance_valid(_down):
				_down.queue_free()
		return
	_droid = DroidRig.create(false, false, false, "b1", "geonosis")
	add_child(_droid)
	_droid.position = on(LAST.x, LAST.y)
	_droid.rotation_degrees.y = -20.0
	LiveStage.show_up(_droid)
	_droid_t = 0.0


## One into its chest.
func _shot(by: String) -> void:
	var man := figure(by)
	var runs := RunFire.of(man)
	if runs != null and runs.on and _droid != null:
		# (his next shot as he comes, or one from where he is if that takes too long)
		if not runs.fired.is_connected(_hit):
			runs.fired.connect(_hit, CONNECT_ONE_SHOT)
		runs.shoot()
		create_tween().tween_callback(func() -> void:
			if is_instance_valid(runs) and runs.fired.is_connected(_hit):
				runs.fired.disconnect(_hit)
				runs.stop()
				_shot(by)).set_delay(1.0)
		return
	if man != null and _droid != null:
		var from := man.muzzle()
		var to := _droid.global_position + Vector3(0, 1.15, 0)
		var blue := Color("4fa8ff")
		_fx.muzzle(to_local(from), (to - from).normalized(), blue)
		Sfx.play_at("blaster_clone", man, 0.0, 0.03)
		create_tween().tween_callback(_drop).set_delay(_fx.bolt(to_local(from), to_local(to), blue, "armour"))
		return
	_drop()


func _hit(_from: Vector3, _to: Vector3, lands: float) -> void:
	create_tween().tween_callback(_drop).set_delay(lands)


func target(called: String) -> Node3D:
	return _droid if called == "droid" and _droid != null and _droid.visible else null


func _drop() -> void:
	if _droid == null or not _droid.visible:
		return
	var w := DroidWreck.from_rig(_droid, self, Vector3(0.5, 0.2, -1.5), false, func(x: float, z: float) -> float: return lie(x, z))
	_down = w
	if w == null:
		_droid.play_death()
	else:
		_droid.visible = false
	Sfx.play_at("droid_break", w if w != null else _droid, 0.0, 0.05)
	sparks(on(LAST.x, LAST.y, 1.2), Vector3(0, 1, 0.3), 0.01)
	_sparks[-1].next = 0.0
	_sparks[-1].every = 2.6
	done.emit("droid")


func tick(delta: float) -> void:
	super(delta)
	_pushing(delta)
	if _core != null:
		_core.light_energy = 2.6 + 0.35 * sin(t * 5.1) + 0.2 * sin(t * 13.7)
	if _droid != null and _droid.visible:
		_droid_t += delta
		# (its gyros are shot: it catches itself, and tips again)
		_reel = 0.13 * sin(_droid_t * 3.4) + 0.05 * sin(_droid_t * 11.0)
		_droid.rotation = Vector3(-0.05 + 0.08 * sin(_droid_t * 2.3), deg_to_rad(-20.0) + 0.25 * sin(_droid_t * 1.7), _reel)
