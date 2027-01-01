class_name BriefLife
extends Node3D
## Everybody in the briefing's hangar who has nothing to do with the briefing
## (CineBrief): a recon walker that goes by close to the camera and one far
## off, clones on the run, a deck officer who waves a ship in, the last two
## men into the gunship, and whoever is about in the dark behind the others.
##
## Seven people in all, and most of them have several parts (_cast): a man who
## is out of the picture is put somewhere else for his next one. All of it
## goes by the scene's clock.
##
## Space: the scene's (see CineBrief).

## ---------------------------------------------------------------- the walkers

## [where the ankle of its right foot is as that foot comes down, the second
## it does, the way it goes (degrees, 90 = along +x), its size, how fast its
## clock runs, seen from, seen till]
const NEAR := [Vector3(1.546, 0.0, 16.277), 3.09, 73.9, 0.93, 1.0, 0.0, 6.73]
const FAR := [Vector3(11.0, 0.0, -10.6), 1.30, 84.0, 0.93, 1.08, 0.0, 6.73]

## ---------------------------------------------------------------- the men

## The runs (assets/anims/run.res), and how fast the ground goes by under
## each while a boot is on it (m/s, measured on the clip).
const RUNS := {"run/drive_gun": 4.1, "run/low_gun": 4.35, "run/pump_gun": 4.35, "run/steady_gun": 3.55, "run/neat_gun": 3.3, "run/spring_gun": 3.0,
	"run/roll_gun": 3.35, "walk/carry": 1.1, "walk/pad": 1.13, "act/walk": 1.68}

## The far shafts of light somebody passes under: [from, till, where, how bright].
const UNDER := [[0.0, 4.3, Vector3(17.2, 0.0, -7.2), 34.0], [64.3, 65.9, Vector3(-10.5, 0.0, -9.0), 26.0], [64.9, 68.3, Vector3(4.5, 0.0, -43.0), 30.0]]

var near: ReconWalker
var far: ReconWalker
var plain := ""                 ## how a clone looks who is nobody in particular
var last: Array = []                  ## the looks of the two who go aboard last, if they aren't plain
var men: Array = []                   ## [{rig, feet, legs, parts: [[from, till, legs, what he holds], ...]}]
var officer: Dictionary = {}
var _pool: Array[SpotLight3D] = []
var _rim: SpotLight3D
var _over: Array[SpotLight3D] = []
var _late: Late


## Runs after every man's own clip has been laid on him.
class Late extends Node:
	var does := Callable()

	func _init() -> void:
		process_priority = 9

	func _process(_d: float) -> void:
		does.call()


## The boots of a man at a run. The ball of a boot that has come down stays on
## the very spot until it leaves it again, whatever the clip slides it by, and
## the leg gets that back while the boot is in the air.
class Treads extends RefCounted:
	const DOWN := 0.030            ## a toe this near the deck has come down...
	const UP := 0.050              ## ...and has left it once it is this high
	const SLOW := 1.6              ## ...or goes along faster than this (m/s): it swings by low
	const BACK := 0.055            ## how fast what it was held by dies away (seconds)
	var rig: TrooperRig
	var _feet := {}

	func _init(the_rig: TrooperRig) -> void:
		rig = the_rig
		let_go()

	func let_go() -> void:
		for s in ["l", "r"]:
			_feet[s] = {"down": false, "off": Vector3.ZERO, "yaw": 0.0, "at": Vector3.ZERO, "way": 0.0, "was": Vector3.INF}

	func frame(dt: float) -> void:
		var heading := rig.global_rotation.y
		for s: String in _feet:
			var f: Dictionary = _feet[s]
			if dt <= 0.0:
				if f.has("to"):
					rig.put_foot(s, f.to, 1.0, f.lies)
				continue
			var ankle := rig.bone_pos(s + "_foot")
			var toe := rig.bone_pos(s + "_toe")
			var lies := rig.bone_basis(s + "_foot")
			var pace := Vector2(toe.x - (f.was as Vector3).x, toe.z - (f.was as Vector3).z).length() / dt if (f.was as Vector3).is_finite() else 0.0
			f.was = toe
			var down: bool = toe.y < (UP if f.down else DOWN) and pace < SLOW * (1.6 if f.down else 1.0)
			if down and not f.down:
				f.at = toe + (f.off as Vector3)
				f.way = heading + float(f.yaw)
			f.down = down
			if down:
				f.off = Vector3((f.at as Vector3).x - toe.x, 0.0, (f.at as Vector3).z - toe.z)
				f.yaw = wrapf(float(f.way) - heading, -PI, PI)
			else:
				f.off = (f.off as Vector3) * exp(-dt / BACK)
				f.yaw = float(f.yaw) * exp(-dt / BACK)
			var turn := Basis(Vector3.UP, float(f.yaw))
			var on := toe + (f.off as Vector3)
			on.y = maxf(on.y, 0.0)
			f["to"] = on + turn * (ankle - toe)
			f["lies"] = turn * lies
			rig.put_foot(s, f.to, 1.0, f.lies)


## `last_two`: how the two look who go aboard last · `whose`: a trooper as the
## others about the hangar are.
static func make(last_two := [], whose := CineBrief.PLAIN) -> BriefLife:
	var out := BriefLife.new()
	out.name = "Life"
	out.plain = TrooperRig.look_for(whose)
	if last_two.any(func(look: String) -> bool: return look != out.plain):
		out.last = last_two
	return out


