# Your own music (never uploaded)

Drop a track in this folder and the game plays it instead of its own:

- `music_hub.mp3` (or `.ogg` / `.wav`): the command room (hub)
- `music_menu.mp3`: the title screen

Everything in this folder except this note is in `.gitignore`, so copyrighted
music you use for yourself never goes to GitHub.

If you download a fresh copy of the game, this folder starts empty again. For a
spot that survives updates, use **DEV > Open my music folder** in the game: it
opens `user://music` in your app data (on Windows
`%APPDATA%\Godot\app_userdata\Republic Strategist\music`). A file there wins over
one here.
