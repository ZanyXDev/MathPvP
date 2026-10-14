import QtQuick
import QtQuick.Controls
import QtQuick.Controls.Material
import QtQuick.Layouts

import io.github.zanyxdev.mathpvp.androidutils

Page {
  id: root

  ///TODO add private QtObject

  // ----- Property Declarations
  // Required properties should be at the top.
  property var rationalDialog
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
        id:createMathButton
        text:qsTr("Create Math")
        onClicked:{
          console.log("Пользователь инициировал поиск Bluetooth...")
          // Для Google Nearby проверяем ОБА разрешения одновременно
          let hasBT = (PermissionManager.btPermissionStatus === Qt.PermissionStatus.Granted)
          let hasLoc = (PermissionManager.locPermissionStatus === Qt.PermissionStatus.Granted)

          if (hasBT && hasLoc) {
            console.log("Все права есть. Запускаем Google Nearby Connections...")
            // Вызов  C++ слоя Nearby
          } else {
            console.log("Каких-то прав не хватает. Показываем Rationale Dialog.")
            // Настраиваем текст под контекст Nearby Connections

            // Открываем диалог (объявленный в main.qml через alias)
            // qsTr("Для обнаружения игроков поблизости Google Nearby требует одновременного доступа к Bluetooth и Геопозиции.")
            let info = qsTr("To detect nearby players, Google Nearby requires simultaneous access to Bluetooth and location services.")
            root.rationalDialog.openWithReason( info )
          }
        }
      }
      Button{
        text:qsTr("Joint to Math")
        onClicked:{
          console.log("Test click Joint to Math")
          AndroidUtils.nativeOpenAppSettings()
        }
      }
    }

  }

  // ----- Qt provided non-visual children

}
