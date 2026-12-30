class_name RunArmy
extends Node3D
## Droids on the march in the fog: columns of B1s and the tanks between them,
## ranks of them that sit folded on the ground until something wakes them, and
## loose groups that run past all of it to the front.
## The far ones are one mesh drawn many times over, whose bones move by
## themselves (tools/bake_march.gd); the ones that come close are real rigs
## (RunMarcher) with the very same moves.
##
##   var a := RunArmy.new(place)
##   a.column(from, to, 4, 24)                 four abreast, 24 deep, and it goes to `to`
##   a.column(from, to, 2, 5, {"real": true})  each of them its own droid
##   a.road(from, to)                          blocks of forty with a tank between, without end
##   a.sleeping(from, to, 6, 4)                folded on the ground at `from`, looking at `to`
##   a.wakes(1.0)                              up they come, and march off to `to`
##   a.runners(from, to, 7)                    a group that jogs
##   a.tank(from, to)   a.tanks_wait(from, to, 5, face)   one that goes, a row that waits
##   a.lamps(1.0)   the tanks' searchlights    a.tick(dt)

const MESH := "res://assets/env/march/%s.res"
const WAY := "res://assets/env/march/%s_way.res"
const SKIN := "res://assets/env/march/%s_skin.jpg"
const SPEED := 1.46              ## metres a second: what their feet do
const RUNS := 3.4                ## ... at a jog
const ABREAST := 0.95
const DEEP := 1.25
const TANK := "field/aat.glb"
const TIN := Color("8d8a80")     ## mud on their paint
const FLOATS := 0.35             ## metres under a tank
const LAMP := Vector3(0.24, 0.40, 0.48)                  ## the searchlight, on top of the block its gun comes out of
const LAMP_WAY := Vector3(0, -0.0995, 0.995)
const MARCH := "invasion_march"
const HEARD := 28.0              ## metres
const MARCH_DB := Vector2(-9.0, -24.0)         ## beside them, and that far off
const CARRY := {"across": 0, "run": 2}       ## its place in the picture
const SPREAD := 0.55             ## seconds between the first of a rank to come up and the last
const STANDS := 0.25             ## ... and then all of them stand, before the heads turn

## Where each of them is along its row, for everything that is drawn many times over.
const ALONG := "
uniform sampler2D way : filter_nearest, repeat_disable;      // two points for a bone across (how it is turned, where), a moment down
uniform sampler2D ground : filter_linear, repeat_disable;    // how high it lies: along, and file by file
uniform float gone = 0.0;                                    // metres they have come
uniform float stride = 1.5;
uniform float lead = 0.0;                                    // ... before they were in step
uniform float long = 60.0;
uniform float endless = 0.0;                                 // whoever walks out at one end comes in at the other: metres round
uniform float frames = 24.0;
uniform float lift = 0.0;
vec3 turned(vec4 q, vec3 v) {
	return v + 2.0 * cross(q.xyz, cross(q.xyz, v) + q.w * v);
}
float along_it(float at) {
	return endless > 0.0 ? mod(at + gone, endless) : at + gone;
}
vec4 turn_of(int id, int a, int b, float k) {
	vec4 q0 = texelFetch(way, ivec2(id * 2, a), 0);
	vec4 q1 = texelFetch(way, ivec2(id * 2, b), 0);
	return normalize(mix(q0, dot(q0, q1) < 0.0 ? -q1 : q1, k));
}
vec3 place_of(int id, int a, int b, float k) {
	return mix(texelFetch(way, ivec2(id * 2 + 1, a), 0).xyz, texelFetch(way, ivec2(id * 2 + 1, b), 0).xyz, k);
}
"

