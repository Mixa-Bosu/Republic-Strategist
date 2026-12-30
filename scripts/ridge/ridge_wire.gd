class_name RidgeWire
extends RidgeWalk
## The same walk again, alone and in the dark, with droids still wandering about
## in the fog. Hole Three has the key down and nobody to let it go; somebody is
## still on the line; Hole Four one only goes past; and from beside Hole Five
## Private Rook carries the new man home.
##
## begin({"at": n, "found": [..]}): 0 from the trench, 1 from Hole Three on, 2 from
## Hole Four, 3 the way home; and which of the two from Hole Four he has found (RidgeTracks).
##
## A droid that sees you puts you back to the last hole you got to. Low you are
## hard to see, and lower still in a shell hole.

const HOLES := ["three", "four", "five"]
const GOALS := ["Reach Hole Three", "Reach Hole Five", "Reach Hole Five", "Carry him home"]
const SEE := 9.5                 ## metres they see a man who stands, in this, and one who is low
const SEE_LOW := 4.4
const DULL := 1.5
const BESIDE := 0.62             ## how far from the stakes he walks with him
## kind, light, round or there and back, points (x, z, seconds there, which way it looks then)
const ROUNDS := [
	# to Three: before the tank, behind it, and past it
	["b1", true, false, [[-15.0, 1.0, 3.6, 130.0], [-2.6, 4.8, 3.4, 200.0]]],
	["b1", false, false, [[-9.6, -14.2, 3.0, 20.0], [0.6, -14.6, 3.0, 300.0]]],
	["b1", true, false, [[7.4, -4.0, 3.2, 210.0], [5.2, 5.4, 3.0, 100.0]]],
	# through the wood
	["b1", true, false, [[20.6, -10.4, 3.0, 40.0], [33.6, -10.8, 3.2, 320.0]]],
	["b1", false, false, [[21.8, 4.4, 3.0, 160.0], [27.2, 7.4, 3.0, 40.0]]],
	["b1", true, false, [[38.0, -4.6, 3.4, 250.0], [47.2, 1.0, 4.0, 120.0]]],
	# and to Five
	["b1", false, false, [[50.4, 2.6, 3.0, 200.0], [54.6, -0.6, 3.0, 60.0]]],
	["b1", false, false, [[66.4, 10.2, 3.0, 300.0], [74.6, 8.8, 3.0, 20.0]]],
	["b1", true, false, [[71.9, -6.2, 3.6, 250.0], [82.7, -0.8, 4.2, 80.0]]],
	["b1", false, false, [[79.4, -14.4, 3.4, 150.0], [74.4, -13.0, 3.0, 290.0]]],
]
## Past Hole Five they stand and wait, and one only sees them against a flare:
## [kind, x, z, which way he looks]. It goes up once he is so far out.
const WAIT := [["b1", 88.0, -15.2, 268.0], ["b1", 90.4, -11.6, 274.0], ["b1", 87.6, -7.0, 262.0], ["b2", 90.0, -4.4, 270.0], ["b1", 89.0, 0.4, 281.0], ["b1", 91.5, 3.2, 265.0], ["b1", 88.4, 8.0, 272.0], ["b2", 91.0, 13.0, 268.0],
	["b1", 97.0, -13.0, 270.0], ["b2", 99.0, -7.8, 266.0], ["b1", 98.2, -1.8, 275.0], ["b1", 100.0, 1.6, 268.0], ["b1", 97.4, 6.4, 271.0], ["b1", 99.5, 11.0, 264.0]]
## They are drawn over the fog, which would swallow a droid at that distance: lit
## by the flare over them and a little by the sky, and `k` thins them out into it.
const STANDS := "
shader_type spatial;
render_mode unshaded, depth_draw_always, fog_disabled, shadows_disabled;
uniform sampler2D skin : source_color, hint_default_white, filter_linear_mipmap;
uniform vec4 tone : source_color = vec4(1.0);
uniform vec3 fire = vec3(0.0);
uniform vec3 glare : source_color = vec3(0.80, 0.90, 1.0);
uniform vec3 sky : source_color = vec3(0.36, 0.45, 0.58);
uniform float k = 0.0;
uniform float foot = 0.0;
varying vec3 at;
varying vec3 way;
void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	way = mat3(MODEL_MATRIX) * NORMAL;
}
void fragment() {
	vec3 n = normalize(way) * (FRONT_FACING ? 1.0 : -1.0);
	vec3 l = normalize(fire - at);
	vec3 eye = normalize(CAMERA_POSITION_WORLD - at);
	float falls = max(dot(n, l) * 0.8 + 0.2, 0.0);
	float edge = pow(1.0 - clamp(dot(n, eye), 0.0, 1.0), 2.5) * smoothstep(-0.2, 0.6, dot(n, l));
	float shine = pow(max(dot(n, normalize(l + eye)), 0.0), 24.0);
	vec3 c = texture(skin, UV).rgb * tone.rgb;
	ALBEDO = c * (sky * (0.62 + 0.38 * n.y) + glare * falls * 1.5) + glare * (edge * 0.22 + shine * 0.14);
	ALPHA = k * smoothstep(foot - 0.05, foot + 0.95, at.y);
}
"
const FLARE := Vector3(92.0, 11.0, -2.0)
const FLARE_FROM := 61.4         ## metres east
const FLARE_SECS := 14.0
const LIT := 1.32                ## as much further a sentry sees a man who stands in its light

const ASLEEP := 46.0             ## metres off: one doesn't see it, and it stands still

## Fives-Two, for whoever comes to lie on him: from joint to joint, and how thick.
const UNDER := [["pelvis", "chest", 0.15], ["chest", "head", 0.13], ["pelvis", "l_calf", 0.09], ["pelvis", "r_calf", 0.09], ["l_calf", "l_foot", 0.07], ["r_calf", "r_foot", 0.07]]

signal ticked(dt: float)

var at := 0
var watches: Array[SoiWatch] = []
var sgt: TrooperRig
var sgt_body: CrewBody
var sgt_hurt: RidgeHurt          ## one of them got to him in the trench
var dead := {}                   ## who: RidgeFallen
var lantern := {}
var acts: VetFieldsMan           ## Rook where he uses his hands (held)
var lost: TrooperRig             ## Fives-Two
var carry: VetFieldsCarry
var home := PackedVector2Array()
var _gone := 0.0                 # how much of the way home is behind them
var _part_way := 0.0
var _homewards := false
var _hint := 7.0
var _caught := false
var _grace := 2.5                # seconds nobody sees him yet, after a start
var _rings: SoiEyes
var _look := {}
var _out: Array = []              # him climbing out: seen from where, at what, and the same once he is up there
var _said := {}
var _phone_with := Callable()    # where the handset is, every frame
var _lit := 1.0                  # the lamp on Hole Three's telephone
var _glow: OmniLight3D
var _moon: OmniLight3D
var _hiss: AudioStreamPlayer
var _fx: BattleFx
var heaves: RidgeHeave          ## Rook, with Lobe in his hands
var tracks: RidgeTracks         ## Bump and Snag
var flare: RidgeFlare
var _wait: Array[Node3D] = []
var _shapes: Array[ShaderMaterial] = []
var _near_was := false
var _halfway := false            # past the middle of this stretch: caught from here on, he starts again there


