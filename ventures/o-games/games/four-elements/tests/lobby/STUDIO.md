# Lobby: what to check in Studio

Build with `rojo build places/lobby/default.project.json -o build/lobby.rbxl`, open, Play. Saving is off in Studio, so every run starts as a new player.

1. **Console**: no red lines from start to plaza.
2. **Choice Room**: screenshot at the start; tap each element on the left, use every button once, choose Water, two skills, one ultimate. The story place does not exist yet, so after "BEGIN" the plaza opens within 12 seconds.
3. **Plaza**: screenshots from the arrival point, from the top of the Bell's steps towards each temple, at each Guardian's Roost, at the Battle Gate, the Market and the Event Ground. Things to look for: signs readable and not overlapping, nothing flickering where two surfaces meet, trees and roofs in the right place, water and grass where the ground is.
4. **Practice ring**: walk into the ring of any temple; buttons appear, the dummy reacts and heals. Walk out; they go.
5. **Menu**: open all six doors in the iPhone emulator (landscape). Nothing cut off, nothing under the notch.
6. **30 players on the weakest setting**: Settings, Effects, Low. Then paste this into the command bar on the **server** side, stand at the Bell's steps, turn a full circle and write down the frame rate (Shift+F5). Needs 30 or more.

```lua
local body = game.ReplicatedStorage.Rigs.Body
for i = 1, 29 do
	local m = body:Clone()
	m.Name = "Crowd" .. i
	for _, p in m:GetDescendants() do if p:IsA("BasePart") then p.Anchored = false end end
	m.Parent = workspace
	m:PivotTo(CFrame.new(math.cos(i) * 45, 6, math.sin(i) * 45))
	task.spawn(function()
		while m.Parent do
			m.Humanoid:MoveTo(Vector3.new(math.random(-80, 80), 0, math.random(-80, 80)))
			task.wait(math.random(2, 5))
		end
	end)
end
```

7. **Load time**: seconds from Play to the Choice Room, and from BEGIN to the plaza, in the emulator.
8. **After the first check (26 Dec)**: the X on every window; the message and the quest card side by side on a phone; "BATTLE GATE" clear of the swords, no two spot names on top of each other from the Bell; the player's whole fighter visible in the Choice Room; Skystep and Ember Rush across the room keep the element; the Water, Fire and Air colours no longer burnt out; the tree crowns smooth; the mentor's name visible from each temple's door.
9. **After the children's first test (26 Dec)**, all on the iPhone emulator: from the Bell's steps, every one of the 12 battle spots visible and its sign readable; walk onto each; step on Brawl alone and see the START button; with a second player, only the first one has it and the sign names them. The menu: six doors, the arrow back from every deeper screen, the shop included. POWERS: tap Skill 1, then another skill, and only Skill 1 changes.
10. **The guide**: a new player reaches the plaza and is offered it. Menu, HOW TO PLAY: do all seven steps with the touch buttons. Look for: the dummy walks up and attacks in "Hold GUARD" and in the combo step, the DASH button turns into ESCAPE, the ultimate's scene ends with the camera back behind the player, the card never covers a button, the camera always turns to the dummy (walk past it and round it), and no gate, tree or altar gets in the way. Then SKIP in the middle of a combo: the player can walk at once.
11. **The simpler lobby (27 Dec)**, iPhone emulator. On arrival, without moving: the four boards 1v1, 2v2, 3v3 and FREE FOR ALL readable, the stage between them with every figure; names and prices readable from about the book. On a phone no button covers a board. No Story Gate, Guardian Gate, sleeping Guardian or Market anywhere. Walk to each figure: one button TRY with its name, and the shop opens on it. Step on one pad of each colour: a line appears over that pad only, and goes when you step off. Under the limited figures the ring round the stand is gold. From the arrival point, wait 30 seconds: the figures change; beside one of them they stay. Walk to the big book: READ THE GUIDE opens six pages, and no text is cut off; PRACTISE ON A DUMMY on the first page starts the practice. The mentor's card and the guide are never on the screen together. After the practice and after a fall off the edge you stand at the same arrival point.
