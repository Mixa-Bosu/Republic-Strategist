class_name StoryMusic
extends Node
## The music of a story scene: one song at a time, and it goes round until the
## scene is over. Songs come up and die away, and sit lower while somebody is
## talking. Casper, Dec 23: "The music doesn't really fade in when the Mixoo-1
## comes into the cutscene during the opening", "When the generals are talking,
## the music is a bit loud", "the music cuts out after staying on the screen
## where the republic high command are talking to you". (A cue used to start its
## file at full level, about 9 dB over the voices, and play it once: the war
## room's song is 64 seconds long.)
##
##   [music name]        the song comes up over IN seconds
##   [music name 6]      ...over 6 seconds ([music name 0] = at once)
##   [music stop]        it dies away; [music stop 0.2] nearly at once
##
## name: one of data/music.json's "story" list (mixoo, high_command, crew...),
## or a file in assets/audio.

const DIR := "res://assets/audio/"
## How loud, in dB. Every track in assets/audio/music is made about -15.5 LUFS,
## and a voice hums its line at about -24.
const PICTURE := -4.0      # a shot, or words that nobody says aloud
const TALK := -14.0        # under somebody talking: 5 dB below his voice
const CALL := -17.0        # under a call on the holotable, where voices are thinner
const IN := 2.5            # seconds for a song to come up
const OUT := 1.6           # ...and to die away
const SINK := 9.0          # dB a second, when somebody starts to talk
const RISE := 2.5          # ...and when they are done

var cue := ""                       # what is playing ("" = nothing)
var _song: AudioStreamPlayer
var _up := 0.0                      # how far the song has come up, 0 to 1
var _in := IN
var _bed := PICTURE                 # the level it is at
var _want := PICTURE                # the level it is heading for
var _leaving: Array = []            # songs on their way out: [player, level now 0 to 1, seconds]


## Start a song. The same one again just goes on.
func play(name: String, seconds := IN) -> bool:
	if _song != null and (name == cue or (Sfx.story_track(name) != "" and Sfx.story_track(name) == Sfx.story_track(cue))):
		cue = name                  # (two names for one track)
		return true
	var s := _find(name)
	if s == null:
		return false                # (no such file yet: what is playing plays on)
	_let_go(maxf(seconds, 0.3) if seconds < OUT else OUT)
	cue = name
	_up = 0.0
	_in = seconds
	_bed = _want                    # (a song that starts doesn't slide as well)
	_song = AudioStreamPlayer.new()
	_song.stream = s
	add_child(_song)
	_song.finished.connect(_song.play)      # (a file without a loop starts again)
	_level()
	_song.play()
	Sfx.story_song = _song
	return true


func stop(seconds := OUT) -> void:
	_let_go(seconds)


## What the picture needs: "picture", "talk" or "call".
func mood(what: String) -> void:
	_want = {"talk": TALK, "call": CALL}.get(what, PICTURE)


## How loud it is right now, in dB (for the tests).
func level() -> float:
	return _song.volume_db if _song != null else -80.0


func _find(name: String) -> AudioStream:
	var s := Sfx.story_stream(name)
	if s != null:
		return s
	if name.begins_with("music/"):
		s = Sfx.track_stream(name.get_file())       # (Casper's own file for it, or ours)
	for ext in [".ogg", ".mp3", ".wav"]:
		if s == null and ResourceLoader.exists(DIR + name + ext):
			s = load(DIR + name + ext)
	return Sfx.goes_round(s)


func _let_go(seconds: float) -> void:
	if _song != null:
		_leaving.append([_song, _up, maxf(seconds, 0.05), _bed])
	if Sfx.story_song == _song:
		Sfx.story_song = null
	_song = null
	cue = ""


func _process(delta: float) -> void:
	# (A scene that loads its ships stops for a moment: a fade doesn't jump on
	# because of it, or there would be nothing left of it to hear.)
	delta = minf(delta, 0.05)
	_bed = move_toward(_bed, _want, (SINK if _want < _bed else RISE) * delta)
	for l in _leaving.duplicate():
		l[1] = float(l[1]) - delta / float(l[2])
		if float(l[1]) <= 0.0:
			(l[0] as Node).queue_free()
			_leaving.erase(l)
		else:
			(l[0] as AudioStreamPlayer).volume_db = _db(l[1]) + float(l[3])
	if _song != null and _up < 1.0:
		_up = 1.0 if _in <= 0.0 else minf(1.0, _up + delta / _in)
	_level()


func _level() -> void:
	if _song != null:
		_song.volume_db = _db(1.0 if _in <= 0.0 else _up) + _bed


## By loudness, not by decibels, so a fade is heard for its whole length.
static func _db(up: float) -> float:
	return linear_to_db(maxf(sin(clampf(up, 0.0, 1.0) * PI * 0.5) ** 1.5, 0.0005))
