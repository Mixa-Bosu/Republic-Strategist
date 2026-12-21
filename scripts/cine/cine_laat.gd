class_name CineLaat
extends RefCounted
## The gunship ride (Casper, Dec 20): a LAAT/i up in the clouds with the
## detachment in her troop bay, hanging on to the straps, one of them sat
## down. The loading scene before a ground battle is the "drop" shot: she
## comes out of the cloud, we look in on the men, and she sinks back into it.

const MODELS := ["res://assets/models/laat.glb"]
## The model's own measurements, in metres (nose along -Z, starboard +X).
const FLOOR := -1.55
const ROOF := 1.14
const NOZZLES := [Vector3(-1.27, 3.42, 7.54), Vector3(1.27, 3.42, 7.54)]
const CLONE := 1.8
const SEAT := 0.42           ## how high the sitting clip sits a clone
const SPEED := 62.0          ## how fast the cloud goes by, metres a second

## Where the detachment stands, most senior first: [x, z, the way he faces
## (degrees, 0 = aft, 90 = out of the starboard door), head turn, "sit"].
## The sergeant stands at the front of the bay facing his men, the third
## man sits in the open door with his legs over the side, the rest hold a
## strap.
const SPOTS := [
	[0.62, -0.18, -12.0, 8.0, ""],
	[0.86, 0.5, 98.0, -20.0, ""],
	[1.18, 1.45, 90.0, 0.0, "sit"],
	[-0.84, 0.86, 84.0, 14.0, ""],
	[0.84, 2.35, -84.0, 20.0, ""],
	[-0.84, 1.74, 100.0, -18.0, ""],
	[-0.86, 0.02, -100.0, 15.0, ""],
	[-0.8, 2.6, 112.0, 10.0, ""],
]
## Straps nobody is holding (x, z): they swing on their own.
const SPARE := [[0.3, 1.2], [-0.25, 2.1], [0.2, 0.3]]

const SKY_SHADER := "
shader_type sky;
// High over the cloud tops: deep blue overhead, pale at the horizon, and the
// sun. `cloud` = 1 when the camera is inside the cloud (all one white).
uniform vec3 top : source_color = vec3(0.13, 0.33, 0.72);
uniform vec3 mid : source_color = vec3(0.5, 0.71, 0.95);
uniform vec3 low : source_color = vec3(0.9, 0.94, 0.98);
uniform vec3 sun_col : source_color = vec3(1.0, 0.94, 0.82);
uniform vec3 sun_to = vec3(0.4, 0.6, -0.7);
uniform float cloud = 0.0;

void sky() {
	float h = EYEDIR.y;
	vec3 c = mix(mid, top, smoothstep(0.0, 0.75, h));
	c = mix(c, low, smoothstep(0.3, -0.1, h));
	float s = max(dot(EYEDIR, normalize(sun_to)), 0.0);
	c += sun_col * (pow(s, 900.0) * 5.0 + pow(s, 30.0) * 0.3 + pow(s, 5.0) * 0.1);
	COLOR = mix(c, low, cloud);
}
"

const PUFF_SHADER := "
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
// One piece of cloud: a soft ragged shape that faces the camera, bright on
// top and grey-blue underneath. It thins away as the camera flies into it.
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform vec3 lit : source_color = vec3(1.0, 1.0, 1.0);
uniform vec3 shade : source_color = vec3(0.62, 0.71, 0.85);
uniform vec2 seed = vec2(0.0);
uniform float alpha = 1.0;
uniform float near = 30.0;
varying float fade;

void vertex() {
	float sx = length(MODEL_MATRIX[0].xyz);
	float sy = length(MODEL_MATRIX[1].xyz);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * sx, INV_VIEW_MATRIX[1] * sy, INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	MODELVIEW_NORMAL_MATRIX = mat3(MODELVIEW_MATRIX);
	float d = length((VIEW_MATRIX * MODEL_MATRIX[3]).xyz);
	fade = smoothstep(near * 0.3, near, d);
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float n1 = texture(noise, UV * 0.5 + seed).r;
	float n2 = texture(noise, UV * 1.6 + seed * 1.9).r;
	float n = n1 * 0.65 + n2 * 0.35;
	float r = length(p * vec2(1.0, 1.2));
	float body = smoothstep(0.98, 0.2, r + (0.5 - n) * 1.2);
	float top = clamp(0.5 - p.y * 0.6 + (n2 - 0.5) * 0.7, 0.0, 1.0);
	ALBEDO = mix(shade, lit, smoothstep(0.1, 0.8, top));
	ALPHA = body * alpha * fade;
}
"

const DECK_SHADER := "
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// The cloud tops far below: a white sea that slides by under the gunship.
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform vec3 lit : source_color = vec3(0.98, 0.99, 1.0);
uniform vec3 shade : source_color = vec3(0.66, 0.75, 0.88);
uniform float slide = 0.0;
varying vec3 at;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 uv = vec2(at.x, at.z - slide);
	float n = texture(noise, uv * 0.0011).r * 0.6 + texture(noise, uv * 0.0043 + 0.37).r * 0.3 + texture(noise, uv * 0.017).r * 0.1;
	ALBEDO = mix(shade, lit, smoothstep(0.32, 0.68, n));
}
"

## Which ride plays before a ground battle (v0.47). Casper, Dec 21: "keep
## the current LAAT scene as a backup in case we need to revert to it".
##   "full"     the new one: lock and load, and on the map the clones jump
##              out of the gunship and run to their places
##   "classic"  the v0.46.3 ride and fly-over, exactly as they were
## The dev menu switches between them (kept in user://ui.cfg). To change
## what the game plays when nobody has chosen, change DEFAULT_STYLE.
const DEFAULT_STYLE := "full"
const PREFS := "user://ui.cfg"
static var _style := ""

static var _noise: ImageTexture


static func style() -> String:
	if _style == "":
		_style = DEFAULT_STYLE
		var prefs := ConfigFile.new()
		if prefs.load(PREFS) == OK:
			_style = String(prefs.get_value("cine", "ride", DEFAULT_STYLE))
		if not _style in ["full", "classic"]:
			_style = DEFAULT_STYLE
	return _style


static func set_style(v: String) -> void:
	_style = v if v in ["full", "classic"] else DEFAULT_STYLE
	var prefs := ConfigFile.new()
	prefs.load(PREFS)
	prefs.set_value("cine", "ride", _style)
	prefs.save(PREFS)


## Soft tiling noise for the clouds (made once).
static func noise() -> ImageTexture:
	if _noise == null:
		var n := FastNoiseLite.new()
		n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		n.frequency = 0.012
		n.fractal_type = FastNoiseLite.FRACTAL_FBM
		n.fractal_octaves = 4
		n.seed = 77
		var img := n.get_seamless_image(256, 256)
		img.generate_mipmaps()
		_noise = ImageTexture.create_from_image(img)
	return _noise


# ---------------------------------------------------------------- the sky