const CODE := "
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx, cull_back;
" + ALONG + "
uniform sampler2D skin : source_color, filter_linear_mipmap;
uniform float clock = 0.0;                                   // seconds since they were woken
uniform vec4 folds = vec4(0.0);                              // what they do before they march: first line and last of the one, of the other
uniform float stand = 0.0;                                   // when the other begins, all of them at once
uniform float until = 0.0;                                   // ... and ends
uniform vec3 edge : source_color = vec3(0.45, 0.60, 0.85);
uniform float lit = 0.10;
uniform float shiny = 0.35;
varying vec3 tone;
void vertex() {
	int id = int(UV2.x + 0.5);
	float along = along_it(INSTANCE_CUSTOM.x);
	float t;
	int a;
	int b;
	if (clock < until) {
		bool up = clock < stand;
		t = up ? folds.x + clamp((clock - INSTANCE_CUSTOM.z) * 20.0, 0.0, folds.y - folds.x) : min(folds.z + (clock - stand) * 20.0, folds.w);
		a = int(t);
		b = min(a + 1, int(up ? folds.y : folds.w));
	} else {
		t = fract((gone - lead) / stride + (until > 0.0 ? 0.0 : INSTANCE_CUSTOM.z)) * frames;
		int first = int(floor(INSTANCE_CUSTOM.w)) * int(frames);
		a = first + int(t) % int(frames);
		b = first + (int(t) + 1) % int(frames);
	}
	vec4 q = turn_of(id, a, b, fract(t));
	vec3 p = turned(q, VERTEX) + place_of(id, a, b, fract(t));
	p.x += INSTANCE_CUSTOM.y;
	p.z += along;
	p.y += texture(ground, vec2(along / long, fract(INSTANCE_CUSTOM.w))).r + lift;
	VERTEX = along >= 0.0 && along <= long ? p : vec3(0.0, -400.0, 0.0);
	NORMAL = turned(q, NORMAL);
	tone = COLOR.rgb;
}
void fragment() {
	vec3 c = texture(skin, UV).rgb * tone;
	ALBEDO = c;
	ROUGHNESS = 0.62;
	SPECULAR = shiny;
	float f = 1.0 - clamp(dot(NORMAL, normalize(VIEW)), 0.0, 1.0);
	EMISSION = c * edge * lit + edge * pow(f, 3.0) * lit * 0.5;
}"

