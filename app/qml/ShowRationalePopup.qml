import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Controls.Material

Popup {
    id: root
    property string rationaleText:qsTr("This Application needs BT,Wi-Fi and Location Permissions  (Devices Nearby and Location) to be able Multiplayer games.\nHit YES to request the Permission now.\nHint: The App will never use your Location.")
    property int radius: 12
    modal: true
    focus: true
    parent: Overlay.overlay
    anchors.centerIn: Overlay.overlay
    implicitWidth: Overlay.overlay.width * 0.85
    closePolicy: Popup.NoAutoClose // Нельзя закрыть кликом мимо
    // Дефолтное значение Material.elevation 3 (в соответствии со спецификацией М3 значения снижены)
    Material.elevation: 3

    // Явный фон обязателен для корректной отрисовки тени
    Material.background: parent.Material.background
    // ----- Qt provided visual children
    background: Rectangle {
        color: root.Material.background
        border.color: root.Material.frameColor
        radius: root.radius
    }

    ColumnLayout{

    }
}
