#include "androidutils.h"

#ifdef Q_OS_ANDROID
#include <QJniObject>
#include <QCoreApplication>
#include <QJniEnvironment>
#endif

// Используем std::atomic для потокобезопасного флага
AndroidUtils *AndroidUtils::create(QQmlEngine *qmlEngine, QJSEngine *jsEngine)
{
    Q_UNUSED(qmlEngine)
    Q_UNUSED(jsEngine)

    if (s_instance.loadAcquire() == nullptr) {
        auto* instance = new AndroidUtils();
        s_instance.storeRelease(instance);
        return instance;
    }

    return s_instance.loadAcquire();
}

/**
 * @brief AndroidUtils::showToast
 * @param message
 * @param isLong
 * @note Класс AndroidUtils реализован как синглтон (QML_SINGLETON), который создается при старте приложения
 * и живет до его завершения (aboutToQuit). Риск того, что объект будет уничтожен во время выполнения
 * асинхронной лямбды в главном потоке, отсутствует. Захват this здесь полностью корректен.
 */
void AndroidUtils::showToast(const QString &message, bool isLong)
{
#ifdef Q_OS_ANDROID
    // 1. Добавлен 'this' в захват
    // 2. Явно указан возвращаемый тип -> QVariant для соответствия сигнатуре Qt 6
    QNativeInterface::QAndroidApplication::runOnAndroidMainThread([this, message, isLong]() -> QVariant {
        QJniObject activity = getAndroidContext();
        if (!activity.isValid()) return {};

        QJniObject javaMessage = QJniObject::fromString(message);
        jint duration = isLong ? 1 : 0; // 1 = Toast.LENGTH_LONG, 0 = Toast.LENGTH_SHORT

        QJniObject toast = QJniObject::callStaticObjectMethod(
            "android/widget/Toast",
            "makeText",
            "(Landroid/content/Context;Ljava/lang/CharSequence;I)Landroid/widget/Toast;",
            activity.object<jobject>(),
            javaMessage.object<jstring>(),
            duration
            );

        if (toast.isValid()) {
            toast.callMethod<void>("show");
        }

        return {}; // Возвращаем пустой QVariant, как того требует сигнатура
    });
#else
    qDebug() << "Toast (Desktop emulation):" << message;
#endif
}

void AndroidUtils::nativeOpenAppSettings()
{
#ifdef Q_OS_ANDROID
    QJniObject activity = getAndroidContext();
    QString pkgName = getAndroidPackageName();
    if (!activity.isValid() || pkgName.isEmpty()) return;

    QString uriString = QStringLiteral("package:") + pkgName;
    QJniObject jUriString = QJniObject::fromString(uriString);

    QJniObject uri = QJniObject::callStaticObjectMethod(
        "android/net/Uri",
        "parse",
        "(Ljava/lang/String;)Landroid/net/Uri;",
        jUriString.object<jstring>()
        );
    if (!uri.isValid()) return;

    QJniObject action = QJniObject::getStaticObjectField(
        "android/provider/Settings",
        "ACTION_APPLICATION_DETAILS_SETTINGS",
        "Ljava/lang/String;"
        );
    if (!action.isValid()) return;

    QJniObject intent("android/content/Intent",
                      "(Ljava/lang/String;Landroid/net/Uri;)V",
                      action.object<jstring>(),
                      uri.object<jobject>());

    if (intent.isValid()) {
        const jint FLAG_ACTIVITY_NEW_TASK = 0x10000000;
        intent.callMethod<void>("addFlags", "(I)V", FLAG_ACTIVITY_NEW_TASK);
        activity.callMethod<void>("startActivity", "(Landroid/content/Intent;)V", intent.object<jobject>());
    }
#else
    qDebug() << Q_FUNC_INFO << "nativeOpenAppSettings (Desktop emulation)";
#endif
}

