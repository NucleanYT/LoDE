#!/usr/bin/env python3
"""Draws LoDE's own icon theme, "Lona": rounded tiles in black, silver and white with soft light from above.
Writes SVG files into icons/Lona (next to the mouse pointers) and icons/Lona-dark. Needs nothing but Python.
    python3 tools/make-icons.py
Apps with a logo of their own (browsers, games, chat…) are left to the next theme in line, Colloid.
"""
import math, os, shutil

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.join(HERE, '..', 'icons')
OUT, DARK = os.path.join(ROOT, 'Lona'), os.path.join(ROOT, 'Lona-dark')

# ---------- the tile: a square with continuous corners, 128 x 128 canvas
def squircle(cx, cy, r, n=5.0, steps=72):
    pts = []
    for i in range(steps):
        a = 2 * math.pi * i / steps
        c, s = math.cos(a), math.sin(a)
        pts.append((cx + r * math.copysign(abs(c) ** (2 / n), c), cy + r * math.copysign(abs(s) ** (2 / n), s)))
    # smooth closed curve through the points
    d = 'M%.2f %.2f' % pts[0]
    for i in range(steps):
        p0, p1, p2, p3 = pts[i - 1], pts[i], pts[(i + 1) % steps], pts[(i + 2) % steps]
        d += 'C%.2f %.2f %.2f %.2f %.2f %.2f' % (p1[0] + (p2[0] - p0[0]) / 6, p1[1] + (p2[1] - p0[1]) / 6,
                                                p2[0] - (p3[0] - p1[0]) / 6, p2[1] - (p3[1] - p1[1]) / 6, p2[0], p2[1])
    return d + 'Z'

TILE, RIM = squircle(64, 62, 54), squircle(64, 62, 53)
SHADE = [squircle(64, 66 + i, 54 + i * 1.3) for i in range(1, 4)]

# tone: tile top, tile bottom, light on the rim (top, bottom), glyph top, glyph bottom, "hole" colour for details cut into the glyph
TONES = {
    'ink':    ('#4b4b51', '#17171a', 0.42, 0.06, '#ffffff', '#cfcfd6', '#2b2b2f'),
    'snow':   ('#ffffff', '#dcdce2', 1.00, 0.30, '#3f3f45', '#121214', '#f1f1f4'),
    'silver': ('#b9b9c1', '#74747d', 0.70, 0.10, '#ffffff', '#e9e9ee', '#8a8a93'),
}

def tile(glyph, tone='ink'):
    a, b, r1, r2, g1, g2, hole = TONES[tone]
    edge = '#000000' if tone == 'snow' else '#ffffff'
    s = '<svg xmlns="http://www.w3.org/2000/svg" width="128" height="128" viewBox="0 0 128 128"><defs>'
    s += f'<linearGradient id="t" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="{a}"/><stop offset="1" stop-color="{b}"/></linearGradient>'
    s += f'<linearGradient id="r" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#ffffff" stop-opacity="{r1}"/><stop offset="0.5" stop-color="#ffffff" stop-opacity="{r2}"/><stop offset="1" stop-color="{edge}" stop-opacity="{0.10 if tone == "snow" else 0.14}"/></linearGradient>'
    s += f'<linearGradient id="g" gradientUnits="userSpaceOnUse" x1="0" y1="28" x2="0" y2="98"><stop offset="0" stop-color="{g1}"/><stop offset="1" stop-color="{g2}"/></linearGradient></defs>'
    for i, d in enumerate(SHADE): s += f'<path d="{d}" fill="#000000" fill-opacity="{0.07 - i * 0.018:.3f}"/>'
    if tone == 'snow': s += f'<path d="{squircle(64, 62, 54.6)}" fill="#000000" fill-opacity="0.10"/>'
    s += f'<path d="{TILE}" fill="url(#t)"/><path d="{RIM}" fill="none" stroke="url(#r)" stroke-width="2"/>'
    body = glyph.replace('{F}', 'fill="url(#g)"').replace('{S}', 'fill="none" stroke="url(#g)" stroke-linecap="round" stroke-linejoin="round"').replace('{H}', f'fill="{hole}"').replace('{HS}', f'fill="none" stroke="{hole}" stroke-linecap="round" stroke-linejoin="round"')
    # a soft shadow under the glyph lifts it off the tile
    sh = glyph
    for k, v in (('{F}', 'fill="#000000"'), ('{S}', 'fill="none" stroke="#000000" stroke-linecap="round" stroke-linejoin="round"'), ('{H}', 'fill="none"'), ('{HS}', 'fill="none"')): sh = sh.replace(k, v)
    s += f'<g transform="translate(0 3)" opacity="{0.10 if tone == "snow" else 0.24}">{sh}</g>{body}</svg>'
    return s

def rr(x, y, w, h, r, attr='{F}', more=''): return f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="{r}" {attr} {more}/>'
def ci(x, y, r, attr='{F}', more=''): return f'<circle cx="{x}" cy="{y}" r="{r}" {attr} {more}/>'
def pa(d, attr='{F}', more=''): return f'<path d="{d}" {attr} {more}/>'
def st(d, w=7, attr='{S}'): return f'<path d="{d}" {attr} stroke-width="{w}"/>'

def gear(cx, cy, r, teeth=8, hole=0.4, depth=0.2):
    d, k = '', teeth * 4
    for i in range(k):
        a = 2 * math.pi * (i + 0.5) / k - math.pi / 2 - 2 * math.pi / k
        rad = r if (i % 4) in (0, 1) else r * (1 - depth)
        d += ('M' if not d else 'L') + '%.2f %.2f' % (cx + rad * math.cos(a), cy + rad * math.sin(a))
    return f'<path d="{d}Z" {{F}} stroke="url(#g)" stroke-width="5" stroke-linejoin="round"/>' + ci(cx, cy, r * hole, '{H}')

FOLDER = 'M30 46a8 8 0 0 1 8-8h14.500a8 8 0 0 1 5.700 2.400l3.600 3.600H90a8 8 0 0 1 8 8v28a9 9 0 0 1-9 9H39a9 9 0 0 1-9-9z'

