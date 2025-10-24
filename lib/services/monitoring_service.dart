// استيراد المكتبات المطلوبة
import 'dart:async'; // للتعامل مع العمليات غير المتزامنة والموقتات
import 'dart:convert'; // لتحويل البيانات إلى JSON والعكس
import 'package:flutter/foundation.dart'; // لطباعة رسائل التطوير
import 'package:crypto/crypto.dart'; // لتشفير البيانات وإنشاء التجزئة
import '../models/app_permissions.dart'; // نموذج بيانات أذونات التطبيق
import '../controllers/scan_service.dart'; // خدمة فحص التطبيقات
import '../data/permissions_ar.dart'; // ترجمات الأذونات العربية
import 'notification_service.dart'; // خدمة الإشعارات
import 'storage_service.dart'; // خدمة التخزين

// خدمة المراقبة المستمرة - تراقب التطبيقات وتكتشف التغييرات
class MonitoringService {
  static Timer? _monitoringTimer; // مؤقت المراقبة الدورية
  static bool _isMonitoring = false; // حالة المراقبة
  static List<AppPermissions> _lastScanResults = []; // نتائج آخر فحص
  static bool _isUserActive = false; // هل المستخدم يستخدم التطبيق حالياً
  static Function(List<AppPermissions>)? _onResultsUpdated; // دالة استدعاء عند تحديث النتائج
  
  // تعيين دالة استدعاء عند تحديث النتائج
  static void setResultsUpdateCallback(Function(List<AppPermissions>) callback) {
    _onResultsUpdated = callback;
  }
  
  // مسح دالة الاستدعاء
  static void clearResultsUpdateCallback() {
    _onResultsUpdated = null;
  }
  
  // بدء المراقبة المستمرة كل دقيقتين
  static void startMonitoring() {
    if (_isMonitoring) return; // إذا كانت المراقبة تعمل بالفعل، لا تفعل شيئاً
    
    _isMonitoring = true;
    debugPrint('MonitoringService: Starting continuous monitoring (5 minute intervals)');
    
    // تشغيل فحص أولي
    _performMonitoringCheck();
    
    // إعداد المراقبة الدورية - كل دقيقتين للكشف الأفضل
    _monitoringTimer = Timer.periodic(const Duration(minutes: 2), (timer) {
      _performMonitoringCheck();
    });
  }
  
  // إيقاف المراقبة
  static void stopMonitoring() {
    _monitoringTimer?.cancel(); // إلغاء المؤقت
    _monitoringTimer = null;
    _isMonitoring = false;
    debugPrint('MonitoringService: Stopped monitoring');
  }
  
  // فحص يدوي للكشف الفوري عن تغييرات الأذونات
  static Future<void> performManualCheck() async {
    debugPrint('MonitoringService: Performing manual check...');
    await _performMonitoringCheck();
  }
  
  // تنفيذ فحص المراقبة الفعلي
  static Future<void> _performMonitoringCheck() async {
    try {
      debugPrint('MonitoringService: Performing monitoring check... (User active: $_isUserActive)');
      
      // تقليل التكرار عندما يكون المستخدم نشطاً، لكن لا نتجاهل الفحص بالكامل
      if (_isUserActive) {
        debugPrint('MonitoringService: User is active, running reduced frequency check');
        // لا نزال ننفذ الفحص لكن بتكرار أقل
      }
      
      // إضافة تأخير صغير لمنع الاستدعاءات المتتالية السريعة
      await Future.delayed(const Duration(milliseconds: 500));
      
      // الحصول على نتائج الفحص الحالية - فحص جميع التطبيقات بما في ذلك تطبيقات النظام
      final currentResults = await PermissionScanner.scanInstalledApps(includeSystemApps: true);
      
      if (_lastScanResults.isEmpty) {
        // التشغيل الأول - فقط حفظ النتائج
        _lastScanResults = currentResults;
        await _saveCurrentScanHash(currentResults);
        debugPrint('MonitoringService: Initial scan completed, stored ${currentResults.length} apps');
        return;
      }
      
      // المتابعة فقط إذا كان لدينا عدد معقول من التطبيقات
      if (currentResults.length > 500) {
        debugPrint('MonitoringService: Too many apps detected (${currentResults.length}), skipping check');
        return;
      }
      
      // مقارنة مع النتائج السابقة
      debugPrint('MonitoringService: Comparing ${currentResults.length} current apps with ${_lastScanResults.length} previous apps');
      if (_lastScanResults.isNotEmpty) {
        debugPrint('MonitoringService: Previous scan results available, comparing...');
        await _compareAndNotify(currentResults);
      } else {
        debugPrint('MonitoringService: No previous scan results, skipping comparison');
      }
      
      // Update stored results
      _lastScanResults = currentResults;
      
      // Save updated results to storage
      await StorageService.saveScanResults(currentResults);
      debugPrint('MonitoringService: Updated stored scan data with ${currentResults.length} apps');
      
      // Notify results screen of updates
      if (_onResultsUpdated != null) {
        _onResultsUpdated!(currentResults);
        debugPrint('MonitoringService: Notified results screen of updates');
      }
      
      await _saveCurrentScanHash(currentResults);
      
    } catch (e) {
      debugPrint('MonitoringService: Error during monitoring check: $e');
    }
  }
  
