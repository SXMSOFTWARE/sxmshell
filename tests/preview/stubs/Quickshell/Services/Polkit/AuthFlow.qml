import QtQuick
import Quickshell

// Preview polkit request: "correct" succeeds, anything else fails and,
// like the real agent, a fresh attempt starts at once.
QtObject {
    id: root

    property string message: "Authentication is needed to run `/usr/bin/paccache -r' as the super user"
    property string iconName: "system-software-install"
    property string actionId: "org.freedesktop.policykit.exec"
    property string cookie: "1"
    property list<QtObject> identities
    property var selectedIdentity: identities.length > 0 ? identities[0] : null
    property bool isResponseRequired: true
    property string inputPrompt: "Password: "
    property bool responseVisible: false
    property string supplementaryMessage: ""
    property bool supplementaryIsError: false
    property bool isCompleted: false
    property bool isSuccessful: false
    property bool isCancelled: false
    property bool failed: false
    // Every value submit() got (states check the dialog passes it through).
    property var submitted: []
    // Choosing another identity starts a fresh attempt, as the real agent does.
    property int restarts: 0
    onSelectedIdentityChanged: {
        restarts += 1;
        supplementaryMessage = "";
        supplementaryIsError = false;
        isResponseRequired = true;
    }

    signal authenticationSucceeded
    signal authenticationFailed
    signal authenticationRequestCancelled
    signal finished

    function submit(value) {
        submitted = submitted.concat([value]);
        isResponseRequired = false;
        Qt.callLater(() => {
            if (value === "correct") {
                isCompleted = true;
                isSuccessful = true;
                authenticationSucceeded();
                finished();
            } else {
                failed = true;
                supplementaryMessage = "Sorry, that didn't work.";
                supplementaryIsError = true;
                authenticationFailed();
                isResponseRequired = true;
            }
        });
    }
    function cancelAuthenticationRequest() {
        isCancelled = true;
        isCompleted = true;
        authenticationRequestCancelled();
        finished();
    }
}
