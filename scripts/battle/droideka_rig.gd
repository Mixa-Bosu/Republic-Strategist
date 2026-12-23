class_name DroidekaRig
extends DroidRig
## A droideka (Dec 22): "Droideka" by Marcus Olsen, cut into stiff parts on the
## B1's bone names, so the body layer, the wrecks and the Fighter treat it as
## they do any droid. It scuttles on three legs, and when it has to run it
## curls up where it stands, rolls there and opens again: the Fighter waits
## for CURL and OPEN, and turns the wheel by the ground it covers (`spin`), so
## nothing slides. Its clips are its own
## (assets/anims/droid_droideka.res). The bubble shield is only the picture:
## set_shield() and shield_hit() are for whoever writes the rule.

const CURL := 0.42                     # seconds until it is a wheel (the clip settles a little longer)
const OPEN := 0.65                     # seconds to get back on its legs
const AROUND := 5.1                    # the way round the wheel, for hips one metre up
const FRONT := Vector3(0, -1, 0)       # which way its parts face, in the skeleton's own space
const SHIELD_R := Vector3(1.12, 1.12, 1.25)
const SHIELD_SHADER := "
shader_type spatial;
render_mode unshaded, blend_add, cull_back, depth_draw_never, shadows_disabled;
uniform vec3 col : source_color = vec3(0.35, 0.7, 1.0);
uniform float power = 1.0;
uniform vec4 hit = vec4(0.0, 0.0, 1.0, 9.0);   // where (a direction), and how long ago
varying vec3 at;
void vertex() { at = normalize(VERTEX); }
void fragment() {
	float edge = pow(1.0 - abs(dot(normalize(NORMAL), normalize(VIEW))), 2.6);
	vec2 g = vec2(atan(at.x, at.z) * 9.0, at.y * 11.0);
	g.x += step(1.0, mod(g.y, 2.0)) * 0.5;
	vec2 c = abs(fract(g) - 0.5);
	float net = smoothstep(0.42, 0.5, max(c.x, c.y)) * 0.12;
	float d = acos(clamp(dot(at, normalize(hit.xyz)), -1.0, 1.0));
	float ring = exp(-pow((d - hit.w * 2.4) * 7.0, 2.0)) * exp(-hit.w * 3.2) + exp(-d * d * 9.0) * exp(-hit.w * 7.0);
	float beat = 0.92 + 0.08 * sin(TIME * 3.0 + at.y * 6.0);
	ALBEDO = col * (edge * 0.75 * beat + net * (0.35 + edge) + 0.035 + ring * 1.6) * power;
}
"

static var _shield_shader: Shader

var spin := -1.0                       # turns the wheel has made since it curled up (-1 = still curling)

var _rolled := false                   # curled up (or curling)
var _muzzles := []
var _left := false                     # which gun fires next
var _bubble: MeshInstance3D
var _bubble_mat: ShaderMaterial
var _power := 0.0
var _want_power := 0.0
var _hit_t := 9.0


func _build_rigged(droid_kind: String, commander: bool, variant: String) -> bool:
	if not super(droid_kind, commander, variant):
		return false
	_muzzles = [_sk.find_bone("ValveBiped.Bip01_R_Muzzle"), _sk.find_bone("ValveBiped.Bip01_L_Muzzle")]
	return true


func _process(delta: float) -> void:
	_t += delta
	_recoil = move_toward(_recoil, 0.0, delta * 6.0)
	_shield_frame(delta)
	_hear_wheel()
	if _player == null or _dying:
		return
	var want: String = _drive if _drive != "" else String(CLIP_FOR.get(state, "idle"))
	var roll := want == "run_forward"
	var now := String(_player.current_animation)
	if roll and _rolled and spin >= 0.0:
		if now != "run_forward":
			_player.play("run_forward", 0.0)
		_player.speed_scale = 0.0
		_player.seek(fposmod(spin, 1.0) * _player.current_animation_length, true)
	elif now in ["roll_in", "roll_out"]:
		pass                           # let it finish
	elif roll != _rolled:
		_rolled = roll
		if not roll:
			spin = -1.0
			Sfx.play_at("droideka_open", self, 0.0, 0.03)
		_player.speed_scale = 1.0
		_player.play("roll_in" if roll else "roll_out", 0.06)
	else:
		_player.speed_scale = _drive_speed if _drive != "" else 1.0
		if now != want:
			_player.play(want, 0.0 if roll else 0.18)
	if body != null:
		body.active = not _rolled
	_model.position.z = _model_z - _recoil * 0.05


