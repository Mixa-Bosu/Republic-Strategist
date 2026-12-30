extends LiveSet
## The room where the Separatists put you to sleep (story/chip/opening.txt),
## seen from inside your pod: the drawn picture (assets/vn/backgrounds/
## stasis_pod.jpg) from the other side of the glass. The pane comes round and
## shuts, the cold comes down, frost grows over the glass, the sound goes dull,
## then it's dark.
##
##   [view seat eyes only]     your head, held in the pod's padding
##   [do shut]                 the pane comes round and shuts       [wait_cue shut]
##   [do frost 0.7 12]         frost over so much of it, in so many seconds
##   [do sleep]                the rest of it: all frost, all quiet, and your eyes
##                             shut (about seven seconds)
##   [do lids 1 3]             your eyes shut, in so many seconds (0: open)
##   [do see MARK]             you look there ([do see] straight ahead)
##
## The lab where they had you and the hold they got you out of are built on
## this one (sep_lab.gd, convoy_hold.gd): your own head, what your eyes do, the
## pod and its glass, and the droids' walk are all here.

const POD_R := 0.655              # the glass, from the pod's middle
const POD_LO := 0.40              # and where it begins and ends
const POD_HI := 2.54
const POD_HALF := 88.0            # degrees of it, to either side
const ARC := 1.02                 # metres of glass to either side the wiping is drawn for

var _told := false                # does the scene know who shows it (`stage`, LivePlace)

# ---------------------------------------------------------------- your head

## Where your head is to be, what it turns to and how far it's tipped: it goes
## there by itself, with some weight. The mouse looks round from there.
var head_at := Vector3(0, 1.7, 0)
var head_see := Vector3(0, 1.7, 4)
var head_roll := 0.0
var head_quick := 2.4             # how quickly it gets there (a spring's pull)
var dizzy := 0.0                  # it swims
var breath_every := 3.6           # seconds
var breath_deep := 1.0
var zoom := 1.0                   # your eyes narrow on something
var wide := Vector2(0.75, 0.42)   # how far the mouse turns it (radians)
var _pos := Vector3.ZERO
var _pos_v := Vector3.ZERO
var _aim := Vector2.ZERO
var _aim_v := Vector2.ZERO
var _roll := 0.0
var _roll_v := 0.0
var _set := false
var _breath := 0.0
var _jolt := 0.0                  # a blow you feel, dying away


## Your head is there at once.
func head_cut() -> void:
	_set = false


func _head(delta: float) -> void:
	_find()
	if stage == null:
		return
	var d := head_see - (head_at if not _set else _pos)
	var want := Vector2(atan2(d.x, d.z), atan2(d.y, Vector2(d.x, d.z).length()))
	if not _set:
		_set = true
		_pos = head_at
		_pos_v = Vector3.ZERO
		_aim = want
		_aim_v = Vector2.ZERO
		_roll = head_roll
		_roll_v = 0.0
	var dt := minf(delta, 0.05)
	var q := head_quick
	_pos_v += ((head_at - _pos) * q * q - _pos_v * 2.0 * q) * dt
	_pos += _pos_v * dt
	var off := Vector2(angle_difference(_aim.x, want.x), want.y - _aim.y)
	_aim_v += (off * q * q - _aim_v * 2.0 * q) * dt
	_aim += _aim_v * dt
	_roll_v += ((head_roll - _roll) * q * q - _roll_v * 2.0 * q) * dt
	_roll += _roll_v * dt
	_breath = fposmod(_breath + delta / breath_every, 1.0)
	_jolt = move_toward(_jolt, 0.0, delta * 1.6)
	# ([Motion: off]: hardly any of it)
	var most := 1.0 if stage.motion else 0.15
	var air := sin(_breath * TAU) * breath_deep * most * minf(zoom, 1.0)
	var swim := dizzy * 0.05 * most * minf(zoom, 1.0)
	var hit := _jolt * most
	var yaw := _aim.x + sin(t * 0.47) * (0.008 + swim) + sin(t * 23.0) * 0.012 * hit
	var up := _aim.y + air * 0.006 + sin(t * 0.61 + 1.0) * (0.005 + swim * 0.8) + sin(t * 29.0 + 1.0) * 0.016 * hit
	var tip := _roll + sin(t * 0.39 + 2.0) * (0.004 + swim * 1.3) + sin(t * 19.0) * 0.012 * hit
	stage._seat = Transform3D(Basis.from_euler(Vector3(-up, yaw, tip)), _pos + Vector3(0, air * 0.007, 0))
	stage._seat_wide = wide


func _find() -> void:
	if _told:
		return
	var n: Node = stage if stage != null else get_parent()
	while n != null and not n is LiveStage:
		n = n.get_parent()
	stage = n
	if stage != null:
		_told = true
		_stage_is(stage)


## The first moment there's somebody to show it to.
func _stage_is(_s: LiveStage) -> void:
	pass


func _exit_tree() -> void:
	if stage != null and is_instance_valid(stage):
		stage._seat_wide = Vector2(1.35, 0.8)
	if RenderingServer.frame_pre_draw.is_connected(_before_draw):
		RenderingServer.frame_pre_draw.disconnect(_before_draw)
	muffle(0.0, 0.0)


# ---------------------------------------------------------------- your eyes

## What lies between you and the picture: your lids, a blur, what pain does,
## and the pod's glass with everything that's on it. It's drawn over the whole
## picture, so whatever happens out there comes through it: bolts, fire, smoke.
const EYES := "
shader_type canvas_item;
render_mode unshaded;
uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_linear_mipmap;
uniform float lids = 0.0;          // 0 wide open, 1 shut
uniform float soft = 0.0;          // nothing is sharp
uniform float twice = 0.0;         // you see everything twice
uniform float edge = 0.0;          // it's getting dark round the edges
uniform vec4 wash = vec4(0.0);     // a colour over it all
uniform float grey = 0.0;
uniform float px = 0.001;          // one line of the picture
uniform vec3 keen = vec3(0.0);     // what you do see sharply: where in the picture, and how much round it

uniform float pane = 0.0;          // is there glass in front of you
uniform mat3 ray;                  // from the picture into the pod's own space
uniform vec3 eye;
uniform vec2 span;
uniform float turned = 0.0;        // how far round the pane has gone
uniform float half_way = 1.536;
uniform vec4 glass = vec4(0.655, 0.40, 2.54, 1.02);
uniform float frost = 0.0;
uniform float lamp = 1.0;          // the pod's own light, on the frost
uniform vec3 lamp_col : source_color = vec3(0.56, 0.86, 1.0);
uniform vec3 fog = vec3(0.0);      // your breath on it: metres round, metres up, how much
uniform sampler2D ice : repeat_enable, filter_linear_mipmap;
uniform sampler2D fern : repeat_enable, filter_linear_mipmap;
uniform sampler2D wiped : repeat_disable, filter_linear;
uniform vec4 crack = vec4(0.0);    // metres round, metres up, how far it runs, how hot it still is

