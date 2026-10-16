#include "androidutils.h"

#ifdef Q_OS_ANDROID
#include <QJniObject>      //  для QNativeInterface::QAndroidApplication
#include <QCoreApplication>
#endif

AndroidUtils *AndroidUtils::create(QQmlEngine *qmlEngine, QJSEngine *jsEngine)
{
    Q_UNUSED(qmlEngine)
    Q_UNUSED(jsEngine)

    if (s_instance.loadAcquire() == nullptr) {
        auto* instance = new AndroidUtils();
        s_instance.storeRelease(instance);
        return instance;
    }

    // Если уже создан, возвращаем существующий (QML этого не ожидает!)
    qWarning() << "AndroidUtils already exists - returning existing instance";
    return s_instance.loadAcquire();
}

void AndroidUtils::showToast(const QString &message, bool isLong)
{
#ifdef Q_OS_ANDROID
    // ✅ Выполняем в главном UI-потоке Android, где есть Looper
    QNativeInterface::QAndroidApplication::runOnAndroidMainThread([message, isLong]() {
        QJniObject javaMessage = QJniObject::fromString(message);
        jint duration = isLong ? 1 : 0; // 1 = Toast.LENGTH_LONG, 0 = Toast.LENGTH_SHORT

        QJniObject context = QNativeInterface::QAndroidApplication::context();

        QJniObject toast = QJniObject::callStaticObjectMethod(
            "android/widget/Toast",
            "makeText",
            "(Landroid/content/Context;Ljava/lang/CharSequence;I)Landroid/widget/Toast;",
            context.object(),
            javaMessage.object(),
            duration
            );

        if (toast.isValid()) {
            toast.callMethod<void>("show");
        }
    });
#else
    qDebug() << "Toast (Desktop emulation):" << message;
#endif
}

// Открывает экран «Приложения -> <наше>» в настройках ОС.
// Единственный способ разблокировать permanently denied разрешение.
void AndroidUtils::nativeOpenAppSettings()
{
#ifdef Q_OS_ANDROID
    // 1. Получаем контекст Activity
    QJniObject activity = QNativeInterface::QAndroidApplication::context();
    if (!activity.isValid()) {
        qWarning() << "[AndroidUtils] Не удалось получить Activity context";
        return;
    }

    // 2. Получаем имя пакета.
    // ВАЖНО: Сигнатура метода getPackageName() — "()Ljava/lang/String;", а не "Ljava/lang/String;"
    QJniObject packageName = activity.callObjectMethod("getPackageName", "()Ljava/lang/String;");
    if (!packageName.isValid()) return;

    // 3. Формируем URI вида "package:io.github.zanyxdev.mathpvp"
    QString uriString = QStringLiteral("package:") + packageName.toString();
    QJniObject jUriString = QJniObject::fromString(uriString);

    // 4. Парсим строку в android.net.Uri
    QJniObject uri = QJniObject::callStaticObjectMethod(
        "android/net/Uri",
        "parse",
        "(Ljava/lang/String;)Landroid/net/Uri;",
        jUriString.object<jstring>()
        );
    if (!uri.isValid()) return;

    // 5. Получаем константу Settings.ACTION_APPLICATION_DETAILS_SETTINGS
    QJniObject action = QJniObject::getStaticObjectField(
        "android/provider/Settings",
        "ACTION_APPLICATION_DETAILS_SETTINGS",
        "Ljava/lang/String;"
        );
    if (!action.isValid()) return;

    // 6. Создаем Intent: new Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS, uri)
    QJniObject intent("android/content/Intent",
                      "(Ljava/lang/String;Landroid/net/Uri;)V",
                      action.object<jstring>(),
                      uri.object<jobject>());

    if (intent.isValid()) {
        // 7. КРИТИЧЕСКИ ВАЖНО: Добавляем флаг FLAG_ACTIVITY_NEW_TASK
        // Без этого флага Android пытается открыть настройки в текущем стеке задач Qt,
        // терпит неудачу и мгновенно сворачивает попытку (белая вспышка).
        const jint FLAG_ACTIVITY_NEW_TASK = 0x10000000;
        intent.callMethod<void>("addFlags", "(I)V", FLAG_ACTIVITY_NEW_TASK);

        // 8. Запускаем окно настроек
        activity.callMethod<void>("startActivity", "(Landroid/content/Intent;)V", intent.object<jobject>());
    }
#else
    qDebug() << Q_FUNC_INFO << " nativeOpenAppSettings (Desktop emulation)" ;
#endif
}

void AndroidUtils::hideSplashScreen()
{
#if defined(Q_OS_ANDROID)
    QJniObject::callStaticMethod<void>(
        "io/github/zanyxdev/mathpvp/MainActivity",
        "setQtRendered"
        );
#endif
}

AndroidUtils::AndroidUtils(QObject *parent)
    : QObject(parent)
{
    qDebug() << Q_FUNC_INFO
             << "[INIT_ORDER] >>> AndroidUtils created at"
             << QTime::currentTime().toString("hh:mm:ss.zzz")
             << ", instance:" << this
             << ", parent:" << parent;
    // Если приложение убито через aboutToQuit (например, пользователь свайпнул в меню недавних),
    // сервис тоже должен остановиться, чтобы не висеть с уведомлением.
    connect(qApp, &QCoreApplication::aboutToQuit, this, &AndroidUtils::stopService);
}

