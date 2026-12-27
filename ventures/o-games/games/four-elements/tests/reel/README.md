# Filming fights for TikTok and Instagram

A file of its own that stages fights with the game's real rules, moves, effects and arenas and shows them upright (9:16), with nothing written on the picture. The game contains none of this. Never publish the file and never save it to Roblox.

What is filmed stands in `takes.luau`: the 12 ultimates, two duels that end in a knockout, three free fights of the computer players, a 12-fighter brawl from two views, and five arenas. About 6 minutes of film, 8 with the pauses.

1. `rojo build tests/reel/reel.project.json -o build/Reel.rbxl`, open it in Studio.
2. Make the game's picture upright, as tall as the screen allows: the device emulator with a phone held upright, or a custom device of 1080 x 1920. Studio's quality level at the highest (Settings, Rendering, Edit Quality Level 21).
3. A first try with one take: `workspace:SetAttribute("Only", "ult-Leviathan")` in the command bar, then Play. Each take begins with one pink picture, about 5 s after its arena appears.
4. Then everything: `workspace:SetAttribute("Only", "")`, start the recording (60 pictures a second, sound is not needed), Play, and wait for `REEL ALL DONE` in the Output. `Only` also takes a list, such as `"duel,brawl"`.
5. Keep the Output lines that begin with `REEL`: they say what happened when, and the sound is laid by them.

The sound is made afterwards, because the game's sounds and songs may only be used inside Roblox.

`lune run tests/reel/check.luau duel` plays takes without Studio and says which moves landed and how much of the time both fighters are in the picture.
