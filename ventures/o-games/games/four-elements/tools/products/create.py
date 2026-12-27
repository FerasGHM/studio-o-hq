#!/usr/bin/env python3
"""Creates the shop's items in one Roblox experience and writes their numbers into the game.

  python3 tools/products/create.py <experience number>         says what it would do, changes nothing
  python3 tools/products/create.py <experience number> --go    creates what is missing

Needs an API key from https://create.roblox.com/dashboard/credentials with "Developer Products" and "Game Passes",
read and write, for that one experience. It is asked for without showing it, or read from ROBLOX_API_KEY; it is
never written anywhere. Delete the key afterwards.

What exists already, by name, is never created twice, so it can be run again after a failure. A product with another
price than ours is reported and left alone. Roblox cannot delete products, only take them off sale.
"""
import getpass, json, os, pathlib, sys, time, urllib.error, urllib.request, uuid

HERE = pathlib.Path(__file__).resolve().parent
GAME = HERE.parent.parent
BASE = os.environ.get("ROBLOX_API", "https://apis.roblox.com")  # tests/shop/products.py puts a pretend one here
KINDS = {  # kind: address, the name of its number, seconds between two writes (Roblox allows 3 and 5 a second)
    "product": ("/developer-products/v2/universes/%s/developer-products", "productId", 0.4),
    "pass": ("/game-passes/v1/universes/%s/game-passes", "gamePassId", 0.3),
}


def call(key, url, fields=None, picture=None):
    headers, body = {"x-api-key": key}, None
    if fields is not None:
        mark = uuid.uuid4().hex
        parts = [f'--{mark}\r\nContent-Disposition: form-data; name="{k}"\r\n\r\n{v}\r\n'.encode() for k, v in fields.items()]
        parts.append(f'--{mark}\r\nContent-Disposition: form-data; name="imageFile"; filename="{picture.name}"\r\nContent-Type: image/jpeg\r\n\r\n'.encode() + picture.read_bytes() + b"\r\n")
        body = b"".join(parts) + f"--{mark}--\r\n".encode()
        headers["Content-Type"] = f"multipart/form-data; boundary={mark}"
    for wait in (2, 6, 15, None):
        try:
            with urllib.request.urlopen(urllib.request.Request(BASE + url, data=body, headers=headers), timeout=60) as r:
                return json.loads(r.read() or b"{}")
        except urllib.error.HTTPError as e:
            # Only "too many requests" is certain not to have created anything; everything else stops the run.
            if e.code != 429 or wait is None:
                sys.exit(f"Roblox answered {e.code}: {e.read().decode(errors='replace')[:400]}\nNothing after this was created. Run it again when that is solved.")
            time.sleep(wait)


def existing(key, kind, universe):
    path, number, _ = KINDS[kind]
    found, token = {}, ""
    while True:
        page = call(key, path % universe + "/creator?pageSize=50" + (f"&pageToken={token}" if token else ""))
        rows = next((v for v in page.values() if isinstance(v, list)), None)
        if rows is None:
            sys.exit(f"Could not read the list of what exists, so nothing was created. Roblox answered: {json.dumps(page)[:400]}")
        for row in rows:
            if number not in row or "name" not in row:
                sys.exit(f"Did not understand the list of what exists, so nothing was created: {json.dumps(row)[:400]}")
            if row["name"] in found:
                print(f"NOTE: {row['name']} exists twice; using number {found[row['name']][0]}")
                continue
            price = row.get("priceInformation") or {}
            found[row["name"]] = (row[number], price.get("defaultPriceInRobux"))
        token = page.get("nextPageToken")
        if not token:
            return found


def write(numbers):
    file = GAME / "src/shared/content/Products.luau"
    head = file.read_text().split("return {")[0]
    rows = "".join(f"\t{k} = {v},\n" for k, v in numbers.items())
    file.write_text(head + "return {\n" + rows + "} :: { [string]: number }\n")


def main():
    names = [a for a in sys.argv[1:] if not a.startswith("--")]
    if len(names) != 1 or not names[0].isdigit():
        sys.exit(__doc__)
    universe, go = names[0], "--go" in sys.argv
    items = json.loads((HERE / "list.json").read_text())
    key = os.environ.get("ROBLOX_API_KEY") or getpass.getpass("Roblox API key (not shown): ").strip()
    have = {kind: existing(key, kind, universe) for kind in KINDS}
    numbers, made = {}, 0
    for i in items:
        path, number, pause = KINDS[i["kind"]]
        old = have[i["kind"]].get(i["name"])
        if old:
            numbers[i["id"]] = old[0]
            print(f"  is there  {i['name']}" + (f"   PRICE THERE IS {old[1]}, OURS {i['robux']}" if old[1] not in (None, i["robux"]) else ""))
            continue
        if not go:
            print(f"  to create {i['name']}, {i['robux']} Robux, {i['kind']}")
            continue
        new = call(key, path % universe, {"name": i["name"], "description": i["says"], "price": i["robux"], "isForSale": "true"}, HERE / "icons" / i["icon"])
        if number not in new:
            sys.exit(f"{i['name']} was sent, but the answer has no number: {json.dumps(new)[:400]}\nRun it again: it will be found by its name.")
        numbers[i["id"]] = new[number]
        made += 1
        write(numbers)  # after each one, so that nothing is lost if the next fails
        print(f"  created   {i['name']}: {new[number]}")
        time.sleep(pause)
    if go:
        write(numbers)
        print(f"{made} created, {len(numbers)} of {len(items)} have a number in src/shared/content/Products.luau")
    else:
        print("Nothing was changed. Add --go to create them.")


main()