func set_up(called := "ridge", w := ["late"]) -> void:
	super(called, w)


func begin(what := {}) -> void:
	super(what)
	if place == null:
		set_up()
	at = clampi(int(what.get("at", 0)), 0, 3)
	_shut_at = 60.0 if at == 0 else 28.35      # (in the trench, still)
	_fx = BattleFx.new()
	place.add_child(_fx)
	_enter(_start(mini(at, 2)), {"gun": "dc15a", "mud": 1.0})
	place.boxes.append([Transform2D(0.0, Vector2(-27.9, 0.0)), Vector2(1.35, 2.3)])
	you.pace = 0.86
	you.catches = 0.72
	if at > 0:
		_lit = 0.0
	_bodies()
	tracks = RidgeTracks.new(self, what.get("found", []))
	_paths.append(PackedVector2Array(place.TRACKS))
	_droids()
	_rings = SoiEyes.new()
	_rings.cam = cam
	_rings.rows = _marks_now
	hud.add_child(_rings)
	hud.move_child(_rings, 0)
	_hiss = AudioStreamPlayer.new()
	_hiss.stream = Sfx.looped("radio_static")
	_hiss.volume_db = -80.0
	add_child(_hiss)
	settle()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	match at:
		0:
			_opening()
		3:
			_from_the_pool()
		_:
			busy = false
			hud.goal(GOALS[at])
	hud.fade_in(1.3)


## This is as far as he has got.
func _mark() -> void:
	reached.emit({"at": at, "found": tracks.found.duplicate()})


## Where he stands at the start of a stretch: Hole n is next.
func _start(n: int) -> Transform3D:
	if n == 0:
		var l: Vector3 = place.ladder
		return Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(l.x - 0.75, place.lie(l.x - 0.75, l.z), l.z + 0.2))
	var way: PackedVector2Array = place.ways[HOLES[n]]
	var d := (way[1] - way[0]).normalized()
	var by := way[0] + Vector2(-d.y, d.x) * BY_IT          # (beside its first stake)
	return Transform3D(Basis(Vector3.UP, atan2(d.x, d.y)), Vector3(by.x, place.lie(by.x, by.y), by.y))


## The stake in the middle of a stretch, and a step to the side of it.
func _middle() -> Transform3D:
	var way: PackedVector2Array = place.ways[HOLES[mini(at, 2)]]
	var i := way.size() / 2
	var d := (way[i + 1] - way[i]).normalized()
	var by := way[i] + Vector2(-d.y, d.x) * BY_IT
	return Transform3D(Basis(Vector3.UP, atan2(d.x, d.y)), Vector3(by.x, place.lie(by.x, by.y), by.y))


# ================================================================ who is out there

func _bodies() -> void:
	var h: Vector3 = place.holes["three"]
	var y := place.lie(h.x, h.z) as float
	# Dibs: his back against the left end of the hole, his rifle over his legs.
	var d := RidgeFallen.new(place, "dibs", "life/on_floor", 0.5)
	d.rig.global_transform = Transform3D(Basis(Vector3.UP, 0.22), Vector3(h.x + 0.05, y, h.z - 1.12))
	dead["dibs"] = d
	# Mutter: under the telephone, the handset still in his fist.
	var m := RidgeFallen.new(place, "mutter", "life/on_floor", 0.5)
	m.rig.global_transform = Transform3D(Basis(Vector3.UP, -PI * 0.5 - 0.12), Vector3(h.x + 0.36, y, h.z + 0.62))
	dead["mutter"] = m
	# Lobe: face down in the water, over the man under him.
	var l := RidgeFallen.new(place, "lobe", "loco/death_back_head", 3.6)
	dead["lobe"] = l
	lost = RidgeMen.make(place, "fives", {"set": "hub", "mud": 1.0})
	# (what lights them: the lamp on the telephone)
	_glow = OmniLight3D.new()
	_glow.light_color = Color(1.0, 0.52, 0.16)
	_glow.omni_range = 3.8
	_glow.omni_attenuation = 1.3
	_glow.shadow_enabled = false
	var f: Dictionary = place.phones["three"]
	place.add_child(_glow)
	_glow.global_position = (f.lens as Node3D).global_position + Vector3(-0.42, 0.08, 0.12)
	# (and once that's out, what comes down through the fog)
	_moon = OmniLight3D.new()
	_moon.light_color = Color(0.62, 0.76, 1.0)
	_moon.light_energy = 0.0
	_moon.omni_range = 4.5
	_moon.shadow_enabled = false
	place.add_child(_moon)
	_moon.global_position = Vector3(h.x - 0.4, y + 2.2, h.z + 0.9)
	if at > 0:
		# (he's been here already: the key is up, and it's dark)
		(f.lamp as StandardMaterial3D).emission_energy_multiplier = 0.0
		(f.key as Node3D).position.z = -0.006
		_glow.light_energy = 0.0
		_moon.light_energy = 0.55
	_settles()


func _settles() -> void:
	for i in 3:
		await get_tree().process_frame
	if not is_inside_tree():
		return
	for who in tracks.men:
		dead[who] = tracks.men[who]
	tracks.lie()
	var h: Vector3 = place.holes["three"]
	(dead.dibs as RidgeFallen).sits(Vector3(34, 14, -10), Vector3(12, 6, -6), [[Vector3(0.22, 0.02, 1.0), Vector3(0.10, -0.12, 1.0)], [Vector3(-0.20, 0.42, 0.9), Vector3(-0.05, -0.80, 0.55)]])
	(dead.mutter as RidgeFallen).sits(Vector3(30, -16, 8), Vector3(10, -4, 5), [[Vector3(0.12, 0.34, 0.94), Vector3(0.06, -0.72, 0.62)], [Vector3(-0.34, 0.05, 0.94), Vector3(-0.22, -0.10, 0.95)]])
	# his rifle, over his legs, and one hand that never left it
	var g: Node3D = place.rifles["three"][0]
	var r: TrooperRig = dead.dibs.rig
	var hips := r.bone_pos("pelvis")
	var ahead := r.global_basis.z.normalized()
	var side := r.global_basis.x.normalized()
	g.global_transform = Transform3D(Basis(Vector3.UP, r.global_rotation.y + PI * 0.5 + 0.30) * Basis(Vector3.BACK, PI * 0.5 - 0.35), hips + ahead * 0.26 + Vector3.UP * 0.18 - side * 0.05)
	var b := g.global_basis.orthonormalized()
	(dead.dibs as RidgeFallen).hand("r", [g.global_position + b.z * 0.10 + Vector3.UP * 0.05, (-side * 0.2 + ahead).normalized(), Vector3.DOWN, Vector3(-0.7, -0.5, -0.3), 0.5])
	(dead.dibs as RidgeFallen).hand("l", [hips + side * 0.38 + ahead * 0.10 + Vector3.DOWN * 0.10, (ahead + side * 0.4).normalized(), Vector3.DOWN, Vector3(0.8, 0.2, -0.3), 0.25])
	_phone_with = _in_his_fist
	_phone_hand()
	if at > 0:
		_lets_go_of_it()
		_phone_with = _in_his_lap()
	# the two by the water
	var p := _where_he_lies()
	carry = null
	lost.global_transform = p
	var l: TrooperRig = dead.lobe.rig
	(dead.lobe as RidgeFallen).settle()
	# (his head the same way as the other's, over him, a little across)
	var toward := p.basis.z * Vector3(1, 0, 1)
	l.global_transform = Transform3D(Basis(Vector3.UP, atan2(toward.x, toward.z) + 0.20), p.origin)
	(dead.lobe as RidgeFallen).hips_at(p.origin + Vector3.UP * 0.40 - toward.normalized() * 0.10)
	_lies_there(p)


