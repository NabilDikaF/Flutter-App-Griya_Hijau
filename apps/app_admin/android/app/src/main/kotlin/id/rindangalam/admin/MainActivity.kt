package id.rindangalam.admin

import android.content.pm.ApplicationInfo
import android.os.Bundle
import android.view.WindowManager
import io.flutter.embedding.android.FlutterActivity

class MainActivity : FlutterActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        val isDebuggable = (applicationInfo.flags and ApplicationInfo.FLAG_DEBUGGABLE) != 0
        val allowScreenCapture = resources.getBoolean(R.bool.allow_screen_capture)
        if (!isDebuggable && !allowScreenCapture) {
            window.addFlags(WindowManager.LayoutParams.FLAG_SECURE)
        }
    }
}
