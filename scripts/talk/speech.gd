class_name Speech
extends RefCounted
## Someone says a line: the letters come one by one, stop for breath where
## you would (v0.56; Casper, Dec 22: "pauses as they would read, like pauses
## with commas, fullstops, etc"), and the speaker hums along (voice.gd).
##
## In a panel, on a label:
##     _line = Speech.type_out(_text, "rook", text)     # starts the line
##     _line.tick(delta)                                # every frame
##     if _line.typing(): _line.finish()                # a click: show it all
##
## Anywhere else, on a clock of your own:
##     var line := Speech.new("chime", text, {"cps": 30.0, "at": node3d})
##     line.total           the seconds it all takes, pauses and all
##     line.at(t)           letters showing t seconds in; hums as it goes
##     line.stop()          cut him short
##
## who: see voice.gd; "" says nothing aloud, for narration. Words in [i] or
## [color] tags are narration too: they are typed, not hummed.
## opts: cps letters a second (else his own in data/voices.json, or CPS) · at a Node3D he speaks from · unit how far that
## carries (metres at full voice, 4) · db · radio through a comlink · max the
## most seconds it may take (a long line is then said faster).

const CPS := 42.0
## Seconds of quiet after a mark, at CPS letters a second (a slower typist
## waits longer). The last mark of a line needs none.
const PAUSE := {",": 0.18, ";": 0.26, ":": 0.26, "-": 0.2, "–": 0.24, "—": 0.24, ".": 0.42, "!": 0.38, "?": 0.44, "…": 0.55}
const DOT := 0.12          # each dot of "..."
const DOTS := 0.4          # and after the last one
const LINE := 0.45         # a new line
const STALE := 500         # ms: a line nobody has moved on for this long isn't being said
## A full stop after these is part of the word.
const SHORT := ["lt", "sgt", "cpl", "pte", "capt", "cmdr", "cmdre", "maj", "wo", "cdt", "gen", "adm", "dr", "mr", "vs"]
const CLOSERS := "\"')”’"

## What he hums for a word, by its first letter: [mouth shut, mouth open].
const SHAPES := {"m": ["mm", "muh"], "n": ["nn", "nuh"], "t": ["nn", "nuh"], "d": ["nn", "nuh"], "s": ["nn", "nuh"], "l": ["nn", "nuh"], "z": ["nn", "nuh"],
	"b": ["mm", "buh"], "p": ["mm", "buh"], "f": ["mm", "buh"], "v": ["mm", "buh"], "w": ["mo", "wuh"], "r": ["mo", "wuh"], "y": ["nn", "wuh"], "u": ["mo", "wuh"],
	"o": ["mo", "mo"], "h": ["hm", "muh"], "k": ["hm", "nuh"], "c": ["hm", "nuh"], "g": ["hm", "nuh"], "q": ["hm", "wuh"], "j": ["nn", "nuh"], "x": ["hm", "nuh"],
	"a": ["hm", "muh"], "e": ["nn", "muh"], "i": ["mm", "nuh"]}
const SOUNDS := ["mm", "nn", "hm", "muh", "nuh", "mo", "buh", "wuh"]
## Words that are a noise already: a real laugh or grunt instead of a hum.
const NOISES := {"ha": "laugh", "haha": "laugh", "heh": "laugh", "hah": "laugh", "hm": "think", "hmm": "think", "mm": "think", "mmm": "think", "um": "think", "er": "think",
	"ugh": "hmph", "hmph": "hmph", "tch": "hmph", "pff": "hmph", "agh": "hurt", "argh": "hurt", "aargh": "hurt", "phew": "relief"}
## What a narrated action sounds like: "*He breathes out, slow."
const ACTIONS := [[["breathes out", "sigh", "breath"], "sigh"], [["laugh", "chuckle", "grin", "snigger"], "laugh"],
	[["snort", "scoff", "grunt", "huff"], "hmph"], [["winces", "groan"], "go"]]

static var _tag := RegEx.create_from_string("\\[(/?)([a-z_]+)[^\\]]*\\]")
static var _word := RegEx.create_from_string("[\\p{L}\\p{N}]+(?:['’][\\p{L}]+)*")
static var _vowels := RegEx.create_from_string("(?i)[aeiouyàâäéèêëîïôöùûü]+")

static var _typed: Array = []  # weakrefs to the lines on labels (see others)

