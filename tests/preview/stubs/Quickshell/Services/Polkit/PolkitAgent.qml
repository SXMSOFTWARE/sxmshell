import QtQuick
import Quickshell

// Preview polkit agent. States start a request with request({...}).
QtObject {
    id: root

    property string path: "/org/quickshell/PolkitAgent"
    readonly property bool isRegistered: true
    readonly property bool isActive: flow !== null
    property var flow: null
    property var lastFlow: null

    signal authenticationRequestStarted

    property Component _flow: AuthFlow {}
    property Component _identity: Identity {}

    function request(o) {
        const f = _flow.createObject(root, o || {});
        f.identities = [_identity.createObject(f)];
        f.finished.connect(() => {
            if (root.flow === f)
                root.flow = null;
        });
        lastFlow = f;
        flow = f;
        authenticationRequestStarted();
        return f;
    }

    Component.onCompleted: StubDesktop.polkitAgent = root
}
