> ⚠️ Это **дизайн-план**, а не описание текущей реализации. В репозитории нет `NearbyManager`, JNI-колбэков, `ConnectionsClient` и `ACTION_STOP`; `NearbyConnectionService.kt` сейчас только показывает foreground-уведомление. Актуальное состояние кода — в [`ARCHITECTURE.md`](ARCHITECTURE.md).

1. Java-слой: Android Foreground Service
Класс NearbyConnectionService (extends Service)
Жизненный цикл и Foreground-статус:
onCreate(): инициализация ConnectionsClient, создание NotificationChannel.
onStartCommand(): вызов startForeground() с типом FOREGROUND_SERVICE_TYPE_CONNECTED_DEVICE (требование Android 14+).
onDestroy(): остановка рекламы/поиска, отключение всех эндпоинтов, освобождение ConnectionsClient.
Реализация бизнес-логики (INearbyService):
Инкапсуляция коллбэков ConnectionLifecycleCallback и EndpointDiscoveryCallback.
Управление состояниями (Advertising, Discovering, Connected).
JNI-мост (Входящие вызовы из C++):
Методы, вызываемые через QJniObject::callMethod<void>():
startAdvertising(String serviceId, String deviceName)
startDiscovery(String serviceId)
sendPayload(String endpointId, String jsonPayload)
stopAll()
JNI-мост (Исходящие вызовы в C++):
Статические методы, вызываемые из нативных коллбэков Nearby через JNIEnv:
static native void nativeOnEndpointFound(String endpointId, String deviceName)
static native void nativeOnPayloadReceived(String endpointId, String jsonPayload)
static native void nativeOnConnectionResult(String endpointId, int status)
2. C++-слой: Qt Контроллер (NearbyManager)
Класс NearbyManager (extends QObject)
Инициализация и привязка к Java:
Хранение экземпляра QJniObject, ссылающегося на запущенный NearbyConnectionService (или использование статических методов класса).
Использование QJniEnvironment для проверки ошибок JNI (ExceptionCheck, ExceptionClear).
Регистрация нативных методов (Java -> C++):
Вызов QJniEnvironment::registerNativeMethods() в конструкторе для связывания статических Java-методов с лямбда-функциями или методами-слотами C++.
Обеспечение потокобезопасности: коллбэки из Java приходят в JNI-потоке, требуется немедленный перевод в главный поток Qt (QMetaObject::invokeMethod с Qt::QueuedConnection).
Сигналы для QML (Слоты для приема данных):
void endpointFound(const QString &endpointId, const QString &deviceName)
void payloadReceived(const QString &endpointId, const QJsonObject &message)
void connectionStatusChanged(const QString &endpointId, int status)
Публичные методы (Вызовы из QML -> Java):
Q_INVOKABLE void startAdvertising(const QString &serviceId, const QString &deviceName)
Q_INVOKABLE void sendJsonMessage(const QString &endpointId, const QJsonObject &message)
3. Маршалинг данных (JSON через JNI)
Формат передачи: JSON передается через JNI исключительно как String (UTF-8) или byte[]. Передача сложных Java-объектов через JNI неэффективна и усложняет поддержку.
Сериализация (C++ -> Java):
QJsonObject -> QJsonDocument::toJson(QJsonDocument::Compact) -> QString -> QJniObject (jniString).
Десериализация (Java -> C++):
jniString -> QString -> QJsonDocument::fromJson() -> QJsonObject.
Оптимизация: Для частых обменов мелкими ходами использовать byte[] (UTF-8 байты) вместо String, чтобы избежать накладных расходов на создание Java String-объектов в куче.
4. Требования к AndroidManifest.xml и конфигурации
Разрешения (Permissions):
BLUETOOTH_SCAN, BLUETOOTH_CONNECT, BLUETOOTH_ADVERTISE (Android 12+).
ACCESS_WIFI_STATE, CHANGE_WIFI_STATE.
ACCESS_FINE_LOCATION (требуется для Wi-Fi Direct / Bluetooth сканирования).
NEARBY_WIFI_DEVICES (Android 13+).
FOREGROUND_SERVICE, FOREGROUND_SERVICE_CONNECTED_DEVICE.
Декларация сервиса:
xml

1234
Qt Creator / CMakeLists.txt:
Подключение модуля core-private (для доступа к QJniEnvironment и внутренним механизмам Android-интеграции Qt 6).
Указание путей к Java-классам в QT_ANDROID_EXTRA_LIBS или打包 (packaging) через androiddeployqt.
5. Поток управления (Sequence)
Старт: QML вызывает NearbyManager::initService(). C++ через QJniObject запускает ContextCompat.startForegroundService().
Поиск: QML вызывает startDiscovery(). C++ -> JNI -> Java ConnectionsClient.startDiscovery().
Находка: Java коллбэк onEndpointFound -> JNI -> C++ nativeOnEndpointFound -> QMetaObject::invokeMethod (в GUI thread) -> emit endpointFound -> QML обновляет UI.
Ход: Игрок делает ход в QML -> NearbyManager::sendJsonMessage -> сериализация в QString -> JNI -> Java ConnectionsClient.sendPayload (тип BYTES).
Прием хода: Java PayloadCallback.onPayloadReceived -> извлечение byte[] -> конвертация в String -> JNI -> C++ nativeOnPayloadReceived -> десериализация в QJsonObject -> emit payloadReceived -> QML обрабатывает ход.
