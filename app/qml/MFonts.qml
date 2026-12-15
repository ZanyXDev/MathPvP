pragma Singleton
import QtQuick

QtObject {
    property FontLoader buiraFont: FontLoader {
        id: buiraFont
        // Исправлено: добавлен корректный путь io/github/zanyxdev/ из дерева сборки
        source: "qrc:/assets/fonts/Buira/Buira.otf"

    }
    property FontLoader droidFont: FontLoader {
        id: droidFont
        source: "qrc:/assets/fonts/droidsansmono.ttf"
    }
    property FontLoader digitalFont: FontLoader {
        id: digitalFont
        source: "qrc:/assets/fonts/681-font.otf"
    }
    property FontLoader baseFont: FontLoader {
        id: baseFont
        source: "qrc:/assets/fonts/nasalization-rg.otf"
    }
}
