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

    // o: AuthFlow properties, plus people: [{ string, displayName }] for
    // more than the one default identity.
    function request(o) {
        const props = Object.assign({}, o || {});
        const people = props.people;
        delete props.people;
        const f = _flow.createObject(root, props);
        f.identities = people ? people.map(p => _identity.createObject(f, p)) : [_identity.createObject(f)];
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