float hash(float n) { return fract(sin(n * 91.345) * 47453.5453); }

vec3 seen(vec2 uv, float r) {
	if (r < 0.0004) { return textureLod(screen, uv, 0.0).rgb; }
	float lod = clamp(log2(r / px) - 1.6, 0.0, 6.0);
	vec3 sum = textureLod(screen, uv, lod).rgb * 1.4;
	float n = 1.4;
	float a0 = fract(sin(dot(floor(uv / px), vec2(12.9898, 78.233))) * 43758.5453) * 0.6;
	for (int i = 0; i < 12; i++) {
		float k = sqrt((float(i) + 0.6) / 12.0);
		float a = float(i) * 2.39996 + a0;
		sum += textureLod(screen, clamp(uv + vec2(cos(a) * 0.5625, sin(a)) * k * r, 0.001, 0.999), lod).rgb;
		n += 1.0;
	}
	return sum / n;
}

void fragment() {
	vec2 uv = SCREEN_UV;
	float blur = soft;
	vec3 add = vec3(0.0);
	vec3 rime = vec3(0.0);
	float cover = 0.0;
	if (pane > 0.5) {
		vec2 n = uv * 2.0 - 1.0;
		vec3 d = normalize(ray * vec3(n.x * span.x, -n.y * span.y, -1.0));
		float a = max(dot(d.xz, d.xz), 0.00001);
		float b = dot(eye.xz, d.xz);
		float c = dot(eye.xz, eye.xz) - glass.x * glass.x;
		vec3 p = eye + d * ((-b + sqrt(max(b * b - a * c, 0.0))) / a);
		float ang = atan(p.x, p.z) - turned;
		vec2 g = vec2(ang * glass.x, p.y);
		float room = min(half_way * glass.x - abs(g.x), min(g.y - glass.y, glass.z - g.y));
		float here = smoothstep(0.0, 0.006, room);
		// frost: it comes in from the metal, feathers first
		float big = texture(ice, g * vec2(0.9, 0.7)).r;
		float mid = texture(ice, g * 2.7 + 0.37).r;
		float leaf = max(texture(fern, vec2(g.x * 0.82 + g.y * 0.57, g.y * 0.82 - g.x * 0.57) * vec2(2.5, 0.85) + vec2(big, mid) * 0.12).r,
			texture(fern, vec2(g.x * 0.70 - g.y * 0.71, g.y * 0.70 + g.x * 0.71) * vec2(2.9, 0.95) + vec2(mid, big) * 0.12 + 0.4).r);
		float fine = texture(fern, vec2(g.x * 0.94 + g.y * 0.34, g.y * 0.94 - g.x * 0.34) * vec2(7.0, 2.6) + vec2(mid, big) * 0.08 + 0.21).r;
		float rub = texture(wiped, vec2(g.x / glass.w * 0.5 + 0.5, (g.y - glass.y) / (glass.z - glass.y))).r;
		float reach = frost * 2.0 - room * 1.35 + (big - 0.5) * 0.75 + (leaf - 0.5) * 0.35;
		float thick = smoothstep(0.0, 0.42, reach) * (0.50 + 0.50 * smoothstep(0.35, 1.45, reach)) * here;
		float first = smoothstep(-0.16, 0.05, reach) * smoothstep(0.42, 0.8, leaf + fine * 0.25) * here;
		thick = max(thick * (0.72 + 0.28 * mid), first * 0.55);
		// (what a hand has wiped away: a smear is left of it)
		float smear = rub * (0.8 + 0.2 * smoothstep(0.35, 0.6, texture(ice, vec2(g.x * 9.0 + g.y * 2.0, g.y * 0.8)).r));
		thick *= 1.0 - 0.97 * smear;
		float wet = fog.z * exp(-dot((g - fog.xy) * vec2(1.0, 1.25), (g - fog.xy) * vec2(1.0, 1.25)) * 26.0) * here;
		wet *= 0.8 + 0.4 * mid;
		vec2 bend = (vec2(texture(ice, g * 3.1).r, texture(ice, g * 3.1 + 0.5).r) - 0.5) * (0.016 * thick + 0.010 * wet + 0.004 * rub);
		uv += bend;
		blur = max(blur, max(0.026 * thick, 0.016 * wet) + 0.0008 * rub);
		cover = clamp(thick * 0.86 + wet * 0.34, 0.0, 0.94);
		float up = smoothstep(glass.y, glass.z, g.y);
		vec3 own = lamp_col * lamp * (0.035 + 0.13 * up * up + 0.10 * pow(up, 7.0));
		own *= 0.50 + 0.55 * leaf + 0.30 * smoothstep(0.45, 0.9, fine) + 0.40 * mid;
		vec3 through = textureLod(screen, uv, 5.0).rgb;
		rime = own + through * (0.72 + 0.42 * leaf + 0.22 * smoothstep(0.45, 0.9, fine) + 0.20 * mid);
		// the glass itself: what of the pod's lamps it throws back
		float shine = exp(-pow((abs(ang) - 1.22) * 9.0, 2.0)) * 0.05 + exp(-pow((glass.z - g.y) * 7.0, 2.0)) * 0.05 * lamp;
		add += lamp_col * shine * here;
		if (crack.z > 0.0) {
			vec2 v = g - crack.xy;
			float r = length(v);
			float th = atan(v.y, v.x);
			float cr = 0.0;
			// (they run out straight, with a kink here and there)
			for (int i = 0; i < 15; i++) {
				float fi = float(i);
				float k1 = 0.05 + 0.10 * hash(fi + 21.0);
				float at = 6.2832 * (fi + 0.8 * hash(fi + 3.0)) / 15.0 + (hash(fi + 5.0) - 0.5) * 0.5 * max(r - k1, 0.0) / max(r, 0.001) + (hash(fi + 8.0) - 0.5) * 0.7 * max(r - k1 * 2.2, 0.0) / max(r, 0.001);
				float o = abs(sin((th - at) * 0.5)) * 2.0 * r;
				float run = crack.z * (0.25 + 0.75 * hash(fi * 7.1));
				cr = max(cr, smoothstep(mix(0.0030, 0.0009, clamp(r / run, 0.0, 1.0)), 0.0, o) * step(r, run));
			}
			float slice = th * 11.0 / 6.2832;
			float chord = r * cos((fract(slice) - 0.5) * 6.2832 / 11.0);
			for (int i = 1; i < 4; i++) {
				float hh = hash(floor(slice) + float(i) * 13.0);
				float ring = float(i * i) * 0.010 + 0.022 * hh + 0.010;
				cr = max(cr, 0.55 * smoothstep(0.0016, 0.0, abs(chord - ring)) * step(0.48, hh));
			}
			cr = max(cr, smoothstep(0.018, 0.006, r + (fine - 0.5) * 0.01));
			cr *= here;
			// (round the hole the heat has eaten the frost away)
			float melt = smoothstep(0.17, 0.05, r + (mid - 0.5) * 0.09) * here * step(0.001, crack.z);
			cover *= 1.0 - 0.9 * melt;
			blur = mix(blur, 0.0, melt);
			uv += normalize(v + 0.0001) * cr * 0.01;
			add += vec3(0.62, 0.8, 0.95) * cr * (0.32 + 0.3 * lamp);
			add += vec3(1.0, 0.42, 0.12) * crack.w * (exp(-r * 34.0) * 2.2 + cr * exp(-r * 9.0)) * here;
		}
	}
	if (keen.z > 0.0) {
		blur = mix(max(blur - soft, 0.0), blur, smoothstep(keen.z * 0.55, keen.z * 1.5, length((uv - keen.xy) * vec2(1.7778, 1.0))));
	}
	vec3 col = seen(uv, blur);
	if (twice > 0.0) {
		vec2 o = vec2(0.045, 0.012) * twice;
		col = mix(col, 0.5 * (seen(uv + o, blur) + seen(uv - o, blur)), min(1.0, twice * 3.0));
	}
	col = mix(col, rime, cover) + add;
	col = mix(col, vec3(dot(col, vec3(0.3, 0.59, 0.11))), grey);
	vec2 q = SCREEN_UV * 2.0 - 1.0;
	col *= mix(1.0, smoothstep(1.55 - edge * 0.95, 0.35 - edge * 0.45, length(q * vec2(0.95, 0.85))), min(1.0, edge * 2.0));
	col = mix(col, wash.rgb, wash.a);
	// your lids: from above more than from below, never quite straight
	float open = (1.0 - lids) * 1.75;
	float top = open * (1.0 - 0.32 * q.x * q.x) - lids * 0.22;
	float low = open * (1.0 - 0.22 * q.x * q.x) + lids * 0.22 - 0.06;
	float gap = smoothstep(-0.02, 0.05 + 0.32 * min(lids * 2.0, 1.0), min(top + q.y, low - q.y));
	col = mix(vec3(0.012, 0.004, 0.003) + col * vec3(0.05, 0.014, 0.01), col, gap) * (1.0 - smoothstep(0.93, 1.0, lids));
	COLOR = vec4(col, 1.0);
}
"

