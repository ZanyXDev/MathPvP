# Архитектура MathPvP — фактическое состояние

Документ описывает **то, что есть в коде**, а не целевой дизайн. Снимок: ветка `ui_side`, коммит `2d166bb`; desktop-сборка `Release` и headless-запуск проверены. Дизайн-планы по Nearby лежат отдельно и помечены как таковые.

## 1. Общая картина

```mermaid
graph TD
    CMAKE[CMakeLists.txt] --> APP[app: Qt executable + QML module]
    CMAKE --> CORE[CoreModule]
    CMAKE --> ANDROIDUTILS[AndroidUtilsModule]
    CMAKE --> VER[Версия из git-тега / version.txt]

    APP --> MAIN[app/main.cpp]
    MAIN --> ENGINE[QQmlApplicationEngine]
    ENGINE --> QML[Main.qml + QML-компоненты]
    ENGINE --> I18N[:/i18n, Qt Controls i18n]

    QML --> PM[PermissionManager.qml]
    QML --> AC[AppController]
    QML --> AU[AndroidUtils]
    QML --> MENU[MenuPage -> ShowRationaleDialog]
    QML --> THEME[MColors / MFonts]

    AU --> JNI[JNI: MainActivity, ContextCompat, ActivityCompat]
    JNI --> MA[MainActivity.kt]
    JNI --> SVC[NearbyConnectionService.kt]
```

Проект — тонкий QML-клиент с двумя C++ плагинами. Бизнес-логики почти нет: `AppController` пока пуст, сетевой обмен не реализован.

## 2. Модули и регистрация

| Модуль | URI | Что даёт |
|---|---|---|
| `app` | `io.github.zanyxdev.mathpvp` | executable, `Main.qml` и все QML-компоненты, переводы, ресурсы |
| `CoreModule` | `io.github.zanyxdev.mathpvp.core` | `AppController` (`QML_ELEMENT` + `QML_SINGLETON`) |
| `AndroidUtilsModule` | `io.github.zanyxdev.mathpvp.androidutils` | `AndroidUtils` (`QML_ELEMENT` + `QML_SINGLETON`) |

`qt_add_qml_module` сам регистрирует типы и moc; вручную файлы не генерируются. Все QML-файлы перечислены в `app/CMakeLists.txt` → `QML_FILES`. Синглтоны `MColors`, `MFonts`, `PermissionManager` имеют `pragma Singleton` **и** `QT_QML_SINGLETON_TYPE TRUE`; при поломке одного из условий ошибка видна как `objectCreationFailed`.

`QML_DEV_IMPORT_PATH` задаётся только для `CMAKE_BUILD_TYPE=Debug` (строгое сравнение). `build/compile_commands.json` — симлинк на compile DB последней конфигурации; `.clangd` ожидает каталог `build/Desktop-Debug`.

## 3. Точка входа

`app/main.cpp`:

1. Устанавливает organization/application/version из compile definitions (`PACKAGE_NAME_STR`, `ACTIVITY_NAME_STR`, `VERSION_STR`).
2. Создаёт `QGuiApplication`; грузит перевод приложения из `:/i18n` и переводы Qt Quick Controls.
3. В debug включает логи `qt.qml.binding.removal.info` и `qt.qml.imports.debug`, добавляет путь импорта из `QML_DEV_IMPORT_PATH`, сканирует `://qt/qml` (результат сейчас не используется).
4. Подключает обработчики `objectCreationFailed` и `objectCreated`: при провале создания QML вызывают `QCoreApplication::exit(-1)`.
5. Через `setInitialProperties` передаёт `isDebugMode`, `appVersion`, `buildQtVersion`.
6. `engine.loadFromModule("io.github.zanyxdev.mathpvp", "Main")` и `QCoreApplication::exec()`.

Счётчики `total_tokens_burned` / `total_agent_loops_until_giving_up` в комментарии — осознанная конвенция репозитория, не мусор.

## 4. QML-слой

