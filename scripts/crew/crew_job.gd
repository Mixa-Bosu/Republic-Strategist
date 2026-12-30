class_name CrewJob
extends RefCounted
## What a clone gets on with once he's got where he was going. Bell cuts and
## welds under the gunship, Halves sweeps the mess hall, Rook does his
## push-ups, Soi has six strings in the bunk room, and Finch dances until he
## sees you.
##
## A job is a list of beats, each a clip or a part of one. The last ones are
## `out`: they get him up again and put his things back, and when he has to
## go, or you want a word, he skips to those. CrewWalk calls `tick` while he
## stands there; CrewBody calls `pose` when his clip and his legs are done,
## for his hands and what's in them.

## Jobs that won't do with somebody dead.
const CHEERFUL := ["guitar", "dance", "jacks", "shoot"]
## And how much room one takes on the deck, when it's more than he does.
const WIDE := {"push_ups": 1.0, "jacks": 0.95}
const FUN := 5.0               # metres off when he sees you've seen him dance
const HELD := Vector3(0, 0.93, 0.4)       # a crate in his arms
const LIFTS := [0.30, 0.94]    # metres off the deck his clip has his palms as he takes hold of a crate there, and from where on it's in his arms
const STRINGS := Vector3(-0.13, 1.0, 0.235)   # the guitar, on his model at rest
const NECK := Vector3(0.955, 0.27, 0.1)
const STRUM := -5.0            # dB
const ARMS_UP := [30.0, 26.0]  # degrees over level his arms go up freely as he jumps, and how much further they give after that
const PAD_UP := 0.5            # and how much of his arm's way up from its rest his shoulder pad goes along
const SEAM := Vector3(0, 0.5, 0.87)       # what he's welding, in his own frame, where his place has no other
const RUN := 0.06              # metres to either side of there his flame goes along it
const TIP := 0.175             # and from his palm to that flame
const AGAIN := 0.5             # seconds from one round of it into the next
const CLEAR := 0.2             # metres his palm is off what he wipes before it turns over, and the seconds from there onto it
const CLEARS := 0.3
const BELT := [Vector3(0.22, 1.08, 0.26), Vector3(-0.6, -0.2, 0.75), Vector3(-0.35, -0.85, -0.5), 0.7]      # and where he takes it down to: let go up there, his arm would swing out straight
const LOOSE := ["gest/idle_neutral", "gest/weight_shift", "unarmed_idle"]     # ways to stand with a hand free
const ROUND := Vector3(0.24, 0.0, 0.2)      # his left hand to the broom: round his belt, not through it
const UPRIGHT := [Vector3(-0.33, 0.15, 0.40), Vector3(-0.29, 1.2, 0.37)]     # the broom at his side: where its handle goes in, and his hand
const PUSHES := [6, 4]         # of the broom, on his way out and on his way back (there's the wall)

var walk: CrewWalk
var m: CrewWalk.Man
var kind := ""
var on_the_way := false        # he's off with it to the other end of his job
var leaving := false
var afloor := false            # his boots do what his clip does
var lean := 0.0
var swing := 0.0               # and how far his shoulders come round (CrewBody.swing)
var _way := Vector3.ZERO       # which way round the thing turns between its place and his hands (an axis times its angle), in which beat
var _way_of := ""
var beats := []
var i := -1
var t := 0.0
var _tool: Node3D
var _fire := {}                # the torch's sparks
var _burst := 0.0              # seconds till they stop or start again
var _things := {}              # what he's picked up: {node, home}
var _crate: Node3D
var _from := Transform3D.IDENTITY
var _src := 0                  # the pile it's off
var _to := {}                  # and the one it's for
var _down := false             # and it's touched the deck
var _up := 0.0                 # how far up it is with his hands: 0 where it stands, 1 in his arms
var _hands := CrewHands.new()
var _sound: AudioStreamPlayer3D
var _stream: AudioStream         # what it plays, and its name
var _heard := ""
var _last := 0.0               # where his clip was a frame ago
var _seen := false
var _broom: CrewBroom          # how he sweeps: that has his legs, his hips and the broom
var _shoot: CrewShoot          # a round at the firing range: his carbine, his droids
var _back := false             # he's on his way back
var _at_it := 0.0              # the broom: at his side (0) or sweeping (1)
var _swept := UPRIGHT          # and where he last had it for that, from him
var _rested := 0.0             # seconds his free hand has been where it rests
var _hung := 1.0               # the cloth: under his palm (0) or hanging from his fist (1)
var _wiped := []               # where his hand is clear of what he wipes
var _lies := Basis(Vector3.RIGHT, Vector3.BACK, Vector3.DOWN)      # and how the cloth lies


func _init(w: CrewWalk, man: CrewWalk.Man, what: String) -> void:
	walk = w
	m = man
	kind = what
	if kind == "shoot":
		_shoot = CrewShoot.new(self)
	beats = _plan()
	m.rig.set_meta("job", kind)
	if m.pad != null:
		m.pad.visible = false


## He's been at it a while: you've only just come in.
static func midway(w: CrewWalk, man: CrewWalk.Man, what: String) -> CrewJob:
	var j := CrewJob.new(w, man, what)
	if man.place.has("work"):
		man.yaw = CrewWalk._yaw_to(man.place.at, man.place.work)
		man.rig.rotation = Vector3(0, man.yaw, 0)
	for k in j.beats.size():
		if j.beats[k].do == "work":
			j._start(k, true)
			return j
	j._start(0, true)
	return j


## Is there anything here he could do?
static func can(w: CrewWalk, man: CrewWalk.Man, what: String) -> bool:
	if w.hurt(man.id) or (Game.mourning() != "" and what in CHEERFUL):
		return false
	match what:
		"sweep": return w.tools.has("broom")
		"guitar": return w.tools.has("guitar")
		"shoot": return w.room._range != null and w.room._range.men != null
		"haul":
			# (one pair of hands at a time, or they'd carry them round in circles)
			return man.place.name in CrewLife.PILES and w.can_haul(CrewLife.PILES.find(man.place.name))
	return true


