import json, os, re, struct, time, zlib, urllib.parse, urllib.request
from pathlib import Path

H = Path.home()
STEAM = H / ".local/share/Steam"
DATA = Path(os.environ.get("ARCADE_DATA", H / ".local/share/arcade"))
CONF = Path(os.environ.get("ARCADE_CONF", H / ".config/arcade"))
CACHE = H / ".cache/arcade-store"
API = "https://api.steampowered.com/"
STORE = "https://store.steampowered.com/"
HEAVY = [(r"RTX|RX\s?[5-9]\d{3}|\bArc\b|GTX\s?(9[6-9]0|10[6-8]0|16\d0)|RX\s?[45][6-9]0|R9", 3),
         (r"GTX\s?(6[5-9]0|7[5-9]0|950|1050)|RX\s?[45]50|HD\s?7[89]\d0|R7", 2),
         (r"GTX?S?\s?(\d{3})\b|GeForce|Radeon|Intel|HD\s?\d{4}|Direct\s?X|Shader|OpenGL|\d+\s?MB|integrated", 1)]


def read(path, default):
    try:
        return json.loads(path.read_text())
    except (OSError, ValueError):
        return default


CC = read(CONF / "deals.json", {}).get("country", "IN")


def write(path, data):
    path.parent.mkdir(parents=True, exist_ok=True)
    tmp = path.with_name(f".{path.name}.{os.getpid()}")
    tmp.write_text(json.dumps(data, indent=1, ensure_ascii=False))
    tmp.replace(path)


def fetch(url, hours=20, pause=1.5, **params):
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


def runs(app, item, hours=24 * 7):
    measured = speeds()
    if app in measured:
        return ("measured" if measured[app] >= 30 else "heavy"), f"{measured[app]:.0f} FPS average on this laptop"
    platform = item.get("platforms", {})
    deck, native = platform.get("steam_deck_compat_category", 0), platform.get("steamos_linux")
    text, _ = requirement(app, hours)
    ram = re.search(r"(\d+)\s*GB\s*(?:of\s*)?RAM", text, re.I)
    card = re.search(r"(?:Graphics|Video)[^:]*:(.*?)(?:DirectX\s*:|Network\s*:|Storage\s*:|Hard D\w+\s*:|Sound|Additional|$)", text, re.I | re.S)
    levels = [n for p, n in HEAVY if card and re.search(p, card[1], re.I)]
    level = 1 if card and re.search(r"Iris|Intel U?HD", card[1], re.I) else max(levels, default=0)
    if level == 3 or ram and int(ram[1]) > 12:
        return "heavy", "minimum graphics card or memory is above this laptop"
    if deck == 1 or not deck and not native:
        return "unsupported", "no sign that it works on Linux"
    status = {3: "Steam Deck Verified", 2: "Steam Deck Playable"}.get(deck, "has a Linux version")
    if level == 1 and (deck >= 2 or native):
        return "likely", f"{status}, modest minimum graphics"
    return "uncertain", f"{status}, " + ("minimum graphics card is close to this laptop's limit" if level == 2 else "graphics needs are unclear" if not level else "not rated Verified")


def licences():
    raw = (STEAM / "appcache/packageinfo.vdf").read_bytes()
    if raw[:4] != b"(UV\x06":
        raise SystemExit("Steam changed packageinfo.vdf; owned games can't be read until arcade-store is updated")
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
    return max(STEAM.glob("userdata/*/config/localconfig.vdf"), key=lambda p: p.stat().st_mtime)


def played():
    text, out = account().read_text(errors="replace"), {}
    for app, body in re.findall(r'\n\t{5}"(\d+)"\n\t{5}\{(.*?)\n\t{5}\}', text, re.S):
        values = dict(re.findall(r'\n\t{6}"(LastPlayed|Playtime)"\t+"(\d+)"', body))
        if values:
            out[int(app)] = int(values.get("Playtime", 0)), int(values.get("LastPlayed", 0)) or None
    return out


def manifests():
    libraries = re.findall(r'"path"\s+"([^"]+)"', (STEAM / "steamapps/libraryfolders.vdf").read_text())
    out = {}
    for library in {Path(x).resolve() for x in libraries}:
        for path in library.glob("steamapps/appmanifest_*.acf"):
            values = dict(re.findall(r'\n\t"(\w+)"\t+"([^"]*)"', path.read_text(errors="replace")))
            out[int(values["appid"])] = values
    return out
