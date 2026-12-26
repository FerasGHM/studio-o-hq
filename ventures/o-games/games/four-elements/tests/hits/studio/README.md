# The bot fights in Studio, recorded

Players and bots fight by themselves, one random fight of 40 s after the other. Each player's screen has the same
judge as `tests/hits`, and shows the round and the second at the bottom, so a fault in the list is easy to find in the
video. It is a file of its own: never publish it and never save it to Roblox.

1. `rojo build tests/hits/studio/hits.project.json -o build/Hits.rbxl`, open `build/Hits.rbxl` in Studio.
2. A usual connection: in the command bar `settings():GetService("NetworkSettings").IncomingReplicationLag = 0.1`
   (put it back to 0 afterwards).
3. Test, Clients and Servers: Local Server, 3 players, Start. Close nothing; the fights begin after about 10 s.
4. Record the whole screen with the three player windows side by side, at 60 pictures a second if possible, for at least 5 minutes: that
   is one time through duel, 2v2, brawl of 6, 3v3, duel, brawl of 12. The players only have to be visible, nobody presses anything.
5. Copy the server window's Output, all lines that start with `HITS`, into a text file. Red lines too.
6. Stop the test and close the file without saving.

Other fights: `workspace:SetAttribute("Seed", 2)` in the command bar before starting.
