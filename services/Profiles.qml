pragma Singleton

import QtQuick
import Quickshell
import qs.config
import qs.core

// Profiles: a few settings switched together, and back when the profile
// ends.
//   game     game mode (performance, silent, no animations, awake)
//   work     balanced power, notifications on, no game mode
//   present  silent, stays awake, desktop widgets hidden
Singleton {
    id: root

    readonly property string active: Config.tools.profile ?? ""
    readonly property var list: ["game", "work", "present"]
    // Presenting hides the desktop widgets without touching the Show
    // widgets setting, so a restart in the middle cannot leave them off.
    readonly property bool hidesWidgets: active === "present"
    // What a profile changed, to put back.
    property var _saved: null

    function label(id) {
        return id === "game" ? I18n.t("Game") : id === "work" ? I18n.t("Work") : id === "present" ? I18n.t("Presentation") : I18n.t("None");
    }
    function icon(id) {
        return id === "game" ? "sports_esports" : id === "work" ? "work" : id === "present" ? "co_present" : "person";
    }
    function describe(id) {
        return id === "game" ? I18n.t("Game mode: performance, silent, no animations") : id === "work" ? I18n.t("Balanced power, notifications on") : id === "present" ? I18n.t("Silent, stays awake, no desktop widgets") : "";
    }

    function set(id) {
        if (list.indexOf(id) < 0)
            id = "";
        if (id === active)
            id = "";
        leave();
        Config.tools.profile = id;
        enter(id);
    }

    function enter(id) {
        if (id === "")
            return;
        _saved = { dnd: Config.notifications.dnd, profile: Power.profile };
        if (id === "game") {
            GameMode.manual = true;
        } else if (id === "work") {
            GameMode.manual = false;
            Config.notifications.dnd = false;
            Power.setProfile(1);
        } else if (id === "present") {
            Config.notifications.dnd = true;
            Caffeine.held = true;
        }
    }
    function leave() {
        const was = active;
        if (was === "game")
            GameMode.manual = false;
        if (was === "present")
            Caffeine.held = GameMode.active;
        if (_saved && was !== "game") {
            Config.notifications.dnd = _saved.dnd;
            Power.setProfile(_saved.profile);
        }
        _saved = null;
    }

    // A profile kept from the last session comes back on.
    function start() {
        if (active !== "")
            enter(active);
    }
}
