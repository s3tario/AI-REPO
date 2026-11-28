#!/usr/bin/env bash
# Runs the offline smoke tests against the Roblox API mock and regenerates
# TASKS.md. Needs the `luau` CLI on PATH (https://github.com/luau-lang/luau/releases)
# or LUAU=/path/to/luau.
set -euo pipefail
cd "$(dirname "$0")/.."
LUAU="${LUAU:-luau}"
OUT="$(mktemp -d)"
for t in server_test client_test; do
	python3 tools/bundle.py "tools/$t.luau" > "$OUT/$t.luau"
	"$LUAU" "$OUT/$t.luau"
done
python3 tools/bundle.py tools/list_tasks.luau > "$OUT/list.luau"
"$LUAU" "$OUT/list.luau" > TASKS.md
echo "TASKS.md regenerated."
python3 tools/build_rbxlx.py
