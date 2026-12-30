# Arcade UI

The full-screen game screen for Arcade. The game you played last fills the room; its colours light everything else.

## Controls
| | Xbox-style | DualSense | Keyboard |
|---|---|---|---|
| Move | stick, d-pad | stick, d-pad | arrows |
| Play | A | Cross | Enter, Space |
| Back, or back to work | B | Circle | Esc, Backspace |
| Library | Y | Triangle | L |
| Next, previous room | RB, LB | R1, L1 | Tab, Shift+Tab |
| Search | X | Square | / |
| Options | Menu | Options | O |

The mouse works everywhere too. Hints follow whatever you used last. Controllers can be plugged in at any time and are ignored while a game runs or the session is locked.

## What it shows
- The row holds four games: the ones played in the last 60 days, newest first, then ones you haven't touched for longest. Everything else is in Library. A game that is downloading sits second in the row with its progress, and stays there, ready to play, when it finishes.
- Library has four rooms. **Installed** is every game here. **Not installed** starts with a few you would probably like, and "Browse all" opens the full list with search. **Deals** has single games, sets and a waiting list; ended offers disappear. Prices use the `currency` in `deals.json`. **Screenshots** has the ones Steam took, newest first and grouped by game.
- Install shows the size, free space and whether the game should run. A download's progress shows on its game in Library and on the home row.
- A screenshot can be copied, shown in its folder, used as the background or moved to the system trash. `../bin/arcade-shots` does this; it never edits Steam's own list, so a deleted one can stay listed in Steam.
- The background follows the selected game. A game whose art hasn't arrived gets a drawn scene in its cover's colours. Options can fix one wallpaper instead: art from your games, or a picture from your Pictures folder or a folder directly inside it (newest 100).
- Options has the background, music, sounds, sound style (Felt, Wood or Cushion), mute, reduced motion, "Finished", which moves a game to the end, and "Uninstall", which shows the size and asks first.
- Settings are kept in `~/.config/arcade/ui.json` and `finished.json`.

## Game art
`art.py` runs when the screen opens and fetches what is missing into `~/.local/share/arcade/art`. Order: your own file, Steam's servers, Steam's local cache, then SteamGridDB if `STEAMGRIDDB_KEY` is in `~/.config/arcade/env`. Games with no art get a drawn dusk scene coloured from their name.

- Own art: put `hero`, `logo` or `cover` (`.png` or `.jpg`) in `~/.config/arcade/art/<game id>/`
- Background art for games that aren't installed is fetched once, when you first stop on one
- Wrong match: `~/.config/arcade/art.json`, for example `{"gta-vice-city": 12110}` with the Steam app id
- `python3 art.py --force` fetches everything again

Game art belongs to its publishers. It is downloaded to your computer and is not part of this folder.

## Needs
Quickshell, Qt Multimedia, `jq`, `python3`. Pillow is optional: without it, colours come from the name and logos aren't trimmed.

## Connecting it
It connects to the socket in `$ARCADE_SOCK`; the messages are described in `../README.md`. `Service.qml` is the only file that reads them.

`ARCADE_PREVIEW=1 qs -p .` opens it in a normal window with no service. `ARCADE_DATA` and `ARCADE_CONF` point it at other folders.

## Files
| File | Job |
|---|---|
| `shell.qml`, `Stage.qml`, `Preview.qml` | Full-screen panel, scaling, test window |
| `Console.qml` | Home, starting screen and all actions |
| `Reel.qml`, `Shelf.qml`, `Library.qml` | Home row, cover grid, the four rooms |
| `Heading.qml`, `Gallery.qml` | Room title, grid of wide pictures |
| `Shots.qml` | Screenshots and wallpaper pictures |
| `Ledger.qml`, `Letters.qml`, `Sheet.qml` | Long lists, on-screen keys, side sheet |
| `Store.qml` | Uninstalled games, installs, uninstalls and deals |
| `Glide.qml` | The spring behind all movement |
| `Hero.qml`, `Scene.qml`, `Logo.qml`, `Tile.qml` | Art, drawn fallback, logo, covers |
| `Hint.qml`, `Glyph.qml` | Button hints |
| `Service.qml`, `Games.qml`, `Settings.qml`, `Theme.qml`, `Sound.qml` | State, library, settings, look, audio |
| `Pad.qml`, `pad.py` | Controllers |

## Movement
Every moving value is a `Glide`: set `aim` and `value` follows it, keeping its speed when `aim` changes midway, so quick presses blend into one movement. `pull` is how eager it is, `damp` below 1 lets it overshoot slightly. It draws nothing once settled, and jumps straight there with reduced motion on.

`ARCADE_PREVIEW=1` adds `drive` and `times` over IPC to replay presses and read frame times.

## Lock screen
While the socket says `waiting`, the screen sits ready behind the lock without music, keys or controllers. `Service.qml` writes the current game's name, art and colour to `$XDG_RUNTIME_DIR/arcade-lock.json` so that a lock screen can show the same picture. That file only describes a look; nothing in it can unlock anything.

## Licences
- Music and sounds were synthesised for this project by `sound/make.py` (needs numpy and ffmpeg); run it to rebuild them. No samples were used.
- Red Hat Display: SIL Open Font License, `font/OFL.txt`.
