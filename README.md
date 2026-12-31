# Otium

Game mode for Linux. Press F7 to open it, F7 again to go back to work.

[![Home screen](docs/home.webp)](docs/demo.mp4)

[Demo video](docs/demo.mp4)


https://github.com/user-attachments/assets/87cb91b2-b212-45fc-b947-246008981bec



| Library | Deals |
|---|---|
| ![Library](docs/library.webp) | ![Deals](docs/deals.webp) |

## Install
Needs [niri](https://github.com/YaLTeR/niri) 26.04 or newer and systemd. Tested on CachyOS only.

    sudo pacman -S --needed niri quickshell qt6-multimedia python jq socat glib2
    git clone https://github.com/life2harsh/otium ~/otium
    cd ~/otium
    setup/install

Do the two things it prints, then load your Steam library:

    bin/otium-sync; bin/otium-owned && bin/otium-deals

Press F7.

## Docs
- [Guide](docs/GUIDE.md): controls, settings, other packages, uninstall
- [Development](docs/DEVELOPMENT.md)

## Licence
[GPL-3.0](LICENSE). Game artwork belongs to its respective owners.
