#Чтобы qmllint и QtCreator находили модуль при разработке,
set(QT_QML_OUTPUT_DIRECTORY "${CMAKE_BINARY_DIR}/qt/qml")

find_package(Qt6 REQUIRED COMPONENTS Gui Concurrent Network)

# Qt автоматически сгенерирует QQmlExtensionPlugin и qmldir
qt_add_qml_module(CorePlugin
    URI ${APP_PACKAGE_NAME}.core
    VERSION 1.0
    SOURCES
        appcontroller.cpp  appcontroller.h
)

target_link_libraries(CorePlugin PRIVATE
    Qt6::Gui
    Qt6::Concurrent
    Qt6::Network
)