  // مقارنة النتائج الحالية مع السابقة وإرسال الإشعارات
  static Future<void> _compareAndNotify(List<AppPermissions> currentResults) async {
    try {
      // فحص التطبيقات الجديدة
      await _checkForNewApps(currentResults);
      
      // فحص تغييرات الأذونات في التطبيقات الموجودة
      await _checkForPermissionChanges(currentResults);
      
      // فحص التطبيقات المحذوفة (اختياري)
      await _checkForRemovedApps(currentResults);
      
    } catch (e) {
      debugPrint('MonitoringService: Error comparing results: $e');
    }
  }
  
  // فحص التطبيقات المثبتة حديثاً
  static Future<void> _checkForNewApps(List<AppPermissions> currentResults) async {
    final currentPackages = currentResults.map((app) => app.packageName).toSet(); // حزم التطبيقات الحالية
    final lastPackages = _lastScanResults.map((app) => app.packageName).toSet(); // حزم التطبيقات السابقة
    
    final newPackages = currentPackages.difference(lastPackages); // الحزم الجديدة
    
    for (final packageName in newPackages) {
      final newApp = currentResults.firstWhere((app) => app.packageName == packageName);
      
      // التحقق من إرسال إشعار لهذا التطبيق مسبقاً
      final alreadyNotified = await NotificationService.wasNotificationSent('تطبيق جديد', packageName);
      if (alreadyNotified) continue;
      
      // الحصول على الأذونات الخطيرة للتطبيق الجديد
      final dangerousPermissions = PermissionScanner.classifyPermissions(newApp.allGrantedPermissions)['dangerous']!;
      final permissionNames = dangerousPermissions.map((p) => getPermissionNameAr(p)).join(', ');
      
      // إرسال الإشعار
      await NotificationService.showNotification(
        title: 'تطبيق جديد تم تثبيته',
        body: 'تم تنزيل برنامج "${newApp.appName}" ويستخدم هذه الصلاحيات: $permissionNames',
        payload: 'new_app|$packageName',
      );
      
      await NotificationService.saveNotification(
        'تطبيق جديد تم تثبيته',
        'تم تنزيل برنامج "${newApp.appName}" ويستخدم هذه الصلاحيات: $permissionNames',
        'new_app|$packageName',
      );
      
      debugPrint('MonitoringService: New app detected: ${newApp.appName}');
    }
  }
  
  // فحص تغييرات الأذونات في التطبيقات الموجودة
  static Future<void> _checkForPermissionChanges(List<AppPermissions> currentResults) async {
    for (final currentApp in currentResults) {
      final lastApp = _lastScanResults.firstWhere(
        (app) => app.packageName == currentApp.packageName,
        orElse: () => AppPermissions(
          appName: '',
          packageName: currentApp.packageName,
          grantedPermissions: [],
          allGrantedPermissions: [],
          isSystemApp: false,
        ),
      );
      
      if (lastApp.appName.isEmpty) continue; // تجاهل إذا لم يكن التطبيق في الفحص السابق
      
      // مقارنة جميع الأذونات للكشف عن أي تغييرات
      final currentAllPermissions = currentApp.allGrantedPermissions.toSet(); // الأذونات الحالية
      final lastAllPermissions = lastApp.allGrantedPermissions.toSet(); // الأذونات السابقة
      
      // ملاحظة: نتتبع جميع تغييرات الأذونات للتطوير لكن نُشعر فقط بالأذونات الخطيرة
      final newPermissions = currentAllPermissions.difference(lastAllPermissions); // الأذونات الجديدة
      final removedPermissions = lastAllPermissions.difference(currentAllPermissions); // الأذونات المحذوفة
      
      // تطوير: تغييرات الأذونات لـ ${currentApp.appName}: +${newPermissions.length} -${removedPermissions.length}
      debugPrint('Permission changes for ${currentApp.appName}: +${newPermissions.length} -${removedPermissions.length}');
      
      // تصفية للأذونات الخطيرة فقط للإشعارات
      final currentDangerous = PermissionScanner.classifyPermissions(currentApp.allGrantedPermissions)['dangerous']!.toSet(); // الأذونات الخطيرة الحالية
      final lastDangerous = PermissionScanner.classifyPermissions(lastApp.allGrantedPermissions)['dangerous']!.toSet(); // الأذونات الخطيرة السابقة
      
      final newDangerous = currentDangerous.difference(lastDangerous); // الأذونات الخطيرة الجديدة
      final removedDangerous = lastDangerous.difference(currentDangerous); // الأذونات الخطيرة المحذوفة
      
      // فحص الأذونات الخطيرة الجديدة
      if (newDangerous.isNotEmpty) {
        debugPrint('MonitoringService: Detected new dangerous permissions for ${currentApp.appName}: $newDangerous');
        final alreadyNotified = await NotificationService.wasNotificationSent('صلاحيات خطيرة جديدة', currentApp.packageName);
        // تطوير: نتيجة فحص الإشعار المسبق: $alreadyNotified
        if (!alreadyNotified) {
          final permissionNames = newDangerous.map((p) => getPermissionNameAr(p)).join(', ');
          
          await NotificationService.showNotification(
            title: 'صلاحيات خطيرة جديدة',
            body: 'تم إضافة "$permissionNames" لـ "${currentApp.appName}"',
            payload: 'new_permissions|${currentApp.packageName}',
          );
          
          await NotificationService.saveNotification(
            'صلاحيات خطيرة جديدة',
            'تم إضافة "$permissionNames" لـ "${currentApp.appName}"',
            'new_permissions|${currentApp.packageName}',
          );
          debugPrint('MonitoringService: Sent notification for new dangerous permissions: ${currentApp.appName}');
        } else {
          debugPrint('MonitoringService: Already notified about new permissions for ${currentApp.appName}');
        }
      }
      
      // فحص الأذونات الخطيرة المحذوفة (أخبار جيدة)
      if (removedDangerous.isNotEmpty) {
        debugPrint('MonitoringService: Detected removed dangerous permissions for ${currentApp.appName}: $removedDangerous');
        final alreadyNotified = await NotificationService.wasNotificationSent('تم إزالة صلاحيات خطيرة', currentApp.packageName);
        // تطوير: نتيجة فحص الإشعار المسبق للأذونات المحذوفة: $alreadyNotified
        if (!alreadyNotified) {
          final permissionNames = removedDangerous.map((p) => getPermissionNameAr(p)).join(', ');
          
          await NotificationService.showNotification(
            title: 'تم تحسين الأمان',
            body: 'تم إزالة "$permissionNames" من "${currentApp.appName}"',
            payload: 'removed_permissions|${currentApp.packageName}',
          );
          
          await NotificationService.saveNotification(
            'تم تحسين الأمان',
            'تم إزالة "$permissionNames" من "${currentApp.appName}"',
            'removed_permissions|${currentApp.packageName}',
          );
          debugPrint('MonitoringService: Removed dangerous permissions from ${currentApp.appName}: $removedDangerous');
        }
      }
    }
  }
  
