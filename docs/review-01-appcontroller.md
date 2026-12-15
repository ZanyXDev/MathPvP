# Архитектура и взаимодействие: CoreModule (AppController)

## 1. Зона ответственности

`AppController` (`plugins/core/appcontroller.{h,cpp}`, модуль `io.github.zanyxdev.mathpvp.core`) —
единственный C++-класс уровня «бизнес-логика приложения». Экспортируется в QML как синглтон
(`QML_ELEMENT` + `QML_SINGLETON`), доступен как `AppController`.

На сегодня это **каркас без реализации**: оба публичных метода пустые, сигнал не эмитится.
Реальная логика приложения (сохранение настроек, старт матча) ещё не перенесена сюда.

## 2. Структура классов и QML-типов

```mermaid
classDiagram
    class AppController {
        <<QML_SINGLETON>>
        +initialize() Q_INVOKABLE
        +saveSetting() Q_INVOKABLE
        +showToastMessage(QString) signal
    }
    class Main_qml {
        <<ApplicationWindow>>
        Connections_onShowToastMessage()
        onStateChanged(state)
    }
    Main_qml ..> AppController : target: AppController
    AppController ..> Main_qml : showToastMessage (не эмитится)
```

## 3. Сценарий взаимодействия (рантайм)

```mermaid
sequenceDiagram
    participant QML as Main.qml
    participant AC as AppController
    QML->>AC: Qt.ApplicationSuspended (Connections)
    AC-->>AC: saveSetting() — пустое тело
    Note over AC: showToastMessage никогда не эмитится
```

## 4. Аудит кода (Ошибки, DRY, Нарушения)

- **[Средняя] Пустые методы**
  - Локация: `appcontroller.cpp:19-27`
  - Суть: `initialize()` и `saveSetting()` ничего не делают. `saveSetting()` вызывается из
    `Main.qml:304` при `Qt.ApplicationSuspended`, то есть состояние приложения **не сохраняется**,
    хотя `Main.qml:35` содержит `///TODO add load/save in app Settings`.
  - Исправление: реализовать персистентность через `QSettings` либо честно пометить методы как
    заглушку и убрать вызов из QML, чтобы не создавать ложного впечатления работы.

- **[Средняя] Неиспользуемый сигнал**
  - Локация: `appcontroller.h:18`, обработчик — `Main.qml:293`
  - Суть: `showToastMessage` не эмитится нигде, `Connections { target: AppController }` — мёртвый код.
  - Исправление: либо эмитить сигнал из логики, либо удалить обработчик.

- **[Низкая] Хрупкий include**
  - Локация: `appcontroller.cpp:12` (`QTime::currentTime()`)
  - Суть: `<QTime>` явно не подключён, символ доступен только транзитивно. Сегодня компилируется
    (проверено `g++ -fsyntax-only`), но может сломаться при смене версии Qt.
  - Исправление: добавить `#include <QTime>`.

- **[Низкая] DRY логирования**
  - Локация: `appcontroller.cpp:11-15`
  - Суть: блок `[INIT_ORDER] >>> ... created` дублирует стиль лога из `androidutils.cpp:138`.
  - Исправление: вынести общий диагностический хелпер в один заголовок.
