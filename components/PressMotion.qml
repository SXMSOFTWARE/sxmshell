import QtQuick
import qs.themes

// The animation for a press feedback: Behavior on scale { PressMotion {} }.
NumberAnimation {
    duration: Theme.anim.fast
    easing.type: Easing.BezierSpline
    easing.bezierCurve: Theme.anim.standard
}
