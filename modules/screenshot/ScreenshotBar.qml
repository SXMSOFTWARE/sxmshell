pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import qs.config
import qs.components
import qs.core
import qs.integrations
import qs.services
import qs.themes

// Super+Shift+S: pick what to capture. A mode captures straight away;
// the options under it stick (they are Config.screenshot).
//
//   1 2 3 / ← →   region, window, screen     Enter  capture
//   C copy   S save   E editor   D delay    Esc    close
Scope {
    id: scope

    readonly property var modes: [
        { id: "region", icon: "crop", label: I18n.t("Region") },
        { id: "window", icon: "select_window", label: I18n.t("Window") },
        { id: "screen", icon: "desktop_windows", label: I18n.t("Screen") }
    ]
    readonly property var delays: [0, 3, 5, 10]
    readonly property var editors: ["", "satty", "swappy"]

    function tool(act) {
        if (act === "stop")
            Recorder.stop();
        else if (act === "region" || act === "screen")
            Recorder.start(act);
        else if (act === "color")
            ColorPicker.pick();
        else if (act === "ocr")
            Ocr.read();
    }

    function cycle(list, value) {
        return list[(list.indexOf(value) + 1) % list.length];
    }

    OverlayWindow {
        id: root

        property int current: 0

        screen: pinnedScreen
        namespace: "sxmshell-screenshot"
        open: ShellState.screenshotOpen
        exclusiveKeyboard: true
        scrimOpacity: 0.15
        onDismissed: ShellState.screenshotOpen = false

        onOpenChanged: if (open)
            keys.forceActiveFocus()

        function capture(i) {
            Screenshot.capture(scope.modes[i].id);
        }

        Elevation {
            target: card
        }

        Rectangle {
            id: card

            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            anchors.bottomMargin: Math.round(parent.height * 0.16)
            width: column.implicitWidth + Theme.spacing.lg * 2
            height: column.implicitHeight + Theme.spacing.lg * 2
            radius: Theme.shape.extraLarge
            color: Theme.colors.popup
            GlassRim {
                radius: parent.radius
            }
            border.width: 1
            border.color: Theme.alpha(Theme.colors.onSurface, 0.08)

            opacity: root.open ? 1 : 0
            transform: Translate {
                y: root.open ? 0 : 12
                Behavior on y {
                    NumberAnimation {
                        duration: Theme.anim.medium
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: Theme.anim.emphasizedDecel
                    }
                }
            }
            Behavior on opacity {
                NumberAnimation {
                    duration: Theme.anim.medium
                }
            }

            MouseArea {
                anchors.fill: parent
            }

            Item {
                id: keys
                focus: true
                Keys.onPressed: event => {
                    const k = event.key;
                    if (k === Qt.Key_Escape)
                        ShellState.screenshotOpen = false;
                    else if (k >= Qt.Key_1 && k <= Qt.Key_3)
                        root.capture(k - Qt.Key_1);
                    else if (k === Qt.Key_Left)
                        root.current = (root.current + 2) % 3;
                    else if (k === Qt.Key_Right || k === Qt.Key_Tab)
                        root.current = (root.current + 1) % 3;
                    else if (k === Qt.Key_Return || k === Qt.Key_Enter || k === Qt.Key_Space)
                        root.capture(root.current);
                    else if (k === Qt.Key_C)
                        Config.screenshot.copy = !Config.screenshot.copy;
                    else if (k === Qt.Key_S)
                        Config.screenshot.save = !Config.screenshot.save;
                    else if (k === Qt.Key_E)
                        Config.screenshot.editor = scope.cycle(scope.editors, Config.screenshot.editor);
                    else if (k === Qt.Key_D)
                        Config.screenshot.delay = scope.cycle(scope.delays, Config.screenshot.delay);
                    else if (k === Qt.Key_R)
                        scope.tool(Recorder.recording ? "stop" : "region");
                    else if (k === Qt.Key_F && !Recorder.recording)
                        scope.tool("screen");
                    else if (k === Qt.Key_P && !Recorder.recording)
                        scope.tool("color");
                    else if (k === Qt.Key_T && !Recorder.recording)
                        scope.tool("ocr");
                    else
                        return;
                    event.accepted = true;
                }
            }

            ColumnLayout {
                id: column

                anchors.centerIn: parent
                spacing: Theme.spacing.md

                Row {
                    Layout.alignment: Qt.AlignHCenter
                    spacing: Theme.spacing.sm

                    Repeater {
                        model: scope.modes

                        Rectangle {
                            id: tile

                            required property var modelData
                            required property int index
                            readonly property bool selected: root.current === index

                            width: 104
                            height: 76
                            radius: Theme.shape.large
                            color: selected ? Theme.colors.surfaceContainerHighest : Theme.colors.surfaceContainer
                            border.width: 1
                            border.color: Theme.alpha(Theme.colors.onSurface, selected ? 0.10 : 0.06)

                            Column {
                                anchors.centerIn: parent
                                spacing: Theme.spacing.xs
                                Icon {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    icon: tile.modelData.icon
                                    size: 22
                                    color: tile.selected ? Theme.colors.onSurface : Theme.colors.onSurfaceVariant
                                }
                                StyledText {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    text: tile.modelData.label
                                    font.pixelSize: Theme.font.label
                                    color: tile.selected ? Theme.colors.onSurface : Theme.colors.onSurfaceVariant
                                }
                            }
                            Keycap {
                                anchors.top: parent.top
                                anchors.right: parent.right
                                anchors.margins: Theme.spacing.xs + 2
                                keys: [String(tile.index + 1)]
                            }
                            // The selected mode's tick.
                            Rectangle {
                                anchors.bottom: parent.bottom
                                anchors.horizontalCenter: parent.horizontalCenter
                                anchors.bottomMargin: 6
                                width: 16
                                height: 2
                                radius: 1
                                visible: tile.selected
                                color: Theme.colors.accent
                            }
                            StateLayer {
                                onEntered: root.current = tile.index
                                onClicked: root.capture(tile.index)
                            }
                        }
                    }
                }

                // Options: each shows its key and its current value.
                Row {
                    Layout.alignment: Qt.AlignHCenter
                    spacing: Theme.spacing.xs

                    Repeater {
                        model: [
                            { key: "C", label: I18n.t("Copy"), value: Config.screenshot.copy ? "on" : "off", on: Config.screenshot.copy },
                            { key: "S", label: I18n.t("Save"), value: Config.screenshot.save ? "on" : "off", on: Config.screenshot.save },
                            { key: "E", label: I18n.t("Edit"), value: Config.screenshot.editor || "off", on: Config.screenshot.editor !== "" },
                            { key: "D", label: I18n.t("Delay"), value: Config.screenshot.delay + "s", on: Config.screenshot.delay > 0 }
                        ]

                        Rectangle {
                            id: option

                            required property var modelData

                            width: optionRow.implicitWidth + 20
                            height: 30
                            radius: Theme.shape.medium
                            color: optionLayer.containsMouse ? Theme.colors.surfaceContainerHigh : "transparent"

                            Row {
                                id: optionRow
                                anchors.centerIn: parent
                                spacing: Theme.spacing.sm
                                Keycap {
                                    anchors.verticalCenter: parent.verticalCenter
                                    keys: [option.modelData.key]
                                }
                                StyledText {
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: option.modelData.label
                                    font.pixelSize: Theme.font.label
                                    color: Theme.colors.onSurfaceVariant
                                }
                                StyledText {
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: option.modelData.value
                                    font.family: Theme.font.mono
                                    font.pixelSize: Theme.font.small
                                    color: option.modelData.on ? Theme.colors.onSurface : Theme.colors.outline
                                }
                            }
                            StateLayer {
                                id: optionLayer
                                onClicked: {
                                    const k = option.modelData.key;
                                    if (k === "C")
                                        Config.screenshot.copy = !Config.screenshot.copy;
                                    else if (k === "S")
                                        Config.screenshot.save = !Config.screenshot.save;
                                    else if (k === "E")
                                        Config.screenshot.editor = scope.cycle(scope.editors, Config.screenshot.editor);
                                    else
                                        Config.screenshot.delay = scope.cycle(scope.delays, Config.screenshot.delay);
                                }
                            }
                        }
                    }
                }

                StyledText {
                    Layout.alignment: Qt.AlignHCenter
                    visible: !Config.screenshot.copy && !Config.screenshot.save && Config.screenshot.editor === ""
                    text: I18n.t("Copy and save are both off: the capture would go nowhere")
                    font.pixelSize: Theme.font.small
                    color: Theme.colors.accent
                }

                Hairline {
                    Layout.fillWidth: true
                }

                // More tools: recording, a colour, text from the screen.
                Row {
                    objectName: "screenTools"
                    Layout.alignment: Qt.AlignHCenter
                    spacing: Theme.spacing.xs

                    Repeater {
                        model: Recorder.recording ? [
                            { key: "R", icon: "stop_circle", label: I18n.t("Stop recording") + "  " + Recorder.time, act: "stop" }
                        ] : [
                            { key: "R", icon: "screen_record", label: I18n.t("Record region"), act: "region" },
                            { key: "F", icon: "videocam", label: I18n.t("Record screen"), act: "screen" },
                            { key: "P", icon: "colorize", label: I18n.t("Pick colour"), act: "color" },
                            { key: "T", icon: "text_select_start", label: I18n.t("Text from screen"), act: "ocr" }
                        ]

                        Rectangle {
                            id: tool
                            required property var modelData
                            width: toolRow.implicitWidth + 20
                            height: 32
                            radius: Theme.shape.medium
                            color: toolLayer.containsMouse ? Theme.colors.surfaceContainerHigh : "transparent"

                            Row {
                                id: toolRow
                                anchors.centerIn: parent
                                spacing: Theme.spacing.sm
                                Keycap {
                                    anchors.verticalCenter: parent.verticalCenter
                                    keys: [tool.modelData.key]
                                }
                                Icon {
                                    anchors.verticalCenter: parent.verticalCenter
                                    icon: tool.modelData.icon
                                    size: 18
                                    color: tool.modelData.act === "stop" ? Theme.colors.accent : Theme.colors.onSurfaceVariant
                                }
                                StyledText {
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: tool.modelData.label
                                    font.pixelSize: Theme.font.label
                                    color: Theme.colors.onSurface
                                }
                            }
                            StateLayer {
                                id: toolLayer
                                onClicked: scope.tool(tool.modelData.act)
                            }
                        }
                    }
                }

                // Recently picked colours: click one to copy it again.
                Row {
                    Layout.alignment: Qt.AlignHCenter
                    visible: ColorPicker.recent.length > 0
                    spacing: Theme.spacing.xs

                    Repeater {
                        model: ColorPicker.recent

                        Rectangle {
                            id: swatch
                            required property string modelData
                            width: 24
                            height: 24
                            radius: Theme.shape.small
                            // The picked colour itself is the content here.
                            color: swatch.modelData
                            border.width: ColorPicker.last === swatch.modelData ? 2 : 1
                            border.color: ColorPicker.last === swatch.modelData ? Theme.colors.onSurface : Theme.alpha(Theme.colors.onSurface, 0.15)
                            Tooltip {
                                text: swatch.modelData
                                target: swatchLayer
                            }
                            StateLayer {
                                id: swatchLayer
                                onClicked: ColorPicker.copy(swatch.modelData)
                            }
                        }
                    }
                }
            }
        }
    }

    // The capture delay, counted down in the middle of the screen. Gone
    // before grim runs (Screenshot waits for the fade).
    WlrLayershell {
        id: count

        screen: Compositor.focusedScreen
        namespace: "sxmshell-screenshot-countdown"
        layer: WlrLayer.Overlay
        exclusionMode: ExclusionMode.Ignore
        color: "transparent"
        visible: Screenshot.countdown > 0 || fade.running
        implicitWidth: 120
        implicitHeight: 120
        mask: Region {}

        Rectangle {
            anchors.fill: parent
            radius: Theme.shape.extraLarge
            color: Theme.colors.popup
            GlassRim {
                radius: parent.radius
            }
            border.width: 1
            border.color: Theme.alpha(Theme.colors.onSurface, 0.08)
            opacity: Screenshot.countdown > 0 ? 1 : 0
            Behavior on opacity {
                NumberAnimation {
                    id: fade
                    duration: Theme.anim.fast
                }
            }

            StyledText {
                anchors.centerIn: parent
                text: Math.max(1, Screenshot.countdown)
                font.family: Theme.font.mono
                font.pixelSize: 56
                color: Theme.colors.onSurface
            }
        }
    }
}