## Mutter's hand on his own leg, the handset in it and his thumb on the key: it
## sank down there with him, and it never let go.
func _in_his_fist() -> Transform3D:
	var r: TrooperRig = dead.mutter.rig
	var f := r.global_basis.z.normalized()
	var s := r.global_basis.x.normalized()
	var z := (Vector3.DOWN * 0.80 - f * 0.45 + s * 0.12).normalized()
	var y := (s * 0.80 + f * 0.30 + Vector3.UP * 0.10)
	y = (y - z * y.dot(z)).normalized()
	return Transform3D(Basis(y.cross(z), y, z), r.bone_pos("pelvis") + f * 0.40 - s * 0.075 + Vector3.UP * 0.185)


## ... and once he's let go of it: put down with him, in his lap.
func _in_his_lap() -> Callable:
	var m: TrooperRig = dead.mutter.rig
	var lap := Transform3D(Basis(Vector3.UP, 0.8) * Basis(Vector3.RIGHT, PI * 0.5), m.bone_pos("pelvis") + m.global_basis.z * 0.22 + Vector3.UP * 0.12)
	return func() -> Transform3D: return lap


func _lets_go_of_it() -> void:
	var m: TrooperRig = dead.mutter.rig
	(dead.mutter as RidgeFallen).hand("r", [m.bone_pos("pelvis") + m.global_basis.z * 0.24 - m.global_basis.x * 0.16 + Vector3.UP * 0.10, m.global_basis.z, Vector3.DOWN, Vector3(-0.7, -0.4, -0.2), 0.35])


func _phone_hand() -> void:
	var x := _in_his_fist()
	(dead.mutter as RidgeFallen).hand("r", [x * Vector3(0.004, -0.014, 0.026), (-x.basis.x).normalized(), -x.basis.z.normalized(), Vector3(-0.75, -0.45, -0.25), 0.66])
	var h := (dead.mutter as RidgeFallen).rig
	var hips := h.bone_pos("pelvis")
	var f := h.global_basis.z.normalized()
	var s := h.global_basis.x.normalized()
	(dead.mutter as RidgeFallen).hand("l", [hips + s * 0.36 + f * 0.16 + Vector3.DOWN * 0.10, (f + s * 0.3).normalized(), Vector3.DOWN, Vector3(0.8, 0.2, -0.3), 0.3])


## Where his right elbow is as he talks into it, down on one knee (his own space).
const ELBOW := Vector3(-0.27, 0.61, 0.15)

## A fist round a handset that lies like `x`: [palm, fingers, palm's way, elbow, grip].
func _fist_on(x: Transform3D) -> Array:
	var palm := x * Vector3(0, -0.012, 0.027)
	return [palm, RidgeRadioMan.round_it(x.basis, palm - acts.rig.global_transform * ELBOW), -x.basis.z.normalized(), Vector3(-0.80, -1.0, 0.0), 0.68]


## Out of the deepest of it, his head to the hole: where the water is a hand deep.
func _where_he_lies() -> Transform3D:
	var w: Vector3 = place.pool()
	var h: Vector3 = place.holes["five"]
	var out := Vector2(h.x - w.x, h.z + 0.6 - w.z).normalized()
	var q := Vector2(w.x, w.z)
	for i in 60:
		var y := place.lie(q.x, q.y) as float
		if w.y - y < 0.20:
			break
		q += out * 0.05
	var y0 := place.lie(q.x, q.y) as float
	return Transform3D(Basis(Vector3.UP, atan2(out.x, out.y)), Vector3(q.x, maxf(y0, w.y - 0.20) + 0.02, q.y))


func _lies_there(p: Transform3D) -> void:
	acts = null
	var m := VetFieldsMan.new(_double(p.origin + Vector3(-3, 0, -3), 0.0), _ground)
	carry = VetFieldsCarry.new(m, lost, _ground)
	carry.lying(p)
	m.rig.visible = false
	m.careful = true
	acts = m


func _ground(p: Vector2) -> float:
	return place.lie(p.x, p.y)


## Rook as the scenes have him: his rifle on his back.
func _double(p: Vector3, yaw: float) -> TrooperRig:
	var r := RidgeMen.make(place, "rook", {"set": "hub", "gun": "dc15a", "mud": 1.0})
	r.position = p
	r.rotation.y = yaw
	r.on_back = true
	r.across = 1.0
	r.slung = 1.0
	r.play_anim("gest/idle_neutral", 0.0, 0.0)
	return r


# ================================================================ the droids

func _droids() -> void:
	for e in ROUNDS:
		var w := SoiWatch.new()
		w.setup(e[0], "")
		place.add_child(w)
		if e[1]:
			w.beam(true, Color("cfe0ff"))
		w.floor_at = _ground
		var pts := []
		for p in e[3]:
			var d := {"at": Vector3(p[0], 0.0, p[1])}
			if (p as Array).size() > 2:
				d["wait"] = p[2]
				d["look"] = p[3]
			pts.append(d)
		w.round_of(pts, e[2])
		w.position.y = _ground(Vector2(w.position.x, w.position.z))
		w.sees = _sees.bind(w)
		w.whom = _whom
		w.far = SEE
		w.far_low = SEE_LOW
		w.dull = DULL
		w.alarm.connect(_spotted)
		w.noticed.connect(func(who: SoiWatch, _at: Vector3) -> void: Sfx.play_from("radio_droid", place, who.global_position + Vector3.UP * 1.6, -9.0, 0.12, 1.05))
		w.stepped.connect(func(who: SoiWatch) -> void: Sfx.play_from("step_b1", place, who.global_position, -10.0, 0.12, 0.85))
		watches.append(w)
	flare = RidgeFlare.new(place, FLARE, Vector3(66.0, 0.0, 0.0))
	flare.secs = FLARE_SECS
	flare.strong = 1.6
	for e: Array in WAIT:
		var d := DroidRig.create(false, false, false, e[0], "")
		place.add_child(d)
		d.position = Vector3(e[1], _ground(Vector2(e[1], e[2])), e[2])
		d.rotation.y = deg_to_rad(e[3])
		_shapes.append_array(_stands_there(d))
		d.visible = false
		d.process_mode = Node.PROCESS_MODE_DISABLED
		_wait.append(d)