var lids := 0.0
var soft := 0.0
var twice := 0.0
var edge := 0.0
var wash := Color(0, 0, 0, 0)
var grey := 0.0
var keen := Callable()            # gives the point you see sharply while the rest is soft
var keen_r := 0.2                 # and how much round it, in picture heights
var frost := 0.0
var crack := Vector4.ZERO
var _eyes: ColorRect
var _eyes_mat: ShaderMaterial
var _pane_pod := {}               # the pod whose glass you look through
var _wipe: Image
var _wipe_tex: ImageTexture
var _goes := {}                   # what's on its way somewhere: name -> [from, to, seconds, of how many]


static var _ices: Array = []

static func _ice(kind: int) -> Texture2D:
	if _ices.is_empty():
		for i in 2:
			var n := FastNoiseLite.new()
			n.seed = 11 + i
			if i == 0:
				n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
				n.frequency = 0.012
				n.fractal_octaves = 5
			else:
				n.noise_type = FastNoiseLite.TYPE_CELLULAR
				n.cellular_return_type = FastNoiseLite.RETURN_DISTANCE2_SUB
				n.frequency = 0.021
				n.fractal_octaves = 3
				n.fractal_gain = 0.6
				n.domain_warp_enabled = true
				n.domain_warp_amplitude = 26.0
				n.domain_warp_frequency = 0.02
			var im := n.get_seamless_image(256, 256, i == 1, false, 0.15)
			im.generate_mipmaps()
			_ices.append(ImageTexture.create_from_image(im))
	return _ices[kind]


func open_eyes() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	_eyes = ColorRect.new()
	_eyes.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_eyes.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_eyes_mat = CineKit.shader_mat(EYES, {"ice": _ice(0), "fern": _ice(1)})
	_eyes.material = _eyes_mat
	layer.add_child(_eyes)
	RenderingServer.frame_pre_draw.connect(_before_draw)


## Look through this pod's glass from now on ({}: through none).
func look_through(p: Dictionary) -> void:
	_pane_pod = p
	if _wipe == null:
		_wipe = Image.create_empty(96, 100, false, Image.FORMAT_L8)
		_wipe_tex = ImageTexture.create_from_image(_wipe)
	_eyes_mat.set_shader_parameter("wiped", _wipe_tex)


## Something wipes the glass clean at this point of it (metres round, metres up).
func wipe(at: Vector2, r := 0.085) -> void:
	var p := Vector2((at.x / ARC * 0.5 + 0.5) * 96.0, (at.y - POD_LO) / (POD_HI - POD_LO) * 100.0)
	var rx := r / (ARC * 2.0) * 96.0
	var ry := r / (POD_HI - POD_LO) * 100.0
	for y in range(maxi(0, int(p.y - ry * 1.4)), mini(100, int(p.y + ry * 1.4) + 2)):
		for x in range(maxi(0, int(p.x - rx * 1.4)), mini(96, int(p.x + rx * 1.4) + 2)):
			var k := 1.0 - smoothstep(0.55, 1.25, Vector2((x + 0.5 - p.x) / rx, (y + 0.5 - p.y) / ry).length())
			if k > 0.0:
				var was := _wipe.get_pixel(x, y).r
				_wipe.set_pixel(x, y, Color.from_hsv(0, 0, maxf(was, k)))
	_wipe_tex.update(_wipe)


## `name` (one of the numbers above) goes to `to` in so many seconds.
func goes(called: String, to: Variant, seconds: float) -> void:
	_goes[called] = [get(called), to, 0.0, maxf(seconds, 0.001)]


func _going(delta: float) -> void:
	for k in _goes.keys():
		var g: Array = _goes[k]
		g[2] = float(g[2]) + delta
		var u := smoothstep(0.0, 1.0, float(g[2]) / float(g[3]))
		set(k, lerp(g[0], g[1], u))
		if float(g[2]) >= float(g[3]):
			_goes.erase(k)


