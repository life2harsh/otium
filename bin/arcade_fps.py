from pathlib import Path


def hud(folder):
    return dict(MANGOHUD="1", MANGOHUD_CONFIG="alpha=0,background_alpha=0,font_size=1,autostart_log=1,"
                                              f"log_interval=100,output_folder={folder}")


def sample(line):
    try:
        fps, ms = map(float, line.split(",")[:2])
        return [(fps, ms)] if 0 < ms < 1e9 and 0 <= fps < 1e9 else []
    except ValueError:
        return []


def frames(folder, least=100):
    best = []
    for f in Path(folder).glob("*.csv"):
        if "summary" not in f.name and not f.name.startswith("gamescope"):
            log = f.read_text(errors="replace").partition("fps,frametime")[2]
            best = max(best, [s for line in log.splitlines()[1:] for s in sample(line)], key=len)
    if len(best) < least:
        return None, None
    times = sorted(t for _, t in best)
    scale = 1000 if times[len(times) // 2] < 1000 else 1e6
    return round(sum(f for f, _ in best) / len(best), 1), round(scale / times[int(len(times) * .99)], 1)
