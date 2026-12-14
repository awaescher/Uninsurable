"""Exercise the actual staged binary and its handshake without opening a viewport."""
from pathlib import Path
import csv
import math
import secrets
import socket
import struct
import subprocess
import sys

base = Path(__file__).resolve().parents[1] / "Content/Simulation"
binary = base / ("Simulation.exe" if sys.platform == "win32" else "Simulation")


def check():
    with socket.socket() as host:
        host.bind(("127.0.0.1", 0))
        host.settimeout(30)
        host.listen(1)
        nonce = secrets.token_hex(16)
        with subprocess.Popen([binary, "--headless",
                               "--max-fps", "90", "--", "--ue-review", "--link="+str(host.getsockname()[1]),
                               "--session="+nonce]) as sim:
            try:
                client, _ = host.accept()
                with client, client.makefile("rb") as stream:
                    client.settimeout(30)
                    assert stream.read(32) == nonce.encode()

                    pose = ()
                    payload = b""

                    def receive():
                        nonlocal pose, payload
                        length, = struct.unpack("<I", stream.read(4))
                        assert 80 <= length <= 256 * 1024**2
                        data = stream.read(length)
                        assert len(data) == length and data[-1] == 0
                        n, = struct.unpack_from("<I", data, 8)
                        pose = struct.unpack_from("<13f", data, 12+n)
                        payload = data[12+n+60:]
                        return data[1], data[12:12+n].decode(), length

                    def advance(commands="", count=1):
                        for _ in range(count):
                            client.sendall(commands.encode() + b"A 16.7 1280 720 0\n")
                            entry = receive()
                            commands = ""
                        return entry

                    def click(x, y):
                        return advance(f"M {x} {y} 0 0\nB 1 1\nB 0 1\n")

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
                    with (base.parents[2] / "i18n/game.csv").open(encoding="utf-8") as file:
                        translations = next(row[1:] for row in csv.reader(file) if row[0]=="UI_START")
                    for i, label in enumerate(translations, 1):
                        click(1360, 76)
                        click(220, 220 + i*59)
                        assert label.encode() in payload, label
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
                    key("P", 0, "live")
                    key("Escape", 0, "pause")
                    client.sendall(b"Q\n")
                    assert sim.wait(10) == 0
            finally:
                if sim.poll() is None:
                    sim.kill()


if __name__ == "__main__":
    check()
