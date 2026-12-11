pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.components
import qs.components.identity
import qs.services
import qs.themes
import qs.modules.controlcenter
import qs.core

ColumnLayout {
    id: root

    property string passwordFor: ""

    spacing: Theme.spacing.sm

    Component.onCompleted: {
        Network.lastError = "";
        Network.needsPassword = "";
        Network.rescan();
    }

    // NetworkManager asked for a password (a new network, or a saved one
    // whose password changed): open the field for it.
    Connections {
        target: Network
        function onNeedsPasswordChanged() {
            if (Network.needsPassword !== "")
                root.passwordFor = Network.needsPassword;
        }
    }

    PageHeader {
        Layout.fillWidth: true
        title: I18n.t("Wi-Fi")
        showSwitch: true
        checked: Network.wifiEnabled
        onToggled: Network.setWifiEnabled(!Network.wifiEnabled)
    }

    RowLayout {
        Layout.fillWidth: true
        DripLoader {
            visible: Network.scanning
            running: Network.scanning
            size: 18
        }
        StyledText {
            Layout.fillWidth: true
            text: Network.type === "ethernet" ? I18n.t("Connected via Ethernet (%1)", [Network.connection]) : Network.scanning ? I18n.t("Scanning…") : I18n.t("%1 networks", [Network.networks.length])
            font.pixelSize: Theme.font.small
            color: Theme.colors.onSurfaceVariant
        }
        IconButton {
            icon: "refresh"
            size: Theme.size.controlSm
            tooltip: I18n.t("Scan")
            onClicked: Network.rescan()
        }
    }

    StyledText {
        Layout.fillWidth: true
        visible: Network.lastError !== ""
        text: Network.lastError
        wrapMode: Text.Wrap
        font.pixelSize: Theme.font.small
        color: Theme.colors.error
    }

    StyledText {
        Layout.fillWidth: true
        visible: !Network.available
        text: I18n.t("NetworkManager (nmcli) is not available.")
        color: Theme.colors.onSurfaceVariant
    }

    Repeater {
        model: Network.wifiEnabled ? Network.networks : []

        ColumnLayout {
            id: net

            required property var modelData

            Layout.fillWidth: true
            spacing: Theme.spacing.xs

            ListRow {
                Layout.fillWidth: true
                icon: net.modelData.signal >= 67 ? "network_wifi" : net.modelData.signal >= 34 ? "network_wifi_2_bar" : "network_wifi_1_bar"
                title: net.modelData.ssid
                subtitle: (net.modelData.active ? I18n.t("Connected · ") : net.modelData.saved ? I18n.t("Saved · ") : "") + (net.modelData.secure ? I18n.t("Secured") : I18n.t("Unsecured")) + " · " + net.modelData.signal + "%"
                active: net.modelData.active
                busy: Network.connectingTo === net.modelData.ssid
                trailingIcon: net.modelData.active ? "link_off" : net.modelData.saved ? "delete" : ""
                onTrailingClicked: net.modelData.active ? Network.disconnect() : Network.forget(net.modelData.ssid)
                onClicked: {
                    if (net.modelData.active)
                        return;
                    if (net.modelData.secure && !net.modelData.saved)
                        root.passwordFor = root.passwordFor === net.modelData.ssid ? "" : net.modelData.ssid;
                    else
                        Network.connect(net.modelData.ssid, "");
                }
            }

            // Password entry: new secured networks, and any network that
            // NetworkManager asked a password for.
            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 44
                visible: root.passwordFor === net.modelData.ssid
                radius: Theme.shape.medium
                color: Theme.colors.surfaceContainerHighest
                border.width: password.activeFocus ? 2 : 0
                border.color: Theme.colors.primary

                TextInput {
                    id: password
                    anchors.fill: parent
                    anchors.leftMargin: Theme.spacing.md
                    anchors.rightMargin: 44
                    verticalAlignment: TextInput.AlignVCenter
                    echoMode: TextInput.Password
                    color: Theme.colors.onSurface
                    font.family: Theme.font.family
                    font.pixelSize: Theme.font.body
                    focus: visible
                    onAccepted: {
                        Network.connect(net.modelData.ssid, text);
                        text = "";
                        root.passwordFor = "";
                    }

                    StyledText {
                        anchors.verticalCenter: parent.verticalCenter
                        visible: password.text === ""
                        text: I18n.t("Password")
                        color: Theme.colors.onSurfaceVariant
                    }
                }

                IconButton {
                    anchors.right: parent.right
                    anchors.rightMargin: 4
                    anchors.verticalCenter: parent.verticalCenter
                    icon: "arrow_forward"
                    size: Theme.size.control
                    toggled: true
                    onClicked: password.accepted()
                }
            }
        }
    }
}
