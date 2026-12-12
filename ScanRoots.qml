// Never instantiated. Quickshell gives a folder a QML module only when its
// scanner reaches the folder through an `import qs.…` line, starting from
// shell.qml. Main.qml loads the shell's parts by URL (Loader source), which
// the scanner doesn't follow, so every folder with QML types is imported
// here. tests/qs_scan_test.py fails when a new folder is missing.
import QtQuick
import qs.components
import qs.components.icons
import qs.components.identity
import qs.components.mascot
import qs.modules.background
import qs.modules.bar
import qs.modules.bar.sections
import qs.modules.calendar
import qs.modules.cellar
import qs.modules.clipboard
import qs.modules.controlcenter
import qs.modules.controlcenter.cards
import qs.modules.controlcenter.pages
import qs.modules.dock
import qs.modules.frame
import qs.modules.island
import qs.modules.island.views
import qs.modules.launcher
import qs.modules.idle
import qs.modules.lock
import qs.modules.mascot
import qs.modules.menu
import qs.modules.notifcenter
import qs.modules.notifications
import qs.modules.osd
import qs.modules.overview
import qs.modules.switcher
import qs.modules.hotcorners
import qs.modules.welcome
import qs.modules.polkit
import qs.modules.power
import qs.modules.screenshot
import qs.modules.settings
import qs.modules.settings.pages
import qs.modules.settings.parts
import qs.modules.shortcuts
import qs.modules.updates
import qs.modules.wallpaper
import qs.modules.widgets
import qs.modules.widgets.battery
import qs.modules.widgets.calendar
import qs.modules.widgets.cat
import qs.modules.widgets.clock
import qs.modules.widgets.media
import qs.modules.widgets.notes
import qs.modules.widgets.system
import qs.modules.widgets.visualizer
import qs.modules.widgets.weather
import qs.services.bluetooth

QtObject {}