func _plan() -> Array:
	var stand := walk._stand_clip(m)
	var out := []
	match kind:
		"fix":
			out = [_b("down", "life/fixing", 0.15, 1.5, 0.4), _b("work", "life/fixing", 1.5, 4.9, 0.2, randf_range(16.0, 34.0)),
				_b("up", "life/fixing", 5.0, 6.35, 0.25)]
		"hammer":
			for k in randi_range(2, 4):
				out.append(_b("work", "life/hammering", 0.0, 1.0, 0.45, float(randi_range(4, 7))))
				out.append(_b("look", stand, 0.0, 0.0, 0.6, randf_range(2.0, 4.5)))
			out.append(_b("stow", stand, 0.0, 0.0, 0.5, 0.7))
		"wipe":
			for k in randi_range(2, 4):
				out.append(_b("work", "life/wiping", 0.0, 2.37, 0.5, randf_range(5.0, 9.5)))
				out.append(_b("look", stand, 0.0, 0.0, 0.6, randf_range(1.8, 3.6)))
			out.append(_b("stow", stand, 0.0, 0.0, 0.5, 0.7))
		"sweep":
			# (his left arm hangs while his right has the broom: no chin, no belt)
			if not stand in LOOSE:
				var ways := LOOSE.filter(func(c): return not walk._clips_near(m).has(c))
				stand = LOOSE[0] if ways.is_empty() else ways[0]
			out = [_b("take", stand, 0.0, 0.0, 0.5, 1.5), _b("work", stand, 0.0, 0.0, 0.6, 90.0),      # (till he's back)
				_b("home", stand, 0.0, 0.0, 0.5, 1.5), _b("put", stand, 0.0, 0.0, 0.5, 1.85)]      # (as long as his hand needs to come off it)
		"guitar":
			out = [_b("take", stand, 0.0, 0.0, 0.5, 1.6), _b("turn", stand, 0.0, 0.0, 0.5, 1.8), _b("work", "life/guitar", 0.0, 4.0, 0.7, 23.04 * randi_range(1, 2)),
				_b("home", stand, 0.0, 0.0, 0.6, 1.9), _b("put", stand, 0.0, 0.0, 0.5, 1.95)]
		"shoot":
			if not stand in LOOSE:
				stand = LOOSE.pick_random()
			out = [_b("take", stand, 0.0, 0.0, 0.5, CrewShoot.TAKES), _b("work", "loco/idle_aiming", 0.0, 0.0, 0.7, 100.0), _b("put", stand, 0.0, 0.0, 0.7, CrewShoot.TAKES)]
		"push_ups":
			out = [_b("down", "life/burpees", 2.3, 3.32, 0.4), _b("work", "life/push_ups", 0.0, 1.57, 0.2, 1.567 * randi_range(9, 18)),
				_b("up", "life/burpees", 0.0, 1.14, 0.25), _b("after", "life/stretch", 0.0, 5.6, 0.9)]      # (up, and not on into the jump)
		"jacks":
			out = [_b("work", "life/jumping_jacks", 0.0, 1.3, 0.3, 1.3 * randi_range(8, 15)), _b("look", stand, 0.0, 0.0, 0.5, 2.5),
				_b("work", "life/jumping_jacks", 0.0, 1.3, 0.3, 1.3 * randi_range(6, 11)), _b("after", "life/stretch", 0.0, 5.6, 0.5)]
		"stretch":
			out = [_b("work", "life/stretch", 0.0, 5.6, 0.5)]
		"dance":
			out = [_b("work", "life/dance", 0.0, 2.0, 0.4, 2.0 * randi_range(6, 12))]
		"haul":
			var way := _pile_here()
			var trips := mini(walk.pile(way).size(), randi_range(1, 3))
			for k in trips:
				out.append_array([_b("lift", "life/lift_box", 0.0, 1.9, 0.35), _b("go", "", 0.0, 0.0, 0.0, 1.0 - way), _b("set", "life/lift_box", 0.0, 1.9, 0.35)])
				if k < trips - 1:
					out.append(_b("go", "", 0.0, 0.0, 0.0, way))
	for b in out:
		b.out = b.do in ["up", "home", "put", "set", "stow"]
		b.whole = b.out or b.do in ["down", "take", "lift"]   # (nobody stops halfway down)
	return out


static func _b(what: String, clip: String, from := 0.0, to := 0.0, blend := 0.4, secs := 0.0) -> Dictionary:
	return {"do": what, "clip": clip, "from": from, "to": to, "blend": blend, "secs": secs if secs > 0.0 or what == "go" else to - from}


func beat() -> Dictionary:
	return beats[i] if i >= 0 and i < beats.size() else {}


func doing() -> String:
	return beat().get("do", "")


## Is he on his way somewhere with his arms full?
func loaded() -> bool:
	return _crate != null


## The pile he's carrying to is about to go (CrewWalk.make_way): what he has in
## his arms he still puts down, and nothing after that.
func wind_up() -> void:
	var end := i + 1
	if loaded():
		end = maxi(i, 0)
		while end < beats.size() and beats[end].do != "set":
			end += 1
		end += 1
	beats = beats.slice(0, end)


## Time to go, or somebody wants him: he finishes what he can't leave.
func pack() -> void:
	leaving = true


## A frame of it, while he stands there. True when he's done.
func tick(delta: float) -> bool:
	if i < 0:
		return _start(0)
	if on_the_way:
		# Here he is, at the other end.
		on_the_way = false
		return _start(i + 1)
	t += delta
	var b := beat()
	_work(b, delta)
	if leaving and _broom != null:
		_broom.leave()
	elif leaving and not b.whole:
		for k in range(i + 1, beats.size()):
			if beats[k].out and (kind != "haul" or _crate != null):
				return _start(k)
		return true
	if t < float(b.secs) - (0.12 if b.whole and b.clip.begins_with("life/") else 0.0):
		return false
	return _start(i + 1)