```text
Main.qml (ApplicationWindow)
├── header: ToolBar (toolBarInfoText — версия)
├── FadeStackLayout
│   └── MenuPage (единственная страница)
│       ├── Button «Create Math» -> evaluatePermissionState()
│       ├── Button «Joint to Math» -> nativeOpenAppSettings()
│       ├── Button «Start / Stop Foreground Service» (debug-кнопки)
│       └── ShowRationaleDialog
├── qmlSplashOverlay (Rectangle с z=99999, anchors.fill: parent)
├── footer: ToolBar (btStatusIndicator, appVerText)
└── Connections: AppController, Qt.application, onSceneGraphInitialized
```

- Тема: `Application.styleHints.colorScheme` → Material Light/Dark + палитра `MColors` (Solarized).
- Окно: 360×720, портретная ориентация задаётся в манифесте; на мобильных — fullscreen.
- `FadeStackLayout` умеет кросс-фейд страниц, но сейчас содержит только `MenuPage`, поэтому переходам нечего анимировать.
- `StartupPermissionPopup.qml` есть в `QML_FILES`, но нигде не инстанцируется; дублирует логику `ShowRationaleDialog` + `PermissionManager`. Строки в нём хардкодом на русском, вне i18n.

### QML-синглтоны

| Синглтон | Роль |
|---|---|
| `MColors` | цвета Solarized, `getDisabledColor(foreground, alpha)` |
| `MFonts` | `FontLoader` для Buira, droidsansmono, 681-font, nasalization; пути `qrc:/assets/fonts/...` |
| `PermissionManager` | агрегатор статусов BT/geo и мост к `POST_NOTIFICATIONS`; mock-режим для desktop-debug |
| `AppController` | `initialize()` / `saveSetting()` — пустые; сигнал `showToastMessage` не эмитится |
| `AndroidUtils` | C++ JNI-мост, см. §7 |

## 5. Запуск и сплэш

Android-часть держит первый кадр в `MainActivity.onCreate()` через `OnPreDrawListener`, пока `isQtRendered == false`. Флаг `@Volatile`, сбрасывается в `onCreate` (защита от stale-состояния при пересоздании Activity), выставляется статическим `setQtRendered()`.

```mermaid
sequenceDiagram
    participant OS as Android
    participant MA as MainActivity.kt
    participant W as Main.qml
    participant AU as AndroidUtils

    OS->>MA: onCreate -> OnPreDrawListener (return false)
    W->>W: onSceneGraphInitialized
    W->>W: startSequenceAnimation (Pause 250 ms)
    W->>AU: hideSplashScreen()
    AU->>MA: callStaticMethod("setQtRendered")
    MA->>MA: isQtRendered = true -> onPreDraw return true
    W->>AU: Pause 50 ms
    W->>W: splashFadeAnimator 1 -> 0 (800 ms)
    W->>W: qmlSplashOverlay.visible = false
```

`qmlSplashOverlay` имеет `anchors.fill: parent` и перекрывает UI до готовности сцены. Единственный стартовый прогон защищён `isSplashRemoved`. По завершении анимации сейчас показывается тост «First start or Permissions undetermined» при **отсутствии** неопределённых разрешений — условие инвертировано (подтверждено headless-прогоном).

Риск: если QML не загрузился или `hideSplashScreen()` не вызван, `onPreDraw()` возвращает `false` бесконечно — таймаута нет.

## 6. Поток разрешений

`PermissionManager.qml` держит два декларативных объекта Qt Core — `BluetoothPermission` (`Access | Advertise`) и `LocationPermission` (`Precise`) — и один QtObject-мост для уведомлений. Публичные статусы `btPermissionStatus`, `locPermissionStatus`, `notifyPermissionStatus` переключаются `Binding` между реальными объектами и mock-значениями в зависимости от `isMockMode`.

`isMockMode` выставляется в `Main.qml` как `isDebugMode && !isMobile`: на desktop в debug можно подменять статусы через `setPermission()` / `clearPermission()`.

```mermaid
sequenceDiagram
    participant U as Пользователь
    participant M as MenuPage
    participant P as PermissionManager
    participant D as ShowRationaleDialog
    participant AU as AndroidUtils
    participant OS as Android

    U->>M: «Create Math»
    M->>P: btPermissionStatus / locPermissionStatus
    alt оба Granted
        M->>M: showGamePage() — обработчика нет
    else хотя бы один Denied
        M->>AU: toast + nativeOpenAppSettings()
    else есть Undetermined
        M->>D: openWithReason(info)
        D->>P: onAccepted -> request()
        P->>OS: BluetoothPermission.request() + LocationPermission.request()
        P->>AU: requestNotificationPermission()
    end
```

