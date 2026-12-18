# Код-ревью MathPvP: сводка

> Исторический снимок. Часть перечисленных ниже проблем уже исправлена; актуальное состояние — в [`ARCHITECTURE.md`](ARCHITECTURE.md).

Область: ветка `foreground_service` @ `18811a8` (+ незакоммиченные `app/android/AndroidManifest.xml`, `opencode.json`).
Стек: Qt 6.11.0 / C++17 / QML, Android (targetSdk 35, minSdk 26), Kotlin-слой поверх `QtActivity`.

## Чем проверялось

```sh
cmake -G Ninja -B build/Desktop-Debug -DCMAKE_BUILD_TYPE=Debug -DCMAKE_PREFIX_PATH=/opt/qt/v6.11.0/gcc_64
cmake --build build/Desktop-Debug          # ПАДАЕТ, см. C-1
qmllint app/qml/*.qml                       # без qmldir даёт ложные import-warnings
# Android-артефакты: build/Qt_6_11_0_for_Android_arm64_v8a_Debug/app/android-build-MathPvP
```

Kotlin-слой компилируется (`build/intermediates/built_in_kotlinc/.../MainActivity.class` существует),
`build.gradle`/`gradle.properties` совпадают со шаблоном Qt (`/opt/qt/v6.11.0/android_arm64_v8a/src/android/templates/`).

## Приоритеты

| # | Критичность | Локация | Проблема |
|---|---|---|---|
| C-1 | 🔴 Блокер | `plugins/androidutils/androidutils.h:71` | Desktop-сборка не компилируется: `QJniObject`/`QNativeInterface::QAndroidApplication` используются без `#ifdef Q_OS_ANDROID` |
| H-2 | 🟠 Высокая | `app/main.cpp:122-127` | Release-сборка не компилируется: лямбда захватывает несуществующую `url` |
| H-3 | 🟠 Высокая | `app/qml/Main.qml:132-140` | `qmlSplashOverlay` без размеров (`anchors.fill` закомментирован) — оверлей 0×0, fade невидим |
| H-4 | 🟠 Высокая | `app/qml/Main.qml:273` | Инвертировано условие тоста «Permissions undetermined» |
| H-5 | 🟠 Высокая | `app/qml/MenuPage.qml:113` | Сигнал `showGamePage` никто не обрабатывает → «Create Math» ни к чему не ведёт |
| H-6 | 🟠 Высокая | `plugins/androidutils/androidutils.cpp:206` | Запуск FGS типа `connectedDevice` без проверки runtime-разрешений → `SecurityException` на Android 14+ |
| H-7 | 🟠 Высокая | `MainActivity.kt` + `Main.qml:313` | Если `setQtRendered()` не вызван, `onPreDraw` вечно возвращает `false` → вечный сплэш (нет таймаута) |
| H-8 | 🟠 Высокая | `app/qml/StartupPermissionPopup.qml` | Мёртвый код: в `QML_FILES`, но нигде не инстанцируется; дублирует `ShowRationaleDialog` |
| H-9 | 🟠 Высокая | `docs/NearConnectionService.md`, `docs/NearbyConnectionWorkflow.md` | Docs описывают C++ `NearbyManager`/JNI-колбэки/ACTION_STOP, которых нет в коде — сервис-заглушка |
| M-10 | 🟡 Средняя | `plugins/core/appcontroller.cpp` | `initialize()`/`saveSetting()` пустые; `saveSetting()` вызывается из QML впустую |
| M-11 | 🟡 Средняя | `plugins/androidutils/androidutils.h` | `instance()` объявлен, но не определён (link error при использовании) |
| M-12 | 🟡 Средняя | `app/qml/MenuPage.qml:62-75` | Отладочные кнопки запуска/остановки сервиса в проде; «Joint to Math» (опечатка) ведёт в настройки |
| M-13 | 🟡 Средняя | `app/qml/PermissionManager.qml:19` | Опечатка `mocLocPermissionStatus` |
| M-14 | 🟡 Средняя | `plugins/androidutils/androidutils.cpp:165` | `isWifiOn()` на desktop `true`, `isBluetoothOn()` `false` — рассинхрон эмуляции |
| M-15 | 🟡 Средняя | `MainActivity.kt:31` | `isQtRendered` не сбрасывается в `onCreate` — stale после пересоздания Activity |

Подробности по компонентам: `review-01-appcontroller.md`, `review-02-androidutils.md`,
`review-03-permissions.md`, `review-04-mainwindow.md`, `review-05-android.md`.

## Сквозные замечания (DRY)

- Версия приложения дублируется в шапке и подвале `Main.qml` (два `Label` с одним текстом).
- Имя пакета `io.github.zanyxdev.mathpvp` продублировано в `CMakeLists.txt:5`, `main.cpp:151`, `AndroidManifest.xml`, `build.gradle` (`androidPackageName`).
- Строки русской локализации Android захардкожены в `StartupPermissionPopup.qml` (без `qsTr`) — вне i18n.
- Каталог `docs/` больше не пуст, но два файла в нём описывают несуществующую архитектуру (см. H-9).
