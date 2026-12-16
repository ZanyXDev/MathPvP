#pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts

StackLayout {
    id: root
    anchors.fill: parent

    property int previousIndex: 0
    property Item previousItem
    property Item currentItem

    Component.onCompleted: {
        previousIndex = currentIndex
        console.log(`StackLayout.currentIndex [${root.currentIndex}]`)
        console.log(`StackLayout.count [${root.count}]`)

        // Инициализируем прозрачность всех элементов, кроме первого
        for (let i = 1; i < count; ++i) {
            children[i].opacity = 0
        }
    }

    // 🔹 ЕДИНСТВЕННЫЙ экземпляр анимации, переиспользуемый при каждом переключении
    ParallelAnimation {
        id: crossFader
        property Item fadeOutTarget: null
        property Item fadeInTarget: null

        NumberAnimation {
            target: crossFader.fadeOutTarget
            property: "opacity"
            to: 0
            duration: 500
            easing.type: Easing.Linear
        }

        NumberAnimation {
            target: crossFader.fadeInTarget
            property: "opacity"
            to: 1
            duration: 500
            easing.type: Easing.Linear
        }
    }

    onCurrentIndexChanged: {
        console.log(`StackLayout.onCurrentIndexChanged [${root.currentIndex}]`)

        previousItem = root.children[previousIndex]
        currentItem = root.children[currentIndex]

        if (previousItem && currentItem && (previousItem !== currentItem)) {
            previousItem.visible = true
            currentItem.visible = true

            // Гарантируем, что новый элемент начинается с прозрачности 0 перед анимацией
            currentItem.opacity = 0

            // Просто обновляем цели и запускаем существующую анимацию
            crossFader.fadeOutTarget = previousItem
            crossFader.fadeInTarget = currentItem

            crossFader.restart() // ✅ qmllint теперь знает, что это ParallelAnimation
        }

        previousIndex = currentIndex
    }

    function next(){
        console.log(`root.currentIndex:${root.currentIndex}, root.count:${root.count}`)
        if (root.currentIndex < root.count-1 )
           root.currentIndex ++
    }

    function prev(){
        if (root.currentIndex > 0 )
           root.currentIndex --
    }

    function setIndex( idx ){
        if  ( (idx < root.count-1) && (idx > 0) && (idx != root.currentIndex  ))
           root.currentIndex = idx
    }
}