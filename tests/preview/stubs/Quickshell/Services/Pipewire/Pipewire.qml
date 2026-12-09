pragma Singleton
import QtQuick
QtObject {
    id: root
    property bool ready: true
    property PwNode speakers: PwNode { name: "alsa_output.pci"; description: "Built-in Audio Analog Stereo"; Component.onCompleted: audio.volume = 0.62 }
    property PwNode headset: PwNode { name: "bluez_output"; description: "WH-1000XM5" }
    property PwNode mic: PwNode { name: "alsa_input.pci"; description: "Built-in Microphone"; isSink: false; Component.onCompleted: audio.volume = 0.8 }
    property QtObject nodes: QtObject {
        property var values: [root.speakers, root.headset, root.mic]
    }
    property PwNode defaultAudioSink: speakers
    property PwNode defaultAudioSource: mic
    property PwNode preferredDefaultAudioSink
    property PwNode preferredDefaultAudioSource
    onPreferredDefaultAudioSinkChanged: defaultAudioSink = preferredDefaultAudioSink
    onPreferredDefaultAudioSourceChanged: defaultAudioSource = preferredDefaultAudioSource
}