## The clouds she flies through: pieces of cloud all round the flight path
## that stream by, and the cloud tops below.
class Clouds extends Node3D:
	const SPAN := 460.0
	var puffs: Array = []      # [node, base position, material, alpha]
	var deck_mat: ShaderMaterial
	var span := SPAN

	## spread: how far apart everything is (1 = sized for a gunship; a
	## frigate needs three or four times the room).
	func _init(spread := 1.0) -> void:
		span = SPAN * spread
		var rng := RandomNumberGenerator.new()
		rng.seed = 5
		var tex := CineLaat.noise()
		for i in 74:
			var near := i < 10       # thin wisps close by, that cross between the camera and the ship
			var at := Vector3.ZERO
			for tries in 20:
				at = Vector3(rng.randf_range(-250, 250), rng.randf_range(-70, 60), rng.randf_range(-SPAN, SPAN))
				if near:
					at = Vector3(rng.randf_range(-30, 30), rng.randf_range(-14, 12), at.z)
				# Keep the air round the gunship itself clear.
				var off := Vector2(at.x, at.y).length()
				if (near and off > 9.0) or (not near and off > 34.0):
					break
			var w := (rng.randf_range(9.0, 20.0) if near else rng.randf_range(55.0, 150.0) * (0.6 + absf(at.x) / 300.0)) * spread
			at *= spread
			var m := MeshInstance3D.new()
			m.mesh = CineKit.quad()
			m.scale = Vector3(w, w * rng.randf_range(0.5, 0.75), 1.0)
			var a := rng.randf_range(0.16, 0.3) if near else rng.randf_range(0.7, 0.98)
			var mat := CineKit.shader_mat(CineLaat.PUFF_SHADER, {"noise": tex, "seed": Vector2(rng.randf(), rng.randf()),
				"alpha": a, "near": 7.0 * spread if near else w * 0.45})
			m.material_override = mat
			m.extra_cull_margin = w
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(m)
			puffs.append([m, at, mat, a])
		var deck := MeshInstance3D.new()
		var pm := PlaneMesh.new()
		pm.size = Vector2(5000, 5000) * spread
		deck.mesh = pm
		deck.position.y = -92.0 * spread
		deck_mat = CineKit.shader_mat(CineLaat.DECK_SHADER, {"noise": tex})
		deck.material_override = deck_mat
		add_child(deck)

	## Where everything is after `travelled` metres of flying.
	func frame(travelled: float) -> void:
		for p in puffs:
			var at: Vector3 = p[1]
			var z := wrapf(at.z + travelled, -span, span)
			(p[0] as MeshInstance3D).position = Vector3(at.x, at.y, z)
			# In and out at the ends of the run, so nothing pops.
			(p[2] as ShaderMaterial).set_shader_parameter("alpha", float(p[3]) * smoothstep(span, span * 0.87, absf(z)))
		deck_mat.set_shader_parameter("slide", travelled)


## Daylight over the clouds on a shot: the sky, the haze and the sun.
## Returns the sky's material (set_cloud turns the haze up and down).
static func sky(s: CineShot) -> ShaderMaterial:
	var sm := CineKit.shader_mat(SKY_SHADER)
	var sk := Sky.new()
	sk.sky_material = sm
	s.env.background_mode = Environment.BG_SKY
	s.env.sky = sk
	s.env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	s.env.ambient_light_color = Color(0.78, 0.86, 1.0)
	s.env.ambient_light_energy = 0.85
	s.env.glow_intensity = 0.35
	s.env.glow_bloom = 0.0
	s.env.glow_hdr_threshold = 1.05
	s.env.fog_enabled = true
	s.env.fog_light_color = Color(0.9, 0.94, 0.98)
	s.env.fog_light_energy = 1.0
	s.env.fog_sun_scatter = 0.1
	s.sun.rotation_degrees = Vector3(-42, -128, 0)
	s.sun.light_energy = 1.55
	s.sun.light_color = Color(1.0, 0.96, 0.88)
	s.fill.light_color = Color(0.75, 0.84, 1.0)
	s.fill.light_energy = 0.5
	s.fill.rotation_degrees = Vector3(55, 60, 0)
	sm.set_shader_parameter("sun_to", s.sun.transform.basis.z)
	set_cloud(s, sm, 0.0)
	return sm


## How deep in the cloud the camera is: 0 = clear air, 1 = nothing but white.
static func set_cloud(s: CineShot, sky_mat: ShaderMaterial, cloud: float) -> void:
	cloud = clampf(cloud, 0.0, 1.0)
	s.env.fog_density = lerpf(0.0016, 0.085, cloud * cloud)
	s.env.fog_sky_affect = lerpf(0.12, 1.0, cloud)
	sky_mat.set_shader_parameter("cloud", cloud)


# ---------------------------------------------------------------- the gunship

## Keeps every strap in its clone's fist: it runs after the clones have
## posed, so the handle sits exactly in the hand whatever the arm does.
class Straps extends Node3D:
	var ship: Node3D
	var holds: Array = []      # [{rig, anchor (ship space), handle, web}]
	var spare: Array = []      # [{anchor, handle, web, phase}]
	var lean := Vector3.ZERO   # which way loose things hang, in ship space (radians about x and z)
	var _t := 0.0

	func _init() -> void:
		process_priority = 10

	func _process(delta: float) -> void:
		_t += delta
		var inv := ship.global_transform.affine_inverse()
		for h in holds:
			var rig: TrooperRig = h.rig
			var g: Array = rig.grip_of(rig.off_hand())
			if g.is_empty():
				continue
			var fist: Vector3 = inv * (g[0] as Vector3)
			if h.get("free", false):
				# He has let go of it (lock and load): it hangs on its own, where
				# his hand will find it again.
				var a: Vector3 = h.anchor
				var run: float = h.get("len", a.y - (h.hand as Vector3).y - 0.09)
				var ph := a.x * 7.0 + a.z * 3.0
				var sw := Vector3(sin(_t * 2.1 + ph) * 0.03 - lean.z, 0.0, sin(_t * 1.7 + ph * 2.0) * 0.025 + lean.x)
				_hang(h, a + Vector3(sw.x, -1.0, sw.z).normalized() * run, h.get("bar", Vector3(cos(ph), 0.0, sin(ph))))
				continue
			h["len"] = ((h.anchor as Vector3) - fist).length()
			h["bar"] = inv.basis * (g[1] as Vector3)
			_hang(h, fist, h.bar)
		for sp in spare:
			# An empty strap swings a little on its own, and with the ship.
			var a: Vector3 = sp.anchor
			var sw := Vector3(sin(_t * 2.1 + sp.phase) * 0.05 - lean.z, 0.0, sin(_t * 1.7 + sp.phase * 2.0) * 0.04 + lean.x)
			var fist := a + Vector3(sw.x, -1.0, sw.z).normalized() * 0.62
			_hang(sp, fist, Vector3(cos(sp.phase), 0.0, sin(sp.phase)))

	## Put a handle at `fist` with its bar along `bar`, the webbing running
	## up to its anchor on the roof.
	func _hang(h: Dictionary, fist: Vector3, bar: Vector3) -> void:
		var up: Vector3 = (h.anchor as Vector3) - fist
		var length := up.length()
		if length < 0.05:
			return
		var y := up / length
		var x := bar - y * bar.dot(y)
		if x.length() < 0.01:
			x = Vector3.RIGHT - y * y.x
		x = x.normalized()
		var handle: Node3D = h.handle
		handle.transform = Transform3D(Basis(x, y, x.cross(y)), fist)
		var web: MeshInstance3D = h.web
		var run := maxf(length - CineLaat.GRIP_RISE, 0.02)
		web.position = Vector3(0, CineLaat.GRIP_RISE + run * 0.5, 0)
		web.scale = Vector3(1, run, 1)


const GRIP_RISE := 0.115     ## from the bar in the fist up to where the webbing starts


