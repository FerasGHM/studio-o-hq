#!/usr/bin/env python3
"""tools/products/create.py against a pretend Roblox: nothing twice, nothing lost, nothing without --go.
Run from the game folder: python3 tests/shop/products.py"""
import json, os, pathlib, re, shutil, subprocess, sys, tempfile, threading
from http.server import BaseHTTPRequestHandler, HTTPServer

store, log, trouble = {"developer-products": [], "game-passes": []}, [], {"busy": 0, "fail": None}


class Roblox(BaseHTTPRequestHandler):
    def log_message(self, *a): pass

    def answer(self, code, body):
        self.send_response(code); self.end_headers(); self.wfile.write(json.dumps(body).encode())

    def do_GET(self):
        kind = "game-passes" if "game-passes" in self.path else "developer-products"
        at = int((re.search(r"pageToken=(\d+)", self.path) or [0, 0])[1])
        rows = store[kind][at:at + 20]
        self.answer(200, {("gamePasses" if kind == "game-passes" else "developerProducts"): rows, "nextPageToken": str(at + 20) if at + 20 < len(store[kind]) else ""})

    def do_POST(self):
        raw = self.rfile.read(int(self.headers["Content-Length"]))
        kind = self.path.rsplit("/", 1)[1]
        form = dict(re.findall(r'name="(\w+)"\r\n\r\n(.*?)\r\n', raw.decode("latin1")))
        log.append(self.headers["x-api-key"])
        if trouble["busy"]:
            trouble["busy"] -= 1
            return self.answer(429, {})
        if trouble["fail"] == form["name"]: return self.answer(500, {"message": "sorry"})
        assert b"\xff\xd8\xff" in raw and form["isForSale"] == "true" and form["description"]
        n = 9000 + len(store["developer-products"]) + 500 * len(store["game-passes"])
        store[kind].append({("gamePassId" if kind == "game-passes" else "productId"): n, "name": form["name"], "priceInformation": {"defaultPriceInRobux": int(form["price"])}})
        self.answer(200, store[kind][-1])


server = HTTPServer(("127.0.0.1", 0), Roblox)
threading.Thread(target=server.serve_forever, daemon=True).start()
root = pathlib.Path(tempfile.mkdtemp())
for d in ("tools/products", "src/shared/content"): shutil.copytree(d, root / d)
numbers, bad = root / "src/shared/content/Products.luau", 0
items = json.loads((root / "tools/products/list.json").read_text())


def run(*more):
    r = subprocess.run([sys.executable, root / "tools/products/create.py", "123", *more], capture_output=True, text=True, env={**os.environ, "ROBLOX_API": f"http://127.0.0.1:{server.server_port}", "ROBLOX_API_KEY": "k"})
    return r.returncode, r.stdout + r.stderr


def that(what, good, more=""):
    global bad
    bad += not good
    print("ok   " if good else "FAIL ", what, "" if good else more)


first = numbers.read_text()
code, out = run()
that("without --go nothing is created or written", code == 0 and not log and numbers.read_text() == first, out)
code, out = run("--go", "--only=essence500")
that("one item alone can be tried first", code == 0 and [m["name"] for m in store["developer-products"]] == ["500 Essence"] and not store["game-passes"] and "price 49, wanted 49" in out, out)
trouble["fail"] = items[9]["name"]; trouble["busy"] = 1
code, out = run("--go")
that("a failure stops it, and what was created is kept", code != 0 and len(re.findall(r"= \d+,", numbers.read_text())) == 9, out)
trouble["fail"] = None
code, out = run("--go")
made = store["developer-products"] + store["game-passes"]
that("a second run creates only the rest", code == 0 and len(made) == len(items) and len({m["name"] for m in made}) == len(items), out)
that("every item has its own number in the game", len(set(re.findall(r"= (\d+),", numbers.read_text()))) == len(items))
that("at the right price", all(next(m for m in made if m["name"] == i["name"])["priceInformation"]["defaultPriceInRobux"] == i["robux"] for i in items))
that("VIP is the only pass", [m["name"] for m in store["game-passes"]] == ["VIP"])
before = numbers.read_text()
code, out = run("--go")
that("a third run changes nothing", code == 0 and len(store["developer-products"]) + 1 == len(items) and numbers.read_text() == before, out)
that("the key is written nowhere", "k" == log[0] and all(b"x-api-key: k" not in f.read_bytes() for f in root.rglob("*") if f.is_file()))
print("failed" if bad else "all passed")
sys.exit(bool(bad))
