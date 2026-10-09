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

    // 1. Получаем строку экшена ACTION_APPLICATION_DETAILS_SETTINGS
    QJniObject actionSettings = QJniObject::getStaticObjectField(
        "android/provider/Settings",
        "ACTION_APPLICATION_DETAILS_SETTINGS",
        "Ljava/lang/String;"
        );

    if (!actionSettings.isValid()) return;

    // 2. Получаем имя пакета (Package Name) вашего приложения
    QJniObject activity = QNativeInterface::QAndroidApplication::context();
    if (!activity.isValid()) return;

    QJniObject packageName = activity.callObjectMethod("getPackageName", "Ljava/lang/String;");

    // 3. Формируем URI вида "package:com.example.myapp"
    QJniObject prefix = QJniObject::fromString("package:");
    QJniObject uriString = QJniObject::callStaticObjectMethod(
        "java/lang/String",
        "valueOf",
        "(Ljava/lang/Object;)Ljava/lang/String;",
        packageName.object()
        );
    // Соединяем "package:" и имя пакета
    QJniObject fullUriString = prefix.callObjectMethod("concat", "(Ljava/lang/String;)Ljava/lang/String;", uriString.object());

    // 4. Парсим строку в объект android.net.Uri
    QJniObject uri = QJniObject::callStaticObjectMethod(
        "android/net/Uri",
        "parse",
        "(Ljava/lang/String;)Landroid/net/Uri;",
        fullUriString.object<jstring>()
        );

    // 5. Создаем интент: new Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS, uri)
    QJniObject intent("android/content/Intent",
                      "(Ljava/lang/String;Landroid/net/Uri;)V",
                      actionSettings.object<jstring>(),
                      uri.object<jobject>());

    if (intent.isValid()) {
        // 6. Запускаем окно настроек приложения
        activity.callMethod<void>("startActivity", "(Landroid/content/Intent;)V", intent.object<jobject>());
    }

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
}