## One strap: a grab bar on a triangle of webbing. Returns {handle, web}.
static func _strap(parent: Node3D) -> Dictionary:
	var dark := Models.mat(Color("23262b"), 0.2, 0.6)
	var cloth := Models.mat(Color("6d6a5c"), 0.0, 0.9)
	var handle := Node3D.new()
	parent.add_child(handle)
	var bar := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.0105
	cm.bottom_radius = 0.0105
	cm.height = 0.128
	cm.radial_segments = 8
	cm.rings = 1
	bar.mesh = cm
	bar.rotation_degrees.z = 90
	bar.material_override = dark
	handle.add_child(bar)
	for side in [-1.0, 1.0]:
		var leg := MeshInstance3D.new()
		var bm := BoxMesh.new()
		var run := Vector2(0.056, GRIP_RISE).length()
		bm.size = Vector3(0.006, run + 0.01, 0.024)
		leg.mesh = bm
		leg.position = Vector3(side * 0.031, GRIP_RISE * 0.5, 0)
		leg.rotation.z = side * atan2(0.056, GRIP_RISE)
		leg.material_override = cloth
		handle.add_child(leg)
	var web := MeshInstance3D.new()
	var wm := BoxMesh.new()
	wm.size = Vector3(0.032, 1.0, 0.006)
	web.mesh = wm
	web.material_override = cloth
	handle.add_child(web)
	return {"handle": handle, "web": web}


## The gunship with the detachment aboard. `party` is a list of troopers
## (as the battle has them), most senior first; up to eight get a place.
## Meta: "straps" (the Straps node), "rigs", "lamp", "lamp_mat".
static func gunship(party: Array, lively := false) -> Node3D:
	var ship := Node3D.new()
	ship.name = "gunship"
	var model := Models.load_model(MODELS)
	if model != null:
		ship.add_child(model)
	var n := 0
	for at in NOZZLES:
		n += 1
		ship.add_child(CineKit.engine(at, 0.4, Color(0.62, 0.84, 1.0), float(n) * 2.3))
	# The bay's lamp: red on the way in, green when it's time to go.
	var lamp := OmniLight3D.new()
	lamp.position = Vector3(0, ROOF - 0.25, 1.2)
	lamp.omni_range = 3.4
	lamp.light_energy = 0.3
	lamp.light_color = Color(1.0, 0.25, 0.2)
	lamp.shadow_enabled = false
	ship.add_child(lamp)
	var bulb := MeshInstance3D.new()
	var bb := BoxMesh.new()
	bb.size = Vector3(0.16, 0.05, 0.3)
	bulb.mesh = bb
	bulb.position = Vector3(0, ROOF - 0.04, 1.2)
	var lamp_mat := StandardMaterial3D.new()
	lamp_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	lamp_mat.albedo_color = Color(1.0, 0.3, 0.25)
	bulb.material_override = lamp_mat
	ship.add_child(bulb)
	ship.set_meta("lamp", lamp)
	ship.set_meta("lamp_mat", lamp_mat)

	var straps := Straps.new()
	straps.ship = ship
	var rigs := []
	for i in mini(party.size(), SPOTS.size()):
		var spot: Array = SPOTS[i]
		var t: Dictionary = party[i]
		var sit := String(spot[4]) == "sit"
		var rig := TrooperRig.create(CLONE, Color.WHITE, TrooperRig.look_for(t), not sit)
		rig.position = Vector3(float(spot[0]), FLOOR, float(spot[1]))
		rig.rotation.y = deg_to_rad(float(spot[2]))
		if sit:
			# Sat on the sill: the clip sits him SEAT above his feet.
			rig.position.y = FLOOR - SEAT
			rig.anim_set = "hub"
			rig.anim = "sitting_idle"
		else:
			rig.pose = "strap"
			rig.head_turn = float(spot[3])
			rig.snap_pose()
			# His free hand: up and a little out to that side, just in front of him.
			# (v0.47.1: higher and further out than it was, so he hangs from it
			# with an open elbow instead of holding a fist by his ear.)
			var hand := rig.transform * Vector3(0.3, 1.75, 0.28)
			var st := _strap(straps)
			st["rig"] = rig
			st["anchor"] = Vector3(hand.x, ROOF, hand.z)
			st["hand"] = hand
			st["head"] = float(spot[3])
			st["spot"] = i
			straps.holds.append(st)
		# (A posed clone's meshes keep the box of the standing model: without
		# some slack a seated man's head is culled as if he still stood.)
		for mi in rig.find_children("*", "MeshInstance3D", true, false):
			(mi as MeshInstance3D).extra_cull_margin = 1.5
		ship.add_child(rig)
		rigs.append(rig)
	for i in SPARE.size():
		var sp := _strap(straps)
		sp["anchor"] = Vector3(float(SPARE[i][0]), ROOF, float(SPARE[i][1]))
		sp["phase"] = float(i) * 2.4 + 0.7
		straps.spare.append(sp)
	ship.add_child(straps)     # after the clones: it follows their hands
	ship.set_meta("straps", straps)
	ship.set_meta("rigs", rigs)
	if lively:
		# One of them looks down and shuffles his feet; another has his rifle
		# at the high ready (see _bay_life).
		for part in [["feet", FEET_CAST], ["ready", READY_CAST]]:
			for want in part[1]:
				var found := false
				for h in straps.holds:
					if int(h.get("spot", -1)) == int(want) and not h.has("role"):
						h["role"] = part[0]
						found = true
				if found:
					break
	return ship


## The bay lamp: 0 = red, 1 = green.
static func set_lamp(ship: Node3D, go: float) -> void:
	var c := Color(1.0, 0.25, 0.2).lerp(Color(0.3, 1.0, 0.4), clampf(go, 0.0, 1.0))
	(ship.get_meta("lamp") as OmniLight3D).light_color = c
	(ship.get_meta("lamp_mat") as StandardMaterial3D).albedo_color = c.lerp(Color.WHITE, 0.25)


## Fly the gunship for one frame: she sits at `at`, rolls and pitches a
## little in the rough air (plus `bank` degrees of roll), and the men lean
## against it with their hands on the straps.
static func ride(ship: Node3D, t: float, at := Vector3.ZERO, bank := 0.0, dive := 0.0) -> void:
	var roll := deg_to_rad(3.2 * sin(t * 0.9 + 0.4) + 1.3 * sin(t * 2.3) + bank)
	var pitch := deg_to_rad(1.3 * sin(t * 0.7 + 1.0) + 0.5 * sin(t * 1.9) + dive)
	ship.position = at + Vector3(0.05 * sin(t * 0.8), 0.22 * sin(t * 1.1) + 0.07 * sin(t * 3.1 + 1.0), 0)
	ship.rotation = Vector3(pitch, 0, roll)
	# The men stay nearer upright than the deck does, and sway a touch on their own.
	var against := Vector3(-pitch, 0, -roll) * 0.6
	var straps: Straps = ship.get_meta("straps")
	straps.lean = against
	for h in straps.holds:
		var rig: TrooperRig = h.rig
		var own := Vector3(sin(t * 1.3 + rig.position.z * 3.0), 0, sin(t * 1.05 + rig.position.x * 2.0 + rig.position.z)) * deg_to_rad(1.2)
		var w := against + own
		var yaw := rig.rotation.y
		var fwd := Vector3(sin(yaw), 0, cos(yaw))
		var left := Vector3(cos(yaw), 0, -sin(yaw))
		rig.ride = Vector2(rad_to_deg(w.dot(fwd)), rad_to_deg(w.dot(left)))
		# Now and then a man looks round at the sky or at his mates.
		var seed := rig.position.x * 5.0 + rig.position.z * 3.0
		rig.head_turn = float(h.head) + 13.0 * sin(t * 0.42 + seed) * smoothstep(0.1, 0.8, sin(t * 0.19 + seed * 1.7))
		# His hand goes with him a little: the strap swings from its anchor.
		var hand: Vector3 = (h.hand as Vector3) + Vector3(-w.z, 0, w.x) * 1.1
		rig.hand_targets = [ship.global_transform * hand if ship.is_inside_tree() else ship.transform * hand]