# ---------- the glyphs, drawn between 28 and 98
G = {
 'files': (pa(FOLDER) + pa('M30 58h68', '{HS}', 'stroke-width="3.500"') + rr(53, 70, 22, 6, 3, '{H}'), 'silver'),
 'terminal': (st('M38 46l16 15-16 15', 8.5) + st('M66 78h24', 8.5), 'ink'),
 'browser': (ci(64, 62, 32, '{S}', 'stroke-width="6.500"') + st('M32.500 62h63M64 30c11 9 15 20 15 32s-4 23-15 32c-11-9-15-20-15-32s4-23 15-32z', 5.5), 'snow'),
 'mail': (rr(29, 40, 70, 46, 9) + st('M35 48l24.500 19a7.500 7.500 0 0 0 9 0L93 48', 5, '{HS}'), 'ink'),
 'calendar': (rr(31, 34, 66, 58, 11) + pa('M31 51h66', '{HS}', 'stroke-width="4"') + st('M47 28v11M81 28v11', 6.5) + ''.join(ci(x, y, 3.6, '{H}') for y in (63, 77) for x in (46, 58, 70, 82)), 'snow'),
 'calculator': (rr(38, 28, 52, 68, 10) + rr(46, 36, 36, 14, 4, '{H}') + ''.join(ci(x, y, 4.2, '{H}') for y in (61, 73, 85) for x in (50, 64, 78)), 'silver'),
 'editor': (rr(34, 30, 48, 64, 8) + st('M44 46h28M44 58h28M44 70h14', 4.5, '{HS}') + pa('M94.500 54.500a5.500 5.500 0 0 0-7.800-.2L68 73l-3 11.500 11.500-3 18.300-18.700a5.500 5.500 0 0 0-.3-8.300z', '{F}', 'stroke="{X}" stroke-width="3.500" stroke-linejoin="round"'), 'snow'),
 'images': (rr(29, 35, 70, 54, 10) + ci(47, 52, 6, '{H}') + pa('M35 81l18-18a5 5 0 0 1 7 0l8 8 9-10a5 5 0 0 1 7.500 0L93 71v5a7 7 0 0 1-7 7H41a7 7 0 0 1-6-2z', '{H}'), 'ink'),
 'camera': (pa('M52 36h24l5 8h9a9 9 0 0 1 9 9v27a9 9 0 0 1-9 9H38a9 9 0 0 1-9-9V53a9 9 0 0 1 9-9h9z') + ci(64, 65, 15, '{H}') + ci(64, 65, 8.5), 'silver'),
 'music': (st('M53 79V41l34-7v37', 7) + ci(44.500, 79, 9.5) + ci(78.500, 71, 9.5), 'ink'),
 'video': (rr(28, 41, 50, 44, 11) + pa('M83 57l12.500-8.500a3 3 0 0 1 4.700 2.500v24a3 3 0 0 1-4.700 2.500L83 69z') + pa('M46 53.500v19a2.500 2.500 0 0 0 3.800 2.100l15.500-9.500a2.500 2.500 0 0 0 0-4.200l-15.500-9.500a2.500 2.500 0 0 0-3.800 2.100z', '{H}'), 'ink'),
 'settings': (gear(64, 62, 33), 'silver'),
 'tweaks': (st('M32 46h64M32 62h64M32 78h64', 5.5) + ci(80, 46, 8.5) + ci(48, 62, 8.5) + ci(72, 78, 8.5) + ci(80, 46, 3.4, '{H}') + ci(48, 62, 3.4, '{H}') + ci(72, 78, 3.4, '{H}'), 'snow'),
 'monitor': (st('M28 65h15l9-24 15 45 10-30 5 9h18', 7), 'ink'),
 'software': (pa('M36 48h56l4.500 36a8 8 0 0 1-8 9h-49a8 8 0 0 1-8-9z') + st('M50 55V44a14 14 0 0 1 28 0v11', 6) + st('M64 63v17M56.500 73l7.500 7.500 7.500-7.500', 5.5, '{HS}'), 'snow'),
 'updates': (st('M89 52a29 29 0 0 0-52-4M39 72a29 29 0 0 0 52 4', 7.5) + st('M35 34v15h15M93 90V75H78', 7.5), 'silver'),
 'disks': (rr(32, 32, 64, 60, 12) + ci(64, 58, 17, '{H}') + ci(64, 58, 5.5) + ci(84, 82, 3.4, '{H}') + st('M42 82h20', 4, '{HS}'), 'silver'),
 'partition': (pa('M61 32v31H30a31 31 0 0 1 31-31z') + pa('M68 32a31 31 0 1 1-31 38h31z', '{F}', 'fill-opacity="0.72"'), 'ink'),
 'clock': (ci(64, 62, 33) + st('M64 42v20l13 9', 6, '{HS}') + ci(64, 62, 3.6, '{H}'), 'ink'),
 'weather': (ci(80, 48, 13, '{F}', 'fill-opacity="0.75"') + pa('M45 88a15.500 15.500 0 0 1-1.500-31A21 21 0 0 1 84 61.500 13.500 13.500 0 0 1 82.500 88z'), 'silver'),
 'maps': (pa('M33 41l19-7 24 7 19-7v49l-19 7-24-7-19 7z') + st('M52 35v47M76 42v47', 3.5, '{HS}'), 'snow'),
 'contacts': (ci(64, 49, 15) + pa('M34 90a30 24 0 0 1 60 0 4 4 0 0 1-4 4H38a4 4 0 0 1-4-4z'), 'silver'),
 'notes': (pa('M34 40a8 8 0 0 1 8-8h44a8 8 0 0 1 8 8v32L74 92H42a8 8 0 0 1-8-8z') + pa('M94 72H82a8 8 0 0 0-8 8v12z', '{H}') + st('M46 48h36M46 60h24', 4.5, '{HS}'), 'snow'),
 'screenshot': (st('M32 48v-8a8 8 0 0 1 8-8h8M80 32h8a8 8 0 0 1 8 8v8M96 76v8a8 8 0 0 1-8 8h-8M48 92h-8a8 8 0 0 1-8-8v-8', 7) + ci(64, 62, 13), 'ink'),
 'archive': (rr(28, 34, 72, 18, 7) + pa('M33 57h62v28a8 8 0 0 1-8 8H41a8 8 0 0 1-8-8z') + rr(54, 65, 20, 6.5, 3.2, '{H}'), 'silver'),
 'reader': (pa('M61 42c-7-6-17-8-29-8a3 3 0 0 0-3 3v44a3 3 0 0 0 3 3c12 0 22 2 29 8zM67 42c7-6 17-8 29-8a3 3 0 0 1 3 3v44a3 3 0 0 1-3 3c-12 0-22 2-29 8z'), 'ink'),
 'fonts': (st('M34 86l20-50h3l20 50M41 69h29', 8) + st('M94 60v26M94 73a10 11 0 1 1-20 0 10 11 0 0 1 20 0z', 6), 'snow'),
 'help': (st('M48 50a16 16 0 1 1 24 13.500c-5 3-8 5.500-8 11', 8.5) + ci(64, 89, 5.6), 'silver'),
 'logs': (rr(31, 32, 66, 60, 9) + ''.join(ci(43, y, 3.4, '{H}') + st(f'M53 {y}h{w}', 4.5, '{HS}') for y, w in ((47, 32), (62, 24), (77, 29))), 'ink'),
 'characters': (st('M37 78l13-32h2l13 32M42 67h18', 6.5) + st('M84 40v34M72 50c10 0 20-1 24-2.500M80 80c-9 2-11-8-2-12 9-4 17-1 17 5 0 5-4 8-8 9', 5), 'snow'),
 'usage': (ci(64, 62, 26, '{S}', 'stroke-width="13" stroke-opacity="0.35"') + st('M64 36a26 26 0 1 1-24.700 18', 13), 'ink'),
 'keys': (ci(48, 62, 17) + ci(44, 62, 5.5, '{H}') + st('M64 62h33M87 62v13M97 62v9', 8), 'silver'),
 'network': (rr(52, 30, 24, 20, 6) + rr(29, 74, 24, 20, 6) + rr(75, 74, 24, 20, 6) + st('M64 52v11M41 72v-3a6 6 0 0 1 6-6h34a6 6 0 0 1 6 6v3', 5), 'silver'),
 'bluetooth': (st('M44 45l40 34-20 17V28l20 17-40 34', 7.5), 'ink'),
 'volume': (pa('M58 34.500v55a3.500 3.500 0 0 1-5.700 2.700L38 80h-6a6 6 0 0 1-6-6V50a6 6 0 0 1 6-6h6l14.300-12.200a3.500 3.500 0 0 1 5.700 2.700z') + st('M71 50a17 17 0 0 1 0 24M82 40a31 31 0 0 1 0 44', 7), 'snow'),
 'display': (rr(28, 32, 72, 48, 9) + rr(35, 39, 58, 34, 4, '{H}') + st('M64 80v11M49 93h30', 7), 'silver'),
 'wallpaper': (rr(28, 32, 72, 48, 9) + ci(80, 47, 5.5, '{H}') + pa('M35 73l17-18a4 4 0 0 1 6 0l16 18z', '{H}') + st('M64 80v11M49 93h30', 7), 'snow'),
 'games': (pa('M45 42h38a21 21 0 0 1 20 25l-3 14a9.500 9.500 0 0 1-16.500 4L76 76H52l-7.500 9A9.500 9.500 0 0 1 28 81l-3-14a21 21 0 0 1 20-25z') + st('M47 52v14M40 59h14', 5.5, '{HS}') + ci(78, 63, 4, '{H}') + ci(87, 55, 4, '{H}'), 'ink'),
 'code': (st('M47 42L28 62l19 20M81 42l19 20-19 20', 8) + st('M70 36L58 88', 7), 'ink'),
 'printer': (rr(43, 28, 42, 20, 5, '{F}', 'fill-opacity="0.7"') + rr(28, 46, 72, 34, 9) + rr(43, 66, 42, 28, 4, '{H}') + st('M52 76h24M52 85h16', 4) + ci(88, 56, 3.4, '{H}'), 'silver'),
 'machine': (rr(28, 32, 72, 60, 10) + rr(28, 32, 72, 15, 7.5) + rr(34, 47, 60, 39, 4, '{H}') + ci(38, 40, 2.8, '{H}') + ci(47, 40, 2.8, '{H}') + st('M56 57l16 9.500-16 9.500z', 5), 'silver'),
 'remote': (rr(26, 34, 52, 38, 7) + rr(50, 55, 52, 38, 7, '{F}', 'stroke="{X}" stroke-width="5"') + st('M66 74h20M80 67l7 7-7 7', 5, '{HS}'), 'ink'),
 'recorder': (rr(50, 27, 28, 46, 14) + st('M36 58a28 28 0 0 0 56 0M64 86v10', 7), 'snow'),
 'accessibility': (ci(64, 38, 8) + st('M36 53l22 5h12l22-5M58 58v13l-8 22M70 58v13l8 22', 7.5), 'silver'),
 'security': (pa('M64 27l31 11v23c0 18-13 30-31 36-18-6-31-18-31-36V38z') + st('M50 62l10 10 18-20', 7, '{HS}'), 'ink'),
 'windowsapp': (rr(28, 32, 72, 60, 11) + pa('M28 49h72', '{HS}', 'stroke-width="4"') + ci(39, 41, 3, '{H}') + ci(49, 41, 3, '{H}') + pa('M54 59v22a3 3 0 0 0 4.600 2.500l17-11a3 3 0 0 0 0-5l-17-11A3 3 0 0 0 54 59z', '{H}'), 'snow'),
 'app': (''.join(rr(x, y, 28, 28, 8, '{F}', f'fill-opacity="{o}"') for x, y, o in ((33, 31, 1), (67, 31, .7), (33, 65, .7), (67, 65, 1))), 'silver'),
 'paint': (pa('M64 29c-20 0-36 15-36 33s14 33 32 33c7 0 9-4.500 7-9.500-2.500-6 1.500-10.500 8-10.500h9c9 0 16-6 16-15C100 42 84 29 64 29z') + ''.join(ci(x, y, 5, '{H}') for x, y in ((45, 58), (54, 43), (73, 42), (86, 53))), 'snow'),
 'office': (rr(36, 28, 56, 68, 9) + st('M48 44h32M48 57h32M48 70h20', 5, '{HS}'), 'silver'),
 'download': (st('M64 30v38M48 54l16 16 16-16', 8.5) + st('M34 76v8a9 9 0 0 0 9 9h42a9 9 0 0 0 9-9v-8', 7.5), 'ink'),
 'chat': (pa('M42 34h44a14 14 0 0 1 14 14v20a14 14 0 0 1-14 14H64L48 95a2.500 2.500 0 0 1-4.200-2V82H42a14 14 0 0 1-14-14V48a14 14 0 0 1 14-14z') + ''.join(ci(x, 58, 4.4, '{H}') for x in (48, 64, 80)), 'ink'),
}