func _ready() -> void:
	near = _walker(NEAR, 1)
	far = _walker(FAR, 2)
	_shade[near] = _under_shade(near)
	_shade[far] = _under_shade(far)
	# (the far one's rider keeps the light he has: he is what is seen of it)
	for g: MeshInstance3D in far.rider.find_children("*", "MeshInstance3D", true, false):
		g.material_overlay = null
	(_shade[near] as ShaderMaterial).set_shader_parameter("low", 0.35)
	# (its cab's pale plates are darker still)
	var cab := (_shade[near] as ShaderMaterial).duplicate() as ShaderMaterial
	cab.set_shader_parameter("dark", CAB_SHADE)
	(near.cab as MeshInstance3D).material_overlay = cab
	for i in 4:
		men.append(_man(TrooperRig.create(CineBrief.CLONE, Color.WHITE, plain, true)))
	officer = _man(_deck_officer())
	men.append(officer)
	# (they are men of their own, unless they are plain as well)
	for look: String in last:
		men.append(_man(TrooperRig.create(CineBrief.CLONE, Color.WHITE, look, true)))
	_cast()
	# (one lamp over the officer, in two: what the deck gets of it is far more than he does)
	for on_deck in [true, false]:
		var l := SpotLight3D.new()
		l.look_at_from_position(OFFICER + HIS_RIGHT * 2.3 + Vector3(0.35, 6.5, -0.2), OFFICER + HIS_RIGHT * 0.75, Vector3.BACK)
		l.light_color = Color("e9edf2")
		l.light_energy = 130.0 if on_deck else 21.0
		l.light_cull_mask = 1 if on_deck else HIS_LAYER
		l.spot_range = 11.0
		l.spot_angle = 13.5
		l.spot_angle_attenuation = 2.2
		l.shadow_enabled = on_deck
		l.shadow_blur = 1.2
		add_child(l)
		_pool.append(l)
	for who: Node3D in [near, men[0].rig]:
		for g: VisualInstance3D in who.find_children("*", "VisualInstance3D", true, false):
			if not String(g.name).begins_with("Toe") and not String(g.name).begins_with("Claw"):
				g.layers |= CLOSE_LAYER
	for g: VisualInstance3D in officer.rig.find_children("*", "VisualInstance3D", true, false):
		g.layers = HIS_LAYER
	for i in 4:
		for g: VisualInstance3D in men[i].rig.find_children("*", "VisualInstance3D", true, false):
			g.layers |= FAR_LAYER
	# (the lit hall behind whoever goes by close: a thin edge of light on him)
	_rim = SpotLight3D.new()
	_rim.light_color = Color("a9b7d2")
	_rim.light_energy = 22.0
	_rim.light_cull_mask = CLOSE_LAYER
	_rim.spot_range = 9.0
	_rim.spot_angle = 40.0
	_rim.light_specular = 0.5
	add_child(_rim)
	# (what comes down on whoever is under one of the far shafts of light)
	for i in 2:
		var l := SpotLight3D.new()
		l.light_color = Color("e9edf2")
		l.light_cull_mask = FAR_LAYER | HIS_LAYER
		l.spot_range = 16.0
		l.spot_angle = 22.0
		l.spot_angle_attenuation = 1.6
		add_child(l)
		_over.append(l)
	_late = Late.new()
	_late.does = _after
	add_child(_late)


