#!/usr/bin/env python3
"""Real pointer and key events for the nested session, over the Wayland wire
(zwlr_virtual_pointer, zwp_virtual_keyboard): no extra packages needed.

  input.py click X Y [right] | drag X1 Y1 X2 Y2 | move X Y | type TEXT | key NAME
Coordinates are on a 1366x768 screen. WAYLAND_DISPLAY picks the compositor."""
import array
import os
import socket
import struct
import sys
import tempfile
import time

W, H = 1366, 768
NAMES = {"esc": 1, "enter": 28, "backspace": 14}
KEYS = {**dict(zip("qwertyuiop", range(16, 26))), **dict(zip("asdfghjkl", range(30, 39))), **dict(zip("zxcvbnm", range(44, 51))), " ": 57}
KEYMAP = """xkb_keymap {
xkb_keycodes { include "evdev+aliases(qwerty)" };
xkb_types { include "complete" };
xkb_compat { include "complete" };
xkb_symbols { include "pc+us+inet(evdev)" };
};\0""".encode()


class Wire:
    def __init__(self):
        self.socket = socket.socket(socket.AF_UNIX)
        self.socket.connect(os.path.join(os.environ["XDG_RUNTIME_DIR"], os.environ["WAYLAND_DISPLAY"]))
        self.last = 1
        self.globals = {}
        registry = self.new()
        self.send(1, 1, struct.pack("I", registry))
        self.registry = registry
        self.sync()

    def new(self):
        self.last += 1
        return self.last

    def send(self, target, opcode, body=b"", fd=None):
        data = struct.pack("IHH", target, opcode, len(body) + 8) + body
        extra = [(socket.SOL_SOCKET, socket.SCM_RIGHTS, array.array("i", [fd]))] if fd is not None else []
        self.socket.sendmsg([data], extra)

    def sync(self):
        done = self.new()
        self.send(1, 0, struct.pack("I", done))
        buffer = b""
        while True:
            buffer += self.socket.recv(65536)
            while len(buffer) >= 8:
                target, opcode, size = struct.unpack("IHH", buffer[:8])
                if len(buffer) < size:
                    break
                body, buffer = buffer[8:size], buffer[size:]
                if target == 1 and opcode == 0:
                    sys.exit(f"wayland error: {body!r}")
                if target == self.registry and opcode == 0:
                    name, length = struct.unpack("II", body[:8])
                    self.globals[body[8:8 + length - 1].decode()] = name
                if target == done:
                    return

    def bind(self, interface, version=1):
        item = self.new()
        text = interface.encode() + b"\0"
        text += b"\0" * (-len(text) % 4)
        self.send(self.registry, 0, struct.pack("II", self.globals[interface], len(interface) + 1) + text + struct.pack("II", version, item))
        return item


def now():
    return int(time.monotonic() * 1000) & 0xFFFFFFFF


def main():
    action, *a = sys.argv[1:]
    wire = Wire()
    seat = wire.bind("wl_seat")
    if action in ("type", "key"):
        manager = wire.bind("zwp_virtual_keyboard_manager_v1")
        keyboard = wire.new()
        wire.send(manager, 0, struct.pack("II", seat, keyboard))
        with tempfile.TemporaryFile() as file:
            file.write(KEYMAP)
            file.flush()
            wire.send(keyboard, 0, struct.pack("II", 1, len(KEYMAP)), fd=file.fileno())
            wire.sync()
        for code in [NAMES[a[0]]] if action == "key" else [KEYS[c] for c in a[0]]:
            for state in (1, 0):
                wire.send(keyboard, 1, struct.pack("III", now(), code, state))
                wire.sync()
                time.sleep(0.02)
        return
    manager = wire.bind("zwlr_virtual_pointer_manager_v1")
    pointer = wire.new()
    wire.send(manager, 0, struct.pack("II", seat, pointer))

    def move(x, y):
        wire.send(pointer, 1, struct.pack("IIIII", now(), int(x), int(y), W, H))
        wire.send(pointer, 4)
        wire.sync()
        time.sleep(0.03)

    def button(state, code=0x110):
        wire.send(pointer, 2, struct.pack("III", now(), code, state))
        wire.send(pointer, 4)
        wire.sync()
        time.sleep(0.05)

    x, y = float(a[0]), float(a[1])
    move(x - 2, y)
    move(x, y)
    if action == "click":
        code = 0x111 if a[2:] == ["right"] else 0x110
        button(1, code)
        button(0, code)
    elif action == "drag":
        button(1)
        x2, y2 = float(a[2]), float(a[3])
        for i in range(1, 13):
            move(x + (x2 - x) * i / 12, y + (y2 - y) * i / 12)
        button(0)
    time.sleep(0.1)


main()
