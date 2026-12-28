# Atolon

**English** · [Español](README.es.md)

A modular, customizable desktop shell for Linux, built with [Quickshell](https://quickshell.org). It runs on KDE Plasma 6 on Wayland: it replaces the panel, the app menu and the notifications, and leaves windows, wallpaper and desktop widgets to Plasma.

![Atolon with the menu open](docs/images/menu.webp)

| | | |
|---|---|---|
| ![Settings](docs/images/conf.webp) | ![Window layouts](docs/images/tiles.webp) | ![Lock screen](docs/images/lock.webp) |
| Settings | Window layouts | Lock screen |

**Status:** in development, used daily by its author on CachyOS, which is based on Arch. It has not been tested on other distributions.

## What it includes

- **Taskbar** as a pill, islands or full width, on any edge: open windows with live previews, pinned apps, unread counters and progress, tray and clock.
- **App menu** with folders and search for apps, settings and files, plus calculations and unit conversions.
- **Quick settings:** Wi-Fi, Bluetooth, airplane mode, night light, do not disturb, power mode, brightness, volume and media.
- **Notifications, calendar and clipboard history.**
- **Window layouts** with Meta+Z.
- **Lock and login screens** in the same style, both optional. Plasma and SDDM still check the password.
- **Settings window** that also handles sound, displays, network, Bluetooth and power.
- **Three themes** (Atolon, Glass and Sand) with their own interface and accent colors, which can be carried over to apps and windows.
- **In English and Spanish.**

## Requirements

- Quickshell 0.3 or later, built for the installed version of Qt
- Plasma 6 on Wayland (KWin, `libtaskmanager`, Kirigami and PowerDevil)
- NetworkManager, Python 3 and libnotify
- The Inter and Material Symbols Rounded fonts
- Optional: BlueZ (Bluetooth), power-profiles-daemon (power modes) and SDDM (login screen). Whatever is missing is not shown

## Installation

```sh
git clone https://github.com/Agustinm28/Atolon.git
cd Atolon
./install.sh
```

It checks the dependencies and, if any is missing, shows the command to install it. It copies Atolon to `~/.local/share/atolon` and adds the `atolon` command, without administrator permissions. The Plasma panel does not change until you ask for it.

> **The first time it opens**, Atolon applies its style to apps and windows: colors, borders, font and icons. It saves what you had first, and you can turn it off in Settings → System look.

```sh
atolon            # try it next to the Plasma panel
atolon replace    # replace the Plasma panel
atolon restore    # go back to Plasma
```

If `atolon` is not found, use `~/.local/bin/atolon` or add that folder to your `PATH`.

On Arch you can also build a package with `makepkg -si` inside `packaging/arch`. Run `atolon restore` before removing it with pacman.

### Updating

Settings → Updates shows the installed version and what is new, and looks for new versions on GitHub once a day; you can turn that off. Nothing is installed until you press **Update**. The previous version is kept, and comes back on its own if the new one does not start.

Versions are numbered `year.day.month.N`, and N starts over every day: `2026.28.12.2` is the second one of December 28, 2026.

### Removing

```sh
./install.sh --uninstall
```

It brings the Plasma panels back and keeps your settings in `~/.config/atolon`.

## Replacing the Plasma panel

`atolon replace`, or Settings → Startup and Plasma, saves and removes the Plasma panels, starts Atolon with the session and gives it the Meta, Meta+V and Meta+Z keys, notifications and clipboard history.

- If Atolon cannot start, the Plasma panels are left alone.
- The Plasma configuration is copied to `~/.config/atolon/backup/` before each replacement.
- Other panel widgets, such as the weather or KDE Connect, have no equivalent in Atolon.
- `atolon restore` works from a terminal even if the taskbar does not open.

## Configuration

Open it with the gear in the menu, by right-clicking an empty part of the taskbar, or with `atolon settings`. Changes apply right away and are saved in `~/.config/atolon/config.json`, which can also be edited by hand.

Some options can be changed from the terminal:

```sh
atolon mode islands     # pill, islands, full
atolon position top     # bottom, top, left, right
atolon theme glass      # atolon, glass, sand
```

A theme is a JSON file with the values that change from the base in `config/Theme.qml`. To modify one or create your own, use `~/.config/atolon/themes/<name>.json`:

```json
{ "accent": "#ff8a65", "radius": 20 }
```

The [Spanish README](README.es.md) goes into more detail: every configuration key, each panel and the structure of the project.

## Contributing

The code is written in Spanish: comments, and also the interface texts, which are the keys of `i18n/en.json`. To run the repository without installing it, use `bin/atolon`; it reloads when a file changes.

To publish a version, `packaging/release.py` works out the number and adds the notes to `releases.json`. When that change reaches `main`, GitHub Actions checks it, creates the tag and publishes the release.

## License

[GPL-3.0](LICENSE). The symbols come from [Material Symbols](https://github.com/google/material-design-icons) (Apache 2.0).
