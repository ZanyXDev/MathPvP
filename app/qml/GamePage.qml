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
    property color activeColor: "#2aa198"   // solarizedCyan (активный)
    property color flashColor: "#dc322f"    // solarizedRed (цвет вспышки)
    property color inactiveColor: "#073642" // solarizedBase02 (потухший слот)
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
       wathTimer.start()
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
                Layout.alignment: Qt.AlignVCenter | Qt.AlignHCenter

                columns: 2
                rows: 2
                columnSpacing: 12
                rowSpacing: 4

                TimeIndicator {
                    id: timeIndicator
                    Layout.row: 0
                    Layout.column: 0
                    Layout.rowSpan: 2
                    Layout.preferredHeight: 84
                    Layout.fillWidth: true
                    activeColor: root.activeColor  // solarized (активный)
                    flashColor: root. flashColor   // solarizedRed (цвет вспышки)
                    inactiveColor:root.inactiveColor
                }

                Image {
                    id: avatarImage
                    Layout.row: 0
                    Layout.column: 1

                    Layout.preferredWidth: 64
                    Layout.preferredHeight: 64
                    Layout.alignment: Qt.AlignVCenter | Qt.AlignHCenter

                    fillMode: Image.PreserveAspectCrop
                    source: "qrc:/assets/images/players/foxy-normal.jpeg"
                }

                Label {
                    id: remotePlayerName
                    Layout.row: 1
                    Layout.column: 1
                    Layout.fillWidth: true
                    Layout.alignment: Qt.AlignVCenter | Qt.AlignHCenter

                    text: qsTr("Remote")
                    font{
                        family: MFonts.baseFont
                        pixelSize: 14
                        italic: true
                    }
                    verticalAlignment: Text.AlignVCenter | Qt.AlignVCenter
                    horizontalAlignment: Text.AlignHCenter
                    elide: Text.ElideRight // Обрезка длинного имени троеточием
                }
            }
            Item{
                Layout.fillWidth: true
                Layout.fillHeight:  true
            }
        }
    }
    // ----- Qt provided non-visual children
    Timer{
        id:wathTimer
        interval: 1000
        repeat: true
        onTriggered: {
            timeIndicator.extinguishOne()
        }
    }
    // -------- JS function ---------------------
    // Вызывать также при изменении статусов, если страница активна
}
