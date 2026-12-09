import QtQuick
import QtQuick.Shapes
import qs.themes
import "CatIcons.js" as CatIcons

// One glyph of the SxM cat icon set (components/icons/CatIcons.js).
//   CatIcon { name: "bell-cat"; size: 20 }
Item {
    id: root

    property string name: ""
    property real size: 22
    property color color: Theme.colors.onSurface
    readonly property string path: CatIcons.icons[name] ?? ""
    readonly property bool valid: path !== ""

    // Checks the table, not `valid`: that binding may not have updated yet.
    onNameChanged: if (name !== "" && !(CatIcons.icons[name])) console.warn("[sxmshell] unknown cat icon:", name)

    implicitWidth: size
    implicitHeight: size

    Shape {
        visible: root.valid
        width: 24
        height: 24
        scale: root.size / 24
        transformOrigin: Item.TopLeft
        preferredRendererType: Shape.CurveRenderer

        ShapePath {
            fillColor: root.color
            fillRule: ShapePath.WindingFill
            strokeWidth: -1
            strokeColor: "transparent"
            PathSvg {
                path: root.path
            }
        }
    }
}