void AndroidUtils::hideSplashScreen()
{
#if defined(Q_OS_ANDROID)
    QString pkgName = getAndroidPackageName();
    if (pkgName.isEmpty()) return;

    QString javaPath = pkgName;
    javaPath.replace('.', '/');
    QString className = javaPath + "/MainActivity";

    // Вызываем статический метод
    QJniObject::callStaticMethod<void>(
        className.toUtf8().constData(),
        "setQtRendered"
        );
#else
    qDebug() << Q_FUNC_INFO << "hideSplashScreen (Desktop emulation)";
#endif
}

AndroidUtils::AndroidUtils(QObject *parent)
    : QObject(parent), m_isServiceRunning(false)
{
    qDebug() << Q_FUNC_INFO << "[INIT_ORDER] >>> AndroidUtils created";
    connect(qApp, &QCoreApplication::aboutToQuit, this, &AndroidUtils::stopService, Qt::UniqueConnection);
}

bool AndroidUtils::isBluetoothOn() const
{
#ifdef Q_OS_ANDROID
    // Цепочка: Context -> getSystemService("bluetooth") -> getAdapter() -> isEnabled()
    return static_cast<bool>(getSystemServiceState<jboolean>(
        "bluetooth",
        "getAdapter", "()Landroid/bluetooth/BluetoothAdapter;",
        "isEnabled", "()Z"
        ));
#else
    return false;
#endif
}

bool AndroidUtils::isWifiOn() const
{
#ifdef Q_OS_ANDROID
    // Цепочка: Context -> getSystemService("wifi") -> сразу вызываем isWifiEnabled()
    // Передаем nullptr для промежуточного метода, так как у Wi-Fi адаптер получать не нужно
    return static_cast<bool>(getSystemServiceState<jboolean>(
        "wifi",
        nullptr, nullptr,
        "isWifiEnabled", "()Z"
        ));
#else
    return true;
#endif
}

void AndroidUtils::checkHardwareStatus()
{
    emit connectivityChanged();
}

int AndroidUtils::notificationPermissionStatus()
{
#ifdef Q_OS_ANDROID
    // Запрос рантайм-разрешений нужен только начиная с Android 13 (API 33)
    // До этой версии разрешение на уведомления выдавалось автоматически при установке
    if (QNativeInterface::QAndroidApplication::sdkVersion() < 33) {
        return static_cast<int>(Qt::PermissionStatus::Granted);
    }

    QJniObject activity = getAndroidContext();

    if (!activity.isValid()) {
        return static_cast<int>(Qt::PermissionStatus::Undetermined);
    }

    // Создаем строку разрешения
    QJniObject permString = QJniObject::fromString("android.permission.POST_NOTIFICATIONS");

    // Вызываем метод БЕЗ ручного написания сигнатуры типа "(L...;)I"
    // Qt сама подставит нужные типы на основе переданных объектов
    jint checkResult = QJniObject::callStaticMethod<jint>(
        "androidx/core/content/ContextCompat",
        "checkSelfPermission",
        activity.object<jobject>(), // Явно приводим к базовому jobject
        permString.object<jstring>()
        );

    // Обрабатываем результат (PackageManager.PERMISSION_GRANTED == 0)
    if (checkResult == 0) {
        return static_cast<int>(Qt::PermissionStatus::Granted);
    } else {
        return static_cast<int>(Qt::PermissionStatus::Denied);
    }
#else
    return static_cast<int>(Qt::PermissionStatus::Granted);
#endif
}