## A tank's searchlight in the fog: a beam that thins out, and how it blinds
## whoever it looks at. UV2.y: 0 the beam, 1 the glare.
const BEAM := "
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
" + ALONG + "
uniform vec3 colour : source_color = vec3(1.0, 0.86, 0.62);
uniform float on = 0.0;
uniform float thick = 0.10;                                  // the fog
uniform vec3 lamp_at = vec3(0.0);                            // on the block of the gun
uniform float moving = 1.0;                                  // 0: it goes with the node it hangs on
varying float seen;
varying float glare;
varying vec3 out_;
void vertex() {
	float along = along_it(INSTANCE_CUSTOM.x);
	float t = fract((gone - lead) / stride + INSTANCE_CUSTOM.z) * frames;
	int a = int(t) % int(frames);
	int b = (a + 1) % int(frames);
	vec4 q = turn_of(2, a, b, fract(t));
	vec3 at = place_of(2, a, b, fract(t));
	vec3 by = vec3(INSTANCE_CUSTOM.y, texture(ground, vec2(along / long, fract(INSTANCE_CUSTOM.w))).r + lift, along) * moving;
	vec3 lamp = turned(q, lamp_at) + at + by;
	mat4 back = inverse(MODEL_MATRIX);
	vec3 eye = (back * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz;
	vec3 ahead = turned(q, vec3(0.0, -0.0995, 0.995));
	glare = UV2.y;
	float far = distance(eye, lamp);
	seen = on * exp(-thick * 0.55 * far) * (moving < 0.5 || (along >= 0.0 && along <= long) ? 1.0 : 0.0);
	if (glare > 0.5) {
		float at_you = max(dot(ahead, normalize(eye - lamp)), 0.0);
		vec3 right = normalize((back * vec4(INV_VIEW_MATRIX[0].xyz, 0.0)).xyz);
		vec3 up = normalize((back * vec4(INV_VIEW_MATRIX[1].xyz, 0.0)).xyz);
		VERTEX = lamp + (right * VERTEX.x + up * VERTEX.y) * (0.7 + 2.2 * at_you * at_you) + normalize(eye - lamp) * 0.25;
		seen *= 0.45 + 1.6 * pow(at_you, 4.0);
	} else {
		VERTEX = turned(q, mat3(vec3(1.0, 0.0, 0.0), vec3(0.0, 0.995, 0.0995), vec3(0.0, -0.0995, 0.995)) * VERTEX) + lamp;
	}
	out_ = normalize((MODEL_MATRIX * vec4(turned(q, NORMAL), 0.0)).xyz);
}
void fragment() {
	float k;
	if (glare > 0.5) {
		float r = length(UV - 0.5) * 2.0;
		k = pow(max(1.0 - r, 0.0), 2.6) + 1.6 * smoothstep(0.16, 0.02, r);
	} else {
		vec3 n = (VIEW_MATRIX * vec4(out_, 0.0)).xyz;
		k = pow(abs(dot(n, normalize(VIEW))), 1.6) * pow(1.0 - UV.y, 1.7) * smoothstep(0.0, 0.03, UV.y) * 0.34;
	}
	ALBEDO = colour * k * seen;
}"

var place: RunLand
var gone := 0.0
var goes := true
var music := false               ## their march is heard near them
var rows: Array = []             # {mats, real: [[rig, along, side, when]], from, way, yaw, long, clip, speed, gone, clock, wait}
var lines: Array = []            # {mat, goes, idle}: tanks that are one mesh
var tanks: Array = []            # {node, from, way, at, long, hum, round}
var rng := RandomNumberGenerator.new()
var _feet: Node3D                # where one hears them from
var _plays := false
var _loud := 0.0
var _asks := 0.0
var _beams: Array = []           # [material, what goes with it: a row of `lines` or a tank]
static var _made := {}           # what the files in assets/env/march are, loaded once


func _init(p: RunLand) -> void:
	place = p
	rng.seed = 11
	p.add_child(self)
	_feet = Node3D.new()
	add_child(_feet)
	Sfx.loop_at("march_b1", _feet, 1.0, 7.0, 80.0)


## opt: real (their own rigs), start: how far the first of them has come already,
## gap: metres between two ranks, shadow, holes: how many are missing (0 to 1),
## far: the coarse ones, endless: whoever walks out at `to` comes in again at
## `from`, lit: the light on their edges.
func column(from: Vector3, to: Vector3, files: int, ranks: int, opt := {}) -> Dictionary:
	var row := _row(from, to, ranks, opt)
	row.start = float(opt.get("start", 0.0))
	if opt.get("endless", false):
		row.round = maxf(float(row.long) + 2.0, ranks * float(row.gap))
	var men := []
	for r in ranks:
		for f in files:
			if rng.randf() < float(opt.get("holes", 0.04)):
				continue
			# (they started off on the same foot, more or less)
			men.append([float(row.start) - r * float(row.gap) + rng.randf_range(-0.06, 0.06), (f - (files - 1) * 0.5) * ABREAST + rng.randf_range(-0.05, 0.05), rng.randf_range(-0.035, 0.035), f])
	_fill(row, men, files, opt)
	return row


## Blocks of them with a tank between each two, all the way from `from` to `to`
## and on and on. opt as in column(), and files (10), ranks (4), tank: "far" (all
## of them one mesh), "real", or "" for none; lamps: they have searchlights
## (lamps()). There are so many of them that they are the coarse ones unless far
## is false.
func road(from: Vector3, to: Vector3, opt := {}) -> Dictionary:
	opt = {"far": true}.merged(opt, true)
	var files := int(opt.get("files", 10))
	var ranks := int(opt.get("ranks", 4))
	var what := String(opt.get("tank", "far"))
	var row := _row(from, to, ranks, opt)
	var each := ranks * float(row.gap) + (12.2 if what != "" else 3.0)
	var many := ceili((float(row.long) + 3.0) / each)
	row.round = many * each
	row.ranks = ceili(float(row.round) / float(row.gap))      # (there is always somebody near)
	row.start = float(row.round)
	var men := []
	for b in many:
		for r in ranks:
			for f in files:
				if rng.randf() < float(opt.get("holes", 0.02)):
					continue
				men.append([b * each + r * float(row.gap) + 1.0 + rng.randf_range(-0.05, 0.05), (f - (files - 1) * 0.5) * ABREAST + rng.randf_range(-0.04, 0.04), rng.randf_range(-0.03, 0.03), f])
	_fill(row, men, files, opt)
	if what == "far":
		var at := []
		for b in many:
			at.append([b * each + ranks * float(row.gap) + 5.6, 0.0, rng.randf(), 0])
		_line(from, to, at, {"goes": true, "round": row.round, "shadow": opt.get("shadow", false), "lamps": opt.get("lamps", false)})
	elif what == "real":
		for b in many:
			tank(from, to, b * each + ranks * float(row.gap) + 5.6, b == 0, float(row.round), opt.get("lamps", false))
	return row


## Ranks that sit folded on the ground, the first of them at `from` and all of
## them looking at `to`, until wakes(): they take their blasters off their backs
## as they get up. opt as in column().
func sleeping(from: Vector3, to: Vector3, files: int, ranks: int, opt := {}) -> Dictionary:
	var row := _row(from - (to - from).normalized() * ranks * float(opt.get("gap", DEEP)), to, ranks, opt)
	row.start = ranks * float(row.gap)
	row.sleeps = true
	var men := []
	for r in ranks:
		for f in files:
			if rng.randf() < float(opt.get("holes", 0.0)):
				continue
			men.append([float(row.start) - r * float(row.gap) + rng.randf_range(-0.04, 0.04), (f - (files - 1) * 0.5) * ABREAST + rng.randf_range(-0.03, 0.03), rng.randf() * SPREAD, f])
	_fill(row, men, files, opt)
	return row


## Something wakes them, `delay` seconds from now: the one row, or all that sleep.
func wakes(delay := 0.0, only = null) -> void:
	for row: Dictionary in rows:
		if row.sleeps and row.wait == INF and (only == null or is_same(only, row)):
			row.wait = delay


## A loose group that jogs from `from` to `to`, none of them in step with the
## others. opt as in column(), and wide: metres from side to side (3), deep:
## from the first to the last (n * 0.9), again: seconds until the next group
## comes the same way (0: never).
func runners(from: Vector3, to: Vector3, n: int, opt := {}) -> Dictionary:
	var row := _row(from, to, n, opt)
	row.clip = "run"
	row.speed = RUNS
	row.start = float(opt.get("start", 0.0))
	var wide := float(opt.get("wide", 3.0))
	var deep := float(opt.get("deep", n * 0.9))
	row.gap = deep / maxf(n - 1, 1)
	if opt.has("again"):
		row.round = maxf(float(row.long) + deep + 2.0, float(opt.again) * RUNS)
	var men := []
	for i in n:
		# (left, right, left, so that nobody runs into anybody)
		var side := (0.22 + 0.28 * rng.randf()) * (1.0 if i % 2 == 0 else -1.0) + rng.randf_range(-0.10, 0.10)
		men.append([float(row.start) - i * float(row.gap) + rng.randf_range(-0.2, 0.2), side * wide, rng.randf(), i])
	row.sides = men.map(func(m: Array) -> float: return m[1])
	_fill(row, men, n, opt)
	var feet := Node3D.new()
	add_child(feet)
	row.feet = feet
	Sfx.loop_at("march_run", feet, -2.0, 6.0, 50.0)
	return row


## What it is drawn with, for RunPart.later() of a part that has it come later on.
static func looks() -> Array:
	var beam := CineKit.shader_mat(BEAM, {})
	return [[CineKit.shader_mat(CODE, {}), true, true], [beam, true, false], [beam, false, false]]


func _row(from: Vector3, to: Vector3, ranks: int, opt: Dictionary) -> Dictionary:
	var d := (to - from) * Vector3(1, 0, 1)
	var way := d.normalized()
	var row := {"from": from, "way": way, "yaw": atan2(way.x, way.z), "long": d.length(), "mats": [], "real": [], "start": 0.0, "ranks": ranks,
		"gap": float(opt.get("gap", DEEP)), "clip": "across", "speed": SPEED, "gone": 0.0, "round": 0.0, "sleeps": false, "wait": INF, "clock": 0.0, "sides": []}
	rows.append(row)
	return row


## men: [how far along, how far to the side, how far out of step (or how late it
## wakes), its file]
func _fill(row: Dictionary, men: Array, files: int, opt: Dictionary) -> void:
	if opt.get("real", false):
		for m: Array in men:
			_one(row, m)
		return
	var kind := "b1_far" if opt.get("far", false) else "b1"
	var data := []
	for m: Array in men:
		data.append(Color(m[0], m[1], m[2], CARRY[row.clip] + (float(m[3]) + 0.5) / files))
	var mat := _draws(kind, "b1", data, row, _heights(row, files), files * 1.0 + 1.0, opt)
	row.mats.append(mat)
	var about := _res(kind)
	mat.set_shader_parameter("stride", float(about.get_meta("run" if row.clip == "run" else "stride")))
	if row.sleeps:
		var clips: Dictionary = about.get_meta("clips")
		var up: Array = clips.wake
		var off: Array = clips.off
		mat.set_shader_parameter("folds", Vector4(up[0], up[0] + up[1] - 1, off[0], off[0] + off[1] - 1))
		mat.set_shader_parameter("stand", _stand(row))
		mat.set_shader_parameter("until", _until(row))
		mat.set_shader_parameter("lead", _lead(row))


static func _res(called: String, from := MESH) -> Resource:
	var path := from % called
	if not _made.has(path):
		_made[path] = load(path)
	return _made[path]


## One mesh drawn for each of `data` along a row. Returns its material.
func _draws(kind: String, called: String, data: Array, row: Dictionary, ground: Texture2D, half: float, opt: Dictionary) -> ShaderMaterial:
	var mat := CineKit.shader_mat(CODE, {"way": _res(called, WAY), "skin": _res(called, SKIN), "ground": ground, "long": row.long, "endless": row.round, "lit": float(opt.get("lit", 0.10))})
	_many(kind, data, row, half, mat, opt)
	return mat


func _many(kind: String, data: Array, row: Dictionary, half: float, mat: ShaderMaterial, opt: Dictionary) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.use_colors = true
	mm.mesh = _beam_mesh() if kind == "" else _res(kind)
	mm.instance_count = data.size()
	var tint: Color = opt.get("tint", Color.WHITE)
	for i in data.size():
		mm.set_instance_transform(i, Transform3D.IDENTITY)
		mm.set_instance_custom_data(i, data[i])
		var k := rng.randf_range(0.75, 1.0)
		mm.set_instance_color(i, Color(k, k * rng.randf_range(0.94, 1.0), k * rng.randf_range(0.86, 0.96)) * tint)
	var n := MultiMeshInstance3D.new()
	n.multimesh = mm
	n.material_override = mat
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if opt.get("shadow", false) else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.position = Vector3((row.from as Vector3).x, 0, (row.from as Vector3).z)
	n.rotation.y = row.yaw
	n.custom_aabb = AABB(Vector3(-half, -8, -2), Vector3(half * 2.0, 24, float(row.long) + 4.0))
	add_child(n)


func _side(row: Dictionary) -> Vector3:
	return Vector3((row.way as Vector3).z, 0, -(row.way as Vector3).x)


## The ground under every file of a column, all the way along.
func _heights(row: Dictionary, files: int) -> ImageTexture:
	var n := clampi(int(float(row.long) / 0.5), 8, 512)
	var img := Image.create_empty(n, files, false, Image.FORMAT_RF)
	var side := _side(row)
	var sides: Array = row.sides
	for i in n:
		for f in files:
			var p: Vector3 = (row.from as Vector3) + (row.way as Vector3) * (float(row.long) * (i + 0.5) / n) + side * (float(sides[f]) if not sides.is_empty() else (f - (files - 1) * 0.5) * ABREAST)
			img.set_pixel(i, f, Color(_under(p, row.way), 0, 0))
	return ImageTexture.create_from_image(img)


## What it stands on with one foot ahead and one behind.
func _under(p: Vector3, way: Vector3) -> float:
	return (place.top(p.x, p.z) * 2.0 + place.top(p.x + way.x * 0.3, p.z + way.z * 0.3) + place.top(p.x - way.x * 0.3, p.z - way.z * 0.3)) * 0.25


func _one(row: Dictionary, m: Array) -> void:
	var r := RunMarcher.made()
	RidgeTrenchDroid._seen_at_night(r)
	RunDroid.dull(r)
	add_child(r)
	r.on = place.top
	r.rotation.y = row.yaw
	r.scale = Vector3.ONE * rng.randf_range(0.99, 1.01)
	row.real.append([r, m[0], m[1], m[2], row.clip])


# ================================================================ tanks

## One tank of its own. round: once it has gone so far it begins again. lamp: it
## has a searchlight (lamps()).
func tank(from: Vector3, to: Vector3, start := 0.0, hum := true, round := 0.0, lamp := false) -> Node3D:
	var d := (to - from) * Vector3(1, 0, 1)
	var n := EnvProps.scene_part(TANK, "aat")
	EnvProps.tint(n, TIN)
	add_child(n)
	# (its nose is towards +z)
	n.rotation.y = atan2(d.x, d.z)
	var e := {"node": n, "from": from, "way": d.normalized(), "at": start, "long": d.length(), "t": rng.randf() * 9.0, "round": round, "turret": n.find_child("Turret", true, false), "gun": n.find_child("Gun", true, false)}
	tanks.append(e)
	if hum:
		Sfx.loop_at("tank_hover", n, -4.0, 7.0, 60.0)
	if lamp:
		var m := MeshInstance3D.new()
		var mat := _beam({"moving": 0.0, "long": 1.0})
		m.mesh = _beam_mesh()
		m.material_override = mat
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.add_child(m)
		_beams.append([mat, e])
		var box := MeshInstance3D.new()
		box.mesh = lamp_box()
		box.material_override = (e.turret as MeshInstance3D).get_active_material(0)
		box.position = LAMP
		(e.gun as Node3D).add_child(box)
	return n


## A row of n tanks that wait side by side from `from` to `to`, their noses
## towards `face`: one mesh for all of them, their turrets looking about.
## opt: shadow, lamps.
func tanks_wait(from: Vector3, to: Vector3, n: int, face: Vector3, opt := {}) -> void:
	var way := (face * Vector3(1, 0, 1)).normalized()
	var side := Vector3(way.z, 0, -way.x)
	var at := []
	var back := INF
	for i in n:
		var p := from.lerp(to, float(i) / maxi(n - 1, 1)) - from
		back = minf(back, p.dot(way))
	for i in n:
		var p := from.lerp(to, float(i) / maxi(n - 1, 1)) - from
		at.append([p.dot(way) - back + 4.0 + rng.randf_range(-0.6, 0.6), p.dot(side), rng.randf(), i])
	var begins := from + way * (back - 4.0)
	_line(begins, begins + way * maxf(12.0, float(at.map(func(m: Array) -> float: return m[0]).max()) + 8.0), at, opt.merged({"goes": false}))


func _line(from: Vector3, to: Vector3, at: Array, opt: Dictionary) -> void:
	var d := (to - from) * Vector3(1, 0, 1)
	var way := d.normalized()
	var row := {"from": from, "way": way, "yaw": atan2(way.x, way.z), "long": d.length(), "round": float(opt.get("round", 0.0)), "sides": at.map(func(m: Array) -> float: return m[1])}
	var n := at.size() if float(opt.get("round", 0.0)) == 0.0 else 1
	var data := at.map(func(m: Array) -> Color: return Color(m[0], m[1], m[2], ((float(m[3]) if n > 1 else 0.0) + 0.5) / n))
	var half := 4.0
	for s: float in row.sides:
		half = maxf(half, absf(s) + 4.0)
	var mat := _draws("aat", "aat", data, row, _heights(row, n), half, opt.merged({"tint": TIN}))
	mat.set_shader_parameter("stride", float((_res("aat") as Mesh).get_meta("round")))
	mat.set_shader_parameter("lift", FLOATS)
	mat.set_shader_parameter("shiny", 0.3)
	var line := {"mat": mat, "goes": opt.goes, "idle": 0.0}
	lines.append(line)
	if opt.get("lamps", false):
		var beam := _beam({"long": row.long, "endless": row.round, "ground": mat.get_shader_parameter("ground"), "lift": FLOATS})
		_many("", data, row, half, beam, opt.merged({"shadow": false}, true))
		_beams.append([beam, line])


## All the searchlights there are (opt lamps), from 0 to 1.
func lamps(on: float) -> void:
	for e: Array in _beams:
		(e[0] as ShaderMaterial).set_shader_parameter("on", on)


func _beam(what: Dictionary) -> ShaderMaterial:
	return CineKit.shader_mat(BEAM, {"way": _res("aat", WAY), "lamp_at": LAMP, "stride": float((_res("aat") as Mesh).get_meta("round"))}.merged(what))


## A cone that opens ahead of the lamp, and a square for its glare.
static func _beam_mesh() -> ArrayMesh:
	if not _made.has("beam"):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var ring := func(i: int, at: float) -> void:
			var a := TAU * i / 20.0
			st.set_normal(Vector3(cos(a), sin(a), 0))
			st.set_uv(Vector2(i / 20.0, at))
			st.set_uv2(Vector2.ZERO)
			st.add_vertex(Vector3(cos(a), sin(a), 0) * lerpf(0.07, 2.1, at) + Vector3(0, 0, at * 15.0))
		for j in 6:
			for i in 20:
				for c: Array in [[0, 0], [1, 0], [1, 1], [0, 0], [1, 1], [0, 1]]:
					ring.call(i + int(c[0]), pow((j + float(c[1])) / 6.0, 1.6))
		for c: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]:
			st.set_normal(Vector3.BACK)
			st.set_uv(c)
			st.set_uv2(Vector2(0, 1))
			st.add_vertex(Vector3(c.x - 0.5, c.y - 0.5, 0))
		_made["beam"] = st.commit()
	return _made["beam"]


