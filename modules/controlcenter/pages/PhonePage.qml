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

    Component.onCompleted: {
        Phone.refresh();
        Phone.check();
    }

    PageHeader {
        Layout.fillWidth: true
        title: I18n.t("Phone")
    }

    // Why no phone shows up, from Phone.check(): one cause and what fixes it.
    StyledText {
        objectName: "phoneHelp"
        Layout.fillWidth: true
        visible: text !== ""
        wrapMode: Text.Wrap
        color: Theme.colors.onSurfaceVariant
        text: {
            switch (Phone.problem) {
            case "missing":
                return I18n.t("KDE Connect is not installed or not running. Install it (sudo pacman -S kdeconnect), install KDE Connect on the phone from its app store, and pair them on the same Wi-Fi.");
            case "nodaemon":
                return I18n.t("KDE Connect is installed, but its service is not running on this computer.");
            case "port":
                return Phone.portOwner !== "" ? I18n.t("KDE Connect cannot use port 1716, which phones look for: %1 holds it. Close %1 (GSConnect or a second KDE Connect), then restart KDE Connect.", [Phone.portOwner]) : I18n.t("KDE Connect is running but not listening on port 1716, which phones look for. Another program may hold it; restart KDE Connect.");
            case "vpn":
                return I18n.t("This computer's connection goes through a VPN (%1), so a phone on the Wi-Fi cannot see it. Turn the VPN off, or allow the local network in the VPN's settings.", [Phone.health.iface]);
            case "firewall":
                return I18n.t("The firewall (%1) is on and may block KDE Connect (ports 1714 to 1764). This command, run in a terminal, opens them:", [Phone.health.firewall]);
            case "network":
                return Phone.health.address !== "" ? I18n.t("Nothing on this computer is blocking KDE Connect. Open KDE Connect on the phone, on the same Wi-Fi. If the computer still does not show up, add it by its address on the phone: Pair new device, the three-dot menu, Add devices by IP, %1.", [Phone.health.address]) : I18n.t("Nothing on this computer is blocking KDE Connect. Open KDE Connect on the phone, on the same Wi-Fi as this computer.");
            }
            if (!Phone.available)
                return I18n.t("KDE Connect is not installed or not running. Install it (sudo pacman -S kdeconnect), install KDE Connect on the phone from its app store, and pair them on the same Wi-Fi.");
            return Phone.devices.length === 0 ? I18n.t("No phone found. Open KDE Connect on the phone, on the same Wi-Fi, and pair it.") : "";
        }
    }

    StyledText {
        objectName: "phoneFixCommand"
        Layout.fillWidth: true
        visible: Phone.fixCommand !== ""
        wrapMode: Text.WrapAnywhere
        font.family: Theme.font.mono
        text: Phone.fixCommand
    }
    StyledText {
        Layout.fillWidth: true
        visible: Phone.fixCommand !== "" && Phone.health.firewall === "nftables"
        wrapMode: Text.Wrap
        color: Theme.colors.onSurfaceVariant
        text: I18n.t("This lasts until the computer restarts; to keep it, add the same two rules to /etc/nftables.conf.")
    }

    RowLayout {
        spacing: Theme.spacing.sm
        visible: Phone.problem === "nodaemon" || Phone.problem === "port" || Phone.fixCommand !== ""
        TextButton {
            objectName: "phoneStart"
            visible: Phone.problem === "nodaemon" || Phone.problem === "port"
            text: Phone.problem === "port" ? I18n.t("Restart KDE Connect") : I18n.t("Start KDE Connect")
            icon: Phone.problem === "port" ? "restart_alt" : "play_arrow"
            onClicked: Phone.startDaemon(Phone.problem === "port")
        }
        TextButton {
            objectName: "phoneCopyFix"
            visible: Phone.fixCommand !== ""
            text: I18n.t("Copy command")
            icon: "content_copy"
            onClicked: Phone.copyFixCommand()
        }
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
        visible: Phone.available || Phone.health.daemon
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
