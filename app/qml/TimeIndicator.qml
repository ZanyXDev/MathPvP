pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts

Item {
    id: root
    objectName: "TimeIndicator"

    // ----- Публичные свойства и API -----
    property int totalCount: 5
    property int activeCount: totalCount

    // Цвета (уже настроены под Solarized, но можно переопределить снаружи)
    property color activeColor: "#2aa198"   // solarizedCyan (активный)
    property color flashColor: "#dc322f"    // solarizedRed (цвет вспышки)
    property color inactiveColor: "#073642" // solarizedBase02 (потухший слот)
    
    property real itemRadius: 4
    property real spacing: 8

    implicitWidth: 160
    implicitHeight: 16

    // Сигнал, который сработает, когда погаснет последний прямоугольник
    signal allExtinguished()

    function extinguishOne() {
        if (activeCount > 0) {
            activeCount--
            if (activeCount === 0) {
                root.allExtinguished()
            }
        }
    }

    function reset() {
        activeCount = totalCount
    }

    // ----- Визуальная часть -----
    RowLayout {
        anchors.fill: parent
        spacing: root.spacing

        Repeater {
            model: root.totalCount

            delegate: Rectangle {
                id: slotDelegate
                required property int index

                Layout.fillWidth: true
                Layout.fillHeight: true
                radius: root.itemRadius
                color: root.inactiveColor

                // Внутренний индикатор с анимацией
                Rectangle {
                    id: glowRect
                    anchors.fill: parent
                    radius: parent.radius
                    color: root.activeColor
                    opacity: 1.0

                    // Вычисляем, должен ли этот конкретный слот гореть сейчас
                    readonly property bool isActive: slotDelegate.index < root.activeCount

                    onIsActiveChanged: {
                        if (!isActive) {
                            // Если слот стал неактивным — запускаем вспышку и затухание
                            restoreAnim.stop()
                            extinguishAnim.start()
                        } else {
                            // Если вызвали reset() — плавно возвращаем исходный вид
                            extinguishAnim.stop()
                            restoreAnim.start()
                        }
                    }
                    /// TODO: Расссмотреть возможность выноса анимации из делегата для переиспользования
                    // Сценарий: Красная вспышка -> Увеличение -> Плавное затухание
                    SequentialAnimation {
                        id: extinguishAnim

                        // Шаг 1: Резкая вспышка красным + легкий импульс масштаба
                        ParallelAnimation {
                            ColorAnimation {
                                target: glowRect
                                property: "color"
                                to: root.flashColor
                                duration: 120
                                easing.type: Easing.OutQuad
                            }
                            NumberAnimation {
                                target: glowRect
                                property: "scale"
                                to: 1.18
                                duration: 120
                                easing.type: Easing.OutQuad
                            }
                        }

                        // Шаг 2: Короткая фиксация красного цвета, чтобы глаз успел заметить удар
                        PauseAnimation { duration: 100 }

                        // Шаг 3: Плавное затухание и возврат масштаба
                        ParallelAnimation {
                            NumberAnimation {
                                target: glowRect
                                property: "opacity"
                                to: 0.0
                                duration: 400
                                easing.type: Easing.InOutQuad
                            }
                            NumberAnimation {
                                target: glowRect
                                property: "scale"
                                to: 1.0
                                duration: 400
                                easing.type: Easing.InOutQuad
                            }
                        }
                    }

                    // Сценарий восстановления (при reset())
                    ParallelAnimation {
                        id: restoreAnim
                        ColorAnimation {
                            target: glowRect
                            property: "color"
                            to: root.activeColor
                            duration: 250
                        }
                        NumberAnimation {
                            target: glowRect
                            property: "opacity"
                            to: 1.0
                            duration: 250
                        }
                        NumberAnimation {
                            target: glowRect
                            property: "scale"
                            to: 1.0
                            duration: 250
                        }
                    }
                }
            }
        }
    }
}
