class_name HunkerTips
extends HoloSpeaker
## Sgt Hunker talks you through your first space battle (Casper, Dec 18:
## "a tutorial space battle with drop-in tips from SGT Hunker that introduces
## boarding a disabled ship"). His opening line is Casper's too (v0.40.1):
## "but for the sake of this explanation, ive got time manipulation powers, so
## lets move it to 300x normal speed". He says the speed the battle really
## runs at (Prologue.SPACE_SPEED): at 300x the fight would be over in ten
## seconds, and Casper wants about five minutes. Only in the space tutorial over Anaxes
## (Prologue). space_view.gd calls step() every frame with what it sees; the
## first tip that isn't done and whose moment has come is shown. A tip is
## done when you do what it says, or when you press "Got it".

## id, text, when (the moment it shows), auto (what finishes it on its own).
## when: "" = straight away, "crippled", "over". auto: "", "sel", "deck", "prize".
const TIPS := [
	["hello", "Sgt Hunker on the comm, sir! Up here a fight runs on the war's clock, turn after turn, and a real one like this lasts hours. But for the sake of this explanation, I've got time manipulation powers, so let's move it to {speed}x normal speed. Five minutes and we're done.", "", ""],
	["view", "Hold the right mouse button to look all the way round, wheel to zoom, WASD to slide along. Have a look about, sir.", "", ""],
	["select", "Click one of our ships, or her picture on the left, to pick her. Her orders sit under the list, and her special abilities along the bottom, on the number keys.", "", "sel"],
	["orders", "With a ship selected, right-click an enemy to put her guns on it. On a big ship, right-click one of the glowing hardpoints to aim at that part: shields, guns, engines or the bridge.", "", ""],
	["routes", "Hold Shift and keep right-clicking, and they'll fly a route, stop by stop. Good for going round those rocks. Shift and 1 picks our big ships, Shift and 2 the escorts.", "", ""],
	["deck", "The Steadfast's a carrier. Select her and the flight deck opens on the right. Ready a squadron for those vulture wings: it costs supplies, and fighters are what kill fighters.", "", "deck"],
	["prize", "See the Munificent? Don't blow her apart. Flip the Prizes switch, top right, and our gunners disable her instead of killing her. Then we can board her.", "", "prize"],
	["auto", "Auto, next to it, lets your captains fight on their own. Out in the real war that's how a long fight carries on while you run the rest of the map. Pause any time with Space and step in when it matters.", "", ""],
	["crippled", "She's dead in space! Shields down, engines out, droids still aboard. Finish off the rest and she's ours to board.", "crippled", ""],
	["over", "Sky's ours, sir! Close this and the frigate goes up on the Prizes board. Send a detachment across and catch her captain before he gets to an escape pod.", "over", ""],
]

## The defence lesson (v0.50; Casper: "the separatist take notice, and
## immediately send forces from their closest planet to retaliate, you are
## then introduced to the defensive mechanics when it comes to space
## battles"). Same rules as TIPS.
const DEFENCE_TIPS := [
	["hello", "They're here, sir! Same time manipulation powers as last time: {speed}x normal speed. This time we're the ones holding the line.", "", ""],
	["orbitals", "See what's in orbit with us? Whatever you built in Anaxes' orbit slots fights for her: satellites shred fighters, mines chew up anything that closes. They fight even when we've got no ships here.", "", ""],
	["plan", "Our ships started where Anaxes' defence plan put them. You can change it any time from Anaxes' panel: the formation, where each ship waits, and what the batteries shoot first.", "", ""],
	["hold", "Watch the goals, up top. An attacker wins by holding orbit. Keep ships close to the planet and they can't take it, however long they stay.", "", ""],
	["flag", "The Recusant's their flagship. Knock her out and the rest lose their nerve. Select a ship and right-click the flagship to put her guns on it.", "", "sel"],
	["over", "They're running, sir! Anaxes is ours, and now every droid in the sector knows it.", "over", ""],
]

var lesson := "space"   ## "space" (the first battle) or "defence"
var done := {}
var current := ""
var _line: Speech   # he hums it as it types (v0.56)
var _seen := {}     # moments that have come: "crippled", "over"


func _init() -> void:
	super(430.0)


func _ready() -> void:
	show_face("hunker")
	who.text = "Sgt Hunker"
	var ok := UITheme.call_to(UITheme.button("Got it", func():
		if current != "":
			done[current] = true
			current = ""))
	ok.focus_mode = Control.FOCUS_NONE
	extra.add_child(ok)
	visible = false


func reset() -> void:
	done.clear()
	_seen.clear()
	current = ""
	if _line != null:
		_line.stop()
	visible = false


func _process(delta: float) -> void:
	if _line != null and is_visible_in_tree():
		_line.tick(delta)


## His last word in a lesson, for the battle report: it's over.
func last_word() -> String:
	for t in (DEFENCE_TIPS if lesson == "defence" else TIPS):
		if String(t[0]) == "over":
			return String(t[1])
	return ""


## seen: {"sel": bool, "deck": bool, "prize": bool, "crippled": bool, "over": bool}
func step(seen: Dictionary) -> void:
	for k in ["crippled", "over"]:
		if seen.get(k, false):
			_seen[k] = true
	var tips: Array = DEFENCE_TIPS if lesson == "defence" else TIPS
	var pick := ""
	for t in tips:
		var id: String = t[0]
		if done.has(id):
			continue
		if String(t[3]) != "" and seen.get(t[3], false):
			done[id] = true   # you did it already
			continue
		var when := String(t[2])
		if when != "" and not _seen.has(when):
			continue
		pick = id
		# The moment tips jump the queue: they're about what just happened.
		break
	for t in tips:
		var when := String(t[2])
		if when != "" and _seen.has(when) and not done.has(t[0]):
			pick = t[0]
	if pick != current:
		current = pick
		for t in tips:
			if t[0] == pick:
				_line = Speech.type_out(text, "hunker", String(t[1]).replace("{speed}", str(int(Prologue.SPACE_SPEED))), {"radio": true})
		if pick == "" and _line != null:
			_line.stop()
		if pick != "":
			Sfx.play("ui_confirm")
	visible = current != ""
