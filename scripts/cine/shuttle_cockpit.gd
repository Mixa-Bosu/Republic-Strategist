class_name ShuttleCockpit
extends Node
## The cockpit of the attack shuttle: clear glass, a pilot at the stick, 18
## buttons that light up under his finger and shine in his visor, screens that
## come on. Outside her close-ups it stays hidden behind dark glass.
##
##   var cab := ShuttleCockpit.on(ship)          # glass clear, everything dark and off
##   var pilot := cab.seat(rig)                  # a TrooperRig made without a rifle -> PilotSeat; his look
##                                               # from look_for({"role": "Pilot", ...}): the visor is a pilot's
## and every frame, whatever the shot wants of these:
##   cab.power(0.0 .. 1.0)                       # screens and lamps come on
##   cab.press("r", "Over2", t)                  # t 0..1: his hand goes there, pushes (0.5: it lights), goes back
##   cab.tap("l", ["Over4", "Over5", "Over6"], s)  # s in seconds: several in a row
##   cab.key("Dash3", 1.0)                       # or light one without a hand
##   cab.stick(roll, pitch)  cab.throttle(0..1)  # -1..1; his fists go along
##   cab.to_throttle(0..1)                       # his left hand from the stick over to the throttle
##   cab.shut()                                  # dark glass again, cockpit hidden, pilot gone
##
## Buttons: "Over1".."Over6" over his head, "Dash1".."Dash6" under the middle
## screen, "Side1".."Side6" on the starboard board. "Hatch" is the big red one
## in the bay by the hatch (AttackShuttle.hatch_button()).
##
## Which hand: over his head the one on the far side from the camera, or his arm
## hides his face. Under the screens and on the starboard board the right one
## (the left cuff tears there). "Side3" lies under the hood's lip: light it with
## key(), not by hand.

const WHITE := Color(1.0, 0.93, 0.80)
const AMBER := Color(1.0, 0.62, 0.20)
const BLUE := Color(0.45, 0.80, 1.0)
const GREEN := Color(0.45, 1.0, 0.62)
## The colour each button lights up in, 1 to 6.
const TINTS := {
	"Over": [AMBER, WHITE, BLUE, BLUE, WHITE, AMBER],
	"Dash": [AMBER, WHITE, BLUE, AMBER, GREEN, BLUE],
	"Side": [WHITE, AMBER, BLUE, GREEN, WHITE, AMBER],
}
const KEY_GLOW := 2.4             ## how bright a lit cap is (over about 1 it blooms)
const CAP := Color(0.42, 0.42, 0.43)   ## the caps are darker than their picture, so an unlit one looks unlit
const PUSH := 0.0035              ## how far a cap goes in, metres
## The light the lit buttons of each board throw on him.
const SPILL := {"Over": 0.25, "Dash": 0.6, "Side": 0.6}
## Layers of their own, so that her lamps light the cabin and him but not the hull
## and the canopy's frame, and the buttons' light doesn't fall on the other caps.
const CABIN := 1 << 19
const SPILLED := 1 << 18
const EYES := Vector3(0.042, 1.651, 0.137)    ## the middle of a lens on a pilot's helmet (the man standing)
const SHEET := 1024.0
## Where each screen's picture lies on the sheet (x, y, w, h).
const RECT := {"Screen1": Rect2(0, 0, 690, 466), "Screen2": Rect2(696, 0, 323, 348), "Screen3": Rect2(696, 354, 323, 348), "Screen4": Rect2(0, 472, 398, 292)}
## How his hand comes at each board (PilotSeat.touch): straight up to the box over
## his head, between the horns of the stick and over its hub to the middle one,
## past the stick under the hood's lip to the starboard one.
const REACH := {
	"Over": {"aim": Vector3(-0.29, 0.91, -0.24), "palm": Vector3(0.3, 0.0, -1.0)},
	"Dash": {"palm": Vector3(0.3, -1.0, 0.0), "elbow": Vector3(1.0, -0.2, 0.0), "curl": 0.55, "straight": 0.0, "thumb": 0.3, "lift": 18.0},
	"Side": {"aim": Vector3(0.05, -0.1, -0.99), "palm": Vector3(0.2, -1.0, 0.0), "curl": 0.55, "lift": 10.0},
}
## How far he leans forward for it, degrees (the rest of Side 10, of Over 0). For
## the Dash no more than his arm needs: any lower and it's in the stick.
const LEAN := {"Dash1": 8.0, "Dash2": 7.0, "Dash3": 6.0, "Dash4": 5.0, "Dash5": 5.0, "Dash6": 6.0}
const POKE := 0.02                ## how high over a button his finger stops before it goes down on it
const TIP := 0.0055               ## from the middle of his fingertip to the cap it presses
const HALF := {"Screen1": Vector2(0.095, 0.0642), "Screen2": Vector2(0.05, 0.0539), "Screen3": Vector2(0.05, 0.0539)}

