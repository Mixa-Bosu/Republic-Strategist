class_name Voice
extends RefCounted
## The clones' voices (v0.56; Casper, Dec 22: "lets go all with hummings and
## grunting for now"): they hum their lines, Undertale style, and grunt in a
## fight. They are clones, so it is one voice with small changes per man.
##
##   Voice.grunt(who, "hurt", {"at": node3d})   a grunt, laugh or sigh
##   Speech.new(who, line, {...})               a whole line (scripts/talk/speech.gd)
##
## who: a story clone's id ("rook"), a name from a story script ("soi"), or
## anything else ("CT-7719"), which gets one of the plain clones' voices and
## always the same one. of(trooper) gives the right one for a trooper.
##
## The sounds are in assets/audio/voice/: hum_<who>.wav holds one man's
## syllables and grunt_<set>.wav one set of grunts, one after the other, and
## cuts.json says where each one starts. tools/voices.py makes them all from
## data/voices.json. The .wav files are imported uncompressed (compress/mode=0
## in their .import files), because they are cut up here.

const DIR := "res://assets/audio/voice/"
const TABLE := "res://data/voices.json"
const PREFS := "user://ui.cfg"
const HUM_DB := -7.0
const GRUNT_DB := -1.0          # (v0.56.1: -5 was lost under the battle music)
const PLAIN := ["clone1", "clone2", "clone3", "clone4", "clone5"]
## Names the story scripts use for the same people.
const ALIAS := {"stew": "b1", "soi": "tessek", "cider": "pike", "marker": "sully", "bell": "torque", "vulpes": "halves",
	"husk": "dumpling", "cross": "hc_army", "tallis": "hc_navy", "piton": "clone4",
	"control": "oom", "droid1": "b1", "droid2": "b1", "loudhailer": "oom", "friend": "woman", "neighbour": "woman", "step_man": "odom", "hawker": "odom",
	"young_hunker": "hunker", "starch": "clone3", "young_wick": "clone4", "toll": "odom", "announcer": "clone2"}
## The Voices button in the game menu.
const LEVELS := ["Off", "Quiet", "On"]
const LEVEL_DB := [-80.0, -9.0, 0.0]
## At most this many men grunting at once, and nobody twice within GAP seconds.
const MOUTHS := 6
const GAP := 0.3

static var _table := {}
static var _cuts := {}
static var _sounds := {}      # "hum_rook/mm" -> AudioStreamWAV
static var _last := {}        # family -> the grunt played last, so none repeats straight away
static var _spoke := {}       # who/where -> when he last grunted (ms)
static var _busy := 0
static var _level := -1


# ------------------------------------------------------------------ whose voice

static func table() -> Dictionary:
	if _table.is_empty():
		var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(TABLE))
		var c: Variant = JSON.parse_string(FileAccess.get_file_as_string(DIR + "cuts.json"))
		_table = d if d is Dictionary else {"who": {}, "grunts": {}}
		_cuts = c if c is Dictionary else {}
		if _cuts.is_empty():
			push_warning("The voices' cuts.json or data/voices.json doesn't read: the clones stay silent.")
	return _table


## The voice a name speaks with.
static func id_of(who: String) -> String:
	if Aboard.is_man(who):
		var t := Aboard.trooper(who)
		return of(t) if not t.is_empty() else PLAIN[0]      # (the voice he has in a fight)
	var id := who.to_lower()
	id = String(ALIAS.get(id, id))
	if id == "" or (table().who as Dictionary).has(id):
		return id
	return PLAIN[absi(hash(id)) % PLAIN.size()]


## How far off his kind's pitch this one is (semitones), so that a squad of
## B1s isn't one B1 five times. The Hutts' and pirates' men are lower than your clones.
static func offset(t: Dictionary) -> float:
	if not t.get("droid", false):
		return 0.0
	var own := float(absi(hash(String(t.get("name", "")) + str(t.get("uid", 0)))) % 100) / 100.0
	if info(of(t)).has("robot"):
		return lerpf(-1.6, 1.6, own)
	return -1.0 if t.get("boss", false) else lerpf(-5.0, -1.5, own)


## A trooper's voice: the story clone he is, or a plain clone's by his number.
## Droids (v0.58) speak by their kind: b1, oom (the yellow officer), b2, droid
## (tactical and commando droids) and turret (droidekas too). The Hutts' and the pirates' men only stand in
## for droids on the field: they are living, and grunt like it.
static func of(t: Dictionary) -> String:
	if t.get("droid", false):
		var called := String(t.get("name", "")).to_lower()
		if t.get("turret", false):
			return "turret"
		if (t.get("hutt", false) or t.get("pirate", false)) and not called.contains("droid"):
			return "clone3"
		match DroidRig.kind_for(t):
			"b2", "rocket":
				return "b2"
			"tactical", "commando", "blade":
				return "droid"
			"droideka":
				return "turret"
			"sharp":
				return "b1"
		return "oom" if String(t.get("rank", "private")) != "private" else "b1"
	var c := Cast.id_in(t)
	if c != "":
		return id_of(c)
	# (A man from Kamino keeps the voice he had as a number: CloneNames.give.)
	return id_of(String(t.get("num", "")) + String(t.get("hums_as", t.get("name", ""))) + "#")


