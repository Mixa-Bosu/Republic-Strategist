# Changelog

Everything added to Republic Strategist so far, newest first. Each version is
one round of changes. The open items are in [TODO.md](TODO.md).

## v0.239.4 (Dec 29): Less small print
Casper, on the line under "Comlink" in the Tab menu: "The small text here, what did we say about AI like text, remove it". That line is gone, and so is every line of its kind in the other menus: the ones that told you how to click, or what the screen in front of you is for. What's left on the screens are names and numbers.

- **Tab menu, Research, Logistics, Squad management, Classes, the lockers' Class tab, Holonet office, planet screen, holotable panels, ship screen, orders menu, save screen, difficulty and title screen, card table, boarding screen.**
- **Research** shows the pane at the bottom once you've clicked a project. Before, it stood there empty with instructions in it.
- **Class tab:** hover a class for its training time. The tick and the number in the corner stay.
- **Kit tab:** "Locked: 5 more" for the armour you haven't got yet.
- Still there: right-click help, the key hints in fights and conversations, and whatever the crew tells you.

## v0.239.3 (Dec 29): Light where you run
Three dull spots on the way to your fighter, found by watching it back.

- **By the lift button** a lamp lights the door your pilot opens. That wall was nearly black.
- **The catwalk from below** has plates, joists, two pipes and a lamp by the ladder. It was one black board.
- **Signs aboard** ("Lift up: war room") slide clear of your goal, the comlink and what Minks says. They could end up underneath.

## v0.239.2 (Dec 29): A proper wall behind the seat
Casper: "let's root out any low quality animations or anything like that". The model had torn edges and holes behind the pilot, and you look right at them when the canopy closes.

- **Your fighter's cockpit** has a riveted wall behind the seat now, with two air vents, the harness reel and a small lamp. The rim beside the seat and the ragged corners outside are covered too (`tools/fighter/back.py`).

## v0.239.1 (Dec 29): Your fighter, a closer look
Casper: "let's root out any low quality animations or anything like that". Found by filming the whole flight and watching it back.

- **Engine flames** that grow when you boost, in place of two blue lines that ran across the whole screen.
- **The wings fold down on the way out of the hangar.** Before, that happened while the screen was black.
- **The sun stands to your side:** rocks, ships and the planet have a lit side and a dark one, and the light on the planet comes from the sun you see. The glow at the planet's edge used to sit on its night side.
- **The spiral galaxies** over Kamino, Christophsis, Mygeeto and Muunilinst have a bright heart now, not a flat grey spot. In the big space battles too.
- Your wing pilot no longer drags a line behind him when he's next to you. Far off he still does, so you can find him.

## v0.239 (Dec 29): Cover's a bit thin
Lieutenant Rook's story. Casper: "I want to have a pretty tragic backstory and maybe we even play as a lower rank him in a flashback or something while he retells a war story, I really want the player to respect rook", and to the draft: "I like Rooks story I just dont like the name sorry". That trooper is called Bump now.

It begins by itself once Rook has told you about his eleven and Mimban is within reach. Developer menu (F10): **"Rook on Mimban"**, every part on its own.

- **Aboard.** Somebody nods off at Chime's console, and Rook has the whole bunk room up at three in the morning. A few turns later Vale reads out what became of the last men on Mimban's ridge: three listening holes, asleep on watch, she has underlined it. Rook goes back to his lockers. Talk to him there, and he tells you.
- **You're Private Rook.** Six men lie in three holes in the fog, and one wire goes out to them.
  - **The soup.** You carry it out along the wire, from hole to hole, and meet all six.
  - **The set.** Keep them awake. Hold E to talk, let go to listen. While you talk you can't hear them.
  - **The trench.** Four waves out of the fog, with the mouse and WASD. Three's lamp stays lit.
  - **The wire.** You go out alone in the dark, hole to hole, and carry home the one who can still talk.
- **Afterwards** Minks has a book and room in it for five names, and Vale has a report to put right.
- **A night on the same ridge, a battle of its own.** Rook asks you for it when a ship of yours is over Mimban, and picks nine men, six for the holes.
  - Each turn you pick one: **Listen** shows you the droids near the holes, **Talk** lets the men out there move and shoot.
  - Three lamps on the set tell you which hole has droids close to it.
  - Hold until the recall, then bring all six back.
- **The end of the joke.** First light, the same ridge, Rook at the set with his helmet off. One sentence at a time.
- Seven new voices, and pages to read in their hands: the report, his three corrections, a sheet with five numbers.
- Rook's record has a chapter for it, and says what it waits for.
- In every scene aboard: nobody holds both hands out in front of him any more when somebody stands right there.

## v0.238.1 (Dec 29): Firing range, reading the screen
- While you look down the barrel the keys in the corner fade out. They sat on top of your lane's own screen.
- The score of a round has a dark strip behind it, so the ceiling lamps no longer drown it.

## v0.238 (Dec 29): Your own fighter
Casper: "Fly a fighter yourself, in third person", and for the way there: "an animation of the holotable zooming out ... the general turns around and both nod at each other before the pilot pressed the elevator button, the scene then cuts to the two of them running out and climbing a ladder to the second floor/catwalk area where they climb into the ship, and the ship takes off into space".

- **Hunker has something for you in the hangar** after the first world you take past Anaxes: a V-19 Torrent of your own. He takes you up and teaches you: rings, boost, rolling out of his shots, guns, a torpedo, and then a real fight.
- **Orders from Commander Minks,** every few turns, a few minutes each. They get harder as you get better, and easier again when you're shot down.
  - **Droid scouts:** they come in waves.
  - **Listening posts:** three of them among the rocks, with fighters asleep beside them.
  - **Droid courier:** shoot out its engines before it jumps.
  - Pay: 70 to 150 credits. Posts and couriers also bring intel on a Separatist world.
- **Ring course:** 3 laps against your own best time, whenever you like.
- **Pick a clone pilot for your wing.** He calls out what is behind you and where they come from. Alone you get your orders and nothing else, and one more fighter goes for you at a time.
- **The way there plays in the ship itself:** back from the holotable, a nod, the lift button, the run, the ladder, into the cockpits and out through the hangar. The craft on the pad makes room meanwhile. A click skips it. You fly home the same way and land on the cradle.
- **A catwalk on the right side of the hangar,** with a ladder you climb yourself, both fighters, and a terminal: guns, engines, shields, hull and torpedo racks in 3 steps each, and 6 paints.
- **You never die up there.** Shot down means the seat goes out, a gunship picks you up, and your fighter needs 2 turns of repairs. Its shot holes stay till the turn is over.
- **You can come home early,** and the order still stands.
- **A new V-19,** close enough to touch: the old one stays in the big space battles.
- **Both fighters hang in the hangar in story scenes and cutscenes too,** in the paint you picked, and Minks knows you can fly one when he looks for a shuttle pilot for Christophsis.
- Everything about it is optional. Help has it under "Around the ship", the dev menu has every part of it.

## v0.237 (Dec 29): The firing range
Casper: "card game in the mess, a firing range, and a trophy wall could be really good ... i dont want to force it down their throats". He picked "Build all three"; this is the second.

- **A new door at the back of the reactor room** leads to three lanes.
- **Take a blaster off the rack:** DC-15S, E-5 or DC-17, and the DC-15A and the Z-6 once you've unlocked them. Each handles its own way: how it kicks, how often it fires, how wide it goes and how it's loaded.
- **Step up to a counter (E)** and shoot at whatever the trolleys bring, or press Space for a round of 20. B1s and B2s in training paint roll out, some of them behind a steel plate. It starts easy and gets quicker: the last eight only look out for a moment.
- **You see your own hands there,** in gloves, with the blaster in them. Only in a lane: walking about, nothing of you shows and there is no sight on the screen.
- **A droid you hit falls to pieces where it stood,** and the trolley hauls the pieces home. Bolts leave burn marks on the walls and on the trap at the far end.
- **The crew comes too.** Cider, Marker, Rook, Crowe, Finch, Looker, Halves and Dumpling go there by themselves now and then. They pick the carbine up off the counter, shoot a round of 20 in the lane beside yours and lay it back. How well depends on the man: Marker hardly misses, Dumpling mostly does. They have something to say about your round, and about their own.
- **A board with everybody's best round,** yours too.
- **All optional.** No mission, no marker, no reminder.
- Nobody shoots for fun while the ship mourns. You can.
- Help has it under "Around the ship", the Tab menu shows the room, the dev menu takes you there.

## v0.236.1 (Dec 29): Mimban from close by
- Men who cross a shell hole stand in the water, up to the shins. It was drawn behind the mud on their boots, so they seemed to walk on top of it.
- Shell holes have round rims instead of jagged ones, no smeared stripes down their sides and no puddles lying on a slope.
- The deepest shade is dark now, not pure black. Loose stones and twigs have the colour of the mud.

## v0.236 (Dec 29): Mimban, mud, fog and trenches
Casper: "New planets, loving the Mimban idea", and he picked "Build it, both moods" of the pictures.

- **A new Separatist world, Mimban,** next to Christophsis and two jumps from Anaxes. Cold grey fog by day, dirty amber smoke at dusk, dark at night, and now and then a thick fog nobody sees far in.
  - It has its own ground, sky, camps, dead forest and globe, and the gunship comes in low over the front line.
  - **A campaign you have already started gets it too.** It's the Separatists' if they hold a world next to it, else nobody's.
- **Trenches.** Whoever stands in one has 30 cover from everybody outside it, and none from somebody in the same stretch.
  - Dropping in is free, climbing out costs 1 movement. Men and droids climb: hands on the edge, a knee up, over the sandbags.
  - A grenade stays on its side of the wall: in the trench it hits everybody near it for full damage, outside it does nothing to the men inside. Shells and rockets that come down from above still do.
- **Mud** costs 2 movement a tile and men wade through it, up to the shins and slower. They get muddy as they go. **Shell holes** give 20 cover.
- **The tile you point at says what it is:** "Trench: cover 30", "Mud: 2 per tile", "Move: 9 of 10".
- **Trench assault** (when you attack): cross no man's land from shell hole to shell hole and take the droid trench. It's yours with 2 soldiers and no droids in it at the end of a round. More droids come up through the trenches behind.
- **Hold the line** (when you defend): your men run up from behind and drop into the trench, and hold it for 8 rounds. A few droids come every round, some of them along an old trench on the flank, and the last lot is the biggest. Then two gunships come over.
- **Droids use trenches too.** The ones that hold one stay in it, and the ones that attack go from hole to hole, wait near your trench until there are enough of them, and jump in together. Best of all they like to fire down the length of yours.
- The other missions on Mimban have old trenches lying about that both sides can use.
- **Your ships go round hostile worlds** when you send them somewhere far and the way round is about as quick, instead of straight through.
- The 50th asks for help there now too.
- The dev menu can set the world of a test battle.
- Everything is modelled by us, in Poly Haven's photos of planks, iron, sacking and mud (credits and README).

## v0.235 (Dec 29): A card game in the mess
Casper: "card game in the mess, a firing range, and a trophy wall could be really good ... i dont want to force it down their throats". He picked "Build all three"; this is the first.

- **Sit down at the long table in the mess (E)** and three of the crew come over: Bell, Rook and Dumpling. If one of them is wounded or away, Halves, Soi or Cider takes his place.
- **The game is All Clear.** Everybody holds 2 troopers and 1 droid.
  - Lay cards face down, or call how many you can turn over without finding a droid. The highest call has to do it, his own cards first.
  - Made it: 2 washers from every man. Somebody else's droid: 3 washers to him. Your own droid: 1 washer to every man.
  - 6 hands, about 5 minutes. The rules are on a sheet the first time, and behind a button after that.
- **They can be read.** Every man has a habit he can't help: Bell looks at the ceiling, Rook taps his fingers, Dumpling looks at the pot. It shows far more often with his droid on the table, and now and then for nothing. After every hand you see who had one down.
- **They learn too:** they remember how often you lay your droid.
- **They really play:** they shuffle, deal, look under a corner of their cards, lay them, knock on the table for a call, turn cards over and pay up one washer at a time.
- **All optional.** No mission, no marker, no reminder. Get up whenever you like. A finished game is worth +1 friendship with all three, once a turn.
- The table is closed while the ship mourns, or with fewer than three players aboard.
- Help has it under "Around the ship", the dev menu takes you there.

## v0.234.1 (Dec 29): The rocket B2's arm when it falls
- Its launcher arm jumped down in one frame when it was shot while aiming, and the rocket hung loose for that frame. The arm now falls with it, rocket in the tube.

## v0.234 (Dec 29): The rocket B2
Casper: "how about a rocket b2 battle droid?", and he picked the one with the launcher arm.

- **A super battle droid with a rocket launcher for a left hand.** On its turn it marks a red zone, 3x3 tiles, and the rocket lands when your turn is over.
  - **Damage:** 4 in the middle, 2 round it. Cover in the zone breaks, and droids standing there are hit too.
  - **Stop it:** destroy it, stun it or knock it off its tile, and there is no rocket.
  - **2 rockets a fight,** never two turns running. The rest of the time it shoots like any B2, and it can't aim at anybody 2 tiles away or closer.
  - Health: 5, like any B2.
- **Where:** heavily held worlds, and most others once you have ten fights behind you. One a fight at most. The landing screen names it.
- **The camera comes in** when it takes aim, and again when it fires and the rocket flies.
- Your men shout "Rocket!", call it out when they first see one, and have something to say when it goes down.
- Ordinary B2s no longer wear its paint. One in four did.
- The dev menu can put one in a test battle.

## v0.233 (Dec 28): Men and droids go limp when they fall
Casper: "Clones and droids "B" option but the droids blow to bits if you use explosives".

- **Clones go limp** where they're hit, in every ground battle. Shot on the run, he goes on falling the way he was running. On a slope he lies along it, against a rock he leans on it. A grenade throws him.
  - His rifle drops out of his hands and lands beside him. It vanished before.
  - If he falls over a barrier he slides off it, so a medic can reach him.
- **Droids go limp from blasters** and lie there smoking. **Explosives still blow them to bits:** grenades, rockets, tanks, shells from the air.
- **Medic, dragging and getting up** go from however he lies. He was turned into one fixed pose first. When he's saved he gets up from there, and his feet no longer slide at the end.
- Fixed: a clone who was saved stood up straight for one frame before he got up.
- Ten droids falling in the same moment cost under 1 ms a frame.

## v0.232 (Dec 28): Your ship, her cockpit, the droid hangar, and a Picture setting
The four bigger ones from the same list ("Animations/Assets not looking smooth, blending in or overall looking low effort"). Casper saw the pictures first and picked "All four".

- **The Mixoo-1's outside:** bolted hull plates with scratches and dirt in the seams, lit windows, and engines you look into: a dark bell with vanes and the fire at the bottom. She was flat white and red plastic. Every Republic frigate gets the same.
- **Her cockpit:** a full dash with a hood, switchboards with real rows of switches and dials, throttles, two yokes, a console by each seat, a panel overhead and two stations behind the seats. There were plain boxes with coloured hexagons.
- **The droid hangar you land in** when you board a wreck: metal walls and a scuffed deck, and the droid fighters hang in racks from clamps. It was a bare purple box, and they floated in it.
- **Picture**, in the pause menu:
  - **Low:** rough edges, for a PC that can't keep up.
  - **Medium:** smooth edges in scenes and in space. This is how the game was, and how it starts.
  - **High:** smooth edges everywhere, and soft shadows where things meet: under the bunks, in corners, between a boot and the deck.
  - It changes at once behind the menu, and it's kept for next time.

## v0.231 (Dec 28): Less low effort: the battle maps
Casper: "Animations/Assets not looking smooth, blending in or overall looking low effort". This is the ground battles' share of it.

- **The droids' compounds**
  - **The terminal** was a clean white box. It is worn steel now like the walls beside it, with a radar and a graph that move, a board of keys and a small hologram. Once it has been used its screens are dark.
  - **Doors drop into the floor.** They slid aside, and their halves stood out over the low walls.
  - **Door lamps** are strips of light in a steel housing: amber, red when locked, green when open. They were flat yellow slabs.
  - Lockers are scraped, and no grass comes up through the floors.
- **Raised platforms**
  - The floor is tread plate, one bolted plate to each tile, polished where men walk. The pattern on it was far too big, and against the sun the whole deck went white.
  - Bare metal is a thin, ragged line along the real edges. It lay about in squares, like camouflage.
- **The land**
  - Boulders and rock towers stand on the lowest ground under them. Some hung in the air, and one sat on top of a tank.
  - Walls of cliffs end in a bluff of the same rock instead of a clean cut.
  - No cactus grows out of a steel deck.

## v0.230 (Dec 28): Less low effort: the crew, the rooms, the story scenes and space
Casper: "Animations/Assets not looking smooth, blending in or overall looking low effort". The whole game was looked through with fresh eyes, picture by picture, and everything that looked cheap went on a list. These are the smaller ones from it. The four big ones wait for his yes.

- **How people stand and move**
  - **Everybody stands up straight.** Every man in the ship and in the scenes stood with his knees bent, some by as much as 50 degrees. His legs are straight now, and he still steps round softly.
  - **Two men who talk** shift their weight, and the one who has the word lifts a hand to it or nods.
  - **Crates are lifted, not followed.** The case leaves the pile in his hands, with his fingers under it. Before, he stood up empty-handed and the box came after him.
  - **Push-ups and jumping jacks:** getting up is one movement, and the shoulder pad stays on the shoulder with his arms up.
  - **The rocket launcher on a man's back** sits in two brackets with a buckled strap, and its end passes beside his helmet instead of through where his head turns.
- **The ship**
  - **Out of the windows on Anaxes** you see the real canyon, all the way round, with clouds and far mesas. It was a dark blob under an empty cream sky. The planet in space has land, sea and clouds.
  - **The war room** has a ceiling: soft light on the beams and the upper walls, still dark round the holotable.
  - **The mess:** solid girders in the big window, a steel kitchen, and food you can recognise.
  - **The bunk room:** real mattresses, blankets and pillows, drawers under the lower beds, clean plates at the doors.
  - **The hangar:** a fuel cart with a tank, a pump and a hose that lies on the deck, a red mark and letters worn like old paint, and a cradle that really carries the gunship.
  - **The reactor room, the armoury and the medbay:** a proper engineer's desk, pipes that go somewhere, no stray giant shadows.
- **The story**
  - **The Bastion** looks like painted, scratched metal instead of stained concrete: the corridors, the pods with stitched seats and belts, Starrs' desk full of keys and dials.
  - **Marker behind the door** can be seen whole, with his hand and the medic bag.
  - **The command room after the Bastion** is still night, but you can see who is standing there.
  - **Callers on the holotable** stand each in his own way and show their armour and visors. The hologram planet no longer covers a man's head.
  - **The riot on Coruscant** has its towers and shop fronts round the square. The outpost has a ridge of rock behind it instead of a flat board. The supply shuttle has windows, lamps and landing legs with feet.
- **Space**
  - **Warships are painted:** the droid ring ship, the saucer and the dropship have big plates, stripes and lit windows. They looked built of stone blocks.
  - **The end of the Bastion** is fire and smoke, torn plates and wreckage. The fires on the drifting ship come out of holes in her hull.
  - **The shuttle** has cloth belts on its seats, and the men at the weapon rack each do something else.
  - **The gunship** can be seen sooner in the clouds and at the hangar door.

## v0.229 (Dec 28): Renn takes his hand back slowly
- After he signed, his hand whipped off the page in a fifth of a second. It goes back the way it came now, you see his name for a moment longer, and he folds both hands before him again.

## v0.228 (Dec 28): Talk over the ships, and Renn's pen
Seen while filming the clips of Umbara.

- **What the crew say while you watch ships** sits in the small box along the bottom now, with who is on the comm, and goes on by itself, like everywhere else in the story. Three scenes still had the big box from the old picture story over a third of the picture: the catch of Renn's ship, the news of the Vigilant and parts of the opening. You answer with 1 and 2 there too.
- **Renn hands the pen over** at the signing. It flew the last bit from Vale's hand to his by itself; now both their hands are on it for a moment.

## v0.227 (Dec 28): Umbara: elbows, wrists and boots
Casper: "also check for animation and correct skeletal structure/positioning so no one looks whack". Every joint of every man in the nine scenes of Cold Store Nine was measured, and every man looked at from head to boots, from in front and from the side.

- **The 38th's camp.** The men who sit, eat, play cards and doze had their elbows folded right into their arms, and one had his hand inside his helmet. They sit upright now with their hands where the cards and the cups are. One of them sits on the edge of his tank and lets his legs hang.
- **Boots stand on the walkway,** not a hand's breadth inside its planks. Yours too. Your men walk round each other as they line up there, not through each other.
- **The prisoners get up like people.** Hatch, Tread and two of the crew jumped forward by a foot the moment they stood. They hold the bars with their hands round them, and Gauge points with his finger, at the legs he means.
- **The nineteen** have a natural hand on the shoulder in front, each with a step of his own, and Bulwark turns along with the line as he counts it with one finger. He no longer points across his own chest.
- **Hands and rifles out of the walls:** at the loading door, at the shelf in the hall and at Renn's desk.
- **Renn's bridge and the brig.** The droid that drifts over the desk keeps its boots out of it, Chime's head no longer jerks after his shrug, and you stand clear of the ring under the cage.
- **Men side by side don't stand in the same pose any more.** In a crowd they picked how to stand without looking at whoever was right next to them. That goes for every story scene.

## v0.226 (Dec 28): Smoother third-person missions
Casper: "Slows down during Soi's mission where I play as the clone, a lot of the third person stuff like the pilot mission too, it gets a bit stuttery".

- **What it was.** For every kind of surface in every mix of lights the graphics card needs a small program of its own, and the game built each one at the moment you first saw it. The picture stood still until it was done: the first muzzle flash, the first searchlight on a man, the first sparks. On Casper's PC that's about four hundredths of a second for each, often four at a time, and there were 36 of them in the first 25 seconds of Soi's sneak and 56 in the pilot's street.
- **They're all built before you start now,** while the screen is still black, in all eight parts you play yourself: Soi's sneak, the climb and the cannon, and the pilot's floor, street, dash to the lift, way out and flight. Played from start to end, none is left for the middle of a mission.
- **The first time takes a few seconds** (a small "Loading: 40%" in the corner). They're kept on your PC after that, and from then on it's about a second.
- **Files too.** The tank, the droids, the gunship, sounds and effects came off the disk the moment they were needed, in the cannon mission in the middle of the fight. They're read in the black as well.
- **A steadier camera.** It follows your clone on a spring, and one late frame used to make him jump in the picture. It doesn't any more, whatever the frame rate does.
- Nothing looks different: the same picture to the last pixel, with and without it.

## v0.225 (Dec 28): The key stays off his leg, and the backpack opens like one
Casper: "While soi holds the shutdown key idly it clips through his leg, and when the backpack is opened it should open and flip up toward the back of the head".

- **The backpack's lid flips up.** It hinges at the shoulders and stands up against the back of the helmet, with a pocket and straps inside it and a dark, deep bag under it. It swung out to the side before. That goes for the plain pack, the radio pack and the ARC pack.
- **The man who packs opens it with his hand.** Fingers under the edge, and up. His left hand steadies the pack while the detonators go in, then he brings the lid down, presses it shut and pats it twice.
- **The trooper who brings the key holds it up in front of him.** That was the one with the key through his leg: he let it hang beside his thigh the whole time the others were packing.
- **On Soi's belt it hangs in a holder** behind his left hip. It floated a few centimetres off him before. It stays clear of his leg, his backpack and a pistol, whether he stands, crouches or runs.
- **His hand goes round his hip to get there** and turns the key into the holder by its handle, in the scene and behind every droid.
- If one man goes to the tower alone, he waits by the case and no longer walks through the trooper with the key.

## v0.224 (Dec 28): The ship as a hologram under Tab
Casper: "For the walking a long way to talk to someone; the tab menu does a great job of solving this, maybe making it looks a bit better and user friendly could be good". Out of three drafts he picked "Deck hologram".

- **The decks float in front of you.** Cockpit, main deck and hangar, one over the other with the lift running through them, drawn from the ship's real floor plans: beds, lockers, the holotable, mess tables, crates, the reactor, and on the pad whichever craft stands there now. They unfold when you press Tab.
- **Everybody aboard is on it,** a face over the very spot where he stands, and it moves as he walks. Your own troopers without a story are smaller faces. The white arrow is you.
- **Click a face and you're standing in front of him.** Click a room (or its name) and you're in it.
- **Point at a face** for his name, his job, and whether he has something new to tell. A gold face has a story waiting, a star is a new personal story, a red one is wounded.
- **"Waiting for you"** is a list on the right: calls with a clock first, then a mission at the gunship, the main story, the rest. Enter does the first of it, Up and Down pick another, and pointing at a line shows on the hologram where it is. Calls are answered right there, with the time that's left.
- **Nobody covers anybody.** Where it's crowded, dinner in the mess for one, the faces get smaller and make room for each other.
- What is behind it is blurred like behind the pause menu, and no tags show through.
- While the lift is locked, the decks you can't get to are dim with a padlock.

## v0.223 (Dec 28): Umbara, looked over again, and a thank-you screen
Casper: "add a screen that says like thanks for playing this far", and "With the polish stuff also check for animation and correct skeletal structure/positioning so no one looks whack". Every scene of Cold Store Nine was gone over again by somebody who hadn't built it. The skeletons come next.

- **"Thanks for playing this far."** After General Renn has talked in the brig the story stops for now, and says so. The Mixoo-1 flies over Umbara while the sun comes up behind her. On the left your own numbers, the names of the men you lost, and what's still open aboard. "Keep playing" takes you back to the ship and the campaign goes on. Developer menu (F10), General Renn on Umbara: "Thank you (page)".
- **Out of your eyes and up into the fight.** The hall of the prison doesn't cut to the battle any more: the picture rises out of your head and up over the map in one shot, while your men run to their places. The way out of both fights goes dark softly.
- **The nineteen men break up without walking through each other,** and Hatch doesn't stand in their way.
- **The wall comes down better.** The dust rolls low over the bank toward you, and the fires go out behind the thickest of it. With V you see the wall fall as well: it wasn't in that picture at all.
- **Commander Bulwark acts out "It was Hatch last night".** He stood there for ten seconds with his arms hanging.
- **Nobody freezes** while he waits for his turn to walk off. That goes for every scene in the game.
- **General Renn's coat** falls over his knees when he sits, he doesn't throw his head back when he gets up, and his hand is really on the pen when he signs. A droid on his bridge no longer lies on its head, nothing floats against his face, and your men turn to whoever is talking.
- **Men who went down in the prison** aren't walking about in the cells right after. The last block opens once, in front of you, and the man who got to the lock is the one standing at it.
- **A lost fight on Umbara** shows the usual report, with "Try again" and "Title screen".
- **The yard** has a lit gate behind you, and no containers hanging in the air. The loading door is lit. The stairs in Renn's office are closed at the side and boots stand on the steps.
- **The camp and the wall load sooner:** they're unpacked while the scene before them plays.
- **Menus.** Esc on "Who goes" and on Soi's "Two teams" opens the pause menu over the page, and Enter there no longer confirms the page. Lists stay where you scrolled them, and the page says how many men you need at least. The goal for General Renn says when a gunship is waiting in the hangar. Hunker's record shows Cold Store Nine as open while you're in it. No empty text box on black before a scene.
- **Very old saves** where the 38th's tank crews had just been rescued: the other regiments call again, and Commander Bulwark's channel is open.
- F10: any part of the story can be started in the middle of another one.

## v0.222.1 (Dec 28): The key's ring is one you can see
- **You see the ring go green.** It was as thin as a wire, and on the far side of the plate while he pressed it. Now it runs all round the back of the plate as well, amber while he carries it, and when the droid goes off it turns green and lights up the droid's back.

## v0.222 (Dec 28): The shutdown key, and rifles that lie on a back
Casper: "Still this issue with the rifles, and the fact that his hand is broken as he loads the charges. Also we need an explanation for them to be able to "turn the droids off" can we make it so that they are given a device by the 496th that can turn droids off if you press it against their chest at the back?"

- **The 496th hand over a shutdown key.** Before the two of them get on the gunship a trooper of the 496th walks up with it on his palm. A round plate with a handle and a ring of light: every droid has a code in it that turns it off for repairs, and this sends the code. Flat on the droid's back, between the shoulders, until the ring goes green. There is only one, and it doesn't get through a super's plate.
- **In the sneak it replaces the knife.** He takes the key off his belt, stands square behind the droid and presses it flat to the pack on its back. The ring goes from white to green, the droid winds down, its head and its arms drop, and it stays standing there, off. The camera comes round and closer so that you see all of it. "Switch off" is the prompt. The key hangs on his belt the rest of the time, up the ladder too.
- **The two droids at the top of the tower are still shot.** One key, two droids.
- **A rifle on a back lies on that back.** The man at the case with the detonators had his hanging in the air a hand's breadth behind him. It lies flat against his plates now, or on his pack if he wears one, on its strap, and goes with him when he bends over the case. Measured for every gun over every pack: over a jetpack it hung sixteen centimetres off, now one at most, and at a walk or a run his hip pushes the barrel out instead of going through it. The strap runs tight round his hip.
- **The same for medics and whoever drags a man** in every battle: they put the rifle on their back first and take it off again after. No strap stays hanging in the air when one of them is shot while he does it.
- **His hand at the case is a hand.** It was folded back along his own arm, because the charge it held was turned the wrong way. The wrist bends as far as a wrist does, the charges come out of the case the right way round, and his elbow stays clear of his chin when he reaches up to the pack. The hand no longer snaps over between two charges either, and the man who holds the pack still keeps his own rifle in his hands when he bends his knees.

## v0.221 (Dec 28): Cold Store Nine
The hunt for General Renn, scenes 24 to 29 of the story. Casper: "I want it to go wrong and he flees into space", "you bring Rook, Vale and Chime for this mission since he didnt bring many droids on, and you can choose to fill a det with any other characters you may have left on board", "Then you catch him that way".

It opens after the docket, in the goal list. Developer menu (F10): **"General Renn on Umbara"**, every part on its own.

- **Who comes down.** Pick at least two and at most a full detachment. They stand on a projector beside the list as you pick them. Whoever stays on the Mixoo-1 is there for later.
- **The 38th's camp.** You land in the mud in front of a black wall. Commander Bulwark comes to meet you and shakes every man's hand. Nineteen of his crew are in there, Sergeant Hatch among them, and General Renn puts one of them on the radio every night to say good night.
- **The way in.** Bulwark fires at the front gate, you go in by the loading door, between shelves of things that are kept cold.
- **The prison, a fight on a map of its own.** Three cell blocks with the crews in them, his office at the top of the stairs. He talks to you on his loudspeakers, he knows where you are, and he shuts doors in your men's faces.
- **The cells, his office, the yard.** The cup on his desk is still warm. Then his ship goes up off the roof over your heads.
- **Hunker chases him.** Two shots, two engines. Lieutenant Rook asks to take this one, with Vale and Chime and whoever of the rest you send along.
- **His ship, the second fight.** She's dead: red lamps, everything that was on a shelf floats. Rook, Vale and Chime must live. Lose one of them and the boarding starts again.
- **His bridge.** He can't work out how he was caught. He signs for himself.
- **The nineteen walk home** with their hands on each other's shoulders, Bulwark counts them, and then you say "Four minutes, Commander."
- **Bulwark's channel is open.** The first projector at Chime's place lights up.
- **A turn later he talks,** in the brig. Go and see him.
- General Renn has a face, a coat, a voice of his own and a lens where one eye was.
- Chapters 10 and 11 are in the crew's records with their pictures. The 38th's scenes have a song of their own.
- The old call from the 38th's tank crew is gone from the story. The prison took its place, as agreed.
- The nurse in Prism Court's street no longer walks as if there were a datapad in her hands.

## v0.220 (Dec 28): The opening, looked over again
Casper, after playing the opening: "In the republic high command scene when they salute they salute with their guns to their head", "Ciders arm is still bending weird when he grabs you from the pod", "Crowe isnt actually sitting on the chair in the pod", "The way the admiral uses comms raising his hand like that looks super goofy", "When I press V to toggle the camera I go invisible", and "Do a full bug scan of the opening part and see if you can find anything to fix".

- **A man with a rifle salutes with his empty hand.** The rifle goes into his left one first and comes back after. The trooper with the stiff leg stands on both of them.
- **The first corridor is yours to walk.** It used to carry you to the bridge by itself.
- **V is explained at the start.** A card says what V does and that you can walk. It comes back in later scenes until you have pressed it once, and it's on the Help page.
- **V no longer leaves you invisible** when you go back to the corner camera. And where you lie down or sit (the medbay's table, the cockpit, a bunk) your own eyes lie or sit there too.
- **The chair where you get the chip** is closed all round and has proper clamps. You can look where you like.
- **Cider's hand comes to rest on your shoulder.** He lowers his blaster, leans in and lays an open hand there, with his elbow where an elbow goes. **Minks wipes the glass with a flat palm,** three broad strokes with his weight behind them.
- **The Admiral on comms** holds his forearm across his chest and speaks into his wrist. Whoever has a hand at his helmet no longer waves the other one about while he talks.
- **Crowe sits in the escape pod and Starrs in his chair.** Both have new, padded seats made to a man who sits in them, and Starrs keeps his hand on the switch he is holding.
- **The Bastion's corridor and pod bay are whole.** The wall pieces no longer stick through each other where two of them meet, the holes at the foot of the ribs are closed and the rails end where the door begins.
- **Everybody runs upright.** The runs came from people built another way, so our men ran half sitting. Their hips ride high now, the leg behind them stretches, the hands are loose fists, and two men who run at each other make room. Rook has a run of his own.
- **Minks looks at his book** while he writes in it, and his arm stays out of his chest. **Whoever reads a datapad has one in his hand,** Cider with his scrapes first of all. **Chime types while he looks down** and keeps his hands still while he looks up.
- **Lamps light the men they are next to.** The game took every clone for ninety metres wide, so every lamp on the whole ship shone on every man, he was drawn once more for each, and now and then one of them went black or dark orange for a moment. Fixed for every clone in the game. Scenes with many men draw 5 to 22 percent faster for it (measured in five places on the Bastion).
- **Nobody hides behind anybody.** Minks stands between you and the Admiral instead of right behind one of you, the droid in the lab no longer covers the doctor, Soi stands clear of High Command's pictures, and Marker can be seen through the slot of glass. Whoever speaks is in the picture before he opens his mouth.
- **In first person you see what happens.** Your eyes go to the beam that comes down and to the bulkhead as it falls. The blast shakes the picture and no longer folds your own body up into it.
- **"Move, move, move!"** Everybody starts running while Soi is still shouting it.
- **The Mixoo-1 leaves the hangar in full view:** she lifts, slides out sideways and the dust blows in over the deck's edge. While she was parked there her window showed space and a planet. Now the hangar's wall stands outside.
- **The Bastion breaks in two.** The big blast tears her open in the middle, you see her decks glow in the break, and the bow and the stern drift apart, each with its own fires. Before, she turned over in one piece (`scripts/cine/cine_break.gd`, works for any ship). **Her engines go out** as she does it (one of the eight did, before), and the fires burn on her hull instead of over it. Every ship in every cutscene that turns its engines up or down does it with all of them now.
- **You see yourself go down** at the holotable when the pain comes. Hunker and Bell stand close enough to reach the keys they press.
- **After the fight for your pod** Minks holds his rifle muzzle down as he turns to you, Cider covers the side the last droid came from, and he turns to Minks with his shoulders and not just his neck.
- **In first person** you stay aboard as the Mixoo-1 leaves. She used to fly off without you, from under your feet. And when the pain comes your eyes go down with you onto one knee, with the horizon level.
- **You lie down on the scanner and get up again** over the edge of it, on the side you walk away from. Before, you were on it and then beside it.
- **The hologram's cloak is made of light too** at the outpost, and it still moves. It used to be plain cloth over a blue man.
- **Seen from a better place:** whoever speaks is no longer behind somebody else or outside the picture in the hangar, the pod bay, the medbay, the canyon, the outpost, its command room and the bunk room at night.
- Also: a lamp too far off to throw a shadow no longer turns whoever it shines on black (`scripts/lamp_shadows.gd`, for everything lit with `ShipKit`). Words never land under the V card. The doctor who shuts your pod has keys to press. A guard no longer stands exactly behind Minks's head. At the camp you look at your ship while the text speaks of her.

## v0.219 (Dec 28): The door in the wrecked shuttle
Casper: "Can we fix the sound effect on the door going down in the wreck.mp4, it sounds off". And his picks from the page: the traffic and the cutting torch stay version A.

- **The door sounds like what it does.** It groans open a hand's breadth and clunks to a stop, ticks and strains while it is stuck, lets go with a hiss, scrapes faster the faster it falls, and hits the ground as a heavy slab that bounces once.
- Before, a wailing tone lay over all of it, 15 dB louder than the door. It began before the door moved and went on after it had landed, and the thud was too low for small speakers.
- **The same wail is gone from the moment she settles** and the trooper loses his footing. Her hull groans there now.

## v0.218.1 (Dec 28): Out of the picture
- **On top of the tower the other man keeps his distance.** He stands a few steps to the side of you with a clear line to his own droid, and not right behind your shoulder, where he filled the whole picture when you turned round.

## v0.218 (Dec 28): Soi's story, played by Casper and gone over
Casper: "When soi turns around he is still in the animation of pressing buttonsa / When the clones pick up the detonators there is a weird animation, and they hover, id like it to be that they shove them in a backpack and now one of them wears a backpack bodygroup if they dont have it already / The charge just floats on the tank / In the soi mission where the two get to the tower, the sneaking bit needs to be easier and less clanky, the map needs to be more open. / While climbing the blaster strapped to the clones back is floating, has no physics and clips through animations / When they get off the ladder they clip through it and walk forward / You cant just switch off a droid, so when they get to the top just shoot it and the other clone shoots with you if he has made it that far, if you get to the top with just one clone you can still complete the mission. / While setting the detonators, the second clones running animation wigs out and his legs extend super far / When you detonate instead of having it fall off sideways make something else happen, that looks too janky, and the cutscene of the 496th walking around they clip through each other. / Can we reword the dialogue before they retake the cannons, it doesnt really make sense and isnt clear what the situation is and what they need and the context as to why. / The shells that come out of the tank need to look better, like big chunky blaster bolts and less AI generated"

- **Soi takes his hands off the keys** and only then turns round to you. So does everybody else who works at a console on the ship.
- **The detonators go into a backpack.** One of the two turns his back and looks over his shoulder. The other lets his rifle hang, opens the pack, takes the seven out of the case one by one, pushes each down into it, shuts the lid and pats it. Whoever wears a backpack anyway carries them. If neither does, one of them has one on for the rest of the mission, in the battles too. At a tank or up on the array he gets the charge from behind him first.
- **The fort is wide open.** You come in through a hole in the wall, not a drain. There is open ground on both sides of the hall, low cover all the way, and five parked tanks for your three spare charges. The droids see less far, there is one searchlight and not three. A crouching man can get out of it, and if it does catch you, it only brings two of them over for a look.
- **Being seen isn't the end any more.** The first two droids that spot you are shot, by the man with you or, if your head is in his way, by you, and the goals say "Spotted: 1/3". The third gives you away, and then it's the fight for the tower as before.
- **A knife from behind**, not a switch. "Take down" on a droid with its back to you.
- **The charge sits on the tank's plate,** flat on the armour, wherever you put it. The camera comes round to the side while he kneels there.
- **On the ladder his rifle lies across his back on its strap.** It hangs on that, swings with every rung and bumps against him, over a backpack too. A Z-6 has its own place there.
- **Off the ladder he climbs out,** over the edge between two rails, and stands up beside it. Getting on works the same way back.
- **Both droids at the top are shot.** You aim at one over his shoulder and shoot, and whoever is up there with you takes the other. If he is still on the ladder, or went down in front of the tower, you do both, set all four charges yourself and win just the same.
- **The other man's legs stay under him.** He walks about the deck and jogs across it, he doesn't sprint two metres. He also no longer gets stuck for good behind a wall when you creep close along it.
- **The tower goes straight down, not over.** The four charges, then the array flies to pieces, fire runs down the tower from floor to floor, and the whole thing drops into the clouds. Piton and Drift see the same from the city ("...Is that what it's meant to do?" "It's meant to be taller."), and by day there is only a smoking stump left. The gunship comes to the end of a gantry now and keeps its wings clear of the deck.
- **The 496th no longer walk through each other.** Everybody has his own place on the gunship's deck and gets out in one of two lanes, everybody has his own way through the yard and the gap in the barricade, and nobody walks through a hull or a helmet on a pole.
- **What Piton says before the cannons is new.** One wave is beaten, the next is coming from their command hub, nobody here can hold it, those two cannons are ours and the droids have them, and from up there the hub is in range. While they talk you see all of it: the hub, the ledge over the city, and the droids turning our cannons round.
- **Tanks and cannons fire bolts you can see:** short, thick, white-hot in the middle, with a ragged edge and a trail, a flash at the barrel and a burst with sparks and dirt where they land. All tanks and cannons have them, theirs and ours.
- Found on the way: in every battle, sparks and dirt from a shot could start in the middle of the map and not where it landed. They start where it landed.
- A man who went down in front of the tower stays down there: the pilot says he picked him up, and Piton doesn't ask him about the climb.

## v0.217 (Dec 28): One long scrape
Casper: "why does Cpl Hunker read CpL Hunker when he speaks", "Just space it slightly", "can we fix the dragging animation so his ass doesnt stick out as much, and the noise so it isnt repeating and is one continuous drag until he stops", and yes to a quiet chuckle in the mess when somebody tells a joke.

- **"Cpl." reads as Cpl.** In the game's font the full stop sat so close to the small l that the two looked like a capital L. There is a little more room between them now, everywhere: over the men's heads, in the lists, and where a sentence ends in "Corporal."
- **Hunker drags Wick with his legs and his arms.** His hips are down over his heels and his back is much straighter, with both hands on the straps at Wick's shoulders. He leans back into each pull instead of bending over with his backside up.
- **The drag is one sound.** One long scrape that starts with his first pull, runs on until he stops and then dies away. It was a one second sound with a clack in it, set off again with every other heave. Wounded men dragged in battle and the crate pushed at the outpost use it too.
- **A chuckle in the mess.** When somebody tells a joke over dinner, one or two of the men chuckle, one a moment after the other: first the ones he told it to, then the other tables. They swallow first. 24 of the talks have a joke in them, and so do four things said to you over your own dinner. Rook and Vale keep a straight face, and so does whoever the joke is on. Nobody laughs while the ship mourns.
- Developer menu, Troops: **"A joke in the mess"**. Stand in the mess and close the menu.

## v0.216 (Dec 28): Three droids, three walks
Casper: "the droids all walk in a straight line with the same animation".

- **The patrol in the street, once more.** The commander strolls upright with his hands behind his back. The second still sneaks along with his blaster up. The third slouches behind them with his gun hanging from one hand and looks into the shop windows. Battle droids can now use the clones' own walks (`DroidRig.strolls`), for every scene where nobody shoots at them.
- **The wreck:** the dead pilot no longer sits up out of his blanket while you wake on the floor next to him. He was breathing and looking round like everybody else in a scene.

## v0.215 (Dec 28): A patrol, not a parade
Casper: "Why is the UI for filters so big in the lift cut open scene?" and "the droids all walk in a straight line with the same animation, and the speeder overhead goes straight through a structure".

- **The filter display is small again.** It was drawn in the scene's own pixels, so on a small window it came out twice as big. It is now the same size on every screen and at every quality, and slimmer. The same goes for the pilot's display and the sniper's sight.
- **The three droids walk like a patrol.** A commander in front, one with his blaster up beside him, one who trails behind and looks into the windows. Each has his own step and his own way down the street.
- **Nothing flies through a building.** The two low speeders turn off at the crossing, before the mast. Seven of the town's 18 flight paths went through a tower or the mast, now none does.
- **The shuttle's door:** as your trooper hits the button your eyes go to him by themselves. The second shot hits the wall inside, he ducks, the ramp shuts, and you walk to the cockpit. Before, you only saw it if you happened to look back.

## v0.214 (Dec 28): Hunker's fire, your notes
Casper: "The laughing that the clones do for hunker looks so random and fast lmao can we please fix that up so its just some little chuckles and maybe on says good one or something", "This animation the Lt does, the dance when hes getting people out can we make it so his feet dont move as much", "When Hunker grabs wick he walks in place for a bit, and continues walking once putting him down, his head stays straight forward while he walks which looks weird, and the texture on hunker afterward looks awful it covers his skin and does not look good at all", "When Hunker goes to touch his moustache he also misses his face and clips his nose".

- **The laugh is a chuckle now.** Two of the men chuckle with their mouths shut, shoulders and chin going a little, one a moment after the other. New sounds for it in all five clone voices. One of them says **"Good one, Corporal."** The camera is closer, so you see it.
- **Lieutenant Starch keeps his boots on the deck** while he waves his men out: only his arms and back do it. The same goes for Hunker's "Fire!" and for every other scene with that wave.
- **Hunker pulls Wick out properly.** He squats, takes hold of him and stays down while he talks. Then he gets up with him and goes backwards in heaves, each boot where he put it until he steps back with it. He squats again to lay him down and stays with him under the hose. No walking on the spot. He looks down at Wick, and over his shoulder at the way out every couple of seconds.
- You see Starch through the door as he shouts for the hose. He used to stand in Hunker's way.
- **The scorch marks are new.** White armour with soft black from the boots up, on his forearms and on one side of his chest, a few smudges on his face and a faint burn on his lip. They stay where they are on him when he moves. The old ones slid over his skin like a film. He keeps his hair.
- **His fingers find the place.** Up to where the end of the moustache was, in along his lip to the middle, nothing. They stay clear of his nose, whichever way he turns his head.

**Found on the way**
- After the hose he was stuck in the pulling pose, half inside Wick. He sits against the wall now, as he was meant to.
- An arm of a man lying on the ground no longer sinks into it, in battles too.
- The doorway to the gun deck had a gap in its floor with the stars in it.

## v0.213.1 (Dec 28): Nobody is drawn behind your back
- Every clone in the game was drawn in full even when he stood behind you or a deck's length away, because the margin round him came out as 90 metres instead of 0.7. It is one metre now. On the ship and in the hangar that is about half the triangles, and the picture is the same.

## v0.213 (Dec 28): The cleaner's cart keeps quiet
Casper: "Actually lets remove the dialogue and only add it if the player looks really stuck".

- **The pilot no longer talks about the cart in the lobby.** He says it once, and looks at it, only if you get no nearer to the lift for 35 seconds or fall twice in there. The button still says "Push the cart" when you stand at it. The joke while he pushes it is gone too.

## v0.212 (Dec 28): Prism Court comes alive, and the way home in one piece
Casper: "There isnt enough life in this town area, add and find some assets if need be, make it looks more real and full", "This area doesn't look star wars enough", "I want to see the other trooper close the shuttle door as another shot misses and just hits the inside of the ship, and then we walk to the cockpit", and eighteen pictures.

**The town**
- **The shops are open.** Shelves, counters, lamps and goods for droid parts, crystals, cloth, tea, greens, a pawnbroker and the water office, with a keeper behind the counter. Some stay shuttered. Two market stalls stand in the square, and people sit outside the canteen.
- **52 people** instead of a handful: groups that talk, buyers at the stalls, a mother with her child, walkers with crates and jugs. **Five droids**: a gonk, two astromechs, a pit droid and mouse droids. They go round each other.
- **19 ships fly low over the roofs**, with lamps, in six lanes over the street, the square and the gate, and 69 more higher up. You hear each one pass.
- **Crystals:** 16 left of 56, each in a stone bed or a tub. None of them grows out of a wall any more.
- The paving no longer ends in a hard edge, and the houses of the court go on for another 40 metres.
- It costs less to draw than before. Townspeople used to be drawn in full behind your back.

**1140 Prism Court**
- **The wall in front of the doors is gone.** They slide open for you and you walk into the real hall. You're let in as soon as you're on the steps, whether you have been to Dumpling's cart or not.
- **The cart starts in the square,** when you come past it, and he no longer walks all the way back. If you hurry on, the story keeps up with you. It used to stop for good when a trooper pulled you back in the middle of a line.
- **The droid barricade stands 30 metres further off and sees you from 40.** Its lamp comes round to you, one droid after the other turns, one calls out. Go on and your own men take you back.
- **The hall:** wall panels with round corners, light strips, pipes and ducts, parcel lockers, a drinks machine, a holo of the house, a map of the trams, crates of somebody who moves, a gonk on its charger, an astromech at the lift that has been out for a week, a mouse droid on its rounds. The boards and letterboxes hang between the pillars, not in them, and nothing flickers.

**Who has to live**
- The fight out of the flat lists it: **"Required: General alive"** and the same for each of the two men. If one falls the mission has failed and you try again. "Required: all three alive" stands under the goal from the port to the lift.

**The lift**
- **He opens the doors with his hands,** not through his chest: rifle in the corner, hands up beside him, into the crack, a boot back, and he pulls. After that his arms hang as they should, till he takes the rifle up again.
- **The backpack comes up straight through the hatch** and he lifts it clear. It goes on like a rucksack: one arm through the open strap, round, the other arm, a jerk to settle it, two hands on his shoulders, and the hoses click in.
- The hoses lie over the shoulders, the dead man's head rests on his shoulder, the hand of the man who sits lies on his leg, and the cars of both lifts are closed along every edge.
- Cloaks: no more folded arms coming through the cloth, and the rifle lies on his back while the cloak comes off.

**The shuttle**
- **No cut any more between the ramp and your seat.** Your man slaps the button. While the ramp comes up a second shot goes through the gap and tears a panel off the wall, and he ducks. Then you follow the pilot up a steep stair to the cockpit and sit down.
- **After the crash you wake up in her,** in the dark, with red lamps and smoke. He stumbles in, catches himself on the wall, asks "Sir? ...Are you all right?" and gets the stuck hatch open, with his fist in the end.
- **The 83rd's gunship has a door now.** It slides open before the first man jumps, everybody uses the middle of it, one at a time, and it shuts before she lifts.

- For other code: `[ahead MARK LABEL]` in a story file (the story jumps on when you're there early, never back and never in the middle of a line), `Mission.must()`, `[do goal A | B]` (B stands under A), `VetProps` "as" and "fly", `VetLobbyThings.furnish()`, place `vet_wreck`. A line called out by the way no longer throws away the line the story is waiting on.

## v0.211 (Dec 28): Traffic, the cart, and a torch under your feet
Casper: "theres not enough traffic flying overhead, i cant hear it / When he eats the steamed bun, I think its the cooking sound of the dude at the cart but it sounds awful / Theres no sound from the inside of the elevator being cut from below." And his picks from the page: the wire in the hallway stays version A, his general's voice is C.

- **You hear the traffic over Prism Court now.** Every speeder and van that flies down the street has its own engine: it comes up, is loudest as it passes over you, and drops as it goes away. Between them bigger ships cross high above the roofs every 7 to 14 seconds, and a far-off stream of traffic never quite stops. The pilot hears it too on the way down to you, a little further off. Before, they had one low hum that small speakers hardly play.
- **The awful sound at the cart was a bug.** While Dumpling ate, the pot's lid clanged again on every single frame, 138 clangs in three seconds. Now the lid comes off once, with a breath of steam, goes back on once, he bites into the bun, and the paper rustles when one is wrapped. The pot itself only simmers, and you hear it when you stand at it.
- **The floor of the lift is cut out loud.** The torch strikes, roars in the plate under your feet and spits. The floor groans while it goes round, gives with a crack, and the piece rings down the shaft. The second cut and the one through the roof have it too, and so has the torch in the wall of the shaft. It steps back while somebody talks.
- **Your general sounds like version C:** close to a whisper through cloth, slow, less boxed in than before.

## v0.210 (Dec 28): Sitting down in the mess without going through the bench
The mess tables stand so close to their benches that a man who stepped in with his face to the table had his shins in the bench, up to 39 cm deep.

- **They get in the way people do.** He stands side-on beside the bench with his tray, puts one leg over it, sits down astride, turns to the table and brings the other leg over after him. Getting up goes the other way round.
- **They turn round a step away from the bench**, and a step away from the food counter. Beside it, a leg swung through it.
- **Bell's launcher stands on the bench** next to him and slides up his back as he sits down. It used to go through the seat.
- When somebody took his helmet off at the table, both his elbows jumped 26 cm in a single frame. They don't any more, and his hands no longer stop dead between one thing and the next.
- **The story scenes have it too.** At Soi's last dinner everybody gets in over the bench properly, you as well.
- **In the room:** the benches stand 5 cm further from the tables, the tables are 25 cm further from the wall, and the two pillars that stood out into the way along that wall are gone. The broom's place moved 26 cm along.
- For other code: `CrewBench` (in and out, for the crew and for story scenes), `CrewBench.beside()` (where he stands before it).

## v0.209.1 (Dec 28): Dimmer alarm lamps
- The red alarm lamps at the gate no longer reach down the main street. They washed the pilot red every two seconds, as if he had been hit.

## v0.209 (Dec 28): The pilot's fight, redone
Casper: "I can hit the droids from so far as the pilot and they dont shoot back. / The animations are a bit janky in regards to taking cover, looking over and switching to aiming in from there. / We also need an overheat meter or something to prevent you from spamming shots / When the pilot dies I want there to be a ragdoll animation and some comms or something and there to be checkpoints he reaches along the way ... / Give the pilot some dialogue to indicate he can use the cart. / The pilot doesnt need two pistols, only one." And: "When the clones spot someone as they are moving I want them to still complete their move action to wherever I selected"

- **Cover is one movement now.** Behind something tall he stands with his shoulder to it and the pistol up at his chest, walks along it to the end, takes one step out with a quarter turn and aims, and goes back the same way. Behind something low he kneels, comes up over it and goes down again. The pistol no longer dips to his hip on the way. When they shoot at him he keeps his head in.
- **The pistol reaches 34 metres.** Further off the sight shows the distance and shots fall short. A droid that is shot at, or hears it, wakes and fires back from where it is.
- **Overheating.** An arc beside the cross hairs goes from blue to gold to red. About nine quick shots and it shuts off for 1.8 seconds: he holds it at his chest while the steam goes out. Slower shots cool in between.
- **He falls.** No animation: his body goes limp and lands on what is there, on the street, against a crate, off his knees. Halves and Dumpling call him over the comms, then it goes on from the last checkpoint. Any key after a second skips it.
- **Checkpoints:** seven down the main street (Landing pad, The gate, Main street, Lamp square, Lower street, The market, Prism Court) and three in the sniper's part (Prism Court, The front doors, The lobby). Droids that were down by then stay down. They're saved, so closing the game keeps them too.
- **The way into the sniper's part is played, not cut.** Prism Court has to be clear first. Then a whine, a shot that misses, he dives behind something, "Sniper! Of course there's a sniper."
- **The cart in the lobby:** he looks at it and says he could push it in front of him, and says it again if you wait. The button says "Push the cart".
- **One pistol, one holster,** and it lies against his thigh. The spare respirator hangs beside him with his hand on it, on a strap that goes round him, and the cutter is at the back of his belt.
- **All battles: whoever spots a droid on the way calls out and runs on** to the tile you picked. If a droid nobody knew of stands in the way he goes round it, and if it stands on that very tile he stops as near as he can.

## v0.208 (Dec 28): Hunker keeps his lads
Casper: "We can keep Hunker as saying lad, i think it fits him".

- Sergeant Hunker says "lad" and "lads" again, in all 20 places he did before v0.207. Nobody else does.

## v0.207 (Dec 28): Fewer lads
Casper: "Why do so many clones say lad haha, can we change that".

- **"Lad" and "lads" are gone from every line in the game**, 184 places: talks and chats aboard, story scenes, the radio, leaders before a landing, shouts after a kill, the commanders of the other regiments and Miasma Company.
- No single word took their place. Minks, Hunker, Creed and the others now say the man's name to somebody they know (Finch, Vale, Chime, Halves). The rest is men, boys, brothers, crews, the company, or nothing at all.
- Captain Uro's word before a ramp is now **"Boots, Dawnbreaker."** Rook practises that one instead.
- Litmus used to call you "lad" in the crystal fields before he heard who you were. Now it's "Hold still, Private. Good Private.", and you can say it back to him later.

## v0.206 (Dec 28): The landing's music fades later
Casper, of the fade in v0.202: "The fade happens too soon"

- **The theme stays at full through the landing.** It starts to go down when their leader's hand sends the squad on into the ship, seven seconds before the scene ends, and no longer as the first man steps onto the hatch.
- **The fade runs across the cut.** As the scene ends the theme is where it would sit under a fight, and what is left of it goes in the fight's first three and a half seconds while the deck's own song comes up.

## v0.205 (Dec 28): Sweeping without the shakes, and "Sir, could you move?"
Casper: "When a trooper is sweeping in the mess they start shaking and clipping through themselves, looks real awkward." And: "if you stand still for too long blocking someone they will start asking stuff like 'Sir, sorry to be a pain but could you move?' 'Sir, excuse me.'"

**Sweeping, made anew**
- The old one was a ready-made clip for some other broom. He slid along on it, and in every frame his hands were pulled over to ours. His left elbow snapped straight and back with every stroke, his boots slid, his knees flipped.
- Now he takes the broom off the wall, turns, **sets his feet half side-on, pushes, brings it back over the deck and takes a step after it**, six times. Then he turns round, sweeps back to the wall in four and stands it where it was. His hips, back, head and both arms go with every push. Every man does it a little differently in time.
- The broom's handle is 10 cm longer and its head lies flat on the deck, however he holds it.
- His left hand goes round his belt to the broom, not through it. And nobody holds his own chin or belt any more with a broom in his other hand.

**"Sir, excuse me."**
- Stand where somebody wants to go, and he stops, looks at you and **asks after a good two seconds**. If you stay he asks again, a little less politely, and after the third time he takes the long way round if there is one, or thinks of something else to do. Get out of his way and you'll mostly get a thank you.
- About 80 lines. Everybody has two or three of his own ("Commander. I am now forty seconds behind. I have made a note of it."), and there are others for a man with a tray, a crate or a broom, for the wounded, and for the days after somebody died.
- If it's hardly any further round you he goes round you without a word. A man who's sweeping waits with his broom till you're out of the pile.
- He asks in doorways too, and if you keep walking against him.

**On the way**
- **When a man stopped walking, his foot jumped 2 cm** in a single frame. That was so for everybody, at every stop. Gone.
- With a man right in front of you, his words hung above the edge of your view. They come down to his helmet now, and don't grow any more when you're nearer than 80 cm.
- For other code: `CrewBroom` (the sweep), `CrewAsk` (who asks, what and when), `CrewKeys` (smooth keys for a movement worked out in code), `CrewBody.legs` (anything that poses a man's legs instead of his clip), `CrewHands.on(..., past)` (the way round for a hand).

## v0.204 (Dec 28): Dumpling waits his turn
Casper: "Still confused as to why Dumpling gets promoted on the first ground mission we get. lets fix this bug."

- **Why it happened:** the fight for the outpost gives nobody any XP, so Soi, Bell, Halves and Dumpling all started level after it, though Dumpling wasn't in it. A private's first rank takes 8 XP, and four droids over the next two fights (the boarding and the first landing) are 8 XP. Anyone could be a lance corporal by then, the newest man too, and nothing on the screen said what for.
- **A private's first rank takes 3 battles won now, besides the 8 XP.** The outpost counts as one. So after the first landing Bell and Halves have their three and can go up, and Dumpling has two: his turn comes at the second landing at the earliest, however many droids he gets. The same goes for every new private.
- If he takes over in a fight and brings everybody home, the XP and his place in line are his as before, and the rank comes with his third battle won.
- **You can see it.** On his record: "Battles won: 2 of 3" under his XP. In the report after a fight: "Next rank: 2 of 3 battles won", if he has the XP already. On the promotion page: how many battles he has won and his kills.
- Who has a rank keeps it. Nothing changes from lance corporal up, for officers, for a rank given up for a perk, or in a LEGO campaign.
- For other code: `RankRules.first_steps(t)` gives [won, needed] or nothing, `RankRules.seasoned(t)` says whether he has them. `RankRules.earned()` asks for it already.

## v0.203 (Dec 28): Overwatch works from behind cover
Casper: "if a trooper is in cover but they overwatch an area they can see, I'd like them to still be triggered and the trooper steps out of cover to shoot at them, id also like it to be random whether thats a mini cutscene like the RPS-6 or not"

- **A man behind something tall is triggered by whatever he could shoot at in his own turn.** Overwatch only looked straight ahead from his tile, so the rock or the wall he stood behind blocked all of it. It now counts what he sees by stepping out to either side. The cone on the ground shows those tiles too, so you see what he covers before you set it.
- **The droids have the same rule.** One behind a wall can step out and fire at a man who runs past. Their cones show it.
- **He steps out while the droid is still running,** his rifle follows it, he fires, and he goes back behind his cover.
- **Nobody stops to be shot at any more.** A droid (or a clone) that walked into a cone used to stand still until the shot had been fired. It's hit on the run now, and falls the way it was going. If the shot goes wide it runs straight on.
- If the corner of a rock is in the way of the bolt, or the watcher isn't out yet, he lets the droid come a tile or two further and fires then.
- **Now and then it plays as a little cutscene:** the camera comes in on him as he steps out, then cuts to the droid as it's hit, in slow motion. About 4 shots in 10, at most one in a turn of the droids, only your own men's. A click or a key skips it.
- Fixed on the way: bolts that missed somebody on the run could fly to the cover at the end of his way, and turrets turned to where he was going instead of where he was.
- Fights are as hard as before: 351 of 400 test missions won with it, 348 without.

## v0.202 (Dec 28): The music fades out of the shuttle landing
Casper, after boarding a prize: "The music needs to fade from when they leave the Nu Class shuttle to when they start the battle, it currently just cuts off."

- **The ride's music goes down as they leave the shuttle.** It starts to sink as the first man steps onto the hatch and thins out all the way through the landing, twenty seconds of it, until it is just under the bay's own sound as the scene ends.
- **The deck's own music comes up out of that quiet.** What is left of the theme goes over three and a half seconds while the fight's song rises under it.
- **The bay's sound doesn't stop dead either.** With the music out of the way, the hangar's hum and its fire were the next thing to cut at the end of the scene, so they tail off under the first two and a half seconds of the fight.
- **Why it cut:** the theme played at full to the last frame of the landing and on over the black screen while the fight was put on, and then the game dropped it in about half a second. Measured across that cut, the sound fell 37 decibels in under a second; now it eases down about 15 over two seconds, into the fight's own quiet.
- **Skipping the scene** no longer stops the theme dead: it takes the same three and a half seconds to go under the fight's song.
- For other scenes: a shot can carry `music` marks (the second, the level, how long it takes) and `beds_out` (how long its background sounds go on after it), the landing takes `music_sinks`, and `Sfx.let_go(seconds)` lets the song that is playing go slowly before another scene's music takes its place.

## v0.201 (Dec 28): Loose wires, and your own voice
Casper: "Lets redo the electrical wire in the hallway sound, its pretty bad." And: "I want the generals mumbles (ourselves) to be more muffled and mysterious."

- **The loose wires short out for real.** The old sound was one dry tick, a quarter of a second long and the same every time. There are six different ones now, made from recordings of real arcs, a taser, welding and an iced power rail: a bad contact buzzes, it snaps, and the sparks tick on the deck.
- **You see what you hear.** The light jumps and sparks fly at every snap of the sound, not once per sound.
- **It comes from the wire.** Close by it's loud, down the hall it's faint and dull, and a wire on another deck can't be heard. The old one was as loud from everywhere.
- **One at a time.** The wires no longer talk over each other, and the time between them is never the same twice. When the ship is hit they all spit at once, under the boom.
- The other places with torn cables have the new sound too (the hangar, the Venator's bridge, the outpost, the lab, the gun deck), and the single sparks elsewhere have three short new ones.
- **Your general's voice is behind the mask.** Deeper, slower and nearly flat, with soft edges that run into each other, muffled by the half mask, with a little of it left under the hood. It's as loud as before.
- **You always hear yourself.** When the picture was on somebody far away, like Starrs at the switch, your own answer couldn't be heard at all.
- Two more versions of both wait on the Music picks page.
- For other code: `LiveSet.jolt_wires()` makes a room's wires spit in a jolt, `Sfx.play_near()` is for small things you only hear close by, and `"mask": 1` in `data/voices.json` puts a voice behind the mask (`Voice.MASK`).

## v0.200 (Dec 28): Out of the breach and up into the fight, in one shot
Casper: "Need a better transition from the breach into the fight into combat"

- **No cut any more.** When both men are down behind their cover, the view leaves your eyes in the doorway, goes out past the frame, round behind their backs, so that you look down the landing at what they're shooting at, and up to where the fight is played from. The panels come in when it's there.
- **It's the same moment, not a new scene.** The fight's landing and the breach's are the same place, so the same men crouch at the same furniture all the way, and the picture of the one goes over into the other while the view is already moving. Your pistol drops out of sight with your hand.
- **Nobody stops shooting.** Both sides keep at it the whole way up. One of your two gets up to shoot, then the other, never both at once, and at what's before their cover. The shots go by at the same loudness as in the breach.
- **It takes three and a half seconds.** A click or the space bar and it's up there at once. Until then nothing you click gives an order. "Skip" in the breach still takes you straight to the fight, out of a short black. With "Motion: off" the picture just changes over.
- The fight is got ready in the black before the breach, so there's no wait after it.
- For other code: `VetRise` (scripts/veteran/vet_rise.gd) is the way up, `BattleView.rise` / `rising()` says it's on, `Lull.blaze(seconds)` has everybody at it at once, `LiveStage.flown` lets something else fly a scene's camera, `VNPlayer.backdrop(false)` takes the black from behind a scene.

## v0.199 (Dec 28): Whole coats on Coruscant
Casper, with a picture of the first memory on Coruscant: the textures on everyone looked badly broken.

- **The coats, skirts and cloaks are whole again**, in both memories. The dark ragged holes weren't in the textures. The people of that street fold their arms, shake their fists and step about, and their knees, sleeves and dark trousers came out through the cloth. Where they didn't quite come out, they threw torn shadows on the coat from inside, under the Guard's big light.
- **What somebody wears on top stays on top now**, for all 19 kinds of people, whatever they do: skirt over legs, belt over skirt, cape over belt, scarf over cape. Nothing they wear has moved.
- The streets of Christophsis have the same people, and got the same.
- **The red Guard beside you** stands with his arms down while you look at him close by. In some of the poses he picked by chance, his shoulder plate came away from his chest and left a black gap, as in Casper's picture.
- For other code: `VetFolk.LIFT` says what lies over what, for each kind of person. The cloth and face shaders only change how near a piece counts as being, so nothing shifts on the screen. A new figure without a row there looks as it did.

## v0.198.1 (Dec 28): The list of a ship's computer holds still
Casper: "On the ships computer when I try pick copy records or open strongbox, the menu glitches and rapidly flickers as if im hovering over both at once."

- **It stays put now.** The box under the choices grew and shrank with the words in it. "Copy records" has three lines, "Open strongbox" one, so the buttons slid 56 pixels down, "Copy records" came under your mouse, and they slid back up: on every frame. The box is as tall as its longest text from the start, for every list you get with Interact (terminals, doors, consoles, helping a man who's down).
- Checked with a real mouse: "Open strongbox" was picked 24 times in 24 frames before, once now. The other screens with buttons that react to the mouse don't have it.

## v0.198 (Dec 28): Soi's helmet hangs from his belt
Casper, after playing the briefing on Anaxes: "Soi's helmet just floats thgere, can we give it a bit of rope or hes holding it with on ehand or something?"

- **It hangs on a strap now.** A clip on the back of his belt, a short dark strap from it over the helmet's back rim, and the helmet under it: crown down, visor out, its back against him behind his left hip. Before, it sat at his hip with nothing holding it and a gap to his body.
- **It moves like a thing that hangs.** It swings from the clip when he turns or sets off, his thigh nudges it out as his leg goes back on each stride, and it settles against him when he stands.
- **Why a strap and not his hand:** he talks with his hands over the holotable in the briefing and then carries his rifle in both, so a hand is never free for it. Say so if you'd still rather see him hold it for part of the scene.
- You can see into it from above now: the helmet at his belt is hollow and lined, the same as in the shot through his eyes.

## v0.197 (Dec 28): The bunk room, second go
Casper: "Dumpling still sits in the wall and when cider puts the trays away he clips his hand through the bunk to reach the top one."

- **Dumpling sits on the bunk, not in it.** Nobody could really sit on a lower bunk: the mattress ended inside the pod, so everybody sat in the air before it with his shoulders in the panel of the bunk above. The lower mattresses now come out over the front on a rail, and whoever sits there leans forward a little, clear of the panel.
- **Cider has another bunk.** The one in the corner has the end of the next bunk before its pillow, so there was never room for two on it. He has swapped with Soi, and Dumpling sits down beside him with room for both.
- **Cider lifts the tray up in front of the top bunk**, then over its edge, and puts it down with his hand under the near rim. Before, he pushed it up through the mattress. The tray stays at the edge, where he can reach.
- **Sitting down and getting up, in every story scene:** a man walks to a spot before the seat, turns round there and goes down over his own boots. He used to walk into the seat and turn round inside it.
- **The same while you walk around.** Nobody's boot swings into the bunk as he turns, and he draws in a boot that's too far out, where his hips used to sink into the mattress. With a pack on his back a man stands by his bunk till he lies down, because there's no room for it under the upper one.
- The bench at the far end is a little shorter, so there's room to turn round between it and the bunk.
- On the first night Halves no longer squeezes past Dumpling at the door. When Uro's team is home, they leave the bunk room one after the other.
- For other code: `LivePlace.up_to()` says where somebody who's sent to a seat walks to. Story marks `foot_ID` (the ladder end of an upper bunk), `past_stool_1`, `past_stool_2` and `bunks_6`; `bunk_soi_2` is gone, because his bunk is the one in the corner now. A seat with `bow` leans whoever sits on it forward.

## v0.196 (Dec 28): Miasma Company finds its words
Casper: "Yeah lets give them a bunch of lines so we can prep for when they board."

- **Creed, Hex, Litmus, Acrid and Moth talk like themselves aboard.** They used to say what any trooper says. Each now has his own hellos, 14 to 16 things to tell you if you stop, and more for when he's wounded, after a fight won or lost, on a day the ship has somebody to miss, and when you sit down next to him in the mess. Flamsley got more of all of it.
- **You can ask them things.** Every one of the six answers five to seven questions: who the strokes on Creed's armour are for, whether Hex's gas leaks really happened, why a jar is called Doris, what Moth has under there. Only on a good day: not while he's wounded or the ship is in mourning.
- **38 conversations to overhear**, and to walk in on: 16 among the six, 22 with your crew. Creed and Commander Minks both count heads at night. Bell isn't allowed into an air duct on his own any more.
- **Their own calls in a fight** when one of them brings somebody down, and their own words to the lads in the gunship.
- **Moth has a voice of his own**, low, a bit hoarse and in no hurry.
- They keep to who is here: nobody talks about one of the six while he isn't aboard, and what's only true after the crystal fields waits until you've met there. How they come aboard, for how long, what for, and their ship are not in any line.
- Not in the story yet, so to try it: dev menu, "Miasma Company aboard".
- For other code: all their words are in `MiasmaLines` and `MiasmaChats` (`CrewChats.all()` has both lists), `Aboard.named("creed")` gives the id he goes by aboard, a line can wait for `"after": "aboard:creed"`, and `DialoguePanel.say_trooper(..., asks)` takes questions. `MenLines.OWN` is now `MiasmaLines.MEN`.

## v0.195 (Dec 28): Katabasis in the lift, and a quieter breach
Casper: "as for the song id probably go with katabasis even though the vision works well too."

- **The lift on Christophsis has a song: 'Katabasis I' by Scott Buckley.** It creeps in with the gas, from its first note. When there's one respirator left it comes back from its quiet middle, so the soft part lies under the goodbye, and it has all but died away by the time he has. If you take long over your answer it comes round again.
- Before this the gas had the temple song from the boarding fights, and the goodbye had 'Hiraeth', which you hear aboard ship all the time.
- **The breach out of the flat isn't deafening.** The shots in v0.194 came out about 15 dB louder than the voices and the fight after them, because you stand right between them. They're about 7 dB quieter now. For other code: `Sfx.play_from(..., most)` and `BattleFx.heard_most` put a ceiling on how loud a near sound gets.
- **Hex tells you about Flamsley.** One more thing he says if you talk to him by their gunship in the crystal fields.
- The credit is on the Credits page and in the README.

## v0.194 (Dec 28): Out of the flat under fire, and the pilot's bandolier
Casper: "When they breach out of the flat I want there to be some idle fire and the troopers dash to cover, and they dont pose up at the door at the same time, make it look natural by having their timing off. And then when they take cover it cuts to the combat." And: "As for the pilot running, the bandoiler hes wearing clips through his backpack."

- **The two at the door have their own timing.** One is there already, listening, and goes down on a knee by the frame. The other comes up late and goes straight for the switch. No matching poses, one nod, and he doesn't wait for it.
- **They're shot at as soon as the door slides.** The first bolts hit the frame right by the kneeling man and both flinch, one after the other. Twenty-odd shots come down the hall over the next five seconds, with no two gaps the same: into the frame, the wall, the sofa, the floor behind whoever is running.
- **They dash to cover, one at a time.** The first waits for a gap and runs for the sofa. He gets up behind it and shoots back, and that's when the other one runs, further out, to the armchair. Each has his own run and his own way there. You come up into the doorway behind them.
- **It cuts to the combat the moment the second one is down.** A bolt hits the frame beside your head, and the next picture is the fight, with both men where they just went down. No fade and no black. The fight's files are read while the scene plays, so it's there in half the time.
- **The shooting goes on in that fight.** The top floor was the one battle without idle fire between your turns. It has it now. As with the real shots there, none of it is ever at you.
- The two lines are shouted now ("Two at the lift!", "Stairs! They're still coming up!") and don't hold the scene up.
- **The bandolier goes in under a backpack.** The end of it that hangs down the right shoulder blade ran through the edge of the pilot's space respirator. It bends in and lies flat under the pack now. The ordinary backpack and the jetpack had the same fault, on every trooper with a bandolier, and so did the chest strap under a jetpack.
- For other code: `VetBreachMan.dashes()`, `rises()`, `down()`, `kicks()` and `flinch()` for a man under fire in a story scene; `VetRun.cut_on` holds a scene's last picture until the next part is there; `tools/tuck_bandolier.gd` makes the straps that go under a pack.

## v0.193 (Dec 28): Who PTE Flamsley is
Casper: "PTE Flamsley, I want him to be a very capable and very kind person, he does most of the guys paintjobs as he is a pretty good artist and did the LAAT himself, hes super proud of it."

- **He has his own things to say aboard.** He used to say what any trooper says. Now he talks about whose armour he painted and why, notices whose paint needs doing again and offers to do it, and tells you about the gunship if you let him. After a fight he looks after others first.
- **Calls of his own in a fight** when he brings somebody down.
- **His own voice.** A hum of his own: light, warm and in no hurry.
- **He signed the gunship.** "Flamsley" is painted by hand in pale grey under the canary, on both sides of her nose. A smudge of the old gunship's own nose art behind the canary is gone.
- For other code: `Cast.id_in(t)` gives a trooper's name in the cast, also for a man who is only aboard to be tried out. A named man's own words aboard go into `MenLines.OWN`, his calls in a fight into `KillLines`.

## v0.192 (Dec 28): The commando class waits for Tryouts
Casper: "Locked until we have one of the commandos from our old squad, and it will be the squad leader that teaches us, he can run Tryouts."

- **The Commando class says how it opens.** It stays locked, and Armoury > Classes and the research table's Classes tab now read "Tryouts: run by a commando squad leader (not met yet)", where they used to say there was no teacher. No handbook for this one. The help library says the same, and that a commando has to be a sergeant or higher.
- **The clone on the Classes page has his rifle from the start.** The first one you saw when you opened the page held his hands up around nothing.
- **He stands on the ring.** It was drawn too flat for the angle you look at him from, so his back foot seemed to float behind it.
- For other code: in `Handbooks.OTHERS` the commando row is `tryouts` now. Whoever builds the squad's arrival calls `Handbooks.open("commando")` once the first Tryouts are run, and gives the row a `who`. `GlassPane.draw_disc` takes how flat the ring is.

## v0.191 (Dec 28): Anaxes: Soi puts his helmet on, and the gunship's landing legs
The helmet move from v0.189 has its first place in the game. Casper was asleep when it went in, so where it sits is my pick, and one switch takes it out again.

- **Before the first drop you see Soi put his helmet on, through his eyes.** When the briefing in the canyon camp ends, the loading scene opens where he stands by the gunship's door: the canyon ahead, her ball turret at the edge of his sight, and his own hands bringing the helmet up and on. The picture goes dark as it seals. It comes up again on the whole gunship, with him helmeted at her door, and his men come running as before. The scene is 2 seconds longer for it, and the "Rescue team" title in the corner waits for the gunship.
- **He's bare-headed in the briefing.** Soi stands at the holotable without his helmet, and it hangs at his belt behind his left hip. It stays there when he takes his rifle and walks his men to the gunship. Everybody else is as they were.
- **It plays in the scene's own light.** In v0.189 the move had a plain colour behind it. Here it's the camp's sun and sky, and the same camera carries on into the scene.
- **One switch puts it all back:** `CineHelmet.AT_CAMP` in `scripts/cine/cine_helmet.gd`. Set to false, Soi wears his helmet in the briefing and the loading scene opens on the gunship as it did.
- **The parked gunship stands on her landing legs.** In the loading scene on the ground she now has the same skids under her as in the camp briefing, so she doesn't change between the two. They fold up under her belly as she lifts. The second gunship in Soi's story has them too.
- For other code: `CineHelmet.cut_in(shot, who, at, real, unseen)` puts the move into any scene at a moment of your choosing and makes the scene that much longer; `CineHelmet.at_hip(rig)` hangs a man's helmet at his belt and `back_on(rig, hip)` puts it back on him. In a story at the camp: `[do bare ID]`. The loading scene takes `helmet = true`.

## v0.190 (Dec 28): Small things in the story scenes
- A long line's text box no longer flashes up as tall as the screen when somebody starts to talk.
- On the wrecked bridges nobody repairs a desk from inside its chair any more.
- **Hunker's story, the last scene:** Minks no longer walks through the fallen beam, and Rook has room to pass him on the way out.

## v0.189 (Dec 28): Putting the helmet on, through his own eyes
Casper, with a recording: "Attached is an animation of a first person POV, putting on a clone helmet, if we can perfectly recreate this it could be a good animation at our disposal."

- **A new shot, `helmet_on`: you see it the way he does.** Two gloved hands bring the helmet up from below with its back to you, tip its crown away until you look into it, and bring it on over your eyes. The picture goes dark as it seals, with the click and hiss from the shuttle scene. `helmet_off` is the same move backwards: out of the dark, the helmet goes away and down. Each takes 1.75 seconds.
- **Matched to the recording moment by moment.** I can't watch a video, so it was matched against the recording's stills, twelve of them an eighth of a second apart: where the helmet is, how big it is, how far it's tipped. The outline of my picture was drawn over each still until the two agreed.
- **It's the man's own helmet and his own arms.** Whoever you name is the one putting it on: his paint, his rangefinder or visor, his forearm plates.
- **A helmet has an inside now.** The model's helmet was closed off just inside the neck. In this shot it's hollow, with a dark lining: three rings round it, ribs between the first two and a pad in the crown, as in the recording. The lining is fitted to each helmet's own shell, so it never shows through from outside.
- **His hands lie on it.** Each finger is laid on the helmet's side joint by joint, measured against the helmet's own surface. No finger sinks into it and none hovers. His elbows come out as it goes on.
- A torn edge where the glove meets the forearm plate only showed this near. It's mended for this shot.
- What's different from the recording: our helmet has no fin and no dark lip round its opening, so those aren't there. The recording has no sound, so when the click comes is my pick.
- It isn't in any scene yet. In a story: `[cine helmet_on]` and `[cine helmet_off]`, with `who` (the man), `back` (the colour behind him) and `free` (the shot leaves the camera alone, to watch him from outside).
- For other code: `CineHelmet` in `scripts/cine/cine_helmet.gd`; the move is the table `WAY`. `TrooperRig` has two new helpers: `curl_finger` (one finger, or one joint of it, by itself) and `finger_skin` (where a finger's skin really is, read off the mesh).

## v0.188 (Dec 28): Christophsis, your own body in the cockpit
Casper: "Id also like to be able to see my own legs in person". The cockpit was the one place that still didn't have them.

- **In the shuttle's second seat you have a body:** look down and there are your legs, your boots on the pedals and your hands on the stick, on the way in through the blockade, on the flight home and on the last stretch to the Mixoo-1. Your hands move with the stick when the two of you fly her.
- When the camera is behind the seats you sit in yours like a person. You used to stand in it up to your belt.
- In Ferris Odom's flat your two men take turns at the chair with their cloaks. They brushed through each other on the way there and back.
- On the crystal fields your man stands a step further from the crate as he lays his rifle on it. His boot was in it.

## v0.187 (Dec 28): Christophsis, joints and boots
Casper: "let's check all these animations to see if they're smooth, bones and joints bend right and everything looks good". All seventeen scenes of the chapter went through the movement checker, frame by frame, and this is what it found.

- **Arms go the short way.** After a call on the wrist, or when a man lets go of a rail or a rifle, his arm could swing round the wrong side of him or flip over halfway. It goes back the way it came now. This is for every live scene and for battles too.
- Carrying the wounded man over the crystals, his wrist turned half a circle in one frame. Fixed.
- **Under their cloaks your men walk with free hands.** They used the walk of a man with his rifle up, and their boots slid half a metre with every step.
- **The man who pulls you back into hiding walks there with you**, backwards, his face to you. He used to glide. Looking about while he does it no longer swings him round you.
- When the lift's doors are prised open the second man leaves his rifle in its corner until his hands are free.
- The page that asks if you want to try a fight again looks like the rest of the game.

## v0.186 (Dec 28): The story scenes, put right after your playthrough
Casper's list of Dec 25, for the scenes of the story in real time. What he said is in quotes.

**The start: High Command and the lab**
- "there are clones whos feet are clipping through the floor", "Watch it everywhere": boots stand on what's really there, gratings, sills and ledges too, in the command hall, the lab, the rescue, deck nine and the outpost.
- "Need a new scientist model": a new man, in a coat, for the lab and for the one you bring home from an escort mission. The old model is gone from the game.
- "tactical droid has a gun in the interrogation scene": he hasn't, he folds his hands. The B1s with him are the red security droids.
- The rescue: the ARC doesn't go through the wall or the box, and doesn't lean back so far when he fires. Cider types on a panel of its own, and his arm reaches out to you like an arm.
- The Mixoo-1's name is painted on her hull, not floating before it. The yellow rail that ran straight across her ramp has its gap where the ramp is, and behind her hatch there's a room.
- The call from Coruscant: Minks walks to the table, he doesn't jump there, and there's no hitch when the hologram comes up (it is made while the picture is still black). Chime's hands work the table's keys. Nobody stands in anybody.
- "Needs a bit more shake when Minks does the shake animation": he shakes his head so that you can see it from across the room.

**"When i press V i want to still be able to move"**
- With the camera in the corner you walk with WASD as well: ahead is into the picture, Shift runs. Let go and the scene takes you on to where it wants you.

**The run to the pods**
- "The way the admiral is, its a dead end", "Admiral and his clones flat out magically disappear": he stands on deck nine now, a place of its own with the lift behind him and a corridor that goes round a corner to the reactor. That's where he and his men run off to.
- "when the door shuts a trooper clips through": the door waits until nobody is under it.
- "the running looks goofy on everyone": everybody runs upright and naturally. What's each man's own is small.
- Soi has his rifle when he waves you aboard, and nobody sinks into the deck when the ship takes off.

**Aboard**
- Cider goes round the arm that hangs from the medbay's ceiling. Nobody stands on air behind Minks and Vale.
- Whoever works close up at the holotable steps back from it when he turns round to you.
- "When Minks is writing in his book, his book is floating": it lies on his knee, the pen is in his fingers, and the names appear as he writes them and go as he rubs them out.
- Vale puts the box down on the table, not over it. Hunker takes his handbook back from the pilot without it going through him.
- Looker has his shot at his own mirror. In the bunk room nobody stands in the bench or in a bed.

**Anaxes**
- "can we make it so that the LAAT is on the ground and we just load up": she's parked at the camp from the start, and you walk to her. Everybody at the camp has real work: Bell carries power cells to her, Chime kneels at the generator, Halves and Cider at their own.
- A gunship that stands on the ground has skids under her now.
- The ramp leads into the ship. Hunker stands clear of the barricades.
- After the battle: the man at the wall kneels before it, not in it. The crate is pushed with both hands at the pace of his boots, and he lets go when it stands.
- The resupply shuttle has a hold: they walk in, come out with a crate and put it down. Hunker comes down the ramp when there's room on it.
- In the call from the outpost you stand on the projector, and nobody walks through the broken droid.

**The new clones**
- "make them salute a private walking by or something, and then they explain how theyve never seen our regiment": they walk past you and salute Dumpling with his two bowls. Hunker puts them right, they explain, and Minks tells them about the 77th.
- "that rule of them being Trooper until theyre introduced": it holds for them too.

**Checked:** all 58 scenes were played and measured for boots in the floor, limbs in walls and people in each other.

For other code: `LivePlace.level`, `kit_floor`, `get_ready` and `warm`, `LiveMan.carried`, `PenHand` and `HoldHand` (a pen or a book in a hand), `NamesBook`, `LaatSkids.put(ship)`, the place `camp`.

## v0.185 (Dec 28): Corporal Soi's story, Casper's own
Casper wrote Soi's whole story (Dec 26) and this is it, in place of the short one from v0.52. What he said is in quotes.

**How it begins**
- Soi has to like you first: friendship 30. Then he asks for a word at the scopes and tells you about the 212th, Aurek Company, 2 Platoon, and the four who walked down from a ridge on Umbara: himself, his old corporal **Piton**, the sniper **Drift** who lost his spotter, and **Ash** the medic.
- "it came as a bit of a shock": your first ship over **Mygeeto** gets a call. Commander Greystar and the 496th are posted there, and Soi hears that the three of them are down on the ice.
- "In the space for this planet the 496th is always there to support your efforts": two ships of theirs, the Venator *Cold Comfort* and the frigate *Last Lamp*, stand beside yours in every battle over Mygeeto. They cost you nothing, and they'll defend it when none of your ships are there.
- "the separatists fight REALLY hard to retake it": they come back for Mygeeto sooner, with more ships, again and again, for as long as they hold a world next door.

**The call**
- Win a ground mission there and a comm comes in through the command hub. Your men are still standing in the snow when Piton comes up on the projector: three men, a whole city, helmets on poles and lamps in empty houses, and the droids think it's a battalion. Soi flies in on a gunship if he wasn't with them.
- **You split your force:** two soldiers for Team A, everybody else in Team B. Two gunships stand on the ground, they're given their detonators, they climb aboard and both ships take off from the ground.

**Team A**
- **The fortress**, seen from behind like Christophsis, but quiet: two men through a walled base by night. Lamps, patrols, a hall with droids asleep in it, tanks you can rig, B1s you can switch off from behind. A meter over a droid shows what it has noticed.
- **Caught?** Then it's a ground battle to the foot of the tower.
- **The tower:** up the ladders through the clouds to the array, which hangs in the sky above them. Charges on it, a jump onto a gunship in the air, and you press the button.

**Team B**
- **The stronghold:** waves of droids from three sides with tanks up the streets. More of them if Team A was caught, fewer tanks if they rigged some.
- **The cannons:** take the Republic guns back from the droids.
- **One shot** at the command hub across the valley, aimed by you.
- The ledge afterwards: Greystar finds out how many men held his city.

**His extra mission** (only if Soi is alive)
- 2 Platoon's thirty-two identity discs are still on Umbara. Land there with Soi, Piton, Drift and Ash, pick them up at four places between droids who don't know you've come, and get everybody back to the gunship.
- When the discs come home the roll gets read. What happens on 2 Platoon's old channel after that you'll have to see.

**What it's like to play**
- Nobody dies in the chapter. Whoever goes down is wounded afterwards, and a lost fight starts again at the same part. The game saves at every part.
- All of it changes with Soi: with your team, flown in, wounded aboard, or gone.
- Rewards: experience and a line in the record for everybody in it, the 496th's channel, intel from their scouts every 8 turns.
- Old saves: whoever had finished the old story keeps the channel and can play the new one.
- Test menu (F10): SOI AND THE 496TH jumps to any part.
- Fixed on the way: "Retake cannon" in a ground battle did nothing when you pressed it.

## v0.184 (Dec 28): The new men are aboard, and the clones on the ship put right
Casper, from his playthrough: "Do the new unassigned guys show up around the ship? I cant see them", "I only want troopers to not appear if theyre doing defense on a planet or something where they actually aren't there, and they cant be used elsewhere", "The injured animation when they walk around the hub looks too goofy, they sway their arms everywhere", "When Cider carries the food trays his hands go through the tray", "Dumpling clips into cider as he stands in the corner of the barracks and he sits down into the wall, when he takes his helmet off theres also no animation" and "With the star jumps animation that they can do, in the lockers they clip into the actual lockers while doing it".

- **Everybody on your roster who is aboard walks about the ship.** The numbers from Kamino in their plain armour, whoever has a name and the regiment's paint by now, and the men of the ships that fly with you. They have places of their own, most of them in the hangar, and they work, eat, sleep, lie in the medbay and pass the time like the crew. Bodies at once besides the crew: 12.
- **You can talk to them.** Each has his own voice, walk and habits. They greet you as you go by, and what they say depends on whether they've fought yet, their class, their wounds and how the last battle went. A new man's card says "Unassigned. Battles: 1 of 2". Twelve new small talks, between new men and between a new man and one of the crew.
- **Whoever is missing is really away:** on a world's defence or patrol, or aboard a ship of yours that is somewhere else. That goes for the crew too. His records say where he is ("Patrol: Anaxes"), he can't be lent to another regiment or picked for a mission, and he's back the moment he is relieved. Nobody whom the story is waiting for is ever away.
- **The wounded walk like hurt men:** one with a hand pressed to his ribs, another careful of one leg, always the same one for the same man. Their arms stay close, and they stand that way too.
- **Cider's trays:** a hand under each, fingers along the rim. He sets them down one after the other before he talks.
- **Dumpling and Cider:** Cider sits clear of the corner, and Dumpling sits down beside him, not in him or in the wall. Dumpling and Halves put their bags down by their bunks, Dumpling takes his helmet off with both hands, and the ration bar goes from hand to hand. The same for Marker, when he gives Cider's bag back.
- **Star jumps** have a spot behind the bench, clear of the lockers on both sides.
- **Nobody walks through anybody.** Where there's room for one (a door, between two tables) one goes first and the other waits to the side of it. Two whose ways cross slow down for each other, a man lets the others by before he gets up from the table, and whoever waits for the lift stands beside its doors. In open rooms they used to dodge right even when they'd have passed on the left, straight into each other: not any more.
- After Looker and Crowe come home, the shot of the locker room shows Looker and no longer an empty wall.
- For other code: `Aboard` (`scripts/crew/aboard.gd`: who is here, `off(id)`, `where(id)`; men without a story name go by "ct_" and their uid, and `Cast.info`, `Game.cast_trooper`, `Voice` and the talk panel know those ids), `Cast.away(id)` for anybody not here, `MenLines` (what they say), `CrewPass` (who goes first). In scenes: `[do shelve ID]`, `[do settle ID bag|bar]`, `[do give ID ID]`, `[do nibble ID]`, and `[wait_cue NAME]` waits for the moment it happens.

## v0.183 (Dec 28): Christophsis again, from your playthrough
Casper's long list of Dec 25, done scene by scene. What he said is in quotes.

**The way in**
- "the fact that we are clones and droids let us along is weird": nobody lets you along any more. Your two men see the droids on the gate first, and the three of you go round behind the cargo, the tanks and the fence. Hold C or Ctrl to stay low. Walk out where the patrol can see you and a man pulls you back.
- Your men wear cloaks from the ship's locker until they're inside the flat, where they take them off.
- **1140 is a plain house in the row**, a number like the others. The end of the street is a droid barricade with five droids. Go too near and you're pulled back and told you don't want to be seen.
- Every droid on the gate holds his blaster.
- You can talk to your men and to the pilot (E), in every place where you walk.
- **Less for the computer to do:** the port took 8.8 ms a frame and takes 4.6 now, and a sixth fewer triangles. That's measured on our machine without a graphics card, so Casper's PC has the last word.

**The flat**
- Ferris Odom's room is built again: a tall window in a bronze frame, a sunken seat, a droid's workbench, holo pictures, plants under glass, lamps in the walls.
- You sit down on the seat, from where you stand. His cup goes on the table and comes back off it without passing through him or the wood. Sitting down, nobody's arms go through his body.
- There's one of each man. A second one stood up when the talk started.
- When he's shot he falls back against the wall and slides down it, and stays there.
- **You leave the flat the way the shuttle's teams do:** two men at the door, a nod, the door goes and they're out with their rifles up.

**The lift**
- Your men keep their weapons, and each has his own way to brace when it stops.
- **Droids on the roof cut their way in from above** while your pilot cuts the floor, and the clock shows the time you have left.
- The packs come up into real hands: he reaches down for each one and takes it by its frame. The pilot holds the cutting rod at both ends of his grip and moves it along the cut.
- You aren't standing at the bottom of the shaft already when he gets there, and nobody passes through a black floor on the way up.

**The pilot's way back**
- **He has a pistol and takes the main street**, and you play him: five groups of droids from the port to the house, cover to cover, right mouse to aim and left to fire. Fall and you start again at the last group. The sooner you're through, the more air the men in the lift have left. The last stretch across the court is still the sniper's.
- He carries the packs by the handle, and the hand stays on it.
- On the way to the ship he runs with you, ahead of you, and looks back. He doesn't dance on the spot.

**The flight, the crash and the 83rd**
- **No more pages on the screen.** The man beside you reads the pilot's handbook to you, each in his own way.
- The rifle is in his hands when you climb out of the wreck. The pilot sits strapped into a seat, slumped, one hand in his lap.
- **The 83rd come in their own gunship.** She finds you with her lamp, blows the dust about and lands, two men jump off and two walk up. It's their sector: one of their outposts saw a Republic ship come down and they came as fast as they could.
- They're Troopers until Creed says who they are, and **they don't know who you are either.** Your man tells them, and all four take it differently.
- Creed lays the wounded man on the ground, and your man lifts him again and carries him aboard, with arms that hold him up. Their cloaks blow in the wind there, each on its own.

**Back aboard**
- The page where you name a fallen pilot in Minks's book gets the mouse again. The scene behind it kept taking it, so you could only type and press Enter.

For other code: `LiveStage.page_over` gives the mouse to a page of yours that lies over a scene. The pistol fight is `VetMain` (`scripts/veteran/vet_main.gd`), his gun arm `VetGunMan`, the street `scripts/live/places/vet_street.gd`. `VetDashSolids.around(a, b, r)` gives a way round what stands between two points. Carrying a man: `VetFieldsCarry`. The breach: `vet_breach*.gd`. Lifting the packs: `vet_lift_arms.gd`.

## v0.182 (Dec 28): The camera goes in on a man who fires the RPS-6
Casper, from his playthrough: "Also in ground combnat when they fire the RPS-6 I want it to zoom in on them like a little cutscene"

- **A little cutscene each time a launcher is fired off a man's shoulder.** The camera comes down in front of him while he takes the RPS-6 off his back, and closes on him as he takes aim. If he's behind a wall it keeps him in the middle of the picture while he steps out. Time runs slow for a moment as the rocket leaves the tube.
- **Then a cut to where it lands.** A rocket that goes far is seen from out in the field, above the crates, so the blast and the droids it throws are all in view. A near one is seen from behind his shoulder. Then the camera goes home, and it's there as his turn ends.
- The fight's panels and his own tag and ring are away while it plays, as in a kill shot. A click or a key skips it. It's under the same switch as the kill shots, and where there's no clear spot by him the camera stays where it is.
- It plays for the rocket and for the anti-armour round, for anyone with the launcher on his back.
- For other code: `AimCam.launch(u, toward, from, fires, lands)`, called once from `PerkFx.rocket`. Where it looks from: `LAUNCH_SPOTS` (in front of him), `LAUNCH_HIT` (out in the field) and `LAUNCH_AFTER` (behind him) in `scripts/battle/aim_cam.gd`.

## v0.181 (Dec 28): Sergeant Hunker, his moustache and the ship he hates
Casper wrote Hunker's story: "SGT Hunker talks about his days the more you get to know him and eventually says the name of the venator which had burnt his hair, he was in the side cannons area when the venator was struck and the cannons went ablaze". It takes the place of the short Emberwake story of v0.52.

- **Five new talks in the cockpit**, one after the other as he gets to trust you: the handlebar, number four gun, the bombing run, the cursed ship and, at the very end, port side.
- **The gun deck, years ago:** Corporal Hunker, twelve men, one very big cannon and an inspection he doesn't take seriously. Then the shields go out. The deck burns, the fuel cells roll for the fire, he goes back in to stop them and comes out with a man he drags by his armour. You see him without his helmet, before and after. It's a new place, built in 3D: the guns and the hull port, the cell rack, the corridor outside.
- **The broadcast** opens over Umbara, on the 38th's own radio, with the shot of her from v0.176: they ask her to come alongside. With the long-range array up, the all-station channel is on in the war room while Hunker talks to Chime and Vale. The Separatists have her, and she waves at Republic ships before she fires. He wants to shoot, Commander Minks wants her back, and Hunker talks himself round.
- **Finding her** takes three steps now, all in the Core: a freighter captain on **Carida** who waved back (any ship of yours), a **droid relay on Chandrila** that feeds her the codes (a detachment lands: three generators, and if they get a call out she'll be warned), and **Kuat**, where she waits in the repair queue between two Venators that belong there.
- **Which one is she?** The yards test the shields of all three, and only Hunker's fault is on the port side. Pick the right one and she starts the battle with that side open. Pick the wrong one and she fires first.
- **The battle of Kuat:** her port shields go out every now and then, for a few seconds, and whatever hits her then goes in deep. She's never destroyed. If you lose she's still in the queue, with the damage you did.
- **Aboard:** Captain Teske to catch, as before. Then Hunker goes to look at the gun deck again, and at a panel nobody has opened since the yards closed it.
- **She joins the 77th Expeditionary Fleet** badly damaged and still blinking. Hunker mends her shields in 15 turns, and after that they're 25% better than any Venator's.
- **Text boxes** keep clear of everybody's whole helmet in every scene. When they stand shoulder to shoulder, a box hangs under the speaker's chin.
- An older save: if you were still looking for her, the story starts at Hunker's talks. If she's adrift or yours already, that stands, he tells you his side of it all the same, and he mends her.
- The dev menu has a section for all of it: his next talk, each scene, the relay, the battle.
- For other code: `scripts/emberwake.gd` (the steps are listed at the top), `scripts/live/places/gun_deck.gd`, `scripts/live/handlebar.gd` (the moustache, and a burnt face), `scripts/live/live_drag.gd` (one man drags another), `scripts/live/ship_yards.gd` and `scripts/live/ship_toll.gd`. Lines about her can wait for `fire`, `named`, `unfound`, `hunting`, `ember` and `mended` (`SoFar`).

## v0.180 (Dec 28): The gunship waits on the sand at the camp
Casper, from his playthrough, about the first mission on Anaxes: "The soldiers also then walk off and then we cut to being on board with an LAAT? For the starting mission here can we make it so that the LAAT is on the ground and we just load up and do the cutscene from there?"

- **The first mission leaves from the camp.** When the talk at the canyon camp ends you see the gunship standing on the sand beside the camp, under the Mixoo-1. Cpl. Soi waves the rescue team aboard and runs in after them, she lifts out of her own dust and climbs away down the canyon. Then the ride and the fight, as before.
- You are not put aboard the ship in between any more. There was nothing to choose there: the rescue team is the only team you have at that point. Your first walk round the Mixoo-1 comes after the fight now.
- If the fight is lost, or you load a save from that point, you are aboard the Mixoo-1 and go by the hangar, as before. With the cutscenes turned off it is also as before.
- It is the hangar's loading scene moved out of doors: the same men, the same run, the same leap. New for the ground: a first wide view of her standing there, dust from under her as her engines start, boots on sand, the canyon's wind, and a climb into the sky.
- **It works on any world, with more gunships beside her**, for the stories to come ("it plays the take off animation but this time its from ground to sky instead of hangar to sky"): `[cine ground_embark outside=mygeeto also=2]` stands her on that world's own ground under its own sky.
- **Both of the gunship's engines start together.** One of the two burned at full power all through the loading scene, in the hangar too. It was never in the picture from where the camera stood.
- For other code: `CineHangar.embark` takes `ground` ("canyon" or a world), `also` and `hour`; `CineHangar.field` builds the outdoor stage, `CineHangar.Open` the open ground of a world, and `scripts/cine/cine_camp.gd` is the story's canyon camp with a patch of sand levelled for her (a subclass: `scripts/live/places/canyon.gd` is not changed). In the game: `main._camp_go()` after the sabotage story, and `main._embark(..., on_ground)`.

## v0.179 (Dec 28): The 83rd have a gunship of their own
Casper: "Make the 83rd come in on a modified/painted LAAT."

- **Miasma Company's LAAT/i**: charcoal with acid green on the cockpit, the engines and the wings, teeth on the nose like the ones on their helmets, a canary in a gas mask under the cockpit, warning bars round the doors and on the wingtips, 83 over the doors and MIASMA on the engines. The belly looks as if she had been set down in the stuff, the way Litmus's boots do.
- **What they built onto her:** a tank and a spray bar under each wing, two big filters on the roof (the drums off a gas mask), hoses along the wings, wash pipes over the doors for whoever comes back aboard, and a mast that tastes the air, with cups that turn in the wind.
- She does all that a gunship does: doors, straps, lamp, men and engines are as they were.
- For other code: `LaatSkins.miasma(ship)` on a ship from `CineLaat.gunship()`, before anybody sees it. The scene she comes in on is the veteran chapter's.

## v0.178 (Dec 28): One strap for the riders, PTE Flamsley, and cloaks that blow in the wind
Casper on the 83rd's BARC: "The BARC only needs the strap that goes across, make sure they dont clip over each others things as well", on Bell: "having the strap that goes across and the one that holds the RPS doesn't make sense, just give him the vertical strap that holds the RPS-6", and on the cloaks: "Every few seconds the cloaks they are wearing bob at the same time, and none of them are blowing in the wind."

- **BARC troopers wear only the strap that goes across**, in every regiment and at every rank. If you want the bandolier on one of them too, it's still in his locker.
- **Bell wears only the bandolier** his RPS-6 hangs on. Whisk from the 50th carries one the same way, so he goes without the other strap too.
- **The radio backpack's straps lie on top** of whatever is on a man's chest, instead of through it. There's a fit for the strap across, for the bandolier, for both, and for a pauldron.
- Older saves are put right the first time you load them. What you bought stays in the lockers.
- **PTE Flamsley** joins Miasma Company, painted from Casper's drawing: fangs under his eyes, two bars on his shoulder, the hazard sign across his chest and green splashed up his arms and knees. The scar over his eye is cut down to the metal like Cpl Soi's. He comes aboard with the others in the dev menu ("Miasma Company aboard").
- **The 83rd's cloaks blow in the wind.** Gusts and lulls come over the ground, so men who stand apart get them one after another, and round each man the air swirls in its own way. No two cloaks move the same.
- For other code: `PonchoCloth.set_wind(node, wind)` sets the air round everybody under a node, in metres a second. 1.5 stirs the edges, 3 lifts them, 5 throws the cloth about.

## v0.177.3 (Dec 28): Your legs aboard the Mixoo-1
- Look down on your walks through the ship and you see yourself there too, in every room, in that room's light. At the consoles, the holotable and the mess table you stay out of the picture.
- Your shadow has a head.
- For other code: `HubBody` (`scripts/live/hub_body.gd`), ticked by the command room after the walk.

## v0.177.1 (Dec 28): The new flashbacks and the opening load again
- For ten minutes after v0.175 the game's opening and the new flashback scenes didn't load: two pieces of work used the same word for two things. They play through again.

## v0.177 (Dec 28): Life in cover, idle fire and better maps
Casper: "When droids take cover they just stare at the rock theyre looking at, bit awkward", "The heads of all the troopers staring toward the enemy as they take cover looks a little awkward, can we have some looking forward, some looking at the enemy, and some idle fire that happens between the troopers and droids", "very occasionally one checks their rifle" and "I feel like the maps need a bit of rework to look a little better".

- **Droids in cover** stand with a shoulder to their rock, rifle along it, near the edge they shoot from. They used to have their noses against it.
- **Everybody looks about.** Each man and droid makes up his own mind: one of the enemy, round the edge of his cover, straight ahead, out to a side, a mate (who may look back), his rifle. The more of them watch the enemy already, the less the next one does. Nobody looks into the rock he's behind. Shots, hits and orders turn heads.
- **Idle fire:** while you think, somebody leans out now and then, fires one to three shots and ducks back, and sometimes he gets an answer. Damage: none. The longer you take, the rarer it gets, and it stops the moment you give an order. Snipers, the clone you have selected and droids who don't know of you stay out of it. Works aboard ships too.
- **Passing the time:** every 9 to 24 seconds one of them does something: a trooper checks his rifle or taps his comlink, a droid nods, shakes its head, looks round or mumbles something to the next one.
- **The ground of all twelve worlds:** two tones instead of one flat colour, sand and snow gathered at the foot of rocks, walls and crates, and a soft dark edge where they stand, so nothing floats any more. New craters, burns and tread marks. Mustafar, Christophsis, Umbara, Kamino and Coruscant have other ground.
- **Rocks belong to their world:** scanned boulders take the colour of the cliffs behind them, with dust at the foot and sand, snow or moss on top. Broken stone lies round them. (v0.177.2: the dust ran down the big ones in streaks, like wood. v0.178.1: puddles at night hold a little sky, they looked like holes.)
- **Crystals** on Christophsis and Mygeeto are dark and clear with light along their edges, no longer pale blue plastic. Felucia's pitchers lean and have mossy feet. Kamino's green tubes are cloning tanks with pale blue water.
- **Light:** Christophsis, Umbara, Mustafar and Kashyyyk were so dark that droids got lost in them. You can see who stands where now, and night is still night.
- Gone: the empty white boxes that stood about as cover, crates that were black or open at one end.
- For other code: `Gaze` (what he looks at, `stir()` turns his head), `Lull` (idle fire and pastimes, `Lull.on`), `ClipMix`, `GroundFeet` (where things meet the ground), `Terrain.SHADES` and `MapLand.RUBBLE` per world.

## v0.176 (Dec 28): You shut the shuttle's hatch for Christophsis, and the Emberwake is in the picture
Casper, from his playthrough: "When scenes load we see a black screen with some dialogue and i think its hunker talking about his hair, can we have proper loading screens? The cutscenes I made are supposed to be that, also where is the cutscene or at least parts of it such as just using the bit where the commanding officer, you in this case, closes the door to the Nu shuttle with the two other troopers in there when you go for the christophsis mission?"

- **Leaving for Christophsis has its cutscene.** When the flour story ends you see the attack shuttle in the hangar with her ramp down and your two men already aboard, holding on. You walk up the ramp, they turn their heads as you come in, you press the button and the hatch folds shut behind you. Then the pilot, your hand on the handle, the bay, and she lifts and leaves. After that the way there begins as before.
- It is the boarding scene's own second half, so it looks and sounds like it. There is no alarm this time: the hangar is lit as on a quiet day, no red lamps and no klaxon. You wear your own hood and mask, so the helmet close-up is left out, and nobody takes a carbine off the wall.
- The pilot at the controls is the chapter's own pilot.
- A save from the middle of the chapter goes straight on, with no cutscene.
- **The "black screen" with Hunker's hair was not a loading screen.** It was the picture for his memory of the Emberwake in "News of the Emberwake": a small unlit ship in empty space, which looked like nothing at all behind the text. Now the Emberwake hangs close ahead of you, lit, and when the story reaches the moment she fires, her turbolasers open up on you: blue bolts past the camera, hits around you, the picture shakes.
- Not one word of the story is changed. Only its picture.
- For other code: `CineShuttle.embark` takes `aboard` (the men are in her already), `alarm` (false: a quiet hangar) and `pilot` (a look); `main._set_off()` plays it and then calls `_run_chapter()`, which is as it was; `main._shuttle_leaves(men, pilot_look, where, then)` is there for any other departure. The new story shot is `[cine hail ship=venator]` (`CineShots.hail`). A shot can now be told what the story does: `[flash]` calls `CineShot.cue("flash")`, and the shot reads `cues`.

## v0.175 (Dec 28): You have legs, and the Christophsis screens look like the rest of the game
The second part of Casper's notes on the chapter.

- **Look down and you're there.** In every first-person scene you see your own body: legs that walk as you walk, turn with you, and sit when you sit.
- **The screens on Christophsis are redone** in the game's blue glass: the objective, the filters (a leaning pane with everybody's head and ten lamps each) and the sniper (a round sight that closes). Two new icons, a filter and a cutter.
- **Both men have to reach the lift.** If either goes down on the top floor, that fight starts again from its beginning. They can take more than an ordinary trooper there, so it isn't thrown away by one bad burst.
- You wear in that fight what you wear in the scenes around it.
- Ready for the rest of the chapter: men you walk with can be spoken to (E), you can crouch (C, or hold Ctrl), and a trooper can take you by the shoulder and pull you back.
- For other code: `scripts/live/live_body.gd` (your own body in any first-person walk), `scripts/live/live_talk.gd` (`[chat ID line | line]`, `[sneak on]`, `[pull ID MARK line]`), and `VetHud.clock(what, seconds)`.

## v0.174 (Dec 28): Menus, rules and crew notes from Casper's playthrough
The part of Casper's list of Dec 25 about menus, rules and the crew. His words are with each of them.

- **Hunker talks you through a ship** ("SGT Hunker should talk you through upgrading ships and stuff at one point"). Once Anaxes is free and there's money for a fitting, he has something new to say ("Ship upgrades"). **Show me** opens the Mixoo-1's own screen with him on the comm: the three fittings, buying one, the padlock on the next level and Pte. Vale's desk, repairs, and her name. A light goes round whatever he means, and each line goes when you've done it. "Not right now": he asks again three turns later. After that you can ask him for it any time.
- **The people in your flashbacks look like people** ("The people in your flashbacks look very AI generated"). The street and the Senate steps are full of the same people as Christophsis now: real faces, coats, robes and hoods, umbrellas and boards in their hands, and each of them moves in his own way. The man you push falls and stays down.
- **The scene where Vale reads the code** ("our screen is glitched in space or something") opens from outside: your shuttle, going in under the row of Separatist ships. Then over your men's shoulders, then through your own eyes from the second seat. You used to look from the height of your belt at the back of the dashboard.
- **Dumpling comes running** ("PTE Dumpling talks when you talk to the mess droid even if hes not in the mess"). If he's somewhere else when Stew brings him up, he runs in, says he didn't know the food was ready, and stays for the talk. Too far away: Stew talks without him. The same goes for Starrs.
- **A pauldron takes a sergeant** ("Why can i buy a pauldron for any trooper below SGT"), and so does the ammo pouch that hangs from it. A corporal who already has one keeps it in his locker until he's promoted. The story crew keep what they're known by.
- **6 clones in 3 turns** is what Kamino sends ("Lets put a limit on how many clones you can order per like 3 turns"). The order page shows how many are left and when there are more.
- **Friendship first** ("there needs to be a friendship level minimum before we can start seeing the troopers stories"): 20 before a trooper tells you his story, 30 before Soi's own mission. The crew's records show how far you are and what helps.
- **Cpl. Soi is infantry**, in his record, on his card, in what he says and in older saves.
- **The 100th Clone Company** is only that: nobody calls it Zero Company any more. The credits say where its paint comes from.
- **"A child on Anaxes drew the eye..." is heard once.** So is every other rumour: there are twelve now, at least three turns apart.
- **The ARC in the class menu** stands in the middle with his legs under him.
- **The Commando page shows an unassigned commando**, in Casper's own blank model.
- **Your squad's health in a fight:** someone who healed himself (Bell) showed up on the left with no health at all. He shows what he has.
- For other code: `ShipLesson` (`scripts/ship_lesson.gd`), `FolkCrowd` (`scripts/live/folk_crowd.gd`: a street full of VetFolk's people drawn in a few calls), `CrewDash` (`scripts/crew/crew_dash.gd`) with "!run id" in a talk, `Cast.close_enough(id, need)`, `GearShop.BY_RANK`, `Kamino.orders_left()`, and `TrooperRig.on_show` for a man who only stands there to be looked at.

## v0.173 (Dec 28): The rocket man gets his whole swap, and the ARC runs with his pistols up
Casper on the boarding clips: "Shuttle and laat boarding animations are really good, happy with them just one change, the guy picking the RPS-6 off the wall, we made an animation where he puts it behind his back and grabs his DC-15S, can we make it so that animation is complete before we go to the next scene so its not a waste?" And from his playthrough: "When dismounting the Nu class shuttle, the arc trooper does the run as if he was holding a dc-15s, make sure the z6 doesn't do this too."

- **The whole swap is in the picture.** The man with the RPS-6 was the last at the board, and we cut to the ramp 1.6 seconds before he had finished. He's the first at it now, right in front of the camera: he takes the launcher down, swings it round onto his back, looks over his shoulder at it and reaches for his DC-15S. The close-up is his carbine coming off its pegs, and we go to the ramp as he turns away.
- The others come in behind him, take their carbines and go, so the board is never empty. He still goes up the ramp last of the four. The scene is 0.65 seconds longer with a launcher in the team.
- **Two launchers in one team** never stand side by side, because the tube comes round at arm's length. Whoever stands between them comes last.
- **Off the Nu shuttle, an ARC** comes down the ramp with both DC-17s up beside his helmet, in the run he has in a fight. He used to run with his pistols holstered and his hands where a carbine would be.
- **The man with the Z-6** carried the cannon at his hip already. He doesn't sprint with it any more, and he's a little slower than the others.
- A team without a launcher boards exactly as before.
- For other code: `SWAP_LATE`, `SWAP_CLOSE`, `SWAP_FOV`, `SWAP_SLOTS` and `SWAP_CLEAR` at the top of `scripts/cine/cine_shuttle.gd`, and `L_RUN_AS` by the landing.

## v0.172.2 (Dec 27): Christophsis can be finished
The first part of Casper's notes on the chapter: the things that stopped him.

- **No more endless loop.** Whoever skipped ahead with the dev menu while the story stood at the street was sent back to the landing pad at the end, for ever. The story goes on from the part you skipped to now, and a save that is already in that loop gets out by itself the next time you finish.
- **The name page takes clicks.** The story lay over it and swallowed every one, so nothing happened when Minks asked for a name.
- **1140 lets you in.** The way in only opened when you looked straight at the number. Walking up to the house is enough now.
- **Your two men don't stand in each other** any more. Each has his own place behind you, half a step further back, and when you walk at one of them he steps aside, so nobody can shut you in a corner.
- In Ferris Odom's flat you now really sit down in the good chair by the window: from where you stood, down into it, in one movement. Before, your view stayed behind the chair and Odom walked out of the picture with nobody turning a head.
- If you don't touch the mouse, your eyes go to the city, then to Odom, and stay with him when he fetches the tin and holds the paper up.
- In the shuttle's cockpit, on the way there and on the way home, your eyes sat a third of a metre too low. They're at the height of a man in that seat now.
- For other code: `[view seat MARK sit]` is a view that sits down from where you stand.

## v0.172.1 (Dec 27): Boots on the ground, both hands on the rifle, and what you wear
Casper: "let's check all these animations to see if they're smooth, bones and joints bend right and everything looks good".

- **You have a look of your own:** a hood, half a mask and a visor with a faint blue light in it, with leather and plate over the flight suit. Casper picked it out of four.
- **A rifle stays in both hands.** A man who shifts his weight or looks around used to leave his rifle where it was, so it hung in the air beside him. It goes with his shoulders and his back now, and his other hand stays on it.
- **Boots follow the floor.** Each one finds its own height and tilt, on the convoy ship's ramp, a step, the war room's dais and the edges of the Bastion's gratings. On the ramp they hung up to a hand's width over it, or went into it.
- **First and last steps:** as a man sets off he picks his boot up instead of dragging it, and as he stops the boot that's still in the air is set down where he'll be standing. Both used to slide 15 to 30 centimetres.
- **Runners' boots** stay where they land and leave when the run says so, each run by its own footfalls.
- **On his way up a step or down one** a man rises and sinks smoothly, without a jolt in his hips.
- **While the alarm goes** nobody stands with his feet wide apart like somebody frozen in the middle of a run.
- For other code: `CrewBody.floor_at` (how high the floor is at a place), `lands` and `runs_on` (when the boots of a clip are down), and `LiveMan.seated` for a man whose boots don't have to reach the deck.

## v0.172 (Dec 24): The veteran and the elevator
The next chapter of the main story, as a script Casper read first ("Script seems fine so far, lets get started with it then, rewire the whole story to be based around it") and then built to play.

- **The story from here:** an old man by a shuttle queue reads the notice with the logo on it and asks one question: "What was it stamped on?" Ferris Odom, 71, once a customs lieutenant, has a piece of paper in a tin at home, at 1140 Prism Court on Christophsis, behind a blockade. You go to him, with a pilot of your own and two men, and none of the crew who have work to do aboard. Two of the three don't come home. Half a stamp on that paper gives you a name: General Renn, who runs one prison on Umbara.
- **You need a pilot first.** The mission can't start until you have trained one of the unassigned men from Kamino. If you haven't named him by then, you have to name him or roll for one.
- **Who you can bring:** anybody who isn't needed aboard. Halves, Dumpling, Bell or men from Kamino. The two you pick talk like themselves, and the scene in the lift is written for who they are to each other.
- **Eighteen scenes** that play out in front of you: the call over the holotable, the hangar, three days of dumplings, the blockade, a street in the evening, the good chair, the lift, the shaft under it, the crystal fields, page forty-one, the names in ink, and the box Vale never got through.
- **Six things to play:** getting low across a flat with a sniper outside, holding the top floor in a turn-based fight, running for the lift as the pilot, coming up behind him from pillar to pillar, flying out under fire, and naming a man.
- **One breathing pack too few.** Gas gets through the helmets, and there is one pack for two men. You pick who wears it, or you say neither and one of them decides.
- **What stays:** the ones you lose are on the memorial, the pilot with the words you picked. A bunk is empty, his mates talk about him, and what Halves and Dumpling were to each other changes if one of them is gone. Eight turns later the escape pods begin, and the welcome home knows who is still there.
- **The evening after** is one of seven, for the man who came back: Dumpling breaks a ration bar in half and looks at the halves, Halves finishes his letter, Bell mends a lift that wasn't broken. Hunker finds a question mark in the margin of his handbook, and answers it.
- **Long distance goes through the helmet:** two fingers at the ear while a man talks on the comms, and a button on the wrist when he changes channel or cuts it.
- **Vale's box:** Vale carried a box of papers off the Bastion the day you were found. You hear about it long before it matters.
- **The city:** 139 pieces of furniture and street things, landspeeders, a dumpling cart, crystals as high as houses, and townspeople going home from work. Ferris Odom and everybody on the street have real faces: they blink, and their mouths move when they talk.
- **Every movement measured:** a checker goes through each scene and playable part 60 times a second and looks for elbows and knees that bend the wrong way, boots that slide or sink, hands inside a body, anybody who jumps from one pose to the next or stands like a statue. What it found was fixed, scene by scene.
- **In every fight in the game:** a man's head and his boots no longer flip round for one frame when he turns or drops.
- **On a slow computer** the lift and the shaft don't go black any more (at 10 pictures a second two springs shook themselves to pieces), and a busy street finds its paths eight times as fast.
- Christophsis can't be flown to or attacked until this chapter is over. The 38th's fight there is gone from the story: they're on Umbara, and you'll meet them there.
- For other code: `scripts/veteran/` (`Veteran` = where the story stands, `VetRun` = its parts in a row, `VetMen` and `VetLines` = who says what), `story/veteran/`, `scripts/live/places/vet_*.gd`, `scripts/battle/vet_landing.gd` for the fight. `SoFar` knows "lift" and "renn". The dev menu can start any part by itself, and nobody dies in a try-out.

## v0.171.3 (Dec 24): A second look at the new scenes
Somebody who hadn't written them read all 35 against the old script. Every line anybody says is still there; 34 smaller and bigger faults came out.

- **A new campaign's first shot** was behind a black curtain. You see the convoy ship's hold now.
- **The pause menu and Help stop a scene.** It used to go on behind them. The Sync row isn't in the menu during a scene.
- **On the holocall** the text hangs over the hologram's head. In first person you look at whoever is calling, and the holograms look at you, not at the camera in the corner.
- **People look at a man,** not at the spot he's meant to stand on. Nobody turns to one who has fallen or left, and a man who's told to turn while he's walking still gets where he was going.
- **The Bastion:** the alarm goes in her hangar too, the bulkhead can't come down with you on the wrong side of it, and you watch the pods from the room, not from where you'd be standing.
- **The outpost, once won,** stays won if you save there and come back.
- **Salutes in the canyon** wait until the new men have stopped walking.
- **Runs without a twitch:** in some of them a man's toes flicked up, and one had a rifle arm that shook. All 42 are even now.
- **A man who bends over laughing, or ducks on the run,** bends with his whole back. His back was held straight while his head went on down, so his neck broke. He doesn't shake his head as wildly either.
- **In first person you turn to whoever talks to you,** also from the medbay table. Before, you could keep staring at a spot from the scene before.
- **After the scan you stand at the holotable** straight away. For the first seconds you lay on the deck beside it.
- **Boots come down in their own time** when a run ends, and a knee only bends the way a knee does. As a man started to run, his could fold out sideways for a moment.
- **On the comms** a man's elbow bends the right way as he holds two fingers to his helmet. Changing channel or cutting the comms, he keeps his wrist straight, his elbow is low, and his finger is on the button.
- **Nobody's head turns further than a neck goes.** A man with his rifle at the ready has his chest half away already.
- **Three new sounds in the droids' lab:** the scanner's arms, its sweep, and a hum of the hull that dies as they cut the power.
- For other code: `[wait_for x]` brings a walk that x is still to set off on forward, `[put]` and `[gone]` drop what he was told to do later, `[fade out]` clears what is still waiting, `[after 1 shake 0.5]` works, and a command that `[after]` can't do says so in the log. `tools/smooth_clips.gd -c` puts the keys of a clip at even distances. `tools/lab_sfx.py` makes the lab's sounds.

## v0.171.2 (Dec 24): Text boxes keep off faces
- **A text box looks for a free spot:** over the man's head, beside it when the camera is close, or along the edge of the picture when he is out of it. Long lines used to hang in front of the other men's faces, or his own.
- A new text box doesn't flash up in the corner for a moment before it gets to whoever is talking.
- Two boxes are never on top of each other while one fades.

## v0.171.1 (Dec 24): Nobody stands about while the Bastion burns
Found while filming the new scenes.

- **While an alarm goes, everybody stands ready:** arms free, looking about them. Some had their hands on their hips in the burning corridor.
- **Marker going back for Cider's bag** has a shot of its own. The others really do keep walking when he says so, and he runs back down an empty corridor.
- **No two men side by side** with their hands on their belt or hips.
- Cider doesn't stand in front of you any more in the medbay talks, and his helmet isn't in the shot of the landing pad at the outpost.

## v0.171 (Dec 24): The story plays out in real time
Casper: "for the cutscenes at the start what if instead of a visual novel style thing we had the scenes play out in real time with text above their heads, and we're watching from either first person or a locked camera in the corner of the room that follows the characters room to room, like the old style games ... rewire the whole story to be based around it".

- **The whole story is real scenes now,** all 35 of them. People walk in, turn to who's talking, lean, sit, work and leave, and their words hang over their heads. What they say is what they said before.
- **A camera in the corner of the room** cuts to the next one as you walk from room to room, and closer in for the lines that matter. **V** changes to first person, and there you can walk about yourself.
- **Places you can walk through:** the Republic lab and the stasis room, the convoy ship's hold, the Bastion (her corridors, her hangar and the escape pods), a Venator's bridge, the outpost on Anaxes and its comms room, the canyon, two streets on Coruscant for your memories, and the whole Mixoo-1: war room, corridor, bunks, lockers, medbay, mess, cockpit, brig and hangar.
- **Leaving the Bastion** is one run from her medbay to the pods, with men, sparks and fire on the way.
- **Vale carries a box of papers off the Bastion,** and you see what's in it aboard the Mixoo-1.
- **Nobody runs the same** (Casper: "make sure they're not all running the same"): 21 runs off real people, one for each of the crew, with his own arms, back and boots on top. Dumpling lumbers, Rook keeps low, Vale's is a quick walk that got out of hand.
- **Far away means comms** (Casper: "make sure they're using the comms in their helmet like the commanding officer does leaving the Nu shuttle cutscene"): two fingers to the helmet while he talks, and the buttons on his wrist from the gunship when he changes channel or cuts it.
- **High Command, the regiments and the men on Utapau** stand on the holotable in blue while the crew is round it.
- **The Admiral's men** are troopers with blasters, on the hunt.
- **The chip:** when your head hurts, you see everything twice for a moment.
- **Knees** can't snap straight or bend sideways any more when a man changes from one move to another. This goes for the crew aboard too. Small jumps in the recorded moves are evened out.
- Checked: every scene from start to end with every answer (55 runs), a whole campaign from the Bastion on with a save at each step, seven old saves, a tracker campaign, the ship's rooms, and every joint of everybody frame by frame in the scenes.
- For other code: `scripts/live/live_stage.gd` lists the commands, a place is one file in `scripts/live/places/`. `{flag}` in a line, an answer or a command is that story flag's value. The drawn way still works for a script without a `[place]`. New clips in `assets/anims/run.res` (`tools/bake_free.gd`), and `tools/smooth_clips.gd` evens out a clip.

## v0.170 (Dec 24): Both pistols up, always
Casper on the v0.168 clip: "Nice can we make it a tad bouncier near the top of his arms too and can we make it so that's the default hold position / rest position for dual dc17 users".

- **Bouncier shoulders:** an ARC's shoulders ride up and down as his boots land, about 4 cm on the run, and his elbows swing with his legs. Before, his shoulders didn't move against his chest at all.
- **Both DC-17s upright is how he holds them now,** either side of his helmet: standing, walking, running, crouched and against a wall. This goes for everyone with two.
- **Not a statue:** when he stands about, each hand moves a little by itself every few seconds.
- After a shot the pistols go straight back up beside his helmet. When he throws a grenade he puts the right one away first, and when he points at something he does it with the left one in his hand.
- On overwatch behind low cover he brings both up, turns, and only then aims. Before, they went through the rock as he turned.
- **The shuttle landing:** ARCs knelt in the hangar with empty hands. Now they draw as they go down on a knee and keep both pistols up when they move on.
- Checked: standing, walking, running, crouched, in cover, firing, a grenade, the spin, in and out of the holsters, the gunship and the shuttle landing, frame by frame; 81 gun checks, 254 perk checks, the boarding and the first mission from the hangar to the fight, every script loads.
- For other code: new words for a hold in `Guns.HOLDS`: `hop` (his shoulders bounce), `pump` (his elbows swing) and `eases` (his hands shift when he stands about). "hip" is the hold two pistols pass through on their way into the holsters and out. The "step" hold of v0.168 is gone. `TrooperRig.points` is true while he points with a pistol in his hand.

## v0.169 (Dec 24): Soi turns in the air and lands facing his men
Casper's notes on the v0.163 clips: "Sois hand movements finally look good!", "His jump is a little high and at around 0:10 his hips and body all contorts and look a bit weird", "as the officer is ponting the troopers as they enter, at around 0:09-0:10 his head snaps back and looks unnatural, not sure what that is".

- **Soi's leap into the gunship:** he used to land running forward on one leg, and then had to come round 116 degrees and a step to his left on the spot. No recorded turn does that. His hips tipped 26 degrees, one leg hung in the air, and his boots stayed pointing the way he came in while his body went round. Now he comes round in the air and lands on both feet facing his men. He goes down into his knees, comes up with his back straight, and steps out into his stance at his strap.
- **What it is made of:** his own run-in and take-off, joined in the middle of the flight to a recording of a man who jumps a metre forward and a quarter turn to his left (CMU 91_51). The landing and the rise are that man's. His rifle stays in both hands until he is down.
- **Lower:** his hips top out 3 cm over where they stand. It was 12 cm. His knees come up under him over her sill and his boots go down for her floor at the last.
- **His boots turn with him:** a boot held to the floor now swivels when its recording swivels it. Before, a held boot kept the way it lay when it came down.
- **The shuttle officer's head:** his eyes went from one man to the next in a single frame, 30 degrees at once, and from the last man to a spot out on the deck. They go over in about half a second now, and stay on the last man as he sets off after him.
- Checked: every frame of the leap from outside and from the scene's own camera; hips, boots and head measured; the boarding and muster tests.
- For other code: `board/leap_in` and `board/land_in` (`leap_in`, `land_in` in `tools/bake_moves.gd`); `WAYS_IN["leap_in"]` with `flight` in `scripts/cine/cine_hangar.gd` (what the clip is off his place by is put in while he is off the ground); `CineSteps.Feet.turns`; a stretch's `up` tells a boot it is stepping (the clip's note "steps"); `CineShuttle.WATCH_OVER` and `WATCH_ON`.

## v0.168 (Dec 24): The ARC runs with both pistols up, like Rex
Casper on the v0.167 clips: "All looks good, except the way he runs with dual DC-17s, reference photos from the clone wars and take inspiration there, they usually hold them upright in parallel, and remember if you do this dont make them stiff!"

- **An ARC on the run** has both DC-17s upright, side by side, one either side of his helmet, his elbows down. The same on a sprint and off the gunship, from where he lands to where he stops.
- **Not stiff:** his fists come a moment after his chest, the barrels nod as his boots land, and one hand sits a little higher than the other. His shoulders are square now and go with his legs. Before, he ran turned to his right, as if he had a rifle.
- The pistols come up as he sets off and go down as he stops. From a run he goes straight into the kneel or the shot.
- **Every clone's run is steadier:** some strides pulled his hips down 13 to 18 cm, and so did setting off round a corner. That's gone. The sprint is upright and even, and no boot slams down any more when he stops.
- Checked: the ARC's run, sprint, turns, stops, shots and the jump off the gunship, frame by frame; the Z-6, DC-15A, RPS-6 and carbine men on the same legs; 81 gun checks, 254 perk checks, the boarding and the first mission from the hangar to the fight, every script loads.
- For other code: a hold in `Guns.HOLDS` has three new words, `loose`, `nod` and `steady`, and a gun can have a "step" hold for a step or two at a run past an edge. A man with two pistols runs to `act/run` (`Fighter._runs`), not `run_forward`.

## v0.167 (Dec 24): The big blasters off the wall and into the run
Casper's notes on the v0.156 clips: "Walking with the z6 it clips through his leg, same with firing it", "when he does that thing at the start where his lifts his rifle up it clips through his arm, what is he doing there too?", "Would be good if the clone looked back at what hes doing when switching", "his hands do a full 360 snapping every bone in that mans wrist", "just having them begin running instead of going to attention first".

- **Z-6:** it hangs low beside his right hip, his left arm straight down to the handle and his back leaning away from the weight. It stays clear of both legs, walking, running and firing.
- **Z-6 and DC-15A in cover:** he stands up, lifts the barrel over the edge, turns, and only then gets down again. Before, it could go right through the crate as he turned on his knees.
- **DC-15A:** what he does at the start is a check of his rifle. He looks down at it now and knocks the power pack home with his palm, and it stays off his arm.
- **RPS-6:** he looks back over his shoulder at it as he takes it off and puts it away. His front hand comes up open from below and closes round the tube, in a battle and at the wall. His upper arm turns with it evenly.
- **ARC's pistols off the wall:** only the pistols go round his fingers, his wrists stay straight. They go into the holsters over the back edge, right one first, and he's already running by then.
- **Holsters with and without pistols:** an ARC's holsters are empty while he has the pistols out, and each one fills as its pistol goes home. They hang from his belt and give way when his thigh comes up, with the kama under them. Officers with one pistol have the same.
- **Off the wall, everybody:** no standing to attention any more. His first step comes out of the grab itself, and the boarding is 1.3 seconds shorter for it.
- An ARC has both pistols up before his first shot, turns away slower after his last one, and pulls them in before he kneels down (they went through some rocks).
- **Out of cover and back:** everybody takes steps he can stand on now, one foot, the other after it, then the last. With a Z-6 it was nearly a split. A man who's told to run before he has finished stepping back sets off from where he is, where he used to hop a few centimetres.
- A launcher man who falls with the launcher out doesn't leave its strap hanging in the air.
- Checked: every gun walking, running, crouched, firing and at the wall, frame by frame, against his body and his cover; the gunship landing; the boarding; 81 gun checks, 254 perk checks, every script loads.
- For other code: `Holsters` (`scripts/battle/holsters.gd`) lets an ARC's leather swing. The meshes in `holsters_dc17.scn` are `holster_open_l`, `holster_open_r`, `holster_pistol_l` and `holster_pistol_r`; `Bodygroups.open_holsters()` puts them on. In `CineMoves.note(clip, ...)` `"leaves"` is when a man can run off from a wall grab. `TrooperRig.stowing()` also counts a pistol that's still in its holster. Holds in `Guns.HOLDS` have a few new words, explained at the top of `guns.gd`.

## v0.166 (Dec 24): LCpl Moth, who never takes his cloth off
Casper: "can we make one custom trooper again", "lets make him permanantly wear the cloth, I want him to be a LCPL".

- **LCpl Moth** is the fifth man of Miasma Company. A luna moth in acid green sits on his forehead, with the helmet's fin for its body and its tails running down over the visor and his face plate to the jaw (v0.166.1, Casper: "make the tail of the moth on his helmet stretch down his helmet across it"). His armour never came as a set: one forearm and one shin are plain white from the stores, one boot is green up to the calf, one knee has warning bars and the other is ash grey.
- **His own cloth:** browner and more torn than the regiment's, whole pieces of the hem gone, rips sewn shut, and 13 patches cut out of other men's gear, one of them in Creed's ash grey. He has a knitted scarf round his neck.
- **It stays on him.** In the lockers there is no poncho to take off, and nothing to try on that doesn't fit under one. In any armour, class or rank he has it over that.
- He isn't in the story yet. Developer menu: "Miasma Company aboard" brings all five.
- Checked: 2279 checks of the 83rd (Moth in six sets of armour and four ranks with every part tried on), and Moth in the game in 24 moves: the cloth holds in all but `life/cold`, which nothing plays yet.
- For other code: `"poncho_locked"` on a card in `Cast` and `"cloth"` in its `body` (whose paint: `poncho_<cloth>.png`, `_bare`, `_n`), `Bodygroups.poncho_locked`, `his_poncho`, and `parts_for(t, kit)` for what there is to pick for one man.

## v0.165 (Dec 24): The 83rd Chemical Warfare Regiment, and a poncho of real cloth
Casper's own regiment, his list: "2 non ash boots is the trooper, 3 non ash boots is the officer", two named troopers, a custom ARC sergeant with "the red triangle on his helmet but we will paint it green", a lieutenant "with some unique paint", "ARC Trooper, ARC Officer, ARF Trooper, ARF Officer" and "a kind of dark cloth that goes over them. I want it to have proper cloth physics".

- **The 83rd's armour:** charcoal with acid green, every class of it, with the radio backpack and its respirator tubes. Trooper, medic, officer, ARC, ARC officer, ARF, ARF officer, BARC, pilot, engineer, heavy, spec ops and paratrooper.
- **The poncho** is a new attachment, theirs alone: 40 credits. It hangs under the backpack, swings as he runs, folds as he kneels, drapes over his arms and lies on the floor behind him. Torn hem, acid burns, a sewn-on patch. It goes over plain armour: a pauldron, kama or bandolier comes off for it.
- **Miasma Company,** four men painted one by one: Lt Creed, Sgt Hex (ARC), Cpl Litmus and LCpl Acrid. They aren't in the story yet.
- The backpack's straps lie over an ARC's chest plate and collar.
- Nothing in the story opens the 83rd's armour yet. Developer menu: "Meet: 83rd Chemical Warfare Regiment", "Miasma Company aboard", and "Unlock every regiment" opens theirs too.
- Checked: 641 checks of every kit, paint and rule, the poncho on every class's body running, aiming and kneeling, 23 moments of him moving measured for armour coming through the cloth, and eight men in ponchos in one fight (5 ms a frame together).
- For other code: `PonchoCloth` (`scripts/battle/poncho_cloth.gd`) moves a net of 15 x 23 knots on another thread, `poncho.gdshader` lays the fine sheet through it, `tools/bake_poncho.gd` makes the sheet. `Bodygroups.REGS` `"poncho": true` gives a regiment ponchos, `UNDER_PONCHO` is what can't go under one. A kit of one man's own (`"tex"`, `"like"`) takes its backpacks from his regiment. `Regiments.TO_COME`: regiments the story doesn't open yet.

## v0.164 (Dec 24): Three escape pods, and a smaller crew
Casper: "less clones would be better so you dont just think "ah well ive got a bunch of clones" when the one dies", "when the venator blew up they went to a different escape pod and we learn later that theyre alive, so we can go rescue their detachment", "Soi, Bell, Halves, Dumpling are the only survivors with you", "Lets make cider [C]", "you are forced to recruit 2 guys from Kamino", "find each of the regiments separately". And: "lets also add some dialogue which mentions some of these guys".

- **Ten get out, seven don't.** When the Bastion is lost a bulkhead comes down between you and Captain Uro. Uro, Marker, Plasma and Finch take one pod, Looker and Crowe another, Starrs one of his own. Nobody sees a pod leave.
- **Your fighters are Soi, Bell, Halves and Dumpling.** Halves and Dumpling came aboard the Bastion six hours before she was lost, so they aren't on the supply shuttle any more. The four can't be killed until the next chapter has had its use of them.
- **Cider is [C]:** he can't be killed, and he stays aboard. As long as you have no medic of your own he packs a bacta patch for every man who goes.
- **The first night on Anaxes** is a scene of its own: Minks's book, with seven names in pencil.
- **Their beds stay made.** Name plates, Crowe's boots on the warm pipe, the tray Cider brought Marker, half a ration bar on Finch's bunk, a hand of cards nobody turns over, Looker's mirror (it really mirrors), and a bandage on Hunker's coolant pipe. Everything goes when its owner comes home.
- **25 new chats about the missing men,** and new small talk for the crew. Anything that spoke of them as if they were aboard waits until they are.
- **The duty roster.** When the war begins Vale shows you what's left of it. Chime puts up the long-range array then (150 credits and 30 supplies, salvage pays what you haven't got), Kamino answers, and **two men are ready at no charge**. They come down the ramp in plain white.
- **The next chapter has a lock:** two men from Kamino aboard, and one man of yours who is a **pilot**. The checklist says how to get one, and how long he's still learning. (The chapter itself isn't in yet.)
- **Capt. Uro's team, Utapau.** Eight turns after the lead on the logo Chime hears tapping on the old Bastion channel. You fight beside the 50th Saberjowl Regiment, and Uro's four hold a ledge there: on overwatch, not under your orders. "Optional: Protect Uro's team" is worth 3 more trust with the 50th.
- **Lt. Looker and Crowe, Saleucami.** Ten turns after that the 91st Headhunters Company find footprints, one pair without boots. The same again, under the two guns.
- **You can own the world already.** The ship over it then has a **Relieve** button, and so has the goal on the checklist.
- **Starrs is still missing.** He's for the 83rd's part of the story. His book of beeps comes home in Finch's pocket, so signallers don't wait for him.
- **They bring home** what they could do before: their classes, handbooks and stories, Uro's perks, and what happened to them out there.
- Crew records, help, the comlink, the radio and the goals all know who is missing.
- **Old campaigns keep the crew they have.** One that is still aboard the Bastion gets the new story.
- Fixed on the way: a man of another regiment who is called Bell too is "Bell (50th)" in a fight.
- Developer menu: "Missing men home", and the calls can be set off as before.
- Checked: a new campaign from the Bastion to both teams home, saved and loaded at every step (144 checks), 7 saves made with the old version, a tracker campaign, every line at every step of the story, and rescue fights the computer played (14 of the last 16 won, nobody from the pod hurt in 10).
- For other code: `Pods` (`scripts/pods.gd`): `used()`, `missing(id)`, `bring_home(pod)`. `SoFar` knows `pods`, `lads`, `missing:<id>` and `back:<id>`. `Beside.row(reg)` is the fight as it is in this campaign, not `Beside.FIGHTS[reg]`. `ChipStory.chapter_problem()` says why the next chapter can't start yet ("" = it can).

## v0.163 (Dec 24): Soi runs for the gunship in one shot, and the shuttle shuts her hatch
Casper's notes on the v0.157 clips: "it needs to start over his shoulder instead of flicking there", "his arm is still bending the wrong way", "forearm at the end clips into the butt of his rifle", "initially pointed up and then moving sideways as he extends his arm", "it feels like hes not using any of the animations we had", "as he starts running he puts his gun down", "his blaster seems to be attached to something", "he begins climbing the LAAT and the camera zooms out to the position it needs to be in for the LAAT to leave the hangar", "the wings folding down in flight could be a little louder", "the door of the shuttle in the background folds up, as if he told the pilot to close the door".

Gunship loading:
- **One shot, from his signal to the hangar's mouth.** Soi sends the last man in, breaks into a run, leaps in through the front of the door, turns to his place and takes his strap, and the camera pulls back meanwhile to where it watches her leave. Before, the picture cut away as he set off.
- **A real run.** His start is a recording of a man going from a stand into a sprint, bent round toward her door. His rifle comes off his shoulder into both hands in his first strides, not before them.
- **His rifle is on his shoulder from the first frame**, and it moves with him all the way: low in both hands on the run, up across his chest as he squeezes past the man by the door, down again as he takes his strap.
- **His hand** goes up with its fingers straight up and comes over only as his arm goes out, in one line with his forearm. His other forearm is clear of the rifle's butt.
- **The man sat in the door** holds it lower down, his elbow under his hand. In the ride too.
- **Her engines** start as he runs. The man sat in the door shifts back to his seat as Soi lands.
- A leader with a Z-6 or a DC-15A has it as he stands with it from the first frame, and runs with it in both hands.

Shuttle boarding:
- **The officer's hand** is Soi's new one.
- **Her wings coming down** on the crossing are louder (5 dB).

Shuttle landing:
- **The signal on one knee:** his hand is in one line with his forearm. It was level with his forearm tilted up, so bent down at the wrist.
- **Her hatch folds up behind him** a moment after his fingers are on his comlink, and is shut before the picture leaves him. She stays on the deck, her lamps on.

- Checked: pictures twenty a second of his run, leap and turn from six sides; the whole shot with teams of 1, 4, 6 and 8, in space and in the canyon, and with a Z-6. His boots slide 3 mm on the run and 8 cm at most in his turn aboard; his wrists bend 55 degrees at most (135 before, reaching for the strap); he passes the man by the door 15 cm clear. The boarding flow 22 of 22, the loading flow 21 of 21, the hold test 6 of 6.
- For other code: `"root": true` beside `"made"` in `tools/bake_free.gd` hands the function the recording's way over the ground to rewrite (`run_off` bends a straight run round). `CineSteps.Feet.eased`: for a man whose clips change under a body ease, his boots come over with it and not in one frame. `CineMoves.rifle(..., at_once)`. `CineHangar.Boarding.cuts` (false: the scene goes on past the leader's going). A new clip that holds the rifle in both hands has to be in `TrooperRig.BOTH_HANDS`.

## v0.162.1 (Dec 24): The 77th's armour is marked as the default
Casper: "Can we add a little default: next to the 77th armour option".

- **"Default: 77th Expeditionary Fleet"** where a new man gets his name and armour. The word is small and dim, so the regiment still stands out.
- Checked: 103 checks on that page and the rest of the new men, and pictures with it picked and not picked.

## v0.162 (Dec 24): New men earn their place and their name
Casper, on the first promotion of the men from Kamino: "Lets change it so its after 2 battles", "3 if they got no kills in one mission". And on new men being only a number until then: "yes but you are forced to name them or you can pick randomly generated".

- **2 battles to join the 77th Expeditionary Fleet, 3 if a man had one without a kill.** Won or lost, on his feet at the end or carried home. After the third he's in, whatever happened. (It was one battle.)
- **New men are numbers.** They come from Kamino as CT-5640, and that's what everybody calls them: the lockers, the detachments, the fights, the radio, the memorial.
- **When he joins, you name him.** The page after the battle report has a name field and a "Random" button (over 120 names, none that anybody aboard has already). Your own can be 14 letters long. No "Later" and no Esc: he gets a name first. Then his armour, as before.
- **Several at once:** "Other 2: same armour, random names" does the rest in one go.
- Keys on that page: type, Tab for a random name, up and down for the armour, Enter.
- **Joined without a report** (a fighter pilot, a boarding by dice)? The page comes up at the holotable by itself.
- **How far he is:** "1 of 3 battles" on his Record tab, "No kills: battle 1 of 3" in the battle report.
- **Auto-resolved fights** now say who got how many droids, in the report and on his record. It gives no more XP than before.
- In a fighter and in a boarding by dice nobody counts kills, so those never cost him a third battle. A man who takes command and brings everyone home joins right away, like everybody who does that gets his next rank.
- XP doesn't get him in any more. What he learns until then counts towards lance corporal.
- The crew calls them by their new names on the radio. The gold "Choose his armour" button of v0.160 is gone.
- Developer menu: "New men: battle, 1 kill" and "New men: battle, no kills".
- He sounds the same with a name as he did with a number.
- Fixed: a man who joined without any XP would have stopped the game. The crew's lines about one new man are right now ("One new trooper is ready on Kamino").
- Checked: 100 checks on the count, the names, the page and its keys, the boardings and the hub, and the older tests of ranks, pace, perks, the shop, regiments and squad sizes. In 84 fights the computer played, a new man got nobody in 1 of 4, so about half of them will need the third battle.
- For other code: `RankRules.battles(t)` = [battles, needed]. `Game.log_fight(t, planet, won, kills, down)` counts them, kills -1 = nobody counted. `RankRules.newcomers()` are the ones without a name yet. Names: `CloneNames` (`roll`, `problem`, `give`). `t.name` is his number until then.

## v0.161 (Dec 24): You see their hands when they talk
Casper, on "turn the view a little when a talk opens, so the text box stops hiding their hands": "Sure".

- **The view turns a little as a talk opens.** He stands to the right with his head and his hands clear of the text box, instead of behind it. When you're done it turns back.
- **It turns the way you'd turn your head:** it sets off softly, takes about a second and never swings past. It follows him if he turns round or gets up, not every nod.
- **Right in front of him** you take half a step back, or all you'd see is his helmet. Sat at dinner you stay in your seat.
- **After a talk it's your view at once.** Walk on or move the mouse while it's still turning back and it stays where you have it.
- It knows where he is: standing, on a bench, in bed in the medbay, in the cockpit, over the table or behind the mess counter. With more answers to choose from the text box is taller, and you look down a bit further.
- On a very wide screen he stands beside the box, and you look down less.
- **Your dinner tray** goes with the view, so it isn't held up in front of the man you talk to.
- For other code: `TalkView` (`scripts/talk_view.gd`) lies on top of `HubWalk`'s own yaw and pitch, which stay as they are. `room.text_box` tells the room where the box is.

## v0.160 (Dec 24): Unassigned privates from Kamino
Casper: "I want the troopers we get from kamino to be unassigned, and theres a rank called PTE as well but its just not regimented, so you can get promoted from PTE to PTE, you dont get any perks but you get to change them to wear different armour (the regiment armour for example)".

- **Clones from Kamino arrive unassigned:** private, infantry, plain armour, no regiment. The lockers, the Detachments terminal, the Ranks page and the order page on Kamino say so. No other armour or paint fits them yet, not even with their company set to a regiment. Helmet, attachments and hair work as before.
- **First promotion: private to private of the 77th Expeditionary Fleet, after 1 battle.** Won or lost, played or auto-resolved, on the ground, in a boarding or in a fighter. A man who is carried home counts too.
- **No perk with it.** His XP stays, so lance corporal comes as soon as before.
- **You choose his armour** right after the battle report: he stands there and turns while you go through the list. The 77th's, plain, or any regiment you've unlocked that has armour for his class. "Same for the other 3" dresses them all. Keys: W and S or the arrows, Enter. "Later" leaves a gold "Choose his armour" button in the lockers and "New armour" on the comlink.
- **Training:** an unassigned man can learn a class before his first battle. He wears that class's plain armour until then.
- **The battle report** says "Joined: 77th Expeditionary Fleet", the list of promotions "Unassigned private > Private". Minks tells you when they come aboard and one of the crew when they join.
- **When a place in a fight is short,** privates of the regiment go before unassigned ones.
- Your saves: the clones you already have stay in the 77th, in what they wear. LEGO campaigns don't have any of this.
- Developer menu: "4 new men aboard" and "New men: first battle".
- Checked: 50 checks on arriving, saving, fights of each kind, the page, its keys and the lockers, and the older tests of ranks, pace, perks, the shop, regiments and squad sizes.
- For other code: `t.unassigned` on the man, ask `RankRules.unassigned(t)`. `Game.log_fight` earns it (`RankRules.fought`), `RankRules.join_up()` hands it out, `t.new_armour` till he's been dressed. `RankRules.step(t)` is his rank with "unassigned" as a step of its own, `Ranks.named()` its name. The page is `ArmourPick`, inside `PromotionView`.

## v0.159 (Dec 24): The crew move like the commanders do
Casper, on "The hub crew could move the way the commanders do": "yes please". And his standard for all of it: "I want super high effort, animations to be smooth and natural looking and everything".

**Everybody aboard**
- **Hands don't snap any more.** From one way of standing to the next, into a gesture and out of it, an arm speeds up and slows down like an arm: the shoulder first, the hand last, one side a moment before the other. The worst jump of a hand at a gesture is 20 to 50 times smaller.
- **A gesture goes on top of the way he stands.** With his hands on his hips he opens one and puts it back. With folded arms, a rifle, a tray or a datapad, it's only his head that nods. Men who sit, lean or walk nod now too. They used to do nothing.
- **Heads go with the words,** as long as he is saying them. That goes for the talks between the clones as well.
- **Boots:** no jumps when a man sets off, turns or stops. One who stops in the middle of a step finishes it.
- Getting up from a cot, a bench or the mess table, and every spoonful there, had a jump of their own. Gone.
- **Over the bench in the mess** they lift their knee out to the side, not up through the table.
- **The jobs:** the man with the welder gets up once (his hips used to drop back 45 cm), a hand lets go of the broom or the guitar before he walks away, and the guitar no longer flips over on its way back.

**When you talk to somebody**
- **He stands normally for it.** Restless ways to stand, or a hand on his chin, stop once he faces you.
- **Vale lets go of the console** as he turns round. He used to hold his hands out over keys that weren't there.
- **Soi keeps his eyes on you.** His guard stance looks about, and he looked right past you.
- **Chime looks up from the table** and round at you, and his shoulders come with it. The medic on duty looks round as well.
- **Men on a seat** look at you too, whatever their hands do. Stand behind the bench in the mess and he looks round over his shoulder. His hands stay on the table by his tray.
- **Hunker** keeps looking at you till you're done. He used to turn back to the window after three seconds.
- **At the mess counter** a man you stop gets his bowl when you're done. He used to stand there for good, and nobody else could eat.

**341st:** its full name is Casper's: 341st Motorised Vehicle Battalion. In the lockers, on the skin's reveal and in the credits.

- Checked: 15 men measured joint by joint, 60 times a second, and filmed as they talk to you. 76 chats, the mess, the jobs, the Military Police with their rifles. A frame costs the same as before.
- For other code: `CrewFlow` (`scripts/crew/crew_flow.gd`, a `PoseFlow`) sits on every man aboard as `rig.flow`. `TrooperRig.play_anim` and `gesture` go through it by themselves. `flow.talking` while he says something, `CrewFlow.of(rig)` for a man who has none yet. A rig without one works as before.

## v0.158 (Dec 24): A rare find, the 83rd Contagion Company
Casper, on the maroon skull trooper from the drafts for the 83rd: "make him a rare find and just rename him to the 83rd Contagion Company skin".

- **One more skin is hidden aboard the Mixoo-1:** a chemical warfare trooper in maroon and ash, with a skull for a face and soot up his legs. Find him and he comes up on your screen like the others, then he's in the lockers. Any trooper can wear him, and a whole company can be set to him.
- **The radio backpack** comes with him, and with nobody else: a radio with an aerial on top and two ribbed tubes round to the holes in his helmet. It costs nothing on him. A pack he bought for his other armour stays with that armour.
- The tubes are only there while he wears both. Helmet off for dinner or pack off for the night, and they're put away.
- Developer menu: he's under "Secrets aboard" with the rest.
- Checked: every kit with every part and paint (34,516 checks), finding him on foot, the reveal, the lockers, saving and loading, dinner, his bunk, the medbay and a fight.

- For other code: `"backs"` on a regiment in `Bodygroups.REGS` is what its men may carry on their backs instead of the model's own list. `"name"` in a piece's source (`tools/bake_pieces.gd`) names a second piece on the same sheet.

## v0.157 (Dec 24): The hangar and shuttle scenes after Casper's notes
Casper's notes on the clips of the three scenes: "he raises his arm up, his fingers outstretch to be flat and he brings it straight out", "literally just bend his elbow the other way", "as if theyre actually heaping themselves up", "move his head to look at the button and then he adjusts his body at the same time", "his head glitches for a second", "He doesnt actually touch his helmet", "the shuttle's drop down handles dont actually move", "has his blaster super stiffly pointed at the ground", "some of them scanning around the area as theyre moving".

Gunship loading:
- **Soi directs with a flat hand.** His arm goes up, his fingers straighten, it goes straight out at the gunship and comes back down to his side. His carbine rests on his right shoulder meanwhile, in his hand.
- **The man sat in the door:** his elbow bends the right way round.
- **Getting aboard:** nobody's arms snap to his sides. One man puts a hand on his thigh and pushes himself up, another swings his free arm up, and each turns round with loose arms, his head first. Every place has its own speed.

Shuttle boarding:
- **The officer** sends them in the way Soi does, both hands free.
- **Up to the button:** his eyes are on it from the top of the ramp, his way in bends toward it and his body comes round as he walks. Before, he came in square, turned, then pressed.
- **His head** no longer jumps just before the cut after the button.
- **Seating his helmet:** his palms lie on its cheeks. They were 2 cm out.
- **The handles hang and move.** Each of the twelve hangs from the rail on its strap. A held one goes with the fist round it, the free ones swing as she lifts.
- **Heads:** three of the men look about as she comes off the deck (up at the hatch, down at the deck, across the bay), and nobody is quite still.

Shuttle landing:
- **The third man out** carries his carbine in one hand along his forearm, muzzle ahead and down, and that arm swings less than his free one. Before, it pointed straight at the deck whatever his hand did.
- **Moving up the bay:** every man's eyes wander. One looks left and then right, one walks with his carbine up at his eye, one looks about and then brings it up. Bigger teams add a man who looks back over his shoulder and more with the carbine up.

- Checked: pictures of every note from two or three sides; fists measured on the handle bars (under 1 mm off); the officer's boots through his turn; the boarding flow 22 of 22, the loading flow 21 of 21, the hold test 6 of 6.
- For other code: `TrooperRig.hinged` (the arms whose elbow a reach turns the right way round), the option `"made"` in `tools/bake_free.gd` (a `bake_moves` function worked over a recording's poses), `CineHangar.directs()` returns a list of legs, `CineShuttle.Handles.hang()`, `CineShuttle._runs_with()` and `_prowls()`. A second `TrooperRig.nudge` on the same bone in one frame replaces the first.

## v0.156 (Dec 24): Clones plant their boots, and the big blasters sit right
Casper's notes on the clips of the new blasters: "the walk he slides", "for a second it clips into his shoulder", "make him step out of cover whenever its used", "actually attach it to his body, the RPS needs to be brought around his body", "needs a split second of "aiming" before he fires", "that seems really snappy on not smooth at all".

- **Nobody slides any more.** A boot that's down stays where it is until its next step, on a walk, a run, a turn or stepping out of cover. Every clone in a battle, whatever he carries. Before, a boot slid 1.75 m a second on a walk; now it's 0.06.
- **DC-15A:** its stock stays clear of his arm and shoulder, crouched and on the run. Its barrel goes over the edge of a crate or a rock on his way down behind it and up from it, not through it.
- **Z-6:** he steps out beside his cover to fire it, low at his hip, and goes back behind it. It pushes him back and climbs while it fires.
- **RPS-6, taking it out:** his carbine goes across his back on a strap over his chest, lies against him and sways with him. The launcher comes round his right side, across his front, and up onto his shoulder.
- **RPS-6, firing:** he holds still over the sight for about half a second first. The rocket throws the muzzle up and rocks his shoulders back. On the run it points at the ground.
- **Turning after a shot** takes longer and slows down at the end, for every clone.
- **Off the wall:** the launcher goes from the rack straight round onto his back; it used to pop up to his face first. Then he takes his carbine off the wall; it used to come off his back. The Z-6's barrels stay out of the wall as he turns.
- Checked: slip measured for each boot, frame by frame, for all four guns; a whole battle; the boarding, gunship and landing scenes; 81 gun checks, 254 perk checks.

- For other code: `Boots` (`scripts/battle/boots.gd`) plants them, after the clip and before the gun. `Fighter.tube()` returns how long the launcher takes, `TrooperRig.stowing()` how long until it's away again. `TrooperRig.sling_tube()` puts a launcher on his back from in front of him, for a scene.

## v0.155 (Dec 24): The ship's deck on the boarding card
Casper, on the idea of a small deck plan there: "yeah draft that up and show me". The first draft was drawn as boxes on a dark plate ("looks very blocky and AI like", "it looks like a png slapped in there"). The second is this one, and he picked "Put it in the game".

- **The Board card shows the deck you'd fight on**, the real one with the roof off, as a hologram on the card itself: amber while the card is picked, blue while it isn't. Your shuttle in the hangar on the left, the bridge on the right. A light runs in from the hangar, and another one now and then takes the way to the bridge.
- **Room names:** point at the deck or press M, and a big version comes up where the ship was. M again puts it away.
- **What you find out aboard stays off it:** droids, crates, barricades and strongboxes.
- It is the layout of that very ship: her class, her commander's tactics, her own doors and rooms. The same before and after a failed try, and after loading.
- The Board card is wider than the other two.
- Help library, Boarding: "Deck plan".
- Checked: 168 decks for names on top of each other, 48 cards against the deck of the fight, windows from 1024x768 to 2560x1080, stepping through ships faster than their pictures come, closing half-way, nobody there to send.

- For other code: `DeckStage.shoot(d, host)` builds the deck of a derelict a few milliseconds a frame, takes one picture and throws the deck away. `DeckChart` shows it, `DeckChart.new(true)` with names. `ShipDeck.of(d)` is the plan of a derelict's deck (`battle.deck_plan` asks it too).

## v0.154 (Dec 24): Every class has two masteries
Casper, on "Give the other nine classes a second mastery too?": "Yes, add nine new ones". So a new warrant officer picks one of two in every class.

- **Infantry, Return Fire:** a clone who is shot at on the enemy turn fires back, twice a turn. Beside Hold the Line.
- **Medic, Adrenaline:** a medkit also gives the clone it heals 1 more action. Beside Not on My Watch.
- **Signaller, Concentrate Fire:** the first shot of a turn brings one clone in range along, at the same droid. Beside Blackout.
- **Pilot, Wingman:** he and the clone nearest to him (6 tiles) aim and crit better, and are harder to hit. Works aboard ships too. Beside Gunship on Station.
- **Ordnance, Quick Hands:** detonators, rockets and droid poppers cost 1 action. Beside Chain Reaction.
- **Heavy, Nowhere to Run:** every droid he shoots at has 1 action less next turn. Beside Barrels Hot.
- **ARC, One in Each Hand:** every shot is two, the other pistol at a second droid, both at once. Beside Untouchable.
- **BARC, Speed Kills:** 2 more damage once he has moved 4 tiles. Beside Full Throttle.
- **Commando, Vibroblade:** a button of its own. The blade comes out of his gauntlet, 5 damage to a droid next to him, never misses, and a kill gives him the action back. Beside Clear the Room.
- The aiming card says who else will fire and how likely he is to hit ("Bell fires too 32%", "Second: B1-939 86%"), and counts what a perk adds to the damage. The medkit's card says "+1 action".
- Warrant officers who have a mastery keep it. The other one is a perk swap away (his Class tab).
- Checked: 254 small set-ups, every new one filmed in a fight, and about 350 fights without pictures: both masteries of a class win about as often.

- For other code: `battle.shoot` is one order and everything that comes with it, `_one_shot` a single shot. `BattlePerks.answered` is who fires along or back. `BattlePerks.one_action(u)` says a droid has an action less (Blackout, Nowhere to Run). `Abilities.UTIL.blade`, `PerkFx.blade`. Auto-resolve walks a commando up to a droid his blade can finish.

## v0.153 (Dec 24): The new blasters have their own sounds, and a droid's parts know what they land on
Casper's picks from the fourth round of the listening page.

- **DC-15A:** the clones' own blaster, deeper and with a kick.
- **Clone snipers** have the heavy blast he liked for that ("Lets make D the sniper when we eventually use it"). The sharpshooter droids keep the shot he picked before, so you hear which side fired.
- **Z-6:** a laser gun held down for as long as the barrels fire. They wind up for almost a second before it, loudest at the first bolt, and run out after the last one.
- **A droid breaks** the way he picked, and its parts hit the floor. On a ship's deck, a compound's floor, a platform or a landing pad they ring on metal. Everywhere else they land muffled ("it sounds like they land on metal, so just muffle it a bit if the ground isnt metal").
- For other code: `view.on_metal(place)` says if the ground is metal there. `view.gun_heard(u, i)` plays a gun; one with `"one"` in `Guns.LIST` has a sound for its whole burst. `Sfx.play_at` can start partway into a sound. `tools/gun_sfx.py` is gone, nothing needs it.
- Checked: every gun fired and listened in on, droids broken on both kinds of ground, three whole battles.

## v0.152 (Dec 24): Casper's songs
Casper: "Done music and sound". All thirteen of his picks off the "Music picks" page are in. The songs are by Scott Buckley (CC BY 4.0), two are by Luis Humanoide.

- **The fleet and the Mixoo-1:** The Rise. **High Command's call:** Undertow, and the start of the same song for the chip. **A mission won:** Where Stars Fall. **The war won:** the end of Call To Adventure. **The Bastion lost:** The Fall.
- **Talks with the crew:** Permafrost, The Distant Sun, There Is A Place and Hiraeth, another one each time ("Can we get all 4 going randomly?").
- **Aboard ship:** the same four in turn. They run on from one to the next, where one short loop played before. "Across the Stars" from your own `local_music` folder takes its turn with them.
- **Ground battles:** Hunted, Legionnaire and Juggernaut join the rotation. **Space battles:** Pathfinder, Hunted, Terminus and Titan join theirs, the first two come up twice as often. The landing theme returns every now and then in both.
- **Droids attack one of your worlds:** Invasion March, March of Midnight or Juggernaut, once through, when the call comes in. Defend that world and it plays on into the battle.
- **Kamino:** Mystical Underwater City on its planet screen and in Chime's office. **High Command's orders screen:** Passage of Time ("a good track we should use for something else too").
- **Tactical droids** speak deeper (his pick B). Over the radio they sound different from face to face, and both stay.
- Songs come in a new order each time and never twice running.
- For other code: `Sfx.attack_music()`, `Sfx.visit_music(place, screen)`. In `data/music.json`: "undertow@20" comes in 20 seconds into the song, `mixed` shuffles a list, `lead_every` brings the first song back, "places" gives a screen or a world its own song.
- Checked: every place in the real game, the story's songs, all credits, and a recording of the opening with sound.

## v0.151.2 (Dec 24): Shorter objective lists
Casper, on the prisoner rescue's list: "I want the order of those objectives to be: Free Prisoner / Optional: Neutralise all hostiles / Extract detachment. And base other objective trackers like this one, a bit more simple and wording is nicer".

- **Every ground mission's list** is one short line for each goal, with a count when there are several of the same: "Destroy cannons: 1/2", "Shut down generators: 0/3", "Capture buildings: 2/3". Optional goals are grey and say so. The way out is last.
- **Prisoner rescue**: his three lines in his order. Breaching the cell is part of freeing him, not a line of its own. With a name: "Free Tread".
- **Boarding and the droid outpost** follow it: "Neutralise all hostiles", then "Optional: Capture TX-88", "Optional: Search ship's computer", "Optional: Take helm". Their leader's line is shorter.
- **Same words everywhere**: the landing screen has the optional goal on a line of its own, and the log, the regiments' missions, the big missions' plans and the help say what the list says.
- Gone from the box: how a shield, a tank's armour or the command post's count works. The help and the aiming card have it.
- The gunship's zone on a rescue or an escort is marked "Extraction".
- For other code: a mission's row in `Mission.KINDS` can have `"optional"`; `Mission.brief(job)` is its text for a screen; `Mission.optional(text, done)` makes a grey line.

## v0.151.1 (Dec 24): A prisoner mission is about the prisoner
Casper, asked whether leaving him should still win: "no it shouldnt be a win. Main objective is getting him out, sub-objective is killing all the droids." And on the 4 rounds until reinforcements: "4 rounds are enough".

- **Main objective: get him out.** Without him the mission is lost, on every mission with somebody in a cell. On cannon, landing zone and general missions "Free prisoner" is on the list from the start, with a mark on his cell.
- **Optional: destroy all droids.** 60 credits on top on a prisoner rescue, once every droid on the field has been down.
- **Fall back** is what the Extract button is now. It asks first: "Mission lost. Sure?"
- **He stays in his cell** if you leave or lose. The next mission on that world is getting him out, the same man, and if you had cleared the field a new droid army holds it by then. Minks has something to say about it too.
- Freed and bleeding: you have the usual 3 turns to stabilise him. Bled out, the mission is lost. Down but alive when it ends, he comes home.
- Area clearance has nobody locked up any more, nor has a mission on your own world: a prisoner makes it a prisoner rescue, and those come up a little more often for it.
- For other code: `Mission.can_leave()`, `leaving`, `swept` (the optional objective), `inmate`; `planets[pid].inmate` is the man still in there.

## v0.151 (Dec 24): The last of the sounds
Casper: "Done music and sound". All fourteen of his picks are in, so everything he was asked about has its own sound. The new blasters (Z-6, DC-15A, the two pistols, RPS-6) still borrow another gun's; some for them are coming for him to hear.

- **The hangar's alarm** is a deep horn with a navy alarm under it. It blows once for every four turns of the red beacons, on the deck, through the shuttle's open hatch and dully through her hull.
- **The hologram** on the holotable has a sound for coming on and one for going off.
- **Sparks in a story** jump one at a time, every few seconds, with a crackle each.
- **A droid breaks** like an old arcade robot, a bit different each time. His note: "H is good but if you could find better, if not dont worry".
- **The clones' steps on the ship** are boots on something solid. The old ones sounded "heavy on a light material". Their clothes and armour are softer.
- Picked again and already in: rifle check, the droids' turn, a target marked, research done, promotion, perk picked, battle lost.
- For other code: a bed in a cutscene (`s.beds`) can say when its loop began, so the next cut carries on where the last one left off. `STAND_INS` in `scripts/sfx.gd` is empty and can take the next missing sound.
- Checked: every cutscene and story played through, four ground battles, the ship's rooms, the menus, all 379 credits.

## v0.150.2 (Dec 24): The hangar's loose ends
Casper, on v0.148: "Hangar looks good". The whole change was read again with fresh eyes, and what turned up is fixed.

**While the craft swap**
- **Nobody stops dead or walks through a ship.** A man on his way over the pad bends off to somewhere else without a halt. One who is in the lift, turning, or getting up at that moment gets a new way too. Before, he could end up inside the shuttle.
- **The fuel cart waits** for anybody who is about to cross its way, and brakes for whoever steps in front of it. For you it waits as long as it takes. It is solid while it drives. Before, it went straight through the crew.
- **Talk to a man on the pad** and she waits till you're done.
- Two men on their way to dinner can't block the lift for each other any more.
- **The crates by the gunship fade and come back with her.** They used to jump. A clone who is carrying one puts it down on the pile by the wall first.
- **The gunship's glass turrets stay glass** while the line goes down her. They went dark the moment it began.
- The deck console and the squad pick keep their view when you open them during a swap. The camera used to jump right across the bay.

**Who lands, and the calls**
- **The detachment you pick lands that once.** The game remembered it for that world for good, so a later fight there could send the wrong men, or nobody when their ship had left.
- **Nothing opens under the squad pick.** The war and the space battles stand still while it is up. A new landing's call could open behind it and still be there in the next battle.
- **A landing's call that you read again can be closed:** "Not yet", or Esc.
- **Your own world, attacked, with a garrison and a ship there:** the garrison fights where it stands, without a gunship ride. Pick a detachment off the ship in the call and it goes by way of the hangar like any other.
- **Your ship leaves while its landing waits:** the call comes up again for the garrison. It left an empty pick and a war on hold.
- **Men of another regiment who come along are counted:** the pick, the plan and the call show how many of yours go, and Auto-resolve sends the same men a battle would. Theirs fight in it too, and a tank.
- A landing keeps its own line on the comlink when a boarding party or a relief is called as well. The clock's keys say why time stands still while a landing waits. **To the hangar** works from the reactor room, and you always face the ship.
- More than four detachments: the list stays at the one you pick with the keys. Long names end in dots and stay inside their row.

**The room**
- The rifle rack is solid. The edges of the mouth and of the reactor room's door don't flicker any more. The screen over the deck console hangs in front of the wall (it was behind it, since v0.57).

- For other code: `CrewWalk._divert` sends a man somewhere else in the middle of anything, `road_taken` says who is in the cart's way, `kept` if you're holding somebody up on the pad. `CraftSwap.begin` takes the crates that go along. `Muster.seats(pid, kinds)` is how many of yours land there. `Game.landing_choice` is cleared when a world becomes yours, after a defence and over a load.

## v0.150.1 (Dec 24): The Heavy swings his Z-6 cleaner
- **Up over the edge:** the muzzle comes up as steep as the crate or rock needs, so the barrels clear it on the way up, and then levels out onto the droid.
- **Back down:** the gun comes down in front of him, not up beside his helmet, and his arm no longer crosses his face.

## v0.150 (Dec 24): New blasters, a Heavy class, and an ARC with two pistols
Casper: "I want to be able to unlock a few blasters for the guys to use, dc-15a, rps-6 ina utility slot for a trooper (can be carried by ordinance only so it replaces the grenade), and the z6 for a heavy class trooper or something. I want animations for each of these on what it would look like walking running crouching firing grabbing off the wall and in cutscenes", "And also show me the arc in action using dual pistols with animations", and "super high effort, animations to be smooth and natural looking and everything".

**The blasters**, three projects at Vale's table (Ground):
- **DC-15A rifle:** 80 credits a man in the lockers, at the new **Blaster** label on his hands. Damage +1, range +2, best at 4 to 7 tiles.
- **RPS-6 launcher:** 50 credits, on the back of an Ordnance man and nobody else. It takes the place of his detonators: 2 rockets, damage 5, a 3x3 blast that destroys cover, range 13, not after he has moved. Pte. Bell has had one on his back all along, and now he fires it.
- **Z-6 rotary cannon:** it opens the **Heavy**, the twelfth class. Trained aboard, no handbook. Health +2, damage +1, move -1. He has Suppressing Fire from the start, and seven perks of his own. A sergeant takes Sweep (a shot at every droid in the cone) or Wall of Fire (overwatch over a double cone, up to 3 shots).
- **ARC troopers have two DC-17s** from now on: strong up close, weak past 6 tiles. He can go back to a DC-15S or take a DC-15A in the lockers.

**How they hold them**
- **Every gun has a hold of its own** for standing, walking, running, crouching, behind a wall, aiming and reloading. The gun has weight: it comes after him when he turns, settles, and kicks when it fires. His wrists, elbows and fingers follow the gun, so his hands are on it whatever he is doing.
- **The Z-6** hangs at his hip with both hands on it, its barrels wind up before a burst and run out after it, and it slows him down. **The RPS-6** comes off his back onto his shoulder as he steps out of cover, and goes back after the shot. **Two pistols** swing with his arms as he runs, fire one after the other, and can take two droids at once.
- **Behind a crate or a rock** the long guns lie along it and not in it. To fire, the Heavy heaves the Z-6 up over the edge, muzzle first, and swings it back down when he is done.
- **"The way the officer holds the pistol is too low and doesn't sit right":** his fist sat 2 cm low on the grip. It is up under the slide now with the other hand closed round it, and he brings it up to his eyes to aim.
- **"The way the officer runs with the pistol out looks silly, make him in the high ready or low ready":** he runs with it in close to him in both hands, muzzle down and to the side, and walks in a low ready.
- **"The clone with the RPS-6 launcher, when he does at ease, his hands clip through the launcher":** with a launcher on his back he folds his hands in front.
- **Smoother walks and runs for everybody:** the clips had ticks in them three times a step, and the pistol runs stopped for a moment where they start again. All 22 are evened out.

**Off the wall and in the cutscenes**
- **Each gun has its own way off the rack:** the DC-15A comes off upright, the Z-6 is heaved off with both hands, two pistols are spun into their holsters, and the RPS-6 is swung onto his back before he takes his carbine. The rack shows whatever the men who are going carry.
- **In the shuttle, the gunship and the landings** each man carries his own gun: upright past the others, stood on the deck by his boot for the ride with a hand on it, or in its holster with his hands free. A leader kneels, signals and gets up with whatever he has.
- **On the title screen** Lt. Rook spins his pistols and aims them.

- For other code: `Guns` (`scripts/battle/guns.gd`) lists every blaster, its holds, and who may carry it; `Guns.carried(t)` is what a clone has in his hands. `GunHold` puts it there over any clip. In a scene, `TrooperRig.carry` or `CineMoves.carry` says how he has it ("port", "stand", "away", ...) when the clip can't know, and `CineMoves.Rack` is a place on the wall with the right gun and grab. A class can be opened by a project now (`Handbooks.OTHERS`, `project`). Clips: `assets/anims/guns.res` from `tools/bake_guns.gd`; `tools/smooth_loops.gd` evens out a loop.

## v0.149.2 (Dec 24): The alarm is dark again in the bigger hangar
(Pushed as v0.149.1, the same number the song fix below took: this one is v0.149.2.)

The bigger hangar's roof lamps are nearly three times as strong as the old room's, and the shuttle's boarding scene was still taking the old share of them: the scramble to the arms rack played in the light of an ordinary watch, and the red beacons hardly showed.

- **The roof lamps go well down** for the alarm, in every cut of the scene, so the room is as dark as it was when the scene was made. Twenty four frames were set beside the same moments of the old room's film and matched for brightness.
- **The red beams reach the far walls.** A wall is 28.5 m from the far mast now and the beams stopped at 22 m.
- Looked through in the new room with teams of four and eight, both scenes: the gunship loading (in space and in the canyon's daylight) and the shuttle boarding. Every move and every camera still lands, and both craft are out of the wider mouth before the cut.

## v0.149.1 (Dec 24): The generals' song doesn't vanish on a choice
Casper: "Also the music cuts out after staying on the screen where the republic high command are talking to you." It went round without a gap since v0.143, but it was turned down so far under a call that the room's own hum was louder than the song.

- **When nobody has spoken for three seconds,** on a choice or a line you take your time over, the song comes up 5 dB. The next line brings it down again.
- **Under talk and calls** it is 3 to 4 dB louder than in v0.143, and still 11 to 13 dB lower than when Casper found it too loud.
- For other code: `REST` and `REST_AFTER` in `scripts/vn/story_music.gd`.

## v0.149 (Dec 24): An orchestra for the story
Casper: "can you go find star wars themed free to use music that we can implement". The story scenes had stand-ins made on a computer. Now they have seven songs for a full orchestra by the composer Scott Buckley, free to use with credit (CC BY 4.0).

- **The Mixoo-1 and the fleet fly in:** "Call To Adventure", a hero's theme in the old Hollywood style.
- **High Command's call:** "Katabasis I", slow and dark, low under the generals.
- **The crew talk to you aboard:** "The Distant Sun".
- **Cider and the chip:** "The Vision".
- **A mission won:** "Where Stars Fall". **The war won:** "Titan". **The Bastion or the war lost:** "The Fall".
- **You hear the song come in with the Mixoo-1 now** (Casper: "The music doesn't really fade in when the Mixoo-1 comes into the cutscene during the opening"). v0.143 made it fade, but her engines were 15 to 20 dB over it. In every story scene the engines step back 12 dB while a song plays, and the other effects 5 dB, as they do in the landing. The song comes up in four seconds and swells as she passes, and songs play 3 dB louder over a picture.
- **Videos of the game** need the credit from the README in their description, or YouTube may claim them.
- For other code: `Sfx.duck()` counts a story scene's song too (`Sfx.story_song`, set by `StoryMusic`). Which song plays where is the "story" table in `data/music.json`: the first track that is on disk plays.

## v0.148 (Dec 24): One bigger hangar, a terminal that swaps the craft, and every landing starts there
Casper, after playing: "The Nu is way too big for the hangar, we either need to make the hangar bigger, or make a second hangar", "If we end up going for just the larger hangar, I want a terminal where I can swap the LAAT and the Nu class shuttle, and the holograms will fade the ships in", and "When I invade the ground of christopshis i still want to go to the hangar first instead of selecting from the holotable".

**The hangar**
- **One hangar, with more than three times the floor:** 36 m wide (it was 22), 49 m deep (it was 25) and 17 m high (it was 12), with a mouth 28 m across. The attack shuttle stands clear of every wall and you can walk right round her. Before, her wings were in the lamps and her tail was in the back wall.
- **A real bay round the pad:** a vaulted roof on ribs with rows of lamps, flood masts, beacons, a flight control booth along the port wall, a gantry with pipes, stores and fuel tanks forward, a workshop corner under flight control, and runway markings that lead out to the mouth.
- **The crew use all of it.** Their jobs, their ways round and the places they stand are laid out for the new room, and they keep out from under whichever craft is in.
- **Down in the canyon on Anaxes** the view out of the mouth has no seam in it any more, and the canyon floor runs up to its walls.

**The craft terminal**
- It stands beside the pad with a small hologram of the craft you'd get. **E** swaps them.
- The crew walk clear of the ring first. Then a ring of light goes up round the pad, the craft on it turns into a hologram, line by line, and fades, and the other one is drawn the same way from the deck up and goes solid. The fuel cart backs away or comes in by itself, the blocks sink into the deck or rise, the hose winds in, and the ramp comes down last. About 11 seconds.
- **Landings go by gunship and boarding parties by shuttle.** When a mission waits for the other craft, the terminal turns amber: "Needed: Attack shuttle". The shuttle doesn't appear by herself any more when you call a boarding party.
- The game remembers which one is on the pad.

**Landings**
- When your troops can go down to a world, the call at the holotable says what waits there and has two buttons: **To the hangar** and **Auto-resolve**. To the hangar takes you to the gunship. There you pick who goes, they run aboard, she flies out of the mouth, and the ride goes on from there.
- **Missions with several jobs** (raids, prisons, siege guns, cities) are planned at the gunship too, and the first team runs aboard there. The teams after it fly straight on from job to job, as before.
- **Another regiment's fight** starts in the hangar as well, and you pick which detachment goes. It used to be the best one, unasked.
- On your own landings the war is on hold until they have gone. You can walk around, look at your men, change the detachments and save in the meantime. The call can be read again from the comlink or the holotable.
- A garrison that is attacked on your own world fights where it stands, straight from the call.
- **The squad pick** is down the left side now, so the ship stays in view beside it.

**The cutscenes** play in the new hangar. Both ships are right out of the mouth before the cut, and the shuttle's boarding scene has its cart and lamps where the new room has them.

- For other code: `HangarBay` builds the shell (`batch` merges what never moves, bay by bay), `ShipDecks` says what stands on the pad, `CraftSwap` is the swap (`begin`, `advance`, `finish`), `Game.pad_craft` which craft is in. `Muster.waiting()` has two new kinds, `ground` (`Game.ground_call`, saved) and `relief`; `Muster.lands(pid)` says if a fight starts in the hangar. In `main.gd`: `_to_hangar`, `_fly_down`, `_call_relief`. `CrewWalk.clear_hangar`, `make_way` and `pad_clear` move the crew.

## v0.147.2 (Dec 24): A dead guide light is glass, not a hole
In the prize's hangar a dead or failing guide light in the deck was drawn flat black whatever fell on it. In the pool of the shuttle's landing lights that was a black rectangle on the floor, right in the last shot. The guide lights are glass now: a dead one takes the bay's light like the deck round it, and a live one glows as before. The gunship's breach scene uses the same bay and gets the same fix.

## v0.147.1 (Dec 24): The landing's cameras fit a team of four
Detachments start at four men now, and filmed with four the landing had two faults that six men hid.

- **The leader's run out:** the men on their knees either side of his way were cut by the edges of the frame. The camera is further back and looks down her nose line, so they are whole in it, with four men as with eight.
- **The last shot** is from the far corner of the bay, low. Head on from the far wall, a spread line of four walked out of both sides of the frame. Now the whole line comes on down the bay, and she stands behind them with her hatch open and her lamps on.

## v0.147 (Dec 24): The shuttle scenes, note by note, and she stays to take them home
Casper went through the boarding and landing clips, and asked for "super high effort, animations to be smooth and natural looking and everything". His notes in his order, and what each one became.

**Boarding**
- **"They keep in the run position for a sec before grabbing":** each man comes off his run in short steps onto the boot the grab starts from, his hand already going up. **"When they turn around some of them clip through the wall":** the turn away from the rack is a recorded one that stays inside the wall's line.
- **"While the dude is holding his helmet it is clipping through his arm":** the leader wears his helmet from the first frame.
- **"All doing the exact same animation staring right at the camera, and they are clipping through the sides of the ship":** they come down her bay in single file (the aisle between her seats is 1.4 m wide). Each comes off his jog with a walk of his own and his own number of steps, looks somewhere of his own on the way (up at his handle, down at his seat, back at the hatch) and comes round into his place with a recorded turn.
- **"When the commander runs then walks up the ramp, the transition there is too sudden":** he walks the whole ramp at one brisk stride.
- **"Just dont raise and then extend and press, do it at the same time":** the press is one move of all of him, made as he comes round to the button.
- **"Ditch the helmet being put on here, just cut to someone looking like theyre securing their helmet":** we cut to him with both hands seating it, and leave as the second hand comes off for his handle.
- **"His hand is clipping through it, and his fingers dont wrap around properly":** the handle lies across the middle of his palm, fingers over the bar and his thumb round under it.
- **"Metal rods in their backs, and are all staring staight forward":** every man stands his own way under his handle (his weight on one leg or the other, a shoulder down, his head where he likes) and rides her sway loosely, like the men in the gunship.
- **"I want the same music from the LAAT to kick in too":** the gunship ride's music plays through the boarding, the crossing and the landing.

**Landing**
- **"Initially it clips through the roof":** with her wings spread she is 14.5 m tall and 32 m across, and the prize's doorway is 12 m by 34. She folds them outside and comes in low, a metre under the lintel.
- **"The troopers running out all run out the exact same way":** three different runs at paces of their own, each man in his own lane, each his own gap behind the one before. They run to the foot of her ramp and fan out from there in one even bend each. Some wait with the carbine across them and some with it up to the eye, and each watches his own arc. The camera gives ground before them as they come, so each man's run is there to see.
- **"Theres some glitching when the commander begins to run":** a move that had just started showed its first moment for one frame before it went to the right one. That is fixed in the rig, so it is gone from every cutscene.
- **"Once he takes a kneel, give a hand signal to the others, looking to his left":** on his knee he looks round to his left and sends them on with a flat hand, twice. His carbine stays in his right.
- **"The comms message should be after ... the other troopers in the background should start to move again, and he gets up and begins walking while he uses his comms":** they look round at his hand and get up one after another, some straight into a walk and some into a low one, carbines up in both hands. He is up after them and walking, two fingers on the comlink at the side of his helmet.
- **"Lets make it so it stays here so the guys arent stranded":** she does not leave. The last shot has them coming on down the bay, and she stands behind them with her hatch open and her lamps on.
- Found by measuring: bound for the flanks, the men used to leave the ramp over its sides near the top, and their bodies dropped half a metre in one frame. And a carbine carried from one pose to another now goes over on the line between his two fists (taken from the turn of his right hand, his left went under it and the muzzle went at the deck).
- The v0.133 cutscene sounds are all kept, at the new moments. Her take-off sounds are out of the landing.
- For other code: a run can be two curves end to end (7 points in `CineHangar._curve`); `TrooperRig.drive_to` seeks with an update, and `BOTH_HANDS` has the four new moves; `CineLaat.ride(..., knocks)`; `CineShuttle.OUTS`, `UPS`, `COVER` and `_comes_round`, `STANDS`, `BAY_WAYS`, `BAY_LOOKS`; in `tools/bake_moves.gd` `knee_signal`, `_rises`, `rise_go`, `rise_low`, `rise_comms`, `_fists`, `_to_comlink` (the `board` library has 20 clips).

## v0.146 (Dec 23): A strap across the chest, worn with the bandolier
Casper: "the strap going across them should also be present as well as the single strap that we made ourselves, any chance you can try your shot at changing the strap going across to see if we can make it look better".

- **Our own strap across the chest:** from the right shoulder down to the belt on the left, and up the back again. Two layers sewn together, a big buckle low on the chest, a ribbed pad on the shoulder and a clasp on the belt at each end. Every regiment has its own leather and stitching. The 77th's buckles are gold, the 100th's nearly white.
- **Everybody with the bandolier wears it too:** BARC troopers, heavies, paratroopers, the 38th's and 100th's officers, Pte. Bell, Sgt. Merrick, Cpl. Whisk and Commanders Bulwark and Talon. The bandolier lies on top where the two cross, both lie over an officer's pauldron, and the strap goes over the canister of the comm box.
- **Its own button in the armoury:** Chest strap, 15 credits, for the same armour as the bandolier. Wear both, either one or neither.
- **Your save:** a clone who had the bandolier has the strap as well, for free.
- **Buckles and pouches keep their shape** when a clone sits, crouches or runs. They used to bend with him.
- **The 91st's small "91" on the chest** is gone while a man wears a strap, and so is the red mark of the Recon paint. Both were half hidden under it.
- For other code: `cross` is the strap, `straps` still the bandolier. `Bodygroups.FITS` says which file lies over what. A new regiment needs `<reg>_cross_strap.jpg` too. A save has `pieces` (`Regiments.PIECES`): the next piece that has to be handed to clones in old saves raises it.

## v0.145 (Dec 23): Every ship class has a map of its own, and the first boarding is yours
Casper, after playing it on hard: "can we get a variety of ship maps depending on the ship we knock down, and how some layouts might be slightly different even if they are the same ship due to the way the commanders run them?", "make it forced that you have to do the first boarding mission and can't just auto skip it", "Make the auto resolve feature disabled on first boarding mission", "This first boarding mission I think does need to be a little bit harder" and "Would also be good to have Vale on comms during the first boarding mission to tell you that the consoles are a good source for getting things".

- **Six ship maps.** Munificent: one straight corridor. Recusant: the corridor turns twice. Providence: through the round operations room, or the long way round it. Subjugator: a corridor on each side of the ion cannon. Lucrehulk: everything goes through the cargo hold. A captured Venator: two long corridors joined in the middle, with the old crew's quarters.
- **Two ships of one class are never quite the same.** The map can be mirrored, rooms change places, and the crates, the lights and the posts are different. A ship keeps her layout, so a second try is on the same map.
- **Her commander's tactics** are on the card ("Tactics: Barricades"): By the book, Barricades, Guards the hangar, Guards the bridge, Early escape (he runs for the pods two rounds sooner), Extra strongboxes, Extra droids. A named admiral runs his ship the way he fights.
- **The first boarding is forced.** Send Hunker, Strip for parts and Auto-resolve say "Not on your first boarding", standing orders leave her alone, and she has no time limit. If it fails, the medics patch the squad up and you go again.
- **The first boarding is harder:** 9 droids for your 4 clones on hard (6, 7 and 10 on the other difficulties), about 5 before. The computer playing both sides takes her 39 times out of 40, with one clone down. In a LEGO Tracker campaign (parties of 8): 10 on hard.
- **Vale is on the comm** for it. He says the consoles are a good source for getting things, names each one when a clone gets near it, and logs what you do with it. He holds his tongue for kill shots, for the clones and while the droids move. That ship has a strongbox now too.
- **A new console, the ship's computer,** on every ship: Copy records (100 credits, 15% intel, once per ship, yours even if you fall back) or Track droids (every droid aboard on your display for 3 rounds). One of the two.
- **Later ships** are counted for squads of 4, 6 and 8, on every class. New clones on hard take a ship between 75 and 93 times out of 100 with 4, by class, and a frigate 88 times with 6. The number on the card is always the number aboard.
- **Fixed:** a droid commander killed by a detonator wasn't counted as beaten, and the squad could wait for him at the pods for ever. Droids no longer stand sunk into the grating along the walls. A droid rack is a whole rack, not a sawn-off one. The security console stands in the room, not half inside the wall, a console that has been used goes dark, and no blast turns the helm's desk into open floor.
- For other code: `DeckPlans` (`scripts/battle/deck_plans.gd`) holds the maps as rows of letters and the tactics, `ShipDeck.plan(ship, rng, habit)` turns them into tiles, `DeckLook` dresses the rooms, `DeckComms` is Vale. `Game.must_board(d)` is the first one. A new ship class needs one entry in `DeckPlans.SHIPS`.

## v0.144.1 (Dec 23): The clone in the class menu keeps his boots
- The big clone in Lockers > Classes stood too low from the second visit on, with the toe of his front boot cut off. He stands the same way every time now.

## v0.144 (Dec 23): Officers have a page in the class menu
The last part of the class menu: the merged classes of v0.140 and the officers' perks in the layout Casper picked ("One class at a time").

- **Lockers > Classes has an Officer tile** at the end of the row, behind a line, because it is no class: an officer keeps his own class and gets this on top. The page shows what each officer rank brings (aim, health, how many orders in a fight, a captain's double ship bonus), the order that goes with each style (point at one for what it does for the whole ship), his six perks, and your officers. Under the name: how many more soldiers until the next officer, or where to recruit when a post is open.
- **On an officer's Class tab** a line divides the four ranks of his class from the three of an officer.
- For other code: `ClassPage.pages()` is every tile, `ClassPage.OFFICER` the last. The words come from `Ranks`, `Officers.STYLES`, `BattleCommand.uses` and `Perks.officer_tree()`, so a changed number shows by itself.

## v0.143 (Dec 23): Story music that comes up slowly, goes round, and makes room, and tactical droids that count out their words
Casper, after playing it through: "The music doesn't really fade in when the Mixoo-1 comes into the cutscene during the opening", "When the generals are talking, the music is a bit loud", "the music cuts out after staying on the screen where the republic high command are talking to you", and "Let's make the tactical droids mumble sound a lot more logical and deeper."

- **The Mixoo-1 comes in on a slow rise.** The song takes six seconds to come up over that shot. Story songs used to start in one hit, at full level.
- **The generals are over the music now.** A story song sits lower while somebody talks, and lower still under a call on the holotable: 17 dB under where it was in that call. When only the picture tells the story it comes back up.
- **It doesn't cut out any more.** The song in that call is 64 seconds long and was played once. Every story song goes round now, however long you stay, and one song melts into the next.
- **Aboard ship too:** the music sinks a little while anybody talks to you on a screen (High Command, the commanders, the crew) and comes back when he's done.
- **Scenes that were silent have music:** the end of the war, won or lost, and the minutes after the Bastion is gone.
- **Tactical droids speak in syllables now,** not in hums: every one is the real one of the word, on an even beat like a machine reading a list. Half an octave deeper, slower, with more metal in it. A sentence steps down at its end, a question steps up, and the same line always sounds the same. Their noises in a battle are deeper too.
- For other code: `[music name 6]` comes up over 6 seconds, `[music stop 2]` dies away over 2. The names a story asks for (`mixoo`, `high_command`, `crew`, `scan`, `won`, `won_war`, `lost`, `fight`) and their tracks are in `data/music.json` under "story": one line there changes a song everywhere. `StoryMusic` (`scripts/vn/story_music.gd`) plays them. `"logic"` on a voice in `data/voices.json` makes it count its syllables (`Speech._reckon`). `Sfx.talk_over()` is what makes the ship's music step back.

## v0.142 (Dec 23): Fighter trails, and three things that went wrong in space battles
Casper, after playing it: "When im on the defence i cant use the venators 1 ability it glitches a menu.", "When it finishes the battle in space and hunker calls you back, he initially tries to raise you via comms and then his textbox cuts him off and he appears", and "lets also make the trails on the small fighers in space look better".

- **The fighters' trails are new.** One from every engine instead of one thin line from the middle: white-hot at the nozzle, then blue or red, thinning out to a thread. They bend with the craft, stay clear from far off, and go soft when they pass right by the camera. Every engine has a glow of its own. A craft that's shot down trails fire.
- **Long battles stay smooth.** After a few minutes the trails broke into bands, and bolts, flashes and explosions stuttered.
- **The Venator's 1 is Scramble:** it launches a squadron that waits in her hangar. With none aboard it did nothing, looked ready all the same, and the fleet panel jumped. Now it's grey with the reason ("No fighters aboard"), and pressing it says so at the bottom. Nothing jumps any more, whichever ability you use.
- **Short messages show in a battle,** at the bottom: "Aiming at her engines", what an order did, why a button is grey. They went to the war room's screen, where you couldn't see them.
- **Hunker calls you to the holotable over the comm only,** after a battle and when their fleet comes. His box used to open over his own call. The report waits until he has finished his sentence, and so does anybody else who wants a word.
- For other code: `CommandRoom.call_you(who, text)` is a call that stays until you come, `on_the_comm()` tells whether somebody is talking. `SpaceCombat.ability_problem(b, u, id)` is why an ability can't be used ("" when it can). In `SpaceFx`, times in custom data go through `Pool.put`, because the renderer keeps those in half floats.

## v0.141 (Dec 23): Ranks, worlds and ships take longer to win
Casper, after playing it on hard: "Also make it harder to rank up for each soldier." "Same with making reputation harder on planets, in just the first i see the reputation screen i can get it +60 with what stuff i have already." "Id like a bit more to take the venator to get the respected rank."

- **Ranks take about twice the XP.** Lance corporal: 8 (was 5), corporal: 13 more (7), sergeant: 19 (9), warrant officer: 25 (11). Officers: lieutenant 28 (15), captain 34 (17). What a fight gives is the same: 1 for standing at the end, 1 for the win, 1 a droid. LEGO Tracker clones too.
- **In fights** (the same four new clones through 30 missions, 18 times over, played by the computer): lance corporal after 3 (was 2), corporal after 8 (4), sergeant after 14 (8), warrant officer after 22 (11).
- **A rank he had before is half price.** A man who gives one up for another perk earns it back in about as many fights as before.
- **Worlds are won over in small steps, one visit at a time.** Market walk: -2 to +5, mostly +2 (was 5, 12 if they cheer). Officials: +4 (12). Relief convoy: +4 (10). The next visit to the same world is 3 hours later, whichever it is. Hearts and minds: +12 (16). Volunteer drive and Stay vigilant: +4 (6). Local voice: +2 (3). Heroes of the Republic: +2 (3). Liberation reels: +4 (10). Patrols: +1 every 8 turns, 2 sooner per Military Police, 4 at best (was 6 and 2).
- **Your home world starts at 20** (was 30).
- **Neutral worlds:** a broadcast is +10 every 8 hours, up to 45 (was +15 every 12, up to 60). A world claimed during the Call to the Outer Rim starts at 25 (was 45).
- **Somebody who does all of it, with the credits for it:** the first look at Chime's office takes home from 20 to 28 (it was 30 to 64). Friendly on turn 54 (it was at once), Loyal on turn 216 (36). A world just taken: Friendly on turn 162, or 90 with a patrol (36 and 24), Loyal on turn 306, or 252 (144). A world's mood drops back a little slower than it did, 2 to 3 points a day (4).
- **Ships: Respected takes 27, nine victories** (was 15, five). Known: 9, Feared: 54, Legendary: 90. A victory is still +3; ship of the battle, pirates beaten, boarders thrown out and a ship captured are +2 each. Droid ships' own levels are as they were.
- **What comes next is on the screens:** Chime's office has the next level behind the mood ("Next: Friendly at 40") and what every button gives, a ship's record says "Next level: Respected, 15/27. Victory: +3."
- **Campaigns already running** keep what they have: every man is as far along as he was, whoever waits for a free rank still waits, a Respected ship stays Respected, worlds keep their reputation.
- For other code: `RankRules.need_of(man)` is what this man needs (`NEED` is the table, `need(rank)` one row of it). `Holonet.VISIT_GAP`, `Game.patrol_rep_every(squad)`, `econ.rep_next(planet)`, `Game.SHIP_REP_WIN`. A save has a `pace` number now; `_carry_pace` brings an older one over once.

## v0.140 (Dec 23): Eleven classes, and officers have perks of their own
Casper: "Military police and riot can merge. Spotter and ARF can merge. Sniper and recon can merge", "I trust your judgement", and "Officers should have different perks in their officer ranks".

- **Three classes took in three others:** Riot Control is Military Police now, Recon is Sniper, Spotter is ARF. At every rank one of the two perks comes from the one old class and one from the other, so a clone can follow either path or cross over. These three have **two masteries** to pick from.
  - **Military Police.** Buttons: Stun Shot and Shield Up. Lance corporal: Close Quarters or Thick Plates. Corporal: Restraining Bolt or Quick Shield. Sergeant: Checkpoint or Shield Bash. Warrant officer: Nobody Gets Past or Immovable.
  - **Sniper.** Buttons: Sidearm and Sprint. Steady Aim or Pathfinder. Deadeye or Outflank. Headshot or Smoke. One Shot, One Kill or First Strike.
  - **ARF.** Buttons: Mark Target and Sprint, and the ARF's wide overwatch cone. Camouflage or Target Marked. Ambusher or Weak Points. Snare Mine or Fire Mission. Eyes of the Legion or Forward Observer.
- **Your clones move over by themselves.** They keep their rank, their armour, what they trained for and every perk that is still there. For a perk that's gone they get a free pick. Lessons and handbooks that were underway carry on.
- **Teachers:** Sniper is in Marker's handbook and in Cpl. Soi's. Either one opens the class, and once both are read they teach it together, 3 turns instead of 4. Soi's also opens the ARF armour. Both of your Coruscant Guard memories are Military Police now: the first opens the class, the second the heavy armour. The ARF class is in the 91st's manual, with the Spotter's perks in it, so that has a teacher at last.
- **Officers have three steps of their own,** the same for every officer, after the four of their class. A new officer arrives with every pick open: his class's four, and his first as an officer. Lt. Rook, Lt. Looker and Capt. Uro have these steps too.
  - **2nd lieutenant:** Command Voice (clones within 8 tiles: +5 aim) or Lead by Example (after a kill: whole squad +10 aim this turn).
  - **Lieutenant,** an order in a fight, once per mission: Send the Reserves (two more clones run in from the landing zone) or Do It Again (one clone has all his abilities ready again).
  - **Captain:** Battle Plan (first turn: whole squad 3 actions) or Payback (first clone down: next turn the squad has 3 actions and +10 aim).
- **The buttons in a fight** move closer together when somebody has eight or nine, and stay clear of End turn.
- For other code: `Classes.of(t)` gives the class a man is in today, `Classes.now(id)` what an old name is called now, `Classes.trade(t)` its name. `Abilities.class_buttons(cls)` is a list. `Perks.steps_of(t)` are all the steps a man has, `Perks.officer_tree()` the officers' three, `Perks.is_mastery(id)`, `Perks.RANKS`. Perks that found no place are in `Perks.SHELF`, still working, so one can go back in.

## v0.139 (Dec 23): The class menu: one class at a time
Casper: "The class menu in the armoury needs an overhaul it needs to be more user friendly and simple to understand, can we draft some screens/designs and i approve or not?" Out of three drafts he picked "One class at a time".

- **Lockers > Classes** shows one class: a big clone in its armour (drag to turn him), what it's for in a few words, its health, aim, move, range and damage as bars (green: better than a plain trooper), its button in a fight, and your clones who are one. On the right every perk with its words, rank by rank. All the classes are icons along the bottom, with a lock on the ones you don't have yet and how to get them under the name. Arrows, or left and right, go to the next.
- **Train a clone** is a button there: it lists who can learn it and how many turns it takes, and who can switch right now. Click one and he starts. Click one of the clones in the class to go to his page.
- **A clone's Perks tab is now his Class tab**, on one wide page. 1: every class as an icon, with a tick on what he can switch to and the turns the others take. Click one to see what it is, then Switch or Train. 2: his perks, one rank at a time, the two he can pick from side by side with a Pick button. Ticks on the ranks that are done, a star on what's waiting.
- **Swapping a perk** is on the card he passed on: the first click says what he loses, the second does it.
- For other code: `ClassPage` (`scripts/class_page.gd`) and `ClassTab` (`scripts/class_tab.gd`) name no class and count nothing: they show what's in `Classes.ORDER`, `Perks.tree`, `Training` and `Handbooks`. `PerkHex` has a file of its own, `PerkTree` is gone. `TrooperPanel.turn_to(tab)` opens the next clone on a tab ("record", "perks", "kit", "notes").

## v0.138 (Dec 23): Detachments of 4, then 6, then 8
Casper, after playing it on hard: "Only let detachments of up to 4 form to begin with, base difficulty around this, and make it so you can research or unlock some way to upgrade so you can bring another soldier with you, and eventually upgrade to the max of 8, maybe do the upgrades in two so the first upgrade allows you to then bring 6 and then the second upgrade to 8 per detachment."

- **A detachment holds 4 soldiers.** Two of Pte. Vale's projects raise that, on a new Research tab, Ground: Detachments of 6 (level 2, 5 hours, 400 credits, 40 supplies), then Detachments of 8 (level 3, 10 hours, 800 credits, 80 supplies).
- **Squad management:** a full detachment says "Squad full: 4/4". Click one of its soldiers, then somebody on the right, and the two swap places. Under the list: "Limit: 4 soldiers" and "Next: 6, research (Vale)". The list scrolls when there are many.
- **Fights are made for the number you can bring.** Fewer droids on the field, fewer reinforcements, one alarm wave instead of three at the cannons, a weaker shield projector and weaker tanks for smaller detachments. A world still holds as many droids as before: with the ones you fought gone, it's yours.
- **Won by the computer playing both sides, with brand new clones:** normal missions 93% with 4 soldiers, 98% with 6, 97% with 8 (the hardest is the cannons, 89% with 4). The big missions, three detachments of 4: base raid 90%, prison break 77%, siege gun 82%, city 85%. One detachment of 4 veterans flown from job to job: 92, 82, 90 and 65%.
- **The first mission** is Soi, Chime, Cider and Bell against three B1s and their commander. Vale and Marker stay with the ship, and Marker steps in when Chime goes back to his desk. Halves and Dumpling start a detachment of their own, Lt. Looker's team is four, and Crowe goes where there's room. Clones from Kamino come in fours, and a freed prisoner waits in the reserves when the detachment is full.
- **Older saves:** a bigger detachment stays together. The commander and the most senior soldiers go down, the others wait aboard, untouched ("Waiting Aboard: 4", a ship on their name plate). You can take men out of it, not put more in.
- **A boarding party** has the same limit. For 4 there are fewer droids aboard and one super battle droid at the bridge instead of two: a frigate is taken about 9 times out of 10. The first boarding is as it was. **Defending your own ship** has none: up to 8 of the crew fight.
- The landing screen's hostiles are the ones in this fight, and so are the bombardments ("Orbit: enemy. Bombardments: 1.") and the auto-resolve report. The reserves can't go on patrol: make a detachment of them first.
- **LEGO Tracker campaigns** keep detachments of 8 and boarding parties of up to 12.
- For other code: `TeamSize` (`scripts/team_size.gd`): `limit()` is the number, `landing(men)` who goes, in order, `room(squad)` the places left, `droids(n)` and `few(n)` a number made for eight clones brought down to size. `Game.join_up(army, men)` puts men into detachments with room, else the reserves. `Game.landing_team(field)`, `Game.swap_men()`, `Game.prize_room(deck)`. `Battle.heads` is what a fight is made for, `Operation.SHARE` the same for the big missions.

## v0.137 (Dec 23): High Command on a screen of its own, and the bottom line types itself out
Casper: "The call from high command UI and to pick which I go for is not like the UI or menus we currently have, lets fix it", and "The text at the bottom like "war clock paused" and stuff, i want to have a typewriting effect too".

- **High Command** is one screen in the blue glass. General Cross stands on the projector on the left, Commodore Tallis on the right, each with the order he has for you on a pane beside him: the world, the time limit, the pay, how many you've done in a row (every third pays half more). **Accept** and **Decline** are on the pane, for both at once if you like. **Show world** goes to it on the holotable. The grey list and the talk box are gone.
- An order you accepted shows the progress and the time left there, with **Call off** (asks once more, it counts as failed).
- Click either of them, or left and right, and he says what he wants. Space: all of it at once. Esc: hang up.
- The time left counts hours too ("4 days 23 h"), so a new order doesn't lose a day the second you take it.
- **Lines without a voice type themselves out**: the messages at the bottom ("War clock: paused"), your goal and who wants you on the walk screen, the tips in the first fights and in space, the depot's answers. Words that stay the same stay put, only the new end is typed. It never takes more than a second and a half.
- For other code: `Speech.caption(label, text)` types a line without a voice and says how long it takes. `HighCommandView` (`scripts/high_command_view.gd`) is the screen, `Directives.says`, `card` and `world_of` are its words. `Classes.CLASSES` has `short`, `job`, `icon` and `base` for every class; `Classes.stats(id)` is what a private of that class has in a fight, and the fights read it from there.

## v0.136 (Dec 23): Ground battles: pause, prisoners first, sharpshooter droids, wrecks that lie still
Casper's notes from playing it on hard.

- **Yellow means his turn is over.** "Make it go yellow so they know it will be the end of their turn." Blue tiles leave the soldier an action, yellow ones don't, also for a man with one action left or with steps saved.
- **Pause** in a mission: the Pause button top right, or Esc. Everything stands still: soldiers, blaster bolts, the droids' turn, the sound. In the menu: the goals, who is up and down, help (it opens at the ground battle page), load, leave.
- **The prisoner still has to be got out.** With the last droid down the mission goes on for as long as one of ours is locked up, on every mission with a cell. Top of the screen: "Enemy reinforcements: 4 rounds". When they run out more droids walk in, a bigger group each time (6 at most), and it starts again. **Extract** leaves without him: the mission is won, he stays behind.
- **A cell on any mission can be breached** by hand, not only on a prisoner rescue. And nobody frees a man through the corner of a wall any more: that left him free with his door still locked.
- **New droid: the sharpshooter.** A B1 with a long rifle and a red light. It looks for a place with a long clear lane, kneels, and goes on overwatch: a red cone, 30 degrees, 13 tiles. It sweeps the lane while it waits, and takes the shot itself when that is good enough. 3 health, 3 to 4 damage, weak within 4 tiles. Nobody gets shot by one he couldn't have seen: its light shows as far as it can shoot. You meet it after your first three fights, on any world that isn't loosely held; aboard ships there are none.
- **Overwatch cones** fold open when the droid is in its place (they were there while it was still walking), stay until the shot, and fade.
- **Droid commanders have 1 more health:** sergeants and officers, tactical droids, the general and the generals of the base raids.
- **Killed droids lie on the ground.** Each piece falls on what is really under it: a slope, a ramp, a crate, the deck of a ship. On Christophsis 94 of 100 pieces hung in the air, aboard ships some sank through the deck; now it's none, but for an arm leaning on something.
- Clones say something new when they get a sharpshooter.
- "Remaining hostiles: 0" once the area is clear, and the gunship says "last hostile" only if it is the last.
- Fixed: a fight left in the droids' turn went on by itself into the next one.
- For other code: `Battle.drop()` ends a fight with nothing coming of it, `pause_requested`, `Mission.after` (the job is done, somebody is still in a cell), `relief_in()`, `Battle.in_reach(a, c)`, `DroidKinds.lead(t)`, `DroidSharp` (how it thinks), `SharpRig` (how it looks), `OverwatchFans` (the cones), `HelpLibrary.open("Ground battles")`.

## v0.135 (Dec 23): Commander Greystar on the channel, and every regiment by its full name
Casper: "Lets keep greystar in instead, also make sure their full regiment names are displayed", and "Bulwark is doing a strange pose".

- **Commander Greystar has the 496th's channel.** Slater is out. Greystar wears his own paint off Casper's sheet, has his own voice, and what he says after Soi's rescue is as it was. If you flew that rescue, he knows who's calling. Running campaigns get him too, with the trust they had.
- **Full regiment names on every screen:** 38th Armoured Division, 496th Special Environment Battalion, 91st Headhunters Company, 50th Saberjowl Regiment, 100th Clone Company, 77th Expeditionary Fleet. On the channels, goals, orders, battle reports, lockers, Regiment button, research table, help and credits. In the lockers the armour says what it is ("ARC") with the regiment under it. When they introduce themselves they say it in full, and after that they talk like soldiers do ("the 38th").
- **Bulwark stands still.** The clip he had swung both arms behind his back every three seconds. Now he has his hands on his hips, Greystar has his behind his back, Talon has his arms folded or a hand on his chin, Myre stands at his ease or with one hand on his hip.
- **They move like people do** (Casper: "I want super high effort, animations to be smooth and natural looking and everything"). An arm that comes off a hip speeds up and slows down gently, one a touch before the other, and goes straight from the gesture back to where it was. The boots stay planted and the body keeps breathing. The head moves a little as he talks and turns to you. Measured on every joint: the worst snap was 3.9 m/s in one frame, now it's 0.1, and changing pose has none.
- For other code: `Regiments.title(reg)` is the full name for a screen, `Regiments.said(reg)` the short one for a spoken line (`REGS` in `scripts/bodygroups.gd` has both). `Bodygroups.outfit(kit)` is the regiment a kit belongs to. How each commander stands: `STANCE` in `scripts/contact_lines.gd`. **`PoseFlow`** (`scripts/battle/pose_flow.gd`) is what moves them: give it a rig and ways to stand, then `gesture(clip)`, `talking` and `watch`. Good for anybody you see close up for a while. New ways to stand: `walk/akimbo`, `walk/one_hip` (`ONLY=akimbo` bakes one of them with `tools/bake_walks.tscn`).

## v0.134.1 (Dec 23): Minks first, a marker on the right lift button, and no more "Got that, lads?" every time
From Casper's playthrough: "Make it so the first person you are told to talk to is Minks instead of everyone, or at least make it known that clones with "new topic" or "wants to talk with you" as we currently have it, mean that you can progress some story with them if you interact", "When you select lets begin, the commander Minks textbox doesn't get to finish what he's saying before it cuts to the cutscene", "When we start the space battle it says SGT Hunker wants you but the direction on the map point to the hangar, make them hover over the elevator button to actually lead to Hunker" and ""Got that lads?" lets get some dynamic voice lines, not all the same please."

- **Minks first.** The first goal in the hub is "Talk to Commander Minks", and he says so himself on the comm. Meeting the rest of the crew is an optional goal, and only once you've asked him for a few minutes.
- **What a gold tag means.** "New topic" and "wants you" are gone. A clone's tag, the comlink and the crew records now say which story goes on when you talk to him: "Main story: continue", "Side story: new" or "Personal story: new". Somebody you haven't met has no gold on him, only "Name: unknown". It's in the help library too, under Controls.
- **"Let's begin, Commander."** Minks answers first, and the scene waits until you've read him. Then the deck shivers: a low rumble, the view shakes a little, and the crew looks down at the floor and up at the hull, each in his own time. His lessons on the comm wait too, so none of them is cut in half.
- **The way to Hunker.** The marker always hung on the hangar's button. Now it hangs on the button that takes you there ("Lift up: cockpit, Main story: Sgt. Hunker"), and the arrow on that button turns gold and runs the way the lift goes. In the hangar, the mess hall, the medbay and the lockers it hangs on the way out. The goal says "Cockpit: talk to Sgt. Hunker".
- **On the way to the next job** the leader says something else every time: over 300 pieces that fit how the last job went and what the next one is. Sixteen clones have their own: Rook ("Loud's fine. Loud's faster."), Looker, Crowe ("I'd JUST sat down."), Finch, Vale and the others. Nothing comes back until forty others have been said.
- For other code: `HubAlerts.story_of(id)` and `topic(id)` say what a talk with him is, `CommandRoom.tremor()` shakes the ship (a line "!tremor" in a talk does it), `scripts/battle/go_lines.gd` (GoLines) has the leaders' lines, and `says` in `Operation.JOBS` is a list of endings now.
- Checked: a new campaign played from the first step in the hub to the scene, both answers; from the war room to Hunker, and the marker from every room; every line for length and doubles; a long soak of the crew walking about.

## v0.134 (Dec 23): Alarms and menus have their own sounds
All of them Casper's picks. The last big group: 45 sounds.

- **Ground battle:** your turn, the droids' turn, a droid spotted, a command post taken, goals done and lost, red warning, overwatch, slow motion on a killing shot, a target marked, aiming, picking a soldier, the droid calling for help.
- **Menus:** clicks, tabs, screens opening and shutting, a button you can't press, money spent, the holotable's map (zoom, a world, a ship, a course set), pause, game saved, the title screen.
- **News over the radio:** the call opens with what it is about: an attack, a building or ship that is ready, research done, a world won or lost. Everything else opens as a plain call and shuts with one.
- **Crew and ships:** promotion, perk picked, armour changed, a part fitted on a ship, battle won, battle lost.
- **One press, one sound:** a button that does two things plays the one that says more.
- Buttons made after a screen opened click too (many were silent), and a refused press says so.
- Not in yet, no good one found: the hologram on and off, a single spark, the military hangar alarm, a droid breaking, the clones' steps. New ones are coming for him to hear.
- For other code: `Sfx.screen(panel)` gives a panel its opening and shutting sounds; `button.set_meta("press", "ui_tab")` picks another click; `Game.deal(what)` runs a purchase and plays paid, done or refused; `NEWS` in `scripts/talk/transmission_panel.gd` is which news opens with what; `CLICKS` in `scripts/sfx.gd` is which sound wins.

## v0.133.1 (Dec 23): The title's salute, and a fireteam with five ways to stand
Casper on the title's last clip: "The end of Minks' salute into his at ease looks a little like the transition between animations isnt smooth, and when the squad is there they each take turns inspecting their weapons, have some standing a little differently, the commander taking helmet comms or something."

- **The salute** was cut off at his side and faded into the next clip, so the hand slid through his leg to his back at one flat speed. Now it's one move from start to end: the hands come out from behind him, the right one goes up, is held, comes down past the chest, rests at his side for a breath, and both go round behind him, the left one first. Every hand speeds up and slows down by itself. Vale has the same one, Hunker's goes from and to his hips, Chime's from and to his sides.
- **The fireteam** is five now, and no two stand alike: Minks out front, two fingers on the helmet's comm and the other hand behind him, Rook looks his rifle over, Marker takes aim, Bell stands guard with the rifle across his chest and looks round, Cider has his on his shoulder and a hand on his hip. Each faces his own way a little.
- **Bell** by himself also stands guard some of the time.
- For other code: a new clip library `title` (`salute`, `salute_hips`, `salute_idle`, `comms`, `guard`, `shoulder`; `tools/bake_moves.gd`, `godot --headless --path . -s res://tools/bake_free.gd -- title`). A rig only has it if `TrooperRig.libs` says so. `CineMoves.note` and `rifle` take a clip of any library ("title/guard"). In `bake_moves.gd`, `palm_of` reads back where a hand is in a clip, `hand_from` takes it from there without a snap, `evenly` keeps it from rushing the bends.

## v0.133 (Dec 23): The cutscenes have their own sounds
All of them Casper's picks.

- **Gunship ride:** her engines from outside, the wind through the doors inside, and the one fades into the other with the camera. The bay rattles on every jolt, the men's rifle checks are muffled like he asked, the green light has its sound, near and far thunder.
- **Hangar, gunship and shuttle:** engines starting, carbines off the rack, helmet on, switches, ramp down and shut, boots landing off a jump. The attack shuttle has her own start, take-off, landing and cabin.
- **Story scenes:** the chip hurts, memories flash in, the stasis pod opens, the ship shakes when she is hit. Every place has its background: rain in the street on Coruscant, the angry crowd at the steps, wind in the canyon, the ship's rooms.
- **Red alarm:** you hear it far off in the ship for as long as the light pulses.
- Skipping a cutscene takes its sounds along.
- Fixed: a sound that had ended could still be told to pause later (an error in the log, nothing you'd see).
- The hangar alarm is still the old one. A new one is coming for him to hear.
- For other code: `CineShot.beds` = `[[from, till, sound, dB, fade in, fade out]]` are a shot's loops; `CineStage.hush()` when it is cut short; `PLACES` in `scripts/vn/vn_player.gd` is what each story background sounds like.

## v0.132 (Dec 23): Attachments cost credits: rank and class parts too
Casper, asked whether the parts that come with a rank or a class should stay free: "Those should cost too."

- **A promotion or a new class brings no attachments.** A new sergeant's pauldron is 30 credits, a signaller's visor, comms and antenna are 65. The armour of a class still comes with the class, and so does the paint.
- **Another set of armour comes bare.** He puts on what he has: a pauldron he owns goes with him into ARC armour.
- **"Class and rank kit"** on the Kit tab (it was "Reset to rank kit") tries on what men of his class and rank usually wear, with one bill for what he hasn't got.
- **Bought is his for good:** back down a rank or into another class, he keeps it.
- **Everyone you have keeps what he has on today**, and so do the parts his rank or class gave him. Whoever joins you later (from Kamino, out of a cell, an officer, a transfer) keeps what he arrives in.
- Story clones keep their own gear, a found skin its own parts, and LEGO campaigns still pay nothing.
- For other code: `t.locker` is what's his (it was `t.owned`), `t.body` what he has on. `GearShop.issue(t)` before anything changes his rank or class.

## v0.131.1 (Dec 23): Soi directs calmly
Casper on the gunship loading clip: "Soi just does too much pointing there, slow it down you dont need him to be so vicious with it, and his body leans into it too much, I want him to look natural and less like his hand is guiding his body, but I dont want his legs to stand up stiff as well, find a balance."

- **Two gestures where there were five,** and unhurried: he points at the door and holds it, brings his hand back before his chest, puts it out again open, and lets it down for a breath. The loop is 5.4 seconds (it was 3.8).
- **His arm stays easy:** elbow by his side, the arm never thrown out straight, a soft pointing hand and a relaxed open one.
- **His body does one slow thing of its own:** his weight settles onto the leg nearer the door a little before his hand goes up and goes back as it comes down (4 cm, the hip over that leg a little higher, his knees giving with it). His chest is 6 degrees round to the door for as long (it was 17, with every jab), and he hardly leans. No heel coming off the deck.
- **In the scenes:** the close shot opens a moment before he points, and he never leaves off with his hand just started for somewhere. The move is played a little slower to fit the party (never faster than 1.08).
- **The same move at the attack shuttle's ramp.**
- For other code: `direct_on` in `tools/bake_moves.gd` (`GO_LOOP`, `GO_REST`, `GO_BACK`); `CineHangar.directs(here, t_go, t_seen)` fits it (`DIRECT_FIRST`, `DIRECT_NOT`, `DIRECT_RATES`); a "stand" stretch takes a `rate` now.

## v0.131 (Dec 23): Your ship sounds like a ship, and the YouTube rain and wind are out
Casper went through the second round of sounds; everything here is his pick.

- **Every room has its own background:** war room, corridor and bunks, medbay, mess hall, hangar, reactor room, cockpit. They fade into each other as you walk through.
- **Things make their noise where they stand:** the holotable hums, the consoles tick, the bacta tank bubbles, the medbay has its quiet machines, the pot bubbles in the galley.
- **Doors** open and shut with a sound each. The lift has doors of its own and a ride you hear.
- **Boots:** softer ones for you, quiet ones for the clones walking past. Cloth moves when somebody sits down or stretches.
- The clones' jobs (torch, hammer, broom, crates), the spoon and the mug are recordings now.
- **Rain, heavy rain and sandstorm are free recordings.** The ones from YouTube are gone.
- **On the ground:** bolts on droids, armour and dirt, shields breaking, the stun zap, B1 steps, softer clone steps, dragging a wounded man, a new medkit, the war far away under a clear sky.
- **In space:** fighters' guns (droid fighters and gun platforms have their own), a fighter blowing up, fighters leaving the hangar, a big ship losing power, one of yours lost, and darker hyperspace jumps.
- Still to come: cutscenes, alarms and menus.

## v0.130.1 (Dec 23): The 77th's bandolier is black
Casper picked "All black" out of brown, a black strap and all black: strap and pouches are black now, the buckles stay gold. Everybody in the 77th wears it, Pte. Bell too.

## v0.130 (Dec 23): The shuttle everywhere a boarding goes
Casper on the landing clip: "lets make it so it stays here so the guys arent stranded. And replace the LAAT model in the mission with the shuttle". (That she stands in our own hangar for the call was the coordinator's call, his to change.)

- **Boarding fight:** the attack shuttle is parked on the deck where the small gunship was, wings up, ramp down, nose to the room. Withdraw says "Withdrawing to the shuttle".
- **Our hangar, boarding call:** the shuttle stands in the gunship's place until the party has gone. The pick opens at her ramp, titled "Attack shuttle". The gunship is back afterwards.
- **Room for her:** the fuel cart, a case and the ammo boxes go against the walls while she is in. The crew keep out from under her, and the deck hand stands by her ramp. You can walk round her on both sides.
- **She only changes when you are not looking:** when you come into the hangar, or behind a cutscene.
- **One word in five lines** (drafts, Casper's to change): the pilot's call ("a shuttle can fly straight in"), the prize card ("I'll put a shuttle in her hangar"), Hunker's prize call ("there's a shuttle in her hangar"), Rook's bad news ("back on the shuttle") and the caught admiral ("in the back of the shuttle").
- **Still to come:** the landing scene still shows her flying off. That goes with his other notes on the scene.
- For other code: `ShipDecks.craft_in(info, shuttle)` swaps the craft, the props and the solid boxes (`SHUTTLE_AT`, `SHUTTLE_SOLID`, `CARGO_ASIDE`); `CommandRoom.craft_check(unseen)` decides when; `CrewWalk.clear_hangar(yes)` and `_shut(place)` keep the crew clear; `ShipDeck.parked_shuttle()` is the deck's prop (the plan's prop kind is still called "laat").

## v0.129.1 (Dec 23): The title's clones stand and move properly
Casper on the new title screen: "Main menu looks good but what the fuck is minks doing lmaoo", and: "The animation where rook inspects his rifle and then goes back to his idle pose with the gun up needs to be smoothed out, the transition is very sudden".

- **Minks** was pointing at a table that isn't there. Now it's at ease with a salute, or arms folded.
- **Rook** looks his rifle over a bit slower and brings it down in one move, about a second, into the same way he stood before. The rifle stays in his hands on the way. Soi and Bell do the same.
- **Every other move too:** about a second to get back out of it (it was a fifth to half a second), and a salute and the hand on the helmet's comm are a little slower.
- **Out, because they look odd without somebody there or up close:** Hunker's laugh and thumbs up, Chime's call and wave, Cider's talk and stretch, Vale's empty hand, kneeling, and the reload (the rifle jumped in it).
- **In:** arms folded, hands on the hips, at ease with a salute, Chime with a hand on the helmet's comm. Everybody with a rifle looks it over or takes aim.
- **The fireteam** no longer does everything in step: Rook checks his rifle, then Bell does, while Marker and Cider take aim.
- For other code: `walk/parade` is `walk/at_ease` with his weight on both feet (`tools/bake_walks.gd`). `TrooperRig.settle` is how long a man takes from the end of a gesture back into the way he stands (0, as everywhere else: as before). `CineMoves.rifle` can hand the rifle back earlier and slower (`leaves`, `over`).

## v0.129 (Dec 23): Pte. Bell wears the bandolier
Casper: "Yeah give bell the bandoiler".

- **Pte. Bell** has our bandolier on, in the 77th's colours, with the rocket launcher on his back.
- **The 77th's two white chevrons on the chest** sit a hand lower on the gold stripe while a man wears the bandolier. The strap used to cover them, with one tip sticking out.
- For other code: while `straps` is on, `Bodygroups.tex_prefixes` tries "<prefix>strap_" first (`77_strap_armor.jpg`, `77_bell_strap_armor.jpg`), so a regiment can have a second sheet for under the bandolier.

## v0.128.1 (Dec 23): The crew records' board comes into focus
Casper: "Crew records looks a bit too high definition on the wall, can we make it look a little fuzzed or less like you can see them in 4k hd until you interact or get closer".

- From down the corridor it's an old hologram screen: soft, lined, one colour of light, with a band that rolls down it now and then.
- Stand in front of it and look, and it comes into focus in about half a second. Walk past and it stays soft.
- The screen you open with E or from the comlink is as sharp as before.
- For other code: `scripts/records_board.gdshader`, uniform `focus` 0 to 1. `RecordsBoard.looked` is set by whoever does the looking.

## v0.128 (Dec 23): Space battles you can hear
The sounds Casper picked for space, plus one crash gone.

- **Hits:** shields crackle where a shot lands, bare plating booms, torpedoes leave with a thump and hit with a clang. A ship's shields go down with the heavy slam he asked for.
- **Flak** bursts where it goes off, not where it was fired.
- **A big ship going up** is an enormous, deep blast that rolls on for seven seconds, in battles and in the story's scenes.
- **Hyperspace:** ships slam in with a deep hum after, and leave with a thump, sucked away (his words, both of them).
- **Up close** you hear a big ship's engines, and fighters that shoot past the camera. A ship hit by an ion cannon crackles until she has power again.
- Escape pods, a planet's shield coming down, "power to shields" and repair crews have a sound of their own. Under it all: the quiet of space.
- Nearly everything is quieter the further off it is.
- **Crash fixed:** about ten seconds after a big ship had blown up, once her wreck had burnt out, the whole game closed if you were still watching the battle. It was there since v0.60.
- Still the old sounds, or none, until he has picked: fighters' guns, a fighter blowing up, fighters leaving the hangar, a big ship losing power, one of your ships lost. (The big guns stay as they are: his pick.)

## v0.127 (Dec 23): Our own bandolier for everybody, and the three packs are out
Casper: "I don't want the other packs in the game, I only want the weapons, unassigned, and droid packs in the game from him", "we can use the bodygroups from the packs ... just have to texture it to be our own", "Keep all of the pieces but use our own new bandoiler model that looks way better. Give the rocket to the ordanance guy in the 77th that we have", and "make sure that bandoiler model is standard for our bodygroups from now on".

- **Our own bandolier** (a sling over the right shoulder with three pouches and a buckle) is on everybody who wore the old chest strap: BARC troopers, heavies, paratroopers, the 38th's and 100th's officers (spec ops too), Sgt. Merrick and Cpl. Whisk. It lies on top of an officer's pauldron. Every regiment has its own leather, pouches and buckle.
- **Pte. Bell carries the rocket launcher**, in the 77th's gold and blue-grey, where his backpack was. He lays it down beside him to eat and to sleep.
- **The 327th's, 212th's and 5th Fleet's clone models and paint are gone from the game,** and the 16 old portraits with them. Its files are about 175 MB lighter. Whoever wore them in a save, or comes from a tracker unit with one of those names, wears the 77th's of the same class.
- **Three pieces of theirs stay, painted from scratch for every regiment:** the comm box with its aerial, the ammo clip on the shoulder and helmet comms with one aerial. All three can be bought in the Armoury whatever his regiment, and so can the launcher (under Backpack, for Standard and Engineer armour).
- **A man is only seen in what his armour can take.** A piece picked for one set (the launcher, the bandolier, one-aerial comms) stays in his locker while he wears a set it doesn't go with, and it's back when he changes again. Armour that's still locked, or not for his class, doesn't show either.
- Fixed: a man who left the ship while he was asleep left his helmet and pack behind by the bunk. Nobody eats at the seat in front of the mess's crate any more, his pack stood inside it.
- **Credits page and README:** only what's in the game is on them. The design sheets of the 505th, Uro, the 38th, 151st, 496th and Commander Flocke need no credit (Casper).
- For other code: `straps` is the bandolier and nothing else (`sash` is gone), `gear` the comm box, `clip` the shoulder clip, `comms2` the one-aerial comms (with a visor only, `Bodygroups.comms_rule`), `back: "rocket"` the launcher. The pieces are in no kit's file: `Bodygroups.add_parts` hangs them on, `tools/bake_pieces.gd` makes them. A new regiment needs `<reg>_bandolier.jpg`, `_comm_box`, `_shoulder_clip` and `_one_aerial`. `Regiments.carry_over` changes an old save before anything reads it. `TrooperRig.put_down` lays what a man took off his back on the deck.

## v0.126 (Dec 23): Ground battles sound like battles
Casper: "could you do an extensive sound effects overhaul, find some good effects yourself and run them by me for things were missing or have placeholders currently and ill let you know if theyre good or not". He listened to 199 sounds with a few options each and picked them one by one. This version has the ones for ground battles; the ship, space, cutscenes and menus follow.

- **Every gun has its own shot:** pistols, the sniper's rifle, B2 wrist guns, droidekas, turrets, the tank's cannon, the stun round, the rocket launcher, the gunship raking the field. The clones' rifle and the droids' E-5 stay the ones he chose before.
- **What a shot does:** bolts that miss go past you, shields ring, cover breaks, men fall, lamps shatter. A detonator is armed, bounces and goes off; shells scream in before they land.
- **Out on the field:** boots and B2 steps in time with how fast they go, droidekas rolling and unfolding, compound doors, slicing, lockers, generators that hum until somebody shuts them down, hover tanks, burning wrecks, the riot shield, the tow cable.
- **Every world has its own weather:** blizzard, jungle rain, ash, light desert wind, thunder close by and far off. With a clear sky you hear the night, the fog of Umbara or the city under you.
- **Not the same sound twice in a row:** most have two to six recordings that take turns.
- Loops went back to their start after a fifth of their length (the gunship ride, the ship's hum). They play to the end now.
- A battle's rain went on aboard the ship after the fight. It stops with the battle now.
- Many blasts at once are loud, but they don't break up any more.
- Not in yet, because no option was right: bolts hitting droids, armour and dirt, a droid falling apart, shields breaking, the stun zap, B1 steps, dragging a wounded man. The old sounds stand in for those that had one.
- Everybody who made the sounds is on the Credits page.
- For other code: `Sfx.play_from(name, node, at)` plays from a bare place, `Sfx.loop_at` hums from one, `Sfx.fade_out` ends a loop. A new moment gets a name of its own; until its file is in the folder, `Sfx.STAND_INS` says what plays.

## v0.125 (Dec 23): The regiment channels
Casper: "can we start work on a menu you can find somewhere in the hub, itll be where you can get chime to contact the commanders of regiments to see if they have any work for you", "I want to be able to view relations", and "there to literally be two types of missions". The names are his too: Bulwark, Slater, Talon and Myre.

- **The terminal:** the desk behind Chime in the war room has five small projectors now, one for each regiment. Whoever takes your calls stands on it as a hologram. Press E, or ask Chime for "one of the regiments". Chime calls, the commander comes on, and you see how he feels about you and what he has for you. The fifth channel is empty.
- **Four commanders,** each with his own voice, armour and way of talking: Bulwark (38th) is cheerful and loves his tanks more than his men, Slater (496th) finds nothing "that cold", Talon (91st) says a name and a place, Myre (50th) has seen it all and won't talk about it. None of them forgets that you outrank him.
- **Missions to command:** 13 of them, three or four each. The 38th's have a TX-130 beside you or a crew to get back, the 496th's are fought in a storm, the 91st's start with the droids unaware, the 50th's are in jungles and swamps and on foot. Two of their men come along. No space battle: fly there, order Assist.
- **Men to borrow:** 12 jobs. Pick one to four men for five to nine turns. They come back with experience, sometimes wounded; the right classes run half the risk. Who is away is listed in Squad management.
- **Relations:** New, Known (+25% pay), Trusted (their armour, and now and then a corporal who wants to join you, perks not picked), Allied (support in a fight of yours), Brothers (one joint operation each: city, siege gun, base or prison, with three of their men on every job). Too many times "no" or not turning up, and a regiment goes silent. One favour nobody asked you for wins it back.
- **Armour comes midway now:** the first fight beside the 38th, 496th, 91st or 50th opens their channel, and their armour comes at Trusted. The 100th still send theirs right away. Campaigns from before keep what they have.
- The 38th's tank in a city assault needs the 38th to be talking to you.
- Both sides played by the computer, eight times each, a mixed detachment of eight: 7 or 8 wins of 8 on nearly every job, 6 in the swamp and in the 38th's city. Somebody who says yes to nearly everything is Trusted after about 55 turns and Brothers after about 170.
- A tank of the 38th can be lost on any map now, not only in a city: she blows up and burns, and Bulwark has something to say about it.
- A clone you free joins you too when a man of another regiment opened his cell.
- New men from Kamino never get the name of one of the other regiments' men (two Hatches in one fight), or of a man you've lent out.
- Dev menu, Armour: open the channels, let one call, relations up and down, lent men home.
- For other code: `Contacts` (`meet`, `rel`, `step`, `silent`, `add`, `help`), jobs in `contact_jobs.gd`, words in `contact_lines.gd`.

## v0.124.1 (Dec 23): High Command only asks for what can be done
Found while checking the opening for dead ends (v0.121.1): some of General Cross's and Commodore Tallis's orders couldn't be completed, and running out of time cost you the streak. Rewards, deadlines and waits are as they were.

- **"Free prisoners":** a prisoner freed on a mission counts now, and so do a prison break, one freed beside another regiment and a rescue fought by the computer (before, only men freed by capturing their world did). There's always somebody to free, and Cross says on which world.
- **A prisoner rescue won by shooting every droid first:** the man in the cell walks out and joins you. Before, the report said "Prisoner extracted" and nobody came. The report names who you freed.
- **The ordinary mission on a prison's world** (one detachment, no prison break) is a rescue too.
- **"Get intel":** never on a world you know all about. Getting to 100% any way you like counts, droid terminals and the 496th too.
- **"Win the orbit":** only where they have warships. If those have left by the time you're there, besieging the empty orbit counts.
- **"Hold an orbit":** winning one counts, however you won it.
- **"Destroy a flagship":** counts too when you shoot it down as it runs.
- **An offer for a world you've taken since** makes room for another one. An order you had accepted for it counts as done.
- Saves with one of these open are put right when the clock runs, or when you open the High Command channel.
- For other code: `Directives._fits(kind, world)` says if an order can be done (every new kind goes in there), `_is_so` if it's done already. `Directives.on_event("rescued", {"planet": name})` counts a freed prisoner without a call over the radio. `Mission.make(world, kind)` sets what the next fight there is about.

## v0.124 (Dec 23): Crew records, redone
Casper: "lets also redo the crew records screen to be somewhere else to access, not tied to an NPC, and so that it shows the story progress for everyone who has a story and a tip if they need, redo the menu and screens there".

- **Where:** a board on the corridor wall by the bunk room (E), or the Crew records button under the comlink (Tab) from any room. Uro only talks now, his desk is gone.
- **Left:** the main story and all twelve men with a story. "!" in amber: something new to talk about. "?": not met yet. A bar for how far his story is, a tick when it's finished.
- **Middle:** the man himself, head to boots, with his job, where he is right now and your friendship. Talk calls him on the spot, "Go to" takes you to his room.
- **Right:** every step of his story: chapters, missions, handbook, memories, with a tick, an open box or a lock, and the tip under it: "Friendship needed: 25. Now: 10", "Opens in 3 turns", "Opens after: the outpost on Anaxes". What you haven't reached stays "???".
- Under it, once he has been in a fight: fights, won, kills, first fight.
- **Main story:** seven chapters with a picture each. The goals of the one you're in have the same buttons as in the war room.
- Men who fell keep their page, and what you missed with them is marked.
- The board on the wall shows the same faces and bars, live.
- For other code: `scripts/crew_file.gd` (CrewFile) works out every step and tip, `crew_records.gd` is the screen, `records_board.gd` the board. A new man with a story goes into `CrewFile.ORDER`.

## v0.123 (Dec 23): The Military Police carry their rifles aboard
Casper: "make sure anyone with the military police role usually carries their rifle while in the hub".

- **Anyone whose class is Military Police** has his rifle in both hands wherever he stands and wherever he walks, lift included. It goes by the class he has now: train a man and he fetches one from the rack, make him infantry again and it goes back. Nobody aboard starts as one, so it's Pte. Marker, Pte. Bell, Pte. Crowe or Lt. Looker (and Halves and Dumpling once they're here).
- **On watch** he stands with his back to the wall and his eyes on the room. He nods while he talks, like Cpl. Soi. Marker stands beside the bed in the medbay instead of sitting on it.
- **To eat, sit down, work or sleep** he hangs the rifle up on the way, on the rack that's least of a detour, and takes it down again afterwards. So does a wounded man. It never goes on his back.
- **The racks:** the carbines in the war room, the locker room and the hangar can be taken down now. Each rack keeps a peg free for every man of the police. In the war room they hang at one height, with the pistols under them.
- Fixed: a man whose next stop was on another deck than the place he was going to rode the lift up and down for ever.
- For other code: `CrewGuard` (`scripts/crew/crew_guard.gd`) has who, where and which rack; `info.pegs` of a room are the rifles that come off (`RoomDressing.peg_at`); `room.aboard_as(id)` is the trooper a man of the hub is in your army.

Checked: four of them for over an hour and a half of their day, with dinners, bunks, jobs, a wounded one and one changing class: a rifle is in his hands or on his peg, never both and never neither, and in their hands 85 to 90% of an ordinary day. Hands, arms and rifle measured against their bodies at the racks and in all four walks. All 39 places they stand watch at looked at. Hub, walking, dinner and all 76 chats without a fault.

## v0.122 (Dec 23): Attachments cost credits
Casper: "I want it so the attachments on troopers, you have to buy them now, with credits, you have to buy them per trooper."

- **Every attachment has a price**, in the lockers next to its name: 10 for pads, a kilt or an ammo pouch, 15 for a rank plate, holsters or a shoulder clip, 20 for a sun visor, binoculars, a rangefinder, an arm antenna or straps, 25 for comms or a backpack, 30 for a pauldron, a kama, chest gear or an ARC backpack, 40 for the comm box, 60 for a jetpack or a jump pack. A mission pays 60 to 120.
- **Try it on first.** Click a part that isn't his and he puts it on in the middle of the screen. A card under his kit lists what he's trying on, with "Buy" and "Take off". Nothing is spent until you press Buy. Parts that need each other go on the bill together (comms with the sun visor, the ammo pouch with a pauldron).
- **Bought once, for him alone.** After that he puts it on and takes it off for free, on any armour that takes it. If he's killed, it's lost with him.
- **Free:** armour, helmet, paint, hair and beard, and every part that comes with his rank, class or armour set, for as long as he has that. A sergeant still gets his pauldron, a signaller his visor and comms. The card says when a rank on his way up brings the part anyway.
- **Old saves:** what a man had on is his. Story clones keep their own gear.
- **LEGO campaigns:** nothing costs anything there.
- Your credits stand at the top of the Armoury.
- The kit list stays where you scrolled it when you change a part (it jumped back to the top each time).
- For other code: `GearShop` (`scripts/gear_shop.gd`), `t.owned` on the man; `GearShop.issue(t)` when someone hands you a man with a look of his own.

## v0.121.1 (Dec 23): The first building can't go wrong any more
Casper: "I found a bit of a softlock, I build some stuff on the orbit when I needed to build on the surface of anaxes to progress, can you make it so its guided so this mistake doesnt happen to anyone else".

What happened: the first mission waits for a building on Anaxes' surface, but the Orbit tab was open too and nothing said it doesn't count. No credits come in during the opening, so after satellites and mines there was never enough left for an Infirmary. (The one way out was a Hutt loan at the supplies desk, which nobody mentions.)

- **Orbit is shut until the droid fleet is beaten.** They're the ones up there. The tab has a lock and says why.
- **The goal says what and where:** "Anaxes surface: build an Infirmary" (tracker campaigns: a Republic Dock). Its button opens the right tab, with the card in amber. On any other tab an amber button takes you back. Any other surface building still counts.
- **Never too broke:** what you're short of for that first building, scrap from the outpost pays. That goes for credits spent on research, supplies, intel or ship parts too.
- **Saves that are stuck get going again** when you load them. What you built in orbit stays yours.
- Minks (after the outpost) and Rook say it as well: one building, down on the surface, the orbit's still theirs.

The other guided steps, checked for the same thing:

- **"Hold Anaxes":** its button opened the Surface tab for satellites and mines. Now it opens Orbit, with both cards in amber. Without the credits for either it isn't asked of you. Once their fleet is there, the goal says so (it kept saying "arrives in 1 turn").
- **"Destroy the gun platform"** came back for ever if your ships were set to guard their spot: they never flew over to it. Now they do, and a fight won on time counts.
- **A siege could stand still for good** without a word: Separatist yards built new guard ships under your fleet. They don't any more, and warships that turn up over a world you're besieging start a battle.
- **A ship that's besieging** has a "New orders" button. It couldn't be told to relieve a regiment there without flying off and back.
- **"Construct 1 building" in the hunt for the logo** counts orbit slots too. Every world has one pad and Anaxes' is taken by then, so its button now opens a world with room.
- **A loaded game stood still** at some steps (the frigate boarded, no goal, nothing happening) until you pressed Space. They move on while paused now.
- **The outpost, lost with a small detachment** and the rest of the men in the reserves: you go back to the gunship and can pick others, instead of the same few men for ever.
- **The full scan:** with the Mixoo-1 in flight Cider says she has to be parked first (his answer never showed). In old saves where he has fallen, the medic who stands in for him does the scan.
- **The regiments' calls and the Emberwake's story** play again if you quit in the middle of one. They were lost for good.
- **F9 during a hologram call** locked the command room until you restarted the game. The clock and quicksave keys wait for the scene now.
- For other code: `Prologue.build_goal(world)` is what the planet screen points at, `Prologue.orbit_shut`, `Prologue.salvages`, `Prologue.MOVES`, `Game.build_supplies`, `ChipStory.build_spot`, `Muster.choice`, and the goal acts `open_orbit` and `open_build`. `room.build_requested(world, tab)` opens a world on a tab.

## v0.121 (Dec 23): A hologram on the title screen
Casper: "Lets also redo the main menu when you start the game to fit in line with the UI we have now, we can update the cahracters animations to make it look cleaner now, dont have to have them just spinning", and: "I'm thinking a hologram that rotates and turns off and on, every time it turns on something new is there, the LAAT, the Mixoo-1, Commander Minks, different each time on the right side of the main menu".

- **The title is the ship's war room now**, dark and empty, with a planet in the window and the holotable on the right. The room gives a little as you move the mouse.
- **A hologram stands on the table.** It builds itself up from the lens, turns for about ten seconds, sinks back and goes out, and the next one is always something else. The whole room lights up and goes dark with it.
- **21 of them:** the LAAT, Mixoo-1 and Minks come first after you start the game, in any order. Then the rest of the crew, four of Dawnbreaker Company together, the Venator, the attack shuttle, ARC-170, V-19, Y-wing and TX-130. A tactical droid, a droideka and a vulture droid show up in red.
- **They do things:** Minks briefs or salutes, Rook checks his rifle or takes aim, Hunker laughs or gives a thumbs up, Soi kneels, Chime is on his comlink, the shuttle folds its wings down, the droideka unrolls and raises its shield. Most have two or three, picked each time. They turn slowly while they face you and quicker past their backs.
- **Click:** the next one. **Drag:** turn it by hand.
- **The menu** is a pane of the blue glass with the pause menu's rows: Continue (says the turn and when you saved), New campaign, Load game, Link tracker (says if one is linked), Credits, Quit. Amber is the row you're on; the arrow keys, W, S and Enter work too.
- "Play without a tracker?" is in the glass too, and Esc closes it. The difficulty page stands in the same room.
- The version is in the corner.
- For other code: `TitleScreen` (`scripts/title_screen.gd`) is the room and the menu, `TitleHolo` (`scripts/title_holo.gd`) the hologram: a new one is a line in `CLONES`, `CRAFT` or `ENEMY`. `MenuTile`, `TitleCast` and `StarField` are gone.

## v0.120 (Dec 23): Wounds come along to the next job, and the 38th's tank
Casper on teams that are flown on: "Yeah keep their wounds." And on the city's tank: "I'd like all armoured type things to be linked to jobs with the 38th Armoured Division we have."

- **Flown on means wounded:** in all four missions with several jobs a team that goes on to the next one lands with the health it had left. Whoever was bleeding out still goes to the medbay, and grenades, medkits and the rest are filled up aboard as before. Fresh detachments are worth bringing now.
- **A medic pays off:** the medkits he still had after a job go to whoever is worst off on the way (3 health each). The card between two jobs says how many, and how well the next team is: "Next up: Bravo (6/8 men, health 71%, LAAT from: Gate breach)". The battle log says it again when they land.
- **One team can still do it alone.** Both sides played by the computer, 160 missions of each kind, eight veterans flown from job to job: they take the city 43 times in 100 (46 with their health back every time), the siege gun 72 (74), the prison 74 (79) and the base 80 (83). Three fresh detachments of new clones win about 4 in 5.
- **Auto-resolving a whole mission** was a good deal harder than playing it. The droids hit a bit less there now, so the two are about as hard.
- **The TX-130 is the 38th Armoured Division's:** white hull, a tan hood with the two white stripes of their helmets, black plates with a tan edge like their kama, and their spanner badge on both sides and on the open hatch. Every TX-130 in the game wears it, also the ones parked on battlefields and the knocked out one on Christophsis.
- **Her crew is on the radio:** Hatch, Tread and Gauge, the three from Christophsis. They say hello when you land with them, have something to say about what they hit, and get out in one piece when she's knocked out. She stands in your squad as "38th TX-130".
- **She comes once you've met the 38th** (their mission on Christophsis, or their world captured). Until then a saved bridge brings a supply truck: one more of every grenade, medkit and other item on both jobs, and two charges a man for the droid tanks. The plan says which one it will be, and the leaders on the comlink too.
- For other code: `Operation.lack(t)` is how much health a man brings less, `Operation.tank(test)` whether the 38th comes, `KillTalk.tell(tank, what, delay)` lets the crew speak (`KillLines.TANK`). `tools/paint_tank.py` paints the tank.

## v0.119.5 (Dec 23): The ship screen's slots fold out
Casper: "in the ships menu when I go through the weapons, defence, and special slots theres no fold out animation for the menus, lets spice it up there a little".

- The slot you click folds out while the open one folds shut, with a light along the edge that moves and a small spring at the end.
- Its choices slide in one after the other and their icons pop up.
- The ship turns a little to show the part it's about, the line reaches out to her hull again and a ring goes off where it lands.
- About a third of a second, and you never wait for it: you can click a choice or the next slot while it's still moving.

## v0.119.4 (Dec 23): Every short rank has its full stop
Casper: "Capt Uro is still read like that, not Capt. Uro in his above head box, make sure all the ranks are like this".

- Capt., Lt., 2nd Lt., Sgt., Cpl., L/Cpl., Pte., Cmdr., Maj., WO., Gen., Adm. and Cmdre. everywhere: the boxes over their heads, the story scenes, fights, the radio, lists, reports, the Armoury and the help library.
- The Armoury and the crew lists write "Cpl. Soi" too, where it was "CPL Soi" in capitals.
- For other code: `scripts/ranks.gd` is the only place that spells them now. `Ranks.called(trooper)` gives "Cpl. Soi", `Ranks.shorten("Captain Uro")` gives "Capt. Uro", and Cast's `short` is made from the full name.

## v0.119.3 (Dec 23): Hands behind his back, and Soi's rifle while he talks
Casper on Vale: "his hands need to be a tad closer to his body", and on Soi: "when he does this animation where he holds his other arm his rifle gets all weird, can we make it so he only does that animation if hes not holding his rifle?"

- **At ease** (Vale, Minks, Uro): the left hand rests on his back now (it hung 8 cm behind it) and the right one lies round it (it was 15 cm away). Minks walks with his hands behind him too, and they come in closer there as well.
- **Soi with his rifle in his hands** only ever stands watch. No gestures while he talks, no sad or sore way of standing, no job: they all turn his chest and take the rifle with it. He nods along instead. Once it hangs on the rack he moves his hands like everybody else.
- Wounded, he leaves the rifle on the rack.
- Nobody else aboard carries one, but the rule holds for any man who does.
- For other code: `CrewWalk.armed(man)`, `CrewWalk.nods(id)` before a gesture, `CrewBody.nod()`. `LAID["at_ease"]` in `tools/bake_walks.gd` is for standing, `"behind"` for walking.

Checked: a line from him every second and a half for 17 minutes (well, wounded, in mourning), four of them with the rifle in his hands: never anything but the watch then, 210 nods. Hands measured against his back; hub, walking and all 76 chats without a fault.

## v0.119.2 (Dec 23): Soi directs with his hand, and the step up is quicker
Casper on the gunship loading clip: "The clones boarding look fine", "Soi keeps his fingers and hand in the same position while his body moves the entire time, not quite sure why hes swinging his whole arm around rather than just directing, he does a little kick with his legs as well", and "The step up that the troopers do is a bit slow and it causes a little bit of traffic there".

- **The leader's "go, go, go!"** is a move made for him now, not a recording of a man waving traffic. His boots stay where they are. His elbow stays up towards the door, and his forearm and hand send them in: back by his shoulder and out at the door three times, no two alike (a flat hand, a short one, a pointed finger that he holds and jabs twice), then an open hand out to the next man and in again.
- **His fingers move with it:** easy by his shoulder, straight as the hand goes out, one finger for the point, open to the man coming, curling as the hand comes home.
- **His body goes with it without leaving the spot:** his weight goes over his left boot and into his knees as the hand goes out, hips and chest turn towards the door, the other heel comes a little off the deck, and it all comes back as he reaches for the next man.
- **The same move in the attack shuttle's boarding scene,** where he has his helmet under the other arm.
- **The step up onto the gunship** is played faster (0.7 seconds instead of 0.9), and the man behind a leaper follows sooner. The two who step up are 0.84 m apart at the door, not 0.67 m. Six men are aboard 0.8 seconds sooner.
- For other code: `direct_on` in `tools/bake_moves.gd` (a loop of 3.8 s in the `board` library; its notes `out` and `hold` say when his hand is out); `CineHangar.directs(here, t_go)` is a leader's stretch by a door, `DIRECT_LEAVES` the moment of the move he leaves off at. The two traffic recordings (`board/wave_on`, `wave_more`) are still in the library, unused.

## v0.119.1 (Dec 23): Dialogues stay on the screen
Casper: "with other dialogues, it goes off the screen, can we fix that, maybe look at making the textboxes a tad smaller".

- **The dialogue box** keeps its foot where it is and grows upward, so the last answers are always there. Before this, 33 of 68 conversations ran off the bottom.
- **It's smaller:** a smaller portrait, flatter answers, and five or more short answers stand in two columns. The longest list there is (Commander Minks, eight answers) takes less than half the screen.
- Arrow keys go left and right between the columns, number keys go up to 9.
- Hunker's calls in a space battle grow upward too.

## v0.119 (Dec 23): The attack shuttle takes the boarding party
Casper: "once you select your detachment the alarms will start blaring with the lights in the hangar, we cut to the troopers grabbing their weapons off the wall fast paced, and then the squad leader rushing them onto the Nu Class shuttle", and for after the loading: "the ship lands in the enemy bay ... the clones rush out and assume defensive positions ... press his comms and the shuttle flies off, then we cut to combat". Asked which door: "Nose ramp".

- **Boarding a prize goes by attack shuttle now.** The gunship keeps the ground missions. Pick the detachment and three scenes play, then the fight.
- **In our hangar (about 36 seconds for six men):** the klaxon goes and red beacons sweep the deck. The first four pull their carbines off a rack on the wall; any more come from aft with theirs. Their leader waves them up the nose ramp with his helmet under his arm, follows them in and shuts the hatch with the button beside it. The pilot wakes his switches, and they light up in his lenses. Close on the leader's helmet going on, then on his hand taking the handle overhead. The pilot again, the throttle, and she lifts with the men swaying in her bay. From the deck we watch her go out through the doors.
- **The crossing:** her side on in space, wings coming down, the prize burning ahead of her. The fight loads behind this view: it stays as long as that takes, and the corner says "Loading".
- **In the prize's hangar (about 27 seconds):** she comes in through the blast doors and sets down. The pilot presses a button, the ramp drops, the men run out and go down on a knee in an arc. Their leader walks down the ramp looking his carbine over (close up), runs out to them and drops to a knee, puts two fingers to his comlink, and she lifts, turns over their heads and flies out. Cut to the fight.
- **Your own detachment plays it:** whoever leads it does the leader's part, from one man to eight. A leader by himself skips the rack.
- **New in the hangar:** a rifle rack on the port wall, forward of the cargo.
- **New sound:** a hangar klaxon (`hangar_alarm`).
- **The model:** "Imperial Nu Class Attack Shuttle" by bennyboi (CC BY 4.0), with a hatch, ramp, legs, troop bay and cockpit added and Republic paint. In the README and on the Credits page.
- Not changed yet: the hub still parks the gunship for a boarding call and says "Gunship" there, and the cockpit's line still says a gunship can fly in (both in the TODO).
- For other code: `CineShuttle` (`scripts/cine/cine_shuttle.gd`) has the three shots `shuttle_embark`, `shuttle_transit` and `shuttle_land`; `AttackShuttle`, `ShuttleCockpit` and `PilotSeat` are the model's own kit. An entry of `Cinematic.play` can carry `tick` (called every frame it is on screen) and `hold` (while it answers true the shot stays past its seconds). `main._shuttle_out` strings the three together and has `BattleLoads` read the fight behind the first two. `CineHangar.stage(..., craft)` builds the hangar without the gunship, its path stretches take `began` and `slope`, and `CineHangar.move_at` is public. `ShipDecks.arms_rack` and `rack_slot` are the rack.

## v0.118 (Dec 23): Take the city: win the bridge, clear the streets, storm the command post
Casper: "build mine first then reuse the setup for the rest". This is the fourth and last mission with several jobs: one to three detachments, you pick who does what, and teams are flown on to the jobs you leave empty.

- **Bridge capture:** the bridge over the canal is wired with three charges. Walk out on it and disarm them before the droids notice (two actions each, one for an Ordnance trooper). Once the alarm goes you have four rounds left, then they blow it: the bridge comes down piece by piece and everyone on it goes into the water with it.
- **Street fight:** two droid tanks between the house blocks. A tank marks the ground its next shell lands on, and you have your turn to get out of there. Its armour takes 1 off every blaster bolt, it can't hit anyone right beside it, and every clone carries one charge to stick on its hull (8 damage, 12 from an Ordnance trooper). Stun it and its next shell doesn't come.
- **Command post:** a round building on the square, with a marked zone around it. Three rounds with more clones than droids in the zone and the city is yours. The hologram over the roof turns from theirs to ours as you go.
- **Our own tank:** save the bridge and a TX-130 comes over it. It stands with your team in the streets and on the square: you pick its target every turn. Lose it in the streets and it isn't on the square.
- **How one job changes the next:** a bridge saved quietly means a tank and streets that don't know you're coming; a bridge that's gone means no tank and two droids on the way from round 1. Streets you lose send one of their tanks to the square.
- **Every world has a town of its own now:** streets with pavements, crossings and street lamps, house blocks with lit windows round the whole field, a canal with a stone edge (dry on the desert worlds, lava on Mustafar), each in the world's own stone and light. A house between you and the camera fades away until you look from somewhere else.
- **Where:** a droid world with a mission with several jobs is a base, a prison, a siege gun or a city now, never the same twice in a row.
- How hard it is (both sides played by the computer, squads of six to eight): three teams of new clones take the city about 5 times in 6, one team of eight veterans on its own a bit more than half the time.
- **The camera over the shoulder** knows tanks: it looks past them, never from inside one, and your TX-130 has a view of its own, over the turret.
- Put right on the way, for every mission: a team no longer lands under the guns of a droid turret, fire support and detonators hit something big wherever they land on it, floodlights no longer grow out of machines, "Use their cameras" no longer hides again what you could see anyway, charges stop beeping when the fight is over, and the planning screen suggests a team for every job it can.
- For all missions with several jobs: a team that comes in short (men lost on the job before) meets fewer droids, one for every man missing, at most four.
- For other code: `CityView` (`scripts/battle/city_view.gd`) builds the town and has the tanks (`TankRig`) and the bridge; `BattleView._floors` is a tile's own height above the ground (the bridge, the canal, the kerbs); a mission kind with `city` = canal, streets or square gets its map from FieldMap, `tanks` puts droid tanks on it, and `edge.armour` ours.

## v0.117 (Dec 23): A credits page with everybody on it
Casper on "a credits page on the main menu with every artist on it": "Yeah sure".

- **Credits** on the title screen: twelve parts (music, concept art, clones and droids, ships, planets, skies, battlefields, aboard the Mixoo-1, sounds, animations, fonts and effects, and the game itself), each person with what they made and where it is in the game. A click opens their page or the work's own.
- **Licences:** what CC BY, CC0 and the others mean in a few words, and the texts of Godot, the fonts and the borrowed code, which have to travel with the game.
- **Everything checked:** each model, song, sound, texture, sky, font and animation was held against the list. Added what was missing, in the README too: the makers of the clone and droid models, the photographers behind Poly Haven's rocks, grounds and skies, two maps by Solar System Scope, Carnegie Mellon's recorded moves, the people whose designs our regiments follow, Inigo Quilez's noise in the stars and the burning wrecks, and links for the old space skies.
- For other code: something new by somebody else is one line in `scripts/credits.gd` and one in the README; `python3 tools/check_credits.py` says when either is missing.

## v0.116.4 (Dec 23): The gunship loading scene on recorded moves
Casper on the last one: "Sois lower half does not move in the slightest, his hand is bending backwards im pretty sure and his elbow bends but his arm doesnt", "The soldiers jump in and turn super weirdly", "the dude sitting down moves over slightly and looks around to see his troopers boarding instead of standing there so stiff", and "instead of doing that little jump onto the gunship, have some step up, have some jump differently".

- **The leader** waves them aboard with a recorded traffic wave: his whole body is in it, he shifts his feet, points at her door, sweeps back and beckons over his head. His rifle arm stays low at his side with the rifle. When the last man is in he runs for the door himself.
- **Four ways aboard, no two men of six alike:** a running leap, a second leap with the knees tucked, a step up onto the sill, and a second step up off the other boot. Leapers sprint with the rifle in both hands, steppers slow to it with the rifle in one.
- **Turning into their places:** each man walks a step or two down the bay and comes round on a recorded about-turn or quarter turn, his boots held where they tread. The turn begins facing the way he comes, so nobody swerves first.
- **Landings give:** a man coming down onto her floor sinks into his knees and comes up again. One still rising off a step slows into standing.
- **The man sat in her door** looks round at them, shuffles over to make room and watches them in (the clips Casper called "perfect").
- **Order:** the men for the far places go in first, so nobody squeezes behind a man who is turning. A man who steps up comes a little later behind one who leaps.
- For other code (`scripts/cine/cine_hangar.gd`): a man's way is a list of stretches, each a recording (`clip`), a clip slid along a curve (`path`) or a stand. `WAYS_IN` holds the four entries with their boot marks, `PLANS` who does what, `TURNS` the turns. `CineSteps.Feet.frame(dt, down)` can be told which boots a slid clip has down.

## v0.116.3 (Dec 23): Developer menu: where the skins are hidden
Casper: "Make an option in the dev menu to highlight the spots where you find these skins as well".

- **Highlight the hiding spots** (developer menu, "Secrets aboard"): a beam of light and a name with the room and the distance on every spot, through the walls. One on another deck shows at the lift that takes you there, one behind you at the edge of the screen. A skin you already have says "Found". Click it again to turn it off.
- **Fixed:** the Sharpshooter could be out of reach when clones stood in front of him. He can be taken from further off now, whoever stands there, and no figure can be taken through a wall from the next room.

## v0.116.2 (Dec 23): Two more skins to find: the Sharpshooter and the 341st
Casper: "Yeah lets just add those as easter eggs too".

- **Sharpshooter skin** (white and lilac, red macrobinoculars, an antenna on his arm) and **341st skin** (white and teal), both after @SmacksArt's drawings. Each is hidden in a place of its own aboard the Mixoo-1, and comes up on your screen like the 9th's.
- **The Sharpshooter is a sniper's.** Find him before you have the class and you see what you've found, marked "Needs: Sniper class"; he is unlocked, with a reveal of his own, the day you learn it. The 341st is a trooper's, yours at once, and a whole company can be set to it.
- For other code: `"class"` on a regiment in `Bodygroups.REGS` ties a skin to a class whatever its model (`Handbooks.kit_classes()`), and a find can stand on the main deck too (`"deck": "hub"`). The developer menu has them all under "Secrets aboard".

## v0.116.1 (Dec 23): Their own shuttle on the docks
Casper picked "Grey and blue" for the Separatist shuttle (our own model, from the shuttle thread). She stands on the docks of every base raid now, in place of the ministry shuttle in droid colours.

- **At her real size:** 14.4 metres, tail to the landing pad with her ramp down, her nose out over the edge of the field. The land keeps its rocks and trees off the ground she stands on.
- **Never in your way:** with the camera on her far side she turns into a see-through outline of light, so you always see who is on the pad.
- **The escape:** the commander runs up the ramp, it shuts behind him, she lifts off, folds her legs and flies away over the edge of the field, with the camera on her.
- For other code: `SeparatistShuttle` has the ramp, legs and engines; `MissionView.berth(mission)` is the ground she needs; `BattleView.watch(at, ...)` keeps the camera on something that moves, for the end of a fight.

## v0.116 (Dec 23): The 9th GICC skin, and secrets to find aboard
Casper: "add it in the game as an easter egg you can find in the hub somewhere", and "a system where if you find that easter egg it will have the model spin around on your screen in the middle and show a little like 'item unlocked' or something, kinda like those gatcha games".

- **The 9th GICC skin** (General Infantry Combat Corps): a trooper and an ARF, after concept art by inksans_fan2166. It's hidden somewhere on the Mixoo-1. Nothing in the game points at it, it only glints now and then. Where it is isn't written here either.
- **Item unlocked:** what you pick up comes up in the middle of the screen as a dark shape turning faster and faster, then a flash and there it is, with its name, whose concept art it is and which skins came with it. Drag to turn it yourself, E to go on.
- **In the Armoury** it stands with the other armour you've unlocked. A skin for a class waits until you have that class, also for a clone who came aboard with it, and gets its own reveal the day you do.
- **A new game** starts with plain and 77th armour and nothing else (checked for every clone aboard and for a new one).
- For other code: a secret is one line in `Finds.LIST` (`scripts/finds.gd`) with where it stands, and `"find"` on its regiment in `Bodygroups.REGS`; `"only"` lists the class models a regiment comes in and `"painted"` keeps a skin exactly as it was painted. `UnlockReveal.open()` shows anything in that list. The developer menu can find it and hide it again.

## v0.115.1 (Dec 23): Smoother joins in the boarding moves
Casper on the second film: "Theres a strange clip at the end of picking the weapons up into the idle", "a small clip between him walking with the rifle and then starting the animation to inspect it", "could wrap his fingers around the helmet a tad more".

- **Rifle off the wall into standing with it:** his left forearm flipped half a turn over at the end and the rifle jumped 12 cm. Both gone.
- **Walk into checking the rifle:** the rifle jumped 13 cm in one frame. It moves across over 0.3 seconds now, and back the same way.
- **Checking the rifle:** his left forearm turns with his hand when he pulls the slide.
- **Helmet:** his fingers curl round its sides.
- For other code: `CineMoves.rifle()` hands the rifle over smoothly by itself (`TrooperRig.gun_lead`). `drive_to()` in the "hub" set stops a clip in its last frame, so the next one gets the blend it asks for, and places the rifle after the clip, not a frame behind.

## v0.115 (Dec 23): Siege guns: knock out the shield, plant the charges, hold off the counterattack
Casper: "build mine first then reuse the setup for the rest". This is the third mission with several jobs: one to three detachments, you pick who does what, and teams are flown on to the jobs you leave empty.

- **Shield assault:** the gun has an energy shield, and its projector stands under a dome of its own. Blaster bolts, rockets and blasts stop at the dome from both sides; men and droids walk through, and a thrown detonator rolls in. So you either fight your way inside, where the droids outside can't hit you either, or bring men with detonators. An Ordnance trooper is the best one for it. The dome's edge is a bright line on the ground, a bolt that goes wide splashes on it, and it flickers out when the projector goes.
- **Gun demolition:** one gun, four tiles by five, with three places for a charge: turntable, ammo lift, power feed. Droids pull a charge off again unless one of yours stands beside it (they can't if an Ordnance trooper set it). Once all three are on you have the rest of that turn to get everyone more than three tiles away, and then the whole thing goes up. If the shield job failed, the dome is still over it and there is no fire support from orbit.
- **Counterattack:** hold the ground beside the burning gun for seven rounds. Hold it, and no droids come back for that world for 40 turns. Lose it, or end the mission before it, and a droid army lands there and has to be beaten again. If the gun is still standing you are covering a retreat instead: hold, and the droids learn nothing from the attack.
- **Where:** a droid world with a mission with several jobs is a base, a prison or a siege gun now, never the same twice in a row.
- How hard it is (both sides played by the computer, squads of six to eight): three teams of veterans destroy the gun nearly always, new clones about 4 times in 5, one team of eight veterans on its own a bit more than half the time.
- The plan now also marks a detachment with an Ordnance trooper as good at a job.
- Fixed on the way: a rock or a wall could stand inside the generators of the power station. "Extra droids, round 1" at a landing zone came in round 6. Flight Suit, Hold the Line, Thick Plates and the commandos' shield did nothing against a cannon blowing up. A droid stopped by a mine or a watching MP still pulled a charge off (or switched a generator on) from where he stood. The gunship perks worked with enemy ships overhead on a quiet job. Jobs you auto-resolved didn't show what they paid. A world with captured men of yours is always a prison now, also when it was something else before.
- For other code: `Mission.shielded(a, b)` says whether a shield is between two tiles and `Mission.under(c)` whether a tile is under one, a kind with `core` or `big` gets the projector or the gun from FieldMap, `"counter": true` in `Operation.OPS` is a mission whose last job decides if droids land, and `planets[pid].calm` is the turn until which nobody counterattacks.

## v0.114.1 (Dec 23): Casper's notes on the boarding moves
Casper liked the man shifting over in the gunship's door, the pilot and the stop onto one knee: those are untouched. The rest of his notes:

- **Rifle and helmet out of step with the hands:** both go by the clone's own clip now, so they can't run ahead or lag. A clone who was held still before a clip also started it up to 0.07 seconds late, in jumps. The rifle comes off the wall quicker, and his face no longer shows through the helmet as it goes on.
- **Walking with the rifle:** it's across his chest, not down at his belt, with both elbows at his sides.
- **Walk into a run:** he leans as far as his run does and no further, his head stays over his shoulders, and the rifle is clear of his knees.
- **Comlink:** his two fingertips are on the grey square on the side of his helmet.

## v0.114 (Dec 23): Moves for the boarding scenes
Casper: "You can find more animations/recording if you need them added to assist with animations". Fifteen new clips for the gunship's and the shuttle's scenes, in `assets/anims/shuttle.res`. The scenes themselves come next and use them.

- **Off recordings of real people** (Carnegie Mellon 127_04 and 127_05): a walk that breaks into a run, and a run that ends on one knee with the rifle up.
- **Worked out by hand**, because nobody has recorded them: the man in the gunship's door shifting over and watching his troopers climb in (two clips), a rifle snatched off the wall, a helmet put on with both hands, a hand up to the handle, two fingers on the comlink, the rifle looked over standing or walking, a walk with it low in both hands, and four for a pilot (hands on the sticks, his switches overhead and ahead, one button, the throttle).
- For other code: a clip says in its metas when a hand is on something, where the rifle or the helmet is, where every button is and how far he goes. `CineMoves` (`scripts/cine/cine_moves.gd`) reads them: `helmet()`, `rifle()`, `note()`; `CineSteps.root_at()` the last. `tools/bake_moves.gd` makes the clips, through `tools/bake_free.gd -- shuttle`.

## v0.113.1 (Dec 23): Recorded moves for the cutscenes: the tools
Nothing new to see yet. This is what the gunship loading scene is being rebuilt on (Casper on the last one: "Sois lower half does not move in the slightest", "The soldiers jump in and turn super weirdly").

- **Recordings that carry where the man went:** `tools/bake_free.gd` can take the hips' travel and turning out of a recording and keep it beside the clip (`"root": true`). `scripts/cine/cine_steps.gd` plays it back: the clone is moved the way the recorded person moved, so a step up, a leap or a turn about is the real one.
- **Boots that stay where they tread:** `CineSteps.Feet` holds a standing boot to its spot (`TrooperRig.put_foot`), also on a sill higher than the step in the recording.
- **Left and right changed over:** `"mirror": true`, for a recording whose right arm does what our left one must. The rifle is in the right hand.
- **Eleven new clips** (`assets/anims/board.res`, off Carnegie Mellon's motion capture): a traffic wave with steps, two step ups, a climb up, two leaps, about-turns both ways and quarter turns.
- **Two clips worked out by hand** (`assets/anims/shuttle.res`): the man sat in a gunship's door shifts over and looks round.

## v0.113 (Dec 23): Prison breaks: cut the power, free the prisoners, hold the landing zone
Casper: "build mine first then reuse the setup for the rest", and "Yes a failed job makes the next one harder". This is the second mission with several jobs. It plays like a base raid: one to three detachments, you pick who does what, and teams are flown on to the jobs you leave empty.

- **Power cut:** three generators around a station, and all three have to be off at the same moment. Shutting one down is silent, but any droid that reaches it switches it back on, unless one of yours stands beside it or a Signaller locked them out. Or wreck it: that is for good, and everyone hears it. Five rounds after the alarm their backup power comes on and the job is lost.
- **Cell block:** a prison against the base's back wall with three cells in a row. Get all three men out and bring them to the exit. With the power cut, the cells stand open, the lasers and the wall lamps are dark, the turrets are off and droids see 40% less far. Without it every door has to be sliced or blown.
- **Extraction:** hold the landing zone for six rounds until the gunship is there. The men you freed fight beside you with borrowed blasters. How many of them there are, and how many droids come after them, depends on the cell block.
- **Who is in the cells:** your own men first, if that world holds any (a world with your captives on it is always a prison), then clones of other regiments. They join your smallest detachment on the mission, up to eight men, then the reserves. In a tracker campaign strangers are flown home for 120 credits each.
- **You can stop after the cell block:** the button says how many get out without anyone to hold the landing zone (half).
- **Where:** a droid world that has a mission with several jobs is a base or a prison now, never the same twice in a row. A Separatist general always has a base.
- How hard it is (both sides played by the computer, a squad of seven): veterans take the prison nearly always, new clones about 5 times in 6, and one to two of the three prisoners get home.
- **Fixed: no new garrison on a world you have just won.** The droid factories sent fresh squads to their emptiest world, and that was often the one your men were standing on, waiting for it to change hands. Counter-attacks, holdouts and relief fleets still come.
- For other code: a job in `Operation.JOBS` can have `own` (its own words, rounds and pay over the `Mission.KINDS` row it uses), a mission in `OPS` has `held` (prisoners) and `chief` (their commander), `edge.dark` is a place without power (`BattleView.dark_place()`), and a unit with `aground` is down there already and doesn't jump out of the gunship.

## v0.112 (Dec 23): Every text reads like stats
Casper: "Say all these things that you do less like a sentence and more like stats or more human sounding", and on the mission box: "no need to say how many visible", "only say hostiles if intel has been provided", "say remaining hostiles: unknown or 6".

- **The mission box** is a title, tick boxes and numbers: "Prisoner rescue", then Breach cell, Free prisoner, Extract to LAAT, then "Remaining hostiles: 6". Without intel on that world it says "Remaining hostiles: Unknown". Intel means 25% on the world, one of your own worlds, or a clone reading it off a console during the fight. All seven missions work this way, and boarding fights too.
- **The landing screen** says Mission, Location, Objective, Squad size and Hostiles, with the same rule.
- **Hints, hover texts, descriptions, buttons, reports and log lines** in the whole game are "Label: value" or two or three words, starting with the verb: ranks, squads, ships, planets, the dock, research, logistics, orders, the armoury, the holonet office, the Senate, space battles, perks and classes.
- **The help library** is a third as long: same 42 topics, 3,500 words where there were 10,600.
- **What people say is as it was.** Only the text around them changed.
- The aiming card in a ground fight sits under the mission box now, however many lines that has.
- A long goal in the goal list is shortened at its bracket now, where it was cut at the first colon.
- For other code: `Battle.foes_known()` says if the number may be shown (`counted` is set by a console), `Mission.goal_state()` gives `steps` and `stats`, and long goals put their extra words in brackets at the end.

## v0.111 (Dec 23): One detachment can do the whole raid
Casper: "if you dont have enough detachments or decide not to fill it for whatever reason, you can still run the mission but your one or two teams will be brought from their previous mission via LAAT to the next, and ones who were bleeding out are sent back to the medbay and dont come along to the next stage".

- **Every job gets done.** One you leave empty goes to a detachment that is flown in from an earlier job. The one with the longest rest goes: with two teams, whoever did the gate also does the docks. So one detachment is enough for a raid now, and any leader can take it.
- **Whoever went down stays behind.** Everyone who was bleeding out goes to the medbay after the job and misses the next one. The rest are patched up on the way (full health, utilities refilled). A team with nobody left on his feet can't go on: another one takes the job, or the mission ends there.
- **The plan** shows who is flown where ("LAAT from: Gate breach"), and you can give one detachment several jobs yourself. "Single detachment" is now "Standard mission": the ordinary fight instead of the raid.
- **Between two jobs** the card has "Medbay: 2" and "Next up: Law's Squad (4/6 men, LAAT from: Gate breach)". The last card has one line for every man, with his kills from all his jobs.
- **The ride there** starts at the comlink too: with nobody from another team to hear from, it was Command, and the leader tells his men where they're going next.
- How hard it is (both sides played by the computer, a squad of seven): one detachment takes the base about 8 times in 10 and gets the commander 1 time in 9, two get both 8 times in 9.
- For other code: `Operation.crew()` says who does which job and where they come from, `live.out` is everyone who went down so far. The rows in `JOBS` have `again` (what the leader says when his own team flies on) and no `skip` any more.

## v0.110.2 (Dec 23): A gunship for every detachment, "Got that, lads?", a taller hangar
Casper: "if i bring two dets I want two LAAT's to appear, dont need the close ups of locking and loading for both of them, just one, but id like to see the other LAAT's flying", and for the next team of a base raid: "a cutscene when we switch over to the next team doing their job of them closing the commlink like they do in the LAAT, and then the rest of that scene playing from there. But just start that scene from the commlink instead to make it seem like they heard everything, if you wanted include some overhead text saying 'Got that lads?' or something".
- **The flight has as many gunships as there are detachments still to land** (up to four in sight). They come out of the cloud behind yours, show through her open doors from inside the bay, sit past the men when the camera looks in at them, line up over her roof as it pulls back, and peel off after her into the dive, each in air of its own. The lock and load close-ups stay in yours.
- **The ride of a raid's second and third detachment starts at the comlink.** The picture clears from the cloud onto the leader's forearm with the set lit, the last team's word comes in over it in a box of its own ("on the comm"), he taps it off, looks up at his men and says his line over his head, typed and hummed like a line in a fight. Then the rifle check, the strap and the rest of the ride as before. The first detachment's ride is the whole one.
- The words are the raid's own (`Operation`, per job and how it went). With the last team's leader down, nothing comes in over the set.
- The ride's line counts everyone: "3 GUNSHIPS INBOUND // 21 ABOARD".
- **The Mixoo-1's hangar is 12 m high inside with a 10.5 m mouth** (it was 9 and 7.4), for the attack shuttle, which stands 9.8 m with her wings folded. The big lamps are stronger so the deck is as bright as it was.
- For other code: a shot can say lines (`CineShot.says`, drawn by `CineSay`); `LaatLoader.handover` and `CineLaat.drop()`'s "handover" have the list of what a ride can be told.

## v0.110.1 (Dec 23): Metal plates in the base's yard
- The yard and the landing pad have the same floor plates as the buildings now. They came out as white speckled stone, worst on Christophsis and Cato Neimoidia.

## v0.110 (Dec 23): Base raids: three jobs, three detachments
Casper: "lets say you need to infiltrate a base, you may have a team whos job is to slice the door, then the next det deploys to secure the area and the last det deploys to capture the landing docks to prevent him from escaping". And: "Yes a failed job makes the next one harder", "build mine first then reuse the setup for the rest".

- **A base raid is one mission with three jobs,** each fought by a detachment of its own on a map of its own:
  - *Gate breach:* a wall right across the field with a locked gate in it. Get a man there and open the lock before they call it in. A Signaller does it twice as fast. Too loud, and the gate is locked down for good after five more rounds.
  - *Base assault:* the yard behind that wall, with a command post and two more buildings. A man inside and no droid in there at the end of the round, and it's yours. This job wins the world.
  - *Dock capture:* their commander runs for his shuttle, with guards. He needs two rounds alone on the pad to lift off, and he can't with one of yours standing on it.
- **You pick who does what.** The plan opens when two or more detachments are over a walled base: the three jobs side by side, your detachments below. It starts with a plan that makes sense (a Signaller at the door, the biggest team in the base), so Launch is one click away. Auto-resolve does the whole raid, and "Single detachment" is the ordinary mission.
- **Who leads:** a sergeant can take two detachments, a warrant officer or an officer three (the rank rules of v0.109). With two you leave the door or the docks empty, and the card says what that costs.
- **How one job goes changes the next:**
  - The gate opened quietly: the base doesn't know. With the alarm: they're up and waiting. Not at all: they're waiting, and two more walk in from the first round.
  - The base taken fast: their commander is only just leaving, with two guards. Slowly: a round earlier, with three. Lost: earlier still, with four, and more on the way. The last team can still get him.
- **Between two jobs** a card shows who's hurt, how each job went and what is waiting for the next team. You can call it off there: whoever hasn't gone yet stays aboard.
- **Their commander** is worth 150 credits (one of the Separatist generals still 400). If he gets away he takes over another droid base 30 to 60 turns later, tougher every time, and your team radios in that he's back.
- **Where:** a quarter of the lightly held droid worlds, half of the medium ones, and every heavy one, core world and stronghold, from your fourth fight on. With 25% intel the planet's panel says "Walled base: 2 to 3 detachments", so you know before you fly there. The first one turns up early.
- **All its texts are stats,** after Casper's "less like a sentence and more like stats": "Objective: Capture 3 buildings", "Squad Size: 6/6 soldiers", "Next up: Hammer Platoon. Base: unaware". A job's "Hostiles" is a number with intel on that world and "Unknown" without (his rule). What the clones say to each other stays talk.
- The men of each job are settled as soon as it's over: wounds, XP, seats and promotions, and the droids they shot are gone from that world for good, also when the raid fails.
- F10 has a test raid (▶ BASE RAID) with three made-up detachments.
- For other code: `Operation` (`scripts/battle/operation.gd`) has the raid as a table: `OPS` is a row of jobs, `JOBS` says what each is and what it does to the next. The prison break, the big gun and the city will be new rows. `Operation.handover()` is what the gunship ride needs for the hand-over by commlink, which comes with the next cutscene update. New battle kinds `slice`, `secure` and `docks` in `Mission.KINDS`.
- Checked: about 800 raids by the computer, 180 of them fought out. With new clones the base is lost 15% of the time after a quiet gate, 25% after the alarm and 75% after a failed gate, and about one raid in four fails. Whole raids through the game's own screens with every job lost in turn, two detachments, calling it off and Auto-resolve. The seven old missions, night and storms, hidden droids, the call for help, the first boarding, the gunship pick, both hangar scenes, the reports, the ranks and the terminal pass as before.
- Not mine: the shuttle on the pad is the ministry shuttle in droid colours, until there is a Separatist one.

## v0.109 (Dec 23): Ranks with seats, officers to recruit, and leaders who lead
Casper: "I want you to be able to recruit officers, these guys follow the officer ranks, you can have 1 officer every 32 soldiers. Recruiting troopers; they climb ranks but you can only have a maximum of 3 warrant officers, 5 sergeants, and 14 corporals." And: "LEGO Tracker ignores this and can do whatever they want." "Officers can fight on the ground if they wanted to."

- **A rank is a seat now:** 14 corporals, 5 sergeants, 3 warrant officers. Privates and lance corporals have no limit. A clone who has earned a rank with no seat left waits in line, and gets it when somebody moves up or falls. He keeps earning XP, and whoever has the most is next.
- **A Ranks page** at the Squad management terminal: every seat with the man in it, the empty ones, and who is next in line. A click on a man shows his detachment. The last promotions are behind a button there.
- **Officers you recruit:** every 32 soldiers open a post. High Command offers three second lieutenants, you take one for 200 credits, and he climbs to lieutenant and captain. Lt. Looker doesn't take a post.
- **Every officer has a style** that helps the whole ship he's aboard, even if he stays up there, and gives him an order to shout when he leads on the ground: Bold (+5 aim on the attack, Charge), Careful (a turn longer before they bleed out, Dig In), Thrifty (clones cost 3 supplies less, Resupply) and Teacher (+1 XP a fight, Watch Your Sectors). A captain's help counts double.
- **The leader does something in the fight.** He wears a star. A corporal or higher steadies the men within 4 tiles of him (+5 aim). Once a battle a sergeant gives one man an extra action, and a warrant officer gets everyone who is down back on his feet. Orders cost him nothing.
- **If the leader goes down, the next man takes over** on the spot, with whatever his own rank can do. If he then brings everyone home he has earned his next rank and goes to the front of the line, and the report says so.
- **Two corporals at most in one detachment,** and the rules for bigger missions are ready: a corporal leads one detachment, a sergeant two, a warrant officer three, an officer four.
- **A line under Squad Size** says what the commander is good for: "Command Bonus: +5 aim near him, Move It". A third corporal (he can earn it on the job) shows there in red until you move one.
- Whoever swaps a perk and goes down a rank keeps his seat. So does a man who has been captured or is in an escape pod. Men who already hold a rank in your save keep it, over the limit too.
- **A LEGO tracker campaign has none of these limits.** Its clones climb from cadet to captain, as many as you like.
- The radio tells you when a post opens, the hangar's terminal turns amber, and there's a help page (Ranks and leaders).
- Fixed on the way: in a campaign without a tracker, men picked up from escape pods by the locals of a neutral world never came home, because only docks could bring them. They're flown to the nearest world of yours now, and men lost that way in an old save turn up again.
- Checked: 98 checks of the rules (seats, the line, officers, captured men, saving and loading, every order, the takeover), the perk test, the detachment terminal's test, and 720 fights played by the computer before and after: about as hard as before, and a detachment of warrant officers loses less than half as many men.

## v0.108.3 (Dec 23): Go, go, go! The men run aboard like men
Casper, on the loading scene: "Soi's hand is wigging out and bending in all the wrong ways", "I want him standing there and pointing at the LAAT, bringing his arm back and stretching his hand out to give direction again, like a 'go, go, go!'", "I want the other troopers to not board with the animation like theyre about to shoot, make them board with different animations, and less clicky about getting into position, make it a smooth transition", "at least allow me to select the dtachment I bring with on the LAAT", "if i selected a different detachment then the animations can be swapped out, like my squad leader will do what soi does".
- **The leader's arm.** He stands by the door, turned to the men, winds his arm back by his ear and throws it out at the door with his hand flat, once for all of them and again as each man gets to her. His shoulders turn into it and his eyes follow each man in. The hand is laid by its palm now, so it can't twist.
- **It's whoever commands the detachment you picked.** He rides first and does the pointing. If he is wounded he stays aboard and the next senior man does it.
- **The men run aboard two ways, neither with the rifle up:** at a sprint with it low in both hands, or at a plain run with it in one hand, muzzle down, swinging with the arm. They bound up into her in their stride, the knee driving up, and come down on her deck still going.
- **Getting into place.** A man lands at a jog, is down to a walk within half a second, keeps it down the bay and stops over one last step. He starts to come round a step before he's there and is round a moment after, his head going first, and nobody turns faster than 184 degrees a second (it was a spin on the spot). His hand comes up past his chest to the strap. Two men never pass closer than 0.62 m.
- **The scene opens closer on the leader** and swings back to the door as he throws his arm out.
- **The pick at the gunship is a list:** a row for every detachment, with the face of the man who takes it down, "Detachment Commander: Corporal Soi", "Squad Size: 6/6 soldiers", and his men's faces. Click a row or press its number, Up and Down move, Enter launches. "Change teams" opens the detachment terminal's screen from there. With the commander wounded the row adds "Acting Commander".
- The reserves are only offered for the first mission when there's nobody else to send.
- The gunship scene stays for ground missions. Boardings get a scene of their own with the attack shuttle next.

## v0.108.2 (Dec 23): Detachments as stats
Casper: "on the rescue team where it says Soi LLeads, 6 men, make that sound less like a sentence and more like stats: Detachment Commander: Corporal Soi, Squad Size: 6/6 soldiers".
- **Under a detachment's name** on the Squad management screen: "Detachment Commander: Corporal Soi" and "Squad Size: 6/6 soldiers". The first number is how many can fight, the second how many there are, so with a man wounded it's 5/6 in red, with a line "Wounded: 1".
- **The list on the left** has the commander under each name and the 6/6 on the right.
- The deck console's gunship pane, a planet's patrol cards, the list before a landing and a prize's boarding card say it the same way.
- The button that makes a man the leader says "Put him in command" now, to go with it.
- **Looking at the terminal** shows "Manage your detachments" and nothing else (Casper's words).
- For other code: `TeamStats` (`scripts/team_stats.gd`) has the words: `commander(sq)`, `strength(sq)`, `soldiers(sq)`, and `block(sq)` for the lines.

## v0.108.1 (Dec 23): No spoilers when a droid admiral calls
Casper: "Don't say what it does haha dont spoil it, just make Hunker come in or something after youve made the decision and say like "lets hope that worked commander, we might be able to drag his command ship out" or something".
- **Nothing tells you what an answer does any more:** the lines under the answers, the line in the battle's corner and the one in the report are gone, and the help library only says that your words can change the fight.
- **Hunker comes on after you've answered or hung up,** and hopes it worked. The line for luring the flagship out is Casper's; the other seven are mine, and so are the ones for Rook and Minks, who step in if Hunker is dead.
- What the answers do hasn't changed.
- Checked: every answer to all three droids and skipping, in the real game; the battle screen, the report, the controls and leaving a battle.

## v0.108 (Dec 23): What you tell a droid admiral changes the fight
Casper picked "Let your answer sway admirals" for the next round of space battles.
- **Every answer does something now,** and a small line under it says what before you give it:
  - *Fires up your crews:* your ships do 10% more damage for the whole battle.
  - *Draws its flagship out:* it leaves its place behind the others and comes for your biggest ship, faster than it normally flies. Its escorts cover only part of it out there, but it hits 15% harder.
  - *Makes it stop and check:* its flagship holds its fire for about a minute at Normal speed. Tell Cinder to look behind it and it really turns its ship round, with the stern to your guns.
  - *Cutting the channel steadies your crews:* they take 10% less damage for the whole battle.
- **You see what it did.** Whoever has the last word (Hunker, Chime, Rook or Minks) says what your answer set off, a line in the battle's top left corner shows it for as long as it lasts, and the report afterwards has it too.
- Esc still skips the call, and then nothing changes. The same goes for battles you never opened.
- Only Abacus, Cinder and Ledger call, and admirals only sit over heavy worlds, so loose and medium worlds are exactly as hard as before.
- **Fixed on the way:** when the game paused itself during a space battle, its message sent itself round in circles about a thousand times (since v0.48). It is sent once now.
- For other code: `Parley` (`scripts/space/parley.gd`) has the kinds, their words and numbers; the third entry of each answer in `Threats` names its kind; `Game.space.answer(b, kind)` puts it on the battle as `b.answer`.
- Checked: about 250 test battles over heavy worlds on Auto. All four kinds are worth about the same: your fleet comes out with 40 to 52% of its hull, against about 33% when you say nothing. Every answer to all three droids played in the real game, and skipping. The flanking, controls, fleet orders, ship page, battle screen, report, leaving a battle, stuck save, fighter and whole-game tests pass.
- Casper's eye: the numbers, and the new last words from the crew (mine).

## v0.107.2 (Dec 23): The hangar terminal is called Squad management
Casper: "Rename detachments to squad management in the text sign above."
- **The sign over the terminal says "Squad management"** now, on a wider board, and so does the little tag you see when you look at it. The groups of men you build there are still called detachments.

## v0.107.1 (Dec 23): Soi's front hand holds his rifle
Casper: "Sois back hand is fine but his front hand is still really wonky".

- **It was on the wrong way round:** his front hand came at the barrel backwards, from its far side, with his wrist bent and his forearm flat across the rifle.
- **Now it's under the rifle,** palm up against the folded stock, fingers closed round it, his wrist straight and his elbow down. It's further out along the barrel too.
- **He carries it slanted across his chest,** muzzle by his left shoulder and not up beside his face.
- **The butt lies in front of his right forearm** while he carries it, not in it.
- On its way up and down that hand slides along the barrel from where it is on watch.
- Checked: his hands, forearms and rifle against his own body in every frame at the rack and every other frame of the way there and back (nothing goes in more than 1.5 cm), close-ups from the front and his left all the way there and back, and the hub test.

## v0.107 (Dec 23): A terminal in the hangar for your detachments
Casper: "with the squad select, I don't see options where I can build detachments and select them here, you can make it a menu location at a different terminal in the hangar to build detachments with a squad leader, but at least allow me to select the dtachment I bring with on the LAAT."
- **A new terminal in the hangar,** on the back wall between the lift and the reactor room's door, with a sign over it. Your first detachment stands on it as little holograms. Look at it and press E. The deck console's gunship pane ("Change") and the gunship herself open the same screen.
- **Your detachment stands on the projector,** as holograms in their own armour with their names at their feet, the leader out in front with a star. On the left are the detachments aboard, on the right the men you can add.
- **New detachment** starts an empty one. Click men on the right to put them in it. They come out of whatever detachment they were in, and the men of another ship or a garrison at the same world can come across too, as long as there's a berth.
- **You pick the squad leader.** Click a man on the projector, then "Make him the leader". Before, it was always the highest rank. If you pick nobody it still is, and a leader who falls or leaves is replaced the same way. The leader always goes with his detachment, also when more men are in it than fit.
- **"To the reserves"** takes a man out. The reserves are whoever isn't in a detachment. They only go to a fight if you pick them, or when there's nobody else. "Disband" puts a whole detachment there.
- **Click the name to change it.** New ones are called Aurek, Besh, Cresh and so on until you do.
- **What you build is what you can pick at the gunship,** for boardings and for the first mission, and in the list before every landing. The first mission takes only the detachment you picked now (it took everybody aboard before). If you lose it with more than one detachment, you're back in the hangar to pick again.
- The old Army screen is gone: its list of ships and men is this screen, and its promotions are behind the "Promotions" button.
- For other code: `Game.new_team`, `move_man`, `set_leader`, `rename_team`, `disband`, `reserves_of` and `tidy_teams` are the rules; `Game.leader_of(sq)` says who leads and `Game.seniority(t)` sorts the leader first. The leader has `lead` on him, the reserves are the squad with `spare`. `battle.first_team` is the detachment the first mission lands. The screen is `scripts/army_screen.gd`, the projector `scripts/team_stage.gd`, the terminal `ShipDecks._teams_terminal` (node `TeamsTerminal`).
- Checked by machine, clicking the real buttons: build one, name it, pick its leader, wound a man, take him out, disband it, bring a man over from the Venator, save and load, and take a detachment of four through the pick into the first mission.

## v0.106.1 (Dec 23): Soi hangs his rifle up without putting his hands through himself
Casper: "Soi putting his rifle back and picking it up, his hands are clipping through his body, it looks pretty awkward. Lookers hands, his right is still above his belt".

- **What was wrong at the rack:** on watch his muzzle points at the deck, on the rack it points up. He turned the rifle over between his chest and the wall, with no room for it. Measured, his left hand went up to 17 cm into his chest hanging it up and his right 15 cm taking it down.
- **He brings the muzzle up as he sets off,** while he still has the room, and walks to the rack with the rifle across his chest.
- **At the rack one hand is enough.** His left lets go, his right puts the rifle straight up on its peg and comes away to his side. Taking it down is the same the other way round, and he lowers the muzzle again back at his post.
- He stands 16 cm further from the rack and squarely in front of the peg, and the peg is a little higher, at his shoulder.
- **Looker's right hand is on his belt,** level with his left. Rook, Crowe and Dumpling stand like that at times too, so theirs moved as well.
- Checked: Soi's hands, forearms and rifle against his own body in every frame of hanging it up and taking it down (nothing goes in more than 1.5 cm); Looker's two palms through the whole clip (never more than 3 cm apart in height); the hub test, the walking test and seven minutes of the whole crew coming and going.

## v0.106 (Dec 23): Flanking in space battles
Casper picked "Make flanking matter" for the next round of space battles.
- **Where a hit lands counts.** Frigates and capital ships are toughest from the front. A hit in the side does 25% more damage, a hit in the stern 50% more, on shields and hull alike, for both fleets. Fighters fly all round a ship, so their hits don't count, and neither do hits on a wreck.
- **Ships point somewhere now.** A ship flies bow first, and in a fight she keeps her bow on whoever she is shooting at. She turns slowly: about 16 seconds for a capital ship to come right about at Normal speed, 9 for a frigate. So one ship can hold an enemy's attention while another goes round.
- **"Get behind"** is a new order under the fleet list: she circles round behind whoever she's shooting at and stays there. A dashed line shows the way she'll take. Alt and right-click an enemy does the same.
- **You can see it.** Point at a big enemy, or shoot at her, and arcs show her front (faint blue), her sides (+25%) and her stern (red, +50%). A ship of yours that is hit in the side or from behind gets a red arc on that side and a red mark in the fleet list. Shoot at the one doing it and she turns to face it.
- **Captains use it too.** On Auto your frigates go round an enemy that is busy with somebody else, if they're in good shape. So do the droids over medium and heavy worlds. The ones over loose worlds, the raiders and the pirates haven't learned it.
- **Sgt Hunker says so once**, in the first real battle with two big ships of yours against at least one of theirs.
- For other code: `Flanks` (`scripts/space/flanks.gd`) has the rules and the numbers; `u.face` is where a ship points (an angle on the map), `u.flanked` who last hit her where it hurts; an order with `"flank": true` goes round; `FlankMarks` draws; `HunkerTips.note()` says one thing with a Got it button. `b.no_flank` turns it off, for balance sims.
- Checked: medium worlds are as hard as they were on Auto (23 of 48 test battles won with flanking and 23 without), loose ones 23 of 24 both ways, the defence of Anaxes 8 of 8. Giving "Get behind" orders won 10 of 20 medium battles where the same orders without it won 5. The new flanking test and the controls, fleet orders, ship page, leaving a battle, stuck save and whole-game tests pass.
- Casper's eye: the two numbers (25% and 50%), and Hunker's line (mine).

## v0.105.2 (Dec 22): The boarding party flies to the wreck
Casper, after a playthrough: "when I board with rescue team or something, I want a new animation, one of the ship that we turned to a prize burning and floating in space, and I want the same thing of us being told to go to the hangar and prepare a boarding party, I select the detachment, then the animation of them boarding the LAAT plays, and then a new animation of the LAAT, its doors closed this time (if possible), flying toward the ruined ship. And make mention that we blasted or hacked its blaster doors open so the LAAT can enter, otherwise it would make no sense to use an LAAT."
- **Board, on a prize's card, first shows her adrift.** Eight seconds of the ship you crippled: turning slowly over the world, fires all along her hull, small blasts, her own wreckage round her, and your ship small in the distance. Her name is under it. The boarding theme starts here.
- **Then the cockpit calls the boarding party to the hangar.** You are back in the hub on your feet, and Hunker says on the comm (Minks, if Hunker is dead): "We've shot her hangar's blast doors open, sir: a gunship can fly straight in. Your boarding party's wanted in the hangar." That line is a draft of mine and yours to rewrite, Casper. The comlink shows the hangar in amber ("The boarding party musters in the hangar").
- **You pick the detachment at the gunship,** as before the first mission. Her tag says "Boarding the" and the ship's name, and the pick opens on the detachment the card had (the Rescue team, say). The arrows change it for any other that can board. "Not yet" gives you the room back, and the prize waits.
- **Launch: they run aboard, and she flies out of the hangar into space.** The same loading scene as before the first mission, with the stars outside the hangar's mouth.
- **Then the new flight, with her bay doors shut.** The gunship's model has no doors, so I built them: both sides closed, in her own hull paint, three slits in each. Three views, 12.6 seconds together. From behind her quarter, with the wreck ahead and getting bigger. From off the wreck's side, looking in at the doorway burning in her flank while the gunship goes at it. And from inside the wreck's hangar: the blast doors torn out of their frame with their edges still glowing, fires, droid fighters that never launched, and the gunship coming in through the doorway with her landing lights on. Then the fight on her deck begins, as before.
- **It works for every ship you can take,** from a frigate to a Lucrehulk. None of their models has a hangar, so the doorway is put on her starboard side where a wall faces straight out and is flat. The gunship's way in and the camera's view are checked against her hull, so no arm or tower of hers is in between. (On my first try the frigate's own arm hid the gunship for most of the shot.)
- Pressing Board again for the same ship while the party is wanted only reminds you. The call is gone if she drifts off first, and it isn't saved.
- With the cutscenes switched off, Board goes straight to the fight as it did.
- A click skips each scene.
- For other code: `main._board_prize(id, army_id, squad_name, mustered := false)` keeps its first three arguments; pass `true` to go straight in. The shots are `CineShots.make("adrift", {kind, ship, planet, sky})` and `"breach"` in the new `scripts/cine/cine_breach.gd`; `CineBreach.shut_doors(ship)` closes any `CineLaat` gunship's bay. `Muster.prize` is the call that waits, `Muster.BOARD_CALL` the line.
- Checked: the whole way by machine from the card to her deck (18 checks: Board plays the prize adrift, the line is said and answered, the hangar's alert, the gunship's tag, the pick opens on the card's detachment, Launch plays the scenes, a click skips them, the fight begins), the first mission's way again (21 checks), the ground test, and pictures of both new shots on all six kinds of ship.
- Casper's eye: I can't watch it move or hear it, so this is judged from stills and numbers. Is one more walk to the hangar right for every boarding, or only for the first?

## v0.105.1 (Dec 22): The squad boards the gunship in the hangar
Casper, after a playthrough: "I want right before the first mission, that you, after talking to Minks, unlock the elevator and go to the hangar to get the squad ready. This is where you can select the squad/detachment to go on the next ground mission ... we see a shot of the commander of the detachment waving the troopers into the screen where they come running onto the LAAT and the LAAT takes off out of the ship into the space."
- **After the Bastion is lost you are aboard the Mixoo-1** instead of going straight down to the outpost. She is down in the canyon on Anaxes, you stand by the war room's door, the lift is free, and the checklist says to go down to the hangar. The comlink shows the hangar in amber, and its button takes you there. The holotable stays shut until the outpost is taken.
- **The gunship is where you pick who goes.** Look at her and press E: a pane shows the detachment, its leader and its men in the look of the hangar's console, with a gold line to her door. For the first mission that is Cpl. Soi's team, the only one you have. "Not yet" gives you the room back, "Launch" sends them.
- **The loading scene.** Soi stands by her door with his rifle hanging in his right hand and waves his men in with the left, one sweep of the arm for each man. They come running past the camera from both sides, jump the sill one at a time, land walking, turn to their places and take a roof strap. When the last man is in, Soi runs round to the door himself. Then her engines light, she lifts off the deck, drops her nose and flies out through the hangar's mouth: into the canyon on Anaxes, into space when the ship is in orbit. About 13 seconds. A click or a key skips it.
- **She flies out into the cloud the ride comes out of.** The scene's last frames are lost in the ride's white, the black bars with them, and the ride begins in that same white. (My first try had half a second of black between the two. Measured frame by frame, it is gone.)
- The company's theme starts as they load, so it runs through the scene, the ride and the landing in one piece.
- A fight you lose still starts again at the ride, not in the hangar.
- No new spoken line: the checklist's text, the alert ("The gunship is ready in the hangar") and the words on the pick are mine, and yours to change.
- For other code: `Muster` (`scripts/muster.gd`) says what waits at the gunship (`waiting()`: "outpost", "prize" or nothing), its heading, its alert and the teams to pick from; `MusterPanel` is the pick. `main._embark(party, team, more shots, veil, then)` plays the scene and whatever follows it. The shot is `CineShots.make("embark", {party, outside: "canyon" or "space"})` in `scripts/cine/cine_hangar.gd`, which builds the hub's own hangar for it. An entry of a `Cinematic.play` list can carry `veil`, the colour its end is lost in. `LaatLoader.play(..., whited)` starts in the white. New in the hub: `muster_requested`, `muster_view()`, `in_canyon()` and the "hangar" objective act. In `ShipDecks` the parked gunship, her fuel hose and the fuel cart have names now (the scene rolls the cart aside).
- Checked: the whole way by machine, from the end of the story to the outpost fight (21 checks: on your feet in the hub, lift free, holotable shut, objective and alert, the gunship's tag, the pick, Not yet, Launch, a click skips the scene, the ride starts in white, the fight begins), and once more with pictures. The men measured every frame, for six and for eight of them: no boot under the deck, toes clear the sill by 25 to 30 cm, the closest two men come is 0.53 m, and the hardest change in anyone's hips is a landing (74 m/s²). Every frame round the cut into the ride, for the flash. Pictures of the scene in the canyon and in space. The ground battle test (9 checks).
- Casper's eye: I can't watch it move or hear it, so this is judged from stills and numbers. Should every ground landing start in the hangar like this? Now only the first mission does; boardings are next.

## v0.105 (Dec 22): Night and bad weather
Casper's pick for the next round of ground combat: "Dark or stormy fights where both sides see less far, with flares and lamps."
- **From your fourth fight on, a world isn't always under its own sky.** About one turn in five it is night there, and one in six there's a storm: sand on Geonosis and Tatooine, a blizzard on Mygeeto, an ash storm on Mustafar, a thunderstorm on Kamino, Onderon and the city worlds, fog on Umbara. The landing screen says so, and the ride down, the landing and the fight all have it. If you don't like it, wait a turn or two.
- **Nobody sees far in it,** and that goes for both sides: 7 tiles at night instead of 10, 6 in a storm. The ground nobody can see is black at night, and lost in blowing sand, snow or fog in a storm. A shot at somebody the shooter can't see himself loses 15 aim.
- **Light changes that.** Three to five lamps stand on a night field, mostly by the droids' posts. Whoever is in the light is seen from as far as by day and is easier to hit (+10). Interact switches a lamp off next to you or shoots it out from up to 9 tiles, a blast takes it out, and a terminal cuts them all.
- **Every man carries one hand flare at night.** He throws it up to 8 tiles, and it lights a 5x5 for two turns.
- **Storms:** in sand, snow and ash the wind takes 15 aim off every shot past 5 tiles, and steps and shots don't carry as far. In a thunderstorm lightning shows the whole field on every third round, to them as well.
- **Clones wear a small lamp on their helmets** in the dark. It is only for show.
- The mission pane says what it's like out there, the first night and the first storm explain themselves, and the help has a page on each.
- Developer menu, test battles: "Weather" sets night, storm or clear.
- Checked: 229 rule checks, and 1,400 fights the computer played against itself by day, at night and in each storm. They are about as winnable as by day. One unfair thing came out and is fixed: droids could shoot your relay out of the fog from where none of your men could see them.

## v0.104.5 (Dec 22): The battle is loaded while the gunship flies
Casper, after a playthrough: "Lots of stuttering before the troops land, remember you can use the idle time at the end of the gunship animation when its floating in the sky at the side view near the end to load things to make it smoother."
- **What it was.** The ride said LOADING, but nothing was being loaded: the whole battle was read off the disk and built in one frame after the ride, behind the white. On my test machine that frame lasted 3 seconds, and 2.6 of them went on reading about 290 files (rocks, cliffs, buildings, droid paints, and the gunship herself, who was thrown away as the ride ended and read again for the landing). After that, every part of the landing was drawn for the first time as it came into view, and a first drawing is slow.
- **The files are read during the ride now,** in the background, two at a time, from the moment she comes out of the cloud. On my machine they are all in within the first four seconds, so there is plenty of the ride to spare on a slower disk. The LOADING in the corner is true now and goes out when the reading is done.
- **The game learns what to read.** Which files a battle needs depends on the world, the mission and chance, and no list of them existed. The game now notes what each battle reads and reads that ahead the next time on that world. A starting list for all 46 worlds and the first mission comes with the game (92 battles played by the machine), so the first battle on a world is covered too, and whatever other threads add later is picked up the first time it appears.
- **The landing waits behind the white for nine frames** while each part of it is drawn once, without a sound: her dust, the bay seen from the door, men in the air and landing, the run, the camera lifting, the men's names and rings. Then it starts from its first frame as the white clears.
- **The gunship is kept** from the ride to the landing instead of being read twice.
- **Measured** on my machine, which has no graphics card, so the proportions count and not the seconds. The frozen frame went from 3.0 s to 0.4 to 0.7 s with drawing switched off, and from 4.0 s to 1.4 s with it on. The 2.1 s frame at the moment the landing ended (the first drawing of the men's names and rings) is gone. The ride has no long frame while the files are read. Skipping the ride after a second, with most files unread, works as before: the battle reads the rest itself.
- For other code: `BattleLoads` (`scripts/battle_loads.gd`): `ahead(world)` starts the background reading, `tick()` is a frame of it, `listen()` and `learn()` note what a battle read (a `ResourceFormatLoader` that takes no file and is told of every file read) and keep it in `user://battle_loads/<world>.json`. `data/battle_loads.json` is the starting list, made by `tools/bake_battle_loads.tscn` (one battle on one world) and `tools/battle_loads_merge.py`. `LaatLoader.play()` takes the planet's id; its new state "warm" holds the landing. `DropOff.current`, `hold()`, `rehearse(i)` and `release()`: the landing's sounds now start with its first moving frame. Anything else that opens with a ride can call `BattleLoads.ahead()` with its own name.
- Checked: frame times through the ride, the hand-over and the landing, with and without drawing, before and after, on Anaxes, Felucia and Kamino; pictures of the hand-over (the nine held frames are pure white, then she comes down from her first frame); the ride skipped at 0.8 s and at 4 s; the landing measured every frame as before on squads of one, two, three, seven and eight, with officers, skipped, and the classic ride: no errors, the closest two men come is 0.83 m, no boot under the ground, the same lengths. The ground battle test (9 checks).
- Casper's eye: I can't measure your graphics card from here. If a hitch is left, tell me where (as the ride ends, as she comes down, as the first man jumps, as the camera lifts) and I'll go after that one. The first shots of a battle draw their effects for the first time too; the same trick would work there.

## v0.104.4 (Dec 22): The Military Police in red and blue-grey
Casper picked it from three: "where the yellow is replaced with red".
- The 77th's Military Police wear the Guard's red on the chest, chin, arm bands, left shoulder and knee stripes, where the 77th's gold was. Crest, cheeks, ticks, thigh bars, the badge's shoulder and an officer's belt and pauldron stay blue-grey, and his kama has a red hem.

## v0.104.3 (Dec 22): The droideka's roll
Casper: "The droideka slides a bit before it does the roll animation".
- **It curls up where it stands, and only then rolls off.** Before, it set off at once and was still curling for the first metre or so. It also stops before it opens, and opens before it shoots.
- **The wheel turns by the ground it covers,** so it no longer spins too fast when it starts and brakes. On the way it is faster than before.
- **A step to the side to get a shot** is a step on its legs now. It was a slide with half a roll in it.
- A roll through overwatch is one roll: it stays a wheel while it is shot at.
- Checked: rolls of one to nine tiles, whole and cut short by overwatch. It moves 1 cm while it curls and nothing while it opens.

## v0.104.2 (Dec 22): The MP badge in the middle of the shoulder
Casper: "the badge needs to be centered on the shoulder".
- The badge sat a third of the way round towards the chest. It is in the dead centre of the shoulder now, seen from the side, and a fifth bigger, on the 77th's Military Police and on the red Coruscant Guard of your memories.
- Two versions of the paint with red in it are with Casper to choose from.

## v0.104.1 (Dec 22): Aboard the gunship, no two hold their rifles alike
Casper, on the three carries: "This is good but I also mean from when they are in the ship to jumping out, at the start when they're all on the ship too".
- **What it was.** As she came down to hover, one man was at the door post and one on a knee at the sill, and the other six stood square to her door in the same braced stance, at the same moment of the same clip, rifle in both hands at the chest. They jumped with it there.
- **Six ways to ride her down now, by a man's place.** One is at the forward door post with a hand on its handle, as before. The first out is on a knee at the sill, rifle up over the ground. Four hang on a strap from her roof by the left hand and stand upright and loose: two with the rifle hanging in the right hand, muzzle at the deck, and two with it upright at the shoulder. One has it in both hands at his chest, and one holds it low in front of him.
- **Nobody stands like the man beside him.** Each is turned his own way, up to 24 degrees off the door, and each is at his own place in his standing clip, so no two shift their weight at the same moment. They square up to the door as they set off.
- **The straps are back in her bay for the landing.** They were only in the ride. One is in every strap man's hand and loose ones swing over the other places. A hand leaves its strap as the man sets off for the sill and comes down onto the rifle, and the strap swings free behind him.
- **Two jump with it in one hand** (the fifth and the eighth out): the rifle upright in the right hand, the left arm out from the body in the air, and the left hand back on it a moment after landing. The man who drops off the sill and the door-post man already went out one-handed, so half of them now leave her without both hands on it.
- Squads of one to three have no strap men: a knee at the sill, both hands, the door post. From the fourth man on they take the straps. Officers keep the pistol as it was.
- For other code, in `scripts/battle/drop_off.gd`: `ABOARD` (who rides how), `WAITS` (the standing clip of each), `SOLO` (who jumps one-handed), `FACE` (how far each is turned), `STRAP_HAND`, `LOW_HAND`/`LOW_WAY`, `HIGH_HAND`/`HIGH_WAY`, `FREE_DOWN`/`FREE_OUT` (where the hands are, from the feet or the shoulder, in his own space); `_hang_straps()` builds the bay's straps from `CineLaat.Straps`, whose loose straps take a `len` now. `TrooperRig.regrip()` puts the rifle back in a gun hand that was moved after the clip ran.
- Checked: my own pictures of the bay and the door from in front, from three-quarters and from the game's camera, at every tenth of a second through the hands leaving the straps, with eight men and with five. Every man measured every frame as before, on squads of one, two, three, seven and eight, with officers, on Anaxes, Felucia and Kamino, skipped early and in mid-jump, and the classic ride: no errors, the closest two men come is 0.95 m, no boot under the ground, jolts and slides as in v0.97.1, and the landing is as long as it was. The ground battle test on top of v0.104 (9 checks).
- Casper's eye: judged from still frames and numbers again. Is four on straps the right share? Does the upright rifle read well from the game's camera, or does it hide a face? Say "more kneeling", "more straps", or name the man.

## v0.104 (Dec 22): Your Military Police wear what you remember
Casper on the paint that comes with your first memory: "For the memory use a red coruscant guard that we make, for the skin we unlock make it the coruscant guard pattern and paint in the 77th colours", and "just add like a military police logo style thing to their shoulder to make a clear sign".
- **The Military Police paint.** The Coruscant Guard's pattern on the 77th's armour, in the 77th's faded gold and blue-grey: row of ticks round the helmet, chest and chin in gold, crest, cheeks, knees and thigh bars in blue-grey, two bands round each arm. The 77th's chevron stays on the left shoulder. An officer's belt is blue-grey as well.
- **An MP badge on the right shoulder:** a white shield with MP cut out of it and two shock batons crossed behind.
- **How you get it.** It opens with your first memory, together with the class. The 77th's MPs change into it by themselves; anybody else in the 77th's standard armour can wear it if you pick it in the lockers, and you can take it off an MP the same way.
- **The Coruscant Guard you remember** is a red trooper of our own now, with that same badge on his shoulder. Two of them stand between you and the crowd in the street, the men beside you on the steps lean into their shields, and one of them speaks in each scene. He has no name, because you can't find it.
- For other code: `Bodygroups.POLICE_77` (paints `mp`, `mpoff`), the kit `cg_man` (sheets `cg_*`, never in the lockers), `Cast.REMEMBERED` for men who only exist in your memories (`guardsman` in a story script).
- Checked: a clone changing into it, as a private and as a captain, taking it off, a rifleman and a pilot, a save from before the memory, both scenes and the lockers looked at in the game.
- Casper's eye: gold on the chest with blue-grey round it (the other way about is easy), the badge, whether MPs should change by themselves, and the Guard's two lines (mine).

## v0.103.1 (Dec 22): Arrows that don't lie
- **The red arrows move** when your men stand too close to where the called droids mean to walk in: they go to the side the droids will really come from. Before, the droids went round to another side and the arrows stayed.
- The log names that side too, also for droids who walk in at a corner.
- For other code: `Mission.way_in(side, n)`.

## v0.103 (Dec 22): Droids that call for help
C of Casper's three ideas ("lets work on A first, then B, then C"): "a droid radios for more unless you stop it".
- **One B1 carries a long-range radio** on some Clear them out and Take the general missions: a set the size of its chest, with a mast that runs up and a dish on top. The landing screen says when there is one, and over its head it says "Radio".
- **It calls for help** once the droids know where you are: down on a knee, the handset at its head, telling Command all about its clone problem. That takes two of your turns, it does nothing else meanwhile, and its signal shows you where it is, even in the dark.
- **You stop it** by shooting it down, which ends their radio for good. Any hit, a stun round or a Blackout breaks the call off and it has to start again. A terminal can jam it.
- **If it gets through,** two or three droids walk in at the end of your next turn. Red arrows show from which side. Once a fight at most.
- **Not too often:** never in your first three fights, never two fights running, and about every second to fourth time otherwise, by how hard the world is held. Hold, relay, escort, cannon and rescue missions never have one, because more droids come there anyway.
- **A camera of its own** when the call starts: right in front of the droid, with only its words on the screen. A click skips it.
- Developer menu: "Radio droid: yes" puts one into a test battle.
- For other code: `battle.radio` (`DroidRadio`) has the rules and its numbers at the top, `RadioRig` and `RadioPack` the droid and its set (built in code), `view.radio()` what is shown, `AimCam.watch(u, seconds)` a close look at one droid. Sounds: `tools/droid_radio_sfx.py`.
- Checked: every way a call can end, 60 checks. 40 hard fights played by the computer with the radio and the same 40 without: 25 and 26 won. Whole fights with all their pictures on five worlds, without errors.
- Casper's eye: whether two turns are enough to stop it, how often it turns up, and what it says.

## v0.102.1 (Dec 22): Two more dots
- "Pte." with its dot in the new lines about unlocking fighters, too.

## v0.102 (Dec 22): Longer talks, no spoilers, and a word when a droid goes down
Casper, after a playthrough: "Lets make some conversations longer, if you wanted a trooper to say more at once, he can just give him multiple textboxes", "Looker holding hsi belt is a bit awkward, check his hands and fix it", "Pte should be Pte. in the names", "make sure some dialogue stays locked until certain events are done", "if a clone kills a droid i want some text above their head as if theyre talking in the hub". And after that: "stop tring to make soi put his rifle on his back, and there are two clones sitting inside each other at the mess".
- **A clone who puts a droid down says something about it,** in a box over his head with his own voice. 622 lines: every story clone has 20 to 37 of his own (Vale logs it, Bell wants the power cell, Dumpling is hungry), so have the men of the other regiments, and everyone else shares 123. Often it fits what he did: a grenade, a lucky shot, an overwatch shot, his boot, a turret, a droideka, two at once, or being nearly dead himself. One man talks at a time, nothing waits for him, and he keeps quiet while the camera is on the kill. Nobody repeats himself until he's said everything.
- **Longer talks.** 15 new long conversations to overhear (76 in all) and 11 old ones carry on further. When you talk to the crew, many of their answers and small talk now come as several boxes in a row, where one man tells you a whole little story. The eight clones of the bunk room have small talk and answers of their own.
- **Nobody talks about what hasn't happened yet.** Every line about the outpost, the supply shuttle, the Venator, a space battle, a win or a death waits for it. Marker's "Good call at the outpost" comes after the outpost, and he no longer goes back to cleaning a rifle in the medbay. Nobody talks about a dead man as if he were alive.
- **Soi's rifle never goes on his back any more.** He stands watch by the weapons rack in the war room with it in both hands. When he leaves he hangs it on its peg, and when he's back he takes it down.
- **Two clones can't end up in one seat,** or anywhere else in the same spot.
- **Looker's hands** hook over his belt now, with straight wrists. His fingers were inside his kama before. The others who stand like that have it too.
- **"Pte." and "Lt."** are written with their dot everywhere.
- For other code: a line about something in the story needs an "after" (`scripts/talk/so_far.gd`, `SoFar`), in talks, chats and kill lines alike. The kill lines are in `scripts/battle/kill_lines.gd` (one row per man, by his id in `Cast`), `KillTalk` says them.
- Checked: every line read out at every step of the opening against what hasn't happened yet, all 76 chats, seven minutes of dinner rush with nobody in anybody's seat, eight minutes of jobs, walking, the medbay, a mission there and back, and kill lines in fights on five worlds with story clones, plain clones and another regiment's men.
- Casper's eye: whether a line after every kill is too much (`_say` in `scripts/battle/kill_talk.gd`), and any line that doesn't sound like its man.

## v0.101 (Dec 22): Space battles: fifteen minutes at most, an empty hangar, and leaving one for the crew
Casper's playthrough notes: "i cant esc to holotable either, it forces me back in the mission, allow this and get called back over to the table to progress the mission once done", "make it so you have to unlock the other ships, including the arc-170 ... in exchange lets make the defences in the sky a little lighter", "these space battles take too long, lets make them last a maximum of 15 minutes", and Hunker saying "use this time to talk to the guys or check out some stuff on the ship".
- **What dragged you back.** The droids' gun platform can't run, so it was still over Anaxes after Hunker's lesson, and going for it started a second battle. When the Separatist fleet was due in the middle of that one, the game opened it again every second. Now the fleet waits until a turn after that fight is over.
- **The gun platform is a mission of its own**, on the Anaxes checklist next to boarding the frigate: "Knock out their gun platform". It has its own goal line, runs at the war's pace and your two ships can't be lost in it. Leave it and the shipyard's batteries finish it off when the fleet comes. A save that is stuck in it is put right when you load it.
- **Leaving a battle.** Esc (or Holotable) puts you at the holotable and keeps you there; it no longer opens the game menu behind it as well. Your captains take over while you're away and hand the ships back when you look in again, if you were flying them yourself.
- **It carries on without you.** A space battle keeps going while you talk to the crew or have a screen of the ship open, when the war's own clock waits.
- **Called back.** When it ends and you're on foot, Hunker calls you on the comm. The report, the crippled ships and the next part of the story wait for you at the holotable, and the table's tag says so. The fleet that comes for Anaxes calls you there too, instead of pulling you out of a conversation.
- **Hunker's hint.** Once a battle, if your captains are flying it and you haven't touched anything for a while (15 seconds over the platform, 30 with one or two ships, a minute with more), he says to go and talk to the guys or look round the ship. "Leave it to them" puts you on your feet in the war room, "I'll stay" sends him off.
- **Fifteen minutes at the very most**, on your own clock and at any speed; pauses don't count. A battle that runs long speeds up by itself from the fourth minute, and at fourteen the side that is worse off breaks off. The clock in the corner says "About 4 min left" in real minutes (it used to say hours, on the war's clock), and so do the timers for squadrons, abilities, Hunker's calls and the battle report.
- **The hangars start empty.** Four new projects at Vale's desk, under Flight ops: V-19 Torrents (120 credits), ARC-170s (200), then V-wings and Y-wing bombers with a Research Station. A carrier's page says "Her hangar is empty" with a button to them. Ship Factories build ARC-170s once you have the plans. A war that is already past its opening keeps the fighters it had.
- **The first battle keeps its ARC-170s**, on loan and free. Hunker shows you how to launch them, then tells you they fly home tomorrow and where to unlock your own.
- **Lighter skies.** Separatist worlds have over a third fewer ships: loose ones one or two fighter wings or gunboats and often a frigate, medium ones a capital ship (one in four has two), heavy ones three or four instead of up to six, and fewer platforms and minefields everywhere. The fleet that comes for Anaxes has one vulture wing less. Saves come down to the same numbers.
- For other code: `Game.fights_running()` (battles move) next to `clock_running()` (the war moves); a battle's `real` (seconds on screen) and `lead` (how far it is ahead of the war's clock); `space_combat.gd` `LIMIT`, `PACE`, `pace_of()`, `left_text()`, `real_text()`; `Game.lab.flies(kind)`, `Game.fighter_kinds(ship)`; `Prologue.start_platform()`; `main.gd` `_call_to_table()`; `HunkerTips.offer()`; `DefenceTiers.MOST` and `thin()`.
- Checked: the whole platform mission in the real game with real keys (leave, walk, talk, a ship's screen open when it ends, called back, the report, the fleet after it), the stuck save, the lesson, the defence of Anaxes with an empty hangar (8 of 8 won, on Auto and off), old saves on both sides of the opening, and battles forced to drag at Slow, Normal and Fast: all over at 14 minutes. Your first two ships with an empty hangar won 23 of 24 test battles over loose worlds (they lost to the one with a capital ship), two Venators and the Mixoo-1 about half of those over medium ones. The controls, fleet orders, ship page and whole-game tests pass.
- Casper's eye: the prices and times of the four fighters, Hunker's lines (mine), and whether medium worlds should be easier still.

## v0.100 (Dec 22): The last old screens, and Hunker's report
Casper, after a playthrough: six notes on the menus.
- **"Redo the escape/pause menu to be in theme with the UI":** two hologram panes over the blurred ship. The menu is on the left. The right one shows how the war stands: worlds, clones, ships, wounded, fallen, credits, what to do next and when you last saved. Saving and loading are pages of the same menu. Arrow keys, Enter and Esc work.
- **"When you open a planet it still looks a bit old":** the world itself now turns in the middle of the screen, with your ships flying round it and your satellites and mines in orbit. Four tabs on the left (Surface, Orbit, Patrol, Ships), what you can do on the right, each building on a card with its price and, if you can't have it yet, why. The building pads are pins on the ground. Click a pin, a free spot in orbit or a ship to pick it.
- **"There needs to be an indicator that while youre waiting for the supply ship to come you need to click next turn":** the goal says "Supply shuttle here in 3 turns" and "N Next turn" under it, and counts down. At the holotable the button has an amber ring and a note. **N** is the new key for the next turn, at the table, or anywhere aboard while the story waits. The same goes for the Separatist fleet and the scan of your chip.
- **"With the options to board, lets make those options look a lot better":** the crippled ship hangs over a projector as a hologram, still burning, with what she is worth under her. Your three choices are big cards: **Board her** (how many of you against how many droids), **Send Hunker's team** (the odds, and how many men are likely to be hit), **Strip her** (what you get, and who gets away). Click one or press 1, 2 or 3. The arrows or Tab go to the next ship adrift.
- **"With hunkers run down lets have it look like a report like Minks":** space battles, boardings (fought or rolled) and stripped ships end in the same report as a ground battle, and Hunker says his line at the bottom. The next ship adrift comes up after it.
- **"let's make Minks wait until hunker is done":** whoever gives a report waits until nobody else on screen is still talking, then takes a breath. In the tutorials, Hunker's last lesson is on the report itself.
- Waits are counted in turns on these screens, like the rest of the war, not in hours and minutes.
- **Fixed:** the countdown to the supply shuttle stood still until something else happened.
- For other code: `Speech.others(me)` says whether anybody else is in the middle of a line. The boarding screen (`scripts/space/prize_panel.gd`) still asks with `board_requested(id, army_id, squad_name)`; its `show_result` is gone, it emits `settled(card)` with a report instead. `BattleReport.prize()` and `.stripped()` make those cards, and a card's `who` says who speaks. `Debrief.flier()` is Hunker, or Minks if Hunker has fallen. `PlanetStage` (`scripts/planet_stage.gd`) is a world with things in orbit for any screen. A goal with a `wait` key gets the Next turn hint (`TurnHint`). A canvas shader has to be on its material before the material goes on the node, or it never shows.
- Checked by test: every menu and room opens and shuts with Esc, all four planet tabs and building on a pad, N at the table and on foot, the pause menu's keys, all three boarding cards, a boarding fought from the card to the report, Hunker talking over a report, 66 different lines, space battles won and lost, and the opening's battle there and back.

## v0.99 (Dec 22): Boarding: gentler at first, nastier later
Casper, after a playthrough: "First boarding mission is also a bit too hard", "one B2 battle droid as well please", "The overseer in the boarding mission lets change to a tactical droid", "if we finish a mission while people are bleeding out, they live". On v0.97: "lets keep in mind some missions the enemy might already know youre there". And B of his three ideas: tougher droids aboard ships.
- **Your first boarding is much easier:** about five droids instead of eight, one B2, and all of them shaken up (-10 aim). The next two ships have smaller crews too, and every difficulty has its own share.
- **A tactical droid commands every ship** that has no named admiral aboard. The made-up captains and overseers are gone, also in old saves.
- **Whoever is still bleeding when a fight ends lives,** won, lost or fallen back. Only a man whose three turns ran out is gone. The result of a boarding counts them now, too.
- **Some droids know you're coming.** Always when it's their attack, when you hold the landing zone, under their ships, or where they beat you before; now and then before you strike at cannons, a general or a garrison. The landing screen says so. Nobody is off guard there, and they come for you.
- **The droideka in the doorway** (from your third ship on): it stands in the last door before the bridge behind a thicker shield and never leaves it. A detonator, a shot from the next tile or the security station gets past it. Shoot the shield down and it rolls back one door.
- **The commando with a vibrosword:** no blaster, a humming blade. It waits out of sight until someone is close enough, then runs in and cuts him, cover or not. Pointing at a tile says whether it could reach your man there. A raised riot shield stops it.
- **Close combat with a camera of its own:** the camera goes in beside the two of them. Clones duck, parry, block and double over, a killing blow is a leap in slow motion, and the blade leaves a trail of light. A clone who finishes a droid from the next tile aboard a ship puts his boot into it first.
- **Fixed:** several groups noticing you at once wrote "Spotted us" on top of each other.
- For other code: `battle.droid_down(by, droid, delay, how)` tells you when a clone has put a droid down. `battle.aboard` (`DeckDroids`) has the rules, `view.close` (`CloseFx`) the moves, `AimCam.duel()` the camera, `BladeRig` the swordsman (clips: `tools/bake_anims.gd -- blade`, sounds: `tools/blade_sfx.py`). `Game.prize_strength(d)` and `prize_crew(d)` say how many are aboard. `Mission.expected(pid)` says why they know, or "".
- Checked: 60 first boardings with the four men of the rescue team, played by the computer: all won with 0.7 men down (before: 18 of 30, 2.5 down). Boardings won, lost and broken off with men bleeding. 132 auto-played missions with the droids knowing and 132 without: 127 and 126 won, with about as many men down. Whole boardings with all their pictures on every size of deck, without errors.
- Casper's eye: whether the first boarding feels right, how strong the droideka's shield is, and the sword fights.

## v0.98 (Dec 22): Threats on an open channel
Casper, on droid admirals calling before a space battle: "Yeah that sounds good", "Say they sent it on an open channel".
- **The droid admirals call you before the shooting starts:** Abacus over Geonosis, Cinder over Mustafar, and Ledger, who is sent out wherever they have lost an admiral. The tactical droid stands over his disc as a blue hologram and threatens your whole fleet.
- **It's sent on an open channel.** Chime tells you so (Rook or Minks if Chime is gone), the call says every ship can hear it, and the droids say why they want your crews to listen.
- **You answer, on the same channel.** Two answers for each droid, or you cut it off in the middle of a word. One of your crew has the last word. None of it changes the battle.
- **They remember.** A droid admiral who got away from you brings up where it was, how you won it, and that it won't work twice (it doesn't: that is the counter they have had since v0.23.1).
- Once for each battle, the first time you take command. The war waits while you talk. Esc skips it.
- **In the battle** a droid admiral has his hologram bust beside what he says.
- **Fixed:** the other five admirals' taunts only went into the battle's record since v0.54, where nobody saw them. They say them on the comm now, on an open channel too.
- Developer menu: "Test: droid admiral" starts a battle against each of the three in turn.
- For other code: the words are in `scripts/space/threats.gd` (`Threats.LINES`, by admiral), the call is `scripts/space/threat_call.gd` (`ThreatCall`), a battle that had its call is marked `threat_heard`, and `HoloHeads.DROID` is the droid's bust for any `HoloSpeaker`.
- Checked: all three calls from the opening cutscene to the battle, answers and hanging up, a second visit to the same battle (no second call), a human admiral, a mission there and back.

## v0.97.2 (Dec 22): One song at a time, and quieter clicks
- Casper: "After the ship leaves after rescuing me, I can hear two songs at once". The title screen's song never stopped when a new campaign began, so it ran under the whole opening, and the hub's did the same under every story scene with music of its own. Now a scene's song has the stage to itself: whatever was playing fades out over a second, waits, and comes back when the scene is over. A scene that asks for silence gets it. Leaving for the title screen in the middle of a scene ends the scene's song too (it used to play on).
- Casper: "The click sound in space battles, like when i click "got it" for hunker is super loud". Every click in the game was 7 to 9 dB over a clone's voice, and "Got it" played two sounds at once. They are now 4 dB under a voice everywhere, and one press makes one sound. The two numbers are `ui_click` and `ui_confirm` in `VOLUME`, at the top of `scripts/sfx.gd`.
- Standing a squadron down, or asking for one you can't have, was meant to make a sound whose file never existed. It clicks now.
- Checked by test: the title, the opening from start to end, the hub, two side story scenes, one right after a won battle, and an exit to the title mid-scene. Two songs at once: never (before: in every scene).

## v0.97.1 (Dec 22): Not everyone runs with his rifle up
Casper, on the landing: "I think its that they also all run out with their gun up, can we have some of them run out in a regular running pose or holding their gun differently".
- **What it was.** All eight ran from the gunship to their tiles on the same clip: rifle at the shoulder, body turned side-on, short quick steps.
- **Three ways to carry it now, by a man's place in the order.** The three who leap out at a run keep the rifle up at the shoulder, since they land in that stride. The three who jump from a crouch sprint in long strides with the rifle held low in front of them in both hands. The man off the door post and the man who drops off the sill run plainly, arms pumping, the rifle hanging in one hand at their side (it never leaves that hand from the door on), and the other hand comes back onto it as they stop. With two men or one, one sprints and one has it up.
- **Each at his own pace:** the sprinters at 5.8 metres a second, the rifle-up men at 5.0, the plain runners at 4.6. They string out instead of moving as one.
- **Long strides without skating.** In the two new runs both boots are off the ground for a good part of every stride, so the run can't simply be played by the ground covered. A boot that is down is moved by the ground under it (each boot at its own pace: the clips' left and right strides are not the same length), and the time in the air runs by the clock. A planted boot stays within about 5 cm of where it came down.
- **They stop differently.** They brake onto the right boot, which stays where it lands, and step through over it onto the knee or up to a stand, the rifle coming up as they do. Their last metres are run straight at the enemy, so nobody turns on the spot at his tile.
- **Fixed on the way:** every man's hips jumped 2 cm in one frame a second and a half after landing, and a man who jumped late stood bolt upright for two frames between his walk to the sill and his crouch.
- Officers keep their pistol run. The landing is as long as it was (about 9 seconds near, 10.5 far).
- For other code, in `scripts/battle/drop_off.gd`: `CARRY` (who carries how, by his place) and `CARRIES` (the clip and pace of each); `RUNS` holds each run clip's own marks now (cycle, strikes, time down, each boot's pace, where the right toe strikes); `_plan_run()` builds a long-striding man's step table backward from his stop (`_steps_at()` reads it) and says so if no table fits, and that man is planned again with his rifle up; `_open()` checks the straight run-in; `TRAIL` is where the one-handed rifle hangs.
- Checked: every man measured every frame as in v0.94.3, on squads of one, two, three, seven and eight, with officers, on Anaxes, Felucia and Kamino, near and far tiles, skipped early and in mid-jump, and the classic ride. No errors, the closest two men come is 0.85 m (on the far tiles; about a metre on the near ones), every man ends on his tile, no boot under the ground. Pictures of each carry from a camera running alongside, side-on and from the front. The ground battle test on top of v0.97 (9 checks).
- Casper's eye: judged from still frames and numbers again. Is the mix right (three up, three low in both hands, two in one hand), or should more of them run plainly? The first step out of the crouch and the last step to a stand are quick low steps; say if either looks like a shuffle.

## v0.97 (Dec 22): Droids stay hidden until you spot them
Casper picked three ideas, "but lets work on A first, then B, then C". This is A.
- **You see what your men see.** A clone sees 10 tiles, the scouts (Recon, Spotter, ARF, BARC) and snipers 13, everyone two more from high ground. Walls and hills are in the way. Ground nobody sees lies in a blue shade.
- **"Contact!"** A man who spots a droid on the way stops, and keeps the steps he had left. Walking on with them is free, so nobody runs blind into a whole squad.
- **Last seen here.** A droid that slips away leaves a red hologram of itself for three rounds.
- **Movement.** Droids on the move within 12 tiles are heard: rings on the ground, and droid chatter out in the shade.
- **The droids play fair too.** They used to know where all your men were. Now they go by what they saw or heard, look where they last saw you, and lose you after three rounds.
- **Patrols.** With three groups or more on guard, some walk a beat (three tiles a turn, all together, and never through your landing).
- **Getting the jump on them.** A droid that hasn't seen you is easier to hit (+15, "Hasn't seen us"). Point at a tile and a dashed red line shows which guard would notice your man there. A patrol that walks into you takes cover that turn and doesn't shoot.
- **Nobody can shoot you unseen.** Whoever fires at you shows himself.
- **No hunting for the last one.** The last two droids come looking for you, and after three quiet rounds the gunship tells you where to look.
- **More to scout with:** flares and scouting darts show droids in the shade, and a terminal has a new choice, "Look through their cameras".
- **Fixed:** a health bar near the edge of the screen filled the log with errors, and the hit chance stayed over a droid when the man had no actions left.
- The tutorial and boarding fights play as before. Auto-resolve keeps to the same rules.
- For other code: `battle.sight` (`FieldSight`, null aboard ships and in the tutorial) says who sees what: ask `battle.in_sight(u)`, and `sight.give_away(u)` shows one. `view.eyes` (`SightView`) draws it.
- Checked: 714 pairs of men and droids for shots from the dark (none), whole fights played with all their pictures on eight worlds (no errors), and 280 auto-played fights: 194 won, 190 before. Against six squads it is a little harder than it was (69 of 96 won, 80 before).
- Casper's eye: how dark the shade is, how far a clone sees, and whether the droids find you too soon or too late.

## v0.96.1 (Dec 22): The tactical droid in the story
Casper: "didnt you find a tactical droid model, he isnt replaced in the cutscenes". He was only in the battles. The story still drew a brown paper stand-in.
- **The tactical droid is the real one in the opening:** over the ambush and in your cell, the same model as the battles' generals, lit by the scene behind him.
- **He stands like an officer:** no blaster, his hands folded, dead still, with a head that turns in short, quick steps. He holds out his hands for an order and shakes his head for a no.
- He stands in the cell from its first line now ("A tactical droid asking the same questions"), not only when he speaks.
- Every character in the story has a model of his own now. Nobody is a drawn stand-in any more.
- **Fixed:** Stew the cook stood braced for a gunfight, and never sighed, shook his head or looked round the way he was made to. He stands at his pot like a cook now.
- For other code: `VnDroid` (`scripts/vn/vn_droid.gd`) is a tactical droid with no blaster for a scene or a call. `VnBust.say(line)` and `VnBust.mood(clip)` work for clones and the droid alike. To play a clip on a `DroidRig` use `drive()`: `set_process(false)` before it is in the tree does nothing. His clips: `tools/bake_anims.gd -- officer`.
- Checked: the opening, the sabotage and the arrival played from start to end, a mission there and back, and Stew at his pot.

## v0.96 (Dec 22): Who teaches what, and what you remember
Casper went through the list of teachers. Hunker, Cider, Marker, Starrs, Bell, Soi (Recon) and Rook keep their classes. The rest changed.
- **Military Police and Riot Control are your own memories.** "Your time as a Coruscant Guard trooper beforehand will come back to you and this is how you unlock it." Cider does the testing. The first memory comes right after his full scan of your head, and the second when he asks for a word a few turns into the patrols and puts a small current beside the chip. Each is a short scene, and the class is yours when it ends, with nothing to hand in. The words are placeholders for Casper.
- **ARF and BARC come from the 91st Headhunters.** Win their fight on Saleucami and they lend you their riding manual, one book for both.
- **Spotter and Commando have no teacher for now.** Clones who already have the class keep it.
- **Captain Uro introduces you to the other regiments.** The 77th is new, so he offers to put in a word for you. The 38th, the 91st, the 100th and the 50th only call once he has.
- **Nobody dies before his part is done.** Whoever still has something to teach you, a regiment to bring you or a piece of the chip's story is a [C]: he fights as always, and the worst he gets is wounded. After that he is a [CK]. Minks, Rook, Hunker and Chime stay [C] for good.
- **Captain Uro joins your roster** once you've met every regiment. Until then he only comes along on the missions he did before.
- The Classes tab says how each class is learned: whom to ask, the 91st, something you knew once, or nobody yet.
- Old campaigns: a class you had stays open, and if you've met the 91st already their manual is waiting for you.
- For other code: ask `Cast.tag(id)` for a man's letter, not the table. `Handbooks.OTHERS` has the classes without a book, `Memories` plays the two scenes, `Beside.introduced()` says whether Uro has made his calls. F10 has "Next memory" under CLASSES.
- Checked: 77 new checks and the older ones for handbooks, calls for help, Looker's team, the armour lock, Emberwake, the hub's alerts, the screens and the opening; both scenes, Uro's talk and the Classes tab looked at in the game.
- Casper's eye: the words of both memories, and whether the pictures look like his Coruscant.

## v0.95.3 (Dec 22): No lines through what they say
- **Fixed:** the thin line under a sign ("Corridor", "Holotable") ran straight through the words of a clone talking in front of it. It stops at the edge of his box now and goes on behind it.
- Checked: filmed a talk by the holotable, with two signs behind it.

## v0.95.2 (Dec 22): The Admiral in the 77th's colours
Casper: "Jorgensen can just wear plain 77th armour".
- **Admiral Jorgensen wears what his men wear:** the 77th's plain trooper armour, gold stripe and all. He still goes without a helmet and keeps his grey hair and beard. The navy blue set from v0.94.2 is gone.
- For other code: kit `77_trooper`, paint `jorgensen` (only his hair and face are his own sheets); `hc_admiral` is out.
- Checked: the opening and the sabotage played from start to end.

## v0.95.1 (Dec 22): The crew's hands
Casper, after playing v0.93: "they hold the cup to sip it a bit weird, their hand mangles", "their hands are currently going under" the plate, "he still bends his arm backwards to take his backpack off", Soi's rifle "floating on his back" and him "breaking his arm to do so", the trooper with Minks "just dancing around", and hands "clipping into their forearms instead of crossing".
- **Why hands looked mangled.** A clone without a rifle never worked out where his palms are, so everything he held sat on his wrist and his hand faced any way it liked. Every clone knows his palms now, which puts every mug, tray, spoon, crate, broom and datapad where it belongs (the datapad used to face the deck).
- **The cup** goes to his mouth (it went to his eyes), held round its side with his forearm under it.
- **The tray** lies on two flat hands with his thumbs over the rim. While it lies on the counter or the table he has it by its sides.
- **The backpack.** He takes both straps, one comes off, and the pack slides down his back by the other while that arm goes down to hang at his side. It goes on again the same way. His arm never goes behind him.
- **Soi's rifle** hangs behind his right shoulder from a strap you can see. His hand goes down past his hip with it and lets go. Sat on a bench it hangs a little higher.
- **Talking is standing still.** One idle swung its arms every three seconds and three men had it, along with "bored", which five had. Nobody dances any more, and a man in a talk stands at ease, with his hands on his belt or his arms folded. Big hand movements come at most once in half a minute, small nods more often. Hunker is bored once in a while instead of most of the time.
- **Folded arms** are a real pair of folded arms now, one forearm over the other and a hand tucked in. Hands on the hips, on the belt, at the chin and behind the back had the same trouble and are done again: every hand lies on something.
- **Fixed:** Soi had no head when he took his helmet off at the table. (Godot leaves out what it thinks is outside the picture, and looks where a man would be if he stood up straight.)
- **Fixed:** a man who had carried a datapad had it in his hand again when he took his helmet or his pack off.
- For other code: a place for a hand in `CrewHands` can say how far the thumb is hooked round an edge, `TrooperRig.lay_hand` takes a grip below 0 for a flat hand, `CrewLife.CALM` are the ways to stand in a talk, and `LAID` in `tools/bake_walks.gd` lays baked hands with the same reach the game uses.
- Checked: close-up pictures of every hold on men with and without a rifle, a pack and a datapad, a dinner rush, nine minutes of jobs, all 62 chats, beds, the hub before and after a mission.
- Casper's eye: the backpack and the rifle, in motion.

## v0.95 (Dec 22): The slabs, forts and platforms get the same treatment
"Make EVERYTHING look better!!!!", continued. The sloped slabs, barricades, big fort buildings and raised platforms wore one cloudy grey paint on every world.
- **Weathered concrete or steel** that fits each world: sandy on the deserts, bluish on Mygeeto, mossy at the foot on Kashyyyk and Felucia, rusty plates on Mustafar.
- **They show their age.** Rust in the seams, dark streaks from the top, plaster broken off, cracks, a faded band of paint on the tall ones, the ground's own dirt at the foot, and snow, moss or sand on top.
- **Raised platforms are built up** from bays with a hatch, a vent, pipes or braces in each, a worn steel lip, corner posts and plated floors. The ramps have solid sides and ridges to climb by.
- **Gun turrets** have scraped and stained armour.
- Nothing changes in how they play: platforms are as high and as wide as they were, and the slabs stand where they stood.
- **Fixed:** the crystals you can hide behind on Mygeeto, Christophsis and Umbara were wider than their tile, and men walked through their points.
- **Fixed:** big buildings on sloping ground no longer hang a corner in the air.
- For other code: `CompoundKit.fort(piece, world)` paints any piece of the fort pack, `CompoundKit.build_decks` builds the platforms, `CompoundKit.scuff(node, colour)` wears down any clean model. `EnvProps.fort_paint` and `_Batch` are gone.
- Checked: photographed on all thirteen worlds, eleven maps with nobody inside a wall or walking through one, whole fights on Mygeeto, Coruscant, Felucia and Christophsis.
- Casper's eye: too cracked, or just right?

## v0.94.4 (Dec 22): Names that fit the scientist
- Two of the scientist's five possible names in the escort mission are new (Soren Marsk, Ivo Doran), to go with the old man he is now.

## v0.94.3 (Dec 22): Out of the gunship like men, not mannequins
Casper, after playing: "Lets improve the animations drastically for everyone jumping / climbing out the LAAT when it lands". (Earlier, on the same scene: "they jump out, some drop, one grabs the door to assist him", and "floating and walking on air".)
- **What it was.** Every man left the door standing up and came down through the air in the same upright pose, his rifle fixed at his shoulder. The whole landing is rebuilt on the rifle set's real jump clips.
- **Four ways out, by the order they go.** One rides in at the door with a hand on its post, and steps off the sill still holding the handle until his arm is straight. Some jump with both feet from a crouch (the first of them waits on a knee at the sill while she comes down, and rises into his jump). Some come from the back of the bay at a run and leap off the edge in their stride. One puts a hand on the deck and drops off the sill beside it. They go in pairs, a moment apart, and no two at the same instant.
- **In the air their hips fly the arc a thrown thing flies,** legs drawn up, then reaching for the ground. The landing clip is timed so its boots meet the ground when he does.
- **Their knees take the landing.** His hips are caught the way a weight is caught on a spring, and a boot that has come down stays where it came down (within 9 cm). A man who jumped comes up out of his crouch into his run; a man who leapt lands on a striding boot and keeps running.
- **The run to his tile is a run.** He gathers way instead of starting at full speed, his run is played by the ground he covers so a boot that is down stays down at any pace, his last strides brake him, and the last of them puts his left boot down ahead of him: on that he drops to a knee with his rifle up, or brings his other foot up and stands (five kneel, three stand). The kneeling ones get up as the camera lifts, not all at one moment. No boot goes under the ground or hangs over it.
- **He runs where a man would.** Straight for the furthest point he has a clear line to, tight round the cover in his way, instead of from the middle of one tile to the middle of the next with a square corner at each. A turn he can't avoid in his last strides he slows for.
- **Nobody lands on a mate, runs through one or over the place one is kneeling.** Each man's whole way is checked against the men who go before him, and one who would get in the way is held at the door a few tenths of a second longer, or runs round. (The first rebuild had a leaper coming down three centimetres from the man off the door post; measuring the men against each other found it.) The closest two men come on the ground is about a metre.
- **Officers do it with their pistol clips** (their own run, walk and kneel).
- It takes about 9 seconds when their tiles are near the edge (it was 7.7) and about 10.5 when they have twenty metres to run. A click or a key skips it as before, and two or one man get the same jumps without the door-post man.
- For other code: `TrooperRig.drive_to(clip, at, speed, blend, slack)` plays a clip on somebody else's clock (he is `at` seconds into it now, eased back onto it if he drifts), `TrooperRig.height()`. Worth knowing: an `AnimationPlayer`'s blend runs at the clip's speed, so a blend into a clip played slowly has to be given `seconds x speed` or it takes far too long. In `scripts/battle/drop_off.gd`: `STYLES`, `GO`, `EXITS`, `ENDS` (who goes how, when, and how he ends), `RUNS` and `STEPS` (the clips' own marks, measured), `_plan()` (one man's whole part), `_meets()` (who he would run into), `_route()` and `_clear()` (his way to his tile), `_stride()` (a leaper lengthens a stride only while both boots are in the air).
- Checked: every man of the landing measured every frame (boots over the deck and the ground, hips, speed, turns, how far a planted boot travels, how close two men come), on squads of one, two, three and seven, with officers, on Anaxes, Felucia and Kamino, near and far tiles, skipped early and in mid-jump, and with the classic ride (which has no landing). Side-on and close-up pictures of each way out, and the game's own camera. The ride and landing in a real battle with the music (9 checks). Lowest a boot gets: 1.3 cm over the ground, its own sole.
- Casper's eye: the motion was judged from still frames and the numbers. Which of the four ways out look right and which don't, and is nine seconds too long? Nobody helps another man down yet; that is the next thing to add if he wants it.

## v0.94.2 (Dec 22): Admiral Jorgensen
Casper: "try find a model for an admiral, if not, yeah just give him clone armour and no helmet". About 65 searches found no officer we may use, so it's clone armour.
- **He has a face now.** In the Bastion's hangar he stands across from Minks as a live model instead of the drawn stand-in: grey hair and beard, grey brows, a lined face, no helmet.
- **His uniform is High Command's, an admiral's cut of it:** the Navy's in a deeper blue, gold where Tallis has silver, four rings on the cuffs, a pauldron, and a rank plate on his chest with three red and three blue tiles.
- For other code: `Cast.GUESTS.jorgensen`, kit `hc_admiral`. A kit's own `<tex>hair` and `<tex>face_clone` sheets give a man his own hair colour and skin.
- Checked: the opening and the sabotage played from start to end, and him from every side.

## v0.94.1 (Dec 22): Up on his feet without a slide
- A man who gets up off the ground (revived, or thrown over by a blast) slid most of a metre back to the ring under him once he stood. The ring goes with him now and he walks back to his place.
- Checked: 36 men thrown by blasts and 10 dragged, all of them end up where they should; a whole fight on Felucia without errors.

## v0.94 (Dec 22): Beside the 91st, the 100th and the 50th
The other three of Casper's "Fight beside them once", so now every regiment we've painted can be met. Each call comes some turns after the last one, each fight is of its own kind, and winning puts that regiment's armour in the lockers for good.
- **The 91st Headhunters, Saleucami: blow their guns.** Lt Looker has riders on the net. Sgt Merrick, Sgt Mellow and Pte Crash have found the two guns that shoot every transport down, and they're out of charges. Plant one on each and get clear.
- **The 100th Clone Company, Umbara: get Ante out.** The droids have Pte Ante in a cell and Sgt Deuce is going in for him. Lt. Rook isn't asking if he can come. He fights beside you for the first time, as an ARC with all four of his perks. Commando droids stand guard there.
- **The 50th Saberjowl, Utapau: take down TX-19.** Cpl Starrs has made friends on the net: Sgt Mixa, Cpl Whisk and the 50th's own Pte Bell. One tactical droid runs every droid on the planet. Bring it down and the rest stop. Captain Uro comes along.
- **Their armour, every class,** the way Casper approved each model: the 91st in dark red and grey with a pack, and Recon and Veteran paint (sergeants wear the Veteran's); the 100th in black on white with chest straps for the officers; the 50th in olive and brown, its commander with the sun visor, helmet pads and comms.
- **The named men wear their own paint** in the fight and on the holotable: Merrick's straps, Mellow's half red helmet, Crash's cracked one, Deuce's spades, Ante's poker chips, Mixa's box and aerial, Bell's macrobinoculars, and Whisk with his RPS-6 up the side of his back and the bandolier.
- **If the man who picked up the call has fallen,** Chime says his lines.
- Dev menu: "Meet the 91st", "the 100th", "the 50th" for the armour alone. "Next call" and "Down beside them" go through all of them in order.
- For other code: a row in `Beside.FIGHTS` can have a `boss` (a tactical droid by name), a `prisoner` and `first` (how many droids are there when you land). `REGS` "strict" keeps a regiment's men to the gear in its own list, whatever their rank. `Cast.ALONG_CLASS` is what a [C] fights as. `assets/models/rps6_back.scn` is the launcher (`tools/bake_rps6.gd`).
- Checked: all five regiments from the call to the armour, lost and won, saved and loaded, an older save, the world taken some other way; all fourteen classes in each armour; 350 fights played by the computer (won 49 in 50, one to three men down).
- Casper's eye: everything they say, who hears which call, their ranks (Merrick, Mellow and Mixa are sergeants, Whisk a corporal, the rest privates), and what each fight is about.

## v0.93.1 (Dec 22): The medic bends his elbows
Casper: "With the medic ability, his arms stretch out super straight can we make that look more natural."
- **He gets close.** He used to stop up to 1.3 metres short of the man and reach for him with both arms locked. Now he steps in beside him, not in front of his rifle, and leans in until his elbows have their bend.
- **Medkit:** one hand on the man's shoulder, the other goes to the pouch on his belt and puts a bacta patch on the wound. The same when the man crouches behind cover, and on himself.
- **A man on the ground** (stabilise and Revive): he kneels over him and works with both hands, from a real recording.
- **Revive:** the man gets up from where he lies. He used to pop up a metre away with his rifle held out in front of him.
- **A slung rifle has a sling:** a strap over the shoulder, and the rifle hangs straight down from it, also while he drags somebody. An officer's pistol goes in its holster.
- Pointing at something: the arm is no longer locked either.
- For other code: `BodyLayer.hands[side]` takes a fourth entry that lays the palm flat on a point, `lean_in` lets his back follow his hands, `Fighter.get_up(view.lies(u))` puts a man back on his feet, `rig.slung = 1.0` hangs the rifle on its strap.
- Checked: 160 random pairs on four worlds, no arm locked and nobody inside anything; whole fights on Ryloth, Mygeeto and Anaxes without errors.

## v0.93 (Dec 22): They feel how the war goes
The last step of the walking clones (Casper: "Build it as drafted"), and his note that they "rotate shifts as we need 3 people awake at all times".
- **After a win the mess hall fills up,** six men at a time instead of two, and they talk about the fight by name: who tripped over which droid, who made the hole. After a loss they keep to the bunks and say less. A battle in space has its own chat, down in the hangar.
- **A wounded man lies in the medbay** till he's healed. He limps there by himself, his helmet and his rifle on the deck beside him. His mates look in on him, and you can talk to him as he lies there. If the table's taken he has a bunk.
- **Two at a time sleep in the bunks,** helmet and pack beside them, everybody but Minks and Uro in turn. Press E and he mumbles that it isn't his shift. A man with something to tell you gets up for it.
- **After a death** fewer of them walk about, nobody jokes, and the few things they say are about him.
- **Aboard the Bastion,** before the first mission, they walk about too, and trade stories about Minks: the bridge, the tank, the grenade. Chime asks him about them.
- **21 new chats** (62 now), each with its own answers when you walk in on it. Most of them pick whoever was in the fight, whoever stayed home and whoever is hurt.
- **You hear about twice as many chats.** They used to arrange to meet in a room you had just left, and nobody said a word till they'd given up. Now they meet where you are, and drop it when you go.
- **Fixed: the crew never stopped mourning.** A death was noted by the clock on the wall and compared with the war's own clock, so it stayed fresh for ever. They mourn for twelve turns now, and old saves are put right.
- **Fixed:** a man on the floor lost his head when you looked straight down at him.
- For other code: `CrewRest` (a man in bed), `CrewMood` (what the day does to them), `Game.last_fight()`, `roles` and `when` in `CrewChats`, `info.beds` in the room dressing, `CrewWalk.abed(id)`, `TrooperRig.lies_down`.
- Checked: twelve minutes aboard in each mood, a wounded man from the fight to his bed and out of it again, every chat with every answer, the dinner rush, the jobs, both lifts, a mission and back, and the hub test.

## v0.92 (Dec 22): Perks, Casper's notes
Casper: "Medic and spotter are a tad broken", Forward Observer "1 or 2 hits could be better", Range Finder "seems a bit crazy", "Signallers direct line feels a bit too similar to spotters", "Pilot maybe make the strafing runs a bit weak". And on changing a perk later: "Credits and they go down a rank".
- **Medic, Not on My Watch:** only the first clone to go down in a battle is stable at once. Everybody else bleeds as usual. Deep Pouches is one more medkit, not two.
- **Spotter:** Forward Observer brings 2 orbital hits, not 3. Range Finder lets the squad shoot at a marked droid from 2 tiles further away, and does nothing else. Target Marked is +5 aim, not +10.
- **Signaller:** Direct Line is gone. His mastery is **Blackout**: he shuts down their comms, every enemy drops its overwatch and has one action less on its next turn. Once per battle. A signaller who had Direct Line picks it up for free.
- **Pilot:** a strafing run does 2 damage, not 3 (3 with Rockets Hot).
- **Swap a perk:** click the one he passed over on his Perks tab in the lockers. It costs 50 to 200 credits, by rank, and he goes down a rank. He loses the perk that came with it and picks again when he has earned it back. The button asks twice.
- Back on Your Feet and Dust-Off also work on a clone who has already been stabilised.
- A rank he gets back this way isn't sent to the tracker again.
- For other code: `Perks.swap(t, id)`, `swap_shut`, `swap_cost`, `swap_loses`, `Game.demote(t)`, `u.cut_off` on a unit under a Blackout, `battle.lies(u)` (down and still on the field).
- Checked: 159 checks of what the cards promise. Against three stronghold squads, sergeants win 82% to 89% of test fights (86% with the old perks), warrant officers 92% to 94%.
- Casper's eye: the price of a swap, and whether Blackout is the signaller he had in mind.

## v0.91 (Dec 22): Real walls on the droid compounds
Casper: "make EVERYTHING look better!!!!" and "none of these blocky textures". The compounds were plain boxes in one paint, the same on every world.
- **Each world builds with what it has.** Cracked clay on Geonosis, Tatooine and Anaxes, old stone on Ryloth and Utapau, tree trunks on Kashyyyk, streaked concrete on Coruscant, Mygeeto and at the first outpost, painted steel on Kamino, Christophsis, Felucia and Umbara, rusty plates on Mustafar.
- **They're built, not boxed.** Walls lean in from a wide foot between heavy pillars with sloped caps. There are ribs and struts, vents under the cap with a lamp behind them, pipes up the outside and an awning over each door.
- **They've been standing there a while.** Rust and rain run down from the caps, the ground's own dust climbs up the foot, edges are worn bare, snow lies on top on Mygeeto and moss on Felucia and Kashyyyk.
- Steel plate floors inside, and scraped steel doors in a frame of the building's own metal. A vault's door is still the red one.
- Nothing changes in how they play: walls are where they were and as high as they were.
- **Fixed:** a big root arch or rock beside the field could reach in over its edge, where men and bolts met it.
- For other code: `CompoundKit` (`scripts/battle/compound_kit.gd`) builds the whole thing as one mesh with four materials; `SKINS` has a row per world. `CompoundKit.mat(world, "wall")` gives you the same wall for something else.
- Credits: `assets/ground/README.md`.
- Checked: compounds photographed on all thirteen worlds; on eighteen maps nobody stands in a wall or walks through one; whole fights on Kashyyyk, Kamino, Ryloth and Coruscant. It draws about as much as the old one.
- Casper's eye: is a wall too dark or too dirty on any world?

## v0.90 (Dec 22): Lt Looker's team
Casper on whether Crowe, Plasma, Starrs, Finch and Looker can die: "CK". So they live on the ship, they go on missions, and whoever falls is gone from the hub with his story unfinished.
- **A second team.** Once Anaxes is free, Lt Looker radios in: his team is ready for missions. Looker (BARC), Cpl Starrs (signaller), Cpl Finch (spotter), Pte Plasma (medic) and Pte Crowe (infantry), each in his own paint. Send them where you like, promote them, change their kit. Finch, Starrs and Looker have perks for you to pick straight away.
- **If one of them dies** he's gone from the ship: his bunk, his bench in the lockers or his desk in the reactor room stays empty, the others mourn him, and his handbook turns up in his locker.
- **The Mixoo-1 has 12 berths** instead of 8, so they fit beside Soi's team.
- Campaigns that are past Anaxes get the team on loading, aboard the Mixoo-1 or the first ship with room.
- For other code: `Cast.LOOKERS_TEAM`, `Prologue.second_team()`. `Cast.info(id).tag` is there for everyone now.
- Checked: when they report, their paint and classes, one falling and one wounded, an older campaign with a full Mixoo-1.
- Casper's eye: their numbers and Looker's class are my picks. Vale is a [CK] too, but he still stays at the research table and goes on no missions.

## v0.89.2 (Dec 22): The escort mission counts its shots right again
- Since the new perks (v0.88), every shot in the escort mission was worked out wrong: the scientist's perks were in the wrong form, so perks in the whole fight failed quietly. Fixed. The rescue mission was fine.
- Checked: twelve escort and rescue missions without pictures and one of each with, no faults.

## v0.89.1 (Dec 22): A real scientist to escort
Casper picked him: "Yes, get him."
- **The man you walk to the gunship is no longer a bareheaded clone.** He's an old man in a green coat and a blue apron, with robot hands, carbon legs and camera eyes.
- He walks, runs, crouches behind cover, limps and falls like everyone else: he stands on the clones' skeleton, and his coat goes with his legs.
- **His hands are empty now.** An unarmed man used to run as if he held a rifle.
- For other code: a trooper with `"scientist": true` gets the look "scientist" (`TrooperRig.look_for`), and `Fighter.BARE_FOR` lists what an unarmed man plays instead of the rifle clips.
- Model: "Scientist character" by honky (smartinius), CC BY 4.0, cut from 32 MB to 2 MB. Credit in the README.
- Checked: ten escort missions played through without pictures, one with, and his moves filmed on Geonosis and Anaxes.

## v0.89 (Dec 22): Beside the 38th on Christophsis
Casper picked "Fight beside them once" for how you meet each new regiment. The first one is in: win a fight beside them and their armour is yours for good.
- **A call for help.** Some turns after Soi's, Pte Bell wants a word: he's had a tank crew on the open band for an hour. Sgt Hatch, Cpl Tread and Pte Gauge of the 38th are stuck beside their dead tank, with droids coming and a recovery ship on its way.
- **Hold the ground by their tank.** Fly a ship with a detachment to Christophsis and choose Relieve in its orders. A gunship lands your men beside the crew, with Captain Uro along. Keep the droids off for seven rounds. The wrecked tank lies on the field, right beside you, and you can fight from behind it.
- **The 38th Armoured Division's armour is in the lockers** once you've won: tan and black on white, every class, with paint for medics, ARCs and commanders. Officers wear a kama and their chest strap, and only the medics carry a pack, as Casper had them painted. The crew wear their own armour in the fight and on the holotable when they thank you.
- **One call at a time.** The other regiments will come the same way, a few turns apart, never more than two waiting. If you take the whole world instead, that gets them out too. If the man who should tell you has fallen, Minks does.
- **Soi's rescue is unchanged.** It runs on the same code now.
- **Fixed: crew who want you.** Someone waiting for you in another room (Bell in the hangar, Rook in the lockers) no longer goes missing from the comlink, and Talk on your checklist takes you to him.
- Dev menu, "CALLS FOR HELP (v0.89)": the next call now, or straight down beside them. And "Meet the 38th" for the armour alone.
- For other code: `Beside.FIGHTS` (`scripts/beside.gd`) is one row per regiment: world, who asks, their men (`Cast.ALLIES`), the droids, which mission it is and its own words. A mission can have a wreck on the field (`landmark`). `Bodygroups.REGS` says what a regiment's officers wear and whether it keeps its packs off, and `add_parts` puts the chest strap on any plain model (`tools/bake_chest_straps.gd`).
- Checked: both regiments from the call to the armour, lost and won, saved and loaded, an older save, the world taken some other way; all fourteen classes in the 38th's armour; 80 fights played by the computer (won 19 in 20, two or three men down).
- Casper's eye: what everyone says (all mine until you write your own), and whether Bell is the right man to hear a tank crew.

## v0.88.1 (Dec 22): Kashyyyk's trees, and shields that catch stray bolts
- **The trees you can stand behind on Kashyyyk** were 60 metres tall by mistake: men walked through their trunks and the leaves hung in front of the camera. They are 7 to 13 metres now and stand in the middle of their tile.
- **Leaves open up** where they would hide a man, or the tile you point at. On every world with trees.
- Leaves no longer stop a bolt; trunks and branches do.
- **A stray bolt stops at a droideka's shield.** One meant for somebody else flew straight through before. It costs the shield nothing. A miss at a droideka now goes round its shield.
- No more error lines when a second battle starts while smoke from the first is still in the air.
- For other code: `MapLand.open_for(eye, places)` is what opens the leaves; a node handed to `EnvProps.fit_height` needs its "size" meta.
- Checked: three Kashyyyk fields with nobody inside or walking through anything and no bolt through a wall, whole fights on Kashyyyk, Felucia and Geonosis without errors.

## v0.88 (Dec 22): Pick your perks
Casper: "Flesh out the perk system for each class a little more, improve on the icons and abilities and make them rewarding", and of three ways to do it he picked "Pick one of two each rank".
- **One of two at each promotion.** Lance corporal, corporal and sergeant each offer two perks and a clone takes one, so your two medics need not be the same medic. Warrant officer brings the **mastery**, the one big thing only his class can do. All 14 classes have a full tree now: 98 perks. Until today only five had one, with 15 perks between them.
- **A sergeant's perk is a new button in battle.** 29 of them, two for each class and one from a mastery. Infantry pin a droid down or fire twice. The medic gets a man who's bleeding out back on his feet, or throws a bacta bomb. The spotter puts up a flare, or calls in the fleet's guns. Recon throws smoke, the sniper goes for the head, the pilot has a gunship winch a wounded man out, riot control bashes a droid into a wall, ordnance fires a rocket or a droid popper, the BARC trooper hauls a droid in on a cable, the ARF lays snare mines, the ARC fans both pistols.
- **Every button is something to see:** the smoke hangs and thins out, the flare burns over the field, the supply crate drops on the ground and stays there as cover, the mine blinks until something treads near it.
- **The battle bar has room for them.** Up to three class buttons (4, 5 and 6), each with a small tag: how many are left, or how many turns until it's ready again. Point at one and the pane says what it will do right now, to whom, and whether your own men are in it.
- **Being promoted is a moment.** The Armoury shows his tree as rank badges with two medals each; gold ones are waiting for you. Click one to read it, once more to give it to him. The roster says "Ready for a perk", and after a battle the promotion screen offers the choice there and then.
- **New icons:** 69 for the perks and 29 for the buttons, all in the same white line on the hologram glass.
- **The droids don't get off lightly:** when the computer fights a battle for you, it uses the perks and the buttons too.
- **Your clones keep what they have.** Perks from before still count, one per rank. Where a man had two that are now a choice, he keeps the first and picks another for free.
- Dev menu, test battle: "Perks: first of each pair" or "second of each pair", ranks up to warrant officer, and all 14 classes.
- For other code: `Perks` (`scripts/perks.gd`: `TREES`, `owned(t)`, `waiting(t)`, `take(t, id)`, `fill(t)`), `PerkTree` and `PerkCard` (the pictures), `BattlePerks` (`scripts/battle/perk_rules.gd`, what each one does), `PerkFx` (`scripts/battle/perk_fx.gd`, what each one looks like), `Abilities.UTIL` (the buttons' numbers), `tools/perk_icons.py` (the icons).
- Checked: 138 checks that every perk does what its card says; 224 fights with each class at both ends of its tree; the odds against three droid squads: rookies as before (about 80%), sergeants 91% to 97% where it was 86%; every button looked at on the field; older saves; the tests for the Armoury, handbooks, reports, bleeding out and the tutorial.
- Casper's eye: the perks themselves and their names (all my picks but the "one of two"), and whether a clone may change his mind later.

## v0.87 (Dec 22): Cliffs, trees, tracks and new ground on the battle maps
Casper: "make EVERYTHING look better!!!!" This is the land round and under the fights.
- **Cliffs close the fields in.** Scanned rock faces stand round the back of eleven worlds in each world's own rock: red on Geonosis and Anaxes, pale on Utapau and Ryloth, snow on their tops on Mygeeto. They stay low enough to see the mountains behind them. Rock arches up to 38 metres wide stand among them.
- **Things grow.** Kashyyyk has great trees 27 metres high, jungle trees, tree ferns and roots you could walk under; the firs are gone. Felucia has red trees, violet and pink plants as tall as a man. Umbara has black plants that glow at the rims. Ryloth has quiver trees, the deserts dead trees and trunks.
- **New ground on twelve worlds,** and **a worn track winds across every field** in the open country. Geonosis, Anaxes and Tatooine have cracked mud, Mygeeto frozen pools, Kashyyyk fallen leaves, Coruscant laid slabs.
- **Puddles** that mirror the sky on Kamino, Coruscant, Kashyyyk, Felucia and Umbara; cracks, worn concrete and yellow warning stripes in the cities.
- **Vents smoke** on Mustafar (glowing) and steam on Geonosis.
- Two giant sea shells lie half buried on Utapau.
- Where the ground changes, the edge frays: from above it used to look like a stain.
- The new trees and rocks stand off the tiles, so nothing there can be taken for cover. On Kashyyyk a few tiles have a tree to stand behind, as before.
- For other code: `MapLand.WORLDS` has four new lists per world: `cliffs`, `hero`, `grow` and `marks`; `Terrain.GROUND` has a `path` layer. `MapLand.tree(rng)` gives one tree for a tile.
- Credits: `assets/env/nature/README.md` and `assets/ground/README.md`.
- Checked: all thirteen worlds photographed from low and high, test fights with the droids' turn on seven of them. Most maps draw a tenth to a quarter more than before, Kashyyyk a third less; memory is up by under 2 percent.
- Casper's eye: is any world too dark or too full, does Ryloth run smoothly?

## v0.86 (Dec 22): The crew's handbooks
Casper: "I don't want it to be that you have every 77th armour from the start and meeting and researching different roles gives different armour and classes", "by talking to hunker for the first time and asking him about being a pilot he can give you the handbook he crafted up when he was in pilot school, you can give this to the research table in a classes tab and this is how you unlock a pilot class", "At the start let's have just the basic class of infantry unlocked, people with existing classes keep theirs".
- **You start with infantry.** The other thirteen classes come from your crew. Clones who already have a class keep it, with its armour, whether you've unlocked it or not.
- **Ask about their trade.** Talk to Hunker and there's a new thing to say: "What's it like, being a pilot?". He gives you his handbook, "How to Fly, and Mostly Land". Eleven others have one too: Cider (medic), Finch (spotter), Marker (sniper), Starrs (signaller), Vale (Military Police), Bell (ordnance), Crowe (riot control), Soi (recon and ARF), Looker (BARC), Rook (ARC) and Captain Uro (commando).
- **ARC and commando are earned** (his pick). Rook has to have told you about the eleven men he lost, and Uro has to have fought beside you. Both classes are for Sergeants and up.
- **Hand it in at the research table.** Vale's desk has a **Classes** tab with every book on it, each with its own cover. He reads one at a time, beside the ship projects, for nothing but time: 2 to 6 hours, less with Research Stations.
- **Then the class and its armour are yours:** the 77th's, the plain one, and that of every regiment you've met. From the start only the trooper's armour is open.
- **Kamino sends infantry, and the crew trains them aboard** (his pick). In the lockers, open a clone's Perks tab and press **Train him**. Whoever wrote the handbook teaches him, over 4 turns for most classes. He can still fight as infantry while he learns, and his teacher calls in when he's done. What a man has learned he knows for good: he can switch back and forth.
- **If a man falls before you asked him,** his handbook turns up in his locker, and without a teacher your men learn from the book alone, which takes half as long again.
- The comlink says when there's a book to hand in and when new men are waiting to be trained. The Armoury shows a padlock on locked classes and says who to ask. New page in the help: Classes and handbooks.
- Dev menu, "CLASSES (v0.86)": get every handbook, finish reading, finish training, unlock everything, or forget it all.
- For other code: `Handbooks.known(class)`, `known_list()`, `hint(class)` (how to get it), `kit_ok` and `paint_ok` (what a man may wear); `Training.ready(t)`, `open_to(t)`, `start(t, class)`, `learning(t)`.
- Checked: every man asked and every book handed over, read and filed; armour lists before and after; training start to finish, saved and loaded halfway; an older save; a new campaign after a finished one.
- Casper's eye: who teaches what (only Hunker is yours, the rest are my picks), the books' titles, and what they say.

## v0.85 (Dec 22): Droidekas, commando droids and tactical droids
Casper asked for a tactical droid "and any other assets we might be missing". Three new kinds of droid, with rules of their own.
- **Droideka.** It rolls or it fires, never both in one turn. Rolling, it is a wheel with no shield, and quick (8 tiles). Then it opens up, and its bubble stops the next 4 points of bolts, whoever fires them. Three ways through: shoot the shield down together, throw a detonator, or fire from the tile next to it, inside the bubble. An overwatch shot that catches it rolling finds no shield either, and a stun round knocks the shield out. Leave it alone for a turn and the shield is whole again. It never uses cover.
- **Commando droid.** Six tiles a move, a better shot than a B1, and overwatch shots at it are at -25.
- **Tactical droid.** Droids within 6 tiles of it shoot at +10 for as long as it stands. It leads from behind. All four Separatist generals look like one now, and so does the droid captain of a crippled ship.
- **When they turn up.** Your first three ground fights are still against plain B1s. After that a few take the place of B1s, more on well defended worlds, most on the strongholds. Big ships carry a few commandos. The landing screen says what was sighted, with one line about a kind you haven't met.
- **On screen:** a blue bar over the droideka's health is its shield, the aim pane says how much it will stop, and bolts light up the bubble where they hit.
- **Every droid carries a real E-5,** held the way v0.83 taught them.
- **Dev menu:** "Special droids" in the test battle (none, a few, more, stronghold).
- The landing screen stays in the middle of the screen when it has a lot to say.
- For other code: `DroidKinds` (`scripts/battle/droid_kinds.gd`) has the numbers (`KINDS`, `MIX`) and `armoured(u)`, `shielded(u)`, `soak(u, dmg, near)`, `pop(u)` (shield out). A trooper's `model` makes him one of them, `u.kind` says so in a fight.
- Checked: about 3,500 fights without pictures. Six rookies against three droid squads win 82% with B1s only, about 72% with some of the new ones and 45% against a stronghold's, with the computer playing both sides; seven sergeants still win nearly all. Whole battles on three worlds, boarding fights, and four maps for walking through things and shooting through walls.
- Casper's eye: is a shield of 4 too much or too little, and are three quiet fights enough before they come?

## v0.84.1 (Dec 22): A Recusant that looks like one
Casper: "yes build your own but make it look actually good not a blocky mess please", then "Put her in".
- **The Recusant destroyer is our own model.** The flat grey triangle is gone. She has the pointed front shell, the big hump behind it, an open skeleton hull with a gun gallery and pipes underneath, sleds on both sides, the great twin gun under her chest, decks full of masts, a green-lit bridge, a thin neck and three thrusters on struts. Painted in worn Separatist tan with chipped blue bands, soot running aft and small lit windows.
- **She shows up everywhere a Recusant did:** space battles, their reinforcements and retaliation fleets, and the cutscenes. On the holotable too.
- **Her weak spots are where they belong.** The guns to aim at are the one on her keel and the two on her sleds, the bridge is at the front of the deck, the engines at the back. Engine glow comes out of her three real nozzles, and she breaks in two like the other ships.
- About as heavy to draw as a Venator (55,000 triangles).
- For other code: a ship whose guns, engines and bridge are nowhere near the usual places gets her own list in `SpaceCombat.HP_SPOTS`; those are used exactly as written.
- Checked: the battle tests (controls, orders, every world), her hit points and engine lights measured on the hull, and pictures of her fighting, dying and close up.

## v0.84 (Dec 22): Everybody has a job
Casper: "clones are NPC's and walk around by themselves to different rooms to do different things", and of the free animations "yeah lets use those animations". So far they walked, stood, talked and ate. Now they get on with things.
- **In the hangar:** Bell kneels at the gunship and cuts and welds, with sparks and light on the hull, or beats a bent hatch on the fuel cart flat. Looker polishes her nose. Crowe, Finch or Looker carry crates from the wall to her door, and some other time back again. The crates stay where they were put.
- **In the reactor room:** Plasma and Bell weld at the core's rail.
- **In the mess hall:** Starrs, Halves and Dumpling take the broom from the wall, sweep up the aisle and back, and put it where it was. Finch dances by the window when nobody's looking. Walk in on him and he stops, and says something about it.
- **In the locker room and the bunks:** push-ups, jumping jacks and stretching, and a guitar by the rest rota that Soi, Crowe and Starrs take turns with. You hear it from the corridor, faintly once the door is shut.
- **They stop for you.** Talk to one and he finishes what he can't drop, gets up and puts his tool away first. Pass him by and his greeting is about what he's doing.
- Nobody plays, dances or does jacks after a death, and a wounded man does none of it.
- **Five new places at the far end of the bunk room:** on the edge of two bunks, round the second bench and at the lockers.
- Six small sounds: a broom, a cloth, a crate, a hammer, a welding torch and the guitar (`tools/job_sfx.py`).
- For other code: `CrewJob` (one man's job, a list of beats), `CrewTools` (the tools and where they live), `CrewHands` (his hands on whatever he holds, shared with `CrewMeal`), `"jobs"` in `CrewLife.MEN` and in the places, `TrooperRig.play_part` and `close_hand`. A rig with the meta `job` does no gestures.
- Checked: an hour of jobs in four long runs, with you walking up to talk in the middle of them (all begun ones finished, tools back in place, no crate lost, nobody stuck), a dinner rush, the chats, both lifts, a mission and back, and the hub test.

## v0.83 (Dec 22): Story pictures photographed in the game
Casper: "lets try make these scenes look less AI generated and more rendered in game", "it is our game just take photos from the game".
- **Thirteen of the fourteen story backgrounds are photos out of the game itself now** (the Bastion's corridor on red alert stays: Casper named it as the good example). The same rooms, men, droids, ships, lamps and skies you play with, in place of the pictures made outside it. The war room, the medbay and the corridor are the Mixoo-1's own rooms, with their new doors; the canyon and the outpost stand on a battlefield of Anaxes; the Venator's bridge and hangar, the lab, the pods and the convoy's hold are built from the game's own pieces.
- **The stasis pods hold captured clones without helmets,** hands and feet in cuffs.
- **The rescue:** the blank man at the back is gone, you hang in your pod side on and no longer look into the camera.
- **The ship in the canyon** stands clear of the cliffs.
- **Droids hold their blasters with both hands,** in the pictures and in every battle: the right hand round the grip, the left under the barrel, the butt in the shoulder when they aim. Their E-5 is a new model too.
- The light on the men in front matches each new photo, and near things still slide past far ones.
- For other code: `DroidRig.E5_GRIP`, `E5_FORE`, `E5_BUTT` say where the hands and the shoulder sit on the blaster.
- Checked: all 18 story files played through with a photo of every picture, and a battle with droids standing, running, aiming and shooting.

## v0.82.1 (Dec 22): Real things on the battlefields
Casper asked for a search for "some assets, textures, etc so that the maps can be bigger, more detailed, etc". This is what turned up, on the maps.
- **Cover is made of real things now, and each world has its own.** Sandbags, supply crates, road barriers, slabs, pipes, drums, cargo under a tarp, containers, blast shields, silos, tall rocks and broken walls, 40 kinds. Some are two tiles long; a grenade takes half of one and leaves the rest standing.
- **Places around the fight.** Camps with tents and nets, workshops, fuel depots, ruins, a gantry crane, a droid rack, a landing pad, a watchtower, lamps and power poles, parked tanks of theirs and ours. Mustafar has scrap and pipes, Kashyyyk stumps and logs, Mygeeto snow and ice.
- **Tatooine has a town:** houses, an arch, a market stall, a tower and vaporators.
- **Wrecks from the war:** a gunship, a V-19, a vulture droid and both kinds of tank, some still smoking.
- **The cannon you blow up is a real gun.** It swings round, lifts its barrel and fires three shots over your heads, and it burns as itself when it goes.
- **The relay you defend is a generator** with rings that turn, and **the prisoner sits in a laser cage** whose bars flicker out when you cut him loose.
- **A man down behind a crate has his shoulder to it.** He faced it before, and his rifle's barrel was in the crate.
- For other code: `FieldProps` (`scripts/battle/field_props.gd`) has the tables: `KINDS` (each piece of cover), `WORLDS` (what a world uses) and `SETS` (the places around it). A new world only needs a row in `WORLDS`.
- Everything is credited in the README; `assets/env/field/README.md` lists every file with its source.
- Checked: twelve worlds looked at, a man behind every kind of cover on four of them, 700 runs and 4,000 shots round the new things on eight maps, whole battles of four missions. It draws about as much as before.
- Casper's eye: is any world too full now, or still too empty?

## v0.82 (Dec 22): Dinner for you too
Casper: "I'd like to be able to grab a meal and sit down".
- **Grab a tray.** Look at the pile of trays at the start of the mess hall's counter and press E (or F on Stew). A tray, an empty bowl and a mug land in front of you; hold the bowl out to Stew and he fills it. The clones wait their turn behind you, and you behind them.
- **Sit anywhere that's free.** Look at an empty place and press E: you step over the bench and sit down, and nobody else takes that seat. Whoever is at the table says something about it. You can look round, talk to them, and overhear them.
- **Eat.** E is a spoonful (keep it held to keep eating), F is a sip from your mug, and walking gets you up. Nine spoonfuls empty the bowl, which worries Stew. Finish one with company and the men at your table like you a little better for it, once a turn each.
- **Bring the tray back** to the slot at the far end of the counter, or go and ask for another bowl. Trays stay in the mess hall: walk out with one and it's left by the door.
- No hands on the tray, as you have no body in the hub.
- Four small sounds: a tray, a ladle of stew, a spoon and a sip (`tools/meal_sfx.py`).
- A clone who greets you from his seat goes back to his stew afterwards.
- For other code: `PlayerMeal` (what you look at, use and hold), `HubWalk.tall` (how high your eyes are), `CrewTalk.remark(id, text)` (a man says one thing over his head), `CrewWalk.somebodys` and `at_counter`.
- Checked: the whole dinner played by looking and pressing keys, with the seat, the counter and the way out; a seven minute dinner rush; the chats; the hub test.

## v0.81.1 (Dec 22): The last plain shapes in space are gone
From Casper's "any other assets we might be missing": four things in space battles were still boxes and balls. All four are our own models now.
- **The Hutt cruiser** is a fat golden beetle of a ship: overlapping shells with gold seams, two claws that curl round the bow, a violet palace dome with minarets, gun domes and six amber engines.
- **The orbital battery** is a six-sided armoured drum with a four-gun turret, a reactor glowing underneath and three pods that hold it in place.
- **The planetary ion cannon** is a great ball in a cradle on a stepped base, with coils lit along its barrel.
- **The shield generator** is a ring of fifteen armoured pieces with light between them, round a hub with a burning core. Its beam to the planet is soft light with pulses in it now, not a solid blue pipe.
- For other code: `StandIns` is gone. Every kind of ship is in `HoloMap.SHIP_MODELS` and `CineKit.SHIPS`, and `ShipRig` always builds from those. `data/ship_points.json` has the four new kinds; the others are as they were.
- Checked: a battle over Nar Shaddaa with all four (they fly, take hits and break apart) and the space tests.

## v0.81 (Dec 22): Real doors, no more stutter, and a bigger bunk room
Casper's playtest of the ship: "these doors are still all these blocky textures you made we need to fix it so the map has little to none of these blocky textures", and the clipping and stutters he listed.
- **Real doors.** Every door aboard is a modelled double door now: panels, vents, a lock ring and lamps, in a bolted frame, with a control box on the wall beside it. Side door, medbay, mess hall, reactor, lifts and cockpit each have their own size and lamp colour. The corridor has bolted arches.
- **Little to none of the blocky textures left.** Plain boxes all over the ship wear scuffed, painted metal with worn, cut edges. The wall lights that were grids of squares are readouts of the ship. The letters on every screen are drawn letters (they were little blocks), the cube crates and barrels in the war room and the hangar are proper cargo, and the weapon rack stands between real lockers.
- **No stutter on the first walk in.** The game built a room's lamps and materials when its door first opened. It now does every room once before you come aboard, behind the title picture, with a small loading note at the bottom of the screen. That is once each time you start the game.
- **No more space through the medbay door.** The door's panels were part of the corridor and vanished with it when you stood back in the medbay. The ship is there behind them now.
- **Signs.** ARMOURY and BUNKS hang from the wall as lit blades, MEDBAY with its red cross is a board over the door, all clear of the roof. MESS HALL, REACTOR and HANGAR 1 have boards too. The mess hall's menu for today and tomorrow fits its board.
- **Bunk room: 14 beds instead of 8,** in a room 3.6 m longer, with a second bench and a rest rota by the door: three watches, three men awake at all times.
- **Medbay:** the bin with the red lid stands by the cabinets, out of the counter, and the ceiling arms hang clear of the lamps.
- A check for things stuck in each other in every room found a few more: an ammunition box in a bunk, a locker in a wall post, a rifle rack in the armoury's door frame, two trays on one spot in the mess. All moved.
- For other code: `ShipKit.leaves/casing/board/control/metal/box`; a door's dictionary has `"leaves": [[node, x shut, x open], ..]` in place of `leaf/closed/open`; `RoomWarm.done = true` skips the loading note (it is skipped without a screen).
- Checked: the walk through every door with the frame times measured (the worst wait at a door went from 1.8 s to nothing you can see, in software drawing), the hub test (every room, every clone, both lifts), clones finding their way for hours, and a battle and back.

## v0.80.2 (Dec 22): Nobody in the wall, nobody through it
Casper, after playing: "When moving in ground combat, I can move clone troopers into some of the structures as they get full cover and clip into the wall", "When using the medkit the medics head stays locked front which looks silly", and "Sometimes the clones shoot droids through walls".
- **Men stand and run by the walls as they are drawn, not by the grid.** Doorways, posts, buttresses and big rocks stick out past their tile, and a man who took cover there stood in them. Now he feels for the real face of the thing, keeps his shoulder off it, and goes round it on his way.
- **A shot has to have a clear way.** Shots round a corner did cut through the wall: he didn't step out far enough, about one time in four, clones and droids alike. Now whoever fires steps out until nothing is in between, and the one who is hit leans out as far as it takes. Who can shoot whom hasn't changed.
- **A miss stops at the first thing it meets.** Before, it flew on through every wall behind the man until it came to the ground.
- **A shot at a man down behind a crate** goes over it, at his head, and not through it.
- **The medic looks at what he is doing.** His eyes are on the wound, he has both hands on it and his rifle on his back, and the other man turns his head to him. On himself, he looks down at the pouch on his belt.
- For other code: `BattleView.solid` (`Solid`) knows everything solid on the field as drawn: `between(a, b)` is the first thing in the way, `touches(at)` tells whether a man standing there is inside something. `BattleView.shot_line(u, target)` is where a shot really goes, `fit(mid, want)` the nearest place a man fits. Something new that stands on the field joins it with `solid.add(node)`, and `solid.drop(node)` when it is gone.
- Checked on eight maps: 6,500 places to stand and 570 runs, none in anything (it was one place in fifty and one run in twelve); 3,700 shots, two of which still graze the edge of a platform. Whole battles, drags and grenades as before.

## v0.80.1 (Dec 22): Four notes from the mess hall, Soi on watch, and not many beds
Casper: "droid phases through soup, when he takes his backpack off he fucks up his arm and twists it backwards", "when marker talks to the droid each time hes done he goes back to this weird lean idle animation instead of just standing normally", "can we get rid of the random beeps in the ship"; and from his playtest: "Lcpl Cider in the hub doesn't need the holding rifle animation, give it to someone else, hes a medic" and "Make a text mention of Minks saying he understands there are not many beds".
- **Stew stays out of the soup.** The pot stands beside him now, and he bends at the waist to it instead of tipping his whole body over: the ladle goes in, he doesn't. He turns to the pot to fill it and to you to pour, with a hand on the rim.
- **Taking a pack off** goes round his right side: his shoulders turn after it and the arm stays in front of them, all the way down to the deck behind the bench. Putting it on again is the same in reverse.
- **Everybody stands up straight.** Every standing clip leans back 11 to 17 degrees; it is 4 to 7 now, hips over boots, whenever a man in the hub stands on his own feet. Before, that was only taken out while he turned, so he slumped again after every line.
- **The random beeps are gone.** The lift still beeps when you press it.
- **Soi has the rifle now.** He stands watch with it in the war room and in the hangar. When he walks off, eats or sits down he swings it up over his shoulder onto his back, and he reaches back for it when he's on watch again. Cider reads his patients' notes; a medic who stands in for him has no rifle either.
- **Not many beds.** Finch brings it up with Minks, one of the first talks you'll overhear in the war room: find a spot, or rotate shifts, three men awake at all times to man everything. You can cut in on it, and you can ask Minks yourself.
- For other code: `CrewRifle` (the rifle's way from his hands to his back; `watch` in `CrewLife.MEN` says in which rooms), `TrooperRig.gun_held/gun_put/gun_grip/fist/chest`, `CrewBody.upright`, and `soon` on a chat.
- Checked: pictures of Stew, the pack and the rifle from several sides; a five minute dinner rush; every chat and answer; the hub test.

## v0.80 (Dec 22): Armour you unlock, and Captain Uro can't be killed
Casper: "I want it so that in the armoury you have only unlocked the regular 77th armour or plain armour, and nothing else yet, when you meet the other regiments you can unlock other armour", and "For Captain Uro, I want him to be a [C], so he cant be killed only brought on selected missions."
- **The lockers hold two sets of armour: plain and the 77th's,** every class of both. The Armour list and each company's Regiment button only show what you have, with a line that says how to get more.
- **Meet a regiment and its armour is yours for good.** The first is the **496th**: win Soi's fight on Mygeeto and Rook or Minks tells you their armour is in the lockers. All nine kits, with an ARC paint and Novastone Company's.
- **A clone in armour you haven't unlocked** wears the 77th's version of the same kit (an ARC stays an ARC). What you picked for him is kept, so he has it back the day you meet that regiment. This goes for tracker units with a regiment's number in the name too.
- **Kamino's clones wear the 77th's armour** instead of the 5th Fleet's blue, in older campaigns too.
- **Captain Uro is a [C]:** nothing in the game can kill him. He comes along on two story missions, Soi's fight on Mygeeto and boarding the Emberwake, and their orders say so. If he goes down he is out cold, and the report says "Knocked out". The same now goes for Minks, Rook, Hunker and Chime.
- **The sun visor or the antenna, never both:** majors, commanders, snipers and signallers had both by default. Majors and up have the visor, snipers the antenna.
- **Cider is called Cider on the roster.** He was "Corporal", because his rank is two words. Older campaigns are put right when they load.
- The help pages on armour, Kamino and the side stories say what is true now, and who can't die.
- For other code: `Regiments.meet("496")` opens a regiment where the story introduces it, and `Regiments.unlocked()` asks. `Cast.safe(trooper)` is true for a [C]; `Cast.ALONG` says which missions a [C] joins. Everyone in `Cast` has his `tag`. Dev menu: Meet the 496th, Unlock every regiment, Lock them again, and Captain Uro in the test battle.
- Checked: the lock, saves from before it, the rescue and the boarding with Uro in them, 60 lost battles, and the ship, screen, report and flow tests. Every class and rank of both regiments looked at.
- Casper's eye: which missions Uro joins, and how you meet the 38th, 50th, 91st and 100th. The 77th's and 496th's paratrooper and spec ops still have plain white helmets.

## v0.79.5 (Dec 22): Four new models: two warships, a droid gunboat, a comms mast
Casper picked the Malevolence and the cartel gunship from the asset hunt, and on the two models by uploaders we don't trust: "Yeah can replace both".
- **The Subjugator heavy cruiser is a real ship now**, not a box with two discs: a forked bow, the two great ion discs, a bare spine full of machinery, nine engines and a raked bridge tower, with lit windows. The Malevolence Casper downloaded turned out to be a few plain cylinders and cones, so this one is our own.
- **The cartel gunship** is the Predator by Gwyvern.
- **The droid gunboat is our own model:** a domed disc on a forked head with red eyes, twin guns on the chin and both arms, and rockets under the belly. The old one's uploader had posted other people's work, so it is gone.
- **The comms masts are our own too,** on droid compounds and the skyline, for the same reason: cans and pipes, a walkway, two dishes, a lattice top with a red lamp, and a round landing pad with lights.
- For other code: `subjugator` and `gunship` are in `HoloMap.SHIP_MODELS` and `CineKit.SHIPS` like every other ship, so their stand-in shapes are gone. `data/ship_points.json` was baked again for those two and the gunboat only.
- Checked: a battle over Geonosis with all three (they fly, take hits and burn, and the Subjugator breaks in two), a ground map with the mast on a compound and one on the skyline, and the space tests.

## v0.79.4 (Dec 22): Quieter static
Casper, after playing: "The static when Hunker contacts bastion is too loud", "same with the static during other scenes".
- **A scene's static is a channel opening, not a wall of hiss.** A story's `[sfx radio_static]` played the hiss that loops under a transmission, once: 3.6 seconds of it, flat, and weighed as the ear hears it 3 to 11 dB louder than the men talking over it. It is now its own short sound (`radio_open.wav`): a quarter second of static that drops to a third and is gone inside two seconds, with the top of the hiss taken off as a comm channel has it. At a cue's usual level its first rush is 3 dB under a voice (it was 7 over), and after that it is some 20 dB quieter than it was. All fourteen cues in the stories and the holocall's opening get it; nothing in the stories changed.
- **The radio's key-up is 6 dB quieter** where it was loud: the calls in space battles, the brig, a prize ship, the hub's hail, and the Admiral's all-hands in the sabotage scene. The key-up before a transmission on the holotable was already quiet and is as it was.
- The faint hiss under a transmission is untouched (it sits 25 dB under a voice).
- For other code: `Sfx.ONCE` (a name that plays another file when it is played once), `Sfx.VOLUME`; the sound is made by `python3 tools/cine_sfx.py radio_open`.
- Checked by numbers, not by ear: levels weighed the way hearing does, against the clones' voices at their own level; a test plays each cue and reads what comes out. Casper's ear: is the static now too quiet anywhere?

## v0.79.3 (Dec 22): The game no longer stops after a ground mission
Casper: "I cant proceed after completing the ground mission i get these errors: Invalid type in function 'on_rig' ... (previously freed)".
- **What it was.** When a clone's looks change while you're down on a planet (a promotion, new kit, somebody new aboard), the hub swaps his model for a new one. The walking clones still held on to the old model, which was gone by the time you came back, and the game stopped there. They now start fresh on the new one.
- **They keep their own places** when that happens, and a man who has been off the ship goes back to his post first.
- Checked: ten ground missions one after another (hub, landing, battle, report, hub), with men hurt, promoted and given new kit on the way: no errors, everybody in the right model at his own place, and walking about again after each. The same test on the old version stops with exactly this error.

## v0.79.2 (Dec 22): A hand on the trigger
Casper, on the gunship ride: "can they hold the blaster a bit higher though their back hand is just a tad low its not even touching near the trigger".
- **The trigger hand was low on the grip.** Every clone's fist sat round the middle of the DC-15S's pistol grip, which put his first finger two centimetres under the trigger guard. It now sits at the top of the grip, against the rifle's body: his middle finger under the guard and his first finger level with the trigger. That is every rifle in the game (battles and the ship too), not only the gunship's.
- **A finger on the trigger.** A man riding the gunship has his first finger through the trigger guard, on the trigger, instead of closed round the grip with the others.
- **The hanging rifles are carried a little higher.** The men on the straps bend that elbow a bit more, so the rifle sits about three centimetres higher and further in front of the thigh.
- For other code: `TrooperRig.BLASTER_GRIP` and `BLASTER_RISE` (where the fist sits on the grip), `TRIGGER_AT` and `_trigger_finger()` (riding poses only; a cutscene `act` that sets `point_g` keeps its own finger).
- Checked: the hand measured in the rifle's own space, square-on pictures of the grip from both sides, all nine close-up moments, the bay shot and the door shot, the hold in a battle, and the ride and landing played in a real battle (9 checks).
- Casper's eye: if "a bit higher" meant the rifle itself (carried at the hip or across the chest), say so: it is `POSES.strap` in `scripts/battle/trooper_rig.gd`.

## v0.79.1 (Dec 22): Dragging the wounded, done again, and no more siren
Casper: "the dragging looks super messed up, his head looks one way", and "lets also remove your siren sound effect".
- **The man who is dragged is limp now.** He used to slide along frozen in the way he fell, his head cranked over one shoulder. Now he is rolled on his back, sat half up and held under the arms: his legs trail, his head follows every pull, one hand stays on the wound and the other arm drags along. He is let down gently at the end and goes on breathing.
- **The man who pulls looks at him,** not at the nearest droid. Both his hands are under the other man's arms and his rifle hangs at his side on its sling. He goes backwards in heaves, a little slower than before.
- **Patching a man up:** he kneels at the wounded man's side with both hands on the wound. He could end up kneeling on his head.
- **The two-tone siren is gone** from all 14 places it played: alarms, escape pods, incoming fire, calls, reports and two story scenes. The red lines on screen still say what is going on.
- For other code: `BodyLayer.limp` lays any clone on his back whatever clip he is in (`lift` sits him up), `TrooperRig.slung` puts his rifle on its sling, `Fighter.eyes_on` is what a busy man looks at.
- Checked: filmed from four sides; 49 drags on three maps end where they should; the bleeding-out tests pass.

## v0.79 (Dec 22): Real desert worlds, and stations in orbit
The rest of Casper's "All of it, deserts too": the found worlds and stations from v0.78.1 are in the battles.
- **Five worlds with a real surface.** Geonosis wears Mars, Tatooine wears Venus in sand colours, Ryloth, Saleucami and Mygeeto have found worlds of their own. Our clouds, air, night side and (on Mygeeto) lights are still over them, and the map's light and dark ground gives them hills. The cutscenes show the same worlds.
- **Stations over 12 worlds,** big and well behind the fight, turning slowly: three dock frames strung along the edge of Kuat, one more at Corellia, great discs at Coruscant and Chandrila, the two rusty rings by Nar Shaddaa and Ord Mantell, the double wheel at Muunilinst and Etti IV, fuel stations at Florrum and Ylesia, and Republic landing platforms at Anaxes, Carida, Coruscant and Corellia.
- **The far giants have their rings:** Saturn's behind Mygeeto, violet ones behind Muunilinst. Moons that sat behind a station have moved.
- The big maps and models are read while the fleet's cutscene plays, so the battle opens without waiting for them.
- For other code: `"found": "mars"` in `PlanetGlobe.WORLDS` puts a map on a world (`fade`, `tint`, `lift`, `relief`, `found_turn` set how it looks); `WorldSights.STATIONS` says which station hangs where; `WorldSights.fetch(world)` reads ahead.
- Checked: controls, fleet orders and a whole battle to its end pass; the opening view of all 17 changed worlds looked at.

## v0.78.1 (Dec 22): Moons, gas giants, worlds and stations to put in orbit
Casper: "lets look for some planets to put in so its not just the same planet every space battle", then "All of it, deserts too" from the pictures.
- **13 maps** in `assets/space/orbit/`: five moons (Ganymede, Callisto, Io, Europa, Pluto), three gas giants (Jupiter, Saturn, a violet one) and five worlds (Mars, Venus, Beta Hydri, Afroditi, a tundra world).
- **6 stations:** a disc on a mast, two rusty rings tied with cables, two wheels on an axle, an open dock frame, a fuel station and the XQ6 platform with its three landing arms.
- **The moons and gas giants show in battle now:** v0.76 looks for them by name, so Naboo, Mustafar, Mygeeto, Muunilinst and 26 other worlds have them in the sky. The five worlds and the stations are ready to use and come with the next space battle round.
- For other code: the maps are flat pictures of a whole ball, moons and giants 2048 x 1024, worlds 4096 x 2048, mipmaps on. A station's longest side is 1, so its scale is its size. Every file, its maker and what was changed: [assets/space/orbit/README.md](assets/space/orbit/README.md).
- Checked: all 19 loaded in Godot and looked at, the balls from both sides and both poles; 48,000 to 62,000 triangles a station.

## v0.78 (Dec 22): Dinner in the mess hall
The fourth of the walking clones' five steps, and Casper's "make sure he takes it off if he sits at mess".
- **They eat.** A clone who wants dinner goes to the counter, takes a tray, a bowl and a mug, and Stew leans over and ladles the stew in. He carries it to a free seat, steps over the bench, and eats it a spoonful at a time, with a drink in between. When he's done it all happens the other way round and the tray goes in the slot at the end of the counter. If somebody is at the counter already he waits his turn.
- **Packs and helmets come off.** Bell puts his backpack on the deck behind him and Starrs his comm box; everyone puts his helmet on the table beside his tray. Hunker stays in the cockpit with his on.
- **Everyone has his own haircut**, for when the helmet is off: Minks a full beard, Rook shaved bald, Uro a moustache, Starrs a topknot, Bell a tail and a beard, and so on. Vale's is the regulation one.
- **Ten more chats, all in the mess** (40 now), and Stew talks back in most of them. Finch has shot forty of him, Rook won't turn his back on him, and Marker finally asks him what droids dream about. He says hello as you pass the counter too.
- Starrs heckles Stew only when he is in the room. He used to do it from the bunk room.
- For other code: `CrewMeal` (scripts/crew/crew_meal.gd) is one man's meal; `TrooperRig.take_off("helmet" or "back")` gives you the thing by itself in his paint, and `wear()` puts it on or off the man; `MessHall` has the counter's stops in `info.mess_line`; `CrewTalk.body(id)` is whoever speaks, a clone or Stew.
- Checked: a dinner rush with everyone coming and going (nobody stuck, nothing left lying about, everyone gets his own things back), all 40 chats with every answer, and the hub, lift, walking and menu tests.
- Casper's eye: the haircuts are our picks. Anyone you want different?

## v0.77.1 (Dec 22): A blown cannon looks like a wreck
- **The cannons burn out properly.** One you blow up was left as a plain grey box. Now its shell is torn open on the side you're looking at, with soot over its own plating, glowing edges that cool down, fire inside and bits of armour thrown around it.
- For other code: `scripts/battle/wreck.gdshader` can do the same to any textured model (`burst` is where it blew out, `reach` how far the holes go).
- Checked on film, and in a whole cannon mission.

## v0.77 (Dec 22): Pictures behind the story
Casper: "make EVERYTHING look better!!!!" After the ship (v0.57) and the battle maps (v0.62), the last part: the story scenes. Every place that used to be a soft light in one colour is a real picture now, fourteen in all.
- **Your cell** in the Separatist lab, **the stasis pods**, and **the convoy's hold** as the 77th breaks in through the smoke.
- **The Bastion:** her hangar with the gunships, a corridor on red alert, and a Venator's bridge, whole (victory) and wrecked (defeat, the Emberwake).
- **The Mixoo-1:** the war room, the medbay and the corridor, built out of the same rooms you walk through.
- **Anaxes:** from orbit (the same planet you see under a space battle), the canyon with the Mixoo-1 down between red cliffs, the outpost after the fight, and its comms room.
- **The men stand in the light of the place:** red from behind in the alert corridor and on the burning bridge, warm on Anaxes, green in the lab, blue in the war room. They used to have the same blue light everywhere.
- **They have depth.** As the camera drifts, what stands close slides past what is far away: a man in front of the hangar door, the operating table in front of the wall. Motion off keeps them still.
- The clones in them are the 77th, off our own models, and so are the ships, the props and the wrecked droids. The Mixoo-1's hull has panels, streaks and dust on it in the canyon. Nothing new to credit.
- For other code: a picture `<name>.jpg` in `assets/vn/backgrounds/` can have a `<name>_depth.png` beside it (white = close, black = far away). Without one it stays flat, as before. The light on the men comes from `PLACES` in `scripts/vn/vn_bust.gd`, by the picture's name.
- Checked by test: every story file played from start to end with its pictures, sprites and text box looked at, holocalls still show the command room behind them, and the hub and menu tests.

## v0.76.1 (Dec 22): The men in the gunship stop bopping in step
Casper, on the v0.69.1 ride: "dont make them all bop at the same time" and "make it look less programmed or robotic".
- **Why they bopped.** Every jolt put every man's knees down by the same amount within a tenth of a second of each other, and the jolts came on a beat, about one every two seconds. Measured through the bay shot and the door shot, their hips rose and fell 68% together.
- **Each man takes a jolt his own way.** Most take it in the back and shoulders and their knees hardly give. One man in a few drops at the knees, one knee more than the other. Some are over it quickly and some slowly, and a hard one can put a man onto his other leg, where he stays a while. Their hips now move 13% together.
- **No more spring.** A man used to bounce back from a knock and wobble to rest like a spring. Now he gives quickly, comes back slowly, and settles.
- **No more swaying like reeds.** His own sways were even waves, at the same speed for every man. Now he holds himself one way for a few seconds and then shifts: his weight, how far he slouches, which way his shoulders are turned, each at no regular time. What is left in between drifts, and never repeats.
- **Fewer jolts, at no regular time.** Eight through the ride instead of twelve, and she drops a little less on each. The hard ones are still in the bay shot and the door shot.
- **They still lean against her slow roll together**, as men on a rolling deck do, but each by his own amount, and a little behind it or catching up.
- **The man sat in her door** sways the same new way.
- The four close-ups are as they were, and so are the men's heads (Casper had said the heads were fine).
- For other code: `CineLaat._drift()` (a wander that never repeats), `_stood()` (a way of standing that is held and then changed, at no regular time), `_took()` (how a man takes a knock). The numbers are still `JOLTS`, `JOLT_` and `BODY_`.
- Checked: every rider's hips, chest and head measured every tenth of a second, before and now; boots still do not slide; the close-ups side by side with the old ones; and the ride and landing played in a real battle (9 checks).

## v0.76 (Dec 22): No two battles open on the same view
- **The world stands somewhere else from battle to battle:** on the right, on the left, right underneath you (Mustafar, Tatooine, Anaxes, Kuat, Umbara), or small and far off. The painted sky moves aside for it, so its best part still shows.
- **Moons** over most worlds. Mandalore has its big one, Onderon a green one close by, and Nal Hutta hangs huge behind Nar Shaddaa (and the other way round).
- **Rings** round Geonosis, Christophsis, Saleucami and Muunilinst. On the first two they sweep past underneath the battle.
- **Tatooine has two suns.**
- The shield projector's beam reaches all the way down to the planet.
- For other code: `scripts/space/world_sights.gd` has where each world stands (`SEAT_OF`), its moons (`SIGHTS`) and rings (`RINGS`). A flat map of a moon or a gas giant put in `assets/space/orbit/` under the name used there takes the place of the painted one. The planet's place is `stage.planet_at` and `planet_r` now, not a constant.
- Checked: the opening view of 38 worlds, the battle controls and fleet orders tests.
- Casper's eye: is a bright world right under the ships (Tatooine) still easy to read?

## v0.75 (Dec 22): Minks has a word after every battle
Casper: "Yes have Minks say a line".
- **Commander Minks** is at the bottom of every battle report with a line on how it went, typed out and hummed like the rest of his talk. The dead come first, by name. Then a beating, then the wounded. When it went well he picks something worth a smile: the man with the most kills, a promotion, the prisoner you got out, a fleet that came home whole. Space battles, pirates and boarders have their own lines, and he doesn't repeat himself for a dozen battles.
- **The report fits a big landing:** more than six men stand three in a row, what you brought home shares a line, and past twelve the list scrolls so the button stays on the screen.
- For other code: the lines are in `scripts/talk/debrief.gd` (`Debrief`), short lists by how it went. A mission can have its own under `WON_KIND`.
- Checked by test: every way a fight can go, 52 lines with every name and number filled in; reports with 8, 12 and 18 men; he stops talking when it's shut.

## v0.74.1 (Dec 22): Clapping and the salute, once more
Casper, after the second film: "Clapping and saluting are still a little messed up and after the animations at the very end how they slump pack into that idle, that dont seem right".
- **The salute** (`life/salute`, 2.6 s) reaches his helmet now: straight fingers at the edge of the visor, in one line with his forearm. The hand comes up past his chest instead of elbow first.
- **No more slump.** The leaning, hip-out stance at its end was part of the animation itself, so it would have been in the game as well. He ends standing straight and goes from there into whatever he was doing, and his boots stay where they are.
- **Clapping** (`life/clapping`): the palms lie flat against each other and the fingers no longer go through one another. Every clap lands; three out of four used to stop just short.
- Checked: both the way the game plays them, on seven men, with and without a kama and with a visor; all 100 clips; the hub test.

## v0.74 (Dec 22): New moves in the ground battles
Casper, on the free animations: "yeah lets use those animations".
- **Drag a man to cover.** A clone next to one who is bleeding can pull him out of the line of fire: Interact, "Drag ... to cover", one action. He goes round to the man's head, takes him under the arms and walks backwards with him, up to two tiles, to the safest spot in reach. It is only offered when that spot really is safer. Droids on overwatch still get their shot. He keeps bleeding, so stabilise him next.
- **A hit goes through him.** A clone who is shot and stays up rocks back with the rifle still in his hands, standing, aiming or on one knee.
- **A blast throws him on his back.** Whoever survives a detonator or a cannon going up is thrown clear, lands on his back, gets up and goes back to his cover. It costs him nothing.
- **He changes his power pack** after every third shot, standing or on one knee, once nobody needs him.
- **Doors get kicked in:** forcing a door is a boot now. A freed prisoner is hauled to his feet by the man who cut him loose.
- Fixed: a way worked out over a platform could go through its side instead of up the ramp; the black star that hung over a burning cannon is gone.
- For other code: `Fighter.take / fired / knock / kick / perform`, `BattleView.drag`, `battle.drag_spot`; `rescue/reload_low` is a new clip (`tools/bake_free.gd`).
- Checked: 35 drags and 168 blasts on four worlds, everyone ended up where he should; every mission fought ten times without pictures and three whole battles with; the bleeding rules; each move looked at on film.

## v0.73.1 (Dec 22): Clones turn round standing up straight
Casper, after the clip of v0.69: "he still leans into that turn a crazy amount".
- **Why he leaned.** The standing animations lean back with the hips pushed out in front, which looks fine on a man who is standing still. Turning, he kept that lean while his boots were somewhere else, so his back tipped 15 degrees and his hips were up to 24 cm off his feet.
- **Now he turns upright.** His back straightens as he starts to turn (5 or 6 degrees is the most once he is going round, about what he has when he walks) and his hips stay over his two boots, a little nearer the one he is standing on. When he stops he eases back into the way he stands.
- **Smaller moves** to go with it: his shoulders lead his hips by less, his arms swing out less, and his boots go round closer to him.
- For other code: `CrewBody.TALL` is how far his back may lean on the move, `_straighten` takes out the rest.
- Checked: the lean measured on nine men through four kinds of turn, twenty minutes of walking and chatting in the hub with nobody stuck, the lift, the chats' endings, and the hub and menu tests.

## v0.73 (Dec 22): Every world looks like itself from orbit
Casper: "lets look for some planets to put in so its not just the same planet every space battle".
- **All 40 worlds have a face of their own** under a space battle: Kamino is ocean and storms, Naboo green with rivers, Coruscant one city from pole to pole with lit highways on its night side, Mustafar black rock and rivers of lava, Umbara dark and glowing, Christophsis blue crystal, Felucia green, orange and purple, Nal Hutta a yellow swamp, and so on. Until now there were three planets to share, and Mustafar showed a black disc.
- **They hold up close:** mountains cast shadows, seas throw the sun back, clouds drift and shade the ground, and the night side has city lights where people live.
- **The cutscenes use the same planet**, so the world your fleet flies in to is the one you fight over.
- For other code: `PlanetGlobe.make(world, radius, way to the camera, way to the sun)` in `scripts/space/planet_globe.gd`. What a world looks like is a line of numbers and colours in `WORLDS`. It is painted by the graphics card when the battle opens (a rough picture at once, the fine one a tile a frame, about a second), so there are no picture files. On a machine without a graphics card it stays rough; `GLOBE_FINE=1` paints it in full for pictures.
- Gone: `CineKit.planet`, `cine_shots`' "planet_turn", and the old planet shaders in `space_stage.gd`.
- Checked: all 40 looked at, six of them in battle and six in cutscenes; the battle controls and fleet orders tests.
- Casper's eye: does the opening of a battle still run smoothly on your PC? Any world that should look different?

## v0.72 (Dec 22): New battle icons, no more wheel, and a battle report
Casper: "The icons in the ground combat need reworking, is the wheel in space battles stil neccessary if not lets remove it", "a short battle report after reach fight would be good".
- **New icons in ground battles:** the orange and blue set is gone. White line drawings with a faint fill like the rest of the glass, each showing the real thing: a B1's head in the brackets for Mark, a thermal detonator, a DC-17, a gunship with its guns going, a Venator firing down for fire support. Amber when picked, grey when he can't.
- **Interact shows what's in reach:** a door, a terminal, a crate, a hand for a man down, a charge. Just a pointing hand when it could be several things.
- **The command wheel is gone** from space battles. Everything on it had another way already. Her orders are buttons with words under the fleet list (Engage, Fight there, Hold, Pods, Retreat, Targets, Formation; Escort and Hangar for squadrons). "Fight there" is the one that only had a key before: press it and click a spot.
- **A battle report after every fight,** on the ground and in space: how it went, four numbers, every man (fit, wounded or killed, his kills, a promotion) or ship (her hull, or lost), who did the most, and what you brought home. Also after auto-resolve, and for a space battle you weren't watching, once you're free in the hub. Enter, Space, E or Esc shuts it.
- For other code: `BattleReport` (`scripts/battle_report.gd`) shows a card; `ground()` reads `battle.report`, `space()` is made as the battle ends and kept in `Game.space_results[key].report`, and `Game.space_ended` says one is over. More to say goes in `battle.report.lines` as `[icon, text]`. The icons are SVGs in `assets/ui/glass/battle`, drawn by `tools/battle_icons.py`.
- Checked by test: the report after a real ground battle, an auto-resolve, a space battle won and one lost, and one watched to the end; 50 checks with real clicks in the space battle; every menu opened and closed; pictures of each looked at.

## v0.71.1 (Dec 22): The kama is cloth, and three animations redone
Casper, after the film of the free animations: "sneaking looks fucked up, clapping needs the hands fixed, and all the animations on people who wear kamas look super messed up, the salute does not look real either".
- **The kama is cloth.** The model has it fixed to his thighs, so it bent like two boards in every pose. Now it hangs from the belt, swings with his step, lies over a raised knee, stays under him when he sits and spreads on the floor when he crawls. That goes for every clone who wears one, in every animation, in the hub, in battle and in the gunship (`scripts/battle/kama_cloth.gd`, on by itself; about 0.09 ms a man).
- **Sneaking** (`rescue/sneak`) is a real person creeping, low and slow, with the rifle up and ready.
- **Clapping** (`life/clapping`): flat hands that meet palm to palm in front of his chest.
- **The salute** (`life/salute`) is made from nothing: he comes to attention, puts a flat hand to the edge of his visor, holds it, cuts it away and stands easy.
- **The Jedi clips are gone.** `jedi/land`, the three-point landing, is `rescue/land` now. 100 free clips are left: rescue 35, life 56, stride 9.
- Checked: the cloth from all sides on Rook, Uro, Minks and Looker, at 20, 60 and 144 pictures a second (it never shivers when he is still); all 100 clips; a whole battle; the hub test.

## v0.71 (Dec 22): New skies for the space battles
Casper: "search for skybox assets so that the space battles can be a bit more interesting".
- **Six new skies, one matched to every world**, sharp in every direction as you turn round the battle, and in the arrival scenes too:
  - Red storm clouds: Mustafar, Geonosis, Dathomir, Serenno, Raxus, Nar Shaddaa, Ord Mantell.
  - Violet spiral galaxies: Kamino, Christophsis, Mygeeto, Muunilinst, Cato Neimoidia, Lothal.
  - Gold and violet cloud: Coruscant, Anaxes, Naboo, Corellia, Alderaan, Kuat, Dantooine, Bothawui.
  - Teal and violet webs: Umbara, Felucia, Kashyyyk, Rodia, Ilum, Onderon, Toydaria, Ylesia.
  - Orange and violet stars: Tatooine, Ryloth, Florrum, Utapau, Nal Hutta, Saleucami, Brentaal.
  - Blue haze round the sun: Mandalore, Carida, Chandrila, Etti IV.
- Each sky is turned so its best part hangs beside the planet when a battle opens, and it is dim enough in battle that ships, bolts and name tags stand out. The arrival scenes show it at full strength.
- The old galaxy stays behind the story's own shots. The dev menu's **Sky** button has all nine, old and new.
- All by Jungle Jim and Aliaksandr.melas on Sketchfab (CC BY 4.0); credits in the README.

## v0.70 (Dec 22): Missions, and battlefields two and a half times the size
Casper's pick for the ground battles: "Bigger maps and missions".
- **Every ground fight is about something**, and the landing screen says what before anyone goes down. The box at the top left keeps count of it.
  - Attacking a world: **Blow the cannons** (a charge on both flak cannons, and be gone when it blows), **Rescue the prisoner** (open the cell, get him back to the gunship), **Hold the landing zone** (seven rounds, and the droids keep coming), **Take the general** (he drops, the droids shut off) or **Clear them out**.
  - Defending one: **Protect the relay** (the droids are after it, not you), **Escort the scientist** (no weapon, the length of the field) or **Clear them out**.
  - Lose what it was about and the fight is lost, but the men still get out. Winning pays a little on top. The same mission never comes twice in a row, and the first fight of a campaign is the plain one.
- **Bigger fields:** 18 by 12 to 22 by 14 tiles (it was 14 by 9), with two or three droid buildings and cover in groups that belong together.
- **High ground:** hills you can climb from any side, and platforms with ramps on paved worlds (some elsewhere). +15 aim at anyone below, and a man up there sees over what lies on the ground.
- **Droids on guard:** when you come to them, they stand at their posts until one sees you, hears a shot close by or is hit, and then his whole group comes. A charge or a blown door wakes everyone. They pull charges off again if you let them.
- **To look at:** the cannons fire at the fleet overhead, go up in a fireball and burn with a column of smoke for the rest of the fight. A blown cell door comes off its rails. Droids walk in from the edge of the field with the camera on them. The gunship comes down for the prisoner or the scientist and takes them away.
- **Words over people's heads** ("Overwatch", "Marked", "Spotted us") are no longer in capitals.
- The developer menu's test battle has a Mission button.
- For other code: `scripts/battle/mission.gd` (what each mission is, wins and loses by), `field_map.gd` (lays the field out), `mission_view.gd` (what a mission puts on it). `Mission.for_world(pid)` says what the fight at a world will be, `Mission.force` picks one for tests.
- Checked: about 1,900 fights without pictures to even the missions out and see that none gets stuck, all seven played through with the camera, the landing in each kind of field (everyone on his tile), the opening's fight, boarding, bleeding out (17 checks), and a battle from the hub and back.
- Casper's eye: are seven rounds of holding too long? Is the +15 for high ground enough to bother climbing?

## v0.69.3 (Dec 22): No more Jedi
Casper: "we arent using a jedi in this game", "take out the jedi model".
- **Gone:** the blocky Jedi, the lightsaber and its swings, Force Push, the two Jedi ranks, and the Council lending you one when a general falls. A fallen general still pays his bounty.
- **Older saves load.** A Jedi in one goes home, and so does a squad that had nobody else in it.
- A Jedi in a tracker file is skipped, and everyone else in it comes along.
- Checked: a save with a Jedi in a squad, one alone and one on his way loads with all three gone and nobody else touched; a tracker file with one; the bleeding out rules (17 checks), a whole fight, and a battle from the hub and back.

## v0.69.2 (Dec 22): Starrs's aerial, General Cross
- **Corporal Starrs** carries a comm box with a tall aerial on his back (the one Commander Gree has), painted in 77th blue-grey with a gold handle and a red lamp. His arm antenna went to Captain Uro.
- **Cross is General Cross** everywhere: on his calls, in the help and at the holotable.
- **Your rank stays vague.** Your old armour has lost the two stars on its pauldron, and nothing names your rank.
- For other code: a 77th trooper with `"gear": true` in his `Cast` "body" wears the box (`Bodygroups.add_parts`, `assets/models/back_gear.scn`, taken out of the 5th Fleet's file by `tools/bake_back_gear.gd`).

## v0.69.1 (Dec 22): The men in the gunship ride it loose
Casper: "Their heads are fine but their bodies are super stiff, lets make their bodies move a little bit, make it look like the LAAT isnt steady or something, they still look quite stiff and like their backs are replaced with metal rods". And after it: "Lets also get the music just a tad louder".
- **Why they were stiff.** A man leaned against the deck's roll as one straight piece from his boots to his helmet, on two locked legs. Only his head moved on its own.
- **The gunship isn't steady.** On top of the slow roll she had, the air drops her and catches her again: a dozen jolts through the ride. The hard ones fall where we are in the bay with the men and where we look in at them through her door.
- **Each body gives.** His legs lean against the deck first and his back follows a third of a second later, so he bends at the waist, and his head stays level over it. He stands on one leg more than the other and changes legs now and then: his hips slide across and the other knee eases. His knees are soft and give on a jolt, he folds a little, and his shoulders are left behind and swing back. The arm his rifle hangs from swings after all of it. No two men are in step.
- **His boots stay where they stand.** Each leg is worked out from the hip down to a boot that does not move, so his knees take up everything his hips do. Measured: no slide at all, while his hips and chest travel 6 to 11 cm. The man who shuffles his boots still brings each one up on its toe.
- **The man sat in her door** sways from his seat and his legs swing a little over the drop. His hand stays on the door and his rifle on his lap.
- **The four close-ups are as they were.** The man in each one keeps the body it was tuned on. The men behind him move.
- **The theme is 2 dB louder** over a loading cutscene (the ride down, and the fleet's arrival before a space battle). The old clips peaked at -5.7 dB, so there was room.
- For other code: `TrooperRig.bend`, `twist`, `knees`, `stance`, `heel`, `arm_sway` and `loose` (riding poses only, and nothing happens until `loose` is set), `TrooperRig.nudge()` (turn a bone a little further than its clip has it), `chest_ride()`. The numbers are `CineLaat.JOLTS`, `JOLT_` and `BODY_`.
- Checked: boots, hips, chests, heads, strap hands and rifle muzzles measured every tenth of a second through the bay and door shots, the close-ups side by side with the old ones, and the ride and landing played in a real battle (9 checks).
- Casper's eye: enough, too much, or more? The `BODY_` and `JOLT_` numbers in `scripts/cine/cine_laat.gd` turn it up and down.

## v0.69 (Dec 22): The clones turn round like people
Casper: "They turn around really weirdly it looks super unnatural" and "after they finish their conversation they all turn back at the same time".
- **Turning is rebuilt.** A clone looks first, his chest follows and his hips come last. He plants one boot, opens the other out and brings the first one round, two steps for a quarter turn and three to face the other way, with his weight over the boot he stands on and his arms swinging a little late. He used to spin on the spot at one steady speed with his legs wound up under him.
- **He walks into and out of a turn.** Setting off, he's already stepping before he's all the way round; arriving, he turns on his last step.
- **Everybody has his own pace for it**, the same as his walk.
- **Chats break up one man at a time.** Somebody goes first, the others follow a second or more apart, and some just stay as they are until they've got somewhere to be. The same after you've talked to them. While they talk, they don't all look at the next speaker in the same instant either.
- For other code: `CrewBody.turn(by, secs)` plans the steps of a turn, `CrewWalk.turn_to(man, at, wait)` makes a man look at something after a moment.
- Checked by test: turns filmed frame by frame (half turns, quarter turns, turning to you, arriving), the end of six chats timed, and the walking, lift, hub, menu and chat tests.

## v0.68.3 (Dec 22): New gear for Uro, Looker and Bell
- **Captain Uro** wears the sun visor and helmet comms, and an antenna on his shoulder.
- **Lieutenant Looker** has the helmet antenna now, without visor or comms.
- **Private Bell** carries a backpack in 77th colours.

## v0.68.2 (Dec 22): 116 free animations, ready to use
Casper: "search for free animations we can use in the game to make things look even better". Nothing in the game plays them yet; the battles, the ship and the cutscenes pick theirs next.
- **For battles** (`rescue`, 34): reloading a rifle or a pistol, being hit with the rifle still in both hands (standing, aiming, down on a knee), blown off his feet and getting up again, crawling, limping with the rifle, grabbing and dragging a wounded man, calling for help, kicking in a door, ladders, sliding, sneaking.
- **For life aboard** (`life`, 56): eating, drinking, laughing, arguing, a salute, dancing, push-ups, fixing things, sweeping, carrying a crate, sitting on the floor, taking a knee, grieving.
- **Ways of walking** (`stride`, 9): off real people, from stern to swagger.
- **For the Jedi** (`jedi`, 17): sabre work, a Force push, meditating. They need a Jedi with a real skeleton first; ours is still built out of blocks.
- Sources: Mesh2Motion (CC0) and Carnegie Mellon University's motion capture (free for any use); credits in the README.
- For other code: every clone's rig has them as "rescue/crawl", "life/eating" and so on. A walk's own speed is the clip's meta `speed`, and how far to move him during a dive, a dash or a fall is its meta `travel`. `TrooperRig.BOTH_HANDS` lists the clips that keep the rifle in both hands. `tools/bake_free.gd` makes them and says which recording each one is.
- Checked by test: every clip on a clone (bones, feet on the floor, loops without a jump), a whole battle, bleeding out, and the hub.

## v0.68.1 (Dec 22): Clones stay where the gunship put them
- **Fixed:** after the gunship landing the whole squad jumped back to where she had come from and slid in over the ground for the first seconds of the fight. They now stand on their tiles from the moment they get there, also when you skip the landing.

## v0.68 (Dec 22): Easier fleet orders, and nebulae you can fly into
Casper's pick for the space battles: "Easier fleet orders".
- **Routes.** Hold Shift while you right-click to add stops, up to eight, and mix in enemies to go for. Lead your ships round an asteroid field instead of through it. The route is drawn with its stops numbered, and while you hold Shift you see where the next one would join on, and the line at the bottom tells you what Shift and Ctrl do. A plain right-click starts over.
- **Fight on the way.** Ctrl and right-click, or the new order in the command wheel: they head there, but stop to fight every warship that comes into reach, then go on.
- **Groups.** Shift+1 picks your capital ships, Shift+2 their escorts, Shift+3 the squadrons; again and the camera goes to them. Ctrl and a number makes the ships you picked that group. Ctrl+A picks every ship. The number is on each ship's row in the fleet list.
- **Orders work on the radar**, with a right-click.
- Captains on Auto leave a route alone until it's done.
- **Nebulae are clouds** with folds, holes and a lit side. You can turn all the way round one, see stars and planet through it, and ships sink into the gas as they fly in. They used to be a soft purple blur.
- Hunker mentions routes and groups in the first space battle, and the help page has all of it.
- For other code: `FleetOrders` (routes and groups for the space view), the order type `"sweep"`, `order.then` (the stops still to come), `unit.group` (1 to 9, 0 = none), `GasCloud.make(r, sun, number)`.
- Checked by test: routes given with the mouse, the wheel and the radar, flown stop by stop; targets on a route that die or drift; stopping for a cruiser but not for fighters; groups made, swapped and picked; Auto; and a route in a save.

## v0.67 (Dec 22): Blue hologram glass in space battles
The last big piece of the UI Casper picked. The old boxes round the edge are gone, and the fight has the middle of the screen to itself.
- **Your fleet stands down the left side:** every ship as a small blue hologram with her shields and hull, the squadrons that are out under them with a mark for each craft. Under the list, the ship you picked: her parts and her orders, the order she is on in amber.
- **The picked ship wears her own health:** shields as a pale blue arc on her left, hull as a green one on her right.
- **Her abilities are round buttons** in a shallow curve along the bottom, keys 1 to 9, with the time left on them while they cool down.
- **Your goals sit at the top** in short words with a bar each, over a line that shows who is winning. Click one to look at it. Hunker's calls hang under them in amber.
- **The flight deck opens on the right** when you pick a carrier: what she can launch, and a row for each bay. A squadron ready to go is amber.
- **A round radar** bottom right (your ships point up, theirs down), three camera buttons beside it (film, circle a ship, back to the start) and the war's clock under it.
- **Whoever is on the comm** stands bottom left as a hologram bust, and so does Hunker in his lessons.
- **Picking and ordering are two clicks now:** the first picks a ship, the second opens the command wheel. A double click in the list takes you to her.
- The defence planner has the same screen: your fleet left, the formation right.
- The keys are no longer listed all the time: a short line shows for the first seconds of a battle, and when a click is waited for.
- Mission fights on the ground name the man you came for (or the thing you guard), and droids that haven't noticed you say so.
- On the ground the health bars sit just over each man's head now, lower when he is crouched, at any zoom.
- For other code: everything on the glass is in `space_hud.gd` (`SpaceHud`), `fleet_pane.gd` and `ship_ring.gd`; `space_view.gd` keeps the ships, the mouse and what is drawn over them. A unit's `group` (a number) shows on her row.
- Checked by test: 49 checks with real clicks on every button, list and key; the older tests of the 360 view; a battle fought to its end; the ship screen; a ground battle and back; every menu opened and closed; pictures of a battle, the wheel, the lesson, the planner and the end looked at.

## v0.66 (Dec 22): The clones take the lift
Step three of the walking clones: the hangar, the reactor and the cockpit.
- **They ride the lift.** The doors open, he steps in, turns round, they shut, and a few seconds later he walks out on the other deck. One man at a time. If he isn't in it yet you go first, and if you stand in the doorway he squeezes past.
- **Visits below and above.** Looker comes down to look at the gunship, Uro has the hangar and the cockpit on his rounds, Crowe and Finch go down for the view, Starrs drops in on the reactor, Finch and Soi go up to bother Hunker. Bell and Plasma come up for cards or a bite. Nobody sits in Wick's seat.
- **Nine more chats:** the card table (Starrs, Plasma and Bell), the reactor's good noise, the scratch on the gunship, looking down out of a gunship, the button Hunker says not to press. Hunker looks at whoever he talks to.
- Signs float clear of what a clone is saying.
- No more tiny hitch when Crowe, Finch or Looker puts his helmet on. The "HANGAR 1" sign isn't buried in the wall any more.
- For other code: a place's `deck` can be any of the three, `CrewWalk.go` takes him there; `CrewWalk.give_lift(deck, to)` before you move the lift yourself; `HubTags.keep_off` = screen areas no tag may cover.
- Checked by test: an hour and a half of the ship at speed on all three decks (nobody stuck in the lift, no doors left open), you and a clone wanting the lift at the same moment in every order, all 30 chats with every answer, the hub and menu tests.

## v0.65.1 (Dec 22): High Command in our own paint, and the 496th in theirs
Casper: "repaint the two republic high command ... so give them some paint of your own and put them back in there", "paint a third republic high command officer, this is what you wouldve looked liked when you were able to wear armour", "for pte drift and sois old squad, give them 496th models".
- **High Command's uniform:** a general's dress uniform done as armour. The dome is painted like an officer's cap with the Republic's cog for a badge, the chest is a tunic with a white front, piping and two rows of buttons, the cuffs carry rank rings, a stripe runs down the outside of each thigh and the shins are dark riding boots.
  - Marshal Commander Cross (Army): crimson and silver, an ARC pauldron with four bars, an upright sword on his left shoulder.
  - Commodore Tallis (Navy): navy blue and silver, a warship on his left shoulder, and a dark sun visor like the peak of his cap with the badge on it. The visor only: no antenna and no comms.
  - You, before the capture: black and gold, two stars on the pauldron, a rank plate, holsters. Painted and in the game's files; no scene shows him yet.
- The old High Command model and its two paints are gone from the game.
- **Soi's old squad** wears the 496th's own armour. Corporal Kettle is Corporal **Piton** now, with macrobinoculars up and a backpack. Drift and Ash are the plain 496th trooper with nothing added.
- **Captain Uro** has the antenna only, no sun visor.
- For other code: kits with their own sheets (`"tex"` in `Bodygroups.KITS`) come bare and wear only what the man's `body` says; `"like"` names the unassigned model they are painted on. Kits `496_trooper`, `hc_army`, `hc_navy` and `hc_you`; `Cast.GUESTS.hc_you` is you in armour.
- Checked by test: every named clone's kit and sheets, the holocall, both side story scenes and the fight on Mygeeto.

## v0.65 (Dec 22): Blue hologram glass in ground battles
The second half of the UI Casper picked, first the ground.
- **Your squad stands down the left side**, each man as a small blue hologram with his health and his two actions, amber when he's the one you command. Click a man to take over from him.
- **What you're here to do sits top left**, with how many are left. Lessons and warnings are boxes at the top middle, the last few lines of the fight top right, the whole log behind one button.
- **The tags over the men are new:** health in blocks (blue for yours, red for theirs), cover as a shield, overwatch, marks, and the turns a downed man has left. No more names and numbers floating over everyone.
- **The odds are a leaning pane** beside the droid you point at: the chance, the damage, and what adds to it or takes away from it.
- **Four big buttons** along the bottom (Shoot, Overwatch, Interact, and what his class does), with the picture icons Casper picked and keys 1 to 4. Fire and End turn are amber: they are what is waiting for you.
- **Aiming clears the screen:** only the droid's brackets, the odds and the Fire button stay.
- The rings at a man's feet: blue for yours, red for theirs, amber for the one you command.
- For other code: the panels are all in `battle_hud.gd` (`say`, `lesson`, `refresh`), `squad_pane.gd` and `unit_tags.gd`; a unit's `label` is now only the spot its tag floats at. A fight with a mission can answer `goal_state()` and the goal pane shows it.
- Checked by test: a battle played from start to end on its own, bleeding out and stabilising, a battle started from the hub and back, every menu opened and closed; pictures of a field, a ship boarding, the tutorial fight and the aiming view looked at.

## v0.64 (Dec 22): Your ships, simpler: three fittings, bought on the spot
Casper: "I also want better ship management, let's make it feel more user friendly and less complex", and his pick of the three drafts: "Three fittings, bought on the spot".
- **One page a ship, no tabs.** She turns in the middle; drag to look at her, the wheel to go closer. Her health, crew and fighters are on the left, her three fittings on the right, each with a line to where it sits on her hull. Q and E go to your next ship.
- **One weapon, one defence, one special.** You pick by what it does: "Hits harder", "Breaks shields", "Sinks big ships", "Clears fighters". Click one and it's paid for and fitted. Click the one she has to take it a level up. Going back to one you paid for before is free.
- **Gone:** reactor power, the fleet stores, building parts, couriers and the wait for them, and the second and third special slot.
- **Repairs are one button.** Free at your own docks, for credits over any world you hold and at outposts.
- **Her name opens the rest:** rename her, paint her, her orders and her record. "Move men" shows who is aboard and who is at the same world.
- **Vale's desk is research only.** Every ship can have level 1 of the usual fittings from the start; his projects open levels 2 and 3, the bigger flight deck and ion shielding. A lock on her page takes you to the right project.
- **Traders, dark markets, pirates and salvage** give you plans now, not parts. Plans are for the whole fleet.
- **Your old saves:** the best parts each ship had are fitted, and everything left over is paid back in credits. A note tells you how much.
- Balance, my numbers: level 1 is 200 to 340 credits; you pay for each level; the two workshop projects make fittings 15% cheaper each; the reactor projects now give 5% firepower each (and the second one 5% shields).
- Fighters' trails in space battles stay smooth in tight turns.
- For other code: `Game.fittings` (`scripts/fittings.gd`: what a ship can have, what it costs, `press` to buy) and `Game.lab` (research and plans). `module_tile.gd`, `Galaxy.UTILITY_SLOTS` and the module parts in `Economy` are gone. `ShipView.open(id)` is the page; `ResearchView.open(project)` opens on a project. New line icons in `assets/ui/glass`: flak, bomb, charge, rock, cloud, jam, ghost, hull.
- Checked by test: every fitting bought, swapped and taken up on every kind of ship; plans from every seller; customs, repairs and prices everywhere; an old save brought over and paid back once; the whole page clicked through in the running game, saved and loaded.

## v0.63 (Dec 22): The clones walk the ship, and you overhear them
Casper: "I want it so the clones are NPC's and walk around by themselves to different rooms to do different things, some stay in certain areas, you can overhear conversation".
- **They go about their day.** The crew walk from room to room by themselves: to the window, the consoles, a bunk, the locker room bench, the card table, a seat in the mess. Cider keeps to the medbay and Marker trails after him, Uro does his rounds, Vale leaves his console for a minute at most, Bell stays in the hangar and Plasma with his reactor. Chime keeps the holotable and Hunker the cockpit. They open doors, keep right, step round each other and round you, and Crowe, Finch and Looker put their helmets on to go out.
- **Every man has his own walk** (sixteen new ones) and his own pace and ways of standing about, so no two move alike. The hurt ones limp.
- **They move like people.** Casper: "They still walk really stiff, swing their arms a ton, and move away from the table and stuff like that really awkwardly". The arms swing half as much, the weight goes from foot to foot, and boots stay where they are put. A man looks where he's going, turns round with real steps and sets off on the free foot, and he leans forward to get up off a bench.
- **You can overhear them.** Two clones near each other get talking, in a small dialogue box over the head of whoever speaks, with the typewriter, its pauses and their hums. They look at each other and use their hands. 21 chats so far; the ones about names you haven't learned yet wait.
- **Walk in on a chat and it's about that:** one is caught out, the other covers for him, you answer, and when you leave they pick it up again ("Anyway...").
- **They greet you as you pass** ("Commander." "Oh! Sir!"), each in his own way, and not every time.
- The clone with the bored idle no longer sinks into the floor.
- For other code: `scripts/crew/`: `CrewLife` (who goes where and how he walks), `CrewWalk` (moves them; `hold(id)` stops one, `is_out(id)`), `CrewPaths` (ways round a deck, off its solids), `CrewBody` (feet that stay on the floor, looking, leaning; goes on any `TrooperRig`), `CrewTalk` + `CrewChats` (the chats), `OverheadBox`. `tools/bake_walks.gd` makes the walks. A room's `info.stops` are places they can go, and a room's doors open for them.
- Checked by test: an hour and a half of the hub at speed (nobody stuck, in a wall or inside somebody else), every chat with every answer, greetings, everyone can still be reached and talked to, every door and the lift, a battle from the hub and back.

## v0.62 (Dec 22): Battle maps rebuilt, from the ground to the horizon
Casper: "make EVERYTHING look better!!!!" (the maps were next after the ship).
- **Real skies.** Ten sky photos instead of a two-colour fade, one for each kind of weather, coloured for the world. The sun stands where the sky shows it, low on the evening worlds so shadows run long. The haze takes the sky's colour, so far things sink into it.
- **The land goes on.** The map used to end 45 metres out. Now there is country to the horizon, and every world has its own:
  - Geonosis: red mesas with rock laid in beds, and thin spires.
  - Ryloth, Utapau, Tatooine, Anaxes: buttes and cliffs in their own stone.
  - Christophsis: whole fields of clear blue crystal, some of it 60 metres tall. Mygeeto has ice, and mountains behind it.
  - Felucia: giant mushrooms, shelf fungus and glowing pitcher plants, small ones up to 17 metre ones.
  - Kashyyyk: great trees with roots you could hide a gunship behind, and more of them away into the haze.
  - Umbara: black thorns of rock, and lantern plants that light the ground round them.
  - Coruscant: a paved square, a skyline with its lights on, and speeders in their lanes overhead.
  - Kamino: a landing platform over a moving sea, with Tipoca City's domes out in the rain.
  - Mustafar is its own world now, black rock with rivers of lava. Tatooine too, in pale sand.
- **Ground that has seen fighting:** shell craters, burns and tread marks. Fire from orbit adds craters of its own, and they stay for the battle.
- **Standing rocks stand straight** and are wide at the foot, so a man in cover has his back against the stone.
- **What lies about:** grass and ferns that move in the wind, broad leaves, bushes, stones, driftwood and logs. None of it is cover.
- **Fewer things to draw than before:** on the five worlds measured, from the battle camera, about 15 to 50% fewer triangles and 20 to 45% fewer draw calls. Not tested on a real graphics card.
- For other code: `BattleView.scar(at, size, kind)` marks the ground ("scorch", "crater", "treads"), `MapLook` has each hour and weather's sky and light, `MapLand.WORLDS` each world's land, `GroundScars` the marks. Colours go into shaders as they are written: this renderer works in display values.
- Checked by test: a battle on every world is built and photographed from two cameras, the landing plays, a battle starts and returns to the hub, and the hub test still passes.

## v0.61 (Dec 22): Ground combat rebuilt around how soldiers move (round one)
Casper: "new animations to the ground combat ... we will massively overhaul these so that theyre perfect".
- **They use their cover.** Behind something low they go down on a knee and come up to shoot. Behind something tall they stand with their back to it, step out, fire and step back in. They run up to their cover and slow down into it instead of sliding from tile to tile, turn on the spot with their feet, and dash when you spend both actions.
- **Stepping out counts in the rules too**, as in XCOM: a man beside a wall or a tall rock can shoot round it, and whoever he can see that way can shoot back.
- **Droids fall to pieces.** A B1 folds up or comes apart where it was hit, joint by joint, with real weight, and the wreck stays on the field and smokes. An explosion throws the parts about.
- **Shots look like shots:** a flash that lights the ground, a bolt that lands on what it hits (sparks on a droid, dust on a rock, dirt on the ground) and burns that stay. A miss hits something.
- **Thermal detonators are thrown:** rifle in the other hand, hand to the belt, overarm, follow-through. The blast has fire, a shock ring, smoke and a burn, and cover it destroys flies apart into lumps that stay.
- **Abilities have moves.** The medic goes to the man with a hand on the wound, and kneels by one who is bleeding out. Slicing and Interact are done with a hand on the panel. Marking points, rallying waves the man on, and a Jedi runs in and swings.
- **Your men lean into it:** they look and aim with the whole upper body, the rifle kicks, and they rock when they are hit. Officers do it all one-handed with a pistol.
- **The droids' turn is shown to you.** The camera comes in on whoever acts, takes both in when it shoots, and goes back where you had it. Move it yourself and it lets go.
- Your own overwatch cones stay faint until you point at the man. Six of them at once hid the ground.
- No more hitch each time fighters fly over.
- For other code: `Fighter` (one per figure: where he stands, runs, aims, throws and works; the rules only say what happens), `BodyLayer` (aiming, looking, recoil and hands on top of any clip), `BattleFx` (`view.fx`), `DroidWreck`, `tools/bake_fight.gd` (the moves no pack has). In the rules `sight_line(a, b)` says if two men can shoot at each other and from which tiles.
- Checked by test: whole battles on open ground, at a compound and aboard a ship, the landing, the aim view and kill shot, the outpost fight, bleeding out, a battle from the hub and back.

## v0.60.1 (Dec 22): Casper's notes on the new UI
- **On foot, no key list on the screen.** Commander Minks teaches you instead, on the comm, on your first walk of a new campaign: how to walk, E to talk and use things, right click to let go of the mouse, Esc for the menu. Each line goes when you've done it. The help library still has every key.
- **The Armoury's record is stats:** first battle, battles fought, battles won, kills. The line for every single fight is gone, on the Memorial page too.
- **A new health bar:** slanted cells of blue light in a glass track, one for every hit he can take, with the number next to it. Red when he's badly hurt.
- **The hangar's dock** just says nobody's on the way when nobody is.
- **The gunship's team:** the leader sits up front in a bigger seat with his name and rank, and every clone faces the same way (each picture used to be taken at a random moment of his idle, so now and then one looked elsewhere).
- For other code: `HealthBar` (a control, or `HealthBar.paint` on any canvas), `Game.record_of(t)` (a clone's service in numbers), `WalkLesson`, `HoloSpeaker`, `TrooperRig.hold_still()`, `UITheme.key_button()`. `UITheme.pips` is gone.
- Checked by test: the hub test and the menus test pass, and every changed screen was looked at.

## v0.60 (Dec 22): Space battles in full 360, rebuilt from the ships up
Casper: "lets also add 360 view to the space battles ... we will massively overhaul these so that theyre perfect".
- **Look anywhere.** Hold the right mouse button and drag to turn all the way round, over the top or under the fight. The wheel zooms towards the mouse, from the whole battle down to a gun turret. WASD or the middle button slides along, Q and E turn, Home goes back. A short right-click is still an order.
- **Double-click a ship** to circle her. **C** is a film camera: it cuts between chases, broadsides, fighters and burning ships on its own until you click.
- **The ships.** The Consular, the Mixoo-1, the command ship, the Recusant, the Lucrehulk, the pirates and the corvettes came in flat colours; they now have hull plates, seams and lit windows. Several flew backwards or had their engines in the wrong place; not any more. Engines are lit bells you can look into, and they turn up and down with her speed. Ships bank, climb and settle.
- **Damage you can see.** Shots land on the plating or on the shield, which lights up where it was hit and collapses when it runs out. Burns stay where they were made. Hurt ships vent fire and pop.
- **Big ships break in two**, with burning edges, and drift apart as they go. They used to vanish.
- **Fighters fly.** Every fighter in a squadron is a craft of its own that dives, chases, breaks off and leaves a trail. They used to circle.
- **The place.** The planet has a lit side, a night side and real air at its edge. Its shield is a honeycomb. Asteroids are cratered rock. Stars, sun and drifting dust hold up whichever way you look.
- **Clearer to read.** A small mark over every ship in her side's colour; the name and the bars only when you point at her, she's hurt or she's the flagship. The radar has ahead at the top and shows where you're looking. What an asteroid field or a nebula does shows when you point at it.
- Light stays soft: a flash is dimmer the more of the screen it would fill.
- For other code: `ShipRig` (a ship with plating, engines, shield and burns), `ShipSkin` (points on every hull, `data/ship_points.json` from `tools/bake_ship_points.gd`), `SpaceFx` (bolts, fire, rings, wreckage), `DogFight`, `ShipDeath`, `BattleCam`, `SpaceStage`, `StandIns`. The plating is ours (`tools/hull_panels.py`).
- Checked by test: orders land under the mouse after any amount of turning, selecting, boxes, the radar, locking on, the film camera, opening a fight halfway through, a battle fought to its end and the defence planner.

## v0.59.1 (Dec 22): The man in the gunship's door, fixed
Casper, on v0.55: "the hand holding the door is crooked in a weird way, and the handle of his gun is inside his leg, otherwise looks good".
- **His door hand.** His palm was turned sideways onto the end of the door's edge with the forearm upright under it, which bent the wrist 56 degrees. He now holds the door the way a man holds a door frame: palm forward on the door's inner face, fingers up it, thumb hooked across the edge, forearm in line (wrist bend 12 degrees). From outside you see his arm go up to the door and his thumb round its edge; his fingers are behind the door.
- **His rifle.** It lay rolled part way over, so the grip pointed down into his right thigh. It now lies flat on its side, 3.5 cm higher, with the grip along the top of his thigh.
- Hands can now hook a thumb round an edge on its own, while the fingers stay flat (`lay_hand`'s `thumb_hook`).

## v0.59 (Dec 22): Blue hologram glass, and every menu in its room (first half)
Casper: "complete UI overhaul", "you can only access the armoury in the armoury area, and the dock in the hangar or something", and his pick of the three looks: blue hologram glass.
- **One look for everything:** tilted panes of blue glass with fine scan lines, thin line icons, a new narrow font (Saira Condensed) and normal capitals instead of shouting. Amber means one thing only: you picked it, or it needs you.
- **On foot:** the row of buttons along the top is gone. The room's name and your next job sit in the corners, and tags float over whatever you look at with the key to press. If a clone or a door has something for you, its tag is amber.
- **Every menu lives somewhere:** the Armoury opens at the lockers. The hangar's console has your ships, the dock's new arrivals, supplies and the brig, and the gunship holds your teams. Research is with Vale, the holonet with Chime, crew records with Uro in the bunk room. Press F on any of them to go straight to their desk.
- **Tab is your comlink:** a plan of the ship. Click a room and you're standing in it, facing whoever wants you. Rooms with something waiting show a number.
- **The holotable** has one slim strip on top (credits, supplies, the war, the turn), your next steps and ships on the left, and the world you picked on the right with a line to it on the map.
- **The Armoury:** the list of clones on the left, the clone himself in the middle with labels on his helmet, pauldron, backpack, armour and paint (click one to change it), and his record, perks, kit and notes on the right.
- Research, the holonet office, supplies, the order of battle, crew records, talks, transmissions, orders, the brig, the menu, help and the planet screen all wear the same glass. The help library has the new places and keys.
- Still to come: space battles, ground combat and the aiming view.
- For other code: `UITheme` has the pieces (`box`, `speech_box`, `icon_button`, `call_to`, `key_cap`, `line_icon`, `bar`, `pips`), `GlassPane` is the tilted pane, `HoloHeads.bust` the blue heads, `HubTags` the floating tags, `Comlink.PLAN` the rooms and `CommandRoom._room_at` says which room a spot is in. In that theme `ORANGE` is now near white and `GOLD` is the amber.
- Checked by test: the comlink reaches every room, all ten menus open where they live and close with Esc, every crew member, door and desk still answers, the lift lock shuts its rooms, a ground battle starts and returns, and every screen looked at.

## v0.58.1 (Dec 22): Stew the cook, and Plasma on reactor duty
Casper, on a B1 cook: "that sounds pretty funny, give him some unique paint and make some of the clones verbally abuse him or something", and on the reactor room: a clone we already have, who "can mention how when we expand hed like to be replaced by an engineer who knows more about this".
- **Stew**, meal unit 573W, runs the galley: a B1 that Bell stripped of its combat programming. Galley white over his old tan, a red checked bib, sooty arms, a gold 77th stripe, STEW on his cheeks and KICK ME on his back. He stirs the pot behind the hatch and says roger roger to everything, while Starrs heckles him from his table. He comes aboard with the Mixoo-1.
- **Plasma** stands reactor duty once you're aboard the Mixoo-1. He's a medic, he got the job because of his name, and he would like an engineer, please. Aboard the Bastion he is still in the bunk room.
- Real looking stew.
- For other code: `MessCook` (the cook), `Cast.STAFF` (who isn't a clone), `Cast.posted` (who is on duty where), `tools/bake_anims.gd -- cook` (clone clips on a B1 with empty hands, a walk included).
- Checked by test: both can be found and talked to, their talks run to the end, neither is out of place aboard the Bastion, and the hub test still passes.

## v0.58 (Dec 22): The droids hum too
Casper: "Lets also make some humms for the droids as well, give them robot humms and that for in combat!"
- **Every kind of droid has its own metal voice.** B1s are high and nasal and hum in flat steps, one note a syllable: the one you'll hear most is "roger, roger". Their yellow officers are a little lower. Super battle droids are a slow growl. Tactical droids are level and in no hurry. The gun turret has no voice, only chirps. No two B1s are at quite the same pitch.
- **What they do with it:** the officer gives an order as their turn starts and a B1 answers him; with no officer left they mutter among themselves. They speak up now and then as they walk off, see you or go on watch, and always when they fire from overwatch or a post wakes up aboard a ship. Hit, they yelp and stick; a stun round scrambles them; destroyed, the voice runs down like a tape, and the one standing next to them may go "uh-oh". They laugh when they get someone, and gloat if they win.
- A droid you can't see (behind a shut door aboard a ship) stays quiet.
- **Hutt guards, pirates and living generals** aren't droids, so they grunt, lower and rougher than your clones. They were silent before.
- The tactical droid's new voice is also what the droid admirals and the droid in the opening speak with.
- **MENU > Voices** (it was "Clone voices") turns them all on, quiet or off.
- **How they're made:** the same throat model as the clones', put through a buzz and a metal box (`tools/voices.py`; the phrases are the `DROIDS` table there, one line of notes each). For other code: `view.grunt(u, "spot")` works for anyone on the field, and `Voice.of(t)` gives a droid's voice by his kind.
- Checked: every kind makes every noise asked of it, six droid turns in a row, and a film of a battle. The sounds are measured, not heard.

## v0.57 (Dec 22): The Mixoo-1 rebuilt, with a mess hall and a reactor room
Casper: "lets rebuild the hubs textures and all that, make EVERYTHING look better!!!!" and "we can get to work on the eating area and the reactor room".
- **Every room aboard is rebuilt.** The walls, floors and ceilings were flat-coloured boxes. They are now panels, deck plates and cable trays with their own bolts and wear, and the lamps cast real shadows.
- **Medbay:** a padded bed for Marker with a curtain rail and a monitor, an operating table under a ring of robot arms, a scan on the wall, a supplies counter, and a white and blue bacta tank instead of the yellow one.
- **Bunk room and locker room:** sleeping pods with orange lights, real lockers (two stand open), a rack of rifles by the door.
- **War room:** panelled walls with cable trays, a plated deck, a round dais, hollow columns and a ribbed ceiling. Still dark, with the holotable the brightest thing in it. The table and the men at it throw shadows across the deck.
- **New: the mess hall**, behind the door in the war room that used to be sealed. Four long tables, a galley glowing behind a serving hatch, a drinks machine and a window to the stars along the back wall. Starrs eats there now, and Dumpling once he has arrived.
- **New: the reactor room**, behind the hangar's sealed door. The core stands over a ring of light that breathes, with a railed walkway round it, generators, coolant pipes, a gallery and the engineer's desk (it opens your ships, like the hangar's console).
- **Cockpit and hangar:** the same panels, real pilot seats, cargo, pipes, and a spot over the gunship so she throws a shadow on her pad.
- **Kept fast:** a room behind a shut door isn't drawn at all. Even so the rooms ask more of the graphics card than before: the war room about a third more draw calls than v0.54, the corridor (the busiest view) about 1,100.
- 19 models from Sketchfab (CC BY, everyone credited in the README) and 71 pieces of Quaternius's kit.
- For other code: `ShipKit` (walls, decks, lamps, props), `MessHall`, `ReactorRoom`, and `info.stops` on each deck's info with places a clone can stand, sit, eat or work.
- Checked by test: every room can be walked into and out of, nobody gets through a wall, all doors open and shut, the lift goes both ways, everyone in the hub can be talked to, the table view comes back clean, and a ground battle starts and returns to the hub. Not tested: how it runs on a real graphics card.

## v0.56.1 (Dec 22): Louder grunts in battle
- Measured in a film of a battle, the quiet grunts (picking a man, sending him off, bleeding out) were no louder than the battle music, so you'd have missed them. They are 6 to 7 dB louder now, and the hits, the falls and the cheer 4 to 6 dB. One number for all of them: `GRUNT_DB` in `scripts/voice.gd`.

## v0.56 (Dec 22): The clones hum and grunt
Casper: "lets go all with hummings and grunting for now, can you make that and implement it", and "The typewriting effect when they talk should also be able to do pauses as they would read, like pauses with commas, fullstops, etc".
- **Everyone hums his lines**, Undertale style. A hum follows the words: its shape comes from each word's first letter, it falls to the end of a sentence, rises on a question, gets louder on a "!" or a word in CAPITALS and trails off on "...". "Ha!" is a laugh, "Hmm" a hum, "Argh" a grunt, and he sighs when the narration says he breathes out.
- **They are clones, so it is one voice with small changes.** 17 of the 77th have their own: Rook low and gravelly, Uro and Bell deep, Hunker loose and all over the place, Vale flat and exact, Chime light and quick, Crowe breathy, Dumpling from a big barrel chest. So do the High Command officers, Jorgensen, you, the droids and the ship's computer (those two through a machine's speaker). Your other clones share five plain voices, and each man keeps his.
- **The typing stops for breath**: short at a comma, longer at a full stop, "?" or "!", longest at "...". The hum goes quiet with it. "Lt." and "3.5" are not full stops. The typing is a little slower than before (42 letters a second, was 55 to 70); a click still shows the whole line, and cuts the hum.
- **Where:** the hub's dialogue box, the story scenes, radio calls on the holotable, the comm box and Hunker's tips in space battles, his calls, the prize and brig panels, and Chime's office. Anyone on the radio sounds like a comlink.
- **Grunts in ground battles**, from where the man stands: when you pick him, send him off, throw a detonator, swing a sabre, sprint or plant a shield; when he is hit, goes down, lies bleeding (once a turn, till somebody reaches him) or is patched up; now and then after a kill; and the squad cheers a win. Droids stay as they were.
- **MENU > Clone voices** turns them on, quiet or off.
- **How they're made:** `tools/voices.py` sings them with a model of a throat, mouth and nose (`tools/tract.py`, a port of Neil Thapen's Pink Trombone, MIT licence). No recordings and no AI voice. Every voice is one line of numbers in `data/voices.json`; pace, swing and loudness there work at once, the rest after running the tool again.
- For other code: `Speech.new(who, text, {...})` gives a line's timing and hums it (`scripts/talk/speech.gd`), `Voice.grunt(who, "hurt", {"at": node})` a grunt (`scripts/voice.gd`).
- Fixed on the way: "*He pats the helmet.* Don't ask, sir." showed a stray asterisk and put what he says in italics too.
- Checked: the pauses, the pace and the clean-up by test, four story scenes played through, and a film of the hub and a battle. The sounds are measured (pitch, formants, loudness on small speakers), not heard: they are Casper's to judge.

## v0.55 (Dec 22): Every world has its own sky on the gunship ride, and Casper's sounds and new music
Casper: "Can we make variations of the LAAT scene, I want like depending on the planet, weather effects, nighttime and the lights in the LAAT showing or lighting effects, make it look cool".
- **Thirteen skies for the ride down.** A clear day (Anaxes and the opening, exactly as before), a sunset, a sunset over a city, a night with a moon and stars, a night over a city, Umbara's shadow, a thunderstorm, a blizzard, a blizzard at night, a sandstorm, a dust haze, ash and embers, and jungle rain. Each one changes the sky, the sun or the moon, the cloud she flies through, the light on the gunship and the men, and the colour the screen goes when the cloud swallows her.
- **Weather.** Rain drives past the open bay, snow blows through the headlights, sand streams by, embers come up from below. Nothing falls inside the bay. On Kamino the lightning forks down behind her, the cloud lights up from inside, the flash crosses the gunship and the men, and the thunder comes half a second later.
- **Her own lights.** Two cold strip lights under the bay roof, a red light on the port wingtip and a green one to starboard, a white strobe on the tail, a red beacon on her back, the green glow of the cockpits, and two headlights under the chin with beams that show in the haze. The bay lamp is red on the way in and green for go, as before, and at night it is what lights the bay. On a clear day none of this shows; it comes up with how dark the world is.
- **Light from below.** Over the city worlds the lights of the city glow up through the cloud; over Mustafar it is the lava.
- **Which world gets which sky:** Kamino and Carida a thunderstorm; Mygeeto and Muunilinst a blizzard, Ilum a blizzard at night; Geonosis, Tatooine and Florrum a sandstorm; Ryloth, Utapau and the worlds like them a dust haze; Felucia and the jungle worlds rain; Mustafar ash and embers; Kashyyyk and Serenno a sunset; Coruscant, Corellia, Kuat and Cato Neimoidia a sunset over the city; Nar Shaddaa and Etti IV a night over the city; Christophsis a clear night; Umbara, Raxus and Dathomir the shadow. Everything else a clear day.
- **The battlefield agrees with the ride.** The same rain, snow, sand or embers fall on the map, through the landing and the whole battle. On Kamino the lightning keeps flashing over the fight with its thunder, and the rain or the wind can be heard quietly. The worlds that ride in at night or at sunset fight at night or at sunset (Nar Shaddaa, Etti IV, Ilum, Kashyyyk, Serenno) and Mustafar under black smoke; the fields that were already dark (Christophsis, Umbara) are left as they were. The gunship that sets the detachment down keeps her lights on.
- **The music leads more.** Casper, on the ride: "Actually with the LAAT theme make the music louder and the sound effect quieter". Over a loading cutscene the theme is 3 dB louder than in v0.54.2, the engines sit 12 dB back while it is up (they sat 6 back), and the other cutscene sounds (the gear clicks, the comlink, boots landing, thunder, rain and wind) sit 5 dB back. Once the music sinks under the mission, everything is at its own level again. Three numbers at the top of the theme's part of `scripts/sfx.gd`: `THEME_LOUD`, `THEME_DUCK`, `THEME_DUCK_FX`.
- **DEV > CUTSCENES > "Ride weather: next"** puts each sky in turn on every world, so they can all be seen from one test battle. After the last it goes back to each world's own.
- The classic ride stays a clear day.
- **The man in the door holds on.** Casper: "lets also make it so the trooper sitting down in the LAAT holds his rifle over his lap with on hand, and the other one holds the side of the door so it doesnt look like he can just slip out." His rifle lies across his thighs under his left hand, muzzle to his left, and his right hand grips the edge of the aft door beside him: palm on the edge, fingers round its inner corner, thumb outside. Both are worked out every frame on top of his sitting clip (`CineLaat.DoorSeat`), so they hold through the whole ride. He used to sit with no rifle and his hands on his knees.
- **Real rain and wind.** Casper sent recordings: rain by Stock Media and Sound Max, wind by Krotos. They are cut into seamless loops: steady rain and a heavier rain under it for a thunderstorm, the steady rain alone on the jungle worlds, the wind on blizzards and sandstorms (quieter on a dust haze and over Mustafar). They play through the ride and, quietly, over the battle. My synthesised rain is gone.
- **Casper's sound effects** (from freesound.org, his picks for each): the fast electrical tape pull by harveyjnz is the clones' blaster bolt, and the slow one is a ship's guns, which space battles did not have a sound for (one is heard every half second at most, and a fighter's guns are the blaster bolt, quieter). "Sci Fi Gun Shot" by Bird_man is the lighter blaster: the droids' E-5s and an officer's pistol, the pistol a little higher. "This is explosive" by Snipperbes, with its bang faded off, is a capital ship going by in the cutscenes. "Spaceship flyby" by humanoide9000 is the gunship going by (the ride, the landing, a strafing run) and the V-19s over the battlefield. Each is set to the level of the sound it replaces, so the cutscene mix is as it was.
- **Five more tracks by Luis Humanoide.** "Pursuit and Escape" joins the ground battles' list and "Millenium Falcon Chase" the space battles'. "Space Adventures" plays once when a battle is won, over the walk back to the hub, and then the hub's music comes back. "Secrets of the Jedi" and "Trust Only in the Force" take turns on the title screen, which had our synth. All in `data/music.json` as before (`title` and `victory` are two new lists there).
- The boots at the landing are 7 dB quieter: measured in a recording, they were still 8 dB over the theme. And a sound that starts just as the theme begins to sink is held back as if it were still up: in the same recording a clap of thunder and a pair of V-19s came over at full as the landing ended, 3 dB over the music. The V-19s' pass steps back for the theme like the other engines now.
- One table: `scripts/cine/cine_weather.gd`. `LOOKS` has a row of numbers per sky (anything a row leaves out is as on a clear day) and `WORLDS` says which world gets which. The weather is drawn from the shot's clock alone, so a shot can still be held or replayed.
- One new sound from `tools/cine_sfx.py`: `thunder`. Like the other cutscene sounds it is synthesised. I cannot hear, so every placement and level here is by measurement, title and Casper's notes, and his ear has the last word.
- Fixed on the way: the pieces of cloud could show the square edge of their card against a dark sky. And the title screen was silent when the game first opened (its music only started after "Exit to title screen"); it plays from the start now.

## v0.54.2 (Dec 22): Luis Humanoide's music in the battles
Casper sent nine more of Luis Humanoide's tracks: "Heres some more songs credits to the same guy that you can use", "Some more is on the way later on so don't force yourself to use it where it doesn't fit". And on putting his music in the repository: "Put them in the repo".
- **Ground missions:** Dawnbreaker's theme leads (loud over the gunship ride, then quiet), then "Battlefront" and "Troopers March" follow in turn, then the theme again. A long mission no longer loops one piece.
- **Space battles:** the theme leads (loud while the fleet pulls up), then "The Chase", "Chase Scherzo" and "Escape from the Empire", then the theme again.
- **Fights on a ship's deck** (boarding a crippled ship, taking a prize): "Dark Ruins Exploration" and "The Ancient Sith Temple" in turn, a little louder than mission music (-12 dB), with no theme.
- **The story's escape scenes** (the ambush on your corvette, the fight in the convoy's hold, the run through the Bastion) play "Escape from the Empire" where they asked for battle music.
- **The cutscene's engines step back for the music.** In my first clip of the gunship ride the engines measured 4 dB louder than the theme, and the landing's 10 dB louder. While the music is up at its cutscene level, the engines are now 6 dB lower (the gunship's engine and its fly-bys, the cruisers' passes, the hyperspace exits), and they come back as the music sinks. Clicks, comlinks and boots are untouched.
- **The tracks are in the repository now**, with credit in the README: eight OGG files in `assets/audio/music/`, all set to one loudness. The theme no longer needs your own copy. A file of your own with a track's name in `local_music/` still plays instead.
- **Left out for now:** "Invasion March" and "Mystical Underwater City" have no scene yet (ideas in TODO.md), so they are not in the repository either.
- **Still on our own synth music:** the title screen, the hub, the story's command scenes. **No music at all:** victory and defeat screens, the Kamino scenes, the story's stasis, alarm, briefing and calm cues.
- Which track plays where is one small table, `data/music.json` (`Sfx.battle_music(cutscene, scene)`, `Sfx.duck()`, `Sfx.story_stream(cue)`).
- Checked: 34 checks on the lists (order, levels, the swell in mid-mission, reload, the story cue, no files on disk), and the ride, skipped ride and space intro tests from v0.54.1 again. The placements are by title, length and waveform: I can't hear any of it, so they are Casper's to move.

## v0.54.1 (Dec 22): Dawnbreaker Company's theme
Casper, with the track "Star Wars: Special Operations Theme" (music by Luis Humanoide): "Around 45seconds is the main motif i'd like to use for dawnbreaker company. Id like this to fade in when you go ground combat or space battle cutscenes, like the LAAT showing and that, and then once its done loading it fades out to be quieter during the mission".
- **The theme fades in with the loading cutscene.** The gunship ride and the fleet pulling up start it 2.2 seconds before the motif, so the fade finishes as the tune lands. It plays at full level through the ride and the landing.
- **It sinks under the mission.** When the gunship has set the detachment down (or you take command in space) it eases down over 3.5 seconds and keeps playing quietly, looping. A ship of yours arriving in mid-battle swells it again for her cutscene.
- **Battles with no cutscene** (boarding, a space battle you have already opened) bring it in at the quiet level.
- **The track is not in the repository** (it is since v0.54.2). It is someone else's music, so the game plays it from your own copy: `music_dawnbreaker.ogg` in `local_music/` or the folder DEV > Open my music folder opens (that button now says whether it found the file). Without the file nothing changes: battles play the game's own music as before.
- `Sfx.battle_music(cutscene)`, `Sfx.mission_music()`, `Sfx.music_level(db, secs)`; hooks in `main.gd` (`_drop_in`, `_open_space`, `_space_scenes`) and the battle's landing.
- My picks, yours to change: full level 4 dB over the game's usual music, mission level 11 dB under that; the cut starts at 41.9 seconds of the track (the melody comes in at 44.1 by the waveform; I can't hear it); it takes over every battle Dawnbreaker fights, not only the ones with a cutscene.
- Checked: the levels and fades measured frame by frame in a ride into a battle, a skipped ride, a space intro and a battle with no cutscene, with and without the file. Not heard by me.

## v0.54 (Dec 21): The ship opens up, and the crew speak in boxes
Casper: "in the elevator looking door here, lets make it a working elevator with a button you can press to go up ... up is just a cockpit that looks like it would be the Mixoo cockpit, and thats where we can put Hunker", "lets expand the ship a little ... a medbay of some sorts where Cider can chill", "Lets do a Hangar bay ... the armoury locker room, some guys may even have their helmet off ... Engine room we can plan but "block off" for now same with the mess hall" and "Make the dialogue all in text boxes not on just little text at the bottom".
- **The lift.** The blast door at the back of the war room is a working lift: the left button goes up to the cockpit, the right one down to the hangar. The doors open, you step in and turn round, a short ride, and you step out on the other deck. Aboard the Bastion it stays locked (Casper: "the lift can stay locked yeah").
- **The Mixoo-1's cockpit.** Two seats under a raked canopy, the dash, the nav and systems stations. Hunker sits in the pilot's seat. The co-pilot's seat is empty: Wick didn't make it off the Bastion. His first talk up there is about Wick, and his joke: if he goes down, never ask Soi to fly; Rook's the best shot. Once you're aboard the Mixoo-1 he calls down on the comm to come up and say hi, and the crew point you up there till you've been.
- **The medbay**, through the door at the end of the corridor. Two beds, a scanner, a bacta tank, cabinets. Cider stands between the beds and Marker sits on one, yapping at him. If Cider dies, your longest-serving medic takes his place (he has his own talk), and Marker goes quiet.
- **The hangar.** The Mixoo-1's LAAT/i on her pad, nose to the open mouth, which looks out on space or, on Anaxes, the canyon. The console by the lift opens your ships; the gunship opens your detachments. Pte Bell works down there once you're aboard the Mixoo-1. The engine room's door is sealed for now.
- **The armoury locker room**, off the corridor. Lockers down the walls, a couple standing open, a bench down the middle. Rook leans on the lockers, and three of the bunk room's boys are changing with their helmets off, each with his own haircut (Casper: "make them take their helmets off, give them unique hair for each of the guys in there"): Pte Crowe sits on the bench (a mohawk like a crow's crest, and stubble), Cpl Finch stands by an open locker (a loud quiff) and Lt Looker by the bench end (an officer's slick hair and a goatee). Each one's own painted helmet lies where he put it: on the bench, on the floor. The lockers open the Armoury. The bunk room's named clones now show their own paint in the dialogue box too (they showed a plain trooper before).
- **The mess hall's door**, sealed for now, where Rook used to lean in the war room.
- **The crew spread out** so you meet them one at a time: Rook, Crowe, Finch and Looker in the lockers, Cider and Marker in the medbay, Hunker in the cockpit and Bell in the hangar (both in the war room aboard the Bastion). When one of them has a story talk for you, the hub tells you where he is.
- **Dialogue boxes.** Every line a character says now opens a dialogue box with his face, not a line of text at the bottom: Hunker's comm call, Minks keeping the intel closed, Cider, and why the ships can't fly yet. In space battles there's no room for a box, so crew lines come up in a small comm box with his portrait, top right, for a few seconds. Your own plain clones (the medic who stands in for Cider) talk in the box too, shown as they stand.
- **Shorter text.** The "every 30 minutes" left over from the real-time days now says "every 3 turns", the planet panel's line is shorter, and so is the walking hint.

## v0.53.1 (Dec 21): Over the shoulder, kill shots, narrow overwatch, bleeding out
Casper, on ground combat: "if you click on a droid or press 1 to ready a shot, the trooper will assume the animation of aiming in and the camera zooms to an over the shoulder shot and will have some cinematics when you shoot to kill a droid or only on kill something (put systems in place to make sure the camera doesnt clip into objects)", "lets also make the overwatch cones considerably smaller for those not recon or spotter or anything like that", and "before a clone gets wounded or dies, i want a bleedout system like XCOM, where on the ground combat, standard is 3 but some perks may allow more, but if they go down you have 3 turns to act before they are wounded for the first time if a medic is present, or if they are killed after that 3 turn timer runs out (thats a medics passive). During that three turns if someone runs over to them within a radius they can stabilise them so they dont continue to bleed out. Space battle needs no change on this they can stay as they are".
- **Aiming in.** Click a droid or press 1 and the trooper turns to it (eased, not snapped), takes his aim stance, and the camera comes down over his right shoulder. Tab or a click on another droid swings the camera round him to the new target. Esc, right-click or picking another clone sends it home. The shot box, the odds and the target chips work as before; down there you point at droids themselves, not at tiles.
- **Kill shots.** A shot that drops the droid cuts to the droid as the bolts are in the air, in slow motion through the hit, back up to speed as it falls, then home. About 3 seconds; a click or any key skips it. A shot that doesn't kill stays over the shoulder and goes home after the hit. Lightsaber kills get one too.
- **The camera can't clip** (`scripts/battle/aim_cam.gd`). Every spot it may take is tested first: the ground, walls and crates at their real heights (compound walls, the cut walls of a ship's deck), every unit standing, and the box of every rock, plant, prop and building near the field. A spot also needs a clear line to the trooper and nothing right in front of the lens. It tries the right shoulder, the left, closer, then further back and wider (a squadmate right behind him: it looks past them both), higher, then a crane shot from above; the way in and out is tested too, and a blocked way becomes a cut. If nothing passes, the tactical camera stays where it is and he still aims.
- **Narrow overwatch.** Recon, Spotter, ARF and BARC troopers keep the wide cone (80 degrees, their whole range). Everyone else watches a lane: 40 degrees and three quarters of their range, about a quarter of the old area. Snipers get 24 degrees at full range. Droids are narrowed the same way; gun turrets, which can't move, keep the wide cone.
- **Bleeding out.** A clone who drops in a fight you play lies where he fell with BLEEDING and his turns on a tag, a red ring round him, and a line in the side panel. He has 3 turns (the timer runs down when you end your turn).
  - Any clone next to him (diagonals count) can **Stabilise** him from Interact (3): one action. He's out of the fight and goes home wounded.
  - Timer out: he dies, unless a medic is still standing and he has never been wounded before (wounded instead). The medic perk Not on My Watch saves the first one who would die.
  - Win the fight and whoever is still bleeding is saved (wounded). Lose it, and the old odds decide for anyone still bleeding.
  - Pre-Battle Check-Up (medic perk) now also gives everyone deployed 1 more turn.
  - Auto-resolve, the tutorial fight and test battles kill nobody this way; space battles are unchanged.
- The ? library's Ground battles and Wounds pages say all of this.
- My picks, yours to change: kill shots play on every killing shot you fire yourself (not on overwatch shots or the droids' turn); stabilising is from one tile away; the perk that adds a turn; a medic only saves a clone the first time he goes down; no new sounds.
- Checked: 1,200 random shooter and droid placements on three worlds and a ship's deck (a clear spot every time on the final build), 300 more with a squadmate on the tile right behind him, pictures of open ground, crates behind him, the field edge, a crowd and a target swap, a 30 fps recording of the kill shot read frame by frame, a turn played through the real keys and mouse (15 checks), and 17 checks of the bleed-out rules through to the memorial. Not tested: a full campaign battle from landing to result screen, boarding with the new rules, the Jedi's kill shot.

## v0.53 (Dec 21): The crew come alive, and the first day aboard
Casper: "implement the animations in every way we can just make it fully fleshed out, lets also remove a bunch of the info text that is way too cluttered, and keep all the text nice and simple so the UI isnt crazy crowded, and remove the log in space battles", plus his fixes from playing v0.52.
- **His Mixamo packs on the clones.** `tools/retarget_mixamo.gd` bakes the Dec 21 packs onto the clone skeleton (world-space rest-pose deltas, checked against his own rifle idle): `gest` (nods, shrugs, sighs, idles happy/sad), `hurt`, `pistol`, `act` and `melee`. The raw files stay out of git (`anim_src/`).
- **Talking with their hands.** Every line in a dialogue or story scene picks a gesture to match it (a nod for yes, a shake for no, a sigh for bad news, hands out for a question), on the portrait and on the clone in the room. Clones you haven't met wave when you first walk up to them.
- **Moods in the hub.** A wounded clone favours his side; everyone is low while the company mourns a brother; Minks takes the Bastion hard until the call home goes through.
- **Ground battles.** A clone hit and still standing flinches away from the shot; badly hurt, he limps; officers (2nd Lt and up) carry a DC-17 and move with the pistol pack; the survivors cheer a win; a Jedi swings properly.
- **The first day aboard** (Casper: "when you get the hub for the first time, all the characters say hi to you ... they know nothing about you just war stories that have been told by Minks on the way to the mission"). Everyone has a hello, and everyone is "Trooper" until he gives his name. Some hold it back (Rook, Marker, Crowe); Chime is "shy", so Vale gives his name away and Chime grills him for it. The setup checklist is now "Meet the crew" and "Tell Commander Minks when you're ready".
- **Minks keeps the intel from you** at setup: command's orders, till they know what the chip does. The holotable shows LOCKED.
- **Uro is a Captain**: Dawnbreaker Company's CO and Minks's second. Minks commands the 77th.
- **The bunk room clones talk** in a real dialogue box, and Looker stands on the floor instead of leaning on nothing.
- **Fixes.** Talking to anyone before Minks at setup no longer locks Minks out. The holo map no longer shows through the clones in front of it. Nobody overlaps in a story scene any more: a clone placed where another stands sends him off first (`tools/check_story_marks.py` checks every branch). The radio static no longer loops for the whole game. Minks no longer counts nine heads at mess.
- **The chip** stays a vague headache and double vision (Casper: "i like the mystery"): no voice, no logo in a vision. You first see the logo on Cider's scan.
- **On Anaxes' ground** the war room's window looks out on the canyon, not space.
- **No battle log in space battles.**

## v0.52 (Dec 21): Hunker's Emberwake, Soi's 496th, and the crew's paint
Casper's side stories: "SGT Hunker: a stolen Republic ship that burnt his hair (he couldn't hit back since it was Republic). News comes over the long-range comms (only after that's built): the Seps took her and secretly use her against the Republic. He wants to go behind enemy lines, take the ship's commander and reclaim her for the 77th." (a Venator; the name is ours) and "CPL Soi: ex-212th ... his brothers who went to the 496th are in trouble on the ground. Helping them opens links with the 496th." (the world is ours: Mygeeto). Both start once the hunt for the logo is under way, and show on the hub's checklist under it ("Hunker: ...", "Soi: ...").
- **The Emberwake, part 1** (`story/side/emberwake_news.txt`). Once Chime's long-range array is online it picks up a convoy's report: a Venator in Republic colours and codes dropped in beside them and opened fire. Hunker knows her. She went missing from the yards two years ago, then turned up on his squadron flying Republic colours. He couldn't fire back, and his canopy cooked: that's where his hair went. He wants to go and get her (one choice: send him, or tell him revenge makes bad pilots).
  - A tracker campaign never builds the array, so there Chime hears the news 10 turns into the hunt instead.
  - She guards a Separatist world **behind their lines**: no world of yours next to it, never a core world or a fortress, as near your lines as that allows (Ryloth in a test game). The checklist's SHOW button flies the camera there.
- **Taking her.** She's a Venator crewed by droids, with two vulture wings and droid fighters off her deck, alongside the world's own guard. Win the fight in orbit:
  - She never runs (not when they rout, and her captain won't pull out), and when she's beaten she is always left adrift, never destroyed.
  - Then she's on the Prizes board like any ship adrift: board her on her deck (her captain, Captain Varo Teske, is aboard) or let Hunker roll it. Nobody strips her ("Over my dead body, sir"), and her time never runs out while your ships watch her.
  - Lose the fight, or leave her unwatched, and the droids tow her back and patch her up. She'll be there to fight again.
  - Taken, she **joins the 77th** as the Venator *Emberwake* at 30% hull (get her to a dock), with the credits and supplies in her holds, but no Senate sale. Her captain is caught or gets away.
- **The Emberwake, part 2** (`story/side/emberwake_won.txt`) on her bridge: Teske in the brig and Hunker promising Rook to do it by the book, or the pod that got away. Minks calls her the 77th's second Venator, and Hunker asks to fly her home himself.
- **Soi's 496th, part 1.** Six turns into the hunt, Soi asks for a word: he's heard his old brothers on the 212th band. The call (`story/side/soi_call.txt`): Cpl Kettle, Drift and Ash of the 496th are pinned down on a ridge above the crystal works on Mygeeto, and their fleet is busy over the city.
- **RELIEVE (new order).** A ship of yours at Mygeeto with a fit detachment aboard gets a fifth card in its orders: RELIEVE. No space battle (the gunship slips past their pickets). Your detachment lands beside Kettle, Drift and Ash on the snow, against eight droids round the ridge (five B1s, two B2s and an OOM). The 496th fight under your orders but aren't yours: no XP, no records, and they stay on Mygeeto. Mygeeto stays theirs either way.
  - Lose, and the men who went down are wounded; try again when you're ready.
- **Soi's 496th, part 2** (`story/side/soi_won.txt`): Kettle owes you about forty drinks, and Commander Greystar of the 496th opens a link. **Every 8 turns the 496th send intel** on a Separatist world near Mygeeto (+25%).
- **The crew's paint** (Casper: "lets make those guys regular troops and they paint it when the supplies come in to remember the 77th or something you come up with a reason"). Vale, Chime and Cider now wear regular 77th paint (Cider the 77th medic's) through the opening. The supply shuttle brings tins of 77th paint stencilled for the Bastion, ordered before she went and never delivered, and after it lands they paint their marks. Each mark remembers someone the 77th lost with her (my reasons, Casper's to change):
  - Vale's three V's: on the Bastion's hangar deck a chalked V meant "cleared to go". Vale chalked them. Three deck crews stayed at their posts to launch the Mixoo-1 and none came after.
  - Chime's gold stripe: the Bastion's signals crew all wore one, and kept every channel open as she went. He was the new boy who hadn't earned his yet.
  - Cider's gold visor frame: Doc Lancet's, the Bastion's chief medic, who stayed in the med bay with the men nobody could move. He wore it so the wounded could find him in the smoke.
  - Ask them in the hub (and Minks, about the paint itself).
- The ? help library has a new page, Side stories.
- Checked: 51 automated checks for the side stories (nothing before the hunt or without the array, her world behind the lines, the news scene, the checklist, a save and load, a Separatist offensive leaving her on station, a lost fight, a won one, the rout, the prize board, the timer, towed back and fought again, boarded and joining at 30%, the captain, both Soi scenes, RELIEVE only at Mygeeto and only with a detachment, the relief battle's sides, a win and the 496th's intel, a loss and the wounded) and 19 for the paint, plus the v0.48 to v0.51 checks and pictures.

## v0.51 (Dec 21): Patrols, and someone knows the logo
Casper's story, the next part: "Then the medics full scan with the Mixoo-1 med facilities (drains power), origin unknown, strange logo. Minks begins sending out patrols on Anaxes cities asking around about the logo, this then introduces you to the propaganda system, taking planets as well as building on them, and a NEW mechanic, assigning troopers to patrol a planet, only ONE detachment can patrol a planet at a time, they act as the first responders/first unit in defensive ground ops (MP role recommended). After you take a couple of planets as well as patrolling planets, you come across a new lead, someone knows the logo (story ends there for now)."
- **Patrols (new).** Open a world you hold and pick its new **Patrol** tab. One detachment at that world can patrol it, and only one per world.
  - The patrol walks off its ship into the world's garrison.
  - On an unhappy world it stops some of the trouble before it starts: sabotage, missing convoys, protests. Nobody hires droid mercenaries while it's there.
  - The people warm to it: +1 reputation every few turns, up to Friendly.
  - If droids land on that world, the patrol is the first detachment on the field (the landing prompt says so). You can still pick another.
  - **Military Police are best at it.** The patrol stops trouble 45% of the time, plus 15% for each fit MP (90% at most). Reputation comes every 6 turns, 2 turns sooner for each MP (every 2 turns at best). MPs' own perks already make them tougher when defending.
  - The tab shows who's on patrol, their MPs, how often they catch trouble and how fast the people warm to them. From there they can stand down, go back aboard a ship, or be swapped for another detachment. The hub's planet panel has a PATROL line.
- **The full scan** (`story/chip/full_scan.txt`). Once the war begins, Cider asks for the full scan in the Mixoo-1's med bay. It takes every watt she has for 2 turns: she can't leave her world and her med bay patches nobody else up. Hunker reroutes the power, and you have a vision under the scanner.
- **The results** (`story/chip/scan_result.txt`) come over a new picture, `chip_scan_full.png`: the chip in five layers with the logo stamped through every one, grown into the tissue around it, origin unknown. High Command's archive search on the logo comes back with nothing on file. Two choices: ask who made it, or how long before it wakes.
- **Asking around** (`story/chip/patrols.txt`). Minks wants patrols in the cities of Anaxes, asking about the logo. Soi explains patrols and why Military Police suit them, Chime brings in his holonet office (nobody tells a secret to a trooper they don't like), and Rook says one world isn't enough: take more, and build on them.
- **The hunt checklist** in the hub (THE LOGO): a patrol on Anaxes (PATROL button), a visit or a holonet campaign from Chime's office (OFFICE), something built on one of your worlds (OPEN), 2 more worlds taken, and 12 turns of patrolling across your worlds. While it runs the patrols send in what they hear now and then ("Nobody's seen it. One old spacer spat on the floor and left.").
- **The lead** (`story/chip/lead.txt`). With all of it done, the patrol on the world it has walked longest (not Anaxes, if there's another) finds an old dock hand who has seen that eye before, on cargo years back, and who will only talk to whoever carries the chip. Nobody told him about the chip. The story stops here for now, and the checklist says so.
- Saves from v0.48 to v0.50 that are past the opening start this chapter at Cider's scan.
- The ? help library has a new page, The chip and the hunt.
- Checked: 37 automated checks (the war beginning with Cider's ask, his talk, the scan scene, the Mixoo-1 held for 2 turns, the results, Minks, the patrol scene, the Patrol tab and picking a patrol, one per world, the patrol first on the field and in the landing prompt, propaganda and building ticking the checklist, a save and load mid-hunt, two new worlds, a patrol stopping rebel-hired droids, 12 patrol turns, the people warming to it, the lead naming the right world, standing down, an old save), plus the v0.48 to v0.50 checks and pictures.

## v0.50 (Dec 21): Holding Anaxes
Casper's story, the Anaxes part: "You then use the comms in the outpost (which can be traced), to contact the republic and tell them what happened and ask for reinforcements, they then grant a venator and a small ship that slips behind enemy lines with supplies, 2 more troopers join, fuel and supplies, the ship leaves and you board the Mixoo-1, meet the venator in Anaxes space and take back the space area (space tutorial). The separatist take notice, and immediately send forces from their closest planet to retaliate, you are then introduced to the defensive mechanics when it comes to space battles."
- **The call home** (`story/chip/comms.txt`). With the outpost taken, Chime warms up its tower and patches it through to the Mixoo-1's holotable: Commodore Tallis and Marshal Commander Cross stand on it as holograms again. You tell them about the Bastion and the Admiral, then about the chip (one choice: lead with the visions or with the logo). Cross will run the logo through every file in the archives. High Command grants a Venator, the *Steadfast*, which waits at the edge of the system, and a supply shuttle to slip through the blockade. The droids trace the call and the tower burns.
- **Turns to wait.** The checklist says when the shuttle lands: in 3 turns. It comes on the war's clock, and **NEXT TURN** now works in the opening whenever it is waiting on something (one press is one turn, then the clock pauses).
- **The shuttle** (`story/chip/runner.txt`) lands in the canyon with fuel, 60 supplies, 150 credits and two troopers, **Pte Halves** (CT-4417) and **Pte Dumpling** (CT-6250), 77th men who were on Coruscant picking up parts when the Bastion went. They join the Mixoo-1's team in their own paint (Vulpes and Husk are gone). In a tracker campaign your first detachment comes on the Steadfast instead. Then the shuttle leaves.
- **Take back the sky** (the space tutorial, as before with Hunker's tips): you board the Mixoo-1, the Steadfast comes in, and you break the blockade and board the frigate.
- **The Separatists notice** (`story/chip/noticed.txt`). The nearest Separatist world (Christophsis in a new game) sends a retaliation fleet: a Recusant flagship, a Munificent and two vulture wings. Hunker explains orbit slots and the defence plan, and the hub's checklist becomes **HOLD ANAXES**: build a defence in Anaxes' orbit (satellites or a minefield), look over Anaxes' defence plan (a new PLAN button on the checklist opens it) and hold Anaxes when the fleet arrives in 4 turns. The planet panel says "THEY'RE COMING BACK FOR IT" while they come.
- **The defence lesson.** When they arrive, a defence battle opens over Anaxes with your ships where the plan put them and whatever you built in orbit fighting alongside. Hunker has a new set of tips: what the orbit slots do, the defence plan, holding orbit (an attacker wins by holding it), and their flagship. Win and **`story/chip/anaxes_free.txt`** plays: Cider wants the full scan in the Mixoo-1's med bay next (that's v0.51), Chime wants a proper array, and the war begins.
- **The war clock moved.** In the hub it sits between the mission checklist and the side panel (it used to run over the checklist). On the space battle map it sits over the ship strip, between the ship card and the minimap (it covered the goals, Hunker's tips and his call banner).
- The old 5th Fleet opening scripts (`story/fifth`) are gone; every story is in `story/chip` now. The crew's four paint talks (Minks, Vale, Chime and Cider's marks) are retired until Casper says what the marks mean in the new story. Hunker's, Rook's and Chime's hub talks follow the new steps.
- A story can now say a flag's value in its text (`{retaliate_from}`), and a cutscene stops cleanly when you load a save.
- Checked: 43 automated checks (the outpost to the call with its holograms, the shuttle's three turns with NEXT TURN, Halves and Dumpling on the Mixoo-1, the space tutorial and boarding, the retaliation from the nearest world, the dig-in checklist, satellites, the defence plan, a save and load while digging in, the defence battle and its tips, the closing scene and the war beginning), the v0.48 and v0.49 checks again, and pictures of the call, Halves, the dig-in hub, the plan and the defence.

## v0.49 (Dec 21): The chip in your head
Casper's new story (Dec 21): "You are a republic high command officer, your rank is equivalent to MAJGEN ... they developed a chip that would do two things simultaneously, one scan your brain and upload it as data for them to see, and also make your mind willing ... The 77th Expeditionary Fleet ... came to your rescue ... eventually leading to you talking to Republic High Command (use the two trooper models, and make them holo like on the place where the map is in the hub) ... As you begin to get setup the traitor stuff happens and the venator begins to blow up". This version is the opening, up to the outpost on Anaxes.
- **The new opening story** (`story/chip/opening.txt`). You're a major general of Republic High Command. The droids take you on a routine flight and can't break you, so they build a chip: it reads your mind and uploads it for them, and one day it will make you obey. It's wired in so that pulling it out kills you, and for now it sleeps. You're put in stasis to be moved off world, and the 77th Expeditionary Fleet (one Venator, the Bastion, and the frigate Mixoo-1) is the closest force big enough to come for you. The Mixoo-1 slips into the convoy, Dawnbreaker Company opens your pod, and she lands in the Bastion's hangar, where Admiral Jorgensen welcomes you.
- **High Command on the holotable.** The chain of command passes you up to the war room, and Marshal Commander Cross and Commodore Tallis stand on the Mixoo-1's holotable as blue holograms (the two High Command models), each on a beam of light from the table, with Chime and Minks watching. The story goes see-through for the call, so it plays in the real hub. They won't have you back until the chip is solved, and send you with the 77th to find its schematics. Two choices: what you tell them, and your answer.
- **Aboard the Bastion** (new, playable). After the call the hub opens with one goal: get set up, and tell Commander Minks when you're ready to begin. Everyone in the hub has a word for you first: Rook has the convoy's nav logs, Hunker's tank is full for once, Cider is watching your chip, Soi talks about the 212th and the 496th, Vale has filed four copies of the report, and so on. The top bar says ABOARD THE BASTION · THE WAR WAITS.
- **The Bastion is lost** (`story/chip/sabotage.txt`). The reactor's safeties all fail at once. Admiral Jorgensen takes a squad down to deck nine to save her and find the traitor, and orders everyone else to get you to the Mixoo-1. Not everyone makes the pad. The Mixoo-1 clears the hangar as the Bastion breaks up, and the Admiral never answers Hunker's calls. Then the headache and the visions start, and **Cider's scan** shows the chip with a mark on its casing: the logo. There's no fuel (she was only fuelled for a rescue), so Hunker brings her down in a canyon on Anaxes, and the outpost fight starts as before. Cider keeps you off the battlefield: nobody with a mystery chip in his skull goes near a firefight.
- **The chip's logo**: Casper picked the pierced eye from three options (a slit eye with a spike driven down through it, circuit leads at its corners, flat inked in black, bone and dried-blood red). It's on the medbay scan (`assets/vn/backgrounds/chip_scan.png`, the first real story background) and in the visions.
- **No more amnesia, Krell or 5th Fleet in the story.** Lines about having no memory, Major Krell, cyberware, "nine of us left", the Admiral holding the hangar doors and the 5th Fleet Regiment are rewritten for the new story in the talks, the outpost's closing scene and the call for help. Everyone calls you General now. Story text uses the cast's new names (Soi, Cider, Marker, Bell). The crew's paint talks and the resupply still tell the old version; they change with the Anaxes part.
- The title screen reads "THEY PUT SOMETHING IN YOUR HEAD. FIND OUT WHAT, BEFORE IT WAKES."
- A new story command, `[holocall id id]` / `[holocall off]`, puts anyone on the hub's holotable as a hologram during a story.
- Saves made during the opening pick up where they were: the story replays, or you're back in the Bastion's hangar, or the sabotage replays, or the outpost.
- Checked: 27 automated checks (a new campaign through the whole opening: the holocall shows two holograms with the map and HUD off, the hub aboard the Bastion and its checklist, every crew member's talk, a save and load in the hangar, Minks starting the sabotage, the scan picture, then the outpost drop), plus pictures of the call, the hub, a talk and the scan.

## v0.48 (Dec 21): The war waits for you
Casper (Dec 21): "I want to change the game so its not real time, you can pause whenever you want and save and load, and there are also autosaves." And: "I still want ships and that to take multiple turns to get to other places, I want it to be a slower paced game where you can take time and really appreciate the story." This is the first part of his big story rework. The new opening comes next.
- **The war has its own clock.** It only moves while you play. Nothing happens while the game is closed, and it also waits while a story scene, a ground battle, a conversation, the menu or a full-screen panel (Army, Armoury, Research, the holonet office...) is up. It runs over the holotable map and over a space battle.
- **Turns.** One turn is 10 minutes of war, like the old war step: ships move along their lanes, sieges tick and the Separatists plan. Ships now show how many turns they still need ("ETA 3 turns").
- **The clock in the hub** sits under the war strip: the turn, the day and the time of day, a bar showing how far into the turn you are, pause/play, four speeds (slow, normal, fast, fastest) and NEXT TURN, which runs fast to the next turn and pauses there. At normal speed a turn takes 15 seconds. The same clock is on the space battle map.
- **Keys:** Space pauses and plays, + and - change speed, F5 quicksaves, F9 quickloads.
- **The war pauses itself when something needs you:** a ship waiting for orders at a hostile world, a space battle starting, a pirate hail, a call from Sgt Hunker, a crippled ship adrift.
- **Saves.** MENU in the top bar (where PAUSE was): Resume, Save game (a new named save, or write over one of yours), Load game, Exit to title screen, Quit. Autosaves every 6 turns and after every story scene and every ground battle; the last three are kept. "Last played" is written as you go. The title screen has a Load tile, and Continue picks the newest save. A loaded game starts paused.
- **Gone:** the once-a-week pause, the "while you were away" summary and everything that ran while the game was closed. The daily supply drop now comes once per day of war (150 credits and 15 supplies), with no login streak.
- Docks, infirmaries, research, trips, High Command's deadlines and space battles all count on the war's clock now, so they keep the same lengths in war time.
- **Old saves:** campaigns from before v0.48 ran on real time and the old story, so they can't be loaded. The Load page lists any you have as old; start a new campaign.
- The space tutorial and the developer test battles keep their own pace, and they pause with the war too.
- Checked: 29 automated checks (the clock at each speed, pause, panels stopping it, next turn, the Space key, the timed autosave, a named save and its load, F5, the menu pages, exit to title and Continue, an old save refused, the daily drop by war day), plus pictures of the hub, the menu, the load page and the title.

## v0.47.4 (Dec 21): The rifle at the high ready is alive
Casper on v0.47.3: "The guy who has his gun up, his gun doesn't move it stays perfectly still".
- **Why it stood still.** His gun hand was pinned to a fixed point of the gunship. His body leaned against the deck's roll and breathed like everyone else's, but the rifle stayed where it was, like a post.
- **Now it moves with him.** His arm goes with his body as he leans. The rifle is a weight on the end of that arm, so its muzzle swings a beat behind the ship, side to side and fore and aft, and rises and falls a little with his breathing. Every few seconds he re-seats it: one time he lets it drop a little into his hand with the muzzle tipping forward and brings it back, the next he turns it in his wrist and back. Each move is eased out and in. At the green light he brings it in tighter and more upright; it still never comes down.
- Measured in the gunship's own space: his gun hand travels about 10 cm side to side and the muzzle about 10 cm over a few seconds, where both were at a standstill.
- Checked: the ride with 1, 3, 4, 6 and 8 clones and the classic ride; a 30 frames a second recording of the opening's ride and landing, gone through frame by frame.

## v0.47.3 (Dec 21): Hands that hold what they hold, the ride at 1.25x, a calmer boot fidget
Casper's notes on v0.47.2: "This guy back here isnt holding his rifle correctly and he puts it down when it begins to land, thats not what I want he can keep it up. The other guys hand misses the bit where hes supposed to grab and then it teleports into his hand. Dude still isnt holding his rifle correctly at the front. Guy pressing his comlink, he reaches for it with his finger extended instead of extending his finger as he is reaching up, and his hand is crooked at a weird angle. I watched this at 1.25x speed and it looks much better so lets rock with that from now on, and the guy moving his feet looks a little weird lets see if we can smooth that out a bit." And: "Take your own photos of things like the rifle hand placement and dont stop until its fixed".
- **Why the hands sat wrong, and the fix.** The rig could send a hand to a point and aim its fingers, but it could not turn the palm, so which way a palm faced was left to chance, and it placed hands by their bones, which on this model are 1.5 to 2.5 cm inside the glove you see. Two things are new: a hand's palm can be turned to face a direction, and the middle of the palm's skin (read off the model) can be laid on a point. Every hold below uses them.
- **The rifle's front hand.** His palm now lies under the fore-end, against the folded stock's rails, with his fingers up round the far side and his thumb up the near side. When he rolls the rifle the second way the rifle turns in his hand and his palm slides round its corner, where before his hand tried to follow and bent back 60 to 80 degrees at the wrist.
- **A hand on a pistol grip follows the grip.** Whatever way a rifle points, the fist now wraps its grip with the palm against its side. That covers the rifle inspection and the clone at the high ready.
- **The clone at the high ready keeps his rifle up.** It stands upright at his shoulder with his forearm under it and his fist on the grip, and it stays there through the green light and the dive. (It used to lean out in front of him, and he lowered it at the green light.)
- **The hand on the strap closes on the handle where it hangs.** It used to go to where the handle would be once held, a little off from where it hangs free, so the hand closed on nothing and the handle jumped into it. Now the hand comes up to the hanging bar, palm first, the fingers close round it, and only then does he take its weight.
- **The comlink.** His hand comes up loose and the finger straightens during the reach, where it used to point all the way up. His wrist is close to straight (25 degrees, was 55) and his hand goes loose again as it comes away. The fingertip still lands on the button.
- **The ride plays at 1.25 times the speed**, about 21 seconds from cloud to cloud (was 26.6), sounds moved to match. This is the new gunship ride only: the landing on the map, the classic ride and the space scenes keep their pace.
- **The boot fidget is calmer.** One boot at a time comes up onto its toe, slowly, turns once on the toe and goes down again, each about three seconds, his head going to the boot that is up. (It was quicker, bent further and swivelled several times.)
- Checked with my own close photos from four to six sides of every hand (rifle front hand at both rolls, the gun hand seen through a see-through rifle, the high-ready hold, the strap grab before, at and after, the tapping finger), plus the wrist bend measured in degrees; the ride with 1, 3, 4, 6 and 8 clones and the classic ride; a 30 frames a second recording of the opening's ride and landing. Sounds still not listened to by me.

## v0.47.2 (Dec 21): The clone's own comlink, a one-move rifle check, life on the straps, no snap at the green light
Casper's notes on v0.47.1: "this guy is holding his rifle weird, just make him hold onto the ship but like twiddle his feet while looking down or something. Make one of them have their rifle in a high ready position while holding on or something. Right after that bit they all snap to look and snap into holding it properly, please fix this. Guy who touches his commlink, first of all theres a commlink on his other arm already there, use that one instead, and he's missing the buttons too. Guy inspecting his rifle, his front hand is still in the rifle itself, and again he raises it and then checks instead of doing it at the same time so it looks more smooth".
- **The comlink is the one the armour already has.** The clone model carries a comlink on its right forearm: a raised pad with six buttons and a small square at the elbow end. The close-up uses that now and the plate I had added to the other arm is gone. His right forearm comes up across his chest and turns to show the pad, the small square is its green light, his left hand comes over and one finger presses the middle button of the near row, which flares amber under it, and the light goes out.
- **The finger lands on the button.** It used to stop a couple of centimetres short of where it was sent. The cause: on this model the fingers do not sit on their own bones (the index finger runs about 2 cm to one side of its bone), so aiming the bone put the finger you can see beside the button. The fingertip is now read off the model itself, and the pad's face was measured from the model the same way, so the light, the button and the fingertip all sit where the armour has them.
- **The rifle inspection is one move.** The rifle comes up to his visor and rolls onto its side as it rises, with his head going down to it at the same time, where it used to come up first and roll second. The second look and the lowering work the same way: hands, roll and head share one easing.
- **His front hand is out of the rifle.** The DC-15S has its stock folded forward under the barrel, and the old hold was in among the stock's arms. He now cups the stock's rail just ahead of the trigger guard, the one stretch with nothing hanging under it.
- **In the bay, everyone is on a strap again, and two of them have something to do.**
  - The clone who stood with both hands on his rifle now holds his strap, looks down at his boots and fidgets: one boot comes up onto its toe and swivels, then the other, and now and then he looks up. (The sixth clone, or the fourth with a smaller detachment.)
  - One clone across the bay holds his strap with one hand and has his rifle in the other at the high ready, muzzle up by his shoulder. When the lamp goes green he brings it down in front of him. (The fourth clone, or another when that place is taken or empty.)
- **No snap at the green light.** In v0.47.1 every helmet turned to the door, and the rifle came down, inside the fifth of a second the lamp takes to change, because they were all tied to the lamp's own switch. Now each man starts a moment after it, each at a different moment, and takes about a second to come round, his shoulders following his head. The lamp turns a little earlier (3.3 seconds into the last shot, was 3.9) so the last of them has settled before the camera pulls back.
- The rifle inspection has two soft clicks now, one as each roll comes to rest (it had three, timed to the old two-step move). Still not listened to by me.
- Checked: the ride with 1, 3, 4, 6 and 8 clones and the classic ride; a 30 frames a second recording of the opening's ride and landing, gone through frame by frame.

## v0.47.1 (Dec 21): Smoother close-ups, a rifle inspection, one take to the dive, real jumps
Casper's notes on v0.47: "When the first trooper looks up and to the right, it literally does it up then right and looks very unnatural [...] they are holding the bars a bit awkward [...] its pretty big for a commlink, he needs to hold his arm ever so slightly higher, and I want him to tap one button on it, as if he is shutting it off [...] it doesn't really make sense for him to be loading it, so let's just make it so hes inspecting his rifle, again make it look smooth as hell, proper speed up and slow down based on how joints work in real life [...] one of them is holding it with two hands (with his gat pointed at the ceiling) [...] it zooms out from the guys to see the LAAT, and then the LAAT flies down so its one continuous shot [...] as they deboard the LAAT some of them are floating and walking on air for a bit".
- **Every move in the close-ups starts and stops the way a joint does.** They all run on one easing curve now (slow away, fastest in the middle, slow to rest), and the head follows the hands a beat late where a man would look after what he is doing.
- **The helmet look is one move.** His head comes up and round to the right together, on a diagonal, with his chest turning a little after it. It used to nod first and turn second.
- **The hands on the straps.** Thumbs wrap under the bar where they stuck up beside it, the bar is slimmer and shorter so a fist closes round it, and the wrist runs straight up into it. (This one also shows in the classic ride.)
- **The comlink.** The set on his wrist is about half the size. His forearm comes up higher across his chest, the other hand comes over, one finger presses the amber button, and the three green lights go out: he is shutting it off. His rifle is slung out of frame for this one.
- **A rifle inspection replaces the power cell.** He brings his DC-15S up in both hands to just under his visor, rolls it one way to look down its flank, rolls it back the other way, and lowers it to the ready, his head following each side. The cell and its blue charge light are gone.
- **Life in the bay.** One clone (the sixth, when there are six or more) lets go of his strap and stands with both hands on his rifle, muzzle at the roof; when the lamp goes green he brings it down to the ready. The officer looks along his men, the man beside him leans to look out of the door, and at green every helmet turns to it.
- **The last shot is one take.** The look inside the bay from behind now comes first. Then the camera sits close on the men at the starboard door, the lamp goes green, and without a cut it pulls straight back out of the door until the whole gunship is in frame, and she banks and dives away into the cloud. The ride is about 26.6 seconds (the close-ups hold longer so the moves have room).
- **The landing: nobody walks on air.** Each clone drops to a crouch on the sill and goes, falls under real gravity, and takes the landing on bent knees before he runs. Three ways out, by the order they go:
  - a running leap, one knee up, landing about two metres out;
  - a drop straight off the sill on both feet;
  - one man (the second out, and the eighth) takes the grab handle on the forward door post in his left hand, rifle in his right, and lowers himself off.
  They get up to pace over the first few steps where they used to be at full speed the instant they touched down. Boots thump on landing.
- **Any detachment takes these places.** The scenes are cast from whoever you bring, most senior first: the commanding officer stands where Soi stands in the opening and has the helmet close-up, and the others fill in behind him (the comlink is the fourth clone's, the rifle inspection the fifth's, the hand on the strap the second's). With fewer clones the close-ups share out among who is there; a lone clone gets all four. Tested with 1, 3, 6 and 8.
- New sounds, made the same way as the others and still not listened to by me: the comlink shutting off (`comlink_off`), boots landing (`boots_land`). The four beeps and the cell (`wrist_beeps`, `cell_load`) are removed.
- The classic ride (Dev menu > CUTSCENES) is as it was, apart from the better grip on the straps.
- Under the hood, for later scenes: a pose can be laid over whatever clip a clone is playing (that is the jump), a hand can be put on a point in the world while a clip plays (the door handle), a fist or a single fingertip can be sent to a point (the button), and a rifle can be rolled in the hands.

## v0.47 (Dec 21): Lock and load, and the clones jump out onto the map
Casper: "keep the current LAAT scene as a backup in case we need to revert to it, its perfect as is but I just want to see if we can make it any better. Can we, after the first shot of the LAAT coming into frame, get a shot of the clones 'locking and loading' before it shows them in the LAAT [...] And then when landing, when the LAAT 'drops' them off on the map, can we get something animated there [...] the clones hopping out of the LAAT, rifles ready and running forward to cover". He sent two clips to go by: the ARC troopers gearing up in the 2003 Clone Wars, and the landing on Umbara.
- **Lock and load.** After the gunship comes out of the cloud, and before the look in at the men on their straps, there are four quick close-ups of your own clones getting ready:
  - a helmet comes up from his kit and round to the light;
  - a forearm comes up across a chest and the four green lights of a wrist comlink come on one by one;
  - a power cell is slapped into a rifle, its charge light wakes blue, and the rifle comes up across his chest;
  - a hand closes on a strap, which is where the next shot finds them all.
  These four are lit harder than the rest of the ride (real sunlight through the doors, the roof's shadow over the bay) so the little lights carry. They take 4.7 seconds, so the ride is about 23 seconds now. Each has its sound: a click, four beeps, the cell going home. A click or a key still skips the ride.
- **The landing on the map.** A battle on open ground now opens on the gunship herself. She comes down beside your edge of the field, flares, and hovers just off the ground in her own dust with the bay lamp green. The detachment jumps out of her door one after another, the ones with the furthest to go first, and runs to its tiles with rifles up, round whatever cover stands in the way, then drops to a knee facing the enemy. She lifts and climbs away. The camera watches her come down from off her nose, cuts to low on the ground in front of her door as they jump and run past it, then lifts to where the battle is played from.
  - It runs 5.5 to 7.5 seconds depending on how many clones land, with black bars and no panels until they are down. A click or a key skips it: everyone is at his tile at once.
  - The ground she hovers over is levelled, and nothing is built or grown on it (rocks, trees, fort buildings, Kamino's tanks, the snow cliffs).
  - Battles indoors (a ship's deck, a corridor) are as they were.
- **The old ride is kept as a backup.** Dev menu > CUTSCENES > "Gunship ride: new / classic" switches to the v0.46.3 ride and the old fly-over, which are untouched, and back (F10 opens the dev menu; this one button works any time, on the title screen and in the opening too). The game remembers the pick. To change what plays when nobody has picked, it is one word in the code (`CineLaat.DEFAULT_STYLE`).
- Under the hood: clones can be posed by a cutscene frame by frame now (a hand that reaches for a point, a rifle pointed where the shot wants it), which is what the close-ups are made of. Later scenes can use it.

## v0.46.3 (Dec 21): Fleets arrive together, lone ships get their own scene
Casper: "Remove the two front lights, make it so any ship you bring in your fleet move will be in the opening cutscene and any ships you bring on their own just have their own cutscene".
- **The Venator's two bow lights are gone.** The rest of her lights are as they were.
- **A battle's opening cutscene shows the whole fleet that came together.** Every ship of the fleet move is in it, where it used to stop at three. The lead drops out of hyperspace first and the rest follow one after another: the other big ships in a staggered line running back off her starboard quarter, the frigates and fighter wings close in round her. The more capital ships there are, the higher and further back the camera sits, so a fleet of eight is all in the frame. The shot runs a little longer for a bigger fleet.
- **A ship that came on her own gets a cutscene of her own.** She drops out of hyperspace alone, under her own name ("Frigate Kestrel: joining the battle over Cato Neimoidia"). This covers:
  - a ship that jumps into a battle that is already running. If you are watching the battle, her scene plays over the map there and then (the fight goes on under it). If you aren't, it plays the next time you take command.
  - a ship that was waiting at the world separately when your fleet started the siege. Her scene follows the fleet's opening.
- **A second fleet that jumps in together gets one scene for all of its ships,** under the fleet's name.
- Ships on station over one of your own worlds when the enemy arrives count as one group: they hold that sky together.
- How the game knows: ships that share a fleet and arrive in the same move are one group. Each group's scene plays once. A click skips whatever is playing.
- The engines shot at the end of the opening shows up to eight of your ships, with the other capital ships out ahead on the flanks.
- The titles moved into the black bar at the bottom of the picture. With a whole fleet in the frame there was no quiet corner left for them.

## v0.46.2 (Dec 21): Softer, slower running lights
Casper on the Venator's lights: "Less intense and slower".
- **The lights are about half as bright and a third smaller,** and the white ones no longer flare.
- **They pulse slowly now.** The white lights swell up and fade over a second and a half, once every 3.6 seconds, where they used to flash twice every 2.2. The red beacons take 3.2 seconds a turn (it was 1.7), and the ripple down the hull edges comes every 5 seconds (it was 2.6).
- When she drops out of hyperspace the lights glow up one after another over a second and a half, without the spark.

## v0.46.1 (Dec 21): Running lights and a slower gunship ride
Casper on v0.46: "Can we add some lights blinking on the venator after it enters and is floating like how helldivers has it, and can we make the shots slower or hold longer, in the LAAT".
- **The Venator carries running lights.** Once she has dropped out of hyperspace they switch on from the bow aft, each catching with a spark, and then blink for as long as she is on screen:
  - white strobes at the bow, the widest point of the hull, the wing tips and the stern, flashing twice;
  - red beacons pulsing slowly on both bridge towers, down the flight deck and under the keel;
  - a green light on the starboard wing and a red one to port;
  - a row of small warm lights down each edge of the hull, rippling from the bow aft.
- The lights are part of the ship, so she has them in every scene: the space battle intro, the *Steadfast*'s arrival, the fleet over Anaxes. The Mixoo-1 has a smaller set of her own. The *Bastion*'s stutter and go out as she breaks up.
- A light never shrinks to nothing: from far off it stays a few pixels across, so a fleet in the distance still twinkles.
- **The space intro holds on the arrival longer** (6.8 seconds, up from 5.4) so the lights have time to come up. The whole intro is now about 16 seconds.
- **The gunship ride runs slower: about 19 seconds, up from 11.**
  - The shot through the open door lasts 5.6 seconds (it was 2.6). The camera drifts at less than half its old pace and then holds on the men.
  - The shot from the back of the bay lasts 6 seconds (it was 3). It pushes in more gently, stops further back and holds before the lamp goes green.
  - She takes a little longer coming out of the cloud and going back into it.
  - The men look round now and then while they ride.
  - A click or any key still skips it.

## v0.46 (Dec 21): Cutscenes and the gunship ride
Casper: "Lets make the opening cutscenes a lot better, lets keep the placeholder models for the admirals, lets make the characters get body up shots instead of their full model on display, and ideally show some scenes of Mixoo flying toward anaxes ... and when we're going to the space battle I want a scene of the venator pulling up ... I want these scenes to be reused for later in space battles so lets make them look good." And: "a loading cutscene of whenever there is a ground battle of it fading to white clouds, and then the LAAT flies out of the clouds with the detachment we are bringing along in the LAAT, and then the LAAT fades back into the clouds once we finish loading ... and then the battle starts". On the gunship: "Clones are just hanging in the LAAT with one sitting down."
- **Ground battles open with a gunship ride.** The screen fades to white cloud and the LAAT flies out of it carrying the detachment you are really landing: up to eight clones in their own armour and paint, officers first. They hang on the bay's straps with their rifles down at their sides, and the third man sits on the door sill with his legs over the side. The ride is about eleven seconds in four camera set-ups: out of the cloud, alongside the open door, from the back of the bay, then the bay lamp goes green and she banks away into the cloud.
  - The battle is built behind the white, and the white clears onto the field.
  - A caption shows the world and how many are aboard. Any key or click skips the ride.
  - It plays before the outpost drop in the opening, before every ground battle you fight yourself and before a dev-menu test battle. Boarding actions don't get one: there is no sky on a ship's deck.
- **Space battles open with a cutscene of your real fleet.** The first time you take command of a battle, your biggest ship drops out of hyperspace and pulls up over the world, a second ship (the Mixoo-1 when she is there) flies close past the camera, and the last shot sits behind the engines or follows a ship in. It lasts about fourteen seconds with hard cuts between the shots, cinema bars, the battle's name and your ships' names. A click skips it.
  - Everything in it comes from the battle: your ships and fighter wings, the enemy line in the distance, the world's own globe and that battle's sky. It plays once per battle.
- **Story scenes show the characters from the waist up.** A character the game has a model for now stands in the scene as his live 3D model, cut at the belt, breathing and shifting his weight: Minks, Rook, Hunker, Soi, Cider, Chime and the rest wear their 77th paint. Commodore Tallis wears the High Command navy armour. Admiral Jorgensen and the droids keep their drawn placeholders, as Casper asked. Pictures in `assets/vn/characters/` are cut at the waist too.
- **Story scenes can run a 3D shot as the background.** The new `[cine]` command plays one behind the dialogue (add `wait` to hold the story until the shot has made its move). The opening uses seven:
  - `ambush`: your corvette drops out of hyperspace into a waiting Separatist line and starts to burn.
  - `orbit`: the *Bastion* at rest over a world, with her fighters.
  - `wreck`: the *Bastion* breaks up astern while the Mixoo-1 runs clear.
  - `approach`: the Mixoo-1 runs in on Anaxes with the blockade ahead.
  - `descent`: she comes down through the cloud tops in daylight.
  - `arrival`: the *Steadfast* drops out of hyperspace and pulls up over Anaxes (Chime's call).
  - `orbit ships=fleet`: your real ships over Anaxes once the sky is yours.
- **A background with no picture gets a mood backdrop** in place of the flat card with its file name: a soft light in a colour that fits the place (red for the raid, cold blue for the lab, warm for the canyon).
- **The opening's scripts use the cast's 77th names:** Soi, Cider, Marker and Bell for Tessek, Pike, Sully and Torque, in the four `story/fifth` scripts and on the name plates. The line "Navy blue armour." now reads "White armour, marked in faded gold." Nothing else in the writing changed: the rest is Casper's to write.
- **Three new sounds,** made with a small Python synth (`tools/cine_sfx.py`): the wind in the gunship's open bay, a ship dropping out of hyperspace and a cruiser passing close.
- MOTION off shows each 3D shot as a still picture.
- For modders: the shots are built in `scripts/cine/`. `CineShots.make(name, opts)` returns any of them, `CineShots.battle_intro(battle)` picks the three for a battle, and each shot takes ship kinds, a planet and a sky, so the same scenes work for any fleet.

## v0.45.3 (Dec 20): Screens off Casper's pictures
Casper sent reference pictures of "holograms, glass, schematic, visor, screens, panels, targetting panels" from the Clone Wars and the films, in place of the starwarsui.com pages the build sandbox couldn't open.
- **The tactical walls are glass now.** Like the Clone Wars' war room panes, they're see-through with a glowing edge, cyan grid lines, sweeping arcs with ticks and red status blocks that blink. One shows the turning globe, the other the Venator schematic.
- **A Venator hologram** turns slowly over a projector on a pedestal by the Venator pane. It's Clone Wars blue, with a bright rim, crawling scanlines, a band rolling through it and a flicker now and then, and a beam rises off the emitter under it.
- **The holotable glows** pale blue under the map, with slow ripples and a beam rising to the map. You only see this on foot: from the table view it would wash out the map.
- **The crew bank shows two recon feeds in visor frames:** rounded corners, notches cutting in at the sides, a tick ladder, a drifting target box and readouts. Two small tube monitors sit on the desk below them: a green radar sweep and a red tube with a yellow wireframe droid tri-fighter turning on it.
- **The short bank by Rook runs a targeting computer:** an orange wireframe trench running at you, red aim lines closing in to a lock, and a range counter. A small monitor beside it shows a pink bar graph.
- **The consoles have rows of round red, pink and white buttons** and small white keys, like the Clone Wars' consoles.
- **The corridor has light panels** between its ribs: rows of small white windows with the odd amber or red one, some blinking.

## v0.45.2 (Dec 20): The 77th's named clones in the bunk room
Casper: "Can we replace the unassigned troopers in the room with the rest of the named from the 77th (aside from those who come in later like halves, but when they do come in they will appear here)".
- **The bunk room holds the 77th's named clones now,** each in his own spot and in his own paint from the 77th threads:
  - Marshal Commander Uro stands by the card table.
  - Lt Looker leans on the wall by the door.
  - Cpl Starrs and Pte Plasma sit on the bunks along the far wall.
  - Cpl Finch stands by the lockers.
  - Pte Crowe sits on a back bunk.
- **Halves and Dumpling move in when they arrive.** They come with the Venator Steadfast: Halves sits on the other back bunk with Dumpling beside him. If one of them falls, his spot stays empty.
- Look at one and his tag shows his rank, name and job. E or a click gets you a line from him. For Halves and Dumpling it also opens their record in the Armoury, where they still go by Vulpes and Husk.
- Your other clones no longer rest in the bunk room.

## v0.45.1 (Dec 20): A bunk room behind the side door, real guns on the rack
Casper on v0.45: "So far so good, a couple changes". He asked for the view to glide in when you use the holotable, a slightly shorter you, real DC-15s on the rack, terminals out of the wall, no edges on the space outside, screens in the style of starwarsui.com, and "that panel next to the door you came in open, and there be a corridor with a closed door at the end and a room to the right ... bunk beds ... this is where we can find some of the extra clones."
- **The glide into the holotable works now.** It worked out the table view before it started, so the camera jumped straight to the map. Now it glides from your eyes into the map view, like STEP BACK does. It runs on its own clock, so a slow frame can't skip it.
- **You're a little shorter:** your eyes are at 1.57 m, just under a clone's visor (about 1.6 m). They were at 1.66 m.
- **A side door beside the blast door.** It's at the blast door end of the supply wall: there was no room on the door wall itself. It slides open as you walk up and shuts behind you. It leads to:
  - **a corridor** with ribbed walls, pipes and ceiling lights, ending at a sealed dark-metal door under a red lamp;
  - **a bunk room** off the corridor's right side: four two-high bunks, lockers, and a small table with stools and a card game (the Genesis kitchen kit).
- **Your other clones rest in the bunk room.** Up to six of them: clones from your armies, not the story crew, with the ones at home first. Wounded ones sit on the bunks. Look at one and his tag shows his rank, name and class. Press E or click, and he says a line and his record opens in the Armoury.
- **The weapons rack holds the real guns** from Casper's Republic weapons pack: three DC-15A rifles, two DC-15S carbines, four DC-17 pistols and the Z-6 rotary cannon, under a cool white light.
- **The standing terminals no longer clip into the corner pillars.** The console banks are a little shorter to make room.
- **Space outside the window is a full starfield dome**, so you can't find its edges from the side of the window. The table view keeps the old star screen.
- **New screens in the Clone Wars style** (Casper pointed at starwarsui.com): Aurebesh-style text that rolls on, a scope trace and a bar graph in thin frames, a title bar with a blinking light, and range rings, corner brackets and readouts round the globe. One tactical wall shows a Venator schematic with a scan running down its hull.
- The holo-map draws over everything, so it is hidden while you're in the corridor or the bunk room. Otherwise it showed through the walls as a line.
- Cider stands a little further from the side door, and the barrels moved in front of the crate stack.

## v0.45 (Dec 20): Walk the war room in first person
Casper: "expand the hub a little, make it a bit bigger and better, keep the dark theme we have with the holotable being the main focus. Big task, I want you to be able to roam around in first person ... press e or click while looking at the other guys to talk to them, (btw replace them with their new models) no jumping or crouching, just wasd controls". Then: "no dot in the middle of the screen" and "Right click to free or lock in the mouse to click the buttons".
- **You walk the war room on foot.** You start by the blast door at the back, with no body of your own and no crosshair. WASD (or the arrows) walks, the mouse looks, footsteps sound on the deck. No jumping or crouching. Walls, consoles, crates, the table and the crew block you.
- **E or left click uses what you look at.** Look at the holotable and a prompt reads "USE THE HOLOTABLE": you glide into the map view with the full HUD, as before. Look at one of the crew and their name tag shows "E or click to talk", which opens their talk.
- **Right click frees the mouse** to click the top bar buttons (ARMY, STORY, RESEARCH...), and right click again locks it to walk. Menus and story scenes free it on their own.
- **Back from the table:** the new "STEP BACK" button at the bottom left (or Esc) puts you back on your feet beside the table. GALAXY, FOCUS and anything that flies the map somewhere take you to the table first.
- **A bigger room** (8.4 m across the walls instead of 6.2, and a metre taller), still dark, with the holotable on a raised dais in the middle:
  - the viewport window and its planet, now bigger;
  - a blast door at the back (the sci-fi kit's door frame) with hazard-striped leaves and a lit path of blue strips and orange chevrons up to the dais;
  - a tactical display wall with a sweeping globe, a computer bank, a supply corner (the kit's crates, a chest and barrels, under a warm lamp) and a lit weapons rack with lockers;
  - deck plates on the floor, glowing seams running out from the dais, pillars at the corners, ceiling beams with lamps over a projector collar. The beams hide when you're at the table, so they never hang between you and the map.
- **The hub crew wear their 77th Expeditionary Fleet looks**, with Casper's new names on their tags: Corporal Soi (was Tessek), Lance Corporal Cider (was Pike, still the medic with his visor frame), Private Marker (was Sully) and Private Bell (was Torque). Minks, Rook, Hunker, Vale and Chime keep their names in their own 77th paint. They stand around the room: Minks by the table, Chime leaning on it, Vale and Bell at the consoles, Cider and Marker by the supply crates, Hunker at the window, Rook leaning on the wall by the rack, Soi by the bank.
- The radio transmissions play while you walk the room too, not only when zoomed in at the table.
- The 77th is a regiment in the Armoury (kits, the 77th gold and blue-grey paint, medic and ARC paints). Old saves keep the story cast's ids, so their talks and stories carry on.

## v0.44.1 (Dec 19): Compounds that aren't boxes
Casper on v0.44: "it looks pretty good its kind of just a square though so if you could add some complexity of shapes to it, it'd look better." He also said to keep the Fort Sunfire pack ("I think its a model made by someone based off art").
- **Four new compound plans with their own outlines** (the field still picks one at random and flips it):
  - **Barracks:** a U, two wings around an open yard on one side.
  - **Relay:** an L, the vault tucked in the corner beside the terminal.
  - **Strongroom:** a long hall with the vault sticking out of it as its own little block.
  - **Signal station:** stepped, with a side door into the upper room.
- **Every compound wall has shape now** (the four old plans too):
  - chunky pillars with capped tops and amber lamps at the corners and beside every door;
  - a footing and a capping lip along each wall, and raised panels along the tops of the tall walls;
  - buttresses, vents and pipes on the outside faces;
  - the walls around a vault rise higher, as a strongroom.
- **Panelled floors** inside every room and doorway, so you can read the building's outline from above.
- **Canopies** over the doors that face away from the camera.
- The walls on the camera side are still cut low (XCOM cutaway), and now the corners beside them are too, so odd outlines don't leave tall posts in your way.
- The ground under a compound is levelled, like the fort buildings around the field.
- All the new wall pieces are merged into a few meshes, so the extra detail costs almost nothing to draw.

## v0.44 (Dec 19): Sketchfab props on the battle maps
Casper sent five Sketchfab packs with their credits: "Sci Fi Science Lab", "Star Wars Genesis - kitchen_assets_kit", "Pylonne Star-Wars Moss", "Star Wars Outlaws Fort Sunfire (Ext) Assets" and "Star Wars - DF.9 Turret Battle of Hoth".
- **The droid gun turret is a real model now:** the DF.9 from Hoth, its column on the tile, its head kicking back when it fires. The red lamp on its head still turns blue when a Signaller takes it over, and goes dark when it's destroyed.
- **Compound doors and terminals:** the science lab's sliding door sits in every compound doorway (its two leaves slide into the wall; a vault door's leaves are rust red, with the same amber, green and red lamp over it). Terminals and the outpost's computer core are the lab's console, with a small holo screen over it that goes dark once used.
- **Compound walls wear Fort Sunfire's panels**, in each world's colours, and a **comms mast** (the Moss pylon's tower) rises from the far corner of every compound, so you can spot it from anywhere.
- **Barricades and fences by the compounds:** cover within three tiles of a compound is the fort's barricades, low walls and fence panels instead of rocks. Crates inside a compound are crates.
- **A droid base around the field:** on the outdoor worlds, two to four of the fort's buildings (bunker, gatehouse, guardhouse, blockhouse, hut, cabin, octagon tower, landing pad, fence pen, gate) stand beyond the far edge and the far sides, on ground levelled for them. Never on the camera side. The Anaxes outpost always has the comms mast on its landing ring on the skyline; other worlds sometimes do.
- **Kamino:** glowing cloning tanks around the field and as full cover, and the lab's consoles as half cover.
- **City worlds (Coruscant, Corellia, Kuat...):** cafe booths, benches, cookers and a table with its bench from the Genesis kitchen kit as half cover, among the crates.
- Fort Sunfire came with no colours (its colour texture is black), so it wears our own paint: grey panels, dark seams and grime worked out from its own panel normal map, tinted per world. The pack was 2.2 million triangles; the 25 pieces we use are about 100k.
- Credits: README and `assets/env/README.md`.

## v0.43.1 (Dec 19): City floors, Felucia mud, roots in the grass
Casper sent more Poly Haven textures (and a 7z of land textures) for my two asks: "1. heres some assets. 2. Yeah do that".
- **Kamino** (and Carida) stands on rain-soaked concrete platforms: pale dirty concrete with grey patches, slab walls on the far ground. It's darker and glossier than dry concrete (a new "wet" setting).
- **Coruscant** (and Corellia, Kuat, Nar Shaddaa, Cato Neimoidia, Etti IV) is cracked asphalt with patches of dark hangar concrete, worn concrete further out.
- **Felucia** (and Onderon, Naboo, Rodia, Nal Hutta) gets **mud**: farm soil patches between the grass and stones, where the grass ground patches were.
- **Umbara, Dathomir and Raxus:** the hills are dark rock now.
- **Pine roots in the grass:** the scanned root clumps on Kashyyyk (and Alderaan, Chandrila, Dantooine, Ylesia, Serenno) used to sit on a black disc of forest soil, which read as a dark blob on the new grass. The soil is cut out of the scan now (`assets/env/plants/pine_roots_*_cut.png`, the roots lightened to bark brown), so only the roots and twigs lie on whatever ground is under them. Same at the foot of the big fir trees.
- Ship decks keep their deck plating.
- Credits: the new sets are Poly Haven too (CC0), listed in the README and `assets/ground/README.md`.

## v0.43 (Dec 19): Real ground under your boots
Casper sent eight ground textures from Poly Haven ("Heres also some land/terrain textures to use", "All from that polyhaven site so just credit the site").
- **Every outdoor battle stands on real photo ground now**, in place of the painted colours with a noise "grit" on top. Each world mixes three of the textures:
  - a **base** for the battlefield,
  - **patches** of a second texture blended in by a slow noise, so the ground doesn't read as one repeating tile,
  - a **rocky layer** that takes over on steep ground and out on the hills.
  The layers meet by each texture's height map: stones in the rock layer poke through the sand first, instead of a soft fade.
- Which world gets what:
  - **Geonosis, Anaxes, Tatooine, Florrum, Mustafar:** gravelly sand with dense sand patches, rock slabs on the hills.
  - **The Anaxes outpost (the opening fight):** the same sand in its own colours.
  - **Ryloth, Lothal, Toydaria, Saleucami:** dense sand with gravel patches.
  - **Utapau, Brentaal, Ord Mantell, Mandalore, Bothawui:** paler dense sand and gravel.
  - **Kashyyyk, Alderaan, Chandrila, Dantooine, Ylesia, Serenno:** grass ground with patches of grass and stones, mossy rock slabs on the hills.
  - **Felucia, Onderon, Naboo, Rodia, Nal Hutta:** grass and stones with grass ground patches.
  - **Christophsis:** the rock slabs in slate blue, like crystal paving.
  - **Umbara, Dathomir:** gravel and rock in dark violet.
  - **Mygeeto, Ilum, Muunilinst:** snow, with patches of churned snow with tread ruts (laid at an angle, so they don't follow the grid), and the aerial snow field (snow over scrub and rock) on the hills.
  - Ship decks, Kamino and Coruscant keep their metal floors.
- Textures are drawn bigger than life (6 to 8 metres a tile, the snow field 24) so the gravel and grass still read from the battle camera. The photos are darkened to suit the battle lighting, which was set for the old painted colours.
- Credits: Poly Haven, CC0 (README and `assets/ground/README.md`).

## v0.42.3 (Dec 19): Ability icons in the hub's style
Casper: "Looks good, now lets redo the icons in that bar to have a more stylized look to match the UI we currently have in the hub".
- **New icons for the bar**, drawn the same way as the top bar's credits, supplies, timer and pause icons: flat shapes, thick even strokes, chamfered corners, in the game's orange, blue and gold.
  - Shoot is a blue octagon sight with orange ticks.
  - Overwatch is a blue eye with an orange pupil.
  - Interact is an orange gauntlet pressing a key.
  - The utilities: a thermal detonator with its blue band and gold cap, a medkit case, Mark Target's corner brackets, a sidearm, Rally's rank chevrons, a stun bolt, a riot shield, Sprint's double chevrons, the LAAT run, Force push waves.
  - Jedi get a lightsaber in place of the crosshair.
- **States:** a ready ability is in full colour. A picked one sits on a dark plate with a gold frame and glow (the old bright fill washed the colours out). One you can't use right now turns grey and faded. Under the mouse the plate stays dark with the orange frame.
- The icons are PNGs in `assets/ui/icons/battle`, drawn by `tools/battle_icons.py`, so a tweak is one line and a re-run.
- **The name tag** no longer cuts off. A status (on overwatch, marked, stunned, shield up) takes the rank line in green, and a long rank and class pair uses the short rank (CPL · Military Police).

## v0.42.2 (Dec 19): A chunkier bar that moves
Casper: "Lets make it more chunky and fit in with the UI we currently have, lets also add some animations to the menus for each time you select an option. The base bar at the bottom should still be thinner, I think around half height should be good, and the larger menu shrunk by about 20%".
- **In the game's own style.** The bar and the box now use the same chamfered navy plates, blue frames and Oswald lettering as the rest of the game. The ability icons are the game's buttons (blue frame and a lip underneath), and the one you pick turns into the orange "hot" button. The box above has an orange frame with a soft glow, and FIRE / SET / THROW are orange buttons that glow.
- **Sizes.** The bar is a bit under half the height of the v0.42 bar (a two-line tag with the name, actions, rank, class and health, then four 42-pixel icons). The box is about a fifth narrower than in v0.42.1, with bigger HIT / DAMAGE / CRIT numbers in it.
- **Animations:**
  - Picking an action makes the box pop up out of the bar with a little overshoot. Switching to another action or pointing at an icon makes a softer pop.
  - The icon you press squashes and springs back. When you cancel, the icon you left gives a small hop.
  - Swapping targets (◀ ▶, Tab or a click) makes HIT, DAMAGE and CRIT punch in big and bright, then settle. The new target's chip hops.
  - The chips fade in one after another when a list of droids first appears.
  - Interact choices drop in one after another.
  - The Interact icon pulses while there is something in reach that you can use.
  - Switching clones fades in the new name with a bounce.
- With six or more droids in sight the target chips wrap onto a second row (they used to run off the screen).
- The picked target chip is a dark plate with an orange frame and gold text, so it reads over bright sand.

## v0.42.1 (Dec 18): A slim XCOM bar
Casper: "No need for any of these buttons to be this big... its a smaller bar that goes across and when you select an action itll bring up a slightly bigger box like the one above, connected to the smaller bar" (with an XCOM 2 screenshot).
- **The bar is a thin strip now**: the clone's name, rank and class, health and action pips in a small tag, then his abilities as small icons with their key number under each (1 Shoot, 2 Overwatch, 3 Interact, 4 utility).
- **Picking an action opens a box sitting on the bar**, laid out like XCOM's: the action between chevrons (» FIRE DC-15S «), the target, then **HIT** on the left, **DAMAGE** in the middle and **CRIT** on the right, with FIRE at the end. The side panels list what went into the hit chance (aim, range, cover) and into the damage and crit (weapon, crit damage, flanked). ◀ ▶ swap targets.
- The same box serves **Overwatch** (cone, range, reaction aim, SET), the **utilities** (a detonator shows its damage, edge damage, how many are left and how many are caught in the blast; the medkit his HP), and **Interact** (its choices sit inside the box, two to a row).
- **Pointing at an icon previews it** in the box (what it does, and why it's greyed out), in place of the old tooltips.
- The droids you can target are small chips above the box.

## v0.42 (Dec 18): XCOM ground combat
Casper: "the percentage to hit is kinda bullshit ill be at point blank with 30%", and he asked for XCOM's extended move, an action bar (Shoot, Overwatch, Interact, a class utility) and cone overwatch, "fully fleshed out". His answers to my questions are in brackets.
- **Fair odds.** The old 30% came from a low base aim, a flat -2 a tile and a wall on the far side of a droid counting as full cover. Now clones aim 70, B1s 45, B2s 50, the droid gun turret 55. Range is a table per weapon: a rifle gets +30 next to him, about +12 at five tiles, nothing at nine; a sniper rifle is worst up close and best at long range; a sidearm is great close and falls off fast. Cover only counts on the side you shoot from (half -20, full -40), and only half that when you're right on top of him. A droid with no cover toward you is **flanked** (or in the open): +40 crit chance. A crit does +2 damage. Point blank in the open is 100%; point blank against a droid hugging a wall is about 80%.
- **Blue and yellow moves.** Blue tiles are one action, yellow tiles a **dash** that uses both. The path is drawn as a line, and the tile you point at shows **cover shields** (solid = full cover, half-filled = half cover) on the sides that would protect you. Your first clone is already selected when your turn starts.
- **The action bar** along the bottom: the selected clone's card (rank, class, health, actions, status) and four buttons, **1 Shoot, 2 Overwatch, 3 Interact, 4 his utility**. Clicking a droid lines up the shot (it doesn't fire): a **shot strip** shows the odds, the crit chance, FLANKED, and every modifier that went into it. Click the droid again or FIRE to shoot; ◀ ▶, Tab or a click on another droid swaps targets, right-click or Esc cancels. The droids he can hit sit in a row above the bar with their odds (◆ = flanked). The big % also floats over the target.
- **Cone overwatch.** Point the cone and click (80 degrees for rifles, 40 for snipers, out to his range). The clone crouches over his rifle and the first droid that moves inside it draws a shot at -15, no crits. Droid officers, B2s and turrets do the same [Casper: yes] with **red cones** you can see, and they try to walk around yours. A move that crosses a cone pauses for the shot, then carries on if he's still standing.
- **Interact** lights up when there's something in reach: force an automatic door open so it stays open, let it close again, **slice a locked door (Signallers only)**, open a supply locker, cut a captured clone loose, use a terminal, and on a boarding deck the security console, the helm and the strongboxes (they used to trigger when you stepped on them).
- **Droid compounds** on three fields in four: small buildings with walls, automatic doors and a terminal. **Terminals give a choice** [Casper: "you can get a choice on somethings"]: download intel (+25% on the nearest Separatist world), hold every door open, lock every door, shut their turret down, or (Signallers only) turn the turret on the droids. Some compounds have a **locked vault** with a supply locker (credits, supplies, sometimes a spare utility) or a **captured clone** who fights with you once he's cut loose. In a no-tracker campaign he joins the squad (wounded); in a tracker campaign he's flown home to Kamino for a 120 credit bounty. Half the compounds have a **droid gun turret** [Casper: yes]: it never moves, goes on overwatch, and doesn't count toward winning.
- **Class utilities** [Casper: the grenade goes to infantry]: infantry and ARC/commandos a thermal detonator (3x3 blast, wrecks crates), ordnance two bigger charges, medics a medkit (3 uses; replaces the old Heal button), spotters Mark Target (+15 aim and crit for every clone against it), snipers a sidearm (doesn't end the turn), Signallers Rally (one more action for a clone), MPs a stun shot, riot troopers Shield Up, recon/ARF/BARC a free Sprint, pilots a LAAT strafing run along a row, Jedi a Force push.
- **The Anaxes outpost** teaches it all. Pte Chime is the squad's **Signaller** [Casper: yes]: the outpost's storeroom in the south-east corner is locked and only he can slice it (spare kit inside), and the outpost computer is now a terminal you pull the core from. The tips walk through moving, shooting, overwatch, Interact and utilities.
- **Dev menu test battles** can add a Signaller and force a compound with its turret. The help library's Ground battles page is rewritten for all of this.
- Fog of war and ammo were left out on purpose [Casper: not this round, and no ammo].

## v0.41 (Dec 18): The story scenes move
Casper asked for "some animations going" in the opening scenes, and picked **motion effects**: the characters stay still pictures and the scene moves around them.
- **Sprites slide in and out** from their side of the screen (one in the middle rises into place), change expression with a cross-fade, and whoever is speaking steps forward a touch while the others dim. Everyone breathes very slightly, so a scene never freezes solid.
- **Backgrounds cross-fade** into each other and drift slowly in and out over a minute or so (ready for the real pictures when they come).
- **New story commands** (all listed in `scripts/vn/story.gd`): `[shake]` screen shake, `[flash]` a coloured flash, `[fade out]` / `[fade in]` through black, `[wait]` a beat with no words, `[zoom]` a slow camera push towards a side, `[tint]` a colour wash, `[alarm]` a slow red pulse, `[fx]` particles (stars, debris, dust, embers, sparks and blaster bolts), `[sfx]` a sound, `[move]` a sprite to another mark and `[bump]` a hop for a shout. `[show]`, `[hide]` and `[bg]` take an optional word for how (slide side, fade, cut).
- **The 5th Fleet scenes use them.** The opening: dust in the dark, the raid in an orange flash with sparks and an alarm, the shot that kills Krell, a cold blue lab, the breach with blaster bolts flying, a slow push on Admiral Jorgensen's smile, the reactor alarm, the *Bastion* breaking up in a white flash and drifting debris, a slow fade into the medbay, a push in on Minks as he counts the dead, Hunker's canyon landing shaking the screen. Chime's call has radio static and a blue holo tint, and the tower burns out in sparks; the *Steadfast* arrives out of a fade; the gun platform burns over Anaxes. Victory and defeat got a touch too.
- **MOTION: ON/OFF** button next to Skip, remembered between games, for anyone the shaking bothers (it keeps fades and a gentler flash).

## v0.40.2 (Dec 18): Pike's carbine in his hands
- **Pte Pike's DC-15S sat inside his forearm** in the hub (Casper's screenshot). The carbine's grip was put at his wrist, so the whole gun sat about 6 cm too far back. Now the grip sits in the middle of his closed right hand, the barrel runs into his left hand round the shroud, and the gun rolls to match his knuckles. Checked on renders from four sides: no part of the carbine is inside either forearm any more (before: 136 to 232 points of it were).
- Clones in ground battles hold it the same way (grip in the fist), so it sits better in their hands too.

## v0.40.1 (Dec 18): Kit fixes, a real DC-15S and a five minute first space battle
Casper's notes after playing v0.40.
- **Cmdr Minks** lost his pauldron and the commander's chest rank plate, **Cpl Tessek** his pistol holsters, and **Husk** is "just a regular trooper": plain armour, plain infantry (he was a sniper). **Pte Chime** wears the Gree back gear with its aerial, "since hes a signaller". Their story sprites were re-rendered to match.
- **Pte Pike holds a real DC-15S** in the hub (Casper: "hes holding air right now"). The carbine is Casper's model, and every clone in a ground battle carries it too, in place of the old grey box.
- **The first space battle takes about five minutes** (4 minutes 8 seconds when timed with AUTO on). Sgt Hunker opens with Casper's line: "a real fight like this one runs for hours. But for the sake of this explanation, I've got time manipulation powers, so let's move it to 10x normal speed." He says 10x and not 300x because 300x ends the whole fight in about ten seconds, before a single tip can be read. If the battle is still going after four minutes on screen, Hunker adds "a bit more time manipulation" and the clock speeds up to finish it. The battle's clock line shows the speed and the minutes left, and the SPEED button still lets you go faster.
- **The commander no longer fights** (Casper: "the commander should not be participating in the battles"). The "Commander (You)" trooper is gone from the outpost battle and from every squad; you give the orders from the Mixoo-1's holotable, and Minks says so before the outpost ("Pike's orders: nobody with a fresh implant in his head goes near a firefight"). The outpost fight is six clones against six droids to match. Saves made before this lose the commander unit when they load, and an old Husk goes back to plain infantry unless he has earned perks.

## v0.40 (Dec 18): The 5th Fleet campaign
Casper rewrote how the campaign starts and where clones come from: "You are an officer in Republic High Command, your second in command sold you out... you were saved by the 5th fleet led by Admiral Jorgensen... only the Mixoo-1 survives with the story cast, remnants of Dawnbreaker Company." Both campaigns (with and without the tracker) use this story now (his call).
- **A new opening.** Your second, Major Halden Krell, sold you to the Separatists and was shot by them once they had you. They took your memory and put cyberware in your head. Admiral Jorgensen's 5th Fleet broke you out, and then sabotage took his Venator, the *Bastion*, and the Admiral with her. Nine troopers of Dawnbreaker Company got out aboard the Mixoo-1. The first scene tells it; the hub's small talk was rewritten around it, and Cmdr Minks carries the losses (ask him about the Admiral, the regiment, or who you were).
- **First battle: a droid outpost on Anaxes.** The Mixoo-1 limps to Anaxes on fumes, and Anaxes is Separatist ground now. The tutorial is the fight for a walled outpost in the canyons instead of the old ship corridor.
- **The first mission (Anaxes).** After the outpost you get the hub, and a short list in the top left of the holotable walks you through one system at a time, while the war clock waits:
  - **Lt. Rook's intel** from the outpost's computer: the droids only just arrived, and their orbit is thin.
  - **Build** your first building on the outpost's pad.
  - **Pte Chime's one call** on the outpost's comms tower. Commodore Tallis at Corellia sends the Venator *Steadfast*, fuel, 60 supplies and 150 credits, and two days pass.
  - **Two new troopers**, Vulpes and Husk, in plain unassigned white, from the Corellia garrison (in a tracker campaign a detachment of your own clones arrives instead).
  - **Take back the sky:** Sgt Hunker leads a tutorial space battle against a frigate, two vulture wings and a gun platform. **His tips drop in** as you go (camera, selecting, orders and hardpoints, the flight deck, the PRIZES switch, AUTO). Your ships can't drop under 35% hull in this one, and it runs at 10x so it lasts minutes, not hours.
  - **Board the frigate:** she is always left adrift, with a thin crew of about 6 droids, so the first boarding is a fair lesson. You can also let Hunker roll it or strip her.
  - Then a closing scene, Anaxes is yours, and the war starts. You can't leave Anaxes or pause until then, and nothing attacks you.
- **"Recruit a squad" is gone** (Casper). Reinforcements now come two ways:
  - **With your tracker linked:** as before, your real figures ship in through the Docks.
  - **Without it: Kamino.** Once you hold two worlds (or after 12 hours of war) Pte Chime offers to rig a **long-range array** on the Mixoo-1 (150 credits, 30 supplies, 2 hours). After that his holonet office has a **Kamino** page: order 1, 2, 4 or 6 clones at 15 supplies each, ready on Kamino an hour later. **Any ship** that stops at Kamino takes aboard as many as she has room for, as a "Kamino Draft" squad. Each clone gets a **random class** when he comes aboard (mostly infantry, some medics, spotters, snipers and MPs, now and then a signaller, recon, ordnance, riot or pilot) and wears the 5th Fleet's blue.
  - Docks can't be built in a no-tracker campaign, and Chime's requisitions no longer sell a clone squad.
- **"Play without the tracker?"** New campaign with no tracker linked now asks first and lists what's different (Kamino clones, no Docks or sync, same story), with Back, Link tracker and Play without it.
- **The crew's paint comes later** (Casper: "lets not change their armour until after the first mission... they decided to give it a paint over with the resupplies they got to commemorate the 5th fleet"). Vale, Chime and Pike wear plain 5th Fleet armour through the outpost and the first hub visit. The *Steadfast*'s resupply has tins of fleet blue in it, and from then on Vale wears his V, Chime his stripe and Pike his visor frame. Ask each of them (and Minks) about it in small talk. Saves that are already past the opening keep the paint.
- **New sprites for the story scenes:** all nine of the cast in their 5th Fleet kit, Commodore Tallis, Vulpes and Husk, plus painted versions of Vale, Chime and Pike for scenes after the resupply. Backgrounds for the new scenes are still placeholders (see TODO).
- Help pages **The first mission** and **Clones from Kamino**, radio lines for the array and the drafts, and a **FIRST MISSION & KAMINO** section in the dev menu (resupply now, win the sky, end the first mission, crew paint on/off, array online, clones ready).
- Old saves carry on in the war as they were (no first mission is forced on them); a no-tracker save gets the Kamino offer the usual way.

## v0.39.3 (Dec 18): Whose marking is whose
- **Casper reassigned the 5th Fleet markings:** Pte Vale keeps the Roman V on his helmet and gets a **V on his right shoulder** too, Pte Chime wears the **dome stripe**, and the **visor frame** goes to the medic, Pte Pike, over his medic paint.
- **They're theirs alone** (Casper: "these are unique to these guys only"). The markings left the 5th Fleet's shared paint list; the Armoury offers each one only to the clone who wears it.
- **Painted after the first mission** (Casper): the three wear the plain 5th Fleet kit through the opening. When the resupply reaches Anaxes they paint their armour to commemorate the 5th Fleet, and talking to them in the hub tells the story (the campaign rework writes those lines and sets the flag; saves already past the opening keep their paint).

## v0.39.2 (Dec 18): Droid paints, 5th Fleet helmet markings
- **Droids in their own paint.** Casper sent the materials for his Separatist models, so the droids lose their flat stand-in colours. Every B1 and B2 paint in the pack is in (13 for the B1, 5 for the B2), and battles pick one for the world: rust and point-rain droids on Geonosis (other desert worlds like Anaxes keep mostly plain tan, with a few rust ones), snow droids on Mygeeto, Ilum and Muunilinst, marine droids on Kamino and Carida, dark droids on Umbara, Dathomir and Raxus, some AAT-crew green on Felucia and Kashyyyk, and security and pilot droids aboard ships (boarding decks too). B2s get snow on Mygeeto and camo in the jungles, and a quarter of the rest are the rocket kind. Droid sergeants and leaders keep the OOM commander's yellow, now from Casper's sheet. The heavy, OOM-10 and training paints are in for later (a unit can set `droid_look`); the heavy's jetpack has no mesh in the pack, so it isn't used.
- **Personal markings for the 5th Fleet** (Casper: "slight variants to the 5th fleet helmet to give them personality, like how Fives, Jesse, Echo, Rex all had different 501st helmets"). I drew eight; he kept three: a **dome stripe**, a **Roman V** and a **visor frame**. The stripe and the visor frame drop the 5th's forehead lines (his call). They're in the Armoury's paint list for 5th Fleet troopers.
- **Pte Vale wears the Roman V and Pte Chime the visor frame** (Casper's picks).
- The seven helmet camos from v0.39 are gone: Casper meant small personal markings, not camo paint. They're in the v0.39 commit if ever wanted.

## v0.39.1 (Dec 18): B2s guard the bridge
- **Boarding:** the two guards on the bridge of a boarded ship are now B2 super battle droids, using Casper's rigged B2 from v0.39. They were B1s named after commando droids. Same numbers as before (2 more hit points and a little more aim than a B1): they just look the part, and they cover the leader's run for the pods.
- The README's credit for the boarding decks links to ThisisBranden's spaceship modules page.

## v0.39 (Dec 18): Rigged droids, company paints on every helmet, 5th Fleet camo
- **Droids that move like soldiers.** Casper's Separatist models are in: the B1 and the B2 super battle droid, both on the clone skeleton, so they now play his Lite Rifle Pack (idle, aiming, running, and a death where they crumple). B1s carry an E-5 in both hands, the OOM commander is yellow, and the generals' staff are proper B2s. The clips are made for the clone, and a droid's bones can sit differently at rest (the B2's arms do), so tools/bake_anims.gd fits every frame onto each droid's own skeleton. His 12 B1 and 5 B2 variants (commander, Geonosis, snow, marine, pilot, security, AAT crew, heavy, OOM-10, Point Rain, Republic Commando; B2 camo, snow, cannon, rocket) are the same models with different paint. That paint wasn't in the files, so the droids wear a flat tan or gunmetal for now. Drop the textures in as droid_<variant>_<material>.jpg and they show up.
- **Company paints on the borrowed helmets** (Casper): Ghost Company, Boil, Waxer, Cody, ARC and 2nd Airborne for the 212th, and K Company, Tyto, Bly and ARC for the 327th now reach the spec ops, engineer, heavy and paratrooper helmets too. Before, those kept the regiment's base paint. A Ghost Company medic gets the Ghost helmet.
- **The 5th Fleet gets every class:** engineers, heavies, paratroopers and spec ops in 5th Fleet blue, with commander and ARC paint on their helmets too.
- **Faster helmet repaints:** the bake now records once which spot on the standard helmet lands on each spot of the other helmet. After that, any paint carries across in seconds, so a new regiment's helmets take seconds instead of a bake per paint.
- **Helmet camo for the 5th Fleet** (Casper asked for variety for the story cast): woodland, desert, urban splinter, snow, navy tiger stripes, jungle digital and red splinter. Each is painted across the helmet in 3D, so the pattern runs over the seams, and only on the white armour, so the 5th's blue stripes, the black trim and the scuffs stay. They work on the trooper, ARC and commander helmet and on the ARF helmet. Pick one in the Armoury under the 5th Fleet's paint. Nobody in the story cast wears one yet: that's Casper's pick.

## v0.38.2 (Dec 18): No floating ammo pouch
- Casper: Cpl Tessek's ammo pouch floated on his bare shoulder. The pouch hangs off the pauldron, so now nobody wears one without a pauldron (like comms without the sun visor). Switching the pouch on in the Armoury puts the pauldron on too.

## v0.38.1 (Dec 18): Hunker without a pauldron
- Casper: Sgt Hunker no longer wears a pauldron, whatever his rank. (You can still give him one in the Armoury.)

## v0.38 (Dec 18): The 5th Fleet Regiment
Casper rebranded the story cast's company: Dawnbreaker Company now belongs to the **5th Fleet Regiment**, not the 327th, and sent the 5th Fleet's models and materials.
- **The cast in navy blue.** Commander Minks wears the 5th Fleet commander, Lt. Rook the ARC (with the 5th's ARC helmet paint), Sgt Hunker the pilot, Cpl Tessek the ARF, Pte Pike the medic paint, and Vale, Chime, Sully and Torque the 5th Fleet trooper. It shows everywhere they appear: hub, Armoury, title screen, portraits and battles.
- **A fourth regiment.** The Armoury's Regiment button now goes Auto, Unassigned, 327th, 212th, **5th Fleet**. On Auto, a tracker unit with "5th Fleet" in its name wears it.
- **Six kits:** trooper (also the officer and the medic), ARC, ARF, BARC, pilot and the **commander**, with commander, ARC and medic paint. Like the other regiments, any class without a 5th Fleet model (engineer, heavy, paratrooper, spec ops) borrows the unassigned body in 5th Fleet armour.
- **Commander Gree's back gear:** the 5th's trooper, ARF, BARC and commander have a back unit with its own aerial. It's a new part in the Armoury ("Back gear"); Signallers wear it by default. The commander also has a bigger comms set ("Big comms").
- **Small download:** the 5th's ARC and pilot are the same meshes as the 327th's, and its medic is the 327th trooper's, so only four new model files (trooper, ARF, BARC, commander) and 17 textures.
- The Story menu, help pages and Minks's bio say 5th Fleet Regiment now.

## v0.37 (Dec 18): Space overhaul, part 6: boarding
The last part of Casper's space overhaul: "your real clones capture crippled ships... only for capital or large ships... a long map where you can send a detachment... the map is the ship... grab the leader before he gets to an escape pod."
- **Crippled ships stay adrift.** A Separatist frigate or capital ship (Munificent, Recusant, Providence, Subjugator, Lucrehulk) that is crippled in a space battle you win is no longer stripped on the spot. She drifts over that world for **4 hours** with her droids still aboard, under a made-up name ("Iron Tithe", "Margin Call"...). Fighters, gunboats and stations are salvaged as before.
- **PRIZES switch in space battles** (top right, next to AUTO): order your gunners to disable instead of destroy. Big ships under 30% hull take 30% less damage from you, and nine in ten end up adrift instead of four in ten. It is a standing order, so it also applies while you are away.
- **Sgt Hunker's prize transmission.** A gold **PRIZES (n) h:mm** button in the top bar shows how many ships are adrift and the soonest clock, and Hunker calls as soon as one is (or as soon as you leave the space battle). For each ship, in boxed choices like his calls and the brig:
  - **Board her** with a detachment in orbit: you fight it on her deck.
  - **Let Hunker run the boarding**: the same thing by the dice, with the odds and likely casualties shown first.
  - **Strip her from outside**: the old salvage, safe and small, and whoever is aboard gets away.
  - A **standing order** lets Hunker board on his own when the odds are 60% or better, also while the game is closed. If the clock runs out he strips her, so nothing is wasted.
- **The deck is the map.** Three long decks built from [ThisisBranden's spaceship modules](https://thisisbranden.itch.io/spaceship-modules), cut open from above: frigate (39 tiles long), capital ship (47) and battleship (55), each running from the hangar where your gunship sets down, along a corridor with side rooms (security station, droid barracks, stores, escape pods) and bulkhead doors, to the round bridge. 8, 10 or 12 of the detachment go in.
- **Doors and posts.** Doors block sight and slide open for whoever stands next to them, so you clear her room by room. The droids stand at their posts and only wake when they see or hear you. Droids you can't see are not drawn.
- **Their leader runs.** A ★ leader is on the bridge: a tactical droid, a captain, or, on a flagship, **the named admiral**, who is no longer captured automatically when the flagship is crippled. The leader wipes the computers for a few rounds (3, 4 or 6 by deck; fewer once you are in sight) and then makes for the escape pods with the bridge guards covering. The side panel counts the rounds and **F** finds the leader.
  - **Security station:** a trooper on its console locks the pods. Overriding that at the hatch costs the leader 3 rounds, 5 if an engineer, slicer or comms trooper did it.
  - **The helm:** a trooper on it cuts the droid control signal. Every droid aboard drops and the ship is yours.
  - **Strongboxes** in the store rooms: 150 credits each.
  - **Fall back to the gunship** at any time: the ship stays theirs, but the droids you shot stay shot for the next try.
- **What a prize is worth** (Casper's call: the hull is sold to the Republic, no new ships): three times the salvage of stripping her, a module schematic, intel on the nearest Separatist world you don't know yet, and **Senate support** (+4 frigate, +7 capital ship, +10 battleship) as a prize crew tows her home. A captured admiral goes to your brig; a captain or tactical droid is worth 200 credits and some intel. An admiral who reaches a pod comes back with a grudge.
- **Casualties follow the ground rule:** wounded the first time, at risk only if already scarred, halved with a medic standing.
- **Don't leave her unwatched.** Over a world that isn't yours she is lost if your warships leave, and a relief fleet that retakes the orbit takes her back. Nobody boards during a space battle overhead.
- **Auto does all of it:** AUTO-RESOLVE inside the boarding plays it with the same rules (your men go for the console, the helm and the pod bay), and Hunker's dice were fitted to about 200 simulated boardings, so the odds he quotes are the odds you get.
- Battle maps can now be any size (the field is still 14 x 9), which the deck uses. Radio lines for ships adrift, taken, lost and stripped, a **Boarding** help page, and a **BOARDING** section in the dev menu (test fight on any deck, leave a ship or a flagship adrift, run out the clock).

## v0.36 (Dec 18): Every regiment gets every class; idle clips in the Armoury
Casper's rule, for the 212th, the 327th and every regiment to come: when a regiment has no model for a class, borrow another body and put the regiment's paint on it.
- **Fill-in kits.** The 327th now has an engineer, heavy, paratrooper and spec ops kit, and the 212th an engineer, heavy and spec ops kit. Each one is the unassigned model wearing the regiment's armour (every class shares the trooper's armour sheet, so it fits as is). Ordnance Specialists, Riot Control and Commandos in a 327th or 212th unit wear them automatically.
- **Repainted helmets.** The spec ops, engineer, heavy and paratrooper helmets had no regiment textures. A Blender bake carries each regiment's standard-helmet paint across onto them: the 212th's orange V and stripes, the 327th's gold. The helmet keeps its own detail and only takes the regiment's colours. Eight new helmet sheets.
- **Future regiments get this for free:** a new regiment only needs one line in the regiments table (its name and texture prefix), and any class it lacks fills in by itself. The bake tools are kept with the project files for new helmet paint.
- **The real 212th BARC** arrived. It is the same body as the 327th BARC the 212th was already wearing, so nothing changes on screen.
- **Idle clips instead of code poses** (Casper): in the Armoury, on the title screen and in the cast portraits, Rook and Minks now play the same unarmed idle as everyone else, instead of the crossed arms and hands-behind-the-back poses drawn in code. Hunker keeps his bored-and-idle cycle.

## v0.35 (Dec 18): The 212th Attack Battalion
Casper sent the 212th's models and materials as a new regiment.
- **A third regiment.** The Armoury's Regiment button now goes Auto, Unassigned, 327th, **212th**. On Auto, any clone whose tracker unit has "212" in its name wears the 212th's orange.
- **Six kits:** 212th trooper, ARC, ARF, BARC, pilot and the **2nd Airborne** paratrooper (para helmet, chest straps, shoulder clip, ammo pouch). The 212th has no engineer, heavy or spec ops kit, so those classes wear the 212th trooper (like the 327th).
- **Companies and jobs show in the paint**, the 327th way, not in rank colours:
  - **Ghost Company** (from "Ghost" in the unit name) and the **Ghost Company medic**.
  - The **2nd Airborne Company** (from "Airborne" in the unit name) wears the paratrooper kit; its medics get the **2nd Airborne medic** paint.
  - 212th ARC troopers wear the **ARC helmet**.
  - **Boil**, **Waxer** and **Cody** paint can be picked in the Armoury for anyone who wants to look the part. Cody's paint gives him Cody's face with the helmet off.
- **Small download:** the 212th's trooper, ARC, ARF and pilot models have the same meshes as the 327th's, so they reuse those files with the 212th textures. Only the 2nd Airborne model is new (5 MB, plus 28 textures).
- **The 212th BARC file was a copy of the ARF** (an ARF helmet), so the 212th BARC wears the 327th BARC body with the 212th's own BARC helmet paint, which was in the materials. See TODO.

## v0.34 (Dec 18): Real battlefields, painted space skies, clips everywhere
Casper sent a sci-fi kit, photo-scanned rocks and plants and four skyboxes, and asked for ground battles that look semi-realistic rather than cartoony, the skyboxes in space, and the named authors credited.
- **Scanned rocks and plants in ground battles.** Thirteen Poly Haven scans (boulders, coastal rocks and outcrops, a pebble field, pine roots, a fir tree, a shrub and a succulent) were cut down to game size in Blender and dressed per world:
  - Geonosis: red boulders and outcrops under a stormy orange sky (Spiney's "Gloomy" skybox).
  - Kashyyyk: fir trees with their roots, shrubs and mossy rocks.
  - Ryloth and Utapau: pale rocks and succulents. Felucia: shrubs and succulents among its giant fungi.
  - Christophsis, Mygeeto and Umbara: rocks tinted to the world, next to their crystals and cliffs.
- **Cover is a real rock now.** Half-cover tiles on rock worlds are a boulder about a metre high; tall cover is a standing stone or, on Kashyyyk, a fir tree.
- **Gritty ground.** Outdoor ground gets a fine noise texture and bumps instead of one flat colour.
- **Sci-fi kit for Kamino, Coruscant and ship interiors** (Quaternius MegaKit, 29 pieces in one file). Kamino and Coruscant cover is crate stacks, barrels and pipe columns. Fights aboard a ship happen in a real room: deck plates with a dark run down the middle, white bulkheads with windows on three sides, a low wall towards the camera, cable runs, wall lights and consoles, columns in the corners and a red alarm light.
- **Painted skies in space battles.** Every space battle (and the defence planner) has a deep-space backdrop: hc's Galaxy, or Ulukai's Corona or Red eclipse. Each world keeps its own, and each sky is turned so its best part sits behind the fleets. The battle keeps its old lighting, so a red sky doesn't tint the ships. The dev menu's new **Sky** button forces one.
- **Clips off the hub floor** (Casper: yes to the Armoury, title screen and Chime's office):
  - Armoury: Rook idles with his arms still crossed; in the Hangar, Hunker is bored and idle like in the hub.
  - Title screen: the story clone of the day idles on Casper's clip; Rook keeps his crossed arms and Minks his hands behind his back.
  - Chime's office: Chime and his hologram play the idle clip.
  - Trooper panel: the clone stands at ease with his rifle (the rifle pack's idle).
- **Rook wears the ARC helmet paint** Casper picked (the 327th ARC markings with the yellow visor band).
- **Droids:** the Lite Rifle Pack is meant for the droids, but our B1 has no skeleton. Waiting on a rigged B1 (see TODO).
- **Credits:** all the new art is credited in the README, with the licences. The CC BY-SA skies stay under CC BY-SA. Godot pulls the textures out of the new models on import, so they are not stored twice.

## v0.33 (Dec 18): Space overhaul, part 5: Hunker's calls and orbital support
Part 5 of Casper's space overhaul. Sgt Hunker radios in with decisions during a space battle, and whoever holds the sky over a world now decides who gets shelled on the ground, in both directions.
- **Hunker's calls.** Every 30 to 60 minutes of a space battle Hunker radios in with a situation and two or three choices. There are ten so far:
  - a hull breach on your worst-hit ship (seal it and fight on, pull her back, or vent and push),
  - a gap in their fighter screen (send a squadron at the flagship's bridge, at a hardpoint, or stay on escort),
  - a hyperspace wake eight minutes out (jam their beacon for 15 supplies, mine the exit point, or brace),
  - a droid supply tender with no escort (board her for supplies, burn her so their hangars slow down, or leave her),
  - an engineer who wants to push the reactor (more firepower now and less later, shields instead, or by the book),
  - their flagship hailing you when the fight has turned against them (let them run, demand they strike their colours, or cut the channel),
  - a shortcut through the rocks, an ion cannon charging, Minks asking for one shot from orbit, and a drifting wreck with warm computers.
- **It looks like a transmission** (the same box as the dialogue and the Brig): Hunker's portrait, his line typed out, the choices in boxes with what each one costs and does. A choice you can't take right now is greyed out with the reason.
- **Ten minutes to answer.** After that Hunker takes the choice marked as his pick. It is always the safe one and never the best one. The same happens while the game is closed, and he tells you afterwards on the radio.
- **Where it finds you:** on the battle map a gold banner sits under the strength bars and the transmission opens by itself. In the hub a gold HUNKER button with the countdown appears in the top bar, and you can click his radio call.
- **Fire support from orbit** (Casper: "holding orbit gives you a bombardment for the ground fight"). When your warships are alone over a world, the ground fight gets fire support calls: one per Venator or command ship, one per two frigates (Mixoo-1 counts as a frigate), three at most.
  - Press **Fire support** in the battle, then click the centre of a 3x3 zone. The centre takes 4 damage and the edges 2. It hits your own men too, it flattens crates, and you get one call a round.
  - This replaces the old opening volley from Venators in orbit. The planet's own guns still fire their opening volley.
- **It goes both ways** (Casper: "I want it so that this can go both ways"). If their ships hold the sky, they shell you. The zone is marked in red on your turn and lands when your turn ends, so you have one turn to move out of it.
- **Planetary shields matter after the space fight.** Win without destroying the shield generator and the shield is still up: no fire support until the fleet cuts through (45 minutes, 90 over a heavy world). Hunker radios when it's open. Destroy the generator and you have fire support from the first landing.
- **Relief fleets** (Casper: "you can find yourself in a space battle as they send reinforcements while your troops are on the ground as well"). After you win the sky over a Separatist world, a nearby one may send ships to take it back: about a third of the time for a loose world, two thirds for a medium one, nearly always for a heavy one, never for the frontier posts of a campaign's first days.
  - You get a warning on the radio with where it left and its ETA. The ships really come out of that world's guard fleet, so it is weaker while they're gone.
  - If it arrives while you're still there, a space battle starts with you holding the orbit. **The ground fight carries on underneath**, and nobody gets fire support until the sky is settled.
  - Win and the sky stays yours. Lose and your fleet falls back, the landing force is lifted out under fire (some come back wounded), and what you had secured is lost. A ground battle on screen at that moment is broken off.
  - On Auto, your last big ship gives up the orbit at 30% hull instead of fighting to the death, the same as in an attack.
- **Hunker's calls tie in:** during a relief battle Minks may ask for one shot from orbit. Say yes and the next ground fight there gets an extra fire support call, or a strafing run from a squadron.
- **Dice battles** (Auto-resolve on the landing prompt, and everything while the game is closed): each fire support call is worth three hits on the other side.
- The landing prompt and the ground battle's side panel both say who holds the sky and what that gives.
- **Developer menu:** a new **HUNKER'S CALLS & ORBIT** section (Hunker call now, Relief fleet now, Cut their shield), and the test battle has a **Sky** switch (as it is, ours, theirs, contested).
- **Help library:** new topics "Hunker's calls" and "Orbital support".
- Merged on top of v0.31 (Chime's holonet office) and v0.32 (the hub crew's animations), which landed while this was being built.

## v0.32 (Dec 18): the hub crew comes alive, rifle locomotion in ground battles
Casper sent nine of his own animations (already fitted to the clone skeleton) and said who gets what.
- **The hub crew now play real animations** instead of poses bent in code:
  - **Cpl Tessek** stands about doing nothing (Unarmed Idle 01). He's the only one idle on purpose: everyone else has a job.
  - **Pike** (the medic) has the rifle idle. His rifle comes later.
  - **Sgt Hunker**, at the back, mixes bored with unarmed idle: 16 to 28 seconds of one, then 10 to 18 of the other, round again.
  - **Rook** leans with his back on the right-hand wall beside the console, one boot up on the panel.
  - **Commander Minks** has the standing pose.
  - **Pte Vale** keeps his console work.
  - **Sully** sits on a supply crate next to Pike (sitting idle), and every so often turns and leans over to talk to him (sitting talking).
  - Every rig starts at a random point in its clip, so nobody moves in step with anyone else.
- **Chime at the holotable**, fixed (Casper's reference picture):
  - His boots stay on the deck. They used to sink through it when he leaned.
  - His palms lie flat on the table's rim, a shoulder's width apart, with real bends at the elbows. The arms are worked out each frame (two-bone IK), so they stay on the rim whatever he's wearing.
- **Rifle locomotion in ground battles** (Casper's 8-way pack): clones stand in the rifle idle, walk, run and aim with the real clips, and crossfade between them. When one falls he plays one of six deaths (front, back, right, the two headshots, or crouching) and drops his rifle, then sinks away as before.
  - The pack's root motion is taken out: the battle still moves troopers along their curved paths.
  - The droids, and the troopers in the Armoury, title screen and offices, keep their code poses for now.
- **The council also meets when a Venator is badly hurt** (Casper's answer to last round's question). Once a Venator of yours is down to 30% hull or less (the point where she breaks off an attack), Commander Minks calls everyone to the hub. The radio and his opening line say she nearly didn't come back. The Admiralty's cheap Venator is then a second ship while she's in the dock, not a replacement. A Venator that's lost still calls the council as before.
- Dev menu: **Wreck a Venator (council)** drops your first Venator to a quarter of her hull, for real.
- Fixed: a dev-menu test battle with more droids than fit on the field stopped with an error.
- Under the hood: `tools/bake_anims.gd` turns Casper's FBX files into two compact animation libraries (`assets/anims/hub.res`, 7 clips, and `loco.res`, 16 clips). The raw FBX files stay out of the repo.

## v0.31 (Dec 18): Chime's holonet office, Senate support and requisitions
Casper's plan for getting new ships, plus two follow-ups: everything about how worlds feel about you moves from Commander Minks to Pte Chime, with proper menus, and the side panel's tab glows when something needs you.
- **The council.** When your first Venator is destroyed, Commander Minks calls the hub together (he has a "!" and radios in). The company needs another capital ship and High Command won't send one unasked. You're needed at the front, and Minks, Rook and Hunker have their own jobs, so Pte Chime volunteers. A private can't speak for an officer of your rank, so Minks field-promotes him to **Lance Corporal** on the spot. You pick Coruscant or Kamino, and whether he goes on Mixoo-1 (quick, but she leaves the front) or a supply freighter (slower). Old saves that already lost their only Venator get the council once.
- **Chime can't die:** he never goes into battle. While he's away his hub model is gone, and he radios in when he arrives, when an order is ready and when he's home.
- **Senate support** (0 to 100, starts at 20). It shows on the top bar from the council on: a small Senate dome and the number. Hover it for the recent changes; click it for Chime's office.
  - You earn it the way the holonews sees a war: +5 for claiming an unclaimed world, +8 for taking a Separatist one (+20 for a core world), +1 per building, freed prisoners, generals and admirals brought down, and High Command's directives. Losing worlds and ships costs it.
  - Every 6 hours your worlds' moods reach the Senate: Loyal +1, Friendly +½, Hostile −½, Rebellious −1. Above 60 it cools off by 1 every 6 hours (the Senate has a short memory).
  - **Standing:** Unknown, Noticed (20), Trusted (40, requisitions 10% cheaper), Favoured (60, 15% and the command ship), Hero of the Republic (80, 25%).
- **Requisitions.** While Chime is at the office:
  - **Coruscant** sells warships: a Venator (900 credits, 60 supplies, needs 25 support, uses 20, 8 hours), a frigate, the Inexpugnable command ship (needs 60) and a Ministry-class shuttle. The first Venator after the one you lost is a cheap **replacement** (400 credits, no support needed, 6 hours).
  - **Kamino** sells a clone squad (it goes to your home garrison), bacta (every wounded clone back on his feet), a dropship, and, in tracker campaigns, express transport (every Dock delivers its next clone now) instead of the squad.
  - Ships wait at the world they came from. "Bring Chime home" sends Mixoo-1 back, or he catches the freighter.
- **Chime's holonet office** (Casper: "move all the propaganda management ... and all the reputation related stuff ... give all of this stuff to PTE Chime"). It's a full screen laid out like Vale's research desk. Chime stands on the left and shows as a blue hologram while he's away. Open it from:
  - the planet panel (**◇ Chime: win this world over**, or **◇ Chime: beam the word here** on an unclaimed world),
  - a world's mood in Logistics,
  - the Senate number on the top bar,
  - his small talk in the hub,
  - or his radio call.
- The office has four pages:
  - **Worlds:** every world you hold, unhappiest first, each with a mood bar from −100 to +100 and what its mood does (income, prices, supplies, what it tells the Senate, how much trouble to expect). It also lists what changed its mood lately.
    - **Visits:** walk the markets yourself (free, needs a ship in orbit, can go well or badly), meet the officials (15 supplies, +12), or a **relief convoy** (40 credits and 25 supplies, +10, and no unrest there for 24 hours).
    - **Holonet campaigns** run for 24 hours on one world. Chime runs two at once, three once he's a Lance Corporal. **Hearts and minds** costs 90 credits for +16. **Volunteer drive** costs 60 credits for +6, and the world sends +1 supplies every 30 minutes while it runs. **Stay vigilant** costs 70 credits for +6, with no sabotage, protests or rebel hires while it runs.
    - **Local voice:** hire someone from the world to speak for you, once (150 credits). Its mood then settles at Friendly (40) instead of Calm (10).
  - **Unclaimed:** every world nobody holds, nearest first, with what it thinks of the Republic (Unaware, Wary, Curious, Sympathetic). **Beam the word** costs 50 credits for +15, every 12 hours, up to 60. A sympathetic world (30 or more) is claimed in half the time and keeps that goodwill once it's yours.
  - **Senate** (after the council): your support and standing, everything that moves it, the recent changes, and the **holonet broadcasts** Chime brings back from the Senate's Information Office after his first trip. **Heroes of the Republic** gives +6 support and +3 reputation on every world. **Liberation reels** gives +10 on worlds you took in the last 3 days. **Call to the Outer Rim** makes every unclaimed world sympathetic for 24 hours.
  - **Requisitions** (after the council): where Chime is, sending him, the office's wares with your standing's discount, and what's on order.
- **Minks's propaganda panel is gone.** Its three options live on in Chime's office.
- **The side panel's tab glows** (Casper: yes to the idea). Folded away, the arrow tab pulses gold when a ship is waiting for orders, when you pick something on the map, when High Command is calling, when Chime has news or is at the office, or when a space battle is on. Hover it to see why.
- **Developer menu:** a new **CHIME, SENATE & ENVOY** section: lose a Venator (council), Senate support +20, Chime arrives now, orders ready now, Chime home now, finish campaigns now.
- **Help library:** new topics "Chime's holonet office" and "Senate support".

## v0.30 (Dec 18): Space overhaul, part 4: rough space, orbital defences, and a balance pass
Part 4 of Casper's space overhaul, plus three things he asked for after playing: ships that keep their distance, weaker vulture swarms, and Separatists that don't flatten you in the first hour.
- **Rough space.** Most worlds now have terrain on their battle map, always the same for that world (38 of the 46 have some).
  - **Asteroid fields:** big ships crawl at half speed inside and lose a little hull every minute (never below 15%). Squadrons and small ships fly through untouched, and rocks soak 30% of what guns outside fire at a ship inside. Captains on their own steer around a field.
  - **Nebulae:** gun range drops by a third inside, shields stop recharging, and a ship in the gas can't be picked out from far away. Good for an ambush, bad for a long fight.
  - The battle map draws both, the minimap marks them, and a ship's card says when she's in one. The holotable's planet panel has a new **SPACE** line so you know before you go.
- **Three modules against it** (utility slot, no reactor power): **Particle deflectors** (asteroids: no hull damage, 85% speed), **Hardened sensors** (nebulae: full range, shields recharge at half speed) and **Ion-hardened circuits** (ion mines and ion cannons: half the shield loss and half the time dead in space). Each comes from a research project in the new branch.
- **Orbital defences you build** (Casper: "like how you can add structures to planets"). The planet screen has two tabs now, **Surface** and **Orbit**. Orbit has four slots around the world, paid in credits and supplies with a daily upkeep, and crews take 20 to 60 minutes to assemble each one:
  - **Defence satellites** (160 credits, 15 supplies): three laser satellites that track fighters and gunboats.
  - **Laser minefield** (140 / 15): six cannon mines across the approach.
  - **Ion minefield** (200 / 20, research): strips shields so everything behind it hits bare hull.
  - **Gun platform** (380 / 40, research): the heavy one, shielded, with twin cannon towers.
  - **Fire-control relay** (220 / 20, research, one per world): +15% damage for everything of yours over that world.
  - **Planetary Ion Cannon** (a Surface building, 600 credits and 60 supplies, research, one per world): every four minutes it leaves the biggest attacker dead in space for a minute with her shields gone.
  - A world with satellites, mines or a platform **fights back even with no ship of yours in orbit**. What survives is repaired over time, what's destroyed frees its slot, and scrapping gives half the supplies back. Unpaid upkeep wears them down. They show up in the Defence plan, and the crew radios in when one is finished or lost.
- **Separatist worlds have them too:** nothing over loose worlds, a satellite ring or a minefield (now and then a platform) over medium ones, and a ring of platforms with mines, a relay and a planetary ion cannon over their core worlds and fortresses. Once you know a world's ships, the planet panel lists what's in orbit.
- **Research: a fifth branch, Orbital,** with nine projects: ion minefields, gun platforms, reinforced platforms (+30% hull and shields), construction crews (half the assembly time, twice the repairs), fire-control relays, the planetary ion cannon, and the three protection modules.
- **Elbow room** (Casper: "sometimes it's too close and it becomes way too cluttered"). Ships now ease apart until there is about a ship's length between them; the smaller ship gives way. Formations are wider (a long line forms two rows), and the Separatists line up in ranks with room between ships instead of a knot.
- **Droid fighters cut down to size** (Casper: "way too much damage and HP, my defense turrets and ships do nothing against them"). He was right: a Venator needed about 85 minutes to kill one vulture swarm.
  - Vulture swarm: hull 640 to 400, damage 540 to 420, and a little less against ships. Tri-fighters and Hyena bombers trimmed the same way.
  - Venators and command ships track fighters twice as well as before, Republic frigates nearly twice, and **orbital batteries more than three times** (they're the defence turrets, they should swat fighters).
  - In the test range a Venator now clears two swarms in about half an hour without losing hull, and two batteries clear three swarms in 24 minutes.
- **A gentler start** (Casper: "they are way too strong to begin with").
  - **Frontier posts:** the Separatist worlds within two jumps of your space start thinly held for the first days of a campaign (4 to 6 days on Warrior, longer on Acolyte, shorter above): frigates and small fry, no capital ship, no platforms. After that they firm up like any other world. Saves from before v0.30 get this once on loading.
  - **A fleet that's losing gets out.** On Auto (and while the game is closed), the last big ship of an attack breaks off at 30% hull and takes the fleet with her, instead of fighting to the death. You lose the battle, not the Venator. She limps home and your own docks repair her for free.
  - **Hunker's read:** once you know a world's ships, the **Siege** order card says how the fight looks: good odds, even fight, outgunned or badly outgunned, in Hunker's words. The bands come from a few hundred sim battles.
  - Getting replacement ships is a story of its own and comes in a later version.
- **Dev menu:** the Space test has a terrain switch (world / none / asteroids / nebula / both), and a new Orbital defences section finishes the research, fills a world's orbit, builds the ion cannon or sends a raid at your home world.
- **Help library:** two new pages, Rough space and Orbital defences.
- Models: the gun platform, satellites, both mines and the relay are from "Star Wars: Package 1" by Daniel (CC BY 4.0). The planetary ion cannon is a stand-in built in code, and the Separatists use the same platform models as you for now.

## v0.29.2 (Dec 18): Fold-away side panel, comms only with the sun visor
Two asks from Casper.
- **The side panel folds away.** A small arrow tab sits on its left edge: click it and the whole panel slides off to the right, leaving the tab on the screen edge to bring it back. Toasts use the freed space, and the game remembers which way you left it.
- **Comms only go on with the sun visor** (Casper: the comms piece doesn't work on its own). Lieutenants and Captains no longer get comms; Majors and up get the sun visor and comms together, and Signallers get both. In the Armoury, switching comms on brings the visor with it, and taking the visor off takes the comms too. Old saves with comms but no visor just hide the comms.

## v0.29.1 (Dec 18): High Command off the hub, your picks in the hub, your own music
Three asks from Casper.
- **High Command isn't in the hub any more** (Casper: they're not part of Dawnbreaker Company). Cross and Tallis call in by holo-call. While either has a directive waiting or running, a **High Command** button sits in the top bar: gold with a count when something new is waiting, plain while one is running so you can check the clock. With one officer it opens his channel straight away; with both, a short list. Clicking their call on the radio answers it too. Their radio lines now say "open the channel" instead of "come to the terminal".
- **The story clones wear what you pick for them in the hub too.** Change Tessek's helmet, Pike's kit or anyone's bodygroups in the Armoury and their hub model updates within a second, in the same spot and pose. It also fixes the hub showing their default looks after loading a save.
- **Your own music, for your ears only:** drop `music_hub.mp3` (or `.ogg` / `.wav`) into the new `local_music` folder next to `project.godot`, and the hub plays it instead of ours, looped. `music_menu` works the same for the title screen. The folder is in `.gitignore`, so copyrighted tracks never go to GitHub. For a spot that survives downloading a new copy of the game, **DEV > Open my music folder** opens the app-data folder (a file there wins), and **Reload music** starts the new track right away.

## v0.29 (Dec 18): Space overhaul, part 3: modules, research and the workshop
Part 3 of Casper's space overhaul. Every ship now has one offence slot, one defence slot and a few utility slots, and Pte Vale runs a research desk and workshop from the hub.
- **Module slots:** one **offence** and one **defence** module a ship, plus **utility** slots (Mixoo-1 2, frigate 2, Venator 3, shuttle 1, dropship 2, command ship 3).
  - **Reactor power:** the offence and defence module share the ship's reactor (Mixoo-1 5, frigate 7, Venator 10, command ship 12). Mk I modules draw 2 or 3, Mk II 3 to 5, Mk III 5 to 7. A Venator can carry a Mk III next to a Mk I, or two Mk IIs, but never two Mk IIIs. Utility modules draw nothing.
  - **Offence (11):** Turbolaser batteries Mk I-III (+15 / 27 / 42% firepower), Ion cannon arrays Mk I-II (strip shields 1.6x / 2.2x as fast), Proton torpedo tubes Mk I-II (+30 / 50% against frigates, capitals and stations, part of it straight through shields), Flak batteries Mk I-II (2.5x / 4x against squadrons), and the two carrier modules from part 2, the Ordnance bay (Y-wings) and the Expanded flight deck.
  - **Defence (12):** Hull plating Mk I-III (+15 / 30 / 48% hull), Shield boosters Mk I-III (+25 / 45 / 70%), Shield regenerators Mk I-II, Damage control teams Mk I-II (repair the hull during a battle and protect the hardpoints), Point-defence screens Mk I-II (35 / 55% less damage from fighters and bombers).
  - **Utility:** med bay, troop bay, long-range sensors, hyperdrive upgrade, recovery bay, and the dark market's sensor baffles, ghost cloak and smuggler's hold.
  - **Dark market only:** the Slicer targeting suite (+60% against a hardpoint you aim at, a flagship's escorts soak half as much), the Reactor overcharger (+55% firepower, 25% weaker shields) and the ECM jammer (everything firing at the ship does 18% less).
- **Fleet stores:** modules are things you own now. They sit in the fleet stores until you fit one, and a module you take off a ship goes back to the stores instead of vanishing. A new campaign starts with one Turbolaser battery Mk I and one Hull plating Mk I.
  - Fitting is instant at a world with a Ship Factory. Anywhere else a courier brings it from the stores in 2 hours for 40 credits, and the module it replaces rides back.
- **Ships tab, Modules page:** the ship turns in the middle with her typed slots around the hull (orange offence, blue defence, steel utility). On the right a reactor bar shows what each slot draws, and under it is a **scrolling shelf of cards for the modules you own** (filter by all / offence / defence / utility). Click a card to read what it does and fit it; cards that can't go on this ship right now are dimmed and say why. Click a slot to swap or remove what's in it.
- **Research (the new Research button in the top bar):** Pte Vale's desk, with Vale himself standing by it.
  - **The tree:** four branches (Weapons, Defence, Flight ops, Systems), 30 projects in three tiers. One project at a time, paid up front in credits and supplies, 1.5 to 12 hours on the real clock (it carries on while the game is closed). Shelving a project gives half back.
  - A weapons or defence project unlocks a **schematic** (Flight ops has the two carrier modules). The rest of Flight ops and all of Systems are **fleet-wide perks**: deck crews ready squadrons 15% faster, replacement craft at half price, dedicated squadrons learn 50% faster, spare reactor power feeds the shields, +1 reactor power (twice), a faster workshop, a second workshop line, and salvage crews that pull schematics out of wrecks.
  - **Workshop:** build any module you have the schematic for: credits, supplies, and 45 minutes to 3 hours by tier. Builds queue up, a cancelled build is refunded, and finished modules land in the fleet stores. The basic turbolasers, plating, sensors, med bay and hyperdrive still need their branded part from Logistics.
  - **Fleet stores tab:** everything you own and where every fitted module is. Break a spare down for supplies.
  - Vale has tips, work talk, and radios in when a project or a build finishes.
- **Research Station:** a new building (350 credits, 30 supplies, upkeep 5 a day, one per world). Each one makes research 25% faster (up to four count). One station unlocks tier II projects, two unlock tier III. Its slot on the planet screen shows what Vale is working on.
- **Buying modules:**
  - **Station traders** sell three finished modules a day (Mk I and II) at one and a half times the workshop price. A ship has to be docked.
  - **Dark markets** (Florrum Market, Rodian Trade Post) sell their own six modules, and two **schematics** a day for things you haven't researched: dearer than researching, but instant, and they skip the tier gates.
  - **Pirates:** a captain who hails you can be asked what's in his hold. He has one module (a Mk I or II, or one of the dark market's own) at a fifth under the workshop price.
- **In battle:** every module does what its card says. Ion arrays chew through shields, torpedoes go for the big ships, flak and point defence make a capital ship dangerous to squadrons, damage control repairs hull mid-fight. Sim runs with six different loadouts land in the same band, so there's no single best fit.
- **Old saves:** ships are refitted on load. "Extra turbolasers" becomes a Turbolaser battery Mk II and "Hull plating" a Hull plating Mk II; a ship keeps what fits her slots and reactor, and the rest (and anything a courier was carrying) goes to the fleet stores. The comms log says what moved.
- **Top bar:** it now shrinks to fit (smaller type, then Pause as an icon) when the Brig button or a dock note would push it off the screen.
- **Help:** two new topics, "Ship modules" and "Research and the workshop". **Developer menu > Research & modules:** finish the current project, finish the builds, learn every schematic, stock the stores, add a Research Station.

## v0.28.1 (Dec 18): The ARF pouch, and the officers keep their names
- **Ammo pouch:** Casper's guess was right. The regular clone attachments sheet gives the pouch a dark grey chest pouch with a black flap, like the ARF's in the show (ARF, BARC, pilot, K Company and the 327th trooper kits, in both regiments). The old stand-in was white kilt cloth that vanished into the armour.
- **Bly's bandolier** shares the pouch's material, but the attachments sheet broke it into black and white patches, so his strap keeps the plain cloth until the real `ammopouch` sheet turns up.
- Casper is keeping the names **Marshal Commander Cross** and **Commodore Tallis**.

## v0.28 (Dec 18): High Command directives
Casper picked "Directives from the hub" for the two Republic High Command models.
- **Two liaison officers in the hub:** Marshal Commander Cross (Army, the black and red High Command armour) and Commodore Tallis (Navy, grey and blue) stand at the big window at the back of the command room, each under a soft downlight. Hover for their name tag; the message icon means a directive is waiting. Their names are placeholders.
- **Directives:** each officer offers one at a time. Cross sets ground goals (take a named Separatist world on your border, take any two worlds, free a group of prisoners); Tallis sets space goals (win the orbit over a named world, bring down a flagship, hold an orbit or beat off a raid, get intel on a named world). The target is always a Separatist world next to one of yours, and "take a world" never asks for a core world or stronghold.
- **Talk to them** to hear the brief, ask what High Command pays, accept, or decline. Accepted directives run on a real-time clock (2 to 5 days), and their dialogue tells you how long is left and how far along you are. The name plate shows their record (done, failed, in a row) instead of a relationship bar.
- **Rewards:** credits and supplies (300 to 900 credits). Every third success in a row with the same officer is a **commendation**: +50%. The officer radios it in right after the event that finished it (your capture call first, then Cross).
- **No penalty for failing** beyond a frosty call, a broken streak and a 12-hour wait. Declining is free: they come back with something else in 6 hours (never the one you just turned down). You can also call an accepted one off (it counts as failed).
- **Paused war, paused clock:** deadlines and offers wait while the war is paused, and move on by the length of the pause when it ends.
- Offers, completions and failures are transmissions (deeper voices for Cross) and join the catch-up radio when you've been away. The first offers come 10 minutes (Cross) and 40 minutes (Tallis) into a campaign.
- **Dev menu > High Command:** an Army or Navy directive right now, complete the accepted ones, or run out their clock.
- **Help > High Command** explains it all. The Armour help page now says Recon wears the ARF (v0.27).

## v0.27 (Dec 18): New rank, new kit: kit transmissions and a regiment per company
Casper's answers to the v0.25 questions.
- **"New kit issued" over the radio:** when a promotion adds something to a clone's armour (a pauldron, his rank's markings, a kama, a jump pack...), Lt. Rook tells you from the Armoury ("There's a pauldron and green markings waiting on his bench"). A story clone radios in about his own new kit, in his own voice: Tessek still has his macrobinoculars, Chime thinks they have to send him to the field now, Torque has already fixed the straps. Parts you switched off in the Armoury aren't announced. They join the catch-up radio when you've been away.
- **Regiment per company:** every company header in the Armoury roster has a **Regiment** button: Auto, Unassigned or 327th Star Corps. Auto keeps the old rule (a "327" in the unit names means the 327th). Clones whose armour you picked by hand keep it, and the story cast is always the 327th. "Not in your tracker" has one too, for recruits. Saved with the campaign. Another legion only needs its kits, textures and a line in the list.
- **Recon wears the ARF kit** (both regiments), as Casper asked. The Paratrooper kit stays in the Armour list.
- **Eyes and pouches:** the right eye now uses the clone face texture (Casper). The ammo pouch uses the plain kilt sheet for now: the second attachments sheet drew black zigzags on it. ARFs wear their pouch again.
- Casper's fixed K Company Officer model turned out identical to the K Company trooper, so K Company officers already have it (their officer gear comes from rank).
- Majors keep the Captain's red (Casper).

## v0.26.1 (Dec 18): Repairs: half-hull field limit and rush jobs
Casper's three answers on ship repairs.
- **Field repairs stop at half a hull.** Over a world of yours without a dock the crew patches the ship up to 50% and no further. For the rest she has to come home to a Republic Dock or Ship Factory, or pay a large outpost. The ship's Service record page says so when she's reached the limit.
- **Rush jobs at the large outposts:** next to the normal repair there's a **Rush job** button: double the price, half the time (a Venator's whole hull: 960 credits in about 22 minutes).
- The three large outposts stay as they are: Mantell Exchange, Core Supply Depot and the Rodian Trade Post.

## v0.26 (Dec 18): Callsigns, the brig as a transmission, ship repairs
Three things Casper asked for on top of the space overhaul's part 2.
- **Ace callsigns:** a dedicated squadron that reaches Ace is given a callsign by the fleet (Stormcrows, Nightjars, Last Word, Lucky Sevens and eight more, all made up, no two squadrons share one). It shows in gold under the squadron in battle, on its card and on the ship's Tactics page, and Sgt Hunker radios it in. You can change it when you rename the squadron. No nose art.
- **The brig is a proper transmission now:** the same chunky box as the story dialogue. Lt. Rook's live portrait on the left, his report typed out, and the three choices in numbered boxes with the orange highlight (arrows or W / S, Enter, 1 to 3, or click; Esc decides later). Rook answers once you choose and shows what you got; with more prisoners waiting it moves on to the next. Cmdr. Minks makes the report if Rook has fallen.
- **Ship repairs** (Casper: free at your own docks, paid at big trade outposts):
  - **Your own docks, free:** a ship at a world of yours with a working Republic Dock or Ship Factory (your home world always counts) is in dry dock: a fifth of the hull every 10 minutes, no cost.
  - **Large trade outposts, for credits:** Mantell Exchange, Core Supply Depot and the Rodian Trade Post have docks big enough for any ship, so capital ships can now fly there. Click the outpost (or the ship's Service record page) and pay the yard: you pay for what's missing (a Venator's whole hull is 480 credits and 45 minutes, Mixoo-1's is 140 and 20), up to 30% off for your standing with the traders. The ship has to stay docked; if she leaves early she keeps what was done but the fee is gone.
  - **Field repairs:** over a world of yours without a dock the crew still patches the hull for free, but at a fifth of a dock's pace (it used to be fast everywhere).
  - The other three stations are too small for repair work and say so. No repairs in hyperspace, over enemy worlds or during a battle.
  - Every ship shows where she stands ("In dry dock at Anaxes: free repairs, about 40 min to go"), the comms log says when she's whole again, and Hunker radios it in.
- **Top bar:** the buttons sit a little closer together so the Brig button no longer pushes Pause off the edge.
- **Help:** a new "Ship repairs" topic. **Developer menu:** "Damage my ships" drops every ship to 35% hull to try it.

## v0.25 (Dec 18): The 327th kits: the story cast gets bodygroups
Casper sent all of the 327th Star Corps models and textures.
- **Seven 327th kits:** 327th (trooper and officer), ARC, ARF, BARC (with its shoulder clip), Pilot, K Company (chest straps) and Commander (Bly's bandolier). They work like the unassigned kits: one model each, every part shown or hidden.
  - Trooper, officer, medic and Tyto share one model, and so do the two BARC bacta medics, so 7 files cover all 15.
- **Paint jobs instead of rank colours:** 327th gold, Medic (red crosses), Bacta (orange BARC medics), K Company (red), Tyto (orange), Bly and the ARC helmet. Medics get the medic paint automatically, a BARC medic the bacta one.
- **The story cast now wears these kits:** Rook the 327th ARC, Hunker the Pilot, Tessek the ARF, Pike the medic paint, everyone else the 327th trooper. They get officer gear from their rank like everyone else (Hunker gains a Sergeant's pauldron), and each keeps the look he's known by: Minks still wears his sun visor, kama and rank plate.
  - The hub, the Armoury and Hangar guides, the title screen and the portraits all show the live look, so a promotion or an Armoury change shows everywhere.
  - Story clones in your army get the "Armour & bodygroups" section too, with a **Paint** row. **Hunker never takes his helmet off**, so he has no helmet or hair rows.
- **327th clones from the tracker:** a clone with "327" anywhere in his unit chain (for example "327th Star Corps / Dawnbreaker / 1st Squad") wears the 327th's kits instead of the unassigned ones. The unit chain is read when the tracker syncs.
- Any clone can be put in any kit from the Armoury's Armour row.

## v0.24 (Dec 18): The unassigned regiment: 9 armour kits, rank markings, officer gear
Casper sent the whole unassigned regiment (19 models) and its textures. Every clone outside the story cast now wears it.
- **Nine kits, picked by class:** Standard, ARC, ARF, BARC, Engineer (Ordnance Specialist), Heavy (Riot Control), Paratrooper (Recon), Pilot and Spec Ops (Commando). Infantry, medics, MPs, spotters, snipers and signallers wear the Standard kit. Each kit is one model with every part as its own piece, like the bodygroups from v0.12.
  - The four officer models (Sgt to Commander) and the five pilot ranks share one model each, so only the 10 different models were added (the 9 kits plus High Command).
- **Rank markings:** Sergeants wear green, Lieutenants blue, Captains and Majors red, Commanders yellow (Casper's textures, the same colours as the tracker). Pilots' helmets change colour too.
- **Officer gear by rank:** pauldron from Sergeant, holsters from Warrant Officer, comms and rangefinder from Second Lieutenant, kama from Captain, sun visor and rank plate from Major, jump pack and arm antenna for Commanders. A promotion shows on his armour straight away.
- **Class gear:** signallers carry a pack, comms and the arm antenna; spotters wear their binoculars down; snipers a rangefinder and sun visor; medics, riot troopers, ordnance specialists and commandos a backpack; MPs holsters. ARCs get the ARC pauldron, pack, chest plate and kama; ARFs the helmet cloth; Heavy, BARC and Paratrooper kits chest straps.
- **Armoury, "Armour & bodygroups":**
  - **Armour** (Auto follows his class, or pick any kit) and **Markings** (plain or any rank colour).
  - Then only the parts his kit has: helmet, binoculars, rangefinder, pauldron, back (pack, jetpack, jump pack, ARC pack), and a grid of gear toggles (kama, comms, sun visor, helmet pads, rank plate, arm antenna, holsters, chest straps, chest plate, neck cloth, ammo pouch).
  - Haircut and facial hair as before. **Reset to his rank's kit** clears his changes but keeps the haircut.
  - Only what you change is saved; everything else keeps following his class and rank.
- **Republic High Command:** both models (dark armour with red trim, grey with blue trim) are in and ready for a use Casper picks. They don't appear in the game yet.
- **Helmetless clones have real faces and hair now** (Casper's shared textures).
- The story cast (Dawnbreaker Company) keeps the 327th armour and textures, unchanged.
- **Old saves:** a backpack picked before this version carries over.

## v0.23.1 (Dec 18): Dedicated squadrons, admirals with a grudge, the brig
Three ideas Casper approved on top of part 2.
- **Dedicated squadron:** every Venator and command ship now has her own named squadron (Dawn Squadron, Ember Squadron, ...). It replaces the plain ready flight: it launches free at the start of every battle, keeps its name from battle to battle and earns ranks: **Green, Blooded, Veteran, Ace**, each worth +12% firepower and toughness. On the ship's **Tactics** page you can rename it and choose what it flies (ARC-170s, V-19s, V-wings, or Y-wings with an Ordnance bay).
- **Your own pilots, if you want them:** clones with the **Pilot** role in your tracker can be assigned to the dedicated squadron of the ship they are aboard (click **+ name** on the Tactics page, click a pilot to stand him down). It is optional: the squadron flies without them. Each pilot aboard adds to the squadron (up to +25% with every cockpit filled), and they earn XP toward promotion for every battle flown.
  - **The ground rule applies** (Casper): a pilot who is shot down is wounded the first time; after that he can be killed (15% in a win, 35% in a loss, halved with a med bay aboard). Your clones are the squadron's best, so they go down less often than the craft around them, and a squadron with your clones in it turns for home at half strength instead of a third. Wounded pilots are grounded until patched up.
  - A squadron that is wiped out keeps its name but loses a quarter of its experience.
  - Sgt Hunker radios in when a squadron earns a rank, and the battle result lists who flew and who was shot down.
- **Admirals with a grudge:** an admiral who gets away (in a pod, with the flagship, or ransomed) remembers how you won. Next time you meet, they bring a counter:
  - your **fighters** did the work: every ship carries extra flak, and two more gunboats fly escort;
  - you **rushed the flagship**: another frigate guards it and escorts soak more;
  - you **held orbit**: it takes half as long again;
  - you **dropped the shield**: the projector is twice as tough;
  - you simply **outgunned** them: 20% more shields across the fleet.
  - With 75% intel the world's panel warns you ("Has met you before (Serenno). Flak screen: ...").
- **The brig:** a captured admiral now waits for your decision. A gold **Brig** button appears in the top bar, and Lt. Rook makes his report:
  - **Hand to Republic Intelligence:** full intel on the Separatist core world or fortress you know least about, and +50% on two more. They never come back.
  - **Ransom through the Hutts:** 800 credits (450 for a droid's memory core). The admiral returns to the war with a grudge.
  - Or decide later.
- **Developer menu:** a Squadrons & Admirals section: add four test pilots to your first carrier, put an admiral in your brig, give every admiral a grudge, or give your squadron XP.

## v0.23 (Dec 18): Space overhaul, part 2: fighter squadrons, admirals, ship of the battle
The second of six parts of Casper's space battle overhaul.
- **Flight decks:** select a Venator (or a command ship) in a space battle and the **flight deck** opens above the fleet strip. Pick a squadron, pay for it in **supplies**, and the deck crews ready it ("pilots to their ships!") for a few minutes. Then it launches out of the hangar as one group that you command like any other ship.
  - **V-19 Torrents** (6 craft, 5 supplies, 6 min): cheap, fast to ready, good against fighters.
  - **V-wings** (8 craft, 7 supplies, 8 min): the best dogfighters, weak against ships.
  - **ARC-170s** (4 craft, 8 supplies, 10 min): heavy fighters that do a bit of everything.
  - **Y-wing bombers** (4 craft, 12 supplies, 15 min): torpedoes that wreck big ships and hardpoints (2.5x, half of it straight through shields), but slow and poor in a dogfight. They need the new **Ordnance bay** module.
  - A Venator has **3 bays**, a command ship 1 (V-19s and V-wings only). Each Venator also keeps one **ARC-170 ready flight** on deck at the start of every battle, free, and launches it when the enemy closes.
- **Squadrons are clusters:** every craft is drawn. They fly in formation, break and weave in a fight, and each one that is shot down blows up and is gone from the group, from its row of pips and from its firepower.
- **Orders for squadrons:** move, engage, hold, **escort** (right-click one of your ships with a squadron selected, or the card button) and **return to hangar**. A docked squadron is repaired and rearmed; replacement craft cost supplies. Squadrons down to a third of their craft head home on their own while Auto is on.
- **Refunds:** stand a squadron down before it launches and you get all the supplies back. Squadrons still flying when you win give half back, by craft left. If a carrier leaves the battle her squadrons go with her. Lose the hangar hardpoint and nothing more launches.
- **Fighters and big guns:** turbolasers can hardly track fighters (capital ships 15%, frigates 30%), so squadrons are killed by other fighters, gunboats and flak. Point defence is four times as effective against them as before.
- **Auto and offline:** with Auto on, or while you're away, your flight officers pick squadrons for what the enemy has (V-wings against swarms, Y-wings against big ships, ARC-170s otherwise) inside a **supply budget** you set on the flight deck: 0, 30, 60 or 120 per battle.
- **Droid carriers** work the same way: Providences (3 bays) and Lucrehulks (5) ready Vulture swarms, Tri-fighter wings and Hyena bombers from a limited reserve, with at most 12 swarms in the air at once.
- **Two new carrier modules:** **Ordnance bay** (320 credits, unlocks Y-wings) and **Expanded flight deck** (380 credits, one more bay and 25% faster deck crews). They only fit ships with a flight deck. The Ships tab's Tactics page now has a **Flight deck** section showing what the ship can launch.
- **Scramble!** replaces the old "launch ARC-170s" and "vulture swarm" abilities: it finishes the squadron being readied at once.
- **Named admirals on heavy worlds:** every Separatist core world and fortress has an admiral on its flagship, and three more wait in reserve. Five of the eight are not droids. Each one changes the fight:
  - *Veteran* (all crews one rank better), *Calculating* (escorts soak more of the hits meant for the flagship), *Coward* (the flagship runs under 35% hull, and the fleet breaks when it does), *Iron wall* (tougher flagship that repairs faster), *Butcher* (more firepower, and the flagship comes out to hunt), *Swarm* (faster hangars and a bigger fighter reserve).
  - With 75% intel the world's panel shows who commands the fleet and how they fight. In battle the name is under the flagship and in the objectives.
  - Destroy the flagship and the admiral goes down with it (350 credits), unless they make it to a pod. Win with the flagship only crippled and they're **taken alive** (600 credits). Lt. Rook has something to say either way. Dead and captured admirals don't come back; a spare takes over the world.
- **Ship of the battle:** after a won battle with two or more of your ships, the one that did the most damage (her squadrons count for her) is named ship of the battle: +2 reputation, a line in the result panel, a radio call from Sgt Hunker and a tally on her Service page.
- **Result panel:** now lists what the battle gave back: supplies from recovered squadrons, the admiral's fate and the award.
- **Help library:** two new topics, *Fighter squadrons* and *Enemy admirals*.
- **Old saves:** battles already running pick up flight decks when the game loads.

## v0.22 (Dec 18): Space overhaul, part 1: defence tiers, hardpoints, win goals
The first of six parts of Casper's space battle overhaul (Empire at War feel, our own ideas on top).
- **Loose, Medium and Heavy worlds:** every Separatist world now has a defence tier, and its guard fleet is rolled from it.
  - **Loose:** recently captured, or its fleet was drawn away to prepare an offensive. 3 in 4 have no capital ship, about 60% have one frigate, plus 2-4 small ships. A space fight there runs about 1-2 hours.
  - **Medium:** worlds far from the Separatist core, or still building up. At least one capital ship (up to three), usually frigates, plenty of small fry. About 2-3 hours.
  - **Heavy:** their core worlds and Dooku's fortresses. Four to six capital ships around a Lucrehulk (core worlds) or a Subjugator (fortresses), a planetary shield, tougher hulls and reinforcements after 90 minutes. Up to 6 hours.
  - Worlds change tier: a world the droids just took is loose for a day or two, then digs in. When they launch an offensive, the staging world's escorts go with it and it's loose for a while. Loose worlds stock back up over time.
  - **Intel finds them:** with 50% intel the planet panel shows the tier and why ("Recently captured: they haven't dug in yet."). Crossing 50% on a loose world, Cpl Tessek (or Rook, or Minks) radios it in.
- **New Separatist ships:** Recusant destroyer, Tri-fighter wings, Hyena bomber wings (their torpedoes go through shields), droid gunboats, and stand-ins for the Subjugator heavy cruiser and the planetary shield projector. Y-wing and V-wing models are in for the fighter squadrons in part 2.
- **Hardpoints:** frigates and capital ships have a shield generator, hangar bays, turbolaser batteries, engines and a bridge, each with its own health. Point at an enemy ship to see them; right-click one to aim your selected ships at it. Knock out the shield generator and her shields are gone for good, the hangar and she stops launching fighters, a battery and she loses firepower, the engines and she's dead in space, the bridge and she's **crippled**.
- **Crippled ships** drift out of the fight, listing and burning (an ADRIFT tag). Separatist frigates and capitals sometimes end up adrift instead of blowing up. Win the battle and their wrecks are salvaged for credits and supplies (boarding them comes in part 6). Right-click a wreck to finish her off.
- **Three ways to win the space stage** (any one does it, as well as destroying everything):
  - **Break their flagship:** cripple or destroy it and their fleet runs. Its escorts soak up to 60% of the hits aimed at it while they're close, so deal with them first.
  - **Hold orbit:** keep your ships alone in the orbit zone in front of the planet for 45 min (loose), 75 min (medium) or 2 h (heavy).
  - **Drop the planetary shield:** destroy its projector and the way to the surface is open.
  - When they attack your worlds, they win by holding your orbit for 40 minutes.
  - Sgt Hunker radios in each one ("Bridge hit on their flagship! The clankers are running, sir!", "We own the sky over Felucia, sir! Orbit's ours.", "Planetary shield's down over Felucia! The door's open, sir!").
- **Battle screen:**
  - **Objectives panel** under the title, with a progress bar for each goal; click one to look at it.
  - The **orbit zone** is drawn on the map with who holds it and a progress ring.
  - The **defence tier** under the title, flagships with a gold badge and how much their escorts soak.
  - **Visible damage:** fires as the hull goes and on knocked-out hardpoints, glowing hull breaches with a burst of sparks, smoke off crippled ships, engines going dark.
  - A **planetary shield** bubble around the planet that flares and fades when its projector goes down.
  - **Follow camera:** F, or the follow button on the ship card and the command wheel.
  - The ship card lists the ship's hardpoints with their health.
- **Auto or hands-on:** Auto now runs the whole fleet (a commander moves ships into the orbit zone, goes for the flagship's escorts and then its bridge, aims at hardpoints and fires abilities). Orders you give by hand stand until they're done. With Auto off it's all yours; ships still shoot what's in range. Veteran droid crews aim for your guns and engines.
- **Developer menu:** a Space Test section: a throwaway battle against a loose, medium or heavy world with a small, standard or big fleet. The battle map gets a **SPEED** button (1x, 10x, 60x, 300x) in test battles. Nothing is kept and test battles are never saved.

## v0.21 (Dec 18): Quieter radio, rank insignia, 3D ships in space battles
- **Radio** is much quieter: the key-up click is about 12 dB down (it was blaring) and the static under transmissions about 11 dB down.
- **Armoury guide stays put:** the dialogue box under Rook (and Hunker) now has a fixed size, so a long line no longer squashes the 3D view and makes him jump when you click a class or a clone.
- **Rank insignia from the tracker:** the same badges as the clone army tracker (chevrons, bars, squares, diamond, star, sabers; Privates have none) now sit beside the RANK and NEXT RANK names in a clone's panel, on the corner of each Armoury card, and next to the highest rank aboard in a ship's drop-down. Long rank names shrink to fit, or go onto two lines (Warrant Officer).
- **Space battles:** the ship pictures in the fleet strip at the bottom are now small 3D models of each ship. The selected (or hovered) one turns slowly; the rest hold still so big fleets stay smooth.

## v0.20.1 (Dec 18): Radio sound
- Casper picked **radio B** (walkie-talkie). It's now slower and longer (about a second: a soft hiss, the key-up click, a squelch that swells in and settles), and faint **open-channel static** plays under every transmission, fading in and out with it. The other three options are gone.
- Developer menu: "Radio sound" plays it.
- To do: an **intel overhaul** later (intel going stale, a Bothan contact in the hub).

## v0.20 (Dec 18): Orders menu, hidden intel, catch-up radio
- **Ship rows fit their text:** the side-panel rows now grow with what's in them, so the yellow status line ("Orbiting Corellia", "? AWAITING ORDERS") no longer runs out of the frame. Long names get "…".
- **Orders menu:** click a ship that's flashing at the edge of a hostile world and a big menu opens in the middle of the screen: **Pass through**, **Scout**, **Siege** or **Wait**, each with its own drawn icon (ship slipping past, macrobinoculars, landing arrows on a planet, hourglass), what it does and why it's greyed out if you can't pick it. The ship doesn't move on until you choose. Keys 1 to 4 pick, Esc is Wait. The old buttons in the side panel are gone; a **Give orders** button reopens the menu.
- **Wait:** lets go of the ship and Commander Minks radios back ("Roger, Commander. Mixoo-1 will wait for further instructions." and others). The ship stops flashing, shows "◷ waiting" on the map, and can still be found by the enemy.
- **Hidden intel:** enemy worlds no longer show their numbers. Droid figures on the map show **?** and the side panel says Ground forces / Warships / Commander: unknown until you know. 25% intel shows ground forces, 50% warships, 75% their commander, 100% their weak spots. An intel bar shows how far you are.
- **Buy intel:** Bothan spies sell +50% intel on any enemy world from its side panel (150 credits, 300 for the fortified worlds). Or scout it with a small ship as before. Your own worlds, worlds where your troops stand and worlds where your ships sit are always known.
- **Click a transmission** to fly the camera to where it happened (a ▸ VIEW tag shows when it's about a world).
- **More radio calls:** Pte Vale (or Chime) for new clones at a dock, Pte Torque for finished buildings and ones that broke down, Pte Pike for men out of the infirmary or med bay, Sgt Hunker for couriers with ship parts and new ARC-170 squadrons, Vale for bought intel. Each speaker's typing blips have their own pitch.
- **Catch-up after being away:** what happens while the game is closed is saved up. When you come back, Commander Minks welcomes you back and the team runs through the big things over the radio (losses and captures first, repeats grouped: "3 new clones came in through the docks while you were away"). These wait until the welcome-back panel is closed.
- **Radio sound:** 4 made-up radio clicks to choose from (two-tone squelch, walkie-talkie click and hiss, holo-comm warble, digital data chirp). Switch between them in the developer menu.
- **Help library:** "Sieges" became **Hostile worlds** (pass through, scout, siege and wait explained), plus a new **Scouting and intel** topic. Reading the map and Transmissions were updated.
- **Developer menu:** an Orders & Radio section: put a ship at the edge of a Separatist world, fake a catch-up, switch the radio sound, dock and building calls.

## v0.19 (Dec 18): Transmissions, core worlds, tidier side panel
- **Transmissions** (XCOM 2 style): while you're zoomed in on the holotable, your team radios in at the top of the screen with their portrait and name plate. The lines change each time:
  - Commander Minks: ships arriving ("Sir, we've arrived at Corellia", "Sir, Steadfast has made it to Corellia" and more), ships holding at a hostile system, worlds taken, lost or freed.
  - Lt. Rook: droids massing, fleets launching, counter-attacks, ambushes, generals down.
  - Sgt Hunker: space battles starting, joined, won or lost, new ships, ship reputation.
  - Cpl Tessek: scouting finished or spotted.
  - If a speaker has fallen, the next of the team takes over. Zoomed out or in another screen, messages wait (up to 2 minutes) and you get the short note at the bottom instead.
- **Ships waiting for orders** slowly flash gold and blue on the map (with "? orders") and in the side panel.
- **Selection rings:** clicking a ship highlights it and puts a small, thin, steady ring around its world. Clicking the world gives the big gold ring as before.
- **Intel console:** the intel list is now a small terminal at the bottom of the side panel (mono font, timestamps, new lines type themselves out, blinking cursor). Ship arrivals and every radio message are logged there too.
- **Map colour key** moved out of the side panel into the help library (new topics: Reading the map, Core worlds, Transmissions and intel).
- **Separatist core worlds** replace the 5 "strongholds": **Geonosis** (droid foundries), **Raxus** (Separatist Parliament), **Muunilinst** (Banking Clan vaults). Take all three to win. Each one taken weakens them: droid squads cost 50% more without Geonosis, offensives come a third less often without Raxus, their income drops 25% without Muunilinst. Kamino (clone production) and Coruscant (the Senate) are marked as the Republic's core worlds. Serenno and Mustafar stay heavily fortified.
- **Core worlds counter:** a hexagon and a number at the right of the war bar. Hover it for the list (held or taken, what each does); click one to find it on the map. Core worlds also have a small tag under their name on the holotable.
- **Planet side panel:** "REPUBLIC CONTROLLED" (or Separatist, Hutt, Unclaimed; "· YOUR COMMAND" on yours) at the top, then Region, Income ("+40 credits every 30 min"), Supplies, People, Defences and Core world in neat rows. Forces are grouped: In orbit, On the ground, Enemy forces.
- **Ship rows:** each ship shows a picture of its model, its class and how many are aboard. Click it for the drop-down: the ship spinning in 3D, the highest rank aboard, an **Open ship** button (a drawn ship icon instead of the old cog), its orders and a folding crew list. With nothing selected, the side panel lists all your ships; click one to fly the camera to it.
- **Developer menu:** a Comms section to fire test transmissions (arrival, droids massing, space battle, scout report).

## v0.18 (Dec 18): UI polish pass
- **Title:** a random story clone each time you start the game (no more rotation).
- **Story menu:** the story panel now really slides out beside the clone instead of popping in.
- **Armoury and Hangar:** the camera is in close on Rook and Hunker (head and chest), on a black background with LED strips. Talking to them in there gives their own Armoury and Hangar dialogue.
- **Tabs** no longer squash their text to a few letters on hover (Armoury, Army, ship sheet).
- **War progress bar:** its own slim strip under the top bar. Hover a colour to see whose it is.
- **? Help library** at the top left: topics on the left, how it works on the right. The controls hint at the bottom of the map moved in here.
- **Resources in mm:ss** replaces "+39 in 15:51". Hover it and a panel folds out with everything coming in and going out over the next 24 hours, each with a timer.
- **New icons**, picked by Casper: credits (the Republic credit sign in a hexagon), supplies (stacked crates), timer (hourglass), pause (bars in a hexagon), and centred I/II/III perk nodes.
- **Top bar:** the Armoury button is now **Logistics** (the Armoury is still under Army). The war-clock speed button moved into the developer menu.

## v0.17 (Dec 17): Test battles
- **Test battle** in the developer menu: choose how many Infantry, Military Police, Medics, Spotters and Snipers (up to 8), their rank (which sets their perks), 1 to 4 droid squads, and defence or siege. Then fight it yourself or auto-resolve it.
- Test battles use throwaway clones: no XP, wounds, deaths or service records reach your campaign.
- Casper approved the perks as they are (v0.15).

## v0.16 (Dec 17): Developer menu
- **Developer menu** (F10, or **DEV** in the command room's top bar). Its buttons fire events right away so you can test them:
  - Time: speed 1x/2x/5x/10x, skip 1 hour, 6 hours or a day.
  - Separatists: droid raid on a garrisoned world, their next offensive now, rebel trouble, a broken building.
  - Space: a space battle where your first ship is, escape pods from a ship lost in a live battle, pods landing on a friendly world or captured on a droid world.
  - Pirates and Hutts: pirate hail, boarding party, debt collectors, stopped and searched.
  - Troops: +5 XP to everyone, wound one, KIA one, heal everyone, finish the docks and infirmaries.
  - Credits and story: +1000 credits, +100 supplies, the supply drop again, Minks's check-in.

## v0.15 (Dec 17): Classes and perk trees, KIA sync
- **Classes:** every clone has a class from his tracker role (no role = Infantry). Clones the tracker doesn't know can pick one in their panel.
- **Perk trees:** three perks per class, one per rank (Lance Corporal, Corporal, Sergeant), unlocked in order from the trooper panel. Cards show a gold ★ PERK tag when one is waiting.
  - Infantry: Drilled, Shoulder to Shoulder, Hold the Line.
  - Military Police: Steadfast, Close Quarters, Home Territory.
  - Medic: Field Stim, Not on My Watch, Pre-Battle Check-Up.
  - Spotter: Target Marked, Range Finder, Forward Observer.
  - Sniper: Steady Aim, Deadeye, Ghost.
- **Armoury > Classes:** all 14 classes with their perk-tree diagrams and the clones in each. Nine are marked "soon".
- **KIA sync:** with tracker sync on, the fallen go into the same file as promotions. The tracker (Update 2.5) marks them KIA with a red card. KIA clones don't rejoin from the tracker.
- Tracker Update 2.5: the button is now **Import from game**, KIA can be cleared in the edit form, and Military Police is a role.

## v0.14 (Dec 17): Title cast and tracker sync
- **Main menu:** an XCOM-style character shot on the right. The story clones take turns, one every 8 seconds, half in shadow under a warm side light with a cold rim. Fallen clones drop out of the rotation.
- **Sync promotions to tracker?** A tick box on the difficulty screen (needs a linked tracker). With it on, every promotion of a tracker clone is written to `clone-army-promotions.json` next to your tracker export. Army > Promotions shows where the file is.
- **Clone army tracker Update 2.4:** Barracks > Backup and restore > **Import promotions** reads that file and updates the ranks. Promotions it already has are skipped, so you can import as often as you like.

## v0.13 (Dec 17): One-model bodygroups
- Unassigned clones now use a single model with every attachment as its own part (Casper's AllAttachments FBX). Parts are shown and hidden in code instead of switching between combo models.
- The trooper panel's bodygroups: Helmet, Binoculars (none/down/up), Backpack, plus **Hair** (16 cuts) and **Facial hair** (7 styles) when the helmet is off.
- New files: CHANGELOG.md and TODO.md.

## v0.12 (Dec 17): Bodygroups
- Garry's Mod-style bodygroups for unassigned clones in the Armoury trooper panel. Each clone's choice is saved, and he wears the same kit in battle.

## v0.11 (Dec 17): Unassigned troopers, the Memorial, music
- Every clone outside the story cast wears the plain **unassigned trooper** model. Story clones keep the 327th armour.
- **Wounded first:** the first time a clone goes down he's always only wounded. Only a clone who has been wounded before can die.
- **Memorial** tab in the Armoury. Fallen clones get a red KIA highlight in the roster.
- Pte Winks is renamed **Pte Chime** (old saves carry over).
- New music: hub ambience (`music_hub`) and a lo-fi title track (`music_menu`), both synthesised for the game.
- The guide camera in the Armoury and Hangar is closer (upper body).
- Fixed the editor warnings. One of them hid a bug in the war effort %.

## v0.10 (Dec 17): Armoury, Hangar, deaths
- **Armoury rework:** Lt. Rook is the only guide, and the cards are 3D headshots. Clicking a clone slides in his panel: 3D model with his LEGO photo, rank and next rank, role, service record as a backstory, and your own notes.
- **Hangar:** the Ships tab, with Sgt Hunker as the guide.
- **Clones can die** in ground battles. Dead story clones leave the hub, the others mourn for 2 days, and Minks has a memorial talk. Wounded clones tell you how it hurts.
- **Story tab:** live idle-animated models. A story panel slides open beside the clone you click, with chapters, a tip for the next one and a Talk button. A relationship guide on the right.
- **Ship recall:** ships in a battle can be sent away after a 15-minute regroup. Siege clocks wait until the space battle is won.
- Kaela removed. The cast is now **Dawnbreaker Company**, a company of the 327th, with its own lore.
- The 327th ARF trooper model (Tessek and ARF-role clones). Tessek, Sully and Torque are in the hub.
- When someone chimes in during a dialogue, their name and face appear on the plate. The module list scrolls.

## v0.9 (Dec 17): Story clones
- Cast: Commander Minks, Lt. Rook (ARC), Sgt Hunker (pilot), Cpl Tessek, Pte Vale, Pte Winks, Pike (medic), Sully, Torque.
- Hover them in the hub for a name tag, click to talk. The chunky dialogue box shows a live 3D portrait and replies with arrows/Enter/click.
- Storyline chapters, lore questions, small talk, relationships, and Minks checking in every 6 hours.
- **Story menu:** war effort %, story %, and relationship and plot progress per clone.
- **Difficulty:** Acolyte, Warrior, Master, Lord.
- Kenney UI pieces (bars, panels, cursor, font).

## v0.8 (Dec 17): Command wheel and economy
- Zero Company-style **command wheel** in space battles.
- **Reinforcements** join running battles. Enemy crews gain veterancy.
- Armoury as its own screen, with the pilot and ARC helpers, sorted by company/platoon/detachment.
- **Supplies** as a second currency: building upkeep, broken buildings, branded parts, Hutt loans and debt collectors.
- **World reputation**, with talks to win worlds over.
- Chunky blue Empire-at-War style UI. Fixed the DEV speed crash and the empty ship-order boxes.

## v0.7 (Dec 17): Ship manager
- Ship screen: paint, crew, hardpoints, modules, med bay and service record.
- RTS-style space battle HUD, defence plans, and unique ship abilities.

## v0.6 (Dec 17): Space war
- Live real-time space battles. **3-stage sieges:** space battle, landings, then the counter-attack.
- Fleets, escape pods, pirates hailing and interdicting, and new ship models.

## v0.5 (Dec 16): Veterans and real time
- Trooper XP and promotions, daily supply drops, Separatist generals, station bounties, and Jedi on loan.
- Real-time war: credits every 30 minutes, offline catch-up, and a weekly pause.
- Hutts, space stations and shops, the Army screen, and a faction progress bar.
- Live capture countdowns, droid holdouts and counter-attacks. Docks pick arrivals at random.

## v0.4 (Dec 16): Battlefront-style menus
- Battlefront II-style menus and title tiles, synthesised sounds, and music.
- The Venator and new ships, and the Ship Factory.
- Fixed the editor crash on first import (textures compressed on the CPU).

## v0.3 (Dec 16): The galaxy
- A big Clone Wars galaxy on the holotable, with slower planned Separatist offensives.
- A detailed command room and smoother animations.

## v0.2 (Dec 16): 3D and the campaign story
- Holotable model, 327th trooper models and textures, holo-trooper map markers.
- 3D top-down battles with planet terrain and code-animated troopers and droids.
- Story: the Mixoo-1 rescue, the tutorial fight, Anaxes as home world, autosave.

## v0.1 (Dec 16): Starter project
- Visual novel scenes, the holotable campaign, grid battles, and the clone army tracker import.
