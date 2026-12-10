package com.microsoft.appmanager.icon;

import android.app.Activity;
import android.content.ActivityNotFoundException;
import android.content.Intent;
import android.os.Bundle;
import android.widget.Toast;

/**
 * Пустая обёртка: иконка в главном меню.
 * По нажатию сразу открывает «Связь с Windows» (com.microsoft.appmanager) и закрывается.
 * Своего экрана нет.
 */
public class MainActivity extends Activity {

    /** Пакет официального приложения Microsoft «Связь с Windows». */
    private static final String TARGET = "com.microsoft.appmanager";

    @Override
    protected void onCreate(Bundle savedInstanceState) {
        super.onCreate(savedInstanceState);
        launchTarget();
        // Не остаёмся в списке недавних и не держим своё окно.
        finish();
    }

    private void launchTarget() {
        // Штатный запуск: система сама находит Activity с MAIN + LAUNCHER.
        Intent launch = getPackageManager().getLaunchIntentForPackage(TARGET);
        if (launch == null) {
            launch = new Intent(Intent.ACTION_MAIN);
            launch.addCategory(Intent.CATEGORY_LAUNCHER);
            launch.setPackage(TARGET);
        }
        launch.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK | Intent.FLAG_ACTIVITY_RESET_TASK_IF_NEEDED);
        try {
            startActivity(launch);
        } catch (ActivityNotFoundException notInstalled) {
            // Единственный случай, когда обёртка что-то показывает: цели нет.
            Toast.makeText(this, R.string.missing, Toast.LENGTH_LONG).show();
        }
    }
}