const GLASS := "
shader_type spatial;
render_mode cull_disabled, depth_draw_never, shadows_disabled;
uniform vec4 tint : source_color = vec4(0.62, 0.78, 0.85, 1.0);
uniform float thin = 0.035;
uniform float edge = 0.30;
void fragment() {
	float f = pow(1.0 - abs(dot(normalize(NORMAL), normalize(VIEW))), 3.5);
	ALBEDO = tint.rgb * 0.5;
	ROUGHNESS = 0.08;
	ALPHA = mix(thin, edge, f);
}"

## His visor as a mirror: every lit button and the three screens in front of
## him, worked out from where they really are, each lens like one side of a
## pair of sunglasses. A true mirror would only show them to a camera in just
## the right spot, so each lens is turned to look at the boards wherever the
## camera stands, and slides a little as it moves.
const VISOR := "
shader_type spatial;
uniform sampler2D skin : source_color;
uniform sampler2D sheet : source_color;
uniform mat4 to_ship = mat4(1.0);
uniform vec3 eye_l;
uniform vec3 eye_r;
uniform vec3 crown = vec3(0.0, 1.0, 0.0);
uniform vec3 board;
uniform vec3 above;
uniform vec4 at[21];
uniform vec4 u[21];
uniform vec4 v[21];
uniform vec4 col[21];
uniform vec4 pic[21];
uniform float strength = 2.0;
vec3 bent(vec3 p, vec3 n, vec3 a, vec3 cam, vec3 to, float r) {
	vec3 m = normalize(normalize(cam - a) + normalize(to - a));
	return normalize(normalize(mix(m, n, 0.07)) + (p - a) / r);
}
void fragment() {
	ALBEDO = texture(skin, UV).rgb * 0.6;
	ROUGHNESS = 0.16;
	SPECULAR = 0.2;
	mat4 back = to_ship * INV_VIEW_MATRIX;
	vec3 p = (back * vec4(VERTEX, 1.0)).xyz;
	vec3 cam = back[3].xyz;
	vec3 n = normalize(mat3(back) * NORMAL);
	vec3 e = normalize(p - cam);
	float side = dot(p - (eye_l + eye_r) * 0.5, normalize(eye_l - eye_r));
	vec3 eye = side > 0.0 ? eye_l : eye_r;
	vec3 r0 = reflect(e, bent(p, n, eye + crown * 0.0075, cam, above, 0.075));
	vec3 r1 = reflect(e, bent(p, n, eye + crown * 0.002, cam, board, 0.125));
	vec3 sum = vec3(0.0);
	for (int i = 0; i < 21; i++) {
		if (col[i].a <= 0.0) { continue; }
		vec3 r = i < 6 ? r0 : r1;
		vec3 k = cross(u[i].xyz, v[i].xyz);
		float d = dot(r, k);
		if (d > -0.001) { continue; }
		float t = dot(at[i].xyz - p, k) / d;
		if (t <= 0.0) { continue; }
		vec3 h = p + r * t - at[i].xyz;
		vec2 q = vec2(dot(h, u[i].xyz) / u[i].w, dot(h, v[i].xyz) / v[i].w);
		vec2 o = abs(q);
		if (pic[i].z > 0.0) {
			if (o.x < 1.0 && o.y < 1.0) {
				sum += textureLod(sheet, pic[i].xy + vec2(q.x * 0.5 + 0.5, 0.5 - q.y * 0.5) * pic[i].zw, 1.5).rgb * col[i].a;
			}
		} else {
			vec2 c = smoothstep(vec2(1.0), vec2(0.7), o);
			vec2 w = max(o - 0.7, 0.0);
			sum += col[i].rgb * col[i].a * max(c.x * c.y, 0.20 * exp(-dot(w, w) * 0.9));
		}
	}
	EMISSION = sum * strength * smoothstep(0.006, 0.016, abs(side)) * (0.35 + 0.65 * smoothstep(0.05, 0.5, dot(-e, n)));
}"