Особенности:

- `notifyPermissionStatus` — снимок на момент `refresh()`; у Qt нет декларативного типа для `POST_NOTIFICATIONS`. После ответа пользователя в системном диалоге QML сам не обновится: нужно вызывать `refreshNotificationStatus()`.
- `request()` запрашивает BT + geo + notification вместе; `BluetoothPermission.request()` и `LocationPermission.request()` вызываются без ожидания между ними.
- В `MenuPage` закомментирован `Connections` на изменение статусов: после выдачи прав пользователю нужно нажать кнопку снова.
- `allPermissionGranted()` и `anyPermissionUndetermined()` определены в `PermissionManager`, но **`allPermissionGranted()` не используется** перед запуском сервиса.

### Разрешения манифеста

Объявляются в `app/CMakeLists.txt` через `qt_add_android_permission`, кроме `BLUETOOTH_SCAN`, которому нужен `android:usesPermissionFlags="neverForLocation"` в `AndroidManifest.xml`.

| Группа | Разрешения и условия |
|---|---|
| Уведомления | `POST_NOTIFICATIONS` (minSdk 33), `VIBRATE` |
| Foreground service | `FOREGROUND_SERVICE`, `FOREGROUND_SERVICE_CONNECTED_DEVICE` |
| Bluetooth ≤ 30 | `BLUETOOTH`, `BLUETOOTH_ADMIN` (maxSdk 30) |
| Bluetooth ≥ 31 | `BLUETOOTH_ADVERTISE`, `BLUETOOTH_CONNECT` (minSdk 31), `BLUETOOTH_SCAN` (minSdk 31, manifest) |
| Геолокация | `ACCESS_COARSE_LOCATION` (maxSdk 28), `ACCESS_FINE_LOCATION` (minSdk 29, maxSdk 31) |
| Wi-Fi Nearby | `ACCESS_WIFI_STATE` / `CHANGE_WIFI_STATE` (maxSdk 31), `NEARBY_WIFI_DEVICES` (minSdk 32) |
| Хранилище | `READ_EXTERNAL_STORAGE` |

Сервис объявлен как `android:foregroundServiceType="connectedDevice"`, activity — `io.github.zanyxdev.mathpvp.MainActivity` с темой `Theme.App.Starting`.

## 7. Android / C++ мост

`AndroidUtils` — QML-синглтон с приватным конструктором и `QAtomicPointer`. На всех платформах линкуется один и тот же модуль, поэтому каждая ветка имеет desktop-заглушку.

| Метод | Android | Desktop |
|---|---|---|
| `showToast(msg, isLong)` | `Toast.makeText` в Android main thread | `qDebug()` |
| `hideSplashScreen()` | `MainActivity.setQtRendered()` | `qDebug()` |
| `nativeOpenAppSettings()` | `ACTION_APPLICATION_DETAILS_SETTINGS` | `qDebug()` |
| `checkHardwareStatus()` | `emit connectivityChanged()` | то же |
| `isBluetoothOn()` / `isWifiOn()` | JNI: `getSystemService` → адаптер → `isEnabled` | `false` / `true` (рассинхрон) |
| `notificationPermissionStatus()` / `requestNotificationPermission()` | `ContextCompat` / `ActivityCompat`, request code 112 | `Granted` / `qDebug()` |
| `startService()` / `stopService()` | `startForegroundService` / `stopService` по имени `<pkg>.NearbyConnectionService` | no-op |

`m_isServiceRunning` — `std::atomic<bool>`: не даёт запустить сервис дважды и снимает флаг при `aboutToQuit`. Но флаг не синхронизирован с реальным жизненным циклом сервиса: если ОС убьёт сервис (`START_NOT_STICKY`), флаг останется `true` и повторный старт станет no-op.

`NearbyConnectionService.kt` — заглушка: `onCreate()` создаёт канал `connected_device_channel`, `onStartCommand()` показывает уведомление «Матч активен» и возвращает `START_NOT_STICKY`, `onDestroy()` снимает уведомление. Ни `ConnectionsClient`, ни JNI-колбэков, ни `ACTION_STOP`, ни `onTaskRemoved` в коде нет.

