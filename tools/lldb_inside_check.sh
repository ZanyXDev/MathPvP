#!/usr/bin/env bash
PACKAGE_NAME="io.github.zanyxdev.mathpvp"
LLDB_SERVER_PATH="/data/data/${PACKAGE_NAME}/lldb-server"
LLDB_BIN="/opt/android-sdk/ndk/27.2.12479018/toolchains/llvm/prebuilt/linux-x86_64/bin/lldb"
ADB_BIN="/opt/android-sdk/platform-tools/adb"
PORT=10086

echo "⚠️ ВАЖНО: Перед запуском этого скрипта запустите приложение на телефоне!"
echo "Оно должно зависнуть на экране 'Waiting for debugger'."
read -p "Нажмите Enter, когда приложение запущено и ждет отладчика..."

echo -e "\n=== 1. Очистка старых процессов lldb-server на телефоне ==="
$ADB_BIN shell run-as $PACKAGE_NAME killall -9 lldb-server 2>/dev/null
$ADB_BIN shell killall -9 lldb-server 2>/dev/null
sleep 1

echo -e "\n=== 2. Получение PID приложения ==="
APP_PID=$($ADB_BIN shell pidof $PACKAGE_NAME)
if [ -z "$APP_PID" ]; then
    echo "❌ ОШИБКА: Приложение не запущено или не ждет отладчик. PID не найден."
    exit 1
fi
echo "✅ PID приложения: $APP_PID"

echo -e "\n=== 3. Запуск lldb-server от имени приложения (обход SELinux) ==="
$ADB_BIN shell run-as $PACKAGE_NAME $LLDB_SERVER_PATH platform --listen "*:$PORT" --server &
sleep 2

# Проверка, что процесс запустился
if $ADB_BIN shell ps -A | grep -q "lldb-server"; then
    echo "✅ lldb-server успешно запущен."
else
    echo "❌ ОШИБКА: Не удалось запустить lldb-server."
    exit 1
fi

echo -e "\n=== 4. Проброс порта через adb ==="
$ADB_BIN forward tcp:$PORT tcp:$PORT
echo "✅ Порт $PORT проброшен."

echo -e "\n=== 5. Подключение LLDB и атач к процессу ==="
echo "Запуск $LLDB_BIN..."
$LLDB_BIN <<EOF
platform select remote-android
platform connect connect://localhost:$PORT
attach $APP_PID
EOF

echo -e "\n=== Тест завершен ==="
echo "Если вы видите список потоков (threads) и 'stop reason = signal SIGSTOP', отладка работает на 100%."
echo "Для выхода из lldb введите: quit"