var ship: Node3D
var pilot: PilotSeat
var visor: ShaderMaterial
var lit := {}                     # button -> 0..1
var _tint := {}
var _on := 0.0
var _home := {}                   # node -> where it rests
var _mat := {}                    # node or name -> its own copy of the material
var _spill := {}                  # "Over"/"Dash"/"Side" -> OmniLight3D
var _lamps: Array = []
var _gone := false
var _stale := false               # the visor's list of lights wants making anew
var _at := {}                     # "l"/"r" -> the button that hand is at
static var _shaders := {}


static func on(s: Node3D) -> ShuttleCockpit:
	for k in s.get_children():
		if k is ShuttleCockpit and not (k as ShuttleCockpit)._gone:
			return k                  # (it is open already)
	var c := ShuttleCockpit.new()
	c.ship = s
	s.add_child(c)
	c._open()
	return c


## Everything that is only there for the close-ups (it hangs one step down, under
## the model's own root).
static func _parts(s: Node3D) -> Array:
	return s.find_children("*", "MeshInstance3D", true, false).filter(func(n: Node) -> bool:
		var called := String(n.name)
		return called in ["Cockpit", "Yoke", "Throttle"] or called.begins_with("Screen") or (called.begins_with("Key_") and called != "Key_Hatch"))


## Hides the cockpit behind dark glass. AttackShuttle.create() does this.
static func hide_in(s: Node3D, hide := true) -> void:
	for n: Node3D in _parts(s):
		n.visible = not hide
	var g := AttackShuttle.part(s, "Glass") as MeshInstance3D
	if hide:
		g.set_surface_override_material(0, null)
		g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	else:
		var m := ShaderMaterial.new()
		m.shader = _shader("glass", GLASS)
		g.set_surface_override_material(0, m)
		g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _open() -> void:
	RenderingServer.frame_pre_draw.connect(_place_visor)
	hide_in(ship, false)
	for n: MeshInstance3D in _parts(ship):
		var cap := String(n.name).begins_with("Key_")
		n.layers |= CABIN if cap else CABIN | SPILLED
		if cap:
			_own(String(n.name))
	# the light the screens and the small lamps give him, and a warm one over his shoulder
	var sit := AttackShuttle.spot(ship, "Pilot").origin
	for d in [[Color(0.55, 0.86, 1.0), 0.40, 1.4, Vector3(0.0, 0.90, -0.62)], [Color(1.0, 0.72, 0.45), 0.35, 1.7, Vector3(0.36, 1.48, -0.25)]]:
		var o := _omni(d[0], d[2], sit + d[3])
		_lamps.append([o, d[1]])
	power(0.0)


func _omni(c: Color, reach: float, at: Vector3) -> OmniLight3D:
	var o := OmniLight3D.new()
	o.light_color = c
	o.omni_range = reach
	o.omni_attenuation = 1.2
	o.light_energy = 0.0
	o.light_specular = 0.0
	o.light_cull_mask = CABIN
	o.position = at
	ship.add_child(o)
	return o


## Puts him in the seat: fists on the stick, boots on the pedals.
## `throttle_hand`: his left on the throttle instead.
func seat(rig: TrooperRig, throttle_hand := false) -> PilotSeat:
	if is_instance_valid(pilot):
		if is_instance_valid(pilot.rig) and pilot.rig != rig:
			pilot.rig.queue_free()
		pilot.free()
	visor = null
	_at.clear()
	if rig.get_parent() != ship:
		if rig.get_parent() != null:
			rig.get_parent().remove_child(rig)
		ship.add_child(rig)
	rig.transform = AttackShuttle.spot(ship, "Pilot").orthonormalized()
	pilot = PilotSeat.on_rig(rig, ship)
	for m: VisualInstance3D in rig.find_children("*", "VisualInstance3D", true, false):
		m.layers |= CABIN | SPILLED
	on_throttle(throttle_hand)
	pilot.hold("r", AttackShuttle.part(ship, "GripR"))
	pilot.press("l", AttackShuttle.part(ship, "PedalL"))
	pilot.press("r", AttackShuttle.part(ship, "PedalR"))
	_make_visor(rig)
	rig._process(0.0)          # sat down in this picture already, not in the next
	pilot._process(0.0)
	return pilot


