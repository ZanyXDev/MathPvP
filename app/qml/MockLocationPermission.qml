import QtQuick

Item {
    id: root

    // Имитируем оригинальное свойство (просто сохраняем, чтобы не было ошибок записи)
    property int accuracy: 0

    // По умолчанию ставим 0 (Qt.PermissionStatus.Undetermined)
    property int status: Qt.PermissionStatus.Undetermined


    function request() {
        console.log("Mock Location: request() вызван")       
    }

    // Изменение режима симуляции на лету
    function setPermission(perm) {
        console.log(`Mock Location: Установлен режим отладки прав в состояние: ${perm}`)
        switch ( perm ) {
          case Qt.PermissionStatus.Granted:
              console.log("Mock Location: Имитируем успешное предоставление прав");
              status = Qt.PermissionStatus.Granted
              break;
          case Qt.PermissionStatus.Denied:
              console.log("Mock Location: Имитируем пользователь не дал разрешение");
              status = Qt.PermissionStatus.Denied
              break;
          default:
              console.log("Mock Location: Неизвестное свойство/Ожидание решения");
              status = Qt.PermissionStatus.Undetermined
        }
    }

    // Сброс в дефолтное состояние
    function clearPermission() {
        console.log("Mock Location: Сброс прав в состояние Undetermined")       
        status = Qt.PermissionStatus.Undetermined
    }
}
