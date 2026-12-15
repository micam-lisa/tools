#!/usr/bin/env bash
# Extract per-feature behavioural facts from decompiled MiCam sources
# (CI-local only; outputs are small factual inventories):
# session operation modes, preference keys, numeric constants and string
# literals referenced by each stock mode module / EIS component.
# Usage: extract-feature-configs.sh <decompiled-sources-dir> <out-dir>
set -euo pipefail
SRC="${1:?decompiled sources dir required}"
OUT="${2:-./feature-configs}"
mkdir -p "$OUT"
MODULES="SuperMoonModule FilmDreamModule TimeFreezeModule FakerModule AmbilightModule CloneModule DollyZoomModule WideSelfieModule FunModule MiLiveModule ILiveModule"
for mod in $MODULES; do
  f=$(find "$SRC" -name "${mod}.java" 2>/dev/null | head -n 1)
  [ -n "$f" ] || continue
  {
    echo "== $mod ($f)"
    echo "-- SESSION_OPERATION_MODE refs --"
    grep -oE "SESSION_OPERATION_MODE_[A-Z0-9_]+" "$f" | sort -u || true
    echo "-- preference/config keys (quoted com.xiaomi / pref_ strings) --"
    grep -oE '"(com\.xiaomi\.[a-zA-Z0-9_.]+|pref_[a-zA-Z0-9_]+|[a-z_]*\.[a-z_]+)"' "$f" | sort -u | head -n 40 || true
    echo "-- numeric constants (zoom/exposure/frame-ish) --"
    grep -oE "\b(zoom|Zoom|ZOOM|exposure|Exposure|frameCount|FrameCount|max[A-Z][A-Za-z]*|min[A-Z][A-Za-z]*)[^;,)]{0,40}" "$f" | head -n 25 || true
    echo "-- string literals (user-facing / mode names) --"
    grep -oE '"[^"]{6,60}"' "$f" | sort -u | head -n 30 || true
  } > "$OUT/$mod.txt" 2>&1
  echo "$mod extracted"
done
# EIS components across the tree
{
  echo "== EIS-related component classes =="
  grep -rl "SuperEIS\|SUPER_EIS\|videoStabilization" "$SRC/com/android/camera" 2>/dev/null \
    | sed "s|$SRC/||" | sort -u | head -n 40
} > "$OUT/eis-components.txt"
echo "Feature configs in $OUT"
