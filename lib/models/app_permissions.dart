// استيراد مكتبة البيانات المكتوبة
import 'dart:typed_data';

// نموذج بيانات أذونات التطبيق
// هذا الكلاس يمثل معلومات التطبيق وأذوناته
class AppPermissions {
  final String appName; // اسم التطبيق المعروض للمستخدم
  final String packageName; // اسم الحزمة الفريد للتطبيق
  final List<String> grantedPermissions; // قائمة الأذونات الخطيرة فقط
  final List<String> allGrantedPermissions; // قائمة جميع الأذونات الممنوحة
  final Uint8List? iconBytes; // بيانات أيقونة التطبيق (اختيارية)
  final bool isSystemApp; // هل التطبيق من تطبيقات النظام

  // منشئ الكلاس - يحدد القيم المطلوبة والاختيارية
  const AppPermissions({
    required this.appName, // مطلوب: اسم التطبيق
    required this.packageName, // مطلوب: اسم الحزمة
    required this.grantedPermissions, // مطلوب: الأذونات الخطيرة
    this.allGrantedPermissions = const [], // اختياري: جميع الأذونات
    this.iconBytes, // اختياري: أيقونة التطبيق
    this.isSystemApp = false, // اختياري: تطبيق نظام (افتراضي: لا)
  });

  // خاصية للتحقق من كون التطبيق عالي المخاطر
  // ترجع true إذا كان التطبيق يحتوي على أذونات حساسة
  bool get isHighRisk {
    // قائمة الأذونات الحساسة التي تشكل خطراً على الخصوصية
    const sensitive = [
      'CAMERA', // الكاميرا
      'RECORD_AUDIO', // تسجيل الصوت
      'ACCESS_FINE_LOCATION', // الموقع الدقيق
      'READ_CONTACTS', // قراءة جهات الاتصال
      'READ_CALENDAR', // قراءة التقويم
      'READ_SMS', // قراءة الرسائل النصية
    ];
    // التحقق من وجود أي من الأذونات الحساسة
    return grantedPermissions.any(
      (p) => sensitive.any((s) => p.toUpperCase().contains(s)),
    );
  }

  // دالة للحصول على أول عدد معين من الأذونات الخطيرة
  List<String> topDangerous(int count) {
    // إذا كان عدد الأذونات أقل من أو يساوي العدد المطلوب، أرجع جميع الأذونات
    if (grantedPermissions.length <= count) return grantedPermissions;
    // وإلا أرجع العدد المطلوب فقط
    return grantedPermissions.take(count).toList();
  }
}