## The searchlight itself: a drum with a rim and dark glass in a fork on a foot,
## painted out of the tank's own sheet. Its middle is the lamp.
static func lamp_box() -> ArrayMesh:
	if _made.has("lamp"):
		return _made["lamp"]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ochre := Rect2(0.64, 0.26, 0.12, 0.10)
	var dark := Rect2(0.13, 0.02, 0.20, 0.05)
	var tilt := Basis(Quaternion(Vector3.BACK, LAMP_WAY))
	_lathe(st, tilt, [Vector2(0.0, -0.170), Vector2(0.060, -0.165), Vector2(0.115, -0.120), Vector2(0.140, -0.040), Vector2(0.145, 0.050)], ochre)
	_lathe(st, tilt, [Vector2(0.145, 0.050), Vector2(0.166, 0.054), Vector2(0.166, 0.096), Vector2(0.142, 0.096), Vector2(0.134, 0.060)], dark)
	_lathe(st, tilt, [Vector2(0.134, 0.060), Vector2(0.080, 0.074), Vector2(0.0, 0.080)], Rect2(0.55, 0.05, 0.02, 0.02))
	_lathe(st, Basis(Vector3.RIGHT, -PI * 0.5), [Vector2(0.100, -0.200), Vector2(0.100, -0.176), Vector2(0.048, -0.166), Vector2(0.048, -0.160)], dark)
	# the fork: half a ring from one side of the drum to the other
	var steps := 8
	for i in steps:
		for side: Array in [[0.172, 0.172, -0.026, 0.026], [0.186, 0.186, 0.026, -0.026], [0.172, 0.186, 0.026, 0.026], [0.186, 0.172, -0.026, -0.026]]:
			var p := []
			for c: Array in [[i, 0], [i + 1, 0], [i + 1, 1], [i, 1]]:
				var a := PI + PI * float(c[0]) / steps
				p.append(Vector3(cos(a), sin(a), 0) * float(side[int(c[1])]) + Vector3(0, 0, float(side[2 + int(c[1])])))
			_face(st, p, dark, float(i) / steps, float(i + 1) / steps)
	_made["lamp"] = st.commit()
	return _made["lamp"]