## Just before the picture is drawn: where your eye is by then.
func _before_draw() -> void:
	if _eyes == null or not is_inside_tree() or stage == null:
		return
	var cam := stage.cam
	if stage.view == "seat":
		cam.fov = LiveStage.FOV_EYES * zoom
	var glass := not _pane_pod.is_empty() and stage.view == "seat"
	var plain := lids <= 0.001 and soft <= 0.0001 and twice <= 0.001 and edge <= 0.001 and wash.a <= 0.001 and grey <= 0.001 and not glass
	_eyes.visible = not plain
	if plain:
		return
	var m := _eyes_mat
	m.set_shader_parameter("px", 1.0 / maxf(float(stage._vp.size.y), 16.0))
	m.set_shader_parameter("lids", clampf(lids, 0.0, 1.0))
	m.set_shader_parameter("soft", soft)
	m.set_shader_parameter("twice", twice)
	m.set_shader_parameter("edge", edge)
	m.set_shader_parameter("grey", grey)
	m.set_shader_parameter("wash", Vector4(wash.r, wash.g, wash.b, wash.a))
	var at := Vector3.ZERO
	if keen.is_valid():
		var p: Vector3 = keen.call()
		if not cam.is_position_behind(p):
			var q := cam.unproject_position(p) / Vector2(stage._vp.size)
			at = Vector3(q.x, q.y, keen_r)
	m.set_shader_parameter("keen", at)
	m.set_shader_parameter("pane", 1.0 if glass else 0.0)
	if not glass:
		return
	var to: Transform3D = (_pane_pod.node as Node3D).global_transform.affine_inverse()
	var size := Vector2(stage._vp.size)
	var tall := tan(deg_to_rad(cam.fov) * 0.5)
	m.set_shader_parameter("ray", to.basis.orthonormalized() * cam.global_basis.orthonormalized())
	m.set_shader_parameter("eye", to * cam.global_position)
	m.set_shader_parameter("span", Vector2(tall * size.x / maxf(size.y, 1.0), tall))
	m.set_shader_parameter("turned", deg_to_rad(float(_pane_pod.turn)))
	m.set_shader_parameter("frost", frost)
	m.set_shader_parameter("lamp", float(_pane_pod.power))
	m.set_shader_parameter("crack", crack)
	# you breathe out on the glass, and it goes again
	var out := smoothstep(0.35, 0.72, _breath) * (1.0 - smoothstep(0.72, 1.0, _breath)) if _breath > 0.35 else 0.0
	var mouth: Vector3 = to * (cam.global_position + Vector3(0, -0.13, 0) - cam.global_basis.z * 0.4)
	m.set_shader_parameter("fog", Vector3(atan2(mouth.x, mouth.z) * POD_R - deg_to_rad(float(_pane_pod.turn)) * POD_R, mouth.y - 0.06, out * 0.75 * breath_deep))


# ---------------------------------------------------------------- what you hear

const BUS := "OpeningScene"
var _hushed := false
var dull := 0.0                   # 0 clear, 1 through thick glass and falling asleep


## Everything this place makes itself goes over a bus of its own, so that
## glass can come between it and your ears.
static func _bus() -> int:
	var i := AudioServer.get_bus_index(BUS)
	if i < 0:
		AudioServer.add_bus()
		i = AudioServer.bus_count - 1
		AudioServer.set_bus_name(i, BUS)
		AudioServer.set_bus_send(i, "Master")
		var low := AudioEffectLowPassFilter.new()
		low.cutoff_hz = 20000.0
		low.resonance = 0.4
		AudioServer.add_bus_effect(i, low)
	return i


static func muffle(k: float, quiet := 0.0) -> void:
	var i := _bus()
	(AudioServer.get_bus_effect(i, 0) as AudioEffectLowPassFilter).cutoff_hz = lerpf(1.0, 0.018, pow(clampf(k, 0.0, 1.0), 0.35)) * 20000.0
	AudioServer.set_bus_effect_enabled(i, 0, k > 0.01)
	AudioServer.set_bus_volume_db(i, -16.0 * quiet)


## A sound of this place's: from a point in it, or (null) from everywhere.
func noise(called: String, at: Variant = null, db := 0.0, pitch := 1.0, unit := 6.0, from_s := 0.0) -> Node:
	if Sfx.muted or _hushed:
		return null
	var s := Sfx.stream(called)
	if s == null:
		return null
	_bus()
	var p: Node
	if at == null:
		var q := AudioStreamPlayer.new()
		q.volume_db = float(Sfx.VOLUME.get(called, 0.0)) + db
		p = q
	else:
		var q := AudioStreamPlayer3D.new()
		q.volume_db = float(Sfx.VOLUME.get(called, 0.0)) + db
		q.unit_size = unit
		q.position = at
		p = q
	p.set("stream", s)
	p.set("bus", BUS)
	p.set("pitch_scale", pitch * randf_range(0.96, 1.04))
	add_child(p)
	p.connect("finished", p.queue_free)
	p.call("play", from_s)
	return p


# ---------------------------------------------------------------- later

var _due: Array = []              # [seconds, what then]

func later(seconds: float, what: Callable) -> void:
	_due.append([seconds, what])


## The next thing begins, though the last one isn't over (you've clicked its
## line away): what was still to come has happened, without a sound.
func _settle() -> void:
	_hushed = true
	for i in 200:
		if _due.is_empty():
			break
		var first := 0
		for k in _due.size():
			if float(_due[k][0]) < float(_due[first][0]):
				first = k
		var e: Array = _due[first]
		_due.remove_at(first)
		(e[1] as Callable).call()
	_hushed = false


func _run_due(delta: float) -> void:
	for e in _due.duplicate():
		e[0] = float(e[0]) - delta
		if float(e[0]) <= 0.0:
			_due.erase(e)
			(e[1] as Callable).call()


# ---------------------------------------------------------------- the droids

## Droids the story walks about like anybody else ([walk droid MARK]): their
## legs go as fast as they do, and they turn their heads to whoever talks.
var walkers := {}                 # id -> {rig, was: Vector3, yaw, speed, turn, steps}

func droid(id: String, kind: String, at: Transform3D, paint := "") -> DroidRig:
	var d := DroidRig.create(false, false, false, kind, paint)
	add_child(d)
	d.transform = at
	d.position.y = _under(at.origin)
	if kind == "tactical":
		# (he has others to shoot for him)
		d.lays_down_arms()
	if id != "":
		men[id] = d
		walkers[id] = {"rig": d, "was": at.origin, "yaw": at.basis.get_euler().y, "speed": 0.0, "turn": 0.0, "steps": 0.0, "kind": kind}
	return d


