package io.github.zanyxdev.mathpvp; // ваш пакет

import android.os.Bundle;
import org.qtproject.qt.android.bindings.QtActivity;
import androidx.core.splashscreen.SplashScreen; // Импортируем библиотеку

public class MainActivity extends QtActivity {
    @Override
    public void onCreate(Bundle savedInstanceState) {
        // Вызываем ИМЕННО ПЕРЕД super.onCreate()
        SplashScreen.installSplashScreen(this);
        
        super.onCreate(savedInstanceState);
    }
}