## His numbers from data/voices.json (pace, swing, open, db...).
static func info(who: String) -> Dictionary:
	return (table().who as Dictionary).get(id_of(who), {})


# ----------------------------------------------------------------- the sounds

## One sound cut out of its file, or null.
static func sound(file: String, name: String) -> AudioStreamWAV:
	var key := file + "/" + name
	if _sounds.has(key):
		return _sounds[key]
	table()
	var out: AudioStreamWAV = null
	var cut: Array = (_cuts.get(file, {}) as Dictionary).get(name, [])
	var all := (load(DIR + file + ".wav") as AudioStreamWAV) if not cut.is_empty() and ResourceLoader.exists(DIR + file + ".wav") else null
	if all != null:
		if all.format == AudioStreamWAV.FORMAT_16_BITS:
			out = AudioStreamWAV.new()
			out.format = AudioStreamWAV.FORMAT_16_BITS
			out.mix_rate = all.mix_rate
			out.data = all.data.slice(int(cut[0]) * 2, (int(cut[0]) + int(cut[1])) * 2)
		else:
			push_warning("%s.wav is imported compressed: set Compress > Mode to PCM and reimport it." % file)
	_sounds[key] = out
	return out


## A syllable of his ("mm", "muh", "low"...; the list is in tools/voices.py).
static func hum(who: String, name: String) -> AudioStreamWAV:
	return sound("hum_" + id_of(who), name)


## One of a family of grunts ("hurt" is hurt1 to hurt4), and how far to shift
## it so it is at his own pitch: [stream, semitones]. Empty if there is none.
static func pick(who: String, family: String) -> Array:
	var me := info(who)
	var kind := String(me.get("grunts", "warm"))
	var singer: Dictionary = (table().grunts as Dictionary).get(kind, {})
	var names := []
	for n in (_cuts.get("grunt_" + kind, {}) as Dictionary):
		if String(n).rstrip("0123456789") == family and n != _last.get(family, ""):
			names.append(n)
	if names.is_empty():
		names = [_last.get(family, family)]
	var name: String = names.pick_random()
	if not (_cuts.get("grunt_" + kind, {}) as Dictionary).has(name):
		return []            # not a noise his kind makes
	var s := sound("grunt_" + kind, name)
	if s == null:
		return []
	_last[family] = name
	return [s, 12.0 * log(float(me.get("hz", 110)) / float(singer.get("hz", 110))) / log(2.0)]


## A grunt, once. opts: at (a Node3D: it comes from there), db, radio (through
## a comlink), unit (how far it carries, 18 = a battlefield), shift
## (semitones). True if he made it.
static func grunt(who: String, family: String, opts := {}) -> bool:
	var at: Node3D = opts.get("at")
	if Sfx.muted or level() == 0 or _busy >= MOUTHS or (at != null and not at.is_inside_tree()):
		return false
	var key := "%s/%d" % [who, at.get_instance_id() if at != null else 0]
	var now := Time.get_ticks_msec()
	if now - int(_spoke.get(key, -9999)) < GAP * 1000.0:
		return false
	var got := pick(who, family)
	if got.is_empty():
		return false
	_spoke[key] = now
	var p := mouth(at, opts.get("radio", false), float(opts.get("unit", 18.0)), who)
	if p == null:
		return false
	p.set("stream", got[0])
	p.set("volume_db", GRUNT_DB + float(info(who).get("db", 0.0)) + float(opts.get("db", 0.0)))
	p.set("pitch_scale", ratio(float(got[1]) + float(opts.get("shift", 0.0)) + randf_range(-0.5, 0.5)))
	_busy += 1
	p.tree_exiting.connect(func(): _busy -= 1, CONNECT_ONE_SHOT)
	p.connect("finished", p.queue_free)
	p.call("play")
	return true


static func ratio(semitones: float) -> float:
	return pow(2.0, semitones / 12.0)


## Something to speak from: a player on the voices' own bus, in the air or
## (at) on a node in the 3D world, where it moves along with him.
static func mouth(at: Node3D = null, radio := false, unit := 4.0, who := "") -> Node:
	var bus := _bus(radio)
	if not radio and float(info(who).get("mask", 0.0)) > 0.0:
		bus = _mask_bus()
	if at != null:
		var p3 := AudioStreamPlayer3D.new()
		p3.bus = bus
		p3.unit_size = unit
		p3.max_db = 0.0
		p3.attenuation_filter_cutoff_hz = 7000.0
		p3.position = Vector3(0, 1.7, 0) if unit < 10.0 else Vector3.ZERO     # (up at his helmet, indoors)
		at.add_child(p3)
		return p3
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null or tree.root == null:
		return null
	var p := AudioStreamPlayer.new()
	p.bus = bus
	tree.root.add_child(p)
	return p