# ---------------------------------------------------------------- lock and load

## Lock and load (v0.47; Casper, Dec 21, off the 2003 Clone Wars ARC trooper
## scene he sent): between the gunship coming out of the cloud and the look
## in at the men, four close-ups of them getting ready. v0.47.1 (Casper's
## notes on the first cut): a helmet comes up and round in one move, a wrist
## comlink is switched off with one tap, a rifle is turned over and looked
## at, a hand closes on a strap. Everything moves the way a joint does: slow
## out, slow in (TrooperRig.ease), the head a little behind the hands.
## v0.47.2 (his notes on that): the comlink is the model's own, on the right
## forearm; the rifle comes up and rolls over in one move.
## LOAD_CUTS is when each one ends, in seconds from the first; LOAD_CAST is
## who plays it (places in SPOTS, the first one aboard).
const LOAD_CUTS := [1.5, 3.4, 6.1, 7.4]
const LOAD_CAST := [[0], [3, 1, 0], [4, 0], [1, 0]]
const WRIST_GREEN := Color(0.3, 1.0, 0.45)
const WRIST_AMBER := Color(1.0, 0.62, 0.18)
const TAP_AT := 1.02          ## seconds into the comlink close-up that the button goes down


## The lights of the comlink close-up: a green one on the small square of
## the clone model's own forearm pad, and an amber one on the button he
## presses. Like the straps, they are placed after the clones are posed
## (process_priority 10).
class Kit extends Node3D:
	## The clone model's own comlink (v0.47.2; Casper: "theres a commlink on
	## his other arm already there, use that one instead"): a raised pad on the
	## RIGHT forearm, on the bone's -Z side, with six buttons in two columns
	## at its wrist end and one small square at its elbow end. Measured from
	## the model's own vertices (ztest/pad3): [how far along the forearm from
	## the elbow, in forearm lengths; metres across it (the bone's Y); metres
	## out from the bone], each the middle of that square's face.
	const ARM := "r"
	const LIGHT_AT := [0.480, 0.00225, 0.04155]    # the small square: its light
	const BUTTON_AT := [0.782, 0.01045, 0.0297]    # the button he presses (middle row, the column nearer the camera)
	const LIGHT_SIZE := Vector2(0.0185, 0.0185)    # (along the arm, across it)
	const BUTTON_SIZE := Vector2(0.0195, 0.0138)
	## The pad's face is one flat plane, tilted: it falls away towards the
	## wrist, and rises across the arm (both as slopes).
	const FALL := 0.158
	const RISE := 0.125
	var cam: Camera3D
	var wrist: Node3D
	var wrist_rig: TrooperRig
	var light: MeshInstance3D
	var light_mat: StandardMaterial3D
	var button: MeshInstance3D
	var button_mat: StandardMaterial3D
	var wrist_lamp: OmniLight3D

	func _init() -> void:
		process_priority = 10
		wrist = Node3D.new()
		wrist.visible = false
		add_child(wrist)
		light = _square(LIGHT_SIZE, CineLaat.WRIST_GREEN)
		light_mat = light.material_override
		button = _square(BUTTON_SIZE, CineLaat.WRIST_AMBER)
		button_mat = button.material_override
		wrist_lamp = OmniLight3D.new()
		wrist_lamp.light_color = CineLaat.WRIST_GREEN
		wrist_lamp.omni_range = 0.3
		wrist_lamp.light_energy = 0.0
		wrist_lamp.shadow_enabled = false
		wrist.add_child(wrist_lamp)
		state(0.0, 0.0, 0.0)

	## A lit square that lies on one of the pad's own (it shows only while lit).
	func _square(size: Vector2, c: Color) -> MeshInstance3D:
		var m := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(size.x, 0.0006, size.y)
		m.mesh = box
		var mat := CineLaat.glow_mat(c, 0.0)
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.material_override = mat
		m.top_level = true
		wrist.add_child(m)
		return m

	## A place on the pad's face, `lift` metres off it (world space; x runs
	## along the pad towards the wrist, y is out of its face).
	func place(at: Array, lift := 0.0) -> Transform3D:
		var a := wrist_rig.bone_pos(ARM + "_fore")
		var b := wrist_rig.bone_pos(ARM + "_hand")
		var g := wrist_rig.bone_basis(ARM + "_fore")
		var axis := (b - a).normalized()
		var out := -g.z
		var n := (out + axis * FALL - g.y * RISE).normalized()
		var along := (axis - out * FALL).normalized()
		var p := a + axis * a.distance_to(b) * float(at[0]) + g.y * float(at[1]) + out * float(at[2])
		return Transform3D(Basis(along, n, along.cross(n)), p + n * lift)

	func _process(_delta: float) -> void:
		if wrist.visible and wrist_rig != null:
			light.global_transform = place(LIGHT_AT, 0.0007)
			button.global_transform = place(BUTTON_AT, 0.0007)
			wrist_lamp.global_position = place(LIGHT_AT, 0.035).origin

	## Where a fingertip is `above` metres over the button (world space).
	func button_point(above: float) -> Vector3:
		return place(BUTTON_AT, TrooperRig.FINGER_R + above).origin

	## lit: the set's light (0 dark, 1 on). press: how far the button is
	## down (0-1). t: the clock (the light breathes a little while it is on).
	func state(lit: float, press: float, t: float) -> void:
		var on := lit * (0.8 + 0.2 * sin(t * 7.0))
		light_mat.emission_energy_multiplier = 2.6 * on
		light_mat.albedo_color = Color(CineLaat.WRIST_GREEN, clampf(lit * 1.5, 0.0, 1.0))
		# The button glows faintly while the set is on, and flares under the finger.
		var glow := lit * 0.7 + press * lit * 2.4
		button_mat.emission_energy_multiplier = glow
		button_mat.albedo_color = Color(CineLaat.WRIST_AMBER, clampf(lit * 0.75 + press * lit, 0.0, 1.0))
		wrist_lamp.light_energy = lit * 0.1


