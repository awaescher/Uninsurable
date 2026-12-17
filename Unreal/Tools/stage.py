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
    # Flight buffers rewrite every visible slot. The headless recorder
    # can skip building a hash table of the same indices each frame.
    replace(src / "fx.gd", [
        ("flight.mesh=node.multimesh", "flight.mesh=node.multimesh\n\t\tflight.mesh.dense=true")])
    shutil.copyfile(UE / "Simulation/runtime.gd", src / "ue_runtime.gd")
    replace(project / "project.godot", [
        ('config/name="Uninsurable"', 'config/name="Uninsurable"\nconfig/use_custom_user_dir=true\nconfig/custom_user_dir_name="Uninsurable UE"'),
        ("[display]", '[autoload]\nUplink="*res://src/ue_runtime.gd"\n[display]')])
    replace(src / "game.gd", [
        ("fullscreen_preference=int(get_window().mode!=Window.MODE_FULLSCREEN)\n\t"
         "get_window().mode=Window.MODE_FULLSCREEN if fullscreen_preference==1 else Window.MODE_WINDOWED",
         "fullscreen_preference=int(not Uplink.fullscreen)\n\tUplink.toggle_window=true"),
        ('records.read(tester)', 'records.read(tester or "--ue-review" in args)'),
        ('sound=preload("res://src/sound.gd").new()', 'Uplink.load_lighting(self,opt)\n\tsound=preload("res://src/sound.gd").new()'),
        ('"difficulty":difficulty}\n\trecords.write()', '"difficulty":difficulty}\n\tUplink.save_lighting(records.settings)\n\trecords.write()'),
        ("const PREVIOUS_QUALITY=2", "const PREVIOUS_QUALITY=3"),
        ("const PREVIOUS_SCALE=4", "const PREVIOUS_SCALE=5"),
        ("var effective=4", "var effective=0"),
        ('if not tester:\n\t\tvar warm=', 'if not tester and not Uplink.active:\n\t\tvar warm=')])
    # Confirm input only when the actual player camera has integrated it.
    # Several input events or simulation steps can occur between packets.
    replace(src / "player.gd", [
        ("view.rotation=Vector3(pitch+impulse.x", "Uplink.confirm_look(self)\n\tview.rotation=Vector3(pitch+impulse.x")])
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
        ('tr("OPT_RAYS"),tr("OPT_PATHS")][g.indirect]', 'tr("OPT_UE_LUMEN")][g.indirect]'),
        ('g.indirect=posmod(g.indirect+amount,4)', 'g.indirect=posmod(g.indirect+amount,3)'),
        ('"indirect-","indirect+":',
         '"ue_rt-","ue_rt+": Uplink.rays=posmod(Uplink.rays+amount,3)\n'
         '\t\t"ue_reflections-","ue_reflections+": Uplink.reflections=posmod(Uplink.reflections+amount,4 if Uplink.lighting&16 and g.hw_query else 3)\n'
         '\t\t"ue_paths-","ue_paths+": Uplink.photo_paths=not Uplink.photo_paths\n'
         '\t\t"indirect-","indirect+":'),
        ('tr("OPT_MIRROR")+"     %d × %d"%[g.mirror.size.x,g.mirror.size.y]',
         'tr("OPT_MIRROR")+"   /   "+Uplink.active_reflections()'),
        ('word(tr("TIP_KEYS"),739,518,20,FADE,regular,0,screen_size.x-870)', 'Uplink.lighting_options(self)'),
        ('word(tr("OPT_TRACES"),739,579,19,AMBER,heavy)', 'word(tr("OPT_TRACES"),739,678,19,AMBER,heavy)'),
        ('tr("TIP_KEEP"),739,616', 'tr("TIP_KEEP"),739,706'),
        ('tr("TIP_RAM"),739,646', 'tr("TIP_RAM"),739,733'),
        ('word(tr("OPT_GI"),739,699,19,AMBER,heavy)\n\tword(tr("TIP_PATHS"),739,733,18,FADE,regular,0,screen_size.x-870)\n\t', ''),
        ('g.hall.bounce.backend()', 'Uplink.active_lighting()'),
        ('"GPU  /  Ray Query %s    RT-Pipeline %s"', '"GPU  /  RT %s    PT %s"'),
        ("var y=900.+shift.y/viewport_scale", "var y=Uplink.hud_corner().y"),
        ("screen_size.x-72,y-26", "Uplink.hud_corner().x-72,y-26"),
        ("screen_size.x-13,y-13", "Uplink.hud_corner().x-13,y-13"),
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