# ---------- which names each picture goes by. The first is the file, the rest are links to it.
APPS = {
 'files': 'system-file-manager org.gnome.Nautilus org.gnome.Files nautilus org.kde.dolphin dolphin thunar Thunar org.xfce.thunar nemo pcmanfm pcmanfm-qt file-manager user-file-manager io.elementary.files caja',
 'terminal': 'utilities-terminal terminal org.gnome.Terminal org.gnome.Console org.gnome.Ptyxis foot footclient org.codeberg.dnkl.foot kitty Alacritty com.alacritty.Alacritty com.mitchellh.ghostty ghostty org.kde.konsole konsole xterm uxterm xfce4-terminal qterminal gnome-terminal org.wezfurlong.wezterm terminator tilix',
 'browser': 'web-browser internet-web-browser applications-internet org.gnome.Epiphany epiphany',
 'mail': 'internet-mail mail-client emblem-mail org.gnome.Geary geary evolution org.gnome.Evolution org.kde.kmail2 kmail claws-mail',
 'calendar': 'office-calendar x-office-calendar org.gnome.Calendar gnome-calendar org.kde.korganizer calendar',
 'calculator': 'accessories-calculator org.gnome.Calculator gnome-calculator org.kde.kcalc kcalc galculator qalculate qalculate-gtk calc',
 'editor': 'accessories-text-editor text-editor org.gnome.TextEditor org.gnome.gedit gedit org.kde.kate kate org.kde.kwrite kwrite mousepad org.xfce.mousepad leafpad xed featherpad pluma',
 'images': 'image-viewer multimedia-photo-viewer org.gnome.Loupe org.gnome.eog eog org.kde.gwenview gwenview org.xfce.ristretto ristretto imv feh nsxiv org.gnome.Photos shotwell',
 'camera': 'camera-app org.gnome.Snapshot org.gnome.Cheese cheese org.kde.kamoso kamoso guvcview webcamoid',
 'music': 'multimedia-audio-player audio-player org.gnome.Music gnome-music org.gnome.Rhythmbox3 rhythmbox org.gnome.Decibels io.bassi.Amberol org.kde.elisa elisa lollypop org.gnome.Lollypop applications-multimedia',
 'video': 'multimedia-video-player video-player org.gnome.Totem totem org.gnome.Showtime mpv io.mpv.Mpv io.github.celluloid_player.Celluloid org.kde.dragonplayer org.kde.haruna haruna parole',
 'settings': 'preferences-system org.gnome.Settings gnome-control-center systemsettings org.kde.systemsettings preferences-desktop xfce4-settings-manager lxqt-config applications-system system-settings',
 'tweaks': 'org.gnome.tweaks gnome-tweaks org.gnome.tweak-tool preferences-other preferences-desktop-theme preferences-tweaks-appearance qt5ct qt6ct kvantum nwg-look com.github.GradienceTeam.Gradience com.saivert.pwvucontrol-tweaks',
 'monitor': 'utilities-system-monitor org.gnome.SystemMonitor gnome-system-monitor org.kde.plasma-systemmonitor btop htop bpytop org.kde.ksysguard net.nokyan.Resources io.missioncenter.MissionCenter org.xfce.taskmanager system-monitor',
 'software': 'system-software-install org.gnome.Software gnome-software org.kde.discover plasmadiscover pamac pamac-manager octopi bauh package-manager-icon applications-other-store io.github.kolunmi.Bazaar',
 'updates': 'system-software-update update-manager pamac-updater eos-update software-update-available',
 'disks': 'gnome-disks org.gnome.DiskUtility disk-utility gnome-disk-image-mounter com.system76.Popsicle org.gnome.Multiwriter',
 'partition': 'gparted partitionmanager org.kde.partitionmanager',
 'clock': 'org.gnome.clocks preferences-system-time clock-app org.kde.kclock kclock xclock',
 'weather': 'org.gnome.Weather weather-app org.kde.kweather',
 'maps': 'org.gnome.Maps maps-app marble org.kde.marble',
 'contacts': 'x-office-address-book org.gnome.Contacts system-users preferences-system-users avatar-default user-info config-users',
 'notes': 'org.gnome.Notes notes-app xfce4-notes org.kde.knotes knotes bijiben',
 'screenshot': 'applets-screenshooter org.gnome.Screenshot org.kde.spectacle spectacle org.flameshot.Flameshot flameshot org.xfce.screenshooter satty swappy com.gabm.satty gnome-screenshot',
 'archive': 'org.gnome.FileRoller file-roller org.kde.ark ark xarchiver engrampa utilities-file-archiver peazip',
 'reader': 'org.gnome.Evince evince org.gnome.Papers org.kde.okular okular zathura org.pwmt.zathura xreader document-viewer com.github.johnfactotum.Foliate org.gnome.Books',
 'fonts': 'org.gnome.font-viewer preferences-desktop-font org.kde.kfontview font-manager com.github.FontManager.FontManager',
 'help': 'help-browser org.gnome.Yelp yelp system-help org.kde.khelpcenter help-app org.gnome.Tour',
 'logs': 'org.gnome.Logs utilities-log-viewer org.kde.ksystemlog text-x-log-viewer',
 'characters': 'org.gnome.Characters accessories-character-map gucharmap org.kde.kcharselect',
 'usage': 'org.gnome.baobab baobab org.kde.filelight filelight disk-usage-analyzer',
 'keys': 'org.gnome.seahorse.Application seahorse org.gnome.World.Secrets dialog-password password-app org.kde.kwalletmanager5 kwalletmanager gcr-key',
 'network': 'preferences-system-network network-manager nm-connection-editor network-workgroup-app nm-device-wireless org.kde.kdeconnect.app-network avahi-discover gnome-network-properties connection-editor',
 'bluetooth': 'preferences-system-bluetooth blueman bluetooth-app org.gnome.Bluetooth overskride io.github.kaii_lb.Overskride',
 'volume': 'multimedia-volume-control org.pulseaudio.pavucontrol pavucontrol com.saivert.pwvucontrol pwvucontrol easyeffects com.github.wwmm.easyeffects org.kde.kmix kmix preferences-desktop-sound pavucontrol-qt qpwgraph org.rncbc.qpwgraph',
 'display': 'preferences-desktop-display wdisplays network.cycles.wdisplays nwg-displays arandr kanshi nvidia-settings-display',
 'wallpaper': 'preferences-desktop-wallpaper waypaper azote nitrogen com.github.hyprutils.hyprpaper preferences-wallpaper',
 'games': 'applications-games game-app preferences-desktop-gaming package_games org.gnome.Games',
 'code': 'applications-development org.gnome.Builder ide development-app package_development org.gnome.dspy',
 'printer': 'system-config-printer preferences-devices-printer printer-manager org.cups.manage cups',
 'machine': 'org.gnome.Boxes gnome-boxes virt-manager virtual-machine-app',
 'remote': 'preferences-desktop-remote-desktop org.gnome.Connections org.remmina.Remmina remmina krdc org.kde.krdc xfreerdp vinagre',
 'recorder': 'org.gnome.SoundRecorder audio-recorder-app gnome-sound-recorder org.kde.krecorder',
 'accessibility': 'preferences-desktop-accessibility access-app orca org.gnome.Orca',
 'security': 'preferences-system-privacy security-high-app firewall-config ufw gufw org.fedoraproject.FirewallConfig preferences-security-firewall clamtk',
 'windowsapp': 'windows-app winecfg-app com.usebottles.bottles-generic wine-program application-x-wine-extension',
 'app': 'application-default-icon applications-other applications-all applications-utilities applications-accessories preferences-desktop-apps org.gnome.Extensions',
 'paint': 'applications-graphics org.kde.kolourpaint kolourpaint paint-app com.github.PintaProject.Pinta-generic org.gnome.design.Palette color-picker gcolor3 org.kde.kcolorchooser',
 'office': 'applications-office office-app',
 'download': 'download-manager org.kde.kget transmission-generic folder-download-app',
 'chat': 'internet-chat chat-app org.gnome.Polari org.gnome.Fractal-generic internet-group-chat',
}

