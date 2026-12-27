# What has to exist in Roblox before the shop can sell

The list is `tools/products/list.json` (49 items: names, prices, texts, most important first) with a picture for each in `tools/products/icons/`. Both are made from the game by `tools/products/list.luau` and `icons.cjs`; make them again after a change of prices, names or limited items.

`tools/products/create.py` creates them all and writes their numbers into `src/shared/content/Products.luau`. An item without a number is not shown in the public shop. Create one first (`--only=essence500`), look at it on the Creator Hub, then the rest. **Nothing has been created yet; it needs Feras's go-ahead and a key made in Feras's account.** `python3 tests/shop/products.py` tries it against a pretend Roblox.

- The numbers belong to one experience, so use the one that will be public.
- VIP is a pass, bought once; everything else is a developer product. Leave free trials off.
- Keep looks **unlisted** (not for sale outside the game): Roblox lets a product be bought again and again, and only our shop knows what a player already owns. VIP and the Essence packs may be listed later.
- Roblox cannot delete a product, only take it off sale. Prices can be changed.
- Before real sales, one purchase of the cheapest pack has to be checked in the published game: Roblox's window, the Essence, and that it is still there after rejoining.
- Limited items: `LIMITED` in `content/Looks.luau` names the two or three on sale. To swap them, change that line, make the list again and run `create.py` again: it only creates what is new. Morning Tide, Gilded Stone and Rose Wind are drawn and waiting. The free Founder looks are given out until `FOUNDER` is set to false.
- Also needed: the Roblox group's number (`GROUP`) and `LAUNCHED = true` at the public launch, in the same file.
