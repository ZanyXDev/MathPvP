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
    // Флаг для предотвращения повторного запуска анимации при возврате в приложение
    property bool isSplashRemoved: false
    // Флаг-счетчик кадров (Безопасная замена disconnect)
    property int renderedFramesCount: 0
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
            spacing: 0
            anchors{
                fill: parent
            }
            Item{
                Layout.fillWidth: true
                Layout.fillHeight: true
            }
            Label {
                id:appVerText
                z: 1
                Layout.alignment: Qt.AlignRight

                opacity:0

                text: qsTr("v.")+ appWnd.appVersion + " "
                font{
                    family: MFonts.digitalFont.name
                    pixelSize: 11
                    bold: true
                }
                verticalAlignment: Text.AlignVCenter | Qt.AlignVCenter
                horizontalAlignment: Text.AlignHCenter
            }
        }
    }
    // ВАЖНО: Дублирующая заставка для реализации плавного Fade-эффекта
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

    }
    //--------------------- non Visual items -------------------------------------

    // Создаем объекты разрешений на верхнем уровне
    BluetoothPermission {
        id: globalBluetoothPermission
        communicationModes: BluetoothPermission.Access | BluetoothPermission.Advertise
    }

    LocationPermission {
        id: globalLocationPermission
        accuracy: LocationPermission.Precise
    }

    // 1. Используем OpacityAnimator вместо NumberAnimation.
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
            qmlSplashOverlay.visible = false; // Отключаем заставку
            //requestPermissions();             // Безопасно запрашиваем разрешения
        }
    }

    // Единая декларативная цепочка стартовой анимации приложения
    SequentialAnimation {
        id: startSequenceAnimation

        // Даем Qt Quick 300 мс на стабилизацию Scene Graph перед скрытием системного окна
        PauseAnimation { duration: 300 }

        // Мгновенно тушим родной Android-сплэш. Под ним сразу виден наш qmlSplashOverlay
        ScriptAction {
            script: AndroidUtils.hideSplashScreen();
        }

        // Пример: Красиво проявляем текст версии с эффектом Bounce (как у вас)
        NumberAnimation {
            target: appVerText
            property: "opacity"
            from: 0.0
            to: 0.8
            duration: 1500
            easing.type: Easing.OutBounce
        }
        PauseAnimation { duration: 300 }
        NumberAnimation {
            target: footerToolBar
            properties: "opacity"
            from: 0.7
            to: 0.4
            duration: 1500
            easing.type: Easing.OutBounce
        }
        // Даем зафиксировать зеленый экран на 300 мс (чтобы глаз привык и подготовился к Fade)
        PauseAnimation { duration: 300 }

        // Запускаем аппаратный OpacityAnimator
        ScriptAction {
            script: splashFadeAnimator.start();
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
    // Фикс для Huawei/Adreno: Ждем, пока Qt гарантированно синхронизирует контекст OpenGL/Vulkan
    // Безопасный перехват кадров Honor/Huawei без использования аварийного метода disconnect()
    Connections {
        target: appWnd
        function onAfterSynchronizing() {
            // Считаем кадры синхронизации Scene Graph
            appWnd.renderedFramesCount++;

            // Запускаем анимационную цепочку ровно на втором кадре готовности GPU.
            // К этому моменту контекст Adreno полностью стабилен и буферы заполнены.
            if (appWnd.renderedFramesCount === 3) {
                startSequenceAnimation.start();
            }
        }
    }
}
