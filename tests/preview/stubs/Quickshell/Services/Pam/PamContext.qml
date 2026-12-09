import QtQuick
import Quickshell

// Preview PAM: asks for a password once; "sxm" succeeds, anything else fails.
QtObject {
    id: root

    property string config: "login"
    property string configDirectory: "/etc/pam.d"
    property string user: ""
    property bool active: false
    readonly property string message: _message
    readonly property bool messageIsError: _error
    readonly property bool responseRequired: _required
    readonly property bool responseVisible: false
    property string _message: ""
    property bool _error: false
    property bool _required: false

    signal completed(int result)
    signal error(int error)
    signal pamMessage

    // Like the real one, the conversation runs after start() returns.
    function start() {
        active = true;
        _error = false;
        if (StubDesktop.pamHang)
            return true;
        Qt.callLater(() => {
            _message = "Password: ";
            pamMessage();
            _required = true;
        });
        return true;
    }
    function abort() {
        active = false;
        _required = false;
    }
    function respond(text) {
        Qt.callLater(_answer, text);
    }
    function _answer(text) {
        _required = false;
        active = false;
        if (text === "sxm") {
            completed(0);
        } else {
            _message = "Authentication failure";
            _error = true;
            pamMessage();
            completed(1);
        }
    }
}