## His left hand on the throttle, or back on the stick.
func on_throttle(yes: bool) -> void:
	if not is_instance_valid(pilot):
		return
	pilot.hold("l", AttackShuttle.part(ship, "GripT" if yes else "GripL"))
	pilot.elbows.l = 0.3 if yes else 0.55


## His left hand from the stick (0) over to the throttle (1), about 0.8 s: the hand
## opens, goes out and over, and closes on the lever. After stick() and throttle().
func to_throttle(k: float) -> void:
	if not is_instance_valid(pilot):
		return
	if k <= 0.0 or k >= 1.0:
		pilot.loosen.l = 0.0
		on_throttle(k >= 1.0)
		return
	var u := TrooperRig.ease(k, 0.10, 0.90)
	var back := ship.global_transform.affine_inverse()
	var a := (back * AttackShuttle.part(ship, "GripL").global_transform).orthonormalized()
	var b := (back * AttackShuttle.part(ship, "GripT").global_transform).orthonormalized()
	var m := a.interpolate_with(b, u)
	m.origin += Vector3(-0.10, 0.12, 0.0) * sin(PI * u)
	pilot.hold("l", m)
	pilot.elbows.l = lerpf(0.55, 0.30, u)
	pilot.loosen.l = smoothstep(0.0, 0.14, k) * (1.0 - smoothstep(0.86, 1.0, k))


## The screens and the lit pips: 0 off, 1 on. They come on one after the other.
func power(k: float) -> void:
	_on = clampf(k, 0.0, 1.0)
	var i := 0
	for called in ["Screen1", "Screen2", "Screen3", "Screen4"]:
		var m := _own(called)
		var up := smoothstep(0.12 * i, 0.12 * i + 0.34, _on)
		# a flicker as each one wakes
		m.emission_energy_multiplier = 0.80 * up * (0.55 + 0.45 * absf(sin(up * 19.0)) if up < 1.0 else 1.0)
		i += 1
	for called in ["Cockpit", "Yoke", "Throttle"]:
		_own(called).emission_energy_multiplier = smoothstep(0.0, 0.5, _on)
	for l in _lamps:
		(l[0] as OmniLight3D).light_energy = float(l[1]) * (0.12 + 0.88 * _on)
	_reflect()


## Lights a button's cap (0 off, 1 on).
func key(called: String, k: float, tint := Color(0, 0, 0, 0)) -> void:
	k = clampf(k, 0.0, 1.0)
	var group := called.left(4)
	if tint.a <= 0.0:
		tint = TINTS[group][int(called.right(1)) - 1] if TINTS.has(group) else AttackShuttle.RED_LAMP
	lit[called] = k
	_tint[called] = tint
	var m := _own("Key_" + called)
	m.emission = tint
	m.emission_energy_multiplier = KEY_GLOW * k
	if TINTS.has(group):
		_shine(group)
		_reflect()


## Every button of a board at once ("Over", "Dash", "Side").
func keys(group: String, k: float) -> void:
	for i in 6:
		key("%s%d" % [group, i + 1], k)


