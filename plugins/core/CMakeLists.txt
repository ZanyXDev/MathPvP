find_package(Qt6 REQUIRED COMPONENTS Gui Concurrent Network)

# Qt автоматически сгенерирует QQmlExtensionPlugin и qmldir
qt_add_qml_module(CoreModule
    URI ${APP_PACKAGE_NAME}.core
    VERSION 1.0
    SOURCES
        appcontroller.cpp  appcontroller.h
)

target_link_libraries(CoreModule PRIVATE
    Qt6::Gui
    Qt6::Concurrent
    Qt6::Network
)
