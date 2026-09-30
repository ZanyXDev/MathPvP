// qmllint disable import unresolved-type
import QtQuick
import QtQuick.Controls
import QtQuick.Controls.Material
import QtQml
import QtCore

Popup {
    id: root
    // ----- Property Declarations
    // --- Входные свойства для разрешений (передаются снаружи) ---
    property BluetoothPermission btPermission
    property LocationPermission locPermission

    anchors.centerIn: parent
    // ----- Signal declarations
    width: parent ? parent.width * 0.85 : 400
    modal: true
    focus: true
    closePolicy: Popup.NoAutoClose // Нельзя закрыть кликом мимо

    // --- Сигналы для уведомления Main.qml об исходе ---
    signal permissionsGranted()
    signal permissionsDenied()
    Material.elevation: 3

    // Явный фон обязателен для корректной отрисовки тени
    Material.background: root.Material.background


    // ----- Qt provided visual children
    background: Rectangle {
        color: root.Material.background
        border.color: root.Material.frameColor
        radius: 12 /// TODO заменить на property устанавливаемый из Main
    }

    // --- Интерфейс  ---
    contentItem: Column {
        spacing: 20
        padding: 20

        Label {
            text: "Проверка компонентов сетевой игры"
            font.bold: true
            font.pointSize: 16
            anchors.horizontalCenter: parent.horizontalCenter
        }

        Column {
            width: parent.width
            spacing: 15

            // Строка Bluetooth
            Row {
                id: btItem
                spacing: 15
                property bool isGranted: false
                property bool isDenied: false

                Text {
                    text: parent.isGranted ? "✅" : (parent.isDenied ? "❌" : "⏳")
                    font.pointSize: 16
                }
                Label {
                    text: "Доступ к модулю Bluetooth"
                    font.pointSize: 14
                    color: btItem.isDenied ? "red" : "black"
                }
            }

            // Строка Геолокации
            Row {
                id: locationItem
                spacing: 15
                property bool isGranted: false
                property bool isDenied: false

                Text {
                    text: parent.isGranted ? "✅" : (parent.isDenied ? "❌" : "⏳")
                    font.pointSize: 16
                }
                Label {
                    text: "Поиск устройств поблизости (Геолокация)"
                    font.pointSize: 14
                    color: locationItem.isDenied ? "red" : "black"
                }
            }
        }

        Label {
            id: errorLabel
            width: parent.width
            visible: false
            wrapMode: Label.WordWrap
            horizontalAlignment: Text.AlignHCenter
            font.pointSize: 12
            color: "#555"
            text: "Некоторые разрешения были отклонены (возможно, выбран пункт «Больше не спрашивать»).\n\nБез них поиск соперников невозможен. Игра будет запущена в локальном режиме с AI ботом."
        }

        Button {
            id: actionButton
            text: "Понятно, играть с Ботом"
            visible: false
            anchors.horizontalCenter: parent.horizontalCenter
            onClicked: root.close()
        }
    }

    //--------------------- non Visual items --------------------------------

    Timer {
        id: closeTimer
        interval: 1000
        onTriggered: root.close()
    }

    //--------------------- Connections -------------------------------------
    // --- Отслеживание ответов от ОС Android ---
    Connections {
        target: root.btPermission
        function onStatusChanged() {
            if (root.btPermission.status === Qt.PermissionStatus.Granted) {
                btItem.isGranted = true;
                root.checkLocationStep();
            } else if (root.btPermission.status === Qt.PermissionStatus.Denied) {
                btItem.isDenied = true;
                root.handleFailure();
            }
        }
    }

    Connections {
        target: root.locPermission
        function onStatusChanged() {
            if (root.locPermission.status === Qt.PermissionStatus.Granted) {
                locationItem.isGranted = true;
                root.handleSuccess();
            } else if (root.locPermission.status === Qt.PermissionStatus.Denied) {
                locationItem.isDenied = true;
                root.handleFailure();
            }
        }
    }
    //--------------------- js Functions -------------------------------------
    // --- Логика проверки и запросов ---
    function startCheckChain() {
        if (!btPermission || !locPermission) {
            console.error("Ошибка: Объекты разрешений не переданы в Popup!");
            return;
        }
        checkBluetoothStep();
    }

    function checkBluetoothStep() {
        if (btPermission.status === Qt.PermissionStatus.Granted) {
            btItem.isGranted = true;
            checkLocationStep();
        } else if (btPermission.status === Qt.PermissionStatus.Denied) {
            btItem.isDenied = true;
            handleFailure();
        } else {
            btPermission.request();
        }
    }

    function checkLocationStep() {
        if (locPermission.status === Qt.PermissionStatus.Granted) {
            locationItem.isGranted = true;
            handleSuccess();
        } else if (locPermission.status === Qt.PermissionStatus.Denied) {
            locationItem.isDenied = true;
            handleFailure();
        } else {
            locPermission.request();
        }
    }

    function handleSuccess() {
        root.permissionsGranted();
        closeTimer.start();
    }

    function handleFailure() {
        root.permissionsDenied();
        errorLabel.visible = true;
        actionButton.visible = true;
    }

}
