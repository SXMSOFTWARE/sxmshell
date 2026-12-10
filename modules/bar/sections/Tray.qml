pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Services.SystemTray
import Quickshell.Widgets
import QtQuick.Effects
import qs.config
import qs.core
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
                objectName: "trayItem"

                required property var modelData

                width: 26
                height: 26
                radius: Theme.shape.small
                color: "transparent"

                // App icons come in their own colours; by default they are
                // drawn grey so the bar keeps one palette (bar.trayMonochrome).
                IconImage {
                    anchors.centerIn: parent
                    implicitSize: 16
                    source: trayItem.modelData.icon
                    opacity: Config.bar.trayMonochrome ? 0.8 : 1
                    layer.enabled: Config.bar.trayMonochrome
                    layer.effect: MultiEffect {
                        saturation: -1
                    }
                }

                function click(button) {
                    const item = trayItem.modelData;
                    if (button === Qt.RightButton || (button === Qt.LeftButton && item.onlyMenu)) {
                        if (item.hasMenu && root.barWindow) {
                            // The app's menu in the shell's own look
                            // (modules/menu), not the toolkit's.
                            const w = root.barWindow;
                            const bottom = Config.bar.position === "bottom";
                            const p = trayItem.mapToItem(null, 0, bottom ? -6 : trayItem.height + 6);
                            const y = bottom && w.screen ? w.screen.height - w.height + p.y : p.y;
                            Menus.showHandle(w.screen, p.x, y, item.menu);
                        }
                    } else if (button === Qt.MiddleButton) {
                        item.secondaryActivate();
                    } else {
                        item.activate();
                    }
                }

                StateLayer {
                    id: layer
                    onClicked: mouse => trayItem.click(mouse.button)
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
