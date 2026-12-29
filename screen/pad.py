import glob, os, select, struct, time

BUTTONS = {0: "go", 1: "back", 2: "other", 3: "other"}
pads, resting = {}, {}
while True:
    for path in set(glob.glob("/dev/input/js*")) - set(pads.values()):
        try:
            pads[os.open(path, os.O_RDONLY | os.O_NONBLOCK)] = path
        except OSError:
            pass
    if not pads:
        time.sleep(3)
        continue
    for fd in select.select(list(pads), [], [], 3)[0]:
        try:
            _, value, kind, number = struct.unpack("IhBB", os.read(fd, 8))
        except OSError:
            os.close(fd)
            del pads[fd]
            continue
        if kind == 1 and value and number in BUTTONS:
            print(BUTTONS[number], flush=True)
        elif kind == 2 and number in (0, 6):
            if abs(value) < 12000:
                resting[fd, number] = True
            elif abs(value) > 20000 and resting.get((fd, number), True):
                resting[fd, number] = False
                print("right" if value > 0 else "left", flush=True)