## One press, `t` from 0 to 1: the hand ("l" or "r") leaves the stick, the cap
## goes in and lights at 0.5, the hand goes back. `lean`: how far he bends to it (degrees).
## 1.2 to 1.6 s look right. Presses that are over or not begun don't disturb the
## one under way, so a scene can call them all every frame.
func press(hand: String, called: String, t: float, tint := Color(0, 0, 0, 0), lean := -1.0) -> void:
	var there := smoothstep(0.0, 0.40, t) * (1.0 - smoothstep(0.62, 1.0, t))
	var inward := smoothstep(0.40, 0.48, t) * (1.0 - smoothstep(0.54, 0.62, t))
	push(called, inward)
	if t >= 0.5 and float(lit.get(called, 0.0)) < 1.0:
		key(called, 1.0, tint)
	elif t < 0.5 and float(lit.get(called, 0.0)) > 0.0:
		key(called, 0.0, tint)
	if not is_instance_valid(pilot):
		return
	if there > 0.0:
		var cap := AttackShuttle.spot(ship, "Press_" + called)
		var off := 1.0 - smoothstep(0.33, 0.41, t) * (1.0 - smoothstep(0.61, 0.69, t))
		cap.origin += cap.basis.y.normalized() * (TIP - PUSH * inward + POKE * off)      # (over it, then onto it and in with it)
		pilot.touch(hand, cap, there, _way(hand, called.left(4), cap.origin))
		_at[hand] = called
		if lean < 0.0:
			lean = 0.0 if called.begins_with("Over") else float(LEAN.get(called, 10.0))
		pilot.sway.y = lean * there
	elif _at.get(hand, "") == called:       # only the button his hand is at sends it home
		pilot.touch(hand, null, 0.0)
		_at.erase(hand)
		if _at.is_empty():
			pilot.sway.y = 0.0


## From one button straight to the next without going back to the stick, `u` 0..1
## (about 0.3 s): after press(hand, a, t) up to 0.62, before press(hand, b, t) from 0.40.
func along(hand: String, a: String, b: String, u: float) -> void:
	if not is_instance_valid(pilot):
		return
	var m := AttackShuttle.spot(ship, "Press_" + a).interpolate_with(AttackShuttle.spot(ship, "Press_" + b), TrooperRig.ease(u))
	m.origin += m.basis.y.normalized() * (TIP + POKE * sin(PI * clampf(u, 0.0, 1.0)))
	pilot.touch(hand, m, 1.0, _way(hand, b.left(4), m.origin))


## REACH for a button at `at`. Under the screens his arm has to go over the stick:
## his wrist stays between its horns, and higher the nearer it comes to the one on his side.
static func _way(hand: String, group: String, at: Vector3) -> Dictionary:
	var way: Dictionary = REACH.get(group, {}).duplicate()
	if group == "Dash":
		var out := at.x if hand == "r" else -at.x
		var aim := Vector3(out * 3.0 - 0.17, -0.70 - 1.2 * out, 0.0)
		way.aim = Vector3(aim.x, aim.y, -sqrt(maxf(1.0 - aim.length_squared(), 0.1)))
	return way


## Several buttons of one board in a row, `t` in seconds since his hand left the
## stick: the first goes in at 0.55 s, the next ones every `gap` s, and he is
## back on the stick at tap_time(). Call it every frame, before and after too.
func tap(hand: String, names: Array, t: float, gap := 0.5) -> void:
	var group := String(names[0]).left(4)
	var spots := []
	var inward := 0.0
	for i in names.size():
		var a := t - 0.55 - gap * i                     # seconds since this one was hit
		var k := smoothstep(-0.07, 0.0, a) * (1.0 - smoothstep(0.07, 0.15, a))
		push(names[i], k)
		inward = maxf(inward, k)
		var on := 1.0 if a >= 0.0 else 0.0
		if float(lit.get(names[i], 0.0)) != on:
			key(names[i], on)
		spots.append(AttackShuttle.spot(ship, "Press_" + String(names[i])))
	if not is_instance_valid(pilot):
		return
	var last := 0.55 + gap * (names.size() - 1) + 0.15
	var there := smoothstep(0.0, 0.48, t) * (1.0 - smoothstep(last, last + 0.55, t))
	if there <= 0.0:
		if String(_at.get(hand, "")) in names:
			pilot.touch(hand, null, 0.0)
			_at.erase(hand)
			if _at.is_empty():
				pilot.sway.y = 0.0
		return
	# a small hop from cap to cap, still while one is down
	var i := clampi(int((t - 0.55 - 0.12) / gap), 0, maxi(names.size() - 2, 0))
	var u := smoothstep(0.0, 1.0, (t - 0.55 - 0.12 - gap * i) / (gap - 0.19)) if names.size() > 1 else 0.0
	var j := mini(i + 1, names.size() - 1)
	var m := (spots[i] as Transform3D).interpolate_with(spots[j], u)
	var off := 1.0 - smoothstep(0.38, 0.48, t) * (1.0 - smoothstep(last - 0.03, last + 0.07, t))
	m.origin += m.basis.y.normalized() * (TIP - PUSH * inward + POKE * (off + sin(PI * u)))
	pilot.touch(hand, m, there, _way(hand, group, m.origin))
	_at[hand] = names[i]
	var bend := 0.0 if group == "Over" else 10.0
	pilot.sway.y = lerpf(float(LEAN.get(names[i], bend)), float(LEAN.get(names[j], bend)), u) * there


