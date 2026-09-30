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
    visible: false
    visibility: (isMobile) ? Window.FullScreen : Window.Windowed
    flags: Qt.Window | Qt.ExpandedClientAreaHint | Qt.NoTitleBarBackgroundHint
    // ----- Qt provided visual children

    Item{
        Label{
            id:testLabel
            text:qsTr("Test message")
        }
    }

    // ВАЖНО: Дублирующая заставка для реализации плавного Fade-эффекта
    Rectangle {
        id: qmlSplashOverlay
        anchors.fill: parent
        color: appWnd.isDark ? MColors.solarizedBase03 : MColors.solarizedBase3
        z: 99999 // Гарантированно поверх всего UI, включая шрифты и картинки

        // Движок Qt Quick обеспечит идеальную плавность Fade-анимации
        Behavior on opacity {
            NumberAnimation {
                duration: 350 // Длительность растворения в миллисекундах
                easing.type: Easing.OutCubic
            }
        }

        // Защита от случайных кликов пользователя сквозь заставку во время анимации
        MouseArea { anchors.fill: parent }
    }

    Component.onCompleted: {
        // Сигнализируем в Java, что QML-граф готов. Родной сплэш убирается,
        // но под ним пользователь видит наш qmlSplashOverlay. Переход бесшовен!
        AndroidUtils.hideSplashScreen();

        // Запускаем мягкое растворение оверлея
        qmlSplashOverlay.opacity = 0.0;

        // Запрашиваем рантайм-разрешения (они отобразятся уже поверх UI)

    }
    //--------------------- non Visual items -------------------------------------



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