func _under(p: Vector3) -> float:
	return float(floor_at.call(Vector2(p.x, p.z))) if floor_at.is_valid() else 0.0


func _droids_walk(delta: float) -> void:
	if delta <= 0.0:
		return
	for id in walkers:
		var w: Dictionary = walkers[id]
		var d: DroidRig = w.rig
		if stage == null or not stage.men.has(id):
			d.position.y = lerpf(d.position.y, _under(d.position), 1.0 - exp(-9.0 * delta))
		var v := d.position.distance_to(w.was) / delta
		if v > 9.0:
			v = 0.0           # (he was put there)
		var spin := angle_difference(float(w.yaw), d.rotation.y) / delta
		w.was = d.position
		w.yaw = d.rotation.y
		w.speed = lerpf(float(w.speed), v, 1.0 - exp(-14.0 * delta))
		w.turn = lerpf(float(w.turn), spin, 1.0 - exp(-10.0 * delta))
		if float(w.speed) > 0.18:
			if d.unarmed:
				d.drive("officer/walk", clampf(float(w.speed) / 1.31, 0.45, 1.6), 0.4)
			else:
				d.drive("walk_forward", clampf(float(w.speed) / 1.5, 0.45, 1.6), 0.3)
			w.steps = float(w.steps) + v * delta
			if float(w.steps) > 0.72:
				w.steps = 0.0
				noise("step_b2" if w.kind != "b1" else "step_b1", d.position, -5.0, 1.0)
		elif d.unarmed:
			# (he turns as he walks: small steps on the spot)
			d.drive("officer/walk" if absf(float(w.turn)) > 0.35 else String(w.get("clip", "officer/stand")), clampf(absf(float(w.turn)) * 0.6, 0.6, 1.2) if absf(float(w.turn)) > 0.35 else 1.0, 0.45)
		elif absf(float(w.turn)) > 0.45 and not bool(w.get("aims", false)):
			d.drive("turn_90_left" if float(w.turn) > 0.0 else "turn_90_right", clampf(absf(float(w.turn)) / 1.5, 0.6, 1.5), 0.3)
		else:
			d.drive(String(w.get("clip", "")), 1.0, 0.4)
		if d.body != null and stage != null and stage.men.has(id):
			var m: LiveMan = stage.men[id]
			d.body.look_at = m.looks if m.looks != Vector3.INF else w.get("look")


# ---------------------------------------------------------------- the pod

## A stasis pod: one man upright behind a pane that goes round. Its front
## looks +z. `power` its light; `held` how somebody in it looks ("": nobody).
func pod(at: Vector3, yaw: float, power := 1.0, held := "", seed_v := 0, light := Color("8fdcff")) -> Dictionary:
	var n := Node3D.new()
	n.position = at
	n.rotation_degrees.y = yaw
	add_child(n)
	var steel := worn(Color("5d666e"), 1.2, 0.9, 0.5, 0.45, 0.25)
	var dark := worn(Color("20252b"), 1.2, 0.8, 0.55, 0.3, 0.2)
	var pad := worn(Color("39424b"), 0.9, 0.7, 0.8, 0.0, 0.2)
	var glow := own_paint(Vector3(light.r, light.g, light.b), 1.5 * power)
	var disc := own_paint(Vector3(1, 1, 1).lerp(Vector3(light.r, light.g, light.b), 0.45), 1.35 * power)
	# foot and lid
	lathe([[0.0, 0.0], [0.86, 0.0], [0.86, 0.1], [0.80, 0.16], [0.80, 0.24], [0.72, 0.30], [0.0, 0.30]], dark, Vector3.ZERO, 0, 360, 8, n)
	lathe([[0.70, 0.30], [0.70, 0.36], [0.66, 0.40], [0.0, 0.40]], steel, Vector3.ZERO, 0, 360, 40, n)
	ring_lamp(0.80 * cos(PI / 8.0) + 0.004, Vector3(0, 0.200, 0), glow, 1.3, n, {"out": true, "each": 0.8, "wide": 0.026}).rotation_degrees.y = 22.5
	lathe([[0.0, 2.52], [0.60, 2.52], [0.66, 2.56], [0.70, 2.62], [0.70, 2.78], [0.62, 2.86], [0.44, 2.92], [0.40, 3.02], [0.0, 3.02]], steel, Vector3.ZERO, 0, 360, 40, n)
	lathe([[0.705, 2.66], [0.705, 2.74]], dark, Vector3.ZERO, 0, 360, 40, n)
	var top_ := RangeKit.Heap.new([])
	LampKit.add_own(top_, Transform3D(Basis(Vector3.RIGHT, Vector3.BACK, Vector3.DOWN), Vector3(0, 2.528, 0)), LampKit.stud(0.40, Color.WHITE, 1.4, {"high": 0.036, "collar": 0.05, "throw": 0.0}), disc)
	top_.done(n)
	# the shell behind him, ribbed padding inside, struts at its edges
	lathe([[0.66, 0.38], [0.66, 2.56]], steel, Vector3.ZERO, 100, 260, 24, n)
	var rib := []
	for i in 21:
		rib.append([0.60 - (0.035 if i % 2 == 0 else 0.0), lerpf(0.42, 2.50, i / 20.0)])
	rib.reverse()
	lathe(rib, pad, Vector3.ZERO, 98, 262, 24, n)
	for a in [92.0, 268.0]:
		var d := Vector3(sin(deg_to_rad(a)), 0, cos(deg_to_rad(a)))
		box(Vector3(0.13, 2.2, 0.15), d * 0.65 + Vector3(0, 1.46, 0), dark, n, Vector3(0, a, 0))
		own_lamp(Vector3(0.03, 1.9, 0.02), d * 0.60 + Vector3(0, 1.46, 0.085), Vector3.BACK, glow, n, {"each": 0.64})
		for y in [0.62, 1.05, 1.88, 2.3]:
			box(Vector3(0.17, 0.09, 0.19), d * 0.66 + Vector3(0, y, 0), steel, n, Vector3(0, a, 0))
	# the pane, in its rings and two uprights: all of it goes round together
	var pane := Node3D.new()
	n.add_child(pane)
	for y in [0.66, 1.42]:
		lathe([[0.665, y - 0.025], [0.685, y - 0.025], [0.685, y + 0.025], [0.665, y + 0.025]], dark, Vector3.ZERO, -88, 88, 40, pane)
	for a in [-50.0, 50.0]:
		lathe([[0.664, 0.42], [0.684, 0.42], [0.684, 2.52], [0.664, 2.52]], dark, Vector3.ZERO, a - 1.6, a + 1.6, 2, pane)
		lathe([[0.664, 2.52], [0.664, 0.42]], dark, Vector3.ZERO, a - 1.6, a + 1.6, 2, pane)
	lathe([[0.664, 2.515], [0.690, 2.515], [0.690, 2.55], [0.664, 2.55]], steel, Vector3.ZERO, -88, 88, 40, pane)
	var clear := CineKit.shader_mat("
shader_type spatial;
render_mode blend_add, depth_draw_never, cull_back, unshaded, shadows_disabled;
uniform vec3 c;
void fragment() {
	float f = pow(1.0 - abs(dot(NORMAL, VIEW)), 2.5);
	ALBEDO = c * (0.035 + 0.42 * f);
}", {"c": Vector3(light.r, light.g, light.b)})
	_quiet(lathe([[POD_R, POD_LO], [POD_R, POD_HI]], clear, Vector3.ZERO, -POD_HALF, POD_HALF, 40, pane))
	# hoses out of the lid, a control box on the foot
	for x in [-0.22, 0.2]:
		rod(Vector3(x, 2.9, -0.08), Vector3(x, 5.3, -0.08), 0.06, dark, n)
	box(Vector3(0.44, 0.30, 0.16), Vector3(0, 0.34, 0.80), dark, n, Vector3(-24, 0, 0))
	var scr := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.36, 0.2)
	scr.mesh = q
	scr.material_override = CineKit.shader_mat(BODY, {"seed": float(seed_v)})
	scr.position = Vector3(0, 0.372, 0.878)
	scr.rotation_degrees.x = -24
	n.add_child(_quiet(scr))
	var l := ShipKit.spot(n, Vector3(0, 2.48, 0.02), Vector3(0, 0, 0.05), light.lerp(Color.WHITE, 0.35), 5.0 * power, 32, 2.6, false)
	l.light_specular = 0.5
	l.spot_attenuation = 0.5
	var made := {"node": n, "pane": pane, "turn": 0.0, "power": power, "full": power, "spot": l, "spot_e": 5.0 * power, "glow": glow, "disc": disc, "yaw": yaw}
	if held != "":
		_hang(held, n, seed_v)
	return made


