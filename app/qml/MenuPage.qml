import QtQuick
import QtQuick.Controls
import QtQuick.Controls.Material
import QtQuick.Layouts

import io.github.zanyxdev.mathpvp.androidutils

Page {
  id: root

  // ----- Property Declarations

  property int pageIndex: 0
  property bool pageActive: false
  property color backgroundColor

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
    Material.containerStyle: Material.Filled
    Material.background: root.backgroundColor

    ColumnLayout{
      anchors.fill:parent
      spacing:16
      Button{
        id:showGamePageButton
        text:qsTr("StartGame")
        onClicked:{
          root.showGamePage()
        }
      }
      Button{
        property bool openSettings: false
        id:createMathButton
        text:qsTr("Create Math")
        onClicked:{
          (openSettings) ?
                AndroidUtils.nativeOpenAppSettings() :
                root.evaluatePermissionState()
        }
      }
      Button{
        text:qsTr("Joint to Math")
        onClicked:{
          console.log("Test click Joint to Math")
          AndroidUtils.nativeOpenAppSettings()
        }
      }
      Button{
        text:qsTr("Start Foreground Service")
        onClicked:{
          console.log("Start Foreground Service")
          AndroidUtils.startService()
        }
      }
      Button{
        text:qsTr("Stop Foreground Service")
        onClicked:{
          console.log("Stop Foreground Service")
          AndroidUtils.stopService()
        }
      }
    }

  }

  // --------------------------------- Dialogs ----------------------------------
  ShowRationaleDialog{
    id:rationalDialog

    onAccepted: {
      // Запрашиваем, но НЕ проверяем результат здесь.
      // Результат будет обработан при следующем вызове evaluatePermissionState()
      // после изменения статуса извне.
      PermissionManager.request()
      console.log( `Request permissions now` )

    }
    onRejected: {
      createMathButton.openSettings = true
      console.log( `User dont won't request permissions` )
      AndroidUtils.showToast(qsTr("Don't request permissions. Enable only single game."), false)
    }
  }


  // ----- Qt provided non-visual children
  // -------- JS function ---------------------
  // Вызывать также при изменении статусов, если страница активна
  // Connections { target: PermissionManager; function onBtPermissionStatusChanged() { evaluatePermissionState() } }

  function evaluatePermissionState() {
    const bt = PermissionManager.btPermissionStatus
    const loc = PermissionManager.locPermissionStatus
    const isGranted = (bt === Qt.PermissionStatus.Granted && loc === Qt.PermissionStatus.Granted)
    const isDenied = (bt === Qt.PermissionStatus.Denied || loc === Qt.PermissionStatus.Denied)
    const isUndetermined = (bt === Qt.PermissionStatus.Undetermined || loc === Qt.PermissionStatus.Undetermined)

    if (isGranted) {
      root.showGamePage()
      return
    }

    if (isDenied) {
      // Если хотя бы одно запрещено (особенно "не спрашивать"), сразу шлем в настройки
      AndroidUtils.showToast(qsTr("Permissions are required. Please enable them in Settings."), false)
      AndroidUtils.nativeOpenAppSettings()
      return
    }

    if (isUndetermined) {

      console.log("Каких-то прав не хватает. Показываем Rationale Dialog.")
      // Настраиваем текст под контекст Nearby Connections
      //: Для обнаружения игроков поблизости Google Nearby требует одновременного доступа к Bluetooth и Геопозиции.
      let info = qsTr("To detect nearby players, Google Nearby requires simultaneous access to Bluetooth and location services.")
      rationalDialog.openWithReason( info )
    }
  }
}
