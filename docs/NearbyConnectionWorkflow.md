> ⚠️ Это **целевой сценарий**, а не реализованный поток. `main.cpp` не создаёт `NearbyManager`, нет `GameScreen.qml`, `sendPayload()` и JNI-колбэков. Актуальное состояние кода — в [`ARCHITECTURE.md`](ARCHITECTURE.md).

1. Пользователь запускает приложение
   → main.cpp создаёт NearbyManager
   → QML показывает MainMenu.qml

2. Пользователь нажимает "Создать игру"
   → QML вызывает nearbyManager.createGame()
   → C++ проверяет разрешения через checkSelfPermission()
   → Если не хватает → emit permissionsRequired() → QML показывает диалог
   → Если все есть → startService()

3. C++ вызывает context.startForegroundService(intent)
   → Android вызывает NearbyConnectionService.onCreate()
   → Android вызывает NearbyConnectionService.onStartCommand()
   → startForeground(NOTIFICATION_ID, notification) — показ уведомления
   → startAdvertising() — начало поиска соперников
   → nativeOnServiceReady() — уведомление C++

4. Соперник найден → onEndpointFound()
   → requestConnection() → onConnectionInitiated() → acceptConnection()
   → onConnectionResult(SUCCESS) → remoteEndpointId сохранён
   → emit connectionStatusChanged(CONNECTED) → QML переключает на GameScreen.qml

5. Игровой цикл:
   → Игрок делает ход → QML вызывает nearbyManager.sendMove(move)
   → C++ сериализует QJsonObject → JSON → sendPayload()
   → Java отправляет через ConnectionsClient.sendPayload()
   → Соперник получает → onPayloadReceived() → nativeOnPayloadReceived()
   → C++ десериализует → emit moveReceived(move) → QML обновляет UI

6. Пользователь закрывает приложение (swipe away из recent apps):
   → onTaskRemoved() → AlarmManager планирует перезапуск через 1 секунду
   → Сервис продолжает работать в фоне (stopWithTask="false")

7. Пользователь явно закрывает приложение (кнопка "Выход" или kill процесса):
   → ~NearbyManager() вызывает stopService()
   → C++ отправляет intent с ACTION_STOP
   → Java получает ACTION_STOP → stopAll() → stopSelf()
   → Сервис останавливается, notification исчезает