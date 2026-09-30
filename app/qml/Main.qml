#pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls
import QtQuick.Controls.Material
import QtQuick.Layouts
import QtQml
import QtCore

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
    visible: true
    visibility: (isMobile) ? Window.FullScreen : Window.Windowed
    flags: Qt.Window | Qt.ExpandedClientAreaHint | Qt.NoTitleBarBackgroundHint
    // ----- Qt provided visual children

    // 2. Инициализируем наш кастомный попап из отдельного файла
    StartupPermissionPopup {
        id: startupPopup

        // Передаем свойства внутрь компонента
        btPermission: globalBluetoothPermission
        locPermission: globalLocationPermission

        // Обрабатываем сигналы исхода проверки
        onPermissionsGranted: {
            statusText.text = "Все разрешения получены!\nДоступна сетевая игра."
            statusText.color = "green"
            //networkButton.enabled = true
        }

        onPermissionsDenied: {
            statusText.text = "Ограниченный режим.\nДоступна только локальная игра с AI ботом 🤖"
            statusText.color = "orange"
            // networkButton.enabled = false
        }
    }

    ColumnLayout{
        id:testLayout
        spacing: appWnd.baseSpacing
        Label {
            id: statusText
            text: "Ожидание завершения проверки..."
            font.pointSize: 16
            horizontalAlignment: Text.AlignHCenter
        }
        Item{
            id:topSpacer
            Layout.fillHeight:true
        }
        Button{
            id:hostButton
            Layout.alignment: Qt.AlignHCenter
            implicitWidth: 128
            implicitHeight: 42
            Material.elevation: 4
            text:qsTr("Host")
            onClicked: {
                console.log(`Host Button clicked`)
            }
        }
        Button{
            id:discoverButton
            Layout.alignment: Qt.AlignHCenter
            implicitWidth: 128
            implicitHeight: 42
            Material.elevation: 4
            text:qsTr("Discover")
            onClicked: {
                console.log(`Discover Button clicked`)
            }
        }
        Item{
            id:bottomSpacer
            Layout.fillHeight:true
        }
    }
    Component.onCompleted: {

    }
    //--------------------- non Visual items -------------------------------------

    // Вместо этого используем отложенную инициализацию.
    // Она сработает, когда окно гарантированно зарегистрируется в WindowManager смартфона.
    Timer {
        id: safetyStartupTimer
        interval: 350 // задержка в миллисекундах для безопасной отрисовки UI
        running: true
        repeat: false
        onTriggered: {
            console.log("Окно успешно отрисовано. Запуск проверки разрешений...");
            startupPopup.open()
            startupPopup.startCheckChain()
        }
    }

    // 1. Создаем объекты разрешений на верхнем уровне
    BluetoothPermission {
        id: globalBluetoothPermission
        communicationModes: BluetoothPermission.Access | BluetoothPermission.Advertise
    }

    LocationPermission {
        id: globalLocationPermission
        accuracy: LocationPermission.Precise
    }

    SequentialAnimation {
        id: showAnimation

        PauseAnimation {
            duration: 1000
        }
        NumberAnimation {
            targets: [appVerText]
            properties: "opacity"
            from: 0
            to: 0.8
            duration: 1500
            easing.type: Easing.OutBounce
        }

        PauseAnimation {
            duration: 1000
        }
        NumberAnimation {
            targets: [footerToolBar]
            properties: "opacity"
            from: 0.7
            to: 0.4
            duration: 1500
            easing.type: Easing.OutBounce
        }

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
}
