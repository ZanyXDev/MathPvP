find_package(Qt6 REQUIRED COMPONENTS Gui)

# Qt автоматически сгенерирует QQmlExtensionPlugin и qmldir
qt_add_qml_module(AndroidUtilsModule
    URI ${APP_PACKAGE_NAME}.androidutils
    VERSION 1.0
    SOURCES
        androidutils.cpp androidutils.h
)

target_link_libraries(AndroidUtilsModule PRIVATE Qt6::Gui)