func _stands_there(d: DroidRig) -> Array[ShaderMaterial]:
	var out: Array[ShaderMaterial] = []
	for m: MeshInstance3D in d.find_children("*", "MeshInstance3D", true, false):
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if m.mesh == null:
			continue
		for i in m.mesh.get_surface_count():
			var own := m.get_active_material(i) as BaseMaterial3D
			var mat := CineKit.shader_mat(STANDS, {"foot": d.position.y})
			mat.render_priority = 20
			mat.set_meta("x", d.position.x)
			if own != null:
				mat.set_shader_parameter("skin", own.albedo_texture)
				mat.set_shader_parameter("tone", own.albedo_color)
			m.set_surface_override_material(i, mat)
			out.append(mat)
		m.material_override = null
	return out


## All at once it's light, and there they are. A man goes down where he stands.
func _light_up() -> void:
	Sfx.play_from("boom_grenade", place, FLARE - Vector3(6, 8, 14), -13.0, 0.05, 1.7)
	flare.goes_up()
	for d in _wait:
		d.process_mode = Node.PROCESS_MODE_INHERIT
	you.crouched = true
	_hint = 0.0


func _flares(dt: float) -> void:
	if not flare.burns():
		return
	flare.tick(dt)
	var k := flare.light
	for m in _shapes:
		m.set_shader_parameter("k", k * (0.64 if float(m.get_meta("x")) < 95.0 else 0.36))
		m.set_shader_parameter("fire", flare.now)
	for i in _wait.size():
		_wait[i].visible = k > 0.03
		if k > 0.02:             # (they don't move)
			_wait[i].process_mode = Node.PROCESS_MODE_DISABLED
	for w in watches:
		w.far = SEE * lerpf(1.0, LIT, k)


## Out with it, whatever is going on.
func _dark_again() -> void:
	flare.burns_out()
	for m in _shapes:
		m.set_shader_parameter("k", 0.0)
	for d in _wait:
		d.visible = false
	for w in watches:
		w.far = SEE


func _whom() -> Array:
	if busy or held or _caught or _grace > 0.0:
		return []
	# (in a shell hole, down low, there's nothing of him over the edge)
	var deep := place.bare(you.pos.x, you.pos.z) - place.lie(you.pos.x, you.pos.z) as float
	return [{"at": you.chest(), "head": you.head_at(), "low": you.is_low(), "noise": you.noise(), "shows": lerpf(1.0, 0.45, smoothstep(0.2, 0.5, deep) if you.is_low() else 0.0)}]


func _sees(a: Vector3, b: Vector3, w: SoiWatch) -> bool:
	var i := 2 if absf(b.y - you.head_at().y) < 0.001 else 1
	if not _look.has(w):
		_look[w] = [randf() * 0.1, null, null]
	var e: Array = _look[w]
	if e[i] == null:
		e[i] = place.solids.ray(a, b).is_empty()
	return e[i]


func _marks_now() -> Array:
	return [] if held else watches.map(func(w: SoiWatch) -> Dictionary: return {"at": w.global_position + Vector3.UP * 2.25, "k": w.seen})


## One of them has him: three shots out of the fog, and it's dark. He's back
## at the last hole he got to.
func _spotted(w: SoiWatch, _where: Vector3) -> void:
	if _caught or ended or held:
		return
	_caught = true
	busy = true
	hud.prompt()
	words.away()
	_lines = []
	_then = Callable()
	you.crouched = true
	w.spot = you.chest()
	Sfx.play_from("radio_droid", place, w.global_position + Vector3.UP * 1.6, -4.0, 0.1, 1.2)
	for i in 3:
		await _secs(0.26 if i == 0 else 0.15)
		if not is_inside_tree():
			return
		var a := w.eyes() + w.ahead() * 0.6 - Vector3.UP * 0.3
		SoiKit.bolt(place, a, you.chest() + Vector3(randf_range(-0.35, 0.35), randf_range(-0.2, 0.4), randf_range(-0.35, 0.35)), Color("ff3a20"))
		place.mist.flash(a, 0.6, 0.25, Color(1.0, 0.35, 0.2))
		Sfx.play_from("blaster_light", place, a, -2.0, 0.08)
		hud.hit(0.6)
	await hud.fade_out(0.35)
	if not is_inside_tree():
		return
	var x := _middle() if _halfway else (_start(at) if at > 0 else _on_top())
	for o in watches:
		# (each at the end of its round that's further off)
		var most := 0
		for i in o._way.size():
			if (o._way[i].at as Vector3).distance_to(x.origin) > (o._way[most].at as Vector3).distance_to(x.origin):
				most = i
		o.reset(most)
	_put(x)
	_grace = 2.5
	# (a little easier each time)
	for o in watches:
		o.dull *= 1.3
	_dark_again()
	flare.up = x.origin.x > FLARE_FROM         # (from before there it comes again)
	_caught = false
	busy = false
	_hint = 6.0
	_mark()
	hud.goal(GOALS[at])
	hud.fade_in(0.6)


func _put(x: Transform3D) -> void:
	you.pos = x.origin
	you.vel = Vector3.ZERO
	you.yaw = atan2(x.basis.z.x, x.basis.z.z)
	you.crouched = false
	you.level = null
	eye.yaw = atan2(-x.basis.z.x, -x.basis.z.z)
	eye.pitch = -0.10
	settle(6)


## Out of the trench, at the top of the ladder.
func _on_top() -> Transform3D:
	var l: Vector3 = place.ladder
	return Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(l.x + 0.9, place.lie(l.x + 0.9, l.z), l.z))


# ================================================================ out of the trench

func _opening() -> void:
	busy = true
	var l: Vector3 = place.ladder
	_sergeant()
	if sgt_hurt != null:
		sgt_hurt.sits(_by_the_wall())
	else:
		sgt.position = Vector3(l.x - 1.18, place.lie(l.x - 1.18, l.z + 1.50), l.z + 1.50)
		sgt.rotation.y = PI - 0.32
		sgt.play_anim("walk/folded", 0.0, 2.0)
	lantern = RidgeKit.lantern(place, place, 1.5, 5.5, true)
	(lantern.node as Node3D).position = Vector3(l.x - 0.18, place.lie(l.x + 0.5, l.z) + 0.06, l.z + 0.75)
	you.turn_to = sgt.position
	var lines: Array = [["rook", "Who's going out to the holes?"], 0.5, ["sgt", "Nobody. Not till it's light."], ["rook", "That's four hours."], 0.4, ["sgt", "I know how long it is."], 0.9, func() -> void:
		you.turn_to = null
		you.look = Vector3(l.x + 3.0, l.y + 2.6, l.z), 0.5]
	if sgt_hurt != null:
		you.look = sgt.position + Vector3.UP * 0.9
		you.pos = Vector3(l.x - 0.95, place.lie(l.x - 0.95, l.z - 0.42), l.z - 0.42)
		(lantern.node as Node3D).position = Vector3(l.x - 0.40, place.lie(l.x - 0.40, l.z + 2.45), l.z + 2.45)
		settle(6)
		look_from(Vector3(l.x - 1.32, l.y + 1.02, l.z + 3.0), Vector3(l.x - 0.58, l.y + 0.96, l.z + 0.80), 50.0, 0.01)
		lines = [["rook", "How's the leg?"], 0.3, ["sgt", "Still on."], 0.6] + lines
	else:
		you.look = sgt.position + Vector3.UP * 1.7
		settle(6)
		# (along the trench, both of them, and the ladder between them)
		look_from(Vector3(l.x - 1.38, l.y + 1.70, l.z - 1.70), Vector3(l.x - 0.80, l.y + 1.34, l.z + 1.0), 48.0, 0.01)
	talk([1.2] + lines, func() -> void: _said["ready"] = true)


