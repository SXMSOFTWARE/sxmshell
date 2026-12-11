pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs.config
import qs.components
import qs.core
import qs.services
import qs.themes
import "../../core/LauncherModes.js" as LM
import "../../core/Timer.js" as TM

// What the launcher shows for a prefix:
//   =  the result, Enter copies it      :  emoji, Enter copies one
//   /  files under ~, Enter opens one   ?  Enter searches the web
Item {
    id: root

    property var mode: ({ kind: "apps", text: "" })
    property int currentIndex: 0
    readonly property real result: mode.kind === "calc" ? LM.calc(mode.text) : NaN
    // timer: the length typed ("" = Pomodoro).
    readonly property int timerSeconds: mode.kind === "timer" ? TM.parse(mode.text) : 0
    readonly property var emoji: mode.kind === "emoji" ? LM.searchEmoji(Emoji.list, mode.text, 64) : []
    property var files: []
    readonly property string webUrl: mode.kind === "web" ? LM.webUrl(Config.launcher.searchUrl, mode.text) : ""
    readonly property int count: mode.kind === "calc" ? (isNaN(result) ? 0 : 1) : mode.kind === "emoji" ? emoji.length : mode.kind === "files" ? files.length : mode.kind === "web" ? (mode.text !== "" && webUrl !== "" ? 1 : 0) : mode.kind === "timer" ? (timerSeconds > 0 || mode.text === "" ? 1 : 0) : 0
    readonly property int columns: 10

    // Something was done; the launcher closes.
    signal done

    onModeChanged: {
        currentIndex = 0;
        if (mode.kind === "emoji")
            Emoji.load();
        if (mode.kind === "files")
            fileTimer.restart();
    }

    function move(dx, dy) {
        const step = mode.kind === "emoji" ? dx + dy * columns : dy;
        currentIndex = Math.max(0, Math.min(count - 1, currentIndex + step));
    }

    function activate() {
        if (count === 0)
            return;
        if (mode.kind === "calc") {
            Quickshell.clipboardText = LM.formatNumber(result);
        } else if (mode.kind === "emoji") {
            Quickshell.clipboardText = emoji[currentIndex].char;
        } else if (mode.kind === "files") {
            Quickshell.execDetached(["xdg-open", files[currentIndex]]);
        } else if (mode.kind === "web") {
            Quickshell.execDetached(["xdg-open", webUrl]);
        } else if (mode.kind === "timer") {
            if (timerSeconds > 0)
                Countdown.start(timerSeconds);
            else
                Countdown.pomodoro();
        }
        done();
    }

    // Files: fd when installed, find otherwise; hidden folders skipped.
    Timer {
        id: fileTimer
        interval: 180
        onTriggered: {
            finder.running = false;
            if (root.mode.text.length < 2) {
                root.files = [];
                return;
            }
            finder.command = ["sh", "-c", "q=$1; if command -v fd >/dev/null; then fd -i --max-results 60 --exclude node_modules -- \"$q\" \"$HOME\"; else find \"$HOME\" -maxdepth 5 -not -path '*/.*' -iname \"*$q*\" 2>/dev/null | head -n 60; fi", "sh", root.mode.text];
            finder.running = true;
        }
    }
    Process {
        id: finder
        stdout: StdioCollector {
            onStreamFinished: {
                root.files = text.split("\n").filter(l => l !== "").map(l => l.replace(/\/$/, ""));
                root.currentIndex = 0;
            }
        }
    }

    // = calculator
    Column {
        anchors.centerIn: parent
        visible: root.mode.kind === "calc"
        spacing: Theme.spacing.sm

        StyledText {
            anchors.horizontalCenter: parent.horizontalCenter
            text: isNaN(root.result) ? (root.mode.text === "" ? I18n.t("Type a sum: 2^10, sqrt(2), 18% * 240") : "…") : "= " + LM.formatNumber(root.result)
            font.family: Theme.font.mono
            font.pixelSize: isNaN(root.result) ? Theme.font.body : 40
            color: isNaN(root.result) ? Theme.colors.outline : Theme.colors.onSurface
        }
        StyledText {
            anchors.horizontalCenter: parent.horizontalCenter
            visible: !isNaN(root.result)
            text: I18n.t("Enter copies it")
            font.pixelSize: Theme.font.small
            color: Theme.colors.outline
        }
    }

    // timer 10m
    Column {
        objectName: "timerMode"
        anchors.centerIn: parent
        visible: root.mode.kind === "timer"
        spacing: Theme.spacing.sm

        Icon {
            anchors.horizontalCenter: parent.horizontalCenter
            icon: root.mode.text === "" ? "nest_clock_farsight_analog" : "timer"
            size: 32
            color: Theme.colors.outline
        }
        StyledText {
            anchors.horizontalCenter: parent.horizontalCenter
            text: root.mode.text === "" ? I18n.t("Enter starts a Pomodoro; or type a length: 10, 1h30, 90s") : root.timerSeconds > 0 ? I18n.t("Enter starts a %1 timer", [TM.format(root.timerSeconds)]) : I18n.t("Not a length: try 10, 10m, 1h30, 90s or 5:00")
            color: root.count > 0 ? Theme.colors.onSurfaceVariant : Theme.colors.outline
        }
    }

    // ? web
    Column {
        anchors.centerIn: parent
        visible: root.mode.kind === "web"
        spacing: Theme.spacing.sm

        Icon {
            anchors.horizontalCenter: parent.horizontalCenter
            icon: "travel_explore"
            size: 32
            color: Theme.colors.outline
        }
        StyledText {
            anchors.horizontalCenter: parent.horizontalCenter
            text: root.mode.text === "" ? I18n.t("Type what to search for") : root.webUrl === "" ? I18n.t("The search address in Settings must start with https://") : I18n.t("Search %1 for “%2”", [root.webUrl.split("/")[2] || I18n.t("the web"), root.mode.text])
            color: Theme.colors.onSurfaceVariant
        }
    }

    // : emoji
    GridView {
        id: emojiGrid

        anchors.fill: parent
        visible: root.mode.kind === "emoji"
        clip: true
        model: root.emoji
        cellWidth: Math.floor(width / root.columns)
        cellHeight: cellWidth
        currentIndex: root.currentIndex
        highlightMoveDuration: Theme.anim.fast
        boundsBehavior: Flickable.StopAtBounds
        keyNavigationEnabled: false
        highlight: Rectangle {
            radius: Theme.shape.medium
            color: Theme.colors.surfaceContainerHigh
        }

        delegate: Item {
            id: cell
            required property var modelData
            required property int index
            width: emojiGrid.cellWidth
            height: emojiGrid.cellHeight

            Text {
                anchors.centerIn: parent
                text: cell.modelData.char
                font.pixelSize: Math.round(emojiGrid.cellWidth * 0.48)
            }
            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    root.currentIndex = cell.index;
                    root.activate();
                }
            }
        }
    }
    StyledText {
        anchors.bottom: parent.bottom
        anchors.horizontalCenter: parent.horizontalCenter
        visible: root.mode.kind === "emoji" && root.emoji.length > 0
        text: root.emoji[root.currentIndex]?.name ?? ""
        font.pixelSize: Theme.font.small
        color: Theme.colors.outline
    }

    // / files
    ListView {
        id: fileList

        anchors.fill: parent
        visible: root.mode.kind === "files"
        clip: true
        model: root.files
        currentIndex: root.currentIndex
        highlightMoveDuration: Theme.anim.fast
        boundsBehavior: Flickable.StopAtBounds
        keyNavigationEnabled: false
        highlight: Rectangle {
            radius: Theme.shape.medium
            color: Theme.colors.surfaceContainerHigh
        }

        delegate: RowLayout {
            id: file
            required property string modelData
            required property int index
            readonly property string name: modelData.split("/").pop()
            width: fileList.width
            height: 40
            spacing: Theme.spacing.md

            Icon {
                Layout.leftMargin: Theme.spacing.md
                icon: /\.[a-z0-9]{1,5}$/i.test(file.name) ? "description" : "folder"
                size: 18
                color: Theme.colors.outline
            }
            StyledText {
                text: file.name
                color: Theme.colors.onSurface
            }
            StyledText {
                Layout.fillWidth: true
                Layout.rightMargin: Theme.spacing.md
                text: file.modelData.slice(0, file.modelData.length - file.name.length).replace(Paths.home, "~")
                elide: Text.ElideLeft
                font.family: Theme.font.mono
                font.pixelSize: Theme.font.small
                color: Theme.colors.outline
            }
        }

        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: mouse => {
                const i = fileList.indexAt(mouse.x, mouse.y + fileList.contentY);
                if (i >= 0) {
                    root.currentIndex = i;
                    root.activate();
                }
            }
        }

        StyledText {
            anchors.centerIn: parent
            visible: fileList.count === 0
            text: root.mode.text.length < 2 ? I18n.t("Type part of a file name") : finder.running ? I18n.t("Searching") : I18n.t("No files match")
            color: Theme.colors.outline
        }
    }

    StyledText {
        anchors.centerIn: parent
        visible: root.mode.kind === "emoji" && root.emoji.length === 0
        text: Emoji.loaded ? I18n.t("No emoji match") : I18n.t("Loading")
        color: Theme.colors.outline
    }
}
