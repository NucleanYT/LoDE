-- LoDE session for Hyprland (0.55 or newer, Lua config).
-- Your own changes belong in ~/.config/lode/user.lua, which is loaded last.

local home   = os.getenv("HOME")
local shell  = os.getenv("LODE_SHELL") or (home .. "/.local/share/lode/shell")
local ipc    = "qs -p '" .. shell .. "' ipc call lode "
local conf   = (os.getenv("XDG_CONFIG_HOME") or (home .. "/.config")) .. "/lode"
local GAP    = 8
local HIDDEN = "special:lode-minimized"

local function first(...)   -- first installed program from a list
    for _, name in ipairs({ ... }) do
        local p = io.popen("command -v " .. name .. " 2>/dev/null")
        local out = p and p:read("*l")
        if p then p:close() end
        if out and out ~= "" then return name end
    end
end

lode = {                    -- change these in user.lua if you like
    terminal = first("kitty", "ghostty", "foot", "alacritty", "konsole", "gnome-terminal") or "xterm",
    files    = first("nautilus", "dolphin", "thunar", "nemo", "pcmanfm") or "nautilus",
}

hl.monitor({ output = "", mode = "preferred", position = "auto", scale = "auto" })

-- LoDE's own pointer, Lona (Settings → Mouse pointer can change it; that goes in system.lua, read later)
hl.env("XCURSOR_THEME", "Lona")
hl.env("XCURSOR_SIZE", "24")
hl.env("HYPRCURSOR_THEME", "Lona")
hl.env("HYPRCURSOR_SIZE", "24")
hl.env("QT_QPA_PLATFORM", "wayland;xcb")
hl.env("ELECTRON_OZONE_PLATFORM_HINT", "auto")

hl.on("hyprland.start", function()
    hl.exec_cmd("qs -p '" .. shell .. "'")
    hl.exec_cmd("command -v hyprpolkitagent >/dev/null && hyprpolkitagent || /usr/lib/hyprpolkitagent/hyprpolkitagent")
end)

---------------- look ----------------
hl.config({
    general = {
        gaps_in = 4, gaps_out = GAP, border_size = 1,
        col = { active_border = "rgba(1d1d1fff)", inactive_border = "rgba(86868baa)" },
        resize_on_border = true, extend_border_grab_area = 12,
        layout = "dwindle",
        snap = { enabled = true, window_gap = GAP, monitor_gap = GAP },
    },
    decoration = {
        rounding = 18, rounding_power = 2.4,
        shadow = { enabled = true, range = 28, render_power = 3, color = "rgba(00000055)" },
        blur   = { enabled = true, size = 8, passes = 2 },
    },
    animations = { enabled = true },
    cursor = { no_warps = true },   -- never move the mouse by itself
    misc = {
        disable_hyprland_logo = true, disable_splash_rendering = true, force_default_wallpaper = 0,
        background_color = "rgb(1d1d1f)", focus_on_activate = true,
        disable_xdg_env_checks = true,   -- the desktop is called LoDE on purpose, so no warning about it at login
    },
    input = {
        kb_layout = "us",
        follow_mouse = 2,   -- click a window to focus it, like Windows
        touchpad = { natural_scroll = true },
    },
})

local major, minor = tostring(hl.version()):match("(%d+)%.(%d+)")
local function since(n) return tonumber(major or 0) > 0 or tonumber(minor or 0) >= n end

