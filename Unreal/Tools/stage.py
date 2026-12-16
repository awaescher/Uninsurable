"""Build the headless simulation from the same allowlisted files as the Godot game."""
from pathlib import Path
import os
import shutil
import subprocess
import sys
import tempfile
import zipfile

from prepare_geometry import prepare

UE = Path(__file__).resolve().parents[1]
ROOT = UE.parent
sys.path.insert(0, str(ROOT / "ci"))
import export


def replace(path, changes):
    text = path.read_text()
    for before, after in changes:
        if text.count(before) != 1:
            raise ValueError(f"Staging rule needs updating in {path.name}: {before}")
        text = text.replace(before, after)
    path.write_text(text)


def adapt(project):
    prepare(project)
    src = project / "src"
    shutil.copyfile(UE / "Simulation/runtime.gd", src / "ue_runtime.gd")
    replace(project / "project.godot", [
        ('config/name="Uninsurable"', 'config/name="Uninsurable"\nconfig/use_custom_user_dir=true\nconfig/custom_user_dir_name="Uninsurable UE"'),
        ("[display]", '[autoload]\nUplink="*res://src/ue_runtime.gd"\n[display]')])
    replace(src / "game.gd", [
        ("get_window().mode=Window.MODE_WINDOWED if get_window().mode==Window.MODE_FULLSCREEN else Window.MODE_FULLSCREEN",
         "Uplink.toggle_window=true"),
        ('records.read(tester)', 'records.read(tester or "--ue-review" in args)'),
        ("sample_window((now-last_draw)*.001)", "sample_window(Uplink.frame_ms)"),
        ('opt.get("quality",2)', 'opt.get("quality",3)'),
        ('opt.get("scale",4)', 'opt.get("scale",5)'),
        ('if not tester:\n\t\tvar warm=', 'if not tester and not Uplink.active:\n\t\tvar warm=')])
    ui = src / "ui.gd"
    replace(ui, [
        ('tr("UI_BUILD_GODOT")', 'tr("UI_BUILD_UNREAL")'),
        ("func _draw():", "func emit_hud():"),
        ("viewport_scale=min(size.x/1440.,size.y/900.)", "viewport_scale=1."),
        ("screen_size=Vector2(size.x/viewport_scale,900)", "screen_size=Vector2(1600,900)"),
        ("shift=Vector2(0,(size.y-900.*viewport_scale)*.5)", "shift=Vector2.ZERO"),
        ("draw_set_transform(shift,0.,Vector2.ONE*viewport_scale)", ""),
        ("get_local_mouse_position()", "Uplink.cursor"),
        ('tr("TIP_FSR")', 'tr("OPT_AUTO")+"   /   TSR"'),
        ('tr("TIP_PATHS")', 'tr("ACT_PHOTO")+"   /   "+tr("OPT_PATHS")+"   ·   "+tr("OPT_YES" if g.hw_pipeline else "OPT_NO")'),
        ('tr("OPT_MIRROR")+"     %d × %d"%[g.mirror.size.x,g.mirror.size.y]',
         'tr("OPT_MIRROR")+"   /   "+("Lumen" if g.indirect>=2 or (g.indirect==0 and g.quality>=2) else "SSR")'),
        ('"GPU  /  Ray Query %s    RT-Pipeline %s"', '"GPU  /  RT %s    PT %s"'),
        ("Engine.get_frames_per_second()", "roundi(1000./Uplink.frame_ms)"),
        ("get_window().mode==Window.MODE_FULLSCREEN", "Uplink.fullscreen"),
        ("get_window().size.x,get_window().size.y","Uplink.resolution.x,Uplink.resolution.y"),
        ("draw_string(font,Vector2(x,y),s,HORIZONTAL_ALIGNMENT_LEFT,length,fs,col)",
         "Uplink.word(Vector2(x,y),s,fs,col,font==heavy or font==display,font.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,fs).x)")])
    ui.write_text(ui.read_text().replace("draw_", "Uplink.draw_"))
    photo = src / "photo.gd"
    replace(photo, [('OS.shell_open(ProjectSettings.globalize_path(directory))', 'Uplink.open_folder=true')])
    text = photo.read_text()
    photo.write_text(text[:text.index("func capture():")] +
                     "func capture():\n\twriting=true\n\tUplink.photo=true\n\n" +
                     text[text.index("func _process(dt):"):])

def binary(out, target):
    """Use the host to locate Godot, and the target to select its template."""
    version = subprocess.check_output([export.GODOT, "--version"], text=True).strip().split(".official")[0]
    if sys.platform == "darwin":
        data = Path.home() / "Library/Application Support/Godot"
    elif sys.platform == "win32":
        data = Path(os.environ["APPDATA"]) / "Godot"
    else:
        data = Path(os.environ.get("XDG_DATA_HOME", Path.home()/".local/share")) / "godot"
    templates = Path(os.environ.get("GODOT_TEMPLATES", data / "export_templates" / version))
    if target == "Mac":
        with zipfile.ZipFile(templates / "macos.zip") as archive:
            with archive.open("macos_template.app/Contents/MacOS/godot_macos_release.universal") as fp:
                (out / "Simulation").write_bytes(fp.read())
        (out / "Simulation").chmod(0o755)
        subprocess.run(["codesign", "--force", "--sign", "-", out / "Simulation"], check=True)
    elif target == "Windows":
        shutil.copyfile(templates / "windows_release_x86_64.exe", out / "Simulation.exe")
    elif target == "Linux":
        shutil.copyfile(templates / "linux_release.x86_64", out / "Simulation")
        (out / "Simulation").chmod(0o755)
    else:
        raise ValueError(f"Unknown simulation target {target}")


def stage_targets(targets):
    """Import the common project once and keep each target in its own directory."""
    os.chdir(ROOT)
    (ROOT / "builds").mkdir(exist_ok=True)
    with tempfile.TemporaryDirectory(prefix="simulation-", dir=ROOT / "builds") as tmp:
        project = Path(tmp) / "project"
        version = export.build_version()
        export.copy_resources(project, version)
        adapt(project)
        export.godot(project, "--import")
        for preset, out in targets.items():
            dest = Path(tmp) / preset
            dest.mkdir()
            binary(dest, preset)
            pack = dest / "Simulation.pck"
            export.godot(project, "--export-pack", preset, pack)
            export.godot(project, "--main-pack", pack, "--script", ROOT / "tests/verify.gd", "--",
                         export.sha(ROOT / "CREDITS.md"), version, require="credits_equal=true")
            shutil.copyfile(ROOT / "i18n/UninsurableUI.otf", dest / "UninsurableUI.otf")
            out.mkdir(parents=True, exist_ok=True)
            for path in dest.iterdir():
                if path.is_file():
                    os.replace(path, out / path.name)
            print("Staged", preset, out)


if __name__ == "__main__":
    target = {"darwin": "Mac", "win32": "Windows", "linux": "Linux"}[sys.platform]
    stage_targets({target: UE / "Content/Simulation"})
