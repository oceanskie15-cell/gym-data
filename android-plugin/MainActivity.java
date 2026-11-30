package com.gymdata.app;

import android.os.Build;
import android.os.Bundle;
import android.view.Display;
import android.view.Window;
import android.view.WindowManager;

import com.getcapacitor.BridgeActivity;

public class MainActivity extends BridgeActivity {
    @Override
    public void onCreate(Bundle savedInstanceState) {
        registerPlugin(DownloaderPlugin.class);
        registerPlugin(UpdaterPlugin.class);
        super.onCreate(savedInstanceState);
        requestHighRefreshRate();
    }

    @Override
    public void onResume() {
        super.onResume();
        requestHighRefreshRate();
    }

    /**
     * Asks Android to run this window at the highest refresh rate the screen supports
     * (90 / 120 / 144 Hz ...). Android WebView otherwise often stays at 60 Hz.
     * The real rate can never be higher than what the phone's display can do.
     */
    private void requestHighRefreshRate() {
        try {
            if (Build.VERSION.SDK_INT < Build.VERSION_CODES.M) return;
            Window w = getWindow();
            Display d = Build.VERSION.SDK_INT >= Build.VERSION_CODES.R
                    ? getDisplay()
                    : getWindowManager().getDefaultDisplay();
            if (w == null || d == null) return;

            Display.Mode cur = d.getMode();
            Display.Mode best = cur;
            for (Display.Mode m : d.getSupportedModes()) {
                // same resolution only, so the screen never changes size
                if (m.getPhysicalWidth() == cur.getPhysicalWidth()
                        && m.getPhysicalHeight() == cur.getPhysicalHeight()
                        && m.getRefreshRate() > best.getRefreshRate()) {
                    best = m;
                }
            }
            WindowManager.LayoutParams p = w.getAttributes();
            p.preferredDisplayModeId = best.getModeId();
            p.preferredRefreshRate = best.getRefreshRate();
            w.setAttributes(p);
        } catch (Throwable ignored) {
            // never crash the app because of a refresh-rate request
        }
    }
}
