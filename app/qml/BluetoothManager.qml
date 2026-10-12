import QtQuick
import QtQml
import QtCore

Item {
    id: root

    // Внешний интерфейс для остальных компонентов (всегда доступен для qmllint)
    property int status: Qt.PermissionStatus.Undetermined
    property bool isMockMode: false

    function requestPermission() {
        if ( isMockMode )  mockBt.request()
        else  realBt.request()
    }

    function setPermission( perm ) {
        if ( !isMockMode ) {
            console.warn("Функция setPermission( perm ) доступна только в Mock-режиме!")
            return
        }

        console.log("Выполняем специальное дебаг-действие в " + objectName)

        if (typeof mockBt.setPermission( perm ) === "function") {
            mockBt.setPermission( perm )
        }
    }

    function clearPermission( ) {
        if ( !isMockMode ) {
            console.warn("Функция clearPermission() доступна только в Mock-режиме!")
            return
        }

        console.log("Выполняем специальное дебаг-действие в " + objectName)

        if (typeof mockBt.clearPermission() === "function") {
            mockBt.clearPermission()
        }
    }

    // Объявляем оба объекта статически
    MockBluetoothPermission {
        id: mockBt
        objectName: "MOCK_BLUETOOTH_SERVICE"
    }

    BluetoothPermission {
        id: realBt
        objectName: "REAL_ANDROID_BLUETOOTH_SERVICE"
        communicationModes: BluetoothPermission.Access | BluetoothPermission.Advertise
    }

    // Динамически перевязываем актуальный статус в зависимости от условий
    Binding {
        target: root
        property: "status"
        value: ( root.isMockMode ) ? mockBt.status : realBt.status
    }
    Binding {
        target: root
        property: "objectName"
        value: ( root.isMockMode ) ? mockBt.objectName : realBt.objectName
    }
}