void AndroidUtils::requestNotificationPermission()
{
#ifdef Q_OS_ANDROID
    // Проверяем версию SDK. Запрос нужен только для Android 13+ (API >= 33)
    if (QNativeInterface::QAndroidApplication::sdkVersion() < 33) {
        qDebug() << "До Android 13 рантайм-разрешение на уведомления не требуется.";
        return;
    }
    auto permition = notificationPermissionStatus();

    if ( permition ==  static_cast<int>(Qt::PermissionStatus::Granted) ) {
        qDebug() << "Разрешение на уведомления уже предоставлено.";
        return;
    }

     QJniObject activity = getAndroidContext();
    if (!activity.isValid()) return;

    // Создаем массив строк Java: String[] permissions = { "android.permission.POST_NOTIFICATIONS" }
    QJniEnvironment env;
    jobjectArray permArray = env->NewObjectArray(1, env->FindClass("java/lang/String"), nullptr);
    QJniObject permString = QJniObject::fromString("android.permission.POST_NOTIFICATIONS");

    env->SetObjectArrayElement(permArray, 0,  permString.object<jstring>());


    // Вызываем ActivityCompat.requestPermissions(activity, permissions, requestCode)
    QJniObject::callStaticMethod<void>(
        "androidx/core/app/ActivityCompat",
        "requestPermissions",
        "(Landroid/app/Activity;[Ljava/lang/String;I)V",
        activity.object(),
        permArray,
        static_cast<jint>(PERMISSION_REQUEST_CODE)
        );
#else
    qDebug() << "Платформа отличается от Android. Runtime-запрос не требуется.";
#endif
}

QString AndroidUtils::getServiceFullClassName() const
{
#ifdef Q_OS_ANDROID
    QString pkgName = getAndroidPackageName();
    if (pkgName.isEmpty()) return {};

    return pkgName + QStringLiteral(".NearbyConnectionService");
#else
    return QString();
#endif
}

void AndroidUtils::startService()
{
#ifdef Q_OS_ANDROID
    if (m_isServiceRunning.load()) return;

    QJniObject activity = getAndroidContext();
    QString pkgName = getAndroidPackageName();
    QString clsName = getServiceFullClassName(); // Теперь этот метод внутри себя не дергает JNI повторно!

    if (!activity.isValid() || pkgName.isEmpty() || clsName.isEmpty()) {
        qWarning() << "[AndroidUtils] Не удалось запустить сервис: невалидные параметры контекста/имени";
        return;
    }

    QJniObject jPkgName = QJniObject::fromString(pkgName);
    QJniObject jClsName = QJniObject::fromString(clsName);

    QJniObject intent("android/content/Intent");

    intent.callObjectMethod("setClassName",
                            "(Ljava/lang/String;Ljava/lang/String;)Landroid/content/Intent;",
                            jPkgName.object<jstring>(), jClsName.object<jstring>());

    // Проверяем результат запуска
    QJniObject componentName = activity.callObjectMethod(
        "startForegroundService",
        "(Landroid/content/Intent;)Landroid/content/ComponentName;",
        intent.object()
        );

    if (componentName.isValid()) {
        m_isServiceRunning.store(true);
        qDebug() << "[AndroidUtils] Foreground service started successfully";
    } else {
        qWarning() << "[AndroidUtils] Failed to start foreground service. Check Manifest permissions.";
    }
#endif
}

void AndroidUtils::stopService()
{
#ifdef Q_OS_ANDROID
    if (!m_isServiceRunning.load()) return;

    QJniObject activity = getAndroidContext();
    QString pkgName = getAndroidPackageName();
    QString clsName = getServiceFullClassName(); // Теперь этот метод внутри себя не дергает JNI повторно!

    if (!activity.isValid() || pkgName.isEmpty() || clsName.isEmpty()) {
        qWarning() << "[AndroidUtils] Не удалось запустить сервис: невалидные параметры контекста/имени";
        return;
    }

    QJniObject jPkgName = QJniObject::fromString(pkgName);
    QJniObject jClsName = QJniObject::fromString(clsName);

    QJniObject intent("android/content/Intent");

    intent.callObjectMethod("setClassName",
                            "(Ljava/lang/String;Ljava/lang/String;)Landroid/content/Intent;",
                            jPkgName.object<jstring>(), jClsName.object<jstring>());

    bool stopped = activity.callMethod<jboolean>("stopService", "(Landroid/content/Intent;)Z", intent.object());

    if (stopped) {
        qDebug() << "[AndroidUtils] Foreground service stopped successfully";
    } else {
        qWarning() << "[AndroidUtils] Service was not running or failed to stop";
    }

    m_isServiceRunning.store(false);
#endif
}

