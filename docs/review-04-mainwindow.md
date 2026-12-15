# Архитектура и взаимодействие: Точка входа и главное окно (main.cpp, Main.qml)

## 1. Зона ответственности

- `app/main.cpp` — `QGuiApplication` + `QQmlApplicationEngine`: локализация (`:/i18n`),
  подстановка initial properties (`isDebugMode`, `appVersion`, `buildQtVersion`), загрузка модуля
  `io.github.zanyxdev.mathpvp` → `Main`.
- `app/qml/Main.qml` — корневое `ApplicationWindow`: тема Material, шапка/подвал, «двойная заставка»
  (нативный сплэш Android + QML-оверлей), запуск стартовой анимации по `onSceneGraphInitialized`.

## 2. Структура классов и QML-типов

```mermaid
classDiagram
    class main_cpp {
        +main(argc, argv)
        -scanDirectoryPaths() debug
    }
    class ApplicationWindow_Main {
        +isMobile bool
        +isDark bool
        +isDebugMode bool
        +appVersion string
        +isSplashRemoved bool
        +getTextColor(bool,bool)
    }
    class qmlSplashOverlay
    class FadeStackLayout
    class MenuPage
    main_cpp --> ApplicationWindow_Main : loadFromModule + initialProperties
    ApplicationWindow_Main *-- qmlSplashOverlay
    ApplicationWindow_Main *-- FadeStackLayout
    FadeStackLayout *-- MenuPage
```

## 3. Сценарий взаимодействия (рантайм старта)

```mermaid
sequenceDiagram
    participant OS as Android
    participant MA as MainActivity.kt
    participant Engine as QQmlApplicationEngine
    participant Win as Main.qml
    participant AU as AndroidUtils

    OS->>MA: onCreate → OnPreDrawListener (ждёт isQtRendered)
    Engine->>Win: создание окна
    Engine->>Win: onSceneGraphInitialized
    Win->>Win: startSequenceAnimation.start() (Pause 200ms)
    Win->>AU: hideSplashScreen()
    AU->>MA: setQtRendered() → onPreDraw вернёт true
    Win->>Win: splashFadeAnimator (opacity 1→0)
```

## 4. Аудит кода (Ошибки, DRY, Нарушения)

- **[Блокер] Release-сборка не компилируется**
  - Локация: `app/main.cpp:121-127`
  - Суть: в ветке `#else` (не-QT_DEBUG) лямбда захватывает `url`, которой нет в области видимости:

    ```cpp
    &app, [url](const QObject *obj, const QUrl &objUrl) {
        if (!obj && url == objUrl) QCoreApplication::exit(-1);
    }
    ```
    `url` — это имя параметра лямбды из **другого** (debug) блока; в Release такой переменной нет →
    `error: 'url' was not declared in this scope`. Debug-сборки маскируют проблему.
  - Исправление: сравнивать с ожидаемым URL модуля, например
    `if (!obj) QCoreApplication::exit(-1);` либо передать конкретный `QUrl` из `loadFromModule`.

- **[Высокая] Оверлей заставки нулевого размера**
  - Локация: `Main.qml:132-140`
  - Суть: `Rectangle { id: qmlSplashOverlay; color: ...; z: 99999 }` — нет `width`/`height`, а
    `anchors.fill: parent` закомментирован (строка 134). `Rectangle` не выводит implicit size из
    детей, значит оверлей 0×0: он не перекрывает экран, `MouseArea` ничего не блокирует, а
    `splashFadeAnimator` анимирует невидимый прямоугольник.
  - Исправление: раскомментировать `anchors.fill: parent` (или задать `width`/`height` по `appWnd`).

- **[Высокая] Инвертированное условие тоста**
  - Локация: `Main.qml:273-277`
  - Суть:

    ```qml
    if ( !PermissionManager.anyPermissionUndetermined() ){
        let msg = qsTr("First start or Permissions undetermined.")
        AndroidUtils.showToast(msg, false)
    }
    ```
    Сообщение «First start or Permissions undetermined» показывается, когда разрешения **уже
    определены**. Логика перевёрнута.
  - Исправление: убрать `!` (или изменить текст сообщения).

- **[Средняя] Дублирование версии в UI**
  - Локация: `Main.qml:96-112` (`toolBarInfoText`) и `:186-201` (`appVerText`)
  - Суть: две `Label` с одинаковым текстом `qsTr("v.") + appWnd.appVersion`, обе начинаются с
    `opacity: 0` и анимируются до `0.8` (`startSequenceAnimation`). Шапка дублирует подвал.
  - Исправление: оставить один индикатор версии.

- **[Низкая] Бесполезная работа в debug**
  - Локация: `main.cpp:91-94`, `:35-47`
  - Суть: `scanDirectoryPaths("://qt/qml", paths)` рекурсивно обходит все ресурсы, а результат
    закомментирован (`// qDebug() << ...`).
  - Исправление: удалить вызов или вернуть лог.

- **[Низкая] Комментарий-заглушка**
  - Локация: `main.cpp:16-29`
  - Суть: счётчики `total_tokens_burned` / `total_agent_loops_until_giving_up` — осознанная
    конвенция репозитория (см. `AGENTS.md`); не удалять, но и не «исправлять».
