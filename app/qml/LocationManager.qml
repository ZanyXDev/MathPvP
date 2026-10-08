import QtQuick
import QtQml
import QtCore

Item {
    id: root

    // Внешний интерфейс для остальных компонентов (всегда доступен для qmllint)
    property int status: Qt.PermissionStatus.Undetermined
    property bool isMockMode: false

    function requestPermission() {
        if ( isMockMode )  mockLoc.request()
        else  realLoc.request()
    }

    // Объявляем оба объекта статически
    MockLocationPermission {
        id: mockLoc
        objectName: "MOCK_LOCATION_SERVICE"
    }
    LocationPermission {
        id: realLoc
        accuracy: LocationPermission.Precise
        objectName: "REAL_ANDROID_LOCATION_SERVICE"
    }

    // Динамически перевязываем актуальный статус в зависимости от условий
    Binding {
        target: root
        property: "status"
        value: ( root.isMockMode ) ? mockLoc.status : realLoc.status
    }
    Binding {
        target: root
        property: "objectName"
        value: ( root.isMockMode ) ? mockLoc.objectName : realLoc.objectName
    }
}
