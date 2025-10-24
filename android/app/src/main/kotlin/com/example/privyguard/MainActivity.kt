// حزمة التطبيق الرئيسية
package com.example.privyguard

// استيراد المكتبات المطلوبة للتعامل مع معلومات التطبيقات والأذونات
import android.content.pm.PackageInfo // معلومات الحزمة
import android.content.pm.PackageManager // مدير الحزم
import io.flutter.embedding.android.FlutterActivity // النشاط الأساسي لـ Flutter
import io.flutter.embedding.engine.FlutterEngine // محرك Flutter
import io.flutter.plugin.common.MethodChannel // قناة الاتصال بين Flutter والكود الأصلي
import android.os.Build // معلومات إصدار النظام
import android.content.pm.ApplicationInfo // معلومات التطبيق
import android.graphics.Bitmap // الصور النقطية
import android.graphics.Canvas // لوحة الرسم
import android.util.Base64 // ترميز Base64
import java.io.ByteArrayOutputStream // تدفق البيانات
import android.content.Intent // النوايا
import android.net.Uri // معرفات الموارد

// النشاط الرئيسي للتطبيق - يدير الاتصال بين Flutter والكود الأصلي لأندرويد
class MainActivity : FlutterActivity() {
    private val CHANNEL = "privyguard/permissions" // معرف القناة للاتصال

    // دالة تكوين محرك Flutter وإعداد قنوات الاتصال
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine) // استدعاء الدالة الأساسية
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
            .setMethodCallHandler { call, result -> // معالج استدعاءات الطرق
                when (call.method) { // فحص نوع الطلب
                    "getInstalledApps" -> { // الحصول على التطبيقات المثبتة
                        try {
                            val pm = applicationContext.packageManager // مدير الحزم
                            val includeSystem = call.argument<Boolean>("includeSystemApps") ?: false // تضمين التطبيقات النظامية
                            val apps = pm.getInstalledApplications(0) // الحصول على جميع التطبيقات المثبتة
                            val filtered = if (includeSystem) apps else apps.filter { (it.flags and ApplicationInfo.FLAG_SYSTEM) == 0 } // تصفية التطبيقات
                            val list = filtered.map { appInfo -> // تحويل كل تطبيق إلى خريطة
                                val launchable = pm.getLaunchIntentForPackage(appInfo.packageName) != null // التحقق من إمكانية التشغيل
                                val label = pm.getApplicationLabel(appInfo).toString() // الحصول على اسم التطبيق
                                mapOf( // إنشاء خريطة البيانات
                                    "packageName" to appInfo.packageName, // اسم الحزمة
                                    "appName" to label, // اسم التطبيق
                                    "isSystem" to ((appInfo.flags and ApplicationInfo.FLAG_SYSTEM) != 0), // هل هو تطبيق نظامي
                                    "launchable" to launchable // هل يمكن تشغيله
                                )
                            }
                            result.success(list) // إرجاع النتيجة بنجاح
                        } catch (e: Exception) {
                            result.error("ERROR", e.localizedMessage, null) // إرجاع خطأ
                        }
                    }
                    "getAppPermissions" -> { // الحصول على أذونات التطبيق
                        val packageName = call.argument<String>("packageName") // اسم الحزمة
                        if (packageName != null) {
                            val pm = applicationContext.packageManager // مدير الحزم
                            try {
                                val info: PackageInfo = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) { // التحقق من إصدار النظام
                                    pm.getPackageInfo( // الحصول على معلومات الحزمة للإصدارات الحديثة
                                        packageName,
                                        PackageManager.PackageInfoFlags.of(PackageManager.GET_PERMISSIONS.toLong())
                                    )
                                } else {
                                    @Suppress("DEPRECATION")
                                    pm.getPackageInfo(packageName, PackageManager.GET_PERMISSIONS) // للإصدارات القديمة
                                }

                                val granted = mutableListOf<String>() // قائمة الأذونات الممنوحة
                                val reqPerms = info.requestedPermissions // الأذونات المطلوبة
                                val reqFlags = info.requestedPermissionsFlags // أعلام الأذونات
                                if (reqPerms != null && reqFlags != null) {
                                    for (i in reqPerms.indices) { // تكرار عبر الأذونات
                                        val flag = if (i < reqFlags.size) reqFlags[i] else 0 // الحصول على العلم
                                        if (flag and PackageInfo.REQUESTED_PERMISSION_GRANTED != 0) { // التحقق من منح الإذن
                                            granted.add(reqPerms[i]) // إضافة الإذن الممنوح
                                        }
                                    }
                                }
                                result.success(granted) // إرجاع الأذونات الممنوحة
                            } catch (e: Exception) {
                                result.error("ERROR", e.localizedMessage, null) // إرجاع خطأ
                            }
                        } else {
                            result.error("INVALID", "Package name missing", null) // خطأ في اسم الحزمة
                        }
                    }
                    "getAppIcon" -> { // الحصول على أيقونة التطبيق
                        val packageName = call.argument<String>("packageName") // اسم الحزمة
                        if (packageName == null) { result.error("INVALID", "Package missing", null); return@setMethodCallHandler } // التحقق من وجود اسم الحزمة
                        try {
                            val pm = applicationContext.packageManager // مدير الحزم
                            val drawable = pm.getApplicationIcon(packageName) // الحصول على أيقونة التطبيق
                            val bitmap = Bitmap.createBitmap(drawable.intrinsicWidth.coerceAtLeast(1), drawable.intrinsicHeight.coerceAtLeast(1), Bitmap.Config.ARGB_8888) // إنشاء صورة نقطية
                            val canvas = Canvas(bitmap) // لوحة الرسم
                            drawable.setBounds(0, 0, canvas.width, canvas.height) // تعيين حدود الرسم
                            drawable.draw(canvas) // رسم الأيقونة
                            val stream = ByteArrayOutputStream() // تدفق البيانات
                            bitmap.compress(Bitmap.CompressFormat.PNG, 100, stream) // ضغط الصورة
                            result.success(stream.toByteArray()) // إرجاع البيانات كبايت
                        } catch (e: Exception) {
                            result.error("ERROR", e.localizedMessage, null) // إرجاع خطأ
                        }
                    }
                    "openAppSettings" -> { // فتح إعدادات التطبيق
                        val packageName = call.argument<String>("packageName") // اسم الحزمة
                        if (packageName == null) { result.error("INVALID", "Package missing", null); return@setMethodCallHandler } // التحقق من وجود اسم الحزمة
                        try {
                            val intent = Intent(android.provider.Settings.ACTION_APPLICATION_DETAILS_SETTINGS) // إنشاء نية لفتح إعدادات التطبيق
                            intent.data = Uri.parse("package:$packageName") // تعيين معرف الحزمة
                            intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK) // إضافة علم المهمة الجديدة
                            startActivity(intent) // بدء النشاط
                            result.success(true) // إرجاع نجاح العملية
                        } catch (e: Exception) {
                            result.error("ERROR", e.localizedMessage, null) // إرجاع خطأ
                        }
                    }
                    else -> result.notImplemented() // طريقة غير مدعومة
                }
            }
    }
}
