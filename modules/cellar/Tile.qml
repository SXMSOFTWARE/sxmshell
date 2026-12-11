import QtQuick
import qs.components
import qs.themes
import "../../core/Cellar.js" as CJ

// A cellar's coloured square with the icon of its kind.
Rectangle {
    id: root

    property var cellar: null
    property real size: 36

    readonly property color tint: CJ.color(cellar)
    readonly property string kind: {
        const t = CJ.TEMPLATES.find(x => x.id === (cellar ? cellar.template : ""));
        return t ? t.icon : "wine_bar";
    }

    implicitWidth: size
    implicitHeight: size
    radius: Math.round(size * 0.3)
    color: Theme.alpha(tint, 0.22)
    border.width: 1
    border.color: Theme.alpha(tint, 0.45)

    Icon {
        anchors.centerIn: parent
        icon: root.kind === "check_box_outline_blank" ? "wine_bar" : root.kind
        size: root.size * 0.55
        filled: true
        color: root.tint
    }
}