## Cut someone short without a click: down in a twentieth of a second.
static func hush(p: Node) -> void:
	if p == null or p.is_queued_for_deletion():
		return
	if not p.is_inside_tree() or not p.get("playing"):
		p.queue_free()
		return
	var tw := p.create_tween()
	tw.tween_property(p, "volume_db", -60.0, 0.06)
	tw.tween_callback(p.queue_free)


# ------------------------------------------------------------- how loud, where

## The voices have a bus of their own, and a second one that sounds like a
## comlink (thin and a little crushed) and runs into the first.
static func _bus(radio: bool) -> StringName:
	if AudioServer.get_bus_index("Voice") < 0:
		AudioServer.add_bus()
		var v := AudioServer.bus_count - 1
		AudioServer.set_bus_name(v, "Voice")
		AudioServer.set_bus_send(v, "Master")
		AudioServer.add_bus()
		var r := AudioServer.bus_count - 1
		AudioServer.set_bus_name(r, "VoiceRadio")
		AudioServer.set_bus_send(r, "Voice")
		var hi := AudioEffectHighPassFilter.new()
		hi.cutoff_hz = 420.0
		hi.db = AudioEffectFilter.FILTER_12DB
		var crush := AudioEffectDistortion.new()
		crush.mode = AudioEffectDistortion.MODE_OVERDRIVE
		crush.drive = 0.25
		crush.post_gain = 3.0
		var lo := AudioEffectLowPassFilter.new()
		lo.cutoff_hz = 3100.0
		lo.db = AudioEffectFilter.FILTER_12DB
		for e in [hi, crush, lo]:
			AudioServer.add_bus_effect(r, e)
		AudioServer.set_bus_volume_db(v, LEVEL_DB[level()])
	return &"VoiceRadio" if radio else &"Voice"


## Is somebody speaking just now? (What drones on beside him steps back then.)
static func talking() -> bool:
	var v := AudioServer.get_bus_index("Voice")
	return v >= 0 and AudioServer.get_bus_peak_volume_left_db(v, 0) > -42.0


## Your own voice (Casper, Dec 27: "I want the generals mumbles (ourselves) to
## be more muffled and mysterious"; of three he picked C, "Whisper through
## cloth, less muffled"): it comes through the half mask and out of the hood.
## The mask takes the bottom and the top off, the hollow behind it hums along
## (eq: dB at 31, 62, 125, 250, 500 Hz, 1, 2, 4, 8, 16 kHz), and a little of it
## stays under the hood.
const MASK := {"eq": [-24, -20, -12, -1, 2, 2, -3, -14, -24, -24], "cloth": 2600.0, "hood": 0.24, "gain": -1.5}

static func _mask_bus() -> StringName:
	if AudioServer.get_bus_index("VoiceMask") < 0:
		var into := _bus(false)
		AudioServer.add_bus()
		var m := AudioServer.bus_count - 1
		AudioServer.set_bus_name(m, "VoiceMask")
		AudioServer.set_bus_send(m, into)
		AudioServer.set_bus_volume_db(m, MASK.gain)
		var hollow := AudioEffectEQ10.new()
		for i in 10:
			hollow.set_band_gain_db(i, MASK.eq[i])
		var cloth := AudioEffectLowPassFilter.new()
		cloth.cutoff_hz = MASK.cloth
		cloth.db = AudioEffectFilter.FILTER_12DB
		var hood := AudioEffectReverb.new()
		hood.room_size = 0.3
		hood.damping = 0.8
		hood.spread = 0.5
		hood.hipass = 0.15
		hood.predelay_msec = 18.0
		hood.predelay_feedback = 0.25
		hood.wet = MASK.hood
		for e in [hollow, cloth, hood]:
			AudioServer.add_bus_effect(m, e)
	return &"VoiceMask"


## 0 off, 1 quiet, 2 on (kept in user://ui.cfg).
static func level() -> int:
	if _level < 0:
		var cfg := ConfigFile.new()
		_level = clampi(int(cfg.get_value("voice", "level", 2)), 0, 2) if cfg.load(PREFS) == OK else 2
	return _level


static func set_level(n: int) -> void:
	_level = clampi(n, 0, 2)
	var cfg := ConfigFile.new()
	cfg.load(PREFS)
	cfg.set_value("voice", "level", _level)
	cfg.save(PREFS)
	_bus(false)
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Voice"), LEVEL_DB[_level])
