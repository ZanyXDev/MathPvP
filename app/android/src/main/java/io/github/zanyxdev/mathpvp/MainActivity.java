package io.github.zanyxdev.mathpvp;

import android.os.Bundle;
import org.qtproject.qt.android.bindings.QtActivity;
import androidx.core.splashscreen.SplashScreen;

public class MainActivity extends QtActivity {
    // Флаг готовности интерфейса Qt
    private static boolean isQtRendered = false;

    // Статический метод, который мы вызовем из C++
    public static void setQtRendered() {
        isQtRendered = true;
    }

    @Override
    public void onCreate(Bundle savedInstanceState) {
        // Устанавливаем сплэш-скрин
        SplashScreen splashScreen = SplashScreen.installSplashScreen(this);

        super.onCreate(savedInstanceState);

        // Удерживаем сплэш на экране, пока флаг isQtRendered равен false
        splashScreen.setKeepOnScreenCondition(new SplashScreen.KeepOnScreenCondition() {
            @Override
            public boolean shouldKeepOnScreen() {
                return !isQtRendered;
            }
        });
    }
}
