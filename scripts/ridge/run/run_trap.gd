class_name RunTrap
extends Node3D
## One of the charges our engineers left in the mine: on a wire at shin height,
## under a loose board, or on a post with a lamp that blinks. Whoever walks into
## it sets it off, a droid as well as you. One can make it safe with the hand:
## E held on it puts you down before it with its lid off (RunDefuse). From then
## on its clock runs, whether somebody is at it or not. A bolt sets it off from
## afar.
##
##   var t := RunTrap.wire(part, a, b)          a: where the charge is, b: where the wire ends
##   var t := RunTrap.board(part, at, yaw)      three planks, the right one is loose
##   var t := RunTrap.post(part, at, out)
##   var t := RunTrap.cans(part, a, b)          no charge: tins on a string, chest high
##   t.hard = 3                                 0 to 5: how much there is to do in it, and how little time

signal off(t: RunTrap)            ## it has gone off
signal safe(t: RunTrap)           ## you have made it safe

enum {SET, CLICKED, SAFE, GONE}

const JUMPS := 1.5              ## metres in one frame: nobody walked that, he was put there
const SHIN := 0.24                ## metres over the floor
const FUSE := 1.05                ## seconds from the click under your boot to the bang
const HOLD := 0.45                ## seconds you hold E on it
const TICKS := 8.0                ## metres: so far off a droid hears its clock, once nobody's hands are on it
const CALLS := 2.2                ## ... and seconds until it listens again
const CLACK := 9.0                ## metres: a pin that comes down beside its notch
const SUNK := 0.052               ## metres in the floor, under its board
const NEAR := 0.17                ## a bolt that comes this close to it sets it off
const BOARD := Vector3(1.55, 0.034, 0.27)
const STRING := 1.34              ## metres over the floor: how high the tins hang
const RATTLES := 22.0             ## ... and how far off they can be heard
const HINT := 1.15                ## with no light on it, it shows from this near
const WIRE := "
shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;
// A thread no thicker than a pin: never thinner on the screen than a pixel or
// so, and where the lamp is on it a glint runs along it as you move.
uniform float lit = 0.0;
uniform vec3 col = vec3(1.0, 0.92, 0.78);
varying float on;
varying float far;
void vertex() {
	vec3 a = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 w = normalize((MODELVIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	far = length(a);
	vec3 side = normalize(cross(w, normalize(a)));
	VERTEX = (inverse(MODELVIEW_MATRIX) * vec4(a + side * (UV.y - 0.5) * 2.0 * max(0.0006, far * 0.00075), 1.0)).xyz;
	on = UV.x;
}
void fragment() {
	vec3 eye = (INV_VIEW_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	float glint = 0.0;
	for (int i = 0; i < 3; i++) {
		float f = float(i);
		float at = fract(on * (1.3 + f * 0.7) + dot(eye, vec3(0.31, 0.17, 0.37)) * (0.8 + f * 0.5) + f * 0.37);
		glint += smoothstep(0.10, 0.0, abs(at - 0.5));
	}
	ALBEDO = mix(vec3(0.06, 0.062, 0.065), col, clamp(lit * (0.30 + glint), 0.0, 1.0));
	// (right before you one sees that it's twisted, and round)
	float off = UV.y * 2.0 - 1.0;
	float strands = 0.62 + 0.38 * sin((on * 520.0 + UV.y * 0.9) * TAU);
	ALBEDO *= mix(1.0, sqrt(max(0.0, 1.0 - off * off)) * strands * 1.25, smoothstep(0.9, 0.5, far));
	ALPHA = clamp(0.35 + lit * (0.25 + glint) + smoothstep(1.2, 0.4, far), 0.0, 1.0);
}"

var part: RunPart
var land: RunLand
var kind := "wire"
var mode := SET
var a := Vector3.ZERO             ## the charge
var b := Vector3.ZERO             ## the other end of the wire
var out := Vector3.ZERO           ## the way its face looks
var yaw := 0.0
var t := 0.0
var hard := 0                     ## 0 (the first one) to 5
var works: RunWorks               ## what is in it, once somebody has been at it
var tin: RunTin
var _fuse := FUSE
var _calls := 0.0                 # seconds until its ticking calls somebody
var _aside := false               # the board over it is off
var _case: Node3D
var _lamp: MeshInstance3D
var _thread: Array[Node3D] = []   # the wire, in two halves
var _mat: ShaderMaterial
var _plank: MeshInstance3D
var _put := Vector3.ZERO          # ... it lies there now
var _lies: Tween                  # the tin, on its way out of his hands
var _rag: Node3D
var _was := Vector3.INF           # where your feet were
var _been := {}                   # and a droid's
var seen := true                 ## there's light enough on it, or he's right beside it
var _tins: Array[Node3D] = []     # each hangs from its own bit of string
var _sway := 0.0                  # how much they swing
var _quiet := 0.0                 # seconds until they can rattle again
var _use := {}


## Seconds until it goes off by itself, or -1: its clock doesn't run.
var clock_left: float:
	get:
		return works.left if works != null and not works.done and mode in [SET, CLICKED] else -1.0


static func _new(p: RunPart, what: String) -> RunTrap:
	var n := RunTrap.new()
	n.part = p
	n.land = p.place
	n.kind = what
	n.land.add_child(n)
	p.traps.append(n)
	return n


## rag: a white rag hangs from the beam over it, on this side of it (ZERO: none).
static func wire(p: RunPart, from: Vector3, to: Vector3, rag := Vector3.ZERO) -> RunTrap:
	var n := _new(p, "wire")
	n.a = from + Vector3.UP * SHIN
	n.b = to + Vector3.UP * SHIN
	n.out = ((to - from) * Vector3(1, 0, 1)).normalized()
	n._charge(n.a + Vector3.DOWN * 0.03, n.out)
	n._strings()
	# a peg for the other end
	var peg := VetKit.rod(n, to + Vector3.UP * -0.05 + n.out * 0.03, to + Vector3.UP * (SHIN + 0.06) - n.out * 0.02, 0.011, LiveSet.worn(Color("4c4a46"), 0.5, 1.0, 0.5, 0.5, 0.0))
	peg.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.rag((from + to) * 0.5, rag)
	n._hand(n.a, 1.8)
	return n


## at: the middle of the planks on the floor. They run along `deg`.
static func board(p: RunPart, at: Vector3, deg: float, rag := Vector3.ZERO) -> RunTrap:
	var n := _new(p, "board")
	n.yaw = deg_to_rad(deg)
	var side := Vector3(cos(n.yaw), 0, -sin(n.yaw))
	for i in 3:
		var m := MeshInstance3D.new()
		m.mesh = RunTimber.plank(BOARD, 31 + i, 0.55)
		n.add_child(m)
		m.position = at + side * (i - 1) * (BOARD.z + 0.015) + Vector3.UP * 0.036
		m.rotation = Vector3(0, n.yaw + PI * 0.5 + [0.012, -0.010, 0.022][i], 0)
		if i == 2:
			n._plank = m
			n.a = m.position
			m.position.y += 0.030
			m.rotate_object_local(Vector3.BACK, 0.022)
	n._charge(Vector3(n.a.x, at.y - SUNK, n.a.z), Vector3.UP)
	n.rag(at, rag)
	n._hand(n.a + Vector3.UP * 0.05, 1.8)
	return n


## On a post or a wall, its lamp blinking. out: away from that.
static func post(p: RunPart, at: Vector3, face: Vector3, rag := Vector3.ZERO) -> RunTrap:
	var n := _new(p, "post")
	n.a = at
	n.b = at
	n.out = face
	n._charge(at, face)
	n._lamp.visible = true
	n.rag(at + face * 0.4, rag)
	n._hand(at, 1.6)
	return n


## Tins on a string from one wall to the other. They only make a noise: one can
## go under them, or shoot them down to have the droids look there.
static func cans(p: RunPart, from: Vector3, to: Vector3) -> RunTrap:
	var n := _new(p, "cans")
	n.a = from + Vector3.UP * STRING
	n.b = to + Vector3.UP * STRING
	n.out = ((to - from) * Vector3(1, 0, 1)).normalized()
	n._strings()
	var r := RandomNumberGenerator.new()
	r.seed = hash(from)
	var long := n.a.distance_to(n.b)
	for i in 6:
		var u := (i + 0.5 + r.randf_range(-0.26, 0.26)) / 6.0
		# (as the thread hangs: each half from its own end)
		var v := u * 2.0 if u < 0.5 else (1.0 - u) * 2.0
		var hang := Node3D.new()
		n.add_child(hang)
		hang.position = n.a.lerp(n.b, u) + Vector3.DOWN * 0.006 * long * v * (2.0 - v)
		hang.rotation.y = r.randf() * TAU
		var short := r.randf_range(0.03, 0.13)
		VetKit.rod(hang, Vector3.ZERO, Vector3(0, -short, 0), 0.0012, RunMineKit.rope())
		var tin := RunMineKit.tool_(hang, "can", Transform3D(Basis(Vector3.RIGHT, PI + r.randf_range(-0.12, 0.12)), Vector3(0, -short, 0)))
		tin.scale = Vector3.ONE * r.randf_range(0.62, 0.84)
		n._tins.append(hang)
	return n


func _hand(at: Vector3, r: float) -> void:
	_use = part.use(at, "Disarm it", func() -> void: part.defuse.starts(self), func() -> bool: return mode == SET and (works == null or not works.done), r)
	_use["trap"] = self
	_use["hold"] = HOLD


# ================================================================ what it looks like

## The engineers' charge: a tin with a lid and two straps round it, a fuse
## screwed in on top. It lies with its back to whatever it is on.
func _charge(at: Vector3, face: Vector3) -> void:
	_case = Node3D.new()
	add_child(_case)
	var y := face.normalized()
	var x := Vector3.UP.cross(y).normalized() if absf(y.y) < 0.9 else Vector3(cos(yaw), 0, -sin(yaw)).cross(y).normalized()
	_case.transform = Transform3D(Basis(x, x.cross(y) * -1.0, y).orthonormalized(), at)
	tin = RunTin.shut(_case, LiveSet.worn(Color("5b5f4a"), 0.5, 1.0, 0.6, 0.25, 0.0, true), kind == "board", kind == "wire")
	tin.ground = land.lie
	_lamp = tin.lamp()
	_lamp.visible = false


## The thread, in two halves so that it can be cut: each hangs from its own end.
func _strings() -> void:
	_mat = CineKit.shader_mat(WIRE)
	var m := (a + b) * 0.5
	for e: Array in [[a if kind == "cans" else _case.to_global(RunTin.TIED), m], [b, m]]:
		var from: Vector3 = e[0]
		var to: Vector3 = e[1]
		var n := MeshInstance3D.new()
		n.mesh = _thread_mesh(from.distance_to(to))
		n.material_override = _mat
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(n)
		n.transform = Transform3D(Basis(Quaternion(Vector3.RIGHT, (to - from).normalized())), from)
		_thread.append(n)


static func _thread_mesh(long: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 6
	for i in n + 1:
		var u := float(i) / n
		for s: float in [0.0, 1.0]:
			st.set_normal(Vector3.RIGHT)
			st.set_uv(Vector2(u * long, s))
			st.add_vertex(Vector3(u * long, -0.012 * long * u * (2.0 - u), 0))
	for i in n:
		for j: int in [0, 1, 2, 2, 1, 3]:
			st.add_index(i * 2 + j)
	var out_ := st.commit()
	out_.custom_aabb = AABB(Vector3(-0.1, -0.1, -0.1), Vector3(long + 0.2, 0.2, 0.2))
	return out_


const RAG := "
shader_type spatial;
render_mode cull_disabled, diffuse_burley;
uniform sampler2D weave : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float dark = 0.10;
void vertex() {
	float k = UV.y;
	VERTEX.z += k * (0.018 * sin(TIME * 1.1 + UV.x * 2.0) + 0.02 * sin(UV.x * 9.0 + k * 3.0));
	VERTEX.x += k * k * 0.012 * sin(TIME * 0.8 + 1.0);
}
void fragment() {
	float g = dot(texture(weave, UV * vec2(0.5, 1.2)).rgb, vec3(0.333));
	vec3 c = vec3(0.56, 0.54, 0.49) * mix(0.62, 1.12, g * 1.7) * mix(1.0, 0.62, smoothstep(0.55, 1.0, UV.y + g * 0.3));
	ALBEDO = c;
	ROUGHNESS = 0.95;
	SPECULAR = 0.15;
	EMISSION = vec3(0.30, 0.38, 0.50) * c * dark;
}"

static var _rag_mesh: ArrayMesh
static var _rag_mat: ShaderMaterial

## A white rag tied to the beam over there.
func rag(at: Vector3, side: Vector3) -> void:
	if side == Vector3.ZERO:
		return
	if _rag_mesh == null:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		st.set_smooth_group(0)
		var r := RandomNumberGenerator.new()
		r.seed = 4
		for i in 11:
			for k in 6:
				var u := k / 5.0
				var v := i / 10.0
				var ragged := r.randf_range(-0.03, 0.02) if i == 10 else 0.0
				st.set_uv(Vector2(u, v))
				st.add_vertex(Vector3((u - 0.5) * lerpf(0.055, 0.15, smoothstep(0.0, 0.5, v)), -(v * 0.36 + ragged), 0.016 * sin(u * 7.0 + v * 4.0)))
		for i in 10:
			for k in 5:
				var q := i * 6 + k
				for j: int in [q, q + 6, q + 1, q + 1, q + 6, q + 7]:
					st.add_index(j)
		st.generate_normals()
		_rag_mesh = st.commit()
		_rag_mat = CineKit.shader_mat(RAG, {"weave": load("res://assets/env/trench/hessian_230_albedo.jpg")})
	_rag = MeshInstance3D.new()
	(_rag as MeshInstance3D).mesh = _rag_mesh
	(_rag as MeshInstance3D).material_override = _rag_mat
	add_child(_rag)
	var cap: Array = (land as RunMine).timber.cap_near(at, side) if land is RunMine else []
	var way := side.normalized()
	if cap.is_empty():
		_rag.position = Vector3(at.x, land.deck(at.x, at.z) + (float((land as RunMine).tall_at(at.x, at.z)) if land is RunMine else 2.2) - 0.1, at.z)
	else:
		way = cap[1]
		_rag.position = (cap[0] as Vector3) + way * 0.115 + Vector3.UP * 0.075
	_rag.rotation.y = atan2(way.x, way.z)


# ================================================================ a frame of it

func tick(dt: float) -> void:
	t += dt
	if works != null and mode != GONE and _case.visible:
		tin.tick(dt)
	if kind == "post" and mode == SET:
		_lamp.visible = fmod(t, 1.4) < 0.18 and not tin.open
	if mode == CLICKED:
		var lit := fmod(t, 0.16) < 0.08
		_lamp.visible = lit and not tin.open
		tin.warns(lit)
		if works != null:
			works.tick(dt)
		if t >= _fuse:
			goes_off()
		return
	if mode == SET and works != null and _runs_down(dt):
		return
	if mode != SET:
		return
	var lit := _light()
	if _mat != null:
		_mat.set_shader_parameter("lit", lit)
	if land is RunMine:
		_veil(lit)
	if kind == "cans":
		_hangs(dt)
		return
	var you: RunYou = part.you
	if kind == "wire":
		var q := Geometry2D.get_closest_point_to_segment(Vector2(you.pos.x, you.pos.z), Vector2(a.x, a.z), Vector2(b.x, b.z))
		# (from anywhere along the thread, as long as he gets a hand on the tin)
		var on := Vector3(q.x, a.y, q.y)
		_use.at = a + (on - a).limit_length(0.8)
	if not part.busy() and not you.out and not part.defuse.at(self) and not _aside:
		if _was != Vector3.INF and _trips(_was, you.pos):
			if kind == "board":
				_clicks()
			else:
				goes_off()
			return
		_was = you.pos
	for d in part.droids:
		if not d.alive():
			_been.erase(d)
			continue
		var was: Vector3 = _been.get(d, d.pos)
		_been[d] = d.pos
		if not d.knows_traps() and not _aside and _trips(was, d.pos):
			goes_off()
			return


## How much of the lamp's light, or a lantern's, falls on the wire.
func _light() -> float:
	var m := (a + b) * 0.5 if kind in ["wire", "cans"] else a
	var eye := part.walk.eye().origin
	var k := lerpf(0.30, 0.85, part.lamp.k) if part.defuse.at(self) else 0.0
	if part.lamp.shows(m) or m != a and (part.lamp.shows(a.lerp(b, 0.25)) or part.lamp.shows(a.lerp(b, 0.75))):
		k = 1.0 - smoothstep(8.0, 14.0, eye.distance_to(m))
	return maxf(k, 0.55 * float(land.lit(m + Vector3.DOWN)) if land is RunMine else 0.0)


## With no light on it one makes it out only from right beside it. (The small
## lamp of one on a post shows by itself.)
func _veil(lit: float) -> void:
	var m := a if kind != "wire" and kind != "cans" else Geometry3D.get_closest_point_to_segment(part.you.head(), a, b)
	var yes := lit > 0.04 or m.distance_to(part.you.head()) < HINT + (0.45 if kind == "wire" else 0.0)
	seen = yes
	for n in _thread + _tins:
		n.visible = yes
	if _case != null:
		for c in _case.get_children():
			if c != _lamp:
				(c as Node3D).visible = yes


# ---------------------------------------------------------------- the tins

func _hangs(dt: float) -> void:
	_quiet -= dt
	_sway *= exp(-1.1 * dt)
	for i in _tins.size():
		_tins[i].rotation.x = _sway * sin(t * (6.1 + i * 0.4) + i * 1.7)
		_tins[i].rotation.z = _sway * 0.6 * sin(t * (5.3 + i * 0.5) + i)
	var you: RunYou = part.you
	if _was != Vector3.INF and not you.out and part.walk.tall > STRING - 0.17 and _crosses(_was, you.pos):
		rattles(you.pos)
	_was = you.pos
	for d in part.droids:
		if not d.alive():
			_been.erase(d)
			continue
		if d.tall() > STRING and not d.knows_traps() and _crosses(_been.get(d, d.pos), d.pos):
			rattles(d.pos)
		_been[d] = d.pos


func _crosses(was: Vector3, now: Vector3) -> bool:
	return not was.is_equal_approx(now) and was.distance_to(now) < JUMPS and Geometry2D.segment_intersects_segment(Vector2(was.x, was.z), Vector2(now.x, now.z), Vector2(a.x, a.z), Vector2(b.x, b.z)) != null


## Something has gone against them.
func rattles(at: Vector3) -> void:
	_sway = 0.5
	if _quiet > 0.0:
		return
	_quiet = 1.1
	Sfx.play_from("cans_rattle", land, (a + b) * 0.5, 2.0, 0.08)
	part.noise_at(at, RATTLES)
	part._note("cans")


## Does a bolt from there to there go through the string, or a tin?
func _by_tins(from: Vector3, to: Vector3) -> bool:
	var e := Geometry3D.get_closest_points_between_segments(from, to, a, b)
	if e[0].distance_to(e[1]) < 0.05:
		return true
	for n in _tins:
		var c := n.position + Vector3.DOWN * 0.13
		if Geometry3D.get_closest_point_to_segment(c, from, to).distance_to(c) < 0.08:
			return true
	return false


## The string is through: they come down.
func _come_down() -> void:
	mode = GONE
	Sfx.play_from("cans_rattle", land, (a + b) * 0.5, 4.0, 0.06, 0.9)
	part.noise_at((a + b) * 0.5, RATTLES)
	part._note("cans shot")
	for n in _thread:
		_drops(n)
	for i in _tins.size():
		var n := _tins[i]
		var to := Vector3(n.position.x, land.lie(n.position.x, n.position.z) + 0.10, n.position.z) + out.cross(Vector3.UP) * (0.10 * (i % 3 - 1))
		var secs := sqrt(maxf(0.0, n.position.y - to.y) * 2.0 / 9.8)
		var tw := create_tween().set_parallel()
		tw.tween_property(n, "position", to, secs).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.tween_property(n, "rotation", Vector3(PI * 0.5, n.rotation.y + i, 0.2 * i), secs)
	off.emit(self)


func _trips(was: Vector3, now: Vector3) -> bool:
	if was.distance_to(now) > JUMPS:
		return false
	match kind:
		"wire":
			if was.is_equal_approx(now) or absf(now.y + SHIN - a.y) > 0.6:
				return false
			var way := now - was
			# (a leg sticks out before you)
			now += way.normalized() * 0.16
			return Geometry2D.segment_intersects_segment(Vector2(was.x, was.z), Vector2(now.x, now.z), Vector2(a.x, a.z), Vector2(b.x, b.z)) != null
		"board":
			var q := Basis(Vector3.UP, -yaw) * (now - a)
			return absf(q.x) < BOARD.z * 0.5 + 0.10 and absf(q.z) < BOARD.x * 0.5 + 0.05 and absf(q.y) < 0.5
	return false


# ================================================================ its clock

## Somebody gets down to it: what is in it, still under the lid.
func opened_up() -> void:
	if works != null:
		return
	works = RunWorks.new(kind, hard, hash([kind, a.snapped(Vector3.ONE * 0.01), part.tries]))
	tin.fill(works)
	works.ticks.connect(_ticks)
	works.sets.connect(func(i: int) -> void:
		Sfx.play_from("tin_pin", land, a, -2.0, 0.03, 1.0 + 0.09 * i)
		part.defuse.feels("sets"))
	works.slips.connect(func(_i: int) -> void:
		Sfx.play_from("tin_miss", land, a, 0.0, 0.04)
		part.noise_at(a, CLACK)
		part.defuse.feels("slips"))
	works.snips.connect(_snipped)
	works.stops.connect(func() -> void:
		Sfx.play_from("tin_stop", land, a, -3.0, 0.02))


## The straps are undone and the lid comes off: from now on it runs.
func unlocks() -> void:
	tin.open = true
	works.start()
	Sfx.play_from("tin_lid", land, a, -2.0, 0.04)


## The board over it goes over there.
func board_off(way: Vector3) -> void:
	if _aside or _plank == null:
		return
	_aside = true
	var to := _plank.position + way * 0.27
	to.y = land.lie(to.x, to.z) + (0.058 if way.dot(Vector3(cos(yaw), 0, -sin(yaw))) < 0.0 else 0.020)
	Sfx.play_from("hit_ground", land, a, -8.0, 0.1, 1.2)
	_put = to
	var tw := create_tween().set_parallel()
	tw.tween_property(_plank, "position", to, 0.30).set_trans(Tween.TRANS_SINE)
	tw.tween_property(_plank, "rotation", Vector3(0.0, _plank.rotation.y + 0.16, 0.0), 0.30)


func moves_to(x: Transform3D) -> void:
	if _lies != null:
		_lies.kill()
	_case.global_transform = x


## Out of his hands, onto the board he has moved aside. across: which way its long side goes.
func lies_down(across: Vector3) -> void:
	var flat := Basis(across, Vector3.UP.cross(across), Vector3.UP).orthonormalized()
	var from := _case.global_transform
	var to := Transform3D(flat, _put + Vector3.UP * (BOARD.y * 0.5 + 0.002))
	_use.at = to.origin + Vector3.UP * 0.05
	_lies = create_tween()
	_lies.tween_method(func(k: float) -> void: _case.global_transform = from.interpolate_with(to, k), 0.0, 1.0, 0.24).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_lies.tween_callback(func() -> void: Sfx.play_from("hit_ground", land, a, -14.0, 0.08, 1.5))


func _ticks() -> void:
	tin.beats()
	var late := 1.0 - clampf(works.left / RunWorks.HURRY, 0.0, 1.0)
	Sfx.play_from("tin_tick", land, a, (-7.0 if part.defuse.at(self) else -3.0) + late * 4.0, 0.03, 1.0 + late * 0.12)


## Its clock while you're at it, and after. True: that was it.
func _runs_down(dt: float) -> bool:
	if works.tick(dt):
		goes_off()
		return true
	if works.left < 0.0 or works.done or part.defuse.at(self):
		_calls = 0.6
		return false
	_calls -= dt
	if _calls <= 0.0:
		_calls = CALLS
		part.noise_at(a, TICKS)
	return false


func _snipped(i: int, right: bool) -> void:
	tin.snipped(i)
	Sfx.play_from("tin_snip", land, a, 0.0, 0.03)
	part.defuse.feels("right" if right else "wrong")
	if right:
		return
	mode = CLICKED
	t = 0.0
	_fuse = works.left
	Sfx.play_from("tin_buzz", land, a, 2.0, 0.0)
	part.noise_at(a, CLACK)
	part.clicked(self)


func _clicks() -> void:
	mode = CLICKED
	t = 0.0
	_plank.position.y -= 0.026
	Sfx.play("switches", 0.0, 0.0, 0.75)
	Sfx.play_from("hit_ground", land, a, -8.0, 0.1, 1.5)
	part.clicked(self)


# ================================================================ the end of it

## By hand. It goes in your belt. (At once, whatever there would be to do in it.)
func make_safe() -> void:
	if mode != SET:
		return
	mode = SAFE
	if works != null:
		works.done = true
	_lamp.visible = false
	match kind:
		"wire":
			Sfx.play_from("wire", land, (a + b) * 0.5, 0.0, 0.05, 1.5)
			for i in _thread.size():
				_drops(_thread[i])
		"board":
			board_off(Vector3(cos(yaw), 0, -sin(yaw)))
		_:
			Sfx.play_from("switches", land, a, 0.0, 0.05, 1.1)
	var c := _case
	var tw2 := create_tween()
	tw2.tween_interval(0.25)
	tw2.tween_callback(func() -> void:
		c.visible = false
		if not _thread.is_empty():
			_thread[0].visible = false
		Sfx.play("rack_grab", -8.0, 0.08)
		part.made_safe(self))
	safe.emit(self)


func _drops(n: Node3D) -> void:
	var way := n.basis.x
	var down := Basis(Quaternion(Vector3.RIGHT, (way * 0.35 + Vector3.DOWN * 0.94).normalized()))
	var from := n.basis.get_rotation_quaternion()
	var to := down.get_rotation_quaternion()
	create_tween().tween_method(func(k: float) -> void: n.basis = Basis(from.slerp(to, k)), 0.0, 1.0, 0.28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	n.scale.x = minf(1.0, SHIN / maxf(0.1, a.distance_to(b) * 0.5) * 1.15)


## A bolt went from there to there.
func shot(from: Vector3, to: Vector3) -> bool:
	if mode in [SAFE, GONE]:
		return false
	if kind == "cans":
		if _by_tins(from, to):
			_come_down()
			return true
		return false
	var c := _case.global_position + _case.global_basis.z * 0.04
	if Geometry3D.get_closest_point_to_segment(c, from, to).distance_to(c) > (NEAR if kind != "board" else 0.24):
		return false
	goes_off()
	return true


func goes_off() -> void:
	if mode in [SAFE, GONE]:
		return
	if kind == "cans":
		_come_down()
		return
	mode = GONE
	var at := _case.global_position + _case.global_basis.z.normalized() * 0.35
	_case.visible = false
	for n in _thread:
		n.visible = false
	if _plank != null:
		_plank.visible = false
	if _rag != null:
		_rag.visible = false
	off.emit(self)
	part.goes_up(self, at)
