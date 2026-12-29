class_name BriefSound
extends RefCounted
## What the briefing (CineBrief) sounds like: the hall, the gunships, the
## droid's map, the men's boots and the music.

const THEME := 51.0             ## the theme comes in as they fall out: it is at its height when the gunships go
const TREADS := 0.155           ## metres an ankle is off the deck at most when the boot is down
const FAR := 25.0               ## metres from the camera a boot is still heard

## [second, what, dB]
const CUES := [
	# (the walker that comes by the camera, foot after foot)
	[0.90, "step_b2", -14.0], [1.63, "step_b2", -9.0], [2.05, "servo_turn", -12.0], [2.36, "step_b2", -4.0], [2.80, "servo_turn", -10.0], [3.09, "step_b2", -2.0], [3.50, "servo_turn", -13.0], [3.82, "step_b2", -6.0],
	[4.55, "step_b2", -12.0],
	[0.35, "laat_pass", -3.0],
	[7.12, "servo_turn", -13.0], [7.21, "holo_on", -2.0],
	[50.95, "switches", -6.0], [51.50, "holo_off", -4.0], [52.1, "servo_turn", -15.0],
	[60.35, "laat_start", 0.0], [61.10, "ramp_move", 0.0], [61.72, "ramp_thud", 0.0],
	[61.80, "cockpit_on", -8.0], [61.85, "switches", -5.0], [62.3, "switches", -7.0],
	[62.75, "laat_pass", 0.0], [63.25, "laat_pass", 4.0], [65.35, "laat_pass", 1.0],
]
## [from, till, what, dB, seconds it fades in, and out]
const BEDS := [
	[0.0, 59.3, "room_hangar", -3.0, 0.8, 0.6],
	[59.0, -1.0, "room_hangar", -1.0, 0.4],
	[0.0, 5.6, "laat_out", -6.0, 0.2, 3.0],
	[52.0, 60.0, "laat_out", -6.0, 5.0, 1.0],
	[7.4, 51.6, "holo_hum", -4.0, 0.5, 0.2],
	[59.6, -1.0, "laat_out", 2.0, 2.0],
]

var _feet := {}                 ## a man's boot -> [where it was, is it down, when it last trod, the cut, since when he is in it]
var _themed := false


static func make(s: CineShot) -> BriefSound:
	s.sounds = CUES.duplicate(true)
	s.beds = BEDS.duplicate(true)
	return BriefSound.new()


## Every boot in the picture that comes down on the deck is heard, the near
## ones best: the men's round the map and those who go by (BriefLife), as far
## as FAR.
func frame(b: CineBrief.Brief, cut: int, dt: float) -> void:
	# (A picture out of turn: nothing sounds.)
	if dt <= 0.0:
		return
	if b.t >= THEME and not _themed:
		_themed = true
		if b.music:
			Sfx.battle_music(true, "ground", b.world)
	for role: String in b.men:
		_treads(b, role, b.men[role].rig, cut, dt)
	for i in (b.life as BriefLife).men.size():
		var m: Dictionary = b.life.men[i]
		var runs: bool = not (m.legs as Array).is_empty() and String(m.legs[int(m.leg)].clip).begins_with("run/")
		_treads(b, "by%d" % i, m.rig, cut, dt, 2.5 if runs else 0.0)


## One man's. `more`: how much louder he treads than somebody who walks (dB).
func _treads(b: CineBrief.Brief, who: String, rig: TrooperRig, cut: int, dt: float, more := 0.0) -> void:
	for side: String in ["l_foot", "r_foot"]:
		var key := who + side
		if not rig.visible:
			_feet.erase(key)
			continue
		var at := rig.bone_pos(side)
		var was: Array = _feet.get(key, [at, true, -1.0, cut, b.t])
		var pace := (at - (was[0] as Vector3)).length() / dt
		var down: bool = at.y - CineBrief.deck_at(at.x, at.z) < TREADS and pace < 0.9 if int(was[3]) == cut else true
		# (not in his first moments in a picture: he is only being put there)
		var since := float(was[4]) if int(was[3]) == cut else b.t
		if down and not bool(was[1]) and b.t - float(was[2]) > 0.25 and b.t - since > 0.12:
			was[2] = b.t
			var far := at.distance_to(b.s.cam.position)
			if far < FAR:
				b.s.sounds.append([b.t, "step_deck", clampf(3.0 + more - 4.0 * log(maxf(far, 1.0)) / log(2.0), -14.0, 1.0)])
		var lifted := pace > 1.4
		_feet[key] = [at, down or (bool(was[1]) and not lifted), was[2], cut, since]
