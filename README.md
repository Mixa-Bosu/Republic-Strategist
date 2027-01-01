<p align="center">
  <img src="docs/img/banner.jpg" alt="Republic Strategist: clones in a trench on Mimban, droids coming out of the fog" width="100%">
</p>

<p align="center">
  <a href="#play-it">Play it</a> ·
  <a href="#the-regiments">The regiments</a> ·
  <a href="#progress">Progress</a> ·
  <a href="#main-story">Main story</a> ·
  <a href="#side-stories">Side stories</a> ·
  <a href="docs/GUIDE.md">Player's guide</a> ·
  <a href="CHANGELOG.md">Changelog</a>
</p>

A Clone Wars strategy game about one small ship and the clones aboard her. You command what's left of Dawnbreaker Company from the *Mixoo-1*. Plan the war on the holotable, land your men and fight it out turn by turn, take on fleets in orbit, then walk the decks in between and get to know the people you keep sending down there.

They can die, by the way. Their mates will talk about it.

It goes with my [Clone Army Tracker](https://github.com/Mixa-Bosu/clone-army-tracker): add a figure from your shelf and he shows up in the game with his rank, his role and his unit. No collection? Kamino sends you men instead.

<p align="center">
  <img src="docs/img/landing.webp" alt="A gunship lands on Geonosis and the clones jump out" width="100%">
</p>

<table>
  <tr>
    <td width="50%"><img src="docs/img/screens/table.jpg" alt="The holotable"><br><b>The holotable.</b> The whole galaxy, and a war that only moves while you play.</td>
    <td width="50%"><img src="docs/img/screens/battle.jpg" alt="A ground battle on Mimban"><br><b>Ground battles.</b> Cover, overwatch, and droids you can't see until somebody spots them.</td>
  </tr>
  <tr>
    <td><img src="docs/img/screens/space.jpg" alt="A space battle"><br><b>Space battles.</b> Fly the fleet yourself, or leave it to your captains and go for a walk.</td>
    <td><img src="docs/img/screens/fighter.jpg" alt="A V-19 Torrent over Geonosis"><br><b>Your own fighter.</b> Hunker has a V-19 for you in the hangar. He would like it back in one piece.</td>
  </tr>
  <tr>
    <td><img src="docs/img/screens/story.jpg" alt="A story scene on Mygeeto"><br><b>Story scenes</b> play out around you, from the corner of the room or through your own eyes.</td>
    <td><img src="docs/img/screens/cards.jpg" alt="Three clones at the card table"><br><b>Cards in the mess.</b> One of them is bluffing. Usually Rook.</td>
  </tr>
</table>

## Play it

1. Get **Godot 4.8** (the standard version, not .NET) from [godotengine.org](https://godotengine.org/download).
2. Press the green **Code** button up there, then **Download ZIP**, and unzip it.
3. In Godot, press **Import** and pick `project.godot` in that folder. The first time takes a while, there's a lot of armour to unpack.
4. Press **F5**.

The opening teaches you the game. If you get stuck, press **?** in the game or open the [player's guide](docs/GUIDE.md).

## The regiments

Your own clones can wear most of these, in every class, once you've earned it. The quotes are straight from the game.

<!-- New regiment? Copy a <td>...</td> block. The picture goes in docs/img/regiments/, 1200 x 675. -->

<table>
  <tr>
    <td width="50%" valign="top">
      <img src="docs/img/regiments/77th.jpg" alt="77th Expeditionary Fleet">
      <h3>77th Expeditionary Fleet</h3>
      <i>"A Venator, a frigate, and a regiment with something to prove."</i><br><br>
      Yours. They're the ones who came to get you, and Dawnbreaker Company is one of theirs. Minks, Rook, Hunker and the rest of the crew each wear it in their own paint.<br><br>
      <b>Armour:</b> from the start
    </td>
    <td width="50%" valign="top">
      <img src="docs/img/regiments/38th.jpg" alt="38th Armoured Division">
      <h3>38th Armoured Division</h3>
      <i>"If you hear banging, that's normal."</i><br><br>
      Commander Bulwark is a cheerful man who loves his tanks a little more than his crews. You meet him on Umbara, in the mud, in front of a wall.<br><br>
      <b>Armour:</b> when Bulwark trusts you
    </td>
  </tr>
  <tr>
    <td valign="top">
      <img src="docs/img/regiments/496th.jpg" alt="496th Special Environment Battalion">
      <h3>496th Special Environment Battalion</h3>
      <i>"My console got colder. I'm sure it did."</i><br><br>
      They get the worlds with the worst weather, and Commander Greystar has never once called it cold. They hold the ice on Mygeeto. Novastone Company, their climbers, are in the same picture.<br><br>
      <b>Armour:</b> when Greystar trusts you
    </td>
    <td valign="top">
      <img src="docs/img/regiments/91st.jpg" alt="91st Headhunters Company">
      <h3>91st Headhunters Company</h3>
      <i>"They don't say hello. They just start listening."</i><br><br>
      Riders and scouts, and the droids never know they're coming. Commander Talon gives you a name and a place, and for him that's a long talk. Look for them on Saleucami.<br><br>
      <b>Armour:</b> when Talon trusts you
    </td>
  </tr>
  <tr>
    <td valign="top">
      <img src="docs/img/regiments/50th.jpg" alt="50th Saberjowl Regiment">
      <h3>50th Saberjowl Regiment</h3>
      <i>"Bad line. Their antenna's in a tree."</i><br><br>
      Jungles, swamps and very long walks. Commander Myre has done every rotten job on foot there is, and won't talk about any of them. They're on Utapau.<br><br>
      <b>Armour:</b> when Myre trusts you
    </td>
    <td valign="top">
      <img src="docs/img/regiments/100th.jpg" alt="100th Clone Company">
      <h3>100th Clone Company</h3>
      <i>"He's in there. Quietly, if we can."</i><br><br>
      Black, white and the odd playing card. Sergeant Deuce is a man short on Umbara, and he's going in for him whether you come along or not.<br><br>
      <b>Armour:</b> once you've helped them
    </td>
  </tr>
  <tr>
    <td valign="top">
      <img src="docs/img/regiments/83rd.jpg" alt="83rd Chemical Warfare Regiment">
      <h3>83rd Chemical Warfare Regiment</h3>
      <i>"When a street's clear, sir, we go down it and open the windows. Two men to a house."</i><br><br>
      Miasma Company: gas, respirators, ponchos of real moving cloth and a gunship with teeth. Six of them are already painted and talking. Their own story comes later.<br><br>
      <b>Armour:</b> comes with their story
    </td>
    <td valign="top">
      <img src="docs/img/regiments/high-command.jpg" alt="Republic High Command">
      <h3>Republic High Command</h3>
      <i>"The General Staff argues about maps all day. I'd rather be out there with your men."</i><br><br>
      General Cross in red, Commodore Tallis in blue. They call with orders, you decide which ones you've got time for.<br><br>
      <b>Armour:</b> theirs, hands off
    </td>
  </tr>
</table>

*Models textured by Mixa, on AussiWozzi's clone models. A few more skins are hidden around the ship. You'll have to look.*

## Progress

Day one, and now:

<table>
  <tr>
    <td width="50%"><img src="docs/img/screens/then_table.jpg" alt="The first holotable, with bowling pins standing round it"><br>The first holotable. Those are clones.</td>
    <td width="50%"><img src="docs/img/screens/now_table.jpg" alt="The war room today"><br>The same table today.</td>
  </tr>
  <tr>
    <td><img src="docs/img/screens/then_battle.jpg" alt="The first battle, flat squares and triangles"><br>The Battle of Geonosis, 16 December.</td>
    <td><img src="docs/img/screens/now_battle.jpg" alt="A battle on Mygeeto today"><br>Holding a stronghold on Mygeeto, 28 December.</td>
  </tr>
</table>

<!-- New milestone? Add a row above "Now". Dates and versions are in CHANGELOG.md. -->

| | Version | What went in |
|---|---|---|
| **16 Dec** | 0.1 to 0.5 | The first version: a holotable, a flat grid and some triangles. By the evening the battles were 3D and the whole galaxy was on the table. |
| **17 Dec** | 0.6 to 0.17 | Space battles. The crew got names, the Armoury opened, and clones could die. |
| **18 Dec** | 0.18 to 0.42.1 | Fighter squadrons, admirals, orbital defences and boarding. Ground combat rebuilt with real cover, dashes and overwatch. |
| **19 Dec** | 0.42.2 to 0.44.1 | Proper ground, rocks and buildings under the battles. Most of the regiments above were painted around now. |
| **20 Dec** | 0.45 | You can get out of the chair: the war room on foot, a bunk room, and the crew in their own paint. |
| **21 Dec** | 0.46 to 0.54 | The war stopped running in real time and started waiting for you. Saves, the gunship ride, a cockpit, a medbay, and the first four chapters of the story. |
| **22 Dec** | 0.54.1 to 0.105 | The ship rebuilt, with a crew that walks around it, eats and gossips. Space in full 360, bigger battlefields with missions, perks, droidekas, droids that hide, and fights beside other regiments. |
| **23 Dec** | 0.106 to 0.146 | Bases, prisons, siege guns and cities, each three battles long. The regiment channels, ranks, the attack shuttle, and sound for nearly everything. |
| **24 Dec** | 0.147 to 0.172 | Every story scene moved into real 3D rooms. The missing crew, chapters 5 to 7, and the 83rd's armour. |
| **28 Dec** | 0.173 to 0.233 | Hunker's and Soi's stories, chapters 8 and 9 on Umbara, the ship as a hologram, and people who fall over properly. |
| **29 Dec** | 0.234 to 0.251 | Mimban and its trenches, rocket droids, Rook's story, a card table, a firing range, a fighter of your own, a title card for every chapter, a brig you can walk into, and a back door on Umbara. |
| **30 Dec** | 0.252 to 0.264 | Your own hands at the card table and the firing range, the menus in one look, a briefing in the hangar before the big missions, a second floor for the brig, guards who brace up when you walk by, clones who fire as they run, new lamps and signs through the whole ship, a mess hall, a firing range and a brig you have to put together yourself, and Rook's long way to command. |
| **31 Dec** | 0.265 to 0.267 | Christophsis gone over from end to end, books and training that take their time, dearer troopers, and droids that hide, duck, flank and throw smoke instead of standing there shooting. |
| **1 Jan** | 0.270 to 0.280 | The ship in the opening is a real Venator inside, and there is a briefing with the Admiral: the 77th gets ready to come and fetch you. A log of every story that isn't over, a memorial hall for the troopers you've lost, a casual chat with anybody aboard, expeditions, where your men go along with the other regiments and come home better at it, and more life aboard: windows on the world you are at, a red alert, a cleaning droid, a seat beside Hunker and a board for what you have won. |
| **Now** | | Polishing. Nothing new for a bit, just making what's there look, sound and play better. |
| **Later** | | The next chapters, the 83rd's story, a commando squad, and more worlds. |

Every single change is in the [changelog](CHANGELOG.md).

## Main story

You're an officer of High Command. The Separatists couldn't break you, so they put a chip in your head. Somebody built it, and you'd like a word.

No twists on this page, only where things stand.

<!-- New chapter? Copy the row above ???. Pictures are 480 x 270, in docs/img/story/. Keep the titles the same as in scripts/crew_file.gd. -->

|                                  | Chapter |
|---|:--|
| <img src="docs/img/story/01.jpg" width="230" alt=""> | ✔ **1. Aboard the Bastion**<br>The 77th got you out. Now everybody wants to know what's in your head, you included.<br><sub>In the game since 0.49</sub> |
| <img src="docs/img/story/02.jpg" width="230" alt=""> | ✔ **2. Boots on Anaxes**<br>One small ship, no fuel, and a droid outpost in the canyons. Then your first space battle, with Hunker talking you through it, and four turns to dig in before they want it all back.<br><sub>In the game since 0.49</sub> |
| <img src="docs/img/story/03.jpg" width="230" alt=""> | ✔ **3. The full scan**<br>Cider puts you under the big scanner. It takes every bit of power the ship has.<br><sub>In the game since 0.51</sub> |
| <img src="docs/img/story/04.jpg" width="230" alt=""> | ✔ **4. The logo**<br>There's a mark on the chip. Your patrols go from world to world asking who has seen it.<br><sub>In the game since 0.51</sub> |
| <img src="docs/img/story/05.jpg" width="230" alt=""> | ✔ **5. Three chairs**<br>Somebody has. He's 71, and he lives behind a blockade.<br><sub>In the game since 0.172</sub> |
| <img src="docs/img/story/06.jpg" width="230" alt=""> | ✔ **6. 1140 Prism Court**<br>An evening on Christophsis, a good chair, and a lift.<br><sub>In the game since 0.172</sub> |
| <img src="docs/img/story/07.jpg" width="230" alt=""> | ✔ **7. The docket**<br>What you brought home goes up on the holotable.<br><sub>In the game since 0.172</sub> |
| <img src="docs/img/story/08.jpg" width="230" alt=""> | ✔ **8. Cold Store Nine**<br>Nineteen of the 38th are behind a black wall on Umbara. Every night one of them says good night over the radio.<br><sub>In the game since 0.221</sub> |
| <img src="docs/img/story/09.jpg" width="230" alt=""> | ✔ **9. One item, awake**<br>A talk you've been waiting for.<br><sub>In the game since 0.221</sub> |
|  | **10. ???**<br>The game says thank you here, and lets you keep playing.<br><sub>On hold while the rest gets polished</sub> |

## Side stories

These open up as the crew get to know you. None of them are needed to win the war.

<!-- Same as above: copy a row, pictures in docs/img/side/. "Later" becomes the version it went in with.
     The quotes are the ones on the title cards (QUOTES in scripts/chapter_card.gd). -->

|                                  | Story |
|---|:--|
| <img src="docs/img/side/ante.jpg" width="230" alt=""> | ✔ **Pte. Ante, 100th Clone Company**<br><i>"I was winning."</i><br>Umbara. The 100th are a man short. Rook isn't asking whether he can come.<br><sub>In the game since 0.94</sub> |
| <img src="docs/img/side/you.jpg" width="230" alt=""> | ✔ **You, before all this**<br>The chip shakes a few things loose from your time in the Coruscant Guard.<br><sub>In the game since 0.96</sub> |
| <img src="docs/img/side/uro.jpg" width="230" alt=""> | ✔ **Capt. Uro's team**<br><i>"That's why it's in pencil, sir."</i> (Cmdr. Minks)<br>Utapau, with the 50th. Chime hears something on a channel that should be dead.<br><sub>In the game since 0.164</sub> |
| <img src="docs/img/side/looker.jpg" width="230" alt=""> | ✔ **Lt. Looker and Pte. Crowe**<br><i>"Nobody's told the guns."</i> (Sgt. Merrick)<br>Saleucami, with the 91st, who have found some footprints.<br><sub>In the game since 0.164</sub> |
| <img src="docs/img/side/hunker.jpg" width="230" alt=""> | ✔ **Sgt. Hunker and the Emberwake**<br><i>"Everybody laughs by the third day."</i><br>Why he has no hair, and which ship is to blame.<br><sub>In the game since 0.181</sub> |
| <img src="docs/img/side/soi.jpg" width="230" alt=""> | ✔ **Cpl. Soi and 2 Platoon**<br><i>"Four isn't a platoon."</i><br>Mygeeto, with the 496th. Three of his old mates are down there on the ice.<br><sub>In the game since 0.185</sub> |
| <img src="docs/img/side/rook.jpg" width="230" alt=""> | ✔ **Lt. Rook on Mimban**<br><i>"Cover's a bit thin."</i><br>Back when he was a private. He tells it, you play it. The second half is a long walk in the dark, through his own eyes.<br><sub>In the game since 0.239, the walk since 0.264</sub> |
| <img src="docs/img/side/starrs.jpg" width="230" alt=""> | **Cpl. Starrs**<br>Still out there somewhere.<br><sub>Later</sub> |
| <img src="docs/img/side/miasma.jpg" width="230" alt=""> | **Miasma Company, 83rd**<br>The men are painted and the gunship is ready. Now they need somewhere to go.<br><sub>Later</sub> |
|  | **The commandos**<br>A squad with tryouts of their own.<br><sub>Later</sub> |

## Your own figures, art and stories

Link your tracker export and the men on your shelf ship in through your docks. You can also swap in your own pictures, music and armour, and story scenes are plain text files you can write yourself. It's all in [MODDING.md](docs/MODDING.md).

## Credits

A free, unofficial fan game by Mixa. Star Wars and everything in it belong to Lucasfilm Ltd. and The Walt Disney Company, who have not made, approved or sponsored this game.

Clone and droid models by AussiWozzi and friends, music by [Luis Humanoide](https://www.youtube.com/channel/UCp7r4PJY4f81hQPAu_ghbjQ) and [Scott Buckley](https://www.scottbuckley.com.au), made with [Godot](https://godotengine.org). A few hundred more people made the rocks, ships, sounds and skies, and every one of them is in [CREDITS.md](CREDITS.md).
