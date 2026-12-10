"""Renders the SDDM login theme (assets/sddm/sxmshell) with stand-ins for
SDDM's `sddm`, `userModel`, `sessionModel` and `config`, and checks that a
password reaches sddm.login and a failure is shown.
Run: xvfb-run -a python3 tests/sddm_test.py [--out shot.png]"""

import os
import sys

from PySide6.QtCore import (QAbstractListModel, QByteArray, QModelIndex, QObject, Property, QTimer,
                            QUrl, Qt, Signal, Slot)
from PySide6.QtGui import QGuiApplication
from PySide6.QtQml import QQmlPropertyMap
from PySide6.QtQuick import QQuickView

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
THEME = os.path.join(ROOT, "assets", "sddm", "sxmshell")


class Sddm(QObject):
    loginFailed = Signal()
    loginSucceeded = Signal()

    def __init__(self):
        super().__init__()
        self.calls = []

    @Property(str, constant=True)
    def hostName(self):
        return "sxm-desk"

    @Property(bool, constant=True)
    def canSuspend(self):
        return True

    @Property(bool, constant=True)
    def canReboot(self):
        return True

    @Property(bool, constant=True)
    def canPowerOff(self):
        return True

    @Slot(str, str, int)
    def login(self, user, password, session):
        self.calls.append((user, password, session))

    @Slot()
    def suspend(self):
        pass

    @Slot()
    def reboot(self):
        pass

    @Slot()
    def powerOff(self):
        pass


class ListModel(QAbstractListModel):
    def __init__(self, roles, rows, last_index=0, last_user=""):
        super().__init__()
        self._roles = roles
        self._rows = rows
        self._last_index = last_index
        self._last_user = last_user

    def rowCount(self, parent=QModelIndex()):
        return len(self._rows)

    def data(self, index, role=Qt.DisplayRole):
        name = self._roles.get(role)
        return self._rows[index.row()].get(bytes(name.data()).decode()) if name is not None else None

    def roleNames(self):
        return self._roles

    @Property(int, constant=True)
    def lastIndex(self):
        return self._last_index

    @Property(str, constant=True)
    def lastUser(self):
        return self._last_user

    @Property(int, constant=True)
    def count(self):
        return len(self._rows)


def main():
    out = sys.argv[sys.argv.index("--out") + 1] if "--out" in sys.argv else ""
    app = QGuiApplication(sys.argv)
    problems = []

    def handler(mode, ctx, msg):
        problems.append(msg)
    from PySide6.QtCore import qInstallMessageHandler
    qInstallMessageHandler(handler)

    sddm = Sddm()
    users = ListModel({Qt.UserRole + 1: QByteArray(b"name"), Qt.UserRole + 2: QByteArray(b"realName"), Qt.UserRole + 3: QByteArray(b"icon")},
                      [{"name": "deniz", "realName": "Deniz Kaya", "icon": ""}], 0, "deniz")
    sessions = ListModel({Qt.UserRole + 1: QByteArray(b"name"), Qt.UserRole + 2: QByteArray(b"file")},
                         [{"name": "Hyprland", "file": "hyprland.desktop"}, {"name": "Hyprland (uwsm)", "file": "x"}], 0)
    config = QQmlPropertyMap()
    for k, v in (("background", os.path.join(ROOT, "assets", "wallpapers", "sxm-default.jpg")), ("bg", "#141414"),
                 ("fg", "#e8e6e3"), ("dim", "#8a8784"), ("accent", "#e5484d"), ("font", "Inter"), ("monoFont", "JetBrains Mono")):
        config.insert(k, v)

    view = QQuickView()
    ctx = view.rootContext()
    ctx.setContextProperty("sddm", sddm)
    ctx.setContextProperty("userModel", users)
    ctx.setContextProperty("sessionModel", sessions)
    ctx.setContextProperty("config", config)
    view.setResizeMode(QQuickView.SizeRootObjectToView)
    view.resize(1920, 1080)
    view.setSource(QUrl.fromLocalFile(os.path.join(THEME, "Main.qml")))
    if view.status() != QQuickView.Ready:
        print("\n".join(str(e.toString()) for e in view.errors()))
        return 1
    view.show()
    root = view.rootObject()

    def step():
        field = root.findChild(QObject, "password")
        field.setProperty("text", "hunter2")
        root.metaObject().invokeMethod(root, "login")
        if root.property("userShown") != "Deniz Kaya" or root.property("sessionName") != "Hyprland":
            problems.append("user/session: %r %r" % (root.property("userShown"), root.property("sessionName")))
        if sddm.calls != [("deniz", "hunter2", 0)]:
            problems.append("login call: %r" % sddm.calls)
        sddm.loginFailed.emit()
        if not root.property("failed") or field.property("text") != "":
            problems.append("failure not shown")
        if out:
            view.grabWindow().save(out)
        app.quit()

    QTimer.singleShot(800, step)
    app.exec()
    if problems:
        print("\n".join(problems))
        return 1
    print("ok")
    return 0


if __name__ == "__main__":
    code = main()
    sys.stdout.flush()
    # PySide can crash tearing down the view after the checks; they are done.
    os._exit(code)
