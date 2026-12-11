pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs.config
import qs.components
import qs.services
import qs.themes
import qs.modules.controlcenter
import qs.modules.settings.parts
import qs.core

// The phone through KDE Connect: battery, ring it, send files or text.
// Its notifications arrive in the notification list by themselves.
ColumnLayout {
    id: root

    spacing: Theme.spacing.sm

    Component.onCompleted: Phone.refresh()

    PageHeader {
        Layout.fillWidth: true
        title: I18n.t("Phone")
    }

    StyledText {
        objectName: "phoneHelp"
        Layout.fillWidth: true
        visible: !Phone.available || Phone.devices.length === 0
        wrapMode: Text.Wrap
        text: !Phone.available ? I18n.t("KDE Connect is not installed or not running. Install it (sudo pacman -S kdeconnect), install KDE Connect on the phone from its app store, and pair them on the same Wi-Fi.") : I18n.t("No phone found. Open KDE Connect on the phone, on the same Wi-Fi, and pair it.")
        color: Theme.colors.onSurfaceVariant
    }

    Repeater {
        model: Phone.devices

        ListRow {
            id: dev
            required property var modelData
            objectName: "phoneDevice"
            Layout.fillWidth: true
            icon: dev.modelData.reachable ? "smartphone" : "phonelink_off"
            title: dev.modelData.name
            subtitle: !dev.modelData.paired ? I18n.t("Not paired") : !dev.modelData.reachable ? I18n.t("Not reachable") : dev.modelData.charge >= 0 ? I18n.t("Battery %1%", [dev.modelData.charge]) + (dev.modelData.charging ? " · " + I18n.t("charging") : "") : I18n.t("Connected")
            active: Phone.device !== null && Phone.device.id === dev.modelData.id
            trailingIcon: active ? "check" : ""
            onClicked: Config.phone.device = dev.modelData.id
        }
    }

    // Actions for the chosen phone.
    GridLayout {
        Layout.fillWidth: true
        visible: Phone.connected
        columns: 2
        columnSpacing: Theme.spacing.sm
        rowSpacing: Theme.spacing.sm

        ToggleTile {
            objectName: "phoneRing"
            Layout.fillWidth: true
            icon: "ring_volume"
            title: I18n.t("Find my phone")
            subtitle: I18n.t("Rings it, even when silent")
            onToggled: Phone.ring()
        }
        ToggleTile {
            Layout.fillWidth: true
            icon: "upload_file"
            title: I18n.t("Send files")
            subtitle: I18n.t("Pick files to send")
            onToggled: Phone.pickAndSend()
        }
        ToggleTile {
            Layout.fillWidth: true
            icon: "content_paste_go"
            title: I18n.t("Send clipboard")
            subtitle: I18n.t("The copied text")
            onToggled: clip.running = true
        }
        ToggleTile {
            Layout.fillWidth: true
            icon: "notifications_active"
            title: I18n.t("Ping")
            subtitle: I18n.t("A notification on the phone")
            onToggled: Phone.ping()
        }
    }

    TextButton {
        text: I18n.t("Look for phones")
        icon: "refresh"
        visible: Phone.available
        onClicked: Phone.lookAround()
    }

    Process {
        id: clip
        command: ["wl-paste", "--no-newline", "--type", "text"]
        stdout: StdioCollector {
            onStreamFinished: Phone.sendText(text)
        }
    }
}
