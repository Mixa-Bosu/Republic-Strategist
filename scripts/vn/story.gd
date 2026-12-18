class_name Story
extends RefCounted
## Reads a story script (story/*.txt) into a list of steps.
##
## Script format, one thing per line:
##   # comment
##   [bg command_deck]                 background (assets/vn/backgrounds/command_deck.png)
##   [show captain neutral left]       sprite (assets/vn/characters/captain_neutral.png) at left/center/right
##   [hide captain]                    remove a sprite
##   [music briefing]                  play assets/audio/briefing.ogg  ([music stop] stops it)
##   [label name]                      a place to jump to
##   [jump name]                       go to a label
##   [jump_if flag value name]         go to a label only if Game.flags[flag] == value
##   [set flag value]                  store a flag the game can read (Game.flags)
##   [credits 100]                     give the player credits
##   [end]                             leave the story
##   Captain: Hello there.             a line spoken by a character (id from data/characters.json or any name)
##   The hangar hums with engines.     narration (no speaker)
##   ? Where do we strike first?       start a choice
##   - Christophsis -> strike_christ   an option and the label it jumps to
##   - Hold position -> hold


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
				steps.append({"type": "say", "who": line.substr(0, colon).strip_edges(), "text": line.substr(colon + 1).strip_edges()})
			else:
				steps.append({"type": "say", "who": "", "text": line})
	return {"steps": steps, "labels": labels}
