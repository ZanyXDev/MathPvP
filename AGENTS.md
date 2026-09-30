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

## Проверка изменений

Тестов в репозитории нет: в корневом `CMakeLists.txt` стоит `BUILD_TEST ON`, но `add_subdirectory(tests)` закомментирован и каталога `tests/` нет. `ctest` ничего не запустит. Верифицировать так:

```sh
/opt/qt/v6.11.0/gcc_64/bin/qmllint -I build/Desktop-Debug/qt/qml app/qml/*.qml
QT_QPA_PLATFORM=offscreen ./build/Desktop-Debug/app/MathPvP   # headless-прогон, ловит ошибки QML
```

Headless-прогон печатает в stdout все `ReferenceError` и `objectCreationFailed` — читать его вывод обязательно.

## Линт и форматирование

- **Не запускать `qmlformat -i` по репозиторию.** Он молча удаляет `#pragma ComponentBehavior: Bound` из `Main.qml` и даёт массовые посторонние диффы (выравнивание, пустые строки, `signal x()` → `signal x`). Формат писать руками по `.qmlformat.ini`: 4 пробела, без сортировки импортов, `NormalizeOrder=false`.
- Предсуществующие предупреждения `qmllint` (не чинить попутно, если не входит в задачу): `Main.qml:174` и `Main.qml:186` — `Unqualified access` на `appVerText` и `footerToolBar`. Этих id в файле нет, анимация `showAnimation` не запускается; в рантайме даёт `ReferenceError`.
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
- Синглтоны `MColors.qml` / `MFonts.qml` требуют **и** `pragma Singleton` в файле, **и** `QT_QML_SINGLETON_TYPE TRUE` в CMake. Ошибка в них ловится через `objectCreationFailed` (`app/main.cpp:89`).
- **`APP_RESOURCES` в `app/CMakeLists.txt:19` — мёртвая конфигурация:** список шрифтов и картинок объявлен, но никуда не передан, в бинарь не попадает. Из-за этого `FontLoader` в `MFonts.qml` (`qrc:/qt/qml/assets/fonts/...`) не находит файлы. Картинки в `assets/images/` в QML вообще не используются. Не считать этот список рабочим, пока задача не про шрифты/ресурсы.

## Версия и релиз

`CMakeLists.txt:23-46`: версия = последний git-тег (`git describe --tags --abbrev=0`, ведущий `v` отбрасывается); если тегов нет (сейчас так) — fallback на `version.txt` (сейчас `0.0.7`). `versionCode` для Android = `major*10000 + minor*100 + patch`.

Релиз — **только** `tools/set_tag.sh <версия>`: пишет `version.txt`, коммитит, создаёт **подписанный** аннотированный тег (`git tag -s`), пушит теги. Агенту запускать его нельзя. В рамках обычных задач версию не трогать.

## Android-специфика

- `app/android/` — исходники пакета, но его `build.gradle` / `gradle.properties` управляются Qt Creator и `androiddeployqt` (там маркеры `%%INSERT_...%%` и `@EXTRA_PROPERTIES@`). Править руками только `AndroidManifest.xml`, `res/`, `src/main/java/`.
- Разрешения объявляются в `app/CMakeLists.txt` через `qt_add_android_permission` и подставляются в манифест при сборке — там же `QT_ANDROID_TARGET_SDK_VERSION 35` / `MIN_SDK 26`.
- **Известный недоделанный момент:** `AndroidManifest.xml:18` объявляет `android:name="org.qtproject.qt.android.bindings.QtActivity"`, поэтому кастомный `MainActivity.java` со splash-screen логикой компилируется, но никогда не вызывается; `MainActivity.setQtRendered()` из C++ тоже не зовётся (вызов `hideSplashScreen` в `main.cpp` закомментирован). Именно это чинится на ветке `splash_screen`.
- Строки Android-локализации: `app/android/res/values{,-ru,-en}/strings.xml`.
- Скрипты в `tools/` делают `cd ../build` / `cd ../app/android` — запускать **только из каталога `tools/`** (`cd tools && ./clean_android.sh`), иначе падают.

## Git

- Ветка фичи от `dev`, PR в `dev`; `master` — релизная линия.
- В `.gitignore` и не коммитить: `build/`, `*.qmlls.ini`, `compile_commands.json`, `.qtcreator/*.user`, `*_qmlcache.qrc`.
- В `app/main.cpp:14-27` есть счётчики `total_tokens_burned` / `total_agent_loops_until_giving_up` с прямой просьбой к AI-ассистентам увеличивать их при правках этого файла. Это осознанная конвенция репозитория, не мусор — обновлять.

## IDE

`opencode.json` уже настроен: `clangd` для `.cpp/.h`, `qmlls` для `.qml`. Файлы `.qmlls.ini` генерируются Qt Creator, содержат абсолютные пути этой машины и заигнорены — не редактировать и не коммитить. Каталог `docs/` пуст.