## A body on a small green screen.
const BODY := "
shader_type spatial;
render_mode unshaded;
uniform float seed = 0.0;
float h(vec2 p) { return fract(sin(dot(p, vec2(12.99, 78.23)) + seed) * 43758.5); }
float seg(vec2 p, vec2 a, vec2 b, float r) { vec2 q = p - a; vec2 d = b - a; return length(q - d * clamp(dot(q, d) / dot(d, d), 0.0, 1.0)) - r; }
void fragment() {
	vec2 p = (UV - vec2(0.23, 0.5)) * vec2(1.8, -1.0);
	float d = length(p - vec2(0.0, 0.33)) - 0.055;
	d = min(d, seg(p, vec2(0.0, 0.2), vec2(0.0, -0.02), 0.075));
	d = min(d, min(seg(p, vec2(-0.1, 0.2), vec2(-0.15, -0.05), 0.02), seg(p, vec2(0.1, 0.2), vec2(0.15, -0.05), 0.02)));
	d = min(d, min(seg(p, vec2(-0.045, -0.05), vec2(-0.06, -0.38), 0.028), seg(p, vec2(0.045, -0.05), vec2(0.06, -0.38), 0.028)));
	float line = smoothstep(0.016, 0.0, abs(d));
	float scan = exp(-abs(p.y - 0.4 + fract(TIME * 0.22 + seed) * 0.8) * 30.0) * step(d, 0.0);
	vec2 g = vec2(30.0, 13.0);
	vec2 c = floor(UV * g + vec2(0.0, floor(TIME * 1.3 + seed)));
	vec2 f = fract(UV * g);
	float txt = step(0.48, UV.x) * step(UV.x, 0.95) * step(0.35, h(c)) * step(0.25, f.y) * step(f.y, 0.75) * step(c.x / g.x, 0.6 + 0.35 * h(vec2(2.0, c.y))) * step(0.08, UV.y) * step(UV.y, 0.9);
	ALBEDO = vec3(0.25, 0.95, 0.6) * (0.05 + 0.85 * line + 0.5 * scan + 0.55 * txt);
}
"


## What a pod is worked with: a sloped plate, who's in it on the screen, and
## two rows of keys.
func pod_keys(up: Node3D, at: Vector3, yaw := 0.0) -> Node3D:
	var steel := worn(Color("5d666e"), 1.2, 0.9, 0.5, 0.45, 0.25)
	var dark := worn(Color("20252b"), 1.2, 0.8, 0.55, 0.3, 0.2)
	var top := Node3D.new()
	top.position = at
	top.rotation_degrees = Vector3(38, yaw, 0)
	up.add_child(top)
	box(Vector3(0.36, 0.055, 0.27), Vector3.ZERO, dark, top)
	box(Vector3(0.39, 0.03, 0.30), Vector3(0, -0.022, 0), steel, top)
	var scr := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.30, 0.10)
	scr.mesh = q
	scr.material_override = CineKit.shader_mat(BODY, {"seed": 4.0})
	scr.position = Vector3(0, 0.0295, -0.065)
	scr.rotation_degrees.x = -90
	top.add_child(_quiet(scr))
	var caps := []
	for i in 10:
		caps.append([Vector2(-0.12 + 0.06 * (i % 5), 0.0225 - 0.045 * int(i / 5.0)), Vector2(0.042, 0.031), Color("ffbe6a") if i in [4, 5] else Color("a4e4ff"), [3, 7, 12, 5, 21, 9, 14, 2, 17, 26][i], i == 5])
	LampKit.put(top, Transform3D(LampKit.FLAT, Vector3(0, 0.0235, 0.0445)), LampKit.keys(Vector2(0.31, 0.10), caps, {"paint": Color("2b323a")}))
	return top


## Nothing that glows throws a shadow.
static func _quiet(m: MeshInstance3D) -> MeshInstance3D:
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return m


## The pane goes round: 0 it's shut, 1 it's open.
func pane_to(p: Dictionary, k: float) -> void:
	p.turn = 172.0 * k
	(p.pane as Node3D).rotation_degrees.y = float(p.turn)


func pod_light(p: Dictionary, k: float) -> void:
	p.power = k
	(p.spot as Light3D).light_energy = 5.0 * k
	paint_power(p.glow, 1.5 * k)
	paint_power(p.disc, 1.35 * k)


