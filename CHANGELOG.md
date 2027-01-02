#### [Unreleased] ####

# What’s Changed

# Changelog

### Fixes

### New

##### Improvements

#### [2027.01.02.1] ####

# What’s Changed

This update can **install what the system look and the login screen need** with a button, replaces the **Plasma volume indicator** with Atolon's, and removes the **border around windows** when hovering their buttons.

# Changelog

### Fixes

- The volume keys no longer show the Plasma indicator together with the Atolon one. Turning off the Atolon indicator in Settings → Sound, going back to the Plasma panels or uninstalling brings it back.
- With Klassy, hovering the window buttons no longer draws a colored border around the whole window.

### New

- Rounded corners, title bars and transparency for apps and windows can be set up from Settings → System look. An Install button gets Klassy and Darkly, which draw them, from the packages each project recommends, and starts using them. Turning off Atolon's style or uninstalling brings back the ones you had.
- The Atolon login screen can now be set up on systems that use another one, such as Plasma Login Manager, which does not support themes. A button in Settings → Lock and login installs SDDM and uses it from the next restart. Turning it off or uninstalling brings back the login screen you had.

#### [2027.01.01.1] ####

# What’s Changed

This update shows devices with **several batteries**, such as earbuds with their case, as a single one, hides the ones that **don't report a real level**, and keeps **more detail in resized live wallpapers**.

# Changelog

### Fixes

- Devices that are off or put away no longer show a made-up 50% battery: they appear once they report their level.

##### Improvements

- Devices that report more than one battery, such as earbuds with their case, now appear as a single one with all their levels together.
- Videos resized for the live wallpapers keep more detail when they are converted with an AMD or Intel graphics card. The ones you already have are converted again the next time you choose a wallpaper or a resolution.

#### [2026.12.30.2] ####

# What’s Changed

This update adds Atolon's own **window for administrator permissions**, lets you **drag files onto the taskbar icons**, makes the **taskbar buttons respond up to the edge of the screen**, and **keeps your Plasma colors** on new installs.

# Changelog

### Fixes

- The show desktop button now minimizes every window, and pressing it again brings them back. Opening an app in between no longer brings back all the others.

### New

- Atolon now shows its own window when an app needs administrator permission, instead of the Plasma one, with a sound. The system still checks the password, and the Plasma window comes back if Atolon closes. It can be turned off in Settings → Lock and login.
- Files can be dragged from other apps onto the taskbar icons. Waiting over an icon brings its window to the front, or shows the previews if there are several, and dropping the file opens it with that app. The hidden taskbar appears when the file reaches the edge.

##### Improvements

- The taskbar buttons now respond all the way to the edge of the screen, and in the gaps between them, so you can click them without aiming. They look the same.
- New installs start with the accent and interface colors you already had in Plasma, and with a light or dark theme to match. In Settings → Appearance, anyone can choose the Plasma colors.
- The calendar and the notifications are now separate panels. Settings → Menu and panels can put them side by side, or join both in one panel with a line between them.
- The searches of the start menu and the clipboard have a button to clear them.
- The live wallpapers can be searched and sorted by name, newest, size or type. A button reads them again after downloading a new one, without reopening the settings.

#### [2026.12.30.1] ####

# What’s Changed

This update adds experimental **live wallpapers**, a **batteries module** for the taskbar and a **search in the settings**, and lets you **drag the taskbar modules** and store some of them in the tray.

# Changelog

### Fixes

- Fixed the lock screen seeming to ignore the keyboard with more than one monitor: any key now shows the password field on all of them. The space bar that wakes it is no longer typed into the password.
- Fixed the login screen sending the keyboard to a different monitor from the one showing the password field.
- Fixed the output of some apps not changing from Settings → Sound. If an app doesn't allow it, it now says so.
- Fixed menu separators and disabled buttons being highlighted on hover.

### New

