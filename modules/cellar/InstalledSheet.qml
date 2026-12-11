pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.components
import qs.core
import qs.services
import qs.themes
import "../../core/Cellar.js" as CJ

// After an installer: what it added, and the next step.
Sheet {
    id: root

    property var result: null
    readonly property var added: result ? result.added : []
    readonly property var main: added.find(p => p.id === (result ? result.main : "")) ?? null
    readonly property bool fl: main !== null && CJ.isFl(main)

    function show(r) {
        result = r;
        open = true;
    }

    cardWidth: 540
    title: root.fl ? I18n.t("FL Studio is installed") : root.main ? I18n.t("%1 is installed", [root.main.name]) : I18n.t("The installer closed")
    subtitle: root.main ? I18n.t("It's pinned at the top of Programs.") : I18n.t("No new programs were found. If it did install something, add its .exe by hand.")

    Repeater {
        model: root.added.slice(0, 6)
        RowLayout {
            id: row
            required property var modelData
            Layout.fillWidth: true
            spacing: Theme.spacing.md
            Image {
                Layout.preferredWidth: 32
                Layout.preferredHeight: 32
                sourceSize: Qt.size(64, 64)
                source: row.modelData.icon ? "file://" + row.modelData.icon : ""
            }
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 0
                StyledText {
                    Layout.fillWidth: true
                    text: row.modelData.name
                    font.weight: row.modelData.id === root.result.main ? Font.Medium : Font.Normal
                    elide: Text.ElideRight
                }
                StyledText {
                    Layout.fillWidth: true
                    text: String(row.modelData.exe).split("/").pop()
                    font.pixelSize: Theme.font.small
                    color: Theme.colors.onSurfaceVariant
                }
            }
        }
    }

    StyledText {
        Layout.fillWidth: true
        visible: root.fl
        text: I18n.t("In FL Studio, pick FL Studio ASIO (or WineASIO if you installed it) under Options › Audio settings. Your projects and plugins can live in your Linux home: it's drive Z: inside the cellar.")
        wrapMode: Text.Wrap
        font.pixelSize: Theme.font.small
        color: Theme.colors.onSurfaceVariant
    }

    actions: [
        TextButton {
            visible: !root.main
            text: I18n.t("Add a program")
            icon: "add"
            onClicked: {
                root.close();
                Cellar.pick("exe", f => Cellar.addProgram(f));
            }
        },
        TextButton {
            visible: root.main !== null && !root.main.launcher
            text: I18n.t("Add to the app launcher")
            icon: "add_to_home_screen"
            onClicked: {
                Cellar.launcher(root.main.id, true);
                root.close();
            }
        },
        TextButton {
            text: root.main ? I18n.t("Later") : I18n.t("Close")
            onClicked: root.close()
        },
        TextButton {
            objectName: "runInstalled"
            visible: root.main !== null
            text: root.fl ? I18n.t("Open FL Studio") : I18n.t("Run")
            icon: "play_arrow"
            primary: true
            onClicked: {
                Cellar.run(root.main.id, "");
                root.close();
            }
        }
    ]
}