## A shape turned around the z of `b`: each point is [how far out, how far along].
static func _lathe(st: SurfaceTool, b: Basis, line: Array, paint: Rect2) -> void:
	var n := 14
	for j in line.size() - 1:
		for i in n:
			var p := []
			for c: Array in [[i, j], [i + 1, j], [i + 1, j + 1], [i, j + 1]]:
				var a := TAU * float(c[0]) / n
				var q: Vector2 = line[int(c[1])]
				p.append(b * Vector3(cos(a) * q.x, sin(a) * q.x, q.y))
			_face(st, p, paint, float(i) / n, float(i + 1) / n)


## Four corners (the last two may be one), seen from the side they go round to the right.
static func _face(st: SurfaceTool, p: Array, paint: Rect2, u0: float, u1: float) -> void:
	var n: Vector3 = (p[2] - p[0]).cross(p[3] - p[1]).normalized()
	var uv := [Vector2(u0, 0), Vector2(u1, 0), Vector2(u1, 1), Vector2(u0, 1)]
	for t: Array in [[0, 2, 1], [0, 3, 2]]:
		if (p[t[0]] as Vector3).distance_to(p[t[1]]) < 0.0001 or (p[t[1]] as Vector3).distance_to(p[t[2]]) < 0.0001 or (p[t[2]] as Vector3).distance_to(p[t[0]]) < 0.0001:
			continue
		for i: int in t:
			st.set_normal(n)
			st.set_uv(paint.position + paint.size * (uv[i] as Vector2))
			st.add_vertex(p[i])


