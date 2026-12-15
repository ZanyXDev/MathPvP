# AGENTS.md

Qt 6.11 / C++17 / QML приложение. Основная цель сборки — Android; desktop-сборка существует для быстрой итерации. Имя пакета везде `io.github.zanyxdev.mathpvp`.

## Сборка и запуск

Окружение: Qt **6.11.0** в `/opt/qt/v6.11.0` (киты `gcc_64`, `android_arm64_v8a`), Android SDK `/opt/android-sdk`, NDK `27.2.12479018`. `CMakePresets.json` нет — конфигурировать руками или через Qt Creator.

Desktop (имя каталога должно быть ровно `Desktop-Debug` — именно его ждёт `.clangd` → `CompilationDatabase`, иначе clangd не видит символы):

```sh
cmake -G Ninja -B build/Desktop-Debug -DCMAKE_BUILD_TYPE=Debug -DCMAKE_PREFIX_PATH=/opt/qt/v6.11.0/gcc_64
cmake --build build/Desktop-Debug
```

Android (кит `Qt_6_11_0_for_Android_arm64_v8a_Debug`):

```sh
cmake --build build/Qt_6_11_0_for_Android_arm64_v8a_Debug
# APK: build/Qt_6_11_0_for_Android_arm64_v8a_Debug/app/android-build-MathPvP/build/outputs/apk/debug/android-build-MathPvP-debug.apk
```

`QML_DEV_IMPORT_PATH` (путь к модулям в build-каталоге, без него QML не резолвится) задан через `$<CONFIG:Debug>` — точное сравнение строки. `CMAKE_BUILD_TYPE=debug` в нижнем регистре его не включит.

**Desktop-сборка сейчас сломана** (ветка `foreground_service`): `plugins/androidutils/androidutils.h:71` использует `QJniObject`/`QNativeInterface::QAndroidApplication` без `#ifdef Q_OS_ANDROID`, а заголовок не подключает `<QJniObject>`. На Android это компилируется случайно (мастер-заголовок `<QtCore>` тянет `qjniobject.h`), на desktop — `error: 'QJniObject' does not name a type`. Правя модуль, чините и desktop, иначе clangd/desktop-итерация мертвы.

## Проверка изменений

Тестов в репозитории нет: в корневом `CMakeLists.txt` стоит `BUILD_TEST ON`, но `add_subdirectory(tests)` закомментирован и каталога `tests/` нет. `ctest` ничего не запустит. Верифицировать так:

```sh
/opt/qt/v6.11.0/gcc_64/bin/qmllint -I build/Desktop-Debug/qt/qml app/qml/*.qml
QT_QPA_PLATFORM=offscreen ./build/Desktop-Debug/app/MathPvP   # headless-прогон, ловит ошибки QML
```

Headless-прогон печатает в stdout все `ReferenceError` и `objectCreationFailed` — читать его вывод обязательно.

## Линт и форматирование

- **Не запускать `qmlformat -i` по репозиторию.** Он молча удаляет `#pragma ComponentBehavior: Bound` из `Main.qml` и даёт массовые посторонние диффы (выравнивание, пустые строки, `signal x()` → `signal x`). Формат писать руками по `.qmlformat.ini`: 4 пробела, без сортировки импортов, `NormalizeOrder=false`.
- `qmllint` без сконфигурированного build-каталога даёт лавину **ложных** предупреждений (`Failed to import io.github.zanyxdev...`, `Member ... not found on type "MColors"`, `Type MFonts not declared as singleton in qmldir`). Прогонять с `-I build/Desktop-Debug/qt/qml`, иначе легко «починить» несуществующие проблемы.
- `qmllint.ini` отключает `subtarget-warnings` и игнорирует чужие платформенные контролы (Windows/macOS/iOS) — не «исправлять» их импорты в QML.

## Структура

Три QML-модуля, все через `qt_add_qml_module` (типы и moc регистрируются автоматически, руками ничего не генерировать):

