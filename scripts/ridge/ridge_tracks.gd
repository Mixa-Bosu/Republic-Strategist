class_name RidgeTracks
extends RefCounted
## Two men are missing from Hole Four. Their line was taken up, so they went to
## say it themselves: their boot prints lead off towards the trench, and they lie
## where the droids caught up with them, Bump first and Snag a few steps on.
## Nobody sends you there. Within a few paces your helmet picks up Snag's call,
## which is still going out, and its lamp blinks at his wrist.
##
##   var t := RidgeTracks.new(part, ["bump"])     whom you have found already
##   t.lie()                they fall, and lie there (a frame or two)
##   t.tick(dt)
##   t.near()               who is there to check on, or ""
##   await t.check("snag")  the scene

const SEEN := 2.3                ## metres: near enough to see to him
const PACES := 7.6               ## as far as a helmet's comms go in this (RidgeSoup)
const CALLS := 2.9               ## seconds from one call to the next
const STRIDE := 0.98             ## metres: they ran
const APART := 0.11              # how far a boot is off the line he runs along
const LEANS := {"bump": 1.0, "snag": -1.0}      # (Ragdoll.leans: they lie the same way every time)
const LAMP := Color("ff9a33")
const SOLE := Vector2(0.17, 0.37)       # metres: a print, with what the mud was pushed up round it

