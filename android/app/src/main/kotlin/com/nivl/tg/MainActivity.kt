package com.nivl.tg

import android.content.ComponentName
import android.content.pm.PackageManager
import android.telephony.SmsManager
import android.os.Build
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val DISGUISE_CHANNEL = "com.nivl.tg/disguise"
    private val SMS_CHANNEL = "com.nivl.tg/sms"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, DISGUISE_CHANNEL).setMethodCallHandler { call, result ->
            if (call.method == "changeIcon") {
                val disguise = call.argument<Boolean>("disguise") ?: false
                changeAppIcon(disguise)
                result.success(null)
            } else {
                result.notImplemented()
            }
        }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, SMS_CHANNEL).setMethodCallHandler { call, result ->
            if (call.method == "sendSMS") {
                val phone = call.argument<String>("phone") ?: ""
                val message = call.argument<String>("message") ?: ""
                sendSilentSMS(phone, message, result)
            } else {
                result.notImplemented()
            }
        }
    }

    private fun sendSilentSMS(phone: String, message: String, result: MethodChannel.Result) {
        try {
            val smsManager: SmsManager = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                this.getSystemService(SmsManager::class.java)
            } else {
                @Suppress("DEPRECATION")
                SmsManager.getDefault()
            }
            
            // Envio direto garantido pelo método mais bruto possível no Android.
            // Isso evita criar intents de broadcast que o Android 14+ bloqueia se não estiverem explícitos.
            smsManager.sendTextMessage(phone, null, message, null, null)
            result.success("Enviado nativamente")
            
        } catch (e: Exception) {
            result.error("SMS_FAILED", "Falha ao enviar: ${e.toString()}", null)
        }
    }

    private fun changeAppIcon(disguise: Boolean) {
        val packageManager = packageManager
        val packageName = packageName
        val mainActivity = ComponentName(packageName, "$packageName.MainActivity")
        val aliasCalculator = ComponentName(packageName, "$packageName.MainActivityCalculator")

        if (disguise) {
            packageManager.setComponentEnabledSetting(aliasCalculator, PackageManager.COMPONENT_ENABLED_STATE_ENABLED, PackageManager.DONT_KILL_APP)
            packageManager.setComponentEnabledSetting(mainActivity, PackageManager.COMPONENT_ENABLED_STATE_DISABLED, PackageManager.DONT_KILL_APP)
        } else {
            packageManager.setComponentEnabledSetting(mainActivity, PackageManager.COMPONENT_ENABLED_STATE_ENABLED, PackageManager.DONT_KILL_APP)
            packageManager.setComponentEnabledSetting(aliasCalculator, PackageManager.COMPONENT_ENABLED_STATE_DISABLED, PackageManager.DONT_KILL_APP)
        }

        // Encerra o processo do app para descarregar o componente anterior
        android.os.Process.killProcess(android.os.Process.myPid())
        kotlin.system.exitProcess(0)
    }
}