## A little light of its own colour (unlit, and bright enough to bloom).
static func glow_mat(c: Color, energy: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.emission_enabled = true
	m.emission = c
	m.emission_energy_multiplier = energy
	m.roughness = 0.4
	return m


## The standing clone who plays a close-up: the first of `places` aboard.
static func _actor(straps: Straps, places: Array) -> Dictionary:
	for want in places:
		for h in straps.holds:
			if int(h.get("spot", -1)) == int(want):
				return h
	return straps.holds[0] if not straps.holds.is_empty() else {}


## Everyone back on his strap, the props put away (any shot but the close-ups).
static func _at_ease(ship: Node3D, kit: Kit) -> void:
	var straps: Straps = ship.get_meta("straps")
	for h in straps.holds:
		var rig: TrooperRig = h.rig
		rig.pose = "strap"
		rig.act = {}
		rig.strap_grip = 1.0
		rig.head_nod = 0.0
		rig.head_tilt = 0.0
		rig.chest_turn = 0.0
		rig.chest_lean = 0.0
		rig.head_free = 1.0
		rig.over_w = 0.0
		h["free"] = false
	if kit != null:
		kit.wrist.visible = false


static func _ease(u: float, from: float, to: float) -> float:
	return smoothstep(0.0, 1.0, clampf((u - from) / maxf(to - from, 0.0001), 0.0, 1.0))


## A value that goes from key to key the way a joint does, easing out of one
## and into the next. keys: [[seconds, value], ...] in order; a value is a
## number or a Vector3. Two keys with the same value make a hold.
static func _track(t: float, keys: Array) -> Variant:
	if t <= float(keys[0][0]):
		return keys[0][1]
	for i in range(1, keys.size()):
		if t < float(keys[i][0]):
			return lerp(keys[i - 1][1], keys[i][1], TrooperRig.ease(t, float(keys[i - 1][0]), float(keys[i][0])))
	return keys[-1][1]


## _track with the times and the values given apart, so several values can
## share one set of times and so move as one.
static func _keys(t: float, times: Array, values: Array) -> Variant:
	var keys := []
	for i in times.size():
		keys.append([times[i], values[i]])
	return _track(t, keys)


## The close-ups, `tl` seconds in (`t` is the whole shot's clock).
static func _lock_and_load(s: CineShot, ship: Node3D, kit: Kit, tl: float, t: float) -> void:
	ride(ship, t)
	_at_ease(ship, kit)
	_bay_life(ship, t, -1000.0)
	var straps: Straps = ship.get_meta("straps")
	if straps.holds.is_empty():
		return
	var beat := 0
	while beat < LOAD_CUTS.size() - 1 and tl >= float(LOAD_CUTS[beat]):
		beat += 1
	var from := 0.0 if beat == 0 else float(LOAD_CUTS[beat - 1])
	var tb := tl - from                 # seconds into this close-up
	var u := clampf(tb / (float(LOAD_CUTS[beat]) - from), 0.0, 1.0)
	var h: Dictionary = _actor(straps, LOAD_CAST[beat])
	var rig: TrooperRig = h.rig
	var X := ship.global_transform if ship.is_inside_tree() else ship.transform
	var L := X * rig.transform        # his own space (x to his left, z the way he faces) to the world
	var bob := sin(t * 1.1) * 0.01
	kit.cam = s.cam
	s.shake = 0.05
	rig.head_free = 0.0
	var hang := Vector3(0.0, -0.8, 0.6)      # the rifle in one hand, muzzle at the deck
	match beat:
		0:
			# A helmet: his head comes up from his kit and round to the light,
			# up and round together in one move, his shoulders a beat behind.
			var m := TrooperRig.ease(tb, 0.22, 1.08)
			rig.head_nod = lerpf(18.0, -5.0, m)
			rig.head_turn = lerpf(15.0, -26.0, m)
			rig.head_tilt = lerpf(4.0, -3.0, m)
			rig.chest_turn = lerpf(3.0, -7.0, TrooperRig.ease(tb, 0.34, 1.3))
			var eye := L * Vector3(lerpf(-0.36, -0.31, u), 1.62, lerpf(0.8, 0.73, u))
			s.cam.fov = 31.0
			s.look(eye + Vector3(0, bob, 0), L * Vector3(0.03, 1.64, 0.0), -4.0)
		1:
			# A wrist comlink (the model's own, on his right forearm): that arm
			# is up across his chest with the set lit; his other hand comes
			# over and one finger presses a button and shuts it off.
			var pa := "o" if rig.off_hand() == Kit.ARM else "g"            # the arm with the set on it
			var ta := "g" if pa == "o" else "o"                             # the hand that taps
			var up := lerpf(0.8, 1.0, TrooperRig.ease(tb, 0.0, 0.45))     # (the cut lands with the arm nearly there)
			var a_up := Vector3(0.12, -1.0, 0.0).lerp(Vector3(0.35, -0.8, 0.45), up)
			var a_fo := Vector3(0.06, -1.0, 0.15).lerp(Vector3(-0.85, 0.5, 0.25), up)
			var over := TrooperRig.ease(tb, 0.16, TAP_AT - 0.12)         # his hand comes over the set
			var push := TrooperRig.ease(tb, TAP_AT - 0.12, TAP_AT) * (1.0 - TrooperRig.ease(tb, TAP_AT + 0.1, TAP_AT + 0.3))
			var away := TrooperRig.ease(tb, TAP_AT + 0.18, 1.8)           # and comes off it again
			var wait_at := L * Vector3(0.22, 1.1, 0.36)                  # where that hand starts, low at his side
			var above := kit.button_point(0.03 * (1.0 - push)) if kit.wrist_rig == rig else wait_at
			var tip := wait_at.lerp(above, over * (1.0 - 0.42 * away))
			rig.pose = "act"
			rig.act = {"gun": hang, "gun_hide": true, pa: [a_up, a_fo], "grip_" + pa: 0.45,
				pa + "_face": L.basis * COMLINK_FACE,
				ta + "_tip": tip, ta + "_fingers": L.basis * Vector3(-0.9, -0.3, -0.25), ta + "_elbow": Vector3(0.75, -0.6, 0.25),
				"grip_" + ta: 0.95, "point_" + ta: 1.0}
			rig.over_w = 0.0
			h["free"] = true
			var off := TrooperRig.ease(tb, TAP_AT - 0.02, TAP_AT + 0.14)
			rig.head_nod = float(_track(tb, [[0.0, 14.0], [0.5, 23.0], [TAP_AT + 0.25, 23.0], [1.9, 12.0]]))
			rig.head_turn = float(_track(tb, [[0.0, -6.0], [0.6, -10.0], [TAP_AT + 0.3, -10.0], [1.9, -2.0]]))
			rig.chest_lean = 3.0
			kit.wrist_rig = rig
			kit.wrist.visible = true
			kit.state(1.0 - off, push, t)
			var eye := L * Vector3(lerpf(-0.5, -0.45, u), 1.44, lerpf(0.86, 0.81, u))
			s.cam.fov = 27.0
			s.look(eye + Vector3(0, bob, 0), L * Vector3(-0.06, 1.3, 0.2), -3.0)
		2:
			# His rifle: one move brings it up from the ready to his visor and
			# over onto its side as it comes (v0.47.2; Casper: "he raises it and
			# then checks instead of doing it at the same time"); he turns it
			# over the other way; and it goes back down, righting itself as it
			# drops. Each move is one easing for his hands, the rifle's roll
			# and his head together, his head a beat behind.
			# (Where his gun hand's fist is, in his own space; the way the
			# barrel points; how far the rifle is rolled.)
			var at := [-0.35, 0.85, 1.15, 1.75, 1.95, 2.75]
			var fists := [Vector3(-0.18, 1.1, 0.3), Vector3(-0.11, 1.39, 0.33), Vector3(-0.11, 1.39, 0.33),
				Vector3(-0.14, 1.37, 0.35), Vector3(-0.14, 1.37, 0.35), Vector3(-0.16, 1.27, 0.34)]
			var ways := [Vector3(0.45, -0.22, 0.86), Vector3(0.85, 0.3, 0.44), Vector3(0.85, 0.3, 0.44),
				Vector3(0.74, 0.5, 0.45), Vector3(0.74, 0.5, 0.45), Vector3(0.66, 0.6, 0.42)]
			var rolls := [0.0, RIFLE_ROLL[0], RIFLE_ROLL[0], RIFLE_ROLL[1], RIFLE_ROLL[1], 0.0]
			var nods := [6.0, 27.0, 27.0, 22.0, 22.0, 8.0]
			var turns := [0.0, 20.0, 20.0, 9.0, 9.0, 0.0]
			var tilts := [0.0, 6.0, 6.0, -5.0, -5.0, 0.0]
			var leans := [0.0, 4.0, 4.0, 4.0, 4.0, 0.0]
			var fist: Vector3 = _keys(tb, at, fists)
			var way: Vector3 = _keys(tb, at, ways)
			var roll := float(_keys(tb, at, rolls))
			var gun := rig.gun_node()
			var G := gun.global_transform if gun != null and gun.is_inside_tree() else L
			# His front hand is under the fore-end's lower bar, and stays under
			# it: it only goes a little of the way round with the roll.
			var barrel := (G.basis * Vector3.FORWARD).normalized()
			var cup := Basis(barrel, -deg_to_rad(roll) * 0.7) * (G.basis * Vector3(1.0, 0.3, 0.0))
			rig.pose = "act"
			rig.act = {"gun": way.normalized(), "gun_roll": roll, "g_fist": L * fist,
				"g_fingers": L.basis * (way.normalized() + Vector3(-0.1, -0.25, 0.2)), "g_elbow": Vector3(-0.8, -0.55, -0.2),
				"o_fist": G * FORE_HOLD, "o_fingers": cup, "o_elbow": Vector3(0.7, -0.6, 0.1),
				"grip_o": FORE_GRIP}
			rig.over_w = 0.0
			h["free"] = true
			var th := tb - 0.1
			rig.head_nod = float(_keys(th, at, nods))
			rig.head_turn = float(_keys(th, at, turns))
			rig.head_tilt = float(_keys(th, at, tilts))
			rig.chest_lean = float(_keys(th, at, leans))
			var eye := L * Vector3(lerpf(-0.6, -0.52, u), 1.46, lerpf(0.88, 0.82, u))
			s.cam.fov = 33.0
			s.look(eye + Vector3(0, bob, 0), L * Vector3(0.07, 1.43, 0.26), -3.0)
		_:
			# A hand closes on a strap.
			rig.pose = "strap"
			rig.act = {}
			rig.over_w = 0.0
			var grab := 0.62
			var low := L * Vector3(0.3, 1.25, 0.28)
			var hand: Vector3 = X * (h.hand as Vector3)
			var tug := sin(TrooperRig.ease(tb, grab, grab + 0.4) * PI) * 0.035
			rig.hand_targets = [low.lerp(hand, TrooperRig.ease(tb, 0.0, grab)) - Vector3(0, tug, 0)]
			rig.strap_grip = lerpf(0.1, 1.0, TrooperRig.ease(tb, grab - 0.1, grab + 0.1))
			h["free"] = tb < grab
			rig.head_nod = lerpf(-12.0, 0.0, TrooperRig.ease(tb, 0.55, 1.2))
			rig.head_turn = lerpf(22.0, float(h.head), TrooperRig.ease(tb, 0.6, 1.3))
			var eye := L * Vector3(lerpf(0.72, 0.66, u), lerpf(1.56, 1.52, u), lerpf(1.05, 1.0, u))
			s.cam.fov = 33.0
			s.look(eye + Vector3(0, bob, 0), L * Vector3(0.22, 1.8, 0.18), 5.0)


## How far the rifle is rolled about its barrel for each look at it (degrees).
const RIFLE_ROLL := [-52.0, 36.0]
## Where the other hand holds the rifle, in the rifle's own space (barrel
## along -Z): cupped under the stock's rail just ahead of the trigger guard.
## (Seen from the side, ztest/gunv: the barrel shroud is y 0.02 to 0.07; the
## folded stock's rail runs under it at y 0; and from z -0.18 forward the
## stock's other arm hangs below that, down to y -0.055, with open space
## between the two. Only from z -0.02 to -0.18 is there nothing under the
## rail. v0.47.1 held it at z -0.2, in among the stock's arms. Casper: "his
## front hand is still in the rifle itself".)
const FORE_HOLD := Vector3(0.0, 0.0, -0.1)
const FORE_GRIP := 0.42
## Which way the comlink on his forearm is turned to face in its close-up
## (his own space): up at the camera off his right shoulder.
const COMLINK_FACE := Vector3(-0.35, 0.6, 0.7)


# ---------------------------------------------------------------- life in the bay

## Who does more than hang on (places in SPOTS, the first of them aboard):
## one looks down and shuffles his feet, one has his rifle at the high ready
## (v0.47.2; Casper: "just make him hold onto the ship but like twiddle his
## feet while looking down" and "one of them have their rifle in a high ready
## position while holding on").
const FEET_CAST := [5, 3, 1]
const READY_CAST := [3, 4, 1]

## Life in the bay, for the shots that look at all of them: the officer
## looks along his men, the man by the door leans to look out, one shuffles
## his feet, one holds his rifle high. `since` is how long ago the lamp went
## green (negative before it does): then each man, in his own time and at
## his own pace, looks round to the door he is about to go out of. (v0.47.1
## turned every head in the lamp's own fifth of a second. Casper: "they all
## snap to look and snap into holding it properly".)
static func _bay_life(ship: Node3D, t: float, since: float) -> void:
	var straps: Straps = ship.get_meta("straps")
	var X := ship.global_transform if ship.is_inside_tree() else ship.transform
	for h in straps.holds:
		var rig: TrooperRig = h.rig
		var spot := int(h.get("spot", -1))
		var role := String(h.get("role", ""))
		var seed := rig.position.x * 5.0 + rig.position.z * 3.0
		# How far he has come round since the green light: nobody starts
		# with the lamp, and no two start together.
		var wait := 0.12 + 0.6 * fposmod(seed * 0.618, 1.0)
		var took := 0.85 + 0.35 * fposmod(seed * 0.37, 1.0)
		var ready := TrooperRig.ease(since, wait, wait + took)
		var body := TrooperRig.ease(since, wait + 0.18, wait + took + 0.3)     # his shoulders follow his head
		var turn := rig.head_turn          # what ride() gave him
		var nod := 5.0 * sin(t * 0.33 + seed * 2.3) * smoothstep(0.15, 0.9, sin(t * 0.21 + seed))
		var chest := 0.0
		if spot == 0:
			# The officer, facing his men: a slow look along both rows.
			turn = float(h.head) + 26.0 * sin(t * 0.52 + 0.6)
			nod = 3.0 + 3.0 * sin(t * 0.37)
			chest = 7.0 * sin(t * 0.52 + 0.3)
		elif role == "feet":
			# Head down, watching his own boots: one comes up onto its toe and
			# swivels, heel side to side, then the other. Now and then he
			# looks up.
			var turn_of := t * 0.36 + seed * 0.13
			var k := "r" if fposmod(turn_of, 2.0) < 1.0 else "l"
			var ph := fposmod(turn_of, 1.0)
			var up := TrooperRig.ease(ph, 0.08, 0.3) * (1.0 - TrooperRig.ease(ph, 0.62, 0.88)) * (1.0 - ready)
			var swivel := sin(ph * TAU * 2.5) * up
			rig.over = {k + "_thigh": [FEET[0] * up, FEET[3] * swivel], k + "_calf": [FEET[1] * up], k + "_foot": [FEET[2] * up]}
			rig.over_w = smoothstep(0.0, 0.2, up)
			var glance := smoothstep(0.8, 0.97, sin(t * 0.23 + seed))
			turn = lerpf(-8.0 * sin(turn_of * PI), turn, glance)
			nod = lerpf(25.0 + 3.0 * sin(t * 0.5 + seed), 4.0, glance)
		elif role == "ready":
			_high_ready(rig, X * rig.transform, t, ready)
		elif spot == 1:
			# By the open door: now and then he leans to look out and down.
			var out := smoothstep(0.2, 0.75, sin(t * 0.46 + 1.9))
			turn = lerpf(turn, -44.0, out)
			nod = lerpf(nod, 16.0, out)
			chest = -12.0 * out
		# Green: his head comes round to the door, and his shoulders after it.
		var yaw := rig.rotation.y
		var to_door := rad_to_deg(angle_difference(yaw, PI * 0.5))     # (+ = the door is to his left)
		rig.head_turn = lerpf(turn, clampf(to_door, -48.0, 48.0), ready * 0.85)
		rig.head_nod = lerpf(nod, 2.0, ready)
		rig.chest_turn = lerpf(chest, clampf(to_door, -14.0, 14.0), body)


## A foot up on its toe: thigh forward, knee bent, toe held down, and how
## far the swivel turns the leg (degrees). (The shin leaning back already
## tips the foot onto its toe; more than a little on the ankle as well
## pushes the toe through the deck.)
const FEET := [-20.0, 42.0, 3.0, 14.0]


## One hand on his strap, his rifle in the other at the high ready: muzzle
## up, butt low by his hip. When they are about to go (`ready` 0 to 1) it
## comes down in front of him.
static func _high_ready(rig: TrooperRig, L: Transform3D, t: float, ready: float) -> void:
	if rig.hand_targets.is_empty():
		return
	# Now and then he settles it.
	var shift := smoothstep(0.55, 0.95, sin(t * 0.63 + 2.2))
	var fist := Vector3(-0.2, 1.17 + 0.02 * shift, 0.24).lerp(Vector3(-0.2, 1.05, 0.27), ready)
	var way := Vector3(0.1, 0.82, 0.56 - 0.1 * shift).normalized().slerp(Vector3(0.14, -0.52, 0.84).normalized(), ready)
	var out := 1.0 if rig.off_hand() == "l" else -1.0
	rig.pose = "act"
	rig.act = {"gun": way, "g_fist": L * fist, "g_fingers": L.basis * (way + Vector3(-0.1, -0.2, 0.35)),
		"g_elbow": Vector3(-0.35 * out, -0.8, -0.5),
		"o_to": rig.hand_targets[0], "o_fingers": Vector3.UP, "o_elbow": Vector3(0.85 * out, 0.0, 0.5), "o_along": 0.6,
		"grip_o": rig.strap_grip}


# ---------------------------------------------------------------- the shot

## The ride down, as the loading scene before a ground battle.
## opts: party (troopers, most senior first: the detachment's commanding
## officer takes the first place, at the front of the bay, and the first
## close-up), cut ("full" or "classic": see style()).
##
## "full" (v0.47, recut in v0.47.1 on Casper's notes): she comes out of the
## cloud towards us (A), the men lock and load in four close-ups (L), we are
## in the bay with them, moving up it from the back (C), and then one last
## shot with no cut in it (E): close on the men through her open door, the
## lamp goes green, the camera pulls straight back until the whole gunship
## is in the frame, and she banks away and sinks into the white.
## FULL_CUTS is how long A, C and E run, in seconds (L is LOAD_CUTS).
const FULL_CUTS := [3.8, 5.2, 10.2]
## Into the last shot: when the lamp goes green, when the camera starts to
## pull back and has finished, and when she starts down. (Green is a second
## before the pull, so the men have come round to it by then: see _bay_life.)
const E_GREEN := 3.3
const E_PULL := [4.3, 7.0]
const E_DIVE := 6.5

## "classic" (v0.46.3): she comes out of the cloud (A), we look in through
## her door (B) and from the back of the bay (C), the lamp goes green and she
## dives back into the white (D). DROP_CUTS is when each ends, in seconds.
const DROP_CUTS := [3.8, 9.4, 15.4, 18.6]


## How long the ride runs, in seconds.
static func drop_length(cut := "") -> float:
	var classic := (cut if cut != "" else style()) == "classic"
	if classic:
		return float(DROP_CUTS[3])
	return float(FULL_CUTS[0]) + float(LOAD_CUTS[-1]) + float(FULL_CUTS[1]) + float(FULL_CUTS[2])


## The light in the bay: harder and darker for the close-ups, so the little
## lights carry (0 = the open daylight of the other shots, 1 = the close-ups).
static func _mood(s: CineShot, ship: Node3D, close: float) -> void:
	s.env.ambient_light_energy = lerpf(0.85, 0.6, close)
	s.env.glow_intensity = lerpf(0.35, 0.75, close)
	s.env.glow_hdr_threshold = lerpf(1.05, 0.9, close)
	s.sun.light_energy = lerpf(1.55, 2.1, close)
	s.fill.light_energy = lerpf(0.5, 0.2, close)
	(ship.get_meta("lamp") as OmniLight3D).light_energy = lerpf(0.3, 0.38, close)
	# Hard sunlight through the open doors, and the roof's shadow over the men.
	s.sun.shadow_enabled = close > 0.5
	s.sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	s.sun.directional_shadow_max_distance = 7.0
	s.sun.shadow_bias = 0.03
	s.sun.shadow_normal_bias = 1.0
	s.sun.shadow_blur = 1.6


static func drop(opts: Dictionary) -> CineShot:
	if String(opts.get("cut", style())) == "classic":
		return _drop_classic(opts)
	var a_end := float(FULL_CUTS[0])
	var l_end := a_end + float(LOAD_CUTS[-1])
	var c_end := l_end + float(FULL_CUTS[1])
	var end := c_end + float(FULL_CUTS[2])
	var s := CineShot.new()
	s.holds = false
	s.length = end
	var sky_mat := sky(s)
	var clouds := Clouds.new()
	s.add_child(clouds)
	var ship := gunship(opts.get("party", []), true)
	s.add_child(ship)
	var kit := Kit.new()
	ship.add_child(kit)     # after the clones, like the straps
	s.cam.near = 0.12
	s.cam.far = 6000.0
	var c1 := a_end + float(LOAD_CUTS[0])
	var c2 := a_end + float(LOAD_CUTS[1])
	var c3 := a_end + float(LOAD_CUTS[2])
	s.sounds = [[0.0, "laat_pass", -2.0],
		[c1 + TAP_AT - 0.03, "comlink_off", -8.0],
		[c2 + 0.84, "gear_click", -9.0], [c2 + 1.74, "gear_click", -9.0],
		[c3 + 0.6, "gear_click", -5.0],
		[c_end + E_DIVE, "laat_pass", -5.0]]
	s.step(func(t: float, _dt: float):
		clouds.frame(t * SPEED)
		var go := CineKit.ramp(t, c_end + E_GREEN, c_end + E_GREEN + 0.2)
		set_lamp(ship, go)
		var bob := Vector3(0, 0.22 * sin(t * 1.1) + 0.07 * sin(t * 3.1 + 1.0), 0)
		var close := t >= a_end and t < l_end
		_mood(s, ship, 1.0 if close else 0.0)
		if not close:
			_at_ease(ship, kit)
		if t < a_end:
			# A: out of the cloud. We hang in the white ahead of her and she
			# comes on at us, the haze thinning as she does.
			ride(ship, t)
			_bay_life(ship, t, -1000.0)
			var u := 1.0 - pow(1.0 - t / a_end, 2.4)
			var eye := Vector3(17.0, -5.0, -100.0).lerp(Vector3(7.4, -1.25, -9.5), u)
			s.cam.fov = lerpf(28.0, 37.0, u)
			s.look(eye, Vector3(0.3, 0.9, lerpf(-4.0, 1.5, u)), lerpf(-5.0, 2.0, u))
			set_cloud(s, sky_mat, 1.0 - CineKit.ramp(t, 0.15, 1.9) * 0.97)
			s.white = 1.0 - CineKit.ramp(t, 0.0, 0.8)
			s.shake = 0.12
		elif t < l_end:
			# L: lock and load, in four close-ups.
			set_cloud(s, sky_mat, 0.04)
			s.white = 0.0
			_lock_and_load(s, ship, kit, t - a_end, t)
		elif t < c_end:
			# C: in the bay with them, from the back, moving up it towards the officer.
			ride(ship, t)
			_bay_life(ship, t, -1000.0)
			var u := TrooperRig.ease(t, l_end, l_end + (c_end - l_end) * 0.85)
			var eye: Vector3 = ship.transform * Vector3(lerpf(0.0, -0.15, u), lerpf(0.45, 0.1, u), lerpf(4.5, 3.85, u))
			s.cam.fov = lerpf(52.0, 57.0, u)
			s.look(eye, ship.transform * Vector3(0.05, lerpf(-0.5, -0.38, u), 0.0), rad_to_deg(ship.rotation.z) * 0.6)
			set_cloud(s, sky_mat, 0.04)
			s.white = 0.0
			s.shake = 0.09
		else:
			# E: one shot to the end. Close on the men through her open door,
			# drifting forward past them; green light; straight back and up
			# until all of her is in the frame; and she banks away from us
			# and sinks into the white.
			var te := t - c_end
			var len_e := end - c_end
			var u := clampf((te - E_DIVE) / (len_e - E_DIVE), 0.0, 1.0)
			var away := u * u
			# (She banks towards our side and goes down past us: we see her from above.)
			ride(ship, t, Vector3(10.0 * away, -30.0 * away, -150.0 * away - 12.0 * u), -24.0 * TrooperRig.ease(u, 0.0, 0.7), -9.0 * TrooperRig.ease(u, 0.1, 0.8))
			_bay_life(ship, t, t - (c_end + E_GREEN))
			var drift := TrooperRig.ease(te, 0.0, float(E_PULL[0]) + 0.6)
			var pull := TrooperRig.ease(te, float(E_PULL[0]), float(E_PULL[1]))
			var near_eye := Vector3(4.5, -0.15, 2.7).lerp(Vector3(3.9, -0.42, 1.25), drift) + bob * 0.85
			var far_eye := Vector3(15.5, 2.9, -1.8) + Vector3(1.5, 0.6, -1.0) * u
			var eye := near_eye.lerp(far_eye, pull)
			var at := (Vector3(0.35, -0.6, 1.0) + bob).lerp(ship.position + Vector3(0.0, 0.5, 1.2), pull)
			s.cam.fov = lerpf(34.0, 39.0, pull) - 5.0 * TrooperRig.ease(u, 0.2, 1.0)
			s.look(eye, at, lerpf(1.5, -2.0, pull))
			set_cloud(s, sky_mat, 0.04 + CineKit.ramp(u, 0.3, 0.95) * 0.9)
			s.white = CineKit.ramp(u, 0.6, 0.98)
			s.shake = lerpf(0.07, 0.1, pull))
	return s


## The v0.46.3 ride, kept as it was (Casper: "keep the current LAAT scene as
## a backup in case we need to revert to it").
static func _drop_classic(opts: Dictionary) -> CineShot:
	var s := CineShot.new()
	s.holds = false
	var a_end := float(DROP_CUTS[0])
	var b_end := float(DROP_CUTS[1])
	var c_end := float(DROP_CUTS[2])
	var end := float(DROP_CUTS[3])
	s.length = end
	var sky_mat := sky(s)
	var clouds := Clouds.new()
	s.add_child(clouds)
	var ship := gunship(opts.get("party", []))
	s.add_child(ship)
	s.cam.near = 0.12
	s.cam.far = 6000.0
	s.sounds = [[0.0, "laat_pass", -2.0], [c_end + 0.3, "laat_pass", -5.0]]
	s.step(func(t: float, _dt: float):
		clouds.frame(t * SPEED)
		set_lamp(ship, CineKit.ramp(t, c_end - 1.1, c_end - 0.9))
		var bob := Vector3(0, 0.22 * sin(t * 1.1) + 0.07 * sin(t * 3.1 + 1.0), 0)
		if t < a_end:
			# A: out of the cloud. We hang in the white ahead of her and she
			# comes on at us, the haze thinning as she does.
			ride(ship, t)
			var u := 1.0 - pow(1.0 - t / a_end, 2.4)
			var eye := Vector3(17.0, -5.0, -100.0).lerp(Vector3(7.4, -1.25, -9.5), u)
			s.cam.fov = lerpf(28.0, 37.0, u)
			s.look(eye, Vector3(0.3, 0.9, lerpf(-4.0, 1.5, u)), lerpf(-5.0, 2.0, u))
			set_cloud(s, sky_mat, 1.0 - CineKit.ramp(t, 0.15, 1.9) * 0.97)
			s.white = 1.0 - CineKit.ramp(t, 0.0, 0.8)
			s.shake = 0.12
		elif t < b_end:
			# B: alongside her open door, drifting forward past the men: one
			# sat on the sill with his legs over the side, the rest on the straps.
			ride(ship, t)
			# The drift takes most of the shot, then we hold on them.
			var u := minf((t - a_end) / ((b_end - a_end) * 0.8), 1.0)
			var eye := Vector3(5.9, -0.1, 2.5).lerp(Vector3(5.3, -0.42, 0.9), smoothstep(0.0, 1.0, u)) + bob * 0.85
			s.cam.fov = 34.0
			s.look(eye, Vector3(0.35, -0.6, 1.0) + bob, 1.5)
			set_cloud(s, sky_mat, 0.04)
			s.white = 0.0
			s.shake = 0.07
		elif t < c_end:
			# C: from the back of the bay, moving in past them towards the sergeant.
			ride(ship, t)
			var u := smoothstep(0.0, 1.0, minf((t - b_end) / ((c_end - b_end) * 0.82), 1.0))
			var eye: Vector3 = ship.transform * Vector3(lerpf(0.0, -0.15, u), lerpf(0.45, 0.1, u), lerpf(4.5, 3.85, u))
			s.cam.fov = lerpf(52.0, 57.0, u)
			s.look(eye, ship.transform * Vector3(0.05, lerpf(-0.5, -0.38, u), 0.0), rad_to_deg(ship.rotation.z) * 0.6)
			set_cloud(s, sky_mat, 0.04)
			s.shake = 0.09
		else:
			# D: green light. She banks away and sinks into the white.
			var u := (t - c_end) / (end - c_end)
			var away := u * u
			ride(ship, t, Vector3(-14.0 * away, -30.0 * away, -150.0 * away - 12.0 * u), -24.0 * CineKit.ramp(u, 0.0, 0.7), -9.0 * CineKit.ramp(u, 0.1, 0.8))
			s.cam.fov = lerpf(40.0, 30.0, u)
			s.look(Vector3(-8.5, 3.6, 17.0) + Vector3(0, -3.0, -8.0) * u, ship.position + Vector3(0, 1.0, 2.0), -3.0)
			set_cloud(s, sky_mat, 0.04 + CineKit.ramp(u, 0.25, 0.95) * 0.9)
			s.white = CineKit.ramp(u, 0.55, 0.98)
			s.shake = 0.1)
	return s
