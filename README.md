# Arcade

F7 game mode: a full-screen game interface that covers the desktop until F7 is pressed again. Work windows keep running, out of sight.

## Use
- **F7** enters, F7 or Esc leaves. A running game stays alive when you leave, and F7 returns to it.
- On the lock screen, F7 waits for the unlock and then enters. F7 again cancels.
- While a game starts, **S** brings the Steam window here, for dialogs that need an answer.
- `arcade-setup "<archive or request>"` sets up a downloaded game. New archives in Downloads also raise a "Set up" popup; nothing is unpacked before a yes.
- `~/.config/arcade/names.json` corrects a name: `{"steam-367520": "Hollow Knight"}`. `~/.config/arcade/env` can hold `STEAMGRIDDB_KEY=...` for covers of non-Steam games.

## How it works
| Part | Job |
|---|---|
| `bin/arcade-mode` | Service `arcade`. Runs the UI, follows niri, keeps games on workspace `arcade` and work on its own workspaces |
| `bin/arcade-toggle` | What F7 runs; restarts the service if it is down |
| `bin/arcade-launch <id>` | Starts a game and logs the session |
| `bin/arcade-sync` | Steam library and covers into `~/.local/share/arcade/games.d` |
| `bin/arcade-watch` | Notices new games, run by `arcade-watch.path` |
| `bin/arcade-setup`, `setup/arcade-step` | Setup agent and the only actions it has. Its instructions: `setup/RECIPE.md`, `setup/LESSONS.md` |
| `bin/arcade-sandbox` | Hides the home folder, session bus and network from games it sets up |

While the mode is on, temporary niri rules live in `$XDG_RUNTIME_DIR/arcade.kdl`: window shortcuts, the hot corner and window self-activation are off. Leaving, or a crash, removes them and brings back the bar and notifications. `arcade-mode --restore` does that by hand.

## Changing the UI
`UI = ROOT / "ui"` near the top of `bin/arcade-mode` picks the folder (`screen` is the old, plain fallback); then `systemctl --user restart arcade`. The UI is a Quickshell config that connects to the socket in `$ARCADE_SOCK`.

It sends one line each: `screen` (once, on connect), `play <id>`, `steam`, `toggle`.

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
1. Turn it off, then delete `arcade.service`, `arcade-watch.path` and `arcade-watch.service` from `~/.config/systemd/user`.
2. In `~/.config/niri/config.kdl` remove the two lines that include `arcade.kdl`; delete `~/.config/niri/cfg/arcade.kdl`.
3. In `~/.config/quickshell/nothing-ring` remove the `island` IpcHandler and the `away` property, or restore the `.bak-arcade` files if nothing else changed since.
4. Delete `~/arcade`, `~/.local/share/arcade`, `~/.config/arcade`. Games set up here stay in `~/Games`.

## Limits
- A work app that uses X11 and opens a window during a game may be taken for part of the game.
- Only tested with one monitor.
- The sandbox is a container, not a virtual machine: games can still reach audio, the GPU, input devices and system files. Kernel anti-cheat games will not run.
