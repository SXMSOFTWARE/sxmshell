pragma Singleton
import QtQuick
QtObject {
    property QtObject items: QtObject {
        property list<QtObject> values: [
            SystemTrayItem { icon: "image://icon/discord-tray"; title: "Discord" },
            SystemTrayItem { icon: "image://icon/steam-tray"; title: "Steam" },
            SystemTrayItem { icon: "image://icon/nm-signal-100"; title: "Network" }
        ]
    }
}
