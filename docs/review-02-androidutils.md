# Архитектура и взаимодействие: AndroidUtilsModule (AndroidUtils)

## 1. Зона ответственности

`AndroidUtils` (`plugins/androidutils/androidutils.{h,cpp}`, модуль
`io.github.zanyxdev.mathpvp.androidutils`) — тонкий JNI-мост между QML и Android-платформой:
тосты, открытие системных настроек, скрытие нативного сплэша, статус BT/Wi-Fi и управление
foreground-сервисом `NearbyConnectionService`.

Класс — синглтон (`QML_SINGLETON` + приватный конструктор + `QAtomicPointer`), в QML доступен как
`AndroidUtils`. Модуль линкуется в приложение **на всех платформах**, поэтому каждая ветка имеет
desktop-заглушку.

## 2. Структура классов и QML-типов

```mermaid
classDiagram
    class AndroidUtils {
        <<QML_SINGLETON>>
        +create(QQmlEngine*, QJSEngine*)$
        +instance()$
        +showToast(QString, bool) Q_INVOKABLE
        +hideSplashScreen() Q_INVOKABLE
        +nativeOpenAppSettings() Q_INVOKABLE
        +checkHardwareStatus() Q_INVOKABLE
        +startService() Q_INVOKABLE
        +stopService() Q_INVOKABLE
        +isBluetoothOn() bool
        +isWifiOn() bool
        +connectivityChanged() signal
        -getAndroidContext() QJniObject
        -getServiceFullClassName() QString
        -s_instance QAtomicPointer
        -m_isServiceRunning atomic_bool
    }
    class MainActivity_kt {
        +setQtRendered()
    }
    AndroidUtils ..> MainActivity_kt : callStaticMethod
    AndroidUtils ..> NearbyConnectionService : startForegroundService
```

## 3. Сценарий взаимодействия (рантайм)

```mermaid
sequenceDiagram
    participant QML as Main.qml / MenuPage.qml
    participant AU as AndroidUtils (JNI)
    participant MA as MainActivity.kt
    participant SVC as NearbyConnectionService

    QML->>AU: hideSplashScreen()
    AU->>MA: callStaticMethod("setQtRendered")
    QML->>AU: startService()
    AU->>SVC: startForegroundService(Intent)
    SVC->>SVC: startForeground(NOTIFICATION_ID, notification)
    QML->>AU: stopService()
    AU->>SVC: stopService(Intent)
```

## 4. Аудит кода (Ошибки, DRY, Нарушения)

- **[Блокер] Desktop-сборка не компилируется**
  - Локация: `androidutils.h:71-80`
  - Суть: inline-метод `getAndroidContext()` возвращает `QJniObject` и использует
    `QNativeInterface::QAndroidApplication`, но:
    (а) заголовок не подключает `<QJniObject>`/`<QtCore/qcoreapplication_platform.h>`;
    (б) нет `#ifdef Q_OS_ANDROID`.
    На Android это компилируется случайно — мастер-заголовок `<QtCore>` тянет `qjniobject.h`
    (через `qcoreapplication_platform.h` → `qnativeinterface.h`/`qjnitypes.h`). На desktop
    `QAndroidApplication` не объявлен вовсе. Фактическая ошибка:

    ```
    plugins/androidutils/androidutils.h:71:12: error: 'QJniObject' does not name a type; did you mean 'QObject'?
    ```
  - Исправление: добавить в заголовок Android-only include и обернуть метод:

    ```cpp
    #ifdef Q_OS_ANDROID
    #  include <QJniObject>
    #  include <QCoreApplication>
    #endif
    ...
    #ifdef Q_OS_ANDROID
        inline QJniObject getAndroidContext() const { /* ... */ }
    #endif
    ```
    Либо вынести JNI-хелпер в `.cpp` и оставить в заголовке только `jobject`.

- **[Высокая] Запуск foreground-сервиса без проверки разрешений**
  - Локация: `androidutils.cpp:206-244`
  - Суть: сервис объявлен с `android:foregroundServiceType="connectedDevice"`
    (`AndroidManifest.xml`), а `targetSdk=35`. По правилам Android 14+ при `startForeground()`
    с типом `connectedDevice` требуется наличие runtime-разрешений (`BLUETOOTH_CONNECT` /
    `NEARBY_WIFI_DEVICES`). `MenuPage.qml:66` вызывает `AndroidUtils.startService()` по кнопке
    без предварительной проверки → при невыданных правах будет `SecurityException` в сервисе.
  - Исправление: проверять `PermissionManager.allPermissionGranted()` перед `startService()`
    либо ловить исключение и возвращать результат в QML.

- **[Средняя] Флаг `m_isServiceRunning` не синхронизирован с реальностью**
  - Локация: `androidutils.cpp:208`, `:238`, `:248`
  - Суть: после того как ОС остановит сервис (kill/`START_NOT_STICKY`), флаг остаётся `true`,
    и повторный `startService()` станет no-op — сервис не перезапустится.
  - Исправление: привязываться к результату `onStartCommand` (через `ServiceConnection`/JNI-колбэк),
    а не к локальному флагу; либо всегда вызывать `startForegroundService` идемпотентно.

- **[Средняя] `instance()` объявлен, но не определён**
  - Локация: `androidutils.h:27`
  - Суть: `static AndroidUtils* instance();` отсутствует в `.cpp`. Сейчас не используется, но любое
    обращение из C++ даст ошибку линковки.
  - Исправление: удалить объявление или реализовать `return s_instance.loadAcquire();`.

- **[Средняя] Рассинхрон desktop-эмуляции**
  - Локация: `androidutils.cpp:160-163` против `:181-183`
  - Суть: `isBluetoothOn()` на desktop возвращает `false`, `isWifiOn()` — `true`. Индикаторы в
    `Main.qml` ведут себя по-разному на desktop и на устройстве.
  - Исправление: выбрать единую политику (оба `false` как «недоступно») и задокументировать.

- **[Низкая] Дублирование строк системных сервисов**
  - Локация: `androidutils.cpp:148`, `:171`
  - Суть: литералы `"bluetooth"`/`"wifi"` и повторяющийся паттерн «получить сервис → адаптер →
    `isEnabled`» дублируются.
  - Исправление: шаблонный хелпер `isSystemServiceEnabled("bluetooth", "getAdapter", "isEnabled")`.

- **[Низкая] Захват `this` в JNI-лямбде**
  - Локация: `androidutils.cpp:37`
  - Суть: `showToast` захватывает `this` в `runOnAndroidMainThread`. Для синглтона безопасно
    (обосновано в комментарии), но класс не помечен `Q_DISABLE_COPY`, а `create()` не защищён
    от гонки между потоками при первом обращении (`loadAcquire`/`storeRelease` вне CAS).
  - Исправление: использовать `QAtomicPointer::testAndSetOrdered`/`std::call_once` для `create()`.
