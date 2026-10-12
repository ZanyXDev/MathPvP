#! /bin/sh
echo "pid app"
/opt/android-sdk/platform-tools/adb shell pidof io.github.zanyxdev.mathpvp
# Убиваем все запущенные lldb-server на телефоне, чтобы освободить порт
/opt/android-sdk/platform-tools/adb shell killall -9 lldb-server
sleep 1

# 1. Запускаем lldb-server от имени вашего приложения
/opt/android-sdk/platform-tools/adb shell run-as io.github.zanyxdev.mathpvp /data/data/io.github.zanyxdev.mathpvp/lldb-server platform --listen "*:10086" --server &

# 2. Даем пару секунд на запуск
sleep 2

# 3. Проверяем, запустился ли процесс
/opt/android-sdk/platform-tools/adb shell ps -A | grep lldb-server

# 4. Пробрасываем порт
/opt/android-sdk/platform-tools/adb forward tcp:10086 tcp:10086

# 5. Запускаем lldb
echo "Запуск lldb и подключение..."

/opt/android-sdk/ndk/27.2.12479018/toolchains/llvm/prebuilt/linux-x86_64/bin/lldb