## The sergeant: on his feet, or with a dressing round his thigh.
func _sergeant() -> void:
	if sgt != null:
		return
	var hurt := String(Ridge.got("trench", "sgt", "fine")) == "hurt"
	sgt = RidgeMen.make(place, "sgt", {"set": "loco", "gun": "dc15s", "mud": 0.9} if hurt else {"set": "hub", "mud": 0.9})
	rigs["sgt"] = sgt
	if hurt:
		RidgeHurt.dressing(sgt)
		sgt_hurt = RidgeHurt.new(sgt)
		sgt_hurt.look_at = func() -> Vector3: return you.head_at()
		return
	sgt_body = CrewBody.on_rig(sgt)
	sgt_body.upright = true


## Where he sits: his back to the front wall, next to the ladder.
func _by_the_wall() -> Transform3D:
	var l: Vector3 = place.ladder
	var x := l.x - 0.26
	return Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(x, place.lie(x, l.z + 1.30), l.z + 1.30))


func _climbs() -> void:
	hud.prompt()
	_said.erase("ready")
	_said["climbs"] = true
	var l: Vector3 = place.ladder
	# (from out there: his hands, his helmet, and the light behind him)
	_out = [Vector3(l.x + 3.0, place.lie(l.x + 3.0, l.z - 0.9) + 0.42, l.z - 1.0), Vector3(l.x + 0.2, l.y + 1.75, l.z + 0.15),
		Vector3(l.x + 2.8, place.lie(l.x + 2.8, l.z - 3.0) + 0.90, l.z - 3.0), Vector3(l.x + 1.45, l.y + 2.02, l.z)]
	look_from(_out[0], _out[1], 42.0, 1.3)
	you.rise = 1.0
	you.climb({"at": l, "out": Vector3(-1, 0, 0), "top": 3, "done": func() -> void:
		place.walls[-1][1] = 28.35
		you.level = null
		you.rise = 0.0
		busy = false
		eye.yaw = -PI * 0.5 - 0.1
		back(1.4)
		_hint = 7.0
		# (what there is to do, once one is behind him again)
		await _secs(1.4)
		hud.goal(GOALS[0])})


## As he comes up it goes round to his side, and keeps him in the middle.
func _camera(dt: float) -> void:
	if you.over != null and not _shot.is_empty():
		var k := TrooperRig.ease(you.over.t, 1.5, RidgeOver.LONG)
		_shot["at"] = (_out[0] as Vector3).lerp(_out[2], k)
		_shot["look"] = (_out[1] as Vector3).lerp(_out[3], k)
	super(dt)


# ================================================================ every frame

func step(dt: float) -> void:
	if _homewards:
		_carries(dt)
	else:
		super(dt)
	# (while the other one stands in for him, there's only the one)
	if held:
		you.rig.visible = false
	ticked.emit(dt)


func _secs(t: float) -> void:
	while t > 0.0:
		t -= await ticked


func _part(dt: float) -> void:
	for w in watches:
		if held:
			continue
		var near := _far(w.global_position) < ASLEEP
		w.visible = near
		if near:
			w.tick(dt)
	for w in _look:
		var e: Array = _look[w]
		e[0] -= dt
		if e[0] <= 0.0:
			e[0] = 0.08
			e[1] = null
			e[2] = null
	if acts != null:
		acts.tick(dt)
	if carry != null:
		carry.tick(dt)
	if sgt_body != null:
		sgt_body.gaze = you.head_at()
	if sgt_hurt != null:
		sgt_hurt.tick(dt)
	_telephone(dt)
	tracks.tick(dt)
	_flares(dt)
	if heaves != null:
		heaves.tick(dt)
	_grace = maxf(0.0, _grace - dt)
	if held or _caught:
		return
	if _said.has("ready"):
		hud.prompt("E", "Climb out")
		if _use:
			_use = false
			_climbs()
		return
	if busy:
		return
	_on_the_way()


func _once(k: String) -> bool:
	if _said.has(k):
		return false
	_said[k] = true
	return true


func _far(p: Vector3) -> float:
	return Vector2(you.pos.x - p.x, you.pos.z - p.z).length()


func _on_the_way() -> void:
	var said := false
	if not _halfway and _far(_middle().origin) < 2.2:
		_halfway = true
	match at:
		0:
			if _far(place.holes["three"]) < 2.9:
				said = true
				hud.prompt("E", "Get down to them")
				if _use:
					_use = false
					_at_three()
		1:
			if _far(place.holes["four"]) < 4.6:
				_past_four()
			else:
				said = _by_the_water()       # (straight across, and never past Hole Four)
		2:
			said = _by_the_water()
			if you.pos.x > FLARE_FROM and not flare.up:
				_light_up()
	var who := tracks.near()
	if who != "" and not said and not busy:
		said = true
		hud.prompt("E", "Check on him")
		if _use:
			_use = false
			tracks.check(who)
	if said or busy:
		return
	if flare.light > 0.2 and not you.crouched:
		hud.prompt("C", "Get low")
	elif _hint > 0.0:
		_hint -= get_process_delta_time()
		hud.prompt("C", "Get low")
		if you.crouched:
			_hint = minf(_hint, 1.0)
	else:
		hud.prompt()


func _by_the_water() -> bool:
	if _far(_where_he_lies().origin) > 3.4 and _far(place.holes["five"]) > 2.6:
		return false
	hud.prompt("E", "Get to them")
	if _use:
		_use = false
		at = 2
		_at_five()
	return true


## The handset is where whoever has it holds it; and its lamp.
func _telephone(dt: float) -> void:
	var f: Dictionary = place.phones["three"]
	if _phone_with.is_valid():
		(f.phone as Node3D).global_transform = _phone_with.call()
	var now := float((f.lamp as StandardMaterial3D).emission_energy_multiplier)
	var to := _lit * 2.6
	(f.lamp as StandardMaterial3D).emission_energy_multiplier = lerpf(now, to, 1.0 - exp(-16.0 * dt))
	_glow.light_energy = lerpf(_glow.light_energy, _lit * 1.5, 1.0 - exp(-16.0 * dt))
	_hiss.volume_db = move_toward(_hiss.volume_db, -30.0 if _said.get("line", false) else -80.0, dt * 160.0)
	if _hiss.volume_db > -70.0 and not _hiss.playing:
		_hiss.play()


# ================================================================ a scene: Rook's hands

