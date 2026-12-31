# Otium

Otium, game mode for Linux. Press F7 and your work disappears behind a full-screen game interface. Press it again and everything is where you left it.

[![Home screen with Hollow Knight selected](docs/home.webp)](docs/demo.mp4)

**[Watch the one-minute demo](docs/demo.mp4)**

- Your current game first, the rest of your library one step away
- Install and uninstall Steam games, and watch downloads from the home screen
- Deals within your budget that should run on your computer
- Controller or keyboard, with calm music and sounds

| Library | Deals |
|---|---|
| ![Library, games not installed yet](docs/library.webp) | ![Deals within a budget](docs/deals.webp) |

## Quick start
You need [niri](https://github.com/YaLTeR/niri) 26.04 or newer, on a distro with systemd. Other desktops don't work yet. Tested on CachyOS only.

1. Install what it needs. On Arch-based distros:

       sudo pacman -S --needed niri quickshell qt6-multimedia python jq socat glib2

2. Get Otium. No root needed from here:

       git clone https://github.com/life2harsh/otium ~/otium
       cd ~/otium
       setup/install

3. Add the two lines it prints to niri's config, and run the command it prints.
4. Load your Steam library:

       bin/otium-sync; bin/otium-owned && bin/otium-deals

5. Press **F7**.

## More
- [Guide](docs/GUIDE.md): controls, settings, lock screen, limits, uninstall
- [Development](docs/DEVELOPMENT.md): how it works and how to change it

Say it "oh-tee-um". It is Latin for leisure, time away from work.

## Licence
GPL-3.0, see [LICENSE](LICENSE). The Red Hat Display font is under the [SIL Open Font License](ui/font/OFL.txt). Game artwork belongs to its respective owners.
