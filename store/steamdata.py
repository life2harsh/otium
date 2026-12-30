import functools, json, os, re, struct, subprocess, time, zlib
from pathlib import Path

H = Path.home()
DATA = Path(os.environ.get("ARCADE_DATA", H / ".local/share/arcade"))
CONF = Path(os.environ.get("ARCADE_CONF", H / ".config/arcade"))
CACHE = H / ".cache/arcade-store"
API = "https://api.steampowered.com/"
STORE = "https://store.steampowered.com/"
HEAVY = [(r"RTX|RX\s?[5-9]\d{3}|\bArc\b|GTX\s?(9[6-9]0|10[6-8]0|16\d0)|RX\s?[45][6-9]0|R9", 3),
         (r"GTX\s?(6[5-9]0|7[5-9]0|950|1050)|RX\s?[45]50|HD\s?7[89]\d0|R7", 2),
         (r"GTX?S?\s?(\d{3})\b|GeForce|Radeon|Intel|HD\s?\d{4}|Direct\s?X|Shader|OpenGL|\d+\s?MB|integrated", 1)]
POWER = [(r"Iris.?Xe|Intel Arc Graphics|Radeon (6[68]0M|7[468]0M|8[4-9]0M)|VanGogh", 2),
         (r"HD Graphics|Iris|Vega (Mobile )?Series", 1), (r"RTX [2-9]\d{3}|RX\s?[5-9]\d{3}|Arc [AB][57]\d0", 4),
         (HEAVY[0][0], 3), (HEAVY[1][0], 2)]
VERDICTS = dict(measured="Runs well", likely="Runs well", uncertain="Might run", heavy="Too heavy", unsupported="Might not work")
START_LIMIT = 600


def read(path, default):
    try:
        return json.loads(path.read_text())
    except (OSError, ValueError):
        return default


CC = read(CONF / "deals.json", {}).get("country", "IN")
MACHINE = read(CONF / "machine.json", {})


def steam_root():
    spots = [H / p for p in (".local/share/Steam", ".steam/root", ".steam/debian-installation",
                             ".var/app/com.valvesoftware.Steam/.local/share/Steam", "snap/steam/common/.local/share/Steam")]
    if MACHINE.get("steam"):
        return Path(MACHINE["steam"]).expanduser()
    return next((p for p in spots if (p / "steamapps").is_dir()), spots[0])


def steam_command():
    root = str(steam_root())
    if "/com.valvesoftware.Steam/" in root:
        return ["flatpak", "run", "com.valvesoftware.Steam"]
    return ["snap", "run", "steam"] if "/snap/steam/" in root else ["steam"]


def steam_pid(appid):
    tag = b"AppId=%d" % appid
    for p in Path("/proc").glob("[0-9]*/cmdline"):
        try:
            args = p.read_bytes().split(b"\0")
        except OSError:
            continue
        if b"SteamLaunch" in args and tag in args:
            return p.parent


def steam_up():
    return not subprocess.run(["pgrep", "-u", str(os.getuid()), "-x", "steam"], capture_output=True).returncode


def open_steam(url):
    env = [f"--setenv={k}={os.environ[k]}" for k in ("WAYLAND_DISPLAY", "DISPLAY", "PATH") if k in os.environ]
    subprocess.run(["systemd-run", "--user", "--collect", "-q", *env, *steam_command(), *([] if steam_up() else ["-silent"]), url])


def libraries():
    listed = steam_root() / "steamapps/libraryfolders.vdf"
    paths = re.findall(r'"path"\s+"([^"]+)"', listed.read_text()) if listed.exists() else []
    return sorted({Path(p).resolve() for p in [steam_root(), *paths] if Path(p, "steamapps").is_dir()})


def downloads():
    try:
        named = subprocess.run(["xdg-user-dir", "DOWNLOAD"], capture_output=True, text=True).stdout.strip()
    except OSError:
        named = ""
    return Path(named) if named and Path(named) != H else H / "Downloads"


def write(path, data):
    path.parent.mkdir(parents=True, exist_ok=True)
    tmp = path.with_name(f".{path.name}.{os.getpid()}")
    tmp.write_text(json.dumps(data, indent=1, ensure_ascii=False))
    tmp.replace(path)


def fetch(url, hours=20, pause=1.5, **params):
    import urllib.parse, urllib.request
    url += "?" + urllib.parse.urlencode(params)
    path = CACHE / (re.sub(r"\W+", "_", url)[-60:] + f"_{zlib.crc32(url.encode()):x}.json")
    if path.exists() and time.time() - path.stat().st_mtime < hours * 3600:
        return read(path, None)
    request = urllib.request.Request(url, headers={"User-Agent": "Mozilla/5.0 arcade-store"})
    with urllib.request.urlopen(request, timeout=30) as reply:
        data = json.load(reply)
    write(path, data)
    time.sleep(pause)
    return data


def items(appids, country, hours=20):
    out, appids = {}, sorted(set(appids))
    want = dict(include_basic_info=True, include_tag_count=20, include_reviews=True,
                include_platforms=True, include_release=True, include_all_purchase_options=True, include_assets=True)
    for i in range(0, len(appids), 50):
        query = dict(ids=[{"appid": a} for a in appids[i:i + 50]], data_request=want,
                     context=dict(language="english", country_code=country))
        reply = fetch(API + "IStoreBrowseService/GetItems/v1/", hours, input_json=json.dumps(query))
        out |= {x["id"]: x for x in reply["response"]["store_items"] if x.get("success") == 1}
    return out


