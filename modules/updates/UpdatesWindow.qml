pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.config
import qs.components
import qs.core
import qs.integrations
import qs.modules.settings.parts
import qs.services
import qs.themes
import "../../core/Arch.js" as Arch

// What `pacman -Syu` would do: every pending package with the part of the
// version that changes, AUR ones marked, and the Arch news posted since
// your last full upgrade. Read the news first: with a manual-intervention
// post unread, Upgrade wants a second press.
//
//   Enter  upgrade    R  check again    Esc  close
OverlayWindow {
    id: root

    property bool upgradeArmed: false

    screen: Compositor.focusedScreen
    namespace: "sxmshell-updates"
    open: ShellState.updatesOpen
    exclusiveKeyboard: true
    scrimOpacity: 0.25
    onDismissed: ShellState.updatesOpen = false

    onOpenChanged: {
        upgradeArmed = false;
        if (open) {
            keys.forceActiveFocus();
            if (Updates.count < 0 && !Updates.checking)
                Updates.check();
            Maintenance.check();
        }
    }

    function upgrade() {
        if (Updates.count <= 0)
            return;
        if (Updates.interventionNews && !upgradeArmed) {
            upgradeArmed = true;
            disarm.restart();
            return;
        }
        upgradeArmed = false;
        ShellState.updatesOpen = false;
        Updates.upgrade();
    }

    function ago(d) {
        if (!d || isNaN(d.getTime()))
            return "";
        const m = Math.floor((Time.now.getTime() - d.getTime()) / 60000);
        return m < 1 ? "just now" : m < 60 ? m + "m ago" : Math.floor(m / 60) + "h ago";
    }

    function day(ms) {
        return Qt.formatDate(new Date(ms), "d MMM");
    }

    Timer {
        id: disarm
        interval: 4000
        onTriggered: root.upgradeArmed = false
    }

    Item {
        id: keys
        focus: true
        Keys.onPressed: event => {
            if (event.key === Qt.Key_Escape)
                ShellState.updatesOpen = false;
            else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter)
                root.upgrade();
            else if (event.key === Qt.Key_R)
                Updates.check();
            else
                return;
            event.accepted = true;
        }
    }

    Elevation {
        target: card
    }

    Rectangle {
        id: card

        anchors.horizontalCenter: parent.horizontalCenter
        y: Math.round(parent.height * 0.12)
        width: Math.min(parent.width - 48, 720)
        height: Math.min(parent.height * 0.76, column.implicitHeight + Theme.spacing.lg * 2)
        radius: Theme.shape.extraLarge
        color: Theme.colors.popup
        GlassRim {
            radius: parent.radius
        }
        border.width: 1
        border.color: Theme.alpha(Theme.colors.onSurface, 0.08)
        clip: true

        opacity: root.open ? 1 : 0
        scale: root.open ? 1 : 0.97
        Behavior on opacity {
            NumberAnimation {
                duration: Theme.anim.medium
            }
        }
        Behavior on scale {
            NumberAnimation {
                duration: Theme.anim.medium
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Theme.anim.emphasizedDecel
            }
        }

        MouseArea {
            anchors.fill: parent
        }

        ColumnLayout {
            id: column

            anchors.fill: parent
            anchors.margins: Theme.spacing.lg
            spacing: Theme.spacing.md

            // Header: count, when it was checked, the two actions.
            RowLayout {
                Layout.fillWidth: true
                spacing: Theme.spacing.md

                StyledText {
                    text: Updates.count > 0 ? Updates.count + (Updates.count === 1 ? " update" : " updates") : Updates.checking ? I18n.t("Checking") : Updates.label
                    font.pixelSize: Theme.font.title
                    color: Theme.colors.onSurface
                }
                StyledText {
                    Layout.fillWidth: true
                    text: {
                        const aur = Updates.list.filter(u => u.aur && !u.ignored).length;
                        const parts = [];
                        if (aur > 0)
                            parts.push(aur + " from the AUR");
                        const when = root.ago(Updates.checkedAt);
                        if (when !== "")
                            parts.push("checked " + when);
                        return parts.join(" · ");
                    }
                    font.family: Theme.font.mono
                    font.pixelSize: Theme.font.small
                    color: Theme.colors.outline
                }
                TextButton {
                    text: Updates.checking ? I18n.t("Checking") : I18n.t("Check")
                    busy: Updates.checking
                    onClicked: Updates.check()
                }
                TextButton {
                    visible: Updates.count > 0
                    primary: true
                    text: root.upgradeArmed ? I18n.t("Upgrade anyway") : I18n.t("Upgrade")
                    onClicked: root.upgrade()
                }
            }

            // Arch news since the last upgrade.
            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: newsColumn.implicitHeight + Theme.spacing.md * 2
                visible: Updates.news.length > 0
                radius: Theme.shape.large
                color: Theme.colors.surfaceContainer
                border.width: 1
                border.color: Updates.interventionNews ? Theme.alpha(Theme.colors.accent, 0.5) : Theme.alpha(Theme.colors.onSurface, 0.06)

                ColumnLayout {
                    id: newsColumn

                    anchors.fill: parent
                    anchors.margins: Theme.spacing.md
                    spacing: Theme.spacing.sm

                    StyledText {
                        text: I18n.t("Arch news since your last upgrade (%1)", [root.day(Updates.lastUpgradeAt)])
                        font.pixelSize: Theme.font.small
                        color: Theme.colors.onSurfaceVariant
                    }

                    Repeater {
                        model: Updates.news

                        RowLayout {
                            id: item

                            required property var modelData

                            Layout.fillWidth: true
                            spacing: Theme.spacing.sm

                            Icon {
                                icon: item.modelData.intervention ? "warning" : "article"
                                size: 16
                                color: item.modelData.intervention ? Theme.colors.accent : Theme.colors.outline
                            }
                            StyledText {
                                Layout.fillWidth: true
                                text: item.modelData.title
                                textFormat: Text.PlainText
                                elide: Text.ElideRight
                                font.pixelSize: Theme.font.label
                                font.underline: newsLink.containsMouse
                                color: Theme.colors.onSurface

                                MouseArea {
                                    id: newsLink
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: Updates.openNews(item.modelData)
                                }
                            }
                            StyledText {
                                text: root.day(item.modelData.date)
                                font.family: Theme.font.mono
                                font.pixelSize: Theme.font.small
                                color: Theme.colors.outline
                            }
                        }
                    }

                    StyledText {
                        visible: root.upgradeArmed
                        text: I18n.t("A post asks for manual intervention. Read it, then press Upgrade again.")
                        font.pixelSize: Theme.font.small
                        color: Theme.colors.accent
                    }
                }
            }

            // The packages.
            ListView {
                id: list

                Layout.fillWidth: true
                Layout.preferredHeight: Math.min(contentHeight, 420)
                visible: count > 0
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                model: Updates.list

                delegate: RowLayout {
                    id: row

                    required property var modelData
                    readonly property var diff: Arch.versionDiff(modelData.from, modelData.to)
                    readonly property bool reboot: Arch.needsReboot(modelData.name)

                    width: list.width
                    height: 28
                    spacing: Theme.spacing.md
                    opacity: modelData.ignored ? 0.45 : 1

                    StyledText {
                        Layout.preferredWidth: 200
                        text: row.modelData.name
                        elide: Text.ElideRight
                        font.family: Theme.font.mono
                        font.pixelSize: Theme.font.label
                        color: Theme.colors.onSurface
                    }
                    // Unchanged part dim, then old → new.
                    StyledText {
                        Layout.fillWidth: true
                        textFormat: Text.StyledText
                        elide: Text.ElideRight
                        font.family: Theme.font.mono
                        font.pixelSize: Theme.font.label
                        color: Theme.colors.outline
                        text: row.diff.same + row.diff.from + "  →  " + row.diff.same + "<font color=\"" + Theme.colors.onSurface + "\">" + row.diff.to + "</font>"
                    }
                    Repeater {
                        model: [row.modelData.aur ? "aur" : "", row.reboot ? "reboot" : "", row.modelData.ignored ? "ignored" : ""].filter(t => t !== "")

                        Rectangle {
                            required property string modelData
                            implicitWidth: tagText.implicitWidth + 12
                            implicitHeight: 18
                            radius: Theme.shape.extraSmall
                            color: Theme.colors.surfaceContainerHighest

                            StyledText {
                                id: tagText
                                anchors.centerIn: parent
                                text: parent.modelData
                                font.family: Theme.font.mono
                                font.pixelSize: 10
                                color: Theme.colors.onSurfaceVariant
                            }
                        }
                    }
                }
            }

            StyledText {
                Layout.fillWidth: true
                visible: Updates.rebootNeededBy.length > 0
                text: Updates.rebootNeededBy.join(", ") + (Updates.rebootNeededBy.length === 1 ? " is" : " are") + " only used after a reboot"
                font.pixelSize: Theme.font.small
                color: Theme.colors.onSurfaceVariant
            }

            // Housekeeping, when there is any; opens Settings -> System.
            StyledText {
                Layout.fillWidth: true
                visible: Maintenance.checked && Maintenance.summary !== "nothing to do"
                text: I18n.t("Maintenance: %1", [Maintenance.summary])
                font.pixelSize: Theme.font.small
                font.underline: maintLink.containsMouse
                color: Theme.colors.onSurfaceVariant

                MouseArea {
                    id: maintLink
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: ShellState.openSettings("system")
                }
            }

            // Footer keys.
            Row {
                Layout.alignment: Qt.AlignHCenter
                spacing: Theme.spacing.lg

                Repeater {
                    model: [
                        { keys: ["Enter"], label: I18n.t("upgrade in a terminal") },
                        { keys: ["R"], label: I18n.t("check again") },
                        { keys: ["Esc"], label: I18n.t("close") }
                    ]
                    Row {
                        required property var modelData
                        spacing: Theme.spacing.xs + 2
                        Keycap {
                            anchors.verticalCenter: parent.verticalCenter
                            keys: modelData.keys
                        }
                        StyledText {
                            anchors.verticalCenter: parent.verticalCenter
                            text: modelData.label
                            font.pixelSize: Theme.font.small
                            color: Theme.colors.outline
                        }
                    }
                }
            }
        }
    }
}
