import QtQuick
import QtQml
import QtCore

Item {
    id: root

    // Внешний интерфейс для остальных компонентов (всегда доступен для qmllint)
    property int btPermissionStatus: Qt.PermissionStatus.Undetermined
    property bool isMockMode: false

}