def cover(item):
    assets = item.get("assets", {})
    name = assets.get("library_capsule_2x") or assets.get("library_capsule")
    return assets["asset_url_format"].replace("${FILENAME}", name) if name and assets.get("asset_url_format") else None


def speeds():
    out, sessions = {}, DATA / "sessions.jsonl"
    for line in sessions.read_text().splitlines() if sessions.exists() else []:
        s = json.loads(line)
        if s.get("fps_avg") and s["id"].startswith("steam-"):
            out[int(s["id"][6:])] = s["fps_avg"]
    return out


def requirement(app, hours=24 * 7):
    data = fetch(STORE + "api/appdetails", hours, appids=app, cc=CC, l="english")[str(app)].get("data") or {}
    pc = data.get("pc_requirements") or {}
    text = re.sub(r"<[^>]+>", " ", pc.get("minimum", "")).replace("®", "").replace("™", "")
    return text, data.get("price_overview") or {}


@functools.cache
def machine():
    ram = MACHINE.get("ram_gb") or -(-os.sysconf("SC_PHYS_PAGES") * os.sysconf("SC_PAGE_SIZE") // 2**31) * 2
    try:
        cards = subprocess.run(["lspci", "-d", "::03xx"], capture_output=True, text=True).stdout.splitlines()
    except OSError:
        cards = []
    powers = [next((n for p, n in POWER if re.search(p, card)), None) for card in cards]
    best = max((p for p in powers if p), default=None)
    return ram, MACHINE.get("gpu") or (best if None not in powers or best and best > 2 else None)


def runs(app, item, hours=24 * 7):
    label, detail = judge(app, item, hours)
    return dict(runs=label, verdict=VERDICTS[label], detail=detail)


def judge(app, item, hours):
    measured = speeds()
    if app in measured:
        return ("measured" if measured[app] >= 30 else "heavy"), f"{measured[app]:.0f} FPS average"
    platform = item.get("platforms", {})
    deck, native = platform.get("steam_deck_compat_category", 0), platform.get("steamos_linux")
    text, _ = requirement(app, hours)
    ram = re.search(r"(\d+)\s*GB\s*(?:of\s*)?RAM", text, re.I)
    card = re.search(r"(?:Graphics|Video)[^:]*:(.*?)(?:DirectX\s*:|Network\s*:|Storage\s*:|Hard D\w+\s*:|Sound|Additional|$)", text, re.I | re.S)
    levels = [n for p, n in HEAVY if card and re.search(p, card[1], re.I)]
    level = 1 if card and re.search(r"Iris|Intel U?HD", card[1], re.I) else max(levels, default=0)
    memory, power = machine()
    if ram and int(ram[1]) > memory - (4 if power in (1, 2) else 0):
        return "heavy", f"needs {ram[1]} GB of memory"
    if power and level > power:
        return "heavy", "needs a stronger graphics card"
    if deck == 1 or not deck and not native:
        return "unsupported", "no sign that it works on Linux"
    status = {3: "Steam Deck Verified", 2: "Steam Deck Playable"}.get(deck, "has a Linux version")
    if level and level < (power or 2):
        return "likely", f"{status}, modest graphics needs"
    return "uncertain", f"{status}, " + ("graphics needs are unclear" if not level else "close to the graphics card's limit" if power else "graphics card not recognised")


def licences():
    raw = (steam_root() / "appcache/packageinfo.vdf").read_bytes()
    if raw[:4] != b"(UV\x06":
        raise SystemExit("Steam changed packageinfo.vdf; owned games can't be read until this is updated")
    pos, apps = 8, {}

    def text():
        nonlocal pos
        end = raw.index(0, pos)
        value, pos = raw[pos:end].decode("utf-8", "replace"), end + 1
        return value

    def table():
        nonlocal pos
        out = {}
        while (kind := raw[pos]) != 8:
            pos += 1
            key = text()
            if kind == 0:
                out[key] = table()
            elif kind == 1:
                out[key] = text()
            else:
                size, form = (4, "<i") if kind == 2 else (8, "<Q")
                out[key] = struct.unpack_from(form, raw, pos)[0]
                pos += size
        pos += 1
        return out

    while (package := struct.unpack_from("<I", raw, pos)[0]) != 0xFFFFFFFF:
        pos += 36
        info = next(iter(table().values()))
        if package:
            for app in info.get("appids", {}).values():
                apps.setdefault(app, set()).add(info.get("billingtype"))
    return apps


def account():
    return max(steam_root().glob("userdata/*/config/localconfig.vdf"), key=lambda p: p.stat().st_mtime)


def played():
    text, out = account().read_text(errors="replace"), {}
    for app, body in re.findall(r'\n\t{5}"(\d+)"\n\t{5}\{(.*?)\n\t{5}\}', text, re.S):
        values = dict(re.findall(r'\n\t{6}"(LastPlayed|Playtime)"\t+"(\d+)"', body))
        if values:
            out[int(app)] = int(values.get("Playtime", 0)), int(values.get("LastPlayed", 0)) or None
    return out


def manifests():
    out = {}
    for library in libraries():
        for path in library.glob("steamapps/appmanifest_*.acf"):
            values = dict(re.findall(r'\n\t"(\w+)"\t+"([^"]*)"', path.read_text(errors="replace")))
            if "appid" in values:
                out[int(values["appid"])] = values
    return out
