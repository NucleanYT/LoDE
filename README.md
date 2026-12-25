# LoDE 0.3.7

The Lona Desktop Environment: a black-and-white desktop with a Start menu, a taskbar and rounded windows.
LoDE has its own shell, built with Quickshell. Hyprland draws the windows.

## Install (Arch, EndeavourOS)

    git clone https://github.com/NucleanYT/LoDE
    cd LoDE
    bash install.sh

LoDE needs Hyprland 0.55 or newer. Then log out and pick **LoDE** on the login screen. Your current desktop and its settings stay as they are, so you can switch back the same way.

## Keys

| Keys | What happens |
|---|---|
| Win | Start menu |
| Win + E | Files |
| Win + Enter | Terminal |
| Win + D | Show the desktop, press again to bring windows back |
| Win + Left / Right | Snap to half the screen (while tiling: swap windows) |
| Win + T | Tiling on or off: windows side by side instead of floating |
| Win + V | Float or tile the window in front |
| Win + A | Quick settings |
| Win + N | Calendar |
| Win + Up / Down | Maximise / restore, then minimise |
| Alt + Tab | Next window |
| Alt + F4 | Close |
| Win + drag | Move a window from anywhere (right button resizes) |
| Win + W | Next wallpaper |
| Win + Shift + S | Screenshot of an area |
| Win + 1 to 9 | Workspaces |
| Win + Shift + Q | Log out, also if the taskbar is broken |

Click the Wi-Fi, sound and battery icons next to the clock for **quick settings**, like on Windows: Wi-Fi, Bluetooth, do not disturb, night light, dark mode and tiling, plus brightness, keyboard light and volume. Click the arrow on a button (or right-click it) for its page in Settings. Scroll on those icons to change the volume.

Click the clock for the **calendar**. The arrows or the mouse wheel change the month, the month's name opens a month picker, and clicking a day shows how many days away it is. Right-click the clock for Date and time in Settings.

Right-click a taskbar button for its menu. Pinned apps turn into their window's button when they open, and a window you minimise shrinks into its button. Right-click an app in Start to pin it. Start shows your pinned apps first, then every app grouped by type (Internet, Games, Office and so on). Type to search, or use the arrow keys and Enter.

## Settings

Open **Settings** from Start (the gear next to the power buttons), or click the clock for Date and time. Changes apply right away and save by themselves. It has:

- **General**: computer name, language, keyboard shortcuts, and resetting LoDE's settings

- **Wi-Fi** and **Bluetooth**: turn on and off, connect, pair, forget
- **Display**: resolution, refresh rate, size of text and apps, screen order, brightness, night light
- **Sound**: volume, speakers and microphone, and the volume of each app
- **Personalize**: nine wallpapers (dunes, northern lights, mountains, moonlit sea, misty forest, a planet, black silk) or your own picture, dark mode, with one switch for the taskbar, Start and panels and one for apps (it remembers your own dark theme; the quick settings button does both), rounded corners, space between windows, animations, shadows, blur
- **Start and taskbar**: where Start opens, app names, battery percentage, clock format, seconds, date, pinned apps
- **Notifications**: do not disturb, how long pop-ups stay. Pop-ups slide in, and slide out when their time is up
- **Power and battery**: battery, power mode, screen off and sleep when idle
- **Icons**: LoDE's own icons, Lona: black, silver and white. Apps with a logo of their own keep it, in a matching tile from Colloid. Or pick any icon theme from gnome-look.org with one click; the taskbar restarts for a moment to load it, and in dark mode apps get the theme's dark version
- **Mouse pointer**: LoDE's own pointer, Lona, or any pointer from gnome-look.org (most downloaded, best rated, newest, or search), installed and used with one click. Size too
- **Keyboard and mouse**: layouts, key repeat, Num Lock, pointer speed and precision, scrolling, left-handed, touchpad, and the keyboard's light on laptops that have one (ASUS laptops need Linux 6.14 or newer)
- **Apps**: apps that start when you log in, and default apps for the web, files, text, pictures, video, music and PDFs
- **Date and time**: time zone, automatic time, clock format
- **Updates**: how many updates are waiting for Arch packages and AUR apps, and whether a newer LoDE is on GitHub, with buttons to update
- **About**: your computer and software versions

To resize Start, drag its top edge, its side edge or the corner. Double-click an edge to go back to the normal size.

Behind the scenes:

- `~/.config/lode/settings.json`: everything Settings changes
- `~/.config/lode/system.lua`: the Hyprland part (windows, screens, keyboard and mouse), written by Settings
- `~/.config/lode/hypridle.conf`: screen off and sleep, written by LoDE
- `~/.config/lode/user.lua`: your own changes, for anything Hyprland can do. It loads last, so it wins over Settings.

## Not there yet

- The minimise (–) button inside apps needs a small Hyprland plugin that LoDE builds when you log in (Hyprland 0.57 or newer; it is rebuilt by itself after Hyprland updates). If it can't be built, or Hyprland ever crashed with it, it turns itself off and tells you. Settings → Personalize shows its state and can turn it off. Each minimise request is written to `~/.local/state/lode/minimize-events`, which helps if it doesn't work.
- Title bars on apps that don't draw their own. Use the taskbar menu, Alt+F4 or Win+drag for those.
- Double-clicking .exe files
- Win+L and the Lock button only work if you have hyprlock set up

## Remove

    bash uninstall.sh
