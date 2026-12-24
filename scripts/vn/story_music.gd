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
const TALK := -11.0        # under somebody talking
const CALL := -13.0        # under a call on the holotable, where voices are thinner
const REST := 5.0          # ...and this much up again once nobody has said a word for
const REST_AFTER := 3.0    # so many seconds: a screen you stay on (a choice, a long read)
const IN := 2.5            # seconds for a song to come up
const OUT := 1.6           # ...and to die away
const SINK := 9.0          # dB a second, when somebody starts to talk
const RISE := 2.5          # ...and when they are done

var cue := ""                       # what is playing ("" = nothing)
var _track := ""                    # ...and its song in the table ("" = a file of the cue's own)
var _song: AudioStreamPlayer
var _up := 0.0                      # how far the song has come up, 0 to 1
var _in := IN
var _bed := PICTURE                 # the level it is at
var _want := PICTURE                # the level it is heading for
var _still := 0.0                   # seconds since anybody spoke
var _leaving: Array = []            # songs on their way out: [player, level now 0 to 1, seconds]


## Start a song. The same one again just goes on.
func play(name: String, seconds := IN) -> bool:
	if _song != null and name == cue:
		return true
	var track := Sfx.story_song_for(name)
	if _song != null and track != "" and Sfx.song_name(track) == Sfx.song_name(_track):
		cue = name                  # (two names for one song)
		return true
	var s := _find(name, track)
	if s == null:
		return false                # (no such file yet: what is playing plays on)
	_let_go(maxf(seconds, 0.3) if seconds < OUT else OUT)
	cue = name
	_track = track
	_up = 0.0
	_in = seconds
	_bed = _want                    # (a song that starts doesn't slide as well)
	_song = AudioStreamPlayer.new()
	_song.stream = s
	add_child(_song)
	_song.finished.connect(_over.bind(_song))
	_level()
	_song.play(Sfx.song_from(track))
	Sfx.story_song = _song
	return true


## The song has played out and the scene goes on: it comes in again, or the
## next one does if its cue has several.
func _over(song: AudioStreamPlayer) -> void:
	if song != _song:
		return
	if Sfx.story_mixed(cue):
		_track = Sfx.story_song_for(cue)
		_song.stream = _find(cue, _track)
	_up = 0.0
	_in = IN
	_level()
	_song.play(Sfx.song_from(_track))


func stop(seconds := OUT) -> void:
	_let_go(seconds)


## What the picture needs: "picture", "talk" or "call".
func mood(what: String) -> void:
	_want = {"talk": TALK, "call": CALL}.get(what, PICTURE)


## Somebody is talking (a line is still being typed), or the scene waits.
func talking(on: bool, delta: float) -> void:
	_still = 0.0 if on else _still + delta


## How loud it is right now, in dB (for the tests).
func level() -> float:
	return _song.volume_db if _song != null else -80.0


func _find(name: String, track: String) -> AudioStream:
	var s := Sfx.track_stream(track)
	if s == null and name.begins_with("music/"):
		s = Sfx.track_stream(name.get_file())       # (Casper's own file for it, or ours)
	for ext in [".ogg", ".mp3", ".wav"]:
		if s == null and ResourceLoader.exists(DIR + name + ext):
			s = load(DIR + name + ext)
	return Sfx.goes_round(s, 0.0, false)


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
	# (Under a call the song sat as low as the room's own hum, and on a screen
	# with a choice, where nobody talks, it was as good as gone.)
	var to := minf(_want + (REST if _still > REST_AFTER else 0.0), maxf(_want, PICTURE))
	_bed = move_toward(_bed, to, (SINK if to < _bed else RISE) * delta)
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
