# Filming fights for TikTok and Instagram

A file of its own that stages fights with the game's real rules, moves, effects and arenas and frames them for an upright picture (9:16), with nothing written on the picture. The game contains none of this. Never publish the file and never save it to Roblox.

What is filmed stands in `takes.luau`: the 12 ultimates, two duels that end in a knockout, three free fights of the computer players, a 12-fighter brawl from two views, and five arenas. 24 takes, about 5 minutes of film.

1. `rojo build tests/reel/reel.project.json -o build/Reel.rbxl`, open it in Studio, highest quality level.
2. The picture may be wide (such as the emulator's hd_1080, 3840 x 2144): only its upright middle is used, and the views are framed for that. A truly upright picture works too, if it is not smaller than 1080 across.
3. In the command bar: `workspace:SetAttribute("Step", true)`, and for a first try `workspace:SetAttribute("Only", "ult-Leviathan")`. Then Play.
4. Each take, once its arena stands, prints `REEL READY <take>` and waits. Start the recording, then on the running server `workspace:SetAttribute("Go", "<take>")`. It begins with one pink picture and ends with `REEL DONE <take>` after 9 to 27 s; stop the recording and save it as `<take>.mp4`. The next take gets ready by itself.
5. For everything: `Only` back to `""`. It also takes a list, such as `"duel,brawl"`. At the end the Output says `REEL ALL DONE`.
6. Keep the Output lines that begin with `REEL|` in `reel.txt`: they say what happened when, and the sound is laid by them.

`python3 tools/reel/cut.py <folder with the recordings> reel.txt <sounds> <out>` makes the finished upright videos.

The sound is made afterwards, because the game's sounds and songs may only be used inside Roblox.

`lune run tests/reel/check.luau duel` plays takes without Studio and says which moves landed and how much of the time both fighters are in the picture.

`tools/reel/edit.py` joins the best pieces of several takes into one video; `tools/reel/edits-2026-12-27.json` is the list used for the first nine.