## Dark, and he's there. `p` where he stands, `yaw` which way he faces.
func _cut_to(p: Vector3, yaw: float) -> void:
	busy = true
	hud.prompt()
	await hud.fade_out(0.45)
	held = true
	_dark_again()
	for w in watches:
		w.visible = false
	you.want = Vector3.ZERO
	you.vel = Vector3.ZERO
	you.rig.visible = false
	acts.rig.visible = true
	rigs["rook"] = acts.rig
	_stands(p, yaw)


func _stands(p: Vector3, yaw: float) -> void:
	acts.rig.position = Vector3(p.x, place.lie(p.x, p.z), p.z)
	acts.rig.rotation = Vector3(0, yaw, 0)
	acts.yaw = yaw
	acts.speed = 0.0
	acts.doing = VetFieldsMan.STAY
	acts._last = acts.rig.transform
	acts.own()


## Down on a knee where he is, and he stays there.
func _kneels(secs := 1.6) -> void:
	acts.play(VetFieldsCarry.CLIP, 0.4, 0.0, 1.0)
	_boots(true)
	acts.rig.clip_speed(VetFieldsCarry.DOWN_AT / secs)
	await _secs(secs)
	acts.rig.clip_speed(0.01)


## The same, from one picture to the next.
func _is_down() -> void:
	acts.rig.play_part(VetFieldsCarry.CLIP, VetFieldsCarry.DOWN_AT, VetFieldsCarry.RISE_AT, 0.0, 0.04, VetFieldsCarry.DOWN_AT + 0.2)
	_boots(true)


## ... and with his back straight. (Bent over somebody he has no room for an arm
## at his ear.)
func _sits_up() -> void:
	acts.rig.play_anim("loco/idle_crouching", 0.0, 0.0)
	acts.rig.clip_speed(1.0)
	_boots(true)


func _boots(clip: bool) -> void:
	acts.body.upright = not clip
	acts.body.loose = not clip
	acts.body.afloor = clip


func _own(b: Vector3) -> Vector3:
	return acts.rig.global_basis.orthonormalized() * b


# ================================================================ Hole Three

func _at_three() -> void:
	var h: Vector3 = place.holes["three"]
	var y := place.lie(h.x, h.z) as float
	await _cut_to(Vector3(h.x - 0.44, 0, h.z + 0.34), PI - 0.15)
	acts.look(dead.dibs.rig.bone_pos("head"))
	look_from(Vector3(h.x + 0.10, y + 1.98, h.z + 2.35), Vector3(h.x + 0.02, y + 0.55, h.z - 0.45), 46.0, 0.01)
	hud.fade_in(0.7)
	await _secs(2.6)
	# Dibs
	_stands(Vector3(h.x - 0.26, 0, h.z - 0.02), PI - 0.16)
	_is_down()
	acts.bow(16.0, 0.01)
	var g: Node3D = place.rifles["three"][0]
	acts.look(g.global_position)
	look_from(Vector3(h.x + 0.42, y + 1.66, h.z - 2.05), Vector3(h.x - 0.04, y + 0.66, h.z - 0.55), 40.0, 0.01)
	await _secs(0.5)
	acts.hand("l", func() -> Array: return [g.global_position + Vector3(-0.10, 0.045, 0.10), _own(Vector3(-0.35, -0.10, 0.9)).normalized(), Vector3.DOWN, Vector3(0.6, -0.7, -0.2), 0.45], 0.7)
	await _secs(0.9)
	Sfx.play_from("ui_click_2", place, g.global_position, -8.0, 0.02, 0.6)
	await _secs(0.8)
	acts.look(dead.dibs.rig.bone_pos("head"))
	talk([["rook", "That wasn't Snag."]])
	await _secs(2.6)
	acts.look((place.phones["three"].lens as Node3D).global_position)
	acts.let_go("l", 0.6)
	await _secs(1.0)
	# Mutter, and the lamp that is still on.
	var m: TrooperRig = dead.mutter.rig
	var x := _in_his_fist()
	var by := Vector3(h.x + 0.02, 0, h.z - 0.24)
	_stands(by, 0.30)
	_is_down()
	acts.bow(14.0, 0.01)
	acts.look(x.origin)
	# (low, over his knee: Rook's hand comes down on it from above)
	look_from(x.origin + Vector3(-0.48, 0.22, 0.10), x.origin + Vector3(0.0, 0.02, 0.02), 40.0, 0.01)
	_said["thumb"] = true
	while _said.has("thumb"):
		hud.prompt("E", "Lift his thumb")
		if _use:
			_use = false
			_said.erase("thumb")
		await ticked
	hud.prompt()
	acts.hand("r", func() -> Array:
		var q := _in_his_fist()
		return [q * Vector3(-0.004, 0.012, -0.046), (_own(Vector3(0.30, -0.12, 0.9))).normalized(), q.basis.z.normalized(), Vector3(-0.6, -0.45, -0.1), 0.42], 1.0, Vector3.UP * 0.06)
	await _secs(1.35)
	# (the key comes up)
	Sfx.play_from("ui_click_1", place, x.origin, -4.0, 0.0, 0.7)
	_lit = 0.0
	_moon.light_energy = 0.55
	(place.phones["three"].key as Node3D).position.z = -0.006
	await _secs(0.5)
	Sfx.play("radio_open", -8.0, 0.0, 0.9)
	_said["line"] = true
	rigs["fives"] = _ear
	talk([0.5, ["fives", "...Hole Five. Is anybody there? Hole Five. Is anybody...", {"radio": true}]])
	await _secs(1.2)
	acts.look(x.origin)
	await _secs(1.4)
	# He has it, and he's on the line.
	_moon.global_position = Vector3(h.x - 0.75, y + 1.9, h.z + 1.6)
	_lets_go_of_it()
	_phone_with = _at_his_helmet
	_stands(Vector3(h.x + 0.30, 0, h.z - 0.40), -0.30)
	_sits_up()
	acts.hand("r", func() -> Array: return _fist_on(_at_his_helmet()), 0.01)
	acts.bow(4.0, 0.01)
	acts.look(Vector3(h.x + 3.0, y + 1.5, h.z + 6.0))
	acts.turn_bone("head", Vector3(6, 0, -8), 0.01)
	look_from(Vector3(h.x - 0.78, y + 1.05, h.z + 0.95), Vector3(h.x + 0.05, y + 0.88, h.z - 0.15), 48.0, 0.01)      # (all three of them in it)
	while talking():
		await ticked
	var said := [false]
	talk([0.3, ["rook", "It's Rook. Say one thing, then get off the key."], 0.5, ["fives", "Lobe's on top of me.", {"radio": true}], 0.4, ["rook", "Is he hurt?"], 1.3, ["fives", "...He's heavy.", {"radio": true}], 1.1,
		["rook", "Stay there. I'm coming."], 0.5], func() -> void: said[0] = true)
	while not said[0]:
		await ticked
	# He puts it down with him.
	_moon.global_position = Vector3(h.x - 0.4, y + 2.4, h.z + 1.9)
	_said["line"] = false
	Sfx.play("radio_open", -14.0, 0.0, 0.8)
	_stands(by, 0.30)
	_is_down()
	_phone_with = _in_his_lap()
	acts.turn_bone("head", Vector3.ZERO, 0.01)
	acts.bow(12.0, 0.01)
	acts.look(m.bone_pos("head"))
	acts.hand("r", func() -> Array: return [m.bone_pos("r_upper") + Vector3.UP * 0.085 - m.global_basis.x * 0.03, (_own(Vector3(0.1, 0.0, 1.0))).normalized(), Vector3.DOWN, Vector3(-0.6, -0.7, -0.1), 0.3], 0.01)
	look_from(Vector3(h.x - 0.30, y + 1.98, h.z + 2.30), Vector3(h.x + 0.10, y + 0.62, h.z + 0.0), 44.0, 0.01)
	await _secs(2.1)
	acts.let_go("r", 0.6)
	await _secs(0.35)
	at = 1
	_halfway = false
	_mark()
	await _yours_again(_start(1))


