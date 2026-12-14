package ru.nickstokes215.linktowindowsicon;

import android.app.Activity;
import android.content.ActivityNotFoundException;
import android.content.Intent;
import android.net.Uri;
import android.os.Bundle;
import android.widget.Toast;

/**
 * Пустая обёртка: иконка в главном меню.
 * По нажатию сразу открывает «Связь с Windows» (com.microsoft.appmanager) и закрывается.
 * Если пакета нет — страница этого же пакета в Play.
 * Своего экрана нет.
 *
 * Имя в главном меню берётся с подписи Activity.
 * Имя в списке установленных приложений — с подписи application, там есть пометка «иконка».
 * Эти две подписи не склеивать.
 * Имя самого пакета обёртки — ru.nickstokes215.linktowindowsicon. Не возвращать его к чужому идентификатору.
 */
public class MainActivity extends Activity {

    /** Пакет официального приложения Microsoft «Связь с Windows». */
    private static final String TARGET = "com.microsoft.appmanager";

    /** Страница того же пакета. Открывается, только если приложения в системе нет. */
    private static final String STORE =
            "https://play.google.com/store/apps/details?id=com.microsoft.appmanager";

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
        if (launch != null) {
            launch.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK | Intent.FLAG_ACTIVITY_RESET_TASK_IF_NEEDED);
            try {
                startActivity(launch);
                return;
            } catch (ActivityNotFoundException gone) {
                // Пакет успел пропасть между проверкой и запуском.
            }
        }
        openStore();
    }

    private void openStore() {
        Intent view = new Intent(Intent.ACTION_VIEW, Uri.parse(STORE));
        view.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK);
        // Сначала само приложение Play, чтобы не уезжать в браузер.
        view.setPackage("com.android.vending");
        try {
            startActivity(view);
            return;
        } catch (ActivityNotFoundException noPlay) {
            view.setPackage(null);
        }
        try {
            startActivity(view);
        } catch (ActivityNotFoundException nowhere) {
            Toast.makeText(this, R.string.missing, Toast.LENGTH_LONG).show();
        }
    }
}
