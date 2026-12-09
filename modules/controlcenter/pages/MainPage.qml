import QtQuick
import QtQuick.Layouts
import qs.config
import qs.modules.controlcenter.cards

ColumnLayout {
    spacing: 14

    HeaderCard {
        Layout.fillWidth: true
    }
    QuickToggles {
        Layout.fillWidth: true
    }
    SliderCard {
        Layout.fillWidth: true
    }
    ThemeCard {
        Layout.fillWidth: true
    }
    LayoutCard {
        Layout.fillWidth: true
    }
    MediaCard {
        Layout.fillWidth: true
        visible: Config.controlCenter.showMedia && active
    }
    PerformanceCard {
        Layout.fillWidth: true
        visible: Config.controlCenter.showPerformance
    }
    NotificationList {
        Layout.fillWidth: true
        visible: Config.controlCenter.showNotifications
    }
}