  // فحص التطبيقات المحذوفة
  static Future<void> _checkForRemovedApps(List<AppPermissions> currentResults) async {
    final currentPackages = currentResults.map((app) => app.packageName).toSet(); // حزم التطبيقات الحالية
    final lastPackages = _lastScanResults.map((app) => app.packageName).toSet(); // حزم التطبيقات السابقة
    
    final removedPackages = lastPackages.difference(currentPackages); // الحزم المحذوفة
    
    for (final packageName in removedPackages) {
      final removedApp = _lastScanResults.firstWhere((app) => app.packageName == packageName);
      
      final alreadyNotified = await NotificationService.wasNotificationSent('تم إزالة تطبيق', packageName);
      if (alreadyNotified) continue;
      
      await NotificationService.showNotification(
        title: 'تم إزالة تطبيق',
        body: 'تم إزالة تطبيق: ${removedApp.appName}',
        payload: 'removed_app|$packageName',
      );
      
      await NotificationService.saveNotification(
        'تم إزالة تطبيق',
        'تم إزالة تطبيق: ${removedApp.appName}',
        'removed_app|$packageName',
      );
      debugPrint('MonitoringService: App removed: ${removedApp.appName}');
    }
  }
  
  // حفظ تجزئة الفحص الحالي للمقارنة
  static Future<void> _saveCurrentScanHash(List<AppPermissions> results) async {
    try {
      // إنشاء تجزئة لنتائج الفحص الحالية
      final scanData = results.map((app) => {
        'packageName': app.packageName, // اسم الحزمة
        'dangerousPermissions': app.grantedPermissions, // الأذونات الخطيرة
        'isSystemApp': app.isSystemApp, // هل هو تطبيق نظام
      }).toList();
      
      final jsonString = jsonEncode(scanData); // تحويل إلى JSON
      final bytes = utf8.encode(jsonString); // تحويل إلى بايت
      final digest = md5.convert(bytes); // إنشاء التجزئة
      final hash = digest.toString(); // تحويل التجزئة إلى نص
      
      await NotificationService.saveLastScanHash(hash); // حفظ التجزئة
    } catch (e) {
      debugPrint('MonitoringService: Error saving scan hash: $e');
    }
  }
  
  // الحصول على حالة المراقبة
  static bool get isMonitoring => _isMonitoring;
  
  // الحصول على عدد نتائج آخر فحص
  static int get lastScanCount => _lastScanResults.length;
  
  // تعيين حالة نشاط المستخدم
  static void setUserActive(bool isActive) {
    _isUserActive = isActive;
    debugPrint('MonitoringService: User activity set to $isActive');
  }
  
  // التحقق من نشاط المستخدم
  static bool get isUserActive => _isUserActive;
}