/**
 * @brief AndroidUtils::isBluetoothOn
 * @note Верная сигнатура getAdapter:  в JNI сигнатура метода всегда должна содержать скобки, обозначающие список аргументов.
 * Поскольку аргументов нет, правильная сигнатура: "()Landroid/bluetooth/BluetoothAdapter;".
 * Метод serviceString.object() возвращает базовый jobject. Строгая типизация требует явного приведения
 * к jstring через serviceString.object<jstring>().
 * Правильная сигнатура у isEnabled: Начиная с Qt 6.4, компилятор может пытаться дедуцировать сигнатуру,
 * но явное указание "()Z" (метод без аргументов, возвращающий boolean) является наиболее надежным и безопасным способом,
 * исключающим ошибки компиляции или выполнения.
 * @return bool status Bluetooth switch
 */

bool AndroidUtils::isBluetoothOn() const
{
#ifdef Q_OS_ANDROID
    QJniObject activity = QNativeInterface::QAndroidApplication::context();
    if (!activity.isValid()) return false;

    // Получаем BluetoothManager
    QJniObject serviceString = QJniObject::fromString("bluetooth");
    QJniObject manager = activity.callObjectMethod(
        "getSystemService",
        "(Ljava/lang/String;)Ljava/lang/Object;",
        serviceString.object<jstring>() // Явно указываем jstring
        );
    if (!manager.isValid()) return false;

    // Получаем BluetoothAdapter
    // ИСПРАВЛЕНО: добавлены скобки () в сигнатуру метода без аргументов
    QJniObject adapter = manager.callObjectMethod(
        "getAdapter",
        "()Landroid/bluetooth/BluetoothAdapter;"
        );
    if (!adapter.isValid()) return false; // Устройство не поддерживает BT

    // Проверяем статус
    // ИСПРАВЛЕНО: явное указание сигнатуры "()Z" для надежности
    return static_cast<bool>(adapter.callMethod<jboolean>("isEnabled", "()Z"));
#else
    return false; // Для тестов на ПК
#endif
}

bool AndroidUtils::isWifiOn() const
{
#ifdef Q_OS_ANDROID
        QJniObject activity = QNativeInterface::QAndroidApplication::context();
    if (!activity.isValid()) return false;

    // Получаем WifiManager
    QJniObject serviceString = QJniObject::fromString("wifi");
    QJniObject wifiManager = activity.callObjectMethod(
        "getSystemService",
        "(Ljava/lang/String;)Ljava/lang/Object;",
        serviceString.object<jstring>() // Явное приведение к jstring
        );
    if (!wifiManager.isValid()) return false;

    // Проверяем статус (явная сигнатура "()Z" - нет аргументов, возврат boolean)
    return static_cast<bool>(wifiManager.callMethod<jboolean>("isWifiEnabled", "()Z"));
#else
    return true;
#endif
}

void AndroidUtils::checkHardwareStatus()
{
    // Принудительно уведомляем QML об обновлении статусов
    emit connectivityChanged();
}

void AndroidUtils::startService()
{
    if (m_isServiceRunning) return;
#ifdef Q_OS_ANDROID
    ///  ---------------------------------

    QJniObject activity = QNativeInterface::QAndroidApplication::context();
    if (!activity.isValid()) {
        qWarning() << "[AndroidUtils] Не удалось получить Activity context";
        return;
    }
    // Получаем имя пакета.
    // ВАЖНО: Сигнатура метода getPackageName() — "()Ljava/lang/String;"
    QJniObject jPkgName = activity.callObjectMethod("getPackageName", "()Ljava/lang/String;");
    if (!jPkgName.isValid()) return;

    // Формируем URI вида "io.github.zanyxdev.mathpvp.NearbyConnectionService"
    QString uriString = jPkgName.toString() + QStringLiteral(".NearbyConnectionService");
    QJniObject jClsName = QJniObject::fromString(uriString);

    QJniObject intent("android/content/Intent");

    intent.callObjectMethod("setClassName",
                            "(Ljava/lang/String;Ljava/lang/String;)Landroid/content/Intent;",
                            jPkgName.object<jstring>(), jClsName.object<jstring>());

    // Для connectedDevice используем startForegroundService
    activity.callObjectMethod("startForegroundService",
                             "(Landroid/content/Intent;)Landroid/content/ComponentName;",
                             intent.object());
    ///  ---------------------------------

    m_isServiceRunning = true;
#endif
}

void AndroidUtils::stopService()
{
#ifdef Q_OS_ANDROID
    if (!m_isServiceRunning) return;

    ///  ---------------------------------
    QJniObject activity = QNativeInterface::QAndroidApplication::context();
    if (!activity.isValid()) {
        qWarning() << "[AndroidUtils] Не удалось получить Activity context";
        return;
    }
    // Получаем имя пакета.
    // ВАЖНО: Сигнатура метода getPackageName() — "()Ljava/lang/String;"
    QJniObject jPkgName = activity.callObjectMethod("getPackageName", "()Ljava/lang/String;");
    if (!jPkgName.isValid()) return;

    // Формируем URI вида "io.github.zanyxdev.mathpvp.NearbyConnectionService"
    QString uriString = jPkgName.toString() + QStringLiteral(".NearbyConnectionService");
    QJniObject jClsName = QJniObject::fromString(uriString);

    QJniObject intent("android/content/Intent");

    intent.callObjectMethod("setClassName",
                            "(Ljava/lang/String;Ljava/lang/String;)Landroid/content/Intent;",
                             jPkgName.object<jstring>(), jClsName.object<jstring>());

    activity.callObjectMethod("stopService", "(Landroid/content/Intent;)Z", intent.object());
    ///  ---------------------------------
    m_isServiceRunning = false;
#endif
}