## What a captive wears: his armour, scuffed, and no helmet.
static func bare(hair: String, face := "") -> String:
	var b := Bodygroups.DEFAULT.duplicate()
	b.armour = "trooper"
	b.helmet = false
	b.hair = hair
	b.face = face
	return "clone_unassigned:" + Bodygroups.encode(b)


const SCUFF := "
shader_type spatial;
render_mode blend_mul, unshaded, depth_draw_never;
uniform sampler2D g : source_color, repeat_enable, filter_linear_mipmap;
uniform float size = 1.0;
varying vec3 p;
varying vec3 n;
void vertex() { p = VERTEX; n = NORMAL; }
void fragment() {
	vec3 w = pow(abs(normalize(n)), vec3(4.0));
	w /= w.x + w.y + w.z;
	vec3 q = p * size;
	float a = dot(texture(g, q.zy).rgb * w.x + texture(g, q.xz).rgb * w.y + texture(g, q.xy).rgb * w.z, vec3(0.333));
	float m = max(dot(textureLod(g, vec2(0.5), 10.0).rgb, vec3(0.333)), 0.01);
	ALBEDO = mix(vec3(1.0), vec3(0.30, 0.26, 0.22), smoothstep(1.16, 0.74, a / m) * 0.95);
}
"

static func scuff(r: Node3D) -> void:
	for x in r.find_children("*", "MeshInstance3D", true, false):
		var m := x as MeshInstance3D
		var called := m.name.to_lower()
		if called.contains("hair") or called.contains("face") or called.contains("head"):
			continue
		m.material_overlay = CineKit.shader_mat(SCUFF, {"g": load(GRIME), "size": 1.7 / maxf(m.get_aabb().size.y, 0.01)})


var _limp: Array = []             # [rig, frames, seed]: hung up a few frames after they're made

func _hang(look: String, up: Node3D, seed_v: int) -> void:
	var r := TrooperRig.create(1.83, Color.WHITE, look, false)
	r.anim_set = "hub"
	r.anim = "unarmed_idle"
	up.add_child(r)
	r.position = Vector3(0, 0.53, 0.02)
	scuff(r)
	LiveStage.show_up(r)
	_limp.append([r, 0, seed_v])


## Hanging in stasis: chin down, arms loose, toes pointing at the floor.
func _hang_them() -> void:
	for e in _limp.duplicate():
		e[1] = int(e[1]) + 1
		if int(e[1]) != 5:
			continue
		_limp.erase(e)
		var r: TrooperRig = e[0]
		var g := RandomNumberGenerator.new()
		g.seed = int(e[2]) + 3
		r.set_process(false)
		for p in r.find_children("*", "AnimationPlayer", true, false):
			(p as AnimationPlayer).active = false
		r.nudge("head", g.randf_range(14, 22), g.randf_range(-9, 9), g.randf_range(-7, 7))
		r.nudge("chest", 5.0)
		r.nudge("l_upper", g.randf_range(-3, 10), 0, g.randf_range(5, 13))
		r.nudge("r_upper", g.randf_range(-3, 10), 0, -g.randf_range(5, 13))
		for s in ["l_", "r_"]:
			r.nudge(s + "foot", 34.0)
			r.nudge(s + "calf", -8.0)


## Cold air falling down in front of your face.
func cold(up: Node3D, at: Vector3, n := 14) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	var q := QuadMesh.new()
	q.size = Vector2.ONE * 0.34
	p.mesh = q
	var mat := BattleFx.paint("smoke_b", Color(1, 1, 1, 1), false)
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.vertex_color_use_as_albedo = true
	mat.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
	mat.distance_fade_min_distance = 0.12
	mat.distance_fade_max_distance = 0.5
	p.material_override = mat
	p.amount = n
	p.lifetime = 1.9
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(0.36, 0.02, 0.1)
	p.direction = Vector3.DOWN
	p.spread = 14.0
	p.gravity = Vector3(0, -0.5, 0)
	p.initial_velocity_min = 0.5
	p.initial_velocity_max = 1.1
	p.angle_max = 360.0
	p.angular_velocity_min = -30.0
	p.angular_velocity_max = 30.0
	var grow := Curve.new()
	grow.max_value = 2.0
	grow.add_point(Vector2(0, 0.4))
	grow.add_point(Vector2(1, 1.7))
	p.scale_amount_curve = grow
	var fade := Gradient.new()
	fade.set_color(0, Color(0.75, 0.9, 1.0, 0.0))
	fade.set_color(1, Color(0.6, 0.8, 0.95, 0.0))
	fade.add_point(0.2, Color(0.75, 0.9, 1.0, 0.22))
	p.color_ramp = fade
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.position = at
	p.emitting = false
	up.add_child(p)
	return p


# ================================================================ this room

const X := 2.57                   # the middle of the room
const MINE := Vector3(X, 0, 0.35)

var mine := {}
var _shut := -1.0                 # seconds since the pane set off
var _air: CPUParticles3D
var _hum: AudioStreamPlayer


func build(_args: Array) -> void:
	sound = "room_reactor"
	sound_db = -13.0
	env.ambient_light_color = Color("3b5878")
	env.ambient_light_energy = 0.8
	env.fog_enabled = true
	env.fog_light_color = Color("17303f")
	env.fog_density = 0.02
	rim = 0.45
	rim_col = Color("9fd8ff")
	open_eyes()
	level(Vector2(-2.5, -7.4), Vector2(7.6, 2.4), 0.03)
	_room()
	mine = pod(MINE, 180.0, 1.0)
	pane_to(mine, 1.0)
	_air = cold(mine.node, Vector3(0, 2.44, 0.42))
	look_through(mine)
	# (what he shuts it with, on a stalk out of the pod's foot, where his hand comes down)
	var by := deg_to_rad(-44.0)
	pod_keys(mine.node, Vector3(sin(by) * 0.80, 1.185, cos(by) * 0.80), -44.0).scale = Vector3.ONE * 0.8
	lathe([[0.0, 0.24], [0.045, 0.24], [0.045, 0.29], [0.026, 0.31], [0.026, 1.14], [0.0, 1.14]], worn(Color("20252b"), 1.2, 0.8, 0.55, 0.3, 0.2), Vector3(sin(by) * 0.765, 0, cos(by) * 0.765), 0, 360, 16, mine.node)
	droid("droid", "tactical", mark("tac", MINE + Vector3(-0.35, 0, -2.15), 10.0))
	droid("guard", "b1", mark("guard", Vector3(X - 2.6, 0, -1.7), 60.0), "security")
	droid("guard2", "b1", mark("guard2", Vector3(X + 2.9, 0, -2.5), -70.0), "security")
	mark("desk", MINE + Vector3(0.50, 0, -1.30), -20.0)
	mark("desk_back", Vector3(X + 1.75, 0, -1.9), 200.0)
	mark("tac_go", Vector3(X - 1.7, 0, -3.1), 205.0)
	mark("you", MINE, 180.0)
	mark("eyes", MINE + Vector3(0, 1.97, 0.28), 180.0)
	start = "you"
	head_at = (marks["eyes"] as Transform3D).origin
	head_see = MINE + Vector3(0, 1.72, -4)
	soft = 0.006
	dizzy = 0.5
	camera("room", Vector3(X + 2.6, 2.9, 1.6), MINE + Vector3(-0.6, 1.3, -1.6), 62.0)