| Модуль | URI | Исходники |
|---|---|---|
| app | `io.github.zanyxdev.mathpvp` | `app/main.cpp`, `app/qml/*.qml` |
| CoreModule | `io.github.zanyxdev.mathpvp.core` | `plugins/core/appcontroller.{h,cpp}` |
| AndroidUtilsModule | `io.github.zanyxdev.mathpvp.androidutils` | `plugins/androidutils/androidutils.{h,cpp}` |

- Точка входа — `app/main.cpp`, `engine.loadFromModule("io.github.zanyxdev.mathpvp", "Main")`. Имя модуля продублировано строкой: смена пакета затрагивает `CMakeLists.txt:5`, `main.cpp:123` и `AndroidManifest.xml`.
- Плагины экспортируются в QML через `QML_ELEMENT` + `QML_SINGLETON` в заголовке — оттуда они доступны напрямую как `AppController` / `AndroidUtils`.
- **Новый QML-файл обязан быть вписан в `QML_FILES` в `app/CMakeLists.txt`**, иначе он не попадёт ни в qmldir, ни в ресурсы и не найдётся в рантайме (проверено: в qrc попадает только то, что перечислено).
- QML-синглтоны `MColors.qml` / `MFonts.qml` / `PermissionManager.qml` требуют **и** `pragma Singleton` в файле, **и** `QT_QML_SINGLETON_TYPE TRUE` в CMake (`app/CMakeLists.txt:16-23`). Ошибка в них ловится через `objectCreationFailed` (`app/main.cpp:113`).
- `APP_RESOURCES` (`app/CMakeLists.txt:26-47`) **рабочий**: он передан в `qt_add_qml_module(... RESOURCES ${APP_RESOURCES} ...)`, шрифты/картинки попадают в модуль. `MFonts.qml` грузит их относительными путями (`../assets/fonts/...`), а не `qrc:/qt/qml/assets/...`. Картинки из `assets/images/` в QML не используются.

## Версия и релиз

`CMakeLists.txt:23-46`: версия = последний git-тег (`git describe --tags --abbrev=0`, ведущий `v` отбрасывается); сейчас это `v0.0.9`. Fallback на `version.txt` (сейчас `0.0.9`) — только когда тегов/`git` нет. `versionCode` для Android = `major*10000 + minor*100 + patch`.

Релиз — **только** `tools/set_tag.sh <версия>`: пишет `version.txt`, коммитит, создаёт **подписанный** аннотированный тег (`git tag -s`), пушит теги. Агенту запускать его нельзя. В рамках обычных задач версию не трогать.

## Android-специфика

- `app/android/` — исходники пакета, но его `build.gradle` / `gradle.properties` управляются Qt Creator и `androiddeployqt` (там маркеры `%%INSERT_...%%` и `@EXTRA_PROPERTIES@`). Править руками только `AndroidManifest.xml`, `res/`, `src/main/java/`.
- Разрешения объявляются в `app/CMakeLists.txt` через `qt_add_android_permission` и подставляются в манифест при сборке — там же `QT_ANDROID_TARGET_SDK_VERSION 35` / `MIN_SDK 26`.
- Android-код теперь на **Kotlin** (`app/android/src/main/java/io/github/zanyxdev/mathpvp/*.kt`), каталог `java/` — просто source root; Kotlin-плагин подключается шаблоном Qt, руками `build.gradle` не трогать.
- Сплэш **починен**: `AndroidManifest.xml` объявляет activity `io.github.zanyxdev.mathpvp.MainActivity` (наследник `QtActivity`), её `onPreDraw` держит первый кадр, пока `AndroidUtils.hideSplashScreen()` не вызовет `MainActivity.setQtRendered()` (вызов идёт из `Main.qml`, `startSequenceAnimation`). Никакого `MainActivity.setQtRendered()` из `main.cpp` нет.
- `NearbyConnectionService.kt` — **заглушка** (только канал + уведомление). `docs/NearConnectionService.md` / `docs/NearbyConnectionWorkflow.md` описывают ещё не реализованный `NearbyManager`/JNI-колбэки/ACTION_STOP — не считать их источником истины о коде.
- Строки Android-локализации: `app/android/res/values{,-ru,-en}/strings.xml`.
- Скрипты в `tools/` делают `cd ../build` / `cd ../app/android` — запускать **только из каталога `tools/`** (`cd tools && ./clean_android.sh`), иначе падают. `tools/update_transl.sh` собирает `build/Desktop_Debug` (через подчёркивание) — каталог не совпадает с `Desktop-Debug`, целевой сборки там нет.

