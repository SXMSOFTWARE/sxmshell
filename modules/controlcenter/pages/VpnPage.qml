pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.components
import qs.services
import qs.themes
import qs.modules.controlcenter
import qs.core

// VPNs: each VPN program found on this computer with its state and a
// connect/disconnect switch, NetworkManager's VPN and WireGuard
// connections, and VPN apps to open.
ColumnLayout {
    id: root

    spacing: Theme.spacing.sm

    Component.onCompleted: {
        Vpn.watching = true;
        Vpn.refresh();
    }
    Component.onDestruction: Vpn.watching = false

    PageHeader {
        Layout.fillWidth: true
        title: I18n.t("VPN")
    }

    StyledText {
        Layout.fillWidth: true
        visible: Vpn.probed && !Vpn.any
        wrapMode: Text.Wrap
        text: I18n.t("No VPN found. Install one (Mullvad, Proton VPN, NordVPN, Tailscale, Cloudflare WARP…) or add a VPN or WireGuard connection to NetworkManager; it shows up here.")
        color: Theme.colors.onSurfaceVariant
    }
    StyledText {
        Layout.fillWidth: true
        visible: Vpn.error !== ""
        wrapMode: Text.Wrap
        text: Vpn.error
        font.pixelSize: Theme.font.small
        color: Theme.colors.error
    }

    // Programs with a command line: state, connect / disconnect, its app.
    Repeater {
        model: Vpn.providers

        ListRow {
            id: prov
            required property var modelData
            objectName: "vpnProvider"
            Layout.fillWidth: true
            icon: prov.modelData.connected ? "vpn_lock" : "vpn_key"
            title: prov.modelData.name
            subtitle: prov.modelData.connected ? (prov.modelData.detail || I18n.t("Connected")) : (prov.modelData.detail || I18n.t("Not connected"))
            active: prov.modelData.connected
            busy: Vpn.busy === prov.modelData.id
            trailingIcon: Vpn.apps[prov.modelData.id] ? "open_in_new" : ""
            onTrailingClicked: Vpn.openApp(prov.modelData.id)
            onClicked: Vpn.setConnected(prov.modelData.id, !prov.modelData.connected)
        }
    }

    // NetworkManager: VPN and WireGuard connections.
    Repeater {
        model: Vpn.connections

        ListRow {
            id: conn
            required property var modelData
            objectName: "vpnConnection"
            Layout.fillWidth: true
            icon: conn.modelData.type === "wireguard" ? "shield" : "vpn_lock"
            title: conn.modelData.name
            subtitle: (conn.modelData.type === "wireguard" ? "WireGuard" : I18n.t("NetworkManager VPN")) + " · " + (conn.modelData.active ? I18n.t("Connected") : I18n.t("Not connected"))
            active: conn.modelData.active
            busy: Vpn.busy === "nm:" + conn.modelData.name
            onClicked: Vpn.setConnected("nm", !conn.modelData.active, conn.modelData.name)
        }
    }

    // Apps only (no command line found), and other VPN apps: opened.
    Repeater {
        model: Vpn.appOnly.concat(Vpn.otherApps.map(a => ({ id: "", name: a.name, app: a })))

        ListRow {
            id: app
            required property var modelData
            objectName: "vpnApp"
            Layout.fillWidth: true
            icon: "open_in_new"
            title: app.modelData.name
            subtitle: I18n.t("Open the app")
            onClicked: {
                Apps.launch(app.modelData.app);
                ShellState.controlCenterOpen = false;
            }
        }
    }
}
