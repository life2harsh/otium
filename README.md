# Otium

Otium, game mode for Linux.

Press F7 and a full-screen game interface covers the desktop. Press it again and your work is where you left it, still running.

[![Home screen with Hollow Knight selected](docs/home.webp)](docs/demo.mp4)

[Watch the one-minute demo](docs/demo.mp4), with sound.

Say it "oh-tee-um". It is Latin for leisure, time away from work.

| Library | Deals |
|---|---|
| ![Library, games not installed yet](docs/library.webp) | ![Deals within a budget](docs/deals.webp) |

![Lock screen showing the current game](docs/lock.webp)

The lock screen above is the author's own locker, which reads the current game's artwork from Otium. It is not part of this repository.

## What is supported
- **Works:** [niri](https://github.com/YaLTeR/niri) 26.04 or newer with Quickshell, on any distro with systemd user services.
- **Not yet:** other desktops and window managers, more than one monitor, distros without `/usr` (NixOS, Guix), kernel anti-cheat games.
- **Tested on:** CachyOS only, on one laptop with Intel Iris Xe and one 1080p screen. Flatpak and Snap Steam, and other graphics cards, are handled in the code but have not been tried on real machines.

## What it needs
| For | Packages |
|---|---|
| Game mode | niri, Quickshell (`qs`), Qt 6 Multimedia, Python 3.10+, `jq`, `socat`, `gdbus` (glib2) |
| Steam games, installs, deals | Steam, native, Flatpak or Snap. Without it, other games still show |
| "Runs well" labels | `lspci` (pciutils) |
| Colours from game art | Pillow, optional |
| Do Not Disturb during games | noctalia, optional |
| Setting up downloaded games | `umu-launcher` and Proton installed system-wide, gamescope, bubblewrap 0.11+, bsdtar, MangoHud, `notify-send`, zenity, Claude Code |

## Install
Nothing here needs root. Put this folder where it should stay, then run:

    setup/install
    bin/otium-sync; bin/otium-owned && bin/otium-deals

`setup/install` writes the systemd units and `~/.config/niri/cfg/otium.kdl`, then prints the two lines to add to niri's config and the command that turns game mode on. Run it again after moving the folder, or after changing your Downloads folder or Steam libraries.

Press F7. To use another key, change it in `~/.config/niri/cfg/otium.kdl`.

## Use
- **F7** enters and leaves. A running game stays alive when you leave, and F7 returns to it.
- Home shows what you play, and anything that is downloading. Steam steps aside by itself once a download starts.
- **Library** has four rooms: Installed, Not installed, Deals and Screenshots. Controls are in `ui/README.md`.
- Options has Uninstall for the selected game. Steam asks you to confirm; games set up by `otium-setup` go to the trash and keep their saves. Running or downloading games, and folders Otium did not make, are refused.
- Install hands the game to Steam, and Deals open the game's Steam page. Close Steam's window, or press F7 twice, to come back.
- While a game starts, **S** brings the Steam window here, for dialogs that need an answer.
- `otium-setup "<archive or request>"` sets up a downloaded game. New archives in Downloads also raise a "Set up" pop-up.
- `~/.config/otium/names.json` corrects a name: `{"steam-367520": "Hollow Knight"}`. `~/.config/otium/env` can hold `STEAMGRIDDB_KEY=...` for covers of non-Steam games.

## Settings for your machine
`~/.config/otium/machine.json`, only needed when something is detected wrongly:

    {"steam": "~/games/Steam", "ram_gb": 16, "gpu": 3, "proton": "~/.local/share/Steam/compatibilitytools.d/GE-Proton10-1"}

`gpu` is 1 for old built-in graphics, 2 for newer ones such as Iris Xe or Radeon 680M, 3 for a GTX 1060 and similar, 4 for RTX and RX 5000 or newer. With an unknown card, games say "Might run" rather than "Too heavy".

`~/.config/otium/hook` is an optional program for your own bar or desktop. It is called with `enter`, `leave` or `queue` (F7 pressed on the lock screen) and has 4 seconds.

## Lock screen
F7 does nothing while the screen is locked. To let F7 on the lock screen open game mode after you unlock, add `allow-when-locked=true` after `F7` in `~/.config/niri/cfg/otium.kdl`. Pressing it again cancels.

Game mode never opens behind the lock. niri itself reports the lock to logind (`LockedHint`), so this covers lockers that use the standard session-lock protocol, such as swaylock and hyprlock, though neither has been tried yet. It needs niri to run in a logind session, as `niri-session` and login managers do. A locker that only draws a full-screen window is not covered. One that holds a `flock` on `$XDG_RUNTIME_DIR/nothing-lock.lock` counts as locked too.

## How it works
| Part | Job |
|---|---|
| `bin/otium-mode` | Service `otium`. Runs the UI, follows niri, keeps games on workspace `otium` and work on its own workspaces |
| `bin/otium-toggle` | What F7 runs; restarts the service if it is down |
| `bin/otium-launch <id>` | Starts a game and logs the session |
| `bin/otium-sync` | Steam library and covers into `~/.local/share/otium/games.d` |
| `bin/otium-watch` | Notices new games, run by `otium-watch.path`. `--init` marks today's downloads as seen, `--unit` prints the path unit |
| `bin/otium-owned`, `otium-install`, `otium-deals` | Uninstalled games, installs and deals; see `store/README.md` |
| `bin/otium-remove` | Uninstalls a game: Steam games through Steam, others to the trash |
| `bin/otium-shots` | Lists Steam screenshots; copies, shows or trashes one |
| `bin/otium-setup`, `setup/otium-step` | Setup agent and the only actions it has. Its instructions: `setup/RECIPE.md`, `setup/LESSONS.md` |
| `bin/otium-sandbox` | Hides the home folder, session bus and network from games it sets up |

While the mode is on, temporary niri rules live in `$XDG_RUNTIME_DIR/otium.kdl`: window shortcuts, the hot corner and window self-activation are off. Leaving, or a crash, removes them and brings back the bar and notifications. `otium-mode --restore` does that by hand.

## Changing the UI
Edit `ui`, then `systemctl --user restart otium`. The UI is a Quickshell config that connects to the socket in `$OTIUM_SOCK`.

It sends one line each (`play`, `steam` and `store` are refused while locked): `screen` (once, on connect), `play <id>`, `steam`, `store <appid>` (open that Steam page here), `toggle`.

It receives one JSON object per line:
- `up`: show the full-screen cover
- `front`: true means the Overlay layer with keyboard focus; false means the Bottom layer, behind a game or dialog
- `output`: the monitor in use
- `waiting`: true while F7 is queued behind the lock screen; take no input and stay silent
- `starting`: name of the game being started, or empty
- `game`: the launch state below

## Launch state
`$XDG_RUNTIME_DIR/otium-game.json`, replaced atomically on each change:

    {"state": "starting", "id": "steam-367520", "name": "Hollow Knight", "reason": "", "queued": false, "locked": false}

`state` is `idle`, `starting`, `running`, `exited` or `failed`. `reason` is set only for `failed`. `exited` and `failed` stay until the next launch.

`queued` is true from F7 on the lock screen until the unlock, or until a second F7 cancels it. The cover is already up behind the lock by then, so unlocking opens straight into game mode. F7 on the lock screen while game mode is on does the reverse.

`locked` is true while the screen is locked, updated as it happens. Ignore controllers then.

## Session log
`~/.local/share/otium/sessions.jsonl`, one line per session of a minute or more, kept on your computer. FPS comes from MangoHud, so it is null for Steam games unless `MANGOHUD=1 %command%` is in their launch options.

## Turn off
    systemctl --user disable --now otium otium-watch.path

## Uninstall
    systemctl --user disable --now otium otium-watch.path otium-deals.timer
    rm ~/.config/systemd/user/otium{.service,-watch.path,-watch.service,-deals.service,-deals.timer} ~/.config/niri/cfg/otium.kdl

1. Remove the two `otium.kdl` lines from niri's `config.kdl`.
2. Delete this folder, `~/.local/share/otium`, `~/.config/otium` and `~/.cache/otium-store`. Games stay where they are.

## Limits
- A work app that uses X11 and opens a window during a game may be taken for part of the game.
- Only tested with an Xbox-style controller.
- For deals outside India, set `country` and `max_total` (in your currency) in `~/.config/otium/deals.json`.
- "Runs well" is a rule of thumb from Steam Deck ratings and minimum requirements.
- Steam's local files don't say who owns an uninstalled game, so family-shared ones are marked only once installed.
- Steam must be signed in for installs and store pages.
- The sandbox is a container, not a virtual machine: games can still reach audio, the GPU, input devices and system files.

## Licence
Otium is free software under the GNU General Public License, version 3. See `LICENSE`. The Red Hat Display font is under the SIL Open Font License, see `ui/font/OFL.txt`. The music and sounds are generated by `ui/sound/make.py`.

Game artwork belongs to its respective owners.
