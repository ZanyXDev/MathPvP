# Архитектура и взаимодействие: Разрешения (PermissionManager, MenuPage, диалоги)

## 1. Зона ответственности

Поток выдачи Android-разрешений (Bluetooth + Геолокация) для поиска соперников через
Google Nearby Connections:

- `PermissionManager.qml` — синглтон-агрегатор статусов `BluetoothPermission`/`LocationPermission`
  из `QtCore`, с режимом mock для desktop-отладки;
- `ShowRationaleDialog.qml` — диалог-объяснение перед запросом;
- `MenuPage.qml` — точка входа (`evaluatePermissionState()`), которая по статусам либо запускает
  игру, либо открывает настройки, либо показывает rationale;
- `StartupPermissionPopup.qml` — **неиспользуемая** альтернативная реализация той же логики.

## 2. Структура классов и QML-типов

```mermaid
classDiagram
    class PermissionManager {
        <<singleton Item>>
        +isMockMode bool
        +btPermissionStatus int
        +locPermissionStatus int
        +mocLocPermissionStatus int
        +request()
        +anyPermissionUndetermined() bool
        +allPermissionGranted() bool
        +setPermission(bool,int)
        +clearPermission(bool)
    }
    class BluetoothPermission
    class LocationPermission
    class MenuPage {
        +showGamePage signal
        +evaluatePermissionState()
    }
    class ShowRationaleDialog
    class StartupPermissionPopup {
        <<DEAD CODE>>
    }
    PermissionManager *-- BluetoothPermission
    PermissionManager *-- LocationPermission
    MenuPage ..> PermissionManager
    MenuPage *-- ShowRationaleDialog
```

## 3. Сценарий взаимодействия (рантайм)

```mermaid
sequenceDiagram
    participant U as Пользователь
    participant MP as MenuPage
    participant PM as PermissionManager
    participant D as ShowRationaleDialog
    participant OS as Android

    U->>MP: Create Math
    MP->>PM: btPermissionStatus / locPermissionStatus
    alt Granted
        MP->>MP: showGamePage() — НИКТО НЕ СЛУШАЕТ
    else Denied
        MP->>OS: nativeOpenAppSettings()
    else Undetermined
        MP->>D: openWithReason(info)
        U->>D: Yes
        D->>PM: request()
        PM->>OS: BluetoothPermission.request() + LocationPermission.request()
        Note over MP: повторная проверка только по следующему клику
    end
```

## 4. Аудит кода (Ошибки, DRY, Нарушения)

- **[Высокая] Мёртвый компонент `StartupPermissionPopup.qml`**
  - Локация: `app/qml/StartupPermissionPopup.qml`, регистрация — `app/CMakeLists.txt:9`
  - Суть: файл включён в `QML_FILES`, но не инстанцируется ни в одном QML (поиск по
    `StartupPermissionPopup` даёт только сам файл). Полностью дублирует `ShowRationaleDialog` +
    `PermissionManager.request()`, содержит свою цепочку `checkBluetoothStep/checkLocationStep`.
  - Исправление: удалить файл и строку из `QML_FILES` (или переиспользовать вместо
    `ShowRationaleDialog`, если он лучше).

- **[Высокая] «Create Math» ни к чему не ведёт**
  - Локация: `MenuPage.qml:113` (эмиссия) → `Main.qml` (нет обработчика)
  - Суть: при выданных разрешениях `evaluatePermissionState()` эмитит `showGamePage`, но в
    `Main.qml` нет `onShowGamePage` и следующей страницы (`FadeStackLayout` содержит только
    `MenuPage`). Тупик.
  - Исправление: подключить `onShowGamePage` в `Main.qml` и добавить игровую страницу в
    `FadeStackLayout`.

- **[Средняя] Опечатка в имени свойства**
  - Локация: `PermissionManager.qml:19`, `:33`, `:80`, `:93`
  - Суть: `mocLocPermissionStatus` (пропущена `k`) вместо `mockLocPermissionStatus`. Остальные
    mock-свойства названы корректно (`mockBTPermissionStatus`).
  - Исправление: переименовать во всём файле.

- **[Средняя] `onIsMockModeChanged` меняет не тот объект**
  - Локация: `PermissionManager.qml:49-51`
  - Суть: обработчик присваивает `objectName` **корню синглтона** (`REAL_SERVICE`/`MOCK_SERVICE`),
    хотя по смыслу должен помечать активный источник (`realBt`/`realLoc`). Диагностика вводит
    в заблуждение.
  - Исправление: присваивать `objectName` объектам `realBt`/`realLoc`.

- **[Средняя] Отладочный функционал в проде**
  - Локация: `MenuPage.qml:62-75` (Start/Stop Foreground Service), `PermissionManager.setPermission()/clearPermission()`
  - Суть: кнопки прямого управления сервисом и mock-функции разрешений присутствуют в боевом меню;
    `setPermission`/`clearPermission` вообще не вызываются.
  - Исправление: вынести в отдельную debug-страницу под `if (isDebugMode)`.

- **[Средняя] «Joint to Math» ведёт в настройки**
  - Локация: `MenuPage.qml:55-61`
  - Суть: опечатка в тексте кнопки («Joint» вместо «Join») и обработчик вызывает
    `AndroidUtils.nativeOpenAppSettings()` (копипаста от `createMathButton`), а не присоединение к игре.
  - Исправление: переименовать строку и реализовать/заглушить действие.

- **[Средняя] Запрос без повторной проверки результата**
  - Локация: `MenuPage.qml:84-91`, комментарий там же
  - Суть: после `Yes` вызывается `PermissionManager.request()`, но `evaluatePermissionState()`
    повторно не запускается по изменению статуса — запланированный `Connections` закомментирован
    (`MenuPage.qml:103`). Пользователь, давший разрешение, должен нажать кнопку ещё раз.
  - Исправление: раскомментировать/добавить `Connections { target: PermissionManager; function onBtPermissionStatusChanged() { evaluatePermissionState() } }`.

- **[Низкая] Хардкод русских строк**
  - Локация: `StartupPermissionPopup.qml:44, 66, 84, 99, 104`
  - Суть: строки без `qsTr` не попадают в перевод (в `ShowRationaleDialog` все строки обёрнуты).
  - Исправление: обернуть в `qsTr` (или удалить файл, см. выше).

- **[Низкая] Лишний `Qt.binding`**
  - Локация: `ShowRationaleDialog.qml:108`
  - Суть: `root.customReasonText = Qt.binding(function() { return text; })` создаёт binding на
    статичное значение.
  - Исправление: `root.customReasonText = text`.

- **[Низкая] Тип корня `PermissionManager`**
  - Локация: `PermissionManager.qml:6`
  - Суть: singleton — это `Item` (визуальный тип) без визуального содержимого; `BluetoothPermission`
    живёт внутри `Item`.
  - Исправление: заменить на `QtObject` (невизуальный), если не требуется `Item`.