hl.curve("lode",    { type = "bezier", points = { {0.32, 0.72}, {0, 1} } })
hl.curve("lodeOut", { type = "bezier", points = { {0.4, 0},     {0.9, 0.6} } })
hl.animation({ leaf = "windowsOut",  enabled = true, speed = 2,   bezier = "lodeOut", style = "popin 88%" })
hl.animation({ leaf = "fadeIn",      enabled = true, speed = 2,   bezier = "lode" })
hl.animation({ leaf = "fadeOut",     enabled = true, speed = 1.8, bezier = "lodeOut" })
hl.animation({ leaf = "fade",        enabled = true, speed = 2.4, bezier = "lode" })
if since(56) then
    -- real springs: "response" is how quick (seconds), "damping" 1 never swings past the end
    local function spring(name, response, damping)
        local w = 2 * math.pi / response
        local c = 2 * damping * w
        hl.curve(name, { type = "spring", mass = 1, stiffness = w * w, damping = c, dampening = c })
    end
    spring("lodePop",   0.40, 0.72)
    spring("lodeGlide", 0.42, 0.86)
    spring("lodeSlide", 0.52, 0.90)
    hl.animation({ leaf = "windowsIn",   enabled = true, speed = 3, spring = "lodePop", style = "popin 78%" })
    hl.animation({ leaf = "windowsMove", enabled = true, speed = 3, spring = "lodeGlide" })
    hl.animation({ leaf = "workspaces",  enabled = true, speed = 3, spring = "lodeSlide", style = "slide" })
else
    hl.animation({ leaf = "windowsIn",   enabled = true, speed = 4, bezier = "lode", style = "popin 78%" })
    hl.animation({ leaf = "windowsMove", enabled = true, speed = 4, bezier = "lode" })
    hl.animation({ leaf = "workspaces",  enabled = true, speed = 4.5, bezier = "lode", style = "slide" })
end
hl.animation({ leaf = "specialWorkspace", enabled = true, speed = 2.5, bezier = "lode", style = "fade" })

hl.layer_rule({ name = "lode-shell", match = { namespace = "lode-.*" }, no_anim = true })
hl.layer_rule({ name = "lode-blur",  match = { namespace = "lode-(bar|start|quick|calendar|toasts)" }, blur = true, ignore_alpha = 0.5 })

---------------- windows float, like on Windows ----------------
hl.window_rule({ name = "lode-float", match = { class = ".*" }, float = true, center = true })
hl.window_rule({
    name = "fix-xwayland-drags", no_focus = true,
    match = { class = "^$", title = "^$", xwayland = true, float = true, fullscreen = false, pin = false },
})

---------------- minimise ----------------
-- Hyprland has no minimise of its own, so LoDE parks windows on a hidden workspace.
local parked = {}           -- newest last, so Win+D can bring them back

local function is_parked(w) return w and w.workspace and w.workspace.special end

local flying = {}           -- windows on their way: address -> "min" or "back"
lode.animate = true         -- Settings → Personalize → Animations

