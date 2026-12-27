class_name VetFlatLines
extends RefCounted
## What each of the two says in Odom's flat when you go up to him before you
## sit down, by who he is (VetLines.kind). The place puts it on:
##
##   [do chat on|off]      (vet_flat.gd, through LiveTalk.chat)

const LINES := {
	"bell": ["Runs sweet, that door. He greases it himself. Look, there's a thumb.", "There's a tap dripping back there. I'm not going to say anything. ...It's driving me mad."],
	"halves": ["Are we allowed to touch things? I've not touched anything.", "There's a picture of a lady that turns round. She keeps nearly looking at me."],
	"dumpling": ["That's real leaf, sir. I can smell it from here.", "He's put out more cups than he needs. You see that? I'd have done the same."],
	"new": ["I've never been in somebody's house, sir. Where do I stand?", "It's got a carpet. I went round it."],
	"old": ["You sit, sir. I like a wall behind me.", "He's checked that door twice since we came in."],
	"joker": ["I wiped my feet. Nobody tell the others.", "If he brings out biscuits I'm surrendering."],
}


static func of(role: String) -> String:
	return " | ".join(LINES.get(VetLines.kind(role), []))
