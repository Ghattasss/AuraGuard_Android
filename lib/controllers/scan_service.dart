// استيراد المكتبات المطلوبة
import 'dart:io'; // للتحقق من نوع النظام
// import 'dart:typed_data'; // غير مطلوب؛ متوفر عبر services.dart

import 'package:flutter/foundation.dart'; // لطباعة رسائل التطوير
import 'package:flutter/services.dart'; // للتواصل مع الكود الأصلي
import '../models/app_permissions.dart'; // نموذج بيانات أذونات التطبيق

// ماسح الأذونات - مسؤول عن فحص التطبيقات وأذوناتها
class PermissionScanner {
  // قناة التواصل مع الكود الأصلي لأندرويد
  static const MethodChannel _platform = MethodChannel('privyguard/permissions');

  // دالة للتحقق من كون الإذن خطيراً
  static bool isDangerousPermission(String permission) {
    final upper = permission.toUpperCase(); // تحويل إلى أحرف كبيرة
    // قائمة الأذونات الخطيرة التي تشكل خطراً على الخصوصية
    const dangerousKeywords = [
      'CAMERA', // الكاميرا
      'READ_CONTACTS', 'WRITE_CONTACTS', 'GET_ACCOUNTS', // جهات الاتصال
      'ACCESS_FINE_LOCATION', 'ACCESS_COARSE_LOCATION', // الموقع
      'RECORD_AUDIO', // تسجيل الصوت
      'READ_PHONE_STATE', 'CALL_PHONE', 'READ_CALL_LOG', 'WRITE_CALL_LOG', 'ADD_VOICEMAIL', 'USE_SIP', 'PROCESS_OUTGOING_CALLS', // الهاتف
      'BODY_SENSORS', // الحساسات الجسدية
      'SEND_SMS', 'RECEIVE_SMS', 'READ_SMS', 'RECEIVE_WAP_PUSH', 'RECEIVE_MMS', // الرسائل النصية
      'READ_EXTERNAL_STORAGE', 'WRITE_EXTERNAL_STORAGE', 'MANAGE_EXTERNAL_STORAGE', // التخزين
    ];
    // التحقق من وجود أي من الأذونات الخطيرة
    return dangerousKeywords.any((k) => upper.contains(k));
  }

  // دالة تصنيف الأذونات إلى خطيرة وعادية
  static Map<String, List<String>> classifyPermissions(List<String> permissions) {
    final dangerous = <String>[]; // قائمة الأذونات الخطيرة
    final normal = <String>[]; // قائمة الأذونات العادية
    
    // تصنيف كل إذن
    for (final p in permissions) {
      if (isDangerousPermission(p)) {
        dangerous.add(p); // إضافة للأذونات الخطيرة
      } else {
        normal.add(p); // إضافة للأذونات العادية
      }
    }
    return { 'dangerous': dangerous, 'normal': normal };
  }

  // دالة فحص التطبيقات المثبتة
  static Future<List<AppPermissions>> scanInstalledApps({ bool includeSystemApps = false }) async {
    if (!Platform.isAndroid) return []; // التأكد من أن النظام أندرويد

    debugPrint('PermissionScanner: Starting scan with includeSystemApps: $includeSystemApps');
    
    // استدعاء الكود الأصلي لأندرويد للحصول على التطبيقات المثبتة
    final List<dynamic> apps = await _platform.invokeMethod<List<dynamic>>(
      'getInstalledApps', { 'includeSystemApps': includeSystemApps }
    ) ?? [];

    debugPrint('PermissionScanner: Found ${apps.length} apps to scan');
    
    final List<AppPermissions> results = []; // قائمة النتائج

    // معالجة التطبيقات على دفعات لمنع إرهاق النظام
    const batchSize = 10; // حجم الدفعة
    for (int i = 0; i < apps.length; i += batchSize) {
      final batch = apps.skip(i).take(batchSize).toList(); // أخذ دفعة من التطبيقات
      await _processBatch(batch, results, includeSystemApps); // معالجة الدفعة
      
      // إضافة تأخير صغير بين الدفعات لمنع إرهاق النظام
      if (i + batchSize < apps.length) {
        await Future.delayed(const Duration(milliseconds: 100));
      }
    }
    
    debugPrint('PermissionScanner: Scan completed with ${results.length} apps');
    return results;
  }
  
