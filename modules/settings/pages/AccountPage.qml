import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs.config
import qs.components
import qs.services
import qs.themes
import qs.modules.settings.parts
import qs.core

ColumnLayout {
    id: root

    spacing: Theme.spacing.xl

    // A native file chooser when one is installed (zenity or kdialog).
    Process {
        id: chooser
        command: ["sh", "-c", "if command -v zenity >/dev/null; then zenity --file-selection --title='Profile photo' --file-filter='Images | *.png *.jpg *.jpeg *.webp'; elif command -v kdialog >/dev/null; then kdialog --getopenfilename \"$HOME\" 'image/png image/jpeg image/webp'; else exit 3; fi"]
        stdout: StdioCollector {
            onStreamFinished: if (text.trim() !== "")
                Profile.setAvatar(text.trim())
        }
        onExited: code => {
            if (code === 3)
                Profile.status = "No file chooser found: install zenity, or pick from Pictures below";
        }
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: Theme.spacing.lg

        Avatar {
            size: 88
            mood: "happy"
        }
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 2
            StyledText {
                text: Profile.name
                font.pixelSize: Theme.font.headline
                font.weight: Font.Medium
            }
            Text {
                text: Profile.login + "@" + (SystemInfo.host || "localhost")
                color: Theme.colors.outline
                font.family: Theme.font.mono
                font.pixelSize: Theme.font.label
            }
            Row {
                Layout.topMargin: Theme.spacing.sm
                spacing: Theme.spacing.sm
                TextButton {
                    text: I18n.t("Choose a file")
                    primary: true
                    onClicked: chooser.running = true
                }
                TextButton {
                    visible: Config.session.avatar !== "none"
                    text: I18n.t("No photo")
                    onClicked: Profile.removeAvatar()
                }
            }
        }
    }

    Section {
        title: I18n.t("From Pictures")
        note: Profile.status !== "" ? Profile.status : "The picture is copied to ~/.face, which login screens such as SDDM read too. An existing ~/.face is kept as ~/.face.sxm-backup."

        Item {
            width: parent.width
            height: grid.empty ? 56 : Math.min(grid.contentHeight, grid.cellHeight * 2) + Theme.spacing.md * 2

            ImageGrid {
                id: grid
                anchors.fill: parent
                anchors.margins: Theme.spacing.md
                folders: ["~/Pictures", "~/Resimler"]
                columns: 8
                round: true
                onPicked: path => Profile.setAvatar(path)
            }
            StyledText {
                anchors.centerIn: parent
                visible: grid.empty
                text: I18n.t("No pictures in ~/Pictures")
                color: Theme.colors.outline
            }
        }
    }

    Section {
        title: I18n.t("Name")

        SettingRow {
            label: I18n.t("Shown as")
            description: I18n.t("Empty uses the full name from your account")
            Field {
                implicitWidth: 200
                placeholder: Profile.gecos || Profile.login
                text: Config.session.displayName
                onCommitted: t => Config.session.displayName = t.trim()
            }
        }
    }
}
