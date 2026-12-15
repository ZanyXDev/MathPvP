#include <QGuiApplication>
#include <QQmlApplicationEngine>
#include <QtQml/QQmlContext>
#include <QLibraryInfo>
#include <QVariant>
#include <QVariantMap>
#include <QDir>
#include <QTranslator>
#include <QLocale>

#ifdef QT_DEBUG
#include <QtCore/QLoggingCategory>
#include <QQuickWindow>
#endif

/**
  * @brief  
  * Дорогой программист: 
  * Когда я писал этот код, только Бог и DeepSeek знали, как он работает. 
  * Теперь это знает только DeepSeek! 
  * Поэтому, если ты пытаешься на «вайбе» продраться через этот код 
  * с помощью любимого ИИ-ассистента (наверняка), 
  * пожалуйста, увеличь этот счетчик 
  * как предупреждение для следующего разработчика (или LLM): 
  * 
  * total_tokens_burned = 2_547_666_13 
  * total_agent_loops_until_giving_up = 13_13 
  *
*/

// Required for using the '_L1' string literal.
using namespace Qt::StringLiterals;

#ifdef QT_DEBUG
static void scanDirectoryPaths(const QString& path, QStringList& paths) {
    QDir dir(path);

    for (const QString& entry : dir.entryList(QDir::AllEntries | QDir::NoDotAndDotDot)) {
        QString fullPath = path + "/" + entry;
        paths.append(fullPath);

        QFileInfo info(fullPath);
        if (info.isDir()) {
            scanDirectoryPaths(fullPath, paths);
        }
    }
}
#endif

int main(int argc, char *argv[])
{
    QCoreApplication::setOrganizationName(PACKAGE_NAME_STR);
    QCoreApplication::setApplicationName(ACTIVITY_NAME_STR);
    QCoreApplication::setApplicationVersion(VERSION_STR);
    QGuiApplication app(argc, argv);

    // Получаем текущую системную локаль (например, ru_RU, en_US)
    QLocale sysLocale = QLocale::system();
    // Загрузка перевода  приложения
    QTranslator appTranslator;
    // Ищет в ресурсах (:/i18n) файлы вида myapp_ru.qm или myapp_ru_RU.qm
    if (appTranslator.load(sysLocale, QLatin1String(ACTIVITY_NAME_STR), "_"_L1, ":/i18n"_L1)) {
        app.installTranslator(&appTranslator);
    } else {
        qWarning() << "Не удалось загрузить перевод приложения для:" << sysLocale.name();
    }

    // Загрузка переводов для стандартных элементов Qt (кнопки "ОК", "Отмена" и т.д.)
    QTranslator qtTranslator;
    // На мобильных платформах переводы Qt также упаковываются внутрь ресурсов приложения автоматически
    if (qtTranslator.load(sysLocale, "qt"_L1, "_"_L1, ":/qt-project.org/imports/QtQuick/Controls/i18n"_L1)) {
        app.installTranslator(&qtTranslator);
    }

#ifdef QT_DEBUG
    // Правильное разделение через \n, без точки с запятой внутри строки
    QLoggingCategory::setFilterRules(
        "qt.qml.binding.removal.info=true\n"
        "qt.qml.imports.debug=true"
        );
// "qt.scenegraph.time.renderer=true;\n"
// "qt.scenegraph.time.renderloop=true;");
#endif

    QQmlApplicationEngine engine;

    // Добавляем пути поиска модулей для разработки
    // Стандартные пути установки Qt
    engine.addImportPath(QLibraryInfo::path(QLibraryInfo::QmlImportsPath));

#ifdef QT_DEBUG
    QStringList paths;
    scanDirectoryPaths("://qt/qml", paths);
    // qDebug() << "[DEV.Main] All resources:" << paths;
#ifdef QML_DEV_IMPORT_PATH
    // Путь к модулям в build-директории (для локальной разработки)
    // Используем applicationDirPath() — где лежит исполняемый файл
    const QString buildImportPath = QString::fromUtf8(QML_DEV_IMPORT_PATH);
    //qDebug() << "[APP.CPP]  buildImportPath (from CMake):" << buildImportPath;
    if (QDir(buildImportPath).exists()) {
        engine.addImportPath(buildImportPath);
        //qDebug() << "[APP.CPP] Added QML import path:" << buildImportPath;
    } else {
        qWarning() << "[APP.CPP] WARNING: CMake QML path does not exist:" << buildImportPath;
    }
#endif
    //qDebug() << "[APP.CPP] QML import paths:" << engine.importPathList();
#endif

    // 1. Перехватываем полный провал создания объекта (ошибки синтаксиса, импортов, синглтонов)
    QObject::connect(&engine, &QQmlApplicationEngine::objectCreationFailed,
                     &app, [](const QUrl &url) {
                         qCritical() << "=============================================";
                         qCritical() << "=== ФАТАЛЬНЫЙ СБОЙ ИНИЦИАЛИЗАЦИИ QML ===";
                         qCritical() << "Движок не смог скомпилировать или создать объект:" << url;
                         qCritical() << "Проверьте: синтаксис, синглтоны (MColors/MFonts) и прагмы.";
                         qCritical() << "=============================================";
                         QCoreApplication::exit(-1);
                     },
                     Qt::QueuedConnection);

    // 2. Перехватываем ситуацию, если модуль определился, но корневой объект не создался (вернул nullptr)
    QObject::connect(&engine, &QQmlApplicationEngine::objectCreated,
                     &app, [](const QObject *obj, const QUrl &objUrl) {
                         if (!obj) {
                             qCritical() << "=============================================";
                             qCritical() << "=== КРИТИЧЕСКАЯ ОШИБКА QML ===";
                             qCritical() << "Корневой объект QML инициализирован как nullptr!";
                             qCritical() << "Сбой произошел при загрузке URL:" << objUrl;
                             qCritical() << "=============================================";
                             QCoreApplication::exit(-1);
                         }
                     },
                     Qt::QueuedConnection);

    /**
     * @brief В то время как синглтоны могут использоваться для передачи состояния на QML, они расточительны,
     * когда состояние необходимо только для первоначальной настройки приложения.
     * В этом случае часто можно использовать QQmlApplicationEngine:setInitialProperties.
     */
    bool isDebugMode = []() {
#ifdef QT_DEBUG
        return true;
#else
        return false;
#endif
    }();

    QString appVersion = QCoreApplication::applicationVersion();
    QString buildQtVersion = QString("This program build with Qt version %1.").arg(QT_VERSION_STR);

    QVariantMap initialProperties;
    initialProperties["isDebugMode"] = QVariant::fromValue(isDebugMode);
    initialProperties["appVersion"] = QVariant::fromValue(appVersion);
    initialProperties["buildQtVersion"] = QVariant::fromValue(buildQtVersion);

    engine.setInitialProperties(initialProperties);
    engine.loadFromModule("io.github.zanyxdev.mathpvp", "Main");
    return QCoreApplication::exec();
}
