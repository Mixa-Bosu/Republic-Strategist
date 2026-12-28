extends RefCounted
## Three of the clips a man stands with were taken from somebody who had one
## leg far out to his side, stiff, on its toe (his ankles 0.58 m apart, one of
## them 7 cm up), whatever his hands were doing. (Casper, Dec 28: "there is
## also a trooper hitting the stanky leg to the left".) They keep their hands,
## their heads and their backs, and stand on the legs of a clip that stands the
## way people do. Done once, on the clips everybody shares: nobody has the
## old legs any more.

const STANDS := {"life/datapad": "walk/reading", "life/typing": "walk/reading", "life/sip": "walk/reading"}
const LEGS := ["Thigh", "Calf", "Foot", "Toe0"]
const POSES := 30.0            # a second

static var _done := false


static func set_right() -> void:
	if _done:
		return
	_done = true
	for key: String in STANDS:
		var a := _clip(key)
		var b := _clip(STANDS[key])
		if a != null and b != null:
			_stand(a, b)


static func _clip(key: String) -> Animation:
	var lib := TrooperRig.anim_lib(key.get_slice("/", 0))
	var c := key.get_slice("/", 1)
	return lib.get_animation(c) if lib != null and lib.has_animation(c) else null


## The track that turns that bone, or moves it.
static func _track(a: Animation, bone: String, type := Animation.TYPE_ROTATION_3D) -> int:
	for t in a.get_track_count():
		if a.track_get_type(t) == type and String(a.track_get_path(t).get_concatenated_subnames()).ends_with("Bip01_" + bone):
			return t
	return -1


## Legs and hips of `a` out of `b`, as often round as fits. What his hips are
## turned otherwise by then goes out of the small of his back.
static func _stand(a: Animation, b: Animation) -> void:
	var hips := _track(a, "Pelvis")
	var spine := _track(a, "Spine")
	var to_hips := _track(b, "Pelvis")
	if hips < 0 or spine < 0 or to_hips < 0:
		return
	var rounds := maxf(1.0, roundf(a.length / b.length))
	var n := ceili(a.length * POSES)
	var at := []
	for i in n + 1:
		at.append([a.length * i / n, fposmod(b.length * rounds * i / n, b.length) if i < n else 0.0])
	var back := []
	for t: Array in at:
		var up := a.rotation_track_interpolate(hips, t[0]) * a.rotation_track_interpolate(spine, t[0])
		back.append((b.rotation_track_interpolate(to_hips, t[1]).inverse() * up).normalized())
	_write(a, spine, at, func(i: int, _s: float) -> Quaternion: return back[i])
	for S in ["L_", "R_"]:
		for bone: String in LEGS:
			var from := _track(b, S + bone)
			var to := _track(a, S + bone)
			if from >= 0 and to >= 0:
				_write(a, to, at, func(_i: int, s: float) -> Quaternion: return b.rotation_track_interpolate(from, s))
	_write(a, hips, at, func(_i: int, s: float) -> Quaternion: return b.rotation_track_interpolate(to_hips, s))
	var moves := _track(a, "Pelvis", Animation.TYPE_POSITION_3D)
	var by := _track(b, "Pelvis", Animation.TYPE_POSITION_3D)
	if moves >= 0 and by >= 0:
		while a.track_get_key_count(moves) > 0:
			a.track_remove_key(moves, 0)
		for t: Array in at:
			a.position_track_insert_key(moves, t[0], b.position_track_interpolate(by, t[1]))


static func _write(a: Animation, track: int, at: Array, what: Callable) -> void:
	var all := []
	for i in at.size():
		all.append(what.call(i, at[i][1]))
	while a.track_get_key_count(track) > 0:
		a.track_remove_key(track, 0)
	for i in at.size():
		a.rotation_track_insert_key(track, at[i][0], all[i])