# ================================================================ time

func _about(row: Dictionary) -> Dictionary:
	return (_res("b1") as Mesh).get_meta("clips")


## When all heads turn, seconds after they were woken; when they are in step.
func _stand(row: Dictionary) -> float:
	return float(_about(row).wake[2]) + SPREAD + STANDS


func _until(row: Dictionary) -> float:
	return _stand(row) + float(_about(row).off[2])


## Metres they have come by then.
func _lead(row: Dictionary) -> float:
	var a: PackedFloat32Array = (_res("b1") as Mesh).get_meta("went").off
	return a[a.size() - 1]


func _went(row: Dictionary) -> float:
	var t := float(row.clock) - _stand(row)
	var secs := float(_about(row).off[2])
	if t >= secs:
		return _lead(row) + (t - secs) * SPEED
	var a: PackedFloat32Array = (_res("b1") as Mesh).get_meta("went").off
	var f := clampf(t / secs, 0.0, 1.0) * (a.size() - 1)
	return lerpf(a[int(f)], a[mini(int(f) + 1, a.size() - 1)], f - int(f))


## Their march comes up as they come near and goes when they have gone by.
func _marches(dt: float, ear: Vector3) -> void:
	_asks -= dt
	if _asks > 0.0:
		return
	_asks = 0.4
	var q := nearest(ear)
	var d := q.distance_to(ear) if q != Vector3.INF else INF
	var db := lerpf(MARCH_DB.x, MARCH_DB.y, smoothstep(5.0, HEARD, d))
	if d < HEARD and not _plays:
		_plays = true
		_loud = db
		Sfx.music(MARCH, db, 3.0)
	elif d > HEARD + 7.0 and _plays:
		hush()
	elif _plays and absf(db - _loud) > 0.8:
		_loud = db
		Sfx.music_level(db, 1.6)