# ---------- folders: a back, a sheet of paper peeking out, and a front with a symbol pressed into it
def folder(symbol='', opened=False):
    s = '<svg xmlns="http://www.w3.org/2000/svg" width="128" height="128" viewBox="0 0 128 128"><defs>'
    s += '<linearGradient id="b" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#77777f"/><stop offset="1" stop-color="#4e4e55"/></linearGradient>'
    s += '<linearGradient id="f" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#c9c9d0"/><stop offset="1" stop-color="#8c8c95"/></linearGradient>'
    s += '<linearGradient id="p" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#ffffff"/><stop offset="1" stop-color="#d9d9df"/></linearGradient></defs>'
    for i in range(3): s += f'<rect x="{9 - i}" y="{30 + i}" width="{110 + 2 * i}" height="{80 + i}" rx="{15 + i}" fill="#000000" fill-opacity="{0.07 - i * .018:.3f}"/>'
    s += '<path d="M10 34a13 13 0 0 1 13-13h22a13 13 0 0 1 9.400 4l5.200 5.300a6 6 0 0 0 4.300 1.800H105a13 13 0 0 1 13 13V92a14 14 0 0 1-14 14H24a14 14 0 0 1-14-14z" fill="url(#b)"/>'
    if opened:
        s += '<rect x="22" y="34" width="84" height="50" rx="6" fill="url(#p)"/>'
        s += '<path d="M22.500 60a11 11 0 0 1 10.800-9H115a9 9 0 0 1 8.800 10.800L117.500 97a12 12 0 0 1-11.800 9.600H21.500a11 11 0 0 1-10.800-13z" fill="url(#f)"/><path d="M34 52h80a8 8 0 0 1 8 7" fill="none" stroke="#ffffff" stroke-opacity="0.6" stroke-width="1.800" stroke-linecap="round"/>'
        ty = 5
    else:
        s += '<rect x="18" y="38" width="92" height="30" rx="6" fill="url(#p)"/>'
        s += '<path d="M10 58a12 12 0 0 1 12-12h84a12 12 0 0 1 12 12v34.500a14 14 0 0 1-14 14H24a14 14 0 0 1-14-14z" fill="url(#f)"/><path d="M11 58a11 11 0 0 1 11-11h84a11 11 0 0 1 11 11" fill="none" stroke="#ffffff" stroke-opacity="0.65" stroke-width="1.800" stroke-linecap="round"/>'
        ty = 0
    if symbol:
        ink = symbol.replace('{F}', 'fill="#3a3a40"').replace('{S}', 'fill="none" stroke="#3a3a40" stroke-linecap="round" stroke-linejoin="round"').replace('{H}', 'fill="#b0b0b8"').replace('{HS}', 'fill="none" stroke="#b0b0b8" stroke-linecap="round" stroke-linejoin="round"')
        light = symbol.replace('{F}', 'fill="#ffffff"').replace('{S}', 'fill="none" stroke="#ffffff" stroke-linecap="round" stroke-linejoin="round"').replace('{H}', 'fill="none"').replace('{HS}', 'fill="none"')
        s += f'<g transform="translate(0 {ty + 1.4})" opacity="0.55">{light}</g><g transform="translate(0 {ty})">{ink}</g>'
    return s + '</svg>'

