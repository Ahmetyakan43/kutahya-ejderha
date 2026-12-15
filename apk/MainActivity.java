package com.kutahya.ejderha;

import android.graphics.Rect;
import android.os.Build;
import android.os.Bundle;
import android.view.View;
import android.view.WindowManager;
import androidx.activity.OnBackPressedCallback;
import androidx.core.view.WindowCompat;
import androidx.core.view.WindowInsetsCompat;
import androidx.core.view.WindowInsetsControllerCompat;
import com.getcapacitor.BridgeActivity;
import java.util.Arrays;

/**
 * Kütahya Ejderhası: tam ekran (sistem çubukları gizli), ekran açık kalır, çentik alanına kadar çizer,
 * geri tuşu/hareketi önce oyuna sorulur (duraklat, menüye dön...), kenar geri-hareketi oyun alanından çıkarılır.
 */
public class MainActivity extends BridgeActivity {
    @Override
    public void onCreate(Bundle savedInstanceState) {
        super.onCreate(savedInstanceState);
        getWindow().addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON);
        if (Build.VERSION.SDK_INT >= 28) {
            getWindow().getAttributes().layoutInDisplayCutoutMode =
                WindowManager.LayoutParams.LAYOUT_IN_DISPLAY_CUTOUT_MODE_SHORT_EDGES;
        }
        immersive();
        excludeEdgeGestures();

        getOnBackPressedDispatcher().addCallback(this, new OnBackPressedCallback(true) {
            @Override
            public void handleOnBackPressed() {
                if (getBridge() == null || getBridge().getWebView() == null) {
                    passBack(this);
                    return;
                }
                // Oyun "true" derse olay tüketilmiştir; aksi halde (ana menüde ikinci basış) uygulamadan çık.
                getBridge().getWebView().evaluateJavascript(
                    "(function(){try{return window.kdBack?window.kdBack():false}catch(e){return false}})()",
                    value -> {
                        if (!"true".equals(value)) passBack(this);
                    });
            }
        });
    }

    @Override
    public void onWindowFocusChanged(boolean hasFocus) {
        super.onWindowFocusChanged(hasFocus);
        if (hasFocus) immersive();
    }

    /** Geri tuşunu bu işleyiciyi atlayarak sisteme (uygulamadan çıkış) bırakır. */
    private void passBack(OnBackPressedCallback cb) {
        cb.setEnabled(false);
        getOnBackPressedDispatcher().onBackPressed();
        cb.setEnabled(true);
    }

    private void immersive() {
        WindowCompat.setDecorFitsSystemWindows(getWindow(), false);
        WindowInsetsControllerCompat c =
            WindowCompat.getInsetsController(getWindow(), getWindow().getDecorView());
        c.setSystemBarsBehavior(WindowInsetsControllerCompat.BEHAVIOR_SHOW_TRANSIENT_BARS_BY_SWIPE);
        c.hide(WindowInsetsCompat.Type.systemBars());
    }

    /** Sol/sağ kenarın alt kısmında (başparmakların olduğu yer) sistemin geri hareketi oyunu bölmesin. */
    private void excludeEdgeGestures() {
        if (Build.VERSION.SDK_INT < 29) return;
        final View decor = getWindow().getDecorView();
        decor.addOnLayoutChangeListener((v, l, t, r, b, oL, oT, oR, oB) -> {
            int w = r - l;
            int h = b - t;
            float d = getResources().getDisplayMetrics().density;
            int ew = (int) (32 * d);
            int eh = Math.min(h, (int) (200 * d));
            v.setSystemGestureExclusionRects(Arrays.asList(
                new Rect(0, h - eh, ew, h),
                new Rect(w - ew, h - eh, w, h)));
        });
    }
}
