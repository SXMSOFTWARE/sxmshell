pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.components
import qs.services
import qs.themes
import qs.modules.controlcenter
import qs.core

// Profiles: pick one; the settings it changed come back when another one,
// or none, is picked.
ColumnLayout {
    id: root

    spacing: Theme.spacing.sm

    PageHeader {
        Layout.fillWidth: true
        title: I18n.t("Profile")
    }

    Repeater {
        model: [""].concat(Profiles.list)

        ListRow {
            id: row
            required property string modelData
            objectName: "profileRow"
            Layout.fillWidth: true
            icon: Profiles.icon(row.modelData)
            title: Profiles.label(row.modelData)
            subtitle: row.modelData === "" ? I18n.t("Your own settings") : Profiles.describe(row.modelData)
            active: Profiles.active === row.modelData
            trailingIcon: Profiles.active === row.modelData ? "check" : ""
            onClicked: if (Profiles.active !== row.modelData)
                Profiles.set(row.modelData)
        }
    }
}