var who := ""
var plain := ""                # the words with their tags off
var total := 0.0               # seconds until he is done
var _opts := {}
var _aloud := PackedByteArray()     # per letter: 1 if it is said aloud
var _times := PackedFloat32Array()  # when each letter shows
var _beats: Array = []         # his syllables: {t, sound, semis, db, noise}
var _next := 0
var _mouth: Node = null
var _label: Control = null
var _clock := 0.0
var _went := 0                 # when it last typed a letter (ms)
var _info := {}


func _init(who_: String, text: String, opts := {}) -> void:
	who = Voice.id_of(who_)
	_opts = opts
	_info = Voice.info(who) if who != "" else {}
	_read(text)
	_time()
	if who != "":
		if _info.has("logic"):
			_reckon()
		else:
			_compose()
		_act(text)


## Start a line on a Label or RichTextLabel. Its text is set here.
static func type_out(label: Control, who_: String, text: String, opts := {}) -> Speech:
	# (Words are laid out whole, so none jumps to the next line half typed.)
	label.set("visible_characters_behavior", TextServer.VC_CHARS_AFTER_SHAPING)
	label.set("text", text)
	label.set("visible_characters", 0)
	var s := Speech.new(who_, text, opts)
	s._label = label
	s._went = Time.get_ticks_msec()
	_typed = _typed.filter(func(w): return w.get_ref() != null)
	_typed.append(weakref(s))
	return s


## A line of the game's own, nobody's voice: "War clock: paused" (Casper, Dec
## 23: "the text at the bottom ... i want to have a typewriting effect too").
## It types itself on the label, nothing to tick. What it shares with the line
## that stands there stays, so of "War clock: paused" only the last word is
## typed when the clock runs again. Returns the seconds it takes.
static func caption(label: Control, text: String) -> float:
	var was := String(label.get("text"))
	var old: Variant = label.get_meta("typing") if label.has_meta("typing") else null
	if was == text and not text.is_empty():
		return 0.0
	if old is Tween:
		(old as Tween).kill()
	var same := 0
	if label.is_visible_in_tree() and label.modulate.a > 0.05:
		while same < mini(was.length(), text.length()) and was[same] == text[same]:
			same += 1
		var seen := int(label.get("visible_characters"))
		if seen >= 0:
			same = mini(same, seen)     # (he hadn't got further than that)
	if not label.is_inside_tree() or same >= text.length():
		label.set("text", text)
		label.set("visible_characters", -1)
		return 0.0
	var s := type_out(label, "", text, {"cps": 52.0, "max": 1.4})
	var from := s._times[same - 1] if same > 0 else 0.0
	label.set("visible_characters", same)
	var tw := label.create_tween()
	label.set_meta("typing", tw)
	tw.tween_method(func(t: float): label.set("visible_characters", s.shown(t)), from, s.total, maxf(0.01, s.total - from))
	tw.tween_callback(func(): label.set("visible_characters", -1))
	return s.total - from


## Is somebody else in the middle of a line on screen? Whoever has to wait
## his turn asks this first (Casper, Dec 22: "let's make Minks wait until
## hunker is done"). A line on a hidden or stopped panel doesn't count.
static func others(me: Speech) -> bool:
	for w in _typed:
		var s: Speech = w.get_ref()
		if s != null and s != me and s.who != "" and s.typing() and Time.get_ticks_msec() - s._went < STALE \
				and s._label.is_visible_in_tree():
			return true
	return false


# --------------------------------------------------------------- while it runs

## Letters showing t seconds after he started.
func shown(t: float) -> int:
	return _times.bsearch(t, false)


## The same, and he hums whatever he got to since you last asked.
func at(t: float) -> int:
	var b := {}
	while _next < _beats.size() and float(_beats[_next].t) <= t:
		b = _beats[_next]
		_next += 1
	if not b.is_empty() and t - float(b.t) < 0.25:      # (after a hitch he picks up where the words are)
		_sing(b)
	return shown(t)


## One frame of a type_out line. True while there are letters to come.
func tick(delta: float) -> bool:
	if _label == null or not is_instance_valid(_label) or not typing():
		return false
	_clock += delta
	_went = Time.get_ticks_msec()
	if who != "":
		Sfx.talk_over()         # (the ship's music makes room for him)
	var n := at(_clock)
	_label.set("visible_characters", n if n < plain.length() else -1)
	return typing()