## No lamp of the hall reaches whoever goes by between them and the camera, and
## what little there is everywhere would show him grey: so much of it is taken
## off him again (0 none, 1 all), and by the deck `low` more of what is left.
## `into`: what is left of him then, where that isn't black but haze.
const SHADE := "
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, shadows_disabled, fog_disabled;
uniform float dark = 0.0;
uniform float low = 0.0;
uniform vec3 into = vec3(0.0);
varying float high;
void vertex() { high = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y; POSITION = PROJECTION_MATRIX * vec4((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz * 0.9994, 1.0); }
void fragment() { ALBEDO = into; ALPHA = 1.0 - (1.0 - dark) * (1.0 - low * (1.0 - smoothstep(0.1, 1.5, high))); }
"
const NEAR_SHADE := 0.22
const CAB_SHADE := 0.62
const FAR_SHADE := 0.45
const HAZE := Vector3(0.150, 0.148, 0.150)          ## the lit air in the gunship's bay, and under a shaft of light
static var _shade_code: Shader
var _shade := {}                      # who -> the material that lies over all of him


static func _under_shade(who: Node3D) -> ShaderMaterial:
	if _shade_code == null:
		_shade_code = Shader.new()
		_shade_code.code = SHADE
	var m := ShaderMaterial.new()
	m.shader = _shade_code
	m.render_priority = 1
	for g: MeshInstance3D in who.find_children("*", "MeshInstance3D", true, false):
		if g.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
			g.material_overlay = m
	return m


func _walker(how: Array, number: int) -> ReconWalker:
	var w := ReconWalker.make(true, "", number)
	w.transform = _stood(how)
	add_child(w)
	return w


static func _stood(how: Array) -> Transform3D:
	var turn := Basis(Vector3.UP, deg_to_rad(float(how[2])))
	var size := float(how[3])
	return Transform3D(turn.scaled(Vector3.ONE * size), (how[0] as Vector3) - turn * Vector3(-ReconWalker.TRACK * size, 0.0, 0.0))


func _man(rig: TrooperRig) -> Dictionary:
	rig.anim_set = "loco"
	rig.head_free = 0.0
	add_child(rig)
	for mi: MeshInstance3D in rig.find_children("*", "MeshInstance3D", true, false):
		mi.extra_cull_margin = 1.5 / maxf(1.0, mi.global_basis.get_scale().x)
	var feet := CineSteps.Feet.new(rig, self)
	feet.ground = Callable(CineBrief, "deck_at")
	feet.over = Callable(CineBrief, "over_deck")
	feet.whole = true
	return {"rig": rig, "feet": feet, "treads": Treads.new(rig), "legs": [], "leg": 0, "climbs": Climbs.new(rig, feet), "feet_from": 0.0, "parts": [], "part": -1}


## ---------------------------------------------------------------- their ways

## A run in a straight line, or along a curve (four points: x, z), begun at the
## second `at`: `pace` how fast he goes (m/s), `beat` how far into his stride
## he sets out.
static func _runs(run: String, pts: Array, at: float, pace: float, beat := 0.0) -> Dictionary:
	var clip := run if RUNS.has(run) else "run/%s_gun" % run
	var per := 1.0 / float(RUNS[clip])
	if pts.size() == 2:
		pts = [pts[0], (pts[0] as Vector2).lerp(pts[1], 0.333), (pts[0] as Vector2).lerp(pts[1], 0.667), pts[1]]
	var leg := {"kind": "path", "clip": clip, "t0": at, "v0": pace, "v1": pace, "per": per, "y": 0.0, "blend": 0.0, "run": true, "pts": pts, "treads": {"len": 1.0, "l": [9.0, 9.0], "r": [9.0, 9.0]}}
	CineHangar._measure(leg)
	leg["c1"] = CineSteps.length(clip) * (40.0 + beat) + float(leg.len) * per
	leg["t1"] = at + CineHangar._takes(leg)
	return leg


static func _stays(clip: String, x: float, z: float, yaw: float, phase := 0.0, rate := 1.0) -> Dictionary:
	return {"kind": "stand", "clip": clip, "t0": -1.0, "at": CineHangar._at(x, z, deg_to_rad(yaw), 0.0), "phase": phase, "rate": rate, "blend": 0.0}


## The two recordings of a step up onto something (assets/anims/board.res), by
## seconds into them: when each boot is down (`l`, `r`), when the first boot goes
## up onto it and the second after it (`first`, `second`: whose, from, till), when
## his hips do, how far ahead its edge should be (metres), how far to his left
## his middle is there, where the clip is left, and where in the walk he goes on.
const UPS := {
	"board/step_up": {"l": [[-1.0, 0.72], [1.36, 9.0]], "r": [[0.66, 1.57]], "first": ["l", 0.74, 1.04], "second": ["r", 1.52, 1.82], "hips": [1.25, 1.95], "edge": 1.17, "x": 0.04, "over": 1.90, "on": 0.86},
	"board/step_up_2": {"l": [[0.66, 1.64]], "r": [[-1.0, 0.74], [1.43, 9.0]], "first": ["r", 0.76, 1.06], "second": ["l", 1.58, 1.90], "hips": [1.30, 2.02], "edge": 1.17, "x": -0.09, "over": 1.97, "on": 0.27},
}
const MADE_FOR := 0.36                ## how high what they step onto is there
## His rifle in both hands, and his walk with it: its boots' times.
const PORT := "shuttle/walk_rifle"
const PORT_TREADS := {"len": 1.20, "l": [0.58, 1.17], "r": [1.18, 1.76]}


## Up into the gunship: he crosses her sill at `x` going `yaw`, and is `c` seconds
## into the recording at `t`, played at `rate`. Then he walks to `to`, where he
## faces `ends`, and stands.
static func _boards(clip: String, x: float, yaw: float, t: float, c: float, rate: float, to: Vector2, ends: float) -> Array:
	var how: Dictionary = UPS[clip]
	var turn := Basis(Vector3.UP, deg_to_rad(yaw))
	var floor_up := CineBrief.deck_at(x, CineBrief.SILL_Z - 0.5)
	var edge := Vector3(x, 0.0, CineBrief.EDGE + CineBrief.SLANT * x + CineBrief.ROUND)
	var over := float(how.over)
	var up := CineHangar._clip_leg(clip, t - c / rate, rate, 0.0, over, Transform3D(turn, edge - turn * Vector3(float(how.x), 0.0, float(how.edge))), 0.0)
	up["lift"] = [how.hips[0], how.hips[1], floor_up - CineSteps.root_at(clip, over).origin.y]
	up["more"] = floor_up - MADE_FOR
	var here := CineHangar._clip_at(up, over)
	var a := CineHangar._flat(here)
	var way := Vector2(sin(deg_to_rad(ends)), cos(deg_to_rad(ends)))
	var reach := a.distance_to(to)
	var speed := float(CineMoves.note(PORT, "speed"))
	var walk := {"kind": "path", "clip": PORT, "t0": float(up.t1), "v0": 0.62 * rate, "v1": 0.45, "peak": 1.15, "rise": 0.35, "slow": 0.6, "per": 1.0 / speed, "y": floor_up, "blend": 0.0,
		"pts": [a, a + CineHangar._ahead(here) * reach * 0.40, to - way * reach * 0.35, to], "treads": PORT_TREADS}
	CineHangar._measure(walk)
	walk["c1"] = float(PORT_TREADS.len) * 20.0 + float(how.on) + float(walk.len) * float(walk.per)
	walk["t1"] = float(walk.t0) + CineHangar._takes(walk)
	return [up, walk, {"kind": "stand", "clip": "idle", "t0": float(walk.t1), "at": CineHangar._at(to.x, to.y, deg_to_rad(ends), floor_up), "blend": 0.3}]


## The boots of a man on his way up into the gunship, whose clips say when each
## of them is down: it stands on the tip of its toe, on the spot where that came
## down, and rolls over it. What a boot in the air was held by dies away.
class Climbs extends RefCounted:
	const BACK := 0.09
	const TOE := 0.02
	var rig: TrooperRig
	var ends: CineSteps.Feet       ## (it knows where the tip and the heel of a boot are)
	var _feet := {}
	var _clip := ""
	var _bones := PackedInt32Array()       # all but his fingers
	var _hips := 0
	var _was: Array = []                   # how they were a frame ago, and two
	var _off := {}                         # bone -> [how far off his new clip it was, how fast that was going]
	var _since := 0.0

	func _init(the_rig: TrooperRig, knows: CineSteps.Feet) -> void:
		rig = the_rig
		ends = knows
		let_go()

	func let_go() -> void:
		for s in ["l", "r"]:
			_feet[s] = {"down": false, "off": Vector3.ZERO, "pace": Vector3.ZERO, "goes": Vector3.ZERO, "new": false, "yaw": 0.0, "at": Vector3.ZERO, "way": 0.0}
		_clip = ""
		_was = []
		_off = {}

	## From one clip into the next on his own momentum, before his boots are put
	## anywhere (BodyLayer does it after that, and takes them along).
	func ease_over(dt: float, clip: String, over: float) -> void:
		var sk := rig.skeleton()
		if _bones.is_empty():
			_hips = sk.find_bone(BodyLayer.VB + "Pelvis")
			for i in sk.get_bone_count():
				if not "Finger" in sk.get_bone_name(i):
					_bones.append(i)
		if dt > 0.0 and clip != _clip and _was.size() == 2:
			_off = {}
			_since = 0.0
			for k in _bones.size():
				var now := sk.get_bone_pose_rotation(_bones[k]).inverse()
				var a := BodyLayer._turn_of((_was[0][k] as Quaternion) * now)
				_off[_bones[k]] = [a, ((a - BodyLayer._turn_of((_was[1][k] as Quaternion) * now)) / dt).limit_length(8.0)]
			var p := sk.get_bone_pose_position(_hips)
			_off["hips"] = [(_was[0][-1] as Vector3) - p, ((_was[0][-1] as Vector3) - (_was[1][-1] as Vector3)) / dt]
		_clip = clip
		_since += dt
		var w := 4.3 / over
		var e := exp(-w * _since)
		var a := (1.0 + w * _since + 0.5 * w * w * _since * _since) * e
		var b := (_since + w * _since * _since) * e
		for i: Variant in _off:
			var o: Vector3 = _off[i][0] * a + _off[i][1] * b
			if i is String:
				sk.set_bone_pose_position(_hips, sk.get_bone_pose_position(_hips) + o)
			elif o.length() > 0.0001:
				sk.set_bone_pose_rotation(i, (Quaternion(o.normalized(), o.length()) * sk.get_bone_pose_rotation(i)).normalized())
		if dt > 0.0:
			var here := []
			for i in _bones:
				here.append(sk.get_bone_pose_rotation(i))
			here.append(sk.get_bone_pose_position(_hips))
			_was = [here] if _was.is_empty() else [here, _was[0]]
	## `down`: which boots stand, `more`: how much higher than its clip has it
	## each boot is.
	func frame(dt: float, down: Dictionary, more: Dictionary) -> void:
		var heading := rig.global_rotation.y
		var new := _since <= dt and not _off.is_empty()
		for s: String in _feet:
			var f: Dictionary = _feet[s]
			if dt <= 0.0 and f.has("to"):
				rig.put_foot(s, f.to, 1.0, f.lies)
				continue
			var up := Vector3.UP * float(more.get(s, 0.0))
			var ankle := rig.bone_pos(s + "_foot") + up
			var toe := rig.bone_pos(s + "_toe") + up
			var lies := rig.bone_basis(s + "_foot")
			var was: Vector3 = f.off
			if bool(down[s]):
				if not bool(f.down):
					f.at = toe + was
					f.at.y = CineBrief.deck_at(f.at.x, f.at.z) + TOE
					f.way = heading + float(f.yaw)
				# (its height comes to rest a moment later than its place)
				f.off = Vector3(f.at.x - toe.x, lerpf(f.at.y - toe.y, was.y, exp(-dt / 0.035)), f.at.z - toe.z)
				f.pace = (f.off - was) / maxf(dt, 0.001)
				f.yaw = wrapf(float(f.way) - heading, -PI, PI)
			else:
				if new and f.has("on"):
					# (another clip: he goes on from where it is, as fast as it goes)
					f.off = f.on + f.goes * dt - toe
				else:
					if f.new:
						f.pace = f.goes - (toe - f.toe) / dt
					# (gone soon, and without a jerk)
					var w := 1.0 / BACK
					var e := exp(-w * dt)
					var v: Vector3 = f.pace + f.off * w
					f.pace = (f.pace - v * w * dt) * e
					f.off = (f.off + v * dt) * e
				f.yaw = float(f.yaw) * exp(-dt / BACK)
			f.down = down[s]
			var turn := Basis(Vector3.UP, float(f.yaw))
			var on := toe + (f.off as Vector3)
			var to := on + turn * (ankle - toe)
			# (neither its tip nor its heel goes into what is under it)
			var sinks := 0.0
			for end: Vector3 in ends._boot_ends(s):
				var at := to + turn * (end + up - ankle)
				sinks = maxf(sinks, CineBrief.deck_at(at.x, at.z) - at.y)
			if f.has("on") and dt > 0.0 and not new:
				f.goes = (on - f.on) / dt
			f["on"] = on
			f["toe"] = toe
			f["new"] = new
			f["to"] = to + Vector3.UP * sinks
			f["lies"] = turn * lies
			rig.put_foot(s, f.to, 1.0, f.lies)


## Where his boots are in the stretch he is on now.
func _climb(m: Dictionary, dt: float) -> void:
	var rig: TrooperRig = m.rig
	var leg: Dictionary = m.legs[int(m.leg)]
	var c := rig.clip_time()
	var down := {"l": true, "r": true}
	var more := {}
	if leg.has("more"):
		var how: Dictionary = UPS[leg.clip]
		for s: String in down:
			down[s] = (how[s] as Array).any(func(w: Array) -> bool: return c >= float(w[0]) and c < float(w[1]))
		for which in ["first", "second"]:
			more[how[which][0]] = float(leg.more) * TrooperRig.ease(c, float(how[which][1]), float(how[which][2]))
	elif leg.has("treads"):
		var long := float(PORT_TREADS.len)
		for s: String in down:
			var w: Array = PORT_TREADS[s]
			down[s] = c >= float(w[0]) and c < float(w[1]) or c + long < float(w[1])
	(m.climbs as Climbs).ease_over(dt, String(leg.clip), 0.3)
	(m.climbs as Climbs).frame(dt, down, more)


const OFFICER := Vector3(5.03, 0.0, 17.39)
const HIS_LAYER := 1 << 12              ## what his own lamp shines on
const CLOSE_LAYER := 1 << 13            ## what is close to the camera
const FAR_LAYER := 1 << 14              ## who is far off
const OFFICER_YAW := -165.0
const HIS_RIGHT := Vector3(0.547, 0.0, 0.837)       ## to the right of him in the picture


## Who does what: [from, till, the stretches of his way, what is in his hands:
## "gun" his rifle as the clip has it, "trail" his rifle in one hand, "port" in
## both on his way up into the gunship, "box" a
## box in both, "pad" a datapad, "wave" he waves a ship in, how much shade is on
## him: [[second, how much], ...], how far he bends forward (degrees), how much
## more shade by the deck].
func _cast() -> void:
	var v := func(x: float, z: float) -> Vector2: return Vector2(x, z)
	# ---- three across the light far off, each with a run of his own
	men[0].parts.append([0.0, 4.0, [_runs("pump", [v.call(9.6, -7.0), v.call(29.0, -8.4)], 0.0, 4.75, 0.0)], "gun", [[0.0, 0.12]], 13.0])
	men[1].parts.append([0.0, 4.2, [_runs("low", [v.call(8.2, -8.0), v.call(27.7, -8.8)], 0.0, 4.75, 0.31)], "gun", [[0.0, 0.12]], 17.0])
	men[2].parts.append([0.0, 4.4, [_runs("steady", [v.call(7.1, -6.4), v.call(26.6, -7.4)], 0.0, 4.2, 0.90)], "gun", [[0.0, 0.12]], 12.0])
	# ---- one past the camera in the dark
	men[0].parts.append([4.1, 6.73, [_runs("drive", [v.call(-3.79, 11.82), v.call(-1.45, 15.36), v.call(0.87, 18.21), v.call(4.21, 19.12)], 4.14, 4.01, 0.15)], "gun", [[0.0, 0.25], [5.4, 0.25], [6.0, 0.55]], 33.0, 0.9])
	# ---- the officer
	var stood := _stays("hub/unarmed_idle", OFFICER.x, OFFICER.z, OFFICER_YAW, 3.1)
	stood["at"] = CineHangar._at(OFFICER.x, OFFICER.z, deg_to_rad(OFFICER_YAW), TALLER)
	officer.parts.append([0.0, 1.1, [stood], "wave"])
	# ---- somebody with a list at the crates behind the others, and two who go by beyond him, one with a box
	var at_crates := _stays("walk/reading", -11.75, -7.75, 92.0, 0.8)
	officer.parts.append([35.08, 40.3, [at_crates], "pad"])
	men[1].parts.append([35.08, 39.7, [_runs("walk/carry", [v.call(-18.0, -7.25), v.call(-11.0, -12.9)], 34.9, 1.22, 0.2)], "box"])
	men[2].parts.append([35.08, 39.7, [_runs("act/walk", [v.call(-20.2, -6.9), v.call(-12.4, -13.4)], 34.9, 1.31, 0.55)], "trail"])
	# ---- the last two into the gunship
	var aboard := [men[0], men[1]] if last.is_empty() else men.slice(-2)
	aboard[0].parts.append([59.08, 61.55, _boards("board/step_up_2", 1.38, 206.0, 59.26, 0.75, 1.28, Vector2(2.40, -4.10), 130.0), "port", [[59.1, 0.28], [59.9, 0.45], [60.5, 0.63], [61.2, 0.74]]])
	aboard[1].parts.append([59.08, 61.62, _boards("board/step_up", 0.49, 205.0, 59.26, 1.15, 1.35, Vector2(0.95, -3.80), 125.0), "port", [[59.1, 0.28], [59.5, 0.45], [60.1, 0.63], [61.4, 0.74]]])
	# ---- far off as the camera swings round after them
	officer.parts.append([64.3, 65.9, [_stays("walk/reading", -10.35, -10.1, 40.0, 2.0)], "pad", [[64.3, 0.8]]])
	men[3].parts.append([64.3, 65.9, [_runs("act/walk", [v.call(-9.0, -8.3), v.call(-13.4, -7.7)], 64.3, 1.1, 0.3)], "trail", [[65.0, 0.12]]])
	for i in 3:
		var from := Vector2([5.8, 7.7, 9.2][i], [-43.3, -42.7, -43.5][i])
		men[i].parts.append([64.9, 68.3, [_runs(["spring", "roll", "neat"][i], [from, from + Vector2(-13.0, 0.5)], 64.9, 2.55 + 0.1 * i, [0.0, 0.62, 0.27][i])], "gun", [[65.5, 0.12]], [12.0, 16.0, 10.0][i]])


## ---------------------------------------------------------------- the officer

## Grey-blue under a deck crew's yellow and brown vest, a cap with a yellow
## band.
static func _deck_officer() -> TrooperRig:
	var who: Dictionary = {}
	for w: Dictionary in VetFolk.WHO:
		if w.id == "worker1":
			who = w.duplicate()
	var mine := ["4d5258", "2d2f33", "20150f", "7d848c", "5a5e62", "1f1b1a", "2e2118", "d79a22", "20150f"]
	var looks: Array = (who.looks as Array).duplicate()
	while looks.size() < 9:
		looks.append(mine)
	looks.append(mine)
	who["looks"] = looks
	who["size"] = 1.075
	who["dust"] = 0.25
	var r := TrooperRig.new()
	r.armed = false
	r.outfit = "scientist"
	r._model = VetFolk.figure(r, who, 9)
	r.add_child(r._model)
	_vest(r._model.get_node("Skeleton3D/town_mesh"))
	return r


## His jacket's body becomes a vest: the mesh gets a second set of places,
## where each of its corners is as he stands at rest (metres, w: how much of it
## goes with his trunk rather than an arm), and its colours go by that. He is
## made slimmer on the way.
static func _vest(m: MeshInstance3D) -> void:
	var sk: Skeleton3D = m.get_parent()
	var was: ArrayMesh = m.mesh
	var out := ArrayMesh.new()
	var arm := {}
	for b in m.skin.get_bind_count():
		var bone := m.skin.get_bind_bone(b)
		var called := String(m.skin.get_bind_name(b)) if bone < 0 else sk.get_bone_name(bone)
		arm[b] = false
		for part in ["Arm", "Fore", "Bicep", "Shoulder", "Hand", "Finger"]:
			arm[b] = arm[b] or called.contains(part)
	var back := sk.transform.affine_inverse()
	var joints := {}
	for b in sk.get_bone_count():
		for k in ["L_Thigh", "L_Calf", "L_Foot", "R_Thigh", "R_Calf", "R_Foot", "L_UpperArm", "L_Forearm", "L_Hand", "R_UpperArm", "R_Forearm", "R_Hand"]:
			if sk.get_bone_name(b).ends_with(k):
				joints[k] = sk.transform * sk.get_bone_global_rest(b).origin
	for i in was.get_surface_count():
		var a := was.surface_get_arrays(i)
		var at: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var bones: PackedInt32Array = a[Mesh.ARRAY_BONES]
		var weights: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
		var per := bones.size() / at.size()
		var rest := PackedFloat32Array()
		rest.resize(at.size() * 4)
		for k in at.size():
			var p := sk.transform * at[k]
			var w := 1.0
			for j in per:
				if arm[bones[k * per + j]]:
					w -= weights[k * per + j]
			rest[k * 4] = p.x
			rest[k * 4 + 1] = p.y
			rest[k * 4 + 2] = p.z
			rest[k * 4 + 3] = w
			if i == 0:
				at[k] = back * _slimmer(p, w, joints)
		a[Mesh.ARRAY_CUSTOM0] = rest
		a[Mesh.ARRAY_VERTEX] = at
		if i == 0:
			a[Mesh.ARRAY_INDEX] = _bare_faced(a)
		var how := (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) | (was.surface_get_format(i) & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS)
		out.add_surface_from_arrays(was.surface_get_primitive_type(i), a, [], {}, how)
		out.surface_set_material(i, was.surface_get_material(i))
	m.mesh = out
	var cloth: ShaderMaterial = (m.get_surface_override_material(0) as ShaderMaterial).duplicate()
	var code: String = (cloth.shader as Shader).code
	code = code.replace("varying float rough;", "varying float rough;\nvarying vec4 rest;")
	code = code.replace("rough = COLOR.a;", "rough = COLOR.a;\n\trest = CUSTOM0;")
	code = code.replace("vec3 base = pal[int(zone + 0.5)];", "vec3 base = pal[int(zone + 0.5)];" + VEST)
	var sh := Shader.new()
	sh.code = code
	cloth.shader = sh
	m.set_surface_override_material(0, cloth)


## His mesh's triangles without the dust mask: that is all of his fifth colour.
static func _bare_faced(a: Array) -> PackedInt32Array:
	var own: PackedColorArray = a[Mesh.ARRAY_COLOR]
	var all: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var out := PackedInt32Array()
	for k in range(0, all.size(), 3):
		if floori(own[all[k]].g * 64.0 + 0.5) % 16 != 5:
			out.append_array([all[k], all[k + 1], all[k + 2]])
	return out


## A corner of him at rest, drawn in towards his middle or towards the limb it
## is on (`w`: how much of it goes with his trunk).
static func _slimmer(p: Vector3, w: float, joints: Dictionary) -> Vector3:
	var out := p
	var s := "L_" if p.x > 0.0 else "R_"
	if w <= 0.5:
		var arm := smoothstep(0.24, 0.32, absf(p.x)) * (1.0 - smoothstep(0.53, 0.57, absf(p.x)))
		var on := _on_limb(p, joints[s + "UpperArm"], joints[s + "Forearm"], joints[s + "Hand"], Vector3.AXIS_X)
		return p.lerp(on + (p - on) * 0.80, arm)
	var trunk := smoothstep(0.80, 0.98, p.y) * (1.0 - smoothstep(1.30, 1.46, p.y))
	out.x *= 1.0 - 0.13 * trunk
	out.z = 0.010 + (p.z - 0.010) * (1.0 - 0.27 * trunk)
	var leg := smoothstep(0.10, 0.22, p.y) * (1.0 - smoothstep(0.72, 0.90, p.y))
	if leg > 0.0:
		var on := _on_limb(p, joints[s + "Thigh"], joints[s + "Calf"], joints[s + "Foot"], Vector3.AXIS_Y)
		out.x = lerpf(out.x, on.x + (p.x - on.x) * 0.84, leg)
		out.z = lerpf(out.z, on.z + (p.z - on.z) * 0.86, leg)
	return out


## The point in the middle of a limb of two bones that is as far along `axis` as p.
static func _on_limb(p: Vector3, a: Vector3, b: Vector3, c: Vector3, axis: int) -> Vector3:
	var k := (p[axis] - a[axis]) / (b[axis] - a[axis])
	return a.lerp(b, k) if k < 1.0 else b.lerp(c, (p[axis] - b[axis]) / (c[axis] - b[axis]))


const VEST := "
	float hem = 1.0;
	if (zone < 0.5) {
		vec3 yellow = vec3(0.74, 0.46, 0.045);
		vec3 brown = vec3(0.30, 0.150, 0.062);
		float side = abs(rest.x);
		// (a yoke, a band down either side of his chest and one down his back,
		// two across his belly, a grey patch on his back)
		float bands = rest.z > 0.02 ? step(0.070, side) * step(side, 0.130) : step(side, 0.050);
		vec3 v = mix(brown, yellow, max(step(1.330, rest.y), bands));
		v = mix(v, yellow, step(rest.y, 1.120) * step(1.060, rest.y));
		v = mix(v, yellow, step(rest.y, 0.985) * step(0.925, rest.y));
		v *= 1.0 - 0.6 * step(1.318, rest.y) * step(rest.y, 1.332);
		if (rest.z < 0.0 && side < 0.085 && rest.y > 1.19 && rest.y < 1.30) { v = vec3(0.40, 0.41, 0.42) * (0.75 + 0.25 * step(0.5, fract(side * 34.0))); }
		float on = smoothstep(0.50, 0.56, rest.w);
		hem = 1.0 - 0.55 * (1.0 - smoothstep(0.0, 0.10, abs(rest.w - 0.53)));
		base = mix(mix(base, vec3(0.70, 0.74, 0.78), smoothstep(0.33, 0.36, side)), v, on) * hem;
	} else if (zone > 5.5 && zone < 6.5) {
		base = mix(vec3(0.16, 0.080, 0.034), vec3(0.62, 0.38, 0.040), step(0.42, fract((rest.y - 0.885) * 15.0)));
	} else if (rest.w < 0.5) {
		base = vec3(0.32, 0.36, 0.42);
	}
"

const TALLER := 0.024                 ## he stands with his knees nearly straight

## His boots a hand's width apart, one a little ahead.
static func _stance(rig: TrooperRig) -> void:
	for s: String in ["l", "r"]:
		var side := 1.0 if s == "l" else -1.0
		var ankle := rig.bone_pos(s + "_foot")
		var to := rig.to_global(Vector3(side * 0.095, 0.0, 0.030 * side)) + HIS_RIGHT * 0.05
		rig.put_foot(s, Vector3(to.x, ankle.y - TALLER, to.z), 1.0, rig.bone_basis(s + "_foot"))


const PALM := 0.09                    ## from his wrist to the middle of his palm
var _arm := {}                        # how long his arms are: "l"/"r" -> [upper, fore] in metres


## Both arms up: the right one straight over his head with the hand open, the
## left out before him, its forearm beckoning the ship on.
func _marshal(t: float) -> void:
	var r: TrooperRig = officer.rig
	var X := r.global_transform
	for s: String in ["l", "r"]:
		if not _arm.has(s):
			_arm[s] = [r.bone_pos(s + "_upper").distance_to(r.bone_pos(s + "_fore")), r.bone_pos(s + "_fore").distance_to(r.bone_pos(s + "_hand"))]
	var beat := TAU * (t - 0.07) / 0.62
	# (the shoulder starts it, the forearm follows, the hand comes last)
	var lift := deg_to_rad(4.0 + 5.0 * cos(beat + 0.5))
	var fore := deg_to_rad(67.0 + 23.0 * cos(beat))
	var hand := deg_to_rad(72.0 + 34.0 * cos(beat - 0.55))
	var out := Vector3(0.36, 0.0, 1.0).normalized()
	var from := r.bone_pos("l_upper")
	var elbow := from + X.basis * (out * cos(lift) + Vector3.UP * sin(lift)) * float(_arm.l[0])
	var wrist := elbow + X.basis * (out * cos(fore) + Vector3.UP * sin(fore)) * float(_arm.l[1]) * 0.985
	var along := X.basis * (out * cos(hand) + Vector3.UP * sin(hand))
	r.lay_hand("l", wrist + along * PALM, along, X.basis * (Vector3.UP * cos(hand) - out * sin(hand)), Vector3(0.15, -0.55, 0.85), -0.15)
	r.head_turn = 24.0 + 3.0 * sin(t * 1.7)
	r.head_nod = -3.0
	var sway := Vector3(-0.05 + 0.012 * sin(t * 2.1), 0.0, -0.05 + 0.02 * sin(beat * 0.5 + 1.0))
	var high := (Vector3.UP + sway).normalized()
	var top := r.bone_pos("r_upper") + X.basis * high * (float(_arm.r[0]) + float(_arm.r[1])) * 0.985
	var up := X.basis * (high + Vector3(0.0, 0.0, 0.04 * sin(beat * 0.5))).normalized()
	r.lay_hand("r", top + up * PALM, up, X.basis * Vector3(0.0, 0.0, 1.0), Vector3(-0.9, 0.0, -0.3), -0.25)


## ---------------------------------------------------------------- their hands

static func _box_mesh() -> BoxMesh:
	var b := BoxMesh.new()
	b.size = Vector3(0.46, 0.30, 0.36)
	return b


## What a man has in his hands in this part of his: made when he first needs it.
func _holds(m: Dictionary) -> void:
	var rig: TrooperRig = m.rig
	var what := _held(m)
	if what == "pad" and not m.has("pad"):
		m["pad"] = rig.hand_prop(CrewWalk._datapad())
		for g: MeshInstance3D in (m.pad as Node3D).find_children("*", "MeshInstance3D", true, false) + ([m.pad] if m.pad is MeshInstance3D else []):
			g.material_overlay = _shade.get(rig)
	if m.has("pad"):
		(m.pad as Node3D).visible = what == "pad"
	if what == "box" and not m.has("box"):
		var box := MeshInstance3D.new()
		box.mesh = _box_mesh()
		box.material_override = Models.mat(Color("4a4c4b"), 0.3, 0.6)
		add_child(box)
		m["box"] = box
	if m.has("box"):
		(m.box as Node3D).visible = what == "box"
	rig.gun_away = what == "box"
	rig.one_hand_w = 1.0 if what == "trail" else 0.0
	rig.both_hands = what == "port"
	if what == "port":
		# (in both hands before him, whatever his clip does with his arms)
		var leg: Dictionary = m.legs[int(m.leg)]
		if not m.has("arms"):
			m["arms"] = rig.arms_of(PORT)
		rig.arms_to(m.arms, 1.0 if leg.has("more") else 1.0 - TrooperRig.ease(_t - float(leg.t0), 0.25, 0.6) if leg.has("treads") else 0.0)
		rig.regrip()
	rig.one_hand = DropOff.LOW_WAY
	if what == "box":
		# (between his palms, level, square to him)
		var l := rig.palm_point("l")
		var r := rig.palm_point("r")
		var flat := (l - r) * Vector3(1, 0, 1)
		var x := flat.normalized()
		(m.box as Node3D).global_transform = Transform3D(Basis(x * (flat.length() / 0.46), Vector3.UP, x.cross(Vector3.UP)), (l + r) * 0.5)
	elif what == "wave":
		_stance(rig)
		_marshal(_t)


## ---------------------------------------------------------------- every frame

var _t := 0.0
var _was := -1.0


func frame(t: float, _cut: int, _dt: float, _s: CineShot) -> void:
	_t = t
	for w: Array in [[near, NEAR], [far, FAR]]:
		var how: Array = w[1]
		var walker: ReconWalker = w[0]
		var there := t >= float(how[5]) and t < float(how[6])
		_shows(walker, there)
		if there:
			walker.transform = _stood(how)
			walker.walk((t - float(how[1])) * float(how[4]))
			(_shade[walker] as ShaderMaterial).set_shader_parameter("dark", NEAR_SHADE if walker == near else FAR_SHADE)
	for m: Dictionary in men:
		_part_at(m, t)
		if int(m.part) >= 0 and (m != officer or _shade.has(m.rig) or (m.parts[int(m.part)] as Array).size() > 4):
			if not _shade.has(m.rig):
				_shade[m.rig] = _under_shade(m.rig)
			var how: Array = m.parts[int(m.part)]
			(_shade[m.rig] as ShaderMaterial).set_shader_parameter("low", float(how[6]) if how.size() > 6 else 0.0)
			(_shade[m.rig] as ShaderMaterial).set_shader_parameter("into", HAZE if _held(m) in ["port", "pad"] else Vector3.ZERO)
			(_shade[m.rig] as ShaderMaterial).set_shader_parameter("dark", CineMoves._line(how[4], t) if how.size() > 4 else 0.0)
	_rim.visible = t < float(NEAR[6])
	if _rim.visible:
		_rim.light_energy = 48.0 if t < 4.2 else 5.5
		var at: Vector3 = near.at((t - float(NEAR[1])) * float(NEAR[4])) if t < 4.2 else (men[0].rig as Node3D).position
		_rim.look_at_from_position(at + Vector3(-2.2, 3.4, -3.2), at + Vector3(0, 1.2, 0), Vector3.UP)
	for l in _over:
		l.visible = false
	for i in UNDER.size():
		var e: Array = UNDER[i]
		if t >= float(e[0]) and t < float(e[1]):
			var l := _over[i % 2]
			l.visible = true
			l.light_energy = float(e[3])
			l.look_at_from_position((e[2] as Vector3) + Vector3(-1.0, 12.0, -0.8), e[2], Vector3.BACK)
	for l in _pool:
		l.visible = _held(officer) == "wave"


## Who isn't seen isn't worked out either.
static func _shows(who: Node3D, yes: bool) -> void:
	who.visible = yes
	who.process_mode = Node.PROCESS_MODE_INHERIT if yes else Node.PROCESS_MODE_DISABLED


## Which of his parts a man is in. A new one: nothing of him goes over from
## what he did before it.
static func _part_at(m: Dictionary, t: float) -> void:
	var now := -1
	for i in (m.parts as Array).size():
		if t >= float(m.parts[i][0]) - 0.0005 and t < float(m.parts[i][1]) - 0.0005:
			now = i
	if now != int(m.part):
		m.part = now
		m.leg = 0
		for k in ["y", "y_t0", "y_w", "vy", "sink", "sink_t"]:
			m.erase(k)
		(m.feet as CineSteps.Feet).let_go()
		(m.treads as Treads).let_go()
		(m.climbs as Climbs).let_go()
		if now >= 0:
			m.legs = m.parts[now][2]
	_shows(m.rig, now >= 0)
	if m.has("box") and now < 0:
		(m.box as Node3D).visible = false


static func _held(m: Dictionary) -> String:
	return String((m.parts as Array)[int(m.part)][3]) if int(m.part) >= 0 else ""


## Once everybody's clip has posed him: where he is, his boots, his hands.
func _after() -> void:
	var dt := _t - _was if _was >= 0.0 else 0.0
	_was = _t
	for m: Dictionary in men:
		if int(m.part) < 0:
			continue
		var runs := bool(((m.legs as Array)[int(m.leg)] as Dictionary).get("run", false))
		var port := _held(m) == "port"
		m.feet_from = 1.0e9 if runs or port else 0.0
		CineHangar.move_at(_t, m, dt)
		if port:
			_climb(m, dt)
		var part: Array = m.parts[int(m.part)]
		if part.size() > 5:
			# (bent low over his rifle: its muzzle goes down with him, he looks ahead)
			var lean := float(part[5])
			(m.rig as TrooperRig).nudge("spine", lean * 0.55, 0.0, 0.0)
			(m.rig as TrooperRig).nudge("chest", lean * 0.45, -6.0, 0.0)
			(m.rig as TrooperRig).nudge("head", -lean * 0.55, 4.0, 0.0)
		if runs:
			(m.treads as Treads).frame(dt)
		_holds(m)