func hush() -> void:
	if _plays:
		_plays = false
		Sfx.let_go(5.0)
		Sfx.music("")


func _exit_tree() -> void:
	hush()


## ear: where whoever hears them is.
func tick(dt: float, ear := Vector3.INF) -> void:
	if music and ear != Vector3.INF:
		_marches(dt, ear)
	elif _plays:
		hush()
	if ear != Vector3.INF:
		var by := nearest(ear)
		if by != Vector3.INF:
			_feet.position = by
	if goes:
		gone += SPEED * dt
	for row: Dictionary in rows:
		if row.sleeps:
			_wakes_up(row, dt)
		elif row.speed == SPEED:
			row.gone = gone
		elif goes:
			row.gone += float(row.speed) * dt
		for m: ShaderMaterial in row.mats:
			m.set_shader_parameter("gone", row.gone)
			if row.sleeps:
				m.set_shader_parameter("clock", row.clock)
		for e: Array in row.real:
			_moves(row, e)
		if row.has("feet"):
			var at := float(row.start) + float(row.gone) - float(row.gap) * (int(row.ranks) - 1) * 0.5
			at = fposmod(at, float(row.round)) if float(row.round) > 0.0 else at
			(row.feet as Node3D).position = (row.from as Vector3) + (row.way as Vector3) * at
			(row.feet as Node3D).visible = at > -2.0 and at < float(row.long) + 2.0
	for e: Dictionary in lines:
		# (the ones that wait float up and down all the same)
		e.idle += dt
		_onwards(e.mat, e)
	for e: Dictionary in tanks:
		_floats(e, dt)
	for e: Array in _beams:
		_onwards(e[0], e[1])


