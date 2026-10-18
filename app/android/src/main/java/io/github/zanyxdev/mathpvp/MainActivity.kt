package io.github.zanyxdev.mathpvp

import android.os.Bundle
import android.view.View
import android.view.ViewTreeObserver
import androidx.core.splashscreen.SplashScreen
import org.qtproject.qt.android.bindings.QtActivity

/**
  * При первом старте операционная система Android производит тяжелую первоначальную инициализацию
  * кэша приложения, из-за чего главный Java-поток намертво блокируется (пропуск 98 кадров!).
  * В этот момент движок Qt 6 параллельно пытается инициализироваться, но из-за сильного лага потока
  * ViewTreeObserver нативного сплэша возвращает false (ОС считает, что окно зависло).
  * В итоге срабатывает внутренний таймаут инициализации Android-биндингов Qt, и сам рантайм Qt принудительно
  * вызывает аварийный выход из приложения System.exit(0).
*/
class MainActivity : QtActivity() {

/**
  * @note Поскольку метод setQtRendered() может быть вызван из C++/QML (например, через QMetaObject::invokeMethod),
  * а чтение флага происходит в главном потоке Android (onPreDraw), переменную isQtRendered следует сделать @Volatile.
  * Это гарантирует видимость изменения флага между потоками без блокировок.
*/
    companion object {
        @JvmStatic
        @Volatile
        private var isQtRendered = false

        @JvmStatic
        fun setQtRendered() {
            isQtRendered = true
        }
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        // Сбрасываем флаг готовности Qt при создании (или пересоздании) Activity.
        // Это предотвращает использование устаревшего (stale) состояния true.
        isQtRendered = false

        // Безопасное удержание через кастомный пре-драйв слушатель.
        // Это предотвращает вызов System.exit(0) со стороны Qt при пропусках кадров на Huawei
        // Set up an OnPreDrawListener to the root view.
        val content: View = findViewById(android.R.id.content)
        content.viewTreeObserver.addOnPreDrawListener(
           object : ViewTreeObserver.OnPreDrawListener {
            override fun onPreDraw(): Boolean {
                // Если Qt подал сигнал готовности — разрешаем рисовать первый кадр и убираем сплэш
                return if ( isQtRendered ) {
                    // The content is ready. Start drawing.
                    content.viewTreeObserver.removeOnPreDrawListener(this)
                    true
                    } else {
                    // Иначе — удерживаем текущий кадр сплэша без блокировки потока
                    false
                }
            }
        }
    )
}
}