## Where Fives-Two's words hang while he's on the line: at Rook's helmet.
var _ear: Variant:
	get:
		return acts.rig if acts != null else null


var _head: BoneAttachment3D      # his head as it's drawn, not as his clip has it

func _at_his_helmet() -> Transform3D:
	if _head == null or _head.get_parent() != acts.rig._sk:
		_head = BoneAttachment3D.new()
		_head.bone_name = "ValveBiped.Bip01_Head1"
		acts.rig._sk.add_child(_head)
	var sk: Skeleton3D = acts.rig._sk
	var h := _head.global_transform * sk.get_bone_global_rest(sk.find_bone(_head.bone_name)).affine_inverse() * acts.rig._to_model.affine_inverse()
	var ear := h * Vector3(-0.150, 1.640, 0.030)
	var mouth := h * Vector3(-0.085, 1.500, 0.175)
	var y := (ear - mouth).normalized()
	var z := h.basis.orthonormalized() * Vector3(-0.86, -0.12, 0.42)
	z = (z - y * z.dot(y)).normalized()
	return Transform3D(Basis(y.cross(z), y, z), (ear + mouth) * 0.5)


func _yours_again(x: Transform3D) -> void:
	await hud.fade_out(0.5)
	for s in ["l", "r"]:
		acts.let_go(s, 0.01)
	acts.bow(0.0, 0.01)
	acts.rig.visible = false
	held = false
	rigs["rook"] = you.rig
	rigs.erase("fives")
	_shot = {}
	_shot_k = 0.0
	hud._goal.modulate.a = 1.0
	you.rig.visible = true
	for w in watches:
		w.visible = true
		w.reset(0)
	_put(x)
	busy = false
	hud.goal(GOALS[at])
	hud.fade_in(0.8)


# ================================================================ Hole Four

## He stops, says who is in it, and goes on.
func _past_four() -> void:
	at = 2
	_halfway = false
	_mark()
	busy = true
	hud.prompt()
	you.want = Vector3.ZERO
	you.crouched = false
	var h: Vector3 = place.holes["four"]
	you.turn_to = h
	you.look = Vector3(h.x, place.bare(h.x, h.z) - 0.2, h.z)
	var d := Vector3(you.pos.x - h.x, 0, you.pos.z - h.z).normalized()
	var side := Vector3(-d.z, 0, d.x)
	var y := place.bare(h.x, h.z) as float
	look_from(h * Vector3(1, 0, 1) - d * 1.9 + side * 0.9 + Vector3.UP * (y + 0.80), you.pos + Vector3.UP * 1.25, 38.0, 1.6)
	# (there's nobody in it; and then he sees which way they went)
	var off: Array = place.TRACKS
	talk([2.6, ["rook", "Bump and Snag.", {"stay": 1.6}], 0.9, func() -> void:
		you.turn_to = Vector3(off[1].x, 0, off[1].y)
		you.look = Vector3(off[1].x, place.lie(off[1].x, off[1].y), off[1].y), 1.7], func() -> void:
		you.turn_to = null
		back(1.3)
		busy = false)


# ================================================================ by the water

const CLOSER := 0.12             ## metres nearer than to lift one who lies flat

func _at_five() -> void:
	var p := _where_he_lies()
	var s := carry.stand(p)
	var l: TrooperRig = dead.lobe.rig
	await _cut_to(s.origin + s.basis.z * CLOSER, atan2(s.basis.z.x, s.basis.z.z))
	_is_down()
	acts.bow(20.0, 0.01)
	acts.look(l.bone_pos("head"))
	var f := s.basis.z.normalized()
	var r := f.cross(Vector3.UP).normalized()
	heaves = RidgeHeave.new(acts, dead.lobe, f, _ground, _under_him())
	heaves.grips()
	# (across the water, low: the two of them, and him over them)
	var w: Vector3 = place.pool()
	look_from(Vector3(p.origin.x, w.y + 0.74, p.origin.z) + f * 2.7 + r * 0.9, Vector3(p.origin.x, w.y + 0.42, p.origin.z) - f * 0.25, 40.0, 0.01)
	hud.fade_in(0.8)
	await _secs(1.5)
	_said["lift"] = true
	while _said.has("lift"):
		hud.prompt("E", "Lift Lobe off him")
		if _use:
			_use = false
			_said.erase("lift")
		await ticked
	hud.prompt()
	heaves.heave()
	acts.bow(31.0, 0.9)
	Sfx.play_from("armour_move_1", place, p.origin, -4.0, 0.05, 0.85)
	Sfx.play_from("water_splash_1", place, p.origin, -8.0, 0.05, 0.8)
	Voice.grunt("rook", "effort", {"at": acts.rig, "db": -3.0})
	heaves.landed.connect(_splashes)
	while not heaves.over:
		await ticked
	await _secs(0.22)
	heaves.hands_back()
	acts.bow(14.0, 1.1)
	await _secs(0.9)
	acts.look(l.bone_pos("head"))
	await _secs(1.5)
	acts.look(lost.bone_pos("head"))
	await _secs(1.0)
	# And the other one up out of it.
	acts.let_go("r", 0.01)
	_stands(s.origin, atan2(s.basis.z.x, s.basis.z.z))
	_boots(false)
	acts.play(acts.stand, 0.0, 0.0)
	acts.bow(0.0, 0.01)
	look_from(Vector3(p.origin.x, w.y + 0.95, p.origin.z) - f * 0.2 - p.basis.z.normalized() * 2.9 + f * 1.5, Vector3(p.origin.x, w.y + 0.72, p.origin.z) - f * 0.3, 42.0, 0.01)
	await carry.take()
	if not is_inside_tree():
		return
	await _secs(0.4)
	await hud.fade_out(0.5)
	_goes_home()


func _splashes(at_: Vector3, speed: float) -> void:
	Sfx.play_from("water_splash_2", place, at_, -9.0 + minf(speed, 3.0) * 2.0, 0.05, 0.7)


## What there is of Fives-Two for Lobe to lie on.
func _under_him() -> Array:
	return UNDER.map(func(e: Array) -> Array: return [lost.bone_pos(e[0]), lost.bone_pos(e[1]), e[2]])


# ================================================================ home

