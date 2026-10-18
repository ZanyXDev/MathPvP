find_package(Qt6 REQUIRED COMPONENTS Gui Concurrent Network)

# Qt автоматически сгенерирует QQmlExtensionPlugin и qmldir
qt_add_qml_module(NotifyPermissionModule
    URI ${APP_PACKAGE_NAME}.core
    VERSION 1.0
    SOURCES
        notifypermission.cpp  notifypermission.h
)

target_link_libraries(NotifyPermissionModule PRIVATE
    Qt6::Network
)
