Для первоначальной настройки нам нужно разделить логику: фоновая проверка при старте приложения не должна автоматически запрашивать системные разрешения через ОС (чтобы не пугать пользователя всплывающими окнами сразу при первом запуске), а должна лишь обновить внутреннее состояние и индикаторы (btStatusIndicator). Запрос системных окон останется привязан только к явному действию пользователя — нажатию кнопки поиска.
Я изменю логику в блоке Component.onCompleted и добавлю вспомогательную функцию для безопасной тихой проверки статусов без вызова диалогов ОС.

Изменения в логике инициализации:

1. Метод updateCurrentPermissionsStatus(): Вызывается внутри Component.onCompleted. Он осуществляет чистый аудит (чтение свойств из C++ бэкенда), выводит информацию в консоль для отладки первого запуска, но не совершает никаких активных действий.
2. Безопасный метод checkAutomaticDiscoveryStart(): Поскольку при инициализации приложения C++ слой может спровоцировать генерацию сигналов onBtPermissionStatusChanged / onLocPermissionStatusChanged (в момент первичного связывания свойств), данный метод защищен условием if (appWnd.isDiscoveryRequested).
	• Пока пользователь не нажал кнопку поиска, isDiscoveryRequested равен false, и метод мгновенно завершает работу, предотвращая появление нативных окон Android на этапе заставки.


# Проверка состояния разрешений при старте приложения

#pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls
import QtQuick.Controls.Material
import QtQuick.Layouts
import QtQml

import io.github.zanyxdev.mathpvp
import io.github.zanyxdev.mathpvp.core
import io.github.zanyxdev.mathpvp.androidutils

