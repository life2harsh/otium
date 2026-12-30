# Store

Data for the F7 game mode: owned Steam games and deals.

| Command | Job |
|---|---|
| `arcade-owned` | Writes `~/.local/share/arcade/owned.json` from Steam's local files, plus names from the store |
| `arcade-install <appid>` | Hands the install to Steam and prints progress as JSON lines. `--check` tests space only, on the library folder with the most room, `--status` prints the state once, `--watch` follows a download, `--active` lists downloads |
| `arcade-deals` | Writes `~/.local/share/arcade/deals.json` and `picks.json`, the few uninstalled games shown first. `-v` shows the tags and games it matched from |

## Rules
`~/.config/arcade/deals.json`: `country`, `max_total` in that country's currency, `liked` (appid: weight), `bored_by`, `already_played`, `hidden`, review limits. Anything left out uses `deals.default.json`. Changes apply on the next run.

Without enough play time to learn from, deals are popular, well-reviewed games.

## Run labels
Each game has `runs` (the label), `verdict` (the short text: "Runs well", "Might run", "Too heavy", "Might not work") and `detail` (why). Memory and graphics card are read from the machine; see `machine.json` in `../README.md`.

- `measured`: average FPS from `sessions.jsonl` for that exact game
- `likely`: works on Steam Deck or has a Linux version, and asks for an old or modest graphics card
- `uncertain`: probably works, but the requirements are vague, near the limit, or the graphics card isn't recognised
- `heavy`: needs more graphics power or memory; only ever in `waiting`
- `unsupported`: no sign that it works on Linux; left out of deals

## deals.json
`currency` is the ISO code Steam returned for `country`, or null when nothing was priced.

## owned.json
`reason` is set, with an empty list, when Steam isn't set up or signed in. `owner` is `you` or `family` for installed games and null otherwise. Steam's local files list your own and Steam Family games together. `free` means a free licence.

## Sources
Steam's public store and Web API, cached in `~/.cache/arcade-store` and refreshed at most every 20 hours. Only appids, tags and the country code are sent. `ITAD_KEY=` in `~/.config/arcade/env` adds the lowest past price as `lowest`; this has not been tested with a real key. ProtonDB is not used: its summaries have no published terms and its robots.txt refuses AI crawlers.

## Daily refresh (off by default)
    systemctl --user enable --now arcade-deals.timer
