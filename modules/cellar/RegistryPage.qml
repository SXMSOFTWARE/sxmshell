pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.components
import qs.core
import qs.services
import qs.themes
import "../../core/Cellar.js" as CJ

// The cellar's registry: keys on the left, values on the right, a search
// across both, and .reg files in and out. Every edit goes through Wine's
// own regedit, and a snapshot is taken before the first one.
ColumnLayout {
    id: root

    // Keys found for a program (from its sheet), shown as shortcuts.
    property var programKeys: null
    property string query: ""

    signal forgetKeys
    signal editValue(string key, var value)
    signal newKey(string parent)
    signal preview(var result)
    signal ask(string title, string text, string button, var action)

    readonly property bool searching: query.trim().length >= 2

    spacing: Theme.spacing.md

    Component.onCompleted: {
        if (Cellar.regKey === "" && Cellar.regKeys.length === 0)
            Cellar.openKey("");
    }

    Timer {
        id: searchDelay
        interval: 350
        onTriggered: Cellar.searchRegistry(root.query)
    }

    // Search and the actions on this key.
    RowLayout {
        Layout.fillWidth: true
        spacing: Theme.spacing.sm
        SearchBox {
            id: searchBox
            objectName: "regSearch"
            Layout.fillWidth: true
            Layout.maximumWidth: 340
            placeholder: I18n.t("Search keys, names and text")
            onTextChanged: {
                root.query = text;
                searchDelay.restart();
            }
        }
        Item {
            Layout.fillWidth: true
        }
        TextButton {
            objectName: "importReg"
            text: I18n.t("Import .reg")
            icon: "upload_file"
            onClicked: Cellar.pick("reg", f => Cellar.previewReg(f, r => {
                    if (!r.error)
                        root.preview(r);
                }))
        }
        TextButton {
            enabled: Cellar.regKey !== ""
            text: I18n.t("Export")
            icon: "download"
            onClicked: Cellar.pick("save-reg", f => Cellar.exportKey(Cellar.regKey, f))
        }
    }

    // A program's own keys.
    Rectangle {
        Layout.fillWidth: true
        visible: root.programKeys !== null && root.programKeys.length > 0
        implicitHeight: pkRow.implicitHeight + Theme.spacing.sm * 2
        radius: Theme.shape.large
        color: Theme.alpha(Theme.colors.accent, 0.10)
        RowLayout {
            id: pkRow
            anchors.fill: parent
            anchors.margins: Theme.spacing.sm
            anchors.leftMargin: Theme.spacing.md
            spacing: Theme.spacing.sm
            Icon {
                icon: "apps"
                size: 18
                color: Theme.colors.accent
            }
            Flow {
                Layout.fillWidth: true
                spacing: Theme.spacing.xs
                Repeater {
                    model: root.programKeys || []
                    ToggleChip {
                        required property var modelData
                        label: modelData.key.split("\\").pop()
                        tooltip: modelData.key
                        icon: "folder"
                        active: Cellar.regKey === modelData.key
                        onToggled: Cellar.openKey(modelData.key)
                    }
                }
            }
            IconButton {
                icon: "close"
                size: Theme.size.controlSm
                tooltip: I18n.t("Hide")
                onClicked: root.forgetKeys()
            }
        }
    }

    // Where we are.
    Flow {
        Layout.fillWidth: true
        visible: !root.searching
        spacing: 2
        Rectangle {
            width: 30
            height: 28
            radius: Theme.shape.small
            color: Cellar.regKey === "" ? Theme.colors.surfaceContainerHighest : "transparent"
            Icon {
                anchors.centerIn: parent
                icon: "computer"
                size: 16
                color: Theme.colors.onSurfaceVariant
            }
            StateLayer {
                onClicked: Cellar.openKey("")
            }
        }
        Repeater {
            model: CJ.crumbs(Cellar.regKey)
            Row {
                id: crumb
                required property var modelData
                required property int index
                spacing: 2
                Icon {
                    anchors.verticalCenter: parent.verticalCenter
                    icon: "chevron_right"
                    size: 16
                    color: Theme.colors.outline
                }
                Rectangle {
                    width: crumbText.implicitWidth + Theme.spacing.md
                    height: 28
                    radius: Theme.shape.small
                    color: crumb.modelData.key === Cellar.regKey ? Theme.colors.surfaceContainerHighest : "transparent"
                    StyledText {
                        id: crumbText
                        anchors.centerIn: parent
                        text: crumb.modelData.name
                        font.family: Theme.font.mono
                        font.pixelSize: 12
                    }
                    StateLayer {
                        onClicked: Cellar.openKey(crumb.modelData.key)
                    }
                }
            }
        }
    }

    StyledText {
        Layout.fillWidth: true
        visible: Cellar.regLive && !root.searching
        text: I18n.t("Programs are running in this cellar. Changes are saved now, but a running program may only see them after a restart.")
        wrapMode: Text.Wrap
        font.pixelSize: Theme.font.small
        color: Theme.colors.warning
    }

    // Keys | values.
    RowLayout {
        Layout.fillWidth: true
        Layout.fillHeight: true
        visible: !root.searching
        spacing: Theme.spacing.md

        Card {
            level: 0
            Layout.preferredWidth: Math.max(240, root.width * 0.34)
            Layout.fillHeight: true

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: Theme.spacing.sm
                spacing: Theme.spacing.xs

                RowLayout {
                    Layout.fillWidth: true
                    Layout.leftMargin: Theme.spacing.sm
                    StyledText {
                        Layout.fillWidth: true
                        text: Cellar.regKeys.length === 1 ? I18n.t("1 key") : I18n.t("%1 keys", [Cellar.regKeys.length])
                        font.pixelSize: Theme.font.small
                        color: Theme.colors.outline
                    }
                    IconButton {
                        visible: Cellar.regKey !== ""
                        icon: "create_new_folder"
                        size: Theme.size.controlSm
                        tooltip: I18n.t("New key here")
                        onClicked: root.newKey(Cellar.regKey)
                    }
                    IconButton {
                        visible: Cellar.regKey.indexOf("\\") > 0
                        icon: "delete"
                        size: Theme.size.controlSm
                        tooltip: I18n.t("Delete this key")
                        onClicked: {
                            const k = Cellar.regKey;
                            root.ask(I18n.t("Delete this key?"), I18n.t("%1 and everything under it is removed. A snapshot from before is kept in Snapshots.", [k.split("\\").pop()]), I18n.t("Delete"), () => Cellar.deleteKey(k));
                        }
                    }
                }

                ListView {
                    id: keyList
                    objectName: "regKeys"
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    clip: true
                    boundsBehavior: Flickable.StopAtBounds
                    model: Cellar.regKeys
                    // Up a level, unless at the top.
                    header: Rectangle {
                        width: keyList.width
                        height: Cellar.regKey !== "" ? 34 : 0
                        visible: height > 0
                        radius: Theme.shape.medium
                        color: "transparent"
                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: Theme.spacing.sm
                            spacing: Theme.spacing.sm
                            Icon {
                                icon: "arrow_upward"
                                size: 16
                                color: Theme.colors.onSurfaceVariant
                            }
                            StyledText {
                                text: ".."
                                font.family: Theme.font.mono
                                color: Theme.colors.onSurfaceVariant
                            }
                        }
                        StateLayer {
                            onClicked: Cellar.openKey(CJ.parent(Cellar.regKey))
                        }
                    }
                    delegate: Rectangle {
                        id: keyItem
                        required property var modelData
                        width: keyList.width
                        height: 34
                        radius: Theme.shape.medium
                        color: "transparent"
                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: Theme.spacing.sm
                            anchors.rightMargin: Theme.spacing.sm
                            spacing: Theme.spacing.sm
                            Icon {
                                icon: "folder"
                                size: 16
                                filled: true
                                color: Theme.colors.accent
                            }
                            StyledText {
                                Layout.fillWidth: true
                                text: Cellar.regKey === "" ? keyItem.modelData.name + "  (" + CJ.shortRoot(keyItem.modelData.name) + ")" : keyItem.modelData.name
                                elide: Text.ElideRight
                                font.family: Theme.font.mono
                                font.pixelSize: 12
                            }
                            Icon {
                                visible: keyItem.modelData.children
                                icon: "chevron_right"
                                size: 16
                                color: Theme.colors.outline
                            }
                        }
                        StateLayer {
                            onClicked: Cellar.openKey(CJ.join(Cellar.regKey, keyItem.modelData.name))
                        }
                    }
                }
            }
        }

        Card {
            level: 0
            Layout.fillWidth: true
            Layout.fillHeight: true

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: Theme.spacing.sm
                spacing: Theme.spacing.xs

                RowLayout {
                    Layout.fillWidth: true
                    Layout.leftMargin: Theme.spacing.sm
                    StyledText {
                        Layout.preferredWidth: 180
                        text: I18n.t("Name")
                        font.pixelSize: Theme.font.small
                        color: Theme.colors.outline
                    }
                    StyledText {
                        Layout.preferredWidth: 110
                        text: I18n.t("Type")
                        font.pixelSize: Theme.font.small
                        color: Theme.colors.outline
                    }
                    StyledText {
                        Layout.fillWidth: true
                        text: I18n.t("Value")
                        font.pixelSize: Theme.font.small
                        color: Theme.colors.outline
                    }
                    IconButton {
                        objectName: "newValue"
                        visible: Cellar.regKey.indexOf("\\") > 0
                        icon: "add"
                        size: Theme.size.controlSm
                        tooltip: I18n.t("New value")
                        onClicked: root.editValue(Cellar.regKey, null)
                    }
                }

                ListView {
                    id: valueList
                    objectName: "regValues"
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    clip: true
                    boundsBehavior: Flickable.StopAtBounds
                    model: Cellar.regValues
                    delegate: Rectangle {
                        id: valueItem
                        required property var modelData
                        required property int index
                        width: valueList.width
                        height: 34
                        radius: Theme.shape.medium
                        color: index % 2 ? Theme.hairline(0.025) : "transparent"
                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: Theme.spacing.sm
                            anchors.rightMargin: Theme.spacing.sm
                            spacing: Theme.spacing.sm
                            Icon {
                                icon: CJ.isNumber(valueItem.modelData.type) || valueItem.modelData.type === "REG_BINARY" ? "tag" : "text_fields"
                                size: 15
                                color: Theme.colors.onSurfaceVariant
                            }
                            StyledText {
                                Layout.preferredWidth: 156
                                text: valueItem.modelData.name === "" ? I18n.t("(Default)") : valueItem.modelData.name
                                font.italic: valueItem.modelData.name === ""
                                elide: Text.ElideRight
                                font.family: Theme.font.mono
                                font.pixelSize: 12
                            }
                            StyledText {
                                Layout.preferredWidth: 110
                                text: I18n.t(CJ.typeLabel(valueItem.modelData.type))
                                elide: Text.ElideRight
                                font.pixelSize: Theme.font.small
                                color: Theme.colors.onSurfaceVariant
                            }
                            StyledText {
                                Layout.fillWidth: true
                                text: CJ.show(valueItem.modelData.type, valueItem.modelData.data)
                                elide: Text.ElideRight
                                font.family: Theme.font.mono
                                font.pixelSize: 12
                            }
                        }
                        StateLayer {
                            onClicked: root.editValue(Cellar.regKey, valueItem.modelData)
                        }
                    }

                    StyledText {
                        anchors.centerIn: parent
                        visible: valueList.count === 0 && !Cellar.regLoading
                        width: parent.width - 48
                        horizontalAlignment: Text.AlignHCenter
                        wrapMode: Text.Wrap
                        text: Cellar.regKey === "" ? I18n.t("Pick a root on the left. Most programs keep their settings under HKEY_CURRENT_USER\\Software.") : I18n.t("No values in this key")
                        color: Theme.colors.outline
                    }
                }
            }
        }
    }

    // Search results.
    Card {
        level: 0
        Layout.fillWidth: true
        Layout.fillHeight: true
        visible: root.searching

        ListView {
            id: results
            objectName: "regResults"
            anchors.fill: parent
            anchors.margins: Theme.spacing.sm
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            model: Cellar.regResults
            delegate: Rectangle {
                id: hit
                required property var modelData
                width: results.width
                height: 48
                radius: Theme.shape.medium
                color: "transparent"
                ColumnLayout {
                    anchors.fill: parent
                    anchors.leftMargin: Theme.spacing.md
                    anchors.rightMargin: Theme.spacing.md
                    spacing: 0
                    StyledText {
                        Layout.fillWidth: true
                        text: hit.modelData.name === null ? hit.modelData.key.split("\\").pop() : (hit.modelData.name || I18n.t("(Default)")) + "  =  " + CJ.show(hit.modelData.type, hit.modelData.data)
                        elide: Text.ElideRight
                        font.family: Theme.font.mono
                        font.pixelSize: 12
                    }
                    StyledText {
                        Layout.fillWidth: true
                        text: CJ.shortRoot(hit.modelData.key.split("\\")[0]) + hit.modelData.key.slice(hit.modelData.key.indexOf("\\"))
                        elide: Text.ElideMiddle
                        font.pixelSize: Theme.font.small
                        color: Theme.colors.onSurfaceVariant
                    }
                }
                StateLayer {
                    onClicked: {
                        Cellar.openKey(hit.modelData.key);
                        searchBox.text = "";
                    }
                }
            }
            StyledText {
                anchors.centerIn: parent
                visible: results.count === 0
                text: Cellar.regSearching ? I18n.t("Searching…") : I18n.t("Nothing found")
                color: Theme.colors.outline
            }
        }
    }
}
