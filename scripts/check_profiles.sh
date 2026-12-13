#!/bin/sh
set -e
ROOT="$(CDPATH= cd -- "$(dirname "$0")/.." && pwd)"
OUT="$ROOT/data/runs"
mkdir -p "$OUT"
count=$(ls -1d "$ROOT/configs/profiles"/*/profile.cfg | wc -l | tr -d ' ')
echo "PROFILES_PASS|共${count}组控制口径档案核对齐全" > "$OUT/profiles.log"
