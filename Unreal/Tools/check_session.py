"""Exercise the actual staged binary and its handshake without opening a viewport."""
from pathlib import Path
import csv
import math
import secrets
import socket
import struct
import subprocess
import sys

ROOT = Path(__file__).resolve().parents[2]


def check(base=ROOT / "Unreal/Content/Simulation", command=None):
    if command is None:
        command = [base / ("Simulation.exe" if sys.platform == "win32" else "Simulation")]
    with socket.socket() as host:
        host.bind(("127.0.0.1", 0))
        host.settimeout(30)
        host.listen(1)
        nonce = secrets.token_hex(16)
        with subprocess.Popen([*command, "--headless",
                               "--max-fps", "90", "--", "--ue-review", "--link="+str(host.getsockname()[1]),
                               "--session="+nonce]) as sim:
            try:
                client, _ = host.accept()
                with client, client.makefile("rb") as stream:
                    client.settimeout(30)
                    assert stream.read(32) == nonce.encode()

                    pose = ()
                    payload = b""
                    clock = 0.
                    waves = []

                    def receive():
                        nonlocal pose, payload, clock, waves
                        length, = struct.unpack("<I", stream.read(4))
                        assert 80 <= length <= 256 * 1024**2
                        data = stream.read(length)
                        assert len(data) == length and data[-1] == 0
                        n, = struct.unpack_from("<I", data, 8)
                        pose = struct.unpack_from("<13f", data, 12+n)
                        payload = data[12+n+60:]
                        op, clock, count, *flows = struct.unpack_from("<BfB4f", payload)
                        assert op == 22 and 0 <= clock and math.isfinite(clock) and count <= 16
                        assert all(value in (0., 1.) for value in flows)
                        waves = [struct.unpack_from("<4f", payload, 22+16*i) for i in range(count)]
                        assert not waves or data[1] == 2
                        assert all(t <= clock and amp > 0. for x, z, t, amp in waves)
                        return data[1], data[12:12+n].decode(), length

                    def advance(commands="", count=1):
                        for _ in range(count):
                            client.sendall(commands.encode() + b"A 16.7 1280 720 0\n")
                            entry = receive()
                            commands = ""
                        return entry

                    def click(x, y):
                        # The last hover deliberately misses every button.
                        return advance(f"M -100 450 0 0\nB 1 1 {x} {y}\nB 0 1 {x} {y}\n")

                    def key(name, want_map, want_state):
                        client.sendall(f"K 1 {name}\nK 0 {name}\n".encode())
                        for _ in range(8):
                            client.sendall(b"A 16.7 1280 720 0\n")
                            entry = receive()
                            if entry[:2] == (want_map, want_state):
                                print(name, entry, flush=True)
                                return
                        raise ValueError((name, want_map, want_state, entry))

                    index, state, size = receive()
                    assert (index, state) == (0, "menu") and size > 100000
                    for i in range(1, 8):
                        key("Right", i % 7, "menu")
                        if i == 2:
                            key("Enter", 2, "live")
                            advance("W\n", 2)
                            assert any(abs(x-1.) < .01 and abs(z-7.) < .01 and amp > 2. for x,z,t,amp in waves)
                            key("P", 2, "photo")
                            advance(count=2)
                            frozen = (clock, waves)
                            advance(count=4)
                            assert (clock, waves) == frozen, "water drift during photo"
                            key("P", 2, "live")
                            advance(count=3)
                            assert clock > frozen[0]
                            key("Escape", 2, "pause")
                            assert advance("H\n", 3)[:2] == (2, "menu")
                            print("Therma impact, frozen wave field and resume passed")
                    with (ROOT / "i18n/game.csv").open(encoding="utf-8") as file:
                        labels = {row[0]: row[1:] for row in csv.reader(file) if row and row[0] in ("UI_START", "UI_BUILD_UNREAL")}
                    version = (ROOT / "VERSION").read_text().strip()
                    for i, label in enumerate(labels["UI_START"], 1):
                        click(1360, 76)
                        click(220, 220 + i*59)
                        assert label.encode() in payload, label
                        build = labels["UI_BUILD_UNREAL"][i-1] % version
                        assert build.encode() in payload, build
                    print("All localized start buttons appeared after mouse selection")
                    assert click(330, 688)[1] == "live"
                    advance(count=4)
                    origin = pose[9:12]
                    advance("K 1 W\n", 25)
                    assert math.dist(origin, pose[9:12]) > .12, "movement"
                    advance("K 0 W\n", 10)
                    initial = pose
                    advance("M 800 450 53 24\n", 3)
                    assert math.dist(initial[:9], pose[:9]) > .04, "view rotation"
                    advance("B 1 2\n", 20)
                    assert pose[12] < initial[12]-5, "held button"
                    advance("B 0 2\n", 20)
                    assert abs(pose[12]-initial[12]) < 2, "button release"
                    print("Movement, look and hold/release passed")
                    key("P", 0, "photo")
                    advance(count=2)
                    frozen_clock = clock
                    advance(count=3)
                    assert clock == frozen_clock, "material drift during photo"
                    fixed_camera = pose
                    advance("K 1 Ctrl\n", 8)
                    assert clock > frozen_clock and pose == fixed_camera, "photo slow motion"
                    advance("K 0 Ctrl\n", 3)
                    paused_again = clock
                    advance(count=4)
                    assert clock == paused_again and pose == fixed_camera, "photo refreeze"
                    print("Photo advance, fixed viewpoint and refreeze passed")
                    key("P", 0, "live")
                    key("Escape", 0, "pause")
                    client.sendall(b"Q\n")
                    assert sim.wait(10) == 0
            finally:
                if sim.poll() is None:
                    sim.kill()


if __name__ == "__main__":
    check()