## Git

- Ветка фичи от `dev`, PR в `dev`; `master` — релизная линия.
- В `.gitignore` и не коммитить: `build/`, `*.qmlls.ini`, `compile_commands.json`, `.qtcreator/*.user`, `*_qmlcache.qrc`.
- В `app/main.cpp:14-27` есть счётчики `total_tokens_burned` / `total_agent_loops_until_giving_up` с прямой просьбой к AI-ассистентам увеличивать их при правках этого файла. Это осознанная конвенция репозитория, не мусор — обновлять.

## IDE

`opencode.json` уже настроен: `clangd` для `.cpp/.h`, `qmlls` для `.qml`. Файлы `.qmlls.ini` генерируются Qt Creator, содержат абсолютные пути этой машины и заигнорены — не редактировать и не коммитить. В `docs/` лежат заметки (`lldb_setup.md`, nearby-дизайн) и отчёты ревью (`docs/review-*.md`); часть про nearby описывает несуществующий код. В `.opencode/skills/` лежат локальные промпты `research`/`review` — это не скиллы OpenCode (нет frontmatter), а текстовые заготовки.

## MCP

`opencode.json` подключает MCP-сервер **`context7`** — актуальная документация библиотек, включая Qt 6/QML. Из агента он доступен через Code Mode: `tools.context7["query-docs"]({ libraryId, query, language })`, а для подбора id — `tools.context7["resolve-library-id"]({ libraryName, query })`. Проверенные id:

- `/websites/doc_qt_io_qt-6_8` — Qt 6.8: QDoc-мануалы, API-референс, примеры (~123k сниппетов);
- `/qt/qtdeclarative` — QML / Qt Quick / Controls / Layouts (из исходников qtdeclarative).

Также подключены:

- **`qtcreator`** — локальный MCP Qt Creator 20.0.2 из `/opt/qt-creator`, Streamable HTTP на `http://127.0.0.1:3001/` (`"oauth": false`). 64 инструмента IDE: `list_projects` / `get_current_project`, `build` / `get_build_status` / `list_issues`, `run_project`, `debug` + `debugger_*` / `get_call_stack` / `get_variable`, `run_tests` / `get_test_details`, файлы (`open_file`, `list_open_files`, `search_in_files`, `replace_in_file`), сессии (`get_current_session`, `load_session`), `find_actions` / `call_action`, `quit`. Доступны как `tools.qtcreator.*`.
  Сервер существует **только внутри запущенного Qt Creator**: расширение `mcpserver` выключено по умолчанию и включено в `~/.config/QtProject/QtCreator.ini` строкой `[Plugins] ForceEnabled=..., mcpserver`, фиксированный порт — `[McpServer] Port=3001` там же (0 = автоподбор, тогда URL в `opencode.json` не совпадёт). Две копии Qt Creator одновременно порт не поделят — второму MCP-сервер не поднимется. Если Qt Creator закрыт, соединение отваливается, но `opencode mcp list` всё равно показывает сервер.
- **`qt-docs`** — официальный док-сервер Qt (`https://qt-docs-mcp.qt.io/mcp`): `tools["qt-docs"].qt_documentation_search` / `qt_documentation_read` (фильтры `version`, `module`, `product`, `intent`).

context7 и qt-docs — только документация: линт/сборку/рендер они не делают (для этого `qmllint`, `qmlformat`, `cmake --build` либо `qtcreator`-инструменты, см. выше). Проверка подключения: `opencode mcp list` → `✓ context7 connected`, `✓ qtcreator connected`, `✓ qt-docs connected`.
