<div align="center">

<img src="assets/atolon.svg" width="96" alt="">

# Atolon

**A modular, customizable desktop shell for KDE Plasma 6, built with <a href="https://quickshell.org">Quickshell</a>.**

[![Latest version](https://img.shields.io/github/v/release/Agustinm28/Atolon?style=flat-square&label=version&color=2c9c97)](https://github.com/Agustinm28/Atolon/releases/latest)
[![KDE Plasma 6](https://img.shields.io/badge/KDE_Plasma-6-1d99f3?style=flat-square&logo=kde&logoColor=white)](https://kde.org/plasma-desktop/)
[![Wayland](https://img.shields.io/badge/Wayland-only-8a4fd6?style=flat-square&logo=wayland&logoColor=white)](https://wayland.freedesktop.org)
[![GPL-3.0](https://img.shields.io/badge/license-GPL--3.0-c67d5a?style=flat-square)](LICENSE)

**English** · [Español](README.es.md)

<img src="docs/images/atolon.webp" width="100%" alt="Atolon theme with the app menu open">

</div>

Atolon replaces the Plasma panel, the app menu and the notifications, and leaves windows, wallpaper and desktop widgets to Plasma. You can try it next to your current panel, and go back with one command.

**Status:** in development, used daily by its author on CachyOS, which is based on Arch. It has not been tested on other distributions.

## Themes

Three to start from, each with its own interface and accent colors to choose. **Atolon**, the one above, is deep blue and water.

<div align="center">

### Glass

Translucent, with the background blurred behind it.

<img src="docs/images/glass.webp" width="100%" alt="Glass theme with the quick settings open">

### Sand

Light, in sand and terracotta tones.

<img src="docs/images/sand.webp" width="100%" alt="Sand theme with the settings window">

</div>

## A closer look

<table>
<tr>
<td width="50%" align="center"><img src="docs/images/layouts.webp" alt="Window layouts"><br><b>Window layouts</b><br>Meta+Z and pick a zone</td>
<td width="50%" align="center"><img src="docs/images/notifications.webp" alt="Notifications and calendar"><br><b>Notifications and calendar</b><br>Side by side or stacked, behind the clock</td>
</tr>
<tr>
<td width="50%" align="center"><img src="docs/images/islands.webp" alt="Your taskbar"><br><b>Your taskbar</b><br>Pill, islands or full width, on any edge</td>
<td width="50%" align="center"><img src="docs/images/lock.webp" alt="Lock screen"><br><b>Lock screen</b><br>And a login screen to match, both optional</td>
</tr>
</table>

<sub>The style of apps and windows in the screenshots uses <a href="https://github.com/paulmcauley/klassy">Klassy</a> and <a href="https://github.com/Bali10050/Darkly">Darkly</a>, which are optional.</sub>

## Features

**Taskbar**

- **Windows and apps:** pinned apps, live previews with media controls, unread counters, progress and a slim button to show the desktop.
- **Tray and clock:** tray icons in a drawer, or always visible.
- **Clipboard:** history with search and pinned items, with Meta+V.

**App menu**

- **Folders:** drag one app onto another to create one.
- **Search:** apps, settings and files, plus calculations and unit conversions.

**System**

- **Quick settings:** Wi-Fi, Bluetooth, airplane mode, night light, do not disturb, power mode, brightness, volume and media.
- **Settings window:** also handles sound, displays, network, Bluetooth and power.
- **Lock and login screens:** optional. Plasma and SDDM still check the password.

**Appearance**

- **Wallpapers:** twelve made for Atolon, light and dark, including one with pure black for OLED screens.
- **Colors from your wallpaper:** the interface and the accent can follow it.
- **Your own themes:** a theme is a small JSON file.
- **Share your design:** save your look to a file, or use the one from someone else.
- **Apps and windows:** they can follow the colors, font and icons of Atolon.
- **Languages:** English, Spanish, German, French, Italian, Brazilian Portuguese and Russian. [Add or improve one](CONTRIBUTING.md#translating).

## Requirements

- Quickshell 0.3 or later, built for the installed version of Qt
- Plasma 6 on Wayland (KWin, `libtaskmanager`, Kirigami and PowerDevil)
- NetworkManager, Python 3 and libnotify
- The Inter and Material Symbols Rounded fonts
- Optional: BlueZ (Bluetooth), power-profiles-daemon (power modes), SDDM (login screen) and ffmpeg (smaller copies of video wallpapers). Whatever is missing is not shown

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

Versions are numbered `year.month.day.N`, and N starts over every day: `2027.01.15.2` is the second one of January 15, 2027. The first three had the day before the month.

### Removing

```sh
./install.sh --uninstall
```

It brings the Plasma panels back and keeps your settings in `~/.config/atolon`.

## Is it safe to try?

- **What it changes when it opens:** the style of apps and windows. It saves what you had, and each part has its own switch in Settings → System look. Also the window that asks for the administrator password, which goes back to the Plasma one when Atolon closes.
- **What it does not change until you ask:** the Plasma panel, the lock screen and the login screen.
- **How to go back:** `atolon restore` brings your panels back, even if the taskbar does not open. Before replacing them, it copies the Plasma configuration to `~/.config/atolon/backup/`.
- **Permissions:** only the login screen, because SDDM runs outside your account, and the buttons that install system packages ask for the administrator password. When an app asks for administrator permission, Atolon shows its own window instead of the Plasma one: the system still checks the password, and Atolon does not store it. You can turn it off in Settings → Lock and login.
- **What it connects to:** GitHub, once a day, to look for new versions; you can turn that off. Plasma downloads exchange rates when you convert currencies, and the cover art of the music comes from wherever the player says. It collects no data.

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

Problems, ideas, translations and code are welcome: [CONTRIBUTING.md](CONTRIBUTING.md) explains how.

To publish a version, `packaging/release.py` works out the number and adds the notes to `releases.json`. When that change reaches `main`, GitHub Actions checks it, creates the tag and publishes the release.

## Thanks

- [Quickshell](https://quickshell.org), which Atolon is built with.
- [KDE](https://kde.org), for Plasma and the services Atolon relies on.
- [Inter](https://rsms.me/inter/) and [Material Symbols](https://github.com/google/material-design-icons), the font and the symbols.

## License

[GPL-3.0](LICENSE). Material Symbols is under Apache 2.0.