## On to a beat. True if there are none left.
func _start(k: int, midway := false) -> bool:
	if doing() == "work":
		_stop_work()
	i = k
	t = 0.0
	if i >= beats.size() or (leaving and beats[i].do == "after"):
		return true
	var b := beat()
	if b.do == "go" or (b.do == "home" and m.pos().distance_to(Vector2(m.place.at.x, m.place.at.z)) > 0.2):
		var to: Dictionary = walk.place_named(CrewLife.PILES[int(b.secs)]) if b.do == "go" else m.place
		on_the_way = not (b.do == "go" and walk._shut(to)) and walk.go(m, to)
		if not on_the_way and b.do == "go" and _crate != null:
			# (there's no getting there just now: back on the pile it came off)
			var set := _b("set", "life/lift_box", 0.0, 1.9, 0.35)
			set["out"] = true
			set["whole"] = true
			beats = beats.slice(0, k) + [set]
			return _start(k)
		return not on_the_way
	afloor = kind in ["push_ups", "jacks"] and b.do in ["down", "work", "up"]
	m.rig.lies_down(1.4 if afloor and kind == "push_ups" else 0.0)
	_play(b, 0.0 if midway else float(b.blend))
	match b.do:
		"down", "work":
			if _tool == null and kind in ["fix", "hammer", "wipe"]:
				_take_tool()
			if b.do == "work":
				if midway:
					t = randf() * float(b.secs) * 0.6
					if kind == "shoot":
						_hands_full("shoot", 0.01)
					if kind == "sweep":
						_sweeps(true)
					for key in ["broom", "guitar"]:
						if key == {"sweep": "broom", "guitar": "guitar"}.get(kind, ""):
							_things = walk.tools[key]
							_hands_full(key, 0.01)
				_start_work()
		"take":
			_things = walk.tools["broom" if kind == "sweep" else "guitar"]
		"lift":
			var at := walk.pile(_pile_here())
			if at.is_empty():
				return true
			_crate = at[-1]
			_from = _crate.global_transform
			_src = _pile_here()
			_up = 0.0
			_crate.set_meta("pile", -1)
		"set":
			_to = {"pile": _pile_here(), "slot": walk.pile(_pile_here()).size()}
			_up = 1.0
	return false


## Which of the two piles he's at.
func _pile_here() -> int:
	return maxi(0, CrewLife.PILES.find(m.place.name))


func _play(b: Dictionary, blend: float) -> void:
	m.clip = b.clip
	if b.clip == "life/stretch":
		walk.rustle(m)
	if b.do == "set":
		m.rig.play_part(b.clip, b.from, b.to, blend, -1.0)
	elif float(b.to) > 0.0:
		m.rig.play_part(b.clip, b.from, b.to, blend, randf_range(0.95, 1.05) * (0.65 if kind == "wipe" else 1.0) if b.do == "work" and kind != "guitar" else 1.0, 0.65 if kind in ["jacks", "hammer"] else -1.0)      # (a hammer begins on its way up)
	else:
		m.rig.clip_speed(1.0)
		m.rig.play_anim(b.clip, blend)


## The same man in a new rig (his look changed).
func dress() -> void:
	m.rig.set_meta("job", kind)
	if _tool != null:
		_tool = null
		_fire = {}
		_take_tool()
	if not beat().is_empty() and doing() != "go":
		_play(beat(), 0.0)


## It's over: everything's where it was, or left where it is.
func clear() -> void:
	_stop_work()
	if _shoot != null:
		_shoot.clear()
		_shoot = null
	if _tool != null and is_instance_valid(_tool):
		var hold := _tool.get_parent()
		(hold if hold is BoneAttachment3D else _tool).queue_free()
	_tool = null
	if not _things.is_empty():
		(_things.node as Node3D).global_transform = _things.home
		_things = {}
	if _crate != null:
		# (he was carrying it: it's on the pile it was for)
		_set_down()
	if _sound != null and is_instance_valid(_sound):
		_sound.queue_free()
	_sound = null
	if m.rig != null and is_instance_valid(m.rig):
		m.rig.remove_meta("job")
		m.rig.clip_speed(1.0)
		m.rig.lies_down(0.0)


# ---------------------------------------------------------------- at it

func _take_tool() -> void:
	var s := "l" if kind == "wipe" else "r"
	var n: Node3D = {"fix": CrewTools.torch, "hammer": CrewTools.hammer, "wipe": CrewTools.rag}[kind].call()
	_tool = m.rig.hand_prop(n, s, 0.004 if kind == "wipe" else 0.022)
	if _tool == null:
		return
	if kind == "wipe":
		_lies = CrewTools.hang(_tool, TrooperRig.ease(_hung), _tool.global_basis, _lies)
	if kind == "fix":
		_fire = CrewTools.sparks(_tool, Vector3(0.175, 0, 0))
		(_fire.light as OmniLight3D).light_cull_mask = m.lit if m.lit != 0 else 1
	for v in _tool.find_children("*", "VisualInstance3D", true, false):
		if not v is Light3D:
			(v as VisualInstance3D).layers = m.lit if m.lit != 0 else 1
	_tool.visible = doing() == "work"


func _start_work() -> void:
	_burst = randf_range(0.2, 0.8)
	_last = 0.0


func _stop_work() -> void:
	_torch(false)
	_no_broom()
	if _sound != null and is_instance_valid(_sound) and _sound.playing and kind in ["guitar", "fix"]:
		var s := _sound
		_sound = null
		var tw := s.create_tween()
		tw.tween_property(s, "volume_db", -50.0, 0.5 if kind == "guitar" else 0.12)
		tw.tween_callback(s.queue_free)


