class_name LiveLooks
extends RefCounted
## What people wear in the story's live scenes who the rest of the game never
## shows: you.

## You, seen from outside. What the Separatists did to you in that lab keeps
## you out of armour (Casper: "what you wouldve looked liked when you were able
## to wear armour" is the black and gold set, from before).
static func you() -> String:
	return VnBust.look_of("hc_you")
