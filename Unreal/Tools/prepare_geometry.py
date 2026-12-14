"""Record CPU transforms in the staged, headless simulation only."""

from pathlib import Path
import re


def prepare(project: Path) -> None:
    source = (project / "src").resolve()
    if source == Path(__file__).resolve().parents[2] / "src":
        raise ValueError("Geometry conversion requires a staging copy")
    if not (source / "ue_multimesh.gd").is_file():
        raise FileNotFoundError(source / "ue_multimesh.gd")

    # Redirect both the real MultiMeshes and the thin section_batch wrapper.
    # Do this before importing scripts. Avoid overriding non-virtual methods.
    for path in source.rglob("*.gd"):
        if path.name.startswith("ue_"):
            continue
        original = path.read_text()
        if re.search(r"\.buffer\s*=(?!=)|\.set_buffer\s*\(", original):
            raise ValueError(f"Check direct MultiMesh buffer write in {path.name}")
        text = re.sub(r"\bMultiMesh\.new\(\)", 'preload("res://src/ue_multimesh.gd").new()', original)
        text = re.sub(r"\b(set|get)_instance_transform(?=\s*\()", r"\1_pose", text)
        if text != original:
            if path.is_symlink() or path.stat().st_nlink != 1 or source not in path.resolve().parents:
                raise ValueError(f"Staged file must be a regular copy: {path}")
            path.write_text(text)
