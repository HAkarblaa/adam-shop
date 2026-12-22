package iq.adamshop.store;

import static org.junit.Assert.*;
import android.app.AlertDialog;
import android.content.Intent;
import java.io.File;
import java.io.FileOutputStream;
import org.junit.Test;
import org.junit.runner.RunWith;
import org.robolectric.Robolectric;
import org.robolectric.RobolectricTestRunner;
import org.robolectric.RuntimeEnvironment;
import org.robolectric.android.controller.ActivityController;
import org.robolectric.annotation.Config;
import org.robolectric.shadows.ShadowAlertDialog;

@RunWith(RobolectricTestRunner.class)
@Config(sdk = {34, 35})
public class LaunchTest {
    private static Intent launcherIntent() {
        Intent i = new Intent(RuntimeEnvironment.getApplication(), LauncherActivity.class);
        i.setAction(Intent.ACTION_MAIN).addCategory(Intent.CATEGORY_LAUNCHER).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK);
        return i;
    }

    @Test public void launchesWithoutCrash() {
        ActivityController<LauncherActivity> c = Robolectric.buildActivity(LauncherActivity.class, launcherIntent()).setup();
        try {
        // Robolectric has no Chrome, so the library's own "App Unavailable" notice is the only dialog:
        // that proves the launch went all the way to opening the store, with no crash dialog first.
        AlertDialog d = ShadowAlertDialog.getLatestAlertDialog();
        assertTrue(d == null || !"صار خلل بالتطبيق".contentEquals(org.robolectric.Shadows.shadowOf(d).getTitle()));
        } finally { c.destroy(); }
    }

    /** Pretend Chrome is installed, so launchTwa() goes the real way (site-settings shortcut, then Chrome). */
    private static void installFakeChrome() {
        android.content.pm.PackageManager pm = RuntimeEnvironment.getApplication().getPackageManager();
        org.robolectric.shadows.ShadowPackageManager spm = org.robolectric.Shadows.shadowOf(pm);
        android.content.pm.PackageInfo chrome = new android.content.pm.PackageInfo();
        chrome.packageName = "com.android.chrome";
        chrome.versionName = "131.0.0.0";
        chrome.setLongVersionCode(677800000L);
        chrome.applicationInfo = new android.content.pm.ApplicationInfo();
        chrome.applicationInfo.packageName = "com.android.chrome";
        chrome.applicationInfo.enabled = true;
        android.content.pm.Signature[] sig = { new android.content.pm.Signature("308201") };
        chrome.signatures = sig;
        android.content.pm.SigningInfo signing = new android.content.pm.SigningInfo();
        org.robolectric.Shadows.shadowOf(signing).setSignatures(sig);
        chrome.signingInfo = signing;
        spm.installPackage(chrome);
        android.content.ComponentName main = new android.content.ComponentName("com.android.chrome", "com.google.android.apps.chrome.Main");
        android.content.ComponentName tabs = new android.content.ComponentName("com.android.chrome", "org.chromium.chrome.browser.customtabs.CustomTabsConnectionService");
        spm.addActivityIfNotPresent(main);
        spm.addServiceIfNotPresent(tabs);
        try {
            android.content.IntentFilter view = new android.content.IntentFilter(Intent.ACTION_VIEW);
            view.addCategory(Intent.CATEGORY_BROWSABLE);
            view.addCategory(Intent.CATEGORY_DEFAULT);
            view.addDataScheme("http");
            view.addDataScheme("https");
            spm.addIntentFilterForActivity(main, view);
            android.content.IntentFilter service = new android.content.IntentFilter("android.support.customtabs.action.CustomTabsService");
            service.addCategory("androidx.browser.trusted.category.TrustedWebActivities");
            service.addCategory("androidx.browser.trusted.category.WebShareTargetV2");
            service.addCategory("androidx.browser.trusted.category.ImmersiveMode");
            spm.addIntentFilterForService(tabs, service);
        } catch (Exception e) { throw new RuntimeException(e); }
    }

    @Test public void launchesWithChromeInstalled() {
        installFakeChrome();
        ActivityController<LauncherActivity> c = Robolectric.buildActivity(LauncherActivity.class, launcherIntent()).setup();
        try {
            org.robolectric.Shadows.shadowOf(android.os.Looper.getMainLooper()).idle();
            AlertDialog d = ShadowAlertDialog.getLatestAlertDialog();
            assertTrue("no 'Chrome unavailable' notice once Chrome is there", d == null);
            // The library enables this screen on every launch (Android 7.1+). A real phone crashes if the
            // manifest does not declare it (1.0.7 did exactly that); Robolectric does not, so check directly.
            android.content.ComponentName manage = new android.content.ComponentName(c.get(),
                com.google.androidbrowserhelper.trusted.ManageDataLauncherActivity.class);
            try {
                c.get().getPackageManager().getActivityInfo(manage, android.content.pm.PackageManager.MATCH_DISABLED_COMPONENTS);
            } catch (android.content.pm.PackageManager.NameNotFoundException e) {
                fail("ManageDataLauncherActivity must be declared in the manifest");
            }
        } finally { c.destroy(); }
    }

    @Test public void showsSavedCrashThenContinues() throws Exception {
        File crash = new File(RuntimeEnvironment.getApplication().getFilesDir(), App.CRASH_FILE);
        try (FileOutputStream out = new FileOutputStream(crash)) { out.write("java.lang.IllegalStateException: test".getBytes()); }
        ActivityController<LauncherActivity> c = Robolectric.buildActivity(LauncherActivity.class, launcherIntent()).setup();
        try {
        LauncherActivity activity = c.get();
        assertNull("store not opened before the owner answers", org.robolectric.Shadows.shadowOf(activity).getNextStartedActivity());
        AlertDialog dialog = null;
        for (android.app.Dialog shown : org.robolectric.shadows.ShadowDialog.getShownDialogs())
            if (shown instanceof AlertDialog) dialog = (AlertDialog) shown;
        assertNotNull("crash dialog shown", dialog);
        assertFalse("crash file removed so it shows once", crash.exists());
        assertEquals("صار خلل بالتطبيق", org.robolectric.Shadows.shadowOf(dialog).getTitle().toString());
        dialog.getButton(AlertDialog.BUTTON_POSITIVE).performClick();
        org.robolectric.Shadows.shadowOf(android.os.Looper.getMainLooper()).idle();
        android.content.ClipboardManager cb = (android.content.ClipboardManager) activity.getSystemService(android.content.Context.CLIPBOARD_SERVICE);
        assertTrue(cb.getPrimaryClip().getItemAt(0).getText().toString().contains("IllegalStateException"));
        } finally { c.destroy(); }
    }

    @Test public void crashHandlerSavesReport() {
        App app = (App) RuntimeEnvironment.getApplication();
        Thread.UncaughtExceptionHandler handler = Thread.getDefaultUncaughtExceptionHandler();
        try { handler.uncaughtException(Thread.currentThread(), new IllegalStateException("boom")); } catch (Throwable ignored) {}
        File crash = new File(app.getFilesDir(), App.CRASH_FILE);
        assertTrue(crash.exists());
    }
}
