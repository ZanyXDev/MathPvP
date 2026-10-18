# Архитектура и взаимодействие: Android-слой (MainActivity.kt, NearbyConnectionService.kt, Manifest)

## 1. Зона ответственности

- `MainActivity` (`app/android/src/main/java/io/github/zanyxdev/mathpvp/MainActivity.kt`) —
  наследник `QtActivity`, удерживает первый кадр через `OnPreDrawListener`, пока Qt не подаст сигнал
  `setQtRendered()` (иначе ядро Qt делает `System.exit(0)` при пропуске кадров).
- `NearbyConnectionService` — **заглушка** foreground-сервиса: создаёт канал уведомлений и держит
  уведомление «Матч активен». Логики Google Nearby Connections (advertise/discover/payload) нет.
- `AndroidManifest.xml` + `app/CMakeLists.txt` (`qt_add_android_permission`) — состав разрешений и
  регистрация сервиса.

## 2. Структура классов и QML-типов

```mermaid
classDiagram
    class QtActivity
    class MainActivity {
        +companion isQtRendered volatile bool
        +setQtRendered()$ JvmStatic
        +onCreate(Bundle)
        +onPreDraw(): bool
    }
    class Service
    class NearbyConnectionService {
        +onCreate()
        +onStartCommand(Intent,int,int) int
        +onBind(Intent) IBinder?
        +onDestroy()
        -createNotificationChannel()
    }
    QtActivity <|-- MainActivity
    Service <|-- NearbyConnectionService
    MainActivity ..> AndroidUtils : setQtRendered()
    NearbyConnectionService ..> AndroidUtils : start/stopService()
```

## 3. Сценарий взаимодействия (рантайм)

```mermaid
sequenceDiagram
    participant AU as AndroidUtils (C++)
    participant MA as MainActivity.kt
    participant SVC as NearbyConnectionService

    Note over MA: onCreate → addOnPreDrawListener
    MA->>MA: onPreDraw(): isQtRendered ? true : false
    AU->>MA: callStaticMethod("setQtRendered")
    MA->>MA: isQtRendered = true → onPreDraw вернёт true
    AU->>SVC: startForegroundService(Intent)
    SVC->>SVC: onCreate → канал; onStartCommand → startForeground
    AU->>SVC: stopService(Intent)
```

## 4. Аудит кода (Ошибки, DRY, Нарушения)

- **[Высокая] Возможен вечный сплэш**
  - Локация: `MainActivity.kt:48-62`, вызывается из `Main.qml:313`
  - Суть: пока `isQtRendered == false`, `onPreDraw()` возвращает `false` бесконечно. Флаг
    выставляется только из `AndroidUtils.hideSplashScreen()`, который вызывается в
    `startSequenceAnimation` по сигналу `onSceneGraphInitialized`. Если QML не загрузился или
    `hideSplashScreen()` не вызван (любая ошибка выше по цепочке) — первый кадр никогда не
    рисуется, приложение навсегда остаётся на сплэше. Таймаута/страховки нет.
  - Исправление: добавить страховочный таймер (`Handler.postDelayed { isQtRendered = true }`) или
    вызывать `setQtRendered()` из `onCreate` после готовности движка с ограниченным ожиданием.

- **[Высокая] Документация описывает несуществующий код**
  - Локация: `docs/NearConnectionService.md`, `docs/NearbyConnectionWorkflow.md`
  - Суть: документы описывают C++-класс `NearbyManager`, JNI-колбэки
    `nativeOnEndpointFound/nativeOnPayloadReceived/nativeOnConnectionResult`, ACTION_STOP,
    `onTaskRemoved` + AlarmManager. Ничего из этого в репозитории нет: `NearbyConnectionService`
    умеет только показать уведомление, в `plugins/` нет `NearbyManager`. Документация вводит
    в заблуждение как источник истины.
  - Исправление: пометить файлы как «план/дизайн», либо перенести в `docs/design/`; синхронизировать
    с фактическим кодом.

- **[Средняя] Нет запроса `POST_NOTIFICATIONS` перед `startForeground`**
  - Локация: `NearbyConnectionService.kt:17-31`, разрешение объявлено в `app/CMakeLists.txt:112-115`
  - Суть: на Android 13+ без выданного `POST_NOTIFICATIONS` уведомление FGS не отображается
    (сервис при этом живёт). Runtime-запроса нет.
  - Исправление: запрашивать разрешение перед запуском сервиса.

- **[Средняя] `isQtRendered` не сбрасывается при пересоздании Activity**
  - Локация: `MainActivity.kt:26-32`
  - Суть: `companion object` (статический) хранит `isQtRendered = true` между экземплярами.
    После пересоздания Activity (смена конфигурации) слушатель сразу пропустит кадр, даже если Qt
    ещё не готов.
  - Исправление: сбрасывать флаг в `onCreate`, хранить состояние в самом экземпляре Activity.

- **[Средняя] Неиспользуемый импорт и мёртвая тема**
  - Локация: `MainActivity.kt:7` (`androidx.core.splashscreen.SplashScreen`), `res/values/styles.xml`
  - Суть: импорт `SplashScreen` не используется (тема подключается через манифест). Стиль
    `splashStartTheme` (styles.xml) нигде не ссылается.
  - Исправление: удалить импорт и неиспользуемый стиль.

- **[Низкая] Дублирование темы день/ночь**
  - Локация: `res/values/themes.xml` и `res/values-night/themes.xml`
  - Суть: стили `Theme.App.Starting` и `AppTheme.NoTitleBar.Fullscreen` продублированы целиком,
    отличается только цвет.
  - Исправление: вынести общий стиль в `values/`, переопределять только `@color` в `values-night/`.

- **[Низкая] Иконка уведомления**
  - Локация: `NearbyConnectionService.kt:25`
  - Суть: `android.R.drawable.ic_dialog_info` — системная иконка, не брендированная.
  - Исправление: собственный small icon.

- **[Низкая] `START_NOT_STICKY` при «матч активен»**
  - Локация: `NearbyConnectionService.kt:18-35`
  - Суть: комментарий гласит «сервис не перезапустится», но текст уведомления обещает активный
    матч; для удержания соединения обычно нужен `START_STICKY`/redelivery (в docs описан
    `onTaskRemoved` + AlarmManager, которого нет).
  - Исправление: привести стратегию перезапуска в соответствие с реальным сценарием.
