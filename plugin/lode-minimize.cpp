// lode-minimize: makes the minimise (–) button inside apps work in LoDE.
//
// Hyprland reads an app's request to be fullscreen or maximised, but drops its request to be minimised.
// This plugin watches those requests and, for a minimise, sends Hyprland's own "window.minimize" event,
// which LoDE's config already answers by moving the window to its hidden workspace.
#include <hyprland/src/plugins/PluginAPI.hpp>
#include <hyprland/src/desktop/view/window/Window.hpp>
#include <hyprland/src/event/EventBus.hpp>

using Desktop::View::CWindow;
using Desktop::View::SBackendStateRequest;

static HANDLE         g_handle = nullptr;
static CFunctionHook* g_hook   = nullptr;

using UpdateStateFn = void (*)(CWindow*, const SBackendStateRequest&);

static void onUpdateState(CWindow* window, const SBackendStateRequest& request) {
    reinterpret_cast<UpdateStateFn>(g_hook->m_original)(window, request);   // fullscreen and maximise, as before

    if (request.minimized.value_or(false)) {
        if (const auto self = window->m_self.lock())
            Event::bus()->m_events.window.minimize.emit(self, true);
    }
}

APICALL EXPORT std::string PLUGIN_API_VERSION() {
    return HYPRLAND_API_VERSION;
}

APICALL EXPORT PLUGIN_DESCRIPTION_INFO PLUGIN_INIT(HANDLE handle) {
    g_handle = handle;

    // built for a different Hyprland: refuse to load instead of crashing
    if (std::string(__hyprland_api_get_hash()) != std::string(__hyprland_api_get_client_hash()))
        throw std::runtime_error("[lode-minimize] built for another Hyprland version, run LoDE's install.sh again");

    for (const auto& fn : HyprlandAPI::findFunctionsByName(handle, "onUpdateState")) {
        if (fn.demangled.find("CWindow::onUpdateState") == std::string::npos)
            continue;
        g_hook = HyprlandAPI::createFunctionHook(handle, fn.address, reinterpret_cast<void*>(&onUpdateState));
        break;
    }
    if (!g_hook || !g_hook->hook())
        throw std::runtime_error("[lode-minimize] couldn't find the place to hook in this Hyprland version");

    return {"lode-minimize", "Makes the minimise button inside apps work in LoDE", "LoDE", "1.0"};
}

APICALL EXPORT void PLUGIN_EXIT() {}
