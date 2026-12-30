#!/usr/bin/env python3
import array, ctypes, fcntl, glob, os, select, signal, struct, time

ctypes.CDLL(None).prctl(1, signal.SIGTERM)

SOUTH, EAST, START = 304, 305, 315
TOP, SIDE, LEFT, RIGHT = {"sony": 307, "xbox": 308}, {"sony": 308, "xbox": 307}, 310, 311
WAYS = {0: ("left", "right"), 1: ("up", "down"), 16: ("left", "right"), 17: ("up", "down")}
HOLD, REPEAT, ECHO = 0.38, 0.11, 0.08


def ask(fd, code, size, kind="B"):
    data = array.array(kind, [0] * size)
    fcntl.ioctl(fd, 0x80006A00 | code | (len(data) * data.itemsize) << 16, data)
    return data


class Pad:
    def __init__(self, path):
        self.fd = os.open(path, os.O_RDONLY | os.O_NONBLOCK)
        try:
            self.buttons, self.axes = ask(self.fd, 0x34, 512, "H"), ask(self.fd, 0x32, 64)
            if SOUTH not in self.buttons:
                raise LookupError
            vendor = open(f"/sys/class/input/{os.path.basename(path)}/device/id/vendor").read().strip()
        except (OSError, LookupError):
            os.close(self.fd)
            raise
        self.kind = "sony" if vendor == "054c" else "xbox"
        self.actions = {SOUTH: "go", EAST: "back", START: "options", TOP[self.kind]: "library",
                        SIDE[self.kind]: "search", LEFT: "prev", RIGHT: "next"}
        self.lean, self.held, self.due = {}, None, 0


pads, skip, last, shown = {}, set(), (None, None, 0), None


def say(pad, what):
    global last
    now = time.monotonic()
    if what == last[1] and pad is not last[0] and now - last[2] < ECHO:
        return
    last = (pad, what, now)
    print(pad.kind, what, flush=True)


while True:
    present = set(glob.glob("/dev/input/js*"))
    skip &= present
    for path in present - set(pads) - skip:
        try:
            pads[path] = Pad(path)
        except LookupError:
            skip.add(path)
        except OSError:
            continue
    kind = "sony" if any(p.kind == "sony" for p in pads.values()) else "xbox" if pads else "keys"
    if kind != shown:
        shown = kind
        print(kind, flush=True)
    now = time.monotonic()
    wait = min([max(0, p.due - now) for p in pads.values() if p.held] + [2])
    ready = select.select([p.fd for p in pads.values()], [], [], wait)[0]
    for path, pad in list(pads.items()):
        if pad.fd in ready:
            try:
                data = os.read(pad.fd, 512)
            except OSError:
                os.close(pad.fd)
                del pads[path]
                continue
            for _, value, event, number in struct.iter_unpack("<IhBB", data):
                if event == 1 and value and (what := pad.actions.get(pad.buttons[number])):
                    say(pad, what)
                elif event == 2 and (ways := WAYS.get(pad.axes[number])):
                    before = pad.lean.get(number, 0)
                    edge = 11000 if before else 19000
                    after = 0 if abs(value) < edge else 1 if value > 0 else -1
                    if after != before:
                        pad.lean[number] = after
                        pad.held = ways[after > 0] if after else None
                        pad.due = time.monotonic() + HOLD
                        if after:
                            say(pad, pad.held)
        if pad.held and time.monotonic() >= pad.due:
            pad.due = time.monotonic() + REPEAT
            say(pad, pad.held)