func _play_sound(file: String, db: float, unit: float, loops := false) -> void:
	if not m.rig.is_visible_in_tree():
		return
	if _sound == null or not is_instance_valid(_sound):
		_sound = AudioStreamPlayer3D.new()
		_sound.max_distance = 16.0
		_sound.attenuation_filter_cutoff_hz = 9000.0
		m.rig.add_child(_sound)
		_sound.position = Vector3(0, 1.0, 0.4)
	if _heard != file:
		_heard = file
		_stream = Sfx.looped(file) if loops else Sfx.stream(file)
	var s := _stream
	if s == null or Sfx.muted:
		return
	_sound.stream = s
	_sound.volume_db = db
	_sound.unit_size = unit
	_sound.pitch_scale = 1.0 if loops else randf_range(0.95, 1.05)
	_sound.play(randf() * s.get_length() if file == "weld_torch" else 0.0)


## The song, from wherever he is in it: faint through a shut door.
func _strum(delta: float) -> void:
	var near := m.rig.is_visible_in_tree()
	if _sound == null or not is_instance_valid(_sound) or not _sound.playing:
		if not near:
			return
		_play_sound("job_strings", -30.0 if t > 1.0 else STRUM, 3.2, true)
		if _sound != null and is_instance_valid(_sound) and _sound.stream != null:
			_sound.seek(fmod(t, _sound.stream.get_length()))
	else:
		_sound.volume_db = lerpf(_sound.volume_db, STRUM if near else STRUM - 16.0, 1.0 - exp(-3.0 * delta))


## The torch on or off, and what flies off it.
func _torch(yes: bool) -> void:
	if _fire.is_empty() or not is_instance_valid(_fire.glow):
		return
	if (_fire.glow as Node3D).visible == yes:
		return
	(_fire.glow as Node3D).visible = yes
	(_fire.light as OmniLight3D).visible = yes
	(_fire.sparks as CPUParticles3D).emitting = yes
	if yes:
		_play_sound("weld_torch", 0.0, 2.2, true)
	elif _sound != null and is_instance_valid(_sound):
		_sound.stop()


func _work(b: Dictionary, delta: float) -> void:
	var to := 0.0
	match kind:
		"shoot":
			if b.do == "work" and _shoot.tick(delta):
				b.secs = t
				m.left = minf(m.left, randf_range(3.0, 12.0))      # (one round, and he's off)
			elif b.do == "work" and _shoot.on:
				b.secs = t + 60.0          # (a round that's begun is shot to its end)
			elif b.do != "work":
				_shoot.rests(delta)
			to = _shoot.lean(b.do, t)
		"fix":
			if _tool != null:
				_tool.visible = b.do == "work" or (t > 0.55 if b.do == "down" else t < 0.8)
			if b.do == "work" and m.rig.clip_time() > float(b.to) - AGAIN:
				# (the end of this part isn't where it begins: over into it, not back to it)
				_play(b, AGAIN)
			if b.do == "work" and is_instance_valid(_fire.get("glow")):
				_burst -= delta
				if _burst <= 0.0:
					var now := not (_fire.glow as Node3D).visible
					_burst = randf_range(0.7, 2.4) if now else randf_range(0.5, 1.6)
					_torch(now)
				if (_fire.light as Light3D).visible:
					var k := randf_range(0.55, 1.0)
					(_fire.light as OmniLight3D).light_energy = 2.2 * k
					(_fire.glow as Node3D).scale = Vector3.ONE * (0.6 + 0.6 * k)
		"hammer", "wipe":
			if _tool != null:
				_tool.visible = b.do != "stow" or t < 0.35
			if b.do == "work":
				var at := m.rig.clip_phase()
				var hit := 0.33 if kind == "hammer" else 0.25
				if at >= hit and _last < hit and t > 0.4:
					if kind == "hammer":
						_play_sound("hammer_metal", 0.0, 3.5)
					else:
						_play_sound("job_cloth", -20.0, 1.6)
				_last = at
		"sweep":
			if b.do == "work":
				_sweep(delta)
				to = _broom.bow() if _broom != null else 0.0
			elif b.do == "home":
				walk._face(m, CrewWalk._yaw_to(m.place.at, m.place.face), delta)
			else:
				to = 4.0
		"guitar":
			to = 8.0 if b.do in ["take", "put"] and t < 1.1 else 0.0
			if b.do in ["turn", "work"]:
				walk._face(m, CrewWalk._yaw_to(m.place.at, m.place.work), delta)
			if b.do == "work":
				_strum(delta)
			elif b.do == "home":
				walk._face(m, CrewWalk._yaw_to(m.place.at, m.place.face), delta)
		"haul":
			if b.do == "set" and _crate != null:
				# (here and not in `pose`: nobody poses him behind a shut door)
				if t > 1.35 and not _down:
					_down = true
					_play_sound("crate_stack", 0.0, 2.5)
				if t > 1.5:
					_set_down()
			# (down to the deck is further than his clip goes: the rest is his back)
			var low := 16.0
			if b.do == "lift" and _crate != null:
				low += 22.0 * (1.0 - clampf((_from.origin.y - m.rig.global_position.y) / CrewTools.CRATE.y, 0.0, 1.0))
			elif b.do == "set":
				low += 22.0 * (1.0 - clampf(float(int(_to.get("slot", 0)) / 2), 0.0, 1.0))
			to = low * sin(PI * clampf(t / 1.2, 0.0, 1.0)) if b.do == "lift" else (low * sin(PI * clampf((t - 0.5) / 1.5, 0.0, 1.0)) if b.do == "set" else 0.0)
		"dance":
			if not _seen and walk.room.walking and walk.room._deck == m.deck and m.rig.visible \
					and m.rig.position.distance_to(walk.room._walk.pos) < FUN and CrewLife.room_at(walk.room._walk.pos) == CrewLife.room_at(m.rig.position):
				# (it takes him a moment to notice)
				_seen = true
				b.secs = t + randf_range(0.7, 1.3)
	lean = lerpf(lean, to, 1.0 - exp(-6.0 * delta))
	swing = lerpf(swing, _broom.swing() if _broom != null else 0.0, 1.0 - exp(-8.0 * delta))


