#!/usr/bin/env python3
"""Extract .so files from MiuiCamera.apk (+ vendor tree) for analysis.

Usage: extract-native-libs.py <out-dir> [apk-path] [vendor-tree]
Defaults: APK from ./micam-a17-ref checkout if present.
Writes libs to <out-dir>/apk/ and <out-dir>/system/ (vendor tree).
Binaries are analysis inputs only — never commit the output directory.
"""
import pathlib, sys, zipfile

def main() -> int:
    if len(sys.argv) < 2:
        print(__doc__)
        return 2
    out = pathlib.Path(sys.argv[1])
    apk_path = sys.argv[2] if len(sys.argv) > 2 else None
    vendor = pathlib.Path(sys.argv[3]) if len(sys.argv) > 3 else None
    apk_dir = out / "apk"
    apk_dir.mkdir(parents=True, exist_ok=True)
    count = 0
    if apk_path:
        z = zipfile.ZipFile(apk_path)
        for name in z.namelist():
            if name.endswith(".so"):
                target = apk_dir / pathlib.Path(name).name
                if not target.exists():
                    target.write_bytes(z.read(name))
                    count += 1
        print(f"extracted {count} APK libs -> {apk_dir}")
    if vendor and vendor.is_dir():
        sys_dir = out / "system"
        sys_dir.mkdir(parents=True, exist_ok=True)
        n = 0
        for so in vendor.rglob("*.so"):
            target = sys_dir / so.name
            if not target.exists():
                target.write_bytes(so.read_bytes())
                n += 1
        print(f"extracted {n} vendor libs -> {sys_dir}")
    return 0

if __name__ == "__main__":
    raise SystemExit(main())
