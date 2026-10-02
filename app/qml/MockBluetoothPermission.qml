import QtQuick

Item {
    id: mockBt

    // Имитируем оригинальное свойство (просто сохраняем, чтобы не было ошибок записи)
    property int communicationModes: 0

    // По умолчанию ставим 0 (Qt.PermissionStatus.Undetermined)
    property int status: Qt.PermissionStatus.Undetermined
    property int debugPermissionMode:Qt.PermissionStatus.Undetermined

    function request() {
        console.log("Mock Bluetooth: request() вызван")
        switch (debugPermissionMode) {
        case Qt.PermissionStatus.Granted:
            console.log("Mock Bluetooth:Имитируем успешное предоставление прав");
            status = Qt.PermissionStatus.Granted
            break;
        case Qt.PermissionStatus.Denied:
            console.log("Mock Bluetooth:Имитируем пользователь не дал разрешение");
            status = Qt.PermissionStatus.Denied
            break;
        default:
            console.log("Mock Bluetooth:Неизвестное свойство/Ожидание решения");
            status = Qt.PermissionStatus.Undetermined
        }
    }

    // Изменение режима симуляции на лету
    function setPermission( perm ) {
        console.log(`Mock Bluetooth: Установлен режим отладки прав в состояние: ${perm}`)
        debugPermissionMode = perm
        // Полезное улучшение: если мы принудительно меняем режим из панели отладки,
        // имеет смысл сразу применить этот статус к текущему, чтобы QML-интерфейс мгновенно перерисовался
        status = perm
    }

    // Сброс в дефолтное состояние
    function clearPermission() {
        console.log("Mock Bluetooth: Сброс прав в состояние Undetermined")
        // Имитируем пользователь не дал разрешение
        debugPermissionMode = Qt.PermissionStatus.Undetermined
    }
}