func typing() -> bool:
	return _label != null and is_instance_valid(_label) and float(_label.get("visible_ratio")) < 1.0


## All of it on screen at once, and he stops humming.
func finish() -> void:
	if _label != null and is_instance_valid(_label):
		_label.set("visible_characters", -1)
	stop()


func stop() -> void:
	_next = _beats.size()
	if _mouth != null and is_instance_valid(_mouth):
		Voice.hush(_mouth)
	_mouth = null


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and _mouth != null and is_instance_valid(_mouth):
		Voice.hush(_mouth)


# ------------------------------------------------------------------- the words

## Takes the tags off, and notes which letters are narration.
func _read(text: String) -> void:
	var quiet := 0
	var from := 0
	for m in _tag.search_all(text):
		_add(text.substr(from, m.get_start() - from), quiet == 0)
		from = m.get_end()
		if m.get_string(2) in ["i", "color"]:
			quiet = maxi(0, quiet + (-1 if m.get_string(1) == "/" else 1))
	_add(text.substr(from), quiet == 0)


func _add(s: String, aloud: bool) -> void:
	plain += s
	for i in s.length():
		_aloud.append(1 if aloud else 0)


## When each letter shows.
func _time() -> void:
	var cps := maxf(1.0, float(_opts.get("cps", _info.get("cps", CPS))))
	var k := clampf(CPS / cps, 0.6, 1.5)
	var t := 0.0
	for i in plain.length():
		t += 1.0 / cps
		_times.append(t)
		t += _pause(i) * k
	total = t
	var most := float(_opts.get("max", 0.0))
	if most > 0.0 and total > most:
		for i in _times.size():
			_times[i] *= most / total
		total = most


## The breath after letter i.
func _pause(i: int) -> float:
	if i >= plain.length() - 1:
		return 0.0
	var c := plain[i]
	var after := plain[i + 1]
	if c == "\n":
		return LINE if i > 0 and plain[i - 1] != "\n" else 0.1
	if c == "." and (after == "." or (i > 0 and plain[i - 1] == ".")):
		return DOT if after == "." else DOTS
	if c in CLOSERS and i > 0 and PAUSE.has(plain[i - 1]) and after == " ":
		return _mark(i - 1)       # He said "no." and left: the breath comes after the quote
	if not PAUSE.has(c):
		return 0.0
	if c == "—" or c == "–" or c == "…":
		return PAUSE[c]
	return _mark(i) if after == " " or after == "\n" else 0.0


func _mark(i: int) -> float:
	var c := plain[i]
	if c == "-" and (i == 0 or plain[i - 1] != " "):
		return 0.0
	if c == "." and _short(i):
		return 0.0
	return PAUSE[c]


## Is the full stop at i the end of "Lt." or the like?
func _short(i: int) -> bool:
	var a := i
	while a > 0 and plain[a - 1].to_lower() != plain[a - 1].to_upper():
		a -= 1
	return plain.substr(a, i - a).to_lower() in SHORT


# -------------------------------------------------------------------- the tune

