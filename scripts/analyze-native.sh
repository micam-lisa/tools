#!/usr/bin/env bash
# Native-binary analysis for MiCam libs (CI or local), outputs inventories:
#   nm -D exports (JNI decoded), readelf headers, strings (JNI-relevant),
#   objdump disassembly for small libs (bounded size).
# Usage: analyze-native.sh <dir-with-.so-files> <out-dir>
# Inputs are extracted from the APK / vendor tree by the caller; binaries
# themselves are NEVER uploaded as committed artifacts (inventories only).
set -euo pipefail
INDIR="${1:?dir with .so files required}"
OUT="${2:-./native-inventory}"
mkdir -p "$OUT"
for so in "$INDIR"/*.so; do
  [ -f "$so" ] || continue
  name="$(basename "$so" .so)"
  {
    echo "== $name ($(stat -c%s "$so") bytes)"
    echo "-- nm -D (defined) --"
    nm -D --defined-only "$so" 2>/dev/null | awk '{print $NF}' | sort
    echo "-- ELF LOAD alignment --"
    readelf -l "$so" 2>/dev/null | grep LOAD || true
    echo "-- strings (JNI/Java/filtered) --"
    strings -n 6 "$so" | grep -iE "Java_|jni|register|native|com/(android|miui|xiaomi)|org/codeaurora" | sort -u | head -n 120 || true
  } > "$OUT/$name.txt" 2>&1
  # Disassembly only for small libs (bounded): watermark/document/blur/colorfix-class.
  size=$(stat -c%s "$so")
  if [ "$size" -lt 524288 ]; then
    objdump -d --no-show-raw-insn "$so" > "$OUT/$name.disasm.txt" 2>/dev/null || true
  fi
  echo "$name analyzed ($(wc -l < "$OUT/$name.txt") inventory lines)"
done
echo "Inventories in $OUT"