## A boot print with water standing in it.
const PRINT := "
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back;
uniform sampler2D mud : source_color, repeat_enable, filter_linear_mipmap;
uniform vec3 sky = vec3(0.20, 0.265, 0.35);      // what the water mirrors: the pale fog overhead
varying vec3 wp;
varying vec3 way;
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	way = vec3(COLOR.r * 2.0 - 1.0, 0.0, COLOR.g * 2.0 - 1.0);
}
float box(vec2 p, vec2 b, float r) {
	vec2 q = abs(p) - b + r;
	return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
}
float sole(vec2 p) {
	p.x += 0.006 * sin(p.y * 16.0);
	return min(box(p - vec2(0.0, -0.100), vec2(0.036, 0.046), 0.032), box(p - vec2(0.0, 0.052), vec2(0.049 - 0.010 * smoothstep(0.02, -0.06, p.y), 0.098), 0.044));
}
void fragment() {
	vec2 p = (UV - 0.5) * vec2(0.17, 0.37);
	float n = dot(texture(mud, wp.xz * 2.3).rgb, vec3(0.333));
	float d = sole(p) + (n - 0.22) * 0.030;
	vec2 e = vec2(0.004, 0.0);
	vec2 g = vec2(sole(p + e.xy) - sole(p - e.xy), sole(p + e.yx) - sole(p - e.yx));
	g /= max(length(g), 0.0001);
	float in_it = smoothstep(0.003, -0.004, d);
	float wall = smoothstep(-0.020, -0.004, d) * smoothstep(0.007, 0.0, d);
	float rim = smoothstep(0.0, 0.006, d) * smoothstep(0.034, 0.008, d);
	// (the wall of it leans in, what was pushed up leans out)
	vec3 side = vec3(-way.z, 0.0, way.x);
	vec3 out_ = side * g.x + way * g.y;
	vec3 up = normalize(vec3(0.0, 1.0, 0.0) + out_ * (rim * (d > 0.014 ? 0.55 : -0.5) - wall * 1.1));
	NORMAL = normalize((VIEW_MATRIX * vec4(up, 0.0)).xyz);
	vec3 c = texture(mud, wp.xz * 0.35).rgb * vec3(0.62, 0.56, 0.50);
	ALBEDO = c * mix(0.95, 0.30, in_it);
	ROUGHNESS = mix(0.80, 0.10, in_it);
	SPECULAR = mix(0.25, 0.55, in_it);
	float still = smoothstep(-0.004, -0.012, d);
	EMISSION = sky * still * (0.16 + 0.95 * pow(1.0 - clamp(dot((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz, VIEW), 0.0, 1.0), 1.6));
	ALPHA = clamp(in_it * 0.94 + rim * 0.75, 0.0, 1.0) * COLOR.b;
}
"

var part: RidgeWire
var place: Node3D
var found: Array = []
var men := {}                    ## "bump" -> RidgeFallen
var _lamp: StandardMaterial3D
var _shine: OmniLight3D
var _next := 0.6
var _lit := 0.0
var _calling := true


func _init(p: RidgeWire, seen := []) -> void:
	part = p
	place = p.place
	found = seen.duplicate()
	_calling = not found.has("snag")
	var to: Array = place.TRACKS
	var n := to.size()
	_put("bump", to[n - 2], (to[n - 2] - to[n - 3]).angle() + 0.25)
	_put("snag", to[n - 1], (to[n - 1] - to[n - 2]).angle() - 0.12)
	_prints()
	# (Snag took his rifle along)
	var his: Array = place.rifles["four"]
	if his.size() > 1:
		(his[1] as Node3D).visible = false


func _put(who: String, at: Vector2, way: float) -> void:
	var f := RidgeFallen.new(place, who, "loco/run_forward", 0.31 if who == "snag" else 0.64)
	f.rig.global_transform = Transform3D(Basis(Vector3.UP, PI * 0.5 - way), Vector3(at.x, place.lie(at.x, at.y), at.y))
	men[who] = f


## Shot in the back as they ran.
func lie() -> void:
	for who: String in men:
		var f: RidgeFallen = men[who]
		var on := f.rig.global_basis.z.normalized()
		var rag := f.drops(func(p: Vector2) -> float: return place.lie(p.x, p.y), on * (2.6 if who == "snag" else 1.9))
		rag.leans = LEANS[who]
		while rag._seen < 2:
			await part.get_tree().process_frame
		rag.hurry()
		if who == "snag":
			# (still on his way: one arm out ahead of him, the one with the call on it)
			var s := rag.point("sl")
			for i in 20:
				var w := rag.point("wl")
				var to := s + on * 0.50 + on.cross(Vector3.UP) * -0.14
				rag.holds("wl", w.lerp(Vector3(to.x, place.lie(to.x, to.z) + 0.05, to.z), (i + 1) / 20.0))
				rag.hurry(0.05)
			rag.lets()
			rag.hurry()
		var r := f.rig
		place._mired(r, place.lie(r.bone_pos("chest").x, r.bone_pos("chest").z), 0.13, 0.42)
	_rifle()
	_wrist()


func _on_ground(x: float, z: float) -> Vector3:
	return Vector3(x, place.lie(x, z), z)


## His rifle, on its side in the mud where it slid out of his hand.
func _rifle() -> void:
	var g := Guns.model("dc15a")
	if g == null:
		return
	var r: TrooperRig = men.snag.rig
	var on := (r.bone_pos("chest") - r.bone_pos("pelvis")) * Vector3(1, 0, 1)
	on = on.normalized()
	var side := on.cross(Vector3.UP)
	var at := r.bone_pos("head") * Vector3(1, 0, 1) + on * 0.22 + side * 0.66
	place.add_child(g)
	var z := on.rotated(Vector3.UP, -0.22)
	var a := _on_ground(at.x, at.z)
	var ahead := _on_ground(at.x + z.x * 0.4, at.z + z.z * 0.4)
	var behind := _on_ground(at.x - z.x * 0.3, at.z - z.z * 0.3)
	z = (ahead - behind).normalized()
	var x := Vector3.UP
	x = (x - z * x.dot(z)).normalized()
	g.global_transform = Transform3D(Basis(x, z.cross(x), z), a + Vector3.UP * 0.032)


## The lamp of the call that is still going out, on his left wrist.
func _wrist() -> void:
	var r: TrooperRig = men.snag.rig
	var a := r.bone_pos("l_fore")
	var b := r.bone_pos("l_hand")
	var along := (b - a).normalized()
	var up := (Vector3.UP - along * Vector3.UP.dot(along)).normalized()
	var n := Node3D.new()
	place.add_child(n)
	n.global_transform = Transform3D(Basis(up.cross(along), up, along), a.lerp(b, 0.74) + up * 0.050)
	VetKit.lathe(n, [[0.0, 0.0], [0.0105, 0.0], [0.0105, 0.004], [0.0082, 0.0055], [0.0, 0.0055]], VetKit.worn(Color("3a4048"), 0.4, 0.5, 0.5, 0.5, 0.0), Vector3.ZERO, 16)
	_lamp = StandardMaterial3D.new()
	_lamp.albedo_color = Color("7a4a16")
	_lamp.roughness = 0.25
	_lamp.emission_enabled = true
	_lamp.emission = LAMP
	_lamp.emission_energy_multiplier = 0.0
	VetKit.lathe(n, [[0.0080, 0.005], [0.0074, 0.0085], [0.0045, 0.0108], [0.0, 0.0116]], _lamp, Vector3.ZERO, 16)
	_shine = OmniLight3D.new()
	_shine.light_color = LAMP
	_shine.light_energy = 0.0
	_shine.omni_range = 1.5
	_shine.omni_attenuation = 1.4
	_shine.shadow_enabled = false
	place.add_child(_shine)
	_shine.global_position = n.global_position + up * 0.10


## The prints from the hole's bags to where each of them lies, two men's side by side.
func _prints() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var r := RandomNumberGenerator.new()
	r.seed = 3829
	var to := PackedVector2Array(place.TRACKS)
	for man in 2:
		var line := to if man == 1 else to.slice(0, to.size() - 1)
		var long := CrewPaths.length(line)
		var at := 0.2 + 0.45 * man
		var foot := 1.0
		while at < long - 0.35:
			var p := CrewPaths.at(line, at)
			var on := (CrewPaths.at(line, minf(at + 0.5, long)) - CrewPaths.at(line, maxf(at - 0.5, 0.0))).normalized()
			var right := Vector2(-on.y, on.x)
			# (Bump keeps getting in the other one's way)
			var aside := (-0.36 if man == 0 else 0.30) + (0.22 * sin(at * 0.9) if man == 0 else 0.06 * sin(at * 0.6 + 1.0))
			_print(st, p + right * (aside + foot * APART) + Vector2(r.randf_range(-0.04, 0.04), r.randf_range(-0.04, 0.04)), on.rotated(foot * 0.10 + r.randf_range(-0.09, 0.09)), foot, r.randf_range(0.72, 1.0))
			foot = -foot
			at += STRIDE + r.randf_range(-0.10, 0.12)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = CineKit.shader_mat(PRINT, {"mud": load("res://assets/ground/brown_mud_02_albedo.jpg")})
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	place.add_child(mi)


func _print(st: SurfaceTool, p: Vector2, on: Vector2, foot: float, much: float) -> void:
	const U := 3
	const V := 5
	var right := Vector2(-on.y, on.x)
	var pts := []
	for v in V:
		for u in U:
			var q := p + right * (u / (U - 1.0) - 0.5) * SOLE.x + on * (v / (V - 1.0) - 0.5) * SOLE.y
			pts.append([_on_ground(q.x, q.y) + Vector3.UP * 0.014, Vector2(u / (U - 1.0) if foot > 0.0 else 1.0 - u / (U - 1.0), v / (V - 1.0))])
	for v in V - 1:
		for u in U - 1:
			var i := v * U + u
			for k: int in [i, i + U, i + 1, i + 1, i + U, i + U + 1]:
				st.set_color(Color(on.x * 0.5 + 0.5, on.y * 0.5 + 0.5, much))
				st.set_uv(pts[k][1])
				st.set_normal(Vector3.UP)
				st.add_vertex(pts[k][0])


# ================================================================ every frame

func tick(dt: float) -> void:
	if _lamp == null:
		return
	_next -= dt
	if _next <= 0.0 and _calling:
		_next = CALLS
		_lit = 1.0
		var d := place_of("snag").distance_to((part.rigs["rook"] as Node3D).global_position)
		if d < PACES:
			Sfx.play("call_out", lerpf(-13.0, -30.0, d / PACES), 0.0, 0.86)
	_lit = maxf(0.0, _lit - dt / 0.85)
	var k := smoothstep(0.0, 0.35, _lit) * (1.0 if _calling else 0.0)
	_lamp.emission_energy_multiplier = 0.05 + 2.4 * k
	_shine.light_energy = 0.55 * k


func place_of(who: String) -> Vector3:
	return (men[who].rig as TrooperRig).bone_pos("chest")


func near() -> String:
	for who: String in men:
		if not found.has(who) and part._far(place_of(who)) < SEEN:
			return who
	return ""


# ================================================================ he sees to him

## Rook goes down on a knee on his left, looks for a pulse, and there is none.
func check(who: String) -> void:
	var f: RidgeFallen = men[who]
	var r := f.rig
	var rag := f.rag
	var hips := r.bone_pos("pelvis")
	var chest := r.bone_pos("chest")
	var on := ((chest - hips) * Vector3(1, 0, 1)).normalized()
	var side := Vector3.UP.cross(on)
	var at := chest + on * 0.12 + side * 0.75
	await part._cut_to(at, atan2(-side.x, -side.z))
	var acts := part.acts
	part._is_down()
	acts.bow(24.0, 0.01)
	acts.look(r.bone_pos("head"))
	_bows_his_head(1.0, 0.01)
	acts.hand("l", _own_knee.bind("l"), 0.01)
	acts.hand("r", _own_knee.bind("r"), 0.01)
	var y := place.lie(chest.x, chest.z) as float
	part.look_from(Vector3(chest.x, y + 0.66, chest.z) + on * 1.95 - side * 1.10, Vector3(chest.x, y + 0.54, chest.z) + side * 0.34 - on * 0.05, 42.0, 0.01)
	part.closes_in(0.10)
	part.hud.fade_in(0.7)
	await part._secs(1.1)
	# He shakes him by the shoulder.
	acts.hand("r", func() -> Array: return [rag.point("ch").lerp(rag.point("sl"), 0.62) + Vector3.UP * 0.125, (-side * 0.85 + on * 0.45 + Vector3.DOWN * 0.15).normalized(), (Vector3.DOWN - side * 0.2).normalized(), Vector3(-0.7, -0.3, -0.4), 0.3], 0.8, Vector3.UP * 0.06)
	await part._secs(1.0)
	var was := rag.point("sl")
	Sfx.play_from("armour_move", place, was, -12.0, 0.1, 0.95)
	var t := 0.0
	while t < 0.90:
		t += await part.ticked
		rag.holds("sl", was + (Vector3.UP * 0.035 - side * 0.030) * (0.5 - 0.5 * cos(minf(t / 0.90, 1.0) * TAU * 2.0)))
	rag.lets()
	await part._secs(0.6)
	# Two fingers at his neck, under the rim of his helmet.
	acts.hand("l", func() -> Array:
		var neck := r.bone_pos("head").lerp(r.bone_pos("chest"), 0.24)
		return [neck + side * 0.120 + Vector3.UP * 0.050 - on * 0.01, (-side * 0.80 + Vector3.DOWN * 0.50).normalized(), (Vector3.DOWN * 0.75 - side * 0.45 - on * 0.35).normalized(), Vector3(0.75, -0.45, -0.3), 0.22], 0.9, Vector3.UP * 0.07)
	await part._secs(3.1)
	var done := [false]
	var lines := [["rook", "Sorry, Bump."]] if who == "bump" else [["rook", "You did see something, Snag."], 1.0, ["rook", "And nobody could ring in."]]
	part.talk(lines + [0.8], func() -> void: done[0] = true)
	while not done[0]:
		await part.ticked
	if who == "snag":
		# It has been calling all this time.
		var lamp := _shine.global_position - Vector3.UP * 0.09
		acts.look(lamp)
		await part._secs(0.7)
		acts.hand("l", func() -> Array: return [lamp + side * 0.075 + Vector3.UP * 0.075 - on * 0.02, (-side * 0.70 + Vector3.DOWN * 0.60 + on * 0.15).normalized(), (Vector3.DOWN * 0.7 - side * 0.5).normalized(), Vector3(0.75, -0.4, -0.3), 0.30], 0.9, Vector3.UP * 0.06)
		await part._secs(1.1)
		_calling = false
		Sfx.play_from("ui_click_1", place, lamp, -6.0, 0.0, 0.7)
		Sfx.play("radio_open", -17.0, 0.0, 0.75)
		await part._secs(1.2)
		acts.look(r.bone_pos("head"))
	acts.hand("l", _own_knee.bind("l"), 0.9)
	await part._secs(2.4)
	found.append(who)
	part._mark()
	await part._yours_again(Transform3D(Basis(Vector3.UP, atan2(-on.x, -on.z)), at + side * 0.25))
	_bows_his_head(0.0, 0.01)


## Whoever lies right before his knees is further down than his eyes alone take
## his head.
func _bows_his_head(k: float, secs: float) -> void:
	part.acts.turn_bone("neck", Vector3(26, 0, 0) * k, secs)
	part.acts.turn_bone("head", Vector3(38, 0, 0) * k, secs)


## A hand on his own knee, the left one, and on his other thigh.
func _own_knee(s: String) -> Array:
	var rig := part.acts.rig
	var b := rig.global_basis.orthonormalized()
	if s == "r":
		return [rig.bone_pos("r_thigh").lerp(rig.bone_pos("r_calf"), 0.45) + b.z * 0.10 - b.x * 0.05, (Vector3.DOWN + b.z * 0.5 + b.x * 0.35).normalized(), (-b.z + b.x * 0.3).normalized(), Vector3(-0.8, -0.3, -0.5), 0.2]
	return [rig.bone_pos("l_thigh").lerp(rig.bone_pos("l_calf"), 0.86) + Vector3.UP * 0.090, (b.z * 0.8 + Vector3.DOWN * 0.45 - b.x * 0.3).normalized(), (Vector3.DOWN - b.z * 0.2).normalized(), Vector3(0.8, -0.2, -0.5), 0.25]