func _room() -> void:
	hall("Room_Medium_R", Vector3.ZERO, 0.0, Color("596878"), 0)
	for i in panes.size():
		pane_glow(i, Vector3(0.45, 0.78, 1.0), 0.42)
	ShipKit.deck(self, "Platform_Metal2", Vector2(-2.5, -7.4), Vector2(7.6, 2.4), 0.03, "engine_deck")
	# the others, across the room from you
	pod(Vector3(X - 1.15, 0, -4.9), 8, 0.9, bare("hair", "fhair1_reference"), 1)
	pod(Vector3(X + 1.35, 0, -5.0), -10, 0.9, bare("hair_slick", "fhair_goatee"), 3)
	pod(Vector3(X - 3.7, 0, -4.4), 34, 0.8, bare("clone_hair_irok"), 2)
	pod(Vector3(X + 3.9, 0, -4.3), -38, 0.8, bare("hair4_reference", "fhair_beard"), 4)
	for i in 4:
		ShipKit.put(self, ["Prop_Cable_1", "Prop_Cable_3"][i % 2], Vector3(X + [-1.3, 1.6, -2.9, 2.9][i], 0.02, [-3.0, -3.2, -2.6, -2.9][i]), i * 1.4, Vector3.ONE * 0.8, "engine")
	ShipKit.spot(self, Vector3(X + 1.2, 4.3, 1.2), Vector3(X - 0.1, 0.6, -2.6), Color("cfe6ff"), 3.6, 34, 9, true)
	ShipKit.lamp(self, Vector3(X, 3.4, -6.4), Color("5fa8d8"), 3.4, 6.5, false)
	for x in [-1, 1]:
		ShipKit.spot(self, Vector3(X + x * 1.7, 4.4, -2.6), Vector3(X + x * 5.0, 1.2, -4.4), Color("a9cfee"), 4.0, 48, 7)
	ShipKit.lamp(self, Vector3(X - 4.3, 2.0, -1.0), Color("ff6a3a"), 1.0, 3.6, false)
	# a desk with their numbers on it, against the left wall
	var term := EnvProps.prop("lab", "Terminal", Color("7d8a92"))
	if term != null:
		add_child(term)
		term.position = Vector3(X - 4.3, 0, -0.9)
		term.rotation_degrees.y = 90
	smoke(Vector3(X, 0.25, -2.6), 2.2, Color(0.5, 0.68, 0.8, 0.10), 8, Vector3(0.1, 0.01, 0.05), Vector3(3.2, 0.1, 2.2), 9.0)


func tick(delta: float) -> void:
	super(delta)
	_run_due(delta)
	_going(delta)
	_hang_them()
	_droids_walk(delta)
	_head(delta)
	_life(delta)


## What this place does by itself (the places built on this one have their own).
func _life(delta: float) -> void:
	if _shut >= 0.0 and _shut < 9.0:
		var was := _shut
		_shut += delta
		var u := clampf(_shut / 1.9, 0.0, 1.0)
		pane_to(mine, 1.0 - u * u * (3.0 - 2.0 * u))
		if was < 1.86 and _shut >= 1.86:
			noise("door_ram", null, -4.0, 1.25)
			noise("armour_swap", null, 2.0, 0.6)
			_jolt = 0.8
			goes("dull", 0.62, 0.5)
			if stage != null:
				stage.shake(3.0, 0.3)
		if was < 2.3 and _shut >= 2.3:
			_air.emitting = true
			noise("gas_burst", null, -7.0, 0.8)
			done.emit("shut")
	muffle(dull, dull * 0.45)
	# (the pod's own hum: what's left when all the rest is gone)
	if _hum != null:
		_hum.volume_db = lerpf(-30.0, -9.0, dull)


func cue(what: String, args := []) -> bool:
	_find()
	var a := String(args[0]) if args.size() > 0 else ""
	var b := String(args[1]) if args.size() > 1 else ""
	var secs := float(b) if b.is_valid_float() else 2.0
	match what:
		"shut":
			_shut = 0.0
			noise("servo_turn", null, -2.0, 0.7)
			noise("ramp_move", null, -8.0, 1.3)
			if _hum == null:
				_hum = Sfx.loop("bacta_tank", self, -30.0)
		"frost":
			goes("frost", float(a), secs)
		"lids":
			goes("lids", float(a), secs)
		"soft":
			goes("soft", float(a), secs)
		"dull":
			goes("dull", float(a), secs)
		"dark":
			goes("edge", float(a), secs)
		"light":
			create_tween().tween_method(func(k): pod_light(mine, k), float(mine.power), float(a), secs)
		"breath":
			breath_every = secs
			breath_deep = float(a)
		"dizzy":
			goes("dizzy", float(a), secs)
		"sleep":
			_settle()
			_sleep()
		"see":
			_look_at(a)
		_:
			return false
	return true


func _sleep() -> void:
	goes("frost", 1.0, 6.5)
	goes("dull", 0.96, 5.0)
	goes("edge", 0.45, 6.5)
	breath_every = 5.4
	breath_deep = 1.5
	head_quick = 1.0
	head_roll = 0.10
	head_see = head_see + Vector3(0, -0.5, 0)
	later(2.6, func(): goes("lids", 0.62, 1.1))
	later(3.8, func(): goes("lids", 0.22, 0.6))
	later(5.0, func(): goes("lids", 0.8, 1.0))
	later(6.1, func(): goes("lids", 1.0, 1.0))
	create_tween().tween_method(func(k): pod_light(mine, k), float(mine.power), 0.35, 6.5)


## You look at a mark, at a man (his head), or straight ahead.
func _look_at(word: String) -> void:
	if word == "" or stage == null:
		head_see = MINE + Vector3(0, 1.72, -4)
	elif marks.has(word):
		head_see = (marks[word] as Transform3D).origin
	elif stage.men.has(stage.key(word)):
		head_see = (stage.men[stage.key(word)] as LiveMan).rig.position + Vector3(0, 1.68, 0)
