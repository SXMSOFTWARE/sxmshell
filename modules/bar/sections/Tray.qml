pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Services.SystemTray
import Quickshell.Widgets
import qs.components
import qs.themes

// StatusNotifierItem system tray. Left click activates, right click opens the
// application's menu, middle click is the secondary action.
Item {
    id: root

    property var barWindow

    property bool shown: SystemTray.items.values.length > 0
    implicitWidth: row.implicitWidth + Theme.spacing.sm * 2
    implicitHeight: 32

    Row {
        id: row
        anchors.centerIn: parent
        spacing: Theme.spacing.xs

        Repeater {
            model: SystemTray.items.values

            Rectangle {
                id: trayItem

                required property var modelData

                width: 26
                height: 26
                radius: Theme.shape.small
                color: "transparent"

                IconImage {
                    anchors.centerIn: parent
                    implicitSize: 18
                    source: trayItem.modelData.icon
                }

                StateLayer {
                    id: layer
                    onClicked: mouse => {
                        const item = trayItem.modelData;
                        if (mouse.button === Qt.RightButton || (mouse.button === Qt.LeftButton && item.onlyMenu)) {
                            if (item.hasMenu && root.barWindow) {
                                const p = trayItem.mapToItem(null, 0, trayItem.height + 6);
                                item.display(root.barWindow, p.x, p.y);
                            }
                        } else if (mouse.button === Qt.MiddleButton) {
                            item.secondaryActivate();
                        } else {
                            item.activate();
                        }
                    }
                    onWheel: event => trayItem.modelData.scroll(event.angleDelta.y, false)
                }

                Tooltip {
                    target: layer
                    text: trayItem.modelData.tooltipTitle || trayItem.modelData.title || ""
                }
            }
        }
    }
}
