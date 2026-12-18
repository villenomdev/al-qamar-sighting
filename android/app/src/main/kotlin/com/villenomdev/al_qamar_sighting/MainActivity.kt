package com.villenomdev.al_qamar_sighting

import android.content.ComponentName
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        // "Início automático" (Allyson, 2026-12-14): no HyperOS o
        // lembrete não tocava com o app fechado porque o início
        // automático estava desligado. Não existe API oficial do
        // Android para essa tela: ela é do fabricante. O app leva o
        // usuário até ela (ou, se a tela não existir no aparelho,
        // até a página de informações do app, onde a opção também
        // fica) e ele mesmo marca.
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "com.villenomdev.alqamarsighting/autostart",
        ).setMethodCallHandler { call, result ->
            if (call.method == "openAutostartSettings") {
                result.success(openAutostartSettings())
            } else {
                result.notImplemented()
            }
        }
    }

    /// Telas de início automático conhecidas por fabricante. Os
    /// nomes não são documentados e mudam entre versões, por isso
    /// cada candidato só é aberto se o aparelho confirmar que ele
    /// existe (resolveActivity); os pacotes também estão declarados
    /// em <queries> no manifesto, sem o que o Android 11+ esconde
    /// os outros apps e a consulta volta vazia.
    private fun autostartCandidates(): List<ComponentName> {
        val manufacturer = Build.MANUFACTURER.lowercase()
        return when {
            manufacturer.contains("xiaomi") ||
                manufacturer.contains("redmi") ||
                manufacturer.contains("poco") -> listOf(
                ComponentName(
                    "com.miui.securitycenter",
                    "com.miui.permcenter.autostart.AutoStartManagementActivity",
                ),
                ComponentName(
                    "com.miui.securitycenter",
                    "com.miui.securitycenter.permission.autostart." +
                        "AutoStartManagementActivity",
                ),
            )
            manufacturer.contains("oppo") ||
                manufacturer.contains("realme") ||
                manufacturer.contains("oneplus") -> listOf(
                ComponentName(
                    "com.coloros.safecenter",
                    "com.coloros.safecenter.permission.startup." +
                        "StartupAppListActivity",
                ),
                ComponentName(
                    "com.oppo.safe",
                    "com.oppo.safe.permission.startup.StartupAppListActivity",
                ),
                ComponentName(
                    "com.coloros.safecenter",
                    "com.coloros.safecenter.startupapp.StartupAppListActivity",
                ),
            )
            manufacturer.contains("vivo") ||
                manufacturer.contains("iqoo") -> listOf(
                ComponentName(
                    "com.vivo.permissionmanager",
                    "com.vivo.permissionmanager.activity.BgStartUpManagerActivity",
                ),
                ComponentName(
                    "com.iqoo.secure",
                    "com.iqoo.secure.ui.phoneoptimize.BgStartUpManager",
                ),
            )
            manufacturer.contains("huawei") ||
                manufacturer.contains("honor") -> listOf(
                ComponentName(
                    "com.huawei.systemmanager",
                    "com.huawei.systemmanager.startupmgr.ui." +
                        "StartupNormalAppListActivity",
                ),
                ComponentName(
                    "com.huawei.systemmanager",
                    "com.huawei.systemmanager.optimize.process.ProtectActivity",
                ),
            )
            manufacturer.contains("asus") -> listOf(
                ComponentName(
                    "com.asus.mobilemanager",
                    "com.asus.mobilemanager.autostart.AutoStartActivity",
                ),
            )
            manufacturer.contains("infinix") ||
                manufacturer.contains("tecno") ||
                manufacturer.contains("transsion") -> listOf(
                ComponentName(
                    "com.transsion.phonemaster",
                    "com.itel.autobootmanager.activity.AutoBootMgrActivity",
                ),
            )
            else -> emptyList()
        }
    }

    /// Abre a tela de início automático do fabricante e devolve
    /// true; se ela não existir neste aparelho, abre a página de
    /// informações do app (onde início automático e bateria também
    /// ficam) e devolve false.
    private fun openAutostartSettings(): Boolean {
        for (component in autostartCandidates()) {
            val intent = Intent().apply {
                this.component = component
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            }
            try {
                if (packageManager.resolveActivity(intent, 0) != null) {
                    startActivity(intent)
                    return true
                }
            } catch (_: Exception) {
                // Tela recusada pelo fabricante: tenta a próxima.
            }
        }
        return try {
            startActivity(
                Intent(
                    Settings.ACTION_APPLICATION_DETAILS_SETTINGS,
                    Uri.fromParts("package", packageName, null),
                ).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK),
            )
            false
        } catch (_: Exception) {
            false
        }
    }
}
