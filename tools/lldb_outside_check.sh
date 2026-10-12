#!/usr/bin/env bash
echo "Запускается на хосте не в контейнере!"
echo "=== 1. Очистка зависших процессов отладки ==="
sudo killall -9 adb lldb lldb-server qtcreator 2>/dev/null
echo "✅ Процессы очищены."

echo -e "\n=== 2. Запуск ADB сервера на всех интерфейсах ==="
# Флаг -a критически важен для работы с network_mode: "host" в Docker
adb -a nodaemon server start &> /dev/null &
sleep 2

echo -e "\n=== 3. Проверка прослушивания порта 5037 ==="
# Должно показывать 0.0.0.0:5037 или *:5037, а не 127.0.0.1:5037
ss -tulpn | grep 5037
if ss -tulpn | grep -q '0.0.0.0:5037\|*:5037'; then
    echo "✅ ADB сервер корректно слушает все интерфейсы."
else
    echo "❌ ОШИБКА: ADB сервер не слушает 0.0.0.0. Проверьте запуск с флагом -a"
fi

echo -e "\n=== 4. Проверка занятости портов отладки (8000-8100) ==="
BUSY_PORTS=$(ss -tulpn | grep -E ':(80[0-9]{2}|8100)\s' | awk '{print $5}')
if [ -z "$BUSY_PORTS" ]; then
    echo "✅ Порты для отладки свободны."
else
    echo "⚠️ Внимание, следующие порты заняты:"
    echo "$BUSY_PORTS"
fi

echo -e "\n=== 5. Проверка видимости устройства ==="
adb devices
