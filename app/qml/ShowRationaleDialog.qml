import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Controls.Material

Dialog {
    id: root

    property int radius: 12
    property string customReasonText: qsTr("This Application needs BT, Wi-Fi and Location Permissions (Devices Nearby and Location) to be able Multiplayer games.")
    readonly property string paragraphStyle: "style='text-indent: 10px; margin: 0; text-align: justify;'"

    modal: true
    focus: true
    parent: Overlay.overlay
    anchors.centerIn: Overlay.overlay
    implicitWidth: Overlay.overlay.width * 0.9
    closePolicy: Popup.NoAutoClose // Закрытие только по кнопкам

    Material.elevation: 3
    Material.background: parent.Material.background

    background: Rectangle {
        color: root.Material.background
        border.color: root.Material.frameColor
        radius: root.radius
    }

    // 1. ВСТРОЕННЫЙ HEADER (Заголовок диалога)
    header: Label {
        horizontalAlignment: Text.AlignHCenter
        padding: 24
        bottomPadding: 16
        text: qsTr("Bluetooth, Wi-Fi and Location Permissions")
        wrapMode: Label.WordWrap
        color: Material.primaryColor
        font {
            family: MFonts.buiraFont
            pixelSize: 16 // В М3 заголовки диалогов обычно чуть крупнее
            bold: true
        }
    }

    // 2. ОСНОВНОЙ КОНТЕНТ ДИАЛОГА (Автоматически размещается между header и footer)
    ColumnLayout {
        spacing: 12
        width: parent.width

        Label {
            id: infoText
            Layout.fillWidth: true
            Layout.leftMargin: 14
            Layout.rightMargin: 14
            text: "<p " + root.paragraphStyle + ">" + root.customReasonText+"</p>"+
                  "<p " + root.paragraphStyle + ">" + qsTr("The App will never use your Location.") +"</p>"
            wrapMode: Label.WordWrap
            horizontalAlignment: Text.AlignJustify
            textFormat: Text.RichText
            font { family: MFonts.buiraFont; pixelSize: 14 }
        }

        MenuSeparator {
            Layout.fillWidth: true
            Layout.leftMargin: 24
            Layout.rightMargin: 24
        }

        Label {
            id: infoTextSecond
            Layout.fillWidth: true
            Layout.leftMargin: 14
            Layout.rightMargin: 14
            text: "<p align='center' style='margin: 0;'>"+qsTr("Press YES to request the Permission now.")+"</p>"
            wrapMode: Label.WordWrap
            horizontalAlignment: Text.AlignHCenter
            textFormat: Text.RichText
            font { family: MFonts.buiraFont; pixelSize: 12 }
        }
    }

    // 3. ВСТРОЕННЫЙ FOOTER (Панель кнопок с правильными отступами Material)
    footer: DialogButtonBox {
        alignment: Qt.AlignRight
        padding: 8
        rightPadding: 24
        bottomPadding: 16
        background: null // Убираем дефолтный фон у коробки кнопок

        Button {
            text: qsTr("No")
            flat: true
            DialogButtonBox.buttonRole: DialogButtonBox.RejectRole
        }

        Button {
            text: qsTr("Yes")
            flat: true
            highlighted: true
            DialogButtonBox.buttonRole: DialogButtonBox.AcceptRole
            // Перехватываем нативные роли кнопок DialogButtonBox
        }
    }


    //--------------------------- JS --------------------------------------------------
    // Создаем функцию-обертку
    function openWithReason(text) {
        root.customReasonText = Qt.binding(function() { return text; });
        root.open();
    }
}
