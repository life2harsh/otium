# Arcade

F7 game mode: a full-screen game interface that covers the desktop until F7 is pressed again. Work windows keep running, out of sight.

## Requirements
- [niri](https://github.com/YaLTeR/niri) 26.04 or newer. Other desktops won't work: the mode is built on niri's workspaces and rules.
- Quickshell (`qs`), Qt 6 Multimedia, a recent Python 3, `jq`, `socat`, systemd user services
- Steam, for Steam games, the uninstalled list and deals
- Optional: Pillow (colours from game art), noctalia (hides the bar's pop-ups and turns on Do Not Disturb)
- Only for setting up downloaded games: `umu-launcher`, Proton, gamescope, bubblewrap, bsdtar, MangoHud and Claude Code

Tested on one laptop only: CachyOS, Intel Iris Xe, one 1080p screen.

## Install
Nothing here needs root. From the folder you downloaded:

    cp -r . ~/arcade
    mkdir -p ~/.config/systemd/user ~/.config/niri/cfg
    ln -s ~/arcade/setup/arcade.service ~/arcade/setup/arcade-watch.path ~/arcade/setup/arcade-watch.service ~/.config/systemd/user/
    cp ~/arcade/store/arcade-deals.* ~/.config/systemd/user/
    sed "s#HOME#$HOME#" ~/arcade/setup/arcade.kdl > ~/.config/niri/cfg/arcade.kdl

Add two lines at the end of `~/.config/niri/config.kdl`, with your own user id (`id -u`) in place of 1000:

    include "./cfg/arcade.kdl"
    include optional=true "/run/user/1000/arcade.kdl"

Then check and start:

    niri validate
    ~/arcade/bin/arcade-sync; ~/arcade/bin/arcade-owned; ~/arcade/bin/arcade-deals
    systemctl --user daemon-reload
    systemctl --user enable --now arcade arcade-watch.path

Press F7. To use another key, change it in `~/.config/niri/cfg/arcade.kdl`.

## Use
- **F7** enters and leaves. A running game stays alive when you leave, and F7 returns to it.
- Home shows what you play. **Library** has three rooms: Installed, Not installed and Deals. Controls are in `ui/README.md`.
- Install hands the game to Steam, which asks before it downloads. Deals open the game's Steam page; buying is always done by you there. Close Steam's window, or press F7 twice, to come back.
- While a game starts, **S** brings the Steam window here, for dialogs that need an answer.
- `arcade-setup "<archive or request>"` sets up a downloaded game. New archives in Downloads also raise a "Set up" pop-up; nothing is unpacked before a yes.
- `~/.config/arcade/names.json` corrects a name: `{"steam-367520": "Hollow Knight"}`. `~/.config/arcade/env` can hold `STEAMGRIDDB_KEY=...` for covers of non-Steam games.
- `NAME` holds the name shown on screen.

## How it works
| Part | Job |
|---|---|
| `bin/arcade-mode` | Service `arcade`. Runs the UI, follows niri, keeps games on workspace `arcade` and work on its own workspaces |
| `bin/arcade-toggle` | What F7 runs; restarts the service if it is down |
| `bin/arcade-launch <id>` | Starts a game and logs the session |
| `bin/arcade-sync` | Steam library and covers into `~/.local/share/arcade/games.d` |
| `bin/arcade-watch` | Notices new games, run by `arcade-watch.path` |
| `bin/arcade-owned`, `arcade-install`, `arcade-deals` | Uninstalled games, installs and deals; see `store/README.md` |
| `bin/arcade-setup`, `setup/arcade-step` | Setup agent and the only actions it has. Its instructions: `setup/RECIPE.md`, `setup/LESSONS.md` |
| `bin/arcade-sandbox` | Hides the home folder, session bus and network from games it sets up |

While the mode is on, temporary niri rules live in `$XDG_RUNTIME_DIR/arcade.kdl`: window shortcuts, the hot corner and window self-activation are off. Leaving, or a crash, removes them and brings back the bar and notifications. `arcade-mode --restore` does that by hand.

## Changing the UI
Edit `ui`, then `systemctl --user restart arcade`. The UI is a Quickshell config that connects to the socket in `$ARCADE_SOCK`.

It sends one line each: `screen` (once, on connect), `play <id>`, `steam`, `store <appid>` (open that Steam page here), `toggle`.

It receives one JSON object per line:
- `up`: show the full-screen cover
- `front`: true means the Overlay layer with keyboard focus; false means the Bottom layer, behind a game or dialog
- `output`: the monitor in use
- `waiting`: true while F7 is queued behind the lock screen; take no input and stay silent
- `starting`: name of the game being started, or empty
- `game`: the launch state below

## Launch state
`$XDG_RUNTIME_DIR/arcade-game.json`, replaced atomically on each change:

    {"state": "starting", "id": "steam-367520", "name": "Hollow Knight", "reason": "", "queued": false}

`state` is `idle`, `starting`, `running`, `exited` or `failed`. `reason` is set only for `failed`. `exited` and `failed` stay until the next launch.

`queued` is true from F7 on the lock screen until the unlock, or until a second F7 cancels it. The cover is already up behind the lock by then, so unlocking opens straight into game mode. F7 on the lock screen while game mode is on does the reverse.

## Session log
`~/.local/share/arcade/sessions.jsonl`, one line per session of a minute or more, kept on this laptop. FPS comes from MangoHud, so it is null for Steam games unless `MANGOHUD=1 %command%` is in their launch options.

## Turn off
    systemctl --user disable --now arcade arcade-watch.path

## Uninstall
    systemctl --user disable --now arcade arcade-watch.path arcade-deals.timer
    rm ~/.config/systemd/user/arcade{.service,-watch.path,-watch.service,-deals.service,-deals.timer} ~/.config/niri/cfg/arcade.kdl

1. Remove the two `arcade.kdl` lines from `~/.config/niri/config.kdl`.
2. If you use the game look for the lock screen, put your own lock back first; it borrows its font from here.
3. Delete `~/arcade`, `~/.local/share/arcade`, `~/.config/arcade` and `~/.cache/arcade-store`. Games stay where they are.

## Extras that are not included
On the laptop this was built on, the bar slides away through an `island` IPC call to a separate Quickshell config, and the lock screen shows the current game. Both are personal and optional. Without them, the full-screen cover still hides the bar, and F7 on another lock screen opens game mode without waiting, behind the lock.

## Limits
- A work app that uses X11 and opens a window during a game may be taken for part of the game.
- Only tested with one monitor, one laptop and an Xbox-style controller.
- Deals are written for prices in rupees; `country` in `~/.config/arcade/deals.json` changes the store, but the ₹ sign stays.
- "Should run well" is a rule of thumb from Steam Deck ratings and minimum requirements, not a promise.
- Steam's local files don't say who owns an uninstalled game, so family-shared ones are marked only once installed.
- Steam must be signed in for installs and store pages, and its windows look like Steam.
- The sandbox is a container, not a virtual machine: games can still reach audio, the GPU, input devices and system files. Kernel anti-cheat games will not run.
