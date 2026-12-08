#!/usr/bin/env bash
# Build both banks (quant keys verified by solver) and bundle them for the web app.
set -euo pipefail
cd "$(dirname "$0")/.."
python3 -I tools/build_quant.py
python3 -I tools/build_verbal.py
python3 -I - <<'PY'
import json
items = json.load(open("content/quant.json", encoding="utf-8")) + json.load(open("content/verbal.json", encoding="utf-8"))
open("app/bank.js", "w", encoding="utf-8").write("window.BANK = " + json.dumps(items, ensure_ascii=False) + ";\n")
print(f"app/bank.js: {len(items)} items")
PY