func _onwards(mat: ShaderMaterial, e: Dictionary) -> void:
	if e.has("node"):                 # (its beam hangs on it: only the turret goes round)
		mat.set_shader_parameter("lead", -float(e.t) * SPEED)
	else:
		mat.set_shader_parameter("gone" if e.goes else "lead", gone if e.goes else -float(e.idle) * SPEED)


func _wakes_up(row: Dictionary, dt: float) -> void:
	if row.wait == INF:
		return
	if float(row.wait) >= 0.0:
		row.wait = float(row.wait) - dt
		if float(row.wait) >= 0.0:
			return
		var mid := (row.from as Vector3) + (row.way as Vector3) * (float(row.start) - (int(row.ranks) - 1) * float(row.gap) * 0.5)
		Sfx.play_from("march_wake", place, mid + Vector3.UP, 2.0, 0.0, 1.0, 9.0)
	row.clock = float(row.clock) + dt
	row.gone = _went(row)


func _moves(row: Dictionary, e: Array) -> void:
	var r: RunMarcher = e[0]
	var along := float(e[1]) + float(row.gone)
	if float(row.round) > 0.0:
		along = fposmod(along, float(row.round))
	r.visible = along > 0.0 and along < float(row.long)
	if not r.visible:
		return
	var p: Vector3 = (row.from as Vector3) + (row.way as Vector3) * along + _side(row) * float(e[2])
	r.position = Vector3(p.x, _under(p, row.way), p.z)
	if row.sleeps and float(row.clock) < _until(row):
		var t := float(row.clock)
		if t < _stand(row):
			r.at("wake", clampf(t - float(e[3]), 0.0, float(_about(row).wake[2])))
		else:
			r.at("off", t - _stand(row))
		return
	var stride := RUNS * float(_about(row).run[2]) if row.clip == "run" else SPEED * float(_about(row).across[2])
	var u := fposmod((float(row.gone) - _lead(row)) / stride, 1.0) if row.sleeps else fposmod(float(row.gone) / stride + float(e[3]), 1.0)
	r.at(e[4], u * float(_about(row)[e[4]][2]))


func _floats(e: Dictionary, dt: float) -> void:
	e.t += dt
	e.at = float(e.at) + (SPEED * dt if goes else 0.0)
	if float(e.round) > 0.0 and float(e.at) > float(e.round):
		e.at = float(e.at) - float(e.round)
	var n: Node3D = e.node
	var way: Vector3 = e.way
	var p: Vector3 = (e.from as Vector3) + way * float(e.at)
	var y := (place.top(p.x, p.z) + place.top(p.x + way.x * 2.0, p.z + way.z * 2.0)) * 0.5
	n.position = Vector3(p.x, lerpf(n.position.y, y + FLOATS + 0.05 * sin(float(e.t) * 1.3), 1.0 if n.position.y == 0.0 else 1.0 - exp(-2.0 * dt)), p.z)
	n.rotation.x = 0.012 * sin(float(e.t) * 0.9)
	n.rotation.z = 0.014 * sin(float(e.t) * 0.7 + 1.0)
	n.visible = float(e.at) < float(e.long)
	# (its turret looks about, as those of the others do)
	var round_ := float((_res("aat") as Mesh).get_meta("round")) / SPEED
	(e.turret as Node3D).rotation.y = 0.30 * sin(TAU * float(e.t) / round_)
	(e.gun as Node3D).rotation.x = 0.03 * sin(2.0 * TAU * float(e.t) / round_)


## The nearest of a column to there, for whoever listens.
func nearest(p: Vector3) -> Vector3:
	var best := Vector3.INF
	for row: Dictionary in rows:
		if row.has("feet") or row.sleeps and float(row.clock) < _until(row):
			continue
		var first := float(row.start) + float(row.gone)
		var a := 0.0
		var b := float(row.long)
		if float(row.round) == 0.0:
			a = clampf(first - (int(row.ranks) - 1) * float(row.gap), 0.0, float(row.long))
			b = clampf(first, 0.0, float(row.long))
		if b <= a:
			continue
		var q := Geometry3D.get_closest_point_to_segment(p, (row.from as Vector3) + (row.way as Vector3) * a, (row.from as Vector3) + (row.way as Vector3) * b)
		if best == Vector3.INF or q.distance_to(p) < best.distance_to(p):
			best = q
	return best
