import QtQuick
import QtQuick.Controls
import QtQuick.Controls.Material
import QtQuick.Layouts

Page {
  id: root

  ///TODO add private QtObject

  // ----- Property Declarations
  // Required properties should be at the top.

  property int pageIndex: 0
  property bool pageActive: false

  // ----- Signal declarations
  signal showGamePage

  // ----- Size information
  // ----- Then comes the other properties. There's no predefined order to these.
  onPageActiveChanged: {
    console.log(`MenuPage.pageIndex [${root.pageIndex}]`)
    console.log(`MenuPage.pageActive [${root.pageActive}]`)
    if (root.pageActive === true) {

    }
  }

  Component.onCompleted: {
    console.log(`MenuPage [${root.height}h,${root.width}w]`)
  }

  // ----- Visual children.
  Pane {
    id: card
    width: parent.width-16
    height: parent.height-16
    anchors.centerIn: parent

    // 1. Задаем эффект тени (Z-ось в Material Design)
    Material.elevation: 4
    ColumnLayout{
      anchors.fill:parent
      spacing:16
      Button{
        text:qsTr("Create Math")
      }
      Button{
        text:qsTr("Joint to Math")
      }
    }

  }

  // ----- Qt provided non-visual children

}
