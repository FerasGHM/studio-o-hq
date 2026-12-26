# What has to exist in Roblox before the shop can sell

Create these in the game's Creator Hub page (Monetization), then put the number Roblox gives each one in the place named in the last column. An item whose number is 0 is not shown in the shop. Nothing here has been created yet.

- **Listed** items can also be bought on Roblox's own pages, outside the game. Looks and the emote pack are **Unlisted**: Roblox lets a product be bought again and again, and only our shop knows what a player already owns.
- VIP is a pass, bought once. Leave free trials off.
- Also needed: the Roblox group's number (`GROUP` in `content/Looks.luau`) and the last day of sale of the limited items (`LIMITED_UNTIL`, same file). Without that date the limited items are not sold.
- Looks are created only when they are drawn (`READY` in `content/Looks.luau`).

| Item | Worn as | Robux | Create as | Number goes in |
|---|---|---|---|---|
