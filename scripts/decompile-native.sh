#!/usr/bin/env bash
# Decompile prioritised MiCam native libs with Ghidra headless (CI or local).
# Usage: decompile-native.sh <libs-dir> <out-dir> [ghidra-home]
# Requires: JDK 21, Ghidra >= 11.3 (downloaded by CI workflow; locally point
# GHIDRA_HOME at an extracted Ghidra). Outputs per-lib .c pseudocode for
# JNI-exported functions only. Outputs are RE material — never commit
# stock-derived pseudocode wholesale; commit only summaries in docs.
set -euo pipefail
INDIR="${1:?libs dir required}"
OUT="${2:-./native-decompiled}"
GHIDRA_HOME="${3:-${GHIDRA_HOME:-}}"
mkdir -p "$OUT"
OUT="$(cd "$OUT" && pwd)"  # Ghidra project paths must be absolute (no '.' elements)
if [ -z "$GHIDRA_HOME" ] || [ ! -x "$GHIDRA_HOME/support/analyzeHeadless" ]; then
  echo "Ghidra not found (GHIDRA_HOME=$GHIDRA_HOME). Download from https://github.com/NationalSecurityAgency/ghidra/releases" >&2
  exit 2
fi
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)/ghidra"
# Priority libs (small/well-defined JNI surfaces first; big HAL libs last).
LIBS="libYuvWatermark.so libDocumentProcess.so libcolorfix_jni.so libcamera_arcsoft_handgesture.so libmiuiblursdk.so libcamera_algoup_jni.xiaomi.so libcamera_mianode_jni.xiaomi.so libmicampostproc_client.so"
for lib in $LIBS; do
  so="$INDIR/$lib"
  [ -f "$so" ] || { echo "skip missing $lib"; continue; }
  echo "== decompiling $lib"
  mkdir -p "$OUT/proj-$lib"
  timeout 600 "$GHIDRA_HOME/support/analyzeHeadless" \
    "$OUT/proj-$lib" "proj" \
    -import "$so" \
    -scriptPath "$SCRIPT_DIR" \
    -postScript DecompileDeep.java "$OUT/$lib.deep.c" 2 400 \
    -deleteProject > "$OUT/$lib.ghidra.log" 2>&1 || echo "WARN: Ghidra exited non-zero for $lib (see log)"
  lines=$(wc -l < "$OUT/$lib.deep.c" 2>/dev/null || echo 0)
  echo "  -> $lib.c ($lines lines)"
done
echo "Done. Pseudocode in $OUT"