# symbols sit around (64, 77), about 34 across
FS = {
 'folder': '',
 'documents': rr(52, 60, 24, 33, 4) + st('M58 69h12M58 77h12M58 85h7', 2.8, '{HS}'),
 'download': st('M64 61v22M55 75l9 9 9-9', 5) + st('M50 92h28', 5),
 'music': st('M58 87V66l17-4v20', 4.6) + ci(53.5, 87, 5.4) + ci(70.5, 82, 5.4),
 'pictures': rr(47, 62, 34, 29, 5) + ci(56, 70.5, 3, '{H}') + pa('M50 87l9-9a3 3 0 0 1 4 0l4 4 4-4.500a3 3 0 0 1 4.300 0L79 82v3a3 3 0 0 1-3 3H51z', '{H}'),
 'videos': rr(46, 65, 24, 23, 5) + pa('M73 73l7-4.500a1.500 1.500 0 0 1 2.300 1.300v13.400a1.500 1.500 0 0 1-2.300 1.300L73 80z'),
 'home': pa('M64 59L46 74a2 2 0 0 0 1.300 3.500H50V89a4 4 0 0 0 4 4h20a4 4 0 0 0 4-4V77.500h2.700A2 2 0 0 0 82 74z') + rr(59.5, 80, 9, 13, 2.5, '{H}'),
 'desktop': rr(46, 61, 36, 24, 4) + rr(50, 65, 28, 16, 2, '{H}') + st('M64 85v6M56 92h16', 4),
 'templates': rr(50, 60, 28, 32, 4, '{S}', 'stroke-width="4" stroke-dasharray="6 6.500"'),
 'public': ci(64, 67, 6.5) + pa('M50 91a14 13 0 0 1 28 0 2 2 0 0 1-2 2H52a2 2 0 0 1-2-2z'),
 'code': st('M55 67L45 77l10 10M73 67l10 10-10 10', 5),
 'games': pa('M54 66h20a10 10 0 0 1 9.700 12l-1.500 7a4.600 4.600 0 0 1-8 2L70 83H58l-4.200 4a4.600 4.600 0 0 1-8-2l-1.500-7A10 10 0 0 1 54 66z') + st('M55 71v7M51.500 74.500h7', 2.6, '{HS}') + ci(72, 76.5, 1.9, '{H}') + ci(76.5, 72.5, 1.9, '{H}'),
 'remote': ci(64, 77, 15, '{S}', 'stroke-width="3.800"') + st('M49 77h30M64 62c5.500 5 7 10 7 15s-1.500 10-7 15c-5.500-5-7-10-7-15s1.500-10 7-15z', 3),
 'recent': ci(64, 77, 15.5) + st('M64 67v10l6.500 4.500', 3.8, '{HS}'),
 'cloud': pa('M54 89a9 9 0 0 1-.7-18A13 13 0 0 1 78 73.500 8 8 0 0 1 77 89z'),
 'locked': rr(50, 74, 28, 19, 5) + st('M55.500 74v-5a8.500 8.500 0 0 1 17 0v5', 4.4) + ci(64, 83, 2.8, '{H}'),
 'favorites': pa('M64 91.500L49.500 78a9.300 9.300 0 0 1 13.300-13L64 66.200 65.200 65a9.300 9.300 0 0 1 13.300 13z'),
}
PLACES = {
 'folder': 'folder inode-directory folder-blue folder-grey folder-black gnome-fs-directory stock_folder',
 'documents': 'folder-documents folder_documents folder-text folder-print',
 'download': 'folder-download folder-downloads folder_download',
 'music': 'folder-music folder-sound folder_music',
 'pictures': 'folder-pictures folder-images folder-photo folder-image',
 'videos': 'folder-videos folder-video',
 'home': 'user-home folder-home folder_home gnome-fs-home',
 'desktop': 'user-desktop desktop gnome-fs-desktop',
 'templates': 'folder-templates',
 'public': 'folder-publicshare folder-public',
 'code': 'folder-code folder-development folder-projects folder-script folder-git folder-github',
 'games': 'folder-games folder-steam folder-game',
 'remote': 'folder-remote network-workgroup network-server folder-network',
 'recent': 'folder-recent document-open-recent-folder folder-temp',
 'cloud': 'folder-cloud folder-nextcloud folder-dropbox',
 'locked': 'folder-locked folder-private folder-vault',
 'favorites': 'folder-favorites folder-bookmark user-bookmarks folder-saved-search',
}

def trash(full):
    s = '<svg xmlns="http://www.w3.org/2000/svg" width="128" height="128" viewBox="0 0 128 128"><defs><linearGradient id="a" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#d6d6dc"/><stop offset="1" stop-color="#8b8b94"/></linearGradient><linearGradient id="b" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#5a5a61"/><stop offset="1" stop-color="#2a2a2e"/></linearGradient></defs>'
    s += '<ellipse cx="64" cy="115" rx="36" ry="4.500" fill="#000000" fill-opacity="0.12"/>'
    s += '<path d="M24 36h80l-7.500 68a13 13 0 0 1-13 11.500h-39A13 13 0 0 1 31.500 104z" fill="url(#b)"/>'
    if full:
        for d, c in (('M34 36l8-17 18 6 5 13z', '#ffffff'), ('M56 38l6-23 21 5-2 20z', '#e3e3e8'), ('M76 38l12-14 10 9-4 6z', '#ffffff')): s += f'<path d="{d}" fill="{c}" stroke="#b9b9c0" stroke-width="1.500" stroke-linejoin="round"/>'
    s += '<path d="M22 40h84l-6.800 63a14 14 0 0 1-14 12.500H42.800a14 14 0 0 1-14-12.500z" fill="url(#a)"/><path d="M24.500 41.500h79" stroke="#ffffff" stroke-opacity="0.8" stroke-width="2.500" stroke-linecap="round"/>'
    s += '<path d="M48 57l2.500 42M64 57v42M80 57l-2.500 42" stroke="#4a4a51" stroke-opacity="0.55" stroke-width="5" stroke-linecap="round"/>'
    return s + '</svg>'

