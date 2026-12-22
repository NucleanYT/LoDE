// lode-minimize: makes the minimise (–) button inside apps work in LoDE.
//
// When an app asks to be minimised, Hyprland passes the request on to the window, which only acts on
// fullscreen and maximise and drops the rest. This plugin listens to those same requests on every window
// and, for a minimise, sends Hyprland's own "window.minimize" event, which LoDE's config answers by moving
// the window to its hidden workspace (the same thing the taskbar does).
//
// It only listens (no hooks into Hyprland's code), so it keeps working even when Hyprland was built in a way
// that merges functions together.
#include <hyprland/src/plugins/PluginAPI.hpp>
#include <hyprland/src/desktop/view/window/Window.hpp>
#include <hyprland/src/desktop/state/WindowState.hpp>
#include <hyprland/src/event/EventBus.hpp>
#include <cstdlib>
#include <fstream>
#include <unordered_map>

using Desktop::View::CWindow;
using Desktop::View::SBackendStateRequest;

static HANDLE                                                       g_handle = nullptr;
static std::unordered_map<CWindow*, Hyprutils::Signal::CHyprSignalListener> g_watch;
static Hyprutils::Signal::CHyprSignalListener                       g_onOpen, g_onClose;

// written down next to the config's own line, to see where a minimise gets lost
static void note(const std::string& what) {
    const char*       st   = std::getenv("XDG_STATE_HOME");
    const char*       home = std::getenv("HOME");
    const std::string dir  = st ? std::string(st) : std::string(home ? home : "/tmp") + "/.local/state";
    std::ofstream(dir + "/lode/minimize-events", std::ios::app) << "plugin: " << what << "\n";
}

static void watch(PHLWINDOW window) {
    if (!window || g_watch.contains(window.get()))
        return;
    PHLWINDOWREF ref = window;
    g_watch[window.get()] = window->backend().m_events.stateRequest.listen([ref](const SBackendStateRequest& request) {
        if (!request.minimized.value_or(false))
            return;
        if (const auto self = ref.lock()) {
            note("an app asked to minimise");
            Event::bus()->m_events.window.minimize.emit(self, true);
        }
    });
}

APICALL EXPORT std::string PLUGIN_API_VERSION() {
    return HYPRLAND_API_VERSION;
}

APICALL EXPORT PLUGIN_DESCRIPTION_INFO PLUGIN_INIT(HANDLE handle) {
    g_handle = handle;

    // built for a different Hyprland: refuse to load instead of crashing
    if (std::string(__hyprland_api_get_hash()) != std::string(__hyprland_api_get_client_hash()))
        throw std::runtime_error("[lode-minimize] built for another Hyprland version, run LoDE's install.sh again");

    for (const auto& w : Desktop::windowState()->windows())
        watch(w);
    g_onOpen  = Event::bus()->m_events.window.open.listen([](PHLWINDOW w) { watch(w); });
    g_onClose = Event::bus()->m_events.window.close.listen([](PHLWINDOW w) { g_watch.erase(w.get()); });

    note("loaded, watching " + std::to_string(g_watch.size()) + " windows");
    return {"lode-minimize", "Makes the minimise button inside apps work in LoDE", "LoDE", "2.0"};
}

APICALL EXPORT void PLUGIN_EXIT() {
    g_onOpen.reset();
    g_onClose.reset();
    g_watch.clear();
}
