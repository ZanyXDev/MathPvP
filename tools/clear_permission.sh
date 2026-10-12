#! /bin/sh
/opt/android-sdk/platform-tools/adb shell dumpsys package io.github.zanyxdev.mathpvp | grep "granted=true"

/opt/android-sdk/platform-tools/adb shell pm clear io.github.zanyxdev.mathpvp