## The crate's on its pile.
func _set_down() -> void:
	if _crate != null:
		# (not on the pile by the gunship while the shuttle stands on it)
		walk.stack(_crate, 0 if walk.room._shuttle_in else (_to.pile if not _to.is_empty() else _src))
	_crate = null
	_to = {}
	_down = false
	walk.hauled()


## Did you catch him at it?
func caught() -> bool:
	return _seen


## Up the room and back again, a push at a time.
func _sweep(delta: float) -> void:
	if _broom == null:
		# (round to the way he'll go, the broom at his side)
		if t < 0.35 or walk._face(m, _way_on() + CrewBroom.AWAY, delta) > 0.02 or not m.turn.is_empty() or (m.body != null and not m.body.settled()):
			return
		_sweeps()
	var u := _broom.stroke()
	if _broom.sets_out(delta) and _in_the_pile():
		# (he waits with his next push till you're off it)
		walk.asks.held_up(m, delta)
		return
	var over := _broom.tick(delta)
	m.rig.position = _broom.root()
	# A push of the broom, and the sound of it.
	if _broom.stroke() >= 0.04 and (u < 0.04 or u > _broom.stroke()):
		_play_sound("broom_sweep", 0.0, 2.0)
	if over:
		_no_broom()
		if _back:
			beats[i].secs = t
		_back = true


## Do you stand where the broom goes next?
func _in_the_pile() -> bool:
	if leaving or not walk.room.walking or walk.room._deck != m.deck:
		return false
	var you := _broom.frame().affine_inverse() * (walk.room._walk.pos as Vector3)
	var on := CrewBroom.ON * _broom.done()
	return absf(you.x) < 0.5 and you.z > on - 0.2 and you.z < on + 1.35 + HubWalk.BODY


## Which way he's going (radians).
func _way_on() -> float:
	return CrewWalk._yaw_to(m.place.at, m.place.work) + (PI if _back else 0.0)


## He sets to with it. midway: he's been at it a while.
func _sweeps(midway := false) -> void:
	if midway:
		_back = randf() < 0.4
	var ahead := (m.place.work - m.place.at) * Vector3(1, 0, 1) as Vector3
	var at: Vector3 = m.place.at + (ahead.normalized() * CrewBroom.ON * PUSHES[0] if _back else Vector3.ZERO)
	_broom = CrewBroom.new(at, _way_on(), PUSHES[1 if _back else 0])
	if midway:
		_broom.midway()
		m.yaw = wrapf(_way_on() + CrewBroom.AWAY, -PI, PI)
		m.rig.rotation = Vector3(0, m.yaw, 0)
		m.rig.position = _broom.root()
	if m.body != null:
		m.body.legs = _broom


func _no_broom() -> void:
	if m.body != null and is_instance_valid(m.body) and m.body.legs == _broom:
		m.body.legs = null
	_broom = null


## What he looks at while he does it (world), or Vector3.INF.
func gaze() -> Vector3:
	if m.look != Vector3.INF and kind in ["guitar", "sweep", "hammer", "wipe"] and doing() in ["work", "look"]:
		return m.look + Vector3(0, 1.62, 0)
	var me := m.rig.global_transform
	if _shoot != null:
		return _shoot.gaze(doing())
	match doing():
		"take", "put":
			return (_things.node as Node3D).global_transform * Vector3(0, 0.6 if kind == "sweep" else 0.0, 0) if not _things.is_empty() else Vector3.INF
		"lift", "set":
			return _crate.global_position if _crate != null else Vector3.INF
		"work":
			match kind:
				"fix": return _tool.global_position if _tool != null else Vector3.INF
				"sweep":
					if walk.asks.waits_for_you(m):
						return walk.room._walk.pos + Vector3(0, 1.62, 0)
					# (what he's after, and now and then where he's going)
					if _broom == null:
						return m.rig.position + Vector3(sin(_way_on()), 0, cos(_way_on())) * 1.6 + Vector3(0, 0.6, 0)
					return _broom.frame() * Vector3(0, 1.3, 4.0) if _broom.done() % 3 == 2 and _broom.stroke() > 0.5 else _broom.eyes()
				"guitar":
					# (his fingers, then nothing in particular)
					return me * Vector3(0.5, 0.95, 0.7) if fmod(t, 9.0) < 3.5 else me * Vector3(0.4 * sin(t * 0.4), 1.25, 3.0)
				"hammer": return me * Vector3(-0.1, 1.1, 0.9)
				"wipe": return me * Vector3(0.35, 1.35, 0.9)
	return Vector3.INF


# ---------------------------------------------------------------- his hands