# ---------- files: a sheet with a folded corner, a symbol, and for some a label
def sheet(symbol='', label='', dark=False):
    top, bot, ink, fold = ('#4b4b51', '#1b1b1e', '#ffffff', '#77777f') if dark else ('#ffffff', '#e1e1e6', '#3a3a40', '#c3c3ca')
    s = f'<svg xmlns="http://www.w3.org/2000/svg" width="128" height="128" viewBox="0 0 128 128"><defs><linearGradient id="p" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="{top}"/><stop offset="1" stop-color="{bot}"/></linearGradient></defs>'
    for i in range(3): s += f'<rect x="{23 - i}" y="{12 + i}" width="{82 + 2 * i}" height="{106 + i}" rx="{13 + i}" fill="#000000" fill-opacity="{0.08 - i * .02:.3f}"/>'
    s += '<path d="M24 22a13 13 0 0 1 13-13h40l27 27v67a13 13 0 0 1-13 13H37a13 13 0 0 1-13-13z" fill="url(#p)"/>'
    s += f'<path d="M24.800 22A12.200 12.200 0 0 1 37 9.800h40L103.200 36v67A12.200 12.200 0 0 1 91 115.200H37A12.200 12.200 0 0 1 24.800 103z" fill="none" stroke="{"#ffffff" if dark else "#000000"}" stroke-opacity="{0.16 if dark else 0.12}" stroke-width="1.600"/>'
    s += f'<path d="M77 9l27 27H86a9 9 0 0 1-9-9z" fill="{fold}"/>'
    hole = '#2b2b2f' if dark else '#f1f1f4'
    body = symbol.replace('{F}', f'fill="{ink}"').replace('{S}', f'fill="none" stroke="{ink}" stroke-linecap="round" stroke-linejoin="round"').replace('{H}', f'fill="{hole}"').replace('{HS}', f'fill="none" stroke="{hole}" stroke-linecap="round" stroke-linejoin="round"')
    s += body.replace('url(#g)', ink)
    if label:
        w = 15 + len(label) * 11.5
        s += f'<rect x="{64 - w / 2}" y="86" width="{w}" height="20" rx="7" fill="{ink}"/>' + letters(label, 64, 96, '#ffffff' if not dark else '#1b1b1e')
    return s + '</svg>'

# the few letters needed for labels, as strokes in a 7 x 10 box, so no font is needed
L = {'P': 'M0 10V0h4a3 3 0 0 1 0 6H0', 'D': 'M0 0v10h2.500a5 5 0 0 0 0-10z', 'F': 'M0 10V0h6M0 5h5', 'E': 'M6 0H0v10h6M0 5h5', 'X': 'M0 0l6.500 10M6.500 0L0 10', 'S': 'M6 1.500A3.500 2.700 0 1 0 3.300 5 3.500 2.700 0 1 1 .3 8.500',
     'H': 'M0 0v10M6.500 0v10M0 5h6.500', 'J': 'M5.500 0v7a2.700 2.700 0 0 1-5.500 0', 'O': 'M3.500 0a3.500 5 0 1 0 .01 0z', 'N': 'M0 10V0l6.500 10V0', 'I': 'M3 0v10', 'M': 'M0 10V0l4 6 4-6v10', 'T': 'M0 0h7M3.500 0v10', 'L': 'M0 0v10h5.500', 'A': 'M0 10L3.500 0 7 10M1.300 6.500h4.400', 'K': 'M0 0v10M6 0L0 5.500 6 10'}
def letters(word, cx, cy, color):
    adv, w = 11.5, len(word) * 11.5
    out = f'<g fill="none" stroke="{color}" stroke-width="2.600" stroke-linecap="round" stroke-linejoin="round">'
    for i, ch in enumerate(word): out += f'<path transform="translate({cx - w / 2 + i * adv + 2.4:.2f} {cy - 5})" d="{L[ch]}"/>'
    return out + '</g>'

LINES = st('M42 46h26M42 60h44M42 74h44M42 88h30', 5)
MIMES = {
 'text-x-generic': (LINES, '', False, 'text-plain text-x-log text-x-readme text-x-copying text-x-authors text-x-changelog text-x-install application-x-zerosize empty'),
 'text-x-script': (st('M42 54l12 11-12 11', 6) + st('M62 77h20', 6), '', True, 'application-x-shellscript text-x-python application-javascript text-x-lua application-x-perl text-x-ruby text-x-makefile application-x-ruby'),
 'text-x-source': (st('M52 52L39 65l13 13M76 52l13 13-13 13', 6), '', True, 'text-x-csrc text-x-c++src text-x-chdr text-x-c++hdr text-x-java text-rust text-x-go text-css text-x-qml application-xml text-xml application-x-yaml text-x-cmake application-toml'),
 'application-json': (st('M54 46c-7 0-8 3-8 8v4c0 4-2 6-5 7 3 1 5 3 5 7v0M74 46c7 0 8 3 8 8v4c0 4 2 6 5 7-3 1-5 3-5 7v0', 5), 'JSON', False, 'application-x-json'),
 'text-html': (ci(64, 62, 20, '{S}', 'stroke-width="4.500"') + st('M44 62h40M64 42c7 6 9 13 9 20s-2 14-9 20c-7-6-9-13-9-20s2-14 9-20z', 3.8), 'HTML', False, 'application-xhtml+xml'),
 'text-markdown': (st('M40 76V50l12 13 12-13v26M80 50v22M71 64l9 9 9-9', 6), '', False, 'text-x-markdown'),
 'image-x-generic': (rr(38, 44, 52, 42, 7) + ci(51, 57, 4.5, '{H}') + pa('M42 80l14-14a4 4 0 0 1 5.500 0l6.500 6.500 7-7.500a4 4 0 0 1 6 0l6 6v5a5 5 0 0 1-5 5H43z', '{H}'), '', False, 'image-svg+xml image-png image-jpeg image-webp image-gif x-office-drawing application-vnd.oasis.opendocument.graphics'),
 'audio-x-generic': (st('M54 82V54l28-6v27', 5.5) + ci(47, 82, 7.5) + ci(75, 75, 7.5), '', False, 'audio-mpeg audio-flac audio-x-wav audio-ogg application-ogg audio-x-mpegurl'),
 'video-x-generic': (rr(38, 47, 52, 40, 8) + pa('M58 58v18a2.500 2.500 0 0 0 3.800 2.100l14-9a2.500 2.500 0 0 0 0-4.200l-14-9A2.500 2.500 0 0 0 58 58z', '{H}'), '', True, 'video-mp4 video-x-matroska video-webm'),
 'package-x-generic': (rr(40, 44, 48, 13, 4.5) + pa('M43 61h42v20a6 6 0 0 1-6 6H49a6 6 0 0 1-6-6z') + rr(57, 67, 14, 5, 2.5, '{H}'), '', False, 'application-zip application-x-tar application-x-compressed-tar application-x-7z-compressed application-x-rar application-vnd.rar application-gzip application-x-xz-compressed-tar application-x-zstd-compressed-tar application-x-archive application-x-alpm-package application-x-rpm application-x-deb application-vnd.debian.binary-package application-vnd.flatpak application-vnd.appimage application-x-iso9660-appimage'),
 'application-pdf': (st('M42 46h26M42 58h44M42 70h36', 5), 'PDF', False, 'application-x-pdf application-postscript application-epub+zip'),
 'x-office-document': (st('M42 50h44M42 62h44', 5) + rr(42, 73, 20, 20, 4) + st('M70 76h16M70 88h10', 5), '', False, 'application-vnd.openxmlformats-officedocument.wordprocessingml.document application-msword application-vnd.oasis.opendocument.text application-rtf'),
 'x-office-spreadsheet': (rr(40, 46, 48, 44, 6) + st('M40 60h48M40 75h48M56 46v44M72 46v44', 3.4, '{HS}'), '', False, 'application-vnd.openxmlformats-officedocument.spreadsheetml.sheet application-vnd.ms-excel application-vnd.oasis.opendocument.spreadsheet text-csv'),
 'x-office-presentation': (rr(38, 48, 52, 34, 5) + st('M64 82v9M54 94l10-6 10 6', 4) + st('M50 72V63M60 72V57M70 72v-6', 5, '{HS}'), '', False, 'application-vnd.openxmlformats-officedocument.presentationml.presentation application-vnd.ms-powerpoint application-vnd.oasis.opendocument.presentation'),
 'font-x-generic': (st('M42 86l19-42h3l19 42M49 72h27', 7), '', False, 'application-x-font-ttf font-ttf font-otf application-x-font-otf application-x-font-type1'),
 'application-x-executable': (gear(64, 66, 22), '', True, 'application-x-sharedlib application-x-object application-x-desktop application-octet-stream-executable'),
 'application-x-ms-dos-executable': (rr(38, 42, 52, 36, 6) + pa('M38 52h52', '{HS}', 'stroke-width="3"') + ci(45, 47.3, 1.9, '{H}') + ci(51, 47.3, 1.9, '{H}') + pa('M59 57.500v13a1.800 1.800 0 0 0 2.700 1.500l10-6.500a1.800 1.800 0 0 0 0-3l-10-6.500a1.800 1.800 0 0 0-2.700 1.500z', '{H}'), 'EXE', True, 'application-x-msdownload application-vnd.microsoft.portable-executable application-x-dosexec application-x-msi application-x-ms-shortcut'),
 'application-x-cd-image': (ci(64, 66, 23) + ci(64, 66, 8, '{H}') + ci(64, 66, 3.6), '', True, 'application-x-iso9660-image application-vnd.efi.iso application-x-raw-disk-image'),
 'unknown': (st('M54 56a10.500 10.500 0 1 1 15.500 9.200C66 67.200 64 69 64 73', 6.5) + ci(64, 84, 4.3), '', False, 'application-octet-stream application-x-generic text-x-preview'),
}

