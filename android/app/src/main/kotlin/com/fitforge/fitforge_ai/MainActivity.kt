package com.fitforge.fitforge_ai

import android.content.Intent
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterFragmentActivity() {
    override fun getInitialRoute(): String =
        if (isHealthPermissionsIntent(intent)) "/privacy" else super.getInitialRoute() ?: "/"

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        if (isHealthPermissionsIntent(intent)) {
            flutterEngine?.dartExecutor?.binaryMessenger?.let { messenger ->
                MethodChannel(messenger, "fitforge/health_permissions")
                    .invokeMethod("showPrivacy", null)
            }
        }
    }

    private fun isHealthPermissionsIntent(intent: Intent?): Boolean =
        intent?.action == "androidx.health.ACTION_SHOW_PERMISSIONS_RATIONALE" ||
            intent?.action == "android.intent.action.VIEW_PERMISSION_USAGE"
}
