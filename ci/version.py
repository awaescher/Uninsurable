"""One version for the menu, app metadata, zip names and GitHub release."""
import re
from pathlib import Path


def build_version(run_number=None, tag=None):
    base = Path("VERSION").read_text().strip()
    value = tag.removeprefix("v") if tag else base
    if not re.fullmatch(r"(?:0|[1-9][0-9]*)(?:\.(?:0|[1-9][0-9]*)){2}", value):
        raise ValueError("Expected major.minor.patch")
    if tag and tag != "v" + value:
        raise ValueError("Expected v" + value)
    if run_number is None or tag:
        return value
    patch = int(value.split(".")[-1]) + int(run_number) - int(Path("BUILD_BASE").read_text())
    if patch < 0:
        raise ValueError("BUILD_BASE is newer than this run")
    return f"{value.rsplit('.', 1)[0]}.{patch}"


if __name__ == "__main__":
    import os
    print(build_version(os.getenv("GITHUB_RUN_NUMBER"), os.getenv("GITHUB_REF", "").removeprefix("refs/tags/")
                        if os.getenv("GITHUB_REF_TYPE") == "tag" else None))
