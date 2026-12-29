import csv
from pathlib import Path


def hud(folder):
    return dict(MANGOHUD="1", MANGOHUD_CONFIG="alpha=0,background_alpha=0,font_size=1,autostart_log=1,"
                                              f"log_interval=100,output_folder={folder}")


def frames(folder, least=100):
    best = []
    for f in Path(folder).glob("*.csv"):
        if "summary" in f.name or f.name.startswith("gamescope"):
            continue
        rows = list(csv.reader(f.open(errors="replace")))
        head = next((i for i, r in enumerate(rows) if r[:2] == ["fps", "frametime"]), len(rows))
        best = max(best, [(float(r[0]), float(r[1])) for r in rows[head + 1:] if len(r) > 1 and float(r[1]) > 0], key=len)
    if len(best) < least:
        return None, None
    times = sorted(t for _, t in best)
    scale = 1000 if times[len(times) // 2] < 1000 else 1e6
    return round(sum(f for f, _ in best) / len(best), 1), round(scale / times[int(len(times) * .99)], 1)
