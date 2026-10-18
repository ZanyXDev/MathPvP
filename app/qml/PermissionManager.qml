pragma Singleton
import QtQuick
import QtQml
import QtCore

Item {
    id: root
    property bool isMockMode: false

    // Внешние интерфейсы для остальных компонентов (всегда доступен для qmllint)
    // -------------------- BT свойства -----------------------------
    property int     btPermissionStatus: Qt.PermissionStatus.Undetermined
    property int mockBTPermissionStatus: Qt.PermissionStatus.Undetermined
    // Имитируем оригинальное свойство (просто сохраняем, чтобы не было ошибок записи)
    property int communicationModes: 0

    // -------------------- Location свойства -----------------------------
    property int     locPermissionStatus: Qt.PermissionStatus.Undetermined
    property int mockLocPermissionStatus: Qt.PermissionStatus.Undetermined
    // Имитируем оригинальное свойство (просто сохраняем, чтобы не было ошибок записи)
    property int accuracy: 0

    // --------------------- Bindings --------------------------------------
    // Динамически перевязываем актуальный статус в зависимости от условий
    Binding {
        target: root
        property: "btPermissionStatus"
        value: ( root.isMockMode ) ? root.mockBTPermissionStatus : realBt.status
    }
    Binding {
        target: root
        property: "locPermissionStatus"
        value: ( root.isMockMode ) ? root.mockLocPermissionStatus : realLoc.status
    }
    // --------------------- Real BT and Location object--------------------

    BluetoothPermission {
        id: realBt
        objectName: "REAL_ANDROID_BLUETOOTH_SERVICE"
        communicationModes: BluetoothPermission.Access | BluetoothPermission.Advertise
    }

    LocationPermission {
        id: realLoc
        accuracy: LocationPermission.Precise
        objectName: "REAL_ANDROID_LOCATION_SERVICE"
    }

    onIsMockModeChanged:{
        (isMockMode) ? objectName= "MOCK_SERVICE" : objectName = "REAL_SERVICE"
    }

    // --------------------- JS function ----------------------------------

    function setPermission( isBTDev, perm ) {
        if ( !isMockMode ) {
            console.warn("Функция setPermission() доступна только в Mock-режиме!")
            return
        }
        let devName = ( isBTDev ) ? "Mock Bluetooth" : "Mock Location"
        let status = Qt.PermissionStatus.Undetermined

        console.log(`Для устройства ${devName}: Установлен режим отладки прав в состояние: ${perm}`)
        switch ( perm ) {
        case Qt.PermissionStatus.Granted:
            console.log(`Для устройства ${devName}: Имитируем успешное предоставление прав`);
            status = Qt.PermissionStatus.Granted
            break;
        case Qt.PermissionStatus.Denied:
            console.log(`Для устройства ${devName}: Имитируем пользователь не дал разрешение`);
            status = Qt.PermissionStatus.Denied
            break;
        default:
            console.log(`Для устройства ${devName}: Неизвестное свойство/Ожидание решения`);
            status = Qt.PermissionStatus.Undetermined
        }
        if ( isBTDev ) {
            mockBTPermissionStatus = status
        }else{
            mockLocPermissionStatus = status
        }
    }
    function clearPermission( isBTDev ) {
        if ( !isMockMode ) {
            console.warn("Функция setPermission() доступна только в Mock-режиме!")
            return
        }
        let devName = ( isBTDev ) ? "Mock Bluetooth" : "Mock Location"
        console.log(`Для устройства ${devName}: Установлен режим отладки прав в состояние: Qt.PermissionStatus.Undetermined`)
        if ( isBTDev ) {
            mockBTPermissionStatus  = Qt.PermissionStatus.Undetermined
        }else{
            mockLocPermissionStatus = Qt.PermissionStatus.Undetermined
        }
    }
    function anyPermissionUndetermined(){
        return (btPermissionStatus === Qt.PermissionStatus.Undetermined ||
                locPermissionStatus === Qt.PermissionStatus.Undetermined) ?  true :  false;
    }
    function allPermissionGranted(){
        // Для Google Nearby проверяем ОБА разрешения одновременно
        let hasBT = (btPermissionStatus === Qt.PermissionStatus.Granted)
        let hasLoc = (locPermissionStatus === Qt.PermissionStatus.Granted)
        return (hasBT && hasLoc)
    }

    function request() {
        if ( isMockMode ){
            console.log("Mock Permission BT and Location: request() вызван")
        }else{
            // Запрашиваем оба, Qt сам обработает, если одно уже выдано
            realBt.request()
            realLoc.request()
        }
    }
}
