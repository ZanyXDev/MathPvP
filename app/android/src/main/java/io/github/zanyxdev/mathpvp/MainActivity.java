package io.github.zanyxdev.mathpvp;

import android.os.Bundle;
import org.qtproject.qt.android.bindings.QtActivity;
import androidx.core.splashscreen.SplashScreen;

public class MainActivity extends QtActivity {
    private static boolean isQtRendered = false;

    // Этот метод вызваем из C++
    public static void setQtRendered() {
        isQtRendered = true;
    }

    @Override
    public void onCreate(Bundle savedInstanceState) {
        // Устанавливаем официальный SplashScreen API от Google
        SplashScreen splashScreen = SplashScreen.installSplashScreen(this);

        super.onCreate(savedInstanceState);

        // Блокируем скрытие сплэша, пока флаг равен false
        splashScreen.setKeepOnScreenCondition(new SplashScreen.KeepOnScreenCondition() {
            @Override
            public boolean shouldKeepOnScreen() {
                return !isQtRendered;
            }
        });
    }
}