static func tap_time(names: Array, gap := 0.5) -> float:
	return 0.55 + gap * (names.size() - 1) + 0.15 + 0.55


## How far a cap is pushed in, 0..1.
func push(called: String, k: float) -> void:
	var n := AttackShuttle.part(ship, "Key_" + called)
	if not _home.has(n):
		_home[n] = n.transform
	n.position = (_home[n] as Transform3D).origin - AttackShuttle.spot(ship, "Press_" + called).basis.y.normalized() * PUSH * clampf(k, 0.0, 1.0)


## The stick: roll -1..1 (+ to starboard), pitch -1..1 (+ pulled back to him).
func stick(roll: float, pitch := 0.0) -> void:
	var n := AttackShuttle.part(ship, "Yoke")
	if not _home.has(n):
		_home[n] = n.transform
	n.rotation.z = deg_to_rad(-18.0) * clampf(roll, -1.0, 1.0)
	n.position = (_home[n] as Transform3D).origin + Vector3(0.0, 0.0, 0.03 * clampf(pitch, -1.0, 1.0))


## The throttle lever: 0 pulled back, 1 right ahead.
func throttle(k: float) -> void:
	var n := AttackShuttle.part(ship, "Throttle")
	if not _home.has(n):
		_home[n] = n.transform
	n.rotation.x = deg_to_rad(lerpf(14.0, -18.0, clampf(k, 0.0, 1.0)))


## Dark glass again and everything as it was. Keep it open from the first shot of
## him to the last: this sends him home and forgets which buttons are lit.
func shut() -> void:
	if _gone:
		return
	_gone = true
	for l in _lamps:
		(l[0] as Node).queue_free()
	for g in _spill:
		(_spill[g] as Node).queue_free()
	if is_instance_valid(pilot) and is_instance_valid(pilot.rig):
		pilot.rig.queue_free()
	for n in _home:
		(n as Node3D).transform = _home[n]
	for called in _mat:
		(AttackShuttle.part(ship, called) as MeshInstance3D).set_surface_override_material(0, null)
	hide_in(ship)
	queue_free()


## Just before the picture is drawn, so his visor is right whoever moved the ship last.
func _place_visor() -> void:
	if visor != null and not _gone and is_instance_valid(ship) and is_instance_valid(pilot) and is_instance_valid(pilot.rig) and ship.is_inside_tree():
		if _stale:
			_stale = false
			_mirror()
		var back := ship.global_transform.affine_inverse()
		var head := back * pilot.rig.bone_moved("head")
		visor.set_shader_parameter("to_ship", back)
		visor.set_shader_parameter("eye_l", head * EYES)
		visor.set_shader_parameter("eye_r", head * (EYES * Vector3(-1, 1, 1)))
		visor.set_shader_parameter("crown", head.basis.y.normalized())


# ---- inside

static func _shader(called: String, code: String) -> Shader:
	if not _shaders.has(called):
		var s := Shader.new()
		s.code = code
		_shaders[called] = s
	return _shaders[called]


## A part's own copy of its material, its lights ready to be turned up and down.
func _own(called: String) -> StandardMaterial3D:
	if _mat.has(called):
		return _mat[called]
	var n := AttackShuttle.part(ship, called) as MeshInstance3D
	var m := n.mesh.surface_get_material(0).duplicate() as StandardMaterial3D
	if called.begins_with("Key_"):
		if called != "Key_Hatch":
			m.albedo_color = CAP
		m.emission_enabled = true
		m.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
		m.emission_texture = m.albedo_texture      # (the cap shines, its sign stays dark)
		m.emission_energy_multiplier = 0.0         # (off until key() says so)
	if called.begins_with("Screen"):
		m.metallic_specular = 0.12                 # (or the lamps burn white spots into the glass)
	n.set_surface_override_material(0, m)
	_mat[called] = m
	return m


