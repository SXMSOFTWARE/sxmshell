import QtQuick
import QtQuick.Layouts
import qs.components
import qs.config
import qs.core
import qs.services
import qs.themes
import qs.modules.settings.parts

// Music: lyrics for what is playing.
ColumnLayout {
    spacing: Theme.spacing.xl

    Section {
        title: I18n.t("Lyrics")
        note: I18n.t("A .lrc file next to the song is used first. Online, only the artist, title, album and length are sent to lrclib.net; answers are kept in ~/.cache/sxmshell/lyrics.")

        SettingRow {
            label: I18n.t("Lyrics")
            description: Lyrics.status === "found" ? (Lyrics.synced ? I18n.t("Found for %1", [Lyrics.title]) : I18n.t("Only unsynced text for %1", [Lyrics.title])) : Lyrics.status === "loading" ? I18n.t("Looking…") : Lyrics.status === "none" ? I18n.t("None found for %1", [Lyrics.title]) : ""
            Switch {
                objectName: "lyricsEnabled"
                checked: Config.lyrics.enabled
                onClicked: Config.lyrics.enabled = !Config.lyrics.enabled
            }
        }
        SettingRow {
            visible: Config.lyrics.enabled
            label: I18n.t("Look online")
            description: I18n.t("lrclib.net, free, no account")
            Switch {
                checked: Config.lyrics.online
                onClicked: Config.lyrics.online = !Config.lyrics.online
            }
        }
        SettingRow {
            visible: Config.lyrics.enabled
            label: I18n.t("In Cat Island")
            description: I18n.t("The line being sung takes the title's place")
            Switch {
                checked: Config.lyrics.island
                onClicked: Config.lyrics.island = !Config.lyrics.island
            }
        }
        SettingRow {
            visible: Config.lyrics.enabled
            label: I18n.t("In the control center")
            Switch {
                checked: Config.lyrics.card
                onClicked: Config.lyrics.card = !Config.lyrics.card
            }
        }
    }
}
