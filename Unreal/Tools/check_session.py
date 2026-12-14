"""Exercise the actual staged binary and its handshake without opening a viewport."""
from pathlib import Path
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

                    def receive():
                        length, = struct.unpack("<I", stream.read(4))
                        assert 80 <= length <= 256 * 1024**2
                        data = stream.read(length)
                        assert len(data) == length and data[-1] == 0
                        n, = struct.unpack_from("<I", data, 8)
                        return data[1], data[12:12+n].decode(), length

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
                    key("Enter", 0, "live")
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
