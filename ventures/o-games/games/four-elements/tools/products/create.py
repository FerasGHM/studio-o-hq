#!/usr/bin/env python3
"""Creates the shop's items in one Roblox experience and writes their numbers into the game.

  python3 tools/products/create.py <experience number>         says what it would do, changes nothing
  python3 tools/products/create.py <experience number> --go    creates what is missing
  python3 tools/products/create.py <experience number> --go --only=essence500    one item first, and shows it as
                                                                 Roblox has it; check it before all the others

Needs an API key from https://create.roblox.com/dashboard/credentials with "Developer Products" and "Game Passes",
read and write, for that one experience. It is asked for without showing it (on a Mac without a
terminal, in a small window), or read from ROBLOX_API_KEY; it is never printed or written anywhere. Delete the key afterwards.

What exists already, by name, is never created twice, so it can be run again after a failure. A product with another
price than ours is reported and left alone. Roblox cannot delete products, only take them off sale.
"""
import getpass, json, os, pathlib, subprocess, sys, time, urllib.error, urllib.request, uuid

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
    for wait in (5, 20, 40, 60, None):  # Roblox pauses for a while after about 23 items
        try:
            with urllib.request.urlopen(urllib.request.Request(BASE + url, data=body, headers=headers), timeout=60) as r:
                return json.loads(r.read() or b"{}")
        except urllib.error.HTTPError as e:
            # Only "too many requests" is certain not to have created anything; everything else stops the run.
            if e.code != 429 or wait is None:
                sys.exit(f"Roblox answered {e.code}: {e.read().decode(errors='replace')[:400]}\nNothing after this was created. Run it again when that is solved.")
            time.sleep(wait)


def ask():
    if os.environ.get("ROBLOX_API_KEY"):
        return os.environ["ROBLOX_API_KEY"]
    if sys.stdin.isatty():
        return getpass.getpass("Roblox API key (not shown): ").strip()
    if sys.platform != "darwin":
        sys.exit("No key, and nobody to ask for it.")
    # The answer goes from the window to this process only; whoever started the script does not see it.
    window = 'text returned of (display dialog "Paste the Roblox key for the shop items. It is used now and not saved." with title "Four Elements" default answer "" with hidden answer giving up after 600)'
    answer = subprocess.run(["osascript", "-e", window], capture_output=True, text=True)
    if answer.returncode or not answer.stdout.strip():
        sys.exit("The window was closed without a key. Nothing was created.")
    return answer.stdout.strip()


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
    only = next((a[7:] for a in sys.argv if a.startswith("--only=")), None)
    if only and only not in [i["id"] for i in items]:
        sys.exit(f"There is no item {only} in list.json")
    key = ask()
    have = {kind: existing(key, kind, universe) for kind in KINDS}
    numbers, made = {}, 0
    for i in items:
        path, number, pause = KINDS[i["kind"]]
        old = have[i["kind"]].get(i["name"])
        if old:
            numbers[i["id"]] = old[0]
            print(f"  is there  {i['name']}" + (f"   PRICE THERE IS {old[1]}, OURS {i['robux']}" if old[1] not in (None, i["robux"]) else ""))
            continue
        if only and i["id"] != only:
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
    if go and only:
        # Read back from Roblox: is it what we wanted?
        i = next(i for i in items if i["id"] == only)
        now = existing(key, i["kind"], universe).get(i["name"])
        good = now is not None and now[0] == numbers.get(only) and now[1] in (None, i["robux"])
        print(f"Roblox has {i['name']}: number {now and now[0]}, price {now and now[1]}, wanted {i['robux']}")
        if not good:
            sys.exit("That is not what was sent. Do not create the others.")
        print("Look at its picture and text on the Creator Hub too. Then run it without --only.")
    if go:
        write(numbers)
        print(f"{made} created, {len(numbers)} of {len(items)} have a number in src/shared/content/Products.luau")
    else:
        print("Nothing was changed. Add --go to create them.")


main()