## Called by his body when everything else about him is posed.
func pose(delta: float) -> void:
	if m.rig == null:
		return
	var me := m.rig.global_transform
	var inv := me.affine_inverse()
	match kind:
		"shoot":
			_shoot.pose(doing(), t, _hands)
			_hands.apply(m.rig, delta, CrewShoot.ELBOWS)
			_shoot.sleeve()
			return
		"fix":
			_with_torch(me, inv, delta)
			return
		"hammer":
			if _tool != null and _tool.visible:
				m.rig.close_hand("r", 0.92)
			var rest: Vector3 = m.place.get("rest", Vector3.INF)
			if rest != Vector3.INF and doing() in ["work", "look"]:
				# (over the edge of what he leans on, not through it)
				_rested = minf(_rested + delta, 0.6)
				_hands.on("l", "lid", [rest + Vector3(0, 0.14 * sin(PI * _rested / 0.6), 0), Vector3(-0.4, 0, 1), Vector3.DOWN, 0.08], 0.6)
			elif _rested > 0.0 and doing() == "stow" and t < 0.35:
				_hands.on("l", "clear", [rest + Vector3(0, 0.10, -0.30), Vector3(-0.4, 0, 1), Vector3.DOWN, 0.08], 0.35)
			else:
				_lets_go("l")
		"wipe":
			_with_rag(inv, delta)
			_hands.apply(m.rig, delta, {"rag": Vector3(0.35, -1.0, 0.15), "clear": Vector3(0.35, -1.0, 0.15), "belt": Vector3(0.9, -0.6, -0.3)})
			if _tool != null and _tool.visible:
				# (his thumb flat beside the rest of them, not into what he wipes)
				m.rig.curl_finger("l", 0, lerpf(-0.4, 0.7, _hung))
				var sk := m.rig.skeleton()
				_lies = CrewTools.hang(_tool, TrooperRig.ease(_hung), (sk.global_transform * sk.get_bone_global_pose((_tool.get_parent() as BoneAttachment3D).bone_idx) * _tool.transform).basis, _lies)
			return
		"sweep":
			_with_broom(me, inv, delta)
		"guitar":
			_with_guitar(inv)
		"haul":
			_with_crate(me, inv)
		"jacks", "push_ups", "stretch":
			if kind == "jacks" or beat().get("clip", "") == "life/stretch":
				_arms_up(kind == "jacks")
	_hands.apply(m.rig, delta, {"broom": Vector3(0.75, -0.8, -0.25), "neck": Vector3(0.5, -1.0, 0.1), "strings": Vector3(0.9, -0.3, -0.35), "crate": Vector3(0.8, -0.6, -0.35), "lid": Vector3(0.9, -0.3, -0.35)})


## His clip works away at nothing in particular: the hand with the torch goes along
## with it a third of the way, and for the rest it's where the flame meets the seam.
func _with_torch(me: Transform3D, inv: Transform3D, delta: float) -> void:
	if _tool == null:
		return
	var seam: Vector3 = m.place.get("seam", SEAM)
	seam.x += float(m.place.get("run", RUN)) * sin(t * 0.5)
	if doing() == "work":
		var way := ((inv * m.rig.palm_point("r")).lerp(seam + Vector3(-0.03, -0.05, -0.2), 0.65)).direction_to(seam)
		_hands.on("r", "torch", [seam - way * TIP - Vector3(0, 0.02, 0), Vector3(0.3, -0.85, 0.42), Vector3(0.9, 0.2, -0.4), 0.92], 0.6)
	else:
		_lets_go("r")
	if _tool.visible:
		m.rig.close_hand("r", 0.92)
	_hands.apply(m.rig, delta, {"torch": Vector3(0.7, 0.15, -0.3)})
	if _tool.visible:
		var from := m.rig.palm_point("r") + Vector3(0, 0.02, 0)
		var d := from.direction_to(me * seam)
		var side := (me.basis.x - d * d.dot(me.basis.x)).normalized()
		_tool.global_transform = Transform3D(Basis(d, d.cross(side), -side), from).orthonormalized()


## His palm and the cloth on the skin of the thing, wherever his clip has them; and
## when he stops to look, the cloth hangs from his fist. He comes to it and leaves
## it with his hand flat, and turns that over only when it's CLEAR of the skin.
func _with_rag(inv: Transform3D, delta: float) -> void:
	if _tool == null or not _tool.visible:
		_lets_go("l")
		return
	var on := doing() == "work" and m.place.has("skin")
	if on or t > 0.1:
		_hung = move_toward(_hung, 0.0 if on else 1.0, delta / (0.5 if on else 0.3))
	m.rig.close_hand("l", lerpf(0.12, 0.7, _hung))
	if not on:
		if t < CLEARS and _hands.holds("l") != "":
			_hands.on("l", "clear", _wiped, CLEARS)
		elif t < CLEARS + 0.35 and _hands.holds("l") != "":
			_hands.on("l", "belt", BELT, 0.35)
		else:
			_lets_go("l")
		return
	var at := inv * m.rig.palm_point("l")
	var x := 0.18 + 0.17 * tanh((at.x - 0.35) / 0.3)
	var u := 0.105 + 0.135 * tanh((at.y - 1.47) / 0.28)
	var skin: Array = m.place.skin
	var off: float = skin[0] + skin[1] * x + skin[2] * u + skin[3] * x * x + skin[4] * x * u + skin[5] * u * u
	var over_x: float = skin[1] + 2.0 * skin[3] * x + skin[4] * u      # (how much further off it is a metre to his left, and a metre up)
	var over_y: float = skin[2] + skin[4] * x + 2.0 * skin[5] * u
	var to := [Vector3(x, u + 1.25, off - 0.018), Vector3(-0.3, 0.9, over_y * 0.9 - over_x * 0.3), Vector3(-over_x, -over_y, 1.0), -0.3]
	_wiped = [(to[0] as Vector3) - (to[2] as Vector3).normalized() * CLEAR, to[1], to[2], to[3]]
	if t > CLEARS or _hands.holds("l") == "rag":
		_hands.on("l", "rag", to, CLEARS)
	else:
		_hands.on("l", "clear", _wiped, CLEARS)


## His arm sinks back into his clip, no faster than an arm does.
func _lets_go(s: String) -> void:
	if _hands.holds(s) != "":
		_hands.free_up([s])
		_hands.takes_longer(s, 0.9)


## From where it stands to where he has it, and back.
func _between(home: Transform3D, held: Transform3D, from: float, to: float) -> Transform3D:
	var k := TrooperRig.ease(t, from, to)
	if doing() == "put":
		k = 1.0 - k
	var x := home.interpolate_with(held, k)
	# (the guitar hangs nearly half a turn from how he holds it: the way round he
	# began with stays the way round, however he moves meanwhile)
	var stands := home.basis.get_rotation_quaternion()
	var turn := (stands.inverse() * held.basis.get_rotation_quaternion()).normalized()
	var by := turn.get_axis() * turn.get_angle() if absf(turn.w) < 0.99999 else Vector3.ZERO
	var other := by - by.normalized() * TAU
	if by.length() > PI:
		by = other
		other = by - by.normalized() * TAU
	if _way_of == doing() and _way.distance_to(other) < _way.distance_to(by):
		by = other
	_way = by
	_way_of = doing()
	if by != Vector3.ZERO:
		x.basis = Basis(stands * Quaternion(by.normalized(), by.length() * k)).scaled_local(x.basis.get_scale())
	x.origin.y += 0.05 * sin(PI * k)
	return x


