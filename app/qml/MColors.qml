pragma Singleton
import QtQuick

QtObject {
    readonly property color solarizedYellow: "#b58900"
    readonly property color solarizedOrange: "#cb4b16"
    readonly property color solarizedRed:    "#dc322f"
    readonly property color solarizedMagenta:"#d33682"
    readonly property color solarizedViolet: "#6c71c4"
    readonly property color solarizedBlue:   "#268bd2"
    readonly property color solarizedCyan:   "#2aa198"
    readonly property color solarizedGreen:  "#859900"

    readonly property color solarizedBase03:  "#002b36" // Глубокий темный
    readonly property color solarizedBase3:   "#fdf6e3" // Чистый светлый
    readonly property color solarizedBase0:   "#839496" // Текст для темной темы
    readonly property color solarizedBase00:  "#657b83" // Текст для светлой темы

    // Solarized для панелей/карточек:
    readonly property color solarizedBase02: "#073642" // Приподнятая поверхность (темная тема)
    readonly property color solarizedBase2:  "#eee8d5" // Приподнятая поверхность (светлая тема)

    // для рамки клавиш  или Material.frameColor.
    readonly property color solarizedBase01: "#586e75"
    readonly property color solarizedBase1: "#93a1a1"

    // Факторы прозрачности по спецификации Material Design
    readonly property real alphaDisabledText: 0.38
    readonly property real alphaDisabledContainer: 0.12

    // Функция для создания правильного заблокированного цвета (смешивание с фоном)
    function getDisabledColor(foreground, alpha) {
        return Qt.alpha(foreground, alpha) // Qt Quick автоматически наложит альфу поверх подложки
    }
}
