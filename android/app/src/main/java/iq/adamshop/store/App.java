package iq.adamshop.store;

import android.app.Application;
import android.os.Build;
import android.util.Log;
import java.io.File;
import java.io.FileOutputStream;
import java.nio.charset.StandardCharsets;

/** Saves any crash in this app's process so the next launch can show it to the owner. */
public class App extends Application {
    static final String CRASH_FILE = "last_crash.txt";

    @Override public void onCreate() {
        super.onCreate();
        Thread.UncaughtExceptionHandler previous = Thread.getDefaultUncaughtExceptionHandler();
        Thread.setDefaultUncaughtExceptionHandler((thread, error) -> {
            try (FileOutputStream out = new FileOutputStream(new File(getFilesDir(), CRASH_FILE))) {
                String report = "Adam Shop " + BuildConfig.VERSION_NAME + " (" + BuildConfig.VERSION_CODE + "), Android "
                    + Build.VERSION.RELEASE + " (API " + Build.VERSION.SDK_INT + "), " + Build.MANUFACTURER + " " + Build.MODEL
                    + "\n" + Log.getStackTraceString(error);
                out.write(report.getBytes(StandardCharsets.UTF_8));
            } catch (Exception ignored) {
                // Never hide the original crash.
            }
            if (previous != null) previous.uncaughtException(thread, error);
        });
    }
}
