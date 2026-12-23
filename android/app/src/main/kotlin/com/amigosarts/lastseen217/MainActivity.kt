package com.amigosarts.lastseen217

import android.os.Bundle
import androidx.core.view.WindowCompat
import io.flutter.embedding.android.FlutterActivity

class MainActivity : FlutterActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        // Edge-to-edge layout; Flutter draws behind transparent system bars.
        WindowCompat.setDecorFitsSystemWindows(window, false)
    }
}
