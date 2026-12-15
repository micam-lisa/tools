#!/usr/bin/env bash
# Decompile the community MiCam A17 baseline with jadx (CI or local).
# Output goes to $OUT (default ./micam-decompiled) — LOCAL/CI ONLY, never
# committed (proprietary decompiled source). Usage:
#   decompile-apk.sh <MiuiCamera.apk> [out-dir]
set -euo pipefail
APK="${1:?path to MiuiCamera.apk required}"
OUT="${2:-./micam-decompiled}"
JADX_VERSION="${JADX_VERSION:-1.5.7}"
JADX_BIN="${JADX_BIN:-}"
if [ -z "$JADX_BIN" ]; then
  if command -v jadx >/dev/null 2>&1; then
    JADX_BIN="$(command -v jadx)"
  else
    echo "Downloading jadx $JADX_VERSION..."
    curl -sL -o jadx.zip "https://github.com/skylot/jadx/releases/download/v${JADX_VERSION}/jadx-${JADX_VERSION}.zip"
    unzip -qo jadx.zip -d jadx-dist
    JADX_BIN="$PWD/jadx-dist/bin/jadx"
  fi
fi
rm -rf "$OUT"
# jadx exits 3 on partial-class failures (normal for obfuscated APKs);
# succeed iff sources were produced.
set +e
"$JADX_BIN" -d "$OUT" --threads-count 4 "$APK" 2>&1 | tail -n 5
JADX_EXIT=${PIPESTATUS[0]}
set -e
if [ "$JADX_EXIT" -gt 3 ]; then
  echo "jadx failed hard (exit $JADX_EXIT)" >&2
  exit "$JADX_EXIT"
fi
echo "jadx exit $JADX_EXIT (tolerated if sources present)"
echo "Decompiled to $OUT"
find "$OUT/sources" -name "*.java" | wc -l
