#pragma once
#include <QObject>
#include <QString>
#include <QtQml>
#include <QPermission>

#ifdef Q_OS_ANDROID
#  include <QJniObject>
#  include <QCoreApplication>
#endif

class AndroidUtils : public QObject {
    Q_OBJECT
    QML_ELEMENT
    QML_SINGLETON
    Q_PROPERTY(bool isBluetoothOn READ isBluetoothOn NOTIFY connectivityChanged)
    Q_PROPERTY(bool isWifiOn READ isWifiOn NOTIFY connectivityChanged)

public:

    /**
     * @brief create
     * @param qmlEngine not used
     * @param jsEngine not used
     * @return static ImageDataManager*
     * @note Вызывается движком @sa qmlEngine для "ленивого" динамического создания Singleton экземпляра класса
     */
    static AndroidUtils* create(QQmlEngine* qmlEngine, QJSEngine* jsEngine);

    // Метод, который мы будем вызывать из QML
    Q_INVOKABLE void showToast(const QString &message, bool isLong = false);
    Q_INVOKABLE void hideSplashScreen();
    Q_INVOKABLE void nativeOpenAppSettings();
    // Методы для вызова из QML перед стартом Nearby Connections
    Q_INVOKABLE void checkHardwareStatus();
    // Методы для вызова из QML проверка разрешения
    Q_INVOKABLE int notificationPermissionStatus();
    Q_INVOKABLE void requestNotificationPermission();
    // Управление Foreground service
    Q_INVOKABLE void startService();
    Q_INVOKABLE void stopService();

    bool isBluetoothOn() const;
    bool isWifiOn() const;

signals:
    void connectivityChanged();

private:
    /**
     * @brief AndroidUtils
     * @param parent
     * @note Приватный конструктор
     *              Особенности
     * Объекты такого класса могут создаваться только внутри его методов
     * (например, статических).
     * Попытка создать объект извне вызовет ошибку компиляции.
     * Приватный конструктор часто используется вместе с паттернами проектирования
     * и для повышения безопасности кода.
     *              Когда использовать
     * Если нужно ограничить создание объектов класса.
     * Для реализации Singleton.
     * Для классов-утилит, не требующих состояния.
     */

    explicit AndroidUtils(QObject *parent = nullptr) ;
    // ✅ Атомарный указатель: безопасно читать из любого потока
    inline static QAtomicPointer<AndroidUtils> s_instance{nullptr};

    std::atomic<bool> m_isServiceRunning; // Гарантирует корректное чтение/запись флага из любых потоков (включая QML-движок).

    // Определение есть и вне Android (возвращает пустую строку) — объявление должно быть видно всегда,
    // иначе desktop-сборка не компилируется.
    QString getServiceFullClassName() const;

#ifdef Q_OS_ANDROID
    // Константы из Android SDK
    const int PERMISSION_REQUEST_CODE = 112;

    // Inline-функция для централизованного получения и валидации контекста
    inline QJniObject getAndroidContext() const
    {
        QJniObject ctx = QNativeInterface::QAndroidApplication::context();
        if (!ctx.isValid()) {
#ifdef QT_DEBUG
            qWarning() << "[AndroidUtils] Критическая ошибка: не удалось получить Android Context";
#endif
            return QJniObject();
        }
        return ctx;
    }

    // Добавляем централизованный метод получения packageName
    inline QString getAndroidPackageName() const
    {
        QJniObject activity = getAndroidContext();
        if (!activity.isValid()) return QString();

        QJniObject packageName = activity.callObjectMethod("getPackageName", "()Ljava/lang/String;");
        if (!packageName.isValid()) {
#ifdef QT_DEBUG
            qWarning() << "[AndroidUtils] Критическая ошибка: не удалось получить Android getPackageName";
#endif
            return QString();
        }
        return packageName.toString();
    }

    // Шаблонный хелпер для безопасного опроса состояния системных сервисов
    template <typename T>
    T getSystemServiceState(const char* serviceName,
                            const char* managerMethod, const char* managerSignature,
                            const char* targetMethod, const char* targetSignature) const
    {
        QJniObject activity = getAndroidContext();
        if (!activity.isValid()) return T{};

        QJniObject serviceString = QJniObject::fromString(serviceName);
        QJniObject manager = activity.callObjectMethod(
            "getSystemService",
            "(Ljava/lang/String;)Ljava/lang/Object;",
            serviceString.object<jstring>()
            );
        if (!manager.isValid()) return T{};

        // Если промежуточный метод менеджера передан (как для Bluetooth)
        if (managerMethod && managerSignature) {
            QJniObject subManager = manager.callObjectMethod(managerMethod, managerSignature);
            if (!subManager.isValid()) return T{};
            return subManager.callMethod<T>(targetMethod, targetSignature);
        }

        // Если опрос идет напрямую у менеджера (как для Wi-Fi)
        return manager.callMethod<T>(targetMethod, targetSignature);
    }
#endif
};
