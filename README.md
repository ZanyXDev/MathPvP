# MathPvP

Входная точка по проекту. Подробная карта: [`docs/ARCHITECTURE.md`](docs/ARCHITECTURE.md).

MathPvP — кроссплатформенный Qt 6 / QML проект (Android — основная цель, desktop — для быстрой итерации) для будущей игры «математический PvP». Сейчас это **каркас прототипа**: есть меню, тема, заставка, слой разрешений, JNI-мост и foreground-сервис-заглушка. Игрового цикла, поиска соперников и обмена ходами пока нет.

## Что есть в коде

- `QGuiApplication` + `QQmlApplicationEngine`, загрузка корневого QML через `loadFromModule("io.github.zanyxdev.mathpvp", "Main")`.
- QML-синглтоны: `MColors` (палитра Solarized), `MFonts` (шрифты из ресурсов), `PermissionManager` (Bluetooth / геолокация / уведомления).
- C++ QML-синглтоны: `AppController` (пока пустой каркас) и `AndroidUtils` (тосты, настройки, сплэш, состояние BT/Wi-Fi, управление сервисом).
- Android: `MainActivity` удерживает первый кадр до готовности Qt; `NearbyConnectionService` показывает foreground-уведомление, но не реализует Google Nearby Connections.
- Локализация `ru`/`en` через `qt_add_translations` и `:/i18n`.
- Версия берётся из последнего git-тега (`v` отбрасывается), fallback — `version.txt`.

## Стек

| Слой | Технологии |
|---|---|
| Языки | C++17, QML, Kotlin (Android) |
| Qt-модули | Core, Gui, Qml, Quick, QuickControls2 (Material), Network, ShaderTools, LinguistTools |
| Сборка | CMake ≥ 3.20 + Ninja; Android — через киты Qt Creator |
| Minimum Android | SDK 26, target SDK 35 |
| Пакет | `io.github.zanyxdev.mathpvp` |

## Структура

```text
app/
  main.cpp                  точка входа, локализация, initial properties, QML engine
  qml/                      Main.qml, MenuPage.qml, синглтоны и диалоги
  android/                  Manifest, ресурсы, MainActivity.kt, NearbyConnectionService.kt
  i18n/                     MathPvP_ru_RU.ts, MathPvP_en.ts
plugins/
  core/                     AppController — бизнес-логика (каркас)
  androidutils/             AndroidUtils — JNI-мост и desktop-эмуляция
assets/                     шрифты и изображения (пакуются в ресурсы)
docs/                       архитектура, review-отчёты, дизайн-планы, заметки
tools/                      служебные скрипты (запускать из каталога tools/)
```

Новый QML-файл обязательно добавлять в `QML_FILES` в [`app/CMakeLists.txt`](app/CMakeLists.txt), иначе он не попадёт в qmldir/ресурсы. QML-синглтоны требуют и `pragma Singleton`, и `QT_QML_SINGLETON_TYPE TRUE`.

## Сборка

### Desktop

```sh
cmake -S . -B build/Desktop-Debug -G Ninja \
  -DCMAKE_BUILD_TYPE=Debug \
  -DCMAKE_PREFIX_PATH=<путь к Qt>/gcc_64
cmake --build build/Desktop-Debug
```

Имя каталога `Desktop-Debug` важно для `.clangd`. Регистр `Debug` тоже важен: `QML_DEV_IMPORT_PATH` добавляется только для точного совпадения `CMAKE_BUILD_TYPE=Debug`.

В текущем окружении доступен Qt 6.12 (`/opt/qt/v6.12.0/gcc_64`); в `AGENTS.md` указан 6.11 — перед сборкой сверяйте реальный путь.

### Android

Проект обычно конфигурируется Qt Creator китом Android arm64-v8a. Сборка из уже сконфигурированного каталога:

```sh
cmake --build build/Qt_6_11_0_for_Android_arm64_v8a_Debug
```

APK появляется в `app/android-build-MathPvP/build/outputs/apk/debug/` внутри каталога сборки. Разрешения объявляются в `app/CMakeLists.txt` через `qt_add_android_permission`; `BLUETOOTH_SCAN` с флагом `neverForLocation` — непосредственно в `AndroidManifest.xml`.

## Проверка изменений

Автотестов в репозитории нет (`BUILD_TEST OFF`, `add_subdirectory(tests)` закомментирован). Минимальная проверка:

```sh
<Qt>/gcc_64/bin/qmllint -I build/Desktop-Debug/qt/qml app/qml/*.qml
QT_QPA_PLATFORM=offscreen ./build/Desktop-Debug/app/MathPvP
```

Headless-прогон печатает предупреждения QML в stdout — читайте его вывод. Некоторые предупреждения `qmllint` при линте исходных QML-файлов про синглтоны известны и не означают ошибку сборки.

Не запускайте `qmlformat -i` по всему репозиторию: он удаляет `#pragma ComponentBehavior: Bound` и создаёт массовые посторонние диффы. Формат — руками по `.qmlformat.ini`.

## Документация

- [`docs/ARCHITECTURE.md`](docs/ARCHITECTURE.md) — фактическая архитектура и известные разрывы.
- `docs/review-*.md` — снимки код-ревью на прошлых коммитах; часть замечаний уже исправлена.
- `docs/NearConnectionService.md`, `docs/NearbyConnectionWorkflow.md` — **дизайн-планы**, а не реализованный код.
- `docs/lldb_setup.md` — заметки по отладке.

Релизные действия (теги, `version.txt`) — только через `tools/set_tag.sh <версия>`, в обычных задачах версию не трогать.
