#!/usr/bin/env python3
import fcntl, io, json, os, re, sys, urllib.parse, urllib.request
from pathlib import Path
sys.path.insert(0, str(Path(__file__).resolve().parent.parent / "store"))
from steamdata import CC, CONF, DATA, items, read, steam_root, write

try:
    from PIL import Image
except ImportError:
    Image = None

ART, INDEX = DATA / "art", DATA / "art/index.json"
CACHE = steam_root() / "appcache/librarycache"
CDN = "https://shared.steamstatic.com/store_item_assets/steam/apps"
DELISTED = {"grandtheftautoiii": 12100, "grandtheftautovicecity": 12110, "grandtheftautosanandreas": 12120}
WANTED = dict(hero=("library_hero_2x.jpg", "library_hero.jpg"), logo=("logo_2x.png", "logo.png"),
              cover=("library_600x900_2x.jpg", "library_600x900.jpg", "library_capsule.jpg"))


def fetch(url, headers={}):
    try:
        request = urllib.request.Request(url, headers={"User-Agent": "arcade", **headers})
        with urllib.request.urlopen(request, timeout=8) as reply:
            return reply.read()
    except (OSError, ValueError):
        return None


def plain(name):
    return re.sub(r"[\W_]+", "", name.lower())


def find_appid(name):
    if plain(name) in DELISTED:
        return DELISTED[plain(name)]
    hits = json.loads(fetch("https://steamcommunity.com/actions/SearchApps/" + urllib.parse.quote(name, safe="")) or "[]")
    return next((int(h["appid"]) for h in hits if plain(h["name"]) == plain(name)), None)


def griddb(name, kind):
    env = CONF / "env"
    key = re.search(r"STEAMGRIDDB_KEY=[\"']?([\w-]+)", env.read_text()) if env.exists() else None
    if not key:
        return None
    api, auth = "https://www.steamgriddb.com/api/v2", {"Authorization": f"Bearer {key[1]}"}
    found = json.loads(fetch(f"{api}/search/autocomplete/{urllib.parse.quote(name, safe='')}", auth) or "{}").get("data")
    path = dict(hero="heroes", logo="logos", cover="grids")[kind]
    size = "?dimensions=600x900" if kind == "cover" else ""
    art = found and json.loads(fetch(f"{api}/{path}/game/{found[0]['id']}{size}", auth) or "{}").get("data")
    return fetch(art[0]["url"]) if art else None


def listed(appid, kind):
    try:
        assets = items([appid], CC, 24 * 30).get(appid, {}).get("assets", {})
    except (OSError, ValueError, KeyError):
        return None
    part = dict(hero="library_hero", logo="library_logo", cover="library_capsule")[kind]
    name = assets.get(part + "_2x") or assets.get(part)
    return fetch(f"{CDN.removesuffix('/steam/apps')}/{assets['asset_url_format'].replace('${FILENAME}', name)}") if name and assets.get("asset_url_format") else None


def local(appid, kind):
    hits = [p for n in WANTED[kind] for p in (CACHE / str(appid)).rglob(n)]
    return hits[0] if hits else None


def tint(path):
    with Image.open(path) as im:
        small = im.convert("RGB").resize((48, 16)).convert("HSV")
    raw = small.tobytes()
    px = [p for p in zip(raw[::3], raw[1::3], raw[2::3]) if p[2] > 40] or [(160, 80, 90)]
    weight = [0.0] * 24
    for h, s, v in px:
        weight[h * 24 // 256] += (s / 255) ** 1.5 * v / 255
    best = weight.index(max(weight))
    near = [p for p in px if p[0] * 24 // 256 == best]
    hue, sat = sum(p[0] for p in near) / len(near), sum(p[1] for p in near) / len(near)
    return [round(hue / 255, 3), round(sat / 255 * min(1, max(weight) / 12), 3)]


def crop(data):
    if not Image:
        return data
    im = Image.open(io.BytesIO(data)).convert("RGBA")
    box = im.getchannel("A").point(lambda a: 255 if a > 12 else 0).getbbox()
    out = io.BytesIO()
    (im.crop(box) if box else im).save(out, "PNG")
    return out.getvalue()


def collect(game, appid, wanted=WANTED):
    folder, found = ART / game["id"], {}
    folder.mkdir(parents=True, exist_ok=True)
    for kind, names in wanted.items():
        mine = next((p for p in (CONF / "art" / game["id"]).glob(f"{kind}.*")), None)
        file = folder / (kind + (".png" if kind == "logo" else ".jpg"))
        if mine:
            found[kind] = str(mine)
            continue
        if not file.exists():
            data = fetch(f"{CDN.removesuffix('/steam/apps')}/{game['art']}") if kind == "cover" and game.get("art") else None
            data = data or next((d for n in names[:1] if appid and (d := fetch(f"{CDN}/{appid}/{n}"))), None)
            if not data and appid and (hit := local(appid, kind)):
                data = hit.read_bytes()
            data = data or next((d for n in names[1:] if appid and (d := fetch(f"{CDN}/{appid}/{n}"))), None) or appid and listed(appid, kind) or griddb(game["name"], kind)
            if not data:
                continue
            file.write_bytes(crop(data) if kind == "logo" else data)
        found[kind] = str(file)
    if Image and (look := found.get("hero") or found.get("cover")):
        found["tint"] = tint(look)
    return found


def save(gid, entry):
    with open(ART / ".lock", "w") as lock:
        fcntl.flock(lock, fcntl.LOCK_EX)
        write(INDEX, read(INDEX, {}) | {gid: entry})


ART.mkdir(parents=True, exist_ok=True)
if sys.argv[1:2] in (["--covers"], ["--scene"]):
    known = [read(DATA / f"{n}.json", {}) for n in ("deals", "picks", "owned")]
    games = [g for k in known for g in [*k.get("games", []), *k.get("singles", []), *k.get("waiting", []), *sum((b["games"] for b in k.get("bundles", [])), [])]]
    scene = sys.argv[1] == "--scene"
    for appid in map(int, sys.argv[2:3] if scene else sys.argv[2:]):
        game = next((g for g in games if g["appid"] == appid), dict(name=sys.argv[3]) if scene else None)
        gid = f"steam-{appid}"
        old = read(INDEX, {}).get(gid, {})
        kinds = {k: WANTED[k] for k in ("cover", "hero") if k in old or k == "cover" or scene}
        if game and not kinds.keys() <= old.keys():
            found = collect(game | dict(id=gid), appid, kinds)
            if found.keys() - old.keys():
                save(gid, dict(key=[game["name"], appid]) | old | found)
    sys.exit()
index, override = read(INDEX, {}), read(CONF / "art.json", {})
for path in sorted((DATA / "games.d").glob("*.json")):
    game = read(path, None)
    if not game:
        continue
    old, appid = index.get(game["id"], {}), override.get(game["id"]) or game.get("appid")
    key = [game["name"], appid]
    if old.get("key") == key and "--force" not in sys.argv and all(os.path.exists(old[k]) for k in WANTED if k in old) and "hero" in old:
        continue
    try:
        save(game["id"], dict(key=key) | collect(game, appid or find_appid(game["name"])))
    except (OSError, ValueError, KeyError) as problem:
        print(game["id"], problem, file=sys.stderr)
        continue