## 8. Состояние и локализация

- Персистентности нет: `AppController::saveSetting()` пуст, вызывается при `Qt.ApplicationSuspended`; в `Main.qml` есть `///TODO add load/save in app Settings`.
- Переводы: `qt_add_translations` с `TS_FILES` `MathPvP_ru_RU.ts` и `MathPvP_en.ts`, ресурсы под префиксом `/i18n`. `QTranslator::load(QLocale, "MathPvP", "_", ":/i18n")`.
- Шрифты и картинки пакуются `qt_add_resources` с префиксом `/assets`; `MFonts.qml` грузит их через `qrc:/assets/fonts/...`.
- `deploy/` содержит готовые артефакты деплоя и заигнорирован Git.

## 9. Сборка, версия, проверка

- Версия: `git describe --tags --abbrev=0` → убирается `v`/`V`; fallback `version.txt`; дефолт `0.0.1`. `versionCode = major*10000 + minor*100 + patch`.
- `BUILD_TEST OFF`, `add_subdirectory(tests)` закомментирован, каталога `tests/` нет; `ctest` ничего не запускает.
- Проверено на снимке: `cmake --build build -j4` (Release) — успешно; `qmllint -I build/qt/qml app/qml/*.qml` — только известные предупреждения про синглтоны в исходниках; `QT_QPA_PLATFORM=offscreen ./build/app/MathPvP` — QML создаётся, в логах тост с неверным условием.

## 10. Известные разрывы и риски

| Приоритет | Где | Суть |
|---|---|---|
| Высокий | `Main.qml`, splash `onFinished` | Тост «Permissions undetermined» показывается при инвертированном условии |
| Высокий | `MenuPage.qml` | Сигнал `showGamePage` никто не слушает; игровой страницы нет |
| Высокий | `AndroidUtils::startService()` | Нет проверки `PermissionManager.allPermissionGranted()` перед FGS типа `connectedDevice`; на Android 14+ возможен `SecurityException` |
| Высокий | `MainActivity.kt` | Нет страховочного таймаута для `onPreDraw()` → риск вечного сплэша |
| Средний | `NearbyConnectionService.kt` | Уведомление FGS на Android 13+ может не отображаться без `POST_NOTIFICATIONS`; разрешение не запрашивается перед стартом |
| Средний | `PermissionManager` / `MenuPage` | Статус уведомлений не обновляется автоматически; `Connections` на смену статусов BT/geo закомментирован |
| Средний | `MenuPage.qml` | Debug-кнопки Start/Stop FGS в боевом меню; «Joint to Math» ведёт в настройки |
| Средний | `AppController` | `initialize()`/`saveSetting()` пустые, `showToastMessage` не эмитится |
| Средний | `AndroidUtils` | `m_isServiceRunning` может разойтись с реальным состоянием сервиса |
| Низкий | `AndroidUtils` | Desktop: `isWifiOn() == true`, `isBluetoothOn() == false` |
| Низкий | `StartupPermissionPopup.qml` | Мёртвый компонент, русские строки без `qsTr` |
| Низкий | `docs/` | `NearConnectionService.md` / `NearbyConnectionWorkflow.md` описывают несуществующий NearbyManager (помечены как планы) |

Относительно `docs/review-00-summary.md` уже исправлены: desktop-сборка (`QJniObject` под `Q_OS_ANDROID`), Release-лямбда в `main.cpp`, размер `qmlSplashOverlay`, опечатка `mocLocPermissionStatus`, отсутствующее `instance()`, сброс `isQtRendered` в `onCreate`. Review-файлы — исторические снимки, не актуальное состояние.

## 11. Карта документации

| Файл | Что это |
|---|---|
| `docs/ARCHITECTURE.md` | Этот документ — источник истины по текущему коду |
| `docs/review-00-summary.md` | Сводка ревью на старом коммите; часть замечаний устарела |
| `docs/review-01..05-*.md` | Детальные снимки по компонентам |
| `docs/NearConnectionService.md` | Дизайн-план JNI/Nearby, **не реализовано** |
| `docs/NearbyConnectionWorkflow.md` | Целевой сценарий матча, **не реализовано** |
| `docs/lldb_setup.md` | Заметки по отладке |
