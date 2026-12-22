# LoDE 0.2.2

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
| Win + Left / Right | Snap to half the screen |
| Win + Up / Down | Maximise / restore, then minimise |
| Alt + Tab | Next window |
| Alt + F4 | Close |
| Win + drag | Move a window from anywhere (right button resizes) |
| Win + W | Next wallpaper |
| Win + Shift + S | Screenshot of an area |
| Win + 1 to 9 | Workspaces |
| Win + Shift + Q | Log out, also if the taskbar is broken |

Right-click a taskbar button for its menu. Right-click an app in Start to pin it. Start shows your pinned apps first, then every app grouped by type (Internet, Games, Office and so on). Type to search, or use the arrow keys and Enter.

## Settings

Open **Settings** from Start (the gear next to the power buttons), or click the clock for Date and time. Changes apply right away and save by themselves. It has:

- **General**: computer name, language, keyboard shortcuts, and resetting LoDE's settings

- **Wi-Fi** and **Bluetooth**: turn on and off, connect, pair, forget
- **Display**: resolution, refresh rate, size of text and apps, screen order, brightness, night light
- **Sound**: volume, speakers and microphone, and the volume of each app
- **Personalize**: wallpaper, dark mode for apps (it remembers your own dark theme), rounded corners, space between windows, animations, shadows, blur
- **Start and taskbar**: where Start opens, app names, battery percentage, clock format, seconds, date, pinned apps
- **Notifications**: do not disturb, how long pop-ups stay
- **Power and battery**: battery, power mode, screen off and sleep when idle
- **Keyboard and mouse**: layouts, key repeat, Num Lock, pointer speed and precision, scrolling, left-handed, touchpad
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

- The minimise (–) button inside apps: Hyprland 0.57 ignores it, so it does nothing. Use Win + Down, click the app's taskbar button, or right-click it and pick Minimise.
- Title bars on apps that don't draw their own. Use the taskbar menu, Alt+F4 or Win+drag for those.
- A network menu in the taskbar and a calendar
- Double-clicking .exe files
- Win+L and the Lock button only work if you have hyprlock set up

## Remove

    bash uninstall.sh
