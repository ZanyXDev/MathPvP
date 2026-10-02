/**
  * При первом старте операционная система Android производит тяжелую первоначальную инициализацию
  * кэша приложения, из-за чего главный Java-поток намертво блокируется (пропуск 98 кадров!).
  * В этот момент движок Qt 6 параллельно пытается инициализироваться, но из-за сильного лага потока
  * ViewTreeObserver нативного сплэша возвращает false (ОС считает, что окно зависло).
  * В итоге срабатывает внутренний таймаут инициализации Android-биндингов Qt, и сам рантайм Qt принудительно
  * вызывает аварийный выход из приложения System.exit(0).
*/
package io.github.zanyxdev.mathpvp;

import android.os.Bundle;
import android.view.View;
import android.view.ViewTreeObserver;
import org.qtproject.qt.android.bindings.QtActivity;
import androidx.core.splashscreen.SplashScreen;

public class MainActivity extends QtActivity {
    private static boolean isQtRendered = false;

    public static void setQtRendered() {
        isQtRendered = true;
    }

    @Override
    public void onCreate(Bundle savedInstanceState) {
        // Инициализируем Splash API до super.onCreate
        SplashScreen splashScreen = SplashScreen.installSplashScreen(this);

        super.onCreate(savedInstanceState);

        // ИСПРАВЛЕНИЕ: Безопасное удержание через кастомный пре-драйв слушатель.
        // Это предотвращает вызов System.exit(0) со стороны Qt при пропусках кадров на Huawei
        final View content = findViewById(android.R.id.content);
        content.getViewTreeObserver().addOnPreDrawListener(
            new ViewTreeObserver.OnPreDrawListener() {
                @Override
                public boolean onPreDraw() {
                    // Если Qt подал сигнал готовности — разрешаем рисовать первый кадр и убираем сплэш
                    if (isQtRendered) {
                        content.getViewTreeObserver().removeOnPreDrawListener(this);
                        return true;
                    }
                    // Иначе — удерживаем текущий кадр сплэша без блокировки потока
                    return false;
                }
            }
        );
    }
}