## His syllables: which hum, when, how high, how loud.
func _compose() -> void:
	var said := []             # every syllable of the line, before thinning
	var words := _word.search_all(plain)
	var sentence := 0
	for w in words.size():
		var m: RegExMatch = words[w]
		if _aloud[m.get_start()] == 0:
			continue
		var word := m.get_string()
		var next: int = words[w + 1].get_start() if w + 1 < words.size() else plain.length()
		var gap := plain.substr(m.get_end(), next - m.get_end())
		var end := _ending(gap, m.get_end(), next == plain.length())
		var at_ := _syllables(word)
		for j in at_.size():
			var last: bool = j == at_.size() - 1
			said.append({"i": m.get_start() + int(at_[j]), "word": word, "first": j == 0, "sentence": sentence, "end": end if last else ""})
		if end in [".", "!", "?", "~"]:
			sentence += 1
	# Nobody hums faster than his pace: drop what comes too soon, but never
	# the last syllable of a sentence.
	var gap_t := 1.0 / clampf(float(_info.get("pace", 7.0)), 2.0, 14.0)
	var kept := []
	for s in said:
		s.t = _times[s.i]
		var ends: bool = String(s.end) in [".", "!", "?", "~"]
		if not kept.is_empty() and float(s.t) - float(kept[-1].t) < gap_t:
			if not ends or String(kept[-1].end) in [".", "!", "?", "~"]:
				continue
			kept.pop_back()
		kept.append(s)
	var size := {}
	var mark := {}
	for s in kept:
		size[s.sentence] = int(size.get(s.sentence, 0)) + 1
		if String(s.end) != "" and s.end != ",":
			mark[s.sentence] = s.end
	var swing := float(_info.get("swing", 1.0))
	var open := lerpf(0.15, 0.9, float(_info.get("open", 0.5)))
	var notes: Array = _info.get("notes", [])
	var last_sound := ""
	var n := 0
	var cur := -1
	for s in kept:
		if s.sentence != cur:
			cur = s.sentence
			n = 0
		var count: int = size[cur]
		var tone := String(mark.get(cur, "."))
		var word: String = s.word
		# The tune: starts high, falls to the end, and wanders on the way.
		var semis := swing * (0.9 - 1.8 * (float(n) / maxf(1.0, count - 1.0))) + randf_range(-0.3, 0.3) + swing * randf_range(-0.35, 0.35)
		var db := 0.0 if s.first else -2.0
		if s.first and word.length() >= 5:
			semis += swing * randf_range(0.2, 0.9)      # a big word gets a lift
		if s.end == ",":
			semis += 0.6 + swing * 0.7                  # more to come
		match tone:
			"!":
				semis += 1.3
				db += 2.0
			"?":
				semis += 0.4 + (1.0 if n >= count - 2 else 0.0)
			"~":
				semis -= 0.7
				db -= 3.0
		if notes.size() > 0:
			# A droid doesn't slide about: each syllable is one of a few notes.
			semis = float(notes.pick_random()) + (2.0 if tone == "!" else 0.0)
		var name := ""
		var shout: bool = word.length() > 1 and word == word.to_upper() and word != word.to_lower() and not (word.length() < 5 and tone != "!" and tone != "?")
		if s.end == ".":
			name = "low" if count > 1 else ["low", "hm", "mm"].pick_random()
		elif s.end == "~":
			name = "low"
		elif s.end == "?":
			name = "ask"
		elif s.end == "!" or shout:
			name = "huh" if word[0].to_lower() in "hk" else "hey"
			db += 1.5 if shout else 0.0
		else:
			var shapes: Array = SHAPES.get(plain[s.i].to_lower(), ["mm", "nuh"])
			name = shapes[1 if randf() < open else 0]
			if name == last_sound:
				name = SOUNDS[(SOUNDS.find(name) + 1 + randi() % 6) % SOUNDS.size()]
		last_sound = name
		var beat := {"t": float(s.t), "sound": name, "semis": semis, "db": db, "noise": ""}
		if s.first and NOISES.has(word.to_lower()) and (s.end != "" or n == 0):
			beat.noise = NOISES[word.to_lower()]
		_beats.append(beat)
		n += 1


## A tactical droid's tune (v0.135; Casper, Dec 23: "Let's make the tactical
## droids mumble sound a lot more logical and deeper"). He used to jump
## between a few notes at random. Now nothing is left to chance: he says the
## syllables that are written there, evenly, like a clock; he opens each part
## of a sentence a step up, holds one note, stays up at a comma (this...) and
## drops a fourth at the full stop (...therefore that).
func _reckon() -> void:
	var words := _word.search_all(plain)
	var part: Array = []          # [time, sound, does a word start here] of every syllable up to the next comma
	var parts: Array = []         # ...of the sentence so far
	for w in words.size():
		var m: RegExMatch = words[w]
		if _aloud[m.get_start()] == 0:
			continue
		var word := m.get_string().to_lower()
		for a in _syllables(word):
			part.append([_times[m.get_start() + int(a)], _spell(word, a), int(a) == 0])
		var next: int = words[w + 1].get_start() if w + 1 < words.size() else plain.length()
		var end := _ending(plain.substr(m.get_end(), next - m.get_end()), m.get_end(), next == plain.length())
		if end == "":
			continue
		parts.append(part)
		part = []
		if end != ",":
			for p in parts.size():
				_state(parts[p], end if p == parts.size() - 1 else ",")
			parts = []


