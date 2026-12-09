import QtQuick
QtObject {
    id: n
    property int id
    property string appName
    property string appIcon
    property string summary
    property string body
    property string image
    property int urgency: NotificationUrgency.Normal
    property var actions: []
    property real expireTimeout: -1
    property var server
    property bool tracked: false
    signal closed(int reason)
    onTrackedChanged: if (tracked) server._track(n)
    function dismiss() { server._untrack(n); closed(2); }
    function expire() { dismiss(); }
}