## The lit buttons of one board throw one light between them.
func _shine(group: String) -> void:
	var sum := 0.0
	var c := Color(0, 0, 0)
	var at := Vector3.ZERO
	for i in 6:
		var called := "%s%d" % [group, i + 1]
		var k := float(lit.get(called, 0.0))
		if k <= 0.0:
			continue
		var s := AttackShuttle.spot(ship, "Press_" + called)
		sum += k
		at += (s.origin + s.basis.y.normalized() * 0.05) * k
		c += (_tint[called] as Color) * k
	if not _spill.has(group):
		_spill[group] = _omni(Color.WHITE, 0.95, Vector3.ZERO)
		(_spill[group] as OmniLight3D).light_cull_mask = SPILLED
	var o: OmniLight3D = _spill[group]
	o.visible = sum > 0.0
	if sum > 0.0:
		o.position = at / sum
		o.light_color = Color(c.r / sum, c.g / sum, c.b / sum)
		o.light_energy = float(SPILL[group]) * (1.0 - exp(-0.55 * sum))


func _make_visor(rig: TrooperRig) -> void:
	var h := rig.find_child("pilot_helmet_smd", true, false) as MeshInstance3D
	if h == null or h.mesh.get_surface_count() < 2:
		push_warning("ShuttleCockpit: he has no pilot's helmet on, nothing will shine in his visor")
		return
	var old := h.get_active_material(1) as StandardMaterial3D
	visor = ShaderMaterial.new()
	visor.shader = _shader("visor", VISOR)
	if old != null:
		visor.set_shader_parameter("skin", old.albedo_texture)
	visor.set_shader_parameter("sheet", (_own("Screen1")).emission_texture)
	visor.set_shader_parameter("board", AttackShuttle.spot(ship, "Face_Screen1").origin + Vector3(0.0, -0.075, 0.0))
	visor.set_shader_parameter("above", (AttackShuttle.spot(ship, "Press_Over3").origin + AttackShuttle.spot(ship, "Press_Over4").origin) * 0.5)
	h.set_surface_override_material(1, visor)
	_reflect()


## (Once a picture, however many buttons changed.)
func _reflect() -> void:
	_stale = true


func _mirror() -> void:
	var at := PackedVector4Array()
	var u := PackedVector4Array()
	var v := PackedVector4Array()
	var col := PackedVector4Array()
	var pic := PackedVector4Array()
	for group in ["Over", "Dash", "Side"]:
		for i in 6:
			var called := "%s%d" % [group, i + 1]
			_quad(at, u, v, AttackShuttle.spot(ship, "Press_" + called), Vector2(0.018, 0.017))
			var c: Color = _tint.get(called, Color.BLACK)
			col.append(Vector4(c.r, c.g, c.b, 1.8 * float(lit.get(called, 0.0))))
			pic.append(Vector4())
	for called in ["Screen1", "Screen2", "Screen3"]:
		var r: Rect2 = RECT[called]
		_quad(at, u, v, AttackShuttle.spot(ship, "Face_" + called), HALF[called])
		col.append(Vector4(1, 1, 1, 0.9 * _own(called).emission_energy_multiplier))
		pic.append(Vector4(r.position.x / SHEET, r.position.y / SHEET, r.size.x / SHEET, r.size.y / SHEET))
	for e in [["at", at], ["u", u], ["v", v], ["col", col], ["pic", pic]]:
		visor.set_shader_parameter(e[0], e[1])


## A flat thing's middle, its right and its up (as he sees it), and half its size.
func _quad(at: PackedVector4Array, u: PackedVector4Array, v: PackedVector4Array, t: Transform3D, half: Vector2) -> void:
	var out := t.basis.y.normalized()
	var up := (Vector3.UP - out * out.y).normalized() if absf(out.y) < 0.8 else (Vector3.FORWARD - out * out.dot(Vector3.FORWARD)).normalized()
	var right := up.cross(out)
	at.append(Vector4(t.origin.x, t.origin.y, t.origin.z, 0))
	u.append(Vector4(right.x, right.y, right.z, half.x))
	v.append(Vector4(up.x, up.y, up.z, half.y))
