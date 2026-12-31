# Guide

To install Otium, see the [README](../README.md).

## Use
- **F7** enters and leaves. A running game stays alive when you leave, and F7 returns to it.
- Home shows what you play, and anything that is downloading. Steam steps aside by itself once a download starts.
- **Library** has four rooms: Installed, Not installed, Deals and Screenshots. Controls are in [ui/README.md](../ui/README.md).
- Options has Uninstall for the selected game. Steam asks you to confirm; games set up by `otium-setup` go to the trash and keep their saves. Running or downloading games, and folders Otium did not make, are refused.
- Install hands the game to Steam, and Deals open the game's Steam page. Close Steam's window, or press F7 twice, to come back.
- While a game starts, **S** brings the Steam window here, for dialogs that need an answer.
- `otium-setup "<archive or request>"` sets up a downloaded game. New archives in Downloads also raise a "Set up" pop-up.
- `~/.config/otium/names.json` corrects a name: `{"steam-367520": "Hollow Knight"}`. `~/.config/otium/env` can hold `STEAMGRIDDB_KEY=...` for covers of non-Steam games.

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

## Settings for your machine
`~/.config/otium/machine.json`, only needed when something is detected wrongly:

    {"steam": "~/games/Steam", "ram_gb": 16, "gpu": 3, "proton": "~/.local/share/Steam/compatibilitytools.d/GE-Proton10-1"}

`gpu` is 1 for old built-in graphics, 2 for newer ones such as Iris Xe or Radeon 680M, 3 for a GTX 1060 and similar, 4 for RTX and RX 5000 or newer. With an unknown card, games say "Might run" rather than "Too heavy".

`~/.config/otium/hook` is an optional program for your own bar or desktop. It is called with `enter`, `leave` or `queue` (F7 pressed on the lock screen) and has 4 seconds.

## Lock screen
F7 does nothing while the screen is locked. To let F7 on the lock screen open game mode after you unlock, add `allow-when-locked=true` after `F7` in `~/.config/niri/cfg/otium.kdl`. Pressing it again cancels.

Game mode never opens behind the lock. niri itself reports the lock to logind (`LockedHint`), so this covers lockers that use the standard session-lock protocol, such as swaylock and hyprlock, though neither has been tried yet. It needs niri to run in a logind session, as `niri-session` and login managers do. A locker that only draws a full-screen window is not covered. One that holds a `flock` on `$XDG_RUNTIME_DIR/nothing-lock.lock` counts as locked too.

![Lock screen showing the current game](lock.webp)

This lock screen is the author's own locker, which reads the current game's artwork from Otium. It is not part of this repository.

## Moving things
Run `setup/install` again after moving the Otium folder, or after changing your Downloads folder or Steam libraries. To use another key than F7, change it in `~/.config/niri/cfg/otium.kdl`.

## Limits
- A work app that uses X11 and opens a window during a game may be taken for part of the game.
- Only tested with an Xbox-style controller.
- For deals outside India, set `country` and `max_total` (in your currency) in `~/.config/otium/deals.json`.
- "Runs well" is a rule of thumb from Steam Deck ratings and minimum requirements.
- Steam's local files don't say who owns an uninstalled game, so family-shared ones are marked only once installed.
- Steam must be signed in for installs and store pages.
- The sandbox is a container, not a virtual machine: games can still reach audio, the GPU, input devices and system files.

## Turn off
systemctl --user disable --now otium otium-watch.path

## Uninstall
systemctl --user disable --now otium otium-watch.path otium-deals.timer
    rm ~/.config/systemd/user/otium{.service,-watch.path,-watch.service,-deals.service,-deals.timer} ~/.config/niri/cfg/otium.kdl

1. Remove the two `otium.kdl` lines from niri's `config.kdl`.
2. Delete the Otium folder, `~/.local/share/otium`, `~/.config/otium` and `~/.cache/otium-store`. Games stay where they are.
