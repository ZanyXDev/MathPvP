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

    FadeStackLayout {
        id: fadeLayout
        MenuPage {
            rationalDialog:rationalDialog
            pageIndex: StackLayout.index // (присоединенное свойство) — указывает порядковый номер конкретного элемента внутри StackLayout.
            pageActive: StackLayout.isCurrentItem //(присоединенное свойство, bool) — сообщает, является ли данный элемент сейчас активным (видимым)

            id: menuPage
        }
    }

    // Дублирующая заставка для реализации плавного Fade-эффекта
    // Заставка лежит ВНЕ StackLayout, но ниже по коду (значит, она выше по Z-слою)
    Rectangle {
        id: qmlSplashOverlay
        //anchors.fill: parent
        color: appWnd.isDark ? MColors.solarizedBase03 : MColors.solarizedBase3
        z: 99999 // Гарантированно поверх всего UI, включая шрифты и картинки
        // Оставляем visible: true и opacity: 1.0 по умолчанию
        // Защита от случайных кликов пользователя сквозь заставку во время анимации
        MouseArea { anchors.fill: parent }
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

    /**
      * @note
      * Синглтон инициализируется раньше, чем создается ApplicationWindow, и не видит его id.
    */
    Component.onCompleted: {        
        // Как только окно создано, настраиваем  синглтон
        PermissionManager.isMockMode = (appWnd.isDebugMode && !appWnd.isMobile)

        AndroidUtils.checkHardwareStatus()
        console.log("=== Приложение успешно запущено ===")

        // Выведет тип окна и его адрес памяти (например: ApplicationWindow_QMLTYPE_12(0x7ffd90))
        console.log("Корневое окно:", appWnd)

        if ( PermissionManager ) {
            console.log("Активный компонент разрешений (objectName):",    PermissionManager.objectName )
            console.log("Текущий статус Bluetoth разрешения при старте:", PermissionManager.btPermissionStatus )
            console.log("Текущий статус Location разрешения при старте:", PermissionManager.locPermissionStatus )
        } else {
            console.warn("Менеджер PermissionManager разрешений не найден или еще не инициализирован.")
        }

        console.log("===================================")
    }
    // ---------------------------------------------------------------------------

    // --------------------------------- Dialogs ----------------------------------
    ShowRationaleDialog{
        id:rationalDialog

        onAccepted: {

            console.log( `Request permissions now` )
            let disableBT = (PermissionManager.btPermissionStatus === Qt.PermissionStatus.Denied)
            let disableLoc = (PermissionManager.locPermissionStatus === Qt.PermissionStatus.Denied)

            if (disableBT || disableLoc){
                AndroidUtils.showToast(qsTr("Permissions is denied. Please enable it."), false)
                AndroidUtils.nativeOpenAppSettings()
            }

            if ( PermissionManager.btPermissionStatus === Qt.PermissionStatus.Undetermined) {
                PermissionManager.requestBt()
            }
            if (PermissionManager.locPermissionStatus === Qt.PermissionStatus.Undetermined) {
                PermissionManager.requestLoc()
            }
        }
        onRejected: {            
            console.log( `User dont won't request permissions` )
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
            if ( !PermissionManager.checkCurrentPermissions() ){
                console.log("First start or Permissions undetermined. Showing rationale msg.")

                rationalDialog.open()
            }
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


}