func _hands_full(key: String, takes := 0.45) -> void:
	for s in ["l", "r"]:
		_hands.on(s, key, [Vector3(0.2 if s == "l" else -0.2, 1.0, 0.35), Vector3(0, 0, 1), Vector3(-1 if s == "l" else 1, 0, 0), 0.6], takes)


func _with_broom(me: Transform3D, inv: Transform3D, delta: float) -> void:
	if _things.is_empty():
		return
	var n: Node3D = _things.node
	# As he sweeps with it, or upright at his side.
	_at_it = _broom.at_it() if _broom != null else move_toward(_at_it, 0.0, delta / 0.9)
	if _broom != null:
		_swept = _broom.stick().map(func(p): return inv * (p as Vector3))
	var foot := (UPRIGHT[0] as Vector3).lerp(_swept[0], _at_it)
	var top := (UPRIGHT[1] as Vector3).lerp(_swept[1], _at_it)
	var up := foot.direction_to(top)
	var high := foot.distance_to(top) + CrewTools.NECK
	var held := me * CrewTools.along(foot - up * CrewTools.NECK, top, Vector3(0.35, 0, 1.0).slerp(Vector3(1, 0, 0).rotated(Vector3.UP, -CrewBroom.AWAY), _at_it))
	n.global_transform = _between(_things.home, held, 0.45, 1.25) if doing() in ["take", "put"] else held
	CrewTools.flat(n)
	var x := inv * n.global_transform
	var d := x.basis.y.normalized()
	var ahead := Vector3(0.25, 0, 1.0)
	for side in ["r", "l"]:
		var away := -1.0 if side == "r" else 1.0
		if (side == "l" and _at_it < (0.3 if _broom != null and _broom.done() == 0 else 0.7)) or (doing() == "put" and t > 1.35):
			_hands.free_up([side])
			continue
		var fingers := (ahead * Vector3(-away, 1, 1) - d * d.dot(ahead * Vector3(-away, 1, 1))).normalized()
		var palm := (Vector3(-away, 0, 0) - d * d.dot(Vector3(-away, 0, 0))).normalized()
		_hands.on(side, "broom", [x * Vector3(0, high if side == "r" else high - CrewBroom.GRIP, 0) - palm * 0.013, fingers, palm, 0.9], 0.45 if side == "r" else 0.65, Vector3.ZERO if side == "r" else ROUND)


func _with_guitar(inv: Transform3D) -> void:
	if _things.is_empty():
		return
	var n: Node3D = _things.node
	var chest: Transform3D = m.body.back if m.body != null else m.rig.global_transform
	var neck := NECK.normalized()
	var front := (Vector3(-0.1, 0.12, 1.0) - neck * neck.dot(Vector3(-0.1, 0.12, 1.0))).normalized()
	var held := (chest * Transform3D(Basis(neck, front.cross(neck), front), STRINGS)).orthonormalized()
	n.global_transform = _between(_things.home, held, 0.45, 1.4) if doing() in ["take", "put"] else held
	var x := inv * n.global_transform
	var nx := x.basis.x.normalized()
	var nz := x.basis.z.normalized()
	var ny := x.basis.y.normalized()
	# His left round the neck: a new chord every bar.
	var bar := int(t / 2.88) if doing() == "work" else 0
	var fret: float = [0.44, 0.36, 0.5, 0.41, 0.44, 0.36, 0.41, 0.47][bar % 8]
	if doing() == "put" and t > 1.45:
		_hands.free_up()
		return
	if doing() != "take" or t > 0.05:
		var slip := smoothstep(0.0, 0.12, fmod(t, 2.88) / 2.88)
		var was: float = [0.44, 0.36, 0.5, 0.41, 0.44, 0.36, 0.41, 0.47][(bar + 7) % 8]
		_hands.on("l", "neck", [x * Vector3(lerpf(was, fret, slip), -0.012, 0.018), (ny + nz * 0.25).normalized(), nz, 0.62], 0.42)
	if doing() == "take" and t < 0.75:
		_hands.on("r", "body", [x * Vector3(-0.1, -0.1, 0.05), nx, -nz, 0.2], 0.45)
	elif doing() == "work" and t > 0.5:
		# And his right over the strings: down with his thumb, up with a finger.
		var beat_at := fmod(t, 0.72) / 0.72
		var y := 0.03 * cos(TAU * beat_at)
		_hands.on("r", "strings", [x * Vector3(0.02, y + 0.012, 0.085), (nx * 0.75 - ny * 0.62).normalized(), (-nz - nx * 0.15).normalized(), 0.38 + 0.12 * sin(TAU * beat_at)], 0.5)
	else:
		_hands.on("r", "body", [x * Vector3(-0.12, 0.02, 0.05), (nx * 0.8 - ny * 0.6).normalized(), -nz, 0.15], 0.5)


## His hands over his head. The plate on his shoulder is fast to his arm and goes
## over with it: past a wide V it stood on its head under his armpit, and you
## looked into it from below. So it stays on top of his shoulder, and as he
## jumps (`wide`) his arms go no further up than that V.
func _arms_up(wide: bool) -> void:
	var sk := m.rig.skeleton()
	var w := sk.global_transform
	var ahead := m.rig.global_basis.z.normalized()
	var across := m.rig.global_basis.x.normalized()
	for s in ["L", "R"]:
		var arm := sk.find_bone("ValveBiped.Bip01_%s_UpperArm" % s)
		var fore := sk.find_bone("ValveBiped.Bip01_%s_Forearm" % s)
		if arm < 0 or fore < 0:
			continue
		var side := 1.0 if s == "L" else -1.0
		var d := w.basis * (sk.get_bone_global_pose(fore).origin - sk.get_bone_global_pose(arm).origin)
		# (over the top and on towards his other side counts on from straight up)
		var up := rad_to_deg(atan2(d.y, d.dot(across) * side))
		if up < -90.0:
			up += 360.0
		var past := up - float(ARMS_UP[0])
		if past > 0.0 and wide:
			past -= float(ARMS_UP[1]) * (1.0 - exp(-past / float(ARMS_UP[1])))
			CrewBody._twist(sk, w.basis.get_rotation_quaternion(), arm, Quaternion(ahead, -side * deg_to_rad(past)))
		_pad_on(sk, s, arm, fore, smoothstep(-35.0, 15.0, up))


