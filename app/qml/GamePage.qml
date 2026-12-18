import QtQuick
import QtQuick.Controls
import QtQuick.Controls.Material
import QtQuick.Layouts

import io.github.zanyxdev.mathpvp.androidutils

Page {
    id: root
    objectName: "GamePage"

    // ----- Property Declarations

    property int pageIndex: 0
    property bool pageActive: false
    property color backgroundColor: Material.backgroundColor

    // ----- Signal declarations


    // ----- Size information
    // ----- Then comes the other properties. There's no predefined order to these.
    onPageActiveChanged: {
        console.log(`${root.objectName}.pageIndex [${root.pageIndex}]`)
        console.log(`${root.objectName}.pageActive [${root.pageActive}]`)
        if (root.pageActive === true) {

        }
    }

    Component.onCompleted: {
        console.log(`${root.objectName} [${root.height}h,${root.width}w]`)
    }

    // ----- Visual children.
    Pane {
        id: card
        width: parent.width-16
        height: parent.height-16
        anchors.centerIn: parent

        // 1. Задаем эффект тени (Z-ось в Material Design)
        Material.elevation: 4
        Material.containerStyle: Material.Filled
        Material.background: root.backgroundColor

        ColumnLayout{
            anchors.fill:parent
            spacing:16
            GridLayout {
                id: remotePlayerCard
                Layout.fillWidth: true
                columns: 2
                rows: 2
                columnSpacing: 12
                rowSpacing: 4
                // 1. Верхняя левая ячейка (Строка 0, Колонка 0)
                TimeIndicator {
                    id: timeIndicator
                    Layout.row: 0
                    Layout.column: 0
                    Layout.preferredHeight: 72
                    Layout.preferredWidth: 128
                }
                // 2. Нижняя левая ячейка (Строка 1, Колонка 0)
                Label {
                    id: remotePlayerName
                    Layout.row: 1
                    Layout.column: 1
                    Layout.fillWidth: true

                    text: qsTr("Remote")
                    font.pixelSize: 16
                    font.bold: true
                    elide: Text.ElideRight // Обрезка длинного имени троеточием
                }
                // 3. Правая ячейка на всю высоту (Строка 0, Колонка 1, высота 2 строки)
                Image {
                    id: avatarImage
                    Layout.row: 0
                    Layout.column: 1

                    Layout.preferredWidth: 64
                    Layout.preferredHeight: 64
                    Layout.alignment: Qt.AlignVCenter | Qt.AlignRight

                    fillMode: Image.PreserveAspectCrop
                    source: "qrc:/assets/images/players/foxy-normal.jpeg"

                }
            }
            Item{
                Layout.fillWidth: true
                Layout.fillHeight:  true
            }
        }
    }
    // ----- Qt provided non-visual children
    // -------- JS function ---------------------
    // Вызывать также при изменении статусов, если страница активна

}
