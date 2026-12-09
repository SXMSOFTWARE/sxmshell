import QtQuick
import qs.config
import qs.components
import qs.themes

// A cat icon where the shell shows its character, the plain Material Symbol
// when identity.intensity is "off".
//   IdentityIcon { cat: "bell-cat"; material: "notifications"; size: 19 }
Item {
    id: root

    property string cat: ""
    property string material: ""
    property real size: 20
    property bool filled: true
    property color color: Theme.colors.onSurface
    readonly property bool useCat: cat !== "" && Config.identity.intensity === "full"

    implicitWidth: size
    implicitHeight: size

    CatIcon {
        anchors.centerIn: parent
        visible: root.useCat
        name: root.useCat ? root.cat : ""
        size: root.size
        color: root.color
    }

    Icon {
        anchors.centerIn: parent
        visible: !root.useCat
        icon: root.material
        size: root.size
        filled: root.filled
        color: root.color
    }
}