  // دالة معالجة دفعة من التطبيقات
  static Future<void> _processBatch(List<dynamic> batch, List<AppPermissions> results, bool includeSystemApps) async {
    for (final dynamic item in batch) {
      String packageName; // اسم الحزمة
      String appName; // اسم التطبيق
      bool isSystem = false; // هل هو تطبيق نظام
      bool launchable = true; // هل يمكن تشغيله
      
      // معالجة البيانات حسب نوعها
      if (item is String) {
        packageName = item;
        appName = item;
      } else if (item is Map) {
        final map = Map<String, dynamic>.from(item);
        packageName = (map['packageName'] as String?) ?? '';
        if (packageName.isEmpty) continue; // تجاهل إذا كان اسم الحزمة فارغاً
        appName = (map['appName'] as String?) ?? packageName;
        isSystem = (map['isSystem'] as bool?) ?? false;
        launchable = (map['launchable'] as bool?) ?? true;
      } else {
        continue; // تجاهل العناصر غير المعروفة
      }
      // تضمين التطبيقات القابلة للتشغيل فقط عندما لا نريد تطبيقات النظام
      if (!includeSystemApps && !launchable) continue;

      try {
        // الحصول على أذونات التطبيق من الكود الأصلي
        final permissions = await _platform.invokeMethod<List<dynamic>>(
          'getAppPermissions',
          {'packageName': packageName},
        );
        final allGranted = (permissions ?? <dynamic>[]).cast<String>(); // تحويل إلى قائمة نصوص
        final classified = classifyPermissions(allGranted); // تصنيف الأذونات
        
        // محاولة الحصول على أيقونة التطبيق
        Uint8List? iconBytes;
        try {
          iconBytes = await _platform.invokeMethod<Uint8List>('getAppIcon', {'packageName': packageName});
        } catch (_) {} // تجاهل الأخطاء في الحصول على الأيقونة
        
        // إضافة التطبيق إلى النتائج
        results.add(AppPermissions(
          appName: appName,
          packageName: packageName,
          grantedPermissions: classified['dangerous']!, // الأذونات الخطيرة فقط
          allGrantedPermissions: allGranted, // جميع الأذونات
          iconBytes: iconBytes,
          isSystemApp: isSystem,
        ));
      } catch (e) {
        debugPrint('PermissionScanner: Error processing app $packageName: $e');
        // المتابعة مع التطبيق التالي بدلاً من فشل العملية بالكامل
        results.add(AppPermissions(
          appName: appName,
          packageName: packageName,
          grantedPermissions: const [], // قائمة فارغة في حالة الخطأ
          allGrantedPermissions: const [],
          isSystemApp: isSystem,
        ));
      }
    }
  }

  // دالة الحصول على أذونات تطبيق محدد
  static Future<List<String>?> getAppPermissions(String packageName) async {
    if (!Platform.isAndroid) return null; // التأكد من أن النظام أندرويد
    
    try {
      // استدعاء الكود الأصلي للحصول على أذونات التطبيق
      final permissions = await _platform.invokeMethod<List<dynamic>>(
        'getAppPermissions',
        {'packageName': packageName},
      );
      return (permissions ?? <dynamic>[]).cast<String>(); // تحويل إلى قائمة نصوص
    } catch (e) {
      debugPrint('Error getting permissions for $packageName: $e');
      return null; // إرجاع null في حالة الخطأ
    }
  }

  // دالة فتح إعدادات التطبيق في النظام
  static Future<void> openAppSettings(String packageName) async {
    if (!Platform.isAndroid) return; // التأكد من أن النظام أندرويد
    // استدعاء الكود الأصلي لفتح إعدادات التطبيق
    await _platform.invokeMethod('openAppSettings', {'packageName': packageName});
  }
}