## Straight to it (a checkpoint): he has him.
func _from_the_pool() -> void:
	busy = true
	held = true
	for i in 6:
		await get_tree().process_frame
	you.rig.visible = false
	acts.rig.visible = true
	rigs["rook"] = acts.rig
	var s := carry.stand(_where_he_lies())
	await RidgeHeave.new(acts, dead.lobe, s.basis.z.normalized(), _ground, _under_him()).done_already()
	_stands(s.origin, atan2(s.basis.z.x, s.basis.z.z))
	_goes_home()


func _goes_home() -> void:
	at = 3
	_mark()
	for w in watches:
		w.visible = false
		w.queue_free()
	watches.clear()
	_look.clear()
	# (the way he came, the other way round, and as far as Hole Four: from there on it's the same again)
	home = PackedVector2Array()
	var five: PackedVector2Array = (place.ways["five"] as PackedVector2Array).duplicate()
	five.reverse()
	home.append(five[0] + Vector2(-0.4, 1.3))
	home.append_array(_beside(five).slice(1))
	var h4: Vector3 = place.holes["four"]
	home.append(Vector2(h4.x + 1.2, h4.z - 3.0))
	home.append(Vector2(h4.x - 1.8, h4.z - 2.6))
	_gone = 0.0
	var d := (home[1] - home[0]).normalized()
	_stands(Vector3(home[0].x, 0, home[0].y), atan2(d.x, d.y))
	acts.gait = "heavy"
	acts.pace = 1.28
	if not carry.has:
		carry.learn()
	carry.hold()
	rigs["fives"] = lost
	_shot = {}
	_shot_k = 0.0
	hud._goal.modulate.a = 1.0
	eye.yaw = atan2(-d.x, -d.y)
	eye.pitch = -0.12
	_as_him()
	eye.snap(you)
	_homewards = true
	busy = false
	hud.goal(GOALS[3])
	hud.fade_in(1.0)


## Along the stakes, a step to the side of every one.
static func _beside(way: PackedVector2Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in way.size():
		var a := (way[i] - way[i - 1]).normalized() if i > 0 else (way[1] - way[0]).normalized()
		var b := (way[i + 1] - way[i]).normalized() if i < way.size() - 1 else a
		var n := -(a + b).normalized().orthogonal()
		out.append(way[i] + n * BESIDE / maxf(0.7, -n.dot(a.orthogonal())))
	return out


## The camera goes round him, wherever the other rig has him.
func _as_him() -> void:
	you.pos = acts.rig.position
	you.yaw = acts.yaw
	you.speed = acts.speed
	you.crouched = false


func _carries(dt: float) -> void:
	clock += dt
	var h := _hand()
	var w := eye.flat(h) if not busy else Vector3.ZERO
	var long := CrewPaths.length(home)
	var here := _gone + (acts.gone if acts.busy() else 0.0)
	var a := CrewPaths.at(home, minf(here, long))
	var b := CrewPaths.at(home, minf(here + 1.0, long))
	var on := (b - a).normalized()
	# (the last of it he walks by himself: that's what they see from the trench)
	var goes := w.x * on.x + w.z * on.y > 0.2 or _said.has("trench")
	if goes and not acts.busy():
		var rest := _rest_of(here)
		if not rest.is_empty():
			acts.go(rest)
			_part_way = CrewPaths.length(acts.way)
	elif goes and acts.busy() and acts.total < _part_way - 0.01:
		acts.total = _part_way
	elif not goes and acts.busy() and acts.total >= _part_way - 0.01:
		acts.total = minf(acts.total, acts.gone + acts.speed * acts.speed / (2.0 * VetFieldsMan.BRAKE) + 0.10)
	var was := acts.gone
	var walked := acts.busy()
	acts.tick(dt)
	carry.tick(dt)
	if sgt_hurt != null:
		sgt_hurt.tick(dt)
	if walked and not acts.busy():
		_gone += maxf(acts.gone, was)
	_as_him()
	place.tick(dt)
	_telephone(dt)
	eye.tick(you, dt)
	_camera(dt)
	_talk(dt)
	if here < 2.0 and not acts.busy() and not busy:
		hud.prompt("W", "Carry him home")
	else:
		hud.prompt()
	if here > 9.0 and _once("asks"):
		talk([["fives", "The man with the blanket. What does he say?"], 1.4, ["rook", "Later."]])
	if here > long - 9.0 and _said.has("asks") and not talking() and _once("trench"):
		_in_sight()


func _rest_of(from: float) -> Array:
	var out := []
	var gone := 0.0
	for i in home.size() - 1:
		var l := home[i].distance_to(home[i + 1])
		if gone + l > from + 0.3:
			out.append(home[i + 1])
		gone += l
	return out


## From the trench: something white in the fog, and there are two of them.
func _in_sight() -> void:
	busy = true
	await hud.fade_out(1.0)
	var way: PackedVector2Array = place.ways["three"]
	home = _beside(PackedVector2Array([way[3], way[2], way[1], way[0]]))
	home[3] = Vector2(-26.6, -3.9)
	_gone = 0.0
	acts.doing = VetFieldsMan.STAY
	var d := (home[1] - home[0]).normalized()
	_stands(Vector3(home[0].x, 0, home[0].y), atan2(d.x, d.y))
	carry._at = {}
	acts.go(_rest_of(0.0))
	_part_way = CrewPaths.length(acts.way)
	var l: Vector3 = place.ladder
	_sergeant()
	var by := Transform3D(Basis(Vector3.UP, PI * 0.5 - 0.1), Vector3(l.x - 0.52, place.lie(l.x - 0.52, l.z + 0.9), l.z + 0.9))
	if sgt_hurt != null:
		# (up on one leg, one hand on the ladder and the other on the wall)
		sgt_hurt.props(by, [Vector3(l.x - 0.03, l.y + 1.22, l.z + 0.25), Vector3(0.45, 0.80, -0.40), Vector3(0.1, 0.15, -1.0), 0.7],
			[Vector3(l.x - 0.02, l.y + 1.16, l.z + 1.32), Vector3(0.95, 0.10, 0.1), Vector3.DOWN, 0.35])
	else:
		sgt.transform = by
		sgt.play_anim("gest/idle_neutral", 0.0, 1.0)
	if lantern.is_empty():
		lantern = RidgeKit.lantern(place, place, 1.5, 5.5, true)
	(lantern.node as Node3D).position = Vector3(l.x - 0.18, place.lie(l.x + 0.5, l.z) + 0.06, l.z + 1.75)
	hud.goal("")
	hud.prompt()
	look_from(Vector3(l.x - 1.55, l.y + 1.86, l.z + 1.75), Vector3(l.x + 4.0, l.y + 1.78, l.z - 0.35), 40.0, 0.01)
	_said["watch"] = true
	hud.fade_in(1.6)
	var tw := create_tween()
	tw.tween_interval(8.4)
	tw.tween_callback(func() -> void:
		await hud.fade_out(1.8)
		_end({"how": "won", "found": tracks.found.size()}))


func later() -> Array:
	return super() + [CineKit.shader_mat(LiveSet.PANE, {}), CineKit.shader_mat(SoiWatch.BEAM, {})]


## (a test: straight into one of them, once everybody lies where he should)
func _settle_then(what: Callable) -> void:
	for i in 8:
		await get_tree().process_frame
	what.call()