func _pad_on(sk: Skeleton3D, s: String, arm: int, fore: int, k: float) -> void:
	var pad := sk.find_bone("ValveBiped.Bip01_%s_Shoulder" % s)
	if pad < 0 or k <= 0.0:
		return
	var collar := sk.get_bone_global_pose(sk.get_bone_parent(arm)).basis.get_rotation_quaternion()
	var joint := sk.get_bone_global_pose(arm)
	var rest := sk.get_bone_rest(arm).basis.get_rotation_quaternion()
	var hung := (rest * sk.get_bone_rest(fore).origin).normalized()
	var now := (collar.inverse() * (sk.get_bone_global_pose(fore).origin - joint.origin)).normalized()
	var on := collar * Quaternion.IDENTITY.slerp(Quaternion(hung, now), PAD_UP) * rest
	var arms := joint.basis.get_rotation_quaternion()
	sk.set_bone_pose_rotation(pad, (arms.inverse() * arms.slerp(on, k) * sk.get_bone_rest(pad).basis.get_rotation_quaternion()).normalized())


func _with_crate(me: Transform3D, inv: Transform3D) -> void:
	if _crate == null:
		if not _hands.holds("l") == "":
			_hands.free_up()
		return
	var held := me * Transform3D(Basis.IDENTITY, HELD)
	held.basis = held.basis.orthonormalized()
	match doing():
		"lift":
			# (it comes up with his palms, wherever his clip has them, and not on
			# a clock of its own: he stood up without it)
			_up = maxf(_up, maxf(_with_him(inv, _from.origin.y - me.origin.y) if t > 0.5 else 0.0, TrooperRig.ease(t, 1.1, 1.6)))
			_crate.global_transform = _swung(_from, held, _up)
		"set":
			var home: Transform3D = walk.tools.piles[_to.pile][mini(int(_to.slot), 2)]
			_up = minf(_up, minf(_with_him(inv, home.origin.y - me.origin.y) if t > 0.45 else 1.0, 1.0 - TrooperRig.ease(t, 0.95, 1.35)))
			_crate.global_transform = _swung(home, held, _up)
		_:
			_crate.global_transform = held
	CrewTools.shade(_crate)
	var x := inv * _crate.global_transform
	# (whichever way round it is, a hand on each end of it)
	var long := x.basis.x.normalized() * signf(x.basis.x.x if absf(x.basis.x.x) > 0.01 else 1.0)
	# (standing on the deck there's no way in under it: he has it by the bottom
	# of its ends, and as it comes off his fingers go in under them)
	var lies := Transform3D(Basis(long, x.basis.y.normalized(), long.cross(x.basis.y.normalized())), x.origin)
	var under := smoothstep(0.03, 0.3, _up) if doing() in ["lift", "set"] else 1.0
	for s in ["l", "r"]:
		var side := 1.0 if s == "l" else -1.0
		if doing() == "lift" and t < 0.05:
			continue
		var at := CrewHands.on_tray(lies.translated_local(Vector3(0, 0.014, 0)), side)      # (its bottom is rounded off)
		var end: Vector3 = lies * Vector3(side * (CrewTools.CRATE.x * 0.5 + 0.006), 0.1, -0.03)
		at[0] = end.lerp(at[0], under) + long * side * 0.03 * sin(PI * under)
		at[1] = Vector3(-0.12 * side, -0.62, 0.78).normalized().slerp((at[1] as Vector3).normalized(), under)
		at[2] = (-long * side + Vector3(0, 0.25, 0)).normalized().slerp((at[2] as Vector3).normalized(), under)
		at[3] = lerpf(0.2, at[3], under)
		_hands.on(s, "crate", at, 0.5)


## How far up his clip has a crate that stands `off` metres off the deck, 0 to
## 1. (It neither starts nor stops with a jerk.)
func _with_him(inv: Transform3D, off: float) -> float:
	var y := ((inv * m.rig.palm_point("l")).y + (inv * m.rig.palm_point("r")).y) * 0.5
	var k := inverse_lerp(maxf(LIFTS[0], off + 0.09), LIFTS[1], y)
	k = (k + sqrt(k * k + 0.008)) * 0.5
	k = 1.0 - (1.0 - k + sqrt((1.0 - k) * (1.0 - k) + 0.02)) * 0.5
	return clampf(k, 0.0, 1.0)


## A crate `k` of the way up from where it stands (a) into his arms (b): it goes
## up with his hands, and only comes round once it's clear of the ones beside it.
static func _swung(a: Transform3D, b: Transform3D, k: float) -> Transform3D:
	var clear := smoothstep(CrewTools.CRATE.y, CrewTools.CRATE.y * 2.4, (b.origin.y - a.origin.y) * k)
	return Transform3D(Basis(a.basis.get_rotation_quaternion().slerp(_near(a.basis, b.basis), clear)), a.origin.lerp(b.origin, k))


## Which way round a crate is doesn't matter: the shorter way to it.
static func _near(a: Basis, b: Basis) -> Quaternion:
	var q := b.get_rotation_quaternion()
	var other := (b * Basis(Vector3.UP, PI)).get_rotation_quaternion()
	var from := a.get_rotation_quaternion()
	return q if absf(from.dot(q)) >= absf(from.dot(other)) else other
