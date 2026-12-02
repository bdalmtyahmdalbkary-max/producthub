"""Build the delivery archives with the standard library (no `zip` binary needed)."""

import os
import zipfile
from pathlib import Path

ROOT = Path("/workspace/producthub")
OUT = ROOT / "assets" / "documents"
EXCLUDED_DIRS = {"__pycache__", ".dart_tool", "build", "node_modules", ".git"}
EXCLUDED_FILES = {".DS_Store"}


def add_tree(zf: zipfile.ZipFile, base: Path, prefix: str = "") -> None:
    for path in sorted(base.rglob("*")):
        relative = path.relative_to(base)
        if any(part in EXCLUDED_DIRS for part in relative.parts):
            continue
        if path.name in EXCLUDED_FILES or path.is_dir():
            continue
        zf.write(path, Path(prefix) / relative if prefix else relative)


def build(name: str, sources: list[tuple[Path, str]], exclude: set[Path]) -> None:
    target = OUT / name
    with zipfile.ZipFile(target, "w", zipfile.ZIP_DEFLATED) as zf:
        for source, prefix in sources:
            if source.is_file() and source not in exclude:
                zf.write(source, prefix or source.name)
            elif source.is_dir():
                add_tree(zf, source, prefix or source.name)
    size_kb = target.stat().st_size / 1024
    with zipfile.ZipFile(target) as zf:
        print(f"{name}: {len(zf.namelist())} entries, {size_kb:.1f} KB")


OUT.mkdir(parents=True, exist_ok=True)
archive_paths = {
    OUT / "producthub_flutter_app.zip",
    OUT / "producthub_laravel_backend.zip",
    OUT / "producthub_full.zip",
}
for archive in archive_paths:
    if archive.exists():
        archive.unlink()

build("producthub_flutter_app.zip", [(ROOT / "flutter_app", "")], archive_paths)
build("producthub_laravel_backend.zip", [(ROOT / "laravel_backend", "")], archive_paths)
build(
    "producthub_full.zip",
    [
        (ROOT / "README.md", "README.md"),
        (ROOT / "docs", "docs"),
        (ROOT / "flutter_app", "flutter_app"),
        (ROOT / "laravel_backend", "laravel_backend"),
    ],
    archive_paths,
)

for archive in sorted(OUT.glob("producthub_*.zip")):
    print(f"OK {archive} {os.path.getsize(archive)} bytes")