# ---------- things you plug in
def device(body):
    return ('<svg xmlns="http://www.w3.org/2000/svg" width="128" height="128" viewBox="0 0 128 128"><defs><linearGradient id="a" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#d9d9df"/><stop offset="1" stop-color="#8b8b94"/></linearGradient><linearGradient id="d" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#55555c"/><stop offset="1" stop-color="#1c1c1f"/></linearGradient></defs>'
            + body.replace('{A}', 'fill="url(#a)"').replace('{D}', 'fill="url(#d)"').replace('{W}', 'fill="#ffffff"') + '</svg>')
SH = '<ellipse cx="64" cy="{y}" rx="{r}" ry="4" fill="#000000" fill-opacity="0.13"/>'
RIML = '<path d="{d}" fill="none" stroke="#ffffff" stroke-opacity="0.75" stroke-width="2" stroke-linecap="round"/>'
def shd(y, r): return SH.format(y=y, r=r)
def rim(d): return RIML.format(d=d)
DEVICES = {
 'drive-harddisk': (shd(112, 40) + rr(22, 18, 84, 90, 14, '{A}') + rim('M24 32a12 12 0 0 1 12-12h56a12 12 0 0 1 12 12') + ci(64, 55, 27, '{D}') + ci(64, 55, 8, '{A}') + rr(34, 92, 28, 5, 2.5, '{D}') + ci(93, 94.5, 3.5, '{W}'), 'drive-harddisk-system drive-harddisk-solidstate drive-harddisk-ieee1394 disk-quota drive-multidisk'),
 'drive-removable-media': (shd(114, 26) + rr(48, 12, 32, 24, 4, '{A}') + rr(54, 19, 7, 8, 1.5, '{D}') + rr(67, 19, 7, 8, 1.5, '{D}') + rr(38, 34, 52, 77, 14, '{D}') + rim('M40 48a12 12 0 0 1 12-12h24a12 12 0 0 1 12 12') + ci(64, 92, 4.5, '{W}'), 'drive-removable-media-usb media-removable drive-harddisk-usb media-flash media-flash-sd-mmc drive-removable-media-usb-pendrive'),
 'drive-optical': (shd(114, 38) + ci(64, 62, 48, '{A}') + rim('M22 46a46 46 0 0 1 40-30') + ci(64, 62, 17, '{D}') + ci(64, 62, 7, '{W}'), 'media-optical media-optical-dvd media-optical-audio drive-cdrom'),
 'computer': (shd(114, 30) + rr(12, 18, 104, 70, 11, '{D}') + rr(18, 24, 92, 58, 6, '{A}') + rim('M20 30a4 4 0 0 1 4-4h80a4 4 0 0 1 4 4') + pa('M52 88h24l4 18H48z', '{A}') + rr(38, 104, 52, 7, 3.5, '{D}'), 'video-display user-info-computer computer-app video-display-app system org.gnome.Computer'),
 'computer-laptop': (shd(104, 50) + rr(22, 26, 84, 58, 9, '{D}') + rr(28, 32, 72, 46, 5, '{A}') + rim('M30 37a4 4 0 0 1 4-4h60a4 4 0 0 1 4 4') + pa('M10 86h108v4a11 11 0 0 1-11 11H21a11 11 0 0 1-11-11z', '{A}') + rr(52, 86, 24, 5, 2.5, '{D}'), 'laptop'),
 'phone': (shd(118, 24) + rr(36, 10, 56, 106, 14, '{D}') + rr(41, 15, 46, 96, 10, '{A}') + rr(56, 19, 16, 5, 2.5, '{D}') + rr(54, 103, 20, 3.5, 1.7, '{D}'), 'smartphone phone-apple-iphone multimedia-player-phone pda'),
 'input-mouse': (shd(117, 26) + rr(34, 14, 60, 100, 30, '{A}') + rim('M36 44a28 28 0 0 1 56 0') + rr(59, 32, 10, 22, 5, '{D}'), 'preferences-desktop-mouse preferences-desktop-peripherals input-tablet-mouse'),
 'input-keyboard': (shd(98, 50) + rr(10, 34, 108, 62, 13, '{D}') + rim('M12 46a11 11 0 0 1 11-10h82a11 11 0 0 1 11 10') + ''.join(rr(20 + i * 15.2, 45 + r * 14, 11.5, 10, 3, '{A}') for r in range(2) for i in range(6)) + rr(20, 73, 12, 11, 3, '{A}') + rr(36, 73, 56, 11, 3, '{A}') + rr(96, 73, 12, 11, 3, '{A}'), 'preferences-desktop-keyboard input-keyboard-virtual keyboard fcitx fcitx5 preferences-desktop-locale org.fcitx.Fcitx5'),
 'input-gaming': (shd(108, 46) + pa('M38 32h52a30 30 0 0 1 29 37l-5 23a13 13 0 0 1-23 5L80 82H48L37 97a13 13 0 0 1-23-5L9 69a30 30 0 0 1 29-37z', '{D}') + rim('M14 54a28 28 0 0 1 24-20h52a28 28 0 0 1 24 20') + rr(31, 57, 24, 7.5, 3.7, '{A}') + rr(39.2, 48.8, 7.5, 24, 3.7, '{A}') + ci(80, 66, 5, '{A}') + ci(93, 56, 5, '{A}'), 'gamepad input-joystick'),
 'audio-headphones': (shd(114, 34) + '<path d="M22 78V64a42 42 0 0 1 84 0v14" fill="none" stroke="url(#d)" stroke-width="11" stroke-linecap="round"/>' + rr(12, 68, 28, 42, 12, '{A}') + rr(88, 68, 28, 42, 12, '{A}') + rim('M15 78a10 10 0 0 1 10-8M91 78a10 10 0 0 1 10-8'), 'audio-headset audio-headset-app'),
 'audio-speakers': (shd(115, 30) + rr(30, 12, 68, 100, 15, '{D}') + rim('M32 27a13 13 0 0 1 13-13h38a13 13 0 0 1 13 13') + ci(64, 38, 11, '{A}') + ci(64, 38, 4.5, '{D}') + ci(64, 78, 23, '{A}') + ci(64, 78, 9, '{D}'), 'audio-card multimedia-player audio-speaker-center'),
 'audio-input-microphone': (shd(117, 24) + rr(44, 10, 40, 62, 20, '{A}') + rim('M46 30a18 18 0 0 1 36 0') + '<path d="M28 56a36 34 0 0 0 72 0M64 92v18M46 112h36" fill="none" stroke="url(#d)" stroke-width="8" stroke-linecap="round"/>', 'audio-input-microphone-app'),
 'camera-photo': (shd(108, 46) + pa('M46 26h36l8 13h14a14 14 0 0 1 14 14v40a14 14 0 0 1-14 14H24a14 14 0 0 1-14-14V53a14 14 0 0 1 14-14h14z', '{D}') + rim('M12 52a12 12 0 0 1 12-11h15l8-13h34l8 13h15a12 12 0 0 1 12 11') + ci(64, 71, 25, '{A}') + ci(64, 71, 15, '{D}') + ci(58, 65, 4, '{W}', 'fill-opacity="0.8"'), 'camera-web camera-video camera'),
 'printer': (shd(110, 46) + rr(34, 12, 60, 34, 6, '{W}', 'stroke="#a9a9b2" stroke-width="1.8"') + rr(12, 38, 104, 52, 14, '{D}') + rim('M14 51a12 12 0 0 1 12-11h76a12 12 0 0 1 12 11') + rr(32, 72, 64, 38, 5, '{A}') + ci(100, 54, 4, '{W}'), 'printer-network document-print-device preferences-desktop-printer scanner'),
 'battery': (shd(114, 24) + rr(50, 10, 28, 12, 4, '{A}') + rr(36, 18, 56, 94, 13, '{D}') + rr(43, 46, 42, 59, 7, '{A}') + pa('M67 53L52 79h11l-3 20 16-27H65z', '{D}'), 'preferences-system-power ac-adapter preferences-system-power-management gnome-power-manager uninterruptible-power-supply'),
 'network-wired': (shd(108, 36) + rr(22, 24, 84, 78, 14, '{D}') + rim('M24 38a12 12 0 0 1 12-12h56a12 12 0 0 1 12 12') + pa('M38 40h52v36H78v12H50V76H38z', '{A}') + rr(46, 40, 5, 14, 1, '{D}') + rr(56, 40, 5, 14, 1, '{D}') + rr(67, 40, 5, 14, 1, '{D}') + rr(77, 40, 5, 14, 1, '{D}'), 'network-card network-modem network-wired-app'),
}

