package iq.adamshop.store;

import android.app.AlertDialog;
import android.content.ClipData;
import android.content.ClipboardManager;
import android.os.Build;
import android.os.Bundle;
import android.widget.ScrollView;
import android.widget.TextView;
import android.widget.Toast;
import java.io.File;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;

/**
 * Opens the store in Chrome (Trusted Web Activity). If the previous run crashed, it first shows the
 * saved error with a copy button, so the owner can send it; then it continues to the store.
 */
public class LauncherActivity extends com.google.androidbrowserhelper.trusted.LauncherActivity {
    private boolean showingCrash;

    @Override protected boolean shouldLaunchImmediately() {
        File crash = new File(getFilesDir(), App.CRASH_FILE);
        if (!crash.exists()) return super.shouldLaunchImmediately();
        String report;
        try {
            report = Build.VERSION.SDK_INT >= 26
                ? new String(Files.readAllBytes(crash.toPath()), StandardCharsets.UTF_8) : "(unreadable)";
        } catch (Exception error) {
            report = "(unreadable) " + error;
        }
        crash.delete();
        showCrash(report);
        return false;
    }

    private void showCrash(String report) {
        showingCrash = true;
        TextView text = new TextView(this);
        text.setText(report);
        text.setTextIsSelectable(true);
        text.setTextSize(11);
        int pad = (int) (16 * getResources().getDisplayMetrics().density);
        text.setPadding(pad, pad, pad, pad);
        ScrollView scroll = new ScrollView(this);
        scroll.addView(text);
        new AlertDialog.Builder(this, android.R.style.Theme_DeviceDefault_Light_Dialog_Alert)
            .setTitle("صار خلل بالتطبيق")
            .setView(scroll)
            .setPositiveButton("نسخ الخطأ", (dialog, which) -> {
                ClipboardManager clipboard = (ClipboardManager) getSystemService(CLIPBOARD_SERVICE);
                clipboard.setPrimaryClip(ClipData.newPlainText("Adam Shop error", report));
                Toast.makeText(this, "انسخ. دزّه للمطوّر.", Toast.LENGTH_LONG).show();
                continueToStore();
            })
            .setNegativeButton("متابعة", (dialog, which) -> continueToStore())
            .setOnCancelListener(dialog -> continueToStore())
            .show();
    }

    private void continueToStore() {
        if (!showingCrash) return;
        showingCrash = false;
        launchTwa();
    }
}