## One part of a droid's sentence, on the beat.
func _state(syllables: Array, end: String) -> void:
	var from := float(syllables[0][0])
	var took := float(syllables[-1][0]) - from
	var pace := clampf(float(_info.get("pace", 5.0)), 2.0, 14.0)
	var n := clampi(roundi(took * pace) + 1, 1, syllables.size())
	for k in n:
		var last := k == n - 1
		var said: Array = syllables[roundi(float(k) * (syllables.size() - 1) / maxf(1.0, n - 1.0))]
		var note := OPENS if k == 0 and n > 2 else 0.0
		var sound := String(said[1])
		if last and end != ",":
			note = {"?": ASKS, "!": 0.0, "~": 0.0}.get(end, ENDS)
			sound = sound.right(1) + "_"
		elif last and n > 1:
			note = OPENS
		_beats.append({"t": from + took * k / maxf(1.0, n - 1.0), "sound": sound, "semis": note,
				"db": (1.5 if end == "!" else 0.0) - (0.0 if said[2] or last else 2.5), "noise": ""})


const OPENS := 2.0
const ENDS := -5.0
const ASKS := 3.0


## The sound a tactical droid makes for the syllable of a word that starts at
## letter i: how it starts and its vowel (tools/voices.py, reckoner).
static func _spell(word: String, i: int) -> String:
	var on := "g"
	for k in ["bpmfv", "dtnslzxj", "rw"]:
		if word[i] in k:
			on = k[0]
	for j in range(i, word.length()):
		if word[j] in "aeiouy":
			return on + {"i": "e", "y": "e"}.get(word[j], word[j])
	return on + "u"


## How the words before this gap end: "." "!" "?" "~" (trails off) "," or "".
func _ending(gap: String, at_: int, last: bool) -> String:
	if gap.contains("...") or gap.contains("…"):
		return "~"
	if gap.contains("?"):
		return "?"
	if gap.contains("!"):
		return "!"
	if gap.begins_with(".") and not (_short(at_) and not last):
		return "."
	if last or gap.contains("\n"):
		return "."
	for c in [",", ";", ":", "—", "–", " - "]:
		if gap.contains(c):
			return ","
	return ""


## Where a word's syllables start (its groups of vowels, near enough).
static func _syllables(word: String) -> Array:
	var out := [0]
	var groups := _vowels.search_all(word)
	for j in range(1, groups.size()):
		var g: RegExMatch = groups[j]
		if j == groups.size() - 1 and g.get_end() == word.length() and g.get_string().to_lower() == "e":
			continue            # the e of "blaster line" and "game"
		out.append(maxi(0, g.get_start() - 1))
	return out


## Narration that is a noise: he sighs as you read that he does.
func _act(text: String) -> void:
	if not _aloud.has(0):
		return
	var t := ""
	for i in plain.length():
		t += plain[i].to_lower() if _aloud[i] == 0 else " "
	for a in ACTIONS:
		for w in a[0]:
			var i := t.find(w)
			if i >= 0:
				_beats.append({"t": _times[i], "sound": "", "semis": 0.0, "db": -3.0, "noise": a[1]})
				_beats.sort_custom(func(x, y): return x.t < y.t)
				return


# ------------------------------------------------------------------- out loud

func _sing(b: Dictionary) -> void:
	if Sfx.muted or Voice.level() == 0:
		return
	var s: AudioStream = null
	var semis := float(b.semis)
	if b.noise != "":
		var got := Voice.pick(who, String(b.noise))
		if not got.is_empty():
			s = got[0]
			semis = semis * 0.4 + float(got[1])
	if s == null:
		s = Voice.hum(who, String(b.sound))
	if s == null:
		return
	if _mouth == null or not is_instance_valid(_mouth):
		var from: Node3D = _opts.get("at")
		if from != null and not (is_instance_valid(from) and from.is_inside_tree()):
			return
		_mouth = Voice.mouth(from, _opts.get("radio", false), float(_opts.get("unit", 4.0)), who)
		if _mouth == null:
			return
		var poly := AudioStreamPolyphonic.new()
		poly.polyphony = 4
		_mouth.set("stream", poly)
		_mouth.set("volume_db", Voice.HUM_DB + float(_info.get("db", 0.0)) + float(_opts.get("db", 0.0)))
		_mouth.call("play")
	var play := _mouth.call("get_stream_playback") as AudioStreamPlaybackPolyphonic
	if play != null:
		play.play_stream(s, 0.0, float(b.db), Voice.ratio(semis))
