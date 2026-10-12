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
    // Required properties should be at the top.
    readonly property int screenOrientation: Qt.PortraitOrientation
    property var screenWidth: Screen.width
    property var screenHeight: Screen.height
    property var screenAvailableWidth: Screen.desktopAvailableWidth
    property var screenAvailableHeight: Screen.desktopAvailableHeight

    // Свойство для версии приложения
    property string appVersion
    property string buildQtVersion
    // Свойство-флаг для мобильной платформы
    property bool isMobile: Qt.platform.os === "android" || Qt.platform.os === "ios"
    // Свойство-флаг для режима отладки
    property bool isDebugMode

    // Автоматическое динамическое определение темы в Qt 6.11+
    property bool isDark: Application.styleHints.colorScheme === Qt.ColorScheme.Dark


    ///TODO add load/save in app Settings
    // Theme selection
    property real  baseSpacing: 8
    property real  padding: 16
    property real  m_radius: 12

    property string sourceTitle:qsTr("Math PvP Duel")
    // Флаг для предотвращения повторного запуска анимации при возврате в приложение
    property bool isSplashRemoved: false

    // -------------------- Глобальные стиль --------------------------------
    // Синхронизируем фон окна с Material.background
    color: Material.background

    // 🔹 Базовая тема Material (влияет на ripple, скругления, тени, default-цвета)
    Material.theme: isDark ? Material.Dark : Material.Light

    // 🔹 Solarized цвета через Material attached properties
    Material.background: isDark ? MColors.solarizedBase03 : MColors.solarizedBase3
    Material.foreground: isDark ? MColors.solarizedBase0 : MColors.solarizedBase00
    Material.primary:    isDark ? MColors.solarizedCyan : MColors.solarizedBlue
    Material.accent:     isDark ? MColors.solarizedBlue : MColors.solarizedCyan

    // ----- Signal declarations

    // ----- Size information
    /**
    * @brief
    * При работе с Android системами обычно выбирается базовый фрейм 360×640,
    * для адаптации под удлиненные экраны 18:9 можно использовать размер фрейма 360×720.
    * Размер фрейма для приложения на системе IOS чаще всего используется 375×812.
    */
    width: 360
    height: 720

    // ----- Then comes the other properties. There's no predefined order to these.
    visible: true // Окно открыто сразу, так как его закрывает оверлей
    visibility: (isMobile) ? Window.FullScreen : Window.Windowed
    flags: Qt.Window | Qt.ExpandedClientAreaHint | Qt.NoTitleBarBackgroundHint
    // ----- Qt provided visual children

    header: ToolBar{
        // 0..6 (рекомендуется 2..4 для футеров)
        Material.elevation: 3

        // Явный фон обязателен для корректной отрисовки тени
        Material.background: appWnd.Material.background

        // Чтобы левая/правая тень не обрезалась краями окна
        anchors.leftMargin: 0
        anchors.rightMargin: 0
        opacity: 0.7
        RowLayout {
            spacing: appWnd.baseSpacing
            anchors{
                fill: parent
            }
            Item{
                Layout.fillWidth: true
                Layout.fillHeight: true
            }
            Label {
                id:toolBarInfoText
                z: 1
                Layout.alignment: Qt.AlignHCenter | Qt.AlignVCenter
                Layout.rightMargin: appWnd.padding

                opacity:0

                text: qsTr("v.")+ appWnd.appVersion + " "
                font{
                    family: MFonts.buiraFont
                    pixelSize: 12
                    italic: true
                }
                verticalAlignment: Text.AlignVCenter | Qt.AlignVCenter
                horizontalAlignment: Text.AlignHCenter
            }
            Item{
                Layout.fillWidth: true
                Layout.fillHeight: true
            }
        }
    }
    //topPadding: appWnd.padding
    Item{
        id:mainScreen
        anchors.fill: appWnd.contentItem
        Label{
            id:testLabel
            text:qsTr("Test message")
        }
    }
    footer: ToolBar{
        id:footerToolBar
        // 0..6 (рекомендуется 2..4 для футеров)
        Material.elevation: 3

        // Явный фон обязателен для корректной отрисовки тени
        Material.background: appWnd.Material.background

        // Чтобы левая/правая тень не обрезалась краями окна
        anchors.leftMargin: 0
        anchors.rightMargin: 0
        opacity: 0.7
        RowLayout {
            spacing: 2
            anchors{
                fill: parent
            }
            Item{
                Layout.fillWidth: true
                Layout.fillHeight: true
            }
            Label {
                id:btStatusIndicator
                z: 1
                Layout.alignment: Qt.AlignRight
                Layout.rightMargin: appWnd.padding

                opacity:0

                text: (AndroidUtils.isBluetoothOn) ? qsTr("BT on") :qsTr("BT off")
                // Динамический выбор цвета
                color: appWnd.getTextColor( AndroidUtils.isBluetoothOn, appWnd.isDark )

                font{
                    family: MFonts.digitalFont.name
                    pixelSize: 12
                }
                verticalAlignment: Text.AlignVCenter | Qt.AlignVCenter
                horizontalAlignment: Text.AlignHCenter
            }
            Item{
                Layout.fillWidth: true
                Layout.fillHeight: true
            }
            Label {
                id:appVerText
                z: 1
                Layout.alignment: Qt.AlignRight
                Layout.rightMargin: appWnd.padding

                opacity:0

                text: qsTr("v.")+ appWnd.appVersion + " "
                font{
                    family: MFonts.digitalFont.name
                    pixelSize: 12
                }
                verticalAlignment: Text.AlignVCenter | Qt.AlignVCenter
                horizontalAlignment: Text.AlignHCenter
            }
        }
    }
    // Дублирующая заставка для реализации плавного Fade-эффекта
    Rectangle {
        id: qmlSplashOverlay
        anchors.fill: parent
        color: appWnd.isDark ? MColors.solarizedBase03 : MColors.solarizedBase3
        z: 99999 // Гарантированно поверх всего UI, включая шрифты и картинки
        // Оставляем visible: true и opacity: 1.0 по умолчанию

        // Защита от случайных кликов пользователя сквозь заставку во время анимации
        MouseArea { anchors.fill: parent }
    }

    Component.onCompleted: {
        AndroidUtils.checkHardwareStatus
        console.log("=== Приложение успешно запущено ===")

        // Выведет тип окна и его адрес памяти (например: ApplicationWindow_QMLTYPE_12(0x7ffd90))
        console.log("Корневое окно:", appWnd)

        //bluetoothManager.setPermission(Qt.PermissionStatus.Granted);
        //locationManager.setPermission(Qt.PermissionStatus.Granted);
        if (bluetoothManager ) {
            console.log("Активный компонент Bluetooth разрешений:", bluetoothManager )
            console.log("Имя объекта (objectName):", bluetoothManager.objectName)
            console.log("Текущий статус разрешения при старте:", bluetoothManager.status)
        } else {
            console.warn("Менеджер Bluetooth разрешений не найден или еще не инициализирован.")
        }

        if (locationManager ) {
            console.log("Активный компонент Location разрешений:", locationManager )
            console.log("Имя объекта (objectName):", locationManager.objectName)
            console.log("Текущий статус разрешения при старте:", locationManager.status)
        } else {
            console.warn("Менеджер Location разрешений не найден или еще не инициализирован.")
        }
        console.log("===================================")
    }
    // ---------------------------------------------------------------------------

    // --------------------------------- Dialogs ----------------------------------
    ShowRationaleDialog{
        id:rationalDialog

        onAccepted: {
            let msg = `Request permissions now`
            console.log( msg )

            if (bluetoothManager.status === Qt.PermissionStatus.Undetermined) {
                bluetoothManager.requestPermission()
            } else if (bluetoothManager.status === Qt.PermissionStatus.Denied) {
                console.log("Разрешение уже заблокировано. Нужно отправлять юзера в настройки ОС.")
            }
            if (locationManager.status === Qt.PermissionStatus.Undetermined) {
                locationManager.requestPermission()
            } else if (locationManager.status === Qt.PermissionStatus.Denied) {
                console.log("Разрешение уже заблокировано. Нужно отправлять юзера в настройки ОС.")
            }
        }
        onRejected: {
            let msg = `User dont won't request permissions`
            console.log( msg )
            AndroidUtils.showToast(qsTr("Don't request permissions. Enable only single game."), false)
        }
    }

    //--------------------- non Visual items -------------------------------------
    // Единая декларативная цепочка стартовой анимации приложения
    SequentialAnimation {
        id: startSequenceAnimation

        // Шаг 1: Небольшая пауза для разгрузки потока рендеринга
        PauseAnimation { duration: 200 }

        // Шаг 2: В одну миллисекунду тушим нативный сплэш и НАЧИНАЕМ растворять QML оверлей
        ParallelAnimation {
            ScriptAction {
                script: AndroidUtils.hideSplashScreen();
            }
            ScriptAction {
                script: splashFadeAnimator.start();
            }
        }

        // Шаг 3: Пока оверлей плавно тает, красиво проявляем текст версии приложения
        NumberAnimation {
            targets: [toolBarInfoText,btStatusIndicator,appVerText]
            property: "opacity"
            from: 0.0
            to: 0.8
            duration: 1200
            easing.type: Easing.OutBounce
        }
    }

    // Используем OpacityAnimator вместо NumberAnimation.
    // Он рендерится аппаратно на GPU в отдельном Render Thread, что гарантирует плавность.
    OpacityAnimator {
        id: splashFadeAnimator
        target: qmlSplashOverlay
        from: 1.0
        to: 0.0
        duration: 600 // Заметная глазу длительность
        easing.type: Easing.OutCubic

        // Когда Fade ПОЛНОСТЬЮ завершился:
        onFinished: {
            console.log("OpacityAnimator finished")
            qmlSplashOverlay.visible = false; // Отключаем заставку
            appWnd.checkCurrentPermissions();      // Безопасно запрашиваем разрешения
        }
    }

    BluetoothManager{
        id:bluetoothManager
        isMockMode: ( appWnd.isDebugMode && !appWnd.isMobile )
    }

    LocationManager{
        id:locationManager
        isMockMode: ( appWnd.isDebugMode && !appWnd.isMobile )
    }

    /**
    * @brief Ключевые моменты для Qt6:
    * Аспект         Описание
    * QML_SINGLETON	Позволяет обращаться к классу как AppController напрямую в QML
    * Connections	Основной способ подключения к сигналам в Qt6 QML
    * Имя функции	on<Сигнал>Changed (с заглавной буквы после on)
    * Аргументы	Принимаются в порядке, как в signals C++
    */
    Connections {
        target: AppController
        Component.onCompleted: console.log("Connections to AppController established")
        
        function onShowToastMessage( message:string ){
            console.log("recive onShowToastMessage:")
            AndroidUtils.showToast(message, false)
        }
    }

    Connections {
        target: Qt.application
        function onStateChanged(state) {
            if (state === Qt.ApplicationSuspended) {
                console.log(`Current application state ${state}`);
                AppController.saveSetting();
            }
        }
    }

    // Ловим момент, когда графический контекст GPU Adreno на 100% готов к выводу пикселей
    Connections {
        target: appWnd

        function onSceneGraphInitialized() {
            if (!appWnd.isSplashRemoved) {
                appWnd.isSplashRemoved = true;

                // Запускаем стартовый таймлайн.
                startSequenceAnimation.start();
            }
        }
    }

    function getTextColor( isEnable, isDark ){
        if (isEnable ){
            return isDark ? Material.accent : Material.foreground
        }
        // Если выключен/disabled — Material-прозрачность от текущего foreground
        // Qt.alpha(Material.foreground, MColors.alphaDisabledText)
        return MColors.getDisabledColor(Material.foreground, MColors.alphaDisabledText)
    }

    function checkCurrentPermissions() {
        // Защита от ситуации, когда лоадеры еще не успели создать объекты в памяти
        if (!bluetoothManager || !locationManager) return;

        let msg = `bluetoothManager.status: ${bluetoothManager.status}, locationManager.status: ${locationManager.status}`
        console.log(msg)

        if (bluetoothManager.status === Qt.PermissionStatus.Undetermined ||
                locationManager.status === Qt.PermissionStatus.Undetermined) {

            console.log("First start or Permissions undetermined. Showing rationale msg.")

            rationalDialog.open()
        }
    }
}
