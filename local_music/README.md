# Your own music (never uploaded)

Drop a track in this folder and the game plays it instead of its own:

- `music_hub.mp3` (or `.ogg` / `.wav`): the command room (hub)
- `music_menu.mp3`: the title screen
- a file named like any track in `assets/audio/music/` (`music_dawnbreaker`,
  `battlefront`, `the_chase`...): it plays instead of that track. For
  `music_dawnbreaker`, Dawnbreaker Company's theme, cut your file so it starts
  a couple of seconds before the tune you want: the fade-in over the gunship
  ride takes 2.2 seconds.

Which track plays in which kind of battle is in `data/music.json`.

Everything in this folder except this note is in `.gitignore`, so copyrighted
music you use for yourself never goes to GitHub.

If you download a fresh copy of the game, this folder starts empty again. For a
spot that survives updates, use **DEV > Open my music folder** in the game: it
opens `user://music` in your app data (on Windows
`%APPDATA%\Godot\app_userdata\Republic Strategist\music`). A file there wins over
one here.
