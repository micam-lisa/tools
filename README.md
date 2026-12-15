# tools

Reverse-engineering tooling for micam-lisa — **everything runs in GitHub
Actions** (no local toolchains required):

- `scripts/decompile-apk.sh` — jadx decompile of the community MiCam A17
  baseline APK (output is CI-local only, never committed).
- `scripts/extract-native-libs.py` — extracts `.so` files from the APK and
  the vendor tree for analysis (binaries never committed).
- `scripts/analyze-native.sh` — binutils analysis of native binaries:
  `nm -D` exports (JNI decoded), ELF LOAD alignment, filtered strings,
  bounded `objdump` disassembly for small libs.

Workflow `.github/workflows/decompile.yml` (manual dispatch or script
changes): clones `NoPrincessHere/proprietary_vendor_xiaomi_miuicamera-lisa`
(branch input, default `seventeen`), decompiles, inventories classes +
native libs, and uploads **inventories only** as the
`micam-re-inventories` artifact. Download it, review, and commit factual
inventories to `micam-lisa/re-camera-app` — decompiled source and Xiaomi
binaries must never enter git (see `.gitignore`).

Local use is equally supported (same scripts), but CI is the canonical
path per project policy ("build and everything using GitHub Actions").

## License

Apache-2.0 (tooling original to this repo).