var _wheel: AudioStreamPlayer3D
var _turned := 0.0


## The rumble of the wheel, for as long as it goes round.
func _hear_wheel() -> void:
	var goes := _rolled and not _dying and spin >= 0.0 and spin != _turned
	_turned = spin
	if goes and _wheel == null:
		_wheel = Sfx.loop_at("droideka_roll", self, 0.0, 9.0, 45.0)
	elif not goes and _wheel != null:
		Sfx.fade_out(_wheel, 0.25)
		_wheel = null


## Is it a wheel just now? (It can't fire, and it has no shield.)
func rolled() -> bool:
	return _rolled


## It was one already when it came into sight.
func be_rolled() -> void:
	_rolled = true
	spin = 0.0
	drive("run_forward")


func recoil() -> void:
	super()
	_left = not _left


func muzzle() -> Vector3:
	var i: int = _muzzles[1 if _left else 0] if _muzzles.size() == 2 else -1
	if i == -1:
		return global_transform * Vector3(0, 0.8, 0.9)
	return _sk.global_transform * _sk.get_bone_global_pose(i).origin


## For its BodyLayer: between the guns, the way they point.
func barrel(to_rig: Transform3D) -> Array:
	if _hand_r == -1 or _hand_l == -1:
		return [Vector3(0, 0.85, 0), Vector3(0, 0, 1)]
	var r := to_rig * _sk.get_bone_global_pose(_hand_r)
	var l := to_rig * _sk.get_bone_global_pose(_hand_l)
	return [(r.origin + l.origin) * 0.5, (r.basis * FRONT + l.basis * FRONT).normalized()]


func hold_weapon(_layer: BodyLayer, _w: float, _aim: Vector3) -> void:
	pass                               # its guns are its hands


func play_death() -> bool:
	_want_power = 0.0
	return super()


# ---------------------------------------------------------------- the bubble

## 0 = off, 1 = full. It fades in and out, and goes while it rolls.
func set_shield(power: float) -> void:
	_want_power = clampf(power, 0.0, 1.0)
	if _bubble != null or _want_power <= 0.0:
		return
	if _shield_shader == null:
		_shield_shader = Shader.new()
		_shield_shader.code = SHIELD_SHADER
	_bubble_mat = ShaderMaterial.new()
	_bubble_mat.shader = _shield_shader
	var ball := SphereMesh.new()
	ball.radius = 1.0
	ball.height = 2.0
	ball.radial_segments = 40
	ball.rings = 20
	_bubble = MeshInstance3D.new()
	_bubble.mesh = ball
	_bubble.scale = SHIELD_R
	_bubble.position = Vector3(0, 0.82, 0)
	_bubble.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_bubble.material_override = _bubble_mat
	add_child(_bubble)


## A shot stopped by the bubble, at a place in the world: a ring runs out from it.
func shield_hit(at: Vector3) -> void:
	if _bubble == null:
		return
	var d := (_bubble.global_transform.affine_inverse() * at).normalized()
	_hit_t = 0.0
	_bubble_mat.set_shader_parameter("hit", Vector4(d.x, d.y, d.z, 0.0))


## Where a bolt from here to there meets the bubble, in the world.
func skin(from: Vector3, to: Vector3) -> Vector3:
	if _bubble == null:
		return to
	var back := _bubble.global_transform.affine_inverse()
	var a := back * from
	var d := (back * to - a)
	var b := a.dot(d)
	var c := a.length_squared() - 1.0
	var disc := b * b - d.length_squared() * c
	if c <= 0.0 or disc < 0.0:
		return to
	var t := (-b - sqrt(disc)) / d.length_squared()
	return from.lerp(to, t) if t > 0.0 and t < 1.0 else to


## Is the bubble there to be hit?
func shield_up() -> bool:
	return _bubble != null and _power > 0.2


func _shield_frame(delta: float) -> void:
	if _bubble == null:
		return
	_power = move_toward(_power, 0.0 if _rolled else _want_power, delta * 3.5)
	_bubble.visible = _power > 0.01
	_bubble_mat.set_shader_parameter("power", _power)
	if _hit_t < 3.0:
		_hit_t += delta
		var h: Vector4 = _bubble_mat.get_shader_parameter("hit")
		h.w = _hit_t
		_bubble_mat.set_shader_parameter("hit", h)
