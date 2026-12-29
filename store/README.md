# Store

Data for the F7 game mode: owned Steam games and deals. Buying is always done by you in Steam.

| Command | Job |
|---|---|
| `arcade-owned` | Writes `~/.local/share/arcade/owned.json` from Steam's local files, plus names from the store |
| `arcade-install <appid>` | Hands the install to Steam and prints progress as JSON lines. `--check` tests space and Steam only, `--status` prints the state once, `--watch` follows a download, `--active` lists downloads |
| `arcade-deals` | Writes `~/.local/share/arcade/deals.json` and `picks.json`, the few uninstalled games shown first. `-v` shows the tags and games it matched from |

## Rules
`~/.config/arcade/deals.json`: `max_total` in rupees, `liked` (appid: weight), `bored_by`, `already_played`, `hidden`, review limits. Changes apply on the next run.

## Run labels
- `measured`: average FPS from `sessions.jsonl` for that exact game
- `likely`: works on Steam Deck or has a Linux version, and asks for an old or modest graphics card
- `uncertain`: probably works, but the requirements are vague or near this laptop's limit
- `heavy`: only ever in `waiting`

These are rules of thumb, not FPS promises.

## owned.json
`owner` is `you` or `family` for installed games and null otherwise. Steam's local files list your own and Steam Family games together. `free` means a free licence.

## Sources
Steam's public store and Web API, cached in `~/.cache/arcade-store` and refreshed at most every 20 hours. Only appids, tags and the country code are sent. `ITAD_KEY=` in `~/.config/arcade/env` adds the lowest past price as `lowest`; this has not been tested with a real key. ProtonDB is not used: its summaries have no published terms and its robots.txt refuses AI crawlers.

## Daily refresh (off by default)
    systemctl --user enable --now arcade-deals.timer