def link(folder, target, names):
    for n in names:
        p = os.path.join(folder, n + '.svg')
        if n != target and not os.path.lexists(p): os.symlink(target + '.svg', p)

def main():
    for d in ('apps', 'places', 'mimetypes', 'devices'):
        shutil.rmtree(os.path.join(OUT, d), ignore_errors=True); os.makedirs(os.path.join(OUT, d))
    count = 0
    def put(kind, name, svg, names=()):
        nonlocal count
        with open(os.path.join(OUT, kind, name + '.svg'), 'w') as f: f.write(svg)
        link(os.path.join(OUT, kind), name, names); count += 1
    for g, (body, tone) in G.items():
        names = [n for i, n in enumerate(APPS[g].split()) if i == 0 or not n.endswith(('-app', '-generic', '-tweaks', '.app-network', '-gnome'))]
        put('apps', names[0], tile(body.replace('{X}', TONES[tone][1 if tone != 'snow' else 0]), tone), names[1:])
    for p, names in PLACES.items():
        n = names.split(); put('places', n[0], folder(FS[p]), n[1:])
    put('places', 'folder-open', folder('', True), ['folder-drag-accept', 'folder-visiting'])
    put('places', 'user-trash', trash(False), ['trash-empty', 'user-trash-empty', 'gnome-fs-trash-empty'])
    put('places', 'user-trash-full', trash(True), ['trash-full', 'gnome-fs-trash-full'])
    for m, (sym, label, dark, names) in MIMES.items(): put('mimetypes', m, sheet(sym, label, dark), names.split())
    for d, (body, names) in DEVICES.items(): put('devices', d, device(body), names.split())

    def index(name, inherits):
        s = f'[Icon Theme]\nName={name}\nComment=LoDE\'s own icons and mouse pointer: black, silver and white\nInherits={inherits}\nExample=folder\nDirectories=apps,places,mimetypes,devices\n'
        for d, c in (('apps', 'Applications'), ('places', 'Places'), ('mimetypes', 'MimeTypes'), ('devices', 'Devices')):
            s += f'\n[{d}]\nContext={c}\nSize=64\nMinSize=16\nMaxSize=512\nType=Scalable\n'
        return s
    with open(os.path.join(OUT, 'index.theme'), 'w') as f: f.write(index('Lona', 'Colloid-Grey-Light,Colloid-Grey,Adwaita,hicolor'))
    shutil.rmtree(DARK, ignore_errors=True); os.makedirs(DARK)
    with open(os.path.join(DARK, 'index.theme'), 'w') as f: f.write(index('Lona-dark', 'Colloid-Grey-Dark,Colloid-Grey,Adwaita,hicolor'))
    for d in ('apps', 'places', 'mimetypes', 'devices'): os.symlink('../Lona/' + d, os.path.join(DARK, d))
    total = sum(len(os.listdir(os.path.join(OUT, d))) for d in ('apps', 'places', 'mimetypes', 'devices'))
    print(f'drew {count} icons, {total} names')

if __name__ == '__main__':
    main()
