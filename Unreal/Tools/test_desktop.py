"""Regression tests for the desktop packager using disposable binary headers."""
import tempfile
import unittest
from pathlib import Path
import zipfile

import build_desktop as desktop
import check_desktop


def write(path, data):
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_bytes(data)


def header(target):
    if target == "Linux":
        return b"\x7fELF\x02\x01" + bytes(12) + b"\x3e\x00" + bytes(44)
    return b"MZ" + bytes(58) + (64).to_bytes(4, "little") + b"PE\x00\x00\x64\x86"


class Packaging(unittest.TestCase):
    def setUp(self):
        temp = tempfile.TemporaryDirectory()
        self.addCleanup(temp.cleanup)
        self.root = Path(temp.name)
        self.game = self.root / "Game"
        for target in desktop.TARGETS:
            source = self.root / target
            write(source / desktop.simulation(target), header(target))
            write(source / "Simulation.pck", b"pack")
            write(source / "UninsurableUI.otf", b"font")
        write(self.game / "Uninsurable/Content/Paks/content.pak", b"test")

    def stage(self, target):
        launcher, binary = desktop.launchers(target)
        write(self.game / launcher, header(target) if target == "Windows" else b"#!/bin/sh\n")
        write(self.game / binary, header(target))
        desktop.install_input(self.root / target, self.game / desktop.SIM, target)

    def test_windows_then_linux_clears_the_previous_helper(self):
        self.stage("Windows")
        self.assertTrue((self.game / desktop.SIM / "Simulation.exe").exists())
        self.stage("Linux")
        self.assertFalse((self.game / desktop.SIM / "Simulation.exe").exists())
        self.assertTrue((self.game / desktop.SIM / "Simulation").exists())

    def test_uat_can_archive_with_or_without_a_platform_folder(self):
        for target in desktop.TARGETS:
            root = self.root / ("archive-" + target)
            launcher, _ = desktop.launchers(target)
            root.mkdir()
            with self.assertRaises(ValueError):
                desktop.archive_root(root, target)
            write(root / target / launcher, b"nested")
            self.assertEqual(root / target, desktop.archive_root(root, target))
            write(root / launcher, b"flat")
            with self.assertRaises(ValueError):
                desktop.archive_root(root, target)
            (root / target / launcher).unlink()
            self.assertEqual(root, desktop.archive_root(root, target))

    def test_archives_keep_the_engine_name_and_linux_execution_bits(self):
        for target in ("Windows", "Linux"):
            self.stage(target)
            for name in (*desktop.launchers(target), desktop.SIM / desktop.simulation(target)):
                (self.game / name).chmod(0o644)
            path = desktop.package(self.game, target, self.root / target, self.root)
            self.assertEqual(path.name, f"Uninsurable-{desktop.version()}-Unreal-{target}-x64.zip")
            with zipfile.ZipFile(path) as z:
                self.assertIn("i18n/OFL.txt", z.namelist())
                for notice in ("Godot-LICENSE.txt", "Godot-COPYRIGHT.txt"):
                    self.assertIn("docs/licenses/" + notice, z.namelist())
                self.assertIn("Uninsurable/Content/Simulation/Simulation.pck", z.namelist())
                if target == "Linux":
                    for name in ("Uninsurable.sh", "Uninsurable/Binaries/Linux/Uninsurable",
                                 "Uninsurable/Content/Simulation/Simulation"):
                        entry = z.getinfo(name)
                        self.assertEqual(3, entry.create_system)
                        self.assertEqual(0o755, entry.external_attr >> 16 & 0o777)

    def test_reject_other_platform_wrong_cpu_and_missing_cooked_game(self):
        self.stage("Linux")
        binary = self.game / desktop.launchers("Linux")[1]
        for data in (header("Windows"), header("Linux").replace(b"\x3e\x00", b"\xb7\x00")):
            write(binary, data)
            with self.assertRaisesRegex(ValueError, "Linux x64"):
                desktop.validate_game(self.game, "Linux", self.root / "Linux")
        self.stage("Linux")
        (self.game / "Uninsurable/Content/Paks/content.pak").unlink()
        with self.assertRaisesRegex(ValueError, "cooked"):
            desktop.validate_game(self.game, "Linux", self.root / "Linux")

    def test_stale_simulation_and_mixed_runtimes_fail(self):
        self.stage("Windows")
        write(self.game / desktop.SIM / "Simulation.pck", b"stale")
        with self.assertRaisesRegex(ValueError, "Stale"):
            desktop.validate_game(self.game, "Windows", self.root / "Windows")
        write(self.game / desktop.SIM / "Simulation", header("Linux"))
        with self.assertRaisesRegex(ValueError, "mixed"):
            desktop.validate_game(self.game, "Windows", self.root / "Windows")

    def test_renderer_cannot_pass_on_exit_alone(self):
        text = "Uninsurable session finished after 200 frames"
        for label in ("tour", "damage", "column"):
            with self.assertRaises(ValueError):
                check_desktop.check_log(label, text)
        tour = "\n".join(f"Uninsurable 42 map {i} {state}" for i in range(7)
                         for state in ("menu", "live", "pause"))
        check_desktop.check_log("tour", tour + "\n" + text)
        with self.assertRaises(ValueError):
            check_desktop.check_log("tour", tour + "\n" + text + "\nMissing /Game/Surfaces")

    def test_column_requires_both_processes_and_actual_damage(self):
        rendered = "Uninsurable spray parity 1950 max 0.00011000 cm\nUninsurable session finished after 312 frames\n"
        simulation = ("Column fixture 143 bends 160 deposits 1100\n"
                      "Column fixture 310 bends 160 deposits 1200\nColumn displacement 0.122")
        check_desktop.check_log("column", rendered + simulation)
        for invalid in [simulation, rendered, rendered.replace("1950", "0") + simulation,
                        rendered + simulation.replace("160", "0"),
                        rendered + simulation.replace("1200", "1100"),
                        rendered + simulation.replace("0.122", "0.5"),
                        rendered + simulation + "\nSCRIPT ERROR"]:
            with self.assertRaises(ValueError):
                check_desktop.check_log("column", invalid)


if __name__ == "__main__":
    unittest.main()
