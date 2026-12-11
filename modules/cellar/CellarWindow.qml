pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.components
import qs.core
import qs.services
import qs.themes
import "../../core/Cellar.js" as CJ

// SxMcellar: Windows programs with Wine, one prefix ("cellar") each.
// Cellars on the left; on the right the open one's programs, registry,
// settings, components and snapshots. An ordinary window, so installers
// and Wine's own windows open beside it.
//
//   Ctrl+N  new cellar    Ctrl+O  run a file    Ctrl+1..5  pages    Ctrl+W  close
FloatingWindow {
    id: root

    property string page: "programs"
    readonly property var pages: [
        { id: "programs", icon: "apps", label: I18n.t("Programs") },
        { id: "registry", icon: "account_tree", label: I18n.t("Registry") },
        { id: "settings", icon: "tune", label: I18n.t("Settings") },
        { id: "components", icon: "extension", label: I18n.t("Components") },
        { id: "snapshots", icon: "history", label: I18n.t("Snapshots") }
    ]
    // Set by the program sheet: the registry page shows these keys first.
    property var programKeys: null
    readonly property Item pageItem: pageLoader.item

    title: "SxMcellar"
    implicitWidth: 1180
    implicitHeight: 760
    minimumSize: Qt.size(860, 560)
    color: Theme.colors.surface
    visible: ShellState.cellarOpen
    onVisibleChanged: {
        if (!visible && ShellState.cellarOpen)
            ShellState.cellarOpen = false;
        Cellar.active = visible;
        if (visible)
            Cellar.refresh();
    }
    Component.onCompleted: {
        Cellar.active = visible;
        if (visible)
            Cellar.refresh();
    }
    Component.onDestruction: Cellar.active = false

    function go(p) {
        page = p;
        if (p === "components")
            Cellar.loadComponents();
        else if (p === "snapshots")
            Cellar.loadSnapshots();
        else if (p === "registry" && Cellar.regKey === "" && Cellar.regKeys.length === 0)
            Cellar.openKey("");
    }

    function runFile() {
        Cellar.pick("exe", f => Cellar.run(f, ""));
    }
    function installFile() {
        Cellar.pick("exe", f => Cellar.install(f, r => installed.show(r)));
    }

    Connections {
        target: Cellar
        function onCurrentChanged() {
            root.programKeys = null;
            if (root.page === "registry")
                Cellar.openKey("");
            else if (root.page !== "programs" && root.page !== "settings")
                root.go(root.page);
        }
    }

    Item {
        id: keys
        anchors.fill: parent
        focus: true
        Keys.onPressed: event => {
            if (!(event.modifiers & Qt.ControlModifier))
                return;
            if (event.key === Qt.Key_N)
                newCellar.show();
            else if (event.key === Qt.Key_O && Cellar.cellar)
                root.runFile();
            else if (event.key === Qt.Key_W)
                ShellState.cellarOpen = false;
            else if (event.key >= Qt.Key_1 && event.key <= Qt.Key_5 && Cellar.cellar)
                root.go(root.pages[event.key - Qt.Key_1].id);
            else
                return;
            event.accepted = true;
        }

        RowLayout {
            anchors.fill: parent
            spacing: 0

            Sidebar {
                Layout.fillHeight: true
                Layout.preferredWidth: 248
                onNewCellar: newCellar.show()
                onAdopt: adoptSheet.show()
            }

            Rectangle {
                Layout.fillHeight: true
                implicitWidth: 1
                color: Theme.hairline(0.08)
            }

            // The open cellar.
            Item {
                Layout.fillWidth: true
                Layout.fillHeight: true

                Welcome {
                    anchors.fill: parent
                    visible: Cellar.loaded && Cellar.cellars.length === 0
                    onMake: (name, template) => newCellar.show(name, template)
                    onAdopt: adoptSheet.show()
                }

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: Theme.spacing.xl
                    anchors.bottomMargin: Theme.spacing.lg
                    spacing: Theme.spacing.lg
                    visible: Cellar.cellar !== null

                    Header {
                        Layout.fillWidth: true
                        onRunFile: root.runFile()
                        onInstallFile: root.installFile()
                    }

                    // Pages.
                    Row {
                        id: tabs
                        Layout.fillWidth: true
                        spacing: Theme.spacing.xs

                        Repeater {
                            model: root.pages

                            Rectangle {
                                id: tab
                                required property var modelData
                                required property int index
                                readonly property bool active: root.page === modelData.id

                                width: tabRow.implicitWidth + Theme.spacing.lg * 2
                                height: 34
                                radius: Theme.shape.full
                                color: active ? Theme.colors.surfaceContainerHighest : "transparent"
                                border.width: active ? 1 : 0
                                border.color: Theme.hairline(0.10)
                                Behavior on color {
                                    ColorAnimation {
                                        duration: Theme.anim.fast
                                    }
                                }
                                Accessible.role: Accessible.PageTab
                                Accessible.name: modelData.label

                                Row {
                                    id: tabRow
                                    anchors.centerIn: parent
                                    spacing: Theme.spacing.sm
                                    Icon {
                                        anchors.verticalCenter: parent.verticalCenter
                                        icon: tab.modelData.icon
                                        size: 18
                                        filled: tab.active
                                        color: tab.active ? Theme.colors.accent : Theme.colors.onSurfaceVariant
                                    }
                                    StyledText {
                                        anchors.verticalCenter: parent.verticalCenter
                                        text: tab.modelData.label
                                        font.pixelSize: Theme.font.label
                                        font.weight: tab.active ? Font.Medium : Font.Normal
                                        color: tab.active ? Theme.colors.onSurface : Theme.colors.onSurfaceVariant
                                    }
                                }
                                StateLayer {
                                    onClicked: root.go(tab.modelData.id)
                                }
                            }
                        }
                    }

                    Loader {
                        id: pageLoader
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        // Pages are built when first shown and kept.
                        sourceComponent: root.page === "programs" ? programsPage : root.page === "registry" ? registryPage : root.page === "settings" ? settingsPage : root.page === "components" ? componentsPage : snapshotsPage
                        opacity: status === Loader.Ready ? 1 : 0
                        Behavior on opacity {
                            NumberAnimation {
                                duration: Theme.anim.fast
                            }
                        }
                    }
                }
            }
        }

        // The last thing that happened, bottom centre.
        Rectangle {
            id: toast
            readonly property var n: Cellar.notice
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.horizontalCenterOffset: 124
            y: n ? parent.height - height - Theme.spacing.xl : parent.height + 8
            width: Math.min(toastRow.implicitWidth + Theme.spacing.lg * 2, parent.width - 320)
            height: Math.max(40, toastRow.implicitHeight + Theme.spacing.md * 2)
            radius: Theme.shape.large
            z: 40
            color: Theme.colors.inverseSurface
            opacity: n ? 1 : 0
            Behavior on y {
                NumberAnimation {
                    duration: Theme.anim.medium
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: Theme.anim.emphasizedDecel
                }
            }
            Behavior on opacity {
                NumberAnimation {
                    duration: Theme.anim.medium
                }
            }
            RowLayout {
                id: toastRow
                anchors.fill: parent
                anchors.leftMargin: Theme.spacing.lg
                anchors.rightMargin: Theme.spacing.md
                spacing: Theme.spacing.md
                Icon {
                    icon: toast.n && toast.n.error ? "error" : "check_circle"
                    size: 18
                    color: toast.n && toast.n.error ? Theme.colors.error : Theme.colors.inverseOnSurface
                }
                StyledText {
                    Layout.fillWidth: true
                    Layout.maximumWidth: 560
                    text: toast.n ? toast.n.text + (toast.n.detail ? "\n" + toast.n.detail : "") : ""
                    wrapMode: Text.Wrap
                    maximumLineCount: 4
                    elide: Text.ElideRight
                    color: Theme.colors.inverseOnSurface
                }
                IconButton {
                    icon: "close"
                    size: Theme.size.controlSm
                    iconColor: Theme.colors.inverseOnSurface
                    onClicked: Cellar.notice = null
                }
            }
        }

        // Dialogs, over everything else in the window.
        NewCellarSheet {
            id: newCellar
            objectName: "newCellar"
            onReady: (cellar, thenInstall) => {
                root.page = "programs";
                if (thenInstall)
                    root.installFile();
            }
        }
        AdoptSheet {
            id: adoptSheet
            objectName: "adoptSheet"
        }
        InstalledSheet {
            id: installed
            objectName: "installed"
        }
        ProgramSheet {
            id: programSheet
            objectName: "programSheet"
            onShowKeys: (keys, key) => {
                root.programKeys = keys;
                root.page = "registry";
                Cellar.openKey(key);
            }
            onAsk: (title, text, button, action) => confirm.ask(title, text, button, action)
        }
        ValueSheet {
            id: valueSheet
            objectName: "valueSheet"
            onAsk: (title, text, button, action) => confirm.ask(title, text, button, action)
        }
        ImportSheet {
            id: importSheet
            objectName: "importSheet"
        }
        DiffSheet {
            id: diffSheet
            objectName: "diffSheet"
            onAsk: (title, text, button, action) => confirm.ask(title, text, button, action)
        }
        PromptSheet {
            id: prompt
            objectName: "prompt"
        }
        Confirm {
            id: confirm
            objectName: "confirm"
        }
    }

    Component {
        id: programsPage
        ProgramsPage {
            onInstallFile: root.installFile()
            onOpenProgram: p => programSheet.show(p)
        }
    }
    Component {
        id: registryPage
        RegistryPage {
            programKeys: root.programKeys
            onForgetKeys: root.programKeys = null
            onEditValue: (key, value) => valueSheet.show(key, value)
            onNewKey: under => prompt.ask(I18n.t("New key"), I18n.t("Inside %1", [under.split("\\").pop()]), "", I18n.t("Make it"), name => Cellar.addKey(CJ.join(under, name)))
            onPreview: r => importSheet.show(r)
            onAsk: (title, text, button, action) => confirm.ask(title, text, button, action)
        }
    }
    Component {
        id: settingsPage
        CellarSettings {
            onAsk: (title, text, button, action) => confirm.ask(title, text, button, action)
            onPrompt: (title, label, initial, button, action) => prompt.ask(title, label, initial, button, action)
        }
    }
    Component {
        id: componentsPage
        ComponentsPage {}
    }
    Component {
        id: snapshotsPage
        SnapshotsPage {
            onAsk: (title, text, button, action) => confirm.ask(title, text, button, action)
            onShowDiff: snap => diffSheet.show(snap)
        }
    }
}
