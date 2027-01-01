class_name Story
extends RefCounted
## Reads a story script (story/*.txt) into a list of steps.
##
## Script format, one thing per line:
##   # comment
##   [bg command_deck]                 background (assets/vn/backgrounds/command_deck.png), cross-fading in;
##                                     [bg name cut] cuts, [bg name 1.5] takes 1.5 s. A new background is a
##                                     new scene: zoom, tint, alarm and particles all reset.
##   [cine arrival ships=venator]      a 3D shot as the background instead: the shots and their options are
##                                     listed in scripts/cine/cine_shots.gd. Add the word `wait` to hold
##                                     the story until the shot has made its move. ships=fleet uses the
##                                     ships you really have. [cine off] ends it.
##   [film brief kind=convoy]          a cutscene of its own over the whole screen, with black bars; the story
##                                     goes on when it is over, or a click skips it. title=The_Bastion sub=...
##                                     are the words in its corner. Put a [fade out] before it and a [cine]
##                                     or [place] with a [fade in] after it.
##   [show captain neutral left]       a character at left/center/right, from the waist up: his 3D model
##                                     if the game has one (VnBust), or assets/vn/characters/captain_neutral.png.
##                                     It slides in from the nearest side; a fourth word forces how:
##                                     left, right, up, fade or now.
##   [hide captain]                    the sprite slides off ([hide captain fade], [hide captain now])
##   [move captain right]              the sprite walks to another mark
##   [bump captain]                    a short hop, for a shout or a jolt
##   [music high_command]              the song comes up (a cue of data/music.json's "story" list, or a file in
##                                     assets/audio) and goes round; [music high_command 6] takes 6 seconds to
##                                     come up, 0 none. [music stop] lets it die away. See vn/story_music.gd.
##   [label name]                      a place to jump to
##   [jump name]                       go to a label
##   [jump_if flag value name]         go to a label only if Game.flags[flag] == value
##   [set flag value]                  store a flag the game can read (Game.flags)
##   [meet id ...]                     you now know their names (till then they are "Trooper")
##   [credits 100]                     give the player credits
##   [holocall hc_army hc_navy]        a call on the command room's holotable: the story goes see-through
##                                     to the room, and these people stand on the table as holograms
##                                     (cast ids). [holocall off] ends the call.
##   [skip name]                       from here on Skip goes to that label instead of ending the story: to a
##                                     choice that has to be made. What comes after the label builds its place
##                                     again. [skip no] takes the button away, [skip on] gives the usual one back.
##   [end]                             leave the story
##
## Motion and sound. The pictures stay still; these move the scene:
##   [shake 14 0.5]                    screen shake: strength in pixels (up to 40), seconds
##   [flash white 0.5]                 one flash that fades: white, red, blue, orange, gold, green or #hex
##   [fade out 0.8]                    to black, and the story waits for it; then change the [bg] and
##   [fade in 1.2]                     come back up. Lines spoken in between show over black.
##   [wait 0.8]                        hold the picture with no words (a click moves on)
##   [zoom 1.12 8 left]                slow push of the camera to 1.12x over 8 s, towards left, right,
##                                     center, top or bottom. [zoom 1 0.5] pulls back.
##   [tint blue 0.14]                  wash the scene in a colour ([tint off])
##   [alarm on]                        a slow red pulse over the scene and an alarm far off in the ship ([alarm off])
##   [fx stars]                        drifting particles: stars, debris, dust (behind the sprites),
##                                     embers, sparks (in front), bolts (blaster fire: [fx bolts blue],
##                                     [fx bolts red left] to fly right to left). [fx off] clears them.
##   [sfx boom_big -4]                 play the sound of that name (assets/audio/sfx), 4 dB quieter
## The MOTION button in a story turns shake, zoom, slides and particles off.
##   Captain: Hello there.             a line spoken by a character (id from data/characters.json or any name);
##                                     {flag} in a line shows that story flag's value (Game.flags)
##   Captain (radio): Hello there.     he isn't here: the line comes in over the comm
##   The hangar hums with engines.     narration (no speaker)
##   ? Where do we strike first?       start a choice
##   - Christophsis -> strike_christ   an option and the label it jumps to
##   - Hold position -> hold


const RADIO := "(radio)"


static func load_story(path: String) -> Dictionary:
	var text := FileAccess.get_file_as_string(path)
	if text == "":
		push_warning("Story not found: " + path)
		return {"steps": [{"type": "say", "who": "", "text": "(Missing story file %s)" % path}], "labels": {}}
	return parse(text)


static func parse(text: String) -> Dictionary:
	var steps: Array = []
	var labels := {}
	var choice: Dictionary = {}
	for raw in text.split("\n"):
		var line := raw.strip_edges()
		if line == "" or line.begins_with("#"):
			continue
		# Options belong to the choice right above them.
		if line.begins_with("- ") and not choice.is_empty():
			var parts := line.substr(2).split("->")
			choice.options.append({
				"text": parts[0].strip_edges(),
				"goto": parts[1].strip_edges() if parts.size() > 1 else "",
			})
			continue
		choice = {}
		if line.begins_with("?"):
			choice = {"type": "choice", "text": line.substr(1).strip_edges(), "options": []}
			steps.append(choice)
		elif line.begins_with("[") and line.ends_with("]"):
			var words := line.substr(1, line.length() - 2).strip_edges().split(" ", false)
			if words.is_empty():
				continue
			var cmd := words[0].to_lower()
			var args := words.slice(1)
			if cmd == "label" and args.size() > 0:
				labels[args[0]] = steps.size()
			else:
				steps.append({"type": cmd, "args": args})
		else:
			var colon := line.find(":")
			# "Name: text" if the bit before the colon looks like a name.
			if colon > 0 and colon < 32 and not line.substr(0, colon).contains(" ."):
				var who := line.substr(0, colon).strip_edges()
				steps.append({"type": "say", "who": who.trim_suffix(RADIO).strip_edges(), "text": line.substr(colon + 1).strip_edges(), "radio": who.ends_with(RADIO)})
			else:
				steps.append({"type": "say", "who": "", "text": line})
	return {"steps": steps, "labels": labels}
