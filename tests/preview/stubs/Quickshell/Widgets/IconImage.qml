import QtQuick
Image {
    property real implicitSize: 16
    width: implicitSize
    height: implicitSize
    sourceSize: Qt.size(implicitSize * 2, implicitSize * 2)
}
