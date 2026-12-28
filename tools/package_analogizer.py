#!/usr/bin/env python3
"""Package RndMnkIII.openfpga-C64_Analogizer from the six CI builds.

    package_analogizer.py <dir with the c64-build-<video>-pads-<a|b> artifacts> <out dir>

Writes one zip with all six bitstreams and the Chip32 loader that picks among them,
and six single-bitstream zips that boot without the loader."""
import copy
import datetime
import io
import json
import shutil
import subprocess
import sys
import zipfile
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
UPSTREAM = "defgenx.C64"
AUTHOR, SHORTNAME = "RndMnkIII", "openfpga-C64_Analogizer"
CORE = f"{AUTHOR}.{SHORTNAME}"
# index = Chip32 core id (tools/analogizer/loader.asm)
VARIANTS = [(v, p) for v in ("rgb", "yc", "vga") for p in "ab"]


def save(path, data):
    path.write_text(json.dumps(data, indent=2) + "\n")


def bitstream(artifacts, video, pads):
    z = artifacts / f"c64-build-{video}-pads-{pads}" / f"{UPSTREAM}.zip"
    with zipfile.ZipFile(z) as f:
        return f.read(f"Cores/{UPSTREAM}/c64.rbf_r")


def stage(out, name, core_json, bitstreams, loader):
    tree = out / "stage" / name
    for d in ("Platforms", "Assets"):
        shutil.copytree(ROOT / "dist" / d, tree / d, ignore=shutil.ignore_patterns(".keep"))
    (tree / "Assets/c64/common").mkdir(parents=True, exist_ok=True)
    core = tree / "Cores" / CORE
    shutil.copytree(ROOT / "dist/Cores" / UPSTREAM, core, ignore=shutil.ignore_patterns("*.rbf_r"))
    shutil.copy(ROOT / "tools/analogizer/author_icon.bin", core / "icon.bin")
    c = copy.deepcopy(core_json)
    c["core"]["cores"] = []
    for i, (filename, data) in enumerate(bitstreams):
        (core / filename).write_bytes(data)
        c["core"]["cores"].append({"name": filename.split(".")[0], "id": i, "filename": filename})
    if loader:
        shutil.copy(ROOT / "tools/analogizer/loader.bin", core / "loader.bin")
        c["core"]["framework"]["chip32_vm"] = "loader.bin"
    save(core / "core.json", c)
    for lang in ("", ".es"):
        shutil.copy(ROOT / f"docs/analogizer_install{lang}.md", tree / f"C64_Analogizer-README{lang}.md")
    shutil.copy(ROOT / "LICENSE", tree / "C64-LICENSE.txt")
    subprocess.run([sys.executable, str(ROOT / "tools/check_json.py"), str(tree)], check=True)
    with zipfile.ZipFile(out / f"{name}.zip", "w", zipfile.ZIP_DEFLATED) as z:
        for p in sorted(tree.rglob("*")):
            if p.is_file() or p.name == "common":
                z.write(p, p.relative_to(tree))


def main(artifacts, out):
    core_json = json.loads((ROOT / "dist/Cores" / UPSTREAM / "core.json").read_text())
    m = core_json["core"]["metadata"]
    m.update(author=AUTHOR, shortname=SHORTNAME, description="Commodore 64 with Analogizer. Based on defgenx.C64",
             url="https://github.com/RndMnkIII/openfpga-C64", date_release=datetime.date.today().isoformat())
    version = m["version"]
    shutil.rmtree(out, ignore_errors=True)
    out.mkdir(parents=True)
    built = [bitstream(artifacts, v, p) for v, p in VARIANTS]
    stage(out, f"{CORE}_{version}", core_json,
          [(f"{v}_{p}.rbf_r", d) for (v, p), d in zip(VARIANTS, built)], loader=True)
    for (v, p), d in zip(VARIANTS, built):
        stage(out, f"{CORE}_{version}_{v}-{p}_no-chip32", core_json, [("c64.rbf_r", d)], loader=False)
    shutil.rmtree(out / "stage")
    for z in sorted(out.glob("*.zip")):
        print(z.name, z.stat().st_size)


if __name__ == "__main__":
    if len(sys.argv) != 3:
        sys.exit(__doc__)
    main(Path(sys.argv[1]).resolve(), Path(sys.argv[2]).resolve())
