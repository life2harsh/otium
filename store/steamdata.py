import json, os, re, struct, time, zlib, urllib.parse, urllib.request
from pathlib import Path

H = Path.home()
STEAM = H / ".local/share/Steam"
DATA, CONF = H / ".local/share/arcade", H / ".config/arcade"
CACHE = H / ".cache/arcade-store"
API = "https://api.steampowered.com/"
STORE = "https://store.steampowered.com/"


def read(path, default):
    try:
        return json.loads(path.read_text())
    except (OSError, ValueError):
        return default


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
                include_platforms=True, include_release=True, include_all_purchase_options=True)
    for i in range(0, len(appids), 50):
        query = dict(ids=[{"appid": a} for a in appids[i:i + 50]], data_request=want,
                     context=dict(language="english", country_code=country))
        reply = fetch(API + "IStoreBrowseService/GetItems/v1/", hours, input_json=json.dumps(query))
        out |= {x["id"]: x for x in reply["response"]["store_items"] if x.get("success") == 1}
    return out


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