local function hide(w)
    if not w or is_parked(w) then return end
    parked[#parked + 1] = w.address
    hl.dispatch(hl.dsp.window.move({ window = w, workspace = HIDDEN, follow = false }))
end

local function show(w)
    if not w then return end
    for i = #parked, 1, -1 do if parked[i] == w.address then table.remove(parked, i) end end
    local ws = hl.get_active_workspace()
    if is_parked(w) and ws then
        hl.dispatch(hl.dsp.window.move({ window = w, workspace = ws, follow = false }))
    end
    hl.dispatch(hl.dsp.focus({ window = w }))
    hl.dispatch(hl.dsp.window.alter_zorder({ window = w, mode = "top" }))
end

-- The taskbar lets a picture of the window fly to its button or back (shell/WindowFx.qml) and then calls lode.hide or
-- lode.show. If it doesn't answer in time, the window just goes.
local function land(address, way, action)
    if flying[address] ~= way then return end
    flying[address] = nil
    action(hl.get_window("address:" .. address))
end
local function fly(w, way, action, patience)
    if not lode.animate or not w.at or not w.size then action(w) return end
    local a = w.address
    flying[a] = way
    hl.dispatch(hl.dsp.event(string.format("lode:%s,%s,%d,%d,%d,%d", way, (a:gsub("^0x", "")), math.floor(w.at.x), math.floor(w.at.y), math.floor(w.size.x), math.floor(w.size.y))))
    hl.timer(function() land(a, way, action) end, { timeout = patience, type = "oneshot" })
end
function lode.hide(address) land(address, "min", hide)  return hl.dsp.no_op() end
function lode.show(address) land(address, "back", show) return hl.dsp.no_op() end

local function minimize(w)
    if not w or is_parked(w) or flying[w.address] then return end
    fly(w, "min", hide, 220)
end
local function restore(w)
    if not w or flying[w.address] then return end
    if is_parked(w) then fly(w, "back", show, 700) else show(w) end
end

-- Each minimise request from an app is written down, so a problem can be tracked: ~/.local/state/lode/minimize-events
function lode.note_minimize(w, on)
    pcall(function()
        local f = io.open((os.getenv("XDG_STATE_HOME") or (home .. "/.local/state")) .. "/lode/minimize-events", "a")
        if f then f:write(os.date("%H:%M:%S"), " ", tostring(w and w.class), " ", tostring(on), "\n"); f:close() end
    end)
end

-- Hyprland 0.57 added an event for an app's own minimise button.
-- (older Hyprland doesn't know the event, and asking for it would be a config error)
if since(57) then
    hl.on("window.minimize", function(w, on)
        lode.note_minimize(w, on)
        -- the plugin always sends "minimise"; only an explicit false means "bring it back"
        if on == false or on == 0 then restore(w) else minimize(w) end
    end)
end

-- The taskbar calls these through "hyprctl dispatch", which expects a dispatcher back.
function lode.minimize(address) minimize(hl.get_window("address:" .. address)) return hl.dsp.no_op() end
function lode.restore(address)  restore(hl.get_window("address:" .. address))  return hl.dsp.no_op() end

local desk = {}             -- windows hidden by Win+D
local function show_desktop()
    local ws, n = hl.get_active_workspace(), 0
    if not ws then return end
    local now = {}
    for _, w in pairs(hl.get_windows()) do
        if w.mapped and not is_parked(w) and w.workspace and w.workspace.id == ws.id then
            now[#now + 1] = w.address; n = n + 1
        end
    end
    if n > 0 then
        desk = now
        for _, a in ipairs(now) do minimize(hl.get_window("address:" .. a)) end
    else
        for _, a in ipairs(desk) do
            local w = hl.get_window("address:" .. a)
            if w then restore(w) end
        end
        desk = {}
    end
end

---------------- snapping ----------------
local function area(m)      -- usable screen space, in logical pixels
    local w, h = m.width, m.height
    if m.transform % 2 == 1 then w, h = h, w end
    local r = m.reserved
    return m.x + r.left + GAP, m.y + r.top + GAP,
           w / m.scale - r.left - r.right - 2 * GAP, h / m.scale - r.top - r.bottom - 2 * GAP
end

-- out of maximised, or out of F11's full screen (Hyprland's 2)
local function unfill(w)
    hl.dispatch(hl.dsp.window.fullscreen({ window = w, mode = w.fullscreen >= 2 and "fullscreen" or "maximized", action = "unset" }))
end

local before = {}           -- size and place before a snap

local function snap(side)
    local w = hl.get_active_window()
    if not w or not w.monitor then return end
    if not w.floating then                        -- tiled: swap places with the window on that side
        hl.dispatch(hl.dsp.window.move({ window = w, direction = side }))
        return
    end
    if w.fullscreen ~= 0 then unfill(w) end
    if not before[w.address] then before[w.address] = { w.at.x, w.at.y, w.size.x, w.size.y } end
    local x, y, W, H = area(w.monitor)
    local half = math.floor((W - GAP) / 2)
    if side == "right" then x = x + W - half end
    hl.dispatch(hl.dsp.window.resize({ window = w, x = half, y = math.floor(H) }))
    hl.dispatch(hl.dsp.window.move({ window = w, x = math.floor(x), y = math.floor(y) }))
end

local function maximize()
    local w = hl.get_active_window()
    if w then hl.dispatch(hl.dsp.window.fullscreen({ window = w, mode = "maximized", action = "set" })) end
end

local function down()       -- full screen or maximised -> snapped -> normal -> minimised
    local w = hl.get_active_window()
    if not w then return end
    local b = before[w.address]
    if w.fullscreen ~= 0 then
        unfill(w)
    elseif b then
        hl.dispatch(hl.dsp.window.resize({ window = w, x = b[3], y = b[4] }))
        hl.dispatch(hl.dsp.window.move({ window = w, x = b[1], y = b[2] }))
        before[w.address] = nil
    else
        minimize(w)
    end
end

hl.on("window.close", function(w) before[w.address] = nil end)

---------------- keys ----------------
hl.bind("SUPER + SUPER_L", hl.dsp.exec_cmd(ipc .. "start"), { release = true, description = "Start menu" })
hl.bind("SUPER + E",      function() hl.exec_cmd(lode.files) end,    { description = "Files" })
hl.bind("SUPER + Return", function() hl.exec_cmd(lode.terminal) end, { description = "Terminal" })
hl.bind("SUPER + D",      show_desktop, { description = "Show the desktop" })
hl.bind("SUPER + L",      hl.dsp.exec_cmd("command -v hyprlock >/dev/null && ls ~/.config/hypr/hyprlock.* >/dev/null 2>&1 && hyprlock"), { description = "Lock" })
hl.bind("SUPER + left",   function() snap("left") end)
hl.bind("SUPER + right",  function() snap("right") end)
hl.bind("SUPER + up",     maximize)
hl.bind("SUPER + down",   down)
hl.bind("ALT + F4",       hl.dsp.window.close())
hl.bind("SUPER + A",      hl.dsp.exec_cmd(ipc .. "quick"), { description = "Quick settings" })
hl.bind("SUPER + N",      hl.dsp.exec_cmd(ipc .. "calendar"), { description = "Calendar" })
hl.bind("SUPER + T",      hl.dsp.exec_cmd(ipc .. "tiling"), { description = "Tiling on or off" })
hl.bind("SUPER + V",      hl.dsp.window.float({ action = "toggle" }), { description = "Float or tile this window" })
hl.bind("F11",            hl.dsp.window.fullscreen({ mode = "fullscreen", action = "toggle" }))
hl.bind("ALT + Tab", function()
    hl.dispatch(hl.dsp.window.cycle_next())
    hl.dispatch(hl.dsp.window.alter_zorder({ mode = "top" }))
end)
hl.bind("SUPER + W", hl.dsp.exec_cmd(ipc .. "wallpaper"), { description = "Next wallpaper" })
hl.bind("CTRL + ALT + Delete", hl.dsp.exec_cmd(ipc .. "start"))
hl.bind("Print", hl.dsp.exec_cmd([[sh -c 'mkdir -p ~/Pictures && grim ~/Pictures/screenshot-$(date +%Y%m%d-%H%M%S).png']]))
hl.bind("SUPER + SHIFT + S", hl.dsp.exec_cmd([[sh -c 'mkdir -p ~/Pictures && grim -g "$(slurp)" - | tee ~/Pictures/screenshot-$(date +%Y%m%d-%H%M%S).png | wl-copy']]))
-- a way out if the taskbar ever fails to start
hl.bind("SUPER + SHIFT + Q", hl.dsp.exit(), { description = "Log out" })

for i = 1, 9 do
    hl.bind("SUPER + " .. i,         hl.dsp.focus({ workspace = i }))
    hl.bind("SUPER + SHIFT + " .. i, hl.dsp.window.move({ workspace = i }))
end

hl.bind("SUPER + mouse:272", hl.dsp.window.drag(),   { mouse = true })
hl.bind("SUPER + mouse:273", hl.dsp.window.resize(), { mouse = true })

local held = { locked = true, repeating = true }
hl.bind("XF86AudioRaiseVolume",  hl.dsp.exec_cmd("wpctl set-volume -l 1 @DEFAULT_AUDIO_SINK@ 5%+"), held)
hl.bind("XF86AudioLowerVolume",  hl.dsp.exec_cmd("wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-"), held)
hl.bind("XF86AudioMute",         hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle"), { locked = true })
hl.bind("XF86MonBrightnessUp",   hl.dsp.exec_cmd("brightnessctl set 5%+"), held)
hl.bind("XF86MonBrightnessDown", hl.dsp.exec_cmd("brightnessctl set 5%-"), held)
-- the keyboard's light. Newer kernels answer these keys themselves on ASUS laptops and don't pass them on, so nothing happens twice
local keylight = "sh '" .. shell .. "/../tools/lode-keylight.sh' "
hl.bind("XF86KbdBrightnessUp",   hl.dsp.exec_cmd(keylight .. "up"), held)
hl.bind("XF86KbdBrightnessDown", hl.dsp.exec_cmd(keylight .. "down"), held)
hl.bind("XF86KbdLightOnOff",     hl.dsp.exec_cmd(keylight .. "cycle"), { locked = true })
hl.bind("XF86AudioPlay",         hl.dsp.exec_cmd("playerctl play-pause"), { locked = true })
hl.bind("XF86AudioNext",         hl.dsp.exec_cmd("playerctl next"), { locked = true })
hl.bind("XF86AudioPrev",         hl.dsp.exec_cmd("playerctl previous"), { locked = true })

---------------- tiling ----------------
-- Off: every window floats, like on Windows. On: windows share the screen side by side.
-- Win + T switches; the Settings app saves the choice in system.lua, which calls lode.set_tiling.
lode.tiling = false
lode.app_minimize = true      -- the plugin that makes the minimise button inside apps work (see plugin/)
local started = false
hl.on("hyprland.start", function()
    hl.exec_cmd("rm -f '" .. (os.getenv("XDG_STATE_HOME") or (home .. "/.local/state")) .. "/lode/minimize-events'")   -- a fresh list every login
    started = true
    if lode.app_minimize then hl.exec_cmd("sh '" .. shell .. "/../plugin/lode-plugin.sh'") end
end)
function lode.set_tiling(on)
    lode.tiling = on and true or false
    hl.window_rule({ name = "lode-float", enabled = not lode.tiling, match = { class = ".*" }, float = true, center = true })
    if not started then return end
    for _, w in pairs(hl.get_windows()) do      -- windows already open follow too
        if w.mapped and not is_parked(w) and w.floating == lode.tiling then
            hl.dispatch(hl.dsp.window.float({ window = w, action = lode.tiling and "unset" or "set" }))
        end
    end
end

---------------- keyboard and mouse from the Settings app ----------------
local system = conf .. "/system.lua"
local function load_system()
    local f = io.open(system)
    if f then f:close(); dofile(system) end
end
local user = conf .. "/user.lua"
-- Settings calls this to apply a change right away. user.lua then runs again, so your own values keep the last word;
-- its keys, events and programs are left out this time, or they would be there twice.
function lode.apply()
    started = true
    load_system()
    local nothing = function() end
    local quiet = setmetatable({ bind = nothing, unbind = nothing, on = nothing, exec_cmd = nothing, dispatch = nothing, timer = nothing }, { __index = hl })
    local run = loadfile(user, "t", setmetatable({ hl = quiet }, { __index = _G, __newindex = _G }))
    if run then pcall(run) end
    return hl.dsp.no_op()
end
function lode.screen(on) return hl.dsp.dpms({ action = on and "on" or "off" }) end   -- for turning the screen off when idle
load_system()

---------------- your own settings ----------------
local f = io.open(user)
if f then f:close(); dofile(user) end