ApplicationWindow {
    id: appWnd

    // ----- Property Declarations
    readonly property int screenOrientation: Qt.PortraitOrientation
    property var screenWidth: Screen.width
    property var screenHeight: Screen.height
    property var screenAvailableWidth: Screen.desktopAvailableWidth

    property var screenAvailableHeight: Screen.desktopAvailableHeight

    property string appVersion
    property string buildQtVersion
    property bool isMobile: Qt.platform.os === "android" || Qt.platform.os === "ios"
    property bool isDebugMode

    property bool isDark: Application.styleHints.colorScheme === Qt.ColorScheme.Dark

    property real  baseSpacing: 8
    property real  padding: 16
    property real  m_radius: 12

    property string sourceTitle: qsTr("Math PvP Duel")
    property bool isSplashRemoved: false

    // Флаг состояния: нажал ли пользователь кнопку поиска.
    property bool isDiscoveryRequested: false


    // -------------------- Глобальный стиль --------------------------------
    color: Material.background
    Material.theme: isDark ? Material.Dark : Material.Light

    Material.background: isDark ? MColors.solarizedBase03 : MColors.solarizedBase3
    Material.foreground: isDark ? MColors.solarizedBase0 : MColors.solarizedBase00
    Material.primary:    isDark ? MColors.solarizedCyan : MColors.solarizedBlue
    Material.accent:     isDark ? MColors.solarizedBlue : MColors.solarizedCyan

    header: ToolBar {
        Material.elevation: 3
        Material.background: appWnd.Material.background
        anchors.leftMargin: 0
        anchors.rightMargin: 0
        opacity: 0.7
        RowLayout {
            spacing: appWnd.baseSpacing
            anchors.fill: parent
            Item {

                Layout.fillWidth: true
                Layout.fillHeight: true
            }
            Label {
                id: toolBarInfoText
                z: 1
                Layout.alignment: Qt.AlignHCenter | Qt.AlignVCenter
                Layout.rightMargin: appWnd.padding
                opacity: 0
                text: qsTr("v.") + appWnd.appVersion + " "
                font {
                    family: MFonts.buiraFont
                    pixelSize: 12
                    italic: true
                }
                verticalAlignment: Text.AlignVCenter | Qt.AlignVCenter
                horizontalAlignment: Text.AlignHCenter
            }
            Item {

                Layout.fillWidth: true
                Layout.fillHeight: true
            }
        }
    }

    FadeStackLayout {
        id: fadeLayout
        MenuPage {
            pageIndex: StackLayout.index 
            pageActive: StackLayout.isCurrentItem 
            id: menuPage
        }
    }

    Dialog {
        id: permissionRationaleDialog
        title: qsTr("Требуются разрешения")
        anchors.centerIn: parent

        modal: true
        standardButtons: Dialog.Ok | Dialog.Cancel
        
        Label {
            width: parent.width
            wrapMode: Text.WordWrap
            text: qsTr("Для поиска соперников поблизости приложению необходимы разрешения на использование Bluetooth и геолокации. Пожалуйста, предоставьте их в следующем системном окне.")
        }

        onAccepted: {
            execRequestPermissionsChain()
        }
        onRejected: {
            appWnd.isDiscoveryRequested = false 
        }
    }

    Rectangle {
        id: qmlSplashOverlay

        anchors.fill: parent
        color: appWnd.Material.background
        z: 99999 
        MouseArea { anchors.fill: parent }
    }

    footer: ToolBar {
        id: footerToolBar
        Material.elevation: 3
        Material.background: appWnd.Material.background
        anchors.leftMargin: 0
        anchors.rightMargin: 0
        opacity: 0.7
        RowLayout {
            spacing: 2
            anchors.fill: parent
            Item {
                Layout.fillWidth: true
                Layout.fillHeight: true

            }
            Label {
                id: btStatusIndicator
                z: 1
                Layout.alignment: Qt.AlignRight
                Layout.rightMargin: appWnd.padding
                opacity: 0
                text: (AndroidUtils.isBluetoothOn) ? qsTr("BT on") : qsTr("BT off")
                color: appWnd.getTextColor(AndroidUtils.isBluetoothOn, appWnd.isDark)
                font {
                    family: MFonts.digitalFont.name
                    pixelSize: 12
                }
                verticalAlignment: Text.AlignVCenter | Qt.AlignVCenter
                horizontalAlignment: Text.AlignHCenter
            }
            Item {
                Layout.fillWidth: true
                Layout.fillHeight: true

            }
            Label {
                id: appVerText
                z: 1
                Layout.alignment: Qt.AlignRight
                Layout.rightMargin: appWnd.padding
                opacity: 0
                text: qsTr("v.") + appWnd.appVersion + " "
                font {
                    family: MFonts.digitalFont.name
                    pixelSize: 12
                }
                verticalAlignment: Text.AlignVCenter | Qt.AlignVCenter
                horizontalAlignment: Text.AlignHCenter
            }
        }
    }

    // ------------------- ИНИЦИАЛИЗАЦИЯ И СТАРТОВАЯ ПРОВЕРКА -------------------


    Component.onCompleted: {        
        PermissionManager.isMockMode = (appWnd.isDebugMode && !appWnd.isMobile)
        
        // Запрос обновления состояния «железа» (Bluetooth адаптера)
        AndroidUtils.checkHardwareStatus()
        
        console.log("=== Приложение успешно запущено ===")
        
        // Тихое обновление текущих статусов разрешений из С++ в QML без вызова диалогов ОС
        if (PermissionManager) {
            appWnd.updateCurrentPermissionsStatus()
        } else {
            console.warn("Менеджер PermissionManager не найден.")
        }
        console.log("===================================")
    }

    /**
     * @brief Считывает текущее состояние разрешений из ОС Android для первоначальной настройки UI

     */
    function updateCurrentPermissionsStatus() {
        console.log("Первоначальный аудит разрешений при старте...")
        
        // Предполагается, что в C++ методе/свойствах происходит простая проверка (check) без триггера нативных окон ОС
        let currentBt = PermissionManager.btPermissionStatus
        let currentLoc = PermissionManager.locPermissionStatus
        
        console.log("Статус Bluetooth при старте:", currentBt)
        console.log("Статус Location при старте:", currentLoc)
        
        // Здесь можно обновить локальные переменные или визуальные маркеры, если это необходимо
    }

    // ------------------- АВТОМАТИЧЕСКОЕ ОТСЛЕЖИВАНИЕ ИЗМЕНЕНИЙ СТАТУСА -------------------
    
    Connections {
        target: PermissionManager
        ignoreUnknownSignals: true


        function onBtPermissionStatusChanged() {
            console.log("Сигнал ОС: Статус Bluetooth изменен на:", PermissionManager.btPermissionStatus)
            appWnd.checkAutomaticDiscoveryStart()
        }

        function onLocPermissionStatusChanged() {
            console.log("Сигнал ОС: Статус Location изменен на:", PermissionManager.locPermissionStatus)
            appWnd.checkAutomaticDiscoveryStart()
        }
    }

    /**
     * @brief Проверяет условия и автоматически запускает поиск БЕЗ участия пользователя, 
     *        только если флаг намерения (isDiscoveryRequested) равен true
     */
    function checkAutomaticDiscoveryStart() {
        let isBtGranted = (PermissionManager.btPermissionStatus === Qt.PermissionStatus.Granted)
        let isLocGranted = (PermissionManager.locPermissionStatus === Qt.PermissionStatus.Granted)


        // Если пользователь явно ждет старта поиска и все права прямо сейчас были выданы
        if (appWnd.isDiscoveryRequested && isBtGranted && isLocGranted) {
            console.log("Реактивный запуск: все права получены асинхронно!")
            startDeviceDiscoveryProcessing()
        } 
        // Если флаг активен, но получено только первое из цепочки прав — идем дальше по цепочке
        else if (appWnd.isDiscoveryRequested) {
            execRequestPermissionsChain()
        }
        // Если appWnd.isDiscoveryRequested === false (например, при старте приложения), 
        // метод ничего не делает, системные окна не открываются.
    }

    // ------------------- ФУНКЦИИ КЛИКА И ЦЕПОЧКИ ЗАПРОСОВ -------------------
    
    /**
     * @brief Вызывается при первом нажатии на кнопку "Start Discovery"
     */
    function handleStartDiscoveryRequest() {

        console.log("Пользователь инициировал Discovery. Проверяем права...")
        
        if (!PermissionManager) return;

        let isBtGranted = (PermissionManager.btPermissionStatus === Qt.PermissionStatus.Granted)
        let isLocGranted = (PermissionManager.locPermissionStatus === Qt.PermissionStatus.Granted)

        if (isBtGranted && isLocGranted) {
            startDeviceDiscoveryProcessing()
        } else {
            // Взводим флаг ожидания — теперь QML имеет право запрашивать окна ОС и реагировать на их сигналы
            appWnd.isDiscoveryRequested = true
            execRequestPermissionsChain()
        }
    }

    /**
     * @brief Последовательный вызов нативных диалогов запроса прав
     */

    function execRequestPermissionsChain() {
        if (PermissionManager.btPermissionStatus !== Qt.PermissionStatus.Granted) {
            console.log("Запрос системного разрешения Bluetooth...")
            PermissionManager.requestBluetoothPermission()
            return; 
        }

        if (PermissionManager.locPermissionStatus !== Qt.PermissionStatus.Granted) {
            console.log("Запрос системного разрешения Геолокации...")
            PermissionManager.requestLocationPermission()
            return;
        }
    }

    /**
     * @brief Фактический старт поиска устройств
     */
    function startDeviceDiscoveryProcessing() {
        console.log("=== Запуск поиска других устройств (Discovery Started) ===")

        appWnd.isDiscoveryRequested = false 
        AndroidUtils.showToast(qsTr("Поиск устройств запущен..."), false)
    }

    // ---------------------------------------------------------------------------

    SequentialAnimation {
        id: startSequenceAnimation
        PauseAnimation { duration: 250 }
        ScriptAction {
            script: AndroidUtils.hideSplashScreen();
        }
        PauseAnimation { duration: 50 }
        ScriptAction {
            script: splashFadeAnimator.start();
        }
        NumberAnimation {
            targets: [toolBarInfoText, btStatusIndicator, appVerText]
            property: "opacity"

            from: 0.0
            to: 0.8
            duration: 1000
            easing.type: Easing.OutCubic
        }
    }

    OpacityAnimator {
        id: splashFadeAnimator
        target: qmlSplashOverlay
        from: 1.0
        to: 0.0
        duration: 800
        easing.type: Easing.InOutQuad
        onFinished: {
            qmlSplashOverlay.visible = false;
            if (!PermissionManager.anyPermissionUndetermined()){
                let msg = qsTr("First start or Permissions undetermined.")
                console.log(msg)

                AndroidUtils.showToast(msg, false)
            }
        }
    }

    Connections {
        target: AppController
        Component.onCompleted: console.log("Connections to AppController established")
        function onShowToastMessage(message: string) {
            AndroidUtils.showToast(message, false)
        }
    }

    Connections {
        target: Qt.application
        function onStateChanged(state) {
            if (state === Qt.ApplicationSuspended) {
                AppController.saveSetting();
            }

        }
    }

    Connections {
        target: appWnd
        function onSceneGraphInitialized() {
            if (!appWnd.isSplashRemoved) {
                appWnd.isSplashRemoved = true;
                startSequenceAnimation.start();
            }
        }
    }

    function getTextColor(isEnable, isDark) {
        if (isEnable) {
            return isDark ? Material.accent : Material.foreground
        }
        return MColors.getDisabledColor(Material.foreground, MColors.alphaDisabledText)
    }
}