- **Live wallpapers** (experimental), from Settings → System look: choose videos, scenes and web wallpapers from Wallpaper Engine, with all their options and separate settings for each screen. They need the Wallpaper Engine plugin for KDE, which can be installed from there. Lowering the resolution of videos also needs ffmpeg.
- **Batteries module** for the taskbar: shows the battery level of your connected devices, such as mice and headphones. It can be a single icon or show every level on the taskbar. It comes hidden; turn it on in Settings → Modules.
- **Search in the settings**: finds pages and single options, takes you to them and marks them for a moment. Ctrl+F goes to it.

##### Improvements

- An app asking for attention, for example to request a permission, is now clearly marked on the taskbar. Settings → Taskbar can stop it from keeping the taskbar in view.
- The clipboard, batteries and keyboard language modules can go inside the tray drawer: drag them in and out from the taskbar, or use Settings → Modules.
- The right-click menu of the taskbar has a single Settings entry, which opens the Atolon settings.
- The taskbar modules can be dragged to reorder them, move them to another section or hide them. The arrows are still there.
- The System tab of the wallpapers shows three rows, like the Atolon one.
- The lists of options in the settings open as a floating menu that can be used with the keyboard, with more space between options.
- The pointer changes to the text one over the text fields of the settings, the menu and the clipboard.

#### [2026.12.29.2] ####

# What’s Changed

This update adds **media controls to the window previews** and fixes the **line around the edge-to-edge taskbar**.

# Changelog

### Fixes

- Fixed the wallpaper showing through a thin line around the taskbar when it goes from edge to edge. Only the side facing the desktop has a line now.

### New

- **Media controls in the window previews**: play, pause and change track from the preview of the app that is playing, such as Spotify or a browser.

#### [2026.12.29.1] ####

# What’s Changed

This update keeps the **taskbar icons in their place** on every monitor, adds a **keyboard language** button, brings **twelve wallpapers** made for Atolon and can take its **colors from your wallpaper**.

# Changelog

### Fixes

- Fixed the taskbar icons changing place: each monitor kept its own order and overwrote the one from the others.
- Fixed the order of apps that are not pinned being lost when the taskbar restarted.
- Fixed icons being moved by accident when clicking with a small movement.
- Fixed an app jumping to the end of the pinned ones when pinning it.

### New

- **Keyboard language**: an optional taskbar module that shows the current language. Click it to pick another one, or use the mouse wheel. Turn it on in Settings → Modules.
- **Wallpapers**: twelve made for Atolon, in 4K, in their own tab in Settings → System look. One of them has a pure black background for OLED screens.
- **Colors from the wallpaper**: the interface color and the accent color can follow your wallpaper and change with it. Off by default, in Settings → Appearance.

#### [2026.12.28.4] ####

# What’s Changed

This update adds a **welcome window** for the first time you open Atolon, **designs you can share** and an easier way to **report problems**.

# Changelog

### New

- **Welcome window**: choose the theme, language and taskbar the first time.
- **Shareable designs**: save yours to a file, or use someone else's.
- **Report a problem**: a button in Updates, with the versions already filled in.

##### Improvements

- Versions are now numbered year.month.day.N.

#### [2026.28.12.3] ####

# What’s Changed

Atolon now speaks **five more languages**, and the taskbar has a slim button to **show the desktop**.

# Changelog

### Fixes

- Fixed the taskbar hiding when showing the desktop.

### New

- Added German, French, Italian, Brazilian Portuguese and Russian.
- **Show desktop**: a line at the end of the taskbar. It can be turned off in the settings.

#### [2026.28.12.2] ####

# What’s Changed

This update improves the **login screen** and what happens when a **system service is missing**.

# Changelog

### New

- The wallpaper can replace Plasma's loading screen when logging in.

##### Improvements

- Sleep, restart and shut down ask for confirmation on the login screen.
- The installer and the terminal messages use the language of the system.
- Power modes are hidden when the service that applies them is missing.

#### [2026.28.12.1] ####

# What’s Changed

First numbered version of Atolon.

# Changelog

### New

- Updates from the settings.
