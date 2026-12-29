# Lobby

Where players arrive, and the door to everything else. This file says where things are; what they do is defined in the file named in each row.

## Layout
A round plaza about 200 studs across. The four temples stand on its edge: Emberhold (Fire) north, Skyhaven (Air) east, Tidewatch (Water) south, Stonereach (Earth) west. Between Tidewatch and Stonereach the plaza opens onto the Event Ground. 30 players per server; Roblox starts more servers as needed. A new player arrives after the prologue; everyone else spawns at the centre.

## Plaza stations (seven)
| Station | Where | What it does | Defined in |
|---|---|---|---|
| The Great Bell | Centre | Spawn point. Rings, showing the player's name, when someone in the server finishes the story | story.md |
| Set Table | Beside the Bell | Build and name the two sets; preview each skill on a small dummy | fight.md |
| Battle Gate | North-east | Six pads. **Quick Match:** the game finds opponents with the same number of sets, in the mode the player chooses. **Four challenge pads** (Duel, 2v2, 3v3, Brawl): stand on one to fight whoever else stands there, with no matching; each pad shows its places and who is on them. **Versus PC:** starts at once | modes.md |
| Story Gate | North-west | Opens the chapter map and shows the next temple's gate as a progress bar | story.md |
| Guardian Gate | South-east | Choose a Guardian and a level, alone or with the party; shows the fastest clear times | modes.md |
| Market | East | Everything sold for Robux, with a mirror to try on any look, owned or not. One pedestal holds the limited items. The VIP chest stands here | shop.md |
| Event Ground | South-west, a wide open field outside the plaza wall | Empty: grass and a ring of standing stones. Players can walk and emote there | |

## Inside each temple (three)
| Station | What it does | Defined in |
|---|---|---|
| Altar of Skills | Try any skill or ultimate of that element on a dummy, and buy it with Essence; buy the element itself if not owned | progression.md |
| Mentor | Stands by the door and gives that element's tips; for players whose first element this is, starts the next story chapter | story.md |
| Guardian's Roost | Dark and still until the player wakes that temple's Guardian in the story, then alive with the Guardian resting there | story.md |

## The Play button
A green Play button is always on screen in the lobby. It opens Quick Match from anywhere, so nobody has to walk to the Battle Gate to be matched (modes.md). For a player with fewer than 15 fights played the button pulses and the mentor's first tip points at it, because in the simulation beginners won 26% of battles on the challenge pads against 46% in Quick Match. A player with fewer than 15 fights who steps onto a challenge pad sees one line: "No matching here. Press Play for a fair fight."

## Menu
Everything above is also in a menu reachable from anywhere in the lobby, so walking is optional: Play (Quick Match, repeating the last mode), Sets, Skills, Story, Guardians, Shop, Quests (today's three), Profile (looks worn, stats), Settings (controls layout, effects quality, reduce flashes, show standard effects on opponents, sound). Today's three quests also show as a small card on the lobby screen.

## Choice Room
A small separate room, seen once by a new player before the lobby: four fighters demonstrating the elements and a dummy to try them on (progression.md, first five minutes).
